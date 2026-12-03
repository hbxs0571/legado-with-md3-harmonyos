/**
 * `AiTextGateway` 的实现：桥接到 `ai/AiTextGateway.ets` 里已有的
 * `AiTextRepositoryImpl`，不做任何重新实现。
 *
 * 为什么是「桥接」而不是「重写」：本仓在 domain 层拆出契约之前，
 * `ai/AiTextGateway.ets` 已经按上游 `AiTextRepositoryImpl.kt` 完整实现了三家协议
 * （OpenAI / Gemini / Claude）的统一入口，且被阅读页朗读、翻译、书源 AI 等调用点使用。
 * 两份实现并存会立刻漂移，所以这里只做转发，语义完全一致。
 *
 * 上游 `AiTextGateway.kt` 只有三个方法（`generate` / `generateStream` / `fetchModels`），
 * 与本地那份一一对应；`AiStreamEmit` 两边也是同形，直接复用。
 */
import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiProviderConfig } from '../../model/AiGeneration';
import { AiStreamEmit, AiTextGateway } from '../../domain/gateway/AiTextGateway';
import { AiTextRepositoryImpl } from '../../ai/AiTextGateway';

export class AiTextGatewayImpl implements AiTextGateway {
  private delegate: AiTextRepositoryImpl = new AiTextRepositoryImpl();

  async generate(request: AiGenerateRequest): Promise<AiGenerateResponse> {
    return await this.delegate.generate(request);
  }

  async generateStream(request: AiGenerateRequest, emit: AiStreamEmit): Promise<void> {
    await this.delegate.generateStream(request, emit);
  }

  async fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]> {
    return await this.delegate.fetchModels(provider);
  }
}
