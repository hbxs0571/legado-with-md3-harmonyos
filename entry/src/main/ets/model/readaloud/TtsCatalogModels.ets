/**
 * TTS 引擎描述与原生音色，对齐上游 `domain/model/readaloud/TtsCatalogModels.kt`。
 *
 * 这里描述的是「引擎」和「引擎自带、尚未被用户存成预设的音色」两层：
 * `TtsEngineDescriptor` 是引擎本身（系统 / 云 / HTTP 三选一），
 * `TtsNativeVoice` 是引擎侧查到的音色，只有用户选中后才会落成 `ReadAloudVoice` 预设。
 */

/** 上游 `TtsEngineKind`：引擎三类。 */
export type TtsEngineKind = 'system' | 'cloud' | 'http';

/** 上游 `TtsEngineKind.System`。 */
export const TTS_ENGINE_KIND_SYSTEM: TtsEngineKind = 'system';
/** 上游 `TtsEngineKind.Cloud`。 */
export const TTS_ENGINE_KIND_CLOUD: TtsEngineKind = 'cloud';
/** 上游 `TtsEngineKind.Http`。 */
export const TTS_ENGINE_KIND_HTTP: TtsEngineKind = 'http';

/** 上游 `TtsEngineDescriptor`：一个已配置的合成引擎。 */
export interface TtsEngineDescriptor {
  /** 引擎 id：系统为固定串、云为 `cloud_tts_engines.id`、HTTP 为 `httpTTS.id`。 */
  id: string;
  kind: TtsEngineKind;
  /** 引擎所属的「源」id（HTTP 源 id / 云 provider 名），系统引擎为空串。 */
  sourceId: string;
  displayName: string;
  /** provider 名，仅云引擎有。 */
  providerName: string;
  /** 引擎是否支持在线拉取音色目录。 */
  supportsVoiceDiscovery: boolean;
  /** 需要登录时给出的登录地址。 */
  loginUrl: string;
}

/** 上游 `TtsEngineDescriptor` 的构造（ArkTS 接口无默认值，故给工厂）。 */
export function ttsEngineDescriptor(id: string, kind: TtsEngineKind, sourceId: string,
  displayName: string): TtsEngineDescriptor {
  return {
    id: id,
    kind: kind,
    sourceId: sourceId,
    displayName: displayName,
    providerName: '',
    supportsVoiceDiscovery: false,
    loginUrl: ''
  };
}

/**
 * 上游 `TtsNativeVoice`：引擎侧的一个音色，尚未落成用户预设。
 *
 * 上游 `quality`/`latency`/`sampleRate` 是 `Int?`。ArkTS 没有可空基本类型，
 * 本地统一用「值 + `has*` 标记」两字段表达（与 `CloudTtsModels.ets` 的 sampleRate 同口径）。
 */
export interface TtsNativeVoice {
  id: string;
  engineId: string;
  displayName: string;
  locale: string;
  gender: string;
  quality: number;
  hasQuality: boolean;
  latency: number;
  hasLatency: boolean;
  requiresNetwork: boolean;
  styles: string[];
  roles: string[];
  supportedModels: string[];
  sampleRate: number;
  hasSampleRate: boolean;
}

/** 上游 `TtsNativeVoice` 的构造：只给必填三项，其余取上游默认值。 */
export function ttsNativeVoice(id: string, engineId: string, displayName: string): TtsNativeVoice {
  return {
    id: id,
    engineId: engineId,
    displayName: displayName,
    locale: '',
    gender: '',
    quality: 0,
    hasQuality: false,
    latency: 0,
    hasLatency: false,
    requiresNetwork: false,
    styles: [],
    roles: [],
    supportedModels: [],
    sampleRate: 0,
    hasSampleRate: false
  };
}
