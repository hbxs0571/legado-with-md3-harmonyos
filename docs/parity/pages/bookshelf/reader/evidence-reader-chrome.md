# 阅读界面顶栏 / 底栏 / 系统栏避让 / 主界面底部导航 —— 逐条对照

- 本地仓库：`N:/HarmonyProjects/legado-with-md3-harmonyos` @ HEAD c0e6e9b（下文路径相对该仓库根）
- 上游仓库：`N:/HarmonyProjects/legado-with-MD3`（下文路径相对该仓库根，源码前缀 `app/src/main/java/io/legado/app/`）
- 所有行号均为本次实读（`awk 'NR>=a&&NR<=b{printf "%d:%s",NR,$0}'` / `grep -n`）的输出，非估算。

---

## 1. 阅读界面顶栏与状态栏的关系

### 上游事实

顶栏容器 `MenuTitleBar` 的根 `Column` 在属性链末尾无条件挂窗口 inset：

- `app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt:167-171`
  ```kotlin
  .windowInsetsPadding(
      WindowInsets.safeDrawing.only(
          WindowInsetsSides.Top + WindowInsetsSides.Horizontal
      )
  )
  ```
  即 **Top + Horizontal** 两个方向，且没有 `if` 条件、没有开关；同时吃顶部状态栏与左右（横屏挖孔）内缩。

- 顶栏最外层（`ReaderMenuAnimatedTop`）本身**不加**任何 inset，见 `app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBar.kt:159-187`（`Column { MenuTitleBar(...) ; if (position <= 1) FloatingIconRow(...) }`）。状态栏避让只在 `MenuTitleBar` 内部那一处。

- 标题行内容位置：`ReadBookMenuBarTitle.kt:174-179`
  ```kotlin
  Row(
      modifier = Modifier
          .fillMaxWidth()
          .padding(horizontal = 16.dp, vertical = 4.dp),
      verticalAlignment = Alignment.CenterVertically,
      horizontalArrangement = Arrangement.spacedBy(16.dp),
  )
  ```

- 返回按钮：`ReadBookMenuBarTitle.kt:186-193` `MenuTitleGlassButton(onClick = CloseReadBook, icon = Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.back))`；
  外框尺寸 `ReadBookMenuBarTitle.kt:439-440` `val outerSize = if (glassEnabled) 48.dp else 40.dp` / `val innerSize = 40.dp`，容器 `.size(outerSize)`（`:442-446`）；图标 `.size(20.dp)`（`:400`）。

**垂直位置换算（上游）**

| 元素 | 非玻璃档（outer 40dp） | 玻璃档（outer 48dp） |
|---|---|---|
| 返回按钮外框顶边 | safeDrawing.top + 4dp | safeDrawing.top + 4dp |
| 20dp 图标顶边 | safeDrawing.top + 14dp | safeDrawing.top + 18dp |

其中 safeDrawing.top 就是状态栏（含挖孔）高度，即**顶栏内容整体在状态栏之下**。

### 本地事实

- 顶栏挂载点：`entry/src/main/ets/pages/ReaderPage.ets:7272` `Column()` → `:7273` `Column()` → `:7274` `Row()`（标题行）。
- 返回按钮：`ReaderPage.ets:7275-7277`
  ```
  Stack({ alignContent: Alignment.Center }) {
    Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.readerMenuForeground())
  }.width(this.readerTopBarButtonOuterSize()).height(this.readerTopBarButtonOuterSize()).onClick(() => this.onBack())
  ```
  外径 `ReaderPage.ets:1387-1390` `readerTopBarButtonOuterSize()`：合并胶囊 → 40，否则 `readMenuTopBarLiquidGlassButtons ? 48 : 40`。
- 标题行 padding：`ReaderPage.ets:7300` `.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 4 })`。
- 顶栏容器属性链：`ReaderPage.ets:7329-7337`
  ```
  .width('100%')
  .backgroundColor(this.readMenuTopBarBlurStyle === 1 ? Color.Transparent : this.readerTopBarFillColor())   // 7332
  .linearGradient(this.readerTopBarGradient())                                                             // 7333
  .border(this.readerMenuBorderSettings())                                                                 // 7336
  .backdropBlur(this.readerMenuBlurRadiusVp())                                                             // 7337
  ```
  **整条链上没有任何 padding-top / safeArea / windowInsets 处理。**
- 反向验证（grep 全文件）：`ReaderPage.ets` 内 `appTopInset` 0 命中、`expandSafeArea` 0 命中、`safeArea` 0 命中。
- 对照：通用顶栏做了避让 —— `entry/src/main/ets/components/TopBar.ets:71` `@StorageProp('appTopInset') appTopInset: number = 0`，`:189-190` `.height(this.totalHeight() + this.appTopInset).padding({ top: this.appTopInset })`（注释 `:188`「高度加 appTopInset：多出来的这段就是状态栏让位」）。
  `appTopInset` 的生产者：`entry/src/main/ets/pages/Index.ets:761-769` `publishAppTopInset()` —— `:763` `w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM)`，`:764` `const topPx: number = area.visible ? area.topRect.height : 0`，`:765` `AppStorage.setOrCreate('appTopInset', this.getUIContext().px2vp(topPx))`，异常时置 0（`:767`）。
- 全屏前提：`entry/src/main/ets/entryability/EntryAbility.ets:93` `mainWindow.setWindowLayoutFullScreen(true).catch(() => {})` —— 应用是全屏布局，状态栏浮在页面之上。
- 正文容器也只吃用户设置：`ReaderPage.ets:7032-7037` `.padding({ left: 0, right: 0, top: this.paddingSettings.paddingTop, bottom: this.paddingSettings.paddingBottom })`，`paddingTop` 默认 5（`entry/src/main/ets/data/ReaderSettingsRepository.ets:126-127` `paddingTop: 5, paddingBottom: 4, paddingLeft: 22, paddingRight: 22`）。

**垂直位置换算（本地）**

| 元素 | 非玻璃档（outer 40vp） | 玻璃档（outer 48vp） |
|---|---|---|
| 返回按钮外框顶边 | 屏幕物理顶边 + 12vp | 屏幕物理顶边 + 12vp |
| 20vp 图标顶边 | 屏幕物理顶边 + 22vp | 屏幕物理顶边 + 26vp |

### 差异

1. **上游顶栏整体在状态栏之下（safeDrawing.top + 4dp），本地顶栏从屏幕物理顶边 + 12vp 开始，完全没有顶部 inset。** 状态栏高度典型 24–32vp > 12vp，所以本地返回按钮外框上沿有约 12–20vp 落在状态栏/挖孔区域内被系统图标压住；图标顶边 22vp 在状态栏 32vp 的机型上仍在状态栏内。
2. 上游同时吃 Horizontal inset（横屏左右挖孔），本地顶栏左右恒为 16vp（`ReaderPage.ets:7300`），没有左右安全区内缩。
3. 同一个 App 里，通用页面顶栏（`TopBar.ets:189-190`）用 `appTopInset` 做了状态栏让位，阅读页顶栏（`ReaderPage.ets:7272-7337`）没做 —— 不是「整体未适配」，而是**阅读页单点缺失**。
4. 上游顶栏内容顶端到按钮的间距是 4dp（`ReadBookMenuBarTitle.kt:177` 的 `vertical = 4.dp`），本地是 12vp（`ReaderPage.ets:7300`）——本地把「本应给状态栏的留白」写成了固定 12vp，数值也对不上（4dp ≠ 12vp）。

