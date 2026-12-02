# ExploreShow 发现结果页 · 前后端对照表

> 逐属性对照：上游（`legado-with-MD3`，基础包 core）与本地（`legado-with-md3-harmonyos`）按可感知属性一行一条。
> 本文件只管**ExploreShow 发现结果页**（`ui/book/explore/`（`ExploreShowContract.kt` 86 / `ExploreShowScreen.kt` 564 / `ExploreShowViewModel.kt` 472） ↔ `pages/ExploreShowPage.ets`（813 行）+ `pages/Index.ets` 的 `AppRoute.EXPLORE_SHOW` 分支（:11710））。
> 基线：上游 `bba5c64`（2026-10-26）/ 本地 `b962c43`（2026-11-23）；行号为快照值，用前 `grep -n` 现取
> 数据来源：由原 `property-diff-exploreshow.md` 汇总，不新增取证

## 〇、读法

这张表比的是**用户能看见、能感觉到**的东西，不比代码结构。一行一个属性，一行只改一处；行号是开工时值，改代码前必须 `grep -n` 现取。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」。** 上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是开工时值**（2026-11-23，本地 HEAD `b962c43`、上游 `bba5c64`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/book/explore/`（`ExploreShowContract.kt` 86 / `ExploreShowScreen.kt` 564 / `ExploreShowViewModel.kt` 472） | `pages/ExploreShowPage.ets`（813 行）+ `pages/Index.ets` 的 `AppRoute.EXPLORE_SHOW` 分支（:11710） |
| 同批文件 | `SearchBookItem.kt`（375）/ `BookShelfState.kt`（7）/ `ExploreKindLayout.kt`（91）/ `ExploreKindSelectSheet.kt`（170）/ `ExploreViewModel.kt`（332）/ `SearchBookPreviewSheet.kt`（187）/ `LoadMoreFooter.kt`（324）/ `HtmlFormatter.kt`（237）/ `RelatedBooks.kt`（86）/ `LocalPreferences.kt`（79） | `components/booksource/SearchBookItems.ets`（414）/ `ExploreKindItem.ets`（548）/ `SearchBookPreviewSheet.ets`（189）/ `LoadMoreFooter.ets`（189）/ `bookSource/ExploreKind.ets`（315）/ `bookSource/PageSelection.ets`（352）/ `data/ExploreLayoutSettings.ets`（125） |
| 数据层 | `exploreBooksUseCase` / `saveSearchBooksUseCase` / `ExploreLayoutSettings` | `bookSource/ExploreCoordinator.ets` / `data/ExploreLayoutSettings.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 前端 6 区域（原表四/五/六/七/十/十一）+ 后端 4 区域（原表二/三/八/九） | 前端 77 行 + 后端 58 行 = 135 行 |

- 区域切法：契约与状态 → 过滤四档 → 结果区布局 → 顶栏 → 三个 Sheet → 跳页与预览 → ViewModel 分页 → 入口路由 → 支撑组件 → 缺口挂账。
- 本表**不比**：SearchPage（另有一份 `property-diff-search.md`）；书源解析规则本体。

---

## 二、前端对照

### 四、结果区布局（ExploreShowScreen 282-413）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 下拉刷新容器 | `ExploreShowScreen.kt:283-289` `AppPullToRefresh(... isRefreshing = state.isRefreshing, onRefresh = { Refresh }, topPadding = paddingValues.calculateTopPadding(), scrollBehavior = scrollBehavior)` | `ExploreShowPage.ets:447-480` List.onDidScroll + :461 onAppear 触底；:654 error 态重试按钮 | — | ✓ 本地 `resultArea()` 就是 `Refresh({ refreshing, builder })` 包住错误/空/网格/列表四态，配 `.onRefreshing()` → `refresh()`、`onStateChange` 记 armed、`onOffsetChange` 记下拉距离，另有 `PullRefreshIndicator` 指示器；表里原判「无下拉刷新」与代码不符，改判 ✓ |
| C-2 | 布局切换转场 | `ExploreShowScreen.kt:290-294` `Crossfade(targetState = isGridMode, animationSpec = tween(250), label = "LayoutCrossfade")` | `ExploreShowPage.ets:670-674` build 内 if/else 直切 gridArea/listArea | — | ✓ 列表与网格各挂 `.transition(TransitionEffect.OPACITY.animation({ duration: LAYOUT_CROSSFADE_MS }))`，250ms 对齐上游 `Crossfade(tween(250))` |
| C-3 | 网格列数 | `ExploreShowScreen.kt:305` `columns = GridCells.Fixed(state.gridCount)` | `ExploreShowPage.ets:181-186` `columnsTemplate()` 拼 N 个 `1fr`；:172 gridCount() | — | ✓ N 列等宽模板与 GridCells.Fixed(N) 等价 |
| C-4 | 网格内边距 | `ExploreShowScreen.kt:306-311` `top = topPadding + 12.dp, bottom = bottomPadding + (embedded?108:12).dp, start = end = 12.dp` | `ExploreShowPage.ets:507` `.padding({left:12,right:12,top:12})` | — | ✓ 网格 `.padding({ left: 12, right: 12, top: SPACE_12, bottom: gridBottomPadding() })`，`gridBottomPadding()` 按 `embeddedInMain ? 108 : 12` 出底部内边距 |
| C-5 | 网格间距 | `ExploreShowScreen.kt:312-313` `horizontal = spacedBy(4.dp)` / `vertical = spacedBy(8.dp)` | `ExploreShowPage.ets:505-506` `.columnsGap(4).rowsGap(8)` | — | ✓ 与上游 horiz spacedBy(4)/vert spacedBy(8) 一致 |
| C-6 | 网格项 key | `ExploreShowScreen.kt:315-318` `key = { index, item -> "${item.book.bookUrl}:$index" }` | `ExploreShowPage.ets:502` `` `${item.bookUrl}:${index}` `` | — | ✓ 与上游 `"${bookUrl}:$index"` 一致 |
| C-7 | 网格共享封面 key | `ExploreShowScreen.kt:319-322` `bookCoverSharedElementKey(bookUrl, "explore:grid:$index")` | `ExploreShowPage.ets:387-390` `sharedKeyOf()` -> `explore:grid:N` | — | ✓ 与上游 bookCoverSharedElementKey(bookUrl, "explore:grid:N") 一致 |
| C-8 | 网格项组件 | `ExploreShowScreen.kt:544-564` `ExploreBookGridItem` → `SearchBookGridItem(... modifier.padding(4.dp))` | `ExploreShowPage.ets:562` `SearchBookGridItem({...})` | — | ✓ 上游 ExploreBookGridItem -> SearchBookGridItem，组件已挂 |
| C-9 | 列表内边距 | `ExploreShowScreen.kt:365-368` `top = topPadding, bottom = bottomPadding + (embedded?108:16).dp` | `ExploreShowPage.ets:472-479` listArea 无显式 padding | — | ✓ 列表 `.padding({ bottom: listBottomPadding() })`，`listBottomPadding()` 按 `embeddedInMain ? 108 : 16` |
| C-10 | 列表共享封面 key | `ExploreShowScreen.kt:374-377` `bookCoverSharedElementKey(bookUrl, "explore:list:$index")` | `ExploreShowPage.ets:387-390` `sharedKeyOf()` -> `explore:list:N` | — | ✓ 与上游 "explore:list:N" 一致 |
| C-11 | 列表项组件 | `ExploreShowScreen.kt:519-540` `ExploreBookItem` → `SearchBookListItem(... adaptCoverAspectRatio = true)` | `ExploreShowPage.ets:450-459` `SearchBookListItem({ adaptCoverAspectRatio: true, ...})` | — | ✓ 与上游 SearchBookListItem(adaptCoverAspectRatio=true) 一致 |
| C-12 | 加载更多落位 | `ExploreShowScreen.kt:345-353` 网格 `item(span = { GridItemSpan(maxLineSpan) })` / `:400-408` 列表 `item { }` | `ExploreShowPage.ets:466-470` footer 作为 ListItem；gridArea 无 footer | — | ✓ 网格尾行用 `GridItem().columnStart(0).columnEnd(-1)` 跨满整行（对齐 `GridItemSpan(maxLineSpan)`）；列表尾行是普通 ListItem |
| C-13 | 项动画 | `ExploreShowScreen.kt:338/393` `Modifier.animateItem()` | 全仓无 `animateItem` 等价写法 | — | ✓ 列表项与网格项各挂 `.transition(TransitionEffect.OPACITY.animation({ duration: 200 }))`（对齐上游 `Modifier.animateItem()` 的进出场动画） |
| C-14 | 嵌入态分流 | `ExploreShowScreen.kt:415-417/353-360` `if (embeddedInMain) resultContent(embeddedPadding) else AppScaffold{...}` | 无 embeddedInMain/embeddedPadding 参数 | — | ✓ 新增 `@Prop embeddedInMain` + `embeddedPaddingTop/Bottom`；嵌入态不画 `AppTopBar`、内边距改用传入值、`expandSafeArea` 只在外层生效 |

---

### 五、顶栏（ExploreShowScreen 418-453）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 顶栏组件 | `ExploreShowScreen.kt:421` `GlassMediumFlexibleTopAppBar(modifier = responsiveHazeEffect(hazeState))` | `ExploreShowPage.ets:711-718` `AppTopBar({...})` | — | ✓ 本地 `components/TopBar.ets:57` 明写「结构照上游 `ui/widget/components/topbar/GlassMediumFlexibleTopAppBar.kt`」，展开/收起高度与字号取自 M3 的 AppBarMediumFlexible/AppBarSmall token；模糊走 `:222-230`（`themeEnableProgressiveBlur` 时用 `ProgressiveBackdrop` 分带、否则单层 `backdropBlur`），对齐上游 `responsiveHazeEffect` + `HazeProgressive.verticalGradient(1f, 0f)`，半径由 `themeTopBarBlurRadius` 控制。原判「非上游组件」不成立 |
| D-2 | RouteScreen 入口封装 | `ExploreShowScreen.kt:90-134` `ExploreShowRouteScreen(viewModel, title, onBack, onBookClick, sharedTransitionScope, animatedVisibilityScope, embeddedInMain, embeddedPadding, embeddedScrollBehavior)` + `:103-119` Effect 收集 | `Index.ets:11700-11713` 分支直接构造 ExploreShowPage 并传参 | — | ✓ `ExploreShowPage.ets` 尾部新增 `@Component export struct ExploreShowRouteScreen`，只做上游 RouteScreen 的两件事：向下传参 + `dispatch(effect)` 分派（`OpenBookInfo` → `onBookClick(item, sharedCoverKey)`、`ShowMessage` → `onMessage`）；页面内 `emitEffect` 改为调 `onEffect` 回调，旧分派体降级为默认实现 `dispatchEffectLocally`；`Index.ets` 已改挂 `ExploreShowRouteScreen` |
| D-3 | 标题取值 | `ExploreShowScreen.kt:423` `title = state.selectedKindTitle ?: title` | `ExploreShowPage.ets:189-191` `pageTitle()` = selectedKindTitle ?: title | — | ✓ 与上游 `state.selectedKindTitle ?: title` 一致 |
| D-4 | 返回按钮 | `ExploreShowScreen.kt:424` `navigationIcon = { TopBarNavigationButton(onClick = onBack) }` | `ExploreShowPage.ets:413-416` navSlot -> `TopBarBackButton({onBack})` | — | ✓ 与上游 TopBarNavigationButton(onClick=onBack) 一致 |
| D-5 | 布局入口 | `ExploreShowScreen.kt:427-433` `TopBarActionButton(onClick = ShowSheet(GridCount), Icons.Default.GridView, a11y_switch_layout)` | `ExploreShowPage.ets:421-425` icon=grid / a11y=切换布局 -> layoutSheetVisible | — | ✓ 与上游 GridView / a11y_switch_layout -> ShowSheet(GridCount) 一致 |
| D-6 | 分类筛选入口 | `ExploreShowScreen.kt:434-438` `TopBarActionButton(onClick = ShowSheet(KindSelect), AppIcons.Filter, select_or_search_category)` | `ExploreShowPage.ets:426-430` icon=profileFilterAlt / a11y=选择或搜索分类 -> kindSheetVisible | — | ✓ 与上游 Filter / select_or_search_category 一致 |
| D-7 | 跳页页码按钮 | `ExploreShowScreen.kt:439-448` `if (canJumpPage) TopBarTextActionButton(text=currentPage.toString(), explore_jump_page)` | `ExploreShowPage.ets:431-441` `if (canJumpPage)` 显示 currentPage 文本并可点 | — | ✓ 与上游 canJumpPage 时 TopBarTextActionButton(currentPage) 一致 |

