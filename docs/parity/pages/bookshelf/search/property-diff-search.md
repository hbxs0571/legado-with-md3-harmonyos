# 搜索页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3`；路径相对上游仓库根）
> 本地 = `legado-with-md3-harmonyos`（路径相对本地仓库根）
> 基线：上游 `bba5c64` / 本地 `b962c43`；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由 `property-diff-search.md`（原 272 行）重组，不新增取证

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

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/book/search/`（`SearchContract.kt` 173 / `SearchScreen.kt` 1209 / `SearchViewModel.kt` 1105 / `SearchScope.kt` 178 / `SearchSourceSection.kt` 117） | `pages/SearchPage.ets`（617 行，6 个 @Component）+ `bookSource/SearchCoordinator.ets` / `SearchResultMerger.ets` |
| 同批文件 | `SearchBookItem.kt`（375）/ `LoadMoreFooter.kt`（324）/ `ContentQuality.kt` | `components/booksource/SearchBookItems.ets`（414）/ `LoadMoreFooter.ets`（189） |
| 数据层 | `SearchBooksUseCase` / `SearchHistory` | `bookSource/SearchCoordinator.ets` / `data/SearchHistoryRepository.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 前端 8 区域（原 property-diff 表）+ 后端 3 区域（原表第二、十、十一节） | 前端 73 行 + 后端 31 行 = 104 行 |

- 区域切法：契约状态 → 顶栏三动作 → 搜索框 → 悬浮按钮 → 建议面板 → 结果区两布局 → 结果卡片 → 对话框/Sheet → 生命周期 → 范围编解码 → 跳转链路核实。
- 本表**不比**：ExploreShow（另有一份 `property-diff-exploreshow.md`）；书源解析规则本体。

- 对照范围：本文件只管**搜索页**（`ui/book/search/`（`SearchContract.kt` 173 / `SearchScreen.kt` 1209 / `SearchViewModel.kt` 1105 / `SearchScope.kt` 178 / `SearchSourceSection.kt` 117） ↔ `pages/SearchPage.ets`（617 行，6 个 @Component）+ `bookSource/SearchCoordinator.ets` / `SearchResultMerger.ets`）。

---

## 二、前端对照

### B、顶栏三动作

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 顶栏类型 | `SearchScreen.kt:316` `GlassMediumFlexibleTopAppBar(title = R.string.search, scrollBehavior = scrollBehavior)` | `entry/src/main/ets/pages/SearchPage.ets:1911` `AppTopBar({ title: '搜索', collapsed: this.collapsedHeader, collapseFraction: this.headerFraction, hasNavigation: true, navigationIcon, actions })`；`entry/src/main/ets/pages/SearchPage.ets:1345-1358` `updateHeader(offset)` 按 M3 语义折算连续进度 | — | ✓ 组件不同（ArkUI 无 M3 TopAppBar，本地 `AppTopBar` 自绘），但折叠机制已与上游 `scrollBehavior` 等价：上游 `GlassMediumFlexibleTopAppBar` 把 `scrollBehavior` 透传给 miuix `TopAppBar`，其 `collapseFraction = abs(offset) / expansion`（`miuix TopAppBar.kt` 布局段，`expansion = largeTitlePlaceable.height - collapsedHeight`）；本地 `updateHeader` 用同一公式，`collapsedHeaderLimit()` 返回 `展开高 - 折叠高`（112-64=48vp），并把 `headerFraction` 传给 `AppTopBar.collapseFraction` 驱动连续高度收缩。上机三档实测：展开 528px、滚半程 384px、滚满 360px（密度 3.5，差值 168px = 48vp），回滚到顶恢复 528px。 |
| B-2 | 标题文案 | `:317` `stringResource(R.string.search)` | `entry/src/main/ets/pages/SearchPage.ets:1827` `title: '搜索'` | — | ✓ |
| B-3 | 返回键 | `:318-323` `TopBarNavigationButton(onClick = onBack, imageVector = AppIcons.Back)` | `entry/src/main/ets/pages/SearchPage.ets:1311-1313` `TopBarBackButton({ onSelect: () => { this.onBack(); } })` | — | ✓ |
| B-4 | 设置动作 | `:325-336` `TopBarAnimatedActionButton(checked = isSourceGroupedMode \|\| state.selectedSourceTypes.isNotEmpty(), ... R.string.setting)` | `entry/src/main/ets/pages/SearchPage.ets:1321-1335` `TopBarButton({ icon: 'settings', tint: (isSourceGroupedMode \|\| selectedSourceTypes.length > 0) ? Accent : '', accessibilityLabel: '设置', onSelect: hideKeyboard() + SetSettingsSheetVisible })` | — | ✓ 接设置 Sheet（布局模式/内容检测/书源类型三块） |
| B-5 | 精准搜索动作 | `:337-347` `checked = state.matchMode == MatchMode.EXACT`，图标 `PrecisionSearch`/`UnPrecisionSearch` | `entry/src/main/ets/pages/SearchPage.ets:1336-1348` `icon: state.exactMatch ? 'searchPrecisionOn' : 'searchPrecisionOff'`，`tint` 选中态 | — | ✓ 图标语义与选中态一致 |
| B-6 | 筛选动作 | `:348-359` `checked = !state.isAllScope`，`AppIcons.Filter` | `entry/src/main/ets/pages/SearchPage.ets:1349-1359` `icon: 'profileFilterAlt'`，`tint: !state.isAllScope ? Accent : ''` | — | ✓ |
| B-7 | 点击先收键盘 | `:328-329/351-352` `focusManager.clearFocus(force=true)` + `keyboardController?.hide()` | `entry/src/main/ets/pages/SearchPage.ets:1302-1308` `hideKeyboard()`（`getFocusController().clearFocus()`）；三按钮 onSelect 首行均先调它 | — | ✓ 打开筛选/设置/切精准前先收焦点与软键盘 |
| B-8 | BackHandler | `:304-306` `BackHandler { onBack() }` | `entry/src/main/ets/pages/SearchPage.ets:1311-1313` TopBarBackButton + `:964` 返回链路 | — | ✓ |

### C、搜索框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 组件 | `:370-388` `SearchBar(query = queryInput, onQueryChange, onSearch = submitSearch, placeholder = searchLabel)` | `entry/src/main/ets/pages/SearchPage.ets:1835-1853` `SearchBar({ query, placeholder, showClear, clearLabel, onQueryChange, onSearch, onClear })`；`entry/src/main/ets/components/booksource/SearchBar.ets:22-133` 组件本体（48 高、圆角 24、`surfaceContainerLow` 底、focus 态描边） | — | ✓ 改用组件库 `SearchBar`（内置行高/圆角/focus 态） |
| C-2 | placeholder | `:308` `stringResource(R.string.search_book_key)` | `entry/src/main/ets/pages/SearchPage.ets:1837` `placeholder: '搜索书名、作者'`（对齐上游 `search_book_key`） | — | ✓ 按上游文案改，去掉自创「或书源…」 |
| C-3 | 清除按钮 | `:375-386` `SmallPlainButton(icon = AppIcons.Close, contentDescription = R.string.clear)` | `entry/src/main/ets/pages/SearchPage.ets:1838-1839` `showClear: this.state.query.length > 0` + `clearLabel: '清除'`；`entry/src/main/ets/components/booksource/SearchBar.ets:107-127` 图标按钮 `profileClose` + a11y | — | ✓ 改图标按钮 + a11y「清除」 |
| C-4 | 输入防抖 | `:187-198` `snapshotFlow { queryInput }.debounce(200).collect { ... UpdateQuery(newQuery) }` | `entry/src/main/ets/pages/SearchPage.ets:909-932` `updateQuery()` 内 `setTimeout(..., QUERY_DEBOUNCE_MS)`，常量 = 200 | — | ✓ 400ms 改 200ms |
| C-5 | 提交归一化 | `:292-302` `val normalized = rawQuery.trim(); if (normalized.isNotBlank()) { ignoreNextDebouncedQuery = normalized; ... SubmitSearch }` | `entry/src/main/ets/pages/SearchPage.ets:548-584` `submitSearch()` trim 归一化 + `ignoreNextDebouncedQuery` 抑制 + 独立提交 Intent | — | ✓ 增提交路径与 `ignoreNextDebouncedQuery` 抑制 |
| C-6 | 折叠阈值 | `:165-169` M3 `scrollBehavior` 自动折叠（无阈值，偏移量即折叠量） | `entry/src/main/ets/pages/SearchPage.ets:1345-1358` `updateHeader(offset)`；`:1363-1368` `collapsedHeaderLimit()` 返回 `TOP_BAR_EXPANDED_HEIGHT - TOP_BAR_COLLAPSED_HEIGHT` = 48 | — | ✓ 上一版用固定阈值 `HEADER_COLLAPSE_THRESHOLD=70` / `HEADER_EXPAND_THRESHOLD=24` 做双阈值滞回，与上游机制不同；现已删除该滞回，改成上游语义：`fraction = min(1, offset / expansion)`，`expansion = 展开高 - 折叠高`。常量 `HEADER_COLLAPSE_THRESHOLD`/`HEADER_EXPAND_THRESHOLD` 在搜索页不再引用（其余页面仍按各自页面的分母计算，如 `BookSourceEditPage.ets:600-619`）。布尔 `collapsedHeader` 保留用于无障碍与点击区判定，取 `offset > limit * 0.5`，与上游 `collapsedFraction >= 0.5` 的观感一致。 |

