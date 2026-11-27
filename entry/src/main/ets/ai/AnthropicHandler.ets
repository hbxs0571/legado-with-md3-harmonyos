/**
 * Anthropic Messages 协议，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/AnthropicHandler.kt`（435 行）。
 *
 * 与 OpenAI 两套协议的差异，全部照抄上游：
 * ① system 消息不放进 messages，单独走顶层 `system` 字段（多条 system 用空行拼接）；
 * ② 有 reasoning 能力时走 `thinking` + `output_config.effort`，**此时不发 temperature**
 *    （Anthropic 不接受两者同时出现）；
 * ③ 工具定义是 `{name, description, input_schema}`；
 * ④ 工具结果回灌是 user 角色的 `tool_result` 块，助手发起工具调用是 `tool_use` 块，
 *    且 `input` 是**对象**不是字符串（要 JSON.parse）；
 * ⑤ 流式里工具调用的参数按 `input_json_delta` 分片到达，要先按 index 建块再拼。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiModelConfig, AiMessage,
  AiProviderConfig, AiStreamEvent, AI_PROTOCOL_ANTHROPIC, AI_ROLE_ASSISTANT, AI_ROLE_SYSTEM,
  AI_ROLE_TOOL, aiHasReasoningCapability, aiReasoningEffortFor, aiReasoningIsEnabled, AiHttpException,
  aiStreamContent, aiStreamReasoning, aiStreamToolCallDelta } from '../model/AiGeneration';
import { AiProtocolHandler } from './AiProtocolHandler';
import { aiRequestHeaders } from './AiHandlerSupport';
import { aiEnsureSuccess, aiGet, aiPostJson, aiPostSse } from './AiHttpClient';
import { AiKeyRotator, aiRetryWithBackoff } from './AiRetryUtils';
import { AiSseReader, aiExtractApiErrorMessage, aiJsonArray, aiJsonInt, aiJsonObject, aiJsonString,
  aiToJsonObject } from './AiSseUtils';

/** 上游 `MAX_RETRY_ATTEMPTS = 3`。 */
const MAX_RETRY_ATTEMPTS: number = 3;

/** 上游拉模型列表时用 2 次重试。 */
const FETCH_MODELS_ATTEMPTS: number = 2;

/** 上游 `DEFAULT_MAX_TOKENS = 2048`：Anthropic 的 max_tokens 是必填项。 */
const DEFAULT_MAX_TOKENS: number = 2048;

/** 上游 `ANTHROPIC_VERSION = "2023-06-01"`。 */
const ANTHROPIC_VERSION: string = '2023-06-01';

/** 流式里正在拼的工具调用块（上游 `AnthropicToolBlock`）。 */
interface AnthropicToolBlock {
  id: string;
  name: string;
}

export class AnthropicHandler implements AiProtocolHandler {
  readonly protocols: string[] = [AI_PROTOCOL_ANTHROPIC];

  async generate(request: AiGenerateRequest): Promise<AiGenerateResponse> {
    const rotator = new AiKeyRotator(request.model.provider.apiKey);
    return await aiRetryWithBackoff<AiGenerateResponse>(async () => {
      return await this.generateOnce(request, rotator.currentKey());
    }, MAX_RETRY_ATTEMPTS, rotator);
  }

  async stream(request: AiGenerateRequest, emitEvent: (event: AiStreamEvent) => void): Promise<void> {
    const rotator = new AiKeyRotator(request.model.provider.apiKey);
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
    const body = this.buildBody(request, false);
    const url = `${provider.baseUrl}${provider.messagesPath}`;
    const headers = this.buildHeaders(provider, apiKey, request.sessionId);
    const response = await aiPostJson(url, headers, body);
    aiEnsureSuccess(response);
    const root = aiToJsonObject(response.text);
    if (root === undefined) {
      throw new Error('Empty AI response');
    }
    const content = aiJsonArray(root, 'content');
    if (content === undefined) {
      throw new Error('Empty AI response');
    }
    let text = '';
    for (let index = 0; index < content.length; index++) {
      const part = content[index];
      if (part === null || part === undefined || typeof part !== 'object') {
        continue;
      }
      const partText = aiJsonString(part as Record<string, Object>, 'text');
      if (partText !== undefined && partText.length > 0) {
        text += partText;
      }
    }
    if (text.length === 0) {
      throw new Error('Empty AI response');
    }
    return { text: text, rawBody: response.text };
  }

  // ---------------- 流式生成 ----------------

