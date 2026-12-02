# 外观页 · 前后端对照表

> 覆盖上游外观页 `ThemeConfigScreen.kt`（1362 行）与本地 `ThemeSettingsPage.ets`（1092 行）的全部用户可见设置项，以及它们背后的主题设置数据模型、快照分发、色位与字号链路。
> 前端 222 行照搬 2026-11-23 的 `tmp/appearance-uicheck/property-diff-appearance.md`（原表已是六列，未改结论）；后端 21 行为 2026-12-02 从本目录现有材料中带行号的事实整理，不重新取证。

## 〇、读法

一句话：这张表是「外观页每一处设置项、每一个视觉属性」的双向清单，上游有本地没有算差距，本地有上游没有也算差距。
一句话：每行只放一个属性，拆到「这一行改了，用户能指着屏幕说『这里变了』」为止；两边都必须给代码原文，不许只给行号。
一句话：`⚠` 与 `⚠*` 的区别在可感知度，`🚫` 只在能给出 SDK 声明文件缺口行号时才许用。

| 符号 | 名字 | 形态列该填 | 判据 |
| --- | --- | --- | --- |
| `✓` | 一致 | `—` | 值/结构/文案都相同 |
| `⚠` | 真差距 | `遗漏`/`自造`/`偏差` | 差别改变用户看到或感受到的东西 |
| `⚠*` | 轻微 | `偏差` | 差在数值档位或实现路径，可感知度低，**必须给两个数字** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准或必须上机 |
| `🚫` | 平台无此 API | `遗漏` | 受平台限制做不出，**且能给出 SDK 声明文件缺口行号** |

三条纪律：

1. 「未移植」不等于「平台做不到」——上游有、本地没有，就是 `⚠`；只有给出 SDK 行号才升格 `🚫`。
2. 行号是开工时值（2026-11-23，本地 `8fa01e5`、上游 `bba5c64`），复核一律 `grep -n` 现取。
3. 两边都要有代码原文，抄调用不抄函数体，超 80 字符截断但关键参数一个不省。

## 一、基线

| 项 | 值 |
| --- | --- |
| 上游入口文件 | `app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt`（1362 行） |
| 上游同批文件 | `ThemeConfig.kt`（61 行）、`ThemeConfigViewModel.kt`（618 行）、`ThemeConfigContract.kt`（111 行） |
| 本地入口文件 | `entry/src/main/ets/pages/ThemeSettingsPage.ets`（1092 行） |
| 本地同批文件 | `components/settings/` 14 个（`UiAction`/`UiChoice`/`UiDropdown`/`UiInput`/`UiSlider`/`UiSwitch`/`UiSection`/`UiColorModeRow`/`UiColorSheet`/`ThemeGroupColumn`/`AppFontSheet`/`LauncherIconPickerSheet`/`NavIconManageSheet`/`TopBottomBarSettingsSheet`）、`components/theme/` 2 个（`BackgroundImageManageSheet`/`MainNavigationSettingsSheet`） |
| 本地数据层 | `entry/src/main/ets/data/ThemeSettingsRepository.ets` |
| 本地基线 sha | `8fa01e5` |
| 上游基线 sha | `bba5c64` |

- 上游外观页是一个 `LazyColumn` 里三个 `item {}`：`:127`（主设置组群）、`:531`（容器设置）、`:735`（恢复默认）。本地是一个 `Scroll` 里一个 `Column`，`build()` 起 `:701`。
- 上游分组标题文案依次是「主题模式」「（无标题）」「主界面」「书籍详情页」「护眼模式」「模糊效果」「容器设置」「（无标题）」；本地分组标题同样八个，顺序一致。
- 上游 `@Composable` 6 个、`Text(` 3 处、`Icon(` 5 处、`Button(` 6 处；本地 `@Builder` 1 个、`@Component` 2 个、`Text(` 7 处、`on[A-Z]` 379 处。两边都不是靠「函数个数」对齐的，靠下面的表逐条对。
- 本表不含浅色模式专项（`AGENTS.md:22` 规定浅色不单独验收），也不含外观页之外的主题体系（阴影、模糊、无障碍已在批 6–8 单独记过）。

## 二、前端对照

### A. 主题卡片预览

页面顶部那张 128×256 的主题缩略卡。上游由 `ThemeCard`（`ThemeConfigScreen.kt:1185-1278`）用 `ConstraintLayout` 摆三块色块，本地在页面里手绘（`ThemeSettingsPage.ets:706-736`），没有独立组件。两边结构同构，但**上游整块包在 `if (!isMiuixEngine)` 里**，本地无条件渲染——这是外观页唯一一处「上游有条件、本地无」的外层包裹。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 卡片尺寸 | `ThemeConfigScreen.kt:1212-1219` `Card(modifier = Modifier.width(128.dp).height(256.dp), shape = MaterialTheme.shapes.large, ...)` | `ThemeSettingsPage.ets:729` `.width(128).height(256).backgroundColor(surface)` | — | ✓ 宽高逐位相同 |
| A-2 | 卡片圆角 | `ThemeConfigScreen.kt:1216` `shape = MaterialTheme.shapes.large`（M3 大形状 = 16dp） | `ThemeSettingsPage.ets:730` `.borderRadius(16)` | — | ✓ 16 vs 16 |
| A-3 | 卡片描边 | `ThemeConfigScreen.kt:1217` `border = BorderStroke(1.dp, colors.primary)` | `ThemeSettingsPage.ets:731` `.border({ width: 1, color: primary })` | — | ✓ 1dp 主色 |
| A-4 | 卡片底色 | `ThemeConfigScreen.kt:1218` `colors = CardDefaults.cardColors(containerColor = colors.surface)` | `ThemeSettingsPage.ets:729` `.backgroundColor(surface)` | — | ✓ 同为 surface |
| A-5 | 顶条尺寸 | `ThemeConfigScreen.kt:1226-1227` `.size(width = 48.dp, height = 16.dp)` | `ThemeSettingsPage.ets:712` `Row().width(48).height(16)` | — | ✓ 48×16 |
| A-6 | 顶条圆角 | `ThemeConfigScreen.kt:1232` `.clip(RoundedCornerShape(8.dp))` | `ThemeSettingsPage.ets:713` `.borderRadius(8)` | — | ✓ 8 vs 8 |
| A-7 | 顶条颜色 | `ThemeConfigScreen.kt:1233` `.background(colors.onSurfaceVariant)` | `ThemeSettingsPage.ets:714` `.backgroundColor(previewPalette().onSurfaceVariant)` | — | ✓ 同为 onSurfaceVariant |
| A-8 | 顶条位置 | `ThemeConfigScreen.kt:1228-1229` `top.linkTo(parent.top, margin = 12.dp); start.linkTo(parent.start, margin = 12.dp)` | `ThemeSettingsPage.ets:714` `.margin({ top: 12, left: 12 })` | — | ✓ 12/12 |
| A-9 | 书块尺寸 | `ThemeConfigScreen.kt:1238` `.size(width = 56.dp, height = 80.dp)` | `ThemeSettingsPage.ets:718` `Column().width(56).height(80)` | — | ✓ 56×80 |
| A-10 | 书块圆角 | `ThemeConfigScreen.kt:1243` `.clip(RoundedCornerShape(8.dp))` | `ThemeSettingsPage.ets:719` `.borderRadius(8)` | — | ✓ 8 vs 8 |
| A-11 | 书块颜色 | `ThemeConfigScreen.kt:1244` `.background(colors.secondaryContainer)` | `ThemeSettingsPage.ets:719` `.backgroundColor(secondaryContainer)` | — | ✓ 同为 secondaryContainer |
| A-12 | 书块位置 | `ThemeConfigScreen.kt:1239-1240` `top.linkTo(colorTop.bottom, margin = 8.dp); start.linkTo(colorTop.start)` | `ThemeSettingsPage.ets:722` `.margin({ top: 8, left: 12 })` | 偏差 | ⚠ 上游对齐顶条左缘（=12），本地写死 12，等效但非引用 |
| A-13 | 角标尺寸 | `ThemeConfigScreen.kt:1250` `.size(width = 16.dp, height = 12.dp)` | `ThemeSettingsPage.ets:720` `Row().width(16).height(12)` | — | ✓ 16×12 |
| A-14 | 角标圆角 | `ThemeConfigScreen.kt:1251` `.clip(RoundedCornerShape(4.dp))` | `ThemeSettingsPage.ets:720` `.borderRadius(4)` | — | ✓ 4 vs 4 |
| A-15 | 角标颜色 | `ThemeConfigScreen.kt:1252` `.background(colors.secondary)` | `ThemeSettingsPage.ets:720` `.backgroundColor(secondary)` | — | ✓ 同为 secondary |
| A-16 | 角标位置 | `ThemeConfigScreen.kt:1247` `Modifier.align(Alignment.TopEnd).padding(4.dp)` | `ThemeSettingsPage.ets:720` `.margin({ top: 4, right: 4 })` | — | ✓ 右上内缩 4 |
| A-17 | 底条高度 | `ThemeConfigScreen.kt:1258-1259` `.fillMaxWidth()` / `.height(40.dp)` | `ThemeSettingsPage.ets:726` `Row().width('100%').height(40)` | — | ✓ 高 40 |
| A-18 | 底条颜色 | `ThemeConfigScreen.kt:1265` `.background(colors.surfaceContainer)` | `ThemeSettingsPage.ets:726` `.backgroundColor(surfaceContainer)` | — | ✓ 同为 surfaceContainer |
| A-19 | 底条左右缩进 | `ThemeConfigScreen.kt:1260-1261` `start.linkTo(parent.start, margin = 4.dp); end.linkTo(parent.end, margin = 4.dp)` | `ThemeSettingsPage.ets:728` `.margin({ left: 4, right: 4 })` | — | ✓ 4 vs 4 |
| A-20 | 圆点尺寸 | `ThemeConfigScreen.kt:1270-1271` `.size(20.dp)` / `.clip(CircleShape)` | `ThemeSettingsPage.ets:727` `Row().width(20).height(20).borderRadius(10)` | — | ✓ 20 直径 |
| A-21 | 圆点颜色 | `ThemeConfigScreen.kt:1272` `.background(colors.primary)` | `ThemeSettingsPage.ets:727` `.backgroundColor(primary)` | — | ✓ 同为 primary |
| A-22 | 卡片水平居中 | `ThemeConfigScreen.kt:135` `Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth())` | `ThemeSettingsPage.ets:736` `.width('100%').alignItems(HorizontalAlign.Center)` | — | ✓ 都居中 |
| A-23 | 卡片上下留白 | `ThemeConfigScreen.kt:151` `Spacer(modifier = Modifier.height(16.dp))`（下方 16dp，上方无） | `ThemeSettingsPage.ets:735` `.margin({ top: 18, bottom: 16 })` | 偏差 | ⚠ 上方多 18vp，上游只有下方 16 |
| A-24 | 卡片显示条件 | `ThemeConfigScreen.kt:134` `if (!isMiuixEngine) { Column(...) { ThemeCard(...) } }` | `ThemeSettingsPage.ets:706-736` 无 `if`，直接渲染 | 偏差 | ⚠ 上游按引擎隐藏，本地恒显示 |
| A-25 | 配色来源（11 套预定义） | `ThemeConfigScreen.kt:1195-1207` `val colors = remember(...) { getThemeColors(...) }` → `ThemeEngine.kt:100` `(predefinedColorSchemes[mode] ?: GRColorScheme).getColorScheme(darkTheme)` 查 12 个 `*ColorScheme.kt` 静态表 | `ThemeSettingsPage.ets:375-377` `previewPalette()` = `resolvePaletteColors(this.paletteIndex, this.readerNightMode)` → `data/ThemePalette.ets:1110-1113` 查 `THEME_PALETTES` 静态表 | — | ✓ 同为静态查表；抽检柠檬套 `primary` `#6D5E0F`、`surface` `#FFF9EE`、`onSurface` `#1E1B13` 与 `LemonColorScheme.kt:11/29/30` 逐位相同 |
| A-26 | 配色来源（动态取色档） | `ThemeConfigScreen.kt:1198` → `ThemeEngine.kt:86-88` `if (mode == AppThemeMode.Dynamic) { return resolveDynamicColorScheme(...) }` → `:105-112` `dynamicDarkColorScheme(context)` / `dynamicLightColorScheme(context)`（取系统壁纸色） | `data/ThemePalette.ets:25-27` 注释「`动态取色`（index 0）…在本地回落成本地内置默认配色——ArkUI 没有 Android 12 `dynamicColorScheme` 的等价能力」；`:166-168` index 0 的 `primary: '#3F5BD9'` 是写死值 | 偏差 | ⚠ 上游跟随系统壁纸，本地固定为内置默认配色。`grep -rln "dynamicColor\|DynamicColor" $SDK/ets/api` 零命中，但拿不到 SDK 声明文件行号，按模板规则不判 `🚫` |
| A-27 | 配色来源（自定义档） | `ThemeConfigScreen.kt:1198` → `ThemeEngine.kt:89-97` `if (mode == AppThemeMode.Custom) { return resolveCustomColorScheme(seedColor = customSeedColor ?: context.primaryColor, ...) }` → `CustomColorScheme(seed, style, colorSpec, contrastLevel)` 现算 | `data/ThemePalette.ets:1110-1113` 对 index 12 同样查静态表（`primary: '#3F5BD9'`）；自定义种子色的真实派生在 `data/CustomThemeColors.ets:243-256`，但**预览卡不读它** | 偏差 | ⚠ 预览卡在自定义档下不反映用户选的种子色，上游是现算 |

### B. 重构提示条