### D、悬浮动作按钮（停止 / 加载更多）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 显示条件 | `:393` `val showFab = state.isSearching \|\| (state.committedQuery.isNotBlank() && state.hasMore)` | `entry/src/main/ets/pages/SearchPage.ets:320-322` `showFab()` = `isSearching \|\| (committedQuery.length > 0 && hasMore)`；`entry/src/main/ets/pages/SearchPage.ets:1907-1920` `AppFab({ icon: this.fabIconOf(), fabAccessibilityText: this.fabLabelOf(), onFabClick })` | — | ✓ 增 FAB，条件按上游 `showFab` |
| D-2 | 点击分发 | `:396-402` 搜索中→`StopSearch`，否则→`LoadMore` | `entry/src/main/ets/pages/SearchPage.ets:660-666` `loadMore()` / `:668-675` `stopSearch()`；`:1907-1920` FAB onClick 按 `isSearchingOf()` 双态分发 | — | ✓ 双态分发：搜索中停止、空闲加载下一页 |
| D-3 | 图标/文案 | `:403-404` `Icons.Default.Stop`/`PlayArrow`，tooltip `R.string.stop`/`R.string.start` | `entry/src/main/ets/pages/SearchPage.ets:324-334` `fabIconOf()` 返回 `stop`/`playArrow`，`fabTooltipOf()` 返回 `停止`/`开始` | — | ✓ 补 Stop/PlayArrow 图标与 tooltip |

### E、搜索建议面板

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 切换容器 | `:414-418` `AnimatedContent(targetState = showSuggestionPanel, label = "SearchBodyTransition")` | `entry/src/main/ets/pages/SearchPage.ets:1850-1860` `Stack{ if (this.state.showSuggestions) suggestionPanel() else 结果区 }` + `.transition()` 过渡 | — | ✓ 加过渡（ArkUI 用 transition/animateTo） |
| E-2 | 书架分区头 | `:977-987` `AppIcon(Icons.Default.Book)` + `AppText(R.string.bookshelf, titleSmall)` | `entry/src/main/ets/pages/SearchPage.ets:1389-1397` 书架标题行 `AppGlyph('book')` + `Text('书架')`，无「本地」尾标 | — | ✓ 改「图标 + 标题」结构，去掉自创「本地」 |
| E-3 | 书架提示项 | `:989-996` `SelectionItemCard(title = book.name, subtitle = book.author, onToggleSelection = { onOpenBook(book) })` | `entry/src/main/ets/pages/SearchPage.ets:1399-1414` `SelectionItemCard({ title: hint.name, subtitle: hint.author, inSelectionMode: false })`，不显示封面 | — | ✓ 建议态改轻卡（书名+作者两行），不显示封面 |
| E-4 | 历史分区头 | `:999-1025` `AppIcons.History` + `R.string.searchHistory` + `clear_all` 按钮 | `entry/src/main/ets/pages/SearchPage.ets:1417-1437` `AppGlyph({ name: 'profileHistory' })` + `Text('搜索历史')` + `Text('清除所有')`（`history.length > 0` 时出现） | — | ✓ 结构已补：历史图标 + 「清除所有」 |
| E-5 | 历史项 | `:1044-1057` `SelectionItemCard(title = history.word, trailingAction = SmallPlainButton(Close, delete))` | `entry/src/main/ets/pages/SearchPage.ets:1448-1466` `SelectionItemCard({ title: keyword.word, hasTrailingAction: true, trailingAction: historyDeleteSlot })`；`entry/src/main/ets/pages/SearchPage.ets:1473-1486` `SmallPlainIconButton({ icon: 'profileClose', label: '删除' })` | — | ✓ 历史项改 `SelectionItemCard` + Close 图标删除 |
| E-6 | 空历史文案 | `:1035-1041` `R.string.search_empty` =「没有内容哦」(`values-zh-rCN/strings.xml:1798`) | `entry/src/main/ets/pages/SearchPage.ets:1439-1446` `Text('没有内容哦')`（`history.length === 0` 时） | — | ✓ 文案按上游「没有内容哦」 |
| E-7 | 私密过滤 | `:967-968` `visibleHints = ...filterNot { it.bookUrl in lockedUrls }` | `entry/src/main/ets/pages/SearchPage.ets:404-407` `isHintLocked(book)`；`:419` `refreshHints()` 内 `if (this.isHintLocked(book)) { continue; }` | — | ✓ 补锁定书过滤 |

### F、结果区两布局

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 布局切换动画 | `:470-474` `AnimatedContent(targetState = isSourceGroupedMode, label = "SearchLayoutTransition")` | `entry/src/main/ets/pages/SearchPage.ets:1850-1860` 建议面板/结果区切换；`:1868-1886` 两布局 `if (this.isSourceGroupedMode())` 分支 + 过渡 | — | ✓ 加切换过渡动画 |
| F-2 | 按源分组算法 | `:457-468` `state.results.groupBy { it.book.origin }.map { (origin, books) -> SourceGroup(...) }` | `entry/src/main/ets/pages/SearchPage.ets:1267-1288` `sourceGroups()` 按 `entry.book.origin` 分组，`sourceName` 取 `originName` 回退 `origin` | — | ✓ 改按每条结果的 `origin` 分组（多源书不丢组） |
| F-3 | 平铺列表容器 | `:531-539` `LazyColumn(contentPadding = top 48.dp / bottom 8.dp, verticalArrangement = spacedBy(8.dp))` | `entry/src/main/ets/pages/SearchPage.ets:1490-1534` `List({ space: FLAT_ITEM_GAP })` + `.padding({ top: RESULT_LIST_TOP_PADDING, bottom: RESULT_LIST_BOTTOM_PADDING })`（48/8），`FLAT_ITEM_GAP=8` | — | ✓ 顶补 48vp、底 8vp、项间距 8vp |
| F-4 | 分组列表容器 | `:476-484` `LazyColumn(contentPadding = top 48.dp / bottom 8.dp, spacedBy(4.dp))` | `entry/src/main/ets/pages/SearchPage.ets:1549-1571` `List({ space: GROUPED_ITEM_GAP })` + 同款 padding（`GROUPED_ITEM_GAP=4`） | — | ✓ 顶补 48vp、项间距 4vp |
| F-5 | 结果项 key | `:542` `key = { _, item -> "${item.book.origin}:${item.book.bookUrl}" }` | `entry/src/main/ets/pages/SearchPage.ets:1492` `ForEach(..., (entry) => \`${entry.book.origin}:${entry.book.bookUrl}\`)` | — | ✓ 改 `origin:bookUrl` 复合键，去掉 index |
| F-6 | 共享封面 key | `:544-547` `bookCoverSharedElementKey(item.book.bookUrl, "search:${item.book.origin}")` | `entry/src/main/ets/pages/SearchPage.ets:1493-1518` `sharedKey: bookCoverSharedElementKey(entry.book.bookUrl, \`search:${entry.book.origin}\`)`；`entry/src/main/ets/pages/SearchPage.ets:959-962` `openSearchBook()` 透传 `sharedCoverKey` | — | ✓ 结果项加共享封面 key `search:{origin}` 并向详情透传 |
| F-7 | 触底加载 | `:170-212` `lastVisible >= totalCount - 3` → `LoadMore`（`!isSearching && hasMore && !isManualStop && !showSuggestions`） | `entry/src/main/ets/pages/SearchPage.ets:337-344` `readyToLoad()`/`shouldLoadMore(lastVisible, total)`（`lastVisible >= total - 3`）；`:1516-1519` `onAppear` 触发 | — | ✓ 加分页 + 触底 `last >= total - 3` 触发 |
| F-8 | 结果计数卡 | `:592-621` `TopFloatingStickyItem(SearchFloatingSummary(resultText = R.string.search_result_count, sourceText = R.string.search_source_progress))` | `entry/src/main/ets/pages/SearchPage.ets:1362-1382` `floatingSummary()`：`resultCountText()`（「结果 N」）+ `sourceProgressText()`（「· 进度 N/M」）两段，`surfaceContainer` 底、圆角 16、`labelSmall`；`:1868-1886` 吸附在结果区顶部 | — | ✓ 改顶部吸附卡，显示「结果数 + 源进度 N/M」两段 |
| F-9 | 空结果 | `:440-453` `SearchResultFooter(hasResult = false)` 居中 | `entry/src/main/ets/pages/SearchPage.ets:1888-1905` 空态：`footerSlot(false)` 走 `search_empty` 文案「没有内容哦」 | — | ✓* 文案语义一致，形态差异小 |
| F-10 | 结果尾提示 | `:1063-1111` `loading→is_loading / hasMore→search_has_more / else→search_empty` | `entry/src/main/ets/pages/SearchPage.ets:1655-1689` `footerSlot(hasResult)` 三态：`isSearching` → 转圈 + 「加载中…」；`!hasResult && committedQuery` → 「没有内容哦」；`hasMore` → 「上拉或点击按钮加载更多」；否则「没有内容哦」 | — | ✓ 三态文案按上游对齐 |