---

## 2. 本地 applyReaderDisplayCutout() 读了哪些 AvoidArea 类型与方向

### 上游事实

上游没有同名的「只读缺口」函数，缺口与系统栏在同一个策略里统一算：

- `app/src/main/java/io/legado/app/ui/book/read/ReaderContentAvoidancePolicy.kt:18-48`
  ```kotlin
  val statusPlaceholderGone = hideStatusBar || inMultiWindow      // :37
  val navPlaceholderGone = hideNavigationBar || inMultiWindow     // :38
  val cutout = if (paddingDisplayCutouts) insets else SystemBarInsets()  // :39
  left   = cutout.cutoutLeftPx                                    // :41
  top    = (if (statusPlaceholderGone) 0 else statusBarTopPx) +
           (if (statusPlaceholderGone) cutout.cutoutTopPx else 0) // :42-43
  right  = cutout.cutoutRightPx                                   // :44
  bottom = (if (navPlaceholderGone) 0 else insets.navigationBarBottomPx) +
           cutout.cutoutBottomPx                                  // :45-46
  ```
  —— 五个方向全有：left / top / right / bottom，且 top 与 bottom 还叠加状态栏、导航栏高度。
- 数据来源：`app/src/main/java/io/legado/app/ui/book/read/ReadBookRouteScreen.kt:1028-1043` `sampleReaderSystemBarInsets`：
  `:1034-1035` `statusBarTopPx = rootInsets?.getInsetsIgnoringVisibility(WindowInsetsCompat.Type.statusBars())?.top ?: 0`；
  `:1036-1037` `navigationBarBottomPx = ...getInsetsIgnoringVisibility(WindowInsetsCompat.Type.navigationBars())?.bottom ?: 0`；
  `:1038-1041` cutoutLeftPx / cutoutTopPx / cutoutRightPx / cutoutBottomPx。
- 调用点：`ReadBookRouteScreen.kt:190-197` `val readerContentPadding = ReaderContentAvoidancePolicy.padding(insets = readerSystemBarInsets, hideStatusBar = ..., hideNavigationBar = ..., paddingDisplayCutouts = ..., inMultiWindow = ...)`。
- 缺口只在「状态栏占位消失」时才避让顶部：`ReaderContentAvoidancePolicy.kt:42-43`。

### 本地事实

`entry/src/main/ets/pages/ReaderPage.ets:1241-1265`：

```
1241:  private applyReaderDisplayCutout(): void {
1247:        area = targetWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
1252:      if (area === undefined || area.visible !== true) {
1253:        this.readerDisplayCutoutLeft = 0;
1254:        this.readerDisplayCutoutRight = 0;
1255:        this.readerDisplayCutoutBottom = 0;
1256:      } else {
1259:        this.readerDisplayCutoutLeft = Math.max(0, uiContext.px2vp(area.leftRect.width));
1260:        this.readerDisplayCutoutRight = Math.max(0, uiContext.px2vp(area.rightRect.width));
1261:        this.readerDisplayCutoutBottom = Math.max(0, uiContext.px2vp(area.bottomRect.height));
1262:      }
1263:      if (this.readerWindowActive) { this.rebuildReaderPages(); }
```

- 读的 AvoidArea 类型：**只有 `window.AvoidAreaType.TYPE_CUTOUT`**（`:1247`）。
- 读的方向：**只有 leftRect.width（`:1259`）、rightRect.width（`:1260`）、bottomRect.height（`:1261`）**。
- **缺 topRect**（顶部缺口不读）、**缺 `TYPE_SYSTEM`**（状态栏）、**缺 `TYPE_NAVIGATION_INDICATOR`**（手势条）。
- 代码注释自己承认了：`ReaderPage.ets:1235-1239`「顶部不在这里避让：状态栏占位已盖住顶部缺口」——但第 1 问已证明阅读页并没有状态栏占位。
- 消费点：`ReaderPage.ets:4487-4489` `readerCutoutLeftInset()`、`:4491-4493` `readerCutoutRightInset()`、`:4495-4497` `readerCutoutBottomInset()`，三者均为 `return this.paddingDisplayCutouts ? this.readerDisplayCutoutX : 0;`；`:4476-4479` `getBodyContentWidth()` 扣左右；`:4512-4515` `getBodyContentHeight()` 扣 bottom；`:5989` 排版左侧 `context.vp2px(this.paddingSettings.paddingLeft + this.readerCutoutLeftInset())`。
- 开关默认关：`entry/src/main/ets/data/ReaderSettingsRepository.ets:892` `paddingDisplayCutouts: false`（上游同默认：`app/src/main/java/io/legado/app/domain/model/settings/ReadSettings.kt:11` `val paddingDisplayCutouts: Boolean = false`）。

### 差异

1. 上游读 **statusBars.top + navigationBars.bottom + 缺口四方向**（`ReadBookRouteScreen.kt:1034-1041`），本地只读 **缺口三方向**，**top 与导航条高度两个分量整体缺失**。
2. 上游顶部避让有一条明确规则「状态栏占位消失时才让顶部缺口」（`ReaderContentAvoidancePolicy.kt:42-43`），本地直接不读 topRect（`ReaderPage.ets:1247-1261`），等于把这条规则实现成了「顶部永不避让」。
3. 上游有 `inMultiWindow` 分支（分屏时占位失效，`ReaderContentAvoidancePolicy.kt:37-38`），本地完全没有分屏判断。
4. 本地三方向的值在 `area.visible !== true` 时归零（`:1252-1256`），上游不依赖 visible 标志，而是依赖 `paddingDisplayCutouts` 开关 + 具体 inset 值。

---

## 3. 顶栏与底栏的背景视觉

### 上游事实

**底色（readMenuColors）** —— `app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBar.kt:1032-1044`：

```kotlin
val themeBackground = LegadoTheme.colorScheme.surfaceContainerHigh   // :1034
val themeContent = LegadoTheme.colorScheme.onSurface                // :1035
when (readBarStyle) {
    2 -> ReadMenuColors(surfaceContainerHigh, LegadoTheme.colorScheme.primary)  // :1037-1040
    else -> ReadMenuColors(themeBackground, themeContent)                       // :1042
}
```

**面板填充（readerMenuSurfaceBrush）** —— `app/src/main/java/io/legado/app/ui/widget/components/reader/ReaderMenuVisuals.kt:12-28`：
Fill → `SolidColor(opaque)`（`:19`）；Gradient → `Brush.verticalGradient`，`ReaderMenuPlacement.Top -> listOf(opaque, transparent)`（`:24`）、`ReaderMenuPlacement.Bottom -> listOf(transparent, opaque)`（`:25`）。

**底栏不透明度（fill alpha）** —— `ReadBookMenuBar.kt:482-498`：
```kotlin
val menuSurfaceAlpha = state.menuConfig.readMenuBlurAlpha.coerceIn(0, 100)   // :482
val dragMenuAlpha = menuSurfaceAlpha.coerceAtMost(30)                        // :484
// bottomBarFillAlpha 三档：
isSliderDragging -> dragMenuAlpha / 100f                                     // :491
expanded         -> (menuSurfaceAlpha / 100f).coerceAtLeast(0.85f)           // :493
else             -> menuSurfaceAlpha / 100f                                  // :495
```
（200ms tween，`:496`）