一条可关闭的提示卡片，文案「仍有部分界面未用Compose重构…」。上游用 `AnimatedVisibility` + `GlassCard(cornerRadius = 16.dp)`，本地用 `if` + `TransitionEffect.OPACITY`。关闭按钮两边都是 × 图标，本地额外挂了 `accessibilityText('关闭')`（上游用 `contentDescription = stringResource(R.string.close)`，等价）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 提示文案 | `ThemeConfigScreen.kt:169` `text = "仍有部分界面未用Compose重构，这些界面会与大部分界面有较大差异。"` | `ThemeSettingsPage.ets:740` `Text('仍有部分界面未用Compose重构，这些界面会与大部分界面有较大差异。')` | — | ✓ 逐字相同 |
| B-2 | 文案字号 | `ThemeConfigScreen.kt:170` `style = LegadoTheme.typography.labelLargeEmphasized` | `ThemeSettingsPage.ets:741` `.fontSize(LABEL_LARGE_EMPHASIZED)` | — | ✓ 同一令牌 |
| B-3 | 文案颜色 | `ThemeConfigScreen.kt:168-172` `AppText(text = ..., style = ...)` 未传 `color`，走 `AppText.kt:25` 默认 `Color.Unspecified`，再经 `:45-47` 回落 `baseStyle.color`，最后落到 `:43` 的 `LegadoTheme.colorScheme.onSurface` | `ThemeSettingsPage.ets:742` `.fontColor(themeColorTextSecondary)` | 偏差 | ⚠ onSurfaceVariant vs textSecondary，色位不同名 |
| B-4 | 卡片形态 | `ThemeConfigScreen.kt:160` `GlassCard(cornerRadius = 16.dp, modifier = Modifier.padding(bottom = 16.dp))` | `ThemeSettingsPage.ets:744` `.borderRadius(16)` + `:745` `.margin({ bottom: 24 })` | 偏差 | ⚠ 下边距 16 vs 24 |
| B-5 | 卡片圆角 | `ThemeConfigScreen.kt:161` `cornerRadius = 16.dp` | `ThemeSettingsPage.ets:744` `.borderRadius(16)` | — | ✓ 16 vs 16 |
| B-6 | 卡片内边距 | `ThemeConfigScreen.kt:162` `Row(..., modifier = Modifier.padding(16.dp))` | `ThemeSettingsPage.ets:743` `.padding(16)` | — | ✓ 16 vs 16 |
| B-7 | 卡片底色 | `ThemeConfigScreen.kt:160` `GlassCard(...)` 默认 `containerColor = surfaceContainer`（`GlassCard.kt:78`） | `ThemeSettingsPage.ets:746` `.backgroundColor(themeAppBackground.length > 0 ? Color.Transparent : (themePureBlack ? '#121212' : themeColorSurfaceElevated))` | 偏差 | ⚠ surfaceContainer vs surfaceElevated，且本地跟纯黑切底色 |
| B-8 | 卡片宽度 | `ThemeConfigScreen.kt:160-161` `GlassCard(modifier = Modifier.padding(bottom = 16.dp))`（撑满 LazyColumn 宽度） | `ThemeSettingsPage.ets:744` `.width('calc(100% - 32vp)')` | 偏差 | ⚠ 上游撑满（靠外层 contentPadding），本地显式留 32vp |
| B-9 | 出现动画 | `ThemeConfigScreen.kt:159` `AnimatedVisibility(visible = theme.showRefactorTip)` | `ThemeSettingsPage.ets:739` `if (this.showRefactorTip)` + `:747` `.transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))` | 偏差 | ⚠ 上游 AnimatedVisibility 默认展开/收起，本地只有透明度 |
| B-10 | 关闭按钮图标 | `ThemeConfigScreen.kt:170` `SmallPlainButton(icon = AppIcons.Close, ...)` | `ThemeSettingsPage.ets:740` `AppGlyph({ name: 'profileClose', glyphSize: 18, tint: '#C5C7D0' })` | 偏差 | ⚠ 图标名不同（Close vs profileClose），尺寸 18 本地写死 |
| B-11 | 关闭按钮读屏 | `ThemeConfigScreen.kt:175` `contentDescription = stringResource(R.string.close)` | `ThemeSettingsPage.ets:740` `.accessibilityText('关闭')` | — | ✓ 文案都是「关闭」 |
| B-12 | 关闭后持久化 | `ThemeConfigScreen.kt:176-178` `onClick = { onIntent(ThemeConfigIntent.DismissRefactorTip) }` → `ThemeConfigViewModel.kt:185-186` 置 `showRefactorTip = false` 并落盘（`FeatureSettingsRepositories.kt:427-429` 读写 `LocalPreferencesKeys.SHOW_THEME_REFACTOR_TIP`） | `data/ThemeRefactorTipStore.ets:30-37` `static async saveHidden(context)` 写 `legado_theme` 库的 `showThemeRefactorTip = false` 并 `flush()`；`ThemeSettingsPage.ets:220-229` 进页面 `load()` 回填 | — | ✓ 关闭一次永久生效 |

### C. 主题模式组

分组标题「主题模式」，内含两块：三段式模式选择器（跟随系统/浅色/深色）与横向配色选择器。上游在非 Miuix 引擎下用 `ThemeModeSelector` + `ThemeColorSelector`，Miuix 下换成两个下拉。本地只有非 Miuix 那一套。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 分组标题文案 | `ThemeConfigScreen.kt:185` `SplicedColumnGroup(title = stringResource(R.string.theme))`（「主题模式」） | `ThemeSettingsPage.ets:752` `ThemeGroupColumn({ title: '主题模式' })` | — | ✓ 文案相同（本地字面量） |
| C-2 | 分组标题来源 | `ThemeConfigScreen.kt:185` `stringResource(R.string.theme)` | `ThemeSettingsPage.ets:752` 硬编码 `'主题模式'` | 偏差 | ⚠* 值一致，取文案路径不同（本地无 strings 资源层） |
| C-3 | 模式选择器形态 | `ThemeConfigScreen.kt:1017-1020` `Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(ButtonGroupDefaults.ConnectedSpaceBetween))` | `components/ThemeSelectors.ets:72-80` `Row() { modeItem(...); Row().width(2).height(40); modeItem(...); Row().width(2).height(40); modeItem(...) }.width('100%').height(40)` | — | ✓ 都是三段连体，间距 2 |
| C-4 | 模式三档文案 | `ThemeConfigScreen.kt:1008-1012` `Triple("0", stringResource(R.string.flow_sys), ...)` / `("1", light_mode)` / `("2", dark_mode)`（`strings.xml:271`「跟随系统」、`:1885`「浅色」、`:1886`「深色」） | `components/ThemeSelectors.ets:73-77` `this.modeItem('跟随系统', 'brightness_medium', 0, 1.2, 'leading')` / `('浅色', 'light_mode', 1, 1, 'middle')` / `('深色', 'dark_mode', 2, 1, 'trailing')` | — | ✓ 三档文案与顺序逐字相同 |
| C-5 | 模式按钮权重 | `ThemeConfigScreen.kt:1021` `val modifiers = listOf(Modifier.weight(1.2f), Modifier.weight(1f), Modifier.weight(1f))` | `components/ThemeSelectors.ets:55` `.layoutWeight(weight)`（`:73-77` 传 1.2 / 1 / 1） | — | ✓ 1.2 : 1 : 1 一致 |
| C-6 | 模式选中语义 | `ThemeConfigScreen.kt:1027` `modifier = modifiers[index].semantics { role = Role.RadioButton }` | 无 —— `grep -n 'accessibilityRole' components/ThemeSelectors.ets` 0 命中 | 遗漏 | ⚠ 上游标 RadioButton 角色，本地只给了 `accessibilityText`；SDK `common.d.ts:22086 accessibilityRole(role: AccessibilityRoleType)`、`:2751 RADIO = 78` 可用 |
| C-7 | 配色选择器方向 | `ThemeConfigScreen.kt:1054-1056` `LazyRow(horizontalArrangement = Arrangement.spacedBy(16.dp), modifier = Modifier.fillMaxWidth())` | `components/ThemeSelectors.ets:104-121` `Scroll() { Row({ space: 16 }) { ForEach(THEME_PALETTES, ...) } }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%').align(Alignment.Start)` | — | ✓ 横向滚动、间距 16 |
| C-8 | 色卡尺寸 | `ThemeConfigScreen.kt:1113` `modifier = Modifier.size(64.dp)` | `components/ThemeSelectors.ets:180` `.width(64).height(64)` | — | ✓ 64×64 |
| C-9 | 色卡圆角 | `ThemeConfigScreen.kt:1114` `shape = RoundedCornerShape(16.dp)` | `components/ThemeSelectors.ets:183` `.borderRadius(16)` | — | ✓ 16 vs 16 |
| C-10 | 选中描边 | `ThemeConfigScreen.kt:1103-1106` `val borderWidth by animateDpAsState(targetValue = if (isSelected) 2.dp else 0.dp, label = "borderWidth")` | `components/ThemeSelectors.ets:184` `.border({ width: this.selected ? 2 : 0, color: this.themeColorAccent })` + `:185` `.animation({ duration: 180, curve: Curve.EaseOut })` | 偏差 | ⚠ 都是 0↔2，但上游 `animateDpAsState` 用 M3 默认 300ms/标准缓动，本地 180ms EaseOut |
| C-11 | 色卡扇区 | `ThemeConfigScreen.kt:1131-1145` 两个 `drawArc`：`secondary` startAngle -90f sweep 180f、`tertiary` startAngle 90f sweep 180f（useCenter = true） | `components/ThemeSelectors.ets:163-171` `Column(){ Row().width(48).height(24).backgroundColor(secondary).borderRadius({topLeft:24,topRight:24}); Row().width(48).height(24).backgroundColor(tertiary).borderRadius({bottomLeft:24,bottomRight:24}) }.width(48).height(48).clip(true)` | — | ✓ 上 `secondary` 下半圆 / 下 `tertiary` 上半圆，外径 48 |
| C-12 | 色卡中心圆 | `ThemeConfigScreen.kt:1148-1154` `Box(Modifier.size(24.dp).clip(CircleShape).background(colors.primary).align(Alignment.Center))` | `components/ThemeSelectors.ets:172` `Row().width(24).height(24).backgroundColor(this.colors().primary).borderRadius(12)` | — | ✓ 直径 24 圆形、primary |
| C-13 | 色卡名称 | `ThemeConfigScreen.kt:1177-1181` `AppText(text = label, style = labelSmall, color = if (isSelected) primary else onSurface)` | `components/ThemeSelectors.ets:191-194` `Text(this.title).fontSize(LABEL_SMALL).maxLines(1).textAlign(TextAlign.Center).fontColor(this.selected ? this.themeColorAccent : this.themeColorTextPrimary).margin({ top: 12 })` | 偏差 | ⚠ 上游用被选配色自己的 `primary`/`onSurface`，本地用当前主题的 accent/textPrimary |
| C-14 | 名称上间距 | `ThemeConfigScreen.kt:1175` `Spacer(modifier = Modifier.height(12.dp))` | `components/ThemeSelectors.ets:194` `.margin({ top: 12 })` | — | ✓ 12 vs 12 |
| C-15 | 选中勾图标 | `ThemeConfigScreen.kt:1160-1168` `Icon(imageVector = Icons.Default.Check, contentDescription = null, tint = MaterialTheme.colorScheme.onPrimary, modifier = Modifier.size(24.dp))`，外层 `Box(Modifier.size(40.dp).clip(RoundedCornerShape(12.dp)), contentAlignment = Alignment.Center)` | `components/ThemeSelectors.ets:173-178` `if (this.selected) { Stack({ alignContent: Alignment.Center }) { AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: this.themeColorSurfacePrimary }) }.width(40).height(40).borderRadius(12) }` | 偏差 | ⚠ 上游 tint 用当前主题 `onPrimary`，本地用 `themeColorSurfacePrimary` |
| C-16 | 电子墨水主题过滤 | `ThemeConfigScreen.kt:234-236` `val visibleThemes = themes.filter { (_, value) -> value != "4" \|\| state.showEInkTheme }` | `components/ThemeSelectors.ets:106` `ForEach(THEME_PALETTES, ...)` 全 14 档都渲染；`grep -rn 'showEInkTheme' entry/src/main/ets` 0 命中 | 遗漏 | ⚠ 上游「电子书」那档默认隐藏、由 `showEInkTheme` 放出，本地恒显示 14 档 |
| C-17 | 两块之间间距 | `ThemeConfigScreen.kt:232` `Spacer(modifier = Modifier.height(16.dp))`（模式选择器与配色选择器之间，**无分隔线**） | `ThemeSettingsPage.ets:753/754` 两块各 `.padding({ top: 12, bottom: 12 })`，且分属两个 `ThemeGroupItem` → 中间会画一条 `ThemeItemDivider` | 偏差 | ⚠ 上游两块之间只有 16 空白，本地 12+12 且多一条分隔线 |
| C-18 | Miuix 引擎分支 | `ThemeConfigScreen.kt:186-221` `if (isMiuixEngine) { DropdownListSettingItem(theme_mode) ... }` | 无 —— `grep -rn 'miuix\|Miuix' entry/src/main/ets` 0 命中 | 遗漏 | ⚠ 上游有 Miuix 引擎下拉，本地无引擎概念 |
| C-19 | 14 套配色名 | `values-zh-rCN/arrays.xml:160-175` `themes_item`：动态取色/草野/柠檬/黑白/电子书/晴空/八月/新浪潮/春/千禧年/隐海修会/乐队/自定义/透明 | `data/ThemePalette.ets:166/232/298/364/430/496/562/628/694/760/826/892/958/1024` 同名同序 14 条 | — | ✓ 逐字逐序相同 |
| C-20 | 模式图标 | `ThemeConfigScreen.kt:1008-1012` `Icons.Filled.BrightnessMedium` / `Icons.Filled.LightMode` / `Icons.Filled.DarkMode` | `components/ThemeSelectors.ets:73-77` `'brightness_medium'` / `'light_mode'` / `'dark_mode'` | — | ✓ 三个图标语义一一对应 |
| C-21 | 模式档内图标尺寸 | `ThemeConfigScreen.kt:1034` `Icon(imageVector = icon, contentDescription = null)` + `ToggleButtonDefaults.IconSize`（M3 = 18dp） | `components/ThemeSelectors.ets:50` `AppGlyph({ name: icon, glyphSize: 18, ... })` | — | ✓ 18 vs 18 |
| C-22 | 模式档内间距 | `ThemeConfigScreen.kt:1035` `Spacer(Modifier.size(ToggleButtonDefaults.IconSpacing))`（M3 = 8dp） | `components/ThemeSelectors.ets:49` `Row({ space: 8 })` | — | ✓ 8 vs 8 |
| C-23 | 模式档高度 | `ThemeConfigScreen.kt:1024-1037` `ToggleButton(...)` 走 M3 默认高度 40dp | `components/ThemeSelectors.ets:54` `.height(40)` | — | ✓ 40 vs 40 |

### D. 无标题组（纯黑 / 字体 / 图标 / 手势 / 共享元素 / 字体大小 / 主题管理 / 背景图片）

