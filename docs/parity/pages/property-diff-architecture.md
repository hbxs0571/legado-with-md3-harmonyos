# 架构 · 前后端对照表

> 上游 = 基础包 core（路径相对上游仓库根 `app/src/main/java/io/legado/app`）
> 本地 = legado-with-md3-harmonyos（路径相对本地仓库根）
> 基线：上游 `bba5c64`（2026-10-26）/ 本地 `57f20db`（2026-12-02）；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由本轮实读源码汇总（命令与命中数见各行「本地」列），不引用页面级对照表

## 〇、读法

本表不是某一页的对照表，而是**两套工程的骨架对照**：上游 Compose + ViewModel + Repository + Room 的分层长什么样，本地 ArkUI 用什么替代了什么、替代到什么程度。判据与页面表相同，只是「属性」一行换成「一项结构机制」。

几处必须先说清的口径：

- **「前端」= 界面层结构**（导航、状态归属、契约签名、主题下发、动效机制、列表虚拟化、组件通信、文案与无障碍、生命周期、壳层体量）。**「后端」= 数据与领域层结构**（DAO、实体与迁移、仓储、领域构件、跨层通信、异步并发、网络收口、日志、目录骨架）。
- **上游对标对象是基础包 core**，不是漫画增强版，也不是 M3 规范本身。上游 `app/build.gradle.kts` 在基线 `bba5c64` 只有 `create("app")` 一个 flavor。
- **「层没落地」不等于「平台做不到」**：ViewModel、Contract、Gateway、DAO 四层本地基本没有，但这些在 ArkUI 里全都能写出来（本地已经有 1 个 ViewModel、6 个 Contract、8 个 UseCase 作为存在性证明）。凡是这类，一律记 `⚠`，不记 `🚫`。
- **本表没有 `🚫` 行**：唯一能指到 SDK 缺口的只有折叠屏铰链几何（`data/MainPaneLayout.ets:90` 自注 SDK 无 hinge API、`usesHinge` 恒 false），它归在 A-4 的说明里，不单独成行——因为缺口是一行注释而不是一条能力。
- **规模数字不是差距**：`@Composable` 1,440 对 `@Component` 281、上游 1,771 个 `.kt` 对本地 560 个 `.ets`，这些是两种语言、两种组件模型的必然产物，判 `✓` 并写明「规模事实，非差距」。判据是「同一个属性，用户看到或程序行为是否相同」。

三条纪律（与页面表一致）：

1. **行号是快照值**：开工前 `grep -n` 现取，不许照抄本表行号去改代码。
2. **两边都要有代码原文**：只写「已实现」不算；本地「没有」要写检索命令与命中数。
3. **数字必须同句写口径**：本表所有计数都用 `grep -rho`（按出现次数）而不是 `grep -rl`（按文件数），命令写在行内。

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 提交 | `bba5c64`（2026-10-26） | `57f20db`（2026-12-02） |
| 语言 / 框架 | Kotlin + Jetpack Compose（Material 3） | ArkTS + ArkUI（Stage 模型） |
| 规模 | `app/src/main/java/io/legado/app` **1,771 个 `.kt` / 344,899 行** | `entry/src/main/ets` **560 个 `.ets` / 247,104 行** |
| 应用入口 | `ui/main/MainActivity.kt` 1,247 行 + `MainScreen.kt` 915 + `MainNavGraph.kt` 2,041 + `MainViewModel.kt` 129 = **4,332 行** | `pages/Index.ets` **19,259 行** + `entryability/EntryAbility.ets` 233 行 = **19,492 行** |
| 依赖注入 | Koin，`di/` 只有 `appModule.kt` 与 `appDatabaseModule.kt` 两个文件 | 无（静态类 + 参数传递） |
| 数据库 | Room，`data/AppDatabase.kt:139` `version = 133,` | `@ohos.data.relationalStore`，`data/RdbSchema.ets:17` `static readonly version: number = 22;` |

本地顶层目录实测（`find <dir> -name '*.ets'` 数文件、`cat` 累计行数）：

| 目录 | 文件 | 行数 |
| --- | --- | --- |
| `pages/` | 71 | 107,036 |
| `data/` | 178 | 58,541 |
| `reader/` | 71 | 24,954 |
| `components/` | 88 | 20,927 |
| `bookSource/` | 41 | 11,120 |
| `readaloud/` | 27 | 9,671 |
| `model/` | 46 | 5,201 |
| `ai/` | 17 | 4,404 |
| `lib/` | 19 | 4,264 |
| `viewmodel/` | 1 | 753 |
| `entryability/` | 1 | 233 |

上游顶层目录实测：

| 目录 | 文件 | 行数 |
| --- | --- | --- |
| `ui/` | 778 | 204,312 |
| `help/` | 174 | 33,107 |
| `data/` | 227 | 27,204 |
| `domain/` | 186 | 13,524 |
| `feature/` | 78 | 14,595 |
| `core/` | 5 | 1,207 |

## 二、前端对照

### A. 应用壳体与导航

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 页面栈的承载方式 | `ui/main/MainActivity.kt:768` `NavDisplay(`，全仓只此 1 处 | `pages/Index.ets:15661` `routeContent(routeParam: RouteParam) {`；`:18860` `this.routeContent({ route: this.route })` | 偏差 | ⚠ 上游用 nav3 的 `NavDisplay` 一次渲染整个 scene 栈；本地把「渲染哪条路由」做成 `@Builder` 的参数，外壳自己维护分支 |
| A-2 | 路由标识的单位 | `ui/main/MainDestination.kt:7` `sealed class MainDestination(val route: String, @StringRes val labelId: Int)`；`:38` `val mainDestinations = persistentListOf<MainDestination>(Home, Bookshelf, Explore, Rss, My)` | `model/Book.ets:344` `export enum AppRoute {`，**30 个成员**（HOME / BOOKSHELF / DISCOVER / SUBSCRIPTIONS / … / REMOTE_BOOK） | 偏差 | ⚠ 上游一级 destination 只有 5 个 sealed object，二级页面是全仓 76 个 `MainRoute*` 类型；本地压成 30 个字符串枚举，一级与二级混在一个枚举里，没有类型区分 |
| A-3 | 回退栈的数据结构与操作 | `ui/main/MainNavigator.kt:28` `fun navigateToRoute(backStack: MutableList<NavKey>, route: NavKey, resetToHome: Boolean = false)`；`:39` 带 `tracker: MainNavRouteTracker?` 的重载 | `pages/Index.ets:1109` `@State paneStack: AppRoute[] = [AppRoute.HOME];`；`:18351`–`:18364` 去重 / 截断 / 追加三支 | 偏差 | ⚠ 上游回栈是 `MutableList<NavKey>` 且由 nav3 托管；本地是 `AppRoute[]`，同一个数组既当回退栈又当「双栏左栏是谁」，两种语义纠缠 |
| A-4 | 场景策略（单栏 / 双栏 / 浮层） | `ui/main/MainActivity.kt:786`–`:808` `sceneStrategies = listOf(remember { ModalOverlaySceneStrategy(...) }, remember(listDetailEnabled) { ListDetailSceneStrategy(...) }, SinglePaneSceneStrategy(),` | `data/MainPaneLayout.ets:99` `export function paneLayout(`；`pages/Index.ets:18373` `private currentPaneLayout(): MainPaneLayout \| null {` | 偏差 | ⚠ 上游是可插拔的 strategy 接口（依序询问，谁先返回非 null 谁接管）；本地是一个几何函数 + 两个分支，效果等价但没有扩展点。另有一处硬缺口：`data/MainPaneLayout.ets:90` 自注「SDK 里没有 hinge 相关 API，所以 `usesHinge` 恒为 false」 |
| A-5 | 双栏成立的判据 | `ui/main/MainActivity.kt:566` `val hasAdaptivePair = listDetailEnabled && paneStack.size >= 2 &&` | `pages/Index.ets:18387` `if (this.paneStack.length < 2) { return null; }`；`:18389` `const listRoute = this.paneStack[this.paneStack.length - 2];` | — | ✓ 同一条判据：栈尾两项都要支持双栏才成对，否则单栏 |
| A-6 | 可预测返回手势 | `ui/main/bookshelf/BookshelfScreen.kt:512` `PredictiveBackHandler(enabled = bookGroupStyle == 2 && !isInFolderRoot && !isEditMode) { progress ->`；`ui/main/homepage/HomepageModuleManageSheet.kt:202` `PredictiveBackHandler(` | `pages/Index.ets:15641` `onBackPress(): boolean {`；`:15480` `private handleSystemBack(): boolean {` | 遗漏 | ⚠ 本地只有布尔返回拦截（吃掉 / 不吃），没有 `progress: Float` 进度回调，「手指还没松就把分组页往外拖」做不出来 |

