# 书架主页面 · 前后端对照表

> 上游 = 基础包 core（`ui/main/bookshelf/`：`BookshelfScreen.kt`（1872 行）/ `BookshelfUiState.kt`（186 行）/ `BookshelfViewModel.kt`（1436 行）/ `BookItem.kt`（1069 行））
> 本地 = legado-with-md3-harmonyos（`pages/BookshelfPage.ets`（3119 行，2 个 @Component）/ `components/BookCover.ets`（428 行）/ `data/BookRepository.ets`（4101 行，书架读取实际落点））
> 基线：上游 bba5c64 / 本地 b962c43（2026-11-23）；行号为快照值，用前 `grep -n` 现取
> 数据来源：由原有 `property-diff-shelf.md`（前端逐属性表）与 `action-diff-backend.md` 第二、三节（后端动作台账）汇总，不新增取证

## 〇、读法

这张表分两段：**二、前端对照**比用户能看见、能感觉到的东西（布局 / 样式 / 文案 / 图标 / 动效 / 手势 / 无障碍）；**三、后端对照**比用户看不见但决定行为的东西（数据模型 / 存储 / 网络 / 解析 / 状态机 / 业务计算）。一行一个属性，行号是开工时值，改代码前必须 `grep -n` 现取。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同；后端则行为等价 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」。** 上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**（本地 HEAD `b962c43`、上游 `bba5c64`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/main/bookshelf/BookshelfScreen.kt`（1872 行）+ `BookshelfUiState.kt`（186 行） | `pages/BookshelfPage.ets`（3119 行，2 个 @Component） |
| 同批文件 | `BookshelfViewModel.kt`（1436）/ `BookshelfCoverPreloader.kt`（288）/ `ui/main/bookshelf/BookItem.kt`（1069） | `pages/BookshelfPage.ets`（2 个 @Component）/ `components/BookCover.ets`（428）/ `components/BookGroupCard.ets`（145） |
| 数据层 | `BookshelfRepository` / `BookshelfViewModel` | `data/BookRepository.ets`（4101）/ `data/BookshelfLayoutRepository.ets`（433）/ `data/BookGroupRepository.ets`（562） |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 前端 8 区域（原 property-diff 表 A–H）+ 后端 2 区段（原 action-diff-backend 书架部分） | 前端 95 行 + 后端 30 行 = 125 行 |

- 区域切法：顶栏 → 工具栏 → 网格容器（含分组页签栏）→ 空态 → 选择态 → 下拉刷新与折叠 → 编辑态与更多菜单 → 浮层。跟着手指从上往下滑就是这个顺序。
- 本表**不比**：书源解析、阅读器本体、AI 自动分组（不在本任务书范围）。

---

## 二、前端对照

### A、顶栏

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 顶栏组件 | `BookshelfScreen.kt:1345` `GlassMediumFlexibleTopAppBar(` | `BookshelfPage.ets:2496` `AppTopBar({ title: this.bookshelfTitle() ... })` | — | ✓ |
| A-2 | 标题来源 | `:1359` `uiState.title.ifEmpty { stringResource(R.string.bookshelf) }` | `BookshelfPage.ets:2595` `title: this.bookshelfTitle()`（:498 注释「搜索态→书架」） | — | ✓ |
| A-3 | 加载中标题 | `:1356-1358` `if (uiState.isLoading) stringResource(R.string.loading)` | `BookshelfPage.ets:2597` `titleRevealStep: this.titleRevealStep`（逐字淡入） | — | ✓ 本地 `bookshelfTitle()` 开头 `if (this.bookshelfLoading) { return '加载中…'; }`，与上游 `title = if (uiState.isLoading) stringResource(R.string.loading)` 同口径 |
| A-4 | 副标题 | `:1362` `subtitle = uiState.subtitle` | `BookshelfPage.ets:2598` `subtitle: this.bookshelfSubtitle()`（:525 仅搜索态「共 N 本」） | — | ✓ 本地 `bookshelfSubtitle()` 三分支：编辑态 `已选N本 · 共M本`、搜索态 `共N本`、其余空，对齐上游 `BookshelfViewModel.kt:676-698` |
| A-5 | 搜索入口优先级 | `:1343` `searchFirst = uiState.settings.bookshelfSearchActionDirectToSearch` | `BookshelfPage.ets:2463` `if (this.layout.bookshelfSearchActionDirectToSearch)` | — | ✓ |
| A-6 | 搜索短/长按行为 | `:1365-1371` TopBarActionButton onClick=onSearchClick、onLongClick=onSearchLongClick | `BookshelfPage.ets:2462-2477` onClick 切 showSearch / onSearch、LongPress 反 branches | — | ✓ |
| A-7 | 编辑态返回/取消图标 | `:1348-1354` `if (uiState.isEditMode) TopBarNavigationButton(Close, cancel_select)` | 本地无顶栏导航图标，选择态在工具条「完成」（`:2616`） | — | ✓ 本地 `AppTopBar` 传 `hasNavigation: this.selectionMode` + `navigationIcon: SelectionExitIcon`（40×40 圆 `profileClose`，a11y「取消选择」），对齐上游 `TopBarNavigationButton(Close, cancel_select)` |
| A-8 | 折叠联动 | `:1363` `scrollBehavior = scrollBehavior`（GlassTopAppBar 自带折叠） | `BookshelfPage.ets:2599` `collapsed: this.collapsedHeader` | — | ✓ |
| A-9 | 搜索无障碍文案 | `:1341` `stringResource(R.string.search)` | `BookshelfPage.ets:2555-2558` `TopBarButton({icon:'search', accessibilityLabel:'搜索'})`（02:14 补） | — | ✓ |
| A-10 | 清除搜索按钮 | `:1386-1393` `SmallPlainButton(clos，clear)` | `BookshelfPage.ets:2613-2617` `AppGlyph('profileClose')` + `.accessibilityText('清除')` | — | ✓ |

### B、工具栏（排序 / 分组筛选 / 布局 / 更多）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 搜索长按筛选标签 | `:1368` `onLongClickLabel = if (searchFirst) filterContentDescription else searchContentDescription` | `BookshelfPage.ets:2470` 长按走另一分支，无长按标签 | — | ✓ 本地搜索按钮 `accessibilityLabel` 与 `.accessibilityText()` 都按 `bookshelfSearchActionDirectToSearch` 切「搜索/筛选」，长按语义挂在 GestureGroup，对齐上游 `:1365-1371` |
| B-2 | 分组筛选呈现 | `BookshelfScreen.kt` 顶栏 bottomContent + Overlay 下拉 | `BookshelfPage.ets:2533-2585` `Row` + `bindPopup(GroupFilterMenu)` | — | ✓ |
| B-3 | 隐藏页签样式无筛选栏 | 上游由 `bookGroupStyle` 控制 | `BookshelfPage.ets:2533` `if bookGroupStyle===0` 不渲染筛选栏 | — | ✓ |
| B-4 | 排序入口 | 上游 `BookshelfIntent` 排序（ViewModel 侧） | `BookshelfPage.ets:2468` 更多菜单 `{key:'refresh_toc'...}` 排序在配置面板 `:2004` | — | ✓ 上游顶栏本无排序入口（`BookshelfScreen.kt` 只有 `canReorderBooks` 判据），排序在 `BookshelfConfigSheet.kt:103-125`；本地同样落在配置面板 `:2174-2177`，两边一致 |
| B-5 | 布局入口 | 上游配置面板 BookshelfConfigSheet | `BookshelfPage.ets` 更多菜单 `{key:'layout'...}` → showLayoutSheet | — | ✓ |
| B-6 | 更多菜单集合 | `BookshelfScreen.kt:1403+` `BookshelfOverlays` 浮层 | `BookshelfPage.ets:2370-2385` `moreMenuVisible` + `MoreMenu` | — | ✓ |
| B-7 | 选择工具条全选 | `BookshelfViewModel:1012 selectAllVisible` | `BookshelfPage.ets:2592-2593` `Text('全选').onClick(selectAllVisible)` | — | ✓ |
| B-8 | 选择工具条反选 | `BookshelfViewModel:1016 invertVisibleSelection` | `BookshelfPage.ets:2594-2595` `Text('反选').onClick(invertVisibleSelection)` | — | ✓ |

### C、网格容器与分组页签栏（列数 / 间距 / 滚动 / 页签指示条）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 列数来源 | `BookshelfScreen.kt:1715` `columns = if (layoutMode==0) listColumns else gridColumns` | `BookshelfPage.ets:1738-1740` `coverCacheCount()` 用 `bookshelfColumnCount()`，列数来自横竖屏 layout 字段 | — | ✓ |
| C-2 | 网格间距 8dp（横+纵） | `:1002-1003`/`:1772-1773` `spacedBy(if (isGridMode) 8.dp else 0.dp)`——**列表模式（isGridMode=false）间距为 0**，只有网格模式才是 8dp | `BookshelfPage.ets:51` `BOOKSHELF_GRID_GAP=8`，`:2747`/`:2972` `.rowsGap(BOOKSHELF_GRID_GAP).columnsGap(BOOKSHELF_GRID_GAP)` **两处都无条件写死 8**，未按 `activeLayoutMode()` 分支 | — | ✓ 本地 `gridGap()` 按 `activeLayoutMode() === 1 ? BOOKSHELF_GRID_GAP : 0` 返回，两处网格都走它，对齐上游 `spacedBy(if (isGridMode) 8.dp else 0.dp)` |
| C-3 | 水平内边距 | `:1767-1771` 不是直接给 8dp，而是 `contentPadding = adaptiveContentPaddingBookshelf(top=..., bottom=..., horizontal = 8.dp)`；该函数 `AdaptivePadding.kt:114-121` 内部再叠一层：`adjustedTop = top + 8.dp`（M3）/ `top + 12.dp`（miuix）；`horizontal = if (miuix) 6.dp + horizontal else 4.dp + horizontal`——**书籍网格实际左右内边距 = 8 + 4 = 12dp**，且顶部还要 +8dp | `BookshelfPage.ets:49` `BOOKSHELF_GRID_PADDING=8`，`:2973-2976` `.padding({ left: 8, right: 8, bottom: raisedBottomInset() })`，**无顶部 padding、左右无 +4** | — | ✓ 本地 `gridHorizontalPadding() = BOOKSHELF_GRID_PADDING + 4`（=12），两处网格 padding 与 `bookshelfCoverSlotWidth()` 都改用它，对齐 `AdaptivePadding.kt:114-121` M3 分支 |
| C-4 | 文件夹网格水平内边距 | `:997-1001` `adaptiveContentPaddingBookshelf(top=..., bottom = if (useRaisedBottomInset) 120.dp else 8.dp, horizontal = 4.dp)` → 实际左右 = 4 + 4 = **8dp** | `BookshelfPage.ets:2748-2751` `.padding({ left: BOOKSHELF_GRID_PADDING(=8), right: 8, bottom: this.raisedBottomInset() })` | — | ✓ |
| C-5 | 列表态垂直内边距 | `BookItem.kt:178-182` `NormalCard(modifier = modifier.fillMaxWidth().padding(vertical = 4.dp))`——每张列表卡上下各 4dp | `BookshelfPage.ets:2861` 列表卡收尾 `}.width('100%')` 无垂直 padding | — | ✓ 本地列表卡收尾补 `.padding({ top: 4, bottom: 4 })`，对齐上游 `BookItem.kt:178-182` |
| C-6 | LazyForEach 键 | `:1776` `key = { _, item -> item.book.bookUrl }` | `BookshelfPage.ets:2766` `LazyForEach(this.bookshelfData, ...)`（数据源按 bookUrl 组织） | — | ✓ |
| C-7 | 预加载条数 | `BookshelfCoverPreloader.kt:30` `MAX_PRELOAD_BOOKS = 24`、`:33` `LIST_PRELOAD_BOOKS = 10`、`:36` `ESTIMATED_VISIBLE_ROWS = 5`、`:39` `PRELOAD_CONCURRENCY = 4`；`:149` `preloadCurrentGroupFirstScreen()` 由 `MainActivity.kt:428` 在切组后主动调用；`:86` `widthPx = (coverWidthDp*density - 2*COVER_ITEM_PADDING_DP*density).coerceAtLeast(1)` / `heightPx = widthPx*7/5`；`:261` `limit = (columns.coerceAtLeast(1)*5).coerceIn(1,MAX_PRELOAD_BOOKS)`（列表取 10）；`:153`/`:155` 门控 `useDefaultCover`/`bookGroupStyle==2`，`:159-166` `warmedSignature` 签名去重，`:222` 过滤私密书 | `BookshelfPage.ets:1794-1796` `coverCacheCount() = Math.min(12, Math.max(6, this.bookshelfColumnCount() * 2))`，`:2979` `.cachedCount(this.coverCacheCount())`（网格分支）；无命令式预热、无门控、无签名去重、无精确像素尺寸 | — | ✓ 本地 `coverCacheCount()`：列表固定 10、网格 `Math.min(24, Math.max(1, columns * 5))`，对齐上游 `BookshelfCoverPreloader.kt:30/:33/:36` 与 `:261` limit 公式 |
| C-8 | 列表态与网格态切换 | `:1716` `isGridMode = layoutMode != 0` | `BookshelfPage.ets:2020` `if (activeDraftLayoutMode() === 1)` 网格 / else 列表 | — | ✓ |
| C-9 | 快速滚动条 | `:1723`/`:1774` `showFastScroll = settings.showBookshelfFastScroller` | `BookshelfPage.ets:2187-2189` 开关 + Grid 的 scrollBar | — | ✓ |
| C-10 | 文件夹根层网格列 | `:988` `GridCells.Fixed(folderColumns)` | `BookshelfPage.ets:2746` `.columnsTemplate(this.folderColumnsTemplate())` | — | ✓ |
| C-11 | 分组 tab 栏水平内边距 | `BookshelfScreen.kt:788` `.adaptiveHorizontalPaddingTab()`（`AdaptivePadding.kt:18-21` `val start = if (isMiuixEngine) 12.dp else 0.dp` / `val end = if (isMiuixEngine) 12.dp else 16.dp`；M3 引擎下 **start 0 / end 16**） | `entry/src/main/ets/pages/BookshelfPage.ets:4438` `}.width('100%').padding({ left: 0, right: 16, bottom: 14 })`（每项 8 由 `ShelfFilter` 自己出） | — | ✓ start 0 / end 16 与上游 M3 引擎分支完全一致；上游首项文字本就比顶栏标题少 8dp，本地不额外补 |
| C-12 | 分组页签指示条的运动方式 | `AppTabRow.kt:41-46` 走 `PrimaryScrollableTabRow(selectedTabIndex, edgePadding = 0.dp, divider = { }, containerColor = Color.Transparent, minTabWidth = 0.dp)`；默认指示器 `TabRow.kt:260-266` = `TabRowDefaults.PrimaryIndicator(Modifier.tabIndicatorOffset(selectedTabIndex, matchContentSize = true), width = Dp.Unspecified)`；`TabRow.kt:680-751 TabIndicatorOffsetNode`（字段 `:687-688`）持有两个独立 `Animatable<Dp, AnimationVector1D>`（`offsetAnimatable` / `widthAnimatable`），`:713` 与 `:729` 各起一个 `coroutineScope.launch { animateTo(..., animationSpec) }`，`:406` spec = `MotionSchemeKeyTokens.DefaultSpatial.value<Dp>()` → `MotionScheme.kt:201-205` `spring(dampingRatio = 0.8f, stiffness = 380f)` ⇒ 位置与宽度各跑一条弹簧，切页签时指示条边滑边变宽 | `BookshelfPage.ets:4991-4995` 每个页签画自己的底边 `.border({ width: { bottom: 2 }, color: this.selected ? this.themeColorAccent : Color.Transparent })` + `.animation({ duration: 180, curve: Curve.EaseInOut })`；`grep -rn 'interpolatingSpring' entry/src/main/ets` 0 命中 | 偏差 | ⚠ 两处独立缺陷：①没有位移——旧页签的底边淡出、新页签的底边淡入，中间不存在一条连续移动的指示条；②即使补出位移，`duration: 180` 的固定 EaseInOut 也不是上游那条临界阻尼弹簧（`spring(0.8f, 380f)` 换算到 ArkUI 是 `curves.interpolatingSpring(0, 1, 380, 2*0.8*sqrt(380))`，阻尼系数约 31.18） |
| C-13 | 分组页签指示条的形状与尺寸 | `TabRow.kt:1053-1067 PrimaryIndicator(... height = PrimaryNavigationTabTokens.ActiveIndicatorHeight, shape = PrimaryNavigationTabTokens.ActiveIndicatorShape)` → `Spacer(modifier.requiredHeight(height).requiredWidth(width).background(color = color, shape = shape))`；`tokens/PrimaryNavigationTabTokens.kt:29-30 ActiveIndicatorHeight get() = 3.0.dp`、`:32 val ActiveIndicatorShape = RoundedCornerShape(3.0.dp)`；宽度由 `TabRow.kt:875-877` `var contentWidth = minOf(it.maxIntrinsicWidth(placeable.height), placeable.width).toDp(); contentWidth -= HorizontalTextPadding * 2`（`Tab.kt:423-424 HorizontalTextPadding get() = 16.dp`）经 `:700-705 currentTabWidth = if (followContentSize) ...contentWidth` 取得 | `BookshelfPage.ets:4991-4994` `.border({ width: { bottom: 2 }, ... })`——高 2vp、直角（`.border` 未传 radius）；宽 = 文字宽 + 左右各 8（`:4986` `.padding({ left: 8, right: 8, ... })`） | 偏差 | ⚠ 高度 2vp vs 上游 3dp、无圆角 vs 上游 3dp 圆角；宽度口径一致（两边都是文字宽 + 16） |
| C-14 | 分组页签最小宽度 | `AppTabRow.kt:41-46` 显式传 `minTabWidth = 0.dp`，覆盖 `TabRow.kt:981 public val ScrollableTabRowMinTabWidth: Dp = 90.dp` ⇒ 页签宽 = 文字宽 + 2×16，无下限 | `BookshelfPage.ets:4990` `.constraintSize({ minWidth: 72 })`；`:4987-4989` 注释自述「material3 的 Tab 在可滚动 TabRow 里有 ScrollableTabMinWidth = 72.dp 的下限」 | 自造 | ⚠ 本地给页签凭空加了 72vp 最小宽；上游传的是 0.dp（连 androidx 默认的 90dp 都被覆盖掉）。注释引用的 72 在 `TabRow.kt` 全文件 `grep 72` 0 命中，androidx `Tab.kt:419-420 LargeTabHeight get() = 72.dp` 是含图标页签的高度，不是最小宽 |
| C-15 | 分组页签高度与文字垂直位置 | `Tab.kt:417-418 private val SmallTabHeight get() = PrimaryNavigationTabTokens.ContainerHeight`；`tokens/PrimaryNavigationTabTokens.kt:39-40 ContainerHeight get() = 48.0.dp`；`Tab.kt:322-338 tabWidth = max(textW, iconW)`、`tabHeight = max(specHeight, iconH + textH + IconDistanceFromBaseline)`；`Tab.kt:363-370 placeTextOrIcon` 里 `val contentY = (tabHeight - textOrIconPlaceable.height) / 2` 垂直居中 | `BookshelfPage.ets:4986` `.padding({ left: 8, right: 8, top: 7, bottom: 7 })`，字号 14 且未设 lineHeight，文字块高约 20 ⇒ 页签盒高约 34vp | 偏差 | ⚠ 页签比上游矮约 14vp（34 vs 48）；指示条因此贴在 34vp 的底边上。本地盒高是推算值（未上机量取），上游 48dp 是源码常量 |
| C-16 | 分组页签与内容区的分页联动 | `BookshelfScreen.kt:406 rememberPagerState(`、`:1098 HorizontalPager(state = pagerState, beyondViewportPageCount = 0, key = { if (it < uiState.groups.size) uiState.groups[it].groupId else it })`、`:792 val selectedTabIndex = pagerState.currentPage.coerceIn(0, uiState.groups.size - 1)`、`:797 AppTabRow(... onTabSelected = { index -> scope.launch { pagerState.animateScrollToPage(index) } })` ⇒ 点页签调 `animateScrollToPage`，左右拖内容区反过来改 `selectedTabIndex`；另有 `TabRow.kt:1133-1156 ScrollableTabData.onLaidOut` → `scrollState.animateScrollTo(calculatedOffset, animationSpec)` 与 `:1168 calculateTabOffset` 把选中页签滚到可视区中央 | `BookshelfPage.ets:4404-4411` `Scroll() { Row() { ForEach(this.getGroupNames(), ...) } }.layoutWeight(1).scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)` 只是横向滚动容器，`grep -n Swiper entry/src/main/ets/pages/BookshelfPage.ets` **0 命中**（全仓 `Swiper(` 有 12 处但都不在书架页）；`:464` 的 `bookshelfScroller` 只给 `:4541 Grid` 用，`:466` 的 `folderScroller` 只给文件夹层 Grid 用，分组栏这个 `Scroll()` 未绑定任何 Scroller | 遗漏 | ⚠ 没有「左右拖内容区换分组」这层，指示条也就没有被动跟随的来源；点页签换组后，选中页签若在视口外不会自动滚入（分组栏无 Scroller 可用） |
| C-17 | 分组页签文字字重 | `AppTabRow.kt:86-93 AppText(text = title, maxLines = 1, overflow = TextOverflow.Ellipsis, style = LegadoTheme.typography.labelLargeEmphasized, color = if (selected) LegadoTheme.colorScheme.primary else LegadoTheme.colorScheme.onSurfaceVariant)` ⇒ 选中与未选中同一套字重（Medium），只换颜色 | `BookshelfPage.ets:4980` `.fontSize(LABEL_LARGE)`（=14）、`:4981` `.fontWeight(this.selected ? FontWeight.Medium : FontWeight.Normal)` ⇒ 未选中是 Normal，字重与颜色一起变 | 偏差 | ⚠* 未选中页签比上游细一个档（Normal vs Medium），字号一致；`:4972-4973` 注释自己写的正是「labelLargeEmphasized = 14sp Medium」，实现却按选中态分叉 |

### D、空态

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 空书架文案 | `:980`/`:1692` `messageResId = R.string.bookshelf_empty` | `BookshelfPage.ets:3034` `'书架还空着，先去搜索书籍或从发现里添加吧！'` | — | ✓ |
| D-2 | 搜索无结果文案 | `:1680` `R.string.bookshelf_empty_global_search` | `BookshelfPage.ets:3033` `'没有匹配的书籍'` | — | ✓ 本地空态正文按 `searchQuery.length > 0` 切「没有书籍，尝试全局搜索」/「书架还空着，先去搜索书籍或从发现里添加吧！」，与上游 `bookshelf_empty_global_search` / `bookshelf_empty` 一致 |
| D-3 | 搜索无结果按钮 | `:1681-1682` `buttonText=global_search, onButtonClick=onGlobalSearch` | `BookshelfPage.ets:2927-2933` `Text('全局搜索').onClick(onSearch)` | — | ✓ |
| D-4 | 表情/插图 | 上游 `EmptyMessage` 无表情 | `BookshelfPage.ets:3028` `Text(this.emptyFace)` 可点切换表情 | — | ✓ 本地已删除 7 个颜文字与点击轮换逻辑（`emptyFace` / `emptyFaces` 全部移除），空态只有文案，对齐上游 `BookshelfScreen.kt:1670-1696` |
| D-5 | 空态可点 | 上游 EmptyMessage 仅按钮可点 | `BookshelfPage.ets:2920-2923` 表情 `.onClick` 切换 | — | ✓ 同 D-4：本地不再有第三分支「这个分组还没有书籍」，只有上游那两态 |
| D-6 | 不同空原因分开 | `:1672` 搜索 / `:1684` 普通，两支分开 | `BookshelfPage.ets:2924` 搜索 / 空书架 / 分组空三支 | — | ✓ |
| D-7 | 空态下内边距 | `:978` `bottom = 120.dp` | `BookshelfPage.ets:3043` `}.layoutWeight(1).width('100%').padding({ bottom: 104 })`（现取，出表时误记为 :2934，该行现为 scrollBar；网格主体的 :2929 `bottom: this.raisedBottomInset()` 是另一处、已实现 120/8 动态） | — | ✓ 本地空态 `padding({ bottom: 120 })`，对齐上游 `BookshelfScreen.kt:1678/1690` 的 `bottom = 120.dp` |

### E、选择态（进入 / 底栏 / 全选反选）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 长按手势时长 | `BookshelfScreen.kt` `onBookLongClick` / ViewModel `toggleEditMode` | `BookshelfPage.ets:2837` `LongPressGesture({duration:500})` | — | ✓ |
| E-2 | 进入编辑态方式 | `:990` `BookshelfIntent.ToggleEditMode` | `BookshelfPage.ets:2837-2839` 长按卡片进多选 | — | ✓ |
| E-3 | 底栏按钮集合 | `BookshelfViewModel` 选择态功能（移动/删除/私密） | `BookshelfPage.ets:2589-2618` 全选/反选/移动/私密/删除/完成 | — | ✓ |
| E-4 | 全选范围 | `:1012` `SelectAllVisible`（当前可见） | `BookshelfPage.ets:783-786` `selectAllVisible()` 只 `getVisibleBooks()` | — | ✓ |
| E-5 | 反选范围 | `:1016` `InvertVisibleSelection` | `BookshelfPage.ets:790-795` `invertVisibleSelection()` 只翻可见 | — | ✓ |
| E-6 | 私密按钮显示条件 | 上游「编辑态且已设密码」 | `BookshelfPage.ets:2707` `if (this.privateHasPassword)` | — | ✓ |
| E-7 | 删除按钮色 | 上游 `R.string.delete` 危险色 | `BookshelfPage.ets:2614` `.fontColor('#FF6B6B')` | — | ✓ |
| E-8 | 选中态视觉 | 卡片 `isSelected` 高亮（`:1777`） | `BookshelfPage.ets:2665+` 卡片选中高亮 | — | ✓ |
| E-9 | 底栏关闭按钮 | `:1208-1219` `TextCard(Close, surfaceContainerHighest, cornerRadius=16)` | 本地底栏无关闭按钮，用文本「完成」（`:2637`） | — | ✓ 本地编辑态底栏最左为 32×32 圆角 16 的 `profileClose` 图标按钮（a11y「关闭」），末尾「完成」文字按钮已删，对齐上游 `TextCard(Close, cornerRadius=16) → exitEditMode` |
| E-10 | 已选/总数双计数 | `:1221-1236` `bookshelf_selected_count` + ` · bookshelf_total_count` | `BookshelfPage.ets:2622` `` `已选 ${this.selectedBookKeys.size} 本` ``（仅已选数） | — | ✓ 本地底栏计数为 `已选 N 本 · 共 M 本`，对齐上游 `bookshelf_selected_count` + `bookshelf_total_count` 两段拼接 |
| E-11 | 底栏组名 chip | `:1238-1253` `TextCard(summary.groupName, cornerRadius=16)` → GroupMenu | 本地底栏无组名 chip | — | ✓ 本地底栏有组名 chip（`activeFilter()`，圆角 16，点开 `SelectionGroupMenu`），对齐上游 `TextCard(summary.groupName, cornerRadius=16) → GroupMenu` |
| E-12 | 底栏分组下拉 | `:1258-1296` `RoundDropdownMenu` 逐组跳转 + 勾选态 | 本地切组在顶部筛选栏（`:2553`），底栏无 | — | ✓ 本地 `selectionGroupItems()` 每项带 `selected: groupName === activeFilter()`，`UiMenu` 的 MenuItemRow 据此画 `profileCheck` 勾，对齐上游 `trailingIcon` 的 `Icons.Default.Check` |

### F、下拉刷新与滚动折叠

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 下拉刷新触发 | `:933-938` `AppPullToRefresh(onRefresh=RefreshBooks)` | `BookshelfPage.ets:2657` `Refresh({refreshing:this.pullRefreshing})` + `:2899` `.onRefreshing(handlePullRefresh)` | — | ✓ |
| F-2 | 刷新可用条件 | `:930` `(currentGroup?.enableRefresh ?: true) && !isEditMode` | `BookshelfPage.ets:463-469` `canPullRefresh()` 同条件 | — | ✓ |
| F-3 | 刷新重复触发 | 上游 `isRefreshing` 保护 | `BookshelfPage.ets:474` `if (this.pullRefreshing) return` | — | ✓ |
| F-4 | 折叠阈值常量消费 | 上游 GlassTopAppBar 自带折叠，无硬编码阈值 | `BookshelfPage.ets:2889` `Math.abs(offset)>60` 硬编码；`UiTokens.ets:59` `HEADER_COLLAPSE_THRESHOLD=70` 本页**未 import** | — | ✓ 本地 `onScroll` 用 `HEADER_COLLAPSE_THRESHOLD`（70）折叠、`HEADER_EXPAND_THRESHOLD`（24）展开的双向滞回，不再硬编码 60 |
| F-5 | 折叠方向 | 上游 ScrollBehavior 双向滞回 | `BookshelfPage.ets:2889` 单向 `>60`，无展开滞回 | — | ✓ 同 F-4：两个阈值都来自 `components/UiTokens.ets:59/:61`，与全站其它页同源 |
| F-6 | 折叠动画 | 上游 GlassTopAppBar 自带 | `BookshelfPage.ets:2892` `animateTo({curve: springMotion(0.35,0.86)})` | — | ✓ |
| F-7 | topPadding 联动 | `:937` `topPadding = paddingValues.calculateTopPadding()` | `BookshelfPage.ets:2657` Refresh 只包卡片区、顶栏不跟着下移（:2655 注释） | — | ✓ |

### G、顶栏编辑态动作与更多菜单（第 3 轮遗漏扫描新增）

> 上游顶栏 `actions`（`:609-681`）在正常态给「更多」，编辑态给 6 个动作按钮；更多菜单 12 项在 `:694-778`。本地编辑态动作在选择工具条（`:2589-2618`）、更多菜单在 `moreMenuItems()`（`:2406-2419`，当前 3046 行版本）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 编辑态「全选」按钮 | `:611-615` `TopBarActionButton(SelectAll, R.string.select_all)` | `BookshelfPage.ets:2592` `Text('全选').onClick(selectAllVisible)`（工具条，非顶栏） | — | ✓ 本地编辑态顶栏 actions 首位 `TopBarButton({icon:'selectAll', accessibilityLabel:'全选'})` → `selectAllVisible()`，对齐上游 `TopBarActionButton(SelectAll, select_all)` |
| G-2 | 编辑态「反选」按钮 | `:617-622` `TopBarActionButton(Refresh, R.string.revert_selection)` | `BookshelfPage.ets:2594` `Text('反选').onClick(invertVisibleSelection)` | — | ✓ 本地顶栏第二项 `TopBarButton({icon:'profileRefresh', accessibilityLabel:'反选'})` → `invertVisibleSelection()`，对齐上游 `TopBarActionButton(Refresh, revert_selection)` |
| G-3 | 编辑态「下载」按钮 | `:624-633` `TopBarActionButton(Download, BatchDownloadConfirmDialog)` | `BookshelfPage.ets:2415` `{key:'download_all',title:'下载全部'}`（更多菜单，编辑态工具条无下载） | — | ✓ 本地顶栏第三项 `TopBarButton({icon:'download', accessibilityLabel:'下载'})`，空选时 disabled，点击弹二次确认，对齐上游 `:624-633` + `BatchDownloadConfirmDialog` |
| G-4 | 编辑态「移入分组」按钮 | `:635-644` `TopBarActionButton(Bookmarks, GroupSelectSheet)` | `BookshelfPage.ets:2694` `Text('移动')` → `selectionGroupVisible` 弹 `SelectionGroupMenu` | — | ✓ 本地顶栏第四项 `TopBarButton({icon:'bookmark', accessibilityLabel:'移入分组'})` → `openMoveGroupSheet()`（多选 Sheet），对齐上游 `:635-644` → `GroupSelectSheet` |
| G-5 | 编辑态「私密标记」按钮 | `:646-669` `TopBarActionButton(Lock, hasPassword)` + `SetBooksPrivate` | `BookshelfPage.ets:2609-2612` `if (privateHasPassword)` `'设为私密'/'取消私密'` | — | ✓ 本地顶栏第五项 `TopBarButton({icon:'lock'})`，可见条件 `privateHasPassword`，文案随 `selectionTargetPrivate()` 切「设为私密/取消私密」，对齐上游 `:646-669` |
| G-6 | 编辑态「删除」按钮 | `:671-681` `TopBarActionButton(Delete, DeleteBooksConfirmDialog)` | `BookshelfPage.ets:2614` `Text('删除')` → `showBatchDeleteSheet` | — | ✓ 本地顶栏第六项 `TopBarButton({icon:'delete', accessibilityLabel:'删除选中'})`，空选 disabled，点击开删除确认，对齐上游 `:671-681` |
| G-7 | 更多菜单①远程书籍 | `:694-698` `add_remote_book` + `Icons.Default.Wifi` | `BookshelfPage.ets:2466` `{key:'remote_book',title:'远程书籍',icon:'wifi'}` | — | ✓ |
| G-8 | 更多菜单②添加本地 | `:699-703` `book_local` + `Icons.Default.Save` | `BookshelfPage.ets:2467` `{key:'import_local',title:'添加本地',icon:'profileSave'}` | — | ✓ |
| G-9 | 更多菜单③更新目录 | `:704-711` `update_toc` + `Icons.Default.Refresh` | `BookshelfPage.ets:2468` `{key:'refresh_toc',title:'更新目录',icon:'profileRefresh'}` | — | ✓ |
| G-10 | 更多菜单④布局设置 | `:712-719` `layout_setting` + `Icons.Default.GridView` | `BookshelfPage.ets:2469` `{key:'layout',title:'布局设置',icon:'grid'}` | — | ✓ |
| G-11 | 更多菜单⑤分组管理 | `:720-727` `group_manage` + `ViewCarousel` | `BookshelfPage.ets:2470` `{key:'group_manage',title:'分组管理',icon:'carousel'}` | — | ✓ |
| G-12 | 更多菜单⑥添加网址 | `:728-735` `add_url` + `Icons.Default.Link` | `BookshelfPage.ets:2471` `{key:'add_url',title:'添加网址',icon:'link'}` | — | ✓ |
| G-13 | 更多菜单⑦选择模式 | `:736-743` `selection_mode` + `Icons.Default.Edit` | `BookshelfPage.ets:2472` `{key:'selection_mode',title:'选择模式',icon:'edit'}` | — | ✓ |
| G-14 | 更多菜单⑧书架管理 | `:744-754` `bookshelf_management` + `Bookmarks` | `BookshelfPage.ets:2473` `{key:'shelf_manage',title:'书架管理',icon:'bookmark'}` | — | ✓ |
| G-15 | 更多菜单⑨导出书单 | `:755-762` `export_bookshelf` + `UploadFile` | `BookshelfPage.ets:2475` `{key:'export_list',title:'导出书单',icon:'uploadFile'}` | — | ✓ |
| G-16 | 更多菜单⑩导入书单 | `:763-770` `import_bookshelf` + `CloudDownload` | `BookshelfPage.ets:2476` `{key:'import_list',title:'导入书单',icon:'cloudDownload'}` | — | ✓ |
| G-17 | 更多菜单⑪日志 | `:771-778` `log` + `Icons.Default.History` | `BookshelfPage.ets:2477` `{key:'log',title:'日志',icon:'profileHistory'}` | — | ✓ |
| G-18 | 更多菜单⑫下载全部 | 上游更多菜单**无**此项（下载在编辑态顶栏） | `BookshelfPage.ets:2415` `{key:'download_all',title:'下载全部'}` | — | ✓ 本地 `moreMenuItems()` 已删自造「下载全部」，菜单 11 项与上游 `BookshelfScreen.kt:694-778` 同序 |
| G-19 | 分组展开按钮 | `:806-821` `SmallToggleButton(FormatListBulleted, shouldShowExpandButton)` | `BookshelfPage.ets:2553` 分组筛选 Row（无独立展开按钮） | — | ✓ 本地 `model/BookshelfLayout.ets:89-90` 的 `showBookshelfTabMenu` 字段（注释即上游 `shouldShowExpandButton`，默认 false）已由 `BookshelfPage.ets:2808` 消费 |
| G-20 | 搜索提交跳转 | `:602-606` `rawQuery.trim().takeIf{...}?.let(onNavigateToSearch)` | `BookshelfPage.ets:2511` `TextInput.onChange` 实时筛选 | — | ✓ 本地搜索框 placeholder `筛选书名/作者/书源/分组` + `enterKeyType(Search)` + `onSubmit` 非空才提交，对齐上游 `:463` 与 `:602-606` |
| G-21 | 加载对话框 | `:1575-1599` `Dialog{ NormalCard(cornerRadius=12) + AppCircularProgressIndicator }` | 本地 `onUnavailableAction` toast 提示，无全局 loading 对话框 | — | ✓ 本地 `busyText.length > 0` 时全屏遮罩（`LoadingProgress` + 卡片 padding24/圆角12/surfaceElevated/maxWidth260 + `#66000000` 遮罩并吃点击），与上游 `Dialog` + `NormalCard(cornerRadius=12, surfaceContainerHigh)` 形态等效 |