紧跟「主题模式」之后的一组，上游 `SplicedColumnGroup` 不带 `title`（`ThemeConfigScreen.kt:253`）。上游在这一组里共 **10** 个条目，本地 **9** 个——少的那个是「主题风格」（`compose_engine`）下拉，本地全仓无 Miuix/Compose 引擎概念。除它之外，两边条目与顺序一致。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 组标题 | `ThemeConfigScreen.kt:253` `SplicedColumnGroup {`（无 `title` 参数） | `ThemeSettingsPage.ets:768` `ThemeGroupColumn() {`（无 `title`） | — | ✓ 都无标题 |
| D-2 | 纯黑标题文案 | `ThemeConfigScreen.kt:255` `SwitchSettingItem(title = stringResource(R.string.pure_black), ...)`（「纯黑深色模式」） | `ThemeSettingsPage.ets:771` `Text('纯黑深色模式')` | — | ✓ 文案相同 |
| D-3 | 纯黑标题字号 | `ThemeConfigScreen.kt:255` `SwitchSettingItem(...)` 走 `SettingItem` 默认 `titleMedium`（`SettingItem.kt`） | `ThemeSettingsPage.ets:772` `.fontSize(TITLE_MEDIUM)` | — | ✓ 同一令牌 |
| D-4 | 纯黑控件 | `ThemeConfigScreen.kt:255-258` `SwitchSettingItem(..., checked = theme.isPureBlack, onCheckedChange = { value -> updateTheme { it.copy(isPureBlack = value) } })` | `ThemeSettingsPage.ets:776` `UiSwitchControl({ checked: pureBlack, interactive: false, onChange })` | — | ✓ 都是开关，整行可点 |
| D-5 | 纯黑整行点击 | `ThemeConfigScreen.kt:255` `SwitchSettingItem` 内部 `ClickableSettingItem`（`SwitchSettingItem.kt:30`） | `ThemeSettingsPage.ets:781` `.onClick(() => this.onPureBlackChange(!this.pureBlack))` | — | ✓ 都整行可点 |
| D-6 | 纯黑行内边距 | `SettingItem.kt:105-175` `ListItem(...)` 走 M3 `ListItem` 默认内边距（16dp 水平、12dp 垂直） | `ThemeSettingsPage.ets:781` `.padding({ left: 16, right: 16, top: 14, bottom: 14 })` | 偏差 | ⚠* 水平 16 相同，垂直 12 vs 14 |
| D-7 | 字体设置标题 | `ThemeConfigScreen.kt:263` `ClickableSettingItem(title = stringResource(R.string.font_setting), ...)`（「字体设置」） | `ThemeSettingsPage.ets:784` `UiAction({ showDivider: false, title: '字体设置', ... })` | — | ✓ 文案相同 |
| D-8 | 字体设置副标题 | `ThemeConfigScreen.kt:263-265` `ClickableSettingItem(title = ..., onClick = ...)`（**无 description**） | `ThemeSettingsPage.ets:785` `detail: this.appFontSummary()` | 自造 | ⚠ 上游无副标题，本地显示当前字体名 |
| D-9 | 字体设置跳转 | `ThemeConfigScreen.kt:265` `onClick = { onIntent(ThemeConfigIntent.ShowSheet(ThemeConfigSheet.Font)) }` | `ThemeSettingsPage.ets:786` `onSelect: () => { this.activeSheet = 'font'; }` | — | ✓ 都开字体弹层 |
| D-10 | 自定义颜色条件 | `ThemeConfigScreen.kt:267` `if (theme.appTheme == "12" && (!isMiuixEngine \|\| theme.useMiuixMonet)) {` | `ThemeSettingsPage.ets:789` `if (this.paletteIndex === 12) {` | 偏差 | ⚠ 上游多一个引擎条件，本地只判主题序号 |
| D-11 | 自定义颜色文案 | `ThemeConfigScreen.kt:268` `ClickableSettingItem(title = stringResource(R.string.custom_theme_colors), ...)`（「自定义颜色」） | `ThemeSettingsPage.ets:790` `UiAction({ title: '自定义颜色', detail: this.customColorSummary(), ... })` | — | ✓ 标题文案相同 |
| D-12 | 自定义颜色副标题 | `ThemeConfigScreen.kt:268` `ClickableSettingItem(title = ..., onClick = onNavigateToCustomTheme)`（**无 description**） | `ThemeSettingsPage.ets:790` `detail: this.customColorSummary()` | 自造 | ⚠ 上游无副标题，本地显示自定义状态 |
| D-13 | 主题风格下拉 | `ThemeConfigScreen.kt:273-278` `DropdownListSettingItem(title = stringResource(R.string.compose_engine), selectedValue = appShell.composeEngine, displayEntries = stringArrayResource(R.array.composeEngine), entryValues = stringArrayResource(R.array.composeEngine_value), onValueChange = { onIntent(ThemeConfigIntent.SetComposeEngine(it)) })` | 无 —— `grep -rn '主题风格\|composeEngine' entry/src/main/ets` 0 命中 | 遗漏 | ⚠ 上游有「主题风格」下拉，本地无 Compose/Miuix 引擎 |
| D-14 | 切换图标标题 | `ThemeConfigScreen.kt:284` `ClickableSettingItem(title = stringResource(R.string.change_icon), ...)`（「切换图标」） | `ThemeSettingsPage.ets:797` `UiAction({ title: '切换图标', ... })` | — | ✓ 文案相同 |
| D-15 | 切换图标副标题 | `ThemeConfigScreen.kt:286` `description = stringResource(R.string.change_icon_summary)`（「切换软件显示在桌面的图标」） | `ThemeSettingsPage.ets:798` `detail: '切换软件显示在桌面的图标'` | — | ✓ 逐字相同 |
| D-16 | 切换图标跳转 | `ThemeConfigScreen.kt:287` `onClick = { onIntent(ThemeConfigIntent.ShowSheet(ThemeConfigSheet.LauncherIcon)) }` | `ThemeSettingsPage.ets:799` `onSelect: () => { this.activeSheet = 'launcherIcon'; }` | — | ✓ 都开图标弹层 |
| D-17 | 预见性返回标题 | `ThemeConfigScreen.kt:291` `SwitchSettingItem(title = stringResource(R.string.predictive_back), ...)`（「预见性返回手势」） | `ThemeSettingsPage.ets:803` `ThemeSwitchRow({ title: '预见性返回手势', ... })` | — | ✓ 文案相同 |
| D-18 | 预见性返回副标题 | `ThemeConfigScreen.kt:293` `description = stringResource(R.string.predictive_back_summary)`（「启用系统预见性返回手势」） | `ThemeSettingsPage.ets:803` `detail: '启用系统预见性返回手势'` | — | ✓ 逐字相同 |
| D-19 | 预见性返回绑定 | `ThemeConfigScreen.kt:294` `checked = appShell.predictiveBackEnabled` | `ThemeSettingsPage.ets:803` `checked: this.predictiveBack` | — | ✓ 同一语义字段 |
| D-20 | 共享元素标题 | `ThemeConfigScreen.kt:301` `SwitchSettingItem(title = stringResource(R.string.reader_shared_element), ...)`（「阅读界面共享元素动画」） | `ThemeSettingsPage.ets:806` `ThemeSwitchRow({ title: '阅读界面共享元素动画', ... })` | — | ✓ 文案相同 |
| D-21 | 共享元素副标题 | `ThemeConfigScreen.kt:303` `description = stringResource(R.string.reader_shared_element_summary)`（「进入阅读界面时从封面展开，关闭后使用渐变过渡」） | `ThemeSettingsPage.ets:806` `detail: '进入阅读界面时从封面展开，关闭后使用渐变过渡'` | — | ✓ 逐字相同 |
| D-22 | 共享元素绑定 | `ThemeConfigScreen.kt:304` `checked = appShell.readerSharedElementEnabled` | `ThemeSettingsPage.ets:806` `checked: this.readerSharedElement` | — | ✓ 同一语义字段 |
| D-23 | 字体大小标题 | `ThemeConfigScreen.kt:309` `SliderSettingItem(title = stringResource(R.string.font_scale), ...)`（「字体大小」） | `ThemeSettingsPage.ets:810` `Text('字体大小')` | — | ✓ 文案相同 |
| D-24 | 字体大小值文案 | `ThemeConfigScreen.kt:311` `valueLabel = { context.getString(R.string.font_scale_summary, it / 10f) }`（「当前字体大小: %.1f」） | `ThemeSettingsPage.ets:811` `Text(\`当前字体大小: ${(this.fontScale / 10).toFixed(1)}\`)` | — | ✓ 格式与精度一致 |
| D-25 | 字体大小范围 | `ThemeConfigScreen.kt:316` `valueRange = 8f..16f, steps = 7` | `ThemeSettingsPage.ets:813` `Slider({ value: this.fontScale, min: 8, max: 16, step: 1, style: SliderStyle.OutSet })` | 偏差 | ⚠ 上游 steps=7（8..16 九档），本地 step=1（同九档但走原生 Slider） |
| D-26 | 字体大小默认值 | `ThemeConfigScreen.kt:314-315` `value = appShell.fontScale.toFloat()` / `defaultValue = 10f` —— 滑块展开后「默认」按钮一键回 10 | `data/ThemeSettingsRepository.ets:44` `export const FONT_SCALE_DEFAULT: number = 10;`、`:319` `fontScale: FONT_SCALE_DEFAULT` —— 默认值同为 10，但**没有复位入口**（`UiSlider.ets` 无 `defaultValue` 参数） | 偏差 | ⚠ 默认值相同，上游能一键复位到 10，本地只能手动拖回 |
| D-27 | 字体大小行内边距 | `ThemeConfigScreen.kt:309-318` `SliderSettingItem(...)` → `SettingItem.kt:105-175` 走 M3 `ListItem` 默认（16dp 水平 / 12dp 垂直） | `ThemeSettingsPage.ets:816` `.padding({ left: 16, right: 16, top: 12, bottom: 8 })` | 偏差 | ⚠* 水平 16 相同，垂直 12 vs 12/8（上 12 下 8） |
| D-28 | 主题管理标题 | `ThemeConfigScreen.kt:324` `ClickableSettingItem(title = stringResource(R.string.theme_pack), ...)`（「主题管理」） | `ThemeSettingsPage.ets:819` `UiAction({ title: '主题管理', ... })` | — | ✓ 文案相同 |
| D-29 | 主题管理副标题 | `ThemeConfigScreen.kt:326` `description = stringResource(R.string.theme_pack_s)`（「管理、导入导出完整主题包」） | `ThemeSettingsPage.ets:819` `detail: '管理、导入导出完整主题包'` | — | ✓ 逐字相同 |
| D-30 | 背景图片标题 | `ThemeConfigScreen.kt:329` `ClickableSettingItem(title = stringResource(R.string.background_image), ...)`（「背景图片」） | `ThemeSettingsPage.ets:824` `UiAction({ title: '背景图片', ... })` | — | ✓ 文案相同 |
| D-31 | 背景图片副标题 | `ThemeConfigScreen.kt:331` `description = "日间/夜间背景图与背景虚化"` | `ThemeSettingsPage.ets:381-388` `appBackgroundSummary()`：无图时返回 `'日间/夜间背景图与背景虚化'` | 偏差 | ⚠ 上游固定文案，本地选图后换成「已选日间，点击展开」 |
| D-32 | 背景图片跳转 | `ThemeConfigScreen.kt:332` `onClick = { onIntent(ThemeConfigIntent.ShowSheet(ThemeConfigSheet.BackgroundImage(BackgroundImageTarget.App))) }` | `ThemeSettingsPage.ets:824` `onSelect: () => { this.activeSheet = 'backgroundImage'; }` | — | ✓ 都开背景弹层 |
| D-33 | 条目总数 | `ThemeConfigScreen.kt:253-342` 共 10 个 `SettingItem`（纯黑/字体设置/自定义颜色/主题风格/切换图标/预见性返回/共享元素/字体大小/主题管理/背景图片） | `ThemeSettingsPage.ets:768-826` 共 9 个（少「主题风格」） | 遗漏 | ⚠ 差 1 项，即 D-13 |

### E. 主界面组

分组标题「主界面」。两边条目集合完全相同（六项），但**顺序不同**：上游把「显示状态栏」「启用滑动时动画」「顶栏与底栏」排在「平板界面」「多栏布局」**之前**，本地把它们排在**之后**。这是外观页唯一一处整组顺序错位。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 分组标题 | `ThemeConfigScreen.kt:344` `SplicedColumnGroup(title = stringResource(R.string.main_activity))`（「主界面」） | `ThemeSettingsPage.ets:828` `ThemeGroupColumn({ title: '主界面' })` | — | ✓ 文案相同 |
| E-2 | 首页与导航标题 | `ThemeConfigScreen.kt:345` `ClickableSettingItem(title = stringResource(R.string.main_navigation_settings), ...)`（「首页与导航」） | `ThemeSettingsPage.ets:831` `UiAction({ title: '首页与导航', ... })` | — | ✓ 文案相同 |
| E-3 | 首页与导航副标题 | `ThemeConfigScreen.kt:347` `description = stringResource(R.string.main_navigation_settings_summary)`（「配置首页、发现、订阅、默认主页和导航栏图标」） | `ThemeSettingsPage.ets:832` `detail: this.navigationSummary()` | 偏差 | ⚠ 上游固定文案，本地显示「默认书架 · 5 项」这类实时状态 |
| E-4 | 首页与导航跳转 | `ThemeConfigScreen.kt:348` `onClick = { onIntent(ThemeConfigIntent.ShowSheet(ThemeConfigSheet.MainNavigation)) }` | `ThemeSettingsPage.ets:833` `onSelect: () => { this.activeSheet = 'mainNavigation'; }` | — | ✓ 都开导航弹层 |
| E-5 | 显示状态栏标题 | `ThemeConfigScreen.kt:352` `SwitchSettingItem(title = stringResource(R.string.show_status), ...)`（「显示状态栏」） | `ThemeSettingsPage.ets:857` `ThemeSwitchRow({ title: '显示状态栏', ... })` | — | ✓ 文案相同 |
| E-6 | 显示状态栏绑定 | `ThemeConfigScreen.kt:354` `checked = appShell.showStatusBar` | `ThemeSettingsPage.ets:857` `checked: this.showStatusBarVisible` | — | ✓ 同一语义字段 |
| E-7 | 滑动动画标题 | `ThemeConfigScreen.kt:362` `SwitchSettingItem(title = stringResource(R.string.show_swipe_animation), ...)`（「启用滑动时动画」） | `ThemeSettingsPage.ets:860` `ThemeSwitchRow({ title: '启用滑动时动画', ... })` | — | ✓ 文案相同 |
| E-8 | 滑动动画绑定 | `ThemeConfigScreen.kt:364` `checked = appShell.swipeAnimation` | `ThemeSettingsPage.ets:860` `checked: this.swipeAnimationEnabled` | — | ✓ 同一语义字段 |
| E-9 | 顶栏与底栏标题 | `ThemeConfigScreen.kt:371` `ClickableSettingItem(title = stringResource(R.string.top_bottom_bar_settings), ...)`（「顶栏与底栏」） | `ThemeSettingsPage.ets:863` `UiAction({ title: '顶栏与底栏', ... })` | — | ✓ 文案相同 |
| E-10 | 顶栏与底栏副标题 | `ThemeConfigScreen.kt:373` `description = stringResource(R.string.top_bottom_bar_settings_summary)`（「配置顶栏按钮与底部导航栏」） | `ThemeSettingsPage.ets:413-421` `topBottomBarSummary()` 拼实时状态 | 偏差 | ⚠ 上游固定文案，本地显示「模糊 24/8 · 文字」这类摘要 |
| E-11 | 顶栏与底栏跳转 | `ThemeConfigScreen.kt:374` `onClick = { onIntent(ThemeConfigIntent.ShowSheet(ThemeConfigSheet.TopBottomBar)) }` | `ThemeSettingsPage.ets:863` `onSelect: () => { this.activeSheet = 'topBottomBar'; }` | — | ✓ 都开顶底栏弹层 |
| E-12 | 平板界面标题 | `ThemeConfigScreen.kt:378` `DropdownListSettingItem(title = stringResource(R.string.tabletInterface), ...)`（「导航布局」） | `ThemeSettingsPage.ets:837` `UiDropdown({ title: '平板界面', ... })` | 偏差 | ⚠ 上游标题是「导航布局」，本地「平板界面」 |
| E-13 | 平板界面取值 | `ThemeConfigScreen.kt:380` `selectedValue = appShell.tabletInterface` | `ThemeSettingsPage.ets:838` `option: this.tabletInterface` | — | ✓ 同一字段 |
| E-14 | 平板界面选项 | `ThemeConfigScreen.kt:381` `displayEntries = stringArrayResource(R.array.tabletInterface), entryValues = stringArrayResource(R.array.tabletInterface_value)` | `ThemeSettingsPage.ets:839-841` `options: TABLET_INTERFACE_VALUES, labelOf: tabletInterfaceLabel` | — | ✓ 同为四档（`MainNavigationSettings.ets:50`） |
| E-15 | 多栏布局标题 | `ThemeConfigScreen.kt:389` `DropdownListSettingItem(title = stringResource(R.string.multi_pane_layout), ...)`（「多栏布局」） | `ThemeSettingsPage.ets:848` `UiDropdown({ title: '多栏布局', ... })` | — | ✓ 文案相同 |
| E-16 | 多栏布局取值 | `ThemeConfigScreen.kt:391` `selectedValue = appShell.multiPaneMode` | `ThemeSettingsPage.ets:849` `option: this.multiPaneMode` | — | ✓ 同一字段 |
| E-17 | 多栏布局选项 | `ThemeConfigScreen.kt:392-393` `displayEntries = stringArrayResource(R.array.multi_pane_layout_entries), entryValues = stringArrayResource(R.array.multi_pane_layout_values)` | `ThemeSettingsPage.ets:850-852` `options: MULTI_PANE_VALUES, labelOf: multiPaneModeLabel` | — | ✓ 四档文案与上游 `multi_pane.xml` 逐字一致 |
| E-18 | 条目顺序 | `ThemeConfigScreen.kt:344-396` 首页与导航(345) → 显示状态栏(352) → 滑动动画(362) → 顶栏与底栏(371) → 平板界面(378) → 多栏布局(389) | `ThemeSettingsPage.ets:828-865` 首页与导航(831) → 平板界面(836) → 多栏布局(847) → 显示状态栏(856) → 滑动动画(859) → 顶栏与底栏(862) | 偏差 | ⚠ 三项位置互换，用户看到的排列不同 |
| E-19 | 上游 TODO 注释 | `ThemeConfigScreen.kt:361` `//TODO:这个可以不要了，在删掉原来的设置页以后删` | 无 | — | ✓ 注释不属用户可见，本地不抄正确 |

