/**
 * AI 协议处理器的接口与注册表，逐条对齐上游
 * `AiProtocolHandler.kt` 与 `AiProviderRegistry.kt`。
 *
 * 上游用 DI 注入一组 handler，再按 `protocols` 摊平成「协议 → handler」的映射；
 * 本地没有 DI，注册表由调用方显式构造（见 `AiProviderRegistry.defaultRegistry()`）。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiProviderConfig,
  AiStreamEvent } from '../model/AiGeneration';

/** 上游 `AiProtocolHandler`（`AiProtocolHandler.kt:9-28`）。 */
export interface AiProtocolHandler {
  /** 这个处理器负责哪些协议值（`AI_PROTOCOL_*`）。 */
  protocols: string[];

  /** 一次性生成，返回完整文本。 */
  generate(request: AiGenerateRequest): Promise<AiGenerateResponse>;

  /** 流式生成，每个增量交给 `emitEvent`。 */
  stream(request: AiGenerateRequest, emitEvent: (event: AiStreamEvent) => void): Promise<void>;

  /** 拉取服务商的可用模型列表。 */
  fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]>;
}

/** 上游 `AiProviderRegistry`（`AiProviderRegistry.kt`）：协议到处理器的查表。 */
export class AiProviderRegistry {
  private readonly handlerMap: Map<string, AiProtocolHandler> = new Map<string, AiProtocolHandler>();

  constructor(handlers: AiProtocolHandler[]) {
    for (let index = 0; index < handlers.length; index++) {
      const handler = handlers[index];
      if (handler === undefined) {
        continue;
      }
      for (let cursor = 0; cursor < handler.protocols.length; cursor++) {
        const protocol = handler.protocols[cursor];
        if (protocol !== undefined) {
          this.handlerMap.set(protocol, handler);
        }
      }
    }
  }

  /** 上游 `handlerFor(protocol)`：找不到直接抛错，不做静默降级。 */
  handlerFor(protocol: string): AiProtocolHandler {
    const handler = this.handlerMap.get(protocol);
    if (handler === undefined) {
      throw new Error(`Unsupported AI protocol: ${protocol}`);
    }
    return handler;
  }

  /** 已注册的协议值（调试与设置页展示用）。 */
  protocols(): string[] {
    const list: string[] = [];
    this.handlerMap.forEach((_handler: AiProtocolHandler, protocol: string) => {
      list.push(protocol);
    });
    return list;
  }
}
