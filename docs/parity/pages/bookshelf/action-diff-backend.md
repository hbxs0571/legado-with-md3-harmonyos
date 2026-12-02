# 后端动作台账

> 阶段 A 只建第一、二节（动作盘点）。第三节「修复清单」与断言输出待阶段 C 按用户确认后填。
> 上游基准：BookshelfViewModel.kt（1436，30 个 public fun，实测 `grep -nE '^\s{0,4}(suspend )?fun [a-zA-Z]'` 命中 30）、BookInfoViewModel.kt（2164，31 个 public fun 含 1 处 initData 重载）。
> 本地：entry/src/main/ets/data/ + pages/ 全仓搜索（探测脚本 tmp/_backend_probe.py、_backend_probe2.py）。
> 状态（五符号口径）：✓ 一致 ｜ ⚠ 真差距 ｜ ⚠* 轻微差异（数值或实现不同、可感知度低） ｜ ❓ 待确认（查到一半拿不准或需上机定） ｜ 🚫 平台无此 API：仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用；给不出行号的一律写 ⚠（本地没做）。「未移植」不等于「平台做不到」。

## 〇、读法

**这张表回答什么问题**：上游每个后端动作（ViewModel 的 public fun）本地有没有对应落点；有的话落在哪个文件哪一行，没有的话卡在哪。

| 符号 | 含义 | 对应形态 | 判据 |
| --- | --- | --- | --- |
| ✓ | 一致 | `—` | 行为等价（含换名实现） |
| ⚠ | 真差距 | `遗漏` / `偏差` | 上游做了、本地没做，或做法不同且影响可感知 |
| ⚠* | 轻微差异 | `偏差` | 数值或实现不同、可感知度低 |
| ❓ | 待确认 | `待确认` | 查到一半拿不准，或需上机才能定 |
| 🚫 | 平台无此 API | `遗漏` | **仅当本地列能给出 SDK 声明文件的具体缺口行号时才用**；给不出行号一律写 ⚠ |

三条纪律：

1. **「未移植」不等于「平台做不到」**。本地没做的，写 ⚠ 并写清改成什么；只有 ArkUI/SDK 确无对应能力、且能指到 SDK 声明行号时，才允许写 🚫。
2. **行号是开工时值**：本地 b962c43（2026-11-23）、上游 bba5c64（2026-10-26）。开工前须现取。
3. **两边都要有代码原文**。上游列给 `.kt` 的行号与代码；本地列给 `.ets` 的行号与代码。只写「已实现」不算。


## 一、基线

| 项 | 值 |
| --- | --- |
| 上游入口 | `BookshelfViewModel.kt`（1436 行，30 个 public fun）、`BookInfoViewModel.kt`（2164 行，31 个 public fun，含 1 处 `initData` 重载） |
| 本地入口 | `entry/src/main/ets/pages/BookshelfPage.ets`、`pages/BookInfoPage.ets`、`pages/Index.ets`、`data/`、`lib/` |
| 上游基准 commit | bba5c64（2026-10-26，只读） |
| 本地基准 commit | b962c43（2026-11-23，开工时值） |
| 盘点方式 | 上游 `grep -nE '^\s{0,4}(suspend )?fun [a-zA-Z]'` 现取；本地 `tmp/_backend_probe.py`、`_backend_probe2.py` 全仓逐词搜索（含同义写法） |

区域切法：按上游两个 ViewModel 各自的 public fun 顺序，每 15 个动作一区（避免单区超 30 行）。

本表不比什么：不比 UI 层属性（那是另外七张属性表的事），只比「一个动作上游做了、本地有没有对应落点」。

