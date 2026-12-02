# 阅读体验差距清单（本地阅读器 vs 上游 legado）

生成日期：2026-11-17 / 对应 HEAD `85333ff` / 上游 `bba5c64`

## 0. 这份清单是什么，不是什么

**是**：按「用户能感觉到什么」排序的阅读体验差距盘点，每条带可复查的 `文件:行` 证据。

**不是**：`docs/parity/TXT-READER.md`（296 行）与 `docs/parity/READER-CONFIG.md`（189 行）的替代品。那两张表盘的是「**有没有对应代码落点**」，一张表单行对应一个开关或一个行为。本清单盘的是「**读起来是不是一回事**」。

这个区别是整份文档的存在理由：七表合计 1039 条「已接」里，绝大多数只证明代码在正确位置跑起来了，不证明排版精度、滚动流畅度、翻页手感与上游一致。所以会出现「表看起来快满了、用起来还是差很多」的现象。

**取证方式**：全部静态核实（读源码 + grep 命中数对比），**没有一条上机跑过**。凡是我没亲自打开验证的，在第 11 节单独列出。

---

## 1. 一句话结论与数字速览

阅读体验的差距不是「散在几百个细节上」，而是集中在**五个层次**，越靠前越影响手感：

- **第一层 整块功能不存在**：5 项，约 3.0 万行上游代码本地零对应。朗读、页数预估、BGM、角色胶囊、章节摘要/模拟追读。
- **第二层 信息在解析阶段就丢了**：2 项。HTML 富文本在进排版引擎之前就被剥成纯文本，渲染端拿不到样式信息。这是整份清单里「修一处、收益面最大」的一条。
- **第三层 机制在但形态降级**：9 项。分页、缓存、邻章预排都做了，但做成了「整章一次成型」「key 不含尺寸」「按条数淘汰」这类退化形态，表现为卡顿与掉帧。
- **第四层 精度与语义差异**：6 项。断行算法、图片对齐、占位字、高亮边框、src 参数、续行缩进。
- **第五层 界面与交互细节**：3 项。每本书独立翻页动画、墨水屏动画档、大图预览缩放。

数字对照：

- 上游阅读域 **304 文件 / 86,013 行**（`feature/reader` + `ui/book/read` + `ui/book/readaloud` + `pageestimate` + `help/readaloud` + `domain/model/readaloud` + `service/readaloud`）
- 本地阅读域 **17 文件 / 22,145 行**（`entry/src/main/ets/reader/` 7 文件 + 10 个阅读相关页）
- 比值 **3.9 : 1**（行数）与 **18 : 1**（文件数）。文件数差 18 倍主要是 ArkUI 一个 struct 只有一个 `build()`、不能像 `@Composable` 那样拆文件，所以行数比更有参考价值

---

## 2. 第一层：整块功能不存在

这五项不是「少了个开关」，是**整条链路没有**。用户点进去要么弹「尚未迁移」，要么根本没有入口。

### A1 朗读（TTS 播放）—— 缺口最大的一项

**用户感觉**：底栏第 4 个按钮（朗读图标）点了弹提示「朗读播放尚未迁移」，读不出声。

**上游体量**：

- `ui/book/readaloud` 45 文件 / 15,823 行（整页播放器、播放控制、语速音量、段落跟随高亮）
- `help/readaloud` 53 文件 / 10,558 行，其中 `cast/` 25 文件 7,432 行（多角色）、`playback/` 20 文件 2,111 行、`segment/` 3 文件 327 行、`effect/` 2 文件 380 行、`speech/` 2 文件 200 行、`resolve/` 1 文件 108 行
- `domain/model/readaloud` 14 文件 / 1,080 行
- `service/readaloud` 2 文件 / 594 行
- `feature/reader/core/readaloud` 2 文件 / 271 行（`ReaderReadAloudChapter.kt`、`ReaderVisibleTextPositionPolicy.kt`）

**本地现状**：

- `textToSpeech` / `CoreSpeechKit` 在 `entry/src/main/ets/` 下 **0 命中**
- `entry/src/main/ets/pages/ReaderPage.ets:3952` 处 `else if (kind === 'voice') { this.onUnavailableAction('朗读播放尚未迁移'); }`
- 数据层有四个文件（`data/HttpTtsImporter.ets`、`data/ReadAloudVoiceRepository.ets`、`model/ReadAloudVoice.ets`、`model/HttpTts.ets`），但**唯一消费方是备份读写**
- `entry/src/main/ets/pages/ReaderAloudSettingsPage.ets` 241 行是设置底浮层，不含播放

**可用能力**：`@kit.CoreSpeechKit` 的 `@hms.ai.textToSpeech` 在 SDK 里可用（`@since 4.1.0(11)`，当前基线 `6.0.0(20)` 够）。但只有「读文本」这一层，分段、多角色、段落跟随高亮、断点续读、定时关闭、蓝牙/后台播放全要自己写。