### F. 书籍详情页组

分组标题「书籍详情页」。两边四项、顺序一致：跟随封面取色 → 网络封面背景 → 默认封面背景 → 作者搜索回退。两个下拉的选项集合需要单独比对。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 分组标题 | `ThemeConfigScreen.kt:398` `SplicedColumnGroup(title = stringResource(R.string.book_info_page))`（「书籍详情页」） | `ThemeSettingsPage.ets:867` `ThemeGroupColumn({ title: '书籍详情页' })` | — | ✓ 文案相同 |
| F-2 | 跟随取色标题 | `ThemeConfigScreen.kt:399` `SwitchSettingItem(title = stringResource(R.string.book_info_follow_cover_color), ...)`（「界面颜色跟随封面取色」） | `ThemeSettingsPage.ets:869` `ThemeSwitchRow({ title: '界面颜色跟随封面取色', ... })` | — | ✓ 文案相同 |
| F-3 | 跟随取色副标题 | `ThemeConfigScreen.kt:401` `description = stringResource(R.string.book_info_follow_cover_color_summary)`（「仅在显示背景封面时生效」） | `ThemeSettingsPage.ets:869` `detail: '仅在显示背景封面时生效'` | — | ✓ 逐字相同 |
| F-4 | 跟随取色绑定 | `ThemeConfigScreen.kt:402` `checked = theme.bookInfoFollowCoverColor` | `ThemeSettingsPage.ets:869` `checked: this.bookInfoFollowCoverColor` | — | ✓ 同一字段 |
| F-5 | 网络封面背景标题 | `ThemeConfigScreen.kt:407` `DropdownListSettingItem(title = stringResource(R.string.book_info_network_cover_background), ...)`（「网络封面背景设置」） | `ThemeSettingsPage.ets:872` `UiDropdown({ title: '网络封面背景设置', ... })` | — | ✓ 文案相同 |
| F-6 | 网络封面背景选项顺序 | `arrays.xml:351-355` `book_info_background_blur_entries` 依次为 `book_info_background_blur_off` / `_on` / `_off_for_default`；`array_values.xml:135-139` 值依次 `off` / `on` / `off_for_default` —— **关闭在前、开启居中** | `ThemeSettingsPage.ets:508` `return [BOOK_INFO_BACKGROUND_ON, BOOK_INFO_BACKGROUND_OFF, BOOK_INFO_BACKGROUND_OFF_FOR_DEFAULT];` —— **开启在前** | 偏差 | ⚠ 三档都在，但第一项与第二项对调：上游下拉首项「关闭模糊封面」，本地首项「开启模糊封面」 |
| F-7 | 网络封面背景标签 | `values-zh-rCN/strings.xml:1751-1753` `off`=关闭模糊封面、`on`=开启模糊封面、`off_for_default`=不显示背景封面 | `ThemeSettingsPage.ets:571-573` `if (value === BOOK_INFO_BACKGROUND_OFF) { return '关闭模糊封面'; }` / `if (value === BOOK_INFO_BACKGROUND_OFF_FOR_DEFAULT) { return '不显示背景封面'; }` / 否则 `'开启模糊封面'` | — | ✓ 三条中文逐字相同（差异只在顺序，见 F-6） |
| F-8 | 默认封面背景标题 | `ThemeConfigScreen.kt:416` `DropdownListSettingItem(title = stringResource(R.string.book_info_default_cover_background), ...)`（「默认封面背景设置」） | `ThemeSettingsPage.ets:875` `UiDropdown({ title: '默认封面背景设置', ... })` | — | ✓ 文案相同 |
| F-9 | 默认封面背景选项顺序 | `ThemeConfigScreen.kt:418-419` `selectedValue = theme.bookInfoDefaultCoverBackground` + 同一对数组（`off` 在前） | `ThemeSettingsPage.ets:875` 复用 `coverBackgroundOptions()`（`on` 在前） | 偏差 | ⚠ 同 F-6，首项对调 |
| F-10 | 作者搜索标题 | `ThemeConfigScreen.kt:425` `SwitchSettingItem(title = stringResource(R.string.book_info_author_search_fallback), ...)`（「无关联规则时按作者搜索」） | `ThemeSettingsPage.ets:878` `ThemeSwitchRow({ title: '无关联规则时按作者搜索', ... })` | — | ✓ 文案相同 |
| F-11 | 作者搜索副标题 | `ThemeConfigScreen.kt:427` `description = stringResource(R.string.book_info_author_search_fallback_summary)` | `ThemeSettingsPage.ets:879` `detail: '书源未配置关联书籍（relatedBooks）规则时，用当前书源搜索作者名，把作者的其它作品显示为关联书籍'` | — | ✓ 逐字相同 |
| F-12 | 作者搜索绑定 | `ThemeConfigScreen.kt:428` `checked = theme.bookInfoAuthorSearchFallback` | `ThemeSettingsPage.ets:877-884` `checked: this.bookInfoAuthorSearchFallback` | — | ✓ 同一字段 |
| F-13 | 条目顺序 | `ThemeConfigScreen.kt:399-432` 跟随取色(399) → 网络封面(407) → 默认封面(416) → 作者搜索(425) | `ThemeSettingsPage.ets:867-885` 跟随取色(869) → 网络封面(872) → 默认封面(875) → 作者搜索(877) | — | ✓ 顺序一致 |

### G. 护眼模式组

分组标题「护眼模式」。上游用 `AnimatedVisibility(visible = theme.isEyeProtectionConfigured)` 控制「色温 / 定时开启 / 起止时间」三块是否出现；本地用 `if (this.eyeProtectionEnabled || this.eyeProtectionAutoNight)`——**条件表达式不同**。色温那行的副标题两边文案也不同。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 分组标题 | `ThemeConfigScreen.kt:435` `SplicedColumnGroup(title = stringResource(R.string.eye_protection))`（「护眼模式」） | `ThemeSettingsPage.ets:887` `ThemeGroupColumn({ title: '护眼模式' })` | — | ✓ 文案相同 |
| G-2 | 启用护眼标题 | `ThemeConfigScreen.kt:436` `SwitchSettingItem(title = stringResource(R.string.eye_protection_enabled), ...)`（「启用护眼模式」） | `ThemeSettingsPage.ets:889` `ThemeSwitchRow({ title: '启用护眼模式', ... })` | — | ✓ 文案相同 |
| G-3 | 启用护眼副标题 | `ThemeConfigScreen.kt:438` `description = stringResource(R.string.eye_protection_enabled_summary)`（「使用暖色调降低蓝光」） | `ThemeSettingsPage.ets:889` `detail: '使用暖色调降低蓝光'` | — | ✓ 逐字相同 |
| G-4 | 启用护眼绑定 | `ThemeConfigScreen.kt:439` `checked = theme.eyeProtectionEnabled` | `ThemeSettingsPage.ets:889` `checked: this.eyeProtectionEnabled` | — | ✓ 同一字段 |
| G-5 | 自动开启标题 | `ThemeConfigScreen.kt:445` `SwitchSettingItem(title = stringResource(R.string.eye_protection_auto_night), ...)`（「深色模式时自动开启」） | `ThemeSettingsPage.ets:892` `ThemeSwitchRow({ title: '深色模式时自动开启', ... })` | — | ✓ 文案相同 |
| G-6 | 自动开启副标题 | `ThemeConfigScreen.kt:447` `description = stringResource(R.string.eye_protection_auto_night_summary)`（「跟随阅读界面的深色/浅色模式自动切换」） | `ThemeSettingsPage.ets:892` `detail: '跟随阅读界面的深色/浅色模式自动切换'` | — | ✓ 逐字相同 |
| G-7 | 自动开启绑定 | `ThemeConfigScreen.kt:448` `checked = theme.eyeProtectionAutoNight` | `ThemeSettingsPage.ets:892` `checked: this.eyeProtectionAutoNight` | — | ✓ 同一字段 |
| G-8 | 展开条件 | `ThemeConfigScreen.kt:454` `AnimatedVisibility(visible = theme.isEyeProtectionConfigured) {` | `ThemeSettingsPage.ets:894` `if (this.eyeProtectionEnabled \|\| this.eyeProtectionAutoNight) {` | 偏差 | ⚠ 上游看「是否配置过」，本地看「当前是否开启」 |
| G-9 | 色温标题 | `ThemeConfigScreen.kt:456` `SliderSettingItem(title = stringResource(R.string.color_temperature), ...)`（「色温」） | `ThemeSettingsPage.ets:897` `UiSlider({ title: '色温', ... })` | — | ✓ 文案相同 |
| G-10 | 色温副标题 | `ThemeConfigScreen.kt:458` `description = stringResource(R.string.color_temperature_summary, theme.colorTemperature)`（「当前色温：%1$d」） | `ThemeSettingsPage.ets:898` `detail: eyeProtectionActive ? \`当前生效：${intensity}\` : \`强度 ${intensity}\`` | 偏差 | ⚠ 上游「当前色温：N」，本地两种措辞且带「生效」前缀 |
| G-11 | 色温范围 | `ThemeConfigScreen.kt:464` `valueRange = 0f..100f` | `ThemeSettingsPage.ets:899-900` `minValue: 0, maxValue: 100` | — | ✓ 0..100 |
| G-12 | 色温默认值 | `ThemeConfigScreen.kt:462` `value = theme.colorTemperature.toFloat(), defaultValue = 50f, valueRange = 0f..100f` —— 展开后「默认」按钮一键回 50 | `ThemeSettingsPage.ets:203` `@Prop eyeProtectionIntensity: number = 50;` —— 默认值同为 50，但**没有复位入口**（`UiSlider.ets` 无 `defaultValue` 参数） | 偏差 | ⚠ 默认值相同，上游能一键复位到 50，本地只能手动拖回 |
| G-13 | 定时开启标题 | `ThemeConfigScreen.kt:470` `SwitchSettingItem(title = stringResource(R.string.eye_protection_schedule), ...)`（「定时开启」） | `ThemeSettingsPage.ets:907` `ThemeSwitchRow({ title: '定时开启', ... })` | — | ✓ 文案相同 |
| G-14 | 定时开启副标题 | `ThemeConfigScreen.kt:472` `description = stringResource(R.string.eye_protection_schedule_summary)`（「仅在设定的时间段内生效」） | `ThemeSettingsPage.ets:907` `detail: '仅在设定的时间段内生效'` | — | ✓ 逐字相同 |
| G-15 | 定时开启绑定 | `ThemeConfigScreen.kt:473` `checked = theme.eyeProtectionSchedule` | `ThemeSettingsPage.ets:907` `checked: this.eyeProtectionSchedule` | — | ✓ 同一字段 |
| G-16 | 起止时间出现条件 | `ThemeConfigScreen.kt:479` `AnimatedVisibility(visible = theme.eyeProtectionSchedule) {` | `ThemeSettingsPage.ets:910` `if (this.eyeProtectionSchedule) {` | — | ✓ 条件相同 |
| G-17 | 开始时间标题 | `ThemeConfigScreen.kt:481` `ClickableSettingItem(title = stringResource(R.string.eye_protection_start_time), ...)`（「开始时间」） | `ThemeSettingsPage.ets:911` `UiAction({ title: '开始时间', detail: this.eyeProtectionStartTime })` | — | ✓ 文案相同 |
| G-18 | 结束时间标题 | `ThemeConfigScreen.kt:493` `ClickableSettingItem(title = stringResource(R.string.eye_protection_end_time), ...)`（「结束时间」） | `ThemeSettingsPage.ets:915` `UiAction({ title: '结束时间', detail: this.eyeProtectionEndTime })` | — | ✓ 文案相同 |
| G-19 | 时间选择器 | `ThemeConfigScreen.kt:484` `onClick = { onIntent(ThemeConfigIntent.RequestTimePicker(ThemeTimeField.EyeProtectionStart, theme.eyeProtectionStartTime)) }` | `ThemeSettingsPage.ets:512-520` `pickEyeProtectionTime(isStart)` → `showTimePickerDialog({ selected, useMilitaryTime: true, ... })` | — | ✓ 都是 24 小时制系统时间选择器 |
| G-20 | 时间显示位置 | `ThemeConfigScreen.kt:483` `option = theme.eyeProtectionStartTime`（`ClickableSettingItem` 的 `option` 在行尾右侧） | `ThemeSettingsPage.ets:911` `detail: this.eyeProtectionStartTime`（`UiAction` 的 `detail` 在标题下方） | 偏差 | ⚠ 上游时间在行右侧，本地在标题下方 |

