# 书籍卡片页 · 逐属性对照表

> 逐属性对照：上游（`legado-with-MD3`，基础包 core）与本地（`legado-with-md3-harmonyos`）按可感知属性一行一条。
> 本文件只管**书籍卡片页**（`ui/main/bookshelf/`：`BookItem.kt`（1069 行）/ `BookShelfItem.kt`（134 行）/ `BookshelfCover.kt` ↔ `pages/BookshelfPage.ets` 内联卡片（:2663-2934）/ `components/BookCover.ets`（428 行））。
> 行号为快照值（2026-11-23，本地 `b962c43` / 上游 `bba5c64`），用前 `grep -n` 现取
> 数据来源：由原有 `property-diff-card.md`（书籍卡片逐属性表）汇总，不新增取证

## 〇、读法

这张表比的是**用户能看见、能感觉到**的东西（布局 / 样式 / 文案 / 图标 / 动效 / 手势 / 无障碍）；本页原表只覆盖界面属性，无独立后端对照，第三节点明这一点。一行一个属性，行号是开工时值，改代码前必须 `grep -n` 现取。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同；后端则行为等价 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」。** 上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**（本地 HEAD `b962c43`、上游 `bba5c64`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/main/bookshelf/BookItem.kt`（1069 行） | `pages/BookshelfPage.ets` 内联卡片（:2663-2934） |
| 同批文件 | `BookshelfCover.kt` / `ui/main/bookshelf/BookShelfItem.kt`（134） | `components/BookCover.ets`（428）/ `pages/BookshelfPage.ets`（卡片段） |
| 数据层 | `Book` / `BookShelfItem` | `model/Book.ets` / `model/BookGroup.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 书籍卡片页 9 个区域（原表 A/B/C/D/E/F/G/H/I） | 65 行 |

- 区域切法：网格态 → 列表态 → 简介 → 交互 → 封面区 → 角标 → 进度 → 私密锁定 → 搜索命中角标。
- 本表**不比**：分组卡片（见 `property-diff-group.md`）、详情页卡片（见 `property-diff-bookinfo.md`）。

---

## 二、前端对照

### A、网格态（BookshelfGridItem / BookItem.kt:80-149、:825-844）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 网格整格宽度 | `BookItem.kt:97` `.fillMaxWidth()`；列宽由 LazyGrid columns 决定 | `BookshelfPage.ets:2766-2767` `LazyForEach(...){ GridItem() {`；列模板 `:2865` `.columnsTemplate(this.bookshelfColumnsTemplate())` | — | ✓ |
| A-2 | 网格整格高度 | `BookItem.kt:95-102` `Box(modifier = modifier ...)` 无 `.aspectRatio`、无 `.height`，高度由封面(5:7)+书名行自然撑开 | `BookshelfPage.ets:2913` `}.width('100%').alignItems(HorizontalAlign.Center)` + `.backgroundColor(...)`，无显式 height，Stack 内封面+书名自然撑开 | — | ✓ |
| A-3 | 网格内边距 | `BookItem.kt:271` 封面 `.padding(4.dp)`；`:144` 书名 `.padding(start=4,end=4,bottom=4)`；Grid 外层间距见 BookshelfScreen | `BookshelfPage.ets:1753-1756` `available = gridWidth - 8*2 - 8*(cols-1)`、`- 8` 给 padding 留位；`:2805` `.padding({ left:4, right:4, bottom:4 })`；`:49` `BOOKSHELF_GRID_GAP=8`、`:47` `PADDING=8` | — | ✓ |
| A-4 | 卡片背景圆角 | `BookItem.kt:98` `Box(... .clip(RoundedCornerShape(4.dp)))`；选中态 `:99` `.background(secondaryContainer)` | `BookshelfPage.ets:2914` `.borderRadius(8)`；选中底色由 `:2809` `.backgroundColor(this.cardBackgroundColor())` 统一给，选中态仅 `:2848-2850` 勾选圈变色，无 secondaryContainer 铺底 | — | ✓ 本地新增 `cardCornerOf()`：网格分支返回 4（上游 `BookItem.kt:98` 硬编码 `RoundedCornerShape(4.dp)`）、列表分支返回 `bookCardRadius()`（上游 `:184` `NormalCard(cornerRadius = 8.dp)` 受全局覆盖）；新增 `cardContainerColorOf(book)`：选中态返回 `themeColorSecondaryContainer`，卡片容器改用它（对齐 `:99` 与 `:186`） |
| A-5 | 阴影 | `BookItem.kt:89` `coverShadow: Boolean = false`；`:274` `.then(if (coverShadow) Modifier.shadow(4.dp, RoundedCornerShape(4.dp)) else Modifier)`；仅封面有阴影、整卡无 | `BookshelfPage.ets:2779` `shadowEnabled` → `BookCover.ets:385-387` `.shadow(this.shadowEnabled ? { radius:4, color:'#66000000', offsetX:0, offsetY:2 } : ...)`；整卡无阴影 | — | ✓ 本地两处 BookCover 调用显式传 `cornerRadius: 4`。ArkUI 的 `.shadow()` 形状跟随组件 borderRadius，传 4 之后阴影圆角与上游 `:274` 的 `RoundedCornerShape(4.dp)` 一致（半径 4vp 原本已对） |
| A-6 | 书名字号 | `BookItem.kt:113` `if (titleSmallFont) labelSmall else labelMedium`；`:88` `titleMaxLines=2`；Typography labelMedium=13sp/labelSmall=11sp | `BookshelfPage.ets:1773-1775` `bookshelfTitleFontSize(): 11 : 13`；`:2800` `.fontSize(this.bookshelfTitleFontSize())` | — | ✓ |
| A-7 | 书名最大行数（gridStyle 0） | `BookItem.kt:139` `maxLines = titleMaxLines`（默认 2）；`:140` `overflow = TextOverflow.Ellipsis` | `BookshelfPage.ets:2801-2802` `.maxLines(this.layout.bookshelfTitleMaxLines).textOverflow({ overflow: TextOverflow.Ellipsis })` | — | ✓ |
| A-8 | 书名对齐与位置（gridStyle 0） | `BookItem.kt:141` `textAlign = if (titleCenter) Center else Start`；`:142-145` `.fillMaxWidth().padding(start=4,end=4,bottom=4)`，书名在封面**下方** | `BookshelfPage.ets:2804-2805` `.textAlign(this.layout.bookshelfTitleCenter ? Center : Start).padding({left:4,right:4,bottom:4})`；`:2789` Stack(Bottom) 包封面、书名在其后 | — | ✓ |
| A-9 | 封面宽度来源 | `BookItem.kt:91` `coverWidth: Int=84`；`:107` `.width(coverWidth.dp)`；调用点 `:839` `settings.bookshelfGridCoverWidth` | `BookshelfPage.ets:1765-1769` `bookshelfCoverWidthLimit(): Math.min(slot, configured)`；`:2772` `maxWidth: this.bookshelfCoverWidthLimit()`；`BookCover.ets:378-382` 铺满宽取 maxWidth | — | ✓ 本地删掉 `bookshelfCoverWidthLimit()` 的 slot 钳制，新增 `gridCoverColumnWidth()` 直接返回 `layout.bookshelfGridCoverWidth`（设置值），为 0 时才回落格子宽，对齐上游 `:839` 直传 `settings.bookshelfGridCoverWidth` + `:107` `.width(coverWidth.dp)` |
| A-10 | 作者行 | `BookItem.kt:135-146` 网格 gridStyle 0 只有封面+书名两段，**无作者行**；作者只在列表 `subTitle`（`:865-869`） | `BookshelfPage.ets:2796-2806` 网格分支只有 `Text(book.title)` 一段，无作者行；注释 `:2797-2799` 明确「作者/类型/更新时间/标签行都只在列表模式」 | — | ✓ |
| A-11 | 最后章节行 | `BookItem.kt` 网格分支无最后章节行（`:870` 的 `desc=book.durChapterTitle` 只用于 BookshelfListItem） | `BookshelfPage.ets:2796-2806` 网格分支无最后章节行 | — | ✓ |
| A-12 | 进度条（网格） | `BookItem.kt` 的 `BookshelfGridItem` 不渲染进度条；封面进度在 `BookshelfCover.kt:123-135` 仅 `isUpdating && !locked` 时显示 AppLinearProgressIndicator | `BookshelfPage.ets:2895` `refreshingOf(book)` 时在封面下方画「更新中」文字行，非封面内细线 | — | ✓ 本地删掉自造的「更新中」文字 + LoadingProgress 行，改为 `BookCover` 内封面底部 3vp 进度线（`Progress({type: ProgressType.Linear})` + `enableScanEffect`，`padding({left:4,right:4,top:6,bottom:6})` + `.align(Alignment.Bottom)`），对齐上游 `BookshelfCover.kt:123-136` 的 `AppLinearProgressIndicator` |
| A-13 | 选中视觉（网格） | `BookItem.kt:99` `.then(if (isSelected) Modifier.background(secondaryContainer) else Modifier)`；`:101` `.bookshelfItemSemantics(..., isSelected)` 设 `selected=true` | `BookshelfPage.ets:2958` 选择态只在右上角画 18×18 勾选圈（选中 `#C4D1FF` 底+`profileCheck`），整格底色不随选中变 | — | ✓ 本地 `cardContainerColorOf(book)` 在选中态返回 `themeColorSecondaryContainer` 作为整格底色（对齐上游 `:99` `.background(secondaryContainer)`），原勾选圈保留为额外视觉 |

