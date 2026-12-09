import { util } from '@kit.ArkTS';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { CrashLogFile } from '../data/repository/CrashLogRepository';
import { AppUpdateRepository, UpdateInfo } from '../data/repository/AppUpdateRepository';
import {
  AboutDialog,
  AboutEffect,
  AboutIntent,
  AboutIntentKind,
  AboutSheet,
  AboutSheetUpdateInfo,
  AboutUiState,
  UpdateMode,
  aboutDialogCheckingUpdate,
  aboutEffectOpenUrl,
  aboutEffectShowToast,
  aboutEffectStartDownload,
  aboutSheetCrashLogs,
  aboutSheetMarkdown,
  aboutSheetNone,
  aboutSheetUpdate
} from '../domain/contract/AboutContract';
import { Strings } from '../lib/Strings';

/**
 * 关于页状态容器。对齐上游 `ui/about/AboutViewModel.kt`（264 行）。
 *
 * 上游用 `otherSettingsGateway.settings.map{...}.distinctUntilChanged().collect` 持续回读
 * `updateToVariant`；本地网关没有 Flow，改成 `initialize(context)` 读一次 + 每次 Intent 后
 * 重新同步（设置页改了这个值再回到关于页，`refreshUpdateVariant()` 会跟上）。
 *
 * 平台差异（两处，都有实证）：
 *   ① 上游 `System.gc()` 在 ArkTS 没有对应物；`hidebug.dumpJsHeapData` 自己会触发回收，
 *      所以 `CreateHeapDump` 分支不写这一步，其余顺序不变。
 *   ② 上游 `Runtime.getRuntime().exec("logcat -d")` 在鸿蒙没有 `logcat`；本地
 *      `CrashLogRepository.exportLogs` 已按「hilog + 应用日志文件」实现等价导出。
 */