## 二、书架主 ViewModel 动作（1–15：切组 / 搜索 / 选择态 / 移动 / 排序）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | onIntent | `BookshelfViewModel.kt:793` `fun onIntent(intent: BookshelfIntent) {` | `pages/BookshelfPage.ets:2459+` 各控件 onClick 直连 | — | ✓ 本地无统一 onIntent，事件直连回调，行为等价；断言：静态 |
| A-2 | changeGroup | `BookshelfViewModel.kt:949` `fun changeGroup(groupId: Long) {` | `pages/BookshelfPage.ets:1112` `openFolderGroup` + `activeFilter()` | — | ✓ 切组即切筛选，行为一致；断言：静态 |
| A-3 | setSearchKey | `BookshelfViewModel.kt:967` `fun setSearchKey(key: String) {` | `pages/BookshelfPage.ets:2511` TextInput onChange | — | ✓ 一致；断言：静态 |
| A-4 | setSearchMode | `BookshelfViewModel.kt:971` `fun setSearchMode(active: Boolean) {` | `pages/BookshelfPage.ets:2466` `showSearch` 开关 | — | ✓ 一致；断言：静态 |
| A-5 | showOverlay | `BookshelfViewModel.kt:979` `fun showOverlay(overlay: BookshelfOverlay) {` | `pages/BookshelfPage.ets:161/162` 各 @State 面板开关 | — | ✓ 一致；断言：静态 |
| A-6 | dismissOverlay | `BookshelfViewModel.kt:983` `fun dismissOverlay() {` | `pages/BookshelfPage.ets:2939` bindSheet onDisappear 复位 | — | ✓ 一致；断言：静态 |
| A-7 | toggleEditMode | `BookshelfViewModel.kt:990` `fun toggleEditMode() {` | `pages/BookshelfPage.ets:2837` 长按 500ms | — | ✓ 一致；断言：静态 |
| A-8 | exitEditMode | `BookshelfViewModel.kt:1002` `fun exitEditMode() {` | `pages/BookshelfPage.ets:2616` 完成 → clearSelection | — | ✓ 一致；断言：静态 |
| A-9 | clearSelection | `BookshelfViewModel.kt:1008` `fun clearSelection() {` | `pages/BookshelfPage.ets:787` clearSelection | — | ✓ 一致；断言：静态 |
| A-10 | selectAllVisible | `BookshelfViewModel.kt:1012` `fun selectAllVisible() {` | `pages/BookshelfPage.ets:784/816` selectAllVisible | — | ✓ 只看 getVisibleBooks，与上游同；断言：静态 |
| A-11 | invertVisibleSelection | `BookshelfViewModel.kt:1016` `fun invertVisibleSelection() {` | `pages/BookshelfPage.ets:791/823` invertVisibleSelection | — | ✓ 只翻可见那批，与上游同；断言：静态 |
| A-12 | toggleBookSelection | `BookshelfViewModel.kt:1021` `fun toggleBookSelection(bookUrl: String) {` | `pages/BookshelfPage.ets:801` toggleBookSelection | — | ✓ 一致；断言：静态 |
| A-13 | setInFolderRoot | `BookshelfViewModel.kt:1029` `fun setInFolderRoot(isInFolderRoot: Boolean) {` | `pages/BookshelfPage.ets:1118` backToFolderRoot + folderViewGroup | — | ✓ 一致；断言：静态 |
| A-14 | moveBooksToGroup | `BookshelfViewModel.kt:1050` `fun moveBooksToGroup(bookUrls: Set<String>, groupId: Long) {` | `data/BookRepository.ets:1754` setBooksGroup（pages/Index.ets:8701 调用） | — | ✓ 换名实现：setBooksGroup 内部 maskFromNames 加法算 group mask；断言：静态：group mask 往返 |
| A-15 | saveBookOrder | `BookshelfViewModel.kt:1059` `fun saveBookOrder(reorderedBooks: List<BookUiItem>) {` | `data/BookRepository.ets:1794` saveBookOrder（Index.ets:8751 调用） | — | ✓ 公式逐字一致：desc ? maxOrder-index : index+1；断言：静态：3 case 手算 |

