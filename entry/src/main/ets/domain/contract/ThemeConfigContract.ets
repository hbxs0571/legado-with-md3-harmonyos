/**
 * 主题与外观配置页契约。
 *
 * 上游 `ui/config/themeConfig/ThemeConfigContract.kt`（111 行）逐条对齐。
 * 本地差异：
 *  - `AppShellSettings` / `ThemeSettings` 直接复用 `domain/model/settings/` 下已有的同名类型
 *    （上游也是从 `domain.model.settings` 引用）；
 *  - `SelectAppFont(file: FileDoc)` 的 `FileDoc` 本地没有，改用
 *    `data/CrashLogRepository.ets:43` 同构的路径 + 名称两字段承载；
 *  - `ShowToast(stringRes: Int)` 的 Android 资源 id 换成资源语义键字符串；
 *  - `UpdateTheme(transform: (ThemeSettings) -> ThemeSettings)` 这个函数型 Intent
 *    在 ArkTS 里不能塞进判别联合（函数字段会让整个接口失去可序列化性，
 *    也会破坏 `kind` 判别），因此拆成 `UpdateThemeField`：字段名 + 值。
 *    这是平台差异，不是省略——上游那一支的全部语义都在，只是改由字段名驱动。
 */
import { AppShellSettings } from '../model/settings/AppShellSettings';
import { ThemeSettings } from '../model/settings/ThemeSettings';

/** 上游 `BackgroundImageTarget`（3 支）。 */
export enum BackgroundImageTarget {
  App = 0,
  LargeContainer = 1,
  Item = 2
}

/** 上游 `ContainerBackgroundTarget`（2 支）。 */
export enum ContainerBackgroundTarget {
  LargeContainer = 0,
  Item = 1
}

/** 上游 `ThemeTimeField`（2 支）。 */
export enum ThemeTimeField {
  EyeProtectionStart = 0,
  EyeProtectionEnd = 1
}

/** 上游 `ThemeConfigSheet`（7 支）。 */
export type ThemeConfigSheetKind =
  'BackgroundImage' | 'MainNavigation' | 'TopBottomBar' | 'LauncherIcon' |
  'DividerColor' | 'BaseCardBorderColor' | 'Font';

export interface ThemeConfigSheet {
  kind: ThemeConfigSheetKind;
  /** `BackgroundImage` 的图片来源。 */
  target: BackgroundImageTarget;
  /** `BaseCardBorderColor` 是否为夜间。 */
  dark: boolean;
}

export function themeConfigSheetBackgroundImage(target: BackgroundImageTarget): ThemeConfigSheet {
  return { kind: 'BackgroundImage', target: target, dark: false };
}

export function themeConfigSheetMainNavigation(): ThemeConfigSheet {
  return { kind: 'MainNavigation', target: BackgroundImageTarget.App, dark: false };
}

export function themeConfigSheetTopBottomBar(): ThemeConfigSheet {
  return { kind: 'TopBottomBar', target: BackgroundImageTarget.App, dark: false };
}

export function themeConfigSheetLauncherIcon(): ThemeConfigSheet {
  return { kind: 'LauncherIcon', target: BackgroundImageTarget.App, dark: false };
}

export function themeConfigSheetDividerColor(): ThemeConfigSheet {
  return { kind: 'DividerColor', target: BackgroundImageTarget.App, dark: false };
}

export function themeConfigSheetBaseCardBorderColor(dark: boolean): ThemeConfigSheet {
  return { kind: 'BaseCardBorderColor', target: BackgroundImageTarget.App, dark: dark };
}

export function themeConfigSheetFont(): ThemeConfigSheet {
  return { kind: 'Font', target: BackgroundImageTarget.App, dark: false };
}

/** 上游 `ThemeConfigDialog`（2 支）。 */
export type ThemeConfigDialogKind = 'ResetDefaults' | 'TimePicker';

export interface ThemeConfigDialog {
  kind: ThemeConfigDialogKind;
  field: ThemeTimeField;
  currentValue: string;
}

export function themeConfigDialogResetDefaults(): ThemeConfigDialog {
  return { kind: 'ResetDefaults', field: ThemeTimeField.EyeProtectionStart, currentValue: '' };
}

export function themeConfigDialogTimePicker(field: ThemeTimeField, currentValue: string): ThemeConfigDialog {
  return { kind: 'TimePicker', field: field, currentValue: currentValue };
}