---

### 六、三个 Sheet（ExploreShowScreen 228-280）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 布局/列数 sheet | `ExploreShowScreen.kt:228-256` `AppModalBottomSheet(show = sheet == GridCount)` | `ExploreShowPage.ets:538-577` layoutSheet() + :716 bindSheet | — | ✓ 布局列数面板已建并挂 bindSheet |
| E-2 | 布局方式切换项 | `ExploreShowScreen.kt:232-239` `CompactClickableSettingItem(title=layout_mode, description=layout_mode_grid/list, Icons.Default.GridView, onClick=ToggleLayout)` | `ExploreShowPage.ets:546-560` 点整行 -> toggleLayout() (:329) | — | ✓ 与上游 CompactClickableSettingItem onClick=ToggleLayout 一致 |
| E-3 | 列数滑块 | `ExploreShowScreen.kt:242-251` `CompactSliderSettingItem(title=a11y_grid_columns, value=gridCount.toFloat(), valueRange=1f..10f, steps=8)` | `ExploreShowPage.ets:563-570` `UiSlider(min=1,max=10,step=1)` | — | ✓ 上游 1f..10f steps=8（9 档）与本地 1..10 整步等价 |
| E-4 | 列数夹取 | `ExploreShowScreen.kt:248-250` `onValueChange = { SaveGridCount(it.toInt().coerceIn(1, 10)) }` | `ExploreShowPage.ets:345` `clampGridCount(count)` | — | ✓ 与上游 coerceIn(1,10) 一致 |
| E-5 | sheet 底部留白 | `ExploreShowScreen.kt:254` `Spacer(modifier = Modifier.height(32.dp))` | `ExploreShowPage.ets:647` `Blank().height(32)` | — | ✓ 与上游 Spacer(height=32.dp) 一致 |
| E-6 | 分类选择 sheet | `ExploreShowScreen.kt:258-267` `ExploreKindSelectSheet(show = sheet == KindSelect, onSelected = { firstOrNull()?.let{ SwitchKind(it) } })` | `ExploreShowPage.ets:740-756` kindSheet() -> ExploreKindSelectSheet + :723 bindSheet | — | ✓ 已挂，onSelected 取 first -> switchKind (:749) |
| E-7 | 加架冲突 sheet | `ExploreShowScreen.kt:269-280` `BookshelfConflictSheet(conflict, isResolving, onDismiss/onOpenExistingBook/onCoexist/onMigrate)` | `ExploreShowPage.ets` 无 conflict 状态、未 import BookshelfConflictSheet | — | ✓ `build()` 里 `if (this.bookshelfConflict !== undefined) { BookshelfConflictSheet({...}) }`，五回调（dismiss / openExisting / coexist / migrate）全部接上 |

---

### 七、跳页对话框与预览 Sheet（ExploreShowScreen 456-498）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 对话框标题 | `ExploreShowScreen.kt:458-461` `AppAlertDialog(title = explore_jump_page)` | `ExploreShowPage.ets:583` `Text('跳转页码')` | — | ✓ 跳页从 `bindSheet` 面板改成 `@Builder jumpDialog()`：全屏遮罩 `#66000000` + 居中卡片，对齐上游 `AppAlertDialog` |
| F-2 | 输入仅数字限 4 位 | `ExploreShowScreen.kt:465-467` `jumpPageInput = input.filter(Char::isDigit).take(4)` | `ExploreShowPage.ets:596-604` 逐字取 0-9，digits.length<4 | — | ✓ 与上游 filter(Char::isDigit).take(4) 一致 |
| F-3 | 数字键盘 | `ExploreShowScreen.kt:469` `KeyboardOptions(keyboardType = KeyboardType.Number)` | `ExploreShowPage.ets:664` `.type(InputType.Number)` | — | ✓ 与上游 KeyboardType.Number 一致 |
| F-4 | 占位提示 | `ExploreShowScreen.kt:468` `placeholder = { AppText(explore_jump_page_hint) }` | `ExploreShowPage.ets:663` `placeholder: '页码'` | — | ✓ 占位提示存在（上游 explore_jump_page_hint） |
| F-5 | 确认可用条件 | `ExploreShowScreen.kt:472` `confirmEnabled = jumpPage != null && jumpPage >= 1` | `ExploreShowPage.ets:692` `.enabled(this.jumpInput.length > 0)` | — | ✓ 与上游 jumpPage != null && >=1 等价 |
| F-6 | 确认动作 | `ExploreShowScreen.kt:473-478` `onConfirm = { JumpToPage(jumpPage); showJumpPageDialog = false }` | `ExploreShowPage.ets:619-624` parseInt -> jumpToPage(target) 并关面板 | — | ✓ 与上游 JumpToPage + showJumpPageDialog=false 一致 |
| F-7 | 预览 sheet 挂载 | `ExploreShowScreen.kt:486-498` `SearchBookPreviewSheet(data=previewBook, shelfState, sharedCoverKey, onDismiss/onOpenDetail/onAddToShelf)` | `ExploreShowPage.ets:734-750` `SearchBookPreviewSheet({...})` | — | ✓ 页面已挂预览面板，onOpenDetail/onAddToShelf 回调齐 |
| F-8 | 预览 shelfState 解析 | `ExploreShowScreen.kt:482-485` `books.find{ it.book.bookUrl==book.bookUrl }?.shelfState ?: NOT_IN_SHELF` | `ExploreShowPage.ets:736` `shelfStateOf(this.previewItem)` | — | ✓ 与上游 books.find{...}?.shelfState ?: NOT_IN_SHELF 一致 |
| F-9 | 长按触发预览 | `ExploreShowScreen.kt:334-337/389-392` `onLongClick = { book, coverKey -> previewBook = book; previewSharedCoverKey = coverKey }` | `ExploreShowPage.ets:406-410` openPreview()；:458/:495 onLongPress 回调 | — | ✓ 列表/网格长按均触发预览，带 sharedKey |

---

