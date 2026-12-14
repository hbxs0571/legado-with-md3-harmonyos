/**
 * 下载与缓存设置页状态容器。逐项对齐上游
 * `ui/config/downloadCacheConfig/DownloadCacheConfigViewModel.kt`（111 行，全文）。
 *
 * 上游骨架：
 * - `_uiState = MutableStateFlow(DownloadCacheConfigUiState(settings = settingsGateway.currentSettings))`
 * - `init { 收集 settingsGateway.settings → copy(settings = it); loadCacheSizes() }`
 * - `onIntent` 十一支：八支改设置、两支开关对话框、一支确认
 * - `confirmDialog()` 清 `dialog` 后按四个枚举值分别清理
 *
 * 本地三处差异，都在文件内注明：
 * 1. `init` 换成幂等的 `initialize(context, ...)` —— 鸿蒙侧的 `Context` 只能由宿主传入。
 * 2. 上游 `ImageProvider.bitmapLruCache.resize(...)` 没有对应物：鸿蒙侧图片解码缓存是
 *    `ReaderCanvasSurface` 的实例级 `imageCache`，没有全局可 resize 的位图池，
 *    所以 `SetBitmapCacheSize` 只落设置值（见该分支注释）。
 * 3. 上游 `getHttpCacheSize(COVER/MANGA)` 读的是 OkHttp 磁盘缓存目录；本地没有 HTTP
 *    磁盘缓存层，网络封面缓存落在 `cover_cache`、漫画缓存落在 `online_book_cache/<书>/images`，
 *    统计与清理都按这两个真实目录走。
 *    **`filesDir/covers`（书籍自带封面数据，对齐上游 `externalFiles/covers`）不算缓存、不清**，
 *    见 `clearCoverCache` 注释。
 */
import { fileIo } from '@kit.CoreFileKit';
import { CoverCacheService } from '../data/repository/CoverCacheService';
import { appContainer } from '../di/AppContainer';
import { DownloadCacheSettingsGateway } from '../domain/gateway/DownloadCacheSettingsGateway';
import { DownloadCacheSettings } from '../domain/model/settings/DownloadCacheSettings';
import {
  DOWNLOAD_CACHE_BOOK_CLEARED,
  DOWNLOAD_CACHE_BOOK_CLEAR_FAILED,
  DOWNLOAD_CACHE_COVER_CLEARED,
  DOWNLOAD_CACHE_COVER_CLEAR_FAILED,
  DOWNLOAD_CACHE_MANGA_CLEARED,
  DOWNLOAD_CACHE_MANGA_CLEAR_FAILED,
  DOWNLOAD_CACHE_SHRINK_FAILED,
  DOWNLOAD_CACHE_SHRUNK,
  DownloadCacheConfigDialog,
  DownloadCacheConfigEffect,
  DownloadCacheConfigIntent,
  DownloadCacheConfigUiState,
  downloadCacheEffectMessage,
  emptyDownloadCacheConfigUiState
} from '../domain/contract/DownloadCacheConfigContract';
import { ClearBookCacheUseCase } from '../domain/usecase/ClearBookCacheUseCase';
import { ShrinkDatabaseUseCase } from '../domain/usecase/ShrinkDatabaseUseCase';

/** 上游 `CacheBook.maxDownloadConcurrency`（`model/CacheBook.kt:50`）。 */
const MAX_DOWNLOAD_CONCURRENCY: number = 8;

/** 章节正文缓存根目录，与 `bookSource/OnlineBookService.ets:19 CACHE_DIR` 同值。 */
const ONLINE_BOOK_CACHE_DIR: string = 'online_book_cache';

/** 漫画/正文图片子目录名，与 `bookSource/BookImageService.ets:26 IMAGE_DIR` 同值。 */
const IMAGE_DIR: string = 'images';

/**
 * 递归累加目录下所有文件的字节数。目录不存在返回 0（上游
 * `HttpHelper.kt:176-183 getHttpCacheSize` 同样是「不存在就当 0」）。
 */
