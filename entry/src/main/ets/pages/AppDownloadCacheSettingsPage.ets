import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { UiSlider } from '../components/settings/UiSlider';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiInput } from '../components/settings/UiInput';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { Book } from '../model/Book';
import { CacheSettings, DEFAULT_CACHE_SETTINGS, copyCacheSettings, CacheSettingsRepository } from '../data/repository/CacheSettingsRepository';
import { appContainer } from '../di/AppContainer';
import {
  DownloadCacheConfigDialog,
  DownloadCacheConfigEffect,
  DownloadCacheConfigIntent,
  DownloadCacheConfigUiState,
  downloadCacheIntentConfirmDialog,
  downloadCacheIntentDismissDialog,
  downloadCacheIntentSetBitmapCacheSize,
  downloadCacheIntentSetCacheBookThreadCount,
  downloadCacheIntentSetCronetEnabled,
  downloadCacheIntentSetImageRetainNum,
  downloadCacheIntentSetPreDownloadNum,
  downloadCacheIntentSetPreDownloadNumPrev,
  downloadCacheIntentSetThreadCount,
  downloadCacheIntentSetUserAgent,
  downloadCacheIntentShowDialog,
  emptyDownloadCacheConfigUiState
} from '../domain/contract/DownloadCacheConfigContract';
import { DownloadCacheConfigViewModel, localBookContentCacheMb } from '../viewmodel/DownloadCacheConfigViewModel';
import { Strings } from '../lib/Strings';

/**
 * 下载与缓存设置页。逐项对齐上游 `ui/config/downloadCacheConfig/DownloadCacheConfigScreen.kt`。
 *
 * 容器化（批6 第 14 个容器）：八个设置项与四处清理动作全部走
 * `DownloadCacheConfigViewModel`，页面只画 UI + 发 Intent。
 *
 * 与上游的两处差异（都由平台能力决定，不是省事）：
 * 1. Cronet 开关**保留原位置**，点击弹「当前平台无法适配」（`docs/CODE-CONVENTIONS.md`
 *    第十节第 2 小节已登记该条证据）。上游 `DownloadCacheConfigScreen.kt` 有这一行，
 *    删掉就是「做少了」。
 * 2. 「整本正文内存缓存上限」是本地独有字段（`CacheSettings.bookContentCacheMb`，
 *    `data/BookRepository.ets:2351` 有真实消费者），上游没有，保留。
 */