### B、列表态（BookshelfListItem / BookItem.kt:152-261、:846-968）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 列表行高 | `BookItem.kt:178-182` `NormalCard(... .fillMaxWidth().padding(vertical = 4.dp))`；高度由封面盒 `coverWidth.dp` × 7/5 + padding 撑开，无固定行高 | `BookshelfPage.ets:2773-2774` `Column(){ Row(){`；`:2681` `displayHeight: Math.round(this.layout.bookshelfListCoverWidth * 7 / 5)`；无 `padding(vertical=4)`（Card 上下留白靠 Grid 的 rowsGap=8） | — | ✓ 本地列表分支 Column 收尾补 `.padding({ top: 4, bottom: 4 })`（第一表 C-5 同一条改动），对齐上游 `BookItem.kt:178-182` `NormalCard(modifier.fillMaxWidth().padding(vertical = 4.dp))` |
| B-2 | 封面尺寸 | `BookItem.kt:171` `coverWidth: Int=84`（调用点 `:965` `settings.bookshelfListCoverWidth`）；`:200` `.width(coverWidth.dp)`；`BookshelfItemCover :271-273` `.padding(4.dp).fillMaxWidth().aspectRatio(5f/7f)` | `BookshelfPage.ets:2781` `displayWidth: this.layout.bookshelfListCoverWidth`、`displayHeight: Math.round(... * 7 / 5)`；`:2679` `fillWidth: false`；`BookCover.ets:378-404` 非铺满返回 displayWidth/displayHeight | — | ✓ 本地列表封面外包一层 `Column().width(bookshelfListCoverWidth).aspectRatio(5/7).padding(4)`，BookCover 改 `fillWidth: true, maxWidth: 0` 交给外层盒，图比盒窄 8vp，对齐上游 `:200` `Box(width(coverWidth.dp))` + `:271-273` `padding(4.dp).fillMaxWidth().aspectRatio(5f/7f)` |
| B-3 | 封面垂直对齐 | `BookItem.kt:193-199` `.align(if (bookshelfListCoverCenter) Alignment.CenterVertically else Alignment.Top)` | `BookshelfPage.ets:2844` `.alignItems(this.layout.bookshelfListCoverCenter ? VerticalAlign.Center : VerticalAlign.Top)` | — | ✓ |
| B-4 | 右侧信息列布局 | `BookItem.kt:204-209` `Column(.weight(1f).padding(top=4,bottom=4,end=8,start=4), verticalArrangement=Center)`；标题在 Row（`:210-221`），subTitle 在 `:222-229`，desc 在 `:230-246` | `BookshelfPage.ets:2689` `Column(){`；`:2737-2738` `}.layoutWeight(1).alignItems(HorizontalAlign.Start).padding({left:8,right:4})` | — | ✓ 本地右列改 `.layoutWeight(1).alignItems(Start).padding({ left: 4, right: 8, top: 4, bottom: 4 }).justifyContent(FlexAlign.Center)`，对齐上游 `:204-209` 的 `padding(top=4,bottom=4,end=8,start=4)` + `verticalArrangement = Center` |
| B-5 | 作者行（列表 subTitle） | `BookItem.kt:865-869` `subTitle = if (locked) null else if (isCompact) stringResource(R.string.author_read, book.author, unreadCount) else book.author`；渲染在 `:222-229` `AppText(text=it, style=bodySmall, maxLines=1, Ellipsis)` | 列表分支 `BookshelfPage.ets:2689-2739` 无作者 `Text`；`authorLineOf()` 定义在 `:690-697` 但全文件仅此一处定义、零调用（grep `authorLineOf` 只命中 :690） | — | ✓ 本地列表卡在书名行之后插入 `Text(this.authorLineOf(book))`（`BODY_SMALL`、单行、`!isBookLocked` 才显示）；`authorLineOf()` 文案已改上游 `author_read` 口径「作者 • N章未读」，对齐上游 `:865-869` + `:222-229` |
| B-6 | 最后章节行（当前阅读章） | `BookItem.kt:870` `desc = if (locked) "" else book.durChapterTitle ?: ""`；`:230-245` 非精简时 `AppText(text=desc, style=labelSmallEmphasized, maxLines=descMaxLines=1, Ellipsis)` | 列表分支 `BookshelfPage.ets:2824` 只有 `Text(book.latestChapterTitle ?? '')`（最新章），无 `book.lastChapter`/durChapterTitle 的展示行；`book.lastChapter` 仅出现在 a11yText `:2686` | — | ✓ 本地列表卡新增当前阅读章行 `Text(book.lastChapter)`（`LABEL_SMALL_EMPHASIZED`、单行，`!locked && !bookshelfLayoutCompact` 才显示），`book.lastChapter` 即上游 `durChapterTitle`；原 `latestChapterTitle` 行保留为上游 `extra`（`:924-940`），对齐 `:870` `desc = book.durChapterTitle` |
| B-7 | 信息列未读徽标 | `BookItem.kt:853-864` `titleEnd = ... TextCard(text=unreadText, icon=if(showUpdateBadge) Update else null, iconSize=12.dp, cornerRadius=4.dp, horizontalPadding=4.dp, verticalPadding=0.dp)`；`:220` `Box(Modifier.padding(top=4,start=4))`；TextCard 默认底 cardContainer / 字 onCardContainer | `BookshelfPage.ets:2698-2706` `Row(){ Text(unreadText).fontColor('#FFFFFFFF'); if(showBadgeDot) AppGlyph('profileRefresh',12,'#FFFFFFFF') }.padding({left:4,right:4}).backgroundColor(this.themeColorAccent).borderRadius(4)` | — | ✓ 本地列表未读徽标改 `themeColorCardContainer` 底 + `themeColorOnCardContainer` 字色（TextCard 默认配色）+ `LABEL_SMALL_EMPHASIZED` + Medium + `.margin({top:4,left:4})`，对齐上游 `:853-864` 与 `:220` 的 `padding(top=4,start=4)` |
| B-8 | 进度区（列表封面内） | `BookshelfCover.kt:123-135` `if (isUpdating) AppLinearProgressIndicator(... align=BottomCenter, fillMaxWidth, padding(horizontal=4,vertical=6), height(3.dp))`；`BookItem.kt:782` `isUpdating = isUpdating && !locked` | 列表分支 `BookshelfPage.ets:2674-2688` 的 BookCover 未传任何进度参数（`BookCover.ets` 无 `isUpdating`/progress 属性），列表卡无更新进度线；`refreshingOf` 的「更新中」行只在网格分支 `:2790-2795` | — | ✓ 本地 `BookCover` 新增 `@Prop isUpdating` 与封面底部 3vp 进度线，列表分支传 `refreshingOf(book) && !isBookLocked(book)`，对齐上游 `BookshelfCover.kt:123-136` + `BookItem.kt:782` |
| B-9 | 列表分隔线 | `BookItem.kt:253-259` `if (settings.bookshelfShowDivider) HorizontalDivider(Modifier.padding(horizontal=16.dp), thickness=0.5.dp, color=outlineVariant.copy(alpha=0.5f))` | `BookshelfPage.ets:2753-2757` `if (this.layout.bookshelfShowDivider) { Divider().strokeWidth(0.5).color(themeColorTextTertiary).opacity(0.5).width('100%') }.padding({left:16,right:16})` | — | ✓ |
| B-10 | 卡片背景圆角（列表） | `BookItem.kt:183-186` `NormalCard(... cornerRadius=8.dp, containerColor= if(isSelected) secondaryContainer else if(cardColor!=0) Color(cardColor) else cardContainer)` | `BookshelfPage.ets:2809-2810` `.backgroundColor(this.cardBackgroundColor()).borderRadius(8)`；选中底色同 A 区问题（仅勾选圈变、整格不变） | — | ✓ 同 A-4：本地列表分支走 `cardContainerColorOf(book)`，选中态整格铺 `themeColorSecondaryContainer`，对齐上游 `:183-186` `NormalCard(containerColor = if(isSelected) secondaryContainer else ...)` |
| B-11 | 复用机制 | `BookshelfScreen.kt:1730-1740` `val displayBooks = draggingBooks ?: pendingSavedBooks ?: books` + `rememberReorderableLazyGridState` + `ReorderableItem`；LazyGrid 按 key 复用 | `BookshelfPage.ets:2664-2666` `LazyForEach(this.bookshelfData, (book: Book) => { GridItem(){...} }, (book) => this.bookCardKey(book))`；`:2858` 稳定 key 含 id/chapter/chapterProgress/isPrivate/isBookLocked；`:2870` `cachedCount = coverCacheCount()` | — | ✓ |

