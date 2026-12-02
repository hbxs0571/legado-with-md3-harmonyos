# 正文搜索页逐条对照（本地 ArkTS vs 上游 Android Kotlin）

- 本地仓库：`N:/HarmonyProjects/legado-with-md3-harmonyos`，HEAD `c0e6e9b`
- 本地文件：`entry/src/main/ets/pages/ReaderSearchPage.ets`（513 行）
- 上游仓库：`N:/HarmonyProjects/legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`
- 上游相关文件：`ui/book/searchContent/SearchContentScreen.kt`(520 行)、`SearchContentViewModel.kt`(295 行)、`SearchResult.kt`(92 行)、`SearchContentResult.kt`(44 行)、`data/repository/SearchContentRepository.kt`(321 行)、`ui/widget/components/SearchBar.kt`(156 行)

---

## 1. 顶栏结构

### 上游事实
- 页面骨架是 `AppScaffold`（`app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:193`），顶栏组件是 **`GlassMediumFlexibleTopAppBar`**（`SearchContentScreen.kt:197`），并传入 `scrollBehavior = scrollBehavior`（`SearchContentScreen.kt:221`，`scrollBehavior` 由 `GlassTopAppBarDefaults.defaultScrollBehavior()` 在 `SearchContentScreen.kt:149` 创建）。
- 标题：`title = if (searchQuery.isNotBlank() && searchResults.isNotEmpty()) "共 \${searchResults.size} 条结果" else "搜索内容"`（`SearchContentScreen.kt:198-200`）。即「有非空查询词 **且** 已有结果」才显示条数，其余一律「搜索内容」。页面代码只传字符串，未指定 fontSize/fontWeight（字号字重由 M3 `TopAppBar`/`MediumFlexibleTopAppBar` 内部默认 title 样式提供，见 `ui/widget/components/topbar/GlassMediumFlexibleTopAppBar.kt:117-141` 与 `143-172` 两个分支）。
- 导航按钮：`navigationIcon = { TopBarNavigationButton(onClick = onBack) }`（`SearchContentScreen.kt:201`）。`TopBarNavigationButton` 默认 `imageVector = AppIcons.Back`、`contentDescription = stringResource(id = R.string.back)`（`ui/widget/components/topbar/TopBarButton.kt:303-309`），非 miuix 分支套 `modifier.padding(horizontal = 12.dp)`（`TopBarButton.kt:327`）。`AppIcons.Back` = `Icons.AutoMirrored.Filled.ArrowBack`（`ui/widget/components/icon/AppIcons.kt:80-82`）；中文文案「返回」（`app/src/main/res/values-zh-rCN/strings.xml:290`）。
- 右侧两个动作按钮，都是 `TopBarAnimatedActionButton`：
  1. `checked = replaceEnabled`，`iconChecked = Icons.Default.FindReplace`、`iconUnchecked = Icons.Default.FindReplace`，`activeText = "替换开启"`、`inactiveText = "替换关闭"`（`SearchContentScreen.kt:203-210`）；
  2. `checked = regexReplace`，`iconChecked = Icons.Default.Code`、`iconUnchecked = Icons.Default.Code`，`activeText = "正则开启"`、`inactiveText = "正则关闭"`（`SearchContentScreen.kt:212-219`）。
- 动作按钮尺寸/间距：`TopBarButtonStyle.Plain` 时按钮 40×40、图标 `MediumSeriesIconSize`；其余样式（默认 Tonal）按钮 `TopBarSeriesIconButtonSize = DpSize(36.dp, 36.dp)`、图标 `TopBarSeriesIconSize = 20.dp`（`TopBarButton.kt:93-108`，常量定义在 `ui/widget/components/button/series/SeriesIconButton.kt:52-55`）。actions 槽间距 `topBarActionSpacing()`：Plain 4.dp，其余 8.dp（`TopBarButton.kt:114-118`，由 `TopBarActionsRow` 的 `Arrangement.spacedBy(...)` 使用，`TopBarButton.kt:168-173`）。非 miuix 分支实际渲染 `AnimatedActionButtonCore(modifier.height(36.dp), iconSize = 20.dp, textStyle = LegadoTheme.typography.labelMedium, textStartPadding = 8.dp, ...)`，内层 `Row(Modifier.padding(horizontal = 8.dp))`（`TopBarButton.kt:458-468`、`510-515`）。
- 选中态颜色：`SeriesButton` 里 `selected -> selectedContainerColor`（默认 `primaryContainer`）、`selected -> selectedContentColor`（默认 `onPrimaryContainer`）（`SeriesIconButton.kt:97-114`），而 `TopBarButton.kt:504` 只覆写了 `contentColor = LegadoTheme.colorScheme.onSurface`，未覆写 selected 两色 → **选中时容器 primaryContainer、图标 onPrimaryContainer**。
- 选中时还会短暂显示文字：`AnimatedActionButtonCore` 里 `showText` 置真后 `delay(1000)` 自动隐藏（`ui/widget/components/button/series/AnimatedActionButtonCore.kt:46-54`），文字为 `activeText`/`inactiveText`。
- actions 右内边距：`GlassMediumFlexibleTopAppBar` 把 actions 包在 `Box(modifier = Modifier.padding(end = 12.dp))` 里（`GlassMediumFlexibleTopAppBar.kt:135-137`、`166-168`）。

### 本地事实
- 顶栏是自绘 `Row`（`entry/src/main/ets/pages/ReaderSearchPage.ets:317`），内含三个 `Image`，整体 `padding({ left: 16, right: 16, top: 14, bottom: 18 })`（`ReaderSearchPage.ets:327`）：
  - 返回：`Stack` 容器 `width(40).height(40)`、`borderRadius(22)`、背景 = 有自定义背景时 `Transparent`，否则纯黑 `'#0A0A0A'` / `themeColorSurfaceTertiary`（`ReaderSearchPage.ets:318-320`）；图标 `$r('app.media.reader_back')` 22×22、`fillColor('#E4E5EA')`（`ReaderSearchPage.ets:319`）。
  - 替换开关：`Image($r('app.media.profile_find_replace')).width(20).height(20)`，`fillColor(replaceEnabled ? themeColorAccent : themeColorTextSecondary)`，容器 `.width(38)`（`ReaderSearchPage.ets:322-324`）。
  - 正则开关：`Image($r('app.media.app_code')).width(18).height(18)`，`fillColor(regexMode ? themeColorAccent : themeColorTextSecondary)`，容器 `.width(42)`（`ReaderSearchPage.ets:325-326`）。
- 标题单独一行、在顶栏 Row 之下：`Text(query.trim().length > 0 && matches.length > 0 ? '共 N 条结果' : '搜索内容')`，`.fontSize(23).fontWeight(FontWeight.Bold).fontColor('#E5E6EA').alignSelf(ItemAlign.Start).margin({ left: 18, bottom: 12 })`（`ReaderSearchPage.ets:329-332`）。

