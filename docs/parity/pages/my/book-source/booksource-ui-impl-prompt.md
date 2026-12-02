# 书源一族 UI 还原 —— 实现任务书（四批）

> 交付对象：一个能改 ArkTS / ArkUI 代码、能跑构建的代理。
> 你的产物是一份报告 `N:/HarmonyProjects/tmp/booksource-ui-impl-report.md`，**外加四批代码改动与四个提交**。
> 你**要做**：把书源一族四个界面的呈现层，按上游 Compose 的 composable 逐块还原。
> 你**不做**：数据层、书源引擎、缺失功能的补全、本任务书没点名的界面。

## 一、这份任务书做什么、不做什么

### 1.1 做什么（四批，按序做，每批单独提交）

| 批 | 界面 | 核心目标 |
| --- | --- | --- |
| 批 1 | 书源列表页 | 行内信息层级、域名分组标题、发现态指示器、行无障碍摘要、行内快捷编辑 |
| 批 2 | 行菜单与批量面板 | 把自绘 `Column` + `UiMenuItemView` 换成 M3 圆角浮层菜单与底部 sheet；补校验配置弹层 |
| 批 3 | 书源编辑页 | 折叠顶栏 + 分段 tab + 保存 FAB + 字段卡片与点击弹层（替换满屏的行内输入框） |
| 批 4 | 调试页与登录页 | 调试页 FAB 开始/停止、过滤 chip、清空 action；登录页三态 sheet 与说明/日志弹层 |

### 1.2 两条红线 + 一张待办账本

**红线（不许做，做了就是加装饰或造假）：**

- **不新增上游没有的装饰**：不许加上游没有的图标、没有的过渡、没有的分隔线；不许「看起来更现代」而自行发挥。
- **不改无障碍文本的语义**：批 1 的行摘要必须严格按上游 `listOfNotNull(...)` 的六段顺序拼，不许自己加/减字段。
- **不许伪造证据**：不许伪造进度条、伪造校验结果、伪造勾选状态；不许把「没做」写成「做了」。

**待办账本（上游有、本地还没有 —— 这里是挂号，不是禁令）：**

下表每一行都是上游确实有的能力。本轮四批做不做由你按批次判断：能做就做，做完在报告里写「已做 + `文件:行号`」；做不完就写「未做，挂号」。**不许把表整块删掉，也不许默认它们「不在范围」就不提。**

| 上游能力 | 上游对应物（行数已核） | 本地现状 | 本轮处置 |
| --- | --- | --- | --- |
| 换源 sheet（详情页换源 / 章节换源） | `ui/widget/components/changeSource/ChangeSourceSheet.kt` 603 行 + `ui/book/changesource/ChangeBookSourceComposeViewModel.kt`（行数现取） | `pages/ChangeSourceSheet.ets` 175 行，形态与上游不同 | 记账；若你的批次自然涉及（批 2 行菜单里就有「换源」入口），就按上游做，不留假入口 |
| 书源校验执行链 | `service/BookSourceCheckService.kt` 205 + `data/repository/BookSourceCheckRepository.kt` 249 + `domain/gateway/BookSourceCheckGateway.kt` 46 + `domain/usecase/BookSourceCheckUseCases.kt` 8 | `CheckSource` / `sourceCheck` 全仓 0 命中，整条链不存在 | 批 2 做弹层；确认之后的执行链记账。**按钮不许做成静默无反应**（见 8.5 第 5 点） |
| 编辑页保存失败提示 | `ui/book/source/edit/BookSourceEditViewModel.kt:240-242`（`onFailure` → `ShowMessage`） | 本地是否等价未核（现取） | 批 3 顺手核：本地保存失败有没有给用户一句话；没有就补。**别顺手补上游没有的逐字段校验**（见 9.5） |
| RSS 侧书源界面 | `ui/rss/source/**`（`RssSourceScreen.kt` 等） | 本地 RSS 线不在四批范围 | 记账；本轮不做（书源与 RSS 是本项目两条独立线） |

读这张表记住一件事：**红线是「不许加上游没有的东西」，账本是「上游有、这里还没有」——方向相反，不要读成同一件事。**

### 1.3 最高宗旨（用户长期口径，不要打折）

**还原上游才是最高宗旨。** 上游有对应位置的，按上游的语义逐块还原；不接受「按数值就近映射」「取近似」「先这样以后再说」。ArkUI 确实没有对应能力时，才允许用本地等价物，并必须在报告里写清「上游 X，ArkUI 无 1:1，落点 Y，差异 Z」。

**上游没有的本地也不要有。** 本地自造的色位名、自造的间距、自造的状态都不许新增。

## 二、起点

```bash
cd legado-with-md3-harmonyos
git log -1 --format='%h %ad %s' --date=format:'%m-%d %H:%M'
git status --short | wc -l
```

上游参考仓：`N:/HarmonyProjects/legado-with-MD3`，基线 `bba5c64`，**只读**。

**工作区是脏的，这是正常状态。** 本仓库多个会话共用同一个工作区与 index，`git status --short` 常年有几十条别人的改动。你的提交必须用 pathspec 形式（见 5.5），否则会把别人的暂存一起吞掉——这件事已经真实发生过一次（16 files / +1742 −37，补救花了四步）。

## 三、你的产出

唯一报告文件：`N:/HarmonyProjects/tmp/booksource-ui-impl-report.md`，四块：

1. **改了什么**：每批一张表，`文件:行号 | 改动 | 上行来源（上游 composable:行号）`；新建文件单独列。
2. **验收 grep**：每批的判据命令 + 完整输出原文（不许只写结论）。
3. **构建**：每条构建的结论两行原文（`CompileArkTS after ...` 与 `BUILD SUCCESSFUL in ...`）。
4. **没做的与没验的**：逐条列，不许含糊。上机没做就写「未上机」，并说明为什么。

## 四、开工前必须知道的七件事

### 4.1 第一条是对我上一轮判断的更正，别照错的改

我上一轮说过「上游用 `SourceIcon` 逐源渲染每个书源自己的图标，本地 `SourceIcon` 零命中」。**这条是错的。**

实测（上游 `bba5c64`）：`SourceIcon(` 的调用点只有三处 —— `ui/main/homepage/modules/ButtonGroupModule.kt:117`、`ui/main/rss/RssScreen.kt:336`、`ui/rss/favorites/RssFavoritesScreen.kt:233`。**书源列表没有用它**；`data/entities/BookSource.kt` 里 grep `icon` 也**零命中**，上游书源实体根本没有图标字段。