**顶栏不透明度** —— `ReadBookMenuBarTitle.kt:95-113`：
`topBarSurfaceAlpha = readMenuBlurAlpha.coerceIn(0, 100)`（`:95`）、`dragTopBarAlpha = topBarSurfaceAlpha.coerceAtMost(30)`（`:96`）、`topBarAlpha = animatedTopBarAlpha / 100f`（`:102`）、`topBarTintColor = readMenuTintColor(...) ?: colors.background`（`:111-113`）。

**底栏绘制** —— `ReadBookMenuBar.kt:562-586`：非 glass/haze 时 `.clip(surfaceShape).background(readerMenuSurfaceBrush(style, placement = Bottom, color, alpha = bottomBarFillAlpha))`；
描边 `:587-605` `.drawWithCache` + `Stroke(width = strokeWidthPx * 2)`，条件 `if (bottomBarBorderWidth > 0)`；
Surface 本体 `:606-608` `Surface(shape = surfaceShape, color = Color.Transparent, contentColor = colors.content)`。

**顶栏绘制** —— `ReadBookMenuBarTitle.kt:135-151` `.background(readerMenuSurfaceBrush(placement = Top, color = topBarTintColor, alpha = topBarAlpha))`；描边 `:154-166` `if (topBarBorderWidth > 0 && !useTitleCapsule)` 才 `drawBehind { drawLine(...) }`（只画底边一条线）。

**液态玻璃（readMenuLiquidGlass）** —— `app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarShared.kt:38-82`：
`containerColor = surfaceColor.copy(alpha = (blurAlpha.coerceIn(0, 100) / 100f).coerceAtMost(0.6f))`（`:53-55`，**上限 0.6**）；`lensRadius = readMenuLensRadius.dp`（`:78`）；配合 `app/src/main/java/io/legado/app/ui/widget/components/reader/ReaderMenuGlass.kt:25-27` `readerMenuLiquidGlassAvailable(backdrop) = backdrop != null && SDK_INT >= TIRAMISU`。
**液态玻璃在主路由永远不生效**：`ReadBookMenuBar.kt:976-986` `if (!isFloating && mode == LiquidGlass) Haze else mode`；`:988-999` `readMenuBottomBarLiquidGlassEnabled = isFloating && effective == LiquidGlass && available`。

默认值：`app/src/main/java/io/legado/app/domain/model/settings/ReadSettings.kt:103-106` `readMenuTopBarBlurStyle = ReadMenuBlurStyle.Solid`（`:103`）、`readMenuBottomBarBlurStyle = Solid`（`:104`）、`readMenuBlurRadius = 24`（`:105`）、`readMenuBlurAlpha = 85`（`:106`）；`:98`/`:101` 两个 LiquidGlassButtons 均 false。

### 本地事实

- `ReaderPage.ets:1329-1332` `readerTopBarFillColor(): string { return this.readerMenuTintAlphaString(this.readerMenuBaseColor()); }`
- `ReaderPage.ets:1282-1288` `readerBottomBarFillColor(): string { return this.readerMenuTintAlphaString(this.readerMenuBaseColor()); }`（同式）
- `ReaderPage.ets:1338-1353` `readerTopBarGradient()`：`readMenuTopBarBlurStyle !== 1` → 两段同色实色（`:1341-1345`）；`=== 1` → `angle: 180, colors: [[opaque, 0.0], [clear, 1.0]]`（`:1349-1352`，上浓下透）
- `ReaderPage.ets:1297-1313` `readerBottomBarGradient()`：`!== 1` → 两段同色（`:1300-1304`）；`=== 1` → `[[clear, 0.0], [opaque, 1.0]]`（`:1309-1312`，上透下浓）
- `ReaderPage.ets:1556-1566` `readerMenuTintAlphaString()`：
  ```
  1559:    const percent = this.menuSliderDragging
  1560:      ? Math.min(30, Math.max(0, Math.min(100, this.readMenuBlurAlpha)))
  1561:      : Math.max(0, Math.min(100, this.readMenuBlurAlpha));
  1562:    const alpha = Math.min(0.6, percent / 100);
  ```
  —— 与上游 `coerceAtMost(30)` + `coerceAtMost(0.6f)` 同构。
- `ReaderPage.ets:1442-1454` `readerMenuBaseColor()`：tint 优先（`:1445-1446`）→ `readBarStyle === 1` 用 `paperColor`（`:1447`）→ `readBarStyle === 2` 用自定义或强调色（`:1448-1452`）→ 夜 `#000000` / 日 `#FFFFFF`（`:1453`）。
- `ReaderPage.ets:1525-1535` `readerMenuBorderSettings()`：宽度 `Math.max(0, Math.min(4, Math.round(this.readMenuBorderWidth)))`（`:1526`），颜色自定义或 `readerMenuForegroundAlpha('73')`（`:1531-1533`）。
- `ReaderPage.ets:1538-1540` `readerMenuBlurRadiusVp()`：`Math.max(0, Math.min(32, Math.round(this.readMenuBlurRadius)))`。
- 顶栏容器 `ReaderPage.ets:7329-7337`：backgroundColor + linearGradient + border + backdropBlur 四件套（无 blur mode 分支）。
- 底栏容器 `ReaderPage.ets:7463-7479`：`.width(this.readMenuFloatingBottomBar ? '92%' : '100%')`（`:7463`）、`.alignSelf(ItemAlign.Center)`（`:7464`）、`.padding({ left: 8, right: 8, top: 12, bottom: 0 })`（`:7465`）、backgroundColor（`:7467`）/linearGradient（`:7468`）/border（`:7471`）/backdropBlur（`:7472`）、borderRadius 上两角恒为 `readMenuBottomCornerRadius`、下两角仅悬浮时给（`:7473-7478`）、`.margin({ bottom: this.readMenuFloatingBottomBar ? 16 : 0 })`（`:7479`）。
- 本地默认：`readMenuFloatingBottomBar = true`（`ReaderPage.ets:298`）、`readMenuBottomCornerRadius = 32`（`:296`）、`readMenuBlurAlpha = 85`（`:306`）、`readMenuBlurRadius = 24`（`:358`）、`readMenuBorderWidth = 1`（`:352`）、`readMenuTopBarBlurStyle = 0`（`:328`）、`readMenuBottomBarBlurStyle = 0`（`:302`）—— 与上游 `ReadSettings.kt:94-106` 的 32/true/85/24/1/Solid/Solid 同值。

**本地是否已改成「带颜色的半透明面板」？—— 是，且没有液态玻璃。**

