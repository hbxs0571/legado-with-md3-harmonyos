# 设置页 —— 逐属性对照表

> 逐属性对照：上游（`legado-with-MD3`，基础包 core）与本地（`legado-with-md3-harmonyos`）按可感知属性一行一条。
> 本文件只管**设置页**（`ui/config/ConfigNavScreen.kt` ↔ `pages/ProfileSubPages.ets` 的 `AppSettingsHomePage`）。备份与恢复页另有一份：`property-diff-backup.md`。

本文由原表（195 行）按 `docs/parity/CATALOG-TEMPLATE.md` 迁移：原表 `A`–`F` 六区共 77 条属性行全部保留（转六列表），〇/一 节原文沿用，收口段整体移入第五节 5.2。

## 〇、读法

这张表比的是「上游有、本地有没有」和「两边是不是同一个样子」。每行只放一个用户可感知的属性 —— 一行写「基本一致」是漏项的根源。

结论符号（User m10415 定稿，全仓对照表统一）：

| 符号 | 含义 |
| --- | --- |
| `✓` | 一致 |
| `⚠` | 真差距 |
| `⚠*` | 轻微差异（数值或实现不同、可感知度低） |
| `❓` | 待确认（查到一半拿不准，或需上机才能定） |
| `🚫` | 平台无此 API —— **仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用**；给不出行号的一律写 `⚠`（本地没做） |

> 与模板固定符号口径（`CATALOG-TEMPLATE.md` 第四节）逐一对应，含义相同；本表沿用上面的原表措辞。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三件事先说明白：

1. **「未移植」不等于「平台做不到」。** 凡上游有这个界面元素或行为、本地没有，就是 `⚠`。平台限制只影响「怎么实现」，不影响「有没有差距」。
2. **行号是开工时值**（2026-11-23 11:20，本地 HEAD `c8b4f58`、上游 `bba5c64`）。复核时一律用 `grep -n` 现取，不要照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。上游列写「行号 + 那行的调用」，本地列同理。