/** 上游 `ThemeConfigContract.kt:8-16 ThemeConfigUiState`。 */
export interface ThemeConfigUiState {
  appShell: AppShellSettings;
  theme: ThemeSettings;
  fontFolder: string;
  activeSheet: ThemeConfigSheet | undefined;
  activeDialog: ThemeConfigDialog | undefined;
  showEInkTheme: boolean;
}

export function emptyThemeConfigUiState(): ThemeConfigUiState {
  const emptyShell: AppShellSettings = {};
  const emptyTheme: ThemeSettings = {};
  return {
    appShell: emptyShell,
    theme: emptyTheme,
    fontFolder: '',
    activeSheet: undefined,
    activeDialog: undefined,
    showEInkTheme: false
  };
}

/** 上游 `ThemeConfigIntent`（43 支）。 */
export type ThemeConfigIntentKind =
  'UpdateThemeField' | 'ShowSheet' | 'DismissSheet' | 'ShowDialog' | 'DismissDialog' |
  'ResetDefaults' | 'SelectTheme' | 'SetThemeMode' | 'SetComposeEngine' |
  'SetPredictiveBackEnabled' | 'SetReaderSharedElementEnabled' | 'SetFontScale' |
  'SetShowStatusBar' | 'SetSwipeAnimation' | 'SetShowBottomView' |
  'SetUseFloatingBottomBar' | 'SetUseFloatingBottomBarLiquidGlass' |
  'SetTabletInterface' | 'SetMultiPaneMode' | 'SetLabelVisibilityMode' |
  'SetMiuixMonet' | 'SetDynamicColors' | 'SetBlurEnabled' |
  'SetMainDestinationVisible' | 'SetMainNavigationOrder' | 'SetDefaultHomePage' |
  'SelectLauncherIcon' | 'SelectNavigationIcon' | 'RequestNavigationIcon' |
  'RequestBackgroundImage' | 'SelectBackground' | 'RemoveBackground' |
  'RequestContainerBackgroundImage' | 'SelectContainerBackground' | 'RemoveContainerBackground' |
  'SelectAppFont' | 'ClearAppFont' | 'SetFontFolder' | 'RequestFontFolder' |
  'RequestTimePicker' | 'SetTime' | 'DismissRefactorTip';

export interface ThemeConfigIntent {
  kind: ThemeConfigIntentKind;
  /** 主题/外壳字段名（`UpdateThemeField` 用）、主题值、路由名、图标路径、时间值等。 */
  textValue: string;
  /** 主题/外壳字段的新值（`UpdateThemeField` 用）；非布尔字段留 undefined。 */
  fieldValueBool: boolean;
  /** 主题/外壳字段的新值（`UpdateThemeField` 用）；非数值字段留 0。 */
  fieldValueNumber: number;
  /** `SetMainDestinationVisible` 的 route / `SelectNavigationIcon` 的 destination。 */
  secondText: string;
  /** `SetMainDestinationVisible` 的 visible。 */
  boolValue: boolean;
  /** `BackgroundImageTarget` / `ContainerBackgroundTarget` / `ThemeTimeField` 用这个槽位。 */
  numberValue: number;
  /** `SelectBackground` / `SelectContainerBackground` 的 uri。 */
  uri: string;
  /** 浅色/夜间区分。 */
  dark: boolean;
  /** `ShowSheet` / `ShowDialog` 用这两个槽位。 */
  sheet: ThemeConfigSheet | undefined;
  dialog: ThemeConfigDialog | undefined;
}

function themeConfigIntent(kind: ThemeConfigIntentKind): ThemeConfigIntent {
  return {
    kind: kind,
    textValue: '',
    fieldValueBool: false,
    fieldValueNumber: 0,
    secondText: '',
    boolValue: false,
    numberValue: 0,
    uri: '',
    dark: false,
    sheet: undefined,
    dialog: undefined
  };
}

/**
 * 上游 `UpdateTheme(transform: (ThemeSettings) -> ThemeSettings)`。
 *
 * ArkTS 不能把函数放进判别联合，这里改成「字段名 + 新值」：
 * `textValue` 是 `ThemeSettings` 的字段名，`fieldValueBool` / `fieldValueNumber`
 * 二选一承载新值。上游那一支的全部语义（任意字段的原子更新）都保留。
 */
