# Bug 表

> 核查对象：`entry/src/main/ets/pages/ReaderSettingsPage.ets` 的参数缺口与四个挂载点传参一致性（一至七节）、`entry/src/main/ets/pages/ReaderPage.ets` 的纵向滚动章末回弹（第八节）、`entry/src/main/ets/pages/BookshelfPage.ets` 的方向判定与列数（第九节）、同一文件的布局面板交互（第十节）、同一文件下拉刷新后的标题消失（第十一节）。
> 核查时间：2026-11-27。基线：`entry/src/main/ets/pages/Index.ets` 17,758 行、`ReaderSettingsPage.ets` 5,371 行（工作区有并发改动未提交，行号以当日工作区为准）。
> 一句话结论：**上一轮报的「缺 17 个参数」不成立**，那 17 个键只在「内嵌 Tiny 形态」渲染，三处应用级入口不渲染它们，缺传无害。真正的问题不是缺键，是四个挂载点各自手写 300+ 行传参、没有单一事实源，已经漂移出 19 个不一致键。

> 本文分五部分：第一至七节是阅读设置的参数缺口（B-01 ~ B-05）；第八节是滚动阅读的章末回弹（B-06 ~ B-08，2026-11-29 先后补了 8.4b 与 8.4c，真因在 8.4c）；第九节是书架滑动时列数变七（B-09 ~ B-11）；第十节是同一文件的选择模式七列与布局面板点不动（B-12 ~ B-15）；第十节之后是同一文件下拉刷新后标题消失（B-17 ~ B-19）。后四节均 2026-11-27 追加。

## 最高约束：先查上游，再决定怎么修

**本表所有缺陷的修法都受这一条约束，它的优先级高于本表其余各节的方案。** 与 `AGENTS.md:9`「还原上游」、`docs/PROJECT.md`（对标上游基础包 core）是同一条线；本表某节给的方案若与本条冲突，以本条为准。

1. **每条缺陷在动代码之前，必须先在 `legado-with-MD3` 里找到它对应的实现**，并给出 `文件:行号`。上游确实没有这段行为的，也要写明「上游没有」，附检索命令与 0 命中结果——空手不许开工。
2. **默认修法是「把本地改成上游那样」。** 差在行号、差在条件、差在默认值、差在钳制，一律照上游抄：上游多一步就补一步，上游少一步就删一步。**「本地现在就是这么写的」不是理由。**
3. **只有能证明差异来自「本地特性」时，才允许写本地版**，而且必须同时交出三样东西：
   - **哪一处是本地特性**：平台无此 API（要指到 SDK 声明文件的 `文件:行号`，口径见 `docs/CODE-CONVENTIONS.md` 第十一节的「三证据」）、ArkTS/ArkUI 与 Compose 机制不同（V1 状态、没有 `CompositionLocal`、没有 `em` 等）、或本地没有对应的架构层（如无 ViewModel/UseCase 层）。
   - **上游的写法在这里为什么不能用**：不是「不方便」，是「跑不起来」或「语义不等价」，要说到具体机制。
   - **替代方案为什么等价**：要么行为等价（同输入同输出），要么把差异点显式写出来，并说明它为什么不影响这一条缺陷的验收。
4. **以下理由一律不成立**：改起来方便、改动面小、怕影响别的页面、上游写法太绕、先这样以后再说。这些是工作量与取舍，不是偏离上游的依据。
5. **自查判据**：一个修法若说不出「上游此处写的是 X（`文件:行号`）、本地写的是 Y（`文件:行号`）」，或者对不上「上游 X 在 ArkUI 没有对应，原因是 Z（含 SDK/API 证据）」，那就还没核实完——不许开工，也不许把方案写成已完成。

## 〇、判据

1. **只有「该形态会渲染该 prop、但没传、导致显示或行为和该形态预期不符」才算缺陷。** 某形态根本不渲染的键，传不传都不构成缺陷。
2. **漏传不会崩，只会静默取默认值。** 全仓 260 个 `struct` 中「`@Prop` 无默认值 + 部分挂载点未传」实测 **0 条**（脚本 `tmp/_realbug.py`），所以本项目里不存在「漏传 → undefined」这一类缺陷，只有「漏传 → 显示写死的默认值」。
3. 本文所有数字都给了可复跑命令（见第六节）。凡是「不可达」的判定，都注明了是**代码结构判定**，没有上机验证。

## 一、结论

1. 原「缺 17 个」：**0 条成立**。17 个键逐一核到使用行，全部落在 Tiny 形态的 `MenuSettingsTabPage` 与 `detailSheet` 文案里；三处应用级入口的标题清单里没有「翻页动画」「底栏按钮配置」这两类项，所以那些使用点不可达。
2. 真实缺陷 **5 条**，全部是结构与维护性：无单一事实源导致的传参漂移（B-01）、`asSheet` 分支零调用者（B-02）、应用级多传 10 个不渲染的键并因此每次打开都做一次无用 `map`（B-03）、同形入口传参不一致埋下未来错误（B-04）、三分支各挂 5 个子浮层而应用级有 3 个不可达（B-05）。**没有一条是用户现在能看见的功能错误。**
3. 这类缺陷之所以难发现：它不报错、不崩溃、不空白，只表现为「某些设置项显示写死的默认值」，而默认值本身也是合法值。所以必须靠静态比对，不能靠点界面。

## 二、原「缺 17 个」逐条判定

四个挂载点（行号为 `Index.ets` 中的 `ReaderSettingsPage({` 首行）：

- **15721** `profileSubpage === ProfileRoute.APP_READ_SETTINGS` —— 应用级（`:16010` 传 `asSheet: false`）
- **16250** profileSubpage 链 `else` 兜底 —— 应用级（`:16529` 传 `asSheet: false`）
- **16568** 外层 `else` 内再一层 `else` 兜底 —— 应用级（`:16841` 传 `asSheet: false`）
- **17000** `@Builder private readerSettingsSlot()`（阅读页内嵌）—— 内嵌形态（`:17289` 传 `embedded: true`）

| 键 | 组 | 组件内使用行 | 所属形态 | 三处应用级是否渲染 | 缺传后果 | 判定 |
| --- | --- | --- | --- | --- | --- | --- |
| `bottomIconStyle` | 底栏 6 | `:1313` | `MenuSettingsTabPage`（Tiny 页签） | 否 | 无 | 形态分工，不成立 |
| `bottomItemsPerRow` | 底栏 6 | `:1318` | 同上 | 否 | 无 | 形态分工，不成立 |
| `bottomRowCount` | 底栏 6 | `:1320` | 同上 | 否 | 无 | 形态分工，不成立 |
| `bottomActions` | 底栏 6 | `:566`（aboutToAppear）、`:1496` | 同上 + 生命周期 | 否（但 `:566` 无条件执行） | 用默认值做一次 `map`，无可见影响 | 形态分工，不成立 |
| `topActions` | 底栏 6 | `:1501` | `MenuSettingsTabPage` | 否 | 无 | 形态分工，不成立 |
| `openBottomActionConfigOnAppear` | 底栏 6 | `:563`（`aboutToAppear` 内 `if`） | 生命周期 | 否（默认 `false`，不触发） | 无 | 形态分工，不成立 |
| `onBottomIconStyleChange` | 回调 5 | `MenuSettingsTabPage` 内 | `MenuSettingsTabPage` | 否 | 无 | 形态分工，不成立 |
| `onBottomItemsPerRowChange` | 回调 5 | 同上 | 同上 | 否 | 无 | 形态分工，不成立 |
| `onBottomRowCountChange` | 回调 5 | 同上 | 同上 | 否 | 无 | 形态分工，不成立 |
| `onBottomActionsChange` | 回调 5 | 同上 | 同上 | 否 | 无 | 形态分工，不成立 |
| `onTopActionsChange` | 回调 5 | 同上 | 同上 | 否 | 无 | 形态分工，不成立 |
| `pageAnimationIndex` | 动效 6 | `:3066`、`:3172`（`detailSheet` 文案） | `detailSheet` | 否（应用级无「翻页动画」项，`openDetailSheet('翻页动画', …)` 只在 Tiny 排版页 `:1076`） | 无 | 形态分工，不成立 |
| `pageAnimationEInkIndex` | 动效 6 | `detailSheet` 同上区间 | `detailSheet` | 否 | 无 | 形态分工，不成立 |
| `animationSpeedIndex` | 动效 6 | `:3070`、`:3182` | `detailSheet` | 否 | 无 | 形态分工，不成立 |
| `onPageAnimationChange` | 动效 6 | `detailSheet` | `detailSheet` | 否 | 无 | 形态分工，不成立 |
| `onPageAnimationEInkChange` | 动效 6 | `detailSheet` | `detailSheet` | 否 | 无 | 形态分工，不成立 |
| `onAnimationSpeedChange` | 动效 6 | `:612` 定义默认空函数；`detailSheet` 调用 | `detailSheet` | 否 | 无 | 形态分工，不成立 |

配套证据（决定「应用级确实不渲染」的两条）：

- 应用级三组内容是没有翻页动效项的：`appReadScreenSettings` `:2036`–`:2153` / `appReadPageControl` `:2154`–`:2215` / `appReadOtherSettings` `:2216`–`:2324`，标题清单里只有「翻页控制」（滑动条样式、双页、进度条行为、鼠标滚轮、音量键、长按、阈值），没有「翻页动画」「电子书翻页动画」；`appReadConfigContent` `:2325`–`:2351` 只顺序调用这三个，没有第四组。
- 应用级能打开的 `detailSheet` 只有三个标题：`护眼模式`、`点击区域设置`、`自定义翻页按键`（`appReadScreenSettings` `:2122`、`appReadOtherSettings` `:2297`、`:2307`）。`detailSheet` 的 `switch` 分支只在 `'翻页动画'` / `'电子书翻页动画'` 两个标题上读动效三键，所以应用级到不了那两个分支。

## 三、四处挂载点实测

| 行号 | 入口 | 形态 | 传参键数 | 相对并集 324 的缺口 | 缺的是什么 | 结论 |
| --- | --- | --- | --- | --- | --- | --- |
| 15721 | `APP_READ_SETTINGS` | 应用级 | 322 | 2 | `embedded`（未传默认 false）、`openBottomActionConfigOnAppear` | 正确；但多传了 10 个应用级不渲染的底栏键（见 B-03） |
| 16250 | profileSubpage 链 `else` | 应用级 | 312 | 12 | `embedded` + 底栏 6 + 回调 5 | 正确（底栏键应用级不渲染） |
| 16568 | 内层 `else` 兜底 | 应用级 | 306 | 18 | 上列 12 + 动效 6 | 当前正确，但见 B-04 |
| 17000 | `readerSettingsSlot()` | 内嵌 | 322 | 2 | `asSheet`（未传默认 false）、`onBack` | 正确（内嵌面板没有返回按钮，故不传 `onBack`） |

键按传参处数的分布（324 个键）：**304 个四处都传 / 8 个传三处 / 10 个传两处 / 2 个只传一处**。

18 个不一致键的全清单：

- 只传 1 处（2 个）：`embedded`、`openBottomActionConfigOnAppear` —— 都只在 17000（内嵌形态），**正确**。
- 传 2 处（10 个）：`bottomIconStyle`、`bottomItemsPerRow`、`bottomRowCount`、`bottomActions`、`topActions`、`onBottomIconStyleChange`、`onBottomItemsPerRowChange`、`onBottomRowCountChange`、`onBottomActionsChange`、`onTopActionsChange` —— 都在 15721 与 17000，**15721 这一侧是多余的**。
- 传 3 处（8 个）：`asSheet`（15721/16250/16568，三处都显式写 `false`，与默认值相同，等于没写）、动效 6 个（15721/16250/17000，**16568 没传**）、`onBack`（15721/16250/16568，**17000 没传** —— 内嵌面板没有返回按钮，这是正确的形态分工）。

## 四、缺陷表

等级定义：**高**＝用户可见的功能错误或崩溃；**中**＝潜在错误，或下一次同类改动必然踩的维护风险；**低**＝代码卫生与阅读成本。

| 编号 | 等级 | 类别 | 位置 | 现象 | 影响 | 根因 |
| --- | --- | --- | --- | --- | --- | --- |
| B-01 | 中 | 一致性 | `Index.ets` 四处挂载（15721 / 16250 / 16568 / 17000） | 同一组件四种形态，传参分别手写 322 / 312 / 306 / 322 行，并集 324，只有 304 个键四处一致 | 每新增一个 `@Prop` 都要人工补 4 处；本轮已实测漂移出 18 个不一致键。漂移一次不报错，只在某个入口显示默认值 | 没有参数对象、没有单一构造点；四个调用点是复制粘贴演化的 |
| B-02 | 中 | 死分支 | `ReaderSettingsPage.ets:4696`–`:4735` | `else if (this.asSheet)` 形态全仓 **0 个调用者**（`grep -rn 'asSheet: true' entry/src/main/ets/` 空），但分支本体 40 行、5 个子浮层挂载、`asSheet` 在 100+ 处条件渲染里仍被引用 | 读代码的人会以为存在第三种形态；新增改动要同时照顾一个永远不渲染的分支 | 形态从「底部弹层」改成「页内内嵌」时只改了调用点，没删分支 |
| B-03 | 低 | 冗余传参 | `Index.ets:15721`（166 个键里 10 个是底栏组） | 应用级入口传了 10 个只在 Tiny 页签渲染的底栏键，`aboutToAppear`（`ReaderSettingsPage.ets:566`）因此每次都执行 `draftBottomActions = this.bottomActions.map(...)` 做一次无用的数组重建 | 每次打开「阅读界面」多做一次 20 项量级的 `map` + 对象拷贝；无用户可见影响 | 从内嵌形态的调用点复制而来，只删了 `openBottomActionConfigOnAppear` 一个 |
| B-04 | 低 | 潜在错误 | `Index.ets:16568` vs `:16250` | 两个入口都是应用级 `else` 兜底、渲染同一个页面，传参却差 6 个动效键（312 vs 306） | 当前不可达（应用级无翻页动效项）。一旦应用级新增「翻页动画」项，走 16133 会显示默认「覆盖 / 适中」、回调是空函数、退出重进回默认 | 同 B-01：三份同形传参各自演化 |
| B-05 | 低 | 冗余挂载 | `ReaderSettingsPage.ets:4741`–`:4761`（应用级分支） | 三个形态各挂 5 个子浮层；应用级只有 `detailSheet`（3 个标题）与 `colorPickerSheet` 可达，`bottomActionConfigurationSheet` / `topActionConfigurationSheet` / `ReaderHighlightRuleSheet` 三个不可达 | 应用级页面多三个永不显示的浮层树；无功能影响 | 三分支复制粘贴了同一段子浮层挂载 |

## 五、解决方案

### 5.1 P1：先装护栏（已落地 2026-11-29，不改组件结构）

脚本已建成：`scripts/settings-mount-check.py`（`python scripts/settings-mount-check.py --struct ReaderSettingsPage`）。它自己先后暴露出五处解析缺陷并已全部修好：①`call_sites` 的深度计数在块首 `{` 被外层剥掉后遇 `)` 会变负且永不归零（改为括号字符自增后立即 `continue`）；②键正则前导只吃一个空白字符，块内是换行 + 缩进（补 `\s*`）；③`prop_defaults` 只认 `@Prop` 装饰器，漏掉 `onBack: () => void = () => {};` 这类无装饰器回调成员（补裸成员解析 + 跨行语句合并）；④**带装饰器的成员一个都收不到** —— 键正则前缀写死 `@Prop\b`，而裸成员兜底又把 `@` 开头的行整行跳过，于是 `@BuilderParam` / `@Link` / `@ObjectLink` / `@State` 声明的成员既不在成员表也不在默认值表，所有传 `navigationIcon:` / `actions:` / `content:` 的挂载点都被判成「传了不存在的键」（补 `DECOR_PREFIX_RE` 剥装饰器前缀再取名字，`@Watch('onX')` 里的 `onX` 不会被误当成员名）；⑤**多行默认值被丢掉** —— `@Prop book: Book = {` 这类跨行写法首行不以 `;` 结尾，原逻辑要求行尾 `;` 才收（改为取到名字即收，默认值抓不到就留空，只影响「传了与默认值相同」的提示，不影响键集）。第四、五处合计消掉 122 个误报的 error。

对每个 `.ets` 里被 **2 处以上**挂载的 `struct`，收集成员名集（`@Prop` / `@StorageProp` / `@BuilderParam` / `@Link` / `@ObjectLink` / `@State` 等一切「`@Decorator` 后跟 `name:`」声明，加无装饰器的回调成员）与每个挂载点的顶层 `key:` 集，报三类：

