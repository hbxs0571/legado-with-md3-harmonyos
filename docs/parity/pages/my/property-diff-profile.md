# 「我的」页 · 逐属性对照表

> 对照双方：上游 `legado-with-MD3`（`app/src/main/java/io/legado/app/ui/main/my/`）与本地 `legado-with-md3-harmonyos`（`entry/src/main/ets/pages/ProfilePage.ets`）。
> 本表只记录事实，不改代码。行号是 2026-11-23 的实测值，**本地 `ProfilePage.ets` 与 `pages/Index.ets` 正被并行会话改动，行号可能漂**。
> 取材：原表 `docs/parity/pages/my/property-diff-profile.md`（260 行）逐行搬迁——A–G 区进第二节、H 收口节进 5.2；本次未重开源码核对。

## 〇、读法

原表「读法」的口径照录，未改一字：

| 项 | 口径 |
| --- | --- |
| 结论符号 | `✓` 一致 ｜ `⚠` 真差距 ｜ `⚠*` 轻微差异（数值或实现不同、可感知度低） ｜ `❓` 待确认（查到一半拿不准或需上机定） ｜ `🚫` 平台无此 API：**仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用**；给不出行号的一律写 `⚠`（本地没做）。「未移植」不等于「平台做不到」 |
| 粒度 | 一行只放一个**用户可感知**的属性。合并写「整体一致」是本表要避免的错 |
| 上游原文 | 只摘关键片段，不抄整函数；完整行号随时可回原文件看 |
| 本地原文 | 同上；`ProfilePage.ets` 只有 142 行，绝大多数行号稳定 |

本表按模板补齐 `形态` 列；符号口径统一如下（与 `CATALOG-TEMPLATE.md` 一致）：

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

`形态` 由 `结论` 推导：`✓`→`—`、`⚠`/`⚠*`→`偏差`、`❓`→`待确认`、`🚫`→`遗漏`。原结论为 `⚠`、而本地列明确写「无 / 全仓无」且缺的是存在物本身的 4 行（B-15、C-9、F-9、G-22）记 `遗漏`，其余 `⚠`/`⚠*` 记 `偏差`——本表无「自造」行，因为原表没有「本地多出来」的登记。

---

## 一、基线

```bash
# 上游：ui/main/my/ 只有两个文件
wc -l app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt        # 304
wc -l app/src/main/java/io/legado/app/ui/main/my/MyViewModel.kt     # 101
# 本地：我的页是独立页面，302 行 ProfileSubPages 里的都是它的子页
wc -l entry/src/main/ets/pages/ProfilePage.ets                     # 142
```

上游这一页由 `MyScreen.kt:111` 的 `MyScreen` 加 `:255` 的 `WebServiceSettingBlock` 两块组成，行数 304 vs 142 —— 差的不是行数，是本地把「Web 服务」做成了静态占位。

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/main/my/` 两个文件：`MyScreen.kt`（304 行）、`MyViewModel.kt`（101 行） | `entry/src/main/ets/pages/ProfilePage.ets`（142 行） |
| 同批文件 | 本页只 `MyScreen.kt:111` 的 `MyScreen` + `:255` 的 `WebServiceSettingBlock` | 子页全在 `ProfileSubPages.ets`（7,929 行），**不在本表范围** |
| 基线 | 行号 2026-11-23 实测；原表未记 commit | 同左（`ProfilePage.ets`、`pages/Index.ets` 并行改动中） |
| 汇总范围 | A–G 七区 + G.1 | 前端 129 行（A 12 / B 19 / C 18 / D 19 / E 18 / F 18 / G 23 + G.1 2）；后端 0 行 |

---

## 二、前端对照

### A. 页面骨架

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 页面容器 | `MyScreen.kt:119` `AppScaffold(modifier = Modifier.nestedScroll(...), contentWindowInsets = WindowInsets.systemBars.only(Horizontal + Top), topBar = {...})` | `ProfilePage.ets:31` `Column() { AppTopBar(...) ; Scroll(...) }`（无 Scaffold 概念） | 偏差 | `⚠*` 平台形态差异，结果等价 |
| A-2 | 顶栏标题 | `MyScreen.kt:125` `title = stringResource(R.string.my)` | `ProfilePage.ets:33` `title: '我的'`（硬编码） | 偏差 | `⚠*` 文案等价，来源不同 |
| A-3 | 顶栏动作 | `MyScreen.kt:126` `actions = {}` | 无 `actions` 传参 | — | `✓` 两边都没有动作 |
| A-4 | 顶栏形态 | `MyScreen.kt:124` `GlassMediumFlexibleTopAppBar(...)`（Glass 族 + Medium 折叠） | `ProfilePage.ets:32-35` `AppTopBar({ title, collapsed })`（本地按 M3 MediumTopAppBar 实现，447 行） | 偏差 | `⚠` 族不同：上游是 Glass 玻璃材质顶栏，本地是 M3 实色顶栏 |
| A-5 | 折叠驱动 | `MyScreen.kt:120` `Modifier.nestedScroll(scrollBehavior.nestedScrollConnection)`，由 M3 连续 `collapsedFraction` 驱动 | `ProfilePage.ets:85-93` 自算 `Math.abs(yOffset) > 70` 得布尔值，`animateTo({ curve: curves.springMotion(0.35, 0.86) })` | 偏差 | `⚠` 本地是布尔两态 + 弹簧补间；上游是滚动位移直接映射的连续折叠 |
| A-6 | 折叠阈值 | 由 M3 `heightOffsetLimit` 决定（`AppTopBar` 高度差，本地未引该机制） | `ProfilePage.ets:86` 硬编码 `> 70` | 偏差 | `⚠*` 阈值来源不同；本地 `UiTokens.ets` 已有 `HEADER_COLLAPSE_THRESHOLD = 70`（本项目多数页面已改引常量，**本页仍写死**） |
| A-7 | 滚动容器 | `MyScreen.kt:134` `Column(...).verticalScroll(rememberScrollState())` | `ProfilePage.ets:36` `Scroll(this.profileScroller)` + `:85` `scrollBar(BarState.Off)` | — | `✓` 语义等价 |
| A-8 | 上拉回弹 | Compose 默认 overscroll（`AppScaffold` 未覆写） | `ProfilePage.ets:85` `edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | — | `✓` 按本项目 2026-11-17 收窄口径，页面级保留 Spring 且显式关掉「不满一屏也弹」 |
| A-9 | 内容左右边距与顶部留白 | `MyScreen.kt:136-139` `adaptiveContentPadding(top = ..., bottom = 120.dp)` → `ui/theme/AdaptivePadding.kt:61-73` 两参版：`horizontal = miuix ? 12 : 16`、`adjustedTop = miuix ? top + 12 : top + 16` | `ProfilePage.ets:84` `.padding({ left: 16, right: 16, bottom: 120 })` | 偏差 | `⚠` 左右：上游 M3 引擎 16dp、本地 16vp，一致。**顶部：上游在 `padding.calculateTopPadding()` 之上再加 16dp，本地没有这一层** —— 本地顶栏与第一张卡之间比上游少约 16vp（原判 `❓`，已读 `AdaptivePadding.kt` 消解） |
| A-10 | 内容底部留白 | `MyScreen.kt:138` `bottom = 120.dp` | `ProfilePage.ets:84` `bottom: 120` | — | `✓` 一致 |
| A-11 | 页面背景 | 上游 `AppScaffold` 默认容器背景（主题 appBackground） | `ProfilePage.ets:94` `themeAppBackground.length > 0 ? Color.Transparent : (themePureBlack ? '#000000' : themeColorSurfacePrimary)` | 偏差 | `⚠*` 本地额外处理「纯黑」与自定义背景图 |
| A-12 | 页面最小高度 | 上游 Column `fillMaxSize()` + scroll | `ProfilePage.ets:84` `.constraintSize({ minHeight: '100%' })` | — | `✓` 等价 |