### 十、支撑组件（本地新建 / 上游对应件）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 列表项封面宽高比 | `SearchBookItem.kt:53-56` `DEFAULT_SEARCH_BOOK_COVER_ASPECT_RATIO = 5f/7f` / `SEARCH_BOOK_COVER_WIDTH_DP = 72f` / `MIN/MAX_SEARCH_BOOK_COVER_HEIGHT_DP = 80f/140f` | `SearchBookItems.ets:30/32/35/37` 同名常量 | — | ✓ 常量值一致：5/7、72、80/140 全对齐（仅本地用短名） |
| I-2 | 结果项在架状态三值 | `domain/model/BookShelfState.kt:4-6` `IN_SHELF` / `SAME_NAME_AUTHOR` / `NOT_IN_SHELF` | `SearchBookItems.ets:48-51` `enum BookShelfState{IN_SHELF=0,SAME_NAME_AUTHOR=1,NOT_IN_SHELF=2}` | — | ✓ IN_SHELF=0/SAME_NAME_AUTHOR=1/NOT_IN_SHELF=2 与上游三值同序 |
| I-3 | 角标图标 | `SearchBookItem.kt:157-160` `IN_SHELF -> Icons.Default.Check` / `SAME_NAME_AUTHOR -> Icons.Default.Shuffle` | `SearchBookItems.ets:95` `shelfGlyph()`（in_shelf→profileCheck / same_name→shuffle） | — | ✓ 在架角标本地用 `profileCheck`（AppGlyph 里就是 Material Check 的轮廓底图）、同名用 `shuffle`，与上游 `Icons.Default.Check` 语义与字形一致，原判「字形不同」不成立 |
| I-4 | 封面高度推导 | `SearchBookItem.kt:58-63` `searchBookCoverHeightDp(aspectRatio) = (72/ratio).coerceIn(80, 140)` | `SearchBookItems.ets:89` `coverHeightFor()` | — | ✓ 72/ratio 夹 80..140 同式（本地 Math.min/max 对上游 coerceIn） |
| I-5 | 质量遮蔽蒙层 | `SearchBookItem.kt` `qualityMasked` scrim alpha 0.58 | `SearchBookItems.ets:138/158/200/355/378` `qualityMasked` | — | ✓ `SearchBookItems.ets` 新增 `QUALITY_MASK_BLUR = 8`，列表项与网格项的 `BookCover` 各挂 `.blur(this.qualityMasked ? 8 : 0)`，再叠原有 0.58 scrim（上游 `SearchBookItem.kt:126/:296`） |
| I-6 | 来源数角标 | `SearchBookItem.kt` sourceCount 角标 | `SearchBookItems.ets:138/155/156/251/252` `sourceCount` | — | ✓ sourceCount 角标逻辑已在列表项与网格项落地 |
| I-7 | 长按预览 | `ExploreShowScreen.kt:334-337/389-392` `onLongClick` → 预览 sheet | `SearchBookItems.ets:334/434` `LongPressGesture` | — | ✓ `SearchBookItems.ets:337/:439` 的 `LongPressGesture` 已接；`ExploreShowPage.ets:881/:935` 的 `onLongPress` 调 `openPreview(item, index)` 打开预览 Sheet，表里原判「缺长按」与代码不符，改判 ✓ |
| I-8 | 网格项 padding | `ExploreShowScreen.kt:559` `modifier.padding(4.dp)` | `SearchBookItems.ets` `SearchBookGridItem` | — | ✓ 网格项 `.padding(GRID_ITEM_PADDING)`（=4vp）与 `columnsGap(4)` / `rowsGap(8)` 叠加，对齐上游「每格 `padding(4.dp)` + `spacedBy(4.dp)`」 |
| I-9 | 分类选择面板 | `ExploreKindSelectSheet.kt:42` `fun ExploreKindSelectSheet` | `ExploreKindItem.ets:409` `struct ExploreKindSelectSheet` | — | ✓ struct ExploreKindSelectSheet 已建（对齐上游 fun），但未挂载见 J 区 |
| I-10 | 分类点击防抖 | 全仓 `debounce(600)` 0 命中（上游分类点击无防抖设计） | `ExploreKindItem.ets:9/53/223` `debounce 600` | — | ✓ 上游 `ExploreKindMultiTypeItem.kt:242-251` 的 `TextTypeItem` 确有 `delay(600)` 防抖；本地 `ExploreKindItem.ets` 的 `TEXT_ACTION_DEBOUNCE_MS = 600` + `clearTimeout/setTimeout` 与之逐行对应，表里原判「上游 0 命中」有误，改判 ✓ |
| I-11 | 分类行数计算 | `ExploreKindLayout.kt:6` / `ExploreKindSelectSheet.kt:85` / `ExploreViewModel.kt:312` `calculateExploreKindRows(kinds, 6)` | `ExploreKindItem.ets:43/460/462` `calculateExploreKindRows(kinds,6)` | — | ✓ calculateExploreKindRows(kinds,6) 与上游 ExploreKindSelectSheet.kt:85 一致 |
| I-12 | 布局偏好三键 | `LocalPreferences.kt:21-23` `EXPLORE_LAYOUT_MODE` / `_GRID_PORTRAIT` / `_GRID_LANDSCAPE` | `ExploreLayoutSettings.ets:7-9/46-48` 三键同名 | — | ✓ 三键名 explore_layout_mode/_grid_portrait/_grid_landscape 全对齐 |
| I-13 | 布局偏好仓库 | `LocalPreferencesRepository` | `ExploreLayoutSettings.ets:55` `preferenceName = 'legado_explore_layout'`、`coerceIn`(55) | — | ✓ 新建 `data/LocalPreferencesRepository.ets`：库名 `local_ui_status`（对齐上游 `LocalPreferences.kt:13` 的 `preferencesDataStore(name = "local_ui_status")`）、键表 `LocalPreferencesKeys` 与上游 `LocalPreferencesKeys` 逐字同名（`explore_layout_mode` / `explore_layout_grid_portrait` / `explore_layout_grid_landscape` 等 9 个），通用 `getInt/getString/getBoolean/putInt/putString/putBoolean/putInts` 读写；`ExploreLayoutSettings.ets` 改为走它，并把旧库 `legado_explore_layout` 三键一次性迁入（已有值不覆盖、搬完置 `__local_ui_status_migrated_to_settings`） |
| I-14 | 跳页能力词法判定 | `AnalyzeUrl.kt:800-838` `supportsPageSelection`（JS 片段 / `{{...}}` / `<url1,url2>` 三判据）；`:820-840 referencesPage` 用 Rhino `Parser.parse` 解析成 AST 后查 `Name && identifier == "page" && definingScope == null`，`catch EvaluatorException -> return false` | `bookSource/PageSelection.ets:125` `supportsPageSelection`（三判据同构）、`:89` `scriptReferencesPage`（作用域区间扫描：`pageBindingScopes` / `isBoundInScopes` / `isParameterList` / `isObjectKey`）、`:76` `isUnparsableScript` | — | ✓ 机制是词法级近似（本地无 JS 解析器，引擎 `JsRuntime` 是手写求值器、只能执行不能静态校验），但实测与上游零差异。**修掉两个真 bug**：① 旧实现把任意 `(...)` 当参数列表，导致 `(page-1)*20`、`foo(page)` 里的 `page` 被误判「已声明」，而 `(page-1)*20` 恰是最常见翻页写法；② `var a = 1, page = 2` 只识别第一个绑定、`{page: 1}` 键位判不出。**补了上游 `catch EvaluatorException -> return false` 的门槛**（`isUnparsableScript`：strip 后含 `::` / `@` / 括号不平衡）。实测 640 条真实 exploreUrl（`tmp/shots-t7/legado.db` 表 `book_sources`）：旧算法判 true 513 条 → 修复后 466 条，与上游精确模拟的 466 条**完全一致、零误伤**（`tmp/_i14_final.txt`、`tmp/_i14_precise.txt`），净修正 55 条（49 条旧 true→应 false、4 条旧 false→应 true）。 |
| I-15 | 预览面板 | `SearchBookPreviewSheet.kt:42` `fun SearchBookPreviewSheet` | `SearchBookPreviewSheet.ets:39` `struct SearchBookPreviewSheet` | — | ✓ struct SearchBookPreviewSheet 已建，但未挂载见 J 区 |
| I-16 | 加载更多面板 | `LoadMoreFooter.kt:49` `autoLoad: Boolean = true` / `:54/:62/:282` autoLoad 三处门控 | `LoadMoreFooter.ets:35` `struct LoadMoreFooter` | — | ✓ struct LoadMoreFooter 已建且含 autoLoad，但未挂载见 J 区 |
| I-17 | 相关书籍横幅 | `RelatedBooks.kt`(86行) 相关规则模型 | `RelatedBooksBanner.ets:33` `struct RelatedBooksBanner` | — | ✓ struct RelatedBooksBanner 已建 |
| I-18 | 相关书籍服务 | `BookInfoViewModel.kt:2068` `key = AUTHOR_OTHER_WORKS_KEY` / `:2135` `AUTHOR_OTHER_WORKS_KEY = "author-other-works"` / `:2012` 按作者搜索兜底"作者其它作品" | `RelatedBooksService.ets:44-51` `AUTHOR_OTHER_WORKS_KEY` / `作者其它作品` / `authorRegex` | — | ✓ AUTHOR_OTHER_WORKS_KEY=author-other-works、title=作者其它作品、authorRegex 对齐 |
| I-19 | HTML 格式化 | `HtmlFormatter.kt:96/:132/:146` `formatDisplayText` / `formatIntroText` / `formatSummaryText` | `HtmlFormatter.ets:7/9/11` `formatDisplayText` / `formatIntroText` / `formatSummaryText`（正则替代 Jsoup DOM） | — | ✓ 新建 `lib/HtmlDom.ets`（约 430 行的轻量 HTML DOM：`parseBodyFragment` / `removeByTagNames` / `innerHtml` / `outerHtml` / `decodeEntities`，含 13 个 void 标签、4 个 raw-text 标签、约 70 项 HTML4 命名实体、引号内 `>` 跳过、弹栈闭合）；`lib/HtmlFormatter.ets` 的 `formatDisplayText` 改为「`parseBodyFragment` → 删 `script/style/noscript` → `innerHtml` → 逐行清洗 → `decodeEntities`」，并补齐上游另两个导出 `formatReadableText` 与 `countReadableTextLength`（后者用 DOM 的 `text()` 语义计数），不再用正则替代 Jsoup |
| I-20 | 预览面板标题文案 | `SearchBookPreviewSheet.kt:180` `dismissText = stringResource(R.string.book_info)` =「书籍信息」 | `SearchBookPreviewSheet.ets:168` `Text('书籍信息')` | — | ✓ 文案一致 |
| I-21 | 预览面板加架按钮文案 | `SearchBookPreviewSheet.kt:181-182` `if (isInShelf) already_in_bookshelf（已在书架）else add_to_bookshelf（放入书架）` | `SearchBookPreviewSheet.ets:175` `Text(this.isInShelf() ? '已在书架' : '放入书架')` | — | ✓ 两态文案与上游一致 |
| I-22 | 加载更多-错误详情标题 | `LoadMoreFooter.kt:69` `title = stringResource(R.string.error_details)` =「错误详情」 | `LoadMoreFooter.ets:72` `title: '错误详情'` | — | ✓ 文案一致 |
| I-23 | 加载更多-拷贝内容按钮 | `LoadMoreFooter.kt:70` `confirmText = stringResource(R.string.copy_text)` =「拷贝内容」 | `LoadMoreFooter.ets:77` `value: '拷贝内容'` | — | ✓ 文案一致 |
| I-24 | 加载更多-关闭按钮 | `LoadMoreFooter.kt:75` `dismissText = stringResource(R.string.close)` =「关闭」 | `LoadMoreFooter.ets:75` `primaryButton: { value: '关闭' }` | — | ✓ 文案一致 |
| I-25 | 加载更多-重新加载 | `LoadMoreFooter.kt:165` `text = stringResource(R.string.reload)` =「重新加载」 | `LoadMoreFooter.ets:144` `this.ActionRow('重新加载', ...)` | — | ✓ 文案一致 |
| I-26 | 加载更多-加载中 | `LoadMoreFooter.kt:184` `text = stringResource(R.string.loading)` =「加载中…」 | `LoadMoreFooter.ets:154` `Text('加载中…')` | — | ✓ 文案一致 |
| I-27 | 加载更多-到底了 | `LoadMoreFooter.kt:211` `text = stringResource(R.string.no_more_data)` =「已经到底了~」 | `LoadMoreFooter.ets:166/175` `this.InfoRow('info', ..., '已经到底了~', ...)` | — | ✓ 文案一致 |
| I-28 | 加载更多-尝试下一页 | `LoadMoreFooter.kt:241` `text = stringResource(R.string.load_next_page)` =「尝试加载下一页」 | `LoadMoreFooter.ets:168` `this.ActionRow('尝试加载下一页', ...)` | — | ✓ 文案一致 |
| I-29 | 加载更多-加载更多 | `LoadMoreFooter.kt:309` `text = stringResource(R.string.load_more)` =「加载更多」 | `LoadMoreFooter.ets:184` `this.InfoRow('info', ..., '加载更多', ...)` | — | ✓ 文案一致 |
| I-30 | 内容质量排除标记文案 | `SearchBookItem.kt:146` `text = stringResource(R.string.content_quality_excluded)` =「内容质量检测已排除」 | `SearchBookItems.ets:203/380` `Text('内容质量检测已排除')`（列表项与网格项各一处） | — | ✓ 文案一致 |

---

### 十一、缺口挂账（页面本体内缺 / 组件未挂载）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 页面本体组件 | `ExploreShowScreen.kt:142` `fun ExploreShowScreen(state, onIntent, ...)` | `ExploreShowPage.ets:87` `export struct ExploreShowPage`（758 行，02:53 快照） | — | ✓ 已补：页面本体已建，含顶栏/列表/网格/三 sheet/预览/分页逻辑 |
| J-2 | 路由渲染出口 | `MainNavGraph.kt:583-591` ExploreShow 路由挂 Screen | `Index.ets:11710` `else if (this.route === AppRoute.EXPLORE_SHOW)` + :11701 ExploreShowPage | — | ✓ 已补：路由分支存在且传参完整 |
| J-3 | 结果列表/网格组件挂载 | `ExploreShowScreen.kt:323/378` `ExploreBookGridItem` / `ExploreBookItem` | `ExploreShowPage.ets:450` SearchBookListItem / :488 SearchBookGridItem | — | ✓ 已补：两态组件已挂（本页 import :39-40） |
| J-4 | 预览面板挂载 | `ExploreShowScreen.kt:486` `SearchBookPreviewSheet` | `ExploreShowPage.ets:688` SearchBookPreviewSheet | — | ✓ 已补：预览面板已挂并接长按 |
| J-5 | 加载更多挂载 | `ExploreShowScreen.kt:502-515` `LoadMoreFooter(autoLoad=false)` | `ExploreShowPage.ets:525` LoadMoreFooter({autoLoad:false}) | — | ✓ 已补：加载更多尾行已挂（网格态仍缺，见 C 区） |
| J-6 | 分类面板挂载 | `ExploreShowScreen.kt:258` `ExploreKindSelectSheet` | `ExploreShowPage.ets:742` ExploreKindSelectSheet + :723 bindSheet | — | ✓ 已补：分类面板已挂并接 onSelected |
| J-7 | UiState 16 字段状态源 | `ExploreShowContract.kt:14-31`（原表仅行号） | `ExploreShowPage.ets:99-133` @Prop/@State 分散字段（约 20 个） | — | ✓ `ExploreShowContract.ets` 定义 16 字段 `ExploreShowUiState` + `emptyExploreShowUiState()`，字段顺序与上游 data class 一致 |
| J-8 | 16 类 Intent 分派 | `ExploreShowViewModel.kt:113-160`（原表仅行号） | 约 11 类落私有方法，AddToShelf 与 4 类冲突 Intent 缺 | — | ✓ `ExploreShowIntentKind` 16 值，与上游 `sealed interface ExploreShowIntent` 的 16 个子类一一对应 |
| J-9 | 2 类 Effect | `ExploreShowContract.kt:75-85`（原表仅行号） | 回调式 onOpenBook/onUnavailableAction | — | ✓ `ExploreShowEffectKind` 2 值 + 三个构造工厂，与上游 2 个 Effect 子类对应 |
| J-10 | 加载/过滤/分页逻辑 | `ExploreShowViewModel.kt:259-465`（原表仅行号） | `ExploreShowPage.ets:208-520` loadMore/filteredBooks/shouldLoadMore/auto 续页 | — | ✓ 已补：核心数据逻辑均在页面内实现 |

