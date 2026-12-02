# 调试页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3/app/src/main/java/io/legado/app/`（原表基准目录；表内 `BookSourceDebugScreen.kt:73` 等简写均相对此目录））
> 本地 = legado-with-md3-harmonyos（`entry/src/main/ets/`（原表基准目录；表内 `pages/BookSourceDebugPage.ets:405` 等简写均相对此目录））
> 基线：原表未记录 commit；行号为原表快照值，用前 `grep -n` 现取
> 数据来源：由原 `property-diff-debug.md`（原 4 列逐属性表）汇总，不新增取证

## 〇、读法

这张表比的是**用户能看见、能感觉到**的东西，不比代码结构。一行一个属性，一行只改一处；行号是开工时值，改代码前必须 `grep -n` 现取。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三条纪律：

1. **「未移植」不等于「平台做不到」。** 上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**：开工前 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文**：只写「已实现」不算；本地「没有」要写检索命令与命中数。

---

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `legado-with-MD3/app/src/main/java/io/legado/app/`（原表基准目录） | `entry/src/main/ets/`（原表基准目录） |
| 基线 | 原表未记录 | 原表未记录 |
| 汇总范围 | 前端 8 区域（原表 A–H） | 前端 57 行 + 后端 0 行 = 57 行 |

---

## 二、前端对照

### A、顶栏（Scaffold topBar）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 返回键处理 | `BookSourceDebugScreen.kt:53` `BackHandler(onBack)` | `pages/BookSourceDebugPage.ets:386-388` `TopBarBackButton({onSelect: onBack})` | — | ✓ 机制不同但等效 |
| A-2 | 滚动折叠联动 | `:54,70,82` `defaultScrollBehavior()` + `nestedScroll(...)` + `GlassMediumFlexibleTopAppBar(..., scrollBehavior)` | `:403-409` `AppTopBar` 未传 `collapseFraction`；`:521` `onScrollFrameBegin` 只做自动跟随 | 偏差 | ⚠ **差距1**：缺折叠联动（编辑页已在 `BookSourceEditPage.ets:627` 做并验成） |
| A-3 | 标题 | `:73` `title = "调试"` | `:405` `title: '调试'` | — | ✓ |
| A-4 | 导航图标 | `:74` `TopBarNavigationButton(onBack)` | `:386-388` | — | ✓ |
| A-5 | 清空动作图标 | `:76-80` `Icons.Default.ClearAll` | `:393` `icon: 'clearAll'` | — | ✓ 已对齐 |
| A-6 | 清空动作无障碍文案 | `:79` `contentDescription = "清空日志"` | `:393` `accessibilityLabel: '清空日志'` → `TopBar.ets` `.accessibilityText` | — | ✓ |

---

### B、FAB（右下）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 点击行为 | `:87-92` Running→Stop，否则 Start | `:534-537` 同 | — | ✓ |
| B-2 | 图标二态 | `:93` Running→`Icons.Default.Stop` 否则 `Icons.Default.PlayArrow` | `:532` `'stop'`/`'playArrow'` | — | ✓ playArrow 已修（提交 b200336） |
| B-3 | tooltip 文案 | `:94` `"停止"`/`"开始调试"` | `:397-399` + `:533` `fabAccessibilityText` | — | ✓ 代码对齐（上机受 uitest 工具限制未验成，非平台缺 API，见下「工具限制」节） |
| B-4 | 容器色/内容色 | `AppFloatingActionButton.kt:65-66` primaryContainer/onPrimaryContainer | `components/booksource/AppFab.ets` 圆角16 | — | ✓ 形状已对齐（提交 4a5fdce） |
| B-5 | 位置 | Scaffold FAB 默认 | `:539` `.margin({bottom:24,right:16})` | — | ✓ 近似 |

---