  private async streamOnce(request: AiGenerateRequest, apiKey: string,
    emitEvent: (event: AiStreamEvent) => void): Promise<void> {
    const provider = request.model.provider;
    this.requireConfigured(provider, request.model);
    const body = this.buildBody(request, true);
    const url = `${provider.baseUrl}${provider.messagesPath}`;
    const headers = this.buildHeaders(provider, apiKey, request.sessionId);
    // 上游用 `toolBlocks: MutableMap<Int, AnthropicToolBlock>` 跨事件跟踪工具块。
    const toolBlocks: Map<number, AnthropicToolBlock> = new Map<number, AnthropicToolBlock>();
    const reader = new AiSseReader((payload: string) => {
      this.handleSsePayload(payload, emitEvent, toolBlocks);
    });
    const statusCode = await aiPostSse(url, headers, body, (chunk: ArrayBuffer) => {
      reader.push(chunk);
    });
    if (statusCode < 200 || statusCode >= 300) {
      throw new AiHttpException(statusCode, `HTTP ${statusCode}`);
    }
    reader.finish();
  }

  /** 上游 `streamInternal` 的事件分流。 */
  private handleSsePayload(payload: string, emitEvent: (event: AiStreamEvent) => void,
    toolBlocks: Map<number, AnthropicToolBlock>): void {
    const root = aiToJsonObject(payload);
    if (root === undefined) {
      return;
    }
    const type = aiJsonString(root, 'type') ?? '';
    const index = aiJsonInt(root, 'index') ?? 0;
    if (type === 'error') {
      const errorObject = aiJsonObject(root, 'error');
      const message = aiJsonString(errorObject, 'message') ?? aiJsonString(errorObject, 'type');
      throw new Error(message !== undefined && message.length > 0 ? message : 'Anthropic stream error');
    }
    if (type === 'content_block_start') {
      const block = aiJsonObject(root, 'content_block');
      if (block === undefined) {
        return;
      }
      if (aiJsonString(block, 'type') !== 'tool_use') {
        return;
      }
      const id = aiJsonString(block, 'id') ?? `anthropic_tool_${index}`;
      const name = aiJsonString(block, 'name') ?? '';
      toolBlocks.set(index, { id: id, name: name });
      // 上游在 content_block_start 就发一次 ToolCallDelta（argumentsDelta 为 null）。
      emitEvent(aiStreamToolCallDelta(id, index, name, undefined, 'tool_use'));
      return;
    }
    if (type === 'content_block_delta') {
      const delta = aiJsonObject(root, 'delta');
      if (delta === undefined) {
        return;
      }
      const deltaType = aiJsonString(delta, 'type');
      if (deltaType === undefined || deltaType === 'text_delta') {
        const text = aiJsonString(delta, 'text');
        if (text !== undefined && text.length > 0) {
          emitEvent(aiStreamContent(text));
        }
        const thinking = aiJsonString(delta, 'thinking');
        if (thinking !== undefined && thinking.length > 0) {
          emitEvent(aiStreamReasoning(thinking));
        }
        const partialJson = aiJsonString(delta, 'partial_json');
        if (partialJson !== undefined && partialJson.length > 0) {
          const block = toolBlocks.get(index);
          emitEvent(aiStreamToolCallDelta(block === undefined ? undefined : block.id, index,
            block === undefined ? undefined : block.name, partialJson, 'input_json_delta'));
        }
        return;
      }
      if (deltaType === 'thinking_delta') {
        const thinking = aiJsonString(delta, 'thinking');
        if (thinking !== undefined && thinking.length > 0) {
          emitEvent(aiStreamReasoning(thinking));
        }
        return;
      }
      if (deltaType === 'input_json_delta') {
        const partialJson = aiJsonString(delta, 'partial_json');
        const block = toolBlocks.get(index);
        emitEvent(aiStreamToolCallDelta(block === undefined ? undefined : block.id, index,
          block === undefined ? undefined : block.name, partialJson, 'input_json_delta'));
        return;
      }
      return;
    }
    if (type === 'content_block_stop') {
      toolBlocks.delete(index);
      return;
    }
  }

  // ---------------- 请求体与请求头 ----------------

  private requireConfigured(provider: AiProviderConfig, model: AiModelConfig): void {
    if (provider.baseUrl.trim().length === 0 || provider.apiKey.trim().length === 0 ||
      model.modelId.trim().length === 0) {
      throw new Error('Anthropic configuration incomplete: baseUrl, apiKey, and model are required');
    }
  }

  private buildHeaders(provider: AiProviderConfig, apiKey: string,
    sessionId: string | undefined): Record<string, string> {
    const protocolHeaders: Record<string, string> = {};
    protocolHeaders['Content-Type'] = 'application/json';
    protocolHeaders['x-api-key'] = apiKey;
    protocolHeaders['anthropic-version'] = ANTHROPIC_VERSION;
    return aiRequestHeaders(provider, sessionId, protocolHeaders);
  }

