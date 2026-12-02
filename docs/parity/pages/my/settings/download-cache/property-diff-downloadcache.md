# 下载与缓存页 · 界面与功能逐属性对照表（阶段 A）

> 上游：`legado-with-MD3/app/src/main/java/io/legado/app/`（表内简写 `上游:`）——`DownloadCacheConfigScreen.kt` 275 行 / `DownloadCacheConfigViewModel.kt` 111 行 / `DownloadCacheConfigContract.kt` 35 行
> 本地：`legado-with-md3-harmonyos/entry/src/main/ets/`（表内简写 `本地:`）——`AppDownloadCacheSettingsPage.ets` 187 行 / `data/CacheSettingsRepository.ets` 146 行 / `data/CoverCacheService.ets` 332 行 / `bookSource/OnlineBookService.ets` 306 行 / `bookSource/BookImageService.ets` 281 行
> 取材：原表 439 行（阶段 A）第 1–13 节；行号与代码原文一律照抄原表，未重新检索源码。前缀与行数口径见原表第 24、29 行。

## 〇、读法

原表第 26–31 行「结论符号口径」原文照录：

- `✓` 一致；`⚠` 真差距；`⚠*` 轻微；`❓` 待确认（写明要验什么、怎么验）；`🚫` 平台无此 API（**必须给 SDK 声明文件路径 + 行号，本报告一处都没用**）。
- 上游代码原文路径前缀 `legado-with-MD3/app/src/main/java/io/legado/app/`，表内简写为 `上游:`；本地代码原文路径前缀 `legado-with-md3-harmonyos/entry/src/main/ets/`，表内简写为 `本地:`；简写只用于表格内，正文一律全路径。
- 业务消费判据：只有某个分支、计算、并发度或 API 调用因为这个值改变行为，才算消费；赋给 `@State` 再显示、仓储 load/save 的持久化管道，都不算。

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

**符号取法**：本表取结论格里的**第一个**符号。原表第 8 节的结论格里出现过「降级 ⚠…不许写 🚫」这类叙述，取末符号会把它读成 🚫，而该节汇总记的是 3 个 ⚠、0 个 🚫；按第一个符号取，第 1–11 节可逐节复现原表汇总表（第 12、13 节不是属性行口径，见第三节）。

**先点名：本页最要紧的一条（原表第 43–45 行，原文照录）**

**本地「清理缓存」删的是导入书本体，不是缓存。** 上游 `DownloadCacheConfigViewModel.kt:102-106` 的 ClearBookCache 做 `clearBookCacheUseCase.executeAll()` + `FileUtils.delete(appCtx.cacheDir.absolutePath)` + `appCtx.externalCacheDir?.deleteRecursively()`，最终落到 `help/book/BookHelp.kt:119-121` 的 `BookHelp.clearCache()`，只删 `externalFiles/book_cache` 下的图片缓存目录。本地 `entry/src/main/ets/pages/AppDownloadCacheSettingsPage.ets:117-125` 的 `clearBookCache()` 逐本调 `BookRepository.discardImportedCopy(book)`，而 `entry/src/main/ets/data/BookRepository.ets:980-984` 的函数体是 `fileIo.unlinkSync(book.contentPath)` —— 删掉的是用户导入的书正文文件。按钮文案却是上游原句「清除已下载书籍和字体缓存」（本地 `:179` / 上游 `values-zh-rCN/strings.xml:1035`）。点一次确认，用户书架上的书会变成打不开的条目。第 9 节展开。

## 一、基线

原表第 14 行标题为「开工基线（自跑，非抄任务书）」，其下原文照录：

```
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git rev-parse --short HEAD && git status --short
  -> 0de2d75；status 132 行（他人改动 + 新增文件），完整输出见 tmp/downloadcache-uicheck/baseline-status.txt
     entry/ 部分 128 行，见 baseline-status-entry.txt
cd /n/HarmonyProjects/legado-with-MD3 && git rev-parse --short HEAD && git status --short
  -> bba5c64；status 仅 ?? tmp_colorrefs.txt
```

行数实测（与任务书线索不一致处写明）：上游 `DownloadCacheConfigScreen.kt` 275 行 / `DownloadCacheConfigViewModel.kt` 111 行 / `DownloadCacheConfigContract.kt` 35 行；本地 `AppDownloadCacheSettingsPage.ets` 187 行 / `data/CacheSettingsRepository.ets` 146 行 / `data/CoverCacheService.ets` 332 行（任务书写"约 300"）/ `bookSource/OnlineBookService.ets` 306 行（任务书写"约 400"）/ `bookSource/BookImageService.ets` 281 行（任务书写"约 300"）。

**汇总范围**：前端 88 行（第 1–11 节表体各 7 / 10 / 7 / 7 / 7 / 12 / 10 / 7 / 7 / 8 / 6 行）→ 第二节；后端 19 行（第 12 节 6 列字段表 15 行 + 第 13 节 5 列动作表 4 行）→ 第三节；合计 107 行。第 12、13 节的结论汇总按属性计 13（✓ 8 / ⚠ 5）与 4（⚠ 4），第 12 节表体 15 行比它多 2 行「上游无对应」的本地独有字段，两个口径在第四节分列。

## 二、前端对照

### 第 1 节 页面边界与入口

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 目的地声明 | 上游 `MainNavGraph.kt:783-785` `entry<MainRouteSettingsDownloadCache> { DownloadCacheConfigRouteScreen(onBackClick={onNavigateBack()}) }`；`MainNavKey.kt:133` `data object MainRouteSettingsDownloadCache : MainRoute`（无参数） | 本地 `entry/src/main/ets/model/Book.ets:329` `APP_DOWNLOAD_CACHE_SETTINGS = 'appDownloadCacheSettings',` | — | ✓ Navigation3 destination 与 ProfileRoute 枚举都是无参数目的地 |
| A-2 | 任务书线索「参数 key: DownloadCacheConfigKey」 | 上游 `DownloadCacheConfigScreen.kt:28-37` 函数签名只有 `onBackClick: () -> Unit` 与 `viewModel: DownloadCacheConfigViewModel = koinViewModel()`；全仓 `grep -rn 'DownloadCacheConfigKey' app/src/main/java` **0 命中**（退出码 1） | 本地无 key 参数 | 偏差 | ⚠ 本文写「参数是 key: DownloadCacheConfigKey」，实测上游源码 0 命中；实际签名只有 `onBackClick` + `viewModel`。此处按实测写，两侧都无参可传 |
| A-3 | 进入路径唯一性 | 上游 `:671` `onNavigateToDownloadCache = { pushRoute(MainRouteSettingsDownloadCache) }`，`:82` `onClick = onNavigateToDownloadCache`；全仓 `grep -rn 'onNavigateToDownloadCache' app/src/main/java` 命中 3 处（定义/传递/监听，无第二入口） | 本地 `entry/src/main/ets/pages/ProfileSubPages.ets:9711` `UiAction({ title: '下载与缓存', onSelect: () => this.onOpenCategory(ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS) })`；全仓 `grep -rn 'APP_DOWNLOAD_CACHE_SETTINGS' entry/src/main/ets --include=*.ets` 命中 4 处（定义 :329 / 挂载 :15701 / 入口 :9711 / isProfileSettingsPage :13661），无第二入口 | — | ✓ 两侧入口均唯一，无绕过参数路径 |
| A-4 | 挂载分支传参 | 上游 `MainNavGraph.kt:783-785` 只传 `onBackClick`，state/onIntent 来自 `koinViewModel()`（`:28-37`） | 本地 `Index.ets:15701-15707` `AppDownloadCacheSettingsPage({ books: this.books, onBack: () => this.profileSubpage = this.profileSettingsReturn, onUnavailableAction: (message: string) => this.showUnavailableAction(message) })` | 偏差 | ⚠ 本地多传 `books`（逐本清缓存用）与 `onUnavailableAction`（toast 回调用）；上游靠 ViewModel + 空 Effect 接口，无这两个回调 |
| A-5 | onBack 回到哪 | 上游 `:783-785` `onBackClick={onNavigateBack()}` → 回上一级目的地（ConfigNavScreen） | 本地 `Index.ets:13618-13621` `openSettingsCategory(destination)` 先 `this.profileSettingsReturn = this.profileSubpage;`；`:15703` `onBack: () => this.profileSubpage = this.profileSettingsReturn`；`:13748` 系统返回同样 `this.profileSubpage = this.profileSettingsReturn` | — | ✓ 两侧都回到来源设置页；本地系统返回键与顶栏返回走同一条 |
| A-6 | onUnavailableAction 触发条件 | 上游无此回调；`DownloadCacheConfigContract.kt:35` `sealed interface DownloadCacheConfigEffect` 空接口（无成员），四个动作无一次性事件 | 本地 `AppDownloadCacheSettingsPage.ets:88` 清封面成功 `'封面缓存已清理'`、`:90` 失败 `'封面缓存清理失败'`、`:124` 清缓存完成 `'已清理应用内正文副本与章节缓存'`、`:133` VACUUM 成功 `'数据库已压缩'`、`:135` 失败 `'数据库压缩失败'`、`:129` 无 context `'无法访问数据库'` | 偏差 | ⚠ 本地用 toast 回填动作结果，上游无一次事件通道（Effect 空接口）。这是本地补偿，不是"本地缺 Effect"；报告不把空接口写成缺口 |
| A-7 | 并发挂载两份 | 上游 Navigation3 单一 backStack entry；`MainNavGraph.kt:783` 单个 `entry<...>` | 本地 `Index.ets:15701` if-else if 链中单个分支，`profileSubpage` 单值；全仓零第二挂载点（见"进入路径唯一性"行） | — | ✓ 两侧都不可能同时挂载两份 |

#### 第 1 节结论汇总

`✓ 4 / ⚠ 3 / ⚠* 0 / ❓ 0 / 🚫 0`

1. 任务书写「上游参数是 key: DownloadCacheConfigKey」与实测不符：`grep -rn 'DownloadCacheConfigKey' app/src/main/java` 0 命中；实测 `DownloadCacheConfigScreen.kt:28-37` 签名只有 `onBackClick` + `viewModel`。本节按实测写。
2. 两侧入口唯一、返回回来源页、无并发双挂载，这三点成立；本节的差距集中在"本地多两个回调参数"，不是入口结构。
3. `DownloadCacheConfigContract.kt:35` 的 `DownloadCacheConfigEffect` 是空接口；上游没有一次性事件。本地 6 处 onUnavailableAction 是本地补偿，后续任何一节都不把它写成缺口。

### 第 2 节 顶栏

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 标题文案 | 上游 `Screen.kt:51` `title = stringResource(R.string.download_cache_config)`；`values-zh-rCN/strings.xml:2097` `<string name="download_cache_config">下载与缓存</string>` | 本地 `AppDownloadCacheSettingsPage.ets:152` `CollapsingSettingsHeader({ title: '下载与缓存', collapsed: this.collapsedHeader, onBack: () => this.onBack() })` | — | ✓ 逐字一致 |
| B-2 | 返回按钮形态 | 上游 `Screen.kt:53-55` `navigationIcon = { TopBarNavigationButton(onClick = onBackClick) }` | 本地 `CollapsingSettingsHeader.ets:25-27` `@Builder navigationSlot() { TopBarBackButton({ onSelect: () => this.onBack() }) }`，`:34` `navigationIcon: () => { this.navigationSlot() }` | — | ✓ 两者都是顶栏左侧返回按钮，回调都接 onBack |
| B-3 | 顶栏组件形态 | 上游 `Screen.kt:49-56` `GlassMediumFlexibleTopAppBar(title=..., scrollBehavior=scrollBehavior, navigationIcon=...)` | 本地 `CollapsingSettingsHeader.ets:29-35` 包装 `AppTopBar({ title, collapsed, collapseFraction, hasNavigation: true, navigationIcon })` | 偏差 | ⚠* 类名与实现不同，但用户看到的信息（标题 + 返回）与位置（顶部）一致；按任务书口径不直接判差距 |
| B-4 | 滚动联动容器 | 上游 `Screen.kt:47` `val scrollBehavior = GlassTopAppBarDefaults.defaultScrollBehavior()`，`:48` `AppScaffold(modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection), ...)` | 本地 `AppDownloadCacheSettingsPage.ets:183` `Scroll(...).onScroll(() => this.updateHeader())`，`:139-148` `updateHeader()` 从 `settingsScroller.currentOffset().yOffset` 算 `collapsedHeader` | 偏差 | ⚠ 上游用 nestedScrollConnection 驱动连续折叠分数，本地用 onScroll + 阈值驱动布尔；联动机制不同 |
| B-5 | 折叠进度来源 | 上游 `GlassMediumFlexibleTopAppBar.kt:71-76` `val fraction = scrollBehavior?.collapsedFraction ?: 0f; lerp(containerColor, scrolledColor, fraction)`（连续 0..1） | 本地 `CollapsingSettingsHeader.ets:18-20` `@Prop collapseFraction: number = -1;`，本页 `:152` **未传**；`TopBar.ets:159-162` `const raw = this.collapseFraction >= 0 ? this.collapseFraction : (this.collapsed ? 1 : 0);` | 偏差 | ⚠ 本页实际退化为布尔两态；上游是连续分数。差距在行为不在类名 |
| B-6 | 折叠/展开阈值 | 上游无阈值常量（连续分数，见上一行） | 本地 `UiTokens.ets:59` `HEADER_COLLAPSE_THRESHOLD = 70` / `:61` `HEADER_EXPAND_THRESHOLD = 24`，页面 `:141` `offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader` | 偏差 | ⚠ 本地多迟滞阈值；上游无对应常量（连续分数由滚动偏移直接换算） |
| B-7 | 折叠动画曲线 | 上游 `GlassMediumFlexibleTopAppBar.kt:71-76` 颜色按 fraction 连续 lerp；顶栏高度由 `defaultScrollBehavior()` 连续收缩 | 本地 `AppDownloadCacheSettingsPage.ets:144` `this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => { this.collapsedHeader = shouldCollapse; })` | 偏差 | ⚠ 本地是弹簧两态过渡，上游是连续跟随；用户滚动时顶栏变化节奏不同 |
| B-8 | `titleRevealStep` | 上游全仓 `grep -rn 'titleRevealStep' app/src/main/java` **0 命中**（退出码 1） | 本地 `TopBar.ets:103` `@Prop titleRevealStep: number = 999;`，本页 `:152` 未传 | 偏差 | ⚠* 上游不存在此参数（任务书要求核取值，实测 0 命中）；本地存在但本页未传，取默认 999。不构成页面差距 |
| B-9 | 滚动到底表现 | 上游 `Screen.kt:61-66` `LazyColumn(... contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp))`，底部留 120.dp 空白 | 本地 `AppDownloadCacheSettingsPage.ets:182` `Column().width('100%').padding({ top: 6 })`，无底部 padding；`:183` `Scroll` 到底即内容结束 | 偏差 | ⚠ 本地无底部留白；按任务书第 3 节展开 |
| B-10 | 顶栏背景色随滚动 | 上游 `GlassMediumFlexibleTopAppBar.kt:71-76` `lerp(containerColor, scrolledColor, fraction)` | 本地 `TopBar.ets` / `CollapsingSettingsHeader.ets` 中 `grep -n 'scrolledColor\|lerp'` **0 命中**（退出码 1）；背景色由页面 `:184` `backgroundColor(...)` 静态设置 | 偏差 | ⚠ 本地顶栏不随滚动改背景色；上游连续渐变 |

