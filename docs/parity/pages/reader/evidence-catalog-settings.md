# 阅读界面四选项面板 + 设置页设计语言 · 逐条对照取证

- 本地仓库：`N:/HarmonyProjects/legado-with-md3-harmonyos`，HEAD c0e6e9b（纯只读取证，未改动任何源码）
- 上游仓库：`N:/HarmonyProjects/legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`
- 本地路径相对本地仓库根，上游路径相对 `legado-with-MD3` 根；所有行号均来自实际 `grep -n` / `sed -n` 输出。

---

## 1. 四选项面板的形态

### 上游事实

- **容器**：`AppModalBottomSheet`，调用点 `app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:256-263`，实参为 `show` / `onDismissRequest` / `animateContentSize = false` / `contentPaddingEnabled = false` / `modifier = Modifier.heightIn(max = maxHeight)`。
- **高度上限** `ReaderBookSheet.kt:244-247`：`val maxHeight = with(density) { LocalWindowInfo.current.containerSize.height.toDp() * 0.72f }` → 屏幕高度 72%。
- 该值**覆盖**了 `AppModalBottomSheet` 自身默认的 `containerHeight * 0.8f`（`app/src/main/java/io/legado/app/ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:134-137`）。
- **配色** `AppModalBottomSheet.kt:62-64`：`sheetContainerColor = LegadoTheme.colorScheme.surfaceContainer`、`sheetContentColor = LegadoTheme.colorScheme.onSurface`、`sheetDragHandleColor = LegadoTheme.colorScheme.onSurfaceVariant`。
- **圆角**：`AppModalBottomSheet.kt:145-153` 的 `ModalBottomSheet(containerColor = ..., contentColor = ..., dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) }, contentWindowInsets = ..., sheetGesturesEnabled = ...)` **没有传 shape**，`ReaderBookSheet.kt` 也没有再传圆角 → 走平台 Material3 默认形状。
- **内边距**：`AppModalBottomSheet.kt:155-165` 内容 Column 仅在 `contentPaddingEnabled = true` 时加 `padding(start = 16.dp, end = 16.dp, bottom = 16.dp)`；`ReaderBookSheet` 传 `false`，故 sheet 本体不加内边距，左右 16dp 改由 `ReaderBookSheet.kt:264` 的 `Box(modifier = Modifier.padding(horizontal = 16.dp))` 只包住头部。
- **拖拽条**：`AppModalBottomSheet.kt:150` `dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) }`（系统组件，跟手拖拽）。

**头部 `ReaderBookHeader`** —— `ReaderBookSheet.kt:368-469`

- 行容器 `:384-389`：`Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically)`。
- **书封** `:390-399`：`CoilBookCover(name, author, path = book.getDisplayCover(), sourceOrigin, bookUrl, preferCache = true, modifier = Modifier.width(40.dp))` —— 只给宽度；`app/src/main/java/io/legado/app/ui/widget/components/cover/CoilBookCover.kt:352-354` 用 `Box(modifier.aspectRatio(5f/7f))` → 实际 **40 × 56dp**。
- **书名** `:403-413`：`AppText(book?.name, style = labelLargeEmphasized, maxLines = 2, overflow = Ellipsis)`；`onOpenBookInfo != null` 时套 `Modifier.clickable { onOpenBookInfo() }`（`:405-409`）。
- **第二行** `:414-441`：章节名 `AppText(book?.durChapterTitle, style = labelSmallEmphasized, color = onSurfaceVariant, maxLines = 1, basicMarquee(), weight(1f))`；`:423-431` 条件 `!isLocal && onOpenChapterUrl != null` 时套 `combinedClickable(onClick = { onOpenChapterUrl() }, onLongClick = onToggleReadUrlInBrowser)`；右端 `TextCard(backgroundColor = LegadoTheme.colorScheme.onSheetContent, text = if (total > 0) "$current / $total" else "--")`（`:438-441`）。
- **第三行（书源名）** `:443-466`：条件 `if (!isLocal && sourceActions != null && !book?.originName.isNullOrBlank())`；`AppText(book.originName, style = labelSmall, color = onSurfaceVariant, maxLines = 1, Ellipsis)` 且 `clickable { sourceMenuExpanded = true }`，展开 `ReadMenuSourceDropdown(bookSource, payVisible = chapterPayable, onLogin/onPay/onEdit/onDisable)`（`:455-464`）。
- `isLocal` 定义 `:381`：`val isLocal = book?.isLocal == true`。
- 头部**没有**独立动作按钮：签名 `:370-378` 只有 `book / bookSource / onOpenBookInfo / onOpenChapterUrl / onToggleReadUrlInBrowser / sourceActions / chapterPayable`，书源动作全部收在 originName 的下拉菜单内。
- 书源动作的唯一来源：`app/src/main/java/io/legado/app/ui/book/read/ReadBookRouteScreen.kt:926-931` 构造 `ReaderBookSourceActions(onLogin = ShowLogin, onPay = PayAction, onEdit = OpenSourceEdit, onDisable = DisableSource)`；`:921` `bookSource = state.bookSource`；`:932` `chapterPayable = state.chapterPayable`。

### 本地事实

- **不是 sheet，是路由级整页**：挂载点 `entry/src/main/ets/pages/Index.ets:8390-8400`，`this.route === AppRoute.CATALOG` 时渲染 `CatalogPage({ book, selectedChapter, bookmarks, markings, useTitleReplace, showWordCount, onBack, onOpenBookmark, onEditBookmark ... })`。
- **容器自绘** `entry/src/main/ets/pages/CatalogPage.ets:944-1022`：根 `Stack({ alignContent: Alignment.Bottom })`（`:945`）；遮罩 `Column().width('100%').height('100%').backgroundColor('#99000000')` + `onClick` 回退（`:946-950`）；内容 `Column.height('72%')`（`:1016`）、`backgroundColor('#17181E')`（`:1017`）、`borderRadius({ topLeft: 22, topRight: 22 })`（`:1018`）。
- **拖拽条自绘** `:953-959`：`Row().width(32).height(4).backgroundColor('#C6C7CE').borderRadius(4).margin({ top: 9, bottom: 16 })`，并 `.onClick(() => this.onBack())` —— 点击即关，不跟手拖拽。
- **头部 Row** `:961-978`：
  - 书封 `:962` `BookCover({ book: this.book, mini: true })`；`entry/src/main/ets/components/BookCover.ets:313` mini 宽 48、`:335` mini 高 68 → **48 × 68vp**。
  - 书名 `:964` `Text(this.book.title).fontSize(13).fontColor('#ECEEF2').maxLines(1)`，无点击事件。
  - 副标题 `:965` `Text(this.book.lastChapter).fontSize(10).fontColor('#AEB0B9').margin({ top: 4 }).maxLines(1)`，无 marquee、无点击。
  - 计数 `:970-975` `Text(current + ' / ' + total).fontSize(10).fontColor('#ECEEF2').padding({ left: 9, right: 9, top: 6, bottom: 6 }).backgroundColor('#101116').borderRadius(14)`。
  - 头部 padding `:978` `{ left: 14, right: 14, bottom: 12 }`。
- **无书源名行、无书源动作**：`CatalogPage.ets` 全文无 `originName` / `onLogin` / `onPay` / `onEdit` / `onDisable` / `sourceActions` 成员；书源取值只有 `:385-392` `getSourceLabel()` —— 网络书恒 `'--'`，本地书按 format 返回 `本地 EPUB` / `本地 PDF` / `本地 MOBI` / `本地 UMD` / `本地 TXT` / `本地`。

### 差异

