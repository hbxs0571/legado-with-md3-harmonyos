# bookshelfLayout（书架布局）对照表

盘点日期 2026-11-05（r327）｜上游基线 `legado-with-MD3` @ `bba5c64`（2026-10-26）｜本地基线 `legado-with-md3-harmonyos` @ `c17a6d3`

## 本表覆盖什么、不覆盖什么

**覆盖**：`bookshelfLayout` 这一个 zip 类别在四个层面上的全部上游构成与本地落点——A 设置面板（`BookshelfConfigSheet.kt` 742 行的每一个可视条目）、B 卡片渲染（`BookItem.kt` 1090 行里由 settings 字段驱动的每一个可视元素）、C 布局矩阵（竖/横 × 书架/文件夹 × 网格/列表 的组合取值）、D 排序与筛选、E 书架主屏的页签栏 / 快速滚动条 / 批量更新 / 空态 / 加载态、F 字段全集与备份链路。

**不覆盖**：搜索框与搜索页（`BookController`、搜索界面）、书籍详情页、书籍管理页（`ui/book/manage/`）、主题配置页（`ThemeConfig.kt`）、RSS 排序页（`ui/rss/article/RssSort*`）——这四处只在与本类别的字段同名字段相交时被本表引用，它们的界面构成归各自类别的表。**卡片渲染与公共管线不属于任何 config.xml 类别，按盘点规约单独立块**，即本表 B 块。

## 「ZIP 类别」列怎么读

判据是「这一行要改代码时会动到哪个类别」，不是「数据落在哪里」。四档取值：

- `bookshelfLayout`：该键在上游 `help/storage/BackupConfig.kt:319-359` 的 `bookshelfPrefKeys`（39 键）内，受「书架布局」这个备份类别开关控制。
- `bookshelfLayout / themeConfig`：该键同时被主题包读写（`data/repository/ThemePackageSettingsRepository.kt`、`domain/model/settings/ThemeExportData.kt`），跨两类，标全。
- `—`：该键**不在** 39 键内，走 `help/storage/BackupConfig.kt:413 keyIsNotIgnore()` 的 `else -> true`——会进备份，但不受任何忽略开关控制。`—` 与 `不备份` 不是一回事。
- `不备份`：本表无此类行。

## 与 BOOKSHELF.md A1/A2 的边界（J3 结论：两边都写并注明，以后以本表为准）

`docs/parity/BOOKSHELF.md` 是**按界面**的全量盘点（A1 书架主屏与卡片 78 行、A2 书架设置面板 47 行），本表是**按类别**的深度盘点。两处关系定死如下：

1. **BOOKSHELF.md A1/A2 保留**，因为删掉对应行会让那两个块不再是「这个界面的完整构成」，违反[盘点规约](../PARITY-RULES.md)第四节第 4 条。本表不重复 A1 的**页面骨架行**（搜索框、更多菜单、返回手势、分页滚动容器本身），A1 也不重复本表的**字段级结论**。
2. **凡 bookshelfLayout 字段驱动的行，状态与验收以本表为准**。A1 里由本表接管的行：`BOOKSHELF.md:110`（紧凑模式副标题）、`:115`（书封阴影）、`:116`（网格封面宽度）、`:117`（列表封面宽度）、`:122`（来源标签）、`:123`（自定义标签行）、`:125`（列表模式简介）、`:126`（简介排版）、`:128`（最新章节）、`:129`（字数统计）、`:131`（书名居中）、`:132`（书名最大行数）、`:133`（书名小字号）、`:134`（列表分割线）、`:135`（列表卡片背景色）、`:136`（列表封面垂直居中）、`:137`（紧凑模式）、`:138`（拖拽重排）、`:139`（快速滚动条）、`:155`（横竖屏分别布局）；A2 里由本表接管的行：`BOOKSHELF.md:178`–`:181`、`:188`、`:190`、`:199`、`:210`、`:211`（九条已接）及其余全部未接行的**状态**。这些行以后不再单独改状态。
3. **A2 仍然算数的部分**：面板控件的**文案与选项数组**（`R.string` 名、`values-zh-rCN` 行号、`entryValues`）以 A2 为准；字段的**接线与落盘**以本表 A 块为准。改文案看 A2，改字段看本表。
4. **本表修正 A2 的三处旧结论**（取证材料标为 r277-r280 迁移前遗留）：
   - `BOOKSHELF.md:191`「紧凑标题字体 本地固定 13fp」与 `:192`「标题居中 本地固定左对齐」与 `:193`「网格封面宽度 本地固定尺寸」——三条均已被本地实现推翻：`entry/src/main/ets/pages/BookshelfPage.ets:468-470` 按 `bookshelfTitleSmallFont` 在 11/13 间取字号、`:753` 按 `bookshelfTitleCenter` 取 `TextAlign.Center/Start`、`:460-465` 按 `bookshelfGridCoverWidth` 夹取封面宽度。本表 B 块对应三行改判 `已接`。
   - `BOOKSHELF.md:163`「本地 `pages/BookshelfPage.ets:503-556`（9 项）、`model/BookshelfLayout.ets`（9 字段）」是旧数字：实为面板 `:573-637`、**12 个逻辑条目**（14 处调用）、**13 字段**（`entry/src/main/ets/model/BookshelfLayout.ets:7-34`）。
   - `BOOKSHELF.md:221` 把「书架更新线程数」的 ZIP 类别写成 `threadCount`：上游 `bookshelfRefreshingLimit` 在 `help/storage/BackupConfig.kt:351` 属 `bookshelfPrefKeys`，类别应为 `bookshelfLayout`。本表 A 块该行已按 39 键标。

## 盘面

| 块 | 条数 | 已接 | 未接 | 不适用 |
| --- | --- | --- | --- | --- |
| A 设置面板 | 47 | 45 | 2 | 0 |
| B 卡片渲染 | 26 | 25 | 1 | 0 |
| C 布局矩阵 | 14 | 12 | 1 | 1 |
| D 排序与筛选 | 12 | 12 | 0 | 0 |
| E 书架主屏 | 14 | 11 | 3 | 0 |
| F 字段全集与备份链路 | 9 | 7 | 0 | 2 |
| 合计 | 122 | 112 | 7 | 3 |

> 盘面数字按「状态列前缀匹配」（`已接（…）` 这类变体计入 `已接`）、只数 `## A`–`## F` 正文块下的数据行复算，不是手数。r331/r332 接了 38 行后本节补建（原先本表没有盘面节，数字只散在 `KNOWN-ISSUES.md` 的书架布局行登记里，且已过时）。
>
> `未接` 7 行按备注列分：`**要接**` 6 行、`**不接**` 1 行（分组封面阴影）。全表 `**要接**` 共 45 行，其中 `已接` 39 行、`未接` 6 行。

---

## A 设置面板（`ui/main/bookshelf/BookshelfConfigSheet.kt` 742 行）