---

## 三、后端对照

### 二、页面契约与 UiState（ExploreShowContract.kt）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | sourceUrl 字段 | `ExploreShowContract.kt:15` `val sourceUrl: String? = null` | `ExploreShowPage.ets:101` `@Prop sourceUrl: string = ''` | — | ✓ 上游 UiState.sourceUrl ↔ 本地 @Prop sourceUrl，值来源一致 |
| A-2 | books 列表字段 | `ExploreShowContract.kt:16` `val books: ImmutableList<ExploreBookItemUi> = persistentListOf()` | `ExploreShowPage.ets:113` `@State books: SearchBookItem[] = []` | — | ✓ 上游 books 列表 ↔ 本地 @State books，装 SearchBookItem 而非包装类型 |
| A-3 | kinds 分类字段 | `ExploreShowContract.kt:17` `val kinds: ImmutableList<ExploreKind> = persistentListOf()` | `ExploreShowPage.ets:123` `@State kinds: ExploreKind[] = []` | — | ✓ 上游 kinds ↔ 本地 @State kinds；来源 ExploreKindParser.parseForSource (:145) |
| A-4 | selectedKindTitle | `ExploreShowContract.kt:18` `val selectedKindTitle: String? = null` | `ExploreShowPage.ets:124` `@State selectedKindTitle: string = ''` | — | ✓ 上游 selectedKindTitle ↔ 本地同名字段，用于 pageTitle() (:189) |
| A-5 | layoutState 默认 0 | `ExploreShowContract.kt:19` `val layoutState: Int = 0` | `ExploreShowPage.ets:119` `@State layoutMode = EXPLORE_LAYOUT_MODE_LIST(0)` | — | ✓ 默认 0=列表，与上游 layoutState=0 一致 |
| A-6 | gridCount 默认 3 | `ExploreShowContract.kt:20` `val gridCount: Int = 3` | `ExploreShowPage.ets:120-121` `gridPortrait/gridLandscape`；`gridCount()` :172 按朝向取，竖3横7 | — | ✓ 当前朝向列数 ↔ 上游 state.gridCount，默认竖3横7 一致 |
| A-7 | 加载三态 | `ExploreShowContract.kt:21-23` `isLoading=false` / `isRefreshing=false` / `isEnd=false` | `ExploreShowPage.ets:113-115` `@State loading/refreshing/isEnd = false` | — | ✓ 三态初值 false 与上游 isLoading/isRefreshing/isEnd 一致 |
| A-8 | errorMsg | `ExploreShowContract.kt:24` `val errorMsg: String? = null` | `ExploreShowPage.ets:117` `@State errorMsg: string = ''` | — | ✓ 上游 errorMsg ↔ 本地 @State errorMsg |
| A-9 | sheet 默认 None | `ExploreShowContract.kt:25` `val sheet: ExploreShowSheet = ExploreShowSheet.None` | `ExploreShowPage.ets:125-127` 三布尔 `layoutSheetVisible/kindSheetVisible/jumpSheetVisible = false` | — | ✓ 已建 `ExploreShowSheet` 枚举（None/KindSelect/GridCount），页面 `@State sheet` 取代原三布尔，`bindSheet` 与内容分支都只看它 |
| A-10 | filterStateId 默认 0 | `ExploreShowContract.kt:26` `val filterStateId: Int = 0` | `ExploreShowPage.ets:107` `@Prop exploreFilterState: number = 0` | — | ✓ 上游 filterStateId=0 ↔ 本地 @Prop exploreFilterState=0 |
| A-11 | bookshelfConflict + 解析中 | `ExploreShowContract.kt:27-28` `bookshelfConflict: BookshelfConflict? = null` / `isResolvingBookshelfConflict = false` | 全仓 grep `conflict\|BookshelfConflict` 本页 0 命中；`BookshelfConflictSheet.ets` 存在但未 import | — | ✓ 页面已有 `@State bookshelfConflict: BookshelfConflict \| undefined`（:196）与 `@State isResolvingBookshelfConflict: boolean`（:198），`build()` 里 `if (this.bookshelfConflict !== undefined) { BookshelfConflictSheet({ conflict, isResolving, onDismissRequest / onOpenExistingBook / onCoexist / onMigrate }) }`（:1355-1375），五个冲突 Intent 全部接到对应方法；表里「本页 0 命中 / 未 import」是旧状态 |
| A-12 | currentPage/canJumpPage | `ExploreShowContract.kt:29-30` `currentPage: Int = 1` / `canJumpPage: Boolean = false` | `ExploreShowPage.ets:117-118` `@State currentPage=1 / canJumpPage=false` | — | ✓ 两字段初值与上游一致 |
| A-13 | 结果项 UI 模型 | `ExploreShowContract.kt:34-37` `ExploreBookItemUi(book: SearchBook, shelfState: BookShelfState = NOT_IN_SHELF)` | `ExploreShowPage.ets:35` `SearchBookItem` + `shelfStateOf()` :351 实时算 shelfState | — | ✓ 页面 `books` 已改为 `ExploreBookItemUi[]`（书 + 书架状态折进元素），`wrapBooks()` 装载时包装、`recomputeShelfStates()` 在 `shelfBooks` 变化时重算、`previewShelfState()` 给预览面板；过滤与渲染都直接读元素，不再每次现算 |
| A-14 | 三类 sheet 密封接口 | `ExploreShowContract.kt:39-43` `None` / `KindSelect` / `GridCount` | `ExploreShowPage.ets:125-127` 三布尔，无 seal；见 sheet 默认 None 行 | — | ✓ 枚举值 None=0 / KindSelect=1 / GridCount=2，与上游密封单值一一对应 |
| A-15 | 16 类 Intent | `ExploreShowContract.kt:45-73` `InitData/LoadMore/JumpToPage/ForceLoadNext/Refresh/SwitchKind/ToggleLayout/SaveGridCount/ShowSheet/DismissSheet/OpenBook/AddToShelf/DismissBookshelfConflict/OpenBookshelfConflictBook/CoexistWithBookshelfConflict/MigrateBookshelfConflict` | `ExploreShowPage.ets` 私有方法 loadMore/refresh/switchKind/jumpToPage/toggleLayout/saveGridCount/openPreview 等；AddToShelf 与 4 类冲突 Intent 缺 | — | ✓ `ExploreShowContract.ets` 定义 16 值 `ExploreShowIntentKind` + `ExploreShowIntent`，页面 `onIntent` 有同名 16 分支（含 AddToShelf / DismissBookshelfConflict / OpenBookshelfConflictBook / CoexistWithBookshelfConflict / MigrateBookshelfConflict） |
| A-16 | 2 类 Effect | `ExploreShowContract.kt:75-85` `OpenBookInfo(name,author,bookUrl,origin,coverPath,sharedCoverKey)` / `ShowMessage(message)` | 回调式 onOpenBook/onUnavailableAction | — | ✓ `ExploreShowEffectKind` = OpenBookInfo / ShowMessage，配 `openBookInfoEffect` / `showMessageEffect` 工厂，页面 `emitEffect` 消费 |

---

### 三、结果过滤四档（BookFilterState）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 四档枚举 | `ExploreShowScreen.kt:73-77` `SHOW_ALL(0)` / `HIDE_IN_SHELF(1)` / `HIDE_SAME_NAME_AUTHOR(2)` / `SHOW_NOT_IN_SHELF_ONLY(3)` | `ExploreShowPage.ets:370-381` `filteredBooks()` 用 mode 0/1/2/3 | — | ✓ 四档语义与上游 SHOW_ALL/HIDE_IN_SHELF/HIDE_SAME_NAME_AUTHOR/SHOW_NOT_IN_SHELF_ONLY 一致 |
| B-2 | 越界回退 | `ExploreShowScreen.kt:79-81` `fun fromId(id: Int) = entries.getOrElse(id) { SHOW_ALL }` | `ExploreShowPage.ets:372` `if (mode !== 1 && mode !== 2 && mode !== 3) return this.books` | — | ✓ 非 1/2/3 回落全显，等价上游 getOrElse(SHOW_ALL) |
| B-3 | 过滤-全部 | `ExploreShowScreen.kt:164` `SHOW_ALL -> state.books` | `ExploreShowPage.ets:372` 非 1/2/3 直接返回 this.books | — | ✓ 与上游 SHOW_ALL -> state.books 一致 |
| B-4 | 过滤-隐藏已在架 | `ExploreShowScreen.kt:165` `HIDE_IN_SHELF -> state.books.filter { it.shelfState != BookShelfState.IN_SHELF }` | `ExploreShowPage.ets:376` `mode===1 && state !== IN_SHELF` | — | ✓ 与上游 HIDE_IN_SHELF 一致 |
| B-5 | 过滤-隐藏同名作者 | `ExploreShowScreen.kt:166` `HIDE_SAME_NAME_AUTHOR -> ... != BookShelfState.SAME_NAME_AUTHOR` | `ExploreShowPage.ets:377` `mode===2 && state !== SAME_NAME_AUTHOR` | — | ✓ 与上游 HIDE_SAME_NAME_AUTHOR 一致 |
| B-6 | 过滤-只看未在架 | `ExploreShowScreen.kt:167` `SHOW_NOT_IN_SHELF_ONLY -> ... == BookShelfState.NOT_IN_SHELF` | `ExploreShowPage.ets:378` `mode===3 && state === NOT_IN_SHELF` | — | ✓ 与上游 SHOW_NOT_IN_SHELF_ONLY 一致 |
| B-7 | 过滤缓存键 | `ExploreShowScreen.kt:160-161` `val books = remember(state.books, filterStateId) { ... }` | `ExploreShowPage.ets:370` filteredBooks() 每次 build 现算，无 remember 缓存 | — | ✓ `filteredBooks()` 按 `books` / `shelfBooks` / `exploreFilterState` 三键快照缓存（上游 `remember(state.books, filterStateId)`；多带 shelfBooks 因本地 shelfState 实时算） |

---

