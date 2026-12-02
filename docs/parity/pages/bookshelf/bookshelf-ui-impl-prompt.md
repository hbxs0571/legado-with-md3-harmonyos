# 书架（Bookshelf）系列 UI 实现任务书 —— 逐属性对照 + 分批落地

## 一、这份任务书是什么

它让执行方**按上游逐属性重建书架系列的界面**，顺序分三段，不许交叉：

1. **先出对照表并复查** —— 六份表全部写完，再回源核对一遍；这一段不改任何代码。
2. **再按表实现界面** —— 批 1–5，逐批改代码、构建、提交。
3. **最后解决后端** —— 批 6，先建动作台账，再修纯逻辑偏差，每条配数据断言。

对照表不是交付物，是**证据链**。但也不是可以跳过的中间步骤：**没有表就改代码，等于又回到「凭印象抽样比对」，抽样一定漏项，漏掉的项要等下一轮才发现。**

**核心方法（用户指定）**：照 `N:/HarmonyProjects/tmp/booksource-uicheck/property-diff-list.md` 的形状做**逐属性对照表**，边查边写、增量追加。每查实一个属性就追加一行，不攒到最后一次性写。

### 1.1 做这六批

| 批 | 范围 | 本地主体 | 上游主体 |
| --- | --- | --- | --- |
| 1 | 书架主页面（顶栏 / 工具栏 / 网格容器 / 空态 / 选择态 / 滚动折叠） | `pages/BookshelfPage.ets` 3009 行 | `BookshelfScreen.kt` 1872 + `BookshelfUiState.kt` 186 |
| 2 | 书籍卡片（网格态 / 列表态 / 封面 / 角标 / 进度 / 私密锁定 / 简介） | `pages/BookshelfPage.ets` 内联书卡（约 `:2640`–`:2720` 区段） | `BookItem.kt` 1090 + `BookShelfItem.kt` 134 |
| 3 | 分组（分组卡 / 分组管理页 / 建组改面板） | `components/BookGroupCard.ets` 144 + `pages/BookshelfManagePage.ets` 1037 | `GroupManageSheet.kt` 377 + `GroupManageBottomSheet.kt` 357 + `BookGroupUi.kt` 27 |
| 4 | 书架配置面板（显示模式 / 列数 / 封面样式 / 标签 / 排序） | `pages/BookshelfPage.ets:1925` 起 | `BookshelfConfigSheet.kt` 742 |
| 5 | 书籍详情页（封面区 / 简介 / 动作组 / 目录 / 阅读记录 / 删除） | `pages/BookInfoPage.ets` 1624 | `BookInfoScreen.kt` 2479 + `BookInfoSheets.kt` 297 + `BookInfoReadRecordSheet.kt` 167 + `ShelfDeleteSheet.kt` 182 |
| 6 | **后端动作与行为偏差（台账 + 修复 + 数据断言）** | `data/BookRepository.ets` 3897 + `data/BookGroupRepository.ets` 562 + `data/BookshelfSort.ets` 85 + `data/BookshelfLayoutRepository.ets` 433 + `data/BookshelfListTransfer.ets` 137 + `data/ReadRecordRepository.ets` 1373 | `BookshelfViewModel.kt` 1436 的 30 个 public fun + `BookInfoViewModel.kt` 2164 |

批 1–5 是界面重建。**批 6 是后端层**，做法不是「从零移植」——先认清一个事实：本地数据层是齐的。`data/BookRepository.ets` 3,897 行、`data/BookGroupRepository.ets` 562 行（18 个对外方法：`getAll` / `getVisibleUserGroups` / `load` / `migrateFromPreferences` / `importAndroidFile` / `add` / `addWithDraft` / `updateSettings` / `setCover` / `chooseCover` / `clearCover` / `move` / `rename` / `setVisible` / `remove` / `namesFromMask` / `maskFromNames` / `loadLegacy`）、`data/BookshelfSort.ets` 85、`data/BookshelfLayoutRepository.ets` 433、`data/BookshelfListTransfer.ets` 137、`data/ReadRecordRepository.ets` 1,373。

所以后端的问题多半不是「没写」，而是**写了、但行为和上游不一样**。批 6 就是把这个「不一样」逐条揪出来并修掉，每条配一条可复现的数据断言（不靠看界面）。详见 1.3。

### 1.2 不做这七件

1. **不改 `docs/parity/` 任何一张表**。那是机器台账，`scripts/parity-rows.py` 直接解析；改了会立刻破 `1226` 这个数。批 6 的台账写在 `tmp/` 下，不进仓库。
2. **不动 `components/BookCard.ets`**。它 54 行、**全仓零 import**（`grep -rn "BookCard'" entry/src/main/ets` 无输出），是死代码。批 2 的落点是 `BookshelfPage.ets` 里的内联书卡，不是这个文件。
3. **不动书源系（`ProfileSubPages.ets` 的书源区段）、`BookSourceEditPage.ets`、`BookSourceDebugPage.ets`、`SourceLoginPage.ets`**。那是另一批任务的属地。
4. **不实现 AI 自动分组**（上游 `AiAutoGroupSheet.kt` 734 + `AiAutoGroupViewModel.kt` 500 + `AiAutoGroupContract.kt` 119 = 1,353 行）。本地 `AutoGroup` 全仓 0 命中。它依赖在线 AI 服务，不在本次六批范围，只在该批对照表里留一行「不在本任务书范围」。
5. **不连设备**（除非某批的验收明文要求）。界面属性对照靠读代码即可。
6. **不改字号 / 行高令牌**。全部走 `components/typography/TypographyTokens.ets` 现有常量。
7. **不新增上游没有的视觉值**。上游没有的圆角、间距、色值一律不加。

### 1.3 后端为什么不能只列表，以及怎么断言

你说「后端的功能肯定有些问题存在的，肯定是要修复的」。对，而且问题形态和界面完全不同：

- **界面问题看得出** —— 圆角 12 和 16 肉眼可分，一属性一行就能定。
- **后端问题看不出** —— 排序存没存、分组归属对不对、进度回没回写，界面上只表现为「重启后顺序变了」「切分组书没了」，很难定位到具体哪一行。

所以后端必须换验收手段：**不看界面，看数据。**

三种断言，按代价从低到高，每个 ⚠ 条目至少配一种：

**A. 静态公式对照**（不需要设备，最便宜）：把上游公式抄出来，对照本地实现手算两三个 case。例：上游 `BookshelfViewModel.saveBookOrder`（`:1059`）vs 本地 `data/BookRepository.ets:1794` 的「倒序时 maxOrder - index，否则 index + 1」。

**B. prefs 断言**（要设备，快）：

```bash
hdc shell 'cat /data/app/el1/bundle/public/io.legado.harmony/preferences/<文件名>'
```

拿到的 XML 就是真相。适合布局设置、排序方式这类键值。

**C. 数据库断言**（要设备，慢但最硬）：

```bash
hdc file recv /data/app/el1/bundle/public/io.legado.harmony/databases/legado.db tmp/legado.db
python -c "import sqlite3; c=sqlite3.connect('tmp/legado.db'); print(c.execute('select bookUrl, `order` from books order by `order`').fetchall())"
```

适合书籍 `order` 值、分组归属、阅读记录时间线。**这是唯一能证明「排序真的持久化了」的手段。**

命令和输出原文贴进报告。**只写「已修」不贴断言输出的，不算修完。**

## 二、起点

```bash
cd N:/HarmonyProjects/legado-with-md3-harmonyos
git log -1 --format='%h %ad %s' --date=format:'%m-%d %H:%M'
git status --short | head -20
```

上游基准：`N:/HarmonyProjects/legado-with-MD3`（HEAD `bba5c64`，2026-10-26）。注意它**早于上游 core/comic 拆包**（最新发布 3.26.30 是 2026-11-19），对标对象是**基础包 core**，判据写在 `docs/PROJECT.md` 的「对标对象」一节。

