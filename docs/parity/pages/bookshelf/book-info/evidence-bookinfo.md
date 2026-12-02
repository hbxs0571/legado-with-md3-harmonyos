# 详情页与书籍信息编辑页：本地 ArkTS vs 上游 Kotlin 逐条对照

- 本地仓库：N:/HarmonyProjects/legado-with-md3-harmonyos，HEAD c0e6e9b
- 上游仓库：N:/HarmonyProjects/legado-with-MD3，源码前缀 app/src/main/java/io/legado/app/
- 只读取证，未修改任何源码。所有行号均为实际读到的行。

上游 ui/book/info/ 目录全清单：BookInfoBackdropStyle.kt、BookInfoContract.kt、BookInfoCoverSizing.kt、BookInfoReadRecordSheet.kt、BookInfoRouteScreen.kt、BookInfoScreen.kt、BookInfoSheets.kt、BookInfoViewModel.kt、ShelfDeleteSheet.kt、edit/BookInfoEditScreen.kt、edit/BookInfoEditViewModel.kt

---

## Q1 封面模糊背景层

### 上游事实

入口 app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:928-1023（BookInfoBackdrop），自下而上 4 层：

1. 封面层（:965-989）：showCover 为真时画 BookCoverImage，fillMaxWidth().height(480.dp)；style.blurCover 为真时加 Modifier.blur(24.dp)（:976-981）；contentScale = ContentScale.Crop；showLoadingPlaceholder = false；解码尺寸 requestBuilder { size(Size(384, 384)) }（:985-987）；memoryCacheKey = "$coverPath#book-info-backdrop"（:971）。封面本身不设任何 opacity，全不透明绘制。
2. seed 叠层（:991-997）：style.applySeedOverlay 为真时 Box(Modifier.fillMaxSize()).background(seedOverlay.copy(alpha = 0.34f))，铺满全屏（fillMaxSize），不是只铺 480。
3. 竖向渐变（:998-1021）：Box(fillMaxSize).background(Brush.verticalGradient(colorStops))，stops 为
   - 0f Color.Transparent
   - 0.20f seedOverlay.copy(alpha = 0.10f)（无 seed 叠层时 Color.Transparent）
   - 0.40f seedOverlay.copy(alpha = 0.18f)（无 seed 叠层时 LegadoTheme.colorScheme.surface.copy(alpha = 0.35f)）
   - 0.60f surface.copy(alpha = 0.85f)
   - 0.80f surface
   - 1f surface
4. seedOverlay 的合成色（:950-954）：val seedOverlay = lerp(LegadoTheme.colorScheme.secondaryContainer, LegadoTheme.seedColor, 0.42f) —— 即 secondaryContainer 与封面主色按 0.42 插值。

动画（:960-963）：Crossfade(targetState = backdropState, animationSpec = tween(800), label = "BackdropCrossfade")，tween 未指定 easing，用 Compose 默认 FastOutSlowInEasing；切换的是整个 backdropState（书名/作者/封面路径/来源/样式任一变化都交叉淡化），不是单纯的透明度淡入。

模式判定：app/src/main/java/io/legado/app/ui/book/info/BookInfoBackdropStyle.kt:9-30，"off" → showCover=true, blurCover=false, applySeedOverlay=true；"off_for_default" → 三项全 false；其余 → 三项全 true。取值来源 BookInfoScreen.kt:863-875：usesDefaultCover 时读 defaultCoverBackground，否则读 networkCoverBackground。

另有一层独立渐变在头部自己身上：BookInfoScreen.kt:1188-1206，Column.background(Brush.verticalGradient(Transparent, applySeedOverlay ? lerp(surface, seedColor, 0.08f).copy(0.5f) : surface.copy(0.5f), surface))，padding(top = 16.dp, bottom = 8.dp)，Arrangement.spacedBy(12.dp)。

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets）

1. 封面层 :492-499：Image(this.book.coverUri).width('100%').height(480).objectFit(ImageFit.Cover).blur(blurCover ? 24 : 0).opacity(this.backdropOpacity)，onAppear 里 animateTo({ duration: 800, curve: Curve.EaseInOut }, () => this.backdropOpacity = 0.45)。
2. seed 叠层 :500-502：Column().width('100%').height(480).backgroundColor(this.seedOverlayColor())；seedOverlayColor() 在 :161-164 返回 "#57" + seed（0x57 = 87 ≈ alpha 0.34）。
3. 竖向渐变 :507-521：linearGradient({ angle: 180, colors: [['#00000000', 0.0], [seedGradientColor(0.10), 0.20], [midGradientColor(), 0.40], [surfaceAlphaColor(0.85), 0.60], [pageBaseColor(), 0.80], [pageBaseColor(), 1.0]] })，hitTestBehavior(HitTestMode.None)。辅助方法：seedGradientColor(alpha) :170-175、midGradientColor() :182-184（有 seed 用 0.18 主色，否则 surfaceAlphaColor(0.35)）、pageBaseColor() :187-190、surfaceAlphaColor(alpha) :193-198。
4. 头部本身 :598-600 只有一句注释「头部不设自己的底色：底色来自背景层的三段渐变」，没有上游那层 1188-1206 的 header 渐变。

### 差异

- 透明度：本地封面额外有 opacity 从 0 淡到 0.45（:495-498），上游封面完全不透明。本地背景因此比上游淡一半以上。
- seed 叠层范围：本地只铺 height(480)（:501），上游 fillMaxSize()（:994）。480 以下本地没有 seed 色，上游一直铺到底。
- seed 合成：上游是 lerp(secondaryContainer, seedColor, 0.42)（BookInfoScreen.kt:950-954）；本地直接用封面主色（:161-164 只拼 alpha），缺 secondaryContainer 参与插值，色相偏纯、缺少上游的「容器色打底」。
- 动画语义：上游 Crossfade(tween(800)) 是内容切换交叉淡化（默认 FastOutSlowInEasing）；本地 800ms Curve.EaseInOut 只是封面层透明度淡入，且每次 onAppear 都从 0 重跑。
- 头部第二层渐变：上游 BookInfoScreen.kt:1188-1206 在头部自身叠了一层 Transparent → lerp(surface, seedColor, 0.08).copy(0.5) → surface 的竖向渐变；本地 :598-600 明确不做这一层，头部完全靠背景层，导致书名/标签区的对比度与上游不同。
- 解码尺寸：上游显式 size(Size(384, 384))（:985-987），本地 Image 未指定解码尺寸，按原图解码。

---

## Q2 顶部四张动作卡

### 上游事实

app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1391-1493（BookInfoActions）。

容器 Row（:1436-1442）：fillMaxWidth().background(LegadoTheme.colorScheme.surface).padding(horizontal = 16.dp, vertical = 8.dp)，horizontalArrangement = Arrangement.spacedBy(8.dp)。

冲突判定（:1423）：val conflictHighlight = !inBookshelf && hasShelfDuplicates。