上游构成为 1 个面板标题（`:71`）＋ 5 个分组标题（`:82` 分组、`:103` 排序、`:129` 布局、`:558` 角标与信息、`:614` 其它）＋ 44 个一级条目 ＋ 1 个二级弹层（`BookshelfTagContentDialog` `:695-742`，3 个 `CheckboxItem`）。本地构成为 `entry/src/main/ets/pages/BookshelfPage.ets:573-637` 的 `LayoutSheetContent()`，4 个分区标题（`:584` 分组、`:592` 排序、`:598` 布局、`:625` 外观）＋ 12 个逻辑条目（14 处调用）。

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 分组样式下拉（0 分组 / 1 隐藏 / 2 文件夹） | `BookshelfConfigSheet.kt:84` | `model/BookshelfLayout.ets:95-99`（三档选项）；`pages/BookshelfPage.ets:796-798`（三档下拉） | 已接 | `BOOK_GROUP_STYLE_OPTIONS` 补第 3 档「文件夹」，面板开关改三档 `LayoutMenuRow`；选「文件夹」后展开文件夹分区 | 可复跑 `grep -n "value: 2, label: '文件夹'" entry/src/main/ets/model/BookshelfLayout.ets`；手工：布局设置→分组样式→三档菜单（`b5-gsmenu.json`）选「文件夹」，提交后书架变文件夹根视图（`b5-folder-root.png`） | **要接** | — |
| 隐藏没有书籍的分组 | `BookshelfConfigSheet.kt:94` | `BookshelfPage.ets:588-590` | 已接 | 本地默认 `true`（`BookshelfLayout.ets:71`），过滤在 `BookshelfPage.ets:113-114`，计数在 `:118-123` | 建一个空分组后开启该项，页签栏不出现该分组；关闭后出现 | — | — |
| 排序方式下拉 | `BookshelfConfigSheet.kt:105` | `BookshelfPage.ets:593-594` | 已接 | 本地 7 项（`model/BookGroup.ets:39-47`，含 -1「默认」），上游 6 项（`values-zh-rCN/arrays.xml:143-150`）；比较键见 D 块 | 选「按书名」后卡片顺序按拼音重排 | — | bookshelfLayout |
| 排序方向下拉 | `BookshelfConfigSheet.kt:116` | `BookshelfPage.ets:595-596` | 已接 | 上游 `entryValues` `"0"`/`"1"`（`:123`），本地 `BOOKSHELF_SORT_ORDER_OPTIONS`（`BookshelfLayout.ets:55-58`）同为两项 | 切到「降序」后卡片顺序整体反转 | — | bookshelfLayout |
| 文件夹布局模式 | `BookshelfConfigSheet.kt:143` | `pages/BookshelfPage.ets:805-807`（竖屏下拉）、`:817-819`（横屏下拉）；取值 `:569-573` `activeFolderLayoutMode()` | 已接 | 竖/横屏各一条「列表 / 网格」下拉，分别写 `bookshelfFolderLayoutModePortrait` / `Landscape`；`folderColumnsTemplate()`（`:591-601`）按该值选网格或列表列数 | 可复跑 `grep -n "activeFolderLayoutMode" entry/src/main/ets/pages/BookshelfPage.ets`；手工：选「文件夹」样式后展开「文件夹（竖屏）/（横屏）」分区（`b5-panel-expanded.png`） | **要接** | bookshelfLayout |
| 文件夹·每行列数（网格） | `BookshelfConfigSheet.kt:164` | `pages/BookshelfPage.ets:808-810`（竖屏）、`:820-822`（横屏）；取值 `:575-579` `activeFolderGridColumns()`、`:591-601` `folderColumnsTemplate()` | 已接 | 网格列数步进器竖/横各一条；`folderColumnsTemplate()` 在 `mode===1` 时取网格列数并 `coerceAtLeast(1)` 兜底 | 可复跑 `grep -n "activeFolderGridColumns" entry/src/main/ets/pages/BookshelfPage.ets`；手工：竖屏网格列数 3→4，分组卡片变窄（`b5-folder-col4.png`），重开面板读回 4（`b5-col4v.json`） | **要接** | bookshelfLayout |
| 文件夹·每行列数（列表） | `BookshelfConfigSheet.kt:186` | `pages/BookshelfPage.ets:811-813`（竖屏）、`:823-825`（横屏）；取值 `:581-585` `activeFolderListColumns()` | 已接 | 列表列数步进器竖/横各一条；`folderColumnsTemplate()` 在 `mode===0` 时取列表列数。样本默认网格模式，列表列数的屏幕切换未单独上机，登记「未验」 | 可复跑 `grep -n "activeFolderListColumns" entry/src/main/ets/pages/BookshelfPage.ets`；手工：文件夹布局模式切「列表」后改列数 | **要接** | bookshelfLayout |
| 列表封面宽度（文件夹区） | `BookshelfConfigSheet.kt:202` | `components/BookGroupCard.ets:28`（`@Prop listCoverWidth`）+ `pages/BookshelfPage.ets:2258`（传入 `this.layout.bookshelfListCoverWidth`） | 已接 | 上游在 `:204` 与 `:401` 两处各显示一次同一字段 `bookshelfListCoverWidth`（文件夹区、书籍区），本地合成一条、两处共用；分组卡按 `listCoverWidth` 定预览封面宽，消费点 `BookGroupCard.ets:80-81` 与 `:99-100` | 调大「列表封面宽度」后文件夹列表封面与书籍列表封面同时变宽 | — | bookshelfLayout |
| 文件夹列表样式（分组 / 紧凑列表 / 横排封面数量） | `BookshelfConfigSheet.kt:220` | `pages/BookshelfPage.ets:826-829`（列表样式下拉）、`:830-834`（横排封面数条件出现）；`components/BookGroupCard.ets:51-89`（三档渲染） | 已接 | `BOOKSHELF_GROUP_LIST_STYLE_OPTIONS` 三档（`BookshelfLayout.ets:120-124`）；`BookGroupCard` 按 `listStyle` 分三档渲染；选「横排封面数量」时才出现数量步进器 | 可复跑 `grep -n "BOOKSHELF_GROUP_LIST_STYLE_OPTIONS" entry/src/main/ets/model/BookshelfLayout.ets`；手工：文件夹列表样式选「横排封面数量」（`b5-lsmenu.json`），出现数量滑块（`b5-lsstyle.json`） | **要接** | bookshelfLayout |
| 横排封面数量 | `BookshelfConfigSheet.kt:230` | `pages/BookshelfPage.ets:830-834`；`components/BookGroupCard.ets:28-40`（`previewBooks()` / `emptySlots()`）、`:51-72` | 已接 | 数量步进器 1-8；`previewBooks().slice(0, coverCount)` 取前 N 本，`emptySlots()` 补空位（对应上游 `:657` 的 Spacer） | 可复跑 `grep -n "emptySlots\|previewBooks" entry/src/main/ets/components/BookGroupCard.ets`；手工：数量 4→6，分组卡片 1 封面 + 5 空位右侧留空（`b5-folder-covercount6.png`），重开读回 6（`b5-reopen.json`） | **要接** | bookshelfLayout |
| 布局模式（网格 / 列表） | `BookshelfConfigSheet.kt:247` | `BookshelfPage.ets:599-607` | 已接 | 本地只有竖屏一套（`BookshelfLayout.ets:17` 一个键），写成 `LayoutMenuRow` 的两段式 if/else（`:599-607` 两分支各一次调用），把「当前值回显」和「选择」合成一条 | 选「列表」后每行只剩 1 个卡片，选「网格」后按列数铺开 | — | bookshelfLayout |
| 网格样式（标准 / 紧凑 / 仅封面） | `BookshelfConfigSheet.kt:273` | `BookshelfPage.ets:692-694`（面板 `LayoutMenuRow`，仅 `bookshelfLayoutModePortrait===1` 出现）、`:859-899`（卡片渲染：`:870` `bookshelfGridLayout===1` 封面内叠白字、`:880` `===0` 封面下方标题） | 已接 | 本地 `BOOKSHELF_GRID_STYLE_OPTIONS`（`BookshelfPage.ets:20-27`）三档 0 标准 / 1 紧凑 / 2 仅封面；标题进封面内用 `Stack` 叠字层，未改 `components/BookCover.ets` 通用绘制 | 更多 → 布局设置把「网格样式」选「仅封面」，书架卡片只剩封面、书名与作者行消失；选「紧凑」书名变封面内底部白字（带黑渐变底）。截图 `a2-compact.png` / `a2-coveronly.png` / `b2-default.png`；复跑 `grep -n bookshelfGridLayout entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | bookshelfLayout |
| 每行列数（书籍·网格） | `BookshelfConfigSheet.kt:285` | `BookshelfPage.ets:608-616` | 已接 | 本地步进器 1..6（`:610`），上游滑块；横屏那一支本地无对应键 | 改为 4 后网格每行 4 个封面 | — | bookshelfLayout |
| 标题小字号 | `BookshelfConfigSheet.kt:301` | `BookshelfPage.ets:622-623` | 已接 | 本地 11/13vp 二选一（`BookshelfPage.ets:468-470`） | 开启后卡片书名明显变小 | — | bookshelfLayout |
| 标题居中 | `BookshelfConfigSheet.kt:310` | `BookshelfPage.ets:620-621` | 已接 | 本地默认 `true`（`BookshelfLayout.ets:79`） | 开启后书名居中，关闭后左对齐 | — | bookshelfLayout |
| 网格封面宽度 | `BookshelfConfigSheet.kt:319` | `BookshelfPage.ets:626-628` | 已接 | 本地步长固定 +10、夹在 40..200（`:627-628`），上游滑块连续值 | 调大后网格封面明显变宽，上限受格子宽度约束（`BookshelfPage.ets:460-465`） | — | bookshelfLayout |
| 显示分隔线 | `BookshelfConfigSheet.kt:337` | `model/BookshelfLayout.ets:43`（`bookshelfShowDivider`）；面板 `pages/BookshelfPage.ets:1793-1795`；渲染 `:2369-2373` | 已接 | 上游仅 `layoutMode != 1` 时出现（`:331`），本地面板同样包在 `if (this.activeDraftLayoutMode() !== 1)` 里（`:1792`）；线条 0.5vp、水平留白 16，对齐上游 `BookItem.kt:253-260` 的 `HorizontalDivider` | 列表模式下打开「显示分隔线」，卡片之间出现细横线；关闭后消失 | — | bookshelfLayout |
| 日间卡片背景颜色 | `BookshelfConfigSheet.kt:346` | `BookshelfPage.ets:716-720`（`ColorPickerRow` hex 输入 + 预览）、`:528-532`（`cardBackgroundColor()` 亮色取 `bookshelfCardColor`）、`:28-35`（`bookshelfCardHexToInt`）、`:37-43`（`bookshelfCardIntToHex`） | 已接 | 复用 `data/CustomThemeColors.ets:100-105` 的 `normalizeCustomColor` 校验 hex；字段 0 回落 `Color.Transparent`，其余按 ARGB 转 `#RRGGBB` | 布局设置「日间卡片底色」填 `#3A5BA0` → 点「完成」，亮色模式卡片底色变蓝；`uitest dumpLayout` 读回该 `TextInput` 的 `text` 为 `#3A5BA0`，重启后仍保持 | **要接** | bookshelfLayout / themeConfig |
| 夜间卡片背景颜色 | `BookshelfConfigSheet.kt:367` | `BookshelfPage.ets:721-725`（`ColorPickerRow`）、`:528-532`（`cardBackgroundColor()` 暗色取 `bookshelfCardColorDark`） | 已接 | 与日间共用一套 hex ↔ Int 转换；按 `@Prop readerNightMode` 二选一 | 夜间卡片底色填 `#7A2E4B` → 暗色模式卡片底色变紫红（截图 `b2-colors-applied.png`），`aa force-stop` 后重进仍保持 | **要接** | bookshelfLayout / themeConfig |
| 精简详情（紧凑模式） | `BookshelfConfigSheet.kt:388` | `BookshelfPage.ets:714-715`（`LayoutSwitchRow` 写 `bookshelfLayoutCompact`）、`:888`（`!bookshelfLayoutCompact` 时补 `Text(book.author)`） | 已接 | 本地「非紧凑」形态是封面下方书名 + 作者行（`book.author`），上游的简介/标签等更丰富副信息属 N1/N2 不接范围 | 面板开「精简详情」后封面下方作者行消失，只剩封面 + 书名；关掉后作者行回来；重启后开关值仍保持（`b2-restart.json` 中「精简详情」Toggle `checked=true`） | **要接** | bookshelfLayout |
| 列表封面宽度（书籍区） | `BookshelfConfigSheet.kt:399` | `BookshelfPage.ets:788-791`（面板步进器）、`:936-937`（列表卡片封面宽） | 已接 | 批次 4 落地：列表模式卡片（`:926-965`）的封面走 `displayWidth: this.layout.bookshelfListCoverWidth`，网格分支仍只用 `bookshelfGridCoverWidth`（`:576` `bookshelfCoverWidthLimit`），与上游「列表宽度只在列表分支读」一致 | `grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets`；切「布局模式」到列表 → 面板调「列表封面宽度」84→114 → `b4-list-default.png` 对比 `b4-list-width-after.png` 封面变宽；切回网格再调该项，`b4-grid-width-unchanged.png` 外观不变 | **要接** | bookshelfLayout |
| 每行列数（书籍·列表） | `BookshelfConfigSheet.kt:409` | `BookshelfPage.ets:608-616` | 已接 | 本地步进器 1..5（`:614`）；与网格列数共用一条面板行、按 `bookshelfLayoutModePortrait` 二选一显示 | 切到「列表」后改为 2，每行 2 个卡片 | — | bookshelfLayout |
| 显示更多信息 | `BookshelfConfigSheet.kt:425` | `model/BookshelfLayout.ets:86`（`showBookIntro`）；面板 `pages/BookshelfPage.ets:1797-1799`；渲染 `showsListDetails()` `:1418-1419` | 已接 | 上游它是「封面垂直居中」「显示最新章节」「显示简介」「显示标签」四项的外层条件（`:434`）；本地面板 `:1800 if (this.layoutDraft.showBookIntro)` 包住前四项中的三项加「简介在封面和信息下方」「简介行数」共五项，唯独「显示标签」在下一节独立由 `bookshelfShowTag` 控制 —— 与上游包住标签那一层不同，逐行按本地真实结构登记 | 列表模式下关闭「显示更多信息」，简介、最新章节、封面居中等子项一起消失 | — | — |
| 封面垂直居中 | `BookshelfConfigSheet.kt:438` | `model/BookshelfLayout.ets:45`（`bookshelfListCoverCenter`）；面板 `pages/BookshelfPage.ets:1801-1803`（受 `showBookIntro` 约束）；渲染 `:2356-2357` | 已接 | 渲染是列表卡 Row 上的 `.alignItems(this.layout.bookshelfListCoverCenter ? VerticalAlign.Center : VerticalAlign.Top)`；默认 `true`（`model/BookshelfLayout.ets:200`） | 关闭后列表封面与右侧信息顶部对齐 | — | bookshelfLayout |
| 显示最新章节 | `BookshelfConfigSheet.kt:447` | `BookshelfPage.ets:796-798`（面板开关）、`:958-963`（列表卡片章节行） | 已接 | 批次 4 落地：`bookshelfShowLatestChapter` 字段（批次 1 补）、列表卡片 `Text(book.lastChapter)`，`!bookshelfLayoutCompact` 时才渲染；网格分支不读该开关 | 列表模式下关「（列表模式）显示最新章节」→ `b4-list-no-details.png` 对比 `b4-list-default.png`，右侧「第一章 风起于青萍之末」消失（`b4-nodetails.json` 组件树里该书只剩 `titleonly-test` 一个文字节点） | **要接** | bookshelfLayout |
| 显示简介 | `BookshelfConfigSheet.kt:456` | `BookshelfPage.ets:793-795`（面板开关）、`:951-956`（列表卡片简介） | 已接 | 批次 4 落地：`bookshelfShowIntro` 字段（批次 1 补）、列表卡片 `Text(book.description ?? '')` 固定 2 行；简介行数可调属 KI-SL-N1 不接范围，未接 `bookshelfIntroMaxLines` | `grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets`；关「（列表模式）显示简介」后 `b4-list-no-details.png` 与默认图形态一致——**样本书 `titleonly-test` 的 `description` 为空，简介开关的可见效果在本机样本上得不到视觉证据，卡点见证据包第 4 节** | **要接** | bookshelfLayout |
| 简介显示在封面和信息下方 | `BookshelfConfigSheet.kt:465` | `model/BookshelfLayout.ets:47`（`bookshelfListIntroBelowContent`）；面板 `pages/BookshelfPage.ets:1811-1815`；渲染 `:2359-2367` | 已接 | 面板的额外条件是 `bookshelfShowIntro && activeDraftLayoutMode() === 0`（`:1811`），与上游 `:464` 同式；渲染命中时把简介单独铺在卡片底部 | 开启后简介文字排到书名下方 | — | bookshelfLayout |
| 简介行数 | `BookshelfConfigSheet.kt:477` | `model/BookshelfLayout.ets:53`（`bookshelfIntroMaxLines`）；面板 `pages/BookshelfPage.ets:1817-1825`；渲染 `introMaxLines()` `:1423-1425` | 已接 | 步进器 0..10；`introMaxLines()` 把 0 换成 999 即「不限」，与上游 `:1058` 的 0 语义一致；消费点 `:2329`（列表内）与 `:2363`（底部简介） | 设为 2 后简介两行截断 | — | bookshelfLayout |
| 显示标签 | `BookshelfConfigSheet.kt:488` | `model/BookshelfLayout.ets:92`（`bookshelfShowTag`）；面板 `pages/BookshelfPage.ets:1829-1831`；渲染 `displayTagsOf()` `:552-570` + `BookTagRow` `:593-606` | 已接 | 标签行在列表卡与网格卡各调一次 `BookTagRow`（`:2352`/`:2430`）；标签内容由下一行的三个开关决定，`displayTagsOf()` 依次拼自定义标签 / 来源分类 / 字数 | 开启后卡片出现标签行 | — | bookshelfLayout |
| 标签显示内容（二级面板入口） | `BookshelfConfigSheet.kt:510` | 面板 `pages/BookshelfPage.ets:1833-1851` | 已接 | 本地不做二级弹层，改成同一面板内可折叠的三项：点「标签显示内容」切换 `showTagSources`（`:1833-1840`），展开后是字数 `:1842-1844`、来源分类 `:1845-1847`、自定义标签 `:1848-1850`。形态与上游的二级弹层不同，勾选结果等价 | 点「标签显示内容」展开三个开关，勾选后标签行分别多出对应一项 | — | bookshelfLayout |
| 自定义标签颜色 | `BookshelfConfigSheet.kt:517` | `model/BookshelfLayout.ets:114`（`enableCustomTagColors`）；面板 `pages/BookshelfPage.ets:1852-1854`；渲染 `:598-600` | 已接 | 配色存 `customTagColorsJson`（`model/BookshelfLayout.ets:112`，JSON 数组原样透传，保证备份互通），`BookTagRow` 按索引取 `tagTextColor(index)` / `tagBgColor(index)` | 开启后标签行按配色表取色 | — | themeConfig |
| 管理标签颜色 | `BookshelfConfigSheet.kt:524` | 面板 `pages/BookshelfPage.ets:1855-1863`（「管理标签配色 / N 组配色」，点进 `TagColorSheet`） | 已接 | 只在 `enableCustomTagColors` 打开时出现，与上游先开后管同序；入口进的是同一 `bindSheet` 里的 `TagColorSheet()`（`ShelfSheetContent()` `:1955-1956` 分发） | 打开配色管理可增删颜色 | — | themeConfig |
| 标题最大行数 | `BookshelfConfigSheet.kt:539` | `BookshelfPage.ets:617-619` | 已接 | 本地步进器 1..5（`:618-619`），写入 `bookshelfTitleMaxLines` 后用于 `:750` | 设为 1 后长书名单行省略号 | — | bookshelfLayout |
| 封面阴影 | `BookshelfConfigSheet.kt:549` | `BookshelfPage.ets:632-633` | 已接 | 本地传给 `BookCover.shadowEnabled`（`BookshelfPage.ets:743`），消费在 `components/BookCover.ets:223-225` | 开启后封面右下出现投影 | — | bookshelfLayout |
| 显示未读标志 | `BookshelfConfigSheet.kt:560` | `model/BookshelfLayout.ets:100`（`showUnread`）；面板 `pages/BookshelfPage.ets:1867-1869`；渲染 `unreadTextOf()` `:528-532` | 已接 | 未读数无需新列，由 `BookRepository.unreadOf(book)` 按 `max(totalChapterNum - durChapterIndex - 1, 0)` 推导（上游 `BookShelfItem.kt:50` 同式）；列表卡喂 `BookCover.badgeText` `:2381`，网格卡内联画 `:2314-2317` | 开启后封面角上出现未读数字 | — | — |
| 显示新章节更新标志 | `BookshelfConfigSheet.kt:569` | `model/BookshelfLayout.ets:102`（`showUnreadNew`）；面板 `pages/BookshelfPage.ets:1870-1872`；渲染 `showBadgeDotOf()` `:535-537` | 已接 | 红点判据 `showUnread && showUnreadNew && (book.lastCheckCount ?? 0) > 0`，与上游 `BookShelfItem.isNew = lastCheckCount > 0` 加两个开关同口径；喂 `BookCover.showBadgeDot` `:2382` | 有新章节时封面出现红点 | — | — |
| 显示等待更新数量 | `BookshelfConfigSheet.kt:578` | `pages/BookshelfPage.ets:145`（`@StorageLink('tocPendingCount')`）、`:480-504`（`bookshelfTitle()` 末尾拼「(N)」）、`data/TocRefreshQueue.ets:59`（`pendingCount()`）、`:76`（`publish()` 推 AppStorage） | 已接 | **复核（r348）：面板有（`showWaitUpCount`，`pages/BookshelfPage.ets`），除面板外零消费** —— 上游把它算成 `postUpBooksCount()`（`BookshelfViewModel.kt:1289`）喂进标题末尾的「(N)」，本地书名行没有这个尾巴。**实现（r359）**：`TocRefreshQueue` 每次把书移入/移出队列都 `AppStorage.setOrCreate('tocPendingCount', waitUp.size + onUp.size)`，书架用 `@StorageLink` 接这个键，开关为真且计数 > 0 时在 title 末尾拼 ` (N)`（**不是** 按 `lastCheckCount` 求和——上游算的是队列长度）。**上机未验证**：模拟器书架全是本地 txt 书（`origin = loc_book`），队列恒空，后缀不会出现。 | 开启后标题末尾显示待更新本数 | — | — |
| 显示分组书籍数量 | `BookshelfConfigSheet.kt:587` | `model/BookshelfLayout.ets:106`（`showBookCount`）；面板 `pages/BookshelfPage.ets:1876-1878`；渲染 `:2259` | 已接 | 传给 `components/BookGroupCard.ets:29 showCount`（`:47` 无条件渲染、由调用点决定开关），与上游 `BookshelfScreen.kt:1011` 的 `showBookCount && !groupLocked` 同口径（锁定态另由 `locked` 入参压掉） | 开启后分组卡片显示「N 本」 | — | — |
| 显示上次更新时间 | `BookshelfConfigSheet.kt:596` | `model/BookshelfLayout.ets:108`（`showLastUpdateTime`）；面板 `pages/BookshelfPage.ets:1879-1881`；渲染 `:2344-2348` 与 `:2425-2429` | 已接 | 开关与两处渲染都在，条件是 `showLastUpdateTime && !book.isLocal && latestChapterTime !== undefined`；本地 `isLocal` 在 `data/BookRepository.ets:995`/`:1149`/`:1211`/`:2625` 四处写死 `true`，所以本项目书恒不显示文字 —— 与上游「仅非本地书显示」同口径，等在线书源接入后自然生效 | 开启后非本地书显示「N 天前」；本地书当前恒不显示（上游同样只对非本地书生效） | — | — |
| 显示书籍类型 | `BookshelfConfigSheet.kt:605` | `model/BookshelfLayout.ets:110`（`showTip`）；面板 `pages/BookshelfPage.ets:1882-1884`；渲染 `bookTypeLabel()` `:540-549` | 已接 | 返回 图片 / EPUB / PDF / MOBI / UMD / TXT / 本地 七档之一，调用点 `:2349`（列表）与 `:2422`（网格）；上游分 音频 / 漫画 / 本地，本地多格式已覆盖后三档并细化了文本格式 | 开启后封面旁出现类型小标 | — | — |
| 搜索按钮优先打开搜索页面 | `BookshelfConfigSheet.kt:616` | `BookshelfPage.ets:736`（`LayoutSwitchRow` 写 `bookshelfSearchActionDirectToSearch`）、`:800-816`（`.onClick` 与 `.priorityGesture(LongPressGesture)` 两分支） | 已接 | 单击与长按两分支按字段对调，与 `BookshelfScreen.kt:569-582` 的 `onSearchClick` / `onSearchLongClick` 同形 | 开关打开时单击搜索按钮走 `onSearch()` 直接进 `AppRoute.SEARCH`；关闭时单击切 `showSearch` 进入书架内筛选态；长按走相反分支。复跑 `grep -n -e priorityGesture -e bookshelfSearchActionDirectToSearch entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | bookshelfLayout |
| 显示快速滚动条 | `BookshelfConfigSheet.kt:626` | `BookshelfPage.ets:739`（`LayoutSwitchRow` 写 `showBookshelfFastScroller`）、`:915`（`.scrollBar(this.layout.showBookshelfFastScroller ? BarState.On : BarState.Off)`） | 已接 | 本地最小形态是系统 `scrollBar`，上游 `FastScrollLazyVerticalGrid` 的字母索引另属增强、本轮未做 | 面板开「显示快速滚动条」后书架右侧出现系统滚动条；关闭后消失；重启后开关值仍保持（`b2-restart.json` 中该 Toggle `checked=true`）。复跑 `grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | — |
| 显示更多分组按钮 | `BookshelfConfigSheet.kt:635` | `model/BookshelfLayout.ets:90`（`showBookshelfTabMenu`，上游键 `shouldShowExpandButton`）；面板 `pages/BookshelfPage.ets:1928-1930`；渲染 `:2209-2213` | 已接 | 开启后页签栏右端出现 `AppGlyph('list')` 圆钮（34×34）并 `bindMenu(this.GroupFilterMenu())`，菜单体在 `:1131`；与上游 `:807-821` 的展开按钮同位置 | 开启后页签栏右端出现分组下拉按钮，点开是完整分组列表 | — | — |
| 书架更新数量限制 | `BookshelfConfigSheet.kt:644` | — | 未接 | 面板有（`bookshelfRefreshingLimit`，`pages/BookshelfPage.ets:1931-1937`，步进器 0..100，0 表示不限），但除面板外零消费 —— 本地没有批量更新入口（`BookRepository.refreshToc` 只处理单本），上游 `refreshBooks` 的 `take(limit)`（`BookshelfViewModel.kt:1114-1115`）没有对应物 | 改为 8 后一次批量更新只处理 8 本 | **要接** | bookshelfLayout |
| 二级弹层·用户标签 | `BookshelfConfigSheet.kt:711` | `model/BookshelfLayout.ets:94`（`bookshelfShowCustomTags`）；面板 `pages/BookshelfPage.ets:1848-1850`；渲染 `displayTagsOf()` `:552-570` | 已接 | 本地无二级弹层，这一项平铺在「标签显示内容」折叠区里（见 A 块「标签显示内容」行）；`displayTagsOf()` 第 `:556` 支把 `customTag` 逗号切分后逐个输出 | 勾选后标签行多一项「用户标签」 | — | bookshelfLayout |
| 二级弹层·书源分类 | `BookshelfConfigSheet.kt:716` | `model/BookshelfLayout.ets:96`（`bookshelfShowSourceTags`）；面板 `pages/BookshelfPage.ets:1845-1847`；渲染 `displayTagsOf()` `:552-570` | 已接 | 同上一行，平铺在折叠区；`:557` 支输出 `book.category`（本地书源分类只有「本地」一档，值来自 `BookRepository` 写入时的类别） | 勾选后标签行多一项「书源分类」 | — | bookshelfLayout |
| 二级弹层·字数 | `BookshelfConfigSheet.kt:721` | `model/BookshelfLayout.ets:98`（`bookshelfShowWordCount`）；面板 `pages/BookshelfPage.ets:1842-1844`；渲染 `displayTagsOf()` `:565` | 已接 | 同上一行，平铺在折叠区；字数文本由 `book.wordCount` 换算，与「显示书籍类型」同排 | 勾选后标签行多一项字数 | — | bookshelfLayout |