**工作量判断**：这是本清单里唯一需要「新起一个功能域」的项。按上游 15,823 + 10,558 行的体量，砍掉多角色与音效后仍有 8,000 行量级。**不建议与其他项混在同一批**。

### A2 全书页数预估

**用户感觉**：没有「本书共 N 页 / 当前第 M 页」。

**上游**：`ui/book/read/pageestimate` 8 文件 / 1,126 行 —— `ChapterPageEstimator.kt`、`ExactChapterPageCountStore.kt`、`HeuristicPageEstimator.kt`、`PageEstimateCalibrationStore.kt`、`PageEstimateConfig.kt`、`PageEstimateMetrics.kt`、`WholeBookPageCoordinator.kt`、`WholeBookPageIndex.kt`。

**本地现状**：`PageEstimate` 全仓只有 **2 处命中，且都是注释**：

- `entry/src/main/ets/data/ReaderSettingsRepository.ets:288`：「这个开关实际只进 `PageEstimateConfig` 的布局签名（`PageEstimateConfig.kt:23/61`）」
- `entry/src/main/ets/pages/ReaderPage.ets:316`：`useZhLayout` 的注释提到 `PageEstimateConfig.kt:23`

即：两个设置项（自定义中文分行、某排版开关）**写了「参与页数预估签名」的注释，但页数预估本身不存在**——注释描述的是一个未实现的上游机制。

### A3 BGM 背景音乐

**用户感觉**：翻页/章节切换没有背景音乐，也没有配乐胶囊。

**上游**：`BackgroundMusic` 相关 + `help/readaloud/effect/` 2 文件 380 行；段落级 `BgmScene` 标注（`feature/reader/core/model/ReaderPage.kt:322-328`）。

**本地现状**：`BackgroundMusic` / `BgmScene` **0 命中**。仅有选字菜单两条文案 `menu_insert_bgm_before` / `menu_insert_bgm_after`（`data/ReaderSelectionMenu.ets:45-46`、`pages/ReaderSettingsPage.ets:76-77`）——菜单项在，插入后无人读取。

### A4 角色胶囊（cast）

**用户感觉**：多角色朗读时看不到「谁在说话」的胶囊标注。

**上游**：`feature/reader/core/cast` 4 文件 / 586 行 —— `CastCapsuleGeometry.kt`、`CastCapsuleStyle.kt`、`CastMarkers.kt`、`CastSyntax.kt`；消费方 8 个文件（含 `ReaderCanvasSurface.kt` 渲染、`CastCapsuleStyleScreen.kt` 样式页、`CastRenderOptions.kt`）。

**本地现状**：`RoleCast` / `castCapsule` / `CastAssignment` / `multiRole` 全部 **0 命中**。

**依赖**：属于 A1（朗读）的一部分，随 A1 一起做，不单独开工。

### A5 章节摘要 / 模拟追读

**用户感觉**：没有「本章摘要」「模拟追读」这两个能力。

**上游**：`ui/book/read/sheet/ChapterSummarySheet.kt`、`SimulatedReadingSheet.kt`。

**本地现状**：`simulatedReading` / `模拟追读` / `chapterSummary` 全仓 **1 处命中**（动作池里的 id），无任何实现。

**备注**：这两项的正文来源依赖 AI 或书源，按 `docs/PROJECT.md` 属于「随在线服务一起做」。

---

## 3. 第二层：信息在解析阶段就丢了

这一层的特点是：**不是渲染端画不出来，是渲染端拿不到数据**。改渲染没用，必须从导入链改起。

### B1 HTML 富文本整条链路（本清单性价比最高的一条）

**用户感觉**：EPUB 里的颜色、粗体、斜体、下划线、字号大小变化、上标下标、超链接、引用块、项目符号，**全部消失，一律变纯文本**。

**上游链路**：

- 导入：`app/src/main/java/io/legado/app/model/localBook/EpubFile.kt:201` `var bodyString = bodyElement.outerHtml()`，最后 `:181-182` `return HtmlFormatter.formatKeepImg(html)` —— **保留 HTML 标签**
- 解析：`app/src/main/java/io/legado/app/feature/reader/platform/AndroidReaderHtmlSourceResolver.kt:187` `HtmlCompat.fromHtml(html, FROM_HTML_MODE_COMPACT)` → `Spanned`
- 取样式：同文件 `:155-184` `styleAt(text: Spanned, index: Int)` 提取 12 个字段
- 数据结构：`app/src/main/java/io/legado/app/feature/reader/core/source/ReaderChapterSource.kt:82-94`

