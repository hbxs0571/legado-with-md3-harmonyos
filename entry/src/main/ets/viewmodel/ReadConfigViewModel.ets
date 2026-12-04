/**
 * 阅读设置页的状态层，逐项对应上游 `ui/config/readConfig/ReadConfigViewModel.kt`（225 行）。
 *
 * 上游是 `MutableStateFlow<ReadConfigUiState>` + `onIntent(intent)` 单一入口 +
 * `MutableSharedFlow<ReadConfigEffect>` 出队副作用。ArkTS 没有 Flow，沿用
 * `BackupConfigViewModel` / `AudioPlayViewModel` 已经确立的等价物：
 * - 状态：`ReadConfigUiState` 一个类装全部字段，每次转移 `clone()` 出新实例，
 *   页面 `@State` 整体替换即刷新；
 * - intent：`ReadConfigIntent` 接口 + `ReadConfigIntentKind` 字符串联合类型，`onIntent` 单一入口 switch 派发；
 * - effect：`ReadConfigEffect` 同形态，由 `bindEffectSink` 交给页面执行。
 *
 * ## 职责边界（重要，别把别的页面的字段塞进来）
 * 本容器只管上游 `ReadConfigViewModel` 那一份状态：`ReadSettings` 的 40 个设置字段 +
 * `ThemeSettings` 的护眼六项 + 三个弹层。上游的阅读样式（字号/字体/颜色/背景/标题样式/
 * 翻页动画）、页眉页脚信息、内边距、底部动作条，分别属于
 * `ReadBookContract.kt:60-75 ReadBookMenuRoute` 里的 `ReadStyle` / `TypographyConfig` /
 * `InformationConfig` / `PaddingConfig` / `ThemeList` 五条菜单路由，由
 * `ReadBookViewModel.kt:1935 buildStyleConfig()` 那一侧维护。
 * 本地把这些合并进了 `pages/ReaderSettingsPage.ets`（已有形态，不在本批改动），
 * 但它们的状态**不进本容器**——否则与上游职责不符，也是「多做了上游没有的东西」。
 *
 * ## 上游文件锚点
 * ViewModel `:23-27` 构造三依赖 / `:29-50` 两份 collect / `:52-77` onIntent 派发 /
 * `:79-91` updateEyeProtection、setSheet、updateSetting / `:93-160` toSettingsTransform /
 * `:162-170` toEyeProtectionUiState / `:172-225` toUiState。
 * UseCase `ApplyReadSettingUseCase.kt:10-60` 全文（见本文件 `applyReadSetting`）。
 */

import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { ReadSettings } from '../domain/model/settings/ReadSettings';
import { ThemeSettings } from '../domain/model/settings/ThemeSettings';
import { EventBus } from '../help/event/EventBusChannel';
import { UP_SEEK_BAR, UPDATE_READ_ACTION_BAR } from '../constant/EventBus';
import {
  EyeProtectionUiState,
  ReadConfigEffect,
  ReadConfigIntent,
  ReadConfigIntentKind,
  ReadConfigSheet,
  ReadConfigUiState,
  eyeProtectionUiStateDefault,
  readConfigEffectSettingsUpdateFailed,
  readConfigSheetClickActions,
  readConfigSheetEyeProtection,
  readConfigSheetPageKeys
} from '../domain/contract/ReadConfigContract';

/** 上游 `ReadSettings.maxLengthWithNoToc` 的夹取区间（`ReadConfigViewModel.kt:120`）。 */
const MAX_LENGTH_WITH_NO_TOC_MIN = 3000;
const MAX_LENGTH_WITH_NO_TOC_MAX = 100000;

/** 上游 `ThemeSettings.colorTemperature` 的夹取区间（`ReadConfigViewModel.kt:58`）。 */
const EYE_PROTECTION_INTENSITY_MIN = 0;
const EYE_PROTECTION_INTENSITY_MAX = 100;

/**
 * `ReadConfigUiState` 的可变副本。
 *
 * `domain/contract/ReadConfigContract.ets` 里的 `ReadConfigUiState` 是 interface（纯数据契约，
 * 与上游 `data class` 同形），ArkTS 的 interface 不能 new，所以这里用一个 class 实现它，
 * 补上 `clone()` 与「从两份设置快照重建」的工厂。字段逐项与契约一致，不多不少。
 */
export class ReadConfigUiStateModel implements ReadConfigUiState {
  screenOrientation: string = '0';
  keepLight: string = '0';
  hideStatusBar: boolean = false;
  hideNavigationBar: boolean = false;
  paddingDisplayCutouts: boolean = false;
  titleBarMode: string = '1';
  readMenuBlurAlpha: number = 85;
  readBodyToLh: boolean = true;
  defaultSourceChangeAll: boolean = true;
  textFullJustify: boolean = true;
  textBottomJustify: boolean = true;
  adaptSpecialStyle: boolean = true;
  useZhLayout: boolean = false;
  eyeProtection: EyeProtectionUiState = eyeProtectionUiStateDefault();
  showBrightnessView: string = '0';
  brightnessVwPos: string = '1';
  brightnessAuto: boolean = true;
  useUnderline: boolean = false;
  readSliderMode: string = '0';
  doubleHorizontalPage: string = '0';
  progressBarBehavior: string = 'page';
  mouseWheelPage: boolean = true;
  volumeKeyPage: boolean = true;
  volumeKeyPageOnPlay: boolean = true;
  keyPageOnLongPress: boolean = false;
  pageTouchSlop: number = 0;
  sliderVibrator: boolean = false;
  useNewTocSheet: boolean = true;
  maxLengthWithNoToc: number = 3000;
  selectVibrator: boolean = false;
  autoChangeSource: boolean = true;
  autoSuggestDayNight: boolean = false;
  readingAnchorEnabled: boolean = true;
  readAloudDetachReminderEnabled: boolean = false;
  selectText: boolean = true;
  noAnimScrollPage: boolean = false;
  clickImgWay: string = '2';
  optimizeRender: boolean = false;
  disableReturnKey: boolean = false;
  expandTextMenu: boolean = false;
  showSelectMenuIcon: boolean = true;
  showReadTitleAddition: boolean = true;
  autoReadSpeed: number = 10;
  prevKeys: string = '';
  nextKeys: string = '';
  showMenuIcon: boolean = false;
  activeSheet: ReadConfigSheet | undefined = undefined;