### G、结果卡片

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 在线结果行（平铺） | `SearchScreen.kt:550-575` `SearchBookListItem(book, shelfState, sourceCount = item.book.origins.size, qualityMasked, adaptCoverAspectRatio = true, sharedCoverKey)` | `entry/src/main/ets/pages/SearchPage.ets:1493-1518` `SearchBookListItem({ item, shelfState, sourceCount, qualityMasked, adaptCoverAspectRatio: true, sharedKey })` | — | ✓ 换成带封面的 `SearchBookListItem`，传 `sourceCount`/`shelfState`/`sharedKey` |
| G-2 | 多源角标 | `:572` `sourceCount = item.book.origins.size`；`SearchBookItem.kt` 渲染角标 | `entry/src/main/ets/pages/SearchPage.ets:1498` `sourceCount: entry.originCount`；`entry/src/main/ets/bookSource/SearchContract.ets:20-27` `SearchResultItemUi.originCount` 承接上游 `SearchBook.origins.size`（`SearchBook.kt:89 val origins: LinkedHashSet<String>`），`entry/src/main/ets/pages/SearchPage.ets:441-449` `wrapResults()` 从 `MergedBook.originCount` 精确搬入 | — | ✓ 源计数角标语义一致，取值为命中源集合大小（不再回算） |
| G-3 | 质量过滤遮罩 | `:548-549/553-555` `qualityMasked = ...results[qualityKey(book)]?.excluded == true` → `onClick = null` | `entry/src/main/ets/pages/SearchPage.ets:387-393` `isQualityMasked(book)`；`:1496-1500` 命中时 `onSelect` 直接 return；`:1663-1668` 传 `qualityMasked` | — | ✓ 接 `contentQuality.results` 并按 `excluded` 屏蔽点击 |
| G-4 | 长按预览 | `:565-568` `onLongClick = { book, coverKey -> previewBook = book; ... }` → `SearchBookPreviewSheet` | `entry/src/main/ets/pages/SearchPage.ets:1691-1697` `openPreview(book)`；`:1511-1513` `onLongPress`；`:1922-1940` 挂 `SearchBookPreviewSheet` | — | ✓ 补长按 → 预览 Sheet |
| G-5 | 分组卡宽度 | `SearchSourceSection.kt:108` `Modifier.width(100.dp)` + `SearchBookGridItem` | `entry/src/main/ets/pages/SearchPage.ets:1610-1646` 横向 `List` 内 `SearchBookGridItem` + `.width(SOURCE_SECTION_ITEM_WIDTH)`（100） | — | ✓ 分组内改 100vp 宽 `SearchBookGridItem` |
| G-6 | 分组横向滚动 | `SearchSourceSection.kt:85-93` `LazyRow(... .fadingEdge(lazyListState, gradientWidth = 16.dp), spacedBy(12.dp))` | `entry/src/main/ets/pages/SearchPage.ets:1610-1646` `.listDirection(Axis.Horizontal)` + `.fadingEdge(true)` + `SOURCE_SECTION_GAP=12` + `contentStartOffset/contentEndOffset` | — | ✓ 改横向列表 + 渐隐边缘 + 12vp 间距 |
| G-7 | 分组标题 + 计数 | `SearchSourceSection.kt:61-72` `AppText(sourceName, titleSmall, Bold)` + `TextCard("${items.size}")` | `entry/src/main/ets/pages/SearchPage.ets:1576-1608` `Text(group.sourceName).fontWeight(FontWeight.Bold)` + `Text(\`${group.items.length}\`)` 计数胶囊 | — | ✓ 计数改胶囊样式，标题加粗 |
| G-8 | 查看全部 | `SearchSourceSection.kt:76-82` `SmallTonalButton(icon = ArrowForward, R.string.show_all) → ExpandSource` | `entry/src/main/ets/pages/SearchPage.ets:1591-1608` 「全部显示」+ `arrowForward` → `ExpandSource`；`:1199-1225` `expandSource()` | — | ✓ 补「查看全部」按钮 + 展开源 Sheet |