```kotlin
data class ReaderInlineSourceStyle(
    val colorArgb: Int? = null,
    val backgroundArgb: Int? = null,
    val fontWeight: Int? = null,
    val italic: Boolean? = null,
    val underline: Boolean = false,
    val strikeThrough: Boolean = false,
    val link: String? = null,
    val fontSizeScale: Float = 1f,
    val fontFamily: String? = null,
    val superscript: Boolean = false,
    val subscript: Boolean = false,
)
```

- 合并进排版样式：`app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderChapterBlockMeasurer.kt:737-748` `private fun ReaderTextStyle.merge(override: ReaderInlineSourceStyle): ReaderTextStyle`

**本地现状**：

- `entry/src/main/ets/data/EpubRepository.ets:928` 一行全剥：`.replace(/<[^>]+>/g, '')`
- `entry/src/main/ets/data/LocalTextSemantics.ets:1-7` 数据结构只有五字段，**没有任何样式字段**：

```ets
export interface LocalSemanticPart {
  kind: 'text' | 'image';
  value: string;
  startPosition: number;
  endPosition: number;
  leadingIndent: boolean;
}
```

**易误判点（已排除）**：全仓 `fontSizeScale` 有 22 处命中，但那**全是标题分段的缩放**（`data/ReaderTitleSegmentation.ets:18`、`pages/ReaderPage.ets:4753/4791/4849/4856/4859/4871`），与正文富文本无关。不要拿这 22 处当「富文本已实现」的证据。

**改起来的真实链路**（四处一起改才有效）：

1. `data/EpubRepository.ets` 的 htmlToText：改成「按标签区间产出富文本 run 列表」，不要整段剥
2. `data/LocalTextSemantics.ets` 的 `LocalSemanticPart`：加可选的 `style` 字段（对应上游 11 个字段）
3. `pages/LocalReaderPaginator.ets`：分页时同一段内不同样式要能拆成多个 line item（现在一段一个 part）
4. `reader/ReaderCanvasSurface.ets`：绘制时按 run 换 paint 属性（颜色/字重/斜体/下划线/删除线/字号缩放/基线偏移）

**风险**：`LocalSemanticPart` 是全阅读域的核心数据结构，`pages/LocalReaderPaginator.ets` 787 行与 `reader/ReaderCanvasSurface.ets` 3,275 行都吃它。改成「可选字段」能保持向后兼容，但不能一次全改完——建议先只做「颜色 + 粗体 + 斜体 + 下划线」四项，其余留字段不实现。

### B2 超链接跳转

**用户感觉**：EPUB 里的链接点不动。

**上游**：`AndroidReaderHtmlSourceResolver.kt:175` 提取 `URLSpan` → `ReaderInlineSourceStyle.link`；点击处理 `app/src/main/java/io/legado/app/ui/book/read/ReadBookController.kt:594-595`。

**本地**：`URLSpan` / `linkHref` / `openLink` **0 命中**。

**依赖**：B2 是 B1 的下游。B1 不做，`link` 字段无处存。

---

## 4. 第三层：机制在，但形态降级

这一层最容易被「表里写已接」掩盖：**功能确实有，但实现形态是退化的**，表现为卡顿、掉帧、翻章顿挫。

### C1 断行交给系统，不是自写三分支

**用户感觉**：中文标点出现在行首、行尾留白不自然、两端对齐后字距忽宽忽窄。**这点我没法用 grep 证明差多少**，只能证明机制不同。

**上游**：`app/src/main/java/io/legado/app/feature/reader/core/layout/ChineseLineBreaker.kt` 232 行，三个模式 `Mode.HANG` / `PULL_PREVIOUS` / `REWIND`，配两张 closing/opening 标点表。

**本地**：`entry/src/main/ets/reader/ReaderTextLayoutEngine.ets` 434 行，`:223` `wordBreak: text.WordBreak.BREAK_WORD`、`:229` `paragraph.layoutSync(layoutWidthPx)`，`:201-204` 注释自承「由系统按 WordBreak.BREAK_WORD + locale 处理」；另有 `:278-320 reclaimTrailingSpaces` 补偿，`:312` 阈值 `contentWidthVp * 0.75` 是近似值。

**另有一处**：`entry/src/main/ets/pages/LocalReaderPaginator.ets:464-467` 注释「标题不走系统断行引擎」，`:155 toClusters` 逐 cluster 硬切——标题与正文用两套断行，上游是同一套。

### C2 分页整章一次成型，没有流式发布

**用户感觉**：打开 3 万字的章要等整章排完才出第一页；翻章时整表替换，画面跳一下。

**上游**：`app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderPartialPagePolicy.kt:27-43` `shouldPublishPage`（`:6-8` 注释「每成型一页就 channel.trySend」）。

**本地**：`shouldPublishPage` **0 命中**；`rebuildReaderPages` 同步一次产出整章 `LocalReaderPage[]`（`pages/LocalReaderPaginator.ets:541 return pages`）。

### C3 没有章节分页快照

**用户感觉**：重新进同一章要重排；切回上一章不记得原来在第几页。

