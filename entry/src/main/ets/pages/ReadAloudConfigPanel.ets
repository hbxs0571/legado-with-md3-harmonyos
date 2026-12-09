
import {
  ReadAloudSettingsRepository, ReadAloudSettingsSnapshot,
  DEFAULT_READ_ALOUD_SETTINGS, copyReadAloudSettings
} from '../data/repository/ReadAloudSettingsRepository';
import { HttpTtsPlayer } from '../readaloud/HttpTtsPlayer';
import { glassColor, AloudSliderSetting } from '../components/ReadAloudGlassWidgets';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppGlyph } from '../components/AppGlyph';
import curves from '@ohos.curves';
import { ConfigGlassRow, ConfigGlassSwitch } from '../components/ReadAloudGlassRows';
import { resolveGlassBlurRadius } from '../data/model/GlassColor';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, LABEL_SMALL_LINE_HEIGHT, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 下拉面板宽度，与 ReaderSettingsPage 的 DROPDOWN_MENU_WIDTH 同口径。 */
const DROPDOWN_MENU_WIDTH: number = 260;

/**
 * 朗读设置浮层。视觉对齐上游 ReadAloudConfigContent.kt：
 *   - 半透明磨砂玻璃面板 + 玻璃设置行（GlassCard 的 containerOpacity + 容器背景）；
 *   - 三页 CardTabRow（常规 / 引擎与音色 / 角色与配乐）；
 *   - 滑杆行是 ValueStepper（− 值 +），点标题展开滑杆（TinySliderSettingItem）。
 * 配色全取主题色槽位，跟随日夜主题。
 */
@Component
export struct ReadAloudConfigPanel {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';

  @Prop settings: ReadAloudSettingsSnapshot = DEFAULT_READ_ALOUD_SETTINGS;
  @State selectedTab: number = 0;
  @State capsuleVisible: boolean = true;
  @State autoCollapse: boolean = true;
  @State multiRoleCast: boolean = false;
  /** 上游 use_multi_speaker（ReadAloudConfigContent.kt:447-455）。 */
  @State useMultiSpeaker: boolean = true;
  @State bgmAssign: boolean = false;
  @State paragraphInterval: number = 0;
  @State defaultInterfaceIndex: number = 0;
  @State bgModeIndex: number = 1;
  @State preSynthesisConcurrency: number = 3;
  @State cacheCleanTime: number = 10;
  @State cacheSizeText: string = '0 KB';
  @State preDownloadNum: number = 10;
  @State speechAnalysisMode: string = 'rule';
  /** 章节分析推理级别，对应上游 `ReadConfig.speechAnalysisReasoningLevel`（七档）。 */
  @State speechAnalysisReasoningLevel: string = 'off';
  /** 内容划分方式，对应上游 `ReadConfig.readAloudContentSplitMode`（default/paragraph/page/symbols）。 */
  @State contentSplitMode: string = 'default';
  /** 章节分片方式下拉的展开状态（上游 TinyDropdownSettingItem）。 */
  @State analysisMenuVisible: boolean = false;
  /** 分析推理级别下拉的展开状态。 */
  @State reasoningMenuVisible: boolean = false;
  /** 内容划分方式下拉的展开状态。 */
  @State splitModeMenuVisible: boolean = false;
  // 上游 ReadAloudConfigContent.kt:176-241 的八个开关，顺序与文案逐字对齐。
  @State ignoreAudioFocus: boolean = false;
  @State pauseOnPhoneCall: boolean = false;
  @State readAloudWakeLock: boolean = false;
  @State keepOnExit: boolean = false;
  @State mediaButtonPerNext: boolean = false;
  @State androidMediaControl: boolean = false;
  @State systemMediaCompat: boolean = true;
  @State streamAudio: boolean = false;