| 维度 | 上游 | 本地 |
| --- | --- | --- |
| 容器 | `AppModalBottomSheet`（`ModalBottomSheet` + `BottomSheetDefaults.DragHandle`），`heightIn(max = 0.72 屏高)`（`ReaderBookSheet.kt:256-263`、`:244-247`） | 自绘 `Stack` + `Column.height('72%')`（`CatalogPage.ets:945`、`:1016`），无系统 sheet 手势 |
| 圆角 | 平台 Material3 默认形状，代码未传 shape（`AppModalBottomSheet.kt:145-153`） | 显式 `borderRadius({ topLeft: 22, topRight: 22 })`（`CatalogPage.ets:1018`） |
| 拖拽条 | `BottomSheetDefaults.DragHandle(color = onSurfaceVariant)`，跟手拖拽（`AppModalBottomSheet.kt:150`） | `32×4`、`'#C6C7CE'`、圆角 4、margin top 9 / bottom 16，`onClick` 直接关闭（`CatalogPage.ets:953-959`） |
| 左右内边距 | 头部 `Box(horizontal = 16.dp)`；Tab 行 `padding(start = 16, end = 16)`（`ReaderBookSheet.kt:264`、`:295-297`） | 头部 14 / 14（`CatalogPage.ets:978`）；Tab 行首尾 12（`:990`） |
| 书封尺寸 | `width(40.dp)` + `aspectRatio(5f/7f)` = 40×56（`ReaderBookSheet.kt:398`、`CoilBookCover.kt:352-354`） | `mini: true` = 48×68（`CatalogPage.ets:962`、`BookCover.ets:313`、`:335`） |
| 书名 | `labelLargeEmphasized`（M3 labelLarge 14.sp + Medium），maxLines 2，可点进详情（`ReaderBookSheet.kt:403-413`） | `fontSize(13)`、maxLines 1、不可点（`CatalogPage.ets:964`） |
| 副标题 | `labelSmallEmphasized` + `basicMarquee()` + `combinedClickable`（单击开章节 URL / 长按切浏览器），条件 `!isLocal && onOpenChapterUrl != null`（`ReaderBookSheet.kt:417-437`） | `fontSize(10)` 纯文本，无滚动无交互（`CatalogPage.ets:965`） |
| 计数徽标 | `TextCard(backgroundColor = onSheetContent)`，主题色（`ReaderBookSheet.kt:438-441`） | `fontSize(10)` + `'#ECEEF2'` + `bg '#101116'` + radius 14，全硬编码（`CatalogPage.ets:970-975`） |
| 书源行 | 有，条件 `!isLocal && sourceActions != null && !originName.isNullOrBlank()`（`ReaderBookSheet.kt:443`） | 无 |
| 书源动作 | `ReadMenuSourceDropdown`：登录 / 购买 / 编辑书源 / 禁用书源，`payVisible = chapterPayable`（`ReaderBookSheet.kt:455-464`） | 无 |

**书源动作显示条件（顺带确认项）**：上游要同时满足三条才出现 —— ① `!isLocal`（`ReaderBookSheet.kt:443`）；② `sourceActions != null`，即 `ReadBookRouteScreen.kt:926-931` 传入了非空 `ReaderBookSourceActions`；③ `!book?.originName.isNullOrBlank()`。本地 `CatalogPage.ets` 这三条一条都没有对应实现：既没有 `sourceActions` 参数，也没有 `originName` 渲染，也没有登录/购买/编辑/禁用任何入口。

---

## 2. 四选项切换控件

### 上游事实（`CardTabRow`）

组件定义：`app/src/main/java/io/legado/app/ui/widget/components/tabRow/CardTabRow.kt:36-141`

- 签名 `:36-44`：`CardTabRow(tabTitles, selectedTabIndex, onTabSelected, onTabLongClick: ((Int) -> Unit)? = null, modifier, tabEndContent, scrollable = false)`。
- 间距 `:47`：`val gap = with(LocalDensity.current) { 8.dp.roundToPx() }`；`:78` `horizontalArrangement = Arrangement.spacedBy(8.dp)`。
- 容器 `:101-113`：`NormalCard(onClick, onLongClick = onTabLongClick?.let { { it(index) } }, modifier = if (scrollable) Modifier.widthIn(min = 48.dp, max = 180.dp) else Modifier.weight(1f), containerColor, contentColor, cornerRadius = 12.dp)` → 非 scrollable 时 **`weight(1f)` 等宽**。
- 选中背景 `:82-90`：选中 `secondaryContainer`，未选 `surfaceContainerLow`（`animateColorAsState`）。
- 文字色 `:91-99`：选中 `onSecondaryContainer`，未选 `onSurfaceVariant`。
- 内边距 `:118`：`Box.padding(horizontal = if (scrollable) 16.dp else 8.dp, vertical = 8.dp)`，`contentAlignment = Alignment.Center`（`:119`）。
- 文字 `:121-131`：`AppText(style = labelMediumEmphasized, fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal, color = contentColor, maxLines = 1, textAlign = TextAlign.Center)`。
- 颜色动画 `:70`：`val animSpec = if (isSelectionChanged) tween<Color>(durationMillis = 200) else snap()`。

调用点 `ReaderBookSheet.kt:275-298`：`tabTitles = listOf(information, chapter_list, bookmark, marks)`（`:276-281`）；`modifier = Modifier.fillMaxWidth().padding(start = 16.dp, top = 8.dp, end = 16.dp)`（`:295-297`）。

**长按进全屏** —— `ReaderBookSheet.kt:288-294` 源码：

```kotlin
onTabLongClick = { index ->
    val tab = ReaderBookSheetTab.entries[index]
    if (tab != ReaderBookSheetTab.Marks) {
        onDismissRequest()
        onOpenFullScreen(tab)
    }
},
```

判定条件即 `tab != ReaderBookSheetTab.Marks`：information / chapter_list / bookmark 三页长按 = 关闭 sheet + 打开对应全屏页；marks 长按无动作。

### 本地事实

`entry/src/main/ets/pages/CatalogPage.ets:980-998`：

- 结构 `:980-981`：`Row() { ForEach([0, 1, 2, 3], ...) }`，每项是裸 `Text`，不是卡片组件。
- 字号 `:983` `fontSize(11)`。
- 文字色 `:984`：选中 `'#F0F1F5'`，未选 `'#B0B2BC'`。
- `:985` `textAlign(TextAlign.Center)`；`:986` `layoutWeight(1)` 等宽。
- 内边距 `:987` `padding({ top: 8, bottom: 8 })` —— **无水平内边距**。
- 背景 `:988`：选中 `'#454B62'`，未选 `this.themeColorSurfaceElevated`。
- 圆角 `:989` `borderRadius(12)`。
- 外边距 `:990` `margin({ left: index === 0 ? 12 : 4, right: index === 3 ? 12 : 4 })` → 相邻 tab 间距 4+4 = 8。
- 交互 `:991-994` 仅 `onClick`：设 `this.selectedTab = index`，`index === 1` 时 `scrollToCurrentChapter()`。
- **无长按**：`:980-998` 整段只有 `onClick`；`CatalogPage.ets` 全文的 `LongPressGesture` 只出现在目录行 `:767`、书签行 `:877`、笔记行 `:935`，tab 条上没有；也没有任何「全屏页」路由目标。
- 文案 `:278-283` `getTabLabel()`：`信息` / `目录` / `书签` / `笔记`。

### 差异

- **圆角**：上游 `cornerRadius = 12.dp`（`CardTabRow.kt:113`）；本地 `borderRadius(12)`（`CatalogPage.ets:989`）—— 数值相同。
- **等宽**：上游 `Modifier.weight(1f)`（`CardTabRow.kt:110`）；本地 `layoutWeight(1)`（`CatalogPage.ets:986`）—— 相同。
- **间距**：上游 `spacedBy(8.dp)`（`CardTabRow.kt:78`）；本地 margin 4+4 = 8（`CatalogPage.ets:990`）—— 等效。
- **字号与字重**：上游 `labelMediumEmphasized`（`CardTabRow.kt:123`，M3 labelMedium = 12.sp + Medium），选中再 `FontWeight.Bold`（`:124`）；本地 `fontSize(11)` 且不区分字重（`CatalogPage.ets:983`）→ 本地小 1vp、选中无加粗。
- **选中背景**：上游 `secondaryContainer` 主题色（`CardTabRow.kt:84`）；本地硬编码 `'#454B62'`（`CatalogPage.ets:988`）。
- **选中文字色**：上游 `onSecondaryContainer`（`CardTabRow.kt:93`）；本地硬编码 `'#F0F1F5'`（`CatalogPage.ets:984`）。
- **未选背景**：上游 `surfaceContainerLow`（`CardTabRow.kt:86`）；本地 `themeColorSurfaceElevated`（`CatalogPage.ets:988`）。
- **未选文字色**：上游 `onSurfaceVariant`（`CardTabRow.kt:95`）；本地硬编码 `'#B0B2BC'`（`CatalogPage.ets:984`）。
- **内边距**：上游 `padding(horizontal 8.dp, vertical 8.dp)`（`CardTabRow.kt:118`）；本地只有 `top 8 / bottom 8`，无水平内边距（`CatalogPage.ets:987`）。
- **颜色过渡**：上游 `tween 200ms`（`CardTabRow.kt:70`）；本地三元直接赋值，无动画（`CatalogPage.ets:984-988`）。
- **长按**：上游有，前三页 `onDismissRequest()` + `onOpenFullScreen(tab)`，`Marks` 除外（`ReaderBookSheet.kt:288-294`）；本地完全没有长按手势，也没有对应的全屏目标页。

