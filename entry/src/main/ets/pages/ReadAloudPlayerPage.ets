// 听书界面（player）：对照上游 ReadAloudPlayerScreen.kt 的本地实现。
// 全屏浮层，三页 Swiper（目录/封面/正文）+ 顶栏 + 底栏；所有操作回调给 Index，
// 作用于已有的 SystemTtsPlayer 单例，不持有第二份播放状态。
// 视觉对齐上游：状态栏/底栏安全区让位（appTopInset/appBottomInset）、
// 默认模糊封面背景、三档背景模式（实色/封面模糊/浅色）、封面 52%×5:7、
// Transport 三档按钮样式（普通/tonal/主播放键）、细刻度进度条。
// 平台边界：系统 TTS 无调速 API，语速滑杆只对 HTTP 源生效（AVPlayer.setPlaybackRate 连续倍速）；音色只有系统 3 条。
// 语速档位 0..80 与显示标签、定时双模式与「到点读完本章」均对齐上游
// ReadAloudPlayerCoordinator.kt:551-566（档位与 (speed+5)/10 换算）与 ReadAloudTimerSheet.kt。

import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { CoverBlurBackdrop } from '../components/CoverBlurBackdrop';
import { ImageSeedColorExtractor } from '../data/model/ImageSeedColorExtractor';
import { resolveGlassBlurRadius } from '../data/model/GlassColor';
import { BODY_LARGE, BODY_MEDIUM, BODY_SMALL, HEADLINE_LARGE, LABEL_LARGE, LABEL_LARGE_LINE_HEIGHT, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_LARGE, TITLE_LARGE_EMPHASIZED, TITLE_LARGE_EMPHASIZED_LINE_HEIGHT, TITLE_LARGE_LINE_HEIGHT, TITLE_MEDIUM, TITLE_MEDIUM_EMPHASIZED, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { PlayerAdjustmentSlider } from '../components/PlayerAdjustmentSlider';
import { PlayerProgressSlider } from '../components/PlayerProgressSlider';
import { PlayerCardTabRow } from '../components/PlayerCardTabRow';
import { AloudSliderSetting } from '../components/ReadAloudGlassWidgets';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { PlaybackTimer, READ_ALOUD_SPEED_DEFAULT, READ_ALOUD_SPEED_MAX, READ_ALOUD_SPEED_MIN, formatReadAloudSpeedLabel } from '../readaloud/PlaybackTimer';
import { ReadAloudVoiceGroupUi, ReadAloudVoiceItemUi, readAloudGroupSelectedVoice } from '../readaloud/ReadAloudVoiceCatalog';
import { AppGlyph } from '../components/AppGlyph';
import { PlayerBackground } from '../components/PlayerBackground';
import { FlowingTextGlass, FlowTextureHolder, emptyFlowTexture } from '../components/FlowingTextGlass';
import { READ_ALOUD_FLOW_BACKDROP_ID } from '../components/ReadAloudMorphHost';
import { blendFlowingTextTexture, FlowBlendTexture, FLOW_BLUR_RADIUS_DP } from '../readaloud/FlowingTextBlend';
import { ReadAloudMorphStore } from '../readaloud/ReadAloudMorphState';
import curves from '@ohos.curves';
import { image } from '@kit.ImageKit';
import { effectKit } from '@kit.ArkGraphics2D';
import { componentSnapshot } from '@kit.ArkUI';
import { Strings } from '../lib/Strings';

/** 底栏滚动后恢复显示的延时，对齐上游 BOTTOM_BAR_RESTORE_DELAY_MILLIS = 650L。 */
const BOTTOM_BAR_RESTORE_DELAY_MILLIS: number = 650;
/** 顶栏固定留白，对齐上游 pageContentPadding 的 statusBars + 88dp。 */
const PLAYER_TOP_PADDING: number = 88;
/** 底栏固定留白，对齐上游 pageContentPadding 的 navigationBars + 216dp。 */
const PLAYER_BOTTOM_PADDING: number = 216;

/**
 * 播放页目录行，对齐上游 PlayerTocPage.kt 的 PlayerChapterUi(index, title, isVolume, tocLevel)。
 * 与 BookChapter 分开是因为播放页只需要这四项，且要允许分卷行混排。
 */
export interface PlayerChapterRow {
  index: number;
  title: string;
  isVolume: boolean;
  tocLevel: number;
}

@Extend(Text)
function playerText(size: number, color: string, weight: FontWeight): void {
  .fontSize(size)
  .fontColor(color)
  .fontWeight(weight)
}

@Component
export struct ReadAloudPlayerPage {
  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') textSecondary: string = '#494C59';
  @StorageProp('themeColorTextTertiary') textTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') accent: string = '#CF3E40';
  @StorageProp('themeColorSurfacePrimary') surfacePrimary: string = '#FFFFFF';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('appBottomInset') appBottomInset: number = 0;
  /**
   * 是否自己画背景层。形变宿主模式下由宿主的三层结构承载背景（视觉面要吃
   * 「胶囊的脸 → 播放页底色」的交接透明度），此时传 false，避免背景被画两遍。
   */
  @Prop showBackground: boolean = true;

  /**
   * 流光档的文字玻璃纹理（上游 `ReadAloudPlayerScreen.kt:133-147` 的 `textureBlur`）：
   * 整屏背景快照 → 高斯模糊 → 按 `flowingTextBlend()` 三条配方逐像素混合，
   * 再由 `FlowingTextGlass` 以 `BlendMode.DST_IN` 裁进文字笔画。
   * 只在流动光档且没有背景由宿主画时生成，其余档为 undefined（文字按普通方式渲染）。
   */
  /** 流光文字玻璃用的整屏纹理载体（像素图 + 渲染尺寸都在里面）。 */
  @Provide('flowTexture') private flowTexture: FlowTextureHolder = emptyFlowTexture();
  /** 纹理对应的整屏尺寸（px），纹理层据此定尺寸做反向平移。 */
  /** 纹理的显示尺寸（vp）：快照按 0.25 缩放生成，展示时要放大回整屏。 */
  /** 纹理源节点 id（背景层的 id）。 */
  private static readonly FLOW_BACKDROP_ID: string = READ_ALOUD_FLOW_BACKDROP_ID;
  /**
   * 快照缩放倍率。纹理只当遮罩用，1/4 边长已足够，且模糊与逐像素混合都在 CPU 侧，
   * 全分辨率会慢一个数量级（上游是在 GPU 上做的，不受此限）。
   * 渲染纹理时要按倍率还原尺寸，否则纹理只盖住屏幕一小块。
   */
  private static readonly FLOW_TEXTURE_SCALE: number = 0.25;
  /**
   * 抓背景快照前的等待上限（毫秒）。
   *
   * 宿主模式下背景由形变宿主的视觉面画，其透明度跟着展开进度从 0 涨到 1；
   * 进度还是 0 时 `componentSnapshot.get` 抓到的是全透明图（实测 maxA=0），
   * 纹理就成了空遮罩，玻璃字一个像素都不出。必须等展开结束再抓。
   */
  private static readonly FLOW_SNAPSHOT_WAIT_MS: number = 3000;
  /** 快照仍为空时的重试次数与间隔（覆盖「进度已到 1 但这一帧还没画上去」）。 */
  private static readonly FLOW_SNAPSHOT_RETRY: number = 5;
  private static readonly FLOW_SNAPSHOT_RETRY_MS: number = 100;
  /** 上一次生成纹理的主题档，避免同一档反复重算。 */
  private flowTextureDark: boolean = false;
  private flowTexturePending: boolean = false;

  @Prop bookName: string = '';
  @Prop author: string = '';
  @Prop chapterTitle: string = '';
  @Prop coverUri: string = '';
  @Prop isPlaying: boolean = false;
  @Prop @Watch('onUnitIndexChange') unitIndex: number = 0;
  @Prop unitTotal: number = 0;
  @Prop currentText: string = '';
  @Prop nextText: string = '';
  @Prop texts: string[] = [];
  @Prop chapters: string[] = [];
  @Prop currentChapterIndex: number = 0;
  /** 语速档位 0..80（上游 ttsSpeechRate），显示时经 formatReadAloudSpeedLabel 换算。 */
  @Prop speedValue: number = 5;
  /** 定时摘要文案（关闭 / N 分钟后停止 / N 章后停止）。 */
  @Prop timerLabel: string = '关闭';
  /** 定时模式（minute / chapter）。 */
  @Prop timerMode: string = 'minute';
  /** 定时分钟档（上游 ttsTimer）。 */
  @Prop timerMinutes: number = 0;
  /** 定时章节档（上游 timerChapters）。 */
  @Prop timerChapters: number = 0;
  /** 每句在整章正文中的起始字符位置，供底栏进度条按字符位置呈现。 */
  @Prop unitStarts: number[] = [];
  /** 本章正文总字符数（上游 state.chapterLength）。 */
  @Prop chapterLength: number = 0;
  /** 「定时到点后读完本章」（上游 finishCurrentChapterAfterTimer，只对分钟模式有意义）。 */
  @Prop finishChapterAfterTimer: boolean = false;
  /** 章节目录行（含分卷与层级），对齐上游 PlayerChapterUi。 */
  @Prop chapterRows: PlayerChapterRow[] = [];
  @Prop voiceName: string = '聆小珊';
  /**
   * 音色目录，按「引擎 → 音色」两级分好组。
   *
   * 上游 `ReadAloudVoiceSheet.kt:71-77` 在 sheet 里 groupBy，但 isSelected 与
   * engineName 是 `ReadAloudPlayerCoordinator.kt:442-476` 算好随 `ReadAloudVoiceItemUi`
   * 下发的。本地沿用同一分工：Index 取数并算好，本页只渲染。
   */
  @Prop voiceGroups: ReadAloudVoiceGroupUi[] = [];

  /**
   * 弹层开关变化上报（宿主据此决定返回键先关弹层还是收起播放页）。
   *
   * 上游 `ReadAloudPlayerMorphHost.kt:205-206` 的 `backEnabled` 依赖
   * `configVisible` 与 `playerState.activeSheet`，本页三个弹层对应同一语义。
   */
  onSheetOpenChange: (open: boolean) => void = (_open: boolean) => {};
  @State showVoiceSheet: boolean = false;
  /** 音色面板当前下钻到的引擎分组（`VoiceEngineKey.listKey`），空串表示停在引擎列表。 */
  @State selectedEngineKey: string = '';
  @State showSpeedSheet: boolean = false;
  @State showTimerSheet: boolean = false;
  // 对齐上游 ReadAloudBgMode（PreferKey.kt:509-514）：0=Solid 1=Blur 2=FlowingLight 3=Transparent。
  // 默认 Blur(1)。背景档由设置 readAloudPlayerBgMode 持久化，切换经 onBgModeChange 回写。
  // 档位可能在别处改变（朗读设置面板的「听书界面背景」），必须 @Watch 才追得上。
  @Prop @Watch('onBgIndexChange') bgIndex: number = 1;
  @State speedPreview: number = 5;
  /**
   * 封面取色得到的主色 `#RRGGBB`，供 `CoverBlurBackdrop` 的第 2 层插值用。
   *
   * 上游 `PlayerBackground.kt` 的 `CoverBlurBackdrop` 里 `LegadoTheme.seedColor` 是当前主题的
   * seed —— 播放器场景下它来自 `PlayerThemeOverride.kt:56 rememberImageSeedColor(...)`，
   * 也就是从封面图量化出来的主色。本地在 `aboutToAppear` 里用同一套量化器取一次。
   */
  @State coverSeedColor: string = '';
  @State timerModeSel: string = 'minute';
  @State timerMinutesSel: number = 10;
  @State timerChaptersSel: number = 1;
  /** 快捷预设下拉是否展开（上游 TinyDropdownSettingItem）。 */
  @State timerPresetVisible: boolean = false;
  /** 正文页用户滚动时隐藏底栏（上游 isTextPageUserScrolling）。 */
  @State textPageScrolling: boolean = false;
  private bottomBarRestoreTimer: number = -1;
  private textScroller: Scroller = new Scroller();
  private tocScroller: Scroller = new Scroller();

  onBack: () => void = () => {};
  onPrevious: () => void = () => {};
  onPreviousChapter: () => void = () => {};
  onTogglePause: () => void = () => {};
  onNextChapter: () => void = () => {};
  onNext: () => void = () => {};
  onSeek: (index: number) => void = (_index: number): void => {};
  onSelectChapter: (index: number) => void = (_index: number): void => {};
  onSwitchToClassic: () => void = () => {};
  /** 选中音色：person 是系统 TTS 的人声值（0 表示非系统音色），voiceId 是音色行主键。 */
  onSelectVoice: (person: number, voiceId: string) => void =
    (_person: number, _voiceId: string): void => {};
  onRateChange: (rate: number) => void = (_rate: number): void => {};
  onTimerChange: (mode: string, minutes: number, chapters: number, finishAfterChapter: boolean) => void =
    (_mode: string, _minutes: number, _chapters: number, _finishAfterChapter: boolean): void => {};
  /** 进度条按字符位置跳转（上游 SeekTo(chapterPosition)）。 */
  onSeekPosition: (position: number) => void = (_position: number): void => {};
  onOpenConfig: () => void = () => {};
  /** 背景档切换回写偏好（上游 readAloudPlayerBgMode）。 */
  onBgModeChange: (mode: number) => void = (_mode: number): void => {};

  // 上游字符串 read_aloud_bg_solid / blur / flowing_light / transparent。
  private readonly bgLabels: string[] = [Strings.get('read_aloud_bg_solid'), '封面模糊', '流动光', Strings.get('read_aloud_bg_transparent')];
  /** 当前下钻到的引擎分组；空表示停在引擎列表（上游 `selectedGroup`）。 */
  private selectedVoiceGroup(): ReadAloudVoiceGroupUi | undefined {
    if (this.selectedEngineKey.length === 0) {
      return undefined;
    }
    return this.voiceGroups.find((group: ReadAloudVoiceGroupUi): boolean =>
      group.key.listKey === this.selectedEngineKey);
  }

  /** 引擎行副标题：选中音色名；引擎级条目显示「使用该引擎的默认音色」。 */
  private voiceGroupSummary(group: ReadAloudVoiceGroupUi): string {
    const selected = readAloudGroupSelectedVoice(group);
    if (selected === undefined) {
      return '';
    }
    if (selected.isEngineDefault) {
      return Strings.get('cloud_tts_default_voice');
    }
    return selected.name;
  }

  aboutToAppear(): void {
    // 语速与定时预览值都取宿主状态，对齐上游 remember(state.speed) / ReadAloudTimerConfig。
    this.speedPreview = this.speedValue;
    this.timerModeSel = this.timerMode;
    this.timerMinutesSel = PlaybackTimer.normalize(this.timerMinutes);
    this.timerChaptersSel = PlaybackTimer.normalizeChapters(this.timerChapters);
    this.loadCoverSeedColor();
    // 流光档的文字玻璃要拿背景快照。宿主模式下背景画在 `ReadAloudMorphHost` 里，
    // 播放页的背景分支不渲染，`@Watch` 又不因初始赋值触发，所以这里在首帧之后
    // 主动取一次（快照 API 要求节点已完成布局与绘制）。
    setTimeout((): void => {
      this.refreshFlowTexture();
    }, 300);
  }

  /**
   * 取封面主色，喂给背景第 2 层。
   *
   * 上游 `PlayerThemeOverride.kt:56-64` 是 `rememberImageSeedColor(...)` 后 `rememberThemeOverride`，
   * 也就是播放器用自己的封面重算一套主题；本地播放器不换全局主题（换主题要走 Index 那套
   * 广播，且退出播放器还得还原），只把 seed 用在背景叠层上 —— 视觉结果与上游那层一致。
   */
  /**
   * 上报封面终点矩形（上游 `reportCoverEnd`）。
   *
   * 圆角取 8dp，与封面本体 `.borderRadius(8)` 同源（`PlayerMorphCover.kt:62`）。
   * 空矩形由状态类自己丢弃（Pager 会把不可见封面放到屏幕外）。
   */
  private reportCoverEndAnchor(area: Area): void {
    const ctx = this.getUIContext();
    const xPx = ctx.vp2px(Number(area.globalPosition.x));
    const yPx = ctx.vp2px(Number(area.globalPosition.y));
    const wPx = ctx.vp2px(Number(area.width));
    const hPx = ctx.vp2px(Number(area.height));
    if (wPx <= 0 || hPx <= 0) {
      return;
    }
    ReadAloudMorphStore.get().reportCoverEnd(
      { left: xPx, top: yPx, right: xPx + wPx, bottom: yPx + hPx }, ctx.vp2px(8));
  }

  /** 上报封面页是否可见（上游 `reportCoverPageVisible`，带进度守卫）。 */
  private reportCoverPageVisible(visible: boolean): void {
    const morph = ReadAloudMorphStore.get();
    morph.reportCoverPageVisible(morph.currentProgress, visible);
  }

  /** 统一的弹层开关入口：改状态的同时上报「是否有弹层开着」。 */
  private setSheetOpen(name: string, open: boolean): void {
    if (name === 'voice') {
      this.showVoiceSheet = open;
    } else if (name === 'speed') {
      this.showSpeedSheet = open;
    } else if (name === 'timer') {
      this.showTimerSheet = open;
    }
    this.onSheetOpenChange(this.showVoiceSheet || this.showSpeedSheet || this.showTimerSheet);
  }

  private loadCoverSeedColor(): void {
    if (this.coverUri.length === 0) {
      this.coverSeedColor = '';
      return;
    }
    ImageSeedColorExtractor.extract(this.coverUri).then((color: string) => {
      this.coverSeedColor = color;
    }).catch(() => {
      this.coverSeedColor = '';
    });
  }

  /** 当前朗读位置在整章正文里的字符下标（上游 state.chapterPosition）。 */
  private currentPosition(): number {
    if (this.unitIndex < 0 || this.unitIndex >= this.unitStarts.length) { return 0; }
    const start: number | undefined = this.unitStarts[this.unitIndex];
    return start === undefined ? 0 : start;
  }

  /** 上游 ReadAloudPlayerScreen.kt:743 formatPosition：<1000 报「N 字」，否则「N.N 千字」。 */
  private formatPosition(value: number): string {
    if (value < 1000) { return `${Math.round(value)} 字`; }
    return `${(value / 1000).toFixed(1)} 千字`;
  }

  /** 定时摘要：按上游 timerRemainingText 的两条分支生成。 */
  private timerSummary(): string {
    if (this.timerModeSel === 'chapter') {
      return this.timerChaptersSel > 0 ? `${this.timerChaptersSel} 章` : '关闭';
    }
    return this.timerMinutesSel > 0 ? `${this.timerMinutesSel} 分钟` : '关闭';
  }

  /** 当前模式下的快捷预设档（上游 chapterPresets / minutePresets）。 */
  private timerPresets(): number[] {
    return this.timerModeSel === 'chapter'
      ? [0, 1, 2, 3, 5, 8, 10, 15, 20]
      : [0, 10, 15, 20, 25, 30, 45, 60, 90, 120, 180];
  }

  private timerPresetItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const current: number = this.timerModeSel === 'chapter' ? this.timerChaptersSel : this.timerMinutesSel;
    const presets: number[] = this.timerPresets();
    for (let i = 0; i < presets.length; i++) {
      const preset: number = presets[i];
      items.push({
        key: `${preset}`,
        title: preset === 0 ? '关闭' : (this.timerModeSel === 'chapter' ? `${preset} 章` : `${preset} 分钟`),
        selected: preset === current
      });
    }
    return items;
  }

  private applyTimerPreset(key: string): void {
    this.timerPresetVisible = false;
    const preset: number = Number.parseInt(key, 10);
    if (!Number.isFinite(preset)) { return; }
    if (this.timerModeSel === 'chapter') {
      this.timerChaptersSel = PlaybackTimer.normalizeChapters(preset);
      this.onTimerChange('chapter', 0, this.timerChaptersSel, this.finishChapterAfterTimer);
      return;
    }
    this.timerMinutesSel = PlaybackTimer.normalize(preset);
    this.onTimerChange('minute', this.timerMinutesSel, 0, this.finishChapterAfterTimer);
  }

  /** 切模式时同步落库，对齐上游 onSetMode。 */
  private selectTimerMode(index: number): void {
    const mode: string = index === 1 ? 'chapter' : 'minute';
    if (mode === this.timerModeSel) { return; }
    this.timerModeSel = mode;
    if (mode === 'chapter') {
      this.onTimerChange('chapter', 0, this.timerChaptersSel, this.finishChapterAfterTimer);
    } else {
      this.onTimerChange('minute', this.timerMinutesSel, 0, this.finishChapterAfterTimer);
    }
  }

  /** 正文页滚动时隐藏底栏，静止 650ms 后恢复（上游 BOTTOM_BAR_RESTORE_DELAY_MILLIS）。 */
  private notifyTextPageScrolling(): void {
    this.textPageScrolling = true;
    if (this.bottomBarRestoreTimer >= 0) { clearTimeout(this.bottomBarRestoreTimer); }
    this.bottomBarRestoreTimer = setTimeout((): void => {
      this.textPageScrolling = false;
      this.bottomBarRestoreTimer = -1;
    }, BOTTOM_BAR_RESTORE_DELAY_MILLIS);
  }

  // 背景实际明暗（决定前景文字色），与主题 textPrimary 解耦：
  // 封面模糊(1) 恒暗（封面叠暗遮罩）；纯色(0)/流动光(2) 跟随主题 surfacePrimary 明暗；
  // 透明(3) 露出下层阅读页，同样跟随主题。前景色按实际背景给固定值，不取主题 textPrimary
  // （夜间主题下它是浅色，浅底档会白字白底看不清）。
  private isDarkBg(): boolean {
    if (this.bgIndex === 1) { return true; }
    return !this.isLightColor(this.surfacePrimary);
  }

  private isLightColor(hex: string): boolean {
    const h: string = hex.replace('#', '');
    if (h.length < 6) { return false; }
    const r: number = parseInt(h.substring(0, 2), 16);
    const g: number = parseInt(h.substring(2, 4), 16);
    const b: number = parseInt(h.substring(4, 6), 16);
    return (r * 299 + g * 587 + b * 114) / 1000 > 128;
  }

  // 前景文字色按实际背景明暗给固定值，不取主题色——三种背景模式由 player 自己控制，
  // 与全局主题深浅是两回事（夜间主题的浅色档必须配深色字）。
  private fg(): string {
    return this.isDarkBg() ? '#FFFFFF' : '#1B1C22';
  }

  private fgSub(): string {
    return this.isDarkBg() ? '#B3B3B8' : '#494C59';
  }

  /** 未选中行的前景色：上游 onSurfaceVariant.copy(alpha = 0.5f)，深色底用半透明白。 */
  private fgDim(): string {
    return this.isDarkBg() ? '#80FFFFFF' : '#801B1C22';
  }

  private fgTert(): string {
    return this.isDarkBg() ? '#8A8A90' : '#6A6D77';
  }

  // 底栏底色：上游 haze 半透明叠在背景上；鸿蒙 ArkUI 无 haze 跨组件采样，以半透明中性色呈现。
  private barBg(): string {
    return this.isDarkBg() ? '#99000000' : '#99F5F6F8';
  }

  private onUnitIndexChange(): void {
    if (this.unitIndex >= 0 && this.unitIndex < this.texts.length) {
      this.textScroller.scrollToIndex(this.unitIndex, true, ScrollAlign.CENTER);
    }
  }

  /** 背景档变化：流光档要重算纹理，离开流光档要释放。 */
  private onBgIndexChange(): void {
    this.refreshFlowTexture();
  }

  /**
   * 等背景真正可见再返回。
   *
   * 宿主模式下背景画在形变宿主的视觉面上，透明度 `panelAlpha(progress)` 从 0 涨到 1；
   * 进度为 0 时快照是全透明图（实测 maxA=0）。这里轮询形变进度直到接近 1，
   * 最多等 `FLOW_SNAPSHOT_WAIT_MS`，超时也返回（让后面的重试逻辑兜底）。
   */
  private async awaitFlowBackdropReady(): Promise<void> {
    const morph = ReadAloudMorphStore.get();
    const deadline: number = Date.now() + ReadAloudPlayerPage.FLOW_SNAPSHOT_WAIT_MS;
    while (morph.currentProgress < 0.99 && Date.now() < deadline) {
      await new Promise<void>((resolve: () => void) => {
        setTimeout(() => { resolve(); }, 50);
      });
    }
  }

  /** 像素图里是否存在不透明像素（阈值 8，避免把极淡的抗锯齿边缘算成有内容）。 */
  private static pixelMapHasPixels(pm: image.PixelMap): boolean {
    try {
      const buf: ArrayBuffer = new ArrayBuffer(pm.getPixelBytesNumber());
      pm.readPixelsToBufferSync(buf);
      const px: Uint8Array = new Uint8Array(buf);
      for (let i = 3; i < px.length; i += 4) {
        if (px[i] > 8) {
          return true;
        }
      }
      return false;
    } catch (err) {
      return false;
    }
  }

  /** 流光档生效：背景档是 2 且背景确实画了（宿主模式下背景在宿主的视觉面里）。 */
  private flowingLightActive(): boolean {
    return this.bgIndex === 2;
  }

  /**
   * 生成流水玻璃纹理。逐条对齐上游 `ReadAloudPlayerScreen.kt:133-147`：
   * ① `rememberBlurBackdrop()` 拿到已渲染的背景（本地用背景节点的组件快照）；
   * ② `textureBlur(blurRadius = 150f)`，miuix 内部按 `MaxBlurRadius = 100f` 钳制
   *    （`BlurDefaults.kt:193`），故实际半径取 `FLOW_BLUR_RADIUS_DP`；
   * ③ `colors = BlurDefaults.blurColors(blendColors = flowingTextBlend())` 三条配方
   *    在 `blendFlowingTextTexture` 里逐像素执行。
   */
  private async refreshFlowTexture(): Promise<void> {
    if (!this.flowingLightActive()) {
      if (this.flowTexture.pixelMap !== undefined) {
        this.flowTexture.pixelMap.release();
        this.flowTexture = emptyFlowTexture();
      }
      return;
    }
    if (this.flowTexturePending) {
      return;
    }
    const dark: boolean = this.isDarkBg();
    if (this.flowTexture.pixelMap !== undefined && this.flowTextureDark === dark) {
      return;
    }
    this.flowTexturePending = true;
    try {
      // 先等形变展开结束再抓快照。宿主模式下背景由形变宿主的视觉面画，它的透明度
      // 跟着展开进度从 0 涨到 1；进度还在 0 时 `componentSnapshot.get` 抓到的是全透明
      // 图（实测 maxA=0），纹理成了空遮罩，玻璃字一个像素都不出。
      await this.awaitFlowBackdropReady();
      // 缩小采样：纹理只当遮罩用，1/4 边长足够，且模糊与逐像素混合都在 CPU 侧，
      // 全分辨率会慢一个数量级。上游是在 GPU 上做的，不受此限。
      const options: componentSnapshot.SnapshotOptions = {
        scale: ReadAloudPlayerPage.FLOW_TEXTURE_SCALE,
        waitUntilRenderFinished: true
      };
      let shot: image.PixelMap | undefined = undefined;
      for (let attempt = 0; attempt <= ReadAloudPlayerPage.FLOW_SNAPSHOT_RETRY; attempt++) {
        if (attempt > 0) {
          await new Promise<void>((resolve: () => void) => {
            setTimeout(() => { resolve(); }, ReadAloudPlayerPage.FLOW_SNAPSHOT_RETRY_MS);
          });
        }
        const candidate: image.PixelMap = await componentSnapshot.get(
          ReadAloudPlayerPage.FLOW_BACKDROP_ID, options);
        // 进度到 1 之后仍可能抓到空图（这一帧还没画上去），逐次重试直到拿到像素。
        if (ReadAloudPlayerPage.pixelMapHasPixels(candidate)) {
          shot = candidate;
          break;
        }
        candidate.release();
      }
      if (shot === undefined) {
        // 拿不到可见背景：保持普通文字，不虚构纹理。
        console.warn('[FlowGlass] 背景快照始终为空，流光文字退化为普通文字');
        this.flowTexture = emptyFlowTexture();
        return;
      }
      const info: image.ImageInfo = shot.getImageInfoSync();
      const density: number = this.getUIContext().vp2px(1);
      // effectKit 的 radius 单位是 px（`@ohos.effectKit.d.ts:69`），上游 150f 是 dp，
      // 且被 miuix 钳到 100dp（`BlurDefaults.kt:193 MaxBlurRadius`）。快照已按 0.25 缩放，
      // 因此半径同比缩放，否则模糊强度会失真。
      const scaledRadius: number =
        FLOW_BLUR_RADIUS_DP * density * ReadAloudPlayerPage.FLOW_TEXTURE_SCALE;
      const filter: effectKit.Filter = effectKit.createEffect(shot);
      filter.blur(scaledRadius);
      const blurred: image.PixelMap = await filter.getEffectPixelMap();
      const blended: FlowBlendTexture = blendFlowingTextTexture(blurred, dark);
      if (this.flowTexture.pixelMap !== undefined) {
        this.flowTexture.pixelMap.release();
      }
      // Image 的 width/height 默认按 vp 解释，而快照是 px，必须换算，否则纹理会被放大 density 倍。
      // 另外快照是按 FLOW_TEXTURE_SCALE 缩小的，这里要还原回整屏尺寸，
      // 否则纹理只铺满屏幕的一小块（玻璃层是按屏幕坐标对齐纹理的）。
      const widthVp: number = this.getUIContext().px2vp(
        info.size.width / ReadAloudPlayerPage.FLOW_TEXTURE_SCALE);
      const heightVp: number = this.getUIContext().px2vp(
        info.size.height / ReadAloudPlayerPage.FLOW_TEXTURE_SCALE);
      this.flowTexture = new FlowTextureHolder(blended.pixelMap, widthVp, heightVp);
      this.flowTextureDark = dark;
      shot.release();
      blurred.release();
    } catch (err) {
      // 快照拿不到（节点还没布局完 / 宿主模式下背景不在本组件里）时保持普通文字，不报错。
      console.warn(`[FlowGlass] 纹理生成跳过：${err}`);
      this.flowTexture = emptyFlowTexture();
    } finally {
      this.flowTexturePending = false;
    }
  }

  private cycleBg(): void {
    this.bgIndex = (this.bgIndex + 1) % this.bgLabels.length;
    this.onBgModeChange(this.bgIndex);
    this.refreshFlowTexture();
  }

  @Builder
  TopBar() {
    // 上游 ReadAloudPlayerScreen.kt:183-217：左列「书名（titleMediumEmphasized）+ 章名（labelSmall,
    // onSurfaceVariant）」占满剩余宽度，右侧只有一枚 MediumTonalButton 设置；没有返回箭头
    // —— 收起播放页由 morph 宿主的下拉手势接管（ReadAloudPlayerMorphHost.kt:212 onBack = onCollapse）。
    Row() {
      Column() {
        Text(this.bookName).fontSize(TITLE_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
          .fontColor(this.fg())
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.chapterTitle).fontSize(LABEL_SMALL).fontColor(this.fgSub())
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Row() {
        Image($r('app.media.reader_settings')).width(20).height(20)
          .fillColor(this.fg())
      }
      .width(48).height(48).borderRadius(24).justifyContent(FlexAlign.Center)
      .backgroundColor(this.isDarkBg() ? '#33FFFFFF' : '#E8E9ED')
      .onClick(() => this.onOpenConfig())
      .accessibilityText(Strings.get('setting'))
    }
    .width('100%').padding({ left: 24, right: 24, top: 16, bottom: 16 })
  }

  @Builder
  TocPage() {
    // 上游 PlayerTocPage.kt：无标题行；LazyColumn（start/end 16dp、top/bottom 各 +12dp、行距 8dp）；
    // 空态居中「目录列表为空」；卷项 primary 色 titleSmallEmphasized、缩进 tocLevel*10；
    // 章项圆角 12 卡片，当前章底 surfaceVariant alpha 0.4 并前置 16dp 播放/暂停图标。
    Stack() {
      if (this.chapterRows.length === 0) {
        Text(Strings.get('chapter_list_empty')).fontSize(BODY_LARGE).fontColor(this.fgSub())
          .width('100%').textAlign(TextAlign.Center).padding({ top: 32, bottom: 32 })
      } else {
        List({ scroller: this.tocScroller }) {
          ForEach(this.chapterRows, (row: PlayerChapterRow) => {
            ListItem() {
              if (row.isVolume) {
                Text(row.title).fontSize(TITLE_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
                  .fontColor(this.accent)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                  .padding({ left: Math.min(6, Math.max(0, row.tocLevel)) * 10, top: 12, bottom: 4 })
              } else {
                Row() {
                  if (row.index === this.currentChapterIndex) {
                    Image($r(this.isPlaying ? 'app.media.reader_pause' : 'app.media.reader_play'))
                      .width(16).height(16).fillColor(this.fg()).margin({ right: 8 })
                  }
                  Text(row.title)
                    .fontSize(BODY_MEDIUM)
                    .fontWeight(row.index === this.currentChapterIndex ? FontWeight.Medium : FontWeight.Normal)
                    .fontColor(row.index === this.currentChapterIndex ? this.fg() : this.fgSub())
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                }
                .width('100%')
                .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                .borderRadius(12)
                .backgroundColor(row.index === this.currentChapterIndex
                  ? (this.isDarkBg() ? '#33FFFFFF' : '#1A000000') : Color.Transparent)
                .margin({ left: Math.min(6, Math.max(0, row.tocLevel)) * 10 })
                .onClick(() => this.onSelectChapter(row.index))
              }
            }
          }, (row: PlayerChapterRow) => `${row.index}_${row.title}`)
        }
        .width('100%').height('100%')
        .contentStartOffset(12 + PLAYER_TOP_PADDING).contentEndOffset(12 + PLAYER_BOTTOM_PADDING)
        .padding({ left: 16, right: 16 })
      }
    }.width('100%').height('100%')
  }

  @Builder
  CoverPage() {
    Column() {
      // 上游 PlayerMorphCover.kt:36-68：52% 屏宽、5:7 比例、圆角 8dp（:62 RoundedCornerShape(8.dp)）、无投影。
      if (this.coverUri.length > 0) {
        Image(this.coverUri)
          .width('52%').aspectRatio(5 / 7).objectFit(ImageFit.Cover)
          .borderRadius(8)
          .onAreaChange((_oldArea: Area, newArea: Area) => { this.reportCoverEndAnchor(newArea); })
      } else {
        Column() {
          Text(this.bookName.length > 0 ? this.bookName.charAt(0) : '书')
            .fontSize(HEADLINE_LARGE).fontColor('#FFFFFF')
        }
        .width('52%').aspectRatio(5 / 7).borderRadius(8)
        .backgroundColor(this.accent)
        .justifyContent(FlexAlign.Center)
        .onAreaChange((_oldArea: Area, newArea: Area) => { this.reportCoverEndAnchor(newArea); })
      }

      Column() {
        // 上游 `:518` 与 `:533` 给这两行都挂 flowingTextModifier。
        FlowingTextGlass({
          text: this.currentText.length > 0 ? this.currentText : '准备朗读内容…',
          active: this.flowingLightActive(),
          fontSize: TITLE_LARGE, lineHeight: TITLE_LARGE_LINE_HEIGHT,
          fontColor: this.fg(), fontWeight: FontWeight.Medium
        })
        if (this.nextText.length > 0) {
          FlowingTextGlass({
            text: this.nextText,
            active: this.flowingLightActive(),
            fontSize: LABEL_LARGE, lineHeight: LABEL_LARGE_LINE_HEIGHT,
            fontColor: this.fgSub()
          })
          .margin({ top: 10 })
        }
      }
      .width('86%').layoutWeight(1).justifyContent(FlexAlign.Center)

      // 三张信息卡（上游 ReadAloudPlayerScreen.kt:530-576 FlowRow，行距 8dp、居中）：
      // ① 「音色 · 引擎」恒显示；② 语速非默认档 5 时显示「N.Nx」；③ 定时开启时显示剩余档位。
      // 上游文案模板 read_aloud_speaker_engine = "%1$s · %2$s"（values-zh-rCN:3332）。
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
        TextCard({ label: `${this.voiceName} · 默认 TTS`, dark: this.isDarkBg() })
          .onClick(() => { this.selectedEngineKey = ''; this.setSheetOpen('voice', true); })
        if (this.speedValue !== READ_ALOUD_SPEED_DEFAULT) {
          TextCard({ label: `${formatReadAloudSpeedLabel(this.speedValue)}x`, dark: this.isDarkBg() })
            .onClick(() => { this.setSheetOpen('speed', true); })
        }
        if (this.timerLabel !== '关闭') {
          TextCard({ label: this.timerLabel, dark: this.isDarkBg() })
            .onClick(() => { this.setSheetOpen('timer', true); })
        }
      }.width('100%').padding({ top: 12, bottom: 8 })
    }
    // 上游 `:463-471` CoverPage 的根 Column 自己吃 contentPadding（横向另加 24dp），
    // 不是由 Pager 统一加内边距 —— Pager 只负责 fillMaxSize。
    .width('100%').height('100%')
    .padding({ left: 24, right: 24, top: PLAYER_TOP_PADDING, bottom: PLAYER_BOTTOM_PADDING })
  }

  @Builder
  TextPage() {
    // 上游 ReadAloudPlayerScreen.kt:614-700 ChapterTextPage：
    // 空态居中「正在准备朗读内容…」（bodyLarge + onSurfaceVariant）；
    // 每行 titleLargeEmphasized、圆角 16、padding 水平/垂直各 12dp、行距 8dp、点击按字符位置跳转；
    // 未选中行 onSurfaceVariant alpha 0.5f（不是整行换色）。
    Stack() {
      if (this.texts.length === 0) {
        Text(Strings.get('read_aloud_preparing_content')).fontSize(BODY_LARGE).fontColor(this.fgSub())
          .width('100%').textAlign(TextAlign.Center)
          // 上游 `:668` 空态文字同样吃 contentPadding。
          .padding({ top: PLAYER_TOP_PADDING, bottom: PLAYER_BOTTOM_PADDING })
      } else {
        List({ scroller: this.textScroller, space: 8 }) {
          ForEach(this.texts, (text: string, index: number) => {
            ListItem() {
              // 上游 `:699` 给正文每一行都挂 flowingTextModifier。
              FlowingTextGlass({
                text: text,
                active: this.flowingLightActive(),
                fontSize: TITLE_LARGE_EMPHASIZED,
                lineHeight: TITLE_LARGE_EMPHASIZED_LINE_HEIGHT,
                fontColor: index === this.unitIndex ? this.fg() : this.fgDim(),
                fontWeight: index === this.unitIndex ? FontWeight.Medium : FontWeight.Normal
              })
                .padding({ left: 12, right: 12, top: 12, bottom: 12 })
                .borderRadius(16)
            }
            .onClick(() => this.onSeek(index))
          }, (text: string, index: number) => `${index}`)
        }
        .width('100%').height('100%')
        // 上游 `:679-682` LazyColumn 的 contentPadding 上下取 contentPadding 的上下。
        .contentStartOffset(PLAYER_TOP_PADDING).contentEndOffset(PLAYER_BOTTOM_PADDING)
        .onScrollFrameBegin(() => {
          // 上游 NestedScrollConnection.onPreScroll：用户滚动即隐藏底栏。
          this.notifyTextPageScrolling();
          return undefined;
        })
      }
    }.width('100%').height('100%')
    .padding({ left: 16, right: 16 })
  }

  @Builder
  BottomBar() {
    Column() {
      // 进度条按「整章字符位置」呈现，对齐上游 ReadAloudPlayerScreen.kt:259-267：
      // 用 PlayerProgressSlider（自绘 2dp 轨道 + 每 4dp 刻度 + 拖动 1.35 倍高），
      // value = chapterPosition（0..chapterLength），松手才 SeekTo(position)。
      PlayerProgressSlider({
        value: this.currentPosition(),
        maxValue: Math.max(1, this.chapterLength),
        activeColor: this.fg(),
        inactiveColor: this.isDarkBg() ? '#61FFFFFF' : '#61000000',
        onValueChange: (position: number) => this.onSeekPosition(Math.round(position))
      })
        .width('92%')
      // 左「N 字 / N.N 千字」右「百分比」，两者都取同一 chapterPosition（上游 formatPosition）。
      Row() {
        Text(this.formatPosition(this.currentPosition())).fontSize(LABEL_SMALL).fontColor(this.fgSub())
        Text(`${Math.floor(this.currentPosition() * 100 / Math.max(1, this.chapterLength))}%`)
          .fontSize(LABEL_SMALL).fontColor(this.fgSub())
      }.width('92%').justifyContent(FlexAlign.SpaceBetween)

      // 五个 Transport：上一句(普通)/上一章(tonal)/播放暂停(主)/下一章(tonal)/下一句(普通)。
      Row() {
        PlayerIconBtn({ res: 'app.media.app_previous', desc: Strings.get('prev_sentence'), dark: this.isDarkBg(), style: 0, onAction: () => this.onPrevious() })
        PlayerIconBtn({ res: 'app.media.reader_reorder_up', desc: '上一章', dark: this.isDarkBg(), style: 1, onAction: () => this.onPreviousChapter() })
        PlayerIconBtn({ res: this.isPlaying ? 'app.media.reader_pause' : 'app.media.reader_play', desc: this.isPlaying ? '暂停' : '播放', dark: this.isDarkBg(), style: 2, isPlaying: this.isPlaying, onAction: () => this.onTogglePause() })
        PlayerIconBtn({ res: 'app.media.reader_reorder_down', desc: '下一章', dark: this.isDarkBg(), style: 1, onAction: () => this.onNextChapter() })
        PlayerIconBtn({ res: 'app.media.reader_next', desc: Strings.get('next_sentence'), dark: this.isDarkBg(), style: 0, onAction: () => this.onNext() })
      }.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: 6 })

      // 五个功能：切换经典 / 背景模式 / 音色 / 语速 / 定时（透明底）。
      Row() {
        PlayerTextBtn({ label: '切换经典', dark: this.isDarkBg(), onAction: () => this.onSwitchToClassic() })
        PlayerTextBtn({ label: this.bgLabels[this.bgIndex], dark: this.isDarkBg(), onAction: () => this.cycleBg() })
        PlayerTextBtn({ label: '音色', dark: this.isDarkBg(), onAction: () => { this.selectedEngineKey = ''; this.setSheetOpen('voice', true); } })
        PlayerTextBtn({ label: '语速', dark: this.isDarkBg(), onAction: () => { this.setSheetOpen('speed', true); } })
        PlayerTextBtn({ label: Strings.get('set_timer'), dark: this.isDarkBg(), onAction: () => { this.setSheetOpen('timer', true); } })
      }.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: 8, bottom: 6 })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 10, bottom: 10 + this.appBottomInset })
    .backgroundColor(this.barBg())
    .backdropBlur(resolveGlassBlurRadius(20))
    // 上游 AnimatedVisibility：进入 fadeIn 240ms + 上滑 320ms，退出 fadeOut 180ms + 下滑 240ms。
    .transition(TransitionEffect.asymmetric(
      TransitionEffect.OPACITY.animation({ duration: 240, curve: Curve.FastOutSlowIn })
        .combine(TransitionEffect.translate({ y: 40 }).animation({ duration: 320, curve: Curve.FastOutSlowIn })),
      TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.FastOutSlowIn })
        .combine(TransitionEffect.translate({ y: 40 }).animation({ duration: 240, curve: Curve.FastOutSlowIn }))
    ))
  }

  @Builder
  VoiceSheet() {
    // 上游 ReadAloudVoiceSheet.kt:59-146：先选引擎，再选该引擎下的音色。
    // 标题随层级切换，二级时左上角是返回按钮（MediumTonalButton(AppIcons.Back)）。
    PlayerSheet({
      show: this.showVoiceSheet,
      title: this.selectedVoiceGroup() === undefined ? '选择引擎' : '选择音色',
      dark: this.isDarkBg(),
      showBack: this.selectedVoiceGroup() !== undefined,
      onBack: () => { this.selectedEngineKey = ''; },
      onDismiss: () => { this.setSheetOpen('voice', false); }
    }) {
      Column() {
        // 空列表提示：对齐上游 ReadAloudVoiceSheet.kt:148-163 EmptyVoicesHint，
        // 文案取 strings.xml:3374 cloud_tts_no_saved_voices，上下各 32dp、居中、bodyMedium、onSurfaceVariant。
        if (this.voiceGroups.length === 0) {
          Row() {
            Text(Strings.get('cloud_tts_no_saved_voices'))
              .fontSize(BODY_MEDIUM).fontColor(this.fgSub()).textAlign(TextAlign.Center)
          }
          .width('100%').padding({ top: 32, bottom: 32 })
          .justifyContent(FlexAlign.Center)
        } else if (this.selectedVoiceGroup() === undefined) {
          // 一级：引擎列表。上游 EngineList（:180-213），行高上限 420dp、行间 8dp。
          List({ space: 8 }) {
            ForEach(this.voiceGroups, (group: ReadAloudVoiceGroupUi) => {
              ListItem() {
                this.VoiceSheetRow(
                  group.name,
                  this.voiceGroupSummary(group),
                  readAloudGroupSelectedVoice(group) !== undefined,
                  false,
                  () => { this.selectedEngineKey = group.key.listKey; })
              }
            }, (group: ReadAloudVoiceGroupUi) => group.key.listKey)
          }
          .width('100%').constraintSize({ maxHeight: 420 })
          .scrollBar(BarState.Off).padding({ left: 16, right: 16 })
        } else {
          // 二级：该引擎下的音色列表。上游 VoiceList（:215-238），尾勾 20dp 取主色。
          List({ space: 8 }) {
            ForEach(this.voiceGroupVoices(), (voice: ReadAloudVoiceItemUi) => {
              ListItem() {
                this.VoiceSheetRow(
                  voice.name,
                  voice.isEngineDefault ? '使用该引擎的默认音色' : '',
                  voice.isSelected,
                  voice.isSelected,
                  () => {
                    this.onSelectVoice(voice.systemPerson, voice.id);
                    this.setSheetOpen('voice', false);
                  })
              }
            }, (voice: ReadAloudVoiceItemUi) => voice.id)
          }
          .width('100%').constraintSize({ maxHeight: 420 })
          .scrollBar(BarState.Off).padding({ left: 16, right: 16 })
        }
        Blank().height(16)
      }
    }
  }

  /** 当前下钻分组的音色行；未下钻时为空数组。 */
  private voiceGroupVoices(): ReadAloudVoiceItemUi[] {
    const group = this.selectedVoiceGroup();
    return group === undefined ? [] : group.voices;
  }

  /**
   * 音色面板一行，对齐上游 `TinyClickableSettingItem`（`TinySettingItems.kt:100-200`）：
   * 圆角 12、最小高 56、行首 18dp 图标 tint onSurfaceVariant、标题 titleSmallEmphasized、
   * 副标题 labelSmall、尾部可选勾；选中时容器色 primaryContainer 40%。
   */
  @Builder
  VoiceSheetRow(title: string, description: string, highlighted: boolean, checked: boolean,
    onTap: () => void) {
    Row() {
      Image($r('app.media.reader_voice')).width(18).height(18)
        .fillColor(this.fgTert()).margin({ right: 8 })
      Column() {
        Text(title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.fg()).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (description.length > 0) {
          Text(description).fontSize(LABEL_SMALL).fontColor(this.fgTert()).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (checked) {
        Image($r('app.media.app_check')).width(20).height(20).fillColor(this.accent)
          .margin({ left: 8 })
      }
    }
    .width('100%').constraintSize({ minHeight: 56 })
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .borderRadius(12)
    .backgroundColor(highlighted ? this.voiceRowSelectedColor() : this.voiceRowColor())
    .onClick(onTap)
  }

  /** 选中行底色：上游 `primaryContainer.copy(alpha = 0.4f)`。 */
  private voiceRowSelectedColor(): string {
    return this.isDarkBg() ? '#4D3B4048' : '#66D6DEF8';
  }

  /** 未选中行底色：上游 `surfaceContainerLow`。 */
  private voiceRowColor(): string {
    return this.isDarkBg() ? '#1C1D22' : this.surfacePrimary;
  }

  @Builder
  SpeedSheet() {
    // 上游 ReadAloudPlayerScreen.kt:711-741 ReadAloudSpeedSheet：
    // PlayerAdjustmentSlider（标题 + 值 TextCard + 滑杆 + 减速/加速两端标签），
    // 值域 0..80、steps = 79、值标签经 formatReadAloudSpeedLabel 换成「N.Nx」，
    // 拖动只改本地预览、松手才 SetSpeed —— 没有「保存」按钮。
    PlayerSheet({ show: this.showSpeedSheet, title: Strings.get('read_aloud_adjust_speed'), dark: this.isDarkBg(), onDismiss: () => { this.setSheetOpen('speed', false); } }) {
      Column() {
        PlayerAdjustmentSlider({
          title: Strings.get('read_aloud_adjust_speed'),
          value: this.speedPreview,
          valueLabel: `${formatReadAloudSpeedLabel(Math.round(this.speedPreview))}x`,
          startLabel: Strings.get('fast_rewind'),
          endLabel: Strings.get('fast_forward'),
          min: READ_ALOUD_SPEED_MIN,
          max: READ_ALOUD_SPEED_MAX,
          step: 1,
          dark: this.isDarkBg(),
          onValueChange: (value: number): void => { this.speedPreview = value; },
          onValueChangeFinished: (): void => { this.onRateChange(Math.round(this.speedPreview)); }
        })
        Text('系统朗读不支持调速；此设置对 HTTP 朗读源即时生效。')
          .fontSize(LABEL_SMALL).fontColor(this.fgTert()).padding({ left: 16, right: 16, top: 8, bottom: 16 })
      }.width('100%')
    }
  }

  @Builder
  TimerSheet() {
    // 上游 ui/book/readaloud/ReadAloudTimerSheet.kt 全文：
    // ① CardTabRow 两页签「按时间 / 按章节」（选中项由 config.mode 决定，点击即 SetTimerMode）；
    // ② 顶部 12dp 间距；
    // ③ 快捷预设下拉（标题「快捷预设」，档位 minute=[0,10,15,20,25,30,45,60,90,120,180]、
    //    chapter=[0,1,2,3,5,8,10,15,20]，0 显示「关闭」），选中即落库；
    // ④ 滑杆（分钟 0..180 步进 1、章节 0..50 步进 1），拖动只改预览、松手才落库；
    // ⑤ 仅分钟模式显示「定时到点后读完本章」开关（章节模式本身就停在章末）。
    PlayerSheet({ show: this.showTimerSheet, title: '定时停止', dark: this.isDarkBg(), onDismiss: () => { this.setSheetOpen('timer', false); } }) {
      Column({ space: 12 }) {
        PlayerCardTabRow({
          titles: [Strings.get('read_aloud_timer_by_minute'), Strings.get('read_aloud_timer_by_chapter')],
          selectedIndex: this.timerModeSel === 'chapter' ? 1 : 0,
          dark: this.isDarkBg(),
          onSelect: (index: number): void => this.selectTimerMode(index)
        })
        .padding({ left: 16, right: 16 })

        // 快捷预设：一行「快捷预设」+ 当前值 + 展开箭头，点开弹 UiMenuPanel。
        Row() {
          Text(Strings.get('timer_preset_duration')).fontSize(TITLE_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
            .fontColor(this.fg()).layoutWeight(1)
          Text(this.timerSummary()).fontSize(LABEL_MEDIUM_EMPHASIZED)
            .fontColor(this.fgSub())
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(this.isDarkBg() ? '#33FFFFFF' : '#E8E9ED').borderRadius(8)
          AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.fgTert() })
            .rotate({ angle: this.timerPresetVisible ? 180 : 0 })
            .animation({ curve: curves.springMotion(0.35, 0.9) })
            .margin({ left: 4 })
        }
        .width('100%')
        .constraintSize({ minHeight: 56 })
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(this.isDarkBg() ? '#33FFFFFF' : '#E8E9ED').borderRadius(12)
        .margin({ left: 16, right: 16 })
        .onClick(() => { this.timerPresetVisible = !this.timerPresetVisible; })
        .accessibilityGroup(true)
        .bindPopup(this.timerPresetVisible, {
          builder: this.TimerPresetMenu,
          placement: Placement.Bottom,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: 260,
          onStateChange: (event: PopupStateChangeParam): void => { this.timerPresetVisible = event.isVisible; }
        })

        // 滑杆：分钟 0..180 / 章节 0..50，拖动只改预览、松手落库（上游 onValueChangeFinished）。
        if (this.timerModeSel === 'chapter') {
          AloudSliderSetting({
            label: Strings.get('read_aloud_timer_by_chapter'),
            description: Strings.get('read_aloud_timer_chapter_summary'),
            valueText: this.timerChaptersSel > 0 ? `${this.timerChaptersSel} 章` : '关闭',
            value: this.timerChaptersSel,
            min: 0,
            max: PlaybackTimer.MAX_CHAPTERS,
            step: 1,
            onChange: (value: number): void => { this.timerChaptersSel = Math.round(value); },
            onCommit: (): void => {
              this.onTimerChange('chapter', 0, this.timerChaptersSel, this.finishChapterAfterTimer);
            }
          })
        } else {
          AloudSliderSetting({
            label: Strings.get('set_timer'),
            description: `${PlaybackTimer.MAX_MINUTES} 分钟`,
            valueText: this.timerMinutesSel > 0 ? `${this.timerMinutesSel} 分钟` : '关闭',
            value: this.timerMinutesSel,
            min: PlaybackTimer.MIN_MINUTES,
            max: PlaybackTimer.MAX_MINUTES,
            step: 1,
            onChange: (value: number): void => { this.timerMinutesSel = Math.round(value); },
            onCommit: (): void => {
              this.onTimerChange('minute', this.timerMinutesSel, 0, this.finishChapterAfterTimer);
            }
          })
          // 上游只在分钟模式给这一项：章节模式本身就是停在章末。
          Row() {
            Column() {
              Text(Strings.get('finish_current_chapter_after_timer')).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium).fontColor(this.fg())
              Text(Strings.get('finish_current_chapter_after_timer_summary'))
                .fontSize(LABEL_SMALL).fontColor(this.fgSub()).margin({ top: 2 })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Toggle({ type: ToggleType.Switch, isOn: this.finishChapterAfterTimer })
              .selectedColor(this.accent)
              .onChange((isOn: boolean): void => {
                this.onTimerChange('minute', this.timerMinutesSel, 0, isOn);
              })
          }
          .width('100%')
          .constraintSize({ minHeight: 56 })
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(this.isDarkBg() ? '#33FFFFFF' : '#E8E9ED').borderRadius(12)
          .margin({ left: 16, right: 16, bottom: 16 })
          .onClick(() => {
            this.onTimerChange('minute', this.timerMinutesSel, 0, !this.finishChapterAfterTimer);
          })
        }
      }.width('100%').padding({ bottom: 8 })
    }
  }

  @Builder
  TimerPresetMenu() {
    UiMenuPanel({
      items: this.timerPresetItems(),
      panelWidth: 260,
      onSelect: (key: string): void => this.applyTimerPreset(key)
    })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // 背景层抽成独立组件：形变宿主的视觉面与内容层是两层，背景要单独吃「胶囊的脸 → 播放页底色」交接。
      // 宿主模式下背景由宿主的视觉面画，这里跳过，否则会被画两遍。
      if (this.showBackground) {
        Stack() {
          PlayerBackground({
            bgIndex: this.bgIndex,
            coverUri: this.coverUri,
            seedColor: this.coverSeedColor,
            dark: this.isDarkBg(),
            surfaceColor: this.surfacePrimary
          })
        }
        .width('100%').height('100%')
        // 快照源：流光档的纹理就是这张背景（上游 `rememberBlurBackdrop()`）。
        .id(ReadAloudPlayerPage.FLOW_BACKDROP_ID)
        .onAreaChange((_old: Area, cur: Area) => {
          if (this.flowingLightActive() && this.flowTexture === undefined) {
            this.refreshFlowTexture();
          }
        })
      }
      // 上游 AppScaffold(alwaysDrawBehindBars = true)：顶栏、底栏与内容层是**叠加**的三层，
      // 内容层拿整屏高度，三页各自用 pageContentPadding（状态栏+88dp / 导航栏+216dp）让位。
      // 本地早先用 Column 线性堆叠（顶栏 + Swiper + 底栏），高度被扣两遍：Column 先扣掉
      // 顶栏底栏的实际高度，页面内再吃一遍 contentPadding —— 封面卡（52% 宽 × 5:7）就把
      // 剩余高度吃满，句子区的 layoutWeight(1) 只能分到 0（实测 Stack y=1534..1828 与
      // 卡片 Flex y=1534..1729 起点相同，即高度为 0）。
      Stack() {
        // 三页：目录 / 封面 / 正文。Pager 本身 fillMaxSize 不加 padding。
        Swiper() {
          this.TocPage()
          this.CoverPage()
          this.TextPage()
        }
        .index(1)
        .loop(false)
        .width('100%').height('100%')
        // 上游 Pager 的 currentPage 变化会同步封面页可见性：只有停在封面页时，
        // 封面的终点矩形才是「用户看到的那张封面」。
        .onChange((index: number) => { this.reportCoverPageVisible(index === 1); })

        // 顶栏与底栏叠在内容之上：用一层占满高度、两端对齐的透明 Column 承载，
        // 中间留空所以不遮挡内容层，只有顶栏/底栏自身区域接收触摸。
        Column() {
          Row() {
            this.TopBar()
          }
          .width('100%').padding({ top: this.appTopInset })
          .backgroundColor(this.isDarkBg() ? '#33000000' : '#33FFFFFF')

          Blank()

          // 上游 AnimatedVisibility(visible = !isTextPageUserScrolling)：正文页滚动时底栏淡出上滑，
          // 停止 650ms 后淡入回落。
          if (!this.textPageScrolling) {
            this.BottomBar()
          }
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%').height('100%')

      this.VoiceSheet()
      this.SpeedSheet()
      this.TimerSheet()
    }
    .width('100%').height('100%')
  }
}

@Component
struct TextCard {
  @Prop label: string = '';
  @Prop dark: boolean = false;
  build() {
    Text(this.label).fontSize(BODY_SMALL).fontColor(this.dark ? '#E8E8EA' : '#494C59')
      .padding({ left: 12, right: 12, top: 7, bottom: 7 })
      .backgroundColor(this.dark ? '#33FFFFFF' : '#E8E9ED').borderRadius(16)
      .margin({ left: 5, right: 5, bottom: 8 })
  }
}

/**
 * 播放/暂停键的容器与图标形变，对齐上游
 * `ui/widget/components/player/AnimatedPlayPauseButton.kt:96-166`：
 * 容器是「圆 ↔ 八瓣软爆裂」（128 点，`baseRadius = r*(1-0.055p)`、
 * `lobeAmplitude = r*0.055p`、转 30°），图标是 play 三角 ↔ pause 双横条的
 * 逐顶点插值（两段子路径各 5 点），容器色 `primaryContainer` ↔ `secondaryContainer`。
 *
 * ArkUI 这边用 `@AnimatableExtend` + `AnimatableArithmetic<PointVector>` 让引擎在
 * 两个端点形状之间逐帧插值（探针实测 118–240 次/秒，见 docs/KNOWN-ISSUES.md
 * 「组件级形变」一节），所以这里只给端点形状，不自己算 progress。
 */
class MorphPoint extends Array<number> {
  constructor(x: number, y: number) {
    super();
    this.push(x);
    this.push(y);
  }
}

class PointVector extends Array<MorphPoint> implements AnimatableArithmetic<PointVector> {
  constructor(points: MorphPoint[]) {
    super();
    for (let i = 0; i < points.length; i++) {
      this.push(points[i]);
    }
  }

  plus(rhs: PointVector): PointVector {
    const n: number = Math.min(this.length, rhs.length);
    const out: MorphPoint[] = [];
    for (let i = 0; i < n; i++) {
      out.push(new MorphPoint(this[i][0] + rhs[i][0], this[i][1] + rhs[i][1]));
    }
    return new PointVector(out);
  }

  subtract(rhs: PointVector): PointVector {
    const n: number = Math.min(this.length, rhs.length);
    const out: MorphPoint[] = [];
    for (let i = 0; i < n; i++) {
      out.push(new MorphPoint(this[i][0] - rhs[i][0], this[i][1] - rhs[i][1]));
    }
    return new PointVector(out);
  }

  multiply(scale: number): PointVector {
    const out: MorphPoint[] = [];
    for (let i = 0; i < this.length; i++) {
      out.push(new MorphPoint(this[i][0] * scale, this[i][1] * scale));
    }
    return new PointVector(out);
  }

  equals(rhs: PointVector): boolean {
    if (this.length !== rhs.length) {
      return false;
    }
    for (let i = 0; i < this.length; i++) {
      if (this[i][0] !== rhs[i][0] || this[i][1] !== rhs[i][1]) {
        return false;
      }
    }
    return true;
  }
}

/** 容器顶点数，对齐上游 `BUTTON_PATH_SAMPLES = 128`。 */
const PLAY_BUTTON_PATH_SAMPLES: number = 128;
/** 主播放键直径（vp）：沿用本地 Transport 行原有 54vp，上游是 72dp。 */
const PLAY_BUTTON_SIZE: number = 54;
/** 图标尺寸（vp）：沿用本地原有 26vp。 */
const PLAY_ICON_VP: number = 26;
/** 图标坐标系边长，对齐上游 `size.minDimension / 24f`。 */
const PLAY_ICON_UNIT: number = 24;

/** 圆：`progress = 0` 的端点。 */
function playButtonCirclePoints(): PointVector {
  const center: number = PLAY_BUTTON_SIZE / 2;
  const radius: number = center;
  const pts: MorphPoint[] = [];
  for (let i = 0; i < PLAY_BUTTON_PATH_SAMPLES; i++) {
    const angle: number = Math.PI * 2 * i / PLAY_BUTTON_PATH_SAMPLES - Math.PI / 2;
    pts.push(new MorphPoint(center + radius * Math.cos(angle), center + radius * Math.sin(angle)));
  }
  return new PointVector(pts);
}

/** 八瓣软爆裂：`progress = 1` 的端点，公式照上游 `playerButtonContainerPath`。 */
function playButtonBurstPoints(): PointVector {
  const center: number = PLAY_BUTTON_SIZE / 2;
  const radius: number = center;
  const progress: number = 1;
  const baseRadius: number = radius * (1 - 0.055 * progress);
  const lobeAmplitude: number = radius * 0.055 * progress;
  const rotation: number = 30 * progress / 180 * Math.PI;
  const pts: MorphPoint[] = [];
  for (let i = 0; i < PLAY_BUTTON_PATH_SAMPLES; i++) {
    const sourceAngle: number = Math.PI * 2 * i / PLAY_BUTTON_PATH_SAMPLES - Math.PI / 2;
    const angle: number = sourceAngle + rotation;
    const animatedRadius: number = baseRadius + lobeAmplitude * Math.cos(8 * sourceAngle);
    pts.push(new MorphPoint(center + animatedRadius * Math.cos(angle),
      center + animatedRadius * Math.sin(angle)));
  }
  return new PointVector(pts);
}

/** 24 单位坐标 → vp 绝对坐标（`Polygon.points` 不吃相对坐标）。 */
function playIconPoints(points: number[][]): PointVector {
  const k: number = PLAY_ICON_VP / PLAY_ICON_UNIT;
  const pts: MorphPoint[] = [];
  for (let i = 0; i < points.length; i++) {
    pts.push(new MorphPoint(points[i][0] * k, points[i][1] * k));
  }
  return new PointVector(pts);
}

/** play 三角上半段，对齐上游 `PLAY_ICON_POINTS[0]`。 */
const PLAY_ICON_UPPER: number[][] = [[8, 5], [8, 12], [19, 12], [19, 12], [8, 5]];
/** play 三角下半段，对齐上游 `PLAY_ICON_POINTS[1]`。 */
const PLAY_ICON_LOWER: number[][] = [[8, 12], [8, 19], [19, 12], [19, 12], [8, 12]];
/** pause 双横条上半段，对齐上游 `PAUSE_ICON_POINTS[0]`。 */
const PAUSE_ICON_UPPER: number[][] = [[5, 6], [5, 10], [19, 10], [19, 6], [5, 6]];
/** pause 双横条下半段，对齐上游 `PAUSE_ICON_POINTS[1]`。 */
const PAUSE_ICON_LOWER: number[][] = [[5, 14], [5, 18], [19, 18], [19, 14], [5, 14]];

// `@AnimatableExtend` 的函数表是文件级的（ets-loader 按当前文件重建 Map），
// 所以这三个函数必须与使用它们的 `build()` 在同一个 .ets 文件里，不能抽到 components/。
@AnimatableExtend(Polygon)
function playButtonShape(points: PointVector) {
  .points(points);
}

@AnimatableExtend(Polygon)
function playIconUpperShape(points: PointVector) {
  .points(points);
}

@AnimatableExtend(Polygon)
function playIconLowerShape(points: PointVector) {
  .points(points);
}

@Component
struct PlayerIconBtn {
  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorPrimaryContainer') primaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorOnPrimaryContainer') onPrimaryContainer: string = '#00174B';
  @StorageProp('themeColorSecondaryContainer') secondaryContainer: string = '#DCE7C8';
  @StorageProp('themeColorOnSecondaryContainer') onSecondaryContainer: string = '#2A3311';
  @Prop res: string = 'app.media.reader_play';
  @Prop desc: string = '';
  @Prop dark: boolean = false;
  // 0=普通(透明) 1=tonal(半透明底) 2=主播放键(形变按钮)。
  @Prop style: number = 0;
  @Prop @Watch('onPlayingChanged') isPlaying: boolean = false;
  onAction: () => void = () => {};

  // 端点形状与颜色：`isPlaying` 一变就换成另一端，引擎在两端之间逐帧插值。
  @State containerVec: PointVector = playButtonCirclePoints();
  @State iconUpperVec: PointVector = playIconPoints(PLAY_ICON_UPPER);
  @State iconLowerVec: PointVector = playIconPoints(PLAY_ICON_LOWER);
  @State containerFill: string = '#DCE1FF';
  @State iconFill: string = '#00174B';

  aboutToAppear(): void {
    this.applyPlaying(this.isPlaying);
  }

  onPlayingChanged(): void {
    this.applyPlaying(this.isPlaying);
  }

  /**
   * 切换端点。上游 `AnimatedPlayPauseButton.kt:44-68` 的过渡是
   * `tween(300, FastOutSlowIn)`，容器色 `secondaryContainer → primaryContainer`、
   * 图标色 `onSecondaryContainer → onPrimaryContainer`。
   */
  private applyPlaying(playing: boolean): void {
    this.containerVec = playing ? playButtonBurstPoints() : playButtonCirclePoints();
    this.iconUpperVec = playIconPoints(playing ? PAUSE_ICON_UPPER : PLAY_ICON_UPPER);
    this.iconLowerVec = playIconPoints(playing ? PAUSE_ICON_LOWER : PLAY_ICON_LOWER);
    this.containerFill = playing ? this.primaryContainer : this.secondaryContainer;
    this.iconFill = playing ? this.onPrimaryContainer : this.onSecondaryContainer;
  }

  build() {
    if (this.style === 2) {
      Stack({ alignContent: Alignment.Center }) {
        Polygon()
          .width(PLAY_BUTTON_SIZE).height(PLAY_BUTTON_SIZE)
          .playButtonShape(this.containerVec)
          .fill(this.containerFill)
          .animation({ duration: 300, curve: Curve.FastOutSlowIn })
        Stack({ alignContent: Alignment.Center }) {
          Polygon()
            .width(PLAY_ICON_VP).height(PLAY_ICON_VP)
            .playIconUpperShape(this.iconUpperVec)
            .fill(this.iconFill)
            .animation({ duration: 300, curve: Curve.FastOutSlowIn })
          Polygon()
            .width(PLAY_ICON_VP).height(PLAY_ICON_VP)
            .playIconLowerShape(this.iconLowerVec)
            .fill(this.iconFill)
            .animation({ duration: 300, curve: Curve.FastOutSlowIn })
        }
        .width(PLAY_ICON_VP).height(PLAY_ICON_VP)
        // 上游 `Canvas { rotate(degrees = 90f * morphProgress) }`：图标随形变同步转 90°。
        .rotate({ angle: this.isPlaying ? 90 : 0 })
        .animation({ duration: 300, curve: Curve.FastOutSlowIn })
      }
      .width(PLAY_BUTTON_SIZE).height(PLAY_BUTTON_SIZE)
      .onClick(() => this.onAction())
      .accessibilityText(this.desc)
    } else {
      Stack({ alignContent: Alignment.Center }) {
        Image($r(this.res)).width(20).height(20)
          .fillColor(this.dark ? '#F0F0F2' : this.textPrimary)
      }
      .width(44).height(44)
      .borderRadius(22)
      .backgroundColor(this.style === 1 ? (this.dark ? '#33FFFFFF' : '#E8E9ED') : Color.Transparent)
      .onClick(() => this.onAction())
      .accessibilityText(this.desc)
    }
  }
}