  clone(): ReadConfigUiStateModel {
    const next: ReadConfigUiStateModel = new ReadConfigUiStateModel();
    next.screenOrientation = this.screenOrientation;
    next.keepLight = this.keepLight;
    next.hideStatusBar = this.hideStatusBar;
    next.hideNavigationBar = this.hideNavigationBar;
    next.paddingDisplayCutouts = this.paddingDisplayCutouts;
    next.titleBarMode = this.titleBarMode;
    next.readMenuBlurAlpha = this.readMenuBlurAlpha;
    next.readBodyToLh = this.readBodyToLh;
    next.defaultSourceChangeAll = this.defaultSourceChangeAll;
    next.textFullJustify = this.textFullJustify;
    next.textBottomJustify = this.textBottomJustify;
    next.adaptSpecialStyle = this.adaptSpecialStyle;
    next.useZhLayout = this.useZhLayout;
    // 护眼六项是嵌套对象，必须深拷贝，否则页面拿到的新实例与旧实例共享同一份护眼状态。
    next.eyeProtection = {
      enabled: this.eyeProtection.enabled,
      intensity: this.eyeProtection.intensity,
      autoNight: this.eyeProtection.autoNight,
      schedule: this.eyeProtection.schedule,
      startTime: this.eyeProtection.startTime,
      endTime: this.eyeProtection.endTime
    };
    next.showBrightnessView = this.showBrightnessView;
    next.brightnessVwPos = this.brightnessVwPos;
    next.brightnessAuto = this.brightnessAuto;
    next.useUnderline = this.useUnderline;
    next.readSliderMode = this.readSliderMode;
    next.doubleHorizontalPage = this.doubleHorizontalPage;
    next.progressBarBehavior = this.progressBarBehavior;
    next.mouseWheelPage = this.mouseWheelPage;
    next.volumeKeyPage = this.volumeKeyPage;
    next.volumeKeyPageOnPlay = this.volumeKeyPageOnPlay;
    next.keyPageOnLongPress = this.keyPageOnLongPress;
    next.pageTouchSlop = this.pageTouchSlop;
    next.sliderVibrator = this.sliderVibrator;
    next.useNewTocSheet = this.useNewTocSheet;
    next.maxLengthWithNoToc = this.maxLengthWithNoToc;
    next.selectVibrator = this.selectVibrator;
    next.autoChangeSource = this.autoChangeSource;
    next.autoSuggestDayNight = this.autoSuggestDayNight;
    next.readingAnchorEnabled = this.readingAnchorEnabled;
    next.readAloudDetachReminderEnabled = this.readAloudDetachReminderEnabled;
    next.selectText = this.selectText;
    next.noAnimScrollPage = this.noAnimScrollPage;
    next.clickImgWay = this.clickImgWay;
    next.optimizeRender = this.optimizeRender;
    next.disableReturnKey = this.disableReturnKey;
    next.expandTextMenu = this.expandTextMenu;
    next.showSelectMenuIcon = this.showSelectMenuIcon;
    next.showReadTitleAddition = this.showReadTitleAddition;
    next.autoReadSpeed = this.autoReadSpeed;
    next.prevKeys = this.prevKeys;
    next.nextKeys = this.nextKeys;
    next.showMenuIcon = this.showMenuIcon;
    // 弹层是不可变的小对象，浅拷贝即可。
    next.activeSheet = this.activeSheet === undefined
      ? undefined
      : { kind: this.activeSheet.kind };
    return next;
  }
}

/** `ReadSettings` 的取值助手：领域模型全字段可选，缺省时回落到契约默认值。 */
function textOr(value: string | undefined, fallback: string): string {
  return value === undefined ? fallback : value;
}

function boolOr(value: boolean | undefined, fallback: boolean): boolean {
  return value === undefined ? fallback : value;
}

function numberOr(value: number | undefined, fallback: number): number {
  return value === undefined ? fallback : value;
}

/**
 * 上游 `ThemeSettings.toEyeProtectionUiState()`（`ReadConfigViewModel.kt:162-170`）。
 *
 * 护眼六项存在 `ThemeSettings`（与外观设置共用），不在 `ReadSettings`。
 */
export function eyeProtectionUiStateOf(settings: ThemeSettings): EyeProtectionUiState {
  return {
    enabled: boolOr(settings.eyeProtectionEnabled, false),
    intensity: numberOr(settings.colorTemperature, 50),
    autoNight: boolOr(settings.eyeProtectionAutoNight, false),
    schedule: boolOr(settings.eyeProtectionSchedule, false),
    startTime: textOr(settings.eyeProtectionStartTime, '22:00'),
    endTime: textOr(settings.eyeProtectionEndTime, '07:00')
  };
}

/**
 * 上游 `ReadSettings.toUiState(activeSheet, eyeProtection)`（`ReadConfigViewModel.kt:172-225`）。
 *
 * `eyeProtection` 单独传入：它来自 `ThemeSettings`，与 `ReadSettings` 不同源，
 * 上游在 init 的两份 collect 里分别刷新，本地由调用方合成后传入。
 */
