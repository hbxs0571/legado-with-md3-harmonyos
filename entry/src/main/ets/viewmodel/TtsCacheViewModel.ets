/**
 * 朗读缓存管理页状态容器。
 *
 * 逐项对齐上游 `ui/book/readaloud/cache/TtsCacheViewModel.kt`（197 行）：
 *   - 上游 `init { loadCache(); loadLogs() }`，本地 `initialize()` 后立刻拉两路；
 *   - `loadCache` 按 `lastModified` 倒序、总量是各文件字节和、目录不存在时 `loading=false` 且清单为空；
 *   - `loadLogs` 用七个关键词过滤 `AppLog`（`contains(keyword, ignoreCase = true)`），
 *     有异常时 `fullContent = "$message\n${stackTrace}"`；
 *   - `deleteFile` 删文件 + 清索引 + toast「已删除」+ 重载；
 *   - `clearAll` 关弹窗 → 删目录内全部文件 → 删索引 → toast「缓存已清除」→ 重载；
 *   - `formatSize` 三档（B / 整 KB / 一位小数 MB）。
 *
 * 与上游的两处结构差异（都是平台能力差异，不做假实现）：
 *   1. 上游缓存目录是 `externalCacheDir/httpTTS`（带子目录）；本地缓存文件直接落在
 *      `cacheDir` 根下、按三个前缀识别（`HttpTtsPlayer.CACHE_PREFIXES`）。所以「目录是否存在」
 *      这个判据在本地恒成立，`loading` 只会因为读取失败而停在 true。
 *   2. 上游文件名是 `<md5>.mp3`；本地是 `legado_tts_*` / `legado_catalog_*` / `legado_preload_*`
 *      `.audio`。索引键统一用「去目录去扩展名的文件名」，页面查表与写索引同一口径。
 */
import { Context } from '@kit.AbilityKit';
import {
  TtsCacheDialog,
  TtsCacheEffect,
  TtsCacheFileUi,
  TtsCacheIntent,
  TtsLogEntryUi,
  TtsCacheTab,
  TtsCacheUiState,
  emptyTtsCacheUiState,
  ttsCacheDialogClearAll,
  ttsCacheEffectShowToast
} from '../domain/contract/TtsCacheContract';
import { HttpTtsCacheFile, HttpTtsPlayer } from '../readaloud/HttpTtsPlayer';
import { TtsCacheTextIndex } from '../readaloud/TtsCacheTextIndex';
import { AppLog, AppLogEntry } from '../lib/AppLog';

/** 上游 `TtsCacheViewModel.kt:loadLogs` 的关键词表，逐项照抄。 */
const LOG_KEYWORDS: string[] = ['TTS', '预合成', '预下载', '朗读', '听书', 'httpTTS', '朗读下载'];

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class TtsCacheUiStateModel implements TtsCacheUiState {
  loading: boolean = true;
  files: TtsCacheFileUi[] = [];
  totalSizeBytes: number = 0;
  logs: TtsLogEntryUi[] = [];
  selectedTab: TtsCacheTab = TtsCacheTab.FILES;
  // 契约里是「类型含 undefined 的必需字段」，不是可选属性。
  activeDialog: TtsCacheDialog | undefined = undefined;
  detailTitle: string = '';
  detailContent: string = '';
  showDetail: boolean = false;

  constructor(state?: TtsCacheUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.files = TtsCacheUiStateModel.copyFiles(state.files);
      this.totalSizeBytes = state.totalSizeBytes;
      this.logs = TtsCacheUiStateModel.copyLogs(state.logs);
      this.selectedTab = state.selectedTab;
      const dialog: TtsCacheDialog | undefined = state.activeDialog;
      this.activeDialog = dialog === undefined ? undefined : { kind: dialog.kind };
      this.detailTitle = state.detailTitle;
      this.detailContent = state.detailContent;
      this.showDetail = state.showDetail;
    }
  }

  clone(): TtsCacheUiStateModel {
    return new TtsCacheUiStateModel(this);
  }

  static copyFiles(files: TtsCacheFileUi[]): TtsCacheFileUi[] {
    return files.map((file: TtsCacheFileUi): TtsCacheFileUi => {
      return {
        name: file.name,
        text: file.text,
        sizeBytes: file.sizeBytes,
        lastModified: file.lastModified
      };
    });
  }

  static copyLogs(logs: TtsLogEntryUi[]): TtsLogEntryUi[] {
    return logs.map((entry: TtsLogEntryUi): TtsLogEntryUi => {
      return {
        timestamp: entry.timestamp,
        message: entry.message,
        hasError: entry.hasError,
        fullContent: entry.fullContent
      };
    });
  }
}