所以四批的清单里**没有「给书源加图标」这一项**。谁把它加进来，谁就制造了上游不存在的功能。

### 4.2 书源列表不在独立页面里

本地书源管理列表住在 `entry/src/main/ets/pages/ProfileSubPages.ets`，该文件 **6991 行 / 32 个 `@Component`**，书源列表只是其中一段。批 1 与批 2 都必须在这个文件里动刀，这是本次最大的风险源。

对策（写进 5.4）：**允许新建独立组件文件**，把行、菜单、批量面板、校验弹层、域名标题拆出去，`ProfileSubPages.ets` 只留接线。这样做完，该文件的净行数应当**变少**。

### 4.3 上游书源行不是普通列表项

它是 `ReorderableSelectionItem`：同一行同时承担「拖拽重排」「多选」「开关」「行点击」「行尾动作」。本地现在是自己拼的一套 `Row` + 拖拽手势 + `selectionMode`，形态不一致的地方见批 1 的表格。

### 4.4 上游编辑页的字段不是行内输入框

上游每个字段是一张 `SourceEditFieldCard`（label + 值摘要），点击后弹 `SourceEditFieldSheet` 在底部 sheet 里编辑。本地是把 `TextInput` / `TextArea` 直接铺在滚动里（`BookSourceEditPage.ets:334` 的 `FieldRow`）。这是「编辑页看起来差远了」的根因，也是批 3 的全部工作量来源。

### 4.5 上游四个页面都是可折叠玻璃顶栏

上游 `BookSourceScreen` / `BookSourceEditScreen` / `BookSourceDebugScreen` 都套 `AppScaffold` + `GlassMediumFlexibleTopAppBar`（带 `scrollBehavior`，滚动时折叠）。本地是固定 `AppTopBar`。本地已有折叠机制可复用：`components/CollapsingSettingsHeader.ets` 与 `components/UiTokens.ets` 的 `HEADER_COLLAPSE_THRESHOLD` / `HEADER_EXPAND_THRESHOLD`。

**折叠动画不是本次验收硬指标**（上机难以取证），但顶栏结构与按钮位置必须与上游一致。

### 4.6 上游有 FAB，本地没有先例

上游 `AppFloatingActionButton` 用于「保存」（编辑页）与「开始/停止」（调试页）。本地全仓 `FloatingActionButton` **0 命中**，没有现成组件。批 3 与批 4 各需要一个，建议在批 3 建一次、批 4 复用。

### 4.7 上游 tab 是分段条 + 可横滑页

上游编辑页是 `AppTabRow` + `HorizontalPager`。本地是 ArkUI `Tabs`（左对齐文字条）。ArkUI 的 `Tabs` 自带滑动切换与自定义 `tabBar`，可承载；关键是**把 tab 条的视觉形态改成 M3 分段样式**，并保证横滑与点击双向同步。

## 五、通用规矩（每一批都要守）

### 5.1 还原口径

上游每一块的五个维度都要对应：**组件类型、层级关系、条件显隐、选中/禁用态、无障碍文案**。缺一维就要在报告里写明缺哪一维、为什么。

### 5.2 行号必须现取

本文所有行号是 2026-11-21 22:40 前后实测的快照。执行时**一律现取**：

```bash
git show HEAD:entry/src/main/ets/pages/ProfileSubPages.ets | grep -n 'SourceRowMenu'
```

现取值与本文不同，以现取为准，并在报告里写「本文写 X，实测 Y」。

### 5.3 字号、颜色、间距只许用令牌

- 字号：`components/typography/TypographyTokens.ets`（52 个 `export const`）。
- 圆角、间距、时长：`components/UiTokens.ets`。
- **禁止新增 hex 颜色字面量。** 本地书源行现有四个必须消掉（见 6.2）。颜色一律走 `this.themeColorXxx` 系列。

### 5.4 可改文件清单 + 名单外申报制

**这一节不是白名单。** 它做两件事：列出已经知道要改的文件（省得你申报），以及规定名单外怎么改（申报，不是禁止）。

已经知道要改的，直接改、不用申报：

`pages/ProfileSubPages.ets`（仅书源相关段）、`pages/BookSourceEditPage.ets`、`pages/BookSourceDebugPage.ets`、`pages/SourceLoginPage.ets`、`pages/SourceWebPage.ets`、`components/UiMenu.ets`。

允许新建（需要才建，不必全建）：

```text
entry/src/main/ets/components/booksource/SourceRow.ets
entry/src/main/ets/components/booksource/SourceRowMenu.ets
entry/src/main/ets/components/booksource/SourceBatchSheet.ets
entry/src/main/ets/components/booksource/SourceCheckSheet.ets
entry/src/main/ets/components/booksource/DomainHeader.ets
```

**名单之外的文件可以动，走申报三步：**

1. 报告里写一行：`需要动 <相对路径>:<行号>，因为上游 <行为> 要这样做（上游 <文件>:<行号>）`。
2. 连同该批主改动一起提交；提交信息里带一句「附带：<文件>」。
3. **只有当另一个会话正在写同一个文件时，才停下来问用户。** 其余情况按步子走——不要因为「怕碰到别人」就绕开，绕开的结果是上游语义还原不了。

`data/`、`model/`、`bookSource/` **不是禁区**：上游行为需要新字段（例如校验用的 `checkMessage`、换源用的候选列表）时就加，走同样的申报三步。

`entry/src/main/resources/base/profile/main_pages.json` 只有一条限制：新增页面路由时**必须**改它，但改之前 `git status --short` 看一眼这个文件有没有别人在改；有就等一下，没有就改。

### 5.5 每批一个提交，pathspec 形式

```bash
git status --short
git commit -F tmp/_msg.txt -- <本批的路径列表>
```

先看第一列：`A `/`M ` 开头的有多少是别人暂存的。**不带 pathspec 的 `git commit -m` 会吞掉别人的暂存**，这不是理论风险。提交信息格式 `type(scope): 中文描述（:行号 / 要点）`。

### 5.6 每批必须构建通过

唯一可行路径（`hvigorw.bat` 与 Git Bash 直连都起不来）：