| 页面最小高度 | 上游 Column `fillMaxSize()` + scroll | `ProfilePage.ets:84` `.constraintSize({ minHeight: '100%' })` | `✓` 等价 |

### B. Web 服务块（第一组，`title = ""`）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 组容器 | `MyScreen.kt:142-152` `SplicedColumnGroup(title = "") { WebServiceSettingBlock(...) }`；组自身 `SplicedColumnGroup.kt:81` `Column(modifier.padding(top = 8.dp, bottom = 8.dp))` | `ProfilePage.ets:38-64` 自绘 `Column {...}.borderRadius(14).margin({ bottom: 13 })`，没有用本地已有的 `components/ThemeGroupColumn.ets` | 偏差 | `⚠` 未复用分组容器；上下外边距 8+8 vs 单边 13，圆角 16 vs 14 |
| B-2 | 组背景 | `SplicedColumnGroup.kt:122-126` `Spacer(matchParentSize().appContainerBackground(AppContainerBackgroundType.Large))` | `ProfilePage.ets:64` `backgroundColor(themeAppBackground 有图 ? Transparent : (themePureBlack ? '#121212' : themeColorSurfaceElevated))` | 偏差 | `⚠` 色位不同：上游取「容器背景 Large」，本地取 `surfaceElevated` |
| B-3 | 组背景图 | 无此能力 | `ProfilePage.ets:64` `.backgroundImage(themeItemBackground.length > 0 ? file://... : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)` | 偏差 | `⚠*` 本地扩展（主题自定义背景图），上游无 |
| B-4 | 开关行整体 | `MyScreen.kt:261-271` `SwitchSettingItem(title = ..., description = ..., imageVector = ..., checked = uiState.isWebServiceRun, onCheckedChange = { onToggleWebService() })` | `ProfilePage.ets:39-49` 自绘 `Row() { Stack(AppGlyph) ; Column(Text ×2) ; UiSwitchControl }` | 偏差 | `⚠` 结构自绘，没有走本地设置行组件 |
| B-5 | 开关行标题 | `MyScreen.kt:262` `title = stringResource(R.string.web_service)` | `ProfilePage.ets:42` `Text('Web 服务')`（硬编码中文） | 偏差 | `⚠*` 文案等价、来源不同 |
| B-6 | 开关行描述 | `MyScreen.kt:263-267` `description = if (uiState.isWebServiceRun) uiState.webServiceAddress else stringResource(R.string.web_service_desc)` | `ProfilePage.ets:43` `Text('用浏览器写源或看书')`（常量，不随状态变） | 偏差 | `⚠` 真差距：上游运行时把描述换成**服务地址**，本地永远是同一句 |
| B-7 | 开关行描述字级 | `SettingItem.kt:127-132` `AppText(style = LegadoTheme.typography.bodySmallEmphasized, color = onSurface.copy(alpha = 0.7f))` | `ProfilePage.ets:43` `fontSize(PROFILE_ROW_DETAIL_SIZE)`（12）+ `fontColor('#AEB0BA')` + `margin({ top: 4 })` | 偏差 | `⚠*` 字号同为 12，但上游是 Emphasized（Medium 字重）且颜色来自主题 70% alpha；本地 Normal 字重 + 硬编码灰 |
| B-8 | 开关行图标 | `MyScreen.kt:268` `imageVector = Icons.Default.Web` → `SettingItem.kt:116-120` `Icon(imageVector, tint = onSurfaceVariant)`（默认 24dp） | `ProfilePage.ets:40` `AppGlyph({ name: 'profileWeb', tint: '#C5C7D0', glyphSize: 20 })` 外套 `Stack().width(26).height(26)` | 偏差 | `⚠` 图标 20 vs 24；容 26×26；tint 硬编码 `#C5C7D0`（上游取 `onSurfaceVariant`） |
| B-9 | 开关控件 | `SwitchSettingItem.kt:52-58` `AdaptiveSwitch(checked = checked, onCheckedChange = ..., includeStateSemantics = false)`（M3 Switch） | `ProfilePage.ets:45-48` `UiSwitchControl({ checked: false, onChange: (_enabled) => ... })`（本地自绘，`UiSwitchControl.ets:5-6` 轨道 52×32） | — | `✓` 尺寸与形态对齐（52×32 = M3 Expressive Switch 规格） |
| B-10 | 开关状态 | `MyViewModel.kt:21` `MyUiState.isWebServiceRun = false`，`MyViewModel.kt:60` 初值取 `WebService.isRun`，`:70-80` 订阅 `EventBus.WEB_SERVICE` 实时更新 | `ProfilePage.ets:46` `checked: false`（字面量） | 偏差 | `⚠` 真差距：本地状态恒为关，没有数据源 |
| B-11 | 开关行为 | `MyViewModel.kt:86-95` `if (isRun) WebService.stop(context) else if (LocalNetworkAccess.isGranted) WebService.start else emit(RequestLocalNetworkPermission)`；拒绝授权时 `MyScreen.kt:84-88` Toast `web_service_local_network_permission_denied` | `ProfilePage.ets:47` `onUnavailableAction('Web 服务尚未迁移')` | 偏差 | `⚠` 真差距：本地只弹提示 |
| B-12 | 按钮行显隐 | `MyScreen.kt:273-277` `AnimatedVisibility(visible = uiState.isWebServiceRun, enter = expandVertically(), exit = shrinkVertically())` | `ProfilePage.ets:50-63` 无条件渲染（无 `if`、无过渡） | 偏差 | `⚠` 真差距：本地按钮行**常驻**，上游只在服务运行时出现，且带纵向展开/收起动画 |
| B-13 | 按钮行内边距 | `MyScreen.kt:280-281` `padding(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 12.dp)` | `ProfilePage.ets:63` `.padding({ left: 10, right: 10, bottom: 8 })` | 偏差 | `⚠` 6 个数全不同（左/右 10 vs 16，上 0 vs 12，下 8 vs 12） |
| B-14 | 按钮行排列 | `MyScreen.kt:282` `horizontalArrangement = Arrangement.End` | `ProfilePage.ets:62` `.justifyContent(FlexAlign.End)` | — | `✓` 右对齐一致 |
| B-15 | 两按钮间距 | `MyScreen.kt:292` `Spacer(modifier = Modifier.width(12.dp))` | 无（两个 `Row` 紧邻） | 遗漏 | `⚠` 缺 12vp 间距 |
| B-16 | 按钮组件 | `MyScreen.kt:284-290` `SmallPlainButton(icon = Icons.Default.ContentCopy, text = stringResource(R.string.copy_url))`、`:294-300` `(icon = OpenInBrowser, text = open_in_browser)`；`SmallPlainButton.kt:14` 高 32dp、`:13` 图标 18dp、`:35` `SmallButtonShape`、`:43` `labelMedium`、`:45` `padding(horizontal = 8, vertical = 4)`、`:46` `spacing = 4`、`:34` `enforceMinimumInteractiveSize = false` | `ProfilePage.ets:52-61` 自绘 `Row { AppGlyph(glyphSize: 16) ; Text(BODY_SMALL).margin({ left: 6 }) }.padding({ left: 12, right: 12, top: 8, bottom: 8 })` | 偏差 | `⚠` 图标 16 vs 18、字级 `BODY_SMALL` vs `labelMedium`、内外边距不同、无 32dp 最小高度与胶囊形 |
| B-17 | 按钮图标 | `MyScreen.kt:288` `Icons.Default.ContentCopy` / `:298` `Icons.Default.OpenInBrowser` | `ProfilePage.ets:53` `'profileContentPaste'` / `:58` `'web'` | 偏差 | `⚠` 两个都不对：一个是粘贴板（ContentPaste）、一个是 960 网格的网页图形。逐个 path 实测见 E 区 |
| B-18 | 按钮点击 | `MyScreen.kt:286` `onNavigate(PrefClickEvent.CopyUrl(uiState.webServiceAddress))`、`:296` `OpenUrl(...)`（真动作） | `ProfilePage.ets:56` / `:61` 都是 `onUnavailableAction('Web 服务尚未迁移')` | 偏差 | `⚠` 真差距：两个按钮都没有动作 |
| B-19 | 按钮可点区域 | `SmallPlainButton` 32dp 高、`enforceMinimumInteractiveSize = false`（不强制 48dp） | 内容撑高（8+16+8 = 32vp 左右） | — | `✓` 高度恰好接近，但本地由内容撑出而非固定 |

