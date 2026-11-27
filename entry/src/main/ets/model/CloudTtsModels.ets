/**
 * 云 TTS 引擎与请求模型，逐字段对齐上游
 * app/src/main/java/io/legado/app/domain/model/readaloud/CloudTtsModels.kt（151 行）。
 *
 * 与 HttpTts（纯 URL 源）是两套独立体系：
 * - HttpTts 走「把文本拼进 URL，服务器返回音频」，源是用户导入的 JSON；
 * - CloudTtsEngine 走「按各家官方 HTTP API 组请求体，返回音频」，源是用户在引擎页里手填的凭据。
 */

/** 上游 CloudTtsProviderType 的七家实现。 */
export enum CloudTtsProviderType {
  OpenAiSpeech = 'openai_speech',
  GeminiTts = 'gemini_tts',
  Mimo = 'mimo',
  AzureSpeech = 'azure_speech',
  AlibabaCloud = 'alibaba_cloud',
  AwsPolly = 'aws_polly',
  Volcengine = 'volcengine'
}

/** 上游 CloudTtsProviderType.entries 的声明顺序（UI 下拉按此序）。 */
export const CLOUD_TTS_PROVIDER_ORDER: CloudTtsProviderType[] = [
  CloudTtsProviderType.OpenAiSpeech,
  CloudTtsProviderType.GeminiTts,
  CloudTtsProviderType.Mimo,
  CloudTtsProviderType.AzureSpeech,
  CloudTtsProviderType.AlibabaCloud,
  CloudTtsProviderType.AwsPolly,
  CloudTtsProviderType.Volcengine
];

/** 上游 fromStorage：认不出的存储值一律退回 Mimo，不抛错。 */
export function cloudTtsProviderFromStorage(value: string): CloudTtsProviderType {
  for (let i = 0; i < CLOUD_TTS_PROVIDER_ORDER.length; i++) {
    const item: CloudTtsProviderType = CLOUD_TTS_PROVIDER_ORDER[i];
    if (item === value) {
      return item;
    }
  }
  return CloudTtsProviderType.Mimo;
}

/** 上游 CloudTtsVoiceCatalogType：音色目录从哪来。 */
export enum CloudTtsVoiceCatalogType {
  /** 内置固定列表，不需要联网拉取。 */
  BuiltIn = 'built_in',
  /** 必须联网拉取（Azure / AwsPolly）。 */
  Remote = 'remote',
  /** 内置一部分，其余联网拉取（Alibaba / Volcengine）。 */
  Partial = 'partial'
}

/** 上游 CloudTtsProviderProfile：驱动引擎编辑 sheet 的字段标签与候选值。 */
export interface CloudTtsProviderProfile {
  displayName: string;
  defaultModel: string;
  apiKeyLabel: string;
  modelLabel: string;
  modelOptions: string[];
  regionOptions: string[];
  audioFormats: string[];
  voiceCatalogType: CloudTtsVoiceCatalogType;
}

/** 七家 profile，逐字对齐上游 `val CloudTtsProviderType.profile`。 */
const OPENAI_PROFILE: CloudTtsProviderProfile = {
  displayName: 'OpenAI Speech',
  defaultModel: 'gpt-4o-mini-tts',
  apiKeyLabel: 'API Key',
  modelLabel: '模型',
  modelOptions: ['gpt-4o-mini-tts', 'gpt-4o-mini-tts-2025-12-15', 'tts-1', 'tts-1-hd'],
  regionOptions: [],
  audioFormats: ['mp3', 'opus', 'aac', 'flac', 'wav', 'pcm'],
  voiceCatalogType: CloudTtsVoiceCatalogType.BuiltIn
};

const GEMINI_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Google Gemini TTS',
  defaultModel: 'gemini-3.1-flash-tts-preview',
  apiKeyLabel: 'API Key',
  modelLabel: '模型',
  modelOptions: ['gemini-3.1-flash-tts-preview', 'gemini-2.5-flash-preview-tts', 'gemini-2.5-pro-preview-tts'],
  regionOptions: [],
  audioFormats: ['wav'],
  voiceCatalogType: CloudTtsVoiceCatalogType.BuiltIn
};