1. **并集内某处缺**（warning）—— 本轮 18 个不一致键就会被它一次列出；
2. **显式传了与默认值相同的值**（suggestion）—— 本轮 `asSheet: false` ×3；
3. **传了组件没有的键**（error）—— 编译期也会报，但脚本能定位到具体调用点。

验收：对 `ReaderSettingsPage` 跑出 **4 条 warning（MISSING）+ 3 条 suggestion（SAME_DEF）+ 0 error**，warning 条数与第三节四个挂载点的缺口行数一致（2 + 12 + 18 + 2 归并为 4 个挂载点各一条）；故意删掉某处一个键后脚本能报出。**全仓跑 `--quiet` 得 `error=0 warning=737 suggestion=303 skipped=4`、退出码 0**（只有「传了不存在的键」这一档才返回 1），所以它能进 `docs-check.yml` 当闸门 —— 已作为第 4 项接入，`semantic-dup-check.py` 作为第 5 项。

**计数口径**：脚本报的「N 个成员」把 `@Prop`、`@StorageProp`、`@BuilderParam`、`@Link`、`@ObjectLink`、`@State` 与无装饰器的回调成员一起算，所以对 `ReaderSettingsPage` 得 **414**，与本表上文「203 个 `@Prop` 值型」不是同一口径（后者只数 `@Prop`）。修好装饰器与多行默认值这两处后成员数从 340 涨到 414，四个挂载点的传参键数不变（322 / 312 / 306 / 322），说明涨的全是「本来就有、之前没被识别」的成员。

### 5.2 P2：按形态拆组件（推荐的结构解，1–2 批）

把三种形态拆成两个组件 + 一个共享浮层文件，`asSheet` 分支直接删除：

| 新文件 | 承担 | 预估 `@Prop` |
| --- | --- | --- |
| `components/reader/ReaderSettingsSharedSheets.ets` | 5 个子浮层的 `@Component` 化（现在是 `@Builder`，改成带 `@BuilderParam` 的组件） | 各 3–6 |
| `components/reader/ReaderSettingsAppPage.ets` | 应用级三组（`appReadScreenSettings` / `appReadPageControl` / `appReadOtherSettings`） | 约 40 |
| `components/reader/ReaderSettingsEmbeddedPanel.ets` | 内嵌 Tiny 形态（`settingsContent(false)` 及其页签） | 约 60 |

收益：每个挂载点传的键数从 300+ 降到 40/60 量级；形态不相干的键在编译期就不存在（想传也传不进去），B-01/B-03/B-04/B-05 一并消失；B-02 靠删 `asSheet` 分支解决。

代价：5,371 行拆三份文件；两个形态共享的 `@Builder`（`TitleChoiceRow`、`MenuStepperRow`、`ThemeGridCard` 等）要一起搬进共享文件。

验收：四个挂载点传参各 ≤ 62 键；`scripts/settings-mount-check.py` 对这两个组件报 0 warning；上机四条路径各走一遍 —— 「设置→阅读界面」「阅读页菜单→排版」「阅读页菜单→翻页动画 sheet 能弹出」「阅读页菜单→底栏按钮配置能弹出」。

回调归一后，这里的 ≤62 只算值型键（见 5.3.3）。

### 5.3 P3：对象化要分两半 —— 意图值得做，值对象化不值得

结论先行：**把 167 个回调折成一个 `onIntent` 通道，是朝上游对齐且没有 ArkUI 限制的；把 203 个值收进一个大 class，只对齐形状，代价是深拷贝、刷新粒度和一次状态归属迁移。** 两件事常被合称「参数对象化」，但收益方向相反，必须分开判断。

#### 5.3.1 上游的实际形状（实测）

| 维度 | 上游 | 本地 |
| --- | --- | --- |
| 值 | `ReadConfigUiState` **47 个字段**（`legado-with-MD3/app/src/main/java/io/legado/app/ui/config/readConfig/ReadConfigContract.kt:7-56`） | `ReaderSettingsPage.ets` **203 个 `@Prop` 值型** |
| 回调 | **1 个** `onIntent: (ReadConfigIntent) -> Unit` | **167 个** `onXxxChange`（`:612` 起，其中 166 个函数型） |
| 意图 | `ReadConfigIntent` **50 个变体**（`ReadConfigContract.kt:63-113`） | 无，一个字段一个回调 |
| 顶层签名 | `ReadConfigScreen(state, onIntent, onBackClick)` 三个参数（`ReadConfigScreen.kt:28-32`） | 370 个字段，Index 侧每处挂载手写 306–323 行 |
| 状态归属 | `ReadConfigViewModel.kt:23/:29` `MutableStateFlow` + `asStateFlow()`，Screen 纯读 | 事实源在 `Index.ets` 的 `@State`，往下发副本 |

上游 Screen 内 `settings.` 读 45 次、`onIntent(` 调 52 次，是纯 1:1 映射，没有第三种形状。

#### 5.3.2 值对象化：不建议现在做（并修正旧文的事实错误）

**旧文写「`@Prop` 对 `class` 只做一层浅拷贝」，这句是错的。** ArkUI V1 的 `@Prop` 支持 Object 时是**深拷贝**、单向同步。真正的问题不是浅拷贝，是另外两条：

1. **深拷贝开销**：父组件每次刷新都把整个对象重拷一遍。47 个字段或许能忍，370 个字段的要命。
2. **嵌套字段变更不刷新**：V1 的 `@Prop` 只观察它拿到的整体值和第一层；对象内部字段被改，子组件收不到。要观察嵌套得 `@Observed` + `@ObjectLink`，而 `@ObjectLink` 要求父持有 `@Observed` 实例、且不能对 `@ObjectLink` 变量赋值 —— 走到这一步实际已经是**迁状态归属**，不是「参数对象化」。

现在的 203 个细粒度 `@Prop` 缺点是多，优点是**改一个只刷一行**；换成一个大对象会把它换成「改一个刷全页」。上游 Compose 敢这么写，是因为有稳定性推断与 `derivedStateOf` 做细粒度跳过，ArkUI V1 没有对应物。

#### 5.3.3 意图对象化：值得做，并入 5.2

`@Prop onIntent: (intent: ReadSettingsIntent) => void` —— 传的是函数引用，V1 不深拷贝它；intent 实例每次新建，不参与 prop 刷新。**不撞任何 V1/V2 混用限制。** Index 侧补一个分发函数（现在全仓 0 命中），形态如下：

```typescript
// Index.ets 侧：相当于本地版 ViewModel 的意图分发器
private dispatchReadSettingsIntent(intent: ReadSettingsIntent): void {
  switch (intent.kind) {
    case ReadSettingsIntentKind.FONT_SIZE:
      this.readerSettings.fontSize = intent.numberValue;
      break;
    // …每个变体一支，写 @State 与持久化
  }
}
```

167 个回调可以折成 50–60 个 intent 变体（同类布尔开关合并），屏幕内改成 `this.onIntent(ReadSettingsIntent.fontSize(v))`。收益是 B-01 漂移里「回调那半边」直接消失，挂载点的传参行数掉一大截。

顺序上不单独成批，跟着 5.2 的形态拆分一起做 —— 拆分给每个形态一份「它真正需要的值」，意图通道把回调归一，两件事互不干扰。

#### 5.3.4 判定表

| 做法 | 对齐上游 | 代价 | 建议 |
| --- | --- | --- | --- |
| 意图对象化 + Index 侧分发函数 | 与 `onIntent` 一致 | 低 | **做，并入 5.2** |
| 按形态拆（应用页 / 内嵌面板 / 共享浮层） | 消掉「一组件三形态」这个本地结构 | 中 | **做，5.2 主体** |
| 值对象化（一个大 state class） | 只对齐形状 | 高（深拷贝、嵌套不刷新、要么整对象替换） | 不做，除非同时迁 V2 域 Store |
| 让组件自己读 Store（V2 `@ObservedV2` + `@Trace`） | 完全对齐（上游就是读 VM 的 state） | 最高，与 `Index.ets` 412 个 V1 `@State` 冲突 | 另立任务 |

以上判断基于 ArkUI V1 公开语义与两边源码的静态形状，**未上机验刷新粒度**。要确认「大对象会不会全页重建」，得实测一次。

### 5.4 不建议的做法

- **把四处都补齐到 324 键。** 这只把「不一致」变成「一致地传一堆用不到的键」，B-03 会从 10 个变 19 个。
- **只删 `asSheet` 分支。** 它确实是死代码，但删完 B-01/B-03/B-04/B-05 一个不少。

## 六、复核命令

```bash
# 1) 四个挂载点与形态标记
grep -n 'ReaderSettingsPage({' entry/src/main/ets/pages/Index.ets
grep -n 'asSheet:\|embedded:\|openBottomActionConfigOnAppear' entry/src/main/ets/pages/Index.ets

# 2) 三分支结构（4660 embedded / 4696 asSheet / 4736 应用级）
sed -n '4655,4750p' entry/src/main/ets/pages/ReaderSettingsPage.ets

# 3) asSheet 形态零调用者
grep -rn 'asSheet: true' entry/src/main/ets/ ; echo "exit=$?"

# 4) 17 个键的使用行
grep -n 'bottomIconStyle\|bottomItemsPerRow\|bottomRowCount\|bottomActions\|topActions\|openBottomActionConfigOnAppear\|pageAnimationIndex\|pageAnimationEInkIndex\|animationSpeedIndex\|onPageAnimation\|onAnimationSpeedChange\|onBottomIconStyleChange\|onBottomItemsPerRowChange\|onBottomRowCountChange\|onBottomActionsChange\|onTopActionsChange' entry/src/main/ets/pages/ReaderSettingsPage.ets

# 5) 应用级三组的标题（用来证「无翻页动效项」）
sed -n '2036,2351p' entry/src/main/ets/pages/ReaderSettingsPage.ets

# 6) 子浮层触发点（证应用级 3 个不可达）
grep -n 'bottomActionConfigVisible = true\|topActionConfigVisible = true\|floatingIconConfigVisible = true\|highlightRuleSheetVisible = true\|colorSheetVisible = true' entry/src/main/ets/pages/ReaderSettingsPage.ets
```

## 七、关联与未做

- `docs/ARCHITECTURE.md` 七.5 节曾写「四处挂载键集差异：缺 2 / 12 / 18 / 1」，方向对但结论错 —— 那些缺口是形态分工，不是缺陷。本文推翻该判定，ARCHITECTURE 已在同提交内补一句更正。第四处实测是 **缺 2**（`asSheet` + `onBack`），不是缺 1。
- **没上机。** 「应用级不渲染这些键」是从 `appReadConfigContent` 的调用图与标题清单判定的；「三个子浮层不可达」是从触发点所在 builder 判定的。两者都未在设备上点验。
- **没量真实开销。** B-03 的「一次无用 `map`」是代码判定，没测耗时。
- 全仓范围：260 个 `struct`、198 个被挂载、56 个被 2 处以上挂载（`tmp/_multi_cnt.py`）。`ReaderSettingsPage` 是唯一「同一组件承担三种形态」的组件，所以只有它存在这类形态化缺口。

## 八、滚动阅读的章末回弹（B-06 ~ B-08）

### 8.1 现象与排除项

用户描述：向上滑的时候总是会有回弹，可能滑到某个区间一松手就立马回滚弹回去，导致没法顺畅往下滑。手指上移 = 内容上移 = 往下一章读，对应 `ReaderScrollCrossing.NEXT` 方向。

先排除三个常见误判：

| 排除项 | 依据 |
| --- | --- |
| 不是 ArkUI 的 overscroll / `EdgeEffect` | 滚动阅读走 Canvas 自绘：`private usesCanvasScroll(): boolean { return this.effectivePageAnim() === 3; }`（`entry/src/main/ets/pages/ReaderPage.ets:9231`）；`entry/src/main/ets/reader/` 下 11 个文件 `EdgeEffect` 命中 **0** |
| 不是减速曲线抄错 | `ReaderScrollDecay`（`entry/src/main/ets/reader/ReaderCanvasSurface.ets:461` 起）照抄 OverScroller spline：`DECELERATION_RATE = Math.log(0.78)/Math.log(0.9)`、`SCROLL_FRICTION = 0.015`、`NB_SAMPLES = 100` |
| 不是策略函数抄错 | `ReaderScrollPolicy.apply`（`entry/src/main/ets/reader/ReaderCanvasSurface.ets:407-443`）与上游 `ReaderScrollState.kt:93-124` 三条分支逐行一致，极性相同 |

### 8.2 逐帧链路

| 环节 | 本地位置 | 行为 |
| --- | --- | --- |
| 手势 | `ReaderPage.ets:12208` | `PanGesture({ direction: this.usesCanvasScroll() ? PanDirection.Vertical : PanDirection.None })` |
| 拖动起点 | `:12209-12214` | 清 `scrollDragLastY = 0`、`scrollDragBoundaryTurned = false`、`cancelTurnAnimator()` |
| 拖动逐帧 | `:12215-12240` | `deltaVp = event.offsetY - this.scrollDragLastY` 后调 `applyReaderScrollDelta(vp2px(deltaVp))`，仅当返回 true 才 `onTurnChapterBoundary` |
| 落点 | `:12241-12246` | `updateProgress()` 后 `startReaderScrollFling(event.velocityY ?? 0)` |
| 归约 | `:4755` 起 | 取当前页 extent、视口、有无上下页，调 `ReaderScrollPolicy.apply(...)` |
| 无 crossing 兜底 | `:4870-4874` | `scrollOffset = px2vp(result.offsetPx)`、`paintReaderCanvas()`、`return false`（不换章） |
| 松手减速 | `:5034` 起 | 每帧 `applyReaderScrollDelta(step)`（`:5072`）；`hitBoundary` 只在 `:5073` 发一次换章 |

### 8.3 根因一：视口用了整窗高，不是正文区高（B-06，已修）

上游（`legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:1899-1900`）：

```kotlin
private fun ReaderPage.scrollViewportExtentPx(): Float =
    (contentBottomPx - contentTopPx).coerceAtLeast(1f)
```

修复前（`ReaderPage.ets:4761`）：

```typescript
const viewportExtentPx = context.vp2px(Math.max(1, this.viewportHeight));
```

`this.viewportHeight` 是**整窗高**：`:798` 声明 `@State viewportHeight: number = 0;`，`:12106` 由 `onAreaChange` 的 `newArea.height` 赋值。正文区高是另一笔账（`:6715-6720`）：

```typescript
return Math.max(1, this.viewportHeight - this.paddingSettings.paddingTop -
  this.paddingSettings.paddingBottom - this.readerStatusBarReserve() -
  headerReserve - footerReserve - this.readerCutoutBottomInset());
```

两侧页眉与页脚预留各是 `18 + (分隔线 ? 1 : 0) + 4 + paddingTop + paddingBottom`（`:6650` 附近），状态栏占位取 `appTopInset`（`:6753` 的 `readerStatusBarReserve()`）。未隐藏状态栏、带页眉页脚的默认设置下，两口径的差额是几十到上百 vp 量级。

差额直接决定钳位落点。`apply` 的两条边界分支都用同一个式子（本地 `ReaderCanvasSurface.ets:426` 与 `:437`，上游同）：`offsetPx = minOf(0f, viewportExtentPx - currentExtentPx)`。

- 上游：`viewport` 是正文区高，章末满页 `extent` 是正文区高加 20vp（末页 padding），差值 **−20**，钳到 −20，页底对齐屏幕底。
- 本地：`viewport` 是正文区高加装饰区，同一个 `extent`，差值**正数**，`min(0, 正) = 0`，钳到 **0 即页顶**。

所以本地只要走进「没有下一页」的钳位分支，位移就被抹回本页顶部。`startReaderScrollFling` 每帧重算同一个值（`:5072`），松手后的减速也逐帧被抹回 0，视觉上就是「一松手立刻弹回去」。

**已修（2026-11-29）**：`applyReaderScrollDelta`（`:4745`）里把取 layout 的那行提到取视口之前，视口改与页 extent 同源（`:4759`）：

```typescript
const request = this.buildReaderCanvasRequest(new ReaderTransitionTransforms());
const viewportExtentPx = Math.max(1, request.layout.bodyHeightPx);
```

`layout.bodyHeightPx` 由 `:10175` 赋值，算式就是上面那段去掉装饰区之后的正文区高，与上游 `scrollViewportExtentPx()` 同源。改后走进钳位分支时差值为负，落点是页底对齐屏幕底。

### 8.4 根因二：换章请求在边界路径上不发，兜底分支不可达（B-07，已修）

修复前算「有没有下一页」只按页表（`ReaderPage.ets:4781-4782`）：