### 差异
1. 组件形态：上游是 `GlassMediumFlexibleTopAppBar`（M3 顶栏 + scrollBehavior 折叠，`SearchContentScreen.kt:197/221`），本地是普通 `Row`（`ReaderSearchPage.ets:317`），没有滚动折叠、没有顶栏容器色/玻璃效果。
2. 返回按钮：上游 `Icons.AutoMirrored.Filled.ArrowBack`（`AppIcons.kt:82`）+ 36×36 容器 + `padding(horizontal = 12.dp)`（`TopBarButton.kt:99/327`）；本地 `app.media.reader_back` 22×22 + 40×40 圆角 22 容器（`ReaderSearchPage.ets:318-320`）。上游没有圆角容器色（Tonal 样式下是 36×36 的 `surfaceContainerLow`）。
3. 动作按钮文字：上游点按后会显示「替换开启/替换关闭」「正则开启/正则关闭」1 秒（`SearchContentScreen.kt:208-209/217-218` + `AnimatedActionButtonCore.kt:46-54`）；本地只有图标，没有任何文字反馈。
4. 选中态：上游是 **容器色 primaryContainer + 图标 onPrimaryContainer**（`SeriesIconButton.kt:97-114`），本地只把 `fillColor` 换成 `themeColorAccent`（默认 `'#3F5BD9'`，`ReaderSearchPage.ets:32/323/326`），没有选中容器背景。
5. 图标尺寸不统一：上游两个动作按钮图标都是 `20.dp`、容器都是 36×36（`TopBarButton.kt:102-108`）；本地替换图标 20×20、正则图标 18×18，容器宽分别是 38 和 42（`ReaderSearchPage.ets:322-326`）——两个按钮的图标尺寸与热区宽度都不一致。
6. 间距：上游 actions 间距 `topBarActionSpacing()` = 4.dp(Plain)/8.dp(其余)（`TopBarButton.kt:114-118`）；本地靠 `width(38)`/`width(42)` 硬编码，无统一间距常量。
7. 标题位置与样式：上游标题在顶栏组件内部（`SearchContentScreen.kt:198-200`，样式由组件默认提供）；本地标题是顶栏 Row 之后单独一行的 `Text`，`fontSize(23) + FontWeight.Bold`（`ReaderSearchPage.ets:331`）。上游顶栏没有「23 号加粗」这一显式设定。
8. 标题文案逻辑一致（都是「有查询词且有结果」才显示「共 N 条结果」），但本地 `matches` 被硬截断在 200 条（见第 4 节），所以本地的「共 N 条结果」永远不会超过 200。

---

## 2. 搜索框

### 上游事实
- 组件 `SearchBar`（`app/src/main/java/io/legado/app/ui/widget/components/SearchBar.kt:42-61`），关键默认值：`placeholder: String? = null`、`backgroundColor: Color = MaterialTheme.colorScheme.surfaceContainerLow`、`autoFocus: Boolean = true`、`leadingIcon` 默认 `AppIcon(modifier = Modifier.padding(horizontal = 12.dp), imageVector = AppIcons.Search)`（`SearchBar.kt:47-55`）。
- 占位文案：`val resolvedPlaceholder = placeholder ?: stringResource(R.string.search_placeholder)`（`SearchBar.kt:109`）。本页调用 `SearchBar` 时**没有传 placeholder**（`SearchContentScreen.kt:226-244` 只有 query/autoFocus/scrollState/onQueryChange/onSearch/trailingIcon），因此取资源：中文 `<string name="search_placeholder">搜索…</string>`（`app/src/main/res/values-zh-rCN/strings.xml:116`），英文 `Search…`（`app/src/main/res/values/strings.xml:144`），繁体 `搜尋…`（`values-zh-rHK/strings.xml:82`、`values-zh-rTW/strings.xml:84`）。
- **占位文案不含「本书」二字**，全文就是「搜索…」。
- autoFocus：`SearchBar.kt:74-84` 的 `LaunchedEffect(autoFocus)`，`autoFocus && !hasFocused` 时 `focusRequester.requestFocus()` + `keyboardController?.show()`（注释「某些情况下需要手动调用 show() 确保键盘弹出」）；`!autoFocus` 时 `clearFocus(force = true)` + `hide()`。本页 `autoFocus = autoFocus`（`SearchContentScreen.kt:228`）。
- 清除按钮：`trailingIcon` 里 `if (searchQuery.isNotEmpty()) SmallPlainButton(modifier = Modifier.padding(horizontal = 8.dp), onClick = { UpdateQuery("") }, icon = AppIcons.Close, contentDescription = stringResource(R.string.clear))`（`SearchContentScreen.kt:232-243`）。`AppIcons.Close` = `Icons.Default.Clear`（`AppIcons.kt:76-78`），中文描述「清除」（`values-zh-rCN/strings.xml:342`）；`SmallPlainButton` 尺寸 `SmallButtonSize = 32.dp`、图标 `smallIconSize = 18.dp`（`ui/widget/components/button/series/SmallPlainButton.kt:11-14`）。
- 高度/圆角/背景（非 miuix 分支）：`Surface(modifier = Modifier.fillMaxWidth().padding(bottom = 4.dp), shape = RoundedCornerShape(32.dp), color = resolvedBackgroundColor)`（`SearchBar.kt:132-138`），内部 `AppDenseTextField(backgroundColor = Color.Transparent)`（`SearchBar.kt:152`）；`AppDenseTextField` 非 miuix 最小高度 `48.dp`、内容内边距 `top 4 / bottom 4 / start 12 / end 12`（`ui/widget/components/AppTextField.kt:346`、`353-378`）。
- 搜索框整体水平内边距：`Box(modifier = Modifier.adaptiveHorizontalPadding())`（`SearchContentScreen.kt:223-225`），miuix 12.dp / 其余 16.dp（`ui/theme/AdaptivePadding.kt:12-15`）。

### 本地事实
- `Row()`（`ReaderSearchPage.ets:334`）：`AppSearchGlyph()`（`ReaderSearchPage.ets:335`，实现在 `508-513`：`Image($r('app.media.reader_search')).width(20).height(20).fillColor('#C9CAD2').width(30)`）+ `TextInput({ placeholder: '搜索本书…', text: this.query })`（`ReaderSearchPage.ets:336`）。
- TextInput 样式：`.fontSize(14).fontColor(themeColorTextPrimary).placeholderColor('#8C8E98').backgroundColor(Color.Transparent).layoutWeight(1).enterKeyType(EnterKeyType.Search)`，`onChange` → `scheduleSearch`，`onSubmit` → `submitSearch`（`ReaderSearchPage.ets:337-341`）。
- 清除按钮：`if (this.query.length > 0) Image($r('app.media.profile_close')).width(18).height(18).fillColor('#AEB0B9').width(30).onClick(() => this.scheduleSearch(''))`（`ReaderSearchPage.ets:342-345`）。
- 容器：`.padding({ left: 14, right: 10, top: 7, bottom: 7 }).backgroundColor(同顶栏规则).borderRadius(24).margin({ left: 16, right: 16 })`（`ReaderSearchPage.ets:346-347`）。
- 全文 `grep -n "autoFocus|FocusControl|requestFocus|focusOnTouch"` 在 `ReaderSearchPage.ets` **零命中**。

### 差异
1. **占位文案**：上游「搜索…」（`values-zh-rCN/strings.xml:116`，本页未传 placeholder），**不含「本书」二字**；本地「搜索本书…」（`ReaderSearchPage.ets:336`），**多出「本书」二字**。
2. **autoFocus**：上游默认 `true` 并在进入页面时 `requestFocus()` + `keyboardController?.show()`（`SearchBar.kt:59/74-84`）；本地没有任何焦点请求，打开页面不会自动弹输入法。
3. 清除按钮：上游 `SmallPlainButton` 32×32 热区 + 18.dp `Icons.Default.Clear`（`SearchContentScreen.kt:234-241`、`SmallPlainButton.kt:11-14`）；本地 `Image` 18×18、容器宽 30、颜色 `'#AEB0B9'`（`ReaderSearchPage.ets:343-344`），热区比上游小 2vp 且不是 32 的方形。
4. 圆角：上游 `RoundedCornerShape(32.dp)`（`SearchBar.kt:136`）；本地 `borderRadius(24)`（`ReaderSearchPage.ets:346`）。
5. 高度：上游非 miuix 最小高度 48.dp（`AppTextField.kt:346`），另有 `padding(bottom = 4.dp)`（`SearchBar.kt:135`）；本地无固定高度，只有 `padding top 7 / bottom 7` + 14 号字（`ReaderSearchPage.ets:337/346`）。
6. 背景色：上游 `MaterialTheme.colorScheme.surfaceContainerLow`（`SearchBar.kt:55`）；本地 `Transparent`（有自定义背景时）或 `'#0A0A0A'` / `themeColorSurfaceTertiary`（`ReaderSearchPage.ets:346`）。
7. 左侧图标：上游 `AppIcons.Search`（`Icons.Default.Search`，`AppIcons.kt:60-62`）+ `padding(horizontal = 12.dp)`（`SearchBar.kt:48-54`）；本地 `reader_search` 20×20、容器宽 30、颜色 `'#C9CAD2'`（`ReaderSearchPage.ets:511`）。
8. 水平内边距：上游 `adaptiveHorizontalPadding()` 16.dp（M3）/12.dp（miuix）（`AdaptivePadding.kt:12-15`）；本地固定 `margin({ left: 16, right: 16 })`（`ReaderSearchPage.ets:347`）。