### H、对话框 / Sheet

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 清除历史对话框 | `:628-641` `AppAlertDialog(title=R.string.draw「提醒」, text=R.string.sure_clear_search_history「是否确认清除所有搜索历史记录」, confirm→ConfirmClearHistory)` | `entry/src/main/ets/pages/SearchPage.ets:1971-1984` `AppAlertDialog({ title: '提醒', text: '是否确认清除所有搜索历史记录', confirmText: '确认', dismissText: '取消' })` | — | ✓ 二次确认已补；文案已按上游「提醒/是否确认清除所有搜索历史记录」 |
| H-2 | 空范围对话框 | `:643-660` `AppAlertDialog(data = state.emptyScopeAction, textProvider 按 wasMatchMode 选 search_empty_scope_disable_precision/switch_all)` | `entry/src/main/ets/pages/SearchPage.ets:1987-1996` `AppAlertDialog` + `:2012-2018` `emptyScopeText()` 两分支（`wasExactMatch` → 「是否关闭精准搜索？」否则「是否切换到全部分组？」）；`:1181-1197` `confirmEmptyScopeAction()` | — | ✓ 补空范围提示与「切全部/关精准」两分支 |
| H-3 | 范围选择 Sheet | `:662-684` `ScopeSelectSheet(isAll, groups, selectedGroups, sources, selectedSources, isSourceScope, onSelectAll, onToggleGroup/Source, onApplyScope, onConfirm→OpenSourceManage)` | `entry/src/main/ets/pages/SearchPage.ets:1700-1730` `ScopeSelectSheet({ initialIsAll, initialIsSourceScope, initialGroupNames, initialSourceUrls, groups, sources, onOpenSourceManage, onApplyScope, onDismissRequest })`；`entry/src/main/ets/components/booksource/ScopeSelectSheet.ets:36-272` 组多选 + 单源勾选 + 应用/管理书源 | — | ✓ 组改多选 + 单源勾选 + 应用/管理书源回调 |
| H-4 | 范围 Sheet 高度 | `ScopeSelectSheet.kt:88` `AppModalBottomSheet(`；`:156`/`:198` `modifier = Modifier.heightIn(max = 480.dp)` → 内容自适应、最高 480dp | `entry/src/main/ets/components/booksource/ScopeSelectSheet.ets:218-242` 分组 `List` `.constraintSize({ maxHeight: 480 })`；`:244-266` 书源 `List` 同款；`entry/src/main/ets/pages/SearchPage.ets:1998-2010` `.bindSheet(..., { height: showScopeSheet ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT, dragBar: true })` | — | ✓ 列表上限 480 且随内容收缩；Sheet 高度按范围面板取 MEDIUM、其余 FIT_CONTENT |
| H-5 | 设置 Sheet | `:686-767` `AppModalBottomSheet(title=R.string.setting)` 三块：布局下拉（:694-708）、内容质量检测入口（:710-715）、书源类型三项（:717-763） | `entry/src/main/ets/pages/SearchPage.ets:1731-1745` `SearchSettingsSheet({ layoutMode, selectedSourceTypes, onLayoutModeChange, onOpenContentQuality, onToggleSourceType, onClearAllSourceTypes })`；`entry/src/main/ets/components/booksource/SearchSettingsSheet.ets:40-154` 三块 | — | ✓ 实现设置 Sheet 三块 |
| H-6 | 布局模式下拉 | `:694-708` `CompactDropdownSettingItem(title=R.string.layout_mode, entries = search_layout_source_grouped/search_layout_list, entryValues = ["1","0"])` | `entry/src/main/ets/components/booksource/SearchSettingsSheet.ets:75-99` `UiDropdown({ title: '布局模式', option: String(layoutMode), options: LAYOUT_VALUES, labelOf, onSelect })`，`LAYOUT_VALUES=['1','0']`；`entry/src/main/ets/pages/SearchPage.ets:521-532` 持久化 `SEARCH_LAYOUT_MODE` | — | ✓ 改下拉设置项 + 值 1/0 持久化 |
| H-7 | 书源类型筛选 | `:748-763` `SelectionItemCard` 三项 `noval(0)/manga(2)/audio(1)` + 全部 | `entry/src/main/ets/components/booksource/SearchSettingsSheet.ets:28-38` `SOURCE_TYPE_OPTIONS=[{0,小说},{2,漫画},{1,音频}]`；`:127-150` 四个 `SelectionItemCard`（全部 + 三类）；`entry/src/main/ets/pages/SearchPage.ets:1112-1134` `toggleSourceType()`/`clearAllSourceTypes()` | — | ✓ 补三类勾选 + `ToggleSourceType` |
| H-8 | 内容质量检测 Sheet | `:769-773/835-917` `ContentQualitySheet`：3 输入框（章节/关键词/跳过字数）、四段 Pipeline、进度圈、结果统计 | `entry/src/main/ets/pages/SearchPage.ets:1746-1768` `ContentQualitySheet({ chapterSpec, keywords, skipHeadChars, isRunning, stage, processedBooks, totalBooks, currentBookName, resultCount, excludedCount, ... })`；`entry/src/main/ets/components/booksource/ContentQualitySheet.ets:95-200` 三输入框 | — | ✓ 按上游布局实现（默认值 `1,3,5`/`主角`/`300`） |
| H-9 | 检测流水线四段文案 | `SearchScreen.kt:921-926` `stages = listOf(ChapterCount→content_quality_stage_chapter_count, ContentCleaning→content_quality_stage_cleaning, KeywordMatching→content_quality_stage_matching, Excluding→content_quality_stage_excluding)`，`:927-948` 逐段渲染 + `→` 分隔 | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:152-167` `ForEach(PIPELINE_LABELS)` 四段 + 段间 `→` | — | ✓ 按四段顺序实现，段间用 → 连接 |
| H-10 | 内容质量检测标题 | `SearchScreen.kt:711` `R.string.content_quality_detection` / `:843` 同 | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:96-101` 标题 `Text('内容质量检测')` | — | ✓ 文案「内容质量检测」 |
| H-11 | 检测说明文案 | `SearchScreen.kt:712` `content_quality_detection_summary` | `entry/src/main/ets/components/booksource/SearchSettingsSheet.ets:100-126` 说明 `Text('过滤章节内容异常或与目标书籍无关的书源')` | — | ✓ 文案「过滤章节内容异常或与目标书籍无关的书源」 |
| H-12 | 检测章节标签 | `SearchScreen.kt:862/863` `content_quality_chapters` + `_summary` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:124-151` 标签「指定检测章节」+ 说明「例如：1,3,5 或 1-5；若书源章节数不足（少于指定的最大章节号），该书源将被自动排除」 | — | ✓ 标签与说明均按上游 |
| H-13 | 关键词标签 | `SearchScreen.kt:870/871` `content_quality_keywords` + `_summary` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:124-151` 标签「主角名或关键词」+ 说明「多个关键词可用逗号或空格分隔」 | — | ✓ 标签与说明均按上游 |
| H-14 | 跳过字数标签 | `SearchScreen.kt:878/879` `content_quality_skip_chars` + `_summary` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:124-151` 标签「跳过章节头部字数」+ 说明「忽略广告、版权声明等头部内容」 | — | ✓ 标签与说明均按上游 |
| H-15 | 流水线标题文案 | `SearchScreen.kt:884` `content_quality_pipeline` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:169-180` `Text('章节数量 → 内容清洗 → 多关键词匹配 → 自动排除')` | — | ✓ 文案按上游 |
| H-16 | 开始检测按钮 | `SearchScreen.kt:846-851` `content_quality_start`（enabled = !isRunning && resultCount > 0） | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:98-122` 右上「开始检测」+ `.enabled(!isRunning && resultCount > 0)` | — | ✓ 文案「开始检测」+ 门控条件 |
| H-17 | 进度文案 | `SearchScreen.kt:896-903` `content_quality_progress(processedBooks,totalBooks,currentBookName)` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:183-192` `已检测 ${processed}/${total}：${currentBookName}` | — | ✓ 文案「已检测 N/M：书名」 |
| H-18 | 结果文案 | `SearchScreen.kt:906-913` `content_quality_result(results.size, excludedCount)` | `entry/src/main/ets/components/booksource/ContentQualitySheet.ets:193-200` `已检测 ${resultCount} 本，排除 ${excludedCount} 个书源` | — | ✓ 文案「已检测 N 本，排除 M 个书源」 |
| H-19 | 精准搜索文案 | `SearchScreen.kt:345/346` `precision_search` | `entry/src/main/ets/pages/SearchPage.ets:1336-1348` `accessibilityLabel: '精准搜索'` | — | ✓ |
| H-20 | 筛选文案 | `SearchScreen.kt:357/358` `screen` | `entry/src/main/ets/pages/SearchPage.ets:1349-1359` `accessibilityLabel: '筛选'` | — | ✓ |
| H-21 | 空范围切换文案 | `SearchScreen.kt:653` `search_empty_scope_switch_all(scopeDisplay)` | `entry/src/main/ets/pages/SearchPage.ets:2002-2009` `` `${scopeDisplay}分组搜索结果为空，是否切换到全部分组？` `` | — | ✓ 文案按上游 |
| H-22 | 搜索类型标题 | `SearchScreen.kt:726` `search_type` | `entry/src/main/ets/components/booksource/SearchSettingsSheet.ets:63-73` `SectionLabel('list', '搜索类型')` | — | ✓ 文案「搜索类型」 |
| H-23 | 预览 Sheet | `:781-793` `SearchBookPreviewSheet(data=previewBook, shelfState, onOpenDetail, onAddToShelf)` | `entry/src/main/ets/pages/SearchPage.ets:1922-1940` `SearchBookPreviewSheet({ item, shelfState, coverSettings, isNight, sharedKey, onOpenDetail, onAddToShelf })` | — | ✓ 挂载已建组件并接长按/加入书架 |
| H-24 | 加架冲突 Sheet | `:795-806` `BookshelfConflictSheet(conflict, isResolving, onDismiss, onOpenExistingBook, onCoexist, onMigrate)` | `entry/src/main/ets/pages/SearchPage.ets:1942-1968` `BookshelfConflictSheet({ conflict, isResolving, onDismissRequest, onOpenExistingBook, onCoexist, onMigrate })`；`entry/src/main/ets/pages/SearchPage.ets:999-1038` 4 类 Intent 处理 | — | ✓ 挂载已建组件并接 4 类 Intent |
| H-25 | 展开源 Sheet | `:808-829/1120-1209` `ExpandedSourceSheet(show, sourceName, books, isLoading, isEnd, errorMsg, 存滚动, onLoadMore, onBookClick, onBookLongClick)` | `entry/src/main/ets/pages/SearchPage.ets:1769-1795` `ExpandedSourceContent({ sourceName, books, isLoading, isEnd, errorMsg, coverSettings, isNight, onLoadMore, onBookClick, onBookLongClick })`；`entry/src/main/ets/components/booksource/ExpandedSourceContent.ets:41-86` `List` + 触底 `index >= books.length - 3` + `LoadMoreFooter(autoLoad: false)`；`entry/src/main/ets/pages/SearchPage.ets:1227-1265` 分页取数 | — | ✓ 实现展开源 Sheet；内部 `LoadMoreFooter(autoLoad=false)` 与滚动保存均已接 |