### B. 状态归属

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 页面状态的容器 | 全仓 `*ViewModel.kt` **103 个文件 38,391 行**；`ui/main/bookshelf/BookshelfViewModel.kt:110`–`:152` 15 个 `MutableStateFlow`（groupIdFlow / searchKeyFlow / loadingTextFlow / … / upBooksCountFlow） | `viewmodel/` 目录只有 1 个文件 `viewmodel/BackupConfigViewModel.ets`（753 行，`:288` `export class BackupConfigViewModel`）；`grep -rn 'class .*ViewModel'` 全仓命中 **1** | 遗漏 | ⚠ 103 对 1。上游每页一个状态容器、容器外只读；本地状态留在页面组件的 `@State` 里，页面即容器 |
| B-2 | 状态变更的入口数 | `ui/config/readConfig/ReadConfigViewModel.kt:52` `fun onIntent(intent: ReadConfigIntent) {` —— 一个页面一个入口 | `pages/ReaderSettingsPage.ets` 实测 `@Prop` **206 个** / `on*Change` **396 处** | 偏差 | ⚠ 上游一页收一种 intent；本地收 396 个回调。新增一个设置项要在四处挂载点各接一根线，漏接不报错（见 J-2） |
| B-3 | 状态向下传递的形态 | `ui/main/bookshelf/BookshelfScreen.kt:187` `val state by viewModel.uiState.collectAsStateWithLifecycle(),`；`:206` `onIntent = viewModel::onIntent,` —— 一个 state 对象 + 一个函数引用 | 全仓 `@Prop` **1,420 处**（pages 918 / components 496 / data 4 / reader 0）；`pages/Index.ets` 自身 11 个 | 偏差 | ⚠ 上游一次传一个对象；本地逐字段传，字段随上游增长线性膨胀（单文件 206 个 `@Prop`） |
| B-4 | 页面状态的形状 | `ui/config/readConfig/ReadConfigContract.kt:7` `@Stable data class ReadConfigUiState(` | 无（本地 `export interface` 533 个描述类型，但没有 UiState 这一层） | 遗漏 | ⚠ 缺「一个页面的全部状态打包成一个不可变对象」，因此也没有状态快照、回滚这类能力 |
| B-5 | 状态机制所属代际 | Compose 运行时：`mutableStateOf(` **1,150 处**、`remember {` **733 处**、`collectAsStateWithLifecycle` **253 处** | V1 家族：`@State` **2,052** / `@Prop` **1,420** / `@StorageProp` **1,653** / `@Watch` **191** / `@Builder` **744** / `@BuilderParam` **30**；V2 家族 `@ComponentV2` / `@ObservedV2` / `@Trace` / `@Local` / `@Param` / `@Event` / `@Monitor` / `@Computed` **全部 0** | 偏差 | ⚠ 全仓零 V2。后果是 `@Prop` 对 class 做深拷贝、嵌套字段变更不触发刷新（`docs/BUGS.md` 5.3 已记）；要观察嵌套只能上 `@Observed` + `@ObjectLink`——而这两个本地也是 **0** |

### C. 契约与依赖注入

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | UiState / Intent / Effect 契约的数量 | 全仓 `*Contract.kt` **60 个 7,678 行**：ui/book 28 / ui/config 16 / ui/main 4 / ui/rss 2 / ui/replace 2 / ui/dict 2 / ui/tagGroupRule 1 / ui/login 1 | `find -name '*Contract*.ets'` 命中 **6 个**：`bookSource/ExploreShowContract.ets`、`bookSource/SearchContract.ets`、`data/BookInfoEditContract.ets`、`data/CacheManageContract.ets`、`data/HomepageContract.ets`、`data/KnowledgeContract.ets` | 遗漏 | ⚠ 6 对 60，且这 6 个只是「带 kind 判别字段的 interface 组」——`bookSource/SearchContract.ets:10` 自注「ArkTS 没有密封类，用带 kind 判别字段的接口 + 构造工厂表达 sealed interface」 |
| C-2 | 依赖注入容器 | `di/appModule.kt:575` `viewModelOf(::DictRuleViewModel)` 起，`viewModelOf(` **74 处**；调用侧 `koinViewModel()` **71 处**；`di/` 只有 2 个文件 | `grep -rn 'Injectable\|provide('` 命中 **0**；全仓 `new XxxRepository(` **0 处**；`data/` 下 `static xxx(` **1,050 个**，公开静态入口 `grep -rho '  static [a-zA-Z]*('` 计 **429** | 遗漏 | ⚠ 上游 74 个 VM 从容器取，本地静态类直取。代价是没有替换点——测试想换假仓储必须改源码，而不是改装配 |
| C-3 | 组件的函数签名 | `ui/config/readConfig/ReadConfigScreen.kt:28` `fun ReadConfigScreen(state: ReadConfigUiState, onIntent: (ReadConfigIntent) -> Unit, onBackClick: () -> Unit)` | `pages/ReaderSettingsPage.ets:409` `@Prop @Watch('onAsSheetChanged') asSheet: boolean = false;`（同页另有 205 个 `@Prop`） | 遗漏 | ⚠ 上游固定三参数；本地是 206 个 `@Prop` + 396 个回调的开放签名，同一组件四处挂载各手写 300 行左右接线（J-2） |