### H. 模糊效果组

分组标题「模糊效果」。上游两项：「启用控件模糊」常驻，「启用渐变模糊」在开模糊时出现。本地同构。差别只在第二项的过渡动画：上游用 `AnimatedVisibility` 默认展开动画，本地显式给 `TransitionEffect.OPACITY.animation({ duration: DURATION_FADE })`。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 分组标题 | `ThemeConfigScreen.kt:511` `SplicedColumnGroup(title = stringResource(R.string.blur_effects))`（「模糊效果」） | `ThemeSettingsPage.ets:923` `ThemeGroupColumn({ title: '模糊效果' })` | — | ✓ 文案相同 |
| H-2 | 启用控件模糊标题 | `ThemeConfigScreen.kt:512` `SwitchSettingItem(title = stringResource(R.string.is_blur_enable), ...)`（「启用控件模糊」） | `ThemeSettingsPage.ets:925` `ThemeSwitchRow({ title: '启用控件模糊', ... })` | — | ✓ 文案相同 |
| H-3 | 启用控件模糊副标题 | `ThemeConfigScreen.kt:512-514` `SwitchSettingItem(title = ..., checked = theme.enableBlur, onCheckedChange = ...)`（**无 description**） | `ThemeSettingsPage.ets:925` `detail: '顶栏与底栏采样背后内容做毛玻璃'` | 自造 | ⚠ 上游无副标题，本地自加一句说明 |
| H-4 | 启用控件模糊绑定 | `ThemeConfigScreen.kt:514` `checked = theme.enableBlur` | `ThemeSettingsPage.ets:925` `checked: this.enableBlur` | — | ✓ 同一字段 |
| H-5 | 渐变模糊出现条件 | `ThemeConfigScreen.kt:517` `AnimatedVisibility(visible = theme.enableBlur) {` | `ThemeSettingsPage.ets:927` `if (this.enableBlur) {` | — | ✓ 条件相同 |
| H-6 | 渐变模糊标题 | `ThemeConfigScreen.kt:518` `SwitchSettingItem(title = stringResource(R.string.is_blur_progressive_enable), ...)`（「启用渐变模糊」） | `ThemeSettingsPage.ets:929` `ThemeSwitchRow({ title: '启用渐变模糊', ... })` | — | ✓ 文案相同 |
| H-7 | 渐变模糊绑定 | `ThemeConfigScreen.kt:520` `checked = theme.enableProgressiveBlur` | `ThemeSettingsPage.ets:929` `checked: this.enableProgressiveBlur` | — | ✓ 同一字段 |
| H-8 | 渐变模糊出现动画 | `ThemeConfigScreen.kt:517` `AnimatedVisibility(...)`（默认 `fadeIn + expandVertically`，`androidx.compose.animation` 默认 `EnterTransition`） | `ThemeSettingsPage.ets:930` `.transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE }))`（只有淡入，无高度展开） | 偏差 | ⚠ 上游带垂直展开，本地只有淡入 |

### I. 容器设置组

分组标题「容器设置」，是外观页最长的一组（上游 `:532-731` 共 199 行、13 个条目，本地 `:935-1044` 共 110 行、13 个条目）。条目集合与顺序完全一致，差别集中在**副标题措辞**：上游用 `dp` 作单位（`"${theme.baseCardCornerRadius}dp"`），本地用 `vp`；上游「边框粗细」「分割线粗细」「分割线长度」三个标题名与本地「边框宽度」「分隔线宽度」「分隔线长度」不同；上游「日间/夜间卡片边框颜色」是 `ClickableSettingItem` + 行尾 28dp 圆形色块，本地是 `UiDropdown` 下拉。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 分组标题 | `ThemeConfigScreen.kt:532` `SplicedColumnGroup(title = stringResource(R.string.theme_manage_section_container))`（「容器设置」） | `ThemeSettingsPage.ets:935` `ThemeGroupColumn({ title: '容器设置' })` | — | ✓ 文案相同 |
| I-2 | 容器背景图标题 | `ThemeConfigScreen.kt:533` `SwitchSettingItem(title = "容器背景图", ...)` | `ThemeSettingsPage.ets:937` `ThemeSwitchRow({ title: '容器背景图', ... })` | — | ✓ 文案相同 |
| I-3 | 容器背景图副标题 | `ThemeConfigScreen.kt:535` `description = "大容器和项目分别使用独立的日间/夜间图片"` | `ThemeSettingsPage.ets:937` `detail: '大容器和项目分别使用独立的日间/夜间图片'` | — | ✓ 逐字相同 |
| I-4 | 容器背景图绑定 | `ThemeConfigScreen.kt:536` `checked = theme.enableContainerBackgroundImage` | `ThemeSettingsPage.ets:937` `checked: this.enableContainerBackgroundImage` | — | ✓ 同一字段 |
| I-5 | 子项出现条件 | `ThemeConfigScreen.kt:541` `AnimatedVisibility(visible = theme.enableContainerBackgroundImage) {` | `ThemeSettingsPage.ets:939` `if (this.enableContainerBackgroundImage) {` | — | ✓ 条件相同 |
| I-6 | 大容器背景图片标题 | `ThemeConfigScreen.kt:545` `ClickableSettingItem("大容器背景图片", ...)` | `ThemeSettingsPage.ets:941` `UiAction({showDivider: false, title: '大容器背景图片', ...})` | — | ✓ 文案相同 |
| I-7 | 大容器背景图片副标题 | `ThemeConfigScreen.kt:547-553` `description = if (...isNullOrBlank() && ...isNullOrBlank()) stringResource(R.string.select_image) else "已选择"`（「选择图片」/「已选择」） | `ThemeSettingsPage.ets:550-556` `backgroundSummary(light, dark)`：都空→`'选择图片'`、都有→`'日间/夜间已选择'`、只日→`'已选日间，点击换图'`、只夜→`'已选夜间，点击换图'` | 偏差 | ⚠ 上游只有两档文案，本地四档且带「点击换图」 |
| I-8 | 项目背景图片标题 | `ThemeConfigScreen.kt:564` `ClickableSettingItem("项目背景图片", ...)` | `ThemeSettingsPage.ets:945` `UiAction({showDivider: false, title: '项目背景图片', ...})` | — | ✓ 文案相同 |
| I-9 | 项目背景图片副标题 | `ThemeConfigScreen.kt:566-572` `description = if (...isNullOrBlank() && ...isNullOrBlank()) stringResource(R.string.select_image) else "已选择"` | `ThemeSettingsPage.ets:945` `detail: this.backgroundSummary(this.itemBackgroundLight, this.itemBackgroundDark)` | 偏差 | ⚠ 同 I-7 |
| I-10 | 容器背景不透明度标题 | `ThemeConfigScreen.kt:585` `SliderSettingItem(container_opacity, ...)`（「容器背景不透明度」） | `ThemeSettingsPage.ets:951` `title: '容器背景不透明度'` | — | ✓ 文案相同 |
| I-11 | 容器背景不透明度副标题 | `ThemeConfigScreen.kt:587-590` `description = stringResource(R.string.container_opacity_summary, theme.containerOpacity)`（`"%d"`，**不带百分号**） | `ThemeSettingsPage.ets:952` `detail: \`${this.containerOpacity}%\`` | 偏差 | ⚠ 上游纯数字，本地带 `%` |
| I-12 | 容器背景不透明度范围 | `ThemeConfigScreen.kt:592-593` `defaultValue = 100f` / `valueRange = 0f..100f` | `ThemeSettingsPage.ets:954-955` `minValue: CONTAINER_OPACITY_MIN`(=0)、`maxValue: CONTAINER_OPACITY_MAX`(=100) | — | ✓ 0..100，默认 100（`:122` `@Prop containerOpacity = CONTAINER_OPACITY_MAX`） |
| I-13 | 关闭设置分组圆角标题 | `ThemeConfigScreen.kt:598` `SwitchSettingItem(disable_spliced_group_corner_radius, ...)`（「关闭设置分组圆角」） | `ThemeSettingsPage.ets:962` `ThemeSwitchRow({ title: '关闭设置分组圆角', ... })` | — | ✓ 文案相同 |
| I-14 | 关闭设置分组圆角副标题 | `ThemeConfigScreen.kt:600` `description = stringResource(R.string.disable_spliced_group_corner_radius_summary)`（「让 SplicedColumnGroup 使用直角外轮廓」） | `ThemeSettingsPage.ets:962` `detail: '让设置分组使用直角外轮廓'` | 偏差 | ⚠ 上游含内部类名，本地改写（`:959-960` 注释声明为上游文案缺陷） |
| I-15 | 覆盖卡片圆角标题 | `ThemeConfigScreen.kt:608` `SwitchSettingItem(base_card_corner_radius_override, ...)`（「覆盖卡片圆角」） | `ThemeSettingsPage.ets:965` `ThemeSwitchRow({ title: '覆盖卡片圆角', ... })` | — | ✓ 文案相同 |
| I-16 | 覆盖卡片圆角副标题 | `ThemeConfigScreen.kt:610` `description = stringResource(R.string.base_card_override_summary)`（「关闭时保留各卡片的默认值」） | `ThemeSettingsPage.ets:965` `detail: '关闭时保留各卡片的默认值'` | — | ✓ 逐字相同 |
| I-17 | 卡片圆角出现条件 | `ThemeConfigScreen.kt:616` `AnimatedVisibility(visible = theme.overrideBaseCardCornerRadius) {` | `ThemeSettingsPage.ets:967` `if (this.overrideCardCorner) {` | — | ✓ 条件相同 |
| I-18 | 卡片圆角副标题 | `ThemeConfigScreen.kt:619` `description = "${theme.baseCardCornerRadius}dp"` | `ThemeSettingsPage.ets:971` `detail: \`${this.cardCornerRadius}vp\`` | 偏差 | ⚠ 单位 dp vs vp |
| I-19 | 卡片圆角范围 | `ThemeConfigScreen.kt:620-622` `defaultValue = 16f, valueRange = 0f..40f, steps = 79, decimal = true` | `ThemeSettingsPage.ets:973-974` `minValue: CARD_RADIUS_MIN`(=0)、`maxValue: CARD_RADIUS_MAX`(=40)；`components/settings/UiSlider.ets:19` `@Prop stepValue: number = 1`、`:51` `Math.round(value)` | 偏差 | ⚠ 上游 81 档（0..40 步 0.5），本地 41 档（整数），`decimal` 拖不出 16.5 |
| I-43 | 卡片圆角默认值 | `ThemeConfigScreen.kt:621` `defaultValue = 16f` | `data/ThemeCardStyle.ets:45` `CARD_RADIUS_DEFAULT: number = 16` | — | ✓ 默认 16 相同 |
| I-44 | 边框/分隔线默认值 | `ThemeConfigScreen.kt:644` `defaultValue = 1f`、`:688` `defaultValue = 1f`、`:700` `defaultValue = 80f`、`:592` `defaultValue = 100f` | `data/ThemeCardStyle.ets:52` `CARD_BORDER_WIDTH_DEFAULT = 1`、`:60` `DIVIDER_WIDTH_DEFAULT = 1`、`:64` `DIVIDER_LENGTH_DEFAULT = 80`、`:56` `CONTAINER_OPACITY_DEFAULT = 100` | — | ✓ 四个默认值逐项相同 |
| I-20 | 覆盖卡片边框标题 | `ThemeConfigScreen.kt:630` `SwitchSettingItem(base_card_border_override, ...)`（「覆盖卡片边框」） | `ThemeSettingsPage.ets:981` `ThemeSwitchRow({ title: '覆盖卡片边框', ... })` | — | ✓ 文案相同 |
| I-21 | 覆盖卡片边框副标题 | `ThemeConfigScreen.kt:632` `description = stringResource(R.string.base_card_override_summary)`（同 I-16） | `ThemeSettingsPage.ets:981` `detail: '关闭时保留各卡片的默认值'` | — | ✓ 逐字相同 |
| I-22 | 边框项出现条件 | `ThemeConfigScreen.kt:638` `AnimatedVisibility(visible = theme.overrideBaseCardBorder) {` | `ThemeSettingsPage.ets:983` `if (this.overrideCardBorder) {` | — | ✓ 条件相同 |
| I-23 | 边框宽度标题 | `ThemeConfigScreen.kt:640` `SliderSettingItem(border_width, ...)`（`border_width` = 「边框粗细」） | `ThemeSettingsPage.ets:986` `title: '边框宽度'` | 偏差 | ⚠ 上游「边框粗细」，本地「边框宽度」 |
| I-24 | 边框宽度副标题 | `ThemeConfigScreen.kt:642` `description = "${theme.baseCardBorderWidth}dp"` | `ThemeSettingsPage.ets:987` `detail: \`${this.cardBorderWidth}vp\`` | 偏差 | ⚠ 单位 dp vs vp |
| I-25 | 边框宽度范围 | `ThemeConfigScreen.kt:643-645` `defaultValue = 1f, valueRange = 0f..5f, steps = 49, decimal = true` | `ThemeSettingsPage.ets:989-990` `minValue: CARD_BORDER_WIDTH_MIN`(=0)、`maxValue: CARD_BORDER_WIDTH_MAX`(=5)；`UiSlider.ets:19` `stepValue = 1`、`:51` `Math.round(value)` | 偏差 | ⚠ 上游 51 档（步 0.1），本地 6 档（整数），0.5vp 细边框拖不出来 |
| I-26 | 日间边框颜色标题 | `ThemeConfigScreen.kt:652` `BaseCardBorderColorSettingItem(base_card_border_color_day, ...)`（`base_card_border_color_day` = 「日间卡片边框颜色」） | `ThemeSettingsPage.ets:997` `title: '日间边框颜色'` | 偏差 | ⚠ 上游「日间卡片边框颜色」，本地「日间边框颜色」 |
| I-27 | 日间边框颜色控件 | `ThemeConfigScreen.kt:652-662` `BaseCardBorderColorSettingItem` → `ClickableSettingItem(title, option = "#${Integer.toHexString(color).uppercase()}" 或 base_card_border_color_default, onClick, trailingContent = 28dp 圆形色块)`（`:973-1000`） | `ThemeSettingsPage.ets:996-1001` `UiDropdown({showDivider: false, title, option: this.cardBorderColorDay, labelOf: borderColorLabel, options: cardBorderColorOptions(), onSelect})` | 偏差 | ⚠ 上游是点击开取色器 + 行尾色块，本地是下拉选预设色 |
| I-28 | 日间边框颜色默认文案 | `ThemeConfigScreen.kt:981-985` `option = if (color != 0) "#${Integer.toHexString(color).uppercase()}" else stringResource(R.string.base_card_border_color_default)`（「主题默认颜色」） | `ThemeSettingsPage.ets:577-580` `borderColorLabel(value)`：空→`'默认描边色'` | 偏差 | ⚠ 上游「主题默认颜色」，本地「默认描边色」 |
| I-29 | 夜间边框颜色标题 | `ThemeConfigScreen.kt:663` `BaseCardBorderColorSettingItem(base_card_border_color_night, ..., true)`（「夜间卡片边框颜色」） | `ThemeSettingsPage.ets:1006` `title: '夜间边框颜色'` | 偏差 | ⚠ 同 I-26 |
| I-48 | 夜间边框颜色控件 | `ThemeConfigScreen.kt:663-673` `BaseCardBorderColorSettingItem(title = base_card_border_color_night, color = theme.baseCardBorderColorNight, onClick = ShowSheet(BaseCardBorderColor(true)))` → 行尾 28dp 圆形色块（`:973-1000`） | `ThemeSettingsPage.ets:1005-1011` `UiDropdown({showDivider: false, title: '夜间边框颜色', option: this.cardBorderColorNight, labelOf: borderColorLabel, options: cardBorderColorOptions(), onSelect: (value) => this.onCardBorderColorChange(true, value)})` | 偏差 | ⚠ 同 I-27，上游点击开取色器 + 色块，本地下拉选预设色 |
| I-49 | 夜间边框颜色默认文案 | `ThemeConfigScreen.kt:981-985` `option = if (color != 0) "#${Integer.toHexString(color).uppercase()}" else stringResource(R.string.base_card_border_color_default)`（「主题默认颜色」） | `ThemeSettingsPage.ets:577-580` `borderColorLabel(value)`：空→`'默认描边色'` | 偏差 | ⚠ 同 I-28，上游「主题默认颜色」，本地「默认描边色」 |
| I-30 | 显示分隔线标题 | `ThemeConfigScreen.kt:676` `SwitchSettingItem(show_divider_line, ...)`（「显示分隔线」） | `ThemeSettingsPage.ets:1015` `ThemeSwitchRow({ title: '显示分隔线', ... })` | — | ✓ 文案相同 |
| I-31 | 显示分隔线绑定 | `ThemeConfigScreen.kt:678` `checked = theme.enableItemDivider` | `ThemeSettingsPage.ets:1015` `checked: this.enableItemDivider` | — | ✓ 同一字段 |
| I-32 | 分隔线项出现条件 | `ThemeConfigScreen.kt:683` `if (theme.enableItemDivider) {` | `ThemeSettingsPage.ets:1017` `if (this.enableItemDivider) {` | — | ✓ 条件相同（**注意上游这里是 `if` 不是 `AnimatedVisibility`**） |
| I-33 | 分隔线宽度标题 | `ThemeConfigScreen.kt:684` `SliderSettingItem(theme_config_divider_width, ...)`（「分割线粗细」） | `ThemeSettingsPage.ets:1020` `title: '分隔线宽度'` | 偏差 | ⚠ 上游「分割线粗细」，本地「分隔线宽度」；且上游用「分割」、本地用「分隔」 |
| I-34 | 分隔线宽度副标题 | `ThemeConfigScreen.kt:686` `description = "${theme.itemDividerWidth}dp"` | `ThemeSettingsPage.ets:1020` `detail: \`${this.dividerWidth}vp\`` | 偏差 | ⚠ 单位 dp vs vp |
| I-35 | 分隔线宽度范围 | `ThemeConfigScreen.kt:687-689` `defaultValue = 1f, valueRange = 0f..5f, steps = 49, decimal = true` | `ThemeSettingsPage.ets:1021` `minValue: DIVIDER_WIDTH_MIN`(=0)、`maxValue: DIVIDER_WIDTH_MAX`(=5)；`UiSlider.ets:19/51` 步长 1 + `Math.round` | 偏差 | ⚠ 同 I-25，上游 51 档本地 6 档 |
| I-36 | 分隔线长度标题 | `ThemeConfigScreen.kt:696` `SliderSettingItem(theme_config_divider_length, ...)`（「分割线长度」） | `ThemeSettingsPage.ets:1028` `title: '分隔线长度'` | 偏差 | ⚠ 上游「分割线」，本地「分隔线」 |
| I-37 | 分隔线长度副标题 | `ThemeConfigScreen.kt:698` `description = "${theme.itemDividerLength.toInt()}%"` | `ThemeSettingsPage.ets:1028` `detail: \`${this.dividerLength}%\`` | — | ✓ 都带 `%` |
| I-38 | 分隔线长度范围 | `ThemeConfigScreen.kt:699-701` `defaultValue = 80f, valueRange = 30f..100f, steps = 14` | `ThemeSettingsPage.ets:1029` `minValue: DIVIDER_LENGTH_MIN`(=30)、`maxValue: DIVIDER_LENGTH_MAX`(=100) | — | ✓ 30..100，默认 80 |
| I-39 | 分隔线颜色标题 | `ThemeConfigScreen.kt:707` `ClickableSettingItem(tip_divider_color, ...)`（`tip_divider_color` = 「分隔线」） | `ThemeSettingsPage.ets:1036` `title: '分隔线颜色'` | 偏差 | ⚠ 上游标题就是「分隔线」，本地「分隔线颜色」 |
| I-40 | 分隔线颜色控件 | `ThemeConfigScreen.kt:707-730` `ClickableSettingItem(..., option = 有色则 "#${Integer.toHexString(...).uppercase()}" 否则 click_to_select, onClick = ShowSheet(DividerColor), trailingContent = 28dp 圆形色块带 1dp outlineVariant 描边)` | `ThemeSettingsPage.ets:1035-1040` `UiDropdown({showDivider: false, title, option: this.dividerColor, labelOf: borderColorLabel, options: dividerColorOptions(), onSelect})` | 偏差 | ⚠ 上游点击开取色器 + 色块，本地下拉选 7 个预设色 |
| I-41 | 分隔线颜色默认文案 | `ThemeConfigScreen.kt:709` `option = if (theme.itemDividerColor != 0) "#${...}" else stringResource(R.string.click_to_select)`（「点击选择」） | `ThemeSettingsPage.ets:577-580` `borderColorLabel(value)`：空→`'默认描边色'` | 偏差 | ⚠ 上游「点击选择」，本地「默认描边色」 |
| I-42 | 条目总数 | `ThemeConfigScreen.kt:532-731` 13 个条目（容器背景图/大容器/项目/不透明度/关闭分组圆角/覆盖卡片圆角/卡片圆角/覆盖卡片边框/边框宽度/日间色/夜间色/显示分隔线/宽度/长度/颜色 —— 计 15 项含子项） | `ThemeSettingsPage.ets:935-1044` 同 15 项 | — | ✓ 条目集合与顺序一致 |
| I-45 | 滑块行的展开形态 | `SliderSettingItem.kt:191-201` `SettingItem(title = title, option = displayDescription, expanded = expanded, onExpandChange = { if (expanded) { commitValue() }; expanded = it }, expandContent = { ... })` —— **滑块默认收起，点行才展开** | `components/settings/UiSlider.ets:24-71` 标题行与 `Slider({...})` 常驻展开，无 `expanded` 状态 | 偏差 | ⚠ 上游四行滑块（容器不透明度/卡片圆角/边框宽度/分隔线宽度/长度）都要点一下才见滑块，本地一进页面全是滑块 |
| I-46 | 滑块行的「编辑」输入 | `SliderSettingItem.kt:206-240` `AnimatedContent(targetState = isInputMode) { if (targetInputMode) { TextField(state = textFieldState, label = input_value_range, keyboardType = Number) } else { Slider(...) } }` + `:250-262` `ConfirmDismissButtonsRow(dismissText = if (isInputMode) slider else edit, confirmText = text_default)` | 无 —— `UiSlider.ets` 无 `TextField`、无 `isInputMode`；`grep -rn 'input_value_range\|text_default' entry/src/main/ets` 0 命中 | 遗漏 | ⚠ 上游每个滑块都能切文本精确输入、能一键复位默认值，本地只能拖 |
| I-47 | 滑块小数精度 | `SliderSettingItem.kt:88-90` `fun snap(v: Float): Float = if (decimal) (v * 10).roundToInt() / 10f else v.roundToInt().toFloat()` | `UiSlider.ets:51` `Math.max(this.minValue, Math.min(this.maxValue, Math.round(value)))` | 偏差 | ⚠ 上游 `decimal = true` 的三行可拖出 0.5/0.1 档，本地恒取整 |