---

## 3. 「搜索历史」区

### 上游事实
- 容器 `Box(modifier = Modifier.fillMaxWidth().adaptiveHorizontalPadding().padding(vertical = 4.dp))`（`SearchContentScreen.kt:365-370`）。
- 标题：`AppText(text = "搜索历史", style = LegadoTheme.typography.titleSmallEmphasized, color = LegadoTheme.colorScheme.primary, modifier = Modifier.align(Alignment.Center))`（`SearchContentScreen.kt:371-376`）——**居中**，用 `titleSmallEmphasized`（= titleSmall.copy(fontWeight = Medium)，`ui/theme/Typography.kt:108-109`）+ `primary` 色。
- 右侧开关：`SmallToggleButton(modifier = Modifier.align(Alignment.CenterEnd), checked = onlyThisBook, onCheckedChange = { onToggleScope() }, style = ToggleStyle.Tonal, iconChecked = Icons.Default.Book, icon = Icons.Default.CollectionsBookmark, text = "仅本书")`（`SearchContentScreen.kt:377-385`）。
  - 形态：`SmallToggleButton.kt:29-53` 用 `SeriesButton(shape = SmallButtonShape, style = Tonal, contentColor = onSurfaceVariant, selectedContainerColor = inverseSurface, selectedContentColor = inverseOnSurface)`；`SmallButtonShape = RoundedCornerShape(50)`（`SeriesIconButton.kt:56`）；Tonal 未选中容器 `surfaceContainerLow`（`SeriesIconButton.kt:277-283`）。
  - 内边距/字号：Tonal → `PaddingValues(horizontal = 8.dp, vertical = 4.dp)`，`iconSize = smallIconSize(18.dp)`，`textStyle = labelMedium`，`spacing = 4.dp`（`SmallToggleButton.kt:59-67`）。
  - 文字恒为「仅本书」，只有图标随 checked 在 `Icons.Default.Book` / `Icons.Default.CollectionsBookmark` 之间切换（`SmallToggleButton.kt:56` 的 `if (checked) (iconChecked ?: icon)!! else icon!!`）。
- 位置：开关和标题在**同一个 Box** 里（标题 `Alignment.Center`、开关 `Alignment.CenterEnd`），因此与搜索框同宽（搜索框也在 `Box(Modifier.adaptiveHorizontalPadding())` 内，`SearchContentScreen.kt:223-225`）且视觉上同一行。

### 本地事实
- `if (this.query.trim().length === 0) { Row() { ... } }`（`ReaderSearchPage.ets:349-362`）：
  - `Text('搜索历史').fontSize(12).fontColor(this.themeColorAccent)`（`ReaderSearchPage.ets:351`）——**左对齐**（Row 第一个元素）。
  - `Blank()` 把后面的内容推到最右（`ReaderSearchPage.ets:352`）。
  - 开关：`Row{ AppGlyph({ name: historyOnlyThisBook ? 'book' : 'bookshelf', glyphSize: 13, tint: '#25262C' }), Text(historyOnlyThisBook ? '仅本书' : '全部').fontSize(11).fontColor('#25262C').margin({ left: 5 }) }.padding({ left: 10, right: 10, top: 6, bottom: 6 }).backgroundColor('#F0F1F5').borderRadius(16).onClick(...)`（`ReaderSearchPage.ets:353-361`）。
  - 整行 `.padding({ left: 18, right: 18, top: 13, bottom: 8 })`（`ReaderSearchPage.ets:362`）。

### 差异
1. 标题对齐：上游**居中**（`SearchContentScreen.kt:375` `Alignment.Center`）；本地**左对齐**（`ReaderSearchPage.ets:351`，Row 首元素）。
2. 标题样式：上游 `titleSmallEmphasized`（Medium 字重，`Typography.kt:109`）+ `primary`；本地 `fontSize(12)`（未设字重）+ `themeColorAccent`（`ReaderSearchPage.ets:351`）。
3. 开关文案：上游**恒为「仅本书」**，只切换图标（`SearchContentScreen.kt:382-384`）；本地文案随状态在「仅本书」/「全部」之间切换（`ReaderSearchPage.ets:355`）。
4. 开关图标：上游 `Icons.Default.Book`（选中）/ `Icons.Default.CollectionsBookmark`（未选中）；本地 `AppGlyph` 的 `'book'` / `'bookshelf'`（`ReaderSearchPage.ets:354`）。
5. 开关形态：上游 Tonal 胶囊 `RoundedCornerShape(50)`、padding 8/4、选中态容器 `inverseSurface` + 内容 `inverseOnSurface`（`SmallToggleButton.kt:44-53/62-66`）；本地圆角 16、padding 10/6、背景固定 `'#F0F1F5'`、无选中反色（`ReaderSearchPage.ets:358-360`）。
6. 位置与宽度：上游标题与开关同在一个 `Box` 内（`SearchContentScreen.kt:365-386`），水平内边距 `adaptiveHorizontalPadding()` 与搜索框完全相同（16.dp）；本地是普通 `Row`，水平内边距 18（`ReaderSearchPage.ets:362`），比搜索框的 16 多 2vp（`ReaderSearchPage.ets:347`）。

---

## 4. 结果条数上限

### 上游事实
`data/repository/SearchContentRepository.kt:112-160` 的 `fun search(...): Flow<List<SearchResult>> = flow { ... }` 全文按 `for (bookChapter in chapters)` 遍历**全部章节**（`SearchContentRepository.kt:129`），只要有结果就 `allResults.addAll(chapterResults)` + `emit(ArrayList(allResults))`（`SearchContentRepository.kt:151-155`），循环结束再 emit 一次（`158-159`）。
对该文件执行 `grep -n "take(|limit|MAX_RESULT|maxResults|first("` **零命中** → **上游无上限**：不截断、不丢弃，一本书里有多少命中就返回多少。

### 本地事实
硬编码上限 200，出现在：
- `ReaderSearchPage.ets:215` `if (generation !== this.searchGeneration || results.length >= 200) { return false; }`
- `ReaderSearchPage.ets:224` `await ReaderSearchRegex.run(semanticContent, keyword, 200 - results.length)`
- `ReaderSearchPage.ets:228` `return generation === this.searchGeneration && results.length < 200;`
- `ReaderSearchPage.ets:242` `while (position >= 0 && hits.length + results.length < 200)`
- `ReaderSearchPage.ets:247` `for (let hitIndex = 0; hitIndex < hits.length && results.length < 200; hitIndex++)`
- `ReaderSearchPage.ets:267` `return generation === this.searchGeneration && results.length < 200;`
- 状态行文案也写死了：`ReaderSearchPage.ets:367` `'本书正文 · 最多200条'`

### 差异
上游**没有任何条数上限**（`SearchContentRepository.kt:112-160` 全文无 take/limit）；本地在**遍历层**就截断 200 条，达到 200 后 `return false`（`ReaderSearchPage.ets:215/267`）会**提前终止整本书的遍历**，后面的章节根本不会被搜索；并且把「最多200条」直接写进了 UI 文案（`ReaderSearchPage.ets:367`），上游界面没有任何此类提示。

---

## 5. 增量渲染

### 上游事实
- 仓库层：`SearchContentRepository.kt:129` 逐章 `for`，`:131` 每章 `currentCoroutineContext().ensureActive()`，`:134-149` 搜完本章并补 `progressPercent`，`:151-155` `if (chapterResults.isNotEmpty()) { allResults.addAll(chapterResults); publishCache(allResults); emit(ArrayList(allResults)) }` —— **每搜完一个有结果的章节就 emit 一次全量快照**；`:158-159` 循环结束后再 emit 一次；`:160` `flowOn(Dispatchers.Default)`。
- ViewModel 层：`SearchContentViewModel.kt:251-255` `collect { results -> if (generation == searchGeneration) _uiState.update { it.copy(searchResults = results.toImmutableList()) } }`，每次 emit 立刻刷新 UI → **列表边搜边显示**。
- 开始搜索前先清空旧结果：`SearchContentViewModel.kt:222-225` `_uiState.update { it.copy(isSearching = true, searchResults = persistentListOf(), error = null) }`（注释「新查询/新参数下旧结果是过期数据：先清空，随后由仓库逐章 emit 的增量结果填回」）。
- 代次校验：`SearchContentViewModel.kt:221` `val generation = ++searchGeneration`，`:237-250` 的 onStart/onCompletion/catch 都用 `generation == searchGeneration` 守卫；`:104-108` 注释说明没有代次校验时旧任务会把新搜索的 `isSearching` 改回 false。