- `grep -n "iquidGlass" ReaderPage.ets` 命中 8 行：`:303-304`、`:329-330`、`:371-372` 三个 **@Prop 声明**；`:1317` `readerBottomBarButtonGlassEnabled()` 返回 `readMenuBottomBarLiquidGlassButtons`；`:1373` `readerTopBarButtonBorderWidth()` 的 `? 0 : 1`；`:1389` `readerTopBarButtonOuterSize()` 的 `? 48 : 40`；`:3854` `.backgroundColor(this.readMenuFloatingIconLiquidGlass ? this.readerMenuForegroundAlpha('1F') : '#00000000')`。
- 这三个开关**只影响按钮**，不影响面板。
- 面板本身只有 `backgroundColor + linearGradient + border + backdropBlur`（顶 `7329-7337`、底 `7463-7479`），**没有任何 drawBackdrop / vibrancy / lens / Highlight 之类的液态玻璃绘制**。
- 即：本地是「带颜色的半透明面板」，与上游**非玻璃档**（`ReadBookMenuBar.kt:562-586` 的 Fill/Gradient brush）同构。

### 差异

1. **液态玻璃整体缺位**：上游有 `readMenuLiquidGlass`（`ReadBookMenuBarShared.kt:38-82`，0.6 alpha 上限 + lensRadius）与 haze 档（`ReadBookMenuBar.kt:976-986` 主路由强制降级为 Haze）；本地只有 backdropBlur，没有 glass/haze 分支 —— `readMenuTopBarBlurMode`（`ReaderPage.ets:326`）、`readMenuBottomBarBlurMode`（`:300`）两个 @Prop **声明了但全文件无读取点**（grep 只命中声明行）。
2. 上游面板描边是 `Stroke(width = strokeWidthPx * 2)`（`ReadBookMenuBar.kt:587-605`），本地是 `.border(this.readerMenuBorderSettings())` 的单线（`ReaderPage.ets:7336`/`:7471`），宽度语义差一倍。
3. 上游顶栏描边**只画底边一条线**且胶囊模式下不画（`ReadBookMenuBarTitle.kt:154-166`）；本地是四边全包 border（`ReaderPage.ets:7336`），没有 `useTitleCapsule` 抑制条件。
4. 上游底栏有 `expanded → alpha 至少 0.85` 一档（`ReadBookMenuBar.kt:493`），本地 `readerMenuTintAlphaString` 只有「拖动压到 30 / 平时 readMenuBlurAlpha」两档（`ReaderPage.ets:1559-1562`），**缺 expanded 档**。
5. 上游底栏在非悬浮时会把面板延伸到导航栏（`extendSurfaceToNavigationBar`，`ReadBookMenuBar.kt:452`，bottomPadding = navBarHeight + 16dp，`:629`/`:641`）；本地底栏 margin bottom 恒为 16 或 0（`ReaderPage.ets:7479`），无 navBarHeight 分量。

---

## 4. 底栏阅读进度条

### 上游事实

- 位置与容器：`app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt:161-200`，`AnimatedVisibility(visible = state.menuConfig.readSliderMode != "1")`（`:161`）只包中间这一段；
  行容器 `:162-169` `.fillMaxWidth().padding(vertical = 4.dp).padding(horizontal = 16.dp)` + `Arrangement.spacedBy(8.dp)`（`:168`）。
- 上一章/下一章按钮：`:170-178` `BottomBarGlassIconButton(icon = Icons.AutoMirrored.Filled.ArrowBack, contentDescription = stringResource(R.string.previous_chapter))`；`:199-200` `Icons.AutoMirrored.Filled.ArrowForward`。
- 滑块本体：`:180-197`
  ```kotlin
  ReadMenuSlider(
      value = sliderValue.coerceIn(0f, sliderMax),
      onValueChange = ::updateSliderValue,
      onValueChangeFinished = { commitSliderValue(sliderValue) },
      onValueCommit = ::commitSliderValue,
      valueRange = 0f..sliderMax,
      steps = (seekMax - 1).coerceAtLeast(0),
      enabled = seekMax > 0,
      glassThumbEnabled = buttonGlassEnabled,
      modifier = Modifier.weight(1f).padding(horizontal = 8.dp),
  )
  ```
- **组件是什么**：`app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTool.kt:66-111` `ReadMenuSlider`：
  `if (glassThumbEnabled && backdrop != null)` → `ReadMenuLiquidSlider`（`:81-97`）；否则 `BaseReaderMenuSlider(value, onValueChange, modifier = modifier.padding(horizontal = 5.dp), ...)`（`:101-111`）。
  `BaseReaderMenuSlider` 走 `app/src/main/java/io/legado/app/ui/widget/components/reader/ReaderMenuPrimitives.kt:108-131` → `AppSlider`（`:120-130`）；`app/src/main/java/io/legado/app/ui/widget/components/AppSlider.kt:13-50` 里 `ThemeResolver.isMiuixEngine(composeEngine)` → `MiuixSlider`（`:29-38`），否则 M3 `Slider`（`:39-49`），**两者都只传 value/onValueChange/modifier/enabled/valueRange/steps/onValueChangeFinished，没有 trackThickness / thumb 尺寸**，即非玻璃档的 track/thumb 全是组件默认值。
  **玻璃档是自绘**：`ReadBookMenuBarTool.kt:114-322` `ReadMenuLiquidSlider` 用 `drawBackdrop` + `drawRect` 自己画轨道和拇指，不是 M3 Slider，也不是 Canvas 逐帧重绘的进度条。
- **track**：`ReadBookMenuBarTool.kt:130` `trackColor = LegadoTheme.colorScheme.surfaceContainerLow`；高度 `:240-241` `.height(6f.dp).fillMaxWidth()`；强调色 `:129` `accentColor = LegadoTheme.colorScheme.secondary`。
- **thumb**：`:131-132` `thumbColor = Color.White.copy(alpha = 0.9f).compositeOver(LegadoTheme.colorScheme.surfaceContainerLow)`；尺寸 `:320` `.size(40f.dp, 24f.dp)`（**40×24dp 胶囊**）；按下放大 `:178` `pressedScale = 1.5f`；禁用态 `:133` `enabledAlpha = 0.38f`。
- **拖动预览 / 提交**：`ReadBookMenuBarBottom.kt:96-106` `commitSliderValue` —— 松手时才 `if (progressBarBehavior == "page") SkipToPage(target) else SeekToChapter(target)`；
  `:108-119` `updateSliderValue` —— 拖动过程中 **`if (progressBarBehavior == "page")` 且目标变化就立即 `SkipToPage(target)` 预览**；
  `:121-127` `LaunchedEffect` 同步外部 seek。
  `ReadBookMenuBarTool.kt:180-183` `onDragStopped` 才 commit、`:184-193` onDrag 只 onValueChange、`:230-238` 点击直接 commit。

### 本地事实

`entry/src/main/ets/pages/ReaderPage.ets:7360-7417`：

- 上一章：`:7363-7366` `Stack({ alignContent: Alignment.Center }) { Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.readerMenuForeground()) }.width(this.readerBottomActionOuterSize()).height(this.readerBottomActionOuterSize())`
- 进度条开关：`:7367` `if (this.readSliderMode !== '1')`
- 组件：`:7369-7375`
  ```
  Slider({
    value: this.sliderProgressIndex,
    min: 0,
    max: Math.max(0, this.getProgressSliderMaximum()),
    step: 1,
    style: SliderStyle.InSet
  })
  ```
  —— **ArkUI 系统 Slider 组件**，不是自绘。
