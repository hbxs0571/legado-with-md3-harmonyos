# 阅读器页 · 前后端对照表

> 上游 = 基础包 core（`ui/book/read/` 全部：`ReadBookMenuBar*.kt` / `ReaderContentAvoidancePolicy.kt` / `ReadBookRouteScreen.kt` / `ReaderChapterBlockMeasurer.kt` / `ReaderPaginator.kt` 等）
> 本地 = legado-with-md3-harmonyos（`pages/ReaderPage.ets` / `reader/` / `data/` / `pages/ReaderSettingsPage.ets` / `pages/CatalogPage.ets`）
> 基线：上游 `bba5c64` / 本地 `a75c616`（2026-12-02）；行号为快照值，用前 `grep -n` 现取
> 数据来源：由原有 8 份阅读器材料（`evidence-reader-chrome.md` / `layer2-evidence.md` / `reader-algo-evidence.md` / `reader-experience-gap-list.md` / `reader-settings/evidence-catalog-settings.md` 等）汇总，不新增取证

## 〇、读法

这张表分两段：**二、前端对照**比用户能看见、能感觉到的东西（布局 / 样式 / 文案 / 图标 / 动效 / 手势 / 无障碍）；**三、后端对照**比用户看不见但决定行为的东西（数据模型 / 解析 / 排版 / 缓存 / 状态机 / 业务计算）。一行一个属性，行号是开工时值，改代码前必须 `grep -n` 现取。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同；后端则行为等价 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」。** 上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**（上游 `bba5c64`、本地 `a75c616`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/book/read/` 全部（菜单栏 / 避让策略 / 阅读路由 / 排版器 / 块测量） | `pages/ReaderPage.ets`（约 9,900 行）/ `pages/ReaderSettingsPage.ets`（5,371 行）/ `pages/CatalogPage.ets` |
| 同批文件 | `ui/book/read/` 下各 `ReadBookMenuBar*.kt`、`reader/pageestimate/`、`readaloud/` 等 | `reader/` 17 文件 / 22,145 行（`ReaderTextLayoutEngine.ets` / `LocalReaderPaginator.ets` / `ReaderCanvasSurface.ets` / `ReaderPageIdentity.ets` 等） |
| 数据层 | `BookRepository` / `ReadBookConfig` / `ReadSettings` / `ReaderChapterPaginationSnapshot` | `data/BookRepository.ets` / `data/ReaderSettingsRepository.ets` / `data/LocalTextSemantics.ets` / `data/EpubRepository.ets` |
| 基线 | `bba5c64`（2026-10-26） | `a75c616`（2026-12-02） |
| 汇总范围 | 前端 11 区域（顶栏 / 切角 / 背景 / 进度条 / 按钮行 / 主界面底栏 / 阅读设置 5 节）+ 后端 6 区域（朗读 / 解析 / 分页缓存 / 排版精度 / 界面行为 / 页模型） | 前端 95 行 + 后端 41 行 = 136 行 |

- 区域切法：前端按视觉区域；后端按能力域（朗读、内容解析、分页缓存、排版精度、界面行为、页模型）。
- 本表**合并**原先散在 8 份材料里的阅读器相关对照，不再分册：菜单栏、页层、算法、阅读设置全在这一份。
- 本表**不比**：阅读记录页（`my/read-record/`）、书架主表（`bookshelf/property-diff-shelf.md`）、书源与搜索（`bookshelf/search/`）。

---

## 二、前端对照

### A、顶栏与状态栏
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 顶栏顶部留白 | `ReadBookMenuBarTitle.kt:177` `vertical = 4.dp`（外层叠 `safeDrawing.top`） | `ReaderPage.ets:7300` `padding({ top: 12, ... })` 固定 12vp，无 `safeDrawing.top` 等价量 | 偏差 | ⚠ 状态栏典型 24–32vp > 12vp，返回按钮外框上沿落进状态栏/挖孔区被系统图标压住 |
| A-2 | 左右安全区内缩 | 上游吃 Horizontal inset（横屏左右挖孔） | `ReaderPage.ets:7300` 左右恒 16vp，无左右安全区读数 | 遗漏 | ⚠ 横屏挖孔机型上按钮可被遮 |
| A-3 | 通用页顶栏让位一致性 | 同一 App 的 `TopBar.ets:189-190` 用 `appTopInset` 做状态栏让位 | 阅读页顶栏 `ReaderPage.ets:7272-7337` 无 inset 处理 | 遗漏 | ⚠ 不是「整体未适配」，是阅读页单点缺失 |
| A-4 | 顶栏内容顶端到按钮间距 | `ReadBookMenuBarTitle.kt:177` `vertical = 4.dp` | `ReaderPage.ets:7300` 12vp | 偏差 | ⚠ 4dp ≠ 12vp，且本地把「本应给状态栏的留白」写成固定值 |

### B、切角与系统栏避让
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | AvoidArea 读取分量 | `ReadBookRouteScreen.kt:1034-1041` 读 statusBars.top + navigationBars.bottom + 缺口四方向 | `ReaderPage.ets:1247-1261` 只读 leftRect.width（`:1259`）/ rightRect.width（`:1260`）/ bottomRect.height（`:1261`） | 遗漏 | ⚠ top 与导航条高度两个分量整体缺失 |
| B-2 | 顶部缺口规则 | `ReaderContentAvoidancePolicy.kt:42-43` 状态栏占位消失时才让顶部缺口 | `ReaderPage.ets:1235-1239` 注释「顶部不在这里避让：状态栏占位已盖住顶部缺口」；但阅读页无状态栏占位（见 A-3） | 偏差 | ⚠ 实现成了「顶部永不避让」 |
| B-3 | 多窗分支 | `ReaderContentAvoidancePolicy.kt:37-38` `inMultiWindow` 时分屏占位失效 | 本地无分屏判断 | 遗漏 | ⚠ 分屏形态下无对应处理 |
| B-4 | 缺口生效判据 | 上游依赖 `paddingDisplayCutouts` 开关 + 具体 inset 值 | `ReaderPage.ets:1252-1256` `area.visible !== true` 时三方向归零 | 偏差 | ⚠* 判据不同，边界形态可能归零 |
| B-5 | 转场期的裁剪面与圆角 | `ui/main/ReaderSharedBounds.kt:64` `sharedBounds(sharedContentState, animatedVisibilityScope, enter = fadeIn(tween(140)), exit = fadeOut(tween(600)), boundsTransform = BoundsTransform { _, _ -> readerBoundsSpring }, resizeMode = ResizeMode.scaleToBounds(ContentScale.None, Alignment.TopStart), zIndexInOverlay = 1f, clipInOverlayDuringTransition = OverlayClip(clipShape))`；同文件 `:30-38` 注释原文「把正文当成一块只被裁剪、不缩放的面，从封面那一格长到满屏」「`ContentScale.None` 让它保持最终布局，只有裁剪框在动；文字因此一个像素都不会被拉伸」；`:51-61` 起始圆角取 `sharedCoverSourceRadius(sharedCoverKey)`、目标圆角取 `displayCornerRadiusPx / density`，`animateFloat` 插值后包成 `AnimatedCornerShape` 交给 `OverlayClip`；`:100-101 private val readerBoundsSpring: FiniteAnimationSpec<Rect> = spring(dampingRatio = 1f, stiffness = 260f)`（注释 `:99`「与 `ReadAloudMorphState.SETTLE_SPEC` 同一条弹簧」）；调用点 `ui/book/read/ReadBookRouteScreen.kt:655-667` | `pages/ReaderPage.ets:14075` `.geometryTransition(this.sharedCoverKey)`（注释 `:14073-14074`「共享元素入端：整块阅读面板从书架封面那一格长到满屏」），源端 `components/BookCover.ets:630` `.geometryTransition(this.sharedKey)`，键由 `data/BookCoverSharedElement.ets:37 bookCoverSharedElementKey` 生成；外层转场 `pages/Index.ets:4947-4954 readerRouteTransition()` 只有 OPACITY（开关开：进 140ms / 出 600ms；关：`DURATION_FADE` 单档），`:4935-4946` 注释自陈缩放已不参与 | 偏差 | ⚠ 两端已接通，但缺四样：①无「只裁剪不缩放」档——`geometryTransition` 只能绑一个 id、两端几何整体插值，`GeometryTransitionOptions` 唯一字段 `follow?: boolean`（`component/common.d.ts:3820`），SDK 搜 `ResizeMode`/`ContentScale` 均 0 命中，转场期正文被非等比拉伸；②无源端圆角缓存——`SourceRadius`/`sharedCoverRadiusCache` 全仓 0 命中；③读不到设备圆角——`components/ReadAloudMorphHost.ets:452` 直接 `reportScreenCorners(ZERO_CORNER_RADII)`，`api/@ohos.display.d.ts:1547 getRoundedCorner`（@since 23，本地 target 26.0.0 可用）零使用，`getRoundedCorner` 在 `entry/src/main/ets` 仅命中 `ReadAloudMorphHost.ets:18` 一句注释；④转场不是同一条弹簧——`TransitionEffect` 时长与曲线是固定档、读不到速度，做不出「松手速度接续」 |

### C、顶栏与底栏背景视觉
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 液态玻璃 | `ReadBookMenuBarShared.kt:38-82` `readMenuLiquidGlass`（0.6 alpha 上限 + lensRadius）；`ReadBookMenuBar.kt:976-986` haze 档 | 只有 `backdropBlur`；`readMenuTopBarBlurMode`（`ReaderPage.ets:326`）/`readMenuBottomBarBlurMode`（`:300`）两个 @Prop 零读取点 | 遗漏 | ⚠ 本地是「带颜色的半透明面板」，与上游非玻璃档同构 |
| C-2 | 面板描边宽度 | `ReadBookMenuBar.kt:587-605` `Stroke(width = strokeWidthPx * 2)` | `ReaderPage.ets:7336`/`:7471` `.border(this.readerMenuBorderSettings())` 单线 | 偏差 | ⚠ 宽度语义差一倍 |
| C-3 | 顶栏描边边数 | `ReadBookMenuBarTitle.kt:154-166` 只画底边一条，`useTitleCapsule` 时不画 | `ReaderPage.ets:7336` 四边全包，无胶囊抑制条件 | 偏差 | ⚠ 顶栏视觉轮廓不同 |
| C-4 | 底栏 expanded alpha 档 | `ReadBookMenuBar.kt:493` `expanded` → alpha 至少 0.85 | `ReaderPage.ets:1559-1562` `readerMenuTintAlphaString` 只有「拖动压到 30 / 平时 readMenuBlurAlpha」两档 | 遗漏 | ⚠ 缺 expanded 档 |
| C-5 | 底栏延伸导航栏 | `ReadBookMenuBar.kt:452` `extendSurfaceToNavigationBar`，`:629`/`:641` bottomPadding = navBarHeight + 16dp | `ReaderPage.ets:7479` margin bottom 恒 16 或 0，无 navBarHeight 分量 | 遗漏 | ⚠ 非悬浮态底栏不延伸到导航栏 |

### D、底栏阅读进度条
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 滑块组件 | `ReadBookMenuBarTool.kt:114-322` 玻璃档自绘胶囊（drawBackdrop + drawRect）；非玻璃档 M3/Miuix Slider | `ReaderPage.ets:7369-7375` 一律 ArkUI 系统 `Slider` | 偏差 | ⚠ 没有自绘档 |
| D-2 | thumb 形态 | `ReadBookMenuBarTool.kt:320`/`:131-132` 40×24dp 白色胶囊；`:178` 按下放大 1.5× | `ReaderPage.ets:7385` `blockSize({ width: 14, height: 14 })`，无按下放大 | 偏差 | ⚠ 14×14 圆点 vs 40×24 胶囊 |
| D-3 | track 颜色 | `ReadBookMenuBarTool.kt:130` `surfaceContainerLow` | `ReaderPage.ets:7382` `readerMenuForegroundAlpha('33')`（源码 `:7380-7381` 自注「近似不是等价」） | 偏差 | ⚠* 档位差，track 厚度两边同为 6（`:240-241` vs `:7384`） |
| D-4 | 步进点 | 玻璃档无 | `ReaderPage.ets:7386` `.showSteps(true).stepColor(...).stepSize(3)` | 自造 | ⚠* 本地多出步进点 |
| D-5 | 行内边距 | `ReadBookMenuBarBottom.kt:162-169` `padding(vertical = 4.dp, horizontal = 16.dp)` + `spacedBy(8.dp)` | `ReaderPage.ets:7417` `padding({ left: 8, right: 8 })`，垂直 0、无项间距 | 偏差 | ⚠* 左右少 8vp、垂直少 4vp |
| D-6 | 拖动预览行为 | `ReadBookMenuBarBottom.kt:96-119` `progressBarBehavior == "page"` 拖动即 `SkipToPage`，松手 commit | `ReaderPage.ets:7399-7406` `isPageProgressMode()` 拖动即定位；另两档 End/Click 提交（`:7395-7398`/`:7407-7409`） | — | ✓ 行为等价 |

### E、底栏按钮行
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 外框尺寸 48/40 | `ReadBookMenuBarBottom.kt:280-282` `width(if (buttonGlassEnabled) 48.dp else 40.dp)`；`ReadBookMenuBarTitle.kt:439` `outerSize` | `ReaderPage.ets:1321-1323` `readerBottomActionOuterSize()` 返回 48/40 | — | ✓ |
| E-2 | 图标尺寸 20 | `ReadBookMenuBarTool.kt:405` `Modifier.size(20.dp)` | `ReaderPage.ets:8087` `glyphSize: 20` | — | ✓ |
| E-3 | 文字字号 | `Typography.kt:38` `labelSmall` = 11sp | `ReaderPage.ets:8107` `.fontSize(10)` 写死 10vp（`:8102-8105` 注释说明为装下「自动翻页」退到 10） | 偏差 | ⚠ 差 1vp 且写死 |
| E-4 | 文字横向溢出 | `ReadBookMenuBarTool.kt:384` `unbounded = true` | `ReaderPage.ets:8109-8111` `maxLines(1)` + `width('100%')`，40vp 内被裁；本地注释 `:8103` 记 ArkUI 无等价属性（未给 SDK 行） | 遗漏 | ⚠ 不是 🚫：缺 SDK 声明行号 |
| E-5 | 图标与文字间距 | `ReadBookMenuBarTool.kt:374` `Spacer(Modifier.height(2.dp))` | `ReaderPage.ets:8112` `.margin({ top: 2 })` | — | ✓ 数值同为 2，结构不同 |
| E-6 | 行内边距 | `ReadBookMenuBarBottom.kt:257-261` horizontal 16dp + bottom 6/0dp（`:78`）+ `spacedBy(12.dp)` | `ReaderPage.ets:7458` `padding({ left: 8, right: 8, top: 4, bottom: 17 })` | 偏差 | ⚠ 左右 8 vs 16、底部 17 固定 vs 0/6 |
| E-7 | 角标字号 | `ReadBookMenuBarTool.kt:428` `labelSmall` = 11sp | `ReaderPage.ets:8092` `fontSize(9)` | 偏差 | ⚠* 差 2vp |

### F、主界面底部导航栏
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 容器高度 | `AppNavigationBar.kt:45-109` 无 `.height`，由 `ShortNavigationBar`/`MiuixNavigationBar` 决定；Miuix item `:204-215` `height(64.dp)` | `Index.ets:10206` `padding({ top: 7, bottom: 6 })` + item 内容（32 指示器 + 2 间距 + 10vp 文字 `:10242-10243`）撑开 | — | ✓ 实现路径不同，结果等效 |
| F-2 | 背景算法 | `AppNavigationBar.kt:76-81`/`:94-99` + `GlassDefaults.kt:38` `TransparentAlpha = 0f` ⇒ 默认容器 alpha = 0 全透明 | `TopBottomBarSettings.ets:134` `effective = enableBlur ? blurAlpha * opacity : opacity`；关模糊（默认）`effective = 1.0` 回落 `themeColorSurfaceElevated` 不透明（`Index.ets:10209-10210`） | 偏差 | ⚠ 两档都不是上游的「全透明 + 组件自绘底」 |
| F-3 | 图标尺寸 | `AppIcon.kt:82-86` Material 图标默认 24dp | `Index.ets:10241` `glyphSize: 20` | 偏差 | ⚠ 小 4vp |
| F-4 | 文字字号与显示规则 | `AppNavigationBar.kt:217-225` Miuix 12sp 选中加粗；`:176-188` M3 按 `m3ShowLabel && (m3AlwaysShowLabel \|\| selected)` | `Index.ets:10243` 写死 10vp，恒为「仅选中显示」 | 偏差 | ⚠ 无 `alwaysShowLabel` 全显档 |
| F-5 | 选中指示器 | `AppNavigationBar.kt:148-156` 64×32dp 圆角 16 胶囊，`m3IndicatorColor` = secondaryContainer α0.72（`MainScreen.kt:505-508`） | `Index.ets:10242` 50×32、圆角 18、颜色写死 `'#3A4054'` | 偏差 | ⚠ 宽度少 14vp、圆角多 2vp、颜色不跟主题 |
| F-6 | 手势条避让 | 非悬浮档 `MainScreen.kt:519` `contentWindowInsets = mainAdaptiveInsets.only(WindowInsetsSides.Bottom)`；悬浮档 `FloatingNavigationContainer.kt:27` `windowInsetsPadding(navigationBarInsets...)` | `Index.ets:10212` 只有 `expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])`（延伸绘制，不是内缩）；`:10206` bottom 6；无 `TYPE_NAVIGATION_INDICATOR` 读数 | 遗漏 | ⚠ 非悬浮档内容底边距物理底边仅 6vp，手势条会压住下沿 |
| F-7 | 文字间距与最小宽 | `AppNavigationBar.kt:204-215` Column 居中；`MainScreen.kt:125` `MainNavigationTabMinWidth = 76.dp` | `Index.ets:10243` `.margin({ top: 2 })`；无最小宽，靠 `layoutWeight(1)` 均分 | 偏差 | ⚠* 项多时会窄于 76vp |

### G、阅读设置 · 四选项面板（CatalogPage）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 容器 | `ReaderBookSheet.kt:256-263`/`:244-247` `AppModalBottomSheet` + `heightIn(max = 0.72 屏高)` | `CatalogPage.ets:945`/`:1016` 自绘 `Stack` + `Column.height('72%')`，无系统 sheet 手势 | 偏差 | ⚠ 形态不同 |
| G-2 | 圆角 | `AppModalBottomSheet.kt:145-153` 平台 Material3 默认形状，代码未传 shape | `CatalogPage.ets:1018` 显式 `borderRadius({ topLeft: 22, topRight: 22 })` | 自造 | ⚠* 22 为本地自定值 |
| G-3 | 拖拽条 | `AppModalBottomSheet.kt:150` `BottomSheetDefaults.DragHandle(color = onSurfaceVariant)`，跟手拖拽 | `CatalogPage.ets:953-959` 32×4、`'#C6C7CE'`、圆角 4、margin top 9 / bottom 16，`onClick` 直接关闭 | 偏差 | ⚠ 无跟手拖拽 |
| G-4 | 左右内边距 | `ReaderBookSheet.kt:264` 头部 `horizontal = 16.dp`；`:295-297` Tab 行 16 | `CatalogPage.ets:978` 头部 14/14；`:990` Tab 行首尾 12 | 偏差 | ⚠* 差 2–4vp |
| G-5 | 书封尺寸 | `ReaderBookSheet.kt:398` + `CoilBookCover.kt:352-354` 40×56 | `CatalogPage.ets:962` + `BookCover.ets:313`/`:335` 48×68 | 偏差 | ⚠ 大 8×12 |
| G-6 | 书名 | `ReaderBookSheet.kt:403-413` `labelLargeEmphasized`（14sp Medium）、maxLines 2、可点进详情 | `CatalogPage.ets:964` `fontSize(13)`、maxLines 1、不可点 | 偏差 | ⚠ 小 1vp、少一行、少点击 |
| G-7 | 副标题 | `ReaderBookSheet.kt:417-437` `labelSmallEmphasized` + `basicMarquee()` + `combinedClickable`，条件 `!isLocal && onOpenChapterUrl != null` | `CatalogPage.ets:965` `fontSize(10)` 纯文本，无滚动无交互 | 遗漏 | ⚠ 缺滚动与单击/长按 |
| G-8 | 计数徽标 | `ReaderBookSheet.kt:438-441` `TextCard(backgroundColor = onSheetContent)` 主题色 | `CatalogPage.ets:970-975` `fontSize(10)` + `'#ECEEF2'` + `bg '#101116'` + radius 14，全硬编码 | 偏差 | ⚠ 不跟主题 |
| G-9 | 书源行与动作 | `ReaderBookSheet.kt:443` 书源行（条件 `!isLocal && sourceActions != null && !originName.isNullOrBlank()`）；`:455-464` `ReadMenuSourceDropdown` 登录/购买/编辑书源/禁用书源，`payVisible = chapterPayable` | 本地 `CatalogPage.ets` 无 `sourceActions` 参数、无 `originName` 渲染、无任何登录/购买/编辑/禁用入口 | 遗漏 | ⚠ 三条显示条件一条都没有对应实现 |

### H、阅读设置 · 四选项切换控件（CardTabRow）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 圆角 | `CardTabRow.kt:113` `cornerRadius = 12.dp` | `CatalogPage.ets:989` `borderRadius(12)` | — | ✓ |
| H-2 | 等宽 | `CardTabRow.kt:110` `Modifier.weight(1f)` | `CatalogPage.ets:986` `layoutWeight(1)` | — | ✓ |
| H-3 | 间距 | `CardTabRow.kt:78` `spacedBy(8.dp)` | `CatalogPage.ets:990` margin 4+4 = 8 | — | ✓ |
| H-4 | 字号与字重 | `CardTabRow.kt:123` `labelMediumEmphasized`（12sp Medium），选中再 `FontWeight.Bold`（`:124`） | `CatalogPage.ets:983` `fontSize(11)` 且不区分字重 | 偏差 | ⚠ 小 1vp、选中无加粗 |
| H-5 | 选中背景 | `CardTabRow.kt:84` `secondaryContainer` 主题色 | `CatalogPage.ets:988` 硬编码 `'#454B62'` | 偏差 | ⚠ 不跟主题 |
| H-6 | 选中文字色 | `CardTabRow.kt:93` `onSecondaryContainer` | `CatalogPage.ets:984` 硬编码 `'#F0F1F5'` | 偏差 | ⚠ 不跟主题 |
| H-7 | 未选背景 | `CardTabRow.kt:86` `surfaceContainerLow` | `CatalogPage.ets:988` `themeColorSurfaceElevated` | 偏差 | ⚠* 档位不同 |
| H-8 | 未选文字色 | `CardTabRow.kt:95` `onSurfaceVariant` | `CatalogPage.ets:984` 硬编码 `'#B0B2BC'` | 偏差 | ⚠* 档位不同 |
| H-9 | 内边距 | `CardTabRow.kt:118` `padding(horizontal = 8.dp, vertical = 8.dp)` | `CatalogPage.ets:987` 只有 `top 8 / bottom 8`，无水平内边距 | 偏差 | ⚠* |
| H-10 | 颜色过渡 | `CardTabRow.kt:70` `tween 200ms` | `CatalogPage.ets:984-988` 三元直接赋值，无动画 | 遗漏 | ⚠* 切换无过渡 |
| H-11 | 长按 | `ReaderBookSheet.kt:288-294` 前三页 `onDismissRequest()` + `onOpenFullScreen(tab)`，Marks 除外 | 本地无长按手势，也无全屏目标页 | 遗漏 | ⚠ |

### I、阅读设置 · 四页内容（信息 / 目录 / 书签 / 笔记）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 信息页「备注」行 | `ReaderBookSheet.kt:531-533` `book_remark`（`strings.xml:2067` = `Book Alias`） | `CatalogPage.ets:618-632` 只有作者/书源/简介三行 | 遗漏 | ⚠ 整行缺失 |
| I-2 | 信息页「书源」取值 | `ReaderBookSheet.kt:525-530` `originName.ifBlank { origin }` 真实书源名 | `CatalogPage.ets:385-392` `getSourceLabel()` 网络书恒 `'--'`、本地书返回格式名 | 偏差 | ⚠ 从不显示书源名 |
| I-3 | 信息页简介清洗 | `ReaderBookSheet.kt:515-518` 先过 `HtmlFormatter.formatReadableText` | `CatalogPage.ets:623-625` 直接渲染 `description` | 遗漏 | ⚠ HTML 标签可能外露 |
| I-4 | 信息页行间距 | `ReaderBookSheet.kt:519-523` `spacedBy(8.dp)` | 本地三行紧贴，无行间距 | 遗漏 | ⚠* |
| I-5 | 目录页菜单项 | `ReaderBookSheet.kt:1080-1112` `download_all` / `expand_volume` / `coll_volume` / `split_long_chapters` 4 项 | `CatalogPage.ets:496-507` `catalogMoreItems` 只有「更新目录 / 替换规则 / 本地 TXT 目录规则」3 项 | 遗漏 | ⚠ 缺 4 项 |
| I-6 | 目录页多选 | `ReaderBookSheet.kt:689-707` `fabItems` 7 项 | `CatalogPage.ets:589-592` `chapterSelectionItems` 4 项，缺 `Download` / `Groups` / `DownloadForOffline` | 遗漏 | ⚠ 缺 3 项 |
| I-7 | 目录页搜索框 | `ReaderBookSheet.kt:565-617` `CompactSearchField`（`Icons.Default.Search` 14dp、`RoundedCornerShape(10.dp)`、`height(32.dp)`） | `CatalogPage.ets:636-639` `TextInput` 无图标、`borderRadius(12)`、高度由内容撑开 | 偏差 | ⚠* |
| I-8 | 目录页工具图标 | `ReaderBookSheet.kt:619-651` 4 个 `CompactToolIconBox`（32dp、圆角 10、选中 `secondaryContainer`） | `CatalogPage.ets` 5 个裸 `AppGlyph`（`profileClose` 16 / `profileFindReplace` 17 / `profileTimeline` 17 / `swap` 18 / `more` 18），无 32dp 点击盒、无选中底色 | 偏差 | ⚠ 多 1 个、少点击盒与选中态 |
| I-9 | 目录页状态行 | 上游无 | `CatalogPage.ets:672-678` `'正序'/'倒序'` + `'共 N 章'` | 自造 | ⚠* 本地多一行 |
| I-10 | 目录页空态 | `ReaderBookSheet.kt:801-849` `ReaderSheetChapterList` 无空态 | `CatalogPage.ets:709-713` `'暂无目录'` / `'没有找到相关章节'` | 自造 | ⚠* |
| I-11 | 书签页空态 | `ReaderBookSheet.kt:1196-1204` `EmptyMessage` = 随机颜文字（32sp）+ `No Bookmarks`（`EmptyMessage.kt:32-94`） | `CatalogPage.ets:838-846` `AppGlyph('bookmark', 30)` + `'暂无书签'` | 偏差 | ⚠* 形态不同 |
| I-12 | 笔记页空态 | `ReaderBookSheet.kt:1310-1318` 颜文字 + `No marks yet`（`strings.xml:426`） | `CatalogPage.ets:892-900` `profileNoteAdd` 28 + `'暂无笔记'` | 偏差 | ⚠* 形态不同 |
| I-13 | 笔记页搜索入口 | `ReaderBookSheet.kt:1302-1309` `ReaderBookMarkingsPage` 签名无搜索参数、无搜索框 | `CatalogPage.ets:890-941` 段内无 `TextInput`（`:895` 只读共用 `markQuery` 状态） | — | ✓ 两边一致 |
| I-14 | 书签导出文件名 | `ReaderBookSheet.kt:1151-1164` `"${book.name}_$date.json/.md"` | `CatalogPage.ets:475-479` 菜单项只有标题 `'导出为 JSON'` / `'导出为 Markdown'`，无文件名参数 | 遗漏 | ⚠* 导出文件名不可控 |
| I-15 | 书签/笔记条目字重 | `ReaderBookSheet.kt:1260-1265` 章名 `labelMediumEmphasized`（Medium）、正文 `bodyMedium` | 本地一律裸 `fontSize`，无字重区分 | 偏差 | ⚠* |

### J、阅读设置 · 目录列表项
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 缩进 | `ReaderBookSheet.kt:915-917` `tocLevel.coerceIn(0,6) * 10` dp，无基础偏移 | `CatalogPage.ets:755` `12 + min(6, max(0, tocLevel)) * 10`，多 12 基础量 | 偏差 | ⚠ 每级多 12vp |
| J-2 | 右内边距 | `ReaderBookSheet.kt:919` `end = 4.dp` | `CatalogPage.ets:755` `right: 12` | 偏差 | ⚠* |
| J-3 | 上下内边距 | `ReaderBookSheet.kt:919` `top/bottom = 12.dp` | `CatalogPage.ets:755` `top/bottom = 11` | 偏差 | ⚠* |
| J-4 | 圆角 | `ReaderBookSheet.kt:911` `cornerRadius = 12.dp` | `CatalogPage.ets:757` `borderRadius(10)` | 偏差 | ⚠* |
| J-5 | 背景态数 | `ReaderBookSheet.kt:899-903` 三态：`isSelected -> primaryContainer` / `isDur -> secondaryContainer` / `surfaceContainerLow` | `CatalogPage.ets:756` 两态：当前章 `'#454B62'` / 其它 `themeColorSurfaceSecondary`；多选选中不改背景只加左侧勾选圈（`:723-733`） | 偏差 | ⚠ 少 primaryContainer 态 |
| J-6 | 标题字重与行数 | `ReaderBookSheet.kt:935-942` `labelMediumEmphasized`（Medium）、maxLines 2 | `CatalogPage.ets:740-743` `isVolume ? Medium : Normal`、maxLines 1 | 偏差 | ⚠ |
| J-7 | 字数 | `ReaderBookSheet.kt:977-999` `NormalCard(radius 8, padding horizontal 8)` 内 `labelSmallEmphasized.copy(fontSize = 8.sp)`，且仅 `showWordCount && wordCount 非空 && downloadState ∈ {LOCAL,SUCCESS}` 显示 | `CatalogPage.ets:745-748` 裸 `Text` `fontSize(10)` `'#AEB0B9'`，仅 `showWordCount && wordCount.length > 0`，不看下载状态 | 偏差 | ⚠ 大 2vp、无卡片、判据少一档 |
| J-8 | 当前章标记 | `ReaderBookSheet.kt:1001` `Icons.Default.LocationOn`，位于状态槽内 | `CatalogPage.ets:749-751` `Image($r('app.media.app_locate'))` 16×16 `'#C4D1FF'`，位于标题右侧 | 偏差 | ⚠* 位置与图标不同 |
| J-9 | 下载状态图标 | `ReaderBookSheet.kt:1002-1022` `CheckCircle` / `Refresh` / `DownloadForOffline` / `AppContainedLoadingIndicator` 四态 | 无 | 遗漏 | ⚠ 四态全缺 |
| J-10 | 状态按钮盒 | `ReaderBookSheet.kt:1030-1045` `Box(32.dp × 16.dp).clip(RoundedCornerShape(8.dp))` | 无 | 遗漏 | ⚠* |
| J-11 | VIP 锁 | `ReaderBookSheet.kt:925-934` `if (item.isVip && !item.isPay)` → `Icons.Default.Lock` 14.dp `error` 色 | 无 | 遗漏 | ⚠* |
| J-12 | tag 第二行 | `ReaderBookSheet.kt:956-965` `labelSmall` + `alpha 0.72f`，maxLines 1 | 无 | 遗漏 | ⚠* |
| J-13 | 章状态图标组 | `ReaderBookSheet.kt:943-948` `ChapterStatusIcons(iconSize = 14.dp, spacing = 3.dp)` | 无 | 遗漏 | ⚠* |
| J-14 | 卷行图标 | `ReaderBookSheet.kt:870-877` `Icons.Default.ExpandMore` 18.dp，`rotate(collapsed ? -90f : 0f)`，`tint = primary` | `CatalogPage.ets:735-738` `profile_expand_more` 14×14 `'#AEB0B9'`，`rotate(collapsed ? -90 : 0)` | 偏差 | ⚠* 小 4vp、颜色不同 |
| J-15 | 卷行内边距 | `ReaderBookSheet.kt:866-868` `Row(padding(horizontal = 12.dp, vertical = 8.dp))` | 与章行共用 `top/bottom 11`（`CatalogPage.ets:755`） | 偏差 | ⚠* |
| J-16 | 吸顶卷头 | 上游无 | `CatalogPage.ets:792-801` `radius 8` + `themeColorSurfaceSecondary` | 自造 | ⚠* 本地多吸顶卷头 |
| J-17 | 列表行间距 | `ReaderBookSheet.kt:801-849` `spacedBy(4.dp)` + `contentPadding(bottom = 88.dp)` | `CatalogPage.ets:770` `margin({ left: 12, right: 12, bottom: 6 })` | 偏差 | ⚠* |
| J-18 | 长按 | `ReaderBookSheet.kt:842` `onLongClick = onIntent(TocIntent.ToggleSelection(item.id))`，Compose 默认时长 | `CatalogPage.ets:767-769` `LongPressGesture({ duration: 500 })` | 偏差 | ⚠* 触发时长不同 |

### K、设置页设计语言（ProfileSubPages 自绘页族）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | ReadRecordsPage 整页 | `ReadRecordScreen.kt:256` `AppScaffold`、`:394` `FastScrollLazyColumn`、`:711-745` `CompactClickableSettingItem` / `CompactSwitchSettingItem` | `ProfileSubPages.ets:3437-4332` 896 行、35 个 hex、21 `Row(` + 18 `Column(` 手搓、0 个 `UiSection` | 偏差 | ⚠ 另一套设计语言 |
| K-2 | BookSourceManagePage 整页 | `BookSourceScreen.kt:584-591` `FastScrollLazyColumn` + `adaptiveContentPadding(bottom = ... + 120.dp)` + `spacedBy(8.dp)`；`:634-700` `ReorderableSelectionItem` | `ProfileSubPages.ets:35-241` 28 hex、11 `Row(`；`:161-165` 手绘返回按钮、`:167` 标题 20 Bold、`:197-204` 搜索框 radius 22 | 偏差 | ⚠ 不用 `AppTopBar` |
| K-3 | TxtTocRulesPage 整页 | 上游设置页规范 = `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn` + `SplicedColumnGroup` + 五种行 | `ProfileSubPages.ets:1534-2152` 35 hex、12 `Row(`；`:1983` `Blank().height(32)` 手写状态栏、`:1984-2004` 自绘顶栏、`:2010-2021` 搜索框 radius 24/height 48 | 偏差 | ⚠ |
| K-4 | ReplaceRulesPage + 编辑页 | 同上设置页规范 | `ProfileSubPages.ets:242-788` + `:789-1261`，34 / 29 hex、14 / 13 `Row(`，无任何 `UiInput` / `UiSwitch` | 偏差 | ⚠ 表单全自绘 |
| K-5 | HighlightTagRulesPage + 编辑页 | 同上设置页规范 | `ProfileSubPages.ets:2615-2896` + `:2897-3081`，26 / 18 hex、9 / 7 `Row(` | 偏差 | ⚠ |
| K-6 | CacheManagementPage 整页 | `BookCacheManageScreen.kt:154` `AppScaffold`、`:157` `DynamicTopAppBar`、`:238` `FastScrollLazyColumn` + `adaptiveContentPadding`、`:429` `NormalCard` | `ProfileSubPages.ets:4333-4554` 14 hex；`:4365-4370` 注释自陈「语义照上游 `BookCacheManageScreen.kt:118-133`」，结构仍是自绘 `Row` / `Column` | 偏差 | ⚠ 只抄语义未抄结构 |
| K-7 | AiChatPage 整页 | 原文档未给上游对应行号 | `ProfileSubPages.ets:4874-5019` 25 hex、6 `Row(` + 8 `Column(` | 偏差 | ⚠ 原文档无上游行号，记 ❓ |
| K-8 | AppSettingsHomePage 相对接近 | `ConfigNavScreen.kt:57-104` 单 `SplicedColumnGroup` + 11 个 `ClickableSettingItem` | `ProfileSubPages.ets:4763-4823` 单张 `Column` 卡片承载 11 个 `SettingsCategoryRow`；行组件自绘 `:4846-4871`（padding 16/16/16/16、title 16、summary 12、右 `reader_next` 18×18、`!last` 时 2px 色块当分隔 `:4868`）；分隔为 10 处手写 `ThemeItemDivider`（`:4796-4814`） | 偏差 | ⚠* 结构对应但行组件与分隔不是公共组件 |
| K-9 | AboutAppPage 相对接近 | 同设置页规范 | `ProfileSubPages.ets:4645-4726` 本文件唯一用 `CollapsingSettingsHeader`（`:4690`），但 `:4694` `about_cat` 72×72、`:4698` `Text('阅读·D').fontSize(18).bold`、`:4699-4701` 版本号 12 + `themeColorSurfaceElevated` + radius 8 仍自绘 | 偏差 | ⚠* 头部用了公共件、内容仍自绘 |

---

## 三、后端对照

### L、阅读会话与朗读
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| L-1 | 朗读整块 | 上游 `readaloud/` 45 文件 / 15,823 行 + `help/readaloud/` 53 文件 / 10,558 行（含发音人 / 语速 / 定时 / 缓存 / 角色） | `textToSpeech` / `CoreSpeechKit` 全仓 0 命中；`ReaderPage.ets:3952` 弹「朗读播放尚未迁移」；数据层 4 文件只被备份读写 | 遗漏 | ⚠ 整块能力不存在（CoreSpeechKit @since 4.1.0(11) 只提供读文本，不等于上游朗读会话） |
| L-2 | 页数预估 | 上游 `reader/pageestimate/` 8 文件 / 1,126 行 | `PageEstimate` 仅 2 处注释：`data/ReaderSettingsRepository.ets:288`、`pages/ReaderPage.ets:316` | 遗漏 | ⚠ 无预估实现 |
| L-3 | 背景音乐 BGM | 上游 `BackgroundMusic` + effect 380 行；`ReaderPage.kt:322-328` `BgmScene` | `BackgroundMusic` / `BgmScene` 0 命中；仅菜单文案 `data/ReaderSelectionMenu.ets:45-46`、`pages/ReaderSettingsPage.ets:76-77` | 遗漏 | ⚠ 只有文案没有播放 |
| L-4 | 角色胶囊 | 上游 `core/cast` 4 文件 / 586 行 | `RoleCast` / `castCapsule` 0 命中；归入 L-1 朗读依赖 | 遗漏 | ⚠ 随朗读整块缺失 |
| L-5 | 章节摘要 / 模拟追读 | 上游 `ChapterSummarySheet.kt` / `SimulatedReadingSheet.kt` | 本地仅 1 处动作池 id | 遗漏 | ⚠ 无对应面板 |

### M、内容解析
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| M-1 | HTML 富文本 | `EpubFile.kt:201` `bodyElement.outerHtml()`、`:181-182` `formatKeepImg`；`AndroidReaderHtmlSourceResolver.kt:187` `fromHtml`、`:155-184` `styleAt` 12 字段；`ReaderChapterSource.kt:82-94` `ReaderInlineSourceStyle` 11 字段 | `data/EpubRepository.ets:928` `.replace(/<[^>]+>/g, '')` 去标签；`data/LocalTextSemantics.ets:1-7` 五字段无样式；`fontSizeScale` 22 处是标题分段不是富文本 | 遗漏 | ⚠ 样式与内联结构全丢 |
| M-2 | 超链接 | `AndroidReaderHtmlSourceResolver.kt:175` `URLSpan` → link；`ReadBookController.kt:594-595` 点击处理 | `URLSpan` / `linkHref` / `openLink` 0 命中；依赖 M-1 的 HTML 保留 | 遗漏 | ⚠ 正文内链接不可点 |

### N、分页与缓存
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| N-1 | 中文断行 | `ChineseLineBreaker.kt` 232 行，HANG / PULL_PREVIOUS / REWIND + 两张标点表 | `reader/ReaderTextLayoutEngine.ets` 434 行：`:223` `wordBreak: BREAK_WORD`、`:229` `paragraph.layoutSync`、`:278-320` `reclaimTrailingSpaces` 阈值 `contentWidthVp * 0.75`；`pages/LocalReaderPaginator.ets:464-467` 标题不走系统断行、`:155 toClusters` | 偏差 | ⚠ 断行规则不同 |
| N-2 | 流式分页 | `ReaderPartialPagePolicy.kt:27-43` `shouldPublishPage` | 0 命中；`LocalReaderPaginator.ets:541` `return pages` 整章一次返回 | 遗漏 | ⚠ 无流式发布 |
| N-3 | 章节分页快照 | `ReaderChapterPaginationSnapshot.kt:3-22` `pageStarts` / `contentEnd` / `generation` + `ReadBook.kt:615-672` | `PaginationSnapshot` / `pageStarts` 0 命中 | 遗漏 | ⚠ 每次重排无快照复用 |
| N-4 | 滚动页绘制缓存 | `ScrollPageDrawCache.kt:39-62` 8 条 LRU（identityHashCode） | 0 命中；`ReaderCanvasSurface.ets:909-917` 仅选区几何 | 遗漏 | ⚠ 滚动重绘无页级缓存 |
| N-5 | 图片缓存 key | `ReaderImageCachePolicy.kt:5` key = `source \| WxH`；`:9` `withGeneration` | `ReaderCanvasSurface.ets:922` Map、`:968` `set(source)`、`:931` `IMAGE_CACHE_LIMIT = 32` | 偏差 | ⚠ 只按 source，宽高不同图互相顶掉 |
| N-6 | 气泡图缓存容量 | `ReaderTextBackgroundLoader.kt:26-30` `LruCache(maxOf(16MB, maxMemory/8))`，`sizeOf = allocationByteCount` | `ReaderCanvasSurface.ets:932` `BG_IMAGE_CACHE_LIMIT = 16` 按条数 | 偏差 | ⚠ 按条数不按字节，大图易挤爆 |
| N-7 | SVG 路径缓存 | `ReaderPageDecorationDrawCache.kt:154` `ReaderSvgPathCache` | 0 命中；`ReaderCanvasSurface.ets:2942` 注释「没有 SVG 路径字段」 | 遗漏 | ⚠ 装饰 SVG 每次重建路径 |
| N-8 | 邻章预排 | 上游有邻章分页预取（材料未给具体行号） | `ReaderPage.ets:2269` `prefetchAdjacentChapters()` 首句 `if (!this.usesCanvasScroll()) return;`；`:2261` 注释自述取舍 | 偏差 | ⚠* 仅 canvas 滚动模式预排，原文档自述「本地取舍非遗漏」 |
| N-9 | 正文读取方式 | 上游按章节流式读（材料未给具体行号） | `data/BookRepository.ets:2732` `readTextFileAsync` 分块 `:2739 chunkSize = 512 * 1024`，但 `:2073` 拼成整串；`:2439` 的 512000 只是扫描窗口 | 偏差 | ⚠ 分块读取后仍整串驻留 |

### O、排版精度
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| O-1 | 单图整图阈值（单位错配） | `ReaderChapterBlockMeasurer.kt:106` `standaloneImageThresholdPx = 80f`（px）；`:471-472` 用 `>=` 且 `\|\|` 组合 | `LocalReaderPaginator.ets:404-408` 用 `&&`；`ReaderPage.ets:5711-5716`/`:5775-5780` 存 vp；`:2381`/`:2519`/`:4439` `px2vp(80)` | 偏差 | ⚠ 密度 3.5 下上游 80px≈22.9vp、本地 80vp 宽 3.5 倍；200×50 横条图上游整图、本地按行内处理 |
| O-2 | 图片左右对齐 | `LegacyReaderChapterPaginator.kt:154-158` `LEFT → START` / `RIGHT → END` | `ReaderPage.ets` 0 命中；`READER_IMAGE_STYLE_OPTIONS :79-84` 只有 `DEFAULT` / `FULL` / `TEXT` / `SINGLE` | 遗漏 | ⚠ 缺的是数据回落不是 UI 档位 |
| O-3 | 图片 src 参数 | `LegacyReaderImageOptionsResolver.kt:18-58` 解析 `style` / `width` / `pclick` / `click` | `pclick` 0 命中；`isLocal` 恒 true，当前形态暂不可感知 | 遗漏 | ⚠* 本地书场景下无可见差异 |
| O-4 | 段评占位字 | `ReaderChapterBlockMeasurer.kt:53-58` enum `SRC_REPLACE('袮')` / `REVIEW('꧁')` | `袮` 3 处 `ReaderPage.ets:2382`/`:2520`/`:4407`；`꧁` 0 命中 | 偏差 | ⚠* 少 REVIEW 占位字 |
| O-5 | 高亮边框三字段 | `ReaderCharacterStyle.kt:12-14` `borderColorArgb` / `borderWidthPx` / `borderRadiusPx`；`:23-26` 四 spacing | `ReaderHighlightRuleRepository.ets:109-110` 自注缺三边框字段 | 遗漏 | ⚠ 规则数据层无边框三字段 |
| O-6 | 续行缩进 | `ReaderChapterBlockMeasurer.kt:28`/`:304-309`、`ReaderPaginator.kt:743` | `restLineIndentWidthPx` 0 命中 | 遗漏 | ⚠ 无续行缩进量 |

### P、界面行为（依赖后端支撑）
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| P-1 | 每书翻页动画 | `Book.kt:274-285` `setPageAnim` 三级回落；`PageAnimConfigSheet.kt:19` `-1` 选项 | `model/Book.ets` `pageAnim` 0 命中、只有全局 `ReaderSettingsRepository.ets:216`；动画本体六档 `ReaderPage.ets:124` + 四档速度 `:3201`/`:3340` + 折页三色 `ReaderPageCurl.ets:68-70` 全齐 | 遗漏 | ⚠ 缺每书选择层（约 100 行） |
| P-2 | 墨水屏动画档 | `ReadBookConfig.kt:562` `pageAnimEInk = 4`、`:934-940` `curPageAnim` | 0 命中 | 遗漏 | ⚠ 无墨水屏档 |
| P-3 | 大图预览 | `PhotoSheet.kt:45-98` 缩放 + 保存相册 | `ReaderPage.ets:485-486` `imagePreviewVisible` / `imagePreviewUri`，只 Contain，无缩放无保存 | 偏差 | ⚠ 只能看不能操作 |

### Q、页模型与滚动
| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| Q-1 | 页身份表示 | 上游 `ReaderPage` 用「章号 + 页号」显式二元组 | 本地 `LocalReaderPage` 用「数组下标 + 章内位置区间」 | 偏差 | ⚠ 身份语义不同 |
| Q-2 | 页元素类型 | 上游 `ReaderPage.elements` 完整（文本 / 图片 / 批注 / 角色 / 音景 / 分隔线） | 本地 `LocalReaderPage.lines` 只有文本项 + 图片项 | 遗漏 | ⚠ 未包含批注/角色/音景等类型 |
| Q-3 | 页变更标识 | 上游 `revision` / `layoutRevision` 表达页内容是否变化 | 本地接口未暴露等价字段；重绘由 `readerCanvasRenderer.clearParagraphs()` 显式触发 | 偏差 | ⚠* 以显式清空替代 revision |
| Q-4 | 页表结构 | 上游「按章缓存页列表 + 以 `page.id` 为 key 的 `pageContext` 缓存」 | 本地「整章 `localReaderPages` 数组」，无按 id 的独立 pageContext 缓存层（定位/锚文本在 `paginate` 时算进 `LocalReaderPage`） | 偏差 | ⚠* 少一层缓存 |
| Q-5 | 图片就绪更新 | 上游原地改 `revision` 重绘 | 本地重排整章 | 偏差 | ⚠* 结果都更新，代价不同 |
| Q-6 | 四页窗口 | 上游 previous / current / next / nextPlus | 本地同结构 | — | ✓ |
| Q-7 | 页面起始位置 | 上游 `pageStart()` 动态计算（遍历 elements，排除 emphasized） | 本地预存 `LocalReaderPage.startPosition`（排版时已算好） | 偏差 | ⚠* 预存 vs 动态 |
| Q-8 | 纯标题页跳过 | 上游 `locateOrNull` 靠 `pageStart()` 对纯标题页返回 `null` | 本地定位循环显式 `continue` 掉 `titleOnly` 页 | — | ✓ 机制不同效果一致 |
| Q-9 | 定位主键 | 上游 `chapterPosition` | 本地 `durChapterPos` → `toRenderPosition` | — | ✓ 都以章内字符位置为主键 |
| Q-10 | 占位页表示 | 上游布尔 `isPlaceholder` + 独立占位页对象（`centeredReaderMessagePage`）+ 两处提示逻辑 | 本地 `messageText?` 字段（同一 `LocalReaderPage` 结构内）+ `boundaryMessage` 单状态合并两处提示 | 偏差 | ⚠* 结构不同 |
| Q-11 | 有页优先 | 上游 `pages.current ?: return` 表达「有页就画页、不抢提示页」 | 本地等效逻辑在 `appendBoundaryPlaceholders` | — | ✓ |
| Q-12 | 占位页语义 | 上游 `isPlaceholder = true` 的页无正文 elements | 本地占位页 `lines` 为空、`messageText` 有值 | — | ✓ |
| Q-13 | 跨页选区页范围 | `ReaderSelection.kt:21` `selectionPages()` = `listOfNotNull(current, next, nextPlus)`，**不含 previous** | 材料只读到 `ReaderCanvasSurface.ets:651-652` `selectionStart/End` 渲染坐标与 `:670-679` px 命中回填；未读到 `selectionPages()` 等价实现 | 待确认 | ❓ 需确认本地滚动模式是否跨到 previous |
| Q-14 | 跨章选区开关 | `ReaderSelectionPolicy.kt:171` `extend` 默认 `allowChapterCrossing = false`，滚动模式传 true 才跨章 | 材料未读到 `allowChapterCrossing` 等价显式开关 | 待确认 | ❓ 本地跨章选区判据未查明 |
| Q-15 | 标题/正文选区坐标系 | `ReaderSelection.kt:25` `anchorIsTitle` / `focusIsTitle`，标题与正文是独立坐标系 | 材料未读到本地「标题/正文独立坐标系」等价字段 | 待确认 | ❓ |
| Q-16 | 滚动衰减 | `ReaderCanvasSurface.kt:261` `rememberSplineBasedDecay<Float>()`；reader 包内无显式摩擦常数，由 Compose 按 density 算 spline | `ReaderCanvasSurface.ets:375-399` `ReaderScrollDecay`：`DECAY_RATE_PER_SECOND = 3.3`、`DURATION_MILLIS = 1200`，闭式指数 `totalDistance(v) = v / rate * (1 - exp(-rate * total))` | 偏差 | ⚠* 内建 spline vs 闭式指数，参数化路径不同 |

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 |
| --- | --- | --- | --- | --- | --- | --- |
| A 顶栏与状态栏 | 4 | 0 | 4 | 0 | 0 | 0 |
| B 切角与系统栏避让 | 5 | 0 | 5 | 0 | 0 | 0 |
| C 顶栏与底栏背景视觉 | 5 | 0 | 5 | 0 | 0 | 0 |
| D 底栏阅读进度条 | 6 | 1 | 2 | 3 | 0 | 0 |
| E 底栏按钮行 | 7 | 3 | 3 | 1 | 0 | 0 |
| F 主界面底部导航栏 | 7 | 1 | 5 | 1 | 0 | 0 |
| G 阅读设置 · 四选项面板 | 9 | 0 | 8 | 1 | 0 | 0 |
| H 阅读设置 · 切换控件 | 11 | 3 | 4 | 4 | 0 | 0 |
| I 阅读设置 · 四页内容 | 15 | 1 | 7 | 7 | 0 | 0 |
| J 阅读设置 · 目录列表项 | 18 | 0 | 5 | 13 | 0 | 0 |
| K 设置页设计语言 | 9 | 0 | 7 | 2 | 0 | 0 |
| **前端小计** | **96** | **9** | **55** | **32** | **0** | **0** |
| L 阅读会话与朗读 | 5 | 0 | 5 | 0 | 0 | 0 |
| M 内容解析 | 2 | 0 | 2 | 0 | 0 | 0 |
| N 分页与缓存 | 9 | 0 | 8 | 1 | 0 | 0 |
| O 排版精度 | 6 | 0 | 4 | 2 | 0 | 0 |
| P 界面行为 | 3 | 0 | 3 | 0 | 0 | 0 |
| Q 页模型与滚动 | 16 | 5 | 2 | 6 | 3 | 0 |
| **后端小计** | **41** | **5** | **24** | **9** | **3** | **0** |
| **合计** | **137** | **14** | **79** | **41** | **3** | **0** |

- 一致率（✓ / 合计）：**14 / 137 = 10.2%**。前端 9 / 96 = 9.4%；后端 5 / 41 = 12.2%。
- 三处 ❓ 全在 Q（跨页选区页范围 / 跨章开关 / 标题正文坐标系），都是原材料明写「待补强」的项，未清空前不许当 0。
- 本表**不判优先级、不估工作量**，只把事实排成行。

---

## 五、来源材料

### 5.1 九份原始材料与提取对照

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `reader/evidence-reader-chrome.md`（482） | 六节「上游事实 / 本地事实 / 差异」 | **A–F 共 33 行**（§1 顶栏 4 + §2 切角 4 + §3 背景 5 + §4 进度条 6 + §5 按钮行 7 + §6 主界面底栏 7） | 全文六节差异逐条转行，无遗漏 |
| 2 | `reader/reader-settings/evidence-catalog-settings.md`（416） | 五节差异（两张维度表 + 三段 bullet） | **G–K 共 62 行**（四选项面板 9 + 切换控件 11 + 四页内容 15 + 目录列表项 18 + 设置页设计语言 9） | 原文「相对接近的两个页面」拆成 K-8 / K-9；无遗漏 |
| 3 | `reader/reader-experience-gap-list.md`（516） | 25 条差距清单（A1–E3）+ 11 条证伪表 | **L–P 共 25 行**：A1–A5→L-1..L-5、B1–B2→M-1..M-2、C1–C9→N-1..N-9、D1–D6→O-1..O-6、E1–E3→P-1..P-3 | 证伪表 11 条不进正表，见 5.3 |
| 4 | `reader/layer2-evidence.md`（290） | 六节事实 + 五组「对照要点」 | **Q-1..Q-16**（页身份 3 + 页表 3 + 定位 3 + 边界 3 + 跨页选区 3 + 滚动衰减 1） | 第 5 节跨页选区原文自标「待补强」，记 3 条 ❓；无遗漏 |
| 5 | `reader/reader-algo-evidence.md`（473） | 13 个算法主题的取证 | **已并入 N / O 对应行**（页数预估、BGM、断行、流式分页、章节快照、滚动缓存、SVG 缓存、图片对齐、续行缩进） | 与 gap-list 的 A2 / A3 / C1–C7 / D1 / D6 是同一批事实，同源不重复计；原文档无独立对照结论行 |
| 6 | `reader/reader-evidence-prompt.md`（353） | 取证任务书 | 0 行 | 任务书只列「要取什么证」，不含对照结论与行级事实；其目标已由第 1–4 份材料交付 |
| 7 | `reader/reader-domain-impl-prompt.md`（757） | 实现任务书 9 批 | 0 行 | 任务书；其中差距条目与 gap-list 同源，已在 L–P 覆盖。未落地批次按模板记 ❓ 的规则留待执行时补 |
| 8 | `reader/reader-domain-ui-parity-prompt.md`（1651） | UI 对齐任务书 8 批 | 0 行 | 任务书；其 UI 参数条目与 `evidence-reader-chrome.md` 同源，已在 A–F 覆盖 |
| 9 | `reader/layer2-impl-prompt.md`（229） | 页层实现任务书 4 批（三件小事 / 跨页选区 / 页身份 / 页表跨章） | 0 行 | 任务书；其事实依据是 `layer2-evidence.md`，已由 Q-1..Q-16 覆盖。**该任务书第 25–38 行自称「已纠正的三处（判断材料写错了，以此为准）」，是 `layer2-evidence.md` 的勘误，但本表 Q 段尚未按勘误回写** —— 差异与待办见 5.4 |

### 5.2 合并规则与沿革

- 原阅读器材料**没有一份 property-diff 对照表**：6 份是取证报告、3 份是实现/UI 任务书。本表按 `docs/parity/CATALOG-TEMPLATE.md` 的「非对照表材料处理」规则重组：**evidence → 逐条事实成行；任务书 → 只取已落地行，未落地记 ❓**。
- 合并原「拆成好几个表」的阅读器材料：顶栏 / 底栏 / 进度条 / 按钮行 / 主界面底栏 / 页层 / 算法 / 阅读设置全部并入本册，**不再按区域分册**。
- 原 chrome 表与 settings 表的区域编号（例如 4.x、5.x）未保留为本表编号，统一改为 A–K 顺序编号；原文行号仍保留在「上游」列，可反查。
- 行号基线：本表抄录时的上游为 `bba5c64`，本地为 `a75c616`。两份都是快照值。

### 5.3 证伪表（来自 gap-list，防止把已实现项再当差距）

以下 11 条在原 `reader-experience-gap-list.md` 中被明确记为「已有 / 不是缺口」，本表不再重复列：

| # | 已实现项 | 证据 |
| --- | --- | --- |
| 1 | 翻页动画六档本体 | `ReaderPage.ets:124` |
| 2 | 翻页动画标签与档位 | `ReaderPage.ets:3201` / `:3340` |
| 3 | 折页三色 | `ReaderPageCurl.ets:68-70` |
| 4 | `fontSizeScale` 22 处是标题分段，不是富文本 | `ReaderPage.ets` 相关段 |
| 5 | 段落缓存 `PARAGRAPH_CACHE_LIMIT = 1024` | `ReaderCanvasSurface.ets:918-921` |
| 6 | 四页窗口 / 页身份 | `ReaderCanvasSurface.ets:423-461`、`ReaderPageIdentity.ets`（160 行） |
| 7 | 邻章页进窗口表 | `ReaderPage.ets:2163` `mergeAdjacentChapterPages` |
| 8 | 章末 20dp | `ReaderPage.ets:5906` |
| 9 | 高亮规则页（885 行） | 文件在、功能齐 |
| 10 | 目录（1162 行）与阅读搜索（599 行） | 文件在、功能齐 |
| 11 | 两端对齐、分栏四档 | 实现已在 |

### 5.4 材料勘误：`layer2-impl-prompt.md` 对 `layer2-evidence.md` 的三处更正

`reader/layer2-impl-prompt.md:25-38` 有一节「已纠正的三处（判断材料写错了，以此为准）」，指出 `layer2-evidence.md` 的三处判断有误。**本表 Q 段是按 `layer2-evidence.md` 登记的原口径，没有按这三处勘误回写**——回写需要重新打开源码核对，超出本表「只重组现有材料」的范围。三条勘误原文要点如下，Q 段相关行引用时以本节为准：

| # | 勘误内容 | 影响本表哪一行 | 现状 |
| --- | --- | --- | --- |
| 1 | `titleOnly` 是 **9 处**不是 7 处：`ReaderPage.ets:1890`、`:1902`、`:1960`、`:2018`、`:4387`、`:4444`、`:4482`、`:4509`，加 `:4804` 的赋值；其中 `:4444`/`:4482`/`:4509` 是「标题页按整屏高算滚动高度」，**置真会改变滚动行为** | Q-8（纯标题页跳过） | 本表 Q-8 未记处数，只记机制差异，勘误不改变该行结论 |
| 2 | **页表跨章的代价被低估**：`currentPageIndex` 52 处、`localSemanticContent` 19 处、`localSemanticDocument` 11 处、`imageSizes` 11 处，加 `scrollOffset` 的章内语义，共 5 组状态要跟着改 | Q-4 / Q-5（页表结构与图片就绪更新） | 本表只记结构差异，未估工作量；本表本来就不判优先级，勘误不影响结论 |
| 3 | **D4 原判「跨页选区 `未接`」是误判**：上游 `extend` 默认 `allowChapterCrossing = false`、`last = if (isScroll) 2 else 0`，**翻页模式本就只选当前页，本地一致**；应改判 `已接（限翻页模式）`，滚动模式那档另起一行 | Q-13 / Q-14 / Q-15 三处 ❓ | 本表 Q-13..Q-15 问的都是**滚动模式**的跨页/跨章行为，与勘误的「翻页模式一致」不冲突；但若引用 Q 段回答「本地跨页选区是不是没做」，**须先读这条勘误**，翻页模式那档是已接，不是遗漏 |

### 5.5 本表没做的事

- **没有重新取证**：所有行都来自上述 9 份材料，没有打开上游或本地源码逐行复核；行号是材料里的快照值，改代码前必须 `grep -n` 现取。
- **没有上机**：❓ 三条与所有「用户可感知」结论都未在模拟器上验证。
- **没有判定优先级**：`⚠` / `⚠*` 只表示差距性质，不表示该先修谁。