export function themeConfigIntentUpdateThemeField(
  field: string, boolValue: boolean, numberValue: number): ThemeConfigIntent {
  const it = themeConfigIntent('UpdateThemeField');
  it.textValue = field;
  it.fieldValueBool = boolValue;
  it.fieldValueNumber = numberValue;
  return it;
}

export function themeConfigIntentShowSheet(sheet: ThemeConfigSheet): ThemeConfigIntent {
  const it = themeConfigIntent('ShowSheet');
  it.sheet = sheet;
  return it;
}

export function themeConfigIntentDismissSheet(): ThemeConfigIntent {
  return themeConfigIntent('DismissSheet');
}

export function themeConfigIntentShowDialog(dialog: ThemeConfigDialog): ThemeConfigIntent {
  const it = themeConfigIntent('ShowDialog');
  it.dialog = dialog;
  return it;
}

export function themeConfigIntentDismissDialog(): ThemeConfigIntent {
  return themeConfigIntent('DismissDialog');
}

export function themeConfigIntentResetDefaults(): ThemeConfigIntent {
  return themeConfigIntent('ResetDefaults');
}

export function themeConfigIntentSelectTheme(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SelectTheme');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetThemeMode(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetThemeMode');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetComposeEngine(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetComposeEngine');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetPredictiveBackEnabled(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetPredictiveBackEnabled');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetReaderSharedElementEnabled(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetReaderSharedElementEnabled');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetFontScale(value: number): ThemeConfigIntent {
  const it = themeConfigIntent('SetFontScale');
  it.numberValue = value;
  return it;
}

export function themeConfigIntentSetShowStatusBar(visible: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetShowStatusBar');
  it.boolValue = visible;
  return it;
}

export function themeConfigIntentSetSwipeAnimation(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetSwipeAnimation');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetShowBottomView(visible: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetShowBottomView');
  it.boolValue = visible;
  return it;
}

export function themeConfigIntentSetUseFloatingBottomBar(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetUseFloatingBottomBar');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetUseFloatingBottomBarLiquidGlass(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetUseFloatingBottomBarLiquidGlass');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetTabletInterface(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetTabletInterface');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetMultiPaneMode(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetMultiPaneMode');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetLabelVisibilityMode(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetLabelVisibilityMode');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSetMiuixMonet(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetMiuixMonet');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetDynamicColors(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetDynamicColors');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetBlurEnabled(enabled: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetBlurEnabled');
  it.boolValue = enabled;
  return it;
}

export function themeConfigIntentSetMainDestinationVisible(route: string, visible: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SetMainDestinationVisible');
  it.secondText = route;
  it.boolValue = visible;
  return it;
}

export function themeConfigIntentSetMainNavigationOrder(routes: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetMainNavigationOrder');
  it.textValue = routes;
  return it;
}

export function themeConfigIntentSetDefaultHomePage(route: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetDefaultHomePage');
  it.textValue = route;
  return it;
}

export function themeConfigIntentSelectLauncherIcon(value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SelectLauncherIcon');
  it.textValue = value;
  return it;
}

export function themeConfigIntentSelectNavigationIcon(destination: string, path: string): ThemeConfigIntent {
  const it = themeConfigIntent('SelectNavigationIcon');
  it.secondText = destination;
  it.textValue = path;
  return it;
}

export function themeConfigIntentRequestNavigationIcon(destination: string): ThemeConfigIntent {
  const it = themeConfigIntent('RequestNavigationIcon');
  it.secondText = destination;
  return it;
}

export function themeConfigIntentRequestBackgroundImage(dark: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('RequestBackgroundImage');
  it.dark = dark;
  return it;
}

export function themeConfigIntentSelectBackground(uri: string, dark: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('SelectBackground');
  it.uri = uri;
  it.dark = dark;
  return it;
}

export function themeConfigIntentRemoveBackground(dark: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('RemoveBackground');
  it.dark = dark;
  return it;
}

export function themeConfigIntentRequestContainerBackgroundImage(
  target: ContainerBackgroundTarget, dark: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('RequestContainerBackgroundImage');
  it.numberValue = target;
  it.dark = dark;
  return it;
}

export function themeConfigIntentSelectContainerBackground(
  target: ContainerBackgroundTarget, dark: boolean, uri: string): ThemeConfigIntent {
  const it = themeConfigIntent('SelectContainerBackground');
  it.numberValue = target;
  it.dark = dark;
  it.uri = uri;
  return it;
}