export function readConfigUiStateOf(settings: ReadSettings, activeSheet: ReadConfigSheet | undefined,
  eyeProtection: EyeProtectionUiState): ReadConfigUiStateModel {
  const state: ReadConfigUiStateModel = new ReadConfigUiStateModel();
  state.screenOrientation = textOr(settings.screenOrientation, '0');
  state.keepLight = textOr(settings.keepLight, '0');
  state.hideStatusBar = boolOr(settings.hideStatusBar, false);
  state.hideNavigationBar = boolOr(settings.hideNavigationBar, false);
  state.paddingDisplayCutouts = boolOr(settings.paddingDisplayCutouts, false);
  state.titleBarMode = textOr(settings.titleBarMode, '1');
  state.readMenuBlurAlpha = numberOr(settings.readMenuBlurAlpha, 85);
  state.readBodyToLh = boolOr(settings.readBodyToLh, true);
  state.defaultSourceChangeAll = boolOr(settings.defaultSourceChangeAll, true);
  state.textFullJustify = boolOr(settings.textFullJustify, true);
  state.textBottomJustify = boolOr(settings.textBottomJustify, true);
  state.adaptSpecialStyle = boolOr(settings.adaptSpecialStyle, true);
  state.useZhLayout = boolOr(settings.useZhLayout, false);
  state.eyeProtection = eyeProtection;
  state.showBrightnessView = textOr(settings.showBrightnessView, '0');
  state.brightnessVwPos = textOr(settings.brightnessVwPos, '1');
  state.brightnessAuto = boolOr(settings.brightnessAuto, true);
  state.useUnderline = boolOr(settings.useUnderline, false);
  state.readSliderMode = textOr(settings.readSliderMode, '0');
  state.doubleHorizontalPage = textOr(settings.doubleHorizontalPage, '0');
  state.progressBarBehavior = textOr(settings.progressBarBehavior, 'page');
  state.mouseWheelPage = boolOr(settings.mouseWheelPage, true);
  state.volumeKeyPage = boolOr(settings.volumeKeyPage, true);
  state.volumeKeyPageOnPlay = boolOr(settings.volumeKeyPageOnPlay, true);
  state.keyPageOnLongPress = boolOr(settings.keyPageOnLongPress, false);
  state.pageTouchSlop = numberOr(settings.pageTouchSlop, 0);
  state.sliderVibrator = boolOr(settings.sliderVibrator, false);
  state.useNewTocSheet = boolOr(settings.useNewTocSheet, true);
  state.maxLengthWithNoToc = numberOr(settings.maxLengthWithNoToc, 3000);
  state.selectVibrator = boolOr(settings.selectVibrator, false);
  state.autoChangeSource = boolOr(settings.autoChangeSource, true);
  state.autoSuggestDayNight = boolOr(settings.autoSuggestDayNight, false);
  state.readingAnchorEnabled = boolOr(settings.readingAnchorEnabled, true);
  state.readAloudDetachReminderEnabled = boolOr(settings.readAloudDetachReminderEnabled, false);
  state.selectText = boolOr(settings.selectText, true);
  state.noAnimScrollPage = boolOr(settings.noAnimScrollPage, false);
  state.clickImgWay = textOr(settings.clickImgWay, '2');
  state.optimizeRender = boolOr(settings.optimizeRender, false);
  state.disableReturnKey = boolOr(settings.disableReturnKey, false);
  state.expandTextMenu = boolOr(settings.expandTextMenu, false);
  state.showSelectMenuIcon = boolOr(settings.showSelectMenuIcon, true);
  state.showReadTitleAddition = boolOr(settings.showReadTitleAddition, true);
  state.autoReadSpeed = numberOr(settings.autoReadSpeed, 10);
  state.prevKeys = textOr(settings.prevKeys, '');
  state.nextKeys = textOr(settings.nextKeys, '');
  state.showMenuIcon = boolOr(settings.showMenuIcon, false);
  state.activeSheet = activeSheet;
  return state;
}

/** 护眼六项在 `ThemeSettings` 里的字段名固定，用一份 transform 表统一写回。 */
function applyEyeProtection(settings: ThemeSettings, intent: ReadConfigIntent): ThemeSettings {
  const next: ThemeSettings = cloneThemeSettings(settings);
  switch (intent.kind) {
    case 'EyeProtectionEnabledChanged':
      next.eyeProtectionEnabled = intent.boolValue;
      break;
    case 'EyeProtectionIntensityChanged':
      // 上游 `:58` 的唯一夹取点：强度限定 0..100。
      next.colorTemperature = Math.max(EYE_PROTECTION_INTENSITY_MIN,
        Math.min(EYE_PROTECTION_INTENSITY_MAX, Math.round(intent.numberValue)));
      break;
    case 'EyeProtectionAutoNightChanged':
      next.eyeProtectionAutoNight = intent.boolValue;
      break;
    case 'EyeProtectionScheduleChanged':
      next.eyeProtectionSchedule = intent.boolValue;
      break;
    case 'EyeProtectionStartTimeChanged':
      next.eyeProtectionStartTime = intent.textValue;
      break;
    case 'EyeProtectionEndTimeChanged':
      next.eyeProtectionEndTime = intent.textValue;
      break;
    default:
      break;
  }
  return next;
}

/**
 * 上游 `ReadConfigIntent.toSettingsTransform()`（`ReadConfigViewModel.kt:93-160`）。
 *
 * 除护眼六项（写 `ThemeSettings`）与四个弹层意图（不改设置）之外，其余 40 个意图
 * 逐条映射到一个 `ReadSettings` 字段。`MaxLengthWithNoTocChanged` 是唯一带夹取的分支。
 */