```bash
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
node 'C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js' --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

这需要 `sandbox_permissions: danger-full-access`（不加会报 `spawn EPERM`；**注意 `hdc` 不需要提权，别顺手整类操作都申请**）。

强制重编的唯一可靠做法：删 `entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache` 三个目录。`--rebuild` 与只删 `default@CompileArkTS` 仍会报 `UP-TO-DATE`。

### 5.7 上机验收不是硬条件，但要用设备前先查锁

本任务四批的验收以**代码与构建**为准。若你决定上机看形态：

```bash
bash scripts/emu.sh who
bash scripts/emu.sh claim --session booksource-ui --for '书源 UI 还原上机验收'
```

锁被占就等，不许抢。上机没做，报告里写「未上机」并说明原因；**不许把没上机写成已上机**。

## 六、第 0 步：先复算现状

### 6.1 五个界面的行数（本文 vs 你的实测）

```bash
cd legado-with-md3-harmonyos
for f in pages/ProfileSubPages.ets pages/BookSourceEditPage.ets pages/BookSourceDebugPage.ets pages/SourceLoginPage.ets; do
  printf '%6d  %s\n' "$(wc -l < entry/src/main/ets/$f)" "$f"
done
cd ../legado-with-MD3
for f in ui/book/source/manage/BookSourceScreen.kt ui/book/source/edit/BookSourceEditScreen.kt ui/book/source/debug/BookSourceDebugScreen.kt ui/login/SourceLoginSheets.kt ui/book/source/manage/CheckSourceBottomSheet.kt; do
  printf '%6d  %s\n' "$(wc -l < app/src/main/java/io/legado/app/$f)" "$f"
done
```

本文实测值（2026-11-21 22:40）：本地 `ProfileSubPages.ets` 6991 / `BookSourceEditPage.ets` 456 / `BookSourceDebugPage.ets` 265 / `SourceLoginPage.ets` 189；上游 `BookSourceScreen.kt` 1035 / `BookSourceEditScreen.kt` 415 / `BookSourceDebugScreen.kt` 316 / `SourceLoginSheets.kt` 384 / `CheckSourceBottomSheet.kt` 115。

### 6.2 四个硬编码色值（批 1 必须消掉）

在 `pages/ProfileSubPages.ets` 的书源行里：选中态 `'#B9C8FF'`、未选边框 `'#858792'`、勾选图标 `'#151720'`、发现态绿点 `'#4CAF50'`。

```bash
git show HEAD:entry/src/main/ets/pages/ProfileSubPages.ets | grep -n "#B9C8FF\|#858792\|#151720\|#4CAF50"
```

### 6.3 本地可复用的封装（先找再建）

```bash
cd legado-with-md3-harmonyos
for k in 'bindSheet(' 'AlertDialog' 'Menu()' 'bindPopup(' 'TabContent(' 'Checkbox(' 'Select('; do
  printf '%-14s %s\n' "$k" "$(grep -rF "$k" entry/src/main/ets --include=*.ets | wc -l)"