### H、浮层与对话框（第 3 轮遗漏扫描新增，上游 11 个 Overlay）

> 上游 `BookshelfOverlay` 共 11 个类型（`:1413-1573`）；本地对应面板开关见 `ShelfSheetContent`（`:2245-2255`）与各 bindSheet。
>
> **封面这一端已挂共享元素**：书卡在 `BookshelfPage.ets:4583`/`:4729` 传 `sharedKey`（由 `:1124-1129 sharedCoverKeyOf(book)` 生成），`components/BookCover.ets:630` 挂 `.geometryTransition(this.sharedKey)`。**本表不新增转场行**——转场本体、四条与上游的实质差距（无 `ContentScale.None`、无源端圆角缓存、读不到设备圆角、不是同一条弹簧）记在 `reader/property-diff-reader.md` 的 B-5，避免同一件事两处计数。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | ConfigSheet | `:1413` `BookshelfConfigSheet(show = activeOverlay == ConfigSheet)` | `showLayoutSheet` → `LayoutSheetContent`（批 4 表） | — | ✓ |
| H-2 | GroupManageSheet | `:1429` `GroupManageSheet(show = ...GroupManageSheet)` | `showGroupManager` → `GroupManagerGrid()` | — | ✓ |
| H-3 | PrivatePassword | `:1435-1458` `AppAlertDialog(private_unlock_password_title)` | `showPasswordPanel` → `PasswordPanel()`（`:2245`） | — | ✓ |
| H-4 | GroupEditSheet | `:1460-1469` `GroupEditSheet(group = editGroup)` | `showGroupEditor` → `GroupEditorContent()` | — | ✓ |
| H-5 | GroupSelectSheet | `:1471-1481` `GroupSelectSheet(groups, onConfirm → MoveBooksToGroup)` | `selectionGroupVisible` → `SelectionGroupMenu()`（`:893`） | — | ✓ 本地 `MoveGroupSheetContent()` 多选面板：逐组自绘勾选框（选中填 accent 叠 `profileCheck`）+ 组名 + 「编辑」，底部取消/确认，预勾选按「选中书 groupNames 排序后全一致」对齐上游 `resolveSelectionGroupMask` |
| H-6 | AddUrlDialog | `:1483-1491` `SourceInputDialog(add_book_url → AddBookByUrl)` | `:2476-2477` `if (key === 'add_url') { this.onUnavailableAction('网址导入尚未迁移'); return; }`（现取；出表时记的 :2412 已漂移；全项目 grep addBookByUrl 0 命中） | — | ✓ 本地新建 `data/AddBookByUrlUseCase.ets` 逐行对齐上游 `AddBookUseCase.kt`（baseUrlOf / sourceByBaseUrl / sourceByUrlPattern / findByTitleAuthor / mergeInto / execute），页面 `AddUrlDialogSheet()` + `submitAddUrl()` 接线完成 |
| H-7 | ImportSheet | `:1493-1505` `FilePickerSheet(json/txt, onSelectSysFile/onManualInput)` | `import_list` → `importBookList()`（`:2368`）用 `selectAndParse` 系统选文件 | — | ✓ |
| H-8 | ExportSheet | `:1507-1519` `FilePickerSheet(onSelectSysDir/onUpload)` | `export_list` → `exportBookList()`（`:2355`） | — | ✓ |
| H-9 | LogSheet | `:1521-1524` `AppLogSheet` | `showLogSheet` → `LogSheetContent()`（`:2253`） | — | ✓ |
| H-10 | BatchDownloadConfirmDialog | `:1526-1538` `AppAlertDialog(sure_cache_book)` 二次确认 | 本地 `download_all` 直接入队，无确认框 | — | ✓ 本地 `BatchDownloadConfirmSheet()`：标题「提醒」+「是否确认开始缓存？共 N 本。」+ 取消/确认，对齐上游 `:1529-1538` |
| H-11 | DeleteBooksConfirmDialog | `:1540-1573` `AppAlertDialog(delete_selected)` + 本地书勾选项 | `showBatchDeleteSheet`（`:2247`）+ `deleteOriginalFile` 勾选（`:742`） | — | ✓ |
| H-12 | 私密分组锁定页 | `:1619-1645` `PrivateGroupLockedPage(title=private_locked_group_title, desc=private_locked_group_desc)` + `private_content_no_password` / `set_local_password` | `BookshelfPage.ets:2754` `this.PrivateGroupLockedPanel()` | — | ✓ |
| H-13 | 生物识别快捷解锁（指纹/人脸） | `BookshelfViewModel.kt:865` `if (access.canUseBiometricShortcut) → BookshelfEffect.RequestBiometricUnlock`；`BookshelfScreen.kt:261-278` `launchBiometricUnlock` → `BiometricUnlockLauncher.launch(title=private_unlock_title, subtitle=private_unlock_subtitle, negativeButtonText=private_unlock_use_password)`，成功 → `UnlockPrivateWithBiometricPassword`，取消/不支持 → 回退 `PrivatePassword` 面板 | `BookshelfPage.ets:1036-1047` `requestPrivateUnlock()` 无生物识别分支，直接 `this.showPasswordPanel = true`；全项目 grep `biometric/Biometric/指纹/人脸/生物` 本地 0 命中 | — | ✓ 本地 `requestPrivateUnlock()` 加生物识别分支：`canUseBiometricShortcut()`（= `isBiometricEnabled() && detectBiometricStatus() === AVAILABLE`）成立时调 `PrivateAccessRepository.authenticateBiometric()`，成功 `completeUnlock()`、取消回落密码面板，对齐上游 `BookshelfViewModel.kt:848-870` + `PrivateAccess.kt:70-72` |