### D. 主题下发

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 色板的传递机制 | `ui/theme/LegadoTheme.kt:117` `val LocalLegadoColorScheme = staticCompositionLocalOf<LegadoColorScheme> {`；全仓 `CompositionLocal` **92 处**，`MaterialTheme.colorScheme` **70 处** | `data/ThemePalette.ets:1137` `AppStorage.setOrCreate('themeColorPrimary', colors.primary);`（同函数连续 23 条）；全仓 `AppStorage.setOrCreate` **118 处 / 89 个去重键**，`@StorageProp('themeColor*` **1,247 处** | 偏差 | ⚠ 上游隐式继承（祖先提供、后代随手取）；本地全局字符串键。失败模式不同：上游漏 provide 直接抛 `error("No ColorScheme provided")`，本地漏 set 只是静默取默认色 |
| D-2 | 字体槽位的下发 | `ui/theme/LegadoTheme.kt:85` `data class LegadoTypography(` —— 24 个槽位（headline/title/body/label 各 3 号 × 常规/Emphasized 两档） | `components/typography/TypographyTokens.ets` **52 个 `export const`** = 24 槽位 × 2（字号 + 行高）+ 4 个 M3 原生 `TYPE_SCALE_*`（`:132` `TYPE_SCALE_HEADLINE_MEDIUM: number = 28;`） | 偏差 | ⚠ 上游调用点写 `LegadoTheme.typography.titleMedium` 一处取全；本地没有这个机制（该文件 `:7` 自注「SDK 全目录 grep `CompositionLocal` 零命中」），调用点必须显式写出槽位名与行高两个常量 |
| D-3 | 改主题之后谁重新渲染 | 改 seed → `LegadoTheme` 重组 → `CompositionLocal` 的全部读取者一起重画 | `AppStorage.setOrCreate` 118 处逐键写入 → `@StorageProp` 1,653 处各自响应 | 自造 | ⚠ 上游一次替换整棵树，本地逐键通知。后果：新增色位必须同时改写入侧与读取侧，写入侧漏一条则该色位永远停在默认值——`docs/parity/COMPONENT-CATALOG-UI.md` 第十三节记过同类事故（`ThemePaletteColors` 25 字段只广播 23 个） |

### E. 共享元素与形变

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 共享元素转场的登记方式 | `ui/main/MainActivity.kt:772` `sharedTransitionScope = this@SharedTransitionLayout,`；全仓 `sharedElement\|sharedBounds` **18 处** | `components/BookCover.ets:629` `.geometryTransition(this.sharedKey)`；全仓 `geometryTransition` **7 处** | 偏差 | ⚠ 上游把 scope 挂在 `NavDisplay` 上，跨 scene 保持登记（`MainActivity.kt:774` 注释：少了 `SharedEntryInSceneNavEntryDecorator`，书架 scene 一销毁封面登记就没了）；本地靠全局字符串 key 两端配对，没有「栈销毁后登记还在」这层保障 |
| E-2 | 形变的插值对象 | `core/ui/morph/BookMorphState.kt:32` `var screenBounds by mutableStateOf(Rect.Zero)`；`:35` `var screenCornerRadii by mutableStateOf(PlayerPanelCornerRadii.Zero)` | `pages/ReadAloudPlayerPage.ets:1153` `class PointVector extends Array<MorphPoint> implements AnimatableArithmetic<PointVector> {`；`:1161` `plus(rhs: PointVector): PointVector {`、`:1170` `subtract(` | 偏差 | ⚠ 上游把形变当状态（两个 `mutableStateOf` 之间由 Compose 补间），本地拆成「可做算术的数组」由 `@AnimatableExtend` 驱动（`:1261`/`:1266`/`:1271` 三个 `@AnimatableExtend(Polygon)`）。另：上游 `RoundedPolygon` 全仓 **0 命中**、`core/ui` 下 `cubicTo\|lineTo` 也 **0**——「上游用 RoundedPolygon 算圆角多边形形变」的说法是错的 |
| E-3 | 导航转场的时长 | `ui/main/ModalOverlaySceneStrategy.kt:37` `internal const val NAV_SLIDE_DURATION_MILLIS = 480`；`:38` `NAV_FADE_DURATION_MILLIS = 360` | `pages/Index.ets:18385` 注释「时长取 `ui/main/ModalOverlaySceneStrategy.kt:37` 的 `NAV_SLIDE_DURATION_MILLIS = 480`」 | — | ✓ 数值同源、有出处，不是取近似值 |

### F. 列表与虚拟化

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 长列表的构建原语 | 全仓 `LazyColumn` **268 处** | 全仓 `LazyForEach` **25 处** / `ForEach` **334 处** / `IDataSource` **5 个实现** | 偏差 | ⚠ 上游 `LazyColumn` 自带 item 复用；本地要虚拟化必须先声明 `IDataSource` 子类（`pages/BookshelfPage.ets:108` `class BookshelfBookDataSource implements IDataSource {`），成本高，所以只有 5 处做了 |
| F-2 | 列表随数据变化的更新方式 | `ui/main/bookshelf/BookshelfScreen.kt:188` `val allGroups by viewModel.allGroupsFlow.collectAsStateWithLifecycle(),` —— 同一 flow 多消费者订阅，各自重组 | `pages/BookshelfPage.ets:4542` `LazyForEach(this.bookshelfData, (book: Book) => {`（`:4541` 注释「LazyForEach 只创建视口内 + cachedCount 的项，ForEach 是首帧全量建」） | 自造 | ⚠ 上游订阅即响应；本地必须手工在仓储变更后调 `notifyDataReload()`，漏调界面停在旧数据（这类漏调是本地一类高发缺陷） |
| F-3 | 首帧构建量 | 由 `LazyColumn` 兜住，视口外的组合函数不执行 | `ForEach` **334 处**意味着首帧全量构建；`LazyForEach` 只占两者之和的 **7.0%**（25 / 359） | 自造 | ⚠ 虚拟化覆盖率是本地列表性能的主要变量，页面越大越明显（`pages/Index.ets` 19,259 行、`pages/BookshelfPage.ets` 5,171 行） |

### G. 组件体系

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 组件单位的数量级 | 全仓 `@Composable` **1,440 处** | 全仓 `@Component` **281 处** / `struct` **305 个**（其中 `export struct` 197 个） | — | ✓ 规模事实，非差距。`@Composable` 可以是任意私有小函数（一屏常十几个），`@Component` 必须是独立 struct，同粒度会拆出十几倍文件 |
| G-2 | 组件之间传值的机制 | `CompositionLocal` **92 处**：`ui/theme/LegadoTheme.kt:121` `val LocalLegadoTypography = staticCompositionLocalOf<LegadoTypography> {`、`ui/book/manga/MangaReaderScreen.kt:145`–`:156` 五处、`CastSheetCard.kt:177` `val LocalCastSheetVisuals = compositionLocalOf { CastSheetVisuals() }`、`ReadAloudMorphState.kt:305` `val LocalReadAloudMorph = staticCompositionLocalOf<ReadAloudMorphState?> { null }` | `@Link` **3 处**（全是 `visible: boolean`：`components/booksource/SourceCheckRunSheet.ets:23`、`SourceCheckSheet.ets:19`、`SourceLoginSheet.ets:175`）；`@Provide` **4** / `@Consume` **4**，真实在用的只有一对：`pages/ReadAloudPlayerPage.ets:81` `@Provide('flowTexture') private flowTexture: FlowTextureHolder = emptyFlowTexture();` → `components/FlowingTextGlass.ets:76` `@Consume('flowTexture') @Watch('onTextureChange') texture: FlowTextureHolder;` | 偏差 | ⚠ 上游「祖先放、后代取」是常态（92 处）；本地这条通道几乎没用起来（只有 1 对真在用），跨层传值一律逐层 `@Prop` |

