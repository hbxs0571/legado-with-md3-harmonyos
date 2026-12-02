# 书源页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3/app/src/main/java/io/legado/app/`（原表基准目录））
> 本地 = legado-with-md3-harmonyos（`entry/src/main/ets/`；书源列表页主体在 `pages/ProfileSubPages.ets` 的 `BookSourceManagePage`（约 1700-1910 行区段））
> 基线：原表未记录 commit；行号为原表快照值，用前 `grep -n` 现取
> 数据来源：由原 `property-diff-list.md`（原 4 列逐属性表）汇总，不新增取证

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
| 入口文件 | `legado-with-MD3/app/src/main/java/io/legado/app/`（原表基准目录） | `pages/ProfileSubPages.ets` 的 `BookSourceManagePage`（约 1700-1910 行区段） |
| 基线 | 原表未记录 | 原表未记录 |
| 汇总范围 | 前端 15 区域（原表 A–N，含 H2） | 前端 115 行 + 后端 0 行 = 115 行 |

---

## 二、前端对照

### A、列表容器（FastScrollLazyColumn）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 条目间距 | `BookSourceScreen.kt:591` `Arrangement.spacedBy(8.dp)` | `ProfileSubPages.ets:1801` `List({ space: 8 })` | — | ✓ |
| A-2 | contentPadding 左右 | `:587-590` `adaptiveContentPadding`（M3 分支 start/end 16.dp，`AdaptivePadding.kt:61-73`） | `:1823` `.padding({left:16,right:16})` | — | ✓ |
| A-3 | contentPadding 底 | `:589` `padding.calculateBottomPadding()+120.dp` | `:1826` `.contentEndOffset(120)` | — | ✓ |
| A-4 | contentPadding 顶 | `:588` `padding.calculateTopPadding()` | 靠 Scaffold 顶栏占位（List 在 Stack 内 layoutWeight(1)） | — | ✓ 近似 |
| A-5 | 滚动条 | FastScrollLazyColumn 快速滚动条 | `:1827` `.scrollBar(BarState.Off)` + Spring 回弹 | — | ✓ 近似 |
| A-6 | 域名分组头 | `BookSourceScreen.kt:594-605` `titleSmall`+`primary`+`semantics{heading()}`+`padding(horizontal16,vertical8)` | `DomainHeaderView` `ProfileSubPages.ets:1218-1231`（:1220 TITLE_SMALL / :1221 themeColorAccent / :1223 padding16/8 / :1228 accessibilityGroup）——复查已复核行号 | — | ✓ 形态一致；heading 语义属 🚫（SDK 缺口行号：`AccessibilityRoleType` 枚举 `common.d.ts:1961-3212` 124 成员无 HEADING；`accessibilityHeading` 全 SDK 0 命中；`accessibilityRole()` 仅接受该枚举 `common.d.ts:22086`） |

---

### B、选择底栏（SelectionBottomBar）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 定位 | `ListScaffold.kt:130-133` `align(BottomCenter)` + `padding(bottom=16.dp+ScreenOffset)` + `zIndex(1f)` | `:1800` `Stack({alignContent:Bottom})` + `:1888` `.margin({bottom:16+appBottomInset})` | — | ✓ 已上机验居中 |
| B-2 | 进出动画 | `ListScaffold.kt:128-135` `AnimatedVisibility(enter=slideInVertically+fadeIn, exit=slideOutVertically+fadeOut)` | `:1849` `if (this.selectionMode) { Row... }` **无 transition/动画** | 偏差 | ⚠ **新发现F**：选择底栏进出无动画 |
| B-3 | 全选/反选按钮 | `SelectionBottomBar` leading SelectAll+Refresh | `:1851-1860` selectAll + profileRefresh，48x48 圆角24 | — | ✓ |
| B-4 | 删除主按钮 | `RuleListScaffold.kt:107-111` ActionItem(删除, Delete) | `:1862-1867` 64x48 圆角24 secondaryContainer | — | ✓ |
| B-5 | 更多次级菜单 | `SelectionBottomBar` trailing MoreVert | `:1869-1882` more + bindPopup 批量菜单 | — | ✓ |

---

### C、FAB

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 图标 | `RuleListScaffold.kt:66` `Icons.Default.Add` | `:1837` `icon:'add'` | — | ✓ |
| C-2 | tooltip | `:65` `R.string.add`「添加」 | `:1838` `fabAccessibilityText:'添加'` | — | ✓ 代码对齐（上机受 uitest 工具限制未验成，非平台缺 API） |
| C-3 | 选择态隐藏 | `RuleListScaffold.kt:61-64` `animateFloatingActionButton(visible=selectedIds.isEmpty(), alignment=BottomEnd)` | `:1834` `if (!this.selectionMode)` **直接条件渲染，无动画** | 偏差 | ⚠* **新发现G**：显隐无缩放动画（上游 animateFloatingActionButton） |
| C-4 | 位置 | alignment BottomEnd | `:1834-1842` Row justify End + right16 + bottom16 | — | ✓ |

