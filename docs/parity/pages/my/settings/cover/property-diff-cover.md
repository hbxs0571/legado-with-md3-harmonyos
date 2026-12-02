# 封面设置页 · 前后端对照表

> 上游 = 基础包 core（`N:\HarmonyProjects\legado-with-MD3`，源码根 `app/src/main/java/io/legado/app/…`）
> 本地 = legado-with-md3-harmonyos（`N:/HarmonyProjects/legado-with-md3-harmonyos`，源码根 `entry/src/main/ets/…`）
> 基线：上游 `bba5c64` / 本地 `c17a6d33`；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由 `cover-evidence.md`、`cover-impl-evidence.md`、`cover-impl-prompt.md` 汇总，不新增取证

## 〇、读法

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | 是 |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | 是 |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | 是（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，且能给出 SDK 声明文件的缺口行号 | 是 |

三条纪律：

1. **「未移植」不等于「平台做不到」**：上游有、本地没有就是 `⚠`；平台限制只影响怎么实现，不影响有没有差距。给不出 SDK 行号的一律写 `⚠`。
2. **行号是快照值**：开工前 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文**：只写「已实现」不算；本地「没有」要写检索命令与命中数。

本表口径：

- **本地列有两个时点**：`cover-evidence.md` 块 6 是 r330 建表时的本地现状（15 条、相册未接）；`cover-impl-evidence.md` 是 r334 收尾逐条验的 33 行状态（相册等已接）。本表以 r334 为准，格内注明两处来源。
- **r334 已接但材料没给实现行号 / 代码原文的行记 `❓`**（如 D、E 区与 F 区多数），并在结论写明「已接实测，缺代码原文」；这不是新增判断，是材料边界。
- **只搬运三份材料里已有的事实与行号**，不打开源码、不重新取证、不补猜；材料没给行号的写「❓ 原文档未给行号」。

## 一、基线