卡 1「书架」——四态图标（:1445-1449）：
- conflictHighlight → Icons.Default.Shuffle
- inBookshelf → Icons.Outlined.Book
- 其余 → Icons.Default.BookmarkAdd

卡 1 文案五态（:1424-1430）：
- showShelfRemoveHint → R.string.click_to_remove（zh「点击删除」，values-zh-rCN/strings.xml:551）
- showLongPressGroupHint → R.string.long_press_group（zh「长按分组」，:552）
- inBookshelf → R.string.already_in_bookshelf（zh「已在书架」，:316）
- conflictHighlight → R.string.bookshelf_conflict_hint（zh「疑似重复」，:3746）
- 其余 → R.string.add_to_bookshelf（zh「放入书架」，:550）

提示态由 :1400-1418 的三个 rememberSaveable + LaunchedEffect(inBookshelf) 驱动：加入书架后 delay(1000) 出 showShelfRemoveHint，再 delay(1000) 出 showLongPressGroupHint。

卡 1 颜色（:1452-1461）：冲突时 containerColor = secondaryContainer / contentColor = onSecondaryContainer；否则 surfaceContainerLow / onSurface。onLongClick = onGroupClick（:1462）。

卡 2（:1474-1479）：Icons.AutoMirrored.Outlined.FormatListBulleted + R.string.view_toc（zh「查看目录」，:959）
卡 3（:1480-1485）：Icons.Default.Code + R.string.change_origin（zh「换源」，:142）
卡 4（:1486-1491）：Icons.Default.Timeline + R.string.read_record（zh「阅读记录」，:1082）

卡片组件（:1495-1531 BookInfoActionCard）：外层 GlassCard（默认 surfaceContainerLow / onSurface），内层 Column(fillMaxWidth().padding(horizontal = 8.dp, vertical = 12.dp))，spacedBy(4.dp)，居中，AppIcon + AnimatedTextLine(style = bodySmall, maxLines = 2)。GlassCard 定义在 app/src/main/java/io/legado/app/ui/widget/components/card/GlassCard.kt:129-159，cornerRadius 默认 MiuixCardDefaults.CornerRadius，可被 themeSettings.baseCardCornerRadius 覆盖（默认 16f，app/src/main/java/io/legado/app/domain/model/settings/ThemeSettings.kt:29）。

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets）

- 容器 Row :607-616，padding({ left: 12, right: 12, top: 14, bottom: 16 })，无 background。
- 四张卡的实际 icon 名与固定文案（:608-615）：
  - icon: 'bookmark'，label = BookRepository.isBodyMissing(this.book) ? '移出缺正文记录' : '已在书架'（:609-610）
  - icon: 'list'，label '查看目录'（:613）
  - icon: 'swap'，label '换源'，onSelect 走 onUnavailableAction('在线换源将在 P5 接入')（:614）
  - icon: 'profileTimeline'，label '阅读记录'（:615）
- 卡片组件 BookInfoAction :840-857：Column.layoutWeight(1).height(72).justifyContent(Center)，AppGlyph(glyphSize: 20) + margin bottom 7，Text.fontSize(12).maxLines(1)，backgroundColor(themeAppBackground ? Transparent : themePureBlack ? '#121212' : themeColorSurfaceElevated)，borderRadius(14)，margin({ left: 4, right: 4 })。

### 差异

- 图标：本地只有 1 套图标（'bookmark' / 'list' / 'swap' / 'profileTimeline'），没有上游的 Icons.Default.Shuffle（冲突态）、Icons.Outlined.Book（在架态）、Icons.Default.BookmarkAdd（未在架态）三态切换，也没有 Icons.AutoMirrored.Outlined.FormatListBulleted、Icons.Default.Code、Icons.Default.Timeline 的对应物。
- 文案：本地只有两态「已在书架 / 移出缺正文记录」，缺上游的「点击删除」「长按分组」「疑似重复」「放入书架」四种状态；即本地默认就假定书已在书架。
- 冲突态视觉：本地没有 conflictHighlight，也没有 secondaryContainer 底色与 onSecondaryContainer 前景。
- 长按：本地 BookInfoAction（:840-857）只有 onClick，没有上游 :1462 的 onLongClick = onGroupClick。
- 容器：上游 Row 有 background(surface) 与 padding(horizontal 16, vertical 8)、spacedBy(8)（:1436-1442）；本地 Row 无底色，padding 是 12/12/14/16，卡间距靠 margin left/right 4（:854）。
- 卡片尺寸：上游高度由内容决定（padding 竖 12 + bodySmall 两行），本地固定 height(72)、文案 maxLines(1)（上游 maxLines=2）。
- 圆角：上游走 baseCardCornerRadius（默认 16f，可被用户设置覆盖）；本地写死 14（:854）。
- 底色：上游 surfaceContainerLow（可被 GlassCard 的 containerOpacity 调透明）；本地 themeColorSurfaceElevated（pureBlack 时 '#121212'），不参与玻璃透明度。

---

## Q3 标签行（书名下方那排小标签）

### 上游事实

数据计算在 app/src/main/java/io/legado/app/ui/book/info/BookInfoViewModel.kt:1292-1315（refreshMeta）：
- :1295 book.upKind()
- :1296-1300 groupNames = bookGroupRepository.getGroupNames(book.group).joinToString(",")，normalizedGroupNames = groupNames.ifBlank { null }
- :1306 val finalKinds = book.getDisplayTagList()
- :1307-1308 parseHighlightedTags(finalKinds, enabledRules) → (highlighted, regular)
- :1312 currentKindLabels = it.regular（高亮命中的标签被抽走，不进普通标签行）

getDisplayTagList 定义 app/src/main/java/io/legado/app/help/book/BookExtensions.kt:149-150：(getCustomTagList() + getSourceTagList()).distinct()；getCustomTagList :146-147 按英文逗号与换行 splitNotBlank。

upKind() 定义 BookExtensions.kt:343-379，是这排标签的核心算法：
- :344 fileSizePattern = Regex("^数字开头 + b/kb/M/G/T 结尾"，IGNORE_CASE)
- :345 wordCountPattern = Regex("任意 + 数字 + 字 结尾")
- :346-352 kind?.splitNotBlank(",", 换行) 后 filter：非空白、不匹配文件大小正则、不匹配字数正则（把历史上混进 kind 的文件大小、字数剔除）
- :354-359 if (isLocal) → getBookTypeName()，若 != "未知类型" 且 !kinds.contains(typeName) 则 kinds.add(0, typeName)（插到第 0 位）
- :361-368 本地书再 FileDoc.fromFile(bookUrl).size → ConvertUtils.formatFileSize(size) 追加到末尾
- :371-376 wordCount 非空则追加
- :378 kind = kinds.distinct().joinToString(",")

格式名 getBookTypeName() 定义 BookExtensions.kt:114-127：isLocalTxt→"TXT"、isEpub→"EPUB"、isUmd→"UMD"、isPdf→"PDF"、isMobi→"MOBI"、isAudio→"有声书"、isImage→"漫画"、isOnLineTxt→"小说"、isWebFile→"网页文件"、else→"未知类型"。