### 本地事实
- `loadChaptersAndSearch`（`ReaderSearchPage.ets:207-278`）用 `BookRepository.forEachChapter`（`ReaderSearchPage.ets:213`，实现 `entry/src/main/ets/data/BookRepository.ets:1990`）逐章回调。
- 赋值时机：`ReaderSearchPage.ets:264` `results.push(...chapterMatches);` → `:265` `this.searchProgress = chapterIndex + 1;` → **`:266` `this.matches = results.slice();`** → `:267` `return generation === this.searchGeneration && results.length < 200;`。
  `:266` 位于**每章回调内部末尾**，所以是**每一章都刷新一次**（不是最后一次才赋值）；`return` 值决定是否继续下一章。
- 提前终止：`:215` 与 `:267` 在 `results.length >= 200` 时返回 `false`，`forEachChapter` 因此停止遍历。
- 清空时机：`scheduleSearch` 里 `this.matches = [];`（`ReaderSearchPage.ets:186`），随后 260ms 防抖再启动搜索（`ReaderSearchPage.ets:201-204`）。
- 代次校验：`ReaderSearchPage.ets:208`、`:215`、`:269`、`:273` 都用 `generation !== this.searchGeneration` 守卫。

### 差异
1. 刷新机制本质相同（都是逐章刷新、都能边搜边显示），但上游是在**仓库层 Flow 里 emit 全量快照**（`SearchContentRepository.kt:151-155`），本地是在**页面回调里对本地数组 `slice()`**（`ReaderSearchPage.ets:266`）。
2. 上游逐章无条件 emit，**无条数上限**；本地受 200 限制，达到后 `return false`（`ReaderSearchPage.ets:215/267`）**提前结束遍历**，剩余章节不搜也不 emit。
3. 上游开始前清空结果并保留缓存（`SearchContentViewModel.kt:222-225`、`initBook` 里的 `getCache`，`SearchContentViewModel.kt:160-171` 会先用缓存结果填充）；本地 `scheduleSearch` 直接 `matches = []`（`ReaderSearchPage.ets:186`），无结果缓存复用。
4. 上游有 260ms 之外的「输入即搜」+ 只在确认时才记历史（`SearchContentViewModel.kt:121-128`，`recordHistory` 只在 `SubmitSearch` 为 true）；本地也是 `onChange` → `scheduleSearch`（不记历史）+ `onSubmit` → `submitSearch`（记历史）（`ReaderSearchPage.ets:340-341`、`115-127`），这点机制对应；但本地防抖 260ms 是自己加的（`ReaderSearchPage.ets:201-204`），上游 `UpdateQuery` 直接触发 `executeSearch()`（`SearchContentViewModel.kt:121-124`）。

---

## 6. 加载态判定

### 上游事实
`SearchContentScreen.kt:183-191` 原文（按顺序）：
```kotlin
val contentState = when {
    error != null -> SearchContentState.Error(error)
    // 仓库逐章 emit 增量结果：只有还没有任何结果时才让加载态占住列表区，
    // 否则边搜边出的结果会被 Loading 一直挡住，直到整本扫完才显示。
    isSearching && searchResults.isEmpty() -> SearchContentState.Loading
    searchQuery.isBlank() -> SearchContentState.History
    searchResults.isEmpty() -> SearchContentState.EmptyResult
    else -> null
}
```
五个分支：`Error` / `Loading` / `History` / `EmptyResult` / `null`（`SearchContentState` 定义在 `SearchContentViewModel.kt:61-66`）。
渲染侧 `SearchContentScreen.kt:289-349` 的 `when (state)` 只处理 `Error`(295-302)、`History`(304-318)、`EmptyResult`(319-326)、`null`(328-345)，**`Loading` 落到 `else -> {}`（`SearchContentScreen.kt:347`）**——即上游加载态在列表区**什么都不画**（真正表示「正在搜」的是顶栏下方的 `AppLinearProgressIndicator`，`SearchContentScreen.kt:247-249`）。

### 本地事实
`ReaderSearchPage.ets:376-439` 的判定顺序：
1. `:376` `if (this.searchError.length > 0)` → `Column{ Text(searchError) 14 '#BFC0C8'; Text(bookTitle) 11 '#777984' }`（`:376-380`）
2. `:381` `else if (this.query.trim().length === 0)` → 历史区（`:382` 空历史 → `:383-386` 颜文字+文案；否则 `:388-428` 列表）
3. `:429` `else if (this.matches.length === 0 && this.searching)` → `Column{ LoadingProgress 24 accent; Text('正在搜索本书正文') 12 '#B4B5BC' }`（`:430-433`）
4. `:434` `else if (this.matches.length === 0)` → `Column{ Text('没有找到相关内容！') 14; Text(bookTitle) 11 }`（`:435-438`）
5. `:439` `else` → 结果列表（`:440-500`）

### 差异
1. **顺序不同**：上游 `Loading` 排在 `History` **之前**（`SearchContentScreen.kt:187` 在 `188` 之前），本地把「查询词为空 → 历史」放在「正在搜索且无结果 → 加载」**之前**（`ReaderSearchPage.ets:381` 在 `:429` 之前）。结果：查询词为空但 `searching` 为真时，上游显示加载态，本地显示历史区。
2. **加载态视觉完全不同**：上游 `Loading` 分支在 `when` 里没有实现，列表区空白（`SearchContentScreen.kt:347`），真正的进度由顶栏下方的 `AnimatedVisibility(visible = isSearching) { AppLinearProgressIndicator(Modifier.fillMaxWidth()) }`（`SearchContentScreen.kt:247-249`）表达；本地没有顶部线性进度条，改用居中 `LoadingProgress` 24×24 + 文案「正在搜索本书正文」（`ReaderSearchPage.ets:430-433`）。
3. 上游 `EmptyResult` 判定 `searchResults.isEmpty()`（`SearchContentScreen.kt:189`），本地 `matches.length === 0`（`ReaderSearchPage.ets:434`），语义相同。
4. 本地多了一个上游没有的**错误态副标题**：`Text(this.bookTitle)`（`ReaderSearchPage.ets:379`）；上游 `Error` 分支只显示 `state.throwable.localizedMessage ?: "发生未知错误"`（`SearchContentScreen.kt:297`）。
5. 上游分支切换有 `AnimatedContent(targetState = contentState)` 过渡（`SearchContentScreen.kt:289-293`）；本地是裸 `if/else if` 链（`ReaderSearchPage.ets:376-439`），无过渡动画。

---

## 7. 命中高亮（用户第 27 条核心）

