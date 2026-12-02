# 第二层实现：阅读页「页层」（分四批，一次交付、一次验收）

## 交付节奏（先读这段，它决定了你怎么报进度）

**你不做验收，也不宣布「已完成 / 通过 / 对齐」。** 你要做的是两件事：

1. **每批结束时跑一次「预检」**，把命令的**原始输出**贴进提交信息与汇报里。预检是写死的客观核对（数字、文件清单、构建结果），不含任何判断。
2. **四批全部做完后，交一个「证据包」**，一次性交给验收方。

预检不过 → **立刻停下报告，不要往下做下一批**。这样一次来回就能拦住，不用等全做完才发现。

预检全过 **也不代表完成**——完成态由验收方判，你只负责交证据。

为什么这么分：你改完一批，最清楚的是「我改的那几行生效了吗」，而不清楚「完成态是否成立」。历史上两次翻车都出在这里——画布会话报「完成」，而 `ReaderCanvasSurface.ets` 里 `selection` 命中 0；阅读界面会话报「五处差异已全部对齐」，用户回「标题还是居中，翻页动画卡片依旧看不到」。两次它验的都是自己改过的地方，没人问的那条就漏了。

## 输入

判断材料：`N:\HarmonyProjects\tmp\layer2-decision.md`（24KB）
取证材料：`N:\HarmonyProjects\tmp\layer2-evidence.md`（20KB）
两份都在仓库外，**不要提交**。材料里的行号可直接用，但下面标了「已纠正」的三处以本文为准。

上游母本：`N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app`
本地：`N:\HarmonyProjects\legado-with-md3-harmonyos\entry\src\main\ets`

## 已纠正的三处（判断材料写错了，以此为准）

1. **`titleOnly` 是 9 处不是 7 处**：`ReaderPage.ets:1890`、`:1902`、`:1960`、
   `:2018`、`:4387`、`:4444`、`:4482`、`:4509`，加 `:4804` 的赋值。
   其中 `:4444`/`:4482`/`:4509` 是「标题页按整屏高算滚动高度」，
   **置真会改变滚动行为**，不是纯修死代码。
2. **页表跨章的代价被低估**：`currentPageIndex` 52 处引用、
   `localSemanticContent` 19 处、`localSemanticDocument` 11 处、
   `imageSizes` 11 处，加上 `scrollOffset` 的章内语义，共 5 组状态
   全部要跟着改。**所以第二步不能和第一步同批**。
3. **D4 L424「跨页选区」判 `未接` 是误判**：上游 `extend` 默认
   `allowChapterCrossing = false`、`last = if (isScroll) 2 else 0`，
   翻页模式本就只选当前页，本地一致。这条按材料改成 `已接（限翻页模式）`，
   滚动模式那档**另起一行**（D4 新增）。

## 批次 1：三件小事（半天，零风险，先做完再动别的）

**1a `titleOnly` 置真（改 3 行）**

`entry/src/main/ets/pages/LocalReaderPaginator.ets:223` 的 `flushPage()`
把 `titleOnly: false` 改成按「本页所有行都是 `titleLine`」现算：

```ts
titleOnly: pageLines.length > 0 &&
  pageLines.every((line: LocalReaderLine) => line.titleLine === true),
```

**然后逐个核对那 9 处消费点**，特别是 `:4444`/`:4482`/`:4509` 三处
（标题页按整屏高度算滚动高度）——置真后单图模式的标题页滚动会多占一屏，
这是**与上游一致的行为**（上游 `titlePageCenterVertical` 的页本来就是整屏），
但必须截图确认没有被误用。若发现某处异常，停下来报告，不要改判断。

**1b 衰减注释改准（纯注释）**

`entry/src/main/ets/reader/ReaderCanvasSurface.ets:375-399` 里
「摩擦系数 0.015」这个说法是错的——上游 `ReaderCanvasSurface.kt:261` 用
`rememberSplineBasedDecay`，**源码无显式常数**，摩擦随 density 变。
改成：「上游用 `rememberSplineBasedDecay`，无显式常数；本地自定
`DECAY_RATE_PER_SECOND = 3.3` / `DURATION_MILLIS = 1200` 是经验值，
与上游不可逐位对齐，只保证同形（指数衰减）。」数值**不要动**。

**1c D4 L424 改状态 + 新增一行**

- `docs/parity/TXT-READER.md` D4 块 L424「选区范围：跨当前页 + 下两页，
  不含上一页」：`未接` → `已接（限翻页模式）`，备注写清上游
  `extend` 默认不跨章。
- 在 L424 之后**新增一行**：「滚动模式选区跨 current+next+nextPlus
  （`last=2`）」状态 `未接`，本地位置填
  `ReaderCanvasSurface.ets:1110`（只有 current 是 `recordGeometry=true`）
  与 `:1113`/`:1115`（next/nextPlus 传 `false`）。