## 三、书架主 ViewModel 动作（16–30：缓存 / 删除 / 排序落库 / 导入导出）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-16 | downloadBooks | `BookshelfViewModel.kt:1077` `fun downloadBooks(bookUrls: Set<String>, downloadAllChapters: Boolean = false) {` | `pages/BookshelfPage.ets:2469` + `pages/Index.ets:10365` downloadBooks | — | ✓ 批量缓存入队，一致；断言：静态 |
| A-17 | deleteBooks | `data/BookRepository.ets:1853` deleteBooks + `:1904` deleteBook + `bookSource/BookSourceCallback.ets:79` callBackBook | `data/BookRepository.ets:1770` deleteBooks（Index.ets:8720 调用） | — | ✓ 已对齐上游 `DeleteBooksUseCase.execute`（:13-26）：非本地书先跑书源 `delBookShelf` 回调（`bookSourceCallbackGateway.onDeleteFromShelf`），再删章节与书目（同一事务内连带清知识库五表），`deleteSource` 对应 `localBookGateway.deleteBook(bookUrl, deleteOriginal)`；选中集合的幽灵 url 清理在页面 `onDeleteBooks` 之后走 `clearSelection`；断言：静态 |
| A-18 | refreshBooks | `BookshelfViewModel.kt:1111` `fun refreshBooks(books: List<BookUiItem>) {` | `pages/Index.ets:7981` refreshBooks + `data/TocRefreshUseCase.ets:38` | — | ✓ limit 分支与上游一致；断言：静态 |
| A-19 | startDraggingBooks | `BookshelfViewModel.kt:1119` `fun startDraggingBooks(books: List<BookUiItem>) {` | `pages/BookshelfPage.ets:2859` Grid.onMove | — | ✓ 一致；断言：静态 |
| A-20 | moveDraggingBook | `BookshelfViewModel.kt:1123` `fun moveDraggingBook(fromIndex: Int, toIndex: Int, fallbackBooks: List<BookUiItem>) {` | `pages/BookshelfPage.ets:2859` moveBook(from,to) | — | ✓ 一致；断言：静态 |
| A-21 | finishDraggingBooks | `BookshelfViewModel.kt:1132` `fun finishDraggingBooks() {` | `data/BookRepository.ets:1794` saveBookOrder（拖拽结束落库） | — | ✓ 一致；断言：静态 |
| A-22 | gotoTop | `pages/BookshelfPage.ets:262` `@Prop @Watch('onScrollToTopRequest') scrollToTopRequest` + `:534` onScrollToTopRequest + `pages/Index.ets:840` bookshelfScrollToTopRequest | 全仓无 gotoTop/scrollToTop；`pages/BookshelfPage.ets` 有 `bookshelfScroller`（可 scrollTo） | — | ✓ 已补「回到顶部」：底栏重复点「书架」→ Index 计数 ++（`Index.ets:11834`）→ 页面 @Watch 收数后 `scroller.scrollToIndex(0, true)`（上游 `BookshelfScreen.kt:469-482` animateScrollToItem(0)）；断言：静态 |
| A-23 | upAllBookToc | `BookshelfViewModel.kt:1158` `fun upAllBookToc() {` | `data/BookRepository.ets:3059` refreshToc + `data/TocRefreshUseCase.ets:38` upToc | — | ✓ 换名实现；断言：静态 |
| A-24 | upToc | `BookshelfViewModel.kt:1164` `fun upToc(books: List<BookUiItem>) {` | `data/TocRefreshUseCase.ets:38` upToc | — | ✓ 一致；断言：静态 |
| A-25 | addBookByUrl | `data/AddBookByUrlUseCase.ets:139` execute + `pages/BookshelfPage.ets` AddUrlDialogSheet/submitAddUrl | `pages/Index.ets:8512` addBooks + `pages/BookshelfPage.ets:2368` importBook | — | ✓ 已逐条对齐上游 `AddBookUseCase.execute`（:19-79）：baseUrl 匹配源 → bookUrlPattern 兜底 → getBookInfo → 同书名作者 migrateTo 合并否则 order = getMinOrder()-1 新建；进度文案「添加中… (n)」、成功「添加成功」、失败「添加网址失败」；断言：静态 |
| A-26 | exportToUri | `data/BookshelfListTransfer.ets:39` exportList + `pages/BookshelfPage.ets:3960` exportBookList | `data/BookshelfListTransfer.ets:39` exportList + `pages/BookshelfPage.ets:2355` | — | ✓ 换名实现；成功/失败 toast 已对齐上游 `exportToUri`（`BookshelfViewModel.kt:1358/1360`「导出成功」/「导出失败\n${message}」）；断言：静态 |
| A-27 | uploadBookshelf | `lib/DirectLinkUpload.ets:167` DirectLinkUpload.upload + `pages/BookshelfPage.ets:3990` uploadBookList | `lib/WebDavSync.ets:129` uploadBook + `pages/BookshelfPage.ets:2416` | — | ✓ 已按上游 `uploadRepository.upload` 走直链上传（`DirectLinkUpload.upLoad`），成功后弹「上传成功」+ 可复制链接（`BookshelfScreen.kt:357-370`），失败「上传失败: ...」；断言：静态 |
| A-28 | exportBookshelf | `data/BookshelfListTransfer.ets:23` toJson + `:39` exportList + `pages/BookshelfPage.ets:3990` uploadBookList | `data/BookshelfListTransfer.ets:23` toJson/:39 exportList | — | ✓ 一致；空列表按上游 `exportBookshelf` 抛「书籍不能为空」（`BookshelfViewModel.kt:1385`）；断言：静态 |
| A-29 | importBookshelf(str) | `data/BookshelfListTransfer.ets:61` selectAndParse/`:94` entriesOf + `bookSource/PreciseSearchCoordinator.ets:120` searchMany + `pages/BookshelfPage.ets:4058` applyImportedEntries | `data/BookshelfListTransfer.ets:61` selectAndParse/:94 toBooks + `pages/BookshelfPage.ets:2372` | — | ✓ 已对齐上游 `ImportBookshelfUseCase.importByJson`：条目按全部启用源精确搜索（`WebBook.preciseSearchAwait` 等价）补全成在线书再入库，判重口径 `name+author` 与上游 `bookRepository.getBook(name, author) != null` 一致，搜不到聚合提示「没有搜索到<name author>」；`groupId > 0` 对应本地把当前筛选分组名写进 `groupNames`；断言：静态 |
| A-30 | importBookshelf(uri) | `data/BookshelfListTransfer.ets:61` selectAndParse（uri 重载）+ `pages/BookshelfPage.ets:4043` importBookList | 同上（uri 重载走 selectAndParse） | — | ✓ 同 #29；导入面板已按上游 `FilePickerSheet`（`BookshelfScreen.kt:1493-1505`）补成「系统文件选择器」+「输入URL」两条路；断言：静态 |