### 上游事实
高亮范围计算在 `ui/book/searchContent/SearchResult.kt:74-91`，原文：
```kotlin
private fun getHighlightRanges(): List<Pair<Int, Int>> = when {
    isRegex -> listOf(queryIndexInResult to matchLength)
        .filter { (start, length) -> start >= 0 && length > 0 }

    // 检索本身用大小写敏感的 indexOf；高亮如果忽略大小写，会把不同大小写的同词
    // 也标成命中，看起来像"搜到了没搜到的东西"。
    query.isEmpty() || resultText.isEmpty() -> emptyList()

    else -> buildList {
        var searchStart = 0
        while (searchStart <= resultText.length - query.length) {
            val start = resultText.indexOf(query, searchStart)
            if (start == -1) break
            add(start to query.length)
            searchStart = start + query.length
        }
    }
}
```
逐条：
- **正则模式（`isRegex == true`）**：`listOf(queryIndexInResult to matchLength)` 再过滤 `start >= 0 && length > 0`（`SearchResult.kt:75-76`）→ **只标 1 段**。
- **非正则模式**：`while` 循环 + `resultText.indexOf(query, searchStart)`（`SearchResult.kt:82-90`）→ **标出摘录内全部命中**（不是只标第一处），每次 `searchStart = start + query.length` 前进。
- **大小写**：用的是 `String.indexOf(query, startIndex)`，**没有传 `ignoreCase = true`**，即**大小写敏感**（`SearchResult.kt:85`；`:78-79` 注释明确说明这是刻意为之）。
- 空查询/空正文返回 `emptyList()`（`SearchResult.kt:80`）。
- 高亮样式 `SearchResult.kt:54-70`：非 eInk 时 `SpanStyle(color = accentColor, background = backgroundColor, fontWeight = FontWeight.Bold)`（`SearchResult.kt:61-65`）；eInk 时改为 `SpanStyle(textDecoration = TextDecoration.Underline)`（`SearchResult.kt:58-59`）。
- 非命中文字底色：`addStyle(SpanStyle(color = textColor), 0, resultText.length)`（`SearchResult.kt:50-52`）。
- 颜色来源 `SearchContentScreen.kt:480-488`：`textColor = LegadoTheme.colorScheme.onSurface`、`accentColor = LegadoTheme.colorScheme.primary`、`backgroundColor = LegadoTheme.colorScheme.primaryContainer`。
- 摘录范围：`getResultAndQueryIndex` 里 `val length = 12`，`po1 = (queryIndexInContent - 12).coerceAtLeast(0)`、`po2 = (queryIndexInContent + matchLength + 12).coerceAtMost(content.length)`（`data/repository/SearchContentRepository.kt:298-312`），即命中词前后各 12 个字符。
- 检索侧同样大小写敏感、且收集全部：`SearchContentRepository.kt:288-294` `var index = content.indexOf(pattern); while (index >= 0) { add(SearchMatch(index, pattern.length)); index = content.indexOf(pattern, index + pattern.length) }`。

### 本地事实
`ReaderSearchPage.ets:289-313` 的 `@Builder highlightedExcerpt(match: ReaderSearchMatch)`：
```ts
Text() {
  if (match.excerptMatchStart > 0) {
    Span(match.excerpt.substring(0, match.excerptMatchStart)).fontColor('#D9DAE0');      // :293
  }
  if (Math.min(match.excerpt.length, match.excerptMatchStart + match.matchLength) > match.excerptMatchStart) {
    Span(match.excerpt.substring(match.excerptMatchStart,
      Math.min(match.excerpt.length, match.excerptMatchStart + match.matchLength)))       // :296-299
      .fontColor('#FFFFFF')                                                                // :300
      .backgroundColor('#454B62')                                                          // :301
      .fontWeight(FontWeight.Medium);                                                      // :302
  }
  if (Math.min(match.excerpt.length, match.excerptMatchStart + match.matchLength) < match.excerpt.length) {
    Span(match.excerpt.substring(Math.min(match.excerpt.length, match.excerptMatchStart + match.matchLength)))
      .fontColor('#D9DAE0');                                                               // :307
  }
}
.fontSize(13).maxLines(3).margin({ top: 6 })                                               // :310-312
```
- **只标 1 段**：整段只有 `excerptMatchStart` + `matchLength` 这一对位置（`ReaderSearchPage.ets:295-303`），没有循环、没有二次 `indexOf`。
- 这一段的位置来自搜索结果本身：`excerptMatchStart = hit.position - excerptStart`（`ReaderSearchPage.ets:258`），`excerptStart = Math.max(0, hit.position - 12)`、`excerptEnd = Math.min(len, hit.position + hit.length + 12)`（`ReaderSearchPage.ets:250-251`）。
- 颜色：命中段前景 `'#FFFFFF'`、背景 `'#454B62'`、字重 `FontWeight.Medium`（`ReaderSearchPage.ets:300-302`）；非命中文字前景 `'#D9DAE0'`（`:293`、`:307`）。
- 容器：`fontSize(13)`、`maxLines(3)`、`margin({ top: 6 })`（`ReaderSearchPage.ets:310-312`）。
- 检索侧：非正则分支 `semanticContent.indexOf(keyword)`（`ReaderSearchPage.ets:241`）**大小写敏感**，循环 `position = semanticContent.indexOf(keyword, position + Math.max(1, keyword.length))`（`:244`）收集全部命中。

### 差异（本条最关键）
1. **标几段**：上游非正则模式标**摘录内全部命中**（`SearchResult.kt:82-90` 的 `while` + `indexOf`）；本地**只标 1 段**（`ReaderSearchPage.ets:295-303`，单次 `substring`）。当摘录里同一个词出现 2 次及以上时，上游全标，本地只标第一处（且那处由 `hit.position` 决定，若两次命中落在同一 12 字符窗口内，第二处不会高亮）。
2. **正则模式**：上游也只标 1 段（`SearchResult.kt:75-76`），本地同样 1 段 → 正则分支行为相同。
3. **大小写**：上游检索与高亮都大小写敏感（`SearchResult.kt:78-79/85`、`SearchContentRepository.kt:288-294`）；本地检索也大小写敏感（`ReaderSearchPage.ets:241`）→ 这点相同，但本地因为不做二次扫描，不存在「高亮忽略大小写」的风险，同时也失去了「标全部」的能力。
4. **字重**：上游 `FontWeight.Bold`（`SearchResult.kt:64`）；本地 `FontWeight.Medium`（`ReaderSearchPage.ets:302`）。
5. **前景色**：上游 `accentColor = primary`（`SearchContentScreen.kt:483`）；本地 `'#FFFFFF'`（`ReaderSearchPage.ets:300`）。
6. **背景色**：上游 `backgroundColor = primaryContainer`（`SearchContentScreen.kt:484`）；本地 `'#454B62'`（`ReaderSearchPage.ets:301`）。
7. **非命中文字色**：上游 `onSurface`（`SearchContentScreen.kt:482`）；本地 `'#D9DAE0'`（`ReaderSearchPage.ets:293/307`）。
8. **行数限制**：上游 `AppText(style = bodyMedium)` 未设 `maxLines`（`SearchContentScreen.kt:480-488`），摘录可完整换行显示；本地 `maxLines(3)`（`ReaderSearchPage.ets:311`），超长摘录被截断（且截断后高亮段可能整段被裁掉）。
9. **字号**：上游 `bodyMedium` = 14.sp（`ui/theme/Typography.kt:112`）；本地 `fontSize(13)`（`ReaderSearchPage.ets:310`）。
10. **摘录窗口**：上游 ±12 字符（`SearchContentRepository.kt:298-312`），本地 ±12 字符（`ReaderSearchPage.ets:250-251`）→ 窗口宽度相同。

---

## 8. 结果卡片结构

### 上游事实
`SearchContentScreen.kt:445-520` 的 `SearchResultItem`：
- 容器：`Card(onClick = onClick, modifier = modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp), colors = CardDefaults.cardColors(containerColor = LegadoTheme.colorScheme.surfaceContainer))`（`SearchContentScreen.kt:453-462`）。未显式传 `shape`，走主题 `shapes = Shapes()`（`ui/theme/ThemeComponents.kt:279-283`，即 M3 默认形状）。
- 内边距：`Box(modifier = Modifier.padding(16.dp))`（`SearchContentScreen.kt:463`）。
- 三行内容（`Column`，`SearchContentScreen.kt:465-489`）：
  1. 章名 `AppText(result.getTitleAnnotatedString(accentColor = primary, isEInkMode), style = LegadoTheme.typography.titleSmall)`（`:466-472`）
  2. `Spacer(8.dp)` + `HorizontalDivider(color = LegadoTheme.colorScheme.surface)` + `Spacer(8.dp)`（`:474-478`）——**有分隔线**
  3. 正文摘录 `AppText(result.getContentAnnotatedString(...), style = LegadoTheme.typography.bodyMedium)`（`:480-488`）