function applyReadSettingIntent(settings: ReadSettings, intent: ReadConfigIntent): ReadSettings {
  const next: ReadSettings = cloneReadSettings(settings);
  switch (intent.kind) {
    case 'ScreenOrientationChanged':
      next.screenOrientation = intent.textValue;
      break;
    case 'KeepLightChanged':
      next.keepLight = intent.textValue;
      break;
    case 'HideStatusBarChanged':
      next.hideStatusBar = intent.boolValue;
      break;
    case 'HideNavigationBarChanged':
      next.hideNavigationBar = intent.boolValue;
      break;
    case 'PaddingDisplayCutoutsChanged':
      next.paddingDisplayCutouts = intent.boolValue;
      break;
    case 'TitleBarModeChanged':
      next.titleBarMode = intent.textValue;
      break;
    case 'ReadMenuBlurAlphaChanged':
      next.readMenuBlurAlpha = Math.round(intent.numberValue);
      break;
    case 'ReadBodyToLhChanged':
      next.readBodyToLh = intent.boolValue;
      break;
    case 'DefaultSourceChangeAllChanged':
      next.defaultSourceChangeAll = intent.boolValue;
      break;
    case 'TextFullJustifyChanged':
      next.textFullJustify = intent.boolValue;
      break;
    case 'TextBottomJustifyChanged':
      next.textBottomJustify = intent.boolValue;
      break;
    case 'AdaptSpecialStyleChanged':
      next.adaptSpecialStyle = intent.boolValue;
      break;
    case 'UseZhLayoutChanged':
      next.useZhLayout = intent.boolValue;
      break;
    case 'ShowBrightnessViewChanged':
      next.showBrightnessView = intent.textValue;
      break;
    case 'BrightnessVwPosChanged':
      next.brightnessVwPos = intent.textValue;
      break;
    case 'UseUnderlineChanged':
      next.useUnderline = intent.boolValue;
      break;
    case 'ReadSliderModeChanged':
      next.readSliderMode = intent.textValue;
      break;
    case 'DoubleHorizontalPageChanged':
      next.doubleHorizontalPage = intent.textValue;
      break;
    case 'ProgressBarBehaviorChanged':
      next.progressBarBehavior = intent.textValue;
      break;
    case 'MouseWheelPageChanged':
      next.mouseWheelPage = intent.boolValue;
      break;
    case 'VolumeKeyPageChanged':
      next.volumeKeyPage = intent.boolValue;
      break;
    case 'VolumeKeyPageOnPlayChanged':
      next.volumeKeyPageOnPlay = intent.boolValue;
      break;
    case 'KeyPageOnLongPressChanged':
      next.keyPageOnLongPress = intent.boolValue;
      break;
    case 'PageTouchSlopChanged':
      next.pageTouchSlop = Math.round(intent.numberValue);
      break;
    case 'SliderVibratorChanged':
      next.sliderVibrator = intent.boolValue;
      break;
    case 'UseNewTocSheetChanged':
      next.useNewTocSheet = intent.boolValue;
      break;
    case 'MaxLengthWithNoTocChanged':
      next.maxLengthWithNoToc = Math.max(MAX_LENGTH_WITH_NO_TOC_MIN,
        Math.min(MAX_LENGTH_WITH_NO_TOC_MAX, Math.round(intent.numberValue)));
      break;
    case 'SelectVibratorChanged':
      next.selectVibrator = intent.boolValue;
      break;
    case 'AutoChangeSourceChanged':
      next.autoChangeSource = intent.boolValue;
      break;
    case 'AutoSuggestDayNightChanged':
      next.autoSuggestDayNight = intent.boolValue;
      break;
    case 'ReadingAnchorChanged':
      next.readingAnchorEnabled = intent.boolValue;
      break;
    case 'ReadAloudDetachReminderChanged':
      next.readAloudDetachReminderEnabled = intent.boolValue;
      break;
    case 'SelectTextChanged':
      next.selectText = intent.boolValue;
      break;
    case 'NoAnimScrollPageChanged':
      next.noAnimScrollPage = intent.boolValue;
      break;
    case 'ClickImgWayChanged':
      next.clickImgWay = intent.textValue;
      break;
    case 'OptimizeRenderChanged':
      next.optimizeRender = intent.boolValue;
      break;
    case 'DisableReturnKeyChanged':
      next.disableReturnKey = intent.boolValue;
      break;
    case 'ShowReadTitleAdditionChanged':
      next.showReadTitleAddition = intent.boolValue;
      break;
    case 'ShowMenuIconChanged':
      next.showMenuIcon = intent.boolValue;
      break;
    case 'PageKeysChanged':
      next.prevKeys = intent.secondText;
      next.nextKeys = intent.textValue;
      break;
    default:
      break;
  }
  return next;
}

/** 该意图是否写 `ThemeSettings`（护眼六项）。 */
function isEyeProtectionIntent(kind: ReadConfigIntentKind): boolean {
  return kind === 'EyeProtectionEnabledChanged' ||
    kind === 'EyeProtectionIntensityChanged' ||
    kind === 'EyeProtectionAutoNightChanged' ||
    kind === 'EyeProtectionScheduleChanged' ||
    kind === 'EyeProtectionStartTimeChanged' ||
    kind === 'EyeProtectionEndTimeChanged';
}

/** 该意图是否只是开合弹层（不写任何设置）。 */
function isSheetIntent(kind: ReadConfigIntentKind): boolean {
  return kind === 'OpenPageKeys' ||
    kind === 'OpenClickActions' ||
    kind === 'OpenEyeProtection' ||
    kind === 'DismissSheet';
}

/**
 * 阅读设置页状态层。
 *
 * 与上游一致：构造时用两份当前快照初始化，之后靠 `refreshFromGateways()` 重取
 * （上游是两份 Flow 的 collect，本地没有 Flow，由宿主在设置变更后调用）。
 */
export class ReadConfigViewModel {
  private state: ReadConfigUiStateModel = new ReadConfigUiStateModel();
  private notifyState: (state: ReadConfigUiStateModel) => void =
    (_state: ReadConfigUiStateModel): void => {};
  private notifyEffect: (effect: ReadConfigEffect) => void =
    (_effect: ReadConfigEffect): void => {};
  /** 串行化设置写入：连续拖动滑块时避免两次 `load→save` 交叉覆盖。 */
  private updateChain: Promise<void> = Promise.resolve();

