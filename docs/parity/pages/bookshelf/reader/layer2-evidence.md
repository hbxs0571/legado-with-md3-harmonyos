# 阅读页「页层」取证材料（上游 ↔ 本地对照）

> 纯材料，不下结论，不写入 parity 表，不提交。
> 上游母本：`legado-with-MD3/.../feature/reader/`（Kotlin，rev 见各段）
> 本地实现：`legado-with-md3-harmonyos/entry/src/main/ets/`（ArkTS，rev 见各段）
> 取证范围：页身份 / 页表维护 / 页内定位 / 边界承接 / 跨页选区，外加滚动衰减常数（上游 spline、本地自定）。

---

## 0. 上游文件清单（已确认存在）

- `feature/reader/core/model/ReaderPage.kt`（rev f641b2c4，445 行）
- `feature/reader/core/navigation/ReaderPageNavigator.kt`（rev 07dafe0f，284 行）
- `feature/reader/core/transition/ReaderScrollState.kt`（rev 5ad14b69，125 行）
- `feature/reader/core/selection/ReaderSelection.kt`（rev 02a640b0，273 行）
- `feature/reader/ui/book/read/ReadBookController.kt`（rev 8961bd1e，directReaderPages 读写点）
- `feature/reader/core/ReaderVisibleTextPositionPolicy.kt`（rev 51fe3ff9）

本地对照：

- `entry/src/main/ets/pages/LocalReaderPaginator.ets`（rev f6c0c94，接口）
- `entry/src/main/ets/pages/ReaderPage.ets`（rev 7bef720，分页定位 / 占位页）
- `entry/src/main/ets/reader/ReaderCanvasSurface.ets`（rev 63576b7，四页窗口 / 滚动策略 / 衰减 / 选区坐标）
- `entry/src/main/ets/data/BookRepository.ets`（durChapterPos 语义）

---

## 1. 页身份（Page Identity）

### 1.1 上游：`ReaderPageId` + `ReaderPage`

`feature/reader/core/model/ReaderPage.kt`（rev f641b2c4）：

- `ReaderPageId(chapterIndex, pageIndex)`（`:5`）——二元组即页身份，无版本号。
- `ReaderPage`（`:354`）：
  - 字段：`id: ReaderPageId` / `chapterTitle` / `text` / `widthPx` / `heightPx` /
    `contentTopPx` / `contentBottomPx` / `elements: List<ReaderElement>` /
    `revision: Long` / `layoutRevision = revision`（别名）/ `scrollExtentPx = heightPx` /
    `isPlaceholder = false` / `contentLeftPx = 0` / `contentRightPx = widthPx`。
  - `elementAt(x, y)`（`:387`）：遍历 `elements` 命中坐标。
  - `hasSameGeometryAs(other)`（`:392`）：比 `id` + 尺寸 + **同序同类同 bounds** 的 elements。
- `ReaderElement` sealed interface（`:232`）：`Text` / `Image` / `Review` / `Action` /
  `RoleCast` / `BgmScene` / `Spacer` / `ParagraphMarker` / `Rule`。
  - `Text`（`:235`）：`chapterPosition` / `paragraphIndex = -1` / `emphasized` / `value` / `style`。
    `paragraphIndex = -1` 表示非段落正文（如标题、注释），定位时被排除。
  - `Image`（`:266`）：`inline` / `touchBounds`。
- `ReaderPageWindow(previous, current, next, nextPlus)`（`:404`）——相邻四页窗口。

### 1.2 本地：`LocalReaderPage`（无显式 id，靠数组下标 + 章内位置表达身份）

`entry/src/main/ets/pages/LocalReaderPaginator.ets`（rev f6c0c94）：

- `LocalReaderLineItem`（`:9`）：`kind: 'text'|'image'` / `value` / `width` / `height` /
  `startPosition` / `endPosition` / `leadingIndent` / `titleFontScale?`。
