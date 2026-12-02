# 阅读记录页 · 逐属性对照表

本地 `entry/src/main/ets/pages/ReadRecordOverviewPage.ets` ↔ 上游 `legado-with-MD3` 的 `ui/book/readRecord/` 一族。
> 基线：行号是原表写就时的实测值（原表未记 commit）；统计由 `_stat2.py` 落盘，A–I 九区 201 行。
> 取材：原表 `docs/parity/pages/my/read-record/property-diff-readrecord.md`（332 行）逐行搬迁——A–H 区进第二节、I 计算口径进第三节、J 收口进 5.2；本次未重开源码核对。

## 〇、读法

原表「读法」照录，未改一字：

- 每行一个**用户可感知**的属性，粒度按可独立判断的最小单位摊开；一行写「基本一致」会掩盖具体差异。
- 上游列写 `文件:行号` **加代码原文**；本地列同样。行号是本文写就时实测值，动手前一律 `grep -n` 现取。
- 结论只许五种：`✓` 一致 ｜ `⚠` 真差距 ｜ `⚠*` 轻微差异（数值或实现不同、可感知度低） ｜ `❓` 待确认（查到一半拿不准或需上机定） ｜ `🚫` 平台无此 API（**仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用**；给不出行号的一律写 `⚠`，本地没做。「未移植」不等于「平台做不到」）。本表 201 行里 `❓` 与 `🚫` 都是 **0** 次。
- 分区按视觉区域：A 页面骨架 ｜ B 柱状图卡 ｜ C 统计格卡 ｜ D 热力图卡 ｜ E 时长榜卡 ｜ F 读书日历卡 ｜ G 交互与无障碍 ｜ H 文案 ｜ I 计算口径 ｜ J 收口。
- 表头固定：`| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |`。

符号口径与 `CATALOG-TEMPLATE.md` 统一如下（本表 201 行里 `❓`、`🚫` 都是 0，原表已声明）：

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」**：上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**：开工前 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文**：只写「已实现」不算；本地「没有」要写检索命令与命中数。

`形态` 由 `结论` 推导：`✓`→`—`、`⚠`/`⚠*`→`偏差`、`❓`→`待确认`、`🚫`→`遗漏`。**符号取法**：结论格有复合写法（如 D-14「✓ 规则一致（高度 24 上游未定值，⚠*）」、I-13 末尾带 `⚠*`），本表取格内**最后一个**符号——这样汇总才能与原表 J.1 的 86 / 78 / 37 对上（取第一个符号会各差一行）。原结论为 `⚠`/`⚠*`、本地列明写「无 / 全仓无」的，`形态` 记 `遗漏`（本页共 16 行，见第四节）。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 页面 | `ui/book/readRecord/ReadRecordOverviewScreen.kt` 547 行 | `pages/ReadRecordOverviewPage.ets` 522 行 |
| 计算 | `domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt` 176 行 | `data/ReadRecordOverview.ets` 268 行 |
| 卡片 | `component/ReadRecordCharts.kt` 181 + `ReadRecordStats.kt` 109 | 同文件内 4 个 `@Component` |
| 热力图 | `ReadRecordScreen.kt` 的 `HeatmapCalendarSection:860` | `components/ReadRecordHeatmap.ets` 212 行 |
| 状态层 | `ReadRecordOverviewViewModel.kt` 109（`combine` 5 路 Flow） | 无状态层，`@Prop` 传入 + 每次 build 重算 |
| 格式化 | `ReadRecordFormatter.kt` 15 + `utils/ReadRecordTimeFormatter.kt` 13 | `data/ReadRecordOverview.ets` 的两个导出函数 |
| 明细页 | `ReadRecordScreen.kt` 1663 行（多模式列表、搜索、选择、删除、合并） | **无对应页**（见 J 区） |
| 汇总范围 | A–I 九区（前端 A–H，计算口径 I） | 前端 181 行（A 30 / B 25 / C 16 / D 20 / E 19 / F 21 / G 22 / H 28）+ 后端 20 行（I）= 201 行 |

| 明细页 | `ReadRecordScreen.kt` 1663 行（多模式列表、搜索、选择、删除、合并） | **无对应页**（见 J 区） |
上游还有：`ReadRecordOverviewViewModel.kt` / `ReadRecordViewModel.kt` 385 / `data/entities/readRecord/` 9 文件 192 行 / `data/dao/ReadRecordDao.kt` 392 / `data/repository/ReadRecordRepository.kt` 990。

---

## 二、前端对照

