# Bug 表

> 核查对象：`entry/src/main/ets/pages/ReaderSettingsPage.ets` 的参数缺口，以及「阅读界面」四个挂载点的传参一致性。
> 核查时间：2026-11-27。基线：`entry/src/main/ets/pages/Index.ets` 17,302 行、`ReaderSettingsPage.ets` 5,371 行（工作区有并发改动未提交，行号以当日工作区为准）。
> 一句话结论：**上一轮报的「缺 17 个参数」不成立**，那 17 个键只在「内嵌 Tiny 形态」渲染，三处应用级入口不渲染它们，缺传无害。真正的问题不是缺键，是四个挂载点各自手写 300+ 行传参、没有单一事实源，已经漂移出 19 个不一致键。

> 本文分两部分：第一至七节是阅读设置的参数缺口（B-01 ~ B-05）；第八节是滚动阅读的章末回弹（B-06 ~ B-08，2026-11-27 追加）。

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

- **15286** `profileSubpage === ProfileRoute.APP_READ_SETTINGS` —— 应用级（`:15575` 传 `asSheet: false`）
- **15815** profileSubpage 链 `else` 兜底 —— 应用级（`:16094` 传 `asSheet: false`）
- **16133** 外层 `else` 内再一层 `else` 兜底 —— 应用级（`:16406` 传 `asSheet: false`）
- **16565** `@Builder private readerSettingsSlot()`（阅读页内嵌）—— 内嵌形态（`:16854` 传 `embedded: true`）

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
| 15286 | `APP_READ_SETTINGS` | 应用级 | 322 | 2 | `embedded`（未传默认 false）、`openBottomActionConfigOnAppear` | 正确；但多传了 10 个应用级不渲染的底栏键（见 B-03） |
| 15815 | profileSubpage 链 `else` | 应用级 | 312 | 12 | `embedded` + 底栏 6 + 回调 5 | 正确（底栏键应用级不渲染） |
| 16133 | 内层 `else` 兜底 | 应用级 | 306 | 18 | 上列 12 + 动效 6 | 当前正确，但见 B-04 |
| 16565 | `readerSettingsSlot()` | 内嵌 | 323 | 1 | `asSheet`（未传默认 false） | 正确 |

键按传参处数的分布（324 个键）：**305 个四处都传 / 7 个传三处 / 10 个传两处 / 2 个只传一处**。

19 个不一致键的全清单：

- 只传 1 处（2 个）：`embedded`、`openBottomActionConfigOnAppear` —— 都只在 16565（内嵌形态），**正确**。
- 传 2 处（10 个）：`bottomIconStyle`、`bottomItemsPerRow`、`bottomRowCount`、`bottomActions`、`topActions`、`onBottomIconStyleChange`、`onBottomItemsPerRowChange`、`onBottomRowCountChange`、`onBottomActionsChange`、`onTopActionsChange` —— 都在 15286 与 16565，**15286 这一侧是多余的**。
- 传 3 处（7 个）：`asSheet`（15286/15815/16133，三处都显式写 `false`，与默认值相同，等于没写）、动效 6 个（15286/15815/16565，**16133 没传**）。

## 四、缺陷表

等级定义：**高**＝用户可见的功能错误或崩溃；**中**＝潜在错误，或下一次同类改动必然踩的维护风险；**低**＝代码卫生与阅读成本。

