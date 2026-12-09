import { ThemeModeResolver } from './ThemeModeResolver';
import { Strings } from '../../lib/Strings';

/**
 * 主题配色的本地色值表。
 *
 * 对齐上游 `ui/theme/AppThemeMode.kt` 的 14 个取值（`res/values/array_values.xml:30-45` 的 `"0".."13"`
 * 与 `res/values-zh-rCN/arrays.xml:160-175` 的中文名一一对应）：
 *
 *   0 动态取色 / 1 草野 / 2 柠檬 / 3 黑白 / 4 电子书 / 5 晴空 / 6 八月 / 7 新浪潮
 *   8 春 / 9 千禧年 / 10 隐海修会 / 11 乐队 / 12 自定义 / 13 透明
 *
 * 上游每套 colorScheme 有 53 个字段（`ui/theme/colorScheme/*ColorScheme.kt`），本地落 20 个语义色位——
 * 正好覆盖 `resources/{base,dark}/element/color.json` 里的 8 个 `theme_*` 颜色资源，逐条对应关系：
 *
 *   primary             → theme_accent
 *   onSurface           → theme_text_primary
 *   onSurfaceVariant    → theme_text_secondary
 *   outline             → theme_text_tertiary
 *   surface             → theme_surface_primary
 *   surfaceContainerLow → theme_surface_secondary
 *   surfaceContainer    → theme_surface_tertiary
 *   surfaceContainerHigh→ theme_surface_elevated
 *
 * 两处与上游不一致，都写在各自的字段注释里：
 * ① `动态取色`（index 0）在本地回落成上游 `GRColorScheme` 的真值——
 *    ArkUI 没有 Android 12 `dynamicColorScheme` 的等价能力（`ets/api` 下 `dynamicColor|Monet` 零命中），
 *    而上游 `ui/theme/ThemeEngine.kt:100-108` 在无动态取色能力时正是回落 `GRColorScheme`
 *    （`if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return GRColorScheme.getColorScheme(darkTheme)`）。
 *    早期本地把它自造成了「蓝色 primary + 绿色容器」的混搭，导致同屏出现两种不搭的主色系，已按上游改正。
 *    自定义配色另由 A6 承接，见 [深色模式对照表](../../docs/parity/ZIP-THEME.md)。
 * ② `透明`（index 13）上游把容器色留空由背景图透出，本地 8 个色位是实色，
 *    仅取上游 `TransparentColorScheme` 的实色部分。
 */
export interface ThemePaletteColors {
  primary: string;
  onSurface: string;
  onSurfaceVariant: string;
  outline: string;
  surface: string;
  surfaceContainerLow: string;
  surfaceContainer: string;
  surfaceContainerHigh: string;
  surfaceContainerHighest: string;
  /** 错误色。上游 `LegadoColorScheme.error`，全仓引用 63 处。 */
  error: string;
  /** 错误色上的文字。上游 `onError`。 */
  onError: string;
  /** 错误色容器（错误提示底色）。上游 `errorContainer`。 */
  errorContainer: string;
  /** 次级容器（选中态最常用）。上游 `secondaryContainer`，全仓引用 62 处。 */
  secondaryContainer: string;
  /** 次级容器上的文字。上游 `onSecondaryContainer`。 */
  onSecondaryContainer: string;
  /** 主色容器。上游 `primaryContainer`。 */
  primaryContainer: string;
  /** 主色容器上的文字。上游 `onPrimaryContainer`。 */
  onPrimaryContainer: string;
  /** 主色上的文字。上游 `onPrimary`，按钮/tab 选中态的文字用它。 */
  onPrimary: string;
  /** 轮廓变体（分隔线、次要描边）。上游 `outlineVariant`，全仓引用 53 处。 */
  outlineVariant: string;
  /** 最亮的一档 surface。上游 `surfaceBright`，浮层卡片底色用它。 */
  surfaceBright: string;
  /** 遮罩色。上游 `scrim`，弹层背景压暗用它。 */
  scrim: string;
  /** 三级容器。上游 `tertiaryContainer`，调试页「完成」条目底色用它。 */
  tertiaryContainer: string;
  /** 三级容器上的文字。上游 `onTertiaryContainer`，调试页「完成」条目文字用它。 */
  onTertiaryContainer: string;
  /** 错误容器上的文字。上游 `onErrorContainer`，调试页「错误」条目文字用它。 */
  onErrorContainer: string;
  /** 仅用于调色板色块预览（上游 `ThemeColorButton` 的上半圆），不参与全局换肤。 */
  secondary: string;
  /** 仅用于调色板色块预览（上游 `ThemeColorButton` 的下半圆），不参与全局换肤。 */
  tertiary: string;
  /** 页面底色。上游 `background`，`AppScaffold` 顶栏背景基色与场景策略取它，ui 内引用 4 处。 */
  background: string;
  /** 次级表面变体。上游 `surfaceVariant`，书架卡片色兜底与图表底色用它，ui 内引用 16 处。 */
  surfaceVariant: string;
  /** 反色表面。上游 `inverseSurface`，中/小号 Toggle 按钮选中态容器色，ui 内引用 4 处。 */
  inverseSurface: string;
  /** 反色表面上的文字。上游 `inverseOnSurface`，同上选中态文字，ui 内引用 2 处。 */
  inverseOnSurface: string;
}

/** 一套配色 = 序号 + 中文名 + 日间色值 + 夜间色值。 */
export interface ThemePaletteDefinition {
  index: number;
  name: string;
  light: ThemePaletteColors;
  dark: ThemePaletteColors;
}

/** 调色板取值范围，对齐上游 `array_values.xml:30-45` 的 `"0".."13"`。 */
export const THEME_PALETTE_MIN: number = 0;
export const THEME_PALETTE_MAX: number = 13;

