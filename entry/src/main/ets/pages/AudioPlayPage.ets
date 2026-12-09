/**
 * 有声书播放页。
 *
 * 上游 `ui/book/audio/AudioPlayScreen.kt`（870 行）逐段对齐，状态层用
 * `viewmodel/AudioPlayViewModel.ets`（上游 `AudioPlayViewModel.kt` 370 行）+
 * `viewmodel/AudioPlayCoordinator.ets`（上游 `AudioPlayCoordinator.kt` 303 行）。
 *
 * 页面结构与听书播放页（`pages/ReadAloudPlayerPage.ets`）同构：
 * 背景层 + 内容层（三页 Swiper）+ 顶栏 / 底栏叠加层 + 六个 sheet。
 * 上游是 `AppScaffold(alwaysDrawBehindBars = true)`，三层叠加、内容层吃整屏高度，
 * 三页各自用 `pageContentPadding`（状态栏 + 88dp / 导航栏 + 216dp）让位。
 * 本地早先在听书页踩过「Column 线性堆叠导致高度被扣两遍」的坑，这里直接用叠加写法。
 *
 * 平台差异（如实标注，不静默降级）：
 *  - 上游 `HorizontalPager` → ArkUI `Swiper`（`.loop(false)`，与上游默认不循环一致）。
 *  - 上游 `LazyColumn` → `List` + `ForEach`。列表虚拟化统一在阶段B「列表虚拟化」那一批做，
 *    这里沿用听书页的写法，不单独给歌词页开一条不同的路径。
 *  - 上游歌词滚动是「先 scrollToItem 到上方一段，再 animateScrollBy 滑下来」两段；
 *    本地 `Scroller.scrollToIndex` 支持 `extraOffset`，合成一段带动画的滚动即可落到
 *    同一位置（激活行停在视口 32% 处），少了一段 80ms 级别的接近动画。
 *  - 上游 `AppModalBottomSheet` → `components/ReaderSheetShell`（听书页同款）。
 */
import { LengthMetrics } from '@kit.ArkUI';
// 剪贴板在 BasicServicesKit 而不是 ArkUI（`components/booksource/ExploreKindItem.ets:34` 同写法）。
import { pasteboard } from '@kit.BasicServicesKit';
import { AppGlyph } from '../components/AppGlyph';
import { AppLogSheet } from '../components/AppLogSheet';
import { PlayerAdjustmentSlider } from '../components/PlayerAdjustmentSlider';
import { PlayerBackground } from '../components/PlayerBackground';
import { PlayerProgressSlider } from '../components/PlayerProgressSlider';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  BODY_LARGE,
  BODY_SMALL,
  LABEL_LARGE,
  LABEL_SMALL,
  TITLE_LARGE_EMPHASIZED,
  TITLE_LARGE_EMPHASIZED_LINE_HEIGHT,
  TITLE_MEDIUM,
  TITLE_MEDIUM_EMPHASIZED,
  TITLE_MEDIUM_EMPHASIZED_LINE_HEIGHT
} from '../components/typography/TypographyTokens';
import { appContext } from '../di/AppContext';
import { appContainer } from '../di/AppContainer';
import {
  AudioLyricLine,
  AudioPlayIntent,
  AudioPlayIntentKind,
  AudioPlayMode,
  AudioPlaySheet,
  AudioPlaySheetKind,
  AudioPlayUiState,
  CoverRatio,
  PlayStatus,
  ReadAloudBgMode,
  audioPlayIntentBackPressed,
  audioPlayIntentChangePlayMode,
  audioPlayIntentChangeSource,
  audioPlayIntentCopyPlayUrl,
  audioPlayIntentCycleBgMode,
  audioPlayIntentDismissSheet,
  audioPlayIntentEditSource,
  audioPlayIntentInit,
  audioPlayIntentLogin,
  audioPlayIntentNextChapter,
  audioPlayIntentOpenSheet,
  audioPlayIntentPreviousChapter,
  audioPlayIntentSeekTo,
  audioPlayIntentSelectChapter,
  audioPlayIntentSetAudioGain,
  audioPlayIntentSetCloseCredits,
  audioPlayIntentSetCoverRatio,
  audioPlayIntentSetOpenCredits,
  audioPlayIntentSetSpeed,
  audioPlayIntentSetTimer,
  audioPlayIntentStop,
  audioPlayIntentToggleMediaControl,
  audioPlayIntentTogglePlay,
  audioPlayIntentToggleWakeLock,
  audioPlaySheetCoverRatioOptions,
  audioPlaySheetGain,
  audioPlaySheetLog,
  audioPlaySheetSkipCredits,
  audioPlaySheetSpeed,
  audioPlaySheetTimer,
  emptyAudioPlayUiState
} from '../domain/contract/AudioPlayContract';
import { AudioPlayEffect, AudioPlayEffectKind } from '../domain/contract/AudioPlayContract';
import { AppLog } from '../lib/AppLog';
import { AudioPlay } from '../model/AudioPlay';
import { AudioPlayService } from '../background/AudioPlayService';
import { PlayerChapterRow } from './ReadAloudPlayerPage';
import { AudioPlayCoordinator } from '../viewmodel/AudioPlayCoordinator';
import { AudioPlayViewModel, playerBgModeLabel, playModeContentDescription } from '../viewmodel/AudioPlayViewModel';
import { Strings } from '../lib/Strings';

