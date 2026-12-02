# 书架管理页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3`；路径相对上游仓库根）
> 本地 = `legado-with-md3-harmonyos`（路径相对本地仓库根）
> 基线：上游 `bba5c64` / 本地 `b962c43`；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由 `property-diff-bookshelfmanage.md`（原 230 行）重组，不新增取证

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
| 入口文件 | `ui/book/manage/BookshelfManageScreen.kt`（1777 行） | `entry/src/main/ets/pages/BookshelfManagePage.ets`（1480 行） |
| 同批文件 | `BookshelfManageScreenViewModel.kt`（1136）/ `BookSourcePickerSheet.kt` / `BatchChangePreviewSheet` / `ChangeSourceSheet` / `GroupSelectSheet` / `FilePickerSheet` / `AppLogSheet` | `pages/Index.ets`（挂载 :12772）/ `pages/BatchChangeSourceSheet.ets`（换源）/ `data/BookExporter.ets` / `data/BookExportSettings.ets` / `components/UiMenu.ets` |
| 数据层 | `BookshelfManageScreenViewModel` / `BookExportSettings.kt` / `ExportBookService` / `ACache` | `data/BookRepository.ets` / `data/BookExportSettings.ets`（10 字段对象）/ `data/BookExporter.ets` / `components/UiMenu.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23，开工时值） |
| 汇总范围 | 前端 7 区域（原 property-diff 表）+ 后端 1 区域（原表第二节） | 前端 85 行 + 后端 8 行 = 93 行 |

区域切法：按用户视线顺序——契约状态 → 顶栏 → 书籍列表 → 选择态 → 对话框 → 导出 Sheet → 导出对话框 → 批量换源 → 其它 Sheet → 缺口挂账。本表不比"书源管理页 / 替换规则页 / RSS 页"，它们各有独立入口。

- 对照范围：对上游 `ui/book/manage/BookshelfManageScreen.kt`（1777 行）与 `BookshelfManageScreenViewModel.kt`（1136 行）逐属性对照本地 `entry/src/main/ets/pages/BookshelfManagePage.ets`（1480 行）。行号为 2026-11-24 00:48 现取值：本地 HEAD b962c43、上游 HEAD bba5c64。上游只读、本地工作区有大量并发未提交改动（本表只记录，不改任何 .ets）。

## 二、前端对照

### B、顶栏与页面骨架

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 页面标题 | `BookshelfManageScreen.kt:455` `title = state.groupName ?: stringResource(R.string.offline_cache)` | `BookshelfManagePage.ets:253-256` `pageTitle()` 返回 `currentGroupName` 或「全部/离线缓存」 | — | ✓ |
| B-2 | 搜索切换 | `BookshelfManageScreen.kt:461-469` `onSearchToggle` 关时清 `searchKey`；`searchPlaceholder = "筛选书名/作者/书源/分组"` | `BookshelfManagePage.ets:1392-1394` `AppGlyph({name:'search'})` 切 `isSearchMode`；`:1426` `TextInput({placeholder:'筛选书名/作者'})` | — | ✓ 占位符已改「筛选书名/作者/书源/分组」 |
| B-3 | 搜索过滤字段 | `BookshelfManageScreen.kt:231-243` `filter{ name/originName/groupNameResolver/getRealAuthor contains(key,true) }` | `BookshelfManagePage.ets:287-299` `filteredBooks()` 过滤 title/author/分组/来源 | — | ✓ |
| B-4 | 顶栏分组筛选 | `BookshelfManageScreen.kt:471-492` `TopBarActionButton(imageVector=AppIcons.Filter, contentDescription=a11y_group_filter)` + `RoundDropdownMenu` 逐 group | `BookshelfManagePage.ets:1395-1409` `AppGlyph({name:'profileFilterAlt'})` + `.accessibilityText('按分组筛选')` + `bindPopup(this.GroupFilterMenu)` | — | ✓ |
| B-5 | 顶栏更多菜单 | `BookshelfManageScreen.kt:494-518` `dropDownMenuContent` 三项：download_all / export_all / log（PillDivider 分隔） | `BookshelfManagePage.ets:784-789` `moreMenuItems()` 三项：下载全部 / 日志 / 导出全部；`:793` `MoreMenu` | — | ✓ 顺序已改 下载全部 → 导出全部 → 分隔 → 日志 |
| B-6 | FAB 菜单项数 | `BookshelfManageScreen.kt:371-441` `fabItems` **8 项**（SelectAll 全选 / Refresh 反选 / Download「缓存选中」/ Refresh「批量换源」/ Bookmarks move_to_group / Upload「导出选中」/ Delete clear_cache / Delete delete），各项带 `selectedBookUrls.isNotEmpty()` 前置判空 | `BookshelfManagePage.ets` 无 FAB 菜单，只有选择态底栏 `SelectionMenu`(:824) 6 项（全选/反选/移入分组/批量换源/下载/清除缓存） | — | ✓ 已建 56×56 FAB + `FabMenu`，`selectionMenuItems` 8 项（全选/反选/缓存选中/批量换源/移入分组/导出选中/清除缓存/删除） |
| B-7 | FAB 位移 | `BookshelfManageScreen.kt:520-527` `AppFloatingActionButtonMenu(modifier=Modifier.offset(x=16.dp,y=16.dp), expanded=fabMenuExpanded, visible=true, focusRequester)` | `BookshelfManagePage.ets` 无 FAB 组件 | — | ✓ FAB `margin({right:16,bottom:16})`，对齐上游 offset(16,16) |
| B-8 | 列表容器 | `BookshelfManageScreen.kt:531-539` `FastScrollLazyColumn(state, contentPadding=adaptiveContentPadding(top/bottom), verticalArrangement=spacedBy(8.dp))` | `BookshelfManagePage.ets:1433-1443` `Scroll(this.listScroller){ Column(){ ForEach } }` + `.edgeEffect(Spring)` | — | ✓ 列表容器已用 `Column({space: MANAGE_ROW_GAP})`（8vp） |
| B-9 | 空态文案 | `BookshelfManageScreen.kt` 无独立空态（ListScaffold 内建）；`R.string.offline_cache` | 无空态（列表为空即空白，与上游 `ListScaffold` 一致） | — | ✓ 本地自造空态已删（`没有符合条件的书籍` 整段移除） |
| B-10 | 返回键退出选择态 | `BookshelfManageScreen.kt:275-277` `BackHandler(enabled=inSelectionMode){ clearSelection() }` | `BookshelfManagePage.ets` 无 BackHandler，仅底栏「完成」按钮(:1460)清选中 | — | ✓ 已实现 `onBackPress()` 选择态下 clearSelection 并吞掉返回 |

### C、书籍列表行

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 列表项组件 | `BookshelfManageScreen.kt:563-590` `ReorderableItem(state, key=book.bookUrl, enabled=canReorderBooks){ GlassCard(onClick/onLongClick=toggleBookSelection, containerColor=animatedContainerColor) }` | `BookshelfManagePage.ets:850-851` `BookRow(book)` = `Column(){ Row(){...} Row(){...} }` | — | ✓ 卡片已改 `borderRadius(MANAGE_CARD_RADIUS)` + `backgroundColor(选中 secondaryContainer / 常态 surfaceContainerLow)`，对齐 GlassCard 语义 |
| C-2 | 卡片内边距 | `BookshelfManageScreen.kt:591-595` `.fillMaxWidth().padding(vertical=12.dp, horizontal=4.dp)` | `BookshelfManagePage.ets:938` `.width('100%').padding({left:16,right:16,top:10,bottom:10})` | — | ✓ 内边距已改 `{left:4,right:4,top:12,bottom:12}` |
| C-3 | 书名样式与点击 | `BookshelfManageScreen.kt:607-622` `AppText(book.name, style=titleSmallEmphasized, maxLines=1, modifier=clip(4.dp).clickable{OpenBookInfoPreview(book,true)})` | `BookshelfManagePage.ets:855-857` `Text(book.title).fontSize(TITLE_MEDIUM).maxLines(1).onClick(() => onOpenBookInfo(book))` | — | ✓ 书名已改 `TITLE_SMALL_EMPHASIZED` + `onClick` dispatch OpenBookInfoPreview |
| C-4 | 作者行兜底 | `BookshelfManageScreen.kt:623-627` `AppText(book.getRealAuthor(), style=bodySmall)` | `BookshelfManagePage.ets:858-860` `Text(book.author.length>0 ? book.author : '作者未知').fontSize(BODY_SMALL)` | — | ✓ 作者已改 `realAuthorOf(book)`，去掉「作者未知」兜底 |
| C-5 | 分组\|来源行 | `BookshelfManageScreen.kt:628-632` `AppText("${groupNameResolver(book)} \| ${book.originName.ifBlank{book.origin}}", style=labelSmallEmphasized.copy(color=primary))` | `BookshelfManagePage.ets:861-863` `Text("${groupLabelOf(book)} · ${sourceFileLabelOf(book)}").fontSize(LABEL_SMALL).fontColor(accent)` | — | ✓ 分组行已改 `${groupNameResolver(book)} \| ${sourceFileLabelOf(book)}` 竖线分隔 + accent 色 |
| C-6 | 缓存计数/本地书标 | `BookshelfManageScreen.kt:637-647` `TextCard(if(book.isLocal) local_book else download_count(cacheCount, book.totalChapterNum))` | `BookshelfManagePage.ets:869-890` 在线书 `downloadStateLabelOf` / 本地书 `Text('本地书')` | — | ✓ 在线书右侧已改 `${cacheCountOf}/${totalChapterNumOf}` 计数 |
| C-7 | 导出消息行 | `BookshelfManageScreen.kt:633-635` `if(exportMsg!=null) AppText(exportMsg, modifier=padding(top=2.dp))` | `BookshelfManagePage.ets:864-867` `if(exportMsgOf(book).length>0) Text(...).fontSize(LABEL_SMALL).margin({top:2})` | — | ✓ |
| C-8 | 行内按钮组 | `BookshelfManageScreen.kt:659-753` `SmallTonalButton 下载/导出/分组/更多` + `VerticalDivider(height=16.dp, padding(horizontal=4.dp))` | `BookshelfManagePage.ets:903-916` `Text 导出/停止·下载/分组/更多` 各 `.layoutWeight(1).height(30)` | — | ✓ 按钮组已改 下载/停止 → 导出 → 分组 → 更多 顺序，并用 `Divider().vertical(true).height(16)` 分隔 |
| C-9 | 更多菜单项 | `BookshelfManageScreen.kt:712-743` `RoundDropdownMenuItem 换源/删除书籍/删除缓存` | `BookshelfManagePage.ets:919-935` `Text 分段导出/删除书籍/取消` | — | ✓ 行内更多菜单已改 换源 / 删除书籍 / 删除缓存 |
| C-10 | 选中动画色 | `BookshelfManageScreen.kt:551-559` `animateColorAsState(target=if(isSelected) secondaryContainer else (isMiuix? surfaceContainer : surfaceContainerLow), tween(200, FastOutSlowInEasing))` | `BookshelfManagePage.ets:939` `.backgroundColor(isSelected ? '#2A2D3A' : themeColorSurfacePrimary)` 无动画 | — | ✓ 选中色已改 `themeColorSecondaryContainer` + `.animation({duration:200,curve:Curve.FastOutSlowIn})` |
| C-11 | 拖动排序 | `BookshelfManageScreen.kt:443-453` `canReorderBooks = state.bookSort==3 && !isSearchMode && selectedBookUrls.isEmpty()`；`:563-586` `longPressDraggableHandle + reorderAccessibility` | `BookshelfManagePage.ets` 无拖动排序，行顺序固定 | — | ✓ 已实现 `canReorderBooks()` 判据 + List `onItemDragStart/onItemDrop` 长按拖拽 + `dropReorder` 换算落位 |
| C-12 | 点击/长按语义 | `BookshelfManageScreen.kt:587-588` `onClick={toggleBookSelection}, onLongClick={toggleBookSelection}` | `BookshelfManagePage.ets:942-950` `GestureGroup(Exclusive, LongPressGesture(500), TapGesture(1))` 长按进选择态、短按仅在选择态切换 | — | ✓ 点击与长按都 dispatch ToggleBookSelection |
| C-13 | 下载失败文案 | `BookshelfManageScreen.kt:547-548/754-761` `downloadFailureText = getDownloadFailureMessage()?.let{ stringResource(R.string.cache_download_failed, it) }`（「缓存失败：%1$s」）+ `AppText(text, style=labelSmall, color=error, maxLines=1)` | `BookshelfManagePage.ets` 无独立失败行，失败态并入 `downloadStateLabelOf`(:203-222) | — | ✓ 已加独立红色失败行 `downloadFailureTextOf(book)`（`缓存失败：N 章未下载成功`） |
| C-14 | 列表间距 | `BookshelfManageScreen.kt:538` `verticalArrangement=Arrangement.spacedBy(8.dp)` | `BookshelfManagePage.ets:1434-1442` `Column(){ForEach}` 无 item 间距 | — | ✓ 行间已改 8vp（`MANAGE_ROW_GAP`） |
| C-15 | 分组名解析来源 | `BookshelfManageScreen.kt:213/218-230` `noGroupText=R.string.no_group`（「未分组」）；`groupNameResolver = { book -> if(book.group<=0L) noGroupText else userGroups.filter{(book.group and it.groupId)>0L}.joinToString("、"){it.groupName} }`（bitmask 位运算 + 多组拼接） | `BookshelfManagePage.ets:269/351-354` `const names=['无分组']`；`groupLabelOf(book)` 读 `book.groupNames ?? []`，`names.join('、')` 否则 '无分组' | — | ✓ 已建 `groupNameResolver(book)`（过滤已删分组名 + 兜底「未分组」`MANAGE_NO_GROUP_TEXT`） |

### D、选择态与对话框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 选中标题 | `BookshelfManageScreen.kt:255-264` `if(selectedOutOfViewCount>0) "已选 N 本（M 本不在当前列表）" else "已选 N/总数"` | `BookshelfManagePage.ets:341-350` `selectionTitle()` 同两分支文案 | — | ✓ |
| D-2 | 顶栏 actions 保留 | `BookshelfManageScreen.kt:458-459` `keepActionsInSelection = true` | `BookshelfManagePage.ets:1386-1423` 搜索/筛选/更多按钮在选择态不隐藏 | — | ✓ |
| D-3 | 选择态操作项 | `BookshelfManageScreen.kt:371-441` FAB 8 项（全选/反选/缓存选中/批量换源/移组/导出选中/清缓存/删除） | `BookshelfManagePage.ets:812-820` `selectionMenuItems()` 6 项（全选/反选/移组/批量换源/下载/清缓存），删除缺失 | — | ✓ `selectionMenuItems` 已 8 项，选择态用 FAB 承载 |
| D-4 | 批量缓存确认框 | `BookshelfManageScreen.kt:913-930` `AppAlertDialog(title=draw, text=sure_cache_book「是否确认开始缓存？」, confirm→DownloadBooks(downloadAllChapters=false))` | `BookshelfManagePage.ets:839-840` `onDownloadSelected()` 直接回调，无本地确认框 | — | ✓ 已加 `BatchDownloadConfirmContent`（「是否确认开始缓存？」→ dispatch DownloadBooks） |
| D-5 | 下载全部确认框 | `BookshelfManageScreen.kt:995-1012` `showDownloadAllConfirmDialog → StartDownloadForVisibleBooks(downloadAllChapters=true)` | `BookshelfManagePage.ets:799-800` `onDownloadAll()` 直接回调，无确认框 | — | ✓ 已加 `DownloadAllConfirmContent`（→ dispatch StartDownloadForVisibleBooks） |
| D-6 | 删除书确认 | `BookshelfManageScreen.kt:932-972` `AppAlertDialog(draw/sure_del, Checkbox delete_book_file when hasLocalBookInDeleteTarget, confirm→DeleteBooks)` | `BookshelfManagePage.ets:955-984` `DeleteConfirmContent()` 同结构（sure_del「是否确认删除?」+ 源文件复选框） | — | ✓ |
| D-7 | 分组选择 Sheet | `BookshelfManageScreen.kt:974-993` `GroupSelectSheet(groups=userGroups, currentGroupId, onConfirm→MoveBooksToGroup)` | `BookshelfManagePage.ets:1275-1297` `GroupSelectContent()` + `:741` `applyGroup()` | — | ✓ |
| D-8 | 日志 Sheet | `BookshelfManageScreen.kt:1242-1245` `AppLogSheet(show=showLogSheet)` | `BookshelfManagePage.ets:2278-2279` `AppLogSheet({...})`（公共组件 `components/AppLogSheet.ets`） | — | ✓ 已改用公共组件，与上游同名同责 |
| D-9 | 文件选择 Sheet | `BookshelfManageScreen.kt:903-911` `FilePickerSheet(show, onSelectSysDir→exportDir.launch(null))` | `BookshelfManagePage.ets:456-493` `chooseExportFolder()` 直接 `DocumentViewPicker.select` | — | ✓ 已加 `ExportFolderPickerContent` 中间层（「系统文件夹选择」卡片 100vp/圆角12），点后才起 DocumentViewPicker |
| D-10 | 批量换源状态框 | `BookshelfManageScreen.kt:867-901` `AppAlertDialog(show=isChangingSource\|\|changeSourceError!=null, AppCircularProgressIndicator + progress/error)` | `BookshelfManagePage.ets` 无本地状态框；换源走 `Index.ets:14535` `BatchChangeSourceSheet` | — | ✓ 已加 `ChangeSourceStatusContent`（进行中环形进度 + 进度/错误文案 + 结束后「确认」） |

### E、导出 Sheet

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | Sheet 标题切换 | `BookshelfManageScreen.kt:1020` `title = if(showExportSettings) "导出设置" else stringResource(R.string.export)` | `BookshelfManagePage.ets:1247-1250` `Text('导出')` / `Text('导出设置')` 切换 | — | ✓ |
| E-2 | 设置/导出切换按钮 | `BookshelfManageScreen.kt:1021-1027` `startAction = MediumTonalButton(icon = if(settings) Upload else Settings)` | `BookshelfManagePage.ets:1250` `Text('导出设置')` / `Text('返回')` 可点切换 | — | ✓ 切换按钮已改图标 `AppGlyph(uploadFile/settings)` |
| E-3 | 页面切换动画 | `BookshelfManageScreen.kt:1029-1035` `AnimatedContent(fadeIn() togetherWith fadeOut() using SizeTransform(clip=false))` | `BookshelfManagePage.ets:1246-1261` 直接 if/else 切 Column，无动画 | — | ✓ 两页各加 `.transition(TransitionEffect.OPACITY.animation({duration:200}))` |
| E-4 | 导出类型 | `BookshelfManageScreen.kt:1041-1055` `TinyDropdownSettingItem(title=export_type, entries=["txt","epub"], → SetExportType)` | `BookshelfManagePage.ets:988-998` `Row{Text('导出格式'); Picker(['txt','epub'])}` → `patchExportSettings` | — | ✓ |
| E-5 | 导出编码 | `BookshelfManageScreen.kt:1056-1068` `TinyDropdownSettingItem(title=export_charset, entries=[UTF-8,GBK,GB2312,GB18030,Big5,UTF-16])` | `BookshelfManagePage.ets:999-1008` `Row{Text('导出编码'); Picker(...)}`，选项同 6 档 | — | ✓ |
| E-6 | 自定义字符集 | `BookshelfManageScreen.kt:1069-1077` `TinyClickableSettingItem("自定义字符集", description=exportCharset, → showCharsetDialog)` | `BookshelfManagePage.ets:1009-1016` `Row{Text('自定义字符集')}.onClick(openExportInputDialog(false))` | — | ✓ |
| E-7 | 导出文件夹 | `BookshelfManageScreen.kt:1078-1083` `TinyClickableSettingItem(export_folder, description=ACache.getAsString(exportBookPathKey)?:"未选择")` | `BookshelfManagePage.ets:1017-1024` `Row{Text('导出文件夹'); Text(exportFolderPath \|\| '未选择')}` | — | ✓ |
| E-8 | 导出文件名 | `BookshelfManageScreen.kt:1084-1093` `TinyClickableSettingItem(export_file_name, description=bookExportFileName.orEmpty())` | `BookshelfManagePage.ets:1025-1036` `Row{Text('导出文件名'); Text(default)}.onClick(openExportInputDialog(true))` | — | ✓ |
| E-9 | 替换净化开关 | `BookshelfManageScreen.kt:1094-1103` `TinySwitchSettingItem("替换净化", checked=exportUseReplace)` | `BookshelfManagePage.ets:1037-1053` `Row{Text('替换净化'); Toggle({on:exportUseReplace})}` | — | ✓ |
| E-10 | 自定义导出开关 | `BookshelfManageScreen.kt:1104-1113` `TinySwitchSettingItem("自定义导出", checked=enableCustomExport)` | `BookshelfManagePage.ets:1054-1070` `Row{Text('自定义导出'); Toggle}` | — | ✓ |
| E-11 | 包含章节名 | `BookshelfManageScreen.kt:1114-1123` `TinySwitchSettingItem("导出包含章节名", checked=!exportNoChapterName)` | `BookshelfManagePage.ets:1071-1087` `Row{Text('导出包含章节名'); Toggle}` | — | ✓ |
| E-12 | 导出到 WebDav | `BookshelfManageScreen.kt:1124-1133` `TinySwitchSettingItem("导出到WebDav", checked=exportToWebDav)` | `BookshelfManagePage.ets:1088-1104` `Row{Text('导出到WebDav'); Toggle}` | — | ✓ |
| E-13 | 导出插图文件 | `BookshelfManageScreen.kt:1134-1143` `TinySwitchSettingItem("导出插图文件", checked=exportPictureFile)` | `BookshelfManagePage.ets:1105-1121` `Row{Text('导出插图文件'); UiSwitchControl(checked=exportPictureFile)}` | — | ✓ |
| E-14 | 并行导出 | `BookshelfManageScreen.kt:1144-1153` `TinySwitchSettingItem("并行导出", checked=parallelExportBook)` | `BookshelfManagePage.ets:1122-1138` `Row{Text('并行导出'); UiSwitchControl(checked=parallelExportBook)}` | — | ✓ |
| E-15 | 本次导出书单 | `BookshelfManageScreen.kt:1155-1176` `AppText("本次导出（${exportSheetBooks.size} 本）") + LazyColumn(items(exportSheetBooks){book.name maxLines=1})` | `BookshelfManagePage.ets:1244-1273` `ExportSheetContent()` 列 `exportBooks` 书名 | — | ✓ |
| E-16 | 导出确认按钮 | `BookshelfManageScreen.kt:1177-1186` `MediumTonalButton(text=export, icon=Upload, → startExportForBooks)` | `BookshelfManagePage.ets:1262-1271` `Text('取消')` + `Text('导出').onClick(runExport)` | — | ✓ 导出确认按钮已加 `uploadFile` 图标 + 「导出」文字 |

### F、导出输入与自定义导出对话框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 文件名对话框 | `BookshelfManageScreen.kt:1192-1215` `AppAlertDialog(showExportFileNameDialog, title=export_file_name, content=AppText(exportFileNameHelpText)+AppTextField(value=exportFileNameInput, label, placeholder=exportFileNameHintText=R.string.export_file_name_template_hint「{name} - {author}」))` | `BookshelfManagePage.ets:1147-1185` `ExportInputDialogContent()` 同结构（帮助文案 + TextInput + 占位符） | — | ✓ |
| F-2 | 文件名模板变量 | `BookshelfManageScreen.kt:215` `export_file_name_template_help = "可用变量：{name} 书名、{author} 作者、{group} 分组、{source} 书源、{remark} 备注"` | `BookshelfManagePage.ets:1165` `Text('可用占位符：{name} {author} {group} {source} {remark}；留空则用「书名 - 作者.txt」')` | — | ✓ placeholder 已改 `{name} - {author}`，帮助文案已改上游措辞 |
| F-3 | 字符集对话框 | `BookshelfManageScreen.kt:1217-1240` `AppAlertDialog(title=set_charset, AppTextField(exportCharsetInput), onConfirm=SetExportCharset(input.ifBlank{"UTF-8"}))` | `BookshelfManagePage.ets:1147-1185` `ExportInputDialogContent(charset=true)` + `:422-436` `confirmExportInput()` 空白回落 UTF-8 | — | ✓ |
| F-4 | 自定义导出触发 | `BookshelfManageScreen.kt:298-308/336-344` 选完目录 + 单本 + isCustomEpubExportEnabled → showCustomExportDialog | `BookshelfManagePage.ets:1218-1236` `startExportForBooks(books)` 三段判定 + `:1163-1204` `chooseExportFolder()` 选完目录回接 `pendingExportBooks` | — | ✓ 已对齐上游两条触发路径（选完目录回调 + 已记住目录），单本 + 自定义导出才弹对话框 |
| F-5 | 自定义导出标题 | `BookshelfManageScreen.kt:1254` `title = stringResource(R.string.select_section_export)`「选择待导出章节」 | `BookshelfManagePage.ets:1189` `Text('选择要导出的章节')` | — | ✓ 标题已改「选择待导出章节」 |
| F-6 | 全本/范围单选 | `BookshelfManageScreen.kt:1259-1284` 两 `RadioButton(selected=customExportAllChapter / !...)` + `exportAllText / exportChapterIndexText` | `BookshelfManagePage.ets:1192-1230` `Row Radio` 两选一（导出全部 / 按章节范围导出） | — | ✓ |
| F-7 | 范围输入 | `BookshelfManageScreen.kt:1285-1301` `AppTextField(customEpubScopeInput, label=export_chapter_index, placeholder="1-5,8,10-18", supportingText=error, isError)` | `BookshelfManagePage.ets:1187-1230` `TextInput(customScopeInput)` + `Text('示例：1-10,15,20-22')` + 错误提示 | — | ✓ 范围占位符已改 `1-5,8,10-18` |
| F-8 | 每文件章节数 | `BookshelfManageScreen.kt:1302-1307` `AppTextField(customEpubSizeInput, label=file_contains_number)` | `BookshelfManagePage.ets:1215` `TextInput` + `Text('每个文件包含的章节数')` | — | ✓ |
| F-9 | 分卷文件名模板 | `BookshelfManageScreen.kt:1308-1327` `AppTextField(customEpisodeExportNameInput, placeholder=exportFileNameHintText) + 解析示例(resultAnalyzed)/Error` | `BookshelfManagePage.ets:1220-1230` `TextInput(customFileNameInput)` + `customExportPreviewName()`(:658) | — | ✓ 已加「解析示例：xxx」，模板非法时显示 `Error` 红字 |
| F-10 | 范围格式校验 | `BookshelfManageScreen.kt:1344-1348` `if(!verificationField(customEpubScopeInput)){ customEpubScopeError=errorScopeInputText; return }` | `BookshelfManagePage.ets:653-657` `isValidScopeSpec(text)` + `:665` `confirmCustomExport()` 校验，错误文案「请输入正确的章节范围」 | — | ✓ 错误文案已改「请输入正确的范围」 |
| F-11 | epubSize 归一 | `BookshelfManageScreen.kt:1355` `val epubSize = customEpubSizeInput.toIntOrNull()?.coerceAtLeast(1) ?: 1` | `BookshelfManagePage.ets:665-694` `confirmCustomExport()` 中 `Math.max(1, Number(...))` | — | ✓ |
| F-12 | 全本导出启动 | `BookshelfManageScreen.kt:1332-1343` `if(customExportAllChapter) startService<ExportBookService>{ exportType="epub", exportPath }` | `BookshelfManagePage.ets:1310-1337` `exportBooksInOrder` + `data/ExportBackgroundTask.ets`（DATA_TRANSFER 长时任务 + 进度通知） | — | ✓ 已用长时任务承载上游前台 Service 语义，退后台继续导出；申请失败静默降级为前台导出 |
| F-13 | 分段导出输入 | `BookshelfManageScreen.kt:298-308` 自定义导出对话框本身含范围（无独立分段 Sheet） | 无独立分段 Sheet（`SegmentedExportSheetContent` 已删，范围输入在自定义导出对话框内） | — | ✓ 本地自造 Sheet 已删（该入口无任何调用点，是死代码） |

### G、批量换源整链

> 上游在管理页内完成「选目标源 → 迁移选项 → 预览 → 逐项处理」整链（4 个 Sheet + 1 个进度框）；本地没有页面内换源链，走的是 `Index.ets:14535` 挂载的 `pages/BatchChangeSourceSheet.ets`。两者功能目的相同、落位不同，以下逐项标注。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 单本换源 | `BookshelfManageScreen.kt:770-788` `ChangeSourceSheet(data=singleChangeSourceBook, onReplace→ChangeBookSource)` | `BookshelfManagePage.ets:919-935` 「更多」展开项只有 分段导出/删除书籍/取消，无换源 | — | ✓ 已加 `onOpenChangeSource` prop，行内「换源」走单本 ChangeSourceSheet（Index 复用 `changeSourceBook`） |
| G-2 | 目标源选择 Sheet | `BookshelfManageScreen.kt:790-799` `BookSourcePickerSheet(show, title="选择目标书源", sources=state.bookSources, onConfirm→pendingBatchSources)` | `BatchChangeSourceSheet.ets:462` 调公共组件 `components/booksource/BookSourcePickerSheet.ets` | — | ✓ 已抽成独立面板（标题 / 筛选框 / 已选源拖拽排序 / 可选源 / 右上确认逐项对齐） |
| G-3 | 源搜索框 | `BookshelfManageScreen.kt:1423-1429` `AppTextField(value=searchKey, label=screen「筛选」, backgroundColor=surface)` | `pages/BatchChangeSourceSheet.ets` 内含源筛选 | — | ✓ `BatchChangeSourceSheet` 已加搜索框 + `filteredSources()`（名称/分组/地址三字段） |
| G-4 | 已选源排序 | `BookshelfManageScreen.kt:1431-1468` `LazyColumn(heightIn(max=280.dp))` + `ReorderableSelectionItem("已选书源（长按拖拽排序）")` | `BatchChangeSourceSheet.ets` 无源排序 | — | ✓ 已加已选源 `List.editMode` + `onItemDragStart/onItemDrop` + `moveSelectedSource` 整表重排 |
| G-5 | 可选源列表 | `BookshelfManageScreen.kt:1470-1491` `LazyColumn(heightIn(max=560.dp), spacedBy(8.dp)){ SourcePickerItem }` | `BatchChangeSourceSheet.ets` 源列表 | — | ✓ 可选源列表已过滤已选 + 分组/地址副标题 |
| G-6 | 迁移选项 Sheet | `BookshelfManageScreen.kt:801-817` `ChangeSourceMigrationOptionsSheet(title="批量换源选项", subtitle="将对已选 N 本书执行换源")` | `BatchChangeSourceSheet.ets:489` 调公共组件 `components/booksource/ChangeSourceMigrationOptionsSheet.ets`（同组件另用于单本换源与书架冲突共存） | — | ✓ 已抽成公共组件，上游三处调用点全部共用一份实现 |
| G-7 | 换源预览 Sheet | `BookshelfManageScreen.kt:819-834` `BatchChangePreviewSheet(data=state.batchChangePreviewItems)` + 9 个回调 | `BatchChangeSourceSheet.ets:504` `PreviewStep()`；回调 `onOpenPreviewBook`(`:100`)/`onManualSearch`(`:103`)/`onAddPreviewToShelf`(`:106`)/`onMigratePreview`(`:110`)，落到 `Index.ets:9003/9035/9059` | — | ✓ 五个按钮已接真实动作（原「搜索 / 新增 / 详情」是占位、「迁移」误调整批执行） |
| G-8 | 预览行双书卡 | `BookshelfManageScreen.kt:1593-1626` `PreviewBookInfo("原书籍", oldBook) / PreviewBookInfo(候选源名, candidate.book)` 各 `CoilBookCover(width=54.dp)` | `BatchChangeSourceSheet.ets` 预览行结构待核 | — | ✓ 已加 `PreviewBookInfo`（54×76 BookCover + 书名两行 + `作者 · N章`） |
| G-9 | 预览行 5 按钮 | `BookshelfManageScreen.kt:1573-1581/1627-1658` `BatchChangePreviewRow(item, onOpenBook, onManualSearch, onSkip, onMigrate, onAddToShelf, onShowOtherSources)` 内 `SmallTonalButton 搜索/不迁移/迁移/新增/查看其他源信息（item.candidates.size>1 时）` | `BatchChangeSourceSheet.ets` 预览操作 | — | ✓ 已加 5 按钮（搜索/不迁移/迁移/新增 + 候选>1 时「查看其他源信息」） |
| G-10 | 状态文案 | `BookshelfManageScreen.kt:1756-1762` `statusText: Matched→"已匹配" / NotFound→"未找到" / Skipped→"不迁移"` | `BatchChangeSourceSheet.ets` 常量 BATCH_PREVIEW_MATCHED（`Index.ets:37` 引入） | — | ✓ `statusText` 已改三态原文 已匹配/未找到/不迁移 |
| G-11 | 其它源信息 Sheet | `BookshelfManageScreen.kt:1710-1754` `OtherSourceOptionsSheet(title="其他源信息", LazyColumn(max=560.dp), SelectionItemCard + details 按钮)` | `BatchChangeSourceSheet.ets` 无独立「其它源信息」Sheet | — | ✓ 已加 `OtherSourcePanel`（其他源信息 + 候选行 + 详情按钮 + 整行选中） |
| G-13 | 预览列表高度上限 | `BookshelfManageScreen.kt:1549-1553` `LazyColumn(modifier.fillMaxWidth().heightIn(max=640.dp), verticalArrangement=spacedBy(10.dp))` | `BatchChangeSourceSheet.ets:319-332` `Scroll(){Column(){ForEach}}.layoutWeight(1)` 无固定上限，整 Sheet `:428` `.height('78%')` | — | ✓ 预览列表已改 `Column({space:10})` 行间 10vp |
| G-12 | 换源结果回写 | `BookshelfManageScreen.kt:806-816` 确认后 `dispatch(BatchChangeBookSource)` + `clearSelection()` | `Index.ets:15184` 确认时自增 `batchSourceConfirmSignal`，`BookshelfManagePage.ets:959-961` `onBatchSourceConfirmSignal()` → `clearSelection()` | — | ✓ 已补「确认后清选择」，与上游 `:815` 一致 |

### H、其它 Sheet / 挂账

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 导出全部集合 | `BookshelfManageScreen.kt:358-359` `exportAll() → showExportSheetFor(state.books)` | `BookshelfManagePage.ets:804-805` `export_all → openExportSheet(filteredBooks())` | — | ✓ |
| H-2 | 导出集合存实体 | `BookshelfManageScreen.kt:185-187` 注释「跨分组选中的书不在当前列表里，按 url 回查会漏掉」，`pendingExportBooks: List<Book>` | `BookshelfManagePage.ets:88` `exportBooks: Book[]` + `:336` selectedBooks 从当前 books 过滤 | — | ✓ 已加 `BookRepository.getBooksByUrls` + `resolveSelectedBooks()`，选中集跨组按 url 查库回填 |
| H-3 | 删除原文件默认值 | `BookshelfManageScreen.kt:201` `deleteOriginalBookFile = state.deleteBookOriginal` | `BookshelfManagePage.ets:84` `deleteOriginalFile: boolean = false`，`:694` requestDelete 未从全局设置取值 | — | ✓ `OtherSettingsRepository` 新增 `deleteBookOriginal` 全局项，`requestDelete` 读全局、`confirmDelete` 写回 |
| H-4 | 选组掩码解析 | `BookshelfManageScreen.kt:365-370` `resolveSelectionGroupMask()`：全同组返回该组否则 0L | `BookshelfManagePage.ets:1396-1413` `openGroupSelect(keys)`：排序 join 逐本比对，全同组则整份预选，否则空数组 | — | ✓ |
| H-5 | 日志内容 | `BookshelfManageScreen.kt:1242` `AppLogSheet(show)` | `BookshelfManagePage.ets:1352-1383` `LogSheetContent()` + `:802` `AppLog.getAll()` | — | ✓ |
| H-6 | 顶栏筛选图标 | `BookshelfManageScreen.kt:474` `imageVector = AppIcons.Filter` | `BookshelfManagePage.ets:2394` `AppGlyph({name:'profileFilterAlt'})` | — | ✓ 判定更正：上游 `AppIcons.kt:84-86 Filter = Icons.Outlined.FilterAlt`，本地 svg path 逐字相同 |
| H-7 | 更多菜单形态 | `BookshelfManageScreen.kt:494` `dropDownMenuContent` 系统溢出菜单 | `BookshelfManagePage.ets:2409` `AppGlyph({name:'more'})` + `bindPopup`(`UiMenuPanel`) | — | ✓ 判定更正：`UiMenuPanel` 已逐项对齐 `RoundDropdownMenu`，自绘 popup 视觉等价 |
| H-8 | 管理页入口参数 | `BookshelfManageRouteScreen:139` 按 groupId 进页 | `BookshelfManagePage.ets:85` `@Prop initialGroupId` + `:289` `groupNameForId()`；`Index.ets:322/11978/13403` | — | ✓ 已改成 groupId 形态（`IdAll=-1`、`IdLocalNone=-5` 与上游同值） |

## 三、后端对照

### A、契约与状态模型

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | RouteScreen 入口 | `BookshelfManageScreen.kt:139-153` `fun BookshelfManageRouteScreen(groupId, onBackClick, onOpenBookInfo, viewModel = koinViewModel())` + `LaunchedEffect(groupId){ dispatch(Initialize(groupId)) }` | `Index.ets:12772` `BookshelfManagePage({ books, groups, initialGroupName, onBack, onOpenBookInfo, ... })`；`aboutToAppear()`(:155) 直接同步 `initialGroupName` | — | ✓ 本地 `aboutToAppear` 末尾 `dispatch(manageIntent(ManageIntentType.Initialize))` 走统一入口，groupId/groupName 由 `handleInitialize` 装入 `uiState` |
| A-2 | UiState 字段数 | `BookshelfManageScreenViewModel.kt:97-126` `BookshelfManageScreenUiState` 16 字段（groupId/groupName/groupList/books/selectedBookUrls/selectedBooks/bookSort/bookSortOrder/isDownloadRunning/isChangingSource/changeSourceProgress/changeSourceMessage/changeSourceError/batchChangePreviewItems/batchChangeOptions/cacheVersion/deleteBookOriginal/exportConfig/bookSources） | `BookshelfManagePage.ets:46-153` 分散在 `@Prop`/`@State`/`private` 中，无统一 UiState；`selectedBookKeys: Set<string>`(:82) 顶替 selectedBookUrls | — | ✓ 本地已建 `uiState: BookshelfManageUiState`（19 字段，`data/BookshelfManageState.ets`），原散装 @State 保留作渲染缓存 |
| A-3 | 导出设置契约 | `BookshelfManageScreenViewModel.kt:81-95` `BookshelfManageScreenExportConfig` 10 字段 + `isCustomEpubExportEnabled get() = enableCustomExport && exportType == 1` | `data/BookExportSettings.ets:13-35` `interface BookExportSettings` 10 字段 + `defaultBookExportSettings()`；`BookshelfManagePage.ets:578-580` `isCustomEpubExportEnabled()` 同式 | — | ✓ |
| A-4 | 选中态跨分组保留 | `BookshelfManageScreenViewModel.kt:107-112` `selectedBookUrls: ImmutableSet<String>` + `selectedBooks: ImmutableList<Book>`（含不在当前分组的书，注释 :103-111） | `BookshelfManagePage.ets:82` `selectedBookKeys: Set<string>` + `:336` `selectedBooks(): Book[]` 仅从 `books` 过滤，切分组后丢失 | — | ✓ 本地 `resolveSelectedBooks()` 按 url 查库回填 `uiState.selectedBooks`，切组不清选中集 |
| A-5 | 手动排序序号 | `BookshelfManageScreenViewModel.kt:113-114` `bookSort` / `bookSortOrder` | `BookshelfManagePage.ets` 无本地排序状态，`filteredBooks()`(:287) 按传入顺序显示，拖动排序未实现 | — | ✓ 本地 `canReorderBooks()` 判 `currentGroupSort() === 3 && !isSearchMode && selectedBookKeys.size === 0`，并实现 `dropReorder` 拖拽重排 |
| A-6 | 3 类 Effect | `BookshelfManageScreenViewModel.kt:187-191` `NotifyBookChanged` / `ShowMessage` / `OpenBookInfo(bookUrl,name,author)`；Screen :314-324 收集 | `BookshelfManagePage.ets:50-65` 用回调 `onBack`/`onOpenBookInfo`/`onLibraryChanged`/`onUnavailableAction` 顶替，无 Effect 流 | — | ✓ 本地 `emitEffect`/`consumeEffects` 统一 Effect 通道（NotifyBookChanged/ShowMessage/OpenBookInfo） |
| A-7 | Intent 数量 | `BookshelfManageScreenViewModel.kt:128-185` `sealed interface BookshelfManageScreenIntent` 约 40 类（Initialize/ChangeGroup/DownloadBooks/ClearCachesForBooks/MoveBookOrder/ChangeBookSource/BatchChangeBookSource/Migrate*/SetExport* 等） | `BookshelfManagePage.ets` 无 Intent，直接改 @State + 回调；导出设置走 :379 `patchExportSettings` | — | ✓ 本地 `ManageIntentType` 38 值 + `dispatch(intent)` 显式分派 |
| A-8 | cacheVersion 渲染代 | `BookshelfManageScreenViewModel.kt:122` `cacheVersion: Long`；Screen :530 `renderVersion by rememberUpdatedState(state.cacheVersion)` 驱动缓存计数刷新 | `BookshelfManagePage.ets:149` `bookDownloadStates: Map<string, DownloadState>` + `:173` `refreshDownloadStates()` 订阅队列刷新 | — | ✓ 本地 `uiState.cacheVersion` 版本号驱动，`bumpCacheVersion()` 自增触发 `cacheCountOf` 重算 |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| B、顶栏与页面骨架 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| C、书籍列表行 | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| D、选择态与对话框 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| E、导出 Sheet | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| F、导出输入与自定义导出对话框 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| G、批量换源整链 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| H、其它 Sheet / 挂账 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **85** | **85** | **0** | **0** | **0** | **0** | **100.0%** |
| A、契约与状态模型 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **93** | **93** | **0** | **0** | **0** | **0** | **100.0%** |

- 三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**。
- 进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）。

## 五、来源材料

### 5.1 材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-bookshelfmanage.md`（本表前身） | 230 | 原表 8 区域 93 行 | 原表全量保留为本表第二 / 三节；原「H、收尾」统计、结构性结论、查不到的项、实现记录、复查记录、没做的事整体移入 5.2 | — |
| 2 | `README.md` | 18 | 目录说明 | 目录与文件索引 | 未逐行提取 |

