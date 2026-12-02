# 阅读域系列页 · 完整实现提示词

> 这份文件交给你执行。它覆盖**阅读域全部页面**：阅读主页、阅读设置、目录、书签/笔记/标记、划词菜单、阅读搜索、高亮规则、文本处理、朗读三页，以及这些页面背后的数据层。
> 界面与后端功能都在范围内。阶段 A 只出表不动代码；阶段 B 按批改代码。**两遍复查无新增之后停下等确认，确认之前不许改第一行代码。**

---

## 一、这份任务书是什么，不是什么

### 1.1 它是什么

把本地阅读域对齐到上游。对齐的基准是上游基础包 core 的行为与形态，不是 M3 规范本身，也不是「看起来还行」。

域内规模（实测，命令见 2.4）：

| 侧 | 范围 | 文件 | 行数 |
| --- | --- | --- | --- |
| 本地 | `entry/src/main/ets/pages/` 下 14 个阅读域文件 | 14 | 20,888 |
| 本地 | `entry/src/main/ets/reader/` 整个目录 | 11 | 5,874 |
| 上游 | 9 个阅读域目录（`feature/reader`、`ui/book/read`、`ui/book/readaloud`、`service/readaloud`、`help/readaloud`、`domain/model/readaloud`、`model/reader`、`domain/reader`、`ui/widget/components/reader`） | 305 | 85,555 |

体量差 3.2 倍。这个差不是「本地全缺」，而是本地把大量东西压进了 `ReaderPage.ets` 一个 9,968 行的文件（3 个 `@Component`、24 个 `@Builder`、101 个 `@State`、193 个 `@Prop`），而上游拆成 Contract / ViewModel / Controller 三件套（`ReadBookContract.kt` 2,083 行 / 401 个成员、`ReadBookViewModel.kt` 2,749 行、`ReadBookController.kt` 3,355 行）。

### 1.2 它不是

- **不是滚动专项**。滚动阅读有单独一份任务书 `tmp/scroll-impl-prompt.md`（655 行，覆盖翻页动画第 4 档「滚动」的手势互斥、位置进度、绘制缓存、无障碍、性能六批）。本任务书把滚动当作阅读主页面的一个分支，不重复它的 40 条属性表。接口见 2.6。
- **不是重构提案**。上游三件套的形态差距要记录、要进表，但「把 9,968 行拆成三个文件」不是本任务书的产出要求。形态差距记为差距、照实写，改不改由用户在看到表之后定。
- **不是取证**。「要不要做」在这一步已经不是问题——48 条在盘面上就是没做。你要查的是「本地现在到底什么状态、上游长什么样、差在哪一行」。
- **不含漫画**。上游 `ui/book/manga/` 是独立的一套（`MangaReaderScreen.kt` 2,411 行等），本地全仓无 Manga 模块（`grep -rln 'Manga' --include=*.ets` 的 6 个命中全是备份类别名与设置项字符串，不是实现）。漫画相关的两行（`docs/parity/READER-CONFIG.md:98`、`:99`）在阶段 A 里按「依赖缺失模块」记录，不在阶段 B 动手。

### 1.3 用语纪律

下面 13 个词，在你产出的任何文件里都不许出现：

`已接` `未接` `不适用` `要接` `不接` `应该` `建议` `可以补` `实现思路` `优先级` `工作量估计` `风险` `这是 bug`

唯一例外：**引用七表状态列的原值**时必须带引号并给 `文件:行号`，例如「`docs/parity/TXT-READER.md:181` 的状态列原值是 `未接`」。不引原值就不写这三个字。

写事实、写数字、写行号。不写评价。可以写「上游 `ReaderCanvasSurface.kt:663` 起有 6 行边界判断，本地 `applyReaderScrollDelta` 没有这一段」；不许写「这里体验不好，建议优化」。

### 1.4 可以改哪里，不许改哪里

可以改：

- `entry/src/main/ets/pages/` 下 14 个阅读域文件
- `entry/src/main/ets/reader/` 下 11 个文件
- `entry/src/main/ets/data/` 里阅读域相关的 Repository（`BookRepository.ets`、`ReadRecordRepository`、`ReaderHighlightRuleRepository` 等）——**只改阅读域用到的部分**，同一文件里别的域的方法不许顺手改
- `entry/src/main/ets/model/` 里阅读域模型
- `docs/VALIDATION.md` 追加、`docs/KNOWN-ISSUES.md` 标状态
- `tmp/` 下任意新建文件

不许改：

- 七表的状态列（`docs/parity/*.md`）。改状态列要走用户批准，阶段 B 里遇到「表写错了」只记录、不动表。
- 书架域（`pages/BookshelfPage.ets`）、书源域（`pages/BookSource*`）、主题外观域（`pages/Theme*`、`components/typography/`）、备份域（`pages/AppBackupSettingsPage.ets`、`viewmodel/BackupConfigViewModel.ets`）。**这四个域有别的会话在并行改**，碰了就是冲突。
- `entry/src/main/ets/entryability/EntryAbility.ets`、`entry/src/main/resources/base/profile/main_pages.json`（并发会话在用）。
- 任何 `docs/parity/` 下的表、`AGENTS.md`、`docs/PROJECT.md` 的口径段落。

---

## 二、起点

### 2.1 两仓基线

开工第一件事：把下面两条命令的**完整输出**原样抄进 `tmp/reader-domain-audit.md` 的开头。

```bash
cd <workspace>/legado-with-md3-harmonyos && git rev-parse --short HEAD && git status --short
cd <workspace>/legado-with-MD3 && git rev-parse --short HEAD && git status --short
```

开工时本地 HEAD 是 `91dad2c` 之后的提交（工作区有别的会话的未提交改动：`data/BackupRepository.ets`、`data/BookRepository.ets`、`data/PrivateAccessRepository.ets`、`data/RdbSchema.ets`、`entryability/EntryAbility.ets` 等）。**这些未提交改动不是你的**，收工时要保证它们原样还在。

上游 `<workspace>/legado-with-MD3` 只读，不许 git 写操作。

### 2.2 域界

域内 14 个页面文件（`entry/src/main/ets/pages/`）：

| 文件 | 行数 | @Component | @Builder | @State | @Prop |
| --- | --- | --- | --- | --- | --- |
| `ReaderPage.ets` | 9,968 | 3 | 24 | 101 | 193 |
| `ReaderSettingsPage.ets` | 4,649 | 19 | 19 | 45 | 213 |
| `LocalReaderPaginator.ets` | 1,250 | 0 | 0 | 0 | 1 |
| `ReaderHighlightRuleSheet.ets` | 997 | 1 | 6 | 42 | 4 |
| `ReadAloudPlayerPage.ets` | 773 | 5 | 11 | 13 | 28 |
| `ReaderSearchPage.ets` | 618 | 2 | 1 | 12 | 3 |
| `ReaderMarkingEditor.ets` | 567 | 1 | 2 | 9 | 3 |
| `ReadRecordOverviewPage.ets` | 523 | 5 | 1 | 2 | 15 |
| `ReaderTextProcessingSheet.ets` | 415 | 1 | 1 | 10 | 7 |
| `ReaderAloudSettingsPage.ets` | 350 | 5 | 0 | 7 | 13 |
| `ReadAloudConfigPanel.ets` | 310 | 5 | 1 | 9 | 7 |
| `ReadAloudEnginePage.ets` | 309 | 1 | 4 | 10 | 4 |
| `AppReadAloudSettingsPage.ets` | 92 | 2 | 0 | 1 | 2 |
| `ReaderBookmarkEditor.ets` | 67 | 1 | 0 | 2 | 2 |