  constructor() {
    this.state = readConfigUiStateOf(appContainer().readSettingsGateway.currentSettings,
      undefined,
      eyeProtectionUiStateOf(appContainer().themeSettingsGateway.currentSettings));
  }

  /** 挂接状态订阅：每次转移后推一份新实例给页面 `@State`。 */
  bindStateSink(sink: (state: ReadConfigUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  /** 挂接副作用订阅。 */
  bindEffectSink(sink: (effect: ReadConfigEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ReadConfigUiStateModel {
    return this.state;
  }

  /**
   * 页面卸载时解绑。
   *
   * 上游靠 `viewModelScope` 随 ViewModel 一起销毁；本地没有作用域，页面 `aboutToDisappear`
   * 必须显式调用，否则 sink 持有已卸载页面的闭包，下次 `notifyState` 会往废弃的 `@State` 写。
   */
  dispose(): void {
    this.notifyState = (_state: ReadConfigUiStateModel): void => {};
    this.notifyEffect = (_effect: ReadConfigEffect): void => {};
  }

  /**
   * 上游 init 里两份 collect（`ReadConfigViewModel.kt:31-50`）的等价物。
   *
   * 上游订阅 `settingsGateway.settings` 与 `themeSettingsGateway.settings` 两条 Flow；
   * 本地无 Flow，由宿主在外部改动设置后调用本方法重取一次。
   * 保留 `activeSheet`（上游 `:36` 传 `it.activeSheet`）——重取设置不该关掉用户开着的弹层。
   */
  async refreshFromGateways(): Promise<void> {
    const settings: ReadSettings = await appContainer().readSettingsGateway.settings;
    const themeSettings: ThemeSettings = await appContainer().themeSettingsGateway.settings;
    this.mutate((state: ReadConfigUiStateModel): void => {
      const next: ReadConfigUiStateModel = readConfigUiStateOf(settings, state.activeSheet,
        eyeProtectionUiStateOf(themeSettings));
      copyInto(state, next);
    });
  }

  /** 唯一入口：对应上游 `onIntent(intent)`（`ReadConfigViewModel.kt:52-77`）。 */
  onIntent(intent: ReadConfigIntent): void {
    switch (intent.kind) {
      case 'OpenPageKeys':
        this.setSheet(readConfigSheetPageKeys());
        break;
      case 'OpenClickActions':
        this.setSheet(readConfigSheetClickActions());
        break;
      case 'OpenEyeProtection':
        this.setSheet(readConfigSheetEyeProtection());
        break;
      case 'DismissSheet':
        this.setSheet(undefined);
        break;
      default:
        if (isEyeProtectionIntent(intent.kind)) {
          this.updateEyeProtection(intent);
        } else if (isSheetIntent(intent.kind)) {
          // 四个弹层意图已在上面处理，走到这里说明是未知 kind，保持与上游 `error(...)` 同义：
          // 不改状态、记一条日志，不静默吞掉。
          AppLog.put(`[ReadConfigViewModel] 未知意图: ${intent.kind}`);
        } else {
          this.updateSetting(intent);
        }
        break;
    }
  }

  /** 上游 `:79-81 updateEyeProtection`：写 ThemeSettings，失败同样出 `SettingsUpdateFailed`。 */
  private updateEyeProtection(intent: ReadConfigIntent): void {
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().themeSettingsGateway.update((value: ThemeSettings): ThemeSettings => {
          return applyEyeProtection(value, intent);
        });
        const themeSettings: ThemeSettings = appContainer().themeSettingsGateway.currentSettings;
        this.mutate((state: ReadConfigUiStateModel): void => {
          state.eyeProtection = eyeProtectionUiStateOf(themeSettings);
        });
      } catch (error) {
        this.emitSettingsUpdateFailed(error);
      }
    });
  }

  /** 上游 `:83-85 setSheet`：只改状态里的弹层，不落盘。 */
  private setSheet(sheet: ReadConfigSheet | undefined): void {
    this.mutate((state: ReadConfigUiStateModel): void => {
      state.activeSheet = sheet === undefined ? undefined : { kind: sheet.kind };
    });
  }

  /**
   * 上游 `:87-100 updateSetting`：
   * `runCatching { settingsGateway.update(transform) }.onSuccess { applyReadSetting(intent);
   * if (intent is PageKeysChanged) setSheet(null) }.onFailure { SettingsUpdateFailed }`。
   */
  private updateSetting(intent: ReadConfigIntent): void {
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readSettingsGateway.update((value: ReadSettings): ReadSettings => {
          return applyReadSettingIntent(value, intent);
        });
        const settings: ReadSettings = appContainer().readSettingsGateway.currentSettings;
        this.mutate((state: ReadConfigUiStateModel): void => {
          const next: ReadConfigUiStateModel = readConfigUiStateOf(settings, state.activeSheet,
            state.eyeProtection);
          copyInto(state, next);
        });
        this.applyReadSetting(intent);
        if (intent.kind === 'PageKeysChanged') {
          this.setSheet(undefined);
        }
      } catch (error) {
        this.emitSettingsUpdateFailed(error);
      }
    });
  }

  /**
   * 上游 `ApplyReadSettingUseCase.kt:10-60` 全文。
   *
   * 逐分支照抄；本地没有 `ReadBook` 单例与 `ReadConfigUpdateBus`，对应动作落到已有通道：
   * - `UpdateSystemUi` / `UpdateStyle` / `UpdatePageSlopSquare` / `InvalidateTextPage`
   *   → 宿主 `pages/Index.ets` 的 `readerSettingsRevision` 递增（`ReaderPage` 以它为准重排），
   *   这里通过 `UPDATE_READ_ACTION_BAR` 让宿主与阅读界面走同一条「改完立刻生效」通道；
   * - `UP_SEEK_BAR` / `UPDATE_READ_ACTION_BAR` → 直接用同名 EventBus 常量，与上游同名同义；
   * - `updateLayout()` / `updateStyle()`（上游 `ReadBook.loadContent(false)`、
   *   `upPageAnim(true)`）→ 同上，由宿主与 `ReaderPage` 的重排链路承担。
   */
  private applyReadSetting(intent: ReadConfigIntent): void {
    switch (intent.kind) {
      case 'HideStatusBarChanged':
      case 'HideNavigationBarChanged':
        // 上游 `{UpdateSystemUi, UpdateStyle}`
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'ReadMenuBlurAlphaChanged':
      case 'ReadSliderModeChanged':
      case 'ShowReadTitleAdditionChanged':
      case 'ShowMenuIconChanged':
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'TextFullJustifyChanged':
      case 'TextBottomJustifyChanged':
      case 'UseZhLayoutChanged':
      case 'DoubleHorizontalPageChanged':
        // 上游 `updateLayout()` → `ReadBook.loadContent(false)`
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'ProgressBarBehaviorChanged':
        EventBus.post(UP_SEEK_BAR, true);
        break;
      case 'PageTouchSlopChanged':
        // 上游 `{UpdatePageSlopSquare}`
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'NoAnimScrollPageChanged':
        // 上游 `ReadBook.renderCallBack?.upPageAnim()`
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'OptimizeRenderChanged':
        // 上游 `updateStyle()` → `upPageAnim(true)` + `loadContent(false)`
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      case 'UseUnderlineChanged':
        // 上游 `{InvalidateTextPage}`：useUnderline 进了 RenderStyle 快照，改完必须重绘，
        // 否则朗读/搜索高亮线要等下一次样式变更才生效。
        EventBus.post(UPDATE_READ_ACTION_BAR, true);
        break;
      default:
        // 上游 `else -> Unit`
        break;
    }
  }

  private emitSettingsUpdateFailed(error: Object): void {
    const message: string = error instanceof Error
      ? (error.message.length > 0 ? error.message : error.name)
      : `${error}`;
    AppLog.put(`[ReadConfigViewModel] 设置保存失败: ${message}`);
    this.notifyEffect(readConfigEffectSettingsUpdateFailed(message));
  }

  /** 串行执行设置写入（上游靠 `viewModelScope.launch` 顺序排队，本地显式链起来）。 */
  private enqueue(task: () => Promise<void>): void {
    this.updateChain = this.updateChain.then(task, task);
  }

  private mutate(change: (state: ReadConfigUiStateModel) => void): void {
    const next: ReadConfigUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(this.state.clone());
  }
}