### H. 文案与无障碍

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 用户可见文案的存放 | `app/src/main/res/values/strings.xml:4` `<string name="app_name">Legado</string>`，全文件 **3,827 条** `<string ` | 无资源化层；`entry/src/main/ets/components/` 下硬编码中文字面量 **969 处** | 遗漏 | ⚠ 上游文案集中一处、可整体替换（多语言、术语统一）；本地散在 88 个组件里，改一处措辞要全仓搜。这是「文案对不齐」反复出现的原因 |
| H-2 | 无障碍标注 | 全仓 `contentDescription` **855 处**，典型 `feature/explore/ExploreMainRoute.kt:150` `contentDescription = stringResource(R.string.search),` | 全仓 `accessibilityText` **314 处** | 遗漏 | ⚠ 314 对 855，覆盖率约 37%。读屏用户能听到的控件比上游少一半以上 |

### I. 生命周期与状态持久化

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 「进页面干活」的挂点 | 全仓 `LaunchedEffect` **652 处** —— 可声明 key，key 变则重跑，离开组合自动取消 | 全仓 `aboutToAppear` **124 处**（如 `pages/BookshelfPage.ets:576` `aboutToAppear(): void {`） | 偏差 | ⚠ 本地生命周期只有「进/出」两点，没有 key 驱动重跑，也没有「离开即取消」；同等页面逻辑要靠 `@Watch`（191 处）补，两套机制并存 |
| I-2 | 跨进程存活的界面状态 | `rememberSaveable` **125 处** | 无对应机制；`@StorageProp` 1,653 处是进程内存储，进程死即失 | 偏差 | ⚠ 上游能在进程被回收后恢复页面内状态；本地只有落库的读进度一类真正跨进程存活，界面态（滚动位置、展开的折叠项、当前 tab）进程重启即回默认 |

### J. 壳层体量与重复挂载

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 应用壳的体量 | 主壳四文件 **4,332 行**（`ui/main/MainActivity.kt` 1,247 / `MainScreen.kt` 915 / `MainNavGraph.kt` 2,041 / `MainViewModel.kt` 129），`ui/main/` 共 22 个文件 | `pages/Index.ets` **19,259 行**（`@State` 434 / `@Prop` 11 / `Repository.` 724 处）+ `entryability/EntryAbility.ets` 233 行 | 偏差 | ⚠ 4.4 倍。本地把路由表、全部页面接线、全部回调宿主、主题发布、备份调度压在一个文件里；上游分在 nav graph、各 Screen 与各 ViewModel 三处 |
| J-2 | 同一组件的挂载点数量 | `ui/config/readConfig/ReadConfigScreen.kt:28` 单一定义，调用点由 nav3 的 `entry<MainRoute…> { route -> … }` 统一渲染 | `pages/Index.ets` 里 `ReaderSettingsPage({` 出现 **4 次**：`:17164` / `:17693` / `:18011` / `:18445`，四处合计 **1,266 行**接线（实测 322 / 312 / 306 / 323 行） | 偏差 | ⚠ 上游一页一份接线；本地一个组件四份手写接线，且四份已经漂移（并集 324 个键，只有 305 个四处一致）。这是 `docs/BUGS.md` B-01…B-05 的根因 |

## 三、后端对照

### K. 数据访问层（DAO）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | DAO 层的存在与规模 | 全仓 `*Dao.kt` **48 个文件 5,083 行**，例 `data/dao/BookDao.kt:36` `@Dao`、`:37` `interface BookDao {`，文件头 import Room 注解 `@Delete` / `@Insert` / `@OnConflictStrategy` / `@Query` / `@Transaction` / `@Update` | `grep -rho 'class [A-Za-z]*Dao' --include='*.ets'` 命中 **0**；`data/` 下无 `dao` 子目录 | 遗漏 | ⚠ 上游 48 个 DAO 接口承载全部 SQL；本地根本没有这一层 |
| K-2 | SQL 写在哪儿 | 由 Room 在编译期从 DAO 注解生成，调用方只写 `bookDao.getBook(url)` 这类方法名 | 手写字符串 + 静态方法直连 store：`data/BookRepository.ets:393` `const resultSet = await store.querySql(sql, bookUrls);`、`:1265` `const resultSet = await store.querySql(BookRepository.selectChaptersByBookUrl, [bookUrl]);`；取 store 入口 `data/RdbStore.ets:24` `static getStore(context: Context): Promise<relationalStore.RdbStore> {`（全仓 `getStore(` **160 处**） | 自造 | ⚠ 上游 SQL 由框架生成、编译期可校验；本地 SQL 是裸字符串，列名写错只在运行时暴露。本地用「静态方法 + 字符串常量」自建了一层，落在 `data/*Repository.ets`（69 个文件 36,195 行） |
| K-3 | 查询结果到对象的映射 | Room 按 `@Entity` 字段名自动映射，字段改名会编译失败 | 手工逐列取值后组装对象 | 自造 | ⚠ 上游字段改名由编译器兜住；本地要全仓搜列名字符串，漏改一处则该字段永远读到默认值 |

### L. 实体与迁移

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| L-1 | 实体的声明方式与数量 | 全仓 `@Entity` **65 处**，实体集中在 `data/entities/` | 无实体注解；`CREATE TABLE` **63 条语句、去重 35 张表**（`data/RdbSchema.ets`），`CREATE INDEX` **55 条**、`ALTER TABLE` **7 条** | 自造 | ⚠ 上游表结构由注解推导，本地手写 DDL；数量级接近（65 对 35），差在可维护性 |
| L-2 | 版本号与迁移机制 | `data/AppDatabase.kt:139` `version = 133,`；全仓 `AutoMigration` **92 处** | `data/RdbSchema.ets:17` `static readonly version: number = 22;`；迁移靠版本判断 + 手写语句，如 `:1490` `await store.executeSql("ALTER TABLE books ADD COLUMN format TEXT NOT NULL DEFAULT ''");` | 自造 | ⚠ 两仓版本号差 111 次演进（133 对 22）。上游用 `AutoMigration` 声明式生成，本地每条加列/加表都手写，漏一条则该版本升级时崩溃或字段缺失 |
| L-3 | 表清单的可核对性 | `data/AppDatabase.kt` 一处列出全部 `@Entity` 并登记各 `AutoMigration` 区间，看一遍即知有哪些表 | `data/RdbSchema.ets` 的 63 条 DDL 分散在 `CREATE TABLE` / `ALTER TABLE` / 迁移分支里，没有唯一清单 | 偏差 | ⚠ 本地「有哪些表」不是一眼可见的事实，要跑脚本去重才得出 35 这个数——这个数字在既往文档里被反复写错（曾记 18 张、20 张） |