| 按钮可点区域 | `SmallPlainButton` 32dp 高、`enforceMinimumInteractiveSize = false`（不强制 48dp） | 内容撑高（8+16+8 = 32vp 左右） | `✓` 高度恰好接近，但本地由内容撑出而非固定 |

### C. 组标题与两个分组（`rule_segment` / `other`）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 第一组标题文案 | `MyScreen.kt:155` `SplicedColumnGroup(title = stringResource(R.string.rule_segment))`；`values-zh-rCN/strings.xml:2052` `规则` | `ProfilePage.ets:65` `Text('规则')` | — | `✓` 文案一致；本地硬编码 |
| C-2 | 第二组标题文案 | `MyScreen.kt:194` `title = stringResource(R.string.other)`；`values-zh-rCN/strings.xml:974` `其它` | `ProfilePage.ets:73` `Text('其它')` | — | `✓` 文案一致；本地硬编码 |
| C-3 | 组标题字级 | `SplicedColumnGroup.kt:83-86` `AdaptiveTitle(text = title, ...)` → `SmallTitle.kt:26-29` `Text(style = LegadoTheme.typography.labelLarge)`（M3 labelLarge = 14sp / Normal） | `ProfilePage.ets:65` `fontSize(PROFILE_SECTION_TITLE_SIZE)` = 14（`ProfileUiMetrics.ets:4`） | — | `✓` 字号与字重一致 |
| C-4 | 组标题颜色 | `SmallTitle.kt:29` `color = MaterialTheme.colorScheme.primary` | `ProfilePage.ets:65` `fontColor(this.themeColorAccent)` | — | `✓` 取色位等价 |
| C-5 | 组标题左缩进 | `SplicedColumnGroup.kt:85` `Modifier.padding(start = 16.dp, bottom = 8.dp)` | `ProfilePage.ets:65` `.margin({ left: 12, bottom: 8 })` | 偏差 | `⚠` 12 vs 16 |
| C-6 | 组标题上边距 | 上游由组自身 `padding(top = 8.dp)` 提供（`SplicedColumnGroup.kt:81`），标题本身无 top | 第一组无标题；第二组 `ProfilePage.ets:73` `.margin({ top: 16, bottom: 8 })` | 偏差 | `⚠` 第二组多 16vp；上游两组都是「组 top 8 + 标题 bottom 8」 |
| C-7 | 组竖直外边距 | `SplicedColumnGroup.kt:81` 每组 `Column(padding(top = 8.dp, bottom = 8.dp))` → 组间 16dp | 第一组 `ProfilePage.ets:64` `.margin({ bottom: 13 })`；第二/三组无 margin | 偏差 | `⚠` 13 这个数值上游不存在，且第二组与第三组之间没有显式间距（靠标题 top 16 撑） |
| C-8 | 组容器圆角 | `SplicedColumnGroup.kt:50-54` `disableSplicedColumnGroupCornerRadius → 0.dp` / `overrideBaseCardCornerRadius → baseCardCornerRadius.dp` / `else → 16.dp` | `ProfilePage.ets:72` / `:83` `.borderRadius(14)` | 偏差 | `⚠` 14 vs 16；本地未接主题的三个覆盖开关 |
| C-9 | 组内行间距 | `SplicedColumnGroup.kt:129` `verticalArrangement = Arrangement.spacedBy(2.dp)` | 无（`ProfilePage.ets:66-72`、`:74-83` 行直接相邻） | 遗漏 | `⚠` 缺 2vp |
| C-10 | 规则组行数与顺序 | `MyScreen.kt:157-190` 5 行：book_source_manage / replace_purify / txt_toc_rule / dict_rule / highlight_tag_config | `ProfilePage.ets:67-71` 5 行：书源管理 / 替换净化 / TXT 目录规则 / 字典规则 / 标签规则 | — | `✓` 行数、顺序、文案全部一致 |
| C-11 | 其它组行数与顺序 | `MyScreen.kt:196-247` 8 行：ai_chat / setting / bookmark / read_record / cache_management / file_manage / about / exit | `ProfilePage.ets:75-82` 8 行：AI 对话 / 设置 / 书签 / 阅读记录 / 缓存管理 / 文件管理 / 关于 / 退出 | — | `✓` 行数、顺序、文案全部一致 |
| C-12 | 书源管理描述文案 | `MyScreen.kt:159` `description = stringResource(R.string.book_source_manage_desc)`；`values-zh-rCN/strings.xml:98` `新建 • 导入 • 编辑或管理书源` | `ProfilePage.ets:67` `detail: '新建 · 导入 · 编辑或管理书源'` | 偏差 | `⚠*` 分隔符不同：上游 `•`(U+2022)，本地 `·`(U+00B7)，两侧空格一致 |
| C-13 | 其余 7 行是否有描述 | `MyScreen.kt:167-247` 只传 `title` / `imageVector` / `onClick`，不传 `description` → `SettingItem.kt:124` `if (description != null \|\| option != null)` 不渲染 supportingContent | `ProfilePage.ets:68-71`、`:75-82` `detail: ''`，`:132` `if (this.detail.length > 0)` 不渲染 | — | `✓` 逻辑等价 |
| C-14 | 行间分隔线触发条件 | `ClickableSettingItem.kt:28` `SplicedColumnDivider()` → `SplicedColumnGroup.kt:143` `if (groupState.enableItemDivider && groupState.currentIndex() > 0)` | `ProfilePage.ets:136` `if (!this.last) { Row().height(1) ... }`（恒画，只有末行例外） | 偏差 | `⚠` 上游由主题开关 `enableItemDivider` 决定有无，本地无条件绘制 |
| C-15 | 分隔线形状 | `SettingItemDivider.kt:41-45` `Box(fillMaxWidth(lengthPercent).height(thickness).clip(CircleShape).background(dividerColor))`，外层 `contentAlignment = Center` | `ProfilePage.ets:136` `Row().height(1).width('100%')...margin({ left: 48, right: 14 })` | 偏差 | `⚠` 上游是**居中 + 按百分比收窄 + 圆角**，本地是**左右不等距缩进 + 直角 + 固定 1vp** |
| C-16 | 分隔线尺寸来源 | `SettingItemDivider.kt:29-30` `itemDividerWidth.dp` / `itemDividerLength / 100f`（主题可调） | `ProfilePage.ets:136` 高 1、左右 48/14 字面量 | 偏差 | `⚠` 不可调 |
| C-17 | 分隔线颜色 | `SettingItemDivider.kt:31-35` `itemDividerColor != 0 ? Color(itemDividerColor) : Color.Gray.copy(alpha = 0.3f)` | `ProfilePage.ets:136` `themeAppBackground 有图 ? Transparent : (themePureBlack ? '#000000' : themeColorSurfacePrimary)` | 偏差 | `⚠` 色源不同（本地用背景色位扮分隔线） |
| C-18 | 末行不画线 | 由 index 机制天然成立（最后一行后面没有下一项调用 `SplicedColumnDivider()`） | `ProfilePage.ets:82` / `:71` `last: true` 显式跳过 | — | `✓` 结果等价，实现方式不同 |

| 末行不画线 | 由 index 机制天然成立（最后一行后面没有下一项调用 `SplicedColumnDivider()`） | `ProfilePage.ets:82` / `:71` `last: true` 显式跳过 | `✓` 结果等价，实现方式不同 |