### C、日志列表容器（LazyColumn / List）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 列表状态 | `:55,99` `rememberLazyListState()` | `:123,412` `Scroller` | — | ✓ |
| C-2 | contentPadding 左右 | `:102-103` start16/end16 | `:518` `padding left16 right16` | — | ✓ |
| C-3 | contentPadding 顶 | `:104` `padding.calculateTopPadding()+12` | `:518` `top:12`（顶栏占位另计） | — | ✓ 近似 |
| C-4 | contentPadding 底 | `:105` `padding.calculateBottomPadding()+96` | `:519` `contentEndOffset(96)` | — | ✓ |
| C-5 | 条目间距 | `:107` `spacedBy(10.dp)` | `:412` `List({space:10})` | — | ✓ |
| C-6 | 自动滚到底 | `:64-68` Running 且新条目→`animateScrollToItem(lastIndex)` | `:125-137` `scrollToIndex(..., smooth=true)` | — | ✓ 对齐 |
| C-7 | 条目进入/退出动画 | `:136` `Modifier.animateItem()` | `:511-513` `ForEach` 无动画 | 偏差 | ⚠ **新发现A**：缺 `animateItem()` 等价动画 |
| C-8 | 滚动条 | LazyColumn 默认隐藏 | `:516` `scrollBar(BarState.Off)` | — | ✓ |

---

### D、controls 卡片

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 卡片壳 | `:159` `GlassCard` | `:470-472` surfaceTertiary + 圆角16 | — | ✓ 等价 |
| D-2 | Column padding / 间距 | `:161-162` padding12, spacedBy8 | `:416,470` `space:8` + `padding(12)` | — | ✓ |
| D-3 | 源名 | `:169-173` `labelMediumEmphasized` 居中，`AppText` 未给 color→继承 onSurface | `:419-423` `LABEL_MEDIUM`+Medium，`themeColorTextPrimary`(=onSurface) | — | ✓ |
| D-4 | 目标 chip 行 | `:174-182` 5 个 target ToggleChip | `:428-435` `DEBUG_TARGETS` | — | ✓ 数量/文案一致（配色见 E） |
| D-5 | 输入框 | `:183-190` `AppTextField(label=target.hint, maxLines=4, enabled=status!=Loading)` | `:443-449` `TextInput` 同 | — | ✓ |
| D-6 | 示例 chip 行 | `:191-201` `visibleExamples.take(8)` | `:257-263,452-466` 同 | — | ✓ |
| D-7 | 示例初值灌入 | 上游 ViewModel `:72` 首个示例值灌 query | `:182` `this.query = examples[0].value` | — | ✓（修过，否则 FAB 只弹空） |

---