export class TtsCacheViewModel {
  private state: TtsCacheUiStateModel = new TtsCacheUiStateModel(emptyTtsCacheUiState());
  private stateSink: ((state: TtsCacheUiState) => void) | undefined = undefined;
  private effectSink: ((effect: TtsCacheEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：删文件与清空不能并发，否则索引重写会互相覆盖。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: TtsCacheUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: TtsCacheEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): TtsCacheUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次同时拉缓存清单与日志（对齐上游 `init { loadCache(); loadLogs() }`）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.loadCache();
        await this.loadLogs();
      });
    }
  }

  onIntent(intent: TtsCacheIntent): void {
    switch (intent.kind) {
      case 'LoadCache':
        this.enqueue(async (): Promise<void> => {
          await this.loadCache();
        });
        break;
      case 'LoadLogs':
        this.enqueue(async (): Promise<void> => {
          await this.loadLogs();
        });
        break;
      case 'SelectTab':
        this.mutate((): void => {
          this.state.selectedTab = intent.tab;
        });
        break;
      case 'DeleteFile':
        this.enqueue(async (): Promise<void> => {
          await this.deleteFile(intent.textValue);
        });
        break;
      case 'ClearAll':
        this.enqueue(async (): Promise<void> => {
          await this.clearAll();
        });
        break;
      case 'ShowClearAllDialog':
        this.mutate((): void => {
          this.state.activeDialog = ttsCacheDialogClearAll();
        });
        break;
      case 'DismissDialog':
        this.mutate((): void => {
          this.state.activeDialog = undefined;
        });
        break;
      case 'ShowFileDetail':
        this.mutate((): void => {
          this.state.detailTitle = intent.textValue;
          // 上游字段顺序：分片文字 / 文件大小 / 创建时间 / 文件名（TtsCacheViewModel.kt:73-84）。
          this.state.detailContent = `分片文字:\n${intent.secondText}\n\n`
            + `文件大小: ${TtsCacheViewModel.formatSize(intent.numberValue)}\n`
            + `创建时间: ${TtsCacheViewModel.formatDetailDate(intent.timestamp)}\n`
            + `文件名: ${intent.textValue}.mp3`;
          this.state.showDetail = true;
        });
        break;
      case 'ShowLogDetail':
        this.mutate((): void => {
          this.state.detailTitle = TtsCacheViewModel.formatDetailDate(intent.timestamp);
          this.state.detailContent = intent.secondText;
          this.state.showDetail = true;
        });
        break;
      case 'DismissDetail':
        this.mutate((): void => {
          this.state.showDetail = false;
        });
        break;
      default:
        break;
    }
  }

  /** 上游 `loadCache`：读目录 → 查索引 → 按修改时间倒序 → 求总量。 */
  private async loadCache(): Promise<void> {
    const context: Context = this.context();
    const index: Map<string, string> = TtsCacheTextIndex.load(context);
    const raw: HttpTtsCacheFile[] = HttpTtsPlayer.listCacheFiles(context);
    const files: TtsCacheFileUi[] = raw.map((file: HttpTtsCacheFile): TtsCacheFileUi => {
      const baseName: string = TtsCacheViewModel.baseNameOf(file.name);
      const text: string | undefined = index.get(baseName);
      return {
        name: baseName,
        text: text === undefined ? '' : text,
        sizeBytes: file.sizeBytes,
        lastModified: file.mtime
      };
    });
    let total: number = 0;
    for (let i = 0; i < files.length; i++) {
      total += files[i].sizeBytes;
    }
    this.mutate((): void => {
      this.state.loading = false;
      this.state.files = files;
      this.state.totalSizeBytes = total;
    });
  }

  /** 上游 `loadLogs`：七个关键词任一命中即保留，异常条目拼堆栈。 */
  private async loadLogs(): Promise<void> {
    const entries: AppLogEntry[] = AppLog.getAll();
    const logs: TtsLogEntryUi[] = [];
    for (let i = 0; i < entries.length; i++) {
      const entry: AppLogEntry = entries[i];
      if (!TtsCacheViewModel.matchesKeyword(entry.message)) {
        continue;
      }
      const hasError: boolean = entry.throwable.length > 0;
      logs.push({
        timestamp: entry.timestamp,
        message: entry.message,
        hasError: hasError,
        fullContent: hasError ? `${entry.message}\n${entry.throwable}` : entry.message
      });
    }
    this.mutate((): void => {
      this.state.logs = logs;
    });
  }

  /** 上游 `deleteFile`：删文件 → 清索引 → toast → 重载。 */
  private async deleteFile(name: string): Promise<void> {
    const context: Context = this.context();
    const removed: boolean = HttpTtsPlayer.deleteCacheFile(context, name);
    if (!removed) {
      return;
    }
    TtsCacheTextIndex.remove(context, name);
    this.emit(ttsCacheEffectShowToast('已删除'));
    await this.loadCache();
  }

  /** 上游 `clearAll`：关弹窗 → 删全部 → 删索引 → toast → 重载。 */
  private async clearAll(): Promise<void> {
    const context: Context = this.context();
    this.mutate((): void => {
      this.state.activeDialog = undefined;
    });
    HttpTtsPlayer.getInstance().clearCache(context);
    this.emit(ttsCacheEffectShowToast('缓存已清除'));
    await this.loadCache();
  }

  /** 上游 `formatSize`：<1KB 用 B、<1MB 用整 KB、否则一位小数 MB。 */
  static formatSize(bytes: number): string {
    if (bytes < 1024) {
      return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
      return `${Math.trunc(bytes / 1024)} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  /** 上游 `detailDateFormat` = `SimpleDateFormat("yyyy-MM-dd HH:mm:ss")`。 */
  static formatDetailDate(timestamp: number): string {
    const date: Date = new Date(timestamp);
    const pad = (value: number): string => value.toString().padStart(2, '0');
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} `
      + `${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
  }

  /** 上游 `dateFormat` = `SimpleDateFormat("MM-dd HH:mm")`（列表行用）。 */
  static formatShortDate(timestamp: number): string {
    const date: Date = new Date(timestamp);
    const pad = (value: number): string => value.toString().padStart(2, '0');
    return `${pad(date.getMonth() + 1)}-${pad(date.getDate())} `
      + `${pad(date.getHours())}:${pad(date.getMinutes())}`;
  }

  /** 去掉目录与扩展名（索引键口径）。 */
  private static baseNameOf(name: string): string {
    const slash: number = name.lastIndexOf('/');
    const bare: string = slash >= 0 ? name.substring(slash + 1) : name;
    const dot: number = bare.lastIndexOf('.');
    return dot > 0 ? bare.substring(0, dot) : bare;
  }

  private static matchesKeyword(message: string): boolean {
    const lower: string = message.toLowerCase();
    for (let i = 0; i < LOG_KEYWORDS.length; i++) {
      if (lower.indexOf(LOG_KEYWORDS[i].toLowerCase()) >= 0) {
        return true;
      }
    }
    return false;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('TtsCacheViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`朗读缓存操作失败：${error.message}`);
      });
  }

  private snapshot(): TtsCacheUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: TtsCacheEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
