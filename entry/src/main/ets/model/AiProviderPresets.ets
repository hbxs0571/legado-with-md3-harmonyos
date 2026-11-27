/**
 * AI 服务商预设列表，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/model/AiModels.kt:52-127` 的 `AiProviderPresets.items`。
 *
 * 八个预设逐字照抄（id / name / protocol / baseUrl / modelsUrl / modelName / modelId），
 * 用户在服务商编辑页选一个预设就能把协议、地址、模型名一次填好。
 */

import { AI_PROTOCOL_ANTHROPIC, AI_PROTOCOL_OPENAI_CHAT,
  AI_PROTOCOL_OPENAI_RESPONSES } from './AiGeneration';

/** 上游 `AiProviderPreset`。 */
export interface AiProviderPreset {
  id: string;
  name: string;
  protocol: string;
  baseUrl: string;
  modelsUrl: string;
  modelName: string;
  modelId: string;
}

/** 上游 `AiProviderPresets.items`：八个预设，顺序逐条照抄。 */
export const AI_PROVIDER_PRESETS: AiProviderPreset[] = [
  {
    id: 'openai_chat',
    name: 'OpenAI',
    protocol: AI_PROTOCOL_OPENAI_CHAT,
    baseUrl: 'https://api.openai.com/v1',
    modelsUrl: 'https://api.openai.com/v1/models',
    modelName: 'GPT-4.1 mini',
    modelId: 'gpt-4.1-mini'
  },
  {
    id: 'openai_responses',
    name: 'OpenAI Responses',
    protocol: AI_PROTOCOL_OPENAI_RESPONSES,
    baseUrl: 'https://api.openai.com/v1',
    modelsUrl: 'https://api.openai.com/v1/models',
    modelName: 'GPT-4.1 mini',
    modelId: 'gpt-4.1-mini'
  },
  {
    id: 'deepseek',
    name: 'DeepSeek',
    protocol: AI_PROTOCOL_OPENAI_CHAT,
    baseUrl: 'https://api.deepseek.com',
    modelsUrl: 'https://api.deepseek.com/models',
    modelName: 'DeepSeek Chat',
    modelId: 'deepseek-chat'
  },
  {
    id: 'deepseek_anthropic',
    name: 'DeepSeek',
    protocol: AI_PROTOCOL_ANTHROPIC,
    baseUrl: 'https://api.deepseek.com/anthropic',
    modelsUrl: 'https://api.deepseek.com/models',
    modelName: 'DeepSeek Chat',
    modelId: 'deepseek-chat'
  },
  {
    id: 'xiaomi_mimo',
    name: 'Xiaomi MiMo',
    protocol: AI_PROTOCOL_OPENAI_CHAT,
    baseUrl: 'https://api.xiaomimimo.com/v1',
    modelsUrl: 'https://api.xiaomimimo.com/v1/models',
    modelName: 'MiMo V2.5 Pro',
    modelId: 'mimo-v2.5-pro'
  },
  {
    id: 'xiaomi_mimo_anthropic',
    name: 'Xiaomi MiMo',
    protocol: AI_PROTOCOL_ANTHROPIC,
    baseUrl: 'https://api.xiaomimimo.com/anthropic',
    modelsUrl: 'https://api.xiaomimimo.com/v1/models',
    modelName: 'MiMo V2.5 Pro',
    modelId: 'mimo-v2.5-pro'
  },
  {
    id: 'anthropic',
    name: 'Anthropic',
    protocol: AI_PROTOCOL_ANTHROPIC,
    baseUrl: 'https://api.anthropic.com',
    modelsUrl: 'https://api.anthropic.com/v1/models',
    modelName: 'Claude Sonnet',
    modelId: 'claude-sonnet-4-20250514'
  },
  {
    id: 'opencode_go',
    name: 'OpenCode Go',
    protocol: AI_PROTOCOL_OPENAI_CHAT,
    baseUrl: 'https://opencode.ai/zen/go/v1',
    modelsUrl: 'https://opencode.ai/zen/go/v1/models',
    modelName: 'DeepSeek V4.1 Flash',
    modelId: 'deepseek-v4-flash'
  }
];

/** 按 id 找预设。 */
export function aiProviderPresetById(id: string): AiProviderPreset | undefined {
  for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
    const preset = AI_PROVIDER_PRESETS[index];
    if (preset !== undefined && preset.id === id) {
      return preset;
    }
  }
  return undefined;
}
