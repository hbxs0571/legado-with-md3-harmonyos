/**
 * 下载与缓存设置页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/downloadCacheConfig/DownloadCacheConfigContract.kt`（35 行，全文）。
 */
import { DownloadCacheSettings } from '../model/settings/DownloadCacheSettings';

/**
 * 上游 `:14-19 DownloadCacheConfigDialog`：四个需要二次确认的破坏性动作。
 *
 * 上游是 enum，本地同名 enum 一一对应。
 */
export enum DownloadCacheConfigDialog {
  ClearCoverCache = 0,
  ClearMangaCache = 1,
  ClearBookCache = 2,
  ShrinkDatabase = 3
}

/**
 * 上游 `:6-12 DownloadCacheConfigUiState`（4 字段）。
 *
 * 两个 `*SizeMb` 是页面 `aboutToAppear` 里现算的缓存占用，用于在清除按钮旁显示「当前 N MB」。
 */
export interface DownloadCacheConfigUiState {
  settings: DownloadCacheSettings;
  coverCacheSizeMb: number;
  mangaCacheSizeMb: number;
  dialog: DownloadCacheConfigDialog | undefined;
}

/** 上游 `DownloadCacheConfigUiState()` 的默认值。 */
export function emptyDownloadCacheConfigUiState(): DownloadCacheConfigUiState {
  return { settings: {}, coverCacheSizeMb: 0, mangaCacheSizeMb: 0, dialog: undefined };
}

/** 上游 `:21-33 DownloadCacheConfigIntent` 11 类的判别值。 */
export type DownloadCacheConfigIntentKind =
  | 'SetThreadCount' | 'SetCacheBookThreadCount' | 'SetPreDownloadNum' | 'SetPreDownloadNumPrev'
  | 'SetBitmapCacheSize' | 'SetImageRetainNum' | 'SetUserAgent' | 'SetCronetEnabled'
  | 'ShowDialog' | 'DismissDialog' | 'ConfirmDialog';

/**
 * 上游 `DownloadCacheConfigIntent`。
 *
 * 十一类里六类带整数、一类带字符串、一类带布尔、一类带对话框枚举，两类无参。
 * 本地用一个接口 + 四个值字段承载（ArkTS 判别后不收窄，分字段省断言）。
 */
export interface DownloadCacheConfigIntent {
  kind: DownloadCacheConfigIntentKind;
  numberValue: number;
  textValue: string;
  boolValue: boolean;
  dialog: DownloadCacheConfigDialog | undefined;
}

/** 上游 `SetThreadCount(value)`。 */
export function downloadCacheIntentSetThreadCount(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetThreadCount', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetCacheBookThreadCount(value)`。 */
export function downloadCacheIntentSetCacheBookThreadCount(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetCacheBookThreadCount', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetPreDownloadNum(value)`。 */
export function downloadCacheIntentSetPreDownloadNum(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetPreDownloadNum', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetPreDownloadNumPrev(value)`。 */
export function downloadCacheIntentSetPreDownloadNumPrev(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetPreDownloadNumPrev', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetBitmapCacheSize(value)`。 */
export function downloadCacheIntentSetBitmapCacheSize(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetBitmapCacheSize', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetImageRetainNum(value)`。 */
export function downloadCacheIntentSetImageRetainNum(value: number): DownloadCacheConfigIntent {
  return { kind: 'SetImageRetainNum', numberValue: value, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `SetUserAgent(value)`。 */
export function downloadCacheIntentSetUserAgent(value: string): DownloadCacheConfigIntent {
  return { kind: 'SetUserAgent', numberValue: 0, textValue: value, boolValue: false, dialog: undefined };
}

/** 上游 `SetCronetEnabled(value)`。 */
export function downloadCacheIntentSetCronetEnabled(value: boolean): DownloadCacheConfigIntent {
  return { kind: 'SetCronetEnabled', numberValue: 0, textValue: '', boolValue: value, dialog: undefined };
}

/** 上游 `ShowDialog(dialog)`。 */
export function downloadCacheIntentShowDialog(dialog: DownloadCacheConfigDialog): DownloadCacheConfigIntent {
  return { kind: 'ShowDialog', numberValue: 0, textValue: '', boolValue: false, dialog: dialog };
}

/** 上游 `DismissDialog`。 */
export function downloadCacheIntentDismissDialog(): DownloadCacheConfigIntent {
  return { kind: 'DismissDialog', numberValue: 0, textValue: '', boolValue: false, dialog: undefined };
}

/** 上游 `ConfirmDialog`。 */
export function downloadCacheIntentConfirmDialog(): DownloadCacheConfigIntent {
  return { kind: 'ConfirmDialog', numberValue: 0, textValue: '', boolValue: false, dialog: undefined };
}

/**
 * 上游 `:35 sealed interface DownloadCacheConfigEffect` —— **空接口**。
 *
 * 本地补一支 `Message`：上游 `confirmDialog()` 里 `viewModelScope.launch(Dispatchers.IO)`
 * 没有 try/catch，清理失败时异常直接抛到协程作用域、界面毫无反馈；本地要告诉用户
 * 「已清理 / 清理失败」。属 `docs/CODE-CONVENTIONS.md` 第十节允许的错误处理文案，
 * 不改上游任何字段与语义。
 */
export type DownloadCacheConfigEffectKind = 'Message';

export interface DownloadCacheConfigEffect {
  kind: DownloadCacheConfigEffectKind;
  message: string;
}

/** 本地提示工厂（上游无对应物）。 */
export function downloadCacheEffectMessage(message: string): DownloadCacheConfigEffect {
  return { kind: 'Message', message: message };
}

/** 清理与压缩动作的结果文案，集中定义避免散落页面。 */
export const DOWNLOAD_CACHE_COVER_CLEARED: string = '封面缓存已清理';
export const DOWNLOAD_CACHE_COVER_CLEAR_FAILED: string = '封面缓存清理失败';
export const DOWNLOAD_CACHE_MANGA_CLEARED: string = '漫画缓存已清理';
export const DOWNLOAD_CACHE_MANGA_CLEAR_FAILED: string = '漫画缓存清理失败';
export const DOWNLOAD_CACHE_BOOK_CLEARED: string = '已清理应用内正文副本与章节缓存';
export const DOWNLOAD_CACHE_BOOK_CLEAR_FAILED: string = '清理缓存失败';
export const DOWNLOAD_CACHE_SHRUNK: string = '数据库已压缩';
export const DOWNLOAD_CACHE_SHRINK_FAILED: string = '数据库压缩失败';