  onBack: () => void = () => {};
  onSettingsChange: (settings: ReadAloudSettingsSnapshot) => void = (_settings: ReadAloudSettingsSnapshot) => {};
  /** 复位胶囊位置（上游 reset_read_aloud_capsule_position）。 */
  onResetCapsulePosition: () => void = () => {};
  /** 打开朗读引擎与音色页（上游 read_aloud_engines_and_voices）。 */
  onOpenEngine: () => void = () => {};
  /** 打开朗读缓存管理页（上游 ReadBookEffect.OpenTtsCache -> MainRouteTtsCache）。 */
  onOpenTtsCache: () => void = () => {};
  /** 打开人物配音页（上游 read_aloud_character_casting -> OpenBookVoiceCasting）。 */
  onOpenVoiceCasting: () => void = () => {};
  /** 打开角色声音池页（上游 cast_voice_pool -> OpenReadAloudSubPage(VoicePool)）。 */
  onOpenVoicePool: () => void = () => {};
  /** 打开背景音乐池页（上游 cast_bgm_pool -> OpenReadAloudSubPage(BgmPool)）。 */
  onOpenBgmPool: () => void = () => {};

  private readonly interfaceLabels: string[] = ['经典面板', Strings.get('switch_to_read_aloud_player')];
  private readonly interfaceValues: string[] = ['classic', 'player'];
  private readonly bgLabels: string[] = [Strings.get('read_aloud_bg_solid'), '封面模糊', '流动光', Strings.get('read_aloud_bg_transparent')];
  /** 章节分片方式取值，对齐上游 SpeechAnalysisMode（ReadAloudSpeechModels.kt:178）。 */
  private readonly analysisValues: string[] = ['rule', 'rule_with_ai', 'ai_understanding'];
  /** 分片方式显示名，对齐 values-zh-rCN/strings.xml:3059-3061。 */
  private readonly analysisLabels: string[] = [Strings.get('speech_analysis_rule'), Strings.get('speech_analysis_rule_ai'), Strings.get('speech_analysis_ai')];
  /** 当前分片方式的说明行，对齐上游 :350-354 的 description 三分支。 */
  private analysisSummary(): string {
    if (this.speechAnalysisMode === 'rule_with_ai') {
      return Strings.get('speech_analysis_rule_ai_summary');
    }
    if (this.speechAnalysisMode === 'ai_understanding') {
      return '完全交由 AI 理解全文后分片，人物与情感判定最准，耗时最长';
    }
    return '按标点与段落规则分片，不调用 AI';
  }

  /**
   * 分析推理级别七档，取值对齐上游 `AiReasoningLevel`（`model/AiGeneration.ets` 的
   * `AI_REASONING_LEVELS`），显示名对齐 values-zh-rCN/strings.xml 的
   * `ai_thinking_off` / `ai_thinking_auto` / `ai_reasoning_level_*`。
   */
  private readonly reasoningValues: string[] = ['off', 'auto', 'low', 'medium', 'high', 'xhigh', 'max'];
  private readonly reasoningLabels: string[] = ['关闭', '自动', Strings.get('ai_reasoning_level_low'), '中', Strings.get('ai_reasoning_level_high'), Strings.get('ai_reasoning_level_xhigh'), Strings.get('ai_reasoning_level_max')];

  /** 内容划分方式四档，对齐上游 `ReadAloudContentSplitMode` 与 values-zh-rCN/strings.xml:read_aloud_content_split_*。 */
  private readonly splitModeValues: string[] = ['default', 'paragraph', 'page', 'symbols'];
  private readonly splitModeLabels: string[] = ['默认', Strings.get('read_aloud_content_split_paragraph'), Strings.get('read_aloud_content_split_page'), Strings.get('read_aloud_content_split_symbols')];

  /** 分析推理级别说明行，对齐上游 `speech_analysis_reasoning_level_summary` 原文。 */
  private readonly reasoningSummary: string =
    Strings.get('speech_analysis_reasoning_level_summary');