```typescript
const hasPreviousPage = this.currentPageIndex > 0;
const hasNextPage = this.currentPageIndex + 1 < pages.length;
```

上游按业务语义（`legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderPageNavigator.kt:121-122`）：

```kotlin
fun canTurnNext(window: ReaderPageWindow, hasNextChapter: Boolean): Boolean =
    window.next != null || hasNextChapter
```

上游那份注释（`ReaderPageNavigator.kt:111-119`）直接点名了这个坑：旧实现是「hasNextChapter 或本章还有下一页」；Canvas 早期版本只看窗口 next 是否为 null（排版就绪），**邻章排版滞后时会把可翻的边界误判成书末，点按与拖拽只弹「没有下一页」且不再触发装载，形成死端。**

本地**已经有正确实现**（`entry/src/main/ets/reader/ReaderPageIdentity.ets:150-153`）：

```typescript
export function canTurnNext(
  pages: LocalReaderPage[], pageIndex: number, hasNextChapter: boolean): boolean {
  return pages[pageIndex + 1] !== undefined || hasNextChapter;
}
```

横向拖动与点击翻页都在用它（`:4880` 的 `canTurnToPrevious()` 与 `:4885` 的 `canTurnToNext()`，调用点 `:2529`、`:2570`、`:4922`）。**只有纵向滚动这一处手写页表判断**，两套语义并存。

后果：邻章页尚未预排进窗口、且页表里没有占位页时（两种情形见 8.5），`hasNextPage = false`，`apply` 只返回 `hitBoundary` 而不给 crossing，落到 `:4870-4874` 兜底 `return false`，调用方（`:12215-12240`、`:5072-5073`）**不发换章请求**，卡在章末。

本该兜住这个场景的分支不可达（`:4796-4812`）：它嵌在 `result.crossing === ReaderScrollCrossing.NEXT`（`:4786`）里面，而 `apply` 只有在 `hasNext` 为真时才给 `crossing = NEXT`（上游 `ReaderScrollState.kt:115-117` 同一条件）。`hasNext` 的实参就是上面的 `hasNextPage`，所以 `!hasNextPage` 恒假，**整块是死代码**：`pendingChapterScrollVp` 在真边界永不写入、换章永不发。`:4776-4778` 那段注释（说 apply 里 `!hasNext` 的「章末不够一屏钳回」分支随之不再触发）正是这个矛盾的自述。

上游等价位置是 `applyScrollResult`（`ReaderCanvasSurface.kt:629-658`）：先按 crossing 换窗，新页为 null 时停边界并等装载 ——

```kotlin
if (newWindow == null) {
    scrollOffset = if (crossing == ReaderScrollCrossing.NEXT && current != null) {
        minOf(0f, current.scrollViewportExtentPx() - current.scrollExtentPx())
    } else { 0f }
    return
}
```

本地 `:4786` 起的 crossing 分支假设 `pages[currentPageIndex + 1]` 一定存在（只有 `hasNextPage` 才进来），**没有「邻页为 null」这一支**。修 B-07 时必须一起补，否则改成业务语义后会拿 `undefined` 当下标。

**已修（2026-11-29）**，三处：

1. `:4775`/`:4776` 改调已有封装，与横向拖动、点击翻页统一：`const hasPreviousPage = this.canTurnToPrevious();` / `const hasNextPage = this.canTurnToNext();`。改后 `grep -n "currentPageIndex + 1 < pages.length\|currentPageIndex > 0" entry/src/main/ets/pages/ReaderPage.ets` 全文件 **0 命中**。
2. 两段记余量加发换章从 crossing 分支移出，成为独立分支，判据「没给 crossing、撞了边界、业务上没有下一页/上一页」（`:4788` NEXT 侧、`:4803` PREVIOUS 侧）：

```typescript
if (result.crossing === ReaderScrollCrossing.NONE && result.hitBoundary && !hasNextPage) { … }
```

注意 `ReaderScrollResult.crossing` 的默认值是 `ReaderScrollCrossing.NONE`（枚举 0）而不是 null，所以判据写 `=== ReaderScrollCrossing.NONE`。

3. 补上「邻页为 null」支（`:4830`，对应上游 `ReaderCanvasSurface.kt:642-652`）：`crossing === NEXT` 且 `window.next === undefined` 时停当前页边界、记 `pendingChapterScrollVp`、置 `chapterBoundaryContinuation`、直接 `return true` 发换章，**不写 `currentPageIndex`**。

### 8.4b 根因四：边界钳位把「画面位置」与「换章余量」混成同一个值（2026-11-29 第二轮）

B-06 / B-07 修完之后，回弹仍然存在（用户 2026-11-29 反馈：「不管是向上还是向下，都会有回弹。但是正常点击侧边翻页不会有回弹。」）。用屏幕叠加读数把 `scrollOffset` 逐帧打出来，定位到的是**修 B-07 时写的钳位公式**，不是 `ReaderScrollPolicy`：

```ts
// 修复前（三处边界分支都是这一句）
const rawOffsetVp = this.scrollOffset + context.px2vp(deltaPx);
const clampedOffsetVp = Math.max(-currentExtentVp, Math.min(0, rawOffsetVp));
this.scrollOffset = clampedOffsetVp;
this.pendingChapterScrollVp = clampedOffsetVp;   // ← 同一个值又被当成换章余量
```

`scrollOffset` 是**画面位置**（负值表示往后读了多少），`pendingChapterScrollVp` 是**越过页边界的余量**，两者量纲相同但语义不同。写成同一个值之后：

1. 拖动时画面被允许滚到页底（例如 `-724vp`，页高 724vp），这是对的；
2. 但 `-724` 同时被记进 `pendingChapterScrollVp`；
3. 换章后 `applyReaderPages` 拿它钳新页落点（`Math.max(-landingExtentVp, Math.min(0, this.pendingChapterScrollVp))`）⇒ 新页从 `724vp` 处开始画，**比正确落点多跳了整整一页高**；
4. 用户看到的就是「松手弹回」。

上游没有这个问题：`ReaderScrollState.kt` 的 `apply` 只返回一个 `offsetPx`，`ReaderCanvasSurface.kt:629-658` 的 `applyScrollResult` 在 `newWindow == null` 时写的是 `minOf(0f, current.scrollViewportExtentPx() - current.scrollExtentPx)`（**停在当前页边界**，页比视口高停页底、页比视口矮停页顶），注释原文「这次越界偏移是相对邻页坐标系的，直接写入会把当前页画到页外」。

**修复**（三处，`entry/src/main/ets/pages/ReaderPage.ets`）：

| 分支 | 修复前 | 修复后 |
| --- | --- | --- |
| NEXT 真边界 | `scrollOffset = pendingChapterScrollVp = max(-extent, min(0, raw))` | `scrollOffset = px2vp(min(0, viewportPx - extentPx))`（停页边界，对齐上游）；`pendingChapterScrollVp = rawOffsetVp + currentExtentVp`（只记越过页底多少） |
| PREVIOUS 真边界 | 同上（正向上限 `previousExtentVp`） | `scrollOffset = 0`（对齐上游 PREVIOUS 的 `0f`）；`pendingChapterScrollVp = min(previousExtentVp, rawOffsetVp)` |
| NEXT 邻页未就绪 | 与 NEXT 真边界同错 | 与 NEXT 真边界同一套 |

**上机验证（2026-11-29，模拟器 Mate 90 Pro / 365x809vp / 密度 3.5，包 `io.legado.harmony`）**：连滑八次（`uinput -T -d 598 2200` + `-m 598 2200 598 700 900` + `-u 598 700`），八张截图字节数各不相同（手势生效、页面在推进）；再取三次「滑完立即截」与「2 秒后截」，`md5sum` **三对全同**（`bc38bba9…` / `e7c2c160…` / `1c2e4fd1…`）⇒ 松手后画面零位移。对照：同三次的「滑前」与「滑后」三对全不同 ⇒ 滑动确实改变了画面，零位移不是手势失效造成的假象。

### 8.4c 根因五：并行手势组让「拖动」之后又触发一次「点击」（2026-11-29 第三轮，真因）

8.4b 修完之后回弹仍在（用户第三次反馈「还是存在回弹」）。这次换成在屏幕上叠加读数（应用侧 `console.info` 在本机 `hilog -x` 里拿不到，只能自绘）逐帧打出 `scrollOffset` / `currentPageIndex` / `currentExtentPx` / `viewportExtentPx` / `hasNextPage`，抓到两条独立线索：

**线索一：累计量 `event.offsetY` 的基准会跳变。**

```
P cur10 ce770  pe2472 vp2549 hn true   c6 p10 o-20
P cur9  ce2472 pe2534 vp2549 hn true   c6 p9  o-690   ← 一帧之内 currentPageIndex 从 10 退到 9
```

一次 `uitest uiInput swipe 598 2200 598 700 300` 全程才 1500px（约 428vp），读数里却出现 `+700vp` 的反向位移。原因是 ArkUI 的 `event.offsetY` 是**相对手势起点**的累计量，本地靠相邻帧差分还原逐帧增量；换章重排会重建手势节点、累计基准随之归零，而 `scrollDragLastY` 还留着旧值 ⇒ 差分算出一帧巨大的反向位移。上游用的是 `positionChange().y`（`ReaderCanvasSurface.kt` 的 `moveDelta.y`），那是逐帧位置差，没有「累计基准」这回事。

修法：在 `PanGesture` 的 `onActionUpdate` 里加基准跳变保护——单帧位移超过半屏即判定基准重建，只更新 `scrollDragLastY` 并丢弃这一帧：

```ts
const rawDeltaVp = event.offsetY - this.scrollDragLastY;
// 基准跳变保护：真实手指一帧不可能移动超过半屏，超过就是基准重建。
if (Math.abs(rawDeltaVp) > this.viewportHeight * 0.5) {
  this.scrollDragLastY = event.offsetY;
  return;
}
const deltaVp = rawDeltaVp;
```

**线索二（真正的主因）：`GestureGroup(GestureMode.Parallel, …)` 让 tap 与 pan 同时成立。**

`entry/src/main/ets/pages/ReaderPage.ets:12168` 是 `.gesture(GestureGroup(GestureMode.Parallel,`，组内同时挂着 `TapGesture` 与滚动的 `PanGesture`。设备读数（一次上滑，`598,2200 → 598,700`）：

```
F v-38 t-2 d50 | P-1 | T1@171,200 | U n895 last0 sum-308 | U n894 last0 sum-308
```

`T1@171,200` 表示 `handleReaderTapAt` 被以 `(171,200)vp` 调用了一次——那正是**抬手点**（598px÷3.5、700px÷3.5）。该点落在顶部分区、动作是「上一页」，于是 `P-1`（`turnReaderScrollPage(-1)`）把刚滑过去的内容整页翻回去。**用户看到的就是「向上滑却往回弹」，与「点击侧边翻页不回弹」的观察完全吻合**（点击路径不经过 PanGesture）。

上游没有这个缺陷：`ReadBookController` 的点击与拖动在同一个 `pointerInput` 的 `awaitEachGesture` 循环里**互斥**判定，一次手势要么是 tap、要么是 drag。

修法：加一个「本次手势拖动过」的布尔标志，`TapGesture` 见真即丢弃。**不能用时间闸门**——实测 `TapGesture` 的 `onAction` 先于 `PanGesture` 的 `onActionEnd` 求值，那一刻闸门还没刷新（第一版就是这么失败的，读数里 `T1@171,200 | P-1` 照旧）。

```ts
// 字段
private scrollGestureDragged: boolean = false;
// PanGesture.onActionStart
this.scrollGestureDragged = false;
// PanGesture.onActionUpdate（deltaVp 非零之后）
this.scrollGestureDragged = true;
// TapGesture.onAction（选区与抑制分支之后）
if (this.scrollGestureDragged) { return; }
```

**上机验证（2026-11-29，模拟器 Mate 90 Pro / 365x809vp / 密度 3.5，包 `io.legado.harmony`）**：

| 阶段 | 读数 / 页码 |
| --- | --- |
| 修前 | `F v-38 t-2 d50 | P-1 | T1@171,200`，`o-579 → -541 → -464 → -428 → -390`（持续往回），页码 `4/11` |
| 修后（同一手势） | `U n891 last0 sum-309`，`o-426 → -426 → -427 → -427 → -428`（稳定），`p20 → p21` 前进，**读数里没有 `T`、没有 `P-1`** |
| 连滑五次 | `1/11 → 1/11 → 2/11 → 2/11 → 3/11`（章内单调递增） |
| 再滑八次 | `7/11 → 7/11 → 8/11 → 9/11 → 9/11 → 10/11 → 1/11 → 1/11`（章内单调，`10/11 → 1/11` 是正常换章重置） |
| 删诊断代码后连滑六次 | `1/11 → 2/11 → 3/11 → 3/11 → 4/11 → 5/11`（仍单调） |

**8.4b 那段上机验证是假阴性，特此更正**：当时用 `uinput -T -d/-m/-u` 分三次 `hdc shell` 调用、中间各隔约 1 秒，算出的 `velocityY` 接近 0，`startReaderScrollFling` 的 `if (Math.abs(totalPx) < context.vp2px(8)) { return; }` 直接返回 ⇒ fling 路径根本没被覆盖，所以「md5 三对全同」不能证明回弹已修。后来改用 `uitest uiInput swipe`（单次事件、带真实速度）与 `uinput -T -g` 才覆盖到该路径。

### 8.4d 根因六：邻章记账只增不减，跨章拼接断在「已下发」（2026-11-29 第四轮）

8.4c 修完，回弹消失，但用户紧接着报「跨章节的连续拼接总是会出问题，现在的效果很差」。这一次的毛病不在偏移，在**页表**。

**记账与消费方的状态脱节。** `entry/src/main/ets/pages/ReaderPage.ets` 的 `prefetchAdjacentChapters()`（`:3387`）用三样东西给邻章请求去重，其中 `deliveredAdjacentChapters` 表示「这一章已经下发过、也排过版了」：

```ts
// 修复前（:3412）
if (this.deliveredAdjacentChapters.has(target)) { continue; }
```

而同一个文件里 `onAdjacentChapterChanged()`（`:3449`）的判据是**两**个条件：

```ts
if (this.deliveredAdjacentChapters.has(adjacentChapter) && this.hasChapterPages(adjacentChapter)) { return; }
```

JSDoc（`:3383-3384`）写的也是「已经下发过**且页还在**（`deliveredAdjacentChapters` + `hasChapterPages`）」。**只有 `prefetchAdjacentChapters` 那一处漏了后半句。**

漏掉它是致命的：`mergeChapterPages`（`:3246-3268`）只保留当前章 `chapterIndex ± 1` 的页，往前读两章之后，早先排好的那一章页已经被窗口淘汰；但 `deliveredAdjacentChapters` 里那条记录还在 ⇒ 往回跨章时 `prefetchAdjacentChapters` 认为「已经有了」直接跳过 ⇒ 该章永远不会重新排版 ⇒ 页表里没有它的真页，只能靠占位页承接，或者干脆卡在章末。

**第二个洞：三个集合从不清理。** `pendingAdjacentChapters`（`:896`）、`pendingAdjacentChapterAt`（`:898`）、`deliveredAdjacentChapters`（`:900`）全仓没有一处 `.clear()`；`onBookChanged()`（`:2711-2731`）的换书分支清的是 `ReaderChapterPageCache` / `chapterHandoffBookId` / `chapterHandoffPending` / `chapterHandoffUpward` / `scrollDrivenHandoffChapter`，**邻章记账一个都没清**。换书之后同样的章号指向另一本书的章，记账却沿用，同样卡住。

**第三个洞在宿主侧。** `entry/src/main/ets/pages/Index.ets:13643` 的 `requestAdjacentChapter()` 有一份自己的记账：

```ts
if (this.readerAdjacentChapterDelivered.has(chapterIndex)) { return; }
```

`readerAdjacentChapterPayload` 是一次性 `@State` 载荷，阅读页消费完就把页并进页表；页表窗口只有 ±1 章，宿主却以为「发过了就永远有效」。上游没有这种记账：`ReaderChapterInputWindow` 三槽常驻，窗口滑动时自然重排，`publishDirectReaderWindow`（`ReadBookController.kt:964-975`）每次发布前先 `ensureBoundaryPlaceholderPages`（`:1085-1108`）。

**修法三处：**

1. 阅读页 `:3412` 补上后半句，与 `:3449` 对齐：

```ts
if (this.deliveredAdjacentChapters.has(target) && this.hasChapterPages(target)) { continue; }
```

2. `onBookChanged()` 的换书分支补三行清账（与 `ReaderChapterPageCache.clear()` 同一处）：

```ts
this.pendingAdjacentChapters.clear();
this.pendingAdjacentChapterAt.clear();
this.deliveredAdjacentChapters.clear();
```

