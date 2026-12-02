# 阅读域上游算法取证

> 本文为取证产物，只答「上游怎么做的」「本地现在是什么」。不改代码、不给实现建议。
> 上游 = N:\HarmonyProjects\legado-with-MD3（HEAD bba5c64，唯一证据源）；本地 = N:\HarmonyProjects\legado-with-md3-harmonyos（HEAD 85333ff）。
> 上游路径相对仓库根 app/src/...，本地路径相对仓库根 entry/src/...。SDK = D:/Program Files/Huawei/DevEco Studio/sdk/default/。
> 第 10、11 项按任务书要求前置。

## 0 开工状态
- 上游 HEAD：bba5c64（git log --oneline -1 核对一致）。
- 本地 HEAD：85333ff（核对一致）。
- 工作区：不 clean。git status --short 有 M entry/src/main/ets/data/BookRepository.ets、M entry/src/main/ets/model/Book.ets；用户明确说明「有其他对话并行运行可以忽略」。按规矩 6，本轮未检查这些改动内容、未改任何文件、未提交。
- 环境注：PowerShell 无 grep，检索用 git -C 或工具 grep/read。
- 本轮全程只读：仅 read / grep / glob 与 SDK .d.ts 声明文件路径；未写源码。

---

## 10 页数预估（决定性判断：本地不做）

### 10.1 上游怎么做的
- 生产调用点唯一：app/src/main/java/io/legado/app/model/ReadBook.kt:437 val layoutGeneration = wholeBookPageCoordinator.requestEstimate(...)，位于 requestWholeBookPageEstimate()（ReadBook.kt:372），由 loadContent 在 ReadBook.kt:368 调用。其余 requestEstimate 命中均为测试（app/src/test/java/io/legado/app/ui/book/read/pageestimate/WholeBookPageCoordinatorTest.kt:39 等）。
- 渲染：作为阅读页页脚 decoration，app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderPageDecorationFactory.kt:115 val wholeBook = ReadBook.getWholeBookPageState(...)，:135-147 按 estimated 标志选格式串、:143-147 用 R.string.whole_book_page_estimated_format；文案 app/src/main/res/values-zh-rCN/strings.xml:3545 全文 %1$s / %2$s。状态源 ReadBook.kt:488 fun getWholeBookPageState(chapterIndex, localPageIndex)。
- 生效 gate：app/src/main/java/io/legado/app/model/FullBookPaginator.kt:45 fun isNeeded(): Boolean = hasActiveFullBookPageTip(...)——只有页脚 tip 配了整书页数占位（ReadTipType.kt:34 tipWholeBookPage=19 / :35 tipWholeBookPageAndProgress=20、FULL_PAGE_INDEX / FULL_PAGE_SIZE 占位）才需要；:21-24 非本地书/未配置则 stop 不预估。
- 消费判定：有真实渲染消费（页脚 decoration LegacyReaderPageDecorationFactory.kt:135-147），不是只有字段。

### 10.2 要害问题逐条回答（先答①②）
- ① 界面入口：阅读页页脚，不是朗读/听书界面（LegacyReaderPageDecorationFactory.kt:115,135-147）。①过关。
- ② 要不要新数据库表：要。
  - app/src/main/java/io/legado/app/ui/book/read/pageestimate/ExactChapterPageCountStore.kt:43-59 object RoomExactChapterPageCountStore 走 appDb.exactChapterPageCountDao.getByLayout/upsert/deleteChapter（:48/:52-53/:56-57）。
  - 实体 app/src/main/java/io/legado/app/data/entities/ExactChapterPageCountEntity.kt:7-9 @Entity(tableName = "exact_chapter_page_counts", primaryKeys = ["bookId","chapterId","layoutSignature"])，FK 到 Book 见 :13-20，字段 :23-30；注册 app/src/main/java/io/legado/app/data/AppDatabase.kt:157 与 DAO :322 abstract val exactChapterPageCountDao。
  - 另一半 app/src/main/java/io/legado/app/ui/book/read/pageestimate/PageEstimateCalibrationStore.kt:117-121 用 SharedPreferences（getSharedPreferences("page_estimate_calibration", MODE_PRIVATE)），存 5 个流式标定标量（:138-144 putInt/putFloat），无新表。
- ③ 决定性判断：本地不做。理由：②要新数据库表——exact_chapter_page_counts + 新 DAO + FK + 迁移/备份兼容，属高风险数据结构改动；按任务书①②规则直接否决，无需继续取完整算法。

### 10.3 核心算法备查（未否决前取到，39 行全文未超 40 行）
app/src/main/java/io/legado/app/ui/book/read/pageestimate/HeuristicPageEstimator.kt:1-39：
- class HeuristicPageEstimator(private val capacityScale: Float = 0.82f)（:4）。
- :10-19 val glyphWidth = input.textSizePx * 0.95f；val charsPerLine = input.contentWidthPx / glyphWidth.coerceAtLeast(1f)；val capacity = charsPerLine * linesPerPage * capacityScale * calculateParagraphLoss(input)；return bodyPageFraction + titlePageFraction + endPaddingPageFraction。
- 标题高 :22-32；段落断行损耗 :34-38 (1f - ratio * 0.08f).coerceIn(0.7f, 1f)。

### 10.4 本地现在是什么
- entry/src/main/ets/data/ReaderSettingsRepository.ets:288 仅注释「这个开关实际只进 PageEstimateConfig 的布局签名」；entry/src/main/ets/pages/ReaderPage.ets:318 仅注释「只参与分页输入签名」。零实现。
- grep exact_chapter_page_counts|page_estimate_calibration|ExactChapterPageCount 于 entry/src/main/ets/：0 命中。无同名/等价物（改名坑与本项无关，已确认）。

### 10.5 未查到
- 本地页数预估任何实现/表/DAO/改名物：未查到（grep 0 命中）。

---

## 11 BGM（重新定性：上游真做，三条链路）

### 11.1 上游怎么做的（三条链路）

链路 A：正文 BGM 胶囊绘制（纯阅读页，与朗读无关）
- 结构：app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderPaginator.kt:254-262 注释「段首背景音乐胶囊（纯视觉）：不占语义坐标」data class BgmScene(widthPx,heightPx,chapterPosition,paragraphIndex,poolName,trackName) : ReaderMeasuredInlineItem；撑行高 :269-273 is ReaderMeasuredInlineItem.BgmScene -> heightPx。
- 注入源：app/src/main/java/io/legado/app/feature/reader/core/source/ReaderChapterSource.kt:203-216 每段前插入 ReaderChapterInlineSource.BgmScene，注释 :204-205「单占一行…零语义字符，不影响章节偏移」。
- 测量：app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderChapterBlockMeasurer.kt:436-439 is ReaderChapterInlineSource.BgmScene -> inline += ReaderMeasuredInlineItem.BgmScene(widthPx = bgmCapsuleWidthPx(item.poolName,item.trackName), heightPx = bgmCapsuleHeightPx)；默认 :189-190 = 0f。
- 尺寸来源：app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderChapterPaginator.kt:207-221 bgmEnabled / fun bgmWidthOf(pool,track) 调 CastCapsuleGeometry.bgmWidthPx；:254-256 bgmCapsuleWidthPx = ::bgmWidthOf、bgmCapsuleHeightPx = if (bgmEnabled) CastCapsuleGeometry.heightPx(bodyPaint.textSize) else 0f。
- 几何：app/src/main/java/io/legado/app/feature/reader/core/cast/CastCapsuleGeometry.kt:65-72 fun bgmLabel(poolName) = if blank 则 ♪ 否则 ♪ 加池名、BGM_NOTE = ♪；比例 :11 heightRatio=1.35f、:14 textScale=0.8f、:23 padRatio=0.24f、:40 fun heightPx = fontSizePx*heightRatio。
- 组装/绘制：ReaderPaginator.kt:1001-1004 生成 ReaderElement.BgmScene；model app/src/main/java/io/legado/app/feature/reader/core/model/ReaderPage.kt:317-328 data class BgmScene(bounds, paragraphIndex, poolName, trackName, chapterPosition)；绘制 app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:3241-3267 private fun drawBgmScene(...)，:3262-3267 native.drawText(geo.bgmLabel(e.poolName), ...)，底色 CastCapsuleStyleStore.BGM（:3250-3251）；调用点 :2071、:2828。
- 点击入口：app/src/main/java/io/legado/app/ui/book/read/ReadBookScreen.kt:397-405 点胶囊开 BgmSceneSheet；总览 :408-415 BgmSceneTableSheet。
- 开关 gate：app/src/main/java/io/legado/app/model/ReadBook.kt:530 bgmScenes = if (ReadConfig.bgmAssign) BgmSceneStore.labelsForChapter(...) else emptyMap()（:1733-1734 同）；BgmSceneStore.kt:64-67 labelsForChapter 过滤 it.enabled && it.poolName.isNotBlank()；默认 app/src/main/java/io/legado/app/domain/model/settings/ReadAloudSettings.kt:103 val bgmAssign: Boolean = false。