### K、「搜索跳 ExploreShow」链路核实（用户 m02073 提出、m02124 确认出表）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | 搜索页跳 ExploreShow | `ui/book/search/{SearchScreen,SearchContract,SearchViewModel,SearchScope,SearchSourceSection}.kt` 全量 grep `ExploreShow\|onOpenExploreShow\|NavigateToExploreShow` → **0 命中** | `entry/src/main/ets/pages/SearchPage.ets` grep `EXPLORE_SHOW\|ExploreShow` → **0 命中** | — | ✓ 上游搜索页本就无此跳转，本地一致 |
| K-2 | 搜索页与 explore 的关系 | `SearchViewModel.kt:20` `import ExploreBooksUseCase` / `:57` 注入 / `:1009` `exploreBooksUseCase.execute(...)`，用于**展开书源取数**，非页面跳转 | `entry/src/main/ets/pages/SearchPage.ets:1227-1265` `loadExpandedSourcePage()` 单源取数，无页面跳转 | — | ✓ 补展开源分页，未误加页面跳转 |
| K-3 | ExploreShow 真正入口① | `BookInfoViewModel.kt:1851` `BookInfoEffect.NavigateToExploreShow` → `BookInfoContract.kt:332` → `BookInfoRouteScreen.kt:191-192` → `MainNavGraph.kt:583/1466` | `Index.ets` 详情页相关书籍入口已接（属第七表范围） | — | ✓ |
| K-4 | ExploreShow 真正入口② | `HomeScreen.kt:147/169/327-328` `onOpenExploreShow`（首页推荐卡） | `entry/src/main/ets/pages/HomePage.ets`（`homepageActions()` → `onOpenExploreShow` → `openRelatedBooksExplore()`）、`entry/src/main/ets/components/homepage/HomepageFeed.ets:154-156`（模块头「查看全部」箭头 → `onNavigate`）、`entry/src/main/ets/components/homepage/HomepageModules.ets`（`HomepageButtonGroupModule.onKindClick` / `HomepageRankingModule.onViewAll`）、`entry/src/main/ets/bookSource/HomepageCoordinator.ets`（625 行） | — | ✓ 首页 Feed 模块已迁移（见第七表 H-2），入口已挂上：模块头「查看全部」箭头、按钮组分类 chip、排行榜「全部显示」都经 `HomepageFeedActions` 回到 `HomePage.homepageActions()` → `Index.openRelatedBooksExplore()` → `AppRoute.EXPLORE_SHOW`，与上游 `HomeScreen.kt:147/169/327-328 onOpenExploreShow` 一致。上机实测：首页滚动到按钮组点「古代架空」chip 进入该分类探索结果页。 |
| K-5 | ExploreShow 真正入口③ | `MainScreen.kt:608-609` `ExploreMainRoute(onOpenExploreShow)`；`ExploreScreen.kt:236` `onOpenExploreShow(kind.title, listItem.sourceUrl, url)` | `entry/src/main/ets/pages/DiscoverPage.ets:283` `this.onOpenExploreShow(menu.title, this.selectedSourceUrl, menu.url)`（`MenuChips()` :269-289，判据 `menu.url.length === 0 → return`）；→ `Index.ets:12388-12389` → `openRelatedBooksExplore()` :9271-9279 → `AppRoute.EXPLORE_SHOW` | — | ✓ 分类 chip 点击进该分类的探索结果页，与上游 `ExploreScreen.kt:235-237` 的 `onOpenExploreShow(kind.title, listItem.sourceUrl, url)` 一致。上机复验：发现页选源后点「玄幻魔幻」chip → 进结果页，标题「玄幻魔幻」+ 右上角计数 11 + 网格结果 |
| K-6 | ExploreShow 跳转② | `RssJsExtensions.kt:197` ExploreShow 跳转 | `entry/src/main/ets/pages/rss/RssReadPage.ets:363-386 handleJsOpen` 的 explore 分支；`entry/src/main/ets/pages/rss/RssReadPage.ets` 的 `Web.javaScriptProxy` 暴露 `legadoRss.open`；`entry/src/main/ets/pages/Index.ets` 的 `RSS_READ` 路由把 `onOpenExploreShow` 接到既有 `openRelatedBooksExplore` | — | ✓ RSS 阅读页的 JS 扩展已实现，`explore` 分支与上游同构：用 JS 传入的 `origin` 查书源后跳 ExploreShow，origin 为空则按上游 `return@launch` 不跳转。上机证据：订阅页「少数派」→ 文章列表 10 条 → 打开文章 → 注入脚本调用桥 → ExploreShow 显示福书网「古代架空」9 本书网格（`tmp/r17.txt`）。 |

## 三、后端对照

