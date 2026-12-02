# 封面设置（coverConfig）全盘取证

- 性质：只出材料，不下结论；不写状态或对齐类判断词。
- 查不到的统一写「未查到」，不猜、不补。
- 每条材料带「文件:行」；`文件` 在各块开头给出绝对路径缩写表，正文用「简称:行」。
- 本次只写 `N:\HarmonyProjects\tmp\cover-evidence.md`，仓库内任何文件未改动，未 git add / commit。
- 上游检索根：`<上游根>` = `N:\HarmonyProjects\legado-with-MD3`（含 `app/src/main/java` 的那一级，不含 `app/`）。
- 上游源码前缀：`app/src/main/java/io/legado/app/…`；本地源码前缀：`legado-with-md3-harmonyos/entry/src/main/ets/…`。
- 行号体系：按 `Get-Content` / `nl` 逐行编号（1 起），含空行。Windows 文件系统大小写不敏感，大小写不同的词（如 `CoverRule` 与 `coverRule`）会命中同一批文件。

## 开工状态（git log -1 / git status --short）

上游 `N:\HarmonyProjects\legado-with-MD3`：

```
commit bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
Author: ExGen <46702035+2408893730@users.noreply.github.com>
Date:   Mon Oct 26 03:27:51 2026 +0800
    fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
```
`git status --short`：无输出（工作区干净）。

本地 `N:\HarmonyProjects\legado-with-md3-harmonyos`：

```
commit c17a6d33f9c4b08a2fba939fd5b86c7cea5a60e9
Author: hbxs0571 <85401292+hbxs0571@users.noreply.github.com>
Date:   Wed Nov 4 22:52:29 2026 +0800
    docs(readme): 致谢补 wip3l/qingye-reader
```
`git status --short`：`?? tmp3/`（别的会话的改动，未动、未纳入本次取证）。

---

## 第一步：关键词命中实测（不修改，只报数）

### 口径与方法

- `docs/parity/KEYWORDS.md:65` 位于**本地仓** `N:\HarmonyProjects\legado-with-md3-harmonyos\docs\parity\KEYWORDS.md`（上游仓内 `KEYWORDS.md` 未查到）。该行内容：
  `| coverConfig | backupIgnoreCoverConfig\|"coverConfig" | 3 | backupIgnoreCoverConfig | coverConfig |`
- 该关键词为 ERE（用 `grep -rlE`；用 BRE `\|` 写法命中 0）。
- 逐词实测命令：`grep -rl --include=*.kt <词> . | wc -l`，在 `<上游根>` 下执行（`.` 覆盖 `app/src/main/java` 与 `app/src/test/java`）。
- 基线复核：`grep -rlE --include=*.kt 'backupIgnoreCoverConfig|"coverConfig"' .` 命中 3 文件，即第 65 行所记：
  `app/src/main/java/io/legado/app/help/storage/Backup.kt`、`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt`、`app/src/main/java/io/legado/app/ui/config/ConfigTag.kt`。其中 `backupIgnoreCoverConfig` 命中 2 文件、字面量 `"coverConfig"` 命中 2 文件。

### 逐词命中数（14 个词）

| 词 | 命中数（`grep -rl --include=*.kt <词> . \| wc -l`） |
| --- | --- |
| CoverSettings | 19 |
| CoverSettingsGateway | 13 |
| coverPrefKeys | 1 |
| coverConfig | 13 |
| CoverConfig | 10 |
| BookCover | 56 |
| CoilBookCover | 21 |
| CoverAlbum | 22 |
| CoverRule | 7 |
| coverRule | 6 |
| CoverImageView | 1 |
| BookshelfCover | 7 |
| CoverBlurBackdrop | 2 |
| CoverTextOverlay | 1 |

（14 个计数之和 = 179，为「含重复文件」的计数，非去重数。）

### 组合式命中数

- 14 词按 OR 组合（`grep -rlE --include=*.kt 'CoverSettings|CoverSettingsGateway|coverPrefKeys|coverConfig|CoverConfig|BookCover|CoilBookCover|CoverAlbum|CoverRule|coverRule|CoverImageView|BookshelfCover|CoverBlurBackdrop|CoverTextOverlay' .`）：**95** 个文件。
- 14 个单词命中集合的并集：**95** 个文件。
- 组合式命中集合 == 14 单词并集（ERE 的 OR 等价于逐词并集）。

### 「组合式命中、但单个词都没命中」的文件清单

- 口径 A（14 词 OR 组合式 − 14 单词并集）：**0 个文件**。
- 口径 B（把词拆成「复合词」与「基础单词」两类）：复合词组 `CoverSettingsGateway / CoilBookCover / CoverImageView / BookshelfCover / CoverBlurBackdrop / CoverTextOverlay` 共命中 39 个文件；基础单词组 `CoverSettings / coverPrefKeys / coverConfig / CoverConfig / BookCover / CoverAlbum / CoverRule / coverRule` 共命中 90 个文件；「只被复合词命中、8 个基础单词一个都没命中」的文件 **4 个**：

```
app/src/main/java/io/legado/app/ui/main/MainActivity.kt
app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt
app/src/main/java/io/legado/app/ui/widget/components/player/PlayerBackground.kt
app/src/test/java/io/legado/app/ui/main/bookshelf/BookshelfCoverPreloadTest.kt
```

（以上两种口径只报文件清单，不判断是噪音还是真覆盖。）

### 新命中数与新增文件清单

- 组合式命中数：95。
- 第 65 行原关键词基线：3。
- 新增文件（组合式 − 基线 3 文件）：**92 个**。基线 3 文件本身也在 14 单词并集内（`Backup.kt` 命中 `CoverConfig`/`BookCover`；`BackupConfig.kt` 命中 `coverPrefKeys`/`coverConfig`/`CoverConfig`；`ConfigTag.kt` 命中 `coverConfig`），故「基线 − 并集」差集为 0。
- `KEYWORDS.md` 未改动。

92 个新增文件清单（每行 `相对路径:首个关键词命中行:该行内容`）：

```
app/src/main/java/io/legado/app/App.kt:68:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/api/ReaderProvider.kt:25:        SaveBook, GetBookshelf, RefreshToc, GetChapterList, GetBookContent, GetBookCover,
app/src/main/java/io/legado/app/api/controller/BookController.kt:20:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/core/ui/morph/BookCoverMorphAnchors.kt:14:data class BookCoverMorphAnchor(
app/src/main/java/io/legado/app/core/ui/morph/BookMorphState.kt:96:            computeBookCoverAlpha(progress.value, isCollapsing)
app/src/main/java/io/legado/app/core/ui/player/PlayerMorphCover.kt:17:import io.legado.app.ui.widget.components.image.cover.BookCoverImage
app/src/main/java/io/legado/app/core/ui/player/PlayerMorphHost.kt:64:import io.legado.app.ui.widget.components.image.cover.BookCoverImage
app/src/main/java/io/legado/app/data/repository/AppUiConfigurationRepository.kt:59:        cover = toCoverSettings(),
app/src/main/java/io/legado/app/data/repository/BookRepository.kt:38:    suspend fun getBookCoverByNameAndAuthor(bookName: String, bookAuthor: String): String? {
app/src/main/java/io/legado/app/data/repository/CoverAlbumRepository.kt:10:import io.legado.app.domain.gateway.CoverAlbumGateway
app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:8:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/data/repository/manga/MangaReaderActionRepository.kt:183:    suspend fun setBookCover(bookUrl: String, imageUrl: String) {
app/src/main/java/io/legado/app/di/appModule.kt:47:import io.legado.app.data.repository.CoverAlbumRepository
app/src/main/java/io/legado/app/domain/gateway/CoverAlbumGateway.kt:3:import io.legado.app.domain.model.CoverAlbum
app/src/main/java/io/legado/app/domain/gateway/CoverSettingsGateway.kt:3:import io.legado.app.domain.model.settings.CoverSettings
app/src/main/java/io/legado/app/domain/model/CoverAlbum.kt:5:data class CoverAlbum(
app/src/main/java/io/legado/app/domain/model/settings/AppUiConfiguration.kt:7:    val cover: CoverSettings = CoverSettings(),
app/src/main/java/io/legado/app/domain/model/settings/CoverSettings.kt:3:data class CoverSettings(
app/src/main/java/io/legado/app/domain/model/settings/ThemeExportData.kt:102:    val selectedCoverAlbumId: String? = null,
app/src/main/java/io/legado/app/domain/usecase/CoverAlbumUseCase.kt:3:import io.legado.app.domain.gateway.CoverAlbumGateway
app/src/main/java/io/legado/app/help/DefaultData.kt:14:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/help/config/AppConfig.kt:7:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/help/config/ThemePackageManager.kt:12:import io.legado.app.domain.model.CoverAlbumImageInput
app/src/main/java/io/legado/app/help/storage/Restore.kt:54:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/model/BookCover.kt:25:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/model/localBook/EpubFile.kt:100:        upBookCover(true)
app/src/main/java/io/legado/app/model/localBook/MobiFile.kt:75:        upBookCover(true)
app/src/main/java/io/legado/app/model/localBook/PdfFile.kt:79:        upBookCover(true)
app/src/main/java/io/legado/app/model/localBook/UmdFile.kt:63:        upBookCover(true)
app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:47:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/bookmark/AllBookmarkScreen.kt:59:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/explore/ExploreShowViewModel.kt:11:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/ui/book/group/GroupEditSheet.kt:40:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:140:import io.legado.app.ui.widget.components.image.cover.BookCoverImage
app/src/main/java/io/legado/app/ui/book/info/BookInfoSheets.kt:63:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/info/BookInfoViewModel.kt:31:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:66:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:102:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/manga/MangaReaderViewModel.kt:1141:                MangaPageAction.SET_COVER -> actionRepository.setBookCover(
app/src/main/java/io/legado/app/ui/book/read/ReadAloudCapsule.kt:78:import io.legado.app.ui.widget.components.image.cover.BookCoverImage
app/src/main/java/io/legado/app/ui/book/read/sheet/PhotoSheet.kt:20:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:99:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:66:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewViewModel.kt:100:    suspend fun getBookCover(name: String, author: String) = bookRepository.getBookCoverByNameAndAuthor(name, author)
app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:101:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:320:    suspend fun getBookCover(bookName: String, bookAuthor: String): String? {
app/src/main/java/io/legado/app/ui/book/readaloud/ReadAloudBarCapsule.kt:86:import io.legado.app.ui.widget.components.image.cover.BookCoverImage
app/src/main/java/io/legado/app/ui/book/readaloud/morph/ReadAloudMorphState.kt:127:    fun reportBookCoverAnchor(bounds: Rect, cornerRadiusPx: Float) {
app/src/main/java/io/legado/app/ui/book/readaloud/player/PlayerThemeOverride.kt:6:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumContract.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumManageScreen.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumManageViewModel.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumSelectSheet.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfig.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfigContract.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfigScreen.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfigViewModel.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/coverConfig/CoverRuleConfigSheet.kt:1:package io.legado.app.ui.config.coverConfig
app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigViewModel.kt:9:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/ui/main/BookCoverSharedElement.kt:8:object BookCoverSharedElement {
app/src/main/java/io/legado/app/ui/main/MainActivity.kt:100:import io.legado.app.ui.main.bookshelf.BookshelfCoverPreloader
app/src/main/java/io/legado/app/ui/main/MainNavGraph.kt:40:import io.legado.app.core.ui.morph.BookCoverMorphAnchors
app/src/main/java/io/legado/app/ui/main/MainNavKey.kt:83:data object MainRouteSettingsCoverAlbums : MainRoute
app/src/main/java/io/legado/app/ui/main/bookshelf/BookItem.kt:67:import io.legado.app.ui.widget.components.image.cover.BookshelfCover
app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfCoverPreloader.kt:12:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:115:import io.legado.app.ui.widget.components.image.cover.BookshelfCover
app/src/main/java/io/legado/app/ui/main/homepage/modules/BannerModule.kt:33:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/main/homepage/modules/CardModule.kt:37:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/main/homepage/modules/GridRankingModule.kt:40:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/main/homepage/modules/WaterfallModule.kt:33:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/widget/components/book/SearchBookItem.kt:48:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/widget/components/book/SearchBookPreviewSheet.kt:33:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/widget/components/conflict/BookshelfConflictSheet.kt:38:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
app/src/main/java/io/legado/app/ui/widget/components/image/cover/BookshelfCover.kt:21:import io.legado.app.core.ui.morph.BookCoverMorphAnchors
app/src/main/java/io/legado/app/ui/widget/components/image/cover/CoilBookCover.kt:55:import io.legado.app.core.ui.morph.BookCoverMorphAnchors
app/src/main/java/io/legado/app/ui/widget/components/image/cover/CoverBlurBackdrop.kt:17:fun CoverBlurBackdrop(
app/src/main/java/io/legado/app/ui/widget/components/player/PlayerBackground.kt:17:import io.legado.app.ui.widget.components.image.cover.CoverBlurBackdrop
app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateLockedContent.kt:37:import io.legado.app.core.ui.morph.BookCoverMorphAnchors
app/src/main/java/io/legado/app/ui/widget/dialog/PhotoDialog.kt:18:import io.legado.app.model.BookCover
app/src/main/java/io/legado/app/ui/widget/image/CoverImageView.kt:24:import io.legado.app.domain.gateway.CoverSettingsGateway
app/src/test/java/io/legado/app/core/ui/morph/BookMorphTest.kt:20:        BookCoverMorphAnchors.remove("test-key")
app/src/test/java/io/legado/app/core/ui/player/PlayerMorphHostInteractionTest.kt:21:import io.legado.app.data.repository.CoverAlbumRepository
app/src/test/java/io/legado/app/data/repository/Phase2SettingsMappingTest.kt:8:import io.legado.app.domain.model.settings.CoverSettings
app/src/test/java/io/legado/app/feature/explore/ExploreKindSelectSheetTest.kt:15:import io.legado.app.data.repository.CoverAlbumRepository
app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt:32:        assertNotNull(DefaultData.coverRule)
app/src/test/java/io/legado/app/help/config/ThemePackageManagerRollbackTest.kt:5:import io.legado.app.domain.gateway.CoverAlbumGateway
app/src/test/java/io/legado/app/ui/book/info/BookInfoWithSettingsTest.kt:3:import io.legado.app.domain.model.settings.CoverSettings
app/src/test/java/io/legado/app/ui/book/readaloud/ReadAloudBarCapsuleInteractionTest.kt:23:import io.legado.app.data.repository.CoverAlbumRepository
app/src/test/java/io/legado/app/ui/main/MainNavigatorBackStackTest.kt:4:import io.legado.app.core.ui.morph.BookCoverMorphAnchors
app/src/test/java/io/legado/app/ui/main/bookshelf/BookshelfCoverPreloadTest.kt:15:class BookshelfCoverPreloadTest {
app/src/test/java/io/legado/app/ui/widget/components/book/SearchBookCoverSizingTest.kt:6:class SearchBookCoverSizingTest {
app/src/test/java/io/legado/app/ui/widget/components/menuItem/RoundDropdownMenuLazyTest.kt:27:import io.legado.app.data.repository.CoverAlbumRepository
```


---

# 取证块 1：设置页 CoverConfigScreen.kt

- 主文件绝对路径：`N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverConfigScreen.kt`（全文 373 行）
- 本材料内所有形如 `CoverConfigScreen.kt:96-103` 的行号，均指上述主文件；其余文件均写出完整绝对路径或带目录前缀的文件名。
- 取证方式：主文件按行全文读取；辅助文件 `CoverConfigContract.kt`、`CoverConfigViewModel.kt`、`CoverConfig.kt`、`CoverAlbumContract.kt`（同目录）全文读取；另读取 `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\CoverSettings.kt` 与 `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\SplicedColumnGroup.kt` 用于确认字段名与 title 参数；字面文本取自 `res\values\strings.xml`（英文名）与 `res\values-zh-rCN\strings.xml`（中文名）。
- 全程只读，仓库内文件未作任何改动。

---

## 一、设置项逐条清单（共 18 条）

| 序号 | R.string 标题（附中文文案） | 控件类型 | 绑定字段名 | 行号范围 |
| --- | --- | --- | --- | --- |
| 1 | `R.string.only_wifi`「仅 WiFi」 | Switch | `settings.loadOnlyOnWifi` | CoverConfigScreen.kt:96-103 |
| 2 | `R.string.cover_rule`「封面规则」 | Clickable | 未查到（见第五节说明①） | CoverConfigScreen.kt:105-109 |
| 3 | `R.string.use_default_cover`「总是使用默认封面」 | Switch | `settings.useDefaultCover` | CoverConfigScreen.kt:111-118 |
| 4 | `R.string.default_cover`「默认封面」 | Clickable | 未查到（见第五节说明①） | CoverConfigScreen.kt:120-132 |
| 5 | `R.string.cover_show_shadow`「显示字体阴影」 | Switch | `settings.showShadow` | CoverConfigScreen.kt:134-140 |
| 6 | `R.string.cover_show_stroke`「显示字体描边」 | Switch | `settings.showStroke` | CoverConfigScreen.kt:142-148 |
| 7 | `R.string.default_color`「使用默认字体颜色」 | Switch | `settings.useDefaultColor` | CoverConfigScreen.kt:150-156 |
| 8 | `R.string.cover_restrict_ratio`「限制封面比例」 | Switch | `settings.restrictCoverRatio` | CoverConfigScreen.kt:158-165 |
| 9 | `R.string.cover_info_orientation`「封面信息方向」 | Dropdown | `settings.infoOrientation` | CoverConfigScreen.kt:169-180 |
| 10 | `R.string.network_book_badge_setting`「网络书籍角标设置」 | Dropdown | `settings.exploreFilterState`（`selectedValue = settings.exploreFilterState.toString()`，L186） | CoverConfigScreen.kt:184-197 |
| 11 | `R.string.text_color`「正文」 | Clickable（trailingContent = 圆形色块 Box） | `settings.textColor` | CoverConfigScreen.kt:201-220 |
| 12 | `R.string.text_shadow_color`「阴影」 | Clickable（trailingContent = 圆形色块 Box） | `settings.shadowColor` | CoverConfigScreen.kt:222-241 |
| 13 | `R.string.cover_show_name`「显示书名」 | Switch | `settings.showName` | CoverConfigScreen.kt:243-250 |
| 14 | `R.string.cover_show_author`「显示作者」 | Switch | `settings.showAuthor`（另 `enabled = settings.showName`，L256） | CoverConfigScreen.kt:252-260 |
| 15 | `R.string.text_color`「正文」 | Clickable（trailingContent = 圆形色块 Box） | `settings.textColorDark` | CoverConfigScreen.kt:264-283 |
| 16 | `R.string.text_shadow_color`「阴影」 | Clickable（trailingContent = 圆形色块 Box） | `settings.shadowColorDark` | CoverConfigScreen.kt:285-304 |
| 17 | `R.string.cover_show_name`「显示书名」 | Switch | `settings.showNameDark` | CoverConfigScreen.kt:306-313 |
| 18 | `R.string.cover_show_author`「显示作者」 | Switch | `settings.showAuthorDark`（另 `enabled = settings.showNameDark`，L319） | CoverConfigScreen.kt:315-323 |

### 控件类型在源码中的对应原文

- Switch → `SwitchSettingItem(`：CoverConfigScreen.kt:96、111、134、142、150、158、243、252、306、315（共 10 处）
- Clickable → `ClickableSettingItem(`：CoverConfigScreen.kt:105、120、201、222、264、285（共 6 处）
- Dropdown → `DropdownListSettingItem(`：CoverConfigScreen.kt:169、184（共 2 处）
- 色块 → 主文件中没有名为「色块」的独立控件类型；上表第 11、12、15、16 项的 `ClickableSettingItem` 带 `trailingContent = { ... }`（CoverConfigScreen.kt:211、232、274、295），其中为一个 `Box(`，组合了 `.size(28.dp).clip(CircleShape).background(Color(settings.xxx)).border(1.dp, MaterialTheme.colorScheme.outlineVariant, CircleShape)`：
  - CoverConfigScreen.kt:211-219（`Color(settings.textColor)`）
  - CoverConfigScreen.kt:232-240（`Color(settings.shadowColor)`）
  - CoverConfigScreen.kt:274-282（`Color(settings.textColorDark)`）
  - CoverConfigScreen.kt:295-303（`Color(settings.shadowColorDark)`）
- 标题参数 `title =` 共 22 处（含顶栏与分组 title），其中设置项标题 18 处；主文件内未出现字符串字面量标题，`title =` 全部为 `stringResource(R.string.xxx)`。

### 每个设置项被引用的表达式（逐条）