开工前先跑 `git status --short`，把结果原样抄进报告。**本仓库长期有并发会话在同一工作区改文件**，你只许动你这一批点名的文件；提交一律用 `git commit -- <路径列表>` 的 pathspec 形式，不碰共享暂存区。

## 三、你的产出

### 3.1 阶段 A：出对照表 + 复查（**不改代码**）

六份表全部写完 —— `property-diff-shelf.md`（批 1）、`property-diff-card.md`（批 2）、`property-diff-group.md`（批 3）、`property-diff-config.md`（批 4）、`property-diff-bookinfo.md`（批 5）、`action-diff-backend.md`（批 6 的第一、二节，即动作台账）—— 再按 4.5 回源复查一遍，复查记录追加在每份表末尾。

**这一段一个 `.ets` 都不许改。** 判据：

```bash
git status --short -- entry/src/main/ets   # 输出必须为空
```

阶段 A 做完，向用户报一次：六份表的路径 + 各自行数 + `⚠` 总数 + 复查修正了几处。**报完继续往下做，不要停着等批准**（除非用户说「等我看完再改」）。

### 3.2 阶段 B：按表实现（批 1–5）

拿阶段 A 确认过的 `⚠` 清单逐批改代码。每批一次提交、一次构建。

判据：`git show --stat <本批提交> -- entry/src/main/ets` **输出非空**，且行数变化不是 0。构建日志末行 `BUILD SUCCESSFUL` 原文贴进报告。

### 3.3 阶段 C：后端（批 6）

按台账第三节改 `entry/src/main/ets/data/` 下的文件，每条配一条断言（12.6）。

判据：`git show --stat <提交> -- entry/src/main/ets/data` 输出非空；台账第三节每行都有断言输出原文。**一条 `data/` 都没改的批 6 视为未完成** —— 台账本身不产生任何行为变化。

### 3.4 三段的顺序不许调

先表后码。**表没复查完就动代码，等于用没核过的结论去改界面**——这类错误改完之后更难发现，因为代码已经「看起来对了」。

## 四、方法论：逐属性对照表怎么写

### 4.1 表头与结论符号（照抄，不要自创）

**行号和代码原文，两边都要。** 只写行号不贴原文，回查时还得再打开文件；贴上原文，任何结论当场能核。原文截到能看懂为止，不用整段贴。

```markdown
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

结论只用这五个符号：

| 符号 | 含义 | 什么时候用 |
| --- | --- | --- |
| ✓ | 一致 | 两边数值/结构相同，或差异小到不影响呈现 |
| ⚠ | 真差距 | 本地确实和上游不一样，需要改 |
| ⚠* | 轻微 | 差异存在但影响很小，可留可改 |
| ❓ | 待确认 | 你查到一半拿不准，或需要上机才能定 |
| 🚫 | 平台限制 | ArkUI/SDK 确实没有对应能力，附 SDK 声明文件与行号 |

**`⚠` 必须能落到具体改法**。写不出「改成什么」的，降级为 `❓`。

### 4.2 增量写入：查实一项，追加一行

不要在脑子里攒一批再整份重写。每查实一个属性，用一个小脚本追加：

```python
# append01.py —— 每片一个脚本，编号递增，绝不覆盖已有内容
P = 'N:/HarmonyProjects/tmp/bookshelf-uicheck/property-diff-shelf.md'
ROWS = [
    '| 标题栏高度 | `BookshelfScreen.kt:234` `TopAppBarDefaults...` | `BookshelfPage.ets:NNNN` `.height(...)` | ✓ |',
]
with open(P, 'a', encoding='utf-8', newline='') as f:
    for r in ROWS:
        f.write(r + chr(10))
```

**为什么要这样**：对话上下文会被压缩，攒到最后一次写，压缩一发生证据就没了。追加式写入让每一行都立刻落盘，压缩后只要读文件就能接着干。**这是本任务书存在的理由，不是可选风格。**

已有同类样例可参考：`tmp/booksource-uicheck/append10.py` … `append16.py`。

### 4.3 一行都不能省的四个字段

1. **上游行号 + 代码原文**：`文件:行号` 后跟那一行的代码片段。文件写全名（`BookItem.kt`，不是 `BookItem`）。行号必须**当场 grep**，不许抄本文。
2. **本地行号 + 代码原文**：同上。`BookshelfPage.ets` 行号会因你的改动而漂移——**每改一次就重取一次**。
3. **结论符号**：只许用 4.1 那五个。
4. **粒度**：一行只放**一个用户可感知的属性**，不放「整体一致」这种判断。

粒度按这个拆法（一个控件的八行，比一行「基本一致」有用得多）：

**不要这样写**：

```
| 调试页 chip | `BookSourceDebugScreen.kt:120` | `BookSourceDebugPage.ets:340` | ⚠ |
```

**要这样写**：

```
| 引擎分支 | `BookSourceDebugScreen.kt:128` `if (item.engine)` | `BookSourceDebugPage.ets:206` `if (this.engine)` | ✓ |
| 未选底 | `:132` `surfaceContainerLow` | `:214` `.backgroundColor(this.surfaceLow)` | ⚠ |
| 选中底 | `:133` `secondaryContainer` | `:218` `.backgroundColor(this.themeColorSecondaryContainer)` | ✓ |
| 未选字色 | `:136` `onSurfaceVariant` | `:220` `.fontColor(this.onSurfaceVariant)` | ✓ |
| 选中字色 | `:137` `onSecondaryContainer` | `:222` `.fontColor(this.onSecondaryContainer)` | ✓ |
| 勾图标 | `:139` `Icons.Rounded.Check` | `:225` `AppGlyph({ name: 'check' })` | ✓ |
| 字重字号 | `:141` `labelLarge` | `:227` `.fontSize(LABEL_LARGE)` | ✓ |
| 渐变边缘 | `:145` `Brush.horizontalGradient(...)` | 无 | ⚠ |
```

一个控件有几个可感知属性就几行。八行不算多，**一行「基本一致」才是漏项的根源**。

### 4.4 分区组织

每份对照表按视觉区域分节（`## A. 顶栏`、`## B. 工具栏`……），节标题下再放表。**分节是为了让后来的人能只读一节就改一处**，不是排版好看。各批的分区骨架见对应批次。

### 4.5 写完一批表，回源复查一遍，再动代码

这是最后一道关，不能省。做法：把表里每个 `⚠` / `⚠*` / `❓` 行重新打开上游源码，逐条核三件事：

1. **行号还对吗** —— 上游仓库没变，但你抄的时候可能跳行；
2. **那句话成立吗** —— 「上游是 X」，源码真是 X 吗；
3. **本地那一侧的行号还对吗** —— 别的改动会让它漂。

**实测教训**：同类工作里复查一次抓出三处推导错误 —— 把 M3 chip 的 label 误判成 `bodyMedium`、选中色没拿到 token 源确证、80% 高度归因写错文件。**过了复查还错，就会被带进代码里，改完更难发现，因为代码已经「看起来对了」。**

复查发现的错误**不删行**，改结论并在该行末尾备注：

```
| … | … | … | ⚠ ← 复查修正：原判 bodyMedium，实为 labelLarge（Typography.kt:198） |
```

错误留着，因为它说明这一处容易误判，后来的人会再犯。

每份表末尾加一节：

```markdown
## 复查记录（阶段 A 结束前填）
- 复查日期：
- 修正处数：N
- 逐条：行号 → 原判 → 实为
```

## 五、通用规矩（六批都要守）