### 5.2 沿革：实现与复查记录

#### H.1 统计

| 分区 | 行数 | ✓ | ⚠* | ⚠ | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、契约与状态模型 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| 三、顶栏与页面骨架 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| 四、书籍列表行 | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| 五、选择态与对话框 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| 六、导出 Sheet | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| 七、导出输入与自定义导出对话框 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| 八、批量换源整链 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| 九、其它 Sheet / 挂账 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **93** | **93** | **0** | **0** | **0** | **0** | **100.0%** |

形态构成：— 93。进 2.4 闸门 0 行（⚠ 0 + ⚠* 0 + ❓ 0 + 🚫 0）。统计口径：六列表属性行、`#` 列匹配 `^[A-Z]-\d+$`、结论首符号分档，由 `tmp/_t10_stat.py` 出数，未手数。

#### H.2 结构性结论

本表共 93 行属性，全部一致（一致率 100.0%），进 2.4 闸门 0 行。

第二轮（2026-11-24 18:05）曾把 H-4 由 ⚠ 改判 ✓；第三轮（2026-11-24 19:30）把余下 12 条全部落地，其中 **10 条是真实现**（B-9 删自造空态、D-8 换公共 `AppLogSheet`、F-4 补齐选完目录后的导出判定、F-12 换 DATA_TRANSFER 长时任务、F-13 删死代码、G-2 抽 `BookSourcePickerSheet`、G-6 抽 `ChangeSourceMigrationOptionsSheet`、G-7 预览面板四个占位接真实动作、G-12 补确认后清选择、H-8 入口改 groupId），**2 条是原判定写错**（H-6 上游 `AppIcons.Filter = Icons.Outlined.FilterAlt`，本地 svg path 逐字相同；H-7 `UiMenuPanel` 已逐项对齐 `RoundDropdownMenu`，只是走自绘 popup）。