function directoryBytes(dir: string): number {
  let total: number = 0;
  try {
    if (!fileIo.accessSync(dir)) {
      return 0;
    }
    const names: string[] = fileIo.listFileSync(dir);
    for (let index = 0; index < names.length; index++) {
      const child: string = `${dir}/${names[index]}`;
      try {
        if (fileIo.lstatSync(child).isDirectory()) {
          total += directoryBytes(child);
        } else {
          total += fileIo.statSync(child).size;
        }
      } catch (error) {
        // 单文件在统计途中消失（修剪/清理并发）不算失败，跳过。
      }
    }
  } catch (error) {
    console.error(`[DownloadCacheConfig] 统计目录大小失败 ${dir}: ${error instanceof Error ? error.message : String(error)}`);
  }
  return total;
}

/** 逐字节转为 MB（上游 `getHttpCacheSize(...) / 1024.0 / 1024.0`）。 */
function toMb(bytes: number): number {
  return bytes / 1024 / 1024;
}

export class DownloadCacheConfigViewModel {
  private state: DownloadCacheConfigUiState = emptyDownloadCacheConfigUiState();
  private notifyState: ((state: DownloadCacheConfigUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: DownloadCacheConfigEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private gateway: DownloadCacheSettingsGateway | undefined = undefined;
  private clearBookCache: ClearBookCacheUseCase | undefined = undefined;
  private shrinkDatabase: ShrinkDatabaseUseCase | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: DownloadCacheConfigUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: DownloadCacheConfigEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): DownloadCacheConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /**
   * 上游 `init { _uiState = ...(settings = settingsGateway.currentSettings); 收集 settings; loadCacheSizes() }`。
   * 幂等。
   */
  initialize(
    context: Context,
    gateway: DownloadCacheSettingsGateway,
    clearBookCache: ClearBookCacheUseCase,
    shrinkDatabase: ShrinkDatabaseUseCase
  ): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.gateway = gateway;
    this.clearBookCache = clearBookCache;
    this.shrinkDatabase = shrinkDatabase;
    // 上游初值是 `settingsGateway.currentSettings`（同步读），这里同口径。
    this.state = {
      settings: gateway.currentSettings,
      coverCacheSizeMb: 0,
      mangaCacheSizeMb: 0,
      dialog: undefined
    };
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
    this.enqueue((): Promise<void> => this.reloadSettings());
    this.enqueue((): Promise<void> => this.loadCacheSizes());
  }

  onIntent(intent: DownloadCacheConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  /** 重新取一次缓存占用（页面 `onPageShow` 用：别处清过缓存后回来数字要跟上）。 */
  refreshCacheSizes(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.loadCacheSizes());
  }