### J. 恢复默认组

最后一组，上游不带 `title`（`ThemeConfigScreen.kt:737`），只有一个条目。本地同构。点下去两边都弹二次确认对话框。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 组标题 | `ThemeConfigScreen.kt:736` `SplicedColumnGroup {`（无 `title`） | `ThemeSettingsPage.ets:1045` `ThemeGroupColumn() {`（无 `title`） | — | ✓ 都无标题 |
| J-2 | 条目标题 | `ThemeConfigScreen.kt:738` `ClickableSettingItem(theme_config_reset_defaults, ...)`（「恢复默认主题配置」） | `ThemeSettingsPage.ets:1047` `UiAction({showDivider: false, title: '恢复默认主题配置', ...})` | — | ✓ 文案相同 |
| J-3 | 条目副标题 | `ThemeConfigScreen.kt:739` `description = stringResource(R.string.theme_config_reset_defaults_summary)`（「恢复外观页设置，不影响已保存主题和封面」） | `ThemeSettingsPage.ets:1047` `detail: '恢复外观页设置，不影响已保存主题和封面'` | — | ✓ 逐字相同 |
| J-4 | 二次确认标题 | `ThemeConfigScreen.kt:754` `AppAlertDialog(..., title = theme_config_reset_defaults, ...)`（「恢复默认主题配置」） | `ThemeSettingsPage.ets:584` `title: '恢复默认主题配置'` | — | ✓ 文案相同 |
| J-5 | 二次确认正文 | `ThemeConfigScreen.kt:756` `text = stringResource(R.string.theme_config_reset_defaults_confirm)`（`strings.xml:1778`「将恢复外观页中的主题、界面布局、背景图片、应用字体和导航图标等配置。已保存的主题、封面图集和书籍封面不会被删除。」） | `ThemeSettingsPage.ets:587` `message: '将恢复外观页中的主题、界面布局、背景图片、应用字体和导航图标等配置。已保存的主题、封面图集和书籍封面不会被删除。'` | — | ✓ 逐字相同 |
| J-6 | 确认按钮文案 | `ThemeConfigScreen.kt:757` `confirmText = stringResource(R.string.reset)`（`strings.xml:1202`「重置」） | `ThemeSettingsPage.ets:593` `value: '恢复'` | 偏差 | ⚠ 上游「重置」，本地「恢复」 |
| J-7 | 取消按钮文案 | `ThemeConfigScreen.kt:758` `dismissText = stringResource(R.string.cancel)`（`strings.xml:164`「取消」） | `ThemeSettingsPage.ets:589` `value: '取消'` | — | ✓ 文案相同 |

### K. 弹层与对话框

外观页共挂 6 个弹层，全部经 `activeSheet` 一个字段切换（本地注释 `:344`「同一节点只能挂一个 `bindSheet`」）。上游用 6 个独立的 `show` 布尔。两边弹层集合一致，差别在**面板高度策略**与**取色器实现**。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | 弹层挂载方式 | `ThemeConfigScreen.kt:782-969` 六个独立弹层组件（`BackgroundImageManageSheet`/`MainNavigationSettingsSheet`/`TopBottomBarSettingsSheet`/`LauncherIconPickerSheet`/`ColorPickerSheet`×2/`FontSelectSheet`） | `ThemeSettingsPage.ets:1053-1065` 单个 `.bindSheet(this.activeSheet.length > 0, this.SheetContent(), {...})` + `:605-697` 六个 `else if` 分支 | 偏差 | ⚠ 上游六个独立弹层可叠，本地单槽位不能叠 |
| K-2 | 面板底色 | `AppModalBottomSheet.kt:62` `sheetContainerColor = surfaceContainer` | `ThemeSettingsPage.ets:1062` `backgroundColor: this.themeColorSurfaceTertiary` | — | ✓ 同一色位（`themeColorSurfaceTertiary` = surfaceContainer） |
| K-3 | 拖柄 | `AppModalBottomSheet.kt` 默认带 drag handle | `ThemeSettingsPage.ets:1058` `dragBar: true` | — | ✓ 都有 |
| K-4 | 关闭按钮 | `AppModalBottomSheet.kt` 默认无右上关闭按钮 | `ThemeSettingsPage.ets:1059` `showClose: false` | — | ✓ 都无 |
| K-5 | 面板高度 | 上游按内容自适应（`AppModalBottomSheet` 内 `Column` 高度随内容） | `ThemeSettingsPage.ets:430-435` `sheetHeight()`：`backgroundImage`/`mainNavigation` → `SheetSize.FIT_CONTENT`；其余 → `620` | 偏差 | ⚠ 本地三档面板给固定 620，内容短时下方留白 |
| K-6 | 背景图片面板标题 | `ThemeConfigScreen.kt:836-841` `title = when (backgroundImageTarget) { App -> stringResource(R.string.background_image) ... }`（「背景图片」） | `ThemeSettingsPage.ets:667` `title: '背景图片'` | — | ✓ 文案相同 |
| K-7 | 背景图片面板选项档 | `ThemeConfigScreen.kt:790-806` `extraOption = BackgroundImageExtraOption.Blur(lightTitle = "日间背景图片虚化", darkTitle = "夜间背景图片虚化", lightValue = theme.backgroundImageBlurring, darkValue = theme.backgroundImageDarkBlurring)` | `ThemeSettingsPage.ets:668` `extraOption: blurExtraOption(this.appBackgroundBlur, this.appBackgroundNightBlur)` | — | ✓ 都是 Blur 档（日夜两滑块） |
| K-8 | 容器背景图片面板选项档 | `ThemeConfigScreen.kt:800-806` `LargeContainer 取 Opacity(title = "大容器背景图透明度", value = theme.appColumnBackgroundOpacity)`、`Item 取 Opacity(title = "项目背景图透明度", value = theme.glassCardBackgroundOpacity)` | `components/theme/BackgroundImageManageSheet.ets:75` `export function opacityExtraOption(title, value)` 已存在，但**全仓 0 个调用点**（`grep -rn 'opacityExtraOption' entry/src/main/ets` 只命中定义行）；`pages/ThemeSettingsPage.ets:941/945` 的「大容器背景图片」「项目背景图片」直接调 `onPickContainerBackground(true/false, false)` 开系统文件选择器 | 遗漏 | ⚠ 上游点这两行进的是带透明度滑块的图片面板，本地直接开文件选择器，透明度无处可调 |
| K-9 | 字体选择面板 | `ThemeConfigScreen.kt:948-969` `FontSelectSheet(..., startAction = MediumTonalButton(icon = Delete, contentDescription = clear), folderIcon = Add, folderContentDescription = select_folder, emptyText = theme_config_no_font_files)` | `ThemeSettingsPage.ets:607-620` `AppFontSheet({ selectedPath, folderPath, onSelectFont, onClearFont, onFolderChange })` | — | ✓ 四要素齐（清空/选文件夹/空态/选中） |
| K-10 | 取色器 | `ThemeConfigScreen.kt:917-946` 两个 `ColorPickerSheet`（分隔线色、边框色日夜） | 无独立取色器 —— `UiDropdown` + 预设色数组（`dividerColorOptions()` `:559-561`、`cardBorderColorOptions()`） | 偏差 | ⚠ 上游可任取颜色，本地只能选 7 个预设 |
| K-11 | 时间选择器 | `ThemeConfigScreen.kt:763-779` `TimePickerDialog(title, currentValue, onDismissRequest, onConfirm)` | `ThemeSettingsPage.ets:512-520` `showTimePickerDialog({ selected, useMilitaryTime: true, ... })` | — | ✓ 都是系统时间选择器，24 小时制 |


