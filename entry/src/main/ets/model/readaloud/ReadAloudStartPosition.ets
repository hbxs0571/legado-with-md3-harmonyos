/**
 * 朗读起点与系统音色参数，对齐上游
 * `domain/model/readaloud/ReadAloudStartPosition.kt` 与 `SystemTtsVoiceConfig.kt`。
 */

/** 上游 `ReadAloudStartPosition`：朗读起点（页号 + 页内偏移）。 */
export interface ReadAloudStartPosition {
  pageIndex: number;
  offsetInPage: number;
}

/**
 * 上游 `resolveReadAloudStartPosition`：把「页号 + 页内偏移」和「章内绝对位置」统一成
 * 一个起点。给了绝对位置就以它为准（页码由 `pageIndexAt` 反查、页内偏移由
 * `pageStart` 相减），没给就原样返回页号并只把偏移夹到非负。
 */
export function resolveReadAloudStartPosition(
  requestedPageIndex: number,
  requestedOffsetInPage: number,
  requestedChapterPosition: number | null,
  pageIndexAt: (chapterPosition: number) => number,
  pageStart: (pageIndex: number) => number
): ReadAloudStartPosition {
  if (requestedChapterPosition === null) {
    return {
      pageIndex: requestedPageIndex,
      offsetInPage: Math.max(0, requestedOffsetInPage)
    };
  }
  const pageIndex = pageIndexAt(requestedChapterPosition);
  return {
    pageIndex: pageIndex,
    offsetInPage: Math.max(0, requestedChapterPosition - pageStart(pageIndex))
  };
}

/**
 * 上游 `SystemTtsVoiceConfig`：系统 TTS 音色 `traitsJson` 的落盘结构。
 * 上游用 `@SerializedName` 把键名钉死成 `speechRate`/`pitch`，本地照抄这两个键名，
 * 保证 Android 备份里的 `traitsJson` 能直接读回来。
 *
 * 两个字段在上游都是 `Float?`：ArkTS 无可空基本类型，故用「值 + `has*`」两字段。
 */
export interface SystemTtsVoiceConfig {
  speechRate: number;
  hasSpeechRate: boolean;
  pitch: number;
  hasPitch: boolean;
}

/** 上游 `SystemTtsVoiceConfig()`：两个字段都为 null。 */
export function emptySystemTtsVoiceConfig(): SystemTtsVoiceConfig {
  return { speechRate: 0, hasSpeechRate: false, pitch: 0, hasPitch: false };
}

/** 序列化成上游 `traitsJson` 的键名（`speechRate`/`pitch`，null 不出现在 JSON 里）。 */
export function systemTtsVoiceConfigToJson(config: SystemTtsVoiceConfig): string {
  const payload: Record<string, number> = {};
  if (config.hasSpeechRate) {
    payload['speechRate'] = config.speechRate;
  }
  if (config.hasPitch) {
    payload['pitch'] = config.pitch;
  }
  return JSON.stringify(payload);
}

/** 从上游 `traitsJson` 读回；非法或缺失的键当作 null（`has*` 为 false）。 */
export function systemTtsVoiceConfigFromJson(json: string): SystemTtsVoiceConfig {
  const config = emptySystemTtsVoiceConfig();
  if (json.length === 0) {
    return config;
  }
  let parsed: Record<string, Object> | null = null;
  try {
    parsed = JSON.parse(json) as Record<string, Object>;
  } catch (_) {
    return config;
  }
  if (parsed === null) {
    return config;
  }
  const speechRate = parsed['speechRate'];
  if (typeof speechRate === 'number' && Number.isFinite(speechRate)) {
    config.speechRate = speechRate;
    config.hasSpeechRate = true;
  }
  const pitch = parsed['pitch'];
  if (typeof pitch === 'number' && Number.isFinite(pitch)) {
    config.pitch = pitch;
    config.hasPitch = true;
  }
  return config;
}