**上游**：`core/navigation/ReaderChapterPaginationSnapshot.kt:3-22` 存 `pageStarts` / `contentEnd` / `generation`，持久化在 `app/src/main/java/io/legado/app/model/ReadBook.kt:615-672` `readerPaginationSnapshots`。

**本地**：`PaginationSnapshot` / `pageStarts` **0 命中**；`localReaderPages` 只存页对象，不存每页起始偏移表。

### C4 没有滚动页绘制缓存

**用户感觉**：长章滚动时反复重绘同一批页，掉帧。

**上游**：`ScrollPageDrawCache.kt:39-62`，8 条 LRU，key 按 `System.identityHashCode(elements)`。

**本地**：`ScrollPageDrawCache` **0 命中**；`reader/ReaderCanvasSurface.ets:909-917` 的 `scrollWindowGeometry` 只有几何数据，且**仅选区激活期间**才登记。

### C5 图片缓存 key 不含尺寸

**用户感觉**：同一张图换尺寸显示要重解，滚动时图片慢慢浮现。

**上游**：`core/model/ReaderImageCachePolicy.kt:5` key = `"${element.source}|${bounds.width.toInt()}x${bounds.height.toInt()}"`，`:9` `withGeneration`。

**本地**：`entry/src/main/ets/reader/ReaderCanvasSurface.ets:922` `imageCache: Map<string, PixelMap>`；`:968` `this.imageCache.set(source, pixelMap)` —— **key 只有 source**。上限 `:931` `IMAGE_CACHE_LIMIT = 32`。

### C6 气泡图按条数淘汰，不按字节

**用户感觉**：有大气泡图的书滚动时图反复消失重载。

**上游**：`platform/ReaderTextBackgroundLoader.kt:26-30`，`LruCache(maxOf(16MB, maxMemory/8))`，`sizeOf = allocationByteCount`。上游注释明确写「按条数会让 18MB 大图一进就被挤出去」。

**本地**：`reader/ReaderCanvasSurface.ets:932` `BG_IMAGE_CACHE_LIMIT = 16`（按条数）。

### C7 没有 SVG 路径缓存

**上游**：`platform/ReaderPageDecorationDrawCache.kt:154` `object ReaderSvgPathCache`。

**本地**：`ReaderSvgPathCache` **0 命中**；`reader/ReaderCanvasSurface.ets:2942` 注释「本地高亮规则没有 SVG 路径字段，按实线画」。

### C8 邻章预排只在滚动模式生效

**用户感觉**：分页模式下翻到下一章要等；滚动模式才顺。

**本地**：`entry/src/main/ets/pages/ReaderPage.ets:2269` `private prefetchAdjacentChapters()` 首句 `if (!this.usesCanvasScroll()) { return; }`，`:2261` 注释「分页模式翻章是整表替换，预排邻章只会白占内存」。

**这是本地自己做的取舍**，不是遗漏。要不要改取决于是否接受内存涨。

### C9 正文整本读入内存

**用户感觉**：超大 TXT（几十 MB）打开慢、内存占用高。

**上游**：流式回调（`ReaderPaginator` 分块喂）。

**本地**：`data/BookRepository.ets:2732 readTextFileAsync` 内部有分块（`:2739` `chunkSize = 512 * 1024`），但**最终拼成整串返回**（`:2073` `const content = await BookRepository.readTextFileAsync(...)`）。目录扫描同理（`:2439` `if (scannedBytes + width > 512000) { end = cursor; break; }` 只是扫描窗口，正文仍整本读）。

---

## 5. 第四层：精度与语义差异

### D1 图片「小图自动行内」阈值单位错配（发现的真 bug）

**这是一条实质性 bug，不是「实现方式不同」。**

**上游**：`feature/reader/core/layout/ReaderChapterBlockMeasurer.kt:106` `standaloneImageThresholdPx: Float = 80f`，`:471-472` 用 `size.widthPx >= threshold || size.heightPx >= threshold` 判「大图」——**宽或高任一 ≥ 80** 就按整图排版。注意是 `>=` 且是 `||`。

**本地**：`entry/src/main/ets/pages/LocalReaderPaginator.ets:404-408`

```ets
const inlineStyle = normalizedImageStyle === 'TEXT' ||
  (normalizedImageStyle === 'DEFAULT' &&
    sourceWidth < standaloneImageThreshold && sourceHeight < standaloneImageThreshold);
```

两处不同：

1. **判据从「或」变成「且」**：上游宽或高任一够大就当整图；本地要宽**和**高都小才当行内图。结果：一张 200×50 的横条图，上游当整图，本地当行内小图。