- 改完跑 `python ../tmp/txtrows.py` 核对总数变化：**总行数 241 → 242、
  未接仍是 19**（改判 1 行 `未接`→`已接` 减 1，新增 1 行 `未接` 加 1，
  正好抵平；`已接` 209 → 210、`不适用` 13 不变）。
  在提交信息里写清「新增 1 行、改判 1 行」。

**批次 1 预检（贴原始输出，不要写结论）**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n "titleOnly" entry/src/main/ets/pages/LocalReaderPaginator.ets
grep -n "titleOnly" entry/src/main/ets/pages/ReaderPage.ets
python ../tmp/txtrows.py
bash scripts/build-hap.sh 2>&1 | tail -5
```

预期核对点（自己看，不符就停）：`LocalReaderPaginator.ets` 里
`titleOnly: false` 应只剩两处**早返回**（`:198`、`:507` 那种「整篇一页」的兜底），
`ReaderPage.ets` 应出现 9 处，`txtrows.py` 报**总数 242 / 已接 210 / 未接 19 / 不适用 13**
（行数 +1 是因为新增了一行，未接数量抵平）。

## 批次 2：滚动模式跨页选区（独立，1 天）

这是批次 1 之外唯一能独立收口的整块能力。

- 现状：`ReaderCanvasSurface.ets:1105-1119` `drawScroll` 里只有 current
  传 `recordGeometry=true, drawSelection=true`，next/nextPlus 都是 `false, false`。
  `positionAt`（`:2169`）只查 `this.geometry`（单页）。
- 改法：新增 `private scrollWindowGeometry: Map<number, ReaderCanvasPageGeometry>`
  （key = `pageIndex`），仅在 `selectionStart >= 0` 时才记 next/nextPlus
  （`positionAt` 是热路径，不要每帧重建 Map）。
  `positionAt` 加重载：按当前 `scrollOffset` 判断手指落在窗口里哪一页，
  再用该页 geometry 命中。
  `ReaderPage.ets:5389` `dragCanvasSelectionTo` 改为滚动模式走四页命中。
- **不要碰转场**：`drawScrollSlot` 的 `recordGeometry/drawSelection` 是记账与
  选区参数，与转场无关；改完 `git diff` 自查，只应出现这两个参数的处理与
  新 Map 字段，`drawPageCurl`/`drawSlide`/转场分支一行都不能变。

**批次 2 预检（贴原始输出）**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git diff --stat
git diff -- entry/src/main/ets/reader/ReaderCanvasSurface.ets | grep -c "drawPageCurl\|drawSlide\|drawFade\|drawCover"
bash scripts/build-hap.sh 2>&1 | tail -5
```

预期核对点：`--stat` 只应出现 `ReaderCanvasSurface.ets` 与 `ReaderPage.ets`；
上面那条 `grep -c` **应为 0**（转场一行都没动）；构建通过。
设备取证（这一步你要做，但只交证据不下结论）：滚动模式长按选词后向下拖到
屏幕底缘 → 截图；反向拖回上一页 → 截图。两张图路径写进汇报。

## 批次 3：页身份（第一步，单章页表不变，可单独提交）

- `entry/src/main/ets/pages/LocalReaderPaginator.ets:82` 的 `LocalReaderPage`
  加两个**可选**字段：`chapterIndex?: number`、`pageIndex?: number`。
  可选是为了不一次改崩那 52 处引用。
- `paginate()` **不改签名**，但内部要给每页填这两个字段：
  `pageIndex` 就是本批内的 0..n-1；`chapterIndex` 由调用方传进来——
  给它加一个**可选参数** `chapterIndex = 0`（放最后，不动已有形参顺序）。
- 新建 `entry/src/main/ets/reader/ReaderPageIdentity.ets`，只放一个纯函数：

```ts
/** 页表插入/删除/同 id 替换后，旧下标不能再复用（上游 ReaderPageNavigator.kt:32-33）。 */
export function rebasePageIndex(
  pages: LocalReaderPage[], previousChapterIndex: number, previousPageIndex: number): number
```

  找不到返回 `-1`（对应上游 `.takeIf { it >= 0 }`）。
- 这一批**不改变任何行为**——页表仍是一章，`currentPageIndex` 语义不变。

