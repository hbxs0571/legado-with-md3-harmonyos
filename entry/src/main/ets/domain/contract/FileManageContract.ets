/**
 * 文件管理页契约（状态 / Intent / Effect）。
 *
 * 上游 `ui/file/FileManageViewModel.kt`（52 行，全文）：
 * - `rootDoc = context.getExternalFilesDir(null)?.parentFile`（Android 的应用私有目录上一级）
 * - `subDocs = mutableListOf<File>()`、`filesLiveData = MutableLiveData<List<File>>()`
 * - `lastDir get() = subDocs.lastOrNull() ?: rootDoc`
 * - `upFiles(parentFile)`：`parentFile == rootDoc` 时只列子项，否则列表头插 `parentFile` 自身
 *   （界面靠这一项画「上一级目录」）；排序 `compareBy({ it.isFile }, { it.name })`
 *   —— 即**目录在前**（isFile=false 排前）、同类按名字。`onStart` 先推空表清屏，
 *   `onError` 走 `context.toastOnUi(it.localizedMessage)`。
 * - `delFile(file)`：`file.delete()`，成功后 `upFiles(lastDir)` 重列，失败 toast。
 *
 * 上游消费者只有 `FileManageActivity.kt`（`:105` 观察 filesLiveData、`:223` 长按菜单 `menu_del`）。
 */
import { AppLog } from '../../lib/AppLog';

/** 目录里的一项。上游是 `java.io.File`，本地换成纯数据，避免把 File 类型带进契约层。 */
export interface ManagedFileEntry {
  name: string;
  path: string;
  isDirectory: boolean;
  size: number;
}

/** 上游 `filesLiveData` + `subDocs` + `lastDir` 三者的合并状态。 */
export interface FileManageUiState {
  files: ManagedFileEntry[];
  /** 上游 `subDocs`：从根目录往下的路径栈，栈顶是当前目录。 */
  pathStack: string[];
  loading: boolean;
}

export function emptyFileManageUiState(): FileManageUiState {
  return { files: [], pathStack: [], loading: false };
}

/** 上游两个动作：`upFiles(parentFile)` / `delFile(file)`。 */
export type FileManageIntentKind = 'UpFiles' | 'Delete' | 'EnterDir' | 'BackToParent' | 'BackToRoot';

export interface FileManageIntent {
  kind: FileManageIntentKind;
  /** `UpFiles` / `EnterDir` 用：目标目录；`undefined` 表示根目录。 */
  path: string | undefined;
  /** `Delete` 用。 */
  file: ManagedFileEntry | undefined;
}

/** 上游 `upFiles(parentFile)`。 */
export function fileManageIntentUpFiles(path: string | undefined): FileManageIntent {
  return { kind: 'UpFiles', path: path, file: undefined };
}

/** 上游 `delFile(file)`。 */
export function fileManageIntentDelete(file: ManagedFileEntry): FileManageIntent {
  return { kind: 'Delete', path: undefined, file: file };
}

/** 进入子目录：等价于 `subDocs.add(dir)` + `upFiles(dir)`（上游 Activity `:98-102`）。 */
export function fileManageIntentEnterDir(path: string): FileManageIntent {
  return { kind: 'EnterDir', path: path, file: undefined };
}

/** 返回上一级：等价于 `subDocs.removeLastOrNull()` + `upFiles(lastDir)`（上游 `gotoLastDir`）。 */
export function fileManageIntentBackToParent(): FileManageIntent {
  return { kind: 'BackToParent', path: undefined, file: undefined };
}

/** 回到根：等价于 `subDocs.clear()` + `upFiles(rootDoc)`（上游 PathAdapter 的 root 头）。 */
export function fileManageIntentBackToRoot(): FileManageIntent {
  return { kind: 'BackToRoot', path: undefined, file: undefined };
}

/** 上游 `context.toastOnUi(...)`。 */
export interface FileManageEffect {
  kind: string;
  message: string;
}

export function fileManageEffectMessage(message: string): FileManageEffect {
  return { kind: 'Message', message: message };
}

/** 把异常转成可读文本（上游 `it.localizedMessage`）。 */
export function errorTextOf(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

/** 供容器统一记日志。 */
export function logFileManageError(scope: string, error: Object): void {
  AppLog.put(`[${scope}] ${errorTextOf(error)}`, error instanceof Error ? error : undefined);
}
