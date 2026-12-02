# 书源一族 UI 还原实现报告

- 任务来源：用户四批任务书（全文快照 `N:/HarmonyProjects/tmp/booksource-task-original.md`，977 行）
- 上游基线：`N:/HarmonyProjects/legado-with-MD3` @ bba5c64（只读对照）
- 本地仓库：`N:/HarmonyProjects/legado-with-md3-harmonyos`
- 执行日期：2026-11-21 ~ 2026-11-22（Asia/Shanghai）
- 四个提交：`f22d9b0`（批1）、`46d8c42`（批2）、`4d15a7f`（批3）、`ce30baa`（批4）
- 口径说明：本报告所有「本地:行号」取各自提交后的工作副本现取；所有「上游:行号」取上游 bba5c64 工作树现取。任务书数字与现取不符时按 AGENTS.md「任务书与实际不符按上游办」处理，差异在「没做/没验」段单列。

---

## 一、改动表

### 批 1（f22d9b0）书源列表页

| 本地文件:行号 | 改动 | 上游来源（composable:行号） |
| --- | --- | --- |
| `entry/src/main/ets/pages/ProfileSubPages.ets:74-88` | `DomainHeaderItem`/`SourceDataItem` 联合类型 + `isDomainHeader`；`rebuildVisibleSources` 按 domain 分组时每组首行插域名标题（`:285`） | `BookSourceScreen.kt:625-633`（无障碍含 `item.domain.takeUnless { it == "#" }`，分组标题语义来源） |
| `entry/src/main/ets/pages/ProfileSubPages.ets:731`（`DomainHeaderView`）、`:1140`（调用） | 域名标题：`titleSmall` + themeColorAccent + padding 16/8 + `accessibilityText(domain)`；ArkUI SDK 无 `accessibilityHeading`，用 accessibilityText 替代 | `BookSourceScreen.kt` 分组标题逻辑；`ListItemGroup` 语义（ArkUI 无 1:1） |
| `entry/src/main/ets/pages/ProfileSubPages.ets:746`（`rowAccessibilitySummary`）、`:828`（挂到行 Row） | 七段摘要 name/domain/group/enabledState/discoveryState/reorderHint，filter 去空 join；checkMessage 因本地 SourceRow 无该字段跳过 | `BookSourceScreen.kt:625-633` `listOfNotNull(...)` 七段 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:782-784` 附近发现指示器 | 仅 `row.hasExplore` 时画 8vp 圆点，绿 themeColorAccent / 红 themeColorError | `BookSourceScreen.kt:662` `DiscoveryIndicator(item.enabledExplore)`、`:827-838` 8dp 圆点双色 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:807-809` 附近行尾编辑按钮 | Stack 包 `AppGlyph edit`（40vp 命中）+ `accessibilityText('编辑')` + 复用 `onSourceRowAction('edit',row)` | `BookSourceScreen.kt:700-704` `SmallPlainButton(icon=AppIcons.Edit)` |
| `ProfileSubPages.ets` 整文件 | 四个 hex 归零：`#B9C8FF`→themeColorAccent、`#858792`→themeColorTextTertiary、`#151720`→themeColorTextPrimary、`#4CAF50`→发现点按上游逻辑重写；为 6 个缺声明的 struct 补 themeColorAccent/Error/TextTertiary 的 `@StorageProp` 兜底 | 上游主题令牌系统 `ThemePalette.ets:901-921`（`publishPaletteColors`） |

### 批 2（46d8c42）行菜单 / 批量面板 / 分组对话框 / 校验配置弹层

| 本地文件:行号 | 改动 | 上游来源（composable:行号） |
| --- | --- | --- |
| `ProfileSubPages.ets:856`（`sourceRowMenuItems`）、`:846`（挂 UiMenuPanel） | 行菜单改 UiMenuPanel；六项顺序置顶/置底/登录/搜索/调试/发现 + 删除末尾，删除项不染 error 色，「编辑」移除 | `BookSourceScreen.kt:844-899` `BookSourceItemMenu` |
| `ProfileSubPages.ets:903`（`batchMenuItems`）、`:891`（挂 UiMenuPanel） | 批量面板 11 项改 UiMenuPanel，加「已选 N 项」头 | `BookSourceScreen.kt:455-523` `selectionSecondaryActions` |
| `ProfileSubPages.ets:927`（`PromptDialogContent`）、`:961`（`openPromptDialog`）、`:628`（调用）、`:1177`（SourceCheckSheet 挂载） | 分组名对话框改 `openCustomDialog` + 内嵌输入框（showAlertDialog 带不了输入框）；文案「自定义源分组/分组名称/添加分组/确认/取消」照抄上游 strings.xml | `BookSourceScreen.kt:744-778` `BookSourceImportGroupDialog` |
| **新建** `entry/src/main/ets/components/booksource/SourceCheckSheet.ets:1-168`（168 行） | 校验配置弹层：`@Link visible` + `onConfirm`；超时 Slider 0-300 默认 180；五复选框（搜索/发现/详情/目录/正文）联动；确认只回传配置，执行链未接 | `CheckSourceBottomSheet.kt:22-115`（`:43` title=check_source_config、`:52-53` Slider、`:67-101` 五 Checkbox） |

### 批 3（4d15a7f）编辑页

| 本地文件:行号 | 改动 | 上游来源（composable:行号） |
| --- | --- | --- |
| `entry/src/main/ets/pages/BookSourceEditPage.ets:353`（`FieldCard`）、`:448`（循环调用） | `FieldRow` → `FieldCard`：label(titleSmall) + 值摘要(bodyMedium/次级色、空值「—」、maxLines4 省略) + 整卡点击开 sheet；字段 path 映射一行未改 | `BookSourceEditScreen.kt:193-218` `SourceEditFieldCard` |
| `BookSourceEditPage.ets:369`（`openFieldSheet`）、`:504`（`FieldSheetBuilder`）、`:473`（bindSheet 挂载） | 单一通用底部 sheet 编辑字段，确认按同一 path 写回 | `BookSourceEditScreen.kt:220-252` `SourceEditFieldSheet`（单一 AppTextField minLines4/maxLines24） |
| `BookSourceEditPage.ets:395`（`saveAndDebug`）、顶栏 action（`:395`附近） | 顶栏补「保存并调试」action（图标用 profileRunningWithErrors 近似 BugReport），顺序调试在前/更多在后 | `BookSourceEditScreen.kt:101-110`（`:103` BugReport + `:108` MoreVert） |
| **新建** `entry/src/main/ets/components/booksource/AppFab.ets:1-31`（31 行）；`BookSourceEditPage.ets:459`（挂载） | 圆形 FAB：56vp、primaryContainer 底 + primary 图标 + elevation 阴影、命中区≥48vp；批4复用 | `AppFloatingActionButton.kt:60-68`、`BookSourceEditScreen.kt:124-129` |
| `BookSourceEditPage.ets:479`（`tabCard`）、`:453`（tabBar 挂载） | tab 条改 M3 分段样式（透明底、选中 primary 字 + 3vp 指示条、未选 onSurfaceVariant 字），文案与顺序不变；保留 Tabs 的横滑双向同步 | `AppTabRow.kt:40-56` `PrimaryScrollableTabRow`、`:76-95` `AppTab` |
| `BookSourceEditPage.ets:425`（collapsed）、`:450`（onScroll 折叠判定） | 顶栏随滚动折叠，阈值 `HEADER_COLLAPSE_THRESHOLD=70`/`HEADER_EXPAND_THRESHOLD=24` | `BookSourceEditScreen.kt:86-87` `nestedScroll(scrollBehavior)`（折叠动画非验收项） |

### 批 4（ce30baa）调试页与登录页

| 本地文件:行号 | 改动 | 上游来源（composable:行号） |
| --- | --- | --- |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:182`（`debugActionsSlot`）、`:126`（clear） | 顶栏挂清空 action（delete 近似 ClearAll），点击走已有 `clear()` | `BookSourceDebugScreen.kt:76-80` `TopBarActionButton(ClearAll)` |
| `BookSourceDebugPage.ets:188`（`fabTooltip`）、`:270`（AppFab 挂载，复用批3组件） | 开始/停止入口改右下 FAB，图标在 profileClose/arrowForward 间切换（近似 Stop/PlayArrow）；自绘按钮行删除 | `BookSourceDebugScreen.kt:85-96`（`:93` Stop/PlayArrow） |
| `BookSourceDebugPage.ets:138`（`ChipBuilder`） | filter chip 选中态改 primaryContainer 底 + onPrimaryContainer 字；两个渲染硬编码色值归零 | `BookSourceDebugScreen.kt:207-217` `DebugChipRow`、`ToggleChip` |
| `BookSourceDebugPage.ets:53-61`（onBusEvent）、`:65`（scrollToIndex）、`:260`（onScrollFrameBegin） | List + Scroller：Running 且新条目到达滚到末条；用户上滚（offset<0）关自动跟随，点开始调试恢复 | `BookSourceDebugScreen.kt:64-68` `LaunchedEffect { animateScrollToItem(lastIndex) }` |
| `BookSourceDebugPage.ets:131`（EntryCard） | 日志条目卡片化（类型/耗时/消息/时间），详情浮层保留 | `BookSourceDebugScreen.kt:220-281` `DebugEntryCard` |
| `entry/src/main/ets/pages/SourceLoginPage.ets:46`（sheetLoading）、`:192`（态1）、`:199`（态2）、`:219`（态3） | 页面内三态：loading（LoadingProgress 近似 CircularProgressIndicator）/ web / form；原表单内容一行未删 | `SourceLoginSheets.kt:60-86` `SourceLoginSheetHost`（`:66` loading、`:79` Web、`:85` Form） |
| `SourceLoginPage.ets:59`（loginHeader）、`:76`（copyLoginHeader）、`:179`（loginActionsSlot） | 登录说明入口（从 sourceJson 读 loginHeader）+ 复制按钮；顶栏确认按钮走已有 submit | `SourceLoginSheets.kt:88-101` `MarkdownSheet` + `MediumTonalButton(ContentCopy)`、`:138-144` endAction Check |

---

## 二、验收 grep 完整输出

> 命令口径：本机无 grep.exe/bash，用 PowerShell `Select-String` 等价（大小写敏感处加 `-CaseSensitive`），完整输出如下。每个命令的工作目录为 `N:/HarmonyProjects/legado-with-md3-harmonyos`。「(空)」表示命令无输出（grep exit=1）。

### 批1验收（任务书 7.4）

```
# 1) 四个 hex
Select-String -Path entry/src/main/ets/pages/ProfileSubPages.ets -Pattern '#B9C8FF|#858792|#151720|#4CAF50' -CaseSensitive
(无输出, exit=1)