| 编号 | 等级 | 类别 | 位置 | 现象 | 影响 | 根因 |
| --- | --- | --- | --- | --- | --- | --- |
| B-01 | 中 | 一致性 | `Index.ets` 四处挂载（15286 / 15815 / 16133 / 16565） | 同一组件四种形态，传参分别手写 322 / 312 / 306 / 323 行，并集 324，只有 305 个键四处一致 | 每新增一个 `@Prop` 都要人工补 4 处；本轮已实测漂移出 19 个不一致键。漂移一次不报错，只在某个入口显示默认值 | 没有参数对象、没有单一构造点；四个调用点是复制粘贴演化的 |
| B-02 | 中 | 死分支 | `ReaderSettingsPage.ets:4696`–`:4735` | `else if (this.asSheet)` 形态全仓 **0 个调用者**（`grep -rn 'asSheet: true' entry/src/main/ets/` 空），但分支本体 40 行、5 个子浮层挂载、`asSheet` 在 100+ 处条件渲染里仍被引用 | 读代码的人会以为存在第三种形态；新增改动要同时照顾一个永远不渲染的分支 | 形态从「底部弹层」改成「页内内嵌」时只改了调用点，没删分支 |
| B-03 | 低 | 冗余传参 | `Index.ets:15286`（166 个键里 10 个是底栏组） | 应用级入口传了 10 个只在 Tiny 页签渲染的底栏键，`aboutToAppear`（`ReaderSettingsPage.ets:566`）因此每次都执行 `draftBottomActions = this.bottomActions.map(...)` 做一次无用的数组重建 | 每次打开「阅读界面」多做一次 20 项量级的 `map` + 对象拷贝；无用户可见影响 | 从内嵌形态的调用点复制而来，只删了 `openBottomActionConfigOnAppear` 一个 |
| B-04 | 低 | 潜在错误 | `Index.ets:16133` vs `:15815` | 两个入口都是应用级 `else` 兜底、渲染同一个页面，传参却差 6 个动效键（312 vs 306） | 当前不可达（应用级无翻页动效项）。一旦应用级新增「翻页动画」项，走 16133 会显示默认「覆盖 / 适中」、回调是空函数、退出重进回默认 | 同 B-01：三份同形传参各自演化 |
| B-05 | 低 | 冗余挂载 | `ReaderSettingsPage.ets:4741`–`:4760`（应用级分支） | 三个形态各挂 5 个子浮层；应用级只有 `detailSheet`（3 个标题）与 `colorPickerSheet` 可达，`bottomActionConfigurationSheet` / `topActionConfigurationSheet` / `ReaderHighlightRuleSheet` 三个不可达 | 应用级页面多三个永不显示的浮层树；无功能影响 | 三分支复制粘贴了同一段子浮层挂载 |

## 五、解决方案

### 5.1 P1：先装护栏（当天可做，不改组件结构）

新增 `scripts/settings-mount-check.py`：对每个 `.ets` 里被 **2 处以上**挂载的 `struct`，收集 `@Prop` 名集与每个挂载点的顶层 `key:` 集，报三类：

1. **并集内某处缺**（warning）—— 本轮 19 条就会被它一次列出；
2. **显式传了与默认值相同的值**（suggestion）—— 本轮 `asSheet: false` ×3；
3. **传了组件没有的键**（error）—— 编译期也会报，但脚本能定位到具体调用点。

验收：对 `ReaderSettingsPage` 跑出 19 条 warning（与本表第三节数字一致）；故意删掉某处一个键后脚本能报出；接进 `docs-check.yml` 作为第 4 项（不门禁 error，只 warning 输出）。

### 5.2 P2：按形态拆组件（推荐的结构解，1–2 批）

把三种形态拆成两个组件 + 一个共享浮层文件，`asSheet` 分支直接删除：

| 新文件 | 承担 | 预估 `@Prop` |
| --- | --- | --- |
| `components/reader/ReaderSettingsSharedSheets.ets` | 5 个子浮层的 `@Component` 化（现在是 `@Builder`，改成带 `@BuilderParam` 的组件） | 各 3–6 |
| `components/reader/ReaderSettingsAppPage.ets` | 应用级三组（`appReadScreenSettings` / `appReadPageControl` / `appReadOtherSettings`） | 约 40 |
| `components/reader/ReaderSettingsEmbeddedPanel.ets` | 内嵌 Tiny 形态（`settingsContent(false)` 及其页签） | 约 60 |

收益：每个挂载点传的键数从 300+ 降到 40/60 量级；形态不相干的键在编译期就不存在（想传也传不进去），B-01/B-03/B-04/B-05 一并消失；B-02 靠删 `asSheet` 分支解决。

代价：5,371 行拆三份文件；两个形态共享的 `@Builder`（`TitleChoiceRow`、`MenuStepperRow`、`ThemeGridCard` 等）要一起搬进共享文件。

验收：四个挂载点传参各 ≤ 62 键；`scripts/settings-mount-check.py` 对这两个组件报 0 warning；上机四条路径各走一遍 —— 「设置→阅读界面」「阅读页菜单→排版」「阅读页菜单→翻页动画 sheet 能弹出」「阅读页菜单→底栏按钮配置能弹出」。 回调归一后，这里的 ≤62 只算值型键（见 5.3.3）。