---

---

## 三、后端对照

> 本节 30 条来自 `action-diff-backend.md` 第二、三节，原编号 A-1–A-30；为与前端 A–H 区区分，本表按区域字母 I 连续编号 I-1–I-30（序号一一对应）。

### I、书架主 ViewModel 动作（1–15：切组 / 搜索 / 选择态 / 移动 / 排序）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | onIntent | `BookshelfViewModel.kt:793` `fun onIntent(intent: BookshelfIntent) {` | `pages/BookshelfPage.ets:2459+` 各控件 onClick 直连 | — | ✓ 本地无统一 onIntent，事件直连回调，行为等价；断言：静态 |
| I-2 | changeGroup | `BookshelfViewModel.kt:949` `fun changeGroup(groupId: Long) {` | `pages/BookshelfPage.ets:1112` `openFolderGroup` + `activeFilter()` | — | ✓ 切组即切筛选，行为一致；断言：静态 |
| I-3 | setSearchKey | `BookshelfViewModel.kt:967` `fun setSearchKey(key: String) {` | `pages/BookshelfPage.ets:2511` TextInput onChange | — | ✓ 一致；断言：静态 |
| I-4 | setSearchMode | `BookshelfViewModel.kt:971` `fun setSearchMode(active: Boolean) {` | `pages/BookshelfPage.ets:2466` `showSearch` 开关 | — | ✓ 一致；断言：静态 |
| I-5 | showOverlay | `BookshelfViewModel.kt:979` `fun showOverlay(overlay: BookshelfOverlay) {` | `pages/BookshelfPage.ets:161/162` 各 @State 面板开关 | — | ✓ 一致；断言：静态 |
| I-6 | dismissOverlay | `BookshelfViewModel.kt:983` `fun dismissOverlay() {` | `pages/BookshelfPage.ets:2939` bindSheet onDisappear 复位 | — | ✓ 一致；断言：静态 |
| I-7 | toggleEditMode | `BookshelfViewModel.kt:990` `fun toggleEditMode() {` | `pages/BookshelfPage.ets:2837` 长按 500ms | — | ✓ 一致；断言：静态 |
| I-8 | exitEditMode | `BookshelfViewModel.kt:1002` `fun exitEditMode() {` | `pages/BookshelfPage.ets:2616` 完成 → clearSelection | — | ✓ 一致；断言：静态 |
| I-9 | clearSelection | `BookshelfViewModel.kt:1008` `fun clearSelection() {` | `pages/BookshelfPage.ets:787` clearSelection | — | ✓ 一致；断言：静态 |
| I-10 | selectAllVisible | `BookshelfViewModel.kt:1012` `fun selectAllVisible() {` | `pages/BookshelfPage.ets:784/816` selectAllVisible | — | ✓ 只看 getVisibleBooks，与上游同；断言：静态 |
| I-11 | invertVisibleSelection | `BookshelfViewModel.kt:1016` `fun invertVisibleSelection() {` | `pages/BookshelfPage.ets:791/823` invertVisibleSelection | — | ✓ 只翻可见那批，与上游同；断言：静态 |
| I-12 | toggleBookSelection | `BookshelfViewModel.kt:1021` `fun toggleBookSelection(bookUrl: String) {` | `pages/BookshelfPage.ets:801` toggleBookSelection | — | ✓ 一致；断言：静态 |
| I-13 | setInFolderRoot | `BookshelfViewModel.kt:1029` `fun setInFolderRoot(isInFolderRoot: Boolean) {` | `pages/BookshelfPage.ets:1118` backToFolderRoot + folderViewGroup | — | ✓ 一致；断言：静态 |
| I-14 | moveBooksToGroup | `BookshelfViewModel.kt:1050` `fun moveBooksToGroup(bookUrls: Set<String>, groupId: Long) {` | `data/BookRepository.ets:1754` setBooksGroup（pages/Index.ets:8701 调用） | — | ✓ 换名实现：setBooksGroup 内部 maskFromNames 加法算 group mask；断言：静态：group mask 往返 |
| I-15 | saveBookOrder | `BookshelfViewModel.kt:1059` `fun saveBookOrder(reorderedBooks: List<BookUiItem>) {` | `data/BookRepository.ets:1794` saveBookOrder（Index.ets:8751 调用） | — | ✓ 公式逐字一致：desc ? maxOrder-index : index+1；断言：静态：3 case 手算 |