渲染 app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1354-1384：kindLabels.isNotEmpty() || !groupNames.isNullOrBlank() 时画 LazyRow，fadingEdge(kindListState)，spacedBy(8.dp)；先一个 groupNames 的 TextCard(text = stringResource(R.string.group_s, it))（group_s 就是 "%s"，values-zh-rCN/strings.xml:787），再 itemsIndexed(kindLabels) 逐条 TextCard；样式统一 labelLargeEmphasized，backgroundColor = surfaceContainer，contentColor = onSurfaceVariant。
TextCard 定义 app/src/main/java/io/legado/app/ui/widget/components/card/TextCard.kt:27-89：cornerRadius = 8.dp、horizontalPadding = 8.dp、verticalPadding = 4.dp、maxLines = 2。

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets:583-597）

一个 Row（非 LazyRow，无 fadingEdge）里混了 5 路来源，顺序固定：

1. :584 this.book.category（BookRepository.readBookRow 的 kind 列，entry/src/main/ets/data/BookRepository.ets:951 → RdbCodec.text(resultSet, 3)）
2. :585-588 this.book.groupNames 逐条；:589-591 为空时补一条 this.book.groupName ?? (isLocal ? '本地未分组' : '书架')
3. :592 this.getFormatLabel() —— :216-223：format === 'epub' → 'EPUB'、'txt' → 'TXT'、'pdf' → 'PDF'、'mobi' → 'MOBI'、'umd' → 'UMD'，else 分支直接 return this.book.category（即没有格式名时把分类再输出一次，与第 1 条重复）
4. :593 this.fileSizeLabel（loadFileSize :200-208：contentPath 为空或 format === 'epub' 时直接 return；否则 fileIo.statSync(contentPath).size 经 formatFileSize :210-214 转 B/KB/MB）
5. :594-596 this.getCustomTags() —— :225-228 按换行、英文逗号、中文逗号切 customTag

样式 BookInfoTag :828-837：Text.fontSize(13).fontColor(themeColorTextSecondary)、padding 10/10/6/6、backgroundColor('#171820')、borderRadius(14)、margin({ right: 8 })。

### 差异

- 来源构成：上游标签行 = groupNames（1 条） + kindLabels（来自 kind 列经 upKind() 清洗后，本地书第 0 位插格式名、末尾插文件大小、再插字数）；本地把 category、groupNames、格式名、文件大小、自定义标签五路并列，其中 category（kind 列原文）与 getFormatLabel() 的 else 分支会输出同一个字符串，出现重复标签。
- 顺序：上游格式名固定在第 0 位（BookExtensions.kt:358 kinds.add(0, typeName)）、文件大小与字数在末尾；本地格式名排第 3、文件大小第 4、自定义标签最后。
- 判定分支：上游有 有声书（isAudio）、漫画（isImage）、小说（isOnLineTxt）、网页文件（isWebFile）四类（BookExtensions.kt:114-127）；本地 getFormatLabel()（:216-223）只有 EPUB/TXT/PDF/MOBI/UMD 五种，音频书与漫画书没有对应标签。
- 清洗：上游用两条正则剔除混进 kind 的「文件大小」「N 字」并去重（BookExtensions.kt:344-352、:378）；本地没有任何清洗与去重。
- 字数：上游 :371-376 会把 wordCount 作为标签追加；本地详情页不显示字数标签。
- 容器：上游 LazyRow + fadingEdge + spacedBy(8)（BookInfoScreen.kt:1356-1361），横向可滚、右侧渐隐；本地是固定 Row（:583），标签多了直接溢出被裁，没有滚动。
- 样式：上游 TextCard 圆角 8、内边距 8/4、labelLargeEmphasized、surfaceContainer/onSurfaceVariant、maxLines = 2（TextCard.kt:34-39、:83）；本地圆角 14、内边距 10/6、fontSize 13、写死底色 '#171820'、无 maxLines。
- 高亮标签：上游 parseHighlightedTags(finalKinds, ...) 的输入是 getDisplayTagList() = 自定义标签 + 书源标签（BookInfoViewModel.kt:1306-1308）；本地 refreshHighlightedTags（:128-132）只喂 getCustomTags() + category，注释也写了「本地没有书源标签」。

---

## Q4 作者行下面那一行

### 上游事实

app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1334-1339：

    AnimatedTextLine(
        text = stringResource(R.string.origin_show, book.originName),
        style = LegadoTheme.typography.labelMedium,
        color = LegadoTheme.colorScheme.primary,
        modifier = Modifier.clickable(onClick = onOriginClick)
    )

origin_show 在 values-zh-rCN/strings.xml:324 与 values/strings.xml:354 都是 "%s"，即这一行只有书源名本身，没有前缀、没有分隔符。颜色是 colorScheme.primary，字号 labelMedium，整行可点进书源详情页。作者行在它上面（:1325-1333），文案 R.string.author_show（zh:249 也是 "%s"）。

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets）

第三行是一个 Row（:556-562），拆成两段 + 一个分隔符：

- :557 Text(this.statusLabel()).fontSize(14).fontColor('#B9C8FF')
- :558 Text(' · ').fontSize(14).fontColor('#777B88')
- :559-561 Text(this.sourceLabel()).fontSize(14).fontColor('#9FA6C8').maxLines(1)... ，.onClick(() => this.onOriginClick())

statusLabel()（:231-234）三分支：isBodyMissing → 'Android 备份 · 正文缺失'；isLocal → '本地书籍'；else → '书籍详情'。

sourceLabel()（:242-246）三分支：
- this.book.isLocal → '本地文件'
- 否则 androidOriginalPath 非空 → 原样返回该路径
- 否则 → '未知来源'

onOriginClick()（:254-257）：本地书直接 return（无反应）；非本地弹 onUnavailableAction('来源：' + this.sourceLabel())。

### 差异

- 内容：上游这一行 = book.originName 一个字符串（书源名）；本地这一行 = 「状态 · 来源」两段，状态段是本地自造的三个词（'Android 备份 · 正文缺失' / '本地书籍' / '书籍详情'），来源段是本地文件路径或 '本地文件'/'未知来源'。上游没有状态段。
- 数据来源：上游取 BookInfoBookUi.originName（BookInfoViewModel.kt:2099 originName = originName）；本地 Book 模型（entry/src/main/ets/model/Book.ets）没有 originName，退化成 androidOriginalPath（entry/src/main/ets/data/BookRepository.ets:983，读第 10 列 originName）。
- 点击：上游进书源详情页；本地书点了无反应，非本地书只弹一条「来源：xxx」提示。
- 颜色/字号：上游 colorScheme.primary + labelMedium；本地两段各用写死的 '#B9C8FF' 与 '#9FA6C8'，fontSize 14。

---

## Q5 简介区

### 上游事实

app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1534-1625（BookInfoSummary）。整块是一个 Column(fillMaxWidth().background(surface).padding(start=16, end=16, top=8, bottom=16))，spacedBy(4.dp)（:1544-1550）。