### 5.3 P3：对象化要分两半 —— 意图值得做，值不值得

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

- `docs/ARCHITECTURE.md` 七.5 节曾写「四处挂载键集差异：缺 2 / 12 / 18 / 1」，方向对但结论错 —— 那些缺口是形态分工，不是缺陷。本文推翻该判定，ARCHITECTURE 已在同提交内补一句更正。
- **没上机。** 「应用级不渲染这些键」是从 `appReadConfigContent` 的调用图与标题清单判定的；「三个子浮层不可达」是从触发点所在 builder 判定的。两者都未在设备上点验。
- **没量真实开销。** B-03 的「一次无用 `map`」是代码判定，没测耗时。
- 全仓范围：260 个 `struct`、198 个被挂载、56 个被 2 处以上挂载（`tmp/_multi_cnt.py`）。`ReaderSettingsPage` 是唯一「同一组件承担三种形态」的组件，所以只有它存在这类形态化缺口。

## 八、滚动阅读的章末回弹（B-06 ~ B-08）

### 8.1 现象与排除项

用户描述：向上滑的时候总是会有回弹，可能滑到某个区间一松手就立马回滚弹回去，导致没法顺畅往下滑。手指上移 = 内容上移 = 往下一章读，对应 `ReaderScrollCrossing.NEXT` 方向。

先排除三个常见误判：

| 排除项 | 依据 |
| --- | --- |
| 不是 ArkUI 的 overscroll / `EdgeEffect` | 滚动阅读走 Canvas 自绘：`private usesCanvasScroll(): boolean { return this.effectivePageAnim() === 3; }`（`entry/src/main/ets/pages/ReaderPage.ets:9068-9071`）；`entry/src/main/ets/reader/` 下 11 个文件 `EdgeEffect` 命中 **0** |
| 不是减速曲线抄错 | `ReaderScrollDecay`（`entry/src/main/ets/reader/ReaderCanvasSurface.ets:461` 起）照抄 OverScroller spline：`DECELERATION_RATE = Math.log(0.78)/Math.log(0.9)`、`SCROLL_FRICTION = 0.015`、`NB_SAMPLES = 100` |
| 不是策略函数抄错 | `ReaderScrollPolicy.apply`（`entry/src/main/ets/reader/ReaderCanvasSurface.ets:407-443`）与上游 `ReaderScrollState.kt:93-124` 三条分支逐行一致，极性相同 |

### 8.2 逐帧链路

| 环节 | 本地位置 | 行为 |
| --- | --- | --- |
| 手势 | `ReaderPage.ets:11880` | `PanGesture({ direction: this.usesCanvasScroll() ? PanDirection.Vertical : PanDirection.None })` |
| 拖动起点 | `:11881-11886` | 清 `scrollDragLastY = 0`、`scrollDragBoundaryTurned = false`、`cancelTurnAnimator()` |
| 拖动逐帧 | `:11887-11912` | `deltaVp = event.offsetY - this.scrollDragLastY` 后调 `applyReaderScrollDelta(vp2px(deltaVp))`，仅当返回 true 才 `onTurnChapterBoundary` |
| 落点 | `:11913-11918` | `updateProgress()` 后 `startReaderScrollFling(event.velocityY ?? 0)` |
| 归约 | `:4679-4801` | 取当前页 extent、视口、有无上下页，调 `ReaderScrollPolicy.apply(...)` |
| 无 crossing 兜底 | `:4796-4800` | `scrollOffset = px2vp(result.offsetPx)`、`paintReaderCanvas()`、`return false`（不换章） |
| 松手减速 | `:4958-5010` | 每帧 `applyReaderScrollDelta(step)`（`:4996`）；`hitBoundary` 只在 `:4997-5001` 发一次换章 |

### 8.3 根因一：视口用了整窗高，不是正文区高（B-06）

上游（`legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:1899-1900`）：

```kotlin
private fun ReaderPage.scrollViewportExtentPx(): Float =
    (contentBottomPx - contentTopPx).coerceAtLeast(1f)
```

本地（`ReaderPage.ets:4685`）：

```typescript
const viewportExtentPx = context.vp2px(Math.max(1, this.viewportHeight));
```

