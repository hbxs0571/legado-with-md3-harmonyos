/**
 * 流式工具调用累积器，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/AiChatGenerationUseCase.kt:265-400` 的 `ToolTraceBuilder`。
 *
 * 为什么需要它：三家协议吐 tool_call 的方式各不相同——
 * OpenAI Chat 每块带 `index`、首块带 `id`/`name`，后续块只带 `arguments` 碎片；
 * OpenAI Responses 首块给 `call_id`、完成事件才给完整 `arguments`；
 * Anthropic 在 `content_block_start` 给 id/name、`input_json_delta` 给 `partial_json` 碎片。
 * 因此必须按「id 或 index 归并 + 字符串拼接」把碎片还原成完整调用。
 *
 * 归并键规则（与上游逐行一致）：
 * ① 本块带 id → 用 id，并记下 `index → id` 的映射；
 * ② 本块不带 id 但带 index → 用映射里的 id，没有就用 `tool_index_<index>`；
 * ③ 都不带 → `tool_<calls.size + 1>`；
 * ④ 若最终算出的 id 已被「已有结果」的调用占用，则加 `_<calls.size + 1>` 后缀另起一条
 *    （同一轮里模型可能对同一个 id 连发两次，第二次必须是新调用）。
 */

import { AiStreamEvent } from '../model/AiGeneration';
import { AiToolCall } from '../model/AiAssistant';
import { AiMessagePart, AiPartBookResult, AiPartTool, aiPartBookResult, aiPartTool,
  AI_APPROVAL_AUTO, AI_APPROVAL_PENDING } from '../model/AiMessageParts';

/** 单条工具调用的累积状态（上游 `ToolCallTrace`）。 */
interface ToolCallTrace {
  id: string;
  rawType: string;
  name: string;
  arguments: string;
  result?: string;
}

/** 流式工具调用累积器。 */
export class ToolTraceBuilder {
  private calls: Map<string, ToolCallTrace> = new Map<string, ToolCallTrace>();
  /** 保持插入顺序的 id 列表（ArkTS 的 Map 迭代顺序虽稳定，但显式维护更安全）。 */
  private order: string[] = [];
  private indexKeys: Map<number, string> = new Map<number, string>();

  /** 上游 `beginResponse()`：每轮开头清掉 index 映射（但保留已累积的调用）。 */
  beginResponse(): void {
    this.indexKeys.clear();
  }

  /**
   * 上游 `append(event)`：吃掉一个 tool_call delta，返回当前可读的工具区摘要。
   * 返回的字符串只是给 UI 兜底展示用的，真正结构化数据在 `toParts()`。
   */
  append(event: AiStreamEvent): string {
    const rawId = event.id;
    const eventId = rawId !== undefined && rawId.length > 0 ? rawId : undefined;
    const index = event.index;
    if (eventId !== undefined && index !== undefined) {
      this.indexKeys.set(index, eventId);
    }
    let baseId: string;
    if (eventId !== undefined) {
      baseId = eventId;
    } else if (index !== undefined) {
      const mapped = this.indexKeys.get(index);
      baseId = mapped !== undefined ? mapped : `tool_index_${index}`;
    } else {
      baseId = `tool_${this.calls.size + 1}`;
    }
    const existing = this.calls.get(baseId);
    const id = eventId === undefined && existing !== undefined && existing.result !== undefined
      ? `${baseId}_${this.calls.size + 1}` : baseId;
    let call = this.calls.get(id);
    if (call === undefined) {
      call = { id: id, rawType: event.rawType ?? '', name: '', arguments: '' };
      this.calls.set(id, call);
      this.order.push(id);
    }
    const name = event.name;
    if (name !== undefined && name.length > 0) {
      call.name = name;
    }
    const argumentsDelta = event.argumentsDelta;
    if (argumentsDelta !== undefined && argumentsDelta.length > 0) {
      call.arguments = call.arguments + argumentsDelta;
    }
    if (call.rawType.length === 0) {
      call.rawType = event.rawType ?? '';
    }
    return this.toString();
  }

  /** 上游 `appendResult(id, result)`：把执行结果写回对应调用。 */
  appendResult(id: string, result: string): string {
    const call = this.calls.get(id);
    if (call !== undefined) {
      call.result = result;
    }
    return this.toString();
  }

  /**
   * 上游 `pendingToolCalls()`：还没结果的调用，且必须有名字（没名字说明 delta 没拼完，丢掉）。
   * `arguments` 为空时补 `{}`——模型经常对无参工具只发空串。
   */
  pendingToolCalls(): AiToolCall[] {
    const result: AiToolCall[] = [];
    for (let index = 0; index < this.order.length; index++) {
      const id = this.order[index];
      if (id === undefined) {
        continue;
      }
      const call = this.calls.get(id);
      if (call === undefined || call.result !== undefined) {
        continue;
      }
      if (call.name.length === 0) {
        continue;
      }
      result.push({
        id: call.id,
        name: call.name,
        arguments: call.arguments.length > 0 ? call.arguments : '{}'
      });
    }
    return result;
  }

