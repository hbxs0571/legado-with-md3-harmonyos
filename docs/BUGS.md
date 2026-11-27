# Bug 表

> 核查对象：`entry/src/main/ets/pages/ReaderSettingsPage.ets` 的参数缺口，以及「阅读界面」四个挂载点的传参一致性。
> 核查时间：2026-11-27。基线：`entry/src/main/ets/pages/Index.ets` 17,302 行、`ReaderSettingsPage.ets` 5,371 行（工作区有并发改动未提交，行号以当日工作区为准）。
> 一句话结论：**上一轮报的「缺 17 个参数」不成立**，那 17 个键只在「内嵌 Tiny 形态」渲染，三处应用级入口不渲染它们，缺传无害。真正的问题不是缺键，是四个挂载点各自手写 300+ 行传参、没有单一事实源，已经漂移出 19 个不一致键。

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

验收：四个挂载点传参各 ≤ 62 键；`scripts/settings-mount-check.py` 对这两个组件报 0 warning；上机四条路径各走一遍 —— 「设置→阅读界面」「阅读页菜单→排版」「阅读页菜单→翻页动画 sheet 能弹出」「阅读页菜单→底栏按钮配置能弹出」。

### 5.3 P3：参数对象化（彻底，但改动面最大，不建议现在做）

`ReaderSettingsPage` 改成 `@Prop params: ReaderSettingsParams`，183 个 `@Prop` 收进一个 `class`，内部 `this.params.xxx`。理论上最干净，但 ArkTS 的 `@Prop` 对 `class` 只做一层浅拷贝、要配 `@Observed` / `@ObservedV2`，而本仓 V1/V2 混用已有硬限制（见 `docs/ARCHITECTURE.md` 第七节）。**改 183 个声明 + 数百处引用，收益不如 5.2。** 只有在拆分后仍觉得传参过多时再考虑。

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