/** 把 `source` 的全部字段拷进 `target`（同一实例，保持页面持有的引用不变）。 */
function copyInto(target: ReadConfigUiStateModel, source: ReadConfigUiStateModel): void {
  target.screenOrientation = source.screenOrientation;
  target.keepLight = source.keepLight;
  target.hideStatusBar = source.hideStatusBar;
  target.hideNavigationBar = source.hideNavigationBar;
  target.paddingDisplayCutouts = source.paddingDisplayCutouts;
  target.titleBarMode = source.titleBarMode;
  target.readMenuBlurAlpha = source.readMenuBlurAlpha;
  target.readBodyToLh = source.readBodyToLh;
  target.defaultSourceChangeAll = source.defaultSourceChangeAll;
  target.textFullJustify = source.textFullJustify;
  target.textBottomJustify = source.textBottomJustify;
  target.adaptSpecialStyle = source.adaptSpecialStyle;
  target.useZhLayout = source.useZhLayout;
  target.eyeProtection = source.eyeProtection;
  target.showBrightnessView = source.showBrightnessView;
  target.brightnessVwPos = source.brightnessVwPos;
  target.brightnessAuto = source.brightnessAuto;
  target.useUnderline = source.useUnderline;
  target.readSliderMode = source.readSliderMode;
  target.doubleHorizontalPage = source.doubleHorizontalPage;
  target.progressBarBehavior = source.progressBarBehavior;
  target.mouseWheelPage = source.mouseWheelPage;
  target.volumeKeyPage = source.volumeKeyPage;
  target.volumeKeyPageOnPlay = source.volumeKeyPageOnPlay;
  target.keyPageOnLongPress = source.keyPageOnLongPress;
  target.pageTouchSlop = source.pageTouchSlop;
  target.sliderVibrator = source.sliderVibrator;
  target.useNewTocSheet = source.useNewTocSheet;
  target.maxLengthWithNoToc = source.maxLengthWithNoToc;
  target.selectVibrator = source.selectVibrator;
  target.autoChangeSource = source.autoChangeSource;
  target.autoSuggestDayNight = source.autoSuggestDayNight;
  target.readingAnchorEnabled = source.readingAnchorEnabled;
  target.readAloudDetachReminderEnabled = source.readAloudDetachReminderEnabled;
  target.selectText = source.selectText;
  target.noAnimScrollPage = source.noAnimScrollPage;
  target.clickImgWay = source.clickImgWay;
  target.optimizeRender = source.optimizeRender;
  target.disableReturnKey = source.disableReturnKey;
  target.expandTextMenu = source.expandTextMenu;
  target.showSelectMenuIcon = source.showSelectMenuIcon;
  target.showReadTitleAddition = source.showReadTitleAddition;
  target.autoReadSpeed = source.autoReadSpeed;
  target.prevKeys = source.prevKeys;
  target.nextKeys = source.nextKeys;
  target.showMenuIcon = source.showMenuIcon;
  target.activeSheet = source.activeSheet;
}

/**
 * 逐字段深拷贝 `ReadSettings`。
 *
 * ArkTS 禁对象展开（`arkts-no-spread`）也没有 `Object.assign`（`arkts-limited-stdlib`），
 * 所以只能像 `lib/WebDavConfig.ets:57 cloneWebDavSettings` 那样逐字段显式复制。
 */