3. 宿主 `requestAdjacentChapter()` 删掉 `readerAdjacentChapterDelivered` 这道去重，改成「换书清在途」+「在途去重」两道；去重的权威交给阅读页一侧（它知道页还在不在）。

**上机验证（2026-11-29，模拟器 Mate 90 Pro / 365x809vp / 密度 3.5，包 `io.legado.harmony`）**：

| 阶段 | 页码序列 |
| --- | --- |
| 修前（单次 fling 到章末） | 停在 `11/11 1.0%` 不动，连拍八帧 md5 全同 |
| 修后连滑四次 | `4/11 → 5/11 → 6/11 → 6/11` |
| 修后连滑十次 | `7/11 → 8/11 → 8/11 → 9/11 → 10/11 → 10/11 → 11/11 → 1/10 → 1/10 → 2/10` |
| 删诊断代码后连滑十二次 | `2/10 → 3/10 → 4/10 → 4/10 → 5/10 → 6/10 → 6/10 → 7/10 → 8/10 → 8/10 → 9/10 → 10/10` |
| 再滑五次（跨章） | `10/10 → 1/11 → 1/11 → 2/11 → 3/11 → 3/11` |

跨章那一跳（`11/11 → 1/10`、`10/10 → 1/11`）落到新章首页，不再卡在章末。

**一条限制要记下来**：合成触摸注入测不出真实的惯性。`uitest uiInput swipe 598 2400 598 400 100`（100ms 滑 2000px，理论 5714vp/s）在设备上实测只得到 `velocityY = -126 vp/s`、总位移 `-19px`，被 `startReaderScrollFling` 的 `if (Math.abs(totalPx) < context.vp2px(8)) { return; }`（阈值 28px）直接拦掉 ⇒ **所有靠合成注入得出的「fling 后零位移」都是假阴性**，包括 8.4b 与 8.4c 里那几组 md5 对比。真机手指的惯性行为只能靠用户实机确认。

### 8.5 根因三：占位页落地后滑不出去（B-08，已修）

章末承接靠占位页，插在 `insertBoundaryPlaceholders`（`ReaderPage.ets:3300-3325`）。修复前有两道闸门：

- `:3308` `if (!this.usesCanvasScroll() || this.paginationStreaming) { return; }` —— **流式分页期间不补占位页**
- `:3315` `if (anchorIndex < 0) { return; }` —— 本章一张真页都没有时不补

占位页推到表尾或表头（`:3316-3322`），extent 退成一屏正文（`ReaderCanvasSurface.ets:2502-2504`）。用户滚进占位页后依次发生三件事：

1. `currentPageIndex` 指向表尾的占位页，`hasNextPage = false`
2. 继续滑，`apply` 走 `!hasNext` 钳位分支，8.3 的式子把 offset 抹回 0（占位页顶）
3. 走 `:4870-4874` 的兜底 `return false`，**不发换章**，`chapterBoundaryContinuation` 也不置位（它只在 crossing 分支置）

所以「继续滑动以加载下一章」那一屏滑不出去，一松手就弹回它自己的顶部。三种根因在这里叠加，是「滑到某个区间就回滚」最典型的现场。

**已修（2026-11-29）**：采用 8.7.3 的乙案，删掉 `paginationStreaming` 这道闸门（`:3308` 的 `|| this.paginationStreaming` 半边），流式期与整章排完走同一条补占位页的路。连带清掉只为这一处早退服务的字段：`:893-898` 的声明块、`:3928` 的 `= true`、`:3980`/`:3989` 两处 `= false`。改后 `grep -n paginationStreaming entry/src/main/ets/pages/ReaderPage.ets` 全文件 **0 命中**。`insertBoundaryPlaceholders`（`:3300`）与 `boundaryPlaceholderPage`（`:3331`）本身保留。

### 8.6 缺陷表

| 编号 | 等级 | 类别 | 位置 | 现象 | 影响 | 根因 |
| --- | --- | --- | --- | --- | --- | --- |
| B-06 | 高 | 功能 | ~~`ReaderPage.ets:4761`~~ → `:4759`（已修） | 纵向滚动的视口取整窗高，上游取正文区高（`ReaderCanvasSurface.kt:1899-1900`） | 走进无下一页钳位分支时 `minOf(0, viewport - extent)` 在本地恒为正，offset 被抹回 0（页顶）；上游得 −20（页底）。松手 fling 逐帧重算同一值，表现为立刻回弹 | 视口口径没有跟着页眉页脚一起收窄 |
| B-07 | 高 | 功能 | ~~`:4781-4782`、`:4796-4812`~~ → `:4775`/`:4776`、`:4788`、`:4803`、`:4830`（已修；钳位公式见 8.4b，第二轮已改） | `hasNextPage` 只按页表判断，缺上游「窗口有下一页或还有下一章」的第二段；兜底的记余量加发换章分支嵌在永远进不去的 crossing 分支内 | 邻章未预排或无占位页时换章请求完全不发，卡在章末；`pendingChapterScrollVp` 永不写入；`scrollDrivenHandoffChapter` 也不置 | 两套语义并存（`reader/ReaderPageIdentity.ets:150-153` 正确、`:4782` 错误），死分支无静态检查拦 |
| B-08 | 中 | 功能 | ~~`:3308`、`:3322`~~ → 闸门已删，`insertBoundaryPlaceholders` 在 `:3300`（已修） | 流式分页期间与本章无真页时不补占位页，占位页插在表尾 | 滚进占位页后 `hasNextPage = false`，B-06 与 B-07 叠加，占位页「继续滑动加载下一章」滑不出去，松手弹回它自己的顶部 | 占位页只在整章排完时补，流式期没有别的承接物 |

三条里 B-06 与 B-07 必须一起修：只修 B-06，落点变成页底但换章仍然不发，用户停在章末；只修 B-07，换章能发但走进钳位时的落点仍是页顶，观感还是回弹。

**追加（2026-11-29 第二轮）**：三条都修完之后回弹仍在，根因是 B-07 那一步里我自己写的钳位公式把「画面位置」与「换章余量」混成同一个值（见 8.4b）。这一条不在原表里，是修复过程中新引入的缺陷，已单独修正并上机验证。

**追加（2026-11-29 第三轮，真因）**：回弹真正的来源不在 `applyReaderScrollDelta`，而在手势层——`GestureGroup(GestureMode.Parallel, …)` 让 `TapGesture` 与滚动的 `PanGesture` 同时成立，一次上滑在 Pan 走完之后又用抬手点触发了一次 `handleReaderTapAt`，把内容整页翻回去；另有 `event.offsetY` 累计基准跳变。两条都已修，上机页码单调递增（见 8.4c）。**这一节前面几轮的上机验证有一次是假阴性，已在 8.4c 末尾更正。**

**追加（2026-11-29 第四轮）**：回弹修完后用户报「跨章节的连续拼接总是会出问题」。根因是邻章预排的记账只增不减 —— `prefetchAdjacentChapters`（`:3412`）判「已下发」时漏了 `hasChapterPages`，而页表窗口只有 ±1 章；三个记账集合换书也不清；宿主 `Index.ets` 另有一份同样的「已下发」记账。三处都已修，跨章落点恢复正常（见 8.4d）。

**三条已于 2026-11-29 同批修完**，构建 `BUILD SUCCESSFUL in 27 s 406 ms`，改动集中在 `entry/src/main/ets/pages/ReaderPage.ets` 一个文件（68 增 68 删）。

### 8.7 解决方案（已完成）

三步，按依赖顺序。**必须先做第一步（B-07）**，否则后两步改了也走不到。下面保留方案原文，作为「为什么这么改」的存档；实际落点与 8.3~8.5 的已修说明一致。

#### 8.7.1 第一步：把翻页放行改回业务语义，让兜底分支可达（B-07）

1. `applyReaderScrollDelta` 里那两行改成复用已有函数（`:4880` 的 `canTurnToPrevious()` 与 `:4885` 的 `canTurnToNext()`）：`const hasPreviousPage = this.canTurnToPrevious();` 与 `const hasNextPage = this.canTurnToNext();`，与横向拖动、点击翻页统一，不再有两套语义。
2. 把 `:4796-4812` 的「没下一页就记余量加发换章」从 `crossing === NEXT`（`:4786`）分支**移出来**，变成「`result.hitBoundary && !hasNextPage`」的独立分支（`PREVIOUS` 侧 `:4835` 起同办）。判据从「crossing 给了但没下一页」改成「撞边界且没下一页」。
3. 补上游 `applyScrollResult` 的「邻页为 null」支（`ReaderCanvasSurface.kt:642-652`）：`crossing === NEXT` 时若 `pages[this.currentPageIndex + 1] === undefined`，停当前页边界、记 `pendingChapterScrollVp`、置 `chapterBoundaryContinuation`、直接 `return true` 发换章，**不要**写 `currentPageIndex`。

验收：`grep -n "currentPageIndex + 1 < pages.length" entry/src/main/ets/pages/ReaderPage.ets` 在滚动路径上 0 命中；`applyReaderScrollDelta` 里不再有 `!hasNextPage` 嵌在 crossing 分支内；上机滚到章末不需要点屏幕就能换章。

**第 1 条验收已达成**（全文件 0 命中）；后两条为静态达成、上机未验（见 8.9）。

#### 8.7.2 第二步：统一视口口径（B-06）

把 `:4761` 改成与页 extent 同源，直接用 `request` 上已有的 layout（`buildReaderCanvasRequest` 在 `:4762` 调用，`request.layout.bodyHeightPx` 就是正文区高；**取 layout 的那行要挪到 `request` 之后**）：

```typescript
const viewportExtentPx = Math.max(1, request.layout.bodyHeightPx);
```

验收：滚动路径上不再有 `vp2px(Math.max(1, this.viewportHeight))` 作为滚动视口；上机打开页眉页脚、滚到章末，落点应是页底对齐屏幕底而不是页顶。

**部分达成**：`applyReaderScrollDelta` 内的那处已换（`:4759`）。全文件仍余 5 处同款写法，均不在逐帧滚动路径上：`:2539`（滚动步距）、`:4682`（`turnReaderScrollPage` 的点按滚动）、`:4933`、`:5157`（分页模式翻页动画）、`:10201`（画布布局，即 `layout.viewportHeightPx` 的赋值处，必须保持整窗）。

#### 8.7.3 第三步：流式期与无真页的承接（B-08）

两选一，不许两个都不做：

- 甲：占位页在流式期也补，但只在表尾补一张，并保证同一目标章不重复追加（现有注释 `:3306-3307` 担心的是每次 onPage 都往中间插一张，限制成只补表尾即可）。
- 乙：不补占位页，改由「撞边界即发换章」兜住 —— 第一步做完后 `hasNextPage` 已是业务语义，邻章存在即为真，`apply` 会给 crossing，占位页在本步不再需要。

推荐乙：与上游一致（上游只靠 `canTurnNext` 的业务语义，不靠占位页），且不动分页器。甲只在前一步没法一次做干净时作为过渡。

验收：上机在超长章节仍在流式分页时滚到已排末尾，不应停住；`insertBoundaryPlaceholders` 的 `paginationStreaming` 早退条件应删除或改成只补表尾。

**已按乙案达成**：早退条件删除，字段全清（0 命中）。

#### 8.7.4 门禁脚本（已建，2026-11-29）

已落成 `scripts/semantic-dup-check.py`：同一语义在文件里出现两套写法时报警。

形状：规则表 `RULES` 每项 = 「错误写法正则」+「正确替代」+「出处」+「豁免名单（带理由）」，
加规则就加一项，不改主流程。当前一条规则 R1：

| 项 | 内容 |
| --- | --- |
| 错误写法 | `currentPageIndex + 1 <` 或 `currentPageIndex > 0`（手写页表上界） |
| 正确替代 | `canTurnNext(...)` / `canTurnPrevious(...)`（`reader/ReaderPageIdentity.ets:150`/`:161`） |
| 豁免 | `reader/ReaderPageIdentity.ets` 整文件（那两行就是这两个函数的实现本体） |

用法 `python scripts/semantic-dup-check.py`（可加 `--root` / `--quiet` / `--list-rules`）。
退出码 0 = 无命中、1 = 有命中、2 = 参数或读写错误，可直接进 CI。

正反两向都验过：当前全仓 **0 命中、EXIT=0**（B-07 修完手写上界已清零）；把两条错误写法
写进临时文件后 **2 处命中、EXIT=1**。

已知边界写在脚本 docstring 里：只做文本正则、不解析语法树，跨行写法（`currentPageIndex`
换行再 `+ 1 <`）抓不到；命中不等于错，豁免必须带理由。

### 8.8 复核命令

```bash
# 1) 滚动阅读判定与手势入口
grep -n "usesCanvasScroll()\|PanDirection.Vertical" entry/src/main/ets/pages/ReaderPage.ets | head

# 2) 视口口径（B-06）：本地取整窗，上游取正文区
grep -n "vp2px(Math.max(1, this.viewportHeight))" entry/src/main/ets/pages/ReaderPage.ets
grep -n "scrollViewportExtentPx" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt

# 3) 放行语义（B-07）：两套写法并存
grep -n "currentPageIndex + 1 < pages.length\|currentPageIndex > 0" entry/src/main/ets/pages/ReaderPage.ets
grep -n "export function canTurnNext\|export function canTurnPrevious" entry/src/main/ets/reader/ReaderPageIdentity.ets
grep -n "fun canTurnNext\|fun canTurnPrevious" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderPageNavigator.kt

# 4) 兜底分支是否在 crossing 里（死代码判定）
sed -n "4745,4880p" entry/src/main/ets/pages/ReaderPage.ets

# 5) 占位页闸门（B-08）
sed -n "3300,3335p" entry/src/main/ets/pages/ReaderPage.ets

# 6) 上游等价物
sed -n "93,124p" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/core/transition/ReaderScrollState.kt
sed -n "629,670p" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt
```

### 8.9 没做的

- **没上机复现。** 三条根因都是静态推导：B-06 是算术（口径差额与 20vp padding 比较）、B-07 是可达性（crossing 与 hasNext 同源）、B-08 是前置条件链。没有录屏，没有一次回弹的现场日志。
- **没量差额的具体 vp。** 8.3 只说几十到上百 vp，因为它取决于状态栏隐藏、页眉页脚显示与内边距设置；只给了公式与四个取数点（`:6715`、`:6650` 附近、`:6753`、`:798`），没有代具体设置算。
- **本节的 B-06 / B-07 / B-08 已改（2026-11-29）并已上机验收，症状未复现。** 第 ① 条说的「没有录屏」只对**修复前**成立；修复后按下面四步验过（模拟器 Mate 90 Pro / 365x809vp / 密度 3.5，包 `io.legado.harmony`）：
  - 场景：打开「净化验证书」，停在第三章。该章只有两行正文（「第三章第一句。」「第三章第二句。」），**远短于一屏** —— 正是 8.3 的短页钳位（`extent < viewport` 时 `minOf(0, viewport-extent)` 恒为 0）与 8.4 的章末 `hasNextPage` 为假两个触发条件的交集。基线 `tmp/shots/b06-p1.jpeg`，底栏「1/1 62.5%」。
  - ① 上滑 `uitest uiInput swipe 598 2200 598 800 400` → `b06-p2.jpeg`：画面向上滚动，第四章标题与「第四章只有这一句。」进入视野，进度 **62.5% → 75.0%**。没有钳回页顶、没有回弹、跨章内容首尾相接。
  - ② 再上滑 → `b06-p3.jpeg`，与 p2 逐 4px 采样比对 **diff 0 / 226560 = 0.000%** ⇒ 已到可滚动末端（全书 4 章读完），无异常弹跳。
  - ③ 反向下滑 `uitest uiInput swipe 598 800 598 2300 300` → `b06-p4.jpeg`：回到第三章两行区域，进度 50.0%，与 p1 比对 diff 4.062%（只差状态栏时间与进度数字）⇒ 反向滚动无跳变。
  - ④ **fling 落定零回弹（8.3 的核心验收点）**：`uitest uiInput fling 598 2200 598 700 3000` → 立即截 `b06-p5.jpeg`，2 秒后再截 `b06-p6.jpeg`，两张 **diff 0 = 0.000%** ⇒ 松手惯性滑行落定后画面零位移，**没有「一松手就回滚弹回去」**。
  - 结论：三条的用户可见症状（章末滑不动、松手回弹、跨章断开）在真机上均未复现。
