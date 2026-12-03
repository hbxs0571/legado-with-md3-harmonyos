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