域内 `entry/src/main/ets/reader/` 整个目录 11 个文件 / 5,874 行：`ReaderChapterPageCache.ets` 41、`ReaderCanvasStyleCodec.ets` 125、`ReaderBodyOnlyFilter.ets` 152、`ReaderPageIdentity.ets` 160、`ReaderSvgPath.ets` 212、`ReaderTextBackground.ets` 272、`ChineseLineBreaker.ets` 365、`ReaderPageCurl.ets` 390、`ReaderTextLayoutEngine.ets` 585、`ReaderCanvasSurface.ets` 3,572（合计 5,874，第 11 个是目录本身不是文件）。

域外（本任务书不动，但阶段 A 的表里要出现并标「域外」）：

- 书架 `BookshelfPage.ets`、书源 `BookSource*`、主题外观 `Theme*` + `components/typography/`、备份 `AppBackupSettingsPage.ets` + `BackupConfigViewModel.ets`
- 漫画（本地零实现）
- 字典（`dictRule` 与 `ZIP-BOOKMARK.md:219` 相关，但字典页本身不在阅读域）
- RSS、替换规则、标签分组

### 2.3 上游清单

九个目录，实测体量（`find <dir> -name '*.kt' | xargs wc -l`）：

| 目录 | 文件 | 行数 | 里面是什么 |
| --- | --- | --- | --- |
| `ui/book/read/` | 114 | 43,914 | 阅读页界面层：`ReadBookRouteScreen.kt` 1,181、`ReadBookScreen.kt` 944、`ReadBookMenuBar.kt` 1,044、`ReadBookMenuBarTitle.kt` 1,014、`ReadBookContract.kt` 2,083、`ReadBookViewModel.kt` 2,749、`ReadBookController.kt` 3,355、`TextActionSelectionMenu.kt` 725（划词菜单）、`ReadConfigUpdateDelegate.kt` 898、`ReadAiDelegate.kt` 1,431 |
| `ui/book/readaloud/` | 45 | 15,823 | 朗读：`player/ReadAloudPlayerScreen.kt` 773、`player/ReadAloudPlayerViewModel.kt` 335、`player/ReadAloudPlayerCoordinator.kt` 596、`ReadAloudPlayerMorphHost.kt` 306、`ReadAloudBarCapsule.kt` 448、`ReadAloudVoiceSheet.kt` 254、`ReadAloudTimerSheet.kt` 170 |
| `feature/reader/` | 68 | 12,918 | 画布与排版：`ReaderCanvasSurface.kt` 3,747（7 个 `@Composable`）、`core/layout/ReaderPaginator.kt` 1,172、`core/layout/ReaderChapterBlockMeasurer.kt` 771、`core/model/ReaderPage.kt` 445、`core/selection/ReaderSelection.kt` 273、`core/navigation/ReaderPageNavigator.kt` 284、`core/transition/ReaderPageTransition.kt` 232、`legacy/LegacyReaderChapterPaginator.kt` 406、`legacy/LegacyReaderStyleRangeMapper.kt` 428 |
| `help/readaloud/` | 53 | 10,558 | 朗读引擎与播放：`playback/ReadAloudBgmPlayer.kt` 308 等 |
| `service/readaloud/` | 2 | 594 | `ReadAloudOverlayWindow.kt` 315、`ReadAloudBookSession.kt` 279 |
| `domain/model/readaloud/` | 14 | 1,080 | `ReadAloudSpeechModels.kt` 235、`ReadAloudContentSplit.kt` 244 |
| `ui/widget/components/reader/` | 7 | 567 | 阅读用小组件 |
| `model/reader/` | 1 | 50 | — |
| `domain/reader/` | 1 | 51 | — |

上游阅读域的 UDF 规模（`ui/book/read/ReadBookContract.kt`）：401 个成员（`sealed` / `data class` / `object`），`sealed interface ReadBookIntent` 在 `:584`，`sealed interface ReadBookEffect` 在 `:1147`。

划词菜单上游真身 `ui/book/read/TextActionSelectionMenu.kt` 六个 composable：`TextActionSelectionMenu` `:86`（入口）、`MultiLineMenuView` `:311`（多行平铺形态）、`QuickMenuView` `:355` + `QuickMenuItem` `:421`（一排主项形态）、`MoreMenuView` `:469` + `MoreMenuItem` `:548`（「更多」浮层形态）。

### 2.4 本地清单

上面 2.2 的两张表是体量。这一节记体量怎么复算：

```bash
cd <workspace>/legado-with-md3-harmonyos/entry/src/main/ets/pages && wc -l Reader*.ets Read*.ets LocalReaderPaginator.ets
cd <workspace>/legado-with-md3-harmonyos/entry/src/main/ets/reader && wc -l *.ets
cd <workspace>/legado-with-md3-harmonyos/entry/src/main/ets/pages && grep -c '@State' ReaderPage.ets && grep -c '@Prop' ReaderPage.ets && grep -c '@Builder' ReaderPage.ets
```

`wc` 会对同名文件重复计数（`*Reader*` 与 `*Read*` 都匹配），去重后合计 20,888 行。**不要照抄本文数字，自己跑一遍，对不上就写「本文写 X，实测 Y」**。

### 2.5 盘面：602 行能力，48 条在盘面上是没做

在 `<workspace>/legado-with-md3-harmonyos` 跑 `python scripts/parity-rows.py`，全仓实测：

```text
合计 1226 行 = 已接 1116 / 未接 87 / 不适用 23 / 待定 0
```

阅读域占三张表：

| 表 | 能力行 | 状态分布 | 文件行数 |
| --- | --- | --- | --- |
| `docs/parity/TXT-READER.md` | 296 | 1116 里的 269 已接 / 15 未接 / 12 不适用 | 1,116 |
| `docs/parity/READER-CONFIG.md` | 189 | 179 已接 / 10 未接 | 889 |
| `docs/parity/ZIP-BOOKMARK.md` | 117 | 91 已接 / 23 未接 / 3 不适用 | 360 |

三表合计 **602 能力行 = 539 已接 / 48 未接 / 15 不适用**。48 条按区域分布（区域字母见 3.3）：

| 区域 | 未接条数 | 行号 |
| --- | --- | --- |
| B 画布与绘制 | 8 | `TXT-READER.md:181` `:237` `:244` `:527` `:528` `:530` `:531` `:594` |
| C 菜单栏与点击分区 | 1 | `TXT-READER.md:406` |
| D 目录与跳转 | 5 | `TXT-READER.md:343` `:346` `:352` `:353` `:480` |
| E 书签 / 笔记 / 标记 | 6 | `ZIP-BOOKMARK.md:100` `:123` `:146` `:152` `:153` `:194` |
| F 划词菜单 | 18 | `ZIP-BOOKMARK.md:111` `:127` `:216` `:219` `:222` `:223` `:225` `:226` `:236` `:237` `:238` `:239` `:251` `:258` `:259` `:260` `:261` + `TXT-READER.md:436` |
| G 阅读设置 | 8 | `READER-CONFIG.md:89` `:91` `:96` `:102` `:103` `:104` `:195` `:216` |
| 域外·漫画 | 2 | `READER-CONFIG.md:98` `:99` |

8+1+5+6+18+8+2 = **48**。对不上就是分错了，不许改数字凑。

### 2.6 已有材料与接口

**阅读记录页的对照表已经做完了**：`tmp/readrecord-uicheck/property-diff-readrecord.md`（332 行 / 51,026 B / 201 属性行：一致 86 / 真差距 78 / 轻微 37）。阶段 A **不重做这一页**，只做两件事：① 复核它有没有旧 4 列格式（模板 9.1 有迁移步骤）② 在域表的 H 区引用它的结论。

**滚动专项另有任务书**：`tmp/scroll-impl-prompt.md`（655 行，六批：手势互斥 / 位置进度 / 绘制缓存 / 周边无障碍 / 性能 / 记账；属性域 40 条只许增不许减）。接口约定：