**A 块条件出现链**（写实现时按这个顺序判断）：`:140` `bookGroupStyle == 2` 才出现文件夹布局模式 → `:214-216` `bookGroupStyle == 2 && folderLayoutMode == 0` 才出现文件夹列表样式 → `:229` `bookshelfGroupListStyle == 2` 才出现横排封面数量；`:267` `layoutMode == 1` 才出现网格样式；`:331` `layoutMode != 1` 才出现显示分隔线；`:434` `showBookIntro` 是「封面垂直居中/显示最新章节/显示简介/显示标签」四项的外层；`:464` 简介位置需 `bookshelfShowIntro && layoutMode == 0`；`:474` 简介行数需 `bookshelfShowIntro`；`:496` 标签内容与自定义标签颜色需 `bookshelfShowTag`；`:523` 管理标签颜色需 `enableCustomTagColors`。

---

## B 卡片渲染（`ui/main/bookshelf/BookItem.kt` 1090 行）

上游 `BookItem.kt` 直接读 22 个 settings 字段，另有 7 个字段由 `BookshelfScreen.kt` 读出后以参数传入（`gridStyle`/`isCompact`/`titleSmallFont`/`titleCenter`/`titleMaxLines`/`coverShadow`/`layoutMode`）。下图各行按**卡片上的可视元素**列，一行一个元素。

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 网格卡片书名位置（标准=封面下方，紧凑=封面内白字） | `BookItem.kt:110`（`gridStyle == 1`）、`:135`（`gridStyle == 0`） | `BookshelfPage.ets:859-899`（`:870` `bookshelfGridLayout===1` 时 `Stack` 内叠白字标题 + `:535-537` `coverTitleGradient()` 黑渐变底；`:880` `===0` 时封面下方标题） | 已接 | 本地用 `Stack({alignContent:Alignment.Bottom})` 包 `BookCover` 叠字，未改共用组件 `BookCover.ets`；`gridStyle===2` 两处标题都不画 | 网格样式选「紧凑」书名移到封面内底部白字、封面下方书名与作者行消失；选「标准」回到封面下方；选「仅封面」两处都不画。截图 `a2-compact.png` / `b2-default.png` / `a2-coveronly.png` | **要接** | bookshelfLayout |
| 网格封面宽度 | `BookItem.kt:839`（书籍）、`:484`（分组）、`:1025`（锁定书） | `BookshelfPage.ets:460-465` → `:745` → `components/BookCover.ets:238` | 已接 | 本地只有「上限」语义：`Math.min(格子宽度, 配置值)`（`BookshelfPage.ets:464`），上游无此夹取 | 面板调大网格封面宽度，卡片封面变宽到格子宽度为止 | — | bookshelfLayout |
| 列表封面宽度 | `BookItem.kt:965`（书籍）、`:549`（分组）、`:1041`（锁定书） | `BookshelfPage.ets:936-937` | 已接 | 批次 4 落地：列表卡片 `displayWidth` 直接取 `bookshelfListCoverWidth`（默认 84），`displayHeight` 按 5:7 推导；网格分支 `bookshelfCoverWidthLimit()` 不读它 | `grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets`；列表 vs 网格两张截图 `b4-list-default.png` / `b4-grid-default.png` | **要接** | bookshelfLayout |
| 书名小字号 | `BookItem.kt:113`（labelSmall/labelMedium） | `BookshelfPage.ets:3096-3112`（`bookshelfTitleFontSize()` / `bookshelfTitleFontWeight()` / `bookshelfTitleLetterSpacing()`）→ 三处渲染 | 已接 | 本地取 M3 原生 labelMedium 12vp / labelSmall 11vp 二值，字重 Medium、字距 0.5sp；上游用两个 Material 字号档 | 开启后书名从 12 号变 11 号 | — | bookshelfLayout |
| 书名居中 | `BookItem.kt:117`、`:141` | `BookshelfPage.ets:753` | 已接 | 本地只对书名 `Text` 设 `textAlign` | 开启后书名居中，关闭后靠左 | — | bookshelfLayout |
| 书名最大行数 | `BookItem.kt:139`、`:216` | `BookshelfPage.ets:750` | 已接 | 本地 `maxLines` 直接取字段值 | 设为 1 后长书名单行省略 | — | bookshelfLayout |
| 封面阴影 | `BookItem.kt:274`（`if (coverShadow) Modifier.shadow(4.dp, ...)`） | `BookshelfPage.ets:743` → `components/BookCover.ets:223-225` | 已接 | 本地 `shadow` 参数与半径未与上游逐值核对 | 开启后封面右下出现投影 | — | bookshelfLayout |
| 列表卡片背景色（日/夜二选一） | `BookItem.kt:176`、`:570` | `BookshelfPage.ets:528-532`（`cardBackgroundColor()` 按 `readerNightMode` 取 `bookshelfCardColorDark` / `bookshelfCardColor`）、`:716-725`（两项 hex 输入）、`:897`（卡片外层 `.backgroundColor()`） | 已接 | 本地卡片外层统一取色，网格与列表共用同一函数；字段 0 时 `Color.Transparent` 回落主题 | 日间填 `#3A5BA0`、夜间填 `#7A2E4B`，切换系统深浅色后卡片底色分别取对应值；截图 `b2-colors-applied.png`；复跑 `grep -n cardBackgroundColor entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | bookshelfLayout / themeConfig |
| 列表项封面纵向对齐 | `BookItem.kt:194` | `model/BookshelfLayout.ets:45`（`bookshelfListCoverCenter`）；渲染 `pages/BookshelfPage.ets:2356-2357` | 已接 | 与 A 块「封面垂直居中」是同一字段同一渲染点（上游 `BookItem.kt:194` 正是那个 `rowAlignment`），本表两处各登记一次 | 关闭后列表封面顶部对齐 | — | bookshelfLayout |
| 列表项底部分隔线 | `BookItem.kt:253`、`:663` | `model/BookshelfLayout.ets:43`（`bookshelfShowDivider`）；渲染 `pages/BookshelfPage.ets:2369-2373` | 已接 | 与 A 块「显示分隔线」同一开关与同一渲染点；0.5vp、水平留白 16，对齐上游 `HorizontalDivider` | 列表模式下卡片之间出现 0.5vp 横线 | — | bookshelfLayout |
| 分组封面阴影 | `BookItem.kt:349` | `components/BookGroupCard.ets:36`/`:65-72`/`:103`/`:125`、`pages/BookshelfPage.ets:2619` | 已接 | `components/BookGroupCard.ets` 全文 `shadow` / `Shadow` 零命中 —— 分组卡的预览封面没有独立阴影容器，`bookshelfCoverShadow` 只作用在书籍卡（`pages/BookshelfPage.ets:2294`/`:2383`） | 分组卡片封面也出现投影 | 批6（r360）接上：分组卡封面复用 `bookshelfCoverShadow`（`ShadowOptions` radius 4 / `#33000000` / offsetY 2）；bento 排每个封面各自挂阴影，空位不参与 | bookshelfLayout |
| 分组列表样式分支（横向封面 / 紧凑 / 普通） | `BookItem.kt:504`（`== 2` → `BookGroupItemHorizontalCovers`）、`:530`（`== 1` → `isCompact = true`） | `components/BookGroupCard.ets:51-89`（`listStyle===2` 横排封面 / `===1` 紧凑 / `===0` 普通）；`pages/BookshelfPage.ets:1042-1044` 传入 | 已接 | 新建分组卡片组件，`listStyle===2` 走横排封面分支、`===1` 用较小封面、`===0` 单封面 + 计数；点击整卡 `onOpen` 进组 | 可复跑 `grep -n "listStyle === 2\|listStyle === 1" entry/src/main/ets/components/BookGroupCard.ets`；手工：切「横排封面数量」后根层卡片变横排封面（`b5-folder-covercount6.png`） | **要接** | bookshelfLayout |
| 分组横排封面数量 | `BookItem.kt:627`、`:628`（`previewBooks.take(coverCount)`）、`:657`（不足补 `Spacer`） | `components/BookGroupCard.ets:28-40`（`previewBooks()` / `emptySlots()`）、`:54-72`（`ForEach` + 空位补等权 `Row().layoutWeight(1)`） | 已接 | `coverCount` 由 `previewBooks()` 的 `slice(0, count)` 消费，`emptySlots()` 生成不足空位并用等权 `Row` 补右侧留空 | 可复跑 `grep -n "emptySlots" entry/src/main/ets/components/BookGroupCard.ets`；手工：数量调到 6，样本每组仅 1 本 → 1 封面 + 5 空位（`b5-folder-covercount6.png`） | **要接** | bookshelfLayout |
| 列表详情总开关（`showListDetails = layoutMode == 0 && !isCompact && settings.showBookIntro`） | `BookItem.kt:738` | `showsListDetails()` `pages/BookshelfPage.ets:1418-1419`；总开关 `model/BookshelfLayout.ets:86`（`showBookIntro`）；面板 `:1797-1799` | 已接 | 本地公式逐字对齐上游：`this.activeLayoutMode() === 0 && !this.layout.bookshelfLayoutCompact && this.layout.showBookIntro`；被 `:2325`（简介在右列）/`:2335`（章节行）/`:2359`（简介在底部）三处消费 | 关闭「显示更多信息」后列表卡片详情区整体消失 | — | — |
| 列表简介文字 | `BookItem.kt:739` | `BookshelfPage.ets:951-956` | 已接 | 批次 4 落地：列表卡片右列 `Text(book.description ?? '')`，受 `bookshelfShowIntro` 与 `!bookshelfLayoutCompact` 两重约束；章节名与简介同属详情区 `Column`（`:940-964`） | `grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets`；代码落点已核，样本书简介为空导致 `b4-list-default.png` 无简介段可见，卡点见证据包第 4 节 | **要接** | bookshelfLayout |
| 简介行数 | `BookItem.kt:742`、`:922`、`:936` | `model/BookshelfLayout.ets:53`（`bookshelfIntroMaxLines`）；渲染 `introMaxLines()` `pages/BookshelfPage.ets:1423-1425`；消费 `:2329`/`:2363` | 已接 | 与 A 块「简介行数」同一字段；上游三处调用点（右列 `:922`、底部 `:936`、兜底 `:1058`）对应本地 `:2329` 与 `:2363` 两处，0 → 999 的兜底同上游 `Int.MAX_VALUE` | 设为 2 后简介两行截断 | — | bookshelfLayout |
| 简介渲染位置（书名下方 / 底部） | `BookItem.kt:750` | `model/BookshelfLayout.ets:47`（`bookshelfListIntroBelowContent`）；渲染 `pages/BookshelfPage.ets:2325-2333`（右列）与 `:2359-2367`（底部） | 已接 | 与 A 块「简介显示在封面和信息下方」同一字段；关时走右列分支、开时走底部分支，条件互斥（`:2326` 取反、`:2360` 取正） | 开启后简介排到书名下方 | — | bookshelfLayout |
| 未读数字角标 | `BookItem.kt:752` | `unreadTextOf()` `pages/BookshelfPage.ets:528-532`；喂 `components/BookCover.ets:24 badgeText`（消费点 `:2381`）与网格内联 `:2314-2322` | 已接 | 示数是未读章节数，不再用章节总数：`BookRepository.unreadOf(book)` = `max(chapterCount - chapterIndex - 1, 0)`（`data/BookRepository.ets:426-430`，上游 `BookShelfItem.kt:50` 同式）。此前的「本地角标是章节数」一条已不成立 | 开启后封面出现未读数字 | — | — |
| 新章节圆点 | `BookItem.kt:753`（`showUnread && showUnreadNew && book.isNew`） | `showBadgeDotOf()` `pages/BookshelfPage.ets:535-537`；喂 `components/BookCover.ets:26 showBadgeDot`（消费点 `:2382`）与网格内联 `:2317-2319` | 已接 | 判据与上游同式：`this.layout.showUnread && this.layout.showUnreadNew && (book.lastCheckCount ?? 0) > 0`；`isNew` 在本地即 `lastCheckCount > 0` | 有新章节时封面出现红点 | — | — |
| 书籍类型标签 | `BookItem.kt:754` | `bookTypeLabel()` `pages/BookshelfPage.ets:540-549`；调用 `:2349`（列表）与 `:2422`（网格） | 已接 | 与 A 块「显示书籍类型」同一函数；本地返回 图片 / EPUB / PDF / MOBI / UMD / TXT / 本地 | 开启后封面旁出现类型小标 | — | — |
| 标签内容三项（自定义标签/书源分类/字数） | `BookItem.kt:878-885` | `displayTagsOf()` `pages/BookshelfPage.ets:552-570`；三个开关 `model/BookshelfLayout.ets:94`/`:96`/`:98`；面板 `:1842-1850` | 已接 | 上游读的是 `kindList` 的三段，本地改成从 `book.customTag`（逗号换行切分去重）、`book.category`、`book.wordCount` 三段现拼，`displayTagsOf()` `:556`/`:557`/`:565` 各由对应开关门控 | 勾选后标签行分别多出对应一项 | — | bookshelfLayout |
| 标签行 | `BookItem.kt:888`（`if (settings.bookshelfShowTag && kindList.isNotEmpty())`） | `BookTagRow` `pages/BookshelfPage.ets:593-606`；调用 `:2352`（列表）与 `:2430`（网格）；开关 `model/BookshelfLayout.ets:92` | 已接 | 本地门控同上游：`BookTagRow` 首句 `if (this.displayTagsOf(book).length > 0)`，而 `displayTagsOf()` 首句即 `if (!this.layout.bookshelfShowTag) { return []; }`；横向可滚动，标签按索引取 `customTagColors` 配色 | 开启后卡片出现标签行 | — | bookshelfLayout |
| 最新章节行 | `BookItem.kt:942` | `BookshelfPage.ets:958-963` | 已接 | 批次 4 落地：列表卡片右列 `Text(book.lastChapter)`，受 `bookshelfShowLatestChapter` 与 `!bookshelfLayoutCompact` 两重约束；`bookCardKey`（`:136-137`）把 `lastChapter`/`description` 纳入重建键 | `grep -n 'book.lastChapter' entry/src/main/ets/pages/BookshelfPage.ets`；`b4-list-default.png` 可见「第一章 风起于青萍之末」，关开关后 `b4-list-no-details.png` 该行消失 | **要接** | bookshelfLayout |
| 最后更新时间文字 | `BookItem.kt:944` | `model/BookshelfLayout.ets:108`（`showLastUpdateTime`）；渲染 `pages/BookshelfPage.ets:2344-2348`（列表）与 `:2425-2429`（网格） | 已接 | 与 A 块「显示上次更新时间」同一开关；条件 `showLastUpdateTime && !book.isLocal && latestChapterTime !== undefined`，而 `isLocal` 在 `data/BookRepository.ets:995`/`:1149`/`:1211`/`:2625` 四处写死 `true` → 本项目书恒不显示（上游同样只对非本地书生效），等在线书源接入后自然生效 | 开启后非本地书显示「N 天前」 | — | — |
| 紧凑模式（`isCompact`） | `BookItem.kt:230`（`if (!isCompact)` 才渲染 desc）、`:738` | `BookshelfPage.ets:714-715`（开关）、`:888`（`!bookshelfLayoutCompact` 时补 `Text(book.author)`） | 已接 | 本地「展开形」只补一行作者（Book 模型可用副信息见 `model/Book.ets`），上游的简介 / 最新章节 / 标签属 A6 与 N1/N2 范围，A6 在批次 4 接 | 关闭「精简详情」后卡片在书名下补一行 `book.author`；开启后该行消失。截图 `b2-default.png`（作者行「本地 TXT」）；复跑 `grep -n bookshelfLayoutCompact entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | bookshelfLayout |
| 锁定书卡片（网格 / 列表两分支） | `BookItem.kt:1012`（网格 `:1025`）、`:1031`（列表 `:1041`） | `components/BookCover.ets:32`（`@Prop locked`，`:285` 起画锁定态）；调用 `pages/BookshelfPage.ets:2389`（书卡）、`:2261`（分组卡 `BookGroupCard` 的 `locked`） | 已接 | 判定 `isBookLocked()` `pages/BookshelfPage.ets:818` / `isGroupLocked()` `:832`，两者都读 `@StorageProp('privateUnlocked')` `:199`（解锁态由 `data/PrivateAccessRepository.ets` 决定）；锁定书封面盖锁遮罩，分组卡另压掉预览与计数。网格与列表两分支走同一个 `BookCover.locked`，本地不按布局取不同列宽，宽度仍由该分支自己的 `displayWidth` / `maxWidth` 决定 | 私密书封面出现锁遮罩；解锁后遮罩消失 | — | bookshelfLayout |

---

## C 布局矩阵（竖/横 × 书架/文件夹 × 网格/列表）

上游 12 个布局字段（`BookshelfSettings.kt:27-38`），本地只有 3 个竖屏键（`model/BookshelfLayout.ets:17`、`:19`、`:21`）。取值分支在上游 `BookshelfScreen.kt:1698-1699`（书籍 `isLandscape`）与 `:524-525`（文件夹 `isLandscape`）；本地**没有任何横竖屏判断**：`entry/src/main/module.json5` 里 `orientation` 零命中，`entry/src/main/ets` 全目录 `isLandscape` 零命中，本地唯一在用的方向 API 是阅读页的 `entry/src/main/ets/pages/ReaderPage.ets:1003`、`:1016`（`window.setPreferredOrientation`），书架侧未调用过。

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 书籍·竖屏·布局模式（列表 / 网格） | `BookshelfScreen.kt:1702-1703` → `:1715`、`:1716` | `BookshelfPage.ets:599-607`（写）、`:419-427`（读） | 已接 | `bookshelfLayoutModePortrait == 0` 时本地只把列数换成 `bookshelfLayoutListPortrait`，渲染容器仍是 `Grid`（`:735`）、`GridItem`（`:737`），没有上游那套列表卡片（`BookItem.kt:846` `BookshelfListItem`） | 选「列表」后每行只剩 1 个卡片 | — | bookshelfLayout |
| 书籍·竖屏·网格列数 | `BookshelfScreen.kt:1707-1708` → `:1715` | `BookshelfPage.ets:420-421` → `:769` | 已接 | 本地另有上限 6（`:422-423`），上游无此上限 | 调为 4 后网格每行 4 个封面 | — | bookshelfLayout |
| 书籍·竖屏·列表列数 | `BookshelfScreen.kt:1712-1713` → `:1715` | `BookshelfPage.ets:421` → `:769` | 已接 | 本地取 1..5（`:608-616` 步进器上限 5，`:422` 再夹 5） | 切到列表后调为 2，每行 2 个卡片 | — | bookshelfLayout |
| 书籍·横屏·布局模式 | `BookshelfScreen.kt:1700-1701` → `:1715` | `pages/BookshelfPage.ets:100`（`@State isLandscape`）、`:160-177`（`getLastWindow` + `windowSizeChange` + `onAreaChange` 兜底）、`:551-553`（`activeLayoutMode()`）、`:569-573`（`activeDraftLayoutMode()`）、`:883-890`（面板布局模式下拉，按 `isLandscape` 写 Landscape 字段）、`:1216`（`.columnsTemplate`） | 已接 | 面板布局模式下拉按 `isLandscape` 读写 `bookshelfLayoutModeLandscape`（对齐上游 `BookshelfConfigSheet.kt:247-265` 的 `it.copy(...Landscape = value)`）；修复前面板两分支都写竖屏字段，横屏下无入口，本轮改为按方向读写。横屏实测标签为「横屏下的书架呈现方式」，切「列表」后卡片变左封面右信息的列表形态 | 可复跑 `grep -n "activeDraftLayoutMode\|横屏下的书架呈现方式" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏开布局面板→布局模式切「列表」→书架卡片变列表形态（`land-list.jpeg`、`land-list.json`：`GridItem [28,688][935,971]` 宽 935≈2832/3，卡内三行 序号/书名/最新章节）；重开面板读回「列表」+列表列数 3（`land-verify.json`） | **要接** | bookshelfLayout |
| 书籍·横屏·网格列数 | `BookshelfScreen.kt:1705-1706` → `:1715` | `pages/BookshelfPage.ets:555-559`（`activeGridColumns()`）、`:620-629`（`bookshelfColumnsTemplate()`）、`:631-638`（`bookshelfColumnCount()`）、`:899-910`（面板网格列数，按 `isLandscape` 写 Landscape 字段） | 已接 | 横屏取 `bookshelfLayoutGridLandscape`；列数上限对齐上游 `BookshelfConfigSheet.kt:288`（`valueRange = 1f..15f`），本地渲染处只设下限 `Math.max(1, Math.round(configured))`（对齐 `BookshelfScreen.kt:1753` 的 `coerceAtLeast(1)`）。修复前 `maximum` 硬编码 6 把横屏默认 7 压成 6 | 可复跑 `grep -n "activeGridColumns\|bookshelfLayoutGridLandscape" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏网格列数 7→4，`GridItem` 由 `[28,688][401,971]`（宽 401≈2832/7）变 `[28,688][701,971]`（宽 701≈2832/4），重开面板读回 4（`land-after4.json`、`land-modemenu.json`、`land-col4.jpeg`） | **要接** | bookshelfLayout |
| 书籍·横屏·列表列数 | `BookshelfScreen.kt:1710-1711` → `:1715` | `pages/BookshelfPage.ets:561-565`（`activeListColumns()`）、`:631-638`、`:911-922`（面板列表列数，按 `isLandscape` 写 Landscape 字段） | 已接 | 横屏取 `bookshelfLayoutListLandscape`；横屏列表模式下实测「列表列数」默认 1，改到 3 后重开面板读回 3 | 可复跑 `grep -n "activeListColumns\|bookshelfLayoutListLandscape" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏布局模式切「列表」→面板出现「列表列数」→1 改 3→提交→重开面板读回 3（`land-listpanel.json`、`land-verify.json`、`land-list.jpeg`） | **要接** | bookshelfLayout |
| 文件夹·竖屏·布局模式 | `BookshelfScreen.kt:528-529` → `:985`、`:1023` | `pages/BookshelfPage.ets:805-807`（竖屏模式下拉）；取值 `:569-573` `activeFolderLayoutMode()` | 已接 | 竖屏模式写 `bookshelfFolderLayoutModePortrait`，`folderColumnsTemplate()`（`:591-601`）按 `mode===0` 取列表列数否则网格列数 | 可复跑 `grep -n "bookshelfFolderLayoutModePortrait" entry/src/main/ets/pages/BookshelfPage.ets`；手工：竖屏选「文件夹」后改模式下拉 | **要接** | bookshelfLayout |
| 文件夹·竖屏·网格列数 | `BookshelfScreen.kt:533-534` → `:985`、`:988`（`GridCells.Fixed(folderColumns.coerceAtLeast(1))`） | `pages/BookshelfPage.ets:808-810`；`:575-579` `activeFolderGridColumns()`；`:591-601` `folderColumnsTemplate()`；`:1050` `.columnsTemplate(this.folderColumnsTemplate())` | 已接 | 竖屏网格列数写 `bookshelfFolderLayoutGridPortrait`；上游 `GridCells.Fixed(folderColumns)` 对应本地 `.columnsTemplate` 的 `1fr` 重复 | 可复跑 `grep -n "folderColumnsTemplate" entry/src/main/ets/pages/BookshelfPage.ets`；手工：竖屏网格列数 3→4，分组卡片变窄（`b5-folder-col4.png`），读回 4（`b5-col4v.json`） | **要接** | bookshelfLayout |
| 文件夹·竖屏·列表列数 | `BookshelfScreen.kt:538-539` → `:985` | `pages/BookshelfPage.ets:811-813`；`:581-585` `activeFolderListColumns()`；`:591-601` | 已接 | 竖屏列表列数写 `bookshelfFolderLayoutListPortrait`；样本默认网格模式，列表列数屏幕切换未单独上机，登记「未验」 | 可复跑 `grep -n "bookshelfFolderLayoutListPortrait" entry/src/main/ets/pages/BookshelfPage.ets`；手工：文件夹布局模式切「列表」后改列数 | **要接** | bookshelfLayout |
| 文件夹·横屏·布局模式 | `BookshelfScreen.kt:526-527` → `:985` | `pages/BookshelfPage.ets:587-591`（`activeFolderLayoutMode()` 的 `isLandscape` 分支）、`:841-843`（面板「文件夹布局模式·横屏」）、`:609-618`（`folderColumnsTemplate()`）、`:1110`（`.columnsTemplate(this.folderColumnsTemplate())`） | 已接 | 横屏取 `bookshelfFolderLayoutModeLandscape`；横屏实证：模式=列表时根层分组卡片单张铺满整行（`GridItem [28,619][2804,971]`），模式=网格时按网格列数排布 | 可复跑 `grep -n "bookshelfFolderLayoutModeLandscape" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏+分组样式「文件夹」→面板「文件夹（横屏）」模式切「列表」→根层分组卡片铺满整行（`land-flist.json`、`land-flist.jpeg`）；切回「网格」恢复按列排布 | **要接** | bookshelfLayout |
| 文件夹·横屏·网格列数 | `BookshelfScreen.kt:531-532` → `:985` | `pages/BookshelfPage.ets:593-597`（`activeFolderGridColumns()` 的 Landscape 分支）、`:844-850`（面板「文件夹网格列数·横屏」）、`:609-618` | 已接 | 横屏取 `bookshelfFolderLayoutGridLandscape`；横屏实测 7→15 后根层两张分组卡宽度由约 400 变 159（≈2832/15），上限取上游 `BookshelfConfigSheet.kt:167` 的 `1f..15f` | 可复跑 `grep -n "bookshelfFolderLayoutGridLandscape" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏+文件夹样式→文件夹网格列数·横屏 7→15→提交→`GridItem [28,619][187,971]`、`[215,619][374,971]`（`land-c15.json`） | **要接** | bookshelfLayout |
| 文件夹·横屏·列表列数 | `BookshelfScreen.kt:536-537` → `:985` | `pages/BookshelfPage.ets:599-603`（`activeFolderListColumns()` 的 Landscape 分支）、`:851-857`（面板「文件夹列表列数·横屏」）、`:609-618` | 已接 | 横屏取 `bookshelfFolderLayoutListLandscape`；横屏实测列表模式下列数 1→3 后两张分组卡横向并排（各宽 907≈2832/3）。该步进器夹取已移入回调体（1..5），实测可把非法值 -22 点回 1 | 可复跑 `grep -n "bookshelfFolderLayoutListLandscape" entry/src/main/ets/pages/BookshelfPage.ets`；手工：横屏+文件夹样式+文件夹模式「列表」→列表列数·横屏 1→3→提交→两张分组卡 `[28,619][935,971]` 与 `[963,619][1870,971]`（`land-flc3.json`、`land-flc3.jpeg`） | **要接** | bookshelfLayout |
| 首屏封面预加载列数 | `ui/main/bookshelf/BookshelfCoverPreloader.kt:261-280`（列表时 1，网格时按横竖屏取 `bookshelfLayoutGrid*`，`:278` 乘预估可见行数并夹在 `MAX_PRELOAD_BOOKS`） | `BookshelfPage.ets:20-26`（`BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS = 0` 常量与中文注释） | 已接 | 本地无封面预加载器（`grep -rn 'preload\|Preload' entry/src/main/ets` 零命中），按任务书 `:166-168` 处置为「记录为无预加载器、按 0 处理」，不新建预加载系统；封面由 `components/BookCover.ets` 各卡片自行加载。功能本身不新建，按任务书 `:200` 留 `未接`，卡点见证据包第 4 节 | `grep -rni preload entry/src/main/ets`（零命中）；`grep -n 'BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS' entry/src/main/ets/pages/BookshelfPage.ets` 可见按 0 处理落点 | **要接**（按 0 处理记录已落地，本地无预加载器） | — |
| 横竖屏取值的公共入口（`Context.bookshelfLayoutMode` / `Context.bookshelfLayoutGrid`） | `utils/ContextExtensions.kt:470-482` | — | 不适用 | 上游这两个扩展属性**全仓无调用方**——`grep -rn 'bookshelfLayoutMode\b\|bookshelfLayoutGrid\b' --include=*.kt` 除定义处只剩 `BookshelfScreen.kt:1700`/`:1705`/`:1715`/`:1716`/`:1830` 的局部变量同名遮蔽；界面侧在 `:1698-1713` 自己按 `isLandscape` 重算。属「数据层无独立界面」，被 C 块前六行消费，无独立落点 | — | — | — |

