/**
 * 阅读器菜单配色与玻璃质感（填充/边框/模糊/渐变）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { M3ColorSlot, M3PaletteStyle, normalizePaletteStyle, resolveDynamicColor } from '../../../reader/m3/index';

/** ReaderMenuStyleController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderMenuStyleHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getMenuSliderDragging(): boolean;
  getPaperColor(): string;
  getReadBarStyle(): number;
  getReadMenuAccentColor(): string;
  getReadMenuAccentColorNight(): string;
  getReadMenuBgColor(): string;
  getReadMenuBgColorNight(): string;
  getReadMenuBlurAlpha(): number;
  getReadMenuBlurColor(): string;
  getReadMenuBlurColorNight(): string;
  getReadMenuBlurRadius(): number;
  getReadMenuBorderColor(): string;
  getReadMenuBorderColorNight(): string;
  getReadMenuBorderWidth(): number;
  getReadMenuBottomBarBlurMode(): number;
  getReadMenuBottomBarBlurStyle(): number;
  getReadMenuBottomBarLiquidGlassButtons(): boolean;
  getReadMenuColorMode(): number;
  getReadMenuContainerColor(): string;
  getReadMenuContainerColorNight(): string;
  getReadMenuFloatingBottomBar(): boolean;
  getReadMenuPaletteStyle(): string;
  getReadMenuTextColor(): string;
  getReadMenuTextColorNight(): string;
  getReadMenuTopBarBlurMode(): number;
  getReadMenuTopBarBlurStyle(): number;
  getReadMenuTopBarLiquidGlassButtons(): boolean;
  getReadMenuTopBarMergeButtons(): boolean;
  getReaderNightMode(): boolean;
  getThemeColorSecondaryContainer(): string;
  getThemeColorSurfaceElevated(): string;
  getTitleBarIconStyle(): number;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readerMenuRouteBlurRadiusVp(): number;
  readerMenuRouteExpanded(): boolean;
  readerMenuRouteFillAlphaFloor(): number;
}

/** 阅读器菜单配色与玻璃质感（填充/边框/模糊/渐变） 逻辑。构造时接管宿主引用。 */
export class ReaderMenuStyleController {
  private host: ReaderMenuStyleHost;