- 该任务书的阶段 A 产出的表，**并入本任务书的 B 区**，不另立一套；
- 该任务书的批 1–批 6 与本任务书的批 2（阅读主页面）有重叠，以「先完成的那份为准、后一份在其结果上增量」处理，不许两份同时改 `ReaderPage.ets` 的同一段；
- 两份任务书的 `scrollOffset = 0` 归零路径清单是同一份（8 处：`:1142` `:1226` `:2074` `:2201` `:2374` `:2483` `:3139` `:6851`）。

**组件清单**：`docs/parity/COMPONENT-CATALOG-UI.md`（246 行）与 `docs/parity/COMPONENT-CATALOG-DATA.md`（116 行）里已经登记了本地组件与后端文件的等价物。出表前先查一遍，**别把同名不同物当成同一个**，也别把「清单里没有」当成「本地没有」。

**对照表模板**：`tmp/property-diff-template.md`（405 行）是六列表的纸面标准，第三节给表的六列、第四节给五档符号、第七节给双向完备性、第十节给八条常见错误。本任务书的表照它建。

### 2.7 这轮改动的边界面

下面五件事，本轮**不做**，但表里要出现并注明「已记，本轮不动」：

1. 把 `ReaderPage.ets` 重构成 Contract / ViewModel / Controller 三个文件。
2. 漫画模块（本地零基础）。
3. 云 TTS 七家 provider（另有任务书 `tmp/cloudtts-impl-prompt.md`，1,114 行）。
4. 朗读音频下载与离线合成（上游 `ui/book/read/sheet/ReaderAudioDownloadSheet.kt` 424 行）。
5. 阅读域以外任何文件的改动。

---

## 三、阶段 A：先出逐属性对照表，再动一行代码

### 3.1 为什么先出表

`ReaderPage.ets` 9,968 行、24 个 `@Builder`，任何一处改动都会牵动滚动、分页、朗读、划词四套共存的状态。不先把「上游有什么、本地有什么、差在哪一行」列成表，改出来的东西既不能验收，也不能复用给下一批。

表的作用不是记录已知问题，是**逼出未知问题**。所以你交的表如果只有我下面给的几条线索，这张表就没做成。

### 3.2 表的形状

六列，一行一个属性：

```text
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
```

- `#`：区域字母 + 序号（`B-12`、`F-03`）。同一行第二次出现时把轮次写进来（`R2-F-03`）。
- `属性`：一个可指认的东西——一个控件、一个开关、一个文案、一个行为、一个计算口径。不许写「基本一致」「大体相同」。
- `上游` / `本地`：`文件:行号` + **代码原文**（不是转述）。原文太长就截到能指认行为的那个 token，并注明截断。
- `形态`：只许填 `遗漏` / `自造` / `偏差` / `—` / `待确认`。
- `结论`：五档符号，见下。

五档符号（全仓统一，不许自创）：

| 符号 | 含义 | 使用门槛 |
| --- | --- | --- |
| `✓` | 一致 | 上游与本地行为与数值都对得上 |
| `⚠` | 真差距 | 有可指认的形态或行为差异 |
| `⚠*` | 轻微 | 数值或实现不同、可感知度低。判「看不出」必须同时给出**上游值与本地值两个数字**，只给一个不算 |
| `❓` | 待确认 | 需要设备或需要读另一处才能定 |
| `🚫` | 平台无此 API | **两个门槛同时满足**：① 形态必须是 `遗漏` ② 必须给出 SDK 声明文件的具体行号。给不出行号的一律降回 `⚠` |

形态与结论不许矛盾：`形态=—` 时结论只能是 `✓`；`形态=遗漏` 时结论不能是 `✓`；`🚫` 只配 `遗漏`。

`❓` 在收敛前必须清零——每条要么给出定论与依据行号，要么如实写「查不到，命令是……，搜了哪些根」。**不许留 `❓` 直接说收敛。**

### 3.3 区域字母与最小覆盖面

十一个区，每区给它本地落点、上游落点、盘面里的条数、以及**最少要出多少行表**。这些行数不是目标，是下限：只许多，不许少。

| 区 | 是什么 | 本地落点 | 上游落点 | 盘面条数 | 最少行数 |
| --- | --- | --- | --- | --- | --- |
| A | 阅读主页面骨架与状态 | `pages/ReaderPage.ets` 的 `ReaderPage` 结构（`:207` `@Component` / `:208` `export struct ReaderPage`）、`@State` 101 个、`@Prop` 193 个 | `ui/book/read/ReadBookRouteScreen.kt` 1,181、`ReadBookScreen.kt` 944、`ReadBookContract.kt` 2,083、`ReadBookViewModel.kt` 2,749、`ReadBookController.kt` 3,355 | 0 | 60 |
| B | 画布与绘制 | `reader/` 11 文件 + `pages/LocalReaderPaginator.ets` | `feature/reader/ReaderCanvasSurface.kt` 3,747（7 个 `@Composable`）、`core/layout/ReaderPaginator.kt` 1,172、`core/layout/ReaderChapterBlockMeasurer.kt` 771、`core/model/ReaderPage.kt` 445、`core/transition/ReaderPageTransition.kt` 232、`legacy/*` | 8 | 90 |
| C | 菜单栏与点击分区 | `ReaderPage.ets` 的 `@Builder` 组（24 个）、`ReaderBottomAction` `:9846`、`ReaderControlGlyph` `:9906` | `ui/book/read/ReadBookMenuBar.kt` 1,044、`ReadBookMenuBarTitle.kt` 1,014、`ReadBookMenuBar` 相关 sheet | 1 | 45 |
| D | 目录与跳转 | `ReaderPage.ets` 内目录分支 | `ui/book/read/` 的目录 sheet（自己 grep `Toc`） | 5 | 40 |
| E | 书签 / 笔记 / 标记 | `pages/ReaderBookmarkEditor.ets` 67、`pages/ReaderMarkingEditor.ets` 567、`ReaderPage.ets` 内标记绘制 | `ui/book/read/` 书签笔记相关 sheet（自己 grep `Bookmark` `Note` `Mark`） | 6 | 40 |
| F | 划词菜单 | `ReaderPage.ets` 内划词分支 + `pages/ReaderTextProcessingSheet.ets` 415 | `ui/book/read/TextActionSelectionMenu.kt` 725（6 个 composable：`:86` `:311` `:355` `:421` `:469` `:548`）、`feature/reader/core/selection/ReaderSelection.kt` 273 | 18 | 60 |
| G | 阅读设置页 | `pages/ReaderSettingsPage.ets` 4,649（19 个 `@Component`） | `ui/config/readConfig/`（自己 grep，含 `ReadConfigContract.kt`、`ReadConfigScreen.kt`、`ReadConfigViewModel.kt`） | 8 | 80 |
| H | 朗读三页 | `pages/ReadAloudPlayerPage.ets` 773、`ReaderAloudSettingsPage.ets` 350、`ReadAloudEnginePage.ets` 309、`ReadAloudConfigPanel.ets` 310、`AppReadAloudSettingsPage.ets` 92 | `ui/book/readaloud/` 45 文件 15,823（`player/ReadAloudPlayerScreen.kt` 773 等）、`service/readaloud/` 2、`help/readaloud/` 53、`domain/model/readaloud/` 14 | 0 | 60 |
| I | 阅读记录页 | `pages/ReadRecordOverviewPage.ets` 523 | 上游对应物见已有表 `tmp/readrecord-uicheck/property-diff-readrecord.md` | 0 | 只复核，不重做 |
| J | 搜索 / 高亮规则 / 文本处理 | `pages/ReaderSearchPage.ets` 618、`pages/ReaderHighlightRuleSheet.ets` 997（42 个 `@State`）、`pages/ReaderTextProcessingSheet.ets` 415 | `ui/` 下搜索与高亮相关（自己 grep） | 0 | 45 |
| K | 数据层与偏好键 | `data/` 阅读域相关（`BookRepository.ets` 阅读段、阅读记录、高亮规则、朗读配置）+ `reader/ReaderChapterPageCache.ets` | 上游 `data/repository/`（`ReadAloudSettingsRepository.kt` 237 等）、`model/` | 0 | 40 |