### D. 行体（`ProfileRow` vs `ClickableSettingItem` → `SettingItem`）

> 上游行经两层：`ClickableSettingItem`（`ClickableSettingItem.kt:17-55`）选引擎；M3 引擎走 `SettingItem`（`SettingItem.kt:48-195`），miuix 引擎走 `ArrowPreference`。本地只有一套自绘 `ProfileRow`（`ProfilePage.ets:99-139`）。下面按 M3 引擎比。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 行是否独立卡片 | `SettingItem.kt:73-80` `SettingCard(modifier.fillMaxWidth(), cornerRadius = 4.dp, colors = CardDefaults.cardColors(containerColor = color ?: MaterialTheme.colorScheme.surfaceContainerLow))` | `ProfilePage.ets:127-137` 只有 `Column { Row {...}; divider }`，无卡片、无圆角、无 `surfaceContainerLow` | 偏差 | `⚠` 真差距：上游每行是 4vp 圆角的独立卡，本地是透明行 + 线 |
| D-2 | 行高（单行） | M3 `ListItem` 默认 `minHeight` 56dp（`SettingItem.kt:82` 未覆写 containerColor 之外的任何尺寸） | `ProfilePage.ets:135` `.padding({ left: 14, right: 14, top: PROFILE_ROW_VERTICAL_PADDING(8), bottom: 8 })` + 图标容器 34 → 行高约 50vp | 偏差 | `⚠` 50 vs 56 |
| D-3 | 行高（双行） | M3 `ListItem` 双行默认 72dp | 本地双行由 34 高图标撑 → 仍约 50vp | 偏差 | `⚠` 上游双行会变高，本地不变 |
| D-4 | 左右内边距 | M3 `ListItem` 默认 `contentPadding`（16dp 起） | `ProfilePage.ets:135` `left: 14, right: 14` | 偏差 | `⚠` 14 vs 16 |
| D-5 | 标题字级 | `SettingItem.kt:171-174` `AppText(text = title, style = LegadoTheme.typography.titleMedium)`（M3 titleMedium = 16sp / **Medium(500)**） | `ProfilePage.ets:131` `Text(this.title).fontSize(PROFILE_ROW_TITLE_SIZE)` = 16（无 `fontWeight`，默认 **Normal(400)**） | 偏差 | `⚠` 字号一致、**字重差一档**：上游 Medium，本地 Normal |
| D-6 | 标题颜色 | 未指定 → `AppText` 默认 `onSurface` | `ProfilePage.ets:131` `fontColor(this.themeColorTextSecondary)` | 偏差 | `⚠` 本地取「次级文字」色位；上游是正文色 `onSurface` |
| D-7 | 描述字级 | `SettingItem.kt:128-132` `AppText(style = bodySmallEmphasized)`（12sp / **Medium**） | `ProfilePage.ets:132` `fontSize(PROFILE_ROW_DETAIL_SIZE)` = 12（Normal） | 偏差 | `⚠` 字重差一档（同标题） |
| D-8 | 描述颜色 | `SettingItem.kt:131` `MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)` | `ProfilePage.ets:132` `fontColor(this.themeColorTextTertiary)` | 偏差 | `⚠` 上游是正文色 70% alpha，本地取三级文字色位 |
| D-9 | 标题-描述间距 | `SettingItem.kt:126` `Column(verticalArrangement = Arrangement.spacedBy(2.dp))` | `ProfilePage.ets:132` `.margin({ top: 4 })` | 偏差 | `⚠` 2 vs 4 |
| D-10 | 描述与选项间距 | 同 `spacedBy(2.dp)`（本页无 option，不适用） | 不适用 | — | `✓` 两边都没用到 option |
| D-11 | 图标尺寸 | `SettingItem.kt:116-120` `Icon(imageVector, tint = onSurfaceVariant)`，未指定 size → M3 默认 **24dp** | `ProfilePage.ets:129` `Stack { AppGlyph(glyphSize: 20) }.width(34).height(34)` | 偏差 | `⚠` 图形 20 vs 24；外层容器 34×34 |
| D-12 | 图标颜色 | `SettingItem.kt:119` `tint = MaterialTheme.colorScheme.onSurfaceVariant` | `ProfilePage.ets:129` `tint: '#C5C7D0'`（硬编码） | 偏差 | `⚠` 硬编码灰，不随主题变 |
| D-13 | 图标与文字间距 | M3 `ListItem` 默认 leading 与正文间距（`ListItemDefaults` 内建） | `ProfilePage.ets:128-133` `Row` 内无 `margin`/`space`，图标容器紧贴 Column | 偏差 | `⚠` 本地无间距；上游有默认间距 |
| D-14 | 尾随图标 | `ClickableSettingItem.kt:44-50` `trailingContent = { Icon(Icons.Default.ChevronRight, tint = MaterialTheme.colorScheme.onSurfaceVariant) }`（默认 24dp） | `ProfilePage.ets:134` `Image($r('app.media.reader_next')).width(16).height(16).fillColor('#AEB0BA')` | 偏差 | `⚠` 16 vs 24；用位图资源 + 硬编码色，未走 `AppGlyph` 体系 |
| D-15 | 尾随是否有内容描述 | `contentDescription = null`（纯装饰，读屏跳过） | `Image` 无 `accessibilityText`/`accessibilityLevel` | — | `✓` 两边都不读 |
| D-16 | 点击语义 | `SettingItem.kt:84-106` `semantics(mergeDescendants = true)` + `combinedClickable(enabled, role = semanticRole, onClick, onLongClick)` | `ProfilePage.ets:137` `.onClick(() => this.onSelect())` | 偏差 | `⚠` 本地缺无障碍合并与 role；长按未接（上游支持 `onLongClick`，本页上游没传 → 实际无长按） |
| D-17 | 点击热区 | 整行（`ListItem` 的 `combinedClickable`） | 整行（`Column` 上 `.onClick`） | — | `✓` |
| D-18 | 行内容是否受图标名分派 | 图标由调用方逐个传 `imageVector`（`MyScreen.kt:160` 等） | `ProfilePage.ets:110-125` `getGlyphName()` 用**中文标题字符串** if-else 分派，兜底 `'book'` | 偏差 | `⚠` 结构性差异：本地改一个行标题就会连带换掉图标；上游图标与文案各自独立 |
| D-19 | 行标题来源 | 每行 `stringResource(R.string.xxx)` | `ProfilePage.ets:67-82` 硬编码中文字面量 13 处 | 偏差 | `⚠*` 文案一致、来源不同（无 i18n 能力） |

| 行标题来源 | 每行 `stringResource(R.string.xxx)` | `ProfilePage.ets:67-82` 硬编码中文字面量 13 处 | `⚠*` 文案一致、来源不同（无 i18n 能力） |

### E. 图标映射（14 行图标 + 2 个按钮图标）

> 上游是 Material Icons Extended（代码里生成的 vector，`Icons.Default.*` / `Icons.AutoMirrored.Filled.*`）；本地是 `components/AppGlyph.ets` 里 84 个名字映射到 `entry/src/main/resources/base/media/*.svg`。**形状怎么定的**：本地 svg 有来源注释的（「源自 AndroidX Compose Material Icons Filled.X」）按注释 + path 判；无注释的（如 `profile_content_paste.svg`）按 path 与 Material 24 网格标准图形比。上游 vector 在编译产物里、不在源码，所以「等价」的含义是「同一图形的 24dp 标准 path」，不是编译产物逐点比对。