### A 页面骨架

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 页面容器 | `ReadRecordOverviewScreen.kt:108` `AppScaffold(modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection), topBar = {...})` | `ReadRecordOverviewPage.ets:442` `Column() { ... }.width(100%).height(100%)` | 偏差 | ⚠ 无 Scaffold、无 nestedScroll 联动 |
| A-2 | 顶栏组件 | `:111` `GlassMediumFlexibleTopAppBar(title = stringResource(R.string.read_record_overview), scrollBehavior = scrollBehavior, navigationIcon = { TopBarNavigationButton(onClick = onBackClick) })` | `:444-450` 自绘 `Row` + 三个 `Text` | 偏差 | ⚠ 自制顶栏，非共享 `TopBar`/`AppTopBar` |
| A-3 | 顶栏折叠 | `:105` `val scrollBehavior = GlassTopAppBarDefaults.defaultScrollBehavior()`，`:113` 传给顶栏，标题随滚动收缩 | 无折叠；`:444` 是固定 `Row` | 遗漏 | ⚠ 缺折叠行为 |
| A-4 | 返回控件 | `:115` `TopBarNavigationButton(onClick = onBackClick)`（图标按钮，自带 a11y） | `:445` `Text(返回).fontSize(LABEL_LARGE).fontColor(themeColorAccent).onClick(...)` | 偏差 | ⚠ 文本按钮 + 无 a11y 描述 |
| A-5 | 标题 | `:112` `title = stringResource(R.string.read_record_overview)`（= 阅读总览，顶栏内左对齐） | `:447` `Text(阅读总览).fontSize(TITLE_LARGE).fontWeight(Bold).layoutWeight(1).textAlign(Center)` | 偏差 | ⚠ 本地居中、上游顶栏标准位置 |
| A-6 | 标题右侧占位 | 顶栏对称布局，无手工占位 | `:449` `Text( ).fontSize(TITLE_SMALL).width(28)` | 偏差 | ⚠* 用空格文本撑对称，非结构对称 |
| A-7 | 顶栏内边距 | `GlassMediumFlexibleTopAppBar` 内部按 M3 规范 | `:450` `.padding({ left: 16, right: 16, top: 12 + appTopInset, bottom: 10 })` | 偏差 | ⚠* 手工加状态栏高度，上游由 TopAppBar 处理 |
| A-8 | 周期选择器 | `:125` `PeriodSelector(...)` → `:214` `AppTabRow(tabTitles, selectedTabIndex, onTabSelected, isScrollable = false)` | `:453-463` `Row` + `ForEach(tabs)` 五个 `Text` | 偏差 | ⚠ 自绘档位，非共享 Tab 组件 |
| A-9 | 周期选中态 | `AppTabRow` 内部实现（M3 Tab 指示器语义，选中项有下划线/指示条） | `:459-460` `backgroundColor(themeColorSurfaceElevated)` + `borderRadius(10)` + `:456` 选中加 Bold | 偏差 | ⚠ 选中表现是色块底，非 Tab 指示器 |
| A-10 | 周期档位间距 | `AppTabRow` 均匀分布，`isScrollable = false` | `:463` `.padding({ left: 12, right: 12 })`，各档 `layoutWeight(1)` | — | ✓ 均匀分布等价 |
| A-11 | 日期导航容器 | `:227-233` `Row().fillMaxWidth().padding(vertical = 8.dp, horizontal = 12.dp)` + `SpaceBetween` + `CenterVertically` | `:474` `Row().padding({ left: 16, right: 16, top: 8, bottom: 8 })` | 偏差 | ⚠* 左右 16 vs 12 |
| A-12 | 上一个/下一个控件 | `:238` / `:276` `MediumPlainButton(icon = Icons.AutoMirrored.Filled.ArrowLeft/ArrowRight, contentDescription = stringResource(R.string.previous/next))` | `:468` / `:472` `Text(‹)` / `Text(›).fontSize(HEADLINE_SMALL).fontColor(themeColorAccent).width(40)` | 偏差 | ⚠ 图标按钮变文本字符，无 a11y 描述 |
| A-13 | 日期文本 | `:270` `AppText(style = LegadoTheme.typography.titleMedium, modifier = Modifier.padding(horizontal = 16.dp))` | `:470` `Text(dateLabel).fontSize(TITLE_SMALL_EMPHASIZED)` | 偏差 | ⚠ 字号 14 vs 16 |
| A-14 | 日期切换动画 | `:243` `AnimatedContent(targetState = referenceDate, transitionSpec = { 左右滑 + fadeIn/fadeOut }.using(SizeTransform(clip = false)))` | 无动画，`:419` 直接 `this.referenceDate = this.toKey(date)` | 遗漏 | ⚠ 缺切换动画 |
| A-15 | 日期格式（日） | `:255` `targetDate.format(DateTimeFormatter.ofPattern(yyyy年M月d日))` | `:427` `${year}年${month}月${day}日` | — | ✓ 等价 |
| A-16 | 日期格式（周） | `:258-264` `start = targetDate.with(DayOfWeek.MONDAY)`，`${start 的 M.d} - ${end 的 M.d}` | `:428-435` `mondayOffset = weekday === 0 ? -6 : 1 - weekday`，`${M}.${d} - ${M}.${d}` | — | ✓ 等价（都取周一到周日） |
| A-17 | 日期格式（月/年） | `:267` `yyyy年M月`；`:268` `yyyy年` | `:437` `${year}年${month}月`；`:438` `${year}年` | — | ✓ 等价 |
| A-18 | 日期格式（总） | `:269` `ReadPeriod.ALL ->` 空串，且 `:231` `if (period == ReadPeriod.ALL) return` 整块不渲染 | `:466` `if (this.period !== ReadPeriod.ALL)` 整块不渲染 | — | ✓ 等价 |
| A-19 | 主滚动容器 | `:137` `LazyColumn(modifier = Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = 16.dp))` | `:477` `Scroll()` + `:478` `Column()`，`:517` `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)` | 偏差 | ⚠* 懒加载变整列渲染；本地显式关回弹 |
| A-20 | 列表底部留白 | `:139` `contentPadding = PaddingValues(bottom = 16.dp)` | `:515` 末卡 `.margin({ bottom: 16 })` | — | ✓ 数值等价 |
| A-21 | 内容左右内边距 | 各卡 `adaptiveHorizontalPadding(vertical = 8.dp)`（`AdaptivePadding.kt:25-28`：`horizontal = miuix ? 12.dp : 16.dp`） | `:516` `.padding({ left: 12, right: 12, top: 8 })` | 偏差 | ⚠ 12 vs 16（M3 引擎下） |
| A-22 | 卡片容器 | `GlassCard(...)`：`:286`（热力图）/ `:320`（时长榜）/ `:436`（日历）/ `ReadRecordCharts.kt:56` / `ReadRecordStats.kt:40` | `:128` / `:175` / `:224` / `:330` / `:502` 均为 `Column().backgroundColor(themeColorSurfaceElevated)` | 偏差 | ⚠ 自绘卡片，未用共享卡片组件 |
| A-23 | 卡片底色 | `GlassCard.kt:80` `containerColor ?: LegadoTheme.colorScheme.surfaceContainer` + `:181` `alpha = containerOpacity / 100f` + `:178` `useItemBackground = true`（底层 `appContainerBackground(Item)`） | `themeColorSurfaceElevated`（固定亮/暗 token） | 偏差 | ⚠ 色位不同，且不响应主题容器透明度 |
| A-24 | 卡片圆角 | `GlassCard.kt:135` `cornerRadius: Dp = MiuixCardDefaults.CornerRadius`，`:86-88` `if (overrideBaseCardCornerRadius) baseCardCornerRadius.dp else cornerRadius`（`FeatureSettingsRepositories.kt:379` 默认 `16f`） | `:128` 等 `.borderRadius(16)` 硬编码 | 偏差 | ⚠ 不读 `themeCardRadius`，主题里改卡片圆角对本页无效 |
| A-25 | 卡片边框/阴影 | `GlassCard.kt:104` `shadowElevation = elevation`（默认 0）+ `:78` `border`（仅 `overrideBaseCardBorder` 打开时） | 无 border、无 shadow | 遗漏 | ⚠* 本地永不显示主题卡片边框 |
| A-26 | 卡片内边距 | `:293` / `:326` / `:442` / `ReadRecordCharts.kt:61` / `ReadRecordStats.kt:45` 均为 `Column(modifier = Modifier.padding(16.dp))` | `:128` / `:175` / `:224` / `:330` `.padding(14)` | 偏差 | ⚠* 14 vs 16 |
| A-27 | 卡片间距 | `adaptiveHorizontalPadding(vertical = 8.dp)` ⇒ 卡上下各 8、相邻合计 16 | 各卡 `.margin({ bottom: 12 })`（`:482`/`:490`/`:503`/`:509`），末卡 16（`:515`） | 偏差 | ⚠ 12 vs 16 |
| A-28 | 卡片标题前置图标 | 五处均有 20dp primary 图标 + 8dp 间距：`:293` `Icons.Default.GridOn`、`:330` `Icons.Default.Leaderboard`、`:443` `Icons.Default.CalendarMonth`、`ReadRecordStats.kt:48` `Icons.Default.Equalizer`、`ReadRecordCharts.kt:64` `Icons.Default.BarChart` | 五处标题**均无图标** | 偏差 | ⚠ 全页缺五个标题图标 |
| A-29 | 卡片标题字号 | 五处 `style = LegadoTheme.typography.titleMedium`（16/Medium） | `fontSize(TITLE_MEDIUM).fontWeight(Medium)`（`:98`/`:166`/`:197`/`:298`/`:493`） | — | ✓ 字号字重一致 |
| A-30 | 页面背景 | `AppScaffold` 默认容器色 | `:519-520` `themeAppBackground.length > 0 ? Color.Transparent : (themePureBlack ? #000000 : themeColorSurfacePrimary)` | 偏差 | ⚠* 本地多一层纯黑分支 |

| 页面背景 | `AppScaffold` 默认容器色 | `:519-520` `themeAppBackground.length > 0 ? Color.Transparent : (themePureBlack ? #000000 : themeColorSurfacePrimary)` | ⚠* 本地多一层纯黑分支 |

### B 柱状图卡

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 卡片标题文案 | `ReadRecordCharts.kt:70` `AppText(阅读时长分布, style = titleMedium)` | `ReadRecordOverviewPage.ets:98` `Text(阅读时长).fontSize(TITLE_MEDIUM)` | 偏差 | ⚠ 上游是「阅读时长分布」，本地少了「分布」 |
| B-2 | 标题下间距 | `:72` `Spacer(modifier = Modifier.height(16.dp))` | `:99` `.margin({ bottom: 10 })` | 偏差 | ⚠* 10 vs 16 |
| B-3 | 图表区高度 | `:77` `Row(... .height(140.dp))` | `:55` `private chartHeight(): number { return 150; }` | 偏差 | ⚠* 140 vs 150 |
| B-4 | Y 轴宽度 | `:82` `.width(32.dp).fillMaxHeight().padding(bottom = 20.dp)` | `:106` `.height(this.chartHeight()).width(46)` | 偏差 | ⚠ 46 vs 32 |
| B-5 | Y 轴对齐方式 | `:85` `verticalArrangement = Arrangement.SpaceBetween` + `horizontalAlignment = Alignment.End` | `:106` `.justifyContent(FlexAlign.SpaceBetween).alignItems(HorizontalAlign.End)` | — | ✓ 等价 |
| B-6 | Y 轴底部留白 | `:82` `.padding(bottom = 20.dp)`（让刻度底与标签行对齐） | 无对应留白；`:107` 只有 `.padding({ right: 4 })` | 遗漏 | ⚠ 缺 20 的底部让位 |
| B-7 | Y 轴刻度字号 | `:91` / `:97` `fontSize = 8.sp` | `:103` / `:105` `fontSize(LABEL_SMALL)`（12） | 偏差 | ⚠ 8 vs 12 |
| B-8 | Y 轴顶端值格式 | `:89` `text = ReadRecordFormatter.formatDuration(roundedMaxTime)` → `formatReadDuration` 天/小时/分钟/秒全拼 | `:103` `Text(hourMinuteLabel(this.maxTime()))` → 只到分钟（`data/ReadRecordOverview.ets:127-134`） | 偏差 | ⚠ 口径不同：不足 1 分钟上游显示秒，本地显示 0分钟 |
| B-9 | Y 轴与柱区间距 | `:102` `Spacer(modifier = Modifier.width(8.dp))` | `:107` `.padding({ right: 4 })` | 偏差 | ⚠* 4 vs 8 |
| B-10 | 柱区布局 | `:107-110` `Row(weight(1f).fillMaxHeight(), verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.SpaceEvenly)` | `:126` `.layoutWeight(1).height(this.chartHeight() + 18).alignItems(VerticalAlign.Top)` + `:124` 每柱 `.layoutWeight(1)` | 偏差 | ⚠* Bottom+SpaceEvenly vs Top+等分 |
| B-11 | 单柱最大宽度 | `:145` `widthIn(max = 16.dp)` | 无上限，只按 `layoutWeight(1)` 等分 | 遗漏 | ⚠ 天/周档柱会随屏宽变宽 |
| B-12 | 柱内水平内边距 | `:153` `.padding(horizontal = 1.dp)` | 无 | 遗漏 | ⚠* 相邻柱之间少 2 的缝隙 |
| B-13 | 柱宽比例 | `:151` `.fillMaxWidth(if (period == ReadPeriod.MONTH) 0.8f else 0.6f)` | `:69` `return this.period === ReadPeriod.MONTH ? 80% : 60%;` | — | ✓ 等价 |
| B-14 | 柱最小可见高度 | `:152` `.fillMaxHeight(heightFactor.coerceAtLeast(0.01f))`（1% 高度） | `:65` `return Math.max(2, Math.round(this.chartHeight() * ratio));`（2 vp） | 偏差 | ⚠* 比例下限 vs 绝对下限 |
| B-15 | 0 值柱颜色 | `:156` `if (time > 0) LegadoTheme.colorScheme.primary else surfaceVariant` | `:116` `point.time > 0 ? themeColorAccent : themeColorSurfaceTertiary` | 偏差 | ⚠* 零值底片用了 surfaceTertiary，上游是 surfaceVariant |
| B-16 | 柱圆角 | `:154` `.clip(RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp))` | `:115` `.borderRadius({ topLeft: 4, topRight: 4 })` | — | ✓ 等价 |
| B-17 | 柱高动画 | `:113-117` `val targetHeightFactor = time.toFloat() / roundedMaxTime` + `animateFloatAsState(animationSpec = tween(durationMillis = 320, delayMillis = index * 20))` | 无动画，`:114` 直接 `.height(this.barHeight(point.time))` | 遗漏 | ⚠ 缺柱高过渡与逐柱错峰 |
| B-18 | 标签显示规则 | `:120-127` DAY/WEEK/YEAR 恒显示；MONTH 取 `dayOfMonth == 1 \|\| dayOfMonth == 15 \|\| index == data.lastIndex`；ALL 不显示 | `:80-85` MONTH 取 `dayPart === 1 \|\| dayPart === 15 \|\| index === len-1`，其余恒显示（ALL 档整卡不渲染） | — | ✓ 等价 |
| B-19 | 周档标签取值 | `:128-136` 按 `date.dayOfWeek.value` 映射 1→一 … 7→日（真实星期） | `:89-92` `const names = [日,一,二,三,四,五,六]; return names[index % 7];`（按数组下标） | 偏差 | ⚠ **实质错误**：周首为周一时本地第一根柱标「日」，整行标签错位一天 |
| B-20 | 月档（年视图）标签 | `:131` `ReadPeriod.YEAR -> ${date.monthValue}月` | `:88` `${this.monthPart(date)}月` | — | ✓ 等价 |
| B-21 | 日档标签 | `:135` `else -> date.dayOfMonth.toString()` | `:93` `${this.dayPart(date)}` | — | ✓ 等价 |
| B-22 | 标签区高度 | `:162` `Box(modifier = Modifier.height(20.dp), contentAlignment = Alignment.TopCenter)` | `:126` 柱区额外加 18 高度 + `:118-123` `margin({ top: 4 })` 或无标签时 `Text( )` | 偏差 | ⚠* 固定 20 容器 vs 18+4 拼算 |
| B-23 | 标签字号 | `:167` `fontSize = 8.sp` | `:119` `fontSize(LABEL_SMALL)`（12） | 偏差 | ⚠ 8 vs 12 |
| B-24 | 标签溢出策略 | `:166-169` `softWrap = false, overflow = TextOverflow.Visible, modifier = wrapContentWidth(unbounded = true)`（长标签不受柱宽限制） | 无设置，默认按父宽裁剪 | 遗漏 | ⚠* 长标签（如两位日号）可能被裁 |
| B-25 | 顶端刻度取整 | `:45-53` 五档：`<1分钟→1分钟` / `<10分钟→1分钟` / `<1小时→5分钟` / `<12小时→1小时` / 否则 4 小时 | `data/ReadRecordOverview.ets:141-150` 同五档 | — | ✓ 逐档一致（细节归 I 区） |