- **第二轮修复（8.4b）已上机验证**：三次滑动「滑完立即截」与「2 秒后截」md5 三对全同，同三次「滑前 / 滑后」三对全不同 ⇒ 松手零位移、且手势确实生效。
- **没核 `:2544` 与 `:5157` 两处同款口径**（分页模式的翻页动画、书目下拉的滚动），它们不在纵向滚动阅读路径上。
- **8.7.4 的门禁脚本已建**（`scripts/semantic-dup-check.py`，2026-11-29），正反两向都验过（全仓 0 命中 / 反例 2 处命中）。但它只覆盖 R1 这一种语义，其余「同语义两套写法」尚未加规则。

---

## 九、书架滑动时列数变七（B-09 ~ B-11）

> 追加时间：2026-11-27。核查对象：`entry/src/main/ets/pages/BookshelfPage.ets`（4,844 行）。
> 一句话结论：**不是滑动手势错乱，是「屏幕方向」被组件区域尺寸误判后，列数从 3 跳到 7，而封面宽度按设置值写死不随格子缩放。**

### 9.1 现象

用户原话（2026-11-27）：「书架在真机上也有一个一直以来的问题，向上滑动的时候布局会混乱，书架重构之前布局会莫名其妙变成 7 排，所有书都变得很小，现在这版不会缩小了，会挤在一起，还是一行 7 本。」

两阶段表现不同、**根因同一个**：

| 阶段 | 列数 | 封面宽度 | 用户看到 | 对应代码 |
| --- | --- | --- | --- | --- |
| 重构前 | 3 → 7 | 与格子宽取小 | 7 排，每本都变小 | 旧版 `gridCoverColumnWidth()` 用 `Math.min(格子宽, 设置值)`（该行注释 `:3055` 自述「改前这里用 `Math.min(格子宽, 设置值)` 钳了一道」） |
| 现在 | 3 → 7 | 固定取设置值 120vp | 不缩小，7 本挤在一起、溢出格子 | `:3059-3064` 直接返回 `layout.bookshelfGridCoverWidth`，默认 120（`model/BookshelfLayout.ets:193`） |

方向补充（用户同日澄清）：「是手指下移 = 内容下移」——即手指下移、内容往书架顶部走（`yOffset` 减小）时出现。

### 9.2 结论先给链路

四步，每步都有行号：

1. **`isLandscape` 被判成 `true`。** 这个 `@State`（`:312`，默认 `false`）只有两个语义正确的写点（`:590` 窗口矩形、`:593` `windowSizeChange`），第三个写点（原 **`:4717`**，挂在 Grid 的 `onAreaChange` 上，**已删**）拿**组件自身**的宽高判方向。
2. **九个 `active*()` 全部按它二选一。** `:2892` `activeLayoutMode` / `:2898` `activeGridColumns` / `:2904` `activeListColumns` / `:2926` `activeDraftLayoutMode` / `:2932` `activeDraftGridColumns` / `:2938` `activeDraftListColumns` / `:2944` `activeFolderLayoutMode` / `:2950` `activeFolderGridColumns` / `:2956` `activeFolderListColumns`。
3. **列数从 3 变 7。** `:2986` `bookshelfColumnCount()` = `Math.max(1, Math.round(mode === 1 ? this.activeGridColumns() : this.activeListColumns()))`；默认值竖屏 **3**（`model/BookshelfLayout.ets:187`）、横屏 **7**（`:210`），与上游 `BookshelfSettingsRepository.kt:57`/`:59` 同口径。`:2977` `bookshelfColumnsTemplate()` 拼 7 个 `1fr`。
4. **封面不跟着缩。** `:3066-3071` `gridCoverColumnWidth()` 取设置值 120vp（默认 `BookshelfLayout.ets:193`），`:4588` `.width(this.gridCoverColumnWidth()).aspectRatio(5 / 7)`。竖屏可用宽 365vp 减左右 padding 24、减 6 个 8vp 缝隙 = 293vp，7 列每格 41vp（`bookshelfCoverSlotWidth()` 再减 8 给封面留白，实为 33vp）；而卡片仍按 120vp 画，7 张共 840vp 挤进 293vp ⇒ 需要约 2.9 倍宽度，视觉上就是「挤在一起、溢出格子」。

### 9.3 根因一（B-09，主要）：用组件区域尺寸判屏幕方向（已修）

本地（`BookshelfPage.ets:4710-4727`，**修复前**）：

```typescript
.onAreaChange((_oldArea: Area, newArea: Area) => {
  const width = parseFloat(String(newArea.width));
  const height = parseFloat(String(newArea.height));
  if (Number.isFinite(width) && Math.abs(width - this.bookshelfGridWidth) > 0.5) {
    this.bookshelfGridWidth = width;
  }
  // 旋转会改变容器宽高，这里再兜底刷新一次方向（窗口尺寸回调之外的第二道保险）。
  if (Number.isFinite(width) && Number.isFinite(height)) {
    const landscape: boolean = width > height;
    if (landscape !== this.isLandscape) { this.isLandscape = landscape; }
  }
})
```

上游（`legado-with-MD3/app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:1698-1699`）：

```kotlin
val configuration = LocalConfiguration.current
val isLandscape = configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
```

同一文件另有 `:524-525`（文件夹视图）与 `:63-64`（设置面板）三处同口径，全部读 `LocalConfiguration.current.orientation`。上游判的**永远是系统配置的方向**，与任何组件的当前尺寸无关。

**口径错在哪**：Grid 的高度 = 整页高减顶栏，竖屏下恒远大于宽。它只有在**某一帧高度报成 0 或极小**时才会被读成「宽 > 高」。也就是说，`width > height` 这个判据在竖屏正常布局下永远为假，只能在异常帧为真——而它一旦为真就直接改了全局方向状态，没有二次确认、没有回退时限。注释 `:4710` 的意图是「旋转时兜底」，但实际效果是「任何让 Grid 矮于宽的瞬间都当旋转」。

### 9.4 根因二（B-10）：0 值守卫漏了高度侧（随 B-09 同批消失）

`:4716` 的守卫是 `Number.isFinite(width) && Number.isFinite(height)` —— **`Number.isFinite(0)` 为 `true`**，所以 `height = 0` 直接进比较，得 `landscape = true`。

同一回调里宽度侧是有 0 值意识的：`:3037` `bookshelfCoverSlotWidth()` 开头 `if (this.bookshelfGridWidth <= 0) { return 0; }`、`:3069` `return slot > 0 ? slot : 84`（格子宽未知时给上游形参默认值 84）。**作者知道尺寸在首帧会拿到 0，只在宽度侧做了守卫，高度侧没有。** 这是本仓内部的证据，不是外部推断。

### 9.5 能拿到「矮于宽」的帧：候选与把握程度

| 候选 | 机制 | 把握 |
| --- | --- | --- |
| Grid 重建首帧 | 三态分支切换（`:4388` 分组锁定态 / `:4390` 有书态 / `:4750` 空态与搜索态）时旧 Grid 销毁、新 Grid 首帧可能先报 `(width, 0)` | 静态推断，未验 |
| 下拉刷新换数据源 | `:714 handlePullRefresh()` → `:718 onPullRefresh(...)` 重载 → `LazyForEach` 数据替换，Grid 可能整块重算 | 静态推断，未验 |
| 顶栏折叠/展开动画的中间帧 | `:4716-4729 onScroll` 用 `curves.springMotion(0.35, 0.86)` 改 `collapsedHeader`（`:303`），顶栏换高度会改 Grid 可用高；差值只有折叠前后的顶栏高，不足以让 Grid 矮于宽，但动画中间帧的测量值未验 | 差值不足，只能解释抖动不能解释翻转 |
| 软键盘 / 小窗 / 分屏 | 可用高被压到小于宽时判据真的成立 | 静态推断；书架页内 `searchQuery`（`:4754`）存在页内搜索，但未见键盘避让设置 |

用户说「一直以来的问题」「滑动时」，最贴合的是前两条（滚动到顶/底触发加载、下拉刷新）。**哪一帧真报 0 没有上机日志，本节不下断言**；但即使没有这一帧，B-09 的口径错误与 B-10 的守卫漏洞都是独立成立的缺陷。

### 9.6 根因三（B-11，已修）：封面宽度按设置值写死，不随格子缩放

**修复前** `BookshelfPage.ets:3066-3071`：

```typescript
private gridCoverColumnWidth(): number {
  const configured = Math.max(0, Math.round(this.layout.bookshelfGridCoverWidth));
  if (configured > 0) { return configured; }
  const slot = this.bookshelfCoverSlotWidth();
  return slot > 0 ? slot : 84;
}
```

**修复后**：

```typescript
private gridCoverColumnWidth(): number {
  const configured = Math.max(0, Math.round(this.layout.bookshelfGridCoverWidth));
  const slot = this.bookshelfCoverSlotWidth();
  if (configured > 0) {
    return slot > 0 ? Math.min(configured, slot) : configured;
  }
  return slot > 0 ? slot : 84;
}
```

**这条原本被我判成「对齐上游、不许改」，是错的。** 当时的依据只有一句：上游 `BookItem.kt:839` 把 `settings.bookshelfGridCoverWidth` 原样传给 `BookshelfGridItem(coverWidth = ...)`，`:107` 就是 `Column(Modifier.width(coverWidth.dp))`，「没有和格子宽取小这一步」。但那是把 Compose 的测量语义当成了 ArkUI 的：

- 上游 `BookItem.kt:97-99` 的 `Box(modifier.fillMaxWidth().clip(RoundedCornerShape(4.dp)))` 把 maxWidth 约束成格子宽；
- `:105-107` 的 `Column(Modifier.align(Center).width(coverWidth.dp))` 走 Compose 的 `SizeNode`，`measure` 里是 `Constraints.fixed(width, height).constrain(incomingConstraints)` —— **fixed 值会被父约束 clamp**。所以 `coverWidth = 120.dp` 遇上 86.dp 的格子，画出来就是 86.dp；
- ArkUI 的 `.width()` 不做这层 clamp，照抄设置值就溢出格子、压到相邻格与屏幕外。

**判定**：上游的等价语义是 `min(设置值, 格子可用宽)`，本地必须显式写出来。`bookshelfCoverSlotWidth()` 已是「格子宽 − 8」（与上游 `BookshelfItemCover` 的 `padding(4.dp).fillMaxWidth()` 同口径），直接取小即可；首帧 `bookshelfGridWidth <= 0` 时 slot 为 0，退回设置值避免闪成 0 宽。

**上机实测（2026-11-29，1280×2832 屏、`bookshelfGridCoverWidth = 120`）**：

| 列数 | 封面实测宽 | 说明 |
| --- | --- | --- |
| 2 | 387px | 受设置值上限约束（120vp ≈ 420px，格内可用 387px） |
| 3 | 320px | 跟随格子放大 |
| 5 | 155px | 跟随格子缩小 |
| 4（修复前） | 383px 溢出 | 封面固定 120vp，压到相邻格与屏幕外 |

### 9.7 缺陷表

| 编号 | 严重度 | 类别 | 一句话 | 证据（`BookshelfPage.ets` 为主） |
| --- | --- | --- | --- | --- |
| B-09 | 高 | 口径错误 | 用 Grid 组件的宽高判屏幕方向；竖屏只要有一帧 Grid 矮于宽就把整个书架切到横屏那套设置 | **已修**：原 `:4715-4718`（判据）已删，`onAreaChange` 现为 `:4710-4727` 只记宽度；上游 `BookshelfScreen.kt:1698-1699`（`LocalConfiguration.current.orientation`）另有 `:63-64`/`:524-525` 同口径 |
| B-10 | 中 | 防御缺口 | 守卫用 `Number.isFinite`，0 是 finite，`height = 0` 直接判成横屏；宽度侧有 `<= 0` 守卫，高度侧没有 | **已随 B-09 消失**：原 `:4716` 已删；宽度侧守卫在 `:3037`/`:3069` |
| B-11 | 高 | 口径错误（**原判「非缺陷」是错的**） | 封面宽直接取设置值 120vp 不取小，列数一多就溢出格子、压到相邻格与屏幕外（竖排书名贴到屏幕左缘） | **已修**：`gridCoverColumnWidth()` 改 `Math.min(设置值, bookshelfCoverSlotWidth())`；上游 `BookItem.kt:97-99` 的 `Box(fillMaxWidth().clip(...))` 把约束收成格子宽，`:105-107` 的 `Modifier.width()` 走 Compose `SizeNode` 的 `Constraints.fixed(...).constrain(incoming)` **会被 clamp**，所以上游实际就是 `min(设置值, 格子宽)`；ArkUI 的 `.width()` 不做这层 clamp |

三条里 **B-09 与 B-11 都会让用户看见变化**：B-09 是列数整个变错，B-11 是封面撑出格子。B-10 是 B-09 为什么「偶尔」发生。

> **B-11 曾被我判成「对齐上游、不许改」，2026-11-29 更正。** 原判断只看到 `:107` 是 `Column(Modifier.width(coverWidth.dp))`，就认定上游允许溢出 —— 漏了 Compose 的测量语义：`Modifier.width()` 落在 `SizeNode`，`measure` 里是 `Constraints.fixed(width, height).constrain(incomingConstraints)`，**fixed 值会被父约束 clamp**。父级 `Box` 的 `.fillMaxWidth()` 已把 maxWidth 收成格子宽，所以上游 `coverWidth = 120.dp` 遇上 86.dp 的格子，实际画出来就是 86.dp。ArkUI 的 `.width()` 不做这层 clamp，照抄设置值就溢出。

### 9.8 方案

**P1（一行级，推荐先做）：删掉 Grid 上的方向判定，只保留尺寸。（已完成）**

把原 `:4715-4718` 整段去掉（`onAreaChange` 现为 `:4710-4727`，只留宽度记录）。方向由 `:590`/`:593` 两处负责——它们读的是窗口矩形与 `windowSizeChange` 的 px 尺寸，语义正确、旋转必触发，注释 `:575-582` 自己也是这么写的（「同时订阅 `windowSizeChange`，旋转后立刻刷新 `isLandscape`」）。`onAreaChange` 那条「第二道保险」是多出来的，且保险本身有风险。

验收：竖屏滑动到顶/底、下拉刷新、切分组、进出搜索态各 3 次，列数始终 3；旋转一次，列数按横屏设置生效（默认 7），旋回竖屏回 3。

**P2（若坚持要组件级兜底）：把判据换成屏幕尺寸，不用组件尺寸。（未做，也不需要）** 按最高约束第 3 条，这一档只有在能交出「`windowSizeChange` 在某种情形下确实不触发」的证据（平台文档或 SDK 声明行号）时才允许存在；拿不出证据就不做——P1 已足够，组件级兜底是本地自加的保险，上游没有。

可用 `@ohos.display` 的 `display.getDefaultDisplaySync()`（拿到 `width`/`height`，px）或继续用 `window.getWindowProperties().windowRect`，与 `:586` 同一口径；并且**必须**加两道守卫：`height > 0 && width > 0`（不是 `isFinite`），以及「翻转需连续两帧一致」或「只在面积变化超过阈值时才接受」——避免中间帧翻转。

**P3（可选，观测）：在原 `:4716` 前后打一行 `hilog`，记录 `width/height` 与翻转方向。（P1 已删该处，本条作废）** 上机滑动一次就能确认 9.5 里哪条候选是真的。这一条不改行为，只取证据，建议与 P1 分开做（P1 会删掉这行）。

**不推荐**：

- ~~恢复 `gridCoverColumnWidth()` 的 `Math.min`~~ **这条不推荐已作废（2026-11-29）**：上游的 `Modifier.width()` 会被父约束 clamp，等价于 `min(设置值, 格子宽)`；本地不加 `Math.min` 才是偏离上游。见 9.6 的更正段。
- 在 `bookshelfColumnCount()` 里加 `Math.min(columns, 屏宽/最小卡宽)` 之类的兜底。列的语义是用户设置，不该被宽度静默改写；上游 `BookshelfScreen.kt:985-988` 只有 `coerceAtLeast(1)`。

### 9.9 复核命令

```bash
# 1) 三个方向写点（只有第三个用组件尺寸）
grep -n "isLandscape" entry/src/main/ets/pages/BookshelfPage.ets

# 2) Grid 的 onAreaChange 全文（改后只剩宽度记录，不应再有 width > height）
sed -n "4710,4727p" entry/src/main/ets/pages/BookshelfPage.ets

# 3) 宽度侧的 0 值守卫 + 封面宽取小
sed -n "3037,3045p" entry/src/main/ets/pages/BookshelfPage.ets
grep -n "Math.min(configured, slot)" entry/src/main/ets/pages/BookshelfPage.ets

# 4) 列数默认值与封面宽默认值
grep -n "bookshelfLayoutGridPortrait\|bookshelfLayoutGridLandscape\|bookshelfGridCoverWidth" entry/src/main/ets/model/BookshelfLayout.ets

# 5) 上游口径
grep -rn "LocalConfiguration.current\|Configuration.ORIENTATION_LANDSCAPE" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt

# 6) 卡片宽度是否与格子宽取小
grep -n "gridCoverColumnWidth" entry/src/main/ets/pages/BookshelfPage.ets
```