- `LocalReaderLine`（`:27`）：`items` / `height` / `paragraphSpacingAfter` / `imageOnly` /
  `verticalSpaceBefore` / `startPosition` / `endPosition` / `justifyGap` / `contentWidth` /
  `titleAlign?` / `titleLine?`。
- `LocalReaderPage`（`:82`）：`lines` / `startPosition` / `endPosition` / `titleOnly` /
  `lineColumns: number[]`（双列列号，对齐上游 `advanceColumn`）/ `messageText?`（占位页）/
  `centerVertical?`。
  - 注释（`:93-96`）明确 `messageText` 对齐上游 `ReadBookController.centeredReaderMessagePage`（`ReadBookController.kt:3051-3100`）。
- 页身份 = `localReaderPages[]` 数组下标（`currentPageIndex`）+ `startPosition/endPosition`（章内字符区间）。无独立 id 类型，靠 `paginate()` 后的数组顺序表达「上一页 / 当前 / 下一页 / 下下页」。

### 1.3 对照要点（仅列事实，不下结论）

- 上游页身份是「章号 + 页号」显式二元组，本地是「数组下标 + 章内位置区间」。
- 上游 `ReaderPage` 携带完整 `elements` 列表（文本/图片/批注/角色/音景/分隔线），本地 `LocalReaderPage` 只有 `lines`（文本项 + 图片项），未包含批注/角色/音景等类型。
- 上游用 `revision`/`layoutRevision` 表达页「内容是否变化」以触发重绘；本地未在本接口暴露等价字段（重绘由 `readerCanvasRenderer.clearParagraphs()` 显式触发，见 §2.2）。

---

## 2. 页表维护（Page Table Maintenance）

### 2.1 上游：`directReaderPages: List<ReaderPage>`

`feature/reader/ui/book/read/ReadBookController.kt`（rev 8961bd1e）：

- `:407` 声明 `private var directReaderPages = emptyList<ReaderPage>()`。
- `:207` / `:241` 读取 `directReaderPages` 计算图片替换。
- `:230-248` 图片就绪后：
  ```kotlin
  directReaderPages = directReaderPages.map { page ->
      if (page.elements.any { it is Image && it.source in readySources })
          page.copy(revision = page.revision xor revisionSalt) else page
  }
  if (changed) directReaderPageIndex?.let(::publishDirectReaderWindow)
  ```
  ——图片到达改 `revision` 触发重绘，不改变页几何。
- `:417` / `:418` `directReaderPageContext()` 以 `page.id` 为 key 缓存 `pageContext`（pageContext 计算结果按页身份缓存）。
- `:568` `selection.selectedText(directReaderPages)`。
- `:803` `rebuildDirectReaderPages()` 置 `directReaderPages = emptyList()`（整窗清空，重新排版）。
- `:1336-1355` 排版环境变（`environmentChanged`）时：`readerChapterPaginationJobs` 全 cancel、
  `directReaderPages = emptyList()`、`directReaderPageContexts.clear()`、`paginatedChapterIdentities.clear()`
  ——整窗清掉，旧 View 同语义整章重建。
- `:1329-1334` 定位就绪后 `ReaderPageNavigator.locateReadyPage(pages, chapter.chapter.index, ReadBook.durChapterPos, chapterStreaming=...)?.let(::publishDirectReaderWindow)`。

### 2.2 本地：`localReaderPages: LocalReaderPage[]`

`entry/src/main/ets/pages/ReaderPage.ets`（rev 7bef720）：

- `:1909-1910` `this.localReaderPages = nextPages; this.currentPageIndex = pageIndex;`
  （`nextPages` 来自 `LocalReaderPaginator.paginate(...)` 的返回值）。
- `:1821-1831` 缺尺寸的图片用 `placeholderExtent = Math.max(1, lineHeight)` 做正方形占位
  塞进 `paginationImageSizes`，**继续排版**（对齐上游 `ReaderChapterBlockMeasurer.kt:457-462`，
  避免旧实现「整章两轮排版切换」）。