/** 上游 `AUDIO_GAIN_MIN` / `AUDIO_GAIN_MAX`（AudioPlayScreen.kt:497-498）。 */
export const AUDIO_GAIN_MIN: number = -6000;
export const AUDIO_GAIN_MAX: number = 6000;
/** 上游 `CREDITS_MAX_SECONDS`（AudioPlayScreen.kt:499）。 */
export const CREDITS_MAX_SECONDS: number = 180;
/** 上游 `AudioSpeedSheet` 的 `valueRange = 0.5f..5.0f`。 */
export const AUDIO_SPEED_MIN: number = 0.5;
export const AUDIO_SPEED_MAX: number = 5.0;
/** 顶栏与底栏让位高度，与听书页同值（上游 `88.dp` / `216.dp`）。 */
const PLAYER_TOP_PADDING: number = 88;
const PLAYER_BOTTOM_PADDING: number = 216;
/** 菜单面板宽度，与书架管理等页同口径。 */
const PLAYER_MENU_WIDTH: number = 260;
/** 增益滑块的吸附步长（上游 `(it / 500f).roundToInt() * 500f`）。 */
const GAIN_STEP_MB: number = 500;
/** 歌词滚动：激活行停在视口高度的这个比例处（上游 `viewportHeight * 0.32f`）。 */
const LYRIC_ANCHOR_RATIO: number = 0.32;
/** 歌词滚动动画时长（上游 `tween(520, FastOutSlowInEasing)`）。 */
const LYRIC_SCROLL_DURATION: number = 520;

/**
 * 上游 `formatAudioTime`（AudioPlayScreen.kt:838-846）：
 * 一小时以上 `h:mm:ss`，否则 `mm:ss`，负值先夹到 0。
 */
export function formatAudioTime(valueMs: number): string {
  const totalSeconds: number = Math.max(0, Math.floor(valueMs / 1000));
  const hours: number = Math.floor(totalSeconds / 3600);
  const minutes: number = Math.floor((totalSeconds % 3600) / 60);
  const seconds: number = totalSeconds % 60;
  const pad2 = (value: number): string => value < 10 ? `0${value}` : `${value}`;
  if (hours > 0) {
    return `${hours}:${pad2(minutes)}:${pad2(seconds)}`;
  }
  return `${pad2(minutes)}:${pad2(seconds)}`;
}

/**
 * 上游 `formatGain`（AudioPlayScreen.kt:848-852）：
 * 毫贝换算成 dB 后带一位小数，0 固定写 `0.0 dB`（不是 `+0.0 dB`）。
 */
export function formatGain(gainMb: number): string {
  const db: number = gainMb / 1000;
  if (db === 0) {
    return '0.0 dB';
  }
  const sign: string = db > 0 ? '+' : '';
  return `${sign}${db.toFixed(1)} dB`;
}

/**
 * 上游 `PlaybackTimer` 的分钟档上限，用于定时 sheet 的右端标签。
 * 直接取 `readaloud/PlaybackTimer` 的常量，避免两处各写一个 180。
 */
const TIMER_MAX_MINUTES: number = 180;

/**
 * 上游 `AudioPlayScreen`。
 *
 * 宿主（`pages/Index.ets`）只负责路由与副作用落点；页面自己持 ViewModel，
 * 与听书播放页「Index 持状态、页面只渲染」的分工不同 —— 上游有声书页也是
 * `AudioPlayScreen(bookUrl, inBookshelf, onDismiss)` 自己 `koinViewModel` 取状态。
 */
@Component
export struct AudioPlayPage {
  /** 要播的书；空串表示沿用引擎里当前这本（上游 `bookUrl.ifBlank { AudioPlay.book?.bookUrl }`）。 */
  @Prop bookUrl: string = '';
  /** 是否从书架进入（上游 `AudioPlayViewModel.init(bookUrl, inBookshelf)`）。 */
  @Prop inBookshelf: boolean = false;
  /** 形变宿主是否自己画背景；与听书页同口径，宿主画时本页不画第二遍。 */
  @Prop showBackground: boolean = false;
  /** 收起播放页（上游 `Finish` effect）。 */
  onDismiss: () => void = () => {};
  /** 打开换源面板（上游 `OpenChangeSource` effect 由 MainNavGraph 置 `showAudioChangeSource`）。 */
  onChangeSource: (bookName: string, author: string) => void = (_bookName: string, _author: string) => {};
  /** 打开书源登录（上游 `OpenLogin`）。 */
  onLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源编辑（上游 `OpenEditSource`）。 */
  onEditSource: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 换源后打开阅读器（上游 `OpenBookReader`）。 */
  onOpenBookReader: (bookUrl: string) => void = (_bookUrl: string) => {};

  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') textSecondary: string = '#494C59';
  @StorageProp('themeColorSurfacePrimary') surfacePrimary: string = '#FFFFFF';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('appBottomInset') appBottomInset: number = 0;

  /** 页面唯一状态对象（上游 `uiState: StateFlow<AudioPlayUiState>`）。 */
  @State state: AudioPlayUiState = emptyAudioPlayUiState();
  @State menuVisible: boolean = false;
  /** 三个滑块的拖动预览值；上游 `remember(state.x)` 同义，落库走 onValueChangeFinished。 */
  @State openCreditsPreview: number = 0;
  @State closeCreditsPreview: number = 0;
  @State gainPreview: number = 0;
  @State speedPreview: number = 1;
  @State timerPreview: number = 0;
  /** 歌词列表当前视口高度（vp），用于把激活行滚到 32% 处。 */
  @State lyricViewportHeight: number = 0;

  private coordinator: AudioPlayCoordinator | undefined = undefined;
  private viewModel: AudioPlayViewModel | undefined = undefined;
  private lyricScroller: Scroller = new Scroller();
  private tocScroller: Scroller = new Scroller();
  /** 上一次把哪一行滚到了锚点，避免同一行反复触发滚动。 */
  private lastAnchoredLine: number = -1;

