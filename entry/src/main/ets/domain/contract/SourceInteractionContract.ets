/**
 * 书源脚本交互的两个确认域的状态契约。
 *
 * 逐项对齐上游：
 * - `ui/association/OpenUrlConfirmViewModel.kt`（41 行，全文）
 * - `ui/association/VerificationCodeViewModel.kt`（37 行，全文）
 *
 * 两个上游类几乎同形：一组只读的请求参数 + `disableSource` / `deleteSource` 两个动作，
 * 动作完成后回调。差别只有 OpenUrl 多 `uri` / `mimeType` 两个字段。
 *
 * 上游用 `Bundle` 传参（`initData(arguments)`），本地没有 Intent/Bundle 这一层，
 * 改成「宿主构造请求对象 → 容器的 `initialize(request)` 灌进去」。请求对象本身是
 * `bookSource/SourceInteractionHost.ets` 里的 `SourceOpenUrlRequest` /
 * `SourceVerificationRequest`（引擎端口已经在用它们），容器直接吃同一份类型，
 * 不另造一份等价物。
 *
 * `sourceType` 取值对齐上游 `constant/SourceType.kt`：`book = 0`、`rss = 1`。
 */
import { SourceOpenUrlRequest, SourceVerificationRequest } from '../../bookSource/SourceInteractionHost';

/** 上游 `SourceType.book`。 */
export const SOURCE_TYPE_BOOK: number = 0;
/** 上游 `SourceType.rss`。 */
export const SOURCE_TYPE_RSS: number = 1;

/**
 * 上游 `OpenUrlConfirmViewModel` 的字段（5 个）。
 *
 * `uri` / `mimeType` 在本地不参与界面判断（对话框只展示 `url` 与 `sourceName`），
 * 但上游把它们存下来是有原因的：`mimeType` 决定 `Intent.ACTION_VIEW` 的过滤器，
 * `uri` 是真正被打开的目标。本地 `SourceOpenUrlRequest` 里对应 `url` / `mimeType`，
 * 这里如实保留 `uri` 字段以免与上游字段表脱节。
 */
export interface OpenUrlConfirmUiState {
  /** 上游 `uri`。 */
  uri: string;
  /** 上游 `mimeType`，可为空串（上游是 `String?`）。 */
  mimeType: string;
  /** 上游 `sourceOrigin`（书源 key）。 */
  sourceOrigin: string;
  /** 上游 `sourceName`。 */
  sourceName: string;
  /** 上游 `sourceType`。 */
  sourceType: number;
}

/** 上游 `OpenUrlConfirmViewModel` 的初值（字段全空，`sourceType = SourceType.book`）。 */
export function emptyOpenUrlConfirmUiState(): OpenUrlConfirmUiState {
  return {
    uri: '',
    mimeType: '',
    sourceOrigin: '',
    sourceName: '',
    sourceType: SOURCE_TYPE_BOOK
  };
}

/** 从引擎端口抛出的请求构造状态（替代上游 `initData(arguments)`）。 */
export function openUrlConfirmUiStateOf(request: SourceOpenUrlRequest): OpenUrlConfirmUiState {
  return {
    uri: request.url,
    mimeType: request.mimeType,
    sourceOrigin: request.sourceUrl,
    sourceName: request.sourceName,
    sourceType: SOURCE_TYPE_BOOK
  };
}

/** 上游 `OpenUrlConfirmIntentKind`：两个动作 + 一个「用户关闭对话框」。 */
export type OpenUrlConfirmIntentKind =
  'DisableSource' | 'DeleteSource' | 'Cancel';

/**
 * 上游没有 Intent 层（`disableSource(block)` 由 DialogFragment 直接调）。
 * 本地补一层，是为了让「禁用源 / 删除源 / 取消」三个动作统一从界面发出，
 * 容器再决定「动作成功后是否继续关闭对话框」。
 */
export interface OpenUrlConfirmIntent {
  kind: OpenUrlConfirmIntentKind;
}

export function openUrlConfirmIntentDisableSource(): OpenUrlConfirmIntent {
  return { kind: 'DisableSource' };
}

export function openUrlConfirmIntentDeleteSource(): OpenUrlConfirmIntent {
  return { kind: 'DeleteSource' };
}