  private buildBody(request: AiGenerateRequest, streaming: boolean): Record<string, Object> {
    const body: Record<string, Object> = {};
    body['model'] = request.model.modelId;

    // system 消息单独走顶层字段，多条用空行拼接（上游 joinToString("\n\n")）。
    let system = '';
    for (let index = 0; index < request.messages.length; index++) {
      const message = request.messages[index];
      if (message === undefined || message.role !== AI_ROLE_SYSTEM) {
        continue;
      }
      if (system.length > 0) {
        system += '\n\n';
      }
      system += message.content;
    }
    if (system.length > 0) {
      body['system'] = system;
    }

    body['messages'] = this.toAnthropicMessages(request.messages);

    const params = request.params;
    const modelMaxOutput = request.model.maxOutputTokens;
    let maxTokens = DEFAULT_MAX_TOKENS;
    if (params.maxOutputTokens !== undefined && params.maxOutputTokens > 0) {
      maxTokens = params.maxOutputTokens;
    } else if (modelMaxOutput > 0) {
      maxTokens = modelMaxOutput;
    }
    body['max_tokens'] = maxTokens;

    const tools = this.toAnthropicTools(request);
    if (tools.length > 0) {
      body['tools'] = tools;
    }

    if (aiHasReasoningCapability(request.model.capabilities)) {
      // 有思考能力时走 thinking + output_config，且不发 temperature。
      const thinking: Record<string, Object> = {};
      const enabled = aiReasoningIsEnabled(params.reasoningLevel);
      thinking['type'] = enabled ? 'adaptive' : 'disabled';
      if (enabled) {
        thinking['display'] = 'summarized';
      }
      body['thinking'] = thinking;
      const effort = aiReasoningEffortFor(request.model.provider, params.reasoningLevel);
      if (effort !== undefined && effort.length > 0) {
        const outputConfig: Record<string, Object> = {};
        outputConfig['effort'] = effort;
        body['output_config'] = outputConfig;
      }
    } else if (params.temperature !== undefined) {
      body['temperature'] = params.temperature;
    }
    if (params.topP !== undefined) {
      body['top_p'] = params.topP;
    }
    if (streaming) {
      body['stream'] = true;
    }
    return body;
  }

  /** 上游 `toAnthropicMessages()`：跳过 system，工具结果与工具调用都走 content 块。 */
  private toAnthropicMessages(messages: AiMessage[]): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < messages.length; index++) {
      const message = messages[index];
      if (message === undefined || message.role === AI_ROLE_SYSTEM) {
        continue;
      }
      if (message.role === AI_ROLE_TOOL) {
        const toolResult: Record<string, Object> = {};
        toolResult['type'] = 'tool_result';
        toolResult['tool_use_id'] = message.toolCallId ?? '';
        toolResult['content'] = message.content;
        const blocks: Object[] = [toolResult];
        const row: Record<string, Object> = {};
        row['role'] = 'user';
        row['content'] = blocks;
        result.push(row);
        continue;
      }
      if (message.toolCalls.length > 0) {
        const blocks: Object[] = [];
        if (message.content.length > 0) {
          const textBlock: Record<string, Object> = {};
          textBlock['type'] = 'text';
          textBlock['text'] = message.content;
          blocks.push(textBlock);
        }
        for (let cursor = 0; cursor < message.toolCalls.length; cursor++) {
          const call = message.toolCalls[cursor];
          if (call === undefined) {
            continue;
          }
          const toolUse: Record<string, Object> = {};
          toolUse['type'] = 'tool_use';
          toolUse['id'] = call.id;
          toolUse['name'] = call.name;
          // 上游 `arguments.toJsonObject() ?: JsonObject()`：参数是对象不是字符串。
          const parsed = aiToJsonObject(call.arguments);
          const toolInput: Record<string, Object> = parsed === undefined ? aiToJsonObject('{}') as Record<string, Object> : parsed;
          toolUse['input'] = toolInput;
          blocks.push(toolUse);
        }
        const row: Record<string, Object> = {};
        row['role'] = 'assistant';
        row['content'] = blocks;
        result.push(row);
        continue;
      }
      const row: Record<string, Object> = {};
      row['role'] = message.role === AI_ROLE_ASSISTANT ? 'assistant' : 'user';
      row['content'] = message.content;
      result.push(row);
    }
    return result;
  }

  /** 上游 `toAnthropicTools()`：`input_schema` 不是 `parameters`。 */
  private toAnthropicTools(request: AiGenerateRequest): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < request.tools.length; index++) {
      const tool = request.tools[index];
      if (tool === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['name'] = tool.name;
      row['description'] = tool.description;
      row['input_schema'] = tool.inputSchema;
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
      modelsUrl = `${provider.baseUrl}/v1/models`;
    }
    const protocolHeaders: Record<string, string> = {};
    protocolHeaders['x-api-key'] = provider.apiKey;
    protocolHeaders['anthropic-version'] = ANTHROPIC_VERSION;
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