| 顶端刻度取整 | `:45-53` 五档：`<1分钟→1分钟` / `<10分钟→1分钟` / `<1小时→5分钟` / `<12小时→1小时` / 否则 4 小时 | `data/ReadRecordOverview.ets:141-150` 同五档 | ✓ 逐档一致（细节归 I 区） |

### C 统计格卡

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 卡片标题文案 | `ReadRecordOverviewScreen.kt:178` `StatsGridCard(title = stringResource(R.string.reading_data), items = stats)` + `ReadRecordStats.kt:52` `AppText(title, style = titleMedium)` | `ReadRecordOverviewPage.ets:166` `Text(阅读数据).fontSize(TITLE_MEDIUM)` | — | ✓ 文案与字号一致（都是「阅读数据」） |
| C-2 | 标题下间距 | `ReadRecordStats.kt:56` `Spacer(modifier = Modifier.height(16.dp))` | `:167` `.margin({ bottom: 8 })` | 偏差 | ⚠* 8 vs 16 |
| C-3 | 格子排布 | `:58-73` `Column { for (i in items.indices step 2) { Row(fillMaxWidth, spacedBy(12.dp) :62) { StatCell(weight 1f); if 有则 StatCell 否则 Spacer(weight 1f) } ; if (i + 2 < items.size) Spacer(height 16.dp) :71 } }` | `:168-174` `Grid().columnsTemplate(1fr 1fr).rowsGap(2).columnsGap(2)` | 偏差 | ⚠ 列间距 12 vs 2、行间距 16 vs 2 |
| C-4 | 格子内边距 | 无（`StatCell` 只设对齐 `:81-83`） | `:161` `.alignItems(HorizontalAlign.Start).width(100%).padding({ left: 6, top: 8, bottom: 8 })` | 偏差 | ⚠ 本地多出左 6 / 上 8 / 下 8 |
| C-5 | 标签样式 | `:89-91` `AppText(text = item.label, style = labelSmall, color = onSurfaceVariant, textAlign = Start)` | `:158` `Text(item.label).fontSize(LABEL_SMALL).fontColor(themeColorTextTertiary)` | 偏差 | ⚠* 字号一致，色位是 textTertiary 而非 onSurfaceVariant |
| C-6 | 数值字号 | `:102` `AppText(text = targetValue, style = LegadoTheme.typography.titleLarge, ...)`（22） | `:159` `Text(item.value).fontSize(BODY_LARGE)`（16） | 偏差 | ⚠ 22 vs 16，差距明显 |
| C-7 | 数值字重与颜色 | `:103-105` `fontWeight = FontWeight.Bold, color = LegadoTheme.colorScheme.primary, textAlign = Start` | `:159-160` `.fontWeight(FontWeight.Bold).fontColor(themeColorAccent)` | — | ✓ 等价 |
| C-8 | 标签与数值间距 | 无额外间距（`Column` 内两个 `AppText` 紧邻，`StatCell` 无 Spacer） | `:160` `.margin({ top: 3 })` | 偏差 | ⚠* 本地多 3 |
| C-9 | 数值变化动画 | `:93-101` `AnimatedContent(targetState = item.value, transitionSpec = { (fadeIn() + slideInVertically { it / 2 }).togetherWith(fadeOut() + slideOutVertically { -it / 2 }) })` | 无动画，`:159` 直接渲染 | 遗漏 | ⚠ 切换周期/日期时数值是硬跳 |
| C-10 | 阅读时间值格式 | `:149` `val readingTime = ReadRecordFormatter.hourMinuteDuration(state.totalTime)` + `:150-163` 三档 `when`（`:152` `hours_minutes_format` / `:157` `whole_hours_format` / `:161` `minutes_format`） | `:147` `{ label: 阅读时间, value: hourMinuteLabel(this.totalTime) }` → `data/ReadRecordOverview.ets:127-134` 三档同构 | — | ✓ 三档逻辑等价；本地为硬编码中文，上游走字符串资源 |
| C-11 | 阅读天数值格式 | `:170` `stringResource(R.string.days_format, state.readingDays)`（`%1$d天`） | `:148` `{ value: ${this.readingDays}天 }` | — | ✓ 等价 |
| C-12 | 累计读过值格式 | `:171` `stringResource(R.string.books_format, state.totalBooks)`（`%1$d本`） | `:149` `{ value: ${this.totalBooks}本 }` | — | ✓ 等价 |
| C-13 | 读完书籍值格式 | `:172` `stringResource(R.string.books_format, state.finishedBooks)` | `:150` `{ value: ${this.finishedBooks}本 }` | — | ✓ 等价 |
| C-14 | 在读书籍值格式 | `:173-176` `StatItem(stringResource(R.string.reading_books), stringResource(R.string.books_format, state.readingBooks))` | `:151` `{ value: ${this.readingBooks}本 }` | — | ✓ 等价 |
| C-15 | 五格顺序 | `:166-174` 阅读时间 → 阅读天数 → 累计读过 → 读完书籍 → 在读书籍 | `:147-151` 同序 | — | ✓ 等价 |
| C-16 | 末格右侧空位 | `:64-66` `else Spacer(modifier = Modifier.weight(1f))`（第五格独占左列、右列留空） | Grid 两列，第五格占左列、第六格自然为空 | — | ✓ 等价 |

| 末格右侧空位 | `:64-66` `else Spacer(modifier = Modifier.weight(1f))`（第五格独占左列、右列留空） | Grid 两列，第五格占左列、第六格自然为空 | ✓ 等价 |