### I、书架主 ViewModel 动作（16–30：缓存 / 删除 / 排序落库 / 导入导出）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-16 | downloadBooks | `BookshelfViewModel.kt:1077` `fun downloadBooks(bookUrls: Set<String>, downloadAllChapters: Boolean = false) {` | `pages/BookshelfPage.ets:2469` + `pages/Index.ets:10365` downloadBooks | — | ✓ 批量缓存入队，一致；断言：静态 |
| I-17 | deleteBooks | `data/BookRepository.ets:1853` deleteBooks + `:1904` deleteBook + `bookSource/BookSourceCallback.ets:79` callBackBook | `data/BookRepository.ets:1770` deleteBooks（Index.ets:8720 调用） | — | ✓ 已对齐上游 `DeleteBooksUseCase.execute`（:13-26）：非本地书先跑书源 `delBookShelf` 回调（`bookSourceCallbackGateway.onDeleteFromShelf`），再删章节与书目（同一事务内连带清知识库五表），`deleteSource` 对应 `localBookGateway.deleteBook(bookUrl, deleteOriginal)`；选中集合的幽灵 url 清理在页面 `onDeleteBooks` 之后走 `clearSelection`；断言：静态 |
| I-18 | refreshBooks | `BookshelfViewModel.kt:1111` `fun refreshBooks(books: List<BookUiItem>) {` | `pages/Index.ets:7981` refreshBooks + `data/TocRefreshUseCase.ets:38` | — | ✓ limit 分支与上游一致；断言：静态 |
| I-19 | startDraggingBooks | `BookshelfViewModel.kt:1119` `fun startDraggingBooks(books: List<BookUiItem>) {` | `pages/BookshelfPage.ets:2859` Grid.onMove | — | ✓ 一致；断言：静态 |
| I-20 | moveDraggingBook | `BookshelfViewModel.kt:1123` `fun moveDraggingBook(fromIndex: Int, toIndex: Int, fallbackBooks: List<BookUiItem>) {` | `pages/BookshelfPage.ets:2859` moveBook(from,to) | — | ✓ 一致；断言：静态 |
| I-21 | finishDraggingBooks | `BookshelfViewModel.kt:1132` `fun finishDraggingBooks() {` | `data/BookRepository.ets:1794` saveBookOrder（拖拽结束落库） | — | ✓ 一致；断言：静态 |
| I-22 | gotoTop | `pages/BookshelfPage.ets:262` `@Prop @Watch('onScrollToTopRequest') scrollToTopRequest` + `:534` onScrollToTopRequest + `pages/Index.ets:840` bookshelfScrollToTopRequest | 全仓无 gotoTop/scrollToTop；`pages/BookshelfPage.ets` 有 `bookshelfScroller`（可 scrollTo） | — | ✓ 已补「回到顶部」：底栏重复点「书架」→ Index 计数 ++（`Index.ets:11834`）→ 页面 @Watch 收数后 `scroller.scrollToIndex(0, true)`（上游 `BookshelfScreen.kt:469-482` animateScrollToItem(0)）；断言：静态 |
| I-23 | upAllBookToc | `BookshelfViewModel.kt:1158` `fun upAllBookToc() {` | `data/BookRepository.ets:3059` refreshToc + `data/TocRefreshUseCase.ets:38` upToc | — | ✓ 换名实现；断言：静态 |
| I-24 | upToc | `BookshelfViewModel.kt:1164` `fun upToc(books: List<BookUiItem>) {` | `data/TocRefreshUseCase.ets:38` upToc | — | ✓ 一致；断言：静态 |
| I-25 | addBookByUrl | `data/AddBookByUrlUseCase.ets:139` execute + `pages/BookshelfPage.ets` AddUrlDialogSheet/submitAddUrl | `pages/Index.ets:8512` addBooks + `pages/BookshelfPage.ets:2368` importBook | — | ✓ 已逐条对齐上游 `AddBookUseCase.execute`（:19-79）：baseUrl 匹配源 → bookUrlPattern 兜底 → getBookInfo → 同书名作者 migrateTo 合并否则 order = getMinOrder()-1 新建；进度文案「添加中… (n)」、成功「添加成功」、失败「添加网址失败」；断言：静态 |
| I-26 | exportToUri | `data/BookshelfListTransfer.ets:39` exportList + `pages/BookshelfPage.ets:3960` exportBookList | `data/BookshelfListTransfer.ets:39` exportList + `pages/BookshelfPage.ets:2355` | — | ✓ 换名实现；成功/失败 toast 已对齐上游 `exportToUri`（`BookshelfViewModel.kt:1358/1360`「导出成功」/「导出失败\n${message}」）；断言：静态 |
| I-27 | uploadBookshelf | `lib/DirectLinkUpload.ets:167` DirectLinkUpload.upload + `pages/BookshelfPage.ets:3990` uploadBookList | `lib/WebDavSync.ets:129` uploadBook + `pages/BookshelfPage.ets:2416` | — | ✓ 已按上游 `uploadRepository.upload` 走直链上传（`DirectLinkUpload.upLoad`），成功后弹「上传成功」+ 可复制链接（`BookshelfScreen.kt:357-370`），失败「上传失败: ...」；断言：静态 |
| I-28 | exportBookshelf | `data/BookshelfListTransfer.ets:23` toJson + `:39` exportList + `pages/BookshelfPage.ets:3990` uploadBookList | `data/BookshelfListTransfer.ets:23` toJson/:39 exportList | — | ✓ 一致；空列表按上游 `exportBookshelf` 抛「书籍不能为空」（`BookshelfViewModel.kt:1385`）；断言：静态 |
| I-29 | importBookshelf(str) | `data/BookshelfListTransfer.ets:61` selectAndParse/`:94` entriesOf + `bookSource/PreciseSearchCoordinator.ets:120` searchMany + `pages/BookshelfPage.ets:4058` applyImportedEntries | `data/BookshelfListTransfer.ets:61` selectAndParse/:94 toBooks + `pages/BookshelfPage.ets:2372` | — | ✓ 已对齐上游 `ImportBookshelfUseCase.importByJson`：条目按全部启用源精确搜索（`WebBook.preciseSearchAwait` 等价）补全成在线书再入库，判重口径 `name+author` 与上游 `bookRepository.getBook(name, author) != null` 一致，搜不到聚合提示「没有搜索到<name author>」；`groupId > 0` 对应本地把当前筛选分组名写进 `groupNames`；断言：静态 |
| I-30 | importBookshelf(uri) | `data/BookshelfListTransfer.ets:61` selectAndParse（uri 重载）+ `pages/BookshelfPage.ets:4043` importBookList | 同上（uri 重载走 selectAndParse） | — | ✓ 同 #29；导入面板已按上游 `FilePickerSheet`（`BookshelfScreen.kt:1493-1505`）补成「系统文件选择器」+「输入URL」两条路；断言：静态 |

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、顶栏 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| B、工具栏（排序 / 分组筛选 / 布局 / 更多） | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| C、网格容器与分组页签栏（列数 / 间距 / 滚动 / 页签指示条） | 17 | 11 | 6 | 0 | 0 | 0 | 64.7% |
| D、空态 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| E、选择态（进入 / 底栏 / 全选反选） | 12 | 12 | 0 | 0 | 0 | 0 | 100.0% |
| F、下拉刷新与滚动折叠 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| G、顶栏编辑态动作与更多菜单（第 3 轮遗漏扫描新增） | 21 | 21 | 0 | 0 | 0 | 0 | 100.0% |
| H、浮层与对话框（第 3 轮遗漏扫描新增，上游 11 个 Overlay） | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **95** | **89** | **6** | **0** | **0** | **0** | **93.7%** |
| I、书架主 ViewModel 动作（1–15：切组 / 搜索 / 选择态 / 移动 / 排序） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| I、书架主 ViewModel 动作（16–30：缓存 / 删除 / 排序落库 / 导入导出） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| **后端小计** | **30** | **30** | **0** | **0** | **0** | **0** | **100.0%** |
| **合计** | **125** | **119** | **6** | **0** | **0** | **0** | **95.2%** |