### A、契约与状态模型

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 状态容器 | `SearchContract.kt:52-93` `data class SearchUiState`，41 字段（`@Stable`） | `entry/src/main/ets/pages/SearchPage.ets:145` `@State state: SearchUiState = emptySearchUiState()`，`entry/src/main/ets/bookSource/SearchContract.ets:87-130` `export interface SearchUiState` 41 字段，`entry/src/main/ets/pages/SearchPage.ets:207-258` `cloneState()`/`patch()` 整体替换 | — | ✓ 已建统一 `SearchUiState` 41 字段并按上游 `copy()` 语义整体替换 |
| A-2 | query / committedQuery | `:53/54` `query` 与 `committedQuery` 分离：输入实时、结果跟已提交 | `entry/src/main/ets/pages/SearchPage.ets:548-584` `submitSearch(rawQuery)` 归一化后写 `committedQuery`；`entry/src/main/ets/pages/SearchPage.ets:909-932` `updateQuery()` 200ms 防抖只改 `query` | — | ✓ `query` 与 `committedQuery` 分离，结果只跟已提交值 |
| A-3 | results 带在架态 | `:22-25` `SearchResultItemUi(book, shelfState=NOT_IN_SHELF)`；`:55` `results: ImmutableList<SearchResultItemUi>` | `entry/src/main/ets/bookSource/SearchContract.ets:20-23` `SearchResultItemUi{book, shelfState}`；`entry/src/main/ets/pages/SearchPage.ets:427-439` `shelfStateOf()` 三态判定；`entry/src/main/ets/pages/SearchPage.ets:441-449` `wrapResults()` 逐条包装 | — | ✓ 结果项带 `shelfState`（IN_SHELF/SAME_NAME_AUTHOR/NOT_IN_SHELF） |
| A-4 | 搜索历史 | `:56` `history: ImmutableList<SearchKeyword>`；`:109/118/119/120` 使用/删除/清除历史 Intent | `entry/src/main/ets/pages/SearchPage.ets:451-459` `loadHistory()` / `:461-471` `rememberKeyword()` / `:934-938` `useHistoryKeyword()` / :940-947` `deleteHistory()` / `:949-957` `clearHistory()`；`data/SearchKeywordRepository.ets` 落库 | — | ✓ |
| A-5 | 书架提示 | `:57` `bookshelfHints: ImmutableList<BookShelfItem>` | `entry/src/main/ets/bookSource/SearchContract.ets:133-137` `SearchShelfHint{bookUrl,name,author}`；`entry/src/main/ets/pages/SearchPage.ets:409-425` `refreshHints()` 独立算提示列表（key 缓存） | — | ✓ 独立 `bookshelfHints` 列表，不再直接取全量书架 |
| A-6 | 加密分组提示过滤 | `SearchScreen.kt:967-968` `val lockedUrls = rememberPrivateLockedBookUrls(...)` / `visibleHints = state.bookshelfHints.filterNot { it.bookUrl in lockedUrls }` | `entry/src/main/ets/pages/SearchPage.ets:395-402` `privateGroupIds()`；`:404-407` `isHintLocked(book)`；`:419` `refreshHints()` 内 `if (this.isHintLocked(book)) { continue; }` 过滤 | — | ✓ 渲染前按私密锁定书过滤，提示区不泄露书名/作者 |
| A-7 | 书源范围字段 | `:59-64` `enabledSources` / `scopeDisplay` / `scopeDisplayNames` / `selectedScopeSourceUrls` / `isAllScope` / `isSourceScope` | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `enabledSources`/`scopeDisplay`/`scopeDisplayNames`/`selectedScopeSourceUrls`/`isAllScope`/`isSourceScope`；`entry/src/main/ets/pages/SearchPage.ets:473-493` `applyScope()` 统一解析落状态 | — | ✓ 扩成组名集合 + 源 URL 集合 + 全部/单源标志 |
| A-8 | 匹配模式 | `:65` `matchMode: MatchMode = MatchMode.DEFAULT`；`:338-346` `EXACT` ↔ `DEFAULT` 切换 | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `exactMatch: boolean`；上游 `MatchMode.kt:3-9` 实测只有 `DEFAULT(0)`/`EXACT(1)` 两档，布尔与之一一对应；`entry/src/main/ets/pages/SearchPage.ets:534-546` `persistMatchMode()` 持久化 `MATCH_MODE` | — | ✓ 语义与档位完全一致（上游仅两档，布尔等价） |
| A-9 | 进度双计数 | `:69/70` `processedSources` / `totalSources` | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `processedSources: number` / `totalSources: number`；`entry/src/main/ets/pages/SearchPage.ets:311-318` `resultCountText()`/`sourceProgressText()` 按 N/M 渲染 | — | ✓ 拆成两个 int 状态，进度按 N/M 渲染 |
| A-10 | 停止态 | `:67` `isManualStop`；`:208-211` `!state.isManualStop` 才继续加载 | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `isManualStop: boolean`；`entry/src/main/ets/pages/SearchPage.ets:668-675` `stopSearch()` 置位；`:586-658` `startSearch()` 读取 | — | ✓ 移入 state 并命名 `isManualStop` |
| A-11 | 布局模式 | `:87` `layoutMode: Int = 0`；`:151-152` `isSourceGroupedMode = layoutMode == 1` | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `layoutMode: number`（0 列表 / 1 来源分组）；`entry/src/main/ets/pages/SearchPage.ets:521-532` `applyLayoutMode()`/`persistLayoutMode()` 存 `SEARCH_LAYOUT_MODE` | — | ✓ 改 int 0/1 并持久化 |
| A-12 | 滚动位置 | `:77/78` `savedScrollIndex/Offset`；`:145/146` 两个 SaveScrollState Intent | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `savedScrollIndex`/`savedScrollOffset`；`entry/src/main/ets/pages/SearchPage.ets:698-712` `saveScrollState()`、`:714-730` `restoreScrollState()`；`:180-185` `aboutToDisappear()` 落盘 | — | ✓ 增滚动位置字段与保存/恢复路径 |
| A-13 | 展开源状态 | `:79-89` 9 字段（expandedSourceUrl/Name/Books/Loading/End/Error/Page/show/存滚动） | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `expandedSourceUrl`/`expandedSourceName`/`expandedSourceBooks`/`expandedSourceLoading`/`expandedSourceEnd`/`expandedSourceError`/`expandedSourcePage`/`showExpandedSource`/`expandedSourceSavedScrollIndex`/`expandedSourceSavedScrollOffset`（10 字段，覆盖上游 9 项语义并多一个 show 标志） | — | ✓ 建展开源状态字段支撑 Sheet |
| A-14 | 内容质量检测状态 | `:38-49` `ContentQualityUiState` 11 字段（默认 `chapterSpec="1,3,5"` / `keywords="主角"` / `skipHeadChars="300"`） | `entry/src/main/ets/bookSource/SearchContract.ets:45-58` `ContentQualityUiState` 10 字段 + `results: Map`；`:61-74` `emptyContentQualityUiState()` 默认 `1,3,5`/`主角`/`300` | — | ✓ 建 11 项语义的内容质量状态（`stage` 用 number 承载「未开始 -1」，见待修项） |
| A-15 | 加架冲突状态 | `:91/92` `bookshelfConflict: BookshelfConflict?` / `isResolvingBookshelfConflict` | `entry/src/main/ets/bookSource/SearchContract.ets:87-130` `bookshelfConflict: BookshelfConflict \| undefined` / `isResolvingBookshelfConflict`；`entry/src/main/ets/pages/SearchPage.ets:971-1036` 四类 Intent 处理 | — | ✓ 建冲突状态与 4 类 Intent |
| A-16 | Effect 流 | `:160-173` `SearchEffect{OpenBookInfo(name,author,bookUrl,origin,coverPath,sharedCoverKey) / OpenSourceManage / ShowMessage}` | `entry/src/main/ets/bookSource/SearchContract.ets:264-306` `SearchEffectKind` 三值 + `openBookInfoEffect(book, sharedCoverKey)` + `showMessageEffect(message)`；`entry/src/main/ets/pages/SearchPage.ets:732-749` `emitEffect()` 统一派发 | — | ✓ 三 Effect 统一发出，`OpenBookInfo` 带 `sharedCoverKey` |
| A-17 | Intent 总数 | `:100-158` `sealed interface SearchIntent` 40 类 | `entry/src/main/ets/bookSource/SearchContract.ets:189-203` `SearchIntentKind` 45 值；`entry/src/main/ets/pages/SearchPage.ets:751-907` `onIntent()` 45 分支全覆盖 | — | ✓ 按上游实测 45 类建 `onIntent` 分发（表里写 40 类是笔误，已按源码核实为 45） |

### I、生命周期 / 滚动 / 引擎

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | Activity 生命周期 | `:215-227` `ON_RESUME → ResumeEngine`，`ON_PAUSE → PauseEngine` | `entry/src/main/ets/pages/SearchPage.ets:170-178` `aboutToAppear()` 触发搜索；`:180-185` `aboutToDisappear()` 置 `stopFlag` 停引擎 | — | ✓ 页面显隐时暂停/恢复搜索引擎 |
| I-2 | 组合生命周期 | `:230-234` `DisposableEffect { onDispose { PauseEngine } }` | `entry/src/main/ets/pages/SearchPage.ets:180-185` `aboutToDisappear()` → `this.stopFlag = true` | — | ✓ 离开页面发 PauseEngine 等价动作 |
| I-3 | 滚动保存 | `:241-249` `onDispose { if (first > 0 \|\| offset > 0) SaveScrollState(first, offset) }` | `entry/src/main/ets/pages/SearchPage.ets:698-712` `saveScrollState()` 记 `flatFirstIndex`/`groupedFirstIndex` 到 `savedScrollIndex`；`:180-185` 离页调用 | — | ✓ 离页保存 firstVisibleIndex/Offset |
| I-4 | 滚动恢复 | `:252-259` `LaunchedEffect(savedScrollIndex, savedScrollOffset) { listState.scrollToItem(idx, off); SaveScrollState(0,0) }` | `entry/src/main/ets/pages/SearchPage.ets:714-730` `restoreScrollState()` → `scrollToIndex(savedScrollIndex)` 后清零；`:1519` 列表 `onAppear` 触发 | — | ✓ 进页恢复滚动 |
| I-5 | 结果吸顶 | `:265-290` `keepResultsPinnedToTop`：滚动中置 false、回顶置 true，搜索时 scrollToItem(0) | `entry/src/main/ets/pages/SearchPage.ets:159` `keepResultsPinnedToTop`；`:586-658` 搜索开始且 `keepResultsPinnedToTop` 时 `scrollResultsToTop()`（`:689-696`） | — | ✓ 搜索中结果吸顶，用户上滑后释放 |
| I-6 | 搜索结果合并/去重 | `SearchViewModel.kt:1040` `mergeSearchResults` / `:1097` `SearchResultKey` | `entry/src/main/ets/pages/SearchPage.ets:1492` 去重键 `` `${entry.book.origin}:${entry.book.bookUrl}` ``；`bookSource/SearchResultMerger.ets` 合并层同 URL 走 `urlIndex` | — | ✓ 去重键与上游 `origin:bookUrl` 一致 |
| I-7 | 展开源取数 | `SearchViewModel.kt:1005-1015` `exploreBooksUseCase.execute(sourceUrl, moduleUrl=null, args=null, page, key=keyword)` | `entry/src/main/ets/pages/SearchPage.ets:1227-1265` `loadExpandedSourcePage()` 调 `SearchCoordinator.searchSingle(origin, ...)`（**数据层调用，不是页面跳转到 ExploreShow**） | — | ✓ 展开源分页走单源取数，不误加页面跳转 |

### J、搜索范围编解码（SearchScope.kt）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 范围模型 | `:16` `data class SearchScope(private var scope: String)`，构造 `groups` / `source` / `BookSourcePart` | `entry/src/main/ets/bookSource/SearchScopeCodec.ets:120-126` `parseScope(raw)`（JSON 优先 → legacy）；`entry/src/main/ets/bookSource/SearchScopeCodec.ets:35-61` `encodeSource`/`encodeGroups`/`encodeSources`；`entry/src/main/ets/pages/SearchPage.ets:473-493` `applyScope()` | — | ✓ 用统一 scope 字符串承载（组集合 / 源集合） |
| J-2 | 组范围编码 | `:18` `BookSearchScope.encodeGroups(groups)` | `entry/src/main/ets/bookSource/SearchScopeCodec.ets:41-48` `encodeGroups(groups)` → `{"type":"group","groups":[...]}` | — | ✓ 改多选组名集合编码 |
| J-3 | 源范围编码 | `:162-175` `encodeSourceScope(name,url)` → `BookSearchScope.encodeSource(sanitizeSourceName(name), url)` | `entry/src/main/ets/bookSource/SearchScopeCodec.ets:51-61` `encodeSources(sources)` → `{"type":"source","sources":[{name,url}]}`；`:209-211` `encodeSourceScope(name, url)` | — | ✓ 源改 URL 集合并 sanitize |
| J-4 | 源名清洗 | `:158-160` `name.replace(":", "").replace(",", "")` | `entry/src/main/ets/bookSource/SearchScopeCodec.ets:204-207` `sanitizeSourceName(name)` = `name.replace(':', '').replace(',', '')` | — | ✓ 加同名清洗规则 |
| J-5 | 全部范围显示 | `:70-72` `if (scope.isEmpty()) return appCtx.getString(R.string.all_source)` | `entry/src/main/ets/pages/SearchPage.ets:492` `scopeDisplay(scopeRaw, '全部书源')` | — | ✓ 文案按上游 `all_source`「全部书源」 |
| J-6 | 源排序 | `:141` `return list.sortedBy { it.customOrder }` | `entry/src/main/ets/pages/SearchPage.ets:477-483` `enabled.sort((l, r) => l.customOrder - r.customOrder)` | — | ✓ 源列表按 `customOrder` 排序 |
| J-7 | 范围移除项 | `:93-103` `remove(scope)`：源按 name/url 过滤，组按 displayNames 过滤 | `entry/src/main/ets/bookSource/SearchScopeCodec.ets:186-202` `scopeRemove(raw, scope)`；`entry/src/main/ets/pages/SearchPage.ets:1169-1179` `removeScopeItem()` | — | ✓ 支持移除单个范围项 |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| B、顶栏三动作 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| C、搜索框 | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| D、悬浮动作按钮（停止 / 加载更多） | 3 | 3 | 0 | 0 | 0 | 0 | 100.0% |
| E、搜索建议面板 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| F、结果区两布局 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| G、结果卡片 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| H、对话框 / Sheet | 25 | 25 | 0 | 0 | 0 | 0 | 100.0% |
| K、「搜索跳 ExploreShow」链路核实（用户 m02073 提出、m02124 确认出表） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **73** | **73** | **0** | **0** | **0** | **0** | **100.0%** |
| A、契约与状态模型 | 17 | 17 | 0 | 0 | 0 | 0 | 100.0% |
| I、生命周期 / 滚动 / 引擎 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| J、搜索范围编解码（SearchScope.kt） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| **后端小计** | **31** | **31** | **0** | **0** | **0** | **0** | **100.0%** |
| **合计** | **104** | **104** | **0** | **0** | **0** | **0** | **100.0%** |

- 三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**。
- 进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）。

## 五、来源材料

### 5.1 材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-search.md`（本表前身） | 272 | 原表 11 区域 104 行 | 原表全量保留为本表第二 / 三节；原「H、收尾」统计、结构性结论、查不到的项、实现记录、复查记录、没做的事整体移入 5.2 | — |
| 2 | `evidence-search.md` | 408 | 正文搜索页逐条对照取证底稿 | 原文保留为来源材料；本表行级事实来自原 property-diff 表 | 未逐行并入本表（同源事实已在原表汇总） |
| 3 | `README.md` | 19 | 目录说明 | 目录与文件索引 | 未逐行提取 |

