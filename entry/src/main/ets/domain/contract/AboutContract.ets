/**
 * 关于页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/about/AboutContract.kt`（49 行，全文）。
 */
import { CrashLogFile } from '../../data/repository/CrashLogRepository';

/**
 * 上游 `:25 UpdateMode`：更新弹层是「直接升级」还是「看更新日志」。
 *
 * 同一份 `UpdateInfo` 两种用途，靠这个枚举区分弹层按钮。
 */
export enum UpdateMode {
  UPDATE = 0,
  VIEW_LOG = 1
}

/**
 * 上游 `:19-22 Update`：更新弹层。
 *
 * `updateInfo` 上游是 `AppUpdate.UpdateInfo`；本地对应物在
 * `lib/AppUpdate.ets`，这里只保留字段引用，避免契约层反向依赖更新逻辑。
 */
export interface AboutSheetUpdateInfo {
  versionName: string;
  versionCode: number;
  changelog: string;
  downloadUrl: string;
  /** 上游 `UpdateInfo` 里的包名，用于校验下载到的是不是同一个包。 */
  packageName: string;
}

/**
 * 上游 `:15-23 AboutSheet`：四个分支（None / Markdown / CrashLogs / Update）。
 *
 * ArkTS 没有 sealed interface，用判别字段 + 单一接口承载。
 * `kind === 'None'` 时其余字段无意义。
 */
export interface AboutSheet {
  kind: string;
  /** 仅 `Markdown`。 */
  title: string;
  /** 仅 `Markdown`。 */
  content: string;
  /** 仅 `Update`。 */
  updateInfo: AboutSheetUpdateInfo | undefined;
  /** 仅 `Update`，默认 `UpdateMode.UPDATE`。 */
  mode: UpdateMode;
}

/** 上游 `AboutSheet.None`。 */
export function aboutSheetNone(): AboutSheet {
  return {
    kind: 'None', title: '', content: '', updateInfo: undefined, mode: UpdateMode.UPDATE
  };
}

/** 上游 `AboutSheet.Markdown(title, content)`。 */
export function aboutSheetMarkdown(title: string, content: string): AboutSheet {
  return {
    kind: 'Markdown', title: title, content: content, updateInfo: undefined, mode: UpdateMode.UPDATE
  };
}

/** 上游 `AboutSheet.CrashLogs`。 */
export function aboutSheetCrashLogs(): AboutSheet {
  return {
    kind: 'CrashLogs', title: '', content: '', updateInfo: undefined, mode: UpdateMode.UPDATE
  };
}

/** 上游 `AboutSheet.Update(updateInfo, mode = UPDATE)`。 */
export function aboutSheetUpdate(updateInfo: AboutSheetUpdateInfo,
  mode: UpdateMode): AboutSheet {
  return { kind: 'Update', title: '', content: '', updateInfo: updateInfo, mode: mode };
}

/**
 * 上游 `:27-29 AboutDialog`：目前只有「检查更新中」一支。
 *
 * 上游用 `null` 表示没有对话框，本地用 `undefined`。
 */
export interface AboutDialog {
  kind: string;
}

/** 上游 `AboutDialog.CheckingUpdate`。 */
export function aboutDialogCheckingUpdate(): AboutDialog {
  return { kind: 'CheckingUpdate' };
}

/**
 * 上游 `:7-13 AboutUiState`（4 字段）。
 *
 * `crashLogFiles` 上游是 `List<FileDoc>`；本地等价物是 `data/CrashLogRepository.ets:43`
 * 的 `CrashLogFile`（文件名 / 字节数 / 最后修改时刻 / 是否在备份目录），
 * 比上游 `FileDoc` 少了 `uri` 与 `isDir` —— 崩溃日志列表只需要这四项，
 * 读取正文走 `CrashLogRepository.readCrashLog(context, name)` 按名取。
 */
export interface AboutUiState {
  updateToVariant: string;
  sheet: AboutSheet;
  dialog: AboutDialog | undefined;
  crashLogFiles: CrashLogFile[];
}