2. **单位错配（更严重）**：本地 `imageSizes` 存的是 **vp**（`pages/ReaderPage.ets:5711-5716` `width: context.px2vp(widthPx)`、`:5775-5780` 同理），阈值传的也是 **vp**（`:2381` / `:2519` / `:4439` 三处 `context.px2vp(80)`）。看着自洽——但上游的 80 是 **px**（变量名就叫 `standaloneImageThresholdPx`）。在密度 3.5 的设备上换算：
   - 上游 80px ≈ **22.9vp**
   - 本地 `px2vp(80)` = **80vp**
   - 即本地阈值比上游**宽了 3.5 倍**

   后果：上游会当整图排版的中等图片（比如 80×80px 的插图，换算 22.9vp），本地仍然当行内小图塞进文字流。

**要改的话**：判据改 `||` + `>=`，阈值传 **22.9** 或用 px 统一比较。但改完要重验——现在用户看到的排版是「便宜的那一版」，改成上游口径后**图上会变大变多**，属于观感变化，得让用户确认方向。

### D2 图片左/右对齐不存在

**上游**：`legacy/LegacyReaderChapterPaginator.kt:154-158`

```kotlin
val imageAlignment = when (bookImageStyle) {
    "LEFT" -> ReaderTextAlignment.START
    "RIGHT" -> ReaderTextAlignment.END
    else -> null
}
```

**本地**：`"LEFT"` / `"RIGHT"` 在 `pages/ReaderPage.ets` **0 命中**；`READER_IMAGE_STYLE_OPTIONS`（`:79-84`）只有四档 `DEFAULT` / `FULL` / `TEXT` / `SINGLE`。

**注意**：上游 UI 也只有四档（`ReadBookMenuBarFloating.kt:308-310` 三个 + 默认），`LEFT`/`RIGHT` 是**书级 `imageStyle` 数据里的值**，不是 UI 选项。所以本地缺的是「读入别的客户端设置过 LEFT/RIGHT 的书时的回落」，不是缺 UI 档位。

### D3 图片 src 参数解析（style / width / click）

**上游**：`legacy/LegacyReaderImageOptionsResolver.kt:18-58` 解析 `src` 尾随的 `,{...}` JSON，取 `style` / `width` / `pclick` / `click`。整图也带动作（`ReaderChapterBlockMeasurer.kt:480-482` 注释「整图也要带动作：书源写在 src 尾随 JSON 里的 click（例如唤起章评）」）。

**本地**：`pclick` **0 命中**。

**影响面**：只对在线书源有实际意义（书源往 src 里塞 JSON）。本地 `isLocal` 恒 true，所以**这条实际暂不构成用户可感知差距**——列在这里是为了避免以后判「已接」时误判。

### D4 段评图标占位字 `꧁` 缺失

**上游**：`ReaderChapterBlockMeasurer.kt:53-58` `enum class ReaderInlineImagePlaceholder`，两个字符：`SRC_REPLACE('袮')` 与 `REVIEW('꧁')`。后者是段评图标（`style` 精确为 `"TEXT"` 时用）。

**本地**：`袮` 有 3 处（`pages/ReaderPage.ets:2382` / `:2520` / `:4407`，用于量行内图宽度），`꧁` **0 命中**。

**影响面**：段评本身依赖在线书源，随 A1 域一起做。

### D5 高亮规则的边框三字段与行距留白四字段

**上游**：`feature/reader/core/style/ReaderCharacterStyle.kt:12-14` `borderColorArgb` / `borderWidthPx` / `borderRadiusPx`；`:23-26` `matchSpacingBeforePx` / `matchSpacingAfterPx` / `linePadTopPx` / `linePadBottomPx`。

**本地**：`entry/src/main/ets/data/ReaderHighlightRuleRepository.ets:109-110` 自注「上游多出的 borderColor/borderWidth/borderRadius 三个边框字段本地没有模型，缺失时由 Kotlin 默认值兜底」。

**影响**：备份互通时靠上游默认值兜底，不丢数据；但本地设不了描边与圆角，高亮边框只有实线一种。

### D6 续行缩进 `restLineIndentWidthPx` 缺失

**上游**：`ReaderChapterBlockMeasurer.kt:28` / `:304-309`，`ReaderPaginator.kt:743`。

**本地**：`restLineIndentWidthPx` **0 命中**。首行缩进有，续行缩进没有。

---

## 6. 第五层：界面与交互细节

### E1 翻页动画没有「每本书独立 + 默认(-1) 三级回落」

**用户感觉**：在 A 书里把翻页动画改成「仿真」，去 B 书还是全局设置的那个。

**上游**：`data/entities/Book.kt:274-285 setPageAnim`，三级回落「默认(-1) → 本书配置 → 全局配置」；默认档在 `sheet/PageAnimConfigSheet.kt:19` `R.string.btn_default_s to -1`。