---

## D 排序与筛选

上游两处排序实现：界面侧 `data/repository/BookshelfRepository.kt:9-50 sortBooks`（6 档）与 Web 服务出口 `api/controller/BookController.kt:63-70`（4 档，见「已排除」节）。本地 `entry/src/main/ets/data/BookshelfSort.ets:25-35` 是界面侧对照实现。

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 排序方式·按阅读时间（0） | `BookshelfRepository.kt:47-48`（`else -> sortedByDescending { it.durChapterTime }`） | `BookshelfSort.ets:38-56` | 已接 | 本地六档全在 `:38-56` 一个 `switch` 内 | 选「按阅读时间」后最近读过的书排最前 | — | bookshelfLayout |
| 排序方式·按更新时间（1） | `BookshelfRepository.kt:23-24`（`latestChapterTime`） | `BookshelfSort.ets:38-56` | 已接 | 同上 | 选「按更新时间」后最近更新的书排最前 | — | bookshelfLayout |
| 排序方式·按书名（2） | `BookshelfRepository.kt:26-29`（`o1.name.cnCompare(o2.name)`） | `BookshelfSort.ets:38-56`、`:78-84`（`cnCompare`） | 已接 | 本地自己实现 `cnCompare`（`:78-84`），未用平台排序器 | 选「按书名」后按拼音序排列 | — | bookshelfLayout |
| 排序方式·手动排序（3） | `BookshelfRepository.kt:31-32`（`sortedBy { it.order }`） | `BookshelfSort.ets:38-56` | 已接 | 本地按 `order` 升序 | 长按拖动改顺序后该顺序被保留 | — | bookshelfLayout |
| 排序方式·综合排序（4） | `BookshelfRepository.kt:34-40`（`maxOf(latestChapterTime, durChapterTime)`） | `BookshelfSort.ets:38-56`、`:59-63`（`latestOrRead`） | 已接 | 本地 `latestOrRead()` 取两者较大值 | 既更新过又读过的新旧混合排列符合预期 | — | bookshelfLayout |
| 排序方式·按作者（5） | `BookshelfRepository.kt:42-45`（`author.cnCompare`） | `BookshelfSort.ets:38-56` | 已接 | 同上，按作者拼音 | 选「按作者」后同作者的书聚在一起 | — | bookshelfLayout |
| 排序方向（升 / 降） | `BookshelfRepository.kt:20`（`isDescending = sortOrder == 1`）、`:22-48` 每档末尾反转 | `BookshelfSort.ets:27`（`isDescending = sortOrder === 1`） | 已接 | 本地同样在末尾按布尔反转整个列表 | 切「降序」后顺序整体反转 | — | bookshelfLayout |
| 分组自带排序覆盖全局 | `BookshelfRepository.kt:15-19`（`group?.bookSort >= 0` 时用组内值） | `BookshelfSort.ets:26`（`group.bookSort >= 0`） | 已接 | 优先级与上游一致，`BookshelfPage.ets:147` 有同义注释 | 给某组设「按书名」后只有该组按书名排 | — | bookshelfLayout |
| 排序选项文案与档数 | `values-zh-rCN/arrays.xml:143-150`（`bookshelf_px_0..5` 六项）、`values-zh-rCN/strings.xml:328-331`、`:1566-1567` | `model/BookGroup.ets:39-47`（`BOOK_SORT_OPTIONS` 七项） | 已接 | 本地多出「-1 默认」一档（`:40`），上游数组里没有 -1；多出这一档时不改变全局选择，只表示「未覆盖」 | 分组管理面板的排序下拉里能看到 7 项 | — | bookshelfLayout |
| 隐藏没有书籍的分组·过滤时机 | `BookshelfViewModel.kt:234-241`（`hideEmptyGroupsFlow`）、`:248-277`（`:250` `if (!hide) flowOf(emptySet())`）、`:279-291`（`:290` 按 `count == 0` 收 groupId）、`:312`、`:611`（`groups.filter { it.groupId !in hiddenIds }`） | `BookshelfPage.ets:113-114`、`:118-123`（计数）、`:131-134`（选中组被隐藏时回落「全部」） | 已接 | 本地是每次渲染即时过滤，上游走 Flow 缓存；本地另有「选中分组被隐藏时回落」的保护（`:131-134`） | 删光某组的书后页签栏不再出现该组 | — | — |
| 搜索按钮优先打开搜索页面（点击 / 长按分流） | `BookshelfScreen.kt:570`、`:577`（两处手势互换）、`:1343`（`val searchFirst = uiState.settings.bookshelfSearchActionDirectToSearch`） | `BookshelfPage.ets:800-816`（`.onClick` 按字段决定 `onSearch()` 或切 `showSearch`；`.priorityGesture(LongPressGesture({duration:500}))` 两分支对调）、`:736`（字段开关） | 已接 | 单击 / 长按两分支按 `bookshelfSearchActionDirectToSearch` 互换；`onSearch` 由 `Index.ets:6714` 传 `() => this.openSearch()` | 字段 true 时单击直接进搜索页、长按进筛选态；false 时两分支对调。复跑 `grep -n -e onSearch -e priorityGesture -e showSearch entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | bookshelfLayout |
| 排序值进 UI 状态 | `ui/main/bookshelf/BookshelfUiState.kt:142-144`（`bookGroupStyle`/`bookshelfSort`/`bookshelfSortOrder` 三个 UiState 字段，由 `BookshelfViewModel.kt:673-674`、`:736` 填入） | `BookshelfPage.ets:34`（`@Prop layout`）、`entry/src/main/ets/pages/Index.ets:190`（`@State bookshelfLayout`） | 已接 | 本地不另设 UiState 镜像字段，面板与卡片都直读同一个 `BookshelfLayoutSettings` 对象 | 改布局后面板与卡片同时反映新值 | — | — |

---

## E 书架主屏（页签栏 / 快速滚动条 / 批量更新 / 空态 / 加载态）

上游 `BookshelfScreen.kt` 1872 行里与 bookshelfLayout 相关的可视元素。本块的页面骨架（搜索框、更多菜单、返回手势、滚动容器本体）归 `BOOKSHELF.md` A1，本块只列由本类别字段驱动的元素。

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 分组页签栏（分组样式 = 0） | `BookshelfScreen.kt:784`（`if (bookGroupStyle == 0 && uiState.groups.isNotEmpty())`）、`:797-804`（`AppTabRow`） | `BookshelfPage.ets:4401-4438`（`bookGroupStyle === 0` 时横排 `ShelfFilter` 宿主）、`:4966-4995`（`ShelfFilter`） | 已接 | 本地页签是自绘横向 `Scroll`，上游是 `AppTabRow`；页签栏本体不直读其它 settings 字段（上游 `:784` 读的是 UiState 的 `bookGroupStyle`）。**六条实质差距（2026-12-04 复查）见 [`bookshelf/property-diff-shelf.md`](pages/bookshelf/property-diff-shelf.md) C-12..C-17**：指示条无位移、形状 2vp 直角 vs 3dp/3dp 圆角、自加 `minWidth: 72`、盒高约 34vp vs 48dp、无 Pager 联动、未选中字重 Normal vs Medium。状态列仍记 `已接`，未改判 | 书架顶部出现横排分组页签，点切换即换组 | — | — |
| 隐藏页签时的「当前分组 + 切换分组」 | `BookshelfScreen.kt:551`（`uiState.bookGroupStyle != 0`） | `BookshelfPage.ets:728-732` | 已接 | 本地显示「当前分组：X」并给一个跳分组管理面板的入口 | 开启「隐藏分组页签」后页签栏变成一行当前组名 | — | — |
| 文件夹根视图（分组样式 = 2） | `BookshelfScreen.kt:983`（`bookGroupStyle == 2 && isRoot && ...`）、`:1023`（`if (bookshelfFolderLayoutMode == 0)`）、`:512`（`PredictiveBackHandler(enabled = bookGroupStyle == 2 && ...)`） | `pages/BookshelfPage.ets:1033-1053`（`bookGroupStyle===2 && folderViewGroup.length===0` 根层分支）；`:1008-1018`（返回入口）；`:266-289`（`getFolderGroups` / `openFolderGroup` / `backToFolderRoot`）；`components/BookGroupCard.ets` | 已接 | 根层显示分组卡片，点进分组显示该组书，返回回到根层；上游 `PredictiveBackHandler` 对应本地「‹ 返回文件夹」文字按钮（手势返回未接） | 可复跑 `grep -n "folderViewGroup" entry/src/main/ets/pages/BookshelfPage.ets`；手工：选「文件夹」→根层两张分组卡（`b5-folder-root.png`）→点进「全部」见 `titleonly-test`（`b5-folder-inside.png`）→点「‹ 返回文件夹」回根层（`b5-back.json`） | **要接** | — |
| 页签栏右端「更多分组」按钮 | `BookshelfScreen.kt:806`（`val showExpandButton = uiState.settings.shouldShowExpandButton`）、`:807-821` | `model/BookshelfLayout.ets:90`（`showBookshelfTabMenu`，即上游 `shouldShowExpandButton`）；面板 `pages/BookshelfPage.ets:1928-1930`；渲染 `:2209-2213` | 已接 | 与 A 块「显示更多分组按钮」同一字段同一渲染点；菜单体 `GroupFilterMenu()` `:1131` | 开启后页签栏右端出现下拉按钮，点开是完整分组列表 | — | — |
| 快速滚动条 | `BookshelfScreen.kt:1723`（`val showFastScroll = uiState.settings.showBookshelfFastScroller`）、`:1774`（传参）、`:1752` / `:987`（`FastScrollLazyVerticalGrid`）、`:1004`（文件夹侧） | `BookshelfPage.ets:915`（`.scrollBar(this.layout.showBookshelfFastScroller ? BarState.On : BarState.Off)`）、`:739`（字段开关） | 已接 | 本地是系统 `scrollBar`，上游的字母索引快速跳转（`FastScrollLazyVerticalGrid`）本轮未做，属增强 | 面板开「显示快速滚动条」后书架右侧出现可拖动系统滚动条；关掉消失；重启后开关值保持。复跑 `grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | — |
| 分组根目录书籍数量文字 | `BookshelfScreen.kt:1011`（`if (uiState.settings.showBookCount && !groupLocked)`） | `model/BookshelfLayout.ets:106`（`showBookCount`）；渲染 `pages/BookshelfPage.ets:2259` → `components/BookGroupCard.ets:29` | 已接 | 与 A 块「显示分组书籍数量」同一字段；锁定时不显示由 `locked` 入参另行压掉，与上游 `!groupLocked` 等价 | 开启后文件夹卡片显示「N 本」 | — | — |
| 等待更新数量 | `BookshelfViewModel.kt:1289`（`postUpBooksCount`，`:1293-1295` 关闭时返回 0） | `pages/BookshelfPage.ets:145`（`@StorageLink('tocPendingCount')`）、`:502-503`（`const waitUp = this.layout.showWaitUpCount ? this.tocPendingCount : 0; return waitUp > 0 ? `${title} (${waitUp})` : title;`） | 已接 | **复核（r348）：面板有、除面板外零消费。** **实现（r359）**：计数来源是 `TocRefreshQueue` 的 `waitUp.size + onUp.size`，经 `@StorageLink('tocPendingCount')` 主动推送，与上面「显示等待更新数量」同一份实现（一处改，两处口径一致）。**上机未验证**：无在线书，队列恒空。 | 开启后页签栏/书名末尾显示「(N)」 | — | — |
| 批量更新数量限制 | `BookshelfViewModel.kt:1114-1115`（`refreshBooks` 的 `take(limit)`）、`:1165-1166`（`upToc` 同型） | — | 未接 | 面板有（`bookshelfRefreshingLimit`，`pages/BookshelfPage.ets:1931-1937`），但除面板外零消费；本地无批量更新入口（`BookRepository.refreshToc` 只处理单本），上游两处 `take(limit)` 都没有对应物 | 设为 8 后一次批量更新只处理 8 本，其余排队 | **要接** | bookshelfLayout |
| 打开书架时自动刷新目录 | `BookshelfViewModel.kt:786`（init 里 `if (autoRefreshBook) { upAllBookToc() }`） | `pages/Index.ets:5777`（`restoreImportedBooks` 末尾调 `maybeAutoRefreshOnlineToc`）、`:5786-5798`（开关 + 一次启动门 + 候选集）、`:5806`（`refreshOnlineToc`）、`data/TocRefreshUseCase.ets:49`（单本 13 步）、`data/TocRefreshQueue.ets:43`（并发队列） | 已接 | **复核（r348）：字段在（`model/BookshelfLayout.ets:59 autoRefreshBook`）、`pages/` 与 `components/` 零命中。** **实现（r359）**：照上游搬两处触发点——`BookshelfViewModel.kt:783-789`（首次加载完成后 `upAllBookToc`，本地等价点是 `restoreImportedBooks` 末尾）与 `MainActivity.kt:411-417` 的「同一次启动只刷一次」门（本地用 `AppStorage` 布尔键 `tocAutoRefreshedForThisLaunch`，不用时间戳）。候选集=非本地且 `canUpdate !== false`（上游 `BookDao.kt:775-776`），并按 `ReadBook.kt:1813-1819` 做 10 分钟 `lastCheckTime` 节流。单本刷新照 `RefreshTocUseCase.kt:18-63` 十三步：`Book.sync` 五条保护（`BookExtensions.kt:549-566`）、`BookChapterList.kt:166-172` 五值写回、updateError 位 16、缺组自动建组；队列并发 `min(9, updateSearchThreads)`、单本失败不打断整批。**上机未验证**：模拟器书架只有本地 txt 书，候选集为空。 | 开启后每次进书架自动拉一遍所有书的目录 | — | — |
| 记住上次所在分组 | `BookshelfViewModel.kt:110`、`:734`、`:763-764`（读 `saveTabPosition`）、`:955`（`changeGroup` 写回） | `BookshelfPage.ets:59`（`@Prop @Watch('onLayoutChanged') layout`）、`:126-128`（`aboutToAppear`）、`:132-141`（`onLayoutChanged` 读 `layout.saveTabPosition` 并设 `selectedFilter`）、`:143-148`（`selectGroup` 写回并 `await onSaveLayout`）、`:293` / `:844`（页签点击改走 `selectGroup`） | 已接 | 落盘键 `bookshelfSelectedGroupId`（对齐 `PreferKey.kt:73`）；`@Watch` + `aboutToAppear` 双保险应对 `Index.ets:700-704` 的异步恢复；`tabPositionRestored` 防写回覆盖 | 切到「本地未分组」→ `aa force-stop io.legado.harmony` → `aa start` 重进书架，页签仍停在「本地未分组」；`uitest dumpLayout` 读页签选中态。复跑 `grep -n -e saveTabPosition -e selectGroup -e onLayoutChanged entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | — |
| 加载中对话框 | `BookshelfScreen.kt:1575-1602`（`if (uiState.isLoading)` → `AppCircularProgressIndicator`） | `pages/BookshelfPage.ets:2543-2560`（`if (this.busyText.length > 0)` 全屏遮罩），`@State busyText` `:270` | 已接 | 本地不走 `CustomDialog`（全仓零先例），改成页面内遮罩：`LoadingProgress().width(40)` + `#66000000` 底 + `hitTestBehavior(HitTestMode.Block)` 吃掉穿透点击，**不可取消**（与上游对话框同语义，代码注释 `:2557-2560` 记了实测穿透坑）；触发点 `:2099`（导入）与 `:2109`（更新目录） | 导入大文件时出现全屏加载遮罩且点不掉 | — | — |
| 空态文案与表情切换 | `BookshelfScreen.kt:1670-1693`（`:1684-1693` 空态，`:1680` `bookshelf_empty_global_search` 为搜索无结果态） | `BookshelfPage.ets:788-799` | 已接 | 本地 7 个表情可点换（`:791-794`），三种文案（`:795-796`） | 清空书架后显示表情与提示，点表情可换一个 | — | — |
| 空态里的「全局搜索」按钮 | `BookshelfScreen.kt:1675-1683`（`:1673` `if (uiState.isSearch)`） | `BookshelfPage.ets:942-946`（`searchQuery` 非空且无匹配时空态加按钮，`.onClick(() => this.onSearch())`） | 已接 | 按钮走 `Index.ets:6714` 传入的 `onSearch`（`AppRoute.SEARCH`）；本地空态文案切换保留 | 书架内搜索框输入无匹配词 → 空态出现「全局搜索」按钮 → 点它跳到全局搜索页。复跑 `grep -n -e onSearch -e '全局搜索' entry/src/main/ets/pages/BookshelfPage.ets` | **要接** | — |
| 分页惰性渲染 | `BookshelfScreen.kt:1669`（`!isCurrentPage` 时直接 return） | `pages/BookshelfPage.ets:2281`（`LazyForEach(this.bookshelfData, …)`）+ `:2490`（`.cachedCount(6)`） | 已接 | 上游是按分组页签跳过非当前页；本地只有一个分组视图，等价物是 `LazyForEach` 只建视口内 + cachedCount 的项（`ForEach` 是首帧全量建），注释 `:2280` 记了这层对应 | 非当前视口的书不参与渲染，滚动不掉帧 | — | — |

