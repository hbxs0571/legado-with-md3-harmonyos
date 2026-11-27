/**
 * 协议处理器注册表，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/AiProviderRegistry.kt` 的装配部分。
 *
 * 上游靠 Hilt 把三个 handler 注入 registry；本地没有 DI，用 `defaultAiProviderRegistry()`
 * 显式装配一次（幂等，重复调用返回同一个实例）。
 */

import { AiProviderRegistry } from './AiProtocolHandler';
import { OpenAiChatHandler } from './OpenAiChatHandler';
import { OpenAiResponsesHandler } from './OpenAiResponsesHandler';
import { AnthropicHandler } from './AnthropicHandler';

let registry: AiProviderRegistry | null = null;

/** 取全局注册表（三个协议处理器各一份）。 */
export function defaultAiProviderRegistry(): AiProviderRegistry {
  if (registry === null) {
    registry = new AiProviderRegistry([
      new OpenAiChatHandler(),
      new OpenAiResponsesHandler(),
      new AnthropicHandler()
    ]);
  }
  return registry;
}
