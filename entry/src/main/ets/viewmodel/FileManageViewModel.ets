/**
 * 文件管理页状态容器。逐项对齐上游 `ui/file/FileManageViewModel.kt`（52 行，全文）。
 *
 * 上游四个成员：
 * - `rootDoc`：Android 的应用私有目录上一级；本地由宿主传入（`Index.ets:16295` 用
 *   `getAppFilesDirectory()` 的父目录算，语义等价）。
 * - `subDocs`：从根往下的路径栈，栈顶是当前目录。
 * - `filesLiveData`：当前目录的文件列表。
 * - `lastDir get() = subDocs.lastOrNull() ?: rootDoc`。
 * - `upFiles(parentFile)`：`parentFile == rootDoc` 只列子项；否则列表**头插 parentFile 自身**
 *   （界面靠这一项画「上一级目录」）；排序 `compareBy({ it.isFile }, { it.name })`。
 *   `onStart` 先推空表、`onError` toast。
 * - `delFile(file)`：删成功后 `upFiles(lastDir)` 重列。
 *
 * 本地差异（都有实证）：
 *   ① 上游 `File.listFiles()` 是阻塞调用，放在 `execute {}` 的 IO 协程里；本地用
 *      `fileIo.listFile` + `lstat`（都是 Promise 版），语义等价。
 *   ② 上游 `subDocs` 由 Activity 直接改；本地收敛成 `EnterDir`/`BackToParent`/`BackToRoot`
 *      三个 Intent，宿主页面只发意图。
 */
import { fileIo } from '@kit.CoreFileKit';
import { AppLog } from '../lib/AppLog';
import {
  FileManageEffect,
  FileManageIntent,
  FileManageUiState,
  ManagedFileEntry,
  emptyFileManageUiState,
  fileManageEffectMessage
} from '../domain/contract/FileManageContract';