/** 本地内置默认配色，= 上游 `GRColorScheme` 的日/夜档真值（`ui/theme/colorScheme/GRColorScheme.kt`）。
 * 上游 `ThemeEngine.kt:100-108` 在「无动态取色能力」时回落这套；ArkUI 没有 `dynamicColorScheme`，
 * 所以本地「动态取色」（index 0）与自定义的兜底都用它。整块与 index 1「草野」相同。
 */
const DEFAULT_LIGHT: ThemePaletteColors = {
  primary: '#4C662B',
  onSurface: '#1A1C16',
  onSurfaceVariant: '#44483D',
  outline: '#75796C',
  surface: '#F9FAEF',
  surfaceContainerLow: '#F3F4E9',
  surfaceContainer: '#EEEFE3',
  surfaceContainerHigh: '#E8E9DE',
  surfaceContainerHighest: '#E2E3D8',
  error: '#BA1A1A',
  onError: '#FFFFFF',
  errorContainer: '#FFDAD6',
  onErrorContainer: '#93000A',
  secondaryContainer: '#DCE7C8',
  onSecondaryContainer: '#404A33',
  primaryContainer: '#CDEDA3',
  onPrimaryContainer: '#354E16',
  onPrimary: '#FFFFFF',
  outlineVariant: '#C5C8BA',
  surfaceBright: '#F9FAEF',
  scrim: '#000000',
  secondary: '#586249',
  tertiary: '#386663',
  tertiaryContainer: '#BCECE7',
  onTertiaryContainer: '#1F4E4B',
  background: '#F9FAEF',
  surfaceVariant: '#E1E4D5',
  inverseSurface: '#2F312A',
  inverseOnSurface: '#F1F2E6',
};

const DEFAULT_DARK: ThemePaletteColors = {
  primary: '#B1D18A',
  onSurface: '#E2E3D8',
  onSurfaceVariant: '#C5C8BA',
  outline: '#8F9285',
  surface: '#12140E',
  surfaceContainerLow: '#1A1C16',
  surfaceContainer: '#1E201A',
  surfaceContainerHigh: '#282B24',
  surfaceContainerHighest: '#33362E',
  error: '#FFB4AB',
  onError: '#690005',
  errorContainer: '#93000A',
  onErrorContainer: '#FFDAD6',
  secondaryContainer: '#404A33',
  onSecondaryContainer: '#DCE7C8',
  primaryContainer: '#354E16',
  onPrimaryContainer: '#CDEDA3',
  onPrimary: '#1F3701',
  outlineVariant: '#44483D',
  surfaceBright: '#383A32',
  scrim: '#000000',
  secondary: '#BFCBAD',
  tertiary: '#A0D0CB',
  tertiaryContainer: '#1F4E4B',
  onTertiaryContainer: '#BCECE7',
  background: '#12140E',
  surfaceVariant: '#44483D',
  inverseSurface: '#E2E3D8',
  inverseOnSurface: '#2F312A',
};

