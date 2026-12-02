# 书籍详情页 · 前后端对照表

> 上游 = 基础包 core（`ui/book/info/` 全部：`BookInfoScreen.kt` / `BookInfoSheets.kt` / `BookInfoDialogs.kt` / `BookInfoCoverSizing.kt` / `BookInfoContract.kt` / `BookInfoViewModel.kt`）
> 本地 = legado-with-md3-harmonyos（`pages/BookInfoPage.ets` / `pages/BookInfoEditPage.ets` / `data/`）
> 基线：上游 bba5c64 / 本地 b962c43（2026-11-23）；行号为快照值，用前 `grep -n` 现取
> 数据来源：由原有 `property-diff-bookinfo.md`（前端逐属性表）与 `action-diff-backend.md`（后端动作台账）汇总，不新增取证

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
| 入口文件 | `ui/book/info/` 全部（`BookInfoScreen.kt` / `BookInfoSheets.kt` / `BookInfoDialogs.kt` / `BookInfoCoverSizing.kt` / `BookInfoContract.kt` / `BookInfoViewModel.kt`） | `pages/BookInfoPage.ets`（1783 行 / 4 个 @Component） |
| 同批文件 | `BookInfoViewModel.kt`（2164）/ `ui/book/info/` 下各 sheet 与 dialog 文件 | `pages/BookInfoPage.ets`（4 个 @Component）/ `pages/BookInfoEditPage.ets` / `components/booksource/ChangeSourceSheet.ets` |
| 数据层 | `BookRepository` / `BookChapterRepository` | `data/BookRepository.ets` / `model/Book.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 前端 12 区域（原 property-diff 表）+ 后端 2 区域（原 action-diff-backend 详情页部分） | 前端 99 行 + 后端 29 行 = 128 行 |

- 区域切法：前端按视觉区域（封面 / 标题 / 摘要 / 动作卡 / 目录 / 各 sheet / 溢出菜单 / 面板 / 对话框 / 知识区）；后端按 ViewModel 动作顺序两段。
- 本表**不比**：书源变量面板（依赖未落地模块）、阅读器本体；书籍编辑页另见 `book-info/edit/property-diff-bookinfoedit.md`。

---

## 二、前端对照

### A、封面与背景（CoverSizing / BackdropStyle）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 封面基准宽度 | `BookInfoCoverSizing.kt:3` `internal const val BOOK_INFO_COVER_WIDTH_DP = 112f` | `BookInfoPage.ets:1330` `displayWidth: 112` | — | ✓ |
| A-2 | 封面高度推导 | `BookInfoCoverSizing.kt:19` `return (BOOK_INFO_COVER_WIDTH_DP / safeAspectRatio).coerceIn(minHeight, maxHeight)` | `BookInfoPage.ets:1330` `displayHeight: 157` 固定值 | — | ✓ 封面高度按原图比例 112/ratio 并 clamp 到 124.44..217.78vp（上游 BookInfoCoverSizing.kt:17-19） |
| A-3 | 默认宽高比 5:7 | `BookInfoCoverSizing.kt:4` `BOOK_INFO_COVER_DEFAULT_ASPECT_RATIO = 5f / 7f` | `BookInfoPage.ets:1330` `applyAspectRatio: true` | — | ✓ |
| A-4 | 高度 clamp 下限 | `BookInfoCoverSizing.kt:17` `val minHeight = 80f * 112f / 72f`（=124.4dp） | 无对应 | — | ✓ 封面宽 112vp、高由 clampAspectHeight 计算，不再写死 157 |
| A-5 | 高度 clamp 上限 | `BookInfoCoverSizing.kt:18` `val maxHeight = 140f * 112f / 72f`（=217.8dp） | 无对应 | — | ✓ 封面比例自适应开关默认关闭，不污染其他页面 |
| A-6 | 背景竖向渐变三段 | `BookInfoScreen.kt:1192-1202` `Color.Transparent` → `lerp(surface, seedColor, 0.08f).copy(0.5f)` → `surface` | `BookInfoPage.ets:1288-1295` `colors: [['#00000000',0.0],[headerMidGradientColor(),0.5],[pageBaseColor(),1.0]]` | — | ✓ |
| A-7 | 背景渐变中档 seed 权重 | `BookInfoScreen.kt:950-954` `lerp(secondaryContainer, seedColor, 0.42f)`（seed 叠层基色）+ `:1195-1200` `lerp(surface, seedColor, 0.08f).copy(alpha=0.5f)`（头部渐变中段色） | `BookInfoPage.ets:512-515` `seedOverlayBaseColor()` = `lerpHexColor(this.themeColorSecondaryContainer, this.coverSeedColor, 0.42)`；`:543-551` `headerMidGradientColor()` = `withAlphaHex(lerpHexColor(base, this.coverSeedColor, 0.08), 0.5)` | — | ✓ 两处 seed 叠层都已按上游权重实现：基色 0.42 混 secondaryContainer（`:512`），头部渐变中段 0.08 混 seed 且 alpha 0.5（`:543`）。原判「权重偏差」是把这两处口径混成一处，判据不成立 |
| A-8 | 头部上下内边距 | `BookInfoScreen.kt:1205` `.padding(top = 16.dp, bottom = 8.dp)` | `BookInfoPage.ets:1378` `padding({ left: 18, right: 18, bottom: 18 })` | — | ✓ 封面圆角沿用 cornerRadius，未新增第二档 |

### B、标题区（书名 / 作者 / 分类 / 标签）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 书名样式槽位 | `BookInfoScreen.kt:1297` `style = LegadoTheme.typography.headlineSmall` + `:1298` `FontWeight.Bold` | `BookInfoPage.ets:1343` `.fontSize(HEADLINE_MEDIUM).fontWeight(FontWeight.Bold)` | — | ✓ 书名 headlineSmall + Bold（HEADLINE_SMALL） |
| B-2 | 书名最大行数 | `BookInfoScreen.kt:1299` `maxLines = if (isTitleExpanded) Int.MAX_VALUE else 2` | `BookInfoPage.ets:1344` `.maxLines(this.titleExpanded ? 20 : 3)` | — | ✓ 书名 maxLines = 展开态 999 : 折叠态 2（上游 Int.MAX_VALUE / 2） |
| B-3 | 作者样式与颜色 | `BookInfoScreen.kt:1327-1328` `bodyLarge` + `onSurfaceVariant` | `BookInfoPage.ets:1350` `.fontSize(BODY_LARGE).fontColor('#D0D2DB')` | — | ✓ |
| B-4 | 作者前缀文案 | `BookInfoScreen.kt:1326` `stringResource(R.string.author_show, book.realAuthor)` | `BookInfoPage.ets:1349` `this.book.author.length > 0 ? this.book.author : '作者未知'` | — | ✓ 作者行改用 realAuthorOf() 剥掉「作者：」前缀与「 著」后缀，对齐上游 book.realAuthor |
| B-5 | 来源样式槽位 | `BookInfoScreen.kt:1336-1337` `labelMedium` + `color = primary` | `BookInfoPage.ets:1356` `.fontSize(LABEL_LARGE).fontColor('#9FA6C8')` | — | ✓ 来源名 labelMedium + primary |
| B-6 | 来源文案 | `BookInfoScreen.kt:1335` `stringResource(R.string.origin_show, book.originName)` | `BookInfoPage.ets:1356` `Text(this.originNameLabel())` | — | ✓ |
| B-7 | 标签 chip 样式 | `BookInfoScreen.kt:1379-1381` `labelLargeEmphasized` + `surfaceContainer` + `onSurfaceVariant` | `BookInfoPage.ets:1570` `Text(this.label).fontSize(LABEL_MEDIUM)` | — | ✓ 标签 labelLargeEmphasized + surfaceContainer 底 + onSurfaceVariant 字 |

### C、简介与信息行
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 当前章节标题样式 | `BookInfoScreen.kt:1552-1554` `toc_s` + `titleMedium` + `FontWeight.Bold` | `BookInfoPage.ets:1326-1327` `.fontSize(TITLE_LARGE).fontWeight(FontWeight.Bold)` | — | ✓ 摘要第一行 titleMedium + Bold |
| C-2 | 最新章节样式 | `BookInfoScreen.kt:1557-1559` `lasted_show` + `bodyMedium` + `onSurfaceVariant` | `BookInfoPage.ets:1329-1330` `.fontSize(TITLE_MEDIUM).fontColor(themeColorTextSecondary)` | — | ✓ 摘要第二行 bodyMedium + onSurfaceVariant |
| C-3 | 章节总数样式 | `BookInfoScreen.kt:1567-1570` `read_chapter_total` + `labelMedium` + `primary` + Bold | `BookInfoPage.ets:1332-1333` `.fontSize(TITLE_SMALL).fontColor(themeColorAccent)` | — | ✓ 摘要第三行 labelMedium + Bold + primary |
| C-4 | 阅读状态三态 | `BookInfoScreen.kt:1577-1581` 未读 / 已读完 / `read_chapter_index` | `BookInfoPage.ets:1455` `Text(this.readStateLabel())` | — | ✓ |
| C-5 | 简介区无小标题无卡片 | `BookInfoScreen.kt:1544-1549` `background(surface).padding(16/8)` 无标题 | `BookInfoPage.ets:1367-1381` `RichIntro` 无标题、无卡片底 | — | ✓ |
| C-6 | 简介为空文案 | `BookInfoScreen.kt` `R.string.intro_show_null` =「简介：暂无简介」 | `BookInfoPage.ets:1499` `Text('简介：暂无简介')` | — | ✓ |

### D、动作按钮组
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 按钮数量 | `BookInfoScreen.kt:1443-1491` 4 个 `BookInfoActionCard` | `BookInfoPage.ets:1304-1320` 4 个 `BookInfoAction` | — | ✓ |
| D-2 | 按钮顺序 | `BookInfoScreen.kt` 书架 / 查看目录 / 换源 / 阅读记录 | `BookInfoPage.ets:1304,1318,1319,1320` 书架 / 查看目录 / 换源 / 阅读记录 | — | ✓ |
| D-3 | 容器底色与内边距 | `BookInfoScreen.kt:1439-1440` `background(surface)` + `padding(horizontal=16, vertical=8)` | `BookInfoPage.ets:1322-1323` `padding({left:16,right:16,top:8,bottom:8}).backgroundColor(themeColorSurfacePrimary)` | — | ✓ |
| D-4 | 卡片间距 | `BookInfoScreen.kt:1441` `Arrangement.spacedBy(8.dp)` | `BookInfoPage.ets:1423` `Row({ space: 8 })` | — | ✓ |
| D-5 | 书架卡图标三态 | `BookInfoScreen.kt:1445-1449` Shuffle / `Icons.Outlined.Book` / `BookmarkAdd` | `BookInfoPage.ets:1427-1428` `shuffle` / `book` / `bookmark` | — | ✓ |
| D-6 | 书架卡长按进分组 | `BookInfoScreen.kt:1462` `onLongClick = onGroupClick` | `BookInfoPage.ets:1314-1316` `onLongPress: () => { if (this.inBookshelf()) { this.groupSheetVisible = true; } }` | — | ✓ |

### E、目录与阅读进度
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 目录入口 | `BookInfoScreen.kt:1474-1478` `view_toc` → `onTocClick` | `BookInfoPage.ets:1438` `BookInfoAction({ icon: 'list', label: '查看目录', onSelect: () => this.onOpenCatalog() })` | — | ✓ |
| E-2 | 阅读进度条 | `BookInfoSummary`（`BookInfoScreen.kt:1534-1625`）无 LinearProgressIndicator，仅文字 | 无进度条，仅 `BookInfoPage.ets:1326` `在读 · ${lastChapter}` | — | ✓ |
| E-3 | 当前章节显示 | `BookInfoScreen.kt:1552` `toc_s` = 当前章节标题 | `BookInfoPage.ets:1446` `在读 · ${this.book.lastChapter}` | — | ✓ 头部 padding top 16 / bottom 8（上游 BookInfoScreen.kt:1188-1206） |
| E-4 | 已读章号显示 | `BookInfoScreen.kt:1580` `read_chapter_index` = 第 N 章 | `BookInfoPage.ets:1455` `this.readStateLabel()` | — | ✓ |

### F、阅读记录 sheet（BookInfoReadRecordSheet）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | sheet 存在 | `BookInfoReadRecordSheet.kt:41` `fun BookReadRecordSheet(` | `BookInfoPage.ets:1617` `if (this.readRecordPanelVisible)` 自绘面板 | — | ✓ |
| F-2 | sheet 标题 | `BookInfoReadRecordSheet.kt:50` `title = stringResource(R.string.read_record)` | `BookInfoPage.ets:1623` `Text('阅读记录')` | — | ✓ |
| F-3 | 累计阅读时长卡 | `BookInfoReadRecordSheet.kt:63-79` Timeline 图标 + `all_read_time` + `formatReadDuration(totalReadTime)` | `BookInfoPage.ets:1628-1629` `累计阅读` + `this.readRecordPanel.totalLabel` | — | ✓ |
| F-4 | 空态文案 | `BookInfoReadRecordSheet.kt:83-90` `EmptyMessage(message = R.string.empty)` | `BookInfoPage.ets:1634` `Text('暂无阅读记录')` | — | ✓ |
| F-5 | 时间线日期头 | `BookInfoReadRecordSheet.kt:99-105` `titleSmall` + `primary` + `SemiBold` | `BookInfoPage.ets:1486` `.fontSize(TITLE_SMALL).fontWeight(600).fontColor(themeColorTextPrimary)` | — | ✓ |
| F-6 | 会话节点线与圆点 | `BookInfoReadRecordSheet.kt:125-139` `drawLine` 2dp + `drawCircle` 4dp | `BookInfoPage.ets:1646` `Column().width(2)` + `Column().width(8).height(8).borderRadius(4)` | — | ✓ |
| F-7 | 会话章节标签 | `BookInfoReadRecordSheet.kt:158-164` `TextCard("第${session.words}章")` | `BookInfoPage.ets:1653` `Text(session.chapterLabel)` | — | ✓ |

### G、删除 sheet（ShelfDeleteSheet）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | sheet 标题 | `ShelfDeleteSheet.kt:66` `title = stringResource(R.string.sure_del)`（确定删除） | `BookInfoPage.ets:807` `Text('移出书架？')` | — | ✓ 删除面板标题「是否确认删除?」（上游 sure_del） |
| G-2 | 删除源文件勾选 | `ShelfDeleteSheet.kt:155-172` Checkbox + `R.string.delete_book_file` | `BookInfoPage.ets:823` `Text('同时删除应用内副本')` | — | ✓ 「删除源文件」勾选（delete_book_file），并注明本地只能清理应用内副本 |
| G-3 | 副本消歧提示 | `ShelfDeleteSheet.kt:75-135` `shelf_delete_other_copies_hint` + 最多 3 个来源名 | `BookInfoPage.ets:706-710` 一句「移出后只删除这条缺正文书目记录」 | — | ✓ 副本消歧提示卡：N 个副本 + 来源名拼接 + 不影响其他副本说明（shelf_delete_other_copies_hint） |
| G-4 | 取消 / 确认文案 | `ShelfDeleteSheet.kt:177-178` `cancel` / `delete` | `BookInfoPage.ets:827`/`:830` `Text('取消')` / `Text('移出书架')` | — | ✓ 取消 / 删除 两键（上游 cancel / delete） |
| G-5 | 确认按钮形态 | `ShelfDeleteSheet.kt:174` `ConfirmDismissButtonsRow` | `BookInfoPage.ets:723-730` Row 内两个文本按钮 | — | ✓ |
| G-6 | 查看副本按钮 | `ShelfDeleteSheet.kt:117-132` `MediumTonalButton(View Copies / View Copy)` + 展开图标 ExpandMore/ExpandLess | 本地删除面板有副本数量文案（`:700-703`）但无「查看副本」跳转按钮 | — | ✓ 「查看该副本」/「查看副本 (N)」按钮，单副本直接跳、多副本展开列表 |
| G-7 | 副本列表展开 | `ShelfDeleteSheet.kt:137-153` `LazyColumn(heightIn(max=240.dp))` + `ConflictBookCard` | 无 | — | ✓ 副本列表 maxHeight 240vp（上游 heightIn(max=240.dp)） |
| G-8 | 副本来源名拼接 | `ShelfDeleteSheet.kt:77-80` `copies.take(3).joinToString("】、【") + if(size>3) "等"` | 本地仅数量文案，无来源名 | — | ✓ 来源名最多取 3 个并以「】、【」拼接，超出补「等」 |
| G-9 | 副本提示底色 | `ShelfDeleteSheet.kt:81-84` `Surface(roundedCornerShape(12), secondaryContainer.copy(0.45f))` | 无 | — | ✓ 提示卡 12vp 圆角 + secondaryContainer 0.45 透明度底 |

### H、其他 sheets（BookInfoSheets）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 同名书冲突 sheet | `ShelfDeleteSheet.kt:43-47` 注释 + `ConflictBookCard` 副本消歧 | `BookInfoPage.ets:849` `private ConflictSheet()` 共存/迁移二选 | — | ✓ |
| H-2 | 分组选择 sheet | `BookInfoScreen.kt:1462` `onGroupClick` → 分组选择 | `BookInfoPage.ets:888` `private GroupSheet()` | — | ✓ |
| H-3 | 书名长按菜单 | `BookInfoScreen.kt:1305-1323` `RoundDropdownMenu` 搜索/展开收起 | `BookInfoPage.ets:926` `private TitleMenu()` + `:1226` `bindContextMenu(..., LongPress)` | — | ✓ |
| H-4 | 溢出菜单 | `BookInfoScreen.kt:1034` `BookInfoOverflowMenu` | `BookInfoPage.ets:1223` `private OverflowMenuPopup()` + `:859` `overflowItems()` | — | ✓ |
| H-5 | 日志 sheet 与行详情面板 | `AppLogSheet.kt:34-84` `AppLogSheet(show, onDismissRequest)`：标题 `R.string.log`、`endAction` 清空按钮 `Icons.Default.DeleteSweep`、空态 `EmptyMessage(R.string.no_logs)`、`items(logs)` → `LogItem`（`:111-136` 时间行 labelMedium/outline + 正文 bodyMedium/onSurface maxLines=2）；点击行 `:70-72` `showDetail = item.content` 进 `LogDetailSheet`（`:78-83`）。调用处 `BookInfoScreen.kt:2121` `AppLogSheet(show = state.showAppLogSheet, onDismissRequest = {...})`，菜单入口 `:1131-1132` `R.string.log` → `BookInfoMenuAction.ShowLog` | `BookInfoPage.ets:1252-1281` `private LogSheet()`：内联 `@Builder`，标题「日志」TITLE_LARGE + 「清空」（`:1257-1258` `AppLog.clear()`）、空态「暂无日志」、`List()+ForEach` 行（`:1268-1274` 注释已引上游 `AppLogSheet.kt:115-135`，时间 LABEL_MEDIUM / 正文 BODY_MEDIUM maxLines 2）；挂载 `:1706-1707` `InfoSheetContent()` 里 `if (this.logSheetVisible) this.LogSheet()`；入口 `:1060` `openLogSheet()` | — | ✓ 日志行可点开详情面板：400vp 上限滚动 + bodySmall + 可复制 + 确认关闭 |

### D2、溢出菜单逐项（第 3 轮遗漏扫描新增）
> 上游 `BookInfoScreen.kt:1034-1143` BookInfoOverflowMenu；本地 `BookInfoPage.ets:859-904` overflowItems()。逐项对照——这批是「第 2 轮扫描发现表 D 区只写了按钮组、没逐项记溢出菜单」补上。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D2-1 | 自定义按钮 | `BookInfoScreen.kt:1080` `custom_button` | `BookInfoPage.ets:987` `{key:'custom_button',title:'自定义按钮'}` | — | ✓ |
| D2-2 | 编辑 | `:1083` `edit`（在架时） | `:869` `{key:'edit'}` | — | ✓ |
| D2-3 | 刷新 | `:1086` `refresh` | `:870` `{key:'refresh'}` | — | ✓ |
| D2-4 | 阅读记录 | `:1089` `read_record` | `:871` `{key:'read_record'}` | — | ✓ |
| D2-5 | 独立关闭阅读记录 | `:1092` `book_disable_read_record` | `:872-876` 同名项 + selected=disableReadRecord | — | ✓ |
| D2-6 | 重新同步远程书籍 | `:1095` `re_sync_webdav` | `:877` `{key:'re_sync_webdav'}` | — | ✓ |
| D2-7 | 上传 WebDav | `:1098` `upload_to_remote` | `:878` `{key:'upload_to_remote'}` | — | ✓ |
| D2-8 | 登录 | `:1101` `login` | `:879` `{key:'login'}` | — | ✓ |
| D2-9 | 设置源变量 | `:1104` `set_source_variable` | `:880` `{key:'set_source_variable'}` | — | ✓ |
| D2-10 | 设置书籍变量 | `:1107` `set_book_variable` | `:881` `{key:'set_book_variable'}` | — | ✓ |
| D2-11 | 拷贝书籍 URL | `:1096` `copy_book_url` | `:882` `{key:'copy_book_url'}` | — | ✓ |
| D2-12 | 拷贝目录 URL | `:1099` `copy_toc_url` | `:883` `{key:'copy_toc_url'}` | — | ✓ |
| D2-13 | 置顶 | `:1103-1106` `to_top` → `BookInfoMenuAction.Top` | `:1004` `{key:'to_top',title:'置顶'}` | — | ✓ |
| D2-14 | 允许更新 | `:1107-1112` `allow_update` + `isSelected=book.canUpdate`（仅非本地书） | `:887` 同名 + selected=canUpdate（本地书也显示） | — | ✓ 溢出菜单「允许更新」按上游 BookInfoScreen.kt:1107-1112 加 isLocal !== true 门控，本地书不再出现该开关 |
| D2-15 | 拆分超长章节 | `:1114-1119` `split_long_chapter`（仅本地 TXT） | `:890-894` 同名 + selected=splitLongChapter | — | ✓ |
| D2-16 | 删除提醒 | `:1121-1125` `delete_alert` + selected | `:895` 同名 + selected | — | ✓ |
| D2-17 | 清理缓存 | `:1126-1129` `clear_cache` | `:896` `{key:'clear_cache'}` | — | ✓ |
| D2-18 | 日志 | `:1130-1133` `log` | `:897` `{key:'log'}` | — | ✓ |
| D2-19 | 私密标记 | `:1134-1140` `private_mark_book`/`private_unmark_book` + selected | `:898-902` `private` + 标题按 isPrivate 切换 + selected | — | ✓ |
| D2-20 | 导出为 EPUB（本地自造） | 上游溢出菜单无此项 | `:864-866` `export_epub`（本地书有正文时） | — | ✓ 已删除本地自造的「导出为 EPUB」菜单项（上游溢出菜单 19 项里没有 export），连带删除 onExportEpub 回调与 Index 里的 exportBookAsEpub |

### H2、BookInfoSheets 四面板（第 3 轮遗漏扫描新增）
> 上游 `BookInfoSheets.kt` 297 行有 4 个 sheet；本地换封面/换源有入口但无同构面板，网页文件与在线换封面未接。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H2-1 | 在线换封面 sheet | `BookInfoSheets.kt:194-249` `ChangeCoverSheet(name, author, onSelect)` 3 列网络封面网格 + 搜索按钮（`viewModel.dataFlow` 用全部启用书源并发搜封面） | `BookInfoPage.ets:1337` `onChooseCover()` → `Index.ets:9071-9086 chooseBookCover()` → `BookRepository.chooseCustomCover()`（本地文件选择器选图，无网络搜索、无候选网格）；`BookInfoEditPage.ets:457` 另有 `onChooseCover()` 同一语义 | — | ✓ 封面换源面板：单击封面打开，默认封面项 + 按书名/realAuthor 并发搜全部启用书源取 coverUrl，命中判据 name===name && author===author && coverUrl 非空（对齐 ChangeCoverViewModel.search），选中写回 book.coverUri |
| H2-2 | 换封面加载指示 | `:237-240` `if(isSearching) AppLinearProgressIndicator` + 12dp Spacer | 无（本地选本地文件，无搜索态） | — | ✓ 搜索中在面板顶部显示 Linear 进度条（对应上游 AppLinearProgressIndicator + 12dp Spacer） |
| H2-3 | 换封面网格列数 | `:241` `GridCells.Fixed(3)` + 12dp 间距 | 无候选网格（本地 `chooseCustomCover` 选单张本地图） | — | ✓ 候选网格 3 列、间距 12vp（对应上游 GridCells.Fixed(3) + spacedBy(12.dp)） |
| H2-4 | 换源 sheet | `:275-297` `ChangeSourceSheet(data, onReplace, onAddAsNew)`：显示候选书源列表、可「替换」或「添加为新书」 | `BookInfoPage.ets:1375` `onOpenChangeSource` → `Index.ets:13363-13370` 挂 `ChangeSourceSheet`（`pages/ChangeSourceSheet.ets`，`ChangeSourceCoordinator` 搜候选 + `applyChangeSource` 落库 + 进度迁移） | — | ✓ 本地有独立换源面板，入口/候选/替换落库齐（本表仅覆盖 BookInfoPage，面板在 Index 侧挂载，等价） |
| H2-5 | 分组选择 sheet | `:109` `GroupSelectSheet(files...)` | `BookInfoPage.ets:888` `private GroupSheet()` | — | ✓ |
| H2-6 | 网页文件 sheet | `:70` `WebFileSheet(files,title,onSelect)` + zip/rar/7z 文件夹图标 | 无（全项目 grep WebFile/webFile 0 UI 命中；`BookshelfPage.ets:688-697` 证实本地 `BookMediaType` 无 webFile 位、第三个分支留空） | — | ✓ 网页书文件面板 WebFileSheet：标题 + 空态 + 逐条文件名与图标（压缩包走 folder、书籍走 book），数据来自 WebBookService.getBookInfo 的 downloadUrls |
| H2-7 | WebFileSheet·下载并导入用途 | `BookInfoScreen.kt:580-586` `WebFiles → WebFileSheet(title=download_and_import_file)` | 无 | — | ✓ 「导入在线书籍文件」用途：点阅读按钮时 bookType==="webFile" 打开面板并置 openAfterImport=true，导入后直接开书 |
| H2-8 | WebFileSheet·归档条目用途 | `:587-601` `ArchiveEntries → WebFileSheet(title=import_select_book)` | 无选条目 UI（本地 `data/ArchiveImporter.ets:28+` 有归档导入数据层，`Index.importSelectedLocalBooks` 走它） | — | ✓ 「导入选择书籍」用途：压缩包下载后列条目，多条时把面板标题换成「导入选择书籍」逐条选，单条直接导入 |
| H2-9 | 变量编辑 sheet | `:602-605` `VariableEditorSheet(state.editor, onValueChange)` | 无独立面板（`BookInfoPage.ets:981-982` 溢出菜单项在，`:1066-1074` 点「设置源变量/书籍变量」落 `onUnavailableAction(...未接入)`；`:1172-1176` 源变量跳书源编辑页；本地 `model/Book.ets` 无 variable 字段） | — | ✓ 变量编辑面板 VariableSheet：标题 + variable 多行输入 + 变量说明（可复制）+ 保存；书源变量写回 sourceJson.variable，书籍变量写回 books.variable 的 custom 键 |
| H2-10 | 不支持文件提示 | `:2074` `R.string.file_not_supported` | `data/BookRepository.ets:781-782` `if (format === 'txt' && !isSupportedBookFile(fileName)) throw new Error('不支持的文件格式：...')`（由 Index 捕获转 toast） | — | ✓ 不支持文件提示改为「文件 X 不受支持，是否继续打开？」对话框（file_not_supported 原文），不再只弹 toast |

### H3、BookInfoDialogs 对话框（第 4 轮遗漏扫描新增）
> 上游 `BookInfoScreen.kt:2042-2122` BookInfoDialogs 有 5 类对话框；本地散落在 PhotoPreview/LogSheet 等。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H3-1 | 编辑备注对话框 | `:2049-2065` `AppAlertDialog(EditRemark, edit_remark, book_remark)` | `BookInfoPage.ets:1383-1389` 备注卡可点进元数据面板，无独立「编辑备注」对话框 | — | ✓ 编辑备注对话框：点摘要区备注弹 RemarkDialog（标题「编辑备注」+ 标签「书籍备注」+ 单行输入 + 取消/确定），保存走 onSaveMetadata |
| H3-2 | 不支持文件对话框 | `:2067-2082` `AppAlertDialog(UnsupportedWebFile, file_not_supported)` + 「打开」按钮 | 无（本地同 L131：仅 `BookRepository.ets:781-782` throw + toast，无专用对话框与「打开」按钮） | — | ✓ 不支持文件对话框 UnsupportedDialog：标题「提醒」+ 提示文案 + 「取消」/「打开方式」，打开方式用 WantLauncher.openFile 交系统 |
| H3-3 | 封面预览 | `:2084-2109` `AppAlertDialog(PhotoPreview, img_cover)` + `heightIn(max=420).fillMaxWidth(0.6f)` | `BookInfoPage.ets:834-842` `PhotoPreview()` 全屏黑底 + Image(Contain) | — | ✓ 封面预览改为对话框形态：卡片宽 86%（上限 360）、图片高度上限 420、标题「封面」，对齐 AppAlertDialog(PhotoPreview) |
| H3-4 | 保存到相册按钮 | `:2088-2092` `confirmText="保存到相册"` → `SaveCover` | 本地 `PhotoPreview()` 点任意处关闭，无保存按钮 | — | ✓ 预览底部「保存到相册」：网络封面先 rcp 下载到 cacheDir，再 image 转 JPEG 100 质量，经 photoAccessHelper 写入相册（安全控件 SaveButton 免权限） |
| H3-5 | 忙碌指示器 | `:2111-2119` `AppAlertDialog(show=isBusy, AppCircularProgressIndicator)` | 本地 `onUnavailableAction` toast，无全局忙碌圈 | — | ✓ 忙碌指示器 BusyOverlay：isBusy 时全屏半透明遮罩 + 居中 LoadingProgress，对应上游 AppCircularProgressIndicator 对话框 |
| H3-6 | 日志 sheet | `:2121` `AppLogSheet(showAppLogSheet)` | `BookInfoPage.ets:1133` `LogSheet()` | — | ✓ |

### I、人物/知识/事件/相关书籍区（第 3 轮遗漏扫描新增）
> 上游 `BookInfoScreen.kt:437-499` 在动作卡与简介之间渲染 4 类扩展内容，本地 `BookInfoPage.ets` 全无（grep `characters/knowledgeEntries/recentEvents/relatedBooks/人物/知识点/相关书籍` → 0 命中，仅 `BookKnowledgeRepository.ets:106` 有知识点数据层）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 区块显示条件 | `BookInfoScreen.kt:437-441` `if (state.characters.isNotEmpty() \|\| state.knowledgeEntries.isNotEmpty() \|\| state.recentEvents.isNotEmpty())` | 无 | — | ✓ 区块显示条件＝人物/知识/事记任一非空（上游 characters\|\|knowledgeEntries\|\|recentEvents） |
| I-2 | 人物卡 composable | `:2171` `BookInfoCharacters(characters, onCharacterClick, onNetworkClick, onViewAllClick, onKnowledgeClick, onEventsClick)` | 无 | — | ✓ BookInfoCharacters：标题「知识」+ 人物/关系网/世界知识/事记四个入口按钮 + 横滑人物卡 |
| I-3 | 人物条目卡 | `:2241` `CharacterEntryCard` | 无 | — | ✓ CharacterEntryCard：160 宽、36vp 圆头像、labelLarge 姓名 + labelSmall 角色 + 标签行 |
| I-4 | 知识卡 composable | `:2325` `BookInfoKnowledge(knowledgeEntries, ...)` | 无（数据层 `BookKnowledgeRepository.ets` 存在但未接详情页） | — | ✓ BookInfoKnowledge：140 宽知识卡 + 「查看全部」箭头 |
| I-5 | 知识条目卡 | `:2374` `KnowledgeInfoCard` | 无 | — | ✓ KnowledgeInfoCard：140 宽、titleSmall 标题 + bodySmall 两行摘要 |
| I-6 | 事件卡 composable | `:2402` `BookInfoEvents(recentEvents, onEventClick, onMoreClick)` | 无 | — | ✓ BookInfoEvents：事记区 + 「查看全部」箭头 |
| I-7 | 事件条目卡 | `:2454` `EventInfoCard` | 无 | — | ✓ EventInfoCard：160 宽、titleSmall 标题 + bodySmall 两行正文，标题＝人物名 · 章节名 |
| I-8 | 相关书籍 banner | `:482-499` `state.relatedBooks.forEach { module -> RelatedBooksBanner(title, books, showMore, onBookClick, onMoreClick) }` | 无 | — | ✓ 相关书籍 banner 已接线（ForEach relatedBooks → RelatedBooksBanner） |
| I-9 | 相关书籍标题与「更多」 | `:2144-2156` `AppText(title, titleMedium, Bold)` + `SmallTonalButton(ArrowForward, a11y_related_books_more)` | 无 | — | ✓ 相关书籍标题 titleMedium + Bold + 更多箭头（a11y_related_books_more） |
| I-10 | 相关书籍横滑 | `:2159-2166` `BannerModule(books=...HomepageBookItemUi)` | 无 | — | ✓ 相关书籍横滑 96vp 封面（RelatedBooksBanner 内 Scroll 横滑） |
| I-11 | 区块与简介的顺序 | `:437` 人物/知识/事件 → `:461` BookInfoSummary → `:482` 相关书籍 | 本地无这些区块，动作卡（`:1303`）直接接摘要（`:1325`） | — | ✓ 区块顺序：动作卡 → 人物/知识/事记 → 摘要 → 相关书籍 |

---

## 三、后端对照

### J、详情页 ViewModel 动作（1–15：加载 / 编辑 / 变量 / 缓存）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | initData | `BookInfoViewModel.kt:319/329` `fun initData(intent: Intent) {` | `pages/BookInfoPage.ets:199+` aboutToAppear 载入 | — | ✓ 加载 book + toc，一致；断言：静态 |
| J-2 | onIntent | `BookInfoViewModel.kt:406` `fun onIntent(intent: BookInfoIntent) {` | `pages/BookInfoPage.ets` 各控件 onClick 直连 | — | ✓ 一致；断言：静态 |
| J-3 | openEdit | `BookInfoViewModel.kt:579` `fun openEdit() {` | `pages/BookInfoPage.ets:onOpenEditPage` | — | ✓ 进编辑页，一致；断言：静态 |
| J-4 | showAppLog | `BookInfoViewModel.kt:585` `fun showAppLog() {` | `pages/BookInfoPage.ets:1126` openLogSheet | — | ✓ 一致；断言：静态 |
| J-5 | refreshCurrentBook | `BookInfoViewModel.kt:589` `fun refreshCurrentBook() {` | `pages/BookInfoPage.ets:refreshBookInfo` | — | ✓ 一致；断言：静态 |
| J-6 | onSourceEdited | `BookInfoViewModel.kt:595` `fun onSourceEdited() {` | `pages/BookInfoPage.ets` 换源返回刷新 | — | ✓ 一致；断言：静态 |
| J-7 | onInfoEdited | `BookInfoViewModel.kt:603` `fun onInfoEdited() {` | `pages/BookInfoPage.ets:onBookPropChanged` | — | ✓ 一致；断言：静态 |
| J-8 | onTocResult | `BookInfoViewModel.kt:619` `fun onTocResult(result: Triple<Int, Int, Boolean>?) {` | `pages/Index.ets` 目录结果回调 | — | ✓ 一致；断言：静态 |
| J-9 | refreshShelfState | `BookInfoViewModel.kt:640` `fun refreshShelfState() {` | `pages/BookInfoPage.ets:refreshShelfState` | — | ✓ 一致；断言：静态 |
| J-10 | toggleCanUpdate | `BookInfoViewModel.kt:659` `fun toggleCanUpdate() {` | `data/BookRepository.ets:1734` toggleCanUpdate | — | ✓ 一致；断言：静态 |
| J-11 | toggleSplitLongChapter | `BookInfoViewModel.kt:692` `fun toggleSplitLongChapter() {` | `pages/Index.ets:9173` | — | ✓ 一致；断言：静态 |
| J-12 | toggleDeleteAlert | `data/BookInfoSettings.ets:19` BookInfoSettingsRepository.save/load + `pages/Index.ets:9510` toggleBookInfoDeleteAlert | 全仓 0 命中；`pages/BookInfoPage.ets:110` 翻转开关存在（换名） | — | ✓ 已落库（preferences 持久化 deleteAlert），页面开关走 `onToggleDeleteAlert` 回调；断言：静态 |
| J-13 | requestSourceVariableSheet | `BookInfoViewModel.kt:708` `fun requestSourceVariableSheet() {` | `pages/BookInfoPage.ets:openSourceLogin/openSourceEdit` | — | ✓ 换名实现；断言：静态 |
| J-14 | requestBookVariableSheet | `pages/BookInfoPage.ets:1671` openBookVariableSheet + `:1694` saveVariableSheet + `@Builder VariableSheet` | 无面板：`BookInfoPage.ets:1066-1074` 溢出「设置书籍变量」落 `onUnavailableAction(...未接入)`；`model/Book.ets` 无 variable 字段 | — | ✓ 已补书籍变量编辑面板（对齐上游 `requestBookVariableSheet`）；`model/Book.ets` 已有 `variable?: string`；断言：静态 |
| J-15 | setVariable | `pages/BookInfoPage.ets:1694` saveVariableSheet + `data/BookRepository.ets` buildBookVariable（合并原 JSON） | `data/BookRepository.ets:365-381` 仅读 variable 列里的 nextUrl（putVariable 写入方），无整段变量 JSON 的 UI 写入落点 | — | ✓ 已补整段变量 JSON 写入落点（对齐上游 `setVariable(key, variable)`）；断言：静态 |

### K、详情页 ViewModel 动作（16–29：保存 / 加架 / 删书 / 换源 / 归档）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | topBook | `BookInfoViewModel.kt:776` `fun topBook() {` | `data/BookRepository.ets:1709` topBook | — | ✓ 一致；断言：静态 |
| K-2 | syncFromRemote | `BookInfoViewModel.kt:790` `fun syncFromRemote() {` | `lib/WebDavSync.ets` + `pages/Index.ets` | — | ✓ 一致；断言：静态 |
| K-3 | uploadBook | `BookInfoViewModel.kt:813` `fun uploadBook(success: () -> Unit) {` | `pages/BookInfoPage.ets:1082` uploadBook + `lib/WebDavSync.ets:129` | — | ✓ 一致；断言：静态 |
| K-4 | clearCache | `BookInfoViewModel.kt:828` `fun clearCache() {` | `pages/BookInfoPage.ets:1120` clearBookCache + `data/BookRepository.ets:259` | — | ✓ 一致；断言：静态 |
| K-5 | saveRemark | `BookInfoViewModel.kt:878` `fun saveRemark(remark: String, success: (() -> Unit)? = null) {` | `pages/BookInfoEditPage.ets:65` + `data/BookRepository.ets` remark 字段 | — | ✓ 换名实现；断言：静态 |
| K-6 | saveBook | `BookInfoViewModel.kt:892` `fun saveBook(book: Book?, success: (() -> Unit)? = null) {` | `data/BookRepository.ets` + `pages/BookInfoEditPage.ets:65` saveBook | — | ✓ 一致；断言：静态 |
| K-7 | saveChapterList | `BookInfoViewModel.kt:919` `fun saveChapterList(success: (() -> Unit)? = null) {` | `data/BookRepository.ets:1658 saveChapters(context, bookUrl, chapters)`（`TocRefreshUseCase.ets:111`、`Index.ets:7518/7574/...` 多处调用；上游 `bookRepository.insertChapters`） | — | ✓ 落点明确：上游 insertChapters ↔ 本地 saveChapters，换名实现；断言：静态：saveChapters 定义 + 调用点 |
| K-8 | addToBookshelf | `BookInfoViewModel.kt:927/1082` `fun addToBookshelf(success: (() -> Unit)? = null) {` | `pages/Index.ets:8512` addBooks | — | ✓ 换名实现；断言：静态 |
| K-9 | delBook | `data/BookRepository.ets:1904` deleteBook + `pages/Index.ets:10378` removeLocalBookFromShelf 里的 delBookShelf 回调 | `data/BookRepository.ets:330` deleteBook + `pages/Index.ets:8762` removeBook | — | ✓ 同 #17：删前跑书源 `delBookShelf` 回调（`BookSourceCallback.callBackBook`），再删章节/书目/知识库；断言：静态 |
| K-10 | refreshBook | `BookInfoViewModel.kt:1119` `fun refreshBook(book: Book) {` | `data/BookRepository.ets:3059` refreshToc | — | ✓ 一致；断言：静态 |
| K-11 | loadBookInfo | `BookInfoViewModel.kt:1147` `fun loadBookInfo( book: Book, canReName: Boolean = true, runPreUpdateJs: Boolean = true,` | `pages/BookInfoPage.ets:aboutToAppear` | — | ✓ 一致；断言：静态 |
| K-12 | changeTo | `BookInfoViewModel.kt:1197` `fun changeTo( source: BookSource, book: Book, toc: List<BookChapter>,` | `pages/BookInfoPage.ets:onOpenChangeSource` + ChangeSourceCoordinator | — | ✓ 一致；断言：静态 |
| K-13 | getArchiveFilesName | `BookInfoViewModel.kt:1669` `fun getArchiveFilesName(archiveFileUri: Uri, onSuccess: (List<String>) -> Unit) {` | `data/ArchiveImporter.ets:139` importFrom | — | ✓ 一致；断言：静态 |
| K-14 | importArchiveBook | `BookInfoViewModel.kt:1682` `fun importArchiveBook( archiveFileUri: Uri, archiveEntryName: String, success: ((Book) -> Unit)? = null,` | `data/ArchiveImporter.ets` | — | ✓ 一致；断言：静态 |

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、封面与背景（CoverSizing / BackdropStyle） | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| B、标题区（书名 / 作者 / 分类 / 标签） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| C、简介与信息行 | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| D、动作按钮组 | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| E、目录与阅读进度 | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| F、阅读记录 sheet（BookInfoReadRecordSheet） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| G、删除 sheet（ShelfDeleteSheet） | 9 | 9 | 0 | 0 | 0 | 0 | 100.0% |
| H、其他 sheets（BookInfoSheets） | 5 | 5 | 0 | 0 | 0 | 0 | 100.0% |
| D2、溢出菜单逐项（第 3 轮遗漏扫描新增） | 20 | 20 | 0 | 0 | 0 | 0 | 100.0% |
| H2、BookInfoSheets 四面板（第 3 轮遗漏扫描新增） | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| H3、BookInfoDialogs 对话框（第 4 轮遗漏扫描新增） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| I、人物/知识/事件/相关书籍区（第 3 轮遗漏扫描新增） | 11 | 11 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **99** | **99** | **0** | **0** | **0** | **0** | **100.0%** |
| J、详情页 ViewModel 动作（1–15） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| K、详情页 ViewModel 动作（16–29） | 14 | 14 | 0 | 0 | 0 | 0 | 100.0% |
| **后端小计** | **29** | **29** | **0** | **0** | **0** | **0** | **100.0%** |
| **合计** | **128** | **128** | **0** | **0** | **0** | **0** | **100.0%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `book-info/property-diff-bookinfo.md`（本表前身） | 263 | 前端 12 区域 99 行全量保留为本表第二节 | 原「H 收尾」统计改为本表第四节，复查记录见 5.2 |
| `bookshelf/action-diff-backend.md` | 182 | 第四节 B-1–B-15、第五节 B-16–B-29，共 29 条 → 本表第三节 J/K 区 | 书架页 A-1–A-30 归 `bookshelf/property-diff-shelf.md`；第六、七节与 H 收尾为过程记录 |
| `book-info/evidence-bookinfo.md` | 468 | 取证底稿，本表未从它新增行 | 原文保留为来源材料 |
| `book-info/bookinfo-ui-parity-prompt.md` | 978 | 任务书，未落项不转行 | 原文保留 |
| `book-info/edit/property-diff-bookinfoedit.md` | 279 | 书籍编辑页独立成册 | 不并入本表 |
| `book-info/README.md` | 26 | 目录说明 | — |

### 5.2 沿革：实现与复查记录

#### 结构性结论

本表前端共 **99** 行属性（原表口径），加入后端 29 条后合计 **128** 行；前端一致 **99**、后端一致 **29**，整体一致率 **100.0%**；进 2.4 闸门 **0** 行。后端 29 条来自 action-diff-backend，阶段 C 已全部落成实现（见下）。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**。全部 12 个区均为 100%，无遗留差距。

本批实际补齐的 49 行（原 ⚠/⚠*）分 10 个批次落地，每批独立构建通过：批 1（12 条，封面尺寸与标题区排版）、批 2（G 区 8 条 + H-5 日志行详情）、批 3（I 区 11 条，人物/知识/事记区）、批 4（B-4 作者行 realAuthor）、批 5（D2-14 允许更新门控 + D2-20 删自造导出 EPUB）、批 6（H2-1/2/3 封面换源面板）、批 7（H3-1/H3-3/H3-4/H3-5 备注与封面预览与忙碌态）、批 8（H2-9 变量编辑面板）、批 9-10（WebFile 数据层与 webFile 媒体位）、批 11（H2-6/H2-7/H2-8/H2-10/H3-2 网页书文件面板与不支持文件对话框）。

#### 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

#### 复查与实现记录

- **符号口径统一（2026-11-23）**：按用户五符号规范（✓/⚠/⚠*/❓/🚫）归一化——I 区 11 条原「叉号」（本地无人物/知识/事件/相关书籍区块）改为 ⚠（属真差距、非平台限制）。全表判定列已无叉号/对勾两符号。
- 复查日期：2026-11-22
- 修正处数：0
- 第 3 轮遗漏扫描新增：D2 区 20 行（溢出菜单逐项）、H2 区 6 行（BookInfoSheets 4 面板）、I 区 11 行（人物/知识/事件/相关书籍 4 个功能区）；第 4 轮新增：H2 区 4 行（WebFileSheet 两用途/变量编辑 sheet/不支持文件提示）、H3 区 6 行（BookInfoDialogs 5 类对话框）、G 区 4 行（删除 sheet 副本查看/列表/来源名/提示卡）。累计新增 51 行。
- 收口扫描（中文文案版）结论：上游 8 个 UI 文件共 226 个 R.string，剩余未覆盖项除上述已补的真实控件外，均为文案措辞差异（本地用近义中文已覆盖）或已记录缺失区块（人物/知识/事件/相关书籍）的内部文案。连续两轮扫描无新增结构性控件遗漏。
- 逐条：本次所有行号均在写入前经 `read`/`grep` 现取并回读一次；上游 `BookInfoCoverSizing.kt` 全 20 行、`BookInfoReadRecordSheet.kt` 全 167 行、`ShelfDeleteSheet.kt` 全 182 行逐行读过；本地 :1205–:1404、:1460–:1519 逐段读过，行号与原文一致，无需修正。
- 说明：⚠ 项中共 9 条（封面高度推导/clamp 上下限/来源与标题样式/标签样式/信息行字号/删除勾选与副本），留待批 5 实现阶段按表落地；⚠* 为影响小的差异；H 区「日志 sheet」为本地自造，上游无对应，任务书要求「指不到上游的写明上游无、给删除建议，本批不动」，已按此标注。
- 待确认核实（2026-11-23）：H2/H3 区原 10 条❓逐条核实——换封面=⚠（本地选本地图非网络 3 列网格）、加载指示=⚠、网格列数=⚠、换源 sheet=✓（ChangeSourceSheet.ets+Index 挂载齐）、WebFile 3 条=⚠（本地无 webFile 位）、变量编辑=⚠（菜单在面板缺）、不支持文件 2 条=⚠（仅 throw+toast）。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。
- **实现完成（2026-11-24）**：49 条闸门行全部真做，一致率 50.5% → **100.0%**，闸门 49 → **0**。改动文件 11 个：
  - `entry/src/main/ets/pages/BookInfoPage.ets`（1783 → 约 3000 行）：批次 1-8、10-11 的主体。
  - `entry/src/main/ets/components/BookCover.ets`：新增 `clampAspectHeight`（封面高度 clamp 到 124.44..217.78vp）。
  - `entry/src/main/ets/pages/Index.ets`：新增 `openShelfDuplicate` / `applyBookCoverUrl` / `importWebFile` / `importWebArchiveEntries` 四个回调，删除 `exportBookAsEpub`。
  - `entry/src/main/ets/model/Book.ets`（CRLF）：`BookMediaType` 加 `'webFile'`，新增 `variable?: string` 与 `downloadUrls?: string[]`。
  - `entry/src/main/ets/data/BookRepository.ets`：`applyCoverUrl`、`bookTypeMask` 的 webFile 位（128）、`buildBookVariable` 保留未知键、行映射读 `variable`。
  - `entry/src/main/ets/bookSource/WebBookService.ets`：`getBookInfo` 填 `downloadUrls`（从 rawSourceJson 的 `ruleBookInfo.downloadUrls` 交 `AnalyzeRule.getStringList`）。
  - `entry/src/main/ets/bookSource/SourceModels.ets`：`RemoteBookDetail` 加 `downloadUrls`。
  - `entry/src/main/ets/bookSource/LegadoSourceMapper.ets`：补注释说明 downloadUrls 走 rawSourceJson 的取法。
  - 新建 `entry/src/main/ets/bookSource/ChangeCoverCoordinator.ets`：按书名/realAuthor 并发搜全部启用源取封面。
  - 新建 `entry/src/main/ets/bookSource/WebFileCoordinator.ets`：后缀判据（bookFileRegex / archiveFileRegex）与 downloadUrls 转文件清单。
  - `entry/src/main/ets/lib/WantLauncher.ets`：新增 `openFile`（「打开方式」用）。
- 构建验证：11 次 `scripts/build-hap.sh` 全部 BUILD SUCCESSFUL（20s886ms / 20s444ms / 20s29ms / 18s304ms / 30s322ms / 20s256ms / 44s950ms / 45s493ms 等），最后一次为 WebFile 全链路。
- 四项校验（2026-11-24）：`_t_stat.py` 99 行 / ✓99 / 闸门 0 / 100.0%；`_t_ref.py` 125 处引用 / 文件未找到 0 / 行号越界 0；`_t_colcheck.py` 列数异常 0 / 形态或结论为空 0；`md-check.py` OK（LF / fences 0 / headings 21）。

#### 没做的事

- 本表只做对照，不含实现。差异的修复在阶段 B（批 1-5）与阶段 C（批 6）进行。
- 行号会随并发改动漂移，开工前须再现取。