1. **还原口径**：上游有对应位置的，按上游逐处还原；上游没有的，本地也不要有。数值/结构拿不准时以**上游基础包实际呈现**为准，不以 M3 规范为准。
2. **行号现取**：本文所有行号是 2026-11-22 22:40 左右实测值，`BookshelfPage.ets` 正在被并发会话改动，**开工时重取**。
3. **只用令牌**：字号走 `TypographyTokens`，圆角/间距优先用 `components/UiTokens.ets` 里已有常量；确实缺的去上游找对应写法，不要自造。
4. **点名文件 + 提交**：每批只改自己点名的文件，做完 `git commit -- <路径>` 一次。见第十节硬约束。
5. **构建**：需要时用下面这条（`JAVA_HOME` / `DEVECO_SDK_HOME` 缺了会报错）：

```bash
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
node 'C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js' \
  --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

**构建必须 `danger-full-access` 沙箱**（不加报 `spawn EPERM`）。`hdc` 不需要提权。

6. **设备**：要上机先 `bash scripts/emu.sh who`，锁空再 `bash scripts/emu.sh claim --session <你的名字> --for '<用途>'`，用完 `release`。**检测到别的对话持锁就等，不要抢。**

## 六、第 0 步：复算本文给的现状

下表是 2026-11-22 22:35–22:43 的实测值。**跑一遍，对不上的以你跑出来的为准，并在报告里写「本文写 X，实测 Y」。**

| # | 项 | 本文写 | 复算命令 |
| --- | --- | --- | --- |
| 1 | `BookshelfPage.ets` 行数 / struct 数 | 3009 / 2 | `wc -l < entry/src/main/ets/pages/BookshelfPage.ets`；`grep -c '^@Component'` |
| 2 | `BookshelfPage.ets` 里 `Text(` / `.onClick(` / `bindSheet(` | 102 / 53 / 1 | `grep -c 'Text('` 等，注意 `Text(` 会把 `TextInput(` 也算进去，需人工剔除 |
| 3 | `components/BookCard.ets` | 54 行，**零 import** | `wc -l < entry/src/main/ets/components/BookCard.ets`；`grep -rn "BookCard'" entry/src/main/ets`（应为空） |
| 4 | `BookCover.ets` 调用点 | 5 处 | `grep -rn 'BookCover(' entry/src/main/ets --include=*.ets` |
| 5 | `BookshelfManagePage.ets` / `BookInfoPage.ets` | 1037 / 1 个 @Component；1624 / 4 个 @Component | 同上 |
| 6 | `AutoGroup` 全仓命中 | **0** | `grep -rn 'AutoGroup' entry/src/main/ets --include=*.ets \| wc -l` |
| 7 | 五个动作关键词命中 | `moveBooksToGroup` / `addBookByUrl` / `uploadBookshelf` / `importBookshelf` / `gotoTop` 全 0 | 逐个 `grep -rn <词> entry/src/main/ets --include=*.ets`。**0 命中不等于功能没有**，可能换了名字——批 6 要逐条核实到具体函数 |
| 8 | parity 台账 | `BOOKSHELF.md` 345 = 已接 312 / 未接 30 / 不适用 3 | `python scripts/parity-rows.py \| grep BOOKSHELF`（中文会乱码，看数字） |
| 9 | 上游书架域体量 | 12 个 kt / 7,505 行 | `find app/src/main/java/io/legado/app/ui/main/bookshelf -name '*.kt' \| xargs wc -l` |
| 10 | 上游详情页域体量 | 11 个 kt / 6,840 行 | `find app/src/main/java/io/legado/app/ui/book/info -name '*.kt' \| xargs wc -l` |

### 6.1 上游基准文件清单（写对照表时直接查这些）

```
ui/main/bookshelf/
  BookshelfScreen.kt            1872   BookshelfRouteScreen:173  BookshelfScreen:229  BookshelfPage:1647
  BookshelfViewModel.kt         1436   30 个 public fun（见批 6）
  BookItem.kt                   1090   10 个 composable（见批 2）
  BookshelfConfigSheet.kt        742   BookshelfConfigSheet:52  BookshelfTagContentDialog:696
  GroupManageSheet.kt           377
  BookshelfCoverPreloader.kt     288
  BookshelfUiState.kt           186
  BookShelfItem.kt              134
  BookGroupUi.kt                 27
  autoGroup/AiAutoGroupSheet.kt 734   ← 不在本任务书范围
  autoGroup/AiAutoGroupViewModel.kt 500
  autoGroup/AiAutoGroupContract.kt  119
ui/book/info/
  BookInfoScreen.kt             2479
  BookInfoViewModel.kt          2164
  edit/BookInfoEditScreen.kt     578   ← 已有 pages/BookInfoEditPage.ets 589 行，不在本次六批
  BookInfoContract.kt            397
  BookInfoRouteScreen.kt         335
  BookInfoSheets.kt              297
  edit/BookInfoEditViewModel.kt  191
  ShelfDeleteSheet.kt            182
  BookInfoReadRecordSheet.kt     167
  BookInfoBackdropStyle.kt        30
  BookInfoCoverSizing.kt          20
```

---

## 七、批 1：书架主页面

> 阶段 A 只做 7.1 / 7.2 / 7.4 / 7.5（出表）；7.3 与 7.6 是阶段 B 的事。

**改 `entry/src/main/ets/pages/BookshelfPage.ets`**（3,009 行，仅 2 个 `@Component`：`BookshelfPage:111`、`ShelfFilter:2972`）。

### 7.1 现在是什么

这个文件把所有东西堆在一个 struct 里：102 个 `Text(`、53 个 `.onClick(`、9 个 `AppGlyph(`、1 个 `bindSheet(`。上游对应的是 `BookshelfScreen.kt` 1,872 行拆成 3 个 composable（`BookshelfRouteScreen:173`、`BookshelfScreen:229`、`BookshelfPage:1647`）+ `BookshelfUiState.kt` 186 行的状态定义。

本地已有的菜单/面板开关（`@State`）：`showLayoutSheet:150` `sortMenuVisible:152` `groupFilterVisible:153` `groupManageMenuVisible:154` `selectionGroupVisible:155` `layoutMenuVisible:156` `moreMenuVisible:157` `showGroupManager:161` `showGroupEditor:162` `showSearch:170` `collapsedHeader:172` `emptyFace:173`。

### 7.2 上游是什么

`BookshelfScreen`（`:229`–`:1646`）是一个 1,400 行的巨型函数，里面按区域依次渲染：顶栏 → 工具栏 → 分组筛选条 → 网格/列表 → 空态 → 选择底栏 → 各种浮层。要查某一段，用 `grep -n` 定位关键词，别通读。

`BookshelfUiState.kt` 186 行里有状态模型定义（布局模式、排序方式、选择集、浮层枚举）——**对照布局与排序的枚举值时以这里为准**。

### 7.3 这一批要做什么

1. **不重写文件**。只改对不上的属性，一处一处改。
2. **每改一处，先在对照表里追加一行**，写清上游行号与本地行号，再动代码。改完代码重取本地行号，把行号更新到该行。
3. **不拆组件**。拆组件是批 2 的事（书卡），主页面结构保持现状，只对齐属性。

### 7.4 对照表骨架（`property-diff-shelf.md`）

```markdown
# 书架主页面 逐属性对照

## A. 顶栏
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## B. 工具栏（排序 / 分组筛选 / 布局 / 更多）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## C. 网格容器（列数 / 间距 / 滚动）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## D. 空态
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## E. 选择态（进入 / 底栏 / 全选反选）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## F. 下拉刷新与滚动折叠
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

### 7.5 各区域至少查这些属性

| 区域 | 必查属性 |
| --- | --- |
| A 顶栏 | 标题字号/字重、搜索入口位置与展开行为、折叠判定阈值与阈值常量的消费情况（本地 `components/UiTokens.ets` 有 `HEADER_COLLAPSE_THRESHOLD` / `HEADER_EXPAND_THRESHOLD`，查它们在本页有没有被用）、右侧动作图标与顺序、无障碍文案 |
| B 工具栏 | 排序菜单项的种类与顺序、分组筛选的呈现（横向 chip 还是下拉）、布局按钮的行为、更多菜单项集合 |
| C 网格容器 | 列数来源（布局设置里的哪个字段）、横纵间距、书卡宽高比、`LazyForEach` 的键与 `cachedCount` 值、列表态与网格态的切换条件 |
| D 空态 | 空态文案原文、表情/插图、是否可点、不同空原因（无书 / 搜索无结果 / 分组无书）是否分开 |
| E 选择态 | 进入方式（长按哪个手势、多少毫秒）、底栏按钮集合与顺序、全选的范围（当前分组还是全部）、反选（本地 `invertSelection` 关键词 0 命中，要核到具体实现）、选中态视觉 |
| F 刷新与折叠 | 下拉刷新的触发与指示器、滚动折叠的阈值来源与联动对象 |

> **阈值类属性**注意：本地有 19 个页面写过逐字相同的 `const shouldCollapse = offset > 70 ? true : offset < 24 ? false : this.collapsedHeader;`，后来被收拢到 `UiTokens` 的两个常量。查 `BookshelfPage.ets` 有没有跟上。

### 7.6 验收

1. **代码改了**：`git show --stat <提交> -- entry/src/main/ets/pages/BookshelfPage.ets` 有实际改动。改动的属性逐条列进报告（哪一处、上游行号、改成什么）。
2. 每个 `⚠` 都在代码里改掉了；真改不了的，报告里写清是哪一条、卡在哪。
3. 对照表每个区域至少 6 行（这是记录要求），表里标 `✓` 的属性**不许再动代码**。
4. 构建通过（命令见 5.5），日志末行 `BUILD SUCCESSFUL` 原文贴进报告。
5. 不改 `data/` 与 `components/` 下任何文件（本批只动 `BookshelfPage.ets`）。

---

## 八、批 2：书籍卡片（从内联抽出，对齐 BookItem 的 10 个 composable）

> 阶段 A 只做 8.1 / 8.2 / 8.4 / 8.5（出表）；8.3 与 8.6 是阶段 B 的事。

**新建 `entry/src/main/ets/components/BookshelfBookItem.ets`**，改 `BookshelfPage.ets` 里内联书卡的调用点。

### 8.1 现在是什么

书架页的书卡**没有组件**，是内联画的：`BookshelfPage.ets` 约 `:2640`–`:2720` 区段（Grid → GridItem → Stack → Column → Row → `BookCover(` → `Text(book.title)` → 最后章节 → 进度条）。

**`components/BookCard.ets` 是死代码**：54 行，全仓零 import（`grep -rn "BookCard'" entry/src/main/ets` 无输出）。它只有：`BookCover` + 一个「本地」贴标 + 书名 + 最后章节一行 + 3 像素进度条。**不要改它，也不要复用**——要么留着，要么在批 2 收尾时单独提一个删死代码的提交（删前再 grep 一次确认零引用）。

### 8.2 上游是什么

`BookItem.kt` 1,090 行、**10 个 composable**（行号范围按相邻 composable 起始行推算）：

| # | composable | 行号 | 行数 | 用途 | 本批做? |
| --- | --- | --- | --- | --- | --- |
| 1 | `BookshelfGridItem` | `:80`–`:151` | 71 | 书架网格态的整格 | ✅ |
| 2 | `BookshelfListItem` | `:152`–`:263` | 111 | 书架列表态的整行 | ✅ |
| 3 | `BookshelfItemCover` | `:264`–`:326` | 62 | 封面区（含边框/比例/圆角） | ✅ |
| 4 | `BookGroupCover` | `:327`–`:451` | 124 | 分组封面（4 宫格拼图） | 批 3 |
| 5 | `BookGroupItemGrid` | `:452`–`:490` | 38 | 分组网格格 | 批 3 |
| 6 | `BookGroupItemList` | `:491`–`:556` | 65 | 分组列表行 | 批 3 |
| 7 | `BookGroupItemHorizontalCovers` | `:557`–`:673` | 116 | 分组横向封面组 | 批 3 |
| 8 | `BookItem` | `:674`–`:978` | 304 | 单书主体（网格/列表共用） | ✅ |
| 9 | `PrivateLockedBookItem` | `:979`–`:1048` | 69 | 私密书锁定态 | ✅ |
| 10 | `BookItemIntro` | `:1049`–`:1090` | 41 | 简介区 | ✅ |

另有 `BookShelfItem.kt` 134 行，是数据模型（`BookUiItem` 之类的渲染用条目），不是 composable。

### 8.3 这一批要做什么

1. **先抽组件，再对齐**。把 `BookshelfPage.ets` 里内联的网格书卡抽到新文件 `components/BookshelfBookItem.ets`，**行为不变、只搬代码**，跑一次构建确认没坏，单独提交一次（提交信息写「抽组件，无行为变化」）。
2. **然后逐 composable 对齐**：`BookshelfGridItem` 与 `BookshelfListItem` 两种形态都要有；`BookItem` 的公共部分抽成一个内部 `@Builder` 或子 struct；`PrivateLockedBookItem` 与 `BookItemIntro` 独立实现。
3. **`BookCover.ets`（406 行 / 5 个调用点）只许改不许删**。它是共享组件，`BookInfoPage`、`BookGroupCard`、`BookInfoEditPage` 都在用。封面的比例、圆角、边框对齐在 `BookshelfItemCover` 这一层做，不要动 `BookCover` 的内部结构。
4. **样式全部走令牌**，字号用 `TypographyTokens`，圆角/间距优先 `components/UiTokens.ets`。

### 8.4 对照表骨架（`property-diff-card.md`）

```markdown
# 书籍卡片 逐属性对照

## A. 网格态（BookshelfGridItem）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## B. 列表态（BookshelfListItem）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## C. 封面区（BookshelfItemCover）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## D. 角标（本地 / 在读 / 完结 / 未读）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## E. 进度显示
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## F. 私密锁定（PrivateLockedBookItem）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## G. 简介（BookItemIntro）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## H. 交互（点击 / 长按 / 拖动）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

### 8.5 各区域至少查这些属性

| 区域 | 必查属性 |
| --- | --- |
| A 网格态 | 整格宽高比、内边距、卡片背景色与圆角、卡片阴影、书名字号与最大行数、作者行有无、最后章节行有无与截断 |
| B 列表态 | 行高、封面尺寸、右侧信息列布局、进度区、与网格态共用哪些子组件 |
| C 封面区 | 封面宽高比、圆角、边框（有无、色、宽）、占位与加载态、`BookCover` 现在的实现与上游差在哪 |
| D 角标 | 有哪几种角标、每种的文案/底色/字色/圆角/位置、什么条件下显示（本地现在只有一个「本地」） |
| E 进度 | 有无进度条（本地是 3 像素线）、进度数值来源、已读章节显示 |
| F 私密锁定 | 锁定态显示什么（封面模糊？锁图标？书名隐去？）、点击行为（是弹验证还是打不开）、本地 `private` 相关实现 |
| G 简介 | 简介从哪来、显示几行、什么时候显示 |
| H 交互 | 点击打开、长按进多选（上游手势参数）、拖动排序的手柄与触发区、选中态视觉 |

### 8.6 验收

1. **代码改了两次**：①`refactor` 提交（抽组件，`git diff` 里不许有任何属性值变化）②`feat` 提交（对齐，逐属性改动）。两次都必须含 `.ets`。
2. 新文件 `entry/src/main/ets/components/BookshelfBookItem.ets` 存在且有内容；`BookshelfPage.ets` 里内联书卡已换成调用新组件。
3. `BookshelfGridItem` 与 `BookshelfListItem` 两种形态都已实现（`BookshelfBookItem` 里能 grep 到两个形态的分支或两个子 struct）。
4. 对照表 A/B/C/D/E/F/H 七个区域都有内容（记录要求）。
5. 构建通过并贴 `BUILD SUCCESSFUL` 原文。
6. **`components/BookCard.ets` 未改**（除非单独提删除提交，且提交前 grep 零引用）。

---

## 九、批 3：分组（卡片 / 管理页 / 编辑面板）

> 阶段 A 只做 9.1 / 9.2 / 9.4 / 9.5，并查清 9.2 那个「哪个是当前入口」（出表）；9.3 与 9.6 是阶段 B 的事。

**改 `components/BookGroupCard.ets`（144 行）与 `pages/BookshelfManagePage.ets`（1,037 行，仅 1 个 `@Component`）。**

### 9.1 现在是什么

`BookGroupCard.ets` 144 行、1 个 `@Component`，`BookCover(` 两处调用（`:91`、`:116`）。`BookshelfManagePage.ets` 1,037 行、1 个 `@Component`，把分组列表、拖动、增删改全塞在一个 struct 里。

数据层反而是齐的：`data/BookGroupRepository.ets` 562 行、18 个对外方法（`getAll` / `getVisibleUserGroups` / `load` / `migrateFromPreferences` / `importAndroidFile` / `add` / `addWithDraft` / `updateSettings` / `setCover` / `chooseCover` / `clearCover` / `move` / `rename` / `setVisible` / `remove` / `namesFromMask` / `maskFromNames` / `loadLegacy`）。**所以这一批基本只动界面层，数据层不用碰。**

### 9.2 上游是什么

| 上游文件 | 行数 | 关键位置 |
| --- | --- | --- |
| `GroupManageSheet.kt` | 377 | `GroupManageSheet:78`、`GroupManageGridItem:292` |
| `ui/widget/components/GroupManageBottomSheet.kt` | 357 | 另一套分组管理面板（放在 `ui/widget/components/` 而不是 bookshelf 目录） |
| `BookGroupUi.kt` | 27 | 分组渲染用的 UI 模型 |
| `BookItem.kt` | `:327`–`:673` | `BookGroupCover` / `BookGroupItemGrid` / `BookGroupItemList` / `BookGroupItemHorizontalCovers` 四个 composable |

**两家 `GroupManageSheet` 的关系要先查明**：一个在 `bookshelf/`、一个在 `ui/widget/components/`，很可能是新旧两套或一套给书架、一套给别的入口（比如首页模块）。开工第一件事就是查谁调用谁、哪个是当前实际入口，**不要两个都实现**。查法：`grep -rn 'GroupManageSheet(' app/src/main/java` 和 `grep -rn 'GroupManageBottomSheet(' app/src/main/java`。

### 9.3 这一批要做什么

1. 先查清 9.2 那个问题，把结论写进对照表第一行（结论用 `❓` 或直接写说明）。
2. 分组卡对齐 `BookGroupCover` + 三种布局（网格/列表/横向封面组）。
3. 分组管理页对齐 `GroupManageSheet`：列表结构、拖动排序、长按进入编辑、删除确认。
4. 建组与改组的编辑面板对齐（名称、排序值、是否刷新、是否私密、封面）。本地 `@State` 里已有 `showGroupEditor:162` `editingGroupId:163` `draftName:164` `draftSort:165` `draftRefresh:166` `draftPrivate:167` `draftCover:168`——字段齐，**要核的是这些字段怎么来的、上游有没有对不上的**。
5. **数据层只读不改**。若发现 `BookGroupRepository` 少方法，记进 `report.md`，留给批 6。

### 9.4 对照表骨架（`property-diff-group.md`）

```markdown
# 分组 逐属性对照

## 0. 前置结论：哪个 GroupManageSheet 是当前入口
| 问题 | 结论 | 证据（命令与输出） |
| --- | --- | --- |

## A. 分组卡（BookGroupCover 与三种布局）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## B. 分组管理页（列表 / 拖动 / 长按 / 删除）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## C. 建组 / 改组编辑面板
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## D. 分组内页（进入某个分组后的书架）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## E. 分组封面选择
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

### 9.5 各区域至少查这些属性

| 区域 | 必查属性 |
| --- | --- |
| A 分组卡 | 4 宫格封面的拼接方式（几本书、取哪几本、不足 4 本怎么排）、封面圆角与边框、分组名与书数的排版、网格/列表/横向三种形态的差异、是否显示未读角标 |
| B 管理页 | 列表项结构、拖动排序的手柄与反馈、长按进编辑、删除确认文案与二次确认、空分组提示、顺序值（`order`）如何写回 |
| C 编辑面板 | 五个字段（名称/排序/刷新/私密/封面）各自的控件类型与默认值、上游对应字段名、保存后调 `BookGroupRepository` 的哪个方法 |
| D 分组内页 | 进组后顶栏是否变（返回、组名）、能否继续筛选、是否复用书架页组件 |
| E 封面选择 | 上游是选图还是从书封面里挑、本地 `chooseCover` / `setCover` / `clearCover` 三个方法与界面的对应 |

### 9.6 验收

1. **代码改了**：`git show --stat <提交>` 里 `components/BookGroupCard.ets` 与/或 `pages/BookshelfManagePage.ets` 有实际改动。
2. 前置结论那个问题（哪个 `GroupManageSheet` 是当前入口）已查实并给命令输出。
3. 对照表 A–E 五个区域都有内容（记录要求）。
4. 构建通过并贴 `BUILD SUCCESSFUL`。
5. 不改 `data/BookGroupRepository.ets`。

---

## 十、批 4：书架配置面板

> 阶段 A 只做 10.1 / 10.2 / 10.4 / 10.5（出表）；10.3 与 10.6 是阶段 B 的事。

**改 `entry/src/main/ets/pages/BookshelfPage.ets` 的 `:1925` 起那一段。**

### 10.1 现在是什么

本地**已经有**这个面板：`BookshelfPage.ets:1925` 起，注释写着「对应上游 BookshelfConfigSheet」，`:2011`/`:2025`/`:2052` 多处直接引了上游行号。持久化在 `data/BookshelfLayoutRepository.ets` 433 行。

**所以这一批不是从零做，是补齐差额。** 上游 `BookshelfConfigSheet.kt` 742 行里还含一个 `BookshelfTagContentDialog:696`（标签内容对话框），本地有没有对应要先查。

### 10.2 上游是什么

`BookshelfConfigSheet.kt` 742 行：`BookshelfConfigSheet:52`（主面板）、`BookshelfTagContentDialog:696`（标签内容对话框，约 46 行）。

### 10.3 这一批要做什么

1. **先量差额**：把上游 sheet 里的每个控件列出来，对着本地面板的每个控件，做成对照表。**不要假设本地缺得多**——本地 433 行的 LayoutRepository 说明配置项不少。
2. 逐项补：缺的补上，值不对的改对，顺序不对的调序。
3. `BookshelfTagContentDialog` 先查本地有无等价物（`grep -rn 'TagContent\|标签内容' entry/src/main/ets`），没有就记进报告，**先不动手做**——它依赖标签体系，可能是另一个未落地模块的消费方。

### 10.4 对照表骨架（`property-diff-config.md`）

```markdown
# 书架配置面板 逐属性对照

## A. 显示模式（网格 / 列表）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## B. 列数与间距
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## C. 封面样式
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## D. 标签与角标开关
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## E. 排序与其他开关
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## F. 控件形态（SegmentedButton / Switch / Slider / 下拉）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## G. 持久化（写入哪个 prefs 键 / 哪张表）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

### 10.5 各区域至少查这些属性

| 区域 | 必查属性 |
| --- | --- |
| A | 两档还是一档、切换控件形态、切换后是否立即生效 |
| B | 列数取值范围、步长、滑块还是选项、间距是否可调 |
| C | 封面比例档位、是否显示封面、封面圆角档 |
| D | 有哪些标签/角标可开关、开关粒度（全局还是分组） |
| E | 排序项集合与默认值（这部分与批 6 的排序持久化相连，**改之前先看批 6 台账**） |
| F | 上游每个控件用的是什么 M3 组件（`SegmentedButton` / `Switch` / `Slider` / `SingleChoiceSegmentedButtonRow`），本地对应的是什么 |
| G | 每个开关存哪个键、读回逻辑在哪、`BookshelfLayoutRepository` 的哪些方法负责写 |

### 10.6 验收

1. **代码改了**：`git show --stat <提交> -- entry/src/main/ets/pages/BookshelfPage.ets` 有实际改动，且改动的控件逐条列进报告。
2. 缺的控件已补、值不对的已改、顺序不对的已调（哪一项改了、上游行号是多少）。
3. 面板里每个控件都能指到上游对应行；指不到的，报告里写明「上游无，本地自造」并给出删除建议（是否删由后续决定，本批不动）。
4. 对照表 G 区每行都写出具体 prefs 键名或表名（记录要求）。
5. 构建通过并贴 `BUILD SUCCESSFUL`。

---

## 十一、批 5：书籍详情页

> 阶段 A 只做 11.1 / 11.2 / 11.4 / 11.5（出表）；11.3 与 11.6 是阶段 B 的事。

**改 `entry/src/main/ets/pages/BookInfoPage.ets`（1,624 行，4 个 `@Component`）。**

### 11.1 现在是什么

`BookInfoPage.ets` 1,624 行 / 4 个 `@Component`；`BookInfoEditPage.ets` 589 行（编辑页，**本批不动**）。`BookCover(` 一处调用（`:1210`）。

### 11.2 上游是什么

| 上游文件 | 行数 | 本批? |
| --- | --- | --- |
| `BookInfoScreen.kt` | 2,479 | ✅ |
| `BookInfoRouteScreen.kt` | 335 | ✅ |
| `BookInfoSheets.kt` | 297 | ✅ |
| `ShelfDeleteSheet.kt` | 182 | ✅ |
| `BookInfoReadRecordSheet.kt` | 167 | ✅ |
| `BookInfoBackdropStyle.kt` | 30 | ✅ |
| `BookInfoCoverSizing.kt` | 20 | ✅ |
| `BookInfoViewModel.kt` | 2,164 | ❌ 批 6 |
| `BookInfoContract.kt` | 397 | ❌ 批 6（状态定义） |
| `edit/BookInfoEditScreen.kt` | 578 | ❌ 已有本地等价物 |
| `edit/BookInfoEditViewModel.kt` | 191 | ❌ 批 6 |

本批界面合计 **3,510 行** vs 本地 1,624 行。

### 11.3 这一批要做什么

1. **按区域对齐**，不要整体重写。`BookInfoScreen.kt` 2,479 行是一个大函数，用 `grep -n` 定位分段。
2. **`BookInfoCoverSizing.kt` 只有 20 行，先读它**——封面尺寸的计算规则就藏在这 20 行里，是整页布局的基准。
3. **`BookInfoBackdropStyle.kt` 30 行**——封面背景的模糊/取色规则。本地 `data/BookInfoBackdropStyle.ets` 已存在（同名），先对比再改。
4. **两个 sheet（删除确认、阅读记录）单独做**，它们最有可能是本地完全缺失的。

### 11.4 对照表骨架（`property-diff-bookinfo.md`）

```markdown
# 书籍详情页 逐属性对照

## A. 封面与背景（CoverSizing / BackdropStyle）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## B. 标题区（书名 / 作者 / 分类 / 标签）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## C. 简介与信息行
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## D. 动作按钮组
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## E. 目录与阅读进度
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## F. 阅读记录 sheet（BookInfoReadRecordSheet）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## G. 删除 sheet（ShelfDeleteSheet）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |

## H. 其他 sheets（BookInfoSheets）
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
| --- | --- | --- | --- |
```

### 11.5 各区域至少查这些属性

| 区域 | 必查属性 |
| --- | --- |
| A | 封面宽高推导（`CoverSizing` 的 20 行逐行抄）、背景是模糊还是取色、模糊半径与透明度、深浅色模式差异 |
| B | 书名/作者/分类的字号槽位、行数限制、标签 chip 的集合与来源 |
| C | 简介显示几行、展开方式、字数与更新时间等信息行 |
| D | 按钮集合与顺序（读/换源/加入书架/缓存/…）、主按钮与次按钮的层级、图标选择 |
| E | 目录入口、当前章节显示、进度百分比与 bar |
| F | 阅读记录 sheet 的内容（会话列表？时长？）、本地有无等价物（`data/ReadRecordRepository.ets` 1,373 行说明数据层有） |
| G | 删除 sheet 的选项（是否删源文件、是否删缓存）、文案、二次确认 |
| H | `BookInfoSheets.kt` 里还有哪些 sheet，逐个查本地有无 |

### 11.6 验收

1. **代码改了**：`git show --stat <提交>` 里 `pages/BookInfoPage.ets`（及本批新建的 sheet 文件）有实际改动。
2. 阅读记录 sheet 与删除 sheet：本地有就对齐，没有就**新建并接上入口**（不能只写「本地无」了事）。
3. 对照表 A/H 两区必须有内容（这两处最可能空白，记录要求）。
4. 构建通过并贴 `BUILD SUCCESSFUL`。
5. 不改 `pages/BookInfoEditPage.ets`。

---

## 十二、批 6：后端动作与行为偏差（台账 → 修 → 断言）

> 阶段 A 只做 12.2 / 12.3 / 12.4 / 12.7（建台账）；12.5 与 12.6 是阶段 C 的事。

**动 `data/` 下的文件**，具体改哪个由台账决定。

### 12.1 为什么要这一批

界面差看得出，后端差不看得出。这一批的目标是把「写了但行为不一样」的地方逐条揪出来修掉，**每条配一条数据断言**。

### 12.2 第一步：建台账（不改代码）

上游 `BookshelfViewModel.kt` 1,436 行里有 **30 个 public fun**（`grep -nE '^\s{0,4}(suspend )?fun [a-zA-Z]'` 的结果；执行方自己重数一遍，数字对不上以你为准）：

```
793 onIntent            949 changeGroup          967 setSearchKey
971 setSearchMode       979 showOverlay          983 dismissOverlay
990 toggleEditMode      1002 exitEditMode       1008 clearSelection
1012 selectAllVisible   1016 invertVisibleSelection  1021 toggleBookSelection
1029 setInFolderRoot    1050 moveBooksToGroup    1059 saveBookOrder
1077 downloadBooks      1096 deleteBooks         1111 refreshBooks
1119 startDraggingBooks 1123 moveDraggingBook    1132 finishDraggingBooks
1155 gotoTop            1158 upAllBookToc        1164 upToc
1336 addBookByUrl       1354 exportToUri         1364 uploadBookshelf
1383 exportBookshelf    1394 importBookshelf     1408 importBookshelf(uri 重载)
```

台账表头（照批 1–5 的对照表迁过来，只换列）：

```markdown
| # | 上游动作 | 上游行号 | 本地实现（文件:行号） | 状态 | 差异说明 | 断言 |
| --- | --- | --- | --- | --- | --- | --- |
```

状态四个：`✅ 一致` / `⚠ 行为不同` / `❌ 无` / `🚫 不做`（第四种要写理由，且只许「上游基础包也没有」或「平台无此能力」）。

### 12.3 重要：0 命中不等于没有

**已实测的教训**：我一开始在 `pages/BookshelfPage.ets` 里 grep `saveBookOrder` 得 0，就以为排序没持久化——实际它在 `data/BookRepository.ets:1794`，由 `pages/Index.ets:8576` 调用，注释还写着「公式与上游 `BookshelfViewModel.saveBookOrder` 一致：倒序时 maxOrder - index，否则 index + 1」。

所以填台账时**必须搜全仓**：

```bash
grep -rn '<动作语义关键词>' entry/src/main/ets --include=*.ets
```

并且要搜同义写法（`moveBooksToGroup` 可能叫 `moveToGroup`、`addToGroup`；`gotoTop` 可能是 `scrollTo({xOffset:0})`）。**一个动作至少试三个关键词再判 ❌。**

### 12.4 本地已知的实现线索（省你时间，但要自己核）

| 上游动作类 | 本地可能落点 |
| --- | --- |
| 排序 | `data/BookRepository.ets:1794 saveBookOrder` + `data/BookshelfSort.ets` 85 行 |
| 分组归属 | `data/BookGroupRepository.ets` 的 `move`/`namesFromMask`/`maskFromNames` |
| 导入导出书架 | `data/BookshelfListTransfer.ets` 137 行（`toJson`/`exportList`/`selectAndParse`/`toBooks`） |
| 旧书架导入 | `data/OldBookShelfImporter.ets` 128 行 |
| 阅读记录 | `data/ReadRecordRepository.ets` 1,373 行 |
| 布局设置 | `data/BookshelfLayoutRepository.ets` 433 行 |
| 书的增删改查 | `data/BookRepository.ets` 3,897 行 |
| 详情页动作 | `data/BookRepository.ets` + `data/ReadRecordRepository.ets` |

### 12.5 第二步：修，但只修这几类

台账里标 `⚠` 的，按可修性分三类：

| 类 | 判断依据 | 本批修? |
| --- | --- | --- |
| **纯逻辑偏差** | 公式/边界/排序/状态机写错了，改几行就能对，不依赖新模块 | ✅ 修 |
| **依赖未落地模块** | 需要 AI 服务、TTS 引擎、在线书源等还没做的能力 | ❌ 记进台账，写明依赖什么 |
| **平台无能力** | ArkUI/SDK 确实没有，附 SDK 声明文件与行号 | ❌ 记 🚫 |

**「纯逻辑偏差」最常见的四种**，优先查这四类：

1. **排序公式**（倒序/正序分支、`maxOrder - index` 还是 `index + 1`、越界处理）
2. **分组 mask 往返**（`namesFromMask` 与 `maskFromNames` 是否互逆、超过位数怎么办）
3. **删除时的关联清理**（删书要不要删书签/阅读记录/缓存，上游删到哪一层）
4. **导入时的冲突合并**（`toBooks(entries, existing)` 的 existing 与 entry 谁优先）

### 12.6 第三步：每条配断言（不贴输出不算修完）

| 断言类型 | 命令 | 适用 |
| --- | --- | --- |
| 静态公式 | 无命令，把上游公式与本地公式并排抄进台账，手算 2–3 个 case 贴结果 | 排序、mask、边界 |
| prefs | `hdc shell 'cat /data/app/el1/bundle/public/io.legado.harmony/preferences/<文件名>'` | 布局设置、排序方式 |
| 数据库 | `hdc file recv .../databases/legado.db tmp/legado.db` 再用 python `sqlite3` 查 | 书的 `order`、分组归属、阅读记录 |

**上机前先 `bash scripts/emu.sh who`，锁空再 claim。**

### 12.7 台账骨架（`action-diff-backend.md`）

```markdown
# 后端动作台账

## 一、书架主 ViewModel（BookshelfViewModel.kt，30 个 public fun）
| # | 上游动作 | 上游行号 | 本地实现（文件:行号） | 状态 | 差异说明 | 断言 |
| --- | --- | --- | --- | --- | --- | --- |

## 二、详情页 ViewModel（BookInfoViewModel.kt 2164 行）
| # | 上游动作 | 上游行号 | 本地实现（文件:行号） | 状态 | 差异说明 | 断言 |
| --- | --- | --- | --- | --- | --- | --- |

## 三、⚠ 条目的修复清单（只列纯逻辑偏差）
| 条目 | 改哪个文件 | 改什么 | 断言结果 |
| --- | --- | --- | --- |

## 四、❌ / 🚫 条目的去向
| 条目 | 依赖什么 | 留给谁 |
| --- | --- | --- |
```

### 12.8 验收

1. **代码改了**：`git show --stat <提交> -- entry/src/main/ets/data` 输出非空——批 6 的提交必须改到 `data/` 下的文件。**一条都没改的批 6 视为未完成**，因为台账本身不产生任何行为变化。
2. 第一节 30 行全填，不允许空行（查不到就填 `❌ 无` + 你搜过的关键词）。
3. 第二节覆盖详情页动作，数量以 `BookInfoViewModel.kt` 的 public fun 为准。
4. 第三节每修一条，第四列必须有断言输出（命令 + 结果原文）；没有断言的不算修完。
5. 构建通过。
6. **`docs/parity/` 一个字没动**，提交前 `git diff --stat docs/parity/` 输出为空。

---

## 十三、收尾验收（六批做完后跑一遍，逐条贴输出）

| # | 检查 | 命令 | 期望 |
| --- | --- | --- | --- |
| 1 | 六份对照表 + 报告都在 | `ls -l N:/HarmonyProjects/tmp/bookshelf-uicheck/` | 7 个文件，行数分别 ≥ 36/40/30/25/35/60/30 |
| 2 | parity 台账没被碰 | `git diff --stat docs/parity/` | **输出为空** |
| 3 | 盘面总数没变 | `python scripts/parity-rows.py \| tail -2` | `合计 1226 行 = 已接 1113 / 未接 90 / 不适用 23 / 待定 0` |
| 4 | 死代码状态 | `grep -rn "BookCard'" entry/src/main/ets` | 若仍是空，报告里写明「未动 / 已删」二选一 |
| 5 | 内联书卡已抽走 | `grep -c 'BookCover(' entry/src/main/ets/pages/BookshelfPage.ets` | 应为 0（若保留一处合理用法，报告里说明） |
| 6 | 新组件已建 | `wc -l < entry/src/main/ets/components/BookshelfBookItem.ets` | 文件存在，行数写进报告 |
| 7 | 构建 | 5.5 的命令 | 日志末行 `BUILD SUCCESSFUL`，贴原文 |
| 8 | 文档体检 | `python scripts/md-check.py docs -r -q` | 与开工时的 FAIL 数一致（不动仓库文档就不该变） |
| 9 | 提交清单 | `git log --oneline -8` | 每批一个提交，格式见 14.2 |
| 10 | **每批都动了代码** | `git log --oneline --stat -8 -- entry/src/main/ets` | 列出 6–7 个提交，每个都有 `.ets` |

### 13.1 报告（`report.md`）必须有的四块

```markdown
## 一、开工基线
（git log -1 与 git status --short 的原文）

## 二、每批结果
| 批 | 对照表行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 提交 hash | 构建结论 |

## 三、没做的与为什么
（逐条：哪一个 ⚠ 没改、卡在哪、试过什么）

## 四、给下一轮的话
（哪些 ❓ 需要上机才能定、哪些 ❌ 依赖未落地模块、批 6 台账里还剩多少条）
```

## 十四、硬约束（八条，全部可机械检查）

1. **每条断言必须带 `文件:行号`**。写「本地没做」必须附搜索命令与 0 命中输出，不许只写结论。
2. **行号一律现取**。本文所有行号是 2026-11-22 22:40 左右的实测值；`BookshelfPage.ets` 正在被并发会话改动，开工时重取。改动后本地行号会漂，**改完代码回头更新对照表里那一行**。
3. **数字由命令产出**。禁写「约」「若干」「几十处」。每个数字都要能在报告里找到它的命令。数字有口径（文件范围 / HEAD 还是工作副本）时，写在同一个句子里。
4. **不许自造上游没有的视觉值**。圆角、间距、色值、字号，上游没有的不加。上游有对应但本地缺常量时，去上游找写法，或先用最近的同族值并在对照表里标 `⚠*`。
5. **注释禁词**：`已修` `未修` `已接` `未接` `待补` `应该` `建议` `这是 bug`。允许的写法：「批 2：网格态与上游 `BookItem.kt:80` 的 padding 对齐，原为 12，上游 10」——写事实，不写判断。
6. **只改点名文件 + pathspec 提交**。每批一次提交，命令形式 `git commit -F tmp/_msg.txt -- <路径> <路径>`。**不许 `git add -A`，不许 `git commit -m` 不带路径**（会吞掉并发会话已暂存的文件）。
7. **不连设备**，唯一例外是批 6 的断言（prefs / 数据库）。上机先 `bash scripts/emu.sh who`，锁空再 claim，用完 release。
8. **不改 `docs/parity/` 任何一张表**。批 6 台账写在 `tmp/`，不进仓库。
9. **只有 md 改动的提交不算完成。** 每批提交必须含 `entry/src/main/ets` 下的 `.ets` 改动。自检：`git show --stat <hash> -- entry/src/main/ets` 输出非空。**对照表再长也不抵一行代码。**
10. **阶段 A 全程不改 `.ets`。** 出表与复查期间 `git status --short -- entry/src/main/ets` 必须为空。表定稿并复查完之后才进阶段 B —— **拿没复查的表去改代码，等于用没核过的结论改界面。**

### 14.1 各批点名的文件（只许动这些）

| 批 | 允许改 |
| --- | --- |
| 1 | `entry/src/main/ets/pages/BookshelfPage.ets` |
| 2 | `entry/src/main/ets/components/BookshelfBookItem.ets`（新建）+ `entry/src/main/ets/pages/BookshelfPage.ets` + `entry/src/main/ets/components/BookCover.ets`（只许调参数，不许改结构） |
| 3 | `entry/src/main/ets/components/BookGroupCard.ets` + `entry/src/main/ets/pages/BookshelfManagePage.ets` |
| 4 | `entry/src/main/ets/pages/BookshelfPage.ets`（`:1925` 起那段）+ 需要时 `entry/src/main/ets/data/BookshelfLayoutRepository.ets` |
| 5 | `entry/src/main/ets/pages/BookInfoPage.ets`（含新建 sheet 文件，如果本批决定新建则写清文件名） |
| 6 | `entry/src/main/ets/data/*.ets` 里台账点到的文件 |

**除上述之外，一个文件都不许改。** 特别是 `components/BookCard.ets`（死代码）、`pages/BookInfoEditPage.ets`（已有）、书源系的四个文件。

### 14.2 提交信息格式

```
feat(bookshelf): 批 1 书架主页面逐属性对齐（顶栏/工具栏/网格/空态/选择态/折叠）
feat(bookshelf): 批 2 抽书籍卡片组件并补列表态/私密锁定/简介
feat(bookshelf): 批 3 分组卡与管理页对齐上游 GroupManageSheet
feat(bookshelf): 批 4 书架配置面板补齐差额
feat(bookshelf): 批 5 详情页对齐 + 阅读记录/删除 sheet
fix(bookshelf): 批 6 后端动作行为偏差修复（排序公式/分组 mask/删除清理/导入合并）
```

批 2 的「抽组件」那次提交单独写 `refactor(bookshelf): 抽出书籍卡片组件，行为不变`。

## 十五、完成态（按阶段打勾，没做到就留空）

### 阶段 A：出表 + 复查（不改代码）

- [ ] 六份表都写完：`property-diff-shelf.md` / `property-diff-card.md` / `property-diff-group.md` / `property-diff-config.md` / `property-diff-bookinfo.md` / `action-diff-backend.md`（第一、二节）
- [ ] 每份表行数达到本批骨架要求（13 节第 1 行）
- [ ] 每份表末尾都有「复查记录」，修正处数写实、逐条列出「行号 → 原判 → 实为」
- [ ] **`git status --short -- entry/src/main/ets` 输出为空** —— 阶段 A 一行代码都没动
- [ ] 向用户报过一次：六份表路径 + 行数 + `⚠` 总数 + 复查修正处数

### 阶段 B：按表实现（批 1–5）

- [ ] 每批的提交都含 `.ets` 改动：`git log --oneline --stat -8 -- entry/src/main/ets` 能列出 5–6 个提交
- [ ] 批 1：A–F 六区每个 `⚠` 已在代码里改掉，或写明为何不改
- [ ] 批 2：新组件 `components/BookshelfBookItem.ets` 已建；`BookshelfPage.ets` 内联书卡全部改调新组件；抽组件与对齐分两次提交
- [ ] 批 2：`BookshelfGridItem` 与 `BookshelfListItem` 两种形态都已实现
- [ ] 批 2：`PrivateLockedBookItem` 与 `BookItemIntro` 已实现（若本地原无）
- [ ] 批 3：已查清「两个 GroupManageSheet 哪个是当前入口」并给命令输出
- [ ] 批 3：分组卡三种布局齐全，`data/BookGroupRepository.ets` 未改
- [ ] 批 4：面板缺的控件已补、值不对的已改、顺序不对的已调，逐项列进报告
- [ ] 批 5：阅读记录 sheet 与删除 sheet 已建或已对齐（给证据）
- [ ] 每批构建通过，`BUILD SUCCESSFUL` 原文贴进报告
- [ ] `git diff --stat docs/parity/` 输出为空
- [ ] `python scripts/parity-rows.py` 仍是 `1226 = 1113/90/23/0`

### 阶段 C：后端（批 6）

- [ ] 台账第一节 30 行全填，无空行
- [ ] 台账第三节每条修复都有断言输出（命令 + 结果原文）
- [ ] **`git show --stat <提交> -- entry/src/main/ets/data` 输出非空** —— 批 6 改了数据层
- [ ] `❌` / `🚫` 条目都在第四节写清去向（依赖什么、留给谁）

### 总检

- [ ] `report.md` 四块齐全（开工基线 / 每批结果 / 没做的 / 给下一轮）
- [ ] 每批一个提交，`git log --oneline` 贴出，共 6–7 个

## 十六、如果卡住

| 现象 | 怎么办 |
| --- | --- |
| 上游行号全对不上 | 上游仓库 `N:/HarmonyProjects/legado-with-MD3` 是 2026-10-26 的 `bba5c64`，比最新发布旧一个月；本文行号是当时抓的。**以你现取的为准**，并在对照表里记「本文写 X，实测 Y」 |
| 本地行号改几次就对不上了 | 正常。改完一处立刻重取行号并更新该行；不要攒着最后统一改 |
| 找不到某个上游行为在本地哪实现 | 换三个同义关键词搜全仓（12.3）；仍没有就填 `❌`，把三个关键词和 0 命中输出写进表 |
| 构建报 `spawn EPERM` | 沙箱要 `danger-full-access`；`hdc` 不需要 |
| 构建 UP-TO-DATE 但代码明明改了 | 删 `entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache` 三个目录再跑 |
| 提交吞了别人暂存的文件 | `git reset --soft HEAD~1` → `git reset -q` → 只 add 自己点名的 → 重提交 → 把对方文件重新 `git add` 回去。完整记录见工作区根 `错误.txt` 的 `E-004` |
| 上机装不上（磁盘满） | `hdc install` 报 `code:9568288 insufficient disk memory` 时，先看 `/data/local/tmp` 的旧日志（`p3probe3.log` 这类 GB 级 probe 日志可清） |
| 对照表写一半上下文被压缩 | 这正是要增量追加的原因。**读文件接着写**，不要凭记忆重写 |

**别人看的是你写下的行号与命令输出，不是你的判断。**