---

## F 字段全集与备份链路

| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 书架设置字段全集（51 字段） | `domain/model/settings/BookshelfSettings.kt:6-56`（51 个 `val`，首 `bookGroupStyle` `:6`、末 `saveTabPosition` `:56`） | `entry/src/main/ets/model/BookshelfLayout.ets:7`-`:115`（`interface BookshelfLayoutSettings` 共 53 字段，`:9` 起连续到 `:114`） | 已接 | 上游 51 个 `val` 本地全部存在：50 个同名直取，`shouldShowExpandButton`（上游 `:25`）本地改名 `showBookshelfTabMenu`（本地 `:90`，备份写出 `data/BackupRepository.ets:947` 与读入键组 `:2229` 仍用上游键名）；本地另有 2 个字段不出自该结构——`customTagColorsJson`（`:112`）、`enableCustomTagColors`（`:114`），对应上游 `PreferKey.customTagColors` 单键，落盘仍写 `customTagColors` 原键名（`data/BookshelfLayoutRepository.ets:205`/`:206`）。51 个字段各自有没有面板与渲染消费不属本行判定，见 `:92`/`:99`/`:199`/`:200`/`:201` 各行 | 数 `interface BookshelfLayoutSettings` 字段数为 53，去掉 `customTagColorsJson`/`enableCustomTagColors` 后 51，与上游 51 个 `val` 一一对应；复跑 `python <workspace>/tmp/_k19.py`，输出 `missing: []` 与 `local extra: ['customTagColorsJson', 'enableCustomTagColors', 'showBookshelfTabMenu']`（r327 时代的 `sllines.py` 基数是 13 字段，已过时） | **要接** | — |
| 字段名 ↔ 偏好键字符串的对应 | `constant/PreferKey.kt:58`（`bookshelfLayout`）、`:59`（`bookshelfLayoutModePortrait = "bookshelfLayoutPortrait"`）、`:60`（`bookshelfLayoutModeLandscape = "bookshelf_layout_landscape"`）、`:72`（`saveTabPosition`）、`:73`（`bookshelfSelectedGroupId`）、`:146`（`autoRefresh = "auto_refresh"`） | `entry/src/main/ets/data/BookshelfLayoutRepository.ets:42-43`（读）、`:78`（写）、`:114-115`（merge）、`:142`（toAndroidValues） | 已接 | 本地 `bookshelfLayoutModePortrait` 落盘的键名是 `'bookshelfLayoutPortrait'`（无 `Mode`），与上游 `PreferKey.kt:59` 的字符串值一致；本地无 Landscape / `auto_refresh` / `bookshelfSelectedGroupId` 三个键 | 导出备份后 config.xml 里是 `bookshelfLayoutPortrait` 而不是字段名 | — | bookshelfLayout |
| 设置对象 ↔ 偏好读写网关 | `data/repository/BookshelfSettingsRepository.kt:34-89`（`toBookshelfSettings`）、`:91-143`（`toPrefMap`，`:141` `PreferKey.autoRefresh to autoRefreshBook`、`:142` `bookshelfSelectedGroupId to saveTabPosition`） | `entry/src/main/ets/data/BookshelfLayoutRepository.ets:30-66`（`load`）、`:69-93`（`save`，`:74-86` 13 个 `store.put`、`:87` `flush()`）、`:101-133`（`mergeFromAndroidValues`）、`:136-152`（`toAndroidValues`） | 已接 | 本地 13 键全部双向落盘；上游 `saveTabPosition` 实际写的是 `bookshelfSelectedGroupId` 键（`:142`），本地无此键 | 改任一布局项后杀进程重进仍在 | — | bookshelfLayout |
| 上游兼容层（`@Deprecated` 转发） | `ui/config/bookshelfConfig/BookshelfConfig.kt:6`（`@Deprecated`）、`:9-45`（`get()` 逐字段转发到 settings 网关） | — | 不适用 | 上游的历史兼容层，为旧代码保留同名取值；本地新仓库没有需要兼容的历史键，属「数据层无独立界面」，被上方「设置对象 ↔ 偏好读写网关」行消费 | — | — | — |
| 上游兼容取值（AppConfig 的 4 个同名属性） | `help/config/AppConfig.kt:89-92`（`bookshelfLayoutModePortrait`/`ModeLandscape`/`GridPortrait`/`GridLandscape`）、`:98`（`autoRefreshBook = other.autoRefresh`） | — | 不适用 | 同上，是 `AppConfigStore` 上的转发属性，无界面；落点同上 | — | — | — |
| 备份写出：39 键类别清单 | `help/storage/BackupConfig.kt:319-359`（`:320` `bookshelfLayout` 类别键本身，`:321-358` 其余 38 个字段键） | `entry/src/main/ets/data/BackupRepository.ets:682`-`:721`（`:682` 门控、`:684`-`:720` 共 37 个 `upsertAndroidPreference` 调用、`:721` 落盘） | 已接 | 本地写出 37 键（`:684 bookshelfSort` 起、至 `:720 bookshelfRefreshingLimit`），上游该类别 38 个字段键 | 导出备份，config.xml 里能看到这 37 个键 | — | bookshelfLayout |
| 备份读入：按类别取键 | `help/storage/Backup.kt:258`（`val configMap = AppConfigStore.preferences.asMap()`）、`:262`、`:285`（`saveTabPosition` 相关导出） | `entry/src/main/ets/data/BackupRepository.ets:1779`-`:1816`（`restoreBookshelfLayout` 定义 `:1779`：`:1793`-`:1798` 25 个整数键、`:1805`-`:1806` 13 个布尔键、`:1813` 读 `bookshelfSelectedGroupId`、`:1816` 落 `BookshelfLayoutRepository.mergeFromAndroidValues`） | 已接 | 本地读入 38 键（25 整数 + 13 布尔）+ `bookshelfSelectedGroupId`；仍缺 `bookshelfLayout` 与 `bookshelfShowTag`/`bookshelfShowCustomTags`/`bookshelfShowSourceTags`/`bookshelfShowWordCount` 四个展示开关 | 把 Android 的 config.xml 恢复进本地，改过的布局项生效 | — | bookshelfLayout |
| 该类别自身可被忽略（`ignoreBookshelfLayout`） | `help/storage/BackupConfig.kt:413`（`keyIsNotIgnore`）、`:420`/`:432`（`bookshelfPrefKeys.contains`）、`:449`（`val ignoreBookshelfLayout: Boolean`）、`:468`（`val backupIgnoreBookshelfLayout: Boolean`） | `entry/src/main/ets/data/BackupRepository.ets:1787`（`if (ignoredCategories.includes('bookshelfLayout'))`）、`:424`-`:438`（`preferenceKeysByCategory.bookshelfLayout` 39 键）、写出侧门控 `:682` | 已接 | 本地恢复侧按类别名整体跳过；写出侧同样按类别开关跳过 | 勾掉「书架布局」类别后导出，config.xml 里没有这 37 个类别键（`bookGroupStyle`/`hideEmptyGroups` 等无条件键仍在，见下一行） | — | bookshelfLayout |
| `bookGroupStyle` / `hideEmptyGroups` 的备份归类 | `constant/PreferKey.kt:13`、`:14`（两个键存在，但**不在** `help/storage/BackupConfig.kt:319-359` 的 39 键内） | `entry/src/main/ets/data/BackupRepository.ets:424`-`:438`（`preferenceKeysByCategory.bookshelfLayout` 39 键，两键不在其中）、`:674`-`:680`（类别开关 `if` 块**之前**的无条件写出块 `unconditionalText`，两键在 `:675`/`:676`、`:680` 落盘）；读入侧 `:1793`-`:1806` 仍按 `integerKeys` / `booleanKeys` 读回 | 已接 | 两键改为无条件写出，走上游 `keyIsNotIgnore` 的 `else -> true`，不受任何类别开关控制；类别数组余 39 键，`preferenceKeysForCategory` / `categoryOptions` 引用不变 | 导出备份时取消勾选「书架布局」类别，`config.xml` 仍含 `bookGroupStyle` 与 `hideEmptyGroups` 两项。复跑 `grep -n -e unconditionalText -e bookGroupStyle -e hideEmptyGroups entry/src/main/ets/data/BackupRepository.ets` | **要接** | — |