- `:1924-1926` 排版结果变了 → `readerCanvasRenderer.clearParagraphs()` → `prefetchReaderCanvasWindow()` → `paintReaderCanvas()`。
- 四页窗口由 `ReaderCanvasWindow.of(this.localReaderPages, this.currentPageIndex)` 现取（见 §2.3）。
- 图片尺寸到达后的重排：本地走 `ReaderPage.ets` 的异步 `imageSizes` 更新回调 → 重新 `paginate()`
  → 整个 `localReaderPages` 重建；与上游「改 `revision` 原地触发重绘」机制不同（本地没有原地 revision 补丁）。

### 2.3 四页窗口（相邻页维护，两边同构）

- 上游 `ReaderPageNavigator.window`（`:62`）：取 previous/current/next/nextPlus 四页。
- 本地 `ReaderCanvasSurface.ets`（rev 63576b7）：
  - `:419-461` `ReaderCanvasWindow`：`previous/current/next/nextPlus: ReaderCanvasPage|undefined`；
    `static of(pages, pageIndex)`：current=pages[pageIndex]，previous 若 >0，next 若 +1<len，nextPlus 若 +2<len；越界返回空窗；`all()` 返回非空四页数组（预取用）。
  - `:4790-4799` `appendBoundaryPlaceholders(window)`：若有 `window.current` 则不抢画（对齐上游 `ReaderCanvasSurface.kt:254` 的 `pages.current ?: return`）。

### 2.4 对照要点（仅列事实）

- 上游页表是「按章缓存的页列表 + 以 page.id 为 key 的 pageContext 缓存」；本地是「整章 `localReaderPages` 数组」，无按 id 的独立 pageContext 缓存层（定位/锚文本在 `paginate` 时算进 `LocalReaderPage`）。
- 上游图片就绪是「原地改 revision 重绘」，本地是「重排整章」。两种都达到「图片到位后页内容更新」。
- 四页窗口（previous/current/next/nextPlus）两边结构一致。

---

## 3. 页内定位（In-Page Positioning）

### 3.1 上游：`pageStart` / `elementRange` / `bodyParagraphAt` / `locateOrNull`

`feature/reader/core/navigation/ReaderPageNavigator.kt`（rev 07dafe0f）：

- `pageStart`（`:267`，**排除 emphasized**）：
  - 扫描 `elementRange`；若全 `emphasized` 且无任何 `text` → `:226 return null`。
  - 否则取第一个非 emphasized 元素的 `chapterPosition`。
- `elementRange`（`:277`）：`Text` 若 `emphasized` → `null`，否则 `chapterPosition until chapterPosition+len`；
  `Image`/`Spacer` → `chapterPosition..chapterPosition`；其余 `null`。
- `bodyParagraphAt`（`:53`）：非 emphasized 且 `paragraphIndex >= 0` 且 `chapterPosition <= 目标`，取 max `chapterPosition` 的 `paragraphIndex`。
- `locateOrNull`（`:134`）：`chapterPages.lastOrNull { pageStart(it) <= pos } ?: first`；该章不在 pages → `null`。
- `locate`（`:141`）：`locateOrNull ?: 0`。
- `locateReadyPage`（`:145`）：`chapterStreaming` 且「无同章下一页且不含该 pos」→ `null`。
- `locateAfterPagination`（`:180`）：`= locateOrNull ?: previousPageId.indexOfFirst`。
- `pageContext`（`:209`）：`startPosition/endPosition` = 下一页首 或 contentEnd；`text` / `contentStartPosition` = 首个非 emphasized 段落 min chapterPos；`anchorText` = 首段拼接 trim。

### 3.2 本地：按章内渲染位置遍历 `localReaderPages`

`entry/src/main/ets/pages/ReaderPage.ets`（rev 7bef720）：