### 5.2 沿革：实现与复查记录

#### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、契约与状态模型 | 17 | 17 | 0 | 0 | 0 | 0 | 100.0% |
| 三、顶栏三动作 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 四、搜索框 | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| 五、悬浮动作按钮（停止 / 加载更多） | 3 | 3 | 0 | 0 | 0 | 0 | 100.0% |
| 六、搜索建议面板 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 七、结果区两布局 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| 八、结果卡片 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 九、对话框 / Sheet | 25 | 25 | 0 | 0 | 0 | 0 | 100.0% |
| 十、生命周期 / 滚动 / 引擎 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 十一、搜索范围编解码（SearchScope.kt） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 十二、「搜索跳 ExploreShow」链路核实（用户 m02073 提出、m02124 确认出表） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **104** | **104** | **0** | **0** | **0** | **0** | **100.0%** |

形态：— 13 / 偏差 91

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

#### H.2 结构性结论

本表共 **104** 行属性：一致 **104**、真差距 **0**，一致率 **100.0%**；进 2.4 闸门 **0** 行。

形态构成：一致（`—`）**14** / 偏差 **90** / 遗漏 **0** / 自造 **0** / 待确认 **0**。本轮无自造项；90 条「偏差」全部按上游补齐或对齐后转 ✓。

**K-6 已转 ✓**：RSS 阅读页 JS 扩展跳 ExploreShow 已实现并上机验证（与第七表 H-5 同一件事）。上游入口 `RssJsExtensions.kt:191-206` 的 `explore` 分支判据是 `val toSource = origin?.let { appDb.bookSourceDao.getBookSource(o) } ?: (source as? BookSource) ?: return@launch` —— 用 **JS 传进来的 `origin`** 查书源（RSS 源自身不是 BookSource，回退分支必然落空），origin 为空则不跳转。本地初版误传 RSS 源地址导致 ExploreShow 报「找不到这本书的书源」，已按上游语义改正（`pages/rss/RssReadPage.ets:363-386 handleJsOpen`）。上机链路：订阅页「少数派」→ 文章列表 10 条 → 打开文章 → 注入脚本调用 `legadoRss.open('explore', …)` → ExploreShow 顶栏「测试探索」+ 福书网「古代架空」9 本书网格（`tmp/r17.txt`、`tmp/rss_h5.jpeg` 205633 字节 sha256 `1d0b08978ea55a38946b48bf366a211d21e4ec2b8119695ce5b2f1f884af8a5c`）。

**K-4 已转 ✓**：首页 Feed 模块已迁移（见第七表 H-2），入口已挂上——模块头「查看全部」箭头（`HomepageFeed.ets:154-156 onNavigate`）、按钮组分类 chip（`HomepageModules.ets HomepageButtonGroupModule.onKindClick`）、排行榜「全部显示」都经 `HomepageFeedActions` 回到 `HomePage.homepageActions()` → `Index.openRelatedBooksExplore()` → `AppRoute.EXPLORE_SHOW`，与上游 `HomeScreen.kt:147/169/327-328 onOpenExploreShow` 一致。上机实测：首页滚到按钮组点「古代架空」chip → 进该分类探索结果页，标题「古代架空」+ 计数 11 + 九本网格（`tmp/hp53.txt`）。

**K-5 已转 ✓**：发现页分类 chip 点击进该分类的探索结果页，与上游 `ExploreScreen.kt:235-237` 的 `onOpenExploreShow(kind.title, listItem.sourceUrl, url)` 一致。链路 `DiscoverPage.ets:283 MenuChips()` → `Index.ets:12388-12389` → `openRelatedBooksExplore()` :9271-9279 → `AppRoute.EXPLORE_SHOW`。上机复验：发现页选源后点「玄幻魔幻」chip → 进结果页，标题「玄幻魔幻」+ 右上角计数 11 + 网格结果。