### M. 仓储层

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| M-1 | 仓储的数量与体量 | `data/repository/` **96 个文件 15,673 行**，其中 `class *Repository` **89 个**，平均 163 行/文件 | `data/*Repository.ets` **69 个文件 36,195 行**，其中 `class *Repository` **79 个**，平均 525 行/文件 | 偏差 | ⚠ 个数接近（89 对 79），单文件体量差三倍：本地把取数、业务、事务全塞进一个静态类 |
| M-2 | 仓储的实例化方式 | 经 Koin 注入，构造参数即依赖声明（`viewModelOf(::` 74 处、`koinViewModel()` 71 处） | `grep -rn 'new XxxRepository('` 命中 **0**；全部静态方法调用，如 `pages/BookshelfPage.ets:935` `const unread = BookRepository.unreadOf(book);`；`pages/` 下 `Repository.` **1,212 处** | 自造 | ⚠ 上游依赖在构造签名里显式声明（看签名即知依赖面）；本地静态调用把依赖藏进实现体，只能靠 grep 反查谁依赖谁 |
| M-3 | 事务与批量的边界声明 | Room 的 `@Transaction` 注解（`data/dao/BookDao.kt` 文件头 import 可见） | 手工 `beginTransaction` / `commit` 或逐条 `executeSql`，边界写在实现体里 | 偏差 | ⚠ 上游事务边界是声明式的，读签名即知；本地要读实现才知道有没有包事务，漏包则出现部分写入 |

### N. 领域构件（Gateway / UseCase / Model）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| N-1 | Gateway 层 | `domain/gateway/` **59 个文件 1,193 行**，例 `domain/gateway/AiTextGateway.kt`、`AiChatGateway.kt`、`AiMemoryGateway.kt` | `find -name '*Gateway*.ets'` 命中 **1 个**：`ai/AiTextGateway.ets`（`:19` `export interface AiTextGateway {`、`:34` `export class AiTextRepositoryImpl implements AiTextGateway {`、`:61` `export function aiTextGateway(): AiTextGateway {`）；`grep -rho 'Gateway'` 68 处多为注释引用上游 | 遗漏 | ⚠ 1 对 59。本地这唯一一个形状是对的（interface + impl + 工厂函数），说明这层是「没铺开」而不是「写不出」 |
| N-2 | UseCase 层 | `domain/usecase/` **54 个文件 8,191 行** | `find -name '*UseCase*.ets'` 命中 **8 个**：`ai/AiTextFactoryUseCase.ets`、`ai/CleanSelectedTextUseCase.ets`、`data/AddBookByUrlUseCase.ets`、`data/TocRefreshUseCase.ets`、`reader/speech/AnalyzeChapterSpeechUseCase.ets`、`reader/speech/PrepareChapterSpeechPlanUseCase.ets`、`reader/speech/RefineSpeechWithAiUseCase.ets`、`reader/speech/ResolveLocalSpeakersUseCase.ets` | 遗漏 | ⚠ 8 对 54。本地这 8 个全在新写的 AI / 语音分析侧，说明「新建模块会分层、既有模块不会」 |
| N-3 | 领域模型与存储模型的分离 | `domain/model/` **66 个文件 4,564 行**，与 `data/entities/` 分开（实体是存储形状，domain model 是业务形状） | `model/` **46 个文件 5,201 行**，但同一个 `Book` 既是界面状态又是存储行（`model/Book.ets`，连路由枚举 `AppRoute` 也放在该文件 `:344`） | 偏差 | ⚠ 本地没有「存储形状 / 业务形状」两层，模型对象被两个方向同时拉伸：加一个界面字段就进了表，加一个表字段就上了界面 |
| N-4 | 领域构件是否标出上游对应物 | 不需要（它就是上游） | 大范围标注：`ai/AiTextFactoryUseCase.ets` 文件头自注「逐条对齐上游 `domain/usecase/AiTextFactoryUseCase.kt`（410 行）……本地没有 AiTaskManager（relationalStore 无变更订阅），只保留 `executeStream(...)` 一个入口」 | — | ✓ 这是本地合法「多做」的一处：跨语言移植必须记对应关系，否则后继无人能核对。它不涉及界面控件或文案，不违反一多一少规则 |

### O. 跨层通信

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| O-1 | 广播式事件通道 | `constant/EventBus.kt:3` `object EventBus {`，同文件 **36 个 `const val`**（`MEDIA_BUTTON` / `UP_BOOKSHELF` / `BOOKSHELF_REFRESH` / `ALOUD_STATE` / `TTS_PROGRESS` / `CHECK_SOURCE_DONE` / … / `LOCAL_NETWORK_PERMISSION_REQUIRED`）；全仓 `EventBus.` 引用 **144 处**、收发调用 **111 处**、`LiveEventBus.config()` 在 `App.kt:212` | `grep -rhoE 'eventHub\.(emit\|on)\('` 合计 **10 处**，且只集中在两个文件：`pages/Index.ets:1324` `context.eventHub.on('pauseReadSession', () => this.stopReaderSession());`（连同 `:1327` `'autoBackup'`、`:1330` `'resumeReadSession'`）、`entryability/EntryAbility.ets:144` `'exitApplication'` | 偏差 | ⚠ 144 对 10。上游事件总线是跨模块主要解耦手段（36 个具名事件）；本地的 `eventHub` 只承担「前后台 / 退出」这类进程级信号，模块间一律直接调静态方法 |
| O-2 | 状态订阅通道 | `StateFlow` / `MutableStateFlow` 共 **720 处**，`collectAsStateWithLifecycle` **253 处** | `AppStorage.setOrCreate` **118 处 / 89 个去重键**；`@StorageProp` **1,653 处**（其中 `themeColor*` **1,247 处**）；`@StorageLink` **2 处**（含 1 处注释），真实使用仅 `pages/BookshelfPage.ets:257` `@StorageLink('tocPendingCount') tocPendingCount: number = 0;` | 偏差 | ⚠ 上游订阅是类型化的（flow 泛型即负载类型，改类型编译报错）；本地 AppStorage 键是字符串、值类型靠 `@StorageProp` 声明，键名写错或类型不符不报错 |
| O-3 | 「退出界面后仍在跑」的进程级通道 | Android Service：`service/` **13 个文件 9,078 行**（`AudioPlayService.kt` / `DownloadService.kt` / `TTSReadAloudService.kt` / `CacheBookService.kt` / `BookSourceCheckService.kt` / `ExportBookService.kt` / `WebService.kt` 等），另有 `receiver/` 4 个文件 290 行、`web/` 5 个文件 514 行 | 仅两个文件申请了后台长时任务：`data/ExportBackgroundTask.ets`、`readaloud/ReadAloudBackgroundTask.ets`（全仓 `backgroundTaskManager` 仅此 2 处） | 偏差 | ⚠ 上游 13 个 Service 承担「离开界面继续干活」：播放、下载、TTS、书源校验、缓存书。本地只有导出与朗读申请了后台任务，其余随页面销毁停止——「锁屏后下载中断 / 切页后朗读停」这类问题的架构根因在此 |