链路 B：BGM 标记来源（用户手动 / AI，非书源注入）
- 实体注释 app/src/main/java/io/legado/app/data/entities/BgmSceneMark.kt:10-12「不往正文里注入任何字符：朗读链路读到的还是原正文，胶囊只是界面上给这段加的视觉标记」。不是书源注入的正文标记。
- 写入路径：app/src/main/java/io/legado/app/ui/book/read/ReadAloudCastDelegate.kt:513-534 fun setBgmScene(intent) -> BgmSceneStore.put(...)（:519-526），由 UI app/src/main/java/io/legado/app/ui/book/read/sheet/BgmSceneSheet.kt:73-93 fun BgmSceneSheet(...)（:65 注释「点击正文胶囊后设定」）经 ReadBookIntent.SetBgmScene 触发。
- 另一写入：AI 分配 app/src/main/java/io/legado/app/help/readaloud/cast/AiSceneAssignUseCase.kt:183 BgmSceneStore.put(...)；删除 :118 clearChapter、跨章继承 :128 bgmSceneDao.getChapter(...chapterIndex-1)。
- 底层 app/src/main/java/io/legado/app/help/readaloud/cast/BgmSceneStore.kt:139-158 suspend fun put(...) -> appDb.bgmSceneDao.put(BgmSceneMark(...))、version++（:157）；总览就地改 ReadAloudCastDelegate.kt:554-559 updateBgmScene。
- 段序号口径 BgmSceneStore.kt:30-33 fun ordinals / :41-53 positionsToOrdinals（渲染/AI/朗读共用）。

链路 C：播放时机（完全绑定朗读服务，无朗读即无播放入口）
- 播放器 app/src/main/java/io/legado/app/help/readaloud/playback/ReadAloudBgmPlayer.kt:20-30 类注释「朗读时的背景音乐轨：与 TTS 各自一条播放器并行跑」，硬约束 :24-26「不抢音频焦点/章节标题不播/只按场景换乐」。
- 唯一持有者 app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:814-820 protected val readAloudBgm by lazy；全部调用点仅在该 service：:368 release、:442 pause、:574 onChapter、:729 resume、:751 pause、:867 pause、:870 syncTo。
- 进度驱动 BaseReadAloudService.kt:865-870 private fun syncBgmToProgress(chapterPosition)：if (!ReadConfig.bgmAssign) 则 pause 并返回，否则 readAloudBgm.syncTo(...)；由 :874-884 updateReadAloudProgressSnapshot 末尾调。换章 :574-580 onChapter(...positionsToOrdinals(semanticContent))。
- 选曲 ReadAloudBgmPlayer.kt:91-110 syncTo（:108 marks.lastOrNull paragraphOrdinal <= ordinal）-> :150 applyMark -> :169 BgmSceneStore.resolve(mark)；BgmSceneStore.kt:218-233 resolve 顺序「指定单首->池内随机」。正则规则选曲辅助 app/src/main/java/io/legado/app/help/readaloud/cast/RegexCastRuleStore.kt:308-316 resolveTrack（:314 过滤 enabled && path 非空 && File.exists）。
- 结论：不在朗读时没有任何 BGM 播放入口——所有播放调用都在朗读 service 内。
- 消费判定：A/B/C 均有真实消费（ReaderCanvasSurface.kt:3241-3267 画、ReadAloudCastDelegate.kt:513-534 写、BaseReadAloudService.kt 播），不是只有字段。

### 11.2 四/五张表字段 + DAO 方法
- app/src/main/java/io/legado/app/data/entities/BgmPoolEntities.kt
  - BgmPoolGroupEntity :14-36 @Entity(tableName="bgm_pool_groups")：:22 id(PK)、:24 name、:27 parentId(空=根)、:30 order、:33 enabled、:34-35 createdAt/updatedAt。可嵌套分组。
  - BgmPoolEntity :39-60 bgm_pools：:47 id(PK)、:49 name、:52 groupId、:55 order、:57 enabled、:58-59 createdAt/updatedAt。
  - BgmPoolMember :62-79 bgm_pool_members primaryKeys=["poolId","trackId"]：:74 poolId、:75 trackId、:78 enabled。多对多。
  - BgmTrackEntity（第 5 张，配乐本体）:81-116 bgm_tracks：:92 id(PK)、:94 name、:96 path、:99 durationMs、:101 sizeBytes、:104 order、:107 enabled、:113 volume(0f-1f)、:114-115 createdAt/updatedAt。
- BgmSceneMark 单独文件 app/src/main/java/io/legado/app/data/entities/BgmSceneMark.kt:17-44 @Entity(tableName="bgm_scene_marks", primaryKeys=["bookUrl","chapterIndex","paragraphOrdinal"])：:26 bookUrl、:27 chapterIndex、:29 paragraphOrdinal、:32 poolName、:35 trackName、:38 enabled、:41 volume、:42-43 createdAt/updatedAt。
- 注册 app/src/main/java/io/legado/app/data/AppDatabase.kt:158-160（五实体）、:300-301 abstract val bgmPoolDao / bgmSceneDao。
- DAO：app/src/main/java/io/legado/app/data/dao/BgmPoolDao.kt（:15 interface；配乐库 :20-65 getAll/getEnabled/count/getByName/getTrack/insert/update/setEnabled/setOrder/setVolume/setName/getPoolNamesOfTrack/delete；池 :69-91 getPools/getPool/getPoolByName/insertPool/updatePool(s)/deletePoolById/setPoolSlot；成员 :95-127 getAllMembers/getMembers/insertMembers/removeMembers/clearMembers/clearTrackMembership/setMemberEnabled/setMembers；分组 :131-168 getGroups/getGroup/insertGroup/updateGroups/deleteGroupById/setGroupParent/saveSlots）。app/src/main/java/io/legado/app/data/dao/BgmSceneDao.kt（:15 interface；:18-19 getChapter、:21-22 countForBook、:24-25 put、:27-28 delete、:30-31 deleteChapter、:33-34 deleteForBook、:41-50 renameTrackInPools）。

### 11.3 本地现在是什么
- 对 entry/src/main/ets/ grep BgmScene|BgmPool|bgmScene|bgmPool|BgmSceneMark|bgm_scene：0 命中。无同名/等价物。
- 仅两条字符串：entry/src/main/ets/data/ReaderSelectionMenu.ets:45-46 menu_insert_bgm_before / menu_insert_bgm_after；且 :53 READER_SELECTION_MENU_SUPPORTED = 仅 copy/bookmark/mark —— 这两条不在 supported 列表（注释 :50-52「只有这些会出现在阅读页的划词菜单里」），实际不会显示，无处理函数。

### 11.4 明确回答「不做朗读时 BGM 还剩什么可做」（定性陈述，非建议）
- 链路 A（胶囊绘制）可独立存在，与朗读无关：证据 ReaderPaginator.kt:254（纯视觉、不占语义坐标）、ReaderChapterSource.kt:203-216（渲染期注入零语义）、ReaderCanvasSurface.kt:3241-3267（Canvas 绘制）、开关 ReadBook.kt:530 由 bgmAssign 控制且默认 false（ReadAloudSettings.kt:103）。上游真实存在「只标记/只画胶囊、不出声」形态——开关关时 BaseReadAloudService.kt:866-868 只 pause 播放器，标记与胶囊仍在。
- 链路 B（标记写入）也不依赖朗读：写入在 ReadAloudCastDelegate.kt:513-534（阅读页 BgmSceneSheet 触发）与 AiSceneAssignUseCase.kt:183，纯写 bgm_scene_marks + 重排当前章，不涉及朗读服务。
- 链路 C（播放）没有朗读就不成立：唯一播放器持有与全部 7 处调用都在 BaseReadAloudService.kt（:368/:442/:574/:729/:751/:867/:870），无独立播放入口。
- 归纳（基于源码）：上游把「视觉胶囊 + 标记数据」放在阅读页渲染链，把「实际出声」放在朗读服务，两者共享同一张 bgm_scene_marks 表与同一个 bgmAssign 开关。因此不做朗读时，上游意义上仍成立的是 A+B（画胶囊、写/读标记、总览弹层），C 必然缺失。

### 11.5 未查到
- 书源/正则向正文注入 BGM 标记：未查到（BgmSceneMark.kt:10-12 明确不往正文注入字符；RegexCastRuleStore.kt:308-316 仅用于播放选曲，非写标记）。
- 非朗读场景的 BGM 播放入口：未查到（全部播放调用集中在 BaseReadAloudService.kt）。

---

## 1 断行算法（C1）

### 1.1 上游怎么做的
- 核心实现 app/src/main/java/io/legado/app/feature/reader/core/layout/ChineseLineBreaker.kt（232 行），平台无关，宽度由外部测量器喂入。
- 构造参数 :4-12：clusters: List<String> + widthsPx: FloatArray（每 cluster 宽度 px）、indentCharacters、ideographWidthPx、letterSpacingPx、firstLineWidthPx。
- 行宽上限 :16-17 widthLimit = widthPx + letterSpacingPx、firstWidthLimit = firstLineWidthPx + letterSpacingPx；当前用哪个由 :40 val currentWidthLimit = if (widths.isEmpty()) firstWidthLimit else widthLimit（首行用 firstWidthLimit）。
- 主循环 breakLines() :29-143；宽度累加用 cluster 宽度数组 :34-35 val currentWidth = widthsPx[index]; lineWidth += currentWidth；溢出判定 :45 if (lineWidth > currentWidthLimit && !keepSpaceAtLineEnd)。
- 字符/位置换算 :51-54 carriedCharacters = clusters[it].length 求和，只用于 character 位置，不参与宽度。
- 调用点（喂宽度）：app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderPaginator.kt:556-568 breakerWidthsPx = FloatArray{ clusterWidthsPx[index] + letterSpacing }、ideographWidthPx = ideographWidth + letterSpacing、firstLineWidthPx = (contentWidthPx - indentWidth).toInt()；:718-731 widthPx = (contentWidthPx - restLineIndentWidthPx).toInt()；ideographWidth 源 :552-553 val ideographWidth = paragraph.clusterWidthsPx.firstOrNull { it > 0f } ?: paragraph.style.fontSizePx。
- 消费判定：有真实消费（ReaderPaginator.kt:556-568,718-731 调用、测试 ChineseLineBreakerTest.kt 覆盖），非只有字段。