/** 14 套配色，序号即上游 `appTheme` 取值。 */
export const THEME_PALETTES: ThemePaletteDefinition[] = [
  {
    index: 0,
    // 名字取自上游 `values-zh-rCN/arrays.xml` 的 `themes_item`（不是 `strings.xml`），
    // 所以这里保留中文字面量：14 个名字要一起迁才有意义，只迁两个会让同一份清单
    // 一半走资源、一半走字面量。等 `arrays.xml` 整体迁进资源表时统一改。
    name: '动态取色',
    light: {
      primary: '#4C662B',
      onSurface: '#1A1C16',
      onSurfaceVariant: '#44483D',
      outline: '#75796C',
      surface: '#F9FAEF',
      surfaceContainerLow: '#F3F4E9',
      surfaceContainer: '#EEEFE3',
      surfaceContainerHigh: '#E8E9DE',
      surfaceContainerHighest: '#E2E3D8',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#DCE7C8',
      onSecondaryContainer: '#404A33',
      primaryContainer: '#CDEDA3',
      onPrimaryContainer: '#354E16',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C5C8BA',
      surfaceBright: '#F9FAEF',
      scrim: '#000000',
      secondary: '#586249',
      tertiary: '#386663',
      tertiaryContainer: '#BCECE7',
      onTertiaryContainer: '#1F4E4B',
      background: '#F9FAEF',
      surfaceVariant: '#E1E4D5',
      inverseSurface: '#2F312A',
      inverseOnSurface: '#F1F2E6',
    },
    dark: {
      primary: '#B1D18A',
      onSurface: '#E2E3D8',
      onSurfaceVariant: '#C5C8BA',
      outline: '#8F9285',
      surface: '#12140E',
      surfaceContainerLow: '#1A1C16',
      surfaceContainer: '#1E201A',
      surfaceContainerHigh: '#282B24',
      surfaceContainerHighest: '#33362E',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#404A33',
      onSecondaryContainer: '#DCE7C8',
      primaryContainer: '#354E16',
      onPrimaryContainer: '#CDEDA3',
      onPrimary: '#1F3701',
      outlineVariant: '#44483D',
      surfaceBright: '#383A32',
      scrim: '#000000',
      secondary: '#BFCBAD',
      tertiary: '#A0D0CB',
      tertiaryContainer: '#1F4E4B',
      onTertiaryContainer: '#BCECE7',
      background: '#12140E',
      surfaceVariant: '#44483D',
      inverseSurface: '#E2E3D8',
      inverseOnSurface: '#2F312A',
    }
  },
  {
    index: 1,
    name: '草野',
    light: {
      primary: '#4C662B',
      onSurface: '#1A1C16',
      onSurfaceVariant: '#44483D',
      outline: '#75796C',
      surface: '#F9FAEF',
      surfaceContainerLow: '#F3F4E9',
      surfaceContainer: '#EEEFE3',
      surfaceContainerHigh: '#E8E9DE',
      surfaceContainerHighest: '#E2E3D8',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#DCE7C8',
      onSecondaryContainer: '#404A33',
      primaryContainer: '#CDEDA3',
      onPrimaryContainer: '#354E16',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C5C8BA',
      surfaceBright: '#F9FAEF',
      scrim: '#000000',
      secondary: '#586249',
      tertiary: '#386663',
      tertiaryContainer: '#BCECE7',
      onTertiaryContainer: '#1F4E4B',
      background: '#F9FAEF',
      surfaceVariant: '#E1E4D5',
      inverseSurface: '#2F312A',
      inverseOnSurface: '#F1F2E6',
    },
    dark: {
      primary: '#B1D18A',
      onSurface: '#E2E3D8',
      onSurfaceVariant: '#C5C8BA',
      outline: '#8F9285',
      surface: '#12140E',
      surfaceContainerLow: '#1A1C16',
      surfaceContainer: '#1E201A',
      surfaceContainerHigh: '#282B24',
      surfaceContainerHighest: '#33362E',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#404A33',
      onSecondaryContainer: '#DCE7C8',
      primaryContainer: '#354E16',
      onPrimaryContainer: '#CDEDA3',
      onPrimary: '#1F3701',
      outlineVariant: '#44483D',
      surfaceBright: '#383A32',
      scrim: '#000000',
      secondary: '#BFCBAD',
      tertiary: '#A0D0CB',
      tertiaryContainer: '#1F4E4B',
      onTertiaryContainer: '#BCECE7',
      background: '#12140E',
      surfaceVariant: '#44483D',
      inverseSurface: '#E2E3D8',
      inverseOnSurface: '#2F312A',
    }
  },
  {
    index: 2,
    name: '柠檬',
    light: {
      primary: '#6D5E0F',
      onSurface: '#1E1B13',
      onSurfaceVariant: '#4B4739',
      outline: '#7C7767',
      surface: '#FFF9EE',
      surfaceContainerLow: '#FAF3E5',
      surfaceContainer: '#F4EDDF',
      surfaceContainerHigh: '#EEE8DA',
      surfaceContainerHighest: '#E8E2D4',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#EEE2BC',
      onSecondaryContainer: '#4E472A',
      primaryContainer: '#F8E287',
      onPrimaryContainer: '#534600',
      onPrimary: '#FFFFFF',
      outlineVariant: '#CDC6B4',
      surfaceBright: '#FFF9EE',
      scrim: '#000000',
      secondary: '#665E40',
      tertiary: '#43664E',
      tertiaryContainer: '#C5ECCE',
      onTertiaryContainer: '#2C4E38',
      background: '#FFF9EE',
      surfaceVariant: '#EAE2D0',
      inverseSurface: '#333027',
      inverseOnSurface: '#F7F0E2',
    },
    dark: {
      primary: '#DBC66E',
      onSurface: '#E8E2D4',
      onSurfaceVariant: '#CDC6B4',
      outline: '#969080',
      surface: '#15130B',
      surfaceContainerLow: '#1E1B13',
      surfaceContainer: '#222017',
      surfaceContainerHigh: '#2D2A21',
      surfaceContainerHighest: '#38352B',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#4E472A',
      onSecondaryContainer: '#EEE2BC',
      primaryContainer: '#534600',
      onPrimaryContainer: '#F8E287',
      onPrimary: '#3A3000',
      outlineVariant: '#4B4739',
      surfaceBright: '#3C3930',
      scrim: '#000000',
      secondary: '#D1C6A1',
      tertiary: '#A9D0B3',
      tertiaryContainer: '#2C4E38',
      onTertiaryContainer: '#C5ECCE',
      background: '#15130B',
      surfaceVariant: '#4B4739',
      inverseSurface: '#E8E2D4',
      inverseOnSurface: '#333027',
    }
  },
  {
    index: 3,
    name: '黑白',
    light: {
      primary: '#5C5C5C',
      onSurface: '#1C1B1B',
      onSurfaceVariant: '#444748',
      outline: '#747878',
      surface: '#F8F8F8',
      surfaceContainerLow: '#F7F3F2',
      surfaceContainer: '#F1EDEC',
      surfaceContainerHigh: '#EBE7E7',
      surfaceContainerHighest: '#E5E2E1',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#E2DFDE',
      onSecondaryContainer: '#636262',
      primaryContainer: '#747474',
      onPrimaryContainer: '#FEFCFC',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C4C7C7',
      surfaceBright: '#F8F8F8',
      scrim: '#000000',
      secondary: '#5F5E5E',
      tertiary: '#5E5B5D',
      tertiaryContainer: '#777375',
      onTertiaryContainer: '#FFFBFF',
      background: '#FAFAFA',
      surfaceVariant: '#E0E3E3',
      inverseSurface: '#313030',
      inverseOnSurface: '#F4F0EF',
    },
    dark: {
      primary: '#C7C6C6',
      onSurface: '#E5E2E1',
      onSurfaceVariant: '#C4C7C7',
      outline: '#8E918F',
      surface: '#141313',
      surfaceContainerLow: '#1C1B1B',
      surfaceContainer: '#201F1F',
      surfaceContainerHigh: '#2A2A2A',
      surfaceContainerHighest: '#353434',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#474746',
      onSecondaryContainer: '#B7B5B4',
      primaryContainer: '#919090',
      onPrimaryContainer: '#050606',
      onPrimary: '#303031',
      outlineVariant: '#444748',
      surfaceBright: '#3A3939',
      scrim: '#000000',
      secondary: '#C8C6C5',
      tertiary: '#CBC5C7',
      tertiaryContainer: '#948F91',
      onTertiaryContainer: '#060506',
      background: '#141313',
      surfaceVariant: '#444748',
      inverseSurface: '#E5E2E1',
      inverseOnSurface: '#313030',
    }
  },
  {
    index: 4,
    name: '电子书',
    light: {
      primary: '#000000',
      onSurface: '#000000',
      onSurfaceVariant: '#000000',
      outline: '#000000',
      surface: '#FFFFFF',
      surfaceContainerLow: '#FFFFFF',
      surfaceContainer: '#FFFFFF',
      surfaceContainerHigh: '#FFFFFF',
      surfaceContainerHighest: '#FFFFFF',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#808080',
      onSecondaryContainer: '#FFFFFF',
      primaryContainer: '#000000',
      onPrimaryContainer: '#FFFFFF',
      onPrimary: '#FFFFFF',
      outlineVariant: '#000000',
      surfaceBright: '#FFFFFF',
      scrim: '#000000',
      secondary: '#000000',
      tertiary: '#000000',
      tertiaryContainer: '#000000',
      onTertiaryContainer: '#FFFFFF',
      background: '#FFFFFF',
      surfaceVariant: '#FFFFFF',
      inverseSurface: '#313030',
      inverseOnSurface: '#FFFFFF',
    },
    dark: {
      primary: '#FFFFFF',
      onSurface: '#FFFFFF',
      onSurfaceVariant: '#C4C7C5',
      outline: '#8E918F',
      surface: '#000000',
      surfaceContainerLow: '#1C1B1B',
      surfaceContainer: '#000000',
      surfaceContainerHigh: '#2A2A2A',
      surfaceContainerHighest: '#353434',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#808080',
      onSecondaryContainer: '#FFFFFF',
      primaryContainer: '#FFFFFF',
      onPrimaryContainer: '#000000',
      onPrimary: '#000000',
      outlineVariant: '#444846',
      surfaceBright: '#3A3939',
      scrim: '#000000',
      secondary: '#FFFFFF',
      tertiary: '#FFFFFF',
      tertiaryContainer: '#FFFFFF',
      onTertiaryContainer: '#000000',
      background: '#000000',
      surfaceVariant: '#444846',
      inverseSurface: '#E5E2E1',
      inverseOnSurface: '#313030',
    }
  },
  {
    index: 5,
    name: '晴空',
    light: {
      primary: '#3B608F',
      onSurface: '#191C20',
      onSurfaceVariant: '#43474E',
      outline: '#73777F',
      surface: '#F8F9FF',
      surfaceContainerLow: '#F2F3FA',
      surfaceContainer: '#EDEDF4',
      surfaceContainerHigh: '#E7E8EE',
      surfaceContainerHighest: '#E1E2E9',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#D8E3F8',
      onSecondaryContainer: '#3D4758',
      primaryContainer: '#D4E3FF',
      onPrimaryContainer: '#214876',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C3C6CF',
      surfaceBright: '#F8F9FF',
      scrim: '#000000',
      secondary: '#545F71',
      tertiary: '#6D5677',
      tertiaryContainer: '#F6D9FF',
      onTertiaryContainer: '#543F5E',
      background: '#F8F9FF',
      surfaceVariant: '#DFE2EB',
      inverseSurface: '#2E3035',
      inverseOnSurface: '#F0F0F7',
    },
    dark: {
      primary: '#A5C9FE',
      onSurface: '#E1E2E9',
      onSurfaceVariant: '#C3C6CF',
      outline: '#8D9199',
      surface: '#111318',
      surfaceContainerLow: '#191C20',
      surfaceContainer: '#1D2024',
      surfaceContainerHigh: '#282A2F',
      surfaceContainerHighest: '#32353A',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#3D4758',
      onSecondaryContainer: '#D8E3F8',
      primaryContainer: '#214876',
      onPrimaryContainer: '#D4E3FF',
      onPrimary: '#00315D',
      outlineVariant: '#43474E',
      surfaceBright: '#37393E',
      scrim: '#000000',
      secondary: '#BCC7DC',
      tertiary: '#D9BDE3',
      tertiaryContainer: '#543F5E',
      onTertiaryContainer: '#F6D9FF',
      background: '#111318',
      surfaceVariant: '#43474E',
      inverseSurface: '#E1E2E9',
      inverseOnSurface: '#2E3035',
    }
  },
  {
    index: 6,
    name: '八月',
    light: {
      primary: '#8F4C37',
      onSurface: '#231917',
      onSurfaceVariant: '#53433F',
      outline: '#85736E',
      surface: '#FFF8F6',
      surfaceContainerLow: '#FFF1ED',
      surfaceContainer: '#FCEAE5',
      surfaceContainerHigh: '#F7E4E0',
      surfaceContainerHighest: '#F1DFDA',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#FFDBD1',
      onSecondaryContainer: '#5D4037',
      primaryContainer: '#FFDBD1',
      onPrimaryContainer: '#723522',
      onPrimary: '#FFFFFF',
      outlineVariant: '#D8C2BC',
      surfaceBright: '#FFF8F6',
      scrim: '#000000',
      secondary: '#77574D',
      tertiary: '#6B5D2F',
      tertiaryContainer: '#F5E1A7',
      onTertiaryContainer: '#524619',
      background: '#FFF8F6',
      surfaceVariant: '#F5DED7',
      inverseSurface: '#392E2B',
      inverseOnSurface: '#FFEDE8',
    },
    dark: {
      primary: '#FFB59F',
      onSurface: '#F1DFDA',
      onSurfaceVariant: '#D8C2BC',
      outline: '#A08C87',
      surface: '#1A110F',
      surfaceContainerLow: '#231917',
      surfaceContainer: '#271D1B',
      surfaceContainerHigh: '#322825',
      surfaceContainerHighest: '#3D322F',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#5D4037',
      onSecondaryContainer: '#FFDBD1',
      primaryContainer: '#723522',
      onPrimaryContainer: '#FFDBD1',
      onPrimary: '#561F0E',
      outlineVariant: '#53433F',
      surfaceBright: '#423734',
      scrim: '#000000',
      secondary: '#E7BDB2',
      tertiary: '#D8C68D',
      tertiaryContainer: '#524619',
      onTertiaryContainer: '#F5E1A7',
      background: '#1A110F',
      surfaceVariant: '#53433F',
      inverseSurface: '#F1DFDA',
      inverseOnSurface: '#392E2B',
    }
  },
  {
    index: 7,
    name: '新浪潮',
    light: {
      primary: '#8B4A62',
      onSurface: '#22191C',
      onSurfaceVariant: '#514347',
      outline: '#837377',
      surface: '#FFF8F8',
      surfaceContainerLow: '#FFF0F2',
      surfaceContainer: '#FAEAED',
      surfaceContainerHigh: '#F4E4E7',
      surfaceContainerHighest: '#EFDFE2',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#FFD9E3',
      onSecondaryContainer: '#5A3F48',
      primaryContainer: '#FFD9E3',
      onPrimaryContainer: '#6F334A',
      onPrimary: '#FFFFFF',
      outlineVariant: '#D5C2C6',
      surfaceBright: '#FFF8F8',
      scrim: '#000000',
      secondary: '#74565F',
      tertiary: '#7D5635',
      tertiaryContainer: '#FFDCC2',
      onTertiaryContainer: '#623F20',
      background: '#FFF8F8',
      surfaceVariant: '#F2DDE2',
      inverseSurface: '#372E30',
      inverseOnSurface: '#FDEDF0',
    },
    dark: {
      primary: '#FFB0CA',
      onSurface: '#EFDFE2',
      onSurfaceVariant: '#D5C2C6',
      outline: '#9E8C90',
      surface: '#191114',
      surfaceContainerLow: '#22191C',
      surfaceContainer: '#261D20',
      surfaceContainerHigh: '#31282A',
      surfaceContainerHighest: '#3C3235',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#5A3F48',
      onSecondaryContainer: '#FFD9E3',
      primaryContainer: '#6F334A',
      onPrimaryContainer: '#FFD9E3',
      onPrimary: '#541D33',
      outlineVariant: '#514347',
      surfaceBright: '#403739',
      scrim: '#000000',
      secondary: '#E2BDC7',
      tertiary: '#EFBC94',
      tertiaryContainer: '#623F20',
      onTertiaryContainer: '#FFDCC2',
      background: '#191114',
      surfaceVariant: '#514347',
      inverseSurface: '#EFDFE2',
      inverseOnSurface: '#372E30',
    }
  },
  {
    index: 8,
    name: '春',
    light: {
      primary: '#8F4A4D',
      onSurface: '#221919',
      onSurfaceVariant: '#524343',
      outline: '#857373',
      surface: '#FFF8F7',
      surfaceContainerLow: '#FFF0F0',
      surfaceContainer: '#FCEAE9',
      surfaceContainerHigh: '#F6E4E4',
      surfaceContainerHighest: '#F0DEDE',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#FFDADA',
      onSecondaryContainer: '#2C1516',
      primaryContainer: '#FFDADA',
      onPrimaryContainer: '#3B080E',
      onPrimary: '#FFFFFF',
      outlineVariant: '#D7C1C1',
      surfaceBright: '#FFF8F7',
      scrim: '#000000',
      secondary: '#765657',
      tertiary: '#755A2F',
      tertiaryContainer: '#FFDDB0',
      onTertiaryContainer: '#291800',
      background: '#FFF8F7',
      surfaceVariant: '#F4DDDD',
      inverseSurface: '#382E2E',
      inverseOnSurface: '#FFEDEC',
    },
    dark: {
      primary: '#FFB3B4',
      onSurface: '#F0DEDE',
      onSurfaceVariant: '#D7C1C1',
      outline: '#9F8C8C',
      surface: '#1A1111',
      surfaceContainerLow: '#221919',
      surfaceContainer: '#271D1D',
      surfaceContainerHigh: '#322828',
      surfaceContainerHighest: '#3D3232',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#5D3F40',
      onSecondaryContainer: '#FFDADA',
      primaryContainer: '#733337',
      onPrimaryContainer: '#FFDADA',
      onPrimary: '#561D22',
      outlineVariant: '#524343',
      surfaceBright: '#413737',
      scrim: '#000000',
      secondary: '#E6BDBD',
      tertiary: '#E6C18D',
      tertiaryContainer: '#5B421A',
      onTertiaryContainer: '#FFDDB0',
      background: '#1A1111',
      surfaceVariant: '#524343',
      inverseSurface: '#F0DEDE',
      inverseOnSurface: '#382E2E',
    }
  },
  {
    index: 9,
    name: '千禧年',
    light: {
      primary: '#565992',
      onSurface: '#1B1B21',
      onSurfaceVariant: '#46464F',
      outline: '#777680',
      surface: '#FBF8FF',
      surfaceContainerLow: '#F5F2FA',
      surfaceContainer: '#F0ECF4',
      surfaceContainerHigh: '#EAE7EF',
      surfaceContainerHighest: '#E4E1E9',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#E1E0F9',
      onSecondaryContainer: '#444559',
      primaryContainer: '#E0E0FF',
      onPrimaryContainer: '#3E4278',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C7C5D0',
      surfaceBright: '#FBF8FF',
      scrim: '#000000',
      secondary: '#5C5D72',
      tertiary: '#78536B',
      tertiaryContainer: '#FFD8EE',
      onTertiaryContainer: '#5E3C52',
      background: '#FBF8FF',
      surfaceVariant: '#E4E1EC',
      inverseSurface: '#303036',
      inverseOnSurface: '#F2EFF7',
    },
    dark: {
      primary: '#BFC2FF',
      onSurface: '#E4E1E9',
      onSurfaceVariant: '#C7C5D0',
      outline: '#918F9A',
      surface: '#131318',
      surfaceContainerLow: '#1B1B21',
      surfaceContainer: '#1F1F25',
      surfaceContainerHigh: '#2A292F',
      surfaceContainerHighest: '#34343A',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#444559',
      onSecondaryContainer: '#E1E0F9',
      primaryContainer: '#3E4278',
      onPrimaryContainer: '#E0E0FF',
      onPrimary: '#272B60',
      outlineVariant: '#46464F',
      surfaceBright: '#39393F',
      scrim: '#000000',
      secondary: '#C5C4DD',
      tertiary: '#E8B9D5',
      tertiaryContainer: '#5E3C52',
      onTertiaryContainer: '#FFD8EE',
      background: '#131318',
      surfaceVariant: '#46464F',
      inverseSurface: '#E4E1E9',
      inverseOnSurface: '#303036',
    }
  },
  {
    index: 10,
    name: '隐海修会',
    light: {
      primary: '#6B5E10',
      onSurface: '#1E1C13',
      onSurfaceVariant: '#4A4739',
      outline: '#7C7768',
      surface: '#FFF9EC',
      surfaceContainerLow: '#F9F3E5',
      surfaceContainer: '#F4EDDF',
      surfaceContainerHigh: '#EEE8DA',
      surfaceContainerHighest: '#E8E2D4',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#D9E2FF',
      onSecondaryContainer: '#2F4578',
      primaryContainer: '#F6E388',
      onPrimaryContainer: '#524700',
      onPrimary: '#FFFFFF',
      outlineVariant: '#CCC6B4',
      surfaceBright: '#FFF9EC',
      scrim: '#000000',
      secondary: '#475D92',
      tertiary: '#01677D',
      tertiaryContainer: '#B3EBFF',
      onTertiaryContainer: '#004E5F',
      background: '#FFF9EC',
      surfaceVariant: '#E9E2D0',
      inverseSurface: '#333027',
      inverseOnSurface: '#F6F0E2',
    },
    dark: {
      primary: '#D9C76F',
      onSurface: '#E8E2D4',
      onSurfaceVariant: '#CCC6B4',
      outline: '#969180',
      surface: '#15130C',
      surfaceContainerLow: '#1E1C13',
      surfaceContainer: '#222017',
      surfaceContainerHigh: '#2C2A21',
      surfaceContainerHighest: '#37352B',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#2F4578',
      onSecondaryContainer: '#D9E2FF',
      primaryContainer: '#524700',
      onPrimaryContainer: '#F6E388',
      onPrimary: '#383000',
      outlineVariant: '#4A4739',
      surfaceBright: '#3C3930',
      scrim: '#000000',
      secondary: '#B1C5FF',
      tertiary: '#86D1EA',
      tertiaryContainer: '#004E5F',
      onTertiaryContainer: '#B3EBFF',
      background: '#15130C',
      surfaceVariant: '#4A4739',
      inverseSurface: '#E8E2D4',
      inverseOnSurface: '#333027',
    }
  },
  {
    index: 11,
    name: '乐队',
    light: {
      primary: '#8E4958',
      onSurface: '#22191B',
      onSurfaceVariant: '#524345',
      outline: '#847375',
      surface: '#FFF8F7',
      surfaceContainerLow: '#FFF0F1',
      surfaceContainer: '#FBEAEB',
      surfaceContainerHigh: '#F5E4E6',
      surfaceContainerHighest: '#EFDEE0',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#FFD9DF',
      onSecondaryContainer: '#5C3F44',
      primaryContainer: '#FFD9DF',
      onPrimaryContainer: '#713341',
      onPrimary: '#FFFFFF',
      outlineVariant: '#D6C2C4',
      surfaceBright: '#FFF8F7',
      scrim: '#000000',
      secondary: '#75565C',
      tertiary: '#4D5C92',
      tertiaryContainer: '#DCE1FF',
      onTertiaryContainer: '#354479',
      background: '#FFF8F7',
      surfaceVariant: '#F3DDE0',
      inverseSurface: '#382E2F',
      inverseOnSurface: '#FEEDEE',
    },
    dark: {
      primary: '#FFB1C0',
      onSurface: '#EFDEE0',
      onSurfaceVariant: '#D6C2C4',
      outline: '#9F8C8F',
      surface: '#191113',
      surfaceContainerLow: '#22191B',
      surfaceContainer: '#261D1F',
      surfaceContainerHigh: '#312829',
      surfaceContainerHighest: '#3C3234',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#5C3F44',
      onSecondaryContainer: '#FFD9DF',
      primaryContainer: '#713341',
      onPrimaryContainer: '#FFD9DF',
      onPrimary: '#551D2B',
      outlineVariant: '#524345',
      surfaceBright: '#413738',
      scrim: '#000000',
      secondary: '#E4BDC3',
      tertiary: '#B6C4FF',
      tertiaryContainer: '#354479',
      onTertiaryContainer: '#DCE1FF',
      background: '#191113',
      surfaceVariant: '#524345',
      inverseSurface: '#EFDEE0',
      inverseOnSurface: '#382E2F',
    }
  },
  {
    index: 12,
    name: '自定义',
    light: {
      primary: '#3F5BD9',
      onSurface: '#1B1C22',
      onSurfaceVariant: '#2E3038',
      outline: '#6A6D77',
      surface: '#F5F6F8',
      surfaceContainerLow: '#FFFFFF',
      surfaceContainer: '#F0F1F5',
      surfaceContainerHigh: '#FFFFFF',
      surfaceContainerHighest: '#E9EAEF',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#DCE7C8',
      onSecondaryContainer: '#404A33',
      primaryContainer: '#CDEDA3',
      onPrimaryContainer: '#354E16',
      onPrimary: '#FFFFFF',
      outlineVariant: '#C5C8BA',
      surfaceBright: '#F9FAEF',
      scrim: '#000000',
      secondary: '#5F74B8',
      tertiary: '#4A5FA8',
      tertiaryContainer: '#BCECE7',
      onTertiaryContainer: '#1F4E4B',
      background: '#F9FAEF',
      surfaceVariant: '#E1E4D5',
      inverseSurface: '#2F312A',
      inverseOnSurface: '#F1F2E6',
    },
    dark: {
      primary: '#AFC2FF',
      onSurface: '#E3E4E8',
      onSurfaceVariant: '#D8D9E0',
      outline: '#92949E',
      surface: '#111217',
      surfaceContainerLow: '#1A1B21',
      surfaceContainer: '#1B1C22',
      surfaceContainerHigh: '#1C1D23',
      surfaceContainerHighest: '#1D1E24',
      error: '#FFB4AB',
      onError: '#690005',
      errorContainer: '#93000A',
      onErrorContainer: '#FFDAD6',
      secondaryContainer: '#404A33',
      onSecondaryContainer: '#DCE7C8',
      primaryContainer: '#354E16',
      onPrimaryContainer: '#CDEDA3',
      onPrimary: '#1F3701',
      outlineVariant: '#44483D',
      surfaceBright: '#383A32',
      scrim: '#000000',
      secondary: '#9FB0E8',
      tertiary: '#8A9BD8',
      tertiaryContainer: '#1F4E4B',
      onTertiaryContainer: '#BCECE7',
      background: '#12140E',
      surfaceVariant: '#44483D',
      inverseSurface: '#E2E3D8',
      inverseOnSurface: '#2F312A',
    }
  },
  {
    index: 13,
    // 同 `THEME_PALETTES[0]`：上游这一项是 `themes_item` 数组里的「透明」字面量，
    // 与 `read_aloud_bg_transparent` 同值但来源不同（那是朗读背景模式），
    // 这里不能借那个键——借了以后改朗读文案会连带改掉配色名。
    name: '透明',
    light: {
      primary: '#000000',
      onSurface: '#1E1C13',
      onSurfaceVariant: '#000000',
      outline: '#7C7768',
      surface: '#FFFFFF',
      surfaceContainerLow: '#FFFFFF',
      surfaceContainer: '#FFFFFF',
      surfaceContainerHigh: '#FFFFFF',
      surfaceContainerHighest: '#FFFFFF',
      error: '#BA1A1A',
      onError: '#FFFFFF',
      errorContainer: '#FFDAD6',
      onErrorContainer: '#93000A',
      secondaryContainer: '#B0FFFFFF',
      onSecondaryContainer: '#000000',
      primaryContainer: '#B0FFFFFF',
      onPrimaryContainer: '#000000',
      onPrimary: '#FFFFFF',
      outlineVariant: '#CCC6B4',
      surfaceBright: '#33FFFFFF',
      scrim: '#33000000',
      secondary: '#000000',
      tertiary: '#000000',
      tertiaryContainer: '#B0FFFFFF',
      onTertiaryContainer: '#000000',
      background: '#FFFFFF',
      surfaceVariant: '#000000',
      inverseSurface: '#333027',
      inverseOnSurface: '#F6F0E2',
    },
    dark: {
      primary: '#FFFFFF',
      onSurface: '#EDE6FF',
      onSurfaceVariant: '#FFFFFF',
      outline: '#FFFFFF',
      surface: '#FFFFFF',
      surfaceContainerLow: '#000000',
      surfaceContainer: '#FFFFFF',
      surfaceContainerHigh: '#FFFFFF',
      surfaceContainerHighest: '#FFFFFF',
      error: '#CF6679',
      onError: '#000000',
      errorContainer: '#8B0000',
      onErrorContainer: '#FFFFFFFF',
      secondaryContainer: '#A0FFFFFF',
      onSecondaryContainer: '#000000',
      primaryContainer: '#80FFFFFF',
      onPrimaryContainer: '#000000',
      onPrimary: '#000000',
      outlineVariant: '#33FFFFFF',
      surfaceBright: '#33FFFFFF',
      scrim: '#66000000',
      secondary: '#FFFFFF',
      tertiary: '#FFFFFF',
      tertiaryContainer: '#40FFFFFF',
      onTertiaryContainer: '#000000',
      background: '#000000',
      surfaceVariant: '#FFFFFF',
      inverseSurface: '#FFF9EC',
      inverseOnSurface: '#1E1C13',
    }
  },
];