  /** 上游 `toParts()`：全部调用（含已执行的）转成 Tool 分段。 */
  toParts(): AiMessagePart[] {
    const parts: AiMessagePart[] = [];
    for (let index = 0; index < this.order.length; index++) {
      const id = this.order[index];
      if (id === undefined) {
        continue;
      }
      const call = this.calls.get(id);
      if (call === undefined || call.name.length === 0) {
        continue;
      }
      const tool: AiPartTool = aiPartTool(call.id, call.name,
        call.arguments.length > 0 ? call.arguments : '{}', call.result ?? '',
        call.result === undefined ? AI_APPROVAL_PENDING : AI_APPROVAL_AUTO,
        call.rawType.length > 0 ? call.rawType : 'tool_call', undefined);
      parts.push(tool);
    }
    return parts;
  }

  /**
   * 上游 `bookResults()`：从工具输出里抽出书卡数据。
   * `search_books` 的输出是 `{books: [...]}`，其余工具是 `{book: {...}}`，两处都要扫。
   * 按 `bookUrl` 去重且先到先得（`putIfAbsent`）。
   */
  bookResults(): AiMessagePart[] {
    const books: Map<string, AiPartBookResult> = new Map<string, AiPartBookResult>();
    const order: string[] = [];
    for (let index = 0; index < this.order.length; index++) {
      const id = this.order[index];
      if (id === undefined) {
        continue;
      }
      const call = this.calls.get(id);
      if (call === undefined || call.result === undefined) {
        continue;
      }
      let root: Record<string, Object> | undefined = undefined;
      try {
        root = JSON.parse(call.result) as Record<string, Object>;
      } catch (_) {
        continue;
      }
      if (root === undefined) {
        continue;
      }
      const booksValue = root['books'];
      if (Array.isArray(booksValue)) {
        const list = booksValue as Object[];
        for (let cursor = 0; cursor < list.length; cursor++) {
          const element = list[cursor];
          if (element === undefined || element === null || typeof element !== 'object') {
            continue;
          }
          const part = toBookResultPart(element as Record<string, Object>);
          if (part !== undefined && !books.has(part.bookUrl)) {
            books.set(part.bookUrl, part);
            order.push(part.bookUrl);
          }
        }
      }
      const bookValue = root['book'];
      if (bookValue !== undefined && bookValue !== null && typeof bookValue === 'object' &&
        !Array.isArray(bookValue)) {
        const part = toBookResultPart(bookValue as Record<string, Object>);
        if (part !== undefined && !books.has(part.bookUrl)) {
          books.set(part.bookUrl, part);
          order.push(part.bookUrl);
        }
      }
    }
    const result: AiMessagePart[] = [];
    for (let index = 0; index < order.length; index++) {
      const key = order[index];
      if (key !== undefined) {
        const part = books.get(key);
        if (part !== undefined) {
          result.push(part);
        }
      }
    }
    return result;
  }

  /** 上游 `toString()`：把当前工具区渲染成人类可读文本（给 UI 兜底展示）。 */
  toString(): string {
    const blocks: string[] = [];
    for (let index = 0; index < this.order.length; index++) {
      const id = this.order[index];
      if (id === undefined) {
        continue;
      }
      const call = this.calls.get(id);
      if (call === undefined) {
        continue;
      }
      let block = `Tool: ${call.name.length > 0 ? call.name
        : (call.rawType.length > 0 ? call.rawType : call.id)}\nID: ${call.id}`;
      if (call.arguments.length > 0) {
        block += `\n${call.arguments}`;
      }
      if (call.result !== undefined && call.result.length > 0) {
        block += `\nResult: ${call.result.substring(0, 2000)}`;
      }
      blocks.push(block);
    }
    return blocks.join('\n\n');
  }
}

/** 上游 `JsonObject.toBookResultPart()`：把工具输出里的一段书信息转成书卡分段。 */
function toBookResultPart(raw: Record<string, Object>): AiPartBookResult | undefined {
  const bookUrlValue = raw['bookUrl'];
  if (typeof bookUrlValue !== 'string' || bookUrlValue.length === 0) {
    return undefined;
  }
  const nameValue = raw['name'];
  const authorValue = raw['author'];
  return aiPartBookResult(bookUrlValue,
    typeof nameValue === 'string' ? nameValue : '',
    typeof authorValue === 'string' ? authorValue : '',
    readOptional(raw, 'origin'), readOptional(raw, 'coverPath'),
    readOptional(raw, 'latestChapterTitle'), readOptional(raw, 'currentChapterTitle'),
    readOptional(raw, 'intro'));
}

/** 从 `Record` 里取可选字符串。 */
function readOptional(raw: Record<string, Object>, key: string): string | undefined {
  const value = raw[key];
  return typeof value === 'string' ? value : undefined;
}