第三轮改动的共同点：**凡是上游把某个面板抽成独立 composable 的，本地也抽成独立组件**，避免同一份面板在多个页面各写一遍（`ChangeSourceMigrationOptionsSheet` 上游三处调用点共用一份，`BookSourcePickerSheet` 上游由管理页调用）。这条与第九表清理详情页私有 `CoverSheet` 是同一条原则。

#### 实现记录（2026-11-24）

本轮按表逐条实现，构建逐区验证通过（E 区 18s543ms / F 区 18s438ms / G-1 22s707ms / G-3+G-4+G-5 17s597ms / G-8~G-13 19s897ms / B-6+B-7 20s519ms / C-11 20s299ms / C-1 19s575ms / B-3 17s773ms / D-10 19s439ms / D-9 19s429ms / H-2 29s438ms / H-3 17s818ms）。改动文件：`pages/BookshelfManagePage.ets`、`pages/BatchChangeSourceSheet.ets`、`pages/Index.ets`、`data/BookRepository.ets`（新增 `getBooksByUrls`）、`data/OtherSettingsRepository.ets`（新增 `deleteBookOriginal`）、`pages/OtherSettingsPage.ets`（五处字面量补字段）、新建 `data/BookshelfManageState.ets`。

#### H.3 查不到的项