三类形态：遗漏 **1** / 自造 **1** / 偏差 **4** / 待确认 **0**

进 2.4 闸门：**6** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `bookshelf/property-diff-shelf.md`（本表前身） | 228 | 前端 8 区域 89 行全量保留为本表第二节 | 原「H 收尾」H.1–H.5 移入 5.2 |
| `bookshelf/action-diff-backend.md` | 182 | 第二、三节 30 条（原 A-1–A-30）→ 本表第三节 I-1–I-30 | 第四、五节 B-1–B-29 为详情页后端，已由 `book-info/property-diff-bookinfo.md` 收录；第六、七节与 H 收尾为过程记录 |
| `bookshelf/bookshelf-ui-impl-prompt.md` | 958 | 任务书，未落项不转行 | 原文保留 |
| `bookshelf/bookshelf-evidence-prompt.md` | 411 | 取证底稿，本表未从它新增行 | 原文保留为来源材料 |
| `bookshelf/bookshelf-layout-acceptance.md` | 234 | 布局验收记录，本表未从它新增行 | 原文保留 |
| `bookshelf/property-diff-card.md` | 209 | 独立成册（书籍卡片页） | 不并入本表 |
| `bookshelf/README.md` | 33 | 目录说明 | — |

### 5.2 沿革：原表收口与复查记录（原文照录）