export function openUrlConfirmIntentCancel(): OpenUrlConfirmIntent {
  return { kind: 'Cancel' };
}

/**
 * 上游 `disableSource(block)` / `deleteSource(block)` 的 `block` 回调。
 * 本地用 Effect 表达：动作成功 → 界面关框；动作失败 → 界面提示原因。
 */
export type OpenUrlConfirmEffectKind = 'SourceDisabled' | 'SourceDeleted' | 'SourceActionFailed';

export interface OpenUrlConfirmEffect {
  kind: OpenUrlConfirmEffectKind;
  /** 失败原因（`SourceActionFailed` 时有值）。 */
  message: string;
}

export function openUrlConfirmEffectSourceDisabled(): OpenUrlConfirmEffect {
  return { kind: 'SourceDisabled', message: '' };
}

export function openUrlConfirmEffectSourceDeleted(): OpenUrlConfirmEffect {
  return { kind: 'SourceDeleted', message: '' };
}

export function openUrlConfirmEffectSourceActionFailed(message: string): OpenUrlConfirmEffect {
  return { kind: 'SourceActionFailed', message };
}

/**
 * 上游 `VerificationCodeViewModel` 的字段（3 个）。
 *
 * 上游 `sourceType` 是 `private`（界面用不到），本地容器同样不对外暴露，
 * 但仍要存在——`disableSource` / `deleteSource` 靠它区分书源与 RSS 源。
 */
export interface VerificationCodeUiState {
  /** 上游 `sourceOrigin`（书源 key）。 */
  sourceOrigin: string;
  /** 上游 `sourceName`。 */
  sourceName: string;
  /** 上游 `imageUrl`：data URI 或 http(s) 地址。 */
  imageUrl: string;
}

/** 上游 `VerificationCodeViewModel` 的初值。 */
export function emptyVerificationCodeUiState(): VerificationCodeUiState {
  return {
    sourceOrigin: '',
    sourceName: '',
    imageUrl: ''
  };
}

/** 从引擎端口抛出的请求构造状态（替代上游 `initData(arguments)`）。 */
export function verificationCodeUiStateOf(request: SourceVerificationRequest): VerificationCodeUiState {
  return {
    sourceOrigin: request.sourceUrl,
    sourceName: request.sourceName,
    imageUrl: request.imageUrl
  };
}

/** 上游同形：两个动作 + 提交验证码 + 取消。 */
export type VerificationCodeIntentKind =
  'SubmitCode' | 'DisableSource' | 'DeleteSource' | 'Cancel';

export interface VerificationCodeIntent {
  kind: VerificationCodeIntentKind;
  /** `SubmitCode` 时的验证码文本。 */
  code: string;
}

export function verificationCodeIntentSubmitCode(code: string): VerificationCodeIntent {
  return { kind: 'SubmitCode', code };
}

export function verificationCodeIntentDisableSource(): VerificationCodeIntent {
  return { kind: 'DisableSource', code: '' };
}

export function verificationCodeIntentDeleteSource(): VerificationCodeIntent {
  return { kind: 'DeleteSource', code: '' };
}

export function verificationCodeIntentCancel(): VerificationCodeIntent {
  return { kind: 'Cancel', code: '' };
}

export type VerificationCodeEffectKind =
  'SubmitCode' | 'SourceDisabled' | 'SourceDeleted' | 'SourceActionFailed';

export interface VerificationCodeEffect {
  kind: VerificationCodeEffectKind;
  /** `SubmitCode` 时的验证码；`SourceActionFailed` 时的失败原因。 */
  value: string;
}

export function verificationCodeEffectSubmitCode(code: string): VerificationCodeEffect {
  return { kind: 'SubmitCode', value: code };
}

export function verificationCodeEffectSourceDisabled(): VerificationCodeEffect {
  return { kind: 'SourceDisabled', value: '' };
}

export function verificationCodeEffectSourceDeleted(): VerificationCodeEffect {
  return { kind: 'SourceDeleted', value: '' };
}

export function verificationCodeEffectSourceActionFailed(message: string): VerificationCodeEffect {
  return { kind: 'SourceActionFailed', value: message };
}