### E、chip 本体（ToggleChip）— 逐属性挖出最多

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 引擎分支 | `ToggleChip.kt:41` 判 `isMiuixEngine`：**默认 material**（`ThemeExportData.kt:10`/`AppShellSettings.kt:6`/`AppTheme.kt:51`/`FeatureSettingsRepositories.kt:287` 四处均 `"material"`）→走 `:101-118` M3 `FilterChip` 分支 | `pages/BookSourceDebugPage.ets:43-80` 自绘 DebugChip；注释（`:56`/`:64`/`:72`）引 `ToggleChip.kt:75-88`、`45-58`，**全是 miuix 分支行号**；本地仓无 miuix 引擎切换实现（只有 materialVersion，见 `CustomThemeColors.ets:17` 注释「只落盘不产生渲染差异」），等价 material | 偏差 | ⚠ **新发现D 定性**：本地整套 chip 照 miuix 分支做，上游默认 material，基准错分支 |
| E-2 | 未选容器色 | M3 `Chip.kt:2340` `containerColor = Color.Transparent`（透明无底） | `:69` `themeColorSurfaceTertiary`(surfaceContainer，有底色) | 偏差 | ⚠ 新发现D：上游透明，本地有底色 |
| E-3 | 选中容器色 | M3 `Chip.kt:2354-2355` `selectedContainerColor = FilterChipTokens.FlatSelectedContainerColor`，其定义 `FilterChipTokens.kt:73-74` = `SecondaryContainer`；miuix 分支也是 `secondaryContainer`(`ToggleChip.kt:64`) | `:69` `themeColorPrimaryContainer` | 偏差 | ⚠ 新发现D：**上游两个分支都是 secondaryContainer，都不是 primaryContainer**（复查已拿到 token 源确证），本地色位错 |
| E-4 | 未选字色 | M3 `FilterChipTokens.kt:136` UnselectedLabelTextColor = onSurfaceVariant | `:65` `themeColorTextPrimary`(onSurface) | 偏差 | ⚠ 新发现D：上游 onSurfaceVariant，本地 onSurface |
| E-5 | 选中字色 | M3 `FilterChipTokens.kt:121` SelectedLabelTextColor = onSecondaryContainer | `:65` `themeColorOnPrimaryContainer` | 偏差 | ⚠ 新发现D：上游 onSecondaryContainer，本地 onPrimaryContainer（色位随容器错） |
| E-6 | 选中勾 | `ToggleChip.kt:111-114` `Icons.Default.Check` size=`FilterChipDefaults.IconSize` | `:58` `profileCheck` 16 | — | ✓ 近似 |
| E-7 | 字重/字号 | M3 `Text(label)` 本身无 style，但 FilterChip 在 `Chip.kt:3442` `LocalTextStyle provides labelTextStyle`，而 `:657` `labelTextStyle = FilterChipTokens.LabelTextFont.value` = `TypographyKeyTokens.LabelLarge`（`FilterChipTokens.kt:109-110`）→ **字号 14sp**（LabelLarge）。字重：上游 labelLarge = `miuixStyles.footnote1.copy(14sp)`（`Typography.kt:36`），且 `:117` `labelLargeEmphasized = labelLarge.copy(fontWeight = FontWeight.Medium)` 反证基础 labelLarge **不是** Medium（否则 copy 多余），故上游 chip label 为非 Medium（footnote1 基础字重，疑似 Normal） | `:62-63` `LABEL_MEDIUM`(13sp)+Medium(500)（照 miuix `labelMediumEmphasized`） | 偏差 | ⚠* 新发现D 派生：**字号 13vs14 差 1sp（确定）**；字重本地 Medium(500) 多余（上游非 Medium，有 `Typography.kt:117/119` 反证，footnote1 精确字重在外部 miuix 库未取到但可定「非 Medium」） |
| E-8 | 状态语义 | `ToggleChip.kt:47-59` `toggleableState` + `stateDescription` "已选择"/"未选择" | `:75-76` `accessibilityChecked` + `accessibilityStateDescription` | — | ✓ 对齐 |
| E-9 | 渐变边缘 | `:211-214` `DebugChipRow` `fadingEdge(16.dp)` + `spacedBy(8)` | `:438/:465/:489` `.fadingEdge(true, {vp(16)})`（三行都有） | — | ✓ 对齐 |

> 注 D（已定性，原「需确认」措辞已作废）：本地中文注释（`:64`）写「对齐上游选中 primaryContainer、未选 surface 底」——这与**默认 material 分支**不符（M3 未选透明、选中 FlatSelectedContainerColor=secondaryContainer 系；miuix 分支才是 secondaryContainer/surfaceContainer，见 `ToggleChip.kt:63-67`）。复查确认上游 `composeEngine` 四处默认均 `"material"`、`ThemeResolver.kt:98-99` 仅值="miuix" 才走 miuix 分支，本地仓无 miuix 引擎实现（`CustomThemeColors.ets:17` materialVersion 只落盘不渲染）→ 等价 material，故 E 区差距已定性成立。

---