/** 序号归一：越界一律回落 0（动态取色），对齐上游 `appTheme` 默认值 `"0"`。 */
export function normalizePaletteIndex(index: number): number {
  if (!Number.isFinite(index)) { return THEME_PALETTE_MIN; }
  const rounded = Math.round(index);
  if (rounded < THEME_PALETTE_MIN || rounded > THEME_PALETTE_MAX) { return THEME_PALETTE_MIN; }
  return rounded;
}

/** 序号 → 中文名；越界回落第 0 项，避免界面上出现空白标题。 */
export function themePaletteName(index: number): string {
  return THEME_PALETTES[normalizePaletteIndex(index)].name;
}

/**
 * 序号 + 日夜 → 20 个色位。
 *
 * 上游由 `ThemeEngine.getColorScheme(context, mode, darkTheme, isAmoled, ...)` 现算，
 * 这里直接查表；纯黑（`isAmoled`）由 `themePureBlack` 那套条件式替换承接，不在本函数里叠加，
 * 否则会和 r309 的 `#000000` 覆盖打两次架。
 */
export function resolvePaletteColors(index: number, isDark: boolean): ThemePaletteColors {
  const definition = THEME_PALETTES[normalizePaletteIndex(index)];
  return isDark ? definition.dark : definition.light;
}