### D. 热力图卡（阅读时长热力图）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 卡片外壳 | `ReadRecordOverviewScreen.kt:286` `GlassCard(` | `ReadRecordOverviewPage.ets:492-503` 直接 `Column` + `ReadRecordHeatmap(...)` + `.padding(14)` + `.backgroundColor(themeColorSurfaceElevated)` + `.borderRadius(16)` | 偏差 | ⚠ 同 A 区通用行（硬编码圆角、不读主题、无 border/shadow） |
| D-2 | 卡片内上下留白 | `:289` `adaptiveHorizontalPadding(vertical = 8.dp)`（左右 16、上下各 8） | `:502` `.padding(14)`（四边同值） | 偏差 | ⚠ 上下 14 vs 8 |
| D-3 | 内容层水平留白 | `:291` `Column(padding 16)` + `ReadRecordScreen.kt:860` 内部 `padding(horizontal = 16.dp)` ⇒ 格子距卡片边 16+16+16 = 48 | 卡片 `padding(14)` + `ReadRecordHeatmap.ets:211` `.padding({left:16, right:16})` ⇒ 30 | 偏差 | ⚠ 留白 30 vs 48，横向被压近 18vp |
| D-4 | 标题行 | `:292-300` `Row` + `Icon(GridOn, primary, 20dp)` + `Spacer(8dp)` + `AppText(reading_heatmap, titleMedium)` | `:495-503` 无标题，组件从星期列直接开始 | 偏差 | ⚠ 整行标题缺失（含图标与文字），非仅图标 |
| D-5 | 标题与图的间距 | `:302` `Spacer(height = 8.dp)` | 无 | 遗漏 | ⚠ 8vp 缺失 |
| D-6 | 格子尺寸 | `HeatmapMode.kt` `HeatmapConfig(cellSize = 16.dp)` | `ReadRecordHeatmap.ets:28` `cellSize: number = 16` | — | ✓ |
| D-7 | 格子间距 | `HeatmapConfig(cellSpacing = 4.dp)` | `:29` `cellSpacing: number = 4` | — | ✓ |
| D-8 | 格子圆角 | `HeatmapConfig(cornerRadius = 4.dp)` | `:30` `cellRadius: number = 4` | — | ✓ |
| D-9 | 触摸目标 | `HeatmapConfig(touchTargetSize = 16.dp)` 且 `interactiveCellSize = maxOf(cellSize, touchTargetSize)` ⇒ 16 | `:149-162` 格子自身 16x16 + `.onClick` | — | ✓ 等价（两边都等于视觉尺寸，无额外热区） |
| D-10 | 星期列标签 | `HeatmapCalendarComponents.kt:95` 7 行、仅偶数索引显示 一/三/五/日、`fontSize = 10.sp`、`color = onSurfaceVariant`、`padding(top = 20.dp, end = 8.dp)` | `:138-145` 七项依次 一/空/三/空/五/空/日、`LABEL_SMALL`(12)、`padding({top:24, right:8})` | 偏差 | ⚠* 结构一致，字号 12 vs 10、上偏移 24 vs 20 |
| D-11 | 更早无数据指示 | `:860` 首项 `if (firstReadDate != null) item { NoEarlierDataIndicator(cellSize, touchTargetSize) }`（`HeatmapCalendarComponents.kt:135`） | 无此节点 | 遗漏 | ⚠ 缺；本地 `dateBounds:57-73` 只前推一个月，用户看不出「更早还有没有」 |
| D-12 | 横向渐隐 | `HeatmapCalendarComponents.kt:315` `HeatmapLegend` 与 `ReadRecordScreen.kt:860` `fadingEdge(listState, config.gradientWidth)`（16dp） | `:199` `Scroll(...).scrollBar(Off)` 无渐隐 | 偏差 | ⚠* 缺 |
| D-13 | 滚动定位 | `ReadRecordScreen.kt:860` `LaunchedEffect(weeks){ listState.scrollToItem(weeks.size - 1) }` | `:200` `.onAppear(() => { this.heatmapScroller.scrollEdge(Edge.End) })` | — | ✓ 等价（都在首帧跳到最右） |
| D-14 | 月份标签 | 周列内跨月初显示（`HeatmapWeekColumn`） | `:127-134` `monthLabel` 同规则 + `:166-176` 列首 `height 24` | 偏差 | ✓ 规则一致（高度 24 上游未定值，⚠*） |
| D-15 | 五档阈值 | `HeatmapScale`（`ReadRecordScreen.kt:860` 内 `rememberHeatmapScale`） | `:105-114` fraction ≤0 / <0.25 / <0.5 / <0.75 / else | — | ✓ 阈值一致（本地注释已声明对齐上游） |
| D-16 | 0 档底色 | `ReadRecordScreen.kt` 热力格子 `surfaceVariant` 系 | `:117-124` `levelColor(0)` 返回 `#141B1C22` 硬编码 | 偏差 | ⚠ 硬编码 hex 而非主题 `surfaceVariant`，换主题不变 |
| D-17 | 图例 | `HeatmapCalendarComponents.kt:315` `HeatmapLegend(mode, config)`（`legendSize = 12.dp`，块 12x12，文案随 mode） | `:180-190` 自绘：「少(时长)」+ 5 个 12x12 + 「多(时长)」，`margin({top:16})`，右对齐 | — | ✓ 形制接近（块尺寸一致、色阶同源）；文案本地自造 |
| D-18 | 格子无障碍 | `HeatmapCalendarComponents.kt:218` 每格 `contentDescription`，按 `mode == COUNT` 分支（次数/时长两套文案） | `:149-162` 无任何 `accessibility*` | 偏差 | ⚠ 缺；本地 mode 已是 1（时长），却连一处描述都没有 |
| D-19 | 本页锚点参数 | `ReadRecordOverviewScreen.kt:303` `currentMode = HeatmapMode.TIME, selectedDate = null, onDateSelected = null` | `:495-501` `mode: 1`、`selectedDate` 空串、`onDateSelected` 空函数 | — | ✓ 语义等价（只看不点） |
| D-20 | 点选交互 | `selectedDate != null && onDateSelected != null` 才出选中描边与回调 | `:155` 选中 `border({ width: 2 })` 分支在，但上一行已传空回调 ⇒ 永不触发 | — | ✓ 等价（能力在、本页不用；不是缺陷） |

| 点选交互 | `selectedDate != null && onDateSelected != null` 才出选中描边与回调 | `:155` 选中 `border({ width: 2 })` 分支在，但上一行已传空回调 ⇒ 永不触发 | ✓ 等价（能力在、本页不用；不是缺陷） |

### E. 时长榜卡（阅读时长榜）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 卡片外壳 | `ReadRecordOverviewScreen.kt:320` `GlassCard(fillMaxWidth + adaptiveHorizontalPadding(vertical 8.dp))` | `ReadRecordOverviewPage.ets:224` `.width(100%).padding(14).backgroundColor(themeColorSurfaceElevated).borderRadius(16)` | 偏差 | ⚠ 同 A 区通用行（硬编码 16、不读主题、无 border/shadow） |
| E-2 | 内容层留白 | `:325` `Column(padding(vertical = 16.dp))` + 标题 `Row(padding(horizontal = 16.dp))` | `:224` 统一 `.padding(14)` | 偏差 | ⚠ 14 vs 垂直 16、标题行少左右 2 |
| E-3 | 标题行 | `:326-338` `Row` + `Icon(Leaderboard, 20dp, primary)` + `Spacer(8dp)` + `AppText(reading_time_ranking, titleMedium)` | `:200` `Text(阅读时长榜).fontSize(TITLE_MEDIUM).fontWeight(Medium)` 单行 | 偏差 | ⚠ 缺 20dp 图标与 8dp 间距（同 A 区通用行） |
| E-4 | 标题字重 | `titleMedium`（Medium 500） | `.fontWeight(FontWeight.Medium)` | — | ✓ |
| E-5 | 标题与首行间距 | `:342` `Spacer(height = 8.dp)` | `:200` `.margin({ bottom: 8 })` | — | ✓ 8 等价 |
| E-6 | 行垂直留白 | `:365` `.padding(vertical = 8.dp, horizontal = 8.dp)` | `:221` `.padding({ top: 6, bottom: 6 })` | 偏差 | ⚠ 上下 6 vs 8、左右 0 vs 8 |
| E-7 | 行点击 | `:364` `.clickable { onBookClick(book.bookName, book.bookAuthor) }` | `:222` `.onClick(() => this.onOpenBook(item.bookName, item.bookAuthor))` | — | ✓ 等价 |
| E-8 | 序号文本 | `:373-378` `AppText(${index + 1}, titleMedium, textAlign Center)` | `:201-202` `Text(${index + 1}).fontSize(TITLE_MEDIUM).fontWeight(Bold).width(24)` | 偏差 | ⚠* 字号槽一致，本地多加 Bold、固定 width 24 无居中对齐 |
| E-9 | 序号左右留白 | `:376` `.padding(start = 12.dp, end = 16.dp)` | `:202` `.width(24)` 无 padding | 偏差 | ⚠ 缺 start 12 / end 16，序号紧贴封面 |
| E-10 | 序号颜色分档 | `:377` `if (index < 3) primary else onSurfaceVariant` | `:202` `index < 3 ? themeColorAccent : themeColorTextTertiary` | — | ✓ 语义一致（accent 即 primary） |
| E-11 | 封面尺寸 | `:381-390` `CoilBookCover(modifier = Modifier.width(40.dp))`（高度随 5:7 比例自然撑开） | `:203-212` `BookCover({ displayWidth: 40, displayHeight: 56, cornerRadius: 4 })` | — | ✓ 等效（40x56 = 5:7） |
| E-12 | 封面圆角 | `CoilBookCover.kt:275-279` `radius: Dp = 4.dp`（默认值） | `:211` `cornerRadius: 4` | — | ✓ 逐字相同 |
| E-13 | 封面与文字间距 | `:396` `Spacer(width = 12.dp)` | `:219` `.padding({ left: 10 })` | 偏差 | ⚠ 10 vs 12 |
| E-14 | 时长文本 | `:399-403` `AppText(formatDuration(book.readTime), bodySmall, color = primary)` + `.padding(end = 8.dp)` | `:214` `Text(hourMinuteLabel(item.readTime)).fontSize(LABEL_SMALL).fontColor(themeColorAccent)` | 偏差 | ⚠ 字号 12 对（bodySmall = 12）但① `hourMinuteLabel` 只到分，上游 `formatDuration` 天/时/分/秒全拼；② 缺 `padding(end 8)` |
| E-15 | 书名 | `:407-411` `AppText(bodyMedium, FontWeight.Bold, maxLines 1, Ellipsis)` | `:215-217` `Text(...).fontSize(LABEL_LARGE).fontWeight(Bold).maxLines(1).textOverflow(Ellipsis).margin({ top: 2 })` | 偏差 | ⚠* bodyMedium 与 LABEL_LARGE 同为 14 且 Bold 一致；本地多 `margin(top 2)`（上游由行高撑开） |
| E-16 | 作者 | `:414-418` `AppText(labelSmall, onSurfaceVariant)` | `:218-219` `Text(...).fontSize(LABEL_SMALL).fontColor(themeColorTextTertiary).maxLines(1)` | 偏差 | ⚠* M3 labelSmall = 11sp vs 本地 12；本地多 `maxLines(1)`（上游不截） |
| E-17 | 私密记录保护 | `:347-352` `PrivateRecordKey` + `overviewLocked`；`:381-388` 锁定走 `PrivateLockedCover`（模糊封面）；`:399-418` 锁定则**三行文字与读屏描述一律置空** | 无对应实现：`ReadRecordOverviewPage.ets:180-227` 无 `PrivateRecordKey`、无锁定分支、无模糊封面 | 遗漏 | ⚠ 整条能力缺失：私密书的书名、作者、时长、封面在榜单上原样显示 |
| E-18 | 行无障碍 | `:360-363` `.semantics(mergeDescendants = true) { contentDescription = if (overviewLocked) 空 else rankingDescription; role = Role.Button }`，`a11y_reading_ranking_item` 含序号/书名/作者/时长 | `:221-222` 只有 `.onClick`，无 `accessibilityText` / `accessibilityGroup` | 偏差 | ⚠ 缺；读屏只念到散落的四段 Text |
| E-19 | 榜单条数 | 由 `topBooks` 决定（上游 `GetReadRecordOverviewUseCase` 取前 N） | 由 `@Prop topBooks` 决定，`:194` `ForEach` 全量 | — | ✓ 等价（都无上限截断） |