- track / thumb 取值：`:7376` `.width('100%').height(40)`；`:7382` `.selectedColor(this.readerMenuAccentTint()).trackColor(this.readerMenuForegroundAlpha('33'))`；`:7383` `.blockColor(this.readerMenuAccentTint())`；`:7384` `.trackThickness(6)`；`:7385` `.blockSize({ width: 14, height: 14 })`；`:7386` `.showSteps(true).stepColor(this.readerMenuAccentTint()).stepSize(3)`；`:7390` `.accessibilityText(this.getProgressAccessibilityText())`。
- 提交/预览：`:7391-7410` onChange 三分支 —— `:7395-7398` `pageAnimation === 3` 时只在 `End`/`Click` 提交；`:7399-7406` `isPageProgressMode()` 时立即定位并 `paintReaderCanvas()`（预览）；`:7407-7409` 其余在 `End`/`Click` 调 `onSelectChapterIndex(index)`。
- 行容器：`:7417` `.width('100%').height(this.readerBottomActionOuterSize()).padding({ left: 8, right: 8 })` —— **没有 vertical padding**（上游是 `vertical = 4.dp`），左右 8vp（上游 16dp），也没有 `spacedBy(8.dp)` 的等价间距（上一章按钮与滑块直接相邻）。

### 差异

1. **组件不同**：上游玻璃档是自绘胶囊滑块（`ReadBookMenuBarTool.kt:114-322`，drawBackdrop + drawRect），非玻璃档是 M3/Miuix Slider；本地一律是 ArkUI 系统 `Slider`（`ReaderPage.ets:7369-7375`），没有自绘档。
2. **thumb 形态差异最大**：上游玻璃档 40×24dp 白色胶囊（`ReadBookMenuBarTool.kt:320`/`:131-132`）、按下放大 1.5×（`:178`）；本地 `blockSize({ width: 14, height: 14 })`（`ReaderPage.ets:7385`）—— 14×14 圆点，且没有按下放大。
3. **track 颜色不同**：上游玻璃档 `surfaceContainerLow`（`ReadBookMenuBarTool.kt:130`）；本地 `readerMenuForegroundAlpha('33')`（`ReaderPage.ets:7382`，前景色 20% alpha，源码注释 `:7380-7381` 自称「近似不是等价」）。track 厚度相同（`ReadBookMenuBarTool.kt:240-241` 的 6f.dp vs `ReaderPage.ets:7384` 的 6）。
4. 本地多了 `.showSteps(true).stepColor(...).stepSize(3)`（`:7386`），上游玻璃档没有步进点。
5. 行内边距不一致：上游 `padding(vertical = 4.dp, horizontal = 16.dp)` + `spacedBy(8.dp)`（`ReadBookMenuBarBottom.kt:162-169`）；本地 `padding({ left: 8, right: 8 })`（`ReaderPage.ets:7417`），垂直 0、左右各少 8vp、无项间距。
6. 预览行为本地反而更接近上游：上游 `progressBarBehavior == "page"` 拖动即 `SkipToPage` 预览、松手才最终 commit（`ReadBookMenuBarBottom.kt:96-119`）；本地 `isPageProgressMode()` 分支也是拖动即定位（`ReaderPage.ets:7399-7406`），其余两档只在 End/Click 提交（`:7395-7398`/`:7407-7409`）。

---

## 5. 底栏按钮行

### 上游事实

- 布局：`app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt:250-289` `HorizontalPager`，每页 `Column` `.padding(horizontal = 16.dp).padding(bottom = toolButtonsBottomPadding)`（`:258-261`）、`Arrangement.spacedBy(12.dp)`（`:257`）、行内 `Arrangement.SpaceBetween`（`:267`）。
- **外框尺寸**：`:280-282` `modifier = Modifier.width(if (buttonGlassEnabled) 48.dp else 40.dp)` —— 玻璃开 48dp / 关 40dp。
  按钮自身的实际尺寸由 `ReadMenuGlassButtonSurface` 决定：`ReadBookMenuBarTitle.kt:439-440` `val outerSize = if (glassEnabled) 48.dp else 40.dp` / `val innerSize = 40.dp`。
- 底部留白：`ReadBookMenuBarBottom.kt:78` `val toolButtonsBottomPadding = if (buttonGlassEnabled) 6.dp else 0.dp`。
- **图标尺寸**：`ReadBookMenuBarTool.kt:402-407` `AppIcon(imageVector = button.icon, contentDescription = null, modifier = Modifier.size(20.dp), tint = tint)` —— 20dp；自定义图标 `:409-416` `AsyncImage(... .size(36.dp).clip(CircleShape))`。
- **文字字号**：`ReadBookMenuBarTool.kt:375-386`
  ```kotlin
  AppText(
      text = button.description,
      style = LegadoTheme.typography.labelSmall.copy(shadow = menuTextShadow),
      color = labelColor,
      maxLines = 1,
      modifier = Modifier.wrapContentWidth(align = Alignment.CenterHorizontally, unbounded = true),
  )
  ```
  `labelSmall` 的具体 sp 值：`app/src/main/java/io/legado/app/ui/theme/Typography.kt:38` `labelSmall = miuixStyles.footnote2,  // 11.sp`。
  **`unbounded = true`** —— 文字可横向溢出父宽，不被 40/48dp 的按钮宽度裁剪。
- 图标与文字间距：`ReadBookMenuBarTool.kt:374` `Spacer(Modifier.height(2.dp))`。
- 文字开关默认：`ReadSettings.kt:89` `val readMenuIconShowText: Boolean = false`。
- 角标：`ReadBookMenuBarTool.kt:418-431` `.align(Alignment.TopEnd).background(LegadoTheme.colorScheme.error, RoundedCornerShape(8.dp)).padding(horizontal = 4.dp, vertical = 1.dp)` + `labelSmall`（`:428`）。

### 本地事实

- `ReaderPage.ets:1321-1323`
  ```
  private readerBottomActionOuterSize(): number {
    return this.readerBottomBarButtonGlassEnabled() ? 48 : 40;
  }
  ```
  `:1316-1318` `readerBottomBarButtonGlassEnabled(): boolean { return this.readMenuBottomBarLiquidGlassButtons; }`
  —— 48/40 与上游数值一致。
- 调用点：`:7438` `outerSize: this.readerBottomActionOuterSize()`；`:7441` `.width(this.readerBottomActionOuterSize())`；`:7452-7454` Swiper 高度 `(this.showBottomActionText ? this.readerBottomActionOuterSize() + 24 : this.readerBottomActionOuterSize() + 8) * Math.max(1, Math.min(2, this.bottomRowCount)) + ReaderPage.BOTTOM_ACTION_PADDING`（`:589` `BOTTOM_ACTION_PADDING = 21`）；`:7458` `.padding({ left: 8, right: 8, top: 4, bottom: 17 })`。
- `struct ReaderBottomAction`：`ReaderPage.ets:8061-8118`
  - `:8080` `@Prop outerSize: number = 40`
  - `:8097` `}.width(this.outerSize).height(this.outerSize)`
  - `:8098` `.backgroundColor(this.active ? this.itemFillSelected : this.itemFill)`
  - `:8099` `.border({ width: this.iconStyle === 2 ? 1 : 0, color: this.menuForegroundAlpha })`
  - `:8100` `.borderRadius(this.outerSize / 2)`
  - 图标 `:8087` `ReaderControlGlyph({ kind: this.kind, glyphSize: 20, ... })` —— **20vp**（与上游 20dp 同值）
  - 角标 `:8091-8095` `Text(`${this.badgeCount}`).fontSize(9).fontColor('#FFFFFF').backgroundColor('#B3261E').borderRadius(8).padding({ left: 4, right: 4, top: 1, bottom: 1 }).align(Alignment.TopEnd)`
  - **文字**：`:8106-8112` `Text(this.label).fontSize(10).fontColor(this.menuForeground).maxLines(1).textAlign(TextAlign.Center).width('100%').margin({ top: 2 })` —— **写死 10vp**
  - 源码注释自己承认了差异：`:8102-8105`「上游 `ReadBookMenuBarTool.kt:355-364`：`labelSmall` = 11sp，单行、居中。上游那层还带 `unbounded = true`（文字可横向溢出父宽），ArkUI 没有等价物…… 实测 11 号在 40vp 按钮里『自动翻页』只能显示三个字（被裁），退到 10 号。」
  - 外层 `:8114` `.layoutWeight(1).padding({ top: 3, bottom: 3 })`