export function cloneReadSettings(source: ReadSettings): ReadSettings {
  const next: ReadSettings = {
    screenOrientation: source.screenOrientation,
    keepLight: source.keepLight,
    hideStatusBar: source.hideStatusBar,
    hideNavigationBar: source.hideNavigationBar,
    paddingDisplayCutouts: source.paddingDisplayCutouts,
    titleBarMode: source.titleBarMode,
    menuAlpha: source.menuAlpha,
    readBodyToLh: source.readBodyToLh,
    defaultSourceChangeAll: source.defaultSourceChangeAll,
    textFullJustify: source.textFullJustify,
    textBottomJustify: source.textBottomJustify,
    adaptSpecialStyle: source.adaptSpecialStyle,
    useZhLayout: source.useZhLayout,
    showBrightnessView: source.showBrightnessView,
    brightnessVwPos: source.brightnessVwPos,
    readBrightness: source.readBrightness,
    brightnessAuto: source.brightnessAuto,
    useUnderline: source.useUnderline,
    readSliderMode: source.readSliderMode,
    doubleHorizontalPage: source.doubleHorizontalPage,
    progressBarBehavior: source.progressBarBehavior,
    mouseWheelPage: source.mouseWheelPage,
    volumeKeyPage: source.volumeKeyPage,
    volumeKeyPageOnPlay: source.volumeKeyPageOnPlay,
    keyPageOnLongPress: source.keyPageOnLongPress,
    swipeToAddBookmark: source.swipeToAddBookmark,
    bookmarkBadgeImage: source.bookmarkBadgeImage,
    bookmarkBadgeSize: source.bookmarkBadgeSize,
    pageTouchSlop: source.pageTouchSlop,
    sliderVibrator: source.sliderVibrator,
    useNewTocSheet: source.useNewTocSheet,
    maxLengthWithNoToc: source.maxLengthWithNoToc,
    themeGridColumns: source.themeGridColumns,
    selectVibrator: source.selectVibrator,
    autoChangeSource: source.autoChangeSource,
    autoSuggestDayNight: source.autoSuggestDayNight,
    readingAnchorEnabled: source.readingAnchorEnabled,
    readAloudDetachReminderEnabled: source.readAloudDetachReminderEnabled,
    selectText: source.selectText,
    noAnimScrollPage: source.noAnimScrollPage,
    clickImgWay: source.clickImgWay,
    optimizeRender: source.optimizeRender,
    disableReturnKey: source.disableReturnKey,
    expandTextMenu: source.expandTextMenu,
    showSelectMenuIcon: source.showSelectMenuIcon,
    textSelectMenuConfig: source.textSelectMenuConfig,
    lastMarkingStyle: source.lastMarkingStyle,
    showReadTitleAddition: source.showReadTitleAddition,
    autoReadSpeed: source.autoReadSpeed,
    systemTypefaces: source.systemTypefaces,
    preDownloadNum: source.preDownloadNum,
    preDownloadNumPrev: source.preDownloadNumPrev,
    prevKeys: source.prevKeys,
    nextKeys: source.nextKeys,
    tocUiUseReplace: source.tocUiUseReplace,
    tocCountWords: source.tocCountWords,
    readUrlInBrowser: source.readUrlInBrowser,
    readStyleSelect: source.readStyleSelect,
    comicStyleSelect: source.comicStyleSelect,
    shareLayout: source.shareLayout,
    readBarStyleFollowPage: source.readBarStyleFollowPage,
    readBarStyle: source.readBarStyle,
    clickActionTL: source.clickActionTL,
    clickActionTC: source.clickActionTC,
    clickActionTR: source.clickActionTR,
    clickActionML: source.clickActionML,
    clickActionMC: source.clickActionMC,
    clickActionMR: source.clickActionMR,
    clickActionBL: source.clickActionBL,
    clickActionBC: source.clickActionBC,
    clickActionBR: source.clickActionBR,
    fontFolder: source.fontFolder,
    readMenuBgColor: source.readMenuBgColor,
    readMenuAccentColor: source.readMenuAccentColor,
    readMenuContainerColor: source.readMenuContainerColor,
    readMenuBgColorNight: source.readMenuBgColorNight,
    readMenuAccentColorNight: source.readMenuAccentColorNight,
    readMenuContainerColorNight: source.readMenuContainerColorNight,
    readMenuTextColor: source.readMenuTextColor,
    readMenuTextColorNight: source.readMenuTextColorNight,
    readMenuColorMode: source.readMenuColorMode,
    readMenuIconShowText: source.readMenuIconShowText,
    readMenuIconStyle: source.readMenuIconStyle,
    titleBarIconStyle: source.titleBarIconStyle,
    readMenuIconItemsPerRow: source.readMenuIconItemsPerRow,
    readMenuIconRowCount: source.readMenuIconRowCount,
    readMenuBottomCornerRadius: source.readMenuBottomCornerRadius,
    readMenuFloatingBottomBar: source.readMenuFloatingBottomBar,
    readMenuTopBarBlurMode: source.readMenuTopBarBlurMode,
    readMenuBottomBarBlurMode: source.readMenuBottomBarBlurMode,
    readMenuTopBarLiquidGlassButtons: source.readMenuTopBarLiquidGlassButtons,
    readMenuTopBarMergeButtons: source.readMenuTopBarMergeButtons,
    readMenuTopBarTitleCapsule: source.readMenuTopBarTitleCapsule,
    readMenuBottomBarLiquidGlassButtons: source.readMenuBottomBarLiquidGlassButtons,
    readMenuFloatingIconLiquidGlass: source.readMenuFloatingIconLiquidGlass,
    readMenuTopBarBlurStyle: source.readMenuTopBarBlurStyle,
    readMenuBottomBarBlurStyle: source.readMenuBottomBarBlurStyle,
    readMenuBlurRadius: source.readMenuBlurRadius,
    readMenuBlurAlpha: source.readMenuBlurAlpha,
    readMenuBlurColor: source.readMenuBlurColor,
    readMenuBlurColorNight: source.readMenuBlurColorNight,
    readMenuPaletteStyle: source.readMenuPaletteStyle,
    readMenuLensRadius: source.readMenuLensRadius,
    readMenuBorderWidth: source.readMenuBorderWidth,
    readMenuBorderColor: source.readMenuBorderColor,
    readMenuBorderColorNight: source.readMenuBorderColorNight,
    readMenuCustomIcons: source.readMenuCustomIcons,
    titleBarCustomIcons: source.titleBarCustomIcons,
    titleBarIconPosition: source.titleBarIconPosition,
    showTitleBarIcons: source.showTitleBarIcons,
    chineseConverterType: source.chineseConverterType,
    showMenuIcon: source.showMenuIcon,
    titleBarCompact: source.titleBarCompact,
    moreActionsConfig: source.moreActionsConfig,
  };
  return next;
}