A + H + I + J + K 五个区在盘面上没有「未接」条目——**不代表没问题**。这五区恰恰是体量差最大的地方（上游 `ui/book/read/` 43,914 行 vs 本地阅读页 9,968 行），表里必须出现形态差距。

域外·漫画那 2 条（`docs/parity/READER-CONFIG.md:98`、`:99`）不属于这十一区，按 1.2 记为「依赖缺失模块」：**表里要出现，注明本轮不动**。所以十一区的盘面条数合计是 46（8+1+5+6+18+8），加上这 2 条才是 2.5 的 48。

### 3.4 双向完备性：两边清单怎么来

**只从本地看上游会漏掉「上游有、本地根本没有」的东西**，只从上游看本地会漏掉「本地自造」的东西。所以两边各拉一份清单，表里找不到落点就是漏项。

上游侧清单：

```bash
cd <workspace>/legado-with-MD3/app/src/main/java/io/legado/app
grep -rn '^@Composable' ui/book/read ui/book/readaloud feature/reader | wc -l
grep -rn 'Text(\|Icon(\|Switch(\|Tab(\|Slider(' ui/book/read/ReadBookScreen.kt ui/book/read/ReadBookMenuBar.kt | wc -l
grep -c '^    data class\|^    object ' ui/book/read/ReadBookContract.kt
```

本地侧清单：

```bash
cd <workspace>/legado-with-md3-harmonyos/entry/src/main/ets
grep -c '@Builder\|@Component' pages/ReaderPage.ets pages/ReaderSettingsPage.ets pages/ReadAloudPlayerPage.ets
grep -n 'Text(\|Button(\|Toggle(\|Slider(' pages/ReaderPage.ets | wc -l
grep -n 'on[A-Z][A-Za-z]*:' pages/ReaderPage.ets | wc -l
```

两份清单都要抄进审计文件的「扫描范围」段。表里每一条上游 `@Composable`、每一个本地 `@Builder` 都要能落到某一行；落不上的，单独列一节「未进表的元素」并说明为什么（唯一合法理由：它被合并进了某个合并行，且那一行的本地列逐个列出了被合并的元素名）。

**只扫一个文件不算扫描。** `pages/ReaderPage.ets` 一个文件吞掉了骨架、菜单、目录、划词、书签、标记六件事，只扫它会把「本地没有独立组件」误读成「本地没有这个功能」。

### 3.5 五条已知线索（第一轮就该有发现，交空表就是没查）

1. **同名组件各定义一份**：`ConfigGlassSwitch` 在 `pages/ReadAloudConfigPanel.ets:251` 与 `pages/ReaderAloudSettingsPage.ets:267` 各定义一次；`ConfigGlassRow` 在 `:279` 与 `:293` 各一次。四条声明，两套实现。上游是一份还是两份，要指到行号。
2. **两套行组件并存**：`pages/ReaderSettingsPage.ets` 里 18 个子组件中，`MenuSetting*` 一套 9 个（`:4150` `:4178` `:4221` `:4251` `:4279` `:4312` `:4324` `:4501` `:4538`）、`ReaderInfo*` 一套 5 个（`:4349` `:4384` `:4417` `:4445` `:4468`），两套做同一件事（一行设置）。哪一套是上游形状，要指到 `ui/config/readConfig/` 的具体行。
3. **`@Prop` 193 个 vs 上游 401 个契约成员**：`ReaderPage.ets` 用属性上抛状态，`ReadBookContract.kt` 是 Intent/Effect/State 三件套。这一条不是「谁对谁错」，是要在 A 区逐条记：哪些状态本地靠 `@Prop` 传、上游靠 Intent 改，同一个状态名两边能不能对上。
4. **F 区一口气 18 条**：48 条未接里 18 条压在划词菜单一个区。上游真身 `TextActionSelectionMenu.kt` 725 行 6 个 composable，本地菜单散在 `ReaderPage.ets` 里。F 区要先把本地菜单项清单逐项列出来（每项：`文件:行号` + 文案 + 点击后干什么），再对上游 14 个内置项。
5. **PDF 五条与压缩包一条**：`docs/parity/TXT-READER.md:527` `:528` `:530` `:531` 是 PDF 的四个切面（页图引用、按宽缩放、书名取文件名、加密直接失败），`:594` 是 `.rar` / `.7z`。这五条要合并报成两块，不许拆成五行各写一句「本地无」。

第 1、2 条是纯静态可核的，第 1 轮必须出结论。第 3、4、5 条要读代码 + 可能上设备。

### 3.6 收敛闸门：两轮无新增之后停下等确认

这是整份任务书的硬闸门。**阶段 B 一行代码都不许改，直到闸门过了、并且用户明确说「开始改」**。

#### 3.6.1 什么算一轮

一轮 = 用**一个主视角**把 3.3 的十一个区全部扫一遍，产出该轮的新发现。每轮必须换一个主视角，不许两轮用同一个。

四个视角：

| 视角 | 方向 | 能查出什么 |
| --- | --- | --- |
| A | 上游 → 本地 | 遗漏（上游有、本地没有） |
| B | 本地 → 上游 | 自造（本地有、上游没有）、偏差 |
| C | 键名层 | 偏好键、字段名、枚举值对不对得上（能备份能拨但没人读的键在这一层现形） |
| D | 行为层 | 点一下会发生什么：手势、跳转、动画、禁用态、失败回退 |

每轮：一个主视角 + 一个交叉视角。下一轮的主视角必须换。

#### 3.6.2 什么算「差距」（进 N 的东西）

拿上游当清单，逐项问「本地这一项在哪」。对不上就是差距。三种形态全进 N：

| 方向 | 形态 | 处置 | 进 N |
| --- | --- | --- | --- |
| 上游有、本地没有 | `遗漏` | 补齐 | 进 |
| 上游没有、本地有 | `自造` | 删掉（上游没有的本地也不要有） | 进 |
| 上下游都有但不一样 | `偏差` | 照上游改 | 进 |

**唯一两种不进 N**：

1. 上游不可感知的实现细节（类名、函数拆分、注释、数据结构、封装层数）。豁免必须写一句「上游这一处没有对应结构，证据是 `文件:行号`」——不写这句就是漏项。
2. 纯文档笔误，且不改变任何一行代码的方向。边界：如果笔误会让人做出相反改法（例如文档说「本地没有某弹层」而其实有，照它写就会重建一套），**进 N**。

其余四条硬条：

- **轻微不构成豁免**。圆角差 1vp、字号差 0.5fp、色值差 1–2 hex，仍然进 N，标 `⚠*`。
- **一多做不许抵一少做**。本地某处比上游多做了三件、另一处少做一件，这是两行，不许互相抵消。
- **平台做不到仍进 N**。给得出 SDK 声明文件的具体行号才写 `🚫`，给不出就是「能做但没做」。
- **`❓` 必须清零**。清不掉就如实写查不到 + 命令，然后这一条也算进 N（它是未定论项）。

#### 3.6.3 收敛判据

| 轮次 | 新发现数 | 判定 |
| --- | --- | --- |
| 第 1 轮 | 任何数（含 0） | 0 也不算收敛。第 1 轮 0 只说明没查（见 3.5 五条线索必出发现） |
| 第 2 轮 | > 0 | 继续 |
| 第 N-1 轮 | 0 | 还不能收，要等下一轮 |
| 第 N 轮 | 0，且 N-1 与 N **相邻**、**主视角不同** | **收敛**。停下，写报文，等确认 |