- 右上角两个角标：`Row(modifier = Modifier.align(Alignment.TopEnd), horizontalArrangement = Arrangement.spacedBy(4.dp))`（`SearchContentScreen.kt:491-494`）：
  1. `if (isCurrentChapter) TextCard(text = "当前章节", backgroundColor = secondaryContainer, contentColor = onSecondaryContainer, cornerRadius = 8.dp, horizontalPadding = 4.dp, verticalPadding = 2.dp)`（`:496-505`）
  2. `if (result.progressPercent > 0f) TextCard(text = String.format("%.1f%%", result.progressPercent), 同样的 secondaryContainer / onSecondaryContainer / 8.dp / 4.dp / 2.dp)`（`:507-516`）
- `TextCard` 默认样式：`textStyle = LegadoTheme.typography.labelSmallEmphasized`（`ui/widget/components/card/TextCard.kt:39`），内部 `Row(Modifier.padding(horizontal = horizontalPadding, vertical = verticalPadding))`（`TextCard.kt:57-63`）。
- 百分比格式：`String.format("%.1f%%", ...)` → **1 位小数**（`SearchContentScreen.kt:509`），且仅当 `progressPercent > 0f` 才显示（`:507`）。

### 本地事实
`ReaderSearchPage.ets:440-475`：
- 容器：`ListItem() { Column() { ... }.width('100%').padding(14).backgroundColor(有自定义背景时 Transparent，否则纯黑 '#0A0A0A' / themeColorSurfaceTertiary).borderRadius(12).onClick(...) }`（`ReaderSearchPage.ets:443-473`），`ListItem` 外层 `.margin({ left: 16, right: 16, bottom: 8 })`（`:474`）。
- 内容（`Column`）：
  1. `Row()`：章名 `Text(match.chapterTitle).fontSize(13).fontColor(themeColorAccent).layoutWeight(1).maxLines(1)`（`:446-447`）；`if (match.isCurrentChapter) Text('当前章').fontSize(10).fontColor('#25262C').padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor('#C8D3FF').borderRadius(12)`（`:448-452`）；`Text(Math.round(match.progressPercent).toString() + '%').fontSize(10).fontColor('#D9DAE0').padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor('#303139').borderRadius(12).margin({ left: 6 })`（`:453-456`）。
  2. `this.highlightedExcerpt(match)`（`:459`）——**章名与摘录之间没有分隔线**
- 点击：`onClick(() => this.onOpenResult(match.chapterIndex, match.position, this.matches.map(...), matchIndex))`（`:465-472`）。

### 差异
1. **分隔线**：上游章名与摘录之间有 `HorizontalDivider(color = surface)` + 上下各 8.dp `Spacer`（`SearchContentScreen.kt:474-478`）；本地**完全没有分隔线**（`ReaderSearchPage.ets:457-459`，Row 直接接 `highlightedExcerpt`）。
2. **容器色**：上游 `CardDefaults.cardColors(containerColor = surfaceContainer)`（`SearchContentScreen.kt:458-461`）；本地 `Transparent` / `'#0A0A0A'` / `themeColorSurfaceTertiary`（`ReaderSearchPage.ets:463`）。
3. **圆角**：上游未显式指定，走 M3 `Shapes()` 默认（`ThemeComponents.kt:283`）；本地 `borderRadius(12)`（`ReaderSearchPage.ets:464`）。
4. **内边距**：上游 `padding(16.dp)`（`SearchContentScreen.kt:463`）；本地 `padding(14)`（`ReaderSearchPage.ets:462`）。
5. **外间距**：上游 `padding(horizontal = 16.dp, vertical = 8.dp)`（`SearchContentScreen.kt:457`，上下各 8）；本地 `margin({ left: 16, right: 16, bottom: 8 })`（`ReaderSearchPage.ets:474`，**没有 top**，只能靠相邻项 bottom 形成 8 的间隔）。
6. **「当前章节」文案**：上游 `"当前章节"`（`SearchContentScreen.kt:498`）；本地 `'当前章'`（`ReaderSearchPage.ets:449`）。
7. **角标颜色**：上游两枚都是 `secondaryContainer` 底 + `onSecondaryContainer` 字（`SearchContentScreen.kt:499-500/510-511`）；本地「当前章」用 `'#C8D3FF'` 底 + `'#25262C'` 字（`:451`），百分比用 `'#303139'` 底 + `'#D9DAE0'` 字（`:456`）——**两枚角标颜色不同**，上游是同一套色。
8. **角标形状**：上游 `TextCard` `cornerRadius = 8.dp` + `horizontalPadding = 4.dp` + `verticalPadding = 2.dp`（`SearchContentScreen.kt:501-503`）；本地 `borderRadius(12)` + `padding({ left: 8, right: 8, top: 4, bottom: 4 })`（`:450-451`、`:455-456`）——圆角与内边距都更大。
9. **角标间距**：上游 `Arrangement.spacedBy(4.dp)`（`SearchContentScreen.kt:493`）；本地 `margin({ left: 6 })`（`ReaderSearchPage.ets:456`）。
10. **角标位置**：上游用 `Modifier.align(Alignment.TopEnd)` 在 `Box` 内**绝对贴右上**（`SearchContentScreen.kt:491-492`），与章名是层叠关系；本地把两枚角标放进章名那一行 `Row` 的右端（`ReaderSearchPage.ets:445-457`），章名被 `layoutWeight(1).maxLines(1)` 压缩。
11. **百分比格式**：上游 `String.format("%.1f%%")` → **1 位小数**（`SearchContentScreen.kt:509`）；本地 `Math.round(match.progressPercent).toString() + '%'` → **整数，无小数**（`ReaderSearchPage.ets:453`）。
12. **百分比显示条件**：上游 `if (result.progressPercent > 0f)`（`SearchContentScreen.kt:507`）才显示；本地**无条件显示**（`ReaderSearchPage.ets:453`）。
13. **角标字号**：上游 `labelSmallEmphasized`（`TextCard.kt:39`）；本地 `fontSize(10)`（`ReaderSearchPage.ets:449/454`）。

---

## 9. 结果卡片里章名的颜色与字重

### 上游事实
- 颜色：`getTitleAnnotatedString(accentColor = LegadoTheme.colorScheme.primary, isEInkMode)`（`SearchContentScreen.kt:466-470`），内部 `withStyle(SpanStyle(color = if (isEInkMode) Color.Unspecified else accentColor, textDecoration = if (isEInkMode) TextDecoration.Underline else null)) { append(chapterTitle) }`（`ui/book/searchContent/SearchResult.kt:29-37`）→ **primary 色**；eInk 下不设色、改加下划线。
- 字重：`SpanStyle` 里**没有** `fontWeight`（`SearchResult.kt:31-34`），字重来自调用方 `style = LegadoTheme.typography.titleSmall`（`SearchContentScreen.kt:471`），`titleSmall` 在 `Typography.kt:108` 是原样 M3 `titleSmall`（14.sp、Medium）。

### 本地事实
`Text(match.chapterTitle).fontSize(13).fontColor(this.themeColorAccent).layoutWeight(1).maxLines(1)`（`ReaderSearchPage.ets:446-447`）：颜色 `themeColorAccent`（默认 `'#3F5BD9'`，`ReaderSearchPage.ets:32`），**未设置 `fontWeight`**（ArkUI `Text` 默认 Normal/400），字号 13。

### 差异
1. 颜色语义同为「强调色」，但取值来源不同：上游 `colorScheme.primary`（`SearchContentScreen.kt:468`），本地 `@StorageProp('themeColorAccent')` 默认 `'#3F5BD9'`（`ReaderSearchPage.ets:32/446`）。
2. **字重**：上游 Medium（来自 `titleSmall`，`Typography.kt:108`）；本地未设 → Normal。这是肉眼可见的差异。
3. **字号**：上游 14.sp（`Typography.kt:108`）；本地 13（`ReaderSearchPage.ets:446`）。
4. **行数**：上游未设 `maxLines`（`SearchContentScreen.kt:466-472`），长章名可换行；本地 `maxLines(1)`（`ReaderSearchPage.ets:447`），长章名被截断。
5. eInk 模式：上游有专门分支（不设色 + 下划线，`SearchResult.kt:32-33`）；本地无 eInk 概念。