@Component
struct PlayerTextBtn {
  @StorageProp('themeColorTextSecondary') textSecondary: string = '#494C59';
  @Prop label: string = '';
  @Prop dark: boolean = false;
  onAction: () => void = () => {};
  build() {
    Column() {
      Text(this.label).fontSize(LABEL_SMALL).fontColor(this.dark ? '#D0D0D4' : this.textSecondary)
    }
    .width(60).height(48).justifyContent(FlexAlign.Center)
    .borderRadius(12).onClick(() => this.onAction())
  }
}

@Component
struct PlayerSheet {
  @StorageProp('themeColorSurfacePrimary') surface: string = '#FFFFFF';
  @Prop show: boolean = false;
  @Prop title: string = '';
  @Prop dark: boolean = false;
  /** 标题左侧是否画返回按钮（上游 startAction = MediumTonalButton(AppIcons.Back)）。 */
  @Prop showBack: boolean = false;
  onBack: () => void = () => {};
  onDismiss: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;
  @Builder emptyContent() {}
  build() {
    if (this.show) {
      // 上游 AppModalBottomSheet：外壳圆角 28、scrim 平台默认、抓手恒画；底色按深/浅差异传入。
      // 本面板原本内容驱动（不固定高度），panelHeight 传 auto。
      ReaderSheetShell({
        scrimColor: '#52000000',
        panelColor: this.dark ? '#1C1D22' : this.surface,
        panelHeight: 'auto',
        onDismiss: () => this.onDismiss()
      }) {
        Row() {
          // 上游 startAction：40x40 tonal 图标按钮（SeriesIconButton.kt:53 MediumSeriesIconButtonSize）。
          if (this.showBack) {
            Row() {
              Image($r('app.media.reader_back')).width(20).height(20)
                .fillColor(this.dark ? '#FFFFFF' : this.textPrimaryDark())
            }
            .width(40).height(40).borderRadius(20)
            .backgroundColor(this.dark ? '#2A2B33' : '#E7E8EC')
            .justifyContent(FlexAlign.Center)
            .margin({ right: 12 })
            .onClick(() => this.onBack())
            .accessibilityText(Strings.get('back'))
          }
          Text(this.title).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.dark ? '#FFFFFF' : this.textPrimaryDark()).layoutWeight(1)
          Text('关闭').fontSize(LABEL_LARGE).fontColor(this.accentColor()).onClick(() => this.onDismiss())
        }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 12 })
        this.content()
      }
    }
  }

  private textPrimaryDark(): string {
    return '#1B1C22';
  }

  private accentColor(): string {
    return '#CF3E40';
  }
}