### 差异

1. **外框尺寸一致**：本地 `readerBottomActionOuterSize()` 返回 48/40（`ReaderPage.ets:1321-1323`），上游 `Modifier.width(if (buttonGlassEnabled) 48.dp else 40.dp)`（`ReadBookMenuBarBottom.kt:280-282`）与 `outerSize`（`ReadBookMenuBarTitle.kt:439`）同为 48/40。
2. **图标尺寸一致**：两边都是 20（本地 `ReaderPage.ets:8087` glyphSize 20 / 上游 `ReadBookMenuBarTool.kt:405` `Modifier.size(20.dp)`）。
3. **文字字号差 1vp 且写死**：上游 `labelSmall` = **11sp**（`Typography.kt:38`），本地写死 **10vp**（`ReaderPage.ets:8107`）。本地注释（`:8102-8105`）说明原因是 40vp 定宽装不下「自动翻页」，退到 10。
4. **`unbounded = true` 缺失**：上游文字可横向溢出按钮宽度（`ReadBookMenuBarTool.kt:384`），本地 `maxLines(1)` + `width('100%')`（`ReaderPage.ets:8109-8111`）在 40vp 内会被裁；ArkUI 无等价属性（本地注释 `:8103` 已注明）。
5. 图标与文字间距：上游 `Spacer(Modifier.height(2.dp))`（`ReadBookMenuBarTool.kt:374`），本地 `.margin({ top: 2 })`（`ReaderPage.ets:8112`）—— 数值都是 2，但上游是独立 Spacer 参与 Column 布局。
6. 行内边距不一致：上游每页 `.padding(horizontal = 16.dp).padding(bottom = toolButtonsBottomPadding)` + `spacedBy(12.dp)`（`ReadBookMenuBarBottom.kt:257-261`，`toolButtonsBottomPadding` = 玻璃 6dp / 非玻璃 0dp，`:78`）；本地 `.padding({ left: 8, right: 8, top: 4, bottom: 17 })`（`ReaderPage.ets:7458`）—— 左右 8vp vs 16dp、底部 17vp 固定 vs 0/6dp。
7. 角标字号：上游用 `labelSmall` = 11sp（`ReadBookMenuBarTool.kt:428`），本地写死 `fontSize(9)`（`ReaderPage.ets:8092`）。

---

## 6. 主界面底部导航栏

### 上游事实

- 容器：`app/src/main/java/io/legado/app/ui/widget/components/navigation/AppNavigationBar.kt:45-109` `AppNavigationBar(...)`。
  **没有 height 修饰符**（高度由 `ShortNavigationBar` / `MiuixNavigationBar` 决定），也**没有任何 windowInsetsPadding**（对该文件 grep `navigationBars`/`statusBars`/`safeDrawing`/`windowInsetsPadding` 全部 0 命中）。
- 背景计算：
  ```kotlin
  val opacity = (themeSettings.bottomBarOpacity.coerceIn(0, 100)) / 100f   // :60
  // Miuix 分支
  val baseColor = if (hasCustomSecondary) Color(customSecondaryColor) else
      GlassDefaults.glassColor(noBlurColor = MiuixTheme.colorScheme.surface,
                               blurAlpha = GlassDefaults.TransparentAlpha)  // :72-80
  val finalColor = baseColor.copy(alpha = (baseColor.alpha * opacity).coerceIn(0f, 1f))  // :81
  MiuixNavigationBar(modifier = modifier.then(hazeModifier), color = finalColor, mode = miuixMode, content = content)  // :83-88
  // M3 分支
  val baseColor = if (hasCustomSecondary) Color(customSecondaryColor) else
      GlassDefaults.glassColor(noBlurColor = BottomAppBarDefaults.containerColor,
                               blurAlpha = GlassDefaults.TransparentAlpha)  // :90-98
  val finalColor = baseColor.copy(alpha = (baseColor.alpha * opacity).coerceIn(0f, 1f))  // :99
  ShortNavigationBar(modifier = modifier.then(hazeModifier), containerColor = finalColor, ...)  // :101-107
  ```
  `GlassDefaults`：`app/src/main/java/io/legado/app/ui/widget/components/GlassDefaults.kt:16-23` `glassColor(noBlurColor, blurAlpha) = if (LocalAppUiConfiguration.current.theme.enableBlur) noBlurColor.copy(alpha = blurAlpha) else noBlurColor`；`:38` `val TransparentAlpha = 0f`（另有 `:36` `DefaultBlurAlpha = 0.36f`、`:37` `ThickBlurAlpha = 0.72f`）。
  ⇒ **默认档 `baseColor.alpha = 0f`，`finalColor.alpha = 0f * opacity = 0` —— 导航栏容器色是全透明的**，视觉底由 `ShortNavigationBar`/`MiuixNavigationBar` 自身 + haze 提供。
- 每个 item：
  `AppNavigationBar.kt:119-190` `AppNavigationBarItem`：`useCustomIconBox = useCustomIcon && LocalAppUiConfiguration.current.appShell.useFloatingBottomBar`（`:133-134`）。
  自定义盒分支：`Box(modifier.weight(1f).fillMaxHeight().clickable(indication = ripple(bounded = false, radius = 32.dp), onClick = onClick))`（`:137-146`）；**选中指示器** `Box(Modifier.width(64.dp).height(32.dp).clip(RoundedCornerShape(16.dp)).background(m3IndicatorColor))`（`:148-156`）—— **64×32dp、圆角 16dp 的胶囊**。
  其余分支：`MiuixCustomNavigationBarItem`（`:159-167`）、`MiuixNavigationBarItem`（`:169-175`）、`ShortNavigationBarItem(colors = ShortNavigationBarItemDefaults.colors(selectedIndicatorColor = m3IndicatorColor), label = if (m3ShowLabel && (m3AlwaysShowLabel || selected)) { { AnimatedText(labelString) } } else null)`（`:176-188`）。
  `MiuixCustomNavigationBarItem`（`:192-227`）：`val itemColor = MiuixTheme.colorScheme.onSurfaceContainer.let { color -> if (selected) color else color.copy(alpha = 0.4f) }`（`:201-203`）；`Column(modifier.height(64.dp).weight(1f), Arrangement.Center)`（`:204-215`）；label `AnimatedText(text = labelString, color = itemColor, fontSize = 12.sp, fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal)`（`:217-225`）—— **文字 12sp**。