| 榜单条数 | 由 `topBooks` 决定（上游 `GetReadRecordOverviewUseCase` 取前 N） | 由 `@Prop topBooks` 决定，`:194` `ForEach` 全量 | ✓ 等价（都无上限截断） |

### F. 读书日历卡

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 卡片外壳 | `ReadRecordOverviewScreen.kt:436` `GlassCard(fillMaxWidth + adaptiveHorizontalPadding(vertical 8.dp))` | `ReadRecordOverviewPage.ets:330` `.width(100%).padding(14).backgroundColor(themeColorSurfaceElevated).borderRadius(16)` | 偏差 | ⚠ 同 A 区通用行 |
| F-2 | 内容层留白 | `:441` `Column(modifier = Modifier.padding(16.dp))` | `:330` 统一 `.padding(14)` | 偏差 | ⚠ 14 vs 16 |
| F-3 | 标题行 | `:442-450` `Row` + `Icon(CalendarMonth, 20dp, primary)` + `Spacer(8dp)` + `AppText(reading_calendar, titleMedium)` | `:298` `Text(读书日历).fontSize(TITLE_MEDIUM).fontWeight(Medium)` | 偏差 | ⚠ 缺 20dp 图标与 8dp 间距 |
| F-4 | 标题到星期行间距 | `:452` `Spacer(height = 16.dp)` | `:298` `.margin({ bottom: 8 })` | 偏差 | ⚠ 8 vs 16 |
| F-5 | 星期行内容 | `:455-464` `listOf("日", "一", "二", "三", "四", "五", "六")`（**周日开头**），每项 `weight(1f)` + `textAlign Center` + `labelSmall` | `:299-304` `ForEach([ 日, 一, 二, 三, 四, 五, 六 ])`，`LABEL_SMALL` + `layoutWeight(1)` + `textAlign Center` | — | ✓ 顺序与均分布局一致 |
| F-6 | 星期行字号与颜色 | `labelSmall`（M3 = 11sp），颜色未指定 ⇒ `onSurface` 默认 | `:301` `LABEL_SMALL`(12) + `.fontColor(themeColorTextTertiary)` | 偏差 | ⚠* 字号 12 vs 11；颜色降了一档（tertiary vs onSurface） |
| F-7 | 星期行到网格间距 | `:466` `Spacer(height = 8.dp)` | `:304` `.margin({ bottom: 4 })` | 偏差 | ⚠ 4 vs 8 |
| F-8 | 首日算法 | `:431` `firstDayOfMonth.dayOfWeek.value % 7 // 0 for Sunday` | `:263` `new Date(y, m, 1).getDay()`（0 = 周日），`:261` 注释已声明与上游一致 | — | ✓ 等价 |
| F-9 | 总格数 | `:468` `((daysInMonth + firstDayOfWeek + 6) / 7) * 7` | `:271` `Math.ceil((days + offset) / 7) * 7` | — | ✓ 等价 |
| F-10 | 格高比例 | `:478-481` `Box(weight(1f).aspectRatio(0.75f).padding(2.dp))` | `:306` `Stack(...).aspectRatio(0.75).width(100%).padding(2)` | — | ✓ 等价（0.75 + 2vp 内缩） |
| F-11 | 空白格 | `:481-486` `if (dayOfMonth in 1..daysInMonth)` 才画 `CalendarDayCell`，**不属于本月的格什么都不画** | `:270-286` 空位也造 `{ dateKey: 空, dayNumber: 空 }` 的 cell，`:307-310` 每个 GridItem 都画 `Column` 底色 ⇒ **整月 42 格全部有灰色底块** | 偏差 | ⚠ 真差距：首周前、末周后的格在本地可见，上游不可见 |
| F-12 | 格子圆角 | `:526` `.clip(RoundedCornerShape(4.dp))` | `:311` `.borderRadius(6)` | 偏差 | ⚠ 6 vs 4 |
| F-13 | 格子底色（无书日） | `:527` `.background(LegadoTheme.colorScheme.surfaceVariant)` | `:312` `themeColorSurfaceTertiary` | 偏差 | ⚠ 令牌不同（surfaceVariant vs surfaceTertiary），深浅不一致 |
| F-14 | 格子底色（有书日） | 同 `:527` 恒为 `surfaceVariant`，封面仅以 `alpha = 0.4f` 叠于其上 | `:310-312` 有封面时底色**换成** `themeColorAccent`（主色），再叠 0.4 透明封面 | 偏差 | ⚠ 真差距：上游是同灰底+半透明封面，本地是主色底+半透明封面，视觉完全不同 |
| F-15 | 封面填充 | `:530-538` `CoilBookCover(fillMaxSize().alpha(0.4f))` | `:315-319` `Image(uri).width(100%).height(100%).objectFit(Cover).opacity(0.4).borderRadius(6)` | — | ✓ 等效 |
| F-16 | 日号对齐 | `:545` `Box(contentAlignment = Alignment.Center)` ⇒ **居中** | `:307` `Stack({ alignContent: Alignment.TopStart })` + `:323` `.margin({ left: 4, top: 3 })` ⇒ **左上** | 偏差 | ⚠ 真差距：居中变左上角 |
| F-17 | 日号字号 | `:541` `bodySmall`（12sp） | `:321` `LABEL_SMALL`(12) | — | ✓ |
| F-18 | 日号字重与颜色 | `:542-543` `fontWeight = if (topBook != null) Bold else Normal`、`color = if (topBook != null) primary else onSurface` | `:322-327` 判定条件是 `coverUriOf(dateKey).length > 0`（即该书在本地书库且取得到封面）⇒ 有 topBook 但书不在库时既不粗也不主色 | 偏差 | ⚠* 判定依据不同：上游看「有最读书」，本地看「取得到封面」 |
| F-19 | 格内无障碍 | `:522-525` `.semantics { contentDescription = dayDescription }`，`a11y_reading_calendar_day_with_book`（日期/书名/作者）与 `a11y_reading_calendar_day_empty`（仅日期）两套 | `:306-329` 无任何 `accessibility*` | 偏差 | ⚠ 缺；42 格读屏全静默 |
| F-20 | 网格间距 | 上游无 `spacedBy`，只有每格 `.padding(2.dp)` | `:328` `.rowsGap(2).columnsGap(2)` + 格内 `padding(2)` ⇒ 实际间隙 6vp | 偏差 | ⚠* 双计：2+2+2 vs 上游 2+2 |
| F-21 | 网格滚动回弹 | 整页 `LazyColumn`，格无独立滚动 | `:328` `Grid(...).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })` | 偏差 | ⚠* 本地给 7 列定高网格挂回弹且 `alwaysEnabled: true`（与全仓 3db4c1c 收窄为 false 的口径相反，本页内容固定不会滚动） |

| 网格滚动回弹 | 整页 `LazyColumn`，格无独立滚动 | `:328` `Grid(...).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })` | ⚠* 本地给 7 列定高网格挂回弹且 `alwaysEnabled: true`（与全仓 3db4c1c 收窄为 false 的口径相反，本页内容固定不会滚动） |

