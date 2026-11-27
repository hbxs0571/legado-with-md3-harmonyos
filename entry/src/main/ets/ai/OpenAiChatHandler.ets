/**
 * OpenAI Chat Completions 协议，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/OpenAiChatHandler.kt`（378 行）。
 *
 * 三件事照抄上游：
 * ① body 的字段顺序与条件（`reasoning_effort` 只对有 reasoning 能力的模型发，
 *    智谱系还有一段 `thinking` 的特例：GLM-5.3 强制思考，发 disabled 会被拒）；
 * ② 流式重试只包住「建立连接」，流开始后失败不重试（否则会重复吐字）；
 * ③ `Empty AI response` 与「只有 reasoning 没有 content」是两种不同错误。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiModelConfig, AiMessage,
  AiProviderConfig, AiStreamEvent, AI_PROTOCOL_OPENAI_CHAT, AI_ROLE_TOOL,
  aiHasReasoningCapability, aiReasoningEffortFor, aiReasoningIsEnabled, AiHttpException,
  aiStreamContent, aiStreamReasoning } from '../model/AiGeneration';
import { AiProtocolHandler } from './AiProtocolHandler';
import { aiRequestHeaders } from './AiHandlerSupport';
import { aiEnsureSuccess, aiGet, aiPostJson, aiPostSse } from './AiHttpClient';
import { AiKeyRotator, aiRetryWithBackoff } from './AiRetryUtils';
import { AiSseReader, aiExtractApiErrorMessage, aiJsonArray, aiJsonInt, aiJsonObject, aiJsonString,
  aiToJsonObject } from './AiSseUtils';

/** 上游 `MAX_RETRY_ATTEMPTS = 3`。 */
const MAX_RETRY_ATTEMPTS: number = 3;

/** 上游拉模型列表时用 2 次重试（模型列表比生成便宜得多）。 */
const FETCH_MODELS_ATTEMPTS: number = 2;

export class OpenAiChatHandler implements AiProtocolHandler {
  readonly protocols: string[] = [AI_PROTOCOL_OPENAI_CHAT];

  async generate(request: AiGenerateRequest): Promise<AiGenerateResponse> {
    const rotator = new AiKeyRotator(request.model.provider.apiKey);
    return await aiRetryWithBackoff<AiGenerateResponse>(async () => {
      return await this.generateOnce(request, rotator.currentKey());
    }, MAX_RETRY_ATTEMPTS, rotator);
  }

  async stream(request: AiGenerateRequest, emitEvent: (event: AiStreamEvent) => void): Promise<void> {
    const rotator = new AiKeyRotator(request.model.provider.apiKey);
    // 上游只把「建立 SSE 连接」包进重试：流一旦开始，重试会重复吐字。
    await aiRetryWithBackoff<void>(async () => {
      await this.streamOnce(request, rotator.currentKey(), emitEvent);
    }, MAX_RETRY_ATTEMPTS, rotator);
  }