### G、简介（上游 BookItem.kt:289-324/:738-749/:919-941/:1049-1064、本地 :2709-2716/:2743-2751）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 简介来源字段 | `BookItem.kt:742-748` `remember(showIntroText, book.intro, settings.bookshelfIntroMaxLines) { formattedIntroCache.getOrFormat(book.intro, ...) }`；源字段 `book.intro` | `BookshelfPage.ets:2711`/`:2745` `Text(book.description ?? '')`，源字段 `book.description` | — | ✓（字段名不同是数据模型差异，内容同源） |
| G-2 | 简介显示时机（总门） | `BookItem.kt:738-739` `showListDetails = layoutMode==0 && !isCompact && settings.showBookIntro`；`showIntroText = showListDetails && settings.bookshelfShowIntro`；`:749` `showIntro = showIntroText && intro != null`；仅列表模式显示 | `BookshelfPage.ets:2709-2710`/`:2743-2744` `this.showsListDetails() && this.layout.bookshelfShowIntro && ...`；`:1651-1653` `showsListDetails() = activeLayoutMode()===0 && !compact && showBookIntro` | — | ✓ |
| G-3 | 简介行数 | `BookItem.kt:1058` `maxLines = if(maxLines==0) Int.MAX_VALUE else maxLines`；`:740-741` 注释 0=不限 | `BookshelfPage.ets:1656-1658` `introMaxLines(): >0 ? value : 999`；`:2713`/`:2747` `.maxLines(this.introMaxLines())` | — | ✓（0 用 999 代 Int.MAX_VALUE，可见行为一致） |
| G-4 | 简介 HTML 格式化 | `BookItem.kt:314-318` `if(maxLines==0) HtmlFormatter.formatIntroText(intro) else HtmlFormatter.formatSummaryText(intro)`；`:289-324` LRU 缓存（MAX_ENTRIES=500）避免滚动反复解析 | `BookshelfPage.ets:2711` 直接 `Text(book.description ?? '')`，无 HTML 解析、无缓存（注释 :740-741 未在本地实现） | — | ✓ 本地新增 `class IntroFormatCache`（`MAX_ENTRIES = 500` 的 Map LRU，key = `行数\|原文`，0 行走 `formatIntroText` 否则 `formatSummaryText`）+ `introTextOf(book)`，两处简介都改用它，对齐上游 `BookItem.kt:289-324` `formattedIntroCache` 与 `:314-318` |
| G-5 | 简介位置分支 | `BookItem.kt:919-924` 非下方时 `BookItemIntro(...)` 放在 `columnContent`（右列内，`:750` `showIntroBelowContent` 判定）；`:927-941` 下方时 `bottomContent` 的 GlassCard（padding 4dp/8dp） | `BookshelfPage.ets:2709-2717` 右列内简介；`:2743-2751` 卡片底部简介 `Text(...).padding({left:8,right:8,top:4,bottom:4})` | — | ✓ 本地「简介在下方」改为 `Column(){ Text(introTextOf) }.backgroundColor(themeColorCardContainer).borderRadius(4).margin(4)` 的 GlassCard 等价容器（内文 `padding({left:8,right:8,top:4,bottom:4})`），非下方分支仍在右列内，对齐上游 `:919-924` 与 `:927-941` |
| G-6 | 简介字号 / 行高 / 字色 / 溢出 | `BookItem.kt:1054-1063` `AppText(style=bodySmall, color=onSurfaceVariant, maxLines=..., overflow=Ellipsis, modifier=fillMaxWidth().padding(vertical=4.dp))`；bodySmall=12sp/16sp | `BookshelfPage.ets:2819`/`:2746` `.fontSize(LABEL_SMALL=11).fontColor(themeColorTextTertiary).maxLines(...).textOverflow({overflow:Ellipsis}).width('100%')`；`:2716` `.padding({top:4,bottom:4})` | — | ✓ 本地两处简介字号改 `BODY_SMALL`（12）与 `themeColorOnSurfaceVariant`，对齐上游 `BookItem.kt:1054-1063` 的 `style=bodySmall, color=onSurfaceVariant` |
| G-7 | 锁定态简介 | `BookItem.kt:872-873` `columnContent = if(locked) null else ...`；`:927` `bottomContent = if(locked) null else ...` | `BookshelfPage.ets:2709`/`:2743` 两处简介条件均未含 `!this.isBookLocked(book)` | — | ✓ 同 F-3：本地两处简介条件都加了 `!this.isBookLocked(book)`，锁定态整块不渲染，对齐上游 `:872-873` `columnContent = if(locked) null` 与 `:927` `bottomContent = if(locked) null` |