---

## 三、后端对照

### L、主题设置数据模型（12 项）

本节逐字段对照 `domain/model/settings/ThemeSettings.kt` 与本地 `data/ThemeCardStyle.ets`。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| L-1 | containerOpacity | `ThemeSettings.kt:27` `containerOpacity: Int = 100` | `ThemeCardStyle.ets:19` `containerOpacity: number`；默认常量 `CONTAINER_OPACITY_DEFAULT = 100`（`:56`） | — | ✓ 同名同默认，Int/number 等价 |
| L-2 | overrideBaseCardCornerRadius | `ThemeSettings.kt:28` `overrideBaseCardCornerRadius: Boolean = false` | `ThemeCardStyle.ets:23` `overrideBaseCardCornerRadius: boolean`（直接读快照） | — | ✓ 同名同义 |
| L-3 | baseCardCornerRadius | `ThemeSettings.kt:29` `baseCardCornerRadius: Float = 16f` | `ThemeCardStyle.ets:25` `baseCardCornerRadius: number`；默认常量 `CARD_RADIUS_DEFAULT = 16`（`:45`） | — | ✓ 默认 16 与 16f 等价 |
| L-4 | overrideBaseCardBorder | `ThemeSettings.kt:30` `overrideBaseCardBorder: Boolean = false` | `ThemeCardStyle.ets:27` `overrideBaseCardBorder: boolean`（直接读快照） | — | ✓ 同名同义 |
| L-5 | baseCardBorderWidth | `ThemeSettings.kt:31` `baseCardBorderWidth: Float = 1f` | `ThemeCardStyle.ets:29` `baseCardBorderWidth: number`；默认常量 `CARD_BORDER_WIDTH_DEFAULT = 1`（`:52`） | — | ✓ 默认 1 与 1f 等价 |
| L-6 | baseCardBorderColor | `ThemeSettings.kt:32` `baseCardBorderColor: Int = 0` | `ThemeCardStyle.ets:31` `baseCardBorderColorDay: string`；空串由 `BORDER_FALLBACK_LIGHT = #6A6D77`（`:70`）兜底 | 偏差 | ⚠* 上游无 Day 后缀且为 Int 色值，本地拆成 Day/Night 两个字符串字段 |
| L-7 | baseCardBorderColorNight | `ThemeSettings.kt:33` `baseCardBorderColorNight: Int = 0` | `ThemeCardStyle.ets:33` `baseCardBorderColorNight: string`；空串由 `BORDER_FALLBACK_DARK = #92949E`（`:71`）兜底 | — | ✓ 同名同义 |
| L-8 | disableSplicedColumnGroupCornerRadius | `ThemeSettings.kt:34` `disableSplicedColumnGroupCornerRadius: Boolean = false` | `ThemeCardStyle.ets:21` `disableSplicedColumnGroupCornerRadius: boolean`（直接读快照） | — | ✓ 同名同义 |
| L-9 | enableItemDivider | `ThemeSettings.kt:63` `enableItemDivider: Boolean = false` | `ThemeCardStyle.ets:35` `enableItemDivider: boolean`（直接读快照） | — | ✓ 同名同义 |
| L-10 | itemDividerWidth | `ThemeSettings.kt:64` `itemDividerWidth: Float = 1f` | `ThemeCardStyle.ets:37` `itemDividerWidth: number`；默认常量 `DIVIDER_WIDTH_DEFAULT = 1`（`:60`） | — | ✓ 默认 1 与 1f 等价 |
| L-11 | itemDividerLength | `ThemeSettings.kt:65` `itemDividerLength: Float = 80f` | `ThemeCardStyle.ets:39` `itemDividerLength: number`；默认常量 `DIVIDER_LENGTH_DEFAULT = 80`（`:64`） | — | ✓ 默认 80 与 80f 等价 |
| L-12 | itemDividerColor | `ThemeSettings.kt:66` `itemDividerColor: Int = 0` | `ThemeCardStyle.ets:41` `itemDividerColor: string`；空串由 `DIVIDER_COLOR_FALLBACK = #4D808080`（`:66`）兜底 | — | ✓ 同名同义 |

### M、快照与全局分发（5 项）

上游用 CompositionLocal 分发主题对象；本地没有等价物，用 `AppStorage` 广播。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| M-1 | 快照组装 12 字段 | 上游 `LocalAppUiConfiguration.current.theme` 直接取主题对象（3.2.3 注） | `pages/Index.ets:3674-3689` `themeCardStyleSnapshot()` 返回 12 个成员 | — | ✓ 12/12 字段一一对应 |
| M-2 | 全局分发机制 | 上游 CompositionLocal `LocalAppUiConfiguration.current.theme` | `pages/Index.ets:3712-3730` `publishThemeCardStyle()` 写 11 个 `AppStorage` 键 | — | ✓ 机制不同（CompositionLocal→AppStorage），语义等价 |
| M-3 | 设置变更触发 | 上游 Compose 重组自动跟随 | `pages/Index.ets` 21 处 `this.publishThemeCardStyle()`（`:2660`/`:2835`/`:2879`/`:2888`/`:2897`/`:2906`/`:2915`/`:2924`/`:2941`/`:2953`/`:2962`/`:2971`/`:2980`/`:2995`/`:3359`/`:3414`/`:3425`/`:3434`/`:3479`/`:3556`/`:3594`） | — | ✓ 每次设置变更后广播 |
| M-4 | 容器透明度分发 | 上游 `GlassCard.kt:75-76` 与 `:155` 把 `containerOpacity / 100f` 乘进容器色 alpha | `pages/Index.ets:3720` `themeCardBackground = resolveCardBackgroundColor(snapshot, isDark)`；`data/ThemeCardStyle.ets:169-176` 按 alpha 生成底色 | — | ✓ 不单独广播，由 `themeCardBackground` 带 alpha 承担 |
| M-5 | 启动偏好回填 | 上游 `ThemeConfigViewModel.kt:185-186` 落盘 `showRefactorTip`（原表 B-12） | `pages/Index.ets:2648`、`:2797-2801` 读磁盘偏好；`ThemeSettingsPage.ets:220-229` `load()` 回填重构提示条 | — | ✓ 重启后保持 |

### N、色位与字体缩放（4 项）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| N-1 | 色位总量 | `ui/theme/LegadoTheme.kt:26-83` `LegadoColorScheme` 定义 53 个色位（`:27-74` 48 个 M3 标准 + `:76-79` 4 个扩展 + `:82` `surfaceInput`） | `data/ThemePalette.ets:997-1022` `publishPaletteColors()` 广播 23 个唯一键 | 遗漏 | ⚠ 30 个上游色位本地无对应键；上游 `ui/` 真引用 34 个（材料值，未复算） |
| N-2 | 23 键映射 | 上游 53 个色位名 | 23 条全部明确：14 同名 + 9 异名（`appearance-impl-prompt.md:604-622`） | — | ✓ 无未映射键 |
| N-3 | 接口字段与广播 | `LegadoColorScheme:31` 与 `:35` 有 `secondary`、`tertiary` | `ThemePaletteColors` 25 字段（`ThemePalette.ets:31` 起），`publishPaletteColors()` 只广播 23 个；`:70` `secondary`、`:72` `tertiary` 有值不上屏 | 遗漏 | ⚠ 2 个字段有数值来源但无 `setOrCreate` |
| N-4 | 全局字号缩放 | ❓ 原文档未给上游行号 | `ThemeSettingsRepository.ets:41-43` FONT_SCALE_MIN=8 / MAX=16 / DEFAULT=10；`pages/Index.ets:3869` `setFontSizeScale(scale)`；`:3896` `registerFont` | 待确认 | ❓ 本地 8..16 / 默认 10 与材料口径相符，上游对应行未在现有材料中给出 |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、主题卡片预览 | 27 | 22 | 5 | 0 | 0 | 0 | 81.5% |
| B、重构提示条 | 12 | 6 | 6 | 0 | 0 | 0 | 50.0% |
| C、主题模式组 | 23 | 15 | 7 | 1 | 0 | 0 | 65.2% |
| D、无标题组 | 33 | 23 | 8 | 2 | 0 | 0 | 69.7% |
| E、主界面组 | 19 | 15 | 4 | 0 | 0 | 0 | 78.9% |
| F、书籍详情页组 | 13 | 11 | 2 | 0 | 0 | 0 | 84.6% |
| G、护眼模式组 | 20 | 16 | 4 | 0 | 0 | 0 | 80.0% |
| H、模糊效果组 | 8 | 6 | 2 | 0 | 0 | 0 | 75.0% |
| I、容器设置组 | 49 | 24 | 25 | 0 | 0 | 0 | 49.0% |
| J、恢复默认组 | 7 | 6 | 1 | 0 | 0 | 0 | 85.7% |
| K、弹层与对话框 | 11 | 7 | 4 | 0 | 0 | 0 | 63.6% |
| **前端小计** | **222** | **151** | **68** | **3** | **0** | **0** | **68.0%** |
| L、主题设置数据模型 | 12 | 11 | 0 | 1 | 0 | 0 | 91.7% |
| M、快照与全局分发 | 5 | 5 | 0 | 0 | 0 | 0 | 100.0% |
| N、色位与字体缩放 | 4 | 1 | 2 | 0 | 1 | 0 | 25.0% |
| **后端小计** | **21** | **17** | **2** | **1** | **1** | **0** | **81.0%** |
| **合计** | **243** | **168** | **70** | **4** | **1** | **0** | **69.1%** |

三类形态：遗漏 **9** / 自造 **3** / 偏差 **62** / 待确认 **1**

进 2.4 闸门：**75** 行（= ⚠ 70 + ⚠* 4 + ❓ 1 + 🚫 0）

---

## 五、来源材料

### 5.1 材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `tmp/appearance-uicheck/property-diff-appearance.md` | 455 | 前端 222 行全量保留为第二节 A–K；原 H.1–H.5 见 5.2 | 原表标题与读法改写为本表口径，结论未改 |
| `appearance-impl-prompt.md` | 927 | 4.3 色位：上游 53 / 真引用 34 / 本地 23 键、14 同名+9 异名；批 4 补键清单 → N-1..N-3 | 任务书未执行，未落地的补键不写成已实现 |
| `icon-evidence.md` | 1922 | 图标清单与 140 个 svg 证据（外观页图标字段的背景材料） | 图标页另有对照表，本表未新增行 |
| `icon-impl-prompt.md` | 819 | 图标实现任务书 | 任务书未执行 |
| `motion-evidence.md` | 1710 | 动效证据（时长/曲线） | 动效另有任务书，本表未新增行 |
| `motion-impl-prompt.md` | 768 | 动效实现任务书 | 任务书未执行 |
| `theme-shape-panel-evidence.md` | 5805 | 3.2.2 十二字段对照、3.2.3 快照与广播、3.2.4 广播键消费计数 → L 区 12 行 + M 区 5 行 | 其余章节为面板证据，未并入 |
| `theme-shape-panel-impl-prompt.md` | 563 | 面板实现任务书 | 任务书未执行 |
| `typography-evidence.md` | 1617 | 11.5 `setFontSizeScale` 与 FONT_SCALE 常量 → N-4 | 字形/字号阶梯主体归排版线，本表只取全局缩放 |
| `typography-implementation-prompt.md` | 586 | 排版实现任务书 | 任务书未执行 |
| `README.md` | 26 | 目录说明 | — |

### 5.2 沿革与统计（原表 H.1–H.5 原文保留）

#### H.1 统计

数字全部由 `tmp/appearance-uicheck/_stat.py` 从本文件表体读出，未手数：

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、主题卡片预览 | 27 | 22 | 5 | 0 | 0 | 0 | 81.5% |
| 三、重构提示条 | 12 | 6 | 6 | 0 | 0 | 0 | 50.0% |
| 四、主题模式组 | 23 | 15 | 7 | 1 | 0 | 0 | 65.2% |
| 五、无标题组 | 33 | 23 | 8 | 2 | 0 | 0 | 69.7% |
| 六、主界面组 | 19 | 15 | 4 | 0 | 0 | 0 | 78.9% |
| 七、书籍详情页组 | 13 | 11 | 2 | 0 | 0 | 0 | 84.6% |
| 八、护眼模式组 | 20 | 16 | 4 | 0 | 0 | 0 | 80.0% |
| 九、模糊效果组 | 8 | 6 | 2 | 0 | 0 | 0 | 75.0% |
| 十、容器设置组 | 49 | 24 | 25 | 0 | 0 | 0 | 49.0% |
| 十一、恢复默认组 | 7 | 6 | 1 | 0 | 0 | 0 | 85.7% |
| 十二、弹层与对话框 | 11 | 7 | 4 | 0 | 0 | 0 | 63.6% |
| **合计** | **222** | **151** | **68** | **3** | **0** | **0** | **68.0%** |

