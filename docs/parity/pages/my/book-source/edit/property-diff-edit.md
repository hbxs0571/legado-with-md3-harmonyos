# 编辑书源页 · 前后端对照表

> 上游 = 基础包 core（`ui/book/source/edit/BookSourceEditScreen.kt`）
> 本地 = legado-with-md3-harmonyos（`pages/BookSourceEditPage.ets`）
> 基线：原表未记录 commit；行号为原表快照值，用前 `grep -n` 现取
> 数据来源：由原 `property-diff-edit.md`（原 4 列逐属性表）汇总，不新增取证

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
| 入口文件 | `ui/book/source/edit/BookSourceEditScreen.kt` | `pages/BookSourceEditPage.ets` |
| 基线 | 原表未记录 | 原表未记录 |
| 汇总范围 | 前端 6 区域（原表 A–F） | 前端 37 行 + 后端 0 行 = 37 行 |

---

## 二、前端对照

### A、顶栏（GlassMediumFlexibleTopAppBar）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 滚动折叠联动 | `:70,87,90-92` defaultScrollBehavior+nestedScroll+scrollBehavior | `:627` `AppTopBar({collapseFraction: this.headerCollapseFraction})`，`:603-616` 连续插值 | — | ✓ 已上机验连续（第18轮 528→437→426→390→360） |
| A-2 | 标题 | `:91` `R.string.edit_book_source`「编辑书源」 | AppTopBar title '编辑书源' | — | ✓（strings.xml:256） |
| A-3 | 返回键 dirty 拦截 | `:67-69` `BackHandler(enabled=dirty)` RequestBack | save 语义拆 exitAfter，dirty 返回拦截 | — | ✓ 近似 |
| A-4 | BugReport 动作 | `:101-105` BugReport + `debug_source`「调试源」 | `:560` `accessibilityLabel:'调试源'` + bugReport | — | ✓ |
| A-5 | More 动作 | `:106-110` MoreVert + `more_menu`「更多菜单」 | `:567` `accessibilityLabel:'更多菜单'` + more | — | ✓ |
| A-6 | TabRow 位置 | `:89-122` 顶栏 Column 内 AppTabRow | `:633-651` Tabs barPosition.Start | — | ✓ |

---

### B、TabRow

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 引擎分支 | `AppTabRow.kt:28` miuix→TabRowWithContour；默认 material→`:41` PrimaryScrollableTabRow | `:711-729` 自绘 tabCard | — | ✓ 默认 material 分支 |
| B-2 | containerColor | `AppTabRow.kt:45` Color.Transparent | 透明（Stack 内） | — | ✓ |
| B-3 | divider | `:44` `divider={}` 无分隔线 | 无 | — | ✓ |
| B-4 | minTabWidth | `:46` 0.dp | `:728` constraintSize minWidth0 | — | ✓ |
| B-5 | 文字样式 | `:90` `labelLargeEmphasized`(14sp)，`:92` 选中 primary/未选 onSurfaceVariant | `:714-716` LABEL_LARGE(14sp)+Medium/Normal，选中 accent/未选 TextSecondary | — | ✓ 近似 |
| B-6 | 文字 padding | `:91` horizontal8 | `:727` left/right8 | — | ✓ |
| B-7 | 指示条 | `AppTabRow.kt:41` PrimaryScrollableTabRow 默认 indicator（`:158-160` width=Dp.Unspecified）→ `TabRow.kt:463` 宽度=maxOf(contentWidth, 24.dp) 随标签内容自适应，`:701-745` 带滑动动画；`PrimaryIndicator` 默认 width=24.dp（`:1059`）、height=ActiveIndicatorHeight | `:719-724` 写死 width(选中24:0) height3 圆角2，无动画 | 偏差 | ⚠* 复查定性：书源编辑页两 tab（规则/选项）字数相近，24dp 基本吻合；但上游宽度随内容自适应+滑动动画，本地写死且无动画 = 轻微差距（此前 ❓ 已据 M3 TabRow.kt 源码消除） |

---

