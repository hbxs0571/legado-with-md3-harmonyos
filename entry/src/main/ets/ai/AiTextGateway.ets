/**
 * 文本生成网关接口与默认实现，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/gateway/AiTextGateway.kt` +
 * `app/src/main/java/io/legado/app/data/repository/AiTextRepositoryImpl.kt`。
 *
 * 上游 `generateStream` 是 Flow；本地是 async/await，因此改成「传一个事件回调进去」，
 * 语义等价（都是边生成边吐事件），调用方在回调里更新 UI 即可。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiProviderConfig,
  AiStreamEvent } from '../model/AiGeneration';
import { AiProtocolHandler, AiProviderRegistry } from './AiProtocolHandler';
import { defaultAiProviderRegistry } from './AiProviderRegistry';

/** 流式事件回调。 */
export type AiStreamEmit = (event: AiStreamEvent) => void;

/** 文本生成网关：三家协议统一入口。 */
export interface AiTextGateway {
  /** 一次性生成（不流式）。 */
  generate(request: AiGenerateRequest): Promise<AiGenerateResponse>;
  /** 流式生成，每个事件通过 `emit` 抛出。 */
  generateStream(request: AiGenerateRequest, emit: AiStreamEmit): Promise<void>;
  /** 拉取该服务商可用的模型列表。 */
  fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]>;
}

/**
 * 上游 `AiTextRepositoryImpl`：按 `request.model.provider.protocol` 选 handler。
 *
 * 上游把 `runCatching` 的 `Result` 一路往外传；本地没有 `Result` 类型，
 * 直接用异常——调用方 try/catch 即可，失败语义完全一样。
 */
export class AiTextRepositoryImpl implements AiTextGateway {
  private registry: AiProviderRegistry;

  constructor(registry?: AiProviderRegistry) {
    this.registry = registry !== undefined ? registry : defaultAiProviderRegistry();
  }

  async generate(request: AiGenerateRequest): Promise<AiGenerateResponse> {
    const handler: AiProtocolHandler = this.registry.handlerFor(request.model.provider.protocol);
    return await handler.generate(request);
  }

  async generateStream(request: AiGenerateRequest, emit: AiStreamEmit): Promise<void> {
    const handler: AiProtocolHandler = this.registry.handlerFor(request.model.provider.protocol);
    await handler.stream(request, emit);
  }

  async fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]> {
    const handler: AiProtocolHandler = this.registry.handlerFor(provider.protocol);
    return await handler.fetchModels(provider);
  }
}

/** 进程级共享实例（handler 无状态，共享即可）。 */
let sharedGateway: AiTextRepositoryImpl | undefined = undefined;

/** 取共享的文本生成网关。 */
export function aiTextGateway(): AiTextGateway {
  if (sharedGateway === undefined) {
    sharedGateway = new AiTextRepositoryImpl();
  }
  return sharedGateway;
}