`this.viewportHeight` 是**整窗高**：`:785` 声明 `@State viewportHeight: number = 0;`，`:11786` 由 `onAreaChange` 的 `newArea.height` 赋值。正文区高是另一笔账（`:6634-6640`）：

```typescript
return Math.max(1, this.viewportHeight - this.paddingSettings.paddingTop -
  this.paddingSettings.paddingBottom - this.readerStatusBarReserve() -
  headerReserve - footerReserve - this.readerCutoutBottomInset());
```

两侧页眉与页脚预留各是 `18 + (分隔线 ? 1 : 0) + 4 + paddingTop + paddingBottom`（`:6650-6655`），状态栏占位取 `appTopInset`（`:6672-6678`）。未隐藏状态栏、带页眉页脚的默认设置下，两口径的差额是几十到上百 vp 量级。

差额直接决定钳位落点。`apply` 的两条边界分支都用同一个式子（本地 `ReaderCanvasSurface.ets:426` 与 `:437`，上游同）：`offsetPx = minOf(0f, viewportExtentPx - currentExtentPx)`。

- 上游：`viewport` 是正文区高，章末满页 `extent` 是正文区高加 20vp（末页 padding），差值 **−20**，钳到 −20，页底对齐屏幕底。
- 本地：`viewport` 是正文区高加装饰区，同一个 `extent`，差值**正数**，`min(0, 正) = 0`，钳到 **0 即页顶**。

所以本地只要走进「没有下一页」的钳位分支，位移就被抹回本页顶部。`startReaderScrollFling` 每帧重算同一个值（`:4996`），松手后的减速也逐帧被抹回 0，视觉上就是「一松手立刻弹回去」。

### 8.4 根因二：换章请求在边界路径上不发，兜底分支不可达（B-07）

本地算「有没有下一页」只按页表（`ReaderPage.ets:4705-4706`）：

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

本地**同文件里已经有正确实现**（`ReaderPage.ets:150-153`）：

```typescript
export function canTurnNext(
  pages: LocalReaderPage[], pageIndex: number, hasNextChapter: boolean): boolean {
  return pages[pageIndex + 1] !== undefined || hasNextChapter;
}
```

横向拖动与点击翻页都在用它（`:4809-4812` 的 `canTurnToNext()`，调用点 `:2529`、`:2570`、`:4846`）。**只有纵向滚动这一处手写页表判断**，两套语义并存。

后果：邻章页尚未预排进窗口、且页表里没有占位页时（两种情形见 8.5），`hasNextPage = false`，`apply` 只返回 `hitBoundary` 而不给 crossing，落到 `:4796-4800` 兜底 `return false`，调用方（`:11887-11912`、`:4996-5001`）**不发换章请求**，卡在章末。

本该兜住这个场景的分支不可达（`:4722-4736`）：它嵌在 `result.crossing === ReaderScrollCrossing.NEXT` 里面，而 `apply` 只有在 `hasNext` 为真时才给 `crossing = NEXT`（上游 `ReaderScrollState.kt:115-117` 同一条件）。`hasNext` 的实参就是上面的 `hasNextPage`，所以 `!hasNextPage` 恒假，**整块是死代码**：`pendingChapterScrollVp` 在真边界永不写入、换章永不发。`:4702-4704` 那段注释（说 apply 里 `!hasNext` 的「章末不够一屏钳回」分支随之不再触发）正是这个矛盾的自述。

上游等价位置是 `applyScrollResult`（`ReaderCanvasSurface.kt:629-658`）：先按 crossing 换窗，新页为 null 时停边界并等装载 ——

```kotlin
if (newWindow == null) {
    scrollOffset = if (crossing == ReaderScrollCrossing.NEXT && current != null) {
        minOf(0f, current.scrollViewportExtentPx() - current.scrollExtentPx())
    } else { 0f }
    return
}
```

本地 `:4710` 起的 crossing 分支假设 `pages[currentPageIndex + 1]` 一定存在（只有 `hasNextPage` 才进来），**没有「邻页为 null」这一支**。修 B-07 时必须一起补，否则改成业务语义后会拿 `undefined` 当下标。

### 8.5 根因三：占位页落地后滑不出去（B-08）

章末承接靠占位页，插在 `insertBoundaryPlaceholders`（`ReaderPage.ets:3274-3299`）。两道闸门：