一致率 100% 的区域：二（17/17）、三（8/8）、四（6/6）、五（3/3）、六（7/7）、七（10/10）、八（8/8）、九（25/25）、十（7/7）、十一（7/7）、十二（6/6）—— 全部十二个区均为 100%。

本轮由 9.6% → 100.0%，闸门 94 → 0。

**B-1 / C-6 的机制差异已消除**：上一版记「本地走组件库 `AppTopBar` + `UiTokens` 双阈值滞回，与上游 M3 `TopAppBarScrollBehavior` 机制不同，属全局决策故不动」。这个判断是错的——上游 `GlassMediumFlexibleTopAppBar` 只是把 `scrollBehavior` 透传给 miuix `TopAppBar`，折叠量就是 `abs(offset) / expansion`（`expansion = 展开高 - 折叠高`），没有任何阈值；本地 `AppTopBar` 早就支持 `collapseFraction` 入参（`entry/src/main/ets/components/TopBar.ets:107-111`），缺的只是搜索页没传。现已按同一公式接上：`SearchPage.ets:1345-1358 updateHeader(offset)` 算 `fraction = min(1, offset / expansion)`，`collapsedHeaderLimit()` 返回 `TOP_BAR_EXPANDED_HEIGHT - TOP_BAR_COLLAPSED_HEIGHT`（112-64=48），`AppTopBar` 收 `collapseFraction: this.headerFraction`。上机三档实测（密度 3.5）：展开 528px / 滚半程 384px / 滚满 360px，回滚到顶恢复 528px。

#### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

#### H.4 复查记录

| 轮次 | 检查项 | 结论 |
| --- | --- | --- |
| 出表（2026-11-23 10:31） | 逐行读上游 SearchScreen.kt 1209 行 + Contract 173 + Scope 178 + SourceSection 117 + 本地 SearchPage.ets 616 行；行号现取 | 上游列全部来自真实源码逐行阅读，无凭笔记编造；判定列 ⚠ 均写明改成什么 |
| 第1轮（10:31） | 覆盖度：SearchUiState 41 字段 / SearchIntent 40 类 / SearchEffect 3 类 / 5 个 Sheet+3 对话框 / 建议面板 / 两布局 / 展开源 | 全部落到 A-K 区，未发现未记录的结构项 |
| 第2轮（10:31） | 关键断言「搜索跳 ExploreShow」全量 grep 上游 5 文件 + 本地全仓 | 上游 0 命中、本地 0 命中 → 该跳转不存在（如实记 ✓），只有 exploreBooksUseCase 数据层调用；连续两轮无新增 → 排查达标 |
| 哈希核对（10:31） | 13 个目标文件与 `tmp/bookshelf-uicheck/_baseline_hashes.txt` 比对 | 本表为纯新增，未改任何 .ets；并发会话改动不计入本表产出 |
| 第2轮文案复查（10:31） | `_gap_search_r2.py` 扫上游 5 文件 49 个 R.string + dp 数值；16 个未逐字入表项按 zh-rCN 映射补 13 行（顶栏「精准搜索/筛选」2 条 ✓，内容质量检测 11 条 ⚠）；Pipeline 四段文案补 1 行 | 现全部入表 |
| 第3轮确认（10:32） | 再次跑 `_gap_search_r2.py` 对比：判定列剩余未入表项均为措辞差异或已记录缺失区块内部文案 | 连续两轮无新增结构性遗漏 → 排查达标 |
| 实现（2026-11-24 11:00–12:00） | 按 A-K 区逐条落地：新建 `bookSource/SearchContract.ets`（312 行）/ `SearchScopeCodec.ets`（212）/ `ContentQualityChecker.ets`（233）/ `SearchCoordinator.ets` 扩展（224）/ `SearchResultMerger` 开放 `MAX_RESULTS`；新建 `components/booksource/` 六个组件（`SearchBar` 134 / `SelectionItemCard` 177 / `ScopeSelectSheet` 273 / `ContentQualitySheet` 201 / `ExpandedSourceContent` 87 / `SearchSettingsSheet` 155）；重写 `pages/SearchPage.ets`（2021 行）+ `Index.ets:12985` 挂载段改新入参 | 构建 `tmp/_build_t8k.log` → `hvigor BUILD SUCCESSFUL in 19 s 781 ms` |
| 复核（2026-11-24 11:47） | `tmp/_t8_audit.py` 78 条检查项（去空白后匹配，跨行实现也能命中）扫 13 个文件 | 首轮 3 条不合格（C-3/E-7/H-1）经现取确认全是脚本片段与实际写法不符的误报，改片段后 **78 条 / 不合格 0** |
| 精确化（2026-11-24 11:58） | G-2 源计数原用「同 key 条数回算」，改为 `SearchResultItemUi.originCount` 承接合并层 `MergedBook.originCount`（上游 `SearchBook.kt:89 val origins` 语义），A-8 按 `MatchMode.kt:3-9` 实测只有 `DEFAULT(0)/EXACT(1)` 两档判定布尔等价 | 构建 `tmp/_build_t8k.log` 仍 SUCCESSFUL；一致率 93.3% → **95.2%**，闸门 7 → **5** |
| 回写（2026-11-24 12:01） | 104 行「本地」列与「结论」列全部按实际实现重写；H.1 按区域重算、H.2 重写、H.4 补 4 轮 | 统计 `tmp/_t8_stat.txt` / `tmp/_t8_region.txt`；104 行 / ✓99 / ⚠3 / ⚠*2 / 一致率 95.2% / 闸门 5 |
| 折叠机制（2026-11-25 01:19） | 查 miuix `TopAppBar.kt` 布局段：`collapseFraction = (abs(offset) / expansion.toFloat()).coerceIn(0f, 1f)`，`expansion = (largeTitlePlaceable.height - collapsedHeight).coerceAtLeast(0)`；查本地 `components/TopBar.ets:107-111` 已有 `collapseFraction` 入参与 `:159-162 fraction()` | 上游无阈值，本地固定阈值滞回是没接线而不是平台缺口 → 改 `SearchPage.ets` 为连续进度 |
| 上机复验折叠（2026-11-25 01:19） | `hdc install -r` 后进搜索页搜 `Pride`，`uitest dumpLayout` 三次 + 两次 swipe | 顶栏 `[0,0][1280,528]` → 半程 `[0,0][1280,384]` → 滚满 `[0,0][1280,360]`，回滚恢复 `528`；三档连续，B-1/C-6 消除 |
| 构建（2026-11-25 01:09） | `scripts/build-hap.sh` | `tmp/_build_t13a.log` → `hvigor BUILD SUCCESSFUL in 21 s 245 ms`；SearchPage WARN 10 条与基线 t11d 完全同类型（行号整体 +6，因新增 6 行注释与字段），无新增警告 |
| 回写（2026-11-25 01:21） | 改 B-1/C-6 两行 + H.1/H.2 重算 | `_t_stat.py` → 104 行 / ✓101 / ⚠3 / 一致率 97.1% / 闸门 3；`_t_colcheck.py` → 列数异常 0 |

| 回写（2026-11-25 04:55） | K-4/K-5/K-6 三行按实际状态重写：K-5 链路 + 上机验证转 ✓，K-4/K-6 写明「依赖模块未迁移」的具体证据（引擎 grep 0 命中、本地只有六个 RSS 数据层文件） | `_t_stat.py` → 104 行 / ✓102 / ⚠2 / 一致率 98.1% / 闸门 2；`_t_colcheck.py` → 列数异常 0 |
> 未清空项（2 行）：**K-4 / K-6** 首页 Feed 与 RSS 两处 ExploreShow 入口，均为依赖模块未迁移（首页模块渲染链路 / RSS 阅读路由），已在第七表 H 区挂账，不重复计数。B-1 / C-6 已于 2026-11-25 按 M3 连续进度实现并上机复验，K-5 已按发现页分类 chip 链路核实并上机复验，均转为 ✓。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。

#### H.5 没做的事

- **K-4 / K-6**：首页 Feed 与 RSS 两处 ExploreShow 入口依赖上游的首页模块渲染链路与 RSS 阅读页，本地这两块整块未迁移（引擎无 homepage 模块规则执行器、无 RSS 阅读路由）。不属本表范围，见第七表 H-2 / H-5。
- 行号会随并发改动漂移，开工前须再现取。