- :1551-1555 toc_s + book.durChapterTitle ?: R.string.loading，titleMedium + Bold
- :1556-1560 lasted_show + book.latestChapterTitle ?: ""，bodyMedium，onSurfaceVariant
- :1561-1596 一行统计：read_chapter_total（"共 %d 章"，zh:1784）+ AppText("|") + 三态「未读 / 已读完 / 已读 %d 章」（zh:1994 / :1785）+ tocLoadFailed 时追加 error_load_toc（zh:645）
- :1597 Spacer(4.dp)
- :1598-1611 remark 非空时一个 GlassCard(onClick = onRemarkClick, containerColor = surfaceContainerLow)，内 Column(padding 16.dp, spacedBy 4.dp) + AnimatedTextLine(style = labelMediumEmphasized) —— 没有「备注」小标题
- :1612 Spacer(4.dp)
- :1613-1623 BookInfoIntro(...)

简介本体 BookInfoIntro（:1635-1696）：parseBookInfoIntro(intro)（:1710-1720）返回 null 时直接 AnimatedTextLine(stringResource(R.string.intro_show_null), bodyMedium)（intro_show_null = 「简介：暂无简介」，zh:322）；否则按 useweb / usehtml / md 前缀分 Web / Html / Markdown 三支，其余走 Plain(HtmlFormatter.formatDisplayText(intro))，Plain 分支（:1691-1694）就是 AnimatedTextLine(c.text, bodyMedium)，没有 maxLines 限制。

结论：上游没有「小说简介」这类小标题，也没有分隔条；正文是 bodyMedium，无行数上限，靠 AnimatedTextLine 自身展开。

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets:648-671）

一张卡 Column.padding(18).borderRadius(18).backgroundColor(themeAppBackground ? Transparent : themePureBlack ? '#0A0A0A' : themeColorSurfaceTertiary).margin({ left: 16, right: 16, bottom: 24 })：

- :649 Text('小说简介').fontSize(20).fontWeight(FontWeight.Bold) —— 有自造小标题
- :651-653 有简介时 Text(this.book.description).fontSize(16).lineHeight(25).fontColor('#D0D2DB')，margin top 12
- :654-660 空态：Text('暂无小说简介').fontSize(16) + 第二行说明 isLocal ? '本地导入文件没有附带简介信息。' : '当前没有可显示的简介内容。'
- :661-669 备注非空时块内再加 Text('备注').fontSize(16).fontWeight(Medium) 小标题 + 正文，整块 onClick(() => this.onOpenEditPage())

### 差异

- 小标题：上游没有（BookInfoScreen.kt:1544-1623 全段无「简介」标题）；本地 :649 有 20 号 Bold 的「小说简介」。
- 分隔条：上游没有分隔线，只靠 Spacer(4.dp)（:1597、:1612）留白；本地卡片之间靠 margin bottom 14/24 分隔，也没有分隔条 —— 这点相同，但本地多了一层卡片底色（surfaceTertiary / pureBlack '#0A0A0A'），上游整块直接铺在 surface 上。
- 正文样式：上游 bodyMedium、无 maxLines；本地 fontSize 16 + lineHeight 25，无 maxLines（同样不截断）。
- 备注：上游是 GlassCard(surfaceContainerLow) 独立卡片、无标题、labelMediumEmphasized（:1598-1611）；本地是同一个简介卡里的「备注」小标题块 + fontSize 14 / lineHeight 21 正文（:661-669），并把它做成进编辑页的入口（上游点备注也是 onRemarkClick，语义相近但容器与字号不同）。
- 空态：上游一句「简介：暂无简介」（带「简介：」前缀，bodyMedium）；本地是「暂无小说简介」+ 一句分支说明。
- 富文本：上游支持 useweb / usehtml / md 三种前缀渲染（:1698-1720 的 BookInfoIntroContent 四分支）；本地只做 Text(description) 纯文本，没有任何前缀解析。

---

## Q6 「最新 · xxx」这一行

### 上游事实

渲染：app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1556-1560，stringResource(R.string.lasted_show, book.latestChapterTitle ?: "")；lasted_show = "最新 · %s"（values-zh-rCN/strings.xml:131）。为 null 时显示「最新 · 」（后缀空）。

数据来源链路：
- 字段：app/src/main/java/io/legado/app/data/entities/Book.kt:91 var latestChapterTitle: String? = null
- 进 UI：app/src/main/java/io/legado/app/ui/book/info/BookInfoViewModel.kt:2108 latestChapterTitle = latestChapterTitle（Book.toBookInfoBookUi()，:2092 起）
- 写入方一：app/src/main/java/io/legado/app/model/webBook/BookChapterList.kt:173-179 book.latestChapterTitle = list.getOrElse(book.simulatedTotalChapterNum() - 1) { list.last() }.getDisplayTitle(...) —— 目录的最后一章，经过替换规则与简繁转换后的显示标题
- 写入方二：app/src/main/java/io/legado/app/model/localBook/LocalBook.kt:170-176 同上逻辑
- 写入方三：app/src/main/java/io/legado/app/model/webBook/BookInfo.kt:113 if (it.isNotEmpty()) book.latestChapterTitle = it —— 书源详情规则 infoRule.lastChapter
- 上一行是 toc_s = "在读 · %s"（zh:788），取 book.durChapterTitle ?: "加载中…"（zh:357）

### 本地事实（entry/src/main/ets/pages/BookInfoPage.ets）

- :619 Text(this.book.progress > 0 ? '在读 · ' + this.book.lastChapter : '尚未开始阅读')，fontSize 19 Bold
- :622 Text('最新 · ' + (this.book.latestChapterTitle ?? ''))，fontSize 16，fontColor themeColorTextSecondary
- :625-629 第三行「共 N 章」 / '  |  ' / readStateLabel()

字段链路（entry/src/main/ets/）：
- 模型 model/Book.ets:62-63 注释「最新章节标题，对应上游 Book.latestChapterTitle」，latestChapterTitle?: string
- 读库 data/BookRepository.ets:989 latestChapterTitle: RdbCodec.optionalText(resultSet, 24)，列序见 :202-206（第 24 个是 latestChapterTitle）
- 写库 :1576 const latestChapterTitle = book.latestChapterTitle ?? lastChapter;（缺省回退到 lastChapter）
- 目录回填 :1693 / :2108 / :2462 / :2543 / :2627 全部是 chapterTitles[titles.length - 1]
- 备份导入 data/OldBookShelfImporter.ets:99 latestChapterTitle: raw.lastChapterName

关于「为什么可能显示成『封面』」：本地并没有把封面图路径写进这一行。全文里字面量「封面」只出现在 entry/src/main/ets/data/EpubRepository.ets:383（pathName.toLowerCase() === 'cover' ? '封面' : nameFromMarkup || pathName）与 :559（卷首页 resource.isCoverPage ? '封面'）。也就是说，EPUB 里那个 href 叫 cover 的页面会被本地命名为章名「封面」，一旦它落在目录最后一位，:2108 等处的 chapterTitles[last] 就把「封面」写进 latestChapterTitle，详情页 :622 于是显示「最新 · 封面」。这不是渲染层 bug，而是 EPUB 封面页被当成普通章节写进了目录并成为末章。