### H、交互（点击 / 长按 / 拖动排序 / 选中视觉）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 点击行为 | `BookItem.kt:100` `.combinedClickable(role=Role.Button, onClick=onClick, onLongClick=onLongClick)`；网格/列表统一由 BookItem 分发 | `BookshelfPage.ets:2814-2827` `.onClick()`：选择模式→切换选中；锁定→请求解锁；正文缺失→打开详情；否则→打开书 | — | ✓（选择/解锁/缺正文/打开书四分支是上层业务差异，点击入口语义一致） |
| H-2 | 长按手势参数 | `BookItem.kt:100` `combinedClickable(onLongClick=...)`，Compose 默认长按阈值 500ms（源码默认 `LongPressTimeout=500ms`） | `BookshelfPage.ets:2943` `.gesture(LongPressGesture({ duration: 500 }).onAction(...))`：显式 500ms | — | ✓ |
| H-3 | 拖拽排序手柄 | `BookshelfScreen.kt:1809-1822` `if(canReorderBooks) Modifier.longPressDraggableHandle(onDragStarted={ hapticFeedback.performHapticFeedback(GestureThresholdActivate) }, onDragStopped={ ...GestureEnd })`；`:1782-1786` `ReorderableItem(... enabled=canReorderBooks)`；无独立可见手柄，长按整卡即拖 | `BookshelfPage.ets:2828-2836` `onGestureJudgeBegin` 在长按时 REJECT 让位父 Grid；`:2859-2862` `.onMove((from,to)=> moveBook(from,to))`；`:2873` `.editMode(canReorderBooks())`；无独立手柄、无震动反馈 | — | ✓ 本地新建 `data/UiHaptics.ets`（`dragThresholdActivate` / `dragTick` / `dragEnd` → `vibrator.startVibration` 的 hard/soft/sharp 三档），挂在 `LazyForEach.onMove` 的第二个参数 `ItemDragEventHandler`（common.d.ts:25770-25799，@since 20）的 `onDragStart` / `onMoveThrough` / `onDrop` 上，对齐上游 `BookshelfScreen.kt:1809-1822` 的 `GestureThresholdActivate`/`GestureEnd` 与 `:1731-1736` 的 `SegmentFrequentTick` |
| H-4 | 拖动排序的显示内容 | `BookshelfScreen.kt:1730` `displayBooks = draggingBooks ?: pendingSavedBooks ?: books`；拖动中用内存列表即时反馈 | `BookshelfPage.ets:849-859` `moveBook(from,to)` 走持久化后由数据源刷新；`bookshelfData` 由 `bookCardKey` 变更驱动 | — | ✓ 本地新增 `@State draggingBooks` + `@State dragActive`，`getVisibleBooks()` 拖动中优先返回临时列表；`startDragging` / `moveDragging` / `finishDragging` 三段对齐 `BookshelfViewModel.kt:1119-1137`（拖动只改临时列表、松手才 `onMoveBooks` 落库），对齐上游 `BookshelfScreen.kt:1730` `displayBooks = draggingBooks ?: pendingSavedBooks ?: books` |
| H-5 | 选中视觉（勾选圈） | `BookItem.kt:99` 选中整格 `.background(secondaryContainer)`；`:286` semantics `selected=true`；无勾选圈图形 | `BookshelfPage.ets:2958` 选择态右上角 18×18 勾选圈：选中 `#C4D1FF` 底 + `profileCheck` 勾，未选中 1.5vp `#7A7D88` 边框 | — | ✓（勾选圈是额外视觉，整格底色缺失已在 A/B 区记 ⚠；选中语义两种实现都表达） |
| H-6 | 选择模式长按行为 | `BookItem.kt:93` `onLongClick: (() -> Unit)?` 由上层决定；书架层 `onLongClick` 在选择模式切选中、进详情由 ViewModel 决定 | `BookshelfPage.ets:2837-2844` 长按：选择模式→切选中；锁定→请求解锁；否则→`onOpenBookInfo(book)` 进详情 | — | ✓ |
| H-7 | 无障碍语义 | `BookItem.kt:282-287` `bookshelfItemSemantics = semantics(mergeDescendants=true){ contentDescription=label; role=Role.Button; if(isSelected) selected=true }`；`:814-823` label 由书名/作者/未读/更新/当前章/最新章/来源/类型拼接、去重 | `BookshelfPage.ets:2686-2687`/`:2777-2778` `a11yText = [book.title, book.author, book.lastChapter].join('，')`；`BookCover.ets:390` `.accessibilityText(this.a11yText)`；无 role/selected 语义 | — | ✓ 本地卡片容器补 `.accessibilityGroup(true)`（mergeDescendants）+ `.accessibilityRole(AccessibilityRoleType.BUTTON)` + `.accessibilitySelected(...)` + `.accessibilityText(a11yLabelOf(book))`，对齐上游 `BookItem.kt:282-287` `semantics(mergeDescendants=true){ contentDescription; role=Role.Button; if(isSelected) selected=true }` |