**批次 3 预检（贴原始输出）**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git diff --stat
grep -c "chapterIndex?: number" entry/src/main/ets/pages/LocalReaderPaginator.ets
grep -n "rebasePageIndex" entry/src/main/ets/reader/ReaderPageIdentity.ets
bash scripts/build-hap.sh 2>&1 | tail -5
python ../tmp/txtrows.py
```

预期核对点：`--stat` 只出现三个文件（`LocalReaderPaginator.ets`、
`ReaderPageIdentity.ets`、`ReaderPage.ets`——后者只应是把 `chapterIndex`
传进 `paginate()` 的一行）；构建通过。设备取证：翻十页、换章、返回书架再进，
各一张截图（证明行为没变）。

## 批次 4：页表跨章（最大一块，单独一轮，不要和批次 3 合并）

⚠️ 这一批要改 5 组状态，**不是「改一处」**：`currentPageIndex`（52 处）、
`localSemanticContent`（19 处）、`localSemanticDocument`（11 处）、
`imageSizes`（11 处）、`scrollOffset`（章内语义）。做之前先 `git switch -c`
开分支，改完先在模拟器上过一遍再考虑合并。

要做的事（判断材料 §1 第二步，已核对行号）：

- `ReaderPage.ets:1909 localReaderPages = nextPages` → 改成「拼窗口表」；
  `:1580`/`:1777` 两处清空 → 改成整窗清空。
- `currentPageIndex` 语义改为**页表内下标**，在字段注释里写死这一句
  （「不是全书下标，也不是章内下标」）。章内页号用新抽的
  `chapterPosition()` 现算。
- `:1888-1894` 定位循环 → `locateOrNull`（只在当前章页范围内扫）；
  `:1899-1906` 换章回翻 → `locateChapterPage`；
  `:1891` 的 `break` 条件要跟着改。
- `:2247`/`:2256` 前后翻 → 页表下标 ±1，跨章边界用 `canTurnNext`/`canTurnPrevious`。
- 把批次 3 建的 `ReaderPageIdentity.ets` 补上：
  `locateOrNull` / `chapterPosition` / `locateChapterPage` /
  `canTurnNext` / `canTurnPrevious`（上游 `ReaderPageNavigator.kt:121-126`、
  `:134-139`、`:188-197`、`:199-207`）。
  `locateReadyPage` / `missingAdjacentChapters` / `retainChapterWindow`
  **不抽**（本地无流式章、无占位页装表）。
- `ReaderCanvasWindow.of()` **不用改**——它按 `pages[pageIndex]` 取相邻四页，
  页表跨章后自然取到邻章页。

**批次 4 预检（贴原始输出）**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
bash scripts/build-hap.sh 2>&1 | tail -5
grep -c "currentPageIndex" entry/src/main/ets/pages/ReaderPage.ets
grep -n "rebuildReaderPages()" entry/src/main/ets/pages/ReaderPage.ets
python ../tmp/txtrows.py
```

设备取证（3 章以上 TXT，滚动模式）：从章 1 末滚到章 2，**连拍三张**（跨章前、
跨章瞬间、跨章后）；再往回滚一章，一张。四个图路径写进汇报。

## 证据包（四批全做完后一次交，不要分批交）

汇报里只放这四样，**不要写「已完成」「已对齐」「全部通过」**：

1. **构建**：`bash scripts/build-hap.sh` 的成功行 + HAP 绝对路径 + 字节数。
2. **每个预检的原始输出**（四批各一段，原样粘贴，不要编辑掉不通过的项）。
3. **截图清单**：绝对路径 → 这张图是拍哪个场景的（一句话）。
4. **未做到 / 存疑的地方**：明确列出来。这一项写「无」也是一种回答，但要真想清楚。

`docs/VALIDATION.md` 照样要记（这是仓库规约），但记的是**操作与现象**，不是结论。

## 全局约束

- 一批一提交；每批改完同步 parity 表与 `docs/KNOWN-ISSUES.md`。
- 状态只写三值：`已接` / `未接` / `不适用`。`已接` 必须写「哪个页面/哪个区域/
  什么现象」，只写「函数在、分支在」退回 `未接`。**这一条是判断，不是预检**——
  拿不准就写「待验收方判定」，不要自己拍。
- 上游有这个问题就保留，上游没有就不要这个效果。
- **不要做**：流式页流出、增量分页只排缺的章、三槽正文常驻、占位页装进页表
  （B8 第 3/4/6/11 行）——这四项是页表跨章之后的后续收益，本轮只补结构与身份。
- 不要碰工作区里别人未提交的 4 个文档改动（`AGENTS.md`、`docs/INDEX.md`、
  `docs/PARITY-RULES.md`、`docs/VALIDATION.md`）和 `?? tmp3/`。
- **不要改** `entry/src/main/ets/reader/ReaderTextLayoutEngine.ets`（第一层产物，
  已设备验收）。

## 起点

仓库 HEAD `18b1609`；`docs/parity/TXT-READER.md` 241 行
（已接 209 / 不适用 13 / 未接 19），`python ../tmp/txtrows.py` 复跑。