/**
 * 把一套配色广播到 AppStorage，供各 struct 的 `@StorageProp` 订阅。
 *
 * 分两步（批 4 起）：
 * 1. 先按上游 `LegadoColorScheme`（`ui/theme/LegadoTheme.kt:26-83`）的字段名逐位广播，
 *    键名 = `themeColor` + 上游字段名首字母大写。这样任何上游色位都能在本地按同名找到承接。
 * 2. 再把本地早期那批语义键（`themeColorAccent` / `themeColorTextPrimary` 等）作为**别名**
 *    重新赋一次值，取值一律从第 1 步的同名字段来。旧键一个都没删，既有引用不受影响；
 *    将来收敛时只需把这些引用逐个换成上游名，别名键最后一起撤。
 *
 * 派生四位不在配色表里，按上游 `ui/theme/ThemeColorSchemeOverride.kt:76-79` 现算：
 * `cardContainer = surfaceContainerLow`、`onCardContainer = primary`、`onSheetContent = surface`；
 * `surfaceInput`（`:100-103`）在上游是 `bookInfoInputColor` 未配置时 `Color.Unspecified`，
 * 此时 `AppTextField`（`ui/widget/components/AppTextField.kt:42`、`:98-103`）回落 M3 默认容器色，
 * 即 `surfaceContainerHighest`，所以本地这里也取它。
 */