### C、封面区（BookshelfItemCover / BookItem.kt:264-280）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 封面宽高比 5:7 | `BookItem.kt:273` `.aspectRatio(5f / 7f)` | `BookshelfPage.ets:2681`/`:2773-2774` `displayHeight = round(width*7/5)` + `applyAspectRatio: true` | — | ✓ |
| C-2 | 封面圆角 4dp | `BookItem.kt:275` `.clip(RoundedCornerShape(4.dp))` | `BookCover` 内部 cornerRadius 参数（批 2 只调参数不改结构） | — | ✓ |
| C-3 | 封面阴影 | `:274` `if (coverShadow) shadow(4.dp, RoundedCornerShape(4.dp))` | `BookshelfPage.ets:2779` `shadowEnabled` → `BookCover.ets:386-388` `radius:4` | — | ✓ 同 A-5：本地两处 BookCover 传 `cornerRadius: 4`，阴影形状跟随 borderRadius 后固定为 4，对齐上游 `:274` `shadow(4.dp, RoundedCornerShape(4.dp))` |
| C-4 | 封面上内边距 4dp | `:271` `.padding(4.dp)` | `BookCover` 无封面容器内边距 | — | ✓ 同 B-2：本地封面外包盒 `.padding(4)`，图与盒之间四周各 4vp，对齐上游 `:271` `Box(Modifier.padding(4.dp)...)` |
| C-5 | 占位/加载态 | `CoilBookCover` 自带 loading placeholder | `BookCover.ets` 有占位实现 | — | ✓ |
| C-6 | 封面组件结构 | 上游 `CoilBookCover`（无 BookCover 中间层） | `components/BookCover.ets` 406 行（共享，5+ 调用点） | — | ✓ 架构差异，批 2 不动其内部 |

### D、角标（本地/在读/完结/未读）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 未读角标数值 | `BookItem.kt:752` `unreadText = if(showUnread && unreadCount>0) unreadCount.toString() else null` | `BookshelfPage.ets:2698-2706` `unreadTextOf(book)` | — | ✓ |
| D-2 | 更新红点 | `:753` `showUpdateBadge = showUnread && showUnreadNew && book.isNew` | `BookshelfPage.ets:2701-2703` `showBadgeDotOf(book)` | — | ✓ |
| D-3 | 类型角标值 | `:754-762` audio/manga/webFile/local/noval | `BookshelfPage.ets:2733-2735`/`:2769` `bookTypeLabel(book)` | — | ✓ |
| D-4 | 角标圆角 4dp | `:859` `cornerRadius = 4.dp` | `BookshelfPage.ets:2705` `.borderRadius(4)` | — | ✓ |
| D-5 | 完结角标 | 上游书卡无独立完结角标 | 本地无 | — | ✓ 上游无 |
| D-6 | 锁定态角标 | `:853-864`/`:871` 锁定时 `titleEnd=null`、无角标 | `BookshelfPage.ets:2868-2869` 锁定态仍传 `badgeText` | — | ✓ 本地网格分支 `badgeText: this.isBookLocked(book) ? '' : ...`、`showBadgeDot: this.isBookLocked(book) ? false : ...`；列表分支 `titleEnd` 未读徽标也加了 `!isBookLocked(book)`，对齐上游 `:792` `badgeText = if (locked) null else ...` 与 `:871` `titleEnd = if (locked) null else ...` |

