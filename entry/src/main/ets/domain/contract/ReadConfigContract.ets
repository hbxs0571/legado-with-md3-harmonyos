/**
 * 阅读设置页契约。
 *
 * 上游 `ui/config/readConfig/ReadConfigContract.kt`（118 行）逐条对齐。
 *
 * 本地差异（都不是省略，逐条说明）：
 *  - `EyeProtectionUiState` 上游定义在 `ui/book/read/ReadBookContract.kt:424-434`，
 *    由本文件 import。ArkTS 是名义类型，同一形态的接口写两遍不能互赋，
 *    所以只能有一份定义。这里把它放在本文件内导出（护眼设置本身属于阅读设置页的
 *    一部分），`ReadBookContract.ets` 反过来从本文件 import——与上游的 import 方向相反，
 *    但类型只有一个、字段与默认值逐项一致。
 *  - 上游 `data object` 型 Intent 在本地统一成 `kind` 判别 + 工厂函数
 *    （与其余 40 余份契约同一写法，便于 ViewModel 里 `switch (intent.kind)`）。
 *
 * 上游两处**状态字段没有对应的 Intent**，这里如实照抄，不擅自补：
 *  - `brightnessAuto`（上游 :24，默认 true）
 *  - `expandTextMenu`（上游 :47，默认 false）
 *  - `showSelectMenuIcon`（上游 :48，默认 true）
 *  - `autoReadSpeed`（上游 :50，默认 10）
 * 这四项上游由别的入口（阅读界面内的快捷菜单）改写，本页只读展示。
 * 补齐它们会变成「多做了上游没有的控件」，故不加。
 */

/**
 * 护眼模式设置，来源是 ThemeSettings，与外观设置共用同一份值。
 *
 * 逐项对齐上游 `ui/book/read/ReadBookContract.kt:424-434`。
 */
export interface EyeProtectionUiState {
  enabled: boolean;
  intensity: number;
  autoNight: boolean;
  schedule: boolean;
  startTime: string;
  endTime: string;
}

/** 上游 `EyeProtectionUiState()` 的默认值：全关、强度 50、22:00-07:00。 */
export function eyeProtectionUiStateDefault(): EyeProtectionUiState {
  return {
    enabled: false,
    intensity: 50,
    autoNight: false,
    schedule: false,
    startTime: '22:00',
    endTime: '07:00'
  };
}

/** 上游 `EyeProtectionUiState.configured`：开启或自动夜间任一成立即算已配置。 */
export function eyeProtectionConfigured(state: EyeProtectionUiState): boolean {
  return state.enabled || state.autoNight;
}

/** 上游 `ReadConfigSheet`（3 支）。 */
export type ReadConfigSheetKind = 'PageKeys' | 'ClickActions' | 'EyeProtection';

export interface ReadConfigSheet {
  kind: ReadConfigSheetKind;
}

export function readConfigSheetPageKeys(): ReadConfigSheet {
  return { kind: 'PageKeys' };
}

export function readConfigSheetClickActions(): ReadConfigSheet {
  return { kind: 'ClickActions' };
}

export function readConfigSheetEyeProtection(): ReadConfigSheet {
  return { kind: 'EyeProtection' };
}

/** 上游 `ReadConfigContract.kt:7-55 ReadConfigUiState`，46 个字段逐一照抄。 */
export interface ReadConfigUiState {
  screenOrientation: string;
  keepLight: string;
  hideStatusBar: boolean;
  hideNavigationBar: boolean;
  paddingDisplayCutouts: boolean;
  titleBarMode: string;
  readMenuBlurAlpha: number;
  readBodyToLh: boolean;
  defaultSourceChangeAll: boolean;
  textFullJustify: boolean;
  textBottomJustify: boolean;
  adaptSpecialStyle: boolean;
  useZhLayout: boolean;
  eyeProtection: EyeProtectionUiState;
  showBrightnessView: string;
  brightnessVwPos: string;
  brightnessAuto: boolean;
  useUnderline: boolean;
  readSliderMode: string;
  doubleHorizontalPage: string;
  progressBarBehavior: string;
  mouseWheelPage: boolean;
  volumeKeyPage: boolean;
  volumeKeyPageOnPlay: boolean;
  keyPageOnLongPress: boolean;
  pageTouchSlop: number;
  sliderVibrator: boolean;
  useNewTocSheet: boolean;
  maxLengthWithNoToc: number;
  selectVibrator: boolean;
  autoChangeSource: boolean;
  autoSuggestDayNight: boolean;
  readingAnchorEnabled: boolean;
  readAloudDetachReminderEnabled: boolean;
  selectText: boolean;
  noAnimScrollPage: boolean;
  clickImgWay: string;
  optimizeRender: boolean;
  disableReturnKey: boolean;
  expandTextMenu: boolean;
  showSelectMenuIcon: boolean;
  showReadTitleAddition: boolean;
  autoReadSpeed: number;
  prevKeys: string;
  nextKeys: string;
  showMenuIcon: boolean;
  activeSheet: ReadConfigSheet | undefined;
}