### G. 交互 · 状态 · 导航 · 无障碍

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 页面骨架 | `:108` `AppScaffold(modifier = nestedScroll(scrollBehavior.nestedScrollConnection), topBar = { ... })` | `:439-520` 自绘 `Column` + `Row`（顶栏）+ `Scroll`（内容） | 偏差 | ⚠ 未用共享 `AppTopBar`，也无 scaffold 的分层 |
| G-2 | 顶栏组件 | `:111-118` `GlassMediumFlexibleTopAppBar(title = 阅读总览, scrollBehavior, navigationIcon = TopBarNavigationButton(onBackClick))` | `:441-450` `Row` 内三段：`Text(返回)` + `Text(阅读总览)` + `Text(空格).width(28)` | 偏差 | ⚠ 组件族不同（玻璃中柔性顶栏 vs 手拼行） |
| G-3 | 折叠行为 | `:113` + `:109` `GlassTopAppBarDefaults.defaultScrollBehavior()` 随滚动连续折叠 | `:441-450` 无折叠、无 scrollBehavior、无 nestedScroll | 偏差 | ⚠ 整页滚动时顶栏不动 |
| G-4 | 返回按钮 | `:115-117` `TopBarNavigationButton(onClick = onBackClick)`（图标按钮，内部有语义） | `:443-444` `Text(返回).fontSize(LABEL_LARGE).fontColor(themeColorAccent).onClick(...)`，无 `accessibility*` | 偏差 | ⚠ 由图标退化为文字，且读屏只念「返回」无角色 |
| G-5 | 标题文案 | `:112` `stringResource(R.string.read_record_overview)`；中文库实测「阅读总览」 | `:447` `Text(阅读总览)` | — | ✓ 文案一致 |
| G-6 | 标题排版 | 由顶栏组件内部决定（titleLarge 居中位） | `:447-449` `fontSize(TITLE_LARGE).fontWeight(Bold).layoutWeight(1).textAlign(Center)` + 左右用 `Text(空格).width(28)` 撑对称 | 偏差 | ⚠* 用空格占位撑对称，属手拼布局 |
| G-7 | 状态归属 | UDF：`onIntent(ReadRecordOverviewIntent.SetPeriod/PreviousDate/NextDate)`（`:69-70`、`:105-106`），state 由 `ReadRecordOverviewViewModel` 持有 | `:352-353` `@State period` + `@State referenceDate` 页内持有；`:408-420` `setPeriod` / `shiftDate` 私有方法直接改 | 偏差 | ⚠ 架构不同（UDF vs 页内状态），单页表现等价 |
| G-8 | 数据计算时机 | ViewModel 内一次性聚合（`GetReadRecordOverviewUseCase`，`state.dailyTimeData` / `topBooks` 等已在 state） | `:403-406` `private overview()` 每次 build 重算：`computeReadRecordOverview(period, refDate, details, summaries, bookProgress)`（`:402` 注释自述「入参即数据、不查库，对应上游 invoke」），`:480-515` 共被调用 9 次 | 偏差 | ⚠* 每帧全量遍历 details/summaries；同一 build 内 `overview()` 被调 9 次，重复聚合 |
| G-9 | 周期选择器控件 | `:200-221` `PeriodSelector` → `AppTabRow(selectedPeriod, isScrollable = false)` | `:453-463` 自绘 `Row` + 5 个 `Text`，`LABEL_LARGE_EMPHASIZED`，选中 `Bold` + `backgroundColor(themeColorSurfaceElevated)` + `borderRadius(10)` | 偏差 | ⚠ 控件族不同（M3 tab 行 vs 自拼色块） |
| G-10 | 选中态形态 | M3 Tab 的底部指示器（`AppTabRow` 内置） | `:460-461` 整块实心圆角底色（选中时白底、未选中透明） | 偏差 | ⚠ 指示方式不同（下划线 vs 色块） |
| G-11 | 周期 tab 无障碍 | `AppTabRow` 内置 tab 语义（selected 状态） | `:455-461` 无 `accessibility*` | 偏差 | ⚠ 缺 |
| G-12 | 日期导航显隐 | `:223-226` `DateNavigator` 内 `if (period == ReadPeriod.ALL) return` | `:466` `if (this.period !== ReadPeriod.ALL) { ... }` | — | ✓ 等价（ALL 档整块不渲染） |
| G-13 | 日期箭头 | `:238` / `:276` `MediumPlainButton(icon = ArrowLeft/ArrowRight, contentDescription = 上一个/下一个)` | `:468-469` / `:472-473` `Text(‹)` / `Text(›)`，`HEADLINE_SMALL` + `width(40)` + 居中，无 `accessibility*` | 偏差 | ⚠ 图标按钮退化为字符文本，且读屏无描述 |
| G-14 | 日期切换动画 | `:243-269` `AnimatedContent`（`slideInHorizontally` / `slideOutHorizontally` + `fadeIn/fadeOut` + `SizeTransform(clip = false)`） | `:470` 直接渲染 `Text(this.dateLabel())`，无过渡 | 偏差 | ⚠ 切换周期/日期时文字硬跳 |
| G-15 | 日期文本样式 | `:270` `AppText(titleMedium, padding(horizontal = 16.dp))` | `:470` `fontSize(TITLE_SMALL_EMPHASIZED)`（14） | 偏差 | ⚠ 14 vs 16 |
| G-16 | 日期导航行留白 | `:228-236` `Row.padding(vertical = 8.dp, horizontal = 12.dp)` | `:475` `.padding({ left: 16, right: 16, top: 8, bottom: 8 })` | 偏差 | ⚠* 水平 16 vs 12 |
| G-17 | 日期可翻到未来 | `:81` `ReadPeriod.DAY -> current.plusDays(1)`（无 `isAfter` 上限判断） | `:413-420` `shiftDate(delta)` 按档位加减，同样无上限 | — | ✓ 等价（都允许翻到未来） |
| G-18 | 五卡显隐条件 | 柱状图 `:142` `if (state.period != ReadPeriod.ALL && state.dailyTimeData.isNotEmpty())`；统计 `:146` 无条件；热力图 `:182` 无条件；榜单 `:186` `if (state.topBooks.isNotEmpty())`；日历 `:191` 无条件 | `:480` 同柱状图条件（`period !== ALL && dailyTimeData.length > 0`）；`:484` 统计无条件；`:492` 热力图无条件；`:504` `if (topBooks.length > 0)`；`:511` 日历无条件 | — | ✓ 五条逐一相同 |
| G-19 | 空数据表现 | 无空态组件：统计显示 0、日历全空格、榜单与柱状图整体不渲染 | 同（无空态组件，条件渲染 + 0 值） | — | ✓ 等价（两边都没有「暂无记录」提示） |
| G-20 | 滚动容器 | `:137-139` `LazyColumn(contentPadding = PaddingValues(bottom = 16.dp))` | `:477` `Scroll` + `:478` `Column`，卡片各自 `margin({ bottom: 12 })`，末卡 `bottom: 16` | 偏差 | ⚠* 惰性列表变一次性构建（卡片仅 5 个，影响有限）；底部 16 等价 |
| G-21 | 页面背景 | `AppScaffold` 默认底色（`surface` 系） | `:519-520` `themeAppBackground` 有值则透明、否则 `themePureBlack ? #000000 : themeColorSurfacePrimary` | — | ✓ 与本仓既定口径一致 |
| G-22 | 页面级无障碍 | 顶栏按钮、tab、日期箭头、榜单行、日历格、热力图格各自带描述（见 B–F 区） | 全页 `accessibilityText` / `accessibilityGroup` / `accessibilityRole` **0 处** | 偏差 | ⚠ 整页读屏不可用 |

| 页面级无障碍 | 顶栏按钮、tab、日期箭头、榜单行、日历格、热力图格各自带描述（见 B–F 区） | 全页 `accessibilityText` / `accessibilityGroup` / `accessibilityRole` **0 处** | ⚠ 整页读屏不可用 |

### H. 文案逐条核对（上游 `values-zh-rCN/strings.xml` 原文 vs 本地硬编码）