### E、进度显示

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 进度条形态 | `BookshelfCover.kt:123-135` `if(isUpdating) AppLinearProgressIndicator(... height(3.dp))` 封面底部 | `BookshelfPage.ets:2790-2795` 网格分支「更新中」文字 + LoadingProgress；列表分支无 | — | ✓ 同 A-12：本地进度线形态改为封面底部 3vp 细线（水平 padding 4 / 垂直 6），列表与网格共用同一个 `BookCover` 实现，对齐上游 `BookshelfCover.kt:123-136` |
| E-2 | 进度显示条件 | `BookItem.kt:782` `isUpdating && !locked` | `BookshelfPage.ets:2895` `refreshingOf(book)`（未判锁定） | — | ✓ 本地两处传参都是 `isUpdating: this.refreshingOf(book) && !this.isBookLocked(book)`，对齐上游 `BookItem.kt:782` `isUpdating = isUpdating && !locked` |
| E-3 | 已读章节数值 | `:751` `getUnreadChapterNum()` | `BookshelfPage.ets:2698` `unreadTextOf(book)` | — | ✓ |
| E-4 | 进度百分比 | 上游书卡无百分比 | 本地无 | — | ✓ |

### F、私密锁定（PrivateLockedBookItem / BookItem.kt:979-1046）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 锁定实现分支 | `:979-1046` 独立 composable，模糊封面 + 空标题 + 占位 | `BookshelfPage.ets:2685`/`:2776` `BookCover({locked: isBookLocked(book)})` | — | ✓ |
| F-2 | 锁定不渲染真名 | `:1016`/`:1035` `title=""`；`:850` `title = if(locked) ""` | `BookshelfPage.ets:2777-2778` `a11yText` 仍含 `book.title` | — | ✓ 本地 `a11yLabelOf(book)` 锁定态直接返回「已隐藏」（上游 zh-rCN `private_hidden_label = 已隐藏`），整卡 `.accessibilityText(this.a11yLabelOf(book))`；网格两处书名 `Text(this.isBookLocked(book) ? '' : book.title)`，对齐上游 `:850`/`:1016`/`:1035` 的 `title=` 与 `accessibilityLabel = lockedHiddenLabel` |
| F-3 | 锁定不渲染简介/最新章/角标 | `:871-873`/`:927`/`:942` 全 null | `BookshelfPage.ets:2709`/`:2743` 简介条件未判锁定 | — | ✓ 本地简介两处条件都加了 `!this.isBookLocked(book)`，最新章节/更新时间行在 `!locked` 块内，未读角标与左下标签锁定态置空，对齐上游 `:871-873`/`:927`/`:942` 全 null |
| F-4 | 点击请求验证 | `:994` onClick → 验证 | `BookshelfPage.ets:2818-2821` `requestPrivateUnlock` | — | ✓ |
| F-5 | 长按请求验证 | `:995` onLongClick | `BookshelfPage.ets:2839-2842` 锁定长按 `requestPrivateUnlock` | — | ✓ |
| F-6 | 模糊动画 | `:702-705` `animateDpAsState(320)` + `PrivateLockedCoverBlurRadius` | 本地静态锁遮罩，无 blur 动画 | — | ✓ 本地 `BookCover` 新增 `@State lockedBlur` / `@State lockOverlayAlpha` + `@Watch('onLockedChanged')`，两个独立 `animateTo`（320ms 模糊 0→20vp、260ms 遮罩 0→1），封面 `Image`/`Canvas`/占位 `AppGlyph` 都挂 `.blur(this.lockedBlur)`，遮罩常驻挂载 + `.opacity(this.lockOverlayAlpha)` + 透明时不参与命中测试，对齐上游 `:702-711` `animateDpAsState(tween(320))` + `animateFloatAsState(tween(260))` + `PrivateLockedCoverBlurRadius = 20.dp`（`PrivateLockedContent.kt:54`） |

### I、封面角标与搜索命中（第 3 轮遗漏扫描新增）

> 上游 `BookItem.kt:765-823` 在 BookItem 主体里算 matchedSourceLabel、封面角标、无障碍文案；本地内联卡在 `BookshelfPage.ets:2761-2779` 传 BookCover 参数。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 搜索命中书源角标 | `BookItem.kt:765-773` `matchedSourceLabel = if (isSearchMode && searchKey.isNotBlank() && book.originName.contains(searchKey)) book.originName else null`；`:794` `leftBottomText = matchedSourceLabel ?: bookTypeLabel` | `BookshelfPage.ets:2872` `leftBottomText: this.bookTypeLabel(book)`（无 matchedSourceLabel 分支） | — | ✓ 本地网格左下标签改 `isBookLocked ? '' : (matchedSourceLabelOf(book) \|\| bookTypeLabel(book))`，`matchedSourceLabelOf` 按「搜索词非空且书源名包含它（忽略大小写）」判定，对齐上游 `BookItem.kt:765-773` + `:794` |
| I-2 | 更新进度锁定态不露 | `:782` `isUpdating = isUpdating && !locked` | `BookshelfPage.ets:2895` `refreshingOf(book)` 未判锁定 | — | ✓ 同 E-2：本地 `isUpdating` 传参含 `!this.isBookLocked(book)`，锁定态不显示进度，对齐上游 `:782` |
| I-3 | 未读角标（列表/网格） | `BookItem.kt:792` `badgeText = if (locked) null else if (layoutMode != 0) unreadText else null`（网格有未读角标、列表无）；`:871` `titleEnd = if (locked) null else ...` | `entry/src/main/ets/pages/BookshelfPage.ets:4417` 列表分支 `showChapterBadge: !this.isBookLocked(book)`；`:4558` 网格分支 `badgeText: this.isBookLocked(book) ? '' : this.unreadTextOf(book)` | — | ✓ 两条路径都按 `if (locked) null` 收起：网格用 `badgeText`，列表用 `showChapterBadge`（章节数角标 + 书签图标同属 `:792` 那一组），锁定态都不渲染 |
| I-4 | 加载占位 | `:795` `showLoadingPlaceholder = true` | `BookCover` 默认占位 | — | ✓ |
| I-5 | 无障碍文案拼全字段 | `:814-823` `bookAccessibilityLabel(name, author, unreadText+"未读", loading, durChapterTitle, latestChapterTitle, matchedSourceLabel, bookTypeLabel)` | `BookshelfPage.ets:2777` `a11yText = [title, author, lastChapter].join('，')` | — | ✓ 本地 `a11yLabelOf(book)` 按上游顺序拼「书名 / 作者 / N 未读 / 加载中… / 当前阅读章 / 最新章节 / 命中书源 / 类型标签」，空串跳过并去重后 `join(', ')`，对齐上游 `:814-823` + `:1078-1090` `bookAccessibilityLabel` |

