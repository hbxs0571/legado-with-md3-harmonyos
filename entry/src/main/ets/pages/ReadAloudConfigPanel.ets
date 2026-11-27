
import {
  ReadAloudSettingsRepository, ReadAloudSettingsSnapshot,
  DEFAULT_READ_ALOUD_SETTINGS, copyReadAloudSettings
} from '../data/ReadAloudSettingsRepository';
import { HttpTtsPlayer } from '../readaloud/HttpTtsPlayer';
import { glassColor, AloudSliderSetting } from '../components/ReadAloudGlassWidgets';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppGlyph } from '../components/AppGlyph';
import curves from '@ohos.curves';
import { ConfigGlassRow, ConfigGlassSwitch } from '../components/ReadAloudGlassRows';
import { resolveGlassBlurRadius } from '../data/GlassColor';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, LABEL_SMALL_LINE_HEIGHT, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';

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
  /** 章节分片方式下拉的展开状态（上游 TinyDropdownSettingItem）。 */
  @State analysisMenuVisible: boolean = false;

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

  private readonly interfaceLabels: string[] = ['经典面板', '听书界面'];
  private readonly interfaceValues: string[] = ['classic', 'player'];
  private readonly bgLabels: string[] = ['纯色', '封面模糊', '流动光', '透明'];
  /** 章节分片方式取值，对齐上游 SpeechAnalysisMode（ReadAloudSpeechModels.kt:178）。 */
  private readonly analysisValues: string[] = ['rule', 'rule_with_ai', 'ai_understanding'];
  /** 分片方式显示名，对齐 values-zh-rCN/strings.xml:3059-3061。 */
  private readonly analysisLabels: string[] = ['规则分片', '规则分片与 AI 补全（推荐）', 'AI 理解分片'];
  /** 当前分片方式的说明行，对齐上游 :350-354 的 description 三分支。 */
  private analysisSummary(): string {
    if (this.speechAnalysisMode === 'rule_with_ai') {
      return '保留稳定规则边界，仅由 AI 补全不确定的人物、角色和情感';
    }
    if (this.speechAnalysisMode === 'ai_understanding') {
      return '完全交由 AI 理解全文后分片，人物与情感判定最准，耗时最长';
    }
    return '按标点与段落规则分片，不调用 AI';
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
    this.paragraphInterval = this.settings.ttsParagraphInterval;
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
            .accessibilityText('返回')
          Text('朗读设置').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).margin({ left: 10 })
          Blank()
        }.width('100%').padding({ left: 16, right: 16, bottom: 14 })

        Tabs({ barPosition: BarPosition.Start, index: this.selectedTab }) {
          // ---- 常规 ----
          TabContent() {
            Scroll() {
              Column() {
                ConfigGlassRow({ label: '默认朗读界面',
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
                ConfigGlassSwitch({ label: '显示朗读胶囊', checked: this.capsuleVisible,
                  onChange: (value: boolean): void => { this.capsuleVisible = value; this.commit(); } })
                // 上游胶囊样式/自动收起仅在胶囊开启时出现，跟着开关走。
                if (this.capsuleVisible) {
                  ConfigGlassSwitch({ label: '胶囊自动收起', checked: this.autoCollapse,
                    onChange: (value: boolean): void => { this.autoCollapse = value; this.commit(); } })
                  ConfigSectionTitle({ label: '胶囊外观' })
                  ConfigNote({ text: '上游有独立的胶囊样式页（圆角/背景/头像形状），本工程未实现。' })
                  ConfigGlassRow({ label: '复位朗读胶囊位置', value: '',
                    onNext: (): void => this.onResetCapsulePosition() })
                }
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard('常规', 0))

          // ---- 引擎与音色 ----
          TabContent() {
            Scroll() {
              Column() {
                ConfigSectionTitle({ label: '引擎' })
                ConfigGlassRow({ label: '朗读引擎与音色', value: '',
                  onNext: (): void => this.onOpenEngine() })
                ConfigNote({ text: '系统 TTS 设置：鸿蒙无对应的系统朗读设置页，未实现。' })

                ConfigSectionTitle({ label: '合成与缓存' })
                // 上游 ReadAloudConfigContent.kt:266-281：听书预加载数量，默认 10、范围 0..100，
                // 描述行是带当前值的 read_aloud_preload_summary（值为 "%d"）。
                AloudSliderSetting({ label: '听书预加载数量',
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
                ConfigGlassRow({ label: '朗读缓存', value: this.cacheSizeText,
                  onNext: (): void => this.onOpenTtsCache() })
                // 上游 ReadAloudConfigContent.kt:336 的 clear_cache 是独立一项，点行即清；
                // 上面那行「朗读缓存」只负责打开缓存管理页。
                ConfigGlassRow({ label: '清理缓存', value: '',
                  onNext: (): void => this.clearCache() })

                ConfigSectionTitle({ label: '章节分析' })
                // 上游 ReadAloudConfigContent.kt:339-355：TinyDropdownSettingItem 三档 + 逐档说明。
                Row({ space: 8 }) {
                  Column() {
                    Text('章节分片方式').fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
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
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard('引擎与音色', 1))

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
                ConfigSectionTitle({ label: '多角色与配音' })
                ConfigGlassSwitch({ label: '多角色朗读',
                  description: '为旁白、对话等不同角色使用不同音色',
                  checked: this.useMultiSpeaker,
                  onChange: (value: boolean): void => { this.useMultiSpeaker = value; this.commit(); } })
                ConfigGlassSwitch({ label: '多角色分配',
                  description: '在对话引号内显示角色胶囊，点击可手动分配角色与音色',
                  checked: this.multiRoleCast,
                  onChange: (value: boolean): void => { this.multiRoleCast = value; this.commit(); } })
                ConfigGlassRow({ label: '人物与角色配音', value: '',
                  onNext: (): void => this.onOpenVoiceCasting() })
                ConfigGlassRow({ label: '角色声音池', value: '',
                  onNext: (): void => this.onOpenVoicePool() })
                ConfigSectionTitle({ label: '背景音乐' })
                ConfigGlassSwitch({ label: '背景音乐分配',
                  description: '在正文段首显示配乐胶囊，朗读时按场景播放背景音乐；胶囊只作视觉提示，朗读不会念出',
                  checked: this.bgmAssign,
                  onChange: (value: boolean): void => { this.bgmAssign = value; this.commit(); } })
                ConfigGlassRow({ label: '背景音乐池', value: '',
                  onNext: (): void => this.onOpenBgmPool() })
              }
            }.width('100%').height('100%')
          }.tabBar(this.tabCard('角色与配乐', 2))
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