「相邻」= 中间没有插过别的轮次。「主视角不同」= 两轮的主视角不是同一个（交叉视角相同不算问题，主视角相同就不算）。

最少三轮（第 1 轮必有发现，第 2 轮还要有，第 3 轮 0 才配第 2 轮的 0 构成一对）。实际上大概率五六轮。

#### 3.6.4 五条不许当收敛理由

1. 「我扫的范围已经贴了」——贴了范围不等于扫完了范围，范围里的区都要有着落。
2. 「这些上一轮已经报过」——重复报同一件事不许改数字，但必须在新轮里写明「复现，仍成立，首见第 N 轮」。
3. 「时间紧」——不是理由，本任务书没有期限要求。
4. 「只扫了 `ReaderPage.ets`」——见 3.4 末尾。
5. 「把自造或偏差从表里划掉」——划掉不算减少，算漏报。

#### 3.6.5 收敛记账表

审计文件里必须有这张表，每轮一行：

```text
| 轮次 | 主视角 | 交叉视角 | 新发现 | 累计 |
| --- | --- | --- | --- | --- |
| R1 | A 上游→本地 | C 键名层 | 41 | 41 |
| R2 | B 本地→上游 | D 行为层 | 12 | 53 |
| R3 | C 键名层 | A 上游→本地 | 7 | 60 |
| R4 | D 行为层 | B 本地→上游 | 3 | 63 |
| R5 | A 上游→本地 | B 本地→上游 | 0 | 63 |
| R6 | B 本地→上游 | C 键名层 | 0 | 63 |
```

最后两行必须是相邻两轮、主视角不同、新发现都是 0。**这两行没有，不许开工。**（示例数字不是目标，第 1 轮 41 条是假设。）

### 3.7 产出：`tmp/reader-domain-audit.md`

一个文件，十一段：

1. 两仓基线（2.1 两条命令的完整输出）
2. 扫描范围（3.4 六条命令的输出 + 十一个区各自的文件清单）
3. 主表（六列，按区排，区内按 `#` 序）
4. 遗漏分表（从主表筛出来的 `形态=遗漏` 行，行数必须与主表筛出数一致）
5. 自造分表（同上，`形态=自造`）
6. 偏差分表（同上，`形态=偏差`）
7. 未进表的元素（3.4 末尾说明）
8. 统计块（见下）
9. 收敛记账表（3.6.5）
10. 笔记修正表（纯文档笔误、以及旧 4 列表要改的地方）
11. 停下报文（3.8）

统计块固定格式（用 `tmp/property-diff-template.md` 第九节的脚本算，不许用眼睛数）：

```text
rows=<主表行数> ok=<✓> warn=<⚠> warn*=<⚠*> qst=<❓> na=<🚫>
遗漏=<n> 自造=<n> 偏差=<n> 进N=<遗漏+自造+偏差>
```

### 3.8 停下时交的报文

闸门过了之后，**不要直接开工**。把下面这段填满，贴在对话里，等用户回话：

```text
阶段 A 完成，收敛闸门已过：第 <N-1> 轮（主视角 <X>）与第 <N> 轮（主视角 <Y>）相邻、主视角不同、新发现都是 0。

主表 <rows> 行：一致 <ok> / 真差距 <warn> / 轻微 <warn*> / 待确认 <qst> / 平台无此 API <na>
进 N <进N> 条 = 遗漏 <n1> + 自造 <n2> + 偏差 <n3>
分表行数核对：遗漏分表 <n1> 行、自造分表 <n2> 行、偏差分表 <n3> 行，与主表筛出数一致。

待确认 0 条（或有 <k> 条，逐条列出：查什么、命令是什么、为什么查不到）。
未进表的元素 <m> 条，逐条给合并理由。

产物：tmp/reader-domain-audit.md（<行数> 行 / <字节>）。

下面是阶段 B 的批序与每批预计触碰的文件，请确认后我再改第一行代码。
```

报文里不许出现「已开始改」「先改一版看看」。**没收到「开始改」三个字，阶段 B 不动。**

---

## 四、阶段 B：按批实现

**前置条件：3.8 的报文已经贴出，且用户明确说了「开始改」。**

九批。每批三段式：**要动的地方 → 要做的事 → 完成判据**。批序不许换：数据层在前，界面在后；同一条链上的改动不跨批。

每批开头的行号来自阶段 A 的主表。**表里没有落点的条目，先补一行再动代码**——不许凭记忆写行号，也不许「大概在这附近」。

### 4.1 批 1 数据层与偏好键

要动的地方：

```text
entry/src/main/ets/data/BookRepository.ets            阅读进度、章节、书签段
entry/src/main/ets/data/ReadRecordRepository.ets      阅读记录聚合
entry/src/main/ets/data/ReaderHighlightRuleRepository.ets  高亮规则
entry/src/main/ets/reader/ReaderChapterPageCache.ets  章节页缓存（41 行）
上游对照 data/repository/ReadAloudSettingsRepository.kt（237 行）
```

（文件名以实际存在为准，先把 `ls entry/src/main/ets/data/*.ets | grep -i 'read\|highlight\|aloud'` 的输出抄进审计。）

要做的事，按顺序：

1. **建偏好键台账**。阅读域每个偏好键一行，固定三数格式：

```text
键名：<原文>
写入点：<n> 处
读回给界面：<n> 处
业务消费：<n> 处
```

**「业务消费」的定义不许放宽**：某个分支、某个计算、某个 API 调用因为读了这个值而改变了行为。只赋给 `@State` / `@Prop` 然后显示出来，不算业务消费。

2. 台账建完，把「业务消费 = 0」的键单独列一节。这一节直接决定 G 区（阅读设置）哪些行是真缺口：一个键能备份、界面能拨，但全仓只有存与读回显示，它在功能上等于没接。

3. 键名层对上游（这是 C 视角的落地）：本地键名、上游键名、类型、默认值，四列对齐。名字不同的要标出来（同一个语义两个名字，或同一个名字两个语义，都要标）。

完成判据：① 台账覆盖 G 区 8 条里涉及数据层的每一条，一条不漏 ② 零业务消费键清单非空或明确写「0 个」并附 grep 命令 ③ 键名对齐表里每一行都给出两边的 `文件:行号` ④ 所有命令与原始输出都抄进了审计文件。

### 4.2 批 2 阅读主页面与菜单栏（A 区 + C 区）

要动的地方：

```text
entry/src/main/ets/pages/ReaderPage.ets
  :207  @Component / :208  export struct ReaderPage
  :9846 struct ReaderBottomAction
  :9906 struct ReaderControlGlyph
  24 个 @Builder、101 个 @State、193 个 @Prop（清单用 grep -n '@Builder' 与 grep -n '@Prop' 拉）
上游 ui/book/read/ReadBookMenuBar.kt（1,044）、ReadBookMenuBarTitle.kt（1,014）、ReadBookScreen.kt（944）
```

要做的事，按顺序：

1. **点击分区**（`docs/parity/TXT-READER.md:406` 的 14/15 种动作）：先把本地点击分区的实现找出来（`grep -n 'clickArea\|ClickArea\|tapZone\|TapZone\|hitArea' pages/ReaderPage.ets`），再逐项对上游的 14 种动作清单，缺哪几种、多哪几种，每条给行号。
2. **菜单栏形态**：上游顶栏标题（`ReadBookMenuBarTitle.kt` 1,014 行）与底栏（`ReadBookMenuBar.kt` 1,044 行）的可见项、禁用态、动画，对本地 `@Builder` 组。逐项进表，差的照上游改。
3. **`@Prop` 193 个只记录不改结构**：A 区表里逐条记「这个状态本地靠 `@Prop` 传，上游靠 Intent 改」，但**批 2 不许拆文件、不许把 `@Prop` 改成别的状态模型**。形态差距记在表里就够了。
4. 批 2 与滚动专项任务书的批 1（手势互斥）有重叠：滚动的手势那段以滚动任务书为准，批 2 只碰菜单栏与点击分区。