- `:3277` `if (!this.usesCanvasScroll() || this.paginationStreaming) { return; }` —— **流式分页期间不补占位页**
- `:3291` `if (anchorIndex < 0) { return; }` —— 本章一张真页都没有时不补

占位页推到表尾或表头（`:3293-3297`），extent 退成一屏正文（`ReaderCanvasSurface.ets:2502-2504`）。用户滚进占位页后依次发生三件事：

1. `currentPageIndex` 指向表尾的占位页，`hasNextPage = false`
2. 继续滑，`apply` 走 `!hasNext` 钳位分支，8.3 的式子把 offset 抹回 0（占位页顶）
3. 走 `:4796-4800` 的兜底 `return false`，**不发换章**，`chapterBoundaryContinuation` 也不置位（它只在 crossing 分支置）

所以「继续滑动以加载下一章」那一屏滑不出去，一松手就弹回它自己的顶部。三种根因在这里叠加，是「滑到某个区间就回滚」最典型的现场。

### 8.6 缺陷表

| 编号 | 等级 | 类别 | 位置 | 现象 | 影响 | 根因 |
| --- | --- | --- | --- | --- | --- | --- |
| B-06 | 高 | 功能 | `entry/src/main/ets/pages/ReaderPage.ets:4685` | 纵向滚动的视口取整窗高，上游取正文区高（`ReaderCanvasSurface.kt:1899-1900`） | 走进无下一页钳位分支时 `minOf(0, viewport - extent)` 在本地恒为正，offset 被抹回 0（页顶）；上游得 −20（页底）。松手 fling 逐帧重算同一值，表现为立刻回弹 | 视口口径没有跟着页眉页脚一起收窄 |
| B-07 | 高 | 功能 | `ReaderPage.ets:4705-4706`、`:4722-4736` | `hasNextPage` 只按页表判断，缺上游「窗口有下一页或还有下一章」的第二段；兜底的记余量加发换章分支嵌在永远进不去的 crossing 分支内 | 邻章未预排或无占位页时换章请求完全不发，卡在章末；`pendingChapterScrollVp` 永不写入；`scrollDrivenHandoffChapter` 也不置 | 同文件两套语义并存（`:150-153` 正确、`:4706` 错误），死分支无静态检查拦 |
| B-08 | 中 | 功能 | `ReaderPage.ets:3277`、`:3291-3297` | 流式分页期间与本章无真页时不补占位页，占位页插在表尾 | 滚进占位页后 `hasNextPage = false`，B-06 与 B-07 叠加，占位页「继续滑动加载下一章」滑不出去，松手弹回它自己的顶部 | 占位页只在整章排完时补，流式期没有别的承接物 |

三条里 B-06 与 B-07 必须一起修：只修 B-06，落点变成页底但换章仍然不发，用户停在章末；只修 B-07，换章能发但走进钳位时的落点仍是页顶，观感还是回弹。

### 8.7 解决方案

三步，按依赖顺序。**必须先做第一步（B-07）**，否则后两步改了也走不到。

#### 8.7.1 第一步：把翻页放行改回业务语义，让兜底分支可达（B-07）

1. `applyReaderScrollDelta` 里那两行改成复用已有函数（`:4804-4812`）：`const hasPreviousPage = this.canTurnToPrevious();` 与 `const hasNextPage = this.canTurnToNext();`，与横向拖动、点击翻页统一，不再有两套语义。
2. 把 `:4722-4736` 的「没下一页就记余量加发换章」从 `crossing === NEXT` 分支**移出来**，变成「`result.hitBoundary && !hasNextPage`」的独立分支（`PREVIOUS` 侧 `:4760-4780` 同办）。判据从「crossing 给了但没下一页」改成「撞边界且没下一页」。
3. 补上游 `applyScrollResult` 的「邻页为 null」支（`ReaderCanvasSurface.kt:642-652`）：`crossing === NEXT` 时若 `pages[this.currentPageIndex + 1] === undefined`，停当前页边界、记 `pendingChapterScrollVp`、置 `chapterBoundaryContinuation`、直接 `return true` 发换章，**不要**写 `currentPageIndex`。