### 9.10 没做的

- **没上机复现。** 三条根因都是静态推导：B-09 是口径对照（组件尺寸 vs 系统配置）、B-10 是 `Number.isFinite(0) === true` 的语言事实、B-11 是宽度算式的算术。没有一次滑动录屏，也没有那一帧 `width/height` 的日志。
- **没确证「哪一帧 Grid 矮于宽」。** 9.5 的四条候选全部标了「静态推断，未验」。用户描述能确定的是「列数变成 7」这个结果，中间那一环要 P3 的日志才能钉死。
- **没量七列实际的溢出像素。** 9.2 第 4 步的 293vp / 41vp（减 8 为 33vp）/ 840vp 全是按「屏宽 365vp、左右内边距 12×2、缝隙 8×6、封面宽默认 120vp」算出的，未考虑真机的实际 vp 宽与用户改过的封面宽度设置。
- **本节写完后按 P1 落了码**：`onAreaChange` 删掉方向判定，只留宽度记录（见 9.3 的「已修」与 9.8 P1）。
- **B-11 的「按上游保持不变」是错的，2026-11-29 已改**：上游 `Modifier.width()` 受父约束 clamp，等价 `min(设置值, 格子宽)`；本地已按此落码，上机 2/3/5 列实测封面宽 387/320/155px 随列数缩放。P2/P3 仍未做。
- **已上机验收（2026-11-29），症状未复现。** 基线书架页书卡 `[42,689][422,1344]`，宽 `422-42 = 380px`，1280px 屏上恰好 3 列 ⇒ 竖屏默认列数正确。长按书卡不是进多选而是打开书籍详情页；**选择模式入口在三点菜单**（`BookshelfPage.ets:3925 if (key === 'selection_mode')`），点它之后工具条插入、Grid 确实重测（书卡从 `[42,689]` 下移到 `[42,913]`，副标题变成「已选 0 本 · 共 1 本」），**但书卡宽仍是 380px、仍是 3 列** —— 9.4 描述的「某帧 Grid 矮于宽 ⇒ 全局 isLandscape 写脏 ⇒ 竖屏变 7 列」没有复现。

## 十、选择模式与布局面板的三处交互缺陷（B-12 ~ B-15）

### 10.1 现象

用户原话（2026-11-27 11:44）：

> 我还发现书架进入选择模式的时候也会强制进入7个一排，而且非常稳定的7个一排。然后另一个bug是书架布局浮窗上的按钮无法点击，以前是点击后没反应但点完成确实又有变化（仅指网格列数那一行，其他之前我没试），现在是连完成按钮都无法点了

拆成三件独立的事：

| 现象 | 出现条件 | 归属 |
| --- | --- | --- |
| 书架变成一行 7 本 | 进入选择模式，每次都能复现 | B-12（B-09 的稳定触发点，不是新根因） |
| 面板里点「网格列数」那一行没反应，点「完成」却有变化 | 打开书架「布局」面板 | B-13（面板内容不随状态刷新） |
| 连「完成」都点不动 | 同上，且是最近才出现 | B-14 + B-15（弹层开关共用、关面板不清） |

三件不在同一处，修法也不一样。**注意「网格列数」那一行是滑块行（`−` / 数值 / `+`，点标题展开 `Slider`），不是下拉行**——这一条决定了 B-13 与 B-14 是两件不同的事。

### 10.2 B-12：选择模式为什么「稳定」变七列

#### 10.2.1 排他：七列只可能是 `isLandscape` 被写成了 true

这一段是纯静态推理，不需要上机。

1. 列数默认值：竖屏网格 **3**（`entry/src/main/ets/model/BookshelfLayout.ets:187`），横屏网格 **7**（`:210`），列表列数两个方向都是 **1**（`:188`/`:211`）。
2. 列数公式：`entry/src/main/ets/pages/BookshelfPage.ets:2979` `bookshelfColumnCount()` = `Math.max(1, Math.round(mode === 1 ? this.activeGridColumns() : this.activeListColumns()))`。要得到 7，只能是 `mode === 1` 且 `activeGridColumns() === 7`。
3. `activeGridColumns()`（`:2891-2894`）只看 `this.isLandscape`：真取横屏值、假取竖屏值。**没有第三个输入。**
4. 全仓 `isLandscape` 的赋值只有三处（`grep -n "isLandscape" …` 命中 `:590`、`:593`、原 `:4717`——**第三处已删**）：
   - `:586` `this.isLandscape = rect.width > rect.height;` —— 读 `window.getLastWindow(…).getWindowProperties().windowRect`，是**窗口矩形**；竖屏下 `width < height` 恒成立，写不出 true。
   - `:589` `windowSizeChange` 回调（`:593`），读 `size.width / size.height`，同为窗口尺寸，同上。
   - 原 `:4716-4717` `const landscape: boolean = width > height;`，读的是 **Grid 自身的测量区域**（`newArea.width / newArea.height`）。**已删**。

**结论（排他）**：竖屏下出现一行 7 本，只能是原 `:4717` 写的。前两处读窗口矩形，逻辑上不可能给出 true。该写点已删，B-12 随 B-09 一并消失。

这一条把「可能还有第四个写点」这种怀疑关掉了。所以 B-12 不是新根因，**它是 B-09 在某个具体交互上稳定踩中的结果**，修复点与 9.8 的 P1 是同一行。

#### 10.2.2 为什么「非常稳定」

`isLandscape` 被写成 true 之后，只有两条路能改回来：原 `:4718`（Grid 再次 onAreaChange，**已删**）或 `:593`（窗口尺寸变化）。Grid 尺寸一旦稳定，onAreaChange 不再回调 —— **一次误判会一直保留，直到下一次重排或旋转。**

选择模式恰好每次都触发重排：`if (this.selectionMode)` 在 Grid **上方**插入一条选择工具条（`:4313-4350`，`Row` 里是关闭按钮 + 已选计数 + 分组 chip），同时顶栏把 actions 换成 6 个按钮（`:4132` 起）、`hasNavigation` 打开（`:4215`）。Column 的剩余高度因此变化，Grid 重新测量，`onAreaChange` 必然回调一次。

**「稳定」落在触发上，不落在误判值上**：每次进入选择模式都会把 Grid 推到重新测量，都有机会踩中那一帧；踩中后没人纠正，所以看到的就是「每次进入都变 7 列」。

#### 10.2.3 还没钉死的一环

那次回调的 `height` 到底报多少，静态读不出来。两种都能成立：

- **报 0**：原 `:4716` 的 `Number.isFinite(width) && Number.isFinite(height)` 放行（`Number.isFinite(0) === true`），`365 > 0` 为真 ⇒ 判成横屏。这正是 B-10 说的高度侧缺 0 值守卫。
- **报中间帧的小值**：工具条插入、Grid 尚未拿到最终高度时给一个远小于宽度的值，同样判成横屏。

两者都对得上「很稳定」，但**要钉死得靠日志**（10.8 第 2 条给了一条只读取法）。本节不假装已经知道。

#### 10.2.4 上游没有这条路

上游方向读 `LocalConfiguration.current.orientation == Configuration.ORIENTATION_LANDSCAPE`（`/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:1698-1699`，另有 `:63-64`、`:524-525` 同口径），是**系统配置**，与任何组件的测量高度无关；列数公式 `:985-988` 只有 `coerceAtLeast(1)`。选择模式只改 `isEditMode`，不动列数。

**上游没有「组件矮了就当横屏」这条路径**，所以 B-12 是纯本地缺陷 —— 按本文开头「最高约束」第 2 条，修法就是照上游：方向只认窗口/系统配置，组件区域只用来记宽度。

### 10.3 B-13：面板里的改动看不到即时反馈（已修，三轮；真因是 `.overlay()`）

**症状**：书架布局面板里点 `+`、切下拉、拨开关，数据都写进去了，界面纹丝不动；点「完成」也关不掉面板。

**第一轮（提交 `1c6dd95`）无效**：把三个行组件从「纯 `@Builder`」改成「`@Builder` 薄壳 + 独立 `@Component`」，数据经 `@Prop` 下发。构建通过，用户实测仍无反应。

**第二轮（提交 `b5824db`）也无效**：删掉薄壳，41 个调用点全部直接构造 `@Component`（Slider 12 / Switch 22 / Menu 8）。诊断实验当时读到「程序化改草稿 ⇒ 界面跟手、点 `+` ⇒ 无反应」，据此把真因判成「`@Builder` 按值形参不建立可观察依赖」。**这个判断只解释了「渲染能不能跟手」，没解释「点击为什么不触发」——而用户报的恰恰是后者。**

**第三轮真因（2026-11-29，最终定位）**：`LayoutSheetContent()` 的根节点挂了 `.overlay(this.TagContentDialogOverlay(), { align: Alignment.Center })`，而 `TagContentDialogOverlay()` 体内是 `if (this.showTagContentDialog)`。**`overlay` 即便 Builder 内容为空也会生成一个覆盖全屏的 overlay 节点，把面板内所有点击吃掉**——数据流一直是好的，断点在命中测试。

本仓库早有过这条教训，`entry/src/main/ets/pages/BookSourceEditPage.ets:661-663` 的注释原文：

> 源变量面板：必须放在 Stack 内条件渲染。原先用 `.overlay(this.VariablePanelBuilder())`，而 overlay 即便 Builder 内容为空也会生成一个覆盖全屏的 overlay 节点，把整页点击全部吃掉（表现为字段卡片、tab、按钮全部点不动）。

**修法（对齐上述既有教训）**：把 `LayoutSheetContent()` 的根节点从 `Column().overlay(…)` 改成 `Stack { Column() {…} this.TagContentDialogOverlay() }`，让那层浮层退回条件渲染：

```ts
Stack() {
  Column() {
    …原有全部内容…
  }.width('100%').height('100%').backgroundColor('#17181E')
  this.TagContentDialogOverlay()
}.width('100%').height('100%')
```

**验收（2026-11-29 上机，模拟器 1280×2832）**：`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 23 s 253 ms`。装包后开面板：

| 动作 | 修前 | 修后 |
| --- | --- | --- |
| 点 `+`（`[1112,1791][1238,1903]`） | 数值仍 `3`，诊断计数器不动 | 数值 `3 → 4`，诊断计数器 `L=0 → 1` |
| 连点两次 `+` | 无变化 | `4 → 5 → 6` |
| 点「完成」（`[1083,213][1238,326]`） | 面板不关 | 面板正常关闭（`submitLayout()` 首句 `showLayoutSheet = false` 生效） |

诊断代码（`layoutDebugTicks` / `localTicks` / 标题里的调试文本）已全部删除，`grep` 0 命中。

**前两轮为什么看起来「有证据」**：第二轮诊断只测了「代码改草稿 ⇒ 界面是否刷新」，那条链路本来就通（overlay 只吃点击、不影响渲染），于是把「跟手」误判成「修好了」；而「点击无反应」被归因到 `错误.txt` E-036 的「平台 `bindSheet` 不接收合成触摸注入」。**E-036 的结论是错的**：同一套 `uitest uiInput` 点击在修复后完全生效，说明注入本身没问题，是应用侧的 overlay 层吃掉了点击。E-036 已同步更正。


### 10.4 B-14：8 个下拉共用同一个开关，且打开面板不重置

`LayoutMenuRow`（原 `:3155-3178`，现 `:3173`）是布局面板里的下拉行：「标题 + 说明」在左、当前值文本在右。**修复前**值文本点击取反同一个共享布尔（原 `:3167`），并把它直接交给 `bindPopup`（原 `:3168`），`onStateChange` 再回写（原 `:3175`）。

**修复前**被共用的是 `@State layoutMenuVisible: boolean = false;`（原 `:285`）—— **全类只有一个**。而 `LayoutMenuRow` 在 `LayoutSheetContent` 里被调用 **8 次**：

| 调用点 | 行标题 | 当前值来源 |
| --- | --- | --- |
| `:3382` | 分组样式 | `layoutDraft.bookGroupStyle` |
| `:3391` | 文件夹布局模式·竖屏 | `layoutDraft.bookshelfFolderLayoutModePortrait` |
| `:3410` | 文件夹布局模式·横屏 | `layoutDraft.bookshelfFolderLayoutModeLandscape` |
| `:3429` | 文件夹列表样式 | `layoutDraft.bookshelfGroupListStyle` |
| `:3444` | 排序方式 | `layoutDraft.bookshelfSort` |
| `:3446` | 排序方向 | `layoutDraft.bookshelfSortOrder` |
| `:3452` | 布局模式 | `activeDraftLayoutMode()` |
| `:3462` | 网格样式 | `layoutDraft.bookshelfGridLayout` |

后果分两层：

1. **同时显示**：点任意一行的值文本，8 个 `bindPopup` 一起拿到 show=true。同一状态驱动多个弹层时，弹几个、叠几层不由代码决定。
2. **选项串行**：每个弹层的 `options / current / onPick` 是各自那次调用捕获的（`LayoutOptionsMenu`，原 `:3182-3190`），哪个弹层在最上层，用户点的选项就走它的 `onPick` —— **可能落到另一行**。

**修复前**的写点全集（`grep -n layoutMenuVisible`）：原 `:285` 声明、`:3174` 取反、`:3182` 回写、`:3194` 选项回调里置 false；`openLayoutSheet()`（原 `:3135-3143`）打开面板时不重置它。

**已修（2026-11-29）**：共享布尔换成按行的 `@State layoutMenuOpenKey: string = '';`（`:294`），`LayoutMenuRow` 增加首参 `openKey: string`（`:3173`），值文本点击 `:3186` 改成 `this.layoutMenuOpenKey = this.layoutMenuOpenKey === openKey ? '' : openKey;`，`bindPopup` 的 show 条件 `:3188` 改成 `this.layoutMenuOpenKey === openKey`，`onStateChange` `:3196` 改成 `if (!event.isVisible && this.layoutMenuOpenKey === openKey) { this.layoutMenuOpenKey = ''; }`，`LayoutOptionsMenu` 的 `onSelect` `:3209` 置空。八个调用点各传一个唯一串（用行标题）：`:3382`/`:3391`/`:3410`/`:3429`/`:3444`/`:3446`/`:3452`/`:3462`。`grep -rn layoutMenuVisible entry/src/main/ets/` 现 0 命中。

这一条对得上用户描述里的「其他行我没试」：只要点过一次别的行，弹层状态就串了。修复后每行独立，串行不再可能。

### 10.5 B-15：关面板不清弹层开关，下次打开弹层直接挂出来（已修）

`bindSheet` 的 `onDisappear`（原 `:4779`，现 `:4795`）一口气清 15 个赋值（14 个不同状态）：`showMoveGroupSheet`、`showGroupManager`、`showLayoutSheet`、`showLogSheet`、`showTagColorPage`、`showTagColorPicker`、`showRulePasteAuthorization`（重复写了一次）、`showTagRuleEdit`、`tagRuleMenuVisible`、`showAiAutoGroup`、`aiMoveMenuKey`、`showGroupEditor`、`showImportSheet`、`showExportSheet`。

**唯独没有 `layoutMenuVisible`。**（已修：现 `:4795` 的首个赋值就是 `this.layoutMenuOpenKey = '';`。）

链条：上次在面板里点过某个值文本（flag=true）→ 直接下滑收起面板、或点「完成」（`submitLayout()` 第一行就把 `showLayoutSheet = false`，`:3151`）→ sheet 收起，`onDisappear` 跑完，flag 仍是 true → 下次点「布局」打开面板 → 第一个 `LayoutMenuRow`（分组样式）一渲染就 `bindPopup(true)`，**8 个弹层同时以显示态挂出** → 它们在面板之上，点「完成」先落到弹层上。

修复后残留键在下次打开时被 `openLayoutSheet()`（`:3146`）与 `onDisappear`（`:4795`）双重清掉，且键与行绑定，即使残留也只影响那一行。

这是「连完成按钮都无法点了」**最可能**的解释。标注如下：

- **确定**：`onDisappear` 的清理列表里没有 `layoutMenuVisible`；`openLayoutSheet()` 也不重置它。（两处均已补。）
- **推断（未取证）**：残留的显示态弹层会盖住「完成」。这一点需要录屏或点击链日志才能钉死。

### 10.6 缺陷表