- 上游 `startExport()`（`:1764-1777`）走 Android `startService<ExportBookService>`；鸿蒙没有常驻 Service，本地改用 `backgroundTaskManager` 的 DATA_TRANSFER 长时任务（`data/ExportBackgroundTask.ets`）承载同一语义：退后台继续导出、通知栏显示进度、结束释放。两条系统约束无法规避（`SYSTEM_CANCEL_DATA_TRANSFER_LOW_SPEED = 4` 速率过低取消、`SYSTEM_CANCEL_DATA_TRANSFER_NOT_UPDATE = 12` 长时间不更新进度取消），后者已用「每本开始前刷新一次通知」满足，前者取决于实际 I/O 速度；申请失败时静默降级为前台导出。
- 上游 `FastScrollLazyColumn` / `AppFloatingActionButtonMenu` / `GlassCard` / `ReorderableItem` 是上游自研 widget（在 `ui/widget/components/` 下），本地无同名组件，只能按行为对照到 `Scroll` / `UiMenuPanel` / 自绘 `BookRow` / `List.editMode` + `onItemDrop`。
- 上游 `RoundDropdownMenu` / `AppModalBottomSheet` 是 Compose 的锚点弹层与 ModalBottomSheet；本地对应 `UiMenuPanel`（自绘 popup）与 `bindSheet`。