/** 上游 `ReadConfigUiState()` 默认值。 */
export function emptyReadConfigUiState(): ReadConfigUiState {
  return {
    screenOrientation: '0',
    keepLight: '0',
    hideStatusBar: false,
    hideNavigationBar: false,
    paddingDisplayCutouts: false,
    titleBarMode: '1',
    readMenuBlurAlpha: 85,
    readBodyToLh: true,
    defaultSourceChangeAll: true,
    textFullJustify: true,
    textBottomJustify: true,
    adaptSpecialStyle: true,
    useZhLayout: false,
    eyeProtection: eyeProtectionUiStateDefault(),
    showBrightnessView: '0',
    brightnessVwPos: '1',
    brightnessAuto: true,
    useUnderline: false,
    readSliderMode: '0',
    doubleHorizontalPage: '0',
    progressBarBehavior: 'page',
    mouseWheelPage: true,
    volumeKeyPage: true,
    volumeKeyPageOnPlay: true,
    keyPageOnLongPress: false,
    pageTouchSlop: 0,
    sliderVibrator: false,
    useNewTocSheet: true,
    maxLengthWithNoToc: 3000,
    selectVibrator: false,
    autoChangeSource: true,
    autoSuggestDayNight: false,
    readingAnchorEnabled: true,
    readAloudDetachReminderEnabled: false,
    selectText: true,
    noAnimScrollPage: false,
    clickImgWay: '2',
    optimizeRender: false,
    disableReturnKey: false,
    expandTextMenu: false,
    showSelectMenuIcon: true,
    showReadTitleAddition: true,
    autoReadSpeed: 10,
    prevKeys: '',
    nextKeys: '',
    showMenuIcon: false,
    activeSheet: undefined
  };
}

/** 上游 `ReadConfigIntent`（50 支）。 */
export type ReadConfigIntentKind =
  'OpenPageKeys' | 'OpenClickActions' | 'DismissSheet' |
  'ScreenOrientationChanged' | 'KeepLightChanged' | 'HideStatusBarChanged' |
  'HideNavigationBarChanged' | 'PaddingDisplayCutoutsChanged' | 'TitleBarModeChanged' |
  'ReadMenuBlurAlphaChanged' | 'ReadBodyToLhChanged' | 'DefaultSourceChangeAllChanged' |
  'TextFullJustifyChanged' | 'TextBottomJustifyChanged' | 'AdaptSpecialStyleChanged' |
  'UseZhLayoutChanged' | 'OpenEyeProtection' | 'EyeProtectionEnabledChanged' |
  'EyeProtectionIntensityChanged' | 'EyeProtectionAutoNightChanged' |
  'EyeProtectionScheduleChanged' | 'EyeProtectionStartTimeChanged' |
  'EyeProtectionEndTimeChanged' | 'ShowBrightnessViewChanged' | 'BrightnessVwPosChanged' |
  'UseUnderlineChanged' | 'ReadSliderModeChanged' | 'DoubleHorizontalPageChanged' |
  'ProgressBarBehaviorChanged' | 'MouseWheelPageChanged' | 'VolumeKeyPageChanged' |
  'VolumeKeyPageOnPlayChanged' | 'KeyPageOnLongPressChanged' | 'PageTouchSlopChanged' |
  'SliderVibratorChanged' | 'UseNewTocSheetChanged' | 'MaxLengthWithNoTocChanged' |
  'SelectVibratorChanged' | 'AutoChangeSourceChanged' | 'SelectTextChanged' |
  'NoAnimScrollPageChanged' | 'ClickImgWayChanged' | 'OptimizeRenderChanged' |
  'DisableReturnKeyChanged' | 'ShowReadTitleAdditionChanged' | 'ShowMenuIconChanged' |
  'AutoSuggestDayNightChanged' | 'ReadingAnchorChanged' | 'ReadAloudDetachReminderChanged' |
  'PageKeysChanged';

export interface ReadConfigIntent {
  kind: ReadConfigIntentKind;
  /** 字符串型字段的新值。 */
  textValue: string;
  /** 布尔型字段的新值。 */
  boolValue: boolean;
  /** 数值型字段的新值。 */
  numberValue: number;
  /** `PageKeysChanged` 的下一个键。 */
  secondText: string;
}

function readConfigIntent(kind: ReadConfigIntentKind): ReadConfigIntent {
  return { kind: kind, textValue: '', boolValue: false, numberValue: 0, secondText: '' };
}

export function readConfigIntentOpenPageKeys(): ReadConfigIntent {
  return readConfigIntent('OpenPageKeys');
}

export function readConfigIntentOpenClickActions(): ReadConfigIntent {
  return readConfigIntent('OpenClickActions');
}