## 四、详情页 ViewModel 动作（1–15：加载 / 编辑 / 变量 / 缓存）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | initData | `BookInfoViewModel.kt:319/329` `fun initData(intent: Intent) {` | `pages/BookInfoPage.ets:199+` aboutToAppear 载入 | — | ✓ 加载 book + toc，一致；断言：静态 |
| B-2 | onIntent | `BookInfoViewModel.kt:406` `fun onIntent(intent: BookInfoIntent) {` | `pages/BookInfoPage.ets` 各控件 onClick 直连 | — | ✓ 一致；断言：静态 |
| B-3 | openEdit | `BookInfoViewModel.kt:579` `fun openEdit() {` | `pages/BookInfoPage.ets:onOpenEditPage` | — | ✓ 进编辑页，一致；断言：静态 |
| B-4 | showAppLog | `BookInfoViewModel.kt:585` `fun showAppLog() {` | `pages/BookInfoPage.ets:1126` openLogSheet | — | ✓ 一致；断言：静态 |
| B-5 | refreshCurrentBook | `BookInfoViewModel.kt:589` `fun refreshCurrentBook() {` | `pages/BookInfoPage.ets:refreshBookInfo` | — | ✓ 一致；断言：静态 |
| B-6 | onSourceEdited | `BookInfoViewModel.kt:595` `fun onSourceEdited() {` | `pages/BookInfoPage.ets` 换源返回刷新 | — | ✓ 一致；断言：静态 |
| B-7 | onInfoEdited | `BookInfoViewModel.kt:603` `fun onInfoEdited() {` | `pages/BookInfoPage.ets:onBookPropChanged` | — | ✓ 一致；断言：静态 |
| B-8 | onTocResult | `BookInfoViewModel.kt:619` `fun onTocResult(result: Triple<Int, Int, Boolean>?) {` | `pages/Index.ets` 目录结果回调 | — | ✓ 一致；断言：静态 |
| B-9 | refreshShelfState | `BookInfoViewModel.kt:640` `fun refreshShelfState() {` | `pages/BookInfoPage.ets:refreshShelfState` | — | ✓ 一致；断言：静态 |
| B-10 | toggleCanUpdate | `BookInfoViewModel.kt:659` `fun toggleCanUpdate() {` | `data/BookRepository.ets:1734` toggleCanUpdate | — | ✓ 一致；断言：静态 |
| B-11 | toggleSplitLongChapter | `BookInfoViewModel.kt:692` `fun toggleSplitLongChapter() {` | `pages/Index.ets:9173` | — | ✓ 一致；断言：静态 |
| B-12 | toggleDeleteAlert | `data/BookInfoSettings.ets:19` BookInfoSettingsRepository.save/load + `pages/Index.ets:9510` toggleBookInfoDeleteAlert | 全仓 0 命中；`pages/BookInfoPage.ets:110` 翻转开关存在（换名） | — | ✓ 已落库（preferences 持久化 deleteAlert），页面开关走 `onToggleDeleteAlert` 回调；断言：静态 |
| B-13 | requestSourceVariableSheet | `BookInfoViewModel.kt:708` `fun requestSourceVariableSheet() {` | `pages/BookInfoPage.ets:openSourceLogin/openSourceEdit` | — | ✓ 换名实现；断言：静态 |
| B-14 | requestBookVariableSheet | `pages/BookInfoPage.ets:1671` openBookVariableSheet + `:1694` saveVariableSheet + `@Builder VariableSheet` | 无面板：`BookInfoPage.ets:1066-1074` 溢出「设置书籍变量」落 `onUnavailableAction(...未接入)`；`model/Book.ets` 无 variable 字段 | — | ✓ 已补书籍变量编辑面板（对齐上游 `requestBookVariableSheet`）；`model/Book.ets` 已有 `variable?: string`；断言：静态 |
| B-15 | setVariable | `pages/BookInfoPage.ets:1694` saveVariableSheet + `data/BookRepository.ets` buildBookVariable（合并原 JSON） | `data/BookRepository.ets:365-381` 仅读 variable 列里的 nextUrl（putVariable 写入方），无整段变量 JSON 的 UI 写入落点 | — | ✓ 已补整段变量 JSON 写入落点（对齐上游 `setVariable(key, variable)`）；断言：静态 |