**本地**：`model/Book.ets` 里 `pageAnim` **0 命中**；`grep pageAnim entry/src/main/ets/model/Book.ets` 返回 0。`pages/ReaderPage.ets` 里 `pageAnimation` 是 `@Prop`（`:435`），由全局 `data/ReaderSettingsRepository.ets:216` 供值。`-1` 的 3 处命中（`ReaderPage.ets:4495` / `:4508` / `:7047`）全是「未就绪时返回 -1」的无关用法。

**动画本体不缺**：`READER_PAGE_ANIMATION_LABELS`（`pages/ReaderPage.ets:124`）六档 `覆盖/滑动/仿真/滚动/淡入淡出/无动画`，对应上游 `constant/PageAnim.kt:8-17` 的 0..5 六常量；四档速度 `[240, 300, 360, 540]`（`ReaderPage.ets:3201` / `:3340`）对应 `ReaderPageTurnSpeed.kt:19-32`。折页阴影三色也对齐（`reader/ReaderPageCurl.ets:68-70` vs 上游 `0x99111111/0x4D111111/0x73333333`）。

**所以缺的只是「选择层」**：每本书的字段 + 默认档，约 100 行量级，是这一层里最便宜的。

### E2 墨水屏动画档 `pageAnimEInk` 缺失

**上游**：`help/config/ReadBookConfig.kt:562` `pageAnimEInk: Int = 4`，`:934-940` `curPageAnim()` 按是否墨水屏分叉。

**本地**：`pageAnimEInk` **0 命中**；`pages/AppLabSettingsPage.ets` 只有「显示墨水屏选项」的开关，不影响动画。

### E3 大图预览无缩放、无长按保存

**上游**：`sheet/PhotoSheet.kt:45-98`，PhotoView 支持双指缩放 + `saveImageToGallery`。

**本地**：`pages/ReaderPage.ets` 有 `imagePreviewVisible` / `imagePreviewUri`（`:485-486`）与大图浮层，但只有 `Image(...).objectFit(ImageFit.Contain)`，**无缩放、无长按保存**（`PhotoView` / 缩放相关 0 命中）。

---

## 7. 已被证伪的误判（防止再次写进任务书）

这一节很重要：过去几轮我或子代理都曾把下列项目误判为「本地缺失」，实际都能查到落点。列出来避免重复排查。

| 曾被误判为缺 | 真相 | 证据 |
| --- | --- | --- |
| 翻页动画本体（六档）缺 | 六档枚举、标签、四档速度、折页三阴影全齐 | `pages/ReaderPage.ets:124` / `reader/ReaderCanvasSurface.ets:31-64` / `reader/ReaderPageCurl.ets:68-70` |
| `fontSizeScale` 0 命中 = 富文本没做 | 有 22 处，但全是**标题分段**缩放，与正文富文本无关 | `data/ReaderTitleSegmentation.ets:18`、`pages/ReaderPage.ets:4753` 等 |
| 段落缓存没有 | 有，还比上游直接，1024 条 | `reader/ReaderCanvasSurface.ets:918-921` `PARAGRAPH_CACHE_LIMIT = 1024` |
| 四页窗口 / 页身份没有 | 都有 | `reader/ReaderCanvasSurface.ets:423-461` `ReaderCanvasWindow.of`、`reader/ReaderPageIdentity.ets` 160 行 |
| 邻章页进窗口表没有 | 有（只是仅滚动模式预排） | `pages/ReaderPage.ets:2163` `mergeAdjacentChapterPages` |
| 章末 20dp 留白没有 | 有 | `pages/ReaderPage.ets:5906` `scrollEndPaddingPx = vp2px(20)` + `reader/ReaderCanvasSurface.ets:772`/`:1559` |
| 高亮规则页没有 | 有完整规则页 | `pages/ReaderHighlightRuleSheet.ets` 885 行、`pages/ReaderMarkingEditor.ets` 555 行 |
| 目录页没有 | 有，1162 行 | `pages/CatalogPage.ets` |
| 阅读搜索没有 | 有，599 行独立页 | `pages/ReaderSearchPage.ets` |
| 两端对齐 / 底部逐列对齐没有 | 都有 | `pages/LocalReaderPaginator.ets:298` `stretchableGaps`、`pages/ReaderPage.ets:6064-6074` `bottomJustifyGapPx` |
| 分栏四档没有 | 有 | `data/ReaderColumnMode.ets:51-58` |

---

## 8. 体量对照（作为量级参考，不是结论）

### 8.1 上游阅读域

| 目录 | 文件 | 行数 |
| --- | --- | --- |
| `feature/reader`（排版核心） | 68 | 12,918 |
| `ui/book/read`（阅读界面） | 114 | 43,914 |
| `ui/book/readaloud`（朗读界面） | 45 | 15,823 |
| `ui/book/read/pageestimate` | 8 | 1,126 |
| `help/readaloud`（朗读引擎） | 53 | 10,558 |
| `domain/model/readaloud` | 14 | 1,080 |
| `service/readaloud` | 2 | 594 |
| **合计** | **304** | **86,013** |