### C、内容区（HorizontalPager + LazyColumn）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 分页切换 | `:72,76-85` HorizontalPager + 双向 LaunchedEffect 同步 tab | `:633-649` Tabs onChange + activeTab | — | ✓ 机制不同等效 |
| C-2 | 内容 padding | `:139-144` start/end16, top=topPadding+12, bottom=bottomPadding+96 | `:642` padding(16/16/12/96) | — | ✓ |
| C-3 | 条目间距 | `:145` spacedBy(12.dp) | `:637` Column(space:12) | — | ✓ |
| C-4 | 字段 key | `:154` key=field.path | `:647` ForEach key=name（tab 名） | 偏差 | ⚠* 字段级 ForEach 无逐字段 key（用默认索引），上游用 path 稳定 key；字段增删时可能重建错位 |

---

### D、字段卡（SourceEditFieldCard）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 卡片壳 | `:200` GlassCard | `:433-434` surfaceTertiary 底 + 圆角16 | — | ✓（GlassCard 默认圆角16） |
| D-2 | padding | `:202` horizontal12 vertical12 | `:429` padding(12/12/12/12) | — | ✓ |
| D-3 | 内部间距 | `:203` spacedBy4 | `:426` margin top4 | — | ✓ |
| D-4 | 标题 | `:205-208` titleSmall(14sp) 无显式 color | `:422` TITLE_SMALL+Bold+TextPrimary | — | ✓（titleSmall=Bold，见 TypographyTokens.ets:57） |
| D-5 | 值 | `:209-215` bodyMedium + onSurfaceVariant，空值「—」，maxLines4 Ellipsis | `:423-426` BODY_MEDIUM+TextSecondary，空值「—」，maxLines4 Ellipsis | — | ✓（onSurfaceVariant→TextSecondary） |
| D-6 | 点击开 sheet | `:160` onClick→editingFieldPath | `:435` openFieldSheet | — | ✓ |

---

### E、FAB / 字段编辑 sheet / 日志 / 帮助

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | FAB 图标 | `:125-129` Icons.Default.Save + `action_save`「保存」 | `:654-657` profileSave + '保存' | — | ✓（strings.xml:253） |
| E-2 | FAB tooltip | `:127` tooltipText=保存 | `:656` fabAccessibilityText '保存' | — | ✓ 代码对齐（上机受 uitest 工具限制未验成，非平台缺 API） |
| E-3 | 字段编辑 sheet | `:220-252` AppModalBottomSheet + AppTextField minLines4/maxLines24 实时回写 | `:737-752` TextArea constraintSize(96,320) 实时 writePath | — | ✓ 近似 |
| E-4 | 日志弹层 | `:180-183` AppLogSheet show=Log | 历史：bindSheet + AppLogEntry + DeleteSweep + 居中详情对话框 | — | ✓ 已上机验毫秒 |
| E-5 | 帮助 sheet | `:184-190` MarkdownSheet(show=Help) title=帮助 | 历史：bindSheet 渲染 rawfile ruleHelp.md | — | ✓（strings.xml:755） |

---

### F、选项卡片区（BookSourceOptions / SourceEditOptionCard）— 主动排查新增

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 布局 | `:261-318` Column(space8) + 两行 Row(space8)，每行三卡 weight(1) | `:489-533` Column(space8) + 两行 Row(space8)，每卡 layoutWeight(1) | — | ✓ |
| F-2 | 卡片壳 | `:329-332` GlassCard | `:473-475` surfaceTertiary 底 + 圆角16 | — | ✓ 近似 |
| F-3 | 内容 padding | `:334` start12/end4 | `:471` left12/right4 | — | ✓ |
| F-4 | 标题样式 | `:338-345` labelSmall(13sp) + basicMarquee + maxLines1 | `:452-456` LABEL_SMALL(13sp) + MARQUEE + maxLines1 | — | ✓ |
| F-5 | 副标题 TextCard | `:347-355` AnimatedVisibility + TextCard(surface, 圆角16) | `:457-463` 条件渲染 + 圆角16 surfacePrimary 底 | — | ✓ 近似 |
| F-6 | 勾图标 | `:356-367` checked==true 时 Check 16dp tint=primary，padding end8 | `:464-467` checked 时 profileCheck 16 tint=accent，margin right8 | — | ✓ 近似（accent≈primary） |
| F-7 | **类型卡标题** | `:264-268` title=`book_type`「类型」(strings.xml:821 固定)，subtitle=当前类型名 | `:492` title 与 subtitle **都填当前类型名**（如「文本」+「文本」） | 偏差 | ⚠ **真差距**：标题应为固定「类型」，本地重复显示类型名 |
| F-8 | 类型下拉四档 | `:273-283` sourceTypes.forEachIndexed，isSelected=state.bookSourceType==index 打勾 | `:479-485` SOURCE_TYPES 四档，selected=当前索引 | — | ✓（arrays.xml:3-8 文本/音频/图片/文件顺序一致） |
| F-9 | 六卡 checked 默认值 | `:287/293/301/307/313` enabled=true, explore=true, cookie=true, event=false, custom=false | `:507/512/519/524/529` enabled=true, explore=true, cookie=true, event=false, custom=false | — | ✓ |