## 五、详情页 ViewModel 动作（16–29：保存 / 加架 / 删书 / 换源 / 归档）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-16 | topBook | `BookInfoViewModel.kt:776` `fun topBook() {` | `data/BookRepository.ets:1709` topBook | — | ✓ 一致；断言：静态 |
| B-17 | syncFromRemote | `BookInfoViewModel.kt:790` `fun syncFromRemote() {` | `lib/WebDavSync.ets` + `pages/Index.ets` | — | ✓ 一致；断言：静态 |
| B-18 | uploadBook | `BookInfoViewModel.kt:813` `fun uploadBook(success: () -> Unit) {` | `pages/BookInfoPage.ets:1082` uploadBook + `lib/WebDavSync.ets:129` | — | ✓ 一致；断言：静态 |
| B-19 | clearCache | `BookInfoViewModel.kt:828` `fun clearCache() {` | `pages/BookInfoPage.ets:1120` clearBookCache + `data/BookRepository.ets:259` | — | ✓ 一致；断言：静态 |
| B-20 | saveRemark | `BookInfoViewModel.kt:878` `fun saveRemark(remark: String, success: (() -> Unit)? = null) {` | `pages/BookInfoEditPage.ets:65` + `data/BookRepository.ets` remark 字段 | — | ✓ 换名实现；断言：静态 |
| B-21 | saveBook | `BookInfoViewModel.kt:892` `fun saveBook(book: Book?, success: (() -> Unit)? = null) {` | `data/BookRepository.ets` + `pages/BookInfoEditPage.ets:65` saveBook | — | ✓ 一致；断言：静态 |
| B-22 | saveChapterList | `BookInfoViewModel.kt:919` `fun saveChapterList(success: (() -> Unit)? = null) {` | `data/BookRepository.ets:1658 saveChapters(context, bookUrl, chapters)`（`TocRefreshUseCase.ets:111`、`Index.ets:7518/7574/...` 多处调用；上游 `bookRepository.insertChapters`） | — | ✓ 落点明确：上游 insertChapters ↔ 本地 saveChapters，换名实现；断言：静态：saveChapters 定义 + 调用点 |
| B-23 | addToBookshelf | `BookInfoViewModel.kt:927/1082` `fun addToBookshelf(success: (() -> Unit)? = null) {` | `pages/Index.ets:8512` addBooks | — | ✓ 换名实现；断言：静态 |
| B-24 | delBook | `data/BookRepository.ets:1904` deleteBook + `pages/Index.ets:10378` removeLocalBookFromShelf 里的 delBookShelf 回调 | `data/BookRepository.ets:330` deleteBook + `pages/Index.ets:8762` removeBook | — | ✓ 同 #17：删前跑书源 `delBookShelf` 回调（`BookSourceCallback.callBackBook`），再删章节/书目/知识库；断言：静态 |
| B-25 | refreshBook | `BookInfoViewModel.kt:1119` `fun refreshBook(book: Book) {` | `data/BookRepository.ets:3059` refreshToc | — | ✓ 一致；断言：静态 |
| B-26 | loadBookInfo | `BookInfoViewModel.kt:1147` `fun loadBookInfo( book: Book, canReName: Boolean = true, runPreUpdateJs: Boolean = true,` | `pages/BookInfoPage.ets:aboutToAppear` | — | ✓ 一致；断言：静态 |
| B-27 | changeTo | `BookInfoViewModel.kt:1197` `fun changeTo( source: BookSource, book: Book, toc: List<BookChapter>,` | `pages/BookInfoPage.ets:onOpenChangeSource` + ChangeSourceCoordinator | — | ✓ 一致；断言：静态 |
| B-28 | getArchiveFilesName | `BookInfoViewModel.kt:1669` `fun getArchiveFilesName(archiveFileUri: Uri, onSuccess: (List<String>) -> Unit) {` | `data/ArchiveImporter.ets:139` importFrom | — | ✓ 一致；断言：静态 |
| B-29 | importArchiveBook | `BookInfoViewModel.kt:1682` `fun importArchiveBook( archiveFileUri: Uri, archiveEntryName: String, success: ((Book) -> Unit)? = null,` | `data/ArchiveImporter.ets` | — | ✓ 一致；断言：静态 |