---

## 10. 空态与错误态

### 上游事实
- 错误态：`EmptyMessage(message = state.throwable.localizedMessage ?: "发生未知错误", modifier = Modifier.fillMaxSize().wrapContentSize())`（`SearchContentScreen.kt:295-302`）。
- 空结果态：`EmptyMessage(message = "没有找到相关内容！", modifier = Modifier.fillMaxSize().wrapContentSize())`（`SearchContentScreen.kt:319-326`）。
- 历史空态：`EmptyMessage(message = "暂无搜索历史", modifier = Modifier.fillMaxSize().wrapContentSize())`（`SearchContentScreen.kt:388-394`）。
- `EmptyMessage` 结构（`ui/widget/components/EmptyMessage.kt:49-93`）：
  - `Column(modifier.wrapContentSize().padding(16.dp), horizontalAlignment = CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp))`（`EmptyMessage.kt:49-55`）
  - 先 `AnimatedContent(isLoading)`：`isLoading` 为真显示 `AppContainedLoadingIndicator()`，否则显示**随机颜文字** `AnimatedTextLine(text = currentFace, fontSize = 32.sp, textAlign = Center)`，可点击换脸（`EmptyMessage.kt:56-74`）；默认 faces = `listOf("(；′⌒`)", "(つ﹏⊂)", "(•̀ᴗ•́)و", "(๑•́ ₃ •̀๑)", "(눈‸눈)", "(ಥ﹏ಥ)", "(｡•́︿•̀｡)")`（`EmptyMessage.kt:40-43`）
  - 再 `AnimatedTextLine(message, style = labelMediumEmphasized, textAlign = Center, maxLines = 2, softWrap = true, Modifier.widthIn(max = 240.dp))`（`EmptyMessage.kt:76-83`）
  - 可选 `SmallTonalButton`（`EmptyMessage.kt:85-92`）——本页三处调用**都没传** `isLoading`/`buttonText`（`SearchContentScreen.kt:296-301/320-325/389-394`），所以错误态与空态都会显示**随机颜文字 + 文案**。

### 本地事实
- 错误态：`if (this.searchError.length > 0)` → `Column{ Text(searchError).fontSize(14).fontColor('#BFC0C8'); Text(bookTitle).fontSize(11).fontColor('#777984').margin({ top: 8 }) }`（`ReaderSearchPage.ets:376-380`）。错误文案由代码写死：`'这本书没有可搜索的本地正文'`（`:197`）、`'正则表达式无效'`（`:237`）、`'读取本地章节失败，搜索已停止'`（`:275`）。
- 历史空态：`Column{ Text('(つ＿⊂)').fontSize(27).fontColor(themeColorTextPrimary); Text('暂无搜索历史').fontSize(11).fontColor('#B4B5BC').margin({ top: 8 }) }`（`ReaderSearchPage.ets:382-386`）。
- 加载态：`LoadingProgress().width(24).height(24).color(themeColorAccent)` + `Text('正在搜索本书正文').fontSize(12).fontColor('#B4B5BC')`（`ReaderSearchPage.ets:429-433`）。
- 空结果态：`Column{ Text('没有找到相关内容！').fontSize(14).fontColor('#BFC0C8'); Text(bookTitle).fontSize(11).fontColor('#777984').margin({ top: 8 }) }`（`ReaderSearchPage.ets:434-438`）。

### 差异
1. **文案相同**的三处：`'没有找到相关内容！'`（`ReaderSearchPage.ets:436` = `SearchContentScreen.kt:321`）、`'暂无搜索历史'`（`ReaderSearchPage.ets:385` = `SearchContentScreen.kt:390`）。
2. **颜文字覆盖不全**：上游错误态/空结果态/历史空态**都**有随机颜文字（32.sp，7 选 1，可点击换脸，`EmptyMessage.kt:40-43/56-74`）；本地**只有历史空态**有固定颜文字 `'(つ＿⊂)'` 27 号（`ReaderSearchPage.ets:384`），**空结果态与错误态都没有颜文字**（`:376-380`、`:434-438`）。
3. **副标题**：本地空结果态与错误态都多一行 `bookTitle`（`ReaderSearchPage.ets:379`、`:437`），上游没有这一行。
4. **错误文案来源**：上游用 `throwable.localizedMessage`，兜底 `"发生未知错误"`（`SearchContentScreen.kt:297`）；本地是三条写死的中文串（`:197/237/275`），没有兜底「发生未知错误」。
5. **文案样式**：上游 `labelMediumEmphasized` + `maxLines(2)` + `widthIn(max = 240.dp)` + 居中（`EmptyMessage.kt:76-83`）；本地 `fontSize(14)`/`fontSize(11)` 且无 `maxLines`、无最大宽度限制。
6. 上游三处都套 `Modifier.fillMaxSize().wrapContentSize()`（`SearchContentScreen.kt:298-301` 等）；本地用 `Column().width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)`（`ReaderSearchPage.ets:380/386/433/438`）。

---

## 附加 A：打开页面是否自动弹输入法（autoFocus 传递链）

### 上游事实（整条链都有 autoFocus）
1. `MainRouteSearchContent(val bookUrl: String, val searchWord: String? = null, val searchResultIndex: Int = 0, val autoFocus: Boolean = true)`（`ui/main/MainNavKey.kt:262-267`）——路由参数**默认 true**。
2. `entry<MainRouteSearchContent>` 里 `SearchContentRouteScreen(..., autoFocus = route.autoFocus, ...)`（`ui/main/MainNavGraph.kt:1189-1203`，具体在 `:1200`）。
3. `fun SearchContentRouteScreen(..., autoFocus: Boolean = true, ...)`（`ui/book/searchContent/SearchContentScreen.kt:87-93`）→ 传给 `SearchContentScreen(state, autoFocus = autoFocus, ...)`（`SearchContentScreen.kt:121-126`）。
4. `fun SearchContentScreen(state, autoFocus: Boolean = true, ...)`（`SearchContentScreen.kt:131-136`）→ `SearchBar(query = searchQuery, autoFocus = autoFocus, ...)`（`SearchContentScreen.kt:228`）。
5. `SearchBar` 的 `autoFocus: Boolean = true`（`SearchBar.kt:59`）→ `LaunchedEffect(autoFocus) { if (autoFocus && !hasFocused) { focusRequester.requestFocus(); keyboardController?.show(); hasFocused = true } else if (!autoFocus) { focusManager.clearFocus(force = true); keyboardController?.hide() } }`（`SearchBar.kt:74-84`）。
6. 唯一 `autoFocus = false` 的入口：阅读菜单「全部结果」按钮 `onIntent(ReadBookIntent.OpenSearch(word = null, autoFocus = false))`（`ui/book/read/ReadBookMenuBarSearch.kt:114-121`）。其余 `OpenSearch` 默认 `autoFocus = true`（`ui/book/read/ReadBookContract.kt:612-615` intent、`:1189-1193` effect），透传见 `ReadBookViewModel.kt:817-829`、`ReadBookRouteScreen.kt:403-405`、`MainNavGraph.kt:999-1008`。

**结论：上游默认进入本页会自动请求焦点并弹出输入法**（从阅读菜单「全部结果」进入时除外）。

### 本地事实
- `grep -n "autoFocus|FocusControl|requestFocus|focusOnTouch"` 在 `entry/src/main/ets/pages/ReaderSearchPage.ets` **零命中**。
- 调用点 `entry/src/main/ets/pages/Index.ets:8751-8761` 构造 `ReaderSearchPage({ book, bookTitle, onReplaceRulesChanged, onBack, onOpenResult, onUnavailableAction })`，**没有传任何焦点参数**。

### 差异
上游有完整 autoFocus 传递链并默认弹输入法（`SearchBar.kt:74-84`）；本地完全没有焦点控制，**打开页面不会自动弹输入法**，且调用点也不具备传参能力（`Index.ets:8752-8761`）。

---

## 附加 B：FAB（停止 / 定位当前章）