/** 上游 `AboutUiState()` 的默认值。 */
export function emptyAboutUiState(): AboutUiState {
  return {
    updateToVariant: 'official_version',
    sheet: aboutSheetNone(),
    dialog: undefined,
    crashLogFiles: []
  };
}

/** 上游 `:31-43 AboutIntent` 11 类的判别值。 */
export type AboutIntentKind =
  | 'DismissSheet' | 'DismissDialog' | 'CheckUpdate' | 'ShowMdFile' | 'ShowCrashLogs'
  | 'SaveLog' | 'CreateHeapDump' | 'OpenUrl' | 'ClearCrashLogs' | 'ReadCrashFile'
  | 'StartDownload';

/** 上游 `AboutIntent`。 */
export interface AboutIntent {
  kind: AboutIntentKind;
  /** `ShowMdFile.title` / `OpenUrl.url` / `StartDownload.url`。 */
  textValue: string;
  /** `ShowMdFile.fileName` / `StartDownload.fileName`。 */
  secondText: string;
  /** `ReadCrashFile.fileDoc`。 */
  fileDoc: CrashLogFile | undefined;
}

/** 上游 `DismissSheet`。 */
export function aboutIntentDismissSheet(): AboutIntent {
  return { kind: 'DismissSheet', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `DismissDialog`。 */
export function aboutIntentDismissDialog(): AboutIntent {
  return { kind: 'DismissDialog', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `CheckUpdate`。 */
export function aboutIntentCheckUpdate(): AboutIntent {
  return { kind: 'CheckUpdate', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `ShowMdFile(title, fileName)`。 */
export function aboutIntentShowMdFile(title: string, fileName: string): AboutIntent {
  return { kind: 'ShowMdFile', textValue: title, secondText: fileName, fileDoc: undefined };
}

/** 上游 `ShowCrashLogs`。 */
export function aboutIntentShowCrashLogs(): AboutIntent {
  return { kind: 'ShowCrashLogs', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `SaveLog`。 */
export function aboutIntentSaveLog(): AboutIntent {
  return { kind: 'SaveLog', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `CreateHeapDump`。 */
export function aboutIntentCreateHeapDump(): AboutIntent {
  return { kind: 'CreateHeapDump', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `OpenUrl(url)`。 */
export function aboutIntentOpenUrl(url: string): AboutIntent {
  return { kind: 'OpenUrl', textValue: url, secondText: '', fileDoc: undefined };
}

/** 上游 `ClearCrashLogs`。 */
export function aboutIntentClearCrashLogs(): AboutIntent {
  return { kind: 'ClearCrashLogs', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `ReadCrashFile(fileDoc)`。 */
export function aboutIntentReadCrashFile(fileDoc: CrashLogFile): AboutIntent {
  return { kind: 'ReadCrashFile', textValue: '', secondText: '', fileDoc: fileDoc };
}

/** 上游 `StartDownload`。 */
export function aboutIntentStartDownload(): AboutIntent {
  return { kind: 'StartDownload', textValue: '', secondText: '', fileDoc: undefined };
}

/** 上游 `:45-49 AboutEffect`：三支。 */
export interface AboutEffect {
  kind: string;
  message: string;
  url: string;
  fileName: string;
}

/** 上游 `OpenUrl(url)`。 */
export function aboutEffectOpenUrl(url: string): AboutEffect {
  return { kind: 'OpenUrl', message: '', url: url, fileName: '' };
}

/** 上游 `ShowToast(message)`。 */
export function aboutEffectShowToast(message: string): AboutEffect {
  return { kind: 'ShowToast', message: message, url: '', fileName: '' };
}

/** 上游 `StartDownload(url, fileName)`。 */
export function aboutEffectStartDownload(url: string, fileName: string): AboutEffect {
  return { kind: 'StartDownload', message: '', url: url, fileName: fileName };
}