### 1.2 三种/四种模式的要害问题
- Mode 枚举 ChineseLineBreaker.kt:207 private enum class Mode { NORMAL, PULL_PREVIOUS, REWIND, HANG } —— 四个值（含 NORMAL），不是三个（任务书「三个分支」指三种特殊模式，此处如实记录四值）。
- 谓词 :61-62 compressibleAt(at) = at in widthsPx.indices && widthsPx[at] < ideographWidthPx；:64-67 previousClosing / previousOpening / secondPreviousOpening / nextClosing；:68-79 compressibleAround；输入集合 :222-230 closing / opening。
- 判定伪代码（逐行对应 ChineseLineBreaker.kt:80-122）：

前提: lineWidth > currentWidthLimit && !keepSpaceAtLineEnd       (:45)
compressibleAround =                                             (:68-79)
  (previousOpening && secondPreviousOpening) ? (compressibleAt(index-1)||compressibleAt(index-2))
: (cluster in closing && previousClosing)      ? (compressibleAt(index)||compressibleAt(index-1))
: (cluster in closing && secondPreviousOpening)? (compressibleAt(index)||compressibleAt(index-2))
: false
hangs = index>0 && !compressibleAround && !nextClosing &&        (:81-83)
        ((previousOpening && secondPreviousOpening) ||
         (cluster in closing && (previousClosing || secondPreviousOpening)))
mode = hangs ? HANG                                              (:84-85)
     : (index>0 && cluster in closing && clusters[index-1]==cluster) ? NORMAL  // 同标点连打例外 (:89)
     : (index>0 && (previousOpening || cluster in closing)) ? PULL_PREVIOUS    (:90)
     : NORMAL                                                   (:91)
needsRecheck = (mode==PULL_PREVIOUS) && (previousClosing || nextClosing)       (:95)
if (needsRecheck && index>2) { mode=NORMAL; rewindClusters=0
  for (candidate in index downTo lineStart+1) {                  (:99-107)
    if (candidate!=index) rewindClusters++                       (:100-102)
    if (clusters[candidate] !in closing && clusters[candidate-1] !in opening) { mode=REWIND; break }  // :103-105
  }
}
when(mode) {                                                     (:109-122)
  NORMAL        -> carryFrom(index)                              (:110)
  PULL_PREVIOUS -> carryFrom(index-1)                            (:111)
  HANG          -> { carriedWidth=0; addStart(textLength+cluster.length, index+1); hungLine=true }  (:116)
  REWIND        -> carryFrom(index-rewindClusters)               (:121)
}

- 各模式真实触发例（出自 ChineseLineBreakerTest.kt）：
  - NORMAL：breakText(listOf("我","是","一","二","三"), 25) -> 行起点 [0,2,4,5]（:13-18），无标点走默认。
  - PULL_PREVIOUS："我是，三" 宽 25 -> 行起点 [0,1,3,4]（:20-25 closingPunctuationDoesNotStartLine），收尾标点「，」溢出时把前字一起拉到下一行。
  - HANG：listOf("我","是","一","。","”") 宽 25 -> 行起点 [0,2,5]、行宽 [20,30]（:31-40 fullWidthClosingPunctuationHangsAtTheLineEnd），全角「。”」悬挂本行外，标点不留下一行行首。
  - REWIND："我是一二。”"、宽度 [10,10,10,10,4,4]、ideographWidth=10、宽 45 -> 行起点 [0,3,6]（:42-52 narrowClosingPunctuationStillRewindsInsteadOfHanging），窄标点按 reCheck 回退不悬挂。