  aboutToAppear(): void {
    const coordinator = new AudioPlayCoordinator();
    const viewModel = new AudioPlayViewModel(coordinator);
    this.coordinator = coordinator;
    this.viewModel = viewModel;
    coordinator.start();
    viewModel.bindStateSink((next: AudioPlayUiState): void => {
      this.state = next;
      this.syncSheetPreviews();
      this.anchorActiveLyric();
    });
    viewModel.bindEffectSink((effect: AudioPlayEffect): void => this.handleEffect(effect));
    const context = appContext();
    // 背景档与封面比例是同步读缓存的，必须先 load 一次，否则首帧拿不到用户设置。
    appContainer().audioPlaySettings.load(context).then((): void => {
      viewModel.onIntent(audioPlayIntentInit(this.bookUrl, this.inBookshelf));
    }).catch((error: Object): void => {
      AppLog.put(`读取有声书播放设置失败: ${errorMessage(error)}`);
      viewModel.onIntent(audioPlayIntentInit(this.bookUrl, this.inBookshelf));
    });
  }

  aboutToDisappear(): void {
    if (this.viewModel !== undefined) {
      this.viewModel.dispose();
      this.viewModel = undefined;
    }
    this.coordinator = undefined;
  }

  private send(intent: AudioPlayIntent): void {
    if (this.viewModel !== undefined) {
      this.viewModel.onIntent(intent);
    }
  }

  /**
   * 上游 `MainNavGraph.kt:1990-2014` 的 effect 消费分支。
   * 导航类副作用交给宿主执行（本地没有 Navigation 3，路由在 `pages/Index.ets`）。
   */
  private handleEffect(effect: AudioPlayEffect): void {
    switch (effect.kind) {
      case 'Finish' as AudioPlayEffectKind:
        this.onDismiss();
        break;
      case 'ShowToast' as AudioPlayEffectKind:
        this.getUIContext().getPromptAction().showToast({ message: effect.textValue });
        break;
      case 'OpenChangeSource' as AudioPlayEffectKind:
        this.onChangeSource(effect.textValue, effect.secondText);
        break;
      case 'OpenLogin' as AudioPlayEffectKind:
        this.onLogin(effect.textValue);
        break;
      case 'CopyPlayUrl' as AudioPlayEffectKind:
        void this.copyPlayUrl();
        break;
      case 'OpenEditSource' as AudioPlayEffectKind:
        this.onEditSource(effect.textValue);
        break;
      case 'OpenBookReader' as AudioPlayEffectKind:
        this.onOpenBookReader(effect.textValue);
        break;
      default:
        break;
    }
  }

  /**
   * 上游 `copyAudioPlayUrl()`：拷的是**服务当前真正在播的地址**
   * （`AudioPlayService.url`），不是章节里解析出来的原始 URL —— 后者可能还带
   * 未展开的模板变量。空地址不拷，避免把空串塞进剪贴板。
   */
  private async copyPlayUrl(): Promise<void> {
    const url: string = AudioPlayService.currentUrl();
    if (url.length === 0) {
      return;
    }
    try {
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
      await pasteboard.getSystemPasteboard().setData(data);
    } catch (error) {
      AppLog.put(`拷贝播放 URL 失败: ${errorMessage(error)}`);
    }
  }

  /** sheet 打开时把预览值对齐到当前真实值（上游 `remember(state.x)` 的初值语义）。 */
  private syncSheetPreviews(): void {
    const sheet = this.state.activeSheet;
    if (sheet === undefined) {
      return;
    }
    if (sheet.kind === 'SkipCredits') {
      this.openCreditsPreview = this.state.openCredits;
      this.closeCreditsPreview = this.state.closeCredits;
    } else if (sheet.kind === 'Gain') {
      this.gainPreview = this.state.audioGain;
    } else if (sheet.kind === 'Speed') {
      this.speedPreview = this.state.speed;
    } else if (sheet.kind === 'Timer') {
      this.timerPreview = this.state.timerMinutes;
    }
  }

  /** 背景档：1=封面模糊档恒按深色画（与听书页 `isDarkBg()` 同判据）。 */
  private isDarkBg(): boolean {
    if (this.state.bgMode === ReadAloudBgMode.Blur) {
      return true;
    }
    return !this.isLightColor(this.surfacePrimary);
  }

  private isLightColor(hex: string): boolean {
    const h: string = hex.replace('#', '');
    if (h.length < 6) {
      return false;
    }
    const r: number = parseInt(h.substring(0, 2), 16);
    const g: number = parseInt(h.substring(2, 4), 16);
    const b: number = parseInt(h.substring(4, 6), 16);
    return (r * 299 + g * 587 + b * 114) / 1000 > 160;
  }

  private foreground(): string {
    return this.isDarkBg() ? '#F0F0F2' : this.textPrimary;
  }

  private foregroundDim(): string {
    return this.isDarkBg() ? '#B9BAC0' : this.textSecondary;
  }