---

### D、顶栏（DynamicTopAppBar / GlassMediumFlexibleTopAppBar）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 标题（普通态） | `DynamicTopAppBar.kt:73-81` `title`/`list_loading_title` | `:1731-1734` `'书源'` | — | ✓ |
| D-2 | 标题（选择态） | `:75-79` `list_selected_count`（已选 n/总数） | `:1732` `` `已选择 ${selectedUrls.size}/${allSources.length}` `` | — | ✓ |
| D-3 | 加载态标题 | `:74` `list_loading_title` | 无独立加载态标题 | 遗漏 | ⚠* 轻微（列表加载期短） |
| D-4 | 导航图标二态 | `:88` `AppIcons.Close`/back，`:89-91` 无障碍 cancel_select/back | `:1722-1728` profileClose/reader_back + accessibilityText | — | ✓ |
| D-5 | actions 选择态收起 | `:97` `!isSelecting \|\| keepActionsInSelection`（书源页 keep=false） | `:1741` `if (!this.selectionMode)` | — | ✓ |
| D-6 | 按钮顺序 | `:98-123` 搜索 → topBarActions(分组) → 更多 | `:1743-1769` 搜索 → 分组 → 更多 | — | ✓ |
| D-7 | 按钮无障碍文案 | `:102` search / 分组 `:450` menu_action_group / `:113` more_menu | `:1747` 搜索 / `:1753` 分组 / `:1759` 更多菜单 | — | ✓ |
| D-8 | 搜索框展开动画 | `:127-134` `AnimatedVisibility(expandVertically+fadeIn / shrinkVertically+fadeOut)` | `:1791-1793` 搜索行 `.transition(OPACITY+scale animation)` | 偏差 | ⚠* 动画形态不同（淡入缩放 vs 垂直展开），效果近似 |
| D-9 | 滚动折叠联动 | `:70` `GlassMediumFlexibleTopAppBar(scrollBehavior)` + `ListScaffold.kt:88-90` defaultScrollBehavior+nestedScroll；`:71-76` 滚动按 collapsedFraction 对容器色 lerp | `:1714-1769` 手写单行 Stack 顶栏，全段无 `onScrollFrameBegin`/`collapseFraction`（grep 仅 7464/7577 属其它子页） | 偏差 | ⚠ **新发现H**：顶栏无滚动折叠/变色联动（与调试页差距1同类） |

---