---

## 3. 四页内容

### 上游事实

**information（信息页）** —— `ReaderBookSheet.kt:503-538`

- 组件：`ReaderBookInformation(book)`，内部 `LazyColumn(modifier = Modifier.fillMaxSize(), contentPadding = PaddingValues(vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(8.dp))`（`:519-523`）。
- 行组件 `InformationRow` `:540-563`：`NormalCard(cornerRadius = 14.dp, containerColor = surfaceContainerLow)` + `Column(padding(horizontal = 12.dp, vertical = 10.dp), spacedBy(3.dp))`；label `labelMediumEmphasized` + `colorScheme.primary`；value `bodyMedium` + `onSurfaceVariant`，空值显示 `"--"`。
- 四行：作者 `author`（`:524`）、书源 `book_source` 取 `originName.ifBlank { origin }`（`:525-530`）、备注 `book_remark`（`remark` 非空才显示，`:531-533`）、简介 `book_intro`（`getDisplayIntro()` 经 `HtmlFormatter.formatReadableText` 清洗后非空才显示，`:515-518`、`:534-536`）。
- **无空态文案**。

**chapter_list（目录页）** —— `ReaderBookSheet.kt:653-799`

- 工具条 `:726-778`：`Row(padding(vertical = 8.dp), spacedBy(8.dp))` 内 `CompactSearchField(placeholder = search_chapters, weight(1f))`（`:735-740`）+ 4 个 `CompactToolIconBox`：`Icons.Default.FindReplace`（`use_replace_rule`，`:741-746`）、`Icons.Default.Numbers`（`show_word_count`，`:747-752`）、`Icons.Default.SwapVert`（`reverse_toc`，`:753-758`）、`Icons.Default.MoreVert`（`more_menu`，`:759-777`，挂 `RoundDropdownMenu { ReaderBookTocMenu }`）。
- 列表 `:779-797`：`Box(weight(1f)) { ReaderSheetChapterList(...); AppFloatingActionButtonMenu(items = fabItems, visible = selected, align = BottomEnd, offset = (x = 8.dp, y = 8.dp)) }`。
- 多选 FAB 七项 `:677-711`：`Icons.Default.SelectAll`（`select_all`，`:689`）、`Icons.Default.SwapVert`（`invert_selection`，`:692`）、`Icons.Default.BookmarkAdd`（`bookmark_add`，`:695`）、`Icons.Default.Download`（`download_selected`，`:698`）、`Icons.Default.Groups`（`cast_assignment_delete`，`:701`）、`Icons.Default.DownloadForOffline`（`read_aloud_audio_download_delete`，`:704`）、`Icons.Default.Clear`（`cancel`，`:707`）。
- 菜单 `ReaderBookTocMenu` `:1069-1114`：`download_all`（`:1080-1083`）→ 含卷时追加 `expand_volume`（`:1084-1088`）+ `coll_volume`（`:1089-1092`）→ `update_toc`（`:1094-1097`）→ `book.isLocal == true` 时 `isLocalTxt` 才加 `txt_toc_rule`（`:1099-1107`），再加 `split_long_chapters`（`:1108-1112`）。
- **无空态文案**（`ReaderSheetChapterList` `:801-849` 内无 `EmptyMessage`）。

**bookmark（书签页）** —— `ReaderBookSheet.kt:1117-1175`