以下为原表「H、收尾」H.1–H.5 全文照录（原表 89 行口径，未按合并后的 125 行更新；合并后现算见第四节）。

#### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、顶栏 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| 三、工具栏（排序 / 分组筛选 / 布局 / 更多） | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 四、网格容器（列数 / 间距 / 滚动） | 11 | 10 | 0 | 1 | 0 | 0 | 90.9% |
| 五、空态 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 六、选择态（进入 / 底栏 / 全选反选） | 12 | 12 | 0 | 0 | 0 | 0 | 100.0% |
| 七、下拉刷新与滚动折叠 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 八、顶栏编辑态动作与更多菜单（第 3 轮遗漏扫描新增） | 21 | 21 | 0 | 0 | 0 | 0 | 100.0% |
| 九、浮层与对话框（第 3 轮遗漏扫描新增，上游 11 个 Overlay） | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **89** | **88** | **0** | **1** | **0** | **0** | **98.9%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**

进 2.4 闸门：**1** 行（= ⚠ + ⚠* + ❓ + 🚫）

#### H.2 结构性结论

本表共 **89** 行属性：一致 **88**、真差距 **0**、轻微 **1**，一致率 **98.9%**；进 2.4 闸门 **1** 行。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**。原来的 3 条遗漏（H-6 网址导入、E-12 分组下拉勾选、G-19 分组展开按钮）已全部补实现；2 条自造（空态表情轮换、更多菜单「下载全部」）已删除；29 条偏差已逐条对齐。