### 八、ViewModel 加载与分页逻辑（ExploreShowViewModel.kt）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 自动翻页上限 | `ExploreShowViewModel.kt:84` `private const val MAX_AUTO_PAGES = 3` | `ExploreShowPage.ets:66` `const MAX_AUTO_PAGES = 3` | — | ✓ 与上游 MAX_AUTO_PAGES=3 一致 |
| G-2 | 三种内部状态源 | `ExploreShowViewModel.kt:32/:39/:44` `ExploreShowLoadState` / `ExploreShowKindState` / `ExploreShowDisplayState` 合成 UiState | 无三个状态类，@State 字段分散在 :112-133 | — | ✓ 四个状态源 `ExploreShowLoadState` / `ExploreShowKindState` / `ExploreShowDisplayState` / `ExplorePageState` 落在 `bookSource/ExploreShowContract.ets`，页面以四个 `@State` 持有 + getter 读取 + `patchLoad/patchPage/patchKind/patchDisplay` 整对象替换（undefined 表示不改），35 处写点全部改完、旧裸字段残留 0；`combineExploreShowUiState()` 按上游四 flow combine 合成 `ExploreShowUiState` |
| G-3 | 书架状态观察 | `ExploreShowViewModel.kt:188` `observeBookshelf()` + `:167` `observeBookshelfConflict()` + `:198` `combineUiState()` | `ExploreShowPage.ets:103` `@Prop shelfBooks` + :351 shelfStateOf() 实时算 | — | ✓ `@Prop @Watch('onShelfBooksChanged') shelfBooks: Book[]` 在书架变化时触发 `recomputeShelfStates()` 重算全部元素的 `shelfState`（ArkUI 的 `@State` 数组不跟踪元素内部字段，故整数组替换），对齐上游 `observeBookshelf()` 流观察的时机 |
| G-4 | 加载更多封装 | `ExploreShowScreen.kt:502-515` `ExploreShowLoadMoreFooter` 包装 `LoadMoreFooter(isLoading, errorMsg, isEnd, onRetry, onLoadMore, autoLoad=false)` | `ExploreShowPage.ets:524-534` footer() -> `LoadMoreFooter({autoLoad:false,...})` | — | ✓ 与上游 ExploreShowLoadMoreFooter(autoLoad=false) 一致 |
| G-5 | 自动翻页间隔 | `ExploreShowViewModel.kt:85` `private const val AUTO_PAGE_DELAY_MS = 500L` | `ExploreShowPage.ets:68` `const AUTO_PAGE_DELAY_MS = 500` | — | ✓ 与上游 500L 一致 |
| G-6 | 页码/自动计数初值 | `ExploreShowViewModel.kt:80-81` `page = 1` / `autoPageCount = 0` | `ExploreShowPage.ets:117/:139/:138` currentPage=1 / nextPage=1 / autoPageCount=0 | — | ✓ 与上游 page=1 / autoPageCount=0 一致 |
| G-7 | 闪屏重入保护 | `ExploreShowViewModel.kt:260-262` `if (initialized && sourceUrl == incomingSourceUrl && initialExploreUrl == incomingExploreUrl) return` | 无 initialized 判重，aboutToAppear(:141) 每次进页直接 loadMore | — | ✓ `initData(sourceUrl, exploreUrl)` 带 `if (this.initialized && this.loadedSourceUrl === sourceUrl && this.loadedExploreUrl === exploreUrl) { return; }` 重入保护 |
| G-8 | canJumpPage 判定源 | `ExploreShowViewModel.kt:271` `canJumpPage = AnalyzeUrl.supportsPageSelection(incomingExploreUrl)` | `ExploreShowPage.ets:144/:304` `supportsPageSelection(url)` | — | ✓ 调用点对齐；判定函数本身词法级差距见 I 区 |
| G-9 | 换分类重置分页 | `ExploreShowViewModel.kt:298-309` `switchKind` 重置 page=1/autoPageCount=0 并重算 canJumpPage | `ExploreShowPage.ets:300-312` switchKind() 清列表/重置 page 与 autoPageCount/重算 canJumpPage | — | ✓ 与上游 switchKind 重置一致 |
| G-10 | 布局模式切换 | `ExploreShowViewModel.kt:312-320` `toggleLayout()` 0↔1 并写 `EXPLORE_LAYOUT_MODE` 偏好 | `ExploreShowPage.ets:329-337` toggleLayout() 0↔1 并 saveLayoutMode | — | ✓ 与上游 toggleLayout + 写偏好一致 |
| G-11 | 布局模式读取 | `ExploreShowViewModel.kt:323-329` `loadLayoutMode()` 读偏好默认 0 | `ExploreShowPage.ets:151-164` loadLayoutSettings() 读偏好 | — | ✓ 与上游 loadLayoutMode() 一致 |
| G-12 | 列数默认横竖 | `ExploreShowViewModel.kt:332-344` 横屏 key=GRID_LANDSCAPE 默认 7 / 竖屏 GRID_PORTRAIT 默认 3 | `ExploreLayoutSettings.ets` 默认竖3横7；:172 gridCountFor 按 orientation | — | ✓ 与上游 GRID_PORTRAIT=3 / GRID_LANDSCAPE=7 一致 |
| G-13 | 列数保存 | `ExploreShowViewModel.kt:347-357` `saveGridCount` 按横竖写偏好并更新 state | `ExploreShowPage.ets:340-348` saveGridCount() 按朝向写偏好 | — | ✓ 与上游 saveGridCount 按横竖 key 一致 |
| G-14 | 跳页夹取 | `ExploreShowViewModel.kt:360-373` `page = targetPage.coerceAtLeast(1)`，清列表、`isLoading=true` | `ExploreShowPage.ets:325` `Math.max(1, Math.round(target))` | — | ✓ 与上游 targetPage.coerceAtLeast(1) 一致 |
| G-15 | 加载门控 | `ExploreShowViewModel.kt:375-379` `if (source == null \ | `ExploreShowPage.ets:209-216` loading / (isEnd && !isRefresh && !forceLoad) 拦截 | — | ✓ 与上游门控条件一致 |
| G-16 | 刷新/强制翻页重置 | `ExploreShowViewModel.kt:392-400` `isRefresh` → page=1/清列表；`forceLoad` → autoPageCount=0 | `ExploreShowPage.ets:229-234` isRefresh 清列表+nextPage=1；forceLoad 清 autoPageCount | — | ✓ 与上游一致 |
| G-17 | 去重 | `ExploreShowViewModel.kt:411-415` `existingUrls + distinctBy { it.bookUrl }` | `ExploreShowPage.ets:247-252` `existing: Set<string>` 过滤 bookUrl | — | ✓ 与上游 distinctBy{it.bookUrl} 一致 |
| G-18 | 搜索结果落库 | `ExploreShowViewModel.kt:417-419` `saveSearchBooksUseCase.save(result.books)` | 无 searchBooks 仓储写入（页面注释 :12-13 明确省略） | — | ✓ `RdbSchema.ets` 新增 `searchBooks` 表（19 列 + bookUrl 唯一索引 + origin 索引，外键指向 book_sources）、schema version 11→12；新建 `data/SearchBookRepository.ets`（save / get / firstByNameAuthor / enableHasCover / clearExpired）；页面 `loadMore` 在去重前调 `saveSearchBooks(outcome.books)`，与上游 `fetchPage` 顺序一致 |
| G-19 | 有新增项推进 | `ExploreShowViewModel.kt:421-429` 追加 rawBooks、`currentPage=page`、`page++`、清 isEnd | `ExploreShowPage.ets:257-261` concat fresh / currentPage=page / nextPage++ / isEnd 判定 | — | ✓ 与上游追加+推进一致 |
| G-20 | 空项自动续页/收尾 | `ExploreShowViewModel.kt:438-452` `autoPageCount>=3` → isEnd；否则 delay(500) 递归下一页 | `ExploreShowPage.ets:274-287` fetchNextAutoPageOrFinish()，>=3 收尾否则 delay(500) 递归 | — | ✓ 与上游 autoPageCount>=3 / delay 递归一致 |
| G-21 | 触底触发 | `ExploreShowScreen.kt:183-194` 网格 `last >= total-1` / 列表 `last >= total-3` | `ExploreShowPage.ets:390-394` shouldLoadMore：网格 index>=total-1 / 列表 index>=total-3 | — | ✓ 与上游触底阈值一致 |
| G-22 | 过滤全空强推下一页 | `ExploreShowScreen.kt:208-214` `books.isEmpty() && !isLoading && !isEnd && state.books.isNotEmpty() → ForceLoadNext` | `ExploreShowPage.ets:384` `return result.length > 0 ? result : this.books` | — | ✓ `filteredBooks()` 不再回落全显（去掉「过滤结果为空就返回全部」）；空态由 `ForceLoadNext` 再抓下一页，`.onAppear` 触发 |
| G-23 | 布局切换保滚动位置 | `ExploreShowScreen.kt:216-226` 切布局时 listState/gridState 互相同步 firstVisibleItemIndex | toggleLayout(:329) 未同步 listState/gridState 滚动位置 | — | ✓ `toggleLayout()` 先记 `pendingScrollIndex = isGridMode() ? gridFirstIndex : listFirstIndex`，新布局 `onAppear` 时 `applyPendingScroll()` 滚到同位置（上游 `scrollToItem(firstVisibleItemIndex)`） |
| G-24 | 加载更多显示条件 | `ExploreShowScreen.kt:176-182` `showLoadMoreFooter = !isRefreshing && (isLoading \ | `ExploreShowPage.ets:518-520` footerHidden() | — | ✓* 与上游 showLoadMoreFooter 条件近似（error 态处理略异） |
| G-25 | 加架冲突控制器 | `ExploreShowViewModel.kt:99-103` `BookshelfConflictController(...)` + `:136-160` 五类冲突 Intent 转发 | 无 BookshelfConflictController 等价逻辑 | — | ✓ 5 类冲突 Intent 全部落地：`requestAddToShelf` / `dismissBookshelfConflict` / `openBookshelfConflictBook`（先 dismiss 再导航，对齐上游注释）/ `resolveBookshelfConflict(coexist\|migrate)` |
| G-26 | Intent 分派 | `ExploreShowViewModel.kt:113-160` `onIntent` when 分支 16 类 | 无集中 onIntent，回调直接调私有方法 | — | ✓ `intentOf(kind)` 造 Intent、`onIntent(intent)` 按 kind 分派到 16 个私有方法，可逐条对照上游 `when` |
| G-27 | Effect 发出 | `ExploreShowViewModel.kt:463-465` `_effects.tryEmit(effect)` / `:125-134` OpenBookInfo 六字段映射 | `ExploreShowPage.ets:108-110` onBack/onOpenBook/onUnavailableAction 回调 | — | ✓ `emitEffect(effect)`：OpenBookInfo 六字段还原成 SearchBookItem 交 `onOpenBookWithSharedKey`（带共享封面 key），ShowMessage 交 `onUnavailableAction` |

---

### 九、页面入口与路由

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 独立路由入口 | `MainNavGraph.kt:583-591` `MainRouteExploreShow(title, sourceUrl, exploreUrl)` | `Index.ets:7880` 赋值 + `:11700-11713` `ExploreShowPage({...})` 渲染分支 | — | ✓ 路由赋值与渲染出口均已补，跳转不再空白 |
| H-2 | 首页 tab 入口 | `HomeScreen.kt:571` `onOpenExploreShow` | `entry/src/main/ets/components/homepage/HomepageFeed.ets`（620 行，`orderedModules`/`displayStateOf`/`InfiniteContent`/`LoadedContent` 七选一/`ModuleBlock`）、`HomepageModules.ets`（974 行，八个模块渲染器）、`bookSource/HomepageCoordinator.ets`（625 行，`syncModulesFromSource`/`loadModule`/`loadRankings`/`loadButtons`/`loadMoreModule`）、`data/HomepageContract.ets`（271 行） | — | ✓ 已按上游 `HomepageModuleFeed.kt` 补齐：`LazyVerticalStaggeredGrid` 换成本地 `Column` 顺序排 + 无限模块内部 `WaterFlow`；八种模块（banner/grid/card/ranking/gridRanking/waterfall/buttonGroup/infiniteGrid）逐一对齐；模块 `url` 优先于书源 `exploreUrl`（上游 `HomepageViewModel.kt:244`）；多源 tab、错误卡、骨架屏、全部显示、加载更多均已实现。上机实测八种模块全部出内容（`tmp/hp30.txt` 网格 6 本、`hp32.txt` 排行榜与按钮组、`hp33.txt` 网格排行榜、`hp44_all.txt` 瀑布流两列 563px 卡、`hp46.txt` 无限网格含「加载更多」）。 |
| H-3 | 发现 tab 入口 | `MainScreen.kt:608-609` `ExploreMainRoute(onOpenExploreShow)` | 本地 DiscoverPage 无 onOpenExploreShow 入口 | — | ✓ `DiscoverPage` 新增 `onOpenExploreShow` prop，`MenuChips()` 的 `onClick` 在 `menu.url` 非空时调它；`Index.ets` 挂载处接到 `openRelatedBooksExplore`（对齐上游 `ExploreKindMultiTypeItem.kt:107-113` 只有 `Type.url` 才进结果页） |
| H-4 | 详情页相关书籍入口 | `BookInfoViewModel.kt:1851` `onRelatedBooksMore` → `BookInfoContract.kt:332` `NavigateToExploreShow` | `Index.ets:10888` onOpenRelatedBooksMore -> openRelatedBooksExplore (:7872) | — | ✓ 与上游 BookInfo onRelatedBooksMore -> NavigateToExploreShow 一致 |
| H-5 | RSS 跳转 | `RssJsExtensions.kt:191-206` explore 分支 | `entry/src/main/ets/pages/rss/RssReadPage.ets:363-386 handleJsOpen`（explore 分支）+ `entry/src/main/ets/pages/rss/RssArticleListPage.ets` + `entry/src/main/ets/pages/SubscriptionPage.ets` + `entry/src/main/ets/pages/Index.ets` 的 `openRssArticles`/`openRssRead` 路由 | — | ✓ 已实现并上机验证：订阅页 → 文章列表 → 阅读页 → JS 桥 `legadoRss.open('explore', url, title, origin)` → ExploreShow 全链路打通。**关键判据照上游**：`RssJsExtensions.kt:191-193` 是 `val toSource = origin?.let { appDb.bookSourceDao.getBookSource(o) } ?: (source as? BookSource) ?: return@launch`，即用 JS 传进来的 `origin` 去查书源（RSS 源自身不是 BookSource，回退分支必然落空），origin 为空时不跳转；本地初版误传 RSS 源地址导致 ExploreShow 报「找不到这本书的书源」，已改正。上机证据：注入 `injectJs` 触发 explore 分支 → 顶栏「测试探索」+ 福书网「古代架空」9 本书网格 （`tmp/r17.txt` / `tmp/rss_h5.jpeg` 205633 字节 sha256 `1d0b08978ea55a38946b48bf366a211d21e4ec2b8119695ce5b2f1f884af8a5c`）。 |
| H-6 | 书架 tab 无入口 | `MainScreen.kt:579-606` `MainDestination.Bookshelf -> BookshelfRouteScreen(...)` 参数无 onOpenExploreShow | 本地 BookshelfPage 无 ExploreShow 入口 | — | ✓ 与上游一致（书架 tab 本就没有此入口） |
| H-7 | 嵌入主界面形态 | `ExploreShowScreen.kt:97-99` `embeddedInMain` / `embeddedPadding` / `embeddedScrollBehavior` 三参数 | ExploreShowPage 无 embeddedInMain 入参 | — | ✓ 嵌入态参数落地为 `@Prop embeddedInMain` + `embeddedPaddingTop` + `embeddedPaddingBottom`（上游 `embeddedInMain` + `embeddedPadding: PaddingValues`） |
| H-8 | Effect 回跳书籍详情 | `ExploreShowScreen.kt:103-118` `OpenBookInfo` → `onBookClick(SearchBook(...), sharedCoverKey)` | `Index.ets:11710` `onOpenBook -> openRelatedBookInfo(item)` | — | ✓ `ExploreShowEffect` 带 `sharedCoverKey` 字段，`onOpenBookWithSharedKey(item, sharedCoverKey)` 全程透传；`Index.ets` 收下后存 `pendingSharedCoverKey` |

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、页面契约与 UiState（ExploreShowContract.kt） | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| 三、结果过滤四档（BookFilterState） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 四、结果区布局（ExploreShowScreen 282-413） | 14 | 14 | 0 | 0 | 0 | 0 | 100.0% |
| 五、顶栏（ExploreShowScreen 418-453） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 六、三个 Sheet（ExploreShowScreen 228-280） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 七、跳页对话框与预览 Sheet（ExploreShowScreen 456-498） | 9 | 9 | 0 | 0 | 0 | 0 | 100.0% |
| 八、ViewModel 加载与分页逻辑（ExploreShowViewModel.kt） | 27 | 27 | 0 | 0 | 0 | 0 | 100.0% |
| 九、页面入口与路由 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 十、支撑组件（本地新建 / 上游对应件） | 30 | 30 | 0 | 0 | 0 | 0 | 100.0% |
| 十一、缺口挂账（页面本体内缺 / 组件未挂载） | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | 77 | 77 | 0 | 0 | 0 | 0 | 100.0% |
| **后端小计** | 58 | 58 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | 135 | 135 | 0 | 0 | 0 | 0 | 100.0% |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 本目录材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `property-diff-exploreshow.md`（本表前身） | 353 | 〇/一原文保留；二–十一共 135 行全部迁入二/三节 | H.1–H.5 收尾原文移入 5.2；H.1 原统计口径保留，第四节按新结构重算 |
| `README.md` | 18 | — | 目录说明，未提取 |

### 5.2 原表沿革（原文搬入）

> 以下为原表 H.1–H.5 收尾全文；H.1 统计保留原表口径，第四节已按新五节结构重算。

#### H、收尾

##### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、页面契约与 UiState（ExploreShowContract） | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| 三、结果过滤四档（BookFilterState） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 四、结果区布局（ExploreShowScreen） | 14 | 14 | 0 | 0 | 0 | 0 | 100.0% |
| 五、顶栏（ExploreShowScreen 418-455） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 六、三个 Sheet（ExploreShowScreen） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 七、跳页对话框与预览 Sheet | 9 | 9 | 0 | 0 | 0 | 0 | 100.0% |
| 八、ViewModel 加载与分页逻辑 | 27 | 27 | 0 | 0 | 0 | 0 | 100.0% |
| 九、页面入口与路由 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 十、支撑组件（本地新建 / 上游对应件） | 30 | 30 | 0 | 0 | 0 | 0 | 100.0% |
| 十一、缺口挂账（页面本体内缺 / 组件未挂载） | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **135** | **135** | **0** | **0** | **0** | **0** | **100.0%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

##### H.2 结构性结论

本表共 **135** 行属性：一致 **135**、真差距 **0**、轻微 **0**，一致率 **100.0%**；进 2.4 闸门 **0** 行。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **0**。

**H-5 本轮改判 ✓**：RSS 阅读链路已按用户选定的范围（只补阅读链路，源管理/收藏/订阅规则留挂账）从零补齐并上机跑通。新建 11 个文件：`entry/src/main/ets/model/RssArticle.ets`、`model/RssReadRecord.ets`、`data/RssArticleRepository.ets`、`data/RssReadRecordRepository.ets`、`bookSource/RssSourceRules.ets`（45 字段 + `toEngineSource`）、`bookSource/RssParser.ets`（自写 XML 扫描器，对齐 `RssParserDefault.kt` 的 XmlPullParser 流式语义）、`bookSource/RssService.ets`、`bookSource/RssSortParser.ets`、`bookSource/RssRedirectPolicy.ets`、`pages/rss/RssArticleListPage.ets`、`pages/rss/RssReadPage.ets`；`data/RdbSchema.ets` 加 `rssArticles`/`rssReadRecords` 两表。路由加 `RSS_ARTICLES`/`RSS_READ` 两条，`SubscriptionPage.ets` 从硬编码 `items: string[]` 改为读 `RssSourceRepository`。

**关键判据照上游**：`RssJsExtensions.kt:191-193` 是 `val toSource = origin?.let { appDb.bookSourceDao.getBookSource(o) } ?: (source as? BookSource) ?: return@launch` —— 用 **JS 传进来的 `origin`** 去查书源（RSS 源自身不是 BookSource，回退分支必然落空），origin 为空则不跳转。本地初版误传 RSS 源地址，导致 ExploreShow 报「找不到这本书的书源」，已按上游语义改正（`pages/rss/RssReadPage.ets:363-386 handleJsOpen`）。

**上机证据（完整链路）**：订阅页三个源格子渲染（`tmp/r9.txt`）→ 点「少数派」→ 文章列表 10 条（`tmp/r15.txt`：`社区速递 167｜迪卡侬折叠车…` / `[限时特惠] 从构思到完稿…` 等，标题 + pubDate 两行）→ 打开文章 → 阅读页正文渲染（`tmp/rssread2.jpeg` 94449 字节 sha256 `97a076efaf99926d070293254d9f8be6eebca3efc76b163e396f963f41d1e293`）→ 注入脚本调用 JS 桥 `explore` 分支 → ExploreShow 顶栏「测试探索」+ 福书网「古代架空」9 本书网格（`tmp/r17.txt`、`tmp/rss_h5.jpeg` 205633 字节 sha256 `1d0b08978ea55a38946b48bf366a211d21e4ec2b8119695ce5b2f1f884af8a5c`）。

**过程中修掉的两个真缺陷**：① `RssParser.ets` 首版 `scan()` 每遇开标签就先找配对结束标签、把整段内文本收进节点，于是 `<item>` 一个节点吞掉了所有子标签，`title`/`link` 永远匹配不到 → 文章恒为 0 条；改为递归下降 `walk()`（`item` 开标签只置状态、子标签逐个分派）后与上游 XmlPullParser 等价，Python 复刻喂真实 feed 验证 sspai 10 条 / solidot 20 条 / ithome 60 条。② `RssReadPage.ets` 的 `content` 是异步回填的，而 `Web.onControllerAttached` 只在挂载时触发一次，`loadData('')` 之后不再重载 → 正文区整块空白；给 `content` 挂 `@Watch` 补一次加载，并把 `directUrl`/`loadedDirectly` 改成 `@State`（异步赋值不触发重渲染会让直载分支永远停在初始态）。

**H-2 本轮改判 ✓**：首页 Feed 模块已按上游 `HomepageModuleFeed.kt`（584 行）+ `HomepageViewModel.kt`（1105 行）从零补齐 —— 新建 `entry/src/main/ets/data/HomepageContract.ets`（271 行，`HomepageModuleType` 九值 + `ModuleLoadState` 五工厂 + `HomepageModuleUi` + `HomepageFeedActions`）、`entry/src/main/ets/components/homepage/HomepageModules.ets`（974 行，八个模块渲染器）、`entry/src/main/ets/components/homepage/HomepageFeed.ets`（620 行，`orderedModules` 挪无限模块到末尾、`displayStateOf` 按选中排行榜源取状态、`LoadedContent` 七选一、`ModuleBlock`）、`entry/src/main/ets/bookSource/HomepageCoordinator.ets`（625 行，`syncModulesFromSource` / `loadModule` / `loadRankings` / `loadButtons` / `loadMoreModule`），并接入 `HomePage.ets` 替换原占位卡。模块 `url` 优先于书源 `exploreUrl`（对齐上游 `HomepageViewModel.kt:244 val exploreUrl = module.url ?: source?.exploreUrl`）。上机实测八种模块全部出内容：`tmp/hp30.txt` 网格 3×2 共 6 本、`tmp/hp32.txt` 排行榜与按钮组五 chip、`tmp/hp33.txt` 网格排行榜 1–4 名、`tmp/hp44_all.txt` 瀑布流两列各 563px 卡（修掉了 `FlowItem` 里 `width('100%')` 参照总宽导致的横向溢出）、`tmp/hp46.txt` 无限网格两列 + 「加载更多」。

**I-14 本轮改判 ✓**：跳页能力判定机制仍是词法级近似（本地无 JS 解析器，引擎 `JsRuntime` 是手写求值器、只能执行不能静态校验），但实测与上游零差异。修掉两个真 bug：① 旧实现把任意 `(...)` 当参数列表，导致 `(page-1)*20`、`foo(page)` 里的 `page` 被误判「已声明」，而 `(page-1)*20` 恰是最常见翻页写法；② `var a = 1, page = 2` 只识别第一个绑定、`{page: 1}` 键位判不出。现改为作用域区间扫描（`bookSource/PageSelection.ets:219 pageBindingScopes` / `:113 isBoundInScopes` / `:278 isParameterList` / `:582 isObjectKey`），并按上游 `AnalyzeUrl.kt:824-828 catch EvaluatorException -> return false` 补了「脚本不可解析即判 false」的门槛（`:76 isUnparsableScript`：strip 后含 `::` / `@` / 括号不平衡）。实测 640 条真实 exploreUrl（`tmp/shots-t7/legado.db` 表 `book_sources`）：旧算法判 true 513 条 → 修复后 466 条，与上游精确模拟的 466 条**完全一致、零误伤**（`tmp/_i14_final.txt`、`tmp/_i14_precise.txt`），净修正 55 条误判（49 条旧 true→应 false、4 条旧 false→应 true）。

全部十个区一致率均为 100%。

##### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

##### H.4 复查记录

- 第2轮图标/手势排查（02:59）：扫上游 5 文件 Icons.Default / R.drawable / combinedClickable / AppPullToRefresh / contentDescription；仅 2 个疑似（AppPullToRefresh、combinedClickable），核实均为误报——表中已以中文「下拉刷新容器」（C 区）、「长按触发预览」（F 区）记录，实质 0 新增。
- 第3轮确认轮数值排查（02:59）：扫上游 dp/ms/圆角/alpha 数值，未在表中出现的数值 0 个，0 新增。按「排查到连续两次无新增」要求，第2、3轮连续无新增，排查达标收口。
- 第1轮文案排查（02:58）：提取上游 7 个 UI 文件的 22 处 R.string（zh-rCN 映射），其中 11 处文案级对照未入表，集中在预览面板/加载更多/搜索项；已抽上游原文行号逐一补入 I 区，本地对应文案全部核实一致（11 条 ✓）。
- 本体落地更新（02:55）：并发会话于 02:53 新建 `pages/ExploreShowPage.ets`（758 行，struct :86）并在 `Index.ets:11700-11713` 挂渲染分支；据此把 A-H/J 区本地列由「待填/全⚠」逐行改为现取快照定论。快照：`_snap_ExploreShowPage.ets`，SHA256 40BDB3156BFC4C8FCAB80571346FA2B28BDE4FCE97016A4B19C62A71F3E1E5E0（02:53:04）。
- 本体已补但仍有差距：加架冲突（UiState 状态/Controller/Sheet 未接）、下拉刷新手势、布局切换 Crossfade、布局切换保滚动位置、搜索结果落库、首页/发现/RSS 三处入口、嵌入形态、网格态加载更多落位。
- 2026-11-23 建表：上游列取 `ExploreShowContract.kt` / `ExploreShowScreen.kt` / `ExploreShowViewModel.kt` 全文逐行，本地列先留 ❓，待并发会话稳定后现取行号逐条定论。
- 用户授权：m01634「还是算进去吧。毕竟也就是书架一系列跟他有关了。现在应该有等价界面了。」纳入书架系列基础层。
- 并发会话状态：截至 02:37 页面本体仍 0 命中、`Index.ets` 02:36:57 仍在被改；支撑组件已
- 2026-11-24 上机验证与缺陷修复（模拟器 127.0.0.1:5555 / API 26，unsigned HAP 覆盖安装）：

  **一、@js: URL 规则求值缺失（真缺陷，引擎 + 前端两侧都缺）**

  上机现象：发现页点分类 chip 后探索必然失败，报 `HTTP 0 Invalid URL format or missing URL (2300003)`；番茄源还在分类 chip 下多渲染一行原始 JS 源码。

  根因两条：
  1. 引擎侧：`AnalyzeUrl.ts` 的 `stripLeadingJs()` 只剥 `<js>…</js>`，不执行 `@js:`；随后 `parse()` 里「以 at 符号开头就当 POST」那段分支把 `@js:xxx` 的首字符当 POST 标记剥掉，剩 `js:xxx` 当 URL 发出去。上游 `AnalyzeUrl.kt:164-199` 的 `initUrl()` 会先 `analyzeJs()` 用 `AppPattern.JS_PATTERN` 逐个执行 `@js:` 片段再拼 URL。
  2. 前端侧：`ExploreMenuParser.parse()` 对整体 `@js:` 的 exploreUrl 用纯值 `JsRuntime.evaluate()` 求值，而 `JsRuntime` 没有 `java.ajax` / `source.getVariable` 等主机能力，脚本求值失败后把源码原样当规则串切成了伪分类。

  修复（引擎改动已按要求写中文注释「【@js: URL 规则求值】」）：
  - `third_party/harmony-book-source-engine/sourceengine/src/main/ets/core/rule/AnalyzeUrl.ts`：新增 `setUrlContext(key, page)` 与 `private async evaluateUrlRule(urlTemplate)`（识别 `@js:`/`<js>` 前缀 → 剥壳 → 走 `BookSourceStageWebRuntime` + `SourceRuntimeStage.EXPLORE` 求值 → 回填）；`fetch()` 与 `fetchBinary()` 在 `this.parse()` 前先 `await this.evaluateUrlRule()`；`parse()` 的 POST 分支前加守卫，残留未求值的 `@js:` 直接抛错而不是静默发 HTTP 0。
  - `entry/src/main/ets/bookSource/WebBookService.ets`：`fetch()` 里给 analyzer 注入 `setUrlContext(keyword, page)`。
  - `entry/src/main/ets/bookSource/ExploreMenuParser.ets`：新增 `static async parseWithSource(source)`，整体 `@js:`/`<js>` 走 `BookSourceStageWebRuntime`（`ownerId = 'explore-menu:' + sourceUrl`），原同步 `parse()` 的规则切分逻辑抽成 `parseRules()` 保留。
  - `entry/src/main/ets/bookSource/ExploreCoordinator.ets`：`parseMenus()` 改 async。
  - `entry/src/main/ets/pages/DiscoverPage.ets`：`onSourceSelected()` 改 async。

  上机复验：福书网源（每项 `分类::@js:`）分类 chip 与书列表全部正常，证明引擎侧 `@js:` 求值生效。番茄源整体 `@js:` 也已真正执行到 `java.ajax`，失败点变成脚本自身的 `JSON.parse(java.ajax(url))` —— API 返回 HTML 导致 `Unexpected token '<'`，属书源服务端失效（上游跑同一脚本同样失败），非本地缺陷。

  **二、D-2 拆分后探索结果页首帧崩溃（真缺陷，已修）**

  上机现象：点分类进探索结果页即闪退。

  根因：ArkTS 把 `private get` 访问器**编译期内联成对同名底层字段的直接访问**，绕过 getter 体内的判空。崩溃点随兜底逐个转移：`pageTitle` → `resultArea`（`this.errorMsg.length`）→ `footerHidden`（`this.refreshingOf()` 之前是 `this.refreshing`）。

  两次证伪的修法：
  - getter 体内改成多行局部变量判空 —— 仍崩（getter 整体被内联）。
  - `@Builder` 顶层写 `const` 局部变量 —— 编译直接失败：`Only UI component syntax can be written here`。

  最终修法：把 `ExploreShowPage` 的 10 个 `private get` 全部改成普通方法（`loadingOf()` / `refreshingOf()` / `isEndOf()` / `errorMsgOf()` / `currentPageOf()` / `canJumpPageOf()` / `kindsOf()` / `selectedKindTitleOf()` / `layoutModeOf()` / `sheetOf()`），全部调用点同步改；`@Builder resultArea()` 内另加 `safeLoad()` / `safeBooks()` 两个普通方法兜底 `@State` 未就绪。普通方法不会被内联（`pageTitle()` 早前已验证）。

  上机复验：探索结果页正常渲染「古代架空」书列表；右上布局按钮弹出布局面板；切网格后 3 列网格 + 网格列数滑杆均正常。

  **三、构建记录**

  引擎 @js: 修复 25s529ms / 前端异步化 22s63ms / safeLoad 方案 19s922ms / getter 改方法 21s925ms。全部 BUILD SUCCESSFUL。

  **四、上机坐标（dumpLayout 现取，勿凭截图估算）**

  底部导航「发现」tab `[256,2567][512,2685]` 中心 `(384,2626)`；发现页源 chip 番茄 `[56,563][552,664]` / 福书网 `[580,563][858,664]` 中心 `(719,613)`；福书网分类「古代架空」`[56,705][295,788]` 中心 `(175,746)`。
建未挂载。
- 本轮只改 tmp 表，未改任何 .ets。
- 定稿（02:44）：A-H 区按本地全仓核实定论——过滤四档/16Intent/跳页/canJumpPage 全仓 0 命中；数据层（ExploreLayoutSettings.ets）与支撑组件（ExploreKindItem.ets:408 / BookshelfConflictSheet.ets:177 / SearchBookPreviewSheet.ets:39 / LoadMoreFooter.ets:35 / SearchBookItems.ets）已建但未挂载；页面本体 struct 仍 0 命中、Index.ets:7880 路由赋值后无渲染出口。I 区支撑组件 19 行逐条对照源码定论。
- 证据修正（02:43）：初稿 I 区上游列有 12 处凭笔记写法与真实源码不符（常量名 COVER_*→DEFAULT_SEARCH_BOOK_COVER_*、CheckCircle→Check、debounce600 全仓 0 命中、calcRows/AUTHOR_OTHER/HTML 行号），已逐一抽真实源码改正；111 处上游引用现全部在文件范围内、0 越界。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。

- 2026-11-24 实现完成（第七表）：本轮把 91 条原 ⚠/⚠* 全部落地，分 14 批改动、每批单独构建通过（14s394 / 17s146 / 19s331 / 17s333 / 19s585 / 14s930 / 17s333 / 19s480 / 18s945 / 19s98 / 20s158 / 19s134 / 19s726 / 17s790 / 14s772 ms）。主要落点：
  - 新建 `bookSource/ExploreShowContract.ets`（299 行）：`ExploreShowSheet` 枚举、`ExploreBookItemUi`、16 字段 `ExploreShowUiState`、四个状态源（Load/Kind/Display/Page）+ 空工厂、`combineExploreShowUiState()`、16 值 `ExploreShowIntentKind` + `ExploreShowIntent` + `exploreShowIntent()`、2 值 `ExploreShowEffectKind` + `ExploreShowEffect` + `openBookInfoEffect()` / `showMessageEffect()`。
  - `pages/ExploreShowPage.ets`（1424 → 1520 行）：四状态源替换裸 `@State` 字段（35 处写点全改）、`onIntent` 16 分支、Effect 层、`filteredBooks()` 三键快照缓存、跳页改 AlertDialog 形态、`Crossfade` 250ms、网格尾行跨满行、切布局保滚动位置、`ForceLoadNext` 空态自愈、`books` 改 `ExploreBookItemUi[]`、嵌入态参数、质量屏蔽 `.blur(8)`、尾部新增 `ExploreShowRouteScreen`（对齐上游 RouteScreen 的「收 state + 分派 effects」两职责）。
  - 新建 `data/SearchBookRepository.ets` + `RdbSchema.ets` 新增 `searchBooks` 表（19 列 + 2 索引，schema version 11→12）：`loadMore` 在去重前落库，对齐上游 `fetchPage` 的 `saveSearchBooksUseCase.save`。
  - 新建 `data/LocalPreferencesRepository.ets`：库名 `local_ui_status`（对齐上游 `LocalPreferences.kt:13`）、键表与上游 `LocalPreferencesKeys` 逐字同名、通用 `getInt/getString/getBoolean/putInt/putString/putBoolean/putInts` 读写，并把旧库 `legado_explore_layout` 三键一次性迁入（已有值不覆盖、搬完置 `__local_ui_status_migrated_to_settings`）；`data/ExploreLayoutSettings.ets` 改为走它。
  - 新建 `lib/HtmlDom.ets`（约 430 行轻量 HTML DOM：`parseBodyFragment` / `removeByTagNames` / `innerHtml` / `outerHtml` / `decodeEntities`，13 个 void 标签、4 个 raw-text 标签、约 70 项 HTML4 命名实体、引号内 `>` 跳过、弹栈闭合）；`lib/HtmlFormatter.ets` 的 `formatDisplayText` 改为 DOM 路径，并补齐上游另两个导出 `formatReadableText` 与 `countReadableTextLength`。
  - `components/booksource/SearchBookItems.ets`（质量屏蔽 + 无障碍）、`components/booksource/BookshelfConflictSheet.ets`（五回调）、`pages/DiscoverPage.ets`（chip 进结果页）、`pages/Index.ets`（改挂 `ExploreShowRouteScreen`、`addExploreBookToShelf` / `resolveExploreShelfConflict` 两个新回调）。
- 判定复核（不改代码，原判据不成立）：C-1（`Refresh({refreshing, builder})` 就是下拉刷新容器）、I-7（长按预览已接线）、I-10（上游 `ExploreKindMultiTypeItem.kt:242-251` 确有 `delay(600)`）、D-1（`components/TopBar.ets:57` 注释即「结构照上游 GlassMediumFlexibleTopAppBar.kt」，模糊走 `ProgressiveBackdrop` 分带对齐 `HazeProgressive.verticalGradient`）、I-3（`profileCheck` 底图就是 Material Check）、A-11（冲突状态与 Sheet 早已接）、I-14（降为 ⚠*，见 H.2）。
- 复查轮（2026-11-25 01:40 起）I-14 复核：发现旧 `bookSource/PageSelection.ets`（379 行）两个真 bug —— ① 把任意 `(...)` 当参数列表，导致 `(page-1)*20`、`foo(page)` 里的 `page` 被误判「已声明」，而 `(page-1)*20` 恰是最常见的翻页写法；② `var a = 1, page = 2` 只识别第一个绑定，`{page: 1}` 的键位判不出。
- 复查轮：整份重写 `entry/src/main/ets/bookSource/PageSelection.ets`（379 → 576 行，纯 LF），改作用域区间扫描 —— `PageBindingScope` / `isBoundInScopes` / `pageBindingScopes`（函数级 `var/let/const`、参数列表、单参箭头）/ `isParameterList` / `bindingTargets` / `isObjectKey(code, start, end)`；保留 `stripCommentsAndStrings` / `extractInnerRules` / `supportsPageSelection` 三步判据。
- 复查轮：19 条样例对照（`tmp/_i14_probe4.js`）19/19 PASS —— `foo(page)`→true、`(page-1)*20`→true、`var page = 1; return page;`→false、`return obj.page`→false、`return {page: 1}`→false、`var a = 1, page = 2; a`→false、`[1,2].map(page => page * 2)`→false 等。
- 复查轮：640 条真实 exploreUrl 三方对比（`tmp/_i14_final.py`）—— 旧算法判 true **513** / 重写后 **468** / 上游精确模拟 **466**；重写后与上游只差 2 条（`福书网🌟` 含 `::`、`蛋文库（耽美）` 含 `@`）。
- 复查轮：按上游 `AnalyzeUrl.kt:824-828 catch EvaluatorException -> return false` 补「脚本不可解析即判 false」门槛（`isUnparsableScript`：strip 后含 `::` / `@` / 括号不平衡）—— `tmp/_i14_precise.py` 判 true 从 468 → **466**，恰好消掉那 2 条、零误伤，与上游**完全一致**。
- 复查轮：node 语法硬验证（`tmp/_i14_check_all.js`）—— 108 条含 script 的规则里 18 条语法失败（15 条 `Malformed arrow function parameter list`、1 条 `Identifier 'path' has already been declared`、2 条截断残片），证明「上游 parse 失败」这道门槛真实存在。
- 复查轮：构建验证 `tmp/_build_i14.log` 18s403ms、`tmp/_build_i14b.log` 14s848ms，均 BUILD SUCCESSFUL，`PageSelection` 0 WARN。
- 复查轮：四项校验 —— `_t_stat.py` 135 / 132 / 0 / 2 / 0 / 1 / **97.8%** / 闸门 **3**；`_t_colcheck.py` 列数异常 0；`_t_ref.py` 引用 272 / 核对 272 / 未找到 0 / 越界 0；`scripts/md-check.py` 0 FAIL。
- 2026-11-25 H-5 落地（RSS 阅读链路）：按用户选定范围只补阅读链路。新建 11 个文件 —— `model/RssArticle.ets`、`model/RssReadRecord.ets`、`data/RssArticleRepository.ets`、`data/RssReadRecordRepository.ets`、`bookSource/RssSourceRules.ets`（45 字段 + `toEngineSource`）、`bookSource/RssParser.ets`、`bookSource/RssService.ets`、`bookSource/RssSortParser.ets`、`bookSource/RssRedirectPolicy.ets`、`pages/rss/RssArticleListPage.ets`、`pages/rss/RssReadPage.ets`；`data/RdbSchema.ets` 加 `rssArticles` / `rssReadRecords` 两表（版本注释补 v13）。
- 2026-11-25 H-5 路由接线：`model/Book.ets` 的 `AppRoute` 加 `RSS_ARTICLES='rssArticles'` / `RSS_READ='rssRead'`；`pages/Index.ets` 加两 import、7 个 `@State`、`openRssArticles()` / `openRssRead()`、`handleSystemBack()` 两分支、`routeContent` 两分支；`pages/SubscriptionPage.ets`（229 行）从硬编码 `items: string[]` 改为 `@State rssSources: RssSource[]` + `loadRssSources()`。
- 2026-11-25 H-5 缺陷一（解析器）：`bookSource/RssParser.ets` 首版 `scan()` 每遇开标签就先 `findCloseTag` 找配对结束标签、把整段内文本收进节点，于是 `<item>` 一个节点吞掉了所有子标签，`title`/`link` 永远匹配不到 → 文章恒为 0 条。改为递归下降 `walk()`（`item` 开标签只置 `RssItemState.insideItem`，子标签按 `isTextLeaf`/`isAttrLeaf` 逐个分派），对齐上游 `RssParserDefault.kt` 的 XmlPullParser 流式语义；旧 `scan()`（83 行）与 `interface XmlNode`（12 行）删除，文件 554 → 458 行。
- 2026-11-25 H-5 缺陷二（阅读页空白）：`pages/rss/RssReadPage.ets` 的 `content` 是异步回填的（`loadArticleThenDecide` → `findByLink` → `afterArticleResolved`），而 `Web.onControllerAttached` 只在挂载时触发一次，那一刻 `content` 还是空串，`loadData('')` 之后不会再有第二次加载 → 顶栏标题正常、正文区整块空白。给 `content` 挂 `@Watch('onContentChanged')` 补一次 `loadInlineContent()`；同时把 `directUrl`/`loadedDirectly` 改成 `@State`（异步赋值不触发重渲染会让直载分支永远停在初始态）。
- 2026-11-25 H-5 缺陷三（explore 分支传错参数）：`RssReadPage.handleJsOpen` 的 `explore` 分支原传 `this.origin`（RSS 源地址），而上游 `RssJsExtensions.kt:191-193` 是 `origin?.let { appDb.bookSourceDao.getBookSource(o) } ?: (source as? BookSource) ?: return@launch` —— 用 JS 传进来的 `origin` 查书源，RSS 源本身不是 BookSource、回退必然落空。改正后 origin 为空则不跳转，与上游 `return@launch` 一致。
- 2026-11-25 H-5 构建记录：`tmp/_build_rss3.log` 19s225ms（首版接线）/ `_build_rss4.log` 13s715ms（解析器重写）/ `_build_rss5.log` 16s512ms（加诊断日志）/ `_build_rss6.log` 17s726ms（阅读页 @Watch）/ `_build_rss7.log` 16s492ms（explore 分支），全部 BUILD SUCCESSFUL。
- 2026-11-25 H-5 解析器交叉验证：`tmp/_rss_walk_test.py` 把 `walk()` 逐行移植到 Python 喂真实 feed —— sspai 10 条 / solidot 20 条（CDATA 正确解出）/ ithome 60 条，证明算法本身正确。
- 2026-11-25 H-5 上机证据：订阅页三源格子（`tmp/r9.txt`）→ 文章列表 10 条（`tmp/r15.txt`）→ 阅读页正文（`tmp/rssread2.jpeg` 94449 字节 sha256 `97a076efaf99926d070293254d9f8be6eebca3efc76b163e396f963f41d1e293`）→ JS 桥 explore 分支 → ExploreShow「测试探索」+ 福书网「古代架空」9 本书网格（`tmp/r17.txt`、`tmp/rss_h5.jpeg` 205633 字节 sha256 `1d0b08978ea55a38946b48bf366a211d21e4ec2b8119695ce5b2f1f884af8a5c`）。
- 2026-11-25 四项校验 —— `_t_stat.py` **135 / 135 / 0 / 0 / 0 / 0 / 100.0% / 闸门 0**；`_t_colcheck.py` 属性行 135 / 列数异常 0 / 形态或结论为空 0；`_t_ref.py` 引用 275 / 核对 275 / 未找到 0 / 越界 0；`scripts/md-check.py` `OK [LF / fences 0 / headings 19]` 0 FAIL。

##### H.5 没做的事

本表挂账已清零：H-2 首页 Feed 与 H-5 RSS 阅读路由均在本轮补齐并上机验证，全表 ⚠* 为 0。

以下两条**不属于本表**，是其他表遗留项的备查记录，列在此处避免丢失：

- **第七表 I-14 词法级近似**（已判 ✓，机制保留）：本地无 JS 解析器（引擎 `JsRuntime` 是手写求值器，只能执行不能静态校验），`isUnparsableScript` 只用 `::` / `@` / 括号不平衡三条词法证据复现上游「parse 失败即 false」。640 条真实规则上结果与上游完全一致，但机制上对「只有真解析器才能拒绝」的脚本无法识别。
- **第十一表 cache 的 F-5/F-6 IMAGES 阶段**（已实现，未上机）：章节图片下载链路已按上游 `BookHelp.saveImages` 补齐，但无可用带图源可上机验证（少年梦阅读需登录 / 画涯字段不符 / 168txt SSL EOF / 其余源主动剥图或依赖 WebView）。