完成判据：① 点击分区逐项对照表（本地 N 种 / 上游 14 种 / 缺 N 种 / 多 N 种）每条带行号 ② 菜单栏每一项都在表里有着落 ③ 有设备截图证明改后的菜单栏与上游同态 ④ 批 2 结束时 `git diff --stat` 只含 `ReaderPage.ets` 与它引用的组件文件。

### 4.3 批 3 目录与跳转（D 区 5 条）

要动的地方：

```text
entry/src/main/ets/pages/ReaderPage.ets     目录分支（先 grep -n 'toc\|Toc\|目录\|chapterList' 定位）
上游 ui/book/read/ 下目录 sheet（自己 grep -rn 'Toc' ui/book/read/）
```

要做的事，按顺序：

1. **章节右侧状态图标**（`TXT-READER.md:343`）：上游七种状态（字数卡 / 定位 / 下载中 / 成功 / 失败 / 本地空占位），切换用 fade 200ms + scale 0.8。本地有几种、缺几种，逐个给行号。
2. **目录多选的三个动作**（`:346`）：下载选中 / 删除角色分配 / 删除朗读音频。三条各自独立核，不许写成「多选没做」。
3. **反序在数据源层一次反转**（`:352`）：上游是 `reverseTocHierarchy`，要求保父在子前。本地是渲染时倒序还是数据层反转，要在表里写清。**这一条的关键是「一次」**——渲染层再倒一次会把顺序翻回去。
4. **目录多选批量「从最后起选」**（`:353`）：上游 `selectFromLast` 的语义是把最后一个已选项之后的所有项加进选择。本地有无等价物，逐字核。
5. **目录跳转加载态**（`:480`）：跳转期间的界面状态。

完成判据：① 五条各有一行表记录，形态与结论都填了 ② 每条改前改后各一张设备截图（目录态）③ 多选三个动作各有一段操作序列 + 结果 ④ 反序那条要交出「反转发生在哪一层」的行号，不能只说「已处理」。

### 4.4 批 4 书签 / 笔记 / 标记（E 区 6 条）

要动的地方：

```text
entry/src/main/ets/pages/ReaderBookmarkEditor.ets   （67 行）
entry/src/main/ets/pages/ReaderMarkingEditor.ets     （567 行）
entry/src/main/ets/pages/ReaderPage.ets              标记绘制段（:8475-:8477 是书签角标，标记线另找）
上游 ui/book/read/ 下书签笔记 sheet（grep -rn 'Bookmark\|Note\|Mark' ui/book/read/）
```

要做的事，按顺序：

1. **书签无障碍播报**（`ZIP-BOOKMARK.md:100`）：上游给书签加了什么语义描述，本地 `BookmarkBadgeRibbon()`（`ReaderPage.ets:3594`）有没有。
2. **标记渲染前校验锚点文本**（`:123`）：这是一条**渲染期行为**。要找的不是「标记能不能画」，而是「画线之前有没有比对『原文还在不在』」。上游在哪个函数里做这个比对，本地有没有对应段。
3. **信息页四行**（`:146`）：作者 / 书源 / 备注 / 简介。四行逐行对，不要合并成「信息页没做」。
4. **书签 / 笔记多选与批量**（`:152`）与**反序**（`:153`）：两条分开核。反序与 4.3 第 3 条是同一类问题（数据层一次反转），可以共用结论但要各占一行。
5. **AI 工具检索书签**（`:194`）：这一条依赖 AI 工具链。先核本地有没有 AI 工具调用面（`grep -rn 'AiTool\|AiRepository' --include=*.ets`），有就照上游接，没有就如实记录依赖，**不许为了「闭环」临时造一个 AI 调用**。

完成判据：① 六条各一行表记录 ② 标记锚点校验那条要交出「校验在哪个函数、第几行」，只交结论不算 ③ 信息页四行各有一张截图或一段可复述的文案原文 ④ AI 那条若判定为依赖，写出依赖的具体文件与行号。

---

### 4.5 批 5 划词菜单（F 区 18 条，最大一批）

要动的地方：

```text
entry/src/main/ets/pages/ReaderPage.ets                  划词分支（先 grep -n 'selectionMenu' 定位）
entry/src/main/ets/pages/ReaderTextProcessingSheet.ets   415 行
上游 ui/book/read/TextActionSelectionMenu.kt             725 行，6 个 composable：
  :86  TextActionSelectionMenu（入口）
  :311 MultiLineMenuView（多行平铺形态）
  :355 QuickMenuView + :421 QuickMenuItem（一排主项形态）
  :469 MoreMenuView  + :548 MoreMenuItem（「更多」浮层形态）
上游 feature/reader/core/selection/ReaderSelection.kt    273 行
```

**先读这一条，否则会做重复工作**：盘面里 `ZIP-BOOKMARK.md:111` 是「其余 8 项」的**汇总行**（分享 / 浏览器 / 朗读 / 词典 / 正文编辑 / AI 清洗 / AI 改写 / 插入 BGM），而 `:216`–`:226` 是其中 5 项（朗读 / 词典 / AI 清洗 / AI 改写 / 插入 BGM 段前 / 段后）的**明细行**。所以菜单项本体实际只有 9 件独立工作：

- 只在汇总行里出现的 3 项：分享 / 浏览器 / 正文编辑
- 有明细行的 6 项：朗读（`:216`）/ 词典（`:219`）/ AI 清洗（`:222`）/ AI 改写（`:223`）/ 插入 BGM 段前（`:225`）/ 段后（`:226`）

这 18 条不许当 18 件独立工作，也不许把 111 当 8 件、把 216 到 226 当 6 件（那是 14 件，重复了 5 件）。

要做的事，分四组：

**组 A：菜单项本体（9 件）**

1. 先把本地菜单项清单逐项列出来：每项 `文件:行号` + 界面文案原文 + 点击后实际执行什么（四态之一：真实动作 / 走 `onUnavailableAction` / 空函数 / 根本没定义 `onSelect`）。
2. 再对上游 14 个内置项。缺的逐项补，补的时候照上游的图标与文案，不许自己起名。
3. 有明细行的 6 项里，**AI 清洗 / AI 改写 / 插入 BGM** 三条若本地没有 AI 与 BGM 的基础设施，按依赖记录（写出缺哪个模块、哪个文件），不许临时造。

**组 B：菜单形态（`:236` `:237` `:238` `:239`）**

4. **`:236` 默认形态**：一排主项 + 「更多」浮层。对应 `QuickMenuView` `:355` + `MoreMenuView` `:469`。
5. **`:237` 展开形态**：多行平铺。对应 `MultiLineMenuView` `:311`。这两条是同一套菜单的两种形态，不是一个菜单的两种样式，它们共用同一份配置与同一组菜单项。
6. **`:238` 由 `expandTextMenu` 切换**：找到上游这个开关的读取点与消费点，本地有无同名或等价物。
7. **`:239` 显示 / 隐藏菜单图标开关**：这一条独立于形态切换，是另一件事（图标显不显示，不是菜单展开成几行）。

**组 C：配置持久化（`:251` `:258` `:259` `:260` `:261`）**

8. **`:259` 配置项结构 `{id, enabled, showState}`** 是数据契约，先定它：三个字段的类型与取值域，上游原文要抄。
9. **`:258` 菜单配置落盘** 与 **`:261` 两个开关的偏好键**：给出上游键名原文、类型、默认值。这两条很可能同时成立（键能读能写，但渲染不读），要分开验。
10. **`:260` 按配置顺序重排菜单**：落盘顺序与渲染顺序是不是同一份，中间有没有再排序。
11. **`:251` 保存按钮**：上游配置页的保存是显式按钮还是关闭即存。这一条决定第 8 到 10 条的实现方式，必须先定。