### F、日志条目卡片（DebugEntryCard）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 容器色 by kind | `:225-233`（surfaceContainerHigh/primaryContainer/errorContainer/tertiaryContainer） | `:319-324` `entryContainer()` | — | ✓ |
| F-2 | 强调色 by kind | `:234-242`（Message→onSurfaceVariant 等） | `:327-332` `entryAccent()` | — | ✓ |
| F-3 | padding / 间距 | `:250-251` horizontal12 vertical10, spacedBy4 | `:348,373` 同 | — | ✓ |
| F-4 | kind 标题字重 | `:259` `style = labelMedium`（不带 emphasized；`Typography.kt:37` labelMedium=footnote1、:119 emphasized 才 copy Medium） | `:351-354` `LABEL_MEDIUM` + `FontWeight.Medium`；本地 `:350` 注释误称上游是「labelMediumEmphasized」 | 偏差 | ⚠* **新发现B**：本地多加粗（复查确认上游用不带 emphasized 的 labelMedium；本地注释本身标错，需改注释） |
| F-5 | kind 标题色 | `:260` `color = accentColor` | `:354` `entryAccent()` | — | ✓ |
| F-6 | 耗时文字 | `:262-266` `labelSmall` + `onSurfaceVariant` | `:356-358` `LABEL_SMALL` + `themeColorTextTertiary`(=outline #6A6D77) | 偏差 | ⚠ **差距2**：应用 `themeColorTextSecondary`(=onSurfaceVariant) |
| F-7 | 消息正文 | `:268-273` `bodySmall`, maxLines4, Ellipsis, 继承 contentColor=accent | `:362-365` 同 | — | ✓ |
| F-8 | 时间戳 | `:274-278` `labelSmall` + `onSurfaceVariant` | `:367-369` `themeColorTextSecondary`(=onSurfaceVariant) | — | ✓ |
| F-9 | 时间格式 | `LogUtils.kt:27-28` `"yy-MM-dd HH:mm:ss.SSS"` | `:338-345` `formatLogTime()` 手写同格式 | — | ✓ |

---

### G、空态（EmptyMessage）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 七张脸随机+点击换 | `EmptyMessage.kt:40-47,63-72`（原表仅行号） | `:32-35,497-500` | — | ✓ |
| G-2 | 脸字号 | `:44` `32.sp` | `:498` `fontSize(32)` | — | ✓ |
| G-3 | 文案 | `:76` `labelMediumEmphasized`, maxLines2, widthIn240 | `:501-505` 同 | — | ✓ |
| G-4 | 文案色 | `AnimatedTextLine` `color=Color.Unspecified`→继承 contentColor（≈onSurface） | `:503` `themeColorTextTertiary`(outline) | 偏差 | ⚠* **新发现C/差距4**：偏浅 |
| G-5 | 外层 padding | `:52` `padding(16.dp)` | `:495-496` `Column(space:8)` 无 padding16 | 偏差 | ⚠* **新发现C**：少 16dp |
| G-6 | 高度 | `:129` `.height(240.dp)` | `:507` `.height(240)` | — | ✓ |

---

### H、详情弹层（MarkdownSheet / bindSheet）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 显示条件 | `:143-148` `show = selectedEntry != null` | `:550` `bindSheet($$detailSheetVisible, ...)` | — | ✓ |
| H-2 | 标题 | `:145` `kind.title` → `AppModalBottomSheet.kt:198` `titleMediumEmphasized`（16sp/700） | `:570-575` `detailTitle()`，`:571-572` `TITLE_MEDIUM`(16sp)+`FontWeight.Medium`(500) | 偏差 | ⚠* 字重 500 vs 上游 Emphasized 700；与 E 区 chip 字重问题同源 |
| H-3 | 正文 | `:146` `entry.message` | `:583` `detailContent()` | — | ✓ |
| H-4 | 正文可长按复制 | `:579` 注释对应 `SelectionContainer` | `MarkdownIntro` | — | ✓ 近似 |
| H-5 | 高度上限 | `AppModalBottomSheet.kt:135-137` maxHeight=容器*0.8f + `:165` `heightIn(max=maxHeight)`（MarkdownSheet 走它） | `:595` `maxHeight:'80%'` | — | ✓ |
| H-6 | 关闭按钮 | `MarkdownSheet` 无 endAction（`AboutSheets.kt:38` 默认 null），无 × | `:556` `showClose:false` | — | ✓ |
| H-7 | 外部点击 | `BookSourceDebugScreen.kt:142-148` → `MarkdownSheet`(`AboutSheets.kt:40`) → `AppModalBottomSheet` material 分支 `AppModalBottomSheet.kt:145` `ModalBottomSheet(onDismissRequest)` **模态**，点 scrim 触发 onDismiss → 清 selectedEntryId | `:557` `enableOutsideInteractive:true`（SDK `common.d.ts:11875-11884` 定义「是否允许外部交互，默认 false」=true 点外部不关闭），`onDisappear` 不触发、`selectedId` 不清 | 偏差 | ⚠ **新发现E（真差距）**：点外部语义相反；应去掉该行保持默认 false |

---

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、顶栏（Scaffold topBar） | 6 | 5 | 1 | 0 | 0 | 0 | 83.3% |
| B、FAB（右下） | 5 | 5 | 0 | 0 | 0 | 0 | 100.0% |
| C、日志列表容器（LazyColumn / List） | 8 | 7 | 1 | 0 | 0 | 0 | 87.5% |
| D、controls 卡片 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| E、chip 本体（ToggleChip）— 逐属性挖出最多 | 9 | 3 | 5 | 1 | 0 | 0 | 33.3% |
| F、日志条目卡片（DebugEntryCard） | 9 | 7 | 1 | 1 | 0 | 0 | 77.8% |
| G、空态（EmptyMessage） | 6 | 4 | 0 | 2 | 0 | 0 | 66.7% |
| H、详情弹层（MarkdownSheet / bindSheet） | 7 | 5 | 1 | 1 | 0 | 0 | 71.4% |
| **前端小计** | 57 | 43 | 9 | 5 | 0 | 0 | 75.4% |
| **合计** | 57 | 43 | 9 | 5 | 0 | 0 | 75.4% |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **14** / 待确认 **0**

进 2.4 闸门：**14** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 本目录材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `property-diff-debug.md`（本表前身） | 204 | 原表 8 区域 57 行全部迁入第二节 | 原表收口/沿革/复查记录原文移入 5.2；原表头路径与符号说明由本表引用头与〇节统一承载 |
| `README.md` | 18 | — | 目录说明，未提取 |

### 5.2 原表沿革（原文搬入）

#### 原表头注记（2026-11-22 复查记录）

> 引擎默认 `composeEngine = "material"`（上游 `ThemeExportData.kt:10`/`AppShellSettings.kt:6`/
> `AppTheme.kt:51`/`FeatureSettingsRepositories.kt:287` 四处一致；本地 `CustomThemeColors.ets:17`
> 明确 materialVersion「只落盘不产生渲染差异」），
> 故 ToggleChip 应走 **M3 FilterChip 分支**（`ToggleChip.kt:101-118`），非 miuix 分支（:41-100）。
> **2026-11-22 已查实**：本地 DebugChip 照的是 miuix 分支行号 → 见 E 区新发现D（已定性）。
> **2026-11-22 22:xx 二次复查（逐条回源码）**：上游 BookSourceDebugScreen.kt / ToggleChip.kt / EmptyMessage.kt /
> AppModalBottomSheet.kt / AboutSheets.kt / ThemeResolver.kt / Chip.kt / FilterChipTokens.kt 全部行号核实无误。
> 修正 3 处：①E 区字号字重——原写「bodyMedium 16sp/400」错误，实际 FilterChip label 走 LabelLarge(14sp)，
> 字重已据 Typography.kt:117/119 定性为非 Medium（外部 miuix 库 footnote1 定义未取到，但可定「非 Medium」）；②E 区选中容器色补到 FilterChipTokens.kt:73-74 源确证（=SecondaryContainer）；
> ③H 区 80% 高度归因改为 AppModalBottomSheet.kt:135-137/:165（原写 AboutSheets 不够准确）。见各区备注。

#### 新发现汇总（抽样对照漏掉、表格法挖出）

| 编号 | 属性 | 结论 | 是否此前已知 |
| --- | --- | --- | --- |
| 差距1 | 顶栏折叠联动（A 区） | ⚠ 真差距 | 此前已知 |
| 差距2 | 耗时文字色（F 区） | ⚠ 真差距 | 此前已知 |
| 差距4 | 空态文案色（G 区） | ⚠* 轻微 | 此前已知（编号4） |
| 新发现A | 条目 `animateItem()` 动画缺失（C 区） | ⚠ 真差距 | **新** |
| 新发现B | kind 标题多加粗（F 区） | ⚠* 轻微 | **新** |
| 新发现C | 空态缺 padding16（G 区） | ⚠* 轻微 | **新** |
| 新发现D | DebugChip 整套照 miuix 分支做，上游默认 material 走 M3 FilterChip；未选底/选中底/字色/字重全错（E 区，详见 E 区 8 行） | ⚠ **真差距（已定性）** | **新（最大一项）** |
| 新发现E | 详情 sheet `enableOutsideInteractive:true` 使点外部不关闭，与上游模态 BottomSheet 相反（H 区） | ⚠ 真差距（修法：删该行，保持默认 false） | **新** |
| H 区标题字重 | 本地 TITLE_MEDIUM+Medium(500)，上游 `titleMediumEmphasized`(700) | ⚠* 轻微 | **新** |

#### 限制与未验项

##### 🚫 平台无此 API（给出 SDK 声明缺口行号）

| 项 | SDK 声明缺口行号证据 |
| --- | --- |
| 域名头 heading 无障碍语义 | `AccessibilityRoleType` 枚举 `common.d.ts:1961-3212`（124 个成员，无 HEADING）；`accessibilityHeading` 全 SDK 0 命中；`accessibilityRole()` 仅接受该枚举（`common.d.ts:22086`） |

##### 工具限制（非平台缺 API，代码已实现，不标 🚫）

| 项 | 说明 |
| --- | --- |
| FAB 长按 tooltip 上机验证 | 代码已用 `LongPressGesture(500ms)+bindPopup` 实现（`AppFab.ets:56-76`）。是 uitest 无法触发长按：`drag` velocity 最小 200px/s，500ms 内必移动超 touch slop 而取消长按；`bindTips`(`common.d.ts:21434`) 是鼠标悬浮语义不适用。属测试工具限制，非 🚫 |

> 本表仅覆盖**调试页**。列表页 / 编辑页 / 登录页尚未做同粒度逐属性对照——按用户 m12213「只排查不修改」，待授权后再决定是否展开与修改。

---

#### 属性层收敛结论（第 2 次排查无新遗留项）

> 排查范围（用户约束）：**仅属性层**——modifier 链 / color / style / 文案 / 无障碍 label / 动画参数 / 状态分支 / 禁用态 / 文本溢出处理。功能层（导入导出流程、校验流程等成体系模块）不在本次收敛范围内，已另行登记。

- 第 1 次排查：把四表残留的 4 个 ❓ 待确认项全部回源码定性（编辑页 tab 指示条据 `TabRow.kt:463/1059` 定为 ⚠*；列表页未选字重据 `Typography.kt:119` 定为 ✓；调试页 chip 字重据 `Typography.kt:117/119` 定为「非 Medium」；登录页混合内容据 SDK `web.d.ts:716/:5893` 定为 ⚠ 真差距可修）。定性过程中无新增遗留项。
- 第 2 次排查（横向属性扫描）：
  - 禁用态/按压态：上游仅 `BookSourceDebugScreen.kt:188` 输入框 `enabled=status!=Loading`，本地 `BookSourceDebugPage.ets:448` `.enabled(this.status !== 'Loading')` 已对齐（✓）；无新遗留项。
  - 文本溢出/行数：上游 `maxLines`/`TextOverflow.Ellipsis`/`basicMarquee` 共 16 处，逐项核对编辑页选项卡（`:452-456` ✓）、字段卡（`:423-426` ✓）、列表行标题（✓）、调试日志正文（✓）均已对齐；无新遗留项。
- **结论：属性层连续两次排查未发现新的遗留项，达到收敛标准。** 表中已登记的 ⚠/⚠*/🚫 项为既有的、带双边行号的结论，不属于"新发现"。

---

#### 项目变动后重排查（2026-11-23，外观体系批2-7）

> 背景：本地仓 HEAD 由 `5fe9b27` 前进到 `7237b49`，新增「外观体系批2-7」六个提交。
> 上游仓 HEAD 仍 `bba5c64`（基准未变）。
> 用 `git diff 5fe9b27..HEAD -- <书源六文件>` 取得权威变动清单（落盘 `appearance_diff.txt`，220 行）。
> **变动性质**：这批提交对书源四页只做了一类视觉改动——把各 `bindSheet` 的 `backgroundColor:`
> 对象参数从写死深色/条件表达式统一改成 `themeColorSurfaceTertiary`（= `colors.surfaceContainer`，
> 见 `ThemePalette.ets:1175`）；另删掉列表页选择底栏阴影；编辑页/调试页给 bindSheet 新增该参数行。
> **内容区链式 `.backgroundColor(...)` 一律未动**——见下方各表的新遗留项。

##### 调试页变动影响（已回源码核实）

| 属性 | 变动前 | 变动后（当前源码） | 结论 |
| --- | --- | --- | --- |
| 详情 sheet 容器 | 无 backgroundColor 参数（走默认） | `:552` 新增 `backgroundColor: themeColorSurfaceTertiary`(=surfaceContainer) | ✓ 已随令牌（正向）；与上游 `AppModalBottomSheet.kt:62/:100` surfaceContainer 一致 |
| 详情 sheet 内容区 | `DetailSheetBuilder` 内铸 MarkdownIntro，无独立底色 | 未变 | ✓ 无割裂（本页 sheet 内容区未铺旧底色，与列表/登录页不同） |

> 结论：调试页全部既存结论（差距1 折叠、差距2 耗时色、新发现 A/B/C/D/E、H 区字重）
> 本次外观变动**均未触及**，维持原结论。变动对调试页是纯正向（容器色对齐 surfaceContainer）。

##### 变动后重排查收敛结论（第 2 次无新遗留项）

> 本轮针对项目变动（HEAD 5fe9b27→7237b49，外观体系批2-7）完整重排。
> 权威依据：`git diff 5fe9b27..HEAD -- <书源六文件>`（落盘 `appearance_diff.txt`）+ 逐条回源码核实行号。

- 第 1 次（变动清单核对）：外观提交对书源四页只改 bindSheet 的 `backgroundColor:` 参数（写死/条件色 →
  `themeColorSurfaceTertiary`）+ 删选择底栏阴影 + debug/edit 新增该参数行；内容区链式 `.backgroundColor()` 一律未动。
  逐项核对后确认：既存差距（折叠/耗时色/chip miuix/类型卡标题/web headers 等）**全部未被动到**，维持原结论；
  变动引入一项新遗留项——**容器已改 surfaceContainer、内容区仍铺旧底色（surfaceContainerHigh/写死深色）的色阶割裂**
  （列表页新发现J 归属修正 + `:1586`、登录页 `:723/:772/:827`，调试页/编辑页无此问题因内容区未铺满底色）。
- 第 2 次（横向 token 影响扫描）：`git diff --stat` 确认字体/图标/间距 token 文件
  （`TypographyTokens.ets`/`AppGlyph.ets`/`UiTokens.ets`）**未变** → 表格中所有字号/图标名/间距常量结论不受影响；
  `ThemePalette.ets` 仅新增色位，表格依赖的四个映射（TextSecondary=onSurfaceVariant、TextTertiary=outline、
  SurfaceTertiary=surfaceContainer、SurfaceElevated=surfaceContainerHigh）**均未重新映射** → 所有颜色结论成立。无新遗留项。
- **结论：项目变动后连续两次排查，除上述色阶割裂（已登记）外无新遗留项，重新达到属性层收敛标准。**
  全部差距仍按 m12213「只排查不修改」未改任何代码。