**字段差集（上游 51 − 本地 13 = 38 个名字，按块归属）**

| 缺失字段 | 上游声明行 | 归属块 | 备注 |
| --- | --- | --- | --- |
| `showUnread` | `BookshelfSettings.kt:10` | B | 未读角标 |
| `showUnreadNew` | `:11` | B | 新章节红点 |
| `showTip` | `:12` | B | 书籍类型标签 |
| `showBookCount` | `:13` | E | 分组本数 |
| `showLastUpdateTime` | `:14` | B | 更新时间文字 |
| `showBookIntro` | `:15` | B | 列表详情总开关 |
| `bookshelfShowIntro` | `:16` | B | 简介文字 |
| `bookshelfShowTag` | `:17` | B | 标签行 |
| `bookshelfShowCustomTags` | `:18` | B | 标签内容·用户标签 |
| `bookshelfShowSourceTags` | `:19` | B | 标签内容·书源分类 |
| `bookshelfShowWordCount` | `:20` | B | 标签内容·字数 |
| `bookshelfShowLatestChapter` | `:21` | B | 最新章节行 |
| `bookshelfIntroMaxLines` | `:22` | B | 简介行数 |
| `showWaitUpCount` | `:23` | E | 等待更新数 |
| `showBookshelfFastScroller` | `:24` | E | 快速滚动条 |
| `shouldShowExpandButton` | `:25` | E | 页签栏更多按钮 |
| `bookshelfRefreshingLimit` | `:26` | E | 批量更新限制 |
| `bookshelfLayoutModeLandscape` | `:29` | C | 横屏布局模式 |
| `bookshelfLayoutGridLandscape` | `:30` | C | 横屏网格列数 |
| `bookshelfLayoutListLandscape` | `:32` | C | 横屏列表列数 |
| `bookshelfFolderLayoutModePortrait` | `:33` | C | 文件夹竖屏模式 |
| `bookshelfFolderLayoutGridPortrait` | `:34` | C | 文件夹竖屏网格列数 |
| `bookshelfFolderLayoutModeLandscape` | `:35` | C | 文件夹横屏模式 |
| `bookshelfFolderLayoutGridLandscape` | `:36` | C | 文件夹横屏网格列数 |
| `bookshelfFolderLayoutListPortrait` | `:37` | C | 文件夹竖屏列表列数 |
| `bookshelfFolderLayoutListLandscape` | `:38` | C | 文件夹横屏列表列数 |
| `bookshelfGridLayout` | `:39` | A / B | 网格样式三档 |
| `bookshelfLayoutCompact` | `:40` | B | 紧凑模式 |
| `bookshelfListCoverCenter` | `:41` | B | 列表封面居中 |
| `bookshelfListIntroBelowContent` | `:42` | B | 简介位置 |
| `bookshelfShowDivider` | `:43` | B | 列表分隔线 |
| `bookshelfCardColor` | `:48` | B | 日间卡片底色 |
| `bookshelfCardColorDark` | `:49` | B | 夜间卡片底色 |
| `bookshelfGroupListStyle` | `:50` | B | 分组列表样式 |
| `bookshelfGroupCoverCount` | `:51` | B | 分组横排封面数 |
| `bookshelfSearchActionDirectToSearch` | `:54` | D | 搜索点击分流 |
| `autoRefreshBook` | `:55` | E | 进书架自动刷目录 |
| `saveTabPosition` | `:56` | E | 记住上次分组 |