export function publishPaletteColors(colors: ThemePaletteColors): void {
  // ---------- 第 1 步：上游字段名 ----------
  AppStorage.setOrCreate('themeColorPrimary', colors.primary);
  AppStorage.setOrCreate('themeColorOnPrimary', colors.onPrimary);
  AppStorage.setOrCreate('themeColorPrimaryContainer', colors.primaryContainer);
  AppStorage.setOrCreate('themeColorOnPrimaryContainer', colors.onPrimaryContainer);
  AppStorage.setOrCreate('themeColorSecondary', colors.secondary);
  AppStorage.setOrCreate('themeColorSecondaryContainer', colors.secondaryContainer);
  AppStorage.setOrCreate('themeColorOnSecondaryContainer', colors.onSecondaryContainer);
  AppStorage.setOrCreate('themeColorTertiary', colors.tertiary);
  AppStorage.setOrCreate('themeColorTertiaryContainer', colors.tertiaryContainer);
  AppStorage.setOrCreate('themeColorOnTertiaryContainer', colors.onTertiaryContainer);
  AppStorage.setOrCreate('themeColorBackground', colors.background);
  AppStorage.setOrCreate('themeColorSurface', colors.surface);
  AppStorage.setOrCreate('themeColorOnSurface', colors.onSurface);
  AppStorage.setOrCreate('themeColorSurfaceVariant', colors.surfaceVariant);
  AppStorage.setOrCreate('themeColorOnSurfaceVariant', colors.onSurfaceVariant);
  AppStorage.setOrCreate('themeColorInverseSurface', colors.inverseSurface);
  AppStorage.setOrCreate('themeColorInverseOnSurface', colors.inverseOnSurface);
  AppStorage.setOrCreate('themeColorError', colors.error);
  AppStorage.setOrCreate('themeColorOnError', colors.onError);
  AppStorage.setOrCreate('themeColorErrorContainer', colors.errorContainer);
  AppStorage.setOrCreate('themeColorOnErrorContainer', colors.onErrorContainer);
  AppStorage.setOrCreate('themeColorOutline', colors.outline);
  AppStorage.setOrCreate('themeColorOutlineVariant', colors.outlineVariant);
  AppStorage.setOrCreate('themeColorScrim', colors.scrim);
  AppStorage.setOrCreate('themeColorSurfaceBright', colors.surfaceBright);
  AppStorage.setOrCreate('themeColorSurfaceContainer', colors.surfaceContainer);
  AppStorage.setOrCreate('themeColorSurfaceContainerHigh', colors.surfaceContainerHigh);
  AppStorage.setOrCreate('themeColorSurfaceContainerHighest', colors.surfaceContainerHighest);
  AppStorage.setOrCreate('themeColorSurfaceContainerLow', colors.surfaceContainerLow);
  // 派生四位（上游 `ThemeColorSchemeOverride.kt:76-79` 与 `:100-103`）。
  AppStorage.setOrCreate('themeColorCardContainer', colors.surfaceContainerLow);
  AppStorage.setOrCreate('themeColorOnCardContainer', colors.primary);
  AppStorage.setOrCreate('themeColorOnSheetContent', colors.surface);
  AppStorage.setOrCreate('themeColorSurfaceInput', colors.surfaceContainerHighest);

  // ---------- 第 2 步：旧语义键 = 上游字段名的别名 ----------
  AppStorage.setOrCreate('themeColorAccent', colors.primary);
  AppStorage.setOrCreate('themeColorTextPrimary', colors.onSurface);
  AppStorage.setOrCreate('themeColorTextSecondary', colors.onSurfaceVariant);
  AppStorage.setOrCreate('themeColorTextTertiary', colors.outline);
  AppStorage.setOrCreate('themeColorSurfacePrimary', colors.surface);
  AppStorage.setOrCreate('themeColorSurfaceSecondary', colors.surfaceContainerLow);
  AppStorage.setOrCreate('themeColorSurfaceTertiary', colors.surfaceContainer);
  AppStorage.setOrCreate('themeColorSurfaceElevated', colors.surfaceContainerHigh);
  // 键名沿用现有 themeColorSurface* 前缀（不写全名 Container，避免 30 多个使用点打错）。
  AppStorage.setOrCreate('themeColorSurfaceHighest', colors.surfaceContainerHighest);
}