- 顶部 `:1127-1139`：`Row(padding(vertical = 8.dp), spacedBy(8.dp, Alignment.End))` 内 `CompactSearchField(placeholder = search「Search」, weight(1f))`。
- 菜单 `:1140-1166`：`CompactToolIconBox(Icons.Default.MoreVert, more_menu)` + `RoundDropdownMenu`，两项：`export_bookmarks_json`（文件名 `"${book.name}_$date.json"`，`:1151-1157`）、`export_bookmarks_markdown`（`.md`，`:1158-1164`）；`date = SimpleDateFormat("yyyyMMdd_HHmm")`（`:1125`）。
- 列表 `:1206-1210`：`LazyColumn(contentPadding = PaddingValues(bottom = 24.dp), spacedBy(6.dp))`；首次定位 `indexOfLast { it.chapterIndex <= currentChapterIndex }.coerceAtLeast(0)` 后 `scrollToItem`（`:1187-1194`）。
- **空态文案原文** `:1196-1204`：`Box(fillMaxSize, contentAlignment = Center) { EmptyMessage(stringResource(R.string.no_bookmark)) }`，字符串 `no_bookmark = "No Bookmarks"`（`app/src/main/res/values/strings.xml:1901`）。`EmptyMessage` 由随机颜文字（`32.sp`）+ 文案组成，见 `app/src/main/java/io/legado/app/ui/widget/components/EmptyMessage.kt:32-94`（`:40-43` 七种颜文字默认值：`(；′⌒`)` / `(つ﹏⊂)` / `(•̀ᴗ•́)و` / `(๑•́ ₃ •̀๑)` / `(눈‸눈)` / `(ಥ﹏ಥ)` / `(｡•́︿•̀｡)`）。

**marks（笔记页）** —— `ReaderBookSheet.kt:1302-1341`

- 组件 `ReaderBookMarkingsPage(markings, currentChapterIndex, currentBookUrl, onMarkingNavigate, onMarkingEdit)` —— **无搜索框、无菜单**。
- **空态文案原文** `:1310-1318`：`EmptyMessage(stringResource(R.string.marks_empty))`，`marks_empty = "No marks yet"`（`strings.xml:426`）。
- 列表 `:1320+`：`LazyColumn(spacedBy(6.dp))`。

### 本地事实

**信息页** `entry/src/main/ets/pages/CatalogPage.ets:618-632`

- `Scroll` + `Column(padding({ top: 8, bottom: 14 }))`，三行 `CatalogInformationRow`：`:621` `'作者'`、`:622` `'书源'` + `getSourceLabel()`、`:623-625` `description` 非空才 `'简介'`。
- 行组件 `CatalogInformationRow` `:1025-1049`：`Column` padding `{ left: 12, right: 12, top: 10, bottom: 10 }`，`backgroundColor(themeColorSurfaceSecondary)`、`borderRadius(14)`；label `fontSize(11)` + Medium + `themeColorAccent`；value `fontSize(13)` + `'#D4D5DB'` + `lineHeight(19)` + `margin({ top: 3 })`，空值 `'--'`。
- **无「备注」行**：`CatalogPage.ets` 全文 grep `remark` 零命中（`entry/src/main/ets/model/Book.ets:53` 其实有 `remark?: string` 字段，只是本页没渲染）。
- **无空态**（与上游同）。

**目录页** `CatalogPage.ets:633-806`

- 搜索 `:636-639`：`TextInput({ placeholder: '搜索章节…' }).fontSize(12).fontColor('#E1E2E8').placeholderColor('#A0A2AB').backgroundColor(themeColorSurfaceSecondary).borderRadius(12).layoutWeight(1)` —— **无放大镜图标**。
- 工具图标 5 个：`profileClose` 16（清空，`:641-642`）、`profileFindReplace` 17（`:644-647`）、`profileTimeline` 17（字数开关，`:648-651`）、`swap` 18（排序，`:652-653`）、`more` 18（`:654-668`，`Stack().width(28).height(32)` + `bindPopup(CatalogMoreMenu)`）。
- 自绘状态行 `:672-678`：`Text(ascending ? '正序' : '倒序').fontSize(10).fontColor('#AEB0B9')` + `Blank()` + `Text('共 N 章').fontSize(10).fontColor('#AEB0B9')`，padding `{ left: 16, right: 16, bottom: 7 }`。
- 多选工具条 `:681-707`：`Text('已选 N 章')` 11 `'#DCDDE4'` + `Text('操作')` 11 `'#C4D1FF'`（`bindPopup(ChapterSelectionMenu)`）+ `Text('完成')` 11 `'#C4D1FF'`。
- **空态原文** `:709-713`：`Text(query 非空 ? '没有找到相关章节' : '暂无目录').fontSize(13).fontColor('#AEB0B9')`（无图标）。
- 菜单 `catalogMoreItems :496-507` 仅 3 项：`'更新目录'`（`:500`，`isLocalTxt` 才 push）、`'替换规则'`（`:502`，恒有）、`'本地 TXT 目录规则'`（`:504`，`book.isLocal` 才 push）。
- 多选菜单 `chapterSelectionItems :589-592` 仅 4 项：`'全选'` / `'反选'` / `'加书签（N）'` / `'取消选择'`；`:583-588` 注释自陈「后三项属于下载与朗读链路，本地 TXT 离线阅读没有这两个功能」。

**书签页** `CatalogPage.ets:807-889`

- 搜索 `:811-813`：`TextInput({ placeholder: '搜索' }).fontSize(12).fontColor('#E1E2E8').placeholderColor('#A0A2AB').backgroundColor(themeColorSurfaceSecondary).borderRadius(12)`。
- 右侧 `profileClose` + `more` 18（`:815-836`），`more` 开 `BookmarkExportMenu`；导出两项 `bookmarkExportItems :475-479`：`'导出为 JSON'` / `'导出为 Markdown'`（**无文件名参数**）。
- **空态原文** `:838-846`：`AppGlyph('bookmark', 30, themeColorAccent)` + `Text(query 非空 ? '没有找到相关书签' : '暂无书签').fontSize(14).fontColor('#AEB0B9').margin({ top: 8 })`。
- 条目 `:851-879`：章名 `fontSize(13)`、`fontColor(isCurrent ? '#F0F1F5' : '#DCDDE4')`、`maxLines(1)`（`:853-857`）；当前章 `AppGlyph('locate', 16)`（`:858-861`）；`bookText` 12 `'#BFC1CA'` maxLines 2（`:863-866`）；`content` 11 `themeColorAccent` maxLines 2（`:867-870`）；容器 `padding(12/12/10/10)`、`bg(isCurrent ? '#303442' : themeColorSurfaceSecondary)`、`radius(12)`、`onClick` 编辑、`LongPressGesture(500)` 跳转（`:873-878`）。

**笔记页** `CatalogPage.ets:890-941`

- **无搜索框**（与上游相同）：全文 `TextInput` 只有两处 —— `:636`（目录页 `搜索章节…`）与 `:811`（书签页 `搜索`）；笔记页 `:890-941` 段内没有任何 `TextInput`，也没有 `more` 菜单。空态里引用的 `this.markQuery`（`:895`）是与书签页共用的同一个 `@State markQuery`（声明于 `:85`），笔记页本身没有输入入口。
- **空态原文** `:892-900`：`AppGlyph('profileNoteAdd', 28, themeColorAccent)` + `Text(query 非空 ? '没有找到相关笔记' : '暂无笔记').fontSize(14).fontColor('#AEB0B9')`。
- 条目 `:905-937`：时间 `fontSize(10)` `'#C5C7D0'`（`:907-908`）、章名 `fontSize(10)` `themeColorTextTertiary`（`:909-912`）、`'其他书源'` `fontSize(10)` `'#E57373'`（`:913-915`）、当前章 `AppGlyph('locate', 12, '#C5C7D0')`（`:916-918`）、`selectedText` 13 `'#E0E1E6'` lineHeight 19 maxLines 2（`:920-924`）、`note` 12 `themeColorAccent` lineHeight 17 maxLines 2（`:925-929`）。

### 差异 / 上游有本地没有的项

- **信息页缺「备注」行**：上游 `ReaderBookSheet.kt:531-533` 有 `book_remark`（`strings.xml:2067` = `Book Alias`）；本地 `CatalogPage.ets:618-632` 只有作者/书源/简介三行。
- **信息页「书源」取值语义不同**：上游取 `originName.ifBlank { origin }`，即真实书源名（`ReaderBookSheet.kt:525-530`）；本地 `getSourceLabel()`（`CatalogPage.ets:385-392`）网络书恒为 `'--'`，本地书返回 `本地 TXT` 之类的格式名 —— 本地从不显示书源名。
- **信息页简介未清洗**：上游先过 `HtmlFormatter.formatReadableText`（`ReaderBookSheet.kt:515-518`）；本地 `:623-625` 直接渲染 `description`。
- **信息页行间距**：上游 `spacedBy(8.dp)`（`ReaderBookSheet.kt:519-523`）；本地三行紧贴，无行间距。
- **目录页缺 4 个菜单项**：上游 `ReaderBookTocMenu` 有 `download_all` / `expand_volume` / `coll_volume` / `split_long_chapters`（`ReaderBookSheet.kt:1080-1112`）；本地 `catalogMoreItems :496-507` 只有 `'更新目录'` / `'替换规则'` / `'本地 TXT 目录规则'`。
- **目录页多选缺 3 项**：上游 `fabItems` 七项（`ReaderBookSheet.kt:689-707`）；本地 `chapterSelectionItems :589-592` 四项，缺 `Download`（下载选中）/ `Groups`（删除角色分配）/ `DownloadForOffline`（删除朗读音频）。
- **目录页搜索框**：上游 `CompactSearchField` 带 `Icons.Default.Search` 14.dp、`RoundedCornerShape(10.dp)`、`height(32.dp)`（`ReaderBookSheet.kt:565-617`）；本地 `TextInput` 无图标、`borderRadius(12)`、高度由内容撑开（`CatalogPage.ets:636-639`）。
- **目录页工具图标**：上游 4 个 `CompactToolIconBox`（`size(32.dp)`、`RoundedCornerShape(10.dp)`、选中 `secondaryContainer`，`ReaderBookSheet.kt:619-651`）；本地 5 个裸 `AppGlyph`（`profileClose` 16 / `profileFindReplace` 17 / `profileTimeline` 17 / `swap` 18 / `more` 18），无 32dp 点击盒、无选中底色。
- **目录页多出一行**：本地 `:672-678` 的 `'正序'/'倒序'` + `'共 N 章'` 状态行上游没有。
- **目录页空态**：上游 `ReaderSheetChapterList`（`ReaderBookSheet.kt:801-849`）无空态；本地有 `'暂无目录'` / `'没有找到相关章节'`（`CatalogPage.ets:709-713`）。
- **书签页空态形态**：上游 `EmptyMessage` = 随机颜文字（32.sp）+ 文案 `No Bookmarks`（`ReaderBookSheet.kt:1196-1204`、`EmptyMessage.kt:32-94`）；本地 = 图标 `AppGlyph('bookmark', 30)` + `'暂无书签'`（`CatalogPage.ets:838-846`）。
- **笔记页空态形态**：上游颜文字 + `No marks yet`（`ReaderBookSheet.kt:1310-1318`、`strings.xml:426`）；本地图标 `profileNoteAdd` 28 + `'暂无笔记'`（`CatalogPage.ets:892-900`）。
- **笔记页搜索入口**：上游 `ReaderBookMarkingsPage` 签名无搜索参数、无搜索框（`ReaderBookSheet.kt:1302-1309`）；本地笔记页同样没有 `TextInput`（`CatalogPage.ets:890-941` 段内无输入框，`:895` 只读共用的 `markQuery` 状态），两边一致。
- **书签导出文件名**：上游带 `"${book.name}_$date.json/.md"`（`ReaderBookSheet.kt:1151-1164`）；本地菜单项只有标题 `'导出为 JSON'` / `'导出为 Markdown'`（`CatalogPage.ets:475-479`），无文件名参数。
- **书签/笔记条目字重**：上游章名用 `labelMediumEmphasized`（Medium，`ReaderBookSheet.kt:1260-1265`），正文用 `bodyMedium`；本地一律裸 `fontSize`，无字重区分。

---

## 4. 目录列表项

### 上游事实 —— `ReaderSheetChapterItem`

`app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:889-968`

- 签名 `:889-897`：`ReaderSheetChapterItem(item, showWordCount, selectionMode, onClick, onLongClick, onDownloadClick, modifier)`。
- **容器与三态背景** `:899-903`：`containerColor = when { isSelected -> primaryContainer; isDur -> secondaryContainer; else -> surfaceContainerLow }`；文字色 `:904-908` 对应 `onPrimaryContainer` / `onSecondaryContainer` / `onSurface`。
- 卡片 `:909-914`：`NormalCard(onClick, onLongClick, cornerRadius = 12.dp, containerColor, contentColor)`。
- **缩进层级** `:915-917`：`modifier.fillMaxWidth().padding(start = (item.tocLevel.coerceIn(0, 6) * 10).dp)` → 每级 +10dp，最多 6 级（60dp），**没有基础偏移**。
- 内边距 `:919-921`：`Column(Modifier.padding(start = 12.dp, end = 4.dp, top = 12.dp, bottom = 12.dp))`。
- **标题行** `:924-954`：`Row(verticalAlignment = Alignment.CenterVertically)`；先 `if (item.isVip && !item.isPay)` 显示 `Icons.Default.Lock`（`:925-934`，`size(14.dp).padding(end = 4.dp)`，`tint = colorScheme.error`，`contentDescription = stringResource(R.string.a11y_vip_locked)`）；再 `AppText(item.title, weight(1f), style = labelMediumEmphasized, color = contentColor, maxLines = 2, Ellipsis)`（`:935-942`）；再 `ChapterStatusIcons(item, iconSize = 14.dp, spacing = 3.dp, modifier = Modifier.padding(start = 4.dp))`（`:943-948`）；最后 `ReaderSheetChapterStatus(item, showWordCount, enabled = !selectionMode, onDownloadClick)`（`:949-954`）。
- **tag 第二行** `:956-965`：`if (!item.tag.isNullOrBlank())` → `AppText(item.tag, padding(top = 2.dp), style = labelSmall, color = contentColor.copy(alpha = 0.72f), maxLines = 1, Ellipsis)`。

**章序号格式**：章节标题直接用 `item.title`（`:936`），上游不在列表行里另外拼序号；只有**笔记条目**的章名回退才用 `chapter_index_format = "Chapter %1$d"`（`strings.xml:2869`，`ReaderBookSheet.kt:1387-1396`）。

**字数 / 更新时间 / 已读标记**：

- **字数** `:970-1024` `ReaderSheetChapterStatus`：`showCount = showWordCount && wordCount 非空 && downloadState ∈ {LOCAL, SUCCESS}`（`:977-979`）；命中时 `NormalCard(cornerRadius = 8.dp, containerColor = isDur ? primaryContainer : surfaceContainer, padding(horizontal = 8.dp))` 内 `AppText(wordCount, style = labelSmallEmphasized.copy(fontSize = 8.sp), color = isDur ? onPrimaryContainer : onSurfaceVariant, padding(horizontal = 6.dp, vertical = 2.dp))`（`:981-999`）。
- **下载/阅读状态图标** `:1001-1022`：`isDur -> Icons.Default.LocationOn`；`DOWNLOADING -> AppContainedLoadingIndicator(size 16.dp)`；`SUCCESS -> Icons.Default.CheckCircle`；`ERROR -> Icons.Default.Refresh`；`NONE -> Icons.Outlined.DownloadForOffline`。
- **状态按钮盒** `:1030-1045` `ReaderSheetStatusIconButton`：`Box(Modifier.size(width = 32.dp, height = 16.dp).clip(RoundedCornerShape(8.dp)).clickable(enabled, onClick), contentAlignment = Center)`。
- **更新时间**：列表行**没有**更新时间字段（`ReaderSheetChapterItem` 全文无 update time / date）。
- **已读标记**：靠 `isDur` 的 `secondaryContainer` 底色 + `Icons.Default.LocationOn` 表达（`:901`、`:1001`），不是单独的文字标记。

**卷行** `ReaderSheetVolumeItem` `:851-887`：`NormalCard(cornerRadius = 12.dp, containerColor = surfaceContainerLow)`（`:858-861`）；缩进同样 `(tocLevel.coerceIn(0, 6) * 10).dp`（`:864`）；`Row(padding(horizontal = 12.dp, vertical = 8.dp))`（`:866-868`）；`Icons.Default.ExpandMore` `size(18.dp).rotate(collapsed ? -90f : 0f)` `tint = colorScheme.primary`（`:870-877`）；标题 `AppText(style = labelLargeEmphasized, padding(start = 8.dp), maxLines = 1)`（`:878-884`）。

### 本地事实 —— `CatalogPage.ets:716-772`

- 列表 `:716-719`：`List` + `LazyForEach(this.chapterDataSource, ...)`；`:720` `ListItem`。
- **多选勾选圈** `:723-733`：`Column().width(18).height(18).borderRadius(9)`，背景 `sel ? '#C4D1FF' : '#00000000'`，边框 `1.5` 宽 `sel ? '#C4D1FF' : '#7A7D88'`，内含 `AppGlyph({ name: 'profileCheck', glyphSize: 12, tint: '#1A1B21' })`；外层 `Stack().width(26).margin({ right: 2 })`。
- **卷图标** `:735-738`：`Image($r('app.media.profile_expand_more')).width(14).height(14).fillColor('#AEB0B9')`，`rotate({ angle: collapsed ? -90 : 0 })`，`margin({ right: 4 })`。
- **标题** `:740-743`：`Text(chapter.title).fontSize(isVolume ? 13 : 12).fontWeight(isVolume ? FontWeight.Medium : FontWeight.Normal).fontColor(this.isChapterSelected(chapter.index) ? '#F0F1F5' : (isVolume ? '#DCDDE4' : '#D4D5DB')).layoutWeight(1).maxLines(1)`。注意 `isChapterSelected()`（`:273-276`）的实现是 `chapterIndex === (this.book.chapterIndex ?? ...)`，语义是**当前阅读章**，与多选集合 `selectedChapterIndexes`（`:131`）无关。
- **字数** `:745-748`：`if (this.showWordCount && chapter.wordCount.length > 0) Text(chapter.wordCount).fontSize(10).fontColor('#AEB0B9').margin({ right: 8 })` —— 裸文字，无卡片背景、无 8.sp、**不受下载状态门控**。
- **当前章标记** `:749-751`：`Image($r('app.media.app_locate')).width(16).height(16).fillColor('#C4D1FF')`。
- **缩进与内边距** `:755`：`padding({ left: 12 + Math.min(6, Math.max(0, chapter.tocLevel)) * 10, right: 12, top: 11, bottom: 11 })` → 每级 +10，但**有 12 的基础偏移**，且 left/right 同为 12（上游 end 只有 4）。
- **背景两态** `:756`：`.backgroundColor(this.isChapterSelected(chapter.index) ? '#454B62' : this.themeColorSurfaceSecondary)` —— 两态分别是「当前阅读章」与「其它」，**多选集合不影响行背景**（多选只体现在 `:723-733` 的勾选圈），也没有上游 `isSelected -> primaryContainer` 那种整行高亮。
- **圆角** `:757`：`borderRadius(10)`。
- **交互** `:758-765` 单击（多选态切换勾选，否则跳章）；`:767-769` `LongPressGesture({ duration: 500 })` 进多选。
- **外边距** `:770`：`margin({ left: 12, right: 12, bottom: 6 })`。
- **吸顶卷头** `:792-801`：`Text(stickyVolumeTitle).fontSize(11).fontColor('#DCDDE4').maxLines(1).padding(8/8/6/6).backgroundColor(themeColorSurfaceSecondary).borderRadius(8).margin({ left: 16, top: 4 }).onClick(() => this.scrollToStickyVolume())` —— 上游无此组件。

**章序号格式**：本地 `getChapterFallbackName` `:304-306` 返回 `'第 N 章'`，仅在标题为空时作为回退（与上游 `Chapter %1$d` 同位置、同用途）。

### 差异

| 维度 | 上游 `ReaderBookSheet.kt` | 本地 `CatalogPage.ets` |
| --- | --- | --- |
| 缩进 | `tocLevel.coerceIn(0,6) * 10` dp，无基础偏移（`:915-917`） | `12 + min(6, max(0, tocLevel)) * 10`，多 12 基础量（`:755`） |
| 右内边距 | `end = 4.dp`（`:919`） | `right: 12`（`:755`） |
| 上下内边距 | `top/bottom = 12.dp`（`:919`） | `top/bottom = 11`（`:755`） |
| 圆角 | `cornerRadius = 12.dp`（`:911`） | `borderRadius(10)`（`:757`） |
| 背景态数 | 三态：`isSelected -> primaryContainer`（多选选中）/ `isDur -> secondaryContainer`（当前章）/ `surfaceContainerLow`（`:899-903`） | 两态：当前阅读章 `'#454B62'` / 其它 `themeColorSurfaceSecondary`（`:756`）；多选选中不改行背景，只加左侧勾选圈（`:723-733`） |
| 标题字重 | `labelMediumEmphasized`（Medium），maxLines **2**（`:935-942`） | `isVolume ? Medium : Normal`，maxLines **1**（`:740-743`） |
| 字数 | `NormalCard(radius 8, padding horizontal 8)` 内 `labelSmallEmphasized.copy(fontSize = 8.sp)`，且仅 `showWordCount && wordCount 非空 && downloadState ∈ {LOCAL,SUCCESS}` 才显示（`:977-999`） | 裸 `Text` `fontSize(10)` `'#AEB0B9'`，仅 `showWordCount && wordCount.length > 0`，不看下载状态（`:745-748`） |
| 当前章标记 | `isDur` 时 `Icons.Default.LocationOn`（`:1001`），位于状态槽内 | 当前阅读章时 `Image($r('app.media.app_locate'))` 16×16 `'#C4D1FF'`（`:749-751`），位于标题右侧 |
| 下载状态图标 | `CheckCircle` / `Refresh` / `DownloadForOffline` / `AppContainedLoadingIndicator` 四态（`:1002-1022`） | 无 |
| 状态按钮盒 | `Box(32.dp × 16.dp).clip(RoundedCornerShape(8.dp))`（`:1030-1045`） | 无 |
| VIP 锁 | `if (item.isVip && !item.isPay)` → `Icons.Default.Lock` 14.dp `error` 色（`:925-934`） | 无 |
| tag 第二行 | `labelSmall` + `alpha 0.72f`，maxLines 1（`:956-965`） | 无 |
| 章状态图标组 | `ChapterStatusIcons(iconSize = 14.dp, spacing = 3.dp)`（`:943-948`） | 无 |
| 卷行图标 | `Icons.Default.ExpandMore` 18.dp，`rotate(collapsed ? -90f : 0f)`，`tint = primary`（`:870-877`） | `profile_expand_more` 14×14 `'#AEB0B9'`，`rotate(collapsed ? -90 : 0)`（`:735-738`） |
| 卷行内边距 | `Row(padding(horizontal = 12.dp, vertical = 8.dp))`（`:866-868`） | 与章行共用 `top/bottom 11`（`:755`） |
| 吸顶卷头 | 无 | 有，`radius 8` + `themeColorSurfaceSecondary`（`:792-801`） |
| 列表行间距 | `spacedBy(4.dp)` + `contentPadding(bottom = 88.dp)`（`ReaderSheetChapterList` `:801-849`） | `margin({ left: 12, right: 12, bottom: 6 })`（`:770`） |
| 长按 | `onLongClick = onIntent(TocIntent.ToggleSelection(item.id))`，Compose 默认时长（`:842`） | `LongPressGesture({ duration: 500 })`（`:767-769`） |

---

## 5. 设置页设计语言

### 本地事实 A —— `ProfileSubPages.ets` 里所有页面 struct

文件：`entry/src/main/ets/pages/ProfileSubPages.ets`（5138 行）。`grep -n 'struct '` 结果共 32 个 struct，其中真正的「设置类页面」及其行号区间如下（区间 = 本 struct 起始行到下一 struct 起始行 − 1）：

| struct | 行号区间 | 是否设置类页面 |
| --- | --- | --- |
| `BookSourceManagePage` | `:35-241` | 是（书源管理） |
| `ReplaceRulesPage` | `:242-788` | 是（替换规则列表） |
| `ReplaceRuleEditPage` | `:789-1261` | 是（替换规则编辑） |
| `ReplaceRuleGroupSheet` | `:1262-1375` | 是（分组选择 sheet） |
| `ReplaceScopeChip` | `:1376-1413` | 子组件 |
| `RuleListBody` | `:1414-1533` | 子组件 |
| `TxtTocRulesPage` | `:1534-2152` | 是（TXT 目录规则） |
| `DictionaryRulesPage` | `:2153-2444` | 是（词典规则） |
| `DictionaryRuleEditPage` | `:2445-2614` | 是（词典规则编辑） |
| `HighlightTagRulesPage` | `:2615-2896` | 是（高亮标签规则） |
| `HighlightTagRuleEditPage` | `:2897-3081` | 是（高亮标签编辑） |
| `AllBookmarksPage` | `:3082-3357` | 是（全部书签） |
| `BookmarkOverviewCard` | `:3358-3401` | 子组件 |
| `BookmarkEntryCard` | `:3402-3436` | 子组件 |
| `ReadRecordsPage` | `:3437-4332` | 是（阅读记录，896 行，本文件最大设置页） |
| `CacheManagementPage` | `:4333-4554` | 是（缓存管理） |
| `ReadRecordOptionRow` | `:4555-4576` | 子组件 |
| `CacheEmptySection` | `:4577-4594` | 子组件 |
| `CacheBookCard` | `:4595-4644` | 子组件 |
| `AboutAppPage` | `:4645-4726` | 是（关于） |
| `AboutQuickAction` | `:4727-4743` | 子组件 |
| `AboutActionRow` | `:4744-4762` | 子组件 |
| `AppSettingsHomePage` | `:4763-4823` | 是（设置一级页） |
| `SettingsPageHeader` | `:4824-4845` | 子组件（顶栏） |
| `SettingsCategoryRow` | `:4846-4873` | 子组件（一级行） |
| `AiChatPage` | `:4874-5019` | 是（AI 设置） |
| `ModuleHeader` / `ModuleSearch` / `ModuleTab` / `ModuleEmpty` / `MetricCard` / `FileCategoryRow` | `:5020-5045` / `:5046-5068` / `:5069-5082` / `:5083-5098` / `:5099-5116` / `:5117-5138` | 子组件 |

### 本地事实 B —— 公共组件使用量（`grep -c` 实跑）

整个 `ProfileSubPages.ets`（5138 行，全部设置类页面都在里面）：

- `UiSection(` = **0**
- `UiAction(` = **0**
- `UiInput(` = **0**
- `UiSwitch(` = **0**
- `UiChoice(` = **0**
- `UiSlider(` = **0**
- `UiDropdown(` = **0**
- `CollapsingSettingsHeader(` = **1**，仅 `:4690`（`AboutAppPage` 的 `title: '关于'`）
- `ThemeItemDivider(` = **10**，全部在 `AppSettingsHomePage`：`:4796 / :4798 / :4800 / :4802 / :4804 / :4806 / :4808 / :4810 / :4812 / :4814`
- `AppTopBar(` = **1**，仅 `:4834`（`SettingsPageHeader` 内部）
- `UiSwitchControl(` = **6**，`:709 / :1503 / :2783 / :3025 / :4240 / :4249`
- 硬编码十六进制色字面量 `#[0-9A-Fa-f]{6}` 合计 **382 个**。
- import 清单 `:1-32` 里**没有** `../components/settings/*` 任何一个模块（只有 `AppGlyph`、`ReadRecordHeatmap`、`BookCover`、`CollapsingSettingsHeader`、`AppTopBar` / `TopBarBackButton`、`ThemeItemDivider`、`ProfileUiMetrics`、`UiMenu`、`UiSwitchControl`）。

**每个设置页的自绘规模**（`awk` 按 struct 区间统计 hex 字面量 / `Row(` / `Column(` 出现次数）：

| struct | 行号区间 | hex 字面量 | `Row(` | `Column(` |
| --- | --- | --- | --- | --- |
| `BookSourceManagePage` | `:35-241` | 28 | 11 | 4 |
| `ReplaceRulesPage` | `:242-788` | 34 | 14 | 8 |
| `ReplaceRuleEditPage` | `:789-1261` | 29 | 13 | 7 |
| `ReplaceRuleGroupSheet` | `:1262-1375` | 9 | 3 | 3 |
| `TxtTocRulesPage` | `:1534-2152` | 35 | 12 | 4 |
| `DictionaryRulesPage` | `:2153-2444` | 25 | 8 | 4 |
| `DictionaryRuleEditPage` | `:2445-2614` | 16 | 5 | 3 |
| `HighlightTagRulesPage` | `:2615-2896` | 26 | 9 | 3 |
| `HighlightTagRuleEditPage` | `:2897-3081` | 18 | 7 | 2 |
| `AllBookmarksPage` | `:3082-3357` | 12 | 6 | 4 |
| `ReadRecordsPage` | `:3437-4332` | 35 | 21 | 18 |
| `CacheManagementPage` | `:4333-4554` | 14 | 6 | 3 |
| `AboutAppPage` | `:4645-4726` | 8 | 1 | 4 |
| `AppSettingsHomePage` | `:4763-4823` | 4 | 0 | 3 |
| `SettingsCategoryRow` | `:4846-4873` | 4 | 2 | 2 |
| `AiChatPage` | `:4874-5019` | 25 | 6 | 8 |

### 本地事实 C —— 「正确那套」：`App*SettingsPage.ets` 的组件用量

同目录下另有一批设置页，用的才是公共组件：

| 文件 | `UiSection(` | `UiAction(` | `UiInput(` | `UiSwitch(` | `UiChoice(` | `UiSlider(` | `CollapsingSettingsHeader(` | hex 字面量 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `entry/src/main/ets/pages/AppAiSettingsPage.ets` | 4 | 6 | 0 | 0 | 0 | 0 | 1 | 2 |
| `entry/src/main/ets/pages/AppCoverSettingsPage.ets` | 4 | 6 | 0 | 10 | 2 | 0 | 1 | 15 |
| `entry/src/main/ets/pages/AppDownloadCacheSettingsPage.ets` | 5 | 4 | 1 | 1 | 0 | 7 | 1 | 3 |
| `entry/src/main/ets/pages/AppPrivacySettingsPage.ets` | 3 | 3 | 0 | 6 | 2 | 0 | 1 | 9 |
| `entry/src/main/ets/pages/AppReadSettingsPage.ets` | 3 | 3 | 0 | 27 | 8 | 3 | 1 | 3 |
| `entry/src/main/ets/pages/AppTranslationSettingsPage.ets` | 3 | 0 | 0 | 0 | 0 | 0 | 1 | 12 |
| `entry/src/main/ets/pages/OtherSettingsPage.ets` | 4 | 4 | 2 | 17 | 0 | 0 | 1 | 20 |
| `entry/src/main/ets/pages/AppBackupSettingsPage.ets` | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 24 |
| `entry/src/main/ets/pages/AppLabSettingsPage.ets` | 0 | 0 | 0 | 2 | 0 | 0 | 1 | 8 |
| `entry/src/main/ets/pages/AppReadAloudSettingsPage.ets` | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 12 |

对比可见：同一仓库里两套设置页写法并存 —— `AppReadSettingsPage.ets` 用 3 个 `UiSection` 承载 27 个 `UiSwitch` / 8 个 `UiChoice` / 3 个 `UiSlider`，hex 只有 3 个；而 `ProfileSubPages.ets` 里 `ReadRecordsPage`（`:3437-4332`）用 35 个 hex 手搓 21 个 `Row(` + 18 个 `Column(`，`UiSection` 一次都没用。

### 本地事实 D —— 公共组件的尺寸常量

- `entry/src/main/ets/components/settings/UiSection.ets:11-57`：`@Prop title` + `@BuilderParam content`；标题 `Text` 用 `FONT_SECTION_TITLE`（14）+ Medium + `themeColorAccent`，padding `left ROW_PADDING_H(16)` / `top SECTION_TITLE_TOP(14)` / `bottom SECTION_TITLE_BOTTOM(8)`；卡片 `Column` margin `left 16 / right 16`，背景 `themeCardBackground || themeColorSurfaceSecondary`，`borderRadius(themeCardRadius)` + border + `backgroundImage`；外层 `margin({ bottom: SECTION_GAP(8) })`。
- `entry/src/main/ets/components/settings/UiAction.ets:18-92`：`@Prop title / detail / option / swatchColor / swatchDisabled / chevronSize(默认 15) / showDivider`；`Row` padding `16 / 14`，右侧 `swatch 28×28 radius 14` 或 `Image($r('app.media.reader_next'))`；分隔用 `ThemeItemDivider`。
- `entry/src/main/ets/components/settings/UiInput.ets:17-124`：展开式输入行，「默认」填 `defaultValue` 不收起、「确定」回调后收起；`AppGlyph 'profileExpandMore' 22` 旋转 180；`TextInput` 背景 `themeColorSurfaceTertiary`、`radius RADIUS_INNER(8)`。
- `entry/src/main/ets/components/settings/UiSwitch.ets:23-97`：受控 / 预览两模式，右侧 `UiSwitchControl(interactive: false)`，整行可点，`disabled` 时 `opacity(0.38)`。
- `entry/src/main/ets/components/settings/UiChoice.ets:11-63`：点击在 options 间循环 `(selectedIndex + 1) % length`。
- `entry/src/main/ets/components/UiTokens.ets:13-83`：`FONT_PAGE_TITLE=28`、`FONT_PAGE_TITLE_COLLAPSED=20`、`FONT_SECTION_TITLE=14`、`FONT_ROW_TITLE=16`、`FONT_ROW_DETAIL=12`、`FONT_ROW_OPTION=13`、`FONT_LABEL_SMALL=11`、`FONT_INPUT=14`、`SPACE_2/4/8/12/16/20/24`、`ROW_PADDING_H=16`、`ROW_PADDING_V=14`、`SECTION_TITLE_TOP=14`、`SECTION_TITLE_BOTTOM=8`、`SECTION_GAP=8`、`RADIUS_INNER=8`、`RADIUS_SHEET=16`、`RADIUS_MENU=16`、`DURATION_FADE=220`、`HEADER_COLLAPSE_THRESHOLD=70`、`HEADER_EXPAND_THRESHOLD=24`。
- `entry/src/main/ets/components/ProfileUiMetrics.ets:1-7`：`PROFILE_PAGE_TITLE_SIZE=20`、`PROFILE_PAGE_SUBTITLE_SIZE=14`、`PROFILE_SECTION_TITLE_SIZE=14`、`PROFILE_ROW_TITLE_SIZE=16`、`PROFILE_ROW_DETAIL_SIZE=12`、`PROFILE_ROW_VERTICAL_PADDING=8`。

### 上游事实 —— `ui/config/` 的分组与行组件

- **分组统一用 `SplicedColumnGroup`**：`app/src/main/java/io/legado/app/ui/widget/components/SplicedColumnGroup.kt:42-48` 签名 `SplicedColumnGroup(modifier: Modifier = Modifier, title: String = "", items: @Composable ColumnScope.() -> Unit)`；`:49-54` `cornerRadius = when { disableSplicedColumnGroupCornerRadius -> 0.dp; overrideBaseCardCornerRadius -> baseCardCornerRadius.dp; else -> 16.dp }`；`:116-134` 非 miuix 分支 `Box(fillMaxWidth().animateContentSize().clip(RoundedCornerShape(cornerRadius)))` + `Spacer(matchParentSize().appContainerBackground(AppContainerBackgroundType.Large))` + `Column(fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(2.dp))`；`:141-147` `SplicedColumnDivider()` 按 `enableItemDivider && currentIndex[0] > 0` 画 `SettingItemDivider`。
- **行统一用 `settingItem/` 那 8 个组件**：`ClickableSettingItem.kt` / `SwitchSettingItem.kt` / `InputSettingItem.kt` / `SliderSettingItem.kt` / `ListSettingItem.kt` / `CompactSettingItems.kt` / `TinySettingItems.kt` / `SettingItem.kt`。
- `app/src/main/java/io/legado/app/ui/widget/components/settingItem/ClickableSettingItem.kt:17-55`：签名 `(title, modifier, description: String? = null, option: String? = null, imageVector: ImageVector? = null, onLongClick, trailingContent, onClick)`；`:28` 先调 `SplicedColumnDivider()`；`:44-50` 默认 trailing 是 `Icon(Icons.Default.ChevronRight, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant)`。
- **一级设置页** `app/src/main/java/io/legado/app/ui/config/ConfigNavScreen.kt:38-48`：`AppScaffold(modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection), topBar = { GlassMediumFlexibleTopAppBar(title = stringResource(R.string.setting), scrollBehavior, navigationIcon = { TopBarNavigationButton(onClick = onBackClick) }) })`；`:50-56` `LazyColumn(fillMaxSize(), contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp))`；`:57-104` 只有**一个** `item { SplicedColumnGroup { ... } }`，内含 11 个 `ClickableSettingItem`（`theme_setting` / `other_setting` / `read_config` / `aloud_config`（`description = multi_role_rule_summary`）/ `cover_config` / `download_cache_config` / `backup_restore` / `ai_config` / `translation_config` / `privacy` / `lab_setting`）。
- **二级设置页**同一套：`app/src/main/java/io/legado/app/ui/config/readConfig/ReadConfigScreen.kt:36` `AppScaffold`、`:39` `GlassMediumFlexibleTopAppBar`、`:48` `LazyColumn`、`:56` `SplicedColumnGroup(title = screen_settings)`、`:212` `SplicedColumnGroup(title = page_control)`，组内 `DropdownListSettingItem`（`:57/:67/:101/:181/:192/:213-233`）、`SwitchSettingItem`（`:77-203/:243/:251`）、`SliderSettingItem`（`:111`）、`ClickableSettingItem`（`:171`）。
- `app/src/main/java/io/legado/app/ui/config/translation/TranslationConfigScreen.kt:52` `GlassMediumFlexibleTopAppBar`、`:59` `LazyColumn`、`:67` `SplicedColumnGroup(title = translation_provider)`、`:78` `SplicedColumnGroup(title = translation_options)`、`:100` `SplicedColumnGroup(title = ai_config)` + `:101` `ClickableSettingItem`。
- **统计**：`ui/config/` 下 17 个文件使用 `SplicedColumnGroup`；行组件全目录出现次数 `SwitchSettingItem(` 102、`ClickableSettingItem(` 87、`SliderSettingItem(` 36、`DropdownListSettingItem(` 35、`InputSettingItem(` 12。

### 差异 —— 本地哪几个页面是「另一套设计语言」

**判据**：上游每个设置页 = `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn` + N 个 `SplicedColumnGroup(title)` + 只允许 `ClickableSettingItem` / `SwitchSettingItem` / `SliderSettingItem` / `DropdownListSettingItem` / `InputSettingItem` 五种行；本地「正确那套」= `CollapsingSettingsHeader` + `UiSection` + `UiAction` / `UiSwitch` / `UiChoice` / `UiSlider` / `UiInput`。`ProfileSubPages.ets` 里 `UiSection` / `UiAction` / `UiInput` / `UiSwitch` / `UiChoice` / `UiSlider` 全部 **0** 次，所以文件内所有设置类页面都属于**另一套设计语言**，其中最明显的：

1. **`ReadRecordsPage` `entry/src/main/ets/pages/ProfileSubPages.ets:3437-4332`** —— 896 行、35 个 hex 字面量、21 个 `Row(` + 18 个 `Column(` 全部手搓，0 个 `UiSection`；上游同类 `app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt` 用 `AppScaffold`（`:256`）+ `FastScrollLazyColumn` + `adaptiveContentPaddingOnlyVertical`（`:394`）+ `CompactClickableSettingItem` / `CompactSwitchSettingItem` 一排（`:711-745`）。
2. **`BookSourceManagePage` `:35-241`** —— 28 个 hex、11 个 `Row(`；`:161-165` 手绘返回按钮 `Row().width(36).height(36).backgroundColor(themeAppBackground.length > 0 ? Color.Transparent : (themePureBlack ? '#0A0A0A' : themeColorSurfaceTertiary)).borderRadius(18)` + `Image($r('app.media.reader_back'))`，不用 `AppTopBar`；`:167` 标题 `fontSize(PROFILE_PAGE_TITLE_SIZE=20)` + Bold；`:197-204` 搜索框 `borderRadius(22)`（`:204`）。上游 `app/src/main/java/io/legado/app/ui/book/source/manage/BookSourceScreen.kt:584-591` 是 `FastScrollLazyColumn` + `adaptiveContentPadding(bottom = ... + 120.dp)` + `spacedBy(8.dp)`，行用 `ReorderableSelectionItem`（`:634-700`）。
3. **`TxtTocRulesPage` `:1534-2152`** —— 35 个 hex（本文件最高）、12 个 `Row(`；`:1983` `Blank().height(32)` 手写状态栏留白，`:1984-2004` 用 `Image(reader_back)` 20×20 + `AppGlyph 'search'` 19 + `AppGlyph 'more'` 18 自绘顶栏，`:2005-2008` 标题，`:2010-2021` 搜索框 `borderRadius(24)` + `height(48)`，`:2023-2030` 多选条 `Text('全选'/'反选')` `fontSize(14)` + `themeColorAccent`。
4. **`ReplaceRulesPage` `:242-788` + `ReplaceRuleEditPage` `:789-1261`** —— 34 / 29 个 hex，14 / 13 个 `Row(`，无任何 `UiInput` / `UiSwitch`，编辑表单全部自绘。
5. **`HighlightTagRulesPage` `:2615-2896` + `HighlightTagRuleEditPage` `:2897-3081`** —— 26 / 18 个 hex，9 / 7 个 `Row(`。
6. **`CacheManagementPage` `:4333-4554`** —— 14 个 hex；`:4365-4370` 注释自陈「语义照上游 `BookCacheManageScreen.kt:118-133`」，但只是照抄语义，结构仍是自绘 `Row` / `Column`；上游 `app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:154` 是 `AppScaffold`、`:157` `DynamicTopAppBar`、`:238` `FastScrollLazyColumn` + `adaptiveContentPadding`、`:429` `NormalCard`。
7. **`AiChatPage` `:4874-5019`** —— 25 个 hex，6 个 `Row(` + 8 个 `Column(`。

**相对接近公共组件的两个页面**：

- `AppSettingsHomePage` `:4763-4823`：`:4794-4816` 用**单张** `Column` 卡片（`backgroundColor(themeCardBackground || themeColorSurfaceSecondary)`、`borderRadius(themeCardRadius)`、`border(...)`、`backgroundImage(themeContainerBackground)`）承载 11 个 `SettingsCategoryRow`，与上游 `ConfigNavScreen.kt:57-104` 的「单 `SplicedColumnGroup` + 11 个 `ClickableSettingItem`」结构对应；但行组件是自绘 `SettingsCategoryRow`（`:4846-4871`：`Row` padding `16/16/16/16`，`title` `fontSize(PROFILE_ROW_TITLE_SIZE=16)`、`summary` `fontSize(PROFILE_ROW_DETAIL_SIZE=12)`、右侧 `Image($r('app.media.reader_next'))` 18×18，`!last` 时 `Row` 2px 色块当分隔 `:4868`），而**不是** `UiAction`，分隔用 10 处手写 `ThemeItemDivider`（`:4796-4814`）而不是 `SplicedColumnGroup` 的内建 `SplicedColumnDivider`。
- `AboutAppPage` `:4645-4726`：本文件唯一用 `CollapsingSettingsHeader` 的页面（`:4690` `title: '关于'`），但 `:4694` `Image($r('app.media.about_cat')).width(72).height(72)`、`:4698` `Text('阅读·D').fontSize(18).fontWeight(FontWeight.Bold)`、`:4699-4701` 版本号 `fontSize(12)` + `bg themeColorSurfaceElevated` + `borderRadius(8)` 仍是自绘。

**结论**：`ProfileSubPages.ets` 里 12 个设置类页面（`:35`、`:242`、`:789`、`:1534`、`:2153`、`:2445`、`:2615`、`:2897`、`:3082`、`:3437`、`:4333`、`:4645`、`:4874`）与 `:4763` 的一级页，全部属于「自绘 Row/Column + 硬编码 hex」的另一套设计语言；真正按公共组件规范写的设置页在 `entry/src/main/ets/pages/App*SettingsPage.ets` / `OtherSettingsPage.ets`（`UiSection` + `UiAction` + `UiSwitch` + `UiChoice` + `UiSlider` + `UiInput` + `CollapsingSettingsHeader`）。

---

## 附：只读声明

本次取证全程只读：未修改、创建或删除任何仓库内文件（`legado-with-md3-harmonyos` 与 `legado-with-MD3` 均无写入），未执行 `git add` / `git commit`。唯一写入的文件是本报告 `N:/HarmonyProjects/tmp/evidence-catalog-settings.md`（UTF-8 无 BOM、纯 LF）。