  /**
   * 上游 `LaunchedEffect(lyricLines, activeLine)`：把当前朗读行滚到视口 32% 处。
   *
   * 上游分两段（先 `scrollToItem` 到上方 `targetDistance + approachDistance`，再
   * `animateScrollBy(approachDistance)`）；本地 `Scroller.scrollToIndex` 带
   * `extraOffset`，一段就能落到同一位置，少了 8% 视口高度的接近动画。
   * 同一行只滚一次，否则每秒的进度回调会把用户的手动滚动拽回去。
   */
  private anchorActiveLyric(): void {
    const lines: AudioLyricLine[] = this.state.lyricLines;
    if (lines.length === 0) {
      this.lastAnchoredLine = -1;
      return;
    }
    let activeLine: number = -1;
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].timestampMs <= this.state.position) {
        activeLine = i;
      } else {
        break;
      }
    }
    if (activeLine < 0 || activeLine === this.lastAnchoredLine) {
      return;
    }
    this.lastAnchoredLine = activeLine;
    if (this.lyricViewportHeight <= 0) {
      return;
    }
    const targetDistance: number = this.lyricViewportHeight * LYRIC_ANCHOR_RATIO;
    this.lyricScroller.scrollToIndex(activeLine, true, ScrollAlign.START,
      { extraOffset: LengthMetrics.vp(-targetDistance) });
  }

  /** 上游顶栏十项菜单（AudioPlayScreen.kt:196-300），顺序固定，`login` 只在可登录时出现。 */
  private menuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'change_source', title: Strings.get('change_origin'), icon: 'swap' }
    ];
    if (this.state.canLogin) {
      items.push({ key: 'login', title: Strings.get('login'), icon: 'login' });
    }
    items.push({ key: 'copy_play_url', title: Strings.get('copy_play_url'), icon: 'contentCopy' });
    items.push({ key: 'edit_source', title: Strings.get('edit_book_source'), icon: 'edit' });
    items.push({ key: 'skip_credits', title: Strings.get('audio_play_skip_credits'), icon: 'fastForward' });
    items.push({ key: 'gain', title: Strings.get('audio_play_gain'), icon: 'volumeUp' });
    items.push({ key: 'cover_ratio', title: Strings.get('audio_play_cover_ratio'), icon: 'crop' });
    items.push({ key: 'wake_lock', title: Strings.get('audio_play_wake_lock'), icon: 'lock', selected: this.state.wakeLockEnabled });
    items.push({
      key: 'media_control',
      title: '系统媒体控制兼容',
      icon: 'headphones',
      selected: this.state.mediaControlEnabled
    });
    items.push({ key: 'log', title: Strings.get('log'), icon: 'info' });
    return items;
  }

  private onMenuSelect(key: string): void {
    this.menuVisible = false;
    switch (key) {
      case 'change_source':
        this.send(audioPlayIntentChangeSource());
        break;
      case 'login':
        this.send(audioPlayIntentLogin());
        break;
      case 'copy_play_url':
        this.send(audioPlayIntentCopyPlayUrl());
        break;
      case 'edit_source':
        this.send(audioPlayIntentEditSource());
        break;
      case 'skip_credits':
        this.send(audioPlayIntentOpenSheet(audioPlaySheetSkipCredits()));
        break;
      case 'gain':
        this.send(audioPlayIntentOpenSheet(audioPlaySheetGain()));
        break;
      case 'cover_ratio':
        this.send(audioPlayIntentOpenSheet(audioPlaySheetCoverRatioOptions()));
        break;
      case 'wake_lock':
        this.send(audioPlayIntentToggleWakeLock());
        break;
      case 'media_control':
        this.send(audioPlayIntentToggleMediaControl());
        break;
      case 'log':
        this.send(audioPlayIntentOpenSheet(audioPlaySheetLog()));
        break;
      default:
        break;
    }
  }

  private sheetShowing(kind: AudioPlaySheetKind): boolean {
    const sheet: AudioPlaySheet | undefined = this.state.activeSheet;
    return sheet !== undefined && sheet.kind === kind;
  }

  private dismissSheet(): void {
    this.send(audioPlayIntentDismissSheet());
  }

  @Builder
  private MenuPanel() {
    UiMenuPanel({
      items: this.menuItems(),
      panelWidth: PLAYER_MENU_WIDTH,
      onSelect: (key: string): void => this.onMenuSelect(key)
    })
  }

  @Builder
  private TopBar() {
    Row() {
      // 上游 `MediumPlainButton(icon = AppIcons.Back)`：44dp 圆形透明按钮。
      Stack({ alignContent: Alignment.Center }) {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.foreground())
      }
      .width(44).height(44)
      .borderRadius(22)
      .onClick(() => this.send(audioPlayIntentBackPressed()))
      .accessibilityText(Strings.get('back'))

      Blank()

      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.foreground() })
      }
      .width(44).height(44)
      .borderRadius(22)
      .onClick(() => { this.menuVisible = !this.menuVisible; })
      .accessibilityText(Strings.get('more_menu'))
      .bindPopup(this.menuVisible, {
        builder: this.MenuPanel,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PLAYER_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.menuVisible = event.isVisible; }
      })
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
  }

  /**
   * 上游 `PlayerTocPage`：分卷行用小字 + 强调色，章节行带当前章图标；
   * 层级用 `tocLevel` 换算左缩进（`min(6, max(0, level)) * 10`），与听书页同算法。
   */
  @Builder
  private TocPage() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.state.chapters.length === 0) {
        Text(Strings.get('chapter_list_empty'))
          .fontSize(BODY_LARGE).fontColor(this.foregroundDim())
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 32, bottom: 32 })
      } else {
        List({ scroller: this.tocScroller }) {
          ForEach(this.state.chapters, (row: PlayerChapterRow) => {
            ListItem() {
              if (row.isVolume) {
                Text(row.title)
                  .fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium)
                  .fontColor(this.state.bgMode === ReadAloudBgMode.Transparent ? this.foreground() : '#CF3E40')
                  .width('100%')
                  .padding({
                    left: Math.min(6, Math.max(0, row.tocLevel)) * 10,
                    right: 0,
                    top: 12,
                    bottom: 4
                  })
              } else {
                Row() {
                  if (row.index === this.state.chapterIndex) {
                    Image($r('app.media.reader_pause')).width(16).height(16)
                      .fillColor(this.foreground())
                      .margin({ right: 6 })
                  }
                  Text(row.title)
                    .fontSize(BODY_SMALL)
                    .fontWeight(row.index === this.state.chapterIndex ? FontWeight.Medium : FontWeight.Normal)
                    .fontColor(row.index === this.state.chapterIndex ? this.foreground() : this.foregroundDim())
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                }
                .width('100%')
                .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                .borderRadius(12)
                .backgroundColor(row.index === this.state.chapterIndex
                  ? (this.isDarkBg() ? '#33FFFFFF' : '#1A000000')
                  : Color.Transparent)
                .margin({ left: Math.min(6, Math.max(0, row.tocLevel)) * 10 })
                .onClick(() => this.send(audioPlayIntentSelectChapter(row.index)))
              }
            }
          }, (row: PlayerChapterRow) => `${row.index}:${row.title}`)
        }
        .width('100%').height('100%')
        .padding({ left: 16, right: 16 })
        .contentStartOffset(12 + PLAYER_TOP_PADDING)
        .contentEndOffset(12 + PLAYER_BOTTOM_PADDING)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%').height('100%')
  }

  /** 封面比例对应的宽高比；`Square` / `Circle` 都是 1:1。 */
  private coverAspect(): number {
    return this.state.coverRatio === CoverRatio.Book ? 5 / 7 : 1;
  }

  /**
   * 上游 `AudioCoverPage`：封面 + 书名 + 章名。
   * 四档比例：Square/Circle 用 `aspectRatio(1)`；Book 用 `64%` 宽 + 5:7；
   * Unrestricted 用 `64%` 的方框。Circle 额外裁成圆形（上游 `circular = coverRatio == Circle`）。
   */
  @Builder
  private CoverPage() {
    Column() {
      Row() {
        if (this.state.coverPath !== undefined && this.state.coverPath.length > 0) {
          Image(this.state.coverPath)
            .width('64%')
            .aspectRatio(this.coverAspect())
            .objectFit(ImageFit.Cover)
            .borderRadius(this.state.coverRatio === CoverRatio.Circle ? 999 : 8)
            .clip(this.state.coverRatio === CoverRatio.Circle)
        } else {
          Column() {
            Text(this.state.bookName.length > 0 ? this.state.bookName.substring(0, 1) : '')
              .fontSize(40).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
          }
          .width('64%')
          .aspectRatio(this.coverAspect())
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#CF3E40')
          .borderRadius(this.state.coverRatio === CoverRatio.Circle ? 999 : 8)
          .clip(this.state.coverRatio === CoverRatio.Circle)
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Column() {
        Text(this.state.bookName)
          .fontSize(TITLE_LARGE_EMPHASIZED).lineHeight(TITLE_LARGE_EMPHASIZED_LINE_HEIGHT)
          .fontWeight(FontWeight.Medium).fontColor(this.foreground())
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center).width('100%')
        Text(this.state.chapterTitle)
          .fontSize(TITLE_MEDIUM_EMPHASIZED).lineHeight(TITLE_MEDIUM_EMPHASIZED_LINE_HEIGHT)
          .fontWeight(FontWeight.Medium).fontColor(this.foreground())
          .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center).width('100%')
          .margin({ top: 10 })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%').height('100%')
    .padding({ left: 24, right: 24, top: PLAYER_TOP_PADDING, bottom: PLAYER_BOTTOM_PADDING })
  }

  /**
   * 上游 `AudioLyricPage`：激活行 `onSurface`、其余 `onSurfaceVariant @ 50%`，
   * 点行即 seek 到该行时间戳。
   */
  @Builder
  private LyricPage() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.state.lyricLines.length === 0) {
        Text('暂无歌词')
          .fontSize(BODY_LARGE).fontColor(this.foregroundDim())
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 32, bottom: 32 })
      } else {
        List({ scroller: this.lyricScroller, space: 8 }) {
          ForEach(this.state.lyricLines, (line: AudioLyricLine, index: number) => {
            ListItem() {
              Text(line.text)
                .fontSize(TITLE_LARGE_EMPHASIZED).lineHeight(TITLE_LARGE_EMPHASIZED_LINE_HEIGHT)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isActiveLyric(index) ? this.foreground() : this.dimLyricColor())
                .width('100%')
                .padding({ left: 12, right: 12, top: 12, bottom: 12 })
                .borderRadius(16)
                .onClick(() => this.send(audioPlayIntentSeekTo(line.timestampMs)))
            }
          }, (line: AudioLyricLine, index: number) => `${line.timestampMs}:${index}`)
        }
        .width('100%').height('100%')
        .padding({ left: 16, right: 16 })
        .contentStartOffset(PLAYER_TOP_PADDING)
        .contentEndOffset(PLAYER_BOTTOM_PADDING)
        .scrollBar(BarState.Off)
        .onAreaChange((_old: Area, cur: Area) => {
          const height: number = Number(cur.height);
          if (!Number.isNaN(height) && height > 0) {
            this.lyricViewportHeight = height;
          }
        })
      }
    }
    .width('100%').height('100%')
  }

  private isActiveLyric(index: number): boolean {
    const lines: AudioLyricLine[] = this.state.lyricLines;
    let active: number = -1;
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].timestampMs <= this.state.position) {
        active = i;
      } else {
        break;
      }
    }
    return index === active;
  }

  /** 上游 `onSurfaceVariant.copy(alpha = 0.5f)`。 */
  private dimLyricColor(): string {
    return this.isDarkBg() ? '#808A8C96' : '#80494C59';
  }

  @Builder
  private BottomBar() {
    Column() {
      PlayerProgressSlider({
        value: Math.min(Math.max(0, this.state.position), Math.max(1, this.state.duration)),
        maxValue: Math.max(1, this.state.duration),
        activeColor: this.foreground(),
        inactiveColor: this.isDarkBg() ? '#61FFFFFF' : '#61000000',
        onValueChange: (value: number): void => this.send(audioPlayIntentSeekTo(Math.round(value)))
      })
      .width('92%')

      Row() {
        Text(formatAudioTime(this.state.position))
          .fontSize(LABEL_SMALL).fontColor(this.foregroundDim())
        Text(formatAudioTime(this.state.duration))
          .fontSize(LABEL_SMALL).fontColor(this.foregroundDim())
      }
      .width('100%')
      .padding({ left: 24, right: 24 })
      .justifyContent(FlexAlign.SpaceBetween)

      Row() {
        this.RoundIconButton('app.media.app_skip_previous', '上一章', true,
          (): void => this.send(audioPlayIntentPreviousChapter()))
        this.PlayPauseButton()
        this.RoundIconButton('app.media.app_skip_next', '下一章', false,
          (): void => this.send(audioPlayIntentNextChapter()))
      }
      .width('100%')
      .padding({ top: 16, bottom: 4 })
      .justifyContent(FlexAlign.SpaceEvenly)

      Row() {
        this.SmallIconButton(this.state.bgMode === ReadAloudBgMode.FlowingLight ? 'wbTwilight' : 'wbTwilight',
          playerBgModeLabel(this.state.bgMode), (): void => this.send(audioPlayIntentCycleBgMode()))
        this.SmallPlayModeButton()
        this.SmallIconButton('speed', Strings.get('audio_play_speed'),
          (): void => this.send(audioPlayIntentOpenSheet(audioPlaySheetSpeed())))
        this.SmallIconButton('timer', Strings.get('set_timer'),
          (): void => this.send(audioPlayIntentOpenSheet(audioPlaySheetTimer())))
      }
      .width('100%')
      .padding({ top: 16, bottom: 16, left: 24, right: 24 })
      .justifyContent(FlexAlign.SpaceEvenly)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  /** 上游 `playModeIcon`：四种模式各自的图标。 */
  private playModeIcon(): 'playlistPlay' | 'repeatOne' | 'shuffle' | 'repeat' {
    switch (this.state.playMode) {
      case AudioPlayMode.SINGLE_LOOP:
        return 'repeatOne';
      case AudioPlayMode.RANDOM:
        return 'shuffle';
      case AudioPlayMode.LIST_LOOP:
        return 'repeat';
      default:
        return 'playlistPlay';
    }
  }

  /** 上游 `MediumPlainButton`：44dp 圆形透明按钮，禁用时降到 38% 不透明度。 */
  @Builder
  private RoundIconButton(res: string, desc: string, isPrevious: boolean, action: () => void) {
    // 注意：`@Builder` 的参数是**按值传递**，只在首次构建时求值。`enabled` 若当参数传进来，
    // 状态变了也不会刷新——上一章按钮就会一直停在首帧的「不可点」上（点击被 if 挡掉）。
    // 所以这里只收不变的入参，可变的 canPrevious/canNext 在 builder 内部现读 `this.state`。
    Stack({ alignContent: Alignment.Center }) {
      Image($r(res)).width(24).height(24).fillColor(this.foreground())
    }
    .width(48).height(48)
    .borderRadius(24)
    .opacity(this.iconEnabled(isPrevious) ? 1 : 0.38)
    .onClick(() => {
      if (this.iconEnabled(isPrevious)) {
        action();
      }
    })
    .accessibilityText(desc)
  }

  /** 上一章/下一章按钮是否可点（上游 `MediumPlainButton(enabled = state.canPrevious)`）。 */
  private iconEnabled(isPrevious: boolean): boolean {
    return isPrevious ? this.state.canPrevious : this.state.canNext;
  }

  /**
   * 上游 `AnimatedPlayPauseButton`：播放态是「主色容器 + 暂停图标」，
   * 暂停态是「次级容器 + 播放图标」，长按停止。
   * 形变细节（多边形插值）在听书页已有实现，这里用同一套语义的简化呈现，
   * 只保留上游明确的三件事：容器色随状态变、图标随状态变、长按停止。
   */
  @Builder
  private PlayPauseButton() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.state.isLoading) {
        LoadingProgress().width(28).height(28).color(this.foreground())
      } else {
        AppGlyph({
          name: this.state.status === PlayStatus.PLAY ? 'pause' : 'playArrow',
          glyphSize: 32,
          tint: this.foreground()
        })
      }
    }
    .width(64).height(64)
    .borderRadius(32)
    .backgroundColor(this.isDarkBg() ? '#33FFFFFF' : '#1A000000')
    .onClick(() => this.send(audioPlayIntentTogglePlay()))
    .gesture(LongPressGesture().onAction(() => this.send(audioPlayIntentStop())))
    .accessibilityText(this.state.status === PlayStatus.PLAY ? Strings.get('pause') : Strings.get('audio_play'))
  }

  /** 上游 `SmallAnimatedButton`：底栏四个小按钮，图标 + 说明文案竖排。 */
  @Builder
  private SmallIconButton(icon: string, desc: string, action: () => void) {
    // 同 RoundIconButton：参数按值传递，`icon` 若依赖状态（播放模式四种图标）就不会刷新。
    // 这里保留 icon 入参给「不随状态变」的按钮用；播放模式按钮改走 SmallPlayModeButton()。
    Column() {
      AppGlyph({ name: icon as ESObject, glyphSize: 20, tint: this.foregroundDim() })
      Text(desc)
        .fontSize(LABEL_SMALL).fontColor(this.foregroundDim())
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 4 })
    }
    .padding({ left: 4, right: 4 })
    .onClick(() => action())
    .accessibilityText(desc)
  }

  /** 播放模式按钮：图标与文案都随 `state.playMode` 变，必须在 builder 内部现读。 */
  @Builder
  private SmallPlayModeButton() {
    Column() {
      AppGlyph({ name: this.playModeIcon() as ESObject, glyphSize: 20, tint: this.foregroundDim() })
      Text(playModeContentDescription(this.state.playMode))
        .fontSize(LABEL_SMALL).fontColor(this.foregroundDim())
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 4 })
    }
    .padding({ left: 4, right: 4 })
    .onClick((): void => this.send(audioPlayIntentChangePlayMode()))
    .accessibilityText(playModeContentDescription(this.state.playMode))
  }

  /**
   * 上游六个 sheet 的统一外壳（`AppModalBottomSheet` + 标题）。
   *
   * ArkTS 的 `@Builder` 方法不能接收「另一个 builder 函数」当参数再调用（会报
   * `'content()' does not meet UI component syntax`），所以外壳做成独立组件
   * `AudioSheetShell`，内容用尾随 `@BuilderParam` 传入 —— 与听书页
   * `ReadAloudPlayerPage.ets` 的 `PlayerSheet` 同一写法。
   */

  /**
   * 上游 `AudioSkipCreditsSheet`：片头 / 片尾两个 0..180 秒滑块。
   * 拖动只改预览，松手才落库（`onValueChangeFinished`），否则每秒写一次库。
   */
  @Builder
  private SkipCreditsSheet() {
    Column() {
      PlayerAdjustmentSlider({
        title: Strings.get('audio_play_open_credits'),
        value: this.openCreditsPreview,
        valueLabel: `${Math.round(this.openCreditsPreview)} 秒`,
        startLabel: '0 秒',
        endLabel: `${CREDITS_MAX_SECONDS} 秒`,
        min: 0,
        max: CREDITS_MAX_SECONDS,
        step: 1,
        dark: this.isDarkBg(),
        onValueChange: (value: number): void => { this.openCreditsPreview = Math.round(value); },
        onValueChangeFinished: (): void =>
          this.send(audioPlayIntentSetOpenCredits(Math.round(this.openCreditsPreview)))
      })
      PlayerAdjustmentSlider({
        title: Strings.get('audio_play_close_credits'),
        value: this.closeCreditsPreview,
        valueLabel: `${Math.round(this.closeCreditsPreview)} 秒`,
        startLabel: '0 秒',
        endLabel: `${CREDITS_MAX_SECONDS} 秒`,
        min: 0,
        max: CREDITS_MAX_SECONDS,
        step: 1,
        dark: this.isDarkBg(),
        onValueChange: (value: number): void => { this.closeCreditsPreview = Math.round(value); },
        onValueChangeFinished: (): void =>
          this.send(audioPlayIntentSetCloseCredits(Math.round(this.closeCreditsPreview)))
      })
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  /** 上游 `AudioGainSheet`：-6000..6000 毫贝，按 500 吸附。 */
  @Builder
  private GainSheet() {
    Column() {
      PlayerAdjustmentSlider({
        title: Strings.get('audio_play_gain'),
        value: this.gainPreview,
        valueLabel: formatGain(Math.round(this.gainPreview)),
        startLabel: formatGain(AUDIO_GAIN_MIN),
        endLabel: formatGain(AUDIO_GAIN_MAX),
        min: AUDIO_GAIN_MIN,
        max: AUDIO_GAIN_MAX,
        step: GAIN_STEP_MB,
        dark: this.isDarkBg(),
        onValueChange: (value: number): void => {
          this.gainPreview = Math.round(value / GAIN_STEP_MB) * GAIN_STEP_MB;
        },
        onValueChangeFinished: (): void =>
          this.send(audioPlayIntentSetAudioGain(Math.round(this.gainPreview)))
      })
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  /**
   * 上游 `AudioCoverRatioSheet`：四个选项，点完先关面板再写设置
   * （上游 `onDismissRequest()` 在 `onIntent(SetCoverRatio)` 之前）。
   */
  @Builder
  private CoverRatioSheet() {
    Column() {
      ForEach(this.coverRatioOptions(), (item: CoverRatioOption) => {
        Row() {
          AppGlyph({ name: item.icon, glyphSize: 20, tint: this.foreground() })
            .margin({ right: 12 })
          Text(item.label).fontSize(BODY_LARGE).fontColor(this.foreground()).layoutWeight(1)
          if (this.state.coverRatio === item.value) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: '#CF3E40' })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 14 })
        .onClick((): void => {
          this.dismissSheet();
          this.send(audioPlayIntentSetCoverRatio(item.value));
        })
      }, (item: CoverRatioOption) => `${item.value}`)
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  private coverRatioOptions(): CoverRatioOption[] {
    return [
      { value: CoverRatio.Square, label: '方形', icon: 'cropSquare' },
      { value: CoverRatio.Circle, label: Strings.get('cover_ratio_circle'), icon: 'radioButtonUnchecked' },
      { value: CoverRatio.Book, label: Strings.get('cover_ratio_book'), icon: 'book' },
      { value: CoverRatio.Unrestricted, label: Strings.get('cover_ratio_unrestricted'), icon: 'cropFree' }
    ];
  }

  /** 上游 `AudioSpeedSheet`：0.5X..5.0X，停止态禁用（`enabled = status != STOP`）。 */
  @Builder
  private SpeedSheet() {
    Column() {
      PlayerAdjustmentSlider({
        title: Strings.get('audio_play_speed'),
        value: this.speedPreview,
        valueLabel: `${this.speedPreview.toFixed(1)}X`,
        startLabel: `${AUDIO_SPEED_MIN.toFixed(1)}X`,
        endLabel: `${AUDIO_SPEED_MAX.toFixed(1)}X`,
        min: AUDIO_SPEED_MIN,
        max: AUDIO_SPEED_MAX,
        step: 0.1,
        dark: this.isDarkBg(),
        sliderEnabled: this.state.status !== PlayStatus.STOP,
        onValueChange: (value: number): void => { this.speedPreview = value; },
        onValueChangeFinished: (): void => this.send(audioPlayIntentSetSpeed(this.speedPreview))
      })
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  /** 上游 `AudioTimerSheet`：0..180 分钟，0 显示「关闭」。 */
  @Builder
  private TimerSheet() {
    Column() {
      PlayerAdjustmentSlider({
        title: Strings.get('set_timer'),
        value: this.timerPreview,
        valueLabel: this.timerPreview <= 0 ? '关闭' : `${Math.round(this.timerPreview)} 分钟`,
        startLabel: '关闭',
        endLabel: `${TIMER_MAX_MINUTES} 分钟`,
        min: 0,
        max: TIMER_MAX_MINUTES,
        step: 1,
        dark: this.isDarkBg(),
        onValueChange: (value: number): void => { this.timerPreview = Math.round(value); },
        onValueChangeFinished: (): void => this.send(audioPlayIntentSetTimer(Math.round(this.timerPreview)))
      })
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.showBackground) {
        PlayerBackground({
          bgIndex: this.state.bgMode,
          coverUri: this.state.coverPath === undefined ? '' : this.state.coverPath,
          seedColor: '',
          dark: this.isDarkBg(),
          surfaceColor: this.surfacePrimary
        })
      }

      // 内容层吃整屏高度，三页各自用 pageContentPadding 让位给顶栏 / 底栏。
      Swiper() {
        this.TocPage()
        this.CoverPage()
        if (this.state.lyricLines.length > 0) {
          this.LyricPage()
        }
      }
      .index(1)
      .loop(false)
      .indicator(false)
      .width('100%').height('100%')

      // 顶栏 / 底栏叠在内容之上：占满高度两端对齐，中间留空所以不挡内容。
      Column() {
        Row() {
          this.TopBar()
        }
        .width('100%')
        .padding({ top: this.appTopInset })
        .backgroundColor(this.isDarkBg() ? '#33000000' : '#33FFFFFF')

        // 中间留白必须能穿透到下层 Swiper，否则整屏滑动失效；
        // 但外层 Column 不能设 Transparent —— 实测那样整棵子树会从命中测试里被跳过，
        // 顶栏/底栏的按钮全部点不动（日志只剩 Swiper / Grid 参与竞争）。
        Blank()
          .hitTestBehavior(HitTestMode.Transparent)

        this.BottomBar()
      }
      .width('100%').height('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      AudioSheetShell({
        title: Strings.get('audio_play_skip_credits'),
        showing: this.sheetShowing('SkipCredits'),
        dark: this.isDarkBg(),
        surfaceColor: this.surfacePrimary,
        onDismiss: (): void => this.dismissSheet()
      }) {
        this.SkipCreditsSheet()
      }
      AudioSheetShell({
        title: Strings.get('audio_play_gain'),
        showing: this.sheetShowing('Gain'),
        dark: this.isDarkBg(),
        surfaceColor: this.surfacePrimary,
        onDismiss: (): void => this.dismissSheet()
      }) {
        this.GainSheet()
      }
      AudioSheetShell({
        title: Strings.get('audio_play_cover_ratio'),
        showing: this.sheetShowing('CoverRatioOptions'),
        dark: this.isDarkBg(),
        surfaceColor: this.surfacePrimary,
        onDismiss: (): void => this.dismissSheet()
      }) {
        this.CoverRatioSheet()
      }
      AudioSheetShell({
        title: Strings.get('audio_play_speed'),
        showing: this.sheetShowing('Speed'),
        dark: this.isDarkBg(),
        surfaceColor: this.surfacePrimary,
        onDismiss: (): void => this.dismissSheet()
      }) {
        this.SpeedSheet()
      }
      AudioSheetShell({
        title: Strings.get('set_timer'),
        showing: this.sheetShowing('Timer'),
        dark: this.isDarkBg(),
        surfaceColor: this.surfacePrimary,
        onDismiss: (): void => this.dismissSheet()
      }) {
        this.TimerSheet()
      }
      // 日志面板必须用 if 包起来：AppLogSheet 的 build() 没有自带遮罩与显隐判断，
      // 只要被渲染就会一直占位（书架管理页、阅读页都是 `if (showLogSheet) { AppLogSheet(...) }`）。
      if (this.sheetShowing('Log')) {
        AppLogSheet({
          show: true,
          onDismissRequest: (): void => this.dismissSheet()
        })
      }
    }
    .width('100%').height('100%')
  }
}

/**
 * 播放页六个 sheet 的统一外壳（上游 `AppModalBottomSheet` + 标题行）。
 *
 * 做成独立组件而不是 `@Builder` 方法：ArkTS 的 `@Builder` 不能把「另一个 builder 函数」
 * 当参数收进来再调用（`'content()' does not meet UI component syntax`），内容必须走
 * 尾随 `@BuilderParam`。与听书页 `ReadAloudPlayerPage.ets` 的 `PlayerSheet` 同形。
 */
@Component
struct AudioSheetShell {
  @Prop title: string = '';
  @Prop showing: boolean = false;
  @Prop dark: boolean = false;
  @Prop surfaceColor: string = '#FFFFFF';
  onDismiss: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
  }

  build() {
    if (this.showing) {
      ReaderSheetShell({
        scrimColor: '#52000000',
        panelColor: this.dark ? '#1C1D22' : this.surfaceColor,
        panelHeight: 'auto',
        onDismiss: (): void => this.onDismiss()
      }) {
        Row() {
          Text(this.title)
            .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.dark ? '#FFFFFF' : '#1B1C22')
            .layoutWeight(1)
          Text('关闭')
            .fontSize(LABEL_LARGE).fontColor('#CF3E40')
            .onClick((): void => this.onDismiss())
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })
        this.content()
      }
    }
  }
}

/** 封面比例的一个选项（上游 `OptionCard`）。 */
interface CoverRatioOption {
  value: CoverRatio;
  label: string;
  icon: ESObject;
}

function errorMessage(error: Object): string {
  return error instanceof Error ? error.message : String(error);
}