> 原表表头：「位置 ｜ 上游（键名 / 原文 / 行号） ｜ 本地（文件:行号 + 原文） ｜ 结论」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 顶栏标题 | `read_record_overview`（`:112`）= 阅读总览 | `:447` 阅读总览 | — | ✓ |
| H-2 | 返回按钮 | 无文字，`TopBarNavigationButton` 只有图标（`:115`） | `:443` 返回（新增了文字） | 偏差 | ⚠* 本地多出上游没有的文案 |
| H-3 | 周期标签 ×5 | 上游硬编码 listOf 日/周/月/年/总（`:205-213`），非字符串资源 | `:356-360` 日/周/月/年/总 | — | ✓ 逐字一致 |
| H-4 | 日期·日 | `:255` 格式串 yyyy年M月d日 | `:425` `${year}年${month}月${day}日` | — | ✓ |
| H-5 | 日期·周 | `:258-264` 取当周周一到周日、`M.d - M.d` | `:427-433` 取周一起 6 天、`M.d - M.d` | — | ✓ 含分隔符 ` - ` |
| H-6 | 日期·月 | `:267` yyyy年M月 | `:435` `${year}年${month}月` | — | ✓ |
| H-7 | 日期·年 | `:268` yyyy年 | `:436` `${year}年` | — | ✓ |
| H-8 | 日期·总 | `:269` 空串（ALL 档整块不渲染） | `:466` ALL 档不渲染，`dateLabel` 不参与 | — | ✓ |
| H-9 | 柱状图标题 | `:70` 硬编码 阅读时长分布（非字符串资源） | `:98` 阅读时长 | 偏差 | ⚠ 少「分布」二字 |
| H-10 | 柱状图 Y 轴顶端 | `:89` `formatDuration(roundedMaxTime)` ⇒ `formatReadDuration` 天/时/分/秒四段全拼 | `:63-66` 与 `hourMinuteLabel` 同族，只到分钟 | 偏差 | ⚠ 顶端刻度单位不同（上游可出「1小时30分钟20秒」） |
| H-11 | 统计卡标题 | `reading_data` = 阅读数据（`:176`） | `:166` 阅读数据 | — | ✓ |
| H-12 | 统计格标签 ×5 | `reading_time` 阅读时间 / `reading_days` 阅读天数 / `total_read_books` 累计读过 / `finished_books` 读完书籍 / `reading_books` 在读书籍（`:165-174`） | `:146-152` 同五项、同顺序、逐字相同 | — | ✓ |
| H-13 | 阅读时间值格式 | `:149-163` 三档 when：`hours_minutes_format` %1$d小时%2$d分钟 / `whole_hours_format` %1$d小时 / `minutes_format` %1$d分钟 | `data/ReadRecordOverview.ets:127-134` `hourMinuteLabel`：小时且分钟>0 → X小时Y分钟；仅小时 → X小时；否则 → Y分钟 | — | ✓ **三档逐条等价**（本地函数注释未提对齐上游，但实现一致） |
| H-14 | 阅读天数格式 | `days_format` = %1$d天 | `:149` `${this.readingDays}天` | — | ✓ |
| H-15 | 书目三条格式 | `books_format` = %1$d本（复用三次） | `:150-152` `${n}本` ×3 | — | ✓ |
| H-16 | 热力图标题 | `reading_heatmap` = 阅读热力图（`:300`） | `:494` 阅读热力图 | — | ✓ |
| H-17 | 热力图图例·时长 | `less_count`（少(）+ `duration_unit`（长）+ ) ⇒ **少(长) / 多(长)**（`HeatmapCalendarComponents.kt:330`、`:344`） | `ReadRecordHeatmap.ets:181` `少${mode===1?(时长):(次)}`、`:187` 同 ⇒ **少(时长) / 多(时长)** | 偏差 | ⚠ 文案不同：上游「少(长)」，本地「少(时长)」 |
| H-18 | 热力图图例·次数 | 少(次) / 多(次)（`count_unit` = 次） | `:181` / `:187` mode≠1 时 `少(次) / 多(次)` | — | ✓ |
| H-19 | 热力图星期列 | `weekday_mon/tue/wed/thu/fri/sat/sun` = 一/二/三/四/五/六/日，仅偶数索引显示 ⇒ 一/三/五/日（`:95` 起） | `:138-145` 一/空/三/空/五/空/日（硬编码，非资源） | — | ✓ 显示结果相同 |
| H-20 | 榜单标题 | `reading_time_ranking` = 阅读时长榜（`:337`） | `:200` 阅读时长榜 | — | ✓ |
| H-21 | 榜单时长 | `:401` `formatDuration(book.readTime)` ⇒ 天/时/分/秒四段全拼 | `:214` `hourMinuteLabel(item.readTime)` ⇒ 只到分钟 | 偏差 | ⚠ 单位粒度不同：上游可显示秒 |
| H-22 | 日历标题 | `reading_calendar` = 读书日历（`:450`） | `:298` 读书日历 | — | ✓ |
| H-23 | 日历星期行 | `:456` 硬编码 listOf(日,一,二,三,四,五,六)，周日开头 | `:299` 周日开头的七项硬编码 | — | ✓ 逐字一致 |
| H-24 | 榜单行读屏 | `a11y_reading_ranking_item` = 第 %1$d 名，%2$s，%3$s，阅读时长 %4$s（`:353-359`） | 无对应文案 | 遗漏 | ⚠ 缺 |
| H-25 | 日历格读屏·有书 | `a11y_reading_calendar_day_with_book` = %1$s，阅读最多：%2$s，作者 %3$s（`:512-518`） | 无 | 遗漏 | ⚠ 缺 |
| H-26 | 日历格读屏·无记录 | `a11y_reading_calendar_day_empty` = %1$s，没有阅读记录（`:521`） | 无 | 遗漏 | ⚠ 缺 |
| H-27 | 箭头读屏 | `previous` = 上一个 / `next` = 下一个（`:238`、`:276` 作 contentDescription） | 无（`‹`、`›` 纯字符） | 遗漏 | ⚠ 缺 |
| H-28 | 本地独有文案 | — | `:443` 返回、（无其他） | 偏差 | ⚠* 仅一条，见上 |

| 本地独有文案 | — | `:443` 返回、（无其他） | ⚠* 仅一条，见上 |

---

## 三、后端对照

本节在原表是 **I. 计算口径**，按模板归后端（`data/ReadRecordOverview.ets` 对上游 `domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt`，与界面无关）；原表的分工说明照录在标题下。

### I. 计算口径（`data/ReadRecordOverview.ets` vs 上游 `GetReadRecordOverviewUseCase.kt`）

本页的分工与上游一样：「计算在数据层，页面只画」。本地 `:5` 注释自称「口径照抄上游 GetReadRecordOverviewUseCase.kt（176 行）」——**本节逐条核过，这个自述成立**，差异集中在性能与边界。

> 原表表头：「口径 ｜ 上游（行号 + 代码原文） ｜ 本地（`ReadRecordOverview.ets` 行号 + 代码原文） ｜ 结论」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 周期区间·日 | `getPeriodRange` `refDate to refDate` | `overviewPeriodRange` `[refDate, refDate]` | — | ✓ |
| I-2 | 周期区间·周 | `previousOrSame(DayOfWeek.MONDAY)` → `nextOrSame(SUNDAY)` | `weekday === 0 ? -6 : 1 - weekday`，起点 + 6 天 | — | ✓ 等价（周日归上周） |
| I-3 | 周期区间·月 | `firstDayOfMonth()` → `lastDayOfMonth()` | `new Date(y, m, 1)` → `new Date(y, m + 1, 0)` | — | ✓ |
| I-4 | 周期区间·年 | `firstDayOfYear()` → `lastDayOfYear()` | `new Date(y, 0, 1)` → `new Date(y, 11, 31)` | — | ✓ |
| I-5 | 周期区间·总 | `LocalDate.MIN to LocalDate.MAX` | `[1900-01-01, 2100-12-31]` | 偏差 | ⚠* 不是真无界：1900 前与 2100 后的脏数据会被过滤，正常数据无影响 |
| I-6 | 明细过滤 | `LocalDate.parse` 抛异常 → `false`（丢弃） | `inRange` → `parseDate` 返回 undefined → false；`parseDate` 额外校验回环（`getFullYear() !== year` 等） | — | ✓ 等价且更严 |
| I-7 | 阅读时间·总 | `if (period == ALL) latestRecords.sumOf { readTime } else filteredDetails.sumOf { readTime }` | `period === ALL ? latestRecords.reduce(...) : filteredDetails.reduce(...)` | — | ✓ |
| I-8 | 阅读天数 | `filteredDetails.map { it.date }.distinct().size` | `new Set(filteredDetails.map(i => i.date)).size` | — | ✓ |
| I-9 | 累计读过 | `filteredDetails.groupBy { bookName to bookAuthor }.size` | `periodBooks`（key 为 `书名 + 0x00 + 作者`）的 `size` | — | ✓ |
| I-10 | 在读书籍 | `shelfBooksMap.containsKey(key)`（`shelfBooksMap = latestRecords.associateBy`） | `shelfKeys`（来自 `latestRecords`）`has(key)` | — | ✓ |
| I-11 | 读完书籍 | `book.totalChapterNum > 0 && book.durChapterIndex >= book.totalChapterNum - 1 && book.durChapterPos != 0` | `book.totalChapterNum > 0 && book.durChapterIndex >= book.totalChapterNum - 1 && book.durChapterPos !== 0` | — | ✓ 三条件逐字相同 |
| I-12 | 排行榜 | `sortedByDescending { readTime }.take(10)` | `sort((l, r) => r.readTime - l.readTime)` + `slice(0, 10)` | — | ✓ 含 10 条上限（两边都有） |
| I-13 | 每天最读书 | 用**全部** `details`（不按周期过滤）`groupBy { date }` + `maxByOrNull { readTime }` | 用**全部** `details` + `readTime > previous` 严格大于 | 偏差 | ✓ 含平手取第一条的行为一致；本地不过滤非法日期（key 留着，日历按真实日期查不命中）⚠* |
| I-14 | 柱状图·总档 | `if (period == ALL) emptyList()` | `if (period !== ALL)` 才填 | — | ✓ |
| I-15 | 柱状图·年档 | 按 `firstDayOfMonth` 分组，从年初月循环到年末 ⇒ 12 个月末点 | `for (month = 0; month < 12)` 恒定 12 个、key 用 `yyyy-MM` | — | ✓ 点数与聚合一致（key 表示不同：上游 LocalDate、本地字符串） |
| I-16 | 柱状图·日/周/月 | 从 `startDate` 逐日 `plusDays(1)` 到 `endDate`，缺失补 0 | `while (cursor <= end)` 逐日，缺失补 0 | — | ✓ |
| I-17 | 热力图·时长 | `details.groupBy { date }.mapValues { sumOf { readTime } }`，parse 失败丢弃 | `for (item of details)` 累加，`parseDate` undefined 跳过 | — | ✓ |
| I-18 | 热力图·次数 | `mapValues { it.value.size }`（当天明细条数） | `allReadCounts.set(date, +1)` | — | ✓ |
| I-19 | 顶端刻度五档 | `ReadRecordCharts.kt:45-53` 不足 1 分钟 / 10 分钟内 1 分钟 / 1 小时内 5 分钟 / 12 小时内 1 小时 / 超出 4 小时 | `roundedMaxTime` 同样五档（`:137-145` 注释已引上游行号） | — | ✓ 逐档相同 |
| I-20 | 计算时机 | ViewModel 里算一次，UI 只读 state | 页面 `:403-406` 每次 build 重算，且同一 build 调 9 次（`:480`×1、`:481`、`:485-489`×5、`:497-498`×2、`:504`、`:514`） | 偏差 | ⚠ 上游一次 vs 本地 9 次全量遍历；`computeReadRecordOverview` 内部对每天再做一次全量扫描（`O(天数 × 明细数)`） |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A A 页面骨架 | 30 | 7 | 16 | 7 | 0 | 0 | 23.3% |
| B B 柱状图卡 | 25 | 7 | 9 | 9 | 0 | 0 | 28.0% |
| C C 统计格卡 | 16 | 9 | 4 | 3 | 0 | 0 | 56.3% |
| D D. 热力图卡 | 20 | 9 | 8 | 3 | 0 | 0 | 45.0% |
| E E. 时长榜卡 | 19 | 7 | 9 | 3 | 0 | 0 | 36.8% |
| F F. 读书日历卡 | 21 | 6 | 11 | 4 | 0 | 0 | 28.6% |
| G G. 交互 · 状态 · 导航 · 无障碍 | 22 | 6 | 12 | 4 | 0 | 0 | 27.3% |
| H H. 文案逐条核对 | 28 | 18 | 8 | 2 | 0 | 0 | 64.3% |
| I I. 计算口径 | 20 | 17 | 1 | 2 | 0 | 0 | 85.0% |
| **合计** | **201** | **86** | **78** | **37** | **0** | **0** | **42.8%** |