const MIMO_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Xiaomi MiMo',
  defaultModel: 'mimo-v2.5-tts',
  apiKeyLabel: 'API Key',
  modelLabel: '模型',
  modelOptions: [],
  regionOptions: [],
  audioFormats: ['wav'],
  voiceCatalogType: CloudTtsVoiceCatalogType.BuiltIn
};

const AZURE_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Microsoft Azure Speech',
  defaultModel: '',
  apiKeyLabel: 'Speech Key',
  modelLabel: '模型（可选）',
  modelOptions: [],
  regionOptions: [
    'eastasia', 'southeastasia', 'australiaeast', 'northeurope', 'westeurope',
    'eastus', 'eastus2', 'southcentralus', 'westus2', 'westus3',
    'japaneast', 'koreacentral', 'centralindia'
  ],
  audioFormats: ['mp3', 'wav', 'ogg'],
  voiceCatalogType: CloudTtsVoiceCatalogType.Remote
};

const ALIBABA_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Alibaba Cloud Model Studio',
  defaultModel: 'qwen3-tts-flash',
  apiKeyLabel: 'API Key',
  modelLabel: '模型',
  modelOptions: ['qwen3-tts-flash', 'qwen3-tts-instruct-flash'],
  regionOptions: [],
  audioFormats: ['wav'],
  voiceCatalogType: CloudTtsVoiceCatalogType.Partial
};

const AWS_POLLY_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Amazon Polly',
  defaultModel: 'neural',
  apiKeyLabel: 'Access Key ID',
  modelLabel: '合成引擎',
  modelOptions: ['standard', 'neural', 'long-form', 'generative'],
  regionOptions: [
    'us-east-1', 'us-east-2', 'us-west-2', 'ca-central-1',
    'eu-central-1', 'eu-west-1', 'eu-west-2', 'eu-west-3',
    'ap-south-1', 'ap-southeast-1', 'ap-southeast-2',
    'ap-northeast-1', 'ap-northeast-2'
  ],
  audioFormats: ['mp3', 'ogg_vorbis', 'wav'],
  voiceCatalogType: CloudTtsVoiceCatalogType.Remote
};

const VOLCENGINE_PROFILE: CloudTtsProviderProfile = {
  displayName: 'Volcengine Speech',
  defaultModel: '',
  apiKeyLabel: 'Access Token',
  modelLabel: '模型（可选）',
  modelOptions: [],
  regionOptions: [],
  audioFormats: ['mp3', 'ogg_opus', 'wav', 'pcm'],
  voiceCatalogType: CloudTtsVoiceCatalogType.Partial
};

/** 上游 `CloudTtsProviderType.profile` 扩展属性。 */
export function cloudTtsProviderProfile(provider: CloudTtsProviderType): CloudTtsProviderProfile {
  switch (provider) {
    case CloudTtsProviderType.OpenAiSpeech:
      return OPENAI_PROFILE;
    case CloudTtsProviderType.GeminiTts:
      return GEMINI_PROFILE;
    case CloudTtsProviderType.Mimo:
      return MIMO_PROFILE;
    case CloudTtsProviderType.AzureSpeech:
      return AZURE_PROFILE;
    case CloudTtsProviderType.AlibabaCloud:
      return ALIBABA_PROFILE;
    case CloudTtsProviderType.AwsPolly:
      return AWS_POLLY_PROFILE;
    case CloudTtsProviderType.Volcengine:
      return VOLCENGINE_PROFILE;
    default:
      return MIMO_PROFILE;
  }
}