> 原表表头：首列「行」，上游「上游（行号 + 图标）」，本地「本地（`ProfilePage.ets` 分派 + 资源名）」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | Web 服务 | `MyScreen.kt:268` `Icons.Default.Web` | `ProfilePage.ets:40` `'profileWeb'` → `AppGlyph.ets:83` `app.media.profile_web` | — | `✓` 语义一致；svg 注释自证 `Filled.Web`，形状同族 |
| E-2 | 书源管理 | `MyScreen.kt:160` `Icons.Default.Source` | `:111` `'profileSource'` → `AppGlyph.ets:85` `profile_source` | — | `✓` |
| E-3 | 替换净化 | `MyScreen.kt:169` `Icons.Default.FindReplace` | `:113` `'profileFindReplace'` → `AppGlyph.ets:87` `profile_find_replace` | — | `✓` |
| E-4 | TXT 目录规则 | `MyScreen.kt:178` `Icons.AutoMirrored.Filled.Rule` | `:114` `'profileRule'` → `AppGlyph.ets:89` `profile_rule` | — | `✓` |
| E-5 | 字典规则 | `MyScreen.kt:183` `Icons.AutoMirrored.Filled.LibraryBooks`（一摞书） | `:115` `'navBookshelfFilled'` → `AppGlyph.ets:69` **`nav_bookshelf_filled`（底栏实心书架）** | 偏差 | `⚠*` 图形**实为 `LibraryBooks`**：svg 注释自证「源自 AndroidX Compose Material Icons AutoMirrored.Filled.LibraryBooks」，与上游同一图形。问题只在**命名**：资源叫 `nav_bookshelf_filled` 且底栏也引它，改图形会连带改底栏 |
| E-6 | 标签规则 | `MyScreen.kt:188` `Icons.Default.Sell`（价签） | `:116` `'profileSell'` → `AppGlyph.ets:91` `profile_sell` | — | `✓` |
| E-7 | AI 对话 | `MyScreen.kt:198` `Icons.Default.AutoAwesome` | `:122` `'profileAutoAwesome'` → `AppGlyph.ets:93` `profile_auto_awesome` | — | `✓` |
| E-8 | 设置 | `MyScreen.kt:203` `Icons.Default.Settings` | `:117` `'profileSettings'` → `AppGlyph.ets:95` `profile_settings` | — | `✓` |
| E-9 | 书签 | `MyScreen.kt:210` `Icons.Default.Bookmark` | `:118` `'profileBookmark'` → `AppGlyph.ets:97` `profile_bookmark` | — | `✓` |
| E-10 | 阅读记录 | `MyScreen.kt:215` `Icons.Default.History` | `:119` `'profileHistory'` → `AppGlyph.ets:99` `profile_history` | — | `✓` |
| E-11 | 缓存管理 | `MyScreen.kt:222` `Icons.Default.Download` | `:120` `'profileDownload'` → `AppGlyph.ets:101` `profile_download` | — | `✓` |
| E-12 | 文件管理 | `MyScreen.kt:229` `Icons.Default.Folder` | `:112` `'profileFolder'` → `AppGlyph.ets:103` `profile_folder` | — | `✓` |
| E-13 | 关于 | `MyScreen.kt:236` `Icons.Default.Info` | `:121` `'profileInfo'` → `AppGlyph.ets:105` `profile_info` | — | `✓` |
| E-14 | 退出 | `MyScreen.kt:243` `Icons.AutoMirrored.Filled.ExitToApp` | `:123` `'profileExitToApp'` → `AppGlyph.ets:107` `profile_exit_to_app` | — | `✓` |
| E-15 | 按钮：拷贝 URL | `MyScreen.kt:288` `Icons.Default.ContentCopy`（复制） | `ProfilePage.ets:53` `'profileContentPaste'` → `AppGlyph.ets:112` `profile_content_paste`（**粘贴**） | 偏差 | `⚠` 图形确认为 **ContentPaste**（粘贴板 + 顶部小夹子）：该 svg 无来源注释，但 path 与 Material ContentPaste 的 24dp 标准路径一致。与上游 `ContentCopy`（两张纸叠放）语义相反 |
| E-16 | 按钮：浏览器打开 | `MyScreen.kt:298` `Icons.Default.OpenInBrowser`（框 + 向上箭头） | `ProfilePage.ets:58` `'web'` → `AppGlyph.ets:193-195` `app.media.app_web` → `app_web.svg`（`viewBox 0 0 960 960`、无来源注释） | 偏差 | `⚠` 图形族不同：960 网格的「网页」图形，**不是** 24 网格的 `OpenInBrowser`；与同页 `profile_web.svg`（24 网格、注释自证 `Filled.Web`）也不是同一套 |
| E-17 | 兜底分支 | 上游无兜底（图标必传） | `:124` `return 'book'` | 偏差 | `⚠*` 本地有兜底，改标题会静默变成书本图标（不报错、不空白） |
| E-18 | 图标 tint | `SettingItem.kt:119` `onSurfaceVariant`；`SmallPlainButton.kt:36` `onSurfaceVariant` | `ProfilePage.ets:129` `'#C5C7D0'`、`:53` `'#C5C7D0'`、`:58` `'#C5C7D0'`、`:134` `'#AEB0BA'` | 偏差 | `⚠` 四个色值硬编码；其中行内图标与尾随箭头用了**两个不同的灰** |

| 图标 tint | `SettingItem.kt:119` `onSurfaceVariant`；`SmallPlainButton.kt:36` `onSurfaceVariant` | `ProfilePage.ets:129` `'#C5C7D0'`、`:53` `'#C5C7D0'`、`:58` `'#C5C7D0'`、`:134` `'#AEB0BA'` | `⚠` 四个色值硬编码；其中行内图标与尾随箭头用了**两个不同的灰** |

> **形状核验结论（`_svgall.py` / `_svg.py`，2026-11-23 实测）**：表内 14 行图标对应的 svg，**全部有来源注释、且图标名与上游 `imageVector` 逐个同名**（`Filled.Web` / `Filled.Source` / `Filled.FindReplace` / `AutoMirrored.Filled.Rule` / `AutoMirrored.Filled.LibraryBooks` / `Filled.Sell` / `Filled.AutoAwesome` / `Filled.Settings` / `Filled.Bookmark` / `Filled.History` / `Filled.Download` / `Filled.Folder` / `Filled.Info` / `AutoMirrored.Filled.ExitToApp`），且全部 24 网格 ⇒ 这 14 条的形状可视为一致（同图标、同网格、同一 path 来源）。**只有 2 个按钮图标不对**：`profile_content_paste.svg`（无注释、path = Material ContentPaste）与 `app_web.svg`（960 网格、无注释）。

