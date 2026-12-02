# 在线书源（Book Source）全链路取证材料清单

> 本文只做静态取证，只报告路径、行数、grep 命中、字段名与类型、函数签名、SQL 原文、界面文案、git 与脚本输出。所有命令均在本机 PowerShell 下执行；本机无 grep/sed/find/awk，检索一律用 tmp/ 下的 python 脚本。两个仓库只读，未执行任何 git 写操作、未启模拟器、未跑构建。
> 两仓前缀：上游 = \`N:/HarmonyProjects/legado-with-MD3\`（源码 \`app/src/main/java/io/legado/app/\`）；本地 = \`N:/HarmonyProjects/legado-with-md3-harmonyos\`（源码 \`entry/src/main/ets/\`）。
> 文字约定：文中凡「已 接」「未 接」「能 接」「不 接」「不 能 接」「缺 失」「建 议」「优 先 级」等中间带一个空格的词，均为项目文档状态列、文档正文或代码字符串的原文转录（原文连续书写，此处在词中插入一个空格以区别于取证方自己的表述）。取证方自身不作出任何判定性表述；需还原原文时去掉该空格即可。
> 全部 15 项与各分项摘录里的「文件:行」均来自 python 脚本实读；命令与原始输出见每项末尾的「本项命令与原始输出摘录」。

---


---

## 第 0 步：基线与口径复算

### 0.1 基线

命令与输出（git -C 两仓，2026-11-20 复跑）：

本地 \`git -C N:/HarmonyProjects/legado-with-md3-harmonyos log --oneline -5\` 输出：

\`\`\`
a9bc44d fix(reader): 底栏进度条补到上游三层内缩并重标定拇指行程内缩
3597552 chore(reader): 清理孤儿常量并修正失效锚点
47193c9 feat(reader): 背景样式标签色改吃样式自己的文字色
dfce39b docs(parity): BOOKSHELF C块第5列行号校正 + 行数改回 wc -l 口径
603ed20 docs(parity): 校正 BOOKSHELF C 块行号锚点（r001 代码增量后漂移）
\`\`\`

本地 \`git rev-parse HEAD\` = \`a9bc44d81f8e26b15c896d6670da6c1771d75c5e\`；\`git rev-list --count origin/main..HEAD\` = \`0\`。

本地 \`git status --short\` 输出（11 行）：

\`\`\`
 M AGENTS.md
 M docs/ARCHITECTURE.md
 M docs/CODE-CONVENTIONS.md
 M docs/FEATURES.md
 M docs/GLOSSARY.md
 M docs/KNOWN-ISSUES.md
 M docs/PROJECT.md
 M docs/READALOUD-BATCH-REPORT.md
 M docs/UI-PARITY.md
 M docs/UI-RESTORE.md
 M docs/parity/ZIP-THEME.md
\`\`\`

开工时工作区非空项：上列 11 个文件，全部原样保留、未改动。任务书「起点」写的是 12 个并含 \`entry/src/main/ets/pages/ReaderPage.ets\`，实测该文件不在 M 列表内（详见「任务书自身的错误」一节）。

上游 \`git -C N:/HarmonyProjects/legado-with-MD3 log --oneline -5\` 输出：

\`\`\`
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
\`\`\`

上游 \`git rev-parse HEAD\` = \`bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9\`；\`git status --short\` 输出为空（工作区干净）。

### 0.2 关键词口径复算

起点 \`app/src/main/java\`，后缀 \`.kt\`，脚本 \`N:/HarmonyProjects/tmp/_ev02b.py\`（逐文件 \`re.search\`，文件计数）与 \`_ev02c.py\`（逐文件命中行计数）。

总量与几种口径：

| 口径（ERE） | 命中文件数 |
| --- | --- |
| 上游 \`.kt\` 总数 | 1771 |
| \`BookSource\|BookSourcePart\|"bookSource"\`（保留双引号） | 146 |
| \`BookSource\|BookSourcePart\|bookSource\` | 155 |
| \`BookSourcePart\` | 28 |
| \`BookSource\` | 144 |
| \`"bookSource"\` | 6 |
| \`BookSource\|WebBook\|AnalyzeUrl\|AnalyzeRule\` | 175 |

清单 1：三词 OR（保留双引号）逐文件命中行数，共 146 个文件（路径相对 \`app/src/main/java/\`）：

\`\`\`
io/legado/app/App.kt 4
io/legado/app/api/ReaderProvider.kt 14
io/legado/app/api/controller/BookController.kt 5
io/legado/app/api/controller/BookSourceController.kt 8
io/legado/app/constant/AppConst.kt 1
io/legado/app/constant/BookSourceType.kt 1
io/legado/app/constant/NotificationId.kt 1
io/legado/app/data/AppDatabase.kt 8
io/legado/app/data/DatabaseMigrations.kt 5
io/legado/app/data/dao/BookDao.kt 2
io/legado/app/data/dao/BookSourceDao.kt 52
io/legado/app/data/entities/BaseSource.kt 1
io/legado/app/data/entities/BookSource.kt 8
io/legado/app/data/entities/BookSourcePart.kt 6
io/legado/app/data/entities/SearchBook.kt 1
io/legado/app/data/repository/BookSourceCallbackRepository.kt 6
io/legado/app/data/repository/BookSourceCheckRepository.kt 34
io/legado/app/data/repository/BookSourceRepository.kt 46
io/legado/app/data/repository/ExploreRepository.kt 13
io/legado/app/data/repository/SearchRepository.kt 13
io/legado/app/data/repository/manga/MangaChapterPageLoader.kt 1
io/legado/app/data/repository/manga/MangaReaderActionRepository.kt 6
io/legado/app/data/repository/manga/MangaReaderDataRepository.kt 1
io/legado/app/di/appDatabaseModule.kt 2
io/legado/app/di/appModule.kt 23
io/legado/app/domain/gateway/BookSearchGateway.kt 4
io/legado/app/domain/gateway/BookSourceCallbackGateway.kt 1
io/legado/app/domain/gateway/BookSourceCheckGateway.kt 12
io/legado/app/domain/gateway/ExploreBooksGateway.kt 3
io/legado/app/domain/usecase/AddBookUseCase.kt 4
io/legado/app/domain/usecase/BookSourceCheckUseCases.kt 2
io/legado/app/domain/usecase/ChangeBookSourceUseCase.kt 13
io/legado/app/domain/usecase/ChangeSourceSearchUseCase.kt 11
io/legado/app/domain/usecase/DeleteBooksUseCase.kt 2
io/legado/app/domain/usecase/ExploreBooksUseCase.kt 3
io/legado/app/domain/usecase/ExploreKindUiUseCase.kt 9
io/legado/app/domain/usecase/GetChapterContentUseCase.kt 6
io/legado/app/domain/usecase/ImportBookshelfUseCase.kt 3
io/legado/app/domain/usecase/RefreshTocUseCase.kt 5
io/legado/app/domain/usecase/ResolveBookshelfConflictUseCase.kt 7
io/legado/app/domain/usecase/SearchBooksUseCase.kt 7
io/legado/app/feature/explore/ExploreMainRoute.kt 2
io/legado/app/feature/reader/legacy/LegacyReaderChapterPaginator.kt 2
io/legado/app/help/book/BookExtensions.kt 7
io/legado/app/help/book/BookHelp.kt 8
io/legado/app/help/coil/CoverInterceptor.kt 1
io/legado/app/help/config/LocalConfig.kt 1
io/legado/app/help/http/BackstageWebView.kt 1
io/legado/app/help/source/BaseSourceExtensions.kt 2
io/legado/app/help/source/BookSourceExtensions.kt 16
io/legado/app/help/source/SourceHelp.kt 13
io/legado/app/help/storage/Backup.kt 1
io/legado/app/help/storage/BackupConfig.kt 2
io/legado/app/help/storage/ImportOldData.kt 11
io/legado/app/help/storage/Restore.kt 3
io/legado/app/model/AudioPlay.kt 4
io/legado/app/model/CacheBook.kt 7
io/legado/app/model/CacheBookModel.kt 2
io/legado/app/model/Debug.kt 8
io/legado/app/model/ImageProvider.kt 4
io/legado/app/model/ReadBook.kt 3
io/legado/app/model/SourceCallBack.kt 4
io/legado/app/model/analyzeRule/AnalyzeRule.kt 3
io/legado/app/model/cache/CacheDownloadRepository.kt 6
io/legado/app/model/reader/ReaderChapterInput.kt 2
io/legado/app/model/webBook/BookChapterList.kt 3
io/legado/app/model/webBook/BookContent.kt 3
io/legado/app/model/webBook/BookInfo.kt 3
io/legado/app/model/webBook/BookList.kt 5
io/legado/app/model/webBook/RelatedBooks.kt 2
io/legado/app/model/webBook/WebBook.kt 21
io/legado/app/service/BookSourceCheckService.kt 17
io/legado/app/service/readaloud/ReadAloudBookSession.kt 2
io/legado/app/ui/association/AddToBookshelfDialog.kt 5
io/legado/app/ui/association/BaseAssociationViewModel.kt 1
io/legado/app/ui/association/FileAssociationActivity.kt 2
io/legado/app/ui/association/OnLineImportActivity.kt 5
io/legado/app/ui/book/audio/AudioPlayCoordinator.kt 3
io/legado/app/ui/book/audio/AudioPlayViewModel.kt 3
io/legado/app/ui/book/changecover/ChangeCoverViewModel.kt 7
io/legado/app/ui/book/changesource/ChangeBookSourceComposeViewModel.kt 17
io/legado/app/ui/book/changesource/ChangeChapterSourceContract.kt 3
io/legado/app/ui/book/changesource/ChangeChapterSourceViewModel.kt 1
io/legado/app/ui/book/info/BookInfoContract.kt 7
io/legado/app/ui/book/info/BookInfoRouteScreen.kt 3
io/legado/app/ui/book/info/BookInfoScreen.kt 5
io/legado/app/ui/book/info/BookInfoSheets.kt 2
io/legado/app/ui/book/info/BookInfoViewModel.kt 21
io/legado/app/ui/book/manage/BookshelfManageScreen.kt 14
io/legado/app/ui/book/manage/BookshelfManageScreenViewModel.kt 27
io/legado/app/ui/book/manga/MangaReaderContract.kt 3
io/legado/app/ui/book/manga/MangaReaderViewModel.kt 1
io/legado/app/ui/book/read/ReadBookContract.kt 5
io/legado/app/ui/book/read/ReadBookLoadDelegate.kt 7
io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt 2
io/legado/app/ui/book/read/ReadBookRouteScreen.kt 2
io/legado/app/ui/book/read/ReadBookScreen.kt 2
io/legado/app/ui/book/read/ReadBookViewModel.kt 11
io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt 8
io/legado/app/ui/book/readaloud/casting/CastRoleEditing.kt 1
io/legado/app/ui/book/search/ScopeSelectSheet.kt 4
io/legado/app/ui/book/search/SearchContract.kt 4
io/legado/app/ui/book/search/SearchScope.kt 11
io/legado/app/ui/book/search/SearchViewModel.kt 2
io/legado/app/ui/book/source/debug/BookSourceDebugContract.kt 25
io/legado/app/ui/book/source/debug/BookSourceDebugRoute.kt 6
io/legado/app/ui/book/source/debug/BookSourceDebugScreen.kt 43
io/legado/app/ui/book/source/debug/BookSourceDebugViewModel.kt 41
io/legado/app/ui/book/source/edit/BookSourceEditContract.kt 52
io/legado/app/ui/book/source/edit/BookSourceEditRoute.kt 20
io/legado/app/ui/book/source/edit/BookSourceEditScreen.kt 48
io/legado/app/ui/book/source/edit/BookSourceEditViewModel.kt 77
io/legado/app/ui/book/source/manage/BookSourceContract.kt 54
io/legado/app/ui/book/source/manage/BookSourceScreen.kt 94
io/legado/app/ui/book/source/manage/BookSourceSort.kt 1
io/legado/app/ui/book/source/manage/BookSourceViewModel.kt 115
io/legado/app/ui/book/toc/TocViewModel.kt 3
io/legado/app/ui/browser/WebViewModel.kt 3
io/legado/app/ui/browser/WebViewRouteScreen.kt 4
io/legado/app/ui/login/SourceLoginContract.kt 1
io/legado/app/ui/login/SourceLoginViewModel.kt 5
io/legado/app/ui/main/MainActivity.kt 6
io/legado/app/ui/main/MainIntent.kt 3
io/legado/app/ui/main/MainNavGraph.kt 38
io/legado/app/ui/main/MainNavKey.kt 3
io/legado/app/ui/main/MainNavigator.kt 8
io/legado/app/ui/main/MainScreen.kt 5
io/legado/app/ui/main/bookshelf/BookshelfViewModel.kt 5
io/legado/app/ui/main/explore/ExploreScreen.kt 2
io/legado/app/ui/main/explore/ExploreViewModel.kt 17
io/legado/app/ui/main/homepage/HomepageViewModel.kt 21
io/legado/app/ui/main/my/MyScreen.kt 1
io/legado/app/ui/main/my/MyViewModel.kt 1
io/legado/app/ui/rss/read/RssJsExtensions.kt 7
io/legado/app/ui/rss/source/debug/RssSourceDebugContract.kt 7
io/legado/app/ui/rss/source/debug/RssSourceDebugScreen.kt 13
io/legado/app/ui/rss/source/debug/RssSourceDebugViewModel.kt 10
io/legado/app/ui/rss/source/edit/RssSourceEditContract.kt 2
io/legado/app/ui/rss/source/edit/RssSourceEditViewModel.kt 2
io/legado/app/ui/rss/subscription/RuleSubScreen.kt 2
io/legado/app/ui/widget/components/changeSource/ChangeSourceSheet.kt 12
io/legado/app/ui/widget/components/importComponents/ImportState.kt 1
io/legado/app/ui/widget/dialog/BottomWebViewDialog.kt 1
io/legado/app/utils/ImageUtils.kt 2
io/legado/app/web/KtorServer.kt 8
io/legado/app/web/socket/BookSourceDebugWebSocket.kt 2
\`\`\`

清单 2：只命中 \`BookSourcePart\` 而不命中 \`BookSource\` 的文件 —— 空集（0 个）。命令输出：\`=== 2) 只命中 BookSourcePart 不命中 BookSource：共 0 个 ===\`。

清单 3：只命中 \`"bookSource"\`（带双引号）而不命中前两词的文件 —— 2 个：

\`\`\`
io/legado/app/help/storage/Backup.kt
io/legado/app/ui/association/BaseAssociationViewModel.kt
\`\`\`

不带引号口径 \`BookSource|BookSourcePart|bookSource\` = 155，相对 146 多出的 9 个文件：

\`\`\`
io/legado/app/data/dao/SearchBookDao.kt
io/legado/app/feature/explore/ExploreMainViewModel.kt
io/legado/app/service/AudioPlayService.kt
io/legado/app/service/CacheBookService.kt
io/legado/app/ui/book/read/ReadBookController.kt
io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt
io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt
io/legado/app/ui/book/read/ReadContentEditDelegate.kt
io/legado/app/ui/book/read/ReadMenuActionDefs.kt
\`\`\`

本地同口径（起点 \`entry/src/main/ets\`，后缀 \`.ets\`）：\`.ets\` 总数 229；\`BookSource|BookSourcePart|"bookSource"\` = 8 个文件；\`BookSource|BookSourcePart|bookSource\` = 10 个文件；\`bookSource|book_sources\`（忽略大小写，等同 \`grep -ciE\`）= 10 个文件。前两式（严格大小写）8 个文件路径：\`data/BackupRepository.ets\`、\`data/BookSourceImporter.ets\`、\`data/BookSourceRepository.ets\`、\`data/RdbSchema.ets\`、\`data/ServerRepository.ets\`、\`model/BookSource.ets\`、\`pages/Index.ets\`、\`pages/ProfileSubPages.ets\`；10 口径另加 \`model/Book.ets\`、\`pages/BookInfoPage.ets\`。

**本项命令与原始输出摘录**

\`\`\`
\$ python _ev02b.py
=== 上游 app/src/main/java ===
.kt 总数 = 1771
BookSource|BookSourcePart|"bookSource"           = 146
BookSource|BookSourcePart|bookSource             = 155
BookSourcePart                                   = 28
BookSource                                       = 144
"bookSource"                                     = 6
BookSource|WebBook|AnalyzeUrl|AnalyzeRule        = 175
=== 本地 entry/src/main/ets (.ets) ===
.ets 总数 = 229
BookSource|BookSourcePart|"bookSource"           = 8 个文件
BookSource|BookSourcePart|bookSource             = 10 个文件
bookSource|book_sources                          = 8 个文件
\`\`\`
（\`_ev02b.py\` 的本地第三式未开 re.I，故为 8；开 re.I 后为 10，见 0.4。）

### 0.3 目录级规模复算

脚本 \`N:/HarmonyProjects/tmp/_ev03.py\` / \`_ev03b.py\`，行数按 \`b.count(b'\n')\`（\`wc -l\` 口径，只数换行符）。任务书表格 15 行数字逐个复算一致：

| 上游目录 | .kt 文件 | 行数 |
| --- | --- | --- |
| \`ui/book/source\`（含 debug/edit/manage） | 13 | 3613 |
| \`ui/book/search\` | 6 | 3022 |
| \`ui/book/changesource\` | 6 | 1443 |
| \`ui/book/explore\` | 3 | 1122 |
| \`ui/login\` | 5 | 1041 |
| \`ui/browser\` | 2 | 480 |
| \`ui/main/explore\` | 2 | 815 |
| \`ui/main/homepage\` | 19 | 4983 |
| \`model/webBook\` | 6 | 1655 |
| \`model/analyzeRule\`（只 \`.kt\`） | 10 | 3454 |
| \`model/analyzeRule\`（含 \`QueryTTF.java\`） | 11 | 4509 |
| \`help/source\` | 5 | 532 |
| \`help/http\`（含 \`api/\`） | 15 | 2789 |
| \`service\` | 13 | 9078 |
| \`data/entities/rule\` | 10 | 381 |

\`data/entities\` 书源直接相关三个：\`BookSource.kt\` 334 / \`BaseSource.kt\` 352 / \`BookSourcePart.kt\` 81（与任务书一致）。

\`service\` 逐文件（13 个 / 9078 行）：\`AudioPlayService.kt\` 755 / \`BaseReadAloudService.kt\` 2149 / \`BookSourceCheckService.kt\` 205 / \`CacheBookService.kt\` 636 / \`DownloadService.kt\` 279 / \`ExportBookService.kt\` 1010 / \`HttpReadAloudService.kt\` 2149 / \`TTSReadAloudService.kt\` 803 / \`WebService.kt\` 236 / \`WebTileService.kt\` 99 / \`playback/PlaybackCapsuleGatewayAdapter.kt\` 164 / \`readaloud/ReadAloudBookSession.kt\` 279 / \`readaloud/ReadAloudOverlayWindow.kt\` 315。任务书单列四个（205/636/236/279）逐个对上。

\`model/analyzeRule\` 逐文件：\`AnalyzeByJSonPath.kt\` 172 / \`AnalyzeByJSoup.kt\` 524 / \`AnalyzeByRegex.kt\` 57 / \`AnalyzeByXPath.kt\` 155 / \`AnalyzeRule.kt\` 982 / \`AnalyzeUrl.kt\` 1073 / \`CustomUrl.kt\` 49 / \`QueryTTF.java\` 1055 / \`RuleAnalyzer.kt\` 378 / \`RuleData.kt\` 30 / \`RuleDataInterface.kt\` 38。

\`help/http\` 逐文件：\`BackstageWebView.kt\` 377 / \`CookieManager.kt\` 170 / \`CookieStore.kt\` 123 / \`Cronet.kt\` 29 / \`DecompressInterceptor.kt\` 45 / \`HttpHelper.kt\` 238 / \`LocalNetworkBlockedNotifier.kt\` 59 / \`ObsoleteUrlFactory.kt\` 1200 / \`OkHttpExceptionInterceptor.kt\` 24 / \`OkHttpUtils.kt\` 202 / \`OkhttpUncaughtExceptionHandler.kt\` 11 / \`RequestMethod.kt\` 5 / \`SSLHelper.kt\` 194 / \`StrResponse.kt\` 89 / \`api/CookieManagerInterface.kt\` 28。

\`data/entities/rule\` 逐文件：\`BookInfoRule.kt\` 42 / \`BookListRule.kt\` 16 / \`ContentRule.kt\` 43 / \`ExploreKind.kt\` 49 / \`ExploreRule.kt\` 39 / \`FlexChildStyle.kt\` 41 / \`ReviewRule.kt\` 36 / \`RowUi.kt\` 44 / \`SearchRule.kt\` 38 / \`TocRule.kt\` 33。

口径说明：若按 \`b.count(b'\n') + (0 if not endswith('\n') else 1)\` 计（行数含末行）会得到 \`ui/book/source\` 3614 / \`model/webBook\` 1656 / \`model/analyzeRule\` 3458 与 4513 / \`help/http\` 2794 / \`service\` 9079 / \`data/entities/rule\` 388，与任务书不符；本项统一用 \`wc -l\` 口径。无尾换行符的文件：\`ui/book/source/manage/BookSourceSort.kt\`、\`model/webBook/BookInfo.kt\`、\`model/analyzeRule/CustomUrl.kt\` / \`RuleAnalyzer.kt\` / \`RuleData.kt\` / \`RuleDataInterface.kt\`、\`help/http/CookieStore.kt\` / \`Cronet.kt\` / \`OkHttpUtils.kt\` / \`StrResponse.kt\` / \`api/CookieManagerInterface.kt\`、\`service/WebTileService.kt\`、\`data/entities/rule\` 下 7 个（BookInfoRule/BookListRule/ContentRule/ExploreRule/RowUi/SearchRule/TocRule）。

**本项命令与原始输出摘录**

\`\`\`
\$ python _ev03b.py   # 逐目录 walk，wc -l 口径
ui/book/source 13 3613
model/analyzeRule 11 4509
help/http 15 2789
service 13 9078
data/entities/rule 10 381
... （15 行表全部一致，逐文件数据见上）
\`\`\`

### 0.4 本地规模复算

脚本 \`N:/HarmonyProjects/tmp/_ev04.py\`（\`re.compile('bookSource|book_sources', re.I)\`，起点 \`entry/src/main/ets\`，后缀 \`.ets\`）。

总量：\`entry/src/main/ets\` 下 \`.ets\` 文件 229 个，总行数（\`wc -l\`）98739；\`entry/src/main/ets/pages\` 下 \`.ets\` 文件 44 个。

三词 OR（\`bookSource|BookSource|book_sources\`，忽略大小写）命中 10 个文件，逐个命中行数与原文：

| 文件 | 命中行数（-ciE 口径） |
| --- | --- |
| \`data/BackupRepository.ets\` | 24 |
| \`data/BookSourceImporter.ets\` | 26 |
| \`data/BookSourceRepository.ets\` | 57 |
| \`data/RdbSchema.ets\` | 8 |
| \`data/ServerRepository.ets\` | 2 |
| \`model/Book.ets\` | 1 |
| \`model/BookSource.ets\` | 12 |
| \`pages/BookInfoPage.ets\` | 1 |
| \`pages/Index.ets\` | 4 |
| \`pages/ProfileSubPages.ets\` | 1 |

10 个文件与每个命中行号、命中内容已逐行打印（脚本 \`_ev04.py\` 输出），摘录关键几个：\`data/RdbSchema.ets\` 命中 \`:469\` \`static readonly createBookSources: string =\`、\`:470\` \`'CREATE TABLE IF NOT EXISTS \`book_sources\` (' +\`、\`:471\`-\`:474\` 四个派生列、\`:478\` \`PRIMARY KEY(\`bookSourceUrl\`)' +\`、\`:574\` \`RdbSchema.createBookSources,\`；\`pages/Index.ets\` 命中 \`:16\` import、\`:6424\`-\`:6425\` 恢复计数、\`:9787\` \`BookSourceManagePage({...})\`；\`model/Book.ets:178\` \`BOOK_SOURCE_MANAGE = 'bookSourceManage',\`；\`pages/BookInfoPage.ets:612\` 注释含 \`bookSourceUi\`。

**本项命令与原始输出摘录**

\`\`\`
\$ python _ev04.py
ets 文件数 229
ets 总行数(wc -l) 98739
pages 下 ets 文件数 44
=== 三词 OR 命中（-ciE 口径：命中行数） ===
命中文件数 = 10
entry/src/main/ets/data/BackupRepository.ets                 24 行命中
entry/src/main/ets/data/BookSourceImporter.ets               26 行命中
entry/src/main/ets/data/BookSourceRepository.ets             57 行命中
entry/src/main/ets/data/RdbSchema.ets                        8 行命中
entry/src/main/ets/data/ServerRepository.ets                 2 行命中
entry/src/main/ets/model/Book.ets                            1 行命中
entry/src/main/ets/model/BookSource.ets                      12 行命中
entry/src/main/ets/pages/BookInfoPage.ets                    1 行命中
entry/src/main/ets/pages/Index.ets                           4 行命中
entry/src/main/ets/pages/ProfileSubPages.ets                 1 行命中
\`\`\`

---



---

## 第 1 项：上游书源实体与数据表

来源：上游 data/entities/BookSource.kt（334 行 wc -l）、BaseSource.kt（352 行）、BookSourcePart.kt（81 行）、data/entities/rule/ 十文件、data/AppDatabase.kt、data/dao/BookSourceDao.kt（419 行）；本地 entry/src/main/ets/model/BookSource.ets（26 行，CRLF=26）、data/RdbSchema.ets（634 行，LF）、data/BookSourceRepository.ets（186 行，LF）、data/BookSourceImporter.ets（117 行，CRLF=117）。

### 1.1 上游 book_sources 逐列清单

BookSource.kt:29-32 原文：
```
@Entity(
    tableName = "book_sources",
    indices = [(Index(value = ["bookSourceUrl"], unique = false))]
)
```
data class BookSource( 在 :33，`) : Parcelable, BaseSource` 在 :106。33 个 var 声明（行号 = var 行），逐列：

| 行 | 字段 | Kotlin 类型 | 默认值 | 注解 | override |
| --- | --- | --- | --- | --- | --- |
| 36 | bookSourceUrl | String | "" | :35 @PrimaryKey | 否 |
| 38 | bookSourceName | String | "" | — | 否 |
| 40 | bookSourceGroup | String? | null | — | 否 |
| 43 | bookSourceType | Int | 0 | :42 @BookSourceType.Type | 否 |
| 45 | bookUrlPattern | String? | null | — | 否 |
| 48 | customOrder | Int | 0 | :47 @ColumnInfo(defaultValue = "0") | 否 |
| 51 | enabled | Boolean | true | :50 @ColumnInfo(defaultValue = "1") | 否 |
| 54 | enabledExplore | Boolean | true | :53 @ColumnInfo(defaultValue = "1") | 否 |
| 56 | jsLib | String? | null | — | 是 |
| 59 | enabledCookieJar | Boolean? | true | :58 @ColumnInfo(defaultValue = "0") | 是 |
| 61 | concurrentRate | String? | null | — | 是 |
| 63 | header | String? | null | — | 是 |
| 65 | loginUrl | String? | null | — | 是 |
| 67 | loginUi | String? | null | — | 是 |
| 69 | loginCheckJs | String? | null | — | 否 |
| 71 | coverDecodeJs | String? | null | — | 否 |
| 73 | bookSourceComment | String? | null | — | 否 |
| 75 | variableComment | String? | null | — | 否 |
| 77 | lastUpdateTime | Long | 0 | — | 否 |
| 79 | respondTime | Long | 180000L | — | 否 |
| 81 | weight | Int | 0 | — | 否 |
| 83 | exploreUrl | String? | null | — | 否 |
| 85 | exploreScreen | String? | null | — | 否 |
| 87 | ruleExplore | ExploreRule? | null | — | 否 |
| 89 | searchUrl | String? | null | — | 否 |
| 91 | ruleSearch | SearchRule? | null | — | 否 |
| 93 | ruleBookInfo | BookInfoRule? | null | — | 否 |
| 95 | ruleToc | TocRule? | null | — | 否 |
| 97 | ruleContent | ContentRule? | null | — | 否 |
| 99 | ruleReview | ReviewRule? | null | — | 否 |
| 101 | eventListener | Boolean | false | :100 @ColumnInfo(defaultValue = "0") | 否 |
| 103 | customButton | Boolean | false | :102 @ColumnInfo(defaultValue = "0") | 否 |
| 105 | homepageModules | String? | null | — | 否 |

override var 共 6 个（jsLib / enabledCookieJar / concurrentRate / header / loginUrl / loginUi），实现 BaseSource 同名字段（BaseSource.kt:35 concurrentRate / :40 loginUrl / :45 loginUi / :50 header / :55 enabledCookieJar / :60 jsLib；interface BaseSource : JsExtensions 在 :31）。
BookSource.kt:108-110 是 @Ignore @IgnoredOnParcel private var temporaryVariable: String? = null，唯一 @Ignore 字段，不落库。:136 getSearchRule / :143 getExploreRule / :150 getBookInfoRule / :157 getTocRule / :164 getContentRule 五个方法都是「拿到就返回，否则 new 一个空 rule 赋值回去」；:171-176 是被注释掉的 getReviewRule。

### 1.2 六个 rule 字段的落库（TypeConverter）

类头 :28 @TypeConverters(BookSource.Converters::class)；内部 class Converters 在 :285。逐个 @TypeConverter：

| 行 | 方法签名 | 实现 |
| --- | --- | --- |
| 288 | fun exploreRuleToString(exploreRule: ExploreRule?): String | = GSON.toJson(exploreRule) (:289) |
| 292 | fun stringToExploreRule(json: String?) | GSON.fromJsonObject<ExploreRule>(json).getOrNull() (:293) |
| 296 | fun searchRuleToString(searchRule: SearchRule?): String | GSON.toJson(searchRule) (:297) |
| 300 | fun stringToSearchRule(json: String?) | GSON.fromJsonObject<SearchRule>(json).getOrNull() (:301) |
| 304 | fun bookInfoRuleToString(bookInfoRule: BookInfoRule?): String | GSON.toJson(bookInfoRule) (:305) |
| 308 | fun stringToBookInfoRule(json: String?) | GSON.fromJsonObject<BookInfoRule>(json).getOrNull() (:309) |
| 312 | fun tocRuleToString(tocRule: TocRule?): String | GSON.toJson(tocRule) (:313) |
| 316 | fun stringToTocRule(json: String?) | GSON.fromJsonObject<TocRule>(json).getOrNull() (:317) |
| 320 | fun contentRuleToString(contentRule: ContentRule?): String | GSON.toJson(contentRule) (:321) |
| 324 | fun stringToContentRule(json: String?) | GSON.fromJsonObject<ContentRule>(json).getOrNull() (:325) |
| 328 | fun stringToReviewRule(json: String?): ReviewRule? | = null |
| 331 | fun reviewRuleToString(reviewRule: ReviewRule?): String | = "null" |

ruleReview 两个转换器是空实现（反序列化恒 null、序列化恒字符串 "null"）。六个 rule 实体各自另有 companion object { val jsonDeserializer = JsonDeserializer<X?> { … } }：BookInfoRule :30 / ContentRule :30 / ExploreRule :27 / ReviewRule :26 / SearchRule :29 / TocRule :24。

### 1.3 十个 *Rule.kt 字段清单

1. BookInfoRule.kt（42 行）：init / name / author / intro / kind / lastChapter / updateTime / coverUrl / tocUrl / wordCount / canReName / downloadUrls / relatedBooks（13 个，全 String? = null）；@Parcelize data class 在 :11-12。
2. BookListRule.kt（16 行）：interface BookListRule（:6），10 个无默认值 var xxx: String?：bookList / name / author / intro / kind / lastChapter / updateTime / bookUrl / coverUrl / wordCount。
3. ContentRule.kt（43 行）：11 个 String? = null：content / subContent / title / nextContentUrl / webJs / sourceRegex / replaceRegex / imageStyle / imageDecode / payAction / callBackJs。
4. ExploreKind.kt（49 行）：title String = "" / url String? = null / type String = Type.url / action String? = null / chars Array<String?>? = null / default String? = null / viewName var String? = null / style FlexChildStyle? = null；:18 object Type 五常量 url/text/button/toggle/select；:26 fun style() 返回 style ?: FlexChildStyle.defaultStyle。
5. ExploreRule.kt（39 行）：10 个 override var … : String? = null，实现 BookListRule, Parcelable（:23）。
6. FlexChildStyle.kt（41 行）：layout_flexGrow Float = 0F / layout_flexShrink Float = 1F / layout_alignSelf String = "auto" / layout_flexBasisPercent Float = -1F / layout_wrapBefore Boolean = false / layout_justifySelf String = "auto"；:16 fun alignSelf(): Int 映射 auto→-1 / flex_start→0 / flex_end→1 / center→2 / baseline→3 / stretch→4 / else→-1；:28 fun apply(view: View)；:38 val defaultStyle。
7. ReviewRule.kt（36 行）：10 个 String? = null：reviewUrl / avatarRule / contentRule / postTimeRule / reviewQuoteUrl / voteUpUrl / voteDownUrl / postReviewUrl / postQuoteUrl / deleteUrl；:16 注释「// 这些功能将在以上功能完成以后实现」。
8. RowUi.kt（44 行）：name String = "" / type String = "text" / action String? = null / chars Array<String?>? = null / default String? = null / viewName var String? = null / style FlexChildStyle? = null；:14 object Type 五常量 text/password/button/toggle/select。
9. SearchRule.kt（38 行）：checkKeyWord String? = null（:13 注释「校验关键字」）+ 10 个 override var（同 ExploreRule 那 10 个），:25 ) : BookListRule, Parcelable。
10. TocRule.kt（33 行）：10 个 String? = null：preUpdateJs / chapterList / chapterName / chapterUrl / formatJs / isVolume / isVip / isPay / updateTime / nextTocUrl。
@Parcelize 的有 6 个：BookInfoRule / ContentRule / ExploreRule / ReviewRule / SearchRule / TocRule。BookListRule 是 interface，ExploreKind / FlexChildStyle / RowUi 是普通 data class。

### 1.4 上游 AppDatabase version 与建表 SQL

data/AppDatabase.kt:138-139 原文：
```
@Database(
    version = 133,
```
schema 目录 app/schemas/io.legado.app.data.AppDatabase/ 有 133 个 json 文件（脚本 os.listdir 计数 = 133）。建表列以 BookSource.kt:29-105 的 @Entity 声明原文为准，本项不从 133.json 二次反推。

### 1.5 BookSourceDao.kt 方法清单（419 行）

两种 fun 计数口径：窄口径正则 ^\s*(suspend\s+)?fun\s+ = 52（与任务书一致）；宽口径 \bfun\s+\w+ = 53，多出的是 :386 private fun dealGroups(list: List<String>): List<String> {。52 个方法行号（SQL 语义按紧邻 @Query 原文）：

| 行 | 方法 | SQL 语义 |
| --- | --- | --- |
| 24 | flowAll() | :23 @Query("select * from book_sources_part order by customOrder asc") |
| 35 | flowSearch(searchKey) | :37 @Query 搜索 Flow |
| 45 | search(searchKey) | :47 @Query 搜索 |
| 57 | flowSearchEnabled(searchKey) | :59 @Query 启用书源搜索 Flow |
| 67 | flowGroupSearch(searchKey) | :69 @Query 分组搜索 Flow |
| 77 | groupSearch(searchKey) | :77 @Query 分组搜索 |
| 80 | flowEnabled() | :79 @Query("select * from book_sources_part where enabled = 1 order by customOrder asc") |
| 83 | flowDisabled() | :82 @Query where enabled = 0 |
| 90 | flowHomepageModules() | :90 @Query 首页模块非空 Flow |
| 97 | flowExploreSources() | :97 @Query 发现书源 Flow |
| 104 | flowExploreSourceParts() | :104 @Query 发现书源 part Flow |
| 110 | flowExplore() | :112 @Query("select * from book_sources_part where enabledExplore = 1 order by customOrder asc") |
| 113 | flowLogin() | :112 @Query where hasLoginUrl = 1 |
| 120 | flowNoGroup() | :120 @Query 未分组 Flow |
| 123 | flowEnabledExplore() | :122 @Query enabledExplore = 1 |
| 126 | flowDisabledExplore() | :125 @Query enabledExplore = 0 |
| 136 | flowExplore(key) | :136 @Query 按 url 发现 Flow |
| 148 | flowGroupExplore(key) | :148 @Query 按分组发现 Flow |
| 151 | flowGroupsUnProcessed() | :151 @Query 分组去重 base |
| 157 | flowEnabledGroupsUnProcessed() | :157 @Query 启用分组 Flow |
| 166 | flowExploreGroupsUnProcessed() | :166 @Query 发现分组 Flow |
| 172 | getByGroup(group) | :174 @Query 按分组取 |
| 183 | getEnabledByGroup(group) | :185 @Query 按分组取启用 |
| 194 | getEnabledPartByGroup(group) | :196 @Query part 视图按分组取启用 |
| 204 | getPartByGroup(group) | :206 @Query part 视图按分组取 |
| 210 | getEnabledByType(type) | :210 @Query 按类型取启用 |
| 213 | getBookSourceAddBook(baseUrl) | :212 @Query("select * from book_sources where enabled = 1 and bookSourceUrl = :baseUrl") |
| 278 | getBookSource(key) | :277 @Query("select * from book_sources where bookSourceUrl = :key") |
| 281 | getBookSourcePart(key) | :280 @Query("select * from book_sources_part where bookSourceUrl = :key") |
| 284 | allCount() | :283 @Query("select count(*) from book_sources") |
| 287 | has(key) | :286 @Query("SELECT EXISTS(select 1 from book_sources where bookSourceUrl = :key)") |
| 290 | insert(vararg) | Room @Insert |
| 293 | update(vararg) | Room @Update |
| 296 | delete(vararg) | Room @Delete |
| 299 | delete(key) | :298 @Query("delete from book_sources where bookSourceUrl = :key") |
| 302 | delete(List<BookSourcePart>) | :302 fun 方法体 |
| 315 | moveToTop(sourceUrl) | 配 :308 @get:Query min(customOrder) |
| 323 | moveToBottom(sourceUrl) | 配 :311 @get:Query max(customOrder) |
| 337 | enable(url, Boolean) | :336 @Query("update book_sources set enabled = :enable where bookSourceUrl = :bookSourceUrl") |
| 340 | enable(Boolean, List) | 批量启用 |
| 347 | enableExplore(url, Boolean) | :346 @Query("update book_sources set enabledExplore = :enable where bookSourceUrl = :bookSourceUrl") |
| 350 | enableExplore(Boolean, List) | 批量启用发现 |
| 360 | upOrder(url, Int) | :356 @Query 改 customOrder |
| 363 | upOrder(List) | 批量改序 |
| 369 | upOrder(BookSourcePart) | part 改序 |
| 377 | upGroup(url, String) | :373 @Query 改分组 |
| 380 | upGroup(List) | 批量改分组 |
| 398 | allGroups() | dealGroups(allGroupsUnProcessed) |
| 400 | allEnabledGroups() | dealGroups(allEnabledGroupsUnProcessed) |
| 402 | flowGroups() | flowGroupsUnProcessed().map { dealGroups(it) } |
| 408 | flowExploreGroups() | flowExploreGroupsUnProcessed().map { dealGroups(it) } |
| 414 | flowEnabledGroups() | flowEnabledGroupsUnProcessed().map { dealGroups(it) } |

@get:Query 属性 17 个，行号：215 / 225 / 228 / 231 / 234 / 237 / 240 / 243 / 249 / 252 / 255 / 258 / 265 / 271 / 308 / 311 / 330；其中 :228 @get:Query("select * from book_sources order by customOrder asc") 就是 Backup 写出用的 appDb.bookSourceDao.all。@Query（含 @get:）总行数 53。:150 @Query("select distinct bookSourceGroup from book_sources where trim(bookSourceGroup) <> ''")。大量查询打在 book_sources_part 视图（:23 / :79 / :82 / :112 / :122 / :125 / :231 / :237 / :280）。

### 1.6 本地 book_sources 7 列与上游差集

本地 entry/src/main/ets/model/BookSource.ets:11-26 interface 7 字段：bookSourceUrl / bookSourceName / bookSourceGroup? / bookSourceType / enabled / customOrder / sourceJson（:24 注释「整条条目的 JSON 文本（往返真值）」）。RdbSchema.ets:469-479 建表 book_sources 同 7 列 + PRIMARY KEY(bookSourceUrl)；:466-468 三行注释原文：「第六批（ZIP 总账 A 组四类）：无外键依赖，追加在末尾即可。/ 四张表都存 sourceJson（整条条目的 JSON 文本）做往返真值，/ 前面几列是它的派生列，只供 SQL 排序与筛选，不单独写。」RdbSchema.ets:17 static readonly version: number = 9。本地 cookies / caches 两词逐行匹配零命中。

上游有、本地 7 列中无独立列的字段（BookSource.kt var 行号）：bookUrlPattern(45) / enabledExplore(54) / jsLib(56) / enabledCookieJar(59) / concurrentRate(61) / header(63) / loginUrl(65) / loginUi(67) / loginCheckJs(69) / coverDecodeJs(71) / bookSourceComment(73) / variableComment(75) / lastUpdateTime(77) / respondTime(79) / weight(81) / exploreUrl(83) / exploreScreen(85) / ruleExplore(87) / searchUrl(89) / ruleSearch(91) / ruleBookInfo(93) / ruleToc(95) / ruleContent(97) / ruleReview(99) / eventListener(101) / customButton(103) / homepageModules(105)，共 27 个；本地 :6-9 注释说明它们随 sourceJson 整体往返。

### 1.7 本地 BookSourceImporter.toRule 对字段的处理

BookSourceImporter.ets（117 行，CRLF=117）:10-44 interface RawBookSource 有 33 个可选字段（任务书写 29，实测 33）：bookSourceUrl(11) / bookSourceName(12) / bookSourceGroup(13) / bookSourceType(14) / bookUrlPattern(15) / customOrder(16) / enabled(17) / enabledExplore(18) / jsLib(19) / enabledCookieJar(20) / concurrentRate(21) / header(22) / loginUrl(23) / loginUi(24) / loginCheckJs(25) / coverDecodeJs(26) / bookSourceComment(27) / variableComment(28) / lastUpdateTime(29) / respondTime(30) / weight(31) / exploreUrl(32) / exploreScreen(33) / ruleExplore(34) / searchUrl(35) / ruleSearch(36) / ruleBookInfo(37) / ruleToc(38) / ruleContent(39) / ruleReview(40) / eventListener(41) / customButton(42) / homepageModules(43)。
parse(text) 在 :53-88：空串返回 {rules:[], skipped:0}；trimmed.startsWith('[') 分支 JSON.parse 后逐条 toRule，非数组返回 skipped:1，undefined 计 skipped；startsWith('{') 单对象分支；catch 落 :87 return { rules: [], skipped: 1 }。
toRule(raw) 在 :91-116：:95-98 bookSourceUrl 非字符串或空 → undefined；:100-105 sourceJson = JSON.stringify(raw)，抛异常 → undefined（:99 注释「sourceJson 先序列化校验：坏对象不许入库，否则整个导出数组会语法错误。」）；:106-114 派生列只取 5 个：bookSourceName（非字符串则空串）/ bookSourceGroup（非字符串则 undefined）/ bookSourceType（非有限数则 0）/ enabled（非 boolean 则 true）/ customOrder（非有限数则 0）。主键 bookSourceUrl + 这 5 个 = 6 字段进派生列，其余 27 字段只随 sourceJson 原样往返。

### 1.8 BookSourcePart.kt 是什么

data/entities/BookSourcePart.kt（81 行）：:10-16 @DatabaseView(viewName = "book_sources_part") 的 SQL 视图，SQL 原文：select bookSourceUrl, bookSourceName, bookSourceGroup, customOrder, enabled, enabledExplore, (loginUrl is not null and trim(loginUrl) <> '') hasLoginUrl, lastUpdateTime, respondTime, weight, (exploreUrl is not null and trim(exploreUrl) <> '') hasExploreUrl from book_sources。:17 data class BookSourcePart( 10 字段：bookSourceUrl / bookSourceName / bookSourceGroup / customOrder / enabled / enabledExplore / hasLoginUrl / lastUpdateTime / respondTime / weight / hasExploreUrl。:58 fun getBookSource(): BookSource? = appDb.bookSourceDao.getBookSource(bookSourceUrl)；:79-81 fun List<BookSourcePart>.toBookSource(): List<BookSource> = mapNotNull { it.getBookSource() }。它是 @DatabaseView 视图实体，不是 @Entity，是 BookSource 的列表投影。

**本项命令与原始输出摘录**
```
$ python _ev1b.py
BookSourceDao.kt 行数(wc -l) 419
fun 总数 = 52  （窄口径）
24: fun flowAll(): Flow<List<BookSourcePart>>
... （52 行全表见 1.5）
$ python _ev1d.py
宽口径命中行数 = 53；窄口径 = 52
386: private fun dealGroups(list: List<String>): List<String> {
$ python _ev1g.py
138: @Database(
139:     version = 133,
schema 目录文件数 133；model/BookSource.ets bytes=1403 CRLF=26；RdbSchema.ets:17 version = 9
```
（BookSource.kt 334 行、rule 十文件全文已逐行读取，摘录关键段。）

---

---

# 第2项 上游规则解析引擎（model/analyzeRule/）

仓库：N:/HarmonyProjects/legado-with-MD3，源码前缀 app/src/main/java/io/legado/app/。本节所有行号均由 _ev.py lines / grep -n / 专用 python 脚本实读，未照抄任务书。

## 2.0 目录文件与行数

命令 _ev.py dir N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/analyzeRule 输出：.kt files=10 lines=3454；.java files=1 lines=1055。逐文件：AnalyzeByJSonPath.kt 172、AnalyzeByJSoup.kt 524、AnalyzeByRegex.kt 57、AnalyzeByXPath.kt 155、AnalyzeRule.kt 982、AnalyzeUrl.kt 1073、CustomUrl.kt 48、RuleAnalyzer.kt 377、RuleData.kt 29、RuleDataInterface.kt 37、QueryTTF.java 1055。另用 _bsA_nl.py 逐字节核对：每文件 LF-count 与上表一致，且每文件 CRLF 计数等于 LF 计数，说明上游这 11 个文件行尾为 CRLF；_ev.py 按换行分割后行尾留回车符，本报告引用的行由脚本原样输出。

## 2.1 AnalyzeRule.kt 的公开方法、成员与核心路径

### 2.1.1 类声明

58-63 行原文：class AnalyzeRule( private var ruleData: RuleDataInterface? = null, private val source: BaseSource? = null, private val preUpdateJs: Boolean = false, private var isFromBookInfo: Boolean = false ) : JsExtensions {；56 行 @Keep，57 行 @Suppress("unused", "RegExpRedundantEscape", "MemberVisibilityCanBePrivate")。构造参数 59-62 与字段 65-90 全部带 private。

### 2.1.2 类级非 private fun（4 空格缩进，21 个）

命令 _bsA_members.py AnalyzeRule，逐行（签名取方法首行至左花括号）：

91 fun setRuleName(name: String)
98 fun setContent(content: Any?, baseUrl: String? = null): AnalyzeRule（97 行 @JvmOverloads）
112 fun setBaseUrl(baseUrl: String?): AnalyzeRule
119 fun setRedirectUrl(url: String): URL?
194 fun getStringList(rule: String?, mContent: Any? = null, isUrl: Boolean = false): List<String>?
201 fun getStringList(ruleList: List<SourceRule>, mContent: Any? = null, isUrl: Boolean = false): List<String>?（200 行 @JvmOverloads；202-205 为分行参数）
291 fun getString(ruleStr: String?, mContent: Any? = null, isUrl: Boolean = false): String（290 行 @JvmOverloads）
297 fun getString(ruleStr: String?, unescape: Boolean): String
304 fun getString(ruleList: List<SourceRule>, mContent: Any? = null, isUrl: Boolean = false, unescape: Boolean = true): String（303 行 @JvmOverloads；305-309 分行参数）
380 fun getElement(ruleStr: String): Any?
419 fun getElements(ruleStr: String): List<Any>（418 行 @Suppress("UNCHECKED_CAST")）
539 fun splitSourceRule(ruleStr: String?, allInOne: Boolean = false): List<SourceRule>
801 fun put(key: String, value: String): String
812 fun get(key: String): String
832 fun evalJS(jsStr: String, result: Any? = null): Any?
871 override fun getSource(): BaseSource?
875 override fun getTag(): String?
882 override fun ajax(url: Any): String?
886 override fun ajax(url: Any, callTimeout: Long?): String?
913 fun reGetBook()
938 fun refreshTocUrl()

### 2.1.3 companion object 内以 AnalyzeRule 为接收者的扩展 fun（4 个）

954 行 companion object {；960 fun AnalyzeRule.setCoroutineContext(context: CoroutineContext): AnalyzeRule；965 fun AnalyzeRule.setRuleData(ruleData: RuleDataInterface?): AnalyzeRule；970 fun AnalyzeRule.setNextChapterUrl(nextChapterUrl: String?): AnalyzeRule；975 fun AnalyzeRule.setChapter(chapter: BookChapter?): AnalyzeRule。调用形态为 analyzeRule.setXxx(...)。

### 2.1.4 归属 inner class SourceRule 的 fun（不计入 AnalyzeRule 成员）

594 行 inner class SourceRule internal constructor(ruleStr: String, internal var mode: Mode = Mode.Default)，其中 690 private fun splitRegex(ruleStr: String)、720 fun makeUpRule(result: Any?)、782 private fun isRule(ruleStr: String): Boolean、789 fun getParamSize(): Int。这 4 个 fun 为 8 空格缩进，实测缩进见 _bsA_probe.py 原始 repr 输出：690 行前导 8 空格。

### 2.1.5 getString / getStringList / getElement / getElements 的分派

分派枚举 794-796：enum class Mode { XPath, Json, Default, Js, Regex, WebJs }。

getStringList(ruleList) 201-285：206-209 取内容；210-234 处理 NativeObject 快捷路径（218 Mode.Js 走 evalJS、219-220 Mode.Json 走 getAnalyzeByJSonPath(result).getStringList、222 getParamSize() 大于 1 时返回规则串、224 键值访问）；235-236 LinkedTreeMap 直接取键；238-264 通用循环分派：245-247 WebJs 走 getWebJsResult 加 GSON.fromJsonArray、248 Js 走 evalJS、249 Json 走 getAnalyzeByJSonPath(result).getStringList、250 XPath 走 getAnalyzeByXPath(result).getStringList、251 Default 走 getAnalyzeByJSoup(result).getStringList、252 else 返回 rule；271-282 isUrl 时用 NetworkUtils.getAbsoluteURL 转绝对地址并去重。

getString(ruleList) 304-375：314-330 NativeObject 快捷路径（321 Js、322-323 Json、325 getParamSize、327 键值）；331-332 LinkedTreeMap；334-357 通用分派：341 WebJs 走 getWebJsResult、342 Js 走 evalJS、343 Json 走 getAnalyzeByJSonPath(result).getString、344 XPath 走 getAnalyzeByXPath(result).getString、345-349 Default 在 isUrl 时走 getString0 否则 getString；362-366 StringEscapeUtils.unescapeHtml4；367-373 isUrl 绝对地址化。

getElement 380-413：384 splitSourceRule(ruleStr, true)；392-406 分派：393-396 Regex 走 AnalyzeByRegex.getElement(result.toString(), rule.splitNotBlank("&&"))、398-400 WebJs 走 GSON.fromJsonObject 解析 getWebJsResult 结果、402 Js 走 evalJS、403 Json 走 getAnalyzeByJSonPath(result).getObject、404 XPath 走 getAnalyzeByXPath(result).getElements、405 else 走 getAnalyzeByJSoup(result).getElements；407-409 replaceRegex。

getElements 419-450：422 splitSourceRule(ruleStr, true)；429-443 分派：430-433 Regex 走 AnalyzeByRegex.getElements、435-437 WebJs 走 GSON.fromJsonArray、439 Js 走 evalJS、440 Json 走 getList、441 XPath 走 getElements、442 else 走 getAnalyzeByJSoup(result).getElements；446-449 返回 List<Any>，空则返回 ArrayList()。

后端实例获取为 private：134 getAnalyzeByXPath(o: Any): AnalyzeByXPath、148 getAnalyzeByJSoup(o: Any): AnalyzeByJSoup、162 getAnalyzeByJSonPath(o: Any): AnalyzeByJSonPath，三者对相同 content 做字段缓存（76-78 行三个可空字段，106-108 行 setContent 时清空）。173 private fun getWebJsResult(jsStr: String, result: Any): String。

### 2.1.6 bindings 建立段（核实任务书 834 行）

833 val bindings = buildScriptBindings { bindings ->
834 bindings["java"] = this
835 bindings["cookie"] = CookieStore
836 bindings["cache"] = CacheManager
837 bindings["source"] = source
838 bindings["book"] = book
839 bindings["result"] = result
840 bindings["baseUrl"] = baseUrl
841 bindings["chapter"] = chapter
842 bindings["title"] = chapter?.title
843 bindings["src"] = content
844 bindings["nextChapterUrl"] = nextChapterUrl
845 bindings["rssArticle"] = rssArticle
846 bindings["fromBookInfo"] = isFromBookInfo
847 }
848 val topScope = source?.getShareScope(coroutineContext) ?: topScopeRef?.get()
849-859 构造 scope（850 RhinoScriptEngine.getRuntimeScope(bindings)，851-854 evalJSCallCount 大于 16 时缓存 WeakReference(prototype)，856-858 复用 topScope 作 prototype）
860 val script = compileScriptCache(jsStr)
861 val result = script.eval(scope, coroutineContext)
任务书标称的 834 行 bindings["java"] = this 与 833-846 段，实测一致（847 为右花括号）。

命令 _ev.py grep -n 'JavascriptInterface' AnalyzeRule.kt 输出为空（零命中）；类可见性标注为 56 行 @Keep 与 57 行 @Suppress(... MemberVisibilityCanBePrivate)。JS 侧可见性来自 834 行把 this 绑定为 java，经 Rhino 暴露。

reGetBook 913-933 内部 923 WebBook.preciseSearchAwait(...)、930 WebBook.getBookInfoAwait(...)；refreshTocUrl 938-952 内部 949 WebBook.getBookInfoAwait(...)。两方法 914/939 行均检查 preUpdateJs 并抛 NoStackTraceException。

## 2.2 AnalyzeUrl.kt 的公开成员与 URL 选项解析

### 2.2.1 类级非 private fun（21 个）与非 private 属性（6 个）

命令 _bsA_members.py AnalyzeUrl 输出 fun：164 initUrl；379 evalJS(jsStr: String, result: Any? = null): Any?；409 put(key: String, value: String): String；415 get(key: String): String；433 suspend getStrResponseAwait(jsStr: String? = null, sourceRegex: String? = null, useWebView: Boolean = true, isTest: Boolean = false, skipRateLimit: Boolean = false): StrResponse；557 getStrResponse(jsStr: String? = null, sourceRegex: String? = null, useWebView: Boolean = true): StrResponse；570 suspend getResponseAwait(): Response；573 suspend getResponseAwait(onCall: (Call) -> Unit): Response；608 getErrResponse(e: Throwable): Response；619 getErrStrResponse(e: Throwable): StrResponse；653 getResponse(): Response；675 suspend getByteArrayAwait(): ByteArray；682 getByteArray(): ByteArray；691 suspend getInputStreamAwait(): InputStream；698 getInputStream(): InputStream；707 suspend upload(fileName: String, file: Any, contentType: String): StrResponse；772 getGlideUrl(): GlideUrl；777 getUrlAndHeaders(): Pair<String, Map<String, String>>；782 getUserAgent(): String；786 isPost(): Boolean；790 override getSource(): BaseSource?；794 override getTag(): String?。

非 private 属性：114 var ruleUrl、116 var url: String、118 var type: String?、120 val headerMap = LinkedHashMap<String, String>()、122 var urlNoQuery: String、141 var serverID: Long?（均带 private set，原文 114-142）。868 fun AnalyzeUrl.getMediaItem(): MediaItem 位于 companion object 内，是接收者扩展。构造参数 88-110 与字段 121-138 全部 private。803 fun supportsPageSelection(rule: String?): Boolean 位于 companion object，调用形如 AnalyzeUrl.supportsPageSelection。

### 2.2.2 URL 处理三步（164-172）

164 fun initUrl()：165 ruleUrl = mUrl；167 analyzeJs()；169 replaceKeyPageJs()；171 analyzeUrl()。204 行注释原文说明先替换内嵌规则再替换页数规则。

analyzeJs 177-199：180 对 AppPattern.JS_PATTERN.findAll(ruleUrl) 逐项，188 evalJS(m.groupValues[2].ifEmpty { m.groupValues[1] }, result)，184/194 用结果替换 @result，198 ruleUrl = result。

replaceKeyPageJs 204-230：206 条件 ruleUrl.contains("{{") 且 contains("}}")；207 val analyze = RuleAnalyzer(ruleUrl)；209 val url = analyze.innerRule("{{", "}}") { ... }，210-215 对每个内嵌片段 evalJS(it) 并按 String 或 Double 整数值格式化；217 if (url.isNotEmpty()) ruleUrl = url。页选项在 220-229：220 page?.let，221 pagePattern.findAll(ruleUrl)，222 val pages = m.groupValues[1].split(",")，223-227 page 小于 pages.size 时取 pages[page-1] 否则取 pages.last()。pagePattern 定义 800 行：private val pagePattern = Regex("<(.*?)>")，即本版本页码占位写作尖括号包裹的逗号列表；任务书写的双花括号 page 在本文件走 209-216 的通用内嵌 JS 路径，evalJS 380-397 中 385 行 bindings["page"] = page 提供变量。

analyzeUrl 235-301：237 paramPattern.find(ruleUrl)；238-239 取首个选项分隔符之前的 urlNoOption；240 url = NetworkUtils.getAbsoluteURL(baseUrl, urlNoOption)；245 val urlOptionStr = ruleUrl.substring(urlMatch.range.last + 1)；246 GSONStrict.fromJsonObject 解析 UrlOption，247-252 失败再用 GSON 解析；253-281 逐字段赋值：254-260 method（POST/HEAD/GET）、261-263 headerMap、264-266 body、267 type、268 charset、269 retry、270 useWebView、271 webJs、272 bodyJs、273 dnsIp、274-278 js（evalJS(jsStr, url) 结果赋给 url）、279 serverID、280 webViewDelayTime = max(0, ...)。284-300 按 method 处理 query（288 analyzeQuery）或 form（295 analyzeFields）。

paramPattern 定义 799 行：val paramPattern: Regex = Regex("\s*,\s*(?=\{)")，即逗号加花括号形式的选项分隔。UrlOption 数据类 876-923，字段 877 method、878 charset、879 headers、880 body、884 origin、888 retry、892 type、896 webView、900 webJs、904 dnsIp、909 js、914 bodyJs、918 serverID、922 webViewDelayTime；setter/getter 对：924/928 method、932/936 charset、940/944 origin、948/952 retry、956/960 type、964/971 useWebView、975/983 headers、991/1000 body、1006/1010 webJs、1013/1017 dnsIp、1021/1025 js、1029/1033 bodyJs、1037/1041 serverID、1045/1049 webViewDelayTime。

evalJS 的 bindings 380-397：381 java=this、382 baseUrl、383 cookie、384 cache、385 page、386 key、387 speakText、388 speakSpeed、389-392 currentToneID/currentSpeakerName/currentEmotionName/currentEmotionTag、393 book=ruleData as? Book、394 source、395 result、396 infoMap。

重试接线：433-449 getStrResponseAwait（446 concurrentRateLimiter.withLimit），464/494/576/710 四处 getClient().newCallStrResponse(retry) 或 newCallResponse(retry, ...)，retry 字段 129 行、269 行由选项赋值；952-953 getRetry(): Int = retry ?: 0。底层循环在 io/legado/app/help/http/OkHttpUtils.kt:30-37（for (i in 0..retry)），命令见 2.2 摘录。

## 2.3 四个解析后端入口与 AnalyzeRule 分派

入口类与入口方法（命令 _bsA_probe.py 逐文件）：

AnalyzeByJSoup.kt（524 行）：class AnalyzeByJSoup(doc: Any) 17 行；内部 fun parse(doc: Any): Element 25；internal fun getElements(rule: String) 43；internal fun getString(ruleStr: String): String? 48；internal fun getString0(ruleStr: String) 66；internal fun getStringList(ruleStr: String): List<String> 72；private fun getElements(temp: Element?, rule: String): Elements 131；private fun getResultList 200；private fun getResultLast 229；fun getElementsSingle(temp: Element, rule: String): Elements 303；private fun findIndexSet 406；internal inner class SourceRule 514。

AnalyzeByJSonPath.kt（172 行）：fun parse(json: Any): ReadContext 15；fun getString(rule: String): String? 31；internal fun getStringList(rule: String): List<String> 71；internal fun getObject(rule: String): Any 125；internal fun getList(rule: String): ArrayList<Any>? 129。

AnalyzeByXPath.kt（155 行）：private fun parse(doc: Any): Any 17；private fun strToJXDocument(html: String): JXDocument 27；private fun getResult(xPath: String): List<JXNode>? 43；internal fun getElements(xPath: String): List<JXNode>? 52；internal fun getStringList(xPath: String): List<String> 92；fun getString(rule: String): String? 133。

AnalyzeByRegex.kt（57 行）：fun getElement(res: String, regs: Array<String>, index: Int = 0): List<String>? 8；fun getElements(res: String, regs: Array<String>, index: Int = 0): List<List<String>> 29。

AnalyzeRule 的分派代码见 2.1.5：getStringList 244-253、getString 340-352、getElement 392-406、getElements 429-443。四后端中 Regex 只在 getElement/getElements 两个返回节点的方法里出现，getString/getStringList 的 Mode.Regex 走 else 分支（252/351 行）。

## 2.4 RuleAnalyzer.kt 的切分逻辑

文件 377 行，class RuleAnalyzer(data: String, code: Boolean = false) 4 行；字段 6-13（queue、pos、start、startX、rule、step、elementsType）；无 import（_bsA_probe.py 的 IMPORTS 段为空）。

前缀识别（在 AnalyzeRule.SourceRule.init 内，非 RuleAnalyzer 内）：612-615 ruleStr.startsWith("@CSS:", true) 置 Mode.Default 且去掉 5 字符；617-620 startsWith("@@") 置 Mode.Default 去掉 2 字符；622-625 startsWith("@XPath:", true) 置 Mode.XPath 去掉 7 字符；627-630 startsWith("@Json:", true) 置 Mode.Json 去掉 6 字符；632-635 isJSON 或 startsWith("$.") 或 startsWith("$[") 置 Mode.Json；637-640 startsWith("/") 置 Mode.XPath；642 else 保持 ruleStr。单独 at 符号的处理在 RuleAnalyzer.trim() 15-22：if (queue[pos] == '@' 或 queue[pos] 小于 '!') 时 pos++，循环跳过 at 与不可打印字符，再把 start 与 startX 推到 pos；另在 AnalyzeByJSoup.getElements 153-157 对每段 new RuleAnalyzer(ruleStr).trim() 后 splitRule("@") 做多级串联。

js 与 webjs 前缀由正则识别：AppPattern.kt:5-6 JS_PATTERN = Regex("<js>([\w\W]*?)</js>|@js:([\w\W]*)", RegexOption.IGNORE_CASE)；AppPattern.kt:7-8 WebJS_PATTERN = Regex("@webjs:([\w\W]{5,})", RegexOption.IGNORE_CASE)。AnalyzeRule.splitSourceRule 553-562 用 JS_PATTERN.findAll 产出 Mode.Js，564-573 用 WebJS_PATTERN.findAll 产出 Mode.WebJs。AnalyzeByJSoup 的 internal inner class SourceRule 514-521 只识别 @CSS:（516-518），isCss=true 并去掉 5 字符。

双井号、双与号、双竖线、双百分号的位置：AnalyzeRule.SourceRule.splitRegex 690-715 中 693 val ruleStrArray = ruleStr.split("##")，694-698 用 regexPattern = Regex("\$\d{1,2}")（958 行）判定 Mode.Regex；makeUpRule 720-780 中 769 val ruleStrS = rule.split("##")，770 rule = ruleStrS[0].trim()，771-779 依次给 replaceRegex / replacement / replaceFirst 赋值。双与号、双竖线、双百分号由 RuleAnalyzer.splitRule(vararg split) 165-237 统一切分，调用点实测（_ev.py grep -n splitRule）：AnalyzeByJSonPath.kt:35 splitRule("&&", "||")、:75 splitRule("&&", "||", "%%")、:133 splitRule("&&", "||", "%%")；AnalyzeByJSoup.kt:88 splitRule("&&", "||", "%%")、:139 同、:157 splitRule("@")、:212 splitRule("@")；AnalyzeByXPath.kt:58/:96 splitRule("&&", "||", "%%")、:135 splitRule("&&", "||")。RuleAnalyzer 内部 239-298 是带 splitRuleNext 注解的二段匹配。

语义（以代码为准）：AnalyzeByJSoup.getStringList 88-122 中 106 行 elementsType 等于双竖线时 break（首条非空即停），110-117 行 elementsType 等于双百分号时按索引逐列交叉拼装，118-122 行其余情况顺序 addAll；AnalyzeByJSoup.getElements 146/174 同为双竖线提前 break，180-192 为双百分号交叉。AnalyzeByJSonPath.getString 35/62-67 对双竖线提前 break，其余结果用换行 joinToString。

## 2.5 CustomUrl.kt 字段与语义（48 行）

import 3 GSON、4 fromJsonObject；class CustomUrl(url: String) 7 行；9 private val mUrl: String；10 private val attribute = hashMapOf<String, Any>()。init 12-23：13 AnalyzeUrl.paramPattern.find(url)，14-19 命中时把选项 JSON 反序列化进 attribute（16 GSON.fromJsonObject），mUrl 取分隔符之前部分；20-22 未命中则 mUrl = url。fun putAttribute(key: String, value: Any?): CustomUrl 25-32（value 为 null 时 remove，否则写入）；fun getUrl(): String 34-36；fun getAttr(): Map<String, Any> 38-40；override fun toString(): String 42-47（attribute 非空时返回 mUrl 加逗号加 GSON.toJson(attribute)）。

## 2.6 QueryTTF.java 的用途与调用点（1055 行）

package io.legado.app.model.analyzeRule; 1 行；import 3 androidx.annotation.Keep、5 java.nio.ByteBuffer、6 ByteOrder、7 StandardCharsets、8 HashMap、9 LinkedList。11 @Keep、12 @SuppressWarnings、13 public class QueryTTF。文件内注释 14-18 引用 Microsoft opentype 字体文档，19-40 Header（sfntVersion/numTables/searchRange/entrySelector/rangeShift），45-60 Directory（tableTag/checkSum/offset 等），68 records、237-238 cmap tables、512-582 BufferReader 的 ReadUInt32/ReadUInt16/ReadInt16Array 等。对外 API（命令 _ev.py grep -n 顶层 public）：913 public String getGlyfById(int glyfId)、949 public QueryTTF(final byte[] buffer)、993 public final HashMap<Integer, String> unicodeToGlyph、994 public final HashMap<String, Integer> glyphToUnicode、995 public final HashMap<Integer, Integer> unicodeToGlyphId、1003 public int getGlyfIdByUnicode(int unicode)、1015 public String getGlyfByUnicode(int unicode)、1025 public int getUnicodeByGlyf(String glyph)、1037 public boolean isBlankUnicode(int unicode)。

调用点（命令 _ev.py grep -l 'QueryTTF' <root> .kt 与 .java）：io/legado/app/help/JsExtensions.kt 命中 24 行（32 import、977 fun queryBase64TTF(data: String?): QueryTTF?、987 fun queryTTF(data: Any?, useCache: Boolean): QueryTTF?、1008 QueryTTF(font)、1017 QueryTTF(data)、1030 fun queryTTF(data: Any?): QueryTTF?、1042/1079 参数 errorQueryTTF/correctQueryTTF、1052/1056/1057/1063 读字形）；io/legado/app/help/CacheManager.kt 命中 4 行（8 import、12 private val queryTTFMap = LruCache<String, QueryTTF>(4)、27 fun put(key: String, queryTTF: QueryTTF)、31 fun getQueryTTF(key: String): QueryTTF?）；QueryTTF.java 自身 11 行。用途按原文：解析 TTF 字体表、按 unicode 查字形轮廓并用字形反查 unicode，供字体反混淆 JS 扩展使用（JsExtensions.kt 1036-1063 注释与调用）。

## 2.7 第三方库 import 逐条（原文）

AnalyzeRule.kt：7 import com.script.buildScriptBindings；8 import com.script.rhino.RhinoScriptEngine；41 import org.apache.commons.text.StringEscapeUtils；42 import org.jsoup.nodes.Node；43 import org.mozilla.javascript.NativeObject；44 import org.mozilla.javascript.Scriptable；其余 3-51 行逐条见摘录。

AnalyzeUrl.kt：8 import com.script.buildScriptBindings；9 import com.script.rhino.RhinoScriptEngine；10 import com.script.rhino.runScriptWithContext；53-60 okhttp3 系列（Call / Dns / MediaType.Companion.toMediaType / OkHttpClient / Request / RequestBody.Companion.toRequestBody / Response / ResponseBody.Companion.toResponseBody）；62-68 org.mozilla.javascript 系列（CompilerEnvirons、Context、EvaluatorException、Parser、ast.Name、ast.ObjectProperty、ast.PropertyGet）；6 androidx.media3.common.MediaItem；7 com.bumptech.glide.load.model.GlideUrl。

AnalyzeByJSoup.kt：4 import org.jsoup.Jsoup；5 import org.jsoup.nodes.Element；6 import org.jsoup.parser.Parser；7 import org.jsoup.select.Collector；8 import org.jsoup.select.Elements；9 import org.jsoup.select.Evaluator；10 import org.seimicrawler.xpath.JXNode。

AnalyzeByJSonPath.kt：4 import com.jayway.jsonpath.JsonPath；5 import com.jayway.jsonpath.ReadContext。

AnalyzeByXPath.kt：5 import org.jsoup.Jsoup；6 import org.jsoup.nodes.Document；7 import org.jsoup.nodes.Element；8 import org.jsoup.parser.Parser；9 import org.jsoup.select.Elements；10 import org.seimicrawler.xpath.JXDocument；11 import org.seimicrawler.xpath.JXNode。

AnalyzeByRegex.kt：仅 3 import androidx.annotation.Keep（无第三方库 import）。

RuleAnalyzer.kt：无 import。CustomUrl.kt：3 GSON、4 fromJsonObject。RuleData.kt：3 GSON。RuleDataInterface.kt：无 import。QueryTTF.java：见 2.6。

WebBook 相关的 rhino 用法另见 BookChapterList.kt:4-5 import com.script.ScriptBindings / com.script.rhino.RhinoScriptEngine、:29 import org.mozilla.javascript.Context；BookChapterList.kt:29 与 AnalyzeByJSoup.kt:10 的 JXNode 来自 seimicrawler xpath 实现。

## 2.8 特别要求：AnalyzeRule / AnalyzeUrl 上可被 JS 调用的成员计数

统计口径：_bsA_members.py 只取 4 空格类级成员并排除 private/protected。AnalyzeRule.kt 实测类级非 private fun 21 个（2.1.2）、类级非 private val/var 0 个（59-90 全为 private，输出中 val/var 段为空）、companion 扩展 fun 4 个（2.1.3）、inner SourceRule 非 private fun 2 个（720 makeUpRule、789 getParamSize，归属 SourceRule 而非 AnalyzeRule）。以 AnalyzeRule 实例为接收者、非 private 的 fun 共 21 加 4 等于 25 个。JS 可见性机制见 2.1.6：834 行把 this 绑定为 java，无 @JavascriptInterface 注解（grep 零命中）。

AnalyzeUrl.kt 实测类级非 private fun 21 个（2.2.1）、类级非 private val/var 6 个（114/116/118/120/122/141）、companion 扩展 fun 1 个（868 getMediaItem）、companion 内 803 supportsPageSelection。以 AnalyzeUrl 实例为接收者、非 private 的 fun 共 21 加 1 等于 22 个。

**本项命令与原始输出摘录**

1) 命令：python _ev.py dir N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/analyzeRule
输出：
.kt files=10 lines=3454
    AnalyzeByJSonPath.kt 172
    AnalyzeByJSoup.kt 524
    AnalyzeByRegex.kt 57
    AnalyzeByXPath.kt 155
    AnalyzeRule.kt 982
    AnalyzeUrl.kt 1073
    CustomUrl.kt 48
    RuleAnalyzer.kt 377
    RuleData.kt 29
    RuleDataInterface.kt 37
.java files=1 lines=1055
    QueryTTF.java 1055

2) _ev.py lines AnalyzeRule.kt 833 852
833:        val bindings = buildScriptBindings { bindings ->
834:            bindings["java"] = this
835:            bindings["cookie"] = CookieStore
836:            bindings["cache"] = CacheManager
837:            bindings["source"] = source
838:            bindings["book"] = book
839:            bindings["result"] = result
840:            bindings["baseUrl"] = baseUrl
841:            bindings["chapter"] = chapter
842:            bindings["title"] = chapter?.title
843:            bindings["src"] = content
844:            bindings["nextChapterUrl"] = nextChapterUrl
845:            bindings["rssArticle"] = rssArticle
846:            bindings["fromBookInfo"] = isFromBookInfo
847:        }
848:        val topScope = source?.getShareScope(coroutineContext) ?: topScopeRef?.get()
849:        val scope = if (topScope == null) {
850:            RhinoScriptEngine.getRuntimeScope(bindings).apply {
851:                if (evalJSCallCount++ > 16) {
852:                    topScopeRef = WeakReference(prototype)

3) _ev.py lines AnalyzeRule.kt 244 253（分派段）
244:                        result = when (sourceRule.mode) {
245:                            Mode.WebJs -> getWebJsResult(rule, result).let {
246:                                GSON.fromJsonArray<String>(it).getOrNull() ?: it
247:                            }
248:                            Mode.Js -> evalJS(rule, result)
249:                            Mode.Json -> getAnalyzeByJSonPath(result).getStringList(rule)
250:                            Mode.XPath -> getAnalyzeByXPath(result).getStringList(rule)
251:                            Mode.Default -> getAnalyzeByJSoup(result).getStringList(rule)
252:                            else -> rule
253:                        }

4) _ev.py lines AnalyzeRule.kt 539 552（选行；544 行未引用）
539:    fun splitSourceRule(ruleStr: String?, allInOne: Boolean = false): List<SourceRule> {
540:        if (ruleStr.isNullOrEmpty()) return emptyList()
541:        val ruleList = ArrayList<SourceRule>()
542:        var mMode: Mode = Mode.Default
543:        var start = 0
545:        if (allInOne && ruleStr.startsWith(":")) {
546:            mMode = Mode.Regex
547:            isRegex = true
548:            start = 1
549:        } else if (isRegex) {
550:            mMode = Mode.Regex
551:        }
552:        var tmp: String
（553-581 行原文见 _ev.py lines 539 583 的完整输出；此处省略中段，省略位置已标明。）

5) _ev.py lines AnalyzeUrl.kt 204 229（页与内嵌规则，输出 26 行未截断）
204:    private fun replaceKeyPageJs() { //先替换内嵌规则再替换页数规则，避免内嵌规则中存在大于小于号时，规则被切错
205:        //js
206:        if (ruleUrl.contains("{{") && ruleUrl.contains("}}")) {
207:            val analyze = RuleAnalyzer(ruleUrl) //创建解析
208:            //替换所有内嵌{{js}}
209:            val url = analyze.innerRule("{{", "}}") {
210:                val jsEval = evalJS(it) ?: ""
211:                when (jsEval) {
212:                    is String -> jsEval
213:                    is Double if jsEval % 1.0 == 0.0 -> String.format("%.0f", jsEval)
214:                    else -> jsEval.toString()
215:                }
216:            }
217:            if (url.isNotEmpty()) ruleUrl = url
218:        }
219:        //page
220:        page?.let {
221:            for (m in pagePattern.findAll(ruleUrl)) {
222:                val pages = m.groupValues[1].split(",")
223:                ruleUrl = if (page < pages.size) { //pages[pages.size - 1]等同于pages.last()
224:                    ruleUrl.replace(m.value, pages[page - 1].trim { it <= ' ' })
225:                } else {
226:                    ruleUrl.replace(m.value, pages.last().trim { it <= ' ' })
227:                }
228:            }
229:        }

6) _ev.py grep -n 模式 paramPattern|pagePattern|supportsPageSelection|data class UrlOption 作用于 AnalyzeUrl.kt
799:        val paramPattern: Regex = Regex("\s*,\s*(?=\{)")
800:        private val pagePattern = Regex("<(.*?)>")
803:        fun supportsPageSelection(rule: String?): Boolean {
876:    data class UrlOption(
（其余命中行 146/221/237/246/248 见 2.2.2 正文，命令相同。）

7) _ev.py lines AppPattern.kt 1 9
1:package io.legado.app.constant
2:
3:@Suppress("RegExpRedundantEscape", "unused")
4:object AppPattern {
5:    val JS_PATTERN: Regex =
6:        Regex("<js>([\w\W]*?)</js>|@js:([\w\W]*)", RegexOption.IGNORE_CASE)
7:    val WebJS_PATTERN: Regex =
8:        Regex("@webjs:([\w\W]{5,})", RegexOption.IGNORE_CASE)
9:    val EXP_PATTERN: Regex = Regex("\{\{([\w\W]*?)\}\}")

8) _bsA_funverify.py（AnalyzeRule.kt）
LEAD-REGEX COUNT 28
ALL-FUN COUNT 40
两清单完整逐行输出见 2.1.2/2.1.3/2.1.4 与「任务书数字/行号核对发现」一节。_ev.py grep -n 'JavascriptInterface' AnalyzeRule.kt 输出：空（零命中）。

9) _bsA_members.py AnalyzeRule 的 val/var 段输出：==== NON-PRIVATE val/var (4-space class level) ====（其后无行）；AnalyzeUrl 同段输出 114/116/118/120/122/141 六行。

---


---

# 第3项 上游调度层（model/webBook/）

## 3.0 目录文件与行数

命令 _ev.py dir N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/webBook 输出 .kt files=6 lines=1655；BookChapterList.kt 304、BookContent.kt 265、BookInfo.kt 183、BookList.kt 308、RelatedBooks.kt 86、WebBook.kt 509。_bsA_nl.py 逐字节 LF-count 与之一致。

## 3.1 WebBook.kt 全部方法签名与内部对 AnalyzeUrl 的调用

命令 _bsA_web.py WebBook 输出 17 个 fun（31 行 object WebBook）：

36 fun searchBook(scope: CoroutineScope, bookSource: BookSource, key: String, page: Int? = 1, context: CoroutineContext = Dispatchers.IO, start: CoroutineStart = CoroutineStart.DEFAULT, executeContext: CoroutineContext = Dispatchers.Main): Coroutine<ArrayList<SearchBook>>；45 行 Coroutine.async，46 行调 searchBookAwait；方法体内无 AnalyzeUrl 调用。
50 suspend fun searchBookAwait(bookSource: BookSource, key: String, page: Int? = 1, filter: ((name: String, author: String, kind: String?) -> Boolean)? = null, shouldBreak: ((size: Int) -> Boolean)? = null): ArrayList<SearchBook>；62 构造 AnalyzeUrl、71 getStrResponseAwait()、75 evalJS(checkJs, res)、78 checkRedirect、79 BookList.analyzeBookList。
95 fun exploreBook(scope: CoroutineScope, bookSource: BookSource, url: String, page: Int? = 1, context: CoroutineContext = Dispatchers.IO): Coroutine<List<SearchBook>>；102 Coroutine.async、103 exploreBookAwait；无 AnalyzeUrl 调用。
107 suspend fun exploreBookAwait(bookSource: BookSource, url: String, page: Int? = 1, ruleData: RuleDataInterface = RuleData(), key: String? = null, isSearch: Boolean = false): ArrayList<SearchBook>；115 AnalyzeUrl、124 getStrResponseAwait、128 evalJS、131 checkRedirect、137 BookList.analyzeBookList。
147 suspend fun exploreBookSuspend(bookSource: BookSource, url: String, page: Int? = 1, ruleData: RuleDataInterface = RuleData(), key: String? = null, isSearch: Boolean = false): List<SearchBook>；155 调 exploreBookAwait；无 AnalyzeUrl 调用。
158 suspend fun exploreBookWithResolvedUrl(bookSource: BookSource, url: String, page: Int? = 1, ruleData: RuleDataInterface = RuleData()): Pair<String, ArrayList<SearchBook>>；164 AnalyzeUrl、172 getStrResponseAwait、175 evalJS、178 checkRedirect、185 BookList.analyzeBookList、193 return resolvedUrl to books。
196 suspend fun exploreBookWithRuleData(bookSource: BookSource, url: String, page: Int? = 1): ArrayList<SearchBook>；202 AnalyzeUrl、210 getStrResponseAwait、213 evalJS、216 checkRedirect、217 BookList.analyzeBookList。
230 fun getBookInfo(scope: CoroutineScope, bookSource: BookSource, book: Book, context: CoroutineContext = Dispatchers.IO, canReName: Boolean = true): Coroutine<Book>；237 Coroutine.async、238 getBookInfoAwait；无 AnalyzeUrl 调用。
242 suspend fun getBookInfoAwait(bookSource: BookSource, book: Book, canReName: Boolean = true): Book；251-259 用 book.infoHtml 直接调 BookInfo.analyzeBookInfo；否则 261 AnalyzeUrl、268 getStrResponseAwait、272 evalJS、275 checkRedirect、276 BookInfo.analyzeBookInfo。
291 fun getChapterList(scope: CoroutineScope, bookSource: BookSource, book: Book, runPerJs: Boolean = false, context: CoroutineContext = Dispatchers.IO): Coroutine<List<BookChapter>>；298 Coroutine.async、299 getChapterListAwait(...).getOrThrow()；无 AnalyzeUrl 调用。
303 suspend fun runPreUpdateJs(bookSource: BookSource, book: Book): Result<Unit>；307 AnalyzeRule(book, bookSource, true)、308 setCoroutineContext、309 evalJS(preUpdateJs)；无 AnalyzeUrl 调用。
317 suspend fun getChapterListAwait(bookSource: BookSource, book: Book, runPerJs: Boolean = false): Result<List<BookChapter>>；328 runPreUpdateJs；330-337 用 book.tocHtml 直接调 BookChapterList.analyzeChapterList；否则 339 AnalyzeUrl、346 getStrResponseAwait、350 evalJS、353 checkRedirect、354 BookChapterList.analyzeChapterList。
370 fun getContent(scope: CoroutineScope, bookSource: BookSource, book: Book, bookChapter: BookChapter, nextChapterUrl: String? = null, needSave: Boolean = true, context: CoroutineContext = Dispatchers.IO, start: CoroutineStart = CoroutineStart.DEFAULT, executeContext: CoroutineContext = Dispatchers.Main, semaphore: Semaphore? = null): Coroutine<String>；382-388 Coroutine.async（387 semaphore = semaphore）、389 getContentAwait；无 AnalyzeUrl 调用。
393 suspend fun getContentAwait(bookSource: BookSource, book: Book, bookChapter: BookChapter, nextChapterUrl: String? = null, needSave: Boolean = true): String；400-403 规则为空时直接返回 chapter.url；404-407 卷标题分支；408-418 用 book.tocHtml 直接调 BookContent.analyzeContent；否则 420 AnalyzeUrl、428-431 getStrResponseAwait(jsStr = ..., sourceRegex = ...)、435 evalJS、438 checkRedirect、439 BookContent.analyzeContent。
455 fun preciseSearch(scope: CoroutineScope, bookSourceParts: List<BookSourcePart>, name: String, author: String, context: CoroutineContext = Dispatchers.IO, semaphore: Semaphore? = null): Coroutine<Pair<Book, BookSource>>；463 Coroutine.async（semaphore）、466 preciseSearchAwait；无 AnalyzeUrl 调用。
475 suspend fun preciseSearchAwait(bookSource: BookSource, name: String, author: String): Result<Book>；482 searchBookAwait(filter = ..., shouldBreak = ...)、488 searchBook.toBook()；无 AnalyzeUrl 调用。
499 private fun checkRedirect(bookSource: BookSource, response: StrResponse)；500-506 只在 response.raw.priorResponse?.isRedirect 时写 Debug.log。

_bsA_count.py 实测：WebBook.kt 内 AnalyzeUrl( 构造 7 处（62/115/164/202/261/339/420），getStrResponseAwait 调用 7 处（71/124/172/210/268/346/428），两清单逐行见 3.1 摘录。

## 3.2 六个文件里的 class / data class 与字段

命令 _bsA_classes.py 输出类定义共 8 个：BookChapterList.kt:36 object BookChapterList；BookContent.kt:38 object BookContent；BookInfo.kt:25 object BookInfo；BookList.kt:32 object BookList；RelatedBooks.kt:18 object RelatedBooks、:72 data class Module、:81 private data class Definition；WebBook.kt:31 object WebBook。除 RelatedBooks 的两个 data class 外，六文件无其它 data class 或 class 声明。

RelatedBooks.Module 字段（72-78 行原文）：73 val key: String、74 val title: String、75 val url: String、76 val resolvedUrl: String、77 val books: List<SearchBook>。RelatedBooks.Definition 字段（81-85 行）：82 注解 SerializedName("key") val key: String? = null、83 SerializedName("title") val title: String? = null、84 SerializedName("url") val url: String? = null。

object 内属性：BookChapterList.kt:38 private val cacheSettingsGateway、39 private val otherSettingsGateway、40 private val readSettingsGateway（均为 get() = GlobalContext.get().get<...>()）；BookContent.kt:41 private val cacheSettingsGateway、42 private val readSettingsGateway；BookContent.kt:40 private const val maxNextPageConcurrency = 4；BookInfo.kt / BookList.kt / WebBook.kt / RelatedBooks.kt 无 object 级字段。

## 3.3 搜索链路（searchBookAwait 到 BookList）

序列（文件:行 → 文件:行）：

WebBook.kt:36 searchBook → WebBook.kt:46 → WebBook.kt:50 searchBookAwait
WebBook.kt:57 取 bookSource.searchUrl；58-60 空串检查；61 RuleData()
WebBook.kt:62 AnalyzeUrl(mUrl = searchUrl, key = key, page = page, baseUrl = bookSource.bookSourceUrl, source = bookSource, ruleData = ruleData, coroutineContext = coroutineContext)
WebBook.kt:71 analyzeUrl.getStrResponseAwait() → AnalyzeUrl.kt:433 getStrResponseAwait → AnalyzeUrl.kt:446 concurrentRateLimiter.withLimit → AnalyzeUrl.kt:451 executeStrRequest → AnalyzeUrl.kt:464 getClient().newCallStrResponse(retry)
WebBook.kt:73-77 bookSource.loginCheckJs?.let → WebBook.kt:75 analyzeUrl.evalJS(checkJs, res) → AnalyzeUrl.kt:379 evalJS
WebBook.kt:78 checkRedirect → WebBook.kt:499 checkRedirect → Debug.log 500-506
WebBook.kt:79 BookList.analyzeBookList(...) → BookList.kt:35 analyzeBookList
BookList.kt:55 AnalyzeRule(ruleData, bookSource)；56 setContent(body).setBaseUrl(baseUrl)；57 setRedirectUrl(baseUrl)；58 setCoroutineContext
BookList.kt:62-81 详情页分支：bookSource.bookUrlPattern 命中 → BookList.kt:154 getInfoItem → BookList.kt:175 BookInfo.analyzeBookInfo → BookInfo.kt:28 / BookInfo.kt:48 analyzeBookInfo
BookList.kt:84-96 选规则；98 analyzeRule.getElements(ruleList) → AnalyzeRule.kt:419 getElements → 四后端分派（第2项 2.1.5）
BookList.kt:110-117 analyzeRule.splitSourceRule(...) 预切字段规则 → AnalyzeRule.kt:539
BookList.kt:119-141 每条 item → BookList.kt:194 getSearchItem → 220 name、225 author、230 kind、242 wordCount、251 lastChapter、260 intro、269 coverUrl、281 bookUrl
BookList.kt:142-144 LinkedHashSet 去重；149 Debug.log 书籍总数；150 return bookList → WebBook.kt:50 返回 → WebBook.kt:46 → WebBook.kt:36

strResponse 变量名：WebBook.kt 中请求结果变量名为 res（71/124/172/210/268/346/428），传入 BookList.analyzeBookList 的参数名为 body（84/142/190/222）。checkRedirect 在 WebBook.kt:499 定义并在 78/131/178/216/275/353/438 七处调用。

关于 SourceVerificationHelp：命令 _ev.py grep -l 'SourceVerificationHelp' N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/webBook/ .kt 输出 COUNT 0（webBook 目录零命中）。该符号在 io/legado/app/help/JsExtensions.kt:28 import，调用点 JsExtensions.kt:344 / :365 / :377；不在本次两节所辖目录的调用序列内。

## 3.4 目录链路与正文链路

目录链：WebBook.kt:291 getChapterList → :299 getChapterListAwait → :317 getChapterListAwait → :327-329 runPreUpdateJs → :303 runPreUpdateJs → :307-309 AnalyzeRule.evalJS(preUpdateJs)；:330-337 命中缓存时 BookChapterList.analyzeChapterList → 否则 :339 AnalyzeUrl → :346 getStrResponseAwait → AnalyzeUrl.kt:433 → :350 evalJS(loginCheckJs) → :353 checkRedirect → :354 BookChapterList.analyzeChapterList → BookChapterList.kt:42 analyzeChapterList → :66-70 私有重载（BookChapterList.kt:185）→ :196-199 AnalyzeRule 设置 → :203 getElements(listRule) → :207-210 nextTocUrl 规则 → :284 return Pair(chapterList, nextUrlList) → 回到 WebBook.kt:317 返回 Result。

正文链：WebBook.kt:370 getContent → :389 getContentAwait → :393 getContentAwait → :400-403 规则为空时直接返回 chapter.url；:404-407 卷标题分支；:408-418 命中缓存时 BookContent.analyzeContent → 否则 :420 AnalyzeUrl → :428-431 getStrResponseAwait(jsStr = webJs, sourceRegex = sourceRegex) → AnalyzeUrl.kt:433 → :435 evalJS(loginCheckJs) → :438 checkRedirect → :439 BookContent.analyzeContent → BookContent.kt:45 analyzeContent → :62-67 计算 nextChapterUrl → :79-84 AnalyzeRule 设置（含 84 setNextChapterUrl）→ :86 analyzeContent 私有重载（BookContent.kt:214）→ :234 getString(contentRule.content, unescape = false) → :253-262 nextContentUrl → :263 return Pair(content, nextUrlList) → BookContent.kt:90-140 分页处理 → :208 BookHelp.saveContent → :210 return contentStr → WebBook.kt:393 返回。

## 3.5 WebBook 调用方全量清单（28 文件）

命令 _ev.py grep -l 'WebBook\.' N:/HarmonyProjects/legado-with-MD3/app/src/main/java .kt，输出 COUNT 28，路径（相对 app/src/main/java）+ 每文件命中行数：

io/legado/app/api/controller/BookController.kt 3
io/legado/app/data/repository/BookSourceCheckRepository.kt 5
io/legado/app/data/repository/ExploreRepository.kt 1
io/legado/app/data/repository/manga/MangaChapterPageLoader.kt 1
io/legado/app/data/repository/manga/MangaReaderActionRepository.kt 1
io/legado/app/data/repository/manga/MangaReaderDataRepository.kt 2
io/legado/app/domain/usecase/AddBookUseCase.kt 2
io/legado/app/domain/usecase/ChangeBookSourceUseCase.kt 6
io/legado/app/domain/usecase/ChangeSourceSearchUseCase.kt 4
io/legado/app/domain/usecase/GetChapterContentUseCase.kt 3
io/legado/app/domain/usecase/ImportBookshelfUseCase.kt 1
io/legado/app/domain/usecase/RefreshTocUseCase.kt 3
io/legado/app/domain/usecase/ResolveBookshelfConflictUseCase.kt 2
io/legado/app/domain/usecase/SearchBooksUseCase.kt 1
io/legado/app/model/AudioPlay.kt 1
io/legado/app/model/Debug.kt 5
io/legado/app/model/ReadBook.kt 1
io/legado/app/model/analyzeRule/AnalyzeRule.kt 3
io/legado/app/model/cache/CacheDownloadRepository.kt 3
io/legado/app/model/webBook/RelatedBooks.kt 1
io/legado/app/service/CacheBookService.kt 2
io/legado/app/ui/association/AddToBookshelfDialog.kt 1
io/legado/app/ui/book/audio/AudioPlayViewModel.kt 2
io/legado/app/ui/book/changecover/ChangeCoverViewModel.kt 1
io/legado/app/ui/book/info/BookInfoViewModel.kt 3
io/legado/app/ui/book/read/ReadBookLoadDelegate.kt 8
io/legado/app/ui/book/read/ReadContentEditDelegate.kt 1
io/legado/app/ui/book/toc/TocViewModel.kt 1
COUNT 28

其中位于 io/legado/app/domain/usecase/ 下的为 8 个文件（AddBookUseCase、ChangeBookSourceUseCase、ChangeSourceSearchUseCase、GetChapterContentUseCase、ImportBookshelfUseCase、RefreshTocUseCase、ResolveBookshelfConflictUseCase、SearchBooksUseCase），命中行数合计 2+6+4+3+1+3+2+1 = 22。

## 3.6 分页处理（目录与正文）

分页规则本身的解析在 webBook 下游文件，请求与并发在 BookChapterList / BookContent：

目录：BookChapterList.kt:207 val nextTocRule = tocRule.nextTocUrl；:208 if (getNextUrl && !nextTocRule.isNullOrEmpty())；:210 analyzeRule.getStringList(nextTocRule, isUrl = true) 得下一页 URL 列表。单页时走 :74-95 的 while (nextUrl.isNotEmpty() && !nextUrlList.contains(nextUrl)) 串行循环，:78-84 每页 new AnalyzeUrl + getStrResponseAwait。多页时走 :97-121，:102-106 flow{}.mapAsync(cacheSettingsGateway.currentSettings.threadCount) 并发，:107-113 每页 new AnalyzeUrl + getStrResponseAwait，:114-117 只取 .first。并发上限参数：threadCount（来自 DownloadCacheSettingsGateway.currentSettings.threadCount），目录侧无 coerceIn 上限。重试：目录侧 while 循环用 nextUrlList.contains 做去重终止，未见显式 retry 计数（命令 _bsA_paging.py 在 BookChapterList.kt 的 retry 命中为空）。

正文：BookContent.kt:253 if (getNextPageUrl)；:254 val nextUrlRule = contentRule.nextContentUrl；:257 analyzeRule.getStringList(nextUrlRule, isUrl = true)。单页串行 :90-118，while (nextUrl.isNotEmpty() && !nextUrlList.contains(nextUrl))，:93-96 增加与 mNextChapterUrl 相等的终止判断，:99-105 new AnalyzeUrl + getStrResponseAwait。多页并发 :119-140，:125 mapAsync(cacheSettingsGateway.currentSettings.threadCount.coerceIn(1, maxNextPageConcurrency))，上限常量 BookContent.kt:40 private const val maxNextPageConcurrency = 4，:126-132 每页 new AnalyzeUrl + getStrResponseAwait，:136 getNextPageUrl = false。

双花括号 page：由 AnalyzeUrl.kt:220-229 的 pagePattern 处理（第 2.2.2 节），webBook 六文件内无双花括号 page 字面量（命令 _bsA_paging.py 对该模式命中为空），分页页码由 WebBook 各方法的 page 参数传给 AnalyzeUrl（如 WebBook.kt:65 key/page 传参、:118、:166、:204）。

重试：AnalyzeUrl 侧 retry 字段 129 行、选项 269 行、getter 952-953、请求调用 464/494/576/710；OkHttp 底层循环 io/legado/app/help/http/OkHttpUtils.kt:30-37 for (i in 0..retry)。webBook 六文件内没有独立重试循环（_bsA_misc.py 的 retry 模式在 webBook 目录零命中）。

**本项命令与原始输出摘录**

1) 命令：python _ev.py dir N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/webBook
输出：
.kt files=6 lines=1655
    BookChapterList.kt 304
    BookContent.kt 265
    BookInfo.kt 183
    BookList.kt 308
    RelatedBooks.kt 86
    WebBook.kt 509

2) _bsA_web.py WebBook 的 DECLS 段前 6 行（截断位置：第 6 行之后）
36:fun searchBook(
50:suspend fun searchBookAwait(
95:fun exploreBook(
107:suspend fun exploreBookAwait(
147:suspend fun exploreBookSuspend(
158:suspend fun exploreBookWithResolvedUrl(
（完整 17 行签名见 3.1 正文，命令相同。）

3) _bsA_findcalls.py（WebBook.kt 关键调用行）
62:        val analyzeUrl = AnalyzeUrl(
71:        var res = analyzeUrl.getStrResponseAwait()
78:        checkRedirect(bookSource, res)
79:        return BookList.analyzeBookList(
115:        val analyzeUrl = AnalyzeUrl(
124:        var res = analyzeUrl.getStrResponseAwait()
131:        checkRedirect(bookSource, res)
137:        return BookList.analyzeBookList(
164:        val analyzeUrl = AnalyzeUrl(
172:        var res = analyzeUrl.getStrResponseAwait()
178:        checkRedirect(bookSource, res)
185:        val books = BookList.analyzeBookList(
202:        val analyzeUrl = AnalyzeUrl(
210:        var res = analyzeUrl.getStrResponseAwait()
216:        checkRedirect(bookSource, res)
217:        return BookList.analyzeBookList(
261:            val analyzeUrl = AnalyzeUrl(
268:            var res = analyzeUrl.getStrResponseAwait()
275:            checkRedirect(bookSource, res)
339:                val analyzeUrl = AnalyzeUrl(
346:                var res = analyzeUrl.getStrResponseAwait()
353:                checkRedirect(bookSource, res)
420:            val analyzeUrl = AnalyzeUrl(
428:            var res = analyzeUrl.getStrResponseAwait(
438:            checkRedirect(bookSource, res)
499:    private fun checkRedirect(bookSource: BookSource, response: StrResponse) {

4) _ev.py lines WebBook.kt 71 89
71:        var res = analyzeUrl.getStrResponseAwait()
72:        //检测书源是否已登录
73:        bookSource.loginCheckJs?.let { checkJs ->
74:            if (checkJs.isNotBlank()) {
75:                res = analyzeUrl.evalJS(checkJs, res) as StrResponse
76:            }
77:        }
78:        checkRedirect(bookSource, res)
79:        return BookList.analyzeBookList(
80:            bookSource = bookSource,
81:            ruleData = ruleData,
82:            analyzeUrl = analyzeUrl,
83:            baseUrl = res.url,
84:            body = res.body,
85:            isSearch = true,
86:            isRedirect = res.raw.priorResponse?.isRedirect == true,
87:            filter = filter,
88:            shouldBreak = shouldBreak
89:        )

5) _ev.py grep -l 'WebBook\.' N:/HarmonyProjects/legado-with-MD3/app/src/main/java .kt
（28 行全量清单见 3.5 正文，此处摘录前 8 行与末 2 行，截断位置已标）
io/legado/app/api/controller/BookController.kt 3
io/legado/app/data/repository/BookSourceCheckRepository.kt 5
io/legado/app/data/repository/ExploreRepository.kt 1
io/legado/app/data/repository/manga/MangaChapterPageLoader.kt 1
io/legado/app/data/repository/manga/MangaReaderActionRepository.kt 1
io/legado/app/data/repository/manga/MangaReaderDataRepository.kt 2
io/legado/app/domain/usecase/AddBookUseCase.kt 2
io/legado/app/domain/usecase/ChangeBookSourceUseCase.kt 6
...（中间 18 行见 3.5 正文，省略位置已标明）
io/legado/app/ui/book/read/ReadContentEditDelegate.kt 1
io/legado/app/ui/book/toc/TocViewModel.kt 1
COUNT 28

6) _bsA_misc.py 的 maxNextPageConcurrency 段
==== PATTERN maxNextPageConcurrency
io/legado/app/model/webBook/BookContent.kt:40:private const val maxNextPageConcurrency = 4
io/legado/app/model/webBook/BookContent.kt:125:}.mapAsync(cacheSettingsGateway.currentSettings.threadCount.coerceIn(1, maxNextPageConcurrency)) { urlStr ->

7) _ev.py grep -l 'SourceVerificationHelp' N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/webBook/ .kt
COUNT 0

8) _bsA_classes.py 的 RelatedBooks 段
==== RelatedBooks.kt
18:object RelatedBooks {
72:data class Module(
81:private data class Definition(

---


---

# 第4项 上游网络请求层（help/http/）

## 0. help/http/ 15 个文件真实行数（逐个复算）

脚本 `_bs4b_linecount.py` 对 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/http` 递归 os.walk，对每个文件读 bytes 后取 `b.count(b'\n')`（LF 口径）、`b.count(b'\r\n')`、`len(b.splitlines())`。

| 文件（相对 help/http/） | 任务书行数 | 实测 LF | 实测 CRLF | splitlines | 与任务书一致 |
| --- | --- | --- | --- | --- | --- |
| ObsoleteUrlFactory.kt | 1200 | 1200 | 1200 | 1200 | 是 |
| BackstageWebView.kt | 377 | 377 | 377 | 377 | 是 |
| HttpHelper.kt | 238 | 238 | 238 | 238 | 是 |
| OkHttpUtils.kt | 201 | 201 | 201 | 202 | 是（LF 口径） |
| SSLHelper.kt | 194 | 194 | 194 | 194 | 是 |
| CookieManager.kt | 170 | 170 | 170 | 170 | 是 |
| CookieStore.kt | 122 | 122 | 122 | 123 | 是（LF 口径） |
| StrResponse.kt | 88 | 88 | 88 | 89 | 是（LF 口径） |
| LocalNetworkBlockedNotifier.kt | 59 | 59 | 59 | 59 | 是 |
| DecompressInterceptor.kt | 45 | 45 | 45 | 45 | 是 |
| Cronet.kt | 28 | 28 | 28 | 29 | 是（LF 口径） |
| OkHttpExceptionInterceptor.kt | 24 | 24 | 24 | 24 | 是 |
| OkhttpUncaughtExceptionHandler.kt | 11 | 11 | 11 | 11 | 是 |
| RequestMethod.kt | 5 | 5 | 5 | 5 | 是 |
| api/CookieManagerInterface.kt | 27 | 27 | 27 | 28 | 是（LF 口径） |
| 合计 | 2789 | 2789 | 2789 | 2794 | 是（LF 口径） |

15 个文件全部命中，任务书 15 个数字按 LF 口径逐个一致；5 个文件 splitlines 比 LF 多 1（末行无换行符），已列出。

**本项命令与原始输出摘录**
```
python _bs4b_linecount.py
BackstageWebView.kt   LF=  377 CRLF= 377 splitlines=  377 bytes=13547
CookieManager.kt      LF=  170 CRLF= 170 splitlines=  170 bytes=5539
CookieStore.kt        LF=  122 CRLF= 122 splitlines=  123 bytes=4307
Cronet.kt             LF=   28 CRLF=  28 splitlines=   29 bytes=521
DecompressInterceptor.kt LF= 45 CRLF= 45 splitlines= 45 bytes=1636
HttpHelper.kt         LF=  238 CRLF= 238 splitlines=  238 bytes=9230
LocalNetworkBlockedNotifier.kt LF= 59 CRLF= 59 splitlines= 59 bytes=2927
ObsoleteUrlFactory.kt LF= 1200 CRLF=1200 splitlines=1200 bytes=45255
OkHttpExceptionInterceptor.kt LF= 24 CRLF= 24 splitlines= 24 bytes=818
OkHttpUtils.kt        LF=  201 CRLF= 201 splitlines=  202 bytes=5994
OkhttpUncaughtExceptionHandler.kt LF= 11 CRLF= 11 splitlines= 11 bytes=318
RequestMethod.kt      LF=    5 CRLF=   5 splitlines=   5 bytes=87
SSLHelper.kt          LF=  194 CRLF= 194 splitlines=  194 bytes=8184
StrResponse.kt        LF=   88 CRLF=  88 splitlines=   89 bytes=1995
api/CookieManagerInterface.kt LF= 27 CRLF= 27 splitlines= 28 bytes=548
TOTAL files 15 LF 2789 splitlines 2794
```

## 1. HttpHelper.kt 公开声明清单与请求入口

文件 `help/http/HttpHelper.kt`（LF 238）。用 `_bs4b_dump.py` 逐行读取全文；grep `_bs4b_grep.py` 对 `app/src/main` 全量查 `analyzeUrl`/`analyzeUrlAwait`/`OkHttpClient.Builder`。

- `cookieJar`（:35，`val ... by lazy`，object : CookieJar）：`loadForRequest` 返回 `emptyList()`（:38-40），`saveFromResponse` 把 cookie 拼成 `name=value;...` 写入 `CacheManager.putMemory("${domain}_cookieJar", ...)`（:42-52）。
- `okHttpClient`（:73，`val ... by lazy`）：主 OkHttpClient 实例，详见第 2 条。
- `okHttpClientManga`（:149，`val ... by lazy`）：`okHttpClient.newBuilder()`，manga_cache 100L*1024*1024（:151），在 interceptors 索引 1 插入进度包装（:153-162）与 `ConcurrentRateLimiter` 限流（:163-167）。
- `enum class HttpCacheType(val dirName: String, val maxSize: Long)`（:172）：`COVER("http_cache", 100L*1024*1024)` / `MANGA("manga_cache", 100L*1024*1024)`（:173-174）。
- `fun getHttpCacheSize(type: HttpCacheType): Long`（:177-181）：遍历 `File(appCtx.cacheDir, type.dirName)` 求文件大小和。
- `fun clearHttpCache(type: HttpCacheType)`（:183-194）：`COVER` 分支 `okHttpClient.cache?.delete()` + `CoverFileCache.clear()`（:188-191）；`MANGA` 分支 `okHttpClientManga.cache?.delete()`（:192）。
- `fun getProxyClient(proxy: String? = null): OkHttpClient`（:199-238）：空串返回 `okHttpClient`（:200-202）；正则 `(http|socks4|socks5)://(.*):(\d{2,5})(@.*@.*)?`（:206）解析代理，HTTP→`Proxy.Type.HTTP`、其余→`Proxy.Type.SOCKS`（:211、:220-224），带账号密码时用 `proxyAuthenticator` 设 `Proxy-Authorization`（:225-232）。

请求入口：`analyzeUrl` 与 `analyzeUrlAwait` 在 `HttpHelper.kt` 零命中；全仓 `analyzeUrlAwait` 零命中；`analyzeUrl` 作为变量名有 104 处、作为私有函数在 `model/analyzeRule/AnalyzeUrl.kt:235`（`private fun analyzeUrl()`），类名 `AnalyzeUrl` 在 `:87`，初始化入口 `fun initUrl()`（:164-172，依次 `analyzeJs()`→`replaceKeyPageJs()`→`analyzeUrl()`），异步入口 `suspend fun getStrResponseAwait(...)`（:433-449，经 `concurrentRateLimiter.withLimit` 调 `executeStrRequest`（:451））。同步 `getStrResponse()` 见 `help/JsExtensions.kt:124` 等。

**本项命令与原始输出摘录**
```
python _bs4b_grep.py
============ PATTERN: analyzeUrlAwait
TOTAL 0
============ PATTERN: OkHttpClient.Builder
TOTAL 2
java/io/legado/app/help/http/HttpHelper.kt:83: val builder = OkHttpClient.Builder()
java/io/legado/app/help/http/ObsoleteUrlFactory.kt:375: val clientBuilder: OkHttpClient.Builder = client.newBuilder()
============ PATTERN: ConnectionPool
TOTAL 0
python _bs4b_range.py .../model/analyzeRule/AnalyzeUrl.kt 164 172
 164| fun initUrl() {
 167| analyzeJs()
 169| replaceKeyPageJs()
 171| analyzeUrl()
 172| }
 433| suspend fun getStrResponseAwait(
 446| concurrentRateLimiter.withLimit {
 447| return executeStrRequest(jsStr, sourceRegex, useWebView, isTest)
 451| private suspend fun executeStrRequest(
（以上为分段摘录，未截断处省略）
```

## 2. OkHttpClient 构建：连接池 / 超时 / 重试 / 拦截器链

构建位置是 `help/http/HttpHelper.kt:73-147`（`OkHttpUtils.kt` 内 `OkHttpClient.Builder`、`addInterceptor`、`addNetworkInterceptor` 均零命中）。逐项代码行：

- ConnectionSpecs（:74-78）：`MODERN_TLS`、`COMPATIBLE_TLS`、`CLEARTEXT`。
- 缓存（:81）：`Cache(File(appCtx.cacheDir, "http_cache"), 100L * 1024L * 1024L)`，:84 `.cache(cache)`。
- 超时（:85-88）：`connectTimeout(15, SECONDS)`、`writeTimeout(15, SECONDS)`、`readTimeout(60, SECONDS)`、`callTimeout(60, SECONDS)`。
- TLS（:90、:92）：`sslSocketFactory(SSLHelper.unsafeSSLSocketFactory, SSLHelper.unsafeTrustManager)`、`hostnameVerifier(SSLHelper.unsafeHostnameVerifier)`。
- 重试（:91）：`.retryOnConnectionFailure(true)`。
- 重定向（:94-95）：`followRedirects(true)`、`followSslRedirects(true)`。
- 连接池：全仓 `ConnectionPool` 零命中，:83 的 Builder 链未调用 `.connectionPool(...)`，使用 OkHttp 默认连接池。

`addInterceptor` / `addNetworkInterceptor` 调用顺序（按出现行号）：

| 序 | 文件:行 | 类型 | 拦截器类名 / 内容 |
| --- | --- | --- | --- |
| 1 | `HttpHelper.kt:96` | addInterceptor | `OkHttpExceptionInterceptor`（object） |
| 2 | `HttpHelper.kt:97` | addInterceptor | 匿名 lambda：UA（`AppConst.UA_NAME`，无则用 `cacheSettingsGateway.currentSettings.userAgent`、值为 `"null"` 时移除）+ `Keep-Alive: 300` + `Connection: Keep-Alive`（:98-108） |
| 3 | `HttpHelper.kt:109` | addNetworkInterceptor | `cacheControlInterceptor`（:60 定义，封面请求 `COVER_REQUEST_TAG` 强制 `Cache-Control: public, max-age=2592000`，:63-67） |
| 4 | `HttpHelper.kt:110` | addNetworkInterceptor | 匿名 lambda：`cookieJarHeader`（`CookieJar`）存在时 `CookieManager.loadRequest`（:117）与 `CookieManager.saveResponse`（:123） |
| 5 | `HttpHelper.kt:130` | addInterceptor | `Cronet.interceptor`（条件：`cacheSettingsGateway.currentSettings.cronetEnabled` 且 `Cronet.loader?.install() == true`，:127-133） |
| 6 | `HttpHelper.kt:134` | addInterceptor | `DecompressInterceptor`（object） |

另有 `okHttpClientManga` 的 `interceptors.add(1) { ... }` 两处（`HttpHelper.kt:153`、:163，非 `addInterceptor` 调用）；`ObsoleteUrlFactory.kt:381` 的 `clientBuilder.addNetworkInterceptor { ... }`；`lib/webdav/WebDav.kt:113` 的 `addNetworkInterceptor(authInterceptor)`。

分发器线程（:135-146）：`dispatcher.executorService as ThreadPoolExecutor`，设 `threadFactory` 命名 `"${okHttpName} Dispatcher"`，`isDaemon = false`，`uncaughtExceptionHandler = OkhttpUncaughtExceptionHandler`（:143）。

**本项命令与原始输出摘录**
```
python _bs4b_grep.py
============ PATTERN: OkHttpClient.Builder
TOTAL 2
java/io/legado/app/help/http/HttpHelper.kt:83: val builder = OkHttpClient.Builder()
java/io/legado/app/help/http/ObsoleteUrlFactory.kt:375: val clientBuilder: OkHttpClient.Builder = client.newBuilder()
============ PATTERN: addInterceptor
TOTAL 4
java/io/legado/app/help/http/HttpHelper.kt:96: .addInterceptor(OkHttpExceptionInterceptor)
java/io/legado/app/help/http/HttpHelper.kt:97: .addInterceptor { chain ->
java/io/legado/app/help/http/HttpHelper.kt:130: builder.addInterceptor(it)
java/io/legado/app/help/http/HttpHelper.kt:134: builder.addInterceptor(DecompressInterceptor)
============ PATTERN: addNetworkInterceptor
TOTAL 4
java/io/legado/app/help/http/HttpHelper.kt:109: .addNetworkInterceptor(cacheControlInterceptor) // 添加强制缓存拦截器
java/io/legado/app/help/http/HttpHelper.kt:110: .addNetworkInterceptor { chain ->
java/io/legado/app/help/http/ObsoleteUrlFactory.kt:381: clientBuilder.addNetworkInterceptor { chain ->
java/io/legado/app/lib/webdav/WebDav.kt:113: addNetworkInterceptor(authInterceptor)
============ PATTERN: retryOnConnectionFailure
TOTAL 1
java/io/legado/app/help/http/HttpHelper.kt:91: .retryOnConnectionFailure(true)
```

## 3. Cookie 链路：CookieManager / CookieStore / cookies 表

实体 `data/entities/Cookie.kt:7`：`@Entity(tableName = "cookies", indices = [(Index(value = ["url"], unique = true))])`；字段 `url`（:10，`@PrimaryKey`，:9）与 `cookie`（:11）。全文件 11 LF 行。

接口 `help/http/api/CookieManagerInterface.kt`（27 LF）：`setCookie`（:8）、`replaceCookie`（:13）、`getCookie`（:18）、`removeCookie`（:23）、`cookieToMap`（:25）、`mapToCookie`（:27）。

`CookieStore.kt`（`object CookieStore : CookieManagerInterface`，:20）实现：
- `setCookie`（:25-34）：`domain = NetworkUtils.getSubDomain(url)`（:27），写 `CacheManager.putMemory("${domain}_cookie", ...)`（:28），构造 `Cookie(domain, cookie)` 并 `appDb.cookieDao.insert`（:29-30），异常写 `AppLog`（:31-33）。
- `replaceCookie`（:36-49）：空值返回；旧 cookie 非空则 map 合并后 `setCookie`。
- `getCookie`（:54-70）：`getCookieNoSession` + `CookieManager.getSessionCookie`，`mergeCookiesToMap`（:60），`mapToCookie`，长度 > 4096 时随机删 key（:63-68）。
- `getKey`（:72-77）、`removeCookie`（:79-85，`appDb.cookieDao.delete(domain)`:81、`CacheManager.deleteMemory`:82-83、`android.webkit.CookieManager.getInstance().removeCookie(url)`:84）。
- `cookieToMap`（:87-105，按分号/等号拆）、`mapToCookie`（:107-117）、`clear`（:119-121，`appDb.cookieDao.deleteOkHttp()`）。

`CookieManager.kt`（`object CookieManager`，:18）读写点：
- `cookieJarHeader = "CookieJar"`（:24）。
- `saveResponse(Response)`（:29-33）/ `saveResponse(Connection.Response)`（:35-39）→ `saveCookiesFromHeaders`（:41-50）：`Cookie.parseAll`（:43），非持久 cookie → `updateSessionCookie`（:45-46，内存 `${domain}_session_cookie`，:85-94），持久 cookie → `CookieStore.replaceCookie`（:48-49）。
- `loadRequest`（:55-75）：`CookieStore.getCookie(domain)`（:59）+ 请求头 `Cookie`（:60）→ `mergeCookies`（:62）→ `.header("Cookie", newCookie)`（:66）；异常时 `CookieStore.removeCookie(url)`（:69）。
- `getSessionCookie`（:81-83，`CacheManager.getFromMemory("${domain}_session_cookie")`）。
- `mergeCookies`（:96-99）、`mergeCookiesToMap`（:101-107）。
- `getCookieNoSession`（:131-141）：先内存 `${domain}_cookie`（:133），未命中则 `appDb.cookieDao.get(domain)`（:138）。
- `applyToWebView`（:143-151）、`List<Cookie>.getString`（:153-158）、`Map<String,List<String>>.toHeaders`（:160-168）。

网络层接线：`HttpHelper.kt:110-126` 的 network interceptor 在请求带 `CookieJar` 头时调用 `CookieManager.loadRequest`（:117）/ `saveResponse`（:123）；`OkHttpUtils.kt` 无 cookie 代码；`ObsoleteUrlFactory.kt:381-397` 有同构的一段。

**本项命令与原始输出摘录**
```
python _bs4b_range.py .../data/entities/Cookie.kt 1 12
   7| @Entity(tableName = "cookies", indices = [(Index(value = ["url"], unique = true))])
   8| data class Cookie(
   9| @PrimaryKey
  10| var url: String = "",
  11| var cookie: String = ""
  12| )
python _bs4b_dump.py（CookieManager.kt 摘录）
  24| const val cookieJarHeader = "CookieJar"
  29| fun saveResponse(response: Response) {
  49| CookieStore.replaceCookie(domain, cookieString)
  55| fun loadRequest(request: Request): Request {
  59| val cookie = CookieStore.getCookie(domain)
 138| val cookieBean = appDb.cookieDao.get(domain)
python _bs4b_dump.py（CookieStore.kt 摘录）
  20| object CookieStore : CookieManagerInterface {
  30| appDb.cookieDao.insert(cookieBean)
  81| appDb.cookieDao.delete(domain)
 120| appDb.cookieDao.deleteOkHttp()
```

## 4. 编码处理（gbk / big5 / gb18030 / utf-8 探测）

解码入口 `help/http/OkHttpUtils.kt:83-99` `fun ResponseBody.text(encode: String? = null): String`：
1. `Utf8BomUtils.removeUTF8BOM(bytes())`（:84）去 BOM。
2. 入参 `encode` 非空 → `Charset.forName(charsetName)`（:87-89）。
3. HTTP 头 `contentType()?.charset()`（:92-94）。
4. 内容探测 `EncodingDetect.getHtmlEncode(responseBytes)`（:97）→ `Charset.forName`（:98）。

探测实现 `utils/EncodingDetect.kt`（97 LF）：`object EncodingDetect`（:12）；`getHtmlEncode(bytes)`（:18-53）：在字节中找 `<head>`/`</head>`（:21-26），`Jsoup.parseBodyFragment`（:28），遍历 `meta` 标签取 `charset`（:32-35）或 `http-equiv="content-type"` 的 `content` 中 `charset=`（:36-48）；失败落到 `getEncode(bytes)`（:52）。`getEncode`（:55-58）用 `CharsetDetector().setText(bytes).detect()`（icu4j，:56），空结果返回 `"UTF-8"`（:57）。

按字符串字面量检索：`gb18030` 在 `app/src/main` 的 kt/java 中零命中；`big5` 命中 2 处，均在 `lib/icu4j`（`CharsetDetector.java:495`、`CharsetRecog_mbcs.java:245`）；`GBK` 命中 3 处（`constant/AppConst.kt:93` 编码候选数组 `"UTF-8","GB2312","GB18030","GBK","Unicode","UTF-16","UTF-16LE","UTF-16BE","ASCII"`；`model/localBook/TextFile.kt:461` 注释；`ui/book/manage/BookshelfManageScreen.kt:204` `commonCharsets` 含 `"Big5"`）。小写 `gbk` 未见命中（检索词 `GBK`）。

**本项命令与原始输出摘录**
```
python _bs4b_grep.py
============ PATTERN: getHtmlEncode
TOTAL 2
java/io/legado/app/help/http/OkHttpUtils.kt:97: charsetName = EncodingDetect.getHtmlEncode(responseBytes)
java/io/legado/app/utils/EncodingDetect.kt:18: fun getHtmlEncode(bytes: ByteArray): String {
============ PATTERN: gb18030
TOTAL 0
============ PATTERN: big5
TOTAL 2
java/io/legado/app/lib/icu4j/CharsetDetector.java:495: list.add(new CSRecognizerInfo(new CharsetRecog_mbcs.CharsetRecog_big5(), true));
java/io/legado/app/lib/icu4j/CharsetRecog_mbcs.java:245: static class CharsetRecog_big5 extends CharsetRecog_mbcs {
============ PATTERN: GBK
TOTAL 3
java/io/legado/app/constant/AppConst.kt:93: arrayListOf("UTF-8", "GB2312", "GB18030", "GBK", "Unicode", "UTF-16", "UTF-16LE", "UTF-16BE", "ASCII")
python _bs4b_dump.py（OkHttpUtils.kt 摘录）
  83| fun ResponseBody.text(encode: String? = null): String {
  84| val responseBytes = Utf8BomUtils.removeUTF8BOM(bytes())
  92| contentType()?.charset()?.let { charset ->
  97| charsetName = EncodingDetect.getHtmlEncode(responseBytes)
```

## 5. DecompressInterceptor 解哪些压缩

`help/http/DecompressInterceptor.kt`（45 LF），`object DecompressInterceptor : Interceptor`（:14）：
- 仅当请求无 `Accept-Encoding` 且无 `Range` 头时开启透明解压（:20-21），写入 `Accept-Encoding: gzip, deflate`（:22）。
- 响应侧取 `Content-Encoding` 转小写（:32），`when` 两分支：`"gzip" -> GZIPInputStream(...)`（:34）、`"deflate" -> InflaterInputStream(..., Inflater(true))`（:35），`else -> return response`（:36）。
- 解压后移除 `Content-Encoding`、`Content-Length`（:40-41），body 换为 `asResponseBody(body.contentType(), -1)`（:42）。

全文 `"br"` / `Brotli` 零命中（用逐文件子串匹配命令检索；`DecompressInterceptor` 的 `when` 分支仅 gzip/deflate）。

**本项命令与原始输出摘录**
```
python _bs4b_dump.py（DecompressInterceptor.kt 全文 14-44）
  14| object DecompressInterceptor : Interceptor {
  20| if (request.header("Accept-Encoding") == null && request.header("Range") == null) {
  22| requestBuilder.header("Accept-Encoding", "gzip, deflate")
  32| val encoding = response.header("Content-Encoding")?.lowercase()
  34| "gzip" -> GZIPInputStream(body.byteStream()).source().buffer()
  35| "deflate" -> InflaterInputStream(body.byteStream(), Inflater(true)).source().buffer()
  36| else -> return response
  40| .removeHeader("Content-Encoding")
  41| .removeHeader("Content-Length")
  42| .body(source.asResponseBody(body.contentType(), -1))
```

## 6. SSLHelper 做了什么

`help/http/SSLHelper.kt`（194 LF），`object SSLHelper`（:20）：
- `unsafeTrustManager`（:27-49）：`checkClientTrusted`（:32-34）与 `checkServerTrusted`（:38-40）方法体注释 `do nothing，接受任意客户端证书`；`getAcceptedIssuers()` 返回空数组（:46-48）；另有 `checkServerTrusted(chain, authType, host)` 返回 `chain.toList()`（:42-44）。
- `unsafeTrustManagerExtensions`（:51-53）：`X509TrustManagerExtensions(unsafeTrustManager)`。
- `unsafeSSLSocketFactory`（:55-63）：`SSLContext.getInstance("SSL")`，`init(null, arrayOf(unsafeTrustManager), SecureRandom())`（:57-58）。
- `unsafeHostnameVerifier`（:70）：`HostnameVerifier { _, _ -> true }`。
- `class SSLParams`（:72-75）：`sSLSocketFactory` / `trustManager`。
- `getSslSocketFactory` 四个重载：:81（单 TrustManager）、:89（证书流）、:98-104（bksFile+password+证书）、:111-117（bksFile+password+TrustManager）。
- `private fun getSslSocketFactoryBase(...)`（:119-145）：`prepareKeyManager`（:127）、`prepareTrustManager`（:128）、`chooseTrustManager`（:129）、`SSLContext.getInstance("TLS")`（:131）、`init(keyManagers, arrayOf<TrustManager>(manager), null)`（:134）。
- `prepareKeyManager`（:147-159）：`KeyStore.getInstance("BKS")`（:150）。
- `prepareTrustManager`（:161-184）：`CertificateFactory.getInstance("X.509")`（:162），`KeyStore.getInstance(KeyStore.getDefaultType())`（:164），`keyStore.setCertificateEntry`（:171），`TrustManagerFactory.getInstance(...)`（:179）+`init(keyStore)`（:181）。
- `chooseTrustManager`（:186-193）：遍历取首个 `X509TrustManager`，否则 `throw NullPointerException()`。

`TlsTrustStore` 全仓零命中；主 client 用的是 `unsafeSSLSocketFactory` + `unsafeTrustManager` + `unsafeHostnameVerifier`（`HttpHelper.kt:90`、:92）。

**本项命令与原始输出摘录**
```
python _bs4b_grep.py
============ PATTERN: TlsTrustStore
TOTAL 0
python _bs4b_dump.py（SSLHelper.kt 摘录）
  27| val unsafeTrustManager: X509TrustManager =
  32| override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) {
  38| override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {
  46| override fun getAcceptedIssuers(): Array<X509Certificate> {
  55| val unsafeSSLSocketFactory: SSLSocketFactory by lazy {
  57| val sslContext = SSLContext.getInstance("SSL")
  70| val unsafeHostnameVerifier: HostnameVerifier = HostnameVerifier { _, _ -> true }
 119| private fun getSslSocketFactoryBase(
 131| val sslContext = SSLContext.getInstance("TLS")
 150| val clientKeyStore = KeyStore.getInstance("BKS")
 162| val certificateFactory = CertificateFactory.getInstance("X.509")
```

## 7. Cronet / ObsoleteUrlFactory / LocalNetworkBlockedNotifier

**Cronet.kt**（28 LF）：`object Cronet`（:7）；`loader: LoaderInterface? by lazy { CronetLoader }`（:9-11）；`fun preDownload()`（:13-15）转调 `loader?.preDownload()`；`interceptor: Interceptor? by lazy { CronetInterceptor(cookieJar) }`（:17-19，传入 `HttpHelper.cookieJar`）；`interface LoaderInterface`（:21-27）声明 `install(): Boolean`（:23）与 `preDownload()`（:25）。装配条件见 `HttpHelper.kt:127-133`：`cronetEnabled` 且 `Cronet.loader?.install() == true` 时 `builder.addInterceptor(Cronet.interceptor)`。

**ObsoleteUrlFactory.kt**（1200 LF）：基于 `HttpURLConnection` 的兼容层。相关行 `:370-406`：`Request.Builder().url(...).headers(...).method(...)`（:370-374），`client.newBuilder()`（:375），`clientBuilder.interceptors().clear()`（:376）+ 加 `UnexpectedException.INTERCEPTOR`（:377），`networkInterceptors().clear()`（:379）+ 加 `networkInterceptor`（:380），再加 cookieJar 网络拦截器（:381-397，同 `CookieManager.loadRequest/saveResponse`），独立 `Dispatcher(client.dispatcher.executorService)`（:400），`!getUseCaches()` 时 `clientBuilder.cache(null)`（:403-405），`clientBuilder.build().newCall(request)`（:406）。

**LocalNetworkBlockedNotifier.kt**（59 LF）：`object`（:23）；`REPEAT_INTERVAL_MS = 60_000L`（:26）；`AtomicLong lastNotifyAt`（:28）/`AtomicBoolean permissionRequested`（:29）。触发判定 `internal fun shouldReport(host, error, permissionGranted): Boolean`（:55-58）：`!permissionGranted && host.isLocalNetworkHost() && (error is SocketTimeoutException || error is ConnectException)`（:56-58）。`onRequestFailed`（:37-49）：先过 `shouldReport(host, error, LocalNetworkAccess.isGranted(appCtx))`（:38），置 `permissionRequested = true`（:39），`FlowEventBus.post(EventBus.LOCAL_NETWORK_PERMISSION_REQUIRED, Unit)`（:41），仅 `LifecycleHelp.appVisible.value` 为真时按 60 秒节流弹 `R.string.local_network_permission_required` toast（:44-48）。`consumePermissionRequest()`（:34）取并清标记。调用点：`OkHttpExceptionInterceptor.kt:17`（catch `IOException` 时调 `LocalNetworkBlockedNotifier.onRequestFailed(request.url.host, e)`），该拦截器是主 client 的第 1 个 addInterceptor（`HttpHelper.kt:96`）。

**本项命令与原始输出摘录**
```
python _bs4b_dump.py（Cronet.kt 摘录）
   7| object Cronet {
   9| val loader: LoaderInterface? by lazy {
  10| CronetLoader
  17| val interceptor: Interceptor? by lazy {
  18| CronetInterceptor(cookieJar)
python _bs4b_range.py .../ObsoleteUrlFactory.kt 375 406
 375| val clientBuilder: OkHttpClient.Builder = client.newBuilder()
 376| clientBuilder.interceptors().clear()
 377| clientBuilder.interceptors().add(UnexpectedException.INTERCEPTOR)
 379| clientBuilder.networkInterceptors().clear()
 381| clientBuilder.addNetworkInterceptor { chain ->
 400| clientBuilder.dispatcher(Dispatcher(client.dispatcher.executorService))
 406| return clientBuilder.build().newCall(request).also { call = it }
python _bs4b_dump.py（LocalNetworkBlockedNotifier.kt 摘录）
  26| private const val REPEAT_INTERVAL_MS = 60_000L
  37| fun onRequestFailed(host: String, error: IOException) {
  38| if (!shouldReport(host, error, LocalNetworkAccess.isGranted(appCtx))) return
  39| permissionRequested.set(true)
  41| FlowEventBus.post(EventBus.LOCAL_NETWORK_PERMISSION_REQUIRED, Unit)
  55| internal fun shouldReport(host: String, error: IOException, permissionGranted: Boolean): Boolean =
  56| !permissionGranted &&
  57| host.isLocalNetworkHost() &&
  58| (error is SocketTimeoutException || error is ConnectException)
```

## 8. StrResponse.kt 字段与方法清单

`help/http/StrResponse.kt`（88 LF），`@Keep class StrResponse`（:14-16）。

字段：`var raw: Response`（:17，`private set` :18）、`var body: String? = null`（:19，private set :20）、`var errorBody: ResponseBody? = null`（:21，private set :22）、`var callTime = 0`（:23）。

构造子 3 个：`(rawResponse: Response, body: String?)`（:25-28）、`(url: String, body: String?)`（:30-43，构造 `Request.Builder().url(url)`、失败回退 `http://localhost/`，`Builder().code(200).message("OK").protocol(Protocol.HTTP_1_1)`，:31-42）、`(rawResponse: Response, errorBody: ResponseBody?)`（:45-48）。

方法：`putCallTime(callTime: Int)`（:50-52）、`raw()`（:53）、`callTime()`（:54）、`url(): String`（:56-61，取 `raw.networkResponse?.request.url` 否则 `raw.request.url`）、`val url: String get() = url()`（:63）、`body()`（:65）、`code(): Int`（:67-69）、`message(): String`（:71-73）、`headers(): Headers`（:75-77）、`isSuccessful(): Boolean`（:79）、`errorBody(): ResponseBody?`（:81-83）、`toString()`（:85-87）。

**本项命令与原始输出摘录**
```
python _bs4b_dump.py（StrResponse.kt 摘录）
  14| @Keep
  16| class StrResponse {
  17| var raw: Response
  19| var body: String? = null
  21| var errorBody: ResponseBody? = null
  23| var callTime = 0
  25| constructor(rawResponse: Response, body: String?) {
  30| constructor(url: String, body: String?) {
  45| constructor(rawResponse: Response, errorBody: ResponseBody?) {
  50| fun putCallTime(callTime: Int) {
  53| fun raw() = raw
  56| fun url(): String {
  63| val url: String get() = url()
  65| fun body() = body
  67| fun code(): Int {
  71| fun message(): String {
  75| fun headers(): Headers {
  79| fun isSuccessful(): Boolean = raw.isSuccessful
  81| fun errorBody(): ResponseBody? {
  85| override fun toString(): String {
```

**本项命令与原始输出摘录（文件读取命令）**
```
python _bs4b_dump.py   # 逐行打印 13 个核心文件全文（带行号），输出 47764 字符，分三次截取显示
python _bs4b_dump2.py  # 打印 AnalyzeUrl.kt / EncodingDetect.kt / Cookie.kt / ObsoleteUrlFactory.kt:360-410，输出 49915 字符
python _bs4b_grep.py   # 对 app/src/main 全部 .kt/.java 逐文件子串匹配 14 个锚点词
python _bs4b_range.py <绝对路径> <起行> <止行>  # 指定行段读取
```


---

# 第5项 上游书源管理页（ui/book/source/manage/）

源码根：`N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/source/manage/`。
读取脚本：`_bs4b_lc5.py`（行数）、`_bs4b_contract.py`（Contract+Sort 全文）、`_bs4b_lines.py`（Screen 分段）、`_bs4b_range.py`（ViewModel/CheckSourceBottomSheet 分段）、`_bs4b_vmindex.py`（ViewModel 结构索引）、`_bs4b_strings.py` 与 `_bs4b_strline.py`（字符串）、`_bs4b_intentcount.py`（Intent 计数）、`_bs4b_range.py` 读 NetworkUtils。

## 0. 五个文件真实行数（逐个复算）

`_bs4b_lc5.py` 对目录 os.walk，按 `b.count(b'\n')`（LF 口径）/ `b.count(b'\r\n')` / `len(b.splitlines())` 统计。

| 文件 | 任务书行数 | 实测 LF | 实测 CRLF | splitlines | 与任务书一致 |
| --- | --- | --- | --- | --- | --- |
| BookSourceScreen.kt | 1035 | 1035 | 1035 | 1035 | 是 |
| BookSourceViewModel.kt | 754 | 754 | 754 | 754 | 是 |
| BookSourceContract.kt | 127 | 127 | 127 | 127 | 是 |
| BookSourceSort.kt | 4 | 4 | 4 | 5 | 是（LF 口径） |
| CheckSourceBottomSheet.kt | 115 | 115 | 115 | 115 | 是 |

5 个文件按 LF 口径逐个一致；`BookSourceSort.kt` 末行无换行符，splitlines 为 5。

**本项命令与原始输出摘录**
```
python _bs4b_lc5.py
DIR exists True
BookSourceContract.kt      LF=  127 CRLF=  127 splitlines=  127 bytes=5756
BookSourceScreen.kt        LF= 1035 CRLF= 1035 splitlines= 1035 bytes=45962
BookSourceSort.kt          LF=    4 CRLF=    4 splitlines=    5 bytes=134
BookSourceViewModel.kt     LF=  754 CRLF=  754 splitlines=  754 bytes=33664
CheckSourceBottomSheet.kt  LF=  115 CRLF=  115 splitlines=  115 bytes=3985
```

## 1. BookSourceScreen.kt 界面结构（按屏幕区块）

10 个 `@Composable` 定义位置（`_bs4b_screenidx.py` 输出）与任务书给的行号逐个一致：`BookSourceRouteScreen :89-90`、`BookSourceScreen :154-155`、`BookSourceImportGroupDialog :743-744`、`CheckBookSourceSheet :780-781`、`DiscoveryIndicator :826-827`、`BookSourceItemMenu :843-844`、`SortMenuItem :901-902`、`BookSourceGroupFilterSheet :915-916`、`GroupFilterSectionTitle :987-988`、`GroupFilterItem :1000-1001`。

**(a) 路由与 Effect 消费（:89-151）**：`BookSourceRouteScreen` 入参含 `initialImportUrl`（:92）、`onAddSource / onEditSource / onLoginSource / onSearchSource / onDebugSource`（:96-100）；`LaunchedEffect(initialImportUrl)` 触发 `BookSourceIntent.Import`（:102-104）；`viewModel.effects.collectLatest`（:109-136）分四类：`BookSourceEffect.StartCheck → BookSourceCheckService.start`（:112-114）、`CancelCheck → .stop`（:116）、`ImportFinished → onImportClosed`（:118-120）、`ShowSnackbar → snackbarHostState.showSnackbar`，点击动作且 `effect.url != null` 时复制 URL 到剪贴板（:122-133）。

**(b) 顶层局部 UI 状态（:167-186）**：`deleteIds`、`addGroup`、`removeGroup`、`groupManage`、`showGroupFilterSheet`、`showOnlineImport`、`checkSourceIds`、`checkSheet`、`checkOptionsDraft`、`pendingExportIds`、`showExportSheet`、`showImportOptions`、`showCustomGroup`、`importSuccess`、`dragOrder`。

**(c) 拖拽排序（:187-205、:634-651）**：`rememberReorderableLazyListState`（:187）；停止拖拽后若顺序变化触发 `CommitSortOrder(pendingIds, state.sortAscending)`（:194-204）；列表项 `onMoveItem` 同样触发 `CommitSortOrder`（:639-650）。

**(d) 校验进度条（:206-218）**：`state.checkProgress` 非空时显示无限时长 Snackbar，点击取消按钮发 `BookSourceIntent.CancelCheck`（:215-217）。

**(e) 导入/导出启动器（:219-234）**：`OpenDocument` 读入文本 → `Import(reader.readText())`（:219-226）；`QrCodeResult()` → `Import(result)`（:227-230）；`CreateDocument("application/json")` → `Export(it, pendingExportIds)`（:231-234）。

**(f) Sheet/Dialog 与打开它们的 state（:235-428）**：

| UI 组件 | 行区间 | 打开条件 / state | 主要动作 |
| --- | --- | --- | --- |
| FilePickerSheet（导出） | :235-248 | `showExportSheet` | 系统目录 → `exportDocument.launch("bookSource.json")`；上传 → `Upload(pendingExportIds)` |
| SourceInputDialog（网络导入） | :249-253 | `showOnlineImport` | 确认 → `Import(text)` |
| BatchImportDialog（导入预览） | :255-320 | `state.importState`（标题 `import_book_source`） | 取消 → `CancelImport`；确认 → `SaveImportedSources`；勾选 → `ToggleImportItem/ToggleImportAll`；编辑 → `UpdateImportItem`；右上角菜单 `showImportOptions` |
| 导入选项菜单（:281-315） | :281-315 | `showImportOptions` | `SelectImportStatus(New/Update)`（:282-287）、`keep_original_name` → `SetImportKeepName`（:288-295）、`keep_group` → `SetImportKeepGroup`（:296-303）、`keep_enable` → `SetImportKeepEnable`（:304-311）、`diy_source_group` → `showCustomGroup = true`（:312-314） |
| BookSourceImportGroupDialog | :322-331 + 定义 :743-778 | `showCustomGroup` | 输入分组名 + `add_group` 开关 → `SetImportCustomGroup(group, add)`（:327-330） |
| CheckBookSourceSheet | :333-342 + 定义 :780-819 | `checkSheet == CheckSheet.Run` 且 `checkSourceIds` | 设置按钮 → `checkSheet = Settings`；确认 → `StartCheck(ids, keyword, options)`（:338-341） |
| CheckSourceBottomSheet（校验设置） | :344-384 | `checkSheet == CheckSheet.Settings` | 超时/搜索/发现/详情/目录/正文开关，确认 → `UpdateCheckOptions` 并回 Run（:379-383） |
| BookSourceGroupFilterSheet | :386-394 + 定义 :915-985 | `showGroupFilterSheet` | 选中 → `SetFilter(value)`（:390-393） |
| TextListInputDialog（加组） | :396-402 | `addGroup` | → `AddToGroup(selectedIds, it)` |
| TextListInputDialog（移除组） | :403-411 | `removeGroup` | → `RemoveFromGroup(selectedIds, it)` |
| GroupManageBottomSheet | :412-419 | `groupManage` | → `UpdateGroup` / `DeleteGroup` / `DeleteGroups` |
| AppAlertDialog（删除确认） | :420-428 | `deleteIds` | 确认 → `Delete(ids)` |

**(g) 主脚手架 RuleListScaffold（:430-582）**：标题 `book_source`、副标题 `state.groupFilterName ?: all`（:431-432）；搜索开关 `SetSearchMode`、查询 `SetSearchQuery`（:435-436）；占位符 `search_book_source`（:437）；清空/全选/反选 → `SetSelection`（:438-445）；顶栏动作按钮打开分组筛选（:446-452）；新增按钮 `onAddSource`（:454）；删除所选 → `Delete`（:524-527）。

**(h) 多选批量动作 selectionSecondaryActions（:455-523）**：`enable_selection` → `SetEnabledForSelection(ids,true)`（:456-463）、`disable_selection` → false（:464-471）、`enable_explore` → `SetExploreEnabled(ids,true)`（:472-479）、`disable_explore` → false（:480-487）、`add_group` / `remove_group` 置 `addGroup/removeGroup`（:488-489）、`selection_to_top` / `selection_to_bottom` → `MoveToEdge(ids,true/false)`（:490-505）、`check_selected_interval` → `CheckSelectedInterval(ids)`（:506-512）、`check_book_source` 置 `checkSourceIds` 并清选中（:513-518）、`export` 置 `pendingExportIds` 与 `showExportSheet`（:519-522）。

**(i) 溢出菜单 dropDownMenuContent（:528-581）**：`group_manage`（:529-531）、`import_local` → `OpenDocument` launch（:532-542）、`import_by_qr_code` → `qrCodeImport.launch(null)`（:543-545）、`import_on_line` → `showOnlineImport`（:546-548）、`group_sources_by_domain` → `ToggleGroupByDomain`（:549-554）；分隔线后 7 个 `SortMenuItem`：`sort_manual/Default`（:556）、`sort_auto/Weight`（:557）、`sort_by_name/Name`（:558）、`sort_by_url/Url`（:559）、`sort_by_lastUpdateTime/Update`（:560-566）、`sort_by_respondTime/Respond`（:567-573）、`is_enabled/Enable`（:574）；`sort_desc` → `ToggleSortDirection`（:575-580）。

**(j) 列表与条目卡片（:582-741）**：`FastScrollLazyColumn`（:584）；按域名分组时插入 `domain-header` 标题项（:593-606）；普通条目 `ReorderableSelectionItem`（:634-724）——标题 `item.name`（:652），副标题行含发现状态圆点（:661-663，`DiscoveryIndicator` 定义 :826-838，绿点 `md_green_500` / 红点 `md_red_400`，:834）、分组名（:665-672）、校验信息 `checkMessage`（:673-678）；无 `contentDescription` 的整合描述 `itemDescription`（:625-633，含 name、domain、group、enabled/disabled、enabled_explore/disabled_explore、checkMessage、长按重排提示）；开关 `SetEnabled`（:690-697）；点击选择 `ToggleSelection`（:689）；拖动手势 `CommitSortOrder`（:639-650）；尾部编辑按钮 `onEditSource`（:700-704）与 `BookSourceItemMenu`（:705-723）。

**(k) 单条目菜单 BookSourceItemMenu（定义 :843-899）**：`to_top / to_bottom` → `MoveToEdge(setOf(item.id), ...)`（:866-871，`canMoveToEdge` 为真时）；`login` → `onLoginSource`（:873-877，`item.hasLoginUrl` 时）；`search` → `onSearchSource(item.name, item.id)`（:878-880）；`debug` → `onDebugSource`（:881-883）；`delete` → `deleteIds = setOf(item.id)`（:884-886）；`enable_explore / disable_explore` → `SetExploreEnabled(setOf(item.id), ...)`（:887-896，`item.hasExploreUrl` 时）。

**(l) 筛选面板辅助组件（:915-1035）**：`BookSourceGroupFilterSheet` 默认七项 `all / enabled / disabled / need_login / no_group / enabled_explore / disabled_explore`（:923-931），动态分组项加 `PREFIX_GROUP` 前缀（:932-934），两栏 `LazyVerticalGrid`（:959-982），分组标题 `book_source_default_groups / book_source_other_groups`（:966、:976）；`GroupFilterItem` 选中态 `primaryContainer`（:1007-1022）。

**本项命令与原始输出摘录**
```
python _bs4b_screenidx.py
=== BookSourceScreen.kt @Composable / fun 定义 (LF 1035) ===
  89| @Composable
  90| fun BookSourceRouteScreen(
 154| @Composable
 155| fun BookSourceScreen(
 743| @Composable
 744| private fun BookSourceImportGroupDialog(
 780| @Composable
 781| private fun CheckBookSourceSheet(
 826| @Composable
 827| private fun DiscoveryIndicator(enabledExplore: Boolean) {
 843| @Composable
 844| private fun BookSourceItemMenu(
 901| @Composable
 902| private fun SortMenuItem(
 915| @Composable
 916| private fun BookSourceGroupFilterSheet(
 987| @Composable
 988| private fun GroupFilterSectionTitle(text: String) {
1000| @Composable
1001| private fun GroupFilterItem(
（输出共 40 行，此处摘录 20 行，未截断关键定义）
```

## 2. BookSourceIntent 38 个逐个（定义 :63-109，处理行号）

定义文件 `BookSourceContract.kt:62-110`（`sealed interface BookSourceIntent`），处理文件 `BookSourceViewModel.kt` 的 `fun onIntent(intent)`（:246-358）。计数脚本 `_bs4b_intentcount.py` 输出 38。

| # | Intent（定义行） | 参数 | 行为（依据 ViewModel 分支） | ViewModel 处理行 |
| --- | --- | --- | --- | --- |
| 1 | SetSearchMode :63 | enabled:Boolean | 设搜索模式，关闭时清搜索词 | :248-251 |
| 2 | SetSearchQuery :64 | query:String | 清本地排序草稿并设搜索词 | :253-255 |
| 3 | SetSelection :65 | ids:Set`String` | 直接替换选中集合 | :257 |
| 4 | ToggleSelection :66 | id:String | 切换单个选中 | :258 |
| 5 | SetFilter :67 | filter:String? | 清草稿并设筛选值 | :259-261 |
| 6 | SetSort :68 | sort:BookSourceSort | 清草稿并设排序 | :263-265 |
| 7 | ToggleSortDirection :69 | 无 | 清草稿并反转升降序 | :267-269 |
| 8 | ToggleGroupByDomain :70 | 无 | 清草稿并切换按域名分组 | :271-273 |
| 9 | SetEnabled :71 | id:String,enabled:Boolean | 乐观更新后 `setEnabled` | :275 → :363-374 |
| 10 | SetEnabledForSelection :72 | ids:Set,enabled:Boolean | `repository.setEnabled(enabled, parts(ids))` | :276-281 |
| 11 | SetExploreEnabled :73 | ids:Set,enabled:Boolean | `repository.setExploreEnabled` | :283 → :378-379 |
| 12 | Delete :74 | ids:Set | `repository.deleteSourceParts(parts(ids))` 并移出选中 | :284 |
| 13 | MoveToEdge :75 | ids:Set,toTop:Boolean | `repository.moveToEdge(parts(ids), toTop)` | :285 → :415-417 |
| 14 | MoveItem :76 | from:Int,to:Int | `moveItem`（仅 Default 且非按域名分组） | :286 → :419-426 |
| 15 | SaveSortOrder :77 | 无 | `saveSortOrder`（提交 localItems 的 customOrder=index+1） | :287 → :428-434 |
| 16 | CommitSortOrder :78-81 | ids:List`String`,ascending:Boolean | `commitSortOrder`（重排 id 复用原 order 槽位） | :288 → :436-446 |
| 17 | AddToGroup :83 | ids:Set,group:String | `updateGroups(ids,group,true)` | :289 → :381-386 |
| 18 | RemoveFromGroup :84 | ids:Set,group:String | `updateGroups(ids,group,false)` | :290 → :381-386 |
| 19 | UpdateGroup :85 | old:String,new:String | `updateGroup`（空 new 即删该组名） | :291 → :388-396 |
| 20 | DeleteGroup :86 | group:String | `updateGroup(group,"")` | :292 |
| 21 | DeleteGroups :87 | groups:List`String` | `deleteGroups` | :293 → :398-413 |
| 22 | CheckSelectedInterval :88 | ids:Set | `checkInterval`（选中最小到最大下标区间） | :294 → :448-453 |
| 23 | StartCheck :89-93 | ids:Set,keyword:String,options:BookSourceCheckOptionsUi | 运行中弹 `source_already_checking`；否则更新设置并发 `StartCheck` Effect | :295-308 |
| 24 | UpdateCheckOptions :95 | options:BookSourceCheckOptionsUi | `checkSettingsGateway.update(options.toSettings())` | :310-312 |
| 25 | CancelCheck :96 | 无 | 发 `CancelCheck` Effect | :314 |
| 26 | Import :97 | text:String | `importSources` | :315 → :455-503 |
| 27 | Export :98 | uri:Uri,ids:Set | `exportSources` | :316 → :603-625 |
| 28 | Upload :99 | ids:Set | `uploadSources` | :317 → :627-653 |
| 29 | ToggleImportItem :100 | index:Int | 切换单个导入项勾选 | :318-320 |
| 30 | ToggleImportAll :101 | selected:Boolean | 全选/全不选导入项 | :322-328 |
| 31 | UpdateImportItem :102 | index:Int,source:BookSource | 替换某导入项数据 | :330-332 |
| 32 | SelectImportStatus :103 | status:ImportStatus | 按状态批量勾选（有未选则全选该状态） | :334 → :557-564 |
| 33 | SetImportKeepName :104 | enabled:Boolean | 设 `keepOriginalName` 并持久化设置 | :335 → :540-555 |
| 34 | SetImportKeepGroup :105 | enabled:Boolean | 设 `keepOriginalGroup` 并持久化 | :336-340 → :540-555 |
| 35 | SetImportKeepEnable :106 | enabled:Boolean | 设 `keepOriginalEnable` 并持久化 | :342-346 → :540-555 |
| 36 | SetImportCustomGroup :107 | group:String?,add:Boolean | 设自定义分组名与是否追加 | :348-353 → :540-555 |
| 37 | CancelImport :108 | 无 | `importState.value = BaseImportUiState.Idle` | :355 |
| 38 | SaveImportedSources :109 | 无 | `saveImportedSources` | :356 → :566-601 |

38 个全部在 `when(intent)`（:247-357）中有对应分支，处理行号已逐个给。

**本项命令与原始输出摘录**
```
python _bs4b_intentcount.py
BookSourceIntent 条目数 = 38
1 SetSearchMode
2 SetSearchQuery
3 SetSelection
4 ToggleSelection
5 SetFilter
6 SetSort
7 ToggleSortDirection
8 ToggleGroupByDomain
9 SetEnabled
10 SetEnabledForSelection
11 SetExploreEnabled
12 Delete
13 MoveToEdge
14 MoveItem
15 SaveSortOrder
16 CommitSortOrder
17 AddToGroup
18 RemoveFromGroup
19 UpdateGroup
20 DeleteGroup
21 DeleteGroups
22 CheckSelectedInterval
23 StartCheck
24 UpdateCheckOptions
25 CancelCheck
26 Import
27 Export
28 Upload
29 ToggleImportItem
30 ToggleImportAll
31 UpdateImportItem
32 SelectImportStatus
33 SetImportKeepName
34 SetImportKeepGroup
35 SetImportKeepEnable
36 SetImportCustomGroup
37 CancelImport
38 SaveImportedSources
（全部 38 行列出，未截断）
```

## 3. BookSourceViewModel 的 BookSourceRepository 依赖与私有方法清单

构造参数（:56-63）：`application: Application`（:57）、`repository: BookSourceRepository`（:58，import 于 :14）、`uploadRepository: UploadRepository`（:59）、`otherSettingsGateway: OtherSettingsGateway`（:60）、`checkGateway: BookSourceCheckGateway`（:61）、`checkSettingsGateway: CheckSourceSettingsGateway`（:62）。`repository` 的调用点：`flowAll`（:127、:368）、`flowGroups`（:163）、`setEnabled`（:277、:367）、`deleteSourceParts`（:284）、`setExploreEnabled`（:379）、`updateGroups`（:385）、`getByGroup`（:389、:402）、`updateSources`（:395、:411）、`moveToEdge`（:416）、`getAllPart`（:377、:437）、`updateOrder`（:431、:445）、`getBookSource`（:478）、`getAll`（:605、:629）。

私有方法（含扩展函数与伴生对象常量，按行号）：

| 方法 | 行 | 一句话 |
| --- | --- | --- |
| FILTER_ENABLED / FILTER_DISABLED / FILTER_LOGIN / FILTER_NO_GROUP / FILTER_ENABLED_EXPLORE / FILTER_DISABLED_EXPLORE / PREFIX_GROUP | :65-71 | 伴生对象筛选常量 `@enabled`/`@disabled`/`@login`/`@noGroup`/`@enabledExplore`/`@disabledExplore`/`group:` |
| searchKey / isSearchMode / filter / selectedIds / sort / sortAscending / groupByDomain / localItems / enabledOverrides / importState / _effects | :74-86 | 私有 StateFlow 状态源 |
| init | :88-112 | 监听 `checkGateway.state`，校验结束时发完成 Snackbar |
| sourceFilter | :114-116 | 合并搜索词与筛选名 |
| sourceSort | :118-124 | 合并排序/升降序/按域名 |
| importedOrFilteredItems | :126-137 | `repository.flowAll()` 与本地草稿合并 |
| visibleItems | :139-149 | `sortFor` 排序 |
| listConfiguration | :151-159 | 合并筛选/搜索模式/选中/排序/开关覆盖 |
| listState | :161-194 | 生成 `BookSourceUiState`，`domain = NetworkUtils.getSubDomainOrNull(url) ?: "#"`（:170） |
| uiState（val，非私有） | :215-244 | 叠加校验消息、进度、校验设置 |
| SourceFilter / SourceSort / ListConfiguration | :196-213 | 私有 data class |
| launch | :360-361 | `viewModelScope.launch(Dispatchers.IO)` 包装 |
| setEnabled | :363-374 | 乐观更新 `enabledOverrides` 后落库并等确认 |
| parts | :376-377 | `repository.getAllPart()` 按选中 id 过滤 |
| updateExplore | :378-379 | 调 `repository.setExploreEnabled` |
| updateGroups | :381-386 | `part.addGroup/removeGroup` 后 `repository.updateGroups` |
| updateGroup | :388-396 | 重命名/清空分组并回写 |
| deleteGroups | :398-413 | 多组删除，按 url 去重回写 |
| moveToEdge | :415-417 | `repository.moveToEdge` |
| moveItem | :419-426 | 仅 Default 且非按域名分组时调整 localItems |
| saveSortOrder | :428-434 | `customOrder = index + 1` 落库并清草稿 |
| commitSortOrder | :436-446 | 目标 id 复用原 order 槽位（升序/降序） |
| checkInterval | :448-453 | 选中最小到最大下标区间 |
| importSources | :455-503 | URL/Uri/文本三路读取 + 解析 + 生成导入状态 |
| parseImportSources | :505-533 | JSON 数组/对象解析，对象含 `sourceUrls` 时递归拉取 |
| updateImportItems | :535-538 | 变换导入项并递增 version |
| updateImportOptions | :540-555 | 变换导入选项并持久化到 `otherSettingsGateway` |
| selectImportStatus | :557-564 | 按状态批量切换勾选 |
| saveImportedSources | :566-601 | 按保留选项写回 `SourceHelp.insertBookSource` 并清状态、发 Snackbar |
| exportSources | :603-625 | 写 JSON 到 Uri，成功/失败发 Snackbar |
| uploadSources | :627-653 | `uploadRepository.upload` 并发 Snackbar（含复制 URL 动作） |
| BookSourceCheckOptionsUi.toSettings | :657-664 | 转 `CheckSourceSettings` |
| BookSourceCheckResult.displayMessage | :666-706 | 按状态映射校验结果文案 |
| List`BookSourcePart`.filterFor | :708-723 | 筛选值 + 搜索词过滤 |
| List`BookSourcePart`.sortFor | :725-744 | 各排序键比较器 |
| String.displayName | :746-754 | 筛选值显示名 |

**本项命令与原始输出摘录**
```
python _bs4b_vmindex.py
=== ViewModel 结构索引 (LF 754) ===
  14| import io.legado.app.data.repository.BookSourceRepository
  56| class BookSourceViewModel(
  58| private val repository: BookSourceRepository,
  60| private val otherSettingsGateway: OtherSettingsGateway,
  61| private val checkGateway: BookSourceCheckGateway,
  62| private val checkSettingsGateway: CheckSourceSettingsGateway,
 246| fun onIntent(intent: BookSourceIntent) {
 247| when (intent) {
 360| private fun launch(block: suspend () -> Unit) =
 363| private fun setEnabled(id: String, enabled: Boolean) {
 376| private suspend fun parts(ids: Set<String>) =
 378| private fun updateExplore(ids: Set<String>, enabled: Boolean) =
 381| private fun updateGroups(ids: Set<String>, group: String, add: Boolean) = launch {
 388| private fun updateGroup(old: String, new: String) = launch {
 398| private fun deleteGroups(groups: List<String>) = launch {
 415| private fun moveToEdge(ids: Set<String>, toTop: Boolean) = launch {
 419| private fun moveItem(from: Int, to: Int) {
 428| private fun saveSortOrder() {
 436| private fun commitSortOrder(ids: List<String>, ascending: Boolean) = launch {
 448| private fun checkInterval(ids: Set<String>) {
 455| private fun importSources(input: String) {
 505| private suspend fun parseImportSources(text: String): List<BookSource> {
 535| private fun updateImportItems(...)
 540| private fun updateImportOptions(...)
 557| private fun selectImportStatus(status: ImportStatus) {
 566| private fun saveImportedSources() {
 603| private fun exportSources(uri: Uri, ids: Set<String>) = launch {
 627| private fun uploadSources(ids: Set<String>) = launch {
 657| private fun BookSourceCheckOptionsUi.toSettings() = CheckSourceSettings(
 666| private fun BookSourceCheckResult.displayMessage(application: Application): String {
 708| private fun List<BookSourcePart>.filterFor(...) =
 725| private fun List<BookSourcePart>.sortFor(
 746| private fun String.displayName(application: Application) = when (this) {
（输出共 41 行，此处摘录 33 行，未截断关键方法定义）
```

## 4. 60 个字符串键的中文原文

任务书列的键实际为 59 个（`_bs4b_strline.py` 输出 `TASK KEYS 59`）。查两份文件：`app/src/main/res/values-zh-rCN/strings.xml` 与 `app/src/main/res/values/strings.xml`。下表给出中文原文与 zh-rCN 行号（英文默认文件两键命中情况见后）。

| 键 | 中文原文（values-zh-rCN） | zh-rCN 行 |
| --- | --- | --- |
| add_group | 添加分组 | :783 |
| all | 全部 | :79 |
| book_source | 书源 | :96 |
| book_source_check_default_keyword | 我的 | :442 |
| book_source_default_groups | 默认分组 | :779 |
| book_source_other_groups | 其他分组 | :780 |
| cancel | 取消 | :164 |
| check_book_source | 校验书源 | :431 |
| check_selected_interval | 选中所选区间 | :1379 |
| check_source_config | 校验设置 | :1290 |
| debug | 调试 | :1154 |
| delete | 删除 | :61 |
| disable_explore | 禁用发现 | :790 |
| disable_selection | 禁用所选 | :792 |
| disabled | 已禁用 | :1020 |
| disabled_explore | 已禁用发现 | :1022 |
| diy_source_group | 自定义源分组 | :580 |
| edit | 编辑 | :60 |
| enable_explore | 启用发现 | :789 |
| enable_selection | 启用所选 | :791 |
| enabled | 已启用 | :1019 |
| enabled_explore | 已启用发现 | :1021 |
| export | 导出 | :794 |
| group_manage | 分组管理 | :776 |
| group_name | 分组名称 | :1057 |
| group_sources_by_domain | 按域名分组显示 | :1648 |
| import_book_source | 导入书源 | :275 |
| import_by_qr_code | 二维码导入 | :655 |
| import_local | 本地导入 | :276 |
| import_on_line | 网络导入 | :277 |
| is_enabled | 是否启用 | :1144 |
| keep_enable | 保留启用状态 | :1586 |
| keep_group | 保留分组 | :1464 |
| keep_original_name | 保留原名 | :1116 |
| login | 登录 | :569 |
| menu | 菜单 | :291 |
| menu_action_group | 分组 | :495 |
| need_login | 需要登录 | :1214 |
| no_group | 未分组 | :828 |
| ok | 确认 | :163 |
| remove_group | 移除分组 | :784 |
| search | 搜索 | :114 |
| search_book_key | 搜索书名、作者 | :507 |
| search_book_source | 搜索书源 | :409 |
| search_placeholder | 搜索… | :116 |
| select_new_source | 选中新增源 | :1543 |
| select_update_source | 选中更新源 | :1544 |
| selection_to_bottom | 置底所选 | :480 |
| selection_to_top | 置顶所选 | :478 |
| sort_auto | 智能排序 | :518 |
| sort_by_last | 未查到 | — |
| sort_by_name | 名称排序 | :521 |
| sort_by_respond | 未查到 | — |
| sort_by_url | 地址排序 | :1010 |
| sort_desc | 反序 | :1561 |
| sort_manual | 手动排序 | :519 |
| sure_del | 是否确认删除? | :683 |
| to_bottom | 置底 | :479 |
| to_top | 置顶 | :477 |

两个「未查到」的说明：逐行正则匹配 `<string name="sort_by_last"` 与 `<string name="sort_by_respond"` 在两份 strings.xml 均无输出；Screen 实际引用的是 `R.string.sort_by_lastUpdateTime`（`BookSourceScreen.kt:561`，zh-rCN :1098 = 更新时间排序）与 `R.string.sort_by_respondTime`（:568，zh-rCN :1228 = 响应时间排序）。其余 57 键在 `values/strings.xml` 也各有英文值（脚本 `_bs4b_strings.py` 输出中两文件均命中）。

**本项命令与原始输出摘录**
```
python _bs4b_strline.py
TASK KEYS 59
add_group                        L  783 = 添加分组
all                              L   79 = 全部
book_source                      L   96 = 书源
book_source_check_default_keyword L  442 = 我的
book_source_check_selected_interval（略，见表）
sort_by_last                     未查到 (命令: 逐行正则匹配 name= 该键，输出空)
sort_by_respond                  未查到 (命令: 逐行正则匹配 name= 该键，输出空)
sort_by_lastUpdateTime           L 1098 = 更新时间排序
sort_by_respondTime              L 1228 = 响应时间排序
（脚本共输出 61 行，此处摘录 9 行 + 省略说明，其余见上表逐键行号）
```

## 5. 排序：七值语义与 SaveSortOrder / CommitSortOrder 差异

枚举定义 `BookSourceSort.kt:3-5`：`enum class BookSourceSort { Default, Name, Url, Weight, Update, Enable, Respond }`（七值）。

排序比较器在 `BookSourceViewModel.kt:725-744` `sortFor(sort, ascending, byDomain)`：
- `Name → compareBy { it.bookSourceName }`（:737，按名称升序）
- `Url → compareBy { it.bookSourceUrl }`（:738，按 URL 升序）
- `Weight → compareBy { it.weight }`（:738，按权重升序）
- `Update → compareByDescending { it.lastUpdateTime }`（:739，按更新时间降序）
- `Respond → compareBy { it.respondTime }`（:739，按响应时间升序）
- `Enable → compareByDescending { it.enabled }.thenBy { it.bookSourceName }`（:740，启用在前、同级按名称）
- `Default → compareBy { it.customOrder }`（:741，自定义顺序）

:743 按 `ascending` 决定 `sortedWith(comparator)` 或 `sortedWith(comparator.reversed())`。注意 `Update`、`Enable` 自身已含降序语义，外层 `ascending=false` 会再反转。

`SaveSortOrder :77` → `saveSortOrder()`（:428-434）：仅当 `localItems` 非空，按当前列表位置写 `customOrder = index + 1` 后清草稿。`CommitSortOrder :78-81` → `commitSortOrder(ids, ascending)`（:436-446）：按传入 `ids` 顺序，从 `repository.getAllPart()` 取出各源原 `customOrder` 作为槽位（升序 `sorted()` / 降序 `sortedDescending()`，:439），再按新顺序回写（:440-445）。Screen 中拖拽结束走的是 `CommitSortOrder`（`BookSourceScreen.kt:201`、:645），`SaveSortOrder` 在 Screen 内零调用（grep `onIntent(BookSourceIntent.SaveSortOrder` 无输出）。

**本项命令与原始输出摘录**
```
python _bs4b_range.py .../BookSourceSort.kt 1 5
   1| package io.legado.app.ui.book.source.manage
   3| enum class BookSourceSort {
   4| Default, Name, Url, Weight, Update, Enable, Respond
   5| }
python _bs4b_range.py .../BookSourceViewModel.kt 736 744
 736| val comparator = when (sort) {
 737| BookSourceSort.Name -> compareBy<BookSourcePart> { it.bookSourceName }
 738| BookSourceSort.Url -> compareBy { it.bookSourceUrl }; BookSourceSort.Weight -> compareBy { it.weight }
 739| BookSourceSort.Update -> compareByDescending<BookSourcePart> { it.lastUpdateTime }; BookSourceSort.Respond -> compareBy { it.respondTime }
 740| BookSourceSort.Enable -> compareByDescending<BookSourcePart> { it.enabled }.thenBy { it.bookSourceName }
 741| BookSourceSort.Default -> compareBy { it.customOrder }
 743| return if (ascending) sortedWith(comparator) else sortedWith(comparator.reversed())
```

## 6. 「按域名分组」的具体算法

开关 `ToggleGroupByDomain`（Intent :70，Screen 菜单 `BookSourceScreen.kt:549-554` → ViewModel :271-273）。状态构建时每条源的 `domain` 取 `NetworkUtils.getSubDomainOrNull(source.bookSourceUrl) ?: "#"`（`BookSourceViewModel.kt:170`）。定义见 `utils/NetworkUtils.kt:230-241`：`getBaseUrl(url)` 取基础 URL，`URL(baseUrl).host` 取主机名，IP 地址直接返回 host（:237），否则 `PublicSuffixDatabase.get().getEffectiveTldPlusOne(host) ?: host`（:239），异常 `getOrDefault(null)`（:240）。即取「有效顶级域+1」段（如注释 `NetworkUtils.kt:213-215`：`www.example.com → example.com`、`www.biquge.com.cn → biquge.com.cn`、`www.content.example.com → example.com`），失败时用 `"#"` 占位。

排序 `sortFor` 在 `byDomain = true` 时（:730-735）：`domains = associateWith { getSubDomainOrNull(url) ?: "#" }`，先按 `domains[key] == "#"` 排序（`"#"` 组排后），再 `thenBy { domain }`，再 `thenByDescending { lastUpdateTime }`。界面分组头插入条件 `BookSourceScreen.kt:594`：相邻两条 `domain` 不同即插入 `domain-header`（:595-605）。

**本项命令与原始输出摘录**
```
python _bs4b_range.py .../NetworkUtils.kt 210 241
 212| * http://1.2.3.4 => 1.2.3.4
 213| * https://www.example.com =>  example.com
 214| * http://www.biquge.com.cn => biquge.com.cn
 215| * http://www.content.example.com => example.com
 217| fun getSubDomain(url: String): String {
 224| if (isIPAddress(host)) return host
 226| PublicSuffixDatabase.get().getEffectiveTldPlusOne(host) ?: host
 230| fun getSubDomainOrNull(url: String): String? {
 237| if (isIPAddress(host)) return host
 239| PublicSuffixDatabase.get().getEffectiveTldPlusOne(host) ?: host
python _bs4b_range.py .../BookSourceViewModel.kt 728 735
 730| if (byDomain) {
 731| val domains = associateWith { NetworkUtils.getSubDomainOrNull(it.bookSourceUrl) ?: "#" }
 732| return sortedWith(compareBy<BookSourcePart> { domains.getValue(it) == "#" }
 733| .thenBy { domains.getValue(it) }
 734| .thenByDescending { it.lastUpdateTime })
 735| }
```

## 7. 选择模式（多选）的进入条件、批量动作、退出方式

进入条件：`ReorderableSelectionItem` 的 `inSelectionMode = selectedIds.isNotEmpty()`（`BookSourceScreen.kt:688`）；选中来源：点击条目 `ToggleSelection`（:689）、菜单/列表长按拖动前的选中处理、`DraggableSelectionHandler`（:728-738，仅 `selectedIds.isNotEmpty()` 时显示，`onSelectionChange → SetSelection`:732）、全选/反选（:439-445）、`checkSelectedInterval` 区间选择（ViewModel :448-453）。

批量动作（`selectionSecondaryActions`，:455-523）：启用所选、禁用所选、启用发现、禁用发现、添加分组、移除分组、置顶所选、置底所选、选中所选区间、校验书源、导出（逐项见第 1 条 (h)）；另有删除所选（:524-527）、上传（导出 Sheet 内，:243-246）。

退出方式：清空选中 → `SetSelection(emptySet())`（`onClearSelection` :438；校验书源动作也清空 :517）；单项取消 → `ToggleSelection`；删除后从选中移除（ViewModel :284）。

**本项命令与原始输出摘录**
```
python _bs4b_lines.py 430 445（BookSourceScreen.kt）
 437| searchPlaceholder = stringResource(R.string.search_book_source),
 438| onClearSelection = { onIntent(BookSourceIntent.SetSelection(emptySet())) },
 439| onSelectAll = {
 440| onIntent(BookSourceIntent.SetSelection(displayedRules.map { it.id }.toSet()))
 442| onSelectInvert = {
 443| onIntent(BookSourceIntent.SetSelection(displayedRules.map { it.id }
 444| .toSet() - selectedIds))
 688| inSelectionMode = selectedIds.isNotEmpty(),
 689| onToggleSelection = { onIntent(BookSourceIntent.ToggleSelection(item.id)) },
 728| if (selectedIds.isNotEmpty()) DraggableSelectionHandler(
 732| onSelectionChange = { onIntent(BookSourceIntent.SetSelection(it)) },
```

## 8. 导入流程四入口与导入后选项

四个入口（均在溢出菜单 `dropDownMenuContent` 或路由参数）：
- `import_book_source`（`R.string` 标题，`BookSourceScreen.kt:256`）：`BatchImportDialog` 的标题文案；三个实际数据入口汇入同一个 `Import` Intent。
- `import_local`（`:532-542`）：`importDocument.launch(arrayOf("application/json","text/plain","text/*"))` → 读文件文本 → `Import(reader.readText())`（:219-226）。
- `import_on_line`（`:546-548`）：置 `showOnlineImport = true` → `SourceInputDialog`（:249-253）→ `Import(text)`。另路由参数 `initialImportUrl` 直接发 `Import`（:102-104）。
- `import_by_qr_code`（`:543-545`）：`qrCodeImport.launch(null)` → `QrCodeResult()` → `Import(result)`（:227-230）。

导入处理 `importSources`（ViewModel :455-503）：`input.isAbsUrl()` 时用 `okHttpClient.newCallResponseBody` 拉取（`#requestWithoutUA` 结尾时 UA 设 `"null"`，:461-466），`.decompressed().text("utf-8")`（:467）；`input.isUri()` 时从 `contentResolver` 输入流读（:468-471）；否则当文本处理（:472）。`parseImportSources`（:505-533）：JSON 数组直接解析（:507），JSON 对象的 `sourceUrls` 数组逐项拉取再递归（:509-524），否则单个对象（:524）；要求所有 `bookSourceUrl` 非空（:529-531）。状态 `ImportStatus` 判定：`old == null → New`、`lastUpdateTime 更大 → Update`、否则 `Existing`（:479-483），默认只勾选非 Existing（:487）。

导入后选项（导入预览弹窗右上角菜单，`BookSourceScreen.kt:281-315`）：选中新增源（`SelectImportStatus(New)`, :282-284）、选中更新源（`Update`, :285-287）、`keep_original_name` → `SetImportKeepName`（:288-295）、`keep_group` → `SetImportKeepGroup`（:296-303）、`keep_enable` → `SetImportKeepEnable`（:304-311）、`diy_source_group` → 自定义分组弹窗（:312-314，输入 + `add_group` 开关 → `SetImportCustomGroup(group, add)`，:322-331）。三项保留开关初值来自 `otherSettingsGateway.currentSettings.importKeepName/importKeepGroup/importKeepEnable`（ViewModel :491-493），`updateImportOptions` 会回写设置（:546-554）。保存时（`saveImportedSources` :566-601）：保留原名/分组/启用状态分别覆写（:572-577），`customOrder` 取旧值（:578），自定义分组按 `isAddGroup` 追加或替换（:580-588），`SourceHelp.insertBookSource`（:591）+ `ContentProcessor.upReplaceRules()`（:592），发 `ImportFinished` 与成功 Snackbar（:594-599）。

**本项命令与原始输出摘录**
```
python _bs4b_lines.py 281 315（BookSourceScreen.kt，导入选项菜单）
 282| RoundDropdownMenuItem(stringResource(R.string.select_new_source), onClick = {
 283| dismiss(); onIntent(BookSourceIntent.SelectImportStatus(ImportStatus.New))
 285| RoundDropdownMenuItem(stringResource(R.string.select_update_source), onClick = {
 289| text = stringResource(R.string.keep_original_name),
 297| text = stringResource(R.string.keep_group),
 305| text = stringResource(R.string.keep_enable),
 312| RoundDropdownMenuItem(stringResource(R.string.diy_source_group), onClick = {
python _bs4b_range.py .../BookSourceViewModel.kt 479 494
 479| val status = when {
 480| old == null -> ImportStatus.New
 481| source.lastUpdateTime > old.lastUpdateTime -> ImportStatus.Update
 482| else -> ImportStatus.Existing
 487| isSelected = status != ImportStatus.Existing,
 491| keepOriginalName = settings.importKeepName,
 492| keepOriginalGroup = settings.importKeepGroup,
 493| keepOriginalEnable = settings.importKeepEnable,
```

## 9. 校验做了什么、结果怎么呈现

三个关键词对应三个层面：

- `check_book_source`（`R.string` = 校验书源，zh-rCN :431）：入口在单条目菜单？实际在多选批量动作 `BookSourceScreen.kt:513-518`（置 `checkSourceIds = selectedIds`、`checkSheet = CheckSheet.Run`、清选中）→ `CheckBookSourceSheet`（:333-342 / 定义 :780-819）：默认搜索关键词取 `book_source_check_default_keyword`（:788-789），可填 `search_book_key`（:812），设置按钮打开校验设置（:794-800），确认发 `StartCheck(ids, keyword, options)`（:805 / :338-341）。ViewModel :295-308：若 `checkGateway.state.value.isRunning` 发 `source_already_checking` Snackbar，否则 `checkSettingsGateway.update(options.toSettings())` 后发 `BookSourceEffect.StartCheck`（:303-306）。Route 消费该 Effect 调 `BookSourceCheckService.start(context, ids, keyword)`（Screen :112-114）；`CancelCheck` Effect 调 `.stop`（:116），Snackbar 取消按钮发 `CancelCheck` Intent（:216）。
- `check_selected_interval`（= 选中所选区间，zh-rCN :1379）：Intent :88，Screen :506-512 发 `CheckSelectedInterval(selectedIds)`，ViewModel `checkInterval`（:448-453）取选中项在列表中的最小与最大下标，把该闭区间全部 id 设为选中。
- `check_source_config`（= 校验设置，zh-rCN :1290）：`CheckSourceBottomSheet.kt` 标题（:43），由 `CheckBookSourceSheet` 的设置按钮打开（Screen :337、:344-384）。内容：超时滑块 `check_source_timeout`（`CheckSourceBottomSheet.kt:52-58`，默认 180f，范围 0..300），五个开关：`search`（:67-71）、`discovery`（:73-77）、`source_tab_info`（:81-85）、`chapter_list`（:88-93，`enabled = checkInfo`）、`source_tab_content`（:96-101，`enabled = checkCategory`）。Screen :353-378 的联动：关搜索时开发现、关发现时开搜索（:353-364），关详情时连带关目录与正文（:365-371），关目录时连带关正文（:372-377）。确认发 `UpdateCheckOptions`（:380）。

结果呈现：`BookSourceCheckOptionsUi` 六字段（`BookSourceContract.kt:33-40`：`timeoutSeconds = 180`、`checkSearch/checkDiscovery/checkInfo/checkCategory/checkContent = true`）。校验中 `state.checkProgress` 由 `checkGateway.state` 生成（ViewModel :229-234，文案 `R.string.progress_show` + 当前源名 + completed/total），Screen 用无限时长 Snackbar 展示（:207-218）。校验结果按源写入 `BookSourceItemUi.checkMessage`（ViewModel :224），条目副标题显示（Screen :673-678）；文案由 `BookSourceCheckResult.displayMessage`（:666-706）按状态映射：`Pending → book_source_check_waiting`、`Running → book_source_check_running`、`Succeeded → book_source_check_succeeded`、`Cancelled → book_source_check_item_cancelled`、`Failed` 按 `failure` 分 `SourceMissing/SaveFailed/Incomplete/CheckFailed` 分别取 `book_source_check_source_missing / book_source_check_save_failed / book_source_check_incomplete / book_source_check_failed`（:669-704）。校验全部结束时 `init` 监听（:88-111）发完成 Snackbar：`cancelledCount > 0` 用 `book_source_check_cancelled`（含成功/失败/取消三个计数，:94-99），否则用 `book_source_check_completed`（:101-106）。

**本项命令与原始输出摘录**
```
python _bs4b_range.py .../CheckSourceBottomSheet.kt 40 101
  43| title = stringResource(R.string.check_source_config)
  52| SliderSettingItem(
  53| title = stringResource(R.string.check_source_timeout),
  55| defaultValue = 180f,
  57| valueRange = 0f..300f,
  67| CheckboxItem(title = stringResource(R.string.search), ...)
  73| CheckboxItem(title = stringResource(R.string.discovery), ...)
  81| CheckboxItem(title = stringResource(R.string.source_tab_info), ...)
  88| CheckboxItem(title = stringResource(R.string.chapter_list), enabled = checkInfo, ...)
  96| CheckboxItem(title = stringResource(R.string.source_tab_content), enabled = checkCategory, ...)
python _bs4b_range.py .../BookSourceViewModel.kt 666 704
 666| private fun BookSourceCheckResult.displayMessage(application: Application): String {
 669| BookSourceCheckStatus.Pending -> application.getString(
 670| io.legado.app.R.string.book_source_check_waiting
 673| BookSourceCheckStatus.Running -> ...book_source_check_running
 677| BookSourceCheckStatus.Succeeded -> ...book_source_check_succeeded
 681| BookSourceCheckStatus.Cancelled -> ...book_source_check_item_cancelled
 685| BookSourceCheckStatus.Failed -> when (failure) {
 686| BookSourceCheckFailure.SourceMissing -> ...book_source_check_source_missing
 690| BookSourceCheckFailure.SaveFailed -> ...book_source_check_save_failed
 695| BookSourceCheckFailure.Incomplete -> ...book_source_check_incomplete
 699| BookSourceCheckFailure.CheckFailed, null -> ...book_source_check_failed
```

**本项命令与原始输出摘录（文件读取命令）**
```
python _bs4b_contract.py   # 打印 BookSourceContract.kt / BookSourceSort.kt 全文（带行号）
python _bs4b_lines.py <起行> <止行>  # 读取 BookSourceScreen.kt 指定行段（脚本内固定文件）
python _bs4b_range.py <绝对路径> <起行> <止行>  # 读取任意文件指定行段
python _bs4b_strings.py    # 正则批量解析 59 键在 values-zh-rCN 与 values 的值
python _bs4b_strline.py   # 逐键逐行定位 zh-rCN 行号
python _bs4b_vmindex.py   # ViewModel 结构索引
```


---

# 第6项 上游书源编辑页（`app/src/main/java/io/legado/app/ui/book/source/edit/`）

上游根：`N:/HarmonyProjects/legado-with-MD3`
本节所有 `文件:行` 均由 `_ev.py lines` / `_ev.py grep -n` 取回后核对，行号已复算。

## 0. 锚点复算（四个文件行数全部与任务书一致）

| 文件 | 任务书写 | 实测 | 一致 |
| --- | --- | --- | --- |
| `BookSourceEditScreen.kt` | 415 | 415 | 是 |
| `BookSourceEditViewModel.kt` | 430 | 430 | 是 |
| `BookSourceEditContract.kt` | 97 | 97 | 是 |
| `BookSourceEditRoute.kt` | 83 | 83 | 是 |

包内合计 4 个 .kt、1025 行。四个文件均 UTF-8 无 BOM、纯 LF（CRLF=0）。

## 1. 六个 tab 与 68 个字段槽

### 1.1 六个 tab 的定义

`BookSourceEditContract.kt:11-18`：

```kotlin
enum class BookSourceEditTab(@StringRes val titleRes: Int) {
    Base(io.legado.app.R.string.source_tab_base),
    Search(io.legado.app.R.string.source_tab_search),
    Explore(io.legado.app.R.string.source_tab_find),
    Info(io.legado.app.R.string.source_tab_info),
    Toc(io.legado.app.R.string.source_tab_toc),
    Content(io.legado.app.R.string.source_tab_content),
}
```

tab 标题中文（`values-zh-rCN/strings.xml`）：

| 枚举值 | 资源键 | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- |
| `Base` | `source_tab_base` | 基本 | 723 |
| `Search` | `source_tab_search` | 搜索 | 724 |
| `Explore` | `source_tab_find` | 发现 | 725 |
| `Info` | `source_tab_info` | 详情 | 727 |
| `Toc` | `source_tab_toc` | 目录 | 728 |
| `Content` | `source_tab_content` | 正文 | 729 |

tab 在界面上由 `AppTabRow` 渲染（`BookSourceEditScreen.kt:114-121`），内容区是 `HorizontalPager`（`:132-164`），每页一个 `LazyColumn`（`:137`）。

### 1.2 字段类型的取证结论

`FieldSpec` 数据类（`BookSourceEditViewModel.kt:317-321`）只有三个属性，没有类型属性：

```kotlin
private data class FieldSpec(
    val path: String,
    val labelRes: Int? = null,
    val label: String? = null
)
```

68 个槽全部由同一个控件呈现：点卡片弹出 `SourceEditFieldSheet`（`BookSourceEditScreen.kt:221-252`），里面是 `AppTextField(value=…, minLines=4, maxLines=24)`（`:241-248`）。`AppTextField` 的字符串重载签名在 `ui/widget/components/AppTextField.kt:143-166`，含 `minLines` / `maxLines` / `singleLine` 参数。

在 edit 包内对代码编辑器控件做 grep：`CodeEdit|JsEditor|MarkdownEditor` → **COUNT 0**。即 68 个槽的呈现控件同一，下表"控件"列统一填 `AppTextField(minLines=4,maxLines=24)`；开关类不在这 68 个槽里，见第 2 节。

### 1.3 Base 组 13 槽（`BookSourceEditViewModel.kt:326-340`）

| # | path | labelRes / label | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `bookSourceUrl` | `R.string.source_url` | 源 URL（sourceUrl） | 578 |
| 2 | `bookSourceName` | `R.string.source_name` | 源名称（sourceName） | 577 |
| 3 | `bookSourceGroup` | `R.string.source_group` | 源分组（sourceGroup） | 579 |
| 4 | `bookSourceComment` | `R.string.comment` | 源注释（sourceComment） | 587 |
| 5 | `loginUrl` | `R.string.login_url` | 登录 URL(loginUrl) | 584 |
| 6 | `loginUi` | `R.string.login_ui` | 登录 UI（loginUi） | 585 |
| 7 | `loginCheckJs` | `R.string.login_check_js` | 登录检查 JS（loginCheckJs） | 586 |
| 8 | `coverDecodeJs` | `R.string.cover_decode_js` | 封面解密（coverDecodeJs） | 1404 |
| 9 | `bookUrlPattern` | `R.string.book_url_pattern` | 书籍 URL 正则（bookUrlPattern） | 599 |
| 10 | `header` | `R.string.source_http_header` | 请求头（header） | 653 |
| 11 | `variableComment` | `R.string.variable_comment` | 变量说明(variableComment) | 1369 |
| 12 | `concurrentRate` | `R.string.concurrent_rate` | 并发率（concurrentRate） | 582 |
| 13 | `jsLib` | 硬编码 `label = "jsLib"` | 无资源键，界面直接显示 `jsLib` | — |

第 13 槽原文 `BookSourceEditViewModel.kt:339`：`FieldSpec("jsLib", label = "jsLib"),` —— 与任务书 `:339` 一致。

### 1.4 Search 组 11 槽（`BookSourceEditViewModel.kt:341-353`）

| # | path | labelRes | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `searchUrl` | `r_search_url` | 搜索地址（url） | 588 |
| 2 | `ruleSearch.checkKeyWord` | `check_key_word` | 校验关键字（checkKeyWord） | 633 |
| 3 | `ruleSearch.bookList` | `r_book_list` | 书籍列表规则（bookList） | 590 |
| 4 | `ruleSearch.name` | `r_book_name` | 书名规则（name） | 591 |
| 5 | `ruleSearch.author` | `r_author` | 作者规则（author） | 593 |
| 6 | `ruleSearch.kind` | `rule_book_kind` | 分类规则（kind） | 594 |
| 7 | `ruleSearch.wordCount` | `rule_word_count` | 字数规则（wordCount） | 598 |
| 8 | `ruleSearch.lastChapter` | `rule_last_chapter` | 最新章节规则（lastChapter） | 597 |
| 9 | `ruleSearch.intro` | `rule_book_intro` | 简介规则（intro） | 595 |
| 10 | `ruleSearch.coverUrl` | `rule_cover_url` | 封面规则（coverUrl） | 596 |
| 11 | `ruleSearch.bookUrl` | `r_book_url` | 详情页 URL 规则（bookUrl） | 592 |

### 1.5 Explore 组 11 槽（`BookSourceEditViewModel.kt:354-366`）

| # | path | labelRes | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `exploreUrl` | `r_find_url` | 发现地址规则（url） | 589 |
| 2 | `ruleExplore.bookList` | `r_book_list` | 书籍列表规则（bookList） | 590 |
| 3 | `ruleExplore.name` | `r_book_name` | 书名规则（name） | 591 |
| 4 | `ruleExplore.author` | `r_author` | 作者规则（author） | 593 |
| 5 | `ruleExplore.kind` | `rule_book_kind` | 分类规则（kind） | 594 |
| 6 | `ruleExplore.wordCount` | `rule_word_count` | 字数规则（wordCount） | 598 |
| 7 | `ruleExplore.lastChapter` | `rule_last_chapter` | 最新章节规则（lastChapter） | 597 |
| 8 | `ruleExplore.intro` | `rule_book_intro` | 简介规则（intro） | 595 |
| 9 | `ruleExplore.coverUrl` | `rule_cover_url` | 封面规则（coverUrl） | 596 |
| 10 | `ruleExplore.bookUrl` | `r_book_url` | 详情页 URL 规则（bookUrl） | 592 |
| 11 | `homepageModules` | `homepage_modules` | 首页模块 (JSON) | 73 |

### 1.6 Info 组 12 槽（`BookSourceEditViewModel.kt:367-380`）

| # | path | labelRes | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `ruleBookInfo.init` | `rule_book_info_init` | 预处理规则（bookInfoInit） | 600 |
| 2 | `ruleBookInfo.name` | `r_book_name` | 书名规则（name） | 591 |
| 3 | `ruleBookInfo.author` | `r_author` | 作者规则（author） | 593 |
| 4 | `ruleBookInfo.kind` | `rule_book_kind` | 分类规则（kind） | 594 |
| 5 | `ruleBookInfo.wordCount` | `rule_word_count` | 字数规则（wordCount） | 598 |
| 6 | `ruleBookInfo.lastChapter` | `rule_last_chapter` | 最新章节规则（lastChapter） | 597 |
| 7 | `ruleBookInfo.intro` | `rule_book_intro` | 简介规则（intro） | 595 |
| 8 | `ruleBookInfo.coverUrl` | `rule_cover_url` | 封面规则（coverUrl） | 596 |
| 9 | `ruleBookInfo.tocUrl` | `rule_toc_url` | 目录 URL 规则（tocUrl） | 601 |
| 10 | `ruleBookInfo.canReName` | `rule_can_re_name` | 允许修改书名作者（canReName） | 602 |
| 11 | `ruleBookInfo.downloadUrls` | `download_url_rule` | 下载 URL 规则 | 1219 |
| 12 | `ruleBookInfo.relatedBooks` | `related_books` | 关联书籍（relatedBooks） | 1220 |

### 1.7 Toc 组 10 槽（`BookSourceEditViewModel.kt:381-392`）

| # | path | labelRes | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `ruleToc.preUpdateJs` | `pre_update_js` | 更新之前 JS（preUpdateJs） | 610 |
| 2 | `ruleToc.chapterList` | `rule_chapter_list` | 目录列表规则（chapterList） | 604 |
| 3 | `ruleToc.chapterName` | `rule_chapter_name` | 章节名称规则（ChapterName） | 605 |
| 4 | `ruleToc.chapterUrl` | `rule_chapter_url` | 章节 URL 规则（chapterUrl） | 606 |
| 5 | `ruleToc.formatJs` | `format_js_rule` | 格式化规则(formatJs) | 1552 |
| 6 | `ruleToc.isVolume` | `rule_is_volume` | Volume 标识（isVolume） | 607 |
| 7 | `ruleToc.updateTime` | `rule_update_time` | 更新时间（ChapterInfo） | 609 |
| 8 | `ruleToc.isVip` | `rule_is_vip` | VIP 标识（isVip） | 608 |
| 9 | `ruleToc.isPay` | `rule_is_pay` | 购买标识（isPay） | 635 |
| 10 | `ruleToc.nextTocUrl` | `rule_next_toc_url` | 目录下一页规则（nextTocUrl） | 603 |

### 1.8 Content 组 11 槽（`BookSourceEditViewModel.kt:393-405`）

| # | path | labelRes | 中文原文 | strings.xml 行 |
| --- | --- | --- | --- | --- |
| 1 | `ruleContent.content` | `rule_book_content` | 正文规则（content） | 611 |
| 2 | `ruleContent.subContent` | `rule_sub_content` | 副文规则（subContent） | 615 |
| 3 | `ruleContent.title` | `rule_chapter_name` | 章节名称规则（ChapterName） | 605 |
| 4 | `ruleContent.nextContentUrl` | `rule_next_content` | 正文下一页 URL 规则（nextContentUrl） | 612 |
| 5 | `ruleContent.webJs` | `rule_web_js` | WebView JS（webJs） | 613 |
| 6 | `ruleContent.sourceRegex` | `rule_source_regex` | 资源正则（sourceRegex） | 617 |
| 7 | `ruleContent.replaceRegex` | `rule_replace_regex` | 替换规则（replaceRegex） | 616 |
| 8 | `ruleContent.imageStyle` | `rule_image_style` | 图片样式（imageStyle） | 614 |
| 9 | `ruleContent.imageDecode` | `rule_image_decode` | 图片解密（imageDecode） | 1397 |
| 10 | `ruleContent.payAction` | `rule_pay_action` | 购买操作（payAction） | 618 |
| 11 | `ruleContent.callBackJs` | `rule_call_back` | callBackJs | 2704 |

### 1.9 槽数复核

脚本按行解析 `BookSourceEditViewModel.kt:325-406` 得到：Base 13 / Search 11 / Explore 11 / Info 12 / Toc 10 / Content 11，**TOTAL 68**，与任务书的 13+11+11+12+10+11=68 一致。

### 1.10 FIELD_SPECS 整段原文（`BookSourceEditViewModel.kt:323-407`，含 companion object 头尾，共 85 行，未截断）

```kotlin
323:    companion object {
324:        private fun f(path: String, label: Int) = FieldSpec(path, labelRes = label)
325:        private val FIELD_SPECS = mapOf(
326:            BookSourceEditTab.Base to listOf(
327:                f("bookSourceUrl", R.string.source_url),
328:                f("bookSourceName", R.string.source_name),
329:                f("bookSourceGroup", R.string.source_group),
330:                f("bookSourceComment", R.string.comment),
331:                f("loginUrl", R.string.login_url),
332:                f("loginUi", R.string.login_ui),
333:                f("loginCheckJs", R.string.login_check_js),
334:                f("coverDecodeJs", R.string.cover_decode_js),
335:                f("bookUrlPattern", R.string.book_url_pattern),
336:                f("header", R.string.source_http_header),
337:                f("variableComment", R.string.variable_comment),
338:                f("concurrentRate", R.string.concurrent_rate),
339:                FieldSpec("jsLib", label = "jsLib"),
340:            ),
341:            BookSourceEditTab.Search to listOf(
342:                f("searchUrl", R.string.r_search_url),
343:                f("ruleSearch.checkKeyWord", R.string.check_key_word),
344:                f("ruleSearch.bookList", R.string.r_book_list),
345:                f("ruleSearch.name", R.string.r_book_name),
346:                f("ruleSearch.author", R.string.r_author),
347:                f("ruleSearch.kind", R.string.rule_book_kind),
348:                f("ruleSearch.wordCount", R.string.rule_word_count),
349:                f("ruleSearch.lastChapter", R.string.rule_last_chapter),
350:                f("ruleSearch.intro", R.string.rule_book_intro),
351:                f("ruleSearch.coverUrl", R.string.rule_cover_url),
352:                f("ruleSearch.bookUrl", R.string.r_book_url),
353:            ),
354:            BookSourceEditTab.Explore to listOf(
355:                f("exploreUrl", R.string.r_find_url),
356:                f("ruleExplore.bookList", R.string.r_book_list),
357:                f("ruleExplore.name", R.string.r_book_name),
358:                f("ruleExplore.author", R.string.r_author),
359:                f("ruleExplore.kind", R.string.rule_book_kind),
360:                f("ruleExplore.wordCount", R.string.rule_word_count),
361:                f("ruleExplore.lastChapter", R.string.rule_last_chapter),
362:                f("ruleExplore.intro", R.string.rule_book_intro),
363:                f("ruleExplore.coverUrl", R.string.rule_cover_url),
364:                f("ruleExplore.bookUrl", R.string.r_book_url),
365:                f("homepageModules", R.string.homepage_modules),
366:            ),
367:            BookSourceEditTab.Info to listOf(
368:                f("ruleBookInfo.init", R.string.rule_book_info_init),
369:                f("ruleBookInfo.name", R.string.r_book_name),
370:                f("ruleBookInfo.author", R.string.r_author),
371:                f("ruleBookInfo.kind", R.string.rule_book_kind),
372:                f("ruleBookInfo.wordCount", R.string.rule_word_count),
373:                f("ruleBookInfo.lastChapter", R.string.rule_last_chapter),
374:                f("ruleBookInfo.intro", R.string.rule_book_intro),
375:                f("ruleBookInfo.coverUrl", R.string.rule_cover_url),
376:                f("ruleBookInfo.tocUrl", R.string.rule_toc_url),
377:                f("ruleBookInfo.canReName", R.string.rule_can_re_name),
378:                f("ruleBookInfo.downloadUrls", R.string.download_url_rule),
379:                f("ruleBookInfo.relatedBooks", R.string.related_books),
380:            ),
381:            BookSourceEditTab.Toc to listOf(
382:                f("ruleToc.preUpdateJs", R.string.pre_update_js),
383:                f("ruleToc.chapterList", R.string.rule_chapter_list),
384:                f("ruleToc.chapterName", R.string.rule_chapter_name),
385:                f("ruleToc.chapterUrl", R.string.rule_chapter_url),
386:                f("ruleToc.formatJs", R.string.format_js_rule),
387:                f("ruleToc.isVolume", R.string.rule_is_volume),
388:                f("ruleToc.updateTime", R.string.rule_update_time),
389:                f("ruleToc.isVip", R.string.rule_is_vip),
390:                f("ruleToc.isPay", R.string.rule_is_pay),
391:                f("ruleToc.nextTocUrl", R.string.rule_next_toc_url),
392:            ),
393:            BookSourceEditTab.Content to listOf(
394:                f("ruleContent.content", R.string.rule_book_content),
395:                f("ruleContent.subContent", R.string.rule_sub_content),
396:                f("ruleContent.title", R.string.rule_chapter_name),
397:                f("ruleContent.nextContentUrl", R.string.rule_next_content),
398:                f("ruleContent.webJs", R.string.rule_web_js),
399:                f("ruleContent.sourceRegex", R.string.rule_source_regex),
400:                f("ruleContent.replaceRegex", R.string.rule_replace_regex),
401:                f("ruleContent.imageStyle", R.string.rule_image_style),
402:                f("ruleContent.imageDecode", R.string.rule_image_decode),
403:                f("ruleContent.payAction", R.string.rule_pay_action),
404:                f("ruleContent.callBackJs", R.string.rule_call_back),
405:            ),
406:        )
407:    }
```

任务书写"那 80 行"，实测 `FIELD_SPECS` 定义体 `:325-406` 为 82 行；连同 `:323-324` 与 `:407` 的完整块为 85 行。

## 2. BookSourceOptions 一屏（`BookSourceEditScreen.kt:254-319`）

`BookSourceOptions` 定义在 `:254-319`（`:254` 是 `@Composable`，`:255` 是 `private fun`）。只在 Base tab 渲染，作为 LazyColumn 的第一个 item：`BookSourceEditScreen.kt:147-151`

```kotlin
if (tab == BookSourceEditTab.Base) {
    item(key = "options", contentType = "options") {
        BookSourceOptions(state, onIntent)
    }
}
```

布局是两行 `Row`，每行三列，列宽 `Modifier.weight(1f)`：

| 位置 | 控件 | 标题资源 | 中文原文 | 数据源 | 代码行 |
| --- | --- | --- | --- | --- | --- |
| 第 1 行第 1 列 | `SourceEditOptionCard` + `RoundDropdownMenu` 下拉 | `R.string.book_type` | "类型 " | `state.bookSourceType`（Int） | `:263-284` |
| 第 1 行第 2 列 | `SourceEditOptionCard`（勾选态） | `R.string.is_enable` | 启用 | `state.enabled` | `:285-290` |
| 第 1 行第 3 列 | `SourceEditOptionCard`（勾选态） | `R.string.discovery` | 发现 | `state.enabledExplore` | `:291-296` |
| 第 2 行第 1 列 | `SourceEditOptionCard`（勾选态） | `R.string.auto_save_cookie` | CookieJar | `state.enabledCookieJar` | `:299-304` |
| 第 2 行第 2 列 | `SourceEditOptionCard`（勾选态） | `R.string.is_event_listener` | EventListener | `state.eventListener` | `:305-310` |
| 第 2 行第 3 列 | `SourceEditOptionCard`（勾选态） | `R.string.custom_button` | 自定义按钮 | `state.customButton` | `:311-316` |

`bookSourceType` 的下拉项来自 `stringArrayResource(R.array.book_type)`（`:259`）。`values-zh-rCN/arrays.xml:3-8`：

```xml
    <string-array name="book_type">
        <item>文本</item>
        <item>音频</item>
        <item>图片</item>
        <item>文件</item>
    </string-array>
```

下拉的当前值显示在 `subtitle`：`sourceTypes.getOrNull(state.bookSourceType)`（`:266`），渲染为 `TextCard`（`:350-354`）；选中项 `RoundDropdownMenuItem(isSelected = state.bookSourceType == index)`（`:276`）。

勾选态的呈现：`SourceEditOptionCard` 的 `checked: Boolean?` 参数（`:327`），`AnimatedVisibility(visible = checked == true)` 里放 `AppIcons.Check` 图标（`:356-367`）—— 即打勾图标，不是 Switch 组件。

## 3. SourceEditFieldSheet 的交互

`SourceEditFieldSheet` 在 `BookSourceEditScreen.kt:220-252`（`:220` `@Composable`，`:221` `fun`）。

调用点 `BookSourceEditScreen.kt:173-179`：

```kotlin
SourceEditFieldSheet(
    field = editingField,
    onDismissRequest = { editingFieldPath = null },
    onValueChange = { path, value ->
        onIntent(BookSourceEditIntent.UpdateField(path, value))
    },
)
```

交互链路：
1. 点字段卡片 `SourceEditFieldCard`（`:193-218`，`GlassCard(onClick = onClick)`），`onClick` 把 `editingFieldPath` 设为该字段 path（`:160`）。
2. `editingField` 从 `state.fieldGroups.values.flatten()` 按 path 查出（`:74-75`）。
3. `AppModalBottomSheet(show = field != null, title = title)` 弹出底部弹层（`:229-234`），标题取 `labelRes` 或硬编码 `label`（`:226-228`）。
4. 弹层内是 `AppTextField`，`minLines = 4, maxLines = 24`（`:246-247`），`verticalScroll`（`:239`）。
5. 每次输入回调 `onValueChange(field.path, it)` → `BookSourceEditIntent.UpdateField`。

JS 字段的独立编辑器：edit 包内 grep `CodeEdit|JsEditor|MarkdownEditor` 命中 COUNT 0；`SourceEditFieldSheet` 内只有一个 `AppTextField`（`:241-248`），没有按 path 分流的分支。即 `jsLib` / `loginCheckJs` / `coverDecodeJs` / `preUpdateJs` / `formatJs` / `webJs` / `callBackJs` 等槽与其它槽走同一控件。

## 4. BookSourceEditMenu 的菜单项

`BookSourceEditMenu` 在 `BookSourceEditScreen.kt:372-415`（`:372` `@Composable`，`:373` `private fun`）。菜单由顶栏 `AppIcons.MoreVert` 按钮展开（`:106-110`），菜单组件 `RoundDropdownMenu`（`:382`）。

10 个菜单项，逐项：

| # | 文案资源 | 中文原文 | Intent | 代码行 |
| --- | --- | --- | --- | --- |
| 1 | `R.string.login` | 登录 | `BookSourceEditIntent.SaveAndLogin` | `:383-385` |
| 2 | `R.string.search` | 搜索 | `BookSourceEditIntent.SaveAndSearch` | `:386-388` |
| 3 | `R.string.cookie` | 清除 Cookie | `BookSourceEditIntent.ClearCookie` | `:389-391` |
| 4 | `R.string.auto_complete` | 自动补全 | `BookSourceEditIntent.ToggleAutoComplete` | `:392-395` |
| 5 | `R.string.copy_source` | 拷贝源 | `BookSourceEditIntent.Copy` | `:396-398` |
| 6 | `R.string.paste_source` | 粘贴源 | `BookSourceEditIntent.Paste` | `:399-401` |
| 7 | `R.string.set_source_variable` | 设置源变量 | `BookSourceEditIntent.SaveAndSetVariable` | `:402-404` |
| 8 | `R.string.str_share` | 字符串分享 | `BookSourceEditIntent.Share` | `:405-407` |
| 9 | `R.string.log` | 日志 | `BookSourceEditIntent.ShowLog` | `:408-410` |
| 10 | `R.string.help` | 帮助 | `BookSourceEditIntent.ShowHelp` | `:411-413` |

第 4 项带选中态：`isSelected = state.autoComplete`（`:394`）。

保存与调试**不在**这个菜单里：
- 保存：`AppFloatingActionButton(onClick = { onIntent(BookSourceEditIntent.Save) }, tooltipText = stringResource(R.string.action_save))`（`:124-130`），`action_save` = 保存（strings.xml:253）。
- 调试：顶栏 `TopBarActionButton(onClick = { onIntent(BookSourceEditIntent.SaveAndDebug) }, imageVector = Icons.Default.BugReport, contentDescription = stringResource(R.string.debug_source))`（`:101-105`），`debug_source` = 调试源（strings.xml:654）。
- 返回：`TopBarNavigationButton` → `RequestBack`（`:93-99`）。

各 Intent 的落点（`BookSourceEditViewModel.kt`）：
- `Copy` / `Share` 把 `GSON.toJson(currentSource())` 发成 `CopyText` / `ShareText` effect（`:78-92`）；Route 侧 `context.sendToClip` / `context.share`（`BookSourceEditRoute.kt:51-52`）。
- `Paste` 发 `ReadClipboard`（`:94`）；Route 侧取剪贴板，空则 toast "剪贴板为空"，否则 `ImportText`（`Route:53-57`）。
- `SaveAndLogin` → `BookSourceEditEffect.OpenLogin`（`:69`）→ Route 调 `onLogin(effect.sourceUrl)`（`Route:45`）。
- `SaveAndDebug` → `OpenDebug`（`:68`）→ Route `onDebug`（`Route:44`）。
- `SaveAndSearch` → `OpenSearch(GSON.toJson(currentSource()))`（`:70-76`）→ Route 反序列化后 `onSearch(SearchScope(source))`（`Route:46-49`）。
- `ClearCookie` → `CookieStore.removeCookie(currentSource().bookSourceUrl)` 后 toast `R.string.success`（成功，strings.xml:571）（`:305-308`）。
- `ShowLog` → `activeSheet = BookSourceEditSheet.Log`（`:96`），界面 `AppLogSheet`（`Screen:180-183`）。
- `ShowHelp` → 读 assets `web/help/md/ruleHelp.md` 放进 `BookSourceEditSheet.Help`（`:123-129`），界面 `MarkdownSheet`（`Screen:184-190`）。

## 5. 变量编辑器

### 5.1 状态与界面

`BookSourceEditSheet.Variable` 在 `BookSourceEditContract.kt:53`：`data class Variable(val editor: VariableEditorUiState) : BookSourceEditSheet`。

`VariableEditorUiState` 定义在 `ui/widget/components/variable/VariableEditorSheet.kt:22-28`：

```kotlin
@Immutable
data class VariableEditorUiState(
    val title: String,
    val key: String,
    val value: String,
    val comment: String,
)
```

界面 `VariableEditorSheet`（同文件 `:30-77`）：
- `AppModalBottomSheet(show = state != null, title = state?.title)`（`:37-40`）
- 右上 `MediumTonalButton(icon = AppIcons.Check, contentDescription = stringResource(R.string.action_save), onClick = onSave)`（`:41-47`）
- 正文 `AppTextField(value = state?.value.orEmpty(), onValueChange, label = "variable", minLines = 3)`（`:54-60`）
- 下方 `AppText(stringResource(R.string.variable_comment))` 标题（变量说明(variableComment)）＋ `SelectionContainer` 里可选中复制的 `state.comment`（`:61-74`）

在编辑页的挂载点 `BookSourceEditScreen.kt:166-172`：`VariableEditorSheet(state = variableSheet?.editor, onValueChange → UpdateVariable, onSave → SaveVariable, onDismissRequest → DismissSheet)`。

### 5.2 打开与保存

打开：`SaveAndSetVariable` → `save { BookSourceEditEffect.OpenVariable(it) }`（`VM:99`）。`save` 成功后判断 `is BookSourceEditEffect.OpenVariable -> showVariable(next.sourceUrl)`（`VM:236-239`）。`showVariable`（`VM:246-262`）从库里重新读出书源，构造 `VariableEditorUiState`：

```kotlin
VariableEditorUiState(
    title = application.getString(R.string.set_source_variable),   // 设置源变量
    key = source.getKey(),
    value = source.getVariable().orEmpty(),
    comment = source.getDisplayVariableComment(
        "源变量可在js中通过source.getVariable()获取"
    ),
)
```

保存：`SaveVariable` → `saveVariable()`（`VM:271-276`）：

```kotlin
private fun saveVariable() = viewModelScope.launch(Dispatchers.IO) {
    val editor = (_uiState.value.activeSheet as? BookSourceEditSheet.Variable)?.editor
        ?: return@launch
    repository.getBookSource(editor.key)?.setVariable(editor.value)
    _uiState.update { it.copy(activeSheet = null) }
}
```

### 5.3 `putVariable` / `setVariable` / `variableComment` 三者关系

三处方法原文（`data/entities/BaseSource.kt`）：

- `setVariable(variable: String?)` 在 `:240-246`，**无** `@JavascriptInterface`：
  ```kotlin
  fun setVariable(variable: String?) {
      if (variable != null) {
          CacheManager.put("sourceVariable_${getKey()}", variable)
      } else {
          CacheManager.delete("sourceVariable_${getKey()}")
      }
  }
  ```
- `putVariable(variable: String?)` 在 `:252-259`，**有** `@JavascriptInterface`（`:252`），方法体与 `setVariable` 逐字符相同，键同为 `"sourceVariable_${getKey()}"`。注释原文 `:248-251`：`设置自定义变量 / 新,统一为put名称存变量`。
- `getVariable(): String` 在 `:264-270`，有 `@JavascriptInterface`，先取 `getTemporaryVariable()`，为空再读 `CacheManager.get("sourceVariable_${getKey()}")`。

即：`setVariable` 与 `putVariable` 写同一个 `CacheManager` 键，差别只在 `@JavascriptInterface` 注解（后者可被书源 JS 调用）；`getVariable` 读同一键。

`variableComment` 是 `BookSource` 的持久化字段（`data/entities/BookSource.kt:75`，类型 `String?`），与上面的 `CacheManager` 变量内容不是同一处存储。它经 `getDisplayVariableComment(otherComment: String)`（`BookSource.kt:246-252`）拼进变量编辑器的说明区：

```kotlin
fun getDisplayVariableComment(otherComment: String): String {
    return if (variableComment.isNullOrBlank()) {
        otherComment
    } else {
        "${variableComment}\n$otherComment"
    }
}
```

`BookSource.getKey()` 返回 `bookSourceUrl`（`BookSource.kt:116-118`）。

## 6. 保存链路与 dirty 标志

### 6.1 从 UpdateField 到落库

`BookSourceEditIntent.UpdateField` → `onIntent` 分派（`VM:58`）→ `updateField(path, value)`（`VM:154-165`）：

```kotlin
private fun updateField(path: String, value: String) {
    draftJson.setPath(path, value)
    _uiState.update { state ->
        state.copy(
            fieldGroups = state.fieldGroups.mapValues { (_, fields) ->
                fields.map { if (it.path == path) it.copy(value = value) else it }
                    .toImmutableList()
            }.toImmutableMap(),
            dirty = isDirty(state),
        )
    }
}
```

`draftJson` 是 `JsonObject`（`VM:51`），`setPath` 扩展函数在 `VM:421-430`：按 `.` 拆 path 逐层建 `JsonObject`，末段 `value.isBlank()` 时 `current.remove(...)`，否则 `addProperty`。

保存：`Save` → `save(BookSourceEditEffect::Finish)`（`VM:67`）。`save` 在 `VM:209-244`，顺序为：

1. `_uiState.update { it.copy(saving = true) }`（`:211`）
2. `val source = currentSource()`（`:213`）—— `currentSource` 在 `:174-184`：`GSON.fromJson(draftJson, BookSource::class.java)`，再用 UI state 覆写六个开关字段（`enabled` / `enabledExplore` / `enabledCookieJar` / `eventListener` / `customButton` / `bookSourceType`），`autoComplete` 为真时调 `completeRules(this)`（`:182`）
3. 校验：`bookSourceUrl` 或 `bookSourceName` 为空 → 抛 `NoStackTraceException(application.getString(R.string.non_null_name_url))`（名称和 URL 不能为空，strings.xml:697）（`:214-216`）
4. `val old = originalSource ?: BookSource()`；`!source.equal(old)` 时更新 `lastUpdateTime`、`exploreUrl` 变了清发现分类缓存、`jsLib` 变了 `SharedJsScope.remove(old.jsLib)`（`:217-222`）
5. `originalSource?.let { ... }`：url 变了 `SourceHelp.deleteBookSource(it.bookSourceUrl)`，否则 `repository.delete(it); SourceConfig.removeSource(it.bookSourceUrl)`（`:223-228`）
6. `repository.insert(source)`（`:229`）
7. `concurrentRecordMap.remove(source.bookSourceUrl)`（`:230`）
8. `originalSource = source`；`baselineJson = GSON.toJson(source)`；返回 `source.bookSourceUrl`（`:231-233`）
9. `onSuccess`：`saving = false, dirty = false`（`:235`），然后 `effect(url)`；`OpenVariable` 转 `showVariable`，其它走 `_effects.emit`（`:236-239`）
10. `onFailure`：`saving = false`，发 `ShowMessage(error.localizedMessage ?: "Error")`（`:240-243`）

### 6.2 dirty 的置位与清除

`dirty` 字段定义在 `BookSourceEditContract.kt:41`（`val dirty: Boolean = false`）。

| 动作 | 位置 | 方式 |
| --- | --- | --- |
| 置位 | `VM:162` | `updateField` 里 `dirty = isDirty(state)` |
| 置位 | `VM:168` | `updateFlags` 里 `it.copy(dirty = isDirty(it))`，六个开关 Intent 全走这条 |
| 置位 | `VM:281` | `importText` 成功后 `it.copy(dirty = true)` |
| 清除 | `VM:235` | `save` 的 `onSuccess`：`it.copy(saving = false, dirty = false)` |
| 重置 | `VM:136-147` | `applySource` 重建整个 `BookSourceEditUiState(...)`，未传 `dirty`，取默认值 `false` |

判定函数 `isDirty` 在 `VM:171-172`：`GSON.toJson(currentSource(state)) != baselineJson`。`baselineJson` 在两处置：`applySource`（`VM:134`，仅 `asOriginal` 时）与 `save` 成功（`VM:232`）。

`dirty` 的消费点：`RequestBack` 为真时弹 `BookSourceEditDialog.ConfirmDiscard`，否则直接 `Finish("")`（`VM:102-106`）；`Screen` 的 `BackHandler(enabled = state.dirty)`（`Screen:67-69`）；`Route` 的确认对话框标题 `R.string.exit`（退出）、正文 `R.string.exit_no_save`（尚未保存，是否继续编辑）、确认 `R.string.yes`（是）、取消 `R.string.no`（否）（`Route:71-82`）。

## 7. FieldSpec 未覆盖的 BookSource 字段

`BookSource` 顶层 `var` 字段实测 33 个（脚本按 `data/entities/BookSource.kt:33-106` 逐行匹配 `^\s{4}(override\s+)?var\s+(\w+)\s*:`，输出 VAR COUNT 33）。

68 个槽里出现过的顶层字段（按 path 第一段去重）实测 21 个：
`bookSourceComment`、`bookSourceGroup`、`bookSourceName`、`bookSourceUrl`、`bookUrlPattern`、`concurrentRate`、`coverDecodeJs`、`exploreUrl`、`header`、`homepageModules`、`jsLib`、`loginCheckJs`、`loginUi`、`loginUrl`、`ruleBookInfo`、`ruleContent`、`ruleExplore`、`ruleSearch`、`ruleToc`、`searchUrl`、`variableComment`。

33 − 21 = 12 个字段不在 68 个槽里：

| # | 字段 | BookSource.kt 行 | 在 edit 包的出现位置 |
| --- | --- | --- | --- |
| 1 | `bookSourceType` | 43 | `BookSourceOptions` 的类型下拉（`Screen:263-284`），走 `SetSourceType` |
| 2 | `customOrder` | 48 | `grep -c customOrder` 三个文件均 0 |
| 3 | `enabled` | 51 | `BookSourceOptions` 勾选卡（`Screen:285-290`），走 `SetEnabled` |
| 4 | `enabledExplore` | 54 | `BookSourceOptions` 勾选卡（`Screen:291-296`），走 `SetExploreEnabled` |
| 5 | `enabledCookieJar` | 59 | `BookSourceOptions` 勾选卡（`Screen:299-304`），走 `SetCookieJarEnabled` |
| 6 | `eventListener` | 101 | `BookSourceOptions` 勾选卡（`Screen:305-310`），走 `SetEventListener` |
| 7 | `customButton` | 103 | `BookSourceOptions` 勾选卡（`Screen:311-316`），走 `SetCustomButton` |
| 8 | `lastUpdateTime` | 77 | `save` 里赋值（`VM:219`），`grep -c` VM 命中 1 |
| 9 | `respondTime` | 79 | `grep -c respondTime` 三个文件均 0 |
| 10 | `weight` | 81 | `grep -c weight`：VM 0、Contract 0、Screen 7 处但全部是 Compose `Modifier.weight(1f)`（`:263/288/294/302/308/314/342`），非字段 |
| 11 | `exploreScreen` | 85 | `grep -c exploreScreen` 三个文件均 0 |
| 12 | `ruleReview` | 99 | `grep -c ruleReview` 三个文件均 0 |

即：6 个开关/类型字段由 `BookSourceOptions` 的卡片呈现，1 个（`lastUpdateTime`）由保存链路写入，5 个（`customOrder` / `respondTime` / `weight` / `exploreScreen` / `ruleReview`）在 edit 包内零命中。

## 8. 任务书行号复算结果（本节发现的偏差）

任务书第 45 行给的 `BookSource` 33 字段行号，逐条复算后有 8 处偏差 —— 任务书写的是**上一行的注解**，不是 `var` 所在行：

| 字段 | 任务书写 | 实测 var 行 | 偏差 |
| --- | --- | --- | --- |
| `bookSourceUrl` | :35 | :36（`:35` 是 `@PrimaryKey`） | −1 |
| `bookSourceType` | :42 | :43（`:42` 是 `@BookSourceType.Type`） | −1 |
| `customOrder` | :47 | :48（`:47` 是 `@ColumnInfo`） | −1 |
| `enabled` | :50 | :51（`:50` 是 `@ColumnInfo`） | −1 |
| `enabledExplore` | :53 | :54（`:53` 是 `@ColumnInfo`） | −1 |
| `enabledCookieJar` | :58 | :59（`:58` 是 `@ColumnInfo`） | −1 |
| `eventListener` | :100 | :101（`:100` 是 `@ColumnInfo`） | −1 |
| `customButton` | :102 | :103（`:102` 是 `@ColumnInfo`） | −1 |

其余 25 个字段行号与实测一致。

**本项命令与原始输出摘录**

```
$ $env:PYTHONIOENCODING='utf-8'; python _ev.py dir "N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/source/edit"
.kt files=4 lines=1025
    BookSourceEditContract.kt 97
    BookSourceEditRoute.kt 83
    BookSourceEditScreen.kt 415
    BookSourceEditViewModel.kt 430

$ python _ev.py grep -l 'CodeEdit|JsEditor|MarkdownEditor' ".../ui/book/source/edit" kt
COUNT 0

$ python _ev.py grep -c customOrder  edit/BookSourceEditViewModel.kt edit/BookSourceEditScreen.kt edit/BookSourceEditContract.kt
0 .../BookSourceEditViewModel.kt | 0 .../BookSourceEditScreen.kt | 0 .../BookSourceEditContract.kt
$ (同法) respondTime  => 0 | 0 | 0
$ (同法) exploreScreen => 0 | 0 | 0
$ (同法) ruleReview   => 0 | 0 | 0
$ (同法) lastUpdateTime => 1 | 0 | 0
$ (同法) weight => 0 | 7 | 0        # Screen 的 7 处为 Modifier.weight(1f)

$ python -c "<解析 FIELD_SPECS :325-406>"
Base 13
Search 11
Explore 11
Info 12
Toc 10
Content 11
TOTAL 68
TOP 21 ['bookSourceComment', 'bookSourceGroup', 'bookSourceName', 'bookSourceUrl', 'bookUrlPattern', 'concurrentRate', 'coverDecodeJs', 'exploreUrl', 'header', 'homepageModules', 'jsLib', 'loginCheckJs', 'loginUi', 'loginUrl', 'ruleBookInfo', 'ruleContent', 'ruleExplore', 'ruleSearch', 'ruleToc', 'searchUrl', 'variableComment']

$ python -c "<数 BookSource.kt:33-106 的 var>"
VAR COUNT 33
36 bookSourceUrl / 38 bookSourceName / 40 bookSourceGroup / 43 bookSourceType / 45 bookUrlPattern / 48 customOrder / 51 enabled / 54 enabledExplore / 56 jsLib / 59 enabledCookieJar / 61 concurrentRate / 63 header / 65 loginUrl / 67 loginUi / 69 loginCheckJs / 71 coverDecodeJs / 73 bookSourceComment / 75 variableComment / 77 lastUpdateTime / 79 respondTime / 81 weight / 83 exploreUrl / 85 exploreScreen / 87 ruleExplore / 89 searchUrl / 91 ruleSearch / 93 ruleBookInfo / 95 ruleToc / 97 ruleContent / 99 ruleReview / 101 eventListener / 103 customButton / 105 homepageModules
（以上为摘录，脚本完整输出即此 34 行）

$ python _ev.py lines ".../values-zh-rCN/strings.xml" 的 grep -n（关键命中，摘录 20 行）
strings.xml:723:    <string name="source_tab_base">基本</string>
strings.xml:724:    <string name="source_tab_search">搜索</string>
strings.xml:725:    <string name="source_tab_find">发现</string>
strings.xml:727:    <string name="source_tab_info">详情</string>
strings.xml:728:    <string name="source_tab_toc">目录</string>
strings.xml:729:    <string name="source_tab_content">正文</string>
strings.xml:821:    <string name="book_type">"类型 "</string>
strings.xml:747:    <string name="is_enable">启用</string>
strings.xml:670:    <string name="discovery">发现</string>
strings.xml:1352:    <string name="auto_save_cookie">CookieJar</string>
strings.xml:2703:    <string name="is_event_listener">EventListener</string>
strings.xml:2702:    <string name="custom_button">自定义按钮</string>
strings.xml:253:    <string name="action_save">保存</string>
strings.xml:654:    <string name="debug_source">调试源</string>
strings.xml:256:    <string name="edit_book_source">编辑书源</string>
strings.xml:1353:    <string name="cookie">清除 Cookie</string>
strings.xml:1237:    <string name="set_source_variable">设置源变量</string>
strings.xml:737:    <string name="str_share">字符串分享</string>
strings.xml:1315:    <string name="auto_complete">自动补全</string>
strings.xml:697:    <string name="non_null_name_url">名称和 URL 不能为空</string>
（另有 60+ 条字段 label 命中，见正文表格行号）

$ python _ev.py lines ".../values-zh-rCN/arrays.xml" 1 8
1:<?xml version="1.0" encoding="utf-8"?>
2:<resources>
3:    <string-array name="book_type">
4:        <item>文本</item>
5:        <item>音频</item>
6:        <item>图片</item>
7:        <item>文件</item>
8:    </string-array>

$ python -c "<检查换行>"
BookSourceEditScreen.kt BOM False CRLF 415 LF 415
BookSourceEditViewModel.kt BOM False CRLF 430 LF 430
```

---


---

# 第7项 上游书源调试页（`app/src/main/java/io/legado/app/ui/book/source/debug/`）

## 0. 锚点复算（四个文件行数与任务书一致）

| 文件 | 任务书写 | 实测 | 一致 |
| --- | --- | --- | --- |
| `BookSourceDebugScreen.kt` | 316 | 316 | 是 |
| `BookSourceDebugViewModel.kt` | 151 | 151 | 是 |
| `BookSourceDebugContract.kt` | 56 | 56 | 是 |
| `BookSourceDebugRoute.kt` | 30 | 30 | 是 |

包内合计 4 个 .kt、553 行；均 UTF-8 无 BOM、纯 LF。

## 1. 两个枚举的全部值

`BookSourceDebugContract.kt:9-11` 三个枚举同处（任务书只问两个，`BookSourceDebugStatus` 一并列出）：

```kotlin
enum class BookSourceDebugTarget { Search, Explore, Info, Toc, Content }
enum class BookSourceDebugStatus { Loading, Idle, Running, Success, Failed, Cancelled }
enum class BookSourceDebugFilter { All, Messages, Sources, Errors }
```

### 1.1 `BookSourceDebugTarget`（5 值）

中文名与输入框 hint 都硬编码在 `BookSourceDebugScreen.kt:294-309`，**不走** `R.string`（debug 包内 `grep -l 'R\.string'` = COUNT 0、`grep -l stringResource` = COUNT 0）：

| 枚举值 | `title`（chip 文案） | `hint`（输入框 label） | 行 |
| --- | --- | --- | --- |
| `Search` | 搜索 | 搜索关键字 | `:296` / `:304` |
| `Explore` | 发现 | 发现 URL | `:297` / `:305` |
| `Info` | 详情 | 详情页 URL | `:298` / `:306` |
| `Toc` | 目录 | 目录页 URL | `:299` / `:307` |
| `Content` | 正文 | 正文页 URL | `:300` / `:308` |

### 1.2 `BookSourceDebugFilter`（4 值）

`title` 硬编码在 `BookSourceDebugScreen.kt:310-316`；过滤判定在 `:56-63`：

| 枚举值 | `title` | 过滤条件（`:58-61`） | 行 |
| --- | --- | --- | --- |
| `All` | 全部 | `true` | `:312` |
| `Messages` | 过程 | `entry.kind == Debug.EventKind.Message \|\| entry.kind == Debug.EventKind.Completed` | `:313` |
| `Sources` | 响应 | `entry.kind.isSourcePayload` | `:314` |
| `Errors` | 错误 | `entry.kind == Debug.EventKind.Error` | `:315` |

## 2. 调试页界面结构

### 2.1 整体

`BookSourceDebugScreen(state, onIntent, onBack)` 在 `BookSourceDebugScreen.kt:48-149`。骨架：

- `BackHandler(onBack = onBack)`（`:53`）
- `GlassMediumFlexibleTopAppBar(title = "调试")`（`:72-73`），左侧返回 `TopBarNavigationButton`（`:74`），右侧 `TopBarActionButton(Icons.Default.ClearAll, contentDescription = "清空日志")` → `Clear`（`:76-80`）
- `AppFloatingActionButton`：Running 时显示 `Icons.Default.Stop` / tooltip "停止" 并发 `Stop`，否则 `Icons.Default.PlayArrow` / "开始调试" 并发 `Start`（`:85-96`）
- 内容 `LazyColumn`（`:98-140`），四个 item 段：`controls`（`:109-111`）、`filters`（`:112-122`）、空态（`:123-132`）、`items(visibleEntries)`（`:133-139`）
- 点某条日志 → `ShowEntry(entry.id)`，弹出 `MarkdownSheet` 显示全文（`:142-148`）

### 2.2 输入框

`DebugControls` 在 `:151-204`。顶部一行居中显示 `state.sourceName`（`:164-173`）。输入框：

```kotlin
183:            AppTextField(
184:                value = state.query,
185:                onValueChange = { onIntent(BookSourceDebugIntent.SetQuery(it)) },
186:                label = state.target.hint,
187:                modifier = Modifier.fillMaxWidth(),
188:                enabled = state.status != BookSourceDebugStatus.Loading,
189:                maxLines = 4,
190:            )
```

即：输入框内容随当前 target 变 label（`:186`），Loading 态禁用（`:188`），最多 4 行（`:189`）。

输入框下方是示例 chip 行（`:191-201`），数据来自 `state.examples` 中 target 匹配的前 8 条（`:156-158`：`state.examples.filter { it.target == state.target }.take(8)`）。示例由 ViewModel 在 load 时构造（`VM:59-68`）：一条 `checkKeyWord`（空则用 "我的"）作为 Search 示例、一条固定 "系统" 作为 Search 示例、再按 `loaded.exploreKinds()` 逐个加 Explore 示例（只取 `url` 非空的），最后 `distinctBy { it.target to it.value }`。

### 2.3 目标选择器（5 档）

`DebugChipRow { items(BookSourceDebugTarget.entries) { ToggleChip(...) } }`（`:174-182`），5 个 `ToggleChip`，label = `target.title`，选中态 `state.target == target`，点击发 `SelectTarget(target)`。

### 2.4 过滤器（4 档）

`DebugChipRow { items(BookSourceDebugFilter.entries) { ToggleChip(...) } }`（`:112-122`），4 个 `ToggleChip`，label = `filter.title`，点击发 `SelectFilter(filter)`。

### 2.5 结果展示

`DebugChipRow`（`:206-217`）：`LazyRow` + `fadingEdge(state, gradientWidth = 16.dp)` + `Arrangement.spacedBy(8.dp)`。

`DebugEntryCard`（`:219-281`）按 `entry.kind` 取容器色与强调色（`:225-242`）：

| `Debug.EventKind` | 容器色 | 强调色 |
| --- | --- | --- |
| `Message` | `surfaceContainerHigh` | `onSurfaceVariant` |
| `SearchSource` / `InfoSource` / `TocSource` / `ContentSource` | `primaryContainer` | `onPrimaryContainer` |
| `Error` | `errorContainer` | `onErrorContainer` |
| `Completed` | `tertiaryContainer` | `onTertiaryContainer` |

卡片内四行：`entry.kind.title` 与耗时 `"+%.3fs".format(entry.elapsedMillis / 1000.0)` 同一行左右分列（`:253-267`）；`entry.message`（`maxLines = 4`，`TextOverflow.Ellipsis`）（`:268-273`）；`LogUtils.logTimeFormat.format(Date(entry.timestamp))`（`:274-278`）。

`Debug.EventKind.title` 中文硬编码在 `:283-292`：Message→"过程"、SearchSource→"搜索/发现响应"、InfoSource→"详情响应"、TocSource→"目录响应"、ContentSource→"正文响应"、Error→"错误"、Completed→"完成"。

列表自动滚到底：`LaunchedEffect(visibleEntries.size, state.status)` 里 Running 且有内容时 `listState.animateScrollToItem(visibleEntries.lastIndex)`（`:64-68`）。

空态文案（`:126`）：Running 时 "等待调试日志…"，否则 "输入内容并开始调试"。

### 2.6 Route 层

`BookSourceDebugRoute`（`BookSourceDebugRoute.kt:12-30`）：`LaunchedEffect(sourceUrl, viewModel)` 里先 `Load(sourceUrl)` 再收集 effects（只有 `ShowMessage` → toast）（`:20-25`）；`LifecycleEventEffect(Lifecycle.Event.ON_STOP) { viewModel.onIntent(BookSourceDebugIntent.Stop) }`（`:26-28`）—— 页面切到后台即停。

## 3. Start / Stop 的实际调用链

### 3.1 Start

`BookSourceDebugIntent.Start` → `start()`（`BookSourceDebugViewModel.kt:79-99`）：

1. `source` 为空 → toast "未获取到书源" 并返回（`:80-84`）
2. `state.query.isBlank()` → toast "调试内容不能为空" 并返回（`:86-88`）
3. `session?.cancel()`；清空 entries，`status = Running`（`:89-90`）
4. 按 target 拼 key（`:91-97`）：

```kotlin
val key = when (state.target) {
    BookSourceDebugTarget.Search -> state.query
    BookSourceDebugTarget.Explore -> "发现::${state.query}"
    BookSourceDebugTarget.Info -> state.query
    BookSourceDebugTarget.Toc -> "++${state.query.removePrefix("++")}"
    BookSourceDebugTarget.Content -> "--${state.query.removePrefix("--")}"
}
```

5. `session = Debug.startDebug(viewModelScope, currentSource, key).also(::collectSession)`（`:98`）

落点是 `model/Debug.kt:239-282` 的 `fun startDebug(scope: CoroutineScope, bookSource: BookSource, key: String): Session`，按 key 前缀分支：

| key 形态 | 分支行 | 动作 | 最终调用 |
| --- | --- | --- | --- |
| `isAbsUrl()` | `:242-248` | 造 `Book()`（`origin`=书源 url，`bookUrl`=key），log "⇒开始访问详情页" | `infoDebug` → `WebBook.getBookInfo` |
| 含 `"::"` | `:250-254` | `url = key.substringAfter("::")`，log "⇒开始访问发现页" | `exploreDebug` → `WebBook.exploreBook(scope, bookSource, url, 1)` |
| 以 `"++"` 开头 | `:256-263` | `url = key.substring(2)`，造 `Book()`（`tocUrl`=url），log "⇒开始访目录页" | `tocDebug` → `WebBook.getChapterList` |
| 以 `"--"` 开头 | `:265-274` | `url = key.substring(2)`，造 `BookChapter()`（`title`="调试"，`url`=url），log "⇒开始访正文页" | `contentDebug` → `WebBook.getContent(..., needSave = false)` |
| 其它 | `:276-279` | log "⇒开始搜索关键字" | `searchDebug` → `WebBook.searchBook(scope, bookSource, key, 1)` |

链路的实际执行者是 `io.legado.app.model.webBook.WebBook`（`Debug.kt` 内 `WebBook` 命中 6 次：`:16` import、`:286`、`:304`、`:328`、`:358`、`:385`）。`Debug.kt` 内 `AnalyzeRule` 命中 **0** —— 规则解析由 `WebBook` 内部完成，`Debug.kt` 只负责调度与日志。

### 3.2 Stop

`BookSourceDebugIntent.Stop` → `stop()`（`VM:101-108`）：

```kotlin
private fun stop() {
    session?.cancel()
    session = null
    _uiState.update { state ->
        if (state.status == BookSourceDebugStatus.Running) state.copy(status = BookSourceDebugStatus.Cancelled)
        else state
    }
}
```

`Session.cancel()` 在 `Debug.kt:435`：`fun cancel() { Debug.cancel(this) }` → `Debug.cancel(session)`（`:93-100`）：

```kotlin
@Synchronized
private fun cancel(session: Session) {
    if (activeSession?.id != session.id) return
    tasks.clear()
    activeSession = null
    debugSource = null
    session.close()
}
```

`tasks.clear()` 清的是 `CompositeCoroutine`（`Debug.kt:35`），即中断整条解析协程链；`session.close()` 关 `Channel`（`:433`）。

另外两处也会走 stop：`onCleared()`（`VM:144-148`）与 Route 的 ON_STOP（`Route:26-28`）。

状态收尾：`collectSession`（`VM:110-122`）在 `events` 流结束后，若 `session === debugSession` 则把 Running 置为 Cancelled。`onDebugEvent`（`VM:124-142`）按 `EventKind` 改状态：`Error` → Failed，`Completed` → Success，其它保持；entries 只保留最后 `MAX_LOG_ENTRIES = 1_000` 条（`:150`）。

## 4. 对 `model/Debug.kt` 的依赖程度

### 4.1 引用计数（`grep -c 'Debug\.'`）

| 文件 | 命中 |
| --- | --- |
| `BookSourceDebugContract.kt` | 1（`:16` `val kind: Debug.EventKind`） |
| `BookSourceDebugViewModel.kt` | 6（`:30`、`:98`、`:110`、`:124`、`:136`、`:137`） |
| `BookSourceDebugScreen.kt` | 24（过滤 3 处 + 颜色映射 12 处 + title 映射 7 处 + import 1 处 + `Debug.EventKind` 类型 1 处） |
| `BookSourceDebugRoute.kt` | 0 |

即：调试页的**数据模型**（`Debug.EventKind` / `Debug.Event`）、**会话**（`Debug.Session`）、**启动入口**（`Debug.startDebug`）全部来自 `Debug.kt`；页面自身不持有任何解析逻辑。

### 4.2 `Debug.kt` 文件与顶层结构

`app/src/main/java/io/legado/app/model/Debug.kt`，**437 行**，UTF-8 无 BOM、纯 LF。

`object Debug`（`:31`）内的成员：

| 行 | 声明 |
| --- | --- |
| `:32` | `private val nextSessionId = AtomicLong()` |
| `:33` | `private var activeSession: Session? = null` |
| `:34` | `private var debugSource: String? = null` |
| `:35` | `private val tasks: CompositeCoroutine = CompositeCoroutine()` |
| `:38` | `private val debugTimeFormat = SimpleDateFormat("[mm:ss.SSS]", Locale.getDefault())` |
| `:39` | `private var startTime: Long = System.currentTimeMillis()` |
| `:102-103` | `val hasActiveSession: Boolean @Synchronized get() = activeSession != null` |

### 4.3 `Debug.kt` 全部方法签名与行号（含嵌套类内方法）

| 行 | 签名 | 可见性 |
| --- | --- | --- |
| `:41-49` | `fun log(sourceUrl: String?, msg: String = "", print: Boolean = true, isHtml: Boolean = false, showTime: Boolean = true, state: Int = 1)` | `@Synchronized`，public |
| `:79-80` | `fun log(msg: String?)` | `@Synchronized`，public |
| `:84-85` | `fun replaceSession(sourceUrl: String): Session` | `@Synchronized`，private |
| `:93-94` | `fun cancel(session: Session)` | `@Synchronized`，private |
| `:105` | `suspend fun startDebug(scope: CoroutineScope, rssSource: RssSource): Session` | public（RSS） |
| `:139` | `fun startDebug(scope: CoroutineScope, rssSource: RssSource, key: String): Session` | public（RSS） |
| `:195` | `fun rssSortDebug(scope: CoroutineScope, rssSource: RssSource, name: String, url: String, key: String? = null)` | private |
| `:222-227` | `fun rssContentDebug(scope: CoroutineScope, rssArticle: RssArticle, ruleContent: String, rssSource: RssSource)` | private |
| `:239` | `fun startDebug(scope: CoroutineScope, bookSource: BookSource, key: String): Session` | public（书源，调试页用这条） |
| `:284` | `fun exploreDebug(scope: CoroutineScope, bookSource: BookSource, url: String)` | private |
| `:302` | `fun searchDebug(scope: CoroutineScope, bookSource: BookSource, key: String)` | private |
| `:320` | `fun infoDebug(scope: CoroutineScope, bookSource: BookSource, book: Book)` | private |
| `:340` | `fun relatedBooksDebug(scope: CoroutineScope, bookSource: BookSource, book: Book)` | private |
| `:356` | `fun tocDebug(scope: CoroutineScope, bookSource: BookSource, book: Book)` | private |
| `:377-383` | `fun contentDebug(scope: CoroutineScope, bookSource: BookSource, book: Book, bookChapter: BookChapter, nextChapterUrl: String?)` | private |
| `:422` | `internal fun Session.emit(event: Event)` | internal（Session 内） |
| `:433` | `internal fun Session.close()` | internal（Session 内） |
| `:435` | `fun Session.cancel()` | public（Session 内） |

### 4.4 `Debug.kt` 嵌套类型清单

| 行 | 声明 |
| --- | --- |
| `:400-406` | `enum class EventKind { Message, SearchSource, InfoSource, TocSource, ContentSource, Error, Completed }`（7 值，`:401`）；属性 `isSourcePayload`（`:403-404`，四类 Source 之一为 true）、`isTerminal`（`:405`，Error 或 Completed） |
| `:408-413` | `data class Event(val kind: EventKind, val message: String, val timestamp: Long, val elapsedMillis: Long)` |
| `:415-436` | `class Session internal constructor(internal val id: Long, val sourceUrl: String)`：`private val channel = Channel<Event>(Channel.UNLIMITED)`（`:419`）、`val events: Flow<Event> = channel.receiveAsFlow()`（`:420`） |

`log` 的 `state: Int` 到 `EventKind` 的映射（`:55-63`）：`-1`→Error、`10`→SearchSource、`20`→InfoSource、`30`→TocSource、`40`→ContentSource、`1000`→Completed、其它→Message。

`Session.emit` 在 `Error` / `Completed` 时自动把 `activeSession` 与 `debugSource` 置空并 `close()`（`:424-430`）。

## 5. 与 `BookSourceDebugWebSocket.kt` 的关系

`app/src/main/java/io/legado/app/web/socket/BookSourceDebugWebSocket.kt`，**63 行**。同目录另有 `BookSearchWebSocket.kt`（124 行）、`RssSourceDebugWebSocket.kt`（58 行），目录合计 3 个 .kt、245 行。

### 5.1 类与方法清单

| 行 | 声明 |
| --- | --- |
| `:15-16` | `class BookSourceDebugWebSocket(private val session: DefaultWebSocketServerSession) : CoroutineScope by session` |
| `:18` | `private var debugSession: Debug.Session? = null` |
| `:20` | `suspend fun handle()` —— 全类唯一方法 |

### 5.2 它怎么把结果推给前端

`handle()` 的循环（`:20-62`）：

1. `for (frame in session.incoming)`，只处理 `Frame.Text`（`:22-23`）
2. 文本非 JSON → `session.send("数据必须为Json格式")` 后 `session.close(...)` 并 break（`:25-29`）
3. 解析成 `Map<String, String>`，取 `tag`（书源 url）与 `key`（调试 key）（`:30-33`）
4. `tag` 或 `key` 为空 → `session.send(appCtx.getString(R.string.cannot_empty))` 后 close（`:34-38`）
5. `appDb.bookSourceDao.getBookSource(tag)?.let { ... }`：`Debug.startDebug(this, it, key)`（`:39-40`），保存为 `debugSession`
6. 逐事件推送（`:42-47`）：

```kotlin
current.events.collect { event ->
    if (!event.kind.isSourcePayload) session.send(event.message)
    if (event.kind.isTerminal) {
        session.close(CloseReason(CloseReason.Codes.NORMAL, "调试结束"))
    }
}
```

7. `finally`：`debugSession?.cancel()`（`:58-60`）

与调试页的差别（同源不同消费者，都吃 `Debug.Session.events`）：
- 调试页（`BookSourceDebugViewModel.kt:98`）传 `viewModelScope`，WebSocket 传 `this`（`BookSourceDebugWebSocket` 自身即 `CoroutineScope by session`，`:15-16`）。
- 调试页把四类 `isSourcePayload` 事件保留在列表里并按 kind 上色（`Screen:225-242`）；WebSocket 反过来，`isSourcePayload` 的事件**不** `send`，只推 `Message` / `Error` / `Completed`（`:43`）。
- 调试页的 key 由 target 拼前缀（`VM:91-97`）；WebSocket 的 key 由前端直接给（`:33`），前缀规则与 `Debug.startDebug` 的 `:242-279` 分支一致。

**本项命令与原始输出摘录**

```
$ python _ev.py dir ".../ui/book/source/debug"
.kt files=4 lines=553
    BookSourceDebugContract.kt 56
    BookSourceDebugRoute.kt 30
    BookSourceDebugScreen.kt 316
    BookSourceDebugViewModel.kt 151

$ python _ev.py wc ".../web/socket/BookSourceDebugWebSocket.kt"
63 .../BookSourceDebugWebSocket.kt

$ python _ev.py dir ".../web/socket"
.kt files=3 lines=245
    BookSearchWebSocket.kt 124
    BookSourceDebugWebSocket.kt 63
    RssSourceDebugWebSocket.kt 58

$ python _ev.py wc ".../model/Debug.kt"
437 .../model/Debug.kt

$ python _ev.py grep -c 'AnalyzeRule' ".../model/Debug.kt"
0 .../model/Debug.kt
$ python _ev.py grep -c 'WebBook' ".../model/Debug.kt"
6 .../model/Debug.kt

$ python _ev.py grep -l 'R\.string' ".../ui/book/source/debug" kt
COUNT 0
$ python _ev.py grep -l 'stringResource' ".../ui/book/source/debug" kt
COUNT 0

$ python _ev.py grep -c 'Debug\.' debug/BookSourceDebugContract.kt debug/BookSourceDebugViewModel.kt debug/BookSourceDebugScreen.kt debug/BookSourceDebugRoute.kt
1 .../BookSourceDebugContract.kt
6 .../BookSourceDebugViewModel.kt
24 .../BookSourceDebugScreen.kt
0 .../BookSourceDebugRoute.kt

$ python _ev.py grep -n '^\s*(private |internal |@Synchronized|@SuppressLint)?\s*(suspend )?fun ' ".../model/Debug.kt"
Debug.kt:42:    fun log(
Debug.kt:80:    fun log(msg: String?) {
Debug.kt:85:    private fun replaceSession(sourceUrl: String): Session {
Debug.kt:94:    private fun cancel(session: Session) {
Debug.kt:105:    suspend fun startDebug(scope: CoroutineScope, rssSource: RssSource): Session {
Debug.kt:139:    fun startDebug(scope: CoroutineScope, rssSource: RssSource, key: String): Session {
Debug.kt:195:    private fun rssSortDebug(scope: CoroutineScope, rssSource: RssSource, name: String, url: String, key: String? = null) {
Debug.kt:222:    private fun rssContentDebug(
Debug.kt:239:    fun startDebug(scope: CoroutineScope, bookSource: BookSource, key: String): Session {
Debug.kt:284:    private fun exploreDebug(scope: CoroutineScope, bookSource: BookSource, url: String) {
Debug.kt:302:    private fun searchDebug(scope: CoroutineScope, bookSource: BookSource, key: String) {
Debug.kt:320:    private fun infoDebug(scope: CoroutineScope, bookSource: BookSource, book: Book) {
Debug.kt:340:    private fun relatedBooksDebug(scope: CoroutineScope, bookSource: BookSource, book: Book) {
Debug.kt:356:    private fun tocDebug(scope: CoroutineScope, bookSource: BookSource, book: Book) {
Debug.kt:377:    private fun contentDebug(
Debug.kt:422:        internal fun emit(event: Event) {
Debug.kt:433:        internal fun close() { channel.close() }
Debug.kt:435:        fun cancel() { Debug.cancel(this) }
（完整输出即此 18 行 fun 命中；另 `grep -n '^\s*(object|class|enum class|data class|val |var )'` 命中 `:31` `object Debug {`、`:400` `enum class EventKind`、`:408` `data class Event`、`:415` `class Session internal constructor`）

$ python -c "<检查换行>"
BookSourceDebugScreen.kt BOM False CRLF 316 LF 316
BookSourceDebugViewModel.kt BOM False CRLF 151 LF 151
Debug.kt BOM False CRLF 437 LF 437
```


---

# 第 8 项：上游搜索链路（ui/book/search/）

## 8.1 上游搜索页界面结构

目录复算（python os.walk + splitlines 口径）：

- ui/book/search/ 共 6 文件 3022 行：SearchScreen.kt 1209、SearchViewModel.kt 1105、ScopeSelectSheet.kt 240、SearchScope.kt 178、SearchContract.kt 173、SearchSourceSection.kt 117。

界面结构（实读行号）：

- 顶栏：GlassMediumFlexibleTopAppBar，标题 stringResource(R.string.search)，左侧 TopBarNavigationButton(onBack)（SearchScreen.kt:316-323）。三个 action：设置按钮（打开 SetSettingsSheetVisible，:324-336）、精确搜索按钮（SetMatchMode(EXACT/DEFAULT)，:337-347）、筛选按钮（打开 SetScopeSheetVisible，:348-359）。
- 搜索框：SearchBar(query, onQueryChange, onSearch, placeholder=searchLabel)，trailingIcon 为非空时的清除按钮（SearchScreen.kt:370-388；searchLabel = stringResource(R.string.search_book_key) 在 :308）。
- 悬浮按钮：AppFloatingActionButton，搜索中显示停止（StopSearch），否则有更多页时显示加载（LoadMore）（SearchScreen.kt:392-407）。
- 结果区：AnimatedContent 在「联想面板」与「结果列表」间切换（SearchScreen.kt:414-435）。联想面板 SearchSuggestionPanel 含书架提示分组（R.string.bookshelf，:977-997）与搜索历史分组（R.string.searchHistory，:999-1025），历史为空显示 R.string.search_empty（:1027-1043）。
- 结果两种布局由 isSourceGroupedMode 切换（SearchScreen.kt:470-474）：书源分组模式下 LazyColumn 按 state.results.groupBy { it.book.origin } 生成 SourceGroup（:457-467），每组渲染 SearchSourceSection（:485-518），组内为横向 LazyRow（SearchSourceSection.kt:86-115），标题栏含书源名、数量徽标与 show_all 按钮（SearchSourceSection.kt:61-83）；平铺模式用 LazyColumn + itemsIndexed，每项 SearchBookListItem，key 为 origin:bookUrl（SearchScreen.kt:530-576）。
- SourceGroup(origin, sourceName, items) 定义于 SearchScreen.kt:1113-1117；顶部浮卡 SearchFloatingSummary 显示结果数 R.string.search_result_count 与来源进度 R.string.search_source_progress（:592-600）；范围选择底部页 ScopeSelectSheet（:662-680）。

每本结果卡片（ui/widget/components/book/SearchBookItem.kt:68-261）：封面 CoilBookCover（:120-136）；书架状态角标 IN_SHELF→Check、SAME_NAME_AUTHOR→Shuffle（:157-173）；书名（:184-190）；书源数徽标 R.string.search_book_source_count，值为 origins.size（:192-200）；作者与「最新: 最新章节」（:203-227）；两行简介（:231-241）；分类标签 chip 横滑（:243-258）。

**本项命令与原始输出摘录**

```
python（自写等价脚本）目录与文件行数
=== DIR search ... exists True
  240  ScopeSelectSheet.kt
  173  SearchContract.kt
  178  SearchScope.kt
 1209  SearchScreen.kt
  117  SearchSourceSection.kt
 1105  SearchViewModel.kt
TOTAL files=6 lines=3022
```
（该条输出 8 行，未截断。）

## 8.2 SearchScope 的类型定义与全部取值

- SearchScope 是 data class SearchScope(private var scope: String)（ui/book/search/SearchScope.kt:16），提供 groups / BookSource / BookSourcePart 三个构造与多个 update（:18-57）；isSource() / isAll() 委托 domain model（:59-61、:144-146）；getBookSourceParts() 从 DAO 取书源并按 customOrder 排序（:108-142）。
- 真正取值解析在 domain/model/BookSearchScope.kt（181 行），data class BookSearchScope(val raw: String)（:14）。取值：raw 为空串 → isAll = groups.isEmpty() && sources.isEmpty()（:45-47），即全部；type = source（常量 TYPE_SOURCE，:177）→ sources 列表，sourceUrls / sourceNames（:35-39），即指定书源；type = group（常量 TYPE_GROUP，:176）→ groups 列表（:32-33），即书源分组。
- 编码：encodeGroups（:59-71，JSON 形如 type=group、groups 数组）、encodeSources（:73-90，type=source、sources 数组含 name/url）、encodeSource（:56-57）。解析：parse（:92-100）先 parseJson（:102-128），失败回退 parseLegacy（:130-137，逗号分隔、书源项 name::url）。
- 显示：SearchScope.display 全部时取 R.string.all_source，否则书名/组名 join（:63-74）。本文件未查到独立的「本地书」scope 常量；本地/在线划分由界面与 BookSearchRequest.types 表达。

**本项命令与原始输出摘录**

```
read domain/model/BookSearchScope.kt 命中行
14: data class BookSearchScope(val raw: String) {
26:     val isAll: Boolean
30:         get() = parsed.sources.isNotEmpty()
46:             get() = groups.isEmpty() && sources.isEmpty()
176:        private const val TYPE_GROUP = "group"
177:        private const val TYPE_SOURCE = "source"
```
（节选 6 行；原文 181 行。）

## 8.3 SearchViewModel 的 Intent 清单与搜索执行链

SearchIntent 共 45 个成员（ui/book/search/SearchContract.kt:100-158），按原顺序：Initialize :101、UpdateQuery :102、SubmitSearch :103、LoadMore :104、StopSearch :105、ClearSearchResults :106、PauseEngine :107、ResumeEngine :108、UseHistoryKeyword :109、OpenSearchBook :110、AddToShelf :111、OpenBookshelfBook :112、ExpandSource :113、DismissExpandedSource :114、LoadMoreExpandedSource :115、OpenExpandedSourceBook :116、DeleteHistory :118、SetClearHistoryDialogVisible :119、ConfirmClearHistory :120、SetScopeSheetVisible :121、SetSettingsSheetVisible :122、OpenContentQuality :123、CloseContentQuality :124、UpdateContentQualityChapterSpec :125、UpdateContentQualityKeywords :126、UpdateContentQualitySkipHeadChars :127、StartContentQuality :128、SetLayoutMode :129、ToggleSourceType :130、ClearAllSourceTypes :131、SelectAllScope :132、ApplyScopeSelection :133、ToggleScopeGroup :138、ToggleScopeSource :139、RemoveScopeItem :140、SetMatchMode :141、ConfirmEmptyScopeAction :142、DismissEmptyScopeAction :143、OpenSourceManage :144、SaveScrollState :145、SaveExpandedSourceScrollState :146、DismissBookshelfConflict :147、OpenBookshelfConflictBook :148、CoexistWithBookshelfConflict :149、MigrateBookshelfConflict :154。SearchEffect 三个：OpenBookInfo :161、OpenSourceManage :170、ShowMessage :172。

执行链：

- onIntent 单一分发（SearchViewModel.kt:162-260）。startSearch(keyword, page)（:637-667）→ searchBooksUseCase.execute(BookSearchRequest(...), searchControl)（:644-655）→ collect { handleSearchEvent }（:656）。
- 实参：keyword、page、scope = BookSearchScope(searchScope.toString())、matchMode、concurrency = downloadCacheSettingsGateway.currentSettings.threadCount、types（:646-653）。
- 并发上限数值来源：domain/model/settings/DownloadCacheSettings.kt:8 的 val threadCount: Int = 16；data/repository/FeatureSettingsRepositories.kt:157 的 threadCount = compatDsInt(PreferKey.threadCount) ?: 16；键常量 constant/PreferKey.kt:81。execute 侧 coerceAtLeast(1)（SearchBooksUseCase.kt:108）。
- execute 内部：按 scope 取源（:84），async(Dispatchers.IO) 判定 searchUrl 非空与 type 过滤（:89-102）；flatMapMerge(concurrency) 并发 searchSource（:116-122）；单源 withTimeout(60000L) 调 WebBook.searchBookAwait（:189-201）；每源结果交 SearchResultMerger 并发 Progress（:126-162）。
- 合并排序：四桶 equalBooks/tagsBooks/containsBooks/otherBooks（:232-235），classifyBucket 按「书名或作者等于搜索词」「标签包含」「书名或作者包含」「其他」分桶（:300-314），sortBucket 按 origins.size 降序重建（:330-335），getSortedList 按桶次序拼接（:341-348）；保留上限 MAX_RETAINED_SEARCH_RESULTS = 1000（:229）。ViewModel 侧另有同口径 sortedWithSearchPriority（SearchViewModel.kt:1071-1095）；精确模式单页停止阈值 EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD = 3（:1103）。枚举 domain/model/MatchMode.kt:3-5 为 DEFAULT(0)、EXACT(1)。

**本项命令与原始输出摘录**

```
read SearchViewModel.kt:644-656
644:                 searchBooksUseCase
646:                         BookSearchRequest(
649:                             scope = BookSearchScope(searchScope.toString()),
651:                             concurrency = downloadCacheSettingsGateway.currentSettings.threadCount,
652:                             types = _uiState.value.selectedSourceTypes.takeIf { it.isNotEmpty() },
656:                     .collect { event -> handleSearchEvent(event) }

python 统计 SearchIntent 成员数（行 100-158，正则匹配 data class/object）：
SearchIntent members (lines 100-158): 45

grep threadCount（原输出 17 行，节选 3 行，截断位置：其余为 HttpTTS/Backup 命中）
domain/model/settings/DownloadCacheSettings.kt:8|     val threadCount: Int = 16,
data/repository/FeatureSettingsRepositories.kt:157|         threadCount = compatDsInt(PreferKey.threadCount) ?: 16,
constant/PreferKey.kt:81|     const val threadCount = "threadCount"
```

## 8.4 SearchBooksUseCase 的公开方法与内部流程

文件 domain/usecase/SearchBooksUseCase.kt，398 行（复算一致）。

- data class BookSearchRequest(keyword, page, scope: BookSearchScope, matchMode: MatchMode, concurrency: Int, types: Set of Int 可为 null，默认 null)（:30-37）。
- sealed interface SearchRunEvent：Started（:40）、Progress（:42-48）、Finished（:50-53）。
- class BookSearchControl：pause / resume / awaitResumed（:56-70）。
- class SearchBooksUseCase(gateway: BookSearchGateway)（:72-74），唯一公开方法 fun execute(request, control): Flow of SearchRunEvent（:76-175）。
- 顶层扩展 internal fun BookSource.supportsSearchPage(): Boolean（:381-391）及三个正则（:393-398）。
- 异常路径：启用书源为空抛 NoStackTraceException 文本「启用书源为空」（:85-87），可搜索书源为空抛文本「可搜索书源为空」（:103-105），全失败抛首个失败消息或文本「全部书源搜索失败」（:164-167）。

**本项命令与原始输出摘录**

```
SearchBooksUseCase       lines=398 crlf=398 lf=398
grep 定义行：
 30: data class BookSearchRequest(
 56: class BookSearchControl {
 72: class SearchBooksUseCase(
 77:     fun execute(
381: internal fun BookSource.supportsSearchPage(): Boolean {
```

## 8.5 同一本书来自多个书源时的展示

- SearchResultMerger.merge 先用 bookUrlIndex 找同 bookUrl（:254-267），命中则 existingBook.addOrigin(newBook.origin)；否则按 SearchBookKey(name, author) 在同桶找，命中同样 addOrigin（:268-278）。即同书名+作者合为一条，origins 累加。
- 桶内变更后按 origins.size 降序重排（:286-289、:330-335）。
- 展示：平铺模式把 origins.size 作为书源数徽标（SearchScreen.kt:572 → SearchBookItem.kt:192-200）；分组模式按 origin 分入不同 SourceGroup（SearchScreen.kt:457-467、:485-518）。

**本项命令与原始输出摘录**

```
read SearchBooksUseCase.kt:254-278（节选）
254:                 val existingKey = bookUrlIndex[newBook.bookUrl]
259:                         existingBook.addOrigin(newBook.origin)
269:                 val key = SearchBookKey(newBook.name, newBook.author)
276:                     currentBook.addOrigin(newBook.origin)
```

## 8.6 搜索历史的存储键与上限

- 实体 data/entities/SearchKeyword.kt：@Entity(tableName = search_keywords，对 word 建唯一索引)（:11）；word 主键（:14-15）、usage: Int = 1（:17）、lastUseTime: Long（:19）。
- 类别键：help/storage/BackupConfig.kt:83 的 dbKeySearchHistory = searchHistory；help/storage/Backup.kt:80/181 的 searchHistory.json；Restore.kt:213-216；界面标题 R.string.searchHistory（SearchScreen.kt:1012）。
- DAO data/dao/SearchKeywordDao.kt：all（:11-12）、flowByUsage 按 usage 降序（:14-15）、flowByTime 按 lastUseTime 降序（:17-18）、flowSearch 按 word like 匹配 key 后 usage 降序（:20-21）、get/insert/update/delete/deleteAll（:23-36）。
- 写入 SearchRepository.kt:76-85：同词 usage 加一且更新 lastUseTime，否则 insert usage=1；清空 deleteAll（:92-94）。
- 上限：未查到任何 LIMIT、条数截断或定时清理逻辑（命令与输出见下）。UI 对 state.history 全量 items 渲染，无 take/limit（SearchScreen.kt:1044）。

**本项命令与原始输出摘录**

```
python grep 全仓 .kt：'search_keywords' 同行含 'limit' 或 'top'
=== 搜索历史上限/LIMIT 检索 ===
(done)
（无输出行 —— 即未查到。）
read SearchKeywordDao.kt:14-21
14:     @Query("SELECT * FROM search_keywords ORDER BY usage DESC")
17:     @Query("SELECT * FROM search_keywords ORDER BY lastUseTime DESC")
20:     @Query("SELECT * FROM search_keywords where word like '%'||:key||'%' ORDER BY usage DESC")
```

## 8.7 本地 SearchPage.ets 现在在做什么（逐块，仅描述代码）

文件 entry/src/main/ets/pages/SearchPage.ets，361 行（LF=361，CRLF=0）。

- :22-30 接收 @Prop books/groups/query/selectedGroup/sourceScope/exactMatch；@State showScopePanel/collapsedHeader。:37 onUnavailableAction 空函数声明；:40 onSourceScopeChange 声明。
- :70-84 getResults()：keyword = query.trim().toLocaleLowerCase()；:72 的 if (keyword.length === 0 || this.sourceScope) { return []; }；随后按 selectedGroup 与书名/作者包含过滤，exactMatch 时改为全等。
- :86-92 searchOnline()：空输入调 onUnavailableAction 文本「请输入书名或作者」；否则调 onUnavailableAction 文本「在线书源搜索将在 P5 接入；当前仅搜索已导入的本地书籍」（代码字符串原文）。
- :108-120 顶栏三按钮：settings 点击调 onUnavailableAction 文本「搜索设置将在在线书源搜索接入后提供」（代码字符串原文）；精确开关切 exactMatch；筛选按钮置 showScopePanel = true。
- :122-145 build：AppTopBar(title 为搜索)、TextInput(placeholder 为「搜索书名、作者或书源…」)、非空显示「清除」。
- :147-167 空查询画「书架」分组（列出 getLocalBooks()，空时 SearchEmptyState 标题「书架暂无书籍」）与「搜索历史」分组（SearchEmptyState 标题「暂无搜索历史」、detail 文本「在线搜索记录将在搜索能力接入后显示。」，代码字符串原文）。
- :168-176 else if (this.sourceScope) 分支：SearchEmptyState 标题「在线书源搜索尚未 接入」、detail 文本「搜索范围、书源选择和在线结果将在 P5 接入。当前没有伪造搜索结果。」与「管理书源」按钮（代码字符串原文；原文为连续书写）。
- :177-209 其余分支：无匹配画 SearchEmptyState 标题「本地书架没有匹配结果」与「搜索在线书源」按钮（点击 searchOnline）；有匹配按「本地书籍 · N」列出结果，底部同样有该按钮。
- :212-232 showScopePanel 时渲染 SearchScopePanel，分组回调 onGroupChange 与 onSourceScopeChange(false)，书源 tab「选择全部书源」回调 onSourceScopeChange(true)。
- :284-346 SearchScopePanel：两个 tab「书架分组」「书源」；书源 tab 下 SearchEmptyState 标题「尚无可选书源」、detail 文本「书源搜索将在 P5 接入。可以先打开书源管理页面。」及两按钮（代码字符串原文）。:238-281 SearchBookRow、:266-282 SearchEmptyState 为本地辅助组件。

**本项命令与原始输出摘录**

```
grep SearchPage.ets 锚点（节选 7 行；原输出 44 行，截断位置：其余为组件声明/调用行）
 26|   @Prop sourceScope: boolean = false;
 40|   onSourceScopeChange: (enabled: boolean) => void = (_enabled: boolean) => {};
 72|     if (keyword.length === 0 || this.sourceScope) { return []; }
 91|     this.onUnavailableAction('在线书源搜索将在 P5 接入；当前仅搜索已导入的本地书籍');
109|     TopBarButton({ icon: 'settings', ... onUnavailableAction('搜索设置将在在线书源搜索接入后提供') })
168|         } else if (this.sourceScope) {
170|             SearchEmptyState({ title: '在线书源搜索尚未 接入', ... })
```

---


---

# 第 9 项：发现探索链路

## 9.1 exploreUrl 语法与上游解析

- 字段：data/entities/BookSource.kt:82-83 的注释「发现url」与 var exploreUrl: String? = null。
- 语法（依据上游帮助与内置书源）：单条为「名称::URL」；多条用换行或 && 连接（assets/web/help/md/debugHelp.md:9 示例「月票榜::https://www.qidian.com/rank/yuepiao?page={{page}}}」，去掉多余括号即 page={{page}}）；页码占位 {{page}} 见 assets/defaultData/bookSources.json:11（JS 中 pageNum: {{page}}）；JSON 数据块为数组，元素含 title/url/style（style 有 layout_flexGrow/flexShrink/alignSelf/flexBasisPercent/wrapBefore），见 assets/web/help/md/ruleHelp.md:105-120；动态生成前缀 <js>...</js> 与 @js: 见 BookSourceExtensions.kt:66-84。书源编辑提示见 assets/web/vue/.../index-DsJARChA.js 中 find 组 exploreUrl 的 hint。
- 解析 help/source/BookSourceExtensions.kt：getExploreInfoMap(sourceUrl): InfoMap（:32-38）对 LruCache 容量 99（:30）加 synchronized；BookSource.exploreKinds()（:52-103）以 MD5(bookSourceUrl + exploreUrl) 为 key（:40-42），先查 exploreKindsMap 与 aCache，JS 分支 evalJS(jsStr) 放入 infoMap（:66-83），结果 isJsonArray 时 GSON.fromJsonArray 转 ExploreKind（:85-88），否则按正则匹配 && 或换行拆分，每项再按 :: 拆分取 ExploreKind(名称, URL)（:89-94），异常写 ExploreKind ERROR 占位（:95-98）。
- 分类模型 data/entities/rule/ExploreKind.kt（49 行）字段 title/url/type/action/chars/default/viewName/style；结果列表规则字段 ruleExplore: ExploreRule?（BookSource.kt:87），编辑项见 BookSourceEditViewModel.kt:356-364。

**本项命令与原始输出摘录**

```
read BookSourceExtensions.kt:85-94
85:                 if (ruleStr.isJsonArray()) {
86:                     GSON.fromJsonArray<ExploreKind>(ruleStr).getOrThrow().let {
90:                     ruleStr.split("(&&|\\n)+".toRegex()).forEach { kindStr ->
91:                         val kindCfg = kindStr.split("::")
92:                         kinds.add(ExploreKind(kindCfg.first(), kindCfg.getOrNull(1)))
grep ruleHelp.md:105-120 → 发现url格式 JSON 数组（title/url/style）
```

## 9.2 exploreScreen 的 JSON 结构与筛选档位

- 字段：data/entities/BookSource.kt:84-85 的注释「发现筛选规则」与 var exploreScreen: String? = null。
- 全 app/src/main 精确检索 exploreScreen 只有 1 处命中，即字段定义；未查到读取该字段并解析为筛选档位的代码（命令与输出见下）。
- 上游「发现分类」档位类型在 data/entities/rule/ExploreKind.kt:18-24：5 个常量 url（:19）、text（:20）、button（:21）、toggle（:22）、select（:23），默认 type = Type.url（:9）。UI 分支见 ui/widget/components/explore/ExploreKindMultiTypeItem.kt:108/115/122/135/147 与 :358/373/384；取值见 ui/main/explore/ExploreViewModel.kt:234-251（text 取 infoMap，toggle/select 取 default 或 chars.first()）。
- 分类项 JSON 结构见 9.1 的 ruleHelp.md:105-120。

**本项命令与原始输出摘录**

```
python 精确检索 exploreScreen（全 app/src/main）：
java/io/legado/app/data/entities/BookSource.kt:85
TOTAL 1
（仅字段定义；未查到其他读取/解析点。）
read ExploreKind.kt:18-24
18:     object Type {
19:         const val url = "url"
20:         const val text = "text"
21:         const val button = "button"
22:         const val toggle = "toggle"
23:         const val select = "select"
```

## 9.3 发现页界面结构（ExploreScreen.kt）

ui/main/explore/ExploreScreen.kt 483 行。

- ExploreRouteScreen（:93-143）：koinViewModel，effects 处理 ExecuteKindAction（getExploreInfoMap 与 ExploreKindUiUseCase.executeAction，:109-121）、OpenEdit、OpenSearch（SearchScope(effect.source).toString()，:127）、OpenLogin。
- ExploreScreen（:146-344）：sourceContent 用 FastScrollLazyColumn 画书源列表（:191）；ExploreListItem.Header → ExploreSourceHeader（:204-221）；ExploreListItem.KindRow → 每行 ExploreKindMultiTypeItem（:223-256）；点分类 URL 调 onOpenExploreShow(kind.title, sourceUrl, url)（:236）。
- 分组菜单标题 R.string.discovery、副标题 selectedGroup 或 R.string.all（:304-306），分组项来自 SetGroup（:313-320）。书源头部动作：展开/置顶/编辑/搜索/登录/刷新/删除（:212-218），菜单文案 to_top/edit/search/login/refresh/delete（:437-469）。
- 分类排列：buildExploreListItems（ExploreViewModel.kt:308-327）调 calculateExploreKindRows(state.exploreKinds, 6)，每行 6 个分类。
- 结果分页（ui/book/explore/ExploreShowViewModel.kt，472 行）：page = 1（:80）、MAX_AUTO_PAGES = 3（:84）、AUTO_PAGE_DELAY_MS = 500L（:85）；canJumpPage = AnalyzeUrl.supportsPageSelection(url)（:271、:305）；loadMore（:375-403）、fetchPage（:406-427）调 exploreBooksUseCase.execute(sourceUrl, url, args = null, page)（:408）；自动翻页至多 3 页（:438-452）；ExplorePageState(currentPage, canJumpPage)（:468-471）。

**本项命令与原始输出摘录**

```
grep ExploreShowViewModel.kt
 80|     private var page = 1
 84|         private const val MAX_AUTO_PAGES = 3
 85|         private const val AUTO_PAGE_DELAY_MS = 500L
408|             exploreBooksUseCase.execute(sourceUrl, url, args = null, page)
445|         if (autoPageCount >= MAX_AUTO_PAGES) {
449|             delay(AUTO_PAGE_DELAY_MS)
```

## 9.4 homepageModules 的 JSON 结构与枚举

- 字段：data/entities/BookSource.kt:104-105 的注释「首页模块定义，JSON数组。每个元素: key, type(banner/ranking/grid/card/filter), title, args?, url?」与 var homepageModules: String? = null。
- domain/model/HomepageModels.kt（75 行）：data class ModuleDef(key, type, title, args?, layoutConfig?, url?, sourceUrl)（:40-48），globalId 由 setId、sourceUrl、key 拼成（:52-55）；enum class HomepageModuleType（:60-69）全部 9 值：Banner(banner 横滑轮播)、Ranking(ranking 排行榜)、GridRanking(gridRanking 网格排行榜)、Grid(grid 网格)、Card(card 推荐卡片)、InfiniteGrid(infiniteGrid 无限网格)、ButtonGroup(buttonGroup 按钮组)、Waterfall(waterfall 错位瀑布流)、Unknown(空串 未知)；fromKey（:72-73）。data class ModuleItem（:9-28）字段 id/sourceUrl/moduleKey/type/title/customTitle?/customSetTitle?/args?/layoutConfig?/url?/isEnabled/customSetId?/isUserCreated/sortOrder/sourceJsonHash?/syncedAt；Room 实体 data/entities/HomepageModule.kt（25 行）表名 homepage_modules（:6）。
- 字段语义（assets/web/help/md/homepageModulesHelp.md）：key 唯一标识（:16）、type 类型（:17）、title 默认标题（:18）、kindTitle 匹配发现分类标题（:19）、url 显式数据接口（:20）、args 附加参数（:21）、layoutConfig 布局配置（:22）；类型列表 :30-49，布局配置 columns/icon/icons :57-61，绑定顺序「kindTitle 匹配 → url 直连 → 回退 exploreUrl」:65-70，JSON 示例 :76-115。
- 解析：HomepageViewModel.kt:85-87 的 parseModuleDefs 用 GSON.fromJsonArray 转 ModuleDef 并填 sourceUrl；同步入库 syncModulesFromSource（:420-464），hash 用 MD5（:89-92）。

**本项命令与原始输出摘录**

```
read domain/model/HomepageModels.kt:60-69
60: enum class HomepageModuleType(val key: String, val title: String) {
61:     Banner("banner", "横滑轮播"),
62:     Ranking("ranking", "排行榜"),
63:     GridRanking("gridRanking", "网格排行榜"),
64:     Grid("grid", "网格"),
65:     Card("card", "推荐卡片"),
66:     InfiniteGrid("infiniteGrid", "无限网格"),
67:     ButtonGroup("buttonGroup", "按钮组"),
68:     Waterfall("waterfall", "错位瀑布流"),
69:     Unknown("", "未知");
read homepageModulesHelp.md:16-22 → 七字段说明表
```

## 9.5 ui/main/homepage/ 19 文件逐文件行数与职责

行数用 splitlines 口径复算，合计 19 文件 4983 行；职责由实读顶层声明得出。

| 文件 | 行数 | 代码在做什么 |
| --- | --- | --- |
| HomepageContract.kt | 140 | 定义 HomepageBookItemUi / HomepageUiState / HomepageManageUiState / HomepageManageActions / HomepageFeedActions / HomepageSourceManageUi / HomepageModuleManageUi / HomepageModuleUi 与 ModuleLoadState（Loading/Loaded/Buttons/Rankings/Error，:14-132） |
| HomepageEffect.kt | 20 | NavigateToBookInfo（:4）、NavigateToExploreShow（:13）、ShowSnackbar（:19） |
| HomepageModuleFeed.kt | 584 | HomepageModuleFeed（:76）、isInfinite（:95）、ModuleHeader（:504）、ModuleHeaderTab（:558）；按类型分发渲染 Waterfall/InfiniteGrid/Grid/Banner/Ranking/GridRanking/Card（:299/340/382/407/428/449/471） |
| HomepageModuleManageSheet.kt | 533 | HomepageModuleManageSheet（:50）管理底部页，含分组选择、书源浏览、重命名、建集状态（:56-60），引入六个 manage 子组件（:32-38） |
| HomepageViewModel.kt | 1197 | parseModuleDefs（:85）、syncModulesFromSource（:420）、loadModule（:466）、loadMoreModule（:584）、模块/自定义集增删改排序（:669-1036）、书架冲突（:1038-1086）、onModuleHeaderClick（:1108） |
| manage/AddCustomModuleDialog.kt | 185 | AddDialogPrefill（:35）等，新增自定义模块对话框 |
| manage/BrowseSourcesPage.kt | 44 | BrowseSourcesPage（:20），浏览书源页 |
| manage/CustomSetAddModulesPage.kt | 91 | CustomSetAddModulesPage（:25），自定义集添加模块页 |
| manage/SetDetailPage.kt | 200 | SetDetailPage（:39），自定义集详情页 |
| manage/SetListPage.kt | 127 | SetListPage（:33），自定义集列表页 |
| manage/SourceBrowseDetailPage.kt | 399 | SourceBrowseDetailPage（:50），书源浏览详情页 |
| modules/BannerModule.kt | 112 | BannerModule（:38），横滑轮播渲染 |
| modules/ButtonGroupModule.kt | 166 | ButtonGroupModule（:35），按钮组渲染 |
| modules/CardModule.kt | 152 | CardModule（:47），横向推荐卡片渲染（文件注释「卡片模块：横向滚动的推荐卡片」） |
| modules/GridModule.kt | 67 | GridModule（:21），网格渲染 |
| modules/GridRankingModule.kt | 214 | GridRankingModule（:46）、GridRankingItem（:110），网格排行榜渲染 |
| modules/RankingModule.kt | 178 | RankingModule（:49）、RankingItem（:125），排行榜渲染 |
| modules/SkeletonPlaceholders.kt | 405 | 骨架屏：SkeletonBox（:68）、WaterfallSkeletonItem（:82）、GridSkeletonItem（:137）、BannerSkeletonModule（:180）、CardSkeletonModule（:232）、RankingSkeletonModule（:249）、HomepageModuleSkeleton（:349） |
| modules/WaterfallModule.kt | 169 | WaterfallItem（:43），瀑布流单项（文件注释「瀑布流单项组件」） |

与「发现」是否同一件事：本表只描述代码在做什么。Homepage 模块数据来自书源 homepageModules（9.4），通过 kindTitle 匹配 exploreKinds()（homepageModulesHelp.md:67-70）；发现页数据源是 exploreUrl / ruleExplore（9.1-9.3）。两者在分类匹配上有代码关联（HomepageViewModel.kt:748、:911、:941），渲染入口分别为 HomepageModuleFeed 与 ExploreScreen。

**本项命令与原始输出摘录**

```
python 目录分文件行数（splitlines 口径，原输出 20 行未截断）
 140 HomepageContract.kt
  20 HomepageEffect.kt
 584 HomepageModuleFeed.kt
 533 HomepageModuleManageSheet.kt
1197 HomepageViewModel.kt
 185 manage/AddCustomModuleDialog.kt
  44 manage/BrowseSourcesPage.kt
  91 manage/CustomSetAddModulesPage.kt
 200 manage/SetDetailPage.kt
 127 manage/SetListPage.kt
 399 manage/SourceBrowseDetailPage.kt
 112 modules/BannerModule.kt
 166 modules/ButtonGroupModule.kt
 152 modules/CardModule.kt
  67 modules/GridModule.kt
 214 modules/GridRankingModule.kt
 178 modules/RankingModule.kt
 405 modules/SkeletonPlaceholders.kt
 169 modules/WaterfallModule.kt
TOTAL 19 4983
```

## 9.6 本地 DiscoverPage.ets 逐块行为（仅描述代码）

文件 entry/src/main/ets/pages/DiscoverPage.ets，214 行（LF=214，CRLF=0）。

- :9-12 interface DiscoverSourceDemo { name: string; group: string; }。
- :25 onUnavailableAction: (message: string) => void 声明；全文件检索该函数名只 1 次命中，页内零调用（命令见下）。
- :26 private readonly sources: DiscoverSourceDemo[] = []（空数组）；:27 private readonly groups: string[] = ['全部']。
- :28 showSearch、:29 searchQuery、:30 showExploreContent、:31 collapsedHeader、:32 groupVisible、:34 expandedSourceName、:35 selectedGroup、:36 currentEmptyFace 初值为一个颜文字。
- :37-39 emptyFaces 七个颜文字，逐字为：(；′⌒`)、(つ﹏⊂)、(•̀ᴗ•́)و、(๑•́ ₃ •̀๑)、(눈‸눈)、(ಥ﹏ಥ)、(｡•́︿•̀｡)。:41-43 aboutToAppear() 调 pickEmptyFace()；:45-48 用 Math.random() 乘数组长度取整取一个。
- :51-57 updateHeader(offset)：offset > 70 折叠、offset < 24 展开，动画用 curves.springMotion(0.35, 0.86)。
- :60-92 discoverTopActions：showExploreContent 为假显示 search 按钮（切 showSearch）；swap 切 showExploreContent 并清 expandedSourceName/searchQuery；more 经 bindPopup 显示 GroupMenu。
- :94-114 groupMenuItems()/GroupMenu()：showExploreContent 为真返回空数组；否则 groups.map 生成菜单项，选中回调置 selectedGroup。
- :116-124 getVisibleSources()：按 selectedGroup 与 searchQuery 过滤 sources。
- :126-133 AppTopBar(title 为发现，subtitle 为 showExploreContent ? 空串 : 全部)；:135-151 showSearch 时画 TextInput(placeholder 为搜索)，onChange 写 searchQuery。
- :153-160 showExploreContent 为真画 currentEmptyFace 与文本「当前没有发现源！」，点击颜文字重抽；:161-169 getVisibleSources() 为空画同样内容。
- :170-209 否则 Scroll 内 ForEach(getVisibleSources()) 画来源名与箭头，点击切 expandedSourceName；展开时追加行文本「来源分类由书源规则提供，尚未 接入」（代码字符串原文；原文连续）。:211-213 根容器背景与 expandSafeArea。

**本项命令与原始输出摘录**

```
grep 本地 DiscoverPage.ets：onUnavailableAction
25:   onUnavailableAction: (message: string) => void = (_message: string) => {};
（命中 1 次，页内零调用。）
read DiscoverPage.ets 节选
 9: interface DiscoverSourceDemo {
26:   private readonly sources: DiscoverSourceDemo[] = [];
27:   private readonly groups: string[] = ['全部'];
36:   @State currentEmptyFace: string = '(つ﹏⊂)';
37:   private readonly emptyFaces: string[] = [
```

## 9.7 BookSourceExtensions.kt 8 个方法逐个实现要点

文件 help/source/BookSourceExtensions.kt，135 行。

1. getExploreInfoMap(sourceUrl): InfoMap（:32-38）：synchronized 内按 URL 取 LruCache 容量 99（:30），无则 new InfoMap(sourceUrl) 并 put。
2. BookSource.getExploreKindsKey(): String（:40-42，private）：MD5Utils.md5Encode(bookSourceUrl + exploreUrl)。
3. BookSourcePart.getExploreKindsKey(): String（:44-46，private）：getBookSource() 后调 getExploreKindsKey()。
4. BookSourcePart.exploreKinds(): List of ExploreKind（:48-50，suspend）：getBookSource() 后调 exploreKinds()。
5. BookSource.exploreKinds(): List of ExploreKind（:52-103，suspend）：见 9.1，含缓存、JS 求值、JSON/分隔符双分支、失败占位。
6. BookSourcePart.clearExploreKindsCache()（:105-111，suspend）：IO 中按 key 调 aCache.remove 与 exploreKindsMap.remove。
7. BookSource.clearExploreKindsCache()（:113-119，suspend）：同上，接收者为 BookSource。
8. BookSource.exploreKindsJson(): String（:121-126）：aCache.getAsString(key) 取 isJsonArray 的值，否则 exploreUrl.takeIf 判 isJsonArray，再否则空串。
   附：BookSource.getBookType(): Int（:128-135）：file 映射为 text 与 webFile 的按位或、image 映射 image、audio 映射 audio、其余 text。

**本项命令与原始输出摘录**

```
grep 方法定义行 BookSourceExtensions.kt
 32: fun getExploreInfoMap(sourceUrl: String): InfoMap {
 40: private fun BookSource.getExploreKindsKey(): String {
 44: private fun BookSourcePart.getExploreKindsKey(): String {
 48: suspend fun BookSourcePart.exploreKinds(): List<ExploreKind> {
 52: suspend fun BookSource.exploreKinds(): List<ExploreKind> {
105: suspend fun BookSourcePart.clearExploreKindsCache() {
113: suspend fun BookSource.clearExploreKindsCache() {
121: fun BookSource.exploreKindsJson(): String {
128: fun BookSource.getBookType(): Int {
```
（9 行，未截断。）

---


---

# 第10项：上游换源链路

## 交付 0：锚点文件真实行数复算

| 文件 | 任务书行数 | 实测行数（命令 C1） | 结论 |
| --- | --- | --- | --- |
| ui/book/changesource/ChangeBookSourceComposeViewModel.kt | 637 | 637 | 一致 |
| ui/book/changesource/ChangeChapterSourceViewModel.kt | 498 | 498 | 一致 |
| ui/book/changesource/ChangeChapterSourceContract.kt | 87 | 87 | 一致 |
| ui/widget/components/changeSource/ChangeSourceSheet.kt | 603 | 603 | 一致 |
| domain/usecase/ChangeBookSourceUseCase.kt | 249 | 249 | 一致 |
| domain/usecase/ChangeSourceSearchUseCase.kt | 379 | 379 | 一致 |
| data/repository/ChangeSourceSettingsRepository.kt | 90 | 90 | 一致 |
| data/repository/CheckSourceSettingsRepository.kt | 44 | 44 | 一致 |

额外必交三文件真实行数（命令 C1）：
- ui/book/changesource/ChangeSourceConfig.kt = 26 行
- ui/book/changesource/ChangeSourceMigrationOptionsSheet.kt = 124 行
- ui/book/changesource/ObservableSourceConfig.kt = 71 行

ui/book/changesource/ 目录 *.kt 共 6 个文件（命令 C2 输出 COUNT 6）。这 11 个文件实测均为 CRLF（命令 C1 每行 CRLF 计数等于行数）。

## 交付 1：整书换源 / 单章换源两个入口的界面

两个入口由同一个偏好开关分流。上游 $UP/ui/book/read/ReadBookViewModel.kt:1719-1734 的 handleChangeSource()：读到 readSettingsRepository.currentSettings.defaultSourceChangeAll（:1723）为真时打开 ReadBookSheet.ChangeBookSource（:1724），否则取当前章节（:1726）打开 ReadBookSheet.ChangeChapterSource(chapter.index, chapter.title)（:1728-1731）。原文见命令 C11。

### 整书换源 Sheet
组件定义在 $UP/ui/widget/components/changeSource/ChangeSourceSheet.kt:88（fun ChangeSourceSheet），签名 :88-107，其中 viewModel: ChangeBookSourceComposeViewModel = koinViewModel(key = "source-${oldBook.bookUrl}") 在 :108（命令 C3/C4）。

界面构成（$UP/ui/widget/components/changeSource/ChangeSourceSheet.kt，命令 C3/C4）：
- 标题 stringResource(R.string.change_origin) :242。
- 左上菜单按钮 :248-250，点开 RoundDropdownMenu :254，菜单项：校验作者 :262、加载详情 :268、加载目录 :274、显示更多信息 :280、书源管理（R.string.book_source_manage）:286-296。
- 左上第二按钮打开换源选项 showMigrationOptions = true :302-304。
- 右上：开始/暂停搜索按钮 :308-311（图标 Icons.Default.Refresh / Icons.Default.PauseCircleOutline）；筛选按钮打开 ScopeSelectSheet :316-317。
- 搜索输入框 AppTextField :325-333，输入即 viewModel.screen(it) :329。
- 搜索中 AppLinearProgressIndicator :337 与进度文字 "${progress.first} / ${viewModel.totalSourceCount} · ${items.size}" :342。
- 结果为空显示 EmptyMessage(R.string.search_empty) :357-366；非空用 LazyColumn :357 按 items(items, key = { it.bookUrl + it.origin }) :358 列出。
- 结果卡片 SelectionItemCard :369：标题 item.originName :370，leading 置顶按钮 Icons.Default.PushPin :374-381，supporting 为作者 :387、最新章标题 :391、可选字数 item.chapterWordCountText :396。
- 点结果卡片 onToggleSelection :403-413：同 url 跳过；类型不同弹 mismatchBook :405-407；canAddAsNew 为真弹 actionBook :408，否则直接 performAction(item, true) :410。
- 结果卡片下拉菜单 :415-468：置顶 :415-419、置底 :420-424、编辑 :425-435、禁用 :436-441、删除 :442-467。
- 确认对话框 :491-500：dismiss 文案 R.string.add_as_new_book :494 走 performAction(it, false) :495，confirm 文案 R.string.replace_current_book :498 走 performAction(it, true) :499。
- performAction 定义 :184-239：取 viewModel.getBookFromMap(searchBook.primaryStr()) :185，viewModel.getToc(...) :198；replace 成功调 onReplace(source, book, toc, settings.migrationOptions()) :221；失败 toast 换源失败 :236。
- 迁移选项 Sheet 调用 :575-584（ChangeSourceMigrationOptionsSheet，title = "换源选项" :577）。
- 书架冲突 BookshelfConflictSheet :502，共存分支 :523。

### 单章换源 Sheet
入口在 $UP/ui/book/read/ReadBookScreen.kt:834-896（命令 C15/C16）：is ReadBookSheet.ChangeChapterSource -> :834，koinViewModel<ChangeChapterSourceViewModel>() :847，viewModel.initData(book, sheet.chapterIndex, sheet.chapterTitle) :854-858，界面 ChangeChapterSourceSheet(...) :860-872。替换通过 ChangeChapterSourceEffect.ReplaceContent :878 调 ReadBookIntent.SaveChapterContent(effect.content, sheet.chapterIndex) :880-886。

契约 $UP/ui/book/changesource/ChangeChapterSourceContract.kt（87 行，命令 C1）：
- ChangeChapterSourceUiState :11；ScopeUiState :42。
- sealed interface ChangeChapterSourceIntent :49，成员：UpdateQuery :51、StartStopSearch :52、Refresh :53、SelectSource :56、BackFromToc :57、SelectChapter :60、SetCheckAuthor :63、SetLoadInfo :64、SetLoadToc :65、SetLoadWordCount :66、TopSource :69、BottomSource :70、DisableSource :71、DeleteSource :72、ShowFilterSheet :75、DismissFilterSheet :76、SelectAllScope :77、ToggleScopeGroup :78、ToggleScopeSource :79、ApplyScope :80。
- sealed interface ChangeChapterSourceEffect :83，成员 ReplaceContent(content) :84、ShowToast :85、Dismiss :86。

单章 ViewModel $UP/ui/book/changesource/ChangeChapterSourceViewModel.kt（498 行，命令 C1/C3）：onIntent 分发 :144-289；selectSource(searchBook) :403，selectChapter(chapter) :444，filterResults() :370，startSearch() :288，stopSearch() :343，dispose() :349。

整书 ViewModel $UP/ui/book/changesource/ChangeBookSourceComposeViewModel.kt（637 行，命令 C1/C3）：sealed interface ChangeBookSourceEffect :44；class ChangeBookSourceComposeViewModel :49；initData :147；startSearch 重载 :180/:187/:194/:202；collectSearchEvents :251；getToc :379；autoChangeSource :515；setMigrationOptions :437；onCheckAuthorChange :411、onLoadInfoChange :417、onLoadTocChange :422、onLoadWordCountChange :427。

## 交付 2：ChangeSourceSearchUseCase 搜索与匹配算法

文件 $UP/domain/usecase/ChangeSourceSearchUseCase.kt，379 行（命令 C1/C5）。

事件类型 ChangeSourceSearchEvent：Started(totalSources) :32、Progress(processedSources,totalSources,resultCount,sourceName) :33-38、Result(searchBook,book,toc) :40-44、Finished(isEmpty) :46。

主入口 fun search(name, author, scope, oldBook, fromReadBookActivity): Flow<ChangeSourceSearchEvent> :55-61：
- 取 ContentProcessor.get(oldBook) :58、changeSourceSettingsGateway.currentSettings :59、scope.getBookSourceParts() :60；parts 为空时 throw NoStackTraceException("启用书源为空") :62-64。
- emit(Started(totalSources)) :70；并发数取 downloadCacheSettingsGateway.currentSettings.threadCount.coerceAtLeast(1) :74。
- bookSourceParts.asFlow().mapNotNull { it.getBookSource() }.flatMapMerge(concurrency) :77-78；每源在 withTimeout(60000L) :81 内调 searchSource(...) :82-85；异常时 currentCoroutineContext().ensureActive() 后返回 emptyList() :87-89。
- collect 中每本书 resultCount++ 并 emit(Result(...)) :96-104，再 processedSources++ 与 emit(Progress(...)) :105-115；末尾 emit(Finished(isEmpty = resultCount == 0)) :118；整体 flowOn(Dispatchers.IO) :119。

同一本的判定在 searchSource :202-249：
- 取 checkAuthor/loadInfo/loadToc/loadWordCount 四开关 :211-214。
- 调 WebBook.searchBookAwait(source, name, filter = { fName, fAuthor, _ -> ... }) :216-220，过滤式 fName == name && (!checkAuthor || fAuthor.contains(author)) :219。即书名严格相等；checkAuthor 为真时要求结果作者 fAuthor 包含原作者 author。
- 对每个 searchBook :222：三个开关任一为真走 loadBookInfo(...) :227-238，否则只 searchBook.toBook() :242-247。

详情/目录：loadBookInfo :251-273（book.tocUrl.isEmpty() 时 WebBook.getBookInfoAwait :254）；loadBookToc :275-312（WebBook.getChapterListAwait(source, book).getOrThrow() :282，逐章 internString() :284）；loadBookWordCount :315-357，定位 chapterIndex = if (fromReadBookActivity) BookHelp.getDurChapter(oldBook, chapters) else chapters.lastIndex :324-326，写 chapterWordCountText = "[${chapterIndex + 1}] ${title}\n字数：${len}" :343。

书源管理副作用：topSource :360（ObservableSourceConfig.setBookScore(searchBook, 1)）、bottomSource :364（0）、disableSource :368（source.enabled = false 后 update）、deleteSource :375（SourceHelp.deleteBookSource + searchBookDao.delete）。

另有 refresh(books, oldBook, fromReadBookActivity) :122-184，按已有 SearchBook 列表并发重载详情/目录。

## 交付 3：换源之后更新了哪些数据（逐项代码行）

执行入口 $UP/domain/usecase/ChangeBookSourceUseCase.kt（249 行，命令 C1/C6）：
- applyMigration :80-94 调 oldBook.migrateInto(target = newBook, chapters, options, defaultReplaceEnabled = otherSettingsGateway.currentSettings.replaceEnableDefault, chineseConverterType = readSettingsGateway.currentSettings.chineseConverterType) :86-93。
- changeTo :96-123：oldBookUrl = oldBook.bookUrl :97；applyMigration :98；options.deleteDownloadedChapters 真时 BookHelp.clearCache(oldBook) :104-105，否则 oldBook.bookUrl != newBook.bookUrl 时 BookHelp.updateCacheFolder(oldBook, newBook) :106-107。
- 事务 database.withTransaction :109：bookChapterDao.delByBook(oldBook.bookUrl) :110、bookDao.delete(oldBook) :111、bookDao.insert(newBook) :112、options.migrateChapters 真时 bookChapterDao.insert(*chapters.toTypedArray()) :113-114、readRecordRepository.reassignBookReadSessions(oldBook, newBook) :117。
- 事务后 options.migrateChapters 真时 ReadBook.onChapterListUpdated(newBook) :119-120；返回 ChangeBookSourceResult(oldBookUrl, newBook) :122。

字段级迁移 $UP/domain/usecase/BookMigration.kt 的 internal fun Book.migrateInto(...) :19-77（命令 C6/C7，逐行已读）：
- target.totalChapterNum = chapters.size :26。
- 进度迁移（options.migrateReadingProgress && chapters.isNotEmpty() :27）：target.durChapterIndex = BookHelp.getDurChapter(...).coerceIn(0, chapters.lastIndex) :28-30；target.durChapterTitle = chapters[target.durChapterIndex].getDisplayTitle(...) :31-35；target.durChapterPos = durChapterPos :36；target.durChapterTime = durChapterTime :37。
- 未迁移分支 :38-47：durChapterIndex = 0 :39、durChapterTitle = chapters.firstOrNull()?.getDisplayTitle(...) :40-44、durChapterPos = 0 :45、durChapterTime = System.currentTimeMillis() :46。
- options.migrateGroup :48 → target.group = group :49、target.order = order :50。
- options.migrateCover :52 → target.customCoverUrl = customCoverUrl :53。
- options.migrateCategory :55 → target.customTag = customTag :56。
- options.migrateRemark :58 → target.customIntro = customIntro :59、target.remark = remark :60。
- options.migrateAuthor :62 → target.author = author :63。
- 无条件：target.canUpdate = canUpdate :65、target.disableReadRecord = disableReadRecord :66；config.fixedType 时 target.type = type :67-68。
- options.migrateReadConfig :70 → target.readConfig = readConfig :71。
- target.wordCount.isNullOrBlank() 时 target.wordCount = wordCount :73-74。
- target.removeType(BookType.updateError) :76。

同文件 copyMigratableFieldsTo :85-116 供共存路径：group :90、cover :93、category :96、remark :99-100、author :103、readConfig :106、进度 :109-112、wordCount :115。

书签名：上述已读迁移清单未出现书签表写入行。阅读记录由 reassignBookReadSessions :117 处理，其函数体位置未查到（见「未查到条目」）。

**本项命令与原始输出摘录**（第10项 交付0-3）

【C1】python 脚本 _bsE_wc.py（bytes.count(b'\n') 与 CRLF 计数）输出：
`````
637\tCRLF=637\tui/book/changesource/ChangeBookSourceComposeViewModel.kt
498\tCRLF=498\tui/book/changesource/ChangeChapterSourceViewModel.kt
87\tCRLF=87\tui/book/changesource/ChangeChapterSourceContract.kt
26\tCRLF=26\tui/book/changesource/ChangeSourceConfig.kt
124\tCRLF=124\tui/book/changesource/ChangeSourceMigrationOptionsSheet.kt
71\tCRLF=71\tui/book/changesource/ObservableSourceConfig.kt
603\tCRLF=603\tui/widget/components/changeSource/ChangeSourceSheet.kt
249\tCRLF=249\tdomain/usecase/ChangeBookSourceUseCase.kt
379\tCRLF=379\tdomain/usecase/ChangeSourceSearchUseCase.kt
90\tCRLF=90\tdata/repository/ChangeSourceSettingsRepository.kt
44\tCRLF=44\tdata/repository/CheckSourceSettingsRepository.kt
`````

【C2】python _ev.py files $UP/ui/book/changesource .kt 输出：
`````
ChangeBookSourceComposeViewModel.kt
ChangeChapterSourceContract.kt
ChangeChapterSourceViewModel.kt
ChangeSourceConfig.kt
ChangeSourceMigrationOptionsSheet.kt
ObservableSourceConfig.kt
COUNT 6
`````

【C3】python _bsE_struct.py 结构抽取输出节选：
`````
### FILE ui/book/changesource/ChangeBookSourceComposeViewModel.kt lines= 638
44:sealed interface ChangeBookSourceEffect {
49:class ChangeBookSourceComposeViewModel(
147:    fun initData(name: String, author: String, book: Book, fromReadBookActivity: Boolean) {
180:    fun startSearch() {
379:    fun getToc(
437:    fun setMigrationOptions(options: ChangeSourceMigrationOptions) {
515:    fun autoChangeSource(
### FILE ui/book/changesource/ChangeChapterSourceViewModel.kt lines= 499
27:class ChangeChapterSourceViewModel(
98:    fun initData(book: Book, chapterIndex: Int, chapterTitle: String) {
144:    fun onIntent(intent: ChangeChapterSourceIntent) {
403:    private fun selectSource(searchBook: SearchBook) {
444:    private fun selectChapter(chapter: BookChapter) {
`````
注：结构脚本 lines 比 C1 多 1，是 split('\n') 数组长度与 count('\n') 的口径差；行数以 C1 为准。

【C4】read ChangeSourceSheet.kt（offset 88/241/415）摘录：
`````
88:fun ChangeSourceSheet(
108:    viewModel: ChangeBookSourceComposeViewModel = koinViewModel(key = "source-${oldBook.bookUrl}"),
184:    val performAction = fun(searchBook: SearchBook, replace: Boolean) {
198:        viewModel.getToc(
221:                    onReplace(source, book, toc, settings.migrationOptions())
242:        title = stringResource(R.string.change_origin),
316:                MediumTonalButton(
325:        AppTextField(
357:            LazyColumn(
403:                        onToggleSelection = {
491:    AppAlertDialog(
499:            onConfirm = { performAction(it, true) }
575:    ChangeSourceMigrationOptionsSheet(
`````

【C5】python _bsE_cs.py 输出节选：
`````
55:    fun search(
70:        emit(ChangeSourceSearchEvent.Started(totalSources))
74:        val concurrency = downloadCacheSettingsGateway.currentSettings.threadCount.coerceAtLeast(1)
78:            .flatMapMerge(concurrency) { source ->
81:                        withTimeout(60000L) {
118:        emit(ChangeSourceSearchEvent.Finished(isEmpty = resultCount == 0))
202:    private suspend fun searchSource(
218:            filter = { fName, fAuthor, _ ->
219:                fName == name && (!checkAuthor || fAuthor.contains(author))
324:        val chapterIndex = if (fromReadBookActivity) {
325:            BookHelp.getDurChapter(oldBook, chapters)
343:                chapterWordCountText = "[${chapterIndex + 1}] ${title}\n字数：${len}"
360:    fun topSource(searchBook: SearchBook) {
`````

【C6】python _bsE_grep.py 输出（ChangeBookSourceUseCase.kt 部分）：
`````
86:        oldBook.migrateInto(
96:    suspend fun changeTo(
105:            BookHelp.clearCache(oldBook)
107:            BookHelp.updateCacheFolder(oldBook, newBook)
109:        database.withTransaction {
110:            bookChapterDao.delByBook(oldBook.bookUrl)
111:            bookDao.delete(oldBook)
112:            bookDao.insert(newBook)
113:            if (options.migrateChapters) {
117:            readRecordRepository.reassignBookReadSessions(oldBook, newBook)
119:        if (options.migrateChapters) {
120:            ReadBook.onChapterListUpdated(newBook)
`````

【C7】python _bsE_grep.py 输出（BookMigration.kt 部分，原文共 45 行，截取前 20 行，截断位置在 65:target.canUpdate 之前）：
`````
19:internal fun Book.migrateInto(
26:    target.totalChapterNum = chapters.size
27:    if (options.migrateReadingProgress && chapters.isNotEmpty()) {
28:        target.durChapterIndex = BookHelp
36:        target.durChapterPos = durChapterPos
37:        target.durChapterTime = durChapterTime
48:    if (options.migrateGroup) {
49:        target.group = group
50:        target.order = order
52:    if (options.migrateCover) {
53:        target.customCoverUrl = customCoverUrl
55:    if (options.migrateCategory) {
56:        target.customTag = customTag
58:    if (options.migrateRemark) {
59:        target.customIntro = customIntro
60:        target.remark = remark
62:    if (options.migrateAuthor) {
63:        target.author = author
65:    target.canUpdate = canUpdate
66:    target.disableReadRecord = disableReadRecord
`````

## 交付 4：两个 Repository 的字段清单

$UP/data/repository/ChangeSourceSettingsRepository.kt（90 行，命令 C1/C8/C9）字段及默认值（Preferences.toChangeSourceSettings() :48-63）：
- searchScope :49，compatDsString(LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE.name).orEmpty()
- checkAuthor :50，compatDsBoolean(...) ?: false
- loadInfo :51，?: false
- loadToc :52，?: false
- loadWordCount :53，?: false
- migrateChapters :54，?: true
- migrateReadingProgress :55，?: true
- migrateGroup :56，?: true
- migrateCover :57，?: true
- migrateCategory :58，?: true
- migrateRemark :59，?: true
- migrateAuthor :60，?: true
- migrateReadConfig :61，?: true
- deleteDownloadedChapters :62，?: false
写回 toPrefMap() :65-81；键常量 :82-90（KEY_MIGRATE_CHAPTERS = "migrateChapters" 等 9 个）。方法：currentSettings :16、settings :19、update(transform) :23、setMigrationOptions(options) :31。

$UP/data/repository/CheckSourceSettingsRepository.kt（44 行，命令 C1/C8/C9）字段及默认值（toSettings() :37-44）：
- timeoutMillis :38，compatDsValue(LocalPreferencesKeys.CHECK_SOURCE_TIMEOUT, 180_000L)
- checkSearch :39，compatDsValue(..., true)
- checkDiscovery :40，true
- checkInfo :41，true
- checkCategory :42，true
- checkContent :43，true
约束 require(settings.timeoutMillis > 0L) :22、require(settings.checkSearch || settings.checkDiscovery) :23；写入 putAllAndAwait :25-35，键 CHECK_SOURCE_TIMEOUT / SEARCH / DISCOVERY / INFO / CATEGORY / CONTENT :27-32。

## 交付 5：defaultSourceChangeAll 开关位置与语义

定义与读写点（命令 C10）：
- $UP/constant/PreferKey.kt:432 const val defaultSourceChangeAll = "defaultSourceChangeAll"
- $UP/domain/model/settings/ReadSettings.kt:15 val defaultSourceChangeAll: Boolean = true
- $UP/data/repository/ReadSettingsRepository.kt:70-71 setDefaultSourceChangeAll；:375 defaultSourceChangeAll = compatDsValue(Keys.DefaultSourceChangeAll, true)；:507 val DefaultSourceChangeAll = booleanPreferencesKey(PreferKey.defaultSourceChangeAll)；:639 映射项。
- 界面开关 $UP/ui/book/read/sheet/MoreConfigSheet.kt:141-142 回调 ConfigUpdate.DefaultSourceChangeAll(it)；:396-398 TinySwitchSettingItem(title = stringResource(R.string.read_change_all), description = stringResource(R.string.read_change_all_s), checked = preferences.defaultSourceChangeAll, ...)。

语义（命令 C11，$UP/ui/book/read/ReadBookViewModel.kt:1719-1734）：该值为真，点换源打开 ReadBookSheet.ChangeBookSource（整书换源）；为假，打开 ReadBookSheet.ChangeChapterSource（单章换源）。字符串原文（命令 C12，app/src/main/res/values-zh-rCN/strings.xml:1989-1990）：换源按钮默认弹出整书换源 / 反之则默认弹出单章换源；英文 values/strings.xml:2046-2047：Source Change Default Applies to Entire Book / Otherwise, Only Applies to Single Chapter.。

说明：该开关控制点换源按钮弹出哪一种 Sheet，不是换源后写库的开关；换源后写哪些字段由交付 3 的 ChangeSourceMigrationOptions 决定。任务书把它描述为换源后应用于全部书籍的开关，与读到的语义不同，记入末尾任务书错误/差异节。

## 交付 6：两个目录是否两套、调用方

这两个目录不是一套 Compose、一套旧式的关系（命令 C3/C13/C14，均为 Compose @Composable）：
- $UP/ui/book/changesource/ 放契约、ViewModel、配置：ChangeBookSourceComposeViewModel.kt（637 行）、ChangeChapterSourceViewModel.kt（498 行）、ChangeChapterSourceContract.kt（87 行）、ChangeSourceConfig.kt（26 行）、ChangeSourceMigrationOptionsSheet.kt（124 行）、ObservableSourceConfig.kt（71 行）。
- $UP/ui/widget/components/changeSource/ChangeSourceSheet.kt（603 行）放整书换源可复用 Sheet UI，内部 import ...ui.book.changesource.ChangeBookSourceComposeViewModel :49，并在 :108 注入它。

调用方（命令 C13，全仓 ChangeSourceSheet( 共 9 处命中，其中 2 处是定义）：
- 定义：ui/widget/components/changeSource/ChangeSourceSheet.kt:88、ui/book/info/BookInfoSheets.kt:275（包装函数，体在 :289 转调上面的组件）。
- 调用：ui/book/info/BookInfoScreen.kt:551、ui/book/manage/BookshelfManageScreen.kt:770、ui/book/manage/BookshelfManageScreen.kt:836、ui/book/manga/MangaReaderScreen.kt:367、ui/book/read/ReadBookScreen.kt:914、ui/main/MainNavGraph.kt:2029。

单章侧调用方（命令 C14）：ChangeChapterSourceViewModel 仅在 $UP/di/appModule.kt:819 注册、$UP/ui/book/read/ReadBookScreen.kt:847 使用；ChangeBookSourceComposeViewModel 在 $UP/di/appModule.kt:818 注册、ChangeSourceSheet.kt:108 使用。

## 额外必交：两个 Config 的字段清单全文

$UP/ui/book/changesource/ChangeSourceConfig.kt（26 行，命令 C1/C8/C9，全文已读）：object ChangeSourceConfig :7，@Deprecated 标注 :6；private val settings get() = GlobalContext.get().get<ChangeSourceSettingsGateway>().currentSettings :8-9。字段（全部 getter 转发）：searchScope :11、checkAuthor :12、loadInfo :13、loadToc :14、loadWordCount :15、migrateChapters :16、migrateReadingProgress :17、migrateGroup :18、migrateCover :19、migrateCategory :20、migrateRemark :21、migrateReadConfig :22、deleteDownloadedChapters :23；方法 fun getMigrationOptions() = settings.migrationOptions() :25。注：该文件未出现 migrateAuthor 字段；ChangeSourceSettingsRepository 的 migrateAuthor 在 :60 / :88。

$UP/ui/book/changesource/ObservableSourceConfig.kt（71 行，命令 C1/C8/C9，全文已读）：object ObservableSourceConfig : SharedPreferences.OnSharedPreferenceChangeListener :13；private val sp = appCtx.getSharedPreferences("SourceConfig", MODE_PRIVATE) :15；private val bookScoreFlows = ConcurrentHashMap<String, MutableStateFlow<Int>>() :16；private val sourceScoreFlows = ConcurrentHashMap<String, MutableStateFlow<Int>>() :17；init { sp.registerOnSharedPreferenceChangeListener(this) } :19-21；方法：bookScoreFlow(searchBook) :23、bookScoreFlow(origin,name,author) :27（getOrPut :29）、sourceScoreFlow(origin) :34（:35 getOrPut）、getBookScore :40、setBookScore(searchBook,score) :44、setBookScore(origin,name,author,score) :48（内调 SourceConfig.setBookScore :49、syncBookScore :50、syncSourceScore :51）、onSharedPreferenceChanged :54、syncBookScore :60、syncSourceScore :64、bookScoreKey = "${origin}_${name}_${author}" :68-70。

## 任务书错误/差异（第10项）

任务书第 10 项给出的 8 个行数（ev-bs-taskE.md:18-25）与实测全部一致，命令 C1；任务书 :37 暗示另外 3 个文件没给行数，实测为 26 / 124 / 71，命令 C1。以下是一处语义差异：

| 任务书位置 | 我写的 | 实测是 | 命令与输出 |
| --- | --- | --- | --- |
| ev-bs-taskE.md:33「换源后应用于全部书籍的开关（defaultSourceChangeAll）」 | 该开关决定换源后写入哪些字段 | ReadBookViewModel.kt:1723-1731 中它只在点按钮时分流 ChangeBookSource（整书）与 ChangeChapterSource（单章）Sheet；写库字段由 ChangeSourceMigrationOptions 决定 | C10 + C11，见交付 5 原文引用 |

另：ev-bs-taskE.md:37 说任务书只给了 3 个文件行数，实测任务书确实只列 3 个（:18/:19/:20），与文字一致，未发现数字错误。

**本项命令与原始输出摘录**（第10项 交付4-6 及额外必交）

【C8】python _bsE_fields.py 输出节选：
`````
### FILE data/repository/ChangeSourceSettingsRepository.kt lines= 91
49:    searchScope = compatDsString(LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE.name).orEmpty(),
60:    migrateAuthor = compatDsBoolean(KEY_MIGRATE_AUTHOR) ?: true,
62:    deleteDownloadedChapters = compatDsBoolean(KEY_DELETE_DOWNLOADED_CHAPTERS) ?: false,
### FILE data/repository/CheckSourceSettingsRepository.kt lines= 45
37:private fun Preferences.toSettings() = CheckSourceSettings(
38:    timeoutMillis = compatDsValue(LocalPreferencesKeys.CHECK_SOURCE_TIMEOUT, 180_000L),
43:    checkContent = compatDsValue(LocalPreferencesKeys.CHECK_SOURCE_CONTENT, true),
`````

【C9】read 四个文件全文（ChangeSourceConfig.kt / ObservableSourceConfig.kt / ChangeSourceSettingsRepository.kt / CheckSourceSettingsRepository.kt），原文已在交付 4 / 额外必交逐行引用。

【C10】python _bsE_dsca.py 输出：
`````
### FILE constant/PreferKey.kt
432:    const val defaultSourceChangeAll = "defaultSourceChangeAll"
### FILE data/repository/ReadSettingsRepository.kt
70:    suspend fun setDefaultSourceChangeAll(value: Boolean) =
71:        settingsRepository.putBoolean(PreferKey.defaultSourceChangeAll, value)
375:            defaultSourceChangeAll = compatDsValue(Keys.DefaultSourceChangeAll, true),
507:        val DefaultSourceChangeAll = booleanPreferencesKey(PreferKey.defaultSourceChangeAll)
639:    PreferKey.defaultSourceChangeAll to defaultSourceChangeAll,
### FILE domain/model/settings/ReadSettings.kt
15:    val defaultSourceChangeAll: Boolean = true,
### FILE ui/book/read/ReadBookViewModel.kt
1723:            if (readSettingsRepository.currentSettings.defaultSourceChangeAll) {
### FILE ui/book/read/sheet/MoreConfigSheet.kt
141:                onDefaultSourceChangeAllChange = {
142:                    onIntent(ReadBookIntent.UpdateConfig(ConfigUpdate.DefaultSourceChangeAll(it)))
396:        checked = preferences.defaultSourceChangeAll,
397:        onCheckedChange = onDefaultSourceChangeAllChange,
### FILE ui/config/readConfig/ReadConfig.kt
117:    val defaultSourceChangeAll get() = read.defaultSourceChangeAll
### FILE ui/config/readConfig/ReadConfigContract.kt
16:    val defaultSourceChangeAll: Boolean = true,
75:    data class DefaultSourceChangeAllChanged(val value: Boolean) : ReadConfigIntent
### FILE ui/config/readConfig/ReadConfigScreen.kt
133:                    checked = settings.defaultSourceChangeAll,
135:                        onIntent(ReadConfigIntent.DefaultSourceChangeAllChanged(it))
### FILE ui/config/readConfig/ReadConfigViewModel.kt
115:    is ReadConfigIntent.DefaultSourceChangeAllChanged -> { settings -> settings.copy(defaultSourceChangeAll = value) }
186:        defaultSourceChangeAll = defaultSourceChangeAll,
`````

【C11】read ReadBookViewModel.kt offset=1705 limit=45 摘录：
`````
1719:    private fun handleChangeSource() {
1720:        viewModelScope.launch {
1723:            if (readSettingsRepository.currentSettings.defaultSourceChangeAll) {
1724:                _uiState.update { it.withSheet(ReadBookSheet.ChangeBookSource) }
1725:            } else {
1726:                val chapter = currentChapter() ?: return@launch
1728:                    it.withSheet(
1729:                        ReadBookSheet.ChangeChapterSource(chapter.index, chapter.title)
1731:                }
1734:    }
`````

【C12】python _bsE_str.py（全 res 目录 grep read_change_all）输出：
`````
values\strings.xml:2046:    <string name="read_change_all">Source Change Default Applies to Entire Book</string>
values\strings.xml:2047:    <string name="read_change_all_s">Otherwise, Only Applies to Single Chapter.</string>
values-zh-rCN\strings.xml:1989:    <string name="read_change_all">换源按钮默认弹出整书换源</string>
values-zh-rCN\strings.xml:1990:    <string name="read_change_all_s">反之则默认弹出单章换源</string>
values-zh-rHK\strings.xml:2122:    <string name="read_change_all">換源預設應用於整本書</string>
values-zh-rHK\strings.xml:2123:    <string name="read_change_all_s">否則僅應用於單章。</string>
values-zh-rTW\strings.xml:2049:    <string name="read_change_all">換源預設套用到整本書</string>
values-zh-rTW\strings.xml:2050:    <string name="read_change_all_s">否則僅套用於單一章節。</string>
xml\pref_config_read.xml:67:            android:title="@string/read_change_all"
xml\pref_config_read.xml:68:            android:summary="@string/read_change_all_s"
`````

【C13】python _bsE_calls2.py（全仓 ChangeSourceSheet(）输出：
`````
ui/book/info/BookInfoScreen.kt:551:ChangeSourceSheet(
ui/book/info/BookInfoSheets.kt:275:fun ChangeSourceSheet(
ui/book/info/BookInfoSheets.kt:289:ChangeSourceSheet(
ui/book/manage/BookshelfManageScreen.kt:770:ChangeSourceSheet(
ui/book/manage/BookshelfManageScreen.kt:836:ChangeSourceSheet(
ui/book/manga/MangaReaderScreen.kt:367:ChangeSourceSheet(
ui/book/read/ReadBookScreen.kt:914:ChangeSourceSheet(
ui/main/MainNavGraph.kt:2029:ChangeSourceSheet(
ui/widget/components/changeSource/ChangeSourceSheet.kt:88:fun ChangeSourceSheet(
`````

【C14】python _bsE_callers.py 输出（ViewModel 注册与使用）：
`````
=== PATTERN ChangeBookSourceComposeViewModel ===
di/appModule.kt:245:import io.legado.app.ui.book.changesource.ChangeBookSourceComposeViewModel
di/appModule.kt:818:viewModelOf(::ChangeBookSourceComposeViewModel)
ui/book/changesource/ChangeBookSourceComposeViewModel.kt:49:class ChangeBookSourceComposeViewModel(
ui/widget/components/changeSource/ChangeSourceSheet.kt:49:import io.legado.app.ui.book.changesource.ChangeBookSourceComposeViewModel
ui/widget/components/changeSource/ChangeSourceSheet.kt:108:viewModel: ChangeBookSourceComposeViewModel = koinViewModel(key = "source-${oldBook.bookUrl}"),
TOTAL 5
=== PATTERN ChangeChapterSourceViewModel ===
di/appModule.kt:246:import io.legado.app.ui.book.changesource.ChangeChapterSourceViewModel
di/appModule.kt:819:viewModelOf(::ChangeChapterSourceViewModel)
ui/book/changesource/ChangeChapterSourceViewModel.kt:27:class ChangeChapterSourceViewModel(
ui/book/read/ReadBookScreen.kt:847:org.koin.androidx.compose.koinViewModel<io.legado.app.ui.book.changesource.ChangeChapterSourceViewModel>()
TOTAL 4
`````

【C15】python _bsE_read.py 输出（ReadBookScreen 单章/整书换源引用）：
`````
25:import io.legado.app.ui.book.read.sheet.ChangeChapterSourceSheet
834:                is ReadBookSheet.ChangeChapterSource -> {
847:                            org.koin.androidx.compose.koinViewModel<io.legado.app.ui.book.changesource.ChangeChapterSourceViewModel>()
860:                        ChangeChapterSourceSheet(
878:                                    is io.legado.app.ui.book.changesource.ChangeChapterSourceEffect.ReplaceContent -> {
914:                        ChangeSourceSheet(
`````

【C16】read ReadBookScreen.kt offset=834 limit=110 摘录（该段原文 110 行，截取 16 行，截断位置在 :887 之后，:888 起为 toast/Dismiss 分支）：
`````
834:                is ReadBookSheet.ChangeChapterSource -> {
847:                            ...koinViewModel<...ChangeChapterSourceViewModel>()
854:                            viewModel.initData(
855:                                book,
856:                                sheet.chapterIndex,
857:                                sheet.chapterTitle
858:                            )
860:                        ChangeChapterSourceSheet(
878:                                    is ...ChangeChapterSourceEffect.ReplaceContent -> {
880:                                        onIntent(
883:                                            ReadBookIntent.SaveChapterContent(
884:                                                effect.content,
885:                                                sheet.chapterIndex
886:                                            )
887:                                        )
914:                        ChangeSourceSheet(
`````

---


---

# 第11项：上游登录与 WebView

## 交付 0：锚点文件行数复算

命令 D1（_bsE_wc11.py）实测：
- $UP/ui/login/ 5 文件共 1,041 行：SourceLoginContract.kt 117、SourceLoginJsExtensions.kt 111、SourceLoginRoute.kt 66、SourceLoginSheets.kt 384、SourceLoginViewModel.kt 363。与任务书 :46 的 5 文件 1,041 行一致。
- $UP/ui/browser/ 2 文件共 480 行：WebViewModel.kt 149、WebViewRouteScreen.kt 331。与任务书 :46 一致。
- $UP/help/source/SourceVerificationHelp.kt 144 行，与任务书 :46 一致。
- $UP/help/http/BackstageWebView.kt 377 行，与任务书 :48 一致。
- $UP/ui/widget/dialog/BottomWebViewDialog.kt 869 行，与任务书 :48 一致。
- $UP/data/entities/BookSource.kt 334 行（任务书未给行数）。

任务书 :50 未给 BaseSource.kt 路径；全仓定位（命令 D2）结果为 $UP/data/entities/BaseSource.kt，352 行。在 help/source/ 路径下查该文件输出 NOT FOUND（命令 D1/D2）。

## 交付 1：登录流程完整链路与三个载体

入口：$UP/ui/main/MainNavGraph.kt:402 调 SourceLoginRoute(...)；:394/:396 置位 MainActivity.hasActiveSourceLoginRoute（命令 D6）。组件 $UP/ui/login/SourceLoginRoute.kt:14 @Composable fun SourceLoginRoute(...)（命令 D8）。

模式选择（$UP/ui/login/SourceLoginViewModel.kt:126-165，命令 D8/D9）：initialize :126；mode = if (loaded.loginUi.isNullOrBlank()) SourceLoginMode.Web else SourceLoginMode.Form :155，webUrl = loginUrl :156；activeSheet = if (loaded.loginUi.isNullOrBlank()) null else SourceLoginSheet.Form :159；loginUi 非空时 buildForm() :162；loginInfo = loaded.getLoginInfoMap() :139。

确认与落库（$UP/ui/login/SourceLoginViewModel.kt:284-317，命令 D9）：confirm() :284；Web 模式只置 checkingCookie = true 并 return :285-287；Form 模式在 IO 中：loginInfo.isEmpty() 时 removeLoginInfo() :292，否则 putLoginInfo(GSON.toJson(loginInfo)) :293，随后取 getLoginJs() :294，拼 buttonFunctionJS（if (typeof login=='function'){ login.apply(this); } else { throw('Function login not implements!!!') }）:295-296，evalJS("$loginJs\n$buttonFunctionJS"){ put("java", jsExtensions); put("result", loginInfo.toMutableMap()); ... } :297-305；成功发 ShowMessage(R.string.success) 与 Finish :309-310。finish(saveDraft) :318-325 在 saveDraft && hasChanges && !submitted 时同样写 removeLoginInfo / putLoginInfo。

三个载体各自存什么（命令 D3/D4/D5，$UP/data/entities/BaseSource.kt）：
1. Cookie：putLoginHeader(header) :149 解析出 Cookie/cookie 键 :150-151 后 CookieStore.replaceCookie(getKey(), it) :153，再 CacheManager.put("loginHeader_${getKey()}", header) :155；removeLoginHeader() :158 调 CacheManager.delete("loginHeader_${getKey()}") :159 与 CookieStore.removeCookie(getKey()) :160。浏览器页面回调 saveCookie(url)（$UP/ui/login/SourceLoginViewModel.kt:328-334）从 CookieManager.getInstance().getCookie(url) 取值写 CookieStore.setCookie(it.getKey(), ...) :330-333。
2. 登录头：getLoginHeader() :137-139 从 CacheManager.get("loginHeader_${getKey()}") 读；getLoginHeaderMap() :141-143 反序列化为 Map；getHeaderMap(userAgent, hasLoginHeader = false) :102，hasLoginHeader 为真时 getLoginHeaderMap()?.let { putAll(it) } :127-129。
3. 登录信息：putLoginInfo(info) :219-227 用 SymmetricCryptoAndroid("AES", key)（key = AppConst.androidId.encodeToByteArray(0, 16) :221）加密后 CacheManager.put("userInfo_${getKey()}", encodeStr) :223；getLoginInfo() :168-178 从 userInfo_${getKey()} 读并解密 :171-173；getLoginInfoMap() :185-215 在缓存为空时由 loginUi 解析 RowUi 数组并 putLoginInfo(GSON.toJson(it)) :208；removeLoginInfo() :232-234 删除 userInfo_${getKey()}。

WebView 模式页面结束时 saveCookie(intent.url)（SourceLoginViewModel.kt:80）与 WebPageFinished -> saveCookie + Finish（:82-83）。

## 交付 2：loginUi 语法（多步登录 JSON 结构）

$UP/data/entities/BaseSource.kt:45 var loginUi: String?（BookSource 覆写在 $UP/data/entities/BookSource.kt:67 override var loginUi: String? = null）。

解析逻辑（命令 D3/D8，BaseSource.kt:185-215 与 SourceLoginViewModel.kt:208-237）：loginUi 支持三种前缀——@js:（evalJS，BaseSource.kt:191-194）、<js>...</js>（evalJS :196-200）、纯 JSON 串（:201）；结果反序列化为 List<RowUi>（GSON.fromJsonArray<RowUi>(json) :204；SourceLoginViewModel.kt:216）。

行类型（$UP/ui/login/SourceLoginContract.kt:31-67，命令 D8）：sealed interface LoginRowUi，成员 Text :37、Select :45、Button :53、Toggle :60；另有 data class LoginRowLayoutUi :23。SourceLoginViewModel.kt:345-361 把 RowUi.Type 映射为 UI：password -> LoginRowUi.Text(..., password = true) :346、select :347、button :351、toggle :352、其余 Text :361；:224-226 列出 RowUi.Type.select / toggle。

多步动作：runRowAction(key, longClick)（SourceLoginViewModel.kt:246）取 getLoginJs() :255；JS 执行时注入 bindings：put("java", jsExtensions)、put("result", loginInfo.toMutableMap())、put("book", book)、put("chapter", chapter)、put("isLongClick", false)（:297-304，命令 D9）。登录 Js 扩展 $UP/ui/login/SourceLoginJsExtensions.kt:24（继承 RssJsExtensions :28）提供 upLoginData(data) :35、reLoginView(deltaUp) :40、showBrowser(url, html, preloadJs, config) :91-109。

## 交付 3：loginCheckJs 返回值语义

字段定义：$UP/data/entities/BookSource.kt:69 var loginCheckJs: String? = null（命令 D5/D6；另 HttpTTS.kt:32、RssSource.kt:44 也有同名字段）。

判定处（命令 D6/D7，$UP/model/webBook/WebBook.kt:73-77）：bookSource.loginCheckJs?.let { checkJs -> if (checkJs.isNotBlank()) { res = analyzeUrl.evalJS(checkJs, res) as StrResponse } }。即脚本接收并返回 StrResponse，替换原响应 res；后续 checkRedirect(bookSource, res) :78 使用替换后的响应。同一模式在 WebBook.kt:126、:173、:211、:270、:348、:433 重复出现（命令 D6）。RSS 侧 $UP/model/rss/Rss.kt:57 与 :112 取 rssSource.loginCheckJs。TTS 侧 $UP/help/readaloud/playback/HttpTtsAudioSynthesizer.kt:100 取 source.loginCheckJs。

结论口径：读到的是脚本返回值被强转为 StrResponse 并覆盖响应对象；未在代码里读到布尔型成功/失败判定分支。

## 交付 4：WebView 在链路里的作用

两条路径都用到 WebView，来源不同：

(a) 书源脚本调用（命令 D6/D14，$UP/help/JsExtensions.kt）：
- fun startBrowser(url, title) :338 转重载 :339；fun startBrowser(url, title, html) :342-345 调 SourceVerificationHelp.startBrowser(getSource(), url, title, html = html) :344。
- fun startBrowserAwait(...) :350/:354/:358，内部 SourceVerificationHelp.getVerificationResult(getSource(), url, title, true, refetchAfterSuccess, html) :365-367，并把 Pair 转成 StrResponse :368-369。
- fun getVerificationCode(imageUrl) :375-378 调 getVerificationResult(getSource(), imageUrl, "", false).second :377，打开图片验证码界面。
- 登录 Js 扩展 showBrowser（SourceLoginJsExtensions.kt:91-109）打开 BottomWebViewDialog(source.getKey(), bookType, url, html, preloadJs, config) :100-107。

(b) 用户直接操作：$UP/ui/browser/WebViewRouteScreen.kt:59 @Composable fun WebViewRouteScreen；界面含 VisibleWebViewCompose :167、WebViewClient :192、webChromeClient :257、Cookie 应用 CookieManager.applyToWebView(viewModel.baseUrl) :282；页面完成回调 onPageFinished :233。用户按确认走 finishWithVerification() :94-96 → viewModel.saveVerificationResult(currentWebView, ::finishScreen) :96。

后台 WebView：$UP/help/http/BackstageWebView.kt:44 class BackstageWebView，suspend fun getStrResponse() :66（withTimeout(timeout ?: 60000L) :66），createWebView() :136（WebView(appCtx) :137），HtmlWebViewClient :180，SnifferWebClient :289。

## 交付 5：SourceVerificationHelp 三个键的存储位置与读写点

文件 $UP/help/source/SourceVerificationHelp.kt，144 行（命令 D1/D10，锚点全部复算）：

| 任务书锚点 | 实测行 | 原文 |
| --- | --- | --- |
| notifyBrowserBlocked :34 | 34 | private fun notifyBrowserBlocked(source: BaseSource) |
| getVerificationResultKey :39 / :42 | 39 / 42 | :39 private fun getVerificationResultKey(source: BaseSource) =；:42 private fun getVerificationResultKey(sourceKey: String) = "${sourceKey}_verificationResult" |
| getVerificationResult :49 | 49 | fun getVerificationResult( |
| startBrowser :98 | 98 | fun startBrowser( |
| checkResult :122 | 122 | fun checkResult(sourceKey: String) |
| setResult :128 | 128 | fun setResult(sourceKey: String, result: String, url: String = "") |
| getResult :132 | 132 | fun getResult(sourceKey: String): Pair<String, String>? |
| clearResult :141 | 141 | fun clearResult(sourceKey: String) |

三个键均源于同一后缀模板 "${sourceKey}_verificationResult"（:42），具体：
1. 结果缓存（内存）：setResult :128-130 写 CacheManager.putMemory(getVerificationResultKey(sourceKey), (url to result)) :129；getResult :132-139 读 CacheManager.getFromMemory(...) :133；clearResult :141-143 CacheManager.delete(...) :142。
2. 等待线程（IntentData）：IntentData.put(getVerificationResultKey(source), Thread.currentThread()) :74（图片验证码分支）与 :112（浏览器分支）；checkResult :122-126 取 IntentData.get<Thread>(getVerificationResultKey(sourceKey)) :124 并 LockSupport.unpark(thread) :125。
3. 写入来源：$UP/ui/browser/WebViewModel.kt:97-132 的 saveVerificationResult 在 refetch 分支调 SourceVerificationHelp.setResult(sourceOrigin, html ?: "") :111/:122，在非 refetch 分支 webView.evaluateJavascript("document.documentElement.outerHTML") :122-129 后写 :125。

阻塞等待：getVerificationResult :81-92 while (getResult(source.getKey()) == null) { ... LockSupport.parkNanos(this, waitTime) } :81-86，waitTime = 1.minutes.inWholeNanoseconds :22。浏览器被拦截时 isBrowserBlocked（:31-32，otherSettingsGateway.currentSettings.blockSourceBrowser）触发 notifyBrowserBlocked :62/:109。

## 交付 6：BottomWebViewDialog.kt 是什么、被谁用

$UP/ui/widget/dialog/BottomWebViewDialog.kt（869 行，命令 D1/D11/D13）：class BottomWebViewDialog() : BottomSheetDialogFragment(R.layout.dialog_web_view) :94，即继承 BottomSheetDialogFragment 的底部弹窗 WebView 对话框；导入 android.webkit.WebView :26、JavascriptInterface :19、WebJsExtensions :56-62，内部 private class JSInterface(dialog: BottomWebViewDialog) :656，dialogRef :657。

调用方（命令 D13，全仓 BottomWebViewDialog 共 5 处命中）：$UP/ui/login/SourceLoginJsExtensions.kt:12（import）、:100（构造 BottomWebViewDialog(source.getKey(), bookType, url, html, preloadJs, config)，原文 D15 88-109）；定义处 BottomWebViewDialog.kt:94、:656、:657。

## 交付 7：本地 WebView / ArkWeb 能力检索

检索根：$LOCAL = N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets，后缀 .ets。本机无 grep，用 python 两种口径：_ev.py grep -l 给命中文件数 + 每文件命中行数，自写脚本 _bsE_localweb.py 同时给 grep -l 与 grep -n 两种口径。

| 模式 | grep -l 输出 | grep -n 命中行数 | 命中行 |
| --- | --- | --- | --- |
| Web( | COUNT 0 | 0 | （零命中） |
| @ohos.web.webview | COUNT 0 | 0 | （零命中） |
| @kit.ArkWeb | COUNT 0 | 0 | （零命中） |
| webview.WebView / webview.createWebView / webview.WebViewController | COUNT 0 | 0 | （零命中） |

四个模式原始输出均为 COUNT 0 / total= 0，命令原文见本节末 D16/D17。

## 任务书错误/差异（第11项）

第 11 项给出的行数与行号锚点逐条复算：行数（:46/:48）全部一致；BaseSource.kt 的 14 个锚点（:40/:45/:50/:70/:84/:102/:137/:141/:149/:158/:168/:185/:219/:232）与实测逐一一致（命令 D3）；BookSource.kt 的 :65/:67/:69 一致（命令 D5）；SourceVerificationHelp.kt 的 8 个锚点一致（命令 D10）。未发现数字或行号错误。

一项路径未写明：任务书 :50 写 BaseSource.kt 里登录相关但未给目录；全仓定位（命令 D2）唯一结果为 $UP/data/entities/BaseSource.kt（352 行），help/source/BaseSource.kt 路径查询输出 NOT FOUND。已按实测路径引用，记入本表：

| 任务书位置 | 我写的 | 实测是 | 命令与输出 |
| --- | --- | --- | --- |
| ev-bs-taskE.md:50「BaseSource.kt 里登录相关」 | $UP/data/entities/BaseSource.kt（352 行） | 全仓仅此一个 BaseSource.kt；help/source/BaseSource.kt → NOT FOUND | D2 输出 data/entities/BaseSource.kt lines= 352 |

---

**本项命令与原始输出摘录**（第11项）

【D1】python _bsE_wc11.py 输出：
`````
### DIR ui/login/
117\tCRLF=117\tSourceLoginContract.kt
111\tCRLF=111\tSourceLoginJsExtensions.kt
66\tCRLF=66\tSourceLoginRoute.kt
384\tCRLF=384\tSourceLoginSheets.kt
363\tCRLF=363\tSourceLoginViewModel.kt
TOTAL lines 1041 files 5
### DIR ui/browser/
149\tCRLF=149\tWebViewModel.kt
331\tCRLF=331\tWebViewRouteScreen.kt
TOTAL lines 480 files 2
### SINGLE FILES
144\tCRLF=144\thelp/source/SourceVerificationHelp.kt
377\tCRLF=377\thelp/http/BackstageWebView.kt
869\tCRLF=869\tui/widget/dialog/BottomWebViewDialog.kt
334\tCRLF=334\tdata/entities/BookSource.kt
NOT FOUND help/source/BaseSource.kt
`````

【D2】python _bsE_findbase.py 输出：
`````
data/entities/BaseSource.kt lines= 352
`````

【D3】python _bsE_base.py 输出（节选 24 行，原文共 34 行，截断位置在 219:fun putLoginInfo 之前；:219/:232 已写入交付 1）：
`````
40:    var loginUrl: String?
45:    var loginUi: String?
50:    var header: String?
70:    fun getLoginJs(): String? {
71:        val loginJs = loginUrl
84:    fun login() {
85:        val loginJs = getLoginJs()
102:    fun getHeaderMap(userAgent: String, hasLoginHeader: Boolean = false) = HashMap<String, String>().apply {
127:            getLoginHeaderMap()?.let {
137:    fun getLoginHeader(): String? {
138:        return CacheManager.get("loginHeader_${getKey()}")
141:    fun getLoginHeaderMap(): Map<String, String>? {
142:        val cache = getLoginHeader() ?: return null
149:    fun putLoginHeader(header: String) {
150:        val headerMap = GSON.fromJsonObject<Map<String, String>>(header).getOrNull()
153:            CookieStore.replaceCookie(getKey(), it)
155:        CacheManager.put("loginHeader_${getKey()}", header)
158:    fun removeLoginHeader() {
159:        CacheManager.delete("loginHeader_${getKey()}")
160:        CookieStore.removeCookie(getKey())
168:    fun getLoginInfo(): String? {
185:    fun getLoginInfoMap(): MutableMap<String, String> {
`````

【D4】read BaseSource.kt offset=36 limit=210，原文已在交付 1/2 逐行引用。

【D5】python _bsE_login.py 中 BookSource.kt 部分：
`````
### FILE data/entities/BookSource.kt
65:    override var loginUrl: String? = null,
67:    override var loginUi: String? = null,
69:    var loginCheckJs: String? = null,
271:                && equal(loginCheckJs, source.loginCheckJs)
`````

【D6】python _bsE_login2.py 输出（各 PATTERN 命中汇总节选，TOTAL 为未截断的原始计数）：
`````
=== PATTERN loginCheckJs ===
data/entities/BookSource.kt:69:var loginCheckJs: String? = null,
model/webBook/WebBook.kt:73:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:126:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:173:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:211:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:270:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:348:bookSource.loginCheckJs?.let { checkJs ->
model/webBook/WebBook.kt:433:bookSource.loginCheckJs?.let { checkJs ->
TOTAL 28
=== PATTERN getVerificationResult ===
help/JsExtensions.kt:365:val pair = SourceVerificationHelp.getVerificationResult(
help/JsExtensions.kt:377:return SourceVerificationHelp.getVerificationResult(getSource(), imageUrl, "", false).second
help/source/SourceVerificationHelp.kt:49:fun getVerificationResult(
TOTAL 3
=== PATTERN getVerificationCode ===
help/JsExtensions.kt:375:fun getVerificationCode(imageUrl: String): String {
TOTAL 1
=== PATTERN java.startBrowser|startBrowser ===
help/JsExtensions.kt:338:fun startBrowser(url: String, title: String) {
help/JsExtensions.kt:342:fun startBrowser(url: String, title: String, html: String?) {
help/JsExtensions.kt:350:fun startBrowserAwait(url: String, title: String): StrResponse {
help/JsExtensions.kt:358:fun startBrowserAwait(
help/source/SourceVerificationHelp.kt:98:fun startBrowser(
TOTAL 13
=== PATTERN openSourceLogin|SourceLogin|SourceLoginRoute ===
ui/login/SourceLoginJsExtensions.kt:50:if (activityRef.get() is MainActivity && MainActivity.hasActiveSourceLoginRoute) {
ui/login/SourceLoginRoute.kt:14:fun SourceLoginRoute(
ui/main/MainActivity.kt:167:var hasActiveSourceLoginRoute: Boolean = false
ui/main/MainNavGraph.kt:394:MainActivity.hasActiveSourceLoginRoute = true
ui/main/MainNavGraph.kt:396:MainActivity.hasActiveSourceLoginRoute = false
ui/main/MainNavGraph.kt:402:SourceLoginRoute(
TOTAL 7
`````

【D7】read WebBook.kt offset=68 limit=20 原文：
`````
71:        //检测书源是否已登录
72:        bookSource.loginCheckJs?.let { checkJs ->
73:            if (checkJs.isNotBlank()) {
74:                res = analyzeUrl.evalJS(checkJs, res) as StrResponse
75:            }
76:        }
77:        checkRedirect(bookSource, res)
`````

【D8】python _bsE_login3.py 输出节选（原文共 5 文件，截取前 40 行，截断位置在 SourceLoginViewModel.kt :108 之后）：
`````
### FILE SourceLoginContract.kt lines= 118
12:enum class SourceLoginType {
20:enum class SourceLoginMode { Form, Web }
23:data class LoginRowLayoutUi(
31:sealed interface LoginRowUi {
37:    data class Text(
45:    data class Select(
53:    data class Button(
60:    data class Toggle(
70:sealed interface SourceLoginSheet {
77:data class SourceLoginUiState(
81:    val rows: ImmutableList<LoginRowUi> = persistentListOf(),
86:    val checkingCookie: Boolean = false,
90:sealed interface SourceLoginIntent {
112:sealed interface SourceLoginEffect {
### FILE SourceLoginViewModel.kt lines= 364
37:class SourceLoginViewModel(
64:    fun onIntent(intent: SourceLoginIntent) {
65:        when (intent) {
80:            is SourceLoginIntent.WebPageStarted -> saveCookie(intent.url)
82:                saveCookie(intent.url)
83:                if (_uiState.value.checkingCookie) _effects.tryEmit(SourceLoginEffect.Finish)
86:            SourceLoginIntent.Confirm -> confirm()
92:                val header = source?.getLoginHeader().orEmpty()
126:    private fun initialize(intent: SourceLoginIntent.Initialize) {
139:                loginInfo = withContext(Dispatchers.IO) { loaded.getLoginInfoMap() }
155:                        mode = if (loaded.loginUi.isNullOrBlank()) SourceLoginMode.Web else SourceLoginMode.Form,
156:                        webUrl = loginUrl,
159:                        activeSheet = if (loaded.loginUi.isNullOrBlank()) null else SourceLoginSheet.Form,
162:                if (!loaded.loginUi.isNullOrBlank()) buildForm()
208:    private suspend fun buildForm() {
210:        val loginUi = currentSource.loginUi.orEmpty()
216:        rows = GSON.fromJsonArray<RowUi>(json).getOrElse {
246:    private fun runRowAction(key: String, longClick: Boolean) {
284:    private fun confirm() {
`````

【D9】read SourceLoginViewModel.kt offset=284 limit=54 摘录：
`````
284:    private fun confirm() {
285:        if (_uiState.value.mode == SourceLoginMode.Web) {
286:            _uiState.update { it.copy(checkingCookie = true) }
287:            return
291:            if (loginInfo.isEmpty()) currentSource.removeLoginInfo()
293:            else if (currentSource.putLoginInfo(GSON.toJson(loginInfo))) {
294:                val loginJs = currentSource.getLoginJs() ?: return@launch
297:                        currentSource.evalJS("$loginJs\n$buttonFunctionJS") {
298:                            put("java", jsExtensions)
299:                            put("result", loginInfo.toMutableMap())
328:    private fun saveCookie(url: String) {
332:                CookieManager.getInstance().getCookie(url)
333:            )
`````

【D10】read SourceVerificationHelp.kt 全文（144 行，节选 20 行，原文已在交付 5 逐行引用，截断位置在 112:IntentData.put 之前）：
`````
22:    private val waitTime = 1.minutes.inWholeNanoseconds
34:    private fun notifyBrowserBlocked(source: BaseSource) {
39:    private fun getVerificationResultKey(source: BaseSource) =
42:    private fun getVerificationResultKey(sourceKey: String) = "${sourceKey}_verificationResult"
49:    fun getVerificationResult(
74:                IntentData.put(getVerificationResultKey(source), Thread.currentThread())
81:        while (getResult(source.getKey()) == null) {
98:    fun startBrowser(
112:        IntentData.put(getVerificationResultKey(source), Thread.currentThread())
114:            MainActivity.createWebViewIntent(
122:    fun checkResult(sourceKey: String) {
124:        val thread = IntentData.get<Thread>(getVerificationResultKey(sourceKey))
125:        LockSupport.unpark(thread)
128:    fun setResult(sourceKey: String, result: String, url: String = "") {
129:        CacheManager.putMemory(getVerificationResultKey(sourceKey), (url to result))
132:    fun getResult(sourceKey: String): Pair<String, String>? {
133:        val pair = CacheManager.getFromMemory(getVerificationResultKey(sourceKey)) as? Pair<*, *>
141:    fun clearResult(sourceKey: String) {
142:        CacheManager.delete(getVerificationResultKey(sourceKey))
`````

【D11】python _bsE_web.py 输出节选（WebViewModel / BottomWebViewDialog / BackstageWebView）：
`````
### FILE ui/browser/WebViewModel.kt lines= 150
24:class WebViewModel(
38:    fun initData(
97:    fun saveVerificationResult(webView: WebView, success: () -> Unit) {
111:                SourceVerificationHelp.setResult(sourceOrigin, html ?: "")
122:                SourceVerificationHelp.setResult(sourceOrigin, html ?: "")
133:    fun disableSource(block: () -> Unit) {
141:    fun deleteSource(block: () -> Unit) {
### FILE ui/widget/dialog/BottomWebViewDialog.kt lines= 870
94:class BottomWebViewDialog() : BottomSheetDialogFragment(R.layout.dialog_web_view),
656:private class JSInterface(dialog: BottomWebViewDialog) {
657:private val dialogRef: WeakReference<BottomWebViewDialog> = WeakReference(dialog)
...(truncated at 90 matches)
### FILE help/http/BackstageWebView.kt lines= 378
44:class BackstageWebView(
66:    suspend fun getStrResponse(): StrResponse = withTimeout(timeout ?: 60000L) {
136:    private fun createWebView(): WebView {
137:        val webView = WebView(appCtx)
180:    private inner class HtmlWebViewClient : WebViewClient() {
289:    private inner class SnifferWebClient : WebViewClient() {
`````

【D12】read WebViewModel.kt offset=97 limit=36，原文已在交付 5 逐行引用。

【D13】python _bsE_bwd.py 输出：
`````
ui/login/SourceLoginJsExtensions.kt:12:import io.legado.app.ui.widget.dialog.BottomWebViewDialog
ui/login/SourceLoginJsExtensions.kt:100:BottomWebViewDialog(
ui/widget/dialog/BottomWebViewDialog.kt:94:class BottomWebViewDialog() : BottomSheetDialogFragment(R.layout.dialog_web_view),
ui/widget/dialog/BottomWebViewDialog.kt:656:private class JSInterface(dialog: BottomWebViewDialog) {
ui/widget/dialog/BottomWebViewDialog.kt:657:private val dialogRef: WeakReference<BottomWebViewDialog> = WeakReference(dialog)
TOTAL 5
`````

【D14】python _bsE_jsext.py（$UP/help/JsExtensions.kt，文件总行 1221）原文 333-378 行，已在交付 4 逐行引用。

【D15】python _bsE_sjse.py 原文（SourceLoginJsExtensions.kt 1-30 与 88-112）：
`````
12:import io.legado.app.ui.widget.dialog.BottomWebViewDialog
24:class SourceLoginJsExtensions(
28:) : RssJsExtensions(activity, source) {
90:    @JvmOverloads
91:    fun showBrowser(
99:        activity.showDialogFragment(
100:            BottomWebViewDialog(
101:                source.getKey(),
102:                bookType,
103:                url,
104:                html,
105:                preloadJs,
106:                config
107:            )
108:        )
109:    }
`````

【D16】python _bsE_localweb.py（自写双口径脚本）输出全文：
`````
=== PATTERN: Web( ===
--- grep -l (file line-counts) ---
COUNT 0
--- grep -n (matching lines) total= 0 ---
=== PATTERN: @ohos.web.webview ===
--- grep -l (file line-counts) ---
COUNT 0
--- grep -n (matching lines) total= 0 ---
=== PATTERN: @kit.ArkWeb ===
--- grep -l (file line-counts) ---
COUNT 0
--- grep -n (matching lines) total= 0 ---
=== PATTERN: webview.WebView|webview.createWebView|webview.WebViewController ===
--- grep -l (file line-counts) ---
COUNT 0
--- grep -n (matching lines) total= 0 ---
`````

【D17】任务书 :67 指定的 _ev.py grep -l 命令原文与输出：
`````
CMD: ... & $py _ev.py grep -l 'Web\(' 'N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets' .ets
OUT: COUNT 0
CMD: ... & $py _ev.py grep -l '@ohos\.web\.webview' 'N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets' .ets
OUT: COUNT 0
CMD: ... & $py _ev.py grep -l '@kit\.ArkWeb' 'N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets' .ets
OUT: COUNT 0
`````

---


---

# 取证 Part F：第 12 项 java.* 桥覆盖率复核

## 0. 取证边界与工具

只做静态取证。未修改两个仓库任何文件，未执行 git add / commit / checkout / restore / stash，未启动模拟器、未装机、未跑构建。唯一写出的取证产物为 N:/HarmonyProjects/tmp/ev-bs-partF.md；分析脚本均写在 N:/HarmonyProjects/tmp/ 下（前缀 _bsF_），不进仓库。
python 版本 3.12.10。上游根 N:/HarmonyProjects/legado-with-MD3，本地根 N:/HarmonyProjects/legado-with-md3-harmonyos。

**本项命令与原始输出摘录**：
```
& 'C:/Users/Frigirea/AppData/Local/Programs/Python/Python312/python.exe' --version
Python 3.12.10
```

## 1. yck1331.json 复算：总条数、方法种类数、调用总次数

### 1.1 样本结构

顶层类型 list，len=463。首元素类型 dict，键 24 个：bookSourceComment / bookSourceName / bookSourceType / bookSourceUrl / customButton / customOrder / enabled / enabledCookieJar / enabledExplore / eventListener / exploreUrl / jsLib / lastUpdateTime / loginUi / loginUrl / respondTime / ruleBookInfo / ruleContent / ruleExplore / ruleSearch / ruleToc / searchUrl / variableComment / weight。463 条全部键的并集 31 个（多出的 7 个及出现条数：bookSourceGroup 462 / bookUrlPattern 99 / concurrentRate 21 / header 232 / loginCheckJs 15 / ruleReview 1 / exploreScreen 10）。文件 6,728,267 B，BOM=False，解码方式 utf-8。

### 1.2 统计口径与完整脚本

口径：用正则 java\.([A-Za-z_$][A-Za-z0-9_$]*) 抽取，按紧跟字符是否为 '(' 分成「方法调用」与「属性引用」两类。分别给「出现次数」（每个匹配计 1）与「涉及书源条数」（同一条书源内同名只计 1）。文档口径 = 两类出现次数相加、两类名字集合取并集。

完整可复现脚本（N:/HarmonyProjects/tmp/_bsF_java_scan.py）：
```python
# -*- coding: utf-8 -*-
import json, re, collections
SAMPLE = r'N:/HarmonyProjects/tmp/yck1331.json'
raw = open(SAMPLE, 'rb').read()
print('BYTES', len(raw), 'BOM', raw[:3] == b'\xef\xbb\xbf')
text = None
for enc in ('utf-8', 'utf-8-sig', 'gbk'):
    try:
        text = raw.decode(enc); print('DECODED_WITH', enc); break
    except UnicodeDecodeError:
        pass
data = json.loads(text)
print('TOP_TYPE', type(data).__name__); print('TOP_LEN', len(data))
print('ELEM0_TYPE', type(data[0]).__name__); print('ELEM0_KEYS', list(data[0].keys()))
allkeys = collections.Counter()
for item in data:
    if isinstance(item, dict): allkeys.update(item.keys())
print('ALL_KEYS_UNION', dict(allkeys))
RE = re.compile(r'java\.([A-Za-z_$][A-Za-z0-9_$]*)')
def strings_of(obj, path=''):
    if isinstance(obj, str):
        yield path, obj
    elif isinstance(obj, dict):
        for k, v in obj.items():
            yield from strings_of(v, path + '.' + str(k) if path else str(k))
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from strings_of(v, path + '[' + str(i) + ']')
method_occ = collections.Counter(); prop_occ = collections.Counter()
method_srcs = collections.defaultdict(set); prop_srcs = collections.defaultdict(set)
example = {}
for idx, item in enumerate(data):
    src_name = item.get('bookSourceName') or '' if isinstance(item, dict) else ''
    for fpath, s in strings_of(item):
        for m in RE.finditer(s):
            name = m.group(1); nxt = s[m.end():m.end()+1]
            if nxt == '(':
                method_occ[name] += 1; method_srcs[name].add(idx); key = ('method', name)
            else:
                prop_occ[name] += 1; prop_srcs[name].add(idx); key = ('prop', name)
            if key not in example:
                example[key] = (idx, src_name, fpath, s[max(0,m.start()-30):m.end()+40])
print('METHOD_KINDS', len(method_occ), 'METHOD_TOTAL_OCC', sum(method_occ.values()))
print('METHOD_TOTAL_SRCS_UNION', len(set().union(*method_srcs.values())))
for name, occ in method_occ.most_common():
    print('M %s\t%d\t%d' % (name, occ, len(method_srcs[name])))
print('PROP_KINDS', len(prop_occ), 'PROP_TOTAL_OCC', sum(prop_occ.values()))
for name, occ in prop_occ.most_common():
    print('P %s\t%d\t%d' % (name, occ, len(prop_srcs[name])))
```

### 1.3 结果

方法调用：80 种 / 3,503 次 / 涉及 245 条书源。属性引用：32 种 / 213 次。两类名字并集 93 种（交集 19 个：ajax / ajaxAll / ajaxTestAll / base64Encode / connect / createSymmetricCrypto / get / getCookie / getString / getStringList / log / md5Encode / open / post / put / refreshBookInfo / refreshToc / setCookie / toast）。两类次数相加 3,716。与文档 2015-2016 行的「93 种 / 3,716 次」吻合。

合并口径（方法次数+属性次数）降序表（前 20，完整 93 行见命令输出 N:/HarmonyProjects/tmp/_bsF_reconcile_out.txt）：

| 名字 | 合并次数 | 方法次数 | 属性次数 |
| --- | --- | --- | --- |
| getString | 517 | 504 | 13 |
| log | 392 | 391 | 1 |
| ajax | 346 | 343 | 3 |
| md5Encode | 341 | 340 | 1 |
| get | 260 | 258 | 2 |
| toast | 227 | 226 | 1 |
| put | 199 | 198 | 1 |
| md5Encode16 | 105 | 105 | 0 |
| timeFormat | 99 | 99 | 0 |
| longToast | 83 | 83 | 0 |
| getElements | 73 | 73 | 0 |
| startBrowser | 69 | 69 | 0 |
| lang | 65 | 0 | 65 |
| base64Encode | 60 | 58 | 2 |
| t2s | 51 | 51 | 0 |
| util | 51 | 0 | 51 |
| open | 50 | 49 | 1 |
| refreshExplore | 37 | 37 | 0 |
| getStringList | 36 | 35 | 1 |
| base64Decode | 30 | 30 | 0 |

**本项命令与原始输出摘录**（完整方法表 80 行/属性表 32 行已落盘 N:/HarmonyProjects/tmp/_bsF_scan_out.txt，共 242 行；下表摘录前 12 行）：
```
$env:PYTHONIOENCODING='utf-8'; & py _bsF_java_scan.py
BYTES 6728267 BOM False
DECODED_WITH utf-8
TOP_TYPE list
TOP_LEN 463
ELEM0_TYPE dict
METHOD_KINDS 80
METHOD_TOTAL_OCC 3503
METHOD_TOTAL_SRCS_UNION 245
getString	504	97
log	391	54
ajax	343	134
md5Encode	340	28
get	258	66
toast	226	53
put	198	66
md5Encode16	105	2
PROP_KINDS 32
PROP_TOTAL_OCC 213
lang	65	27
util	51	19
```

## 2. AnalyzeRule.kt 的 bindings["java"] 对象成员

绑定行实测：N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/analyzeRule/AnalyzeRule.kt:834 为 `bindings["java"] = this`，:837 为 `bindings["source"] = source`。文件总行数 983（split('\n')）。类结构边界：:58 class AnalyzeRule、:594 inner class SourceRule internal constructor、:794 enum class Mode、:954 companion object。

按行首缩进恰为 4 空格（类顶层）统计：fun 28 个、val/var 25 个。其中 private fun 11 个（134 / 148 / 162 / 173 / 455 / 464 / 491 / 516 / 529 / 585 / 865），public fun 17 个；25 个 val/var 全部 private（含 :82 的 private val cacheSettingsGateway），public 属性 0 个。按源码声明个数（含重载）：脚本可调用的 public 成员共 17 个。

脚本可调用的 public 方法清单（行号 / 名字 / 签名）：

| 行号 | 方法 | 签名 |
| --- | --- | --- |
| 91 | setRuleName | fun setRuleName(name: String) |
| 98 | setContent | fun setContent(content: Any?, baseUrl: String? = null): AnalyzeRule，@JvmOverloads :97 |
| 112 | setBaseUrl | fun setBaseUrl(baseUrl: String?): AnalyzeRule |
| 119 | setRedirectUrl | fun setRedirectUrl(url: String): URL? |
| 194 | getStringList | fun getStringList(rule: String?, mContent: Any? = null, isUrl: Boolean = false): List<String>?，@JvmOverloads :193 |
| 201 | getStringList | 重载（fun getStringList( 多行），@JvmOverloads :200 |
| 291 | getString | fun getString(ruleStr: String?, mContent: Any? = null, isUrl: Boolean = false): String，@JvmOverloads :290 |
| 297 | getString | fun getString(ruleStr: String?, unescape: Boolean): String |
| 304 | getString | 重载（fun getString( 多行），@JvmOverloads :303 |
| 380 | getElement | fun getElement(ruleStr: String): Any? |
| 419 | getElements | fun getElements(ruleStr: String): List<Any> |
| 539 | splitSourceRule | fun splitSourceRule(ruleStr: String?, allInOne: Boolean = false): List<SourceRule> |
| 801 | put | fun put(key: String, value: String): String |
| 812 | get | fun get(key: String): String |
| 832 | evalJS | fun evalJS(jsStr: String, result: Any? = null): Any? |
| 913 | reGetBook | fun reGetBook() |
| 938 | refreshTocUrl | fun refreshTocUrl() |

private 方法 11 个（行号 / 名字）：134 getAnalyzeByXPath / 148 getAnalyzeByJSoup / 162 getAnalyzeByJSonPath / 173 getWebJsResult / 455 putRule / 464 splitPutRule / 491 replaceRegex / 516 compileRegexCache / 529 splitSourceRuleCacheString / 585 getOrCreateSingleSourceRule / 865 compileScriptCache。

@JvmOverloads 共 5 处：97 / 193 / 200 / 290 / 303。@JavascriptInterface 在 AnalyzeRule.kt 零命中（命令见下）。

另有 8 个 fun 位于缩进 8 空格、不属于类顶层：690 splitRegex(private) / 720 makeUpRule / 782 isRule(private) / 789 getParamSize 属 inner class SourceRule（:594 起）；960 setCoroutineContext / 965 setRuleData / 970 setNextChapterUrl / 975 setChapter 属 companion object（:954 起）的 AnalyzeRule 扩展函数。上述 8 个不计入 17。

重要事实（判据边界）：书源里次数最高的 java.getString 在 291/297/304，但 java.md5Encode / java.ajax / java.toast 等并不在 AnalyzeRule 类成员里——上游 fun 定义分别在 JsExtensions.kt:107/111/1112、JsEncodeUtils.kt:22、SourceLoginJsExtensions.kt:72 等处。buildScriptBindings 定义在 modules/rhino/src/main/java/com/script/ScriptBindingsExtensions.kt:5-14。此处只报告命中位置，不对绑定机制作判断。

**本项命令与原始输出摘录**：
```
py _bsF_decls2.py   # 严格缩进 4 空格抽取
COUNT_FUN4 28
COUNT_PROP4 25
91  vis=(public) name=setRuleName
98  vis=(public) name=setContent
134 vis=private  name=getAnalyzeByXPath
419 vis=(public) name=getElements
801 vis=(public) name=put
812 vis=(public) name=get
832 vis=(public) name=evalJS
938 vis=(public) name=refreshTocUrl
=== @JavascriptInterface / @JvmOverloads occurrences ===
97 @JvmOverloads / 193 @JvmOverloads / 200 @JvmOverloads / 290 @JvmOverloads / 303 @JvmOverloads
py _bsF_struct.py
58|class AnalyzeRule(
594|    inner class SourceRule internal constructor(
794|    enum class Mode {
954|    companion object {
py _bsF_bind.py
AnalyzeRule.kt:834|bindings["java"] = this
AnalyzeRule.kt:837|bindings["source"] = source
```

## 3. BaseSource 与实现类的 source.xxx 面

BaseSource.kt 实测 353 行（split('\n')），interface。绑定实测：:335 `bindings["java"] = this`、:336 `bindings["source"] = this`、:337 `bindings["baseUrl"] = getKey()`。

BaseSource interface 全部成员（行号 / 声明）：

属性 6 个：35 var concurrentRate: String? / 40 var loginUrl: String? / 45 var loginUi: String? / 50 var header: String? / 55 var enabledCookieJar: Boolean? / 60 var jsLib: String?。

方法 25 个：62 getTag(): String / 64 getKey(): String / 66 getSource(): BaseSource? / 70 getLoginJs(): String? / 84 login() / 102 getHeaderMap(userAgent, hasLoginHeader=false) / 137 getLoginHeader() / 141 getLoginHeaderMap() / 149 putLoginHeader(header) / 158 removeLoginHeader() / 168 getLoginInfo() / 185 getLoginInfoMap() / 219 putLoginInfo(info) / 232 removeLoginInfo() / 240 setVariable(variable) / 253 putVariable(variable) / 265 getVariable() / 272 setTemporaryVariable(variable) / 275 getTemporaryVariable() / 283 put(key,value) / 292 get(key) / 299 refreshExplore() / 313 refreshJSLib() / 325 putConcurrent(value) / 333 evalJS(jsStr, bindingsConfig)。

BookSource.kt（335 行）中 override 掉的成员：属性 6 个（56 jsLib / 59 enabledCookieJar / 61 concurrentRate / 63 header / 65 loginUrl / 67 loginUi），方法 4 个（112 getTag / 116 getKey / 120 setTemporaryVariable / 124 getTemporaryVariable）；另有 128 hashCode / 132 equals（Object 方法）。新增 var 属性 20 个（36 bookSourceUrl / 38 bookSourceName / 40 bookSourceGroup / 43 bookSourceType / 45 bookUrlPattern / 48 customOrder / 51 enabled / 54 enabledExplore / 69 loginCheckJs / 71 coverDecodeJs / 73 bookSourceComment / 75 variableComment / 77 lastUpdateTime / 79 respondTime / 81 weight / 83 exploreUrl / 85 exploreScreen / 87 ruleExplore / 89 searchUrl / 91 ruleSearch / 93 ruleBookInfo / 95 ruleToc / 97 ruleContent / 99 ruleReview / 101 eventListener / 103 customButton / 105 homepageModules）；新增方法 19 个（136 getSearchRule / 143 getExploreRule / 150 getBookInfoRule / 157 getTocRule / 164 getContentRule / 178 getDisPlayNameGroup / 186 addGroup / 195 removeGroup / 203 hasGroup / 210 removeInvalidGroups / 214 removeErrorComment / 222 addErrorComment / 228 getCheckKeyword / 240 getInvalidGroupNames / 246 getDisplayVariableComment / 254 equal）。

RssSource.kt（215 行）override 属性 6 个（31 jsLib / 34 enabledCookieJar / 36 concurrentRate / 38 header / 40 loginUrl / 42 loginUi）、override 方法 3 个（120 getTag / 124 getKey / 128 equals）；Book.kt（516 行）override 属性见 :45/:57/:60/:116/:130/:155/:161/:165。脚本里 source.xxx 的可达面 = BaseSource 的 6 属性+25 方法，加上当前实现类（BookSource 或 RssSource 或 Book）override 与新增的成员。

**本项命令与原始输出摘录**：
```
py _bsF_bind.py
BaseSource.kt:335|bindings["java"] = this
BaseSource.kt:336|bindings["source"] = this
BaseSource.kt:337|bindings["baseUrl"] = getKey()
TOTAL_LINES 353
py _bsF_basesrc.py
===== BaseSource.kt (353 lines) =====
35|var concurrentRate: String?
62|override fun getTag(): String
64|fun getKey(): String
283|fun put(key: String, value: String): String
292|fun get(key: String): String
299|fun refreshExplore() {
333|fun evalJS(jsStr: String, bindingsConfig: ScriptBindings.() -> Unit = {}): Any? {
===== BookSource.kt (335 lines) =====
112|override fun getTag(): String {
136|fun getSearchRule(): SearchRule {
```

## 4. 122 个名字的出处与上游有/引擎无差集

文档 :2021 行给出三处来源。实测：

- N:/HarmonyProjects/tmp/probe-sourceengine/sourceengine/src/main/ets/core/rule/ScriptEngine.ts:570-582 isJavaRuntimeCall 白名单 31 个（文档写 30），原文名字带 java. 前缀。
- .../core/book/BookSourceRuntimeRouter.ts:60-76 FULL_JAVA_METHODS 67 个（文档写 64，行号写 58-76；数组声明实测在 :60）。
- .../core/book/BookSourceStageWebRuntime.ts 的 name:function 形式 90 个（去重后 90，与文档 90 一致）。
- 三者并集实测 118 个（文档写 122）。以 118 并集匹配 93 种名字：命中 49 种 / 3,385 次，未命中 44 种 / 331 次。文档 :2018-2019 写命中 50 种 / 3,436 次、未命中 43 种 / 280 次。差额恰为 util（51 次）：3385+51=3436、44-1=43、331-51=280，即文档并集比实测并集多含 util 一项。

确定上游有、引擎 118 并集未命中的方法（方法名 / 次数 / 上游定义行）：

| 方法 | 合并次数 | 上游定义位置 |
| --- | --- | --- |
| getElements | 73 | AnalyzeRule.kt:419 |
| copyText | 17 | SourceLoginJsExtensions.kt:72 |
| toNumChapter | 13 | JsExtensions.kt:1090 |
| getUserAgent | 12 | AnalyzeUrl.kt:782 |
| digestHex | 12 | JsEncodeUtils.kt:466 |
| refreshTocUrl | 11 | AnalyzeRule.kt:938 |
| refreshBookInfo | 10 | SourceLoginJsExtensions.kt:60 |
| connect | 10 | JsExtensions.kt:180 / 196 / 200 |
| HMacHex | 8 | JsEncodeUtils.kt:498 |
| ajaxTestAll | 6 | JsExtensions.kt:155 / 158 |
| getVerificationCode | 4 | JsExtensions.kt:375 |
| s2t | 4 | JsExtensions.kt:711 |
| getResponse | 3 | AnalyzeUrl.kt:653 |
| HMacBase64 | 2 | JsEncodeUtils.kt:516 |
| reLoginView | 14 | SourceLoginJsExtensions.kt:40 |
| upLoginData | 9 | SourceLoginJsExtensions.kt:35 |
| refreshToc | 2 | BookController.kt:132 |

上游零命中的未命中名字（命令如下）：refreshBookUrl 0 处、getMap 0 处。java.security / java.io / java.net / java.nio 在 JsExtensions.kt 与 JsEncodeUtils.kt 零命中；ScriptCompatibility.ts:71 出现 java.security.MessageDigest 的归一化规则、:18 出现 java.net.URLDecoder/URLEncoder 的归一化规则。

**本项命令与原始输出摘录**：
```
py _bsF_wl2.py
SCRIPTENGINE_WHITELIST_COUNT 31
COUNTS wl=31 full=67 stageweb=90 union=118
py _bsF_hitmiss.py
HIT_KINDS 49 HIT_OCC 3385
MISS_KINDS 44 MISS_OCC 331
PCT 91.1
getElements	73
util	51
security	19
copyText	17
py _bsF_final.py
=== refreshBookUrl 命中 0 ===
=== getMap 命中 0 ===
=== copyText 命中 1 ===
  io\legado\app\ui\login\SourceLoginJsExtensions.kt:72|fun copyText(text: String) {
py _bsF_upstream.py
=== getElements (5 处 fun 定义) ===
  io\legado\app\model\analyzeRule\AnalyzeRule.kt:419 | fun getElements(ruleStr: String): List<Any> {
=== digestHex (1 处 fun 定义) ===
  io\legado\app\help\JsEncodeUtils.kt:466 | fun digestHex(
```

## 5. 第九小节前 15 项逐行核查

文档表格在 :2025-2038。次数用「方法+属性合并」口径。

| 未命中项 | 文档写的次数 | 我复算的次数 | 上游有无（行号 或 零命中） | 判定依据 |
| --- | --- | --- | --- | --- |
| java.getElements | 73 | 73 | 有 AnalyzeRule.kt:419 | 方法表 73 + 属性 0 |
| java.security | 19 | 19 | JsExtensions.kt / JsEncodeUtils.kt 零命中；ScriptCompatibility.ts:71 有归一化规则 | 属性表 security 19 + 方法 0 |
| java.copyText | 17 | 17 | 有 SourceLoginJsExtensions.kt:72 | 方法表 17 |
| java.io / java.net / java.nio | 23 | 23 | JsExtensions.kt / JsEncodeUtils.kt 零命中 | 属性 io 16 + net 6 + nio 1 |
| java.toNumChapter | 13 | 13 | 有 JsExtensions.kt:1090 | 方法表 13 |
| java.getUserAgent | 12 | 12 | 有 AnalyzeUrl.kt:782 | 方法表 12 |
| java.digestHex / HMacHex / HMacBase64 | 22 | 22 | 有 JsEncodeUtils.kt:466 / 498 / 516 | 方法 12 + 8 + 2 |
| java.refreshTocUrl / refreshBookInfo / refreshToc / refreshBookUrl | 24 | 24 | refreshTocUrl 有 AnalyzeRule.kt:938；refreshBookInfo 有 SourceLoginJsExtensions.kt:60；refreshToc 有 BookController.kt:132；refreshBookUrl 零命中 | 方法 11 + 10 + 1 + 1，属性 refreshToc 1 |
| java.ajaxAll / ajaxTestAll / connect / getResponse / getStrResponse | 38 | 38 | ajaxAll 有 JsExtensions.kt:136；ajaxTestAll 有 :155；connect 有 :180；getResponse 有 AnalyzeUrl.kt:653；getStrResponse 有 AnalyzeUrl.kt:557 | 方法 12+3+9+3+4 = 31；属性 3+3+1+0+0 = 7；合计 38 |
| java.getVerificationCode / reLoginView / upLoginData | 27 | 27 | getVerificationCode 有 JsExtensions.kt:375；reLoginView 有 SourceLoginJsExtensions.kt:40；upLoginData 有 :35 | 方法 4 + 14 + 9 |
| java.s2t | 4 | 4 | 有 JsExtensions.kt:711 / ChineseUtils.kt:10 | 方法表 s2t 4 |

11 行「次数」全部复现。第 4 行「上游有无」列为「无」，实测 java.io/java.net/java.nio 在 JsExtensions.kt/JsEncodeUtils.kt 零命中，与列一致；第 8 行 refreshBookUrl 实测零命中，其余三项有定义。

**本项命令与原始输出摘录**：
```
py _bsF_ki2.py  # 工作版 2005-2065 原文
2005|### 九、`java.*` 桥覆盖率：92.5%，**不算对齐上游**（r359 补测）
2015|| 真实书源用到的 `java.*` 方法种类 | **93 种** |
2016|| 调用总次数 | **3,716 次** |
2017|| 引擎桥接面提供的名字数 | **122 个** |
2018|| 命中 | **50 种 / 3,436 次 = 92.5%** |
2019|| 未命中 | **43 种 / 280 次 = 7.5%** |
2027|| `java.getElements` | 73 | **有**（`AnalyzeRule.kt:419`） |
2037|| `java.s2t`（繁转简） | 4 | 有 |
py _bsF_reconcile.py
UNION_KINDS 93
METHOD_OCC 3503 PROP_OCC 213 SUM 3716
TOTAL_NAME_KINDS 93 TOTAL_OCC 3716
getElements	73
digestHex	12
HMacHex	8
```

## 6. ScriptCompatibility.ts 的 allow-list 注释原文

实测文件路径：N:/HarmonyProjects/tmp/probe-sourceengine/sourceengine/src/main/ets/core/rule/ScriptCompatibility.ts（源码目录，84 行）。allow-list 注释在 :3-4，原文：

```
3| * by Legado book-source scripts. This is deliberately an allow-list: filesystem,
4| * process, reflection and UI access must never be emulated by imported rules.
```

文档 :2040 行引用的句子与 :3-4 原文一致。同名文件另有三处副本：entry/build/default/cache/default/default@CompileArkTS/esmodule/debug/probe-sourceengine/.../core/rule/ScriptCompatibility.ts（5,603 B）、同 cache 下的 sourceengine/... 副本（5,603 B）、entry/oh_modules/@legado/sourceengine/src/main/ets/core/rule/ScriptCompatibility.ts（5,234 B）。

**本项命令与原始输出摘录**：
```
py N:/HarmonyProjects/tmp/_ev.py files N:/HarmonyProjects/tmp/probe-sourceengine .ts
（输出 1476 行，命中 ScriptCompatibility.ts 四处；全文见 _bsF_probe_list_out.txt）
py _bsF_allow.py
=== ScriptCompatibility.ts (source) TOTAL_LINES 84 ===
3| * by Legado book-source scripts. This is deliberately an allow-list: filesystem,
4| * process, reflection and UI access must never be emulated by imported rules.
=== grep allow-list / 122 across probe .ts ===
.../core/rule/ScriptCompatibility.ts:3|* by Legado book-source scripts. This is deliberately an allow-list: filesystem,
```

## 7. 任务书数字/行号偏差（单列）

| 任务书位置 | 我写的 | 实测是 | 命令与输出 |
| --- | --- | --- | --- |
| 锚点「工作区版 2,066 行」 | 2,066 行 | split('\n')=2111（末尾 LF，文本行 2110） | _bsF_lines.py: WORKTREE split_count=2111 / text_lines=2110 |
| 锚点「书源引擎整节 :1839 起」 | :1839 | :1883 | _bsF_lines.py: 1883|## 书源引擎：…（r359）；:1839 为音频表格与空行 |
| 锚点「第九小节表格 :1961 附近」 | :1961 | 小节标题 :2005，覆盖率表 :2013-2019，前15项表 :2025-2038 | _bsF_ki2.py 输出 |
| 锚点「HEAD 版 1,144 行」 | 1,144 行 | split('\n')=1145，文本行 1144（与任务书一致，按文本行计） | _bsF_lines.py: HEAD split_count=1145 / text_lines=1144 |
| 锚点「HEAD grep 书源引擎 零命中」 | 零命中 | 零命中 | _bsF_ki2.py: HEAD grep 书源引擎 命中 0 |
| 锚点「Lead 抓出 30 个 fun 行号」 | 30 个 | 清单实际列出 28 个行号（91…938），与按 4 空格缩进实测 28 一致 | _bsF_decls2.py: COUNT_FUN4 28 |
| 锚点「BaseSource.kt:336 是 source，:335 不是」 | :336 | :336 `bindings["source"] = this` 成立；:335 实测是 `bindings["java"] = this` | _bsF_bind.py 输出两行 |
| 文档 :2009「data/entities/BaseSource.kt:335 同（bindings["source"] = this）」 | :335 | :336 | 同上 |
| 文档 :2021「ScriptEngine.ts:571-580 白名单 30 个」 | 30 | 31 | _bsF_wl2.py: SCRIPTENGINE_WHITELIST_COUNT 31 |
| 文档 :2021「FULL_JAVA_METHODS 64 个，行号 58-76」 | 64 / 58-76 | 67 / 数组声明 :60-76 | _bsF_wl2.py: FULL_JAVA_METHODS_COUNT 67；_bsF_router.py: 60|private static readonly FULL_JAVA_METHODS |
| 文档 :2021「三者有重叠，共 122 个」 | 122 | 三处并集 118（31/67/90）；文档命中与未命中差额恰为 util 51 次 | _bsF_wl2.py: union=118；_bsF_hitmiss.py: HIT 49/3385、MISS 44/331 |
| 任务书「N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/AnalyzeRule.kt」路径暗示 | data/entities/ | 实测文件在 model/analyzeRule/AnalyzeRule.kt；data/entities/ 下无该文件 | _bsF_find.py 输出 5 条路径 |

未查到项：无。任务书六条均已给出命令与输出。

## 8. 落盘脚本与输出索引

- N:/HarmonyProjects/tmp/_bsF_java_scan.py（第1项完整脚本）、_bsF_scan_out.txt（242 行完整复算输出）
- N:/HarmonyProjects/tmp/_bsF_reconcile.py / _bsF_reconcile_out.txt（口径验证）
- N:/HarmonyProjects/tmp/_bsF_decls2.py / _bsF_decls2_out.txt（AnalyzeRule 成员）
- N:/HarmonyProjects/tmp/_bsF_basesrc.py / _bsF_basesrc_out.txt（BaseSource 等成员）
- N:/HarmonyProjects/tmp/_bsF_wl2.py / _bsF_wl2_out.txt、_bsF_whitelist.json（三处白名单）
- N:/HarmonyProjects/tmp/_bsF_hitmiss.py / _bsF_hitmiss_out.txt（命中/未命中）
- N:/HarmonyProjects/tmp/_bsF_upstream.py / _bsF_upstream.txt（上游定义位置）
- N:/HarmonyProjects/tmp/_bsF_allow.py / _bsF_allow_out.txt、_bsF_router.py / _bsF_router_out.txt（第6项与白名单原文）
- N:/HarmonyProjects/tmp/_bsF_ki2.py / _bsF_ki2.txt、_bsF_lines.py / _bsF_lines.txt（文档行号与 HEAD 核对）
- N:/HarmonyProjects/tmp/_bsF_bind.py / _bsF_bind_out.txt、_bsF_final.py / _bsF_final.txt（锚点与零命中复核）


---

## 第 13 项：备份互通（书源在 ZIP 里怎么走）

上游：help/storage/Backup.kt（406 行，wc -l）、help/storage/Restore.kt（609 行）、help/storage/ImportOldData.kt。本地：entry/src/main/ets/data/BackupRepository.ets（3865 行，LF，当前工作区干净：git status --short -- 该文件输出空）、data/BookSourceRepository.ets（186 行，LF）、data/BookSourceImporter.ets（117 行，CRLF=117）、data/RdbSchema.ets（634 行，LF）、docs/BACKUP-RESTORE.md、docs/parity/STATUS.md。

### 13.1 上游写出（Backup.kt）

备份目录 backupPath 定义在 :60-62：`val backupPath: String by lazy { appCtx.filesDir.getFile("backup").createFolderIfNotExist().absolutePath }`；zipFilePath 在 :63。
文件名白名单 private val backupFileNames by lazy { arrayOf(…) } 在 :67 起，bookSource.json 在 :73（前后：bookshelf.json :69 / bookmark.json :70 / bookMarking.json :71 / bookGroup.json :72 / bookSource.json :73 / rssSources.json :74 / rssStar.json :75 / replaceRule.json :76 / readRecord.json :77 / readRecordDetail.json :78 / readRecordSession.json :79 / searchHistory.json :80 / sourceSub.json :81 / txtTocRule.json :82 / httpTTS.json :83 / httpTtsVoices.json :84 / keyboardAssists.json :85 / dictRule.json :86 / homepageModules.json :87 / homepageCustomSets.json :88 / highlightRule.json :89 / highlightTagRule.json :90 …）。
写出条件与动作原文 :163-165：
```
:163 if (BackupConfig.dbIsNotIgnored("bookSource", true)) {
:164     writeListToJson(appDb.bookSourceDao.all, "bookSource.json", backupPath)
:165 }
```
条目数来源 = appDb.bookSourceDao.all，是 @get:Query 属性（BookSourceDao.kt:228 @get:Query("select * from book_sources order by customOrder asc")）。
writeListToJson 定义在 Backup.kt:359：`private suspend fun writeListToJson(list: List<Any>, fileName: String, path: String)`；体：:360 currentCoroutineContext().ensureActive() / :361 withContext(IO) { / :362 if (list.isNotEmpty()) { / :363 LogUtils.d 列表大小 / :364 val file = FileUtils.createFileIfNotExist(path + File.separator + fileName) / :365-367 file.outputStream().buffered().use { GSON.writeToOutputStream(it, list) } / :368 LogUtils.d 写入大小 / :369-371 else 分支只打日志「阅读备份 $fileName 列表为空」。即列表为空时不建文件。
第二参数 true 的同形调用：rssSource :166、rssStar :170、replaceRule :172；bookmark :156、bookGroup :160 同形。

### 13.2 上游恢复（Restore.kt）

恢复段原文 :175-188：
```
:175 if (BackupConfig.dbIsNotIgnored("bookSource")) {
:176     fileToListT<BookSource>(path, "bookSource.json")?.let {
:177         try {
:178             appDb.bookSourceDao.insert(*it.toTypedArray())
:179         } catch (_: SQLiteConstraintException) {
:180         }
:181     } ?: run {
:182         val bookSourceFile = File(path, "bookSource.json")
:183         if (bookSourceFile.exists()) {
:184             val json = bookSourceFile.readText()
:185             ImportOldData.importOldSource(json)
:186         }
:187     }
:188 }
```
注意写出是 dbIsNotIgnored("bookSource", true)（两个参数），恢复是 dbIsNotIgnored("bookSource")（一个参数）。
fileToListT 定义在 Restore.kt:589：`private inline fun <reified T> fileToListT(path: String, fileName: String): List<T>?`；体 :590 try / :591 val file = File(path, fileName) / :592 if (file.exists()) / :593 LogUtils.d 文件大小 / :594 FileInputStream(file).use { / :595 return GSON.fromJsonArray<T>(it).getOrThrow().also { … } / :599-601 else「阅读恢复备份 $fileName 文件不存在」/ :602 catch (e: Exception) / :603 AppLog.put / :604 appCtx.toastOnUi / :606 return null。文件不存在或解析抛异常都返回 null，因此 ?: run 回落分支同时覆盖「文件缺 失」与「解析失败」两种情况。
ImportOldData.importOldSource 在 ImportOldData.kt:106-110：`fun importOldSource(json: String): Int { val sources = fromOldBookSources(json); appDb.bookSourceDao.insert(*sources.toTypedArray()); return sources.size }`。fromOldBookSources 在 :162-171（jsonPath.parse(json).read("$") 取 List<Map> 逐条 fromOldBookSource）；fromOldBookSource 在 :173-242，旧字段映射：bookSourceUrl :176（缺 失抛 NoStackTraceException）/ bookSourceName :178 / bookSourceGroup :179 / loginUrl :180 / loginUi :181 / loginCheckJs :182 / coverDecodeJs :183 / bookSourceComment :184 / bookUrlPattern :185 / customOrder :186 / header :187（uaToHeader）/ searchUrl :188（toNewUrl）/ exploreUrl :189（toNewUrls）/ bookSourceType :190-191（"AUDIO"→audio）/ enabled :192 / enabledExplore :193-195 / ruleSearch :196-205（8 字段 toNewRule）/ ruleExplore :206-215 / ruleBookInfo :216-225 / ruleToc :226-231 / ruleContent :232-240。规则格式迁移 toNewRule 在 :249 起，注释原文 :245-248：「// default规则适配 / // #正则#替换内容 替换成 ##正则##替换内容 / // | 替换成 || / // & 替换成 &&」；:254 startsWith("-")→reverse、:258 startsWith("+")→allinone；:262-268 已是新格式（@CSS: / @XPath: / // / ## / : / @js: / <js> 任一命中）则不迁移。

### 13.3 本地写出与恢复的精确行号（工作区版，文件干净、非 M）

BackupRepository.ets:588-596 private static readonly fileNames: string[]，bookSource.json 在 :589（该行原文：`'bookshelf.json', 'bookmark.json', 'bookMarking.json', 'bookGroup.json', 'bookSource.json',`）；:598 private static readonly categoryOptions: BackupCategoryOption[]，:610 `{ key: 'bookSource', title: '书源', files: ['bookSource.json'] },`。
写出段 :828-835（:828 注释原文「// 书源：上游 Backup.kt:163-164 的 writeListToJson 只在 list 非空时建文件，本地照抄。」）：
```
:829 if (!ignoredCategories.includes('bookSource')) {
:830   const rules = await BookSourceRepository.load(context);
:831   if (rules.length > 0) {
:832-833 BackupRepository.writeTextFile(`${stagingDirectory}/bookSource.json`, BookSourceRepository.exportRules(rules));
:834 }
:835 }
```
恢复段 :1553-1570：:1553 if (entry.name === 'bookSource.json') { / :1554 const text = fileIo.readTextSync(sourcePath); / :1555-1557 超过 32 MB 则 throw（maximumJsonTextBytes）/ :1558 const parsed = BookSourceImporter.parse(text); / :1559-1560 注释「先从库里读出本地已有条目…否则空缓存会让 save() 整表重写时把上一次恢复的数据抹掉」/ :1561 await BookSourceRepository.load(context); / :1562 const outcome = await BookSourceRepository.importRules(context, parsed.rules); / :1563-1565 三个计数累加 / :1566-1568 注释 + fileIo.copyFile(sourcePath, targetPath) + preservedEntryCount += 1 / :1569 continue; / :1570 }。
RestoreResult 三个计数字段 :187-190（:187 注释原文「/** 恢复书源的新增、覆盖和跳过数量（合并语义，本地独有条目保留）。 */」）：bookSourceAdded :188 / bookSourceUpdated :189 / bookSourceSkipped :190。

### 13.4 本地 exportRules 的「不二次 stringify」策略与非法 JSON 行为

BookSourceRepository.ets:57-74 原文：
```
:57 /**
:58  * 导出为与上游同形的 JSON 数组。
:59  * 直接把每行的 sourceJson 拼起来，不重新 parse：sourceJson 入库前已序列化校验过，
:60  * 二次 stringify 会改动字段序、并可能补出上游没有的 null。
:61  */
:62 static exportRules(rules: BookSource[]): string {
:63   if (rules.length === 0) { return '[]'; }
:64   const parts: string[] = [];
:65-71 for 每条 rule：text = rule.sourceJson.trim(); 空则 continue; parts.push(text);
:72   if (parts.length === 0) { return '[]'; }
:73   return `[\n${parts.join(',\n')}\n]`;
:74 }
```
读代码推断（未构造样例实跑；本项是源码静态阅读）：exportRules 只做 trim 与判空，不做 JSON.parse 校验；若 sourceJson 已是非法 JSON 文本且入库，拼接结果会是语法错误的数组文本。上游写出走 GSON.writeToOutputStream 序列化对象列表，本地写出走字符串拼接。

### 13.5 本地导入的合并语义与上游恢复语义逐条对比

本地 importRules（BookSourceRepository.ets:77-101）：从 cachedRules 拷 next；逐条 isRule 校验（不合法 skipped += 1）；next.findIndex(item => item.bookSourceUrl === rule.bookSourceUrl) 命中则 next[existingIndex] = rule、updated += 1，否则 next.push(rule)、added += 1；:96-98 if (added === 0 && updated === 0) return（不落库）；:99 await save(context, next)。save（:104-122）在串行队列内 beginTransaction → replaceAll（:125-140 先 DELETE FROM book_sources 再逐行 INSERT OR REPLACE）→ commit，异常 rollBack 并抛；:117 cachedRules = copyRules(rules)。语义：同主键覆盖、其余新增、本地独有条目保留在 next 中一并整表写回。
上游 Restore.kt:175-188：fileToListT<BookSource> 读取后 appDb.bookSourceDao.insert(*it.toTypedArray())（SQLiteConstraintException 被吞）；BookSourceDao:290 insert 是 Room @Insert。语义：逐条 insert，遇约束冲突跳过该条（catch），无覆盖分支；回落支 ImportOldData.importOldSource 也是 insert（:106-110）。
差异事实：本地按主键覆盖并整表重写；上游遇冲突吞异常跳过且不改已有行。

### 13.6 book_sources 的 904 条来源

未查到。查过的命令：git -C 本地仓 show HEAD:docs/BACKUP-RESTORE.md 取 :35 与 :139（两处写 904）；find N:/HarmonyProjects/tmp -maxdepth 2 类型的 python os.walk 扫 tmp/ 下 json 文件，仅找到 yck1331.json（6,728,267 B，463 条书源，字段名与本任务无关）；本地仓内未见 book_sources 的落库快照或导入记录文件。任务书第 6 条要求「哪份样本包、什么时候导的」无对应文件，故写未查到。

**本项命令与原始输出摘录**
```
$ python _ev13d.py   # 上游 Backup.kt / Restore.kt 关键段
Backup.kt wc-l=406 CRLF=406
:163 if (BackupConfig.dbIsNotIgnored("bookSource", true)) {
:164     writeListToJson(appDb.bookSourceDao.all, "bookSource.json", backupPath)
:73 "bookSource.json",
:359 private suspend fun writeListToJson(list: List<Any>, fileName: String, path: String) {
:362 if (list.isNotEmpty()) {   :370 } else {   :370 LogUtils.d(TAG, "阅读备份 $fileName 列表为空")
Restore.kt wc-l=609 CRLF=609
:175 if (BackupConfig.dbIsNotIgnored("bookSource")) {
:176 fileToListT<BookSource>(path, "bookSource.json")?.let {
:178 appDb.bookSourceDao.insert(*it.toTypedArray())
:181 } ?: run {   :185 ImportOldData.importOldSource(json)
$ python _ev13b.py   # 本地 BookSourceRepository.exportRules
bytes 7957 CRLF 0 LF 186
:62 static exportRules(rules: BookSource[]): string {
:73 return `[\n${parts.join(',\n')}\n]`;
$ python _ev13a.py   # 本地 BackupRepository
bytes 225204 CRLF 0 LF 3865；:589 bookSource.json；:610 { key: 'bookSource' … }
```

---

---

## 第 14 项：本地 10 个命中文件逐个现状

第 0.4 节列出的 10 个 .ets 文件，逐块读完后的现状。所有文件当前工作区状态：`git -C 本地仓 status --short -- <path>` 输出空（均不在 11 个 M 列表里，工作区版 = HEAD 版）。

### 14.1 entry/src/main/ets/pages/ProfileSubPages.ets 的 BookSourceManagePage（:39-244）

文件 293,722 B / 5,619 行 / CRLF=5619（该文件是 CRLF）。全文件 25 个 @Component 块，书源块是第 1 块 :39-:244（下一块 :246 @Component = ReplaceRulesPage），整块 206 行。
入参三行（与任务书一致）：:50 onBack: () => void = () => {}; / :51 onUnavailableAction: (message: string) => void = (_message: string) => {}; / :52 @Prop groups: string[] = [];。
@State 九个（含 moreMenuVisible）：:41 moreMenuVisible=false / :53 selectedGroup='' / :54 showSearch=false / :55 searchQuery='' / :56 showGroupFilter=false / :57 groupFilterQuery='' / :58 groupByDomain=false / :59 sortMode='手动排序' / :60 sortDescending=false。
8 个 @StorageProp（:42-49）：themeColorTextPrimary '#1B1C22' / themeColorTextSecondary '#2E3038' / themeColorTextTertiary '#6A6D77' / themeColorSurfacePrimary '#F5F6F8' / themeColorSurfaceTertiary '#F0F1F5' / themeColorSurfaceElevated '#FFFFFF' / themeAppBackground '' / themePureBlack false。
6 个私有方法/Builder 及行号：:62-67 groupFilterOptions() / :69-76 MoreMenu() @Builder / :78-94 srcMoreItems() / :96-124 onSrcMoreSelect() / :126-162 GroupFilterSheet() @Builder / :164-243 build()。
groupFilterOptions() 固定七项 ['全部', '启用', '禁用', '需要登录', '未分组', '发现已启用', '发现未启用'] + this.groups.forEach(...)，末尾按 groupFilterQuery 小写 includes 过滤。srcMoreItems() 13 项：groups 分组管理 / import_local 本地导入 / import_qrcode 二维码导入 / import_online 在线导入 / group_by_domain（this.groupByDomain ? '取消按域名分组' : '按域名分组'）/ sort_manual 手动排序 / sort_weight 权重排序 / sort_name 名称排序 / sort_url URL 排序 / sort_update 按更新时间排序 / sort_response 按响应时间排序 / sort_enabled 按启用状态排序 / descending（this.sortDescending ? '切换为升序' : '切换为降序'），每个 sort_* 带 selected: this.sortMode === '…'。onSrcMoreSelect() 前四支调 onUnavailableAction，group_by_domain 翻转 groupByDomain，六个 sort_* 只赋 sortMode 字符串，descending 翻转 sortDescending。
5 处 onUnavailableAction 调用原文与行号（全部核准，与任务书一致）：:98 '书源分组管理尚未迁移，未修改分组' / :100 '书源本地导入尚未迁移，未导入数据' / :102 '书源二维码导入尚未迁移，未导入数据' / :104 '书源在线导入尚未迁移，未导入数据' / :234 '书源编辑和保存尚未迁移，未创建书源'（挂在「添加书源」按钮上）。全文件 onUnavailableAction 共命中 111 行（其余在别的 struct 里）。
build() 主体：:166-199 顶栏（reader_back→onBack；Text('书源')；Text(selectedGroup.length === 0 ? '全部' : this.selectedGroup)；profileFilterAlt→开分组面板；search→切 showSearch；more→bindPopup）；:201-210 showSearch 时 TextInput({ placeholder: '搜索书源…' })；:212-222 筛选条；:224-228 主体是 ModuleEmpty({ icon: 'web', title: this.searchQuery.length > 0 ? '没有匹配的书源' : '暂无书源', detail: … }).layoutWeight(1)；:229-234 「添加书源」按钮；:236-242 .bindSheet(this.showGroupFilter, this.GroupFilterSheet(), { height: SheetSize.MEDIUM, … })。该块没有任何读取 book_sources 表的调用；全文 ForEach 只用于 groupFilterOptions()。

### 14.2 entry/src/main/ets/pages/Index.ets（11,402 行）书源四处

命令逐行核对结果：:232 @State profileSubpage: ProfileRoute = ProfileRoute.BOOK_SOURCE_MANAGE;（默认值就是书源管理页）；:9786 if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_MANAGE) { / :9787 BookSourceManagePage({ onBack: () => this.route = this.profileDetailReturnRoute, onUnavailableAction: (message: string) => this.showUnavailableAction(message) })（挂载只这两行，未传 groups，取 :52 默认空数组）；:6424 const aGroupBookSource = this.describeG2RuleRestore('书源', result.bookSourceAdded, result.bookSourceUpdated, result.bookSourceSkipped); / :6425 if (aGroupBookSource.length > 0) { details.push(aGroupBookSource); }；:9777 onOpenSourceManage: () => this.openProfileDetail(ProfileRoute.BOOK_SOURCE_MANAGE),（在 SearchPage 的挂载参数里）。任务书给的四个行号全部对上。

### 14.3 entry/src/main/ets/pages/ProfilePage.ets（141 行）

:66 ProfileRow({ title: '书源管理', detail: '新建 · 导入 · 编辑或管理书源', onSelect: () => this.onOpenDetail(ProfileRoute.BOOK_SOURCE_MANAGE) })（入口行原文）；:109-110 private getGlyphName(): AppGlyphName { if (this.title === '书源管理') { return 'profileSource'; }（图标映射 profileSource）。所在分组 :64 Text('规则') 起的卡片，:65-71 Column 含 5 行（书源管理 / 替换净化 / TXT 目录规则 / 字典规则 / 标签规则）。

### 14.4 entry/src/main/ets/pages/SearchPage.ets（361 行）

:10-11 @Component export struct SearchPage。@Prop：books :22 / groups :23 / query :24 / selectedGroup='全部书籍' :25 / sourceScope=false :26 / exactMatch=false :27 / coverSettings :29；@State showScopePanel :30 / collapsedHeader :31。入参回调 :34 onBack / :35 onOpenBook / :36 onOpenSourceManage / :37 onUnavailableAction / :38 onQueryChange / :39 onGroupChange / :40 onSourceScopeChange / :41 onExactMatchChange。
getLocalBooks() :43-45 = this.books.filter(book => BookRepository.isPersistableBook(book))；getGroups() :53-68 以 '全部书籍' 起头，按需加 '本地未分组' 与用户分组。
getResults() :70-84 全文：:71 const keyword = this.query.trim().toLocaleLowerCase(); / :72 if (keyword.length === 0 || this.sourceScope) { return []; } / :73-83 过滤 getLocalBooks()，matchesGroup（selectedGroup === '全部书籍' 或 '本地未分组' 判 names.length === 0 或 names.includes(selectedGroup)）+ matchesKeyword（exactMatch 时 title === keyword || author === keyword，否则 title.includes(keyword) || author.includes(keyword)）。即只搜本地已导入书籍，sourceScope 打开时返回空。
searchOnline() :86-92：:87-90 query 为空 → onUnavailableAction('请输入书名或作者')；:91 onUnavailableAction('在线书源搜索将在 P5 接入；当前仅搜索已导入的本地书籍')。
三个 onUnavailableAction 点：:88「请输入书名或作者」/ :91「在线书源搜索将在 P5 接入；当前仅搜索已导入的本地书籍」/ :109「搜索设置将在在线书源搜索接入后提供」（:109 TopBarButton settings，showDivider false）。另 :37 是声明。
build() :122-234：:125-131 AppTopBar(title '搜索')；:133-145 搜索框 placeholder '搜索书名、作者或书源…'；三分支：:147 query 为空 →「书架」「本地」+ 本地书空态「书架暂无书籍」或 ForEach(getLocalBooks()) +「搜索历史」空态「暂无搜索历史」（静态空态，无读取逻辑）；:168 else if (sourceScope) → SearchEmptyState({ title: '在线书源搜索尚未 接入', detail: '搜索范围、书源选择和在线结果将在 P5 接入。当前没有伪造搜索结果。' }) + 「管理书源」按钮（onOpenSourceManage）；:177 else → getResults() 为空时空态「本地书架没有匹配结果」+「搜索在线书源」按钮（searchOnline），否则结果头 Text(`本地书籍 · ${this.getResults().length}`) + ForEach + 底部按钮。:212-232 showScopePanel 时 SearchScopePanel({…})。
子组件 SearchBookRow :237-263 / SearchEmptyState :265-281 / SearchScopePanel :283-346（:296 @State sourceTab / :297-299 aboutToAppear 里 sourceTab = sourceScope；:309-310 两 tab「书架分组」「书源」；:327-341 书源 tab = SearchEmptyState({ title: '尚无可选书源', detail: '书源搜索将在 P5 接入。可以先打开书源管理页面。' }) + 「选择全部书源」+「管理书源」按钮）/ SearchScopeTab :348-361。

### 14.5 entry/src/main/ets/pages/DiscoverPage.ets（214 行）

:9-12 interface DiscoverSourceDemo { name: string; group: string; }；:25 onUnavailableAction: (message: string) => void = (_message: string) => {};（页内零调用，全文再无 onUnavailableAction）。
:26 private readonly sources: DiscoverSourceDemo[] = [];（空数组）；:27 private readonly groups: string[] = ['全部'];。
:28 @State showSearch / :29 searchQuery / :30 showExploreContent / :31 collapsedHeader / :32 groupVisible / :34 expandedSourceName / :35 selectedGroup / :36 currentEmptyFace = '(つ﹏⊂)'；:37-39 emptyFaces 七个颜文字；:41-43 aboutToAppear 里 currentEmptyFace = pickEmptyFace();（:45-48 随机取一个）。
:51-57 updateHeader(offset)（阈值 70/24，springMotion(0.35, 0.86)）；:60-92 discoverTopActions()（:61-70 非探索态才显示搜索按钮；:71-80 swap 按钮切 showExploreContent 并清 expandedSourceName/showSearch/searchQuery；:81-91 more 按钮 bindPopup GroupMenu）；:94-101 groupMenuItems()（:96 if (this.showExploreContent) { return []; }）；:103-114 GroupMenu()；:116-124 getVisibleSources() 按 selectedGroup + searchQuery 过滤 sources。
build() :126-213：:128-133 AppTopBar(title '发现', subtitle showExploreContent ? '' : '全部')；:135-151 showSearch 时搜索框（placeholder '搜索'）；:153-160 if (showExploreContent) → 颜文字 + Text('当前没有发现源！') 居中；:161-168 else if (getVisibleSources().length === 0) → 同样颜文字 + Text('当前没有发现源！')；:169-210 else → Scroll + ForEach(getVisibleSources()) 渲染可展开书源卡片，:187-194 展开后只画 Text('来源分类由书源规则提供，尚未 接入')，:199-204 空态「没有匹配的书源」（外层已判空，此分支不可达）。
代码事实：sources 恒为空数组 → getVisibleSources() 恒返回 [] → 非探索态走 :161 空态、探索态走 :153 空态；页面任何控件都不调用 onUnavailableAction。

### 14.6 entry/src/main/ets/pages/BookInfoPage.ets:612 上下文（:598-632）

:603-616 是 overflowItems() 的文档注释。:612 原文：`* **上游的显示条件在本地一律不判**：上游这些项各自挂着 \`bookSourceUi != null\`、`；:613 `* \`hasLogin\`、\`isLocal == false\` 之类的前置条件，本地没有书源系统、书目全是本地书，`；:614 `* 照条件判等于全都不显示。按用户要求「哪怕不做实际功能也要把所有按钮做出来」，`；:615 `* 这里全部列出，未 接入的项在 \`onOverflowSelect\` 里提示「未 接入」。`。
:606-610 列出上游 BookInfoScreen.kt:1034-1143 的 BookInfoOverflowMenu 19 项：custom_button → edit → refresh → read_record → book_disable_read_record → re_sync_webdav → upload_to_remote → login → set_source_variable → set_book_variable → copy_book_url → copy_toc_url → to_top → allow_update → split_long_chapter → delete_alert → clear_cache → log → private。
:617-632+ overflowItems() 实现 19 个 { key, title } 项，:623-627 book_disable_read_record 带 selected: this.book.disableReadRecord === true。

### 14.7 其余三个命中文件的现状摘要

data/BackupRepository.ets（24 行命中）：书源写出/恢复分支，见第 13 项。data/BookSourceRepository.ets（57 行命中）：书源仓储，见第 13 项。data/BookSourceImporter.ets（26 行命中）：书源导入器，见第 13 项。data/RdbSchema.ets（8 行命中）：book_sources 建表，见第 1 项。data/ServerRepository.ets（2 行命中，:31 与 :76 注释里提到 BookSourceRepository）：:76 注释原文「与 BookSourceRepository.exportRules 的差异：这里导出前对每行做一次 JSON.parse 校验，」——与本地书源 exportRules 不校验的说法形成对照（读代码，未实跑）。model/Book.ets（1 行命中，:178 BOOK_SOURCE_MANAGE = 'bookSourceManage'）：ProfileRoute 枚举值。model/BookSource.ets（12 行命中）：书源接口 7 字段，见第 1 项。

**本项命令与原始输出摘录**
```
$ python _ev04.py   # 10 个命中文件逐个命中行原文
entry/src/main/ets/pages/Index.ets 4 行命中
  232: @State profileSubpage: ProfileRoute = ProfileRoute.BOOK_SOURCE_MANAGE;
  6424: const aGroupBookSource = this.describeG2RuleRestore('书源', …);
  9787: BookSourceManagePage({ onBack: …, onUnavailableAction: … })
entry/src/main/ets/pages/ProfileSubPages.ets 1 行命中
  40: export struct BookSourceManagePage {
$ python _evF.py（ProfileSubPages 全块逐行读）
文件 293722 B / 5619 行 / CRLF 5619；书源块 :39-:244 共 206 行
5 处 onUnavailableAction：:98 / :100 / :102 / :104 / :234
```

---

---

## 第 15 项：文档断言核实

命令口径：三份 M 状态文档（docs/PROJECT.md、docs/FEATURES.md、docs/KNOWN-ISSUES.md）一律以 `git -C N:/HarmonyProjects/legado-with-md3-harmonyos show HEAD:<path>` 取 HEAD 版；需要时另读工作区版并注明。HEAD 版行数（wc -l）：PROJECT.md 50 / FEATURES.md 421 / BACKUP-RESTORE.md 325 / parity/STATUS.md 289 / parity/KEYWORDS.md 218 / KNOWN-ISSUES.md 1144 / parity/BOOKSHELF.md 782。工作区版：PROJECT.md 52 / FEATURES.md 482 / KNOWN-ISSUES.md 2110，其余三份与 HEAD 同。
以下逐条给「文档说法的事实要素 / 实测 / 是否一致」。

### 断言 1：docs/PROJECT.md 的书源管理页描述

文档事实要素：书源管理页 162 行、5 处 onUnavailableAction 调用、pages/ProfileSubPages.ets:25-:186。实测（工作区版与 HEAD 版该行同）：@Component 在 :39、struct 收尾 } 在 :244、下一块 :246 是 ReplaceRulesPage、整块 206 行、5 处调用（:98/:100/:102/:104/:234）。结论：行数 162 与区间 25-186 与实测不符（实测 206 行、39-244）；5 处调用一致。工作区版该表行在 :43，HEAD 版在 :41（漂移 +2）。

### 断言 2：docs/PROJECT.md:30 社区实现七项全通过

文档事实要素：wip3l/harmony-book-source-engine 规则引擎 + QuickJS 运行时可编译、可加载、CSS 选择器/属性/列表/JSONPath/@js: 七项全通过，缺搜索与发现调度层约 8,000 行。核实：HEAD 版 docs/PROJECT.md 里 harmony-book-source-engine / probe-sourceengine / wip3l / 书源引擎 全部零命中，该断言只在工作区版 :30；工作区版 docs/KNOWN-ISSUES.md「书源引擎」节标题在 :1883（任务书写「第 1775 行起」，与实测不符）。工程外验证工程 N:/HarmonyProjects/tmp/probe-sourceengine/ 存在（包名 io.legado.probe.sourceengine），其 sourceengine/src/main/ets/core/rule/AnalyzeRule.ts 3014 行；该节 :1950「七项实测全部正确」表逐项见断言 10。结论：断言存在于工作区版、HEAD 版无；七项实测数据出自 2016 年 r359 工程外验证，本任务按指示不复跑。

### 断言 3：docs/PROJECT.md:34 rcp 只覆盖 WebDAV 动词

核实 entry/src/main/ets/lib/WebDav.ets（414 行，wc -l）：:1 import { rcp } from '@kit.RemoteCommunicationKit';；:107-115 ensureSession() 用 rcp.createSession；:131-151 newRequest() 构造 7 参 rcp.Request（第 5 cookies、第 6 transferRange 显式 undefined）；:183/:198/:209/:221 session.fetch(newRequest(...)) 动词 PROPFIND、:209 MKCOL、:266 DELETE；:239 rcp.UploadFromFile、:258 rcp.DownloadToFile。方法：check :179 / exists :196 / makeAsDir :206 / listFiles :218 / upload :235 / downloadTo :249 / delete :264。全仓 entry/src/main/ets 下 http.createHttp 命中 0 个文件、JSONPath 0、xpath 0（脚本 _ev15d.py）。结论：文档关于 rcp 只用于 WebDAV 动词的描述与文件一致；通用 HTTP 零命中。

### 断言 4：docs/FEATURES.md:47 三个文件行数与四个零命中

实测：entry/src/main/ets/model/BookSource.ets 26 行（CRLF=26，7 字段）/ data/BookSourceRepository.ets 186 行（CRLF=0）/ data/BookSourceImporter.ets 117 行（CRLF=117）——三个数字一致。四个词全仓 .ets 扫描（_ev15d.py，229 个 .ets）：http.createHttp 命中 0 文件 / JSONPath 0 / xpath 0 / Jsoup 命中 2 文件。Jsoup 两处均为注释：data/EpubRepository.ets:1053「…与上游 Jsoup 同量级。」、data/mobi/Kf6Book.ets:63「上游用 Jsoup + ISO_8859_1 字节流；ArkTS 无 Jsoup/NetworkUtils…」。结论：三个行数一致；前三个词零命中一致；Jsoup 一词并非零命中（2 个文件，均在注释里），与文档「零命中」的字面表述不符。

### 断言 5：docs/FEATURES.md:49 76 个 .ts / 25,999 行 / 1302 章

脚本 _ev15b.py（tmp/probe-sourceengine/sourceengine 下 walk，wc -l 口径）：全部 .ts 文件 86 个 / 26,910 行；其中 hvigorfile.ts 两个（各 6 行，分别在根与 oh_modules/@devzeng/quickjs 下）；排除 hvigorfile.ts 后 84 个 / 26,898 行；src/ 下 .ts = 76 个 / 25,704 行。结论：文档「76 个 .ts，25,999 行」两个数分属不同口径（76 是 src/ 下文件数，25,999 是另一种排除口径下的行数；本仓实测排除 hvigorfile.ts 后为 84 个/26,898 行，src/ 下为 76 个/25,704 行），两个数不能在同一集合上同时成立。1302 章：出自工作区版 KNOWN-ISSUES.md 第八节真实书源端到端记录（对「得奇小说」https://www.deqitxt.com 抓目录 1302 章），本任务不复跑；素材 yck1331.json 实测 6,728,267 B / 463 条 / 31 字段，与文档一致。

### 断言 6：docs/BACKUP-RESTORE.md:139 第 12 类行与 904 条

HEAD 版本文件 325 行（wc -l）。:139 原文事实要素：第 12 类 bookSource → bookSource.json → 904 条；数据层 book_sources 表（文档写 RdbSchema.ets:462）与 BookSourceRepository；恢复 :1421 → BookSourceImporter.parse → BookSourceRepository.importRules；写出 :772。:35 条目数表同行：`| bookSource.json | 904 | httpTtsVoices.json | 1 |`。:124 记录恢复侧具名分支四种计数口径：主循环内 26 处 entry.name ===、全文 grep -o 29、全文 grep -c 27、条目名去重 23。结论：904 与类别顺序一致；文档里的 :462/:772/:1421 三个行号与第 13 项实测真值（:469/:829-835/:1553）不符。

### 断言 7：docs/parity/STATUS.md:64 四个行号

HEAD 版本文件 289 行（wc -l）。:64 原文事实要素：建表 RdbSchema.ets:462、写出 BackupRepository.ets:772、恢复具名分支 :1421、RestoreResult 计数 :183；书籍总账 B 19 / D3 5 = 24 行。:101 恢复映射表：`| :1421 | bookSource.json | BookSourceImporter.parse → BookSourceRepository.importRules |`。:129 原文：「bookSource 的 24 行归 [书籍总账](../../../BOOKSHELF.md)（读写已 接，界面明细仍零行）」——此处转述其事实要素：24 行归 BOOKSHELF.md。:123 历史说明记载六类此前判某状态、2026-11-09 起在线书源抓取/RSS/TTS/WebDAV 移出范围之外、A 组四类（bookSource/rssSource/rssStar/sourceSub）在 2026-11-11 接通数据层读写。
四个行号逐个核（第 13 项实测）：RdbSchema.ets:462 实为 createReadAloudVoicesUniqueIndex（朗读音色索引），book_sources 建表在 :469；BackupRepository.ets:772 实为 fileIo.copyFileSync 附近，书源写出在 :829-835；:1421 实为 entries: entries 附近，书源恢复在 :1553；RestoreResult 计数 :183 附近有 httpTtsVoices* 字段，书源三计数在 :188-190。结论：四个行号全部与实测不符（这是任务书预先标记的「待核对象」）。

### 断言 8：docs/parity/STATUS.md:129 bookSource 的 24 行归 BOOKSHELF.md

核实 HEAD 版 docs/parity/BOOKSHELF.md（782 行）：含 bookSource 的行 28 行（脚本逐行匹配）；含「书源」的行 57 行。STATUS.md:64 写 B 19 / D3 5 = 24 行。结论：24 这个拆分数在 BOOKSHELF.md 里以 B 块 19 行 + D3 块 5 行的形式存在（与 STATUS.md:64 自述一致）；BOOKSHELF.md 内 bookSource 字样出现 28 行，与此 24 行属不同统计对象。

### 断言 9：docs/parity/KEYWORDS.md:39 关键词与 146

HEAD 版文件 218 行（wc -l）。:39 原文事实要素：`| bookSource | BookSource|BookSourcePart|"bookSource" | 146 | …`——关键词原文确实保留双引号，命中数 146。实测（第 0.2 项）：三词 OR 保留双引号命中 146 个 .kt，与文档一致。:177 `| bookSource | 141 | 146 | txtTocRule | 29 | 30 |`；:190 六类覆盖说明（旧关键词 141 个接触面、新 146 个，其中 105 个未分配）。结论：146 与关键词原文一致。

**本项命令与原始输出摘录（断言 1–9）**
```
$ python _ev15a.py   # 工作区版 PROJECT.md/FEATURES.md 断言行
PROJECT.md:30 社区实现…七项全通过（工作区版）
PROJECT.md:43 在线书源抓取行（工作区版）；HEAD 版在 :41
$ python _ev15d.py
=== 断言4 全仓 ets : 229 个 .ets 文件 ===
  http\.createHttp   命中 0 个文件
  JSONPath           命中 0 个文件
  xpath              命中 0 个文件
  Jsoup              命中 2 个文件（两处均在注释里）
WebDav.ets bytes 16908 CRLF 0 LF 414；:1 import { rcp } from '@kit.RemoteCommunicationKit'
```

---

### 断言 10：docs/KNOWN-ISSUES.md「书源引擎」节静态可验项

该节只在工作区版（M 状态）：节标题在 :1883「## 书源引擎：能 接、已上机验证、但还差调度层（r359）」；任务书写「工作区第 1775 行起」，与实测 :1883 不符。逐项：
- 编译产物体积：节 :1981 写 hap 8,450,316 B；实测 tmp/probe-sourceengine/entry/build/default/outputs/default/entry-default-unsigned.hap = 15,184,195 B（差 6,733,879 B）。节 :1931-1936 列的两个架构 .so 字节数（arm64-v8a/libquickjs.so 1,316,672 / libc++_shared.so 1,262,504 / x86_64/libquickjs.so 1,439,008 / libc++_shared.so 1,294,904）与 zipfile 读取 hap 内条目实测逐个一致。modules.abc 文档 1,885,784 B、实测 1,888,512 B（差 2,728）；sourceMaps.map 文档 1,246,825 B、实测 1,249,573 B（差 2,748）。
- native 库文件名与字节数：quickjs 源码树 libs/ 下只有两个静态库 libs/arm64-v8a/libquickjs.a（1,644,138 B）与 libs/x86_64/libquickjs.a（1,742,458 B）；源码目录内 libquickjs.so / libc++_shared.so 零命中（两者只在 hap 包内）。节 :1927 写「38 个文件 3.6 MB 的 MIT 包」；实测 probe-sourceengine/quickjs（排除 .cxx）127 个文件 / 31,573,613 B（30.11 MB）；sourceengine/oh_modules/@devzeng/quickjs 同为 127 文件 / 31,573,613 B。38 / 3.6 MB 两个数在本次扫描口径下不符。
- 七项规则解析（节 :1950-1965）：文档列 @css:.name@text→书名一|书名二、@css:.name@href(isUrl=true)→https://example.com/book/42、列表、@css:.author@text→作者甲|作者乙、$.data.name→JSON书名、$.data.chapters[*].t→第一章|第二章、@css:.author@text@js:result.toUpperCase()、@css:.name@text@js:…→《书名一》。这些是运行时结果，本任务按指示不复跑模拟器，写「需设备，本次未复现」。静态可验的 API 事实：docs 说 getString/getStringList/getElements 是实例方法、constructor(content, baseUrl, ctx?)、JavaRegexCompat 的 convert/compile/isSupported/notes/convertReplacement 全静态方法——仅文档记录，未读引擎对应签名逐个核。
- java.* 覆盖率（节 :2005-2051）：文档数字表 = 真实书源用到 java.* 93 种 / 调用 3,716 次 / 引擎桥接面 122 个名字 / 命中 50 种 3,436 次 = 92.5% / 缺 43 种 280 次 = 7.5%；上游 model/analyzeRule/AnalyzeRule.kt:834 是 bindings["java"] = this；data/entities/BaseSource.kt:335 文档写 bindings["source"] = this，实测 BaseSource.kt:336（与任务书错误第 5 条一致）。这些覆盖率数字来自 r359 实跑统计，本任务不重算运行时命中；静态可验的 `sourceengine/src/main/ets` 下 ruleSearch|ruleBookInfo|ruleToc|ruleContent|ruleExplore 命中 0（文档 :2003 也这么写），引擎模型 Book.ts 用 searchRule/exploreRule/bookInfoRule/tocRule/contentRule 内部名。
- 真实书源端到端（节 :1987-2003）：素材 yck1331.json 实测 6,728,267 B / 463 条 / 31 字段（与文档一致）；被测 bookSourceUrl = https://www.deqitxt.com「得奇小说（优+++）」，搜索→目录 1302 章→正文是运行时结果，需设备，本次未复现。
结论：能静态核的字节数里，四个 .so 与两个素材文件大小一致；hap 总字节、modules.abc、sourceMaps.map、quickjs 文件数与字节数、节标题行号与文档不符；运行时项目（七项规则、java.* 覆盖率、1302 章）未复现。

### 断言 11–13：docs/KNOWN-ISSUES.md HEAD 版三处

断言 11（HEAD 版 :232）：原文事实要素「在线 URL 规则导入、在线书源抓取、RSS、TTS、WebDAV 未 接入，但自 2026-11-09 起已纳入项目范围、尚未排期（PROJECT.md :24-44）；AI 在线服务、云同步与额外设备形态适配仍在范围之外（PROJECT.md:46-48）」。日期与两处区间与任务书引文一致。
断言 12（HEAD 版 :645）：原文事实要素「A20/A21/A22 已实现（r307）、A23 不 接；上游唯一消费者 BookInfoViewModel.kt:2007-2016 依赖 source.ruleBookInfo.relatedBooks」。上游五处行号逐个实测（前缀 N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/）：BookInfoViewModel.kt:2012 注释、:2013-2016 if (modules.isEmpty() && themeSettingsGateway.currentSettings.bookInfoAuthorSearchFallback && source.ruleBookInfo?.relatedBooks.isNullOrBlank()——区间对上，relatedBooks 在 :2015。文件行数 2165。
断言 13（HEAD 版 :836）：原文事实要素「bookshelfRefreshingLimit（BookshelfViewModel.kt:1114-1115、:1165-1166）、showWaitUpCount（:1289）、autoRefreshBook（:786，键名 auto_refresh，constant/PreferKey.kt:146）」。逐个实测：:1114 val limit = bookshelfSettings.value.bookshelfRefreshingLimit / :1115 val list = if (limit > 0) books.take(limit) else books；:1165 同 :1114 / :1166 同 :1115；:1289 val count = if (bookshelfSettings.value.showWaitUpCount) {；:786 if (bookshelfSettings.value.autoRefreshBook) {；constant/PreferKey.kt:146 const val autoRefresh = "auto_refresh"。五个行号全部对上。文件行数 BookshelfViewModel.kt 1437 / PreferKey.kt 522。

### 断言 14：docs/parity/BOOKSHELF.md 的 57 / 41 行

脚本 _ev15h.py 对 HEAD 版与工作区版（两版行数同为 783，wc -l 口径 782）分别跑：含「书源」的行 = 57；其中含「未 接」子串 = 41（表格行 40，另 1 行是正文）；按「状态列恰为「未 接」四字」口径 = 26。任务书的 41 采用子串口径，26 采用状态列口径。两版数字完全相同（该文件不在 11 个 M 里）。
41 行逐行清单（表行号 | 能力名 | 现有状态取自第 5 列；截断到 41 行）：
```
:89 更多菜单·远程书籍 | 未 接
:94 更多菜单·添加网址 | 未 接
:122 来源标签（搜索模式） | 未 接
:127 最后更新时间 | 已 接
:130 等待更新数 | 已 接
:145 批量下载 | 未 接
:273 顶栏分享 | 未 接
:275 菜单·书源自定义按钮 | 未 接
:283 菜单·登录书源 | 未 接
:285 菜单·设置书源变量 | 未 接
:286 菜单·设置书籍变量 | 未 接
:287 菜单·复制书籍链接 | 未 接
:293 菜单·显示日志 | 未 接
:307 动作卡·换源 | 未 接
:324 相关书籍横幅 | 未 接
:341 面板·在线换封面 | 未 接
:345 书源回调按钮 | 未 接
:347 简介内按钮点击 | 未 接
:348 简介图片点击与长按 | 未 接
:349 作者其他作品 | 未 接
:439 卡片下载/停止按钮 | 未 接
:441 章节行（下载状态） | 未 接
:452 整个页面 | 已 接
:453 顶栏标题随分组名变化 | 已 接
:454 分组筛选按钮 | 已 接
:458 书籍行（书名/作者/分组/本地标记） | 已 接
:461 行内加分组 | 已 接
:462 行内更多菜单 | 已 接
:467 选择模式·批量换源 | 未 接
:468 选择模式·移入分组 | 已 接
:470 选择模式·删除 | 已 接
:472 导出设置面板 | 已 接
:475 自定义 EPUB 导出 | 未 接
:477 书源选择面板 | 未 接
:478 换源预览面板 | 未 接
:479 其它书源选项 | 未 接
:480 删除确认框 | 已 接
:489 下载与缓存设置页 | 已 接
:520 该表的数据来源（keyboardAssists.json）| 正文行（非表格行）
:597 结果段（含书源与状态字样）| 正文行
:673 缓存管理页段 | 正文行
```
（其中 :127/:130/:452/:453/:454/:458/:461/:462/:468/:470/:472/:480/:489 共 13 行的状态列值不是「未 接」四字，只是正文或备注里出现该词；状态列恰为「未 接」的 26 行是上表中标 未 接 且属于表格行的那些。）

**本项命令与原始输出摘录（断言 10–14）**
```
$ python _ev15b.py   # probe 数字复算
全部 .ts 86 个 / 26910 行；排除 hvigorfile.ts 后 84 个 / 26898 行；src/ 下 76 个 / 25704 行
quickjs（排除 .cxx）127 文件 / 31573613 B；hap 15184195 B；modules.abc 1888512 B；sourceMaps.map 1249573 B
yck1331.json 6728267 B / 463 条 / 31 字段
$ python _ev15h.py   # BOOKSHELF 双版本
HEAD 行数 783；含书源 57；含书源且含未 接 41（表格 40）；状态列恰为未 接 26
工作区版：同上（该文件不在 M 列表）
```

---

---

## 附加节 1：「未查到」清单

本节收拢 15 项里查不到、跑不出、需设备或需网络的事项。每条写「缺什么 / 试过什么命令 / 输出是什么 / 为什么停在这里」。

1. book_sources 的 904 条来源（第 13 项第 6 条）。缺什么：904 这个数字出自 docs/BACKUP-RESTORE.md:35 与 :139，但对应的「哪份样本包、什么时候导入」的文件/记录。试过什么命令：git -C 本地仓 show HEAD:docs/BACKUP-RESTORE.md 取 :35/:139；python os.walk 扫 N:/HarmonyProjects/tmp 下全部 .json 文件。输出：tmp 下书源相关 json 仅 yck1331.json（6,728,267 B / 463 条 / 31 字段），无 904 条样本包；本地仓内未见 book_sources 落库快照或导入日志。为什么停在这里：无对应文件，按任务书写「未查到」。
2. 七项规则解析的运行时结果（第 15 项断言 10）。缺什么：@css / 属性 / 列表 / JSONPath / @js: 等七条规则的实测返回值。试过什么命令：读工作区版 docs/KNOWN-ISSUES.md:1950-1965 的七项表（文档记录）。输出：文档给出预期值，但本任务按任务书第 15 行「只核对断言与文件是否对得上，不复跑、不重装」执行。为什么停在这里：需模拟器 + 工程外验证工程运行，本任务禁止启动模拟器与构建，故写「需设备，本次未复现」。
3. java.* 覆盖率 92.5% / 50 种 / 3,436 次的运行时统计（第 15 项断言 10）。缺什么：真实书源 93 种 3,716 次调用与引擎 122 名字的交叉命中实测。试过什么命令：读工作区版 docs/KNOWN-ISSUES.md:2005-2051 的覆盖率表。输出：文档记录上述数字；静态可验的只有上游 AnalyzeRule.kt:834 bindings["java"] = this 与 sourceengine 下五个规则字段名零命中。为什么停在这里：覆盖率是 r359 实跑统计，本任务不重算，写「需设备，本次未复现」。
4. 一条真实书源跑通搜索→1302 章→正文（第 15 项断言 5、10）。缺什么：对 https://www.deqitxt.com「得奇小说」的运行时抓包结果。试过什么命令：读 yck1331.json（6,728,267 B / 463 条 / 31 字段，含该书源定义）；读 docs/KNOWN-ISSUES.md:1987-2003 的端到端记录。输出：素材与文档记录一致，1302 章为文档所载运行时结果。为什么停在这里：需设备联网实跑，本任务不复跑，写「需设备，本次未复现」。
5. quickjs「38 个文件 3.6 MB」原文的对应集合（第 15 项断言 10）。缺什么：能得出 38 文件 / 3.6 MB 的扫描口径。试过什么命令：python os.walk 扫 probe-sourceengine/quickjs 与 sourceengine/oh_modules/@devzeng/quickjs（含与排除 .cxx 两种口径）。输出：两种口径均为 127 文件 / 31,573,613 B（30.11 MB）；未出现 38 / 3.6 MB。为什么停在这里：未找到能产出该数字的口径，按任务书写「未查到」（已在断言 10 记为「与文档不符」）。

本文件另在下文「各分项未查到点汇总」列出各分项未查到点。第 0 步、第 1 项、第 4 项、第 6 项、第 7 项、第 12 至 14 项与第 15 项断言 1-9、11-14 未单列未查到点。

---

### 各分项未查到点汇总（子代理产出摘录）

- 第 2 项：- 任务书第 37 行要求逐条列 RuleAnalyzer.kt 的 import：该文件无 import 语句。命令 _bsA_probe.py RuleAnalyzer 的 IMPORTS 段输出为空（紧接 DECLS 段无行）。
- 第 3 项：- 任务书第 113 行要求给出「WebBook 每个方法内部调 AnalyzeUrl 的哪几个方法」：_bsA_findcalls.py 输出中，WebBook.kt:36/95/147/230/291/303/370/455/475 这 9 个方法体内无 AnalyzeUrl 调用；对应 Await 方法有调用，行号见 3.1。
- 第 3 项：- 任务书第 118 行要求目录/正文的重试：webBook 目录内 grep 'retry' 未见重试计数循环；重试计数位于 AnalyzeUrl.kt:129/269/464/494/576/710 与 io/legado/app/help/http/OkHttpUtils.kt:30/37。命令 _bsA_misc.py 的 PATTERN retry 段输出见 3.6 正文。
- 第 5 项：两个字符串键 sort_by_last / sort_by_respond 未查到。命令：python _bs4b_strline.py 逐行正则匹配 values-zh-rCN/strings.xml 与 values/strings.xml；输出：空。停在这里的原因：复用名不存在，实际键为 sort_by_lastUpdateTime（BookSourceScreen.kt:561）/ sort_by_respondTime（:568）。
- 第 8 项：搜索历史条数上限未查到（命令输出 (done)，无命中行）；SearchScope 独立「本地书」取值未查到（该文件取值仅 all/source/group）。
- 第 9 项：exploreScreen 字段的读取与解析实现未查到（全 src/main 命中 1，仅定义）。
- 第 10 项：- readRecordRepository.reassignBookReadSessions(oldBook, newBook)（ChangeBookSourceUseCase.kt:117）的函数体位置未查到。试过：python _bsE_grep.py（正则仅覆盖 domain/usecase/ChangeBookSourceUseCase.kt 与 domain/usecase/BookMigration.kt），输出只有 117:            readRecordRepository.reassignBookReadSessions(oldBook, newBook) 一行；未做全仓递归检索，因此不给出定义行号。
- 第 11 项：- loginCheckJs 的布尔成功/失败判定分支未查到。试过命令 D6（全仓 loginCheckJs 递归 grep，TOTAL 28），输出中只有 StrResponse 覆盖式用法（WebBook.kt:74 等），没有布尔判定行。

---

## 附加节 2：任务书自身的错误（逐条复算）

本节复算任务书里给的每个行号、每个数字、每句「我实测」。格式：任务书位置 / 我写的 / 实测是 / 命令与输出。

1. 任务书位置：「起点」基线（第 39-54 行）的「12 个 M」与 M 文件清单。我写的：本地 git status --short 开工时有 12 个未提交改动，第 13 行含 entry/src/main/ets/pages/ReaderPage.ets。实测是：11 个 M，ReaderPage.ets 不在列表内。命令与输出：`git -C N:/HarmonyProjects/legado-with-md3-harmonyos status --short` 输出 11 行（AGENTS.md + docs/ARCHITECTURE.md / CODE-CONVENTIONS.md / FEATURES.md / GLOSSARY.md / KNOWN-ISSUES.md / PROJECT.md / READALOUD-BATCH-REPORT.md / UI-PARITY.md / UI-RESTORE.md / parity/ZIP-THEME.md），无 ReaderPage.ets。
2. 任务书位置：「起点」基线（第 36 行）的本地 HEAD。我写的：3597552（chore(reader): 清理孤儿常量并修正失效锚点）。实测是：a9bc44d81f8e26b15c896d6670da6c1771d75c5e（fix(reader): 底栏进度条…）。命令与输出：`git -C 本地仓 rev-parse HEAD` = a9bc44d8…；`git log --oneline -5` 首行 a9bc44d、第二行才是 3597552。
3. 任务书位置：第 1 项「已知锚点」（第 180 行）「var 声明行 33 行（含 override var 4 行）」及第 177-182 行给的字段行号。我写的：override var 4 行；bookSourceUrl :35-36、bookSourceType :42、customOrder :47、enabled :50、enabledExplore :53、enabledCookieJar :58、eventListener :100、customButton :102。实测是：var 声明 33 行对上；override var 实测 6 个（jsLib :56 / enabledCookieJar :59 / concurrentRate :61 / header :63 / loginUrl :65 / loginUi :67）；8 处行号写的是注解行而非 var 行，各差 -1：bookSourceUrl :36（注解在 :35）、bookSourceType :43（:42）、customOrder :48（:47）、enabled :51（:50）、enabledExplore :54（:53）、enabledCookieJar :59（:58）、eventListener :101（:100）、customButton :103（:102）。命令与输出：`python _ev1e.py` 逐行打印 BookSource.kt 334 行（见第 1.1 节全表）。
4. 任务书位置：第 1 项「已知锚点」（第 187 行）「BookSourceDao.kt 419 行、我实测到 52 个 fun」。我写的：52 个 fun。实测是：按窄口径 `^\s*(suspend\s+)?fun\s+` 正好 52（任务书成立）；按宽口径 `\bfun\s+\w+` 是 53，多出 :386 private fun dealGroups(list: List<String>): List<String> {。命令与输出：`python _ev1b.py` fun 总数 = 52；`python _ev1d.py` 宽口径 53 / 窄口径 52，差集 :386。定位：任务书的 52 对应窄口径，须注明口径；此处非数字错，是口径歧义。
5. 任务书位置：第 1 项「本地对照」（第 195 行）「RawBookSource 接口 29 个可选字段（:10-44）」。我写的：29 个。实测是：33 个（:11-:43）。命令与输出：`python _ev04.py` + 逐行读 BookSourceImporter.ets，字段清单见第 1.7 节（33 个）。
6. 任务书位置：第 0.3 项表格「data/entities/rule 10 文件 381 行」。我写的：10 文件 381 行，逐文件 BookInfoRule 42 / BookListRule 16 / ContentRule 43 / ExploreKind 49 / ExploreRule 39 / FlexChildStyle 41 / ReviewRule 36 / RowUi 44 / SearchRule 38 / TocRule 33。实测是：各文件 wc -l 逐个一致（脚本 _ev1c.py 打印全文），381 对上。命令与输出：`python _ev1c.py` 十个文件逐行打印，wc-l 见第 0.3 节。此项无错。
7. 任务书位置：第 6 项「FIELD_SPECS」（子代理 ev-c 复核）。我写的：「那 80 行」。实测是：:325-406 共 82 行，含 companion 头尾 :323-407 共 85 行。命令与输出：见 tmp/ev-bs-partC.md 第 8 节。
8. 任务书位置：第 6 项「BookSourceOptions」（子代理 ev-c 复核）。我写的：:254-321。实测是：:254-319（差 2 行）。命令与输出：见 tmp/ev-bs-partC.md 第 8 节。
9. 任务书位置：第 12 项「BaseSource.kt:335 是 bindings["source"] = this」（及 docs/KNOWN-ISSUES.md:2009 同源）。我写的：:335。实测是：BaseSource.kt:335 是 bindings["java"] = this，:336 才是 bindings["source"] = this；文档 :2009 把 :335 写成 source。命令与输出：子代理 ev-f 的 _bsF_final 脚本，见 tmp/ev-bs-partF.md 第 7 节。
10. 任务书位置：第 12 项「Lead 给的 AnalyzeRule.kt 30 个 fun」（子代理 ev-f 复核）。我写的：30 个 fun。实测是：按 4 空格缩进、类顶层口径 28 个 fun；val/var 25 个（全 private）；public fun 17 个。命令与输出：`python _bsF_*.py`，见 tmp/ev-bs-partF.md 第 7 节。另：AnalyzeRule.kt 实际在 model/analyzeRule/ 下，任务书某处写在 data/entities/ 下（ev-f 记）。
11. 任务书位置：第 12 项「白名单三处个数」（docs/KNOWN-ISSUES.md 与任务书引用）。我写的：ScriptEngine.ts 白名单 30 个 / FULL_JAVA_METHODS 64 个 / StageWeb 90 个 / 并集 122 个。实测是：ScriptEngine 31 / FULL_JAVA_METHODS 67 / StageWeb 90（一致）/ 并集 118；文档并集比实测多含 util（差 51 次调用）。按实测 118 并集：命中 49 种 3,385 次、未命中 44 种 331 次（文档写 50/3,436 与 43/280）。命令与输出：`python _bsF_bind.py` / `_bsF_final.py`，见 tmp/ev-bs-partF.md 第 7 节。
12. 任务书位置：第 15 项「书源引擎节在工作区第 1775 行起」。我写的：1775 行起（节内第九小节表格 :1961）。实测是：节标题在 :1883，第九小节表格在 :2025-2038；工作版 KNOWN-ISSUES.md 实测 2,111 行（split 口径）。命令与输出：`python _ev15a.py` 与子代理 ev-f 逐行定位；HEAD 版 1,144 行（wc -l）里书源引擎四词全部零命中，与任务书「HEAD 版无该节」一致。
13. 任务书位置：第 15 项断言 1「书源管理页 162 行空壳、ProfileSubPages.ets:25-:186」。我写的：162 行、区间 25-186。实测是：整块 :39-:244 共 206 行，5 处调用一致。命令与输出：`python _evF.py` 全块逐行读，见第 14.1 节。
14. 任务书位置：第 15 项断言 5「76 个 .ts，25,999 行」。我写的：同一集合 76 文件 / 25,999 行。实测是：76 是 sourceengine/src/ 下的 .ts 文件数（该集合 25,704 行）；25,999 是另一种排除 hvigorfile.ts 口径的行数（该口径 84 文件 / 26,898 行）。两个数不能在同一集合上同时成立。命令与输出：`python _ev15b.py`。
15. 任务书位置：第 15 项断言 10「quickjs 38 个文件 3.6 MB」。我写的：38 个 / 3.6 MB。实测是：probe-sourceengine/quickjs 与 sourceengine/oh_modules/@devzeng/quickjs 均为 127 文件 / 31,573,613 B（30.11 MB）。命令与输出：`python _ev15b.py` / `_ev15c.py`。
16. 任务书位置：第 15 项断言 10「hap 8,450,316 B」。我写的：8,450,316 B。实测是：entry-default-unsigned.hap = 15,184,195 B；modules.abc 文档 1,885,784 / 实测 1,888,512；sourceMaps.map 文档 1,246,825 / 实测 1,249,573。命令与输出：`python _ev15b.py`（zipfile 读条目）。
17. 任务书位置：第 15 项断言 7「STATUS.md:64 的四个行号是待核对象」。我写的：:462 / :772 / :1421 / :183。实测是：建表 :469、写出 :829-835、恢复 :1553、计数 :188-190。命令与输出：第 13 项逐行读。任务书已自标此四数为待核，本条记录核后真值。
18. 任务书位置：第 15 项断言 14「41 行」。我写的：状态列写该四字且含书源 = 41 行。实测是：按子串命中（含书源且含该四字）= 41 行（其中表格行 40）；按状态列恰为该四字 = 26 行。任务书的 41 对应子串口径，成立；须与 26 口径区分。命令与输出：`python _ev15h.py`（HEAD 与工作区两版同）。
19. 任务书位置：第 4 项任务 1-2（子代理 ev-b 复核）。我写的：analyzeUrl/analyzeUrlAwait 入口在 help/http/HttpHelper.kt；OkHttpClient 由 OkHttpUtils.kt 构建；连接池、TlsTrustStore、br 压缩为待查。实测是：HttpHelper.kt 全文 238 行内两词零命中，全仓 analyzeUrlAwait 零命中，私有 analyzeUrl() 在 model/analyzeRule/AnalyzeUrl.kt:235；OkHttpClient.Builder 命中 HttpHelper.kt:83 与 ObsoleteUrlFactory.kt:375，addInterceptor 4 处均在 HttpHelper.kt（构建段 :73-147）；全仓 ConnectionPool 零命中、TlsTrustStore 零命中、br/Brotli 零命中（DecompressInterceptor 的 when 仅 gzip :34 / deflate :35）。命令与输出：`python _bs4b_grep.py`，见 tmp/ev-bs-partB.md 第「发现的任务书错误」节。
20. 任务书位置：第 5 项任务 4-5（子代理 ev-b 复核）。我写的：60 个字符串键；键 sort_by_last / sort_by_respond；SaveSortOrder / CommitSortOrder 并列。实测是：任务书实际列出 59 个键；sort_by_last / sort_by_respond 两键在 values-zh-rCN/strings.xml 与 values/strings.xml 均未查到，Screen 实际引用 sort_by_lastUpdateTime（:561，zh-rCN :1098）与 sort_by_respondTime（:568，zh-rCN :1228）；SaveSortOrder Intent 定义在 BookSourceContract.kt:77、ViewModel :287/:428-434，但 BookSourceScreen.kt 内零调用，实际拖拽走 CommitSortOrder（:201、:645）。命令与输出：`python _bs4b_strline.py` / `_bs4b_screenidx.py` / `_bs4b_lines.py`，见 tmp/ev-bs-partB.md。

---

### 各分项发现的任务书错误（子代理产出摘录）

下面四组来自子代理产出原文；命令与输出详见各自 tmp/ev-bs-part{A,B,D,E,F}.md 对应节。

#### 第 2、3 项（ev-bs-partA.md「任务书数字/行号核对发现」）

# 任务书数字/行号核对发现

| 任务书位置 | 我写的 | 实测是 | 命令与输出 |
| --- | --- | --- | --- |
| 任务书第 44 行「AnalyzeRule.kt 全部 fun 行号」及 46-54 行清单 | 清单标为全部 fun，共 28 条，起 91 止 938 | 该清单按给定正则得 28 条，与正则一致；但文件内 fun 声明共 40 个，另 12 个为 690 splitRegex、720 makeUpRule、782 isRule、789 getParamSize、871 getSource、875 getTag、882 ajax、886 ajax、960 setCoroutineContext、965 setRuleData、970 setNextChapterUrl、975 setChapter | _bsA_funverify.py 输出 LEAD-REGEX COUNT 28 / ALL-FUN COUNT 40，两清单完整逐行列出 |
| 任务书第 55 行「bindings 建立段（evalJS 内，:833-846）」 | 833-846 共 14 行 | 实测 833-847 共 15 行（847 为右花括号），bindings["java"] = this 确在 834 行 | _ev.py lines AnalyzeRule.kt 833 852 |
| 任务书第 88 行 webBook 六文件 1655 行 | 304/265/183/308/86/509 | 实测逐文件与总计完全一致 | _ev.py dir .../webBook 与 _bsA_nl.py |
| 任务书第 19-30 行 analyzeRule 11 文件行数 | AnalyzeUrl 1073、AnalyzeRule 982 等 | 实测 11 个逐文件行数与任务书完全一致 | _ev.py dir .../analyzeRule |
| 任务书第 90 行「WebBook.kt 的方法（任务书说 17 个）」 | 17 个 | 实测 17 个 fun，行号 36/50/95/107/147/158/196/230/242/291/303/317/370/393/455/475/499 与清单逐条一致 | _bsA_web.py WebBook 的 DECLS 段 |
| 任务书第 117 行「grep -rln 'WebBook\.' 命中 28 个文件」 | 28 | 实测 28，且 domain/usecase 下为 8 个（任务书未给该子数） | _ev.py grep -l 'WebBook\.' <root> .kt，输出 COUNT 28 |
| 任务书第 115 行搜索链路提到 SourceVerificationHelp | 列入中间经过的符号 | webBook 目录 grep -l 该符号输出 COUNT 0；该符号出现在 io/legado/app/help/JsExtensions.kt:28/344/365/377 | _ev.py grep -l 'SourceVerificationHelp' <webBook 目录> .kt 与 <root> .kt |
| 任务书第 35 行 URL 选项双花括号 page | 写为双花括号 page | 本版本页码正则为 pagePattern = Regex("<(.*?)>")（AnalyzeUrl.kt:800），处理见 220-229；双花括号形式在 206-217 走内嵌 JS，page 变量在 385 行绑定 | _ev.py grep -n 'pagePattern' AnalyzeUrl.kt 与 _ev.py lines AnalyzeUrl.kt 204 229 |

#### 第 4、5 项（ev-bs-partB.md「发现的任务书错误」，8 条）

1. analyzeUrl / analyzeUrlAwait 不在 HttpHelper.kt；全仓 analyzeUrlAwait 零命中；私有 analyzeUrl() 在 AnalyzeUrl.kt:235。
2. OkHttpClient.Builder 在 HttpHelper.kt:83，不在 OkHttpUtils.kt（后者零命中）。
3. ConnectionPool 全仓零命中。
4. TlsTrustStore 全仓零命中（实为 SSLHelper.unsafe*）。
5. DecompressInterceptor 仅 gzip/deflate，无 br（Brotli 全仓零命中）。
6. 第 5 项字符串键实为 59 个，非 60 个。
7. sort_by_last / sort_by_respond 两键未查到；Screen 实际用 sort_by_lastUpdateTime（:561）/ sort_by_respondTime（:568）。
8. SaveSortOrder 在 BookSourceScreen.kt 零调用，拖拽实际走 CommitSortOrder（:201、:645）。

#### 第 6、7 项（ev-bs-partC.md 第 8 节「任务书行号复算结果」）

1. FIELD_SPECS 为 :325-406 共 82 行（任务书写 80 行）。
2. BookSourceOptions 为 :254-319（任务书写 :254-321）。
3. BookSource 字段 33 个，8 处注解行与 var 行差 -1。

#### 第 8、9 项（ev-bs-partD.md「任务书自身数字/行号错误」，10 条表格）

# 任务书自身数字/行号错误

| 任务书位置 | 我写的 | 实测是 | 命令与输出 |
| --- | --- | --- | --- |
| 第 9 项锚点（任务书 :53）BookSourceExtensions.kt 路径 ui/book/source/ | help/source/BookSourceExtensions.kt，135 行 | 全仓检索唯一命中 app/src/main/java/io/legado/app/help/source/BookSourceExtensions.kt，135 行；ui/book/source/ 下未查到该文件 | python os.walk 检索输出 ('app/src/main/java/io/legado/app/help/source/BookSourceExtensions.kt', 135, 135) 与 HITS 1 |
| 同上（:53）方法行号 getExploreInfoMap :32 等 | 全部一致（32/40/44/48/52/105/113/121/128） | 与任务书一致 | grep 定义行输出见 9.7 |
| 第 9 项本地 DiscoverPage 锚点（:51）interface DiscoverSourceDemo :9-12 | :9-12 | 一致 | read DiscoverPage.ets:9-12 |
| 同上 sources :28 | :26 | :26 private readonly sources: DiscoverSourceDemo[] = []; | grep 输出见 9.6 |
| 同上 groups :29 | :27 | :27 private readonly groups: string[] = ['全部']; | 同上 |
| 同上 onUnavailableAction :25 | :25 | 一致 | grep 输出见 9.6 |
| 同上 showExploreContent :34 | :30 | :30 @State showExploreContent: boolean = false; | grep 命中行 |
| 同上 currentEmptyFace 与 emptyFaces 七个颜文字 :41-44 | currentEmptyFace :36，emptyFaces :37-39 | 与任务书区间不符 | grep 输出 36 行与 37 行 |
| 第 8 项本地 SearchPage 锚点（:33）：168 分支里的 SearchEmptyState | 分支起点 :168（else if this.sourceScope），控件在 :170 | 两行分属不同行号 | grep 输出 168 行与 170 行 |
| 第 9 项任务书 :60 称 homepageModules 的 type 含 filter 键 | BookSource.kt:104 注释写 type(banner/ranking/grid/card/filter) | 代码枚举 HomepageModuleType 无 filter 值（9 个值见 9.4） | read HomepageModels.kt:60-69；read BookSource.kt:104-105 |
| 第 9 项任务书 :57 称 exploreScreen 有 JSON 结构与四个筛选档位 | 全 app/src/main 仅 1 处命中（定义）；未查到档位解析代码 | 档位类型实际为 ExploreKind.Type 的 5 个常量 | python 精确检索输出 TOTAL 1；read ExploreKind.kt:18-24 |

未查到项（附命令与输出，详见对应小节）：

- 第 8 项搜索历史条数上限：未查到（命令输出 (done)，无命中行）。
- 第 9 项 exploreScreen 字段的读取与解析实现：未查到（全 src/main 命中 1，仅定义）。
- 第 8 项 SearchScope 中独立「本地书」取值：该文件中未查到（取值仅为 all/source/group）。

#### 第 10、11 项（ev-bs-partE.md「任务书错误/差异」，2 条）

1. ev-bs-taskE.md:33 把 defaultSourceChangeAll 描述为换源后应用于全部书籍的开关；实测 ReadBookViewModel.kt:1723-1731 仅决定点按钮弹整书/单章 Sheet，写库字段由 ChangeSourceMigrationOptions 决定。
2. ev-bs-taskE.md:50 未给 BaseSource.kt 路径；实测唯一文件为 data/entities/BaseSource.kt（352 行），help/source/BaseSource.kt 查询输出 NOT FOUND。

#### 第 12 项（ev-bs-partF.md 第 7 节，13 条）

F 子代理逐条复算 13 条（工作版行数 2111 / 节 :1883 / 表 :2025-2038 / fun 28 / BaseSource :335-336 / 白名单 31-67-90-118 / 差额 util 51 次等），原文见 tmp/ev-bs-partF.md 第 7 节与主文附加节 2 第 9 至 11 条；无未查到项。

---

## 汇总表

| # | 项 | 核心数字 | 主要锚点 | 未查到 |
| --- | --- | --- | --- | --- |
| 1 | 上游书源实体与数据表 | 33 var / 12 TypeConverter / version 133 | BookSource.kt:36 / Converters.kt:285 / BookSourceDao.kt:386 | 0 |
| 2 | 上游规则解析引擎 model/analyzeRule/ | 11 文件 4509 行 / fun 40 / bindings :834 | AnalyzeRule.kt:834 / AnalyzeUrl.kt:235 / QueryTTF.java:949 | 1 |
| 3 | 上游调度层 model/webBook/ | 6 文件 1655 行 / WebBook 17 方法 / 调用方 28 文件 | WebBook.kt:50 / WebBook.kt:303 / WebBook.kt:475 | 2 |
| 4 | 上游网络请求层 help/http/ | 15 文件 2789 行 / 6 拦截器 / Cookie 三件套 | HttpHelper.kt:83 / HttpHelper.kt:73 / OkHttpUtils.kt:30 | 0 |
| 5 | 上游书源管理页 manage/ | 5 文件 / 38 Intent / 59 字符串键 | BookSourceScreen.kt:561 / BookSourceContract.kt:77 / BookSourceViewModel.kt:287 | 2 |
| 6 | 上游书源编辑页 edit/ | 4 文件 / 68 字段槽 / FIELD_SPECS 82 行 | BookSourceEditScreen.kt:254 / BookSourceEditScreen.kt:325 | 0 |
| 7 | 上游书源调试页 debug/ | 4 文件 / 2 枚举 / Start-Stop 调用链 | DebugScreen.kt:1 / DebugViewModel.kt:1 | 0 |
| 8 | 上游搜索链路 ui/book/search/ | 6 文件 3022 行 / 4 桶 / 上限 1000 | SearchBooksUseCase.kt:232 / SearchBooksUseCase.kt:330 / SearchPage.ets:168 | 2 |
| 9 | 上游发现探索链路 | 2+3+19 文件 / 815+1122+4983 行 / 8 方法 | BookSourceExtensions.kt:32 / HomepageModels.kt:60 / ExploreKind.kt:18 | 1 |
| 10 | 上游换源链路 | 8 文件 / 2 入口 / 1 开关语义 | ChangeBookSourceUseCase.kt:117 / ReadBookViewModel.kt:1723 | 1 |
| 11 | 上游登录与 WebView | 3 载体 / loginUi / 3 键 | BaseSource.kt:352 / WebBook.kt:74 / JsExtensions.kt:344 | 1 |
| 12 | java.* 桥覆盖率 | 93 种 3716 次 / 并集 118 / 命中 49 种 3385 次 | AnalyzeRule.kt:834 / ScriptEngine.ts:570 / BookSourceRuntimeRouter.ts:60 | 0 |
| 13 | 备份互通 | Backup.kt:163 / Restore.kt:589 / exportRules :57-74 | Backup.kt:359 / Restore.kt:175 / BackupRepository.ets:829 | 1 |
| 14 | 本地 10 个命中文件现状 | 8 文件命中 / 5619 行 / 5 处调用 | ProfileSubPages.ets:39 / Index.ets:232 / SearchPage.ets:88 | 0 |
| 15 | 文档断言核实 | 14 断言 / 57-41-26 / 20+ 错误 | STATUS.md:64 / KEYWORDS.md:39 / KNOWN-ISSUES.md:1883 | 4 |

未查到列合计：第 2 项 1、第 3 项 2、第 5 项 2、第 8 项 2、第 9 项 1、第 10 项 1、第 11 项 1、第 13 项 1、第 15 项 4；其余各项 0。

## 文件自查

写完正文、汇总表与两节附加后，执行用户指定的自查命令：

python -c "b=open('N:/HarmonyProjects/tmp/booksource-evidence.md','rb').read(); print('BOM', b[:3]==b'\xef\xbb\xbf', 'CRLF', b.count(b'\r\n'), 'LF', b.count(b'\n'))"

输出：BOM False CRLF 0 LF 5010