/**
 * 逐字段深拷贝 `ThemeSettings`。
 *
 * ArkTS 禁对象展开（`arkts-no-spread`）也没有 `Object.assign`（`arkts-limited-stdlib`），
 * 所以只能像 `lib/WebDavConfig.ets:57 cloneWebDavSettings` 那样逐字段显式复制。
 */
export function cloneThemeSettings(source: ThemeSettings): ThemeSettings {
  const next: ThemeSettings = {
    appTheme: source.appTheme,
    useMiuixMonet: source.useMiuixMonet,
    isPureBlack: source.isPureBlack,
    paletteStyle: source.paletteStyle,
    materialVersion: source.materialVersion,
    customContrast: source.customContrast,
    customMode: source.customMode,
    appFontPath: source.appFontPath,
    customPrimary: source.customPrimary,
    customNightPrimary: source.customNightPrimary,
    enableDeepPersonalization: source.enableDeepPersonalization,
    themeColor: source.themeColor,
    secondaryThemeColor: source.secondaryThemeColor,
    primaryTextColor: source.primaryTextColor,
    secondaryTextColor: source.secondaryTextColor,
    themeBackgroundColor: source.themeBackgroundColor,
    labelContainerColor: source.labelContainerColor,
    themeColorNight: source.themeColorNight,
    secondaryThemeColorNight: source.secondaryThemeColorNight,
    primaryTextColorNight: source.primaryTextColorNight,
    secondaryTextColorNight: source.secondaryTextColorNight,
    themeBackgroundColorNight: source.themeBackgroundColorNight,
    labelContainerColorNight: source.labelContainerColorNight,
    containerOpacity: source.containerOpacity,
    overrideBaseCardCornerRadius: source.overrideBaseCardCornerRadius,
    baseCardCornerRadius: source.baseCardCornerRadius,
    overrideBaseCardBorder: source.overrideBaseCardBorder,
    baseCardBorderWidth: source.baseCardBorderWidth,
    baseCardBorderColor: source.baseCardBorderColor,
    baseCardBorderColorNight: source.baseCardBorderColorNight,
    disableSplicedColumnGroupCornerRadius: source.disableSplicedColumnGroupCornerRadius,
    topBarOpacity: source.topBarOpacity,
    bottomBarOpacity: source.bottomBarOpacity,
    enableBlur: source.enableBlur,
    enableProgressiveBlur: source.enableProgressiveBlur,
    topBarBlurRadius: source.topBarBlurRadius,
    bottomBarBlurRadius: source.bottomBarBlurRadius,
    topBarBlurAlpha: source.topBarBlurAlpha,
    bottomBarBlurAlpha: source.bottomBarBlurAlpha,
    bottomBarLensRadius: source.bottomBarLensRadius,
    useFlexibleTopAppBar: source.useFlexibleTopAppBar,
    topBarButtonStyle: source.topBarButtonStyle,
    mergeTopBarActions: source.mergeTopBarActions,
    bookInfoFollowCoverColor: source.bookInfoFollowCoverColor,
    bookInfoNetworkCoverBackground: source.bookInfoNetworkCoverBackground,
    bookInfoDefaultCoverBackground: source.bookInfoDefaultCoverBackground,
    bookInfoAuthorSearchFallback: source.bookInfoAuthorSearchFallback,
    bookInfoInputColor: source.bookInfoInputColor,
    backgroundImageLight: source.backgroundImageLight,
    backgroundImageDark: source.backgroundImageDark,
    backgroundImageBlurring: source.backgroundImageBlurring,
    backgroundImageDarkBlurring: source.backgroundImageDarkBlurring,
    largeContainerBackgroundImageLight: source.largeContainerBackgroundImageLight,
    largeContainerBackgroundImageDark: source.largeContainerBackgroundImageDark,
    itemBackgroundImageLight: source.itemBackgroundImageLight,
    itemBackgroundImageDark: source.itemBackgroundImageDark,
    enableContainerBackgroundImage: source.enableContainerBackgroundImage,
    appColumnBackgroundOpacity: source.appColumnBackgroundOpacity,
    glassCardBackgroundOpacity: source.glassCardBackgroundOpacity,
    enableItemDivider: source.enableItemDivider,
    itemDividerWidth: source.itemDividerWidth,
    itemDividerLength: source.itemDividerLength,
    itemDividerColor: source.itemDividerColor,
    eyeProtectionEnabled: source.eyeProtectionEnabled,
    colorTemperature: source.colorTemperature,
    eyeProtectionAutoNight: source.eyeProtectionAutoNight,
    eyeProtectionSchedule: source.eyeProtectionSchedule,
    eyeProtectionStartTime: source.eyeProtectionStartTime,
    eyeProtectionEndTime: source.eyeProtectionEndTime,
    showRefactorTip: source.showRefactorTip,
    enableCustomTagColors: source.enableCustomTagColors,
    customTagColorsJson: source.customTagColorsJson,
  };
  return next;
}