| 序号 | title 行 | 值/状态绑定表达式原文（行） | 触发的 Intent / Sheet（行） |
| --- | --- | --- | --- |
| 1 | CoverConfigScreen.kt:97 | `checked = settings.loadOnlyOnWifi`（L99） | `CoverConfigIntent.SetLoadOnlyOnWifi(value)`（L101） |
| 2 | CoverConfigScreen.kt:106 | `description = stringResource(R.string.cover_rule_summary)`（L107）；无 `checked`/`selectedValue` | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Rule)`（L108） |
| 3 | CoverConfigScreen.kt:112 | `checked = settings.useDefaultCover`（L114） | `CoverConfigIntent.SetUseDefaultCover(value)`（L116） |
| 4 | CoverConfigScreen.kt:121 | `description = selectedAlbum?.let { ... } ?: stringResource(R.string.cover_album_none)`（L122-130）；`selectedAlbum` 定义于 L72-73（`albumState.albums.firstOrNull { it.id == albumState.selectedAlbumId }`）；内含 `it.name`（L123）、`R.string.cover_album_day_night_count` + `it.lightImages.size` + `it.darkImages.size`（L125-128） | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Album)`（L131） |
| 5 | CoverConfigScreen.kt:135 | `checked = settings.showShadow`（L136） | `CoverConfigIntent.SetShowShadow(value)`（L138） |
| 6 | CoverConfigScreen.kt:143 | `checked = settings.showStroke`（L144） | `CoverConfigIntent.SetShowStroke(value)`（L146） |
| 7 | CoverConfigScreen.kt:151 | `checked = settings.useDefaultColor`（L152） | `CoverConfigIntent.SetUseDefaultColor(value)`（L154） |
| 8 | CoverConfigScreen.kt:159 | `checked = settings.restrictCoverRatio`（L161） | `CoverConfigIntent.SetRestrictCoverRatio(value)`（L163） |
| 9 | CoverConfigScreen.kt:170 | `selectedValue = settings.infoOrientation`（L171）；`displayEntries` = `screen_portrait`/`screen_landscape`（L173-174）；`entryValues = arrayOf("0", "1")`（L176） | `CoverConfigIntent.SetInfoOrientation(value)`（L178） |
| 10 | CoverConfigScreen.kt:185 | `selectedValue = settings.exploreFilterState.toString()`（L186）；`displayEntries` = `filter_show_all`/`filter_hide_in_shelf`/`filter_hide_same_name_author`/`filter_show_not_in_shelf_only`（L188-191）；`entryValues = arrayOf("0", "1", "2", "3")`（L193） | `CoverConfigIntent.SetExploreFilterState(value.toInt())`（L195） |
| 11 | CoverConfigScreen.kt:202 | `option = "#${Integer.toHexString(settings.textColor).uppercase()}"`（L203）；色块 `Color(settings.textColor)`（L216） | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.Text))`（L205-209） |
| 12 | CoverConfigScreen.kt:223 | `option = "#${Integer.toHexString(settings.shadowColor).uppercase()}"`（L224）；色块 `Color(settings.shadowColor)`（L237） | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.Shadow))`（L226-230） |
| 13 | CoverConfigScreen.kt:244 | `checked = settings.showName`（L246） | `CoverConfigIntent.SetShowName(value)`（L248） |
| 14 | CoverConfigScreen.kt:253 | `checked = settings.showAuthor`（L255）；`enabled = settings.showName`（L256） | `CoverConfigIntent.SetShowAuthor(value)`（L258） |
| 15 | CoverConfigScreen.kt:265 | `option = "#${Integer.toHexString(settings.textColorDark).uppercase()}"`（L266）；色块 `Color(settings.textColorDark)`（L279） | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.TextDark))`（L268-272） |
| 16 | CoverConfigScreen.kt:286 | `option = "#${Integer.toHexString(settings.shadowColorDark).uppercase()}"`（L287）；色块 `Color(settings.shadowColorDark)`（L300） | `CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.ShadowDark))`（L289-293） |
| 17 | CoverConfigScreen.kt:307 | `checked = settings.showNameDark`（L309） | `CoverConfigIntent.SetShowNameDark(value)`（L311） |
| 18 | CoverConfigScreen.kt:316 | `checked = settings.showAuthorDark`（L318）；`enabled = settings.showNameDark`（L319） | `CoverConfigIntent.SetShowAuthorDark(value)`（L321） |

---

## 二、SplicedColumnGroup 分组标题（title 参数，共 5 个分组调用）

| 序号 | 分组调用（文件:行） | 分组块行号范围 | title 参数原文 | 中文字面文本 | 英文字面文本 |
| --- | --- | --- | --- | --- | --- |
| G1 | CoverConfigScreen.kt:95 | CoverConfigScreen.kt:95-166 | 未传 title 参数（`SplicedColumnGroup {`） | 未查到 | 未查到 |
| G2 | CoverConfigScreen.kt:168 | CoverConfigScreen.kt:168-181 | 未传 title 参数（`SplicedColumnGroup {`） | 未查到 | 未查到 |
| G3 | CoverConfigScreen.kt:183 | CoverConfigScreen.kt:183-198 | `title = stringResource(R.string.network_book_badge_setting)` | 「网络书籍角标设置」 | 「Network Book Badge」 |
| G4 | CoverConfigScreen.kt:200 | CoverConfigScreen.kt:200-261 | `title = stringResource(R.string.day)` | 「白天」 | 「Day」 |
| G5 | CoverConfigScreen.kt:263 | CoverConfigScreen.kt:263-325 | `title = stringResource(R.string.night)` | 「夜间」 | 「Night」 |

分组所含设置项（按第一节序号）：G1 = 1-8；G2 = 9；G3 = 10；G4 = 11-14；G5 = 15-18。

### 组件定义（用于判定 title 缺省行为）

文件：`N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\SplicedColumnGroup.kt`

- `SplicedColumnGroup.kt:42-46`：`fun SplicedColumnGroup(modifier: Modifier = Modifier, title: String = "", items: @Composable ColumnScope.() -> Unit)` —— `title` 默认空串 `""`。
- `SplicedColumnGroup.kt:82`：`if (title.isNotEmpty()) {`
- `SplicedColumnGroup.kt:83-86`：`AdaptiveTitle(text = title, modifier = Modifier.padding(start = 16.dp, bottom = 8.dp))`

即：G1、G2 在调用处未给 `title` 传值，取组件默认值 `""`。

---

## 三、R.string 字面文本对照（标题 / 分组标题 / 描述 / 下拉项）

英文字面文本取自 `N:\HarmonyProjects\legado-with-MD3\app\src\main\res\values\strings.xml`；中文字面文本取自 `N:\HarmonyProjects\legado-with-MD3\app\src\main\res\values-zh-rCN\strings.xml`。列出主文件 `stringResource(...)` 涉及的全部资源名。

| 资源名 | 用途（主文件行） | 英文（values/strings.xml:行） | 中文（values-zh-rCN/strings.xml:行） |
| --- | --- | --- | --- |
| `R.string.cover_config` | 顶栏标题 L79 | `Cover Config`（1279） | `封面设置`（1240） |
| `R.string.only_wifi` | 标题 L97 | `Wi-Fi Only`（1387） | `仅 WiFi`（1329） |
| `R.string.only_wifi_summary` | 描述 L98 | `Load network cover only under wifi`（1388） | `仅在 WiFi 下加载网络封面`（1330） |
| `R.string.cover_rule` | 标题 L106 | `Cover Rules`（1389） | `封面规则`（1331） |
| `R.string.cover_rule_summary` | 描述 L107 | `Use the cover rule to retrieve the cover when entering the details page`（1392） | `进入详情页时使用封面规则重新获取封面`（1334） |
| `R.string.use_default_cover` | 标题 L112 | `Always Show Default Cover`（1206） | `总是使用默认封面`（1175） |
| `R.string.use_default_cover_s` | 描述 L113 | `Always show the default cover, do not show the network cover`（1207） | `总是显示默认封面（不显示网络封面）`（1176） |
| `R.string.default_cover` | 标题 L121 | `Default Cover`（1066） | `默认封面`（1036） |
| `R.string.cover_album_day_night_count` | 描述 L125 | `Light %1$d · Dark %2$d`（2752） | `日间 %1$d · 夜间 %2$d`（2748） |
| `R.string.cover_album_none` | 描述 L130 | `Built-in default cover`（2741） | `应用内置封面`（2737） |
| `R.string.cover_show_shadow` | 标题 L135 | `Show Font Shadow`（2057） | `显示字体阴影`（2000） |
| `R.string.cover_show_stroke` | 标题 L143 | `Show Font Stroke`（2058） | `显示字体描边`（2001） |
| `R.string.default_color` | 标题 L151 | `Use Default Font Color`（2059） | `使用默认字体颜色`（2002） |
| `R.string.cover_restrict_ratio` | 标题 L159 | `Restrict Cover Ratio`（2060） | `限制封面比例`（2003） |
| `R.string.cover_restrict_ratio_summary` | 描述 L160 | `When on, covers are fixed to 5:7; turn off to let search, explore and book info covers follow the original image aspect ratio`（2061） | `开启时封面固定 5:7 显示；关闭后搜索、发现与书籍详情页封面按原图宽高比自适应`（2004） |
| `R.string.cover_info_orientation` | 标题 L170 | `Cover orientation`（2104） | `封面信息方向`（2046） |
| `R.string.screen_portrait` | 下拉项 L173 | `Portrait`（212） | `竖向`（182） |
| `R.string.screen_landscape` | 下拉项 L174 | `Landscape`（211） | `横向`（181） |
| `R.string.network_book_badge_setting` | 分组 title L183 / 标题 L185 | `Network Book Badge`（2105） | `网络书籍角标设置`（2047） |
| `R.string.filter_show_all` | 下拉项 L188 | `Show All`（2106） | `全部显示`（2048） |
| `R.string.filter_hide_in_shelf` | 下拉项 L189 | `Hide Same Source Books in Shelf`（2107） | `隐藏已在书架的同源书籍`（2049） |
| `R.string.filter_hide_same_name_author` | 下拉项 L190 | `Hide Non-Same Source Books in Shelf`（2108） | `隐藏已在书架的非同源书籍`（2050） |
| `R.string.filter_show_not_in_shelf_only` | 下拉项 L191 | `Show Only Books Not in Shelf`（2109） | `只显示不在书架的书籍`（2051） |
| `R.string.day` | 分组 title L200 | `Day`（1025） | `白天`（995） |
| `R.string.text_color` | 标题 L202、L265 | `Text Color`（804） | `正文`（774） |
| `R.string.text_shadow_color` | 标题 L223、L286 | `Shadow`（1993） | `阴影`（1938） |
| `R.string.cover_show_name` | 标题 L244、L307 | `Show Name`（1281） | `显示书名`（1242） |
| `R.string.cover_show_name_summary` | 描述 L245、L308 | `Book title shown on cover`（1282） | `封面上显示书名`（1243） |
| `R.string.cover_show_author` | 标题 L253、L316 | `Show Author`（1283） | `显示作者`（1244） |
| `R.string.cover_show_author_summary` | 描述 L254、L317 | `Author shown on cover`（1284） | `封面上显示作者`（1245） |
| `R.string.night` | 分组 title L263 | `Night`（1030） | `夜间`（1000） |

注：`res` 下另有 `values-zh-rHK\strings.xml`、`values-zh-rTW\strings.xml`、`values-night\strings.xml` 等目录；本材料仅按任务要求取 `res/values/strings.xml` 与 `values-zh-rCN/strings.xml` 两份，其余目录下的同名资源字面文本未读取。

---

## 四、绑定字段归属（辅助文件佐证）

- `CoverConfigContract.kt:7-12`：`data class CoverConfigUiState(val settings: CoverSettings = CoverSettings(), val albumSelection: CoverAlbumSelectionUiState = ..., val activeSheet: CoverConfigSheet? = null, val rule: CoverRuleUiState = ...)`。
- `CoverConfigScreen.kt:70`：`val settings = state.settings`；`CoverConfigScreen.kt:71-73`：`val albumState = state.albumSelection` / `val selectedAlbum = albumState.albums.firstOrNull { it.id == albumState.selectedAlbumId }`。
- `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\CoverSettings.kt:3-26`：`data class CoverSettings(` 字段逐条：`loadOnlyOnWifi: Boolean = false`(4)、`useDefaultCover: Boolean = false`(5)、`restrictCoverRatio: Boolean = true`(10)、`showShadow: Boolean = false`(11)、`showStroke: Boolean = true`(12)、`useDefaultColor: Boolean = true`(13)、`textColor: Int = -16777216`(14)、`shadowColor: Int = -16777216`(15)、`showName: Boolean = true`(16)、`showAuthor: Boolean = true`(17)、`textColorDark: Int = -1`(18)、`shadowColorDark: Int = -1`(19)、`showNameDark: Boolean = true`(20)、`showAuthorDark: Boolean = true`(21)、`infoOrientation: String = "0"`(22)、`exploreFilterState: Int = 0`(23)、`defaultCover: String = ""`(24)、`defaultCoverDark: String = ""`(25)。
- `CoverConfigViewModel.kt:53-113`：`onIntent`；`CoverConfigViewModel.kt:55-86` 的 `updateSettings { it.copy(...) }` 逐条对应字段：`loadOnlyOnWifi`(56)、`useDefaultCover`(58)、`restrictCoverRatio`(60)、`showShadow`(62)、`showStroke`(64)、`useDefaultColor`(66)、`infoOrientation`(68)、`exploreFilterState`(70)、`showName`(72)、`showAuthor`(74)、`showNameDark`(76)、`showAuthorDark`(78)、`textColor`(80)、`shadowColor`(82)、`textColorDark`(84)、`shadowColorDark`(86)；`CoverConfigViewModel.kt:115-117`：`private fun updateSettings(transform: (CoverSettings) -> CoverSettings) { viewModelScope.launch { settingsGateway.update(transform) } }`。
- `CoverConfigContract.kt:34-59`：`CoverConfigIntent` 全部子类；`CoverConfigContract.kt:21-25`：`CoverConfigSheet`（`Rule` / `Album` / `Color(field)`）；`CoverConfigContract.kt:27-32`：`enum class CoverColorField { Text, Shadow, TextDark, ShadowDark }`。
- `CoverConfig.kt:6-26`：`@Deprecated("使用 CoverSettingsGateway.currentSettings") object CoverConfig`，为旧字段包装：`loadCoverOnlyWifi → settings.loadOnlyOnWifi`(9)、`useDefaultCover`(10)、`coverShowShadow → settings.showShadow`(11)、`coverShowStroke`(12)、`coverDefaultColor → settings.useDefaultColor`(13)、`defaultCover`(14)、`coverTextColor → settings.textColor`(15)、`coverShadowColor`(16)、`coverShowName`(17)、`coverShowAuthor`(18)、`defaultCoverDark`(19)、`coverTextColorN → settings.textColorDark`(20)、`coverShadowColorN`(21)、`coverShowNameN`(22)、`coverShowAuthorN`(23)、`coverInfoOrientation`(24)、`exploreFilterState`(25)。
- `CoverAlbumContract.kt:22-25`：`data class CoverAlbumSelectionUiState(val albums: ImmutableList<CoverAlbumItemUi> = persistentListOf(), val selectedAlbumId: String? = null)`；`CoverAlbumContract.kt:8-13`：`CoverAlbumItemUi(id, name, lightImages, darkImages)`。

---

## 五、说明与「未查到」清单

说明①：第一节第 2、4 项为 `ClickableSettingItem`，主文件内没有出现 `settings.*` 配置字段名；其可见绑定为 `onClick` 触发的 `CoverConfigIntent.ShowSheet(...)` 以及 `description` 中引用的 `selectedAlbum` / `albumState` 表达式（逐条见第一节「被引用的表达式」表）。按要求「查不到的写『未查到』」，这两项的「绑定字段名」列标为「未查到」，未补写字段名。

全部「未查到」项：

1. 第 2 项 `R.string.cover_rule`（CoverConfigScreen.kt:105-109）的绑定字段名：主文件内未出现 `settings.*` 配置字段 → 未查到。
2. 第 4 项 `R.string.default_cover`（CoverConfigScreen.kt:120-132）的绑定字段名：主文件内未出现 `settings.*` 配置字段 → 未查到。
3. 分组 G1（CoverConfigScreen.kt:95）与分组 G2（CoverConfigScreen.kt:168）的 `title` 参数：调用处未传值 → 其 title 字面文本未查到（组件定义默认 `title: String = ""`，SplicedColumnGroup.kt:44；渲染条件 `if (title.isNotEmpty())`，SplicedColumnGroup.kt:82）。
4. 字符串字面量标题：主文件 `title =` 全部为 `stringResource(R.string.xxx)`，未出现字符串字面量标题 → 该项未查到。
5. R.string 字面文本：第三节所列全部资源名在 `res/values/strings.xml` 与 `res/values-zh-rCN/strings.xml` 均查到，无「未查到」；`res/values-zh-rHK/`、`res/values-zh-rTW/`、`res/values-night/` 下的同名字面文本未读取（本材料未列，未标「未查到」）。

---

## 六、主文件内其余可视组件（非设置项，如实列出，不并入第一节表格）

| 组件调用 | 行号范围 | 关键参数 |
| --- | --- | --- |
| `AppScaffold(` | CoverConfigScreen.kt:75-86 | `topBar = { ... }` |
| `GlassMediumFlexibleTopAppBar(` | CoverConfigScreen.kt:78-84 | `title = stringResource(R.string.cover_config)`（L79） |
| `TopBarNavigationButton(` | CoverConfigScreen.kt:82 | `onClick = onBackClick` |
| `LazyColumn(` | CoverConfigScreen.kt:87-93 | `contentPadding = adaptiveContentPadding(top = ..., bottom = 120.dp)`（L89-92） |
| `CoverRuleConfigSheet(` | CoverConfigScreen.kt:329-334 | `show = state.activeSheet == CoverConfigSheet.Rule`（L330）、`state = state.rule`（L331） |
| `CoverAlbumSelectSheet(` | CoverConfigScreen.kt:337-346 | 外层 `if (state.activeSheet == CoverConfigSheet.Album)`（L336）、`state = albumState`（L339）、`onManage` 内 `onNavigateToCoverAlbums()`（L343） |
| `ColorPickerSheet(` | CoverConfigScreen.kt:357-371 | 外层 `(state.activeSheet as? CoverConfigSheet.Color)?.field?.let { field -> ... }`（L349）、`initialColor = when (field) { ... }`（L350-355，分支取 `settings.textColor` / `settings.shadowColor` / `settings.textColorDark` / `settings.shadowColorDark`）、`onColorSelected` 内 `SetTextColor` / `SetShadowColor` / `SetTextColorDark` / `SetShadowColorDark`（L362-368） |

导入行中的相关控件：`SwitchSettingItem`（CoverConfigScreen.kt:29）、`ClickableSettingItem`（CoverConfigScreen.kt:27）、`DropdownListSettingItem`（CoverConfigScreen.kt:28）、`SplicedColumnGroup`（CoverConfigScreen.kt:25）、`ColorPickerSheet`（CoverConfigScreen.kt:26）。


---

# 取证块 2：封面相册（封面图集）

取证范围：上游仓库 `N:\HarmonyProjects\legado-with-MD3`，只读检索与读取。行号按含空行的总行数计（与任务给出的 164/449/169/508/25 行一致）。本文只陈述代码文本里写出的内容。

## 0. 路径缩写表（正文中 `简称:行` 均指下表绝对路径文件的对应行）

| 简称 | 绝对路径 |
| --- | --- |
| `CoverAlbum.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\CoverAlbum.kt` |
| `CoverAlbumSelectSheet.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverAlbumSelectSheet.kt` |
| `CoverAlbumManageScreen.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverAlbumManageScreen.kt` |
| `CoverAlbumManageViewModel.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverAlbumManageViewModel.kt` |
| `CoverAlbumRepository.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\data\repository\CoverAlbumRepository.kt` |
| `CoverAlbumGateway.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\gateway\CoverAlbumGateway.kt` |
| `CoverAlbumUseCase.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\usecase\CoverAlbumUseCase.kt` |
| `CoverAlbumContract.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverAlbumContract.kt` |
| `LocalPreferences.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\data\local\preferences\LocalPreferences.kt` |
| `SettingsRepository.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\data\repository\SettingsRepository.kt` |
| `PreferKey.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\constant\PreferKey.kt` |
| `AppConfig.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\help\config\AppConfig.kt` |
| `AppConfigStore.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\help\config\AppConfigStore.kt` |
| `CoverSettings.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\CoverSettings.kt` |
| `CoverConfigContract.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverConfigContract.kt` |
| `CoverConfigViewModel.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverConfigViewModel.kt` |
| `CoverConfigScreen.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\config\coverConfig\CoverConfigScreen.kt` |
| `appModule.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\di\appModule.kt` |
| `BookCover.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\model\BookCover.kt` |
| `CoilBookCover.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\image\cover\CoilBookCover.kt` |
| `PlayerThemeOverride.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\book\readaloud\player\PlayerThemeOverride.kt` |
| `BookInfoScreen.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\book\info\BookInfoScreen.kt` |
| `ThemePackageManager.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\help\config\ThemePackageManager.kt` |
| `ThemeExportData.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\ThemeExportData.kt` |
| `MainNavGraph.kt` | `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\main\MainNavGraph.kt` |

## 1. 相册数据存储位置（绝对路径约定、文件名、目录拼接）

- `CoverAlbumRepository.kt:41-45` `companion object` 内常量：`private const val FORMAT_VERSION = 2`（:42）、`private const val INDEX_FILE_NAME = "albums.json"`（:43）、`private const val LEGACY_DEFAULT_ALBUM_ID = "default-cover"`（:44）。
- `CoverAlbumRepository.kt:49-52` `rootDir = File(context.getExternalFilesDir(null) ?: context.filesDir, "cover_albums")`：根目录为应用外部文件目录（取不到时回退 `context.filesDir`）下再拼子目录 `cover_albums`。
- `CoverAlbumRepository.kt:53` `indexFile = File(rootDir, INDEX_FILE_NAME)`：索引文件为 `rootDir/albums.json`。
- `CoverAlbumRepository.kt:308` `val albumDir = File(rootDir, albumId).apply { mkdirs() }`：每个相册的图片目录为 `rootDir/<albumId>`。
- `CoverAlbumRepository.kt:459` `File(File(rootDir, albumId), fileName)`：单张图片路径由 `rootDir/<albumId>/<fileName>` 拼出。
- `CoverAlbumRepository.kt:326` `val target = File(albumDir, "$id.$extension")`；`CoverAlbumRepository.kt:334-336` 把 `target.name`、`target.absolutePath` 写入 `CoverAlbumImage`；`CoverAlbumRepository.kt:336` `path = target.absolutePath`（绝对路径字符串）。
- `CoverAlbumRepository.kt:350` `rootDir.mkdirs()`（persistAlbums 内先建根目录）；`CoverAlbumRepository.kt:362` `val temp = File(rootDir, "$INDEX_FILE_NAME.tmp")`（临时文件 `albums.json.tmp`）；`CoverAlbumRepository.kt:367-378` `java.nio.file.Files.move(temp, indexFile, ATOMIC_MOVE / REPLACE_EXISTING)` 原子替换，失败时去掉 `ATOMIC_MOVE` 再 move。
- 依赖注册：`appModule.kt:507` `single<CoverAlbumGateway> { CoverAlbumRepository(get(), get()) }`；`appModule.kt:460` `singleOf(::CoverAlbumUseCase)`。

## 2. albums.json 的 JSON 结构（字段名、类型、含义、默认值）

数据类定义在 `CoverAlbumRepository.kt:487-507`，用 `@Keep` 与 `@SerializedName` 标注，由 `GSON.toJson` 写出（`CoverAlbumRepository.kt:364`）、`GSON.fromJson` 读入（`CoverAlbumRepository.kt:386`）。

顶层 `StoredCoverAlbumIndex`（`CoverAlbumRepository.kt:488-493`）：
- `formatVersion`：`Int`，序列化名 `"formatVersion"`，默认值 `FORMAT_VERSION`（即 2）（`CoverAlbumRepository.kt:489-490`）。
- `albums`：`List<StoredCoverAlbum>`，序列化名 `"albums"`，默认值 `emptyList()`（`CoverAlbumRepository.kt:491-492`）。

`albums` 数组元素 `StoredCoverAlbum`（`CoverAlbumRepository.kt:496-507`）：
- `id`：`String`，序列化名 `"id"`，默认值 `""`（`CoverAlbumRepository.kt:497-498`）。相册唯一标识。
- `name`：`String`，序列化名 `"name"`，默认值 `""`（`CoverAlbumRepository.kt:499-500`）。相册名称。
- `lightImages`：`List<String>`，序列化名 `"lightImages"`，默认值 `emptyList()`（`CoverAlbumRepository.kt:501-502`）。白天图的文件名列表（仅存 `fileName`，不含路径）。
- `darkImages`：`List<String>`，序列化名 `"darkImages"`，默认值 `emptyList()`（`CoverAlbumRepository.kt:503-504`）。夜间图的文件名列表。
- `images`：`List<String>`，序列化名 `"images"`，默认值 `emptyList()`（`CoverAlbumRepository.kt:505-506`）。旧格式（formatVersion < 2）用的单列图片文件名。

写出映射：`CoverAlbumRepository.kt:351-361`，`lightImages = album.lightImages.map { it.fileName }`、`darkImages = album.darkImages.map { it.fileName }`（:357-358），即 JSON 只落文件名，图片实际路径在加载时按 `rootDir/<albumId>/<fileName>` 还原（`CoverAlbumRepository.kt:457-466`）。

读入与版本兼容：`CoverAlbumRepository.kt:382-455` `loadAlbums(selection)`：
- `CoverAlbumRepository.kt:383` `if (!indexFile.isFile) return emptyList()`。
- `CoverAlbumRepository.kt:386` `GSON.fromJson(it, StoredCoverAlbumIndex::class.java)`。
- `CoverAlbumRepository.kt:390-405`：`stored.formatVersion >= FORMAT_VERSION` 时 `lightFileNames = album.lightImages`、`darkFileNames = album.darkImages`；旧版本时按 `selection.darkAlbumId` / `selection.lightAlbumId` 把 `album.images` 归入 dark 或 light。
- `CoverAlbumRepository.kt:409-422`：把文件名列表经 `mapExistingImages` 还原成 `CoverAlbumImage`。
- `CoverAlbumRepository.kt:425-447`：旧版本且 light/dark 选择键指向不同相册时，把 darkAlbum 的 `darkImages` 通过 `copyImages` 复制到 lightAlbum 并 `album.copy(darkImages = copiedDarkImages)`。
- `CoverAlbumRepository.kt:448-450`：`stored.formatVersion < FORMAT_VERSION` 时调用 `persistAlbums(albums)` 回写为新格式。
- `CoverAlbumRepository.kt:452-454`：解析异常 `AppLog.put("读取封面图集失败\n...")`，`getOrDefault(emptyList())`。

运行期内存模型（非 JSON）：`CoverAlbum.kt:5-10` `data class CoverAlbum(id: String, name: String, lightImages: List<CoverAlbumImage>, darkImages: List<CoverAlbumImage>)`；`CoverAlbum.kt:12-16` `data class CoverAlbumImage(id: String, fileName: String, path: String)`；`CoverAlbum.kt:18-20` `data class CoverAlbumSelection(val albumId: String? = null)`（只含一个 `albumId` 字段，默认 null）；`CoverAlbum.kt:22-25` `data class CoverAlbumImageInput(displayName: String, openStream: () -> InputStream)`。

## 3. CRUD 与相关动作逐函数（函数名 + 文件:行 + 做了什么）

### 3.1 接口 / 用例层（声明与转发）

`CoverAlbumGateway.kt:8-29` 接口 `CoverAlbumGateway` 成员：
- `CoverAlbumGateway.kt:10` `val albums: StateFlow<List<CoverAlbum>>`（查：全部相册流）。
- `CoverAlbumGateway.kt:11` `val selection: StateFlow<CoverAlbumSelection>`（查：当前选择流）。
- `CoverAlbumGateway.kt:13` `fun selectedImagePaths(isDark: Boolean): List<String>`（查/选图）。
- `CoverAlbumGateway.kt:15` `suspend fun createAlbum(name: String): String`（增）。
- `CoverAlbumGateway.kt:16-20` `suspend fun importAlbum(name, lightImages, darkImages): String`（导入）。
- `CoverAlbumGateway.kt:21` `suspend fun renameAlbum(albumId, name)`（改）。
- `CoverAlbumGateway.kt:22` `suspend fun deleteAlbum(albumId)`（删）。
- `CoverAlbumGateway.kt:23-27` `suspend fun addImages(albumId, isDark, images)`（增图）。
- `CoverAlbumGateway.kt:28` `suspend fun removeImage(albumId, isDark, imageId)`（删图）。
- `CoverAlbumGateway.kt:29` `suspend fun selectAlbum(albumId: String?)`（选相册）。

`CoverAlbumUseCase.kt:6-38` 逐一对 `gateway` 做转发：`albums`（:10）、`selection`（:11）、`selectedImagePaths`（:13）、`createAlbum`（:15）、`importAlbum`（:17-21）、`renameAlbum`（:23-24）、`deleteAlbum`（:26）、`addImages`（:28-32）、`removeImage`（:34-35）、`selectAlbum`（:37）。

### 3.2 仓储层公开动作（CoverAlbumRepository.kt）

- `selectedImagePaths(isDark: Boolean): List<String>` — `CoverAlbumRepository.kt:90-96`：取 `_albums.value.firstOrNull { it.id == _selection.value.albumId }`，按 `if (isDark) it.darkImages else it.lightImages` 取对应列表，`.map { it.path }`，无匹配相册时 `.orEmpty()`。
- `createAlbum(name: String): String` — `CoverAlbumRepository.kt:98-109`：`operationMutex.withLock` 内 `CoverAlbum(id = Uuid.random().toString(), name = name.trim(), lightImages = emptyList(), darkImages = emptyList())`（:100-105），`replaceAlbums(_albums.value + album)`（:106），返回 `album.id`（:107）。
- `importAlbum(name, lightImages, darkImages): String` — `CoverAlbumRepository.kt:111-133`：`albumId = Uuid.random().toString()`（:117），`copyImages` 分别复制白天/夜间图（:118-119），构造 `CoverAlbum`（:120-125），`runCatching { replaceAlbums(_albums.value + album) }.onFailure { File(rootDir, albumId).deleteRecursively() }.getOrThrow()`（:126-130），返回 `albumId`（:131）。
- `renameAlbum(albumId, name)` — `CoverAlbumRepository.kt:135-146`：`_albums.value.map { if (album.id == albumId) album.copy(name = name.trim()) else album }` 后 `replaceAlbums`。
- `deleteAlbum(albumId)` — `CoverAlbumRepository.kt:148-158`：`filterNot { it.id == albumId }` 后 `replaceAlbums`（:150-151）；若 `_selection.value.albumId == albumId` 则 `persistSelection(albumId = null)`（:152-154）；`File(rootDir, albumId).deleteRecursively()`（:155）；`syncLegacyCoverPaths()`（:156）。
- `addImages(albumId, isDark, images)` — `CoverAlbumRepository.kt:160-187`：`images.isEmpty()` 直接返回（:165）；`copyImages(albumId, images)`（:168）；`isDark` 为真时 `it.copy(darkImages = (it.darkImages + imported).distinctBy { image -> image.id })`（:173-176），否则 `lightImages` 同理（:177-182）；`syncLegacyCoverPaths()`（:185）。
- `removeImage(albumId, isDark, imageId)` — `CoverAlbumRepository.kt:189-221`：定位 album / image（:195-197），按 `isDark` 从 `darkImages` 或 `lightImages` 中 `filterNot { item.id == imageId }`（:200-209）；`replaceAlbums` 后取 `updatedAlbum`，若 `(lightImages + darkImages).none { it.path == image.path }` 则 `File(image.path).delete()`（:215-218）；`syncLegacyCoverPaths()`（:219）。
- `selectAlbum(albumId: String?)` — `CoverAlbumRepository.kt:223-229`：`albumId != null && _albums.value.none { it.id == albumId }` 时直接返回（:225）；否则 `persistSelection(albumId)`（:226）与 `syncLegacyCoverPaths()`（:227）。

### 3.3 仓储层私有辅助动作（CoverAlbumRepository.kt）

- `migrateLegacyCoversIfNeeded()` — `CoverAlbumRepository.kt:231-284`（详见第 7 节）。
- `persistSelection(albumId: String?)` — `CoverAlbumRepository.kt:286-292`：`_selection.value = CoverAlbumSelection(albumId = albumId)`（:287），`preferences.updatePreference(LocalPreferencesKeys.SELECTED_COVER_ALBUM_ID, albumId.orEmpty())`（:288-291）。
- `syncLegacyCoverPaths()` — `CoverAlbumRepository.kt:294-301`：`AppConfigStore.putAll(mapOf(PreferKey.defaultCover to selectedImagePaths(isDark = false).joinToString(","), PreferKey.defaultCoverDark to selectedImagePaths(isDark = true).joinToString(",")))`。
- `copyImages(albumId, inputs): List<CoverAlbumImage>` — `CoverAlbumRepository.kt:303-342`：`inputs.isEmpty()` 返回 `emptyList()`（:307）；`File(rootDir, albumId).mkdirs()`（:308）；逐个 input 取扩展名（:311-315），写临时文件 `.${Uuid.random()}.tmp`（:316），用 `MessageDigest.getInstance("SHA-256")` + `DigestInputStream` 计算摘要（:317-324），`id = digest.digest().joinToString("") { "%02x".format(it) }`（:325），目标 `File(albumDir, "$id.$extension")`（:326），目标存在则删临时文件、否则 `renameTo` 或 `copyTo`（:327-332），构造 `CoverAlbumImage(id = target.name, fileName = target.name, path = target.absolutePath)`（:333-337）；失败 `AppLog.put("导入封面图集图片失败\n...")` 并 `getOrNull()`（:338-340）。
- `replaceAlbums(albums)` — `CoverAlbumRepository.kt:344-347`：`persistAlbums(albums)` 后 `_albums.value = albums`。
- `persistAlbums(albums)` — `CoverAlbumRepository.kt:349-380`：构造 `StoredCoverAlbumIndex`（:351-361），写 `albums.json.tmp`（:362-365），`Files.move` 原子替换到 `indexFile`（:366-379）。
- `loadAlbums(selection): List<CoverAlbum>` — `CoverAlbumRepository.kt:382-455`（详见第 2 节）。
- `List<String>.mapExistingImages(albumId)` — `CoverAlbumRepository.kt:457-466`：`File(File(rootDir, albumId), fileName)`，`file.isFile` 为真才 `mapNotNull` 成 `CoverAlbumImage(id = file.name, fileName = file.name, path = file.absolutePath)`，否则丢弃。
- `String.toExistingFiles(): List<File>` — `CoverAlbumRepository.kt:468-475`：`split(",")` → `trim` → 过滤空 → `File` → `filter(File::isFile)`。
- `List<File>.toInputs()` — `CoverAlbumRepository.kt:477-479`：`CoverAlbumImageInput(file.name) { file.inputStream() }`。
- `InitialSelection` — `CoverAlbumRepository.kt:481-485`：`data class InitialSelection(val albumId: String?, val lightAlbumId: String?, val darkAlbumId: String?)`。

### 3.4 UI 层动作（Intent / Effect / 选图）

`CoverAlbumContract.kt:35-57` `CoverAlbumIntent` 取值：`CreateClick`（:36）、`EditClick(albumId)`（:37）、`RenameClick(albumId)`（:38）、`DeleteClick(albumId)`（:39）、`SaveName(name)`（:40）、`ConfirmDelete`（:41）、`AddImagesClick(albumId, isDark)`（:42）、`ImagesSelected(albumId, isDark, uriStrings)`（:43-47）、`RemoveImage(albumId, isDark, imageId)`（:49-53）、`DismissEditor`（:55）、`DismissDialog`（:56）。

`CoverAlbumManageViewModel.kt:50-87` `onIntent` 分派：`CreateClick`→`CoverAlbumDialog.Create`（:52）；`EditClick`→`editingAlbumId`（:53）；`RenameClick`→`CoverAlbumDialog.Rename`（:54-57）；`DeleteClick`→`CoverAlbumDialog.Delete`（:59-62）；`SaveName`→`saveName`（:64）；`ConfirmDelete`→`confirmDelete`（:65）；`AddImagesClick`→发 `CoverAlbumEffect.SelectImages`（:66-70）；`ImagesSelected`→`addImages`（:72-76）；`RemoveImage`→`removeImage`（:78-82）；`DismissEditor`/`DismissDialog` 清状态（:84-85）。

- `saveName(name)` — `CoverAlbumManageViewModel.kt:89-108`：`name.trim()` 空则返回（:90-91）；`CoverAlbumDialog.Create` 分支调 `coverAlbumUseCase.createAlbum(trimmedName)` 并把返回 id 写入 `editingAlbumId`（:96-99）；`Rename` 分支调 `renameAlbum`（:101-103）。
- `confirmDelete()` — `CoverAlbumManageViewModel.kt:110-117`：`dialog as? Delete` 后 `coverAlbumUseCase.deleteAlbum(activeDialog.albumId)`（:115）。
- `addImages(albumId, isDark, uriStrings)` — `CoverAlbumManageViewModel.kt:119-134`：把每个 uri 包成 `CoverAlbumImageInput(displayName = queryDisplayName(uri), openStream = { context.contentResolver.openInputStream(uri) ?: error(...) })`（:122-130），调 `coverAlbumUseCase.addImages(albumId, isDark, inputs)`（:132）。
- `removeImage(...)` — `CoverAlbumManageViewModel.kt:136-140`：调 `coverAlbumUseCase.removeImage(albumId, isDark, imageId)`。
- `queryDisplayName(uri)` — `CoverAlbumManageViewModel.kt:142-152`：`contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), ...)` 取显示名，取不到回退 `"cover_image"`。
- `launchOperation(block)` — `CoverAlbumManageViewModel.kt:154-168`：`viewModelScope.launch(Dispatchers.IO)`，异常发 `CoverAlbumEffect.ShowMessage`。

选图器（选图动作）：
- `CoverAlbumManageScreen.kt:80-94` `rememberLauncherForActivityResult(ActivityResultContracts.GetMultipleContents())`，回调把 uris 转成 `CoverAlbumIntent.ImagesSelected(albumId, imageTargetIsDark, uris.map { it.toString() })`。
- `CoverAlbumManageScreen.kt:96-108` `LaunchedEffect` 收集 `effects`，`CoverAlbumEffect.SelectImages` 时记下 `albumId` / `isDark` 并 `imagePicker.launch("image/*")`（:99-103）。
- `CoverAlbumManageScreen.kt:78-79` `imageTargetAlbumId` / `imageTargetIsDark` 两个 remember 状态。

选择弹层与配置页连线：
- `CoverAlbumSelectSheet.kt:34-88` `CoverAlbumSelectSheet(show, state, onSelect, onManage, onDismissRequest)`：先渲染「无」项 `onSelect(null)`（:61-71），再 `state.albums.forEach` 渲染各相册 `onSelect(album.id)`（:72-85）。
- `CoverConfigScreen.kt:336-345`：`state.activeSheet == CoverConfigSheet.Album` 时显示 `CoverAlbumSelectSheet`，`onSelect = { onIntent(CoverConfigIntent.SelectAlbum(it)) }`（:340），`onManage` 跳 `onNavigateToCoverAlbums()`（:341-344）。
- `CoverConfigViewModel.kt:93-95` `SelectAlbum` → `viewModelScope.launch(Dispatchers.IO) { coverAlbumUseCase.selectAlbum(intent.id) }`。
- `CoverConfigViewModel.kt:36-49` combine `coverAlbumUseCase.albums` / `selection` / `settingsGateway.settings` 生成 `CoverAlbumSelectionUiState(albums = albums.map { it.toUi() }, selectedAlbumId = selection.albumId)`。
- `CoverConfigViewModel.kt:142-151` `CoverAlbum.toUi()` 把 `lightImages` / `darkImages` 映射为 `CoverAlbumImageUi(id, path)`。
- `CoverAlbumManageViewModel.kt:32-48` `uiState = combine(albums, selection, editingAlbumId, dialog)` → `CoverAlbumManageUiState(albums = albums.map { it.toUi() }.toImmutableList(), selectedAlbumId = selection.albumId, ...)`。
- `MainNavGraph.kt:147` 导入 `CoverAlbumManageRouteScreen`。

### 3.5 导入 / 导出（主题包路径）

导入动作（仓储层）：`CoverAlbumRepository.kt:111-133` `importAlbum`（见 3.2）。

导出动作在五个主文件内：未查到。主题包相关函数在 `ThemePackageManager.kt`：
- `exportCoverAlbums(zip, preferredAlbumId)` — `ThemePackageManager.kt:699-741`：`albums.value.associateBy { it.id }`（:703），`selectedAlbumId = preferredAlbumId?.takeIf(albumsById::containsKey) ?: selection.value.albumId`（:704-706），只导出选中相册（`selectedIds = listOfNotNull(selectedAlbumId)`，:707），`refById = selectedIds.associateWith { "album_0" }`（:708），白天写 `cover-albums/$albumRef/light/image_$index.$extension`、夜间写 `cover-albums/$albumRef/dark/image_$index.$extension`（:712-732），返回 `ExportedCoverData(albums, selection(albumRef = ...))`（:735-740）。
- `copyCoverAlbumsToFolder(root, preferredAlbumId)` — `ThemePackageManager.kt:613-655`：结构同 `exportCoverAlbums`，把图片 `input.copyToPackageFile(root, entryPath)`（:638），路径同样为 `cover-albums/$albumRef/$group/image_$index.$extension`（:636）。
- `importCoverAlbums(root, albums, importedIds)` — `ThemePackageManager.kt:778-810`：校验 `album.ref` 非空且不重复（:786-789），`uniqueImportedAlbumName(album.name, existingNames)`（:799），调 `coverAlbumUseCase.importAlbum(name, lightImages = toInputs(album.lightImages), darkImages = toInputs(album.darkImages))`（:800-804），返回 `ref -> albumId` 映射（:806-809）。
- `importLegacyCoverAlbums(albumName, appliedAssets)` — `ThemePackageManager.kt:812-845`：`appliedAssets.lightCoverPaths.toExistingFiles()` / `darkCoverPaths.toExistingFiles()`（:818-819），有图时 `importAlbum`（:826-830），随后 `coverAlbumUseCase.selectAlbum(albumId)`（:836），异常时删除 `importedIds` 中的相册（:838-844）。
- `ThemeExportData.kt:102` `val selectedCoverAlbumId: String? = null`；`ThemePackageManager.kt:1233` `data class ThemePackageCoverAlbum`（含 `lightImages` / `darkImages`）。

### 3.6 排序动作

五个主文件内检索 `sort` / `reorder` / `drag` / `swap` / `order` / `move(`：`CoverAlbumRepository.kt:367` 与 `CoverAlbumRepository.kt:374` 的 `java.nio.file.Files.move` 为文件移动（albums.json.tmp → albums.json），与相册列表顺序无关；其余无匹配。相册列表顺序在 `CoverAlbumRepository.kt:106`、`CoverAlbumRepository.kt:127`、`CoverAlbumRepository.kt:275`、`CoverAlbumRepository.kt:439-445` 中表现为 `_albums.value + album` / `filterNot { ... } + album` 的列表拼接顺序。相册排序函数、拖拽排序 Intent、排序字段：未查到（五个主文件 + `CoverAlbumContract.kt` + `CoverAlbumGateway.kt` + `CoverAlbumUseCase.kt` 内）。

### 3.7 动作计数（用于回复摘要口径）

- `CoverAlbumGateway.kt:8-29` 接口成员共 10 个：2 个 StateFlow 属性（:10、:11）+ 8 个函数（:13、:15、:16、:21、:22、:23、:28、:29）。
- `CoverAlbumUseCase.kt:10-37` 对应 10 个转发成员。
- `CoverAlbumRepository.kt` 中 `override` 动作 8 个（:90、:98、:111、:135、:148、:160、:189、:223）+ 私有辅助函数 10 个（:231、:286、:294、:303、:344、:349、:382、:457、:468、:477）。
- `CoverAlbumManageViewModel.kt` 私有动作函数 5 个（:89 `saveName`、:110 `confirmDelete`、:119 `addImages`、:136 `removeImage`、:142 `queryDisplayName`、:154 `launchOperation` 共 6 个）。

## 4. 日 / 夜两套图的区分（字段命名、文件命名、选择逻辑）

### 4.1 字段命名

- 运行期模型：`CoverAlbum.kt:8` `val lightImages: List<CoverAlbumImage>`、`CoverAlbum.kt:9` `val darkImages: List<CoverAlbumImage>`。
- JSON 落盘：`CoverAlbumRepository.kt:501-502` `@SerializedName("lightImages") val lightImages: List<String>`、`CoverAlbumRepository.kt:503-504` `@SerializedName("darkImages") val darkImages: List<String>`；写出时 `CoverAlbumRepository.kt:357-358` 分别 `map { it.fileName }`。
- UI 状态：`CoverAlbumContract.kt:11` `lightImages: ImmutableList<CoverAlbumImageUi>`、`CoverAlbumContract.kt:12` `darkImages: ImmutableList<CoverAlbumImageUi>`；`CoverAlbumContract.kt:22-25` `CoverAlbumSelectionUiState` 含 `albums` / `selectedAlbumId`。
- 旧版遗留单列字段：`CoverAlbumRepository.kt:505-506` `@SerializedName("images") val images: List<String>`。

### 4.2 文件命名

- `CoverAlbumRepository.kt:326` 目标文件名 `"$id.$extension"`，`id` 为图片内容 SHA-256 十六进制（`CoverAlbumRepository.kt:317`、`CoverAlbumRepository.kt:325`），`extension` 取自 `displayName.substringAfterLast('.', "img")`（`CoverAlbumRepository.kt:311-315`）。白天图与夜间图共用同一套命名规则，文件名上不带 light/dark 字样；两套图靠两个独立 `List` 字段区分。
- 图片目录：`CoverAlbumRepository.kt:308` `File(rootDir, albumId)`，白天和夜间图片都放在同一个相册目录里。
- 主题包内路径带分组名：`ThemePackageManager.kt:722` `cover-albums/$albumRef/$group/image_$index.$extension`，`ThemePackageManager.kt:731-732` 传入 `"light"` / `"dark"`；`ThemePackageManager.kt:636`、`ThemePackageManager.kt:645-646` 同。

### 4.3 选择逻辑（白天用哪套、夜间用哪套）

- `CoverAlbumRepository.kt:90-96` `selectedImagePaths(isDark)`：`if (isDark) it.darkImages else it.lightImages`（:93）。即 `isDark == false` 取 `lightImages`（白天），`isDark == true` 取 `darkImages`（夜间）。
- 编辑页 tab：`CoverAlbumManageScreen.kt:306-307` `var selectedTab by remember(album?.id) { mutableIntStateOf(0) }` / `val isDark = selectedTab == 1`；`CoverAlbumManageScreen.kt:320-327` `CardTabRow` 的标题为 `R.string.day` / `R.string.night`（:322-323）；`CoverAlbumManageScreen.kt:328` `val images = if (isDark) album?.darkImages.orEmpty() else album?.lightImages.orEmpty()`。
- 预览图：`CoverAlbumSelectSheet.kt:75-76` `album.lightImages.firstOrNull()?.path ?: album.darkImages.firstOrNull()?.path`；`CoverAlbumManageScreen.kt:240-241` 同（先白天后夜间）。
- 计数文案：`CoverAlbumSelectSheet.kt:77-78`、`CoverAlbumSelectSheet.kt:143-152`、`CoverAlbumManageScreen.kt:266-274` 用 `R.string.cover_album_day_night_count` 传 `lightImageCount` / `darkImageCount`（或 `album.lightImages.size` / `album.darkImages.size`）。
- 旧配置键同步：`CoverAlbumRepository.kt:294-301` `syncLegacyCoverPaths()` 把白天列表写 `PreferKey.defaultCover`、夜间列表写 `PreferKey.defaultCoverDark`（逗号拼接）；`PreferKey.kt:108` `const val defaultCover = "defaultCover"`、`PreferKey.kt:109` `const val defaultCoverDark = "defaultCoverDark"`；`CoverSettings.kt:24-25` `val defaultCover: String = ""` / `val defaultCoverDark: String = ""`。
- 消费端日夜判定：
  - `BookCover.kt:68` `coverAlbumUseCase.selectedImagePaths(isNightTheme)`；`BookCover.kt:84` `selectedImagePaths(isNight)`（`getRandomDefaultPath(seed, isNight: Boolean = isNightTheme)`，`BookCover.kt:80-82`）。
  - `CoilBookCover.kt:142-143` `if (isNight) coverSettings.defaultCoverDark else coverSettings.defaultCover`；`CoilBookCover.kt:318-319` 同。
  - `PlayerThemeOverride.kt:35-36` `if (isNight) coverSettings.defaultCoverDark else coverSettings.defaultCover`。
  - `BookInfoScreen.kt:826-827` `if (isNight) defaultCoverDark else defaultCover`。
- 旧格式按选择键拆分：`CoverAlbumRepository.kt:392-405`、`CoverAlbumRepository.kt:425-447` 在 `formatVersion < FORMAT_VERSION` 时用 `selection.lightAlbumId` / `selection.darkAlbumId` 决定 `album.images` 归 light 还是 dark。

## 5. 三个 LocalPreferences 选择键（键名字符串、定义位置、逐处读写）

定义位置（都在 `LocalPreferences.kt` 的 `object LocalPreferencesKeys` 内，`LocalPreferences.kt:15`）：
- `LocalPreferences.kt:61` `val SELECTED_COVER_ALBUM_ID = stringPreferencesKey("selected_cover_album_id")` → 键名字符串 `"selected_cover_album_id"`（albumId）。
- `LocalPreferences.kt:62` `val SELECTED_LIGHT_COVER_ALBUM_ID = stringPreferencesKey("selected_light_cover_album_id")` → 键名字符串 `"selected_light_cover_album_id"`（lightAlbumId）。
- `LocalPreferences.kt:63` `val SELECTED_DARK_COVER_ALBUM_ID = stringPreferencesKey("selected_dark_cover_album_id")` → 键名字符串 `"selected_dark_cover_album_id"`（darkAlbumId）。
- 附带迁移标记：`LocalPreferences.kt:60` `val COVER_ALBUM_MIGRATED = booleanPreferencesKey("cover_album_migrated")` → `"cover_album_migrated"`。
- DataStore 名：`LocalPreferences.kt:13` `preferencesDataStore(name = "local_ui_status")`。
- 读写接口：`SettingsRepository.kt:107` `fun <T : Any> getPreference(key: Preferences.Key<T>, defaultValue: T): Flow<T>`；`SettingsRepository.kt:112` `suspend fun <T : Any> updatePreference(key: Preferences.Key<T>, value: T)`；`SettingsRepository.kt:52` `val localPreferences = context.localDataStore.data`。

读位置（`preferences.getPreference(...).first()`，均在 `CoverAlbumRepository.kt:55-70` `initialSelection = runBlocking { InitialSelection(...) }` 内）：
- `CoverAlbumRepository.kt:57-60` `SELECTED_COVER_ALBUM_ID`，默认 `""`，`.first().ifBlank { null }`。
- `CoverAlbumRepository.kt:61-64` `SELECTED_LIGHT_COVER_ALBUM_ID`，默认 `""`，`.first().ifBlank { null }`。
- `CoverAlbumRepository.kt:65-68` `SELECTED_DARK_COVER_ALBUM_ID`，默认 `""`，`.first().ifBlank { null }`。
- `CoverAlbumRepository.kt:238-241` `COVER_ALBUM_MIGRATED`，默认 `false`，`.first()`（在 `migrateLegacyCoversIfNeeded` 内）。

三键读入后的合并：`CoverAlbumRepository.kt:75-81` `_selection = MutableStateFlow(CoverAlbumSelection(albumId = initialSelection.albumId ?: initialSelection.lightAlbumId ?: initialSelection.darkAlbumId))`（优先级 albumId → lightAlbumId → darkAlbumId）；`CoverAlbumRepository.kt:72` `_albums = MutableStateFlow(loadAlbums(initialSelection))`；`CoverAlbumRepository.kt:481-485` `InitialSelection` 三字段。

写位置（`preferences.updatePreference`）：
- `CoverAlbumRepository.kt:252-255` `SELECTED_COVER_ALBUM_ID`，值 `_selection.value.albumId.orEmpty()`（`migrateLegacyCoversIfNeeded` 的 `migrated && !needsRecovery` 早返回分支）。
- `CoverAlbumRepository.kt:288-291` `SELECTED_COVER_ALBUM_ID`，值 `albumId.orEmpty()`（`persistSelection` 内）。
- `CoverAlbumRepository.kt:281` `COVER_ALBUM_MIGRATED`，值 `true`。

`SELECTED_LIGHT_COVER_ALBUM_ID` / `SELECTED_DARK_COVER_ALBUM_ID` 的写入位置：对全仓库 `.kt` 检索键名（`SELECTED_LIGHT_COVER_ALBUM_ID`、`SELECTED_DARK_COVER_ALBUM_ID`、`selected_light_cover_album_id`、`selected_dark_cover_album_id`），除 `LocalPreferences.kt:62` / `LocalPreferences.kt:63` 定义与 `CoverAlbumRepository.kt:62` / `CoverAlbumRepository.kt:66` 读取外，未查到 `updatePreference` 写入。

`persistSelection` 调用点：`CoverAlbumRepository.kt:153`（deleteAlbum 内，选中项被删时 `albumId = null`）、`CoverAlbumRepository.kt:226`（selectAlbum 内）、`CoverAlbumRepository.kt:236`（migrate 内清空失效选择）、`CoverAlbumRepository.kt:276`（migrate 内设为 `LEGACY_DEFAULT_ALBUM_ID`）。

## 6. 空相册的行为（没有任何图 / 没有选中相册时渲染什么）

- 管理页相册列表为空：`CoverAlbumManageScreen.kt:144-166` `if (state.albums.isEmpty())` → 居中 `Box`（`Alignment.Center`，:149）内 `Column`：`AppIcon(Icons.Outlined.Collections, size = 48.dp, tint = onSurfaceVariant)`（:155-160）+ `AppText(stringResource(R.string.cover_album_empty), color = onSurfaceVariant)`（:161-164）。否则 `LazyColumn` + `items(state.albums, key = { it.id })` 渲染 `CoverAlbumCard`（:167-189）。
- 相册内无图片（卡片预览）：`CoverAlbumManageScreen.kt:240-255` `preview = album.lightImages.firstOrNull()?.path ?: album.darkImages.firstOrNull()?.path`，`preview == null` 时渲染 `AppIcon(Icons.Outlined.Collections, tint = onSurfaceVariant)`（:249-254），否则 `AsyncImage(model = preview, contentScale = ContentScale.Crop)`（:242-248）。
- 相册内无图片（编辑器网格）：`CoverAlbumManageScreen.kt:328` `images = if (isDark) album?.darkImages.orEmpty() else album?.lightImages.orEmpty()`，`LazyVerticalGrid(columns = GridCells.Fixed(3))`（:329-337）的 `items(images, key = { it.id })`（:338-342）为空列表时无格子。
- 选择弹层「无选中相册」项：`CoverAlbumSelectSheet.kt:61-71` 固定第一项 `name = stringResource(R.string.cover_album_none)`、`imagePath = null`、`lightImageCount = null`、`darkImageCount = null`、`selected = selectedId == null`（:66）、`onClick` 调 `onSelect(null)` + `onDismissRequest()`（:67-70）。
- 选择弹层条目无图：`CoverAlbumSelectSheet.kt:122-135` `imagePath == null` 时渲染 `AppIcon(Icons.Outlined.Collections, tint = onSurfaceVariant)`（:129-135），否则 `AsyncImage`（:122-128）；`CoverAlbumSelectSheet.kt:143` `lightImageCount != null && darkImageCount != null` 才显示 `R.string.cover_album_day_night_count` 文案。
- 无选中相册 / 选中相册无图时的数据层：`CoverAlbumRepository.kt:90-96` `selectedImagePaths` 在无匹配相册或对应列表为空 `.map { it.path }.orEmpty()` → 空 `List<String>`；`CoverAlbumRepository.kt:294-301` `syncLegacyCoverPaths` 把空列表 `joinToString(",")` 写成空字符串。
- 消费端空列表：`BookCover.kt:70-72` `paths.isEmpty()` → `appCtx.resources.getDrawable(R.drawable.image_cover_default, null)`；`BookCover.kt:85` `paths.isEmpty()` → `return null`；`CoilBookCover.kt:66` `internal const val DefaultCoverPath = "use_default_cover"`；`CoilBookCover.kt:95-96` `isDefaultCoverPath` 判空。
- 选中态标签：`CoverAlbumManageScreen.kt:275-281` `if (selected)` 时追加 `AppText(stringResource(R.string.cover_album_selected))`；`CoverAlbumSelectSheet.kt:155-161` `if (selected)` 时 `AppIcon(Icons.Default.Check)`。

## 7. 迁移遗留 `migrateLegacyCoversIfNeeded` 的行为

- 函数位置：`CoverAlbumRepository.kt:231-284` `private suspend fun migrateLegacyCoversIfNeeded()`。
- 触发位置：`CoverAlbumRepository.kt:84-88` `init { scope.launch { migrateLegacyCoversIfNeeded() } }`；`scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)`（`CoverAlbumRepository.kt:47`）；函数体用 `operationMutex.withLock`（`CoverAlbumRepository.kt:232`）。
- 失效选择清理（函数体开头）：`CoverAlbumRepository.kt:233-237` 若 `_selection.value.albumId != null && _albums.value.none { it.id == _selection.value.albumId }`，则 `persistSelection(albumId = null)`。
- 触发条件相关变量：
  - `CoverAlbumRepository.kt:238-241` `migrated = preferences.getPreference(LocalPreferencesKeys.COVER_ALBUM_MIGRATED, false).first()`。
  - `CoverAlbumRepository.kt:242-244` `legacyLight = AppConfigStore.getString(PreferKey.defaultCover).orEmpty().toExistingFiles()`；`AppConfigStore.kt:86` `fun getString(key: String): String? = preferences.compatDsString(key)`。
  - `CoverAlbumRepository.kt:245-247` `legacyDark = AppConfigStore.getString(PreferKey.defaultCoverDark).orEmpty().toExistingFiles()`。
  - `CoverAlbumRepository.kt:248-250` `needsRecovery = _albums.value.isEmpty() && _selection.value.albumId == null && (legacyLight.isNotEmpty() || legacyDark.isNotEmpty())`。
  - `CoverAlbumRepository.kt:251-258` `if (migrated && !needsRecovery)`：`updatePreference(SELECTED_COVER_ALBUM_ID, _selection.value.albumId.orEmpty())`（:252-255）、`syncLegacyCoverPaths()`（:256）、`return`。
- 从哪迁到哪：来源为 `PreferKey.defaultCover`（`PreferKey.kt:108`）/ `PreferKey.defaultCoverDark`（`PreferKey.kt:109`）这两个旧配置键里逗号分隔、经 `toExistingFiles()`（`CoverAlbumRepository.kt:468-475`）过滤后仍存在的文件；目标为固定 id `LEGACY_DEFAULT_ALBUM_ID = "default-cover"`（`CoverAlbumRepository.kt:44`）的相册，图片经 `copyImages(LEGACY_DEFAULT_ALBUM_ID, ...)`（`CoverAlbumRepository.kt:268`、`CoverAlbumRepository.kt:272`）写入 `File(rootDir, "default-cover")` 目录（`CoverAlbumRepository.kt:308`）。
- 覆盖 / 合并策略（`CoverAlbumRepository.kt:260-283`）：
  - `CoverAlbumRepository.kt:262` `existing = updatedAlbums.firstOrNull { it.id == LEGACY_DEFAULT_ALBUM_ID }`。
  - `CoverAlbumRepository.kt:263-274` 构造 `CoverAlbum(id = LEGACY_DEFAULT_ALBUM_ID, name = existing?.name ?: context.getString(R.string.default_cover), lightImages = (existing?.lightImages.orEmpty() + copyImages(...)).distinctBy { it.id }, darkImages = (existing?.darkImages.orEmpty() + copyImages(...)).distinctBy { it.id })`：保留同名旧相册的已有图片，与旧配置键复制进来的图片拼接后按 `id` 去重。
  - `CoverAlbumRepository.kt:275` `updatedAlbums = updatedAlbums.filterNot { it.id == album.id } + album`（先移除旧 `default-cover` 项，再把合并后的相册追加到列表末尾）。
  - `CoverAlbumRepository.kt:276` `persistSelection(album.id)`（把选择设为该迁移相册）。
  - `CoverAlbumRepository.kt:278-280` `if (updatedAlbums != _albums.value) replaceAlbums(updatedAlbums)`。
  - `CoverAlbumRepository.kt:281` `preferences.updatePreference(LocalPreferencesKeys.COVER_ALBUM_MIGRATED, true)`。
  - `CoverAlbumRepository.kt:282` `syncLegacyCoverPaths()`。
  - `legacyLight` / `legacyDark` 都为空时（`CoverAlbumRepository.kt:261` 条件不成立），`updatedAlbums` 保持 `_albums.value`，仍执行 :281 写迁移标记与 :282 同步路径。
- 另有旧格式（formatVersion < 2）兼容迁移在 `loadAlbums` 内：`CoverAlbumRepository.kt:382-455`（按 `selection.lightAlbumId` / `selection.darkAlbumId` 拆分 `album.images`、复制 dark 图到 light 相册、`persistAlbums` 回写新格式），详见第 2 节。

## 8. 辅助参考文件里与本块相关的其他行

- `AppConfig.kt:18-20` 注释「已废弃的同步只读配置门面。新代码必须注入具体 Gateway」；`AppConfig.kt:78` `val useDefaultCover get() = cover.useDefaultCover`。
- `AppConfigStore.kt:40` `object AppConfigStore`；`AppConfigStore.kt:86` `getString`；`AppConfigStore.kt:103` `fun putAll(values: Map<String, Any?>) = requireCore().putAll(values)`。
- `CoverConfigContract.kt:7-12` `CoverConfigUiState(settings, albumSelection, activeSheet, rule)`，`albumSelection: CoverAlbumSelectionUiState = CoverAlbumSelectionUiState()`（:9）。
- `CoverAlbumContract.kt:59-62` `CoverAlbumEffect.SelectImages(albumId, isDark)` / `ShowMessage(message)`；`CoverAlbumContract.kt:64-68` `CoverAlbumDialog.Create / Rename(albumId, currentName) / Delete(albumId, name)`。
- `CoverAlbumManageScreen.kt:383-418` `CoverAlbumDialogs`（Create/Rename 用 `CoverAlbumNameDialog`，Delete 用 `AppAlertDialog`）；`CoverAlbumManageScreen.kt:420-449` `CoverAlbumNameDialog`（`if (name.isNotBlank()) onSave(name)`，:435）。

## 9. 「未查到」清单

- 相册排序函数、拖拽排序入口、排序字段、排序 Intent：未查到（五个主文件、`CoverAlbumContract.kt`、`CoverAlbumGateway.kt`、`CoverAlbumUseCase.kt` 内）。
- 五个主文件内的相册「导出」函数：未查到（`exportCoverAlbums` / `copyCoverAlbumsToFolder` 位于 `ThemePackageManager.kt:699` / `ThemePackageManager.kt:613`）。
- `SELECTED_LIGHT_COVER_ALBUM_ID` / `SELECTED_DARK_COVER_ALBUM_ID` 两个键的 `updatePreference` 写入位置：未查到（全仓库 `.kt` 检索）。
- 五个主文件内把 `lightImages` / `darkImages` 写进文件名的命名规则：未查到（文件名按 SHA-256 + 扩展名，`CoverAlbumRepository.kt:325-326`；两套图由两个 List 字段区分）。
- `CoverAlbumSelection` 中的 `lightAlbumId` / `darkAlbumId` 字段：未查到（`CoverAlbum.kt:18-20` 只有 `albumId` 一个字段；三键读入后合并进 `initialSelection`，`CoverAlbumRepository.kt:75-81`）。
- `R.string.cover_album_empty` / `R.string.cover_album_none` / `R.string.cover_album_selected` / `R.string.default_cover` / `R.string.day` / `R.string.night` / `R.string.cover_album_day_night_count` 的字符串字面值：本块未读取 `strings.xml`，未查到具体文案。
- 图片实际字节、albums.json 实际文件内容：本块只读取源码，未查到运行期数据文件。


---

# 取证块 3：封面规则 — 代码事实清单

- 本清单只陈述代码里写了什么。每条事实后附「文件:行」。查不到的写「未查到」。
- 路径根（下称 `JAVA`）：`N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\`
- assets 根：`N:\HarmonyProjects\legado-with-MD3\app\src\main\assets\`
- 正文里 `xxx/yyy.kt:NNN` 的 `xxx/yyy.kt` 均相对 `JAVA`，与 `JAVA + xxx/yyy.kt` 等价；涉及具体文件落点时另给绝对路径。
- 两个主文件：`JAVA + ui/config/coverConfig/CoverRuleConfigSheet.kt`（83 行）、`JAVA + model/BookCover.kt`（306 行）。

---

## 1. CoverRule 完整字段清单

### 1.1 类定位
- 全仓 `class CoverRule` 仅一处：`model/BookCover.kt:285`，内嵌于 `object BookCover`（`model/BookCover.kt:49` `object BookCover : KoinComponent`，`@Keep` 在 `model/BookCover.kt:48`，object 结束于 `model/BookCover.kt:306`）。
- 声明：`model/BookCover.kt:284` `@Keep`；`model/BookCover.kt:285` `@Keep` 之下的 `data class CoverRule(`；`model/BookCover.kt:295` `) : BaseSource {`。
- 字段区间 `model/BookCover.kt:286`–`model/BookCover.kt:294`，共 **9 个字段**。

### 1.2 逐字段（字段名 / 类型 / 默认值 / 注释与含义）
1. `model/BookCover.kt:286` `var enable: Boolean = true,` — 字段名 `enable`，类型 `Boolean`，默认值 `true`。字段级注释/含义在 `model/BookCover.kt:286` 未查到。
2. `model/BookCover.kt:287` `var searchUrl: String,` — 字段名 `searchUrl`，类型 `String`，无默认值。字段级注释/含义在 `model/BookCover.kt:287` 未查到。
3. `model/BookCover.kt:288` `var coverRule: String,` — 字段名 `coverRule`，类型 `String`，无默认值。字段级注释/含义在 `model/BookCover.kt:288` 未查到。
4. `model/BookCover.kt:289` `override var concurrentRate: String? = null,` — 字段名 `concurrentRate`，类型 `String?`，默认值 `null`，`override`。接口声明 `data/entities/BaseSource.kt:35` `var concurrentRate: String?`，注释「并发率」在 `data/entities/BaseSource.kt:33`（注释块 `data/entities/BaseSource.kt:32-34`）。
5. `model/BookCover.kt:290` `override var loginUrl: String? = null,` — 字段名 `loginUrl`，类型 `String?`，默认值 `null`，`override`。接口声明 `data/entities/BaseSource.kt:40` `var loginUrl: String?`，注释「登录地址」在 `data/entities/BaseSource.kt:38`（注释块 `data/entities/BaseSource.kt:37-39`）。
6. `model/BookCover.kt:291` `override var loginUi: String? = null,` — 字段名 `loginUi`，类型 `String?`，默认值 `null`，`override`。接口声明 `data/entities/BaseSource.kt:45` `var loginUi: String?`，注释「登录UI」在 `data/entities/BaseSource.kt:43`（注释块 `data/entities/BaseSource.kt:42-44`）。
7. `model/BookCover.kt:292` `override var header: String? = null,` — 字段名 `header`，类型 `String?`，默认值 `null`，`override`。接口声明 `data/entities/BaseSource.kt:50` `var header: String?`，注释「请求头」在 `data/entities/BaseSource.kt:48`（注释块 `data/entities/BaseSource.kt:47-49`）。
8. `model/BookCover.kt:293` `override var jsLib: String? = null,` — 字段名 `jsLib`，类型 `String?`，默认值 `null`，`override`。接口声明 `data/entities/BaseSource.kt:60` `var jsLib: String?`，注释「js库」在 `data/entities/BaseSource.kt:58`（注释块 `data/entities/BaseSource.kt:57-59`）。
9. `model/BookCover.kt:294` `override var enabledCookieJar: Boolean? = false,` — 字段名 `enabledCookieJar`，类型 `Boolean?`，默认值 `false`，`override`。接口声明 `data/entities/BaseSource.kt:55` `var enabledCookieJar: Boolean?`，注释「启用cookieJar」在 `data/entities/BaseSource.kt:53`（注释块 `data/entities/BaseSource.kt:52-54`）。

- 接口 `BaseSource`：`data/entities/BaseSource.kt:31` `interface BaseSource : JsExtensions {`，类注释「可在js里调用,source.xxx()」在 `data/entities/BaseSource.kt:27-29`。`data/entities/BaseSource.kt:62` `override fun getTag(): String`；`data/entities/BaseSource.kt:64` `fun getKey(): String`；`data/entities/BaseSource.kt:66-68` `override fun getSource(): BaseSource? { return this }`。
- 注意：CoverRule 中 `jsLib` 在 `model/BookCover.kt:293`、`enabledCookieJar` 在 `model/BookCover.kt:294`；BaseSource 中 `enabledCookieJar` 在 `data/entities/BaseSource.kt:55`、`jsLib` 在 `data/entities/BaseSource.kt:60`，两处声明顺序不同。

### 1.3 类内方法
- `model/BookCover.kt:297-299` `override fun getTag(): String { return searchUrl }`（`model/BookCover.kt:297` 签名，`model/BookCover.kt:298` `return searchUrl`）。
- `model/BookCover.kt:301-303` `override fun getKey(): String { return searchUrl }`（`model/BookCover.kt:301` 签名，`model/BookCover.kt:302` `return searchUrl`）。

### 1.4 配置界面暴露的字段（辅助）
- `ui/config/coverConfig/CoverRuleConfigSheet.kt:25-30` `fun CoverRuleConfigSheet(show: Boolean, state: CoverRuleUiState, onIntent: (CoverConfigIntent) -> Unit, onDismissRequest: () -> Unit)`。
- `ui/config/coverConfig/CoverRuleConfigSheet.kt:61-65` `CheckboxItem(checked = state.enabled, onCheckedChange = { onIntent(CoverConfigIntent.SetRuleEnabled(it)) })`（`:63` `checked = state.enabled`，`:64` `SetRuleEnabled`）。
- `ui/config/coverConfig/CoverRuleConfigSheet.kt:67-72` `AppTextField(value = state.searchUrl, onValueChange = { onIntent(CoverConfigIntent.SetRuleSearchUrl(it)) }, label = stringResource(R.string.search_via_url))`（`:68` `value`，`:69` `onValueChange`，`:70` `label`）。
- `ui/config/coverConfig/CoverRuleConfigSheet.kt:74-80` `AppTextField(value = state.coverRule, onValueChange = { onIntent(CoverConfigIntent.SetRuleExpression(it)) }, label = stringResource(R.string.cover_rule_edit), minLines = 3)`（`:75` `value`，`:76` `onValueChange`，`:77` `label`，`:79` `minLines = 3`）。
- `ui/config/coverConfig/CoverRuleConfigSheet.kt:31-53` `AppModalBottomSheet`（`:34` `title = stringResource(R.string.cover_rule)`；`:40` `onIntent(CoverConfigIntent.RestoreDefaultRule)`；`:49` `onIntent(CoverConfigIntent.SaveRule)`）。
- 界面里列出的字段为 `enable` / `searchUrl` / `coverRule` 三个，分别见 `ui/config/coverConfig/CoverRuleConfigSheet.kt:63`、`:68`、`:75`；其余 6 个 `override` 字段在该文件内未列编辑项。
- `ui/config/coverConfig/CoverConfigContract.kt:15-19` `data class CoverRuleUiState(val enabled: Boolean = false, val searchUrl: String = "", val coverRule: String = "")`；`:54-58` Intent：`SetRuleEnabled` / `SetRuleSearchUrl` / `SetRuleExpression`（`:54-56`）、`RestoreDefaultRule`（`:57`）、`SaveRule`（`:58`）；`:7-12` `CoverConfigUiState`（`:11` `val rule: CoverRuleUiState = CoverRuleUiState()`）。
- `ui/config/coverConfig/CoverConfigScreen.kt:329-334` 调用 `CoverRuleConfigSheet(show = state.activeSheet == CoverConfigSheet.Rule, state = state.rule, onIntent = onIntent, onDismissRequest = { onIntent(CoverConfigIntent.DismissSheet) })`。
- `ui/config/coverConfig/CoverConfigViewModel.kt:119-126` `private fun loadRule() { viewModelScope.launch(Dispatchers.IO) { val rule = BookCover.getCoverRule(); _uiState.update { it.copy(rule = CoverRuleUiState(rule.enable, rule.searchUrl, rule.coverRule)) } } }`（`:121` 取 `getCoverRule()`，`:123` 取三字段）。
- `ui/config/coverConfig/CoverConfigViewModel.kt:128-139` `private fun saveRule()`：`:130-133` `if (state.searchUrl.isBlank() || state.coverRule.isBlank()) { _effects.tryEmit(CoverConfigEffect.ShowToast(R.string.cover_rule_fields_required)); return }`；`:135` `val rule = BookCover.CoverRule(state.enabled, state.searchUrl, state.coverRule)`；`:136` `if (rule == DefaultData.coverRule) BookCover.delCoverRule() else BookCover.saveCoverRule(rule)`；`:137` `_uiState.update { it.copy(activeSheet = null) }`。

---

## 2. 封面规则存在哪个文件

### 2.1 键与文件名常量
- `model/BookCover.kt:51` `private const val coverRuleConfigKey = "legadoCoverRuleConfig"`。
- `model/BookCover.kt:52` `const val configFileName = "coverRule.json"`。

### 2.2 运行期存储位置
- 运行期主存不是独立规则文件，而是 `CacheManager` 的键值：`model/BookCover.kt:247` `GSON.fromJsonObject<CoverRule>(CacheManager.get(coverRuleConfigKey))`（读），`model/BookCover.kt:277` `CacheManager.put(coverRuleConfigKey, json)`（写），`model/BookCover.kt:281` `CacheManager.delete(coverRuleConfigKey)`（删）。
- `help/CacheManager.kt:52` `object CacheManager {`；`help/CacheManager.kt:58` `fun put(key: String, value: Any, saveTime: Int = 0)`（`:64` `val valueStr = value.toString()`，`:65` `putMemory(key, valueStr)`，`:66` `val cache = Cache(key, valueStr, deadline)`，`:67` `appDb.cacheDao.insert(cache)`）；`help/CacheManager.kt:85-96` `fun get(key: String): String?`（`:86-88` 先查内存 LruCache，`:89` `appDb.cacheDao.get(key)`，`:90-94` deadline 校验，`:95` `return null`）；`help/CacheManager.kt:98-107` `fun get(key: String, onlyDisk: Boolean): String?`；`help/CacheManager.kt:149-153` `fun delete(key: String)`（`:150` `appDb.cacheDao.delete(key)`，`:151` `deleteMemory(key)`，`:152` `ACache.get().remove(key)`）。
- 键值底层是 Room 表：`data/entities/Cache.kt:7` `@Entity(tableName = "caches", indices = [(Index(value = ["key"], unique = true))])`；`data/entities/Cache.kt:8` `data class Cache(`；`data/entities/Cache.kt:10` `val key: String = ""`；`data/entities/Cache.kt:11` `var value: String? = null`；`data/entities/Cache.kt:12` `var deadline: Long = 0L`。
- DAO：`data/dao/CacheDao.kt:12` `@Query("select * from caches where `key` = :key")`；`data/dao/CacheDao.kt:15-16` 带 deadline 的查询；`data/dao/CacheDao.kt:18-19` `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg cache: Cache)`；`data/dao/CacheDao.kt:21-22` `@Query("delete from caches where `key` = :key") fun delete(key: String)`。

### 2.3 JSON 文件（备份/恢复）
- `coverRule.json` 用于备份/恢复：`help/storage/Backup.kt:97` 列入 `backupFileNames` 数组。
- 目录约定：`help/storage/Backup.kt:60-61` `val backupPath: String by lazy { appCtx.filesDir.getFile("backup").createFolderIfNotExist().absolutePath }`（`appCtx.filesDir` 下 `backup` 子目录）。绝对路径形态：`{appCtx.filesDir}/backup/coverRule.json`，文件名取自 `model/BookCover.kt:52` `configFileName`。
- 备份写入：`help/storage/Backup.kt:251-256` `if (!BackupConfig.backupIgnoreCoverConfig) { BookCover.getConfig()?.let { FileUtils.createFileIfNotExist(backupPath + File.separator + BookCover.configFileName).writeText(GSON.toJson(it)) } }`（`:251` 条件，`:252` `getConfig()`，`:253` 拼路径，`:254` `writeText(GSON.toJson(it))`）。
- 恢复读取：`help/storage/Restore.kt:337-344` `File(path, BookCover.configFileName).takeIf { it.exists() && !BackupConfig.ignoreCoverConfig }?.runCatching { val json = readText(); BookCover.saveCoverRule(json) }?.onFailure { AppLog.put("恢复封面规则出错\n${it.localizedMessage}", it) }`（`:337` 拼文件名，`:338` `exists()` 与开关，`:340` `readText()`，`:341` `saveCoverRule(json)`，`:343` 失败日志）。

### 2.4 默认规则文件
- `help/DefaultData.kt:88-94` `val coverRule: BookCover.CoverRule by lazy { val json = String(appCtx.assets.open("defaultData/coverRule.json").readBytes()); GSON.fromJsonObject<BookCover.CoverRule>(json).getOrThrow() }`（`:90` `assets.open("defaultData/coverRule.json")`，`:93` `GSON.fromJsonObject<BookCover.CoverRule>(json).getOrThrow()`）。
- 绝对路径：`N:\HarmonyProjects\legado-with-MD3\app\src\main\assets\defaultData\coverRule.json`。
- 内容 `assets/defaultData/coverRule.json:1-5`：`:2` `"enable": true,`；`:3` `"searchUrl": "data:;base64,{{java.base64Encode(key)}},{\"type\":\"lyc\"}"`；`:4` `"coverRule":` 值为 `@js:` 脚本（`java.hexDecodeToString(result)` 取 key；`ajaxAll` 请求 `https://pre-api.tuishujun.com/api/searchBook` 与 `http://m.ypshuo.com/api/novel/search`；jsonpath `$.data.data[*]`；书名/作者匹配后 `return char.cover` 或 `char.novel_img`；无匹配 `return ''`）。

### 2.5 读写位置汇总
- 读：`model/BookCover.kt:246-249` `getConfig()` → `help/CacheManager.kt:85-96` `get()` → `data/dao/CacheDao.kt:12`。
- 写：`model/BookCover.kt:276-278` `saveCoverRule(json: String)` → `help/CacheManager.kt:58-69` `put()` → `data/dao/CacheDao.kt:18-19`。
- 删：`model/BookCover.kt:280-282` `delCoverRule()` → `help/CacheManager.kt:149-153` `delete()` → `data/dao/CacheDao.kt:21-22`。
- 备份写文件：`help/storage/Backup.kt:251-256`；恢复读文件：`help/storage/Restore.kt:337-344`。

---

## 3. 五个函数：位置、签名、输入输出、内部逻辑

五函数均位于 `model/BookCover.kt`。

### 3.1 getCoverRule
- 位置 `model/BookCover.kt:242-244`。
- 签名：`model/BookCover.kt:242` `fun getCoverRule(): CoverRule`（无入参；返回 `CoverRule`）。
- 输入：无参数；隐式读 `getConfig()`（`:243`）与 `DefaultData.coverRule`（`:243`）。
- 输出：`CoverRule`。
- 逻辑：`model/BookCover.kt:243` `return getConfig() ?: DefaultData.coverRule`（`getConfig()` 非 null 直接返回；为 null 时返回 `DefaultData.coverRule`，见 `help/DefaultData.kt:88-94`）。

### 3.2 getConfig
- 位置 `model/BookCover.kt:246-249`。
- 签名：`model/BookCover.kt:246` `fun getConfig(): CoverRule?`（无入参；返回 `CoverRule?`）。
- 输入：无参数；隐式读 `CacheManager.get(coverRuleConfigKey)`（`:247`）。
- 输出：`CoverRule?`。
- 逻辑：`model/BookCover.kt:247` `return GSON.fromJsonObject<CoverRule>(CacheManager.get(coverRuleConfigKey))`，`:248` `.getOrNull()`。
- 反序列化实现 `utils/GsonExtensions.kt:61-68` `inline fun <reified T> Gson.fromJsonObject(json: String?): Result<T>`（`:62` `return kotlin.runCatching {`，`:63-65` `if (json == null) { throw JsonSyntaxException("解析字符串为空") }`，`:66` `fromJson(json, genericType<T>()) as T`）。`getOrNull()` 在 `runCatching` 结果为 failure 时返回 null。

### 3.3 saveCoverRule（两个重载）
- 重载 A：`model/BookCover.kt:271-274`，签名 `model/BookCover.kt:271` `fun saveCoverRule(config: CoverRule)`（入参 `config: CoverRule`；返回 `Unit`）。逻辑：`model/BookCover.kt:272` `val json = GSON.toJson(config)`；`:273` `saveCoverRule(json)`（转调重载 B）。
- 重载 B：`model/BookCover.kt:276-278`，签名 `model/BookCover.kt:276` `fun saveCoverRule(json: String)`（入参 `json: String`；返回 `Unit`）。逻辑：`model/BookCover.kt:277` `CacheManager.put(coverRuleConfigKey, json)`。
- 输入：`config: CoverRule` 或 `json: String`；输出：均无返回（`Unit`）。
- 调用方：`ui/config/coverConfig/CoverConfigViewModel.kt:136` `BookCover.saveCoverRule(rule)`；`help/storage/Restore.kt:341` `BookCover.saveCoverRule(json)`。

### 3.4 delCoverRule
- 位置 `model/BookCover.kt:280-282`。
- 签名：`model/BookCover.kt:280` `fun delCoverRule()`（无入参；返回 `Unit`）。
- 输入：无；输出：无返回（`Unit`）。
- 逻辑：`model/BookCover.kt:281` `CacheManager.delete(coverRuleConfigKey)`。
- 调用方：`ui/config/coverConfig/CoverConfigViewModel.kt:136` `BookCover.delCoverRule()`（rule 等于默认规则分支）。

### 3.5 searchCover
- 位置 `model/BookCover.kt:251-269`。
- 签名：`model/BookCover.kt:251` `suspend fun searchCover(book: Book): String?`（入参 `book: Book`；返回 `String?`）。
- 逐行逻辑：
  - `model/BookCover.kt:252` `val config = getCoverRule()`。
  - `model/BookCover.kt:253-255` `if (!config.enable || config.searchUrl.isBlank() || config.coverRule.isBlank()) { return null }`（`:254` `return null`）。
  - `model/BookCover.kt:256-262` `val analyzeUrl = AnalyzeUrl(config.searchUrl, book.name, source = config, coroutineContext = currentCoroutineContext(), hasLoginHeader = false)`（`:257` `config.searchUrl`，`:258` `book.name`，`:259` `source = config`，`:260` `coroutineContext = currentCoroutineContext()`，`:261` `hasLoginHeader = false`）。
  - `model/BookCover.kt:263` `val res = analyzeUrl.getStrResponseAwait()`。
  - `model/BookCover.kt:264` `val analyzeRule = AnalyzeRule(book)`。
  - `model/BookCover.kt:265` `analyzeRule.setCoroutineContext(currentCoroutineContext())`。
  - `model/BookCover.kt:266` `analyzeRule.setContent(res.body)`。
  - `model/BookCover.kt:267` `analyzeRule.setRedirectUrl(res.url)`。
  - `model/BookCover.kt:268` `return analyzeRule.getString(config.coverRule, isUrl = true)`。
- `AnalyzeUrl` 主构造 `model/analyzeRule/AnalyzeUrl.kt:87-111`：`:88` `private val mUrl: String`、`:89` `private val key: String? = null`、`:102` `private val source: BaseSource? = null`、`:107` `private var coroutineContext: CoroutineContext = EmptyCoroutineContext`、`:109` `hasLoginHeader: Boolean = true`。调用处 `:256-262` 把 `book.name` 传给第 2 个参数 `key`（`model/analyzeRule/AnalyzeUrl.kt:89`）。
- 调用方：`ui/book/info/BookInfoViewModel.kt:1275` `val coverUrl = BookCover.searchCover(book)`。

---

## 4. searchCover 的输入、返回、成功路径与失败/空结果/异常全部路径

### 4.1 输入与返回
- 输入参数：`model/BookCover.kt:251` `book: Book`。
- 返回值类型：`model/BookCover.kt:251` `String?`。
- 函数体 `model/BookCover.kt:251-269` 内未查到 `try` / `catch`；除 `model/BookCover.kt:254` 外未查到其它 `return null` 分支。

### 4.2 成功路径
- `model/BookCover.kt:252` 取到 `config`；`model/BookCover.kt:253` 三条件均不成立；`model/BookCover.kt:256-262` 构造 `AnalyzeUrl`；`model/BookCover.kt:263` `getStrResponseAwait()` 返回 `StrResponse` 赋给 `res`；`model/BookCover.kt:264-267` 依次 `AnalyzeRule(book)`、`setCoroutineContext`、`setContent(res.body)`、`setRedirectUrl(res.url)`；`model/BookCover.kt:268` `return analyzeRule.getString(config.coverRule, isUrl = true)`。
- 最终返回值来自 `model/analyzeRule/AnalyzeRule.kt:291-295` `fun getString(ruleStr: String?, mContent: Any? = null, isUrl: Boolean = false): String`（`:292` `if (TextUtils.isEmpty(ruleStr)) return ""`；`:293` `val ruleList = splitSourceRuleCacheString(ruleStr)`；`:294` `return getString(ruleList, mContent, isUrl)`）。
- `getString` 列表重载 `model/analyzeRule/AnalyzeRule.kt:304-309`；`:310` `var result: Any? = null`；`:360` `if (result == null) result = ""`；`:361` `val resultStr = result.toString()`；`:362-366` `unescape` 时 `StringEscapeUtils.unescapeHtml4(resultStr)`；`:367-372` `if (isUrl) { return if (str.isBlank()) { baseUrl ?: "" } else { NetworkUtils.getAbsoluteURL(redirectUrl, str) } }`（`:368` `str.isBlank()`，`:369` `baseUrl ?: ""`，`:371` `getAbsoluteURL`）；`:374` `return str`。
- 即 `isUrl = true`（`model/BookCover.kt:268`）时：规则求值结果为空/空白 → 返回 `baseUrl ?: ""`（`model/analyzeRule/AnalyzeRule.kt:368-369`，空 `String`，非 null）；否则返回 `NetworkUtils.getAbsoluteURL(redirectUrl, str)`（`model/analyzeRule/AnalyzeRule.kt:371`）。

### 4.3 返回 null 的路径
- `model/BookCover.kt:253-255`：`!config.enable`（`config.enable == false`）或 `config.searchUrl.isBlank()` 或 `config.coverRule.isBlank()`，三者任一成立时在 `model/BookCover.kt:254` `return null`。这是函数体内唯一的显式 `return null`。

### 4.4 配置来源回落路径
- `model/BookCover.kt:252` `getCoverRule()` → `model/BookCover.kt:243` `getConfig() ?: DefaultData.coverRule`。
- `getConfig()` 为 null 的条件链：`model/BookCover.kt:247` `CacheManager.get(coverRuleConfigKey)` 返回 null（`help/CacheManager.kt:95` `return null`）→ `utils/GsonExtensions.kt:63-65` `json == null` 时 `throw JsonSyntaxException("解析字符串为空")` → `utils/GsonExtensions.kt:62` `runCatching` 收为 failure → `model/BookCover.kt:248` `.getOrNull()` 返回 null；或 `fromJson` 本身抛异常同样被 `utils/GsonExtensions.kt:62` 收为 failure（`:66`）。回落对象 `help/DefaultData.kt:88-94` `DefaultData.coverRule`（`:93` `.getOrThrow()`）。

### 4.5 异常传播路径
- 网络请求：`model/BookCover.kt:263` `getStrResponseAwait()`，定义 `model/analyzeRule/AnalyzeUrl.kt:433-449` `suspend fun getStrResponseAwait(jsStr: String? = null, sourceRegex: String? = null, useWebView: Boolean = true, isTest: Boolean = false, skipRateLimit: Boolean = false): StrResponse`（`:440-442` `if (type != null) return StrResponse(url, getByteArrayAwait().toHexString())`；`:443-445` `skipRateLimit` 时 `return executeStrRequest(jsStr, sourceRegex, useWebView, isTest)`；`:446-448` `concurrentRateLimiter.withLimit { return executeStrRequest(...) }`）。
- `executeStrRequest` 异常段 `model/analyzeRule/AnalyzeUrl.kt:456-545`：`:460` `try {`；`:532` `} catch (e: Exception) {`；`:533-535` `if (!isTest) { throw e }`（默认 `isTest = false` 见 `model/analyzeRule/AnalyzeUrl.kt:437`，异常原样抛出）；`:536-545` 仅在 `isTest = true` 时把 `SocketTimeoutException` / `UnknownHostException` / `ConnectException` / `SocketException` / `SSLException` / `InterruptedIOException` 映射为错误码（`:537` -2、`:538` -3、`:539` -4、`:540` -5、`:541` -6、`:542-545` -1/-7）。
- `setContent`：`model/BookCover.kt:266` `analyzeRule.setContent(res.body)`；`model/analyzeRule/AnalyzeRule.kt:98-110` `fun setContent(content: Any?, baseUrl: String? = null): AnalyzeRule`，`:99` `if (content == null) throw AssertionError("内容不可空（Content cannot be null）")`（`res.body` 为 null 时抛 `AssertionError`）。
- `setRedirectUrl`：`model/BookCover.kt:267` `analyzeRule.setRedirectUrl(res.url)`；`model/analyzeRule/AnalyzeRule.kt:119-129` `fun setRedirectUrl(url: String): URL?`（`:120-122` `if (url.isDataUrl()) { return redirectUrl }`；`:123-127` `try { redirectUrl = URL(url) } catch (e: Exception) { log("URL($url) error\n${e.localizedMessage}") }`；`:128` `return redirectUrl`）。URL 解析异常在此处被 `catch` 并记录 log，不向函数外抛。
- 调用方异常承接：`ui/book/info/BookInfoViewModel.kt:1272-1290` `upCoverByRule(book: Book)` 用 `execute { ... }`（`:1273`）包裹；`execute` 定义 `base/BaseViewModel.kt:21-30` → `help/coroutine/Coroutine.kt:174-198`（`:182` `} catch (e: Throwable) {`，`:183` `e.printOnDebug()`，`:188-190` `error?.let { dispatchCallback(this, e, it) }`）。`upCoverByRule` 在 `ui/book/info/BookInfoViewModel.kt:1284-1289` 只注册 `.onSuccess`，未注册 `.onError`。

### 4.6 空结果路径（函数返回空 String 而非 null）
- `model/analyzeRule/AnalyzeRule.kt:292` `if (TextUtils.isEmpty(ruleStr)) return ""`。
- `model/analyzeRule/AnalyzeRule.kt:360` `if (result == null) result = ""`。
- `model/analyzeRule/AnalyzeRule.kt:368-369` `if (str.isBlank()) { baseUrl ?: "" }`。
- 调用方对空结果的处理：`ui/book/info/BookInfoViewModel.kt:1276` `if (!coverUrl.isNullOrBlank()) {`（空白则不写入 `customCoverUrl`）。

---

## 5. load 取图优先级链路

### 5.1 关于 `load(book, ...)` 签名
- 任务写「load(book, ...)」；`model/BookCover.kt` 内的实际签名是 `model/BookCover.kt:117-123` `fun load(context: Context, path: String?, loadOnlyWifi: Boolean = false, sourceOrigin: String? = null, onLoadFinish: (() -> Unit)? = null): RequestBuilder<Drawable>`（`:118` `context: Context` 为第 1 参数，`:119` `path: String?` 为第 2 参数；注释「加载封面」在 `model/BookCover.kt:114-116`）。第 1 参数类型是 `Context`，不是 `Book`。
- 全仓检索 `BookCover.load(` 未查到调用点；`fun load(book: Book` 形式的函数出现在其它类：`data/repository/manga/LocalMangaLoader.kt:34`、`MangaChapterPageLoader.kt:76`、`model/webBook/RelatedBooks.kt:19`。
- 下面 5.2 列 `BookCover.load` 本体；5.3 按「规则 → 网络 → 默认图 → 文字」4 级列取图链路，各级落在 `ui/book/info/BookInfoViewModel.kt` 与 `ui/widget/components/image/cover/CoilBookCover.kt`。

### 5.2 BookCover.load 本体（`model/BookCover.kt:117-162`）
- `model/BookCover.kt:124` `val currentDefault = getRandomDefaultDrawable()`。
- `model/BookCover.kt:125-128` `if (coverSettingsGateway.currentSettings.useDefaultCover) { return ImageLoader.load(context, currentDefault).centerCrop() }`（`:126` `ImageLoader.load(context, currentDefault)`）。
- `model/BookCover.kt:129` `var options = RequestOptions().set(OkHttpModelLoader.loadOnlyWifiOption, loadOnlyWifi)`。
- `model/BookCover.kt:130-132` `if (sourceOrigin != null) { options = options.set(OkHttpModelLoader.sourceOriginOption, sourceOrigin) }`。
- `model/BookCover.kt:133-134` `var builder = ImageLoader.load(context, path).apply(options)`。
- `model/BookCover.kt:135-158` `if (onLoadFinish != null) { builder = builder.addListener(object : RequestListener<Drawable> { ... }) }`（`:137-145` `onLoadFailed(...): Boolean` 调 `onLoadFinish.invoke()` 并 `return false`；`:147-156` `onResourceReady(...): Boolean` 调 `onLoadFinish.invoke()` 并 `return false`）。
- `model/BookCover.kt:159-161` `return builder.placeholder(currentDefault).error(currentDefault).centerCrop()`。
- `ImageLoader.load(context, String?)`：`help/glide/ImageLoader.kt:27-39`（`:29` `path.isNullOrEmpty() -> Glide.with(context).load(path)`；`:30` `isDataUrl`；`:31` `isAbsUrl`；`:32` `isContentScheme` → `toUri`；`:33-37` 其余 `runCatching { Glide.with(context).load(File(path)) }` 失败回落 `load(path)`）。
- `OkHttpModelLoader`：`help/glide/OkHttpModelLoader.kt:9-29`（`:11` `val loadOnlyWifiOption = Option.memory("loadOnlyWifi", false)`、`:12` `val sourceOriginOption = Option.memory<String>("sourceOrigin")`、`:13` `mangaOption`、`:16-23` `buildLoadData(...)`、`:25-27` `handles(...)`）。

### 5.3 取图 4 级链路（规则 → 网络 → 默认图 → 文字）

#### 级 1：规则
- 触发：`ui/book/info/BookInfoViewModel.kt:1250` `upCoverByRule(book)`（`upBook(book: Book, source: BookSource?)` 内，函数定义 `ui/book/info/BookInfoViewModel.kt:1234`）。
- 命中条件：`ui/book/info/BookInfoViewModel.kt:1274` `if (book.coverUrl.isNullOrBlank() && book.customCoverUrl.isNullOrBlank()) {`（两个封面地址皆空时进入）；`ui/book/info/BookInfoViewModel.kt:1275` `val coverUrl = BookCover.searchCover(book)`。
- 命中后写入：`ui/book/info/BookInfoViewModel.kt:1276-1281` `if (!coverUrl.isNullOrBlank()) { book.customCoverUrl = coverUrl; if (inBookshelf) { saveBook(book) } }`（`:1277` 写 `customCoverUrl`，`:1278-1280` 在书架内时 `saveBook(book)`）。
- 字段：`data/entities/Book.kt:66` `var coverUrl: String? = null,`（注释「封面Url(书源获取)」`:65`）；`data/entities/Book.kt:68` `var customCoverUrl: String? = null,`（注释「封面Url(用户修改)」`:67`）。
- 地址消费优先顺序：`data/entities/Book.kt:183` `fun getDisplayCover() = if (customCoverUrl.isNullOrEmpty()) coverUrl else customCoverUrl`（`customCoverUrl` 非空优先于 `coverUrl`）；`ui/main/bookshelf/BookshelfCoverPreloader.kt:69-77` `internal fun BookShelfItem.toCoverPreloadCandidate(): CoverPreloadCandidate?`（`:70` `val path = getDisplayCover()`，`:71` `if (isDefaultCoverPath(path)) return null`）。
- 降级到下一级的判据：`ui/book/info/BookInfoViewModel.kt:1274` 任一封面地址非空则不进入规则搜索；`ui/book/info/BookInfoViewModel.kt:1276` `searchCover` 返回 null 或空白时不写 `customCoverUrl`。即规则级不产出地址时，交给网络级的 `path` 仍为 `getDisplayCover()`（`data/entities/Book.kt:183`）的原值。

#### 级 2：网络
- 组件：`ui/widget/components/image/cover/CoilBookCover.kt:112-133` `fun BookCoverImage(name: String?, author: String?, path: String?, ...)`（`:113` `name: String?`、`:114` `author: String?`、`:115` `path: String?`、`:122` `ignoreUseDefaultCover: Boolean = false`、`:123` `showLoadingPlaceholder: Boolean = true`、`:125` `onLoadFinish: (() -> Unit)? = null`、`:126` `onSuccess`、`:127` `onError`）。
- 默认占位常量：`ui/widget/components/image/cover/CoilBookCover.kt:66` `internal const val DefaultCoverPath = "use_default_cover"`。
- 命中条件：`ui/widget/components/image/cover/CoilBookCover.kt:138-140` `val useDefault = (!ignoreUseDefaultCover && coverSettings.useDefaultCover) || path.isNullOrBlank() || path == DefaultCoverPath`；`:141` `val finalPath = if (useDefault) null else path`；`ui/widget/components/image/cover/CoilBookCover.kt:221` `if (finalPath != null) {`（`:222-263` `AsyncImage(model = buildCoverImageRequest(context = context, data = finalPath, sourceOrigin = sourceOrigin, loadOnlyWifi = coverSettings.loadOnlyOnWifi, ...))`，`:225` `data = finalPath`，`:227` `loadOnlyWifi = coverSettings.loadOnlyOnWifi`）。
- 成功路径：`ui/widget/components/image/cover/CoilBookCover.kt:242-256` `onSuccess = { state -> ... }`（`:243-251` 计算并 `cacheCoverAspectRatio` / `onImageAspectRatio?.invoke`，`:252` `isOnlineCoverLoaded = true`，`:253` `onlineCoverLoadFailed = false`，`:254` `onSuccess?.invoke()`，`:255` `onLoadFinish?.invoke()`）。
- 降级到下一级的判据：`ui/widget/components/image/cover/CoilBookCover.kt:257-262` `onError = { isOnlineCoverLoaded = false; onlineCoverLoadFailed = true; onError?.invoke(); onLoadFinish?.invoke() }`（`:258` `isOnlineCoverLoaded = false`，`:259` `onlineCoverLoadFailed = true`）；`finalPath == null` 分支 `ui/widget/components/image/cover/CoilBookCover.kt:264-268` `else { LaunchedEffect(Unit) { onLoadFinish?.invoke() } }`。`onlineCoverLoadFailed` 参与级 3 的显示条件（`ui/widget/components/image/cover/CoilBookCover.kt:169`、`:171-173`）。

#### 级 3：默认图
- 图源计算：`ui/widget/components/image/cover/CoilBookCover.kt:142-143` `val defaultCoverPaths = if (isNight) coverSettings.defaultCoverDark else coverSettings.defaultCover`；`:145-150` `val randomPath = remember(name, author, path, isNight, defaultCoverPaths) { BookCoverModel.getRandomDefaultPath(seed = name ?: author ?: path ?: "", isNight = isNight) }`（别名 `ui/widget/components/image/cover/CoilBookCover.kt:60` `import io.legado.app.model.BookCover as BookCoverModel`）；`:152` `val hasCustomDefault = !randomPath.isNullOrBlank()`；`:153-158` `customDefaultMemoryCacheKey`。
- 状态：`ui/widget/components/image/cover/CoilBookCover.kt:159` `var isOnlineCoverLoaded by remember(finalPath) { mutableStateOf(false) }`；`:160` `var onlineCoverLoadFailed by remember(finalPath) { mutableStateOf(false) }`；`:162-167` `LaunchedEffect(finalPath)` 在 `finalPath == null` 时把二者复位 false。
- 命中条件：`ui/widget/components/image/cover/CoilBookCover.kt:169` `val isUsingDefaultCover = finalPath == null || onlineCoverLoadFailed`；`:170` `val showLoadingDefault = sharedCoverKey == null && !isOnlineCoverLoaded`；`:171-173` `val showCustomDefault = hasCustomDefault && !isOnlineCoverLoaded && (isUsingDefaultCover || showLoadingDefault)`；`:174-178` `val showDefaultIcon = !hasCustomDefault && (isUsingDefaultCover || (showLoadingPlaceholder && showLoadingDefault))`。
- 绘制：`ui/widget/components/image/cover/CoilBookCover.kt:193-208` `if (showCustomDefault) { AsyncImage(model = buildCoverImageRequest(context = context, data = randomPath, sourceOrigin = null, loadOnlyWifi = false, ...)) }`（`:197` `data = randomPath`，`:198` `sourceOrigin = null`，`:199` `loadOnlyWifi = false`）；`:210-219` `if (showDefaultIcon) { Icon(Icons.Default.Book, contentDescription = null, tint = LegadoTheme.colorScheme.secondary, ...) }`。
- 默认图源函数：`model/BookCover.kt:80-88` `fun getRandomDefaultPath(seed: Any? = null, isNight: Boolean = isNightTheme): String?`（`:84` `val paths = coverAlbumUseCase.selectedImagePaths(isNight)`，`:85` `if (paths.isEmpty()) return null`，`:86` `val random = if (seed != null) Random(seed.hashCode()) else Random`，`:87` `return paths[random.nextInt(paths.size)]`）；`model/BookCover.kt:93-112` `fun getRandomDefaultDrawable(seed: Any? = null, isNight: Boolean = isNightTheme): Drawable`（`:97-98` 无 path 时 `appCtx.resources.getDrawable(R.drawable.image_cover_default, null)`，`:101` `cacheKey = "$randomPath-${isNight}"`，`:104-108` `runCatching { BitmapUtils.decodeBitmap(randomPath, 600, 900)!!.toDrawable(...) }.getOrDefault(...)`，`:111` `drawable.constantState?.newDrawable()?.mutate() ?: drawable`）；`model/BookCover.kt:65-78` `val defaultDrawable: Drawable`（`:70-72` paths 空返回 `R.drawable.image_cover_default`，`:74` `Random.nextInt(paths.size)`，`:75-77` `runCatching ... getOrDefault`）。
- 降级到下一级的判据：`ui/widget/components/image/cover/CoilBookCover.kt:172` `!isOnlineCoverLoaded`（网络成功 `isOnlineCoverLoaded = true`，见 `:252`）时不显示自定义默认层；默认图与文字层可同时出现（文字层条件见级 4，`:427-433`）。

#### 级 4：文字
- 命中条件：`ui/widget/components/image/cover/CoilBookCover.kt:426-434` `if (finalPath == null || onlineCoverLoadFailed || (sharedCoverKey == null && showLoadingPlaceholder && !isOnlineCoverLoaded)) { ... }`（`:427` `finalPath == null`，`:428` `onlineCoverLoadFailed`，`:429-433` 加载中占位条件）；`:437-441` `Box` 加 `contentBlurModifier`；`:442-446` `CoverTextOverlay(name = name, author = author, isNight = isNight)`。
- 文字开关：`ui/widget/components/image/cover/CoilBookCover.kt:511-516` `private fun CoverTextOverlay(name: String?, author: String?, isNight: Boolean)`；`:517` `val coverSettings = LocalAppUiConfiguration.current.cover`；`:518` `val showName = if (isNight) coverSettings.showNameDark else coverSettings.showName`；`:519-520` `val showAuthor = (if (isNight) coverSettings.showAuthorDark else coverSettings.showAuthor) && showName`；`:522` `if (!showName && !showAuthor) return`。
- 绘制：`ui/widget/components/image/cover/CoilBookCover.kt:641-695`（`:645-661` `nameLayout.draw` / `nameStrokePaint`，`:663-669` `nameCharDraws` 与 `nativeCanvas.drawText(text, x, y, namePaint)`，`:672-692` `authorText` / `authorCharDraws` 与 `drawText`）；拉丁判定 `ui/widget/components/image/cover/CoilBookCover.kt:505-509` `private fun isLatinBasedText(text: String?): Boolean`（`:507` 计算 `latinRatio`，`:508` `return latinRatio > 0.3f`）。
- 开关字段：`domain/model/settings/CoverSettings.kt:3` `data class CoverSettings(`；`:4` `val loadOnlyOnWifi: Boolean = false,`；`:5` `val useDefaultCover: Boolean = false,`；`:6-9` 注释「限制封面比例：开启（默认）时搜索/发现/详情页封面固定 5:7，关闭后按原图宽高比自适应（书架、网格等其他布局不受影响）。」；`:10` `restrictCoverRatio: Boolean = true`；`:11` `showShadow: Boolean = false`；`:12` `showStroke: Boolean = true`；`:13` `useDefaultColor: Boolean = true`；`:14` `textColor: Int = -16777216`；`:15` `shadowColor: Int = -16777216`；`:16` `showName: Boolean = true`；`:17` `showAuthor: Boolean = true`；`:18` `textColorDark: Int = -1`；`:19` `shadowColorDark: Int = -1`；`:20` `showNameDark: Boolean = true`；`:21` `showAuthorDark: Boolean = true`；`:22` `infoOrientation: String = "0"`；`:23` `exploreFilterState: Int = 0`；`:24` `defaultCover: String = ""`；`:25` `defaultCoverDark: String = ""`。
- 配置键：`constant/PreferKey.kt:4` `object PreferKey`；`:15` `const val useDefaultCover = "useDefaultCover"`；`:16` `loadCoverOnlyWifi`；`:17` `coverRestrictRatio`；`:18` `coverShowName`；`:19` `coverShowAuthor`；`:20` `coverShowShadow`；`:21` `coverShowStroke`；`:22` `coverTextColor`；`:23` `coverTextColorN`；`:24` `coverShadowColor`；`:25` `coverShadowColorN`。`help/config/AppConfig.kt:78` `val useDefaultCover get() = cover.useDefaultCover`；`data/repository/FeatureSettingsRepositories.kt:180` `useDefaultCover = compatDsBoolean(PreferKey.useDefaultCover) ?: false`；`:201` `PreferKey.useDefaultCover to useDefaultCover`；`data/repository/ThemePackageSettingsRepository.kt:130` `coverUseDefault = boolean(PreferKey.useDefaultCover, false)`；`ui/config/coverConfig/CoverConfig.kt:10` `val useDefaultCover get() = settings.useDefaultCover`。

### 5.4 旧 View 路径的同类 4 段（补充）
- `ui/widget/image/CoverImageView.kt:131-139` `override fun onDraw(canvas: Canvas)`；`:136-138` `if (defaultCover && !isInEditMode) { drawNameAuthor(canvas) }`。
- `ui/widget/image/CoverImageView.kt:141-225` `drawNameAuthor`（`:144` `showName`、`:166` / `:173` `canvas.drawText(char, startX, startY, namePaint)`、`:186-187` `showAuthor`、`:210` / `:217` `drawText`、`:221` `if (startY > viewHeight * 0.95)`）。
- `ui/widget/image/CoverImageView.kt:236-261` `glideListener`（`:239-247` `onLoadFailed` 内 `:245` `defaultCover = true`；`:249-258` `onResourceReady` 内 `:256` `defaultCover = false`）。
- `ui/widget/image/CoverImageView.kt:263-300` `fun load(path: String? = null, name: String? = null, author: String? = null, loadOnlyWifi: Boolean = false, sourceOrigin: String? = null, fragment: Fragment? = null, lifecycle: Lifecycle? = null, onLoadFinish: (() -> Unit)? = null)`（`:276` `defaultCover = true`；`:278-281` `if (coverSettings.useDefaultCover) { ImageLoader.load(context, BookCover.defaultDrawable).centerCrop().into(this) }`；`:293-295` `.placeholder(BookCover.defaultDrawable).error(BookCover.defaultDrawable).listener(glideListener)`）。

### 5.5 BookCover 同文件其它加载函数（非 5.3 主链）
- `model/BookCover.kt:169-196` `fun loadManga(context: Context, path: String?, loadOnlyWifi: Boolean = false, sourceOrigin: String? = null, transformation: Transformation<Bitmap>? = null): RequestBuilder<Drawable>`（注释「加载漫画图片」`model/BookCover.kt:166-168`）。
- `model/BookCover.kt:199-214` `fun preloadManga(...): RequestBuilder<File?>`。
- `model/BookCover.kt:219-240` `fun loadBlur(context: Context, path: String?, loadOnlyWifi: Boolean = false, sourceOrigin: String? = null): RequestBuilder<Drawable>`（注释「加载模糊封面」`model/BookCover.kt:216-218`；`:225` `currentDefault`、`:226-227` `loadBlur` 缩略图、`:228-230` `useDefaultCover` 时 `return loadBlur`、`:235-239` 网络 + `thumbnail(loadBlur)`）。

---

## 6. 未查到清单

1. 名为 `load(book: Book, ...)` 的函数签名 —— `model/BookCover.kt` 内未查到；实际签名为 `model/BookCover.kt:117-123` `load(context: Context, path: String?, loadOnlyWifi: Boolean = false, sourceOrigin: String? = null, onLoadFinish: (() -> Unit)? = null): RequestBuilder<Drawable>`。
2. `BookCover.load(` 的调用位置 —— 全仓未查到。
3. CoverRule 自有字段 `enable`（`model/BookCover.kt:286`）、`searchUrl`（`:287`）、`coverRule`（`:288`）的字段级注释/含义说明 —— 在 `model/BookCover.kt:284-304` 未查到；只有 6 个 `override` 字段在 `data/entities/BaseSource.kt:33`、`:38`、`:43`、`:48`、`:53`、`:58` 有注释。
4. `searchCover`（`model/BookCover.kt:251-269`）函数体内的 `try` / `catch`，以及除 `model/BookCover.kt:254` 之外的其它 `return null` 分支 —— 未查到。
5. `StrResponse` 类型定义文件 —— 读取 `model/analyzeRule/StrResponse.kt` 返回 `error: NOT_FOUND`；定义位置未查到（`model/analyzeRule/AnalyzeUrl.kt:439`、`:441`、`:266` 处使用 `res.body` / `res.url`）。

---

## 7. 注释编码记录（辅助）
- `model/BookCover.kt` 行内中文注释在 PowerShell `Get-Content -Encoding UTF8` 控制台输出显示为乱码，但文件读取工具以 UTF-8 读出为正常中文：`model/BookCover.kt:90`「缓存随机封面 Drawable，避免重复解码」、`:100`「生成缓存键」、`:103`「从缓存中获取，如果没有则解码并缓存」、`:110`「返回克隆的实例并 mutate，防止多个 View 共享状态（如 bounds）导致显示异常」、`:115`「加载封面」、`:167`「加载漫画图片」、`:217`「加载模糊封面」。
- 其它中文注释：`data/entities/BaseSource.kt:28`「可在js里调用,source.xxx()」、`:33`「并发率」、`:38`「登录地址」、`:43`「登录UI」、`:48`「请求头」、`:53`「启用cookieJar」、`:58`「js库」；`utils/GsonExtensions.kt:64` `throw JsonSyntaxException("解析字符串为空")`；`help/storage/Restore.kt:343` `AppLog.put("恢复封面规则出错\n${it.localizedMessage}", it)`；`model/analyzeRule/AnalyzeUrl.kt:93-96` 中文参数注释；`model/analyzeRule/AnalyzeRule.kt:99` `throw AssertionError("内容不可空（Content cannot be null）")`、`:288`「获取文本」。
- 本清单中的注释按 UTF-8 原文陈述。


---

# 取证块 4：渲染层

- 范围：四个主文件，绝对路径检索与读取，只读。
- 行号体系：按 `Get-Content` 逐行编号（1 起），四文件末尾均有换行符；按 LF 切分会多出 1 个空尾段，故 split 段数分别为 699 / 139 / 48 / 327，最后一段为空。
- 四文件实际行数：`CoilBookCover.kt` 698 行、`BookshelfCover.kt` 138 行、`CoverBlurBackdrop.kt` 47 行、`CoverImageView.kt` 326 行。
- 配置字段来源文件（绝对路径）：
  - `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\CoverSettings.kt`（26 行，data class 字段集中定义）
  - `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\help\config\AppConfig.kt`（存在）
  - `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\constant\PreferKey.kt`（存在，用户给定路径 `help\config\PreferKey.kt` 未查到）
- 取用方式：`CoilBookCover.kt` 经 `LocalAppUiConfiguration.current.cover`（类型为 `CoverSettings`）；`CoverImageView.kt` 经 `CoverSettingsGateway.currentSettings` 与 `AppShellSettingsGateway.currentSettings.themeMode`。

为缩短每条行号，以下简写对应绝对路径：
- `CoilBookCover.kt` = `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\image\cover\CoilBookCover.kt`
- `BookshelfCover.kt` = `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\image\cover\BookshelfCover.kt`
- `CoverBlurBackdrop.kt` = `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\components\image\cover\CoverBlurBackdrop.kt`
- `CoverImageView.kt` = `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\ui\widget\image\CoverImageView.kt`

---

## A. 可视元素清单（逐元素，文件:行 范围）

### A1. CoilBookCover.kt（15 条）

| # | 可视元素 | 文件:行 范围 |
|---|---|---|
| 1 | 容器 `Box`（BookCoverImage 根，`Modifier` 可叠加 `sharedBounds`，无自身背景/裁剪） | `CoilBookCover.kt:179-192` |
| 2 | 自定义默认封面图 `AsyncImage`（`data = randomPath`，`contentScale = contentScale`，`Modifier.fillMaxSize()`，`crossfade = showLoadingPlaceholder`，`imageLoader = koinInject()`） | `CoilBookCover.kt:193-208`（`buildCoverImageRequest` 在 `195-202`） |
| 3 | 默认书本图标 `Icon(Icons.Default.Book, ...)`（`tint = LegadoTheme.colorScheme.secondary`，`Modifier.fillMaxSize(0.35f).align(Alignment.Center)`） | `CoilBookCover.kt:210-219` |
| 4 | 在线/自定义封面图 `AsyncImage`（`data = finalPath`，`contentDescription = null`，`imageLoader = koinInject()`，`contentScale = contentScale`，`Modifier.fillMaxSize()`） | `CoilBookCover.kt:221-263` |
| 5 | `onSuccess`/`onError` 回调中的状态变更（非绘制，触发元素 2/3/4/12 的显隐；`isOnlineCoverLoaded`、`onlineCoverLoadFailed`、`onImageAspectRatio?.invoke(aspectRatio)`） | `CoilBookCover.kt:242-262` |
| 6 | 外层容器 `Box` 修饰链：`modifier.aspectRatio(5f / 7f)`（`353-354`）、`graphicsLayer { alpha = ... }`（`355-357`）、`onGloballyPositioned` 上报 morph 锚点（`358-374`）、`sharedBounds(... OverlayClip(shape))`（`375-385`） | `CoilBookCover.kt:352-398` |
| 7 | 圆角 shape `RoundedCornerShape(transitionRadius)` 与 `Modifier.clip(shape)` | `CoilBookCover.kt:344`、`CoilBookCover.kt:397` |
| 8 | 内容模糊 `Modifier.blur(contentBlur, BlurredEdgeTreatment.Unbounded)`（`contentBlur > 0.dp` 时） | `CoilBookCover.kt:345-349`，应用点 `CoilBookCover.kt:403-405`、`CoilBookCover.kt:438-440` |
| 9 | 阴影 `Modifier.shadow(4.dp, shape)`（条件 `coverSettings.showShadow`） | `CoilBookCover.kt:386-390` |
| 10 | 底色/占位背景 `Modifier.background(...)`：条件 `!hasCustomDefault && !isOnlineCoverLoaded` 时 `LegadoTheme.colorScheme.surfaceContainerLow`，否则 `Color.Transparent` | `CoilBookCover.kt:391-396` |
| 11 | 封面图 `BookCoverImage(...)` 调用（内含元素 1-5） | `CoilBookCover.kt:399-424` |
| 12 | 占位文字层容器 `Box(Modifier.fillMaxSize().then(contentBlurModifier))` + `CoverTextOverlay(name, author, isNight)`（条件 `finalPath == null \|\| onlineCoverLoadFailed \|\| (...)`） | `CoilBookCover.kt:426-448` |
| 13 | 外部附加层 `overlayContent?.invoke(this)`（角标/进度等由调用方注入） | `CoilBookCover.kt:450-451` |
| 14 | 共享元素圆角过渡值（影响元素 6/7 的圆角，`animateFloat` 在 `Visible` 时取 `radius.value`，否则 `startRadius.value`） | `CoilBookCover.kt:461-499` |
| 15 | `CoverTextOverlay` 绘制内容：`Spacer(Modifier.fillMaxSize().drawWithCache { ... onDrawBehind { ... } })`，含书名层、作者层、描边层、阴影层 | `CoilBookCover.kt:538-697`（内部细节见 C 节） |

补充：`BookCoverImage` 内 `contentScale` 默认 `ContentScale.Crop`（`CoilBookCover.kt:124`）；`crossfade = showLoadingPlaceholder`（`CoilBookCover.kt:200`、`CoilBookCover.kt:228`）。

### A2. BookshelfCover.kt（5 条）

| # | 可视元素 | 文件:行 范围 |
|---|---|---|
| 1 | 根 `Box(modifier = modifier)` | `BookshelfCover.kt:52` |
| 2 | 封面 `CoilBookCover(...)` 调用（`modifier = coverModifier`、`preferCache = true`、`overlayContent`、`badgeText`、`showBadgeDot`、`leftBottomText` 透传） | `BookshelfCover.kt:53-71` |
| 3 | 叠加层淡入淡出修饰 `Modifier.animateEnterExit(enter = fadeIn(), exit = fadeOut())`（`animatedVisibilityScope != null` 时） | `BookshelfCover.kt:73-83` |
| 4 | 右上角角标 `TextCard(text = badgeText, icon = if (showBadgeDot) Icons.Default.Update else null, iconSize = 12.dp, ...)`（`align(Alignment.TopEnd)`、`padding(2.dp)`、`cornerRadius = 4.dp`、`horizontalPadding = 4.dp`、`verticalPadding = 2.dp`、`graphicsLayer { alpha = ... }`） | `BookshelfCover.kt:85-102` |
| 5 | 左下角文字卡 `TextCard(text = leftBottomText, backgroundColor = LegadoTheme.colorScheme.cardContainer, contentColor = LegadoTheme.colorScheme.onCardContainer, ...)`（`align(Alignment.BottomStart)`、`padding(2.dp)`、`cornerRadius = 4.dp`、`horizontalPadding = 4.dp`、`verticalPadding = 2.dp`、`graphicsLayer { alpha = ... }`） | `BookshelfCover.kt:104-121` |

补充：更新中底部进度条 `AppLinearProgressIndicator`（`align(Alignment.BottomCenter)`、`fillMaxWidth()`、`padding(horizontal = 4.dp, vertical = 6.dp)`、`height(3.dp)`、`graphicsLayer { alpha = ... }`）位于 `BookshelfCover.kt:123-136`，归入第 5 类外的独立可视元素，单列为第 6 条：`BookshelfCover.kt:123-136`。故 A2 共 **6 条**。

> A2 修正后清单：1 根 Box `52`；2 CoilBookCover 调用 `53-71`；3 animateEnterExit `73-83`；4 右上角 TextCard `85-102`；5 左下角 TextCard `104-121`；6 底部更新进度条 AppLinearProgressIndicator `123-136`。

### A3. CoverBlurBackdrop.kt（3 条）

| # | 可视元素 | 文件:行 范围 |
|---|---|---|
| 1 | 外层 `Box(modifier.fillMaxSize())` 与色值 `tint = lerp(LegadoTheme.colorScheme.secondaryContainer, LegadoTheme.seedColor, 0.42f)` | `CoverBlurBackdrop.kt:25-26` |
| 2 | 模糊封面图 `BookCoverImage(...)`（`memoryCacheKey = path?.let { "$it#cover-blur-backdrop" }`、`Modifier.fillMaxSize().blur(blurRadius)`、`blurRadius: Dp = 48.dp`、`contentScale = ContentScale.Crop`、`showLoadingPlaceholder = false`、`requestBuilder = { size(Size(512, 512)) }`） | `CoverBlurBackdrop.kt:27-39` |
| 3 | 两层叠加色块：`Box(Modifier.fillMaxSize().background(tint.copy(alpha = 0.38f)))` 与 `Box(Modifier.fillMaxSize().background(LegadoTheme.colorScheme.surface.copy(alpha = 0.52f)))` | `CoverBlurBackdrop.kt:40-45` |

### A4. CoverImageView.kt（9 条）

| # | 可视元素 | 文件:行 范围 |
|---|---|---|
| 1 | 透明背景 `setBackgroundColor(Color.TRANSPARENT)`（init） | `CoverImageView.kt:44-46` |
| 2 | 圆角裁剪路径 `filletPath`（`cornerRadius = 24f`，`onLayout` 中构建 quadTo 圆角路径，`onDraw` 中 `canvas.clipPath(filletPath)`） | `CoverImageView.kt:106`、`CoverImageView.kt:108-129`、`CoverImageView.kt:131-134` |
| 3 | 图片本身（继承 `AppCompatImageView`，`super.onDraw(canvas)`；宽高比 `width * 7 / 5`：`setLayoutParams` `85-95`、`onMeasure` `97-104`、`setHeight` `231-234`） | `CoverImageView.kt:40-43`、`CoverImageView.kt:85-104`、`CoverImageView.kt:135`、`CoverImageView.kt:231-234` |
| 4 | 默认封面文字绘制入口 `drawNameAuthor(canvas)`（条件 `defaultCover && !isInEditMode`） | `CoverImageView.kt:136-138` |
| 5 | 书名字层 `namePaint`（`Typeface.DEFAULT_BOLD`、`Paint.Align.CENTER`、`textSize = viewWidth / 8`、`strokeWidth = textSize / 8`、逐字 `canvas.drawText(char, startX, startY, namePaint)`） | `CoverImageView.kt:70-76`、`CoverImageView.kt:141-184` |
| 6 | 书名阴影 `namePaint.setShadowLayer(4f, 0f, 0f, shadowKey)`（条件 `coverSettings.showShadow`，否则 `clearShadowLayer`） | `CoverImageView.kt:151-160`、`CoverImageView.kt:182` |
| 7 | 书名描边 `namePaint.color = Color.WHITE; namePaint.style = Paint.Style.STROKE`（条件 `coverSettings.showStroke`）与填充色（`coverSettings.useDefaultColor` ? `context.themeColor(...colorSecondary)` : `colorKey`） | `CoverImageView.kt:163-173` |
| 8 | 作者字层 `authorPaint`（`Typeface.DEFAULT`、`Paint.Align.CENTER`、`textSize = viewWidth / 10`、`strokeWidth = authorPaint.textSize / 5`、逐字 `canvas.drawText`）及阴影/描边/填充色 | `CoverImageView.kt:77-83`、`CoverImageView.kt:186-227` |
| 9 | Glide 占位/错误图与加载结果态：`placeholder(BookCover.defaultDrawable)`、`error(BookCover.defaultDrawable)`、`listener(glideListener)`（`defaultCover = true/false`）、`centerCrop().into(this)` | `CoverImageView.kt:236-261`、`CoverImageView.kt:278-294`、`CoverImageView.kt:320-322` |

补充：`CoverImageView.kt:293-294` 的 `placeholder`/`error` 是图片层元素；`CoverImageView.kt:279` 的 `ImageLoader.load(context, BookCover.defaultDrawable).centerCrop().into(this)` 同样为图片层（`CoverImageView.kt:278-281`）。

---

## B. 各文件读取的配置字段（字段名 → 文件:行 读取点）

配置字段定义见 `CoverSettings.kt:3-26`；`themeMode` 来自 `AppShellSettingsGateway.currentSettings`（`CoverImageView.kt:60-67`）。

### B1. CoilBookCover.kt

| 配置字段 | 文件:行（读取点） |
|---|---|
| `useDefaultCover` | `CoilBookCover.kt:107`、`CoilBookCover.kt:138`、`CoilBookCover.kt:314` |
| `defaultCover` / `defaultCoverDark` | `CoilBookCover.kt:143`、`CoilBookCover.kt:319` |
| `loadOnlyOnWifi` | `CoilBookCover.kt:227` |
| `showShadow` | `CoilBookCover.kt:387`、`CoilBookCover.kt:555`、`CoilBookCover.kt:606`、`CoilBookCover.kt:657` |
| `showName` / `showNameDark` | `CoilBookCover.kt:518` |
| `showAuthor` / `showAuthorDark` | `CoilBookCover.kt:519-520` |
| `useDefaultColor` | `CoilBookCover.kt:525` |
| `textColor` / `textColorDark` | `CoilBookCover.kt:528` |
| `shadowColor` / `shadowColorDark` | `CoilBookCover.kt:530-531` |
| `infoOrientation` | `CoilBookCover.kt:532` |
| `showStroke` | `CoilBookCover.kt:577`、`CoilBookCover.kt:621`、`CoilBookCover.kt:648` |

配置入口：`LocalAppUiConfiguration.current.cover` 在 `CoilBookCover.kt:107`、`CoilBookCover.kt:136`、`CoilBookCover.kt:311`、`CoilBookCover.kt:517`；夜间判定 `LegadoTheme.isDark` 在 `CoilBookCover.kt:135`、`CoilBookCover.kt:312`。

未在 `CoilBookCover.kt` 内读到：`restrictCoverRatio`、`exploreFilterState`（`CoverSettings.kt:10`、`CoverSettings.kt:23`）；`AppConfig.kt` / `PreferKey.kt` 在本文件未出现 import 或字段引用 —— 记为「未查到」。

### B2. BookshelfCover.kt

- 本文件内直接读取的配置字段：**未查到**（无 `LocalAppUiConfiguration`、无 `AppConfig`、无 `PreferKey`、无 `coverSettings`）。
- 本文件把 `badgeText`、`showBadgeDot`、`leftBottomText`、`showLoadingPlaceholder`、`contentBlur`、`overlayContent`、`sharedCoverKey` 等作为参数透传给 `CoilBookCover`（`BookshelfCover.kt:53-71`），这些是函数参数，不是配置字段读取点。
- 颜色读取 `LegadoTheme.colorScheme.cardContainer` / `onCardContainer`（`BookshelfCover.kt:107-108`）为主题色，不是 `CoverSettings` / `AppConfig` / `PreferKey` 字段。

### B3. CoverBlurBackdrop.kt

- 本文件内直接读取的 `CoverSettings` / `AppConfig` / `PreferKey` 配置字段：**未查到**（无 `LocalAppUiConfiguration`、无 `AppConfig`、无 `PreferKey`、无 `coverSettings`）。
- 间接：`BookCoverImage(...)` 调用（`CoverBlurBackdrop.kt:27-39`）会进入 `CoilBookCover.kt` 的 `BookCoverImage`，其内读取 `useDefaultCover` / `defaultCover` / `defaultCoverDark` / `loadOnlyOnWifi`（见 B1）。
- 本文件读取的主题值：`LegadoTheme.colorScheme.secondaryContainer`、`LegadoTheme.seedColor`、`LegadoTheme.colorScheme.surface`（`CoverBlurBackdrop.kt:25`、`CoverBlurBackdrop.kt:42`、`CoverBlurBackdrop.kt:45`），以及参数 `blurRadius: Dp = 48.dp`（`CoverBlurBackdrop.kt:23`），均非配置字段。

### B4. CoverImageView.kt

| 配置字段 | 文件:行（读取点） |
|---|---|
| `currentSettings`（`CoverSettingsGateway`） | `CoverImageView.kt:57-59` |
| `themeMode`（`AppShellSettingsGateway.currentSettings`） | `CoverImageView.kt:60-67` |
| `textColor` / `textColorDark`（`colorKey`） | `CoverImageView.kt:68`、`CoverImageView.kt:171`、`CoverImageView.kt:215` |
| `shadowColor` / `shadowColorDark`（`shadowKey`） | `CoverImageView.kt:69`、`CoverImageView.kt:156`、`CoverImageView.kt:200` |
| `showName` / `showNameDark` | `CoverImageView.kt:144` |
| `showShadow` | `CoverImageView.kt:151`、`CoverImageView.kt:195` |
| `showStroke` | `CoverImageView.kt:163`、`CoverImageView.kt:207` |
| `useDefaultColor` | `CoverImageView.kt:168`、`CoverImageView.kt:212` |
| `showAuthor` / `showAuthorDark` | `CoverImageView.kt:186-187` |
| `useDefaultCover` | `CoverImageView.kt:278` |

补充读取：`sysConfiguration.isNightMode`（`CoverImageView.kt:66`）、`context.themeColor(...colorSecondary)`（`CoverImageView.kt:169`、`CoverImageView.kt:213`）、`AppPattern.bdRegex`（`CoverImageView.kt:274-275`）、`spToPx()`（`CoverImageView.kt:178`）、`textHeight`（`CoverImageView.kt:175`、`CoverImageView.kt:193`、`CoverImageView.kt:219`）；这些非 `CoverSettings` / `AppConfig` / `PreferKey` 字段。

未在 `CoverImageView.kt` 内读到：`infoOrientation`、`defaultCover` / `defaultCoverDark`、`loadOnlyOnWifi`、`restrictCoverRatio`、`exploreFilterState`、`showShadow` 之外的 `CoverSettings` 字段见上表；`AppConfig.kt` / `PreferKey.kt` 在本文件未出现 import 或字段引用 —— 记为「未查到」。

---

## C. CoverTextOverlay 排版规则（逐类单列，精确到行）

`CoverTextOverlay` 实际行号范围：`CoilBookCover.kt:511-698`（`@Composable` 在 `511`，函数声明 `512-516`，函数体 `517-697`，闭合 `}` 在 `698`）。用户给定的「约 512-700」对应本文件 `512-698`；`699` 行不存在（split 后为空尾段）。
调用点：`CoilBookCover.kt:442-446`。

### C1. 字号如何由封面宽度推出（公式、比例系数、clamp / 上下限）

| 项 | 文件:行 | 原式 |
|---|---|---|
| 取封面宽高 | `CoilBookCover.kt:542-543` | `val viewWidth = size.width`、`val viewHeight = size.height` |
| 宽高非正时提前返回空绘制 | `CoilBookCover.kt:544-546` | `if (viewWidth <= 0f \|\| viewHeight <= 0f) { return@drawWithCache onDrawBehind { } }` |
| 书名字号 | `CoilBookCover.kt:553` | `textSize = viewWidth / 8f`（比例系数 `1/8f`，作用在 `namePaint`，`CoilBookCover.kt:549-558`） |
| 作者字号 | `CoilBookCover.kt:604` | `textSize = viewWidth / 12f`（比例系数 `1/12f`，作用在 `authorPaint`，`CoilBookCover.kt:601-609`） |
| 书名横排可用最大宽度 | `CoilBookCover.kt:561` | `val nameMaxWidth = (viewWidth * 0.8f).toInt().coerceAtLeast(1)` |
| 作者横排省略宽度 | `CoilBookCover.kt:616` | `viewWidth * 0.9f`（传入 `TextUtils.ellipsize`，`CoilBookCover.kt:612-618`） |

上下限 / clamp：该两处字号表达式（`CoilBookCover.kt:553`、`CoilBookCover.kt:604`）无 `coerceIn` / `coerceAtLeast` / `coerceAtMost`；文件内出现 `coerceAtLeast` 的是 `CoilBookCover.kt:561`（`nameMaxWidth`）与 `CoilBookCover.kt:633`（作者起始 Y）。字号上的 clamp / 上下限：**未查到**。

另含字号派生的非字号量：`CoilBookCover.kt:586` `val charHeight = namePaint.fontMetrics.let { it.bottom - it.top }`；`CoilBookCover.kt:630` `val charHeight = authorPaint.fontMetrics.let { it.bottom - it.top }`。

### C2. 行高

| 项 | 文件:行 | 原式 |
|---|---|---|
| 书名竖排逐字步进 | `CoilBookCover.kt:586`、`CoilBookCover.kt:591` | `val charHeight = namePaint.fontMetrics.let { it.bottom - it.top }`；`startY += charHeight` |
| 书名竖排换列列距 | `CoilBookCover.kt:593` | `startX += namePaint.textSize * 1.2f`（条件 `startY > viewHeight * 0.8f`，`592`） |
| 书名横排行高 | `CoilBookCover.kt:565-572` | `StaticLayout.Builder.obtain(name, 0, name.length, nameTextPaint, nameMaxWidth).setAlignment(Layout.Alignment.ALIGN_CENTER).setMaxLines(3).setEllipsize(TextUtils.TruncateAt.END).build()`；显式 `setLineSpacing` / `lineHeight`：**未查到**；行数上限 `.setMaxLines(3)` 在 `569` |
| 作者竖排逐字步进 | `CoilBookCover.kt:630`、`CoilBookCover.kt:636` | `val charHeight = authorPaint.fontMetrics.let { it.bottom - it.top }`；`startY += charHeight` |

### C3. 描边宽度

| 项 | 文件:行 | 原式 |
|---|---|---|
| 竖排书名描边 | `CoilBookCover.kt:576-584` | `strokeWidth = namePaint.textSize / 10`（`581`）；`color = Color.White.toArgb()`（`579`）、`style = Paint.Style.STROKE`（`580`）、`clearShadowLayer()`（`582`）；条件 `namePaint != null && !isHorizontal && coverSettings.showStroke`（`577`） |
| 横排作者描边 | `CoilBookCover.kt:620-628` | `strokeWidth = authorPaint.textSize / 10`（`625`）；条件 `authorPaint != null && isHorizontal && coverSettings.showStroke`（`621`） |
| 横排书名描边 | `CoilBookCover.kt:648-660` | `nameTextPaint.strokeWidth = nameTextPaint.textSize / 12`（`650`）；`nameTextPaint.style = Paint.Style.STROKE`（`649`）、`color = Color.White.toArgb()`（`652`）、`clearShadowLayer()`（`653`）、`nameLayout.draw(this)`（`654`），随后 `style = Paint.Style.FILL`（`655`）、`nameTextPaint.color = originalColor`（`656`）；条件 `coverSettings.showStroke`（`648`） |
| 竖排作者描边 | 无（`authorCharDraws` 分支仅 `nativeCanvas.drawText(text, x, y, authorPaint)`） | `CoilBookCover.kt:688-691`；`authorStrokePaint` 条件含 `isHorizontal`（`621`），竖排时为 `null` |

### C4. 竖排 / 横排判定：`isLatinBasedText` 逻辑、拉丁系走向、判定行

| 项 | 文件:行 | 原式 / 代码 |
|---|---|---|
| 函数定义与注释 | `CoilBookCover.kt:501-509` | `private fun isLatinBasedText(text: String?): Boolean`（`505`）；注释 `Returns true if more than 30% of characters are Latin letters.`（`503`） |
| 空值返回 | `CoilBookCover.kt:506` | `if (text.isNullOrBlank()) return false` |
| 拉丁比例计算 | `CoilBookCover.kt:507` | `val latinRatio = text.count { it in 'A'..'Z' \|\| it in 'a'..'z' }.toFloat() / text.length` |
| 阈值返回 | `CoilBookCover.kt:508` | `return latinRatio > 0.3f` |
| 配置横排开关 | `CoilBookCover.kt:532` | `val configIsHorizontal = coverSettings.infoOrientation == "1"` |
| 最终横排判定 | `CoilBookCover.kt:533-534` | `// If text contains Latin letters, force horizontal layout`；`val isHorizontal = configIsHorizontal \|\| isLatinBasedText(name)` |
| 拉丁系走向 | `CoilBookCover.kt:534` | `isLatinBasedText(name)` 为 `true` 时 `isHorizontal = true` → 走横排分支 |
| 横排分支 | `CoilBookCover.kt:562-574`（`nameTextPaint` / `nameLayout` / `nameLayoutX` / `nameLayoutY`）、`CoilBookCover.kt:612-619`（`authorText`）、`CoilBookCover.kt:645-662`、`CoilBookCover.kt:673-687` | 条件 `isHorizontal`（`562`、`612`、`621`） |
| 竖排分支 | `CoilBookCover.kt:577`、`CoilBookCover.kt:585-598`（`nameCharDraws`）、`CoilBookCover.kt:629-639`（`authorCharDraws`）、`CoilBookCover.kt:663-670`、`CoilBookCover.kt:688-691` | 条件 `!isHorizontal`（`577`、`585`、`629`） |

### C5. 书名与作者的相对位置（上下 / 左右、间距、对齐方式）

横排（`isHorizontal == true`）：

| 项 | 文件:行 | 原式 |
|---|---|---|
| 书名对齐 | `CoilBookCover.kt:551`、`CoilBookCover.kt:563`、`CoilBookCover.kt:568` | `textAlign = Paint.Align.CENTER`（`551`，`namePaint`）；`TextPaint(namePaint).apply { textAlign = Paint.Align.LEFT }`（`563`）；`.setAlignment(Layout.Alignment.ALIGN_CENTER)`（`568`） |
| 书名 X / Y | `CoilBookCover.kt:573-574`、`CoilBookCover.kt:647` | `val nameLayoutX = (viewWidth - nameMaxWidth) / 2f`（`573`）；`val nameLayoutY = viewHeight * 0.08f`（`574`）；`translate(nameLayoutX, nameLayoutY)`（`647`） |
| 作者对齐 | `CoilBookCover.kt:603`、`CoilBookCover.kt:677`、`CoilBookCover.kt:684` | `textAlign = Paint.Align.CENTER`（`603`）；`viewWidth / 2`（`677`、`684`，`drawText` 的 x） |
| 作者 Y | `CoilBookCover.kt:678`、`CoilBookCover.kt:685` | `viewHeight * 0.75f`（描边与填充两处 `drawText` 的 y） |
| 上下关系 | `CoilBookCover.kt:574` vs `CoilBookCover.kt:678` | 书名 `viewHeight * 0.08f`，作者 `viewHeight * 0.75f`；代码未出现「间距」变量或表达式，两者 Y 均由 `viewHeight` 比例直接给出 |
| 书名最大行数 / 省略 | `CoilBookCover.kt:569-570` | `.setMaxLines(3)`、`.setEllipsize(TextUtils.TruncateAt.END)` |
| 作者省略 | `CoilBookCover.kt:613-618` | `TextUtils.ellipsize(author, TextPaint(authorPaint), viewWidth * 0.9f, TextUtils.TruncateAt.END).toString()` |

竖排（`isHorizontal == false`）：

| 项 | 文件:行 | 原式 |
|---|---|---|
| 书名起始 X / Y | `CoilBookCover.kt:587-588` | `var startX = viewWidth * 0.16f`；`var startY = viewHeight * 0.16f` |
| 书名换列条件 / 复位 | `CoilBookCover.kt:592-595` | `if (startY > viewHeight * 0.8f) { startX += namePaint.textSize * 1.2f; startY = viewHeight * 0.2f }` |
| 作者起始 X / Y | `CoilBookCover.kt:631-633` | `val startX = viewWidth * 0.84f`；`var startY = (viewHeight * 0.16f - (author.length * charHeight)).coerceAtLeast(viewHeight * 0.2f)` |
| 左右关系 | `CoilBookCover.kt:587` vs `CoilBookCover.kt:631` | 书名 `viewWidth * 0.16f`（偏左），作者 `viewWidth * 0.84f`（偏右）；代码未出现「间距」变量或表达式，两者 X 均由 `viewWidth` 比例直接给出 |
| 逐字绘制对齐 | `CoilBookCover.kt:551`、`CoilBookCover.kt:603` | `namePaint.textAlign = Paint.Align.CENTER`（`551`）、`authorPaint.textAlign = Paint.Align.CENTER`（`603`）；`nativeCanvas.drawText(text, x, y, ...)` 在 `666`、`668`、`690` |

补充：作者显隐受书名约束 —— `CoilBookCover.kt:519-520` `val showAuthor = (if (isNight) coverSettings.showAuthorDark else coverSettings.showAuthor) && showName`；`CoilBookCover.kt:522` `if (!showName && !showAuthor) return`。

---

## D. 「未查到」汇总

1. `CoverTextOverlay` 中字号表达式的 clamp / 上下限（`coerceIn` / `coerceAtLeast` / `coerceAtMost` 作用于 `textSize`）：未查到。
2. `CoverTextOverlay` 横排书名的显式行高 / `setLineSpacing` / `lineHeight`：未查到（仅 `setMaxLines(3)` 于 `CoilBookCover.kt:569`，以及 `fontMetrics` 推导的逐字 `charHeight` 于 `586`、`630`）。
3. `CoverTextOverlay` 竖排作者描边（`authorCharDraws` 分支）：未查到（`CoverImageView.kt:207-211` 存在竖排作者描边，但不在本函数内）。
4. `BookshelfCover.kt` 内直接读取的 `CoverSettings` / `AppConfig` / `PreferKey` 配置字段：未查到。
5. `CoverBlurBackdrop.kt` 内直接读取的 `CoverSettings` / `AppConfig` / `PreferKey` 配置字段：未查到。
6. 四文件内对 `help\config\PreferKey.kt` 的引用：未查到（该路径文件不存在；`PreferKey.kt` 实际位于 `app\src\main\java\io\legado\app\constant\PreferKey.kt`）。
7. 四文件内对 `help\config\AppConfig.kt` 字段的读取：未查到（`AppConfig.kt` 存在于该路径，但四文件无 import 与字段引用）。
8. `CoilBookCover.kt` 内 `restrictCoverRatio`、`exploreFilterState` 的读取：未查到；`CoverImageView.kt` 内 `infoOrientation`、`defaultCover` / `defaultCoverDark`、`loadOnlyOnWifi`、`restrictCoverRatio`、`exploreFilterState` 的读取：未查到。
9. 书名与作者之间的显式「间距」变量/表达式（`CoilBookCover.kt` 内）：未查到（位置均为 `viewWidth` / `viewHeight` 比例常量）。
10. `CoilBookCover.kt` 第 699、700 行：未查到（文件到第 698 行就结束了，这两行不存在）。
    （2026-11-06 复核说明：原稿把这两行写成 `文件:行` 形式，行号本身越界，会让锚点校验报 OUT-OF-RANGE；改成不带冒号的表述，事实不变。）

---

## E. 附：配置字段定义位置（CoverSettings.kt）

`N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\domain\model\settings\CoverSettings.kt`
- `loadOnlyOnWifi` `:4`；`useDefaultCover` `:5`；`restrictCoverRatio` `:10`；`showShadow` `:11`；`showStroke` `:12`；`useDefaultColor` `:13`；`textColor` `:14`；`shadowColor` `:15`；`showName` `:16`；`showAuthor` `:17`；`textColorDark` `:18`；`shadowColorDark` `:19`；`showNameDark` `:20`；`showAuthorDark` `:21`；`infoOrientation` `:22`（默认 `"0"`）；`exploreFilterState` `:23`；`defaultCover` `:24`；`defaultCoverDark` `:25`。


---

## 块 5：字段全集与备份归属

路径缩写（本块）：
- `CoverSettings.kt` = `app/src/main/java/io/legado/app/domain/model/settings/CoverSettings.kt`（26 行）
- `FeatureSettingsRepositories.kt` = `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt`
- `PreferKey.kt` = `app/src/main/java/io/legado/app/constant/PreferKey.kt`
- `BackupConfig.kt` = `app/src/main/java/io/legado/app/help/storage/BackupConfig.kt`（489 行）
- `CoverConfig.kt` = `app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfig.kt`
- `CoverConfigScreen.kt` = `app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfigScreen.kt`
- `CoverConfigViewModel.kt` = `app/src/main/java/io/legado/app/ui/config/coverConfig/CoverConfigViewModel.kt`
- `CoilBookCover.kt` = `app/src/main/java/io/legado/app/ui/widget/components/image/cover/CoilBookCover.kt`
- `CoverImageView.kt` = `app/src/main/java/io/legado/app/ui/widget/image/CoverImageView.kt`
- 样本 `config.xml` = `N:\HarmonyProjects\测试\backup2026-10-22\config.xml`（381 行，20132 字节）

### 5.1 CoverSettings.kt 的 18 个字段（名字 / 类型 / 默认值 / 注释）

源文件 `CoverSettings.kt:3-26`，`data class CoverSettings(`。逐字段：

| # | 字段 | 类型 | 默认值 | 注释（`CoverSettings.kt:行`） |
| --- | --- | --- | --- | --- |
| 1 | `loadOnlyOnWifi` | `Boolean` | `false` | `CoverSettings.kt:4`；无注释 |
| 2 | `useDefaultCover` | `Boolean` | `false` | `CoverSettings.kt:5`；无注释 |
| 3 | `restrictCoverRatio` | `Boolean` | `true` | `CoverSettings.kt:6-9` 文档注释：限制封面比例：开启（默认）时搜索/发现/详情页封面固定 5:7，关闭后按原图宽高比自适应（书架、网格等其他布局不受影响） |
| 4 | `showShadow` | `Boolean` | `false` | `CoverSettings.kt:11`；无注释 |
| 5 | `showStroke` | `Boolean` | `true` | `CoverSettings.kt:12`；无注释 |
| 6 | `useDefaultColor` | `Boolean` | `true` | `CoverSettings.kt:13`；无注释 |
| 7 | `textColor` | `Int` | `-16777216` | `CoverSettings.kt:14`；无注释 |
| 8 | `shadowColor` | `Int` | `-16777216` | `CoverSettings.kt:15`；无注释 |
| 9 | `showName` | `Boolean` | `true` | `CoverSettings.kt:16`；无注释 |
| 10 | `showAuthor` | `Boolean` | `true` | `CoverSettings.kt:17`；无注释 |
| 11 | `textColorDark` | `Int` | `-1` | `CoverSettings.kt:18`；无注释 |
| 12 | `shadowColorDark` | `Int` | `-1` | `CoverSettings.kt:19`；无注释 |
| 13 | `showNameDark` | `Boolean` | `true` | `CoverSettings.kt:20`；无注释 |
| 14 | `showAuthorDark` | `Boolean` | `true` | `CoverSettings.kt:21`；无注释 |
| 15 | `infoOrientation` | `String` | `"0"` | `CoverSettings.kt:22`；无注释 |
| 16 | `exploreFilterState` | `Int` | `0` | `CoverSettings.kt:23`；无注释 |
| 17 | `defaultCover` | `String` | `""` | `CoverSettings.kt:24`；无注释 |
| 18 | `defaultCoverDark` | `String` | `""` | `CoverSettings.kt:25`；无注释 |

### 5.2 18 字段 ↔ PreferKey 键名映射

来源 `FeatureSettingsRepositories.kt:178-197`（`Preferences.toCoverSettings()`）与 `FeatureSettingsRepositories.kt:199-218`（`CoverSettings.toPrefMap()`），两处逐字段一一对应。`PreferKey.kt` 中常量定义行：

| # | 字段 | PreferKey 常量 | 键名字符串 | 常量定义行 |
| --- | --- | --- | --- | --- |
| 1 | `loadOnlyOnWifi` | `PreferKey.loadCoverOnlyWifi` | `"loadCoverOnlyWifi"` | `PreferKey.kt:16` |
| 2 | `useDefaultCover` | `PreferKey.useDefaultCover` | `"useDefaultCover"` | `PreferKey.kt:15` |
| 3 | `restrictCoverRatio` | `PreferKey.coverRestrictRatio` | `"coverRestrictRatio"` | `PreferKey.kt:17` |
| 4 | `showShadow` | `PreferKey.coverShowShadow` | `"coverShowShadow"` | `PreferKey.kt:20` |
| 5 | `showStroke` | `PreferKey.coverShowStroke` | `"coverShowStroke"` | `PreferKey.kt:21` |
| 6 | `useDefaultColor` | `PreferKey.coverDefaultColor` | `"coverDefaultColor"` | `PreferKey.kt:26` |
| 7 | `textColor` | `PreferKey.coverTextColor` | `"coverTextColor"` | `PreferKey.kt:22` |
| 8 | `shadowColor` | `PreferKey.coverShadowColor` | `"coverShadowColor"` | `PreferKey.kt:24` |
| 9 | `showName` | `PreferKey.coverShowName` | `"coverShowName"` | `PreferKey.kt:18` |
| 10 | `showAuthor` | `PreferKey.coverShowAuthor` | `"coverShowAuthor"` | `PreferKey.kt:19` |
| 11 | `textColorDark` | `PreferKey.coverTextColorN` | `"coverTextColorN"` | `PreferKey.kt:23` |
| 12 | `shadowColorDark` | `PreferKey.coverShadowColorN` | `"coverShadowColorN"` | `PreferKey.kt:25` |
| 13 | `showNameDark` | `PreferKey.coverShowNameN` | `"coverShowNameN"` | `PreferKey.kt:27` |
| 14 | `showAuthorDark` | `PreferKey.coverShowAuthorN` | `"coverShowAuthorN"` | `PreferKey.kt:28` |
| 15 | `infoOrientation` | `PreferKey.coverInfoOrientation` | `"coverInfoOrientation"` | `PreferKey.kt:29` |
| 16 | `exploreFilterState` | `PreferKey.exploreFilterState` | `"explore_filter_state"` | `PreferKey.kt:429` |
| 17 | `defaultCover` | `PreferKey.defaultCover` | `"defaultCover"` | `PreferKey.kt:108` |
| 18 | `defaultCoverDark` | `PreferKey.defaultCoverDark` | `"defaultCoverDark"` | `PreferKey.kt:109` |

### 5.3 `coverPrefKeys`（14 键）与 `alwaysIgnoredPreferenceKeys`

`BackupConfig.kt:396-411` 的 `private val coverPrefKeys = arrayOf(`，逐键：

```
BackupConfig.kt:397  PreferKey.useDefaultCover        → "useDefaultCover"
BackupConfig.kt:398  PreferKey.loadCoverOnlyWifi     → "loadCoverOnlyWifi"
BackupConfig.kt:399  PreferKey.coverShowName         → "coverShowName"
BackupConfig.kt:400  PreferKey.coverShowAuthor       → "coverShowAuthor"
BackupConfig.kt:401  PreferKey.coverShowNameN        → "coverShowNameN"
BackupConfig.kt:402  PreferKey.coverShowAuthorN      → "coverShowAuthorN"
BackupConfig.kt:403  PreferKey.coverShowShadow       → "coverShowShadow"
BackupConfig.kt:404  PreferKey.coverShowStroke       → "coverShowStroke"
BackupConfig.kt:405  PreferKey.coverTextColor        → "coverTextColor"
BackupConfig.kt:406  PreferKey.coverTextColorN       → "coverTextColorN"
BackupConfig.kt:407  PreferKey.coverShadowColor      → "coverShadowColor"
BackupConfig.kt:408  PreferKey.coverShadowColorN     → "coverShadowColorN"
BackupConfig.kt:409  PreferKey.coverDefaultColor     → "coverDefaultColor"
BackupConfig.kt:410  PreferKey.coverInfoOrientation  → "coverInfoOrientation"
```
消费点：`BackupConfig.kt:419`（`backupIgnoreCoverConfig && coverPrefKeys.contains(key)`）、`BackupConfig.kt:431`（`ignoreCoverConfig && coverPrefKeys.contains(key)`）。

`alwaysIgnoredPreferenceKeys` 定义在 `BackupConfig.kt:11-33`，`setOf(` 成员逐行：
`BackupConfig.kt:12` `PreferKey.defaultCover`、`BackupConfig.kt:13` `PreferKey.defaultCoverDark`、`BackupConfig.kt:14` `PreferKey.backupPath`、`BackupConfig.kt:15` `PreferKey.defaultBookTreeUri`、`BackupConfig.kt:16` `PreferKey.webDavDeviceName`、`BackupConfig.kt:17` `PreferKey.launcherIcon`、`BackupConfig.kt:18` `PreferKey.bitmapCacheSize`、`BackupConfig.kt:19` `PreferKey.webServiceWakeLock`、`BackupConfig.kt:20` `PreferKey.readAloudWakeLock`、`BackupConfig.kt:21` `PreferKey.audioPlayWakeLock`、`BackupConfig.kt:22` `LocalPreferencesKeys.PASSWORD.name`、`BackupConfig.kt:23` `LocalPreferencesKeys.MIGRATED_TO_SETTINGS.name`、`BackupConfig.kt:28-32` 五个 `LocalPreferencesKeys.PRIVATE_*`。消费点 `BackupConfig.kt:414`（`if (key in alwaysIgnoredPreferenceKeys) return false`）。

### 5.4 18 字段里不在 14 键 `coverPrefKeys` 的字段（逐字段标注）

| # | 字段 | 键名 | 在 coverPrefKeys(14) 里 | 在 alwaysIgnoredPreferenceKeys 里 | 定义/判据行 |
| --- | --- | --- | --- | --- | --- |
| 1 | `restrictCoverRatio` | `coverRestrictRatio` | 不在 | 不在 | `PreferKey.kt:17`；`BackupConfig.kt:396-411` 无此项；`BackupConfig.kt:11-33` 无此项 |
| 2 | `exploreFilterState` | `explore_filter_state` | 不在 | 不在 | `PreferKey.kt:429`；`BackupConfig.kt:396-411` 无此项；`BackupConfig.kt:11-33` 无此项 |
| 3 | `defaultCover` | `defaultCover` | 不在 | **在**（`BackupConfig.kt:12`） | `PreferKey.kt:108`；`BackupConfig.kt:12` |
| 4 | `defaultCoverDark` | `defaultCoverDark` | 不在 | **在**（`BackupConfig.kt:13`） | `PreferKey.kt:109`；`BackupConfig.kt:13` |

其余 14 个字段的键名均在 `coverPrefKeys`（`BackupConfig.kt:397-410`）内；其中 `alwaysIgnoredPreferenceKeys` 不含这 14 键中任何一个（`BackupConfig.kt:11-33`）。

### 5.5 样本 `config.xml` 里这些键

样本 `N:\HarmonyProjects\测试\backup2026-10-22\config.xml`（381 行）。逐键 `grep -n 'name="<键>"'`：

14 个 coverPrefKeys 键**全部命中**：
```
config.xml:227  <boolean name="loadCoverOnlyWifi" value="false" />
config.xml:228  <boolean name="useDefaultCover" value="false" />
config.xml:229  <boolean name="coverShowShadow" value="false" />
config.xml:231  <boolean name="coverShowStroke" value="true" />
config.xml:233  <boolean name="coverDefaultColor" value="true" />
config.xml:236  <int name="coverTextColor" value="-16777216" />
config.xml:238  <int name="coverShadowColor" value="-16777216" />
config.xml:240  <boolean name="coverShowName" value="true" />
config.xml:242  <boolean name="coverShowAuthor" value="true" />
config.xml:245  <int name="coverTextColorN" value="-1" />
config.xml:247  <int name="coverShadowColorN" value="-1" />
config.xml:249  <boolean name="coverShowNameN" value="true" />
config.xml:251  <boolean name="coverShowAuthorN" value="true" />
config.xml:252  <string name="coverInfoOrientation">0</string>
```

18 字段对应的键名在样本里：
- `coverRestrictRatio`（`restrictCoverRatio`）：**未查到**（样本内 `name="coverRestrictRatio"` 0 命中）。
- `explore_filter_state`（`exploreFilterState`）：**命中** `config.xml:254`（注意键名是 `explore_filter_state`，不是 `exploreFilterState`；用 `exploreFilterState` 字面检索为 0 命中）。
- `defaultCover`（`defaultCover`）：**未查到**。
- `defaultCoverDark`（`defaultCoverDark`）：**未查到**。

（样本中 4 个「不在 coverPrefKeys」字段的键：`explore_filter_state` 命中，`coverRestrictRatio` / `defaultCover` / `defaultCoverDark` 三个未查到。）

### 5.6 逐字段消费者（字段 → 消费文件:行）

以下为 `CoverSettings` 字段在 `.kt` 中的读取/写入点（`grep -rn --include=*.kt`，已排除 `CoverSettings.kt` 声明与 `FeatureSettingsRepositories.kt:178-218` 映射自身）。同名局部变量（如阅读器的 `textColor`、胶囊的 `showName`）另注。

**1 `loadOnlyOnWifi`**
- `CoverConfig.kt:9` `val loadCoverOnlyWifi get() = settings.loadOnlyOnWifi`
- `CoverConfigScreen.kt:99` `checked = settings.loadOnlyOnWifi`
- `CoverConfigViewModel.kt:56` `updateSettings { it.copy(loadOnlyOnWifi = intent.value) }`
- `CoilBookCover.kt:227` `loadOnlyWifi = coverSettings.loadOnlyOnWifi`
- `BookshelfCoverPreloader.kt:183` `enqueueTarget(target, coverSettings.loadOnlyOnWifi)`、`BookshelfCoverPreloader.kt:238` 形参 `loadOnlyOnWifi: Boolean`
- `BookInfoViewModel.kt:852` `loadOnlyWifi = coverSettingsGateway.currentSettings.loadOnlyOnWifi`、`BookInfoViewModel.kt:2151` `loadCoverOnlyOnWifi = cover.loadOnlyOnWifi`
- `PlayerThemeOverride.kt:52` `val loadOnlyWifi = !useDefaultCover && coverSettings.loadOnlyOnWifi`

**2 `useDefaultCover`**
- `CoverConfig.kt:10`、`CoverConfigScreen.kt:114`、`CoverConfigViewModel.kt:58`
- `AppConfig.kt:78` `val useDefaultCover get() = cover.useDefaultCover`
- `BookCover.kt:125`、`BookCover.kt:228`（`if (coverSettingsGateway.currentSettings.useDefaultCover)`）
- `CoilBookCover.kt:107`、`:138`、`:314`
- `CoverImageView.kt:278`
- `BookshelfCoverPreloader.kt:153`、`PlayerThemeOverride.kt:34`
- `ThemePackageSettingsRepository.kt:130`（`coverUseDefault = boolean(PreferKey.useDefaultCover, false)`）、`:262`（`PreferKey.useDefaultCover to data.coverUseDefault`）
- `BackupConfig.kt:397`（coverPrefKeys 成员）

**3 `restrictCoverRatio`**
- `CoverConfigScreen.kt:161` `checked = settings.restrictCoverRatio`、`CoverConfigViewModel.kt:60`
- `SearchBookItem.kt:85` `!LocalAppUiConfiguration.current.cover.restrictCoverRatio`
- `BookInfoScreen.kt:1169` `!LocalAppUiConfiguration.current.cover.restrictCoverRatio`
- `PreferKey.kt:17` 常量定义

**4 `showShadow`**
- `CoverConfig.kt:11`、`CoverConfigScreen.kt:136`、`CoverConfigViewModel.kt:62`
- `CoilBookCover.kt:387`、`:555`、`:606`、`:657`
- `CoverImageView.kt:151`、`:195`

**5 `showStroke`**
- `CoverConfig.kt:12`、`CoverConfigScreen.kt:144`、`CoverConfigViewModel.kt:64`
- `CoilBookCover.kt:577`、`:621`、`:648`
- `CoverImageView.kt:163`、`:207`

**6 `useDefaultColor`**
- `CoverConfig.kt:13`、`CoverConfigScreen.kt:152`、`CoverConfigViewModel.kt:66`
- `CoilBookCover.kt:525`、`CoverImageView.kt:168`、`:212`

**7 `textColor`**（与阅读器 `ReadBookConfig.textColor` 等同名项区分）
- `CoverConfig.kt:15`、`CoverConfigScreen.kt:203`、`:216`、`:351`
- `CoverConfigViewModel.kt:80`（`it.copy(textColor = intent.value)`，见 `CoverConfigViewModel.kt:80` 附近）
- `CoilBookCover.kt:528` `if (isNight) coverSettings.textColorDark else coverSettings.textColor`
- `CoverImageView.kt:68` `private val colorKey get() = if (isNightTheme) coverSettings.textColorDark else coverSettings.textColor`、`:171`、`:215`
- 同名但非本字段：`ReadBookConfig.kt:55`、`:555`、`:893`，`LegacyReaderPageDecorationFactory.kt:154/180/203`、`HighlightRule.kt:18` 等（属阅读配置/高亮规则，非 CoverSettings）

**8 `shadowColor`**（同上，与 `ReadBookConfig.shadowColor` 区分）
- `CoverConfig.kt:16`、`CoverConfigScreen.kt:224`、`:237`、`:352`
- `CoverConfigViewModel.kt:82`
- `CoilBookCover.kt:530-531`、`:531` `if (isNight) coverSettings.shadowColorDark else coverSettings.shadowColor`
- `CoverImageView.kt:69`、`:156`、`:200`
- 同名但非本字段：`ReadBookConfig.kt:388`、`:580`、`:884`、`ShadowSetSheet.kt:101`、`TopBarLiquidGlass.kt:33`、`ShadowLayout.kt:144`

**9 `showName`**（与胶囊 `CastCapsuleStyle.showName` 区分）
- `CoverConfig.kt:17`、`CoverConfigScreen.kt:246`、`:256`（`enabled = settings.showName`）、`CoverConfigViewModel.kt:72`
- `CoilBookCover.kt:518` `val showName = if (isNight) coverSettings.showNameDark else coverSettings.showName`
- `CoverImageView.kt:144` 同式
- 同名但非本字段：`CastCapsuleStyle.kt:27`、`CastCapsuleGeometry.kt:59/83/105`、`CastCapsuleStyleScreen.kt:371/372/585`、`ReaderCanvasSurface.kt:3353-3354`

**10 `showAuthor`**
- `CoverConfig.kt:18`、`CoverConfigScreen.kt:255`、`CoverConfigViewModel.kt:74`
- `CoilBookCover.kt:519-520` `val showAuthor = (if (isNight) coverSettings.showAuthorDark else coverSettings.showAuthor) && showName`
- `CoverImageView.kt:186-187`

**11 `textColorDark`**
- `CoverConfig.kt:20`、`CoverConfigScreen.kt:266`、`:279`、`:353`、`CoverConfigViewModel.kt:84`
- `CoilBookCover.kt:528`、`CoverImageView.kt:68`

**12 `shadowColorDark`**
- `CoverConfig.kt:21`、`CoverConfigScreen.kt:287`、`:300`、`:354`、`CoverConfigViewModel.kt:86`
- `CoilBookCover.kt:531`、`CoverImageView.kt:69`

**13 `showNameDark`**
- `CoverConfig.kt:22`、`CoverConfigScreen.kt:309`、`:319`、`CoverConfigViewModel.kt:76`
- `CoilBookCover.kt:518`、`CoverImageView.kt:144`

**14 `showAuthorDark`**
- `CoverConfig.kt:23`、`CoverConfigScreen.kt:318`、`CoverConfigViewModel.kt:78`
- `CoilBookCover.kt:520`、`CoverImageView.kt:187`

**15 `infoOrientation`**
- `CoverConfig.kt:24`、`CoverConfigScreen.kt:171`（`selectedValue = settings.infoOrientation`）、`CoverConfigViewModel.kt:68`
- `CoilBookCover.kt:532` `val configIsHorizontal = coverSettings.infoOrientation == "1"`

**16 `exploreFilterState`**
- `CoverConfig.kt:25`、`CoverConfigScreen.kt:186`（`selectedValue = settings.exploreFilterState.toString()`）、`CoverConfigViewModel.kt:70`
- `ExploreShowViewModel.kt:249` `filterStateId = coverSettings.exploreFilterState`
- `PreferKey.kt:429` 常量值 `"explore_filter_state"`

**17 `defaultCover`**
- `CoverConfig.kt:14`、`CoverConfigScreen.kt`（第 4 项 default_cover Clickable 的绑定字段未查到，见块 1）
- `CoilBookCover.kt:143`、`:319` `if (isNight) coverSettings.defaultCoverDark else coverSettings.defaultCover`
- `PlayerThemeOverride.kt:36` 同式
- `CoverAlbumRepository.kt:242`（`legacyLight = AppConfigStore.getString(PreferKey.defaultCover)`）、`:297`（`PreferKey.defaultCover to selectedImagePaths(isDark = false).joinToString(",")`）
- `ThemePackageSettingsRepository.kt:134`（`coverDefaultImage = string(PreferKey.defaultCover, "")`）、`:266`
- `BookInfoViewModel.kt:2152` `defaultCover = cover.defaultCover`、`BookInfoContract.kt:54`、`BookInfoScreen.kt:231`、`:812`
- `BackupConfig.kt:12`（alwaysIgnoredPreferenceKeys 成员）
- `PreferKey.kt:108`

**18 `defaultCoverDark`**
- `CoverConfig.kt:19`
- `CoilBookCover.kt:143`、`:319`、`PlayerThemeOverride.kt:36`
- `CoverAlbumRepository.kt:245`（`legacyDark = AppConfigStore.getString(PreferKey.defaultCoverDark)`）、`:298`
- `ThemePackageSettingsRepository.kt:139`、`:271`
- `BookInfoViewModel.kt:2153`、`BookInfoContract.kt:55`、`BookInfoScreen.kt:232`、`:813`
- `ThemeConfigViewModel.kt:208`（`val defaultCover = CoverSettings()` 为构造默认对象，非本字段读取）
- `BackupConfig.kt:13`（alwaysIgnoredPreferenceKeys 成员）
- `PreferKey.kt:109`


---

## 块 6：本地现状（HarmonyOS ArkTS 端）

路径缩写（本块，前缀 `N:\HarmonyProjects\legado-with-md3-harmonyos\entry\src\main\ets\`）：
- `BookCover.ets` = `…\components\BookCover.ets`（254 行）
- `CoverTextLayout.ets` = `…\components\CoverTextLayout.ets`（173 行）
- `CoverSettingsRepository.ets` = `…\data\CoverSettingsRepository.ets`（168 行）
- `AppCoverSettingsPage.ets` = `…\pages\AppCoverSettingsPage.ets`（252 行）
- `Index.ets` = `…\pages\Index.ets`
- `BackupRepository.ets` = `…\data\BackupRepository.ets`
- `ThemePackageRepository.ets` = `…\data\ThemePackageRepository.ets`
- `BookRepository.ets` = `…\data\BookRepository.ets`
- `EpubRepository.ets` = `…\data\EpubRepository.ets`
- `Book.ets` = `…\model\Book.ets`

### 6.1 本地已实现的可视行为清单（逐条 文件:行）

`BookCover.ets`：
| # | 可视行为 | 文件:行 |
| --- | --- | --- |
| 1 | `hasCoverImage()`：`coverUri` 非空且 `!imageFailed` 才算有封面图 | `BookCover.ets:51-53` |
| 2 | 有封面图时 `Image(this.book.coverUri)`，`width/height('100%')`、`objectFit(ImageFit.Cover)`、`borderRadius`、`onError` 置 `imageFailed=true` | `BookCover.ets:154-161` |
| 3 | 无封面图时铺满 `Canvas(coverTextContext)` 画文字封面，`onReady` / `onAreaChange` 触发重绘 | `BookCover.ets:162-179`、`BookCover.ets:105-150`（`paintCoverText`） |
| 4 | `paintCoverText` 里 `buildCoverTextLayout(widthVp, heightVp, title, author, coverSettings, 1.2)` 取排版，`layout.glyphs.length === 0` 时返回 | `BookCover.ets:106-114` |
| 5 | 逐字绘制：`context.font` 由 `vp2px(glyph.fontSize)` 换算，`bold` 用 `bold ...px sans-serif` | `BookCover.ets:118-123` |
| 6 | 描边：`showStroke` 为 true 时 `strokeStyle='#FFFFFF'`、`lineWidth = Math.max(1, glyph.fontSize / 10)`、`strokeText` | `BookCover.ets:127-131` |
| 7 | 阴影：`showShadow` 为 true 时 `shadowBlur=4`、`shadowOffsetX/Y=2`、`shadowColor=coverShadowColor()`；否则三者归零；末尾再复位 | `BookCover.ets:133-142`、`:146-149` |
| 8 | 填充：`fillStyle = fillColor`（`coverTextColor()`）、`fillText` | `BookCover.ets:115-116`、`:143-144` |
| 9 | 夜间/日间开关：`effectiveShowName()` 取 `showNameDark`/`showName`；`effectiveShowAuthor()` 取 `showAuthorDark`/`showAuthor` 且 `&& effectiveShowName()` | `BookCover.ets:56-64` |
| 10 | 文字色：`useDefaultColor` 为 true 时 `'#F1F2F6'`，否则 `textColorDark`/`textColor` | `BookCover.ets:73-76` |
| 11 | 阴影色：`shadowColorDark`/`shadowColor` | `BookCover.ets:78-80` |
| 12 | 居中书本图标 `AppGlyph({name:'book', tint:'#8B90A0', glyphSize: coverIconSize()})`，边长 `Math.max(16, Math.round(width * 0.35))` | `BookCover.ets:89-94`、`:182` |
| 13 | 「缺正文」角标 `Text('缺正文')` 红底、`chapterCount` 角标 | `BookCover.ets:185-201` |
| 14 | 底部书签图标 `AppGlyph({name:'bookmark'})` | `BookCover.ets:206-210` |
| 15 | 根 `Stack` 的 `backgroundColor(bookCoverColor(book))`、`borderRadius`、`shadow`（`shadowEnabled` 时 `radius:6`） | `BookCover.ets:153`、`:219-225` |
| 16 | 尺寸：`coverWidth()` / `coverHeight()`；`fillWidth` 时按 `5:7`（`maxWidth * 7 / 5`），否则固定 `92×128`（mini 48×68、compact 70×100） | `BookCover.ets:234-253` |
| 17 | `@Prop` 入参：`book`、`compact`、`mini`、`displayWidth/Height`、`cornerRadius`、`showChapterBadge`、`shadowEnabled`、`fillWidth`、`maxWidth`、`coverSettings`（默认 `DEFAULT_COVER_SETTINGS`）、`isNight` | `BookCover.ets:12-46` |

`CoverTextLayout.ets`：
| # | 可视行为 | 文件:行 |
| --- | --- | --- |
| 1 | `isLatinBasedText(value)`：逐字符统计 `A-Z`/`a-z`，`latin / value.length > 0.3` 判为拉丁系 | `CoverTextLayout.ets:39-49` |
| 2 | `isCoverTextHorizontal(title, settings)`：`settings.infoOrientation === '1' || isLatinBasedText(title)` | `CoverTextLayout.ets:52-54` |
| 3 | `buildCoverTextLayout(widthPx, heightPx, title, author, settings, charHeightRatio)`：`showAuthor = settings.showAuthor && showName`、`ratio = charHeightRatio > 0 ? charHeightRatio : 1.2` | `CoverTextLayout.ets:66-78` |
| 4 | 书名字号 `fontSize = Math.max(1, widthPx / 8)`；横排 `maxWidth = widthPx * 0.8`、`lineHeight = fontSize * ratio`、最多 3 行、起点 `y = heightPx*0.08 + fontSize + lineHeight*lineIndex`、`x = widthPx/2` | `CoverTextLayout.ets:80-108` |
| 5 | 竖排逐字：`startX = widthPx*0.16`、`startY = heightPx*0.16`，`startY += charHeight`；`startY > heightPx*0.8` 时换列 `startX += fontSize*1.2`、`startY = heightPx*0.2` | `CoverTextLayout.ets:109-127` |
| 6 | 作者字号 `fontSize = Math.max(1, widthPx / 12)`；横排 `x = widthPx/2, y = heightPx*0.75` | `CoverTextLayout.ets:130-138` |
| 7 | 竖排作者：`startX = widthPx*0.84`、`startY = Math.max(heightPx*0.16 - author.length*charHeight, heightPx*0.2)`，逐字 `startY += charHeight` | `CoverTextLayout.ets:139-153` |
| 8 | `estimateTextWidth()`：拉丁字符 `fontSize*0.55`、其余 `fontSize*1`，仅用于横排折行判断 | `CoverTextLayout.ets:165-173` |
| 9 | 返回 `CoverTextLayout { glyphs, horizontal }`；`widthPx<=0 || heightPx<=0` 时返回空 glyphs | `CoverTextLayout.ets:26-31`、`:72-74`、`:156` |

`CoverSettingsRepository.ets`：
| # | 行为 | 文件:行 |
| --- | --- | --- |
| 1 | `interface CoverSettings` 声明 12 字段（含注释「对应 PreferKey.xxx」） | `CoverSettingsRepository.ets:11-41` |
| 2 | `DEFAULT_COVER_SETTINGS` 12 项默认值 | `CoverSettingsRepository.ets:51-64` |
| 3 | `copyCoverSettings()` 逐字段复制 | `CoverSettingsRepository.ets:67-82` |
| 4 | `preferenceName = 'legado_cover_settings'`、`cached`、`loaded`、`saveQueue` | `CoverSettingsRepository.ets:86-89` |
| 5 | `get()` / `isLoaded()` | `CoverSettingsRepository.ets:92-98` |
| 6 | `load(context)`：逐字段 `readBoolean`/`readColor`，`infoOrientation` 单独读；`catch` 保持默认值并 `console.error` | `CoverSettingsRepository.ets:101-128` |
| 7 | `save(context, settings)`：经 `saveQueue` 串行，逐字段 `store.put(...)`（键名 `showName`…`infoOrientation`）、`flush()`、更新 cached | `CoverSettingsRepository.ets:131-153` |
| 8 | `readBoolean` / `readColor`（类型不符则回落 fallback） | `CoverSettingsRepository.ets:155-167` |
| 9 | 文件头注释：`字段名与 Android PreferKey 保持一致`；`其余（网络封面、相册、规则引擎）不在本轮范围` | `CoverSettingsRepository.ets:4-10` |

`AppCoverSettingsPage.ets` 可视组件：`CollapsingSettingsHeader`（`:54`）、`Scroll`+`onScroll`→`updateHeader()`（`:56`、`:135`、`:31-37`）、4 个 `CoverSettingsSection`（分组标题「通用」「书架显示」「日间封面」「夜间封面」，`:58`、`:78`、`:89`、`:111`）、`CoverSettingsAction`（`:185-200`）、`CoverSettingsSwitch`（`:164-182`）、`CoverSettingsChoice`（`:203-226`）、`CoverSettingsColor`（`:229-252`）、末尾提示 `Text`（`:132-133`）。

### 6.2 本地 12 字段与上游 18 字段的双向差集

本地 12 字段（名字 / 类型 / 默认值，均来自 `CoverSettingsRepository.ets:11-41` 与 `:51-64`）：
`showName:boolean=true`、`showAuthor:boolean=true`、`showNameDark:boolean=true`、`showAuthorDark:boolean=true`、`useDefaultColor:boolean=true`、`textColor:string='#000000'`、`textColorDark:string='#FFFFFF'`、`showStroke:boolean=true`、`showShadow:boolean=false`、`shadowColor:string='#000000'`、`shadowColorDark:string='#FFFFFF'`、`infoOrientation:string='0'`。

上游 18 字段见块 5.1（`CoverSettings.kt:3-26`）。

- **上游有、本地没有（6 个，按字段名）**：`loadOnlyOnWifi`（`CoverSettings.kt:4`）、`useDefaultCover`（`:5`）、`restrictCoverRatio`（`:10`）、`exploreFilterState`（`:23`）、`defaultCover`（`:24`）、`defaultCoverDark`（`:25`）。
- **本地有、上游没有（0 个）**：本地 12 个字段名在上游 `CoverSettings.kt:3-26` 中同名存在。
- **同名但类型/默认值不同**：
  - `textColor`：上游 `Int` 默认 `-16777216`（`CoverSettings.kt:14`），本地 `string` 默认 `'#000000'`（`CoverSettingsRepository.ets:23`、`:57`）。
  - `textColorDark`：上游 `Int` 默认 `-1`（`CoverSettings.kt:18`），本地 `string` 默认 `'#FFFFFF'`（`CoverSettingsRepository.ets:25`、`:58`）。
  - `shadowColor`：上游 `Int` 默认 `-16777216`（`CoverSettings.kt:15`），本地 `string` 默认 `'#000000'`（`CoverSettingsRepository.ets:31`、`:61`）。
  - `shadowColorDark`：上游 `Int` 默认 `-1`（`CoverSettings.kt:19`），本地 `string` 默认 `'#FFFFFF'`（`CoverSettingsRepository.ets:33`、`:62`）。
- **本地持久化键名与上游 PreferKey 键名的差别**：本地 `save()` 写入的键为 `showName`、`showAuthor`、`showNameDark`、`showAuthorDark`、`useDefaultColor`、`showStroke`、`showShadow`、`textColor`、`textColorDark`、`shadowColor`、`shadowColorDark`、`infoOrientation`（`CoverSettingsRepository.ets:135-146`），存于 `preferences` 名 `legado_cover_settings`（`:86`）；上游同名字段对应的 PreferKey 键名见块 5.2（如 `showName` → `coverShowName`、`showNameDark` → `coverShowNameN`、`infoOrientation` → `coverInfoOrientation`）。

### 6.3 设置页每一条的当前实现（共 15 条）

分类口径：`真回调` = `applyChange(...)` → `this.onChange(draft)`（`AppCoverSettingsPage.ets:40-45`）→ `Index.ets:8142-8150` 的 `onChange` → `saveCoverSettings(settings)`（`Index.ets:5979-5991`）→ `CoverSettingsRepository.save()`（`Index.ets:5986`）；`onUnavailableAction` = 直接调 `this.onUnavailableAction(...)`；`只改 @State 不落盘` = 仅改 `@State settings` 不调 `onChange`。

| # | 分组 / 条目 | 控件 | 当前实现 | 文件:行 |
| --- | --- | --- | --- | --- |
| 1 | 通用 / 封面规则 | `CoverSettingsAction` | `onUnavailableAction('封面规则编辑尚未迁移')` | `AppCoverSettingsPage.ets:59` |
| 2 | 通用 / 默认封面 | `CoverSettingsAction` | `onUnavailableAction('默认封面相册选择尚未迁移')` | `AppCoverSettingsPage.ets:60` |
| 3 | 通用 / 显示字体阴影 | `CoverSettingsSwitch` | 真回调 `draft.showShadow = value` | `AppCoverSettingsPage.ets:61-65` |
| 4 | 通用 / 显示字体描边 | `CoverSettingsSwitch` | 真回调 `draft.showStroke = value` | `AppCoverSettingsPage.ets:66-70` |
| 5 | 通用 / 使用默认颜色 | `CoverSettingsSwitch` | 真回调 `draft.useDefaultColor = value` | `AppCoverSettingsPage.ets:71-75` |
| 6 | 书架显示 / 封面信息方向 | `CoverSettingsChoice` | 真回调 `draft.infoOrientation = index === 1 ? '1' : '0'`；`options: ['竖向','横向']` | `AppCoverSettingsPage.ets:79-85` |
| 7 | 书架显示 / 网络书籍角标 | `CoverSettingsAction` | `onUnavailableAction('网络书籍角标设置尚未迁移')` | `AppCoverSettingsPage.ets:86` |
| 8 | 日间封面 / 文字颜色 | `CoverSettingsColor` | 真回调 `draft.textColor = color`；`disabled: this.settings.useDefaultColor` | `AppCoverSettingsPage.ets:90-94` |
| 9 | 日间封面 / 文字阴影颜色 | `CoverSettingsColor` | 真回调 `draft.shadowColor = color`；`disabled: !this.settings.showShadow` | `AppCoverSettingsPage.ets:95-99` |
| 10 | 日间封面 / 显示书名 | `CoverSettingsSwitch` | 真回调 `draft.showName = value` | `AppCoverSettingsPage.ets:100-103` |
| 11 | 日间封面 / 显示作者 | `CoverSettingsSwitch` | 真回调 `draft.showAuthor = value`；`detail: '关闭书名显示时不生效'` | `AppCoverSettingsPage.ets:104-108` |
| 12 | 夜间封面 / 文字颜色 | `CoverSettingsColor` | 真回调 `draft.textColorDark = color`；`disabled: this.settings.useDefaultColor` | `AppCoverSettingsPage.ets:112-116` |
| 13 | 夜间封面 / 文字阴影颜色 | `CoverSettingsColor` | 真回调 `draft.shadowColorDark = color`；`disabled: !this.settings.showShadow` | `AppCoverSettingsPage.ets:117-121` |
| 14 | 夜间封面 / 显示书名 | `CoverSettingsSwitch` | 真回调 `draft.showNameDark = value` | `AppCoverSettingsPage.ets:122-125` |
| 15 | 夜间封面 / 显示作者 | `CoverSettingsSwitch` | 真回调 `draft.showAuthorDark = value`；`detail: '关闭书名显示时不生效'` | `AppCoverSettingsPage.ets:126-130` |

统计：15 条中 `真回调` 12 条、`onUnavailableAction` 3 条（#1、#2、#7）、`只改 @State 不落盘` **0 条**（`applyChange` 在 `AppCoverSettingsPage.ets:40-45` 同时改 `@State settings` 并调 `onChange`，两者同时发生）。
补充：`aboutToAppear()` 从 `CoverSettingsRepository.get()` 取初值（`AppCoverSettingsPage.ets:27-29`）；`TEXT_COLOR_OPTIONS` 6 色（`:48-50`）；`CoverSettingsColor.nextColor()` 循环取下一色、色块 26×26 圆形、disabled 时 `opacity(0.4)` 且 `.onClick` 内 `if (!this.disabled)`（`:238-250`）。

### 6.4 本地有没有 coverRule.json / 相册 / 网络封面下载

- **coverRule.json 实体文件**：`find entry -iname '*coverRule*' -o -iname '*album*' -o -iname 'albums.json'` → 0 命中（本地仓 `entry` 下未查到同名实体文件）。字面量 `coverRule.json` 只出现在备份清单：`BackupRepository.ets:403`（`…'themeConfig.json', 'coverRule.json', 'config.xml'`）与 `BackupRepository.ets:411`（`{ key: 'coverConfig', title: '封面配置', files: ['coverRule.json', 'config.xml'], … }`）；另 `AppCoverSettingsPage.ets:59` 的「封面规则」条目走 `onUnavailableAction('封面规则编辑尚未迁移')`（`:59`）。
- **相册**：`find` 0 命中；`ThemePackageRepository.ets:15` 注释提到 `manifest.json` 含 `coverAlbums`，`:21` 注释「封面图集在本地没有对应功能（`grep navIcon|coverAlbum` 全仓 0 命中），所以导出时」；`CoverSettingsRepository.ets:9` 注释「其余（网络封面、相册、规则引擎）不在本轮范围」；`AppCoverSettingsPage.ets:60` 的「默认封面」走 `onUnavailableAction('默认封面相册选择尚未迁移')`。
- **网络封面下载**：`grep -rln --include=*.ets -iE 'downloadCover|fetchCover|网络封面|coverDownload|request.*cover'` → 0 命中；`http|request|download|fetch` 与 `cover` 同行命中均为无关项（`AppGlyph.ets:1` 图标名、`DiscoverPage.ets:118` `focusControl.requestFocus`、`ReaderPage.ets:4860` / `ReaderCanvasSurface.ets:1046-1047/1095-1096` 的 `request.coverShadowEdgePx` 阅读器翻页阴影）。`coverUri` 的赋值点：`BookRepository.ets:607`（`next.coverUri = coverUri`）、`:1010`（`localBook.coverUri = BookRepository.resolveCoverUri(...)`）、`EpubRepository.ets:109`（`coverUri = \`file://${coverPath}\``，本地 EPUB 内嵌封面）、`EpubRepository.ets:115`（`coverUri = undefined`）、`BookRepository.ets:1227`（写库）。`Index.ets:6151-6166` `chooseBookCover()` 调 `BookRepository.chooseCustomCover(context, book)`（本地选图）、`:6168-6176` `restoreBookCover()` 调 `BookRepository.restoreEmbeddedCover(...)`（内嵌封面还原）；二者非网络下载。→ 本地**网络封面下载未查到**。

### 6.5 引用这 4 个 .ets 的全部 .ets 文件（`grep -rln`）

`grep -rln --include=*.ets <名> entry/src/main/ets`：

- **BookCover**（13 个文件）：`components\BookCard.ets`、`components\BookCover.ets`、`components\CoverTextLayout.ets`、`model\Book.ets`、`pages\BookInfoPage.ets`、`pages\BookshelfPage.ets`、`pages\CatalogPage.ets`、`pages\HomePage.ets`、`pages\Index.ets`、`pages\ProfileSubPages.ets`、`pages\ReaderPage.ets`、`pages\ReaderTextProcessingSheet.ets`、`pages\SearchPage.ets`。
  - 组件 import + `BookCover({...})` 调用点：`BookCard.ets:2/15`、`BookInfoPage.ets:6/212/353`、`BookshelfPage.ets:11/739`、`CatalogPage.ets:4/880`、`HomePage.ets:3/166/207`、`ProfileSubPages.ets:5/2964`、`ReaderPage.ets:20/6558`、`ReaderTextProcessingSheet.ets:3/155`、`SearchPage.ets:4/252`。
  - 仅注释/同名函数命中：`CoverTextLayout.ets:7`、`Book.ets:87/103`、`ProfileSubPages.ets:2963`（注释）；`Index.ets:6151`（`chooseBookCover()` 函数名）、`:6745-6746`（`onChooseCover`/`onRestoreCover` 回调名）；`ReaderPage.ets` 等无其他 `BookCover` 字面量。
- **CoverTextLayout**（2 个文件）：`components\BookCover.ets`（`:4` import、`:112` `buildCoverTextLayout` 调用、`:163` 注释）、`components\CoverTextLayout.ets`（自身）。
- **CoverSettingsRepository**（6 个文件）：`components\BookCover.ets:3`、`components\CoverTextLayout.ets:1`、`data\CoverSettingsRepository.ets`（自身）、`pages\AppCoverSettingsPage.ets:3-4/28`、`pages\BookshelfPage.ets:9`、`pages\Index.ets:44/703/5986`。
- **AppCoverSettingsPage**（2 个文件）：`pages\AppCoverSettingsPage.ets`（自身）、`pages\Index.ets:29/8142`。

### 6.6 「未查到」汇总（块 6）

1. 本地 `entry` 下 `coverRule.json` / `albums.json` / `*album*` 实体文件：未查到（`find` 0 命中）。
2. 本地网络封面下载函数（按 `downloadCover|fetchCover|网络封面|coverDownload|request.*cover` 检索）：未查到。
3. 本地设置页「只改 `@State` 不落盘」的条目：未查到（15 条中 0 条，见 6.3）。
4. `SELECTED_LIGHT_COVER_ALBUM_ID` / `SELECTED_DARK_COVER_ALBUM_ID` 对应的本地键：未查到（本地 `CoverSettingsRepository.ets` 只含 12 个文字绘制字段）。