| 编号 | 严重度 | 类别 | 一句话 | 证据（文件:行号） |
| --- | --- | --- | --- | --- |
| B-12 | 高 | 方向判定 | 选择模式稳定变一行 7 本，根因是 Grid 的 onAreaChange 用组件自身宽高判横竖屏，一次误判长期保留 | **已修**（与 B-09 同一次改动）：原 `:4715-4718` 已删；`:2986`；`:2892-2904`；`model/BookshelfLayout.ets:187` `:210` |
| B-13 | 高 | 点击被吃 | 布局面板里点 `+`、切下拉、拨开关全无反应；点「完成」也关不掉面板 | **已修（三轮）**：真因不是数据流，是 `LayoutSheetContent()` 根节点挂的 `.overlay(this.TagContentDialogOverlay(), …)` —— **overlay 即便 Builder 内容为空也会生成覆盖全屏的节点，吃掉面板内所有点击**（本仓库 `BookSourceEditPage.ets:661-663` 早有同一条教训）。修法：根节点改 `Stack { Column() {…} this.TagContentDialogOverlay() }`，让浮层退回条件渲染。前两轮（`1c6dd95` 薄壳 + `@Component`、`b5824db` 41 个调用点直连）只解决了「渲染跟手」，没解决「点击触发」。见 10.3 |
| B-14 | 高 | 状态共用 | 8 个下拉行共用一个 `layoutMenuVisible`，点一行 8 个弹层同显，选项可能落到另一行 | **已修**：原 `:285`/`:3174`/`:3175`/`:3182`/`:3194` 已换成按行键 `:294`/`:3186`/`:3188`/`:3196`/`:3209`；调用点 `:3382` `:3391` `:3410` `:3429` `:3444` `:3446` `:3452` `:3462` |
| B-15 | 中 | 状态残留 | 关面板的 `onDisappear` 清了 14 个状态却不含 `layoutMenuVisible`，下次打开面板弹层直接挂出，挡住「完成」 | **已修**：`onDisappear` `:4795` 首项补清、`openLayoutSheet()` `:3146` 复位 |

没有一条能靠单测抓出来：B-12 是组件测量时机，B-13 是 ArkUI 刷新语义，B-14/B-15 是状态归属。**都属「静态比对最便宜」那类。**

### 10.7 方案

#### P1：先断开 B-14 / B-15 的开关耦合（改动最小，直击「点不动」）（已完成，2026-11-29）

三步，同一处状态：

1. `onDisappear`（原 `:4779`，现 `:4795`）的清理列表补上这一项，与已清的 14 个状态同一处、同一风格（**不要只在新写的地方补，要读现有那 15 个赋值的位置一起改**）。**已落**：写成 `this.layoutMenuOpenKey = '';` 放在 15 个赋值最前。
2. `openLayoutSheet()`（原 `:3135-3143`，现 `:3136-3146`）开头补一次复位，与「打开面板即干净态」一致。**已落**：`:3146` `this.layoutMenuOpenKey = '';`。
3. 把共用一个布尔改成按行独立：`@State layoutMenuVisible: boolean` 换成 `@State layoutMenuOpenKey: string = ''`，`LayoutMenuRow` 增加 `openKey: string` 参数，值文本点击改成 `this.layoutMenuOpenKey = this.layoutMenuOpenKey === this.openKey ? '' : this.openKey;`，`bindPopup` 的 show 条件改成 `this.layoutMenuOpenKey === this.openKey`，`onStateChange` 里 `if (!isVisible && this.layoutMenuOpenKey === this.openKey) { this.layoutMenuOpenKey = ''; }`。8 个调用点各给一个唯一字符串（可直接用行标题）。**已落**：`:294` 声明、`:3173` 首参、`:3186` 点击、`:3188` show 条件、`:3196` 回写、`:3209` 选项回调；八个调用点 key 全用行标题（`:3382`/`:3391`/`:3410`/`:3429`/`:3444`/`:3446`/`:3452`/`:3462`）。

第 3 步的验收：随便点两行，任何时刻只有当前那行弹层可见；点第一行的选项后，落到的是第一行的字段。**这一条同时把 B-14 的「选项串行」和 B-15 的「残留」一起关掉**，因为残留的键在下次打开时会被第 2 步清掉。

**本轮状态**：三步代码全部落盘，`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 24 s 61 ms`；`grep -rn layoutMenuVisible entry/src/main/ets/` 0 命中。**未上机**：没有点两行验证弹层互斥，也没有验证「完成」不再被挡。

更彻底的做法是把 `LayoutMenuRow` 改成独立 `@Component`（带自己的 `@State`），但那要连 `LayoutOptionsMenu` 一起搬，属 P2 范围，先不做。

#### P2：先验证 B-13 的成因，再决定修法（已完成三轮，2026-11-29；真因是 `.overlay()`）

**第一轮结论作废**：当时判「`@Builder` 按值传参不触发更新」，落码成「`@Builder` 薄壳 + 独立 `@Component`」，构建通过但**用户实测仍无反应**。

**第二轮结论（诊断实验定性）**：判据仍落在第 2 条，但**修法必须更深一层** —— 不是「行组件是不是 `@Component`」，而是**调用点还在用 `@Builder` 传值**。四组读数（详见 10.3 表格）：父 `@State` 变化确实让 `LayoutSheetContent()` 重跑（标题计数 `#2 → #4`），但 `@Builder` 薄壳的形参 `value` 拿到的仍是旧值；把一处改成直接构造 `@Component` 后同一实验数值就跟手了。⇒ **最终修法是删掉薄壳、41 个调用点全部直接构造 `@Component`。**

以下保留原验证步骤与两条修法，供复核。验证分两种，任选一种（都不需要改代码）：

1. **只读观察**：打开面板，点「网格列数」那行的 `+`，看数值文本是否 +1；再看「排序方式」那行的值文本是否跟着变。数值不动 ⇒ B-13 成立。
2. **加日志**：在 `updateLayoutDraft`（`:3145-3149`）和 `LayoutSheetContent` 的 `Scroll` 里各打一条 `hilog`，看草稿对象是否真的换了、builder 是否重跑。

确认成因后对照修：

- **若成因是 `bindSheet` builder 不刷新**：把面板内容抽成独立 `@Component`（例如 `BookshelfLayoutSheet`），状态用 `@Link layoutDraft` 传入。这是正路，也是上游的形状 —— 上游 `BackupConfigSheet` / 各 `*Sheet` 都是独立 composable（`/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/config/` 下的 `*Sheets.kt`），不是把内容塞在调用处的 lambda 里。
- **若成因是 `@Builder` 按值传参**：把 `LayoutSliderRow` / `LayoutMenuRow` 的状态参数从 `number` 改成对象（例如直接传 `layoutDraft` 与字段名），或把它们改成独立 `@Component`。**不要用「把 value 包一层再解构」的方法蒙，那不改语义。**

#### P3：B-12 与第九节的 P1 是同一次改动（已完成，2026-11-29）

删原 `:4715-4718` 那四行（`if (Number.isFinite(width) && Number.isFinite(height))` 整块，含判方向与赋值），`onAreaChange` 现为 `:4710-4727`，只留宽度记录。方向交给 `:590`（窗口矩形）与 `:593`（`windowSizeChange`）。

这一步**必须与 9.8 的 P1 一起做、一起提交**，因为它们是同一个缺陷（B-09）的同一行，分两次改会留下「第一次改了宽度、方向还是老的」的中间态。验收：竖屏进入选择模式不再变七列；横屏旋转后仍是七列（说明 `:586`/`:589` 这条链还在工作）。

**不许**顺手补 `Math.min` 把封面宽度钳回格子宽 —— 那是上游没有的约束（9.8 已说明）。

### 10.8 复核命令

```bash
# 1. 确认 isLandscape 只有三个写点
grep -rn 'isLandscape\s*=' entry/src/main/ets

# 2. 读 Grid 的 onAreaChange 全文（B-12 的修复点是 :4714-4718）
sed -n '4700,4730p' entry/src/main/ets/pages/BookshelfPage.ets

# 3. 确认 layoutMenuVisible 只有四个写点、且 onDisappear 不含它
grep -n 'layoutMenuVisible' entry/src/main/ets/pages/BookshelfPage.ets
sed -n '4766,4796p' entry/src/main/ets/pages/BookshelfPage.ets

# 4. 数 LayoutMenuRow 的调用点（应为 8 个）
grep -n 'LayoutMenuRow(' entry/src/main/ets/pages/BookshelfPage.ets

# 5. 看「网格列数」到底是滑块还是下拉（应为 LayoutSliderRow 薄壳 + BookshelfLayoutSliderRow 组件）
sed -n '3231,3260p' entry/src/main/ets/pages/BookshelfPage.ets
grep -n 'struct BookshelfLayoutSliderRow' entry/src/main/ets/pages/BookshelfPage.ets

# 6. 上游方向读法
grep -n 'LocalConfiguration\|ORIENTATION_LANDSCAPE' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt
```

### 10.9 没做的

- **没上机**。用户 2026-11-27 11:49 明确要求不上模拟器（有别的对话在用），本轮全程纯静态。
- **B-13 三轮落码，第三轮才修对，前两轮的判断是错的**。第一轮（`1c6dd95`）改行组件层无效；第二轮（`b5824db`）删掉三个 `@Builder` 薄壳、41 个调用点直接构造 `@Component`，并用「代码延迟改草稿看界面是否跟随」上机验证通过（网格列数 `3 → 7`）——**但那只证明了渲染链是通的，没解决用户报的「点了没反应」**。第三轮定位到真因：`LayoutSheetContent()` 根节点的 `.overlay(this.TagContentDialogOverlay(), …)` 在内容为空时仍生成覆盖全屏的节点吃掉所有点击，改成 `Stack` 内条件渲染后，`+` 与「完成」上机实测均生效。B-12 / B-14 / B-15 的改动见各自小节。
- **B-12 误判值没能钉死**。`height` 报 0 还是中间帧小值，静态读不出，靠 10.8 第 2 条加日志或录屏才能定。
- **曾经的「平台限制」结论是错的，已作废**。第二轮结束时把「面板内所有控件零响应」判成「平台的 `bindSheet` 半模态内容层不接收合成触摸注入」，并记进了 `N:\HarmonyProjects\错误.txt` 的 E-036。第三轮修掉 `.overlay()` 之后，**同一套 `uitest uiInput` 点击完全生效**（`+` 数值 `3→4`、连点 `4→5→6`、「完成」正常关面板），说明注入本身没问题，是应用侧那层空 overlay 吃掉了点击。E-036 已同步更正为「应用侧 `.overlay()` 空态拦截，已修复」。
  - 当时被当成「平台限制」证据的现象，现在的解释：`uitest uiInput click` 确实发出了、也确实落到了 `SheetPage` 上，但被 overlay 节点先命中并吞掉，所以既没有视觉变化也没有状态变化 —— 与「注入没到达」在外部观测上完全一样。`uitest uiInput help` 没有 `windowId`、`SheetPage` 的 `hitTestBehavior` 是 `Default`，这两条都不足以排除应用侧浮层，当时的推理跳步了。
- **教训**：面板/弹层里「点击完全无反应」时，先查有没有 `.overlay()`（即便内容是条件渲染也要查），再怀疑平台。本仓库 `BookSourceEditPage.ets:661-663` 已经把这条坑写在注释里了，只是当时没去读它 —— **用户提示「看看其他浮窗是怎么实现的」直接指向了答案**。

- **B-15 的「弹层盖住完成」属推断**。`onDisappear` 漏清是确定的，但「残留弹层会拦截点击」没有取证。
- **没核并发会话是否已改这几处**。本轮查到 `BookshelfPage.ets` 不在 `git status` 里、无未暂存改动，但提交前应再看一次。

---

## 十一、书架下拉刷新后标题消失（B-17 ~ B-19）

### 11.1 现象与排除

用户原话（2026-11-27 11:58）：

> 还有一个稳定复现的bug，书架页面下拉刷新标题会消失，再次刷新有几率会重新出现
> 是页面标题啊

即**顶栏那个页面标题**（书架页是「书架」或当前分组名），不是书卡上的书名。

排除掉的（已核对，不是这些原因）：

- **不是 `collapsedHeader` 折叠**。折叠只由 Grid `onScroll` 驱动（`:4720-4733`，`yOffset > 70` 收、`< 24` 展），下拉时 Refresh 接管手势、Grid 不滚，`onScroll` 不触发。而且折叠后展开行高度归零、折叠行仍显示小标题（`TopBar.ets` 的 `titleLine` 两处共用），用户会看到「变小」而不是「消失」。
- **不是 `bookshelfTitle()` 返回空串**。加载态它返回 `'加载中…'`（`:751-753`，照上游 `BookshelfScreen.kt:1355-1359` 抄的），其余分支全部有回落 `'书架'`。
- **不是文字颜色被主题改成背景色**。`titleLine` 两处都用 `this.themeColorTextPrimary`，与其余 19 页共用。

### 11.2 链路：四步，只有一条能产生「完全看不见」

以下是**修复前**的链路，保留作依据：

1. 下拉松手 → `Refresh.onRefreshing`（`:4736`）→ `handlePullRefresh()`（`:718-726`）→ `await this.onPullRefresh(this.activeFilter())`。
2. Index 侧的 `refreshBookshelfFromPull`（`Index.ets:10505-10517`）：`this.bookshelfLoading = true;` → `await this.refreshAllToc(target);` → `finally { this.bookshelfLoading = false; }`。
3. BookshelfPage 侧 `@Prop @Watch('onBookshelfLoadingChanged') bookshelfLoading`（`:261`）→ `onBookshelfLoadingChanged()`（`:537-539`），修复前是 `this.titleRevealStep = this.bookshelfLoading ? 0 : 999;`。
4. `AppTopBar` 收到 `titleRevealStep: 0`（`:4223`），走 `TopBar.ets:125` 的 `titleRevealStep < 999` 分支。

旧实现（修复前，`entry/src/main/ets/components/TopBar.ets:125-140`）：

```typescript
if (this.titleRevealStep < 999) {
  Row() {
    ForEach(Array.from(this.title), (ch: string, index: number) => {
      Text(ch)
        .opacity(index < this.titleRevealStep ? 1 : 0)
        .animation({ duration: 160, delay: index * 24, curve: Curve.EaseOut })
    }, (ch: string, index: number) => `reveal_${index}_${ch}`)
  }.clip(true)
} else {
  Text(this.title).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
}
```

`titleRevealStep = 0` ⇒ 每个字的 `index < 0` 恒假 ⇒ **整串 opacity 0**。`Row` 仍占位（`Text` 有字号高度），所以不是「标题被挪走」，是**透明**。

这是全链路里唯一能造成「页面上完全看不到标题」的环节。所以现象成立的最小条件就一句：**`titleRevealStep` 停在 0。**

### 11.3 B-17（已修）：把「加载态」和「逐字进度」拆成两件事

**修法**：把「进度数值」换成布尔 `titleCharMode`，语义与上游 `useCharMode` 一一对应 —— 它只决定「用逐字渲染还是整段渲染」，不决定字符亮不亮。

- `entry/src/main/ets/components/TopBar.ets:109` `@Prop titleCharMode: boolean = false;`（原 `@Prop titleRevealStep: number = 999;`）。
- `TopBar.ets:140` `if (this.titleCharMode) {`；逐字分支（`:142-152`）改成字符**始终可见、只做位移进出场**：

```typescript
ForEach(Array.from(this.title), (ch: string, index: number) => {
  Text(ch)
    .fontSize(fontSize)
    .fontWeight(FontWeight.Medium)
    .fontColor(this.themeColorTextPrimary)
    .transition(TransitionEffect.asymmetric(
      TransitionEffect.translate({ y: fontSize }),
      TransitionEffect.translate({ y: -fontSize }),
    ).animation({ duration: 160, delay: index * 24, curve: Curve.EaseOut }))
}, (ch: string, index: number) => `reveal_${index}_${ch}`)
```

外层 `Row` 仍 `.clip(true)`，整行切换另加一层 `TransitionEffect.OPACITY.animation({ duration: 200, curve: Curve.EaseInOut })`。**位移只决定进出场方向，不决定字符在不在** —— 这正是上游 `AnimatedText.kt:63-84` 的 `AnimatedContent(slideInVertically / slideOutVertically)` 语义。

- `entry/src/main/ets/pages/BookshelfPage.ets:273` `@State titleCharMode: boolean = false;`（原 `@State titleRevealStep: number = 999;`）；三个写点全部改成布尔：`:530`（`onBookshelfDataDirty` 内，`if (!this.bookshelfLoading) { this.titleCharMode = false; }`）、`:538`（`onBookshelfLoadingChanged` 内，`this.titleCharMode = this.bookshelfLoading;`）、`:569`（`aboutToAppear` 内，`if (this.bookshelfLoading) { this.titleCharMode = true; }`）。
- 传参 `:4223` `titleCharMode: this.titleCharMode,`（原 `titleRevealStep: 0`）。