- 一致率 = `✓` ÷ 该区行数；合计 86/201 = 42.8%，与原表 J.1 的 42.8% 与 86/78/37 逐区一致。
- 三类形态：遗漏 16 / 自造 0 / 偏差 99 / 待确认 0；进 2.4 闸门（`⚠` + `⚠*` + `❓` + `🚫`）共 115 行。
- 原表 J 区自身的统计表与复查表不计入属性行，本表照此口径（合计 201 = A–I 九区）。

---

## 五、来源材料

### 5.1 本目录材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-readrecord.md`（332 行，本表前身） | 〇 读法 5 条；一 基线 7 行表 + 1 段；A–I 九区 4 列表 201 行；J 收口 5 小节 | 201 行全部进第二、三节（A–H 前端 181、I 后端 20），〇/一 进前两节，J 收口整体进 5.2 | 无删行；只补 `#` 与 `形态` 两列 |
| 2 | `readrecord-evidence-r1.md`（810 行） | 复核取证稿 | 0 行 | 原表未从中取行，本次不新增取材 |
| 3 | `readrecord-evidence.md`（10,505 行） | 首轮取证稿 | 0 行 | 同上 |
| 4 | `readrecord-impl-prompt.md`（1,071 行） | 实现任务书 | 0 行 | 同上 |
| 5 | `README.md`（22 行） | 目录说明 | 0 行 | 同上 |

### 5.2 原表沿革（原文照录）

原表第 J 节标题原文为 `## J. 收口`，以下整节照录，5 个小节标题降一级（`### J.x` → `#### J.x`），正文与表格一字未改。

#### J.1 统计（脚本 `_stat2.py` 按区统计结论列，2026-11-23）

| 区 | 属性行 | ✓ | ⚠ | ⚠* | ❓ | 🚫 |
| --- | --- | --- | --- | --- | --- | --- |
| A 页面骨架 | 30 | 7 | 16 | 7 | 0 | 0 |
| B 柱状图卡 | 25 | 7 | 9 | 9 | 0 | 0 |
| C 统计格卡 | 16 | 9 | 4 | 3 | 0 | 0 |
| D 热力图卡 | 20 | 9 | 8 | 3 | 0 | 0 |
| E 时长榜卡 | 19 | 7 | 9 | 3 | 0 | 0 |
| F 读书日历卡 | 21 | 6 | 11 | 4 | 0 | 0 |
| G 交互状态导航无障碍 | 22 | 6 | 12 | 4 | 0 | 0 |
| H 文案 | 28 | 18 | 8 | 2 | 0 | 0 |
| I 计算口径 | 20 | 17 | 1 | 2 | 0 | 0 |
| **合计** | **201** | **86** | **78** | **37** | **0** | **0** |

一致率 42.8%，差异行 115 / 201 = 57.2%。❓ 归零（唯一一条封面圆角已实测定死为 ✓），🚫 归零（本页没有任何一条以「平台无此 API」结案：凡上游有而本地没有的，一律记 ⚠，因为那都是没做，不是做不到）。（本表数字由 `_stat2.py` 在 J 区落盘前跑出；J 区自身的统计表与复查表不计入属性行，故此后重跑脚本会多出 J 区那几行，A–I 九区数字不变。）

#### J.2 六条结构性结论

1. **计算层是整页最扎实的部分**：`ReadRecordOverview.ets` 20 条口径里 17 条与上游逐字相同（含读完书籍三条件、总档改用汇总、顶端刻度五档、排行 10 条上限）。真正的差异只有计算时机——页面每帧重算 9 次，而上游在 ViewModel 里算一次。
2. **五张卡片全部绕开了本仓共享组件**：不用 `GlassCard`（所以圆角硬编码 16、不读 `themeCardRadius`、无 border 与 shadow、不响应容器透明度）、不用 `AppTabRow`（周期选择器自拼）、不用 `AppTopBar`（顶栏手画）、五处卡片标题全无 20dp 图标。主题与形状设置改了，本页不变。
3. **无障碍整页为零**：`accessibilityText` / `accessibilityGroup` / `accessibilityRole` 全页 0 处；上游在榜单行、42 个日历格、热力图每格、返回与日期箭头处都有 `contentDescription`（含三条现成中文文案）。这是本页投入最小、收益最大的一块。
4. **私密阅读记录保护整条缺失**（E 区）：上游对私密书在榜单上清空书名、作者、时长三行文字，封面走模糊，读屏描述也置空；本地原样显示。这是本页唯一的功能级缺口，不只是视觉差异。
5. **四处动画全部缺失**：柱高 `tween(320, delay index*20)`（B）、数值 `AnimatedContent`（C）、日期 `AnimatedContent`（G）、顶栏折叠（G）。本地都是硬跳。
6. **三条文案真错**：柱状图标题少「分布」（H）、热力图图例本地「少(时长)」而上游拼出的是「少(长)」（H）、日历日号由居中变左上角（F）。

#### J.3 待确认（0 条）

开工时留的两条已全部定死：E 区封面圆角（实测 `CoilBookCover.kt:275-279` 的 `radius: Dp = 4.dp`，与本地 `cornerRadius: 4` 逐字相同 → ✓）；A 区卡片圆角（实测本页不读 `themeCardRadius` → 定性为 ⚠）。

#### J.4 复查记录（写完各区后回源核出并已改的 6 处）

| 位置 | 原判 | 实测 |
| --- | --- | --- |
| A 卡片圆角 | 以为本页读了 `themeCardRadius` | 全仓 19 文件读该键，本页不在其中 → 改为硬编码 ⚠ |
| C 数值字号 | 初写上游 20 | `ReadRecordStats.kt:102` 是 `titleLarge` = 22 → 改 22 |
| E 封面圆角 | 记 ❓ 未核 | `CoilBookCover.kt:275-279` 的 `radius = 4.dp` → 改 ✓ |
| H 统计卡时长 | 初判本地只到分钟 = 差异 | 上游统计卡用 `hourMinuteDuration` 三档，与本地 `hourMinuteLabel` 逐档等价 → 改 ✓；差异只在榜单与柱状图纵轴用 `formatDuration` |
| H 热力图图例 | 初判本地自造文案 | 上游是 `less_count`（少() 加 `duration_unit`（长）加 ) = 少(长) → 定性为文案不同 |
| G 重算次数 | 初写 6 次 | 实测 `overview()` 在 build 内被调 9 次 → 改 9 |

#### J.5 没做的事

- **没连设备**：全部结论来自两侧源码与 `values-zh-rCN/strings.xml`，没有一条来自运行时。深色主题对比度、动画观感、触摸热区手感均未验。
- **不覆盖明细页**：上游 `ReadRecordScreen.kt`（1663 行：多模式列表、搜索、选择、删除、合并）本地无对应页，属另一件事（见一基线表第 2 行）。
- **上游封面组件只核了半径默认值**：`CoilBookCover`（275 行起）与 `PrivateLockedCover` 的加载态、占位、模糊实现未逐行核。
- **仓库零改动**：本轮只写 `N:/HarmonyProjects/tmp/readrecord-uicheck/`，没碰 `legado-with-md3-harmonyos` 任何文件。