**组 D：选区范围（`TXT-READER.md:436`）**

12. 上游 `ReaderSelection.kt` 滚动模式 `last = 2`（可选到 current + next + nextPlus）。本地 `selectionStart|selectionEnd|selectedText|TextSelection` 命中 40 处，但 `isSelecting|selectionActive` 全仓 0 命中——本地选区用的是别的名字，先定位再改。

完成判据：① 本地菜单项四态清单完整（一项不落，含「没定义 onSelect」的那种）② 组 A 的 9 件各有处置结论 ③ 组 B 的两种形态各有一张设备截图，且能证明同一份配置驱动两种形态 ④ 组 C 的 `{id,enabled,showState}` 三字段给出上游原文与本地对应物，两个开关的键名带类型与默认值 ⑤ 组 D 选区那条给出 `last = 2` 的等价物行号或如实写「本地选区入口未定位，命令是……」。

**这一批改完，划词菜单在设备上要能：默认一排 + 更多浮层、切到多行平铺、图标显示开关生效、重开后顺序不变。** 四件事各一段操作序列。

### 4.6 批 6 阅读设置页（G 区 8 条）

要动的地方：

```text
entry/src/main/ets/pages/ReaderSettingsPage.ets   4,649 行 / 19 个 @Component
  两套行组件并存（见 3.5 第 2 条）：
  MenuSettingIconStyle :4150 / MenuSettingSlider :4178 / MenuSettingChoice :4221
  MenuSettingSwitch :4251 / MenuSettingPalette :4279 / MenuSettingSection :4312
  MenuSettingSegments :4324 / MenuSettingColor :4501 / MenuSettingOption :4538
  ReaderInfoSettingRow :4349 / ReaderInfoColorRow :4384 / ReaderInfoSwitchRow :4417
  ReaderInfoOptionRow :4445 / ReaderInfoSliderRow :4468
上游 ui/config/readConfig/（先 ls 一遍，含 ReadConfigContract.kt / Screen / ViewModel）
```

要做的事，按顺序：

1. **两套行组件要收成一套**：`MenuSetting*` 9 个与 `ReaderInfo*` 5 个做的是同一件事。先判上游是几个组件，再决定留哪一套、删哪一套。**删之前逐个确认零引用**（`grep -rn 'MenuSettingSlider(' --include=*.ets`），零引用才许删。
2. **8 条逐条**：`优化正文渲染`（`READER-CONFIG.md:89`）、`朗读悬浮窗分离提醒`（`:91`）、`使用新版目录`（`:96`）、`主题网格列数`（`:102`）、`向后预下载章节数`（`:103`）、`向前预下载章节数`（`:104`）、`字体文件夹`（`:195`）、`朗读时允许音量键翻页`（`:216`）。
3. **`:102` `:103` `:104`** 三条是数字型偏好：照批 1 的台账核「业务消费」。票面有键但预下载没真的预下载，属于函数没接消费，不是键没存。
4. **`:195` 字体文件夹**：核 `ReaderFontRepository` 有没有用 `DocumentViewPicker` 选目录。
5. **`:89` `:96`** 是开关型：开关拨了之后渲染或目录真的变了没有，要设备取证。

完成判据：① 两套行组件的取舍有结论 + 删掉的组件零引用证据 ② 8 条各一行表记录 + 形态 + 结论 ③ 三条数字型偏好各给出「写入点 / 读回给界面 / 业务消费」三个数 ④ 字体文件夹那条给出 `DocumentViewPicker` 命中或 0 命中的 grep 输出 ⑤ 两个开关型各有一张拨前拨后截图。

### 4.7 批 7 朗读（H 区，体量差最大）

要动的地方：

```text
entry/src/main/ets/pages/ReadAloudPlayerPage.ets      773 行 / 5 个 @Component
  TextCard :481 / PlayerIconBtn :635 / PlayerTextBtn :720 / PlayerSheet :735
entry/src/main/ets/pages/ReaderAloudSettingsPage.ets  350 行 / 5 个 @Component
  AloudTonalIcon :240 / ConfigGlassSwitch :267 / ConfigGlassRow :293 / AloudActionButton :318
entry/src/main/ets/pages/ReadAloudEnginePage.ets      309 行 / 1 个 @Component
entry/src/main/ets/pages/ReadAloudConfigPanel.ets     310 行 / 5 个 @Component
  ConfigSectionTitle :224 / ConfigNote :238 / ConfigGlassSwitch :251 / ConfigGlassRow :279
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets 92 行 / 2 个 @Component
上游 ui/book/readaloud/ 45 文件 15,823 行 / service/readaloud/ 2 文件 594 行
上游 help/readaloud/ 53 文件 10,558 行
```

本地朗读五文件合计 **1,834 行**，上游朗读三目录合计 **26,975 行**。这是全域里比例差最大的一块，也是表里要出最多行的一块。

要做的事，按顺序：

1. **先清重复组件**：`ConfigGlassSwitch` 在 `ReadAloudConfigPanel.ets:251` 与 `ReaderAloudSettingsPage.ets:267` 各定义一份；`ConfigGlassRow` 在 `:279` 与 `:293` 各一份。四条声明收成两条，收之前逐个查引用。
2. **播放器页逐项对上游** `ui/book/readaloud/player/ReadAloudPlayerScreen.kt`（773 行）与 `ReadAloudPlayerViewModel.kt`（335 行）：可见控件、播放态、进度、章节跳转、计时器（`ReadAloudTimerSheet.kt` 170 行）、音色选择（`ReadAloudVoiceSheet.kt` 254 行）。
3. **朗读设置与引擎页**对 `help/readaloud/` 53 文件：引擎列表、音色、语速、试听、失败回退。
4. **悬浮窗**（上游 `service/readaloud/ReadAloudOverlayWindow.kt` 315 行）：本地有无对应物，没有就记依赖。
5. **云 TTS 七家 provider 不在本批**（另有任务书 `tmp/cloudtts-impl-prompt.md`），本批只碰本地已有的合成路径。

完成判据：① 两个重复组件收成一个，引用点全部改完且零残留（grep 输出为证）② 播放器页每一项上游可见控件在表里有着落 ③ 朗读设置与引擎页各一张截图 ④ 悬浮窗那条给出「本地有 / 无」的定论与依据 ⑤ 本地五文件改完后行数变化写进记账。

### 4.8 批 8 画布剩余与 J 区

要动的地方：

```text
entry/src/main/ets/reader/ReaderCanvasSurface.ets     3,572 行
entry/src/main/ets/reader/ReaderPageCurl.ets          390 行（折页）
entry/src/main/ets/reader/ReaderTextLayoutEngine.ets  585 行
entry/src/main/ets/pages/ReaderSearchPage.ets         618 行
entry/src/main/ets/pages/ReaderHighlightRuleSheet.ets 997 行 / 42 个 @State
entry/src/main/ets/pages/ReaderTextProcessingSheet.ets 415 行
上游 feature/reader/ReaderCanvasSurface.kt            3,747 行 / 7 个 @Composable
```

要做的事，按顺序：