export function readConfigIntentDismissSheet(): ReadConfigIntent {
  return readConfigIntent('DismissSheet');
}

export function readConfigIntentScreenOrientationChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('ScreenOrientationChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentKeepLightChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('KeepLightChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentHideStatusBarChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('HideStatusBarChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentHideNavigationBarChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('HideNavigationBarChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentPaddingDisplayCutoutsChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('PaddingDisplayCutoutsChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentTitleBarModeChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('TitleBarModeChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentReadMenuBlurAlphaChanged(value: number): ReadConfigIntent {
  const it = readConfigIntent('ReadMenuBlurAlphaChanged');
  it.numberValue = value;
  return it;
}

export function readConfigIntentReadBodyToLhChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('ReadBodyToLhChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentDefaultSourceChangeAllChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('DefaultSourceChangeAllChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentTextFullJustifyChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('TextFullJustifyChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentTextBottomJustifyChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('TextBottomJustifyChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentAdaptSpecialStyleChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('AdaptSpecialStyleChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentUseZhLayoutChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('UseZhLayoutChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentOpenEyeProtection(): ReadConfigIntent {
  return readConfigIntent('OpenEyeProtection');
}

export function readConfigIntentEyeProtectionEnabledChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionEnabledChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentEyeProtectionIntensityChanged(value: number): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionIntensityChanged');
  it.numberValue = value;
  return it;
}

export function readConfigIntentEyeProtectionAutoNightChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionAutoNightChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentEyeProtectionScheduleChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionScheduleChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentEyeProtectionStartTimeChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionStartTimeChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentEyeProtectionEndTimeChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('EyeProtectionEndTimeChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentShowBrightnessViewChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('ShowBrightnessViewChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentBrightnessVwPosChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('BrightnessVwPosChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentUseUnderlineChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('UseUnderlineChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentReadSliderModeChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('ReadSliderModeChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentDoubleHorizontalPageChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('DoubleHorizontalPageChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentProgressBarBehaviorChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('ProgressBarBehaviorChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentMouseWheelPageChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('MouseWheelPageChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentVolumeKeyPageChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('VolumeKeyPageChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentVolumeKeyPageOnPlayChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('VolumeKeyPageOnPlayChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentKeyPageOnLongPressChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('KeyPageOnLongPressChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentPageTouchSlopChanged(value: number): ReadConfigIntent {
  const it = readConfigIntent('PageTouchSlopChanged');
  it.numberValue = value;
  return it;
}

export function readConfigIntentSliderVibratorChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('SliderVibratorChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentUseNewTocSheetChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('UseNewTocSheetChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentMaxLengthWithNoTocChanged(value: number): ReadConfigIntent {
  const it = readConfigIntent('MaxLengthWithNoTocChanged');
  it.numberValue = value;
  return it;
}

export function readConfigIntentSelectVibratorChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('SelectVibratorChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentAutoChangeSourceChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('AutoChangeSourceChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentSelectTextChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('SelectTextChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentNoAnimScrollPageChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('NoAnimScrollPageChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentClickImgWayChanged(value: string): ReadConfigIntent {
  const it = readConfigIntent('ClickImgWayChanged');
  it.textValue = value;
  return it;
}

export function readConfigIntentOptimizeRenderChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('OptimizeRenderChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentDisableReturnKeyChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('DisableReturnKeyChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentShowReadTitleAdditionChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('ShowReadTitleAdditionChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentShowMenuIconChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('ShowMenuIconChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentAutoSuggestDayNightChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('AutoSuggestDayNightChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentReadingAnchorChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('ReadingAnchorChanged');
  it.boolValue = value;
  return it;
}

export function readConfigIntentReadAloudDetachReminderChanged(value: boolean): ReadConfigIntent {
  const it = readConfigIntent('ReadAloudDetachReminderChanged');
  it.boolValue = value;
  return it;
}

/** 上游 `PageKeysChanged(prevKeys, nextKeys)` 一次提交两个键。 */
export function readConfigIntentPageKeysChanged(prevKeys: string, nextKeys: string): ReadConfigIntent {
  const it = readConfigIntent('PageKeysChanged');
  it.textValue = prevKeys;
  it.secondText = nextKeys;
  return it;
}

/** 上游 `ReadConfigEffect`（1 支）。 */
export type ReadConfigEffectKind = 'SettingsUpdateFailed';

export interface ReadConfigEffect {
  kind: ReadConfigEffectKind;
  message: string;
}

export function readConfigEffectSettingsUpdateFailed(message: string): ReadConfigEffect {
  return { kind: 'SettingsUpdateFailed', message: message };
}