---

## 三、后端对照

本页原表只覆盖界面属性，无独立后端对照。

---

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、顶栏（GlassMediumFlexibleTopAppBar） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| B、TabRow | 7 | 6 | 0 | 1 | 0 | 0 | 85.7% |
| C、内容区（HorizontalPager + LazyColumn） | 4 | 3 | 0 | 1 | 0 | 0 | 75.0% |
| D、字段卡（SourceEditFieldCard） | 6 | 6 | 0 | 0 | 0 | 0 | 100.0% |
| E、FAB / 字段编辑 sheet / 日志 / 帮助 | 5 | 5 | 0 | 0 | 0 | 0 | 100.0% |
| F、选项卡片区（BookSourceOptions / SourceEditOptionCard）— 主动排查新增 | 9 | 8 | 1 | 0 | 0 | 0 | 88.9% |
| **前端小计** | 37 | 34 | 1 | 2 | 0 | 0 | 91.9% |
| **合计** | 37 | 34 | 1 | 2 | 0 | 0 | 91.9% |

三类形态：遗漏 **0** / 自造 **0** / 偏差 **3** / 待确认 **0**

进 2.4 闸门：**3** 行（= ⚠ + ⚠* + ❓ + 🚫）

---

## 五、来源材料

### 5.1 本目录材料清单

| 原文档 | 行数 | 提供了哪些行 | 未纳入什么 |
| --- | --- | --- | --- |
| `property-diff-edit.md`（本表前身） | 136 | 原表 6 区域 37 行全部迁入第二节 | 原表收口/沿革/复查记录原文移入 5.2；原表头路径与符号说明由本表引用头与〇节统一承载 |
| `README.md` | 18 | — | 目录说明，未提取 |

### 5.2 原表沿革（原文搬入）

#### 编辑页结论

- **主动排查新增 1 项真差距（F 区类型卡标题）**：上游类型卡标题固定「类型」、当前类型名作副标题；本地标题与副标题都填当前类型名，显示「文本 [文本]」而非「类型 [文本]」。修法：`:492` 第一参改为固定文案「类型」。
- 此前列为「需确认3」的 tab 指示条，复查依据 M3 `TabRow.kt:463/1059`：上游宽度=maxOf(contentWidth,24dp) 且带滑动动画（`:701-745`），本地写死 24dp 无动画 → 定为 ⚠* 轻微差距，非 ❓（两 tab 字数相近，24dp 基本吻合）。
- 唯一轻微项：字段级 ForEach 用 tab 名作 key 而非 field.path，理论上有重建错位风险，但字段顺序固定时无实际影响，标 ⚠*。
- 编辑页折叠插值（`5f88ed3`）、playArrow（`b200336`）、AppLog（`c34b2d6`）、无障碍文案+viewName（`288b617`）均已在前面轮次完成并上机/构建验证。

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

##### 编辑页变动影响（已回源码核实）

| 属性 | 变动前 | 变动后（当前源码） | 结论 |
| --- | --- | --- | --- |
| 三个 bindSheet 容器（日志/帮助/字段编辑） | 无 backgroundColor 参数（走默认） | `:676/:688/:702`（实测）各新增 `backgroundColor: themeColorSurfaceTertiary`(=surfaceContainer) | ✓ 已随令牌（正向）；与上游 `AppModalBottomSheet.kt:62/:100` 一致 |
| 三个 sheet 内容区 | 各 Builder 内铸内容，无独立底色铺满 | 未变 | ✓ 无割裂 |

> 结论：编辑页既存结论（F 区类型卡标题「文本 [文本]」真差距、B 区 tab 指示条 ⚠*、C 区 key ⚠*）
> 本次外观变动**均未触及**，维持原结论。变动对编辑页是纯正向。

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