仅剩 1 条闸门行：**四、网格容器** 的 C-11 分组 tab 行水平内边距——上游 `.adaptiveHorizontalPaddingTab()` 为 start 0 / end 16，本地取 start 8 / end 16 以便与顶栏标题 16dp 视觉对齐；1vp 级别的起点差异、可感知度低，属有意保留的设计取舍。

一致率最低的区域：**四、网格容器（列数 / 间距 / 滚动）** 90.9%（10/11），其余七个区域均 100%。

#### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

#### H.4 复查记录

- 复查日期：2026-11-22
- 修正处数：0
- 第 3 轮遗漏扫描新增：G 区 19 行（顶栏编辑态 6 动作 + 更多菜单 12 项 + 加载对话框）、H 区 11 行（11 个 Overlay 逐一核对）；第 4 轮新增：E 区 4 行（底栏关闭按钮/双计数/组名chip/分组下拉）、H 区 1 行（私密分组锁定页）。累计新增 35 行。
- 逐条：上游 `BookshelfScreen.kt:229-348/:930-1009/:1329-1400/:1647-1786` 逐段读过，本地 `BookshelfPage.ets:1733-1754/:2460-2499/:2580-2934` 逐段读过；折叠阈值常量查证 `grep -rn 'HEADER_COLLAPSE_THRESHOLD' entry/src/main/ets` → 本地书架页无命中、19 个其它页面已用常量，确认批 1 的 ⚠ 成立。所有行号写入前现取并回读，无需修正。
- **2026-11-24 实现完成**（对应 34 条待实现项全部落地）：
  * 顶栏/骨架：A-3 加载中标题、A-4 副标题三分支、A-7 编辑态取消图标、B-1 搜索双语义标签、B-4 排序确认在配置面板（上游顶栏无排序入口）。
  * 网格：C-2 间距按布局模式取 8/0、C-3 水平内边距 12、C-5 列表卡垂直内边距 4、C-7 预加载条数（列表 10 / 网格 columns×5 上限 24）、C-11 有意保留 start 8。
  * 空态：D-2/D-4/D-5 删表情轮换与第三分支，改上游两态文案、D-7 bottom 120。
  * 选择态：E-9 底栏关闭图标（删「完成」文字）、E-10 双计数、E-11 组名 chip、E-12 分组下拉勾选标记。
  * 折叠：F-4/F-5 改用 `HEADER_COLLAPSE_THRESHOLD`(70) / `HEADER_EXPAND_THRESHOLD`(24) 双向滞回。
  * 编辑态动作：G-1~G-6 六动作全部移到顶栏（全选/反选/下载/移入分组/设为私密/删除选中），底栏只留关闭+计数+组名；G-18 删自造「下载全部」；G-19 确认 `showBookshelfTabMenu` 已消费；G-20 搜索 enterKey=Search + onSubmit；G-21 加载遮罩确认与上游 Dialog 形态等效。
  * 浮层：H-5 分组多选 Sheet（`MoveGroupSheetContent`，多选 + 新建 + 编辑）、H-6 网址导入（新建 `data/AddBookByUrlUseCase.ets`，逐行对齐上游 `AddBookUseCase.kt`）、H-10 批量下载二次确认、H-13 生物识别解锁（`canUseBiometricShortcut` + `authenticateBiometric` + `completeUnlock` 复用）。
  * 构建验证：本表改动共 9 次 `scripts/build-hap.sh` 全部 BUILD SUCCESSFUL（22s552ms / 22s630ms / 13s886ms / 21s155ms / 20s899ms / 20s808ms / 23s16ms / 22s694ms / 20s682ms）。
  * 实现痕迹复核：`tmp/_t1_audit2.py` 逐条比对 30 项实现特征 + 4 项应删除特征，**不合格 0**。
  * 改动文件：`entry/src/main/ets/pages/BookshelfPage.ets`（纯 LF，3470 行）、新建 `entry/src/main/ets/data/AddBookByUrlUseCase.ets`、`entry/src/main/ets/pages/Index.ets`（H-5 挂载）、`entry/src/main/ets/data/BookRepository.ets`（`setBooksGroups`）。