### 差异

- 数据来源：上游三个写入方（目录末章 BookChapterList.kt:173-179 / LocalBook.kt:170-176、书源详情规则 BookInfo.kt:113）；本地只有「目录末章」一路（BookRepository.ets:1693/2108/2462/2543/2627），没有书源详情规则这一路，也没有 getDisplayTitle 的替换规则/简繁转换处理。
- 空值：上游 null → 「最新 · 」（BookInfoScreen.kt:1557 的 ?: ""）；本地 ?? ''（:622）表现相同，但本地写库时 :1576 会回退成 lastChapter，所以本地这一行更容易变成「当前阅读章」而不是真正的「最新章节」。
- 上一行：上游固定渲染「在读 · %s」，durChapterTitle 为空时显示「在读 · 加载中…」；本地 progress > 0 才显示「在读 · …」，否则整句换成「尚未开始阅读」。
- 样式：上游 titleMedium Bold + bodyMedium/onSurfaceVariant；本地 19 Bold + 16 / themeColorTextSecondary。

---

## Q7 详情页右上角更多菜单（溢出菜单）

### 上游事实

组件 app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1033-1142（BookInfoOverflowMenu）。

外层是 :1041 RoundDropdownMenu(expanded = expanded, onDismissRequest = onDismissRequest)，内部全是 RoundDropdownMenuItem，**没有 leadingIcon 参数**，即纯文字无图标。

项数与顺序（条件全满足时共 19 项）：

1. :1042-1047 bookSourceUi?.hasCustomButton == true → R.string.custom_button（zh「自定义按钮」，values-zh-rCN/strings.xml:2702）
2. :1048-1053 inBookshelf → R.string.edit（zh「编辑」，:60）
3. :1054-1057 R.string.refresh（zh「刷新」，:220）
4. :1058-1061 R.string.read_record（zh「阅读记录」，:1082）
5. :1062-1068 inBookshelf && book != null → R.string.book_disable_read_record（zh「独立关闭阅读记录」，:1083），isSelected = book.disableReadRecord
6. :1069-1072 book?.isLocal == true → R.string.re_sync_webdav（zh「重新同步远程书籍」，:2043）
7. :1073-1078 同上 → R.string.upload_to_remote（zh「上传 WebDav」，:1359）
8. :1079-1084 bookSourceUi?.hasLogin == true → R.string.login（zh「登录」，:569）
9. :1085-1090 bookSourceUi != null → R.string.set_source_variable（zh「设置源变量」，:1237）
10. :1091-1095 同上 → R.string.set_book_variable（zh「设置书籍变量」，:1238）
11. :1096-1099 同上 → R.string.copy_book_url（zh「拷贝书籍 URL」，:1113）
12. :1100-1102 同上 → R.string.copy_toc_url（zh「拷贝目录 URL」，:1114）
13. :1103-1106 R.string.to_top（zh「置顶」，:477）
14. :1107-1113 book?.isLocal == false → R.string.allow_update（zh「允许更新」，:502），isSelected = book.canUpdate
15. :1114-1120 book?.isLocal == true && book.type and BookType.text > 0 → R.string.split_long_chapter（zh「拆分超长章节」，:504），isSelected = book.splitLongChapter
16. :1121-1125 R.string.delete_alert（zh「删除提醒」，:1478），isSelected = state.deleteAlertEnabled
17. :1126-1129 R.string.clear_cache（zh「清理缓存」，:251）
18. :1130-1133 R.string.log（zh「日志」，:851）
19. :1134-1140 按 state.bookPrivate 二选一：R.string.private_unmark_book（zh「取消私密标记」，:1539）/ R.string.private_mark_book（zh「标记为私密」，:1538），isSelected = state.bookPrivate

菜单容器 app/src/main/java/io/legado/app/ui/widget/components/menuItem/RoundDropdownMenu.kt:52-111：shape 默认 MaterialTheme.shapes.medium（M3 medium = 16dp 圆角），shadowElevation = 4.dp，verticalSpacing = 8.dp；miuix 分支（:64-82）用 WindowListPopup + ListPopupColumn，Column.background(surfaceContainer)，上下各一个 Spacer(12.dp)；非 miuix 分支（:83-109）用 DropdownMenu(shape, shadowElevation, containerColor = surfaceContainerLow) 包 Column(spacedBy(verticalSpacing))。**宽度由内容驱动，没有任何固定 dp 值**，最宽约束来自 RoundDropdownMenuItem 文字 widthIn(max = 200.dp)。

菜单项 app/src/main/java/io/legado/app/ui/widget/components/menuItem/RoundDropdownMenuItem.kt:44-140：参数 (text, color, onClick, modifier, isSelected, leadingIcon, trailingIcon, enabled, contentPadding = MenuDefaults.DropdownMenuItemContentPadding)；miuix 分支（:66-112）Row padding(horizontal = 20.dp, vertical = 12.dp)，文字 widthIn(max = 200.dp)、body1 字号、Medium 字重，右侧 Check 图标 size(20.dp)，未选中时 tint = Color.Transparent；非 miuix 分支（:130-140）Surface(padding horizontal 8.dp, shape = MaterialTheme.shapes.small, color = colorScheme.surface)。

### 本地事实

- 常量 entry/src/main/ets/pages/BookInfoPage.ets:21 OVERFLOW_MENU_WIDTH = 260。
- 项目列表 :405-429 overflowItems()，共 8 项，本地书再 push 一项 export_epub，合计 9 项：
  - :407-410 edit「编辑」
  - :411-413 refresh「刷新」
  - :414-416 read_record「阅读记录」
  - :417-419 book_disable_read_record「独立关闭阅读记录」
  - :420-421 copy_book_url「拷贝书籍 URL」
  - :422-423 to_top「置顶」
  - :424-425 delete_alert「删除提醒」
  - :426-428 private「标记为私密 / 取消私密标记」
  - :429 isLocal 时 export_epub「导出为 EPUB」（本地自增，上游无此项）
  - :400-403 的注释自己写明「上游 19 项里本地能做 8 项」