`形态` 由 `结论` 推导：`✓`→`—`、`⚠`/`⚠*`→`偏差`、`❓`→`待确认`、`🚫`→`遗漏`。**符号取法**：本表取结论格内**最后一个**符号（原表收口节自述「结论取每行最后一列」），逐区能复现原表「统计」的 47 / 17 / 13 / 0；取第一个符号则与 D、F 两区对不上。原结论为 `⚠`/`⚠*`、本地列明写「无…」的，`形态` 记 `遗漏`（本页共 4 行：B 区 2、C 区 1、D 区 1，见第四节）。

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/config/ConfigNavScreen.kt`（108 行） | `entry/src/main/ets/pages/ProfileSubPages.ets` 的 `AppSettingsHomePage`（`:7673`–`:7725`，约 53 行，含 `SettingsPageHeader`） |
| 页面性质 | 纯导航壳：一个分组 + 11 个跳转行，无状态、无请求 | 同性质：一个卡片 + 11 个跳转行（`UiAction`），无状态、无请求 |
| 共享组件 | `SplicedColumnGroup`(163) / `ClickableSettingItem`(55) / `SettingItem`(195) / `SettingItemDivider`(46) / `GlassMediumFlexibleTopAppBar` | `UiAction`(117) / `ThemeItemDivider`(31) / `AppTopBar`(447) / `TopBarBackButton`(`TopBar.ets:434-447`) |
| 视图模型 | 无（`ConfigNavScreen` 只收 12 个 `onNavigateTo*` 回调） | 无（`onOpenCategory(destination: ProfileRoute)` 一个回调） |
| 汇总范围 | `A`–`F` 六区（全部为界面属性，无独立后端节） | 77 行（A 13 / B 12 / C 16 / D 9 / E 13 / F 14）；后端 0 行 |

上游 `ConfigNavScreen` 的 12 个参数（`:25-36`）：`onBackClick` + `onNavigateTo{Other,Read,ReadAloud,Cover,Theme,Backup,Ai,DownloadCache,Translation,Lab,Private}`。

## 二、前端对照

### A 页面骨架

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 页面容器 | `ConfigNavScreen.kt:38-44` `AppScaffold(modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection), topBar = {...})` | `ProfileSubPages.ets:7700-7722` `Column() { SettingsPageHeader(...); Scroll(...) }` | 偏差 | ⚠ 本地无 Scaffold、无 nestedScroll 联动，顶栏折叠靠滚动回调手算 |
| A-2 | 顶栏组件 | `:39-49` `GlassMediumFlexibleTopAppBar(title = stringResource(R.string.setting), scrollBehavior, navigationIcon = TopBarNavigationButton(onClick = onBackClick))` | `:7701` `SettingsPageHeader({ title: '设置', collapsed: this.collapsedHeader, onBack: ... })` → `:7727-7748` 包 `AppTopBar({ title, collapsed, hasNavigation: true, navigationIcon: () => { this.navSlot() } })` | 偏差 | ⚠ 组件族不同（上游 Glass 顶栏随滚动连续变形，本地 `AppTopBar` 由布尔 `collapsed` 两态驱动）；本地注释自证「@BuilderParam 一律箭头包装」防 `this` 重绑 |
| A-3 | 顶栏折叠驱动 | `:38` `GlassTopAppBarDefaults.defaultScrollBehavior()`，`collapsedFraction` 由 M3 连续计算 | `:7684-7692` `const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;` + `animateTo({ curve: curves.springMotion(0.35, 0.86) })` | 偏差 | ⚠* 上游连续、本地两态带迟滞（70/24），且 `AppTopBar` 支持 `collapseFraction` 但本页没传（`:7701` 只传布尔） |
| A-4 | 顶栏标题文案 | `:41` `title = stringResource(R.string.setting)` | `:7701` `title: '设置'` | — | ✓ `setting` = 设置 |
| A-5 | 返回按钮 | `:46` `TopBarNavigationButton(onClick = onBackClick)` | `:7729-7746` `TopBarBackButton({ onSelect: () => this.onBack() })`；`TopBar.ets:434-447` 内含 `.accessibilityText('返回')` | — | ✓ 都有读屏标签与点击热区 |
| A-6 | 滚动容器 | `:59-67` `LazyColumn(modifier = Modifier.fillMaxSize(), contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp))` | `:7702` `Scroll(this.settingsScroller) { Column() {...} }` | 偏差 | ⚠* 上游惰性列表、本地一次性全建（11 行量级无可感知差异） |
| A-7 | 内容左右边距 | `adaptiveContentPadding` 两参版 → 非 miuix 引擎 `horizontal = 16` | `:7720` `.padding({ left: 16, right: 16, top: 8, bottom: 16 })` | — | ✓ 左右都是 16 |
| A-8 | 内容顶部边距 | 同上 → `adjustedTop = top + 16`，`top` = 顶栏高度 ⇒ 顶栏下方再让 16 | `:7720` `top: 8` | 偏差 | ⚠ 本地只让 8，上游让 16 |
| A-9 | 内容底部边距 | `:64` `bottom = 120.dp` → 实际 120 + 16 = 136 | `:7720` `bottom: 16` | 偏差 | ⚠ 差 120（上游留这么大是为了让最后一行能滚到顶栏下方；11 行量级滚不到底，可感知度低） |
| A-10 | 外层容器背景 | `AppScaffold.kt:81-87` `containerColor = if (hasImageBg) Color.Transparent else LegadoTheme.colorScheme.background` | `:7722` `.backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))` | 偏差 | ⚠* 本地三路兜底（背景图透明 / 纯黑 / surfacePrimary），上游只有「有背景图则透明，否则 background」两路；纯黑分支是本地自加 |
| A-11 | 背景图承载位置 | `AppScaffold.kt:96-100` `BackgroundImageContent` 铺在整页内容之下（`AsyncImage(fillMaxSize, ContentScale.Crop)`，可选 blur） | 本页只在卡片上贴图（`:7719` `backgroundImage(file://${themeContainerBackground})`），整页背景靠 `themeAppBackground` 一个色值 | 偏差 | ⚠ 上游整页可铺图、本地整页只能是纯色 |
| A-12 | 滚动回弹 | 无自定义（`nestedScroll` 交给材质组件，平台默认） | `:7721` `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | 偏差 | ⚠* 机制不同但符合本仓提交 `3db4c1c` 的既定口径（内容不满一屏不弹） |
| A-13 | 滚动条 | LazyColumn 默认不显示 | `:7721` `.scrollBar(BarState.Off)` | — | ✓ 都不可见 |

A 区小结：7 项实质差异集中在**顶栏族不同**（连续变形 vs 两态）、**上下边距**（16/136 vs 8/16）、**背景委托位置**（整页铺图 vs 卡片贴图）。行数与顺序是 A 区唯一完全对齐的部分 —— 见 E 区。

### B 菜单容器

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 分组容器 | `ConfigNavScreen.kt:57-104` `SplicedColumnGroup { ClickableSettingItem(...) × 11 }` | `ProfileSubPages.ets:7704-7719` 裸 `Column() { UiAction(...) × 11 }`，无分组组件 | 偏差 | ⚠ 上游用共享分组组件（含圆角、边框、间距、贴图、序号状态），本地手写容器把五件事各写一遍 |
| B-2 | 容器底色 | `SplicedColumnGroup.kt:104-110` `Box(clip)` + `Spacer(appContainerBackground(Large))`；`AppContainerBackground.kt:62-78` 无配图时 `return this` ⇒ **不画任何底色** | `:7719` `.backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)` | 偏差 | ⚠ 上游组容器透明、由每行自己给底色；本地组容器填一色、行透明。视觉接近但着色归属相反（改主题底色会整片变，不会逐行变） |
| B-3 | 行底色 | `SettingItem.kt:73-80` `SettingCard(cornerRadius = cornerRadius, colors = CardDefaults.cardColors(containerColor = color ?: MaterialTheme.colorScheme.surfaceContainerLow))`；`:177` `ListItemDefaults.colors(containerColor = Color.Transparent)` | `UiAction.ets:79-116` 行 `Column > Row`，无 `backgroundColor` | 偏差 | ⚠ 上游每行是一张独立小卡（逐行底色 + 逐行圆角），本地行透明 |
| B-4 | 行圆角 | `SettingItem.kt:60` 参数 `cornerRadius: Dp = 4.dp`（`ClickableSettingItem.kt:44-50` 调 `SettingItem` 未覆盖 ⇒ 4） | 无（行不画背景，圆角无处体现） | 遗漏 | ⚠ 本地缺上游的 4dp 行圆角 |
| B-5 | 组圆角来源 | `SplicedColumnGroup.kt:49-54` `when { disableSplicedColumnGroupCornerRadius -> 0.dp; overrideBaseCardCornerRadius -> baseCardCornerRadius.dp; else -> 16.dp }` | `:7719` `borderRadius(this.themeCardRadius)`；`data/ThemeCardStyle.ets:148-151` `resolveCardCornerRadius(snapshot, perCardRadius)` = **只吃两档**（override → base，否则 perCard） | 偏差 | ⚠ **「关闭设置分组圆角」开关对本页无效**：本地已有 `themeGroupRadius`（`pages/Index.ets:4232` + `ThemeCardStyle.ets:136-139` 三档齐全），但 `pages/ProfileSubPages.ets` 里 `themeGroupRadius` 出现 **0 次** |
| B-6 | 组内行间距 | `SplicedColumnGroup.kt:129` `verticalArrangement = Arrangement.spacedBy(2.dp)` | 无间距（行与行直接相邻，靠 `ThemeItemDivider` 一条线分隔） | 遗漏 | ⚠ 上游是「2dp 缝」而不是「一条线」；本地把缝换成了线 |
| B-7 | 组外层上下留白 | `SplicedColumnGroup.kt:81` `Column(modifier = modifier.padding(top = 8.dp, bottom = 8.dp))` | `:7720` `.padding({ left: 16, right: 16, top: 8, bottom: 16 })` | 偏差 | ⚠ 顶部同为 8，底部 8 vs 16 |
| B-8 | 组外层左右留白 | 由调用方决定；`ConfigNavScreen.kt:60-66` 的 `adaptiveContentPadding` 给 16 | `:7720` `left: 16, right: 16` | — | ✓ |
| B-9 | 组标题 | `SplicedColumnGroup.kt:83-86` 有标题才画（`if (title.isNotEmpty()) AdaptiveTitle(...)`），`ConfigNavScreen` 不传 title | 无组标题 | — | ✓ 两边都不画 |
| B-10 | 容器边框 | `SplicedColumnGroup.kt:55-68` `if (themeSettings.overrideBaseCardBorder) BorderStroke(baseCardBorderWidth.dp, baseCardBorderColor 或 outlineVariant) else null` | `:7719` `.border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })`；`ThemeCardStyle.ets:157-160` `resolveCardBorderWidth` 未覆盖时保留调用点宽度，`:170+` `resolveCardBorderColor` 未设色时回落 `themeColorOutlineVariant` | 偏差 | ⚠* 语义等价（都有「未覆盖用调用点、覆盖用全局、无色回落 outlineVariant」），差别在上游用 `BorderStroke` 可整条不画边框，本地永远传一个 width（0 时不可见） |
| B-11 | 容器贴图 | `AppContainerBackground.kt:44-56` Large 类型取 `largeContainerBackgroundImageDark/Light`，`:60-63` 透明度取 `appColumnBackgroundOpacity / 100f`；`AppContainerBackground.kt:83-95` `.paint(painter, contentScale = Crop, alpha = alpha)` | `:7719` `.backgroundImage(this.themeContainerBackground.length > 0 ? file://... : transparent_pixel, ImageRepeat.NoRepeat)` | 偏差 | ⚠ 上游贴图带**可调透明度**并按日夜分图、按 NinePatch 拉伸；本地整块贴图不透明、日夜同图、平铺重复语义不同 |
| B-12 | 高度变化动画 | `SplicedColumnGroup.kt:102` `.animateContentSize()`（组内容增减时高度过渡） | 无 | — | ✓* 本页 11 行固定不增删，无可见差异 |

B 区小结：**本地这张卡把上游三层结构（组容器 / 逐行小卡 / 2dp 缝）压成了一层（一张卡片 + 一条条线）**。最值得改的两条是：①组圆角读错键（`themeCardRadius` 而非 `themeGroupRadius`，导致「关闭设置分组圆角」开关在本页无效）；②贴图不透明（上游 `appColumnBackgroundOpacity` 可调）。

### C 行体

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 行组件 | `ClickableSettingItem.kt:44-50` M3 分支 `SettingItem(title = title, onClick = onClick, trailingContent = { Icon(Icons.Default.ChevronRight, tint = onSurfaceVariant) })` | `UiAction.ets:79-140` `Column { Row { Column { Text(title); Text(detail); Text(option) }; Image(reader_next) } ; ThemeItemDivider }` | — | ✓* 结构对应（标题列 + 尾随箭头 + 自带分隔线）；本地多支持 `option` 与 `swatchColor` 两种尾随形态，本页只用标题一种 |
| C-2 | 标题字号 | `SettingItem.kt:171-174` `AppText(text = title, style = LegadoTheme.typography.titleMedium)` | `UiAction.ets:84-86` `.fontSize(TITLE_MEDIUM)` | — | ✓ 都是 16 |
| C-3 | 标题字重 | 上游 `titleMedium` 自带字重（M3 titleMedium = Medium 500） | `UiAction.ets:84-86` 未设 `fontWeight` ⇒ ArkUI 默认 `Normal` (400) | 偏差 | ⚠ 字重偏轻（与「我的」页行体同一个问题，本页也中） |
| C-4 | 标题颜色 | `AppText` 未传 color ⇒ 默认 `onSurface` | `UiAction.ets:85` `.fontColor(this.themeColorTextPrimary)` | — | ✓* 令牌不同名同类（onSurface vs textPrimary） |
| C-5 | 描述字号字重 | `SettingItem.kt:124-128` `AppText(it, style = LegadoTheme.typography.bodySmallEmphasized)` | `UiAction.ets:88-91` `.fontSize(BODY_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)` | — | ✓ 都是 12 / Medium |
| C-6 | 描述颜色 | `SettingItem.kt:126` `color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)` | `UiAction.ets:90` `.fontColor(this.themeColorTextTertiary)`（默认 `#6A6D77`） | 偏差 | ⚠* 上游是 onSurface 加 70% 透明（随底色合成），本地是固定第三级文字色；深浅主题下数值不同 |
| C-7 | 描述与标题间距 | `SettingItem.kt:124` `Column(verticalArrangement = Arrangement.spacedBy(2.dp))` | `UiAction.ets:92` `.margin({ top: SPACE_2 })` = 2 | — | ✓ |
| C-8 | 行内边距 | `SettingItem.kt:82` 的 `ListItem(...)` 未覆盖 `contentPadding` ⇒ 走 M3 `ListItemDefaults.ContentPadding`：左右 16 / 上下 10（`material3-android-1.5.0-beta01-sources.jar` 的 `ListItemDefaults.kt:42-49` 取值自 `tokens/ListTokens.kt`：`:171-172` `ItemLeadingSpace = 16.0.dp`、`:338-339` `ItemTrailingSpace = 16.0.dp`、`:326-327` `ItemTopSpace = 10.0.dp`、`:45-46` `ItemBottomSpace = 10.0.dp`；精密指针设备上下改 12，见 `ListItemDefaults.kt:53-54` 与 `:61-62`） | `UiAction.ets:105` `.padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })` = 16 / 16 / **14** / 14（`components/UiTokens.ets:26` `ROW_PADDING_H: number = 16`、`:28` `ROW_PADDING_V: number = 14`） | 偏差 | ⚠ 左右 16 一致；上下 14 vs 10，本地每行比上游高 8vp |
| C-9 | 尾随箭头图形 | `ClickableSettingItem.kt:44-50` `Icon(Icons.Default.ChevronRight, tint = onSurfaceVariant)`，未指定尺寸 ⇒ 24dp 图标 | `UiAction.ets:103-107` `Image($r(app.media.reader_next)).width(this.chevronSize).height(this.chevronSize).fillColor(this.themeColorTextTertiary)`，本页未传 ⇒ **15 × 15** | 偏差 | ⚠ 尺寸 15 vs 24；本地用位图（`reader_next`）而非矢量箭头，换主题只换 fillColor |
| C-10 | 尾随箭头容器 | `SettingItem.kt:144-148` `Box(contentAlignment = Alignment.Center) { ... }` | 无容器，`Image` 直接作为 `Row` 最后一个子节点 | 遗漏 | ⚠* 本地缺居中容器，箭头贴行右内边距（16），上游由 `ListItem` 的 trailing 槽位对齐 |
| C-11 | 按压反馈 | Compose `combinedClickable` 默认 indication（水波纹，叠加 onSurface 低透明度） | `UiAction.ets:113-116` `.stateStyles({ pressed: { .backgroundColor(this.pressedBackground()) }, normal: { .backgroundColor(Color.Transparent) } })`；`:60-70` `pressedBackground()` 返回 `#26` + 强调色 = **15% alpha 染色** | 偏差 | ⚠ 上游水波纹（扩散圆）、本地整行底色（无扩散）；本地注释自证「改用强调色叠加是因为深浅主题下 surfaceContainer 只差 1 阶看不出来」 |
| C-12 | 无障碍整行合并 | `SettingItem.kt:84` `.semantics(mergeDescendants = true) { ... }` | `UiAction.ets:118` `.accessibilityGroup(true)` | — | ✓ 都合成一个读屏节点 |
| C-13 | 点击语义角色 | `SettingItem.kt:95-101` `combinedClickable(enabled, role = semanticRole, ...)`；`ClickableSettingItem` 不传 `semanticRole` ⇒ null | `.onClick(() => this.onSelect())`，无 `accessibilityRole` | — | ✓ 两边都当普通可点（读屏报「按钮」由平台兜底） |
| C-14 | 禁用态 | `SettingItem.kt:86-92` `if (!enabled) disabled()` + `AppText` 变灰 | `UiAction` 无 `enabled` 参数 ⇒ 无法禁用 | — | ✓* 本页 11 项全部可用，无可见差异；缺口在组件能力不在本页表现 |
| C-15 | 长按菜单 | `SettingItem.kt:60-70` 支持 `dropdownMenu` / `onLongClick` | `UiAction` 无长按入口 | — | ✓* 本页不传，无差异 |
| C-16 | 展开内容 | `SettingItem.kt:60-63` 支持 `expandContent` + `onExpandChange`，展开区 `padding(start 16, end 16, bottom 12, top 8)` | 无 | — | ✓* 本页不使用 |

C 区小结：**结构对得上，全部差异都落在「单体实现精度」上** —— 字重（400 vs 500）、箭头（15 位图 vs 24 矢量）、行高（14+行高+14 vs 10+行高+10，本地高 8vp）、按压（整行染色 vs 水波纹）、描述色（固定三级色 vs onSurface 70%）。没有一条是「本地没做」，都是「做得不一样」。

### D 分隔线

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 分隔线组件 | `ClickableSettingItem.kt:28` `SplicedColumnDivider()` → `SplicedColumnGroup.kt:141-147` `if (enableItemDivider && currentIndex() > 0) SettingItemDivider()` | `ThemeItemDivider.ets:17-31` `if (this.themeDividerWidth > 0) { Row { Row().width(length%).height(width).backgroundColor(...).borderRadius(width/2) }.justifyContent(Center) }` | — | ✓* 结构对应（外层撑满居中 + 内层百分比宽度 + 圆角） |
| D-2 | 触发开关 | `SplicedColumnGroup.kt:141` `themeSettings.enableItemDivider`（布尔） | `ThemeItemDivider.ets:29` `if (this.themeDividerWidth > 0)`（用宽度非真值当开关） | 偏差 | ⚠* 同一开关两种表达；副作用是「宽度设 0 就是关」，而上游另有独立布尔 |
| D-3 | 首行不画 | `SplicedColumnGroup.kt:141` `currentIndex() > 0`（组内序号，首行 0 不画） | `UiAction.ets:132-134` 线画在**本行下方**，最后一行传 `showDivider: false`（`ProfileSubPages.ets:7718`） | — | ✓ 视觉等价（线只在行与行之间） |
| D-4 | 厚度 | `SettingItemDivider.kt:25` `val thickness = themeSettings.itemDividerWidth.dp` | `ThemeItemDivider.ets:33` `.height(this.themeDividerWidth)` | — | ✓ 同一个键同一个量 |
| D-5 | 长度 | `SettingItemDivider.kt:26` `val lengthPercent = themeSettings.itemDividerLength / 100f` → `:40` `.fillMaxWidth(lengthPercent)` | `ThemeItemDivider.ets:32` `.width(${this.themeDividerLength}%)` | — | ✓ 都是百分比、都以整行宽为基准 |
| D-6 | 颜色 | `SettingItemDivider.kt:27-31` `itemDividerColor != 0 ? Color(itemDividerColor) : Color.Gray.copy(alpha = 0.3f)` | `ThemeItemDivider.ets:33` `this.themeDividerColor.length > 0 ? themeDividerColor : DIVIDER_COLOR_FALLBACK`；`ThemeCardStyle.ets:66` `DIVIDER_COLOR_FALLBACK = #4D808080` | — | ✓ 兜底色逐值等价（`#4D808080` = 灰 128 + alpha 0.302，正是 `Color.Gray.copy(alpha = 0.3f)`） |
| D-7 | 圆角 | `SettingItemDivider.kt:42` `.clip(CircleShape)`（完全圆头） | `ThemeItemDivider.ets:33` `.borderRadius(this.themeDividerWidth / 2)`（半径 = 半厚 ⇒ 圆头） | — | ✓ 视觉等价 |
| D-8 | 线上下留白 | 无（`SettingItemDivider` 不设 padding；线与相邻行直接接触，行自己带 `ListItem` 上下内边距） | 无 | — | ✓ |
| D-9 | 组的序号状态 | `SplicedColumnGroup.kt:118-121` `SplicedColumnGroupState(enableItemDivider, currentIndex, incrementIndex)` + `remember { IntArray(1) }`（注释自证「换成 mutableStateOf 会让每轮组合都重新失效别的作用域」） | 无（靠每行 `showDivider` 显式传） | 遗漏 | ⚠* 上游由容器统一编号（新增/删除行不用改调用点），本地每行手写开关（漏一个就多一条线） |

### E 文案

上游 12 个 `stringResource` 全部取自 `app/src/main/res/values-zh-rCN/strings.xml`；本地取自 `ProfileSubPages.ets:7701` 与 `:7708-7718`。

> 原表表头：「属性 ｜ 上游（键 + 中文原文） ｜ 本地（行号 + 字面量） ｜ 结论」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 页面标题 | `setting`(`strings.xml:101`) = 设置 | `:7701` `title: '设置'` | — | ✓ |
| E-2 | 第 1 项 | `theme_setting` = 外观 | `:7708` `title: '外观'` | — | ✓ |
| E-3 | 第 2 项 | `other_setting` = 高级 | `:7709` `title: '高级'` | — | ✓ |
| E-4 | 第 3 项 | `read_config` = 阅读界面 | `:7710` `title: '阅读界面'` | — | ✓ |
| E-5 | 第 4 项 | `aloud_config` = 朗读设置 | `:7711` `title: '朗读设置'` | — | ✓ |
| E-6 | 第 4 项描述 | `multi_role_rule_summary` = 管理角色声音池、背景音乐池与角色配音分配 | `:7711` `detail: '管理角色声音池、背景音乐池与角色配音分配'` | — | ✓ 逐字相同 |
| E-7 | 第 5 项 | `cover_config` = 封面设置 | `:7712` `title: '封面设置'` | — | ✓ |
| E-8 | 第 6 项 | `download_cache_config` = 下载与缓存 | `:7713` `title: '下载与缓存'` | — | ✓ |
| E-9 | 第 7 项 | `backup_restore` = 备份与恢复 | `:7714` `title: '备份与恢复'` | — | ✓ |
| E-10 | 第 8 项 | `ai_config` = AI 设置 | `:7715` `title: 'AI 设置'` | — | ✓ |
| E-11 | 第 9 项 | `translation_config` = 翻译设置 | `:7716` `title: '翻译设置'` | — | ✓ |
| E-12 | 第 10 项 | `privacy` = 隐私 | `:7717` `title: '隐私'` | — | ✓ |
| E-13 | 第 11 项 | `lab_setting` = 实验室 | `:7718` `title: '实验室'` | — | ✓ |

E 区小结：**12 条文案 12 个 ✓，一行不差**（含那条长描述）。这是整份对照表里最干净的一区，唯一可改进处是本地把中文直接写进 `.ets` 而非集中资源，属工程习惯不属界面差距。

### F 交互 · 状态 · 导航 · 无障碍

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 导航方式 | `ConfigNavScreen.kt:25-36` 收 **11 个独立回调** `onNavigateToTheme/Other/Read/ReadAloud/Cover/Backup/Ai/DownloadCache/Translation/Lab/Private`，逐行绑 `onClick`（`:68-103`） | 单一回调 `onOpenCategory: (destination: ProfileRoute) => void`���`:7681`），逐行传枚举 `ProfileRoute.APP_THEME_SETTINGS` 等（`:7708-7718`） | 偏差 | ⚠* 架构不同（11 个 lambda vs 1 个枚举回调），行为等价；本地少一次「上游新增页面要改函数签名」的耦合 |
| F-2 | 目标页落点 | 11 个 `onNavigateTo*` 各指一个 Screen | 11 个 `ProfileRoute` 在 `pages/Index.ets` 均有渲染分支（`:12265` 起一串 else-if；`AppSettingsHomePage` 自身 `:7673-7725`） | — | ✓ 11 项全部真实可达，无一停占位 |
| F-3 | 返回 | `:46` `TopBarNavigationButton(onClick = onBackClick)` | `:7701` `onBack: () => this.onBack()` → `:7729-7746` `TopBarBackButton` | — | ✓ |
| F-4 | 页面级状态 | 无（`ConfigNavScreen` 无 `remember`，只有 `scrollBehavior`） | 一个 `@State collapsedHeader: boolean`（`:7680`）+ 一个 `Scroller`（`:7682`） | — | ✓* 本地的状态只服务顶栏折叠 |
| F-5 | 折叠阈值来源 | 由 M3 `TopAppBarState` 内部 | `:7687` `const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;`，两常量来自 `components/UiTokens.ets:59`(70) / `:61`(24) | 偏差 | ⚠* 数值是本仓 19 个页面统一的迟滞口径（提交 `316bed5` 收拢），上游无对应常量 |
| F-6 | 折叠动画 | M3 隐式 | `:7689-7692` `this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => { this.collapsedHeader = shouldCollapse; })`，注释自证「弹簧不吃 duration」 | 偏差 | ⚠* 本地显式弹簧；机制不同但动效连贯 |
| F-7 | 返回键行为 | Navigation Compose 默认出栈 | `Index.ets` 统一由 `profileSubpage` 状态回退（本页 `onBack` 由调用点注入） | — | ✓* |
| F-8 | 页面转场 | Navigation Compose 默认 | `pages/Index.ets` 各 profile 子页统一 `transition(this.routeTransition())` | 偏差 | ⚠* 转场实现不同（详见 `tmp/motion-judge.md` 的 KI-MOTION1 结论） |
| F-9 | 无障碍：返回按钮 | `TopBarNavigationButton` 内有语义 | `TopBar.ets:445` `.accessibilityText('返回')` | — | ✓ |
| F-10 | 无障碍：行合并 | `SettingItem.kt:84` `.semantics(mergeDescendants = true)` | `UiAction.ets:118` `.accessibilityGroup(true)` | — | ✓ |
| F-11 | 无障碍：页面级 | 无额外处理 | 无 | — | ✓ 两边都没有 |
| F-12 | 无障碍：顶栏标题 | `GlassMediumFlexibleTopAppBar(title = ...)` 标题可读 | `AppTopBar` 标题为普通 `Text`，无 `accessibilityText`（读屏读文字本身，等价） | — | ✓* |
| F-13 | 加载 / 空态 / 错误态 | 无（纯导航页） | 无 | — | ✓ |
| F-14 | 下拉刷新 | 无 | 无 | — | ✓ |

F 区小结：这一页的交互**没有功能缺口** —— 11 项全可达、返回可用、无障碍合并到位。差异只有两处可感知：顶栏折叠机制（连续 vs 两态）、转场实现。

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照（纯导航壳：无状态、无请求，见第一节「页面性质」「视图模型」两行）。

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A | 13 | 4 | 5 | 4 | 0 | 0 | 30.8% |
| B | 12 | 3 | 8 | 1 | 0 | 0 | 25.0% |
| C | 16 | 10 | 4 | 2 | 0 | 0 | 62.5% |
| D | 9 | 7 | 0 | 2 | 0 | 0 | 77.8% |
| E | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| F | 14 | 10 | 0 | 4 | 0 | 0 | 71.4% |
| **合计** | **77** | **47** | **17** | **13** | **0** | **0** | **61.0%** |

一致率 = `✓` ÷ 行数；合计 47/77 = 61.0%，与原表「统计」节相同。按分列数字现算，差异为 ⚠ 17 + ⚠* 13 = 30 行（39.0%）；原表同节写「差异 29 行 = 37.7%」，差 1 行属原表口径自身出入，该段原文照录在 5.2，此处不改数字。

形态分布：遗漏 4 / 自造 0 / 偏差 26 / 待确认 0；进 2.4 闸门（`⚠` + `⚠*` + `❓` + `🚫`）共 30 行。

## 五、来源材料

### 5.1 本目录材料清单

| 文件 | 行数 | 提取情况 |
| --- | --- | --- |
| [`property-diff-settings.md`](property-diff-settings.md)（本文件前身，改造前） | 195 | 全部提取：`A`–`F` 六区 77 行转六列表；〇/一 原文沿用；收口段进 5.2 |
| [`README.md`](README.md)（本目录） | 28 | 0 行：目录与命名约定说明，无本页属性数据 |

本目录下的 `appearance/` `backup/` `cover/` `download-cache/` `read-aloud/` 是其他页面的材料目录，不在本表范围。

### 5.2 原表沿革：收口

> 原表第 168 行标题原文为 `## 收口`（无区号），全段照录；其下 `### 统计`、`### 六条结论` 降为 H4。

#### 统计

| 区 | 属性行 | ✓ | ⚠ | ⚠* | ❓ |
| --- | --- | --- | --- | --- | --- |
| A 页面骨架 | 13 | 4 | 5 | 4 | 0 |
| B 菜单容器 | 12 | 3 | 8 | 1 | 0 |
| C 行体 | 16 | 10 | 4 | 2 | 0 |
| D 分隔线 | 9 | 7 | 0 | 2 | 0 |
| E 文案 | 13 | 13 | 0 | 0 | 0 |
| F 交互 · 状态 · 导航 · 无障碍 | 14 | 10 | 0 | 4 | 0 |
| **合计** | **77** | **47** | **17** | **13** | **0** |

一致率 61.0%，差异 29 行 = 37.7%。统计口径：按区标题切块，只数表体行（跳过表头与 `| --- |`），结论取每行最后一列。

#### 六条结论

1. **文案 100% 对齐，行数与顺序 100% 对齐**（11 项，含唯一描述）。这一页的「内容」没有差距。
2. **结构被压扁了一层**：上游是「组容器（透明、可贴图、三档圆角）+ 逐行小卡（surfaceContainerLow、4dp 圆角）+ 2dp 缝」，本地是「一张卡片（纯色、两档圆角）+ 透明行 + 分隔线」。
3. **组圆角读错键**：`themeCardRadius` 而非 `themeGroupRadius` —— 「关闭设置分组圆角」开关对本页无效，而仓库里三档实现（`ThemeCardStyle.ets:136-139`）已存在且已在 `pages/Index.ets:4232` 广播。这是本页唯一「代码齐全但接错线」的缺陷。
4. **行体精度不足**：标题字重 400 vs 500、尾随箭头 15 位图 vs 24 矢量、行内边距上下 14 vs 10、按压整行染色 vs 水波纹。四条都不会让功能不可用，但四条叠起来就是「看着不对」。
5. **背景能力被移了位置**：上游整页可铺背景图（`AppScaffold.BackgroundImageContent` + 可选 blur），本地整页只能纯色，贴图只在卡片上。
6. **无障碍只有两处该做的都做了**（返回 + 行合并），没有缺项。

**没做的**：没连设备（全静态结论）；未核 11 个子页各自的内容（本表只管设置页这一层）。