1. **折页角点选择**（`TXT-READER.md:181`）：上游按触点落在上半/下半页决定从哪个角卷起。本地 `ReaderPageCurl.ets`（390 行）有折页但缺角点选择，先定位卷起角的计算点。
2. **正文三槽常驻**（`:237`）：换章只平移槽位、不重读正文。这条与滚动任务书的批 3 重叠，以先完成的那份为准。
3. **章末页额外留 20dp**（`:244`）：只加在最后一页、不向内容区高度收口、且延迟一页流出。三个约束缺一不可。
4. **PDF 四条合并报**（`:527` `:528` `:530` `:531`）：页图引用 / 按宽缩放 / 书名取文件名 / 加密直接失败。这四条是 PDF 导入链的四个切面，一次改一起验。
5. **`.rar` / `.7z`**（`:594`）：先在 SDK 声明目录搜格式常量（`@ohos.zlib.d.ts` 里的格式枚举），再核本地 `data/ArchiveImporter.ets` 支持哪些后缀。搜不到就写「搜不到，命令是……」，不写「平台没有」。
6. **J 区三页**：阅读搜索（`ReaderSearchPage.ets` 618 行）、高亮规则（997 行 42 个 `@State`）、文本处理（415 行）各对一次上游，按表里 J 区的行执行。

完成判据：① 折页角点有设备录屏或连拍证明四个角都能起卷 ② 三槽常驻有「换章期间正文有没有重读」的证据（日志或计数器）③ 章末 20dp 有三个约束各自的截图 ④ PDF 四条各一段导入序列与结果 ⑤ `.rar`/`.7z` 那段先贴 SDK 搜索结果再贴本地实现现状 ⑥ J 区三页各一行区域小结。

### 4.9 批 9 记账

要动的地方：

```text
docs/VALIDATION.md                 末尾追加一节
docs/KNOWN-ISSUES.md               阅读域相关条目标状态
```

要做的事，按顺序：

1. `docs/VALIDATION.md` 追加一节：每批的验证命令、原始输出、设备取证路径。
2. `docs/KNOWN-ISSUES.md` 里阅读域已修条目标状态，**不许删原句**，另起一行写清哪次提交修掉、验收数字是什么。
3. 记账里有一张「改前 → 改后」数字对照表，每行一个可测量的量（行数、组件数、`@Prop` 数、`@State` 数、设备帧率、跳转误差）。

完成判据：① `docs/VALIDATION.md` 新节里每条改动都有命令、原始输出、取证路径 ② `docs/KNOWN-ISSUES.md` 原句未删、另起一行标了状态 ③ 改前 → 改后对照表每行都填满 ④ 两仓 `git status --short` 收工输出与开工一致，除你自己改的文件。

---

## 五、验收与取证

### 5.1 构建与安装

构建命令（唯一可行路径，先 export 两个环境变量）：

```bash
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
cd /n/HarmonyProjects/legado-with-md3-harmonyos
node C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js \
  --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

**hvigor 构建在 workspace-write 沙箱下会报 `spawn EPERM`，必须用 `danger-full-access` 跑一次；`hdc` 全部命令（`list targets` / `install -r` / `shell uitest dumpLayout` / `snapshot_display`）在 workspace-write 下可直接跑，不需要额外授权。** 这条是实测结论，别把「构建要授权」推广成「设备操作也要授权」。

强制重编唯一可靠做法：删三个目录，`--rebuild` 与只删 `default@CompileArkTS` 仍会报 UP-TO-DATE。

```bash
rm -rf entry/build/default/intermediates/loader_out entry/build/default/intermediates/loader entry/build/default/cache
```

### 5.2 每条改动三件套

每改一条，交三件东西，少一件不算完成：

1. **改了什么**：`文件:行号` 前后对照，含删掉的行。
2. **怎么验的**：命令 + 原始输出（不截断、不概括、不改写字）。
3. **设备上的证据**：截图路径或录屏路径，**每条改动一张**。

### 5.3 差异像素不足 1% 立即失败

抄上游 `docs/dev/track-c3-reader-parity-baseline.md:2` 的纪律：改完之后连拍两帧、算差异像素比例。**低于 1% 就判这次操作失败**，不是判「没差异」。

这条的用意是：像素几乎没变，说明你要么没点对地方，要么改动没生效。判失败然后重做，比记一句「没拿到证据」强。

```bash
hdc shell snapshot_display -f /data/local/tmp/a.jpeg
hdc shell snapshot_display -f /data/local/tmp/b.jpeg
python scripts/shot-diff.py /data/local/tmp/a.jpeg /data/local/tmp/b.jpeg
```

---

## 六、硬约束

1. **阶段 A 的 3.8 报文没贴、用户没说「开始改」，一行代码不许动。** 这是本次任务最容易犯的错——表出完了手就痒。
2. 每条断言必须带 `文件:行号`。写「本地没有 X」必须附 0 命中命令与搜索根。
3. 13 个禁词不许出现在结论里（见 1.3）。引用上游或盘面原文时，原文照抄并带引号带行号。
4. 两个仓库只读：不许 `git add` / `commit` / `reset` / `checkout` / `push`。
5. 唯一可写的是你正在改的那几个文件，加上 `tmp/reader-domain-audit.md`。
6. 数字自复算。凡引用本任务书给的数字，复算后写「本文写 X，实测 Y」；不一致时以实测为准并记下差异。
7. 查不到就写「未查到」+ 你跑的命令。不许写「应该没有」「大概不存在」「预计 0 处」。
8. 不许抄 `docs/parity/UNMIGRATED-TRIAGE.md` 的行号当证据。该文件 `:541` 自认 J14 + L55 共 69 条代码引用未逐条复核。
9. 不许把估算写成实测。区分方法：这个数字是跑命令得来的，还是根据别处推出来的。

---

## 七、完成态

- [ ] 阶段 A 的 `tmp/reader-domain-audit.md` 已存在，含十一段
- [ ] 3.6 收敛闸门已过：最后两行**相邻**、**主视角不同**、新发现**都是 0**
- [ ] 遗漏项 / 自造项 / 偏差项 三张附表都在
- [ ] 笔记修正表（不进 N 的纯文档笔误）在
- [ ] 双向完备性已验：上游侧与本地侧的候选清单都在表里有落点或合法合并
- [ ] 3.8 报文已贴，用户已明确说「开始改」
- [ ] 九批各自的完成判据逐条满足（4.1–4.9 每批末尾，共 41 条：4+4+4+4+5+5+5+6+4）
- [ ] 每条改动三件套齐全（5.2）
- [ ] 像素差异 < 1% 的帧都已判失败并重做，没有一条记成「没拿到证据」
- [ ] `docs/VALIDATION.md` 与 `docs/KNOWN-ISSUES.md` 已记（批 9）
- [ ] 13 禁词自跑 grep：除禁词清单本体、七表状态列原值（必须带引号带行号）、以及「不许写『应该没有』」这类反例外，0 命中，输出贴在记账里
- [ ] 两仓 `git status --short` 收工输出与开工一致（除你自己改的文件）
- [ ] 产出 UTF-8 无 BOM、纯 LF

---

## 八、如果卡住

| 卡在哪 | 怎么办 |
|---|---|
| 上游某能力找不到对应实现 | 写「上游未查到」+ 你搜的命令与目录，不要跳到「本地不用做」 |
| 本地某处 0 命中但上游有 | 换至少三个同义关键词再判，仍 0 才写「未查到」。历史教训：`saveBookOrder` 在 `data/BookRepository.ets:1794`，只在 `pages/` 里 grep 会得 0 |
| 平台做不到 | 必须给 SDK 声明文件的具体行号，给不出一律当作「能做但没做」 |
| 两批改动范围重叠 | 看 3.5 与 4.8 的说明，以先完成的那份为准，另一份在记账里标「已由 X 覆盖」 |
| 设备连不上 | 先 `hdc list targets`，贴输出。**不要因为连不上就跳过设备取证写「架构上应该没问题」** |
| 收敛第 1 轮就是 0 | 不算数。3.6.2 的两条已知错项必出发现，第 1 轮 0 意味着你扫的范围不对 |

---

**别人看的是你写下的行号，不是你的判断。**