- 全部项无 icon 字段，走 UiMenu 的文字分支。
- 弹出面板 :478-485 OverflowMenuPopup → UiMenuPanel(panelWidth = OVERFLOW_MENU_WIDTH)；触发点 :692 TopBarButton(icon = 'more', menuMode = true) + :700 bindPopup(..., { width: OVERFLOW_MENU_WIDTH }) —— 宽度写死 260vp。
- 面板视觉 entry/src/main/ets/components/UiMenu.ets：:19 MENU_CORNER = 16、:21 MENU_ITEM_CORNER = 8、:23 MENU_ITEM_MIN_HEIGHT = 48、:25 MENU_ITEM_GAP = 8、:27 MENU_PADDING_V = 8、:29 MENU_PADDING_H = 8、:31-32 项内边距 12/12、:36 MENU_FONT_SIZE = 14、:38 MENU_CHECK_SIZE = 18、:40 MENU_ICON_SIZE = 18、:42 MENU_DISABLED_OPACITY = 0.38、:44 MENU_MAX_SCREEN_RATIO = 0.7；容器 :120-137 Scroll > Column(space 8) > width(panelWidth) / padding 8 / backgroundColor themeColorSurfaceSecondary / borderRadius 16；项 :101-111 width 100% / minHeight 48 / padding 12 / borderRadius 8 / backgroundColor themeColorSurfacePrimary。
- 选中态 :95-99 用 profileCheck 图标（MENU_CHECK_SIZE 18），未选中透明 —— 与上游 miuix 分支的 Check(size 20.dp, 未选中 transparent) 同构。

### 差异

- 项数：上游最多 19 项（BookInfoScreen.kt:1042-1140）；本地固定 8 项 + 本地书 1 项 = 9 项（BookInfoPage.ets:405-429）。缺 custom_button、re_sync_webdav、upload_to_remote、login、set_source_variable、set_book_variable、copy_toc_url、allow_update、split_long_chapter、clear_cache、log 共 11 项。
- 本地多出上游没有的 export_epub（:429）。
- 宽度：上游由内容驱动、无固定值（RoundDropdownMenu.kt:52-111），文字最宽 200.dp；本地写死 260vp（BookInfoPage.ets:21、:700），与内容无关，短文案时明显偏宽、长文案时不能自适应。
- 容器底色：上游非 miuix 分支 surfaceContainerLow、miuix 分支 surfaceContainer（RoundDropdownMenu.kt:64-82、:83-109）；本地 themeColorSurfaceSecondary（UiMenu.ets:120-137）。
- 菜单项底色：上游非 miuix 分支每项 Surface(color = colorScheme.surface, shape = shapes.small)（RoundDropdownMenuItem.kt:130-140）；本地每项 themeColorSurfacePrimary + borderRadius 8（UiMenu.ets:101-111）。
- 项内边距：上游 miuix 分支 horizontal 20 / vertical 12（RoundDropdownMenuItem.kt:66-112）；本地 12/12（UiMenu.ets:31-32），水平少 8。
- 字号：上游 body1（约 16sp）+ Medium；本地 fontSize 14 + Medium（UiMenu.ets:36、:86-93）。
- 勾选尺寸：上游 Check size(20.dp)；本地 MENU_CHECK_SIZE 18（UiMenu.ets:38）。
- 上下留白：上游 miuix 分支上下各 Spacer(12.dp)；本地 MENU_PADDING_V 8（UiMenu.ets:27）。

---

## Q8 书籍信息编辑页

### 上游事实

文件 app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt，共 578 行。

骨架 :96-134：AppScaffold + GlassMediumFlexibleTopAppBar(title = R.string.book_info_edit（zh「书籍信息编辑」，values-zh-rCN/strings.xml:491），navigationIcon = TopBarNavigationButton(onClick = onBack)，actions = TopBarActionButton(onClick = viewModel.save(onSave), imageVector = Icons.Default.Save, contentDescription = R.string.save（zh「保存」，:273）)，scrollBehavior = GlassTopAppBarDefaults.defaultScrollBehavior())；content :116-134 fillMaxSize().padding(paddingValues).consumeWindowInsets(paddingValues).imePadding().verticalScroll(rememberScrollState())。

**分组方式：没有卡片分组**。整个表单是一个 Column(modifier.padding(16.dp))（:167-169），字段直接平铺，只有「知识」一块用了 NormalCard（:296-349 BookKnowledgeEditCard）。**编辑页没有「分组」字段**（全文 group 只出现在 :29 的 import 与 :326 的 Icons.Default.Group 图标名里）。

字段逐项（控件类型 + 行号）：

1. 封面区 :170-221 —— Row(spacedBy(16.dp)) 居中：CoilBookCover(width = 110.dp, preferCache = true, bookUrl)；右侧 Column(weight 1f, spacedBy(8.dp), CenterHorizontally) 内 Row(spacedBy(12.dp)) 三个 MediumOutlinedButton：Icons.Default.ImageSearch（contentDescription = R.string.refresh_cover，zh「刷新封面」:818，:195-198）、Icons.Default.FolderOpen（R.string.select_folder，zh「选择文件夹」:712，:199-203）、Icons.Default.Replay（R.string.cover_reset，zh「封面已重置」:2683，:204-208）。
2. 书籍类型 :211-219 —— BookTypeDropdown（下拉）：三项 TEXT / AUDIO / IMAGE，对应 R.string.book_type_text / book_type_audio / book_type_image。
3. 知识卡 :223-229 —— BookKnowledgeEditCard。
4. 固定书籍类型 :231-236 —— SwitchSettingItem(title = R.string.fixed_book_type「固定书籍类型」，summary = R.string.fixed_book_type_summary「书籍更新后不覆盖书籍类型」，checked = uiState.fixedType)，**开关控件**。
5. 书名 :238-244 —— AppTextField（输入框，label = R.string.book_name「书名」，zh:120）。
6. 作者 :246-252 —— AppTextField（label = R.string.author「作者」，zh:248）。
7. 封面链接 :254-260 —— AppTextField（label = R.string.cover_url「封面链接」，zh:121）。
8. 书源分类 :262-269 —— AppTextField(readOnly = true, value = sourceKindList.joinToString(", "), label = R.string.source_categories「书源分类」，zh:3471)，**只读输入框**（非下拉）。
9. 我的标签 :271-276 —— KindEditor(kindList, onKindListChange, onReset, backgroundColor = surfaceInput)。
10. 内容简介 :278-284 —— AppTextField（label = R.string.book_intro「内容简介」，zh:320）。
11. 书籍备注 :286-292 —— AppTextField（label = R.string.book_remark「书籍备注」，zh:2010）。

全部 AppTextField 均 fillMaxWidth() 且 backgroundColor = LegadoTheme.colorScheme.surfaceInput，字段间 Spacer(8.dp)（:237、:245、:253、:261、:270、:277、:285）。

BookTypeDropdown :351-406：ExposedDropdownMenuBox(padding horizontal 8.dp) + AppTextField(readOnly = true, lineLimits = TextFieldLineLimits.SingleLine, label = R.string.book_type_label「书籍类型」，zh:124，backgroundColor = surfaceInput，trailingIcon = ExposedDropdownMenuDefaults.TrailingIcon(expanded = expanded)) + menuAnchor(PrimaryEditable) + RoundDropdownMenu 逐项 RoundDropdownMenuItem。