/** 上游 CloudTtsEngine：一行云引擎配置。 */
export interface CloudTtsEngine {
  id: string;
  name: string;
  provider: CloudTtsProviderType;
  baseUrl: string;
  apiKey: string;
  secretKey: string;
  region: string;
  appId: string;
  model: string;
  /** 上游 optionsJson：各家私有参数（火山 cluster/uid 等），默认 "{}"。 */
  optionsJson: string;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/** ArkTS 禁止无类型对象字面量，不可变更新统一走它。 */
export function copyCloudTtsEngine(engine: CloudTtsEngine): CloudTtsEngine {
  return {
    id: engine.id, name: engine.name, provider: engine.provider,
    baseUrl: engine.baseUrl, apiKey: engine.apiKey, secretKey: engine.secretKey,
    region: engine.region, appId: engine.appId, model: engine.model,
    optionsJson: engine.optionsJson, enabled: engine.enabled,
    createdAt: engine.createdAt, updatedAt: engine.updatedAt
  };
}

/** 上游 CloudTtsVoiceDescriptor：一家 provider 暴露的一个音色。 */
export interface CloudTtsVoiceDescriptor {
  id: string;
  displayName: string;
  locale: string;
  gender: string;
  styles: string[];
  roles: string[];
  supportedModels: string[];
  sampleRate: number;
  hasSampleRate: boolean;
}

/** 造一个只填 id/displayName 的 descriptor（ArkTS 无默认参数对象，用工厂函数）。 */
export function cloudTtsVoiceDescriptor(id: string, displayName: string): CloudTtsVoiceDescriptor {
  return {
    id: id, displayName: displayName, locale: '', gender: '',
    styles: [], roles: [], supportedModels: [],
    sampleRate: 0, hasSampleRate: false
  };
}

/** 上游 CloudTtsSynthesisRequest：一次合成请求。 */
export interface CloudTtsSynthesisRequest {
  text: string;
  voiceId: string;
  locale: string;
  style: string;
  role: string;
  instructions: string;
  speed: number;
  pitch: number;
  volume: number;
  format: string;
  sampleRate: number;
  hasSampleRate: boolean;
}

/** 默认请求（speed/pitch/volume = 1，format = mp3），逐字对齐上游默认值。 */
export function defaultCloudTtsSynthesisRequest(text: string, voiceId: string): CloudTtsSynthesisRequest {
  return {
    text: text, voiceId: voiceId, locale: '', style: '', role: '', instructions: '',
    speed: 1, pitch: 1, volume: 1, format: 'mp3', sampleRate: 0, hasSampleRate: false
  };
}

/** 上游 CloudTtsAudio：合成结果。 */
export interface CloudTtsAudio {
  bytes: Uint8Array;
  format: string;
  sampleRate: number;
  hasSampleRate: boolean;
}

/** 上游 CloudTtsVoiceConfig：`traitsJson` 的落盘结构，12 个键名逐字对齐 @SerializedName。 */
export interface CloudTtsVoiceConfig {
  locale: string;
  style: string;
  role: string;
  instructions: string;
  /** null 表示「未设置」，等价于上游 Boolean? = null（消费侧按 != false 判真）。 */
  automaticEmotion: boolean | null;
  characterPersonality: boolean | null;
  thoughtPerformance: boolean | null;
  speed: number;
  pitch: number;
  volume: number;
  format: string;
  sampleRate: number;
  hasSampleRate: boolean;
}

/** 上游 CloudTtsVoiceConfig() 全默认值。 */
export function defaultCloudTtsVoiceConfig(): CloudTtsVoiceConfig {
  return {
    locale: '', style: '', role: '', instructions: '',
    automaticEmotion: null, characterPersonality: null, thoughtPerformance: null,
    speed: 1, pitch: 1, volume: 1, format: 'mp3', sampleRate: 0, hasSampleRate: false
  };
}

/** 上游 CloudTtsEmotionControl：情绪映射结果（style 与 instruction 二选一非空）。 */
export interface CloudTtsEmotionControl {
  style: string;
  instruction: string;
}