/** 序号 + `themeMode` + 系统色模式 → 广播当前该用的配色。`themeMode` 三值口径见 `ThemeModeResolver`。 */
export function applyPalette(context: Context, index: number, themeMode: string): ThemePaletteColors {
  const isDark = ThemeModeResolver.isDarkTheme(themeMode, ThemeModeResolver.isSystemDark(context));
  const colors = resolvePaletteColors(index, isDark);
  publishPaletteColors(colors);
  return colors;
}

/**
 * 同上，但传入了自定义配色时优先用它。
 *
 * 上游 `ui/theme/AppTheme.kt:105-125`：`appTheme == Custom && enableDeepPersonalization && hasCustomColor`
 * 时走 `generateColorScheme(userPalette, ...)`，否则继续走 `ThemeEngine.getColorScheme`。
 * 本地按同一顺序：调用方算出 `customColors`（`undefined` 表示不走自定义）就优先用，否则查内置调色板表。
 */
export function applyThemeColors(
  context: Context, index: number, themeMode: string,
  customColors: ThemePaletteColors | undefined
): ThemePaletteColors {
  const isDark = ThemeModeResolver.isDarkTheme(themeMode, ThemeModeResolver.isSystemDark(context));
  const colors = customColors !== undefined ? customColors : resolvePaletteColors(index, isDark);
  publishPaletteColors(colors);
  return colors;
}