done
ls entry/src/main/ets/components/settings
```

本文实测（同样要现取）：`bindSheet(` 20 处、`AlertDialog` 25 处、`Menu()` 48 处、`bindPopup(` 45 处、`TabContent(` 4 处、`Checkbox(` 3 处、`Select(` 85 处；`components/settings/` 下有 `UiAction` / `UiChoice` / `UiColorModeRow` / `UiColorSheet` / `UiDropdown` / `UiInput` / `UiSection` / `UiSlider` / `UiSwitch` 九个共享组件。

复算完写一行：`本文写 X，实测 Y`，对不上的只报差异，不猜原因。

---

## 七、批 1：书源列表页

### 7.1 要害问题

上游一行书源要塞下**七件事**：名称、域名、分组、启用开关、发现状态、检查结果消息、行尾两个动作（编辑 / 菜单）。本地这一行只塞了前五件，且发现状态是「有才画」而不是「常显双色」，检查消息与行摘要根本不存在。

这一批**只改呈现**：不改 `SourceRow` 的字段、不改拖拽语义、不改多选模式的状态机。凡是需要新字段的，一律停下来在报告里写「需数据层支持，本批不做」，**不许自己加字段**。

### 7.2 上游形态 → 本地现状 → 你要做成什么

| 上游锚点 | 上游形态 | 本地现状 | 你要做成什么 | ArkUI 落点建议 |
| --- | --- | --- | --- | --- |
| `BookSourceScreen.kt:595-604` | 每个域名分组前插一行：`AppText` + `titleSmall` + `colorScheme.primary` + `semantics { heading() }` + `padding(horizontal = 16.dp, vertical = 8.dp)` | `ProfileSubPages.ets:106` 有 `@State groupByDomain`，但 `:238` 的注释是「按域名分组：以 host 为主键再排一次」——**只排序，不插标题行** | 开关打开时，每组第一行之前插出标题行；关闭时完全平铺（不许残留空行或占位） | `List` 的 `ListItemGroup` + `@Builder` 分组头；若现有实现是 `ForEach` 平铺，则在数据侧展开成「标题项 / 数据项」两种类型，渲染时分支 |
| `BookSourceScreen.kt:826-841` `DiscoveryIndicator` | 8dp 圆点**常显**，`md_green_500` = 有发现地址，`md_red_400` = 没有 | 行内只有 `'#4CAF50'` 绿点，且**只在启用时画**（未启用什么都不画） | 常显：有发现地址画绿、无则画红，尺寸 8vp 圆形，与文字基线居中对齐 | `Row { Circle({ width: 8, height: 8 }).fill(...) }` 或 `Text('').width(8).height(8).borderRadius(4).backgroundColor(...)`；颜色取 `themeColorXxx`，红色若本地无对应语义色，在报告里写清用了哪个令牌 |
| `BookSourceScreen.kt:622-631` | 行本体 `contentDescription` = `listOfNotNull(name, domain.takeUnless { it == "#" }, group, enabledState, discoveryState, checkMessage, reorderHint).joinToString()` | 整行只有一个无障碍文本，挂在行尾菜单按钮上：`ProfileSubPages.ets:728` `.accessibilityText('菜单')`。**行本体没有任何摘要** | `enabledState` / `discoveryState` / `reorderHint` 三段是随状态变化的中文短语，**必须现取上游那几行看它到底怎么拼**（`:622-631` 区间内），逐字与其顺序对齐。行尾按钮仍保留自己的「菜单」，不许被行摘要覆盖 | 写成 `private rowAccessibilitySummary(row: SourceRow): string`，六段用 `filter` 去空后 `joinSpace`；挂到行的可点容器 `.accessibilityText(this.rowAccessibilitySummary(row))` |
| `BookSourceScreen.kt:701-740` | 行尾两个动作：`SmallPlainButton(icon = AppIcons.Edit)` 快捷编辑 + `BookSourceItemMenu`（更多） | 行尾只有一个 `AppGlyph({ name: 'more' })`（`ProfileSubPages.ets:726-728`），**没有独立编辑按钮** | 行尾加一个编辑按钮，点击走已有的 `onSourceRowAction('edit', row)`（`:549` 里 `'edit'` 分支在 `:558`），不许另写一套保存/导航逻辑 | 复用 `AppGlyph` + `app_edit.svg`（先在 `media/` 里确认该图标存在，不存在就报「缺图标」而不是画字）；按钮命中区不小于 40vp |
| `BookSourceScreen.kt:607-742` 区间内用 `checkMessage` 的那段（**现取**） | 检查结果消息作为副行显示，空串不占位 | **先确认本地 `SourceRow` 有没有 `checkMessage` 字段**：有则当前是否渲染；没有则本项跳过 | 有值且非空才显示，用 `bodySmall`；没有该字段就写「本地数据层无 checkMessage，本批不做」 | 字段若存在，加一行 `Text(...).fontSize(BODY_SMALL)`；不合法则不动 |
| `BookSourceScreen.kt:607-742` 选中 / 禁用态 | 多选模式用 `isSelected`，禁用用 `isEnabled`，两者视觉必须能同时看清 | 选中态硬编码 `'#B9C8FF'`、未选边框 `'#858792'`、勾选图标 `'#151720'` | 保持视觉不变，**把三个字面量换成主题令牌**；若本地主题色与上游 `md_theme_*` 语义不同，写清差异，不许自造新色位 | 逐处替换为 `this.themeColorXxx`；替换后四个 hex 的 `grep` 必须为空 |
| `BookSourceScreen.kt:607-742` 布局顺序 | 从左到右：选择控件（多选时）/ 主列（名称 + 域名·分组 + 检查消息）/ 开关 / 行尾动作 | 本地顺序见 `:686-740`（**现取，本文不写死**） | 顺序必须与上游一致；主列用 `weight(1)` 占满剩余宽度，行尾按钮不被挤压 | 用 `Row` + `Column().layoutWeight(1)`；`layoutWeight` 与 `margin` 顺序会影响截断，改完在报告里贴一次 320vp 窄屏的截图或布局树 |

表格里第 5 行是**条件项**：本地若有 `checkMessage` 就做，没有就如实写「不做」，不许为了凑齐表格去改数据层。

### 7.3 你要交的形态

改完后一行书源的样子（自上而下）：

1. 域名分组标题（仅开关打开时）：`titleSmall` + 主题色 + 16vp 左右内边距 + 8vp 上下内边距。
2. 行本体：左侧选择控件（多选时）→ 名称（`titleMedium` 级别）→ 域名与分组（`bodySmall`，次级色）→ 检查消息（若有，`bodySmall`）→ 右侧开关 → 右侧编辑按钮 → 右侧更多按钮。
3. 发现指示器：8vp 圆点，绿 / 红二选一，**常显**。

### 7.4 验收判据（报告里贴完整输出）

```bash
cd legado-with-md3-harmonyos
# 1) 四个硬编码色值必须归零
grep -n "#B9C8FF\|#858792\|#151720\|#4CAF50" entry/src/main/ets/pages/ProfileSubPages.ets; echo "exit=$?"
# 2) 行摘要方法存在
grep -n 'rowAccessibilitySummary\|AccessibilitySummary' entry/src/main/ets/pages/ProfileSubPages.ets entry/src/main/ets/components/booksource/*.ets 2>/dev/null
# 3) 编辑快捷按钮
grep -n "'edit'" entry/src/main/ets/pages/ProfileSubPages.ets
# 4) 分组标题行
grep -n 'ListItemGroup\|domainHeader\|DomainHeader' entry/src/main/ets/pages/ProfileSubPages.ets entry/src/main/ets/components/booksource/*.ets 2>/dev/null
```

四条命令的第 1 条必须**零命中**（`exit=1`），其余三条必须各至少一条命中并能指到具体行。

### 7.5 本批的红线与已知差距

**红线（上游也没有，本地不许加）：**

- 不给书源加「每个书源自己的图标」——上游 `ui/book/source/manage/BookSourceScreen.kt` 里 `SourceIcon` 0 命中（现取复核），列表行只用动作图标 `AppIcons.Edit`（`:701`）、`AppIcons.MoreVert`（`:857`）。
- 不把行点击从「打开编辑」改成别的——上游行点击就是进编辑。
- 不调整列表整体高度、不加上游没有的分隔线。

**本地的多做（上游没有、本地有 —— 本批不动，报告里提一句）：**

- 拖拽重排：本地有，上游 `BookSourceScreen.kt` 里 `draggable` / `detectDrag` / `onDrag` **全 0 命中**（现取复核）。删属另一份任务书的范围，本批不改它，但报告要写「本地有上游没有的拖拽重排，未处理」。

---

## 八、批 2：行菜单、批量面板、分组对话框、校验配置弹层

### 8.1 要害问题

本地书源这几个「点出来才看见」的地方，形态全是自绘：行菜单是 `bindPopup` 挂一个竖排 `Column`（`ProfileSubPages.ets:729` → `SourceRowMenu :753`），批量面板是同类竖排 11 项（`BatchPanel :772`），分组名是自建 `PromptDialog`（`:784`，用两个 `Text` 当按钮）。上游是 M3 的圆角浮层菜单（`RoundDropdownMenu`）与底部 sheet（`AppModalBottomSheet`）。

这一批把四个「弹出来的面」换成 M3 形态，**共有四件事**：行菜单、批量面板、分组名对话框、校验配置弹层（后者本地根本不存在，是新建）。

### 8.2 行菜单

上游 `BookSourceItemMenu`（`BookSourceScreen.kt:844-899`）的构成，逐项：

| 序 | 上游项 | 上游条件 | 本地现状 |
| --- | --- | --- | --- |
| 1 | 置顶 | 仅 `canMoveToEdge` | 有（`SourceRowMenu :753`） |
| 2 | 置底 | 仅 `canMoveToEdge` | 有 |
| 3 | 登录 | 仅 `hasLoginUrl` | 有，条件同 |
| 4 | 搜索 | 常显 | 有 |
| 5 | 调试 | 常显 | 有 |
| 6 | 删除 | 常显 | 有，**位置不对**：本地排在第 7 位（编辑之后） |
| 7 | 启用 / 禁用发现 | 仅 `hasExploreUrl` | 有 |
| — | 编辑 | **上游菜单里没有** | 本地有第 6 项「编辑」 |

**结论：本地菜单多一项「编辑」，且删除的位置被挤后一位。** 作法：

- 把「编辑」从菜单里移除——它该出现在行尾快捷按钮上（批 1 已做）。这一项是**移动而非删除功能**，报告里要写「编辑入口从菜单移到行尾」。
- 其余六项按上表顺序重排，删除排第 6。
- 删除项的视觉：现取上游 `RoundDropdownMenuItem` 在那个位置传了什么（有没有 error 色 / 危险态参数），照抄；上游没传就保持普通项，**不许自己染红**。

菜单的壳：`UiMenuItem` / `UiMenuPanel` 现在住在 `components/UiMenu.ets`（146 行，`interface UiMenuItem` `:9`、`struct UiMenuPanel` `:54`），这是点名可改文件。

要加的两个能力（上游有、本地没有）：

1. **选中态**：上游 `SortMenuItem`（`:902-914`）给 `RoundDropdownMenuItem` 传 `isSelected = state.sort == sort` + `semantics { this.selected = ... }`。本地 `UiMenuItem` 没有 `selected` 字段。排序菜单（`sortMode`）如果走同一套菜单，必须补这个字段并在项左侧画对勾。
2. **圆角与外边距**：上游 `RoundDropdownMenu` 是 M3 圆角浮层。本地 `bindPopup` 出来的 `Column` 需要核对：圆角是否用了 `UiTokens` 的菜单圆角常量、是否贴边。**只改视觉形态，不改挂载方式**（`bindPopup` → `bindMenu` 是可选优化，做了要在报告里写清替代原因）。

### 8.3 批量面板

本地 `BatchPanel`（`:772`）是 11 项竖排。**先做一件事**：去上游找多选模式下的动作入口，现取（在 `BookSourceScreen.kt:155-260` 与 `:584-742` 两个区间里搜 `inSelectionMode`、`selectionCount`、`TopBar`）。

- 若上游多选动作在**顶栏**（选中 N 项后顶栏换成动作条），本地这个 11 项浮层就是自造形态，应改成底部 sheet（`bindSheet`）承载同样 11 项，并把「选中 N 项」计数放 sheet 头部。
- 若上游多选动作确实是**浮层菜单**，则按 8.2 的同一套 `UiMenuPanel` 改。
- **无论哪种，11 项的语义一项都不许删**——本批只换形态，不删功能。

报告里必须写出你查到的是哪一种，并贴上游那几行的原文。

### 8.4 分组名对话框

本地 `PromptDialog`（`:784`）用 `Text` + `TextInput` + 两个 `Text` 当按钮，**不是对话框**。

改成 ArkUI `AlertDialog`（本地已有 25 处用法可参照），输入区用 `components/settings/UiInput.ets`（或对应封装）。上游的分组名输入走的是什么形态，现取 `BookSourceImportGroupDialog`（`BookSourceScreen.kt:744`）确认标题文案与按钮文案，**中文文案照抄上游 `strings.xml`**，不许自拟。

### 8.5 校验配置弹层（新建）

上游 `CheckSourceBottomSheet.kt` **115 行**，签名在 `:22`，构成：

| 部件 | 上游形态 |
| --- | --- |
| 壳 | `AppModalBottomSheet(title = check_source_config)` |
| 超时 | `GlassCard { SliderSettingItem(超时) }`，默认 **180f**，范围 **0f..300f** |
| 复选框 ×5 | 搜索 / 发现 / 详情 / 目录 / 正文 |
| 依赖 | 目录的 `enabled = checkInfo`；正文的 `enabled = checkCategory` |
| 底部 | `ConfirmDismissButtonsRow`（确认 / 取消） |

本地 `CheckSource` / `sourceCheck` 全仓 **0 命中**（现取复核），这个面完全不存在。新建 `components/booksource/SourceCheckSheet.ets`：

1. 壳用 `bindSheet`（本地 20 处先例）。
2. 超时用 `components/settings/UiSlider.ets`（72 行），范围与默认值照上游。
3. 五个复选框：ArkUI 的 `Checkbox` 本地只有 3 处先例，也可以用 `UiSwitch`；**选哪个都行，但要在报告里写清并在下一次沿用同一个**。
4. 两个依赖关系必须真的实现：详情不勾 → 目录置灰不可点；目录不勾 → 正文置灰不可点。
5. **点确认之后**：弹层照做；确认之后的执行链见 1.2 的待办账本——能做到就按上游 `BookSourceCheckService.kt` 205 行接上，做不到就在报告里挂账。但**按钮不许做成假动作**：要么接上真实行为（哪怕只接一段），要么在文案上明示当前不支持，不许点了静默无反应。**不许伪造进度条 / 伪造结果。**

### 8.6 验收判据

```bash
cd legado-with-md3-harmonyos
# 1) 行菜单里不再有「编辑」项
git show HEAD:entry/src/main/ets/pages/ProfileSubPages.ets | sed -n '/SourceRowMenu/,/^  }/p' | grep -n '编辑'
# 2) 校验弹层文件存在且能编译
ls -l entry/src/main/ets/components/booksource/SourceCheckSheet.ets
grep -c 'bindSheet' entry/src/main/ets/components/booksource/SourceCheckSheet.ets
# 3) 上游根本不存在校验链，本地也不该凭空多出执行代码
grep -rn 'checkSource\|validateSource' entry/src/main/ets --include=*.ets
```

第 1 条命令的输出必须是**空**（菜单里没有「编辑」二字）；第 2 条两个命令都要有输出；第 3 条若零命中就是执行链没接，若命中就说明你接了——**接了不算超范围**，但报告要写清接到哪一步、哪些没做（见 8.7 账本）。

### 8.7 本批的已知差距与红线

**已知差距（上游有、本轮不做 —— 记账）：**

- 换源 sheet：上游 `ChangeSourceSheet.kt` 603 行 + `ChangeBookSourceComposeViewModel.kt`。本批行菜单里若有「换源」项，**要么按上游做出真 sheet，要么在报告里挂账并说明为什么没做**；不许留一个点了没反应的项。
- 校验执行链：上游 `BookSourceCheckService.kt` 205 + `BookSourceCheckRepository.kt` 249。本批只做弹层；确认后的执行链记账（见 8.5 第 5 点：**按钮不许做成假动作**）。

**红线：**

- 不删掉批量面板任何一项功能（只换形态）。
- 不改 `bindPopup` 的数据绑定方式（`menuRowUrl === row.source.bookSourceUrl`）——这是本地现成的正确机制，换了会引入 bug。

---

## 九、批 3：书源编辑页

### 9.1 要害问题

上游编辑页是**六段式的表单卡片流**：每个字段是一张卡片，显示 label 与当前值的摘要，点开底部 sheet 才编辑；底部有保存 FAB，顶栏有「保存并调试」。本地是把输入框直接铺在滚动里（`BookSourceEditPage.ets:334` 的 `FieldRow`），没有卡片、没有 sheet、没有 FAB、没有保存按钮，顶栏只有一个「更多」。

一屏里几十个输入框同时可见，是「编辑页看起来差远了」的全部原因。这一批是四批里工作量最大的一批。

### 9.2 上游形态 → 本地现状 → 你要做成什么

| 上游锚点 | 上游形态 | 本地现状 | 你要做成什么 |
| --- | --- | --- | --- |
| `BookSourceEditScreen.kt:98` 起 `GlassMediumFlexibleTopAppBar` | 返回图标 + 标题 + **两个** action：`TopBarActionButton(BugReport)` = 保存并调试、`TopBarActionButton(MoreVert)` = 更多菜单（`:373`） | `editActionsSlot`（`:366`）只有一个 `TopBarButton({ icon: 'more' })` | 顶栏补「保存并调试」按钮，图标与上游 `Icons.Default.BugReport` 对应（本地 `AppGlyph` 里找；没有就报「缺图标」）；两个 action 的**顺序**照上游：调试在前、更多在后 |
| `BookSourceEditScreen.kt:117` `AppTabRow` | M3 分段 tab 条，六段：基本 / 搜索 / 发现 / 详情 / 目录 / 正文 | `TAB_NAMES`（`:19`）文案已一致；但渲染是 ArkUI `Tabs` 的默认文字条（左对齐、无分段底） | tab 条改成 M3 分段样式（选中段有 pill 底色）；顺序与文案一字不改；超宽时可横滑 |
| `BookSourceEditScreen.kt:131` `HorizontalPager` | 横滑切页，与 tab 条双向同步 | ArkUI `Tabs` 自带滑动与 `tabBar` 联动 | 保留 `Tabs` 的滑动；**别改成 `Swiper`**——`Tabs` 已经双向同步，换容器会丢联动 |
| `BookSourceEditScreen.kt:124` `AppFloatingActionButton(保存)` | 右下角圆形 FAB，只做保存 | 无 FAB 先例（全仓 `FloatingActionButton` 0 命中） | 新建一个可复用 FAB：圆形、主题色容器、阴影按 M3 elevation、命中区 ≥48vp；保存逻辑沿用本地现有保存函数（现取它叫什么） |
| `BookSourceEditScreen.kt:194` / `:322` `SourceEditFieldCard` | 卡片：label（小字次级色）+ 值摘要（正文色、单行省略）+ 点击整卡开 sheet | `FieldRow`（`:334`）：`Text(label)` + `TextArea`/`TextInput` 直接可见，`borderRadius(8)`、multiline 高度 72 | 换成卡片：label + 值摘要 + 点击开 sheet。**字段的 `path` 映射机制一行不改**（`interface FieldSpec { path, label, multi }` 是数据契约） |
| `BookSourceEditScreen.kt:221` `SourceEditFieldSheet` | 底部 sheet 内编辑：标题 = 字段 label，输入区可多行，底部确认 | 无 sheet | 用 `bindSheet`（本地 20 处先例）做单一通用 sheet，按 `spec.multi` 决定单行/多行；确认后回写到同一个 `path` |
| `BookSourceEditScreen.kt:255` `BookSourceOptions` | 编辑页内的「选项」区（变量等） | `VariablePanelBuilder`（`:416`）已存在 | 保留现有变量面板，只把它放进卡片流里的位置与上游对齐（现取上游 :255 上下看它在第几个 tab、什么位置） |
| `BookSourceEditScreen.kt:61` 外层 | `AppScaffold` + `nestedScroll(scrollBehavior.nestedScrollConnection)` —— 顶栏随列表滚动折叠 | 固定顶栏 | 折叠机制用本地现成的 `CollapsingSettingsHeader` + `HEADER_COLLAPSE_THRESHOLD` / `HEADER_EXPAND_THRESHOLD`；折叠行为必须实现（滚动后顶栏高度变化），折叠动画不单独出判据，但**不许因此不做折叠** |

### 9.3 实施顺序（不要跳步）

1. 先量基数：

```bash
cd legado-with-md3-harmonyos
grep -c 'FieldRow(' entry/src/main/ets/pages/BookSourceEditPage.ets
grep -c 'TextInput(\|TextArea(' entry/src/main/ets/pages/BookSourceEditPage.ets
grep -n 'TAB_NAMES' entry/src/main/ets/pages/BookSourceEditPage.ets
```

   本文实测：文件 456 行、`TAB_NAMES` 在 `:19`、`FieldRow` 在 `:334`。`FieldRow(` 与输入框的**出现次数由你现取**——本文没逐个数过，所以本文里不写这个数字，**你的实测值才是值**。

2. 先做卡片与 sheet，把 `FieldRow` 的每一处调用换成卡片；此步完成后输入框应当**只剩 sheet 内那一处**。
3. 再做 tab 条与 FAB、顶栏两个 action。
4. 最后做折叠顶栏。

### 9.4 验收判据

```bash
cd legado-with-md3-harmonyos
# 1) FieldRow 不再被直接使用（要么改名成 FieldCard，要么调用归零）
grep -n 'FieldRow(' entry/src/main/ets/pages/BookSourceEditPage.ets
# 2) 输入控件只剩 sheet 内的少数几处（本文不预设数字，报告里贴现值与改前对比）
grep -c 'TextInput(\|TextArea(' entry/src/main/ets/pages/BookSourceEditPage.ets
# 3) FAB 与两个顶栏 action
grep -n 'FloatingButton\|Fab\|BugReport\|保存并调试' entry/src/main/ets/pages/BookSourceEditPage.ets
# 4) 六个 tab 名字没被改
grep -n "'基本'\|'搜索'\|'发现'\|'详情'\|'目录'\|'正文'" entry/src/main/ets/pages/BookSourceEditPage.ets
```

第 1 条要么零命中、要么只剩声明处；第 2 条的改后值必须**远小于**改前值（把两个数并列写进报告）；第 3 条必须能看到 FAB 与「保存并调试」；第 4 条六行必须都在。

### 9.5 本批的已知差距与红线

**红线（上游也没有，不许加）：**

- 不给字段加逐字段校验、不加上游没有的提示——上游 `BookSourceEditScreen.kt` / `BookSourceEditViewModel.kt` 里 `isValid` / `validate` / `checkMessage` 全 0 命中（现取复核），只有保存失败时的 `BookSourceEditViewModel.kt:240-242` `ShowMessage`。
- 不改任何字段的 `path`、不改保存的数据结构——这是本地数据契约，改它会让已存字段全错位。

**已知差距（上游有、本轮看情况做）：**

- 保存失败提示：上游 `:240-242` 有；本地有没有等价物现取复核，没有就补一句提示（按 5.4 申报）。
- 换源、登录入口：上游编辑页有「换源」；本地没有，记账。
- 「更多」菜单：上游用 `AppIcons.MoreVert`（`BookSourceScreen.kt:857`）+ `RoundDropdownMenu`（`:281`），**不存在名为 `MoreMenuBuilder` 的类**（上游全仓 0 命中）。本地变量面板 `VariablePanelBuilder` 与本项无关，不要按旧文里的错名去找。

---

## 十、批 4：调试页与登录页

### 10.1 要害问题

本地这两个页面的**功能方法都在**（`start :103` / `stop :105` / `clear :111`），缺的是入口形态：调试页没有 FAB、过滤 chip 是自绘且硬编码两个色值；登录是被路由到一个独立页面，而上游是**在书源页拉起的底部 sheet 三态**。

这一批改形态，不改网络与登录逻辑。

### 10.2 调试页对照

| 上游锚点 | 上游形态 | 本地现状 | 你要做成什么 |
| --- | --- | --- | --- |
| `BookSourceDebugScreen.kt:48` 起顶栏 | `GlassMediumFlexibleTopAppBar(title = 调试)` + 一个 action：`TopBarActionButton(ClearAll)` → 清空 | `clear()`（`:111`）存在；**顶栏有没有挂这个 action 现取** | 顶栏挂「清空」action（上游图标 `Icons.Default.ClearAll`），点击走已有 `clear()` |
| `BookSourceDebugScreen.kt:152` `DebugControls` | 开始 / 停止的入口是**右下 FAB**，图标在 `PlayArrow` 与 `Stop` 之间切换 | `start`/`stop` 存在；入口形态现取 | 用批 3 建的那个 FAB 组件（点名可复用），图标随运行状态切换；不许在页面里再画一个自造按钮 |
| `BookSourceDebugScreen.kt:207` `DebugChipRow` | 四档 `BookSourceDebugFilter`：All / Messages / Sources / Errors，每档 `ToggleChip(label, selected, onToggle)`，选中态来自主题色 | `ChipBuilder` 硬编码 `'#FFFFFF'` 与 `'#D32F2F'`；`filter` 出现 4 次 | 四档数量与**语义**先与上游核对（本地四档是不是同样的四种）；把两个 hex 换主题色令牌；chip 的选中/未选视觉按 M3（选中填主题色容器 + 文字对比色） |
| `BookSourceDebugScreen.kt:220` `DebugEntryCard` | 每条日志是一张卡片（类型、来源、消息、时间） | 有列表 + 详情浮层（`selectedEntry()`） | 条目卡片化，字段顺序照上游；**详情浮层保留**（上游点条目也是看详情，形态不同不算新增） |
| `BookSourceDebugScreen.kt:62-66` | 新条目到达时自动滚到末条（`animateScrollToItem(visibleEntries.lastIndex)`） | 现取有无 | 用 `List` + `Scroller`，新条目 push 后 `scrollToIndex(count-1)`；**用户手动上滚后不要再强行拉回**（上游是全量可见列表自动滚，这里必须按「列表末尾」处理，写清你的实现） |

### 10.3 登录页对照

| 上游锚点 | 上游形态 | 本地现状 | 你要做成什么 |
| --- | --- | --- | --- |
| `SourceLoginSheets.kt:60` `SourceLoginSheetHost` | 一个宿主，按状态三选一：`state.loading` → sheet + `CircularProgressIndicator`；`mode == Web` → `SourceLoginWebSheet`（`:271`）；else → `SourceLoginFormSheet`（`:109`） | 独立页面 `pages/SourceLoginPage.ets`（189 行）+ 独立页面 `pages/SourceWebPage.ets`（74 行） | 把登录入口改成**从书源页拉起的底部 sheet**，sheet 内部三态切换。若改路由牵扯过大，允许先做「页面内三态」（同一页用条件渲染切三态），**必须在报告里写清选了哪种、上游与你的差异** |
| `SourceLoginSheets.kt:109` 表单 | 字段表单 + 提交 | 现有表单内容（189 行内） | 内容一行不删；只换成 sheet 内的排布；提交按钮走已有逻辑 |
| `SourceLoginSheets.kt:271` Web 登录 | 内嵌 Web 视图 | `SourceWebPage.ets` 74 行 | Web 视图保留，放进三态之一；cookie 抓取逻辑不动 |
| `MarkdownSheet`（登录说明）+ `AppLogSheet` | 说明 sheet 带「复制」按钮（`MediumTonalButton(ContentCopy)`）；日志 sheet | 现取本地有无说明与日志入口 | 有则改形态，没有则**照上游补出手入口**（这是新入口，不是新功能；报告里单列） |
| `SourceLoginRow :195` | 登录相关的一行信息（状态 / 账号） | 现取 | 按上游字段顺序呈现 |

### 10.4 路由改动的许可边界（重要）

若登录要从独立页面改成 sheet，你需要改 `pages/Index.ets` 里 **`SOURCE_LOGIN` 那个分支的接线**。

- 允许：只改该分支的跳转与被调方（现取行号，确认它引的是 `SourceLoginPage`）。
- **改动范围限在 `SOURCE_LOGIN` 这一个分支内**：不许改其它分支、不许重排路由表。`main_pages.json` 若确实要加路由，按 5.4 申报，并先看别人有没有在改。
- 报告里必须贴出你改的那几行（`git diff` 片段）。

### 10.5 验收判据

```bash
cd legado-with-md3-harmonyos
# 1) 调试页两个硬编码色值归零
grep -n "#FFFFFF\|#D32F2F" entry/src/main/ets/pages/BookSourceDebugPage.ets; echo "exit=$?"
# 2) 调试页与编辑页共用同一个 FAB 组件
grep -rn 'FloatingButton\|AppFab\|FabButton' entry/src/main/ets --include=*.ets | head
# 3) 清空与开始/停止仍在
grep -n 'clear()\|start()\|stop()' entry/src/main/ets/pages/BookSourceDebugPage.ets
# 4) 登录三态存在
grep -n 'loading\|SourceLoginMode\|Web' entry/src/main/ets/pages/SourceLoginPage.ets | head -20
```

第 1 条必须零命中；第 2 条必须显示出**同一组件被两处使用**；第 3、4 条要有输出。

### 10.6 本批的已知差距与红线

**已知差距（上游有、本轮不做 —— 记账）：**

- 登录改成从书源页拉起的 sheet：10.4 已许可改 `pages/Index.ets` 的 `SOURCE_LOGIN` 分支。能做就按上游 `SourceLoginSheets.kt` 384 行做，做不完在报告里挂账，**不许把「要动 Index.ets」当成不做的理由**。

**红线（不许改）：**

- 不改登录的网络请求与 cookie 存取——这是已跑通的运行时行为，改了会破坏登录。
- 不改调试页与引擎的连接方式（WebSocket 协议照旧）。
- 不给调试页加严重等级筛选之外的新维度——上游 `BookSourceDebugScreen.kt` 316 行里没有别的筛选维度。

---

## 十一、收尾验收（四批做完一次性跑）

```bash
cd legado-with-md3-harmonyos
# 1) 四批提交都在
git log --oneline -6
# 2) 五个界面行数（与 6.1 的开工值对比）
for f in pages/ProfileSubPages.ets pages/BookSourceEditPage.ets pages/BookSourceDebugPage.ets pages/SourceLoginPage.ets pages/SourceWebPage.ets; do
  printf '%6d  %s\n' "$(wc -l < entry/src/main/ets/$f)" "$f"
done
# 3) 四个硬编码色值与调试页两个必须全归零
grep -rn "#B9C8FF\|#858792\|#151720\|#4CAF50\|#D32F2F" entry/src/main/ets/pages/ProfileSubPages.ets entry/src/main/ets/pages/BookSourceDebugPage.ets entry/src/main/ets/components/booksource/ 2>/dev/null; echo "exit=$?"
# 4) 新建的组件都真的被 import 了（没有死文件）
grep -rn 'components/booksource/' entry/src/main/ets --include=*.ets | grep -v '^entry/src/main/ets/components/booksource/'
```

第 3 条必须零命中；第 4 条里每个 `components/booksource/*.ets` 至少被一处 import，**新建了却没人用的文件等于白写**。

最后再跑一次完整构建（命令见 5.6），把两行结论抄进报告。

## 十二、硬约束

1. **每条断言必须带 `文件:行号`。** 写「上游是这样」就要给上游行号；写「本地是这样」就要给本地行号。只给结论不给行号的不算证据。
2. **写「本地没有 X」「XX 不存在」「全仓 0 处」时，同段必须贴：搜索根路径 + 完整命令（含 `2>&1`）+ 完整输出。** 不许吞 stderr，不许只写结论。本文里出现的 0 命中都是这么来的。
3. **不许把「没做」写成「做了」，不许把「没验」写成「已验证」。** 没上机就写「未上机」。
4. **数字口径与数字写在同一句。** 例：「`ProfileSubPages.ets`（工作副本，改前）6991 行」——文件范围、HEAD 还是工作副本、次数还是文件数，缺一个就是口径不清。
5. **你的实测与本文数字冲突时，先解释差异再写新的**，不许两个数并存。本文所有数字是 2026-11-21 22:40 前后的快照。
6. **上游仓 `N:/HarmonyProjects/legado-with-MD3` 只读**：不许 `git add` / `commit` / `checkout` / `reset`，不许改它的任何文件。
7. **不许 push。** 你的四个提交留在本地，由用户决定何时推送。
8. **可改范围按 5.4 的申报制执行**：名单外文件可以动，但要在报告里写清「动了哪个文件、为什么」。`data/`、`model/`、`bookSource/` 与 `main_pages.json` 都不是禁区，唯一要停下的是「另一个会话正在写同一文件」。

## 十三、完成态（逐条勾，缺一条就不算完成）

- [ ] 四批各自一个提交，`git log --oneline -6` 能看到四条，提交信息含 `type(scope)` 与中文描述
- [ ] 每批都跑过构建，报告里有四组 `CompileArkTS after ...` 与 `BUILD SUCCESSFUL in ...`
- [ ] 批 1 的四个硬编码色值归零，`grep` 输出为 `exit=1`
- [ ] 批 1 的行无障碍摘要是六段 `listOfNotNull` 顺序，且贴出了上游 `:622-631` 原文
- [ ] 批 2 的行菜单里没有「编辑」项，「编辑」只出现在行尾按钮上
- [ ] 批 2 的校验弹层文件存在，且报告里写明「执行链未接」
- [ ] 批 3 的输入控件数量改前改后并列（两个具体数字）
- [ ] 批 4 的调试页与编辑页 import 了**同一个** FAB 组件
- [ ] 报告四块齐全（改动表 / 验收 grep / 构建两行 / 没做的与没验的）
- [ ] 报告里每一条「没做」都写了原因，每一条「没验」都写了为什么没验

## 十四、如果卡住

| 卡点 | 你会看到什么 | 怎么办 |
| --- | --- | --- |
| 构建报 `spawn EPERM` | hvigor 起不来 | 加 `sandbox_permissions: danger-full-access` 重试；`hdc` **不需要**提权，别整类操作都申请 |
| 构建报 `UP-TO-DATE` 但代码明明改了 | 增量缓存没识别 | 删 `entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache` 三目录重跑 |
| 提交后发现有别人的文件被带进去 | `git show --stat` 里出现你没改的路径 | 立即 `git reset --soft HEAD~1` → `git reset -q` 全卸载 → 只 add 自己的 → 重提交 → **把对方原来的暂存重新 add 回去** |
| `tools.write` 报 `file has not been read` | 二次写同一路径 | 换新文件名，或用 python 读-改-写并 `assert s.count(old) == 1` |
| 上游某个形态找不到 | 搜不到 | 写「未查到」+ 你搜的命令与输出，**不许写「应该没有」** |
| `bindPopup` 改 `bindMenu` 后点不出来 | 菜单不弹 | 退回 `bindPopup` + 改视觉，报告里写清为什么退 |
| FAB 与 `bindSheet` 冲突 | 点 FAB 弹不出 sheet | 检查 FAB 是否在 sheet 的遮罩层内；报告里写清层级处理 |

**别人看的是你写下的行号与命令输出，不是你的判断。**