`feature/reader` 内部细分（排版精度相关）：

| 子目录 | 文件 | 行数 |
| --- | --- | --- |
| `core/layout` | 6 | 2,295 |
| `core/model` | 14 | 1,161 |
| `core/transition` | 6 | 677 |
| `core/cast` | 4 | 586 |
| `core/selection` | 7 | 503 |
| `core/navigation` | 3 | 438 |
| `core/source` | 3 | 435 |
| `core/gesture` | 5 | 270 |
| `core/readaloud` | 2 | 271 |
| `core/style` | 2 | 200 |
| `core/accessibility` | 1 | 22 |
| `platform` | 7 | 833 |
| `legacy` | 5 | 1,374 |
| 根目录 | 3 | 3,853 |

### 8.2 本地阅读域

| 文件 | 行数 | 角色 |
| --- | --- | --- |
| `pages/ReaderPage.ets` | 8,288 | 阅读主页面（God Object） |
| `pages/ReaderSettingsPage.ets` | 4,353 | 阅读设置 |
| `reader/ReaderCanvasSurface.ets` | 3,275 | 画布渲染 |
| `pages/CatalogPage.ets` | 1,162 | 目录 |
| `pages/ReaderHighlightRuleSheet.ets` | 885 | 高亮规则 |
| `pages/LocalReaderPaginator.ets` | 787 | 分页器 |
| `pages/ReaderSearchPage.ets` | 599 | 阅读搜索 |
| `pages/ReaderMarkingEditor.ets` | 555 | 标注编辑 |
| `reader/ReaderTextLayoutEngine.ets` | 434 | 断行引擎 |
| `pages/ReaderTextProcessingSheet.ets` | 406 | 正文处理 |
| `reader/ReaderPageCurl.ets` | 390 | 折页几何 |
| `reader/ReaderTextBackground.ets` | 272 | 文字背景图 |
| `pages/ReaderAloudSettingsPage.ets` | 241 | 朗读设置（无播放） |
| `reader/ReaderPageIdentity.ets` | 160 | 页身份 |
| `reader/ReaderBodyOnlyFilter.ets` | 152 | 正文折叠 |
| `reader/ReaderCanvasStyleCodec.ets` | 124 | 画布样式编解码 |
| `pages/ReaderBookmarkEditor.ets` | 62 | 书签编辑 |
| **合计** | **22,145** | |

### 8.3 三个不能直接比的理由

1. **ArkUI 一个 struct 只有一个 `build()`**，Compose 的 `@Composable fun` 可以一个文件一个函数。上游 304 文件里 8 个不含 `@Composable`（6,281 行纯类型常量），import 占 9%。所以文件数比（18:1）严重失真，行数比（3.9:1）更可信。
2. **上游 86,013 行里有 15,823 + 10,558 + 1,080 + 594 = 28,055 行是朗读域**，本地完全没有。扣掉朗读，上游是 57,958 行 vs 本地 22,145 行 = **2.6 : 1**。
3. **上限参照**：本地 `ReaderPage.ets` 8,288 行已经是 God Object（`pages/Index.ets` 更是 10,189 行）。上游那种「114 个文件每文件 385 行」的组织方式在 ArkUI 里做不到，硬追行数只会把更多东西塞进同一个 struct。

---

## 9. 建议的推进顺序

按「投入产出比 × 用户可感知度」排：

| 序 | 项 | 预估量级 | 为什么这个位置 |
| --- | --- | --- | --- |
| 1 | **E1 每本书翻页动画 + 默认档** | ~100 行 | 最便宜，纯数据层 + 一个选择项，立刻可见 |
| 2 | **D1 图片阈值单位修正** | ~10 行 | 真 bug，改两处判据。但要先让用户看改前改后差异并确认方向（图会变大变多） |
| 3 | **C5 图片缓存 key 加尺寸** | ~30 行 | 一处 key 拼接，滚动掉帧直接改善 |
| 4 | **C6 气泡图按字节淘汰** | ~20 行 | 同上一类，改常量与 sizeOf |
| 5 | **C4 滚动页绘制缓存** | ~150 行 | 长章滚动流畅度的主要来源 |
| 6 | **B1 富文本（先做颜色/粗/斜/下划线四项）** | ~400 行 | 受众最广，但要动核心数据结构，建议单独一批 |
| 7 | **C2 流式分页 + C3 章节快照** | ~500 行 | 开头与翻章流畅度，改动面在分页器而非渲染 |
| 8 | **D6 续行缩进 / D5 高亮边框 / D2 图片对齐** | ~150 行 | 精度补丁，逐条独立可做 |
| 9 | **E3 大图预览缩放保存** | ~100 行 | 独立浮层，与主链路隔离 |
| 10 | **C1 自写断行引擎** | ~800 行 | 成本最大、收益最难量化。建议放到最后，或明确「接受系统断行」并登记为已知差异 |
| 11 | **A1 朗读 + A4 角色胶囊** | ~8,000 行 | 新功能域，独立任务书 |
| 12 | **A2 页数预估 / A3 BGM / A5 摘要** | ~1,500 行 | 依赖 A1 或在线服务 |