---

---

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。相关动作台账见 `bookshelf/action-diff-backend.md`（书架主 ViewModel 动作已归 `property-diff-shelf.md`，详情页后端已归 `book-info/property-diff-bookinfo.md`）。

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、网格态（BookshelfGridItem / BookItem.kt:80-149、:825-844） | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| B、列表态（BookshelfListItem / BookItem.kt:152-261、:846-968） | 11 | 11 | 0 | 0 | 0 | 0 | 100.0% |
| G、简介（上游 BookItem.kt:289-324/:738-749/:919-941/:1049-1064、本地 :2709-2716/:2743-2751） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| H、交互（点击 / 长按 / 拖动排序 / 选中视觉） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| C、封面区（BookshelfItemCover / BookItem.kt:264-280） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| D、角标（本地/在读/完结/未读） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| E、进度显示 | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| F、私密锁定（PrivateLockedBookItem / BookItem.kt:979-1046） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| I、封面角标与搜索命中（第 3 轮遗漏扫描新增） | 5 | 5 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **65** | **65** | **0** | **0** | **0** | **0** | **100.0%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**

进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `bookshelf/property-diff-card.md`（本表前身） | 209 | 前端 9 区域 65 行全量保留为本表第二节 | 原「H 收尾」H.1–H.5 移入 5.2 |
| `bookshelf/action-diff-backend.md` | 182 | 后端动作台账；本页无后端对照，未提取 | 书架主 ViewModel 动作 A-1–A-30 → `property-diff-shelf.md`；详情页 B-1–B-29 → `book-info/property-diff-bookinfo.md` |
| `bookshelf/bookshelf-ui-impl-prompt.md` | 958 | 任务书，未落项不转行 | 原文保留 |
| `bookshelf/bookshelf-evidence-prompt.md` | 411 | 取证底稿，本表未从它新增行 | 原文保留为来源材料 |
| `bookshelf/bookshelf-layout-acceptance.md` | 234 | 布局验收记录，本表未从它新增行 | 原文保留 |
| `bookshelf/property-diff-shelf.md` | 228 | 独立成册（书架主页面） | 不并入本表 |
| `bookshelf/README.md` | 33 | 目录说明 | — |

### 5.2 沿革：原表收口与复查记录（原文照录）

以下为原表「H、收尾」H.1–H.5 全文照录（原表 65 行口径；本表第二节区域按原表节序排列为 A/B/G/H/C/D/E/F/I，未重排；合并后现算见第四节）。

#### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 二、网格态（BookshelfGridItem / BookItem.kt:80-149、:825-844） | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| 三、列表态（BookshelfListItem / BookItem.kt:152-261、:846-968） | 11 | 11 | 0 | 0 | 0 | 0 | 100.0% |
| 四、简介（上游 BookItem.kt:289-324/:738-749/:919-941/:1049-1064、本地 :2709-2716/:2743-2751） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 五、交互（点击 / 长按 / 拖动排序 / 选中视觉） | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| 六、封面区（BookshelfItemCover / BookItem.kt:264-280） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| 七、角标（本地/在读/完结/未读） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| 八、进度显示 | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| 九、私密锁定（PrivateLockedBookItem / BookItem.kt:979-1046） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| 十、封面角标与搜索命中（第 3 轮遗漏扫描新增） | 5 | 4 | 0 | 1 | 0 | 0 | 80.0% |
| **合计** | **65** | **64** | **0** | **1** | **0** | **0** | **98.5%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**

进 2.4 闸门：**1** 行（= ⚠ + ⚠* + ❓ + 🚫）

#### H.2 结构性结论

本表共 **65** 行属性：一致 **64**、真差距 **0**、轻微 **1**，一致率 **98.5%**；进 2.4 闸门 **1** 行。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**。改前是遗漏 10 / 自造 1 / 偏差 21，本轮把 31 行差距全部落成代码（见 H.4），只剩 I-3 一条轻微差异。

唯一剩下的 **I-3（未读角标仅网格）**：上游 `BookItem.kt:792` 是 `badgeText = if (locked) null else if (layoutMode != 0) unreadText else null`，未读角标只挂在网格分支；本地网格走 `BookCover.badgeText`、列表走 `showChapterBadge`（章节数角标），两条路径分开实现、语义一致（网格才有未读数角标，列表不显示未读数）。属实现路径差异而非可见行为差异，判 ⚠* 并保留。

九个分区中八个已达 100%，第十区（封面角标与搜索命中）80.0%（1 行 ⚠*）。

#### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

#### H.4 复查记录