export class FileManageViewModel {
  private state: FileManageUiState = emptyFileManageUiState();
  private notifyState: ((state: FileManageUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: FileManageEffect) => void) | undefined = undefined;
  private rootPath: string = '';
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: FileManageUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: FileManageEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): FileManageUiState {
    return this.snapshot();
  }

  /** 上游 `lastDir get() = subDocs.lastOrNull() ?: rootDoc`。 */
  lastDir(): string {
    const stack = this.state.pathStack;
    return stack.length > 0 ? stack[stack.length - 1] : this.rootPath;
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /** 上游没有 `init`，`rootDoc` 是构造参数；本地由宿主第一次进页面时传入。幂等。 */
  initialize(rootPath: string): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.rootPath = rootPath;
    this.enqueue((): Promise<void> => this.upFiles(undefined));
  }

  onIntent(intent: FileManageIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: FileManageIntent): Promise<void> {
    if (intent.kind === 'UpFiles') {
      await this.upFiles(intent.path);
    } else if (intent.kind === 'Delete' && intent.file !== undefined) {
      await this.delFile(intent.file);
    } else if (intent.kind === 'EnterDir' && intent.path !== undefined) {
      await this.enterDir(intent.path);
    } else if (intent.kind === 'BackToParent') {
      await this.backToParent();
    } else if (intent.kind === 'BackToRoot') {
      await this.backToRoot();
    }
  }

  /** 上游 `upFiles(parentFile)`。`undefined` 表示根目录。 */
  private async upFiles(parentPath: string | undefined): Promise<void> {
    const parent: string = parentPath !== undefined && parentPath.length > 0 ? parentPath : this.rootPath;
    if (parent.length === 0) {
      return;
    }
    // 上游 `.onStart { filesLiveData.postValue(emptyList()) }`：先清屏。
    this.mutate((state: FileManageUiState): void => {
      state.files = [];
      state.loading = true;
    });
    let listed: ManagedFileEntry[] = [];
    try {
      listed = await listEntries(parent);
    } catch (error) {
      AppLog.put(`[FileManage] 读取目录失败：${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      this.mutate((state: FileManageUiState): void => {
        state.loading = false;
      });
      this.emit(fileManageEffectMessage(error instanceof Error ? error.message : String(error)));
      return;
    }
    if (this.disposed) {
      return;
    }
    // 上游 `if (parentFile == rootDoc)` 只列子项，否则头插 parentFile 自身（画「上一级目录」）。
    if (parent !== this.rootPath) {
      listed.unshift(entryOf(parent, '', true, 0));
    }
    this.mutate((state: FileManageUiState): void => {
      state.files = listed;
      state.loading = false;
    });
  }

  /** 上游 `delFile(file)`。 */
  private async delFile(file: ManagedFileEntry): Promise<void> {
    try {
      await fileIo.unlink(file.path);
    } catch (error) {
      AppLog.put(`[FileManage] 删除失败：${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      this.emit(fileManageEffectMessage(error instanceof Error ? error.message : String(error)));
      return;
    }
    // 上游 `.onSuccess { upFiles(lastDir) }`。
    await this.upFiles(this.lastDir());
  }

  /** 上游 Activity `:98-102`：`subDocs.add(dir)` + `upFiles(dir)`。 */
  private async enterDir(path: string): Promise<void> {
    this.mutate((state: FileManageUiState): void => {
      const next: string[] = [];
      for (let index = 0; index < state.pathStack.length; index++) {
        next.push(state.pathStack[index]);
      }
      next.push(path);
      state.pathStack = next;
    });
    await this.upFiles(path);
  }

  /** 上游 `gotoLastDir()`：`subDocs.removeLastOrNull()` + `upFiles(lastDir)`。 */
  private async backToParent(): Promise<void> {
    this.mutate((state: FileManageUiState): void => {
      const next: string[] = [];
      const limit = state.pathStack.length > 0 ? state.pathStack.length - 1 : 0;
      for (let index = 0; index < limit; index++) {
        next.push(state.pathStack[index]);
      }
      state.pathStack = next;
    });
    await this.upFiles(this.lastDir());
  }

  /** 上游 PathAdapter 的 root 头：`subDocs.clear()` + `upFiles(rootDoc)`。 */
  private async backToRoot(): Promise<void> {
    this.mutate((state: FileManageUiState): void => {
      state.pathStack = [];
    });
    await this.upFiles(this.rootPath);
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`[FileManage] 动作失败：${error.message}`, error);
    });
  }

  private snapshot(): FileManageUiState {
    const files: ManagedFileEntry[] = [];
    for (let index = 0; index < this.state.files.length; index++) {
      const item = this.state.files[index];
      files.push({ name: item.name, path: item.path, isDirectory: item.isDirectory, size: item.size });
    }
    const stack: string[] = [];
    for (let index = 0; index < this.state.pathStack.length; index++) {
      stack.push(this.state.pathStack[index]);
    }
    return { files: files, pathStack: stack, loading: this.state.loading };
  }

  private mutate(change: (state: FileManageUiState) => void): void {
    const next: FileManageUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: FileManageEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 读目录并按上游 `compareBy({ it.isFile }, { it.name })` 排序（目录在前、同类按名）。 */
async function listEntries(parent: string): Promise<ManagedFileEntry[]> {
  const names: string[] = await fileIo.listFile(parent);
  const result: ManagedFileEntry[] = [];
  for (let index = 0; index < names.length; index++) {
    const name = names[index];
    if (name === undefined || name.length === 0 || name === '.' || name === '..') {
      continue;
    }
    const fullPath = `${parent}/${name}`;
    const stat = await fileIo.lstat(fullPath);
    // 上游不跟符号链接；本地同样跳过，避免软链把目录树展开成环。
    if (stat.isSymbolicLink()) {
      continue;
    }
    result.push(entryOf(fullPath, name, stat.isDirectory(), stat.size));
  }
  result.sort((left: ManagedFileEntry, right: ManagedFileEntry): number => {
    // 上游 `compareBy({ it.isFile }, { it.name })`：isFile=false 在前，所以目录在前。
    const leftIsFile = left.isDirectory ? 0 : 1;
    const rightIsFile = right.isDirectory ? 0 : 1;
    if (leftIsFile !== rightIsFile) {
      return leftIsFile - rightIsFile;
    }
    return left.name.localeCompare(right.name);
  });
  return result;
}

function entryOf(path: string, name: string, isDirectory: boolean, size: number): ManagedFileEntry {
  const resolvedName: string = name.length > 0 ? name : (path.substring(path.lastIndexOf('/') + 1));
  return { name: resolvedName, path: path, isDirectory: isDirectory, size: size };
}