- 图标尺寸：`app/src/main/java/io/legado/app/ui/main/MainScreen.kt:898-914` `NavigationIcon`：自定义 `AsyncImage(model = customIconPath, contentDescription = null, modifier = modifier.size(40.dp))`（`:905-910`），否则 `AppIcon(icon, contentDescription = null, modifier = modifier)`（`:912-913`）；
  `app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcon.kt:80-88` `defaultIconSize(painter)`：`if (painter.intrinsicSize == Size.Unspecified || painter.intrinsicSize.isUnspecified) Modifier.size(24.dp) else Modifier`（`:82-86`）⇒ **Material 图标默认 24dp**（注释 `:78`「M3 和 MIUIX 内部都有 defaultSizeFor，如果 painter 没有固有尺寸，默认设为 24.dp」）。
- 指示器颜色：`MainScreen.kt:505-508` `m3IndicatorColor = GlassDefaults.glassColor(noBlurColor = LegadoTheme.colorScheme.secondaryContainer, blurAlpha = GlassDefaults.ThickBlurAlpha)`（= secondaryContainer，alpha 0.72）。
- 最小宽度：`MainScreen.kt:125` `private val MainNavigationTabMinWidth = 76.dp`。
- **是否避开系统手势条**：
  - `AppNavigationBar.kt` **自身不做**（无任何 inset 处理源码行）。
  - 非悬浮路径：`MainScreen.kt:472-479` `AppScaffold(modifier = Modifier.weight(1f), bottomBar = { if (!useRail && mainUiState.showBottomView && !useFloatingBottomBar) AppNavigationBar(showLabel = showLabel, alwaysShowLabel = alwaysShowLabel) { ... } })`；`MainScreen.kt:518-519` 注释 + `contentWindowInsets = mainAdaptiveInsets.only(WindowInsetsSides.Bottom)`（`:519`，注释 `:518`「The row owns side cutouts, child pages own top bars, and this scaffold owns the bottom.」）；`mainAdaptiveInsets` = `WindowInsets.systemBars.union(WindowInsets.displayCutout).union(WindowInsets.waterfall)`（`app/src/main/java/io/legado/app/ui/main/MainAdaptiveLayout.kt:33-35`）；`app/src/main/java/io/legado/app/ui/widget/components/AppScaffold.kt:41-200` 把它透传给 `MiuixScaffold`（`:120-131`，`contentWindowInsets = contentWindowInsets` 在 `:130`）/ `Scaffold`（`:181-193`，同类传参在 `:192`），默认值在 `:49` `contentWindowInsets: WindowInsets = ScaffoldDefaults.contentWindowInsets`。底部避让最终由 `ShortNavigationBar` / `MiuixNavigationBar` 的默认实现完成（`ShortNavigationBar` 来自 material3 = `1.5.0-beta01`，`gradle/libs.versions.toml:57`，仓库内无该库源码，无法逐行引用）。
  - 悬浮路径：`app/src/main/java/io/legado/app/ui/main/FloatingNavigationContainer.kt:23-28`
    ```kotlin
    BoxWithConstraints(
        modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
            .windowInsetsPadding(navigationBarInsets.only(WindowInsetsSides.Bottom))  // :27
            .padding(bottom = 12.dp),
        content = content,
    )
    ```
    默认参数 `:20` `navigationBarInsets: WindowInsets = WindowInsets.navigationBars` —— **显式避让手势条**。
  - 悬浮档尺寸：`app/src/main/java/io/legado/app/ui/widget/components/FloatingBottomBar.kt:310-345` 根 `.height(64.dp)`（`:324`）、内层 Row `.height(64.dp)`（`:337`）、`tabWidthPx = (totalWidthPx - with(density) { 8.dp.toPx() }) / tabsCount`（`:340`）、`.padding(4.dp)`（`:344`）；选中指示器 `:497-498` `.height(56.dp).width(with(density) { ((totalWidthPx - 8.dp.toPx()) / tabsCount).toDp() })`。

### 本地事实

- 挂载：`entry/src/main/ets/pages/Index.ets:10191-10213`
  ```
  10191:      if (this.themeShowBottomView &&
  10192:        (this.route === AppRoute.HOME || this.route === AppRoute.BOOKSHELF || this.route === AppRoute.DISCOVER ||
  10193:          this.route === AppRoute.SUBSCRIPTIONS || this.route === AppRoute.PROFILE)) {
  10194:        Row() {
  10197:          ForEach(this.visibleNavigationRoutes(), (navRoute: string) => {
  10198:            TabItem({ icon: ..., label: ..., selected: ..., showLabel: ... }).layoutWeight(1).onClick(...)
  10204:          }, (navRoute: string) => navRoute)
  10205:        }.width(this.themeUseFloatingBottomBar ? 'calc(100% - 32vp)' : '100%')
  10206:          .padding({ top: 7, bottom: 6 })
  10207:          .margin(this.themeUseFloatingBottomBar ? { left: 16, right: 16, bottom: 8 } : 0)
  10208:          .borderRadius(this.bottomBarCornerRadius())
  10209:          .backgroundColor(this.bottomBarBackgroundColor().length > 0 ? this.bottomBarBackgroundColor()
  10210:            : (this.themePureBlackActive ? '#121212' : this.themeColorSurfaceElevated))
  10211:          .backdropBlur(this.themeEnableBlur ? this.themeBottomBarBlurRadius : 0)
  10212:          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  ```
- 外层：`Index.ets:10215-10216` `.width('100%').height('100%').backgroundColor(...)` + `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`。
- `struct TabItem`：`Index.ets:10231-10246`
  ```
  10233:  @Prop icon: AppGlyphName = 'home';
  10234:  @Prop label: string = '';
  10235:  @Prop selected: boolean = false;
  10237:  @Prop showLabel: boolean = true;
  10238:  build() {
  10239:    Column() {
  10240:      Stack({ alignContent: Alignment.Center }) {
  10241:        AppGlyph({ name: this.icon, tint: '#C5C7D0', glyphSize: 20 })
  10242:      }.width(50).height(32).backgroundColor(this.selected ? '#3A4054' : Color.Transparent).borderRadius(18)
  10243:      if (this.selected && this.showLabel) { Text(this.label).fontSize(10).fontColor('#D7DFFB').margin({ top: 2 }) }
  10244:    }.width('100%').alignItems(HorizontalAlign.Center).padding({ top: 1, bottom: 1 })
  ```
  —— 图标 **20vp**、指示器 **50×32 圆角 18**、文字 **10vp** 且**只在选中时显示**（`:10243` 的 `this.selected && this.showLabel`）。