#### 第 2 节结论汇总

`✓ 2 / ⚠ 6 / ⚠* 2 / ❓ 0 / 🚫 0`

1. 标题文案与返回按钮形态一致；顶栏类名不同不单列差距，判据按"用户看到的信息与交互位置"。
2. 真正的差距是折叠机制：上游 `collapsedFraction` 连续（`:71-76`），本页未传 `collapseFraction`（`:152`），`TopBar.ets:159-162` 退化为布尔两态 + 弹簧动画（页面 `:144`）。
3. `titleRevealStep` 上游全仓 0 命中；本地 `TopBar.ets:103` 有此 prop 但本页未传。两处都不构成页面行为差距，标 ⚠* 只记录事实。

### 第 3 节 内容容器与内边距

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 滚动容器类型 | 上游 `Screen.kt:61` `LazyColumn(`，`:62` `modifier = Modifier.fillMaxSize()` | 本地 `AppDownloadCacheSettingsPage.ets:154` `Scroll(this.settingsScroller) { Column() { ... } }`，`:183` `.layoutWeight(1)` | 偏差 | ⚠* 上游懒加载、本地全量布局；本页只有 10 行，用户感知不到差异 |
| C-2 | 内容内边距函数 | 上游 `Screen.kt:63-66` `contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp)`；`AdaptivePadding.kt:61-73` `horizontal = 12.dp(miuix)/16.dp(m3)`，`adjustedTop = top + 12.dp/+16.dp`，`bottom` 原样 | 本地 `AppDownloadCacheSettingsPage.ets:182` `}.width('100%').padding({ top: 6 })`；水平方向由 `UiSection` / `UiSlider` 各自的 ROW_PADDING_H 处理 | 偏差 | ⚠ 上游有 horizontal + top（含 Scaffold 顶栏高度）+ bottom 120.dp；本地只有 top 6vp，无统一 horizontal、无 bottom |
| C-3 | `paddingValues.calculateTopPadding()` 对应物 | 上游 `Screen.kt:64` `top = paddingValues.calculateTopPadding()` —— AppScaffold 传入的顶栏高度（含状态栏） | 本地 `AppDownloadCacheSettingsPage.ets:152` 顶栏 `CollapsingSettingsHeader` 与 `:154` `Scroll` 是 `Column` 的两个兄弟节点（`:151`），滚动区从顶栏下方开始，不需要把顶栏高度注入 padding | 偏差 | ⚠* 实现路径不同但用户看到的内容不与顶栏重叠；本地无"顶栏高度Padding"概念 |
| C-4 | 底部 120.dp 的用途 | 上游 `Screen.kt:66` `bottom = 120.dp`；任务书说明是给悬浮导航让位。上游 `AppScaffold.kt` 的 `bottomBar` 默认 `{}`，本页 `Screen.kt:48` 未传 `bottomBar`，该 120.dp 是历史预留 | 本地 `AppDownloadCacheSettingsPage.ets` 中 `grep -n 'NavBar\|NavigationBar\|Float\|悬浮\|BottomTab'` **0 命中**（退出码 1）；build 树 `:150-185` 无悬浮导航元素 | 偏差 | ⚠ 上游 120.dp 让位对象在本页不存在（上游本页也没传 bottomBar）；本地照抄会白白占 120vp；本地留白值留到阶段 B5 按实际可用空间定，本节只记事实 |
| C-5 | 内容不足一屏是否可滚 | 上游 `LazyColumn(modifier = Modifier.fillMaxSize(), ...)`：内容不足一屏仍可组合滚动容器，无内容可滚 | 本地 `Scroll(...).layoutWeight(1)`：内容不足一屏时 Scroll 占满剩余高度，无回弹触发 | 偏差 | ⚠* 两者都无可见滚动条（本地 `:183` `.scrollBar(BarState.Off)`），内容不足一屏时无差异 |
| C-6 | 回弹 | 上游 `LazyColumn` 默认 overscroll（Android 系统回弹） | 本地 `:183` `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | 偏差 | ⚠* 上游系统回弹 vs 本地 Spring 且 `alwaysEnabled: false`；落点相同，曲线不同 |
| C-7 | 底部留白被其他东西依赖 | 上游 120.dp 只在 `Screen.kt:66` 出现一次，全文件无第二处引用 | 本地无 120vp 等价物，也无依赖它的代码（`grep -n '120' AppDownloadCacheSettingsPage.ets` 0 命中） | — | ✓ 改这个值不牵动别处 |

#### 第 3 节结论汇总

`✓ 1 / ⚠ 2 / ⚠* 4 / ❓ 0 / 🚫 0`

1. 上游 `bottom = 120.dp`（`Screen.kt:66`）是给悬浮导航让位；本页上游自己也没传 `bottomBar`（`Screen.kt:48`），本地更无悬浮导航（0 命中）。阶段 B5 要定本地留白值时按实际可用空间给，不照抄 120。
2. 本地只有 `padding({ top: 6 })`（`:182`），上游 horizontal/top/bottom 三段都不同；顶栏与内容不重叠靠兄弟节点布局，不是靠 padding。
3. 滚动容器类型不同（LazyColumn vs Scroll+Column）但本页仅 10 行，判 ⚠*；回弹曲线不同但落点相同，判 ⚠*。

### 第 4 节 区块容器

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 区块容器组件 | 上游 `Screen.kt:68` `SplicedColumnGroup(title = stringResource(R.string.http_cache)) {`；五个组分别在 `:68/:100/:156/:186/:203` | 本地 `AppDownloadCacheSettingsPage.ets:156/159/167/171/178` 五个 `UiSection({ title: '...' }) { ... }` | 偏差 | ⚠* 组件不同，但都是"标题 + 一张卡片 + 若干行"的分组形态，用户看到的结构一致 |
| D-2 | 五个区块标题 | 上游 `strings.xml:2098` HTTP缓存 / `:2102` 下载 / `:2103` 图片缓存 / `:2104` 网络 / `:105` 高级 | 本地 `:156 'HTTP缓存'` / `:159 '下载'` / `:167 '图片缓存'` / `:171 '网络'` / `:178 '高级'` | — | ✓ 五个标题逐字一致 |
| D-3 | 圆角读取键 | 上游 `SplicedColumnGroup.kt:50-54` `cornerRadius = when { disableSplicedColumnGroupCornerRadius -> 0.dp; overrideBaseCardCornerRadius -> themeSettings.baseCardCornerRadius.dp; else -> 16.dp }`（不是单一键，三档可配） | 本地 `UiSection.ets:15-17` 注释「设置分组卡片对应上游 SplicedColumnGroup：读单独的 themeGroupRadius，只有它响应关闭设置分组圆角开关；普通卡片读 themeCardRadius」，`:17` `@StorageProp('themeGroupRadius') themeGroupRadius: number = 16;`，`:47` `.borderRadius(this.themeGroupRadius)` | — | ✓ 本地读的是 `themeGroupRadius`，与"关闭设置分组圆角"开关联动的键一致；**无读错键问题** |
| D-4 | 是否有 BUGS.md 同类读错键问题 | 上游 `SplicedColumnGroup.kt:50-54` 用专门开关控制本页圆角 | 本地 `grep -n '关闭设置分组圆角\|themeGroupRadius\|themeCardRadius' docs/BUGS.md` **0 命中**（退出码 1）；本页 `UiSection.ets:17/:47` 读写一致，不存在"备份与恢复页/设置页读 themeCardRadius 导致开关失灵"的同类问题 | — | ✓ 本页无同类缺陷，单列成行以明确排除 |
| D-5 | 组内分隔线 | 上游 `SplicedColumnGroup.kt:47-49` `enableItemDivider = themeSettings.enableItemDivider`，`:141-147` `SplicedColumnDivider()` 由 `groupState.enableItemDivider && currentIndex() > 0` 控制 | 本地 `UiSection` 本身无分隔线；由每行组件自带 `showDivider`（`UiSlider.ets:20/:67-69`、`UiAction.ets` 同理）；本页每行显式传 `showDivider: false` 给每组最后一行（`:157/:165/:169/:172/:180`） | 偏差 | ⚠ 上游由组容器统一按主题开关控制分隔线，本地由行组件各自控制且本页手动在末行传 false；主题里关闭分组分隔线的开关对本页不起作用 |
| D-6 | 组内上下内边距 | 上游 `SplicedColumnGroup.kt:81` `Column(modifier.padding(top = 8.dp, bottom = 8.dp))`；`:82-87` 标题 `Modifier.padding(start = 16.dp, bottom = 8.dp)` | 本地 `UiSection.ets:40` 标题 `padding({ left: ROW_PADDING_H, top: SECTION_TITLE_TOP, bottom: SECTION_TITLE_BOTTOM })`；`:42-45` 卡片 `Column().margin({ left: 16, right: 16 })`（卡片内无统一 top/bottom padding，由行组件 `UiSlider.ets:66` / `UiAction` 各自给） | 偏差 | ⚠* 上下游都有标题与卡片的间距，来源不同；数值需上机比对，静态判轻微 |
| D-7 | 组间距 | 上游 `SplicedColumnGroup` 无组间 margin，由 LazyColumn item 间自然排列（本页每组一个 item） | 本地 `UiSection.ets:57` `.margin({ bottom: SECTION_GAP })` | 偏差 | ⚠* 本地有统一组间距常量，上游靠 item 排列；本页 5 组视觉间距需上机核实 |

#### 第 4 节结论汇总

`✓ 3 / ⚠ 1 / ⚠* 3 / ❓ 0 / 🚫 0`

1. 本页五个 `UiSection` 读的是 `themeGroupRadius`（`UiSection.ets:17/:47`），与"关闭设置分组圆角"开关联动，**不存在**备份页/设置页那种读错键的缺陷；`docs/BUGS.md` 中相关关键词 0 命中。
2. 五个组标题逐字一致（上游 strings.xml / 本地页面 `:156`–`:178`）。
3. 唯一真差距是分隔线控制权：上游由组容器按主题开关统一控制（`SplicedColumnGroup.kt:47-49/:141-147`），本地由每行 `showDivider` 手动控制；主题开关对本页无效。

### 第 5 节 HTTP 缓存节（全页最要紧）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 封面缓存"显示的大小"算什么 | 上游 `ViewModel.kt:82` `coverCacheSizeMb = getHttpCacheSize(HttpCacheType.COVER) / (1024.0 * 1024.0)`；`HttpHelper.kt:177-181` `val dir = File(appCtx.cacheDir, type.dirName)`，`COVER` 的 `dirName = "http_cache"`（`:173`）→ 只算 `cacheDir/http_cache` 一个目录 | 本地 `AppDownloadCacheSettingsPage.ets:52` ``const dir = `${context.filesDir}/covers`;``，`:55-59` `listFileSync` + `statSync().size` 累加 + `.toFixed(1)` → 算 `filesDir/covers` | 偏差 | ⚠ 两侧算的是不同目录：上游 HTTP 响应缓存目录，本地导入书内嵌封面目录 |
| E-2 | 封面缓存"清理"清什么 | 上游 `ViewModel.kt:95` `clearHttpCache(HttpCacheType.COVER)`；`HttpHelper.kt:183-194` COVER 分支 `:189` `okHttpClient.cache?.delete()` + `:190` `io.legado.app.help.coil.CoverFileCache.clear()`（注释 `:185-187` 明说 CoverFileCache 在 `filesDir/cover_cache`） | 本地 `:80` ``const dir = `${context.filesDir}/covers` ``，`:84` ``fileIo.unlinkSync(`${dir}/${name}`)``，`:87` 重算 detail | 偏差 | ⚠ 上游清 `http_cache` 的 OkHttp 缓存 **加** `filesDir/cover_cache`；本地只清 `filesDir/covers` |
| E-3 | 上游自身"显示"与"清"不是同一批文件 | 上游 `HttpHelper.kt:177-181` 显示只走 `cacheDir/http_cache`；`:189-190` 清理还多清 `filesDir/cover_cache`（注释明说它"不在清除缓存目录扫描范围内"） | 本地 `:52`/`:80` 显示与清理同为 `filesDir/covers`，是同一批文件；但 `cover_cache` 两者都不碰 | 偏差 | ⚠ 上游这处不自洽是任务书第 5 节给的判据来源。**用户已决定：以上游行为为准**——本地按上游口径补齐 `cover_cache` 的统计与清理（阶段 C4），即照搬"显示与清理不是同一批文件"的行为，不统一到单一目录。原验证方式（上机分别往两个目录放已知大小的测试文件，点一次"封面缓存"后 `ls` 看哪个消失、detail 变没变）留作阶段 C4 验收，未上机 |
| E-4 | 本地第二个封面目录 | 上游 `HttpHelper.kt:190` `CoverFileCache.clear()` 清 `filesDir/cover_cache`（一个目录，与显示口径不同） | 本地 `data/CoverCacheService.ets:32` `const CACHE_DIR_NAME: string = 'cover_cache';`，`:56` ``const dir = `${context.filesDir}/${CACHE_DIR_NAME}` ``；`:23-24` `CACHE_MAX_BYTES = 100 * 1024 * 1024`；`:204-217` `clear()` 清目录并在 `:215 lastTrimTime = 0`、`:216 resolvedCache.clear()`；`:245-258` `totalBytes()` 只统计 cover_cache | 偏差 | ⚠ 本地 `cover_cache` 是真实存在且与上游 `CoverFileCache` 对应的目录，但**本页既不统计也不清理它**；页面 `:66-92` 只操作 `covers`。`CoverCacheService.clear()` 已实现内存态清理，页面从未调用它 |
| E-5 | 漫画缓存行是否存在 | 上游 `Screen.kt:82-98` `ClickableSettingItem(title = stringResource(R.string.manga_cache), description = stringResource(R.string.cache_size_mb, state.mangaCacheSizeMb), onClick = { ShowDialog(ClearMangaCache) })`；`strings.xml:2100` `<string name="manga_cache">漫画缓存</string>` | 本地 `AppDownloadCacheSettingsPage.ets` 中 `grep -n '漫画缓存\|mangaCache\|MangaCache'` **0 命中**（退出码 1）；全仓 `grep -rn 'manga_cache' entry/src/main/ets --include=*.ets` **0 命中**（退出码 1）。页面 `:169` 的「漫画保留数量」是 `comicKeepCount` 滑块，不是清缓存行 | 偏差 | ⚠ 用户少一行：上游能看漫画 HTTP 缓存大小并点清，本地没有对应入口 |
| E-6 | 漫画缓存"等价物"判定（三选一） | 上游 `mangaCacheSizeMb` 来自 `getHttpCacheSize(MANGA)`（`HttpHelper.kt:173` `MANGA("manga_cache", 100L*1024*1024)`），清时 `:192` `okHttpClientManga.cache?.delete()` —— 是 **OkHttp 协议层响应缓存** | 本地 `bookSource/OnlineBookService.ets:16` `const CACHE_DIR='online_book_cache'`（注释 `:15` 对应上游 `book_cache/`），`:217-243` `clearBookCache()` 删 `.nb` 章节正文；`bookSource/BookImageService.ets:23` `const IMAGE_DIR='images'`，`:226-245` `clearImages()` 删正文图片目录 | 偏差 | ⚠ **结论：等价物存在但语义不同。** 本地 `online_book_cache` / `images` 是"业务落盘的章节正文/图片"（可清腾空间），上游 `manga_cache` 是"HTTP 协议层响应缓存"（OkHttp Cache）。两者不是同一批数据、同一层实现。**用户已决定：漫画相关能力放范围外，不补「漫画缓存」行**（包括不复用本地目录）；不补一个点了没用的假行。页面 `AppDownloadCacheSettingsPage.ets:169`「漫画保留数量」滑块保留现状、标范围外，不接消费链 |
| E-7 | 封面缓存行 detail 文案 | 上游 `Screen.kt:72-73` `description = stringResource(R.string.cache_size_mb, state.coverCacheSizeMb)`；`strings.xml:2101` `<string name="cache_size_mb">%1$.1f MB</string>` → 渲染 `X MB` | 本地 `:157` ``detail: `当前 ${this.coverCacheSize}` ``，`:59` ``return `${(total / 1024 / 1024).toFixed(1)} MB` `` → 渲染 `当前 X MB` | 偏差 | ⚠ 本地多"当前 "前缀，且格式串写法不同（上游 `%1$.1f MB` 格式化 Double，本地 `.toFixed(1)` 拼字符串）；数值均保留 1 位小数 |

#### 第 5 节结论汇总

`✓ 0 / ⚠ 7 / ⚠* 0 / ❓ 0 / 🚫 0`

1. 上游封面缓存显示 `cacheDir/http_cache`（`HttpHelper.kt:177-181`）、清理连 `filesDir/cover_cache` 一起（`:189-190`），两者本就不是同一批文件；本地显示与清都是 `filesDir/covers`（`AppDownloadCacheSettingsPage.ets:52/:80`），且页面从不碰 `cover_cache`（`CoverCacheService.ets:32/:56`）。用户已决定以上游行为为准（阶段 C4 按上游口径补齐 `cover_cache` 统计与清理）。
2. 本地缺「漫画缓存」行（0 命中），但本地有 `online_book_cache`（`OnlineBookService.ets:16`）与 `images`（`BookImageService.ets:23`）两个落盘缓存目录——三选一结论是**等价物存在但语义不同**，不是"确实没有"。
3. `CoverCacheService.clear()`（`CoverCacheService.ets:204-217`）本身已清 `resolvedCache` 与 `lastTrimTime`，但本页没调它；阶段 C4 接通时必须调这个方法，而不是自己 `unlinkSync` 完事。

### 第 6 节 下载节

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 节标题 | 上游 `Screen.kt:100` `SplicedColumnGroup(title = stringResource(R.string.download_setting))`；`strings.xml:2102` `<string name="download_setting">下载</string>` | 本地 `:159` `UiSection({ title: '下载' }) {` | — | ✓ |
| F-2 | 更新和搜索线程 · 标题与描述 | 上游 `Screen.kt:102-103` `title = stringResource(R.string.threads_num_title)`、`description = stringResource(R.string.threads_num_summary)`；`strings.xml:310/311`＝「更新和搜索线程」/「控制更新和搜索线程的并发数量。数值越高越不稳定」 | 本地 `:160` `title: '更新和搜索线程', detail: '控制更新和搜索线程的并发数量。数值越高越不稳定'` | — | ✓ 逐字一致 |
| F-3 | 更新和搜索线程 · 范围 | 上游 `Screen.kt:106` `valueRange = 1f..256f` | 本地 `:160` `minValue: 1, maxValue: 256` | — | ✓ |
| F-4 | 更新和搜索线程 · 步长 | 上游 `SliderSettingItem.kt:45-47` 签名 `steps: Int = 0`，本行（`:101-110`）未传 → `steps = 0` 表示连续浮点、`snap()`（`:67-68`）取整 | 本地 `UiSlider.ets:18` `@Prop stepValue: number = 1`，本行未传 → 步长 1 | 偏差 | ⚠* 上游连续（手指位置取整落点）、本地离散 1；本行整数范围内落点相同 |
| F-5 | 书籍缓存下载线程 · 标题与描述 | 上游 `Screen.kt:113-114` `title = stringResource(R.string.cache_book_threads_num_title)`、`description = stringResource(R.string.cache_book_threads_num_summary)`；`strings.xml:312/313`＝「书籍缓存下载线程」/「控制离线缓存章节下载的并发数量。数值越高越不稳定」 | 本地 `:161` `title: '书籍缓存下载线程', detail: '控制离线缓存章节下载的并发数量。数值越高越不稳定'` | — | ✓ 逐字一致 |
| F-6 | 书籍缓存下载线程 · 范围 | 上游 `Screen.kt:119` `valueRange = 1f..CacheBook.maxDownloadConcurrency.toFloat()`；`CacheBook.kt:50` `const val maxDownloadConcurrency = 8` → 1..8 | 本地 `:161` `minValue: 1, maxValue: 8` | — | ✓ |
| F-7 | 书籍缓存下载线程 · 默认值参数与模型默认值 | 上游 `Screen.kt:118` `defaultValue = CacheBook.maxDownloadConcurrency.toFloat()`（＝8f），而 `DownloadCacheSettings.kt:8` `cacheBookThreadCount = 16` —— 上游自身不一致；`CacheBook.kt:79` 真消费 `coerceIn(1, maxDownloadConcurrency)` 把 16 夹到 8 | 本地 `UiSlider` 无 defaultValue 参数、`CacheSettingsRepository.ets:46` `bookDownloadThreads: 8` | 偏差 | ⚠* 数值落点同为 8，成因不同（上游夹逼、本地默认就是 8）；本地缺「默认」按钮，详见第 11 节 |
| F-8 | 向后预下载 · 标题与描述 | 上游 `Screen.kt:128-132` `title = stringResource(R.string.pre_download)`、`description = stringResource(R.string.pre_download_s, settings.preDownloadNum)`；`strings.xml:1139/1141`＝「向后预下载」/「预先下载向后 %s 章正文」 | 本地 `:162` `title: '向后预下载'`，**无 detail 参数** | 偏差 | ⚠ 本地少一行描述：用户看不到"预先下载向后 N 章正文" |
| F-9 | 向后预下载 · 范围 | 上游 `Screen.kt:135` `valueRange = 0f..100f` | 本地 `:162` `minValue: 0, maxValue: 100` | — | ✓ |
| F-10 | 向前预下载 · 标题与描述 | 上游 `Screen.kt:142-146` `title = stringResource(R.string.pre_download_prev)`、`description = stringResource(R.string.pre_download_prev_s, settings.preDownloadNumPrev)`；`strings.xml:1142/1143`＝「向前预下载」/「预先下载向前 %s 章正文」 | 本地 `:163` `title: '向前预下载'`，**无 detail 参数** | 偏差 | ⚠ 本地少一行描述：用户看不到"预先下载向前 N 章正文" |
| F-11 | 向前预下载 · 范围 | 上游 `Screen.kt:149` `valueRange = 0f..100f` | 本地 `:163` `minValue: 0, maxValue: 100` | — | ✓ |
| F-12 | 第五行「整本正文内存缓存上限」 | 上游全仓 `grep -rn 'bookContentCache\|fullBookCache\|wholeBookCache' legado-with-MD3/app/src/main/java --include=*.kt` **0 命中**（退出码 0，无输出）；上游下载组只有 `:100-154` 四行 | 本地 `:165` `UiSlider({showDivider: false, title: '整本正文内存缓存上限', detail: '单位 MB；超过就不缓存整本正文', value: this.cacheSettings.bookContentCacheMb, minValue: 1, maxValue: 512, ...})`，注释 `:164` 写明「上游无此字段，本地架构差异引入」；`CacheSettingsRepository.ets:99-100` `bookContentCacheBytes` 由它派生，`BookRepository.ets:2275` 有真消费 | 偏差 | ⚠ 本地自造行，上游无对应物。**结论不是删**：它有真消费方（本地 `BookRepository.ets:2275`），留还是删由用户决定；阶段 C1 处理 |

#### 第 6 节结论汇总

`✓ 9 / ⚠ 3 / ⚠* 2 / ❓ 0 / 🚫 0`

1. 前四行标题、描述（除预下载两行）、范围逐字对得上（`Screen.kt:100-154` vs `:160-163`）；本地缺「预先下载向后/向前 %s 章正文」两条 detail（`strings.xml:1141/:1143`）。
2. 本地第五行「整本正文内存缓存上限」（`:165`）上游确无对应物（grep 0 命中），但它通过 `bookContentCacheBytes`（`CacheSettingsRepository.ets:99-100`）真被 `BookRepository.ets:2275` 读取，属"有消费的自造行"，由用户决定留删。
3. 「默认」按钮缺失：上游四行展开后都有（`SliderSettingItem.kt:166-181`），本地 `UiSlider` 无此概念——本节只记现象，组件级结论在第 11 节。消费链：本地 `updateSearchThreads` 有 2 处真消费（`AutoChangeSource.ets:30`、`TocRefreshQueue.ets:34`），`bookDownloadThreads`/`preloadBehind`/`preloadAhead` 各 0 处（见第 12 节）。

### 第 7 节 图片缓存节

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 节标题 | 上游 `Screen.kt:156` `SplicedColumnGroup(title = stringResource(R.string.image_cache))`；`strings.xml:2103` `<string name="image_cache">图片缓存</string>` | 本地 `:167` `UiSection({ title: '图片缓存' }) {` | — | ✓ |
| G-2 | 图片绘制缓存 · 标题 | 上游 `Screen.kt:158` `title = stringResource(R.string.bitmap_cache_size)`；`strings.xml:1362`＝「图片绘制缓存」 | 本地 `:168` `title: '图片绘制缓存'` | — | ✓ |
| G-3 | 图片绘制缓存 · 范围 | 上游 `Screen.kt:165` `valueRange = 1f..2047f` | 本地 `:168` `minValue: 1, maxValue: 2047` | — | ✓ |
| G-4 | 图片绘制缓存 · detail 渲染 | 上游 `Screen.kt:159-162` `description = stringResource(R.string.bitmap_cache_size_summary, settings.bitmapCacheSize)`；`strings.xml:1361` `<string name="bitmap_cache_size_summary">当前最大缓存 %1$s MB</string>`（字符串占位 `%1$s`）→ 渲染「当前最大缓存 N MB」 | 本地 `:168` ``detail: `当前最大缓存 ${this.cacheSettings.imageDrawCacheMb} MB` ``（模板插值）→ 渲染「当前最大缓存 N MB」 | — | ✓ 渲染逐字一致；上游 `%1$s`、本地模板插值是各自的写法，落点相同 |
| G-5 | 图片绘制缓存 · 业务消费 | 上游 `ViewModel.kt:54-59` `is SetBitmapCacheSize -> update { ... }; ImageProvider.bitmapLruCache.resize(ImageProvider.cacheSize)`（改值立即重设 LRU）；`ImageProvider.kt:52` `cacheSettingsGateway.currentSettings.bitmapCacheSize.takeIf { it in 1..<2048 }` 决定 LRU 上限 | 本地 `grep -rn 'imageDrawCacheMb' entry/src/main/ets --include=*.ets` 命中 6 行，全在 `CacheSettingsRepository.ets:28/:49/:69/:94/:123` 与页面 `:168`（value/detail 同行计 1），**业务消费 0 处** | 偏差 | ⚠ 上游拨动立即改变图片 LRU 缓存大小，本地拨了没用。上游有明确消费点，本地没有——不是"幽灵字段"：本地有 `CoverCacheService`/`BookImageService` 可作接入口（阶段 C2） |
| G-6 | 漫画保留数量 · 标题 | 上游 `Screen.kt:172` `title = stringResource(R.string.image_retain_number)`；`strings.xml:1364`＝「漫画保留数量」 | 本地 `:169` `title: '漫画保留数量'` | — | ✓ |
| G-7 | 漫画保留数量 · 范围 | 上游 `Screen.kt:179` `valueRange = 0f..100f` | 本地 `:169` `minValue: 0, maxValue: 100` | — | ✓ |
| G-8 | 漫画保留数量 · detail 渲染 | 上游 `Screen.kt:173-176` `description = stringResource(R.string.image_retain_number_summary, settings.imageRetainNum)`；`strings.xml:1363` `<string name="image_retain_number_summary">保留已读章节数量 %s</string>`（`%s`，与上一行 `%1$s` 不同）→ 渲染「保留已读章节数量 N」 | 本地 `:169` ``detail: `保留已读章节数量 ${this.cacheSettings.comicKeepCount}` `` → 渲染「保留已读章节数量 N」 | — | ✓ 渲染逐字一致，注意上游两行占位符分别是 `%1$s` 与 `%s` |
| G-9 | 漫画保留数量 · 业务消费 | 上游 `BookHelp.kt:195` `if (!book.isImage \|\| cacheGateway.currentSettings.imageRetainNum == 0) { ... }`、`:199` `val startIndex = book.durChapterIndex - cacheGateway.currentSettings.imageRetainNum` —— 决定清理漫画图片时保留多少已读章节 | 本地 `grep -rn 'comicKeepCount' entry/src/main/ets --include=*.ets` 命中 6 行，全在 `CacheSettingsRepository.ets:29/:50/:70/:95/:124` 与页面 `:169`，**业务消费 0 处** | 偏差 | ⚠ 上游真消费（保留章节数），本地拨了没用。本地 `BookImageService.clearImages()`（`:226-245`）不读这个值，是未接入口；**用户已决定漫画能力范围外，该行保留现状、标范围外，不接消费链** |
| G-10 | 两行 defaultValue 与模型默认值 | 上游 `Screen.kt:164` `defaultValue = 32f` vs `DownloadCacheSettings.kt:4` `bitmapCacheSize = 50`；`Screen.kt:178` `defaultValue = 10f` vs `DownloadCacheSettings.kt:5` `imageRetainNum = 0` —— 上游两处自身不一致 | 本地 `UiSlider` 无 defaultValue 参数；`CacheSettingsRepository.ets:49` `imageDrawCacheMb: 50`、`:50` `comicKeepCount: 0`（与上游**模型**默认值一致） | 偏差 | ⚠* 本地默认取的是模型值 50/0，上游「默认」按钮填的是 32/10；上游这里不自洽，阶段 B1 本地写模型默认值 |

#### 第 7 节结论汇总

`✓ 7 / ⚠ 2 / ⚠* 1 / ❓ 0 / 🚫 0`

1. 两行标题、范围、detail 渲染逐字对得上（`Screen.kt:156-184` vs `:167-169`），注意上游两条 detail 占位符分别是 `%1$s`（`strings.xml:1361`）与 `%s`（`:1363`）。
2. 两行的**业务消费是真差距**：上游 `ImageProvider.kt:52` + `ViewModel.kt:54-59` 用 `bitmapCacheSize` 调 LRU，`BookHelp.kt:195/:199` 用 `imageRetainNum` 定保留章节；本地两个键零消费（grep 各 6 行全在仓储与页面）。
3. 这两个键的本地默认 50/0（`CacheSettingsRepository.ets:49/:50`）与上游模型默认值一致，与上游滑块 `defaultValue` 参数 32/10 不同——上游自身不一致，阶段 B1 本地按模型默认值写。

### 第 8 节 网络节

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 节标题 | 上游 `Screen.kt:186` `SplicedColumnGroup(title = stringResource(R.string.network))`；`strings.xml:2104` `<string name="network">网络</string>` | 本地 `:171` `UiSection({ title: '网络' }) {` | — | ✓ |
| H-2 | 用户代理 · 标题 | 上游 `Screen.kt:188` `title = stringResource(R.string.user_agent)`；`strings.xml:1286`＝「用户代理」 | 本地 `:173` `title: '用户代理'` | — | ✓ |
| H-3 | 用户代理 · 默认值参数 | 上游 `InputSettingItem.kt:33` `defaultValue: String? = ""`，本页未传（`:187-191`）→ `""` | 本地 `:173` `defaultValue: ''`（`UiInput.ets:27-28` 有同名字段） | — | ✓ |
| H-4 | 用户代理 · 行形态与按钮语义 | 上游 `InputSettingItem.kt:41-47` 展开灌入当前值、`:79` 默认只 `replace(...defaultValue)` 不收起不回调、`:81-84` 确定才 `onConfirm` + 收起 | 本地 `UiInput.ets:8-15` 注释「照上游 InputSettingItem」、`:79-117` 展开 + 默认（`:93-98` 只填回）+ 确定（`:100-106`） | — | ✓ 行为一致 |
| H-5 | 用户代理 · 设置值业务消费 | 上游 `HttpHelper.kt:101` `builder.addHeader(AppConst.UA_NAME, cacheSettingsGateway.currentSettings.userAgent)`、`BackstageWebView.kt:142` `settings.userAgentString = headerMap?.get(AppConst.UA_NAME) ?: cacheSettingsGateway.currentSettings.userAgent`、`AnalyzeUrl.kt:783` `return headerMap.get(UA_NAME, true) ?: cacheSettingsGateway.currentSettings.userAgent` —— 全局注入 HTTP/WebView 请求头；本页 `Screen.kt:189` `value = settings.userAgent` + `:190` `onConfirm` 写入 | 本地 `grep -rn 'userAgent' entry/src/main/ets --include=*.ets` 命中 7 行：`CacheSettingsRepository.ets:33/:52/:72/:97/:126` + 页面 `:173`(value)/`:174`(onConfirm)；**业务消费 0 处**。三处写死 UA：`bookSource/BookImageService.ets:158` `'Mozilla/5.0'`、`pages/ProfileSubPages.ets:4496` `headers['User-Agent'] = 'null'`、`readaloud/CloudTtsProviders.ets:777` `'Legado'` | 偏差 | ⚠ 本地设了没用：用户填 UA 后没有任何请求读它，三个网络点各自写死。阶段 C6 要接通或明确保留写死 |
| H-6 | Cronet 开关行 | 上游 `Screen.kt:193-200` `SwitchSettingItem(title = "Cronet", description = stringResource(R.string.pref_cronet_summary), checked = settings.cronetEnabled, onCheckedChange = {...})`；`strings.xml:1215` `<string name="pref_cronet_summary">使用 Cronet 网络组件</string>` | 本地页面 `:176` 注释「上游 pref_cronet_summary『使用 Cronet 网络组件』：Cronet 是 Chromium 网络栈，鸿蒙平台无此能力，整行删。」；`grep -n 'UiSwitch({' AppDownloadCacheSettingsPage.ets` **0 命中**（退出码 1） | 偏差 | ⚠ 本地整行删。"平台无此能力"理由**未取证**：`grep -ril 'cronet' "D:/Program Files/Huawei/DevEco Studio/sdk"` **0 命中**（退出码 0，目录存在），给不出 SDK 声明文件行号，按任务书 🚫 判据降级 ⚠。不写 🚫 |
| H-7 | Cronet 字段留在仓储 | 上游 `DownloadCacheSettings.kt:9` `val cronetEnabled: Boolean = false`，UI、字段、消费三位一体 | 本地 `CacheSettingsRepository.ets:35` `cronetEnabled: boolean;`、`:53` `cronetEnabled: false`，仓储 load/save（`:73/:98/:127`）仍在读写 | 偏差 | ⚠ 字段留、界面删、零消费三件事并存；`grep -rn 'cronetEnabled' entry/src/main/ets --include=*.ets` 命中 5 行全在仓储，无页面、无消费 |

#### 第 8 节结论汇总

`✓ 4 / ⚠ 3 / ⚠* 0 / ❓ 0 / 🚫 0`

1. 用户代理输入行的形态、默认值与按钮语义照足上游（`InputSettingItem.kt:41-47/:79-86` vs `UiInput.ets:8-15/:79-117`），但**设了没用**：本地三处写死 UA（`BookImageService.ets:158`、`ProfileSubPages.ets:4496`、`CloudTtsProviders.ets:777`），零消费（仓储 5 行 + 页面 2 行）。
2. Cronet 行删除理由无 SDK 行号证据（SDK 全目录 grep 0 命中），按任务书要求降级 ⚠「本地删行理由未取证」，不许写 🚫。上游该行仍存在（`Screen.kt:193-200`）。
3. `cronetEnabled` 字段在本地仓储保留但仍零消费（5 行全在仓储），字段留/界面删/零消费三件事分开记账。

### 第 9 节 高级节（本地语义差最大）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 节标题 | 上游 `Screen.kt:203` `SplicedColumnGroup(title = stringResource(R.string.other_setting))`；`strings.xml:105` `<string name="other_setting">高级</string>` | 本地 `:178` `UiSection({ title: '高级' }) {` | — | ✓ |
| I-2 | 清理缓存 · 标题与描述 | 上游 `Screen.kt:205-206` `title = stringResource(R.string.clear_cache)`、`description = stringResource(R.string.clear_cache_summary)`；`strings.xml:251/1035`＝「清理缓存」/「清除已下载书籍和字体缓存」 | 本地 `:179` `UiAction({ title: '清理缓存', detail: '清除已下载书籍和字体缓存', onSelect: () => this.confirmClearBookCache() })` | — | ✓ 文案逐字一致 |
| I-3 | 清理缓存 · 实际删什么 | 上游 `ViewModel.kt:102-106`：`clearBookCacheUseCase.executeAll()`（→ `BookHelp.kt:119-121` 删 `downloadDir/cacheFolderName`＝`externalFiles/book_cache` 图片缓存目录）+ `FileUtils.delete(appCtx.cacheDir.absolutePath)`（删整个 `cacheDir`，含 `http_cache`/`manga_cache`）+ `appCtx.externalCacheDir?.deleteRecursively()`；`ClearBookCacheUseCase.kt:9-11` 仅委托 | 本地 `:117-125` `clearBookCache()`：逐本 `BookRepository.discardImportedCopy(book)`（→ `BookRepository.ets:980-984` `fileIo.unlinkSync(book.contentPath)` **删导入书本体文件**）+ `BookRepository.clearChapterCache()`（清内存 Map，`:2256-2264`）；不删任何缓存目录 | 偏差 | ⚠ **根本不是同一件事**：上游清缓存目录（book_cache 图片 + cacheDir + externalCacheDir），本地删用户导入的书本体。用户点「清理缓存」，本地清的是书——这是本页最要紧的数据丢失风险，报告开头已点名 |
| I-4 | 清理缓存 · 删完的后果与二次确认 | 上游 `ViewModel.kt:102-106` 删的都是缓存目录，书本体与书目不动；对话框 `Screen.kt:231-240` 正文 `sure_del`「是否确认删除?」 | 本地 `:95-103` 同样有二次确认（message `'是否确认删除?'`），但删完 `book.contentPath` 文件后书本体没了，`:124` toast「已清理应用内正文副本与章节缓存」；`BookRepository.ets:1878-1885` 仅在 `deleteSource=true` 时调 `discardImportedCopy`，页面这里对**每一本**都调。删完书架上书是否还能打开取决于内容是否可再从原文件恢复——无二次说明、无「需要重新导入」提示 | 偏差 | ⚠ 上游删缓存不影响书；本地删书本体且提示里没说"需重新导入"，用户可能丢数据。阶段 C3 优先处理 |
| I-5 | 压缩数据库 · 标题与描述 | 上游 `Screen.kt:217-218` `title = stringResource(R.string.shrink_database)`、`description = stringResource(R.string.shrink_database_summary)`；`strings.xml:1558/1559`＝「压缩数据库」/「减小数据库文件的大小」 | 本地 `:180` `UiAction({showDivider: false, title: '压缩数据库', detail: '减小数据库文件的大小', onSelect: () => this.confirmVacuumDatabase() })` | — | ✓ 文案逐字一致 |
| I-6 | 压缩数据库 · 执行方式 | 上游 `DatabaseMaintenanceRepository.kt:10` `appDatabase.openHelper.writableDatabase.execSQL("VACUUM")` —— Android SQLite 原生 VACUUM | 本地 `:127-137` `vacuumDatabase()`：`const store = await RdbStore.getStore(context)`（`:131`）+ `await store.executeSql('VACUUM')`（`:132`）；`RdbStore.ets:36-51` 的 storeConfig 只有 `{name:'legado.db', securityLevel:S2}`，**无 WAL/journal 声明** | 偏差 | ⚠ 同为执行 `VACUUM` SQL，但 ArkTS RDB 与 Android SQLiteDatabase 不是同一套实现；本地无 WAL 判定、无事务包裹、无 checkpoint。不许写"等价" |
| I-7 | 压缩数据库 · 反馈与失败 | 上游动作在 ViewModel 内，对话框确认即触发，无 loading/进度 UI（本页无一次性 Effect，`Contract.kt:35` 空接口） | 本地 `:133` 成功 toast「数据库已压缩」、`:135` 失败 toast「数据库压缩失败」；`grep -n 'loading\|isVacuuming\|showSpinner' AppDownloadCacheSettingsPage.ets` **0 命中**（退出码 1），执行期间无 loading 态、按钮可重复点 | 偏差 | ⚠* 上游也无 loading（空 Effect），两侧都不阻止重复点；本地有成功/失败 toast 提示，属本地多出的反馈，影响低 |

#### 第 9 节结论汇总

`✓ 3 / ⚠ 3 / ⚠* 1 / ❓ 0 / 🚫 0`

1. **「清理缓存」语义差是全页最大**：上游 `ViewModel.kt:102-106` 清 `externalFiles/book_cache` + `cacheDir` 整目录 + `externalCacheDir`，本地 `AppDownloadCacheSettingsPage.ets:117-125` 逐本 `BookRepository.discardImportedCopy()` 删的是 `contentPath` 书本体（`BookRepository.ets:980-984`），配合相同文案「清除已下载书籍和字体缓存」会误导用户——阶段 C3 优先于一切。
2. 压缩数据库两侧都执行 `VACUUM`（`DatabaseMaintenanceRepository.kt:10` vs `:132`），但 ArkTS RDB 无 WAL 声明（`RdbStore.ets:36-51`）、无事务、无 checkpoint；判 ⚠，不写"等价"，阶段 C5 处理。
3. 两行文案逐字一致（`strings.xml:251/:1035/:1558/:1559`），二次确认都在；本地多出成功/失败 toast（`:133/:135`），上游空 Effect 无一次性事件。

### 第 10 节 四个确认对话框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 对话框数量 | 上游 `Screen.kt:231-273` 四个 `AppAlertDialog`：ClearBookCache / ClearCoverCache / ClearMangaCache / ShrinkDatabase（`:232`/`:243`/`:254`/`:265` 的 `show = state.dialog == ...`） | 本地三处 `showAlertDialog`：`:66-74` 封面缓存、`:95-103` 清理缓存、`:106-114` 压缩数据库；`grep -n 'showAlertDialog' AppDownloadCacheSettingsPage.ets` 命中 3 处（`:67`/`:96`/`:107`） | 偏差 | ⚠ 少一个：本地缺「漫画缓存」确认框，随第 5 节结论处理，不补假行 |
| J-2 | 清缓存 · 标题与正文 | 上游 `Screen.kt:234-235` `title = stringResource(R.string.clear_cache)`、`text = stringResource(R.string.sure_del)`；`strings.xml:683` `<string name="sure_del">是否确认删除?</string>`（**半角问号**） | 本地 `:97-98` `title: '清理缓存'`、`message: '是否确认删除?'`（半角问号） | — | ✓ 逐字一致（含半角 `?`） |
| J-3 | 清封面缓存 · 标题与正文 | 上游 `Screen.kt:245-246` `title = stringResource(R.string.cover_cache)`、`text = stringResource(R.string.sure_del)` →「封面缓存」/「是否确认删除?」 | 本地 `:68-69` `title: '封面缓存'`、`message: '是否确认删除?'` | — | ✓ 逐字一致 |
| J-4 | 清漫画缓存 · 标题与正文 | 上游 `Screen.kt:256-257` `title = stringResource(R.string.manga_cache)`、`text = stringResource(R.string.sure_del)` →「漫画缓存」/「是否确认删除?」 | 本地无对应对话框（0 命中，同上） | 偏差 | ⚠ 随第 5 节"等价物存在但语义不同"结论处理 |
| J-5 | 压缩数据库 · 标题与正文 | 上游 `Screen.kt:267-268` `title = stringResource(R.string.shrink_database)`、`text = stringResource(R.string.sure)`；`strings.xml:682` `<string name="sure">确认</string>` → 正文是「确认」，**不是**「是否确认删除?」 | 本地 `:108-109` `title: '压缩数据库'`、`message: '确认'` | — | ✓ 逐字一致（本地写对了"确认"，不是"是否确认删除?"） |
| J-6 | 按钮文案 | 上游 `AppAlertDialog.kt:40` `confirmText: String = "确定"`、`:44` `dismissText: String = "取消"`；本页四个对话框（`Screen.kt:231-273`）未传这两个参数 → 确认按钮文字「确定」、取消「取消」 | 本地 `:71-72`、`:100-101` `primaryButton: { value: '删除' }` / `secondaryButton: { value: '取消' }`；`:111-112` `primaryButton: { value: '确认' }` / `secondaryButton: { value: '取消' }` | 偏差 | ⚠ 上游确认按钮统一「确定」，本地清缓存/封面是「删除」、压缩是「确认」 |
| J-7 | 按钮左右顺序 | 上游 `AppAlertDialog.kt:74-90` Row 内**先** `SecondaryButton(dismissText)` **后** `PrimaryButton(confirmText)` → 「取消」在左、「确定」在右（Compose Row 从左到右） | 本地用系统 `showAlertDialog`，代码只给 `primaryButton`/`secondaryButton`（`:71-72/:100-101/:111-112`），左右排布由系统 API 决定，源码无行号可定 | 待确认 | ❓ 要验什么：本地两个按钮的实际左右位置是否与上游「取消左 / 确定右」一致。怎么验：`hdc shell uitest dumpLayout` 抓对话框树的按钮坐标，或 `snapshot_display` 截图比对。未上机，不下结论 |
| J-8 | 确认后 loading / 重复点 / 失败提示 | 上游四个对话框 `onConfirm` 都只 `onIntent(ConfirmDialog)`（`Screen.kt:236-238/:247-249/:258-260/:269-271`），动作在 `ViewModel.kt:89-110` 同步执行；`Contract.kt:35` 空 Effect 无一次性事件，无 loading 态、无重复点拦截 | 本地封面 `:67-73`、清缓存 `:95-103` 确认即调动作（同步/异步 `vacuumDatabase`），无 loading（grep 0 命中）、确认框 `autoCancel: true`；清理失败仅 `:89-90`/`:134-135` toast | 偏差 | ⚠* 两侧都无 loading、都不拦重复点（上游空 Effect，本地 0 命中）；本地多出失败 toast。可感知度低 |

#### 第 10 节结论汇总

`✓ 3 / ⚠ 3 / ⚠* 1 / ❓ 1 / 🚫 0`

1. 四个正文逐字对齐：三个 `sure_del`「是否确认删除?」（半角问号，`strings.xml:683`）与一个 `sure`「确认」（`:682`），本地 `:69/:98/:109` 写对。
2. 本地少「漫画缓存」确认框（3 vs 4），随第 5 节等价物结论处理；不补点了没用的假行。按钮文案差：上游统一「确定」（`AppAlertDialog.kt:40`），本地「删除/确认」（`:71/:100/:111`），阶段 B4 对齐。
3. 按钮左右顺序标 ❓：上游 Compose Row「取消左/确定右」有行号（`AppAlertDialog.kt:74-90`），本地用系统 `showAlertDialog` 源码无排布行号，需上机 dumpLayout 抓按钮坐标定，未上机不下结论。

### 第 11 节 设置项行的形态（组件级）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | Slider 行 · 折叠态 | 上游 `SliderSettingItem.kt:61` `var expanded by remember { mutableStateOf(false) }`；`:115-121` `onClick` 切换 `expanded`；折叠态显示「标题 + 当前值 + 描述」（`:77-84` `displayDescription`：`sliderValue != value` 时显示滑块临时值，否则 `description`） | 本地 `UiSlider.ets:37-43` `Slider({ value: this.value, min: this.minValue, max: this.maxValue, step: this.stepValue, style: SliderStyle.OutSet })` 常驻行内，无 `expanded` 状态；`grep -n 'expanded\|折叠' UiSlider.ets` 0 命中（退出码 1） | 偏差 | ⚠ **结构级差异**：上游折叠只看标题/值/描述、点开才出滑块，本地滑块一直摊在行里 |
| K-2 | Slider 行 · 展开后布局 | 上游 `SliderSettingItem.kt:123-183` 展开内容：`MiuixSlider` 在上方，`onValueChangeFinished`（`:135`）才提交；下方 `ConfirmDismissButtonsRow`（`:166-181`）——「编辑/滑块」切换与「默认」按钮，`onConfirm = onValueChange(defaultValue)`（`:181`）；拖动时 `:77-84` 描述区实时显示 `sliderValue` | 本地 `UiSlider.ets:47-53` `onChange((value, mode) => { if (mode===Moving\|\|mode===Click\|\|mode===End) { this.onChange(Math.round(value)); } })` —— 拖动/点击/松手都回调且立即写设置 | 偏差 | ⚠ 上游"松手才写、拖动只预览"，本地"拖动即写"；结构级差异，阶段 B1 处理 |
| K-3 | Slider 行 · 「默认」按钮 | 上游 `SliderSettingItem.kt:166-181` 展开后有「默认」按钮，`onConfirm = onValueChange(defaultValue)`（`:181`）；M3 分支 `:249-264` 同 | 本地 `UiSlider.ets` 全文 72 行无 defaultValue 参数、无「默认」按钮；`grep -n "Text('默认')\|defaultValue" AppDownloadCacheSettingsPage.ets` 命中 1 行＝`:173` 用户代理 `UiInput` 的 `defaultValue: ''`，滑块行无默认值、无默认按钮。补偿路径 `grep -n 'LongPress\|onLongClick\|双击\|重置\|reset\|Reset' AppDownloadCacheSettingsPage.ets` 0 命中：用户当前**没有恢复出厂值的入口** | 偏差 | ⚠ 缺「默认」按钮，且无其它补偿路径。上游 `defaultValue` 参数三处与模型默认值不一致（线程 8 vs 16、图片绘制 32 vs 50、漫画保留 10 vs 0），阶段 B1 本地「默认」按钮必须写**模型默认值**，不照抄上游参数 |
| K-4 | Input 行 · 形态 | 上游 `InputSettingItem.kt:41-47` 展开灌入当前值、`:79` 默认只填回不回调、`:81-84` 确定才 `onConfirm` + 收起；`Screen.kt:187-191` 用户代理用它 | 本地 `UiInput.ets:8-15` 注释「照上游 InputSettingItem」、`:79-117` 展开 + 默认（`:93-98`）+ 确定（`:100-106`） | — | ✓ 形态一致 |
| K-5 | Clickable 行 · 形态 | 上游 `ClickableSettingItem.kt:17-55` 整行 `onClick`，右侧 `ChevronRight` 箭头 + detail 文本；用于 HTTP 缓存两行与高级两行（`Screen.kt:68-98/:203-227`） | 本地 `UiAction.ets:24-36` props title/detail/option/swatchColor、`showDivider: boolean = true`；`:57-118` 整行 `onClick` + 右箭头；用于封面缓存（`:157`）与高级两行（`:179-180`） | — | ✓ 形态一致（本地缺漫画缓存那行，随第 5 节处理） |
| K-6 | 改 `UiSlider` 的影响面（阶段 B1 甲方案） | 上游组件只服务本页形态，无跨页复用问题 | 本地 `grep -rn 'UiSlider(' entry/src/main/ets --include=*.ets` 共 **29 个调用点**，涉及 6 个消费文件：`components/settings/TopBottomBarSettingsSheet.ets`（7 处：136/147/156/165/174/184/193）、`pages/AppDownloadCacheSettingsPage.ets`（7 处：160/161/162/163/165/168/169）、`pages/CastCapsuleStylePage.ets`（5 处：292/366/383/400/416）、`pages/ExploreShowPage.ets`（1 处：1268）、`pages/ReaderSettingsPage.ets`（3 处：2079/2202/2232）、`pages/ThemeSettingsPage.ets`（6 处：896/950/969/985/1019/1027）；`grep -rln 'UiSlider'` 另命中 `components/theme/BackgroundImageManageSheet.ets`（无 `UiSlider(` 调用点，需单独核） | 偏差 | ⚠ **用户已决定走甲方案**：改 `UiSlider.ets`，影响 6 个文件 29 个调用点；不走乙（本页内联）。「默认」按钮写模型默认值 16/50/0，不抄上游 defaultValue 参数 8/32/10。阶段 B 暂不开始，改造待执行 |

#### 第 11 节结论汇总

`✓ 2 / ⚠ 4 / ⚠* 0 / ❓ 0 / 🚫 0`

1. `UiSlider` 与上游 `SliderSettingItem` 是**结构级差异**（`SliderSettingItem.kt:61/:115-121/:123-183` vs `UiSlider.ets:37-53`）：折叠态 vs 常驻滑块、松手才写 vs 拖动即写、有默认按钮 vs 无。阶段 B1 必须处理。
2. 本地缺「默认」按钮且无补偿路径，用户无法把值恢复到出厂设置；上游的 defaultValue 参数自身三处不一致，本地「默认」按钮要写模型默认值（`CacheSettingsRepository.ets:45/:49/:50` 等）。
3. 改造面已量化：`UiSlider(` 29 调用点、6 个消费文件（见上表行号），用户已选甲方案（改 `UiSlider.ets`，6 文件 29 调用点）；阶段 B 暂不开始，改造待执行。

## 三、后端对照

第 1–11 节讲界面属性（第二节）；第 12、13 节讲的是数据层字段与清理副作用（`CacheSettingsRepository` 字段、`CoverCacheService` / `BookRepository` 的删除语义、`VACUUM`），不是界面属性，按模板归后端。这两节的表是 6 列字段表与 5 列动作表，无法无歧义映射到六列属性表，故连同行号与代码原文按原文照录；结论符号以各节结论汇总为准（第 12 节 ✓ 8 / ⚠ 5，第 13 节 ⚠ 4）。

### 第 12 节 数据层

上游 `DownloadCacheSettings.kt:3-12` 8 字段；本地 `CacheSettingsRepository.ets:10-36` 15 字段。并列表：

| 上游字段 | 上游默认 | 本地字段 | 本地默认 | 界面有没有 | 业务消费处数 |
|---|---|---|---|---|---|
| `bitmapCacheSize`（`:4`） | `50` | `imageDrawCacheMb`（`:28`） | `50`（`:49`） | 有，`:168` 滑块 | 0（`grep -rn 'imageDrawCacheMb'` 6 行全在仓储 `:28/:49/:69/:94/:123` 与页面 `:168`） |
| `imageRetainNum`（`:5`） | `0` | `comicKeepCount`（`:29`） | `0`（`:50`） | 有，`:169` 滑块 | 0（6 行全在仓储 `:29/:50/:70/:95/:124` 与页面 `:169`） |
| `preDownloadNum`（`:6`） | `10` | `preloadBehind`（`:26`） | `10`（`:47`） | 有，`:162` 滑块 | 0（7 行＝仓储 `:26/:47/:67/:92/:121` + `ReadAloudSettingsRepository.ets:74` 注释 + 页面 `:162`） |
| `preDownloadNumPrev`（`:7`） | `0` | `preloadAhead`（`:27`） | `0`（`:48`） | 有，`:163` 滑块 | 0（6 行全在仓储 `:27/:48/:68/:93/:122` 与页面 `:163`） |
| `threadCount`（`:8`） | `16` | `updateSearchThreads`（`:24`） | `16`（`:45`） | 有，`:160` 滑块 | 2（`AutoChangeSource.ets:30` 读、`:88-89` 并发窗；`TocRefreshQueue.ets:34` 读、`:91-95` 并发批） |
| `cacheBookThreadCount`（`:9`） | `16` | `bookDownloadThreads`（`:25`） | `8`（`:46`） | 有，`:161` 滑块 | 0（6 行全在仓储 `:25/:46/:66/:91/:120` 与页面 `:161`）。上游此处 `CacheBook.kt:79` `coerceIn(1, maxDownloadConcurrency=8)` 真消费、默认值 16 被夹到 8 |
| `userAgent`（`:10`） | `""` | `userAgent`（`:33`） | `''`（`:52`） | 有，`:173-174` 输入框 | 0（7 行＝仓储 `:33/:52/:72/:97/:126` + 页面 `:173/:174`）；三处写死 UA 见第 8 节 |
| `cronetEnabled`（`:11`） | `false` | `cronetEnabled`（`:35`） | `false`（`:53`） | **无**，页面 `:176` 注释整行删 | 0（5 行全在仓储 `:35/:53/:73/:98/:127`） |
| （上游无对应） | — | `httpCacheSeconds`（`:12`） | `0`（`:39`） | 无 | 0 |
| （上游无对应） | — | `preloadChapterCount`（`:14`） | `10`（`:40`） | 无 | 0 |
| （上游无对应） | — | `bookContentCacheBytes`（`:16`） | `32*1024*1024`（`:41`） | 无（派生量） | 1（`BookRepository.ets:2275` 真消费；`:100/:112` 由 MB 派生、不落盘） |
| （上游无对应） | — | `coverCacheBytes`（`:18`） | `0`（`:42`） | 无 | 0 |
| （上游无对应） | — | `imageCacheBytes`（`:20`） | `50*1024*1024`（`:43`） | 无 | 0 |
| （上游无对应） | — | `clearCacheOnExit`（`:22`） | `false`（`:44`） | 无 | 0 |
| （上游无对应） | — | `bookContentCacheMb`（`:31`） | `32`（`:51`） | 有，`:165` 自造行 | 2（派生 `:100/:112`；派生值被 `BookRepository.ets:2275` 读，严口径 0） |

#### 三处默认值不一致（上游自身也不一致）

| 行 | 上游滑块 `defaultValue` | 上游模型默认 | 本地模型默认 | 说明 |
|---|---|---|---|---|
| 线程 | `Screen.kt:105` `defaultValue = 8f` | `DownloadCacheSettings.kt:8` `threadCount = 16` | `CacheSettingsRepository.ets:45` `updateSearchThreads: 16` | 上游「默认」按钮填 8，本地模型默认 16 |
| 图片绘制 | `Screen.kt:164` `defaultValue = 32f` | `DownloadCacheSettings.kt:4` `bitmapCacheSize = 50` | `CacheSettingsRepository.ets:49` `imageDrawCacheMb: 50` | 上游「默认」按钮填 32，本地模型默认 50 |
| 漫画保留 | `Screen.kt:178` `defaultValue = 10f` | `DownloadCacheSettings.kt:5` `imageRetainNum = 0` | `CacheSettingsRepository.ets:50` `comicKeepCount: 0` | 上游「默认」按钮填 10，本地模型默认 0 |

三处都是**上游的 `defaultValue` 参数独立于 `DownloadCacheSettings` 默认值**，本地模型默认值与上游模型默认值一致。结论：不是本地错，而是"两边都错得不一样"；阶段 B1 本地「默认」按钮写模型默认值（16/50/0），不抄上游参数。

#### 落盘键名与仓储名

上游偏好键名见 `PreferKey.kt:130/131` 等（`bitmapCacheSize`/`imageRetainNum` 等），本地 `CacheSettingsRepository.ets:78` `private static readonly preferenceName: string = 'legado_cache_settings'`，`:114-127` 用字段名直接作 key（`store.put('updateSearchThreads', ...)` 等）。本地仓储名独立，`grep -rn "legado_cache_settings" entry/src/main/ets --include=*.ets` 命中 1 行（仅 `:78` 定义），与其它仓储无同名冲突。

#### 第 12 节结论汇总

`✓ 8 / ⚠ 5 / ⚠* 0 / ❓ 0 / 🚫 0`

1. 8 个上游字段本地全有对应物，字段名/默认值与**上游模型**一致（`DownloadCacheSettings.kt:3-12` vs `CacheSettingsRepository.ets:38-54`），唯一例外是 `cacheBookThreadCount` 上游模型 16 / 本地 8（上游被 `CacheBook.kt:79` 夹到 8，落点相同）。
2. 本地多出 7 个字段：`httpCacheSeconds`/`preloadChapterCount`/`coverCacheBytes`/`imageCacheBytes`/`clearCacheOnExit` 零消费、`bookContentCacheBytes` 有 1 处真消费、`bookContentCacheMb` 是它的派生源——阶段 C1 逐个决定接或删。
3. 三处默认值不一致是上游自身行为（`Screen.kt:105/:164/:178` vs `DownloadCacheSettings.kt:8/:4/:5`），本地模型默认值与上游模型一致；真消费只有 `updateSearchThreads`(2) 与 `bookContentCacheBytes`(1)，其余 6 键零消费。

### 第 13 节 副作用与清理语义

| 动作 | 上游删哪些路径 | 本地删哪些路径 | 内存缓存要跟着清什么 | 删完界面重算什么 |
|---|---|---|---|---|
| 清封面缓存 | `ViewModel.kt:95` `clearHttpCache(HttpCacheType.COVER)` → `HttpHelper.kt:189` `okHttpClient.cache?.delete()`（清 `cacheDir/http_cache` 的 OkHttp 缓存文件）+ `:190` `io.legado.app.help.coil.CoverFileCache.clear()`（清 `filesDir/cover_cache`） | `:76-92` `doClearCoverCache()`：遍历 `filesDir/covers`（`:80`）并 `fileIo.unlinkSync`（`:84`）；**不清 `cover_cache`、不清 `CoverCacheService` 的内存态** | 上游 `CoverFileCache.clear()` 内部清自己的内存映射（`:190` 调用点）；本地 `CoverCacheService.clear()`（`:204-217`）会清 `resolvedCache`（`:216`）与 `lastTrimTime`（`:215`），页面没调——不清会指向已删文件 | 上游 `ViewModel.kt:96` `coverCacheSizeMb = 0.0f`（界面数字立即归零）；本地 `:87` `this.coverCacheSize = this.computeCoverCacheSizeMb()` 重算（结果与删的目录一致） |
| 清漫画缓存 | `ViewModel.kt:99` `clearHttpCache(HttpCacheType.MANGA)` → `HttpHelper.kt:192` `okHttpClientManga.cache?.delete()`（清 `cacheDir/manga_cache`，**不清 CoverFileCache**）；`ViewModel.kt:100` `mangaCacheSizeMb = 0.0f` | 本地页面无此动作（grep 0 命中，第 5 节）；本地 `OnlineBookService.clearBookCache()`（`:217-243`）与 `BookImageService.clearImages()`（`:226-245`）是**不同语义**的目录 | 无对应物 | 上游 `:100` 数字归零；本地无对应 |
| 清书籍缓存 | `ViewModel.kt:102-106`：`clearBookCacheUseCase.executeAll()`（→ `BookHelp.kt:119-121` 删 `externalFiles/book_cache` 图片缓存目录） + `FileUtils.delete(appCtx.cacheDir.absolutePath)`（删整个 cacheDir） + `appCtx.externalCacheDir?.deleteRecursively()`（删外置 cache 目录） | `:117-125` `clearBookCache()`：逐本 `BookRepository.discardImportedCopy(book)`（→ `BookRepository.ets:980-984` `fileIo.unlinkSync(book.contentPath)` **删导入书本体文件**）+ `BookRepository.clearChapterCache()`（`:123`） | 本地 `clearChapterCache()`（`:2256-2264`）清：`chapterCache`（换 Map）、`cachedBookContentKey`/`cachedBookContent`、`cachedWindowBookKey`/`cachedWindowStartByte`/`cachedWindowBytes`、`chapterCharRanges.clear()`。**不清**静态字段 `effectiveRuleIdsByChapter`（`:214`）、`effectiveRuleCacheOrder`（`:215`）、`removeRepeatedTitleByChapter`（`:220`）、`saveQueue`（`:221`）、`onlineProvider`（`:228`）；这些是规则/去重/保存队列/provider 缓存，与章节内容缓存同生命周期但没被清。上游无"内存章节 Map"概念（用数据库+文件） | 上游无界面数字要重算（`bookCacheCleanup` 不显示在 UiState）；本地 `:124` toast「已清理应用内正文副本与章节缓存」，没有封面/漫画数字要重算 |
| 压缩数据库 | `ViewModel.kt:107` → `DatabaseMaintenanceRepository.kt:10` `appDatabase.openHelper.writableDatabase.execSQL("VACUUM")`，SQLite 原生 VACUUM（WAL 下 SQLite 自动处理） | `:127-137` `vacuumDatabase()`：`await store.executeSql('VACUUM')`（`:132`）；`RdbStore.ets:36-51` 无 WAL/journal 声明，无事务、无 checkpoint | 无内存缓存要清 | 上游无数字重算；本地 `:133` toast「数据库已压缩」 |

#### 静态字段逐个核（本地 BookRepository）

`grep -n 'static .*=' entry/src/main/ets/data/BookRepository.ets` 命中 35 行，其中**缓存类静态字段** 12 个：`:214 effectiveRuleIdsByChapter`（Map）、`:215 effectiveRuleCacheOrder`（数组）、`:220 removeRepeatedTitleByChapter`（Map）、`:221 saveQueue`（Promise）、`:223 chapterCache`（Map）、`:228 onlineProvider`（对象）、`:290/:291 cachedBookContentKey/cachedBookContent`、`:302/:303/:304 cachedWindowBookKey/cachedWindowStartByte/cachedWindowBytes`、`:313 chapterCharRanges`（Map）。`clearChapterCache()`（`:2256-2264`）清了 `:223/:290/:291/:302/:303/:304/:313` 共 7 个，剩 `:214/:215/:220/:221/:228` 共 5 个未清——这是"清完章节缓存后内存里还留着什么"的确切清单，不靠猜。

#### 第 13 节结论汇总

`✓ 0 / ⚠ 4 / ⚠* 0 / ❓ 0 / 🚫 0`

1. 清封面缓存：上游清 `cacheDir/http_cache`（OkHttp）+ `filesDir/cover_cache`（`HttpHelper.kt:189-190`），本地清 `filesDir/covers`（`:80/:84`）；`CoverCacheService.clear()`（`:204-217`）已清内存态但页面从未调用。
2. 清书籍缓存：上游清缓存目录（`BookHelp.kt:119-121` + `ViewModel.kt:103-105`），本地删书本体（`BookRepository.ets:980-984`）+ 清 7 个内存缓存字段（`:2256-2264`），剩 5 个静态缓存字段未清。
3. 压缩数据库两侧都执行 VACUUM，但本地无 WAL 声明（`RdbStore.ets:36-51`）、无事务/checkpoint、无 loading；阶段 C5 补强。

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 第 1 节 页面边界与入口 | 7 | 4 | 3 | 0 | 0 | 0 | 57.1% |
| 第 2 节 顶栏 | 10 | 2 | 6 | 2 | 0 | 0 | 20.0% |
| 第 3 节 内容容器与内边距 | 7 | 1 | 2 | 4 | 0 | 0 | 14.3% |
| 第 4 节 区块容器 | 7 | 3 | 1 | 3 | 0 | 0 | 42.9% |
| 第 5 节 HTTP 缓存节（全页最要紧） | 7 | 0 | 7 | 0 | 0 | 0 | 0.0% |
| 第 6 节 下载节 | 12 | 7 | 3 | 2 | 0 | 0 | 58.3% |
| 第 7 节 图片缓存节 | 10 | 7 | 2 | 1 | 0 | 0 | 70.0% |
| 第 8 节 网络节 | 7 | 4 | 3 | 0 | 0 | 0 | 57.1% |
| 第 9 节 高级节（本地语义差最大） | 7 | 3 | 3 | 1 | 0 | 0 | 42.9% |
| 第 10 节 四个确认对话框 | 8 | 3 | 3 | 1 | 1 | 0 | 37.5% |
| 第 11 节 设置项行的形态（组件级） | 6 | 2 | 4 | 0 | 0 | 0 | 33.3% |
| 第 12 节 数据层 | 15 | 8 | 5 | 0 | 0 | 0 | 53.3% |
| 第 13 节 副作用与清理语义 | 4 | 0 | 4 | 0 | 0 | 0 | 0.0% |
| **合计** | **107** | **44** | **46** | **14** | **1** | **0** | **41.1%** |

一致率 = ✓ / 行数：**44 / 107 = 41.1%**。行数取各节表体实际行数（第 1–11 节按转换后的属性行；第 12 节 15、第 13 节 4），符号取每行第一个结论符号现算；符号合计 105 比行数 107 少 2，即第 12 节表体 15 行与其结论汇总 13 个属性的口径差。

**与原表汇总表的两处出入**（原文一字未改，见 5.2）：
1. 原表「全页结论计数合计」记 ✓ 46 / ⚠ 46 / ⚠* 14 / ❓ 1 / 🚫 0（行数合计 107）。现算 ✓ 44，差 2 全在第 6 节：原表汇总与该节小结都记 ✓ 9（该节合计 14 个属性），而该节表体只有 12 行、现算 ✓ 7 / ⚠ 3 / ⚠* 2。
2. 第 12 节表体 15 行、结论汇总记 13 个属性（✓ 8 / ⚠ 5），差 2 行是该节 7 行「上游无对应」本地独有字段的计法不同；第四节按表体 15 行作分母。

## 五、来源材料

### 5.1 本目录材料清单

| 文件 | 行数 | 提取情况 |
| --- | --- | --- |
| `property-diff-downloadcache.md`（本文件前身，改造前 439 行） | 439 | 第 1–13 节的表与正文全部提取进第二、三节；前导块、十问、附录、总览与拍板记录整体移入 5.2 |
| `downloadcache-impl-prompt.md` | 457 | 0 行提取：按模板第六节，任务书只提取已确认落地的行，本页阶段 B/C 一行未做；正文 0 处引用该文件（`grep 'downloadcache-impl-prompt'` 0 命中） |
| `README.md` | 19 | 0 行提取：只有目录说明与约定，无对照事实；正文 0 处引用（`grep 'README.md'` 0 命中） |

按模板第七节，来源材料原样保留、不改动 README；本册覆盖本目录全部材料。

### 5.2 原表沿革（原文照录）

各块按原文档顺序照录，标题层级统一降为四级/五级；原文里的交叉引用（如末节「见文件开头『本次没做的事』」）保留原样，所指内容已在本节第一条。

#### 本次没做的事

- 没上机：没启动模拟器，没跑 `hdc shell uitest dumpLayout` / `snapshot_display`，没在设备上点过任何一行。所有涉及"用户看到什么"的判断都来自静态代码与上游原文，不冒充已上机验证。
- 没改代码：`git status --short -- entry/` 与开工快照逐行一致，`git diff --stat` 为零。本报告之外没有产出任何 `.ets` 改动。
- 没改上游：`legado-with-MD3/` 一个字节都没写；开工 HEAD `bba5c64`，收工复核。
- 没改七表状态列：`docs/parity/*.md` 一个字节都没写。`docs/parity/BOOKSHELF.md:489` 的描述已过时，只在附录 A12 记录，不顺手修。
- 没核的东西：用户代理实际发出去的请求头（没抓包，也没上机）；`VACUUM` 在真机 RDB 上的执行耗时与返回码；两个缓存目录在真机上的实际文件数；模拟器是否被别的会话占用（没查，因为没计划上机）。
- 阶段 B / C 一行都没做。用户已就此报告给出拍板口径（见下「用户拍板记录」），并明确选择阶段 B 暂不开始；剩余的 ❓ 是仍需上机验证的项，不是执行默认动作。

#### 用户拍板记录（2026-11-27）

| 事项 | 用户决定 | 对照表落点 |
|---|---|---|
| 封面缓存口径 | 以上游行为为准；阶段 C4 按上游口径补齐 `cover_cache` 统计与清理，不统一到单一目录 | 第 5 节「上游自身显示与清不是同一批文件」行、十问第 4 问、总览第 1 项 |
| 漫画相关能力 | 放范围外，不实现；不补「漫画缓存」行；`AppDownloadCacheSettingsPage.ets:169`「漫画保留数量」保留现状、标范围外、不接消费链 | 第 5 节等价物判定行、第 7 节 `comicKeepCount` 行、十问第 5 问、总览第 2 项 |
| UiSlider 改造方案 | 甲方案：改 `UiSlider.ets`（6 文件 29 调用点），不走本页内联；「默认」按钮写模型默认值 16/50/0 | 第 11 节影响面行、总览第 3 项 |
| 阶段 B 启动 | 暂不开始；确认前不改 `entry/` 任何文件 | 总览第 6 项 |

本节记录的是用户决定，不是上游或本地的实测事实；实测对照仍见第 1–13 节。

#### 十问（每问带文件:行号）

**1. 八行控件，本地各有几行？** 逐行给"有/没有/有但不做同一件事"：
- 封面缓存：有（`AppDownloadCacheSettingsPage.ets:157`），但**不做同一件事**——上游显示/清 `cacheDir/http_cache` + `filesDir/cover_cache`（`HttpHelper.kt:177-181/:189-190`），本地显示/清 `filesDir/covers`（`:52/:80`）。
- 漫画缓存：没有（页面 `grep -n '漫画缓存\|mangaCache\|MangaCache'` 0 命中；上游 `Screen.kt:82-98`）。
- 更新和搜索线程：有（`:160`），数值范围一致（1..256），但零「默认」按钮、拖动即写（`UiSlider.ets:37-53`）。
- 书籍缓存下载线程：有（`:161`），范围 1..8，但上游真消费（`CacheBook.kt:79`）、本地零消费（`bookDownloadThreads` grep 6 行全在仓储与页面）。
- 向后预下载：有（`:162`），无 detail（上游 `strings.xml:1141`「预先下载向后 %s 章正文」），零消费。
- 向前预下载：有（`:163`），无 detail（上游 `strings.xml:1143`），零消费。
- 图片绘制缓存：有（`:168`），范围与 detail 一致，但上游 `ImageProvider.kt:52` 真消费、本地零消费。
- 漫画保留数量：有（`:169`），范围与 detail 一致，但上游 `BookHelp.kt:195/:199` 真消费、本地零消费。
- 另有本地自造行「整本正文内存缓存上限」（`:165`），上游无对应物（grep 0 命中），但本地 `BookRepository.ets:2275` 有真消费。

**2. 每个设置键的消费链？**（写入点/读回给界面/业务消费，口径见第 12 节仓储管道不算）
- `updateSearchThreads`：写入 2（`:160` onChange + save）/显示 1（`:160` value）/业务消费 2（`AutoChangeSource.ets:30` + `TocRefreshQueue.ets:34`）。
- `bookDownloadThreads`：2 / 1 / **0**（6 行命中全在 `CacheSettingsRepository.ets:25/:46/:66/:91/:120` 与页面 `:161`）。
- `preloadBehind`：2 / 1 / **0**（仓储 `:26/:47/:67/:92/:121` + 页面 `:162`，另 `ReadAloudSettingsRepository.ets:74` 只是注释）。
- `preloadAhead`：2 / 1 / **0**（仓储 `:27/:48/:68/:93/:122` + 页面 `:163`）。
- `imageDrawCacheMb`：2 / 1 / **0**（仓储 `:28/:49/:69/:94/:123` + 页面 `:168`）。
- `comicKeepCount`：2 / 1 / **0**（仓储 `:29/:50/:70/:95/:124` + 页面 `:169`）。
- `bookContentCacheMb`：2 / 1 / 0（严口径；派生 `bookContentCacheBytes` 于 `CacheSettingsRepository.ets:100/:112`，后者被 `BookRepository.ets:2275` 读）。
- `userAgent`：2 / 1 / **0**（仓储 `:33/:52/:72/:97/:126` + 页面 `:173/:174`）。
- `cronetEnabled`：0 / 0 / **0**（5 行全在仓储 `:35/:53/:73/:98/:127`，页面无控件）。
零消费键共 7 个：`bookDownloadThreads`/`preloadBehind`/`preloadAhead`/`imageDrawCacheMb`/`comicKeepCount`/`userAgent`/`cronetEnabled`（`bookContentCacheMb` 经派生字段间接消费，单列）。

**3. 本地缺「默认」按钮吗？缺的话，用户现在怎么把值恢复到出厂？有没有别的补偿路径？** 缺。本地 `UiSlider.ets` 全文 72 行无 defaultValue 参数、无「默认」按钮，`grep -n "Text('默认')\|defaultValue" AppDownloadCacheSettingsPage.ets` 唯一命中是 `:173` 用户代理 `UiInput` 的 `defaultValue: ''`（与滑块无关）。补偿路径：`grep -n 'LongPress\|onLongClick\|双击\|重置\|reset\|Reset' AppDownloadCacheSettingsPage.ets` 0 命中——**用户现在没有任何恢复出厂值的入口**。上游「默认」按钮在 `SliderSettingItem.kt:166-181`（M3 分支 `:249-264`），点它把值写成 `defaultValue` 参数（该参数三处与模型默认值不一致，见第 12 节）。

**4. 封面缓存的显示与清理是不是同一批文件？两侧各清什么，本地缺哪个目录？** 上游**不是**同一批：显示只算 `cacheDir/http_cache`（`HttpHelper.kt:177-181`），清理是 `okHttpClient.cache?.delete()`（`:189`，清 `http_cache`）+ `CoverFileCache.clear()`（`:190`，清 `filesDir/cover_cache`）。本地显示与清都是同一批 `filesDir/covers`（`AppDownloadCacheSettingsPage.ets:52/:80`）。本地缺的是 `cover_cache` 目录的统计与清理——它在 `CoverCacheService.ets:32/:56` 真实存在，有 `clear()`（`:204-217`）与 `totalBytes()`（`:245-258`），页面两者都没调用。用户已决定以上游行为为准——阶段 C4 按上游口径补齐 `cover_cache` 的统计与清理。

**5. 漫画缓存能不能用在线书图片缓存顶上？给出三选一结论与理由。** **等价物存在但语义不同**。上游 `mangaCacheSizeMb` 来自 `getHttpCacheSize(MANGA)`（`HttpHelper.kt:173` `manga_cache`，100MB 上限），清时 `:192` `okHttpClientManga.cache?.delete()`——是 OkHttp 协议层响应缓存。本地 `OnlineBookService.ets:16` `online_book_cache`（章节正文 `.nb`，`clearBookCache()` `:217-243`）与 `BookImageService.ets:23` `images`（正文图片，`clearImages()` `:226-245`）是业务落盘数据，不是协议层缓存。三者数据层次不同；用户已决定漫画相关能力放范围外，不复用、不补「漫画缓存」行，不许补假行。

**6. Cronet 行删掉有 SDK 行号证据吗？没有就说明现在是无证据删除。** 没有。`grep -ril 'cronet' "D:/Program Files/Huawei/DevEco Studio/sdk"` 0 命中（退出码 0，SDK 目录存在），给不出任何 SDK 声明文件行号证明"平台无 Chromium 网络栈"。页面 `:176` 注释「鸿蒙平台无此能力，整行删」属**无证据删除**，按任务书 🚫 判据（须 SDK 路径+行号）降级 ⚠。上游该行仍存在（`Screen.kt:193-200`），本地仓储 `cronetEnabled` 字段仍留（`CacheSettingsRepository.ets:35/:53`）且零消费。

**7. 「清理缓存」这一行，本地删的是书还是缓存？删完用户看到什么，有没有可能丢数据。** **删的是书**。本地 `clearBookCache()`（`:117-125`）逐本调 `BookRepository.discardImportedCopy(book)`，后者在 `BookRepository.ets:980-984` `fileIo.unlinkSync(book.contentPath)`——删的是导入书正文文件本体。上游 `ViewModel.kt:102-106` 清的是 `externalFiles/book_cache` + `cacheDir` + `externalCacheDir` 三个缓存目录，书本体不动。删完本地 toast「已清理应用内正文副本与章节缓存」（`:124`），**没有**「需重新导入」提示；有二次确认（`:95-103` `是否确认删除?`），但确认文案与实际删书的风险不匹配。用户可能丢数据——阶段 C3 优先处理。

**8. VACUUM 在 ArkTS RDB 上与 Android 等价到什么程度？差在哪，需不需要补 checkpoint 或事务。** 不等价，只"都执行了 VACUUM SQL"这一层相同。上游 `DatabaseMaintenanceRepository.kt:10` `appDatabase.openHelper.writableDatabase.execSQL("VACUUM")` 走 Android SQLite，WAL 下由 SQLite/Room 管理；本地 `:132` `await store.executeSql('VACUUM')` 走 ArkTS RDB，`RdbStore.ets:36-51` 的 storeConfig 只有 `{name:'legado.db', securityLevel:S2}`，**无 WAL/journal 声明**，也无事务包裹（`:127-137` 无 `executeSql('BEGIN')`/`COMMIT`）、无 checkpoint（全仓 `grep -rn 'VACUUM\|wal_checkpoint'` 仅 `:132` 一处 VACUUM、0 处 checkpoint）。是否需要 `PRAGMA wal_checkpoint` 取决于实际 journal 模式，任务书要求阶段 C5 确认 WAL 后补 checkpoint/事务与反馈，本节不下"需要/不需要"的结论。

**9. 用户代理设了之后，哪个请求会用它？如果没人用，列出三处写死 UA 的位置。** 本地**没有任何请求用它**：`userAgent` 键 7 行命中全在 `CacheSettingsRepository.ets:33/:52/:72/:97/:126` 与页面 `:173/:174`，业务消费 0 处。三处写死 UA：`bookSource/BookImageService.ets:158` `'Mozilla/5.0'`、`pages/ProfileSubPages.ets:4496` `headers['User-Agent'] = 'null'`、`readaloud/CloudTtsProviders.ets:777` `'Legado'`。对照：上游 `HttpHelper.kt:101`、`BackstageWebView.kt:142`、`AnalyzeUrl.kt:783` 都从 `cacheSettingsGateway.currentSettings.userAgent` 注入请求头/WebView。

**10. 这页有几处「值存了但没人读」？给出总数与清单。** 共 **7 处**（严口径把 `bookContentCacheMb` 的派生间接消费排除）：`bookDownloadThreads`、`preloadBehind`、`preloadAhead`、`imageDrawCacheMb`、`comicKeepCount`、`userAgent`、`cronetEnabled`。逐个证据：`CacheSettingsRepository.ets:25/:46/:66/:91/:120`（下载线程）、`:26/:47/:67/:92/:121`（向后）、`:27/:48/:68/:93/:122`（向前）、`:28/:49/:69/:94/:123`（绘制缓存）、`:29/:50/:70/:95/:124`（保留数量）、`:33/:52/:72/:97/:126`（UA）、`:35/:53/:73/:98/:127`（Cronet）——每组 5 行全是仓储的声明/默认/copy/load/save 管道，没有任何业务分支读它们。另有 `bookContentCacheMb` 经 `bookContentCacheBytes`（`CacheSettingsRepository.ets:100/:112`）被 `BookRepository.ets:2275` 间接读取，不算纯装饰；本地多出的 `httpCacheSeconds`/`preloadChapterCount`/`coverCacheBytes`/`imageCacheBytes`/`clearCacheOnExit` 5 个字段零消费（`:39-44`），属"存了没人读"的扩展清单。这是本任务最可能的真实交付。

#### 附录：十二条已知事实逐条复核

复核方法：每条按任务书给的"复核方式"重跑只读命令/重读源码，不抄原结论。

| 编号 | 结论 | 复核方式 / 不同处是什么 |
|---|---|---|
| A1 | 复核一致 | 读 `legado-with-MD3/.../DownloadCacheConfigContract.kt:35` 到文件末（`:35` `sealed interface DownloadCacheConfigEffect`），接口体内零成员。 |
| A2 | 复核一致 | 读 `SliderSettingItem.kt` 全文：`:61` `expanded` 折叠态、`:166-181`/`:249-264` `ConfirmDismissButtonsRow` 内「默认」按钮 `onConfirm = onValueChange(defaultValue)`。 |
| A3 | 复核一致 | `Screen.kt:105` `8f` vs `DownloadCacheSettings.kt:8` `16`；`:164` `32f` vs `:4` `50`；`:178` `10f` vs `:5` `0`。三处不一致成立。 |
| A4 | 复核一致 | 读 `HttpHelper.kt:172-193`：显示 `:177-181` 只走 `File(appCtx.cacheDir, type.dirName)`；清理 `:189` OkHttp cache + `:190` `CoverFileCache.clear()`（注释明说在 `filesDir/cover_cache`）。 |
| A5 | 复核不同：不同处是第一个目录名 | 动作本身复核一致（`ViewModel.kt:102-106` 三步 + `ClearBookCacheUseCase.kt:9-11` 委托 `BookHelp.clearCache()`）。但任务书写"删 `downloadDir/cache` 图片缓存目录"，实测 `BookHelp.kt:80` `private const val cacheFolderName = "book_cache"`、`:90` `File(downloadDir, cacheFolderName)` → 实际目录是 `externalFiles/book_cache`，不是 `downloadDir/cache`。后两步 `cacheDir` 整目录 + `externalCacheDir` 一致。 |
| A6 | 复核一致 | `CoverCacheService.ets:32` `CACHE_DIR_NAME='cover_cache'`、`:204-217` `clear()`、`:245-258` `totalBytes()`；页面 `:52/:80` 只算/只清 `filesDir/covers`，不碰 cover_cache。 |
| A7 | 复核一致 | 对 6 键各跑 grep：零业务消费的正是 `bookDownloadThreads`/`preloadBehind`/`preloadAhead`/`imageDrawCacheMb`/`comicKeepCount`/`userAgent` 六个。`updateSearchThreads` 有 2 处消费，`bookContentCacheMb` 经派生间接消费——不在"六个"之内，与原事实口径一致。 |
| A8 | 复核一致 | `grep -rn 'User-Agent' entry/src/main/ets --include=*.ets` 命中写死三处：`BookImageService.ets:158 'Mozilla/5.0'`、`ProfileSubPages.ets:4496 'null'`、`CloudTtsProviders.ets:777 'Legado'`（另 `OldDataImporter.ets:106-107` 只是常量名）。 |
| A9 | 复核一致 | `grep -n '漫画缓存\|mangaCache\|MangaCache' AppDownloadCacheSettingsPage.ets` 0 命中；`:169`「漫画保留数量」是 `comicKeepCount` 滑块，非清缓存行。 |
| A10 | 复核一致 | `CacheSettingsRepository.ets:31/:51` `bookContentCacheMb=32`、`:100/:112` 派生 `bookContentCacheBytes`；`BookRepository.ets:2275` `if (content.length * 2 <= CacheSettingsRepository.get().bookContentCacheBytes)` 真消费。上游 grep 0 命中对应字段。 |
| A11 | 复核一致 | 页面 `:117-125` `clearBookCache()` 逐本 `BookRepository.discardImportedCopy(book)`；`BookRepository.ets:980-984` `fileIo.unlinkSync(book.contentPath)` 删导入书正文文件本体。 |
| A12 | 复核一致 | 读 `docs/parity/BOOKSHELF.md:489`「下载与缓存设置页」行：记「6滑块+第7个…+用户代理+Cronet开关全部接 onValueChange 落盘」——当前页面 `:156` HTTP 组仅封面缓存一行、`:176` Cronet 行已删、`showAlertDialog` 仅 3 处，描述已过时。（另 `:416` 记页面「162 行」，实测 187 行。） |

复核小结：A1–A4、A6–A12 共 11 条复核一致；**A5 复核不同**，不同处是上游清除的第一个目录实测为 `externalFiles/book_cache`（`BookHelp.kt:80/:90`），任务书写作 `downloadDir/cache`。按任务书要求：只改对照表、不改 `docs/parity/*.md` 状态列。

#### 总览与用户拍板记录

##### 全页结论计数合计

逐节汇总（第 1–13 节）：

| 节 | ✓ | ⚠ | ⚠* | ❓ | 🚫 |
|---|---|---|---|---|---|
| 1 页面边界与入口 | 4 | 3 | 0 | 0 | 0 |
| 2 顶栏 | 2 | 6 | 2 | 0 | 0 |
| 3 内容容器与内边距 | 1 | 2 | 4 | 0 | 0 |
| 4 区块容器 | 3 | 1 | 3 | 0 | 0 |
| 5 HTTP 缓存 | 0 | 7 | 0 | 0 | 0 |
| 6 下载节 | 9 | 3 | 2 | 0 | 0 |
| 7 图片缓存节 | 7 | 2 | 1 | 0 | 0 |
| 8 网络节 | 4 | 3 | 0 | 0 | 0 |
| 9 高级节 | 3 | 3 | 1 | 0 | 0 |
| 10 四个确认对话框 | 3 | 3 | 1 | 1 | 0 |
| 11 组件形态 | 2 | 4 | 0 | 0 | 0 |
| 12 数据层 | 8 | 5 | 0 | 0 | 0 |
| 13 副作用与清理语义 | 0 | 4 | 0 | 0 | 0 |
| **合计** | **46** | **46** | **14** | **1** | **0** |

##### 用户拍板记录（阶段 B/C 前置）

1. **封面缓存口径 → 已决定：以上游行为为准**（第 5 节）。上游显示 `cacheDir/http_cache` 而清理连 `cover_cache`（`HttpHelper.kt:177-181/:189-190`）；本地显示/清 `filesDir/covers`（`AppDownloadCacheSettingsPage.ets:52/:80`），`cover_cache`（`CoverCacheService.ets:32/:56`）统计与清理都缺。阶段 C4 按上游口径补齐，不统一到单一目录。
2. **漫画相关能力 → 已决定：放范围外，不实现**（第 5/7 节）。不补「漫画缓存」行（等价物判定仍是"存在但语义不同"：`online_book_cache` `OnlineBookService.ets:16` / `images` `BookImageService.ets:23` vs 上游 `manga_cache` `HttpHelper.kt:173`）；页面 `AppDownloadCacheSettingsPage.ets:169`「漫画保留数量」滑块保留现状、标范围外，`comicKeepCount` 不接消费链；不补假行。
3. **UiSlider 改造方案 → 已决定：甲方案**（第 11 节）。改 `UiSlider.ets`（6 文件 29 调用点），不走乙（本页内联）。「默认」按钮写模型默认值 16/50/0，不抄上游 `defaultValue` 参数 8/32/10。
4. **零消费键接还是删 → 未定**（十问第 2/10 问）。`bookDownloadThreads`/`preloadBehind`/`preloadAhead`/`imageDrawCacheMb`/`userAgent`/`cronetEnabled` 六个待定；`comicKeepCount` 因漫画范围外已明确不接。接通要给"改成不同值行为不同"的证据，删除要同步改 `DEFAULT_CACHE_SETTINGS`/copy/load/save 并零命中。
5. **「清理缓存」删书问题 → 任务书既定**（第 9/13 节）：本地 `:117-125` 删书本体（`BookRepository.ets:980-984`），上游清缓存目录（`ViewModel.kt:102-106`）。阶段 C3 优先于 C1/C2，避免用户数据丢失——此项不是待拍板项，按任务书执行。
6. **阶段 B 启动 → 已决定：暂不开始**。用户明确选择先不开始；上列决定已记录，确认前不改 `entry/` 任何文件。

##### 本报告未上机、未改代码、未核的东西

见文件开头「本次没做的事」：未上机（模拟器占用状态未查，用户未要求上机）、未改 `entry/` 任何文件、未改 `docs/parity` 状态列、未跑构建（阶段 A 不涉及）。本报告剩余 1 处 ❓ 是「按钮左右顺序」（第 10 节 :237），需上机 dumpLayout 抓坐标定，用户未就此项拍板。原 3 处 ❓ 中的封面口径与 UiSlider 方案已由用户拍板并落入上表。