  /**
   * 八个 Set 分支的公共动作：写盘 + 回读。
   *
   * 上游用 `settingsGateway.settings` 这条 Flow 收集写后的值，本地无 Flow，
   * 写盘后必须显式回读，否则 UI 拿到的还是改之前的状态（滑块会弹回原位）。
   */
  private async applySetting(field: string, next: number | string | boolean): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined) {
      return;
    }
    await gateway.update((value: DownloadCacheSettings): DownloadCacheSettings => {
      return this.withField(value, field, next);
    });
    await this.reloadSettings();
  }

  private async applyIntent(intent: DownloadCacheConfigIntent): Promise<void> {
    switch (intent.kind) {
      case 'SetThreadCount':
        await this.applySetting('threadCount', intent.numberValue);
        return;
      case 'SetCacheBookThreadCount':
        // 上游 `coerceIn(1, CacheBook.maxDownloadConcurrency)`。
        await this.applySetting(
          'cacheBookThreadCount',
          Math.min(MAX_DOWNLOAD_CONCURRENCY, Math.max(1, intent.numberValue))
        );
        return;
      case 'SetPreDownloadNum':
        await this.applySetting('preDownloadNum', intent.numberValue);
        return;
      case 'SetPreDownloadNumPrev':
        await this.applySetting('preDownloadNumPrev', intent.numberValue);
        return;
      case 'SetBitmapCacheSize':
        // 上游此分支在 `settingsGateway.update` 之后还调
        // `ImageProvider.bitmapLruCache.resize(ImageProvider.cacheSize)`。
        // 鸿蒙侧图片解码缓存是 `ReaderCanvasSurface` 的实例级 `imageCache`（随页面创建/销毁），
        // 没有全局位图池可 resize，所以这里只落设置值。差异已在交付说明中记录。
        await this.applySetting('bitmapCacheSize', intent.numberValue);
        return;
      case 'SetImageRetainNum':
        await this.applySetting('imageRetainNum', intent.numberValue);
        return;
      case 'SetUserAgent':
        await this.applySetting('userAgent', intent.textValue);
        return;
      case 'SetCronetEnabled':
        await this.applySetting('cronetEnabled', intent.boolValue);
        return;
      case 'ShowDialog':
        this.mutate((state: DownloadCacheConfigUiState): void => {
          state.dialog = intent.dialog;
        });
        return;
      case 'DismissDialog':
        this.mutate((state: DownloadCacheConfigUiState): void => {
          state.dialog = undefined;
        });
        return;
      case 'ConfirmDialog':
        await this.confirmDialog();
        return;
      default:
        return;
    }
  }

  /**
   * 上游 `settingsGateway.update { copy(字段 = 值) }` 的等价物。
   * ArkTS 不能 spread，逐字段重建。
   */
  private withField(
    value: DownloadCacheSettings,
    field: string,
    next: number | string | boolean
  ): DownloadCacheSettings {
    const result: DownloadCacheSettings = {
      bitmapCacheSize: value.bitmapCacheSize,
      imageRetainNum: value.imageRetainNum,
      preDownloadNum: value.preDownloadNum,
      preDownloadNumPrev: value.preDownloadNumPrev,
      threadCount: value.threadCount,
      cacheBookThreadCount: value.cacheBookThreadCount,
      userAgent: value.userAgent,
      cronetEnabled: value.cronetEnabled
    };
    if (field === 'threadCount' && typeof next === 'number') {
      result.threadCount = next;
    } else if (field === 'cacheBookThreadCount' && typeof next === 'number') {
      result.cacheBookThreadCount = next;
    } else if (field === 'preDownloadNum' && typeof next === 'number') {
      result.preDownloadNum = next;
    } else if (field === 'preDownloadNumPrev' && typeof next === 'number') {
      result.preDownloadNumPrev = next;
    } else if (field === 'bitmapCacheSize' && typeof next === 'number') {
      result.bitmapCacheSize = next;
    } else if (field === 'imageRetainNum' && typeof next === 'number') {
      result.imageRetainNum = next;
    } else if (field === 'userAgent' && typeof next === 'string') {
      result.userAgent = next;
    } else if (field === 'cronetEnabled' && typeof next === 'boolean') {
      result.cronetEnabled = next;
    }
    return result;
  }

  /**
   * 上游 `init` 里对 `settingsGateway.settings` 的收集：本地无 Flow，
   * 进页时取一次全量。写盘之后也走这里回读，保证 UI 显示的是落盘值。
   */
  private async reloadSettings(): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined || this.disposed) {
      return;
    }
    const settings: DownloadCacheSettings = await gateway.settings;
    if (this.disposed) {
      return;
    }
    this.mutate((state: DownloadCacheConfigUiState): void => {
      state.settings = settings;
    });
  }

  /**
   * 上游 `loadCacheSizes()`：
   * `coverCacheSizeMb = getHttpCacheSize(COVER)/1024.0/1024.0`、
   * `mangaCacheSizeMb = getHttpCacheSize(MANGA)/1024.0/1024.0`。
   *
   * 本地目录对应见文件头第 3 条。**只统计 `cover_cache`**：`covers` 存的是书籍自带封面
   * 数据（对齐上游 `externalFiles/covers`），既不是缓存也不参与清理，算进来会让「清除封面缓存」
   * 显示的数字永远清不到 0（见 `clearCoverCache` 的注释）。
   */
  private async loadCacheSizes(): Promise<void> {
    const context = this.context;
    if (context === undefined || this.disposed) {
      return;
    }
    const coverBytes: number = directoryBytes(CoverCacheService.dirOf(context));
    const mangaBytes: number = directoryBytes(`${context.filesDir}/${ONLINE_BOOK_CACHE_DIR}`);
    if (this.disposed) {
      return;
    }
    this.mutate((state: DownloadCacheConfigUiState): void => {
      state.coverCacheSizeMb = toMb(coverBytes);
      state.mangaCacheSizeMb = toMb(mangaBytes);
    });
  }

  /**
   * 上游 `confirmDialog()`：先清 `dialog`，再在 IO 上按四个枚举值分别清理。
   *
   * 上游四个分支都没有 try/catch（清理失败时界面毫无反馈），本地补
   * 成功/失败提示，属 `docs/CODE-CONVENTIONS.md` 第十节允许的错误处理文案。
   */
  private async confirmDialog(): Promise<void> {
    const dialog: DownloadCacheConfigDialog | undefined = this.state.dialog;
    this.mutate((state: DownloadCacheConfigUiState): void => {
      state.dialog = undefined;
    });
    if (dialog === undefined) {
      return;
    }
    const context = this.context;
    if (context === undefined) {
      return;
    }
    if (dialog === DownloadCacheConfigDialog.ClearCoverCache) {
      this.clearCoverCache(context);
      return;
    }
    if (dialog === DownloadCacheConfigDialog.ClearMangaCache) {
      this.clearMangaCache(context);
      return;
    }
    if (dialog === DownloadCacheConfigDialog.ClearBookCache) {
      this.clearAllBookCache(context);
      return;
    }
    if (dialog === DownloadCacheConfigDialog.ShrinkDatabase) {
      await this.shrink(context);
    }
  }

  /**
   * 上游 `clearHttpCache(COVER)` = `okHttpClient.cache?.delete()` + `CoverFileCache.clear()`。
   * 本地对应物只有 `CoverCacheService`（`filesDir/cover_cache`，它同时清内存映射与失败表）。
   *
   * **`filesDir/covers` 不能在这里删**：那是书籍自带的封面数据，不是缓存。
   * 上游同类数据存在 `externalFiles/covers/<md5>.jpg`（`LocalBook.kt:227-233 getCoverPath`），
   * 由 EPUB / PDF / UMD / MOBI 导入时写入（`EpubFile.kt:262`、`PdfFile.kt:197` 等），
   * 任何清理入口都不动它。本地同一批数据在 `covers/<bookId>.img`
   * （`EpubRepository.ets:222-224`、`PdfRepository.ets:31-32`、`UmdRepository.ets:82-96` 写入），
   * 删了之后 `books.coverUrl` 仍指向已不存在的文件（`BookRepository.resolveCoverUri:1030-1036`
   * 只做 accessSync 判断、不回退重提取），封面永久退化成占位图。
   */
  private clearCoverCache(context: Context): void {
    try {
      CoverCacheService.clear(context);
      this.mutate((state: DownloadCacheConfigUiState): void => {
        state.coverCacheSizeMb = 0;
      });
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_COVER_CLEARED));
    } catch (error) {
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_COVER_CLEAR_FAILED));
    }
  }

  /**
   * 上游 `clearHttpCache(MANGA)` = `okHttpClientManga.cache?.delete()`。
   *
   * 本地漫画与正文图片共用 `online_book_cache/<书目录>/images`，整根目录就是
   * 「漫画缓存」的对应物（清理后正文 `.nb` 也会没，与上游「删 HTTP 缓存导致
   * 下次重新抓」同语义：正文与图片都是可再抓的派生数据）。
   */
  private clearMangaCache(context: Context): void {
    try {
      const root: string = `${context.filesDir}/${ONLINE_BOOK_CACHE_DIR}`;
      removeDirectoryRecursive(root);
      this.mutate((state: DownloadCacheConfigUiState): void => {
        state.mangaCacheSizeMb = 0;
      });
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_MANGA_CLEARED));
    } catch (error) {
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_MANGA_CLEAR_FAILED));
    }
  }

  /**
   * 上游 `clearBookCacheUseCase.executeAll()` + `FileUtils.delete(appCtx.cacheDir)` +
   * `appCtx.externalCacheDir?.deleteRecursively()`。
   *
   * 本地 `ClearBookCacheUseCase.executeAll()` 已经清 `online_book_cache` 整根目录；
   * 再清应用 `cacheDir`（图片中转、导入临时文件所在），语义等价。
   */
  private clearAllBookCache(context: Context): void {
    try {
      const useCase = this.clearBookCache;
      if (useCase !== undefined) {
        useCase.executeAll();
      }
      removeDirectoryRecursive(context.cacheDir);
      this.mutate((state: DownloadCacheConfigUiState): void => {
        state.mangaCacheSizeMb = 0;
      });
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_BOOK_CLEARED));
    } catch (error) {
      // 上一版这里错写成 CLEARED，失败也报「已清理」，已改回失败文案。
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_BOOK_CLEAR_FAILED));
    }
  }

  /** 上游 `shrinkDatabaseUseCase.execute()`。 */
  private async shrink(context: Context): Promise<void> {
    const useCase = this.shrinkDatabase;
    if (useCase === undefined) {
      return;
    }
    try {
      await useCase.execute();
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_SHRUNK));
    } catch (error) {
      this.emit(downloadCacheEffectMessage(DOWNLOAD_CACHE_SHRINK_FAILED));
    }
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[DownloadCacheConfig] 动作失败：${error.message}`);
    });
  }

  private snapshot(): DownloadCacheConfigUiState {
    const settings = this.state.settings;
    return {
      settings: {
        bitmapCacheSize: settings.bitmapCacheSize,
        imageRetainNum: settings.imageRetainNum,
        preDownloadNum: settings.preDownloadNum,
        preDownloadNumPrev: settings.preDownloadNumPrev,
        threadCount: settings.threadCount,
        cacheBookThreadCount: settings.cacheBookThreadCount,
        userAgent: settings.userAgent,
        cronetEnabled: settings.cronetEnabled
      },
      coverCacheSizeMb: this.state.coverCacheSizeMb,
      mangaCacheSizeMb: this.state.mangaCacheSizeMb,
      dialog: this.state.dialog
    };
  }

  private mutate(change: (state: DownloadCacheConfigUiState) => void): void {
    const next: DownloadCacheConfigUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: DownloadCacheConfigEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 递归删除目录，删不掉不抛（缓存清理是尽力而为，与 `OnlineBookService` 同口径）。 */
function removeDirectoryRecursive(path: string): void {
  try {
    if (!fileIo.accessSync(path)) {
      return;
    }
    const names: string[] = fileIo.listFileSync(path);
    for (let index = 0; index < names.length; index++) {
      const child: string = `${path}/${names[index]}`;
      try {
        if (fileIo.lstatSync(child).isDirectory()) {
          removeDirectoryRecursive(child);
        } else {
          fileIo.unlinkSync(child);
        }
      } catch (error) {
        // 单个条目失败不打断整批。
      }
    }
    fileIo.rmdirSync(path);
  } catch (error) {
    console.error(`[DownloadCacheConfig] 删除目录失败 ${path}: ${error instanceof Error ? error.message : String(error)}`);
  }
}

/** 供页面读「整本正文内存缓存上限」：本地独有字段，不在领域设置里。 */
export function localBookContentCacheMb(): number {
  return appContainer().cacheSettings.get().bookContentCacheMb;
}