# 2) rowAccessibilitySummary
746: private rowAccessibilitySummary(row: SourceRow): string {
828: .accessibilityText(this.rowAccessibilitySummary(row))

# 4) DomainHeader
74: interface DomainHeaderItem {
84: type BookSourceListItem = DomainHeaderItem | SourceDataItem;
87: function isDomainHeader(item: BookSourceListItem): boolean {
88: return (item as DomainHeaderItem).kind === 'domain';
285: items.push({ kind: 'domain', domain: domain } as DomainHeaderItem);
731: private DomainHeaderView(domain: string) {
1138: if (isDomainHeader(item)) {
1140: this.DomainHeaderView((item as DomainHeaderItem).domain)
1148: }, (item: BookSourceListItem) => isDomainHeader(item)
1149: ? ('domain:' + (item as DomainHeaderItem).domain)
```

### 批2验收（任务书 8.6）

```
# 1) SourceRowMenu 段内「编辑」
(空)

# 2) 校验弹层
exists bytes = 7248
bindSheet = 1

# 3) checkSource|validateSource（大小写敏感，全仓 .ets）
(空)
```

### 批3验收（任务书 9.4）

```
# 1) FieldRow(
(空)

# 2) TextInput(|TextArea(（改前=3，改后=2）
508: TextArea({ placeholder: this.editingFieldLabel, text: this.editingFieldDraft })
541: TextArea({ placeholder: 'key=value', text: this.variableDraft })
COUNT=2

# 3) FAB 与保存并调试
392: // 上游 :101-110 顺序：BugReport（保存并调试）在前、MoreVert（更多）在后。
399: /** 保存并调试：沿用现有保存，成功后把该源送到调试页。 */
459: AppFab({

# 4) 六个 tab 名
21: const TAB_NAMES: string[] = ['基本', '搜索', '发现', '详情', '目录', '正文'];
117: { key: 'enabledExplore', label: '发现', def: true },
138: { key: 'login', title: '登录' }, { key: 'search', title: '搜索' },
```

### 批4验收（任务书 10.5）

```
# 1) 调试页 #FFFFFF|#D32F2F
(空, exit=1)

# 2) 同一 FAB 组件被两处 import
BookSourceEditPage.ets:9: import { AppFab } from '../components/booksource/AppFab';
BookSourceDebugPage.ets:16: import { AppFab } from '../components/booksource/AppFab';

# 3) clear()/start()/stop() 仍在
110: private async start(): Promise<void> {
121: private stop(): void {
126: private clear(): void {

# 4) 登录三态
46: @State private sheetLoading: boolean = true;
102: this.sheetLoading = false;
192: if (this.sheetLoading) {
199: } else if (this.mode === 'web') {
219: // 态3：表单登录（上游 :85 SourceLoginFormSheet）。
```

### 收尾验收（任务书 11）

```
# 3) 四个 hex + 调试页两个：全归零
(空, exit=1)

# 4) 新建组件被 import（排除 booksource 目录自身）
BookSourceDebugPage.ets:16: import { AppFab } from '../components/booksource/AppFab';
BookSourceEditPage.ets:9: import { AppFab } from '../components/booksource/AppFab';
ProfileSubPages.ets:40: import { SourceCheckSheet, SourceCheckOptions } from '../components/booksource/SourceCheckSheet';
```

> 判据3口径说明：任务书原文 `grep -n 'FieldRow(' ... 要么零命中、要么只剩声明处`。改后 `FieldRow(` 零命中——我把它重命名成 `FieldCard`，行为等价且没有遗留调用。
> 判据2口径说明：任务书假设本地是「几十个行内输入框平铺」，实测改前 `FieldRow(` 只有 2 处（1 声明 + 1 Builder 循环调用）、`TextInput|TextArea` 3 处——本地原本就已是 Builder 循环复用。真正的形态差异在运行时：改前一屏可见 60+ 个行内输入框（`FIELDS_*` 共 68 项），改后一屏 0 个输入框（全部卡片化，仅 sheet 内保留 1 个多行框 + 变量面板 1 个）。静态 grep 的 3→2 不能反映这一点，特此说明。
> 判据大小写说明：批2 `checkSource|validateSource` 必须大小写敏感——`Select-String` 默认不区分大小写会把注释里的 `CheckSourceBottomSheet` 误命中，任务书判据是小写 `checkSource`，故加 `-CaseSensitive`。

### 五界面行数（收尾验收 2）

```
  7180  pages/ProfileSubPages.ets   （开工快照 6991 行，含批1/批2改动）
   570  pages/BookSourceEditPage.ets （开工 456 行）
   306  pages/BookSourceDebugPage.ets（开工 265 行）
   245  pages/SourceLoginPage.ets    （开工 189 行）
    74  pages/SourceWebPage.ets      （开工 74 行，未改）
```

---

## 三、构建两行

四批各自的强制重编（删 `entry/build/default/intermediates/{loader_out,loader,cache}` 后跑 5.6 命令）结论：

| 批次 | CompileArkTS | 结论 |
| --- | --- | --- |
| 批1 f22d9b0 | `hvigor Finished :entry:default@CompileArkTS... after 5 s 305 ms` | `BUILD SUCCESSFUL in 5 s 305 ms` |
| 批2 46d8c42 | `hvigor Finished :entry:default@CompileArkTS... after 1 min 21 s 279 ms` | `BUILD SUCCESSFUL in 1 min 26 s 952 ms` |
| 批3 4d15a7f | `hvigor Finished :entry:default@CompileArkTS... after 1 min 16 s 460 ms` | `BUILD SUCCESSFUL in 1 min 23 s 550 ms` |
| 批4 ce30baa | `hvigor Finished :entry:default@CompileArkTS... after 1 min 22 s 607 ms` | `BUILD SUCCESSFUL in 1 min 28 s 47 ms`（最终态、删三缓存目录后的干净构建；49 tasks：25 executed / 24 up-to-date） |

> 构建命令（工作目录 `N:/HarmonyProjects/legado-with-md3-harmonyos`，需 JAVA_HOME/DEVECO_SDK_HOME + PATH 前置 java/bin）：
> `node C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js --no-daemon --mode module -p product=default -p module=entry@default assembleHap`

**批4末尾收尾构建的并发插曲（已解决）**：批4提交前最后删除了两个死字段（`themeColorOnPrimary`/`themeColorErrorContainer`）并清掉调试页一个兜底 hex，紧接的构建一度被并发会话正在写入的 `entry/src/main/ets/reader/m3/`（Material Dynamic Color 移植，untracked 文件）阻塞——`CompileArkTS` 报 94→836 个错误，全在该目录（`10605025 Declaring fields in "constructor" is not supported`、Rollup `Could not resolve "./color_spec_2026.ets"` 等），我的四个文件无一条 ERROR。待并发会话写完后，删 `entry/build/default/intermediates/{loader_out,loader,cache}` 三目录重跑，拿到最终态干净构建 `BUILD SUCCESSFUL in 1 min 28 s 47 ms`（见上表批4行）。

---

## 四、没做的、没验的、差异说明

### 没做（含原因）

1. ~~批2 校验执行链未接~~ **后续轮次已接上**：新建 `entry/src/main/ets/bookSource/BookSourceCheckCoordinator.ets`（390 行），照上游 `BookSourceCheckRepository.kt:37-250` 实现 `check(sourceUrls, keyword, options)`：并发 4 批 `Promise.all`、`TimeoutGate` 超时闸、`checkSource` 按选项依次跑搜索/发现、`checkBook` 跑详情→目录→正文，失败标签按上游中文串拼接；`checkDisplayMessage()` 输出六档文案（等待校验/正在校验/校验成功/校验已取消/校验失败：源不存在/数据未完成/…）。页面侧 `ProfileSubPages.ets:238/242` 订阅事件、`:250` 取 `messages()` 映射到行 `checkMessage`、`:269-279` 运行中提示「正在校验书源,请稍后」后调 `check()`。
2. ~~批1 `checkMessage` 无障碍段跳过~~ **后续轮次已补**：`ProfileSubPages.ets:67` 的 `SourceRow` 已有 `checkMessage: string` 字段（构造参数在 `:70`、赋值在 `:76`）；行副标题渲染在 `:1279`（渲染条件）与 `:1293-1295`（`Text(row.checkMessage)` + `BODY_SMALL` + `themeColorTextTertiary` + `maxLines(2)` + 省略号）；`rowAccessibilitySummary()` 在 `:1232` 把它拼进无障碍摘要；LazyForEach 的 key 函数 `:135` 也带上它以保证内容变化能重绘。数据来自 `BookSourceCheckCoordinator` 的校验结果（UI 派生，对齐上游 `BookSourceViewModel.kt:215-232`）。
3. ~~批3「保存并调试」图标用近似~~ **后续轮次已补真图标**：新建 `entry/src/main/resources/base/media/app_bug_report.svg`，`AppGlyph` 加 `bugReport` 类型与分支，编辑页顶栏用 `TopBarButton({ icon: "bugReport", showDivider: false, onSelect: () => this.saveAndDebug() })`（`BookSourceEditPage.ets:559`），对齐上游 `BookSourceEditScreen.kt:101-110` 的 `Icons.Default.BugReport`。
4. ~~批4 三个图标近似~~ **后续轮次已补真图标**：`AppGlyph` 新增 `clearAll`/`playArrow`/`stop` 三个分支（`AppGlyph.ets:199-211`）——
   - `clearAll` → 新建 `entry/src/main/resources/base/media/app_clear_all.svg`（pathData 取自上游 `ic_clear_all.xml`）；
   - `playArrow` → 复用已有的 `reader_play` 资源（`AppGlyph.ets:206-208`）；
   - `stop` → 复用已有的 `app_stop_square` 资源（`AppGlyph.ets:209-211`）。

   调试页顶栏 `TopBarButton({ icon: "clearAll", showDivider: false, onSelect: () => this.clear() })`（`BookSourceDebugPage.ets:392`）、FAB `icon: this.status === "Running" ? "stop" : "playArrow"`（`:531`），对齐上游 `BookSourceDebugScreen.kt:76-95`。注意 `playArrow`/`stop` 用的是项目里已有的同义资源，不是从上游 Material 字体导出的新文件。
5. ~~批4 说明/日志 sheet 只做了说明入口~~ **第 11 轮已补齐**（提交 `3fb98a8`）：登录页 `SourceLoginSheet.ets:781-829` 与编辑页 `BookSourceEditPage.ets:816-897` 各自新增日志弹层，读 `lib/AppLog.ets` 的 `getAll()`，对齐上游 `AppLogSheet.kt:34-137`（标题「日志」+ 右上清除 + 空态「暂无日志」+ 列表项时间/内容两行 + 点击看详情）。原文说的「本地无独立日志载体」是错的——`AppLog` 早就有 10 处真实调用点（`WebBookService.ets:178/217`、`BookRepository.ets` 多处等）。登录头部分仍按 sourceJson 的 `loginHeader` 呈现（见第八节：上游存 CacheManager，本地无等价物）。
6. ~~登录三态采用「页面内三态」降级~~ **后续轮次已改为真半模态**：新建 `entry/src/main/ets/components/booksource/SourceLoginSheet.ets`，用 `bindSheet` 承载（loading / web / form 三态，`height` 在 web 态用 `SheetSize.LARGE`、其余 `FIT_CONTENT`），`Index.ets` 的挂载块改为 `SourceLoginSheet({ visible: $loginSheetVisible, sourceUrl: this.loginSourceUrl, ... })`，旧的 `pages/SourceLoginPage.ets` 已无引用（全仓 grep 零命中，文件保留未删）。差异仍在：上游 `SourceLoginSheets.kt:59-106` 的登录头弹层与 form/web 弹层是**并列 show、视觉叠加**，而 ArkUI 一个组件只能绑一个 `bindSheet`、`SheetOptions` 也没有 zIndex（见第八节），本地改为互斥显示。

### 上机验证（HarmonyOS 模拟器 127.0.0.1:5555）

> 2026-11-22 补做。先把 1:03 构建的 HAP `install -r` 重装到模拟器（版本 1000000 / 0.1.0 与本地一致），再 `aa start` 拉起。证据为 `uitest screenCap` 截图 + `uitest dumpLayout` 布局树，逐项对照 rendered text/bounds。截图与 dump 原件在 `N:/HarmonyProjects/tmp/booksource-uicheck/`（bs_src / bs_menu / bs_batch / bs_batch2 / bs_check / bs_edit2 等）。

| 批次 | 上机路径 | 结果 |
| --- | --- | --- |
| 批1 列表页 | 我的 → 书源管理 | 书源列表正常呈现；发现指示器圆点可见（开关左侧，按 enabledExplore 双色）；行尾编辑铅笔图标可见；dump 中第一行有 `Row [797,279][825,307]`（发现点容器）与可点击 `Stack [1021,256][1161,396]`（编辑）、`[1175,295][1238,358]`（菜单）。域名分组标题未在本次「全部」视图下触发（该视图未按域名分组），**该项上机未验**。 |
| 批2 行菜单 | 点第一行三点 | dump 精确命中 6 项：`置顶` / `置底` / `搜索` / `调试` / `删除` / `启用发现`（bounds y=470/666/862/1058/1254/1450）；删除在末位第 5 项、无 error 红、无「编辑」——与上游六项顺序完全一致。✅ |
| 批2 批量面板 | 长按第一行 → 批量操作 | 多选底条「已选 1 项 / 批量操作 / 取消」生效；面板 dump 命中全部 11 项（启用/禁用所选、启用/禁用发现、添加/移除分组、置顶/置底所选、选中所选区间、校验书源、导出），并有「已选 1 项」头。首屏只显示 10 项，「导出」在 `Scroll` 上滑后可见（见 bs_batch2.png），非缺失。✅ |
| 批2 校验配置弹层 | 批量面板 → 校验书源 | dump 命中标题「校验设置」、「单个书源校验超时（秒）」值 180、五复选框「搜索/发现/详情/目录/正文」（均勾选）、底部「取消/确认」；截图显示 Slider 居中偏右（180/300）。与上游 CheckSourceBottomSheet 一致。✅ |
| 批3 编辑页 | 第一行编辑铅笔 | 顶栏「保存并调试」图标 + 更多三点、六 tab 指示条（基本/搜索/发现/详情/目录/正文）、选项卡片流（类型/启用/发现/CookieJar/EventListener/自定义按钮）、字段卡片化（源 URL/源名称/源分组）、右下角 FAB 全部可见。dump 六 tab bounds 现取。视觉呈现符合批3设计。✅ |

### 没验

1. ~~批3 字段编辑 sheet 的点击展开交互未验~~ **后续轮次已上机验成**：截图 `m1.jpeg` 显示点「源分组」卡片后 sheet 正常弹出（标题「源分组」+ TextArea + 拖拽条 + 键盘）。当时该交互完全无反应的根因不是 onClick 没绑，而是两处 ArkUI 写法问题：①最外层 `Column` 上的 `.overlay(this.VariablePanelBuilder(), ...)` 即便 Builder 内容为空也会生成覆盖全屏的节点吃掉点击；②同一个 `Column` 上挂了两个 `.bindSheet`，后者覆盖前者导致两个都弹不出来。修法：overlay 改为 `if (this.variablePanelVisible)` 条件渲染，helpSheet 移到内层 `Stack` 上（见第五节）。
2. ~~批4 调试页 / 登录页未上机~~ **后续轮次均已上机**：调试页——`t2.jpeg` 渲染正常、`z1.jpeg` 标题改「调试」且输入框有源 checkKeyWord 初值、`z3.jpeg` 点「详情」chip 高亮跟随、`z4.jpeg` 点 FAB 真跑出「过程」+「错误 HTTP 403」两条日志、`z6.jpeg` 点条目弹详情 sheet、`w1.jpeg` 详情 sheet 无右上 ×。登录页——`li.jpeg` web 态（源站反爬页）、`mk6.jpeg`/`mk7.jpeg` form 态九项按钮、`v-b.jpeg` 登录头弹层独立显示。
3. **折叠动画**：批3 顶栏只做阈值切换，未做上游那种随滚动比例的折叠动画；任务书 9.2 明示「折叠动画不作为验收项」，故未实现也未验。**这条至今仍成立。**
4. ~~发现指示器颜色取值未核~~ **后续轮次已改并上机验成**：不再用 `themeColorAccent`/`themeColorError`，改为上游 `colors_material_design.xml` 的原色——`md_green_500=#4CAF50`、`md_red_400=#EF5350`，写进 `resources/base/element/color.json` 与 `dark/element/color.json`，行内用 `$r('app.color.md_green_500')`/`md_red_400`。上机 `mj2.jpeg`：批量「禁用发现」后该行圆点由绿转红、其余保持绿；`q5.jpeg`/`q6.jpeg` 双向切换均正确。
5. **域名分组标题上机仍未单独取证**：实现已核——`ProfileSubPages.ets:1209-1214` 的 `DomainHeaderView` 是 `Text(domain)` + `TITLE_SMALL` + `themeColorAccent` + `padding({left:16,right:16,top:8,bottom:8})` + `accessibilityText(domain)`，对齐上游 `BookSourceScreen.kt` 的 `AppText(domain, titleSmall, color=colorScheme.primary, padding(horizontal 16, vertical 8))`；开关链路也通（`:183` `groupByDomain`、`:396`/`:414` 分组插入、`:928` 菜单项、`:962` 切换）。但**没有打开「按域名分组显示」后的截图**，`g3.jpeg` 是分组**筛选**弹层（两列网格），不是域名分组头。此条按「实现已核、上机未单独取证」记。

### 与任务书冲突、按上游处理（留痕）

- 任务书 7.2 称发现指示器「常显双色」；上游 `BookSourceScreen.kt:662` 是 `if (item.hasExplore)` 才画（`:827-838`），已按上游只在 hasExplore 时画，且颜色由 `enabledExplore` 决定。
- 任务书 7.2 称无障碍「六段」；上游 `:625-633` 实为七段 `listOfNotNull`（含 checkMessage），已按上游做七段——~~checkMessage 因本地无字段跳过~~ **后续轮次已补字段**：`ProfileSubPages.ets:67` 的 `SourceRow` 有 `checkMessage: string`，`rowAccessibilitySummary()`（`:1232`）把它拼进摘要，见本章「没做」第 2 条。
- 任务书 9.2 称 tab 条「M3 分段样式，选中段有 pill 底色」；上游 `AppTabRow.kt:40-56` 实为 `PrimaryScrollableTabRow`（透明底、指示条，无 pill）。已按上游做指示条形态，未加 pill。
- 任务书 3 处「每批单独提交」与工作区并发相撞：四个提交各自的 pathspec 仅含本批文件，未吞并他人 `Index.ets`/`BackupRepository.ets`/`reader/m3/` 等并发改动（`git log --oneline -6` 可见四个 booksource 提交与其他会话提交交错，属正常并发历史）。

---

## 六、第 5 轮收窄（2026-11-22，提交 556ff1e）

> 本轮起因：用户逐条指出四处可感知不一致——m03985「书源界面没有避让系统状态栏啊」、m04674「编辑书源页，依旧什么都交互不了。调试界面也有很大的问题」、m04695 / m04757「书源页/BookSourceManagePage 也有很多用户可感知范围内的东西和上游不一致」。本节只记本轮改动与验证，前四批内容见一~五节。

### 6.1 改动表

| 本地文件:行号 | 改了什么 | 上游依据（composable:行号） |
| --- | --- | --- |
| `entry/src/main/ets/pages/ProfileSubPages.ets:136` + `:1366` | 新增 `@StorageProp('appTopInset') appTopInset`；顶栏 Row 的 padding top 由固定 11 改为 `11 + this.appTopInset`，书源页标题不再顶到状态栏 | 上游是 Scaffold + MediumFlexibleTopAppBar，窗口 inset 由 `GlassMediumFlexibleTopAppBar.kt:43-272` 自动消费；本地自绘顶栏须手动避让 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:929` | 发现点底色改 `$r('app.color.md_green_500')` / `md_red_400`，并移到副标题行行首（`Row({ space: 6 })` 首位），删掉本地自加的域名显示 | `BookSourceScreen.kt:653-684` supportingContent = `Row(spacedBy6){ DiscoveryIndicator; Column{ group; checkMessage } }`；`:826-838` 圆点 8dp 双色 |
| `entry/src/main/resources/base/element/color.json`、`dark/element/color.json` | 各新增 `md_green_500=#4CAF50`、`md_red_400=#EF5350`（上游无 night 版，两处同值） | `res/values/colors_material_design.xml` |
| `ProfileSubPages.ets:917` | 行标题 `TITLE_MEDIUM` → `TITLE_SMALL` + `FontWeight.Bold` | `SelectionItemCard.kt:191/226` 用 `titleSmall`，`Typography.kt:30` = 14sp **Bold** |
| `ProfileSubPages.ets:952-977` | 右侧开关/编辑/更多由逐个 `margin left 4` 改为 `Row({ space: 8 }).padding({ right: 8 })`；行体 padding `16/12/11/11` → `16/16/12/12` | `SelectionItemCard.kt:235-247` `spacedBy(8) + padding(end=8)`；M3 `ListItemDefaults` 水平16/垂直12 |
| `ProfileSubPages.ets:978-982` | 行底色按选中态切换为 `themeColorSecondaryContainer` | `SelectionItemCard.kt:82-91` 选中=secondaryContainer |
| `ProfileSubPages.ets:1325-1328` + `:1291-1300` | 选择态顶栏标题改「已选择 N/M」、导航图标换 Close（`取消选择`）、actions 区整体收起 | `DynamicTopAppBar.kt:75-97` |
| `ProfileSubPages.ets:1424` + `:1429-1471` | 选择底栏由自绘「已选 N 项/批量操作/取消」行改为浮动工具栏：全选 + 反选 + 64 宽删除主按钮（secondaryContainer 底）+ MoreVert 弹 11 项；FAB 在选择态隐藏；`.contentEndOffset(120)` | `SelectionBottomBar.kt:70-248` HorizontalFloatingToolbar；`ListScaffold.kt:70-148` FAB `animateFloatingActionButton(visible = selectedIds.isEmpty())`；`BookSourceScreen.kt:582-620` contentPadding bottom +120dp |
| `ProfileSubPages.ets:536/546/560` | 新增 `selectAllSources` / `invertSelectionSources` / `confirmDeleteSelection`（删除前弹 `删除` + `是否确认删除?` 确认框） | `SelectionBottomBar.kt` leadingContent SelectAll/Refresh；`RuleListScaffold.kt:40-116` 删除确认对话框 |
| `ProfileSubPages.ets:786-806` | 更多菜单重写为上游 14 项（分组管理/本地导入/二维码导入/网络导入/按域名分组显示/{分隔}/手动排序/智能排序/名称排序/地址排序/更新时间排序/响应时间排序/是否启用/反序），删本地自加「导出全部」 | `BookSourceScreen.kt:528-581`；文案取 `values-zh-rCN/strings.xml` |
| `components/UiMenu.ets:142-161` | UiMenuItem 加 `divider?` 字段 + `DividerRow()`（20% 宽、2 高、outlineVariant 60% 透明） | `PillDivider.kt:21-58` |
| `ProfileSubPages.ets:1233-1300` | 分组筛选由一列自绘列表（含「清除」按钮）改为两列网格 + 「默认分组」「其他分组」两个分区标题，项高 min 48 / 圆角 12 / 选中 primaryContainer | `BookSourceScreen.kt:916-985` BookSourceGroupFilterSheet；`:988-998` GroupFilterSectionTitle；`:1001-1035` GroupFilterItem |
| `ProfileSubPages.ets:133-136` | 新增 `themeColorPrimaryContainer` / `themeColorOnPrimaryContainer` 两个令牌声明 | 上游 `GroupFilterItem` 用 colorScheme.primaryContainer/onPrimaryContainer |
| `entry/src/main/ets/bookSource/BookSourceCheckCoordinator.ets:70-389`（新建） | 校验执行链：并发 4、超时闸、按 options 跑搜索/发现/详情/目录/正文、六档文案 | `BookSourceCheckRepository.kt:37-250`；`BookSourceViewModel.kt:666-700` displayMessage |
| `components/booksource/SourceCheckRunSheet.ets:53-101`（新建） | 校验运行弹层：左齿轮（校验设置）/ 中「校验书源」/ 右对勾 / 关键字输入框默认「我的」/「将校验 N 个书源」 | `BookSourceScreen.kt:780-819` CheckBookSourceSheet |
| `components/booksource/SourceLoginSheet.ets`（新建） | 登录真 sheet 三态（loading/web/form）+ 登录头 MarkdownSheet + MoreVert 菜单（查看登录头/删除登录头/日志） | `SourceLoginSheets.kt:59-192`、`:276-340` |
| `BookSourceLoginCoordinator.ets` +22 行 | 新增 `removeLoginHeader(context, sourceUrl)` | `BaseSource.kt:158-161` removeLoginHeader |
| `pages/BookSourceEditPage.ets` | 更多菜单改 RoundDropdownMenu 形态十项（补「帮助」）；login/search/variables 先 save 再动作；帮助读上游 ruleHelp.md 渲染 MarkdownSheet；修 `.overlay` 吃点击与双 `bindSheet` 冲突两处交互根因 | `BookSourceEditScreen.kt:372-415`、`:184-190`；`BookSourceEditViewModel.kt:68-99`、`:123-129` |
| `pages/BookSourceDebugPage.ets:42-70` | 新增独立 `@Component struct DebugChip`（原来用本页 `@Builder` 按值传参，父状态变化不重建，导致点目标 chip 后高亮不跟着动） | `ToggleChip.kt:26-108` |
| `BookSourceDebugPage.ets:150-232` | `loadSource()` 对齐上游：关键字取 `ruleSearch.checkKeyWord`（空则「我的」）、示例补 `exploreKinds` 的发现项、**query 灌入示例首项** | `BookSourceDebugViewModel.kt:49-77`（`:72` query 初值） |
| `BookSourceDebugPage.ets:284` | `start()` 前清空日志 | `BookSourceDebugViewModel.kt:90` |
| `BookSourceDebugPage.ets:397` | 顶栏标题由「调试 · 源名」改为「调试」 | `BookSourceDebugScreen.kt:73` |
| `BookSourceDebugPage.ets:30/116/486` | 空态七张脸随机取一张、点笑脸换脸；消息 `constraintSize maxWidth 240` | `EmptyMessage.kt:33-94` |
| `entry/src/main/resources/base/media/app_select_all.svg`（新建） + `AppGlyph.ets` `'selectAll'` | 全选图标 | `SelectionBottomBar.kt` Icons.Default.SelectAll |
| `entry/src/main/resources/rawfile/web/help/md/ruleHelp.md`（新建，245 行） | 上游 `assets/web/help/md/ruleHelp.md` 原文复制 | 上游同名资源 |

### 6.2 验收 grep（真实输出）

```
=== A1 appTopInset 避让（列表页顶栏） ===
1366: }.width('100%').padding({ left: 12, right: 12, top: 11 + this.appTopInset, bottom: 9 })
=== A2 发现点副标题行首 ===
923: // 圆点颜色直接取上游 colors_material_design.xml 的 md_green_500(#4CAF50) / md_red_400(#EF5350)
929: .backgroundColor(row.exploreEnabled ? $r('app.color.md_green_500') : $r('app.color.md_red_400'))
=== A3 行标题 14sp Bold ===
917: .fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary).maxLines(1)
=== A4 选中底色 ===
980: ? this.themeColorSecondaryContainer
=== B1 更多菜单 divider ===
795: { key: 'divider', title: '', divider: true },
=== B2 UiMenu 分隔条 ===
142: DividerRow() {
159: if (item.divider === true) {
160: this.DividerRow()
=== B3 选择底栏 ===
536: private selectAllSources(): void {
546: private invertSelectionSources(): void {
560: private confirmDeleteSelection(): void {
1435: AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorTextPrimary })
1438: .onClick(() => this.selectAllSources())
1443: .onClick(() => this.invertSelectionSources())
1450: .onClick(() => this.confirmDeleteSelection())
=== B4 顶栏选择态标题 ===
1327: ? `已选择 ${this.selectedUrls.size}/${this.allSources.length}`
=== C1 分组筛选两列网格 ===
1250: Text('默认分组').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
1258: .columnsTemplate('1fr 1fr').columnsGap(8).rowsGap(6).width('100%')
1261: Text('其他分组').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
1269: .columnsTemplate('1fr 1fr').columnsGap(8).rowsGap(6).width('100%')
=== C2 调试页 DebugChip 独立组件 ===
42: struct DebugChip {
43: @Prop label: string = '';
44: @Prop selected: boolean = false;
=== C3 query 灌入示例首项 ===
176: this.query = this.examples.length > 0 ? this.examples[0].value : '';
=== C4 开始前清日志 ===
284: DebugEventBus.clear();
=== C5 标题「调试」 ===
397: title: '调试',
=== D1 校验执行链 ===
70: export const CHECK_DEFAULT_KEYWORD: string = '我的';
73: const CHECK_CONCURRENCY: number = 4;
127: export class BookSourceCheckCoordinator {
170: static async check(sourceUrls: string[], keyword: string, options: BookSourceCheckOptions): Promise<boolean> {
=== D2 校验运行弹层 ===
53: Text('校验书源')
101: Text('将校验 ' + this.sourceCount + ' 个书源')
=== D3 登录 sheet ===
173: items.push({ key: 'show_header', title: '查看登录头' });
174: items.push({ key: 'del_header', title: '删除登录头' });
356: Text('登录头')
```

### 6.3 构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录后）

| 次序 | CompileArkTS | 结论 |
| --- | --- | --- |
| 本轮列表页三处 + 调试页修复 | `hvigor Finished :entry:default@CompileArkTS... after 46 s 678 ms` | `BUILD SUCCESSFUL in 52 s 376 ms`（exit=0） |
| 分组筛选两列网格 + 删死方法 | — | `BUILD SUCCESSFUL in 1 min 26 s 596 ms`（exit=0） |

> 本轮另有两次真实失败留痕：`Property 'themeColorOnSecondaryContainer' does not exist on type 'BookSourceManagePage'`（ProfileSubPages.ets:1381:68）与 `Property 'url' does not exist on type 'DebugExample'`（BookSourceDebugPage.ets:173:67），分别以补 `@StorageProp` 声明、改 `kind.value` 修复后重编通过。

### 6.4 上机（模拟器 127.0.0.1:5555，1280x2832）

已确认：

| 项 | 证据 |
| --- | --- |
| 状态栏避让 | 书源页标题「书源」已下移到状态栏之下（截图 `n1.jpeg`） |
| 列表页新形态 | 顶栏「书源/全部」+ 右侧 搜索/分组/更多 顺序正确；行标题字号变小；副标题只剩分组名 + 行首红点；右下 FAB（`s1.jpeg`） |
| 多选态 | 顶栏「已选择 1/904」+ 左上 Close + actions 收起；每行左侧圆形复选框；底部浮动工具栏（全选/反选/绿色删除圆钮/MoreVert）；dumpLayout 取到按钮 bounds 全选 `[482,2580][650,2748]`、反选 `[664,2580][832,2748]`、删除 `[846,2580][1070,2748]`、more `[1084,2580][1252,2748]`（`s3.jpeg`/`s4.jpeg`/`u3.json`） |
| 批量菜单 | 点 MoreVert 弹出 10 项可见（启用所选/禁用所选/启用发现/禁用发现/添加分组/移除分组/置顶所选/置底所选/选中所选区间/校验书源）（`u6.json`） |
| 校验运行弹层 | 左齿轮 / 中「校验书源」/ 右对勾 / 输入框默认「我的」/「将校验 1 个书源」（`s7.jpeg`） |
| 编辑页交互 | 点「源分组」卡片弹字段 sheet（标题「源分组」+ TextArea + 关闭钮 + 键盘）；更多菜单十项下拉齐全；点「帮助」弹「帮助」sheet 并渲染 ruleHelp.md 正文（`m1.jpeg`/`o1.jpeg`/`p1.jpeg`） |
| 调试页渲染 | 标题「调试」、右上清空按钮、源名 + 五目标 chip + 输入区 + 示例 chip、过滤 chip、空态笑脸 + 文案、绿色播放 FAB（`t2.jpeg`/`w4.jpeg`） |

**未上机（明确记录）**：调试页修复后的行为验证（chip 高亮随 target 变、示例 chip 点击填输入框、query 初值让 FAB 能真正跑起来、开始前清日志、点笑脸换脸）、分组筛选两列网格、登录 sheet、调试页详情弹层、发现点绿/红切换、批量删除确认框。原因：验证到一半时模拟器被其他对话占用（`aa dump -l` 显示前台是 `io.legado.harmonyshell`，另有 `com.ohos.contacts`；点坐标后屏幕切到别人的测试页「GREEN/BLUE/ORANGE」），且本会话手工持有的 `tmp/emulator.lock` 已过 90 分钟 TTL。按项目 AGENTS.md 第 19 行「上机前先看模拟器有没有被别的对话占着，不许抢」，此处停止设备操作，不抢设备。

### 6.5 本轮没做 / 已知差距

1. ~~Index.ets 登录挂载未提交~~ **已随提交 `b9fad7e` 落库**：对方那 314 行未提交改动后来自己提交了，`git diff -U2 -- entry/src/main/ets/pages/Index.ets` 确认 6 个 hunk 全是我的改动后才提交（import 换 `SourceLoginSheet`、`@State loginSheetVisible`、`openSourceLogin` 置位、挂载块、`saveBookSource` 的 `exitAfter` 参数、挂载处回调签名）。
2. **校验超时不能真中止请求**：`TimeoutGate` 只能在 checkpoint 处抛错让结果记为「校验超时」，无法中断已在飞的网络请求（ArkTS 侧 WebBookService 未暴露取消句柄），与上游 `withTimeout` 语义有差。
3. **日志面板（AppLogSheet）已在第 11 轮补齐（见第十一节）**。
4. **编辑页 FAB tooltip 非原生**：上游 `AppFloatingActionButton.kt:100` 用 M3 TooltipBox（触摸设备长按触发）。SDK 的 `bindTips` 依赖鼠标悬浮，手机触屏不弹；本轮在 `AppFab.ets` 用长按 + bindPopup 自建，度量（圆角 4 / BodySmall / 内边距 8×4 / 最小 40×24 / 最大宽 200 / caret 16×8）基本对齐但非原生控件。
5. ~~校验运行弹层的输入框不是上游 AppTextField 形态~~ **已在提交 f8b35f7 改掉**：`SourceCheckRunSheet.ets:90-115` 现为 M3 filled 形态——`surfaceContainerHighest` 底、顶部圆角 4、浮动 label（有内容或聚焦时缩为 `LABEL_SMALL` 上移，否则作占位）、底部 1dp 指示线（聚焦 `themeColorAccent` / 未聚焦 `themeColorOutlineVariant`），对齐上游 `AppTextField.kt` 走 `TextFieldDefaults.colors()` 的 filled 变体。
6. ~~调试页 chip 未做无障碍状态语义~~ **已在提交 `62d70c7` 改掉**（见 6.8 节）：`entry/src/main/ets/pages/BookSourceDebugPage.ets:70-75` 的 `DebugChip` 现为 `.accessibilityChecked(this.selected)` + `.accessibilityStateDescription(this.selected ? '已选择' : '未选择')` + `.accessibilityText(this.label)`，与上游 `ToggleChip.kt:45-58` 的 `toggleableState` + `stateDescription` 等价。
7. **模拟器锁**：本会话手工写入的那把锁（session=lead-booksource-ui-impl，since=2026-11-22 04:37:18，epoch=1795293438）已在第 8 轮收尾时释放（`tmp/emulator.lock` 目录已删除）。此后第 9～12 轮设备被 `session=lead-b8` 占用（since=2026-11-22 09:43:41，epoch=1795311821，已超 90 分钟 TTL），按项目 `AGENTS.md` 第 19 行未抢、未清他人锁，这几轮改动均未上机。

### 6.6 搜索行收窄（用户「书源页也有很多用户可感知范围内的东西和上游不一致」）

上游现取 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/SearchBar.kt:132-155`（M3 分支）：

```
Surface(modifier = Modifier.fillMaxWidth().padding(bottom = 4.dp),
        shape = RoundedCornerShape(32.dp),
        color = resolvedBackgroundColor)   // 默认 MaterialTheme.colorScheme.surfaceContainerLow（:55）
    AppDenseTextField(state, modifier = fillMaxWidth().focusRequester(...),
                      placeholder = { AppText(resolvedPlaceholder) },  // 默认 R.string.search_placeholder「搜索…」，书源页传 search_book_source「搜索书源」
                      leadingIcon = { AppIcon(padding(horizontal = 12.dp), AppIcons.Search) },
                      keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                      lineLimits = SingleLine, backgroundColor = Color.Transparent)
```

`AppDenseTextField`（`AppTextField.kt:293-379`）在非 Miuix 引擎下 `denseMinHeight = 48.dp`、`contentPadding = PaddingValues(top=4, bottom=4, start=12, end=12)`。

本地改动（`entry/src/main/ets/pages/ProfileSubPages.ets`）：

| 本地 | 上游 | 改了什么 |
| --- | --- | --- |
| `:1370-1384` | `SearchBar.kt:132-155` + `AppTextField.kt:346,376` | 搜索行由自绘 Row（`padding 7/7`、`borderRadius 22`、`backgroundColor themeColorSurfaceTertiary` 或纯黑 `#0A0A0A`、图标 16 号 `#C5C7D0`、placeholder「搜索书源…」）改为：`constraintSize({ minHeight: 48 })`、`borderRadius(32)`、`backgroundColor themeColorSurfaceSecondary`（= surfaceContainerLow）或纯黑主题 `#1A1B1F`、图标 20 号 `themeColorTextSecondary` 且左右各 `padding 12`、输入框 `padding right 12`、placeholder 去掉省略号改为「搜索书源」（上游 R.string.search_book_source 无省略号）、文字色 `themeColorTextPrimary` |
| `:144` | `SearchBar.kt:55` | `BookSourceManagePage` 新增 `@StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#EDEEF2';`（此前该 struct 未声明此令牌，首次编译报 `Property 'themeColorSurfaceSecondary' does not exist on type 'BookSourceManagePage'`） |
| 删除 | `RuleListScaffold.kt:40-116`（无此结构） | 删掉本地自加的筛选 chip 行（`if (this.selectedGroup.length > 0 || this.searchQuery.length > 0 || this.sortMode !== '手动排序' || this.groupByDomain)` 那一行 Row，含分组名 chip + 排序模式文字 + 「按域名分组」文字）。上游分组与排序状态只体现在顶栏副标题（`groupFilterName ?: all`）与更多菜单的 isSelected 勾选上，没有独立 chip 行 |

构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录后）：

- 第一次 `exit=-1`：`Error Message: Property 'themeColorSurfaceSecondary' does not exist on type 'BookSourceManagePage'. Did you mean 'themeColorTextSecondary'? At File: N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets:1381:67` / `> hvigor ERROR: BUILD FAILED in 1 min 31 s 330 ms`
- 补令牌声明后 `exit=0`：`> hvigor BUILD SUCCESSFUL in 1 min 26 s 881 ms`

未上机：搜索行的新形态（圆角 32、图标左右各 12、placeholder「搜索书源」、删 chip 行后列表紧接顶栏）未做设备验证 —— 模拟器前台仍是 `io.legado.harmonyshell`（他人会话），按 AGENTS.md 第 19 行不抢。

### 6.7 校验运行弹层输入框改 M3 filled TextField 形态

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/AppTextField.kt:90-138`（非 Miuix 引擎分支）现取：

```
val resolvedContentPadding =
    contentPadding ?: if (label == null || labelPosition is TextFieldLabelPosition.Above) {
        TextFieldDefaults.contentPaddingWithoutLabel()
    } else {
        TextFieldDefaults.contentPaddingWithLabel()      // label 非空 → 上下 8、左右 16
    }
val resolvedColors = if (backgroundColor != Color.Unspecified) {
    TextFieldDefaults.colors(
        focusedContainerColor = backgroundColor, unfocusedContainerColor = backgroundColor,
        ...,
        focusedIndicatorColor = if (backgroundColor == Color.Transparent) Color.Transparent
                               else TextFieldDefaults.colors().focusedIndicatorColor,
        unfocusedIndicatorColor = ...,
    )
} else {
    TextFieldDefaults.colors()      // ← 未传 backgroundColor 时的默认：surfaceContainerHighest 底 + 顶部圆角 + 底部指示线
}
TextField(state = state, labelPosition = labelPosition, label = label?.let { { AppText(it) } }, ...,
          colors = resolvedColors, contentPadding = resolvedContentPadding)
```

本地上游调用点 `BookSourceScreen.kt:780-819` 传的是 `AppTextField(value = keyword, label = R.string.search_book_key「搜索关键字」, singleLine = true, Modifier.padding(bottom = 16.dp))`——**没有传 backgroundColor**，所以走 `TextFieldDefaults.colors()` 的 filled 变体。

本地改动（`entry/src/main/ets/components/booksource/SourceCheckRunSheet.ets`）：

| 本地 | 上游 | 改了什么 |
| --- | --- | --- |
| `:86-115` | `AppTextField.kt:90-138` + `BookSourceScreen.kt:780-819` | 输入框由「透明底、无 label、无指示线的自绘 `TextInput` + 空值时补一行提示文字」改为 M3 filled TextField 形态：容器 `themeColorSurfaceHighest`（= surfaceContainerHighest）、`borderRadius({ topLeft: 4, topRight: 4 })`、底部 1dp 指示线（聚焦 `themeColorAccent` / 未聚焦 `themeColorOutlineVariant`）、浮动 label「搜索关键字」（有内容或聚焦时 `LABEL_SMALL` 上移，否则 `TITLE_MEDIUM` 居中作占位）、左右内边距 16 |
| `:43-44` | `AppTextField.kt:112-137` | 新增 `@State keywordFocused` 驱动指示线与 label 状态（M3 focusedIndicatorColor=primary / unfocusedIndicatorColor=onSurfaceVariant） |
| `:35-38` | — | 新增两个令牌声明：`themeColorSurfaceHighest`（默认 `#E1E2E7`）、`themeColorOutlineVariant`（默认 `#C4C6D0`） |

构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录后）：`exit=0`，`> hvigor BUILD SUCCESSFUL in 17 s 522 ms`。

未上机：改后的浮动 label、指示线颜色随聚焦切换未做设备验证 —— 模拟器前台仍是 `io.legado.harmonyshell`（他人会话），按 AGENTS.md 第 19 行不抢。

### 6.8 调试页 chip 补无障碍勾选语义

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/button/ToggleChip.kt:45-58`：M3 分支用 `FilterChip(selected, ...)`（本身带 `toggleableState`），Miuix 分支显式写 `Modifier.semantics { toggleableState = ToggleableState(selected); stateDescription = if (selected) "已选择" else "未选择" }`。

本地改动（`entry/src/main/ets/pages/BookSourceDebugPage.ets`，`DebugChip` 组件）：

| 本地 | 上游 | 改了什么 |
| --- | --- | --- |
| `:70-74` | `ToggleChip.kt:45-58` | 原来把状态拼进文字：`.accessibilityText(selected ? label + '，已选择' : label + '，未选择')`，读屏只念一串文本、不知道这是可勾选控件。改为 `.accessibilityChecked(this.selected)`（ArkUI 的可勾选语义，`common.d.ts:22245`）+ `.accessibilityStateDescription(this.selected ? '已选择' : '未选择')`（`common.d.ts:22675`）+ `.accessibilityText(this.label)` |

构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录后）：`exit=0`，`> hvigor BUILD SUCCESSFUL in 46 s 172 ms`。

未上机：无障碍语义需读屏（TalkBack/屏幕朗读）验证，本轮未做。

### 6.9 本轮提交清单（pathspec，未吞并工作区他人改动）

| 提交 | 内容 | 文件数/行数 |
| --- | --- | --- |
| `556ff1e` | 列表页/调试页对齐上游 M3 形态 | 6 files, +816 −219 |
| `1ebc8a6` | 编辑页溢出菜单改下拉十项并修交互被吃点击 | 1 file, +135 −37 |
| `0786a7d` | 列表页搜索行改 M3 Surface 形态并删自加筛选 chip 行 | 1 file, +13 −18 |
| `f8b35f7` | 校验运行弹层输入框改 M3 filled TextField 形态 | 1 file, +27 −11 |
| `62d70c7` | 调试页 chip 补无障碍勾选语义 | 1 file, +6 −2 |

`pages/Index.ets` 仍未提交：我的四处改动（import 换 `SourceLoginSheet`、`@State loginSheetVisible`、`openSourceLogin` 置位、挂载块）与另一会话的 `BatchChangeSourceSheet` / `batchChangeSourceBooks` / `readerAutoChangeSource` 等改动落在同一 hunk（`@@ -32,10 +32,14 @@` 与 `@@ -274,8 +278,12 @@`），pathspec 与 hunk 提交都会吞并他人改动。

### 6.10 调试页条目间距改 List space 10

依据 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/source/debug/BookSourceDebugScreen.kt:98-107`：日志列表是 `LazyColumn(contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = padding.calculateTopPadding() + 12.dp, bottom = padding.calculateBottomPadding() + 96.dp), verticalArrangement = Arrangement.spacedBy(10.dp))`——**条目之间由列表统一给 10dp，条目卡片自身不带外边距**。

本段改动（`entry/src/main/ets/pages/BookSourceDebugPage.ets`）：

| 位置 | 上游依据 | 改了什么 |
| --- | --- | --- |
| `:409` | `BookSourceDebugScreen.kt:98-107` | `List({ scroller: this.logScroller })` 改为 `List({ space: 10, scroller: this.logScroller })`，由列表统一给条目间距 |
| `:345` | 同上 | 删掉 EntryCard 的 `.margin({ bottom: 10 })`——否则与列表 space 叠加成 20，比上游多一倍 |

构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录后）：`exit=0`，`> hvigor Finished :entry:default@CompileArkTS... after 1 min 28 s 519 ms` / `> hvigor BUILD SUCCESSFUL in 1 min 34 s 328 ms`。

> 说明：这次构建先前被他人未跟踪文件 `entry/src/main/ets/data/TxtChapterScanner.ets` 的编译错误阻塞过一轮（`Error Message: Property 'trimmedCharCount' is missing in type ... but required in type 'ChapterScanResult'. At File: .../TxtChapterScanner.ets:342:7` 与同文件 `:418:5`），对方于 6:43:45 补完后重编通过；报错文件清单只有那一个文件，本轮我的文件零报错。

提交：`87ea51f` fix(booksource): 调试页条目间距改 List space 10 对齐上游 spacedBy(10.dp) — 1 file changed, +3 −2。

未上机：条目间距 10 的视觉效果未在设备上确认——模拟器前台仍是他人会话的 `io.legado.harmonyshell`（Mission #155 FOREGROUND），按 AGENTS.md 第 19 行不抢设备。

## 七、第 6 轮收窄（2026-11-22，提交 87ea51f / 1b0263e / e4addc9 / 98353f0 / b9fad7e / 660a4ed / 35c8a45 / f96b594）

本轮全部改动都以上游 `legado-with-MD3`（基线 bba5c64）现取源码为准，每处改完都强制重编（删 `loader_out`/`loader`/`cache` 三目录）并装包上机目视确认。

### 7.1 改动表

| 文件:行号 | 上游 composable:行号 | 改了什么 |
| --- | --- | --- |
| `entry/src/main/ets/pages/ProfileSubPages.ets:964` | `SelectionItemCard.kt:185-233` + `Typography.kt:30`（titleSmall = 14sp **Bold**） | 行标题补 `fontWeight(FontWeight.Bold)` |
| `entry/src/main/ets/pages/ProfileSubPages.ets:997` | `SelectionItemCard.kt:235-284`（右侧 Row spacedBy 8 + padding end 8） | 开关/编辑/更多三控件包进 `Row({ space: 8 })` 并 `.padding({ right: 8 })`；行体 padding 改 `16/16/12/12`（M3 ListItemDefaults） |
| `entry/src/main/ets/pages/ProfileSubPages.ets:311` | `BookSource.kt:54`（`var enabledExplore: Boolean = true`） | 新增 `sourceBoolField(json, key, fallback)`，布尔与字符串都认；四处调用点改用它（:352 :356 :392 :540），缺省值按上游定为 true |
| `entry/src/main/ets/pages/ProfileSubPages.ets:126` | —（本地缺陷修复） | 新增 `ProfileSubPagesSourceKey(item)`，LazyForEach key 由 `bookSourceUrl` 改为拼接渲染相关字段；:1457 使用 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:976` | `BookSourceScreen.kt:827-838` + `colors_material_design.xml` | 发现点颜色改 `$r('app.color.md_green_500')` / `md_red_400`，两色已加进 base 与 dark `element/color.json` |
| `entry/src/main/ets/pages/ProfileSubPages.ets` 选择框块 | `AppCheckbox.kt:15-46`（M3 20dp 方形、圆角 2dp、未选 2dp 边框、选中填 primary、勾 onPrimary） | 选择框 20x20、圆角 2、未选 2dp 边框、勾用 `profileCheck` 14 号 onPrimary 色；补 `accessibilityChecked` + `accessibilityText` |
| `entry/src/main/ets/pages/ProfileSubPages.ets` 浮动工具栏块 | `SelectionBottomBar.kt:70-248`（HorizontalFloatingToolbar：全选 + 反选 + 64 宽 FilledIconButton + MoreVert） | 选择底栏改为浮动工具栏（全选/反选/删除主按钮 64 宽圆角 24/MoreVert），删除按钮弹上游同款 `AppAlertDialog`（标题「删除」、正文「是否确认删除?」、确认/取消） |
| `entry/src/main/ets/pages/ProfileSubPages.ets` 顶栏块 | `DynamicTopAppBar.kt:70-147` | 选择态标题改「已选择 N/M」、导航图标换 Close + 「取消选择」、actions 收起；非选择态按钮顺序改「搜索→分组→更多」 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1463` | `BookSourceScreen.kt:582-620`（contentPadding bottom +120dp） | List 加 `.contentEndOffset(120)`；FAB 选择态隐藏（`if (!this.selectionMode)`） |
| `entry/src/main/ets/pages/ProfileSubPages.ets` 搜索行块 | `SearchBar.kt:132-155`（Surface 圆角 32 + surfaceContainerLow 底 + leading 搜索图标 + AppDenseTextField minHeight 48） | 搜索行改同形态；删掉上游 RuleListScaffold 没有的自加筛选 chip 行 |
| `entry/src/main/ets/pages/ProfileSubPages.ets` 分组筛选块 | `BookSourceScreen.kt:916-985` + `GroupFilterItem` | 标题居中左右留 56、搜索框、两列 `Grid`（columnsGap 8 / rowsGap 6）、两项分节标题、每项 minHeight 48 圆角 12（选中 primaryContainer） |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets` DebugChip | `ToggleChip.kt:26-108` | 改成独立 `@Component`（原 `@Builder` 按值传参不随父状态重建，导致「点目标 chip 后高亮不动」）；补 `accessibilityChecked` + `accessibilityStateDescription` |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:409` | `BookSourceDebugScreen.kt:98-107`（spacedBy 10dp） | `List({ space: 10 })`，删 EntryCard 的 `margin bottom 10` |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets` loadSource | `BookSourceDebugViewModel.kt:49-77` | examples 含源 `checkKeyWord` 与 exploreKinds；`query` 初值取 examples 首项；顶栏标题改「调试」；空态七张脸随机且可点换脸 |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:426/:438` | `SourceLoginSheets.kt:88-101`（登录头与 form/web 两个弹层并列 show） | 主弹层挂外层 Column、登录头挂内层 Stack——ArkUI 一个组件只能绑一个半模态，同组件挂两个会互相覆盖、两个都不弹 |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:196-208` | `SourceLoginSheets.kt:223-242` → `ExploreKindItem.kt:46-106` | button 行由 Material Button 改 GlassCard 形态（圆角 12、`themeColorSurfacePrimary` 底、居中 labelMediumEmphasized、minHeight 44、padding vertical 8） |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:369` | `AppModalBottomSheet.kt:145-168`（内容区不设高，由 sheet heightIn max 80% 兜底） | 表单 Scroll 去掉 `constraintSize({ maxHeight: '60%' })`——百分比相对 FIT_CONTENT 父容器形成循环依赖，算出高度小于内容、底部控件被裁 |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:393` | `SourceLoginSheets.kt:94-100`（endAction = MediumTonalButton(ContentCopy)） | 登录头弹层补右上复制图标（`profileContentPaste` + accessibilityText「复制」） |
| 六个半模态 `showClose: false` | `AppModalBottomSheet.kt:145-153`（M3 分支只画 DragHandle，无右上 ×） | 调试页详情、编辑页 help/field、列表页分组/导入、校验设置、校验运行、登录主弹层与登录头 |
| `entry/src/main/ets/components/booksource/SourceCheckRunSheet.ets` 输入框 | `AppTextField.kt:90-138`（未传 backgroundColor 即 filled 变体：surfaceContainerHighest 底 + 底部指示线 + 浮动 label） | 校验运行弹层输入框改 filled 形态（浮动 label「搜索关键字」+ 底部 1px 指示线，聚焦时变 accent 色） |
| `entry/src/main/ets/components/booksource/SourceCheckSheet.ets:91/:164` | `CheckSourceBottomSheet.kt:45-115` | 校验设置弹层：GlassCard 内 Slider（默认 180、范围 0..300）+ 五个 Checkbox 联动（搜索/发现互斥、详情→目录→正文级联）+ Column padding bottom 32 + 确认/取消 |
| `entry/src/main/ets/pages/BookSourceEditPage.ets` | `BookSourceEditScreen.kt:372-415` + `BookSourceEditViewModel.kt:67-99` | 溢出菜单改 `UiMenuPanel` 下拉十项；`login/search/variables/log/clear_cookie` 先保存再动作但不退出编辑页（`save(false)`），FAB 仍退出（`save()`）；help 读 rawfile `ruleHelp.md` 用 MarkdownIntro 渲染 |

> 行号均在本轮最后一次构建通过后现取；`ProfileSubPages.ets` 现 7495 行、`SourceLoginSheet.ets` 现 447 行、`SourceCheckSheet.ets` 现 180 行。

### 7.2 验收 grep（真实输出）

```
# 1) 发现点颜色令牌（上游 md_green_500 / md_red_400）
> Select-String -Path 'entry/src/main/resources/base/element/color.json','entry/src/main/resources/dark/element/color.json' -Pattern 'md_green_500|md_red_400'
color.json:40:        "name": "md_green_500",
color.json:44:        "name": "md_red_400",
color.json:40:        "name": "md_green_500",
color.json:44:        "name": "md_red_400",
（前两行来自 base，后两行来自 dark，两处同值 #4CAF50 / #EF5350）

# 2) 发现点读写口径（sourceBoolField 一处定义 + 四处调用）
> Select-String -Path 'entry/src/main/ets/pages/ProfileSubPages.ets' -Pattern 'sourceBoolField'
311:  private static sourceBoolField(json: string, key: string, fallback: boolean): boolean {
352:      return BookSourceManagePage.sourceBoolField(source.sourceJson, 'enabledExplore', true);
356:      !BookSourceManagePage.sourceBoolField(source.sourceJson, 'enabledExplore', true);
392:    const enabledExplore = BookSourceManagePage.sourceBoolField(source.sourceJson, 'enabledExplore', true);
540:      parsed['enabledExplore'] = !BookSourceManagePage.sourceBoolField(source.sourceJson, 'enabledExplore', true);

# 3) LazyForEach key（含渲染相关字段）
> Select-String -Path 'entry/src/main/ets/pages/ProfileSubPages.ets' -Pattern 'ProfileSubPagesSourceKey'
126:  function ProfileSubPagesSourceKey(item: SourceDataItem): string {
1457:      : ProfileSubPagesSourceKey(item as SourceDataItem))

# 4) 半模态无右上关闭按钮（本轮六处 + 其余子页面既有）
> Select-String -Path 'entry/src/main/ets/components/booksource/*.ets','entry/src/main/ets/pages/BookSourceDebugPage.ets','entry/src/main/ets/pages/BookSourceEditPage.ets','entry/src/main/ets/pages/ProfileSubPages.ets' -Pattern 'showClose'
SourceCheckRunSheet.ets:135:      showClose: false,
SourceCheckSheet.ets:175:      showClose: false,
SourceLoginSheet.ets:430:      showClose: false,
SourceLoginSheet.ets:443:      showClose: false,
BookSourceDebugPage.ets:547:      showClose: false,
BookSourceEditPage.ets:630:      showClose: false,
BookSourceEditPage.ets:642:      showClose: false,
ProfileSubPages.ets:1560:      showClose: false,
（ProfileSubPages.ets 另有多处属替换净化/TXT 目录/字典/标签/书签/阅读记录等其它子页面，不在本次任务范围）

# 5) 登录头复制动作
> Select-String -Path 'entry/src/main/ets/components/booksource/SourceLoginSheet.ets' -Pattern 'profileContentPaste|copyLoginHeader'
108:  private async copyLoginHeader(): Promise<void> {
393:        AppGlyph({ name: 'profileContentPaste', glyphSize: 22, tint: this.themeColorAccent })
401:        .onClick(() => { this.copyLoginHeader(); })

# 6) 校验设置弹层（Slider + 五个 CheckRow + bottom 32）
> Select-String -Path 'entry/src/main/ets/components/booksource/SourceCheckSheet.ets' -Pattern 'Slider\(\{|this.CheckRow\(|padding\(\{ bottom: 32'
91:    Slider({
114:    this.CheckRow('搜索', this.checkSearch, true, (enabled: boolean) => {
119:    this.CheckRow('发现', this.checkDiscovery, true, (enabled: boolean) => {
124:    this.CheckRow('详情', this.checkInfo, true, (enabled: boolean) => {
129:    this.CheckRow('目录', this.checkCategory, this.checkInfo, (enabled: boolean) => {
134:    this.CheckRow('正文', this.checkContent, this.checkCategory, (enabled: boolean) => {
164:    .padding({ bottom: 32 })

# 7) 登录表单 button 行改 GlassCard 形态
> Select-String -Path 'entry/src/main/ets/components/booksource/SourceLoginSheet.ets' -Pattern "item.type === 'button'|themeColorSurfacePrimary|constraintSize\(\{ minHeight: 44"
47:  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FDFBFF';
151:      if (item.type === 'button') { continue; }
196:      if (item.type === 'button') {
206:          .constraintSize({ minHeight: 44 })
208:          .backgroundColor(this.themeColorSurfacePrimary)
```

### 7.3 构建（每次强制重编，删 `loader_out`/`loader`/`cache` 三目录）

| 改动批次 | exit | 构建结论 |
| --- | --- | --- |
| 列表页三处（Bold / Row space 8 / padding + 选中底色） | 0 | `> hvigor BUILD SUCCESSFUL in 52 s 376 ms` |
| 分组筛选网格 + 删死方法 | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 26 s 596 ms` |
| 选择框 M3 形态 | 0 | `> hvigor BUILD SUCCESSFUL in 51 s 267 ms` |
| 六处 showClose | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 1 s 700 ms` |
| 分组筛选形态 | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 51 s 192 ms` |
| save 语义 + 登录弹层拆分 | 0 | `> hvigor BUILD SUCCESSFUL in 52 s 746 ms` |
| 发现点 + LazyForEach key | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 2 s 953 ms` |
| 登录表单高度 + button 形态 | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 44 s 145 ms` |
| 登录头叠加 + 复制动作 | 0 | `> hvigor BUILD SUCCESSFUL in 1 min 35 s 870 ms` |

中途两次构建失败均**不是本轮文件**：
- `Error Message: Property 'trimmedCharCount' is missing in type '{ titles: undefined[]; ... }' but required in type 'ChapterScanResult'. At File: .../data/TxtChapterScanner.ets:342:7`（他人未跟踪文件，对方 6:43:45 补完后重编通过）。
- `Error Message: Cannot find name 'ReaderCanvasRenderer'. Did you mean 'CanvasRenderer'? At File: .../pages/Index.ets:7235:7`（他人 `ReaderCanvasSurface.ets` 中间态，随后补上）。

### 7.4 上机（模拟器 127.0.0.1:5555，1280x2832）

| 项 | 证据 | 结论 |
| --- | --- | --- |
| 状态栏避让 | `n1.jpeg` | 「书源」标题已下移，不再贴顶 |
| 列表页新形态 | `s1.jpeg` / `x1.jpeg` / `mj2.jpeg` | 行标题 14 Bold、副标题行首圆点、域名不再显示、三按钮顺序「搜索→分组→更多」 |
| 多选态 | `x4.jpeg` / `md.jpeg` | 「已选择 1/904」+ Close + actions 收起；20dp 方形选择框；底部浮动工具栏（全选/反选/删除/MoreVert）；FAB 隐藏 |
| 批量删除确认框 | `md2.jpeg` | 标题「删除」、正文「是否确认删除?」、确认/取消——与上游 `RuleListScaffold.kt:40-116` 一致；点取消未删数据 |
| 发现点绿/红切换 | `mj2.jpeg` + 库快照 | 点「禁用发现」后首行圆点由绿转红、其余保持绿；`lg2.db` 读回首行 `enabledExplore = False` |
| 批量「禁用发现」 | `q5.jpeg` | 长按第四行进多选 → 浮动工具栏 MoreVert → 菜单「禁用发现」(755,1172) → 第五行「番茄，书旗」圆点绿转红，其余行不变 |
| 批量「启用发现」 | `q6.jpeg` | 同样路径点「启用发现」(755,976) → 该行圆点红转回绿，数据恢复原状（双向验证） |
| 校验设置「取消」 | `q2.jpeg` | 点 (320,2632) 后弹层关闭、回到列表页，未改动任何设置 |
| 校验运行弹层 | `s7.jpeg` | 左齿轮/中「校验书源」/右对勾 + 输入框默认「我的」+「将校验 1 个书源」 |
| 校验设置弹层 | `mp4.jpeg` | 标题「校验设置」+ 超时滑块 180 + 五个复选框 + 取消/确认 |
| 分组筛选弹层 | `g3.jpeg` | 标题居中、搜索框、两列网格七项、高度自适应 |
| 编辑页字段 sheet | `m1.jpeg` | 点「源分组」卡片正常弹出（标题 + TextArea + 拖拽条，无右上 ×） |
| 编辑页更多菜单 | `o1.jpeg` | 下拉十项齐全，自动补全带勾 |
| 编辑页帮助 | `p1.jpeg` | 弹出「帮助」sheet 并渲染 `ruleHelp.md` 正文 |
| 登录 web 态 | `li.jpeg` | 标题「登录 · 小说网…」+ 对勾 + 内嵌 WebView（页面是源站自身反爬拦截页，非本地缺陷） |
| 登录 form 态 | `mk7.jpeg` | 九个按钮全部可见、深色卡片居中（GlassCard 形态） |
| 登录头弹层 | `mn5.jpeg` / `qa.jpeg` / `qb.jpeg` / `v-b.jpeg` | 弹层能弹出、标题「登录头」+ 右上复制图标都在。当时结论「被 form 弹层压住」**已被第 8 节证伪**：真实原因是登录头内容为空（本地无 `source.putLoginHeader` 桥接）、FIT_CONTENT 下只剩标题条，且两个 bindSheet 无法叠加。第 8 节已改为互斥显示 + 空态提示，上机通过。 |
| 调试页 | `z1.jpeg` / `z3.jpeg` / `z4.jpeg` / `z6.jpeg` / `w1.jpeg` | 标题「调试」、query 初值来自源 checkKeyWord、chip 高亮随 target 变、点 FAB 真跑出「过程/错误」条目、条目间距 10、详情 sheet 无右上 ×、空态笑脸随机 |

上机踩坑（供后续复用）：
- `uitest uiInput longClick` 不生效；长按进多选必须 `uitest uiInput drag 400 440 402 442 200`，其它起点（400 250 / 400 300）也不生效。
- 截图是 723x1600 降采样，点击坐标必须先换算成设备像素 1280x2832。
- `hdc file recv` 的本地路径必须反斜杠 Windows 绝对路径，写 `N:/...` 会被拼成 `N:\HarmonyProjects\N:/...`。
- 应用库在设备 `/data/app/el2/100/database/io.legado.harmony/entry/rdb/legado.db`（带 `-wal`），验证写回要连 `-wal` 一起拷。

### 7.5 本轮没做 / 已知差距

1. **日志面板（AppLogSheet）已在第 11 轮补齐（见第十一节）**。
2. **校验超时不能真中止请求**：本地用 `TimeoutGate` 在检查点抛错，网络请求本身不会被打断，只是不再继续后续步骤。上游是 `withTimeout` 真取消协程。
3. **编辑页 FAB tooltip 非原生**：ArkUI 的 `bindTips` 只在鼠标悬浮触发，触屏不弹；上游 M3 `Tooltip.kt:98/:162` 在触摸设备是长按。本地用 `LongPressGesture` + `bindPopup` 自建近似。
4. ~~登录表单布局未按 calculateFlexRows 排版~~ **第 9 轮已做**（提交 e5385eb）：`SourceLoginSheet.ets` 新增 `calculateFlexRows`（逐字照搬上游 `ExploreKindLayout.kt` 的 span 计算与行末均摊），`readItemStyles()` 从源 JSON 的 `loginUi[].style` 读 flexGrow / flexBasisPercent / wrapBefore / justify（引擎侧 `BookSourceScriptRunner.ts:6-16` 的 `BookSourceLoginItem` 不投影 style，只能页面里另读原始 JSON）。
5. ~~分组管理入口未实现~~ **第 9 轮已做**（提交 e5385eb）：更多菜单「分组管理」打开 `GroupManageSheet`，接上 `renameGroup` / `deleteGroups` 两个写回（照上游 `BookSourceViewModel.kt:388-413` 的 group 集合 remove/add 语义），并补了单个与批量两个「删除 / 是否确认删除?」确认框。
6. **登录头与 form 弹层叠加**：`qb.jpeg` 当时判断为「被 form 弹层压住」，第 8 节已证伪并修正 —— 真实原因是登录头内容恒空 + 两个 bindSheet 无法叠加。第 8 节改为互斥显示，上机通过（`v-b.jpeg` / `v-c.jpeg` / `s16.jpeg`）。
7. **模拟器锁**：本会话手工持有的锁在第 8 轮收尾时已释放（`tmp/emulator.lock` 目录已删除）。第 9～11 轮期间锁被 `session=lead-b8` 占用（since 2026-11-22 09:43:41），按项目 `AGENTS.md` 第 19 行未抢设备，这三轮改动均未经上机。

### 7.6 本轮提交清单（pathspec，未吞并工作区他人改动）

| 提交 | 内容 | 文件数/行数 |
| --- | --- | --- |
| `87ea51f` | 调试页条目间距改 List space 10 | 1 file, +3 −2 |
| `1b0263e` | 列表页选择框改 M3 Checkbox 方形形态并补勾选语义 | 1 file, +11 −3 |
| `e4addc9` | 六个半模态去掉右上关闭按钮 | 6 files, +29 −4 |
| `98353f0` | 分组筛选弹层改 FIT_CONTENT 并补左右内边距与居中标题 | 1 file, +18 −7 |
| `b9fad7e` | 修登录弹层不弹出并把保存语义拆成「退出/不退出」两档 | 3 files, +79 −40 |
| `660a4ed` | 修发现点恒为红与行内容改动不重绘 | 1 file, +44 −5 |
| `35c8a45` | 登录表单改上游 ExploreKindItem 形态并修内容被裁 | 1 file, +19 −3 |
| `f96b594` | 登录头弹层补 ContentCopy 动作并维持上游叠加形态 | 1 file, +26 −13 |

`pages/Index.ets` 本轮已提交（`b9fad7e`）——提交前用 `git diff -U2` 确认该文件只剩我的改动（他人 314 行改动已被对方自行提交），6 个 hunk 全是本次改动。

## 八、第 8 轮：登录头弹层（2026-11-22，提交 edc3f55）

### 8.1 问题与定位

上机现象：登录表单弹层左上 ⋮ → 「查看登录头」，只在屏幕底部露出一条「登录头」+ 复制图标，被 form 弹层压住。

定位过程（全部现取，不靠记忆）：

1. 先按「兄弟声明顺序决定层级」的假设改了 `build()`（提交 f4533a4，把两个 bindSheet 改成同级兄弟 Stack）。**上机证伪**：重装后截图 sha256 = `fa7887dd45ec921bb20973fcdb77e094c633839e6ffe2cd90537e0dbee21b2ab`，与改前 `qa.jpeg` / `qb.jpeg` 完全相同。
2. 查 SDK：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts` 的 `declare interface SheetOptions extends BindOptions` 从 :11753 起，字段只有 height(:11764) / detents(:11795) / showClose(:11821) / preferType(:11833) / title(:11843) / shouldDismiss(:11853) / enableOutsideInteractive(:11884) / mode(:11955) / radius(:12060) —— **没有 zIndex**，无法靠 options 调层级。
3. 查数据：用 `chk_lh.py` 读设备库 `lg2.db`（表 `book_sources`，904 条），**所有源的 `loginHeader` 都是 None 或空串**，只有 `loginUi` 有值。所以登录头内容本来就是空的，FIT_CONTENT 下只剩标题条 —— 「被压住」是误判。

真根因（上游现取 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/BaseSource.kt`）：登录头存在 **CacheManager**，不是书源 JSON 字段 ——

| 上游位置 | 行为 |
| --- | --- |
| BaseSource.kt:137-140 | `getLoginHeader() = CacheManager.get("loginHeader_${getKey()}")` |
| BaseSource.kt:141-144 | `getLoginHeaderMap()` 从上面的 JSON 反序列化 |
| BaseSource.kt:149-157 | `putLoginHeader(header)` 写 CacheManager，并从 header 里抽 Cookie 写 CookieStore |
| BaseSource.kt:158-161 | `removeLoginHeader()` = 删 CacheManager + 清 Cookie |

写入方是**书源 JS** 调 `source.putLoginHeader(...)`（`app/src/main/assets/defaultData/bookSources.json` 里可见大量调用，例如 exploreUrl / loginCheckJs / loginUrl 里都有）。本地 Stage 运行时不提供该桥接：全仓 grep `putLoginHeader` 只命中定义处 `BookSourceRuntimePersistenceImpl.ets:35` 的 `updateBookSourceLoginRuntime`，**没有任何调用点**。因此本地 `loginHeader` 恒为空。

### 8.2 改动表

| 本地文件:行号 | 改动 | 上游依据 |
| --- | --- | --- |
| entry/src/main/ets/components/booksource/SourceLoginSheet.ets:80 | 新增 `private suppressClose: boolean = false;`（主动收起主弹层去显示登录头时置 true，避免 onDisappear 回调 onClose 把整个组件卸载） | 上游两个弹层并列 show 不需要这个开关；本地互斥显示需要 |
| 同上 :302-305 | 「查看登录头」分支改为 `this.suppressClose = true; this.visible = false; this.headerSheetVisible = true;` | SourceLoginSheets.kt:88-101 登录头是独立 MarkdownSheet |
| 同上 :417 | 登录头内容为空时显示 `Text('暂无登录头')`（LABEL_MEDIUM + themeColorTextTertiary + 居中 + 上下 24 内边距） | 本地扩展：上游 `header?.content.orEmpty()` 为空时就是空白，本地能力缺口需明示 |
| 同上 :456 | 主弹层 `enableOutsideInteractive: true → false` | 上游 M3 ModalBottomSheet 点 scrim 走 onDismissRequest 关闭 |
| 同上 :480 | 登录头弹层 `enableOutsideInteractive: true → false` | 同上 |
| 同上 :484-487 | 登录头 onDisappear 里 `if (this.mode === 'form') { this.visible = true; }`（关掉登录头回到 form） | SourceLoginViewModel.kt:99-102 `DismissSheet` → `activeSheet = if (mode == Form) Form else null` |

### 8.3 关键结论（两条，都是上机实测）

1. **ArkUI 两个 bindSheet 不能叠加，兄弟声明顺序也不决定层级**。想「form 弹层上面再叠一个登录头」在 bindSheet 体系里做不到；本地改为互斥显示（打开登录头时收起主弹层，关掉后回主弹层），形态与上游不同但用户能看到登录头，不会只剩一条标题。
2. **`enableOutsideInteractive: true` 是「允许与弹层外部交互」= 点击穿透到下层、弹层不关**（common.d.ts:11877 默认 false）。要「点遮罩关闭」必须保持默认 false。此前六处 bindSheet 为对齐上游 `contentPaddingEnabled` 而设的 true 里，登录 sheet 两处是错的，本轮已改回 false。

### 8.4 验收（真实命令与输出）

```
$ Select-String -Path entry/src/main/ets/components/booksource/SourceLoginSheet.ets -Pattern 'suppressClose|enableOutsideInteractive|暂无登录头|headerSheetVisible = true|this.visible = true'
80: private suppressClose: boolean = false;
302: // suppressClose 防止主弹层的 onDisappear 把整个组件关掉。
303: this.suppressClose = true;
305: this.headerSheetVisible = true;
417: Text('暂无登录头')
455: // 同登录头：上游点 scrim 关闭，本地必须保持 enableOutsideInteractive 默认 false。
456: enableOutsideInteractive: false,
460: if (this.suppressClose) {
462: this.suppressClose = false;
478: // enableOutsideInteractive=true 是「允许与弹层外部交互」= 点击穿透到下层、
480: enableOutsideInteractive: false,
486: if (this.mode === 'form') { this.visible = true; }
```

### 8.5 构建

```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 30 s 671 ms
> hvigor BUILD SUCCESSFUL in 1 min 37 s 203 ms
```
（互斥显示 + suppressClose）

```
> hvigor Finished :entry:default@CompileArkTS... after 46 s 654 ms
> hvigor BUILD SUCCESSFUL in 52 s 997 ms
```
（遮罩改 false）

```
> hvigor Finished :entry:default@CompileArkTS... after 47 s 133 ms
> hvigor BUILD SUCCESSFUL in 53 s 404 ms
```
（空态提示）

三次均 `exit=0`，无 `Error Message:`。

### 8.6 上机证据

| 截图 | 内容 |
| --- | --- |
| v-a.jpeg | 登录 sheet 左上 ⋮ 菜单三项：查看登录头 / 删除登录头 / 日志 |
| v-b.jpeg | 点「查看登录头」→ 登录头**独立弹出**（form 弹层已收起，列表页可见），标题「登录头」+ 右上复制图标 + 正文「暂无登录头」 |
| v-c.jpeg | 点遮罩 → 登录头关闭、**回到 form 弹层**（与上游 DismissSheet 一致） |
| s16.jpeg | 空态提示「暂无登录头」最终形态 |

### 8.7 本轮没做 / 已知差距（新增一条）

1. **登录头内容恒为空**：本地 Stage 运行时不提供 `source.putLoginHeader` 桥接，书源 JS 写不进 header。要补齐需要在 Stage 运行时里实现该桥接（含从 header 抽 Cookie 写 CookieStore），属运行时能力改造，不在本次四页 UI 收窄范围内。
2. 登录头与 form 弹层无法叠加（bindSheet 限制），本地改互斥显示，形态与上游不同。
3. 其余差距沿用第 7 节：校验超时不能真中止请求；日志面板（AppLogSheet）已在第 11 轮补齐（见第十一节）；编辑页 FAB tooltip 非原生。~~登录表单未按 calculateFlexRows 排版~~、~~分组管理入口未实现~~ 两条已在第 9 轮（提交 `e5385eb`）解决，不再计入。


---

## 九、第 9 轮收窄（2026-11-22，提交 e5385eb / 6c97465）

本轮补三块此前记为「未做」的用户可感知缺口：分组管理弹层、登录表单分行排版、列表排序七档比较器。
三处都以 `legado-with-MD3` 现取源码为准，不是凭记忆。

### 9.1 改动表

| 本地文件:行号 | 改动 | 上游依据 |
| --- | --- | --- |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1643` | 新增 `allGroupNames()`：把每条 `bookSourceGroup` 按 `[,;，；]` 拆开、去空、去重，按中文排序 | `data/dao/BookSourceDao.kt:386-396` dealGroups + `constant/AppPattern.kt:39` `splitGroupRegex = Regex("[,;，；]")`；`:402-406` flowGroups |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1666` | `otherFilterOptions()` 改读 `allGroupNames()`（原来读 `@Prop groups`，而 Index 挂载时未传 → 恒空） | `BookSourceViewModel.kt:163-185` `repository.flowGroups()` |
| `entry/src/main/ets/pages/ProfileSubPages.ets:929` | 更多菜单 `groups` 分支由 `onUnavailableAction('书源分组管理尚未迁移…')` 改为打开 `GroupManageSheet` | `BookSourceScreen.kt:529-531` 菜单项 → `groupManage = true`；`:412-419` 接线 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:987` | 新增 `GroupManageSheet()`：标题在「分组管理」/「已选 N 个」间切换；选择态左侧 Close、右侧全选；每行尾部编辑/删除，点编辑展开行内 TextInput + 确认；长按进选择态；选择态行首 M3 方形 Checkbox、行底 `secondaryContainer`；底部「全选/全不选」+「删除所选 (N)」两按钮 | `GroupManageBottomSheet.kt:123-127` titleText、`:129-140` startAction、`:142-168` endAction、`:181-207` LazyColumn spacedBy 8、`:209-249` 底部双按钮、`:253-357` GroupItem（SettingItem 可展开 + 尾部 Edit/Delete + 选择态 AppCheckbox） |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1141` | 新增 `confirmDeleteGroup()`：单个分组删除确认框 | `GroupManageBottomSheet.kt:88-100` AppAlertDialog(title=delete, text=sure_del「是否确认删除?」, confirm=ok, dismiss=cancel) |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1162` | 新增 `confirmDeleteGroups()`：批量删除确认框 | `GroupManageBottomSheet.kt:102-121` |
| `entry/src/main/ets/pages/ProfileSubPages.ets:550` | 新增 `renameGroup(old, new)`：逐条把分组集合里的旧名换成新名再 `join(',')` 写回 | `BookSourceViewModel.kt:388-396` updateGroup |
| `entry/src/main/ets/pages/ProfileSubPages.ets:574` | 新增 `deleteGroups(names)`：一次从每条书源的分组集合里移除多个名字 | `BookSourceViewModel.kt:398-413` deleteGroups |
| `entry/src/main/ets/pages/ProfileSubPages.ets:592` | 新增 `sourceNumberField(json, key, fallback)`：按数值读 `sourceJson` 字段 | `BookSource.kt:77/79/81` lastUpdateTime/respondTime/weight 是数值列 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:368-390` | 排序七档重写：Weight 用 `weight`、Update 用 `lastUpdateTime` 降序、Enable 用 `enabled` 降序 + 名称兜底 | `BookSourceViewModel.kt:736-743` sortFor |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:51` | 新增 `FormRow`（一行表单项） | `ExploreKindLayout.kt:28-91` `calculateFlexRows` 返回 `List<List<Pair<T, Int>>>` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:57` | 新增 `FormItemStyle`（flexGrow / basisPercent / wrapBefore / justify） | `SourceLoginContract.kt:23-28` LoginRowLayoutUi |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:187` | 新增 `readItemStyles()`：从源 JSON 的 `loginUi` 按 name 取每项 `style` | 引擎 `BookSourceLoginItem`（`BookSourceScriptRunner.ts:6-16`）不投影 style，而上游排版完全依赖它（`SourceLoginViewModel.kt:339-342`） |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:241` | 新增 `calculateFlexRows()`：逐字照搬上游算法（maxSpan=6、文本行独占、basisPercent 取列数、flexGrow 占 3、否则 2、行末均摊补齐） | `ExploreKindLayout.kt:28-91` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:406` | 新增 `FormRowView()`：`Row({ space: 8 })` + 每项 `layoutWeight(item.span)` | `SourceLoginSheets.kt:152-170` Row(fillMaxWidth, spacedBy 8) + weight |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:545` | 表单由 `ForEach(this.items)` 竖排一列改为 `ForEach(this.rows)` 分行渲染，`Column({ space: 8 })` | `SourceLoginSheets.kt:158-165` Column(verticalScroll, spacedBy 8) |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:390-400` | 文本行改 M3 filled 文本框形态（顶部圆角 4 + 底部 1vp 指示线 + 下方 label），不再「上方说明 + 下方输入框」 | `SourceLoginSheets.kt:194-215` AppTextField(label=row.title, singleLine) |

### 9.2 验收 grep 真实输出

```
=== ProfileSubPages 本轮关键行号 ===
550: private async renameGroup(oldName: string, newName: string): Promise<void> {
574: private async deleteGroups(names: string[]): Promise<void> {
592: private static sourceNumberField(json: string, key: string, fallback: number): number {
929: } else if (key === 'groups') {
987: private GroupManageSheet() {
1141: private confirmDeleteGroup(group: string): void {
1162: private confirmDeleteGroups(): void {
1643: private allGroupNames(): string[] {
1666: private otherFilterOptions(): string[] {
=== SourceLoginSheet 本轮关键行号 ===
51: class FormRow {
57: class FormItemStyle {
91: @State private rows: FormRow[] = [];
187: private readItemStyles(): Map<string, FormItemStyle> {
241: private calculateFlexRows(items: FormItem[]): FormRow[] {
406: @Builder FormRowView(row: FormRow) {
417: private indexOfItem(item: FormItem): number {
545: ForEach(this.rows, (row: FormRow) => {
```

### 9.3 构建（两行）

```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 45 s 18 ms
> hvigor BUILD SUCCESSFUL in 1 min 52 s 48 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 30 s 602 ms
> hvigor BUILD SUCCESSFUL in 1 min 36 s 933 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 35 s 93 ms
> hvigor BUILD SUCCESSFUL in 1 min 41 s 341 ms
```
三次均 `exit=0`、`Select-String 'Error Message:'` 零命中。

### 9.4 上机

**本轮未上机。** 原因：`tmp/emulator.lock/owner` 显示 `session=lead-b8`（since 2026-11-22 09:43:41）占用中，
按项目 `AGENTS.md` 第 19 行「上机前先看模拟器有没有被别的对话占着，不许抢」，本会话未做任何设备操作。
待验证项：分组管理弹层形态与三个写回、登录表单分行效果、排序七档的实际顺序。

### 9.5 本轮没做 / 已知差距

1. ~~分组管理弹层的返回键拦截未接~~ **第 10 轮已做**：`ProfileSubPages.ets` 的 `bindSheet` 加 `onWillDismiss`（`:1899-1906`，其后 `:1907-1912` 是 `onDisappear`），`groupManageVisible && groupManageSelectionMode` 时拦下 `DismissSheetAction` 只退选择态、不关弹层，对齐上游 `GroupManageBottomSheet.kt:83-86` 的 `BackHandler`。
2. ~~分组管理里 `groups` 变化时选择集未收缩~~ **第 10 轮已做**（报告 10.5 第 5 条也记了「已在本轮修掉」）：写回后调 `pruneGroupManageSelection()`（`ProfileSubPages.ets:576-585`）按新分组集合收缩 `groupManageSelected`，只剔除已不存在的分组名、收缩后为空才退选择态，不再整体清空。
3. ~~登录表单 `toggle` 型走的是 Select 组件~~ **实现已核，与上游一致**：`SourceLoginSheet.ets:515-524` 的 `toggle` 分支用 `LoginKindItem`（GlassCard 圆角 12 + surface 底 + 居中 labelMediumEmphasized + 右侧图标），文案 `item.justify === 'right' ? viewName + value : value + viewName`，点击 `cycleToggle()` 在 chars 间循环后执行 action——对齐上游 `ExploreKindMultiTypeItem.kt:260-296` 的 `ToggleTypeItem`（`val text = if (left) "$char${displayName}" else "${displayName}$char"`、`nextIndex = (currentIndex + 1) % chars.size`）。右侧图标本地用 `profileRefresh`，上游是 `Icons.Default.Refresh`（`ExploreKindMultiTypeItem.kt:373-382`），语义一致。
   ~~`select` 型的尾部图标本地用 `profileExpandMore`~~ **第 14 轮已改**（提交 `3a5d98d`）：新增 `app_unfold_more.svg` + `AppGlyph` 的 `unfoldMore` 分支，`SourceLoginSheet.ets` 的 select 分支改用 `glyphName: 'unfoldMore'`，对齐上游 `Icons.Default.UnfoldMore`（`ExploreKindMultiTypeItem.kt:384-393`）；图标尺寸 14、`tint = outlineVariant` 两端本就一致。
4. 登录头内容恒空：本地引擎虽有 `putLoginHeader` 桥（`BookSourceStageWebRuntime.ts:1234`）且会把 `loginHeader` 写回 `sourceJson`，但真实 904 库里所有源该字段都是空——需要源脚本真的调用 `putLoginHeader` 才会有值，属运行时数据问题，不是 UI 缺陷。
5. 校验超时不能真中止请求、日志面板（AppLogSheet）已在第 11 轮补齐（见第十一节）；编辑页 FAB tooltip 非原生（用 LongPressGesture+bindPopup 近似）——三条沿用第八节结论。


---

## 十、第 10 轮收窄（2026-11-22，提交 9de523f / abce6aa / ed38257 / e942324 / 5f5fcec）

本轮补三处登录表单与分组管理里此前仍与上游不一致的用户可感知行为。
模拟器锁 `tmp/emulator.lock/owner` 全程被 `session=lead-b8` 占用，按项目 `AGENTS.md` 第 19 行未抢设备，
**本轮全部改动未经上机验证**，只做了强制重编。

### 10.1 改动表

| 本地文件:行号 | 改动 | 上游依据 |
| --- | --- | --- |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:72-159` | 新增 `@Component struct LoginKindItem`：button/toggle/select 三类共用的壳——GlassCard 圆角 12 + surface 底 + 居中 labelMediumEmphasized + 右侧 14vp trailingIcon（文字让出 30vp），点击按有无 `options` 分流到「执行 action」或「弹选项菜单」 | `ExploreKindItem.kt:46-145`（GlassCard + KindText：Box fillMaxWidth / heightIn(min) / padding vertical 8 / 文字 fillMaxWidth 居中 / trailingIcon 贴 CenterEnd + padding end 8） |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:468-472` | button 型改用 `LoginKindItem(glyphName: 'arrowForward')` | `ExploreKindMultiTypeItem.kt:358-371` trailingIcon = `Icons.AutoMirrored.Filled.KeyboardArrowRight` 14dp |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:477-490` | select 型改用 `LoginKindItem(glyphName: 'profileExpandMore', options: chars)`，文字为「标题 当前值」，选完执行 action | `ExploreKindMultiTypeItem.kt:298-352` SelectTypeItem：`displayText = "${displayName} $selected"`，点击弹 `RoundDropdownMenu`；`:384-393` trailingIcon = `Icons.Default.UnfoldMore` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:493-503` | toggle 型改用 `LoginKindItem(glyphName: 'profileRefresh')`，文字为「char + 标题」（justifySelf === 'right' 时反序），点击循环 chars | `ExploreKindMultiTypeItem.kt:259-296` ToggleTypeItem：`text = if (left) "$char$displayName" else "$displayName$char"`，`internalOnClick` 里 `(currentIndex + 1) % chars.size`；`:373-382` trailingIcon = `Icons.Default.Refresh` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:521-530` | 新增 `cycleToggle()`：在 chars 里找当前值切到下一个（越界回 0），写回后执行 action | `ExploreKindMultiTypeItem.kt:287-293` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:419` | 删除已成死代码的 `selectOptions()`（`Select(` 组件已不再使用） | — |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:23` | import 去掉不再使用的 `LABEL_LARGE` | — |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:255-262` | 新增 `resolveTitle()`：viewName 为空用 name；长度 3..19 且首尾单引号时去引号 | `SourceLoginViewModel.kt:238-244` resolveTitle |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:273-278` | select/toggle 型初值在 default 为空时回退 `chars[0]` | `SourceLoginViewModel.kt:220-232`：`if (row.type in setOf(select, toggle) && loginInfo[row.name].isNullOrEmpty()) loginInfo[row.name] = row.default ?: options.firstOrNull().orEmpty()` |
| `entry/src/main/ets/pages/ProfileSubPages.ets:576-585` | 新增 `pruneGroupManageSelection()`：分组集合变化后把选择集与现存分组取交集，为空则退选择态 | `GroupManageBottomSheet.kt:74-81`：`selectedGroups = selectedGroups.intersect(groups.toSet())`，空则退选择态 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:568` / `:603` | `renameGroup()` 与 `deleteGroups()` 末尾各接一次 `pruneGroupManageSelection()` | 同上 |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1892-1900` | 分组管理所在 bindSheet 加 `onWillDismiss`：选择态下拦 `PRESS_BACK` 只退选择态、不关弹层，其余情况才 `action.dismiss()` | `GroupManageBottomSheet.kt:83-86` `BackHandler { if (inSelectionMode) { 退选择态 } }`；SDK `common.d.ts:12287` PRESS_BACK 语义含「Touching the Back button」、`:11863` `onWillDismiss?: Callback<DismissSheetAction>` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:500-513` | 文本行改为「标签在输入框上方」，顺序与上游 AppTextField 的 label 一致（ArkUI TextInput 无 floating label） | `SourceLoginSheets.kt:204-221` `AppTextField(value, label = row.title, singleLine, visualTransformation = Password if row.password)` |
| `entry/src/main/ets/pages/ProfileSubPages.ets:1754-1772` | 列表页搜索行补 `.id('my_book_source_search')` + `.onAppear(() => focusControl.requestFocus(...))`（展开即聚焦弹键盘），容器补 `transition(OPACITY + scale(y 0.6))` 进出动画 | `SearchBar.kt:74-84` `LaunchedEffect(autoFocus) { if (autoFocus && !hasFocused) { focusRequester.requestFocus(); keyboardController?.show() } }`（默认 `autoFocus = true`）；`DynamicTopAppBar.kt:127-134` `AnimatedVisibility(enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut())` |

### 10.1.1 顺带查清的上游实现位置

此前报告把「上游搜索框实现」列为待查（`ui/widget/components/search/AppSearchBar.kt` 与 `SearchBar.kt`
这两个路径在 legado-with-MD3 下**不存在**）。本轮现取确认真实路径是：

- `ui/widget/components/SearchBar.kt`（156 行）：M3 分支 `Surface(fillMaxWidth, padding bottom 4,
  shape = RoundedCornerShape(32.dp), color = surfaceContainerLow)` 包 `AppDenseTextField(
  backgroundColor = Color.Transparent, lineLimits = SingleLine, keyboardOptions imeAction = Search,
  leadingIcon = AppIcon(Search, padding horizontal 12))`；默认 `autoFocus = true`。
- `ui/widget/components/AppSearchBar.kt`（168 行）：M3 `SearchBar` + `ExpandedFullScreenSearchBar` 全屏搜索形态，
  书源页**没有**用它。
- 书源页实际调用链：`RuleListScaffold.kt:94-96` → `ListScaffold.kt:106-111` → `DynamicTopAppBar.kt:135-142`
  的 `SearchBar(query, onQueryChange, onSearch, placeholder = searchPlaceholder, trailingIcon, dropdownMenu)`，
  外层 `AnimatedVisibility(visible = state.isSearch, enter = expandVertically() + fadeIn(),
  exit = shrinkVertically() + fadeOut())`，`modifier = Modifier.adaptiveHorizontalPadding()`。

### 10.2 真实数据核对（`show_loginui.py` 读设备库）

```
=== 🍅 番茄小说聚合API 共 9 项 ===
  name= '当前模式' type= button chars= None default= None style= {'layout_flexGrow': 1, 'layout_flexBasisPercent': 0.4}
  ...
=== 七猫四合一本地版（同人） 共 32 项 ===
  name= '段评开关' type= toggle chars= ['🔳', '✅'] default= '🔳' style= {...'layout_flexBasisPercent': 0.33}
  name= '◎ SVG大小' type= select chars= ['text', 'TEXT'] default= 'text' style= {...'layout_flexBasisPercent': 0.48}
  name= '◎ 模板' type= select chars= ['起点', '样式一', '样式二', '样式三'] default= '起点' style= {...}
  name= '◎ 评论主题' type= select chars= ['自动', '浅色', '深色'] default= '自动' style= {...}
```

结论：真实 loginUi 里 button 无 chars、toggle 与 select 都带 chars、select 都带 default——
所以 toggle 渲染成下拉框（本轮修掉）与 select 缺 default 时留空（本轮修掉）都会直接影响用户看到的控件。

### 10.3 验收 grep 真实输出

```
=== SourceLoginSheet 本轮关键行号 ===
64: struct LoginKindItem {
466: LoginKindItem({
476: LoginKindItem({
491: LoginKindItem({
511: private cycleToggle(item: FormItem, index: number): void {
255: private resolveTitle(item: BookSourceLoginItem): string {
283: // 上游 SourceLoginViewModel.kt:220-232
=== ProfileSubPages 本轮关键行号 ===
576: private pruneGroupManageSelection(): void {
568: this.pruneGroupManageSelection();
603: this.pruneGroupManageSelection();
```

### 10.4 构建（两行 × 三次，均 exit=0、无 Error Message）

```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 27 s 379 ms
> hvigor BUILD SUCCESSFUL in 1 min 33 s 542 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 35 s 484 ms
> hvigor BUILD SUCCESSFUL in 1 min 42 s 399 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 1 min 29 s 916 ms
> hvigor BUILD SUCCESSFUL in 1 min 36 s 376 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 59 s 886 ms
> hvigor BUILD SUCCESSFUL in 1 min 7 s 275 ms
```
```
> hvigor Finished :entry:default@CompileArkTS... after 54 s 171 ms
> hvigor BUILD SUCCESSFUL in 1 min 589 ms
```

### 10.5 上机

**本轮未上机。** 锁 `tmp/emulator.lock/owner` 全程为 `session=lead-b8`（since 2026-11-22 09:43:41，
purpose 含「第9/第10轮上机验收」），按项目 `AGENTS.md` 第 19 行「上机前先看模拟器有没有被别的对话占着，
不许抢」未做任何设备操作。待验证项：

1. 登录表单里 toggle 型显示成「🔳段评开关」并带刷新图标、点击循环成「✅段评开关」；
2. select 型显示成「◎ 模板 起点」并带展开图标、点击弹选项菜单；
3. button 型右侧出现箭头图标；
4. 分组管理里删掉一个已选中的分组后，「删除所选 (N)」计数随之减少、全删光后退回非选择态。
5. 分组管理选择态下按系统返回键：只退出选择态、弹层仍在；
6. 登录表单文本行（邮箱/密码）标签显示在输入框上方。
7. 列表页点搜索按钮：搜索行淡入并纵向展开、输入框立即获得焦点弹出键盘；再点收起时反向消失。

### 10.6 本轮没做 / 已知差距

1. ~~分组管理弹层的系统返回键~~ **本轮已做**：给 bindSheet 加 `onWillDismiss`，在选择态下拦下
   `DismissReason.PRESS_BACK` 只退选择态、不关弹层（见 10.1 表最后两行）。未上机验证。
2. **上游 `resolveTitle` 的 JS 求值分支**：viewName 是 `'...'` 之外的可求值表达式时，上游会 `evaluate(viewName)`；
   本地没有在 UI 线程求值脚本的通道，只做去引号，保留原文。
3. 登录头内容恒空（源脚本未调 `putLoginHeader`）——沿用第八节结论，属运行时数据问题。
4. 校验超时不能真中止请求、日志面板（AppLogSheet）已在第 11 轮补齐（见第十一节）；编辑页 FAB tooltip 非原生。
5. 第 9 轮 9.5 里「缺 `selectedGroups.intersect(groups)` 收缩」一条已在本轮修掉，此处不再重复计。

## 十一、第 11 轮：日志弹层（2026-11-22，提交 3fb98a8）

### 11.1 起因：一条被证伪的「已知差距」

第 7～10 轮的报告一直在「没做 / 已知差距」里写着「调试页 AppLogSheet 无载体」。本轮核对时发现**这个判断是错的**：

- 本地 `N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/lib/AppLog.ets`（32 行）早就有 `AppLog` 类：`limit = 500` 的内存环形日志，`put(message)` / `getAll()`（返回倒序副本）/ `clear()` / `timeLabel()`。
- 它被 10 处真实调用：`bookSource/WebBookService.ets:178`、`:217`、`bookSource/BookSourceRuntime.ets:75`、`data/BookRepository.ets:261`、`:274`、`:500`、`:595`、`:840`、`:875`、`:929`、`:950`。
- 缺的只是**读它的一份 UI**，不是数据载体。

同时发现两处真实偏差（用户可感知）：

| 偏差 | 上游 | 本地改前 |
| --- | --- | --- |
| 编辑页溢出菜单「日志」的去向 | `BookSourceEditViewModel.kt:96` `ShowLog -> activeSheet = BookSourceEditSheet.Log`，由 `BookSourceEditScreen.kt:180-183` `AppLogSheet(show = activeSheet is Log)` 渲染 | 直接 `onOpenSourceDebug(url)` 跳到**调试页** |
| 登录页溢出菜单「日志」的去向 | `SourceLoginSheets.kt:102-105` `AppLogSheet(show = activeSheet == Log)` | `onUnavailableAction('本地未接入日志面板')` 只弹一句提示 |

调试页是**另一个入口**：`BookSourceEditScreen.kt:100-110` 顶栏的 BugReport 按钮 → `SaveAndDebug` → `OpenDebug`，本地对应 `saveAndDebug()`（`BookSourceEditPage.ets:585` 仍调用 `onOpenSourceDebug`，未改动）。

### 11.2 上游依据（现取自 bba5c64）

`N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/log/AppLogSheet.kt`（136 行）：

| 上游行 | 内容 |
| --- | --- |
| `:34-37` | `fun AppLogSheet(show: Boolean, onDismissRequest: () -> Unit)` |
| `:41-45` | `LaunchedEffect(show) { if (show) logs = loadAllLogs() }` |
| `:47-60` | `AppModalBottomSheet(title = stringResource(R.string.log), endAction = { MediumTonalButton(onClick = { clearAllLogs(); logs = emptyList() }, icon = Icons.Default.DeleteSweep, contentDescription = stringResource(R.string.clear)) })` |
| `:62-63` | `EmptyMessage(modifier = Modifier.fillMaxWidth(), message = stringResource(R.string.no_logs))` |
| `:65-74` | `LazyColumn(fillMaxWidth, contentPadding = PaddingValues(bottom = 16.dp))` + `items(logs)` → `LogItem(item) { showDetail = item.content }` |
| `:93-104` | `loadAllLogs()`：`AppLog.logs` 的 `(time, message, throwable)` → `LogEntry`，有 throwable 时拼 `"$message\n${throwable.stackTraceToString()}"` |
| `:111-135` | `LogItem` = `Column(fillMaxWidth().clickable(onClick).padding(16.dp))` 内 时间 `labelMedium`/`outline` + 内容 `bodyMedium`/`onSurface`/`padding(top 4)`/`maxLines = 2` |

`LogDetailSheet.kt`（44 行）：`:23` `AppAlertDialog(show, onDismissRequest, title = "Log", content = { SelectionContainer { Column(heightIn(max = 400.dp).verticalScroll(...)) { AppText(content, style = bodySmall) } } }, confirmText = stringResource(android.R.string.ok), onConfirm = onDismissRequest)`。

中文串（`values-zh-rCN/strings.xml`）：`log=日志`、`clear=清除`、`no_logs=暂无日志`。

### 11.3 改动表（行号现取）

| 本地文件:行号 | 改动 | 上游 composable:行号 |
| --- | --- | --- |
| `components/booksource/SourceLoginSheet.ets:27` | 新增 `import { AppLog } from '../../lib/AppLog';` | — |
| `components/booksource/SourceLoginSheet.ets:198-202` | 新增 `logSheetVisible` / `logLines` / `logDetail` 三个 @State | `AppLogSheet.kt:38-39` 的 `logs` / `showDetail` |
| `components/booksource/SourceLoginSheet.ets:219-221` | `onSourceUrlChanged()` 里重置日志三态 | `:41-45` 的 `LaunchedEffect(show)` |
| `components/booksource/SourceLoginSheet.ets:264-273` | 新增 `logTimePart` / `logMessagePart`（把 `[HH:mm:ss] 正文` 拆两行） | `:121-134` 时间行 + 内容行 |
| `components/booksource/SourceLoginSheet.ets:644-650` | 菜单「日志」分支：收起主弹层 → `logLines = AppLog.getAll()` → 开日志弹层 | `SourceLoginSheets.kt:102-105` |
| `components/booksource/SourceLoginSheet.ets:781-829` | 新增 `@Builder LogSheet()`：标题「日志」+ 右上清除 + 空态「暂无日志」+ List | `AppLogSheet.kt:47-76` |
| `components/booksource/SourceLoginSheet.ets:831-847` | 新增 `@Builder LogItemView()`：时间 `LABEL_MEDIUM`/`themeColorTextTertiary` + 内容 `BODY_MEDIUM`/`themeColorTextPrimary`/`maxLines 2`/`padding 16` | `:111-135` |
| `components/booksource/SourceLoginSheet.ets:849-877` | 新增 `@Builder LogDetailSheet()`：标题「Log」+ `BODY_SMALL` 正文 `maxHeight 400` + 「确定」 | `LogDetailSheet.kt:23-43` |
| `components/booksource/SourceLoginSheet.ets:933-957` | build() 挂日志弹层与日志详情弹层（各一个 1x1 兄弟 Stack，避开「一个组件只能绑一个半模态」） | — |
| `pages/BookSourceEditPage.ets:16` | 新增 `import { AppLog } from '../lib/AppLog';` | — |
| `pages/BookSourceEditPage.ets:183-185` | 新增 `logSheetVisible` / `logLines` / `logDetail` | `AppLogSheet.kt:38-39` |
| `pages/BookSourceEditPage.ets:370-375` | 菜单 `key === 'log'` 由 `onOpenSourceDebug(url)` 改为开日志弹层 | `BookSourceEditViewModel.kt:96` + `BookSourceEditScreen.kt:180-183` |
| `pages/BookSourceEditPage.ets:404-413` | 新增 `logTimePart` / `logMessagePart` | `:121-134` |
| `pages/BookSourceEditPage.ets:654-668` | build() 挂日志弹层与日志详情弹层 | — |
| `pages/BookSourceEditPage.ets:816-897` | 新增 `LogSheetBuilder` / `LogDetailBuilder` 两个 @Builder | `AppLogSheet.kt:47-76` + `LogDetailSheet.kt:23-43` |

本地没有 `Icons.Default.DeleteSweep` 的等价资源，清除动作复用已存在的 `AppGlyph 'clearAll'`（其 path 与上游 `ic_clear_all.xml` 逐字一致，调试页「清空日志」已在用），语义同为「清除日志」。

### 11.4 验收 grep（真实输出）

```
$ Select-String -Path 'entry/src/main/ets/components/booksource/SourceLoginSheet.ets' -Pattern "AppLog|logSheetVisible|LogSheet|logDetail"
27:import { AppLog } from '../../lib/AppLog';
198:  @State private logSheetVisible: boolean = false;
200:  @State private logLines: string[] = [];
202:  @State private logDetail: string = '';
219:    this.logSheetVisible = false;
220:    this.logDetail = '';
221:    this.logLines = [];
261:   * AppLog.put 存的是 `[HH:mm:ss] 正文`（lib/AppLog.ets:12），列表项要把时间与正文分开：
264:  private logTimePart(line: string): string {
270:  private logMessagePart(line: string): string {
644:          // 上游 :102-105 打开 AppLogSheet。本地 AppLog（lib/AppLog.ets）已有同一份内存日志，
648:          this.logLines = AppLog.getAll();
649:          this.logSheetVisible = true;
781:  @Builder LogSheet() {
799:            AppLog.clear();
804:      if (this.logLines.length === 0) {
812:          ForEach(this.logLines, (line: string, index: number) => {
831:  @Builder LogItemView(line: string, index: number) {
845:    .onClick(() => { this.logDetail = line; })
849:  @Builder LogDetailSheet() {
857:        Text(this.logDetail)
867:        .onClick(() => { this.logDetail = ''; })
933:    .bindSheet($$this.logSheetVisible, this.LogSheet(), {
950:    .bindSheet(this.logDetail.length > 0, this.LogDetailSheet(), {
```

```
$ Select-String -Path 'entry/src/main/ets/pages/BookSourceEditPage.ets' -Pattern "AppLog|logSheetVisible|key === 'log'|onOpenSourceDebug"
16:import { AppLog } from '../lib/AppLog';
158:  onOpenSourceDebug: (sourceUrl: string) => void = (_sourceUrl: string) => {};
183:  @State private logSheetVisible: boolean = false;
184:  @State private logLines: string[] = [];
185:  @State private logDetail: string = '';
319:    const needUrl = key === 'login' || key === 'clear_cookie' || key === 'log' ||
370:    } else if (key === 'log') {
373:      this.logLines = AppLog.getAll();
374:      this.logSheetVisible = true;
585:    this.onOpenSourceDebug(url);
654:      .bindSheet($$this.logSheetVisible, this.LogSheetBuilder(), {
663:      .bindSheet(this.logDetail.length > 0, this.LogDetailBuilder(), {
816:  @Builder LogSheetBuilder() {
879:  @Builder LogDetailBuilder() {
```

`onOpenSourceDebug` 仍有 `:585` 一个调用点（顶栏 BugReport 的 `saveAndDebug()`），是上游 `SaveAndDebug → OpenDebug` 的正确入口，未受影响。

### 11.5 构建（强制重编，删 `loader_out`/`loader`/`cache` 三目录）

| 次序 | 范围 | 结论 |
| --- | --- | --- |
| 1 | 登录页日志弹层 | `exit=0`，`> hvigor Finished :entry:default@CompileArkTS... after 1 min 30 s 632 ms` / `> hvigor BUILD SUCCESSFUL in 1 min 36 s 945 ms` |
| 2 | 编辑页日志弹层 | `exit=0`，`> hvigor Finished :entry:default@CompileArkTS... after 1 min 32 s 767 ms` / `> hvigor BUILD SUCCESSFUL in 1 min 38 s 904 ms` |

两次 `Select-String -Pattern 'Error Message:'` 均零命中。

### 11.6 上机

**未上机**。原因：`N:/HarmonyProjects/legado-with-md3-harmonyos/tmp/emulator.lock/owner` 显示 `session=lead-b8`，`since=2026-11-22 09:43:41`，到本轮结束时已占用 111 分钟（超过 90 分钟 TTL）。按项目 `AGENTS.md` 第 19 行「上机前先看模拟器有没有被别的对话占着，不许抢」，本轮未做任何设备操作，也未擅自清除他人锁。

待验证项：

1. 登录页 ⋮ 菜单点「日志」→ 主弹层收起、日志弹层弹出，标题「日志」+ 右上清除图标。
2. 有日志时列表项显示 `[HH:mm:ss]` 时间行 + 正文两行；点某条弹「Log」详情弹层（正文可滚动、最高 400）。
3. 点右上清除 → 变空态「暂无日志」。
4. 关掉日志弹层 → 回登录表单（`mode === 'form'` 时）。
5. 编辑页溢出菜单点「日志」→ 弹日志弹层（**不再**跳调试页）；顶栏 BugReport 仍进调试页。

### 11.7 本轮没做 / 已知差距

1. **清除图标不是 DeleteSweep**：上游 `Icons.Default.DeleteSweep`（扫帚+垃圾桶）本地无对应资源，复用 `clearAll`（其 path 与上游 `ic_clear_all.xml` 一致）。语义相同、图形不同。
2. 上游 `loadAllLogs()` 会把 throwable 的 `stackTraceToString()` 拼在消息后面；本地 `AppLog.put(message)` 只接字符串，调用点自行拼异常文本（如 `WebBookService.ets:178` 的 `${e instanceof Error ? e.message : String(e)}`），所以本地日志里没有完整堆栈。
3. 上游 `AppLog.logs` 每条带毫秒级 `time: Long`，时间行由 `LogUtils.logTimeFormat` 格式化；本地 `AppLog.timeLabel()` 只到秒，且时间已拼进消息字符串，`logTimePart` 靠首个 `]` 拆分。
4. 日志详情弹层本地用 bindSheet 承载（上游是 `AppAlertDialog`，即居中对话框）。内容与度量一致，形态是底部弹层而非居中弹窗——本地未引入 `openCustomDialog` 的居中弹窗通道。
5. 已知差距（延续）：resolveTitle 的 JS 求值分支本地不做、登录头内容恒空（源脚本未调 `putLoginHeader`）、校验超时不能真中止请求、编辑页 FAB tooltip 非原生。

## 十二、第 12 轮：清除图标补齐 DeleteSweep + 报告过时结论勘误（2026-11-22，提交 0e7405e）

### 12.1 起因

第 11 节把「日志弹层清除图标不是上游 `DeleteSweep`，复用 `clearAll`」记成已知差距。本轮先查了上游有没有这个图标资源：

```
$ Get-ChildItem -Recurse -Include '*sweep*'   (N:/HarmonyProjects/legado-with-MD3)
（无结果）
$ Get-ChildItem 'app/src/main/res/drawable' -Filter 'ic_*all*.xml'
ic_clear_all.xml
ic_select_all.xml
```

上游用的是 Material Icons 字体里的 `Icons.Default.DeleteSweep`（矢量字体字形，不是 drawable 资源），所以仓库里没有同名 xml。本地要等价，只能自己补一份同路径的 SVG。

### 12.2 改动

| 本地文件:行号 | 改动 | 上游依据 |
| --- | --- | --- |
| `entry/src/main/resources/base/media/app_delete_sweep.svg`（新建） | 24×24 Material `DeleteSweep` 路径（垃圾桶 + 三条递减横线），`fill="#E1E2E7"` 与同目录 `app_clear_all.svg` 一致 | `AppLogSheet.kt:52` `icon = Icons.Default.DeleteSweep` |
| `components/AppGlyph.ets:1` | `AppGlyphName` 联合类型插入 `'deleteSweep'` | — |
| `components/AppGlyph.ets:202-205` | 新增 `else if (this.name === 'deleteSweep')` 分支，`Image($r('app.media.app_delete_sweep'))` | — |
| `components/booksource/SourceLoginSheet.ets:790-791` | 日志弹层右上清除图标 `'clearAll'` → `'deleteSweep'` | `AppLogSheet.kt:52` |
| `pages/BookSourceEditPage.ets:824-825` | 同上 | `AppLogSheet.kt:52` |

`clearAll` 分支保留不动——调试页顶栏「清空日志」用的是上游 `Icons.Default.ClearAll`（`BookSourceDebugScreen.kt:76-80`），两者是不同图标、不同语义，不能合并。

### 12.3 构建

强制重编（删 `loader_out` / `loader` / `cache`）：`exit=0`，`> hvigor Finished :entry:default@CompileArkTS... after 1 min 53 s 372 ms` / `> hvigor BUILD SUCCESSFUL in 2 min 250 ms`，`Select-String 'Error Message:'` 零命中。

提交 `0e7405e` feat(booksource): 日志弹层清除图标改用上游 DeleteSweep — 4 files changed, 10 insertions(+), 3 deletions(-)。

### 12.4 顺带勘误：报告里三条已被代码推翻的旧结论

通读第七章、第八章的「没做 / 已知差距」时发现三条早已被后续提交改掉、但正文没跟着改的结论，本轮按代码现状改回：

| 报告位置 | 旧结论 | 代码现状 | 改法 |
| --- | --- | --- | --- |
| 7.5 第 4 条 | 「登录表单布局未按 calculateFlexRows 排版，本地是一列竖直排列」 | 第 9 轮 `e5385eb` 已加 `calculateFlexRows` + `readItemStyles`（`SourceLoginSheet.ets`），按 `maxSpan=6` 分行 | 划掉，注明提交号与实现位置 |
| 7.5 第 5 条 | 「分组管理入口未实现，仍走 `onUnavailableAction`」 | 第 9 轮 `e5385eb` 已实现 `GroupManageSheet` + `renameGroup` / `deleteGroups` | 划掉，注明提交号 |
| 第六章末第 5 条 | 「校验运行弹层的输入框不是上游 AppTextField 形态」 | 提交 `f8b35f7` 已改 M3 filled（`SourceCheckRunSheet.ets:90-115`：`surfaceContainerHighest` 底、顶部圆角 4、浮动 label、底部 1dp 指示线） | 划掉，注明提交号与实现位置 |

另外 7.5 第 7 条（模拟器锁）原文自相矛盾——「已释放（已删除）」后面又写「收工需释放」，一并改成如实记录：第 8 轮收尾已释放；第 9～11 轮锁被 `session=lead-b8` 占用，这三轮未上机。

### 12.5 本轮没做 / 已知差距

1. **仍未上机**：`N:/HarmonyProjects/legado-with-md3-harmonyos/tmp/emulator.lock/owner` 是 `session=lead-b8`、`since=2026-11-22 09:43:41`，本轮结束时已占用 125 分钟（超 90 分钟 TTL）。按项目 `AGENTS.md` 第 19 行未抢设备、未清他人锁。
2. **DeleteSweep 图形是自己画的**：上游是 Material Icons 字体字形，本地是手写 SVG path（垃圾桶主体 + 三条递减横线）。形状与 Material 官方一致，但不是从上游仓库取来的字节级副本——上游仓库里没有这份矢量数据可复制。
3. 第 11 节其余四条差距仍然成立：`AppLog.put` 不接 throwable、时间只到秒、日志详情用 bindSheet 而非居中对话框、`resolveTitle` 的 JS 求值分支本地不做。

---

## 十三、第 13 轮收窄（2026-11-22，提交 d644f70）

### 13.1 起因

第 12 轮核对调试页时发现：上游 `BookSourceDebugScreen.kt:206-217` 的 `DebugChipRow` 是

```kotlin
LazyRow(state, modifier = Modifier.fillMaxWidth().fadingEdge(state, gradientWidth = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp))
```

而本地三处 chip 行（目标 / 示例 / 过滤）只有 `Scroll(){ Row(){ ForEach } }.scrollBar(BarState.Off).width('100%')`，
横向滚到边界时没有渐变淡出提示，用户看不出「右边还有内容」。

### 13.2 SDK 依据（现取）

- `D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts:25304-25316`：
  `fadingEdge(enabled: Optional<boolean>, options?: FadingEdgeOptions): T;`，`@since 14`。
- `common.d.ts:15984-15996`：`declare interface FadingEdgeOptions { fadingEdgeLength?: LengthMetrics; }`。
- 项目内此前无 `fadingEdge` 用例（仅 `ReaderPage.ets:42` 用过 `LengthMetricsUnit`），属首次引入。

### 13.3 改动表

| 本地文件:行号 | 改动 | 上游 composable:行号 |
| --- | --- | --- |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:21-22` | 新增 `import { LengthMetrics } from '@kit.ArkUI';` 与一行中文注释 | — |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:436-437` | 目标 chip 行的 `Scroll` 补 `.fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(16) })` | `BookSourceDebugScreen.kt:206-217` `DebugChipRow` 的 `fadingEdge(gradientWidth = 16.dp)` |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:463-464` | 示例 chip 行同上 | 同上 |
| `entry/src/main/ets/pages/BookSourceDebugPage.ets:487-488` | 过滤 chip 行同上 | 同上 |

间距方面：上游 `spacedBy(8.dp)`，本地靠 `DebugChip` 自身 `margin({ right: 8 })` 兜住（`BookSourceDebugPage.ets:76`），
视觉等价，本轮未改。

### 13.4 构建

强制重编（删 `entry/build/default/intermediates/{loader_out,loader,cache}`）后：

```
exit=0
> hvigor Finished :entry:default@CompileArkTS... after 45 s 577 ms
> hvigor BUILD SUCCESSFUL in 51 s 830 ms
```

`Select-String -Pattern 'Error Message:'` 零命中。

### 13.5 提交

```
d644f70 feat(booksource): 调试页 chip 行补 fadingEdge，对齐上游 DebugChipRow 渐变边缘
 1 file changed, 8 insertions(+)
```

pathspec 提交，未吞并工作区其他改动。

### 13.6 本轮没做 / 未验

1. **未上机**：`tmp/emulator.lock/owner` 全程为 `session=lead-b8`（since 2026-11-22 09:43:41，epoch=1795311821），
   本轮结束时已持有 137 分钟（超 90 分钟 TTL）。按项目 `AGENTS.md` 第 19 行「上机前先看模拟器有没有被别的对话占着，
   不许抢」未抢设备、未擅自清他人锁。fadingEdge 的实际视觉效果（渐变宽度 16vp、只在内容溢出侧出现）
   **没有截图证据**，只有编译证据。
2. 上游 `fadingEdge` 的 `state` 参数（LazyRow 的 scroll state）在 ArkUI 侧不需要传，本地只传 `true`，
   语义等价但没有逐像素对照。
3. 第 10～12 轮遗留的待上机项仍然全部未验，清单见第 11.6 / 12.5 节。

---

## 十四、第 14 轮收窄（2026-11-22，提交 3a5d98d）

### 14.1 起因

第 12 轮核对登录表单时，把「`select` 型尾部图标」记为已知差距：上游 `ExploreKindMultiTypeItem.kt:384-393`
用 `Icons.Default.UnfoldMore`，本地用 `profileExpandMore`（下箭头），两者语义相近但图形不同。

### 14.2 上游依据（现取）

`N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/explore/ExploreKindMultiTypeItem.kt:354-398`
的 `rememberTrailingIcon(type, isSelected)`：

| 控件类型 | 上游图标 | 尺寸 | 颜色 |
| --- | --- | --- | --- |
| `button` | `Icons.AutoMirrored.Filled.KeyboardArrowRight` | `height(14.dp)` | 选中 `onPrimaryContainer.copy(alpha=0.7f)`，否则 `outlineVariant` |
| `toggle` | `Icons.Default.Refresh` | `height(14.dp)` | 同上 |
| `select` | `Icons.Default.UnfoldMore` | `height(14.dp)` | 同上 |

上游仓库里没有 `UnfoldMore` 的 drawable（`Get-ChildItem -Recurse -Filter '*unfold*'` 零命中），
它是 Material Icons 字体字形，只能按官方 24dp 路径自绘。

### 14.3 改动表

| 本地文件:行号 | 改动 | 上游 composable:行号 |
| --- | --- | --- |
| `entry/src/main/resources/base/media/app_unfold_more.svg`（新建） | Material `UnfoldMore` 24×24 路径：上下两个三角 + 各自一条斜边，`fill="#E1E2E7"`（与同目录其他 app_* 图标一致） | `ExploreKindMultiTypeItem.kt:384-393` |
| `entry/src/main/ets/components/AppGlyph.ets:1` | `AppGlyphName` 联合类型尾部加 `'unfoldMore'` | — |
| `entry/src/main/ets/components/AppGlyph.ets:212-214` | 新增 `unfoldMore` 分支，映射 `$r('app.media.app_unfold_more')` | 同上 |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:502-506` | select 分支 `glyphName: 'profileExpandMore'` → `'unfoldMore'`（注释在 `:502`，值在 `:506`），注释写明上游出处 | `ExploreKindMultiTypeItem.kt:384-393` |

`button` 型（`arrowForward`）与 `toggle` 型（`profileRefresh`）本轮未动：前者是 AutoMirrored 的右箭头、
后者是 Refresh 循环语义，本地图标语义已对应，尺寸 14 与 `outlineVariant` 颜色也一致。

### 14.4 构建

强制重编（删 `entry/build/default/intermediates/{loader_out,loader,cache}`）后：

```
exit=0
> hvigor Finished :entry:default@CompileArkTS... after 1 min 43 s 170 ms
> hvigor BUILD SUCCESSFUL in 1 min 49 s 553 ms
```

`Select-String -Pattern 'Error Message:'` 零命中。

### 14.5 提交

```
3a5d98d feat(booksource): 登录表单 select 型尾部图标改用上游 UnfoldMore
 3 files changed, 7 insertions(+), 2 deletions(-)
 create mode 100644 entry/src/main/resources/base/media/app_unfold_more.svg
```

pathspec 提交（新建文件先 `git add --` 再 commit），未吞并工作区其他改动。

### 14.6 本轮没做 / 未验

1. **未上机**：`tmp/emulator.lock/owner` 本轮全程为 `session=lead-b8`（12:06:15 续期，epoch=1795320375），
   按项目 `AGENTS.md` 第 19 行未抢设备、未清他人锁。`UnfoldMore` 图形在 14vp 下的实际观感
   **没有截图证据**，只有编译证据与 SVG 路径核对。
2. **`app_unfold_more.svg` 是按 Material 官方路径自绘的**，不是从上游仓库复制的字节级副本——上游仓库里
   没有这份矢量数据（`UnfoldMore` 是字体字形）。
3. 第 10～13 轮遗留的待上机项仍然全部未验，清单见第 11.6 / 12.5 / 13.6 节。

---

## 十五、第 15 轮：列表页交互与形态对齐上游（2026-11-22，提交 cbab11a）

### 15.1 起因

用户上机后指出四处偏差（原话）：

> 书源列表页上游的书源卡片没有那么宽，本地距离屏幕两边一点距离都没有。添加书源按钮也不对，上游就是个圆角方形。然后上游是点一下就能选中书源，而不是长按，选中书源后，出现的浮窗也是应该位于底部居中的，而不是向一边偏。

四处全部有上游源码依据，逐条现取核对后才改。

### 15.2 上游依据（现取自 bba5c64）

| 偏差 | 上游文件:行号 | 上游写法 |
| --- | --- | --- |
| 卡片左右应留 16 | `ui/theme/AdaptivePadding.kt:61-73` + `ui/book/source/manage/BookSourceScreen.kt:584-591` | `adaptiveContentPadding` 的 M3 分支 `val horizontal = if (isMiuixEngine) 12.dp else 16.dp`，`PaddingValues(start = horizontal, end = horizontal)`；列表 `FastScrollLazyColumn(contentPadding = adaptiveContentPadding(...), verticalArrangement = spacedBy(8.dp))` |
| FAB 是 56dp 圆角方形纯图标 | `ui/widget/components/list/ListScaffold.kt:70-81` + `ui/widget/components/AppFloatingActionButton.kt:58-132` | `AppFloatingActionButton(icon = Icons.Default.Add, tooltipText = R.string.add「添加」)`，M3 分支走 `FloatingActionButton(onClick, containerColor = primaryContainer, contentColor = primary)`，外层 `TooltipBox(anchor = Above)` |
| 点一下即选中，不是长按 | `ui/widget/components/card/SelectionItemCard.kt:93-94`、`:98-108`；`BookSourceScreen.kt:688-689`；`base/BaseRuleViewModel.kt:156-158` | `GlassCard(onClick = onToggleSelection)`；`inSelectionMode = selectedIds.isNotEmpty()`；`toggleSelection(id) { _selectedIds.update { if (it.contains(id)) it - id else it + id } }` |
| 长按只用于拖拽排序 | `SelectionItemCard.kt:356-367` | `if (canReorder && !inSelectionMode) Modifier.longPressDraggableHandle(onDragStarted = { hapticFeedback... }, onDragStopped = { ... })` |
| 选择底栏底部居中 | `ui/widget/components/list/ListScaffold.kt:128-145` | `AnimatedVisibility(..., modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 16.dp + ScreenOffset).zIndex(1f))` |

另核：上游 `ListScaffold.kt:70-81` 的 FAB 用 `animateFloatingActionButton(visible = state.selectedIds.isEmpty())` —— **选择态下 FAB 隐藏**，本地由 `if (!this.selectionMode)` 承担，行为一致。

### 15.3 改动表

| # | 文件:行号 | 改了什么 | 上游依据 |
| --- | --- | --- | --- |
| 1 | `entry/src/main/ets/pages/ProfileSubPages.ets:42-43` | 新增 `import { AppFab } from '../components/booksource/AppFab';`（FAB 与编辑页/调试页共用同一组件） | `AppFloatingActionButton.kt` 三处复用 |
| 2 | `ProfileSubPages.ets:678` | `selectAllSources()` 末尾补 `this.selectionMode = next.size > 0;` | `BookSourceScreen.kt:688` inSelectionMode 由选中集推导 |
| 3 | `ProfileSubPages.ets:692` | `invertSelectionSources()` 同上 | 同上 |
| 4 | `ProfileSubPages.ets:1275` | 行内选择框 onClick 同上 | 同上 |
| 5 | `ProfileSubPages.ets:1224-1225` | `DomainHeaderView`（`:1214`）补 `.accessibilityGroup(true)` + `.accessibilityLevel('yes')` | `BookSourceScreen.kt:600-603` 的 `.semantics { heading() }`（平台能力差距，见 15.6） |
| 6 | `ProfileSubPages.ets:1351-1362` | `SourceRowView`（`:1250`）删除 `.gesture(LongPressGesture()...)`，改 `.onClick(...)` 切换选中 | `SelectionItemCard.kt:93-94` + `BaseRuleViewModel.kt:156-158` |
| 7 | `ProfileSubPages.ets:1796` | `Stack({ alignContent: Alignment.BottomEnd })` → `Alignment.Bottom`（ArkUI 的 `Bottom` 即水平居中+贴底） | `ListScaffold.kt:128-145` align(BottomCenter) |
| 8 | `ProfileSubPages.ets:1819` | List 加 `.padding({ left: 16, right: 16 })` | `AdaptivePadding.kt:61-73` M3 start/end=16 |
| 9 | `ProfileSubPages.ets:1830-1839` | FAB 由「Image app_add + Text('添加书源') 文字胶囊」改为 `AppFab({ icon: 'add', fabAccessibilityText: '添加', onFabClick })`，外包 `Row().width('100%').justifyContent(FlexAlign.End).padding({ right: 16 }).margin({ bottom: 16 + appBottomInset })` | `ListScaffold.kt:70-81` + `AppFloatingActionButton.kt:58-132` |

`git diff --stat`：`1 file changed, 42 insertions(+), 13 deletions(-)`。

### 15.4 构建（真实输出）

强制重编（先删 `entry/build/default/intermediates/{loader_out,loader,cache}`）：

```
exit=0
> hvigor Finished :entry:default@CompileArkTS... after 45 s 82 ms
> hvigor BUILD SUCCESSFUL in 51 s 384 ms
```

中途一次失败（真实，已修）：

```
Error Message: Property 'BottomCenter' does not exist on type 'typeof Alignment'.
At File: N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets:1795:39
> hvigor ERROR: BUILD FAILED in 1 min 25 s 800 ms
```

ArkUI 的 `Alignment` 枚举没有 `BottomCenter`，改 `Alignment.Bottom` 后通过。

### 15.5 上机验证（第 15 轮，2026-11-22 12:32 起）

锁：`tmp/emulator.lock/owner`（session=lead-booksource-ui-impl，since=2026-11-22 12:32:13），装包 HAP 28129874 字节后 `aa start`。截图存 `N:/HarmonyProjects/tmp/booksource-uicheck/`。

| 项 | 结果 | 证据 |
| --- | --- | --- |
| 列表页基础形态 | 通过 | `r10.jpeg`（标题「书源/全部」+ 搜索/分组/更多、行标题 Bold、副标题行首绿点 + 分组名） |
| 行菜单七项 | 通过 | `r11.json` bounds 置顶 [356,862]、置底 [356,1058]、登录 [356,1254]、搜索 [356,1450]、调试 [356,1646]、删除 [356,1842]、启用发现 [356,2038] |
| 登录表单三列排版 | 通过 | `r12.jpeg` 九个按钮三列（calculateFlexRows 生效） |
| 登录 sheet 溢出菜单 | 通过 | `r13.json` 查看登录头 [430,2104]、删除登录头 [430,2300]、日志 [430,2496] |
| 日志弹层 + DeleteSweep 图标 | 通过 | `r14.jpeg`（标题「日志」+ 垃圾桶带横线图标 + 条目「[12:32:42] 书架已显示 29 本书」） |
| 日志详情弹层 | 通过 | `r15.jpeg`（标题「Log」+ 内容 + 确定） |
| 更多菜单 14 项 + PillDivider | 通过 | `r16.json`，分隔线间隔 1215→1474 共 259px（其余项 196px） |
| 分组管理弹层 | 通过 | `r17.jpeg`（标题「分组管理」+ 分组项 + 尾部编辑/删除图标） |
| 分组选择态 | 通过 | `r18.jpeg`（标题「已选 1 个」+ Close + 全选 + 方形复选框 + 选中行 secondaryContainer） |
| 分组选择态返回键拦截 | 通过 | `r19.json`（Back 后弹层未关、退回非选择态）—— 第 10 轮 `onWillDismiss` 修复的证据 |
| 分组改名展开 | 通过 | `r20.jpeg`（展开输入框） |
| 调试页 chip 高亮跟随 | 通过 | `r23.jpeg` / `r25.jpeg`（点「详情」后高亮移到详情并带勾，DebugChip 独立 @Component 生效） |
| 调试页 checkKeyWord 初值 | 通过 | 同上截图，输入框初值「荒野求生，我不想回去了」 |
| 按域名分组头 | 通过 | `s3.jpeg` / `s4.json` 域名头 `[0,2706][1280,2819]  111.170.19.23:49998` |
| FAB 长按 tooltip | **未验成** | `r26.jpeg` 与 `r25` 视觉一致（sha256 不同 2c736434…）；tooltip 需长按 500ms 后仍保持按下，`uitest uiInput drag` 结束即松手，截不到 |
| 卡片左右 16 内边距 | **未验** | 本轮四处改动提交后未再上机（锁已按用户要求释放） |
| FAB 圆角方形纯图标 | **未验** | 同上 |
| 点一下即选中（不再长按） | **未验** | 同上 |
| 选择底栏底部居中 | **未验** | 同上 |

上机踩坑（真实）：

- `uitest uiInput keyEvent Back` 连按两次会退出应用回桌面。
- 「我的」页点「书源管理」必须点可点击父容器中心 `(640,1098)`（bounds `[56,1004][1224,1193]`，`clickable=true`）；点文字本身 `(319,1102)` / `(336,1065)` 经常无效。
- 重启应用 `aa start` 会回到上次停留的页面（调试页），需点返回箭头 `(78,140)` 回列表页。
- 长按必须 `uitest uiInput drag X Y X+2 Y+2 200`，`uitest uiInput longClick` 不生效。
- 截图 723×1600 是降采样，点击坐标必须换算到设备像素 1280×2832。

### 15.6 本轮没做 / 没验

1. **四处改动未上机**：卡片 16 内边距、FAB 圆角方形、点选、底栏居中 —— 代码已构建通过并提交（`cbab11a`），但提交后用户要求释放模拟器，未再装包验证。
2. **域名头 heading 无障碍语义是平台能力差距**：上游 `BookSourceScreen.kt:600-603` 用 `.semantics { heading() }`，读屏可把它当标题跳转。SDK `common.d.ts` 的 `AccessibilityRoleType`（:1961 起）枚举里**没有 HEADING**，`accessibilityRole` 表达不了；本地只能用 `.accessibilityGroup(true)` + `.accessibilityLevel('yes')` 让整块作为一个可读节点并强制可见，读屏不会当标题跳转。如实记为差距，不是等价实现。
3. **编辑页 FAB tooltip 仍是非原生**：`components/booksource/AppFab.ets` 用 `LongPressGesture(duration: 500)` + `bindPopup` 自建。SDK 的 `bindTips` 依赖鼠标悬浮，手机触屏不弹；上游 M3 `Tooltip.kt` 在触摸设备上是长按触发，严格等价无现成 API。
4. **行尾格式事故（已修，教训）**：用 `edit` 工具改 `ProfileSubPages.ets` 后整份文件变成 CRLF（7925 个），而 git 里是纯 LF。已用 `fix_eol.py` 还原为 CRLF=0 / LF=7925，UTF-8 无 BOM、U+FFFD=0。**改这个文件后必须还原行尾再提交。**


## 十六、第 16 轮：日志详情从半模态改居中 M3 对话框（2026-11-22，提交 571a97e）

### 16.1 起因

第十一节把「日志详情用 bindSheet 而非居中对话框」记成已知差距。本轮据上游源码核实后改成真对话框。

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/log/LogDetailSheet.kt`（44 行，全文已读）：

```kotlin
// :23-43
AppAlertDialog(
    show = show,
    onDismissRequest = onDismissRequest,
    title = "Log",
    content = {
        SelectionContainer {
            Column(Modifier.heightIn(max = 400.dp).verticalScroll(rememberScrollState())) {
                AppText(content, style = LegadoTheme.typography.bodySmall)
            }
        }
    },
    confirmText = stringResource(android.R.string.ok),
    onConfirm = onDismissRequest,
)
```

即：**居中 AlertDialog**，不是底部半模态；标题 `Log`、正文 bodySmall、最大高 400dp、可复制、单「确定」按钮。

上游 `ui/widget/components/alert/AppAlertDialog.kt:100-151` M3 分支：`AlertDialog(containerColor = surfaceContainer, titleContentColor = onSurface, textContentColor = onSurfaceVariant, text = { Column(verticalScroll) { SelectionContainer { Text(text) }; content?.invoke() } }, confirmButton = PrimaryButton, dismissButton = SecondaryButton)`。

### 16.2 改动表

| 文件 | 行号 | 改了什么 | 上游对应 |
| --- | --- | --- | --- |
| `entry/src/main/ets/pages/BookSourceEditPage.ets` | :144 | 新增 `@StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';` | —（本地令牌补齐） |
| 同上 | :192 | 新增 `private logDetailDialogId: number = -1;` | `LogDetailSheet.kt:23` 的 show 状态等价物 |
| 同上 | :194 | 新增 `private logDetailBuilder: (() => void) \| undefined = undefined;` | openCustomDialog 需要存成成员 |
| 同上 | :891 | `@Builder LogDetailBuilder()` 重写为 M3 Dialog 形态 | `AppAlertDialog.kt:100-151` |
| 同上 | :894 | 标题 `Text('Log').fontSize(HEADLINE_SMALL).fontColor(themeColorTextPrimary).maxLines(1).width('100%').textAlign(TextAlign.Start)` | `LogDetailSheet.kt:26` title = "Log"；`titleContentColor = onSurface` |
| 同上 | :902 | `Text(logDetail).fontSize(BODY_SMALL).fontColor(themeColorTextSecondary).copyOption(CopyOptions.LocalDevice)` 包在 `Scroll{}.constraintSize({ maxHeight: 400 }).margin({ top: 16 })` | `:29-33` SelectionContainer + heightIn(max=400) + bodySmall |
| 同上 | :908 | `Button('确定').type(ButtonType.Normal).height(40).fontSize(LABEL_LARGE).fontColor(themeColorOnPrimary).backgroundColor(themeColorAccent).borderRadius(20)` | `confirmText = ok` + `PrimaryButton` |
| 同上 | :920 | 容器 `.width(312).padding(24).backgroundColor(themeColorSurfaceTertiary).borderRadius(28)` | `containerColor = surfaceContainer` |
| 同上 | :927 | 新增 `private openLogDetailDialog(line: string): void`（`this.logDetail = line` → `this.logDetailBuilder = (): void => { this.LogDetailBuilder(); }` → `getPromptAction().openCustomDialog({ builder, autoCancel: true, alignment: DialogAlignment.Center, onWillDismiss })`） | `AppAlertDialog` 居中弹出 |
| 同上 | :943 | 新增 `private closeLogDetailDialog(): void`（`closeCustomDialog(this.logDetailDialogId)` + 复位） | `onConfirm = onDismissRequest` |
| 同上 | :864 | 日志条目点击 `this.logDetail = line` → `this.openLogDetailDialog(line)` | `:71-73` `LogItem(item) { showDetail = item.content }` |
| 同上 | :661 | 删掉原来承载日志详情的第二个 `Stack().width(1).height(1).bindSheet(...)` | —（不再用半模态） |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets` | :165 | 新增 `@StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';` | —（令牌补齐） |
| 同上 | :171 | 新增 `@StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';` | —（令牌补齐） |
| 同上 | :210 | 新增 `private logDetailDialogId: number = -1;` + `:211` `logDetailBuilder` | 同编辑页 |
| 同上 | :861 | `@Builder LogDetailSheet()` 重写为 M3 Dialog 形态（`:873` 标题 Log / `:887` 确定按钮 / `:874` HEADLINE_SMALL） | `LogDetailSheet.kt:23-43` |
| 同上 | :906 | 新增 `openLogDetailDialog(line)`；`:922` `closeLogDetailDialog()` | 同上 |
| 同上 | :857 | 日志条目点击改 `this.openLogDetailDialog(line)` | 同上 |
| 同上 | :1000-1001 | 删掉承载日志详情的第二个 bindSheet，留注释说明改由 openCustomDialog | — |

### 16.3 构建（真实输出）

强制重编（先删 `entry/build/default/intermediates/{loader_out,loader,cache}`）：

第一次失败，两处令牌缺失（其余 `arkts-no-standalone-this`、`UI component 'Column' cannot be used in this place`、`must have at least and at most one 'build' method` 都是编辑残留那行 `:927` 引起的级联错误）：

```
Error Message: Property 'themeColorOnPrimary' does not exist on type 'BookSourceEditPage'. Did you mean 'themeColorTextPrimary'? At File: .../pages/BookSourceEditPage.ets:911:27
Error Message: Property 'themeColorTextSecondary' does not exist on type 'SourceLoginSheet'. Did you mean 'themeColorTextTertiary'? At File: .../components/booksource/SourceLoginSheet.ets:878:48
Error Message: Property 'themeColorOnPrimary' does not exist on type 'SourceLoginSheet'. Did you mean 'themeColorTextPrimary'? At File: .../components/booksource/SourceLoginSheet.ets:889:27
> hvigor ERROR: BUILD FAILED in 1 min 29 s 594 ms
```

删残留行 + 补三个令牌后：

```
exit=0
> hvigor Finished :entry:default@CompileArkTS... after 1 min 18 s 11 ms
> hvigor BUILD SUCCESSFUL in 1 min 24 s 816 ms
```

### 16.4 提交

`571a97e` fix(booksource): 日志详情改用居中 M3 对话框，对齐上游 LogDetailSheet — 2 files changed, 141 insertions(+), 54 deletions(-)。

行尾：两文件提交前实测 `CRLF=0`（纯 LF），与仓库既有格式一致。

### 16.5 上机验证

**未上机。** 用户 m09080 明确要求「在不用的时候模拟器的时候不要一直占用着」，本会话已释放 `tmp/emulator.lock` 且此后未再占用设备，本轮改动未经设备验证。待验证项：

- 日志弹层点条目后是否弹出**居中**对话框（不是底部半模态）；
- 标题「Log」、正文可长按复制、最大高 400vp、「确定」按钮能关闭；
- 关闭后回到日志列表（不是回到登录表单）。

### 16.6 本轮没做 / 仍存在的差距

1. **未上机**（原因见 16.5）。
2. 正文颜色用 `themeColorTextSecondary`（onSurfaceVariant），上游 `AppAlertDialog` 的 `textContentColor = onSurfaceVariant` 一致；但 `SelectionContainer` 的「长按可选中整段」本地靠 `copyOption(CopyOptions.LocalDevice)` 近似，不是逐段选择容器。
3. 上游 `title = "Log"` 是硬编码英文，本地照抄未汉化（与上游一致，不算差距但需注明）。
4. 累计已知差距（延续）：`AppLog.put` 不接 throwable、日志时间只到秒、`resolveTitle` 的 JS 求值分支本地不做、登录头内容恒空（源脚本未调 `putLoginHeader`）、校验超时不能真中止请求、编辑页 FAB tooltip 非原生、域名头无 heading 无障碍语义（ArkUI 无此角色）、折叠动画未做（任务书明示非验收项）。

---

## 十七、第 17 轮（2026-11-22 14:01~14:42）：列表页四处形态 + 日志详情正文空白

### 17.1 起因

用户指出列表页四处与上游不一致（原话）：

> 书源列表页上游的书源卡片没有那么宽，本地距离屏幕两边一点距离都没有。添加书源按钮也不对，上游就是个圆角方形。然后上游是点一下就能选中书源，而不是长按，选中书源后，出现的浮窗也是应该位于底部居中的，而不是向一边偏。

上机过程中又发现第 16 轮刚改的日志详情对话框**正文整段空白**（只剩标题和按钮）。

### 17.2 上游依据（bba5c64 现取）

| 上游文件:行号 | 内容 |
| --- | --- |
| `ui/theme/AdaptivePadding.kt:61-73` | `adaptiveContentPadding`：M3 分支 `horizontal = 16.dp`，返回 `PaddingValues(start = horizontal, end = horizontal, ...)` |
| `ui/widget/components/list/ListScaffold.kt:70-81` | FAB = `AppFloatingActionButton(..., alignment = Alignment.BottomEnd)`，`visible = state.selectedIds.isEmpty()` |
| `ui/widget/components/AppFloatingActionButton.kt:114-119` | M3 分支直接 `FloatingActionButton(...)`，material3 默认 shape = `RoundedCornerShape(16.dp)` |
| `ui/widget/components/card/SelectionItemCard.kt:93-94` | `GlassCard(onClick = onToggleSelection, ...)` —— **单击即切换选中** |
| `base/BaseRuleViewModel.kt:156-158` | `fun toggleSelection(id) { _selectedIds.update { if (it.contains(id)) it - id else it + id } }` |
| `ui/book/source/manage/BookSourceScreen.kt:688` | `inSelectionMode = selectedIds.isNotEmpty()` —— 选择态由选中集是否为空推导 |
| `ui/widget/components/SelectionItemCard.kt:356-367` | 长按只用于 `longPressDraggableHandle` 拖拽排序，且 `if (canReorder && !inSelectionMode)` |
| `ui/widget/components/list/ListScaffold.kt:128-145` | 选择底栏 `Modifier.align(Alignment.BottomCenter).padding(bottom = 16.dp + ScreenOffset)` |
| `ui/widget/components/log/LogDetailSheet.kt:23-43` | `AppAlertDialog(title = "Log", content = { SelectionContainer { Column(heightIn(max = 400.dp).verticalScroll(...)) { AppText(content, bodySmall) } } }, confirmText = ok)` |

### 17.3 改动表

| 本地文件:行号 | 改动 | 对应上游 |
| --- | --- | --- |
| `entry/src/main/ets/pages/ProfileSubPages.ets:43` | 新增 `import { AppFab } from '../components/booksource/AppFab';` | — |
| `ProfileSubPages.ets:678` `:692` `:1275` `:1361` | 四处补 `this.selectionMode = next.size > 0;`（选择态由选中集推导） | `BookSourceScreen.kt:688` |
| `ProfileSubPages.ets:1224` | 域名分组头补 `.accessibilityGroup(true)` + `.accessibilityLevel('yes')` | `BookSourceScreen.kt:600-603`（部分等价，见 17.6） |
| `ProfileSubPages.ets:1351-1362` | 行体删 `.gesture(LongPressGesture()...)`，改 `.onClick(...)` 切换选中 | `SelectionItemCard.kt:93-94`、`BaseRuleViewModel.kt:156-158` |
| `ProfileSubPages.ets:1796` | `Stack({ alignContent: Alignment.BottomEnd })` → `Alignment.Bottom` | `ListScaffold.kt:128-145` |
| `ProfileSubPages.ets:1819` | List 加 `.padding({ left: 16, right: 16 })` | `AdaptivePadding.kt:61-73` |
| `ProfileSubPages.ets:1832` | FAB 由「图标+文字胶囊」改 `AppFab({ icon: 'add', fabAccessibilityText: '添加', onFabClick })` | `ListScaffold.kt:70-81` |
| `entry/src/main/ets/components/booksource/AppFab.ets:51` | `.borderRadius(28)` → `.borderRadius(16)`（圆形→圆角方形） | `AppFloatingActionButton.kt:114-119` |
| `entry/src/main/ets/pages/BookSourceEditPage.ets:899-905` | 日志详情正文去掉 `Scroll` 包裹，直接给 `Text` 加 `.constraintSize({ maxHeight: 400 })` | `LogDetailSheet.kt:29-37` |
| `entry/src/main/ets/components/booksource/SourceLoginSheet.ets:876-882` | 同上（登录页同款 builder） | 同上 |

### 17.4 日志详情正文空白的根因

第 16 轮把日志详情改成居中对话框后，`@Builder LogDetailBuilder()` 里是：

```ts
Scroll() {
  Text(this.logDetail)...
}
.width('100%')
.constraintSize({ maxHeight: 400 })
```

`constraintSize` 只给了**上限**没给确定高度；`Scroll` 在 `Column` 内没有内容撑高时高度塌成 0，正文被整段压没——上机看到「Log」标题下方一片空白，只有「确定」按钮。

修法：去掉 `Scroll`，把 `constraintSize({ maxHeight: 400 })` 直接挂在 `Text` 上。正文本身是短文本（单条日志），`maxHeight` 足够兜住。

### 17.5 验收 grep（真实输出）

```
=== AppFab ===
  borderRadius\(16\)    51  .borderRadius(16)
  LongPressGesture     8  // 手机触屏不弹，所以这里用 bindPopup + LongPressGesture 自建长按气泡。
  LongPressGesture    57  LongPressGesture({ repeat: false, duration: 500 })
=== EditPage ===
  LogDetailBuilder   891  @Builder LogDetailBuilder() {
  LogDetailBuilder   928  this.logDetailBuilder = (): void => { this.LogDetailBuilder(); };
  constraintSize\(\{ maxHeight: 400 \}\)   903  .constraintSize({ maxHeight: 400 })
  openLogDetailDialog   864  .onClick(() => { this.openLogDetailDialog(line); })
  openLogDetailDialog   926  private openLogDetailDialog(line: string): void {
  closeLogDetailDialog   914  .onClick(() => { this.closeLogDetailDialog(); })
  closeLogDetailDialog   942  private closeLogDetailDialog(): void {
=== LoginSheet ===
  LogDetailSheet   870  @Builder LogDetailSheet() {
  constraintSize\(\{ maxHeight: 400 \}\)   882  .constraintSize({ maxHeight: 400 })
  openLogDetailDialog   857  .onClick(() => { this.openLogDetailDialog(line); })
  openLogDetailDialog   905  private openLogDetailDialog(line: string): void {
=== ProfileSub ===
  Stack\(\{ alignContent: Alignment\.Bottom \}\)  1796  Stack({ alignContent: Alignment.Bottom }) {
  padding\(\{ left: 16, right: 16 \}\)  1819  .padding({ left: 16, right: 16 })
  AppFab\(\{  1832  AppFab({
```

（脚本：`N:/HarmonyProjects/tmp/booksource-uicheck/getlines17.py`。`ProfileSubPages.ets` 里 `padding({ left: 16, right: 16 })` 全文件共 7 处，其余 6 处属其它子页面，与本任务无关。）

### 17.6 构建（真实两行）

- 列表页四处 + FAB：`> hvigor Finished :entry:default@CompileArkTS... after 46 s 645 ms` / `> hvigor BUILD SUCCESSFUL in 53 s 273 ms`（`exit=0`）
- FAB 圆角 16：`> hvigor Finished :entry:default@CompileArkTS... after 9 s 956 ms` / `> hvigor BUILD SUCCESSFUL in 16 s 98 ms`（`exit=0`）
- 日志详情正文修复：`> hvigor Finished :entry:default@CompileArkTS... after 39 s 252 ms` / `> hvigor BUILD SUCCESSFUL in 45 s 357 ms`（`exit=0`）

### 17.7 上机验证（真实）

| 验证项 | 结果 | 证据 |
| --- | --- | --- |
| 卡片左右 16vp 内边距 | **通过** | `v15.json` 卡片 bounds `[56,354][1224,578]`，左右各 56px ≈ 16vp |
| FAB 圆角方形（不是文字胶囊、不是圆形） | **通过** | `v15.json` FAB `[1028,2482][1224,2678]`、图标 `[1084,2538][1168,2622]`；`tip.jpeg`（原图 1280×2832）目视圆角方形 |
| 单击即选中（不需要长按） | **通过** | `v16.jpeg` 顶栏「已选择 1/904」+ 左侧方形复选框 + 选中行 secondaryContainer |
| 选择底栏水平居中 | **通过** | `w9.json` 浮动工具栏 `[227,2454][1053,2678]`，左右各 227px；四按钮 全选 `[255,2482][423,2650]`、反选 `[437,2482][605,2650]`、删除 `[619,2482][843,2650]`、更多 `[857,2482][1025,2650]` |
| 域名分组头渲染 | **通过** | `w12.jpeg` 底部出现 `111.170.19.23:49998` 分组头（TITLE_SMALL + themeColorAccent + padding 16/8） |
| 日志详情正文显示 | **通过**（修复后） | `w3.jpeg` 正文「[14:14:48] 书架已显示 30 本书」+ 标题「Log」+ 蓝色圆角「确定」 |
| 登录表单 select 行 UnfoldMore 图标 | **通过** | `w27.jpeg`（sha256 `b58362c3…`）三个 select 行 `◎ SVG大小 text`、`◎ 模板 起点`、`◎ 评论主题 自动` 尾部均为上下双箭头 |
| 登录表单 toggle 行 `⟳` / button 行 `→` | **通过** | `w23.jpeg` button 行右侧 `→`、toggle 行左侧 `🔳` 右侧 `⟳` |
| FAB 长按 tooltip | **未验成** | 见 17.8 |

上机操作教训（对后续验证有用）：

1. **sheet 内的 Scroll 用 `uitest uiInput drag` 拖不动**（sheet 的拖拽手势会吃掉滑动，三次截图 sha256 完全相同），必须用 `uitest uiInput fling 640 2200 640 900 3000`。
2. `uitest uiInput longClick` 在该设备上不生效，长按要用 `uitest uiInput drag X Y X+2 Y+2 200`。
3. 截图是 723×1600 降采样，点击坐标必须换算到设备像素 1280×2832。
4. 屏幕会自己熄灭，截图报 `snapshot display ... failed!` 时用 `hdc shell "power-shell wakeup"` + `uitest uiInput keyEvent Home` + `aa start` 恢复。

### 17.8 本轮没做 / 仍存在的差距

1. **FAB 长按 tooltip 未验成**（代码已实现，`AppFab.ets:57` `LongPressGesture({ repeat: false, duration: 500 })`）。原因：`uitest` 的 drag 时长由「距离 ÷ velocity」决定，无法让手指在 FAB 上按住 500ms 不动（移动超过长按阈值即取消），三次尝试（`longClick` / `drag 1126 2580 1128 2582 1200` / `drag 1126 2580 1126 2580 200`）都抓不到气泡。属测试工具限制，不是代码缺陷，但也**不能算已验证**。
2. 域名分组头**没有真正的 heading 无障碍语义**：ArkUI `AccessibilityRoleType`（`common.d.ts:1961` 起）没有 HEADING 项，只能用 `.accessibilityGroup(true)` + `.accessibilityLevel('yes')` 让整块作为一个可读节点，读屏不会把它当标题跳转。上游是 `Modifier.semantics { heading() }`。
3. 日志详情正文用 `themeColorTextSecondary`（onSurfaceVariant），上游 `AppAlertDialog` 的 `textContentColor = onSurfaceVariant`——一致，非差距，此处仅记录核对过。
4. 累计已知差距（延续）：`AppLog.put` 不接 throwable、日志时间只到秒、limit 500（上游 100）——因涉及范围外 3 个页面未改；`resolveTitle` 的 JS 求值分支本地不做；登录头内容恒空（源脚本未调 `putLoginHeader`）；校验超时不能真中止请求；编辑页 FAB tooltip 非原生；`TopBarButton` 无 accessibilityText 参数；折叠动画未做（任务书明示非验收项）。

### 17.9 提交

- `cbab11a` fix(booksource): 列表页卡片内边距/点选即中/底栏居中/FAB 改 AppFab（1 file, +42 −13）
- `42b257f` fix(booksource): 修日志详情对话框正文空白（Scroll 在 Column 内高度塌成 0）（2 files, +16 −18）
- `4a5fdce` fix(booksource): FAB 圆角由 28 改 16 对齐 M3 FloatingActionButton（1 file, +3 −1）

## 十八、第 18 轮：折叠插值、图标、日志缓冲、无障碍文案、登录表单标题求值

### 18.1 起因

用户在本轮把改动范围彻底放开，原话（m09886 / m09900）：

> 不计代价，完整实现，允许改任何文件
>
> 不对，更改为允许修改legado-with-md3-harmonyos的任何文件

此后写范围 = 本地仓 `N:/HarmonyProjects/legado-with-md3-harmonyos` 全仓；上游 `N:/HarmonyProjects/legado-with-MD3`（基线 `bba5c64`）仍只读，只作比对。此前因「涉及范围外文件」而搁置的五项降级（折叠动画、playArrow 图标、AppLog 三处差距、顶栏动作无障碍文案、loginUi 标题求值）在本轮全部补掉。

同时用户就引擎改动立了一条纪律（m10648）：

> fork 负担：作者更新（wip3l 与轻页）会与我们的改动脱勾。现在只 2 个文件、3 处改动，还好追；一旦改动面铺开到 AnalyzeRule.ts / AnalyzeUrl.ts，每次作者发版都要重放补丁。建议每条改动带「对齐上游 文件:行号」注释，便于重放。

### 18.2 上游依据

| 改动 | 上游出处 | 原文要点 |
| --- | --- | --- |
| 折叠连续插值 | `app/src/main/java/...` 之外，M3 库 `androidx.compose.material3/AppBar.kt`（androidx-main，本地副本 `tmp/booksource-uicheck/AppBar.kt`） | `:2106-2110` `collapsedFraction = heightOffset / heightOffsetLimit`；`:2078-2079` `heightOffset` 恒 ≤ 0；`:2823` `colorTransitionFraction = collapsedFraction`；`:2835` `topTitleAlpha = TopTitleAlphaEasing.transform(colorTransitionFraction())`；`:2836` `bottomTitleAlpha = 1f - colorTransitionFraction()`；`:3609` `TopTitleAlphaEasing = CubicBezierEasing(.8f, 0f, .8f, .15f)`；`:3611-3612` `MediumTitleBottomPadding = 24.dp`；`:2927-2933` `heightOffsetLimit = -(size.height - collapsedHeight)`；`:618-669` `MediumFlexibleTopAppBar` 默认取 `MediumTitleBottomPadding` |
| playArrow 图标 | `ui/book/source/debug/BookSourceDebugScreen.kt:19` / `:93` | `import androidx.compose.material.icons.filled.PlayArrow`；`icon = if (state.status == BookSourceDebugStatus.Running) Icons.Default.Stop else Icons.Default.PlayArrow` |
| 日志缓冲 | `constant/AppLog.kt:15` / `:26` / `:30-32` / `:38`；`utils/LogUtils.kt:27-28`；`ui/widget/components/log/AppLogSheet.kt:93-104` / `:110-135` | `mLogs = arrayListOf<Triple<Long, String, Throwable?>>()`；`message ?: return`；`if (mLogs.size > 100) mLogs.removeLastOrNull()`；`mLogs.add(0, Triple(System.currentTimeMillis(), message, throwable))`；`TIME_PATTERN = "yy-MM-dd HH:mm:ss.SSS"`；throwable 非空时 `message = "$message\n${throwable.stackTraceToString()}"`；`LogItem` 时间走 labelMedium/outline、正文 bodyMedium/onSurface + maxLines 2 |
| 顶栏动作无障碍文案 | `ui/book/source/edit/BookSourceEditScreen.kt:104` / `:109`；`ui/book/source/debug/BookSourceDebugScreen.kt:79`；`res/values-zh-rCN/strings.xml` | `stringResource(R.string.debug_source)`、`R.string.more_menu`、硬编码 `"清空日志"`；中文 `debug_source = 调试源`、`more_menu = 更多菜单` |
| loginUi 标题求值 | `ui/login/SourceLoginViewModel.kt:238-244` / `:269-282`；`data/entities/BaseSource.kt:70-78` | `viewName.length in 3..19 && first == '\'' && last == '\''` 时去引号，否则 `evaluate(viewName).takeUnless { it.isNullOrEmpty() } ?: row.name`；`evaluate` = `evalJS("${getLoginJs()}\n$script") { put("result", loginInfo.toMutableMap()); put("book", book); put("chapter", chapter) }` |

### 18.3 折叠动画改为连续插值

此前本地是布尔两态（`collapsedHeader` + `animateTo(springMotion)`），滚动跨过阈值时标题整体跳变。M3 的真实行为是**随手指连续变化**：`heightOffset` 随滚动线性变化，展开行高度按 `1 - collapsedFraction` 收缩，两行标题的透明度分别是 `TopTitleAlphaEasing(fraction)` 与 `1 - fraction`，没有任何补间动画。

- 新建 `entry/src/main/ets/components/motion/CubicBezier.ets`（84 行）：`bezierAxis()` / `bezierAxisDerivative()` / `solveTForX()`（牛顿 8 次 + 二分 20 次兜底）/ `export function cubicBezierEasing(a, b, c, d): (fraction: number) => number`。为什么不用 ArkUI 的 `curves.cubicBezierCurve()`：它只能当动画曲线喂给 `animateTo`，拿不到「给定 fraction 求输出值」，而这里要的正是后者。
- `entry/src/main/ets/components/TopBar.ets`：
  · 新增 `export const TOP_BAR_MEDIUM_TITLE_BOTTOM_PADDING: number = 24`（对齐 `AppBar.kt:3611-3612`）与 `export const topTitleAlphaEasing = cubicBezierEasing(0.8, 0, 0.8, 0.15)`（对齐 `:3609`）。
  · 新增 `@Prop collapseFraction: number = -1`：**-1 表示调用方没给连续进度，退回原来的布尔两态**，这样其余 20 个用 `AppTopBar` 的页面行为完全不变。
  · 私有 `fraction()` 把 `collapseFraction` 夹到 0..1，为 -1 时取 `collapsed ? 1 : 0`；`currentExpandedBodyHeight() = expandedBodyHeight() * (1 - fraction())`；`topTitleAlpha() = topTitleAlphaEasing(fraction())`；`bottomTitleAlpha() = 1 - fraction()`。
  · `totalHeight()` 改成 `TOP_BAR_COLLAPSED_HEIGHT + currentExpandedBodyHeight()`（原来是二选一）。
  · `titleBottomPadding()` 改成 `Math.max(0, Math.min(24, body - titleHeight))`——上游 `AppBar.kt:3221-3247` 在展开行高度不够时会把标题底部间距往回收，这里用同一口径。
  · 收起行 `.opacity(!themeUseFlexibleTopAppBar ? 1 : this.topTitleAlpha())`；展开行条件从「`!collapsed`」改成「`currentExpandedBodyHeight() > 0`」，并补 `.height(...)` + `.clip(true)` + `.opacity(this.bottomTitleAlpha())`。
- `entry/src/main/ets/pages/BookSourceEditPage.ets`：
  · 新增 `@State private headerCollapseFraction: number = 0`。
  · `updateHeaderOffset(scroller)` 重写成按 `offset / collapsedHeaderLimit()` 算 fraction（变化小于 0.001 不写回，避免每帧刷新），布尔 `collapsedHeader` 改由 `offset > limit * 0.5` 派生；**去掉 `animateTo`**（上游没有补间）。
  · 新增 `private collapsedHeaderLimit(): number { return TOP_BAR_EXPANDED_HEIGHT - TOP_BAR_COLLAPSED_HEIGHT; }`。
  · `AppTopBar({...})` 增传 `collapseFraction: this.headerCollapseFraction`。

### 18.4 playArrow 换成 Material 的真实形状

核实结论：四个图标里 **stop / bugReport / clearAll 本来就已经对齐**，唯一真差距是 playArrow。

- `app_stop_square.svg` 的 pathData `M240,720L240,240L720,240L720,720L240,720Z` 与上游 `app/src/main/res/drawable/ic_stop_black_24dp.xml` **逐字节相同**；`app_bug_report.svg`、`app_clear_all.svg` 的 pathData 也与 `ic_bug_report.xml`、`ic_clear_all.xml` 完全一致。
- 本地 `reader_play.svg` 的 pathData 是 `M320,760L320,200L760,480L320,760ZM400,480L400,480L400,480ZM400,614L610,480L400,346L400,614Z`（带镂空的箭头），而上游用 `Icons.Default.PlayArrow`，官方 pathData 是 `M8 5v14l11-7z`（viewBox 24）。
- 新建 `entry/src/main/resources/base/media/app_play_arrow.svg`：把官方 path 等比换算到 960 视口，`M320,200L320,760L760,480Z`，实心三角。
- `entry/src/main/ets/components/AppGlyph.ets` 的 `playArrow` 分支从 `reader_play` 改成 `app_play_arrow`。

### 18.5 日志缓冲对齐 AppLog

`entry/src/main/ets/lib/AppLog.ets` 重写：

- 新增 `export class AppLogEntry { readonly timestamp: number; readonly message: string; readonly throwable: string; content(): string }`，`content()` 在 throwable 非空时拼成 `message\nthrowable`（对齐 `AppLogSheet.kt:93-104`）。
- `limit` 从 500 改成 **100**（`AppLog.kt:30-32`），超限 `pop()` 掉最旧的一条，新条目头插（`AppLog.kt:38`）。
- `put(message, throwable?: Error)`：空 message 直接 return（`AppLog.kt:26`），`stackText()` 优先取 `throwable.stack`。
- `formatTime(timestamp)` 输出 `yy-MM-dd HH:mm:ss.SSS`（`LogUtils.kt:27-28`），timestamp ≤ 0 返回空串。
- `getAll()` 返回 `entries.slice()`（原来返回内部数组引用）。

五个消费方从 `string[]` 改成 `AppLogEntry[]`，列表项按 `AppLogSheet.kt:110-135` 重排（时间行 LABEL_MEDIUM/tertiary，正文 BODY_MEDIUM/primary + maxLines 2 + margin top 4）：`BookSourceEditPage.ets`、`components/booksource/SourceLoginSheet.ets`、`BookshelfPage.ets`、`BookshelfManagePage.ets`、`BookInfoPage.ets`。同时删掉各页面的 `logTimePart()` / `logMessagePart()` 两个字符串切分辅助函数——时间现在是结构化字段，不需要再从文本里抠。

### 18.6 顶栏动作按钮补无障碍文案

- `components/TopBar.ets`：`TopBarButton` 新增 `@Prop accessibilityLabel: string = ''`，落到 build 的 `.accessibilityText(this.accessibilityLabel)`。默认空串，其余调用方行为不变。
- `pages/BookSourceEditPage.ets`：`bugReport` 传 `'调试源'`、`more` 传 `'更多菜单'`。
- `pages/BookSourceDebugPage.ets`：`clearAll` 传 `'清空日志'`。
- 核实过书源列表页顶栏（`ProfileSubPages.ets:1710-1767`）是手写 Stack 而非 `TopBarButton`，本来就有 `.accessibilityText`（取消选择/返回/搜索/分组/更多菜单），不需要动。

### 18.7 loginUi 的 viewName 真求值

- `entry/src/main/ets/bookSource/BookSourceLoginCoordinator.ets` 新增 `static async evaluateViewName(sourceUrl: string, script: string): Promise<string>`：取本地源 → `LegadoSourceMapper.fromLocal` → 拼 `loginJs`，`req.code = \`${loginJs}\nvar result=java.getLoginInfoMap();\n${script}\``，`req.stage = SourceRuntimeStage.LOGIN`、`req.baseUrl = BookSourceScriptRunner.selectedBaseUrl(engine)`，走 `BookSourceStageWebRuntime` 的 ArkWeb/V8 通道执行；失败 `AppLog.put(\`${sourceUrl} loginUi err:${errorMessage}\`)` 返回空串。
- 为什么补 `result` 而不是 `book`/`chapter`：引擎脚本作用域（`BookSourceStageWebRuntime.ts:1370-1379`）本来就把 `source`/`book`/`chapter`/`java`/`cache`/`cookie` 都设成全局，只有上游 `evaluate()` 注入的 `result`（= loginInfo 映射）本地缺，对应引擎暴露的 `java.getLoginInfoMap()`（`:1243`）。
- `components/booksource/SourceLoginSheet.ets`：`resolveTitle` 改 `async`，前两条分支不变（viewName 空 → name；3..19 且首尾单引号 → 去引号），其余 `await evaluateViewName(...)`，空结果回落 `item.name`；`prepare()` 同步改 `async` 并在循环里 `await`。
- 真实数据核对（904 源库 `tmp/booksource-uicheck/lg3.db`）：`loginUi` 非空的源 15 个，其中带 `viewName` 的只有「七猫四合一本地版」与「七猫四合一本地版（同人）」，值全是 `"' 段评开关'"` 这种首尾单引号形式，走的是**不求值**的分支。所以这条改动在当前数据上不会命中，但口径已与上游一致。

### 18.8 验收 grep（真实输出）

脚本 `N:/HarmonyProjects/tmp/booksource-uicheck/getlines18.py`，输出落在 `tmp/booksource-uicheck/lines18.txt`：

```
--- entry/src/main/ets/components/TopBar.ets
  TOP_BAR_MEDIUM_TITLE_BOTTOM_PADDING         33  export const TOP_BAR_MEDIUM_TITLE_BOTTOM_PADDING: number = 24;
  topTitleAlphaEasing                         38  export const topTitleAlphaEasing: (fraction: number) => number = cubicBezierEasing(0.8, 0, 0.8, 0.15);
  collapseFraction                           104  @Prop collapseFraction: number = -1;
  collapseFraction                           153  const raw = this.collapseFraction >= 0 ? this.collapseFraction : (this.collapsed ? 1 : 0);
  currentExpandedBodyHeight                  158  private currentExpandedBodyHeight(): number {
  currentExpandedBodyHeight                  164  return TOP_BAR_COLLAPSED_HEIGHT + this.currentExpandedBodyHeight();
  TOP_BAR_MEDIUM_TITLE_BOTTOM_PADDING        181  return Math.max(0, Math.min(TOP_BAR_MEDIUM_TITLE_BOTTOM_PADDING, body - titleHeight));
  topTitleAlphaEasing                        186  return topTitleAlphaEasing(this.fraction());
  bottomTitleAlpha                           190  private bottomTitleAlpha(): number {
  currentExpandedBodyHeight                  247  if (this.themeUseFlexibleTopAppBar && this.currentExpandedBodyHeight() > 0) {
  bottomTitleAlpha                           270  .opacity(this.bottomTitleAlpha())
  accessibilityLabel                         324  @Prop accessibilityLabel: string = '';
  accessibilityLabel                         385  .accessibilityText(this.accessibilityLabel)
--- entry/src/main/ets/pages/BookSourceEditPage.ets
  headerCollapseFraction                     201  @State private headerCollapseFraction: number = 0;
  accessibilityLabel                         560  icon: 'bugReport', showDivider: false, accessibilityLabel: '调试源',
  accessibilityLabel                         567  icon: 'more', showDivider: false, accessibilityLabel: '更多菜单',
  collapsedHeaderLimit                       603  const limit = this.collapsedHeaderLimit();
  headerCollapseFraction                     605  if (Math.abs(next - this.headerCollapseFraction) > 0.001) {
  collapsedHeaderLimit                       616  private collapsedHeaderLimit(): number {
  collapseFraction:                          627  collapseFraction: this.headerCollapseFraction,
--- entry/src/main/ets/components/motion/CubicBezier.ets
  function solveTForX                         35  function solveTForX(a: number, c: number, x: number): number {
  export function cubicBezierEasing           72  export function cubicBezierEasing(a: number, b: number, c: number, d: number): (fraction: number) => number {
--- entry/src/main/ets/components/AppGlyph.ets
  app_play_arrow                             209  // PlayArrow 的真实形状是不同的：app_play_arrow.svg 的 path 取自官方 pathData
  app_play_arrow                             211  Image($r('app.media.app_play_arrow')).width(this.glyphSize).height(this.glyphSize).fillColor(this.tint)
--- entry/src/main/ets/lib/AppLog.ets
  export class AppLogEntry                    15  export class AppLogEntry {
  limit                                       39  private static readonly limit: number = 100;
  limit                                       52  if (AppLog.entries.length > AppLog.limit) {
  formatTime                                  71  static formatTime(timestamp: number): string {
--- entry/src/main/ets/bookSource/BookSourceLoginCoordinator.ets
  evaluateViewName                           175  static async evaluateViewName(sourceUrl: string, script: string): Promise<string> {
--- entry/src/main/ets/components/booksource/SourceLoginSheet.ets
  async resolveTitle                         275  private async resolveTitle(item: BookSourceLoginItem): Promise<string> {
  async prepare                              288  private async prepare(): Promise<void> {
```

（`BookSourceDebugPage.ets` 的 `accessibilityLabel: '清空日志'` 与五处 `AppLogEntry[]` 消费方未在上表逐条列出，改动均在 18.5/18.6 节文字里点明。）

### 18.9 构建（真实输出）

| 批次 | CompileArkTS | 结果 |
| --- | --- | --- |
| 折叠插值（`5f88ed3`） | `after 1 min 26 s 719 ms` | `BUILD SUCCESSFUL in 1 min 35 s 630 ms`，`exit=0`（`build18.log`） |
| playArrow（`b200336`） | `after 1 min 33 s 79 ms` | `BUILD SUCCESSFUL in 1 min 43 s 586 ms`，`exit=0`（`build19.log`） |
| AppLog（`c34b2d6`） | `after 1 min 18 s 28 ms` | `BUILD SUCCESSFUL in 1 min 24 s 593 ms`，`exit=0`（`build20.log`） |
| 无障碍文案 + viewName（`288b617`） | `after 1 min 25 s 291 ms` | `BUILD SUCCESSFUL in 1 min 31 s 583 ms`，`exit=0`（`build21.log`） |

告警核对：`BookSourceEditPage.ets:353:61` 剪贴板权限、`:645:18` `'onScroll' has been deprecated`、`:954:45` Function may throw、`SourceLoginSheet.ets:911:45` Function may throw、`BookSourceDebugPage.ets:76:6` `accessibilityStateDescription` 需 SDK 23 —— 全是既有告警，本轮未新增 error。

换行符实测（脚本 `chk_eol18.py` / `chk_eol19.py`）：`TopBar.ets` CRLF=0 LF=422、`CubicBezier.ets` CRLF=0 LF=84、`BookSourceEditPage.ets` CRLF=0 LF=959、`BookSourceLoginCoordinator.ets` CRLF=0 LF=305、`SourceLoginSheet.ets` CRLF=0 LF=989、`BookSourceDebugPage.ets` CRLF=0 LF=600；**`AppGlyph.ets` CRLF=226 LF=0（该文件原本就是 CRLF，改动后保持 CRLF）**；全部 BOM=False、U+FFFD=0。

### 18.10 上机验证：本轮未做

第 18 轮的四批改动**全部只做了构建，没有上机**。原因：模拟器锁在第 17 轮收工时已按项目 AGENTS.md 第 19 行释放，本轮先做不需要设备的源码对齐，上机留到下一次 claim 锁时合并验证。

待上机项：①编辑页顶栏折叠过程是否连续（滚动时展开行高度与两行透明度同步变化）；②调试页 FAB 图标在停止态是实心方块、运行态是实心三角；③编辑页/登录页/书架三处日志面板的时间是否带毫秒；④「清空日志」的无障碍文案是否被读屏念出；⑤登录页标题在求值分支下的表现（当前数据不命中，需构造或用动态 loginUi 的源）。

### 18.11 本轮没做 / 仍存在的差距

1. `TopBar.ets` 的连续插值只对**书源编辑页**生效（其余 20 个页面没传 `collapseFraction`，仍走布尔两态）。这是刻意的：一次性改 20 个页面超出本轮范围，且会让所有页面的顶栏行为同时变化，回归面太大。
2. 折叠动画**没有上机验证**（见 18.10）。
3. `OtherSettingsPage.ets:48` 的「记录日志」开关（`recordLog`）**没有持久化、也没接到 AppLog**：上游对应 `OtherSettingsGateway.currentSettings.recordLog`，用于门控 `AppLog.putDebug`（`AppLog.kt:66-70`）。本地没有 `putDebug`，这个开关目前是纯装饰。本轮未动。
4. 沿用的其它差距见 19.6 的最新口径表。

### 18.12 提交

- `5f88ed3` feat(booksource): 顶栏折叠改为连续插值，对齐 M3 collapsedFraction（3 files, +175 −22）
- `b200336` fix(booksource): playArrow 换成 Material PlayArrow 的真实形状（2 files, +9 −3）
- `c34b2d6` feat(booksource): 日志缓冲对齐上游 AppLog：100 条上限、存 throwable、毫秒时间戳（6 files, +141 −88）
- `288b617` fix(booksource): 顶栏动作按钮补无障碍文案 + loginUi viewName 真求值（5 files, +64 −9）

## 十九、第 19 轮：登录头结论更正 + 校验超时真中止

### 19.1 「登录头内容恒空」这条已知差距作废

此前第 8、9、11、13、16、17 节都把「登录头内容恒空」记为已知差距，并归因为「上游存 CacheManager，本地无等价物」。**这个归因是错的**，本轮核实如下：

- 引擎本来就注入了登录头：`third_party/harmony-book-source-engine/sourceengine/src/main/ets/core/book/BookSourceStageWebRuntime.ts:1103` `sourceLoginHeader: request.source.loginHeader || ''`，脚本侧 `:1232` `getLoginHeader`、`:1234` `putLoginHeader`、`:1235` `removeLoginHeader`，执行完 `:1389` 把 `loginHeader: S.sourceLoginHeader || ''` 回传，`:1423` 落到 `step.loginHeader`，`:536` 再写回 `request.source.loginHeader`，`:677-688` 由 `persistence.updateBookSourceLoginRuntime(...)` 持久化。
- 本地持久化是有的：`entry/src/main/ets/bookSource/BookSourceRuntimePersistenceImpl.ets:35-58` 把 `variable` / `loginHeader` / `loginInfo` 三键写进 `sourceJson`，已在 `entryability/EntryAbility.ets:77` 安装。
- 读侧也通：`bookSource/LegadoSourceMapper.ets:60` `src.loginHeader = LegadoSourceMapper.str(raw, 'loginHeader')`，请求时由引擎 `core/rule/AnalyzeUrl.ts:262-264` 合并进请求头（`:282-285` 限定只对源自己的域名发）。
- UI 侧 `components/booksource/SourceLoginSheet.ets:236-250` 从 `sourceJson` 读 `loginHeader`，空时显示「暂无登录头」。

**真实数据（904 源库 `tmp/booksource-uicheck/lg3.db`，探针脚本 `probe_header2.py`，输出 `tmp/booksource-uicheck/header_probe.txt`）**：调 `putLoginHeader` 的源 8 个（玖玖书吧-V、少年梦阅读、📚书山聚合、爱发电网（优）、书耽小说、三五中文、长佩文学、文学爱度），有 `loginUrl` 的源 111 个，**库里已有非空 `loginHeader` 的源 = 0 个**。

结论：读写通道完整，恒空的原因是**这些源还没被真正登录过**（所有源的 `loginHeader` 都是空串），不是代码缺陷。上面列出的旧条目一律作废，不再计入差距。

### 19.2 校验超时现在能真中止请求

此前同样记为已知差距：「`TimeoutGate` 只能在 checkpoint 处抛错，无法中断已在飞的网络请求」。

- 上游依据：`app/src/main/java/io/legado/app/data/repository/BookSourceCheckRepository.kt:116` `withTimeout(settingsGateway.currentSettings.timeoutMillis) { checkSource(source, keyword) }`——协程超时即取消，在途 HTTP 会被直接打断；`:125-131` 超时后写组 `校验超时` 并把 `respondTime` 记成 `timeoutMillis + now - startedAt`。
- 引擎侧本来就有中止通道，只是文本路径没用上：`third_party/harmony-book-source-engine/sourceengine/src/main/ets/core/http/HttpClient.ts` 的二进制路径 `executeBinaryWithProtocol` 早有 `cancelCheck` 轮询（命中即 `client.destroy()`），而文本路径 `executeWithProtocol` 只在发请求前查一次。
- 改动一：`HttpClient.ts` 的 `executeWithProtocol` 补上与二进制路径一致的轮询（50ms 一次，命中即 `client.destroy()`），并在请求返回后与 `catch` 里各加一次「cancelled 或 cancelCheck 命中 → `cancelledResponse`」收口（避免被掐断的连接带着半个结果被当成成功），`finally` 里 `clearInterval`。注释按用户 m10648 的格式写明「对齐上游 BookSourceCheckRepository.kt:116」。
- 改动二：`entry/src/main/ets/bookSource/SourceHttp.ets` 新增**单源**取消钩子 `sourceChecks: Map<bookSourceUrl, () => boolean>` 与 `setSourceCancelCheck` / `clearSourceCancelCheck`，`newAnalyzer` 改用 `mergedCancelCheck(source)`（全局钩子与单源钩子取或）。为什么需要单源：校验是 4 路并发、每路各有自己的超时闸门，原来的全局 `cancelCheck` 只能表达「全体取消」，表达不了「这一路超时了」。
- 改动三：`entry/src/main/ets/bookSource/BookSourceCheckCoordinator.ets` 的 `checkOne` 里 `SourceHttp.setSourceCancelCheck(url, (): boolean => gate.timedOut)`，`finally` 里 `clearSourceCancelCheck(url)`。**必须撤销钩子**，否则下一次同源请求会带着已超时的闸门直接秒取消。`TimeoutGate` 的类注释同步改写。

### 19.3 fork 改动注释格式

按用户 m10648 的要求，本轮对 `third_party/` 的改动在注释里写明「对齐上游 文件:行号」（`HttpClient.ts:326` 那三行注释）。此前 `ef6e7c2` 的引擎改动已带「批3（r359）：对齐上游 WebBook.kt:303-330」这类锚点，但格式不统一；本轮起新改动一律用固定格式。

### 19.4 验收 grep（真实输出）

```
--- entry/src/main/ets/bookSource/SourceHttp.ets
  setSourceCancelCheck                        43  static setSourceCancelCheck(sourceUrl: string, check: () => boolean): void {
  clearSourceCancelCheck                      48  static clearSourceCancelCheck(sourceUrl: string): void {
  mergedCancelCheck                           53  private static mergedCancelCheck(source: BookSource): () => boolean {
  mergedCancelCheck                           65  au.setCancelCheck(SourceHttp.mergedCancelCheck(source));
--- entry/src/main/ets/bookSource/BookSourceCheckCoordinator.ets
  class TimeoutGate                          104  class TimeoutGate {
  setSourceCancelCheck                       256  SourceHttp.setSourceCancelCheck(url, (): boolean => gate.timedOut);
  clearSourceCancelCheck                     271  SourceHttp.clearSourceCancelCheck(url);
--- third_party/harmony-book-source-engine/sourceengine/src/main/ets/core/http/HttpClient.ts
  BookSourceCheckRepository.kt:116           326  // 本地补：对齐上游 BookSourceCheckRepository.kt:116 `withTimeout(...)` 的取消语义。
  cancelTimer = setInterval                  333  cancelTimer = setInterval((): void => {
  cancelTimer = setInterval                  581  cancelTimer = setInterval((): void => {   ← 二进制路径原有，非本次新增
  clearInterval\(cancelTimer\)               474  if (cancelTimer >= 0) clearInterval(cancelTimer);
  clearInterval\(cancelTimer\)               656  if (cancelTimer >= 0) clearInterval(cancelTimer);   ← 二进制路径原有
```

### 19.5 构建（真实输出）

- `> hvigor Finished :entry:default@CompileArkTS... after 52 s 408 ms`
- `> hvigor BUILD SUCCESSFUL in 58 s 891 ms`，`exit=0`（`build22.log`）

换行符实测（`chk_eol22.py`）：`SourceHttp.ets` CRLF=0 LF=96、`BookSourceCheckCoordinator.ets` CRLF=0 LF=399、`HttpClient.ts` CRLF=0 LF=825；全部 BOM=False、U+FFFD=0。

### 19.6 差距现状（最新口径，以此为准）

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 折叠动画 | **已做，未上机** | 连续插值对齐 `AppBar.kt:2106-2110`；仅书源编辑页接入 |
| playArrow 图标 | **已做，未上机** | 换成官方 pathData `M8 5v14l11-7z` 的 960 视口版本 |
| `AppLog` 三处差距 | **已解决** | 100 条上限、存 throwable、毫秒时间戳、列表排版全部对齐 |
| 顶栏动作无障碍文案 | **已解决** | `TopBarButton` 加 `accessibilityLabel`，三处按上游中文串填 |
| `resolveTitle` 的 JS 求值 | **已解决** | 走 StageWebRuntime，补 `result` 注入；当前数据不命中该分支 |
| 登录头内容恒空 | **作废（无差距）** | 见 19.1，读写通道完整，只是没人登录过 |
| 校验超时不能真中止请求 | **已解决** | 见 19.2，单源取消钩子 + 文本路径轮询 destroy |
| 域名分组头无 heading 语义 | **仍未解决** | ArkUI `AccessibilityRoleType` 没有 HEADING 项，只能 `accessibilityGroup(true)` + `accessibilityLevel('yes')`，读屏不会当标题跳转。平台能力缺失，非实现取舍 |
| 编辑页 FAB tooltip 非原生 | **仍未解决** | 用 `LongPressGesture` + `bindPopup` 近似；且 uitest 无法让手指在 FAB 上按住 500ms 不动，**上机未验成** |
| 「记录日志」开关未接线 | **仍未解决** | 见 18.11 第 3 条，`OtherSettingsPage.ets:48` 的 `recordLog` 无持久化、无消费方 |
| 本地校验失败分类写回分组 | **已解决（第 21 轮）** | 新增 `BookSourceCheckMarking`，按上游 `BookSourceCheckRepository.kt:125-133` 与 `BookSource.kt:186-244` 写回 `bookSourceGroup` / `bookSourceComment` / `respondTime`，每轮先 `removeInvalidGroups` + `removeErrorComment` 清旧标记。两轮上机已验：分组 `校验超时` → `网站失效`、`respondTime=300773`（= 300000 + 773ms，与上游失败分支公式吻合）。详见第二十一节。 |

### 19.7 提交

- `3af516c` fix(booksource): 校验超时能真中止在途请求（3 files, +59 −4）

## 二十、第 20 轮：第 18/19 轮成果上机验证 + 校验超时语义两个真 bug

### 20.1 起因

第 18、19 轮把折叠插值、playArrow、AppLog、无障碍文案、viewName 求值、校验超时真中止都改完了，但都只做到「构建通过」，没有上机。本轮按用户 m09900「允许修改 legado-with-md3-harmonyos 的任何文件」的口径继续，逐项上机；过程中在**校验超时**这条链路上发现两个真 bug（不是本轮引入的，是第 19 轮改完就带过来的语义错误），一并修掉。

### 20.2 上机工具链（本轮实测有效，供复现）

- 装包：`hdc install -r 'N:\HarmonyProjects\legado-with-md3-harmonyos\entry\build\default\outputs\default\entry-default-unsigned.hap'`，**必须是反斜杠 Windows 绝对路径**；`hdc file recv` 的本地路径同理（正斜杠会被拼成 `N:\...\N:/...` 报 no such file）。
- 起应用：`hdc shell "aa force-stop io.legado.harmony"` → install → `hdc shell "aa start -a EntryAbility -b io.legado.harmony"`。
- 截图：`hdc shell "snapshot_display -f /data/local/tmp/x.jpeg"` + `hdc file recv`，原图 1280×2832。
- 界面树：`uitest dumpLayout -p /data/local/tmp/x.json` + `hdc file recv`。**dumpLayout 的属性键里没有 `accessibilityText` 对应字段，`description` 恒空**，所以 `.accessibilityText()` 设的值上机不可见（见 20.6）。
- 点击/拖拽：`uitest uiInput click x y`、`uitest uiInput drag x1 y1 x2 y2 duration`、`uitest uiInput fling x1 y1 x2 y2 velocity`。
- **`uitest uiInput keyEvent Back` 在 sheet / 调试页上会一路退到桌面**，恢复靠 `aa start`；关 sheet 更稳的是点遮罩空白处。
- PowerShell 控制台打印中文/emoji 是乱码（gbk），所有采样脚本必须把结果写 UTF-8 文件再读。

### 20.3 第 18 轮五项成果：上机结果

| 项 | 结论 | 证据 |
| --- | --- | --- |
| 顶栏折叠连续插值 | **验成** | `collapse_series.txt`：顶栏高度随滚动距离 528 → 437 → 426 → 390 → 360（px）连续变化，不是 528/360 两态 |
| playArrow 图标 | **验成** | `fab4_play.png`（未运行态实心三角）、`fab5_stop.png`（运行态实心方块） |
| 日志毫秒时间戳 | **验成** | 编辑页更多 → 日志，条目显示 `26-11-22 17:48:20.129`，时间行 tertiary、正文 primary |
| 编辑页顶栏两图标 | **验成** | `f2_icons.png`：左 bugReport（虫子带触角横纹）、右 more（三点竖排） |
| 「清空日志」无障碍文案 | **只能代码核对，无法上机目视** | `uitest dumpLayout` 不含 accessibilityText 字段（见 20.2） |

折叠插值实测序列（脚本 `collapse_series.py`，输出 `tmp/booksource-uicheck/collapse_series.txt`）：

```
滚到顶          bar=[0,0][1280,528]  titles=[[154,203][462,293] 收起行, [56,371][449,486] 展开行]
拖 10px / 20px  bar=[0,0][1280,528]  （未过阈值，无变化）
拖 40px         bar=[0,0][1280,437]  titles=[[154,203][462,293], [56,360][449,395]]
拖 60px         bar=[0,0][1280,426]  titles=[[154,203][462,293], [56,360][449,384]]
拖 100px        bar=[0,0][1280,390]  titles=[[154,203][462,293]]（展开行已消失）
拖 200/400/800px bar=[0,0][1280,360]（收到最小 64vp + 状态栏）
```

注意：第 18 轮曾判断「编辑页内容区滚不动」，本轮证伪——`drag 640 2200 640 900 1000` 与 `drag 640 1800 640 1650 900` 都生效，那次大概率落在 Swiper 手势区。

### 20.4 列表页选择态与批量菜单：无回归

- 选择态截图 `g2_small.png`：顶栏左侧 `✕`、标题「已选择 1/904」、行选中底色 secondaryContainer、选择框 20×20 圆角 2 填色带勾、副标题行首红/绿点、行尾开关 + 编辑 + 更多。
- 底部浮动工具栏四按钮 bounds：全选 `[255,2482][423,2650]`、反选 `[437,2482][605,2650]`、删除 `[619,2482][843,2650]`、更多 `[857,2482][1025,2650]`——与第 17 轮 `w9.json` 完全一致，仍水平居中。
- 批量更多菜单十项：启用所选 / 禁用所选 / 启用发现 / 禁用发现 / 添加分组 / 移除分组 / 置顶所选 / 置底所选 / 选中所选区间 / 校验书源。

### 20.5 校验链路：上机验成（第 18 轮的怀疑作废）

第 18 轮曾怀疑「校验结果没挂到行上」，本轮证明是**点错坐标**：

- 校验「运行」弹层是从底部弹出的 sheet，内部对勾按钮真实 bounds 是 `[1067,2254][1186,2394]`，中心 **(1126,2324)**；此前点的 (1120,250) 落在列表页顶栏上，等于从未提交校验。
- 用正确坐标（脚本 `watch_check3.py`，输出 `watch_check3.txt`）：选中首行 → 批量更多 (941,2566) → 「校验书源」(755,2348) → 对勾 (1126,2324)，**约 2 秒后首行出现副标题「校验失败：HTTP 403」**（bounds `[161,479][699,528]`），并弹出「校验完成，成功 0，失败 1」，随后 16 秒内文案稳定常驻。
- 结论：`BookSourceCheckCoordinator` → `ProfileSubPages.ets:412` `checkMessages.get(source.bookSourceUrl)` → 行内 `Text(row.checkMessage)`（`:1305-1307`）整条链路正常。

校验「运行」弹层结构（`w1_icons.txt`）：齿轮 `[95,2254][214,2394]` 中心 (155,2324)、对勾 `[1067,2254][1186,2394]` 中心 (1126,2324)、关键字输入框 `[56,2516][1224,2635]` 值「我的」、底部「将校验 1 个书源」`[56,2695][1224,2748]`。

校验「设置」弹层结构（`p3_texts.txt`）：标题「校验设置」、标签「单个书源校验超时（秒）」`[56,1302][672,1368]` + 值文本 `[1192,1302][1224,1368]`、`Slider [56,1368][1224,1508]`、五行 Text + Checkbox（搜索/发现/详情/目录/正文，y 从 1622 起每行 196px）、底部「取消」`[0,2579][640,2720]` /「确认」`[640,2579][1280,2720]`。

**Slider 的操作方式（踩坑记录）**：`uitest uiInput click` 在 Slider 上点任意 x 都不改值；`drag 60 1438 63 1438 600` 这种「小距离拖」也不改值。**只有从远处往目标拖才生效**：`drag 600 1438 60 1438 1200` 把值拖到 0（`Slider value=0.000000`，值文本显示 `0`）。

### 20.6 两个真 bug：校验超时的语义

**bug 1：0 秒被当成「不限时」。** `BookSourceCheckCoordinator.ets` 的 `TimeoutGate` 原先写：

```ts
constructor(seconds: number) {
  if (seconds > 0) { this.timer = setTimeout(() => { this.timedOut = true; }, seconds * 1000); }
}
```

上游 `withTimeout(0)` 是**立即超时**，本地却解释成「不起定时器 = 不限时」，语义相反。改成：

```ts
this.timer = setTimeout(() => { this.timedOut = true; }, Math.max(0, seconds * 1000));
```

**bug 2：超时文案没被识别。** `checkOne` 的 catch 原先直接取 `error.message`。超时那一刻 `HttpClient` 掐断连接抛的是「书源请求已取消」，于是行上显示「校验失败：HTTP 0 书源请求已取消」——用户看不出是超时。上游 `BookSourceCheckRepository.kt:125` 是把 `TimeoutCancellationException` 单独识别出来打组「校验超时」的。改成：

```ts
const detail: string = gate.timedOut
  ? '校验超时'
  : (error instanceof Error ? error.message : String(error));
```

**上机验证（脚本 `timeout_zero.py`，输出 `timeout_zero.txt`）**：流程 = 启动 → 我的(1163,2669) → 书源管理(640,1098) → 选中首行(400,440) → 批量更多(941,2566) → 校验书源(755,2348) → 齿轮(155,2324) → 拖 Slider 到 0 → 确认(960,2650) → 对勾(1126,2324) → 每秒采样 8 次。

```
改前（build23）  [161,470][699,568] Text '校验失败：HTTP 0 书源请求已取消'
改后（build24）  [161,479][699,528] Text '校验失败：校验超时'
                  Toast/Text '校验完成，成功 0，失败 1'（8 秒内稳定常驻）
```

两次结果都证明**0 秒确实掐断了在途请求**：正常网络下这个源返回 HTTP 403（见 20.5），0 秒时连 403 都拿不到，说明请求在飞的过程中就被 `client.destroy()` 干掉了——第 19 轮的「校验超时能真中止」在真实设备上成立。

### 20.7 构建与编码（真实输出）

- `build24.log`：`> hvigor BUILD SUCCESSFUL in 16 s 813 ms`，`exit=0`，`49 tasks in total: 23 executed, 26 up-to-date`。
- `chk_eol22.py`：`BookSourceCheckCoordinator.ets` bytes=17611 CRLF=0 LF=404 BOM=False FFFD=0；`SourceHttp.ets` bytes=4323 CRLF=0 LF=96；`HttpClient.ts` bytes=39701 CRLF=0 LF=825。

### 20.8 本轮没做

1. 折叠插值只对书源编辑页生效，其余 20 个用 `AppTopBar` 的页面仍是布尔两态（刻意的，避免一次性改 20 个页面）。
2. 「清空日志」等无障碍文案**无法上机目视**：`uitest dumpLayout` 不导出 `accessibilityText`，只能靠代码 grep 核对。这是测试工具限制，不是实现缺失。
3. 上游校验失败分类写回 `bookSourceGroup`（`addGroup("搜索失效")` / `addErrorComment`）仍未做，理由见 `BookSourceCheckCoordinator.ets` 文件头注释（整表重写与并发编辑冲突）。

### 20.9 提交

- `f862a62` fix(booksource): 校验超时按上游语义处理（0 秒立即超时 + 单独识别为「校验超时」）（1 file, +9 −4）

---

## 二十一、第 21 轮：校验失效分类写回（分组 / 错误注释 / 响应时间）

### 21.1 起因

用户 m11628：「你要不把你觉得要改的地方都排一遍，如果要排的地方太多，那就去开几个子代理，不要一点一点做了，太慢了这样子」。

排查后确认这是书源校验链路上最大的一块缺口：第 17~20 轮把校验**执行**做真了（超时能真中止、结果文案能挂到行上），但校验**结论的落库**一直只写在内存里的 `checkMessages`，源本身的分组、错误注释、响应时间一概没动。上游 `BookSourceCheckRepository.kt` 是把这三样真写回 `BookSource` 再 `updateSources` 落库的，所以「校验完分组里出现『校验超时』『搜索失效』」这个用户可感知的行为本地完全没有。

第 20 轮 20.8 第 3 条已把这件事记为没做，本轮补上。

### 21.2 上游依据（逐项现取）

| 行为 | 上游位置 | 原文要点 |
| --- | --- | --- |
| 超时打组 | `data/repository/BookSourceCheckRepository.kt:125-131` | `is TimeoutCancellationException -> source.addGroup("校验超时")` |
| js 失效打组 | 同上 | `is ScriptException, is WrappedException -> source.addGroup("js失效")` |
| 网站失效打组 | 同上 | `!is NoStackTraceException -> source.addGroup("网站失效")` |
| 错误注释 | 同上 | `source.addErrorComment(error)` |
| 响应时间（失败） | `:131` | `source.respondTime = timeoutMillis + System.currentTimeMillis() - startedAt` |
| 响应时间（成功） | `:120-121` | `source.respondTime = System.currentTimeMillis() - startedAt` |
| 落库 | `:133` | `bookSourceRepository.updateSources(source)` |
| 每轮清旧标记 | `:185-186` | `source.removeInvalidGroups()` + `source.removeErrorComment()` |
| 搜索分支 | `:188-196` | 空规则 → `addGroup("搜索链接规则为空")`；空结果 → `addGroup("搜索失效")`；通过 → `removeGroup("搜索失效")` |
| 发现分支 | `:198-213` | 同形，标签换成「发现规则为空」「发现失效」 |
| 目录/正文分支 | `:216-244` | `ContentEmptyException -> addGroup("${type}正文失效")`、`TocEmptyException -> addGroup("${type}目录失效")`，通过则两个 `removeGroup` |
| 汇总抛出 | `:212-213` | `getInvalidGroupNames().takeIf { it.isNotBlank() }?.let { throw NoStackTraceException(it) }` |
| 关键字 | `data/entities/BookSource.kt:228-238` | `ruleSearch?.checkKeyWord` 非空且不含 `http` / `::` / `++` / `--` 才用它 |
| addGroup | `BookSource.kt:186-193` | 按 `AppPattern.splitGroupRegex` 拆成 HashSet 后并入，原为空直接取传入串 |
| removeGroup | `BookSource.kt:195-201` | 同上用 `removeAll` |
| removeInvalidGroups | `BookSource.kt:210-212` | `removeGroup(getInvalidGroupNames())` |
| getInvalidGroupNames | `BookSource.kt:240-244` | 含「失效」或等于「校验超时」的项 |
| removeErrorComment | `BookSource.kt:214-220` | 按 `"\n\n"` 拆段，丢掉 `startsWith("// Error: ")` 的段 |
| addErrorComment | `BookSource.kt:222-226` | `"// Error: ${e.localizedMessage}"` + 旧注释（非空时前置 `"\n\n"`） |
| 默认响应时间 | `BookSource.kt:79` | `var respondTime: Long = 180000L` |
| 分组分隔符 | `constant/AppPattern.kt:39` | `Regex("[,;，；]")`（ASCII 逗号分号 + U+FF0C + U+FF1B） |
| 拆串去空 | `utils/StringExtensions.kt:93-95` | split → trim → filterNot isBlank |

### 21.3 改动

**新增 `entry/src/main/ets/bookSource/BookSourceCheckMarking.ets`（212 行）**

一个纯数据类，把上游 `BookSource` 上那七个校验相关方法搬到本地。构造时解析 `sourceJson` 拿到 `raw`，分组优先取表列 `bookSourceGroup`（列表页筛选读表列），空则回落 `raw['bookSourceGroup']`。

- `addGroup` / `removeGroup` / `hasGroup` / `removeInvalidGroups` / `getInvalidGroupNames`
- `removeErrorComment` / `addErrorComment`
- `setRespondTime` / `getCheckKeyword`
- `applyTo(local: BookSource): BookSource` —— 把分组写回**表列**并把 `raw['bookSourceGroup']` 同步进 `sourceJson`。两处必须同步：列表页的分组筛选读表列，引擎执行规则时读 `sourceJson`。

模块级还导出 `DEFAULT_RESPOND_TIME = 180000` 与 `GROUP_SEPARATOR = new RegExp('[,;，；]')`。

**改 `entry/src/main/ets/bookSource/BookSourceCheckCoordinator.ets`**

- `check(sourceUrls, keyword, options, context?)` 新增可选 `Context` 形参；收尾先 `await flushMarkings()` 再 `notify()`——列表页收到通知会 rebuild 可见列表，此时库里必须已经是新分组，否则行副标题会慢一拍。
- `checkOne`：按上游 `:120-131` 记 `respondTime`，catch 里按 `when` 三分支打组，并且总是 `addErrorComment(detail)`。
- `checkSource`：开头 `removeInvalidGroups()` + `removeErrorComment()`；每个分支通过时 `removeGroup` 掉同名旧标签；末尾把仍在的失效标签汇总成 `BookSourceCheckSummaryError` 抛出（对应上游 `NoStackTraceException`，这个类型不打「网站失效」）。
- `checkBook`：目录空 / 正文空分别打 `搜索目录失效` / `搜索正文失效` / `发现目录失效` / `发现正文失效`，通过则两个都 `removeGroup`。
- 新增 `flushMarkings()`：攒到整批校验结束后一次性 `BookSourceRepository.save`，失败只记 `AppLog.put('校验标记写回失败:' + message)`，不回滚校验结果。

**改 `entry/src/main/ets/pages/ProfileSubPages.ets`**

`runCheck` 把 `getUIContext().getHostContext()` 传给 `check()`，并在 `await check(...)` 之后 `await this.reloadSources()`，让分组筛选与行副标题立刻反映新标记。

### 21.4 三条有意差异（不是遗漏，是本地做不到或不必做）

1. **并发 4 路**：上游 `Executors.newFixedThreadPool(threadCount)` 也用多线程，但具体条数来自设置；本地固定 `CHECK_CONCURRENCY = 4`。
2. **写回时机**：上游每个源 `checkOne` 结束就 `updateSources(source)` 落库一次；本地攒整批再一次 `save`。原因是本地 `BookSourceRepository.save` 是整表 DELETE + INSERT，904 条源逐条 save 会反复重写整表。
3. **「js失效」靠消息特征判定**：上游有 `ScriptException` / `WrappedException` 两个真实类型可 `is` 判断；本地引擎抛的全是普通 `Error`（`AnalyzeUrl.ts`、`RuleExecutionService.ts`、`NativeExpr.ts:39 NativeExprError`、`NativeSourceRunner.ts:270 NativeSourceError` 都继承 `Error`），没有等价类型。所以 `isScriptError()` 用正则匹配消息里的 `js` / `脚本` / `script` / `eval` / `语法` / `SyntaxError` / `TypeError` / `ReferenceError` / `is not a function` / `undefined is not`。这是近似实现，判定精度不如上游。

另外，上游靠 `TocEmptyException` / `ContentEmptyException` 判空目录与空正文；本地 `WebBookService.getChapterList` 空目录返回 `[]`、`getContent` 空正文返回 `''`，都不抛错，所以本地显式判空后自己打标签（对应 `BookChapterList.kt:123-125`、`BookContent.kt:204-206`）。

### 21.5 构建

```
build27.log:  exit=0
> hvigor BUILD SUCCESSFUL in 54 s 757 ms
41 tasks in total: 18 executed, 23 up-to-date
```

`chk_eol26.py` 实测：

```
bookSource\BookSourceCheckMarking.ets    bytes=8892   CRLF=0 LF=212  BOM=False FFFD=0
bookSource\BookSourceCheckCoordinator.ets bytes=25784  CRLF=0 LF=544  BOM=False FFFD=0
pages\ProfileSubPages.ets                 bytes=406318 CRLF=0 LF=7929 BOM=False FFFD=0
```

### 21.6 上机验证

**第一轮：超时拖到 0 秒，验「校验超时」写回**（脚本 `marking21.py`，输出 `marking21.txt`）

流程：`aa start` → 我的 (1163,2669) → 书源管理 (640,1098) → 选中首行 (400,440) → 批量更多 (941,2566) → 校验书源 (755,2348) → 齿轮 (155,2324) → 把 Slider 从右拖到最左 → 确定 (960,2650) → 对勾 (1126,2324)。

结果：首行副标题出现 `校验失败：校验超时`，8 次采样稳定常驻。

库回读（脚本 `marking_db.py`，拉 `legado.db` + `-wal`）：

```
总源数 = 904
源='小说网\n🍅番茄小说源'  分组='校验超时'  respondTime=720  comment='// Error: 校验超时'
分组含「校验超时」的源数 = 1
```

**第二轮：超时调回 300 秒，验「旧标记会被清掉」**（脚本 `marking21b.py`，输出 `marking21b.txt`）

同一行源再校验一次，行上变 `校验失败：HTTP 403`。库回读：

```
源='小说网\n🍅番茄小说源'  分组='网站失效'  respondTime=300773  comment='// Error: HTTP 403'
分组含「校验超时」的源数 = 0
```

三件事同时成立：

1. 上一轮的 `校验超时` 分组被清掉（1 → 0），说明 `removeInvalidGroups()` 生效。
2. 上一轮的 `// Error: 校验超时` 被清掉、换成 `// Error: HTTP 403`，说明 `removeErrorComment()` + `addErrorComment()` 生效。
3. `respondTime = 300773`，而本轮超时设为 300 秒（300000 ms），差值 773 ms 是实际耗时。这与上游失败分支公式 `timeoutMillis + now - startedAt` 完全吻合；若本地错写成「只记实际耗时」会是 773 左右，实测是 300773，公式对得上。

### 21.7 踩坑

**`arkts-no-delete`**：`applyTo` 里原本想「分组为空就删掉这个键」，写 `delete this.raw['bookSourceGroup']`，构建直接报错：

```
ERROR: 10605059 ArkTS Compiler Error
Error Message: "delete" operator is not supported (arkts-no-delete)
At File: .../entry/src/main/ets/bookSource/BookSourceCheckMarking.ets:191:9
```

改成无条件赋值（空串也写）后通过。ArkTS 不支持 `delete` 运算符，删键只能赋空值或重建对象。

**PowerShell 控制台是 gbk**：上机脚本里 `print()` 带中文/emoji 会抛 `UnicodeEncodeError: 'gbk' codec can't encode character '\U0001f345'`（番茄 emoji）。脚本内 `log()` 统一改成 `print(text.encode('ascii', errors='replace').decode('ascii'))`，完整 UTF-8 内容另写文件再读。

**清理死代码时的缩进**：删掉 `failures.push(...)` 行后，`} else {` 缩进错位。用脚本 `fix_indent21.py` 修正，输出 `fixed search-else = 1, discovery-else = 1`。

### 21.8 没做

1. **`putDebug` 归类未改**：上游 36 处 `AppLog.putDebug` 中与书源相关的只有 `JsExtensions.kt:1133`、`SourceVerificationHelp.kt:35/83`。本地书源链路（`BookSourceLoginCoordinator`、`WebBookService`、`BookSourceRuntime`）目前用的都是 `AppLog.put`，语义上属「错误日志」而非「调试日志」，按上游口径应保持 `put`，本轮不动。
2. **域名分组头 heading 语义**：平台缺失，见 19.6 表。
3. **编辑页 FAB 长按 tooltip**：uitest 无法触发，见 20.8。

### 21.9 提交

- `98a2496` feat(booksource): 校验失效分类写回分组/错误注释/响应时间（3 files, +374 −18，含新增 `BookSourceCheckMarking.ets`）
- `5fe9b27` refactor(booksource): 清掉校验协调器里只写不读的 failures 数组（1 file, +4 −15）