验收：`grep -n "currentPageIndex + 1 < pages.length" entry/src/main/ets/pages/ReaderPage.ets` 在滚动路径上 0 命中；`applyReaderScrollDelta` 里不再有 `!hasNextPage` 嵌在 crossing 分支内；上机滚到章末不需要点屏幕就能换章。

#### 8.7.2 第二步：统一视口口径（B-06）

把 `:4685` 改成与页 extent 同源，直接用 `request` 上已有的 layout（`buildReaderCanvasRequest` 在 `:4686` 调用，`request.layout.bodyHeightPx` 就是正文区高）：

```typescript
const viewportExtentPx = Math.max(1, request.layout.bodyHeightPx);
```

验收：滚动路径上不再有 `vp2px(Math.max(1, this.viewportHeight))` 作为滚动视口；上机打开页眉页脚、滚到章末，落点应是页底对齐屏幕底而不是页顶。

#### 8.7.3 第三步：流式期与无真页的承接（B-08）

两选一，不许两个都不做：

- 甲：占位页在流式期也补，但只在表尾补一张，并保证同一目标章不重复追加（现有注释 `:3275-3276` 担心的是每次 onPage 都往中间插一张，限制成只补表尾即可）。
- 乙：不补占位页，改由「撞边界即发换章」兜住 —— 第一步做完后 `hasNextPage` 已是业务语义，邻章存在即为真，`apply` 会给 crossing，占位页在本步不再需要。

推荐乙：与上游一致（上游只靠 `canTurnNext` 的业务语义，不靠占位页），且不动分页器。甲只在前一步没法一次做干净时作为过渡。

验收：上机在超长章节仍在流式分页时滚到已排末尾，不应停住；`insertBoundaryPlaceholders` 的 `paginationStreaming` 早退条件应删除或改成只补表尾。

#### 8.7.4 建议加的门禁

给 `scripts/` 加一条静态检查：同一语义在文件里出现两套写法时报警。最小实现是把「判定相邻页是否存在」的白名单设为 `canTurnNext` 与 `canTurnPrevious`，grep `currentPageIndex + 1 <`、`currentPageIndex > 0` 这类手写上界，人工确认后登记豁免。这条能拦住 B-07 这类「旁边就有正确函数却手写了错版」的缺陷。

### 8.8 复核命令

```bash
# 1) 滚动阅读判定与手势入口
grep -n "usesCanvasScroll()\|PanDirection.Vertical" entry/src/main/ets/pages/ReaderPage.ets | head

# 2) 视口口径（B-06）：本地取整窗，上游取正文区
grep -n "vp2px(Math.max(1, this.viewportHeight))" entry/src/main/ets/pages/ReaderPage.ets
grep -n "scrollViewportExtentPx" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt

# 3) 放行语义（B-07）：两套写法并存
grep -n "currentPageIndex + 1 < pages.length\|currentPageIndex > 0" entry/src/main/ets/pages/ReaderPage.ets
grep -n "export function canTurnNext\|export function canTurnPrevious" entry/src/main/ets/pages/ReaderPage.ets
grep -n "fun canTurnNext\|fun canTurnPrevious" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/core/navigation/ReaderPageNavigator.kt

# 4) 兜底分支是否在 crossing 里（死代码判定）
sed -n "4705,4802p" entry/src/main/ets/pages/ReaderPage.ets

# 5) 占位页闸门（B-08）
sed -n "3274,3300p" entry/src/main/ets/pages/ReaderPage.ets

# 6) 上游等价物
sed -n "93,124p" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/core/transition/ReaderScrollState.kt
sed -n "629,670p" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt
```

### 8.9 没做的

- **没上机复现。** 三条根因都是静态推导：B-06 是算术（口径差额与 20vp padding 比较）、B-07 是可达性（crossing 与 hasNext 同源）、B-08 是前置条件链。没有录屏，没有一次回弹的现场日志。
- **没量差额的具体 vp。** 8.3 只说几十到上百 vp，因为它取决于状态栏隐藏、页眉页脚显示与内边距设置；只给了公式与四个取数点（`:6634`、`:6650`、`:6672`、`:785`），没有代具体设置算。
- **没改任何代码。** 本轮只读。
- **没核 `:2513` 与 `:4616` 两处同款口径**（分页模式的翻页动画、书目下拉的滚动），它们不在纵向滚动阅读路径上。
- 8.7.4 的门禁脚本没写。