KindEditor :408-549：「我的标签」(R.string.my_tags，zh:3472) 标题；LazyRow(weight 1f, fadingEdge, contentPadding vertical 4.dp, spacedBy(8.dp)) 内 ReorderableItem + KindChip，点击设 editingIndex，长按 longPressDraggableHandle 带 HapticFeedbackType.GestureThresholdActivate / GestureEnd；尾部 Spacer(8) + MediumOutlinedButton Icons.Default.Replay（reset，:483-489）+ Spacer(8) + MediumOutlinedButton Icons.Default.Add（add，:491-498）；editingIndex != null 时 AppAlertDialog(title = add_tag / edit_tag，content = AppTextField(label = tag)，confirmText = ok，dismissText = isAdding ? cancel : delete)。

KindChip :551-578：NormalCard(cornerRadius = 8.dp, containerColor = surfaceContainer, contentColor = onSurface, elevation = isDragging ? 2.dp : 0.dp) + AnimatedTextLine(style = labelLargeEmphasized, maxLines = 1, Ellipsis, padding horizontal 8.dp vertical 4.dp)。

BookKnowledgeEditCard :296-349：NormalCard(fillMaxWidth) 内 Column(padding 16.dp, spacedBy 12.dp)，AppText(R.string.book_info_knowledge「知识」，zh:2921, titleMedium) + LazyRow(spacedBy 8.dp) 四个 MediumOutlinedButton（enabled = bookUrl.isNotEmpty()）：Icons.AutoMirrored.Outlined.FormatListBulleted（book_characters，:314-321）、Icons.Default.Group（character_network，:322-329）、Icons.Default.Book（book_knowledge，:330-337）、Icons.Default.Timeline（plot_events，:338-345）。

输入框视觉 app/src/main/java/io/legado/app/ui/widget/components/AppTextField.kt:143-234：使用 M3 TextField，shape = TextFieldDefaults.shape（M3 默认 4dp 小圆角，非 16dp），label 内嵌在输入框内，四种状态（focused/unfocused/disabled/error）的 containerColor 全部取传入的 backgroundColor，只有 backgroundColor == Color.Transparent 时才去掉 indicator（下划线）；默认有 indicator。surfaceInput 的来源是 app/src/main/java/io/legado/app/ui/theme/ThemeColorSchemeOverride.kt:100 val surfaceInput = themeSettings.bookInfoInputColor。

### 本地事实（entry/src/main/ets/pages/BookInfoEditPage.ets，354 行）

常量 :12-16：BOOK_TYPE_MENU_WIDTH = 220、FIELD_LABEL_SIZE = 13、FIELD_INPUT_SIZE = 15、FIELD_MIN_HEIGHT = 52、SUMMARY_MAX_LINES = 6。

骨架 :196-208：AppTopBar(title = '书籍信息编辑', collapsed = false, hasNavigation = true) + TopBarBackButton + TopBarButton(icon = 'profileSave', showDivider = false)（保存用 profileSave 图标，不是上游的 Icons.Default.Save）。:38 声明了 @StorageProp('appTopInset') 但正文没有用到（安全区交给 AppTopBar 组件）。

内容 :210-343：Scroll > Column(space SPACE_16) padding({ left: 16, right: 16, top: 12, bottom: 16 })。**无卡片分组**，字段平铺。

字段逐项：

1. 封面区 :212-225 —— Row(space 16)：BookCover(displayWidth 110, displayHeight 154)；右侧 Column(space 8) 三条 coverAction（组件 :172-181：Row height 34、justifyContent Center、backgroundColor themeColorSurfaceTertiary（pureBlack 时 '#161616'）、borderRadius 17、AppGlyph(glyphSize 15, tint themeColorTextSecondary) + Text(fontSize 13, margin left 6)）：
   - :221 coverAction('profileRefresh', '替换封面', ...) → onChooseCover
   - :222 coverAction('profileFolder', '选择文件夹', ...) → **也是 onChooseCover**（与「替换封面」同一个回调，没有独立的选择文件夹入口）
   - :223 coverAction('profileHistory', '还原封面', ...) → onRestoreCover
2. 书籍类型 :227-247 —— 自绘：fieldLabel('书籍类型') + Row(height FIELD_MIN_HEIGHT 52, padding left 14 right 12, backgroundColor inputSurface(), borderRadius RADIUS_SHEET) + bindPopup(bookTypePopup, { width: BOOK_TYPE_MENU_WIDTH })；选项 :104-110 bookTypeItems 为文本/音频/图片三类；:98-102 bookTypeLabel() 反查当前名。
3. 固定书籍类型 :249-257 —— UiSwitch(title '固定书籍类型', detail '开启后按上面的类型解析正文，不再自动识别')，外包 backgroundColor inputSurface() + borderRadius RADIUS_SHEET 的 Column。
4. 书名 :259-267 —— TextInput（placeholder '请输入书名'，fontSize 15，height 52，padding 14，borderRadius RADIUS_SHEET）。
5. 作者 :269-277 —— TextInput。
6. 分类 :279-287 —— TextInput。
7. 分组 :290-310 —— 点击弹 groupPopup 多选（:154-168），显示 join('、') 或 '本地未分组'。**上游编辑页没有这个字段**。
8. 自定义标签 :312-320 —— TextInput（placeholder '多个标签用逗号分隔'）。
9. 内容简介 :322-330 —— TextArea（constraintSize minHeight 120）。
10. 书籍备注 :332-340 —— TextArea（constraintSize minHeight 96）。

输入框视觉：inputSurface() :94-96 返回 pureBlack ? '#141414' : themeColorSurfaceSecondary；pageSurface() :88-91；fieldLabel() :184-187 fontSize 13 + themeColorTextTertiary + margin bottom 6；RADIUS_SHEET = 16（entry/src/main/ets/components/UiTokens.ets:66）。

### 差异