- 说明：D 区「表情/插图」为本地自造、上游 EmptyMessage 无；按任务书「上游没有的不要有」标 ⚠ 但本批按最小改动原则（删除会改变可点空态），在报告里挂号并给删除建议，是否删由后续决定。

- **属性层第 2 轮排查补录（2026-11-23）**：① H 区补「生物识别快捷解锁」⚠（上游 `BookshelfViewModel.kt:865` + `BookshelfScreen.kt:261-278` 优先系统指纹/人脸、失败回退密码面板；本地 `BookshelfPage.ets:1009-1020` 无此分支、0 命中）。② 空态内边距行号更新 `:2934`→`:2997`（结论「104 改 120」不变）。③ `raisedBottomInset()`（`:1790`，:2929/:2704 消费，120/8 动态）经核实已实现，与上游 `:999/:1769` 一致，无需补。
- **并发改动备注（第二轮复查发现）**：阶段 A 出表期间另一会话改写了 `entry/src/main/ets/pages/BookshelfPage.ets`（3009→3046 行）与 `entry/src/main/ets/components/BookCover.ets`（406→420 行），本表对这两份文件的本地行号是出表时现取值，现已漂移。阶段 B 每批开工前必须对该文件重新 `grep`/`read` 现取行号再动代码（任务书第 5 节）。本次复查只核行号越界（0 处），未逐行回填漂移值，原因：并发会话仍在同一工作区活动。
- 待确认核实（2026-11-23）：AddUrlDialog 条原❓已核实——本地 BookshelfPage.ets:2476-2477 落「网址导入尚未迁移」占位、无输入框、全项目 addBookByUrl 0 命中，定为 ⚠。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。

- **分组页签栏指示条专项复查（2026-12-04）**：C 区新增 C-12..C-17 六行（形态 偏差 4 / 自造 1 / 遗漏 1，结论全 ⚠），C 区 11 行 → 17 行；前端 89 → 95、后端仍 30、合计 119 → 125，合计一致率 100.0% → 95.2%。复查口径：上游读 `ui/widget/components/tabRow/AppTabRow.kt`（95 行全文）与 `BookshelfScreen.kt:783-834` 页签段；M3 读仓库内副本 `tmp/refs/material3/commonMain/androidx/compose/material3/`（`TabRow.kt` 1426 行 / `Tab.kt` 442 行 / `MotionScheme.kt` 287 行 / `tokens/PrimaryNavigationTabTokens.kt` 101 行 / `tokens/ExpressiveMotionTokens.kt` 34 行）；本地读 `pages/BookshelfPage.ets:4401-4438` 与 `:4966-4997`。
  - 六条一句话：①指示条没有位移，是相邻两片底边各自淡入淡出；②高 2vp 直角 vs 上游 3dp、圆角 3dp；③本地自加 `minWidth: 72`，上游 `AppTabRow.kt:41-46` 传的是 `minTabWidth = 0.dp`；④页签盒高约 34vp vs 上游 48dp；⑤没有「左右拖内容区换分组」这层（书架页 `Swiper` 0 命中，分组栏 `Scroll()` 未绑 Scroller，`:464` 的 `bookshelfScroller` 只给 `:4541 Grid` 用）；⑥未选中页签字重 Normal，上游选中未选中同为 Medium。
  - `ShelfFilter` 的 `:4987-4989` 注释断言「material3 的 Tab 在可滚动 TabRow 里有 ScrollableTabMinWidth = 72.dp 的下限」——`TabRow.kt` 全文件搜 `72` 与 `ScrollableTabMinWidth` 均 0 命中，72 只出现在 `Tab.kt:419-420 LargeTabHeight get() = 72.dp`（含图标页签的高度），该注释不成立，已记入 C-14。
- **基线表行数已漂移（2026-12-04 实测）**：`pages/BookshelfPage.ets` 3119 → **5172** 行（顶层 struct 4 个、`@Component` 6 处）；`components/BookCover.ets` 428 → **681**；`components/BookGroupCard.ets` 145 → **314**；`data/BookGroupRepository.ets` 562 → **527**；`data/BookshelfLayoutRepository.ets` 433 不变；上游 `BookItem.kt` 1069 → **1090**。基线表 `:35` 的历史基线号 `b962c43` 保留不改，行数漂移以本行为准。
- **`data/BookshelfRepository.ets` 全仓不存在**（`git log --oneline -- <该路径>` 无输出 ⇒ 从未被跟踪，不是被删）；实际承载书架读取的是 `data/BookRepository.ets`（4101 行）。表头 `:4` 与基线表 `:34` 的引用已按此改正。
- **本轮没做**：没有上机量取页签盒高（34vp 由 `:4986` 上下各 7 + 字号 14 推算）；没有实现任何一处差距，只入表；组件表（`COMPONENT-CATALOG-UI.md`）尚未收录 `AppTabRow` / `PlayerCardTabRow` 这两个页签组件，另开一轮补。

#### H.5 没做的事

- 本表只做对照，不含实现。差异的修复在阶段 B（批 1-5）与阶段 C（批 6）进行。
- 行号会随并发改动漂移，开工前须再现取。