#### H.4 复查记录

- 2026-11-24 19:30 第三轮（12 条落地）：按用户「不是🚫 平台无此 API 的都要修啊」的口径，把余下 12 条 ⚠/⚠* 逐条真实现，不保留任何「平台差异」搪塞。逐条：
  * **B-9**：删 `BookshelfManagePage.ets` 自造空态「没有符合条件的书籍」——上游 `ListScaffold.kt` 与 `BookshelfManageScreen.kt` 全文无空态，列表空就是空白。
  * **D-8**：改用公共组件 `components/AppLogSheet.ets`（上游 `:1242-1245` 调的也是公共 `AppLogSheet`），本地原来内联在页面里的 `LogSheetContent()` 删除。
  * **F-4**：补齐上游两条触发路径。新增 `@State pendingExportBooks` 与 `startExportForBooks(books)`（`BookshelfManagePage.ets:1218-1236`，三段判定照搬上游 `:331-350`），`chooseExportFolder()` 选完目录后回接这批书（`:1163-1204`）；`runExport()` 收敛成一行调用。原来「选完目录只存路径、那批书就丢了」。
  * **F-12**：新建 `data/ExportBackgroundTask.ets`（DATA_TRANSFER 长时任务 + 进度通知），`exportBooksInOrder` 前后包 `begin`/`end`、每本刷一次 `updateProgress`；`module.json5` 的 `backgroundModes` 加 `dataTransfer`。
  * **F-13**：删 `SegmentedExportSheetContent` 及其入口——全仓无任何调用点，是死代码；范围输入本就落在自定义导出对话框里（上游 `:1248-1371` 同一个对话框含范围）。
  * **G-2**：新建 `components/booksource/BookSourcePickerSheet.ets`，`BatchChangeSourceSheet.SourceStep()` 改为调用它（`:462`）。
  * **G-6**：新建 `components/booksource/ChangeSourceMigrationOptionsSheet.ets`，上游三处调用点（单本换源 `ChangeSourceSheet.kt:575` / 书架冲突 `BookshelfConflictSheet.kt:182` / 批量换源 `BookshelfManageScreen.kt:801`）全部共用这一份，`showDeleteDownloaded` 由调用方决定；`ChangeSourceMigrationOptions` 同时从 2 字段扩到 9 字段。
  * **G-7**：`PreviewStep()` 的「搜索 / 新增 / 详情」从占位改真实调用，「迁移」原来误调 `runExecute()` 整批执行、改成单本 `onMigratePreview`；四个回调落到 `Index.ets:9003/9035/9059`（对齐上游 `MigratePreviewItem` / `AddPreviewItemToShelf` / `OpenBookInfoPreview`）。
  * **G-12**：补「确认后清选择」。面板在 `Index` 上、选择态在管理页里，用 `batchSourceConfirmSignal` 计数信号回传（`Index.ets:15184` → `BookshelfManagePage.ets:959-961`）。
  * **H-8**：入口参数从「分组名」改成上游的 groupId 形态（`MainNavKey.kt:151 MainRouteCache(groupId)`），`BookshelfPage.activeGroupId()` 产出 `IdAll=-1` / `IdLocalNone=-5` / 真实 groupId，管理页 `groupNameForId()` 反向解析。
  * **H-6 / H-7**：核实为**原判定写错**，不是差距。H-6 上游 `AppIcons.kt:84-86 `Filter = Icons.Outlined.FilterAlt`，本地 `profile_filter_alt.svg` 的 path 与之逐字相同；H-7 `UiMenuPanel` 已逐项对齐 `RoundDropdownMenu`（同样的项高、图标位、选中色），差别只是走自绘 popup 而非 Compose 的锚点弹层。
  * 构建：每批改动后单独构建验证，`tmp/_build_t10q.log`(22s149ms) / `_t10r.log`(15s764ms) / `_t10s.log`(16s816ms) / `_t10t.log`(16s930ms) / `_t10u.log`(17s837ms) 均 BUILD SUCCESSFUL。
  * **上机验证（2026-11-24 20:15）**：本机模拟器（API 26 / phone / emulator）实测管理页、导出 Sheet、`ExportFolderPickerContent` 中间层全部正常；点「系统文件夹选择」后 `selectMode=1` 确实传进 `DocumentViewPicker`（hilog 抓到 `[ExportFolder] selectMode=1 max=1`）。但该镜像的 FOLDER 模式进入任何目录后底部「已选/完成」整条消失，选不出目录——这是镜像缺陷，不是接线问题（同款写法 `Index.chooseBackupPath` 早已上线，链路逐行一致）。
  * **F-4 修正（本轮发现并修掉的真回归）**：F-4 让导出必须先选目录，而目录选不出时 `chooseExportFolder()` 直接 `return`，导出在该设备上就彻底卡死；改动前本地本来有「目录为空 → 每本弹一次系统保存框」的兜底（`BookExporter.ets:70`）。现改为：`uris[0]` 为空时拿着 `pendingExportBooks` 走兜底路径；选到但不可写时同样不 `return`，落到同一兜底。上机复验：取消目录选择后，在线书如实提示「没有可导出的纯文本正文」，本地书弹出系统保存框并成功落盘`/storage/media/100/local/files/Docs/Download/净化验证书 作者：验证.txt`（611 字节）。提交 `a6f6085`。

- 2026-11-24 00:55 首版：逐行读上游 BookshelfManageScreen.kt（1777 行）+ ViewModel（1136 行）+ 本地 BookshelfManagePage.ets（1480 行），按六列模板出表。
- 2026-11-24 18:05 第二轮：H-4 由 ⚠ 改判 ✓。`GroupSelectSheet` 原来是单选（每行只画名字 + 预选打勾），按上游 `BookInfoSheets.kt:108-190` 改成多选：`BookshelfManagePage.ets:1396-1413` `openGroupSelect(keys)` 全同组整份预选、否则空数组（对齐 `BookshelfManageScreen.kt:365-370 resolveSelectionGroupMask()`），面板本体 `GroupSelectContent()` 换成分组名数组 + 18×18 勾选框 + 每行「编辑」+ 右上「新建分组」，确认走 `BookRepository.setBooksGroups`（整份替换掩码，对齐 `BookshelfManageScreenViewModel.kt:716-724`）。「新建分组/编辑」的面板抽成公共组件 `components/booksource/GroupEditorSheet.ets`（上游同一个 `GroupEditSheet`），书架页原本内联的那份同步删除，不留两份实现。
- E 区行号：初稿 E-4~E-12 行号为估算，用 `_t10_fixlines.py` 按本地原文锚点现搜后由 `_t10_fixlines2.py` 全部校准为真实值。
- 2026-11-24 01:15 遗漏项复查（三轮）：
  * 第1轮 R.string 文案扫描（39 条）：3 条疑似遗漏为繁体映射误报（B-6 批量换源、F-10 请输入正确的范围、F-1 占位符已覆盖）；3 条文案原文（缓存失败：%1$s / 请输入正确的范围 / {name} - {author}）并入 C-13/F-10/F-1 上游列。
  * 第1轮 Composable/数值扫描：新增 C-15 分组名解析来源（上游 groupNameResolver bitmask 现算「未分组」vs 本地 groupNames 数组「无分组」）、G-13 预览列表高度上限（上游 640dp/行间10dp vs 本地随 Sheet 78%/行间8dp）；BatchChangePreviewRow 并入 G-9 上游列。
  * 第2轮 Intent/Effect/手势扫描：38 个 Intent 由 A-7 计数与分区行为属性覆盖、3 类 Effect 已在 A-6、longPressDraggable 已在 C-11；0 新增独立遗漏。
  * 第3轮确认轮：全维度复扫疑似遗漏 0 条，属性行稳定 93 行。连续两轮无新增，达标收口。
  * 本轮只写 tmp 表，未改任何 .ets。

#### H.5 没做的事

- 批量换源各 Sheet 的本地实现在 `pages/BatchChangeSourceSheet.ets`（771 行），它本身是一个 `@State step` 驱动的向导（0 选源 / 1 选项 / 2 预览 / 3 结果），但**每一步的面板本体都是公共组件**：step 0 = `components/booksource/BookSourcePickerSheet.ets`、step 1 = `components/booksource/ChangeSourceMigrationOptionsSheet.ets`、step 2 = 预览内容（上游 `BatchChangePreviewSheet` 的等价物，仍在本文件内）、step 3 = 结果汇总。本表只做落位映射，未逐属性展开预览面板的 9 个回调签名；如需逐属性对照应另立第十一表。
- 上游 `ExportBookService` 的**取消导出**能力（通知栏「取消」按钮 + `IntentAction.stop`）未做：本地长时任务的进度通知没有 actionButtons，取消需要用户回到页面操作。