  /** 当前内容划分方式的说明行，对齐上游四个 *_summary 资源。 */
  private splitModeSummary(): string {
    if (this.contentSplitMode === 'paragraph') {
      return Strings.get('read_aloud_content_split_paragraph_summary');
    }
    if (this.contentSplitMode === 'page') {
      return Strings.get('read_aloud_content_split_page_summary');
    }
    if (this.contentSplitMode === 'symbols') {
      return Strings.get('read_aloud_content_split_symbols_summary');
    }
    return Strings.get('read_aloud_content_split_default_summary');
  }

  /** 分析推理级别下拉项。 */
  private reasoningMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < this.reasoningValues.length; index++) {
      items.push({
        key: this.reasoningValues[index] ?? 'off',
        title: this.reasoningLabels[index] ?? '',
        selected: this.reasoningValues[index] === this.speechAnalysisReasoningLevel
      });
    }
    return items;
  }

  @Builder
  reasoningMenu() {
    UiMenuPanel({
      items: this.reasoningMenuItems(),
      panelWidth: DROPDOWN_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.reasoningMenuVisible = false;
        this.speechAnalysisReasoningLevel = key;
        this.commit();
      }
    })
  }

  /** 内容划分方式下拉项。 */
  private splitModeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < this.splitModeValues.length; index++) {
      items.push({
        key: this.splitModeValues[index] ?? 'default',
        title: this.splitModeLabels[index] ?? '',
        selected: this.splitModeValues[index] === this.contentSplitMode
      });
    }
    return items;
  }

  @Builder
  splitModeMenu() {
    UiMenuPanel({
      items: this.splitModeMenuItems(),
      panelWidth: DROPDOWN_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.splitModeMenuVisible = false;
        this.contentSplitMode = key;
        this.commit();
      }
    })
  }

  /** 分片方式下拉项。 */
  private analysisMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < this.analysisValues.length; index++) {
      items.push({
        key: this.analysisValues[index] ?? 'rule',
        title: this.analysisLabels[index] ?? '',
        selected: this.analysisValues[index] === this.speechAnalysisMode
      });
    }
    return items;
  }

  @Builder
  analysisMenu() {
    UiMenuPanel({
      items: this.analysisMenuItems(),
      panelWidth: DROPDOWN_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.analysisMenuVisible = false;
        this.speechAnalysisMode = key;
        this.commit();
      }
    })
  }

  aboutToAppear(): void {
    this.capsuleVisible = this.settings.showReadAloudCapsule;
    this.autoCollapse = this.settings.capsuleAutoCollapse;
    this.multiRoleCast = this.settings.multiRoleCast;
    this.useMultiSpeaker = this.settings.useMultiSpeaker;
    this.bgmAssign = this.settings.bgmAssign;
    this.preDownloadNum = this.settings.preDownloadNum;
    this.speechAnalysisMode = this.settings.speechAnalysisMode;
    this.speechAnalysisReasoningLevel = this.settings.speechAnalysisReasoningLevel;
    this.contentSplitMode = this.settings.contentSplitMode;
    this.paragraphInterval = this.settings.ttsParagraphInterval;
    this.ignoreAudioFocus = this.settings.ignoreAudioFocus;
    this.pauseOnPhoneCall = this.settings.pauseReadAloudWhilePhoneCalls;
    this.readAloudWakeLock = this.settings.readAloudWakeLock;
    this.keepOnExit = this.settings.keepReadAloudOnExit;
    this.mediaButtonPerNext = this.settings.mediaButtonPerNext;
    this.androidMediaControl = this.settings.androidMediaControlEnabled;
    this.systemMediaCompat = this.settings.systemMediaControlCompatibilityChange;
    this.streamAudio = this.settings.streamReadAloudAudio;
    const idx = this.interfaceValues.indexOf(this.settings.defaultInterface);
    this.defaultInterfaceIndex = idx >= 0 ? idx : 0;
    this.bgModeIndex = Math.max(0, Math.min(3, Math.trunc(this.settings.playerBgMode)));
    this.preSynthesisConcurrency = Math.max(1, Math.min(8, Math.trunc(this.settings.preSynthesisConcurrency)));
    this.cacheCleanTime = Math.max(0, Math.min(10080, Math.trunc(this.settings.audioCacheCleanTime)));
    this.refreshCacheSize();
  }

  private commit(): void {
    const updated: ReadAloudSettingsSnapshot = copyReadAloudSettings(this.settings);
    updated.showReadAloudCapsule = this.capsuleVisible;
    updated.capsuleAutoCollapse = this.autoCollapse;
    updated.multiRoleCast = this.multiRoleCast;
    updated.useMultiSpeaker = this.useMultiSpeaker;
    updated.bgmAssign = this.bgmAssign;
    updated.ttsParagraphInterval = this.paragraphInterval;
    updated.defaultInterface = this.interfaceValues[this.defaultInterfaceIndex] ?? 'classic';
    updated.playerBgMode = this.bgModeIndex;
    updated.preSynthesisConcurrency = this.preSynthesisConcurrency;
    updated.audioCacheCleanTime = this.cacheCleanTime;
    updated.ignoreAudioFocus = this.ignoreAudioFocus;
    updated.pauseReadAloudWhilePhoneCalls = this.pauseOnPhoneCall;
    updated.readAloudWakeLock = this.readAloudWakeLock;
    updated.keepReadAloudOnExit = this.keepOnExit;
    updated.mediaButtonPerNext = this.mediaButtonPerNext;
    updated.androidMediaControlEnabled = this.androidMediaControl;
    updated.systemMediaControlCompatibilityChange = this.systemMediaCompat;
    updated.streamReadAloudAudio = this.streamAudio;
    // 三项下拉的写入点。上游是三个独立 intent（SetSpeechAnalysisMode /
    // SetSpeechAnalysisReasoningLevel / SetReadAloudContentSplitMode），
    // 本地统一走整快照回写；之前这里漏了 speechAnalysisMode 与 preDownloadNum，
    // 导致下拉选了也不落盘。
    updated.speechAnalysisMode = this.speechAnalysisMode;
    updated.speechAnalysisReasoningLevel = this.speechAnalysisReasoningLevel;
    updated.contentSplitMode = this.contentSplitMode;
    updated.preDownloadNum = this.preDownloadNum;
    this.onSettingsChange(updated);
  }

  private refreshCacheSize(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const bytes = HttpTtsPlayer.cacheSizeBytes(context);
    this.cacheSizeText = bytes < 1024 ? `${bytes} B`
      : (bytes < 1024 * 1024 ? `${(bytes / 1024).toFixed(1)} KB`
        : `${(bytes / (1024 * 1024)).toFixed(1)} MB`);
  }

  private clearCache(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    HttpTtsPlayer.getInstance().clearCache(context);
    this.refreshCacheSize();
    this.getUIContext().getPromptAction().showToast({ message: '朗读缓存已清空' });
  }

  /** CardTabRow 单页签：选中 secondaryContainer（本地降级 surfaceElevated）+ 强调色字。 */
  @Builder
  tabCard(label: string, index: number) {
    Row() {
      Text(label)
        .fontSize(LABEL_MEDIUM)
        .fontWeight(this.selectedTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.selectedTab === index ? this.themeColorAccent : this.themeColorTextSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .height(40)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.selectedTab === index
      ? glassColor(this.themeColorSurfaceElevated, 0.95)
      : glassColor(this.themeColorSurfaceSecondary, 0.45))
    .backdropBlur(resolveGlassBlurRadius(12))
    .borderRadius(12)
    .padding({ left: 8, right: 8 })
  }

  build() {
    // 上游 AppModalBottomSheet：圆角 28、scrim 平台默认、抓手恒画 rsetHandle。
    // 上游 Material 分支的 ModalBottomSheet 没有 backdropBlur 参数，外壳不加模糊；
    // 面板内的玻璃卡片自己带 backdropBlur，不受影响。
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: glassColor(this.themeColorSurfacePrimary, 0.82),
      panelHeight: '70%',
      onDismiss: () => this.onBack()
    }) {
        Row() {
          Image($r('app.media.reader_back')).width(22).height(22)
            .fillColor(this.themeColorTextPrimary)
            .onClick(() => this.onBack())
            // 上游取 朗读设置面板返回
            .accessibilityText(Strings.get('back'))
          Text(Strings.get('aloud_config')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).margin({ left: 10 })
          Blank()
        }.width('100%').padding({ left: 16, right: 16, bottom: 14 })

        Tabs({ barPosition: BarPosition.Start, index: this.selectedTab }) {
          // ---- 常规 ----
          TabContent() {
            Scroll() {
              Column() {
                ConfigGlassRow({ label: Strings.get('default_read_aloud_interface'),
                  value: this.interfaceLabels[this.defaultInterfaceIndex] ?? '',
                  onNext: (): void => {
                    this.defaultInterfaceIndex = (this.defaultInterfaceIndex + 1) % this.interfaceValues.length;
                    this.commit();
                  } })
                ConfigGlassRow({ label: '听书界面背景',
                  value: this.bgLabels[this.bgModeIndex] ?? '',
                  onNext: (): void => {
                    this.bgModeIndex = (this.bgModeIndex + 1) % this.bgLabels.length;
                    this.commit();
                  } })
                ConfigGlassSwitch({ label: Strings.get('show_read_aloud_capsule'), checked: this.capsuleVisible,
                  onChange: (value: boolean): void => { this.capsuleVisible = value; this.commit(); } })
                // 上游胶囊样式/自动收起仅在胶囊开启时出现，跟着开关走。
                if (this.capsuleVisible) {
                  ConfigGlassSwitch({ label: '胶囊自动收起', checked: this.autoCollapse,
                    onChange: (value: boolean): void => { this.autoCollapse = value; this.commit(); } })
                  ConfigSectionTitle({ label: '胶囊外观' })
                  ConfigNote({ text: '上游有独立的胶囊样式页（圆角/背景/头像形状），本工程未实现。' })
                }
                // 以下八项对齐上游 ReadAloudConfigContent.kt:176-241，顺序与文案逐字照抄
                // values-zh-rCN/strings.xml（:1401-1402、:1643-1644、:1426-1427、:3029-3030、
                // :1209-1210、:1803-1804、:1805-1806、:1641-1642）。
                ConfigGlassSwitch({ label: Strings.get('ignore_audio_focus_title'), description: Strings.get('ignore_audio_focus_summary'),
                  checked: this.ignoreAudioFocus,
                  onChange: (value: boolean): void => { this.ignoreAudioFocus = value; this.commit(); } })
                // 上游 :184-192 挂的是 enabled = state.readAloudIgnoreAudioFocus，必须先在上一项开启。
                ConfigGlassSwitch({ label: Strings.get('pause_read_aloud_while_phone_calls_title'),
                  description: Strings.get('pause_read_aloud_while_phone_calls_summary'),
                  checked: this.pauseOnPhoneCall, switchEnabled: this.ignoreAudioFocus,
                  onChange: (value: boolean): void => { this.pauseOnPhoneCall = value; this.commit(); } })
                ConfigGlassSwitch({ label: Strings.get('read_aloud_wake_lock'),
                  description: Strings.get('read_aloud_wake_lock_summary'),
                  checked: this.readAloudWakeLock,
                  onChange: (value: boolean): void => { this.readAloudWakeLock = value; this.commit(); } })
                ConfigGlassSwitch({ label: Strings.get('read_aloud_keep_on_exit'),
                  description: Strings.get('read_aloud_keep_on_exit_summary'),
                  checked: this.keepOnExit,
                  onChange: (value: boolean): void => { this.keepOnExit = value; this.commit(); } })
                // 上游 :210 这里是 ReadAloudBatteryOptimizationRoute（电池优化白名单入口），
                // 鸿蒙没有电池优化白名单的应用侧申请位，不落这张行。
                ConfigGlassSwitch({ label: Strings.get('pref_media_button_per_next'), description: Strings.get('pref_media_button_per_next_summary'),
                  checked: this.mediaButtonPerNext,
                  onChange: (value: boolean): void => { this.mediaButtonPerNext = value; this.commit(); } })
                // 上游这两项是 Android 通知媒体控制语义，鸿蒙由 AVSession 统一承载，
                // 没有「替换 Android 通知」「选 OEM 媒体通道」的开关位；开关照上游保留，
                // 只落存储与备份互通，不影响播放。
                ConfigGlassSwitch({ label: Strings.get('read_aloud_android_media_control'),
                  description: Strings.get('read_aloud_android_media_control_summary'),
                  checked: this.androidMediaControl,
                  onChange: (value: boolean): void => { this.androidMediaControl = value; this.commit(); } })
                ConfigGlassSwitch({ label: Strings.get('system_media_control_compatibility_change'),
                  description: Strings.get('system_media_control_compatibility_change_summary'),
                  checked: this.systemMediaCompat,
                  onChange: (value: boolean): void => { this.systemMediaCompat = value; this.commit(); } })
                ConfigGlassSwitch({ label: Strings.get('stream_read_aloud_audio'),
                  description: Strings.get('stream_read_aloud_audio_summary'),
                  checked: this.streamAudio,
                  onChange: (value: boolean): void => { this.streamAudio = value; this.commit(); } })
                // 上游 :241 复位胶囊位置在八个开关之后，不受 capsuleVisible 约束。
                ConfigGlassRow({ label: '复位朗读胶囊位置', value: '',
                  onNext: (): void => this.onResetCapsulePosition() })
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard(Strings.get('read_aloud_settings_general_tab'), 0))

          // ---- 引擎与音色 ----
          TabContent() {
            Scroll() {
              Column() {
                ConfigSectionTitle({ label: Strings.get('cloud_tts_engines_tab') })
                ConfigGlassRow({ label: Strings.get('read_aloud_engines_and_voices'), value: '',
                  onNext: (): void => this.onOpenEngine() })
                ConfigNote({ text: '系统 TTS 设置：鸿蒙无对应的系统朗读设置页，未实现。' })

                ConfigSectionTitle({ label: '合成与缓存' })
                // 上游 ReadAloudConfigContent.kt:266-281：听书预加载数量，默认 10、范围 0..100，
                // 描述行是带当前值的 read_aloud_preload_summary（值为 "%d"）。
                AloudSliderSetting({ label: Strings.get('read_aloud_preload'),
                  valueText: `${this.preDownloadNum}`,
                  value: this.preDownloadNum, min: 0, max: 100, step: 1,
                  onChange: (value: number): void => { this.preDownloadNum = Math.round(value); },
                  onCommit: (): void => this.commit() })
                AloudSliderSetting({ label: '预合成并发数',
                  valueText: `${this.preSynthesisConcurrency}`,
                  value: this.preSynthesisConcurrency, min: 1, max: 8, step: 1,
                  onChange: (value: number): void => { this.preSynthesisConcurrency = Math.round(value); },
                  onCommit: (): void => this.commit() })
                AloudSliderSetting({ label: '段落间隔', valueText: `${this.paragraphInterval} 毫秒`,
                  value: this.paragraphInterval, min: 0, max: 2000, step: 50,
                  onChange: (value: number): void => { this.paragraphInterval = Math.round(value); },
                  onCommit: (): void => this.commit() })
                AloudSliderSetting({ label: '缓存清理时间', valueText: this.cacheCleanTime === 0
                  ? '不清理' : `${this.cacheCleanTime} 分钟`,
                  value: this.cacheCleanTime, min: 0, max: 10080, step: 30,
                  onChange: (value: number): void => { this.cacheCleanTime = Math.round(value); },
                  onCommit: (): void => this.commit() })
                ConfigGlassRow({ label: Strings.get('tts_cache_manage'), value: this.cacheSizeText,
                  onNext: (): void => this.onOpenTtsCache() })
                // 上游 ReadAloudConfigContent.kt:336 的 clear_cache 是独立一项，点行即清；
                // 上面那行「朗读缓存」只负责打开缓存管理页。
                ConfigGlassRow({ label: Strings.get('clear_cache'), value: '',
                  onNext: (): void => this.clearCache() })

                ConfigSectionTitle({ label: Strings.get('read_aloud_section_analysis') })
                // 上游 ReadAloudConfigContent.kt:339-355：TinyDropdownSettingItem 三档 + 逐档说明。
                Row({ space: 8 }) {
                  Column() {
                    Text(Strings.get('speech_analysis_mode')).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                    Text(this.analysisSummary()).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                      .margin({ top: 2 })
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  Text(this.analysisLabels[Math.max(0, this.analysisValues.indexOf(this.speechAnalysisMode))] ?? '')
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
                    .rotate({ angle: this.analysisMenuVisible ? 180 : 0 })
                    .animation({ curve: curves.springMotion(0.35, 0.9) })
                }
                .width('100%')
                .constraintSize({ minHeight: 56 })
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(glassColor(this.themeColorSurfaceElevated, 0.85))
                .borderRadius(16)
                .onClick((): void => { this.analysisMenuVisible = !this.analysisMenuVisible; })
                .accessibilityGroup(true)
                .bindPopup(this.analysisMenuVisible, {
                  builder: this.analysisMenu,
                  placement: Placement.Bottom,
                  popupColor: '#00000000',
                  enableArrow: false,
                  autoCancel: true,
                  width: DROPDOWN_MENU_WIDTH,
                  onStateChange: (event: PopupStateChangeParam): void => {
                    this.analysisMenuVisible = event.isVisible;
                  }
                })

                // 上游 ReadAloudConfigContent.kt:356-372：分析推理级别（七档），
                // 说明行取 speech_analysis_reasoning_level_summary 原文。
                Row({ space: 8 }) {
                  Column() {
                    Text(Strings.get('speech_analysis_reasoning_level')).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                    Text(this.reasoningSummary).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                      .margin({ top: 2 })
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  Text(this.reasoningLabels[Math.max(0, this.reasoningValues.indexOf(this.speechAnalysisReasoningLevel))] ?? '')
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
                    .rotate({ angle: this.reasoningMenuVisible ? 180 : 0 })
                    .animation({ curve: curves.springMotion(0.35, 0.9) })
                }
                .width('100%')
                .constraintSize({ minHeight: 56 })
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(glassColor(this.themeColorSurfaceElevated, 0.85))
                .borderRadius(16)
                .onClick((): void => { this.reasoningMenuVisible = !this.reasoningMenuVisible; })
                .accessibilityGroup(true)
                .bindPopup(this.reasoningMenuVisible, {
                  builder: this.reasoningMenu,
                  placement: Placement.Bottom,
                  popupColor: '#00000000',
                  enableArrow: false,
                  autoCancel: true,
                  width: DROPDOWN_MENU_WIDTH,
                  onStateChange: (event: PopupStateChangeParam): void => {
                    this.reasoningMenuVisible = event.isVisible;
                  }
                })

                // 上游 ReadAloudConfigContent.kt:373-400：内容划分方式（四档），
                // 逐档说明取 read_aloud_content_split_*_summary 四条资源原文。
                Row({ space: 8 }) {
                  Column() {
                    Text(Strings.get('read_aloud_content_split_mode')).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                    Text(this.splitModeSummary()).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                      .margin({ top: 2 })
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  Text(this.splitModeLabels[Math.max(0, this.splitModeValues.indexOf(this.contentSplitMode))] ?? '')
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
                    .rotate({ angle: this.splitModeMenuVisible ? 180 : 0 })
                    .animation({ curve: curves.springMotion(0.35, 0.9) })
                }
                .width('100%')
                .constraintSize({ minHeight: 56 })
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(glassColor(this.themeColorSurfaceElevated, 0.85))
                .borderRadius(16)
                .onClick((): void => { this.splitModeMenuVisible = !this.splitModeMenuVisible; })
                .accessibilityGroup(true)
                .bindPopup(this.splitModeMenuVisible, {
                  builder: this.splitModeMenu,
                  placement: Placement.Bottom,
                  popupColor: '#00000000',
                  enableArrow: false,
                  autoCancel: true,
                  width: DROPDOWN_MENU_WIDTH,
                  onStateChange: (event: PopupStateChangeParam): void => {
                    this.splitModeMenuVisible = event.isVisible;
                  }
                })
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard(Strings.get('read_aloud_settings_voice_tab'), 1))

          // ---- 角色与配乐 ----
          TabContent() {
            Scroll() {
              Column() {
                // 上游 ReadAloudConfigContent.kt:445-489：多角色与配乐各是一个真开关，
                // 标题取 read_aloud_section_casting / read_aloud_section_bgm，
                // 说明取 *_summary 两条资源。
                // 顺序与文案逐条对齐上游 ReadAloudConfigContent.kt:445-489：
                // SectionTitle(read_aloud_section_casting) -> use_multi_speaker -> multi_role_cast
                // -> read_aloud_character_casting -> cast_voice_pool
                // -> SectionTitle(read_aloud_section_bgm) -> bgm_assign -> cast_bgm_pool。
                ConfigSectionTitle({ label: Strings.get('read_aloud_section_casting') })
                ConfigGlassSwitch({ label: Strings.get('use_multi_speaker'),
                  description: Strings.get('use_multi_speaker_summary'),
                  checked: this.useMultiSpeaker,
                  onChange: (value: boolean): void => { this.useMultiSpeaker = value; this.commit(); } })
                ConfigGlassSwitch({ label: Strings.get('multi_role_cast'),
                  description: Strings.get('multi_role_cast_summary'),
                  checked: this.multiRoleCast,
                  onChange: (value: boolean): void => { this.multiRoleCast = value; this.commit(); } })
                ConfigGlassRow({ label: Strings.get('read_aloud_character_casting'), value: '',
                  onNext: (): void => this.onOpenVoiceCasting() })
                ConfigGlassRow({ label: '角色声音池', value: '',
                  onNext: (): void => this.onOpenVoicePool() })
                ConfigSectionTitle({ label: Strings.get('read_aloud_section_bgm') })
                ConfigGlassSwitch({ label: Strings.get('bgm_assign'),
                  description: Strings.get('bgm_assign_summary'),
                  checked: this.bgmAssign,
                  onChange: (value: boolean): void => { this.bgmAssign = value; this.commit(); } })
                ConfigGlassRow({ label: '背景音乐池', value: '',
                  onNext: (): void => this.onOpenBgmPool() })
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard(Strings.get('read_aloud_settings_casting_tab'), 2))
        }
        .onChange((index: number): void => { this.selectedTab = index; })
        .barMode(BarMode.Fixed)
        .barWidth('100%')
        .barHeight(52)
        .layoutWeight(1)
    }
  }
}

/** Material3 SectionTitle：居中、labelMediumEmphasized（上游 SectionTitle.kt）。 */
@Component
struct ConfigSectionTitle {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @Prop label: string = '';

  build() {
    Text(this.label).fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
      .fontColor(this.themeColorTextSecondary)
      .width('100%').textAlign(TextAlign.Center)
      .padding({ left: 16, right: 16, top: 14, bottom: 6 })
  }
}

/** 上游未实现项的说明文字，直接铺在弹层底上。 */
@Component
struct ConfigNote {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @Prop text: string = '';

  build() {
    Text(this.text).fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
      .width('100%').padding({ left: 16, right: 16, top: 4, bottom: 8 })
      .lineHeight(LABEL_SMALL_LINE_HEIGHT)
  }
}