- `:1868-1881` 目标位置 `targetPosition`：
  - 默认 `percentPosition = round(content.length * (chapterProgress ?? 0) / 100)`；
  - 书签优先（`pendingBookmarkTargetPosition >= 0`）；
  - 开书落首（`startPositionPending` → 0）；
  - 否则用 `book.androidCharacterPosition`（章内字符位置）→ `LocalTextSemantics.toRenderPosition(document, savedPosition)` 换算成渲染位置。
- `:1882-1894` 定位循环：
  ```ts
  if (targetPosition <= 0) { pageIndex = 0; }
  else {
    for (index...) {
      const page = nextPages[index];
      if (page === undefined || page.titleOnly) { continue; }  // 跳过纯标题页
      if (page.startPosition > targetPosition) { break; }
      pageIndex = index;
    }
  }
  ```
  ——等价于上游 `locateOrNull` 的「取最后一个 `pageStart <= pos` 的页」，但本地用 `startPosition` 而非 `pageStart()`，且显式跳过 `titleOnly`。
- `:1895-1906` 换章回翻（KI-REL1）：向上翻章落到新章最后一页（`pageIndex = 最后一个非 titleOnly`），对齐上游 `ReadBookController.kt:1387-1389`「往回翻时邻章排好的页直接接上」。
- `:1913-1915` 换章后 `scrollOffset = 0`（连续滚动偏移 = 当前页前页高之和 + 页内偏移，页表换后清零）。

### 3.3 durChapterPos 语义（存储侧）

`entry/src/main/ets/data/BookRepository.ets`：

- `:29` / `:753` / `:758` / `:1243` 注释：`durChapterPos` 现在存章内**字符位置**（androidCharacterPosition）；
  无该键的旧行存的百分比不能当字符位置用；与 `Index.updateReadingProgress` 写入侧一致；上游 `ReaderPage` 按字符位置定位。

### 3.4 对照要点（仅列事实）

- 上游「页面起始字符位置」由 `pageStart()` 动态计算（遍历 elements，排除 emphasized），本地把它预存为 `LocalReaderPage.startPosition`（排版时已算好）。
- 本地定位循环显式 `continue` 掉 `titleOnly` 页，上游 `locateOrNull` 靠 `pageStart()` 对纯标题页返回 `null` 同样跳过——机制不同但效果一致。
- 两边都以「章内字符位置」为定位主键（上游 `chapterPosition`，本地 `durChapterPos`→`toRenderPosition`）。

---

## 4. 边界承接（Boundary Handling / Placeholder）

### 4.1 上游：`isPlaceholder`

- 定义：`ReaderPage.kt:378` `isPlaceholder = false`（默认）。
- 构造占位页：`ReadBookController.kt:3116` 构造时 `isPlaceholder = true`。
- 全部消费点（grep 21 处，核心契约）：
  - `ReaderPageNavigator.kt:88` `missingAdjacentChapters`：page.isPlaceholder → 空（占位不计入邻章缺失判断）。
  - `ReaderVisibleTextPositionPolicy.kt:31` 滚动模式首可见正文 `filterNot { it.page.isPlaceholder }`；`:65` `firstBodyTextOfCurrentPage` 若 `current.isPlaceholder` return null。
  - `ReadBookController.kt:784` `visibleIsPlaceholder = visiblePage?.isPlaceholder == true` 传给 `shouldPublishLoadingPlaceholder`。
  - `ReadBookController.kt:952` 书签判定 `isPlaceholder == true` → 直接 false。
  - `ReadBookController.kt:981` `directReaderPages.any { chapterIndex == x && !isPlaceholder }` 决定是否开始逐页流出。
  - `ReadBookController.kt:1327` / `:1413` / `:1540` / `:1686` / `:2872` / `:2938` / `:2951` / `:2998` 暖页判据 / 邻章判定 / 预取 / 选区等各处。
- `ReaderPartialPagePolicy.shouldPublishLoadingPlaceholder`（ReadBookController.kt:770-791）：
  入参 `targetChapterIndex / currentInputReady / visibleChapterIndex / visibleIsPlaceholder / visibleText / messageText / placeholderText`；
  注释：占位页只按章节号判重会刷不出 msg（如打开本地书籍出错 `LoadTocError`），**msg 最高优先级**。