export class AboutViewModel {
  private state: AboutUiState;
  private notifyState: ((state: AboutUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: AboutEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 串行化异步动作，避免两次点击交叉（上游每次 `execute{}` 是独立协程，但 UI 侧串行）。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    const otherSettings = appContainer().otherSettingsGateway.currentSettings;
    this.state = {
      updateToVariant: otherSettings.updateToVariant ?? 'official_version',
      sheet: aboutSheetNone(),
      dialog: undefined,
      crashLogFiles: []
    };
  }

  bindStateSink(sink: (state: AboutUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: AboutEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): AboutUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.context = undefined;
  }

  /** 上游 `init` 的 `collect { updateToVariant }`：进页面时对齐一次。 */
  initialize(context: Context): void {
    this.context = context;
    this.refreshUpdateVariant();
  }

  /** 重新读 `updateToVariant`（上游 `distinctUntilChanged` 的等价物：值没变不推状态）。 */
  refreshUpdateVariant(): void {
    const current = appContainer().otherSettingsGateway.currentSettings.updateToVariant ?? 'official_version';
    if (current === this.state.updateToVariant) { return; }
    this.mutate((next: AboutUiState): void => {
      next.updateToVariant = current;
    });
  }

  /** 上游 `onIntent`（:64-78）十一支。 */
  onIntent(intent: AboutIntent): void {
    if (this.disposed) { return; }
    switch (intent.kind) {
      case 'DismissSheet':
        this.mutate((next: AboutUiState): void => {
          next.sheet = aboutSheetNone();
        });
        break;
      case 'DismissDialog':
        this.mutate((next: AboutUiState): void => {
          next.dialog = undefined;
        });
        break;
      case 'CheckUpdate':
        this.enqueue((): Promise<void> => this.checkUpdate());
        break;
      case 'ShowMdFile':
        this.enqueue((): Promise<void> => this.showMdFile(intent.textValue, intent.secondText));
        break;
      case 'ShowCrashLogs':
        this.enqueue((): Promise<void> => this.showCrashLogs());
        break;
      case 'SaveLog':
        this.enqueue((): Promise<void> => this.saveLog());
        break;
      case 'CreateHeapDump':
        this.enqueue((): Promise<void> => this.createHeapDump());
        break;
      case 'OpenUrl':
        this.emit(aboutEffectOpenUrl(intent.textValue));
        break;
      case 'ClearCrashLogs':
        this.enqueue((): Promise<void> => this.clearCrashLogs());
        break;
      case 'ReadCrashFile': {
        const file = intent.fileDoc;
        if (file !== undefined) {
          this.enqueue((): Promise<void> => this.readCrashFile(file));
        }
        break;
      }
      case 'StartDownload':
        this.startDownload();
        break;
      default:
        break;
    }
  }

  /** 上游 `checkUpdate`（:80-100）：先弹「检查中」，成功后换成更新弹层，失败 toast。 */
  private async checkUpdate(): Promise<void> {
    this.mutate((next: AboutUiState): void => {
      next.dialog = aboutDialogCheckingUpdate();
    });
    try {
      const info: UpdateInfo = await AppUpdateRepository.check(this.state.updateToVariant);
      const updateInfo: AboutSheetUpdateInfo = {
        versionName: info.tagName,
        versionCode: 0,
        changelog: info.updateLog,
        downloadUrl: info.downloadUrl,
        packageName: info.fileName
      };
      this.mutate((next: AboutUiState): void => {
        next.dialog = undefined;
        next.sheet = aboutSheetUpdate(updateInfo, UpdateMode.UPDATE);
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.mutate((next: AboutUiState): void => {
        next.dialog = undefined;
      });
      this.emit(aboutEffectShowToast(`检查更新\n${message}`));
    }
  }

  /** 上游 `showMdFile`（:102-108）：从 assets 读 Markdown 正文。 */
  private async showMdFile(title: string, fileName: string): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    try {
      const bytes = context.resourceManager.getRawFileContentSync(fileName);
      const content = util.TextDecoder.create('utf-8').decodeToString(bytes);
      this.mutate((next: AboutUiState): void => {
        next.sheet = aboutSheetMarkdown(title, content);
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`读取 ${fileName} 失败\n${message}`);
      this.emit(aboutEffectShowToast(`读取文件失败\n${message}`));
    }
  }

  /** 上游 `showCrashLogs`（:110-121）：读完列表再开面板（空列表也开，面板内显示空态）。 */
  private async showCrashLogs(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    const files: CrashLogFile[] = await appContainer().crashLog.listCrashLogs(context);
    this.mutate((next: AboutUiState): void => {
      next.crashLogFiles = files;
      next.sheet = aboutSheetCrashLogs();
    });
  }

  /** 上游 `readCrashFile`（:123-131）：成功切 Markdown 弹层，失败 toast。 */
  private async readCrashFile(file: CrashLogFile): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    try {
      const content = await appContainer().crashLog.readCrashLog(context, file.name);
      this.mutate((next: AboutUiState): void => {
        next.sheet = aboutSheetMarkdown(file.name, content);
      });
    } catch (error) {
      this.emit(aboutEffectShowToast(error instanceof Error ? error.message : '读取崩溃日志失败'));
    }
  }

  /** 上游 `clearCrashLogs`（:133-154）：删两处目录，`.onFinally` 重读列表。 */
  private async clearCrashLogs(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    try {
      await appContainer().crashLog.clearCrashLogs(context);
    } catch (error) {
      this.emit(aboutEffectShowToast(error instanceof Error ? error.message : '清空崩溃日志失败'));
    }
    const files: CrashLogFile[] = await appContainer().crashLog.listCrashLogs(context);
    this.mutate((next: AboutUiState): void => {
      next.crashLogFiles = files;
    });
  }

  /**
   * 上游 `saveLog`（:173-190）：备份目录为空才 return；`recordLog` 关闭只提示、照常保存。
   * 上游 `delay(3000)` 只是让人看清提示，本地提示走 Effect，不需要延时。
   */
  private async saveLog(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    const backupPath = appContainer().crashLog.backupFolderSync(context);
    if (backupPath.length === 0) {
      this.emit(aboutEffectShowToast(Strings.get('about_backup_dir_not_set')));
      return;
    }
    const other = appContainer().otherSettingsGateway.currentSettings;
    if (other.recordLog !== true) {
      this.emit(aboutEffectShowToast(Strings.get('about_log_recording_disabled')));
    }
    try {
      const saved = await appContainer().crashLog.exportLogs(context);
      this.emit(aboutEffectShowToast(saved ? '已保存至备份目录' : '日志保存失败'));
    } catch (error) {
      AppLog.put(`保存日志出错\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    }
  }

  /**
   * 上游 `createHeapDump`（:192-214）：备份目录为空 return；`recordHeapDump` 关闭只提示；
   * 先提示「正在创建」，再落盘、再拷贝到备份目录。
   * 上游的 `System.gc()` 在 ArkTS 无对应物（见文件头平台差异①）。
   */
  private async createHeapDump(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      this.emit(aboutEffectShowToast('无法访问应用上下文'));
      return;
    }
    const backupPath = appContainer().crashLog.backupFolderSync(context);
    if (backupPath.length === 0) {
      this.emit(aboutEffectShowToast(Strings.get('about_backup_dir_not_set')));
      return;
    }
    const other = appContainer().otherSettingsGateway.currentSettings;
    if (other.recordHeapDump !== true) {
      this.emit(aboutEffectShowToast(Strings.get('about_heap_dump_recording_disabled')));
    }
    this.emit(aboutEffectShowToast(Strings.get('about_heap_dump_creating')));
    try {
      const dumped = appContainer().crashLog.createHeapDumpSync(context, true);
      if (dumped.length === 0) {
        this.emit(aboutEffectShowToast(Strings.get('about_heap_dump_not_found')));
        return;
      }
      const copied = await appContainer().crashLog.copyHeapDumpToBackup(context);
      this.emit(aboutEffectShowToast(copied ? '已保存至备份目录' : Strings.get('about_heap_dump_not_found')));
    } catch (error) {
      AppLog.put(`保存堆转储失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    }
  }

  /** 上游 `startDownload`（:216-226）：下载信息不全时 toast，否则发 Effect 交宿主下载。 */
  private startDownload(): void {
    const sheet: AboutSheet = this.state.sheet;
    if (sheet.kind !== 'Update') { return; }
    const info = sheet.updateInfo;
    if (info === undefined) { return; }
    if (info.downloadUrl.length === 0 || info.packageName.length === 0) {
      this.emit(aboutEffectShowToast(Strings.get('about_download_info_incomplete')));
      return;
    }
    this.emit(aboutEffectStartDownload(info.downloadUrl, info.packageName));
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`关于页动作失败\n${error.message}`, error);
    });
  }

  private emit(effect: AboutEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  private snapshot(): AboutUiState {
    return {
      updateToVariant: this.state.updateToVariant,
      sheet: {
        kind: this.state.sheet.kind,
        title: this.state.sheet.title,
        content: this.state.sheet.content,
        updateInfo: this.state.sheet.updateInfo === undefined ? undefined : {
          versionName: this.state.sheet.updateInfo.versionName,
          versionCode: this.state.sheet.updateInfo.versionCode,
          changelog: this.state.sheet.updateInfo.changelog,
          downloadUrl: this.state.sheet.updateInfo.downloadUrl,
          packageName: this.state.sheet.updateInfo.packageName
        },
        mode: this.state.sheet.mode
      },
      dialog: this.state.dialog === undefined ? undefined : { kind: this.state.dialog.kind } as AboutDialog,
      crashLogFiles: this.state.crashLogFiles.map((file: CrashLogFile): CrashLogFile => {
        return {
          name: file.name,
          size: file.size,
          lastModified: file.lastModified,
          inBackupFolder: file.inBackupFolder
        };
      })
    };
  }

  private mutate(change: (state: AboutUiState) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }
}
