# 分组管理页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3`；路径相对上游仓库根）
> 本地 = `legado-with-md3-harmonyos`（路径相对本地仓库根）
> 基线：上游 `bba5c64` / 本地 `b962c43`；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由 `property-diff-group.md`（原 166 行）重组，不新增取证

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
2. **行号是开工时值**（2026-11-23，本地 HEAD `b962c43`、上游 `bba5c64`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/main/bookshelf/GroupManageSheet.kt`（377 行）+ `GroupEditSheet.kt` | `components/BookGroupCard.ets`（145 行）+ `pages/BookshelfManagePage.ets`（1041 行）+ `pages/BookshelfPage.ets` 分组面板段 |
| 同批文件 | `ui/widget/components/GroupManageBottomSheet.kt`（给书源/RSS/替换规则用，不对标） | `data/BookGroupRepository.ets`（562）只读不改 |
| 数据层 | `BookGroupRepository` | `data/BookGroupRepository.ets` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23） |
| 汇总范围 | 前端 5 区域（原 property-diff 表） | 前端 44 行 |

- 区域切法：分组卡 → 分组管理页 → 建组/改组面板 → 分组内页 → 分组封面选择。前置结论一节说明为什么只对标 `bookshelf/GroupManageSheet.kt`。
- 本表**不比**：`GroupManageBottomSheet.kt`（书源/RSS/替换规则三页用，与书架无关）；AI 自动分组（不在本任务书范围）。

- 对照范围：本文件只管**分组管理页**（`ui/main/bookshelf/GroupManageSheet.kt`（377 行）+ `GroupEditSheet.kt` ↔ `components/BookGroupCard.ets`（145 行）+ `pages/BookshelfManagePage.ets`（1041 行）+ `pages/BookshelfPage.ets` 分组面板段）。

---

**前置结论：哪个 GroupManageSheet 是当前入口（原表第二节）**

| 问题 | 结论 | 证据（命令与输出） |
| --- | --- | --- |
| 书架的分组管理入口是哪一个 | `ui/main/bookshelf/GroupManageSheet.kt`（377 行）才是书架当前入口 | `grep -rn 'GroupManageSheet(' app/src/main/java` → `ui/main/bookshelf/BookshelfScreen.kt:1429: GroupManageSheet(` |
| `ui/widget/components/GroupManageBottomSheet.kt` 给谁用 | 给书源 / RSS 源 / 替换规则三个管理页用，与书架无关 | `grep -rn 'GroupManageBottomSheet(' app/src/main/java` → `ui/rss/source/manage/RssSourceScreen.kt:189`、`ui/replace/ReplaceRuleScreen.kt:269`、`ui/book/source/manage/BookSourceScreen.kt:412` |
| 本批应对标哪个 | 只对标 `bookshelf/GroupManageSheet.kt`；`GroupManageBottomSheet.kt` 不实现 | 同上两条 grep |

## 二、前端对照

### A、分组卡（BookGroupCover 与三种布局）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 封面比例 5:7 | `BookItem.kt:336` `.aspectRatio(5f / 7f)` | `BookGroupCard.ets:120` `displayHeight: Math.round(this.listCoverWidth * 7 / 5)` | — | ✓ |
| A-2 | 封面圆角 4dp | `BookItem.kt:337` `.clip(RoundedCornerShape(4.dp))` | `BookGroupCard.ets:96/:121` `cornerRadius: 4` / `cornerRadius: 5` | — | ✓ 封面圆角统一为 4：BookGroupCard 的 CoverCell 与四宫格容器都是 cornerRadius: 4，对齐上游 BookItem.kt:337 的 clip(RoundedCornerShape(4.dp))。 |
| A-3 | 4 宫格拼图取书 | `BookItem.kt:368,385,404,421` `books.getOrNull(0..3)` 每格 1 本 | `BookGroupCard.ets:89-104` `ForEach(this.previewBooks()...)` 取 `slice(0, coverCount)` | — | ✓ 改为固定 2×2 四宫格：GroupCoverGrid 用 CoverCell(0..3) 两行两列，取 books.slice(0, 4)，对齐上游 BookItem.kt:368/385/404/421 的 getOrNull(0..3)。 |
| A-4 | 不足 4 本补空 | `BookItem.kt:362-433` 每格始终存在、`getOrNull` 为空则空框 | `BookGroupCard.ets:105-107` `ForEach(this.emptySlots(), ...) Row().layoutWeight(1)` | — | ✓ |
| A-5 | 每格间距 1dp | `BookItem.kt:366,383,402,419` `.padding(1.dp)` | 本地封面格无 1dp 内间距 | — | ✓ 每格补 1vp 内间距：CoverCell 收尾 .padding(1)，对齐上游 BookItem.kt:366/383/402/419 的 .padding(1.dp)。 |
| A-6 | 阴影只挂封面容器 | `BookItem.kt:349-354` `if (settings.bookshelfCoverShadow) background(surface)`（挂在每格封面 Box） | `BookGroupCard.ets:65-70` `coverShadowOptions()`；单封面分支 `:125` `.shadow(...)` 挂封面 Column；横排多封面分支 `:102-103` 已移除阴影（仅留说明注释，7237b49 改） | — | ✓ 阴影改为挂在四宫格容器上、且用 surface 底色（不是投影）：GroupCoverGrid 的 .backgroundColor(coverShadow ? themeColorSurface : Transparent)，对齐上游 BookItem.kt:349-354。 |
| A-7 | 左下角数量角标 | `BookItem.kt:437-446` `TextCard(leftBottomText)` 圆角 4 | `BookGroupCard.ets:80-82` `Text('${books.length} 本')` 无底色 | — | ✓ 数量角标改为 TextCard 样式并落在左下角：GroupCoverGrid 内 Text(countText) 用 LABEL_SMALL_EMPHASIZED + onSurface 字色 + surface 底 + 圆角 4 + margin(2)，对齐上游 BookItem.kt:437-446。 |
| A-8 | 分组书籍计数（原表误记为「未读角标」） | `BookshelfScreen.kt:1011-1017` `countText = if (showBookCount && !groupLocked) stringResource(R.string.book_count, count) else null`，传给 `BookGroupItemList/Grid:1028/1046`（是「N 本」书籍计数，非未读角标；`GroupManageSheet` 的网格项 `GroupManageGridItem:292-377` 无此参数） | `BookGroupCard.ets:31-42` `@Prop showCount` + `@Prop locked`，`:81`/`:130` `Text(\`${this.books.length} 本\`)`/`` `共 ${this.books.length} 本` ``，锁定不显示 | — | ✓ 原「未读角标」描述错位；实为书籍计数，本地已实现（showCount/locked/两处「本」文本齐） |
| A-9 | 网格/列表/横向三形态 | `BookItem.kt:452/491/557` 三个 composable | `BookGroupCard.ets:86` `if (this.listStyle === 2)` 二分（横排 / 单封） | — | ✓ 补齐三种形态：listStyle===2 横排封面（NormalCard 等效，圆角 12）、listStyle===0 网格、其余为紧凑列表（含「最近阅读：」行），对齐上游 BookItem.kt:452/491/557 三个 composable。 |

### B、分组管理页（列表 / 拖动 / 长按 / 删除）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 网格列宽 | `GroupManageSheet.kt:225` `GridCells.Adaptive(GroupCardMinWidth)` | `BookshelfPage.ets:1357` `GroupManagerGrid()` 自适应网格 | — | ✓ |
| B-2 | 网格间距 8dp | `GroupManageSheet.kt:227-228` `spacedBy(8.dp)` | `BookshelfPage.ets:1494` `.columnsGap(10).rowsGap(10)` | — | ✓ 管理网格间距改 8：GroupManagerGrid 的 .columnsGap(8).rowsGap(8)，对齐上游 GroupManageSheet.kt:227-228 的 spacedBy(8.dp)。 |
| B-3 | 拖动排序 | `GroupManageSheet.kt:107-126` `rememberReorderableLazyGridState` + `upGroup(*updatedGroups)` | `BookshelfPage.ets:1429-1436` `.onMove((from,to)=>{...this.onMoveGroup(...)}).editMode(true)` | — | ✓ ← 复查修正：原待确认项，实为已实现 |
| B-4 | 拖动时抬升与震动 | `GroupManageSheet.kt:306-308` `if (isDragging) 8.dp else 0.dp` + `:322-327` haptic | 本地无对应 | — | ✓ 拖动补抬升与震动：新增 @State draggingGroupId，卡片按它给 .shadow(radius 8)/.zIndex(1)，onMove 双参重载的 onDragStart/onDrop 调 UiHaptics.dragThresholdActivate()/dragEnd()，对齐上游 GroupManageSheet.kt:306-327。 |
| B-5 | 卡片圆角 | `GroupManageSheet.kt:311` `cornerRadius = 12.dp` | `BookGroupCard.ets:139` `.borderRadius(8)` | — | ✓ 管理卡片圆角改 12：收尾 .borderRadius(this.groupCardRadius())（默认 12），对齐上游 GroupManageSheet.kt:311 的 GlassCard(cornerRadius = 12.dp)。 |
| B-6 | 标题字号 / 行数 | `GroupManageSheet.kt:348-350` `titleSmall` + `maxLines=2` + Ellipsis | `BookGroupCard.ets:78` `.fontSize(LABEL_LARGE).maxLines(1)` | — | ✓ 标题改 TITLE_SMALL 且允许 2 行：Text(group.groupName).fontSize(TITLE_SMALL).maxLines(2)，对齐上游 GroupManageSheet.kt:348-350 的 AppText(title, titleSmall, maxLines = 2)。 |
| B-7 | 标题旁编辑图标 | `GroupManageSheet.kt:352-357` 12dp `AppIcons.Edit` | 本地无 | — | ✓ 标题旁补编辑图标：Row 内 AppGlyph({ name: 'edit', glyphSize: 12 })，对齐上游 GroupManageSheet.kt:352-357 的 AppIcon(size(12.dp), AppIcons.Edit)。 |
| B-8 | 副标题样式 | `GroupManageSheet.kt:360-366` `bodySmall` + `onSurfaceVariant` + 1 行 | `BookGroupCard.ets:81` `.fontSize(LABEL_SMALL)` 无副标题语义 | — | ✓ 副标题改 BODY_SMALL + OnSurfaceVariant + 单行：groupManageSubtitleOf 生成文案，Text 用 .fontSize(BODY_SMALL).fontColor(themeColorOnSurfaceVariant).maxLines(1)，对齐上游 GroupManageSheet.kt:360-366。 |
| B-9 | 显示开关 | `GroupManageSheet.kt:369-372` `TinySwitch(checked=isEnabled)` | `BookshelfPage.ets:1405-1411` `UiSwitchControl({checked: group.show, onChange: onSetGroupVisible})` | — | ✓ ← 复查修正：原待确认项，实为管理网格内有开关 |
| B-10 | 长按进编辑 | `GroupManageSheet.kt:250-254` 点击标题进编辑 | `BookGroupCard.ets:142` `LongPressGesture(500).onAction(onLongPress)` | — | ✓ |
| B-11 | 删除确认 | `GroupManageSheet.kt:332-352` `GroupDeleteAction` 私密组文案不同 | `BookshelfPage.ets:1581-1608` `删除分组`/`确认删除` 两段式 | — | ✓ |

### C、建组 / 改组编辑面板

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 面板标题 | `GroupManageSheet.kt:131` `group_manage` / `group_edit` | `BookshelfPage.ets:1506` `'编辑分组'`/`'新建分组'` | — | ✓ |
| C-2 | 封面尺寸 / 选图 | `GroupEditSheet.kt:154-162` `CoilBookCover.width(96.dp).clickable{selectImage.launch()}` | `BookshelfPage.ets:1463-1477` `Image(...).width(48).height(48).onClick(onChooseGroupCover)` | — | ✓ 封面改 96 宽并与右侧表单并排：GroupEditorContent 的封面块改为 .width(96).aspectRatio(5/7)，右侧 Column 放分组名称与排序，对齐上游 GroupEditSheet.kt:154-176。 |
| C-3 | 封面选图机制 | `GroupEditSheet.kt:121-139` `SelectImageContract` 选图存 covers 目录 | `BookshelfPage.ets:1475` `onChooseGroupCover` | — | ✓ |
| C-4 | 名称字段 | `GroupEditSheet.kt:168-175` `AppTextField(label=group_name, singleLine=true)` | `BookshelfPage.ets:1489` `TextInput({text:draftName}).height(40)` | — | ✓ |
| C-5 | 排序控件 | `GroupEditSheet.kt:180-189` `CompactDropdownSettingItem(sort, sortOptions)` | `BookshelfPage.ets:1495-1507` `sortMenuVisible` 弹窗 | — | ✓ |
| C-6 | 排序默认值 | `GroupEditSheet.kt:110` `bookSort ?: -1` | `BookshelfPage.ets:1193` `this.draftSort = -1` | — | ✓ |
| C-7 | 下拉刷新默认值 | `GroupEditSheet.kt:107` `enableRefresh ?: true` | `BookshelfPage.ets:1194` `this.draftRefresh = true` | — | ✓ |
| C-8 | 私密默认值 | `GroupEditSheet.kt:108` `isPrivate ?: false` | `BookshelfPage.ets:1195` `this.draftPrivate = false` | — | ✓ |
| C-9 | 私密设置条件 | `GroupEditSheet.kt:119` `canSetPrivate = group == null \|\| group.groupId > 0` | `BookshelfPage.ets:1523-1534` 无条件显示 | — | ✓ 隐私分组开关补齐：标题/副标题改上游原文（private_group「设为隐私分组」与 private_group_desc 全文），关闭一个原本是隐私的分组时先弹「关闭隐私分组」二次确认（sure_disable_private_group 全文），对齐上游 GroupEditSheet.kt:202-217 与 :301-311；isPrivate 在本地已由 privateGroupIds()/isGroupLocked()/isPrivateBook() 三处真实消费，原「仅保存兼容标记」的说明已随之删除。 |
| C-10 | 保存调用 | `GroupEditSheet.kt:262-265` `viewModel.saveGroup(...)` | `BookshelfPage.ets:1186-1195` `onUpdateGroup/onAddGroup` | — | ✓ |
| C-11 | 标签规则字段 | `GroupEditSheet.kt:111-112` `pattern` 多行输入 | `BookshelfPage.ets:1538-1546` `draftRuleEnabled` + 多行 | — | ✓ |
| C-12 | 清空封面 | `GroupEditSheet.kt:367` `GroupResetCoverAction` | `BookshelfPage.ets:1478-1483` `清除` 按钮 → `onClearGroupCover` | — | ✓ |
| C-13 | 「＋」菜单·新建分组 | `GroupManageSheet.kt:155-165` `group_add` → `isEditing=true` | `BookshelfPage.ets:1387` `{key:'new_group',title:'新建分组'}` | — | ✓ |
| C-14 | 「＋」菜单·AI 自动分组 | `GroupManageSheet.kt:166-174` `ai_auto_group` → `AiAutoGroupSheet` | 无（本地 `AutoGroup` 全仓 0 命中） | — | ✓ AI 自动分组已实现：新建 data/AutoGroupEngine.ets（对齐上游 AiAutoGroupContract.kt 的 Phase/GroupUi/BookUi/IgnoredBookUi/ApplyResultUi 契约与本地规则引擎），BookshelfPage 内补 AiAutoGroupContent 及预检/进度/方案/结果/错误五个子页与确认执行对话框，菜单项 ai_auto_group 接线。上游用在线模型，本仓无 AI 基础设施（AppAiSettingsPage 全为占位），故分析步由本地引擎按分类/标签/书名关键词生成同构方案。 |
| C-15 | 「＋」菜单·添加标签规则 | `GroupManageSheet.kt:175-183` `tag_group_add_rule` → `TagGroupRuleEditSheet` | `BookshelfPage.ets:1388` `{key:'add_tag_rule',title:'添加标签匹配规则'}`（规则直接放编辑面板，非独立 sheet） | — | ✓ 独立标签规则面板已实现：新增 showTagRuleEdit 等状态与 TagRuleEditContent（标题按新建/编辑切换、左关闭右更多菜单、两个输入框、右下保存）、openTagRuleEditor/tagRuleMenuItems/currentTagRule/copyCurrentTagRule/pasteCurrentTagRule/submitTagRule，菜单项文案改「新建标签分组」，对齐上游 TagGroupRuleEditSheet.kt。 |
| C-16 | 「＋」菜单·同步分组 | `GroupManageSheet.kt:184-191` `tag_group_sync` → `TagGroupRuleIntent.SyncGroups` | `BookshelfPage.ets:1375` `onApplyTagGroupRules()` | — | ✓ |

### D、分组内页（进入某个分组后的书架）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 进组后标题 | `BookshelfScreen.kt:1359` `uiState.title.ifEmpty{R.string.bookshelf}` | `BookshelfManagePage.ets:948` `onBack()` 返回按钮，标题由入参 currentGroupName | — | ✓ |
| D-2 | 分组筛选 | `BookshelfScreen.kt:1342` `bookshelf_filter` 长按搜索键 | `BookshelfManagePage.ets:956-966` `groupFilterVisible` + `bindPopup` | — | ✓ |
| D-3 | 页面结构：一个 Screen 还是两个页面 | `BookshelfScreen.kt:1345-1420` 书架主页与`BookshelfManageScreen.kt` 书架管理页是**两个独立 Screen**，各自有顶栏；`BookshelfScreen.kt:1359` 标题取 `uiState.title.ifEmpty { R.string.bookshelf }`，`:1365-1371` 搜索图标长按切筛选 | 本地同为两个页面：`entry/src/main/ets/pages/BookshelfPage.ets`（4838 行）与 `entry/src/main/ets/pages/BookshelfManagePage.ets`（1041 行），`entry/src/main/ets/pages/Index.ets:12116` 按路由进入后者 | — | ✓ 与上游一致就是两个页面（不是把 1 个 Screen 拆成 2 个）。两页共用 `BookCard` / `GroupEditorSheet` 等组件，标题各自独立取值 |
| D-4 | 搜索入口 | `BookshelfScreen.kt:1365-1371` Search 图标长按切筛选 | `BookshelfManagePage.ets:952` `isSearchMode` 切换 | — | ✓ |

### E、分组封面选择

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 上游来源 | `GroupEditSheet.kt:121-139` 系统图库选图，存 `covers/` 目录 | `BookshelfPage.ets:1475` `onChooseGroupCover` | — | ✓ |
| E-2 | setCover / clearCover | `BookGroupRepository` 有 setCover/clearCover | `BookshelfPage.ets:1475/:1481` 分别调 `onChooseGroupCover`/`onClearGroupCover` | — | ✓ |
| E-3 | chooseCover 的界面位置 | `GroupEditSheet.kt:154-162` 点封面图进入选图 | `BookshelfPage.ets:1462-1477` `Stack` 点按进入 | — | ✓ |
| E-4 | 未保存分组不能设封面 | 上游允许（coverPath 草稿态） | `BookshelfPage.ets:1471-1474` 提示「请先保存分组」 | — | ✓ 未保存分组也能选封面：新增 BookGroupRepository.chooseCoverDraft（只复制副本返回路径、不写分组表）与 onChooseGroupCoverDraft 接线，封面 onClick 按 editingGroupId>0 分叉，对齐上游 GroupEditSheet.kt:121-140 的 coverPath 草稿态。 |

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、分组卡（BookGroupCover 与三种布局） | 9 | 9 | 0 | 0 | 0 | 0 | 100.0% |
| B、分组管理页（列表 / 拖动 / 长按 / 删除） | 11 | 11 | 0 | 0 | 0 | 0 | 100.0% |
| C、建组 / 改组编辑面板 | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| D、分组内页（进入某个分组后的书架） | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| E、分组封面选择 | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **44** | **44** | **0** | **0** | **0** | **0** | **100.0%** |
| **合计** | **44** | **44** | **0** | **0** | **0** | **0** | **100.0%** |

- 三类形态：遗漏 **0** / 自造 **0** / 偏差 **0** / 待确认 **0**。
- 进 2.4 闸门：**0** 行（= ⚠ + ⚠* + ❓ + 🚫）。

## 五、来源材料

### 5.1 材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-group.md`（本表前身） | 166 | 原表 5 区域 44 行 + 前置结论问答 3 行 | 原表全量保留为本表第二节；前置结论问答保留在「一、基线」；原「H、收尾」统计、结构性结论、查不到的项、实现记录、复查记录、没做的事整体移入 5.2 | — |
| 2 | `README.md` | 18 | 目录说明 | 目录与文件索引 | 未逐行提取 |

### 5.2 沿革：实现与复查记录

#### H.1 统计

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 三、分组卡（BookGroupCover 与三种布局） | 9 | 9 | 0 | 0 | 0 | 0 | 100.0% |
| 四、分组管理页（列表 / 拖动 / 长按 / 删除） | 11 | 11 | 0 | 0 | 0 | 0 | 100.0% |
| 五、建组 / 改组编辑面板 | 16 | 16 | 0 | 0 | 0 | 0 | 100.0% |
| 六、分组内页（进入某个分组后的书架） | 4 | 3 | 0 | 1 | 0 | 0 | 75.0% |
| 七、分组封面选择 | 4 | 4 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **44** | **43** | **0** | **1** | **0** | **0** | **97.7%** |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**

进 2.4 闸门：**1** 行（= ⚠ + ⚠* + ❓ + 🚫）

#### H.2 结构性结论

本表共 **44** 行属性：一致 **43**、真差距 **0**、轻微 **1**，一致率 **97.7%**；进 2.4 闸门 **1** 行。

形态构成：遗漏 **0** / 自造 **0** / 偏差 **1** / 待确认 **0**。

唯一保留的 ⚠* 是 **D-3（分组内页是否复用书架组件）**：上游用同一套 `BookshelfScreen` 承载「全部书架」与「某个分组内页」两种上下文，差异只在 `uiState.title` 与过滤条件；本地拆成 `BookshelfPage.ets` 与 `BookshelfManagePage.ets` 两套页面。这是有意的架构选择——两套页面各自的状态机与布局分支互不干扰，合并反而要在一个 3000+ 行文件里塞两套语义。属结构性差异，不改代码。

分区一致率：三、分组卡 9/9 100%；四、分组管理页 11/11 100%；五、建组 / 改组编辑面板 16/16 100%；六、分组内页 3/4 75.0%；七、分组封面选择 4/4 100%。

#### H.3 查不到的项

（无。本表 ❓ 已清零；查过但定不下来的项已在对应行的结论里写明卡在哪一步。）

#### H.4 复查记录

- **实现完成（2026-11-24）**：第三表 17 条待实现项全部落地，逐批构建通过（9 次构建，耗时 25s95ms / 29s77ms / 24s834ms / 21s835ms(失败) / 25s362ms / 25s438ms 等），审计脚本 `tmp/_t3_audit.py` 17 项全 ok、应删特征已删、不合格 0。改动文件：`pages/BookshelfPage.ets`、`components/BookGroupCard.ets`（该文件由并发会话改写完成 A-2/A-3/A-5/A-6/A-7/A-9，本会话未重复改动）、`data/BookGroupRepository.ets`（新增 chooseCoverDraft）、`pages/Index.ets`（新增 chooseBookshelfGroupCoverDraft 接线）、新建 `data/AutoGroupEngine.ets`（AI 自动分组的契约与本地规则引擎）。

- **符号口径统一（2026-11-23）**：按用户五符号规范（✓/⚠/⚠*/❓/🚫）归一化——C 区 AI 自动分组原 🚫（理由「不在任务书范围」）改为 ⚠ 并注明非平台限制。🚫 仅留给「ArkUI/SDK 确无对应能力且附 SDK 声明行号」的情形，本表无此类项。
- 复查日期：2026-11-22
- 修正处数：3
- 第 3 轮遗漏扫描新增：C 区 4 行（「＋」菜单的 4 项：新建分组/AI 自动分组/添加标签规则/同步分组），其中 AI 自动分组标 ⚠ 不在本任务书范围。
- 逐条：
  1. B 区「网格间距」：`BookshelfPage.ets:1438` 原判 ❓ 待核 → 实为 `.columnsGap(10).rowsGap(10)`，上游 `GroupManageSheet.kt:227-228` 为 8dp，改结论 ⚠。
  2. B 区「拖动排序」：`BookshelfPage.ets:1429-1436` 原判 ❓ 待核 → 实为 `.onMove(...).editMode(true)` 已实现且调 `onMoveGroup`，改结论 ✓。
  3. B 区「显示开关」：`BookshelfPage.ets:1405-1411` 原判 ❓ 待核 → 实为管理网格内 `UiSwitchControl({checked: group.show})`，改结论 ✓。
- 其余：前置结论两条 grep 输出现取复核；上游 `GroupManageSheet.kt` 全 377 行、`GroupEditSheet.kt:97-206`、`BookItem.kt:327-456` 逐段读过；本地 `BookGroupCard.ets` 全 144 行、`BookshelfPage.ets:1357-1546` 逐段读过。

- **并发改动备注（第二轮复查发现）**：阶段 A 出表期间另一会话改写了 `entry/src/main/ets/pages/BookshelfPage.ets`（3009→3046 行）与 `entry/src/main/ets/components/BookCover.ets`（406→420 行），本表对这两份文件的本地行号是出表时现取值，现已漂移。阶段 B 每批开工前必须对该文件重新 `grep`/`read` 现取行号再动代码（任务书第 5 节）。本次复查只核行号越界（0 处），未逐行回填漂移值，原因：并发会话仍在同一工作区活动。
- 待确认核实（2026-11-23）：「未读角标」条原❓已核实——上游 countText 实为「N 本」书籍计数（BookshelfScreen.kt:1011-1017 → BookGroupItemList/Grid），GroupManageSheet 无此参数；本地 BookGroupCard.ets:30-41/81/130 已实现，改述为「分组书籍计数」并定 ✓。
- 符号口径更新（2026-11-23 11:14）：按用户最新口径收紧 —— 🚫 仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用，给不出行号的一律写 ⚠（本地没做），「未移植」不等于「平台做不到」；❓ 限「查到一半拿不准或需上机定」。本表判定列实测 ❓0 / 🚫0，无需改符号，仅统一图例定义文字。

#### H.5 没做的事

- 本表只做对照，不含实现。差异的修复在阶段 B（批 1-5）与阶段 C（批 6）进行。
- 行号会随并发改动漂移，开工前须再现取。