- 背景：`Index.ets:2942-2947` `bottomBarBackgroundColor()` → `resolveBottomBarBackground(this.topBottomBarSnapshot(), isDark)`；`entry/src/main/ets/data/TopBottomBarSettings.ets:151-157`
  ```
  152:  return resolveBarBackgroundColor(
  153:    isDark ? BAR_BASE_DARK : BAR_BASE_LIGHT,
  154:    snapshot.bottomBarOpacity,
  155:    snapshot.bottomBarBlurAlpha,
  156:    snapshot.enableBlur);
  ```
  `TopBottomBarSettings.ets:126-139` `resolveBarBackgroundColor`：`const effective = enableBlur ? blurAlpha * opacity : opacity;`（`:134`），`if (effective >= 0.999) { return ''; }`（`:135`），否则返回 `#AARRGGBB`（`:136-138`）。
  基色 `BAR_BASE_LIGHT = '#FFFFFF'`（`:50`）/ `BAR_BASE_DARK = '#1C1D23'`（`:51`）；默认 `BOTTOM_BAR_OPACITY_DEFAULT = 100`（`:31`）、`BOTTOM_BAR_BLUR_ALPHA_DEFAULT = 40`（`:43`）、`BOTTOM_BAR_BLUR_RADIUS_DEFAULT = 8`（`:38`）。
  圆角：`TopBottomBarSettings.ets:160-163` `if (!snapshot.useFloatingBottomBar) { return 0; } return normalizeBottomBarLensRadius(snapshot.bottomBarLensRadius);`（`BOTTOM_BAR_LENS_RADIUS_DEFAULT = 24`，`:47`）。
- 默认：`themeEnableBlur = false`（`Index.ets:659`）、`themeShowBottomView = true`（`:664`）、`themeUseFloatingBottomBar = false`（`:665`）、`themeBottomBarBlurRadius = BOTTOM_BAR_BLUR_RADIUS_DEFAULT`（`:669`）。
- helper：`visibleNavigationRoutes()` `Index.ets:2824-2827`；`navigationTabIcon()` `:2839-2846`（选中换 filled 变体）；`navigationLabelVisible()` `:2852-2857`。

### 差异

1. **容器高度**：上游 `AppNavigationBar` 不设高度，由 `ShortNavigationBar` / `MiuixNavigationBar` 决定（`AppNavigationBar.kt:45-109` 无 `.height`），Miuix 自定义 item 自身 `height(64.dp)`（`:204-215`）；本地无显式高度，由 `padding({top:7,bottom:6})`（`Index.ets:10206`）+ item 内容（32 指示器 + 2 间距 + 10vp 文字，`:10242-10243`）撑开。
2. **背景算法不同（关键）**：上游 `finalColor.alpha = baseColor.alpha * opacity`，而 `baseColor` 来自 `glassColor(..., blurAlpha = GlassDefaults.TransparentAlpha = 0f)`（`AppNavigationBar.kt:76-81`、`:94-99`，`GlassDefaults.kt:38`）⇒ **默认档容器 alpha = 0，全透明**；本地 `effective = enableBlur ? blurAlpha * opacity : opacity`（`TopBottomBarSettings.ets:134`），乘的是 `bottomBarBlurAlpha`（默认 40，`:43`）而不是 0 ⇒ 开模糊时会得到约 40% 半透明色；关模糊（默认）时 `opacity = 100` → `effective = 1.0 ≥ 0.999` → 返回空串 → 回落到 `themeColorSurfaceElevated` **不透明实色**（`Index.ets:10209-10210`）。两种档位都与上游「全透明 + 组件自绘底」不同。
3. **图标尺寸**：上游 Material 图标默认 **24dp**（`AppIcon.kt:82-86`；自定义图标 40dp，`MainScreen.kt:905-910`）；本地 **20vp**（`Index.ets:10241` `glyphSize: 20`）。
4. **文字字号与显示规则**：上游 Miuix 自定义 item 文字 **12sp**、选中加粗（`AppNavigationBar.kt:217-225`）；M3 `ShortNavigationBarItem` 走 `AnimatedText` 默认样式，按 `m3ShowLabel && (m3AlwaysShowLabel || selected)` 决定是否显示（`:176-188`）；本地写死 **10vp**（`Index.ets:10243`）且**恒为「仅选中显示」**（`this.selected && this.showLabel`），没有 `alwaysShowLabel` 全显档。
5. **选中指示器**：上游自定义盒分支是 **64×32dp、圆角 16dp 胶囊**、颜色 = `m3IndicatorColor` = secondaryContainer α0.72（`AppNavigationBar.kt:148-156`、`MainScreen.kt:505-508`）；本地是 **50×32、圆角 18**、颜色写死 `'#3A4054'`（`Index.ets:10242`）—— 宽度少 14vp、圆角多 2vp、颜色不跟随主题。
6. **手势条避让（结论：本地未避让）**：
   - 上游 `AppNavigationBar` 本身也不做，但非悬浮档由 `MainScreen.kt:519` 的 `contentWindowInsets = mainAdaptiveInsets.only(WindowInsetsSides.Bottom)` 交给 Scaffold/导航组件；悬浮档由 `FloatingNavigationContainer.kt:27` `windowInsetsPadding(navigationBarInsets.only(WindowInsetsSides.Bottom))`（默认 `WindowInsets.navigationBars`，`:20`）显式避让。
   - 本地 `Index.ets:10212` 只有 `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])` —— 这**是让底栏绘制延伸到安全区外**，不是给内容加底部内缩；全文件没有 `navigationIndicator` / `TYPE_NAVIGATION_INDICATOR` 的读数，也没有把导航条高度加到 `padding bottom`。配合 `:10216` 根节点的 `expandSafeArea(TOP + BOTTOM)`（页面铺满到物理屏幕边界）与 `:10206` 的 `bottom: 6`，**非悬浮档底栏内容底边距屏幕物理底边只有 6vp**，而系统手势条区域通常 16–24vp ⇒ 手势条会压住文字/图标下沿。
   - 悬浮档本地靠 `:10207` 的 `margin({ bottom: 8 })` 抬高 8vp，同样没有导航条高度分量，仍小于手势条区域。
7. 本地 `TabItem` 文字与图标间距用 `margin({ top: 2 })`（`Index.ets:10243`），上游 Miuix 自定义 item 用 `Arrangement.Center` 的 Column（`AppNavigationBar.kt:204-215`）；本地 item 无最小宽度约束（上游 `MainNavigationTabMinWidth = 76.dp`，`MainScreen.kt:125`），靠 `layoutWeight(1)` 均分，项多时会窄于 76vp。

---

## 附：本次取证用到的关键 grep 结论

| 检查项 | 结果 |
|---|---|
| `grep -n "appTopInset\|expandSafeArea\|safeArea" entry/src/main/ets/pages/ReaderPage.ets` | **0 命中**（阅读页完全没有 inset/安全区处理） |
| `grep -n "iquidGlass" entry/src/main/ets/pages/ReaderPage.ets` | 8 行命中：3 个 @Prop 声明（`:303-304`、`:329-330`、`:371-372`）+ 3 处按钮用途（`:1317`、`:1373`、`:1389`）+ 浮动图标底（`:3854`），**无面板级液态玻璃** |
| `grep -n "readMenuTopBarBlurMode\|readMenuBottomBarBlurMode" ReaderPage.ets` | 只命中声明行 `:300`、`:326`，**无读取点**（模糊模式开关是死属性） |
| `grep -n "windowInsetsPadding\|navigationBars\|safeDrawing\|displayCutout\|systemBars" AppNavigationBar.kt` | **0 命中**（导航栏自身不做 inset） |
| `grep -n "ReadBookMenuBarTitle\|statusPlaceholder\|displayCutout\|safeDrawing\|systemBars\|windowInsetsPadding" ReadBookScreen.kt` | **0 命中**（顶栏 inset 全在 ReadBookMenuBarTitle.kt） |