### E、行体（SelectionItemCard / SourceRowView）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 卡片圆角 | `SelectionItemCard.kt:110` `cornerRadius=12.dp` | `:1353` `.borderRadius(12)` | — | ✓ |
| E-2 | 卡片 padding | `ListItemDefaults.contentPadding` 水平16/垂直12 | `:1347` `padding(16/16/12/12)` | — | ✓ |
| E-3 | 卡片色普通态 | `:87-88` surfaceContainerLow(M3) | `:1352` themeColorSurfaceElevated(纯黑#121212) | — | ✓ 近似 |
| E-4 | 卡片色选中态 | `:83-85` secondaryContainer | `:1351` themeColorSecondaryContainer | — | ✓ |
| E-5 | 卡片色切换动画 | `:82-91` `animateColorAsState(tween(200, FastOutSlowInEasing))` | `:1350-1352` 直接 backgroundColor 切换，**无过渡** | 偏差 | ⚠ **新发现I**：色切换无 200ms 过渡 |
| E-6 | 单击切选中 | `:94` `GlassCard(onClick=onToggleSelection)` | `:1360-1366` onClick 增删 Set + `selectionMode=size>0` | — | ✓ |
| E-7 | 选择框形态 | `:172-177` AppCheckbox M3 20dp 圆角2 边框2/填primary+勾onPrimary；`:164` padding(start=12) | `:1260-1270` 20x20 圆角2 边框2/fill accent+勾 onPrimary，margin(right=10) | — | ✓ 形态一致；start padding 由卡片 left16 承担（近似） |
| E-8 | 选择框出现动画 | `:160-183` `AnimatedVisibility`+`AnimatedContent` 切换 | `:1256` `if (selectionMode)` 直接渲染 | 偏差 | ⚠* 轻微：无进出动画 |
| E-9 | 标题 | `:226-231` titleSmall(14sp) maxLines1 Ellipsis | `:1287-1289` TITLE_SMALL+Bold maxLines1 Ellipsis | — | ✓ |
| E-10 | 副标题/发现点 | `BookSourceScreen.kt:653-684` Row(spacedBy6) 发现点8dp + Column(group/checkMessage 各 bodySmall) | `:1296-1316` 同，发现点8dp、group/checkMessage 均 BODY_SMALL | — | ✓ |
| E-11 | 发现点颜色 | md_green_500/#4CAF50、md_red_400/#EF5350 | `:1300` `$r('app.color.md_*')` | — | ✓ |
| E-12 | 行内不显示域名 | 域名只在 groupByDomain 分组头 | 行内无域名 | — | ✓ |
| E-13 | 右侧 Row | `:235-240` spacedBy8 + padding(end=8) | `:1321-1344` Row(space8)+padding(right8) | — | ✓ |
| E-14 | 开关 | `:241-254` AdaptiveSwitch scale0.8 | `:1322` UiSwitchControl scaleValue0.8 | — | ✓ |
| E-15 | 编辑按钮 | `:257-263` SmallPlainButton Edit | `:1325-1329` 40x40 edit | — | ✓ |
| E-16 | 更多按钮 | `:269-283` SmallPlainButton MoreVert + RoundDropdownMenu | `:1330-1343` more + bindPopup | — | ✓ |
| E-17 | 拖拽排序 | `:356-367` longPressDraggableHandle（仅默认排序非分组） | `:1819` `.onMove(canReorder)` | — | ✓ 机制不同等效 |

---

### F、分组筛选弹层（BookSourceGroupFilterSheet）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 标题文案 | `BookSourceScreen.kt:949` `stringResource(R.string.menu_action_group)` =「分组」（values-zh-rCN 实测） | `:1616` `Text('分组')` | — | ✓ |
| F-2 | 标题样式 | `:198` titleMediumEmphasized 居中 左右56 padding | `:1616-1618` TITLE_MEDIUM+Medium 居中 padding left/right56 | — | ✓ |
| F-3 | 搜索框 | `:952-957` SearchBar placeholder=`search_placeholder`「搜索…」 | `:1620-1627` TextInput placeholder「搜索…」+ search 图标 + 圆角22 | — | ✓ |
| F-4 | 两列 Grid | `:960-963` GridCells.Fixed(2) h-spaced8 v-spaced6 | `:1640/:1651` columnsTemplate('1fr 1fr') columnsGap8 rowsGap6 | — | ✓ |
| F-5 | 分区标题 | `:988-998` labelMedium onSurfaceVariant + semantics heading + padding(4,6) | `:1632-1634/:1643-1645` LABEL_MEDIUM themeColorTextSecondary + padding(4,6) | — | ✓ 形态一致（heading 语义属 🚫，SDK 缺口行号见 A 区域名头行 / debug 表「🚫」节：`common.d.ts:1961-3212`） |
| F-6 | 筛选项 minHeight | `:1012` heightIn(min=48.dp) | `:1668` constraintSize minHeight48 | — | ✓ |
| F-7 | 筛选项圆角 | `:1013` RoundedCornerShape(12) | `:1671` borderRadius12 | — | ✓ |
| F-8 | 筛选项 padding | `:1023` horizontal12 vertical8 | `:1669` padding(12/12/8/8) | — | ✓ |
| F-9 | 选中项色 | `:1015` primaryContainer + `:1028` onPrimaryContainer | `:1666/:1670` 同 | — | ✓ |
| F-10 | 未选字重 | `:1027` labelMediumEmphasized（`Typography.kt:119` = labelMedium.copy(fontWeight=Medium)） | `:1665` LABEL_MEDIUM + FontWeight.Medium(500) | — | ✓ 复查定性：上游 Emphasized = Medium，本地 Medium(500) 一致（此前存疑已依据 Typography.kt:119 消除） |
| F-11 | 语义角色 | `:1018-1022` `.selectable(role=Role.RadioButton)` selected 状态 | `:1672` 仅 `.accessibilityText(option+'，已选择')`，无 role/selected | 偏差 | ⚠* 轻微：无单选语义 |
| F-12 | 弹层背景 | `AppModalBottomSheet` surfaceContainer（主题色） | `:1658` `backgroundColor('#17181E')` **写死深色** | 偏差 | ⚠ **新发现J**：深色写死，浅色主题下不跟随 |

> ⚠ 新发现J 说明：`#17181E` 是深色黄豆主题下的 surfaceElevated 近似值。本地其它 sheet 用 `this.themeColorSurfaceElevated`（如行更多菜单 `:1336`），此处却硬编码。上游 sheet 容器色恒随主题（`AppModalBottomSheet.kt:62` `surfaceContainer`）。修法：改用 `this.themeColorSurfaceElevated`/对应主题令牌。（已定性为真差距，浅色主题下必不跟随，无遗留待确认。）

---

### G、更多菜单 / 批量菜单 / 删除确认框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 更多菜单 14 项 | `BookSourceScreen.kt:528-581` 分组管理/本地导入/二维码导入/网络导入/按域名分组显示/PillDivider/手动·智能·名称·地址·更新时间·响应时间·是否启用排序/反序 | `:930-949` `srcMoreItems()` 逐项对应，含 `divider:true` 项 | — | ✓ |
| G-2 | 「按域名分组显示」selected | `:551-553` isSelected=groupByDomain | `:937` selected=this.groupByDomain | — | ✓ |
| G-3 | 反序 selected | `:576-579` isSelected=!sortAscending | `:948` selected=this.sortDescending | — | ✓ |
| G-4 | 分隔线 | `:555` `PillDivider()` | `:939` divider:true → UiMenu.divider（历史提交） | — | ✓ |
| G-5 | 无「导出全部」 | 上游导出只在批量选择 `:519-522` | `:926-927` 注释明确不列「导出全部」 | — | ✓ |
| G-6 | 批量菜单 11 项 | `:455-523` selectionSecondaryActions：启用/禁用/启用发现/禁用发现/加组/移除组/置顶/置底/校验选中区间/校验书源/导出 | `:1428-1441` `batchMenuItems()` 11 项逐项对应 | — | ✓ |
| G-7 | 「选中所选区间」文案 | `strings.xml:1379` check_selected_interval=「选中所选区间」（原文即拗口） | `:1438` '选中所选区间' | — | ✓ 与上游逐字一致 |
| G-8 | 删除确认框 | `RuleListScaffold.kt:75-87` AppAlertDialog title=delete「删除」/text=sure_del「是否确认删除?」/confirm=ok「确认」/dismiss=cancel「取消」 | 历史：`showAlertDialog({title:'删除',message:'是否确认删除?',primaryButton:'确认',secondaryButton:'取消'})` | — | ✓ 文案逐字一致（strings.xml:61/163/683 核实） |

---

### H、校验运行弹层（CheckBookSourceSheet）— 第2轮主动排查新增

> 上游：`BookSourceScreen.kt:780-819`；本地：`components/booksource/SourceCheckRunSheet.ets`（140 行）
> 本区此前表格完全没覆盖。逐属性对照如下。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 标题 | `:793` `check_book_source`「校验书源」 | `:59` '校验书源' | — | ✓ |
| H-2 | startAction 图标 | `:795-799` MediumTonalButton(Settings, cd=校验设置) | `:50-57` settings 图标 + accessibilityText'校验设置' | 偏差 | ⚠* 上游是**带容器色的色调按钮**，本地仅裸图标（18px） |
| H-3 | endAction 图标 | `:801-807` MediumTonalButton(Check, cd=校验书源) | `:67-76` profileCheck 图标 + accessibilityText'校验书源' | 偏差 | ⚠* 同上，缺色调按钮容器 |
| H-4 | 关键字初值 | `:788-789` `book_source_check_default_keyword`「我的」 | `:42` '我的' | — | ✓ |
| H-5 | **输入框 label** | `:812` `search_book_key`「**搜索书名、作者**」(strings.xml:507) | `:92` '搜索关键字' | 偏差 | ⚠ **真差距（新发现L）**：文案不符，上游是「搜索书名、作者」 |
| H-6 | 输入框形态 | `:809-817` AppTextField singleLine + padding bottom16，M3 filled（容器 surfaceContainerHighest + 浮动 label + 底部指示线） | `:90-115` 自绘 filled TextField（浮动 label + 指示线 + surfaceHighest 底） | — | ✓ 近似 |
| H-7 | 底部源数提示 | 上游无（CheckBookSourceSheet 无此文本） | `:116-120` '将校验 N 个书源' | — | ✓ 本地附加（无害） |
| H-8 | 弹层背景 | AppModalBottomSheet surfaceContainer（随主题） | `:124/:136` themePureBlack?'#17181E':SurfaceElevated | — | ✓ 随主题（有硬编码深色分支，但按 themePureBlack 切换） |
| H-9 | 右上关闭 | M3 分支只画 DragHandle，无 × | `:135` showClose:false | — | ✓ |
| H-10 | 拖拽把柄 | `:790` AppModalBottomSheet 默认 DragHandle | `:132` dragBar:true | — | ✓ |

---

### H2、行内更多菜单（BookSourceItemMenu）— 第2轮主动排查新增

> 上游：`BookSourceScreen.kt:844-899`；本地：`ProfileSubPages.ets:1376-1408` sourceRowMenuItems + `:1333` bindPopup。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H2-1 | 触发按钮 | `:856-860` SmallPlainButton MoreVert + cd `menu`「菜单」 | `:1330-1343` more 图标 + bindPopup | 偏差 | ⚠* 上游 cd「菜单」（strings.xml），本地 accessibilityText 待核 |
| H2-2 | 置顶/置底 | `:865-872` 仅 canMoveToEdge 显示 | `:1391-1394` 仅 canReorder() 显示 | — | ✓ |
| H2-3 | 登录 | `:873-877` 仅 hasLoginUrl 显示 | `:1396-1398` 仅 row.hasLogin 显示 | — | ✓ |
| H2-4 | 搜索/调试/删除 | `:878-886` 常显三项 | `:1400-1402` 常显三项 | — | ✓ |
| H2-5 | 启用/禁用发现 | `:887-896` 仅 hasExploreUrl，文案随 enabledExplore | `:1404-1406` 仅 row.hasExplore，文案随 exploreEnabled | — | ✓ |
| H2-6 | 顺序 | 置顶→置底→登录→搜索→调试→删除→发现 | 完全相同 | — | ✓ 逐项一致 |

---

### I、导入/分组对话框（BookSourceImportGroupDialog）— 第2轮主动排查新增

> 上游：`BookSourceScreen.kt:743-778`；本地：`ProfileSubPages.ets:1451-1510` PromptDialogContent。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 标题 | `:756` `diy_source_group`「自定义源分组」 | `:1462` '自定义源分组' | — | ✓ |
| I-2 | 输入框 label | `:762` `group_name`「分组名称」singleLine | `:1469` placeholder '分组名称' singleLine | — | ✓ |
| I-3 | 开关项 | `:766-769` SwitchSettingItem `add_group`「添加分组」 | `:1479-1486` '添加分组' + UiSwitchControl | — | ✓ |
| I-4 | 确认/取消 | `:773-776` ok「确定」/ cancel「取消」（M3 PrimaryButton filled / SecondaryButton outlined） | `:1493+` '取消' outlined / '确定' filled | — | ✓ |
| I-5 | 容器 | `:753` AppAlertDialog M3 分支 surfaceContainer + title onSurface + text onSurfaceVariant | `:1461+` openCustomDialog 重排 M3 形态 | — | ✓ 近似（ArkUI showAlertDialog 带不了输入框，用 openCustomDialog 承载，注释已说明） |
| I-6 | 间距 | `:758` spacedBy8 | `:1466` Column space8 | — | ✓ |

---

### J、分组管理对话框（GroupManageBottomSheet）— 第2轮主动排查新增

> 上游：`ui/widget/components/GroupManageBottomSheet.kt:52-357`；本地：`ProfileSubPages.ets:1014-1165`。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 标题切换 | `:123-127` 选择态 `selected_count`「已选 N 个」/ 否则 `group_manage`「分组管理」 | `:1030` 同 | — | ✓ |
| J-2 | 选择态进入 | `:197-202` 长按进选择态并选中该项 | `:1127-1129` 长按进选择态 | — | ✓ |
| J-3 | 返回键拦截 | `:83-86` BackHandler 选择态时退出选择态 | `:1933-1935` onWillDismiss 拦截 | — | ✓ 近似 |
| J-4 | 选择集收缩 | `:74-81` groups 变化时 intersect | `:582-590` pruneGroupManageSelection | — | ✓ |
| J-5 | 单项删除确认 | `:88-100` AppAlertDialog 删除/是否确认删除?/确定/取消 | `:1167` GroupManageDeleteConfirm | — | ✓ |
| J-6 | 批量删除确认 | `:102-121` AppAlertDialog + onDeleteGroups | `:1188` GroupManageBatchDeleteConfirm | — | ✓ |
| J-7 | 选择态全选 | `:142-158` endAction SelectAll + `:221-236` MediumOutlinedButton 全选/全不选 | `:1035-1047` 顶栏全选 + `:1134-1146` 底部全选 | — | ✓ |
| J-8 | 选择态退出 | `:129-139` startAction Close | `:1018-1027` Close | — | ✓ |
| J-9 | 底部删除按钮 | `:237-247` MediumTonalButton「删除所选 (N)」enabled=选中非空 | `:1148-1161` delete +「删除所选 (N)」 | — | ✓ |
| J-10 | 编辑入口 | `:306-319` Edit/Delete IconButton + `:321-355` AppTextField 展开编辑 | `:1078-1110` 编辑图标 + TextInput 改名 | — | ✓ 近似 |
| J-11 | 项圆角 | `:283` cornerRadius12 | `:1115` borderRadius12 | — | ✓ |
| J-12 | 选中项色 | `:284-288` secondaryContainer / surface | `:1115-1117` secondaryContainer / 默认 | — | ✓ |
| J-13 | 单选语义 | `:294-295` semanticRole=Checkbox | `:1118-1119` accessibilityText「，已选择/未选择」 | 偏差 | ⚠* 无 Role.Checkbox 语义 |
| J-14 | 无新增入口 | 上游无 onAddGroup 参数 | 注释明确不提供新增 | — | ✓ |

---

### K、选择态侧边拖拽连选（DraggableSelectionHandler）— 收敛轮主动排查新增

> 上游：`BookSourceScreen.kt:728-738` + `ui/widget/components/DraggableSelectionHandler.kt:22-115`；本地：选择态布局 `ProfileSubPages.ets:1800-1889` 无对应控件。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | 侧边拖拽条 | `:728-738` `DraggableSelectionHandler(modifier=fillMaxHeight().width(60.dp).align(TopStart))`，仅 selectedIds 非空时显示 | 选择态 Stack 内只有 List + 浮动底栏，无 60dp 侧边条 | 偏差 | ⚠ **真差距（新发现M）**：快速连选手势缺失 |
| K-2 | 点按切换选中 | `DraggableSelectionHandler.kt:81-88` detectTapGestures.onTap 切换 | 点击走 `SourceRowView.onClick`（:1360-1366）逐行切 | 偏差 | ⚠* 无侧边条点按通道 |
| K-3 | 拖拽连选 | `:90-112` onDragStart 定 add/remove 模式、onDrag 扫过行批量选、震动反馈 TextHandleMove/LongPress | 无（仅批量菜单「选中所选区间」`:659-671` 一次性选首尾之间） | 遗漏 | ⚠* 功能部分由菜单项覆盖，但无拖拽过程与震动反馈 |
| K-4 | 震动反馈 | `:85/:97/:105` haptic.performHapticFeedback | 无 | 遗漏 | ⚠* 轻微 |

> 说明：新发现M 是「可选快捷手势」而非核心功能——范围选择由批量菜单「选中所选区间」覆盖（上游也有同一菜单项 `:506-512`，本地已对齐）。侧边拖拽条是额外的连选便利，属用户可感知差异，但没有它不影响任何选择能力。

---

### L、校验进度提示与用户取消（第 2 轮排查新增）

> 上游：`BookSourceScreen.kt:206-218`（Indefinite snackbar + actionLabel 取消 → `BookSourceIntent.CancelCheck`），进度文案来自 `BookSourceViewModel.kt:229-234` `R.string.progress_show`「%1$s 进度 %2$d/%3$d」(`values-zh-rCN/strings.xml:451`)，取消文案 `R.string.cancel`；本地：`ProfileSubPages.ets:251-264` onCheckStateChanged、`:270-286` runCheck；`BookSourceCheckCoordinator.ets` 有 `checkProgress` 所需数据（state.currentSourceName/completed/total）但无取消入口。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| L-1 | 运行中进度提示 | `BookSourceScreen.kt:207-214` `SnackbarDuration.Indefinite`，message=progress（源名+completed/total） | 只在 `runCheck` 起手 `:280` 弹一次「开始校验 N 个书源」，运行中无持续进度 | 偏差 | ⚠ **真差距（新发现N）**：缺运行中进度 snackbar |
| L-2 | 用户主动取消 | `:209-217` actionLabel=取消，点按 `onIntent(CancelCheck)` → 取消全部在途 | 无：`BookSourceCheckCoordinator` 没有 cancel() 公共方法（只有单源超时 gate），`SourceHttp` 有全局 `setCancelCheck` 但页面未接用户取消 | 遗漏 | ⚠ **真差距（新发现N）**：校验一旦启动无法中途取消 |
| L-3 | 进度数据源 | `BookSourceViewModel.kt:229-234` `progress_show(currentSourceName, completed, total)` | `BookSourceCheckState` 已含 currentSourceName/completed/total（`:50-53`），数据齐备只是没显示 | — | ✓ 数据层具备，仅 UI 缺 |

> 说明：新发现N 是用户可感知的功能缺口——上游校验中可随时点 snackbar「取消」中止全部源，本地只能等跑完（超时 gate 只处理单源超时，不是用户取消）。修法：给 `BookSourceCheckCoordinator` 加 `static cancel()` 置全局取消标记（复用 `SourceHttp.setCancelCheck`）+ 页面在 `onCheckStateChanged` 里维护一个 Indefinite 提示条、带「取消」按钮调 cancel()。

---

### M、批量导入确认弹层（BatchImportDialog）— 第 2 轮排查新增

> 上游：`ui/widget/components/importComponents/ImportComponents.kt:111-225` + `BookSourceScreen.kt:255-320`；本地：`ProfileSubPages.ets:1555-1588` ImportOptionsSheet（「导入选项/在线导入」简单面板）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| M-1 | 导入条目逐条勾选 | `ImportComponents.kt:163-165` selectedCount/totalCount/allSelected，`:263` 起逐条 Checkbox + onToggleItem | 无逐条列表，`commitImport():822-836` 把 pendingImportRules **全部**导入 | 遗漏 | ⚠ **真差距（新发现O）**：无法挑选部分源导入 |
| M-2 | 全选/取消全选 | `:198-204` startAction SelectAll/DeselectAll | 无 | 遗漏 | ⚠ 新发现O 组成项 |
| M-3 | 已选计数标题 | `:166-177` 「已选 N/总数」/编辑态标题 | 固定「导入选项」 | 偏差 | ⚠ 轻微 |
| M-4 | 逐条编辑 JSON | `:160-162/:221-225` editingIndex + BatchImportJsonEditContent（可改单条源 JSON） | 无 | 遗漏 | ⚠ 新发现O 组成项 |
| M-5 | 加载/错误态 | `:124-148` AppAlertDialog Loading（转圈）/Error（错误信息） | 无专门 loading/error 弹层，解析失败只 `onUnavailableAction` 提示 | 遗漏 | ⚠* 轻微 |
| M-6 | 顶栏六项菜单 | `BookSourceScreen.kt:275-315` 选择新源/更新源/保留原名/保留分组/保留启用/自定义分组 | 三个开关「保留原名/保留分组/保留启用状态」（`:1575-1577`）+ 自定义分组对话框（I 区） | — | ✓ 核心三项覆盖；「选择新源/更新源」筛选本地由 `importRules` 内部 added/updated 自动分类，无用户筛选入口 ⚠* |
| M-7 | endAction 导入按钮 | `:206-216` MediumTonalButton FileDownload「导入」 | `:1582` 文本按钮「导入」 | 偏差 | ⚠* 形态差异（text vs tonal） |

> 说明：新发现O 是上游导入流程的核心交互——用户在确认前能勾选要导入哪些源、逐条编辑。本地一次性全量导入，属用户可感知的功能缺口。范围选择由三个保留开关覆盖，但「选哪几条」这一层缺失。

---

### N、导出流程（FilePickerSheet）— 第 2 轮排查新增

> 上游：`BookSourceScreen.kt:231-248`（FilePickerSheet(showExportSheet, title=R.string.export, onSelectSysDir→CreateDocument, onUpload→Upload, allowExtensions=["json"])）；`ui/widget/components/filePicker/FilePickerSheet.kt:22-78`（OptionSheet：FolderOpen「系统文件夹」/ CloudUpload「上传到URL」等 OptionCard）；本地：`exportSelection():731-744`（直接写应用文件目录）、`exportAllSources():839-857`（直接弹 DocumentSaveOptions）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| N-1 | 导出方式选择弹层 | `BookSourceScreen.kt:235-248` 先弹 FilePickerSheet 让用户选「系统文件夹 / 上传到URL」 | 无弹层选择，`:848` 直接 `DocumentViewPicker.save` | 遗漏 | ⚠ **真差距（新发现P）**：缺导出方式选择步骤 |
| N-2 | 上传到 URL（WebDAV） | `FilePickerSheet.kt:70-76` CloudUpload「上传到URL」→ `onIntent(BookSourceIntent.Upload)` | 无 WebDAV 上传通道 | 遗漏 | ⚠ 新发现P 组成项 |
| N-3 | 系统文件夹保存 | `:239-242` CreateDocument("application/json") + `bookSource.json` | `:846-853` DocumentSaveOptions.newFileNames=['bookSource.json'] + writeSync | — | ✓ 等价 |
| N-4 | 选中导出 vs 全部导出 | 上游只在批量选择里导出（`:519-522`），无「导出全部」 | 本地 `exportAllSources` 由更多菜单历史项触发；`srcMoreItems()` 已删「导出全部」（对齐上游） | — | ✓ 主路径一致 |

> 说明：新发现P 主要是「上传到 URL」这一路径本地缺失。系统文件夹保存这一主路径已对齐，上传属可选增强。

> 本表持续增量更新。第2轮补 H/H2/I/J/L/M/N，收敛轮补 K。

---

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、列表容器（FastScrollLazyColumn） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| B、选择底栏（SelectionBottomBar） | 5 | 4 | 1 | 0 | 0 | 0 | 80.0% |
| C、FAB | 4 | 3 | 0 | 1 | 0 | 0 | 75.0% |
| D、顶栏（DynamicTopAppBar / GlassMediumFlexibleTopAppBar） | 9 | 6 | 1 | 2 | 0 | 0 | 66.7% |
| E、行体（SelectionItemCard / SourceRowView） | 17 | 15 | 1 | 1 | 0 | 0 | 88.2% |
| F、分组筛选弹层（BookSourceGroupFilterSheet） | 12 | 10 | 1 | 1 | 0 | 0 | 83.3% |
| G、更多菜单 / 批量菜单 / 删除确认框 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| H、校验运行弹层（CheckBookSourceSheet）— 第2轮主动排查新增 | 10 | 7 | 1 | 2 | 0 | 0 | 70.0% |
| H2、行内更多菜单（BookSourceItemMenu）— 第2轮主动排查新增 | 6 | 5 | 0 | 1 | 0 | 0 | 83.3% |
| I、导入/分组对话框（BookSourceImportGroupDialog）— 第2轮主动排查新增 | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| J、分组管理对话框（GroupManageBottomSheet）— 第2轮主动排查新增 | 14 | 13 | 0 | 1 | 0 | 0 | 92.9% |
| K、选择态侧边拖拽连选（DraggableSelectionHandler）— 收敛轮主动排查新增 | 4 | 0 | 1 | 3 | 0 | 0 | 0.0% |
| L、校验进度提示与用户取消（第 2 轮排查新增） | 3 | 1 | 2 | 0 | 0 | 0 | 33.3% |
| M、批量导入确认弹层（BatchImportDialog）— 第 2 轮排查新增 | 7 | 1 | 4 | 2 | 0 | 0 | 14.3% |
| N、导出流程（FilePickerSheet）— 第 2 轮排查新增 | 4 | 2 | 2 | 0 | 0 | 0 | 50.0% |
| **前端小计** | 115 | 87 | 14 | 14 | 0 | 0 | 75.7% |
| **合计** | 115 | 87 | 14 | 14 | 0 | 0 | 75.7% |

三类形态：遗漏 **10** / 自造 **0** / 偏差 **18** / 待确认 **0**

进 2.4 闸门：**28** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 本目录材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `property-diff-list.md`（本表前身） | 301 | 原表 15 区域 115 行全部迁入第二节 | 原表收口/沿革/复查记录原文移入 5.2；原表头路径与符号说明由本表引用头与〇节统一承载 |
| `booksource-chain-impl-prompt.md` | 876 | — | 任务书，未转行 |
| `booksource-evidence.md` | 5016 | — | 取证底稿，本表未从中新增行 |
| `booksource-impl-prompt.md` | 955 | — | 任务书，未转行 |
| `booksource-plan.md` | 88 | — | 计划，未转行 |
| `booksource-ui-impl-prompt.md` | 582 | — | 任务书，未转行 |
| `booksource-ui-impl-report.md` | 2081 | — | 实现报告，未转行 |
| `README.md` | 32 | — | 目录说明，未提取 |

### 5.2 原表沿革（原文搬入）

> 本表持续增量更新。第2轮补 H/H2/I/J/L/M/N，收敛轮补 K。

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

##### 列表页变动影响（已回源码核实）

| 属性 | 变动前 | 变动后（当前源码） | 结论 |
| --- | --- | --- | --- |
| 分组筛选 sheet 容器 | `:1930` `themePureBlack?'#17181E':surfaceElevated` | `:1930` `themeColorSurfaceTertiary`(=surfaceContainer) | ✓ 已随令牌（改动是正向的） |
| 分组筛选**内容区**底色 | `:1658` 写死 `#17181E` | `:1658` **仍写死 `#17181E`**（本次未动） | ⚠ **新发现J 修正归属**：容器已改 surfaceContainer，内容区仍写死深色 → 容器/内容色割裂，浅色主题尤其明显。上游 `AppModalBottomSheet.kt:62/:100` 容器=surfaceContainer、`:108-119` 内容 Column **无独立底色**（统一一个色）。修法：`:1658` 改用 `themeColorSurfaceTertiary` |
| sheet 内容列其它写死色 | `:1586` 导入选项面板 `.backgroundColor(themePureBlack?'#17181E':surfaceElevated)` | 仍为旧值（本次未动） | ⚠* 轻微：同样与已改令牌的容器 surfaceContainer 差一个色阶（surfaceContainerHigh）；属同源问题 |
| 选择底栏阴影 | `.shadow({radius:12,color:'#33000000',offsetY:2})` | 已删除（`:1884-1887` 注释改引 `SelectionBottomBar.kt:171` + `ElevationTokens.Level0` 0dp 不投影） | ✓ 改动正确，与原表格无冲突（表格未记阴影） |
| 行更多菜单 popupColor | `:1336` `themePureBlack?'#17181E':surfaceElevated` | 未变（不是 bindSheet 参数，本次未动） | ✓ 保留（bindPopup 非 sheet，上游菜单有自身容器色，非同源） |

##### 行号漂移修正（列表页，2026-11-23 实测）

| 表格原记 | 当前实际 | 说明 |
| --- | --- | --- |
| AppFab `:1837` | `:1836` | `AppFab({` 实际在 1836；tooltip 文案在 `:1838` |
| FAB margin `:1842` | `:1842` ✓ | 未漂移 |
| 底栏 margin `:1888` | `:1890` | 外观提交删阴影那行→注释变长，margin 下移 2 行 |
| bindSheet `:1930` | `:1930` ✓ | 仍在 1930（只是值改了） |
| 域名头 `:1218-1231` | 未变 ✓ | 已复核 |

> 结论：列表页属性层除「新发现J 归属修正（容器已改令牌/内容仍写死）」+「`:1586` 同源轻微」外，
> 外观变动未引入其它属性差距；新发现 F/G/H/I（动画类）、L/M/N/O/P（功能类）不受影响，维持原结论。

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