### 上游事实
- 显示条件：`val fabVisible = (isSearching || searchResults.isNotEmpty()) && searchQuery.isNotBlank()`（`SearchContentScreen.kt:253`）——**三个条件**：正在搜或有结果，**并且**查询词非空。
- 容器：`AppFloatingActionButton(modifier = Modifier.animateFloatingActionButton(visible = fabVisible, alignment = Alignment.BottomEnd), ...)`（`SearchContentScreen.kt:254-258`）——带显隐动画。
- 点击分派：`if (isSearching) onIntent(SearchContentIntent.StopSearch) else scrollToCurrentChapter()`（`SearchContentScreen.kt:259-265`）。
- tooltip：`tooltipText = if (isSearching) "停止搜索" else "跳转到当前章节"`（`SearchContentScreen.kt:266`）。
- 图标：`AnimatedContent(targetState = isSearching)` 里，搜索中 `AppIcon(Icons.Default.Stop, contentDescription = stringResource(R.string.stop))`（`SearchContentScreen.kt:272-273`），否则 `AppIcon(Icons.Default.MyLocation, contentDescription = stringResource(R.string.a11y_locate_current_chapter))`（`:274-279`）；中文描述「定位当前章节」（`app/src/main/res/values-zh-rCN/strings.xml:2771`）。
- 配色：`AppFloatingActionButton` 默认 `containerColor = LegadoTheme.colorScheme.primaryContainer`、`contentColor = LegadoTheme.colorScheme.primary`（`ui/widget/components/AppFloatingActionButton.kt:65-66`），本页未覆写。
- 定位实现：`scrollToCurrentChapter` 用 `searchResults.indexOfFirst { it.chapterIndex == durChapterIndex }` 再 `listState.animateScrollToItem`（`SearchContentScreen.kt:159-166`）。

### 本地事实
- 本地**有** FAB：`if (this.searching || this.matches.length > 0)`（`ReaderSearchPage.ets:480`）——**只有两个条件，缺 `query 非空`**。
- 容器：`Stack({ alignContent: Alignment.Center })` 内图标，`.width(48).height(48).backgroundColor('#454B62').borderRadius(26).margin({ right: 20, bottom: 20 })`（`ReaderSearchPage.ets:488-492`），**无显隐动画**。
- 图标：`if (this.searching) AppGlyph({ name: 'profileClose', glyphSize: 22, tint: '#ECEEF2' }) else Image($r('app.media.app_locate')).width(22).height(22).fillColor('#ECEEF2')`（`ReaderSearchPage.ets:482-486`）。
- 点击：`if (this.searching) this.stopSearch(); else this.locateCurrentChapter();`（`ReaderSearchPage.ets:493-496`），`locateCurrentChapter` 用 `resultScroller.scrollToIndex`（`ReaderSearchPage.ets:280-287`）。
- 另外本地在状态行里还有**第二个停止入口**：`Text('停止').fontSize(12).fontColor(accent).margin({ left: 12 }).onClick(() => this.stopSearch())`（`ReaderSearchPage.ets:369-372`）。

### 差异
1. 显示条件：上游 `(isSearching || searchResults.isNotEmpty()) && searchQuery.isNotBlank()`（`SearchContentScreen.kt:253`）；本地 `searching || matches.length > 0`（`ReaderSearchPage.ets:480`）——**少了「查询词非空」**，虽然本地查询词为空时 `matches` 也会被清空（`:186`），但条件本身与上游不等价。
2. 图标：上游 `Icons.Default.Stop` / `Icons.Default.MyLocation`（`SearchContentScreen.kt:273/276`）；本地 `AppGlyph 'profileClose'` / `app.media.app_locate`（`ReaderSearchPage.ets:483/485`）。停止图标语义不同（上游是 Stop 方块，本地是关闭叉）。
3. 尺寸配色：上游用 M3 `FloatingActionButton` 默认尺寸 + `primaryContainer`/`primary`（`AppFloatingActionButton.kt:65-66/114-119`）；本地自绘 48×48、`'#454B62'` 底 + `'#ECEEF2'` 图标（`ReaderSearchPage.ets:488-491`）。
4. tooltip：上游有 `"停止搜索"` / `"跳转到当前章节"`（`SearchContentScreen.kt:266`，M3 `TooltipBox` + `PlainTooltip`，`AppFloatingActionButton.kt:98-121`）；本地无任何 tooltip。
5. 显隐动画：上游 `animateFloatingActionButton`（`SearchContentScreen.kt:255-258`）；本地是裸 `if`（`ReaderSearchPage.ets:480`），无进出动画。
6. 本地多出一个上游没有的「停止」文字按钮（`ReaderSearchPage.ets:369-372`）——上游停止只有一个入口（FAB）。
7. 定位实现：上游 `animateScrollToItem`（`SearchContentScreen.kt:165`），本地 `resultScroller.scrollToIndex`（`ReaderSearchPage.ets:280-287`），语义对应。

---

## 附加 C：本地搜索历史数据源与上游表是否同一张

### 上游事实
- 实体：`@Entity(tableName = "search_content_history", indices = [(Index(value = ["bookName", "bookAuthor", "query"], unique = true))])`，字段 `id: Long = 0`（`@PrimaryKey(autoGenerate = true)`）、`bookName: String?`、`bookAuthor: String?`、`query: String = ""`、`time: Long = System.currentTimeMillis()`（`app/src/main/java/io/legado/app/data/entities/SearchContentHistory.kt:8-21`）。
- 仓储：`SearchContentRepository.observeHistory(book, onlyThisBook)` 走 `getByBook(book.name, book.author)` 或 `getAll`（`data/repository/SearchContentRepository.kt:33-38`），另有 `saveHistory`/`deleteHistory`/`clearHistory`（`SearchContentRepository.kt:40-55`）。

### 本地事实
- 仓储类：`ReaderSearchHistoryRepository`（`entry/src/main/ets/data/ReaderSearchHistoryRepository.ets:18`）。
- 查询：`selectAll = 'SELECT id, bookName, bookAuthor, query, time FROM search_content_history ORDER BY time DESC'`（`ReaderSearchHistoryRepository.ets:24-25`，注释「上游 SearchContentHistoryDao.getAll：按时间倒序」）；`load`（`:27-41`）；`saveQuery` 用 `store.insert('search_content_history', values, ON_CONFLICT_REPLACE)`（`:48-65`）；`delete` `DELETE FROM search_content_history WHERE id = ?`（`:67`）；`clear`（`:85`）。
- 表结构：`CREATE TABLE IF NOT EXISTS search_content_history (id INTEGER PRIMARY KEY AUTOINCREMENT, bookName TEXT COLLATE LOCALES, bookAuthor TEXT COLLATE LOCALES, query TEXT NOT NULL DEFAULT '', time INTEGER NOT NULL)` + `CREATE UNIQUE INDEX IF NOT EXISTS index_search_content_history_bookName_bookAuthor_query ON search_content_history (bookName, bookAuthor, query)`（`entry/src/main/ets/data/RdbSchema.ets:65-76`，注释 `:61-64` 明确写「search_content_history：上游 SearchContentHistory.kt」）。
- 按书过滤：`visibleHistory()` 用 `entry.bookName === this.book.title && entry.bookAuthor === this.book.author`（`ReaderSearchPage.ets:96-103`，注释「上游 search_content_history 没有 bookId 列，按书名 + 作者过滤（同上游 getByBook）」）。

### 差异
**是同一张表**：表名同为 `search_content_history`（`SearchContentHistory.kt:9` / `RdbSchema.ets:66`），列完全对应（`id` 自增主键、`bookName`、`bookAuthor`、`query`、`time`），唯一索引同为 `(bookName, bookAuthor, query)`（`SearchContentHistory.kt:10` / `RdbSchema.ets:75-76`），写入都用冲突替换（`ON_CONFLICT_REPLACE` / Room `@Insert(onConflict = REPLACE)`），排序都按 `time DESC`（`ReaderSearchHistoryRepository.ets:25`）。
差异点只有实现层：上游 `observeHistory` 是 Flow 持续观察（`SearchContentRepository.kt:33-38`），本地 `load` 是一次性查询后由页面手动 `reloadSearchHistory()` 刷新（`ReaderSearchPage.ets:105-113`，调用点 `:74`、`:123`）。