### 4.2 本地：`messageText?` 占位页 + `boundaryMessage` 单状态

`entry/src/main/ets/pages/ReaderPage.ets`（rev 7bef720）：

- `LocalReaderPage.messageText?`（LocalReaderPaginator.ets:93-98）：有值即占位页，`lines` 为空，绘制时整屏居中画这一行字；对齐上游 `centeredReaderMessagePage`（`ReadBookController.kt:3051-3100`）。
- `:4790-4799` `appendBoundaryPlaceholders(window)`：有 `window.current` 就返回不抢画（对齐上游 `ReaderCanvasSurface.kt:254` `pages.current ?: return`）。
- `:4802-4806` `messagePlaceholderPage(text)`：`lines: [], startPosition:0, endPosition:0, titleOnly:false, lineColumns:[], messageText:text`——不进正文页数统计。
- `:4815-4832` `showChapterBoundaryMessage(delta)`：
  - 连续滚动给「继续滑动以加载下一章…」（上游 `keep_swipe_tip`）；
  - 分页翻页给「加载数据中…」（上游 `data_loading`）；
  - 目标章不存在（全书首/末）不显示；
  - `boundaryMessage` 单状态驱动，5s 兜底清空。
- 注释（`:4785-4788`）：上游在两处给整屏居中提示页（邻章读盘 / 滚到章末），本地都由 `boundaryMessage` 一个状态驱动——「当前页临时替换成提示页」，换章成功、正文到达后自动清空。

### 4.3 对照要点（仅列事实）

- 上游用布尔 `isPlaceholder` + 独立占位页对象（"centeredReaderMessagePage"）+ 两处提示逻辑；本地用 `messageText?` 字段（同一 `LocalReaderPage` 结构内） + `boundaryMessage` 单状态合并两处提示。
- 上游「有页就画页、不抢提示页」由 `pages.current ?: return` 表达；本地等效逻辑在 `appendBoundaryPlaceholders`。
- 本地占位页 `lines` 为空、`messageText` 有值，与上游 `isPlaceholder=true` 的页（无正文 elements）语义对应。

---

## 5. 跨页选区（Cross-Page Selection）

### 5.1 上游：`ReaderSelection` + `selectionPages()`

`feature/reader/core/selection/ReaderSelection.kt`（rev 02a640b0）：

- `ReaderPageWindow.selectionPages()`（`:21`）：`listOfNotNull(current, next, nextPlus)`——
  **不含 previous**。注释对照旧 `ContentTextView.upSelectChars` 的 `relativePage(0..2)`（当前/下一/下下）。
- `ReaderSelection`（`:25`）：`(chapterIndex, anchor, focus, anchorIsTitle=false, focusIsTitle=anchorIsTitle, focusChapterIndex=chapterIndex)`——
  标题与正文是**独立坐标系**；`focusChapterIndex` 用于选区跨到邻章页 / 滚动连续堆叠。
- `contains` / `moveStart` / `moveEnd` / `selectedText` / `bounds`。
- `ReaderSelectionPolicy`（`:171-273`）：`start` / `startWord` / `snapToText` / `extend`。
  - `extend`（`:171` 起）默认 `allowChapterCrossing = false`；**滚动模式传 true 才跨章**，注释对照旧 View `last = if (isScroll) 2 else 0`（翻页模式只选当前页，滚动模式可跨到后续页）。

### 5.2 本地：渲染坐标选区（`selectionStart/End` + px 命中坐标）

`entry/src/main/ets/reader/ReaderCanvasSurface.ets`（rev 63576b7）：

- `:651-652` `selectionStart: number = -1; selectionEnd: number = -1;`（注释：选区渲染坐标，与 `LocalReaderLineItem.startPosition` 同口径；`start < 0` 表示无选区）。
- `:670-679` 回填 `selectionStartX/Y`、`selectionEndX/Y`、`selectionTopY/BottomY`、`selectionStartTopY/EndTopY`（px，调用方拿去菜单定位与命中）。
- 本地选区跨页模型：见 §5.3。

