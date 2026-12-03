/**
 * 翻译设置页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/translation/TranslationConfigContract.kt`（17 行，全文）：
 * `TranslationConfigUiState`（1 字段）/ `TranslationConfigIntent`（3 类）/ `TranslationConfigEffect`（空）。
 */
import { TranslationSettings } from '../model/settings/TranslationSettings';

/** 上游 `:6-9 TranslationConfigUiState`：只有一份设置快照。 */
export interface TranslationConfigUiState {
  settings: TranslationSettings;
}

/** 上游 `TranslationConfigUiState()` 的默认值：设置全空（各字段按 `?` 缺省）。 */
export function emptyTranslationConfigUiState(): TranslationConfigUiState {
  return { settings: {} };
}

/** 上游 `:11-15 TranslationConfigIntent` 三类的判别值。 */
export type TranslationConfigIntentKind = 'SetProvider' | 'SetTargetLanguage' | 'SetMaxCharsPerChunk';

/**
 * 上游 `TranslationConfigIntent`：三个动作，各自带一个值。
 *
 * 三类参数类型不同（两个字符串、一个整数），本地用一个接口 + 两个值字段承载 ——
 * ArkTS 联合类型无法在判别后自动收窄，分开字段反而省一次 `as` 断言。
 */
export interface TranslationConfigIntent {
  kind: TranslationConfigIntentKind;
  /** 仅 `SetProvider` / `SetTargetLanguage` 使用。 */
  textValue: string;
  /** 仅 `SetMaxCharsPerChunk` 使用。 */
  numberValue: number;
}

/** 上游 `SetProvider(value)`。 */
export function translationConfigIntentSetProvider(value: string): TranslationConfigIntent {
  return { kind: 'SetProvider', textValue: value, numberValue: 0 };
}

/** 上游 `SetTargetLanguage(value)`。 */
export function translationConfigIntentSetTargetLanguage(value: string): TranslationConfigIntent {
  return { kind: 'SetTargetLanguage', textValue: value, numberValue: 0 };
}

/** 上游 `SetMaxCharsPerChunk(value)`。 */
export function translationConfigIntentSetMaxCharsPerChunk(value: number): TranslationConfigIntent {
  return { kind: 'SetMaxCharsPerChunk', textValue: '', numberValue: value };
}

/**
 * 上游 `:16 sealed interface TranslationConfigEffect` —— **空接口，一支都没有**。
 *
 * 本地按「上游没有 Effect 的不建」的既定口径（批计划 `architecture-batch-plan.md:124`）
 * 只导出一个占位类型，方便调用方统一签名，不给它任何字段。
 */
export interface TranslationConfigEffect {
  kind: string;
}