- 缺字段：上游有「封面链接」输入框（BookInfoEditScreen.kt:254-260），本地没有；上游有「书源分类」只读输入框（:262-269），本地没有；上游有「我的标签」KindEditor（:271-276、:408-549，可拖拽排序 + 增删改 + 重置），本地只有一个纯文本 TextInput（BookInfoEditPage.ets:312-320）。
- 多字段：本地多了「分组」多选 popup（:290-310），上游编辑页没有分组字段（全文无 group 字段绑定）。
- 知识卡：上游有 BookKnowledgeEditCard 四按钮（BookInfoEditScreen.kt:296-349：Icons.AutoMirrored.Outlined.FormatListBulleted / Icons.Default.Group / Icons.Default.Book / Icons.Default.Timeline），本地编辑页完全没有对应区块。
- 封面三按钮的图标与语义：上游 Icons.Default.ImageSearch（刷新封面，会走 SelectImageContract 相册选择，BookInfoEditScreen.kt:161-165）/ Icons.Default.FolderOpen（选择文件夹，:199-203）/ Icons.Default.Replay（封面重置，:204-208），且是 MediumOutlinedButton 带边框按钮；本地是三条自绘胶囊，图标为本地字库名 'profileRefresh' / 'profileFolder' / 'profileHistory'（BookInfoEditPage.ets:221-223），无边框、底色 themeColorSurfaceTertiary。语义上「选择文件夹」误绑到 onChooseCover（:222 与 :221 同一回调），上游 Icons.Default.FolderOpen 是独立的选择目录逻辑。
- 书籍类型控件：上游是 ExposedDropdownMenuBox + AppTextField 内嵌 trailingIcon（:351-406），视觉上是输入框样式；本地是自绘 Row + bindPopup（:227-247），高度写死 52、圆角 16。
- 输入框视觉：上游 M3 TextField 默认 shape（TextFieldDefaults.shape，4dp 小圆角）+ 内嵌 label + 默认有 indicator 下划线 + 底色 surfaceInput（AppTextField.kt:143-234）；本地 height 52 写死、圆角 RADIUS_SHEET = 16、label 外置在框上方（fieldLabel）、无下划线、底色 inputSurface()（pureBlack '#141414' / themeColorSurfaceSecondary）。
- 保存按钮：上游 Icons.Default.Save（BookInfoEditScreen.kt:100-114）；本地 icon = 'profileSave'（BookInfoEditPage.ets:205-207）。
- 固定书籍类型：上游 SwitchSettingItem（标准 M3 列表项，含 summary 第二行，:231-236）；本地 UiSwitch 包在一个带底色的 Column 里（:249-257），文案一致但容器不同。
- 滚动与键盘：上游 verticalScroll + imePadding（:116-134）；本地只有 Scroll，未做键盘避让。
- 简介/备注高度：上游无固定高度（AppTextField 自适应多行）；本地 TextArea 分别 minHeight 120 / 96，并定义了 SUMMARY_MAX_LINES = 6（:16）未用于约束。

---

## 附加确认 A：私密书解锁

### 结论
本地详情页 **完全没有**私密书解锁逻辑：BookInfoPage.ets 全文没有 isBookLocked、requiresPrivateUnlock、privateLocked、密码面板、脱敏占位条等任何标识；只有 :89 的 onSetPrivate 回调与 :418-422 的「标记为私密 / 取消私密标记」菜单项，即只能设置标记、不能拦截进入。

本地锁判定实际只发生在书架页：entry/src/main/ets/pages/BookshelfPage.ets:828-840 isBookLocked → requiresPrivateUnlock(this.bookKey(book), this.privateGroupIdOf(book))；:843-854 分组锁定；:2502 / :2590 / :2641 / :2662 把 locked 传给子组件；函数本体 entry/src/main/ets/data/PrivateAccessRepository.ets:336。

### 上游对应位置
- 组合流 app/src/main/java/io/legado/app/ui/book/info/BookInfoViewModel.kt:166-174，:170-174 privateLocked = privateSettings.verifyOnOpenBook && screen.privateLockedByEntry && !screen.privateAccess.isTargetGranted(screen.book?.bookUrl, group)
- 契约字段 app/src/main/java/io/legado/app/ui/book/info/BookInfoContract.kt:75 privateLockedByEntry、:77 privateLocked
- 顶栏 app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:883 if (state.privateLocked) return（锁定态顶栏只留返回）
- FAB :334-345，:336 if (!state.privateLocked) 才画 ExtendedFloatingActionButton
- 内容切换 :355-359 Crossfade(targetState = state.privateLocked, animationSpec = tween(320))
- 锁定页 :362-373 BookInfoLockedContent(book, hasLocalPassword = state.privateAccess.hasPassword, ...)，:371 sharedCoverKey = takeIf { state.privateLocked }
- 脱敏页 :665-734（PrivateLockedHint + R.string.private_verify_and_open / set_local_password）
- 占位条 :1278-1290 PrivateMaskLine，头部 :1343-1347 PrivateMaskLine(0.5f, 24.dp) 与 :1348-1353 PrivateMaskLine(0.34f, 20.dp)

### 差异
上游进入详情页就判定并整页脱敏（封面保留、书名/作者/简介用占位条遮挡、FAB 隐藏、可输密码解锁）；本地详情页对私密书没有任何拦截，直接展示全部信息。

---

## 附加确认 B：同名书红点 / 冲突提示

### 结论
本地详情页 **没有**同名书红点，也没有任何冲突态。entry/src/main/ets 下 grep hasShelfDuplicates / shelfDuplicates 无命中。同名书只在一处出现：entry/src/main/ets/pages/BookInfoPage.ets:270-273 sameNameCopies()（按 title 相等过滤），且只在删除面板的文字里被用到（:347-352），详情页正文没有徽标或红点。

### 上游对应位置
- app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:430 hasShelfDuplicates = state.shelfDuplicates.isNotEmpty()
- :1423 val conflictHighlight = !inBookshelf && hasShelfDuplicates
- :1445-1449 冲突态图标 Icons.Default.Shuffle；:1452-1461 containerColor = secondaryContainer / contentColor = onSecondaryContainer；:1424-1430 文案 R.string.bookshelf_conflict_hint（zh「疑似重复」，values-zh-rCN/strings.xml:3746）；:1431-1434 description = R.string.bookshelf_conflict_hint_desc（zh「疑似重复，点击加入书架」，:3747）

### 差异
上游不是红点，而是把第一张动作卡整体换成冲突态（Shuffle 图标 + secondaryContainer 底色 + 「疑似重复」文案）；本地连这个冲突态都没有，第一张卡恒为「已在书架 / 移出缺正文记录」。

---

## 附加确认 C：顶部安全区

### 本地事实
- 详情页 entry/src/main/ets/pages/BookInfoPage.ets:42 @StorageProp('appTopInset') appTopInset: number；:525-527 Blank().height(66 + this.appTopInset)；:684-712 顶栏是自绘 Row（未使用 AppTopBar 组件），:708-709 height(64 + this.appTopInset) 且 padding({ top: this.appTopInset })，:710-711 collapsedHeader 时底色 themeColorSurfacePrimary + animation 220ms EaseInOut。
- 编辑页 entry/src/main/ets/pages/BookInfoEditPage.ets:38 也声明了 appTopInset，但正文没有使用；:196-208 改用 AppTopBar 组件托管顶部（组件内部自己吃安全区）。

### 上游事实
- app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:330-346：AppScaffold(..., :346 alwaysDrawBehindBars = true)，顶栏由 M3 / miuix 的 TopAppBar 自行处理 windowInsets。
- :738-805 BookInfoTransparentTopAppBar：:751-752 isAtTop = scrollBehavior.collapsedFraction <= 0.001f，:753-756 resolvedColor = if (isAtTop) Color.Transparent else collapsedColor；:758-760 miuix 分支用 MiuixTopAppBar + responsiveHazeEffectFixedStyle（毛玻璃）。

### 差异
本地用自绘 Row + 手算 64 + appTopInset 并额外垫一个 Blank(66 + appTopInset)，安全区数值由 @StorageProp 全局下发；上游靠 alwaysDrawBehindBars = true 让内容画到状态栏后面、由 TopAppBar 的 inset 机制接管，并带折叠时的 haze 毛玻璃与滚动联动（collapsedFraction）。本地顶栏没有 haze 效果，只有 220ms 的底色切换。