### P. 异步与并发

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| P-1 | 并发原语 | 协程：`Dispatchers.IO` **752 处**；`help/coroutine/` **4 个文件**（`Coroutine.kt:22` 注释「链式协程」、`:39` `fun <T> async(`、`:76` `fun timeout(timeMillis: () -> Long): Coroutine<T> {`）；`Semaphore(` **12 处** | `taskpool` **28 处**（`data/ReaderSearchRegex.ets:70` `const matched = taskpool.execute(task).then(`、`data/ReplaceRuleRepository.ets:1030` `outcome = await taskpool.execute(task) as ReplaceRuleWorkerResult;`）；worker 相关文件 **8 个**（`bookSource/` 下几个 Coordinator 等）；`AbortSignal` **0 处** | 偏差 | ⚠ 上游是「单线程模型 + 调度切换」，取消靠结构化并发自动传播；本地是多线程模型（taskpool 与 worker 两套并存），取消没有统一原语（`AbortSignal` 零命中） |
| P-2 | 并发上限的来源 | 从设置读：`domain/usecase/ImportBookshelfUseCase.kt:73` `val semaphore = Semaphore(downloadCacheSettingsGateway.currentSettings.threadCount)`；另有硬编码 `feature/reader/ReaderCanvasSurface.kt:413` `val prefetchSemaphore = Semaphore(2)` | 硬编码常量：`bookSource/BookSourceCheckCoordinator.ets:83` 写死 4 路；`data/TocRefreshQueue.ets:30`–`34` `Math.min(9, updateSearchThreads)` | 偏差 | ⚠ 上游主路径并发数用户可调；本地部分硬编码，改并发要改代码 |
| P-3 | 长任务的可取消性 | 结构化并发：父作用域取消即全部子任务取消，不存在「跑完再回写已销毁界面」 | 页面销毁时在 `aboutToDisappear` 手工置标志位，任务本身不监听取消（`AbortSignal` 0 处） | 遗漏 | ⚠ 本地一类已知缺陷的根因：任务跑完仍向已销毁的组件回写状态 |

### Q. 网络

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| Q-1 | HTTP 客户端 | `okhttp3`，`import okhttp3` 在 **50 个文件**命中（`data/repository/ai/AiHttpClient.kt:4` `import okhttp3.OkHttpClient`） | 系统网络栈：`rcp.createSession` **7 处** —— `ai/AiHttpClient.ets:42`、`data/BookshelfListTransfer.ets:112`、`lib/DirectLinkUpload.ets:180`、`lib/WebDav.ets:115`、`pages/BookInfoPage.ets:1472` 与 `:2982`、`readaloud/CloudTtsProviders.ets:46` | 偏差 | ⚠ 上游一个全局 client 复用连接池与拦截器；本地 7 处各自建会话，其中 2 处直接建在页面文件里。旧文档「`lib/WebDav.ets` 一个会话是全部网络能力」已过时 |
| Q-2 | 网络层的位置 | 收口在 `help/http/` 与 `data/repository/`，新功能要发请求得先进这两处 | 散在调用方：7 处会话创建横跨 `ai` / `data` / `lib` / `pages` / `readaloud` 五个目录 | 偏差 | ⚠ 上游「网络只能从这几处发」靠目录约束；本地没有收口点，任何页面都能起会话 |
| Q-3 | WebDAV / 直链上传的落点 | `help/` 下独立文件承载（WebDAV 管理器、直链上传） | `lib/WebDav.ets`（414 行）、`lib/WebDavSync.ets`（280 行）、`lib/DirectLinkUpload.ets` | — | ✓ 三个文件与上游三处 help 一一对应，是本地网络层做对的少数几处 |

### R. 日志与崩溃

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| R-1 | 内存日志环 | `constant/AppLog.kt:10` `object AppLog`、`:15` `private val mLogs = arrayListOf<Triple<Long, String, Throwable?>>()`、`:22` `val logs get() = mLogs.toList()`、`:26` `@Synchronized fun put(message: String?, throwable: Throwable? = null, toast: Boolean = false)` —— 上限 100 条、头插、毫秒时间戳、不落盘 | `lib/AppLog.ets`（112 行）：`:40` `export class AppLog {`、`:44` `private static readonly limit: number = 100;`、`:59` `static put(message: string, throwable?: Error): void {`、`:72` `static putDebug(`；注释对齐上游 `AppLog.kt:66-70` 的 `recordLog` 开关；文件内无落盘调用 | — | ✓ 结构、上限、头插、调试开关、不落盘全部对齐，且注释带上游行号 |
| R-2 | 崩溃捕获 | `help/CrashHandler.kt`（234 行）实现 `Thread.setDefaultUncaughtExceptionHandler`（`:36-38`），退出码 `:63` `exitProcess(10)` | `lib/CrashHandler.ets`：`errorManager.on('globalErrorOccurred')`（声明在 `@ohos.app.ability.errorManager.d.ts:293`，`@since 18`）；文件内注释记「SDK 文档 `:279-282` 写明观察者捕获异常后进程不会自动退出……所以回调里必须自己退出」，随后同步调 `process.ProcessManager.exit(10)`，退出码对齐上游 | 偏差 | ⚠ 捕获点等价，平台语义不同：Android 未捕获异常后进程本来就会死，鸿蒙回调后进程停在异常现场，必须自建退出路径。该差异已在代码注释写清，属合法平台适配 |
| R-3 | 卡顿 / 冻结监控 | `help/AppFreezeMonitor.kt`（92 行）+ `help/DispatchersMonitor.kt`（61 行），与 `CrashHandler` 合计 387 行 | `find -name '*Monitor*.ets'` 命中 **0**；本地只有一个 `lib/NetworkProbe.ets`，是网络状态探测，不是卡顿监控 | 遗漏 | ⚠ 上游能把「主线程被占多久 / 调度器积压」落进日志；本地没有，卡顿只能靠用户感知与 hilog 现场观察 |