### F. 交互 · 状态 · 导航 · 无障碍

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 导航分发 | `MyViewModel.kt:25-40` `sealed interface PrefClickEvent` **14 个子类**，整页单一回调 `onNavigate(PrefClickEvent)` | `ProfilePage.ets:24` `onOpenDetail: (destination: ProfileRoute) => void` + `:25` `onExit` + `:26` `onUnavailableAction` 三个回调，路由走 `model/Book.ets:219` 的 `ProfileRoute` 枚举 | — | `✓` 结构等价（上游事件对象、本地字符串枚举） |
| F-2 | 行点击 | `MyScreen.kt:160` 等 `ClickableSettingItem(onClick = { onNavigate(...) })` | `ProfilePage.ets:137` `.onClick(() => this.onSelect())`，`onSelect` 由各 `ProfileRow` 传入 `:67-82` | — | `✓` |
| F-3 | 退出 | `MyScreen.kt:243-247` `onClick = { onNavigate(PrefClickEvent.ExitApp) }` —— **无二次确认** | `:82` `onSelect: () => this.onExit()` —— 同样无确认 | — | `✓` 两边都不问 |
| F-4 | 文件管理跳转 | `MyScreen.kt:231` `onNavigate(PrefClickEvent.StartActivity(FileManageActivity::class.java))` —— 系统 Activity | `:80` `ProfileRoute.FILE_MANAGER` → `pages/Index.ets:11913-11920` 渲染 `FileManagerPage(...)` —— 应用内子页 | — | `✓` 等价（都是独立页面，本地换成应用内路由） |
| F-5 | Web 开关状态 | `MyScreen.kt:269` `checked = uiState.isWebServiceRun`，`:270` `onCheckedChange = { onToggleWebService() }` | `:46` `checked: false` **硬编码**，`:47` `onChange: (_enabled) => this.onUnavailableAction('Web 服务尚未迁移')` | 偏差 | `⚠` 开关永远显示关闭，拨了只弹提示不回弹（因为 `checked` 是字面量） |
| F-6 | 按钮行可见性 | `MyScreen.kt:273-277` `AnimatedVisibility(visible = uiState.isWebServiceRun, enter = expandVertically(), exit = shrinkVertically())`（`Row` 体 `:278-303`）—— 只在服务运行时出现 | `:50-63` `Column { Row { … } }` **无条件渲染**，没有可见性控制 | 偏差 | `⚠` 服务没跑也常驻两个按钮；且本地无 `expandVertically/shrinkVertically` 等价过渡 |
| F-7 | Web 描述文案 | `MyScreen.kt:263-268` `description = if (isWebServiceRun) webServiceAddress else stringResource(web_service_desc)` —— 运行时显示地址 | `:43` `Text('用浏览器写源或看书')` 硬编码 | 偏差 | `⚠` 不随状态变；即使将来接上服务，也只能显示固定文案 |
| F-8 | 两个按钮的点击 | `MyScreen.kt:284-290` `CopyUrl(webServiceAddress)`（`:286`）；`:294-300` `OpenUrl(webServiceAddress)`（`:296`） | `:56`、`:61` 都 `this.onUnavailableAction('Web 服务尚未迁移')` | 偏差 | `⚠` 按钮存在但无功能（与开关同因） |
| F-9 | 本地网络权限 | `MyViewModel.kt:49-52` `MyEffect.RequestLocalNetworkPermission`；`:84-99` 里 `LocalNetworkAccess.isGranted` 判后发 effect；拒绝文案 `strings.xml:1443` `web_service_local_network_permission_denied` | **全仓无对等物**：`grep -rn 'WebService\|webService' entry/src/main/ets` 只命中 `OtherSettingsPage.ets:204` 一个自造开关与 `data/BackupRepository.ets:447` 的备份类别字符串 | 遗漏 | `⚠` 本地整体未移植 Web 服务，权限请求与判定随之不存在。鸿蒙的本地网络访问权限模型与 Android 不同，但那只影响实现方式，不能据此判「平台无能力」 |
| F-10 | 顶栏折叠驱动 | `MyScreen.kt:136-139` + `GlassMediumFlexibleTopAppBar` 的**连续** `collapsedFraction`（滚动时逐帧变化） | `:85-93` `.onScroll(() => { const shouldCollapse = Math.abs(this.profileScroller.currentOffset().yOffset) > 70; … animateTo({ curve: curves.springMotion(0.35, 0.86) }, …) })` | 偏差 | `⚠` 本地是**布尔开关式**折叠：过 70 就整段弹到折叠态。**只有上阈值、没有展开迟滞**（对比本仓其余 19 处用的是 `> 70 ? true : < 24 ? false`），在 70 附近来回滚会反复触发弹簧 |
| F-11 | 滚动容器 | 上游 `LazyColumn`（`MyScreen.kt:146` 区段） | `:36` `Scroll(this.profileScroller)` + `:37` `Column()` | 偏差 | `⚠*` 语义不同（懒加载 vs 全量），但本页固定 14 行，暂无性能后果 |
| F-12 | 滚动回弹 | 上游 Compose `LazyColumn` 默认 overscroll（无本页级定制） | `:85` `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | 偏差 | `⚠*` 机制不同：本地是弹簧回弹，上游本页**无 overscroll 定制**（`grep -rn 'overscroll\|OverscrollEffect' app/src/main/java --include=*.kt` 零命中），走 Compose Foundation `1.13.0-beta01`（`gradle/libs.versions.toml:12`）的平台默认 —— Android 12+ 是内容拉伸、不是弹簧。`alwaysEnabled: false` 是本仓 2026-11-17 `3db4c1c` 按用户要求统一加的（Scroll 默认 `alwaysEnabled = true`，不满一屏也照弹）。运行时观感未验：模拟器锁被占 448 分钟且已超 TTL，未自行清锁 |
| F-13 | 页面级状态 | `MyViewModel.kt:20-23` `MyUiState(isWebServiceRun, webServiceAddress)` **2 个字段** | `:27` `@State collapsedHeader: boolean = false` **1 个字段** | 偏差 | `⚠` 本地只有折叠态，没有服务态；子页返回后也没有任何刷新通道（上游靠 `EventBus` `WEB_SERVICE` 事件回推） |
| F-14 | 长按 | `ClickableSettingItem.kt` 全文无 `onLongClick` 参数 | `ProfileRow` 无长按手势 | — | `✓` 两边本页都不需要 |
| F-15 | 行禁用态 | `SwitchSettingItem.kt:50` `if (enabled) onCheckedChange(!checked)` → 支持禁用 | `UiSwitchControl.ets` grep `accessibility\|enabled\|role` **零命中** → 无 `enabled` 入参 | 偏差 | `⚠*` 本地开关组件不支持禁用；本页暂时没用到，但组件能力缺口 |
| F-16 | 开关无障碍 | `SwitchSettingItem.kt:41-46` `semanticRole = Role.Switch` + `semanticToggleState = checked`；`SettingItem.kt:84` `Modifier.semantics(mergeDescendants = true)` | `UiSwitchControl.ets` 无 `accessibilityText` / `accessibilityRole` / `accessibilityState` | 偏差 | `⚠` 读屏会把开关读成一个无角色的图形，读不出开/关 |
| F-17 | 行无障碍 | `SettingItem.kt:84` `semantics(mergeDescendants = true)` 把标题 + 描述 + 尾随合成一个可读节点 | `ProfileRow` 无 `accessibilityGroup` / `accessibilityText` | 偏差 | `⚠` 读屏会分三次读「图标」「标题」「箭头」；图标是 `Image`，箭头也是 `Image`（`:134`） |
| F-18 | 描述文本颜色一致性 | 上游两处描述都用同一个 `bodySmallEmphasized` + `onSurface.copy(alpha = 0.7f)`（`SettingItem.kt:124-132`） | Web 块 `:43` 写 `'#AEB0BA'`；行体 `:132` 写 `themeColorTextTertiary` | 偏差 | `⚠` 同一份描述文本在本页有**两套颜色来源**，主题换色时两处会分开变 |

| 描述文本颜色一致性 | 上游两处描述都用同一个 `bodySmallEmphasized` + `onSurface.copy(alpha = 0.7f)`（`SettingItem.kt:124-132`） | Web 块 `:43` 写 `'#AEB0BA'`；行体 `:132` 写 `themeColorTextTertiary` | `⚠` 同一份描述文本在本页有**两套颜色来源**，主题换色时两处会分开变 |

### G. 文案逐条核对（上游中文原文 vs 本地硬编码）

> 上游全部走 `stringResource(R.string.*)`，取自 `app/src/main/res/values-zh-rCN/strings.xml`；本地全部是 `.ets` 里的字符串字面量，**没有资源文件、没有多语言**。下表逐条对原文，错一个字也算 `⚠`。

> 原表表头：首列「文案」，上游「上游（键 + 中文原文 + 行号）」，本地「本地（行号 + 字面量）」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 顶栏标题 | `my` = 我的（`strings.xml:756`） | `:33` `title: '我的'` | — | `✓` |
| G-2 | Web 服务标题 | `web_service` = Web 服务（`:136`） | `:42` `Text('Web 服务')` | — | `✓` |
| G-3 | Web 服务描述 | `web_service_desc` = 用浏览器写源或看书（`:137`） | `:43` `Text('用浏览器写源或看书')` | — | `✓` |
| G-4 | 拷贝 URL | `copy_url` = 拷贝 URL（`:1259`） | `:54` `Text('拷贝 URL')` | — | `✓` |
| G-5 | 浏览器打开 | `open_in_browser` = 浏览器打开（`:1258`） | `:59` `Text('浏览器打开')` | — | `✓` |
| G-6 | 第一组标题 | `rule_segment` = 规则（`:2052`） | `:65` `Text('规则')` | — | `✓` |
| G-7 | 第二组标题 | `other` = 其它（`:974`） | `:73` `Text('其它')` | — | `✓` 是「其它」不是「其他」 |
| G-8 | 书源管理 | `book_source_manage` = 书源管理（`:97`） | `:67` title `'书源管理'` | — | `✓` |
| G-9 | 书源管理描述 | `book_source_manage_desc` = 新建 **•** 导入 **•** 编辑或管理书源（`:98`） | `:67` detail `'新建 · 导入 · 编辑或管理书源'` | 偏差 | `⚠` **分隔符不同**：上游 `•`（U+2022 BULLET），本地 `·`（U+00B7 MIDDLE DOT）。全表唯一一处文案错字 |
| G-10 | 替换净化 | `replace_purify` = 替换净化（`:65`） | `:68` `'替换净化'` | — | `✓` |
| G-11 | TXT 目录规则 | `txt_toc_rule` = TXT 目录规则（`:513`） | `:69` `'TXT 目录规则'` | — | `✓` |
| G-12 | 字典规则 | `dict_rule` = 字典规则（`:1457`） | `:70` `'字典规则'` | — | `✓` |
| G-13 | 标签规则 | `highlight_tag_config` = 标签规则（`:2545`） | `:71` `'标签规则'` | — | `✓` |
| G-14 | AI 对话 | `ai_chat` = AI 对话（`:2359`） | `:75` `'AI 对话'` | — | `✓` |
| G-15 | 设置 | `setting` = 设置（`:101`） | `:76` `'设置'` | — | `✓` |
| G-16 | 书签 | `bookmark` = 书签（`:360`） | `:77` `'书签'` | — | `✓` |
| G-17 | 阅读记录 | `read_record` = 阅读记录（`:1082`） | `:78` `'阅读记录'` | — | `✓` |
| G-18 | 缓存管理 | `cache_management` = 缓存管理（`:2070`） | `:79` `'缓存管理'` | — | `✓` |
| G-19 | 文件管理 | `file_manage` = 文件管理（`:1484`） | `:80` `'文件管理'` | — | `✓` |
| G-20 | 关于 | `about` = 关于（`:107`） | `:81` `'关于'` | — | `✓` |
| G-21 | 退出 | `exit` = 退出（`:109`） | `:82` `'退出'` | — | `✓` |
| G-22 | 网络权限拒绝提示 | `web_service_local_network_permission_denied` = Web 服务需要本地网络权限，否则其他设备无法访问（`:1443`） | 全仓无此文案 | 遗漏 | `⚠` Web 服务整块未移植，这条文案自然没有落点 |
| G-23 | 服务运行时的地址 | 上游直接显示 `uiState.webServiceAddress`（`MyScreen.kt:265`），不是资源键 | 本地无 | 偏差 | `⚠` 同上（Web 服务未移植） |

| 服务运行时的地址 | 上游直接显示 `uiState.webServiceAddress`（`MyScreen.kt:265`），不是资源键 | 本地无 | `⚠` 同上（Web 服务未移植） |

### G.1 本地独有文案

> 原表表头：`| 本地字面量 | 行号 | 上游有没有 | 结论 |`——原表没有上游代码原文列，本表上游列照抄原「行号」格、本地列照抄原「上游有没有」格，不回查源码补原文（原表仅行号）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G.1-1 | `'Web 服务尚未迁移'` | `:47`、`:56`、`:61` 三处 | 上游无 | 偏差 | `⚠*` 占位提示。它挂在 `onUnavailableAction` 上（符合本仓规矩），但 Web 开关本身可见可点，等于把「未实现」直接暴露给用户 |
| G.1-2 | `'book'` | `:124` | 上游无兜底 | 偏差 | `⚠*` 见 E 区：改中文标题会静默变成书本图标 |

---

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。

原表 H.2 里属后端性质的是第 2、3 条，原文照录于 5.2，不在此另造行：第 2 条「本地没有 Web 服务实现……且不属于 UI」（全仓 `WebService` 零命中，上游由 `MyUiState.isWebServiceRun` / `webServiceAddress` + `onToggleWebService` 承载）；第 3 条「本地无状态层」（本地 `@State` 只 1 个 `collapsedHeader`，上游有 `MyUiState` / `PrefClickEvent` / `MyIntent` / `MyEffect` + `MyViewModel.kt:84-99` 的 `WebService.stop/start` 与 `LocalNetworkAccess.isGranted`）。

也就是说：本页 129 行全是界面属性，缺口落在界面上，成因在缺的后端层——这一点原表已经写明，本表只转述，不新增判断。

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A 页面骨架 | 12 | 5 | 3 | 4 | 0 | 0 | 41.7% |
| B Web 服务块 | 19 | 3 | 13 | 3 | 0 | 0 | 15.8% |
| C 组标题与两个分组 | 18 | 8 | 9 | 1 | 0 | 0 | 44.4% |
| D 行体 | 19 | 3 | 15 | 1 | 0 | 0 | 15.8% |
| E 图标映射 | 18 | 13 | 3 | 2 | 0 | 0 | 72.2% |
| F 交互 · 状态 · 导航 · 无障碍 | 18 | 5 | 10 | 3 | 0 | 0 | 27.8% |
| G 文案逐条核对 | 23 | 20 | 3 | 0 | 0 | 0 | 87.0% |
| G.1 本地独有文案 | 2 | 0 | 0 | 2 | 0 | 0 | 0.0% |
| **合计** | **129** | **57** | **56** | **16** | **0** | **0** | **44.2%** |

- 一致率 = `✓` ÷ 该区行数；合计 57/129 = 44.2%，与原表 H.1 的 44.2% 一致。
- 原文 H.1 把 G.1 的 2 行并入 G（G 记 25 行），本表拆出 G.1 单列，行数合计仍是 129。
- 三类形态：遗漏 4 / 自造 0 / 偏差 68 / 待确认 0（遗漏 + 偏差 = 72，即原表所说的「差异 72 行、占 55.8%」）。
- 进 2.4 闸门（`⚠` + `⚠*` + `❓` + `🚫`）：72 行。
- 原表 H.1 记 `❓` 0、`🚫` 0；本次搬迁未新增待确认，因为没重新开源码核对。

---

## 五、来源材料

### 5.1 本目录材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-profile.md`（260 行，本表前身） | 〇 口径 4 行；一 基线 1 段 bash 围栏 + 1 段说明；A–G 七区 4 列表 129 行（含 G.1 2 行）；H 收口 5 小节 | 129 行全部进第二节（A–G 七个区域 + G.1），〇/一 进本表前两节，H 收口整体进 5.2 | 无删行；只补了 `#` 与 `形态` 两列 |
| 2 | `information-architecture.md`（452 行） | 本目录信息架构说明 | 0 行 | 原表未从中取行，本次不新增取材 |
| 3 | `README.md`（28 行） | 目录说明 | 0 行 | 同上 |