  async fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]> {
    return await aiRetryWithBackoff<AiAvailableModel[]>(async () => {
      return await this.fetchModelsOnce(provider);
    }, FETCH_MODELS_ATTEMPTS);
  }

  // ---------------- 一次性生成 ----------------

  private async generateOnce(request: AiGenerateRequest, apiKey: string): Promise<AiGenerateResponse> {
    const provider = request.model.provider;
    this.requireConfigured(provider, request.model);
    const body = this.buildBody(request, apiKey, false);
    const url = `${provider.baseUrl}${provider.chatPath}`;
    const headers = this.buildHeaders(provider, apiKey, request.sessionId);
    const response = await aiPostJson(url, headers, body);
    aiEnsureSuccess(response);
    const root = aiToJsonObject(response.text);
    if (root === undefined) {
      throw new Error('Empty AI response');
    }
    const choices = aiJsonArray(root, 'choices');
    if (choices === undefined || choices.length === 0) {
      throw new Error('Empty AI response');
    }
    const first = choices[0] as Record<string, Object>;
    const message = aiJsonObject(first, 'message');
    const content = aiJsonString(message, 'content') ?? '';
    if (content.length > 0) {
      return { text: content, rawBody: response.text };
    }
    const reasoning = aiJsonString(message, 'reasoning_content') ?? aiJsonString(message, 'reasoning');
    if (reasoning !== undefined && reasoning.length > 0) {
      throw new Error('AI response contains only reasoning content; disable thinking for this model');
    }
    throw new Error('Empty AI response');
  }

  // ---------------- 流式生成 ----------------

  private async streamOnce(request: AiGenerateRequest, apiKey: string,
    emitEvent: (event: AiStreamEvent) => void): Promise<void> {
    const provider = request.model.provider;
    this.requireConfigured(provider, request.model);
    const body = this.buildBody(request, apiKey, true);
    const url = `${provider.baseUrl}${provider.chatPath}`;
    const headers = this.buildHeaders(provider, apiKey, request.sessionId);
    const reader = new AiSseReader((payload: string) => {
      this.handleSsePayload(payload, emitEvent);
    });
    const statusCode = await aiPostSse(url, headers, body, (chunk: ArrayBuffer) => {
      reader.push(chunk);
    });
    if (statusCode < 200 || statusCode >= 300) {
      throw new AiHttpException(statusCode, `HTTP ${statusCode}`);
    }
    reader.finish();
  }

  /** 上游 `readSseData` 的每条事件处理。 */
  private handleSsePayload(payload: string, emitEvent: (event: AiStreamEvent) => void): void {
    const root = aiToJsonObject(payload);
    if (root === undefined) {
      return;
    }
    // 上游先看 error 字段：服务端把错误当事件发回来时要立刻抛。
    if (aiJsonObject(root, 'error') !== undefined) {
      throw new Error(aiExtractApiErrorMessage(root));
    }
    const choices = aiJsonArray(root, 'choices');
    if (choices === undefined || choices.length === 0) {
      return;
    }
    const first = choices[0] as Record<string, Object>;
    const delta = aiJsonObject(first, 'delta');
    if (delta === undefined) {
      return;
    }
    const reasoning = aiJsonString(delta, 'reasoning_content') ?? aiJsonString(delta, 'reasoning');
    if (reasoning !== undefined && reasoning.length > 0) {
      emitEvent(aiStreamReasoning(reasoning));
    }
    const content = aiJsonString(delta, 'content');
    if (content !== undefined && content.length > 0) {
      emitEvent(aiStreamContent(content));
    }
    const toolCalls = aiJsonArray(delta, 'tool_calls');
    if (toolCalls !== undefined) {
      for (let index = 0; index < toolCalls.length; index++) {
        const item = toolCalls[index];
        if (item === null || item === undefined || typeof item !== 'object') {
          continue;
        }
        const call = item as Record<string, Object>;
        const functionObject = aiJsonObject(call, 'function');
        const rawType = aiJsonString(call, 'type') ?? 'tool_call';
        emitEvent({
          kind: 'toolCallDelta',
          id: aiJsonString(call, 'id'),
          index: aiJsonInt(call, 'index'),
          name: aiJsonString(functionObject, 'name'),
          argumentsDelta: aiJsonString(functionObject, 'arguments'),
          rawType: rawType
        });
      }
    }
  }

  // ---------------- 请求体与请求头 ----------------

  /** 上游 `require(baseUrl/apiKey/modelId 都非空)`。 */
  private requireConfigured(provider: AiProviderConfig, model: AiModelConfig): void {
    if (provider.baseUrl.trim().length === 0 || provider.apiKey.trim().length === 0 ||
      model.modelId.trim().length === 0) {
      throw new Error('OpenAI-compatible configuration incomplete: baseUrl, apiKey, and model are required');
    }
  }

  private buildHeaders(provider: AiProviderConfig, apiKey: string,
    sessionId: string | undefined): Record<string, string> {
    const protocolHeaders: Record<string, string> = {};
    protocolHeaders['Content-Type'] = 'application/json';
    protocolHeaders['Authorization'] = `Bearer ${apiKey}`;
    return aiRequestHeaders(provider, sessionId, protocolHeaders);
  }

  private buildBody(request: AiGenerateRequest, apiKey: string, streaming: boolean): Record<string, Object> {
    const body: Record<string, Object> = {};
    body['model'] = request.model.modelId;
    body['messages'] = this.toOpenAiChatMessages(request.messages);
    const tools = this.toOpenAiChatTools(request);
    if (tools.length > 0) {
      body['tools'] = tools;
    }
    const params = request.params;
    if (params.temperature !== undefined) {
      body['temperature'] = params.temperature;
    }
    if (params.maxOutputTokens !== undefined) {
      body['max_tokens'] = params.maxOutputTokens;
    }
    if (params.topP !== undefined) {
      body['top_p'] = params.topP;
    }
    if (aiHasReasoningCapability(request.model.capabilities)) {
      const effort = aiReasoningEffortFor(request.model.provider, params.reasoningLevel);
      if (effort !== undefined && effort.length > 0) {
        body['reasoning_effort'] = effort;
      }
      this.applyZhipuThinking(request.model.provider, request.model.modelId, params.reasoningLevel, body);
    }
    if (streaming) {
      body['stream'] = true;
    }
    return body;
  }

  /**
   * 上游 `applyZhipuThinking`：智谱系（identity 含 zhipu/bigmodel，或模型名 glm- 开头）
   * 要把思考开关显式写进 `thinking.type`；GLM-5.3 系列强制思考，此时发 disabled 会被服务端拒。
   */
  private applyZhipuThinking(provider: AiProviderConfig, modelId: string, reasoningLevel: string,
    body: Record<string, Object>): void {
    const identity = `${provider.id} ${provider.name} ${provider.baseUrl}`.toLowerCase();
    const loweredModel = modelId.toLowerCase();
    const isZhipu = identity.indexOf('zhipu') >= 0 || identity.indexOf('bigmodel') >= 0 ||
      loweredModel.startsWith('glm-');
    if (!isZhipu) {
      return;
    }
    const enabled = aiReasoningIsEnabled(reasoningLevel);
    if (!enabled && loweredModel.startsWith('glm-5.3')) {
      // GLM-5.3 强制思考：不发 thinking 字段，让服务端用默认。
      return;
    }
    const thinking: Record<string, Object> = {};
    thinking['type'] = enabled ? 'enabled' : 'disabled';
    body['thinking'] = thinking;
  }

  /** 上游 `toOpenAiChatMessages()`。 */
  private toOpenAiChatMessages(messages: AiMessage[]): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < messages.length; index++) {
      const message = messages[index];
      if (message === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      if (message.role === AI_ROLE_TOOL) {
        row['role'] = 'tool';
        row['tool_call_id'] = message.toolCallId ?? '';
        row['content'] = message.content;
        result.push(row);
        continue;
      }
      if (message.toolCalls.length > 0) {
        row['role'] = 'assistant';
        if (message.content.length > 0) {
          row['content'] = message.content;
        }
        const calls: Object[] = [];
        for (let cursor = 0; cursor < message.toolCalls.length; cursor++) {
          const call = message.toolCalls[cursor];
          if (call === undefined) {
            continue;
          }
          const functionObject: Record<string, Object> = {};
          functionObject['name'] = call.name;
          functionObject['arguments'] = call.arguments;
          const callRow: Record<string, Object> = {};
          callRow['id'] = call.id;
          callRow['type'] = 'function';
          callRow['function'] = functionObject;
          calls.push(callRow);
        }
        row['tool_calls'] = calls;
        result.push(row);
        continue;
      }
      row['role'] = message.role;
      row['content'] = message.content;
      result.push(row);
    }
    return result;
  }

  /** 上游 `toOpenAiChatTools()`：注意 OpenAI chat 是 `{type, function:{...}}` 两层。 */
  private toOpenAiChatTools(request: AiGenerateRequest): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < request.tools.length; index++) {
      const tool = request.tools[index];
      if (tool === undefined) {
        continue;
      }
      const functionObject: Record<string, Object> = {};
      functionObject['name'] = tool.name;
      functionObject['description'] = tool.description;
      functionObject['parameters'] = tool.inputSchema;
      const row: Record<string, Object> = {};
      row['type'] = 'function';
      row['function'] = functionObject;
      result.push(row);
    }
    return result;
  }

  // ---------------- 模型列表 ----------------

  private async fetchModelsOnce(provider: AiProviderConfig): Promise<AiAvailableModel[]> {
    let modelsUrl = provider.modelsUrl;
    if (provider.modelsPath !== undefined && provider.modelsPath.length > 0) {
      modelsUrl = `${provider.baseUrl}${provider.modelsPath}`;
    }
    if (modelsUrl === undefined || modelsUrl.length === 0) {
      modelsUrl = `${provider.baseUrl}/models`;
    }
    const protocolHeaders: Record<string, string> = {};
    protocolHeaders['Authorization'] = `Bearer ${provider.apiKey}`;
    // 上游拉模型列表时 sessionId 传 null。
    const headers = aiRequestHeaders(provider, undefined, protocolHeaders);
    const response = await aiGet(modelsUrl, headers);
    aiEnsureSuccess(response);
    const root = aiToJsonObject(response.text);
    if (root === undefined) {
      return [];
    }
    const data = aiJsonArray(root, 'data');
    if (data === undefined) {
      return [];
    }
    const seen: string[] = [];
    const models: AiAvailableModel[] = [];
    for (let index = 0; index < data.length; index++) {
      const item = data[index];
      if (item === null || item === undefined || typeof item !== 'object') {
        continue;
      }
      const row = item as Record<string, Object>;
      const id = aiJsonString(row, 'id');
      if (id === undefined || id.length === 0) {
        continue;
      }
      if (seen.indexOf(id) >= 0) {
        continue;
      }
      seen.push(id);
      const displayName = aiJsonString(row, 'display_name') ?? aiJsonString(row, 'displayName') ??
        aiJsonString(row, 'name') ?? id;
      const contextWindow = aiJsonInt(row, 'context_window') ?? aiJsonInt(row, 'contextWindow') ?? 0;
      const maxOutputTokens = aiJsonInt(row, 'max_tokens') ?? aiJsonInt(row, 'maxTokens') ??
        aiJsonInt(row, 'max_output_tokens') ?? aiJsonInt(row, 'maxOutputTokens') ?? 0;
      models.push({
        id: id,
        name: displayName,
        contextWindow: contextWindow,
        maxOutputTokens: maxOutputTokens
      });
    }
    models.sort((left: AiAvailableModel, right: AiAvailableModel) => {
      const leftName = left.name.toLowerCase();
      const rightName = right.name.toLowerCase();
      if (leftName === rightName) {
        return 0;
      }
      return leftName < rightName ? -1 : 1;
    });
    return models;
  }
}

// 事件构造直接用 AiGeneration 的工厂函数（aiStreamContent / aiStreamReasoning）。