### S. 目录骨架与模块划分

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| S-1 | 后端是否按职责再分子目录 | `data/` 分 `dao` / `entities` / `local` / `model` / `repository` / `security` 六个子目录（227 个文件 27,204 行） | `data/` **178 个文件 58,541 行几乎全平铺在根目录**（仅 `mobi` 8 个、`quantize` 6 个两个子目录），根目录下 164 个文件 55,702 行 | 自造 | ⚠ 上游靠目录划分职责；本地 164 个文件同级，列目录无法分辨哪个是取数、哪个是业务。本表能分开是因为逐文件读过，不是目录告诉的 |
| S-2 | 阅读引擎的归属 | 独立 `feature/reader/` **68 个文件 12,918 行**（含 `core` / `legacy` / `platform` 三个子目录）；`feature/` 合计 78 个文件 14,595 行 | `reader/` **71 个文件 24,954 行**（`cast` 22 / 8,179、`m3` 30 / 6,042、`speech` 8 / 2,096）；引擎本体 `reader/ReaderTextLayoutEngine.ets`（641 行，`:144` `export class ReaderTextLayoutEngine {`） | 偏差 | ⚠ 本地阅读侧体量近上游两倍，但绘制逻辑仍有大量留在 `pages/ReaderPage.ets`（14,121 行）；上游已把绘制拆进 `feature/reader` 三个子层 |
| S-3 | 平台专有 API 的位置 | 无「平台适配层」概念，直接用 Android API（架构差异，不构成缺口） | 也无适配层，平台调用散在业务文件里：`errorManager` 在 `lib/CrashHandler.ets`、`backgroundTaskManager` 在 `data/ExportBackgroundTask.ets`、`rcp.createSession` 有两处在 `pages/BookInfoPage.ets` | 自造 | ⚠ 两边都没有适配层，但本地更吃亏：平台 API 长在业务里，升 SDK 时只能全仓搜 |

## 四、汇总

### 4.1 总表

| 项 | 数值 |
| --- | --- |
| 合计 | **59** 行 = 前端 31 行（第 二 节）+ 后端 28 行（第 三 节） |
| 区域数 | 19 个（A–J 前端 10 区 / K–S 后端 9 区） |
| 一致 ✓ | 6 |
| 差距 ⚠ | 53 |
| 轻微 ⚠* | 0 |
| 待确认 ❓ | 0 |
| 平台无此 API 🚫 | 0 |
| 一致率 | **10.2%**（6 / 59） |

一致率按「✓ 行数 ÷ 合计行数」算。本表 0 行 ⚠*、0 行 ❓、0 行 🚫 不是漏填：架构层每一项要么有对应物（哪怕形态不同也记 ⚠），要么明写「本地没有 + 检索命令」，没有「说不清」的中间态。唯一能指到 SDK 缺口的折叠屏铰链几何已在 A-4 结论里点名（`data/MainPaneLayout.ets:90`），因缺口是一行注释而非一条能力，不单独成行。

### 4.2 按区域分布

| 区 | 属性域 | 行数 | ✓ | ⚠ |
| --- | --- | --- | --- | --- |
| A | 应用壳体与导航 | 6 | 1 | 5 |
| B | 状态归属 | 5 | 0 | 5 |
| C | 契约与依赖注入 | 3 | 0 | 3 |
| D | 主题下发 | 3 | 0 | 3 |
| E | 共享元素与形变 | 3 | 1 | 2 |
| F | 列表与虚拟化 | 3 | 0 | 3 |
| G | 组件体系 | 2 | 1 | 1 |
| H | 文案与无障碍 | 2 | 0 | 2 |
| I | 生命周期与状态持久化 | 2 | 0 | 2 |
| J | 壳层体量与重复挂载 | 2 | 0 | 2 |
| K | 数据访问层（DAO） | 3 | 0 | 3 |
| L | 实体与迁移 | 3 | 0 | 3 |
| M | 仓储层 | 3 | 0 | 3 |
| N | 领域构件 | 4 | 1 | 3 |
| O | 跨层通信 | 3 | 0 | 3 |
| P | 异步与并发 | 3 | 0 | 3 |
| Q | 网络 | 3 | 1 | 2 |
| R | 日志与崩溃 | 3 | 1 | 2 |
| S | 目录骨架与模块划分 | 3 | 0 | 3 |
| — | 合计 | **59** | 6 | 53 |

### 4.3 按形态分布

| 形态 | 前端 | 后端 | 合计 | 含义 |
| --- | --- | --- | --- | --- |
| 偏差 | 17 | 13 | **30** | 两边都有这一层或这一机制，承载方式不同，用户或程序能感知到差别 |
| 遗漏 | 8 | 5 | **13** | 上游有这一层，本地没有；每一项附检索命令与命中数 |
| 自造 | 3 | 7 | **10** | 本地建了上游没有的结构来顶替，需逐项判断是架构差异还是欠债 |
| 待确认 | 0 | 0 | **0** | 无 |
| — | 3 | 3 | **6** | 形态不适用（规模事实、同源数值、上游本无此概念） |
| 合计 | 31 | 28 | **59** | — |

### 4.4 层级落地率（本表最该看的一张）

| 分层构件 | 上游 | 本地 | 落地率 |
| --- | --- | --- | --- |
| ViewModel（`*ViewModel.kt` / `class *ViewModel`） | 103 个文件 38,391 行 | 1 个文件 753 行 | 1.0% |
| Contract（`*Contract.kt` / `*Contract.ets`） | 60 个 7,678 行 | 6 个 | 10.0% |
| Gateway（`domain/gateway/` / `*Gateway*.ets`） | 59 个 1,193 行 | 1 个 | 1.7% |
| UseCase（`domain/usecase/` / `*UseCase*.ets`） | 54 个 8,191 行 | 8 个 | 14.8% |
| DAO（`*Dao.kt` / `class *Dao`） | 48 个 5,083 行 | 0 个 | 0% |
| Repository（`class *Repository`） | 89 个 / 96 文件 15,673 行 | 79 个 / 69 文件 36,195 行 | 88.8% |
| 依赖注入（`viewModelOf(`） | 74 处 | 0 处 | 0% |

读法：**仓储层落地率 88.8%，其上的 VM / Contract / Gateway / UseCase 四层全部低于 15%，DAO 与依赖注入是 0。** 这是本地架构的真实形状——「数据能存能取，但业务编排与状态归属全部塌进页面组件」。第 二 节 J-1（`pages/Index.ets` 19,259 行）与 B-2（单页 396 个回调）、第 三 节 S-1（`data/` 164 个文件平铺）是这条结论的三个侧面。

### 4.5 本表不含什么

- **不含逐页 UI 对照**。页面级差异在 `docs/parity/pages/` 下 22 份 `property-diff-*.md` 里；本表只在需要举例时引用它们的结论（如 J-2 引 `docs/BUGS.md` 的 B-01…B-05），不重复其数据。
- **不含「该怎么改」**。本表只记录现状与差异，改造方案与优先级不在对照表职责内。
- **不含用户感知不到的实现细节**（内部变量命名、注释风格、单行表达式写法）。
- **上游 `core/` 目录只有 5 个文件 1,207 行**，故本表不按目录名把「core 包」当成一个大层来对照；「对标对象是基础包 core」指的是构建产物（`app/build.gradle.kts` 在基线只有 `create("app")` 一个 flavor），不是这个目录。

## 五、来源材料

### 5.1 本表实测所依据的文件