### 5.2 原表沿革（原文照录）

原表第 H 节标题原文为 `## H. 收口：统计、结构性结论、待确认、复查记录`，以下整节照录，5 个小节标题降一级（`### H.x` → `#### H.x`），正文与表格一字未改。

#### H.1 统计（脚本 `_stat4.py`：只数 A–G 区属性行，跳过表头与分隔行，`\|` 转义先占位再切格）

| 项 | 数 | 占比 |
| --- | --- | --- |
| 属性行合计 | **129** | 100% |
| `✓` 一致 | **57** | 44.2% |
| `⚠` 真差距 | **56** | 43.4% |
| `⚠*` 轻微 | **16** | 12.4% |
| `❓` 待确认 | **0** | — |
| `🚫` 平台无此 API | **0** | 0%（原判 3 条已改判为 ⚠，见读法节） |

差异 72 行（56 + 16）占 **55.8%**。这不是「大部分一致、少量出入」——是**每两个属性就有一个对不上**。

分区：A 12（⚠3 / ⚠*4 / ✓5）、B 19（⚠13 / ⚠*3 / ✓3）、C 18（⚠9 / ⚠*1 / ✓8）、D 19（⚠15 / ⚠*1 / ✓3）、E 18（⚠3 / ⚠*2 / ✓13）、F 18（⚠10 / ⚠*3 / ✓5）、G 25（⚠3 / ⚠*2 / ✓20）。**B、D 两区几乎全红**（Web 服务块与行体），G 区（文案）几乎全绿。