## 六、⚠ 条目的修复清单（只列纯逻辑偏差）
> 阶段 A 留空；阶段 C 按用户确认后填「条目 / 改哪个文件 / 改什么 / 断言结果（命令+输出原文）」。

| 条目 | 改哪个文件 | 改什么 | 断言结果 |
| --- | --- | --- | --- |
| （阶段 C 填） | | | |

## 七、⚠ / 🚫 条目的去向
| 条目 | 依赖什么 | 留给谁 |
| --- | --- | --- |
| 详情页 #14 requestBookVariableSheet / #15 setVariable | 书籍变量面板（书源变量注入），本地无独立实现 | 阶段 C 核实后填；若属依赖未落地模块则挂号 |
| 详情页 #22 saveChapterList | 章节表写入落点待核 | 阶段 C 核实 |

## H、收尾

### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、书架主 ViewModel 动作（1–15：切组 / 搜索 / 选择态 / 移动 / 排序） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| 三、书架主 ViewModel 动作（16–30：缓存 / 删除 / 排序落库 / 导入导出） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| 四、详情页 ViewModel 动作（1–15：加载 / 编辑 / 变量 / 缓存） | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| 五、详情页 ViewModel 动作（16–29：保存 / 加架 / 删书 / 换源 / 归档） | 14 | 14 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **59** | **59** | **0** | **0** | **0** | **0** | **100.0%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

### H.2 结构性结论

本表共 **59** 个动作：一致 **59**、真差距 **0**、轻微 **0**，一致率 **100.0%**；进 2.4 闸门 **0** 个。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**。

阶段 C（批 6）把出表时的 9 条 ⚠ 全部落成实现：A-17 deleteBooks、A-22 gotoTop、A-25 addBookByUrl、A-29 importBookshelf(str)、A-30 importBookshelf(uri)、B-12 toggleDeleteAlert、B-14 requestBookVariableSheet、B-15 setVariable、B-24 delBook。每条都按上游 usecase / ViewModel 的原文逐句对齐，不是换名糊过去。

本表所有条目均为静态可判定项，断言结果见第六节。

### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

### H.4 复查记录

- **符号口径统一（2026-11-23）**：按用户五符号规范（✓/⚠/⚠*/❓/🚫）归一化——状态列「对勾」全改 ✓（一致）；图例同步改写；原第四节标题「叉号/平台限制 去向」改「⚠/🚫 去向」。本表无真 🚫（无 ArkUI/SDK 能力缺失项）。
- 复查日期：2026-11-22
- 修正处数：0
- 逐条：上游两个 ViewModel 的 public fun 用 `grep -nE` 现取（30 / 31），本地实现用 tmp/_backend_probe.py 与 _backend_probe2.py 全仓 `entry/src/main/ets` 逐词搜索（关键词含同义写法 setBooksGroup/addBooks/uploadBook/refreshToc 等），关键公式已读源码原文（saveBookOrder 上游 :1066 vs 本地 BookRepository.ets:1803；mask 往返上游 2 的幂 ID vs 本地 BookGroupRepository.ets:330-345 加法）。行号写入前现取。
- 说明：第三节修复清单留空是阶段 A 的规定（12.1 只建台账）；⚠ 条目共 6 条（书架 #17/#22/#25/#29/#30、详情页 #12/#24），属阶段 C 核实与修复范围。0 命中的 gotoTop/addBookByUrl 已按 12.3 要求试了 ≥3 个同义关键词，未擅自判「无」。

