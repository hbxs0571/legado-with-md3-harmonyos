/**
 * 自定义主题（深度个性化）契约。
 *
 * 上游 `ui/config/customTheme/CustomThemeContract.kt`（62 行）逐条对齐。
 * 字段与 `domain/model/settings/ThemeSettings.ets` 的同名项一一对应，
 * 这里只承载页面状态，不重复定义设置模型。
 */

/** 上游 `CustomThemeContract.kt:34-47 CustomThemeColorSlot`（12 个色槽）。 */
export enum CustomThemeColorSlot {
  Primary = 0,
  Secondary = 1,
  PrimaryText = 2,
  SecondaryText = 3,
  Background = 4,
  LabelContainer = 5,
  PrimaryNight = 6,
  SecondaryNight = 7,
  PrimaryTextNight = 8,
  SecondaryTextNight = 9,
  BackgroundNight = 10,
  LabelContainerNight = 11
}

/** 上游 `CustomThemePicker`（3 支）。 */
export type CustomThemePickerKind = 'DeepColor' | 'DaySeed' | 'NightSeed';

export interface CustomThemePicker {
  kind: CustomThemePickerKind;
  /** `DeepColor` 用这个槽位；另两支为 `CustomThemeColorSlot.Primary`（占位）。 */
  slot: CustomThemeColorSlot;
}

export function customThemePickerDeepColor(slot: CustomThemeColorSlot): CustomThemePicker {
  return { kind: 'DeepColor', slot: slot };
}

export function customThemePickerDaySeed(): CustomThemePicker {
  return { kind: 'DaySeed', slot: CustomThemeColorSlot.Primary };
}

export function customThemePickerNightSeed(): CustomThemePicker {
  return { kind: 'NightSeed', slot: CustomThemeColorSlot.Primary };
}

/** 上游 `CustomThemeContract.kt:5-26 CustomThemeUiState`（19 字段）。 */
export interface CustomThemeUiState {
  enableDeepPersonalization: boolean;
  themeColor: number;
  secondaryThemeColor: number;
  primaryTextColor: number;
  secondaryTextColor: number;
  themeBackgroundColor: number;
  labelContainerColor: number;
  themeColorNight: number;
  secondaryThemeColorNight: number;
  primaryTextColorNight: number;
  secondaryTextColorNight: number;
  themeBackgroundColorNight: number;
  labelContainerColorNight: number;
  primarySeedColor: number;
  nightPrimarySeedColor: number;
  paletteStyle: string;
  customContrast: string;
  materialVersion: string;
  activePicker: CustomThemePicker | undefined;
}

export function emptyCustomThemeUiState(): CustomThemeUiState {
  return {
    enableDeepPersonalization: false,
    themeColor: 0,
    secondaryThemeColor: 0,
    primaryTextColor: 0,
    secondaryTextColor: 0,
    themeBackgroundColor: 0,
    labelContainerColor: 0,
    themeColorNight: 0,
    secondaryThemeColorNight: 0,
    primaryTextColorNight: 0,
    secondaryTextColorNight: 0,
    themeBackgroundColorNight: 0,
    labelContainerColorNight: 0,
    primarySeedColor: 0,
    nightPrimarySeedColor: 0,
    paletteStyle: 'tonalSpot',
    customContrast: 'Default',
    materialVersion: 'material3',
    activePicker: undefined
  };
}

/** 上游 `CustomThemeIntent`（7 支）。 */
export type CustomThemeIntentKind =
  'DeepPersonalizationChanged' | 'PaletteStyleChanged' | 'CustomContrastChanged' |
  'MaterialVersionChanged' | 'OpenPicker' | 'DismissPicker' | 'ColorSelected';

export interface CustomThemeIntent {
  kind: CustomThemeIntentKind;
  textValue: string;
  boolValue: boolean;
  /** 颜色值是 32 位整数，用 number 槽位。 */
  numberValue: number;
  picker: CustomThemePicker | undefined;
}

function customThemeIntent(kind: CustomThemeIntentKind): CustomThemeIntent {
  return { kind: kind, textValue: '', boolValue: false, numberValue: 0, picker: undefined };
}

export function customThemeIntentDeepPersonalizationChanged(value: boolean): CustomThemeIntent {
  const it = customThemeIntent('DeepPersonalizationChanged');
  it.boolValue = value;
  return it;
}

export function customThemeIntentPaletteStyleChanged(value: string): CustomThemeIntent {
  const it = customThemeIntent('PaletteStyleChanged');
  it.textValue = value;
  return it;
}

export function customThemeIntentCustomContrastChanged(value: string): CustomThemeIntent {
  const it = customThemeIntent('CustomContrastChanged');
  it.textValue = value;
  return it;
}

export function customThemeIntentMaterialVersionChanged(value: string): CustomThemeIntent {
  const it = customThemeIntent('MaterialVersionChanged');
  it.textValue = value;
  return it;
}