- 每模式带几个 cluster 到下一行：NORMAL carryFrom(index)（当前溢出 cluster 自身，carriedRange = safeBreakStart(index)..index :47-57）；PULL_PREVIOUS carryFrom(index-1)（带上一个 cluster，避免标点落行首/开标点留行尾）；HANG 不带任何 cluster（carriedWidth=0，下一行从 index+1 开始，标点留本行且本行可超右边界）；REWIND carryFrom(index-rewindClusters)（回退到更早合法边界，rewindClusters 由 :99-107 计数）。
- safeBreakStart()（ChineseLineBreaker.kt:159-165）：作用=防止把能整行放下的拉丁词拆开（注释 :150-158）。:160 val start = latinWordStartBefore(candidate) ?: candidate；:161 if (start <= lineStart) return candidate；:163 while (breakStart > lineStart + 1 && clusters[breakStart - 1] in opening) breakStart--（把紧贴词首的连续开引号/开括号串一起回退，如 「“(」）；:164 return if (clusters[breakStart - 1] in opening) candidate else breakStart。回退无固定上限：退到拉丁词首 + 连续开标点，受本行起点 lineStart 约束。latinWordStartBefore（:172-181）只回退「当前与前一 cluster 都是拉丁词一部分」的词；超长词返回 null -> 按字符断（注释 :155-157 引 issue #2449 [Energy] 被拆成 [E|nergy）。
- keepSpaceAtLineEnd（ChineseLineBreaker.kt:44）：val keepSpaceAtLineEnd = isWordSpace(cluster) && index > clusterStarts.last()，即当前 cluster 是词间空格且本行已放入内容。isWordSpace :218-220 cluster.isNotEmpty() && cluster.all { it.isWhitespace() || Character.isSpaceChar(it) }（含不换行空格、全角空格）。效果（注释 :41-43）：满足时即使 lineWidth > currentWidthLimit 也不在此断行，让空格留本行行尾，由紧随其后的词首字符触发整词回退断行。英文：空格被识别为词间空格走此分支（测试 ChineseLineBreakerTest.kt:72-98 wordSpaceStaysAtTheEndOfThePreviousLine 断言行首非空格）。中文：汉字 cluster 非 whitespace -> 不触发，走正常断行。
- 行宽用 cluster 宽度数组 widthsPx（:34-35 累加、:50 carriedWidth = carriedRange.sumOf{widthsPx[it].toDouble()}、:123 widths += lineWidth - carriedWidth），不是字符数；字符数仅 character 位置回填（:51-54）。ideographWidthPx 不参与行宽累加，只用于 compressibleAt（:61-62）判断标点是否窄标点（宽度 < 一个汉字宽）以决定 hung 还是 rewind。

### 1.3 本地现在是什么
- 本地无 ChineseLineBreaker 等价实现：断行交 HarmonyOS 系统引擎。entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:203,223 wordBreak: text.WordBreak.BREAK_WORD + breakStrategy: GREEDY + locale:'zh-Hans'（:116），注释 :203 称避头尾由系统语言惯例处理。
- 首行「已排掉内容宽度」语义（非上游首行缩进）：ReaderTextLayoutEngine.ets:141-167 layout(parts, firstLineWidthVp=0)，:154-155 available = contentWidthVp - firstLineWidthVp，用于 inline 图片后接文字；与上游 firstLineWidthPx = contentWidthPx - indentWidth 语义不同（见第 7 项）。
- 兜底逐 cluster 硬切、不做禁则：ReaderTextLayoutEngine.ets:322-362 fitRanges（注释 :322,344「逐 cluster 自量折行…不做禁则」「正常断行一律走系统引擎」）；entry/src/main/ets/pages/LocalReaderPaginator.ets:154-164 toClusters、:215「断行交给系统引擎」；标题折行 :464-467「标题不走系统断行引擎…按 cluster 折」，逐 cluster 在 :477,498-505 与 :632,650-657。
- 行尾空格回收（本地特有，非上游 C1）：ReaderTextLayoutEngine.ets:268-320 reclaimTrailingSpaces，阈值 :312 contentWidthVp * 0.75，注释 :273「中文行尾没有空格，此函数不动中文」。
- 改名坑核实：本地 grep matchSpacingBeforePx|linePadTopPx 无命中；本地存在 letterSpacingBeforePx（ReaderCanvasSurface.ets:608,2995,3062,3140、ReaderPage.ets:6301）与 lineSpacingTop（RdbSchema.ets:172、ReaderHighlightRule.ets:32 等），均为高亮规则字段，与 C1 无关。

### 1.4 未查到
- 本地 ChineseLineBreaker / HANG / PULL_PREVIOUS / REWIND / safeBreakStart 等价实现：未查到（本地断行交系统 WordBreak.BREAK_WORD）。

---

## 2 流式分页（C2）

### 2.1 上游怎么做的
- 策略对象 app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderPartialPagePolicy.kt（132 行）。两常量：:127-128 NEXT_CHAPTER_EARLY_PAGE_LIMIT = 1、:130-131 SCROLL_LOOKAHEAD_PAGES = 3（均被 :36/:41 消费）。
- 文件后半段函数清单（逐个签名，均被真实调用、非死代码）：
  - :20-24 canPreviewPage(currentChapterIndex, candidateChapterIndex, currentChapterStreaming)
  - :27-43 shouldPublishPage(chapterOffset, pageIndex, currentPageIndex, containsReadingPosition, continuousScroll)
  - :66-85 shouldPublishLoadingPlaceholder(...)
  - :94-103 allowsChapterMove(...)
  - :121-125 retainedStreamedChapter(...)
  - 调用点 app/src/main/java/io/legado/app/ui/book/read/ReadBookController.kt:780/:848/:1056/:1363/:2839/:2922。
- shouldPublishPage 五分支（:33-43）与用户可见差异：
  - chapterOffset < 0 -> false：上一章不早推。
  - chapterOffset > 0 -> pageIndex <= 1：下一章至多提前露出前两页。
  - containsReadingPosition -> true：含阅读位置立刻换窗。
  - pageIndex == currentPageIndex + 1 -> true：紧邻页成型重发窗口。
  - continuousScroll -> maxOf(pageIndex - 3, 0) < currentPageIndex：滚动保留 3 页余量才换窗。
  - else -> false。
  - 注释 :38-39「页表原地追加」。测试覆盖 app/src/test/java/io/legado/app/ui/book/read/pageestimate/ReaderPartialPagePolicyTest.kt。
- 一页成型后如何发布（时序：谁调谁、界面何时看到新页）：
  1. 排版器 app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderPaginator.kt:1118-1125 emitPage -> onPage?.invoke(...)：页成型后延迟一页流出。
  2. ReadBookController.kt:1609-1630 startReaderChapterPagination 注册 onPage（:1627-1629）-> app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderChapterPaginator.kt:133-134/:299。
  3. ReadBookController.kt:985-1017 onReaderPageStreamed：:993 launch Main、:995-997 三代价校验、:998-1000 directReaderStreamedPages 原地追加、:1004 replaceDirectReaderPages、:1005 shouldPublishStreamedReaderPage。
  4. :1019-1034 publishStreamedReaderWindow -> :963-973 publishDirectReaderWindow -> updateReaderPageWindow。
  - 窗口每次重建为不可变快照 ReaderPageWindow（:833-841/:972），页表原地追加——即「页表 append + 窗口 replace」，非整表重建。
- 消费判定：有真实消费（ReadBookController 6 处调用），非只有字段。

### 2.2 本地现在是什么
- 本地无策略对象（grep 0 命中），整章一次成型 entry/src/main/ets/pages/LocalReaderPaginator.ets:528-541 return pages，无逐页流出。
- 全表重排 entry/src/main/ets/pages/ReaderPage.ets:2455 rebuildReaderPages（调用点 :932/:1006/:1297/:1308/:1763/:1848/:1878/:1924/:2034/:2041/:2113/:5424/:5439/:6366/:6818/:7207），防抖 :1942/:1956。

### 2.3 未查到
- 本地 shouldPublishPage/canPreviewPage 等策略对象等价物：未查到。

---

## 3 章节分页快照（C3）

### 3.1 上游怎么做的
- 结构全文 app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderChapterPaginationSnapshot.kt:3-22：chapterIndex / pageStarts / contentEnd / generation；pageCount:9、pageStart:10、pageIndex:12-15、pageStart(idx):17、nextPageStart:19、previousPageStart:21。
- 谁在写这个快照（写入点全部列出）：
  - 唯一容器写入 app/src/main/java/io/legado/app/model/ReadBook.kt:615-630 publishReaderPagination（:620 map + associateBy 合并），容器声明 :160。
  - 快照构造两处：app/src/main/java/io/legado/app/ui/book/read/ReadBookController.kt:1675-1699（:1691-1696）、app/src/main/java/io/legado/app/service/readaloud/ReadAloudBookSession.kt:179-182。
- generation 何时 +1 / 失效条件：源自 app/src/main/java/io/legado/app/ui/book/read/pageestimate/WholeBookPageCoordinator.kt:30-32 @Volatile = 0L，仅 requestEstimate（:53）与 clear（:267）时 +1；ReadBook.kt:683-685 clearReaderPagination 只清 map 不动 generation。即失效由整书预估重算/清空触发。
- 快照与 ReadBook 页表关系（两份还是一份）：两份——页表 ReadBookController.kt:431 directReaderPages 含完整 elements；快照是派生紧凑索引，只含 pageStarts = pages.map(pageStart)（:1693）与 contentEnd，不含 elements。
- 解决的问题：朗读按章号得 pos->页号映射不需整章页对象（ReadAloudBookSession.kt:109/:71/:120/:97）；给整书页数估算真实校正（ReadBook.kt:622-626 correctChapter）；排除 streaming 半成品章与全占位页（:1681-1686）。消费点还有 ReadBook.kt:668-669/:672、ReadBookController.kt:1409、ReadBook.kt:639-646。
- 消费判定：有真实消费（ReadBook / ReadBookController / ReadAloudBookSession 多处读），非只有字段。

### 3.2 本地现在是什么
- 本地无等价物（grep paginationSnapshot|pageStarts 0 命中）。本地页表 interface LocalReaderPage（entry/src/main/ets/pages/LocalReaderPaginator.ets:82-118）字段 lines / startPosition / endPosition / titleOnly / lineColumns / messageText / centerVertical / chapterIndex / pageIndex。
- 缺的能力：①按章快照容器 ②pageStarts ③contentEnd ④generation 失效代 ⑤页号定位 API ⑥streaming 排除。

### 3.3 未查到
- 本地快照结构/等价物/改名物：未查到。

---

## 4 滚动页绘制缓存（C4）

### 4.1 上游怎么做的
- 文件 app/src/main/java/io/legado/app/feature/reader/ScrollPageDrawCache.kt（67 行，不在 core/navigation 下）。有消费：app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:1914/:1932/:1934/:1965。
- ScrollPageDrawData 完整字段清单（ScrollPageDrawCache.kt:20-32）：
  - page: ReaderPage（:20）
  - textElements: List<ReaderElement.Text>（:21）
  - paints: Map<ReaderTextStyle, Paint>（:22-23）
  - textBackgrounds（:24）
  - textBackgroundBands（:25）
  - textBackgroundPaint（:27）
  - decorationDrawCache（:28）
  - textBackgroundRevision: mutableStateOf(0)（:31）
- 引用相等 key：ElementsKey（:44）equals = elements === other.elements（:45-46）、hashCode() = System.identityHashCode(elements)（:48）——靠列表引用相等。上游敢这么写的原因（元素列表复用）：类注释 :35-37、app/src/main/java/io/legado/app/feature/reader/core/model/ReaderPage.kt:370/375（可变状态分离）、app/src/main/java/io/legado/app/ui/book/read/ReadBookController.kt:866-890 copy() 复用、测试 app/src/test/java/io/legado/app/feature/reader/ScrollPageDrawCacheTest.kt:22-57。
- LRU：LinkedHashMap(16, 0.75f, true)（:51，accessOrder=true -> LRU）、capacity = 8（:39）、removeEldestEntry size > capacity（:52-53）。失效条件除 LRU 淘汰外未查到显式 clear（无 clear API）。
- peek(page)（:60-62）只查不建；ensure(page)（:64-66）miss 则建 + put；put(page, data)（:56-58）调用点在 ensure 内 :66 与预热 ReaderCanvasSurface.kt:1932-1934（LaunchedEffect :1921 预热四页）。
- 消费判定：有真实消费（ReaderCanvasSurface 4 处），非只有字段。

### 4.2 本地现在是什么
- 本地无页级绘制缓存：仅几何缓存 entry/src/main/ets/reader/ReaderCanvasSurface.ets:908-917 scrollWindowGeometry（仅选区激活时登记，:911-912/:916-917）与 paragraphCache（:918），每帧重画 ReaderCanvasSurface.ets:1452 drawScroll -> :1514 drawScrollSlot。
- ArkTS 拿不到引用相等时的替代方案（列候选 + 代价，不写改法）：
  1. 用数组对象本身作 Map key（依赖对象引用相等）：需全链路保持同一数组实例，任何重建即失效。
  2. 增 layoutRevision 整数字号作 key（对齐 ReaderPage.kt:364-365 思路）：需维护版本号正确性，漏增即缓存脏。
  3. 内容结构 hash 作 key：计算成本高、易漏字段导致误命中。

### 4.3 未查到
- 本地数据流能否保持数组引用相等：未查到。
- 上游缓存除 LRU 淘汰外是否还有其他失效 API：未查到（未见显式 clear）。

---

## 5 SVG 下划线路径缓存（C7）

### 5.1 上游怎么做的
- 解析器 app/src/main/java/io/legado/app/feature/reader/platform/ReaderPageDecorationDrawCache.kt：import androidx.core.graphics.PathParser（:8）；ReaderSvgPathCache 定义 :154-166：
kotlin 原文（:154-166）
  internal object ReaderSvgPathCache {
      private val cache = LruCache<String, Path>(32)              // :155
      fun parse(pathData: String): Path? {
          if (pathData.isBlank()) return null                      // :158
          cache.get(pathData)?.let { return it }                   // :159
          val path = runCatching { PathParser.createPathFromPathData(pathData) }.getOrNull() ?: return null  // :160
          cache.put(pathData, path)                                // :161
          return path
      }
      fun clear() = cache.evictAll()                               // :165
  }
- 解析命令清单：解析器是 androidx.core.graphics.PathParser.createPathFromPathData（:160），该文件支持的完整 path 命令清单未查到（AndroidX 实现不在本仓库源码）。参考（不同的类）：仓库另有手写 app/src/main/java/io/legado/app/ui/book/read/config/SvgPathParser.kt 通过 when(token) 支持 M/m L/l H/h V/v C/c S/s Q/q A/a Z/z（:40/:52/:66/:76/:88/:97/:107/:116/:126/:144/:162/:188/:214/:230/:246/:265），无 T/t 分支（grep 确认），供旧 View SvgUnderlineSpan.kt:53 使用——它不是 ReaderSvgPathCache 的解析器。
- 缓存策略/上限：LruCache<String, Path>(32)（:155），上限 32；parse 先查缓存（:159）、runCatching 失败返回 null（:160）、成功 put（:161），返回 Path 对象本身无 copy；clear() = cache.evictAll()（:165）。锚点提示的 private companion object（:128-151）里只有 MIN_SEGMENT_PX=0.1f、SVG_BASE_WIDTH=100f、SVG_BASELINE_Y=50f（:129-131），无缓存上限常量——以源码为准。
- underline.mode == 5 语义 =「自定义 SVG」：app/src/main/java/io/legado/app/data/entities/HighlightRule.kt:89 5 -> 自定义SVG（枚举 1 实线/2 虚线/3 波浪/4 双线/5 自定义 SVG/6 删除线/7 荧光，:85-91）；落库字段 underlineSvgPath（HighlightRule.kt:24），经 LegacyReaderStyleRangeMapper.kt:348/:399 传入 ReaderUnderline.svgPath（ReaderPage.kt:224）。
- 绘制怎么用：ReaderUnderlineDrawCommand :86 private val svgPath = if (underline.mode == 5) ReaderSvgPathCache.parse(underline.svgPath) else null；mode 5 分支 :101-107 用 drawPath + 平移/缩放，不是沿路径采样：
kotlin 原文（:101-107）
  5 -> svgPath?.takeIf { end > start }?.let { path ->
      canvas.save()
      canvas.translate(start, y - SVG_BASELINE_Y)   // SVG_BASELINE_Y=50
      canvas.scale((end - start) / SVG_BASE_WIDTH, 1f)  // SVG_BASE_WIDTH=100
      canvas.drawPath(path, paint)
      canvas.restore()
  }
- start = bounds.left、end = bounds.right、y = bounds.bottom + underline.offsetPx（:89-91），Paint 为 STROKE / BUTT（:82-83），X 方向按 (end-start)/100 拉伸铺满行宽、Y 不缩放。
- 消费判定：有真实渲染消费。ReaderPageDecorationDrawCache.create 被 ScrollPageDrawCache.kt:28、ReaderCanvasSurface.kt:2015/:2701、HighlightRuleEditSheet.kt:1003 调用；draw（:88）在 mode5 实际 drawPath（:105）。

### 5.2 本地现在是什么
- 字段存在：entry/src/main/ets/model/ReaderHighlightRule.ets:16 underlineSvgPath?: string | null;；持久化 entry/src/main/ets/data/RdbSchema.ets:156、ReaderHighlightRuleRepository.ets:30/38/223/262/299/340、BackupRepository.ets:3726、ReaderHighlightRuleSheet.ets:68。
- 无解析/绘制消费：entry/src/main/ets/reader/ReaderCanvasSurface.ets drawOneStyledUnderline（:2876）对 mode 2 虚线(:2898)、3 波浪(:2911，path.quadTo :2920/:2924)、4 双线(:2933)、6 删除线(:2893)、7 荧光(:2883) 有分支；mode 5 落兜底实线：:2942-2945 注释「兜底（含 5 SVG：本地高亮规则没有 SVG 路径字段，按实线画）」+ canvas.drawLine(...)（:2944）。
  - 注释与源码矛盾（如实记录）：:2942 注释称本地高亮规则没有 SVG 路径字段，但 grep 证实字段存在并被读写（ReaderHighlightRule.ets:16）；准确表述是「字段存在并持久化，但绘制未消费」。
- 本地 drawing.Path 能力边界（SDK D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.graphics.drawing.d.ts，class Path 起点 :734）：
  - moveTo :776、lineTo :790、arcTo(x1,y1,x2,y2,startDeg,sweepDeg) :817、quadTo :833、conicTo(...,weight) :853、cubicTo :871。
  - 相对命令 rMoveTo :889、rLineTo :907、rQuadTo :931、rConicTo :960、rCubicTo :990。
  - 组合/闭合 addPath(path, matrix?) :1106、op(path, pathOp) :1017、close(): void :1185（方法名是 close 非 closePath）；几何添加 addCircle :1052、addOval :1067、addRect :1079、addRoundRect :1094。
- SVG->本地命令覆盖对比（仅陈述差异，不作实现建议）：M/m->moveTo/rMoveTo、L/l->lineTo/rLineTo、Q/q->quadTo/rQuadTo、C/c->cubicTo/rCubicTo、S/s->cubicTo（需算反射控制点）、Z/z->close；T/t 无直接对应（可由 quadTo 推导）；H/h、V/v 无直接 API（需换算成 lineTo）；A/a 仅 arcTo 但参数语义不同（SDK :792-816 是矩形+起止角，SVG 是端点参数化，需转换），SDK 无独立「SVG 弧」入口；conicTo（:853）在 SVG 无原生对应。
- 同名/等价物：本地未查到 ReaderSvgPathCache 或任何 SVG path 解析器（grep svgPath|underlineSvgPath|decoration === 5 于 entry/src/main/ets 无解析调用）。

### 5.3 未查到
- AndroidX PathParser.createPathFromPathData 支持的完整 SVG path 命令清单：未查到（实现在外部 AndroidX 库，未从源码取到，不推断）。
- 本地 drawing.Path 是否有把 SVG A/a 端点弧直接转 arcTo 的现成封装：本地 entry/src/main/ets 未查到任何 SVG path 解析/转换代码。

---

## 6 图片左/右对齐（D2）

### 6.1 上游怎么做的
- 全仓精确 grep：app/src/main/java 内 "LEFT" 2 处、"RIGHT" 2 处，全是消费点，0 处 Kotlin 代码赋值写入。
- 消费点 1（单图 style 参数）：app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderImageOptionsResolver.kt:20 val rawStyle = values.valueIgnoreCase("style")、:21 val style = rawStyle?.uppercase()、:42-46：
kotlin 原文（:42-46）
  horizontalAlignment = when (style) {
      "LEFT" -> ReaderTextAlignment.START
      "RIGHT" -> ReaderTextAlignment.END
      else -> if (rawStyle == null) null else ReaderTextAlignment.CENTER
  },
- 消费点 2（书级 imageStyle 回落）：app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderChapterPaginator.kt:147 val bookImageStyle = book.getImageStyle()?.uppercase()、:155-159：
kotlin 原文（:155-159）
  val imageAlignment = when (bookImageStyle) {
      "LEFT" -> ReaderTextAlignment.START
      "RIGHT" -> ReaderTextAlignment.END
      else -> null
  }
- 产生路径（谁写入 + 格式 + 在哪读）——两条，均是书源注入，非界面选项：
  1. 单图级：书源规则注入的图片 URL JSON 参数。LegacyReaderImageOptionsResolver.kt:68-73 private fun sourceOptions(source: String): Map<String,String>? 用 paramPattern.find(source) 取 src 后 ,{...} 的 JSON；paramPattern 定义 app/src/main/java/io/legado/app/model/analyzeRule/AnalyzeUrl.kt:799 val paramPattern: Regex，正则匹配逗号后跟左花括号。书源写图片 src 后带 JSON 参数含 style 为 LEFT 即被 :20 读出；同格式在 app/src/main/java/io/legado/app/utils/HtmlFormatter.kt:168-174 与 app/src/main/java/io/legado/app/ui/widget/components/text/HtmlContent.kt:426-433 原样保留。
  2. 书级：书源 contentRule.imageStyle 数据字段。app/src/main/java/io/legado/app/model/ReadBook.kt:697-701 var imageStyle = it.getContentRule().imageStyle -> book.setImageStyle(imageStyle)；字段 app/src/main/java/io/legado/app/data/entities/Book.kt:287-293 config.imageStyle = imageStyle / fun getImageStyle() = config.imageStyle；书源编辑界面暴露该规则字段 app/src/main/java/io/legado/app/ui/book/source/edit/BookSourceEditViewModel.kt:401 f("ruleContent.imageStyle", R.string.rule_image_style)，可填任意字符串（含 LEFT/RIGHT）。
- 上游 UI 图片样式只有四档：app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:307-310 与 app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:430-433 均只列 imgStyleDefault/Full/Text/Single，常量 Book.kt:470-473 DEFAULT/FULL/TEXT/SINGLE，无 LEFT/RIGHT。
- 消费判定：有真实渲染消费（LegacyReaderImageOptionsResolver.kt:42-46 -> ReaderChapterBlockMeasurer.kt:484/:579/:722 alignment = options?.horizontalAlignment ?: imageAlignment ?: ReaderTextAlignment.CENTER；LegacyReaderChapterPaginator.kt:155-159 -> :328 传同一测量器，ReaderChapterBlockMeasurer.kt:710 alignment = imageAlignment ?: ReaderTextAlignment.CENTER；最终 app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderPaginator.kt:651 val x = when (image.horizontalAlignment) 算绘制 x 坐标）。不是死分支。

### 6.2 本地现在是什么
- entry/src/main/ets/pages/ReaderPage.ets:79-84 READER_IMAGE_STYLE_OPTIONS 仅四档 DEFAULT/FULL/TEXT/SINGLE，与上游一致，无 LEFT/RIGHT。
- 全仓 grep LEFT|RIGHT（entry/src/main/ets）命中 9 处均无关：ReaderPage.ets:312,1237,1244、ReaderSettingsRepository.ets:275、Index.ets:4594,4595,4643 为 BRIGHTNESS_OVERRIDE_NONE/亮度阈值，LocalTextReSegmenter.ets:9,30 为 MARK_QUOTATION_RIGHT 标点。作为图片对齐值的 "LEFT"/"RIGHT" 字面量 0 命中；grep horizontalAlignment|imageAlignment 亦无对应实现（已按改名坑规则核实）。

### 6.3 未查到
- 上游 app/src/test 中 "LEFT"/"RIGHT" 对齐值的测试用例：未查到（grep 0 命中；靠消费链 ReaderPaginator.kt:651 证明生效）。
- 上游任何 Kotlin 代码里 = "LEFT" 的运行时赋值：未查到（写入端都是书源文本规则，见 BookSourceEditViewModel.kt:401）。

---

## 7 续行缩进（D6）

### 7.1 上游怎么做的
- 字段定义（在 ReaderHtmlParagraph，不是 ReaderTextStyle）：app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderChapterBlockMeasurer.kt:25-31，:27 firstLineMarginPx: Float = 0f、:28 restLineMarginPx: Float = 0f。锚点称「:28 是 ReaderTextStyle 字段」与实际不符——实际属 ReaderHtmlParagraph；ReaderTextStyle.merge（:737-746）不含缩进字段。
- 写入测量块 :597-608，addStyledParagraph(firstLineMarginPx = paragraph.firstLineMarginPx, restLineMarginPx = paragraph.restLineMarginPx, ...)（:602-603）；形参定义 :243-244。
- 消费 flushInline :291-325，关键 :299-309：
  - :302-303 needsIndent = applyBodyIndent && !isTitle && leadingIndentItems == 0 && !emittedContent
  - :304 val htmlFirstLineMargin = if (emittedContent) restLineMarginPx else firstLineMarginPx
  - :307 indentWidthPx = if (needsIndent) bodyIndentCharacters else htmlFirstLineMargin
  - :309 restLineIndentWidthPx = restLineMarginPx
- 测量块字段 app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderPaginator.kt:185 val restLineIndentWidthPx: Float = 0f。
- 使用：ReaderPaginator.kt:725 breaker widthPx = (contentWidthPx - restLineIndentWidthPx).toInt()；:743 val lineIndent = if (starts.size == 1) indentWidth else paragraph.restLineIndentWidthPx、:745 val available = config.contentWidthPx - lineIndent；:841 val indent = if (lineIndex == 0) indentWidth else paragraph.restLineIndentWidthPx。测试 app/src/test/java/io/legado/app/feature/reader/core/layout/ReaderChapterBlockMeasurerTest.kt:479-490 断言 restLineIndentWidthPx == 8f（来自 restLineMarginPx = 8f，:482）。
- 消费判定：有真实消费（flushInline + Paginator 三处使用 + 测试），非只有字段。

### 7.2 要害问题逐条回答
- (1) 来源属性：来自 Android Html.fromHtml 生成的 LeadingMarginSpan.getLeadingMargin(false)，写入路径 app/src/main/java/io/legado/app/feature/reader/platform/AndroidReaderHtmlSourceResolver.kt:69-100 finishParagraph：:71 val margins = text.getSpans(paragraphStart, probeEnd, LeadingMarginSpan::class.java)、:72 firstMargin = margins.sumOf { it.getLeadingMargin(true) }、:73 restMargin = margins.sumOf { it.getLeadingMargin(false) }、:100 paragraphs += ReaderHtmlParagraph(paragraph, firstMargin, restMargin, alignment, decorations)。由块级 HTML 元素（<blockquote>、<ul><li>，:80-95 when 分支 QuoteSpan/BulletSpan）解析产生。测试 AndroidReaderHtmlSourceResolverTest.kt:169-191 用块引用与列表项 HTML 断言 quote.firstLineMarginPx>0f、quote.restLineMarginPx>0f、list.restLineMarginPx>0f（:183-186）。
  - 针对「是 text-indent 还是 <p style=margin-left>」：未查到上游从 CSS text-indent/margin-left 属性字符串直接赋值 restLineMarginPx 的代码（全仓 .kt grep margin-left|text-indent|padding-left 仅命中 app/src/main/java/io/legado/app/utils/ConstraintModify.kt:96,117,119 的无关注释）。上游读的是 Android 排版后的 LeadingMarginSpan 值，不直接解析这两个 CSS 属性字符串。
- (2) 与首行缩进关系：同源互补——都来自同一段 LeadingMarginSpan，firstLineMarginPx = getLeadingMargin(true)（:72）、restLineMarginPx = getLeadingMargin(false)（:73）。消费上既互补又部分独立：首行 htmlFirstLineMargin（:304）在 !emittedContent 取 firstLineMarginPx、emittedContent 取 restLineMarginPx；续行 restLineIndentWidthPx 无条件取 restLineMarginPx（:309）。与 bodyIndent 优先级 :307 if (needsIndent) bodyIndentCharacters else htmlFirstLineMargin。
- (3) emittedContent 语义：:287 var emittedContent = false、:324 每次 flushInline() 末尾置 true。语义=当前段落是否已吐出过至少一个 inline 测量块。一个 HTML 段落可能因图片/分段被多次 flushInline：第一个块（false）用 firstLineMarginPx 作首行缩进且（若 applyBodyIndent）加 body indent；后续块（true）视觉上非段首，用 restLineMarginPx 作其首行缩进，:303 的 !emittedContent 保证 body indent 只加在第一个块。
- (4) ReaderPaginator.kt:743 怎么用它：见上「使用」——行尾收紧循环（:740-772）里第一行用 indentWidth、其余行用 restLineIndentWidthPx，available 与 occupiedWidth(until)（:751-758）比较决定是否继续收窄断点（:759）。

### 7.3 本地现在是什么
- 本地无 restLineMarginPx / restLineIndentWidthPx 等价物：grep restLineMargin|restLineIndent|续行缩进|restLine 于 .ets 只命中 ReaderCanvasSurface.ets:2635,2666 的 nearestLineIn（无关）。无同名/改名对应物。
- 本地只有布尔标记 leadingIndent（不是宽度）：定义 entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:69（ReaderTextLayoutPart）、:81（ReaderTextLayoutItem）；语义 entry/src/main/ets/data/LocalTextSemantics.ets:6，段落缩进 part :131 置 true、其余 :118/:139/:144/:153 置 false；用途仅两端对齐时排除首行缩进片段参与拉伸 ReaderTextLayoutEngine.ets:380-383,416。
- 本地 firstLineWidthVp 语义与上游不同：ReaderTextLayoutEngine.ets:141-167 是「当前行已排掉内容宽度」（inline 图片后接文字），:154-155 available = contentWidthVp - firstLineWidthVp，非「首行可用宽 = contentWidth - indentWidth」。
- 本地要把 leadingIndent: boolean 改成宽度需动的位置（仅列位置，不给改法）：
  1. entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:69（ReaderTextLayoutPart 接口字段）
  2. entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:81（ReaderTextLayoutItem 接口字段）
  3. entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:380-383,416（buildLine 构造 item、取 parts[0].leadingIndent）
  4. entry/src/main/ets/pages/LocalReaderPaginator.ets:16（本地 part 接口）
  5. entry/src/main/ets/pages/LocalReaderPaginator.ets:276,293,298,350,389（justify gap leadingIndentCount + 构造 layout item）
  6. entry/src/main/ets/data/LocalTextSemantics.ets:6,118,131,139,144,153（语义 part 定义与构造）
  7. entry/src/main/ets/reader/ReaderCanvasSurface.ets:1976,1991-1992（绘制 justifyGap / 行内推进判断）
  8. entry/src/main/ets/pages/ReaderPage.ets:4638（绘制 justifyGap 判断）
  9. entry/src/main/ets/pages/LocalReaderPaginator.ets:418,449,486,640,693,711,737,765（其余 leadingIndent 构造点）
  - 另需新增续行宽度「来源/写入」链路：上游来源是 AndroidReaderHtmlSourceResolver.kt:71-73,100 的 LeadingMarginSpan，本地无 HTML->缩进宽度解析路径（未查到）。

### 7.4 未查到
- 上游从 CSS text-indent/<p style=margin-left> 直接写 restLineMarginPx 的代码：未查到（实际来源是 LeadingMarginSpan）。
- 本地 restLineMarginPx/restLineIndentWidthPx 等价物或改名物、以及 HTML 块级缩进解析成续行宽度的路径：未查到。

---

## 8 墨水屏翻页动画（E2）

### 8.1 上游怎么做的
- currentMode() 判定链：
  - app/src/main/java/io/legado/app/help/config/ReadStyleResolver.kt:34-35 private val isEInkModeCompat: Boolean get() = themeGateway.currentSettings.appTheme == "4"
  - :48-51 fun currentMode(): ReadStyleMode { val isNightTheme = ReadSessionState.isDarkThemeOverride ?: isNightThemeCompat; return resolveReadStyleMode(isEInkModeCompat, isNightTheme) }（:53-55 为重载 currentMode(isNightTheme: Boolean)）
  - :190-198 internal fun resolveReadStyleMode(isEInkMode, isNightTheme) = when { isEInkMode -> EInk; isNightTheme -> Night; else -> Day }
  - 结论：EInk 判定 = 主题 appTheme == "4"（电子书/墨水屏主题），EInk 优先于夜间；夜间可被 ReadSessionState.isDarkThemeOverride 覆盖但不影响 EInk 判定。不是 eInkDisplay 实验室开关——后者只控制是否显示第 4 档主题：app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigViewModel.kt:77-83 showEInkTheme = settings.enabled && settings.eInkDisplay、ThemeConfigScreen.kt:210,235 value != "4" || state.showEInkTheme。同判定复现于 app/src/main/java/io/legado/app/ui/config/readConfig/ReadConfig.kt:34 val isEInkMode get() = theme.appTheme == "4" 与 app/src/main/java/io/legado/app/constant/AppConfig.kt:76。
- 8 处 eInk={} 是否完整：app/src/main/java/io/legado/app/help/config/ReadBookConfig.kt:807-817 定义唯一分叉器 currentModeValue(eInk, night, day)（内部 when (ReadStyleResolver.currentMode()) :812-815）。调用点恰 8 处（:864/:873/:890/:899/:914/:921/:928/:935），对应 4 个配置项各写读一次：
  - textAccentColor：:865 copy(textAccentColorEInk = hex) / :874 textAccentColorIntEInk
  - textColor：:891 copy(textColorEInk = hex) / :900 textColorIntEInk
  - darkStatusIcon：:915 copy(darkStatusIconEInk = isDark) / :922 darkStatusIconEInk
  - pageAnim：:929 copy(pageAnimEInk = anim) / :936 pageAnimEInk
  - grep eInk = { 于 app/src/main/java 命中 8 处，清单完整，无第五个走 currentModeValue 的 EInk 配置项。:877/:884 的 withCurShadowColor 与 :906-912 curTextShadowColor 走 nightThemeValue（:819-828，只有 night/day），阴影色无墨水屏档。
  - 需单独说明的一类 EInk 数据不在此体系：背景 bgTypeEInk/bgStrEInk 走 ReadStyleResolver.withCurrentBackground（ReadStyleResolver.kt:61-71 ReadStyleMode.EInk -> config.copy(bgTypeEInk = bgType, bgStrEInk = bg)），字段 ReadBookConfig.kt:547,551、序列化 :730,734。这是第五类墨水屏分叉字段，但不是 currentModeValue 分支，故「4 项完整」答案仍成立。
- 哪些阅读界面可见（非纯存储）：textColor（ReadBookConfig.kt:55 -> ReadBookViewModel.kt:1982）、textAccentColor（:62 -> ReadBookViewModel.kt:1983）、pageAnim（:202 经 config.curPageAnim()）、darkStatusIcon（ReadBookController.kt:1902 activity.setLightStatusBar(ReadBookConfig.durConfig.curStatusIconDark())）、背景（ReadBookRouteScreen.kt:594,599 选 isEInkMode 背景）。5 项都有真实渲染/逻辑消费，非只有字段。
- pageAnimEInk 默认 4 = 淡入淡出：ReadBookConfig.kt:562 private val pageAnimEInk: Int = 4、序列化 :751、getter :953、UI ReadBookViewModel.kt:1960 pageAnimEInk = actualConfig.getPageAnimEInk()、contract 默认 ReadBookContract.kt:99 val pageAnimEInk: Int = 4。枚举 app/src/main/java/io/legado/app/constant/PageAnim.kt:8-17：cover=0/slide=1/simulation=2/scroll=3/fade=4/noAnim=5，故 4 确为淡入淡出——这是上游硬编码默认值，无注释解释动机（不主观推断「合理不合理」）。另 :942-943 注释「翻页速度挡位不随日夜/墨水屏分叉」fun withPageAnimSpeed(speed) —— pageAnimSpeed 无 EInk 档。

### 8.2 本地现在是什么
- entry/src/main/ets/data/ReaderSettingsRepository.ets 有成对日/夜键但无 EInk 后缀键：pageAnimation :216、textColor :519/textColorNight :521、textAccentColor :526/textAccentColorNight :527、darkStatusIcon :540/darkStatusIconNight :541、bgStrNight :533/bgTypeNight :536。
- 该仓库自述省略原因：ReaderSettingsRepository.ets:724-730 注释「上游的 ReadStyleItem 还带 bgType/textColor/*EInk 等字段：本地 bgType 与文字颜色是全局单份……因此这里只保留『名字 + 日间色 + 夜间色』」。这是 127 处 Night、仅 1 处 eInk 的由来（该 1 处即 :728 注释）。
- entry/src/main/ets/data/LabSettingsRepository.ets:8-21：eInkDisplay: boolean（:12，默认 false :19），持久化键 :26,54-73；消费仅 entry/src/main/ets/pages/AppLabSettingsPage.ets:57,64,65（开关 UI 与条件提示），未驱动阅读主题。
- entry/src/main/ets/components/ThemeSelectors.ets:90-91 注释：「上游按 showEInkTheme 过滤『电子书』档（ThemeConfigScreen.kt:234-236），本地全仓无 showEInkTheme 这个开关，所以 14 档全显示」——grep 确认本地无 showEInkTheme 等价物。
- 本地若要做需补的键名（仅列键名，不含实现）：判定/门控 appTheme（值 "4"）、showEInkTheme、eInkDisplay（已有需接入判定）；分叉字段 bgTypeEInk、bgStrEInk、darkStatusIconEInk、textColorEInk、textAccentColorEInk、pageAnimEInk；缓存整数键 textColorIntEInk、textAccentColorIntEInk（对应 ReadBookConfig.kt:679,712,838,856）。注：pageAnimSpeed 不需要 EInk 键（ReadBookConfig.kt:942-943 明确不分叉）。

### 8.3 未查到
- pageAnimEInk = 4 为何选淡入淡出的设计说明/注释：未查到（ReadBookConfig.kt:562 无注释，上游只给默认值）。
- 本地 showEInkTheme、horizontalAlignment/imageAlignment、任何 *EInk 阅读设置键的等价物：未查到（已按改名坑规则 grep LEFT/RIGHT 与 EInk 各词确认）。

---

## 9 大图预览缩放与保存（E3）

### 9.1 上游怎么做的
- 文件 app/src/main/java/io/legado/app/ui/book/read/sheet/PhotoSheet.kt（105 行，唯一 fun PhotoSheet( 在 :30）。
- 容器 AppModalBottomSheet(show, onDismissRequest, title = stringResource(R.string.photo))（:38-42）；主体 AndroidView(factory = { ctx -> PhotoView(ctx).apply { ... } })（:43-45）。
- 图片三级来源：内存 ImageProvider.get(src)（:47-49）-> 本地文件 BookHelp.getImage(book, src) 经 Glide（:52-61）-> URL 经 ImageLoader.load + sourceOrigin（:63-78）。
- (1) 缩放实现：不是 rememberTransformableState / graphicsLayer / detectTransformGestures；用 AndroidView 包裹自定义 View PhotoView（:43-45，ui/widget/image/PhotoView.kt）。PhotoView 内部 GestureDetector + ScaleGestureDetector + RotateGestureDetector（PhotoView.kt:116-118），setScaleType(ScaleType.MATRIX)（:114），缩放走 mAnimMatrix.postScale(scaleFactor, scaleFactor, detector.focusX, detector.focusY)（:1244-1249）。
- (2) 上下限 / 双击回正：上限 MAX_SCALE = 2.5f（PhotoView.kt:38，init mMaxScale = MAX_SCALE :125；PhotoSheet 未调 setMaxScale）；钳制 if (mScale < 1) scale = 1f … else if (mScale > mMaxScale) scale = mMaxScale（PhotoView.kt:501-506，即下限 1、上限 2.5）。双击回正 onDoubleTap（:1204-1235）——放大态 to = 1f（:1216）、未放大 to = mMaxScale 且以触点为中心（:1218-1220），isZoonUp = !isZoonUp（:1231）。
- (3) 长按保存 API 调用链：setOnLongClickListener（PhotoSheet.kt:82-97）-> (drawable as? BitmapDrawable)?.bitmap（:84）-> bmp.compress(Bitmap.CompressFormat.JPEG, 100, stream) 到 ByteArrayOutputStream（:86-89）-> saveImageToGallery(context, byteArray)（:90）-> context.toastOnUi(save_success / "保存失败")（:91-94）。
  - 保存实现 app/src/main/java/io/legado/app/utils/ImageSaveUtils.kt:19-57：MediaStore.Images.Media；文件名 "IMG_" + AppConst.fileNameFormat.format(Date()) + ".jpg"（:26），fileNameFormat = "yy-MM-dd-HH-mm-ss"（AppConst.kt:44-46），MIME_TYPE = "image/jpeg"（:30），Android Q+ 走 RELATIVE_PATH = "Pictures/Legado"（:33，folderName 默认 "Legado" :23）+ IS_PENDING（:34，写后置 0 :46-50），resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, contentValues)（:39）-> openOutputStream(uri).write(byteArray)（:42-44）。保存路径 = Pictures/Legado，文件名 = IMG_yy-MM-dd-HH-mm-ss.jpg。
- (4) 还有什么：Sheet 内无左右翻页按钮、无显式关闭手势代码；关闭仅靠 AppModalBottomSheet 的 onDismissRequest（:40）。PhotoView 有旋转检测器但 isRotateEnable = false（PhotoView.kt:70）且 PhotoSheet 未开启；有单击 onSingleTapUp 延迟 250ms 触发 click（:1199-1202）与拖拽平移。
- 消费判定：有真实渲染消费。ReadBookScreen.kt:738-746 在 state.findSheet<ReadBookSheet.Photo>() != null 时调 PhotoSheet(...)（:740），传 src/sourceOrigin 与 dismiss 回调（:741-745）。

### 9.2 本地现在是什么
- 状态：entry/src/main/ets/pages/ReaderPage.ets:487 @State imagePreviewVisible: boolean = false、:488 @State imagePreviewUri: string = ''；打开 :3574-3575 置 uri/visible；关闭 closeReaderImagePreview :2017-2019；父页透传 imagePreviewCloseRevision（:436，Index.ets:8629）。
- 预览 UI ReaderPage.ets:8113-8129：if (this.imagePreviewVisible) 内含 Column，Row 有 Text('图片预览') 与关闭 Image，主体 Image(this.imagePreviewUri).width('100%').layoutWeight(1).objectFit(ImageFit.Contain).onClick(空)（:8114-8128）。只有 objectFit(Contain) 静态显示 + 关闭按钮；无缩放手势、无双击、无长按保存、无左右翻页（onClick :8122/:8127 为空实现）。
- 本地 SDK 保存 API 与权限（D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.file.photoAccessHelper.d.ts）：createAsset(photoType: PhotoType, extension: string, options?: CreateOptions): Promise<string>（:2316，回调重载 :2258/:2284，返回新资产 URI :2244/:2302，写入需再用 URI 打开 fd）；PhotoType.IMAGE = 1（:174）；CreateOptions { title?: string; subtype?: PhotoSubtype }（:1513-1531，title 不含扩展名 :1416-1418）。权限 ohos.permission.WRITE_IMAGEVIDEO（:2235/:2267/:2293）；声明明确「无权限可用安全组件或授权弹窗保存」（:2231-2233 等），缺权限抛 201 Permission denied（:2245）。
- 本地 entry/src/main/module.json5:11-28 现有 requestPermissions：ohos.permission.INTERNET（:13）、ohos.permission.FILE_ACCESS_PERSIST（:17）、ohos.permission.ACCESS_BIOMETRIC（:21）；未声明 ohos.permission.WRITE_IMAGEVIDEO（该文件全 48 行无此项）。
- 本地未查到 photoAccessHelper/createAsset/saveImage/MediaStore 任何调用（grep entry/src/main/ets 无匹配）。

### 9.3 未查到
- PhotoView.kt:495-514 中做 mScale 钳制的方法名/上下文：只确认 :501-506 钳制逻辑，未逐行确认所属方法。
- 本地 ReaderPage.ets 预览是否有左右翻页/关闭手势：未查到（onClick :8122/:8127 为空实现，无手势处理，无保存入口）。

---

## 附 五项快速确认

| # | 结论 | 核实结果（对/不对 + 行号） |
| --- | --- | --- |
| 1 | D5 边框三字段本地全缺，上游真画描边 | 对。上游 app/src/main/java/io/legado/app/feature/reader/core/style/ReaderBackgroundBounds.kt:43-44 Triple(color, borderWidthPx, borderRadiusPx)、:76-78 borderColorArgb/borderWidthPx/borderRadiusPx；本地 entry/src/main/ets 下三字段 0 命中。 |
| 2 | D4 段评占位字本地缺失 | 对，但本地行号与锚点不同。上游 app/src/main/java/io/legado/app/feature/reader/core/layout/ReaderChapterBlockMeasurer.kt:56 SRC_REPLACE(袮) / :59 REVIEW(꧁)；本地全 ets 仅 3 处袮无꧁：entry/src/main/ets/pages/ReaderPage.ets:2417/:2555/:4442（锚点 2382/2520/4407 有偏移，以 grep 为准）。 |
| 3 | D3 pclick 判不接（只在在线书源产生） | 部分对，需修正措辞：pclick 确由书源注入的 HTML 图片标记产生——app/src/main/java/io/legado/app/feature/reader/platform/AndroidReaderHtmlSourceResolver.kt:51 image.attr("data-legado-pclick")（HTML data-legado-pclick 属性）与 app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderImageOptionsResolver.kt:47 values.valueIgnoreCase("pclick")（图片 URL JSON 参数）。但「只在在线书源产生」这一限定未查到直接证据（本地 epub 书也含 HTML，无法排除本地书源注入）。 |
| 4 | C8 邻章预排本地仅滚动模式 | 对。锚点 2269 实为 entry/src/main/ets/pages/ReaderPage.ets:2302 private prefetchAdjacentChapters()，首句 :2303 if (!this.usesCanvasScroll()) { return; }；调用 :2702。 |
| 5 | C9 正文整本读入 | 对。entry/src/main/ets/data/BookRepository.ets:2742 readTextFileAsync 分块（512KB :2749）读但 :2759-2767 拼回整串返回。 |

---

## 汇总：每项一句话结论 + 是否有未查到

| 项 | 一句话结论 | 上游消费 | 未查到 |
| --- | --- | --- | --- |
| 1 C1 断行 | 上游 ChineseLineBreaker 四模式（NORMAL/PULL_PREVIOUS/HANG/REWIND）+ safeBreakStart 拉丁词保护，按 widthsPx 宽度数组断行；本地全交系统 WordBreak.BREAK_WORD + 逐 cluster 兜底。 | 有 | 本地等价实现（有） |
| 2 C2 流式分页 | 上游页成型即 onPage 流出、页表原地追加+窗口不可变重建，常量 NEXT_CHAPTER_EARLY_PAGE_LIMIT=1 / SCROLL_LOOKAHEAD_PAGES=3；本地整章一次成型全表重排。 | 有 | 本地策略对象等价物（有） |
| 3 C3 快照 | 上游 ReaderChapterPaginationSnapshot 是派生紧凑索引（pageStarts/contentEnd/generation），与完整页表两份，供朗读 pos->页映射与整书预估校正；本地全缺。 | 有 | 本地等价物（有） |
| 4 C4 滚动缓存 | 上游 ScrollPageDrawCache 靠元素列表引用相等做 LRU key（容量 8）、8 字段绘制数据复用；本地仅选区期几何缓存、每帧重画。 | 有 | 本地能否保持引用相等、上游是否另有 clear（有） |
| 5 C7 SVG 下划线 | 上游 mode5 用 AndroidX PathParser 解析、drawPath+缩放绘制、LruCache 上限 32；本地字段有且持久化，但 mode5 落兜底实线、无解析器。 | 有 | AndroidX PathParser 完整命令表（有） |
| 6 D2 图片对齐 | 上游 LEFT/RIGHT 来自书源注入（图片 JSON style 参数 + contentRule.imageStyle），非界面四档，消费链到底；本地作为图片对齐值 0 命中。 | 有 | 上游测试用例、Kotlin 赋值点（有） |
| 7 D6 续行缩进 | 上游 restLineMarginPx 来自 Android LeadingMarginSpan.getLeadingMargin(false)（非 CSS text-indent），首行/续行同源互补、emittedContent=本节是否已吐出块；本地只有布尔 leadingIndent。 | 有 | 本地续行宽度解析路径、CSS 直接赋值（有） |
| 8 E2 墨水屏 | 上游 EInk 判定=appTheme=="4"（非 eInkDisplay），4 个 currentModeValue 配置项+背景另一套共 5 项可见，pageAnimEInk 默认 4=fade；本地无 *EInk 阅读键。 | 有 | 默认 fade 动机注释、本地 EInk 键（有） |
| 9 E3 大图预览 | 上游用自定义 PhotoView（上限 2.5/下限 1/双击回正）+ MediaStore 保存到 Pictures/Legado；本地仅 Contain 静态显示，无缩放保存。 | 有 | PhotoView 钳制方法名、本地手势（有） |
| 10 页数预估 | 本地不做：入口在阅读页页脚（过关），但需新 Room 表 exact_chapter_page_counts+DAO+迁移，触发②否决。 | 有 | 本地实现/表/DAO（有） |
| 11 BGM | 上游真做三链路：A 胶囊绘制+B 标记写入不依赖朗读、C 播放全绑朗读 service；不做朗读时上游意义上 A+B 仍成立、C 缺失。本地 0 实现。 | 有 | 非朗读播放入口、书源注入正文标记（有） |

### 自查结论
1. 每条结论均带 文件:行号（路径 + 具体行号）。已完成。
2. 每项均已回答「上游有消费 vs 只有字段」——本 11 项上游全部有真实消费，无「只有字段」项；第 5 项的「字段存在但未绘制消费」已明确到本地侧标注。已完成。
3. 本地对照均经 grep/read 核实（含改名坑 letterSpacingBefore/linePadTopPx、锚点偏移 ReaderPage.ets:2269->2302、D4 行号偏移等），未凭印象。已完成。
4. 所有「未查到」均已在各项小节明确标注。已完成。
5. 未将推断写成确定：pclick「只在在线书源」已改为「部分对+限定未查到」；pageAnimEInk=4 动机标未查到；AndroidX PathParser 命令清单标未查到；SVG 注释矛盾如实记录。已完成。

> 全文完。本轮全程只读源码/SDK 声明，未修改任何仓库文件、未检查工作区改动内容、未提交。