| 项 | 值 |
| --- | --- |
| 上游（core） | `N:\HarmonyProjects\legado-with-MD3`；commit `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26，`fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)`） |
| 上游源码根 | `app/src/main/java/io/legado/app/…`（`cover-evidence.md:8`） |
| 本地仓库 | `N:/HarmonyProjects/legado-with-md3-harmonyos`；commit `c17a6d33f9c4b08a2fba939fd5b86c7cea5a60e9`（2026-11-04，`docs(readme): 致谢补 wip3l/qingye-reader`） |
| 本地源码根 | `entry/src/main/ets/…`（`cover-evidence.md:8`） |
| 行号体系 | 1 起、含空行；Windows 文件系统大小写不敏感（`cover-evidence.md:9`） |
| 取证设备 | `127.0.0.1:5555`，屏幕物理像素 1280×2832（`cover-impl-evidence.md:7`） |
| 材料时点 | r330 建表（`cover-evidence.md` 块 6，15 条本地现状）/ r334 收尾逐条验（`cover-impl-evidence.md`；HAP 12431014 字节，2026-11-05 17:16） |
| 汇总范围 | 前端 5 区 63 行 + 后端 5 区 53 行 = 116 行；渲染层（`cover-evidence.md` 块 4）与关键词命中数表未并入 |

## 二、前端对照

### A、设置页 18 条（A-1 … A-18）

本区 18 行，对应 `cover-evidence.md:194-371` 的 18 条设置项，逐条列控件类型、绑定字段与结论。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 第 1 项 仅 WiFi（Switch） | `CoverConfigScreen.kt:96-103` `SwitchSettingItem(`；`checked = settings.loadOnlyOnWifi`（L99）；`CoverConfigIntent.SetLoadOnlyOnWifi(value)`（L101） | `AppCoverSettingsPage.ets:58-75`「通用」分组 5 条里无此项（`cover-evidence.md:1471-1475`）；`cover-impl-evidence.md:154` 记 r334 落「字段 + 开关 + 备份键」但状态留「未接」 | 遗漏 | ⚠ 材料记「未接」，完成态不可观察；6.3 的 15 条清单与 §4「开关已落地」口径不一致 |
| A-2 | 第 2 项 封面规则（Clickable） | `CoverConfigScreen.kt:105-109` `ClickableSettingItem(`；`description = stringResource(R.string.cover_rule_summary)`（L107）；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Rule)`（L108） | `AppCoverSettingsPage.ets:59` `onUnavailableAction('封面规则编辑尚未迁移')`（`cover-evidence.md:1471` 快照）；`cover-impl-evidence.md:64` A2 状态「已接」，实测 sheet 顶栏「封面规则 / 恢复默认 / 保存」 | 待确认 | ❓ 已接实测；材料未给 r334 后实现行号与代码原文，不能按六列判一致 |
| A-3 | 第 3 项 总是使用默认封面（Switch） | `CoverConfigScreen.kt:111-118` `SwitchSettingItem(`；`checked = settings.useDefaultCover`（L114）；`CoverConfigIntent.SetUseDefaultCover(value)`（L116） | 6.3 的 15 条清单无此项；`cover-evidence.md:1456` 记本地缺 `useDefaultCover`；`cover-impl-evidence.md:65` A3 状态「已接」，实测打开后书架三本全变纯色底文字封面；`cover-impl-evidence.md:142` 另记上游「默认图 + 文字」共存、本地二分互斥 | 待确认 | ❓ 已接实测但渲染分层与上游不同（F9 降级点）；材料未给 r334 后实现行号 |
| A-4 | 第 4 项 默认封面（Clickable） | `CoverConfigScreen.kt:120-132` `ClickableSettingItem(`；`description = selectedAlbum?.let { ... } ?: stringResource(R.string.cover_album_none)`（L122-130）；`selectedAlbum` 定义于 L72-73；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Album)`（L131） | `AppCoverSettingsPage.ets:60` `onUnavailableAction('默认封面相册选择尚未迁移')`（旧快照）；`cover-impl-evidence.md:66` A4 状态「已接」，实测「选择封面相册」sheet；`:87` B13 记选 AlbumC 后 detail「AlbumC · 日 0 / 夜 0」且重启后保持 | 待确认 | ❓ 已接实测；材料未给 r334 后实现行号与代码原文 |
| A-5 | 第 5 项 显示字体阴影（Switch） | `CoverConfigScreen.kt:134-140` `SwitchSettingItem(`；`checked = settings.showShadow`（L136）；`CoverConfigIntent.SetShowShadow(value)`（L138） | `AppCoverSettingsPage.ets:61-65` `CoverSettingsSwitch` 真回调 `draft.showShadow = value`（`cover-evidence.md:1473`） | — | ✓ 同一开关，取值路径一致 |
| A-6 | 第 6 项 显示字体描边（Switch） | `CoverConfigScreen.kt:142-148` `SwitchSettingItem(`；`checked = settings.showStroke`（L144）；`CoverConfigIntent.SetShowStroke(value)`（L146） | `AppCoverSettingsPage.ets:66-70` `CoverSettingsSwitch` 真回调 `draft.showStroke = value`（`cover-evidence.md:1474`） | — | ✓ 同一开关，取值路径一致 |
| A-7 | 第 7 项 使用默认字体颜色（Switch） | `CoverConfigScreen.kt:150-156` `SwitchSettingItem(`；`checked = settings.useDefaultColor`（L152）；`CoverConfigIntent.SetUseDefaultColor(value)`（L154）；中文标题「使用默认字体颜色」 | `AppCoverSettingsPage.ets:71-75` 标题「使用默认颜色」，真回调 `draft.useDefaultColor = value`（`cover-evidence.md:1475`） | 偏差 | ⚠ 条目标题少「字体」二字（上游中文「使用默认字体颜色」） |
| A-8 | 第 8 项 限制封面比例（Switch） | `CoverConfigScreen.kt:158-165` `SwitchSettingItem(`；`checked = settings.restrictCoverRatio`（L161）；`CoverConfigIntent.SetRestrictCoverRatio(value)`（L163）；`description` 取 `cover_restrict_ratio_summary`（L160） | 6.3 的 15 条清单无此项；`cover-evidence.md:1456` 记本地缺 `restrictCoverRatio`；`cover-impl-evidence.md:67` A8 状态「已接」，实测搜索页封面 `w=245 h=350 ratio=0.700` → 关后 `h=326 ratio=0.752` | 待确认 | ❓ 已接实测；材料未给 r334 后实现行号与代码原文 |
| A-9 | 第 9 项 封面信息方向（Dropdown） | `CoverConfigScreen.kt:169-180` `DropdownListSettingItem(`；`selectedValue = settings.infoOrientation`（L171）；`displayEntries` = `screen_portrait` / `screen_landscape`（L173-174）；`entryValues = arrayOf("0", "1")`（L176）；`CoverConfigIntent.SetInfoOrientation(value)`（L178） | `AppCoverSettingsPage.ets:79-85` `CoverSettingsChoice` 真回调 `draft.infoOrientation = index === 1 ? '1' : '0'`；`options: ['竖向','横向']` | 偏差 | ⚠* 控件由 Dropdown 改为 Choice，取值（0/1）与文案（竖向/横向）一致 |
| A-10 | 第 10 项 网络书籍角标设置（Dropdown） | `CoverConfigScreen.kt:184-197` `DropdownListSettingItem(`；`selectedValue = settings.exploreFilterState.toString()`（L186）；`displayEntries` 四项（L188-191）；`entryValues = arrayOf("0", "1", "2", "3")`（L193）；`CoverConfigIntent.SetExploreFilterState(value.toInt())`（L195） | `AppCoverSettingsPage.ets:86` `onUnavailableAction('网络书籍角标设置尚未迁移')`（旧快照）；`cover-impl-evidence.md:155` 记 r334 落「字段 + 四档 Choice + 备份键」但状态留「未接」，发现页为示范数据 | 遗漏 | ⚠ 有字段与控件但状态「未接」，完成态不可观察 |
| A-11 | 第 11 项 正文色（日间，Clickable + 色块） | `CoverConfigScreen.kt:201-220` `ClickableSettingItem(`；`option = "#${Integer.toHexString(settings.textColor).uppercase()}"`（L203）；色块 `Color(settings.textColor)`（L216）；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.Text))`（L205-209） | `AppCoverSettingsPage.ets:90-94` `CoverSettingsColor` 真回调 `draft.textColor = color`；`disabled: this.settings.useDefaultColor`；`:238-250` `nextColor()` 循环取下一色、色块 26×26 | 偏差 | ⚠ 上游开 `ColorPickerSheet`（`CoverConfigScreen.kt:357-371`），本地点色块循环换色，取值交互不同 |
| A-12 | 第 12 项 阴影色（日间，Clickable + 色块） | `CoverConfigScreen.kt:222-241` `ClickableSettingItem(`；`option = "#${Integer.toHexString(settings.shadowColor).uppercase()}"`（L224）；色块 `Color(settings.shadowColor)`（L237）；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.Shadow))`（L226-230） | `AppCoverSettingsPage.ets:95-99` `CoverSettingsColor` 真回调 `draft.shadowColor = color`；`disabled: !this.settings.showShadow` | 偏差 | ⚠ 颜色选择方式同上；本地多一层 `showShadow` 门控 |
| A-13 | 第 13 项 显示书名（日间，Switch） | `CoverConfigScreen.kt:243-250` `SwitchSettingItem(`；`checked = settings.showName`（L246）；`CoverConfigIntent.SetShowName(value)`（L248）；`description` 取 `cover_show_name_summary`（L245） | `AppCoverSettingsPage.ets:100-103` 真回调 `draft.showName = value`（`cover-evidence.md:1480`） | — | ✓ 同一开关，取值路径一致 |
| A-14 | 第 14 项 显示作者（日间，Switch） | `CoverConfigScreen.kt:252-260` `SwitchSettingItem(`；`checked = settings.showAuthor`（L255）；`enabled = settings.showName`（L256）；`CoverConfigIntent.SetShowAuthor(value)`（L258） | `AppCoverSettingsPage.ets:104-108` 真回调 `draft.showAuthor = value`；`detail: '关闭书名显示时不生效'` | 偏差 | ⚠* 本地只写 detail 提示，材料未见 `enabled` 门控 |
| A-15 | 第 15 项 正文色（夜间，Clickable + 色块） | `CoverConfigScreen.kt:264-283` `ClickableSettingItem(`；`option = "#${Integer.toHexString(settings.textColorDark).uppercase()}"`（L266）；色块 `Color(settings.textColorDark)`（L279）；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.TextDark))`（L268-272） | `AppCoverSettingsPage.ets:112-116` `CoverSettingsColor` 真回调 `draft.textColorDark = color`；`disabled: this.settings.useDefaultColor` | 偏差 | ⚠ 颜色选择方式同 A-11（色块循环，无 ColorPickerSheet） |
| A-16 | 第 16 项 阴影色（夜间，Clickable + 色块） | `CoverConfigScreen.kt:285-304` `ClickableSettingItem(`；`option = "#${Integer.toHexString(settings.shadowColorDark).uppercase()}"`（L287）；色块 `Color(settings.shadowColorDark)`（L300）；`CoverConfigIntent.ShowSheet(CoverConfigSheet.Color(CoverColorField.ShadowDark))`（L289-293） | `AppCoverSettingsPage.ets:117-121` `CoverSettingsColor` 真回调 `draft.shadowColorDark = color`；`disabled: !this.settings.showShadow` | 偏差 | ⚠ 颜色选择方式同 A-12 |
| A-17 | 第 17 项 显示书名（夜间，Switch） | `CoverConfigScreen.kt:306-313` `SwitchSettingItem(`；`checked = settings.showNameDark`（L309）；`CoverConfigIntent.SetShowNameDark(value)`（L311） | `AppCoverSettingsPage.ets:122-125` 真回调 `draft.showNameDark = value`（`cover-evidence.md:1484`） | — | ✓ 同一开关，取值路径一致 |
| A-18 | 第 18 项 显示作者（夜间，Switch） | `CoverConfigScreen.kt:315-323` `SwitchSettingItem(`；`checked = settings.showAuthorDark`（L318）；`enabled = settings.showNameDark`（L319）；`CoverConfigIntent.SetShowAuthorDark(value)`（L321） | `AppCoverSettingsPage.ets:126-130` 真回调 `draft.showAuthorDark = value`；`detail: '关闭书名显示时不生效'` | 偏差 | ⚠* 本地只写 detail 提示，材料未见 `enabled` 门控 |

### B、分组标题与页面骨架（B-1 … B-11）

本区 11 行，覆盖顶栏标题、5 个分组标题与页面骨架容器。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 页面顶栏标题（R.string.cover_config） | `CoverConfigScreen.kt:78-84` `GlassMediumFlexibleTopAppBar(`；`title = stringResource(R.string.cover_config)`（L79）；中文「封面设置」（values-zh-rCN/strings.xml:1240）、英文「Cover Config」（values/strings.xml:1279） | `AppCoverSettingsPage.ets:54` `CollapsingSettingsHeader`；材料只给组件名，未给标题字面文本（`cover-evidence.md:1447`） | 待确认 | ❓ 标题字面未取证；材料按「未查到」登记 |
| B-2 | 分组 G1：第 1–8 条，调用处未传 title | `CoverConfigScreen.kt:95` `SplicedColumnGroup {`（未传 title，块 95-166）；`SplicedColumnGroup.kt:44` `title: String = ""`；`:82` `if (title.isNotEmpty())` → 不渲染标题 | `AppCoverSettingsPage.ets:58` `CoverSettingsSection` 分组标题「通用」，组内 5 条（6.3 第 1–5 条） | 偏差 | ⚠ 上游该组不渲染标题，本地有「通用」标题；组内条数也不同（上游 8 条、本地 5 条） |
| B-3 | 分组 G2：第 9 条，调用处未传 title | `CoverConfigScreen.kt:168` `SplicedColumnGroup {`（未传 title，块 168-181）→ 取组件默认空串、不渲染标题（`SplicedColumnGroup.kt:44`、`:82`） | 无独立分组；「封面信息方向」在 `AppCoverSettingsPage.ets:79-85` 的「书架显示」分组内（6.3 第 6 条） | 偏差 | ⚠ 分组结构与上游不同（上游独立无标题组，本地并入「书架显示」） |
| B-4 | 分组 G3：第 10 条，带标题 | `CoverConfigScreen.kt:183` `SplicedColumnGroup(`；`title = stringResource(R.string.network_book_badge_setting)`（同行）；中文「网络书籍角标设置」（values-zh-rCN:2047）、英文「Network Book Badge」（values:2105） | `AppCoverSettingsPage.ets:78`「书架显示」分组内的 `:86` 条目（6.3 第 7 条）；无独立分组标题 | 偏差 | ⚠ 上游有「网络书籍角标设置」分组标题，本地无 |
| B-5 | 分组 G4：白天·第 11–14 条 | `CoverConfigScreen.kt:200` `SplicedColumnGroup(`（块 200-261）；`title = stringResource(R.string.day)`；中文「白天」（values-zh-rCN:995）、英文「Day」（values:1025） | `AppCoverSettingsPage.ets:89` 分组标题「日间封面」，组内 4 条（6.3 第 8–11 条） | 偏差 | ⚠* 分组标题文案不同（白天／日间封面），组内同为 4 条 |
| B-6 | 分组 G5：夜间·第 15–18 条 | `CoverConfigScreen.kt:263` `SplicedColumnGroup(`（块 263-325）；`title = stringResource(R.string.night)`；中文「夜间」（values-zh-rCN:1000）、英文「Night」（values:1030） | `AppCoverSettingsPage.ets:111` 分组标题「夜间封面」，组内 4 条（6.3 第 12–15 条） | 偏差 | ⚠* 分组标题文案不同（夜间／夜间封面） |
| B-7 | 页面骨架：顶栏容器与返回 | `CoverConfigScreen.kt:75-86` `AppScaffold(`；`:78-84` `GlassMediumFlexibleTopAppBar(`；`:82` `TopBarNavigationButton(`、`onClick = onBackClick` | `AppCoverSettingsPage.ets:54` `CollapsingSettingsHeader`；材料未给本地返回控件行 | 偏差 | ⚠* 顶栏容器与返回控件形态不同（材料只给组件名，未给参数原文） |
| B-8 | 页面骨架：内容容器与内边距 | `CoverConfigScreen.kt:87-93` `LazyColumn(`；`contentPadding = adaptiveContentPadding(top = ..., bottom = 120.dp)`（L89-92） | `AppCoverSettingsPage.ets:56` `Scroll`，`:135`、`:31-37` 的 `onScroll` → `updateHeader()` | 偏差 | ⚠* 列表容器由 LazyColumn 改为 Scroll；材料未给本地底部留白值 |
| B-9 | 规则 sheet 的挂载 | `CoverConfigScreen.kt:329-334` `CoverRuleConfigSheet(`；`show = state.activeSheet == CoverConfigSheet.Rule`（L330）；`state = state.rule`（L331）；sheet 本体 `CoverRuleConfigSheet.kt:31-53` `AppModalBottomSheet` | 旧快照 `AppCoverSettingsPage.ets:59` `onUnavailableAction('封面规则编辑尚未迁移')`；`cover-impl-evidence.md:95` C1「已接」，截图 `c87-a2-rule-sheet.png` | 待确认 | ❓ 已接实测；材料未给 r334 后挂载行号与代码原文 |
| B-10 | 相册选择 sheet 的挂载 | `CoverConfigScreen.kt:336-345` 外层 `if (state.activeSheet == CoverConfigSheet.Album)`；`CoverAlbumSelectSheet(`（:337）；`onSelect = { onIntent(CoverConfigIntent.SelectAlbum(it)) }`（:340）；`onManage` → `onNavigateToCoverAlbums()`（:343） | 旧快照 `AppCoverSettingsPage.ets:60` `onUnavailableAction('默认封面相册选择尚未迁移')`；`cover-impl-evidence.md:89` A4「已接」，截图 `c89-a4-album-select.png` | 待确认 | ❓ 已接实测；材料未给 r334 后挂载行号与 onManage 行 |
| B-11 | 颜色选择 sheet 的挂载 | `CoverConfigScreen.kt:357-371` `ColorPickerSheet(`；`:349` `(state.activeSheet as? CoverConfigSheet.Color)?.field?.let { field -> ... }`；`initialColor = when (field)`（L350-355） | 无 `ColorPickerSheet`；色块点击走 `nextColor()` 循环取下一色（`AppCoverSettingsPage.ets:238-250`，6.3 补充） | 遗漏 | ⚠ 本地无该 sheet，A-11/A-12/A-15/A-16 的颜色交互差异均由它引起 |

### C、文案对照（C-1 … C-16）

本区 16 行，按描述 / 下拉项 / 分组标题 / 专辑文案取对照；18 条设置项标题已在 A 区，不重复。完整 R.string 表见 5.2.5。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 描述：仅在 WiFi 下加载网络封面 | `R.string.only_wifi_summary`：中文「仅在 WiFi 下加载网络封面」（values-zh-rCN/strings.xml:1330）、英文「Load network cover only under wifi」（values/strings.xml:1388）；挂在 `CoverConfigScreen.kt:98` | 6.3 的 15 条无「仅 WiFi」条目，故无对应描述（`AppCoverSettingsPage.ets:58-75`） | 遗漏 | ⚠ 本地无该条目，描述文案随之缺失 |
| C-2 | 描述：封面规则用途 | `R.string.cover_rule_summary`：中文「进入详情页时使用封面规则重新获取封面」（values-zh-rCN:1334）、英文（values:1392）；挂在 `CoverConfigScreen.kt:107` | 旧快照 `:59` 的 action 未写 description；r334 已接（impl `:64`），sheet 内文案未取证 | 待确认 | ❓ 已接实测；材料未给本地描述字面 |
| C-3 | 描述：总是显示默认封面 | `R.string.use_default_cover_s`：中文「总是显示默认封面（不显示网络封面）」（values-zh-rCN:1176）、英文（values:1207）；挂在 `CoverConfigScreen.kt:113` | 6.3 无该条目（`AppCoverSettingsPage.ets:58-75`）；字段与开关由 r334 落地但状态「未接」（impl `:154`） | 遗漏 | ⚠ 本地无该条目，描述缺失 |
| C-4 | 描述：限制封面比例 | `R.string.cover_restrict_ratio_summary`：中文「开启时封面固定 5:7 显示；关闭后搜索、发现与书籍详情页封面按原图宽高比自适应」（values-zh-rCN:2004）、英文（values:2061）；挂在 `CoverConfigScreen.kt:160` | r334 A8「已接」（impl `:93`），实测开关生效；描述字面未取证 | 待确认 | ❓ 已接实测；材料未给本地描述字面 |
| C-5 | 描述：相册日/夜计数 | `R.string.cover_album_day_night_count`：中文「日间 %1$d · 夜间 %2$d」（values-zh-rCN:2748）、英文「Light %1$d · Dark %2$d」（values:2752）；挂在 `CoverConfigScreen.kt:125` | 实测「日 0 / 夜 1」（`cover-impl-evidence.md:76` B2，截图 `c118-b2-select-item.png`） | 偏差 | ⚠* 句式不同（上游「日间 · 夜间」，本地「日 / 夜」） |
| C-6 | 描述：无相册项的回落 | `R.string.cover_album_none`：中文「应用内置封面」（values-zh-rCN:2737）、英文「Built-in default cover」（values:2741）；挂在 `CoverConfigScreen.kt:130` | 实测「不使用相册，回落到随机默认封面」（`cover-impl-evidence.md:75` B1，截图 `c89-a4-album-select.png`） | 偏差 | ⚠ 文案不同且语义扩展（上游内置封面，本地随机默认封面） |
| C-7 | 描述：封面上显示书名 | `R.string.cover_show_name_summary`：中文「封面上显示书名」（values-zh-rCN:1243）、英文（values:1282）；挂在 `CoverConfigScreen.kt:245`、`:308` | 6.3 未见描述行；`AppCoverSettingsPage.ets:100-103`、`:122-125` 只有开关 | 待确认 | ❓ 材料未给本地描述或「无」结论 |
| C-8 | 描述：封面上显示作者 | `R.string.cover_show_author_summary`：中文「封面上显示作者」（values-zh-rCN:1245）、英文（values:1284）；挂在 `CoverConfigScreen.kt:254`、`:317` | `AppCoverSettingsPage.ets:104-108`、`:126-130` 的 `detail: '关闭书名显示时不生效'` | 偏差 | ⚠ 本地用另一句作 detail，与上游描述不同 |
| C-9 | 下拉项：竖向 / 横向 | `R.string.screen_portrait`「竖向」（values-zh-rCN:182）、`screen_landscape`「横向」（:181）；`CoverConfigScreen.kt:173-174` | `AppCoverSettingsPage.ets:79-85` `options: ['竖向','横向']` | — | ✓ 两项文案一致 |
| C-10 | 下拉项：角标四档（1/4） | `R.string.filter_show_all`「全部显示」（values-zh-rCN:2048）、英文「Show All」（values:2106）；`CoverConfigScreen.kt:188` | 6.3 未给四档文案；r334 已落四档 Choice（impl `:155`），发现页为示范数据 | 待确认 | ❓ 已接实测；材料未给本地四档文案 |
| C-11 | 下拉项：角标四档（2/4） | `R.string.filter_hide_in_shelf`「隐藏已在书架的同源书籍」（values-zh-rCN:2049）、英文（values:2107）；`CoverConfigScreen.kt:189` | 同上，未给本地文案 | 待确认 | ❓ 同上 |
| C-12 | 下拉项：角标四档（3/4） | `R.string.filter_hide_same_name_author`「隐藏已在书架的非同源书籍」（values-zh-rCN:2050）、英文（values:2108）；`CoverConfigScreen.kt:190` | 同上，未给本地文案 | 待确认 | ❓ 同上 |
| C-13 | 下拉项：角标四档（4/4） | `R.string.filter_show_not_in_shelf_only`「只显示不在书架的书籍」（values-zh-rCN:2051）、英文（values:2109）；`CoverConfigScreen.kt:191` | 同上，未给本地文案 | 待确认 | ❓ 同上 |
| C-14 | 标题：正文（日/夜两组共用） | `R.string.text_color`「正文」（values-zh-rCN:774）、英文「Text Color」（values:804）；`CoverConfigScreen.kt:202`、`:265` | `AppCoverSettingsPage.ets:90-94`、`:112-116` 标题「文字颜色」（6.3 第 8/12 条） | 偏差 | ⚠ 标题文案不同（正文／文字颜色） |
| C-15 | 标题：阴影（日/夜两组共用） | `R.string.text_shadow_color`「阴影」（values-zh-rCN:1938）、英文「Shadow」（values:1993）；`CoverConfigScreen.kt:223`、`:286` | `AppCoverSettingsPage.ets:95-99`、`:117-121` 标题「文字阴影颜色」 | 偏差 | ⚠ 标题文案不同（阴影／文字阴影颜色） |
| C-16 | 标题：使用默认字体颜色 | `R.string.default_color`「使用默认字体颜色」（values-zh-rCN:2002）、英文「Use Default Font Color」（values:2059）；`CoverConfigScreen.kt:151` | `AppCoverSettingsPage.ets:71-75` 标题「使用默认颜色」（6.3 第 5 条） | 偏差 | ⚠ 标题少「字体」二字（与 A-7 同一处，本行只记文案） |

### D、相册管理界面（D-1 … D-12）

本区 12 行，对应 `cover-impl-evidence.md` B 块相册 UI 的 B1–B10、B14。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 选择弹层「无」项（B1） | `CoverAlbumSelectSheet.kt:61-71` 固定首项：`name = stringResource(R.string.cover_album_none)`、`imagePath = null`、`lightImageCount = null`、`darkImageCount = null`、`selected = selectedId == null`（:66）、`onClick` → `onSelect(null)` | `cover-impl-evidence.md:75` B1 新状态「已接」；实测「不使用相册，回落到随机默认封面」+ 右侧蓝勾，截图 `c89-a4-album-select.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-2 | 弹层相册条目（B2） | `CoverAlbumSelectSheet.kt:72-85` `state.albums.forEach` 渲染各相册、`onSelect(album.id)`；计数文案 `:77-78`、`:143-152` | `cover-impl-evidence.md:76` B2「已接」；实测缩略图 + 名称 +「日 0 / 夜 1」+ 选中勾，截图 `c118-b2-select-item.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-3 | 新建相册对话框（B3） | `CoverAlbumManageScreen.kt:383-418` `CoverAlbumDialogs(`；`:420-449` `CoverAlbumNameDialog`（`:435` `if (name.isNotBlank()) onSave(name)`）；`CoverAlbumManageViewModel.kt:89-108` `saveName` → `createAlbum`（:96-99） | `cover-impl-evidence.md:77` B3「已接」；实测「新建相册」对话框、输入 `AlbumA` 后卡片出现，截图 `c119-b3-new-dialog.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-4 | 管理页空态（B4） | `CoverAlbumManageScreen.kt:144-166` `if (state.albums.isEmpty())` → 居中 `AppIcon(Icons.Outlined.Collections, size = 48.dp)` + `AppText(cover_album_empty)` | `cover-impl-evidence.md:78` B4「已接」；实测居中文件夹图标 +「暂无相册」，截图 `c120-b4-empty-state.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-5 | 管理页「使用中」标签（B5） | `CoverAlbumManageScreen.kt:275-281` `if (selected)` 追加 `AppText(stringResource(R.string.cover_album_selected))` | `cover-impl-evidence.md:79` B5「已接」；实测蓝色「使用中」+ 行尾铅笔/垃圾桶，截图 `c121-b5-in-use.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-6 | 重命名（B6） | `CoverAlbumManageViewModel.kt:54-57` `RenameClick` → `CoverAlbumDialog.Rename`；`:101-103` 调 `renameAlbum`；对话框复用 `CoverAlbumNameDialog` | `cover-impl-evidence.md:80` B6「已接」；实测「重命名相册」对话框预填当前名，截图 `c122-b6-rename-dialog.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-7 | 删除确认（B7） | `CoverAlbumManageViewModel.kt:59-62` `DeleteClick` → `CoverAlbumDialog.Delete`；`:110-117` `confirmDelete` 调 `deleteAlbum`（:115）；对话框 `CoverAlbumManageScreen.kt:383-418` | `cover-impl-evidence.md:81` B7「已接」；实测弹窗「删除相册「AlbumAAlbumB2」？该相册中的图片也会被删除」，截图 `c123-b7-delete-confirm.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-8 | 编辑器白天/夜间两 tab（B8） | `CoverAlbumManageScreen.kt:306-307` `var selectedTab by remember(album?.id) { mutableIntStateOf(0) }`、`val isDark = selectedTab == 1`；`:320-327` `CardTabRow` 标题 `R.string.day` / `R.string.night` | `cover-impl-evidence.md:82` B8「已接」；实测「白天」/「夜间」两 tab 与高亮切换，截图 `c124-b8-editor.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-9 | 添加图片（B9） | `CoverAlbumManageScreen.kt:80-94` `rememberLauncherForActivityResult(GetMultipleContents())` 回调 → `ImagesSelected`；`:96-108` `SelectImages` → `imagePicker.launch("image/*")`；`CoverAlbumManageViewModel.kt:119-134` `addImages` | `cover-impl-evidence.md:83` B9「已接」；实测夜间 tab 加 2 张图后网格两张并排，截图 `c125-b9-added.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-10 | 删除单图（B10） | `CoverAlbumRepository.kt:189-221` `removeImage`（:200-209 `filterNot { item.id == imageId }`、删文件）；`CoverAlbumManageViewModel.kt:136-140` 转发 | `cover-impl-evidence.md:84` B10「已接」；实测点第一张× 后只剩蓝图，截图 `c126-b10-after.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-11 | 空相册编辑器（B14） | `CoverAlbumManageScreen.kt:328` `images = if (isDark) album?.darkImages.orEmpty() else album?.lightImages.orEmpty()`；`:329-337` `LazyVerticalGrid(columns = GridCells.Fixed(3))` | `cover-impl-evidence.md:88` B14「已接」；实测空相册只有两页签 +「添加图片」(196,1910)，截图 `c124-b8-editor-empty.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| D-12 | 管理页入口（onManage 跳转） | `CoverConfigScreen.kt:341-344` `onManage` → `onNavigateToCoverAlbums()`；`MainNavGraph.kt:147` 导入 `CoverAlbumManageRouteScreen` | `cover-impl-evidence.md:77` B3 从管理页「+」(1161,774) 操作，说明管理页可达；材料未给本地路由行 | 待确认 | ❓ 已接实测；材料未给本地路由行号与代码原文 |

### E、封面规则 sheet（E-1 … E-6）

本区 6 行，对应 `cover-impl-evidence.md` C 块 C1–C5、C7 与常量表 `:141`–`:147`。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 规则 sheet 可打开（C1） | `CoverConfigScreen.kt:329-334` `CoverRuleConfigSheet(`；`CoverRuleConfigSheet.kt:31-53` `AppModalBottomSheet(`、`:34` `title = stringResource(R.string.cover_rule)` | `cover-impl-evidence.md:95` C1「已接」；实测点「封面规则」行弹出 sheet，截图 `c87-a2-rule-sheet.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| E-2 | 启用开关（C2） | `CoverRuleConfigSheet.kt:61-65` `CheckboxItem(checked = state.enabled, onCheckedChange = { onIntent(CoverConfigIntent.SetRuleEnabled(it)) })`（`:63` 绑定、`:64` Intent） | `cover-impl-evidence.md:96` C2「已接」；dump 读 `Toggle:checked=true:click=true@1175,1143` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| E-3 | 搜索 URL 输入（C3） | `CoverRuleConfigSheet.kt:67-72` `AppTextField(value = state.searchUrl, onValueChange = { onIntent(CoverConfigIntent.SetRuleSearchUrl(it)) }, label = stringResource(R.string.search_via_url))` | `cover-impl-evidence.md:97` C3「已接」；实测 TextInput 值为默认 `data:;base64,...`，截图 `c87-a2-rule-sheet.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| E-4 | 规则表达式输入（C4） | `CoverRuleConfigSheet.kt:74-80` `AppTextField(value = state.coverRule, onValueChange = { onIntent(CoverConfigIntent.SetRuleExpression(it)) }, label = stringResource(R.string.cover_rule_edit), minLines = ...)` | `cover-impl-evidence.md:98` C4「已接」；实测 TextArea 显示完整 `@js:` 脚本，截图 `c87-a2-rule-sheet.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| E-5 | 保存空校验（C5） | `CoverConfigViewModel.kt:128-139` `saveRule()`；`:130-133` `if (state.searchUrl.isBlank() \|\| state.coverRule.isBlank()) { _effects.tryEmit(CoverConfigEffect.ShowToast(R.string.cover_rule_...)) }` | `cover-impl-evidence.md:99` C5「已接」；实测 toast「搜索 URL 与规则不能为空」，截图 `c145-c5-empty-toast.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |
| E-6 | 保存后重进保持（C7） | `CoverConfigViewModel.kt:119-126` `loadRule()` → `BookCover.getCoverRule()`；默认规则 `help/DefaultData.kt:88-94`（assets/defaultData/coverRule.json） | `cover-impl-evidence.md:100` C7「已接」；实测重进 sheet 仍为默认规则（非空白），截图 `c147-c7-reopen-default.png` | 待确认 | ❓ 已接实测；材料未给本地实现行号与代码原文 |

## 三、后端对照

### F、相册存储与 albums.json（F-1 … F-13）

本区 13 行，覆盖相册根目录、索引文件结构、文件名规则、原子写与旧格式兼容。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 相册根目录与索引文件位置 | `CoverAlbumRepository.kt:41-45` `FORMAT_VERSION = 2`（:42）、`INDEX_FILE_NAME = "albums.json"`（:43）、`LEGACY_DEFAULT_ALBUM_ID = "default-cover"`（:44）；`:49-52` `rootDir = File(context.getExternalFilesDir(null) ?: context.filesDir, "cover_albums")`；`:53` `indexFile = File(rootDir, INDEX_FILE_NAME)` | 无：`find entry -iname '*album*' -o -iname 'albums.json'` 0 命中（`cover-evidence.md:1493`）；r334 B11「已接」但应用私有目录 ls 未查到（`cover-impl-evidence.md:140`） | 待确认 | ❓ 已接实测；落盘位置与文件内容在本机读不到 |
| F-2 | 相册图片目录与单图路径 | `CoverAlbumRepository.kt:308` `val albumDir = File(rootDir, albumId).apply { mkdirs() }`；`:459` `File(File(rootDir, albumId), fileName)` | 无：材料未给本地实现行号与代码原文（同 F-1 的检索结论） | 待确认 | ❓ 已接实测；缺代码原文 |
| F-3 | 图片文件名规则（SHA-256 + 扩展名） | `CoverAlbumRepository.kt:311-315` `extension = displayName.substringAfterLast('.', "img")`；`:317`、`:325` SHA-256；`:326` `val target = File(albumDir, "$id.$extension")`；`:334-336` 写入 `path = target.absolutePath` | 无：同 F-1；B11 验收要「64 位十六进制命名图片」但本机未读到（`cover-impl-evidence.md:140`） | 待确认 | ❓ 已接实测；缺代码原文与落盘证据 |
| F-4 | albums.json 原子写 | `CoverAlbumRepository.kt:350` `rootDir.mkdirs()`；`:362` `val temp = File(rootDir, "$INDEX_FILE_NAME.tmp")`；`:367-378` `java.nio.file.Files.move` 替换 `indexFile` | 无：同 F-1 | 待确认 | ❓ 已接实测；缺代码原文 |
| F-5 | albums.json 顶层结构 | `CoverAlbumRepository.kt:488-493` `data class StoredCoverAlbumIndex(`；`:489-490` `@SerializedName("formatVersion") val formatVersion: Int = FORMAT_VERSION`；`:491-492` `@SerializedName("albums") val albums: List<StoredCoverAlbum> = emptyList()`；GSON `toJson`（:364）／`fromJson`（:386） | 无：B12「已接」但 `hdc shell find /data -iname 'albums.json'` 未查到（`cover-impl-evidence.md:141`） | 待确认 | ❓ 已接实测；文件内容未读到 |
| F-6 | 相册元素 5 字段 | `CoverAlbumRepository.kt:496-507` `StoredCoverAlbum(`：`id`（:497-498）、`name`（:499-500）、`lightImages`（:501-502）、`darkImages`（:503-504）、`images`（:505-506，旧格式单列），均为 `String` / `List<String>` | 无：B12 未读到文件（`cover-impl-evidence.md:141`） | 待确认 | ❓ 已接实测；字段落盘未取证 |
| F-7 | JSON 只存文件名，加载时还原路径 | `CoverAlbumRepository.kt:351-361` `lightImages = album.lightImages.map { it.fileName }`、`darkImages = album.darkImages.map { it.fileName }`（:357-358）；加载 `:457-466` `File(File(rootDir, albumId), fileName)`、`file.isFile` 才收 | 无：同 F-1 | 待确认 | ❓ 已接实测；缺代码原文 |
| F-8 | 读入与版本兼容（formatVersion < 2） | `CoverAlbumRepository.kt:383` `if (!indexFile.isFile) return emptyList()`；`:390-405` 新版本取两组、旧版本按 `selection.lightAlbumId` / `darkAlbumId` 拆 `album.images`；`:425-447` 复制 `darkImages` 到 light 相册；`:448-450` 回写新格式；`:452-454` 解析异常 `AppLog.put("读取封面图集失败\n...")` + `getOrDefault(emptyList())` | 无：本地无 albums 旧格式实现（`cover-evidence.md:1493` 相册 0 命中） | 待确认 | ❓ r334 只做新格式；旧格式迁移未见实现 |
| F-9 | 运行期内存模型 | `CoverAlbum.kt:5-10` `data class CoverAlbum(id: String, name: String, lightImages: List<CoverAlbumImage>, darkImages: List<CoverAlbumImage>)`；`:12-16` `data class CoverAlbumImage(id: String, fileName: String, path: String)` | 无：材料未给本地模型行号 | 待确认 | ❓ 缺代码原文 |
| F-10 | 空相册/无选中相册的数据层行为 | `CoverAlbumRepository.kt:90-96` 无匹配相册或列表为空时 `.map { it.path }.orEmpty()`；`:294-301` `syncLegacyCoverPaths` 把空列表 `joinToString(",")` 写成空串 | B14「已接」覆盖空相册 UI（`cover-impl-evidence.md:88`）；数据层返回空列表未取证 | 待确认 | ❓ UI 已接实测；数据层缺代码原文 |
| F-11 | 相册排序 | `CoverAlbumRepository.kt:526-528` 检索 `sort` / `reorder` / `drag` / `swap` / `order` / `move(`：仅 `:367`、`:374` 的 `java.nio.file.Files.move`（索引文件替换），与列表顺序无关；材料 `cover-evidence.md:637`「排序函数、拖拽排序入口、排序字段、排序 Intent：未查到」 | 无：`cover-evidence.md:637` 同结论；本地相册 UI 无排序入口（6.4/6.6 未查到） | — | ✓ 两边都没有排序入口与排序字段 |
| F-12 | 三个选择键（al Selected / light / dark） | `LocalPreferences.kt:61-63` `SELECTED_COVER_ALBUM_ID` / `SELECTED_LIGHT_COVER_ALBUM_ID` / `SELECTED_DARK_COVER_ALBUM_ID`；`:60` `COVER_ALBUM_MIGRATED`；读 `CoverAlbumRepository.kt:57-68`；合并 `:75-81` `albumId ?: lightAlbumId ?: darkAlbumId` | 无：本地 `CoverSettingsRepository.ets` 只含 12 个文字绘制字段（`cover-evidence.md:1512` 第 4 条） | 待确认 | ❓ r334 相册选择已接（B13），但键名与存储未取证 |
| F-13 | 依赖注册 | `appModule.kt:507` `single<CoverAlbumGateway> { CoverAlbumRepository(get(), get()) }`；`:460` `singleOf(::CoverAlbumUseCase)` | 无：材料未给本地注册行 | 待确认 | ❓ 缺代码原文 |

### G、相册 CRUD 与导入导出（G-1 … G-14）

本区 14 行，覆盖选择取图、建/改/删/加图/删图、主题包导入导出与两处迁移。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | selectedImagePaths（取当前相册的日/夜图路径） | `CoverAlbumRepository.kt:90-96` `_albums.value.firstOrNull { it.id == _selection.value.albumId }`，`if (isDark) it.darkImages else it.lightImages`（:93），`.map { it.path }` | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B13 选相册后书架生效）；缺代码原文 |
| G-2 | createAlbum | `CoverAlbumRepository.kt:98-109` `operationMutex.withLock` 内 `CoverAlbum(id = Uuid.random().toString(), name = name.trim(), lightImages = emptyList(), darkImages = emptyList())`（:100-105） | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B3）；缺代码原文 |
| G-3 | importAlbum | `CoverAlbumRepository.kt:111-133` `albumId = Uuid.random().toString()`（:117）；`copyImages` 分别复制日/夜图（:118-119）；构造 `CoverAlbum`（:120-125）；`replaceAlbums` | 无：材料未给本地实现行号 | 待确认 | ❓ 缺代码原文 |
| G-4 | renameAlbum | `CoverAlbumRepository.kt:135-146` `_albums.value.map { if (album.id == albumId) album.copy(name = name.trim()) else album }` 后 `replaceAlbums` | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B6）；缺代码原文 |
| G-5 | deleteAlbum | `CoverAlbumRepository.kt:148-158` `filterNot { it.id == albumId }`（:150-151）；选中项被删则 `persistSelection(albumId = null)`（:152-154）；`File(rootDir, albumId)...` 删目录 | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B7）；缺代码原文 |
| G-6 | addImages | `CoverAlbumRepository.kt:160-187` `images.isEmpty()` 直接返回（:165）；`copyImages(albumId, images)`（:168）；`isDark` 分支 `it.copy(darkImages = (it.darkImages + imported).distinctBy { ... })` | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B9）；缺代码原文 |
| G-7 | removeImage | `CoverAlbumRepository.kt:189-221` 定位 album / image（:195-197）；按 `isDark` 从 `darkImages` / `lightImages` `filterNot { item.id == imageId }`（:200-209）；`replaceAlbums` 后删文件 | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B10）；缺代码原文 |
| G-8 | selectAlbum | `CoverAlbumRepository.kt:223-229` `albumId != null && _albums.value.none { it.id == albumId }` 直接返回（:225）；否则 `persistSelection(albumId)`（:226）与 `syncLegacyCoverPaths()`（:227） | 无：材料未给本地实现行号 | 待确认 | ❓ 已接实测（B13 且重启保持）；缺代码原文 |
| G-9 | Gateway / UseCase 接口 10 成员 | `CoverAlbumGateway.kt:8-29` 2 个 StateFlow（:10 `albums`、:11 `selection`）+ 8 个函数（:13 `selectedImagePaths`、:15 `createAlbum`、:16-20 `importAlbum`、:21 `renameAlbum`、:22 `deleteAlbum`、:23-27 `addImages`、:28 `removeImage`、:29 `selectAlbum`）；`CoverAlbumUseCase.kt:6-38` 逐一对 `gateway` 转发 | 无：材料未给本地接口/仓储分层 | 待确认 | ❓ 本地为直接实现，未见等价接口层；缺代码原文 |
| G-10 | 主题包导出/导入相册 | `ThemePackageManager.kt:699-741` `exportCoverAlbums(zip, preferredAlbumId)`；`:613-655` `copyCoverAlbumsToFolder(root, preferredAlbumId)`；`:778-810` `importCoverAlbums(root, albums, importedIds)`；`:812-845` `importLegacyCoverAlbums(albumName, appliedAssets)`；`ThemeExportData.kt:102` `val selectedCoverAlbumId: String? = null`；包内路径 `cover-albums/$albumRef/$group/image_$index.$extension`（:722、:636） | 无：`ThemePackageRepository.ets:21` 注释「封面图集在本地没有对应功能（`grep navIcon\|coverAlbum` 全仓 0 命中），所以导出时…」（`cover-evidence.md:1493`） | 遗漏 | ⚠ 本地主题包无相册导入导出 |
| G-11 | 日夜两套图的区分与选择 | 字段 `CoverAlbum.kt:8-9` `lightImages` / `darkImages`；JSON `CoverAlbumRepository.kt:501-504`；文件同目录（:308、:326）；选择 `:90-96` `if (isDark) ...`；编辑页 tab `CoverAlbumManageScreen.kt:306-307`、`:320-327`；预览先日 `CoverAlbumSelectSheet.kt:75-76` | B9 实测夜间 tab 加图、切白天看不到（`cover-impl-evidence.md:83`） | 待确认 | ❓ 已接实测；实现行号未给 |
| G-12 | 选择弹层与配置页连线 | `CoverAlbumSelectSheet.kt:34-88`；`CoverConfigScreen.kt:336-345`；`CoverConfigViewModel.kt:93-95` `SelectAlbum` → `selectAlbum`；`:36-49` combine 生成 `CoverAlbumSelectionUiState`；`:142-151` `CoverAlbum.toUi()` | B1/B2/B13 已接实测（`cover-impl-evidence.md:75-76`、`:87`） | 待确认 | ❓ 已接实测；配置页接线行号未给 |
| G-13 | 旧版默认封面迁移（migrateLegacyCoversIfNeeded） | `CoverAlbumRepository.kt:231-284`：失效选择清理（:233-237）、`COVER_ALBUM_MIGRATED`（:238-241）、`legacyLight` / `legacyDark` 取旧键（:242-247）、`needsRecovery`（:248-250）、迁入固定 id `default-cover`（:263-274）、`persistSelection`（:276）、写迁移标记（:281） | 无：B15「未接」；本地无等价实现，`CoverSettings.defaultCover` / `defaultCoverDark` 全仓无人写值（`cover-impl-evidence.md:156`） | 遗漏 | ⚠ 本地无旧配置迁移 |
| G-14 | 旧格式（formatVersion < 2）兼容迁移 | `CoverAlbumRepository.kt:382-455` 按 `selection.lightAlbumId` / `darkAlbumId` 拆分 `album.images`、复制 dark 图到 light 相册、`persistAlbums` 回写（详见 F-8） | 无：本地无 albums 旧格式（`cover-evidence.md:1493`） | 遗漏 | ⚠ 本地无旧索引格式兼容 |

### H、字段全集与备份归属（H-1 … H-9）

本区 9 行，覆盖 `CoverSettings` 字段定义、PreferKey 映射与备份键清单。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | CoverSettings 18 个字段定义 | `domain/model/settings/CoverSettings.kt:3-26` `data class CoverSettings(`：`loadOnlyOnWifi`(4)、`useDefaultCover`(5)、`restrictCoverRatio`(6-9)、`showShadow`(11)、`showStroke`(12)、`useDefaultColor`(13)、`textColor`(14)、`shadowColor`(15)、`showName`(16)、`showAuthor`(17)、`textColorDark`(18)、`shadowColorDark`(19)、`showNameDark`(20)、`showAuthorDark`(21)、`infoOrientation`(22)、`exploreFilterState`(23)、`defaultCover`(24)、`defaultCoverDark`(25) | `data/CoverSettingsRepository.ets:11-41` `interface CoverSettings` 12 字段；默认值 `:51-64`；6.2 记上游有本地无 6 个字段（`cover-evidence.md:1456`） | 偏差 | ⚠ 本地 12 字段；r334 批 0 要求补齐字段，材料未给落成口径 |
| H-2 | 18 字段 ↔ PreferKey 键名映射 | `FeatureSettingsRepositories.kt:178-197` `Preferences.toCoverSettings()`、`:199-218` `CoverSettings.toPrefMap()`；键名如 `coverShowName`（`PreferKey.kt:18`）、`coverShowNameN`（`:27`）、`coverTextColorN`（`:23`）、`explore_filter_state`（`:429`） | `CoverSettingsRepository.ets:135-146` 写入裸字段名 `showName`、`showNameDark`、`textColor`…；preferences 名 `legado_cover_settings`（`:86`） | 偏差 | ⚠ 键名体系不同（本地裸字段名，上游 cover 前缀/后缀 N） |
| H-3 | 备份 coverPrefKeys（14 键） | `BackupConfig.kt:396-411` `private val coverPrefKeys = arrayOf(`：`useDefaultCover`(397)、`loadCoverOnlyWifi`(398)、`coverShowName`(399)、`coverShowAuthor`(400)、`coverShowNameN`(401)、`coverShowAuthorN`(402)、`coverShowShadow`(403)、`coverShowStroke`(404)、`coverTextColor`(405)、`coverTextColorN`(406)、`coverShadowColor`(407)、`coverShadowColorN`(408)、`coverDefaultColor`(409)、`coverInfoOrientation`(410)；消费点 `:419`、`:431` | E1 实测 `backup2026-11-05.zip` 的 `config.xml` 14 键全在（`cover-impl-evidence.md:118-124`） | — | ✓ 本地备份已按 14 键写入 |
| H-4 | 不在 14 键里的 4 个字段 | `restrictCoverRatio`（`PreferKey.kt:17`）、`exploreFilterState`（`:429`）、`defaultCover`（`:108`）、`defaultCoverDark`（`:109`）均不在 `BackupConfig.kt:396-411`；`defaultCover` / `defaultCoverDark` 在 `alwaysIgnoredPreferenceKeys`（`:12`、`:13`） | E2/E3 实测 `coverRestrictRatio`、`explore_filter_state` 两包都在；E4/E5 实测两包 `defaultCover` / `defaultCoverDark` 均未查到（`cover-impl-evidence.md:107-110`） | — | ✓ 4 个字段的备份行为与上游一致（2 个无条件键在包里、2 个 alwaysIgnored 不在） |
| H-5 | alwaysIgnoredPreferenceKeys 含封面两键 | `BackupConfig.kt:11-33` `alwaysIgnoredPreferenceKeys = setOf(`；`:12` `PreferKey.defaultCover`；`:13` `PreferKey.defaultCoverDark` | E4/E5 三个 ZIP 均未查到两键（`cover-impl-evidence.md:109-110`） | — | ✓ 与上游一致（不在备份包内） |
| H-6 | 样本 config.xml 的 14 键实测 | 样本 `测试/backup2026-10-22/config.xml`：14 个 coverPrefKeys 全部命中（`cover-evidence.md:1244-1257`），如 `:227 loadCoverOnlyWifi`、`:229 coverShowShadow`、`:236 coverTextColor`、`:252 coverInfoOrientation` | E1 实测本机包 14 键值与设置页一致（`cover-impl-evidence.md:106`、`:118-124`） | — | ✓ 两边都落 14 键 |
| H-7 | 本地 12 与上游 18 的双向差集 | 上游 18 字段见 H-1；本地 12 字段见 H-1 本地列 | 6.2：上游有本地无 6 个（`loadOnlyOnWifi`、`useDefaultCover`、`restrictCoverRatio`、`exploreFilterState`、`defaultCover`、`defaultCoverDark`）；本地有上游无 0 个（`cover-evidence.md:1456-1457`） | 偏差 | ⚠ 字段集合差 6 个（r334 批 0/批 4 部分落地，材料未给最终清单） |
| H-8 | 同名但类型/默认值不同（4 个颜色字段） | `textColor: Int = -16777216`（`CoverSettings.kt:14`）、`textColorDark: Int = -1`（:18）、`shadowColor: Int = -16777216`（:15）、`shadowColorDark: Int = -1`（:19） | 本地均为 `string`：`textColor='#000000'`、`textColorDark='#FFFFFF'`、`shadowColor='#000000'`、`shadowColorDark='#FFFFFF'`（`CoverSettingsRepository.ets:23/25/31/33`，默认值 `:57-62`） | 偏差 | ⚠ 类型与默认值不同（Int 色值 vs 十六进制字符串） |
| H-9 | 持久化键名与上游 PreferKey 的差别 | 上游键名见 H-2（`coverShowName` 等） | 6.2 记本地裸字段名（`cover-evidence.md:1463`） | 偏差 | ⚠ 见 H-2（同一事实的另一表达） |

### I、备份实测（I-1 … I-9）

本区 9 行，对应 `cover-impl-evidence.md:118-124` 的 E1–E6 实测与 C8/C9 未执行。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 备份实测 E1：14 键在 config.xml | `BackupConfig.kt:396-411` 14 个 coverPrefKeys | `cover-impl-evidence.md:106`：改几项设置 → 备份 → `config.xml` 能查到 14 键，值与设置页一致；输出 `:118-124` | — | ✓ 实测一致 |
| I-2 | 备份实测 E2：coverRestrictRatio 无条件键 | 不在 `coverPrefKeys`（`BackupConfig.kt:396-411`），走无条件写入 | `cover-impl-evidence.md:107`：`coverRestrictRatio=('boolean','true')`，两包都有 | — | ✓ 一致 |
| I-3 | 备份实测 E3：explore_filter_state 无条件键 | 不在 `coverPrefKeys`；键名见 `PreferKey.kt:429` | `cover-impl-evidence.md:108`：`explore_filter_state=('int','0')`，两包都有 | — | ✓ 一致 |
| I-4 | 备份实测 E4：defaultCover 不进 ZIP | `BackupConfig.kt:12` `alwaysIgnoredPreferenceKeys` 成员 | `cover-impl-evidence.md:109`：三个包均「未查到」defaultCover | — | ✓ 一致 |
| I-5 | 备份实测 E5：defaultCoverDark 不进 ZIP | `BackupConfig.kt:13` `alwaysIgnoredPreferenceKeys` 成员 | `cover-impl-evidence.md:110`：三个包均「未查到」defaultCoverDark | — | ✓ 一致 |
| I-6 | 备份实测 E6：相册不进 ZIP | 上游相册在 `CoverAlbumRepository.kt:49-53`（`cover_albums/albums.json`），不在 `Backup.kt` 的文件清单 | `cover-impl-evidence.md:111`：三个 ZIP 条目清单均无 `cover_albums/`、`albums.json` | — | ✓ 一致 |
| I-7 | C8：coverRule.json 的备份读写 | `Backup.kt:97` 列入 `backupFileNames`；写 `:251-256` `if (!BackupConfig.backupIgnoreCoverConfig) { BookCover.getConfig()?.let { ... writeText(GSON.toJson(it)) } }`；恢复 `Restore.kt:337-344` 读回 `saveCoverRule(json)` | 无：任务书 `cover-impl-prompt.md:31-34` 列为「本批不做」，随规则引擎接入 | 待确认 | ❓ 任务书未执行（C8） |
| I-8 | C9：备份封面规则细粒度忽略开关 | `BackupConfig.kt:419` / `:431` 用 `coverPrefKeys.contains(key)` 做细粒度忽略；对应开关语义见材料 | 无：任务书 `cover-impl-prompt.md:35-38` 列为「本批不做」；本地只有「整个类别勾选」的粗粒度开关 | 待确认 | ❓ 任务书未执行（C9） |
| I-9 | 备份封面配置的粒度 | `BackupConfig.kt:396-411` 14 键级 + `:419`、`:431` 的 `ignoreCoverConfig` 门控 | `data/BackupRepository.ets:411` `{ key: 'coverConfig', title: '封面配置', files: ['coverRule.json', 'config.xml'], ... }`（`cover-evidence.md:1492`） | 偏差 | ⚠ 只有类别级开关，无 14 键级细粒度（与 C9 同源） |

### J、封面规则模型与求值（J-1 … J-8）

本区 8 行，覆盖 `CoverRule` 字段、文件键、运行期存储、取图链路与 C6 未执行。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | CoverRule 9 字段定义 | `model/BookCover.kt:284-295` `data class CoverRule(`：`enable: Boolean = true`（:286）、`searchUrl: String`（:287）、`coverRule: String`（:288）、`concurrentRate: String? = null`（:289）、`loginUrl: String? = null`（:290）、`loginUi: String? = null`（:291）、`header: String? = null`（:292）、`jsLib: String? = null`（:293）、`enabledCookieJar: Boolean? = false`（:294）；`:295` `) : BaseSource {` | 无：任务书 F15 只建 3 字段（`cover-impl-prompt.md:75-233`），其余 6 个不建 | 偏差 | ⚠ 本地只建 enable/searchUrl/coverRule 3 字段，少 6 个 override 字段 |
| J-2 | 规则文件键与文件名 | `model/BookCover.kt:51` `private const val coverRuleConfigKey = "legadoCoverRuleConfig"`；`:52` `const val configFileName = "coverRule.json"` | 无：`find entry -iname '*coverRule*'` 0 命中（`cover-evidence.md:1492`） | 遗漏 | ⚠ 本地无 coverRule.json 实体与常量 |
| J-3 | 运行期存储：CacheManager 键值 | `model/BookCover.kt:247` `GSON.fromJsonObject<CoverRule>(CacheManager.get(coverRuleConfigKey))`；`:277` `CacheManager.put(coverRuleConfigKey, json)`；底层 Room `caches` 表（`data/entities/Cache.kt:7-10`） | 无：本地无规则库（`cover-evidence.md:1492`） | 遗漏 | ⚠ 本地无运行期规则存储 |
| J-4 | getCoverRule / getConfig | `model/BookCover.kt:242-244` `fun getCoverRule(): CoverRule`，`:243` `return getConfig() ?: DefaultData.coverRule`；`:246-249` `fun getConfig(): CoverRule?`，`:247` `GSON.fromJsonObject<CoverRule>(CacheManager.get(coverRuleConfigKey))`、`:248` `.getOrNull()` | 无：本地无对应函数（材料未给） | 遗漏 | ⚠ 本地无规则读取 |
| J-5 | saveCoverRule 两重载 / delCoverRule | `model/BookCover.kt:271-274` `fun saveCoverRule(config: CoverRule)`（GSON toJson 后转调）；`:276-278` `fun saveCoverRule(json: String)` → `CacheManager.put(coverRuleConfigKey, json)`；`:280-282` `fun delCoverRule()` → `CacheManager.delete(coverRuleConfigKey)` | 无：本地无对应函数（材料未给） | 遗漏 | ⚠ 本地无规则写入/删除 |
| J-6 | searchCover（规则取图） | `model/BookCover.kt:251-269` `suspend fun searchCover(book: Book): String?`；`:253-255` 三条件不满足 `return null`；`:256-262` `AnalyzeUrl(config.searchUrl, book.name, source = config, ...)`；`:263` `getStrResponseAwait()`；`:264-268` `AnalyzeRule(book)` → `setContent` / `setRedirectUrl` → `getString(config.coverRule, isUrl = true)` | 无：本地无 JS 运行时与网络层（任务书 `cover-impl-prompt.md:28-30`） | 遗漏 | ⚠ 本地无规则求值（C6 未执行） |
| J-7 | 取图 4 级链路（规则→网络→默认图→文字） | `model/BookCover.kt:117-162` `fun load(context, path, loadOnlyWifi, sourceOrigin, onLoadFinish)`；规则级 `ui/book/info/BookInfoViewModel.kt:1234-1290` `upCoverByRule`（:1274-1281 写 `customCoverUrl`）；网络级 `CoilBookCover.kt:112-171`（`useDefault` :138-140）；默认图 `BookCover.kt:80-88` `getRandomDefaultPath`；文字层 `CoilBookCover.kt:426-434`、`:511-516` | 无：本地封面只认 `book.coverUri`（`BookCover.ets:51-53`、`:154-161`），无网络/规则层；6.4 记网络封面下载 0 命中（`cover-evidence.md:1494`） | 遗漏 | ⚠ 本地只有「本地文件 / 文字」两层，缺规则与网络两级 |
| J-8 | C6：规则求值（searchCover 走网络） | 见 J-6（`model/BookCover.kt:251-269`） | 无：任务书 `cover-impl-prompt.md:28-30` 列为「本批不做」，理由「本地没有 JS 运行时，接过来就是死代码」 | 待确认 | ❓ 任务书未执行（C6） |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、设置页 18 条（A-1 … A-18） | 18 | 4 | 7 | 3 | 4 | 0 | 22.2% |
| B、分组标题与页面骨架（B-1 … B-11） | 11 | 0 | 4 | 4 | 3 | 0 | 0.0% |
| C、文案对照（C-1 … C-16） | 16 | 1 | 7 | 1 | 7 | 0 | 6.3% |
| D、相册管理界面（D-1 … D-12） | 12 | 0 | 0 | 0 | 12 | 0 | 0.0% |
| E、封面规则 sheet（E-1 … E-6） | 6 | 0 | 0 | 0 | 6 | 0 | 0.0% |
| **前端小计** | **63** | **5** | **18** | **8** | **32** | **0** | **7.9%** |
| F、相册存储与 albums.json（F-1 … F-13） | 13 | 1 | 0 | 0 | 12 | 0 | 7.7% |
| G、相册 CRUD 与导入导出（G-1 … G-14） | 14 | 0 | 3 | 0 | 11 | 0 | 0.0% |
| H、字段全集与备份归属（H-1 … H-9） | 9 | 4 | 5 | 0 | 0 | 0 | 44.4% |
| I、备份实测（I-1 … I-9） | 9 | 6 | 1 | 0 | 2 | 0 | 66.7% |
| J、封面规则模型与求值（J-1 … J-8） | 8 | 0 | 7 | 0 | 1 | 0 | 0.0% |
| **后端小计** | **53** | **11** | **16** | **0** | **26** | **0** | **20.8%** |
| **合计** | **116** | **16** | **34** | **8** | **58** | **0** | **13.8%** |

三类形态：遗漏 **14** / 自造 **0** / 偏差 **28** / 待确认 **58**

进 2.4 闸门：**100** 行（= ⚠ + ⚠* + ❓ + 🚫）

判断：前端 63 行里，已确认一致的主要是 A 区四项开关（A-5 使用默认封面、A-6 默认封面行、A-13 显示字体阴影、A-17 夜间显示书名）与 C-9 一处文案；⚠* 集中在分组标题与骨架容器（B-5/B-6/B-7/B-8）、颜色交互（A-9/A-14/A-18、C-5）。后端 53 行里，一致集中在排序（F-11）与备份（H-3/H-4/H-5/H-6、I-1–I-6）；缺口集中在相册主题包导入导出（G-10）、两处迁移（G-13/G-14）与封面规则整域（J-2–J-7、I-7/I-8）。❓ 占多数是材料边界（r334 已接但没给实现行号/代码原文），不等于未实现。

## 五、来源材料

### 5.1 材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `cover-evidence.md` | 1512 | 块 1（194–371）18 条设置项 / 5 个分组 / 控件类型 / 绑定字段 → 本表 A–C 区；块 2（372–647）相册存储 / `albums.json` / CRUD / 导入导出 / 排序 → F/G 区；块 3（648–893）封面规则 → J 区；块 5（1138–1383）字段全集与备份归属 → H 区；块 6（1384–1512）本地现状（r330）→ 本地列 | 块 4（894–1137）渲染层未并入；关键词命中数表（48–80）未转行 |
| `cover-impl-evidence.md` | 246 | §2 33 行 r334 状态（62–111）→ D/E 区与本地列；§3 判据未出现行（118–124 E 块输出、140–144 取证受限）；§4 7 行未接处置（148–162）→ 5.2.4；§5 文档数字、§6 git 记录 → 5.2.6 | 装机记录（13–50）与构建日志未转行 |
| `cover-impl-prompt.md` | 413 | 范围：36 行未接（10–22）→ 5.2.2；不做 3 行（27–41）→ I-7/I-8/J-8；完成态冲突与 F1–F15 硬事实（43–233）作为行的依据 | 批次实现步骤（234–413）未转行 |
| `README.md` | 20 | 目录说明（只列文件与维护状态） | 无实质内容 |

### 5.2 沿革：材料来源与未执行项

#### 5.2.1 本表来源与生成方式

本表原无既有对照表（该目录此前只有三份材料与 `README.md`），由三份材料首次汇总而成：上游事实只取 `cover-evidence.md` 与 `cover-impl-prompt.md` 里已写的行号与代码原文；本地事实取 `cover-evidence.md` 块 6（r330）与 `cover-impl-evidence.md`（r334 实测）；任务书 36 行范围、33 行 r334 状态与 7 行未接处置整段照录在 5.2.2–5.2.4。全部行号沿用材料原文，未重新检索、未新增判断。

#### 5.2.2 任务书范围：36 行未接（照录 `cover-impl-prompt.md:13-22`）

| 批 | 块 | 行号 | 条数 |
| --- | --- | --- | --- |
| 0 | 全局前置 | 不占表行 | 0 |
| 1 | A 夜间两开关 | `:102` `:103` | 2 |
| 2 | C 封面规则（UI+存储） | `:141` `:142` `:143` `:144` `:145` `:147` + `:87` | 7 |
| 3 | B 相册 + A4 + E6 | `:117`–`:131`（15 行） `:89` `:195` | 17 |
| 4 | 四开关 + 备份 14 键 | `:86` `:88` `:93` `:95` + `:190` `:191` `:192` `:193` `:194` | 9 |
| 5 | D18 预加载 | `:180` | 1 |

`2 + 7 + 17 + 9 + 1 = 36`。剩下 3 行 **本批不做**，见下节。

#### 5.2.3 r334 逐行状态（照录 `cover-impl-evidence.md:60-111`，33 行）

**A 块（6 行）**

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:87` | A2 | 已接 | 未接 | `c87-a2-rule-sheet.png`、`c147-c7-reopen-default.png` | 「封面设置」页「封面规则」行 (400,1130)；sheet 顶栏「封面规则 / 恢复默认 / 保存」，保存后重进该 sheet 内容仍在 | `click 1153 2630; click 280 2244; click 224 1532; click 400 1130; cap c87-a2-rule-sheet`；再 `click 1167 755; click 400 1130; cap c147-c7-reopen-default` |
| `:88` | A3 | 已接 | 未接 | `c88-a3-bookshelf.png`、`c88-a3-restored.png` | 「使用默认封面」开关 (1106,1421)；打开后书架三本全变纯色底文字封面、中间《古神？这分明是白发兽耳小萝莉》的真实人物封面图消失；关掉后真实封面回来 | `click 1106 1421; dump c88-a3-toggle-on`（读 `Toggle:checked=true`）；`click 385 2630; cap c88-a3-bookshelf`；回设置 `click 1106 1421; dump c88-a3-toggle-off`（读 `checked=false`）；`click 385 2630; cap c88-a3-restored` |
| `:89` | A4 | 已接 | 未接 | `c89-a4-album-select.png` | 「默认封面」行 (400,1651) → 「选择封面相册」sheet，列表「无」项带蓝勾 | `click 400 1651; cap c89-a4-album-select` |
| `:93` | A8 | 已接 | 未接 | `c93-a8-search-on.png`、`c93-a8-search-off2.png`、`c93-a8-toggle-on-detail.png` | 搜索页大图 Image 节点：开「限制封面比例」时 `w=245 h=350 ratio=0.700`（5:7）；关掉后同节点 `w=245 h=326 ratio=0.752` | 书架右上角搜索图标 (1007,252)；`dump t-a8-icon1`；回封面设置滚一次 `click 1106 1323` 关开关（`dump t-a8-toggle-off` 读 `Toggle:checked=false@1106,1323`）；重进搜索页 `cap c93-a8-search-off2` |
| `:102` | A17 | 已接 | 未接 | `c102-a17-night-name-off-shelf.png`、`c102-a17-light-name-back.png` | 深色态下关「夜间·显示书名」(1106,2191)，书架第 1/3 本竖排书名+作者全消失、只剩书本图标；外观页点「浅色」(640,2002) 后书名回来 | 设置页滚两次 `swipe 640 2400 640 900 800`；`click 1106 2191; cap c102-a17-night-name-off-shelf`；外观页入口「外观」(224,729) → `click 640 2002` → 回书架 `cap c102-a17-light-name-back` |
| `:103` | A18 | 已接 | 未接 | `c103-a18-night-author-disabled.png`、`c103-a18-author-off-shelf.png` | 夜间组「显示书名」@1106,2191、「显示作者」@1106,2397；关夜间书名后夜间作者行 `checked=true:click=false@1106,2397`（整行置灰），截图里文字与开关变灰、detail「关闭书名显示时不生效」；恢复书名后关作者，书架只剩书名、作者列消失 | `click 1106 2191; cap c103-a18-night-author-disabled`；`click 1106 2191`（恢复）；`click 1106 2397; cap c103-a18-author-off-shelf` |

**B 块（15 行）**

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:117` | B1 | 已接 | 未接 | `c89-a4-album-select.png` | 「选择封面相册」sheet 的「无」项：文件夹图标 + 「不使用相册，回落到随机默认封面」 + 右侧蓝勾（`Image@1157,1826`） | `click 400 1651; cap c89-a4-album-select` |
| `:118` | B2 | 已接 | 未接 | `c118-b2-select-item.png`、`c118-b2-selected.png` | sheet 每项缩略图 + 名称 + 「日 0 / 夜 1」计数 + 选中项右侧勾：`AlbumC` 蓝色缩略图 @1949、`日 0 / 夜 1`@2018 | `click 400 1651; cap c118-b2-select-item` |
| `:119` | B3 | 已接 | 未接 | `c119-b3-new-dialog.png`、`c119-b3-created.png` | 管理相册页「+」(1161,774) → 「新建相册」对话框（`相册名称` 占位、取消/确定）；输入 `AlbumA` 确定后卡片出现、带「日 0 / 夜 0」+ 铅笔@1028,2034 + 垃圾桶@1168,2034 | `click 1118 755; click 1161 774; cap c119-b3-new-dialog; inputtext 640 981 "AlbumA"; click 918 1198; cap c119-b3-created` |
| `:120` | B4 | 已接 | 未接 | `c120-b4-empty-state.png` | 删光相册后管理页：顶栏「返回/封面相册」+「+」，居中文件夹图标 + `暂无相册`@2048 | `click 1118 755; cap c120-b4-empty-state` |
| `:121` | B5 | 已接 | 未接 | `c121-b5-in-use.png` | 管理页每行 64×88 缩略图 + `AlbumC` + `日 0 / 夜 1` + 蓝色「使用中」@1830 + 行尾铅笔/垃圾桶两图标 | 选中 AlbumC 后 `click 1118 755; cap c121-b5-in-use` |
| `:122` | B6 | 已接 | 未接 | `c122-b6-rename-dialog.png`、`c122-b6-renamed-final.png` | 点铅笔 (1028,2040) → 「重命名相册」对话框预填当前名；改名后卡片名立刻变（本机实测追加 `AlbumAAlbumB2`，卡片同名） | `click 1028 2040; cap c122-b6-rename-dialog; inputtext 640 981 "2"; click 918 1198; cap c122-b6-renamed-final` |
| `:123` | B7 | 已接 | 未接 | `c123-b7-delete-confirm.png` | 点垃圾桶 (1168,2040) → 「删除相册」弹窗带相册名：「删除相册「AlbumAAlbumB2」？该相册中的图片也会被删除」+ 删除(362,1566)/取消(918,1566) | `click 1168 2040; cap c123-b7-delete-confirm` |
| `:124` | B8 | 已接 | 未接 | `c124-b8-editor.png`、`c124-b8-night-tab.png` | 编辑器顶栏「返回/AlbumC」@755 + 「白天」@320,890 /「夜间」@960,890 两 tab；夜间 tab 高亮切换 | `click 450 1761; cap c124-b8-editor; click 960 890; cap c124-b8-night-tab` |
| `:125` | B9 | 已接 | 未接 | `c125-b9-added.png`、`c125-b9-day-empty.png`、`c125-b9-two-images.png` | 夜间 tab 加 2 张图（红/蓝 64×64 PNG）后网格两张并排、各带×；切白天页签看不到这两张 | 造图推设备后 `click 960 890; click 196 1910;` picker「浏览」(782,290)→「我的手机」(350,860)→点缩略图(244,860)；第二张 `click 490 1773` 同理；`cap c125-b9-two-images; click 320 890; cap c125-b9-day-empty` |
| `:126` | B10 | 已接 | 未接 | `c126-b10-after.png` | 夜间两张图（`Image@283,1748` / `Image@577,1748`）；点第一张× (283,1748) 后只剩蓝图在原位、控件不动 | `click 283 1748; cap c126-b10-after` |
| `:127` | B11 | 已接 | 未接 | **未查到**（见 §3） | — | `hdc shell ls -la /data/app/el2/100/base/io.legado.harmony/files/` |
| `:128` | B12 | 已接 | 未接 | **未查到**（见 §3） | — | `hdc shell find /data -iname 'albums.json'` |
| `:129` | B13 | 已接 | 未接 | `c129-b13-selected.png`、`c129-b13-persisted.png` | 选 AlbumC 后「默认封面」detail = `AlbumC · 日 0 / 夜 0`；杀进程重进后 detail 仍 `AlbumC · 日 0 / 夜 0` | `click 500 1960; dump t-b13-selected; cap c129-b13-selected`；`sh "aa force-stop io.legado.harmony"; sh "aa start -a EntryAbility -b io.legado.harmony"`；重进 `dump t-b13-after-restart; cap c129-b13-persisted` |
| `:130` | B14 | 已接 | 未接 | `c124-b8-editor-empty.png`、`c124-b8-night-tab.png` | 空相册编辑器只有两页签 + 「添加图片」(196,1910)；选择 sheet 仍列出 `AlbumC · 日 0 / 夜 0` | `click 450 1761; cap c124-b8-editor-empty; key Back; key Back; click 400 1651; cap c118-b2-select-item` |
| `:131` | B15 | 未接 | 未接 | **不适用本轮逐条验**（见 §4） | 工作区现状该行状态是「未接」 | — |

**C 块（6 行）**

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:141` | C1 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「封面规则」行 (400,1130) 可点，弹出规则 sheet | `click 400 1130; cap c87-a2-rule-sheet` |
| `:142` | C2 | 已接 | 未接 | `c87-a2-rule-sheet.png`、`c87-rule.nodes.txt` | sheet「启用」蓝色勾，dump 读 `Toggle:checked=true:click=true@1175,1143` | `click 400 1130; dump c87-a2-rule-sheet`（用 `dumpnodes.py` 读「启用」行） |
| `:143` | C3 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「搜索 URL」TextInput@640,1371 = `data:;base64,{{java.base64Encode(key)}},{"type":"lyc"}` | 同上 |
| `:144` | C4 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「规则表达式」TextArea@640,2089 显示完整 `@js:` 脚本（`java.hexDecodeToString` / 两个 URL / `java.ajaxAll` / `com.jayway.jsonpath.JsonPath.read` / `search()`） | 同上 |
| `:145` | C5 | 已接 | 未接 | `c145-c5-empty-toast.png` | 清空 URL 后点「保存」(1167,755)，屏幕出现 toast「搜索 URL 与规则不能为空」、sheet 未关、键盘弹出 | 长按 URL 框 (400,1371) → 点「全选」(717,1189) → `inputtext 640 1371 " "` 覆盖 → `click 1167 755; cap c145-c5-empty-toast` |
| `:147` | C7 | 已接 | 未接 | `c147-c7-reopen-default.png` | 保存后重进规则 sheet，`启用` 仍 `checked=true`、URL 与 `@js:` 全文保持（内置默认规则不是空白） | `click 1167 755; click 400 1130; cap c147-c7-reopen-default` |

**E 块（6 行）**

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 / 命令输出 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:190` | E1 | 已接 | 未接 | `c190-e1-settings-changed.png`、`c190-e1-restore-preview.png`、`c190-e1-restore-done.png`、`c190-e1-restore-applied.png`；`backup2026-11-05.zip`、`backup-changed.zip`、`restore-e1.zip` | 导出包 `config.xml` 14 个封面键全在；改设置后只有 `coverShowAuthor` 从 `true`→`false`；恢复包把 `coverShowName=false`/`coverShowAuthor=true` 刷回设置页（`Toggle:checked=false@1106,1884` / `checked=true:click=false@1106,2090`） | 备份：设置分类页「备份与恢复」(252,1902) → 滚一次「备份」(290,1439) → sheet「备份到本地」(252,1274) → save picker 右上勾(1157,262)；`hdc file recv` 取回 → `python tmp/_c334/check_zips.py`。恢复：`make_restore.py` 造包 → 推设备 → 「恢复」(290,1698) → 「从本地恢复」(252,1274) → picker → 滚两次到页面底部 → 点「导入此 ZIP」(923,1808) |
| `:191` | E2 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip` | `config.xml` 里 `coverRestrictRatio=('boolean','true')`；两包都有该键 | 同上 `check_zips.py` |
| `:192` | E3 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip` | `config.xml` 里 `explore_filter_state=('int','0')`；两包都有该键 | 同上 |
| `:193` | E4 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip`、`restore-e1.zip` | 三个包里 `defaultCover` 均「未查到」 | 同上 |
| `:194` | E5 | 已接 | 未接 | 同上 | 三个包里 `defaultCoverDark` 均「未查到」 | 同上 |
| `:195` | E6 | 已接 | 未接 | `c121-b5-in-use.png` + 三个 ZIP | 设备里 AlbumC 有夜间 1 张蓝图且标「使用中」（`c121-b5-in-use.png`），三个 ZIP 条目清单均无 `cover_albums/`、`albums.json`（`check_zips.py` 输出「ZIP 内 cover_albums/ 或 albums.json : 未查到」） | 同上 |

#### 5.2.4 7 行「未接」的处置记录（照录 `cover-impl-evidence.md:150-162`）

工作区现状 7 行未接 = `:86` A1、`:95` A10、`:131` B15、`:146` C6、`:148` C8、`:149` C9、`:180` D18。按 m02403 裁决，本轮不改状态列、不改差异说明，逐行只登记。

| 行 | 编号 | 本轮做了什么 / 为什么不做 |
| --- | --- | --- |
| `:86` | A1 仅 WiFi 下载封面 | 字段 + 开关 + 备份键由 r334 批 0/批 4 落地；「断网后封面变占位」在本机不可观察（本地无网络图片加载），状态留「未接」。 |
| `:95` | A10 网络书籍角标 | 字段 + 四档 `CoverSettingsChoice` + 备份键由 r334 批 4 落地；发现页是示范数据（`pages/DiscoverPage.ets:62` 过滤 `this.sources` 常量数组），「已在书架里的书不再出现」不可观察，状态留「未接」。 |
| `:131` | B15 旧版默认封面迁移 | 工作区现状该行是「未接」（并行会话从「已接」改回）：本地没有 `migrateLegacyCoversIfNeeded` 等价实现，`CoverSettings.defaultCover`/`defaultCoverDark`（`data/CoverSettingsRepository.ets:52`/`:54`）全仓无人写值，既无实现也无迁移对象。本轮不动。 |
| `:146` | C6 规则求值 | 不做。默认脚本用 `java.base64Encode`/`java.ajaxAll`/`com.jayway.jsonpath.JsonPath`，终点是在线接口；本地无 JS 运行时、无网络层。随规则引擎接入。 |
| `:148` | C8 `coverRule.json` 备份读写 | 不做。没有求值就没有运行期规则库，单独做读写没有对象。随规则引擎接入。工作区差异说明已写「只有清单，没有读写实现」。 |
| `:149` | C9 备份细粒度开关 | 不做。C8 不做就没有可门控对象。随规则引擎接入。工作区差异说明已写「只有粗粒度 coverConfig 类别开关」。 |
| `:180` | D18 封面预加载 | 按 F10 实测一次（见下），状态留「未接」，标注「建议判断段复判 `未接` vs `不适用`」。 |

**D18 快速滚屏实测**：从封面设置页两次返回箭头 → 我的页 → 书架 tab (385,2630) → `swipe 640 2400 640 600 200` ×2 → 立刻截图 `c180-d18-scroll.png`（522185B）+ dump `c180-d18-scroll.json` → `.nodes.txt`。屏幕三本书「失明的她遇上盗神的我」「古神？这分明是白发兽耳小萝莉」「titleonly-test」的封面（文字/图）与角标 427/1378/3 全在、**无空白帧**。F10 要求的口径是「本机无可观察差异（快速滚到新屏封面同帧已在，本地是文件读）+ 无公开预热 API + 项目已有不新建预加载系统的决策（`BookshelfPage.ets:23-29` 注释）」，而不是「无 Coil 内存缓存」。这一口径只写在本证据包，不动文档列。

#### 5.2.5 R.string 字面文本对照（照录 `cover-evidence.md:291-323`，31 条资源名 / 31 行）

英文字面文本取自 `N:\HarmonyProjects\legado-with-MD3\app\src\main\res\values\strings.xml`；中文字面文本取自 `values-zh-rCN/strings.xml`；用途列为主文件 `cover-evidence.md` 行。

| 资源名 | 用途（主文件行） | 英文（values/strings.xml:行） | 中文（values-zh-rCN/strings.xml:行） |
| --- | --- | --- | --- |
| `R.string.cover_config` | 顶栏标题 L79 | `Cover Config`（1279） | `封面设置`（1240） |
| `R.string.only_wifi` | 标题 L97 | `Wi-Fi Only`（1387） | `仅 WiFi`（1329） |
| `R.string.only_wifi_summary` | 描述 L98 | `Load network cover only under wifi`（1388） | `仅在 WiFi 下加载网络封面`（1330） |
| `R.string.cover_rule` | 标题 L106 | `Cover Rules`（1389） | `封面规则`（1331） |
| `R.string.cover_rule_summary` | 描述 L107 | `Use the cover rule to retrieve the cover when entering the details page`（1392） | `进入详情页时使用封面规则重新获取封面`（1334） |
| `R.string.use_default_cover` | 标题 L112 | `Always Show Default Cover`（1206） | `总是使用默认封面`（1175） |
| `R.string.use_default_cover_s` | 描述 L113 | `Always show the default cover, do not show the network cover`（1207） | `总是显示默认封面（不显示网络封面）`（1176） |
| `R.string.default_cover` | 标题 L121 | `Default Cover`（1066） | `默认封面`（1036） |
| `R.string.cover_album_day_night_count` | 描述 L125 | `Light %1$d · Dark %2$d`（2752） | `日间 %1$d · 夜间 %2$d`（2748） |
| `R.string.cover_album_none` | 描述 L130 | `Built-in default cover`（2741） | `应用内置封面`（2737） |
| `R.string.cover_show_shadow` | 标题 L135 | `Show Font Shadow`（2057） | `显示字体阴影`（2000） |
| `R.string.cover_show_stroke` | 标题 L143 | `Show Font Stroke`（2058） | `显示字体描边`（2001） |
| `R.string.default_color` | 标题 L151 | `Use Default Font Color`（2059） | `使用默认字体颜色`（2002） |
| `R.string.cover_restrict_ratio` | 标题 L159 | `Restrict Cover Ratio`（2060） | `限制封面比例`（2003） |
| `R.string.cover_restrict_ratio_summary` | 描述 L160 | `When on, covers are fixed to 5:7; turn off to let search, explore and book info covers follow the original image aspect ratio`（2061） | `开启时封面固定 5:7 显示；关闭后搜索、发现与书籍详情页封面按原图宽高比自适应`（2004） |
| `R.string.cover_info_orientation` | 标题 L170 | `Cover orientation`（2104） | `封面信息方向`（2046） |
| `R.string.screen_portrait` | 下拉项 L173 | `Portrait`（212） | `竖向`（182） |
| `R.string.screen_landscape` | 下拉项 L174 | `Landscape`（211） | `横向`（181） |
| `R.string.network_book_badge_setting` | 分组 title L183 / 标题 L185 | `Network Book Badge`（2105） | `网络书籍角标设置`（2047） |
| `R.string.filter_show_all` | 下拉项 L188 | `Show All`（2106） | `全部显示`（2048） |
| `R.string.filter_hide_in_shelf` | 下拉项 L189 | `Hide Same Source Books in Shelf`（2107） | `隐藏已在书架的同源书籍`（2049） |
| `R.string.filter_hide_same_name_author` | 下拉项 L190 | `Hide Non-Same Source Books in Shelf`（2108） | `隐藏已在书架的非同源书籍`（2050） |
| `R.string.filter_show_not_in_shelf_only` | 下拉项 L191 | `Show Only Books Not in Shelf`（2109） | `只显示不在书架的书籍`（2051） |
| `R.string.day` | 分组 title L200 | `Day`（1025） | `白天`（995） |
| `R.string.text_color` | 标题 L202、L265 | `Text Color`（804） | `正文`（774） |
| `R.string.text_shadow_color` | 标题 L223、L286 | `Shadow`（1993） | `阴影`（1938） |
| `R.string.cover_show_name` | 标题 L244、L307 | `Show Name`（1281） | `显示书名`（1242） |
| `R.string.cover_show_name_summary` | 描述 L245、L308 | `Book title shown on cover`（1282） | `封面上显示书名`（1243） |
| `R.string.cover_show_author` | 标题 L253、L316 | `Show Author`（1283） | `显示作者`（1244） |
| `R.string.cover_show_author_summary` | 描述 L254、L317 | `Author shown on cover`（1284） | `封面上显示作者`（1245） |
| `R.string.night` | 分组 title L263 | `Night`（1030） | `夜间`（1000） |

注：`res` 下另有 `values-zh-rHK\strings.xml`、`values-zh-rTW\strings.xml`、`values-night\strings.xml` 等目录；本材料仅按任务要求取 `res/values/strings.xml` 与 `values-zh-rCN/strings.xml` 两份，其余目录下的同名资源字面文本未读取。

#### 5.2.6 口径出入与没做的事

**口径出入（原文不改，只在此说明）**：

1. `cover-evidence.md` 块 6 是 r330 建表时的本地现状（15 条、相册未接），`cover-impl-evidence.md` 是 r334 收尾验的 33 行状态；本表本地列以 r334 为准，格内注明两处来源。
2. E4/E5 的「未查到」与上游 `alwaysIgnoredPreferenceKeys`（`BackupConfig.kt:12-13`）一致，是「一致」证据而非缺口，见 I-4/I-5。
3. 相册文件落点 B11/B12 因本机 `hdc` 权限不足读不到（`cover-impl-evidence.md:140-141`），F 区 12 行记 ❓；UI 现象（B9/B10/B13）能照常观察。
4. `cover-impl-evidence.md:142-144` 登记的 F9 占位图差异与 D18 口径，本表只按原文记在 F 区相关行与 5.2.4，不另判。

**没做的事**：

- 未打开上游源码与本地源码重新核对，未重新取证、未上机；本表不含任何新材料里的行号。
- 未改任何源码；未 `git add` / `commit` / `push`。
- C6（规则求值）、C8（`coverRule.json` 备份读写）、C9（备份细粒度开关）按 `cover-impl-prompt.md:27-41` 未执行，表内记 ❓ 并注明「任务书未执行」。
- 渲染层（`cover-evidence.md` 块 4）与关键词命中数表未并入本表；如后续要覆盖，需另立一区。