export function customThemeIntentOpenPicker(picker: CustomThemePicker): CustomThemeIntent {
  const it = customThemeIntent('OpenPicker');
  it.picker = picker;
  return it;
}

export function customThemeIntentDismissPicker(): CustomThemeIntent {
  return customThemeIntent('DismissPicker');
}

export function customThemeIntentColorSelected(value: number): CustomThemeIntent {
  const it = customThemeIntent('ColorSelected');
  it.numberValue = value;
  return it;
}

/** 上游 `CustomThemeEffect`（2 支）。 */
export type CustomThemeEffectKind = 'ApplyLegacyPrimarySeed' | 'SettingsUpdateFailed';

export interface CustomThemeEffect {
  kind: CustomThemeEffectKind;
  message: string;
  /** `ApplyLegacyPrimarySeed` 的颜色值；`SettingsUpdateFailed` 时为 0。 */
  color: number;
}

export function customThemeEffectApplyLegacyPrimarySeed(color: number): CustomThemeEffect {
  return { kind: 'ApplyLegacyPrimarySeed', message: '', color: color };
}

export function customThemeEffectSettingsUpdateFailed(message: string): CustomThemeEffect {
  return { kind: 'SettingsUpdateFailed', message: message, color: 0 };
}

/**
 * 上游 `CustomThemeScreen.kt:216-219 formatColorOption`：`0` 是「未设置」返回 `undefined`，
 * 其余转成 `#AARRGGBB`（大写，含 alpha）。本地界面拿它决定显示色块还是「点击选择」。
 */
export function customThemeColorOption(colorValue: number): string | undefined {
  if (colorValue === 0) {
    return undefined;
  }
  const unsigned = colorValue >>> 0;
  return `#${unsigned.toString(16).toUpperCase().padStart(8, '0')}`;
}

/**
 * 颜色 Int → `#RRGGBB`（忽略 alpha），`0` 给空串。
 *
 * 本地色位编辑面板是 hex 输入框（ArkUI 没有取色环，见 `pages/CustomThemePage.ets` 头注释），
 * 打开面板时要用它把状态里的 Int 还原成输入框初值。与
 * `di/gateway/ThemeSettingsGatewayImpl.ets` 的 `colorToLocal` 同一口径。
 */
export function customThemeColorHex(colorValue: number): string {
  if (colorValue === 0) {
    return '';
  }
  const rgb = colorValue & 0x00FFFFFF;
  return `#${rgb.toString(16).toUpperCase().padStart(6, '0')}`;
}

/**
 * `#RRGGBB` → 颜色 Int（补不透明 alpha）；空串或非法一律给 `0`（= 未设置）。
 *
 * 与 `data/CoverSettingsRepository.ets` 的 `coverColorToAndroidInt` 同一口径，
 * 但非法输入返回 0 而不是纯黑，否则「重置」会把「未设置」写成「显式纯黑」。
 */
export function customThemeColorFromHex(hex: string): number {
  const trimmed = hex.trim().toUpperCase();
  if (!/^#([0-9A-F]{6}|[0-9A-F]{8})$/.test(trimmed)) {
    return 0;
  }
  const body = trimmed.slice(1);
  const rgb = Number.parseInt(body.length === 8 ? body.slice(2) : body, 16);
  if (isNaN(rgb)) {
    return 0;
  }
  return 0xFF000000 | rgb;
}

/**
 * 上游 `CustomThemeScreen.kt:229-269 CustomThemeUiState.colorForPicker`：
 * 色板编辑面板打开时用它取初值，`activePicker` 为空时给 0。
 */
export function customThemeColorForPicker(state: CustomThemeUiState): number {
  const picker = state.activePicker;
  if (picker === undefined) {
    return 0;
  }
  if (picker.kind === 'DaySeed') {
    return state.primarySeedColor;
  }
  if (picker.kind === 'NightSeed') {
    return state.nightPrimarySeedColor;
  }
  switch (picker.slot) {
    case CustomThemeColorSlot.Primary: return state.themeColor;
    case CustomThemeColorSlot.Secondary: return state.secondaryThemeColor;
    case CustomThemeColorSlot.PrimaryText: return state.primaryTextColor;
    case CustomThemeColorSlot.SecondaryText: return state.secondaryTextColor;
    case CustomThemeColorSlot.Background: return state.themeBackgroundColor;
    case CustomThemeColorSlot.LabelContainer: return state.labelContainerColor;
    case CustomThemeColorSlot.PrimaryNight: return state.themeColorNight;
    case CustomThemeColorSlot.SecondaryNight: return state.secondaryThemeColorNight;
    case CustomThemeColorSlot.PrimaryTextNight: return state.primaryTextColorNight;
    case CustomThemeColorSlot.SecondaryTextNight: return state.secondaryTextColorNight;
    case CustomThemeColorSlot.BackgroundNight: return state.themeBackgroundColorNight;
    default: return state.labelContainerColorNight;
  }
}