**为什么这样才对**：加载态现在只让标题「逐字滑入」，字符从第一帧就在，标题文本同时是 `'加载中…'`（`:751-753`）⇒ 加载期间用户看到的是「加载中…」四个字逐个滑入，而不是空白。

上游依据：`AnimatedText.kt:63-84` 每个字符是一个 `AnimatedContent`，进入时 `slideInVertically(initialOffsetY = { it })` 从下往上滑入，**没有任何「透明度 0」的状态**；`BookshelfScreen.kt:1355-1361` 的 `useCharMode = uiState.isLoading` 只切换渲染方式，标题文本本身在加载时是 `stringResource(R.string.loading)`。本地原实现把「进度」当成「可见数量」，起点 0 = 全灭，与上游的起点（字符已在、只是还没滑到位）在语义上正相反。

### 11.3.1 为什么「有几率」回来

`bookshelfLoading` 的三组写点全部是「置 true + finally 置 false」：

| 位置 | 场景 | 结构 |
| --- | --- | --- |
| `Index.ets:1412/1414` | 启动恢复 | `true` → `restoreImportedBooks(context).finally(() => false)` |
| `Index.ets:10511/10515` | 书架下拉刷新 | `true` → `try await refreshAllToc` → `finally false` |
| `Index.ets:10532/10537` | 首页下拉刷新 | `true` → `try await …(两步)` → `finally false` |

三处都成对，**所以「永远不回来」不存在**（除非 finally 没跑，而 `finally` 保底）。那「有几率」只能是**回来的时间不可预测，长到用户以为它不会回来了**。两个机制都能做到，静态分不出哪条为主：

1. **刷新耗时不可控**（B-19，见 11.5）：`refreshAllToc` 逐本串行，每本要整本同步读文件、试规则库、流式切章。一本书几十 MB 就是数秒到数十秒，一个书架十几本就可能是分钟级。这段时间标题一直是「加载中…」逐字滑入 —— 修复后不再是空白，但仍不是稳定态。
2. **并发刷新把 true / false 交错**（B-18，见 11.4）：`onPullRefresh` 接线漏了 return，`pullRefreshing` 立刻复位，守卫失效 ⇒ 可以反复下拉叠多次刷新。修复后守卫恢复，这条不再成立。

### 11.4 B-18（已修）：`onPullRefresh` 接线补上 return

修复前 `entry/src/main/ets/pages/Index.ets:13949`：

```typescript
onPullRefresh: (groupName: string) => { this.refreshBookshelfFromPull(groupName); },
```

花括号函数体、**没有 `return`** ⇒ 返回 `void`。而 `BookshelfPage.handlePullRefresh()`（`:718-726`）是：

```typescript
private async handlePullRefresh(): Promise<void> {
  if (this.pullRefreshing) { return; }
  this.pullRefreshing = true;
  try {
    await this.onPullRefresh(this.activeFilter());
  } finally {
    this.pullRefreshing = false;
  }
}
```

`await undefined` 立即完成 ⇒ `pullRefreshing` 在**真正的刷新还没开始跑完时就回到 false**。后果两条：`PullRefreshIndicator`（`:734`，`refreshing: this.pullRefreshing` 在 `:736`，第二处 `:4398`）立刻停转 —— 用户看到刷新结束，但标题仍不在稳定态；`if (this.pullRefreshing) { return; }` 这道守卫形同虚设 ⇒ 连续下拉可以叠多个 `refreshBookshelfFromPull`，多个 `bookshelfLoading = true/false` 交错。

**修法**：`Index.ets:14351` 改成与首页同形（首页在 `:14312`）：

```typescript
onPullRefresh: (groupName: string) => this.refreshBookshelfFromPull(groupName),
```

同时 `BookshelfPage.ets:469` 的回调签名从 `(groupName: string) => void` 改成 `(groupName: string) => Promise<void>`（`:466` 的注释写明「必须返回 Promise——`handlePullRefresh()` 要 await 它才停指示器、才释放守卫」）。

### 11.5 B-19（已修）：刷新一次串行读完全部本地 TXT，默认不限本数

`Index.ets:10421-10470` 的 `refreshAllToc`：只处理 `isLocal && format === 'txt'` 的书，**`for` 循环（`:10437`）逐本串行 `await`**，每本走 `BookRepository.refreshToc`（`entry/src/main/ets/data/BookRepository.ets:3187`，调用在 `:10447`）：

```typescript
const content = BookRepository.readTextFile(book.contentPath, book.charset);   // 整本同步读
const chapterRule = forcedRule.trim().length > 0 ? … : BookRepository.resolveChapterRule(undefined, content);  // 规则库逐条试
const split = await BookRepository.splitChaptersStreaming(...);                 // 流式切章
```

⇒ 单本 = 整本读入 + 规则试跑 + 切章；整批 = **逐本串行**累加（不是并发），没有超时。本数上限由 `bookshelfRefreshingLimit` 控制（消费点 `Index.ets:10506` 取值、`:10509` 截断），**默认值 0 表示不限制**（`model/BookshelfLayout.ets:87-88` 注释、`:221` 初始值），所以开箱状态下就是「全部本地 TXT 一本接一本读完」。真正的并发能力另有一套：`data/TocRefreshQueue.ets:30-34` 用 `Math.min(9, updateSearchThreads)`，只服务在线书源目录刷新，不走这条本地批量路径。

对比上游：`HomepageViewModel.kt:648-663` 的 `onRefresh()` 是「取消在途加载、重新拉一遍模块」，有 `isRefreshing` 状态与进度提示；上游书架页面加载期间顶栏显示「加载中…」文字（`BookshelfScreen.kt:1355-1359`）。

**已修（2026-11-29）：把「在线书源」这一路接到并发池，本地 TXT 保持串行。**

分工按上游来：上游 `BookshelfViewModel.kt:1175` 的 `enqueueTocUpdate` 用
`books.filter { !it.isLocal && it.canUpdate }` 选候选 —— **本地书根本不进书架批量刷新的并发池**，
本地书的目录重算在书详情页 `BookInfoViewModel.kt:1330-1350` 的 `loadChapter` 的
`if (book.isLocal)` 分支里。所以 `refreshAllToc` 处理本地 TXT 这件事本身没错（它是本地独有的
「重新识别本地 TXT 目录」入口），错的是**在线书源也被它串行拖着走**。

落码三处（`entry/src/main/ets/pages/Index.ets`）：

1. `refreshBookshelfFromPull` 先按上游口径挑在线书（`!book.isLocal && book.canUpdate !== false`，
   `contentPath` 非空），交给 `TocRefreshQueue.add(urls, (bookUrl: string) => this.refreshOnlineToc(context, bookUrl))`
   —— 并发度取 `CacheSettingsRepository.get().updateSearchThreads`（默认 16，与上游
   `BookshelfViewModel.kt:160-161` 的 `threadCount` 同名同义同默认值），上限 9（上游
   `AppConst.MAX_THREAD`）。
2. 本地 TXT 仍走 `refreshAllToc(target)` 串行；但加了一道判据：`target` 里一本本地 TXT 都没有时
   **不调** `refreshAllToc`，否则它会误弹「书架里没有可更新目录的本地 TXT」。
3. 收尾新增 `waitTocQueueIdle()`，等 `TocRefreshQueue.isRunning() === false &&
   TocRefreshQueue.pendingCount() === 0` 才落 `bookshelfLoading = false` —— 对齐上游
   `BookshelfViewModel.kt:1274-1281` 的 `completeRefreshIfIdle`「三空才收 `isRefreshingFlow`」。
   队列没有「跑完通知」，只能 120ms 短轮询；**上限 60 秒兜底**，因为本地没有上游那套 Job
   取消语义，单本卡在网络上时不能让下拉指示器永远转下去（这是有意的降级，已在函数注释里写明）。

验收：`BUILD SUCCESSFUL in 20 s 18 ms`。**未上机**（没有在真实书架上下拉并观察在线书源是否
真的并行、指示器是否等到队列空）。

### 11.6 缺陷表

| 编号 | 严重度 | 类别 | 一句话 | 证据（文件:行号） |
| --- | --- | --- | --- | --- |
| B-17 | 高 | 语义错位 | **已修**：加载态曾把标题逐字进度置 0，而 0 在本地等于全透明；改为布尔 `titleCharMode` 后字符始终可见、只做位移进出场 | `BookshelfPage.ets:273`、`:530`、`:538`、`:569`、`:751-753`、`:4223`；`TopBar.ets:109`、`:140`、`:142-152`；上游 `AnimatedText.kt:63-84`、`BookshelfScreen.kt:1355-1361` |
| B-18 | 高 | 接线错误 | **已修**：书架 `onPullRefresh` 曾漏 return，`await` 立刻返回，刷新指示器提前停转、`pullRefreshing` 守卫失效 | `Index.ets:14351`（对照 `:14312`）；`BookshelfPage.ets:469`、`:718-726`、`:734`、`:736`、`:4398` |
| B-19 | 中 | 性能与反馈 | **已修**：在线书源改走 `TocRefreshQueue` 并发池（上游 `!it.isLocal` 口径），本地 TXT 仍串行；收尾等队列空才收指示器（上游 `completeRefreshIfIdle` 三空才收） | `Index.ets:10421-10470`、`:10437`、`:10447`、`:10506`、`:10509`；`data/BookRepository.ets:3187`；`model/BookshelfLayout.ets:221` |

三条的关系：**B-17 是「为什么看得见消失」，B-18 与 B-19 是「为什么消失得久、且没有任何提示」**。**三条全部已修**（见 11.7）。

### 11.7 实际修法（B-17 / B-18 / B-19 全部已落）

#### 已落：B-17 换成布尔 `titleCharMode`（对齐上游 `useCharMode`）

见 11.3。这一步同时处理了 `aboutToAppear()`（`:561`）里的 `if (this.bookshelfLoading) { this.titleCharMode = true; }`（`:569`），所以首帧也不会空白。

验收：下拉刷新，标题**立刻显示「加载中…」并逐字滑入**，不再是空白；刷新结束后变回「书架」或分组名。连刷多次，任何时刻都能看到其中一个。

#### 已落：B-18 补上 return（一行，守卫随之恢复）

见 11.4。

验收：下拉刷新时指示器**一直转到真正结束**；刷新期间连续下拉不会叠出第二次（`pullRefreshing` 守卫生效）。

**注意**：这一条会让「刷新看起来更久」——因为指示器不再提前停。这是修对了的表现，不是新问题。

#### 已落：B-19 在线书源走并发池，本地 TXT 保持串行

见 11.5 末段（落码三处与验收）。判据：

- `refreshBookshelfFromPull` 里出现 `TocRefreshQueue.add(`，且候选集与上游同口径
  （`!book.isLocal && book.canUpdate !== false`）。
- 收尾出现 `waitTocQueueIdle()`，条件是 `isRunning() === false && pendingCount() === 0`。
- `refreshAllToc` 的 `for` 串行结构**没有**被改成并发（本地 TXT 本就不该进池）。

原「三个方向」的处置：方向 1（限并发）由并发池接管，`bookshelfRefreshingLimit` 的
`take(limit)` 仍在（`Index.ets:10509`），默认值 0 保持不动（上游 `BookshelfViewModel.kt:1113`
也是 `if (limit > 0) books.take(limit) else books`）；方向 2（给单本加超时）未做 ——
`readTextFile` 是同步的，超时管不到它，包 `Promise.race` 也只是治标；方向 3（只刷当前分组）
本来就有（`groupName` 过滤）。

#### 不建议

- **不建议把「逐字模式」再退回按索引点亮的写法**：那个写法的起点必然是「全灭」，与上游语义相反。
- **不建议在 `onBookshelfDataDirty()`（`:527-531`）里额外强刷**：那条路径在加载期间本来就不该动标题，加了只会在数据先到时闪一下。
- **不建议改 `TopBar.titleLine` 的动画参数**（`delay: index * 24`、`duration: 160`）：那套参数本身没错，错的是旧实现拿它当可见性开关。

### 11.8 复核命令

```bash
# 1. 逐字模式的写点（改完应全是布尔，无 titleRevealStep 残留）
grep -n 'titleCharMode\|titleRevealStep' entry/src/main/ets/pages/BookshelfPage.ets entry/src/main/ets/components/TopBar.ets

# 2. 加载态怎么进到页面（@Prop + @Watch）
grep -n 'bookshelfLoading' entry/src/main/ets/pages/Index.ets entry/src/main/ets/pages/BookshelfPage.ets

# 3. 书架下拉接线（应与 :14312 同形，无花括号）
sed -n '14300,14360p' entry/src/main/ets/pages/Index.ets

# 4. 刷新本体（逐本串行 + 整本同步读）
sed -n '10400,10470p' entry/src/main/ets/pages/Index.ets
grep -n 'readTextFile\|resolveChapterRule\|splitChaptersStreaming' entry/src/main/ets/data/BookRepository.ets | head

# 5. 上游的逐字模式与加载标题
sed -n '60,90p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/text/AnimatedText.kt
sed -n '1350,1365p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt
```

### 11.9 没做的

- **尝试上机验收但受阻：合成手势无法触发书架页的 `Refresh`（平台限制）。** 试过六种注入组合，**连下拉指示器都没出现**，五张截图字节数完全相同（89,575 / 89,532）：
  - `uitest uiInput swipe 640 700 640 1900 600`、`swipe 640 500 640 2100 800`、`swipe 640 400 640 2400 1500`（超慢速）、`drag 640 500 640 2000 2000`；
  - `uinput -T -g 640 500 640 2000 800 2000`（真触摸拖拽，按下 800ms / 总 2000ms，输出 `pressTimems:800` / `totalTimeMs:2000`）；
  - `uinput -T -d 640 500` + `uinput -T -m 640 500 640 2000 -k 4000`（按住保持 4 秒，按住期间截图仍是同一帧）。
  - **对照实验**：同样的 `swipe 640 600 640 2000 700` 打在首页（`HomePage` 的 `Refresh`）上，前后截图字节数也完全相同（136,545）⇒ 不是书架页特有的问题，而是**整个平台的 `Refresh` 下拉手势都不响应合成触摸注入**。
  - ⇒ B-17 / B-18 / B-19 的**用户可见效果只能在真机上人工下拉验收**，本轮无法完成。代码级证据见下条。
- **代码级证据齐全（静态 + 构建）**：B-17 `TopBar.ets:109 @Prop titleCharMode: boolean = false;`（原 `titleRevealStep: number = 999`）+ `:140 if (this.titleCharMode)`，逐字分支改成 `TransitionEffect.asymmetric(translate)` ⇒ 字符**全程可见**、只是滑入，不再有「`index < 0` 恒假导致整串透明」这条路径；B-18 `Index.ets:14351 onPullRefresh: (groupName: string) => this.refreshBookshelfFromPull(groupName),` 已无花括号，`BookshelfPage.ets:469` 的回调签名已是 `(groupName: string) => Promise<void>`；B-19 已落码（`refreshBookshelfFromPull` 把在线书源交 `TocRefreshQueue`，`waitTocQueueIdle()` 等队列空闲，本地 TXT 保持串行）。构建 `BUILD SUCCESSFUL`。
- **「只改了 B-17 与 B-18」这条已过时**：B-19 已在后续批次落码并提交（`ccc4e38`）。
- **没测出刷新一次实际要多久**。B-19 只给了「逐本串行 + 整本同步读 + 无超时」这个结构性事实，没有一本书的耗时，也没有书架总本数。
- **没确定「有几率」的主因**。11.3.1 给了两条候选（耗时不可控 / 并发交错），静态分不出哪条为主；要定需在 `refreshBookshelfFromPull` 的 true 与 finally 各打一条 hilog 比对时间戳。B-18 修掉后第 2 条候选已不成立，剩下第 1 条。
- **并发池已接入（B-19 落码）**。`refreshBookshelfFromPull` 现在把「在线书源」交 `TocRefreshQueue.add(...)`，再用 `waitTocQueueIdle()`（60 秒 deadline、120ms 轮询）等队列空闲才收 `bookshelfLoading`；本地 TXT 仍走 `refreshAllToc` 串行 —— 因为上游 `BookshelfViewModel.kt:1175` 的 `filter { !it.isLocal && it.canUpdate }` 明确把本地书排除在书架批量刷新的并发池之外。**这条接入本身也没上机验证**（同样受 `Refresh` 手势限制）。
- **没上机验证标题观感**。「加载中…」逐字滑入的实际效果、以及 `Row.clip(true)` 与 `translate` 配合会不会在首帧露边，只有构建通过，没有截图。
---