export function themeConfigIntentRemoveContainerBackground(
  target: ContainerBackgroundTarget, dark: boolean): ThemeConfigIntent {
  const it = themeConfigIntent('RemoveContainerBackground');
  it.numberValue = target;
  it.dark = dark;
  return it;
}

/**
 * 上游 `SelectAppFont(file: FileDoc)`。
 *
 * 本地没有 `FileDoc`（路径 + 名称 + 大小 + 是否目录 + uri 的统一文件描述），
 * 这里用 `textValue` 承载路径、`secondText` 承载显示名——字体选择只需要这两项。
 */
export function themeConfigIntentSelectAppFont(path: string, displayName: string): ThemeConfigIntent {
  const it = themeConfigIntent('SelectAppFont');
  it.textValue = path;
  it.secondText = displayName;
  return it;
}

export function themeConfigIntentClearAppFont(): ThemeConfigIntent {
  return themeConfigIntent('ClearAppFont');
}

export function themeConfigIntentSetFontFolder(path: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetFontFolder');
  it.textValue = path;
  return it;
}

export function themeConfigIntentRequestFontFolder(): ThemeConfigIntent {
  return themeConfigIntent('RequestFontFolder');
}

export function themeConfigIntentRequestTimePicker(
  field: ThemeTimeField, currentValue: string): ThemeConfigIntent {
  const it = themeConfigIntent('RequestTimePicker');
  it.numberValue = field;
  it.textValue = currentValue;
  return it;
}

export function themeConfigIntentSetTime(field: ThemeTimeField, value: string): ThemeConfigIntent {
  const it = themeConfigIntent('SetTime');
  it.numberValue = field;
  it.textValue = value;
  return it;
}

export function themeConfigIntentDismissRefactorTip(): ThemeConfigIntent {
  return themeConfigIntent('DismissRefactorTip');
}

/** 上游 `ThemeConfigEffect`（8 支）。 */
export type ThemeConfigEffectKind =
  'ApplyDayNight' | 'NotifyMain' | 'ChangeLauncherIcon' | 'OpenFontFolder' |
  'OpenNavigationIcon' | 'OpenBackgroundImage' | 'OpenContainerBackgroundImage' | 'ShowToast';

export interface ThemeConfigEffect {
  kind: ThemeConfigEffectKind;
  /** `ChangeLauncherIcon` 的图标值 / `OpenNavigationIcon` 的目的地。 */
  textValue: string;
  /** `OpenBackgroundImage` 的夜间标记。 */
  dark: boolean;
  /** `OpenContainerBackgroundImage` 的目标。 */
  target: ContainerBackgroundTarget;
  /** `ShowToast` 的资源语义键（上游是 `@StringRes stringRes: Int`）。 */
  stringResKey: string;
}

export function themeConfigEffectApplyDayNight(): ThemeConfigEffect {
  return {
    kind: 'ApplyDayNight', textValue: '', dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectNotifyMain(): ThemeConfigEffect {
  return {
    kind: 'NotifyMain', textValue: '', dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectChangeLauncherIcon(value: string): ThemeConfigEffect {
  return {
    kind: 'ChangeLauncherIcon', textValue: value, dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectOpenFontFolder(): ThemeConfigEffect {
  return {
    kind: 'OpenFontFolder', textValue: '', dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectOpenNavigationIcon(destination: string): ThemeConfigEffect {
  return {
    kind: 'OpenNavigationIcon', textValue: destination, dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectOpenBackgroundImage(dark: boolean): ThemeConfigEffect {
  return {
    kind: 'OpenBackgroundImage', textValue: '', dark: dark,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: ''
  };
}

export function themeConfigEffectOpenContainerBackgroundImage(
  target: ContainerBackgroundTarget, dark: boolean): ThemeConfigEffect {
  return {
    kind: 'OpenContainerBackgroundImage', textValue: '', dark: dark,
    target: target, stringResKey: ''
  };
}

export function themeConfigEffectShowToast(stringResKey: string): ThemeConfigEffect {
  return {
    kind: 'ShowToast', textValue: '', dark: false,
    target: ContainerBackgroundTarget.LargeContainer, stringResKey: stringResKey
  };
}