### 5.3 跨页选区的本地承接（材料，未下结论）

- 上游「跨页选区」跨的是 `current/next/nextPlus` 三页（翻页模式只允许当前页内；滚动模式可跨到后续堆叠页，靠 `focusChapterIndex` 与 `allowChapterCrossing`）。
- 本地选区以 `selectionStart`/`selectionEnd` 渲染坐标表达，跨页由翻页/滚动时在 `ReaderCanvasWindow` 四页窗口内取命中行项实现；当前材料未读到本地「标题/正文独立坐标系」或「`allowChapterCrossing` 显式开关」的等价字段（仅见渲染坐标 `selectionStart/End` 与 px 命中坐标回填）。
- **待补强**：需确认本地滚动模式下选区是否跨到 previous 页（上游 `selectionPages()` 明确**不含** previous，只跨 current/next/nextPlus）。

---

## 6. 滚动衰减常数（补充，原任务书提及）

### 6.1 上游：Compose spline-based decay（无显式常数）

`feature/reader/ReaderCanvasSurface.kt`：

- `:17` `import androidx.compose.animation.rememberSplineBasedDecay`
- `:261` `val scrollDecay = rememberSplineBasedDecay<Float>()`
- grep `ExponentialDecay / splineBasedDecay / frictionMultiplier / DecayAnimationSpec` 在 reader 包内**无显式摩擦常数命中**。
- 结论（事实）：上游衰减摩擦由 Compose 按设备 `density` 实时算 spline，**源码不写死摩擦系数**。

### 6.2 本地：自定指数衰减

`entry/src/main/ets/reader/ReaderCanvasSurface.ets`（rev 63576b7）：

- `:375-399` `ReaderScrollDecay`：
  - 注释转述上游 `ReaderCanvasSurface.kt:1414-1452` 的 `Animatable(0f).animateDecay(velocity, scrollDecay)`；
    上游用 Compose spline-based decay（摩擦系数 **0.015**），本质指数衰减 `v(t) = v0 · e^(-λt)`，总位移 `v0/λ`。
  - 本地自定：`DECAY_RATE_PER_SECOND = 3.3`、`DURATION_MILLIS = 1200`。
  - `totalDistance(v) = v / rate * (1 - exp(-rate * total))`、
    `distanceAt(v, elapsed) = ...`（指数衰减闭式）。
- 同文件 `ReaderScrollPolicy`（`:285-373`）：`pageStep` / `stepDurationMillis` / `apply` 逐分支对齐上游 `ReaderScrollPolicy`（见 b30 块上游 `ReaderScrollState.kt` 对照）。

### 6.3 对照要点（仅列事实）

- 上游衰减：Compose 内建 spline，随 density 变，无常数。
- 本地衰减：自定指数衰减，速率 3.3/s、时长上限 1200ms，注释转述经验摩擦 0.015。
- 两者都属「滚动松手后的惯性衰减」，但参数化路径不同（内建 spline vs 闭式指数）。

---

## 附：本材料未覆盖、可能需补强的点

1. 本地滚动模式选区是否跨 previous 页（上游 `selectionPages()` 明确不含 previous，见 §5.3）。
2. 本地是否暴露「标题/正文独立坐标系」「`allowChapterCrossing` 开关」的等价（上游 §5.1 `ReaderSelection`）。
3. 本地 `revision` 等价机制：上游用 `revision xor revisionSalt` 触发重绘；本地靠 `clearParagraphs()` 整章重建（见 §2.2），两者触发粒度不同。
4. 上游 `ReaderPage.elements` 含 Review/Action/RoleCast/BgmScene/Spacer/Rule 等类型，本地 `LocalReaderLine.items` 仅 text/image 两类——需确认本地是否需要这些类型（本任务书范围为「页层取证」，未要求判定是否缺失）。