三类形态：遗漏 **7** / 自造 **3** / 偏差 **61** / 待确认 **0**

进 2.4 闸门：**71** 行（= ⚠ 68 + ⚠* 3 + ❓ 0 + 🚫 0）

统计脚本自检：`python _rows.py` → `属性行合计 222 / 列数异常 0`；`python _stat.py` → `矛盾 0 处`，退出码 0。

#### H.2 结构性结论

1. **这一页不缺功能，缺的是「档位精度」与「展开态」。** 71 行差距里 61 行是 `偏差`，且集中在两类：一是滑块（上游 81 档、本地 41 档，因为 `UiSlider.ets:51` 恒 `Math.round` 取整），二是内边距与动画时长（16/12 vs 16/14、300ms vs 180ms）。功能级缺口只有 7 条 `遗漏`，其中真正影响操作路径的是 3 条：`D-13` 主题风格下拉、`I-46` 滑块文本精确输入、`K-8` 容器背景图透明度档。

2. **`遗漏` 7 条全部可补，没有一条是 `🚫`。** 逐条核对过 SDK：`C-6` 模式选中语义有 `common.d.ts:22086 accessibilityRole(role)` 与 `:2751 RADIO = 78`；`C-16` 电子墨水过滤只需要把 `showEInkTheme` 这条链路（上游 `ThemeConfigViewModel.kt:80` → `LabSettings.eInkDisplay`）搬过来；`C-18`/`D-13`/`D-33` 是同一件事（Miuix 引擎分支与它的下拉），本地无第二套控件体系；`I-46`/`K-8` 是组件能力缺口。**所以本页不写 `🚫` 行**——写不出 SDK 行号的不许判平台限制，这是模板第四节第 1 条细则。

3. **`自造` 3 条是同一类：本地给上游没有 `description` 的条目加了副标题。** `D-8` 字体设置、`D-12` 自定义颜色、`H-3` 启用控件模糊，上游三处都只传 `title` + `onClick`/`checked`，本地分别显示了当前字体名、自定义状态、一句说明。删法明确，不涉及数据层。

4. **主界面组的条目顺序与上游不同，这是最容易「看起来一样其实不一样」的一处。** 上游 `ThemeConfigScreen.kt:345-394` 是「首页与导航 → 显示状态栏 → 启用滑动时动画 → 顶栏与底栏 → 平板界面 → 多栏布局」，本地 `ThemeSettingsPage.ets:831-864` 是「首页与导航 → 平板界面 → 多栏布局 → 显示状态栏 → 启用滑动时动画 → 顶栏与底栏」。六项都在，位置错了四项。

5. **容器设置组一致率最低（49.0%，49 行里 25 行有差距），原因是这一组几乎全是滑块。** 上游 7 个滑块里有 5 个带 `decimal = true`（`steps = 79` 的圆角、`steps = 49` 的边框与分隔线宽度），本地 `UiSlider` 只吃整数，档位数直接少一半到六分之一；另有 `I-45`/`I-46`/`I-47` 三条展开态缺口（收起 / 文本输入 / 复位）在整页重复出现，只是记在这一组。

#### H.3 查不到的项

`❓` 已清零，但下面三处是「查到了、只能查到这一步」，写清卡在哪：

1. **`A-26` 动态取色档的能力归属。** 上游 `ThemeEngine.kt:105-112` 在 Android 12+ 走 `dynamicDarkColorScheme(context)` / `dynamicLightColorScheme(context)`，取系统壁纸色。本地 `data/ThemePalette.ets:166-168` 把 index 0 写死成 `primary: '#3F5BD9'`。**卡在 SDK 行号**：`grep -rln "dynamicColor\|DynamicColor" $SDK/ets/api` 零命中，但「零命中」只能说明 `ets/api` 目录下没有该符号，拿不到一行可以引用的缺口声明，所以按模板第四节细则 1 判 `⚠` 而不是 `🚫`。若要判 `🚫`，需要有人确认 ArkUI 侧确实没有任何「按壁纸取色」的入口（`@ohos.arkui.theme` 或资源侧的 dynamic color 能力），这条本轮没查到底。

2. **`C-18`/`D-13` 的处置边界。** 上游有 `composeEngine` 下拉（`ThemeConfigScreen.kt:273-278`），值域来自 `R.array.composeEngine`。本地无 Compose/Miuix 两套控件体系，所以下拉没有可切的对象。**卡在「这是平台差异还是未移植」的判定**：按模板细则它该是 `⚠`（因为给不出 SDK 行号），但结论里必须写清「本地只有一套控件体系」这个事实，不能只写「未移植」。本轮按 `⚠` 记账。

3. **`D-6` 的 16/12 vs 16/14 只能查到 M3 默认值。** 上游走 `ListItem` 的 M3 默认内边距，实际生效值来自 Compose Material3 主题的 `ListItemDefaults`，没有一行源码写着「12dp」；本轮的 12 是从 `SettingItem.kt:105-175` 未覆盖 `contentPadding` 推断的。判 `⚠*` 并给出两个数字（16/12 vs 16/14），但这 12 是推断值，不是抄来的常量。

#### H.4 复查记录

| 日期 | 做了什么 | 结果 |
| --- | --- | --- |
| 2026-11-23 | 建目录、读模板 `N:\HarmonyProjects\tmp\property-diff-template.md`、取两仓基线 | 本地 `8fa01e5`（5 个文件有并行会话在途改动，未碰）、上游 `bba5c64` |
| 2026-11-23 | 读上游 `ThemeConfigScreen.kt` 全文 1362 行，按 `NR` 分段取行号原文 | 八个分组标题顺序与 `:127/:531/:735` 三个 `item` 块确认 |
| 2026-11-23 | 读本地 `ThemeSettingsPage.ets` 全文 1092 行 + `ThemeSelectors.ets` 199 行 + `UiSlider.ets` 72 行 + `ThemeCardStyle.ets` 常量段 | 区域二至十二的行号全部现取 |
| 2026-11-23 | 读上游 `SliderSettingItem.kt`、`SettingItem.kt`、`ThemeEngine.kt`、`LabSettings.kt`、`arrays.xml`/`array_values.xml` | 把 `❓` 逐条收敛成 `⚠`/`✓`；新增 I-43..I-47 五行 |
| 2026-11-23 | 修 `_stat.py` 的切列 bug（`\|` 转义被当分隔符，整行丢失） | 行数 213 → **220** → **222**；闸门 62 → **69** → **71**；遗漏 3 → **7** |
| 2026-11-23 | 修 `_p3.md` D-10 行未转义的 `\|\|` | `_rows.py` 列数异常 1 → **0** |
| 2026-11-23 | 写 `_lint_refs.py`，把「行号越界/空行」与「代码原文首标识符是否真在被引用的那一行」做成可复跑校验 | 首轮查出 **46 处**行号与原文不符（差 1–2 行居多）+ **2 处**原文内容错误 |
| 2026-11-23 | 写 `_fix_linenos.py` 按 `grep -n` 现取的真值批量修正，改完重跑 `_lint_refs.py` | 上游引用 154 次、本地 158 次，越界 **0**、首标识符不符 **0** |

**本轮修掉的 2 处内容错误（不只是行号漂移）**：`B-3` 原写「文案颜色 = `LegadoTheme.colorScheme.onSurfaceVariant`（默认参数）」——实际 `ThemeConfigScreen.kt:168-172` 的 `AppText` 没传 `color`，走 `AppText.kt:25` 的 `Color.Unspecified`，再经 `:45-47` 回落 `baseStyle.color`，最后落到 `:43` 的 `LegadoTheme.colorScheme.onSurface`；本地 `themeColorTextSecondary` 广播的是 `onSurfaceVariant`（`data/ThemePalette.ets:1171`），所以这条仍是 `偏差`，但差异方向与原文写反了。`I-41` 原把 `click_to_select` 的行号写成 `:712`（那是 `ShowSheet(DividerColor)` 所在行），真值 `:709`。

**迁移记录**：本表是首版即六列，没有 4 列旧表迁移。形态列 62 条「看了一遍才定」的条目集中在：`_p2` 的 A-25 拆三行（预定义/动态/自定义）、`_p3` 的 F-6/F-9 首项对调、`_p4` 的 I-19/I-25/I-35 档位数——这三处都是先看结论再回上游与本地各读一遍才定的形态，没有靠 `⚠` 倒推。

**两侧机械清单（数字均为命令产出，原样抄录）**：

上游 `N:/HarmonyProjects/legado-with-MD3`：

| 命令 | 数字 |
| --- | --- |
| `grep -c "@Composable" app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt` | **6** |
| `grep -c "SplicedColumnGroup(" 同上` | **6**（另有 2 处写成 `SplicedColumnGroup {` 不带圆括号，合计 8 个分组，与区域三至十一的八个标题一一对应） |
| `grep -coE "ClickableSettingItem\(\|SwitchSettingItem\(\|SliderSettingItem\(\|DropdownListSettingItem\(\|BaseCardBorderColorSettingItem\(" 同上` | **49** |

本地 `N:/HarmonyProjects/legado-with-md3-harmonyos`：

| 命令 | 数字 |
| --- | --- |
| `grep -cE "@Component\|@Builder" entry/src/main/ets/pages/ThemeSettingsPage.ets` | **3** |
| `grep -cE "ThemeGroupColumn\(\|ThemeGroupItem\(" 同上` | **53** |
| `grep -coE "UiAction\(\|UiSwitch\(\|UiDropdown\(\|UiSlider\(\|UiChoice\(\|UiInput\(\|UiSection\(\|UiColorSheet\(\|UiColorModeRow\(" 同上` | **25** |
| `grep -c "ThemeSwitchRow(" 同上` | **16** |

**两侧计数的口径不同，不能直接相减当缺口数。** 逐项实测拆解（命令见上表，数字原样）：

| 类别 | 上游 | 本地 |
| --- | --- | --- |
| 可点击行 | `ClickableSettingItem` **14** | `UiAction` **12** |
| 开关行 | `SwitchSettingItem` **18** | `ThemeSwitchRow` **16** |
| 滑块行 | `SliderSettingItem` **7** | `UiSlider` **6** |
| 下拉行 | `DropdownListSettingItem` **7**（其中 `:187`/`:212` 两处只在 Miuix 分支） | `UiDropdown` **7** |
| 色块选择行 | `BaseCardBorderColorSettingItem` **2** 个调用点（`:652` 日间、`:663` 夜间；`:974` 是定义行） | 并入 `UiDropdown` |
| 小计 | **48**（不含 `:974` 定义行） | **41** |

**两边的「下拉」不是同一组东西，逐项落点已核对**：本地 7 个 `UiDropdown` 是 `:837` 平板界面、`:848` 多栏布局、`:872` 网络封面背景、`:875` 默认封面背景、`:996` 日间边框颜色、`:1005` 夜间边框颜色、`:1035` 分隔线颜色；上游对应的是 `:378`、`:389`、`:407`、`:416` 四个 `DropdownListSettingItem` + `:652`/`:663` 两个 `BaseCardBorderColorSettingItem` + `:707` 一个 `ClickableSettingItem`（`tip_divider_color`）。**这七项一一对上，本地没有把上游的独立组件压成下拉而丢信息**（三处色块选择行的差异另见 I-26..I-29、I-48、I-49、I-39..I-41）。上游多出的 `:273` `compose_engine`（D-13）与 `:187`/`:212` 两个 Miuix 分支项（C-18）是本地没有的。缺口数以 H.1 的 222 行表体为准，不以这两个小计相减得出。

#### H.5 没做的事

1. **没有上机。** 本表全部结论来自两侧源码对读，没有一条是截图比对出来的。浅色模式按仓库约定（`AGENTS.md`「浅色模式不单独验收」）不纳入，深色模式也没有跑设备。要判「用户感知是否真的不同」，`D-6`（16/12 vs 16/14）、`C-10`（300ms vs 180ms）这两条必须上机才能定，本轮判 `⚠*`/`⚠` 是源码层面的值差。

2. **没有动任何代码。** 本轮只产出对照表与六个校验脚本（`append.py`/`_stat.py`/`_rows.py`/`_cov.py`/`_lint_refs.py`/`_fix_linenos.py`），`entry/` 下零改动。`git status` 里那 5 个 `M` 文件是并行会话的在途改动，与本表无关。

3. **没有覆盖外观页之外的主题体系。** 主题管理页、自定义颜色页、顶栏底栏 sheet 的内部布局、字体弹层与导航图标弹层的内部布局都不在本表范围；`K` 区域只核了「从外观页打开哪个弹层、弹层收到什么参数」，弹层内部另有各自的对照表。

4. **`_cov.py` 是近似脚本，只用于列候选。** 它按标识符前缀在整份文件里找，中文属性名对不上就会误报。本轮跑出的候选全部能在表里找到落点（`grep -c "表里没找到"` = 0），但这只证明「没有明显漏项」，不证明「每个上游元素都拆到了行」——后者靠区域切分时逐个 `grep -n '^@Composable'` 与 `grep -n 'Text(\|Icon(\|Switch(\|Tab(\|Button('` 过了一遍。

   上游 6 个 `@Composable` 的落点逐个交代（`ThemeConfigScreen.kt`）：`:90` 页面本身 → 区域一至十二整体；`:973` `BaseCardBorderColorSettingItem` → I-40/I-41（日间/夜间边框颜色两行）；`:1003` `ThemeModeSelector` → **C-3..C-6 与 C-20..C-23 共八行**（三段连体、三档文案、按钮权重、选中语义；模式图标、图标尺寸、档内间距、档高度）；C-1/C-2（分组标题）落点在上游页面主体 `:185` 的 `SplicedColumnGroup(title = ...)`；`:1042` `ThemeColorSelector` → **C-7**（横向滚动）；C-16 的落点在上游页面主体 `:234-236` 的 `themes.filter`、C-17 在 `:232` 的 `Spacer`、C-19 在 `values-zh-rCN/arrays.xml:160-175`，三者都不在 `ThemeColorSelector` 内部；`:1076` `ThemeColorButton` → **C-8..C-15 八行**（尺寸、圆角、选中描边、扇区、中心圆、名称、名称上间距、选中勾），这是唯一一个表内不以组件名出现、而是按属性拆成八行的上游组件；`:1185` `ThemeCard` → **A-1..A-24 共二十四行**（卡片尺寸/圆角/描边/底色/居中/留白/显示条件、顶条四项、书块四项、角标四项、底条三项、圆点两项）。**六个全部有落点，没有漏掉的 `@Composable`。**

5. **`🚫` 一行为空不是「没有平台限制」，是「本轮没查到能引用的 SDK 缺口行」。** 见 H.3 第 1 条。若后续确认 ArkUI 无动态取色能力，`A-26` 应改判 `🚫` 并补 SDK 行号。
