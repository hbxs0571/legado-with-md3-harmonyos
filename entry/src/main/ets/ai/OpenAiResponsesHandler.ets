/**
 * OpenAI Responses 协议，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/OpenAiResponsesHandler.kt`（360 行）。
 *
 * 与 Chat Completions 的关键差异：
 * ① 工具定义是**扁平**的 `{type:"function", name, description, parameters}`，没有嵌套 function；
 * ② 输入用 `input` 数组，工具调用走 `function_call` / `function_call_output` 两种条目；
 * ③ 流式事件按 `type` 分流，工具调用有十几种子类型（含 file_search / web_search /
 *    mcp / code_interpreter），全部按 `arguments ?: code ?: input` 取增量。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiModelConfig, AiMessage,
  AiProviderConfig, AiStreamEvent, AI_PROTOCOL_OPENAI_RESPONSES, AI_ROLE_TOOL,
  aiHasReasoningCapability, aiReasoningEffortFor, AiHttpException, aiStreamContent,
  aiStreamReasoning, aiStreamToolCallDelta } from '../model/AiGeneration';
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

/** 上游 `"output_text"`：Responses 协议里文本条目的类型值。 */
const OUTPUT_TEXT_TYPE: string = 'output_text';

export class OpenAiResponsesHandler implements AiProtocolHandler {
  readonly protocols: string[] = [AI_PROTOCOL_OPENAI_RESPONSES];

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
    const url = `${provider.baseUrl}${provider.responsesPath}`;
    const headers = this.buildHeaders(provider, apiKey, request.sessionId);
    const response = await aiPostJson(url, headers, body);
    aiEnsureSuccess(response);
    const root = aiToJsonObject(response.text);
    if (root === undefined) {
      throw new Error('Empty AI response');
    }
    // 上游优先取顶层 `output_text` 便捷字段，没有才去 output[].content[] 里拼。
    let text = aiJsonString(root, 'output_text') ?? '';
    if (text.length === 0) {
      text = this.extractResponsesOutputText(root);
    }
    if (text.length === 0) {
      throw new Error('Empty AI response');
    }
    return { text: text, rawBody: response.text };
  }

  /** 上游 `extractResponsesOutputText()`。 */
  private extractResponsesOutputText(root: Record<string, Object>): string {
    const output = aiJsonArray(root, 'output');
    if (output === undefined) {
      return '';
    }
    let text = '';
    for (let index = 0; index < output.length; index++) {
      const item = output[index];
      if (item === null || item === undefined || typeof item !== 'object') {
        continue;
      }
      const content = aiJsonArray(item as Record<string, Object>, 'content');
      if (content === undefined) {
        continue;
      }
      for (let cursor = 0; cursor < content.length; cursor++) {
        const part = content[cursor];
        if (part === null || part === undefined || typeof part !== 'object') {
          continue;
        }
        const partObject = part as Record<string, Object>;
        if (aiJsonString(partObject, 'type') !== OUTPUT_TEXT_TYPE) {
          continue;
        }
        const partText = aiJsonString(partObject, 'text');
        if (partText !== undefined) {
          text += partText;
        }
      }
    }
    return text;
  }

  // ---------------- 流式生成 ----------------

  private async streamOnce(request: AiGenerateRequest, apiKey: string,
    emitEvent: (event: AiStreamEvent) => void): Promise<void> {
    const provider = request.model.provider;
    this.requireConfigured(provider, request.model);
    const body = this.buildBody(request, true);
    const url = `${provider.baseUrl}${provider.responsesPath}`;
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

  /** 上游 `streamInternal` 的按 `type` 分流。 */
  private handleSsePayload(payload: string, emitEvent: (event: AiStreamEvent) => void): void {
    const root = aiToJsonObject(payload);
    if (root === undefined) {
      return;
    }
    const type = aiJsonString(root, 'type') ?? '';
    if (type === 'response.output_text.delta' || type === 'response.refusal.delta') {
      const delta = aiJsonString(root, 'delta');
      if (delta !== undefined && delta.length > 0) {
        emitEvent(aiStreamContent(delta));
      }
      return;
    }
    if (type === 'response.reasoning_summary_text.delta' || type === 'response.reasoning_text.delta') {
      const delta = aiJsonString(root, 'delta');
      if (delta !== undefined && delta.length > 0) {
        emitEvent(aiStreamReasoning(delta));
      }
      return;
    }
    if (type === 'response.output_item.added' || type === 'response.output_item.done') {
      const item = aiJsonObject(root, 'item');
      if (item === undefined) {
        return;
      }
      const itemType = aiJsonString(item, 'type') ?? '';
      if (itemType.indexOf('call') < 0) {
        return;
      }
      emitEvent(aiStreamToolCallDelta(
        aiJsonString(item, 'call_id') ?? aiJsonString(item, 'id'),
        aiJsonInt(root, 'output_index'),
        aiJsonString(item, 'name') ?? aiJsonString(item, 'server_label'),
        aiJsonString(item, 'arguments'),
        itemType.length > 0 ? itemType : type
      ));
      return;
    }
    // 增量类事件：arguments / code / input 三种字段名对应不同工具类型。
    if (type === 'response.function_call_arguments.delta' || type === 'response.mcp_call_arguments.delta' ||
      type === 'response.code_interpreter_call_code.delta' || type === 'response.custom_tool_call_input.delta') {
      emitEvent(aiStreamToolCallDelta(
        aiJsonString(root, 'call_id'),
        aiJsonInt(root, 'output_index'),
        undefined,
        aiJsonString(root, 'delta'),
        type
      ));
      return;
    }
    // 完成/状态类事件：增量取 arguments ?: code ?: input。
    if (this.isToolCompletionEvent(type)) {
      const argumentsDelta = aiJsonString(root, 'arguments') ?? aiJsonString(root, 'code') ??
        aiJsonString(root, 'input');
      emitEvent(aiStreamToolCallDelta(
        aiJsonString(root, 'call_id'),
        aiJsonInt(root, 'output_index'),
        undefined,
        argumentsDelta,
        type
      ));
      return;
    }
    if (type === 'response.failed') {
      throw new Error(this.extractResponseFailureMessage(root) ?? 'OpenAI response failed');
    }
    if (type === 'response.incomplete') {
      throw new Error(this.extractResponseIncompleteMessage(root) ?? 'OpenAI response incomplete');
    }
  }

  /** 上游那一长串 `response.*.done / in_progress / completed / failed` 的枚举。 */
  private isToolCompletionEvent(type: string): boolean {
    return type === 'response.function_call_arguments.done' ||
      type === 'response.mcp_call_arguments.done' ||
      type === 'response.code_interpreter_call_code.done' ||
      type === 'response.custom_tool_call_input.done' ||
      type === 'response.file_search_call.in_progress' ||
      type === 'response.file_search_call.searching' ||
      type === 'response.file_search_call.completed' ||
      type === 'response.web_search_call.in_progress' ||
      type === 'response.web_search_call.searching' ||
      type === 'response.web_search_call.completed' ||
      type === 'response.mcp_call.in_progress' ||
      type === 'response.mcp_call.completed' ||
      type === 'response.mcp_call.failed' ||
      type === 'response.mcp_list_tools.in_progress' ||
      type === 'response.mcp_list_tools.completed' ||
      type === 'response.mcp_list_tools.failed' ||
      type === 'response.code_interpreter_call.in_progress' ||
      type === 'response.code_interpreter_call.interpreting' ||
      type === 'response.code_interpreter_call.completed';
  }

  /** 上游 `extractResponseFailureMessage()`：`response.error.message ?: response.status`。 */
  private extractResponseFailureMessage(root: Record<string, Object>): string | undefined {
    const response = aiJsonObject(root, 'response');
    if (response === undefined) {
      return undefined;
    }
    const errorObject = aiJsonObject(response, 'error');
    const message = aiJsonString(errorObject, 'message');
    if (message !== undefined && message.length > 0) {
      return message;
    }
    const status = aiJsonString(response, 'status');
    return status !== undefined && status.length > 0 ? status : undefined;
  }

  /** 上游 `extractResponseIncompleteMessage()`。 */
  private extractResponseIncompleteMessage(root: Record<string, Object>): string | undefined {
    const response = aiJsonObject(root, 'response');
    if (response === undefined) {
      return undefined;
    }
    const details = aiJsonObject(response, 'incomplete_details');
    const reason = aiJsonString(details, 'reason');
    if (reason !== undefined && reason.length > 0) {
      return `OpenAI response incomplete: ${reason}`;
    }
    const status = aiJsonString(response, 'status');
    return status !== undefined && status.length > 0 ? status : undefined;
  }

  // ---------------- 请求体与请求头 ----------------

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

  private buildBody(request: AiGenerateRequest, streaming: boolean): Record<string, Object> {
    const body: Record<string, Object> = {};
    body['model'] = request.model.modelId;
    body['input'] = this.toOpenAiResponsesInput(request.messages);
    const tools = this.toOpenAiResponsesTools(request);
    if (tools.length > 0) {
      body['tools'] = tools;
    }
    const params = request.params;
    if (params.temperature !== undefined) {
      body['temperature'] = params.temperature;
    }
    if (params.maxOutputTokens !== undefined) {
      body['max_output_tokens'] = params.maxOutputTokens;
    }
    if (params.topP !== undefined) {
      body['top_p'] = params.topP;
    }
    if (aiHasReasoningCapability(request.model.capabilities)) {
      const reasoning: Record<string, Object> = {};
      reasoning['summary'] = 'auto';
      const effort = aiReasoningEffortFor(request.model.provider, params.reasoningLevel);
      if (effort !== undefined && effort.length > 0) {
        reasoning['effort'] = effort;
      }
      body['reasoning'] = reasoning;
    }
    if (streaming) {
      body['stream'] = true;
    }
    return body;
  }

  /** 上游 `toOpenAiResponsesInput()`：把每条消息展开成若干 input 条目。 */
  private toOpenAiResponsesInput(messages: AiMessage[]): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < messages.length; index++) {
      const message = messages[index];
      if (message === undefined) {
        continue;
      }
      if (message.role === AI_ROLE_TOOL) {
        const row: Record<string, Object> = {};
        row['type'] = 'function_call_output';
        row['call_id'] = message.toolCallId ?? '';
        row['output'] = message.content;
        result.push(row);
        continue;
      }
      if (message.toolCalls.length > 0) {
        if (message.content.length > 0) {
          const textRow: Record<string, Object> = {};
          textRow['role'] = 'assistant';
          textRow['content'] = message.content;
          result.push(textRow);
        }
        for (let cursor = 0; cursor < message.toolCalls.length; cursor++) {
          const call = message.toolCalls[cursor];
          if (call === undefined) {
            continue;
          }
          const callRow: Record<string, Object> = {};
          callRow['type'] = 'function_call';
          callRow['call_id'] = call.id;
          callRow['name'] = call.name;
          callRow['arguments'] = call.arguments;
          result.push(callRow);
        }
        continue;
      }
      const row: Record<string, Object> = {};
      row['role'] = message.role;
      row['content'] = message.content;
      result.push(row);
    }
    return result;
  }

  /** 上游 `toOpenAiResponsesTools()`：**扁平**结构，没有嵌套 function。 */
  private toOpenAiResponsesTools(request: AiGenerateRequest): Object[] {
    const result: Object[] = [];
    for (let index = 0; index < request.tools.length; index++) {
      const tool = request.tools[index];
      if (tool === undefined) {
        continue;
      }
      const row: Record<string, Object> = {};
      row['type'] = 'function';
      row['name'] = tool.name;
      row['description'] = tool.description;
      row['parameters'] = tool.inputSchema;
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