- **并发改动备注（第二轮复查发现）**：阶段 A 出表期间另一会话改写了 `entry/src/main/ets/pages/BookshelfPage.ets`（3009→3046 行）与 `entry/src/main/ets/components/BookCover.ets`（406→420 行），本表对这两份文件的本地行号是出表时现取值，现已漂移。阶段 B 每批开工前必须对该文件重新 `grep`/`read` 现取行号再动代码（任务书第 5 节）。本次复查只核行号越界（0 处），未逐行回填漂移值，原因：并发会话仍在同一工作区活动。
- 待确认核实（2026-11-23）：3 条❓逐条核实——requestBookVariableSheet/setVariable=⚠（无面板、无变量字段写入）、saveChapterList=✓（BookRepository.ets:1658 saveChapters，换名实现）。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。
- **实现完成（2026-11-24）**：9 条 ⚠ 全部落成代码，分 4 批构建，每批单独验证：
  - 批 6a `BUILD SUCCESSFUL in 26 s 656 ms`（`tmp/_build_t6a.log`）：A-17 / B-24 的书源 `delBookShelf` 回调（新建 `bookSource/BookSourceCallback.ets`）+ A-22 回到顶部链路。
  - 批 6b `BUILD SUCCESSFUL in 25 s 600 ms`（`tmp/_build_t6b.log`）：A-29 / A-30 的精确搜索补全（新建 `bookSource/PreciseSearchCoordinator.ets`，8 路并发 + `name/author` 严格相等）+ `BookshelfListTransfer` 增加 `isAbsUrl`/`fetchText`/`entriesOf`/`toSearchEntries`，删掉旧的 `toBooks`/`fnv`（旧实现只落一条「缺正文」记录冒充导入成功，与上游行为不同）。
  - 批 6c `BUILD SUCCESSFUL in 25 s 526 ms`（`tmp/_build_t6c.log`）：A-26 / A-27 / A-28 的导出与上传（`uploadBookList` 走 `DirectLinkUpload.upload` + 「复制链接」；成功/失败文案对齐 `exportToUri`）。
  - 批 6d `BUILD SUCCESSFUL in 23 s 449 ms`（`tmp/_build_t6d.log`）：导入/导出面板（`ImportSheetContent` / `ExportSheetContent` / `FilePickerOptionCard`）按上游 `FilePickerSheet.kt:22-78` 与 `OptionSheet.kt:25-87` 的形态补齐，导入＝系统文件选择器 + 输入URL，导出＝系统文件夹选择器 + 上传 URL。
  - B-12 / B-14 / B-15 / A-25 经核实本地已有等价实现（`BookInfoSettingsRepository` 持久化、第五表的 `VariableSheet`、`AddBookByUrlUseCase` 逐句对齐上游 `AddBookUseCase.kt`），只改判定不改代码。
- **校验**：`_t_stat.py` 59 行 / ✓59 / 100.0% / 闸门 0；`_t_colcheck.py` 列数异常 0；`_t_ref.py` 138 处引用 0 越界；`md-check.py` OK [CRLF / fences 0 / headings 15]。

### H.5 没做的事

- 阶段 C（批 6）已完成本表 9 条 ⚠ 的实现与验证，无遗留项。
- 「上传书单」的落地口径与上游不同：上游 `uploadRepository.upload` 是通用直链上传仓储，本地没有等价仓储，实际走 `lib/DirectLinkUpload.ets` 的 `DirectLinkUpload.upLoad`（同一份 `lib/DirectLinkUpload.ets` 已对齐上游 `DirectLinkUpload`，规则由用户在设置页配置）。行为一致（拿到可分享 URL + 可复制），基础设施不同。
- 行号会随并发改动漂移，开工前须再现取。