@Component
export struct AppDownloadCacheSettingsPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#858792';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 清理缓存要逐本丢掉应用内导入副本（:484）；由 Index 挂载处传入。 */
  @Prop books: Book[] = [];
  /** 容器状态：八个上游字段 + 两个缓存占用 + 待确认对话框。 */
  @State uiState: DownloadCacheConfigUiState = emptyDownloadCacheConfigUiState();
  @State collapsedHeader: boolean = false;
  /** 本地独有字段（上游无），直接读本地仓储。 */
  @State bookContentCacheMb: number = 0;
  private model: DownloadCacheConfigViewModel | undefined = undefined;
  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.bookContentCacheMb = localBookContentCacheMb();
    const model = new DownloadCacheConfigViewModel();
    this.model = model;
    model.bindStateSink((state: DownloadCacheConfigUiState) => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: DownloadCacheConfigEffect) => {
      this.onUnavailableAction(effect.message);
    });
    model.initialize(context, appContainer().downloadCacheSettingsGateway,
      appContainer().clearBookCache, appContainer().shrinkDatabase);
  }

  onPageShow(): void {
    // 别处清过缓存后回来，数字要跟上（上游靠 init 一次，本地加这一跳）。
    this.model?.refreshCacheSizes();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  private dispatch(intent: DownloadCacheConfigIntent): void {
    this.model?.onIntent(intent);
  }

  /** 上游 `ClickableSettingItem(onClick = ShowDialog(...))`。 */
  private showDialog(dialog: DownloadCacheConfigDialog): void {
    this.dispatch(downloadCacheIntentShowDialog(dialog));
  }

  private confirmDialog(): void {
    this.dispatch(downloadCacheIntentConfirmDialog());
  }

  private dismissDialog(): void {
    this.dispatch(downloadCacheIntentDismissDialog());
  }

  /** 上游 `R.string.cache_size_mb` = `%1$.1f MB`。 */
  private sizeText(mb: number): string {
    return `${mb.toFixed(1)} MB`;
  }

  /** 本地独有：整本正文内存缓存上限，仍写本地仓储（上游无此字段）。 */
  private saveBookContentCacheMb(value: number): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next: CacheSettings = copyCacheSettings(appContainer().cacheSettings.get());
    next.bookContentCacheMb = value;
    this.bookContentCacheMb = value;
    appContainer().cacheSettings.save(context, next);
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  build() {
    Column() {
      CollapsingSettingsHeader({ title: Strings.get('download_cache_config'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          // 上游 `SplicedColumnGroup(R.string.http_cache)`：封面缓存 / 漫画缓存两行，
          // description 都是 `cache_size_mb`（`%1$.1f MB`）。
          UiSection({ title: Strings.get('http_cache') }) {
            UiAction({
              title: Strings.get('cover_cache'),
              detail: this.sizeText(this.uiState.coverCacheSizeMb),
              onSelect: () => this.showDialog(DownloadCacheConfigDialog.ClearCoverCache)
            })
            UiAction({
              showDivider: false,
              title: Strings.get('manga_cache'),
              detail: this.sizeText(this.uiState.mangaCacheSizeMb),
              onSelect: () => this.showDialog(DownloadCacheConfigDialog.ClearMangaCache)
            })
          }
          // 上游 `SplicedColumnGroup(R.string.download_setting)`：四个滑块。
          UiSection({ title: '下载' }) {
            UiSlider({
              title: Strings.get('threads_num_title'),
              detail: Strings.get('threads_num_summary'),
              value: this.uiState.settings.threadCount ?? 16,
              minValue: 1,
              maxValue: 256,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetThreadCount(v))
            })
            UiSlider({
              title: Strings.get('cache_book_threads_num_title'),
              detail: Strings.get('cache_book_threads_num_summary'),
              value: this.uiState.settings.cacheBookThreadCount ?? 16,
              minValue: 1,
              maxValue: 8,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetCacheBookThreadCount(v))
            })
            // 上游 `pre_download_s`「预先下载向后 %s 章正文」/`pre_download_prev_s`「预先下载向前 %s 章正文」
            // （`values-zh-rCN/strings.xml:1139-1143`），0 视为关闭。
            UiSlider({
              title: Strings.get('pre_download'),
              detail: `预先下载向后 ${this.uiState.settings.preDownloadNum ?? 10} 章正文`,
              value: this.uiState.settings.preDownloadNum ?? 10,
              minValue: 0,
              maxValue: 100,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetPreDownloadNum(v))
            })
            // 上游无此字段，本地架构差异（整本正文缓存策略）引入；detail 为本地可读说明。
            UiSlider({
              title: Strings.get('pre_download_prev'),
              detail: `预先下载向前 ${this.uiState.settings.preDownloadNumPrev ?? 0} 章正文`,
              value: this.uiState.settings.preDownloadNumPrev ?? 0,
              minValue: 0,
              maxValue: 100,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetPreDownloadNumPrev(v))
            })
            UiSlider({
              showDivider: false,
              title: '整本正文内存缓存上限',
              detail: '单位 MB；超过就不缓存整本正文',
              value: this.bookContentCacheMb,
              minValue: 1,
              maxValue: 512,
              onChange: (v: number) => this.saveBookContentCacheMb(v)
            })
          }
          // 上游 `SplicedColumnGroup(R.string.image_cache)`：图片绘制缓存 / 漫画保留数量。
          UiSection({ title: Strings.get('image_cache') }) {
            UiSlider({
              title: Strings.get('bitmap_cache_size'),
              detail: `当前最大缓存 ${this.uiState.settings.bitmapCacheSize ?? 50} MB`,
              value: this.uiState.settings.bitmapCacheSize ?? 50,
              minValue: 1,
              maxValue: 2047,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetBitmapCacheSize(v))
            })
            UiSlider({
              showDivider: false,
              title: Strings.get('image_retain_number'),
              detail: `保留已读章节数量 ${this.uiState.settings.imageRetainNum ?? 0}`,
              value: this.uiState.settings.imageRetainNum ?? 0,
              minValue: 0,
              maxValue: 100,
              onChange: (v: number) => this.dispatch(downloadCacheIntentSetImageRetainNum(v))
            })
          }
          // 上游 `SplicedColumnGroup(R.string.network)`：用户代理 Input + Cronet Switch。
          UiSection({ title: Strings.get('network') }) {
            UiInput({
              title: Strings.get('user_agent'),
              value: this.uiState.settings.userAgent ?? '',
              defaultValue: '',
              onConfirm: (v: string) => this.dispatch(downloadCacheIntentSetUserAgent(v))
            })
            // 上游 `SwitchSettingItem("Cronet", pref_cronet_summary)`。Cronet 是 Chromium 网络栈，
            // 鸿蒙平台无此能力（`docs/CODE-CONVENTIONS.md` 第十节第 2 小节已登记该条证据）：
            // 控件保留原位置、原文案，点击弹「当前平台无法适配」，不落库、不伪造开关态。
            UiSwitch({
              showDivider: false,
              title: 'Cronet',
              detail: Strings.get('pref_cronet_summary'),
              value: this.uiState.settings.cronetEnabled ?? false,
              onChange: (_enabled: boolean) => {
                this.onUnavailableAction('「Cronet」当前平台无法适配：鸿蒙平台无 Chromium 网络栈');
              }
            })
          }
          // 上游 `SplicedColumnGroup(R.string.other_setting)`：清理缓存 / 压缩数据库。
          UiSection({ title: '高级' }) {
            UiAction({
              title: Strings.get('clear_cache'),
              detail: Strings.get('clear_cache_summary'),
              onSelect: () => this.showDialog(DownloadCacheConfigDialog.ClearBookCache)
            })
            UiAction({
              showDivider: false,
              title: Strings.get('shrink_database'),
              detail: Strings.get('shrink_database_summary'),
              onSelect: () => this.showDialog(DownloadCacheConfigDialog.ShrinkDatabase)
            })
          }
        }.width('100%').padding({ top: 6 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())

      // 上游四个 AppAlertDialog：前三处正文 `sure_del`「是否确认删除?」，压缩数据库是 `sure`「确认」。
      if (this.uiState.dialog === DownloadCacheConfigDialog.ClearCoverCache) {
        AppAlertDialog({
          title: Strings.get('cover_cache'),
          text: Strings.get('sure_del'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.confirmDialog(),
          onDismiss: () => this.dismissDialog()
        })
      }
      if (this.uiState.dialog === DownloadCacheConfigDialog.ClearMangaCache) {
        AppAlertDialog({
          title: Strings.get('manga_cache'),
          text: Strings.get('sure_del'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.confirmDialog(),
          onDismiss: () => this.dismissDialog()
        })
      }
      if (this.uiState.dialog === DownloadCacheConfigDialog.ClearBookCache) {
        AppAlertDialog({
          title: Strings.get('clear_cache'),
          text: Strings.get('sure_del'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.confirmDialog(),
          onDismiss: () => this.dismissDialog()
        })
      }
      if (this.uiState.dialog === DownloadCacheConfigDialog.ShrinkDatabase) {
        AppAlertDialog({
          title: Strings.get('shrink_database'),
          text: '确认',
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.confirmDialog(),
          onDismiss: () => this.dismissDialog()
        })
      }
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