  constructor(host: ReaderMenuStyleHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get menuSliderDragging(): boolean {
    return this.host.getMenuSliderDragging();
  }

  get paperColor(): string {
    return this.host.getPaperColor();
  }

  get readBarStyle(): number {
    return this.host.getReadBarStyle();
  }

  get readMenuAccentColor(): string {
    return this.host.getReadMenuAccentColor();
  }

  get readMenuAccentColorNight(): string {
    return this.host.getReadMenuAccentColorNight();
  }

  get readMenuBgColor(): string {
    return this.host.getReadMenuBgColor();
  }

  get readMenuBgColorNight(): string {
    return this.host.getReadMenuBgColorNight();
  }

  get readMenuBlurAlpha(): number {
    return this.host.getReadMenuBlurAlpha();
  }

  get readMenuBlurColor(): string {
    return this.host.getReadMenuBlurColor();
  }

  get readMenuBlurColorNight(): string {
    return this.host.getReadMenuBlurColorNight();
  }

  get readMenuBlurRadius(): number {
    return this.host.getReadMenuBlurRadius();
  }

  get readMenuBorderColor(): string {
    return this.host.getReadMenuBorderColor();
  }

  get readMenuBorderColorNight(): string {
    return this.host.getReadMenuBorderColorNight();
  }

  get readMenuBorderWidth(): number {
    return this.host.getReadMenuBorderWidth();
  }

  get readMenuBottomBarBlurMode(): number {
    return this.host.getReadMenuBottomBarBlurMode();
  }

  get readMenuBottomBarBlurStyle(): number {
    return this.host.getReadMenuBottomBarBlurStyle();
  }

  get readMenuBottomBarLiquidGlassButtons(): boolean {
    return this.host.getReadMenuBottomBarLiquidGlassButtons();
  }

  get readMenuColorMode(): number {
    return this.host.getReadMenuColorMode();
  }

  get readMenuContainerColor(): string {
    return this.host.getReadMenuContainerColor();
  }

  get readMenuContainerColorNight(): string {
    return this.host.getReadMenuContainerColorNight();
  }

  get readMenuFloatingBottomBar(): boolean {
    return this.host.getReadMenuFloatingBottomBar();
  }

  get readMenuPaletteStyle(): string {
    return this.host.getReadMenuPaletteStyle();
  }

  get readMenuTextColor(): string {
    return this.host.getReadMenuTextColor();
  }

  get readMenuTextColorNight(): string {
    return this.host.getReadMenuTextColorNight();
  }

  get readMenuTopBarBlurMode(): number {
    return this.host.getReadMenuTopBarBlurMode();
  }

  get readMenuTopBarBlurStyle(): number {
    return this.host.getReadMenuTopBarBlurStyle();
  }

  get readMenuTopBarLiquidGlassButtons(): boolean {
    return this.host.getReadMenuTopBarLiquidGlassButtons();
  }

  get readMenuTopBarMergeButtons(): boolean {
    return this.host.getReadMenuTopBarMergeButtons();
  }

  get readerNightMode(): boolean {
    return this.host.getReaderNightMode();
  }

  get themeColorSecondaryContainer(): string {
    return this.host.getThemeColorSecondaryContainer();
  }

  get themeColorSurfaceElevated(): string {
    return this.host.getThemeColorSurfaceElevated();
  }

  get titleBarIconStyle(): number {
    return this.host.getTitleBarIconStyle();
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  readerMenuRouteBlurRadiusVp(): number {
    return this.host.readerMenuRouteBlurRadiusVp();
  }

  readerMenuRouteExpanded(): boolean {
    return this.host.readerMenuRouteExpanded();
  }

  readerMenuRouteFillAlphaFloor(): number {
    return this.host.readerMenuRouteFillAlphaFloor();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 菜单基底色（不含透明度）。
   *
   * 上游菜单底色走 `ReadBookMenuBar.kt:1033-1040` 的 `readMenuColors(readBarStyle)`：
   * `2` 自定义 → `surfaceContainerHigh`，其余 → `surfaceContainerHigh`。
   * 而 `surfaceContainerHigh` 在 `ReadBookColorTheme.kt:286-298` 被改写成「菜单背景色」
   * （`readMenuBgColor`/`Night`），style 0 时返回 `null` 即继承应用主题的 `surfaceContainerHigh`。
   *
   * 注意：上游 `ReadBookConfig.kt:154-178` 的 `resolvedMenuBgColor` **不是菜单底色**，
   * 它全仓只有 `ReadBookController.kt:1904` 一个消费点，用来决定状态栏图标明暗。
   * r353 前本地照抄了它，属取错对象（KI-THEME3 第 1 条）。
   *
   * 第 1/2/8 条（批 2）：只对齐「色位」与「明暗」，seed 派生（批 4）未做。
   * 上游 `ReadBookColorTheme.kt:106`/`:160` 的 `deriveDarkFromColor = false` 让明暗取应用主题
   * （`ReadBookColorTheme.kt:208`/`:217` 的 `fallbackDark = LegadoTheme.isDark`），
   * 纸色只作 seed；菜单底色 = 派生方案的 `surfaceContainerHigh`（`ReadBookMenuBar.kt:1034`/`:1038`，
   * tone 日 92 / 夜 17，见 material-color-utilities `color_spec_2021.ts:222-231`）。
   * 本地读应用主题的 `themeColorSurfaceElevated`（绑定见 `ThemePalette.ets:908`），色位同名、明暗同源；
   * 未还原 seed 派生，色位不随纸色色相变化——用户换纸色后菜单底色不变。
   */
  readerMenuBaseColor(): string {
    // 模糊层着色优先级最高。上游 `ReadBookMenuBarShared.kt:52` 与
    // `ReadBookMenuBarTitle.kt:113` 都写成 `readMenuTintColor(menuConfig) ?: colors.background`，
    // 即 tint 非未设置时**直接顶替**底色，不是叠在底色上。
    const tint = this.readerMenuTintColor();
    if (tint.length > 0) { return tint; }
    if (this.readBarStyle === 2) {
      const custom = this.readerMenuIsNight() ? this.readMenuBgColorNight : this.readMenuBgColor;
      if (custom.length > 0) { return custom; }
      // 种子档（`readMenuColorMode == 0`）：上游 `rememberCustomReadMenuTheme`
      // （`ReadBookColorTheme.kt:152-161`）用强调色作 seed 派生整套色位，
      // 菜单底色取派生方案的 `surfaceContainerHigh`。批 4 已移植派生能力，按同语义派生。
      if (this.readMenuColorMode === 0) {
        // 色板风格跟随 `readMenuPaletteStyle`（索引 1 的传参链已接通）；空串/未知值按上游回落 tonalSpot。
        const accent: string = this.readerMenuAccentTint();
        const style: M3PaletteStyle = normalizePaletteStyle(this.readMenuPaletteStyle);
        return resolveDynamicColor(accent, this.readerMenuIsNight(), style,
          'surfaceContainerHigh' as M3ColorSlot);
      }
      // 上游 `readMenuBackgroundColor`（`ReadBookColorTheme.kt:304-310`）未设置时回落
      // `durConfig.menuBgColor(isNight)`，其默认值见 `ReadBookConfig.kt:540-546`：
      // 日 `#EEEFE3` / 夜 `#BFCBAD`（草野配色的 light surface / dark surface）。
      return this.readerMenuIsNight() ? '#BFCBAD' : '#EEEFE3';
    }
    if (this.readBarStyle === 1) {
      // 上游 `ReadBookColorTheme.kt:66-106` 以纸色为 seed 派生整套色位
      // （`deriveDarkFromColor = false`，明暗取应用主题 `ReadBookColorTheme.kt:208`/`:217`），
      // 菜单底色 = 派生方案的 `surfaceContainerHigh`（`ReadBookMenuBar.kt:1034`/`:1038`，
      // tone 日 92 / 夜 17，见 material-color-utilities `color_spec_2021.ts:222-231`）。
      // 批 4：本地已移植派生能力，色位随纸色色相变化。
      // 色板风格跟随 `readMenuPaletteStyle`（索引 1 的传参链已接通）；空串/未知值按上游回落 tonalSpot。
      // 明暗取应用主题（`readerMenuIsNight()` ↔ `readerNightMode`），与上游 deriveDarkFromColor=false 同口径。
      const style: M3PaletteStyle = normalizePaletteStyle(this.readMenuPaletteStyle);
      return resolveDynamicColor(this.paperColor, this.readerMenuIsNight(), style,
        'surfaceContainerHigh' as M3ColorSlot);
    }
    // style 0：上游 `rememberReadBookColorTheme` 返回 null → 完全继承应用主题，
    // 菜单底色即应用主题的 `surfaceContainerHigh`，本地对应 `themeColorSurfaceElevated`。
    return this.themeColorSurfaceElevated;
  }

  /**
   * 菜单容器色（不含透明度）。上游 `readMenuContainerColor`/`Night` 为 0 时回落菜单背景色
   * （`ReadBookConfig.kt:123-132`），因此空串直接继承基底色。
   */
  readerMenuContainerBaseColor(): string {
    const custom = this.readerMenuIsNight() ? this.readMenuContainerColorNight : this.readMenuContainerColor;
    return custom.length > 0 ? custom : this.readerMenuBaseColor();
  }

  /**
   * 菜单项 / 按钮的容器底色。
   * 上游 `ReadBookMenuBarTitle.kt:1008-1016` 的 `readMenuIconButtonContainerColor(selected, iconStyle)`：
   * 选中走 secondaryContainer，`iconStyle == 1`（色调）走 surfaceContainerLow，其余透明。
   * `iconStyle == 1` 的 surfaceContainerLow 就是本地的菜单容器色（见 `ReadBookColorTheme.kt:296`）。
   */
  readerMenuItemFill(selected: boolean, iconStyle: number): string {
    if (selected) { return this.readerMenuSelectedFill(); }
    if (iconStyle === 1) { return this.readerMenuContainerBaseColor(); }
    return 'Transparent';
  }

  /**
   * 选中态容器底色。上游是 `secondaryContainer`（ReadBookMenuBarTitle.kt:1008-1016）。
   * 批6：原先用 mixHexColor(强调色, 菜单底色, 0.7) 近似 M3 派生色——那是近似值，
   * 换主题时不跟真色位走；现改读主题真色位 themeColorSecondaryContainer。
   */
  readerMenuSelectedFill(): string {
    return this.themeColorSecondaryContainer;
  }

  /**
   * 菜单强调色。上游 `readMenuAccentColor`（`ReadBookColorTheme.kt:312-320`）取
   * `readMenuAccentColor`/`Night`；未设置时回落 `durConfig.menuAccentColor(isNight)`，
   * 其默认值见 `ReadBookConfig.kt:540-546`：日 `#EEEFE3` / 夜 `#586249`
   * （草野配色的 light surface / dark primary），**不是硬编码的粉色**。
   *
   * 上游「种子色」与「强调色」共用同一字段（`SystemMenuPage.kt:308-368`），这里同样只读一处。
   * KI-THEME3 第 5 条：r353 前未设置时写死 `#FFB1C8`。
   */
  readerMenuAccentTint(): string {
    const custom = this.readerMenuIsNight() ? this.readMenuAccentColorNight : this.readMenuAccentColor;
    return custom.length > 0 ? custom : (this.readerMenuIsNight() ? '#586249' : '#EEEFE3');
  }

  /**
   * 菜单模糊层着色。逐条照上游 `readMenuTintColor`（`ReadBookMenuBarShared.kt:76-92`）三段：
   *
   * ```
   * menuConfig.readMenuBlurColorNight.takeIf { it != 0 && isNightTheme() }
   *   ?: menuConfig.readMenuBlurColor.takeIf { it != 0 && !isNightTheme() }
   *   ?: menuConfig.readMenuBlurColor.takeIf { it != 0 }
   * ```
   *
   * 第三段是兜底：**夜间但 `Night` 未设置时，仍回落日间的 `readMenuBlurColor`**。
   * KI-THEME3 第 9 条：r353 前缺第三段，夜间且 `Night` 为空时返回空串、丢掉了日间着色。
   * 空串表示两端都没设置。
   */
  readerMenuTintColor(): string {
    const day = this.readMenuBlurColor.trim();
    const night = this.readMenuBlurColorNight.trim();
    if (this.readerMenuIsNight() && night.length > 0) { return night; }
    if (!this.readerMenuIsNight() && day.length > 0) { return day; }
    return day.length > 0 ? day : '';
  }

  /**
   * 菜单前景色（文字与图标）。上游 `readMenuTextColor`（`ReadBookMenuBarShared.kt:107-115`）
   * 取日夜对应值，未设置时回落主题 `onSurface`；本地按菜单底色明暗反色充当该回落值。
   */
  readerMenuForeground(): string {
    const custom = this.readerMenuIsNight() ? this.readMenuTextColorNight : this.readMenuTextColor;
    if (custom.trim().length > 0) { return custom.trim(); }
    return this.readerMenuIsNight() ? '#D5C2C6' : '#3E3D3B';
  }

  /**
   * 菜单栏边框配置。上游 `readMenuBorderWidth`（`ReadBookConfig.kt:115` 夹 0–4）同时充当
   * 开关与宽度：`> 0` 才画描边（`SystemMenuPage.kt:398` 的 `borderEnabled`）；
   * 颜色取日夜对应值，未设置回落到前景色的半透明（上游回落 `outlineVariant`）。
   */
  readerMenuBorderSettings(): BorderOptions {
    const width = this.readerMenuBorderWidthPx();
    if (width <= 0) {
      return { width: 0 };
    }
    return { width: width, color: this.readerMenuBorderColorValue() };
  }

  /** 菜单描边宽度（夹 0–4，0 表示不画）。单独取值供子组件按标量传参。 */
  readerMenuBorderWidthPx(): number {
    return Math.max(0, Math.min(4, Math.round(this.readMenuBorderWidth)));
  }

  /** 菜单描边色（日夜对应值，未设置回落前景色半透明）。单独取值供子组件按标量传参。 */
  readerMenuBorderColorValue(): string {
    const custom = this.readerMenuIsNight() ? this.readMenuBorderColorNight : this.readMenuBorderColor;
    return custom.trim().length > 0 ? custom.trim() : this.readerMenuForegroundAlpha('73');
  }

  /** 菜单模糊半径（vp）。上游 `readMenuBlurRadius` 夹 0–32，0 表示不模糊。 */
  readerMenuBlurRadiusVp(): number {
    return Math.max(0, Math.min(32, Math.round(this.readMenuBlurRadius)));
  }

  /** 把 `#RRGGBB` / `#AARRGGBB` 折成 6 位 RGB；解析不了时按当前日夜取黑白。 */
  readerMenuRgb(color: string): string {
    const raw = color.trim().toUpperCase();
    if (/^#[0-9A-F]{6}$/.test(raw)) { return raw.substring(1); }
    if (/^#[0-9A-F]{8}$/.test(raw)) { return raw.substring(3); }
    return this.readerMenuIsNight() ? '000000' : 'FFFFFF';
  }

  /**
   * 给菜单色叠上 `readMenuBlurAlpha` 决定的不透明度。上游
   * `ReadBookMenuBarShared.kt:49-85` 的口径是 `(blurAlpha/100).coerceAtMost(0.6f)`，
   * 因此这里同样把上限压到 0.6，保证背后正文透得出来。
   * `delta` 供渐变用：第二段色再降一点不透明度，等价上游 `ReaderMenuTintStyle.Gradient`。
   */
  readerMenuTintAlphaString(color: string, delta: number = 0): string {
    // 上游 `ReadBookMenuBarTitle.kt:95-101` / `ReadBookMenuBar.kt:481-497`：拖滑块时把
    // 不透明度压到 `coerceAtMost(30)`，松手回到 `readMenuBlurAlpha`；两者都再夹一次 0.6 上限。
    const percent = this.menuSliderDragging
      ? Math.min(30, Math.max(0, Math.min(100, this.readMenuBlurAlpha)))
      : Math.max(0, Math.min(100, this.readMenuBlurAlpha));
    // 展开态：上游 `ReadBookMenuBar.kt:481-497` 把不透明度下限夹到 0.85，
    // 并且这条分支**先于**常态分支生效（拖滑块仍优先，展开时不压到 30%）。
    const alpha = !this.menuSliderDragging && this.readerMenuRouteExpanded()
      ? Math.max(this.readerMenuRouteFillAlphaFloor(), percent / 100)
      : Math.min(0.6, percent / 100);
    const effective = Math.max(0, alpha - delta);
    const channel = Math.round(effective * 255).toString(16).padStart(2, '0').toUpperCase();
    return '#' + channel + this.readerMenuRgb(color);
  }

  /** 给菜单前景色套一个固定 alpha 前缀（本地原先把 `#73`/`#B3` 半透明前景写死）。 */
  readerMenuForegroundAlpha(alphaHex: string): string {
    return '#' + alphaHex + this.readerMenuRgb(this.readerMenuForeground());
  }

  /**
   * 划词卡片的容器底色。
   * 上游取 `surfaceBright`，它在 `ReadBookColorTheme.kt:270-284` 的 `withReadSurfaceColors`
   * 里被改成「阅读背景色」；本地没有这个色位，按同一语义直接用纸色（`paperColor`）。
   * 其余两档（跟随系统 / 跟随菜单）上游回落到主题的 surfaceBright，本地用菜单底色近似，
   * 差别是「比正文背景亮一档还是暗一档」，验收只判卡片能不能从正文里分出来。
   */
  readerSelectionCardColor(): string {
    // 上游 ReadBookColorTheme.kt:270-284 的 withReadSurfaceColors 把 surfaceBright
    // 直接改写成 backgroundColor（阅读背景色），与 readBarStyle 无关，这里不再分叉。
    return this.paperColor;
  }

  /**
   * 当前是不是夜间。上游 `ReadStyleResolver.isNightTheme()`（`ReadStyleResolver.kt:57-59`）=
   * `ReadSessionState.isDarkThemeOverride ?: isNightThemeCompat`，而 `isNightThemeCompat`
   * 由 `AppShellSettings.themeMode` 决定（`"1"` 日 / `"2"` 夜 / 其余跟系统），**与纸色无关**。
   *
   * 本地 `readerNightMode` 的唯一来源是全局 `themeMode`（见 `pages/Index.ets:337` 的注释），
   * 与上游同口径，因此直接用它。KI-THEME3 第 7 条：r353 前按纸色亮度折算，
   * 导致「浅色纸 + 夜间主题」时菜单取日间色。
   */
  readerMenuIsNight(): boolean {
    return this.readerNightMode;
  }

  /**
   * 菜单文字阴影。对齐上游 `ReadBookMenuBarShared.kt:19`：
   * 黑色 12% 不透明、无偏移、模糊 12。`#1F000000` 的 0x1F = 31/255 ≈ 12%。
   * ArkUI 的 `.textShadow` 参数是（radius, color, offsetX, offsetY），radius 单位是 vp。
   */
  readerMenuTextShadow(): ShadowOptions {
    return { radius: 12, color: '#1F000000', offsetX: 0, offsetY: 0 };
  }

  /**
   * 标题栏胶囊的描边。上游 `ReadBookMenuBarTitle.kt:503-515` 的优先级是
   * 「有菜单边框配置线 > iconStyle == 2 的 1dp 线 > 无」。
   * `'73'` 是 45%，与上游 `onSurfaceVariant.copy(alpha = 0.45f)` 同口径。
   */
  readerTitleCapsuleBorder(): BorderOptions {
    // 直接重算宽度而不用 `configured.width > 0`：BorderOptions.width 的静态类型是
    // Length（number | string | Resource），取出来做数值比较在严格模式下不合法。
    const width = Math.max(0, Math.min(4, Math.round(this.readMenuBorderWidth)));
    if (width > 0) { return this.readerMenuBorderSettings(); }
    if (this.titleBarIconStyle === 2) {
      return { width: 1, color: this.readerMenuForegroundAlpha('73') };
    }
    return { width: 0 };
  }

  /**
   * 底栏背景填充色。对齐上游 `ReadBookMenuBarShared.kt:49-85` 的
   * `containerColor = surfaceColor.copy(alpha = (blurAlpha/100).coerceAtMost(0.6f))`：
   * 不透明度取 `readMenuBlurAlpha / 100`，并且**上限 0.6**，保证背后正文始终透得出来。
   */
  readerBottomBarFillColor(): string {
    // 上游 `ReadBookMenuBar.kt:1033-1040`：菜单栏底色恒取 `surfaceContainerHigh`，
    // 而 `surfaceContainerHigh` 在 `ReadBookColorTheme.kt:291-297` 被改写成「菜单背景色」
    // （`readMenuBgColor`/`Night`），即本地的 `readerMenuBaseColor()`。
    // `surfaceContainerLow`（= 容器色）是按钮与项容器的底色，不是菜单栏底色。
    return this.readerMenuTintAlphaString(this.readerMenuBaseColor());
  }

  /**
   * 底栏背景渐变。对齐上游 `ReaderMenuVisuals.kt:12-25` 的 `readerMenuSurfaceBrush`：
   * - `0` 填充（Fill）：两段同色，等于纯色；
   * - `1` 渐变：`Brush.verticalGradient` 在 Bottom 位置是 `[Transparent, opaque]`，
   *   即**上透下浓**（本地原先是上浓下淡，方向反了）。
   * 位置 0 在顶部、1 在底部，与上游 verticalGradient 的语义一致。
   */
  readerBottomBarGradient(): LinearGradientOptions {
    const base = this.readerMenuBaseColor();
    if (this.readMenuBottomBarBlurStyle !== 1) {
      const solid = this.readerMenuTintAlphaString(base);
      return {
        angle: 180,
        colors: [[solid, 0.0], [solid, 1.0]]
      };
    }
    // 上游第二段是 Color.Transparent（alpha 全 0），不是「再降 0.25」。
    const clear = '#' + '00' + this.readerMenuRgb(base);
    const opaque = this.readerMenuTintAlphaString(base);
    return {
      angle: 180,
      colors: [[clear, 0.0], [opaque, 1.0]]
    };
  }

  /** 底栏按钮表面是否加玻璃底色；上游 `readMenuBottomBarLiquidGlassButtons`（`ReadSettings.kt:101`）。 */
  readerBottomBarButtonGlassEnabled(): boolean {
    return this.readMenuBottomBarLiquidGlassButtons;
  }

  /** 底栏按钮外径。上游 `ReadBookMenuBarBottom.kt:245`：玻璃开关打开时 48，否则 40。 */
  readerBottomActionOuterSize(): number {
    return this.readerBottomBarButtonGlassEnabled() ? 48 : 40;
  }

  /**
   * 顶栏背景填充色。与底栏共用上游 `readMenuBlurAlpha`（`ReadSettings.kt:106`，
   * `ReadBookMenuBarShared.kt:49-85` 把不透明度上限夹到 0.6），因此直接复用同一折算。
   */
  readerTopBarFillColor(): string {
    // 同底栏：菜单栏底色是 `surfaceContainerHigh` = 菜单背景色（见 readerBottomBarFillColor）。
    return this.readerMenuTintAlphaString(this.readerMenuBaseColor());
  }

  /**
   * 顶栏背景渐变。对齐上游 `ReaderMenuVisuals.kt:12-25`：Top 位置是 `[opaque, Transparent]`，
   * 即**上浓下透**（这一档方向本来就对，但第二段应是全透明，不是降 0.25）。
   */
  readerTopBarGradient(): LinearGradientOptions {
    const base = this.readerMenuBaseColor();
    if (this.readMenuTopBarBlurStyle !== 1) {
      const solid = this.readerMenuTintAlphaString(base);
      return {
        angle: 180,
        colors: [[solid, 0.0], [solid, 1.0]]
      };
    }
    const opaque = this.readerMenuTintAlphaString(base);
    const clear = '#' + '00' + this.readerMenuRgb(base);
    return {
      angle: 180,
      colors: [[opaque, 0.0], [clear, 1.0]]
    };
  }

  /**
   * 顶栏按钮表面填充。对齐上游 `ReadBookMenuBarTitle.kt:1008-1016` 的
   * `readMenuIconButtonContainerColor(selected, iconStyle)`：`iconStyle == 1`（色调）时
   * 走 `surfaceContainerLow`，即本地的菜单容器色（`ReadBookColorTheme.kt:296`）；
   * 其余透明。选中态由 `readerMenuItemFill()` 接管。
   */
  readerTopBarButtonFillColor(selected: boolean = false): string {
    // 上游 `ReadBookMenuBarTitle.kt:1008-1014` 第一分支：选中一律 secondaryContainer，
    // 与 iconStyle 无关（选中优先于 iconStyle == 1 的 surfaceContainerLow）。
    if (selected) { return this.readerMenuSelectedFill(); }
    return this.titleBarIconStyle === 1 ? this.readerMenuContainerBaseColor() : 'Transparent';
  }

  /**
   * 顶栏按钮描边宽度。对齐上游 `ReadBookMenuBarTitle.kt:436`：
   * `iconStyle == 2`（描边）时未开液态玻璃才画 1vp 半透明边。
   */
  readerTopBarButtonBorderWidth(selected: boolean = false): number {
    // 上游 `ReadBookMenuBarTitle.kt:425-436` 的 when 第一分支：选中恒 1.5dp（secondary 色），
    // 排在「菜单边框配置线」与「iconStyle == 2 的 1dp 线」之前。
    if (selected) { return 1.5; }
    if (this.titleBarIconStyle !== 2) {
      return 0;
    }
    return this.readMenuTopBarLiquidGlassButtons ? 0 : 1;
  }

  /** 顶栏按钮是否用合并胶囊容器（上游 `readMenuTopBarMergeButtons`，`ReadBookMenuBarTitle.kt:973`）。 */
  readerTopBarMergeEnabled(): boolean {
    return this.readMenuTopBarMergeButtons;
  }

  /**
   * 顶栏按钮外径。上游 `ReadBookMenuBarTitle.kt:439-440`：
   * `outerSize = if (glassEnabled) 48.dp else 40.dp`，内层内容区恒 40。
   * 合并胶囊模式不受影响：上游 `MenuTitleBarMergedGlassButton` 的容器高度就是 40，
   * 外层若变 48 会撑破胶囊，所以合并模式下锁 40。
   */
  readerTopBarButtonOuterSize(): number {
    if (this.readerTopBarMergeEnabled()) { return 40; }
    return this.readMenuTopBarLiquidGlassButtons ? 48 : 40;
  }

  /**
   * 顶栏是否启用玻璃/雾化档。上游 `ReadBookMenuBarTitle.kt:1000-1006`：   * `readMenuTopBarHazeEnabled = hazeState != null && mode == Haze`，`blurRadius = readMenuBlurRadius`。
   * ArkUI 没有 haze 系统，2 档用「模糊半径翻倍」近似，不是等价实现。
   */
  readerTopBarBlurRadiusVp(): number {
    if (this.readMenuTopBarBlurMode === 0) { return 0; }
    return this.readMenuTopBarBlurMode === 2
      ? this.readerMenuBlurRadiusVp() * 2
      : this.readerMenuBlurRadiusVp();
  }

  /**
   * 底栏是否启用玻璃/雾化档。上游 `ReadBookMenuBar.kt:978-997`：
   * 非悬浮时液态玻璃档被强制降级成雾化档（`readMenuBottomBarEffectiveBlurMode`）。
   * 同样地，2 档用模糊翻倍近似 ArkUI 无 haze 的现状。
   */
  readerBottomBarBlurRadiusVp(): number {
    // 展开态：上游 `ReadBookMenuBar.kt:1011-1030` 的 `blurRadiusDp = if (expanded) 32 else null`
    // ——展开时半径固定 32，与 Main 态跟随 readMenuBlurRadius 的取值无关。
    if (this.readerMenuRouteExpanded()) { return this.readerMenuRouteBlurRadiusVp(); }
    const effective = (!this.readMenuFloatingBottomBar && this.readMenuBottomBarBlurMode === 1)
      ? 2 : this.readMenuBottomBarBlurMode;
    if (effective === 0) { return 0; }
    return effective === 2
      ? this.readerMenuBlurRadiusVp() * 2
      : this.readerMenuBlurRadiusVp();
  }

  /**
   * 顶栏是否走渐变模糊。上游 `ReadBookMenuBarTitle.kt:1000-1007` 的
   * `readMenuTopBarHazeEnabled` 只认 `mode == Haze`（顶栏不做液态玻璃降级），
   * 再经 `ReaderMenuVisualState.kt:23-41` 的 `isProgressiveBlur = effect == Haze && isGradient`，
   * 也就是「雾化档 + 渐变样式」两个条件同时成立才挂 `verticalGradient(1f, 0f)`。
   */
  readerTopBarProgressive(): boolean {
    return this.readMenuTopBarBlurMode === 2
      && this.readMenuTopBarBlurStyle === 1
      && this.readerTopBarBlurRadiusVp() > 0;
  }

  /**
   * 底栏是否走渐变模糊。上游 `ReadBookMenuBar.kt:976-982` 的
   * `readMenuBottomBarEffectiveBlurMode` 在非悬浮时把液态玻璃降级成雾化档，
   * 所以判定用降级后的档位；渐变样式仍取 `readMenuBottomBarBlurStyle`。
   * 方向与顶栏相反：`ReaderMenuEffects.kt:35-39` 底栏是 `verticalGradient(0f, 1f)`。
   */
  readerBottomBarProgressive(): boolean {
    const effective = (!this.readMenuFloatingBottomBar && this.readMenuBottomBarBlurMode === 1)
      ? 2 : this.readMenuBottomBarBlurMode;
    return effective === 2
      && this.readMenuBottomBarBlurStyle === 1
      && this.readerBottomBarBlurRadiusVp() > 0;
  }
}