**不建议的做法**：把这 12 项写成一份任务书。理由：第 1–5 项是「小补丁」、第 6–7 项动核心结构、第 11 项是新功能域，三种性质的活放一起会让实现方在批次边界上做出错误的取舍（比如为了「一批做完」把 B1 降级成「只加字段不实现」）。

---

## 10. 与其他文档的关系

| 文档 | 管什么 | 与本文档的分工 |
| --- | --- | --- |
| `docs/parity/TXT-READER.md`（296 行） | 逐行「有没有代码落点」 | 本文档不替代它；本文档补的是「落点了但形态不对」 |
| `docs/parity/READER-CONFIG.md`（189 行） | 逐行设置项 | 同上 |
| `docs/FEATURES.md` | 产品交付口径「用户能用什么」 | 本文档是技术差距，FEATURES 是用户视角 |
| `docs/KNOWN-ISSUES.md` | 已知问题台账 | 本文档第 2–6 节的每一条，定案后应登记进去 |
| `docs/ARCHITECTURE.md` | 架构判定 | 本文档第 8.3 节的组织差异可与它第七节互补 |

**建议**：本文档定案后，把第 2–6 节的 25 条按「要接 / 不接 / 顺延」定性，逐条登记进 `docs/KNOWN-ISSUES.md`，并在 `docs/parity/` 对应表里把「代码有但形态降级」的行加上差异说明。

---

## 11. 我没验证的部分（必须明确）

**全部 25 条都是静态取证**，没有一条在模拟器上跑过。具体：

- 我没有打开过任何一本 EPUB 确认富文本到底是怎样被剥掉的（只读了 `EpubRepository.ets:928` 那行正则）
- 我没有长距离滚动过长章，不知道实际掉帧到什么程度（C4/C5/C6 的「用户感觉」是我按机制推的，不是实测）
- 我没有跑过「3 万字章打开要多久」（C2）
- D1 的单位错配是我按 `px2vp(80)` 与 `px2vp(widthPx)` 两侧都是 vp 推的，逻辑上成立，但**没有在设备上量过一张 80×80px 的图究竟落成行内还是整图**
- C1 断行差异**没法用 grep 量化**，只知道机制不同（自写三分支 vs 系统 BREAK_WORD），不知道视觉上差几像素、差在哪些标点上
- 浅色模式全跳过（仓库约束：功能照做、验收只走深色主路径）
- 真机性能未测（模拟器与真机的 Canvas 绘制差异可能很大）

**下一轮如果要动其中任何一条**，第一步必须是上机取证，而不是直接改代码。特别是 D1：改完图会变大变多，用户得先看一眼改前改后。

---

## 12. 快速索引（代码锚点）

| 主题 | 本地锚点 |
| --- | --- |
| 富文本剥标签 | `entry/src/main/ets/data/EpubRepository.ets:928` |
| 语义结构定义 | `entry/src/main/ets/data/LocalTextSemantics.ets:1-7` |
| 断行引擎 | `entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:223`/`:229` |
| 分页器 | `entry/src/main/ets/pages/LocalReaderPaginator.ets:189` `paginate` |
| 画布渲染 | `entry/src/main/ets/reader/ReaderCanvasSurface.ets` |
| 图片缓存 | `entry/src/main/ets/reader/ReaderCanvasSurface.ets:922`/`:968`/`:931-932` |
| 滚动页几何 | `entry/src/main/ets/reader/ReaderCanvasSurface.ets:909-917` |
| 图片阈值传参 | `entry/src/main/ets/pages/ReaderPage.ets:2381`/`:2519`/`:4439` |
| 图片尺寸换算 | `entry/src/main/ets/pages/ReaderPage.ets:5711-5716`/`:5775-5780` |
| 图片样式四档 | `entry/src/main/ets/pages/ReaderPage.ets:79-84` |
| 翻页动画六档 | `entry/src/main/ets/pages/ReaderPage.ets:124` |
| 邻章预排 | `entry/src/main/ets/pages/ReaderPage.ets:2269` `prefetchAdjacentChapters` |
| 朗读未迁移 | `entry/src/main/ets/pages/ReaderPage.ets:3952` |
| 高亮规则模型 | `entry/src/main/ets/data/ReaderHighlightRuleRepository.ets:109-110` |
| 章节字数 | `entry/src/main/ets/data/BookRepository.ets:2038` |
| 正文整本读 | `entry/src/main/ets/data/BookRepository.ets:2732` `readTextFileAsync` |