上游（路径相对 `app/src/main/java/io/legado/app`）：

| 文件 | 用途 |
| --- | --- |
| `ui/main/MainActivity.kt`（1,247 行） | A-1 / A-4 / A-5 / E-1：`NavDisplay(`、`sceneStrategies`、`hasAdaptivePair`、`sharedTransitionScope` |
| `ui/main/MainDestination.kt` / `MainNavigator.kt` / `MainNavGraph.kt` | A-2 / A-3：destination 定义、回栈操作、`entry<` 73 处 |
| `ui/main/bookshelf/BookshelfViewModel.kt` / `BookshelfScreen.kt` | B-1 / B-3 / F-2：15 个 `MutableStateFlow`、`collectAsStateWithLifecycle` |
| `ui/config/readConfig/ReadConfigContract.kt` / `ReadConfigScreen.kt` / `ReadConfigViewModel.kt` | B-2 / B-4 / C-3：UiState / Intent / 三参数签名 / `onIntent` |
| `ui/theme/LegadoTheme.kt` | D-1 / D-2 / G-2：`LocalLegadoColorScheme`、`LocalLegadoTypography`、`LegadoTypography` |
| `core/ui/morph/BookMorphState.kt`、`core/ui/player/` | E-2：形变状态的两个 `mutableStateOf` |
| `ui/main/ModalOverlaySceneStrategy.kt` | E-3：`NAV_SLIDE_DURATION_MILLIS = 480` |
| `data/AppDatabase.kt` / `data/dao/BookDao.kt` / `data/entities/` | L-1 / L-2 / K-1 |
| `data/repository/`（96 文件） | M-1 / M-2 |
| `domain/gateway/` / `domain/usecase/` / `domain/model/` | N-1 / N-2 / N-3 |
| `constant/EventBus.kt` / `constant/AppLog.kt` | O-1 / R-1 |
| `help/CrashHandler.kt` / `help/AppFreezeMonitor.kt` / `help/DispatchersMonitor.kt` | R-2 / R-3 |
| `service/`（13 文件）/ `receiver/` / `web/` | O-3 |
| `help/coroutine/Coroutine.kt` / `domain/usecase/ImportBookshelfUseCase.kt` | P-1 / P-2 |
| `data/repository/ai/AiHttpClient.kt` | Q-1 |
| `app/src/main/res/values/strings.xml` | H-1 |
| `feature/explore/ExploreMainRoute.kt` | H-2 |

本地（路径相对 `legado-with-md3-harmonyos/entry/src/main/ets`）：

| 文件 | 用途 |
| --- | --- |
| `pages/Index.ets`（19,259 行） | A-1 / A-3 / A-4 / A-5 / A-6 / J-1 / J-2 |
| `model/Book.ets` | A-2：`AppRoute` 30 个成员 |
| `data/MainPaneLayout.ets` / `data/MainNavigationSettings.ets` | A-4：`paneLayout(`、hinge 注释、五路由常量 |
| `viewmodel/BackupConfigViewModel.ets` | B-1：唯一的 ViewModel |
| `pages/ReaderSettingsPage.ets` | B-2 / C-3 / J-2：206 个 `@Prop`、396 个 `on*Change`、`asSheet` |
| `data/ThemePalette.ets` / `components/typography/TypographyTokens.ets` | D-1 / D-2 / D-3 |
| `components/BookCover.ets` / `pages/ReadAloudPlayerPage.ets` | E-1 / E-2 |
| `pages/BookshelfPage.ets` | F-1 / F-2 / O-2（`@StorageLink`） |
| `components/booksource/SourceCheckSheet.ets` / `components/FlowingTextGlass.ets` | G-2：`@Link` 3 处、`@Consume` 唯一真实使用 |
| `lib/AppLog.ets` / `lib/CrashHandler.ets` | R-1 / R-2 |
| `data/RdbSchema.ets` / `data/RdbStore.ets` / `data/BookRepository.ets` | K-1 / K-2 / L-1 / L-2 |
| `ai/AiTextGateway.ets` / `ai/AiTextFactoryUseCase.ets` | N-1 / N-2 / N-4 |
| `bookSource/BookSourceCheckCoordinator.ets` / `data/TocRefreshQueue.ets` | P-2 |
| `ai/AiHttpClient.ets` / `lib/WebDav.ets` / `lib/DirectLinkUpload.ets` | Q-1 / Q-3 |
| `data/ExportBackgroundTask.ets` / `readaloud/ReadAloudBackgroundTask.ets` | O-3 |
| `reader/ReaderTextLayoutEngine.ets` | S-2 |

### 5.2 本表未采用的既有文档（及原因）

| 文档 | 原因 |
| --- | --- |
| `docs/ARCHITECTURE.md`（247 行） | 结论方向一致，但**规模数字大面积过时**（如 `pages/Index.ets` 记为 10,189 行，实测 19,259）。本表数字全部本轮重取，不转引该文件 |
| `docs/COMPOSE-ARKUI-MAP.md`（174 行） | 语言层语义对照（布局等价 / 状态不等价 / 五处假等价），粒度比「层」更细。本表 B-5（V1/V2 代际）与 F-1（虚拟化原语）与之结论一致，数字补为本轮实测 |
| `docs/parity/COMPONENT-CATALOG-UI.md` / `COMPONENT-CATALOG-DATA.md` | 组件与后端**逐文件等价物清单**，回答「哪个文件对哪个文件」；本表回答「哪一层对哪一层」，两者互补不重叠 |
| `docs/parity/pages/` 下 22 份 `property-diff-*.md` | 逐页 UI 对照，本表只在举例时引用结论 |
| `docs/BUGS.md` | 缺陷台账；本表 B-5 / J-2 引用了其中 B-01…B-05 与 5.3 节的结论，不重复其数据 |

### 5.3 复跑命令

本表所有计数都可重跑。典型三条：

```bash
# 规模总量
find entry/src/main/ets -name '*.ets' | wc -l
find entry/src/main/ets -name '*.ets' -exec cat {} + | wc -l

# 分层构件计数（按出现次数，不是按文件数）
grep -rho '@State' entry/src/main/ets --include='*.ets' | wc -l
grep -rho 'class [A-Za-z]*Repository' entry/src/main/ets --include='*.ets' | wc -l

# 本地没有某层的证明（命中数必须是 0 才算「没有」）
grep -rho 'class [A-Za-z]*Dao' entry/src/main/ets --include='*.ets' | wc -l
```

### 5.4 交付前的三道体检

- `python scripts/md-check.py docs/parity/pages/property-diff-architecture.md` —— BOM / 换行 / 围栏闭合 / 标题前空行 / 孤立符号（`@` 作分隔符时会有提示，不是 FAIL）。
- `python scripts/parity-pipes.py --file docs/parity/pages/property-diff-architecture.md` —— 表格列数（该脚本只认 `--file` / `--repo`，不接受位置参数）。
- `python scripts/catalog-check.py --all` —— 五节顺序、六列表、四节合计行 = 二节 + 三节行数。

三条全过才算交付。