反向（本地有、上游无）：未查到。本地 13 个字段名在上游 `BookshelfSettings.kt:6-56` 均能按同名找到。

---

## 已排除（接触面内有命中、但不属于本类别界面）

关键词实测命令：`grep -rlE "<关键词>" app/src/main/java --include='*.kt'`（关键词见 `docs/parity/KEYWORDS.md` 的 bookshelfLayout 行），命中 24 个 `.kt`。以下 11 个不映射到本表任何一行，逐条给理由：

| 文件 | 命中内容 | 排除理由 |
| --- | --- | --- |
| `api/controller/BookController.kt` | `:63-70` `when (bookshelfGateway.currentSettings.bookshelfSort)` 四分支（1 更新时间 / 2 书名 / 3 手动 / else 阅读时间） | Web 服务与外部插件的取书架出口，**不是界面**：返回 `ReturnData` 给 HTTP 调用方，屏幕上没有对应的可视元素。界面侧排序见 D 块 `BookshelfRepository.kt:9-50`，本文件只覆盖其中 4 档。属「数据层无独立界面」 |
| `ui/rss/article/RssSortRouteScreen.kt` | `:58`、`:94` `shouldShowExpandButton` | RSS 文章排序页复用同名布尔控制「展开排序菜单」，与书架布局无关；字段同名但语义不是书架页签栏那个按钮。该界面归 RSS 类别的表 |
| `ui/rss/article/RssSortScreen.kt` | `:83`、`:268` `shouldShowExpandButton` | 同上 |
| `ui/rss/article/RssSortViewModel.kt` | `:32-33` `shouldShowExpandButton` | 同上 |
| `ui/book/manage/BookshelfManageScreenViewModel.kt` | `:113-114`、`:455`、`:483` `bookshelfSort` / `bookshelfSortOrder` | 书籍管理页（多选/批量编辑）自己的排序状态，读的是同一对偏好键但界面是管理页；归书籍管理块，不属书架主屏 |
| `ui/config/bookshelfConfig/BookshelfManageScreenConfig.kt` | `:14`、`:18-19` `bookshelfSort` / `bookshelfSortOrder` | 同上，书籍管理页的配置定义 |
| `ui/config/themeConfig/ThemeConfig.kt` | `:50` `autoRefreshBook` | 上游把 `auto_refresh` 键放在主题/其它配置页的键组里读取；界面是配置页，属 `themeConfig` 类别（见 `docs/parity/ZIP-THEME.md`）。书架侧对 `autoRefreshBook` 的消费见 E 块「打开书架时自动刷新目录」 |
| `ui/book/info/BookInfoScreen.kt` | `:1706` 注释里的 `showBookIntro` | 命中位置是**代码注释文字**，无取值、无渲染 |
| `data/repository/ThemePackageSettingsRepository.kt` | `:76-77`、`:219-220` `bookshelfCardColor` / `bookshelfCardColorDark` | 主题包导入导出时搬运这两个颜色键；界面是主题管理页，属 `themeConfig` 类别（见 `docs/parity/ZIP-THEME.md`）。本表 A/B 块已按「`bookshelfLayout / themeConfig`」跨类标注这两键的书架侧消费 |
| `domain/model/settings/ThemeExportData.kt` | `:62-63` `bookshelfCardColor` / `bookshelfCardColorDark` | 同上的数据类承载 |
| `helper/storage/Backup.kt`（`help/storage/Backup.kt`） | `:262`、`:285` `saveTabPosition` | 备份导出侧把「上次所在分组」随 config.xml 一起带走；属 E 备份恢复块的既有覆盖（`docs/BACKUP-RESTORE.md`），无独立界面。书架侧对 `saveTabPosition` 的消费见 E 块「记住上次所在分组」 |