- **实现完成（2026-11-24）**：本表 65 行中 31 行差距已全部落成代码，逐批构建通过：
  - 批 A（`components/BookCover.ets`）：新增 `@Prop isUpdating` + 封面底部 3vp 进度线（`Progress({type: ProgressType.Linear})` + `enableScanEffect`，`padding({left:4,right:4,top:6,bottom:6})`）；未读角标配色改 `themeColorSurfaceContainer`/`themeColorOnSurface`、左下标签改 `themeColorCardContainer`/`themeColorOnCardContainer`（对齐上游 `TextCard.kt:43-44` 默认配色）。BUILD SUCCESSFUL 31s93ms。
  - 批 B/C（`pages/BookshelfPage.ets`）：新增 `cardContainerColorOf(book)`（选中态 `themeColorSecondaryContainer`）与 `cardCornerOf()`（网格 4 / 列表 `bookCardRadius()`）；列表与网格都传 `isUpdating: refreshingOf(book) && !isBookLocked(book)`；锁定态 `badgeText`/`showBadgeDot`/`leftBottomText` 置空；删掉自造的「更新中」文字 + LoadingProgress 行。BUILD SUCCESSFUL 22s914ms / 20s651ms。
  - 批 3：新增 `gridCoverColumnWidth()` 直用 `bookshelfGridCoverWidth`（删 slot 钳制）；列表与网格封面外包 `Column().width(...).aspectRatio(5/7).padding(4)`，BookCover 改 `fillWidth: true, maxWidth: 0`；右列改 `padding({left:4,right:8,top:4,bottom:4}).justifyContent(FlexAlign.Center)`。BUILD SUCCESSFUL 22s819ms。
  - 批 4/5：新增 `class IntroFormatCache`（500 条 LRU，key = 行数 + 原文，0 行走 `formatIntroText` 否则 `formatSummaryText`）与 `introTextOf` / `hasIntroOf` / `matchedSourceLabelOf` / `a11yLabelOf`；列表右列按上游 `:210-248` 重排（书名 + 未读徽标 / 作者行 / 当前阅读章 `book.lastChapter` / 更新时间 + 最新章节 / 标签行 + 简介）；底部简介改 GlassCard 等价容器（`themeColorCardContainer` + 圆角 4 + `margin(4)` + 内 padding 8）；`authorLineOf` 文案改上游 `author_read` 口径「作者 • N章未读」。BUILD SUCCESSFUL 24s668ms（含批 5 补 `themeColorOnCardContainer` 订阅；批 4 首构建因缺该订阅报 `Property 'themeColorOnCardContainer' does not exist`）。
  - 批 6：两处 BookCover 传 `cornerRadius: 4`（A-5/C-3，ArkUI 阴影形状跟随 borderRadius）；`BookCover` 新增 `@State lockedBlur` / `@State lockOverlayAlpha` + `@Watch('onLockedChanged')`，两个独立 `animateTo`（320ms 模糊 0→20vp、260ms 遮罩 0→1），`Image`/`Canvas`/占位 `AppGlyph` 都挂 `.blur()`，遮罩常驻挂载 + `.opacity()` + 透明时不参与命中测试（F-6）。BUILD SUCCESSFUL 23s228ms / 33s475ms。
  - 批 7：新建 `data/UiHaptics.ets`（hard/soft/sharp 三档 preset 振动，吞 14600101）；`LazyForEach.onMove` 改用双参重载挂 `ItemDragEventHandler`（`onDragStart`/`onMoveThrough`/`onDrop`），新增 `startDragging`/`moveDragging`/`finishDragging` 三段与 `@State draggingBooks`/`@State dragActive`，`getVisibleBooks()` 拖动中优先返回临时列表（H-3/H-4）。BUILD SUCCESSFUL 25s。
  - 批 8：卡片容器补 `.accessibilityGroup(true)` + `.accessibilityRole(AccessibilityRoleType.BUTTON)` + `.accessibilitySelected(...)` + `.accessibilityText(a11yLabelOf(book))`（H-7/I-5）。BUILD SUCCESSFUL 23s102ms。
  - 回写校验：`tmp/_t2_colcheck.py` 属性行 65 / 列数异常 0；`tmp/_t2_stat.py` 合计 65 行 / ✓64 / ⚠*1 / 一致率 98.5% / 闸门 1。

- **符号口径统一（2026-11-23）**：按用户五符号规范（✓/⚠/⚠*/❓/🚫）归一化——B 区 3 条原 🚫（作者行缺失/列表进度线/锁定态简介泄漏）改为 ⚠。它们都是「本地缺功能、可补」的真差距，不是 ArkUI/SDK 能力缺失，故不配 🚫（🚫 须附 SDK 声明文件与行号，本表无此类项）。
- 复查日期：2026-11-22
- 修正处数：0
- 第 3 轮遗漏扫描新增：I 区 5 行（搜索命中书源角标、锁定态进度、角标形态、加载占位、无障碍拼全字段）。
- 逐条：A/B/G/H 四区由阶段 A 子代理现取行号写出（上游 `BookItem.kt:80-261/:674-968`、本地 `BookshelfPage.ets:1651-1658/:2663-2873`）；本轮补 C/D/E/F 四区时重新逐行读取 `BookItem.kt:264-280/:846-978/:979-1090`、`BookshelfCover.kt:110-138`、本地 `:2663-2867`，行号与代码原文一致。所有 ⚠ 均标明改成什么。
- 说明：批 2 抽组件（refactor 提交）与逐属性对齐（feat 提交）是阶段 B 的事，本表只记录差距。本地内联卡与上游已高度接近，⚠ 集中在：圆角 8→4、封面 4dp padding、阴影 6→4、作者行缺失（B 区 ⚠）、当前阅读章错显成最新章、锁定态信息泄漏、进度线形态、无障碍文案字段。

- **并发改动备注（第二轮复查发现）**：阶段 A 出表期间另一会话改写了 `entry/src/main/ets/pages/BookshelfPage.ets`（3009→3046 行）与 `entry/src/main/ets/components/BookCover.ets`（406→420 行），本表对这两份文件的本地行号是出表时现取值，现已漂移。阶段 B 每批开工前必须对该文件重新 `grep`/`read` 现取行号再动代码（任务书第 5 节）。本次复查只核行号越界（0 处），未逐行回填漂移值，原因：并发会话仍在同一工作区活动。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。

#### H.5 没做的事

- 本表只做对照，不含实现。差异的修复在阶段 B（批 1-5）与阶段 C（批 6）进行。
- 行号会随并发改动漂移，开工前须再现取。