#### H.2 六条结构性结论（比逐属性更要紧）

1. **本地 142 行 vs 上游 304 行，差的不是行数，是整块 Web 服务做成了静态占位。** 上游把这块抽成独立函数 `WebServiceSettingBlock`（`MyScreen.kt:255`–`:304`，50 行，含 `SwitchSettingItem` + `AnimatedVisibility` + 两个 `SmallPlainButton` + 12dp 间距）；本地是内联在 `build()` 里的 `:38-64`，开关 `checked` 写死 `false`、按钮常驻、三处点击都落到 `onUnavailableAction('Web 服务尚未迁移')`。
2. **本地没有 Web 服务实现，这是本页最大的差距，且不属于 UI。** 全仓 `WebService` 零命中（只 `OtherSettingsPage.ets:204` 一个自造开关 + 备份类别字符串）。上游那 50 行 UI 有 `MyUiState.isWebServiceRun` / `webServiceAddress` 两个字段和 `onToggleWebService` 承载，本地没有承载对象，所以「三个按钮点了没反应」不是 UI 没画对，是底下没有东西。
3. **本地无状态层。** `@State` 只有 1 个 `collapsedHeader`（`:27`）；上游有 `MyUiState`(2 字段) + `PrefClickEvent`(14 子类) + `MyIntent`(2) + `MyEffect`(1) + `onIntent` 里 `WebService.stop/start` 与 `LocalNetworkAccess.isGranted`（`MyViewModel.kt:84-99`）。这一条决定了：本页现在没有任何「服务态」可表达，接服务时得先补状态层，再谈 UI。
4. **本页最大的一处观感差异不是颜色，是「行不是卡片」。** 上游每行是 `SettingItem` 的 4dp 圆角 `surfaceContainerLow` 独立卡 + 2dp 行间距（`SettingItem.kt:73-80`、`SplicedColumnGroup.kt:129`）；本地是整组一个 14 圆角容器（`:72`/`:83`）+ 行内 1vp 分隔线（`:136`）。上游看起来是一叠小方块，本地是一条长条。
5. **图标靠中文标题分派**（`getGlyphName()` `:110-125`，13 个 `this.title === '…'` + `return 'book'` 兜底）。任何标题文案改动都会静默换图标（不报错、不空白）。上游图标是每个 `ClickableSettingItem` 的 `imageVector` 显式传参，改文案不影响图标。
6. **同页两套卡片背景逻辑。** Web 块 `:64` 三层兜底（`themeAppBackground` 透明优先 → `themePureBlack` → `themeColorSurfaceElevated`）；两组行 `:72`/`:83` 用 `themeColorSurfaceSecondary`。主题换色时两块会分开变；这也是 B 区与 C 区颜色对不上的主因。

#### H.3 原两条待确认，现已全部定性（`❓` 归零）

| 条目 | 原判 | 定性结果 | 依据 |
| --- | --- | --- | --- |
| 拷贝 URL 图标 | `❓` 形状未比 | `⚠` **图形错**：本地是 ContentPaste（粘贴板），上游是 `ContentCopy`（复制） | `profile_content_paste.svg` 无来源注释，但 path 与 Material ContentPaste 的 24dp 标准图形一致（含顶部小夹子 `M12 2c.55 0 1 .45 1 1s-.45 1-1 1-1-.45-1-1 .45-1 1-1z`） |
| 浏览器打开图标 | `❓` 形状未比 | `⚠` **图形错**：本地是 960 网格「网页」图形，上游是 24 网格 `OpenInBrowser` | `AppGlyph.ets:193-195` → `app_web.svg`，`viewBox 0 0 960 960`、无来源注释；同页 `profile_web.svg` 是 24 网格且注释自证 `Filled.Web`，两者不是一套 |
| 字典规则图标 | `⚠` 取了底栏图标 | `⚠*` **图形正确**：svg 注释自证「AutoMirrored.Filled.LibraryBooks」，与上游同一图形；问题只在命名（资源叫 `nav_bookshelf_filled` 且底栏共用） | svg 文件头注释 |
| 滚动回弹 | `❓` 未做运行时对比 | `⚠*` **机制不同**，且已按本仓既定口径处理：上游本页无 overscroll 定制、走 Compose Foundation `1.13.0-beta01` 平台默认（Android 12+ 内容拉伸）；本地弹簧 + `alwaysEnabled: false` | `grep -rn 'overscroll\|OverscrollEffect' app/src/main/java --include=*.kt` 零命中；`gradle/libs.versions.toml:12` |

**唯一还剩的是「运行时观感好不好」，不是「事实是什么」**：滚动回弹的视觉接近度要上机抓帧。本轮做不了 —— `bash scripts/emu.sh who` 显示锁被 `Frigirea` 占用 **448 分钟**、已超 90 分钟 TTL；规则是超时不自动清、先问用户，我没有清。

其余 3 条已闭合：两个图标是**图形错**（不是待确认），字典规则是**命名问题**（图形对、名字错）。

#### H.4 复查记录（照 `tmp/booksource-uicheck/` 的方法论，写完回源核一遍）

| 行号 | 原判 | 复查后 | 依据 |
| --- | --- | --- | --- |
| A 区（现 `:39`） | `❓` 两侧 16vp 是本地自加，需读 `adaptiveContentPadding` 才能判 | `⚠` **左右一致、缺的是顶部 16dp** | `ui/theme/AdaptivePadding.kt:61-73` 两参版 `adjustedTop = miuix ? top + 12 : top + 16` |
| F 区 `:150`–`:153` 四行 | 上游 `AnimatedVisibility` / `checked` / `onCheckedChange` / `CopyUrl` / `OpenUrl` 行号按行区间估 | 改成 `grep -n` 实测的单行值 `:273` / `:269` / `:270` / `:286` / `:296` | `grep -n` 输出 |

复查共修正 6 处：上面表里 2 处（其中 1 处**结论反向** —— 不是「本地少 16vp 左右」，是「左右一致、顶部缺 16vp」），加上 H.3 新定性的 4 条（2 条图标从「未比」改成「图形错」、1 条从 `⚠` 降为 `⚠*`、1 条回弹从「未验」改成「机制差异 + 既定口径」）。这正是不复查最容易写进实现任务书的那种错。

另有一处**同一属性两条登记**：B 区 `:59` 与 F 区 `:151` 都记了 `AnimatedVisibility`（前者块级、后者交互级）。行号已统一为 `:273-277`；将来改代码时按 F 区那条做即可，B 区那条是块结构描述。

#### H.5 没做的事

- **没改任何代码。** `entry/src/main/ets` 零改动，仓库 HEAD 未动。
- **没构建、没上机。** 全部结论来自源码静态比对，没有一行运行时证据。
- **形状未逐点比对**（上游 vector 不在源码里），E 区 13 行结论按「语义 + 命名体系」判。
- **miuix 引擎分支未列。** 本仓对标上游**基础包的 M3 引擎**（`docs/PROJECT.md` 的「对标对象」一节），所以上游代码里 `if (miuix)` 的分支一律未纳入。
- **未覆盖子页。** 本表只写「我的」页本体（`ProfilePage.ets` 142 行）。`ProfileSubPages.ets`（7,929 行 / 32 个 struct）里的书源管理、替换净化、AI 对话等子页不在本表范围。