---

## 覆盖证明

命令：

```
bash scripts/upstream-surface.sh --coverage bookshelfLayout docs/parity/ZIP-BOOKSHELF-LAYOUT.md "$WORKSPACE/legado-with-MD3"
```

跑法与结果（r327 当轮实测）：

```
类别：bookshelfLayout
关键词：bookGroupStyle|hideEmptyGroups|bookshelfSort|showUnread|...|saveTabPosition（38 项，见 KEYWORDS.md 第 67 行）
表格：docs/parity/ZIP-BOOKSHELF-LAYOUT.md
上游接触面：24 个 .kt 文件（其中界面白名单 0 个）

已分配（基名在表格中出现）：24
未分配：0

结论：覆盖证明通过（24 / 24 全部已分配）。
```

24 个文件里 13 个映射到 A–F 某一行（`BookshelfSettings`、`BookshelfConfigSheet`、`BookItem`、`BookshelfScreen`、`BookshelfViewModel`、`BookshelfUiState`、`BookshelfCoverPreloader`、`BookshelfSettingsRepository`、`PreferKey`、`BackupConfig`、`ContextExtensions`、`BookshelfConfig`、`AppConfig`），11 个在本表「已排除」节逐个给理由。两处相加等于 24，与 KEYWORDS.md 记的命中数一致。

关键词从旧三词（10 个文件）换成本表这 38 项前缀名（24 个文件），差集里包含 `ui/main/bookshelf/BookItem.kt`（1090 行，卡片主渲染器）、`ui/main/bookshelf/BookshelfViewModel.kt`（1436 行）、`ui/main/bookshelf/BookshelfUiState.kt`（186 行）—— 旧关键词漏掉整个卡片渲染层与 ViewModel，这是换关键词的直接原因。

## 交叉引用

- 界面全量盘点：[BOOKSHELF.md](BOOKSHELF.md) A1（书架主屏与卡片）、A2（书架设置面板）
- 关键词与命中数：[KEYWORDS.md](KEYWORDS.md) 的 bookshelfLayout 行
- ZIP 总账与兼容度：[STATUS.md](STATUS.md)
- 备份恢复分档：[BACKUP-RESTORE.md](../BACKUP-RESTORE.md)
- 未接行登记与补法：[KNOWN-ISSUES.md](../KNOWN-ISSUES.md) 的「书架布局行登记」
