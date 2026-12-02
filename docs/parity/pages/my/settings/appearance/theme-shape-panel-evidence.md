# 形状与面板（Shape & Panel）全链路取证材料清单

> 取证日期：2026-11-20（Asia/Shanghai）。两个仓库只读；唯一写出的文件是本文件。
> 锚点数量（`grep -oE '[A-Za-z_/.-]+\.(ets|kt|ts|d\.ts):[0-9]+' 本文件 | wc -l`）：1873
> 说明：本文所有数字均由本次命令复算得出，与任务参照值不一致处已在对应小节写明差异。

## 第 0 步：开工基线与关键词复算

### 0.1 基线

本次实跑基线与任务给出的参照值不同，以本次实跑为准。本地仓库 HEAD 为 `e3839cb`（参照值写 bca74c5）；本地 `git status --short` 非空，共 6 项（5 个 `M`、1 个 `??`）；上游 HEAD 为 `bba5c64`（与参照值一致），工作区干净。

完整 SHA：本地 `e3839cb842b6f9f18be2d8c3a53f6c3d6b952754`；上游 `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`。

**开工时工作区非空项（本地仓库，未改动）**

| 状态 | 路径 |
| --- | --- |
| M | `entry/src/main/ets/data/BookRepository.ets` |
| M | `entry/src/main/ets/entryability/EntryAbility.ets` |
| M | `entry/src/main/ets/model/Book.ets` |
| M | `entry/src/main/ets/pages/ReaderPage.ets` |
| ?? | `entry/src/main/ets/bookSource/OnlineBookService.ets` |
| ?? | `entry/src/main/ets/data/OnlineBookProvider.ets` |

### 0.2 关键词复算

A 段八个键的文件数/出现次数与参照值完全一致：`themeCardRadius` 12 文件 50 处、`themeCardBorderWidth` 10 文件 57 处、`themeCardBorderColor` 10 文件 66 处、`themeDividerWidth` 2 文件 7 处、`themeDividerLength` 2 文件 4 处、`themeDividerColor` 2 文件 5 处、`themeContainerBackground` 10 文件 71 处、`themeItemBackground` 8 文件 73 处。

B 段十个阅读域文件全部存在，行数依次为 9326 / 4384 / 562 / 600 / 931 / 410 / 529 / 315 / 354 / 65。十个文件对六个形状键（上述 A 段前六键）逐文件统计合计 0 命中，与参照值一致。

C 段：`AppModalBottomSheet(` 全仓 128、排除定义文件后 125、涉及 97 文件、`ui/book/read/` 30、`ui/book/read/sheet/` 29；`SplicedColumnGroup(` 全仓 51、阅读域 1；`RoundedCornerShape(` 在 `ui/` 118、在 `ui/book/read/` 24（13 个文件）；`Shapes()` 直接构造共 7 行命中（其中 3 行是 `ButtonGroupDefaults.connected*ButtonShapes()`，实际 `Shapes()` 无参构造 4 处）；`MaterialTheme.shapes` 10 处。与参照值一致。

D 段：`bindSheet(` 19 处 11 个文件；`alignContent: Alignment.Bottom` 全仓 23 处（参照值写 17 处 13 文件，本次为 23 处 19 文件，多出 6 处 6 文件：HomePage 2、TxtTocRulePreviewPage、SearchPage、ReadRecordOverviewPage、ReadAloudEnginePage、CatalogPage、BookshelfPage、BookInfoPage、components/BookCover、components/BookCard —— 逐文件见原始输出）。其中阅读域十个文件命中 12 处，与参照值一致。

**本项命令与原始输出摘录**

```text
[基线]
=== LOCAL log ===
e3839cb docs: 更正 Gateway 判据，补测试缺口与「28 个干净 usecase」的写法分析
1479361 feat(booksource): P3 多源并发搜索与结果合并
e678d35 docs: 盘点缺失的层，区分真缺/平台不给/已有等价物
4fca9c2 feat(booksource): P2 单源执行链四步调度器
eb05534 docs: 补记「有没有 Room 对等物」查证，明确该借鉴的是分层不是库
=== LOCAL status ===
 M entry/src/main/ets/data/BookRepository.ets
 M entry/src/main/ets/entryability/EntryAbility.ets
 M entry/src/main/ets/model/Book.ets
 M entry/src/main/ets/pages/Index.ets
 M entry/src/main/ets/pages/ReaderPage.ets
 M entry/src/main/ets/pages/SearchPage.ets
?? entry/src/main/ets/bookSource/OnlineBookService.ets
?? entry/src/main/ets/data/OnlineBookProvider.ets
=== LOCAL HEAD ===
e3839cb842b6f9f18be2d8c3a53f6c3d6b952754
=== UP log ===
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
=== UP status ===
=== UP HEAD ===
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9

[A 段]
=== themeCardRadius ===
  文件数: 12
  出现次数: 50
./pages/ThemeSettingsPage.ets:9
./pages/CustomThemePage.ets:6
./pages/ThemeManagePage.ets:5
./pages/ProfileSubPages.ets:4
./pages/AppLabSettingsPage.ets:4
./pages/AppBackupSettingsPage.ets:3
./pages/PrivacyNoticePage.ets:2
./pages/AppReadAloudSettingsPage.ets:2
./components/settings/UiSection.ets:2
./pages/ReadAloudEnginePage.ets:1
./pages/Index.ets:1
./components/UiTokens.ets:1
=== themeCardBorderWidth ===
  文件数: 10
  出现次数: 57
./pages/Index.ets:10
./pages/ThemeSettingsPage.ets:9
./pages/CustomThemePage.ets:6
./pages/ThemeManagePage.ets:5
./pages/ProfileSubPages.ets:4
./pages/AppLabSettingsPage.ets:4
./pages/AppBackupSettingsPage.ets:3
./pages/PrivacyNoticePage.ets:2
./pages/AppReadAloudSettingsPage.ets:2
./components/settings/UiSection.ets:2
=== themeCardBorderColor ===
  文件数: 10
  出现次数: 66
./pages/Index.ets:19
./pages/ThemeSettingsPage.ets:9
./pages/CustomThemePage.ets:6
./pages/ThemeManagePage.ets:5
./pages/ProfileSubPages.ets:4
./pages/AppLabSettingsPage.ets:4
./pages/AppBackupSettingsPage.ets:3
./pages/PrivacyNoticePage.ets:2
./pages/AppReadAloudSettingsPage.ets:2
./components/settings/UiSection.ets:2
=== themeDividerWidth ===
  文件数: 2
  出现次数: 7
./components/ThemeItemDivider.ets:5
./pages/Index.ets:1
=== themeDividerLength ===
  文件数: 2
  出现次数: 4
./components/ThemeItemDivider.ets:2
./pages/Index.ets:1
=== themeDividerColor ===
  文件数: 2
  出现次数: 5
./components/ThemeItemDivider.ets:2
./pages/Index.ets:1
=== themeContainerBackground ===
  文件数: 10
  出现次数: 71
./pages/ThemeSettingsPage.ets:9
./pages/CustomThemePage.ets:9
./pages/ThemeManagePage.ets:5
./pages/ProfileSubPages.ets:4
./pages/AppLabSettingsPage.ets:4
./pages/AppBackupSettingsPage.ets:3
./components/settings/UiSection.ets:3
./pages/PrivacyNoticePage.ets:2
./pages/Index.ets:2
./pages/AppReadAloudSettingsPage.ets:2
=== themeItemBackground ===
  文件数: 8
  出现次数: 73
./pages/Index.ets:18
./pages/HomePage.ets:7
./pages/SubscriptionSubPages.ets:5
./pages/SubscriptionPage.ets:5
./pages/SearchPage.ets:3
./pages/ProfilePage.ets:2
./pages/DiscoverPage.ets:2
./pages/BookshelfPage.ets:2

[B 段文件行数]
pages/ReaderPage.ets                          9326
pages/ReaderSettingsPage.ets                  4384
pages/ReaderMarkingEditor.ets                 562
pages/ReaderSearchPage.ets                    600
pages/ReaderHighlightRuleSheet.ets            931
pages/ReaderTextProcessingSheet.ets           410
pages/ReadAloudPlayerPage.ets                 529
pages/ReadAloudConfigPanel.ets                315
pages/ReaderAloudSettingsPage.ets             354
pages/ReaderBookmarkEditor.ets                65

[B 段六键逐文件]
=== pages/ReaderPage.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderSettingsPage.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderMarkingEditor.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderSearchPage.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderHighlightRuleSheet.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderTextProcessingSheet.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReadAloudPlayerPage.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReadAloudConfigPanel.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderAloudSettingsPage.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0
=== pages/ReaderBookmarkEditor.ets ===
  themeCardRadius: 0
  themeCardBorderWidth: 0
  themeCardBorderColor: 0
  themeDividerWidth: 0
  themeDividerLength: 0
  themeDividerColor: 0

[C 段]
--- AppModalBottomSheet 全仓 ---
128
--- 排除定义 ---
125
--- 涉及文件数 ---
97
--- read/ ---
30
--- read/sheet/ ---
29
--- SplicedColumnGroup all/read ---
51
1
--- RoundedCornerShape ui/read ---
118
24
--- Shapes() ---
./ui/config/themeConfig/ThemeConfigScreen.kt:1029:                    0 -> ButtonGroupDefaults.connectedLeadingButtonShapes()
./ui/config/themeConfig/ThemeConfigScreen.kt:1030:                    modes.lastIndex -> ButtonGroupDefaults.connectedTrailingButtonShapes()
./ui/config/themeConfig/ThemeConfigScreen.kt:1031:                    else -> ButtonGroupDefaults.connectedMiddleButtonShapes()
./ui/theme/ThemeComponents.kt:283:        shapes = Shapes()
./ui/widget/components/menuItem/RoundDropdownMenu.kt:100:                    shapes = Shapes()
./ui/widget/components/menuItem/RoundDropdownMenu.kt:179:                    shapes = Shapes()
./ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:143:                shapes = Shapes()
--- MaterialTheme.shapes ---
10

[D 段]
--- bindSheet ---
19
--- bindSheet files ---
./pages/ProfileSubPages.ets:9
./pages/TxtTocRulePreviewPage.ets:1
./pages/SubscriptionSubPages.ets:1
./pages/OtherSettingsPage.ets:1
./pages/HomePage.ets:1
./pages/BookshelfPage.ets:1
./pages/BookshelfManagePage.ets:1
./pages/BookInfoPage.ets:1
./pages/AppTranslationSettingsPage.ets:1
./pages/AppCoverSettingsPage.ets:1
./pages/AppBackupSettingsPage.ets:1
--- Bottom align all ---
23
--- Bottom align files ---
./pages/ReaderPage.ets:3
./pages/ReaderSettingsPage.ets:2
./pages/HomePage.ets:2
./pages/TxtTocRulePreviewPage.ets:1
./pages/SearchPage.ets:1
./pages/ReaderTextProcessingSheet.ets:1
./pages/ReaderSearchPage.ets:1
./pages/ReaderMarkingEditor.ets:1
./pages/ReaderHighlightRuleSheet.ets:1
./pages/ReaderAloudSettingsPage.ets:1
./pages/ReadRecordOverviewPage.ets:1
./pages/ReadAloudPlayerPage.ets:1
./pages/ReadAloudEnginePage.ets:1
./pages/ReadAloudConfigPanel.ets:1
./pages/CatalogPage.ets:1
./pages/BookshelfPage.ets:1
./pages/BookInfoPage.ets:1
./components/BookCover.ets:1
./components/BookCard.ets:1

```

## 第 1 项：上游的形状体系到底是什么

### 1.1 自定义 Shapes 与直接构造

`grep -rn 'Shapes(' --include=*.kt ui/theme/` 命中 1 行：`ui/theme/ThemeComponents.kt:283: shapes = Shapes()`，无自定义 `Shapes` 子类或命名形状令牌定义（全仓 `grep -rn 'Shapes()' --include=*.kt .` 共 7 行，其中 3 行是 `ButtonGroupDefaults.connectedLeadingButtonShapes()` / `connectedTrailingButtonShapes()` / `connectedMiddleButtonShapes()` 在 `ui/config/themeConfig/ThemeConfigScreen.kt:1029`–`:1031`，其余 4 处为无参 `Shapes()`）；四处无参构造位置：`ui/theme/ThemeComponents.kt:283`、`ui/widget/components/menuItem/RoundDropdownMenu.kt:100`、`ui/widget/components/menuItem/RoundDropdownMenu.kt:179`、`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:143`。各 ±3 行上下文见原始输出。

M3 默认 `Shapes` 五档（extraSmall / small / medium / large / extraLarge）的具体 dp 数值：对 `$HOME/.gradle`、`/n/HarmonyProjects` 做了 `find ... -iname '*material3*'` 与 `find ... -iname 'Shapes.kt'`，均未找到本地源码/源 jar（输出见原始输出）；版本目录 `gradle/libs.versions.toml:57` 记录 `material3 = "1.5.0-beta01"`。数值本身：**未查到**（本地无 sources，且本任务不联网查文档）。

### 1.2 MaterialTheme.shapes 使用面（10 条）

| 文件:行 | 档位 |
| --- | --- |
| `ui/book/import/local/ImportBookScreen.kt:474` | small |
| `ui/book/import/remote/RemoteBookScreen.kt:609` | small |
| `ui/config/themeConfig/LauncherIconPickerSheet.kt:85` | large |
| `ui/config/themeConfig/LauncherIconPickerSheet.kt:97` | large |
| `ui/config/themeConfig/ThemeConfigScreen.kt:1216` | large |
| `ui/theme/ThemeColorSchemeOverride.kt:161` | （透传 `shapes = MaterialTheme.shapes`，未取档位） |
| `ui/widget/components/image/sourceIcon/SourceIcon.kt:99` | medium |
| `ui/widget/components/menuItem/RoundDropdownMenu.kt:56` | medium |
| `ui/widget/components/menuItem/RoundDropdownMenu.kt:119` | medium |
| `ui/widget/components/menuItem/RoundDropdownMenuItem.kt:138` | small |

统计：small 3 处（`ImportBookScreen.kt:474`、`RemoteBookScreen.kt:609`、`RoundDropdownMenuItem.kt:138`）；medium 3 处（`SourceIcon.kt:99`、`RoundDropdownMenu.kt:56`、`RoundDropdownMenu.kt:119`）；large 3 处（`LauncherIconPickerSheet.kt:85`、`:97`、`ThemeConfigScreen.kt:1216`）；不取档位 1 处（`ThemeColorSchemeOverride.kt:161`）。

### 1.3 SplicedColumnGroup 完整源码（162 行）

`cornerRadius` 三分支 when 原文（`ui/widget/components/SplicedColumnGroup.kt:50`–`:54`）：
```kotlin
    val cornerRadius = when {
        themeSettings.disableSplicedColumnGroupCornerRadius -> 0.dp
        themeSettings.overrideBaseCardCornerRadius -> themeSettings.baseCardCornerRadius.dp
        else -> 16.dp
    }
```
`border` 的 `BorderStroke` 构造原文（`ui/widget/components/SplicedColumnGroup.kt:55`–`:68`）：
```kotlin
    val border = if (themeSettings.overrideBaseCardBorder) {
        val configuredColor = if (LegadoTheme.isDark) {
            themeSettings.baseCardBorderColorNight
        } else {
            themeSettings.baseCardBorderColor
        }
        BorderStroke(
            themeSettings.baseCardBorderWidth.dp,
            configuredColor.takeIf { it != 0 }?.let(::Color)
                ?: LegadoTheme.colorScheme.outlineVariant
        )
    } else {
        null
    }
```
`currentIndex` 用 `IntArray(1)` 的源码注释原文（`ui/widget/components/SplicedColumnGroup.kt:69`–`:71`，一字不改）：
```kotlin
    // 组内序号只在同一轮组合里被读写，所以用普通持有者：换成 mutableStateOf 会让每轮组合都
    // 重新失效别的作用域，画面不变却持续重组。
    val currentIndex = remember { IntArray(1) }
```
Miuix 分支（`ui/widget/components/SplicedColumnGroup.kt:90`–`:114`）`MiuixCard` 内 `Column(modifier = Modifier.fillMaxWidth())`，无 `verticalArrangement`；默认分支（`:115`–`:135`）`Column(modifier = Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(2.dp))`。两分支外层 `Box` 均有 `.animateContentSize().clip(RoundedCornerShape(cornerRadius))`。

全文（带行号，162 行）：
```kotlin
  1	package io.legado.app.ui.widget.components
  2	
  3	import androidx.compose.animation.animateContentSize
  4	import androidx.compose.foundation.BorderStroke
  5	import androidx.compose.foundation.border
  6	import androidx.compose.foundation.layout.Arrangement
  7	import androidx.compose.foundation.layout.Box
  8	import androidx.compose.foundation.layout.Column
  9	import androidx.compose.foundation.layout.ColumnScope
 10	import androidx.compose.foundation.layout.Spacer
 11	import androidx.compose.foundation.layout.fillMaxWidth
 12	import androidx.compose.foundation.layout.padding
 13	import androidx.compose.foundation.shape.RoundedCornerShape
 14	import androidx.compose.runtime.Composable
 15	import androidx.compose.runtime.CompositionLocalProvider
 16	import androidx.compose.runtime.compositionLocalOf
 17	import androidx.compose.runtime.remember
 18	import androidx.compose.ui.Modifier
 19	import androidx.compose.ui.draw.clip
 20	import androidx.compose.ui.graphics.Color
 21	import androidx.compose.ui.unit.dp
 22	import io.legado.app.ui.theme.LegadoTheme
 23	import io.legado.app.ui.theme.LocalAppUiConfiguration
 24	import io.legado.app.ui.theme.ThemeResolver
 25	import io.legado.app.ui.widget.components.divider.SettingItemDivider
 26	import io.legado.app.ui.widget.components.title.AdaptiveTitle
 27	import top.yukonga.miuix.kmp.basic.Card as MiuixCard
 28	
 29	val LocalSplicedColumnGroupState = compositionLocalOf { SplicedColumnGroupState(
 30	    enableItemDivider = false,
 31	    currentIndex = { 0 },
 32	    incrementIndex = { }
 33	) }
 34	
 35	data class SplicedColumnGroupState(
 36	    val enableItemDivider: Boolean,
 37	    val currentIndex: () -> Int,
 38	    val incrementIndex: () -> Unit
 39	)
 40	
 41	@Composable
 42	fun SplicedColumnGroup(
 43	    modifier: Modifier = Modifier,
 44	    title: String = "",
 45	    items: @Composable ColumnScope.() -> Unit,
 46	) {
 47	    val composeEngine = LegadoTheme.composeEngine
 48	    val themeSettings = LocalAppUiConfiguration.current.theme
 49	    val enableItemDivider = themeSettings.enableItemDivider
 50	    val cornerRadius = when {
 51	        themeSettings.disableSplicedColumnGroupCornerRadius -> 0.dp
 52	        themeSettings.overrideBaseCardCornerRadius -> themeSettings.baseCardCornerRadius.dp
 53	        else -> 16.dp
 54	    }
 55	    val border = if (themeSettings.overrideBaseCardBorder) {
 56	        val configuredColor = if (LegadoTheme.isDark) {
 57	            themeSettings.baseCardBorderColorNight
 58	        } else {
 59	            themeSettings.baseCardBorderColor
 60	        }
 61	        BorderStroke(
 62	            themeSettings.baseCardBorderWidth.dp,
 63	            configuredColor.takeIf { it != 0 }?.let(::Color)
 64	                ?: LegadoTheme.colorScheme.outlineVariant
 65	        )
 66	    } else {
 67	        null
 68	    }
 69	    // 组内序号只在同一轮组合里被读写，所以用普通持有者：换成 mutableStateOf 会让每轮组合都
 70	    // 重新失效别的作用域，画面不变却持续重组。
 71	    val currentIndex = remember { IntArray(1) }
 72	
 73	    val groupState = remember(enableItemDivider) {
 74	        SplicedColumnGroupState(
 75	            enableItemDivider = enableItemDivider,
 76	            currentIndex = { currentIndex[0] },
 77	            incrementIndex = { currentIndex[0]++ }
 78	        )
 79	    }
 80	
 81	    Column(modifier = modifier.padding(top = 8.dp, bottom = 8.dp)) {
 82	        if (title.isNotEmpty()) {
 83	            AdaptiveTitle(
 84	                text = title,
 85	                modifier = Modifier.padding(start = 16.dp, bottom = 8.dp)
 86	            )
 87	        }
 88	
 89	        CompositionLocalProvider(LocalSplicedColumnGroupState provides groupState) {
 90	            if (ThemeResolver.isMiuixEngine(composeEngine)) {
 91	                MiuixCard(
 92	                    modifier = Modifier.then(
 93	                        border?.let { Modifier.border(it, RoundedCornerShape(cornerRadius)) }
 94	                            ?: Modifier
 95	                    ),
 96	                    cornerRadius = cornerRadius,
 97	                ) {
 98	                    Box(
 99	                        modifier = Modifier
100	                            .fillMaxWidth()
101	                            .animateContentSize()
102	                            .clip(RoundedCornerShape(cornerRadius))
103	                    ) {
104	                        Spacer(
105	                            modifier = Modifier
106	                                .matchParentSize()
107	                                .appContainerBackground(AppContainerBackgroundType.Large)
108	                        )
109	                        Column(modifier = Modifier.fillMaxWidth()) {
110	                            currentIndex[0] = 0
111	                            items()
112	                        }
113	                    }
114	                }
115	            } else {
116	                Box(
117	                    modifier = Modifier
118	                        .fillMaxWidth()
119	                        .animateContentSize()
120	                        .clip(RoundedCornerShape(cornerRadius))
121	                ) {
122	                    Spacer(
123	                        modifier = Modifier
124	                            .matchParentSize()
125	                            .appContainerBackground(AppContainerBackgroundType.Large)
126	                    )
127	                    Column(
128	                        modifier = Modifier.fillMaxWidth(),
129	                        verticalArrangement = Arrangement.spacedBy(2.dp)
130	                    ) {
131	                        currentIndex[0] = 0
132	                        items()
133	                    }
134	                }
135	            }
136	        }
137	    }
138	}
139	
140	@Composable
141	fun SplicedColumnDivider() {
142	    val groupState = LocalSplicedColumnGroupState.current
143	    if (groupState.enableItemDivider && groupState.currentIndex() > 0) {
144	        SettingItemDivider()
145	    }
146	    groupState.incrementIndex()
147	}
148	
149	@Composable
150	fun SettingItemWithDivider(
151	    modifier: Modifier = Modifier,
152	    content: @Composable ColumnScope.() -> Unit
153	) {
154	    val groupState = LocalSplicedColumnGroupState.current
155	    if (groupState.enableItemDivider && groupState.currentIndex() > 0) {
156	        SettingItemDivider()
157	    }
158	    Column(modifier = modifier.fillMaxWidth()) {
159	        groupState.incrementIndex()
160	        content()
161	    }
162	}

```

### 1.4 SettingItemDivider 完整源码（46 行）

三个参数取值来源：`thickness = themeSettings.itemDividerWidth.dp`（`ui/widget/components/divider/SettingItemDivider.kt:25`）、`lengthPercent = themeSettings.itemDividerLength / 100f`（`:26`）、`dividerColor` 非 0 取 `Color(themeSettings.itemDividerColor)`，为 0 时兜底 `Color.Gray.copy(alpha = 0.3f)`（`:27`–`:31`）。开关：`if (!themeSettings.enableItemDivider) return`（`:23`）。

```kotlin
  1	package io.legado.app.ui.widget.components.divider
  2	
  3	import androidx.compose.foundation.background
  4	import androidx.compose.foundation.layout.Box
  5	import androidx.compose.foundation.layout.fillMaxWidth
  6	import androidx.compose.foundation.layout.height
  7	import androidx.compose.foundation.layout.padding
  8	import androidx.compose.foundation.shape.CircleShape
  9	import androidx.compose.runtime.Composable
 10	import androidx.compose.ui.Alignment
 11	import androidx.compose.ui.Modifier
 12	import androidx.compose.ui.draw.clip
 13	import androidx.compose.ui.graphics.Color
 14	import androidx.compose.ui.unit.Dp
 15	import androidx.compose.ui.unit.dp
 16	import io.legado.app.ui.theme.LocalAppUiConfiguration
 17	
 18	@Composable
 19	fun SettingItemDivider(
 20	    modifier: Modifier = Modifier
 21	) {
 22	    val themeSettings = LocalAppUiConfiguration.current.theme
 23	    if (!themeSettings.enableItemDivider) return
 24	
 25	    val thickness = themeSettings.itemDividerWidth.dp
 26	    val lengthPercent = themeSettings.itemDividerLength / 100f
 27	    val dividerColor = if (themeSettings.itemDividerColor != 0) {
 28	        Color(themeSettings.itemDividerColor)
 29	    } else {
 30	        Color.Gray.copy(alpha = 0.3f)
 31	    }
 32	
 33	    Box(
 34	        modifier = modifier
 35	            .fillMaxWidth(),
 36	        contentAlignment = Alignment.Center
 37	    ) {
 38	        Box(
 39	            modifier = Modifier
 40	                .fillMaxWidth(lengthPercent)
 41	                .height(thickness)
 42	                .clip(CircleShape)
 43	                .background(dividerColor)
 44	        )
 45	    }
 46	}

```

### 1.5 阅读域 RoundedCornerShape 24 处与变量定义

`ui/book/read/` 共 24 处；变量定义追到：`ui/book/read/ReadAloudCapsule.kt:202: val cornerRadius = (24f + 4f * expansion).dp`；`ui/book/read/ReadBookMenuBar.kt:419: val mainCorner = state.menuConfig.readMenuBottomCornerRadius.dp`，同文件 `:431: val corner = lerp(bottomTopCorner, 28.dp, morphProgress)`；`ui/book/read/sheet/CastSheetCard.kt:58: val corner = (config?.readMenuBottomCornerRadius ?: 28).dp`。

关于 `ui/book/read/sheet/` 目录：实测非零命中 11 处（`AiCastDialogSheet.kt:546`、`:586`，`CastSheetCard.kt:59`，`MarkingSheet.kt:367`，`ReaderAudioDownloadSheet.kt:391`，`ReaderBookSheet.kt:572`、`:639`、`:1040`，`TextProcessingSheet.kt:158`、`:515`、`:558`）。与参照段落「本文写作时判断该目录内零命中」不一致，具体差异为上述 11 处；不予采信参照判断。

**本项命令与原始输出摘录**

```text
[shapes usage]
=== grep Shapes( ui/theme ===
ui/theme/ThemeComponents.kt:283:        shapes = Shapes()
=== Shapes() contexts ===
ui/theme/ThemeComponents.kt-280-        colorScheme = colorScheme,
ui/theme/ThemeComponents.kt-281-        typography = materialTypography,
ui/theme/ThemeComponents.kt-282-        motionScheme = MotionScheme.expressive(),
ui/theme/ThemeComponents.kt:283:        shapes = Shapes()
ui/theme/ThemeComponents.kt-284-    ) {
ui/theme/ThemeComponents.kt-285-        val legadoTypography = remember(materialTypography, customFontFamily) {
ui/theme/ThemeComponents.kt-286-            materialTypography.toLegadoTypography().withFont(customFontFamily)
--
ui/widget/components/menuItem/RoundDropdownMenu.kt-97-                    colorScheme = colorScheme,
ui/widget/components/menuItem/RoundDropdownMenu.kt-98-                    typography = Typography(),
ui/widget/components/menuItem/RoundDropdownMenu.kt-99-                    motionScheme = MotionScheme.expressive(),
ui/widget/components/menuItem/RoundDropdownMenu.kt:100:                    shapes = Shapes()
ui/widget/components/menuItem/RoundDropdownMenu.kt-101-                ) {
ui/widget/components/menuItem/RoundDropdownMenu.kt-102-                    Column(
ui/widget/components/menuItem/RoundDropdownMenu.kt-103-                        verticalArrangement = Arrangement.spacedBy(verticalSpacing)
--
ui/widget/components/menuItem/RoundDropdownMenu.kt-176-                    colorScheme = colorScheme,
ui/widget/components/menuItem/RoundDropdownMenu.kt-177-                    typography = Typography(),
ui/widget/components/menuItem/RoundDropdownMenu.kt-178-                    motionScheme = MotionScheme.expressive(),
ui/widget/components/menuItem/RoundDropdownMenu.kt:179:                    shapes = Shapes()
ui/widget/components/menuItem/RoundDropdownMenu.kt-180-                ) {
ui/widget/components/menuItem/RoundDropdownMenu.kt-181-                    LazyMenuViewport(menuWidth, viewportHeight) {
ui/widget/components/menuItem/RoundDropdownMenu.kt-182-                        LazyColumn(verticalArrangement = Arrangement.spacedBy(verticalSpacing)) {
--
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-140-                colorScheme = colorScheme,
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-141-                typography = Typography(),
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-142-                motionScheme = MotionScheme.expressive(),
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:143:                shapes = Shapes()
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-144-            ) {
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-145-                ModalBottomSheet(
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt-146-                    onDismissRequest = onDismissRequest,
=== MaterialTheme.shapes lines ===
./ui/book/import/local/ImportBookScreen.kt:474:                            .clip(MaterialTheme.shapes.small)
./ui/book/import/remote/RemoteBookScreen.kt:609:                            .clip(MaterialTheme.shapes.small)
./ui/config/themeConfig/LauncherIconPickerSheet.kt:85:                            .clip(MaterialTheme.shapes.large)
./ui/config/themeConfig/LauncherIconPickerSheet.kt:97:                                        shape = MaterialTheme.shapes.large
./ui/config/themeConfig/ThemeConfigScreen.kt:1216:            shape = MaterialTheme.shapes.large,
./ui/theme/ThemeColorSchemeOverride.kt:161:                shapes = MaterialTheme.shapes
./ui/widget/components/image/sourceIcon/SourceIcon.kt:99:        modifier = modifier.clip(MaterialTheme.shapes.medium),
./ui/widget/components/menuItem/RoundDropdownMenu.kt:56:    shape: Shape = MaterialTheme.shapes.medium,
./ui/widget/components/menuItem/RoundDropdownMenu.kt:119:    shape: Shape = MaterialTheme.shapes.medium,
./ui/widget/components/menuItem/RoundDropdownMenuItem.kt:138:            shape = MaterialTheme.shapes.small,

[rounded corners]
=== read/ 24 ===
ui/book/read/MarkingSelectionMenu.kt:481:            .clip(RoundedCornerShape(12.dp))
ui/book/read/MarkingSelectionMenu.kt:553:            .clip(RoundedCornerShape(16.dp))
ui/book/read/ReadAloudCapsule.kt:290:            shape = RoundedCornerShape(cornerRadius),
ui/book/read/ReadBookMenuBar.kt:193:        val brightnessShape = RoundedCornerShape(40.dp)
ui/book/read/ReadBookMenuBar.kt:435:            RoundedCornerShape(mainCorner)
ui/book/read/ReadBookMenuBar.kt:437:            RoundedCornerShape(
ui/book/read/ReadBookMenuBar.kt:445:        RoundedCornerShape(mainCorner)
ui/book/read/ReadBookMenuBar.kt:447:        RoundedCornerShape(topStart = mainCorner, topEnd = mainCorner)
ui/book/read/ReadBookMenuBarSearch.kt:150:        .clip(RoundedCornerShape(16.dp))
ui/book/read/ReadBookMenuBarTitle.kt:499:    val pillShape = RoundedCornerShape(50)
ui/book/read/ReadBookMenuBarTitle.kt:833:    val pillShape = RoundedCornerShape(50)
ui/book/read/ReadBookMenuBarTool.kt:425:                        RoundedCornerShape(8.dp),
ui/book/read/sheet/AiCastDialogSheet.kt:546:                                        .clip(RoundedCornerShape(12.dp))
ui/book/read/sheet/AiCastDialogSheet.kt:586:                                    .clip(RoundedCornerShape(12.dp))
ui/book/read/sheet/CastSheetCard.kt:59:    val shape = RoundedCornerShape(corner)
ui/book/read/sheet/MarkingSheet.kt:367:                    .clip(RoundedCornerShape(8.dp))
ui/book/read/sheet/ReaderAudioDownloadSheet.kt:391:                .clip(RoundedCornerShape(3.dp)),
ui/book/read/sheet/ReaderBookSheet.kt:572:    val shape = RoundedCornerShape(10.dp)
ui/book/read/sheet/ReaderBookSheet.kt:639:            .clip(RoundedCornerShape(10.dp))
ui/book/read/sheet/ReaderBookSheet.kt:1040:            .clip(RoundedCornerShape(8.dp))
ui/book/read/sheet/TextProcessingSheet.kt:158:                            .clip(RoundedCornerShape(6.dp))
ui/book/read/sheet/TextProcessingSheet.kt:515:    val shape = RoundedCornerShape(10.dp)
ui/book/read/sheet/TextProcessingSheet.kt:558:            .clip(RoundedCornerShape(10.dp))
ui/book/read/TranslationThinkingCapsule.kt:45:            shape = RoundedCornerShape(24.dp),
=== sheet/ ===
ui/book/read/sheet/AiCastDialogSheet.kt:546:                                        .clip(RoundedCornerShape(12.dp))
ui/book/read/sheet/AiCastDialogSheet.kt:586:                                    .clip(RoundedCornerShape(12.dp))
ui/book/read/sheet/CastSheetCard.kt:59:    val shape = RoundedCornerShape(corner)
ui/book/read/sheet/MarkingSheet.kt:367:                    .clip(RoundedCornerShape(8.dp))
ui/book/read/sheet/ReaderAudioDownloadSheet.kt:391:                .clip(RoundedCornerShape(3.dp)),
ui/book/read/sheet/ReaderBookSheet.kt:572:    val shape = RoundedCornerShape(10.dp)
ui/book/read/sheet/ReaderBookSheet.kt:639:            .clip(RoundedCornerShape(10.dp))
ui/book/read/sheet/ReaderBookSheet.kt:1040:            .clip(RoundedCornerShape(8.dp))
ui/book/read/sheet/TextProcessingSheet.kt:158:                            .clip(RoundedCornerShape(6.dp))
ui/book/read/sheet/TextProcessingSheet.kt:515:    val shape = RoundedCornerShape(10.dp)
ui/book/read/sheet/TextProcessingSheet.kt:558:            .clip(RoundedCornerShape(10.dp))
=== variable defs ===
ui/book/read/ReadAloudCapsule.kt:202:    val cornerRadius = (24f + 4f * expansion).dp
ui/book/read/ReadBookMenuBar.kt:419:    val mainCorner = state.menuConfig.readMenuBottomCornerRadius.dp
ui/book/read/ReadBookMenuBar.kt:431:    val corner = lerp(bottomTopCorner, 28.dp, morphProgress)
ui/book/read/sheet/CastSheetCard.kt:58:    val corner = (config?.readMenuBottomCornerRadius ?: 28).dp

[m3 defaults search]
--- find material3 cache ---
--- version ---
7:# Compose 整条线必须同版本。material3 1.5.0-alpha29 传递要求 foundation 1.13.0-alpha01，
57:material3 = "1.5.0-beta01"
58:material3IconsExtended = "1.7.8"
115:androidx-compose-adaptive = { module = "androidx.compose.material3.adaptive:adaptive", version.ref = "adaptive" }
116:androidx-compose-adaptive-layout = { module = "androidx.compose.material3.adaptive:adaptive-layout", version.ref = "adaptiveLayout" }
117:androidx-compose-adaptive-navigation = { module = "androidx.compose.material3.adaptive:adaptive-navigation", version.ref = "adaptiveNavigation" }
130:compose-materialIcons = { group = "androidx.compose.material", name = "material-icons-extended", version.ref = "material3IconsExtended" }
131:androidx-compose-material3 = { group = "androidx.compose.material3", name = "material3", version.ref = "material3" }

```

## 第 2 项：上游形状设置的字段与控件

### 2.1 ThemeSettings 形状字段（全文 116 行见原始输出）

| 字段名 | 类型 | 默认值 | 行号 |
| --- | --- | --- | --- |
| `containerOpacity` | Int | 100 | `domain/model/settings/ThemeSettings.kt:27` |
| `overrideBaseCardCornerRadius` | Boolean | false | `domain/model/settings/ThemeSettings.kt:28` |
| `baseCardCornerRadius` | Float | 16f | `domain/model/settings/ThemeSettings.kt:29` |
| `overrideBaseCardBorder` | Boolean | false | `domain/model/settings/ThemeSettings.kt:30` |
| `baseCardBorderWidth` | Float | 1f | `domain/model/settings/ThemeSettings.kt:31` |
| `baseCardBorderColor` | Int | 0 | `domain/model/settings/ThemeSettings.kt:32` |
| `baseCardBorderColorNight` | Int | 0 | `domain/model/settings/ThemeSettings.kt:33` |
| `disableSplicedColumnGroupCornerRadius` | Boolean | false | `domain/model/settings/ThemeSettings.kt:34` |
| `enableItemDivider` | Boolean | false | `domain/model/settings/ThemeSettings.kt:63` |
| `itemDividerWidth` | Float | 1f | `domain/model/settings/ThemeSettings.kt:64` |
| `itemDividerLength` | Float | 80f | `domain/model/settings/ThemeSettings.kt:65` |
| `itemDividerColor` | Int | 0 | `domain/model/settings/ThemeSettings.kt:66` |

十二个字段全部存在，无零命中项。

### 2.2 ThemeConfigScreen 形状控件（源码 `ui/config/themeConfig/ThemeConfigScreen.kt:585`–`:710`，逐行原文见原始输出）

| 控件 | 类型 | 标题字符串键 | 值域 | steps | 默认值 | 联动显隐条件 |
| --- | --- | --- | --- | --- | --- | --- |
| 容器背景不透明度 | Slider | `container_opacity`（`:586`） | 0f..100f（`:593`） | 未设置（`:585`–`:597` 无 steps） | 100f（`:592`） | 无 |
| 关闭设置分组圆角 | Switch | `disable_spliced_group_corner_radius`（`:599`） | — | — | `theme.disableSplicedColumnGroupCornerRadius`（`:601`） | 无 |
| 覆盖卡片圆角 | Switch | `base_card_corner_radius_override`（`:609`） | — | — | `theme.overrideBaseCardCornerRadius`（`:611`） | 无 |
| 卡片圆角 | Slider | `base_card_corner_radius`（`:618`） | 0f..40f（`:622`） | 79（`:623`） | 16f（`:621`） | `AnimatedVisibility(visible = theme.overrideBaseCardCornerRadius)`（`:616`） |
| 覆盖卡片边框 | Switch | `base_card_border_override`（`:631`） | — | — | `theme.overrideBaseCardBorder`（`:633`） | 无 |
| 边框宽度 | Slider | `border_width`（`:641`） | 0f..5f（`:645`） | 49（`:646`） | 1f（`:644`） | `AnimatedVisibility(visible = theme.overrideBaseCardBorder)`（`:638`） |
| 日間卡片边框颜色 | 颜色行（BaseCardBorderColorSettingItem） | `base_card_border_color_day`（`:653`） | 点击打开 `ThemeConfigSheet.BaseCardBorderColor(false)`（`:658`） | — | — | 同上 `AnimatedVisibility(visible = theme.overrideBaseCardBorder)` |
| 夜间卡片边框颜色 | 颜色行 | `base_card_border_color_night`（`:664`） | 点击打开 `ThemeConfigSheet.BaseCardBorderColor(true)`（`:669`） | — | — | 同上 |
| 显示分隔线 | Switch | `show_divider_line`（`:677`） | — | — | `theme.enableItemDivider`（`:678`） | 无 |
| 分割线粗细 | Slider | `theme_config_divider_width`（`:685`） | 0f..5f（`:689`） | 49（`:690`） | 1f（`:688`） | `if (theme.enableItemDivider)`（`:683`） |
| 分割线长度 | Slider | `theme_config_divider_length`（`:697`） | 30f..100f（`:701`） | 14（`:702`） | 80f（`:700`） | 同上 `if (theme.enableItemDivider)` |
| 分隔线颜色 | ClickableSettingItem | `tip_divider_color`（`:708`） | 点击选色（`:710`–`...`） | — | — | 同上 |

逐项验证：圆角滑杆 0f..40f + steps=79 成立（`ThemeConfigScreen.kt:622`–`:623`）；边框宽度滑杆 0f..5f + steps=49 成立（`:645`–`:646`）；分隔线宽度 0f..5f + steps=49（`:689`–`:690`）；分隔线长度 30f..100f + steps=14（`:701`–`:702`），其描述文案为百分比 `"${theme.itemDividerLength.toInt()}%"`（`:698`）。包在 `AnimatedVisibility` 里的滑杆为卡片圆角（`:616`，条件 `theme.overrideBaseCardCornerRadius`）与边框宽度（`:638`，条件 `theme.overrideBaseCardBorder`）；分隔线两段用普通 `if (theme.enableItemDivider)`（`:683`）。

### 2.3 中文与英文文案原文

| 键 | 中文原文（行号） | 英文原文（行号） |
| --- | --- | --- |
| `container_opacity` | 容器背景不透明度（`values-zh-rCN/strings.xml:2023`） | Container Opacity（`values/strings.xml:2080`） |
| `container_opacity_summary` | %d（`:2024`） | %d（`:2081`） |
| `disable_spliced_group_corner_radius` | 关闭设置分组圆角（`:2124`） | Disable setting group corner radius（`:126`） |
| `disable_spliced_group_corner_radius_summary` | 让 SplicedColumnGroup 使用直角外轮廓（`:2125`） | Use square outer corners for SplicedColumnGroup（`:127`） |
| `base_card_corner_radius_override` | 覆盖卡片圆角（`:2117`） | Override card corner radius（`:119`） |
| `base_card_override_summary` | 关闭时保留各卡片的默认值（`:2123`） | When disabled, each card keeps its default value（`:125`） |
| `base_card_corner_radius` | 卡片圆角（`:2118`） | Card corner radius（`:120`） |
| `base_card_border_override` | 覆盖卡片边框（`:2119`） | Override card border（`:121`） |
| `border_width` | 边框粗细（`:2126`） | Border Width（`:128`） |
| `base_card_border_color_day` | 日间卡片边框颜色（`:2120`） | Day card border color（`:122`） |
| `base_card_border_color_night` | 夜间卡片边框颜色（`:2121`） | Night card border color（`:123`） |
| `show_divider_line` | 显示分隔线（`:532`） | Show Divider Lines（`:562`） |
| `theme_config_divider_width` | 分割线粗细（`:1766`） | Divider Width（`:1825`） |
| `theme_config_divider_length` | 分割线长度（`:1767`） | Divider Length（`:1826`） |
| 分隔线颜色键 `tip_divider_color` | 分隔线（`:1437`） | Divider color（`:1494`） |
| 占位键 `click_to_select` | 点击选择（`:44`） | Click to select（`:45`） |

完整行号：中文列的文件均为 `app/src/main/res/values-zh-rCN/strings.xml`，英文列均为 `app/src/main/res/values/strings.xml`。`grep -n 'divider|corner|border'` 补全的其他键见原始输出（含 `border_setting`、`show_container_border`、`base_card_border_color_default`、`border_style` 等）。

### 2.4 偏好键名（constant/PreferKey.kt）

| 字段 | 键字符串原文 | 行号 |
| --- | --- | --- |
| `containerOpacity` | `"containerOpacity"` | `constant/PreferKey.kt:228` |
| `overrideBaseCardCornerRadius` | `"overrideBaseCardCornerRadius"` | `constant/PreferKey.kt:229` |
| `baseCardCornerRadius` | `"baseCardCornerRadius"` | `constant/PreferKey.kt:230` |
| `overrideBaseCardBorder` | `"overrideBaseCardBorder"` | `constant/PreferKey.kt:231` |
| `baseCardBorderWidth` | `"baseCardBorderWidth"` | `constant/PreferKey.kt:232` |
| `baseCardBorderColor` | `"baseCardBorderColor"` | `constant/PreferKey.kt:233` |
| `baseCardBorderColorNight` | `"baseCardBorderColorNight"` | `constant/PreferKey.kt:234` |
| `disableSplicedColumnGroupCornerRadius` | `"disableSplicedColumnGroupCornerRadius"` | `constant/PreferKey.kt:235` |
| `enableItemDivider` | `"enableItemDivider"` | `constant/PreferKey.kt:269` |
| `itemDividerWidth` | `"itemDividerWidth"` | `constant/PreferKey.kt:277` |
| `itemDividerLength` | `"itemDividerLength"` | `constant/PreferKey.kt:278` |
| `itemDividerColor` | `"itemDividerColor"` | `constant/PreferKey.kt:279` |

### 2.5 ThemeExportData 形状字段（全文 120 行，形状段见原始输出）

| 字段 | 类型 | 默认值 | 行号 |
| --- | --- | --- | --- |
| `containerOpacity` | Int | 100 | `domain/model/settings/ThemeExportData.kt:39` |
| `overrideBaseCardCornerRadius` | Boolean | false | `domain/model/settings/ThemeExportData.kt:40` |
| `baseCardCornerRadius` | Float | 16f | `domain/model/settings/ThemeExportData.kt:41` |
| `overrideBaseCardBorder` | Boolean | false | `domain/model/settings/ThemeExportData.kt:42` |
| `baseCardBorderWidth` | Float | 1f | `domain/model/settings/ThemeExportData.kt:43` |
| `baseCardBorderColor` | Int | 0 | `domain/model/settings/ThemeExportData.kt:44` |
| `baseCardBorderColorNight` | Int | 0 | `domain/model/settings/ThemeExportData.kt:45` |
| `disableSplicedColumnGroupCornerRadius` | Boolean | false | `domain/model/settings/ThemeExportData.kt:46` |
| `enableItemDivider` | Boolean | false | `domain/model/settings/ThemeExportData.kt:47` |
| `itemDividerWidth` | Float | 1f | `domain/model/settings/ThemeExportData.kt:48` |
| `itemDividerLength` | Float | 80f | `domain/model/settings/ThemeExportData.kt:49` |
| `itemDividerColor` | Int | 0 | `domain/model/settings/ThemeExportData.kt:50` |

### 2.6 读写链

`FeatureSettingsRepositories.kt` 读（`compatDs*`，带默认值）：`containerOpacity` 默认 100（`:376`）、`overrideBaseCardCornerRadius` 默认 false（`:377`–`:378`）、`baseCardCornerRadius` 默认 16f（`:379`）、`overrideBaseCardBorder` 默认 false（`:380`）、`baseCardBorderWidth` 默认 1f（`:381`）、`baseCardBorderColor` 默认 0（`:382`）、`baseCardBorderColorNight` 默认 0（`:383`）、`disableSplicedColumnGroupCornerRadius` 默认 false（`:384`–`:385`）；`enableItemDivider` 默认 false（`:417`）、`itemDividerWidth` 默认 1f（`:418`）、`itemDividerLength` 默认 80f（`:419`）、`itemDividerColor` 默认 0（`:420`）。写（键名 `PreferKey.* to 值`）：`:461`–`:468`、`:496`–`:499`。

`ThemePackageSettingsRepository.kt` 读（`int/boolean/float(PreferKey.x, 默认)`）：`:50`–`:64`；写：`:195`–`:207`。

**本项命令与原始输出摘录**

```text
[ThemeSettings.kt 全文]
  1	package io.legado.app.domain.model.settings
  2	
  3	data class ThemeSettings(
  4	    val appTheme: String = "0",
  5	    val useMiuixMonet: Boolean = false,
  6	    val isPureBlack: Boolean = false,
  7	    val paletteStyle: String = "tonalSpot",
  8	    val materialVersion: String = "material3",
  9	    val customContrast: String = "Default",
 10	    val customMode: String = "tonalSpot",
 11	    val appFontPath: String? = null,
 12	    val customPrimary: Int = 0,
 13	    val customNightPrimary: Int = 0,
 14	    val enableDeepPersonalization: Boolean = false,
 15	    val themeColor: Int = 0,
 16	    val secondaryThemeColor: Int = 0,
 17	    val primaryTextColor: Int = 0,
 18	    val secondaryTextColor: Int = 0,
 19	    val themeBackgroundColor: Int = 0,
 20	    val labelContainerColor: Int = 0,
 21	    val themeColorNight: Int = 0,
 22	    val secondaryThemeColorNight: Int = 0,
 23	    val primaryTextColorNight: Int = 0,
 24	    val secondaryTextColorNight: Int = 0,
 25	    val themeBackgroundColorNight: Int = 0,
 26	    val labelContainerColorNight: Int = 0,
 27	    val containerOpacity: Int = 100,
 28	    val overrideBaseCardCornerRadius: Boolean = false,
 29	    val baseCardCornerRadius: Float = 16f,
 30	    val overrideBaseCardBorder: Boolean = false,
 31	    val baseCardBorderWidth: Float = 1f,
 32	    val baseCardBorderColor: Int = 0,
 33	    val baseCardBorderColorNight: Int = 0,
 34	    val disableSplicedColumnGroupCornerRadius: Boolean = false,
 35	    val topBarOpacity: Int = 100,
 36	    val bottomBarOpacity: Int = 100,
 37	    val enableBlur: Boolean = false,
 38	    val enableProgressiveBlur: Boolean = false,
 39	    val topBarBlurRadius: Int = 24,
 40	    val bottomBarBlurRadius: Int = 8,
 41	    val topBarBlurAlpha: Int = 73,
 42	    val bottomBarBlurAlpha: Int = 40,
 43	    val bottomBarLensRadius: Float = 24f,
 44	    val useFlexibleTopAppBar: Boolean = true,
 45	    val topBarButtonStyle: String = "tonal",
 46	    val mergeTopBarActions: Boolean = false,
 47	    val bookInfoFollowCoverColor: Boolean = true,
 48	    val bookInfoNetworkCoverBackground: String = "on",
 49	    val bookInfoDefaultCoverBackground: String = "on",
 50	    val bookInfoAuthorSearchFallback: Boolean = false,
 51	    val bookInfoInputColor: Int = 0,
 52	    val backgroundImageLight: String? = null,
 53	    val backgroundImageDark: String? = null,
 54	    val backgroundImageBlurring: Int = 0,
 55	    val backgroundImageDarkBlurring: Int = 0,
 56	    val largeContainerBackgroundImageLight: String? = null,
 57	    val largeContainerBackgroundImageDark: String? = null,
 58	    val itemBackgroundImageLight: String? = null,
 59	    val itemBackgroundImageDark: String? = null,
 60	    val enableContainerBackgroundImage: Boolean = false,
 61	    val appColumnBackgroundOpacity: Int = 100,
 62	    val glassCardBackgroundOpacity: Int = 100,
 63	    val enableItemDivider: Boolean = false,
 64	    val itemDividerWidth: Float = 1f,
 65	    val itemDividerLength: Float = 80f,
 66	    val itemDividerColor: Int = 0,
 67	    val eyeProtectionEnabled: Boolean = false,
 68	    val colorTemperature: Int = 50,
 69	    val eyeProtectionAutoNight: Boolean = false,
 70	    val eyeProtectionSchedule: Boolean = false,
 71	    val eyeProtectionStartTime: String = "22:00",
 72	    val eyeProtectionEndTime: String = "07:00",
 73	    val showRefactorTip: Boolean = true,
 74	    val enableCustomTagColors: Boolean = false,
 75	    val customTagColorsJson: String? = null,
 76	)
 77	
 78	val ThemeSettings.isEyeProtectionConfigured: Boolean
 79	    get() = eyeProtectionEnabled || eyeProtectionAutoNight
 80	
 81	data class ThemeCustomColors(
 82	    val primary: Int,
 83	    val secondary: Int,
 84	    val primaryText: Int,
 85	    val secondaryText: Int,
 86	    val background: Int,
 87	    val labelContainer: Int,
 88	) {
 89	    val hasCustomColor: Boolean
 90	        get() = primary != 0 || secondary != 0 || primaryText != 0 ||
 91	            secondaryText != 0 || background != 0 || labelContainer != 0
 92	}
 93	
 94	fun ThemeSettings.customColors(isDark: Boolean): ThemeCustomColors =
 95	    if (isDark) {
 96	        ThemeCustomColors(
 97	            primary = themeColorNight.takeIf { it != 0 } ?: themeColor,
 98	            secondary = secondaryThemeColorNight.takeIf { it != 0 } ?: secondaryThemeColor,
 99	            primaryText = primaryTextColorNight.takeIf { it != 0 } ?: primaryTextColor,
100	            secondaryText = secondaryTextColorNight.takeIf { it != 0 } ?: secondaryTextColor,
101	            background = themeBackgroundColorNight.takeIf { it != 0 } ?: themeBackgroundColor,
102	            labelContainer = labelContainerColorNight.takeIf { it != 0 } ?: labelContainerColor,
103	        )
104	    } else {
105	        ThemeCustomColors(
106	            primary = themeColor,
107	            secondary = secondaryThemeColor,
108	            primaryText = primaryTextColor,
109	            secondaryText = secondaryTextColor,
110	            background = themeBackgroundColor,
111	            labelContainer = labelContainerColor,
112	        )
113	    }
114	
115	fun ThemeSettings.hasBackgroundImage(isDark: Boolean): Boolean =
116	    if (isDark) !backgroundImageDark.isNullOrBlank() else !backgroundImageLight.isNullOrBlank()

[ThemeConfigScreen 575-710]
 575	                                        ThemeConfigIntent.ShowSheet(
 576	                                            ThemeConfigSheet.BackgroundImage(
 577	                                                BackgroundImageTarget.Item
 578	                                            )
 579	                                        )
 580	                                    )
 581	                                }
 582	                            )
 583	                        }
 584	                    }
 585	                    SliderSettingItem(
 586	                            title = stringResource(R.string.container_opacity),
 587	                            description = stringResource(
 588	                                R.string.container_opacity_summary,
 589	                                theme.containerOpacity
 590	                            ),
 591	                            value = theme.containerOpacity.toFloat(),
 592	                            defaultValue = 100f,
 593	                            valueRange = 0f..100f,
 594	                            onValueChange = { value ->
 595	                                updateTheme { it.copy(containerOpacity = value.toInt()) }
 596	                            }
 597	                    )
 598	                    SwitchSettingItem(
 599	                        title = stringResource(R.string.disable_spliced_group_corner_radius),
 600	                        description = stringResource(R.string.disable_spliced_group_corner_radius_summary),
 601	                        checked = theme.disableSplicedColumnGroupCornerRadius,
 602	                        onCheckedChange = { value ->
 603	                            updateTheme {
 604	                                it.copy(disableSplicedColumnGroupCornerRadius = value)
 605	                            }
 606	                        }
 607	                    )
 608	                    SwitchSettingItem(
 609	                        title = stringResource(R.string.base_card_corner_radius_override),
 610	                        description = stringResource(R.string.base_card_override_summary),
 611	                        checked = theme.overrideBaseCardCornerRadius,
 612	                        onCheckedChange = { value ->
 613	                            updateTheme { it.copy(overrideBaseCardCornerRadius = value) }
 614	                        }
 615	                    )
 616	                    AnimatedVisibility(visible = theme.overrideBaseCardCornerRadius) {
 617	                        SliderSettingItem(
 618	                            title = stringResource(R.string.base_card_corner_radius),
 619	                            description = "${theme.baseCardCornerRadius}dp",
 620	                            value = theme.baseCardCornerRadius,
 621	                            defaultValue = 16f,
 622	                            valueRange = 0f..40f,
 623	                            steps = 79,
 624	                            decimal = true,
 625	                            onValueChange = { value ->
 626	                                updateTheme { it.copy(baseCardCornerRadius = value) }
 627	                            }
 628	                        )
 629	                    }
 630	                    SwitchSettingItem(
 631	                        title = stringResource(R.string.base_card_border_override),
 632	                        description = stringResource(R.string.base_card_override_summary),
 633	                        checked = theme.overrideBaseCardBorder,
 634	                        onCheckedChange = { value ->
 635	                            updateTheme { it.copy(overrideBaseCardBorder = value) }
 636	                        }
 637	                    )
 638	                    AnimatedVisibility(visible = theme.overrideBaseCardBorder) {
 639	                        Column {
 640	                            SliderSettingItem(
 641	                                title = stringResource(R.string.border_width),
 642	                                description = "${theme.baseCardBorderWidth}dp",
 643	                                value = theme.baseCardBorderWidth,
 644	                                defaultValue = 1f,
 645	                                valueRange = 0f..5f,
 646	                                steps = 49,
 647	                                decimal = true,
 648	                                onValueChange = { value ->
 649	                                    updateTheme { it.copy(baseCardBorderWidth = value) }
 650	                                }
 651	                            )
 652	                            BaseCardBorderColorSettingItem(
 653	                                title = stringResource(R.string.base_card_border_color_day),
 654	                                color = theme.baseCardBorderColor,
 655	                                onClick = {
 656	                                    onIntent(
 657	                                        ThemeConfigIntent.ShowSheet(
 658	                                            ThemeConfigSheet.BaseCardBorderColor(false)
 659	                                        )
 660	                                    )
 661	                                }
 662	                            )
 663	                            BaseCardBorderColorSettingItem(
 664	                                title = stringResource(R.string.base_card_border_color_night),
 665	                                color = theme.baseCardBorderColorNight,
 666	                                onClick = {
 667	                                    onIntent(
 668	                                        ThemeConfigIntent.ShowSheet(
 669	                                            ThemeConfigSheet.BaseCardBorderColor(true)
 670	                                        )
 671	                                    )
 672	                                }
 673	                            )
 674	                        }
 675	                    }
 676	                    SwitchSettingItem(
 677	                        title = stringResource(R.string.show_divider_line),
 678	                        checked = theme.enableItemDivider,
 679	                        onCheckedChange = { value ->
 680	                            updateTheme { it.copy(enableItemDivider = value) }
 681	                        }
 682	                    )
 683	                    if (theme.enableItemDivider) {
 684	                        SliderSettingItem(
 685	                            title = stringResource(R.string.theme_config_divider_width),
 686	                            description = "${theme.itemDividerWidth}dp",
 687	                            value = theme.itemDividerWidth,
 688	                            defaultValue = 1f,
 689	                            valueRange = 0f..5f,
 690	                            steps = 49,
 691	                            decimal = true,
 692	                            onValueChange = { value ->
 693	                                updateTheme { it.copy(itemDividerWidth = value) }
 694	                            }
 695	                        )
 696	                        SliderSettingItem(
 697	                            title = stringResource(R.string.theme_config_divider_length),
 698	                            description = "${theme.itemDividerLength.toInt()}%",
 699	                            value = theme.itemDividerLength,
 700	                            defaultValue = 80f,
 701	                            valueRange = 30f..100f,
 702	                            steps = 14,
 703	                            onValueChange = { value ->
 704	                                updateTheme { it.copy(itemDividerLength = value) }
 705	                            }
 706	                        )
 707	                        ClickableSettingItem(
 708	                            title = stringResource(R.string.tip_divider_color),
 709	                            option = if (theme.itemDividerColor != 0) "#${Integer.toHexString(theme.itemDividerColor).uppercase()}" else stringResource(R.string.click_to_select),
 710	                            onClick = {

[PreferKey]
228:    const val containerOpacity = "containerOpacity"
229:    const val overrideBaseCardCornerRadius = "overrideBaseCardCornerRadius"
230:    const val baseCardCornerRadius = "baseCardCornerRadius"
231:    const val overrideBaseCardBorder = "overrideBaseCardBorder"
232:    const val baseCardBorderWidth = "baseCardBorderWidth"
233:    const val baseCardBorderColor = "baseCardBorderColor"
234:    const val baseCardBorderColorNight = "baseCardBorderColorNight"
235:    const val disableSplicedColumnGroupCornerRadius = "disableSplicedColumnGroupCornerRadius"
269:    const val enableItemDivider = "enableItemDivider"
277:    const val itemDividerWidth = "itemDividerWidth"
278:    const val itemDividerLength = "itemDividerLength"
279:    const val itemDividerColor = "itemDividerColor"

[zh strings]
44:    <string name="click_to_select">点击选择</string>
532:	<string name="show_divider_line">显示分隔线</string>
917:    <string name="highlight_border_width">边框粗细</string>
1437:    <string name="tip_divider_color">分隔线</string>
1438:    <string name="tip_divider_color_shared_desc">页眉与页脚共用</string>
1766:    <string name="theme_config_divider_width">分割线粗细</string>
1767:    <string name="theme_config_divider_length">分割线长度</string>
2023:    <string name="container_opacity">容器背景不透明度</string>
2024:    <string name="container_opacity_summary">%d</string>
2117:    <string name="base_card_corner_radius_override">覆盖卡片圆角</string>
2118:    <string name="base_card_corner_radius">卡片圆角</string>
2119:    <string name="base_card_border_override">覆盖卡片边框</string>
2120:    <string name="base_card_border_color_day">日间卡片边框颜色</string>
2121:    <string name="base_card_border_color_night">夜间卡片边框颜色</string>
2122:    <string name="base_card_border_color_default">主题默认颜色</string>
2123:    <string name="base_card_override_summary">关闭时保留各卡片的默认值</string>
2124:    <string name="disable_spliced_group_corner_radius">关闭设置分组圆角</string>
2125:    <string name="disable_spliced_group_corner_radius_summary">让 SplicedColumnGroup 使用直角外轮廓</string>
2126:    <string name="border_width">边框粗细</string>
2507:    <string name="read_menu_border_width">宽度</string>

[en strings]
45:    <string name="click_to_select">Click to select</string>
119:    <string name="base_card_corner_radius_override">Override card corner radius</string>
120:    <string name="base_card_corner_radius">Card corner radius</string>
121:    <string name="base_card_border_override">Override card border</string>
122:    <string name="base_card_border_color_day">Day card border color</string>
123:    <string name="base_card_border_color_night">Night card border color</string>
124:    <string name="base_card_border_color_default">Theme default</string>
125:    <string name="base_card_override_summary">When disabled, each card keeps its default value</string>
126:    <string name="disable_spliced_group_corner_radius">Disable setting group corner radius</string>
127:    <string name="disable_spliced_group_corner_radius_summary">Use square outer corners for SplicedColumnGroup</string>
128:    <string name="border_width">Border Width</string>
562:	<string name="show_divider_line">Show Divider Lines</string>
948:    <string name="highlight_border_width">Border Width</string>
1494:    <string name="tip_divider_color">Divider color</string>
1495:    <string name="tip_divider_color_shared_desc">Shared by header and footer</string>
1825:    <string name="theme_config_divider_width">Divider Width</string>
1826:    <string name="theme_config_divider_length">Divider Length</string>
2080:    <string name="container_opacity">Container Opacity</string>
2081:    <string name="container_opacity_summary">%d</string>
2533:    <string name="read_menu_border_width">Width</string>

[ThemeExportData 39-50]
 39	    val containerOpacity: Int = 100,
 40	    val overrideBaseCardCornerRadius: Boolean = false,
 41	    val baseCardCornerRadius: Float = 16f,
 42	    val overrideBaseCardBorder: Boolean = false,
 43	    val baseCardBorderWidth: Float = 1f,
 44	    val baseCardBorderColor: Int = 0,
 45	    val baseCardBorderColorNight: Int = 0,
 46	    val disableSplicedColumnGroupCornerRadius: Boolean = false,
 47	    val enableItemDivider: Boolean = false,
 48	    val itemDividerWidth: Float = 1f,
 49	    val itemDividerLength: Float = 80f,
 50	    val itemDividerColor: Int = 0,

[repositories]
=== FeatureSettingsRepositories read ===
 371	    secondaryThemeColorNight = compatDsInt(PreferKey.secondaryThemeColorNight) ?: 0,
 372	    primaryTextColorNight = compatDsInt(PreferKey.primaryTextColorNight) ?: 0,
 373	    secondaryTextColorNight = compatDsInt(PreferKey.secondaryTextColorNight) ?: 0,
 374	    themeBackgroundColorNight = compatDsInt(PreferKey.themeBackgroundColorNight) ?: 0,
 375	    labelContainerColorNight = compatDsInt(PreferKey.labelContainerColorNight) ?: 0,
 376	    containerOpacity = compatDsInt(PreferKey.containerOpacity) ?: 100,
 377	    overrideBaseCardCornerRadius =
 378	        compatDsBoolean(PreferKey.overrideBaseCardCornerRadius) ?: false,
 379	    baseCardCornerRadius = compatDsFloat(PreferKey.baseCardCornerRadius) ?: 16f,
 380	    overrideBaseCardBorder = compatDsBoolean(PreferKey.overrideBaseCardBorder) ?: false,
 381	    baseCardBorderWidth = compatDsFloat(PreferKey.baseCardBorderWidth) ?: 1f,
 382	    baseCardBorderColor = compatDsInt(PreferKey.baseCardBorderColor) ?: 0,
 383	    baseCardBorderColorNight = compatDsInt(PreferKey.baseCardBorderColorNight) ?: 0,
 384	    disableSplicedColumnGroupCornerRadius =
 385	        compatDsBoolean(PreferKey.disableSplicedColumnGroupCornerRadius) ?: false,
 413	    itemBackgroundImageDark = compatDsString(PreferKey.itemBackgroundImageDark),
 414	    enableContainerBackgroundImage = compatDsBoolean(PreferKey.enableContainerBackgroundImage) ?: false,
 415	    appColumnBackgroundOpacity = compatDsInt(PreferKey.appColumnBackgroundOpacity) ?: 100,
 416	    glassCardBackgroundOpacity = compatDsInt(PreferKey.glassCardBackgroundOpacity) ?: 100,
 417	    enableItemDivider = compatDsBoolean(PreferKey.enableItemDivider) ?: false,
 418	    itemDividerWidth = compatDsFloat(PreferKey.itemDividerWidth) ?: 1f,
 419	    itemDividerLength = compatDsFloat(PreferKey.itemDividerLength) ?: 80f,
 420	    itemDividerColor = compatDsInt(PreferKey.itemDividerColor) ?: 0,
 421	    eyeProtectionEnabled = compatDsBoolean(PreferKey.eyeProtectionEnabled) ?: false,
 422	    colorTemperature = compatDsInt(PreferKey.colorTemperature) ?: 50,
=== FeatureSettingsRepositories write ===
 457	    PreferKey.primaryTextColorNight to primaryTextColorNight,
 458	    PreferKey.secondaryTextColorNight to secondaryTextColorNight,
 459	    PreferKey.themeBackgroundColorNight to themeBackgroundColorNight,
 460	    PreferKey.labelContainerColorNight to labelContainerColorNight,
 461	    PreferKey.containerOpacity to containerOpacity,
 462	    PreferKey.overrideBaseCardCornerRadius to overrideBaseCardCornerRadius,
 463	    PreferKey.baseCardCornerRadius to baseCardCornerRadius,
 464	    PreferKey.overrideBaseCardBorder to overrideBaseCardBorder,
 465	    PreferKey.baseCardBorderWidth to baseCardBorderWidth,
 466	    PreferKey.baseCardBorderColor to baseCardBorderColor,
 467	    PreferKey.baseCardBorderColorNight to baseCardBorderColorNight,
 468	    PreferKey.disableSplicedColumnGroupCornerRadius to disableSplicedColumnGroupCornerRadius,
 469	    PreferKey.topBarOpacity to topBarOpacity,
 470	    PreferKey.bottomBarOpacity to bottomBarOpacity,
 492	    PreferKey.itemBackgroundImageDark to itemBackgroundImageDark,
 493	    PreferKey.enableContainerBackgroundImage to enableContainerBackgroundImage,
 494	    PreferKey.appColumnBackgroundOpacity to appColumnBackgroundOpacity,
 495	    PreferKey.glassCardBackgroundOpacity to glassCardBackgroundOpacity,
 496	    PreferKey.enableItemDivider to enableItemDivider,
 497	    PreferKey.itemDividerWidth to itemDividerWidth,
 498	    PreferKey.itemDividerLength to itemDividerLength,
 499	    PreferKey.itemDividerColor to itemDividerColor,
 500	    PreferKey.eyeProtectionEnabled to eyeProtectionEnabled,
 501	    PreferKey.colorTemperature to colorTemperature,
=== ThemePackageSettingsRepository read ===
  46	        bookInfoAuthorSearchFallback = boolean(
  47	            PreferKey.bookInfoAuthorSearchFallback,
  48	            false,
  49	        ),
  50	        containerOpacity = int(PreferKey.containerOpacity, 100),
  51	        overrideBaseCardCornerRadius = boolean(PreferKey.overrideBaseCardCornerRadius, false),
  52	        baseCardCornerRadius = float(PreferKey.baseCardCornerRadius, 16f),
  53	        overrideBaseCardBorder = boolean(PreferKey.overrideBaseCardBorder, false),
  54	        baseCardBorderWidth = float(PreferKey.baseCardBorderWidth, 1f),
  55	        baseCardBorderColor = int(PreferKey.baseCardBorderColor, 0),
  56	        baseCardBorderColorNight = int(PreferKey.baseCardBorderColorNight, 0),
  57	        disableSplicedColumnGroupCornerRadius = boolean(
  58	            PreferKey.disableSplicedColumnGroupCornerRadius,
  59	            false,
  60	        ),
  61	        enableItemDivider = boolean(PreferKey.enableItemDivider, false),
  62	        itemDividerWidth = float(PreferKey.itemDividerWidth, 1f),
  63	        itemDividerLength = float(PreferKey.itemDividerLength, 80f),
  64	        itemDividerColor = int(PreferKey.itemDividerColor, 0),
  65	        enableBlur = boolean(PreferKey.enableBlur, false),
  66	        enableProgressiveBlur = boolean(PreferKey.enableProgressiveBlur, false),
=== ThemePackageSettingsRepository write ===
 191	                    (data.bookInfoNetworkCoverBackground ?: bookInfoBackground),
 192	                PreferKey.bookInfoDefaultCoverBackground to
 193	                    (data.bookInfoDefaultCoverBackground ?: bookInfoBackground),
 194	                PreferKey.bookInfoAuthorSearchFallback to data.bookInfoAuthorSearchFallback,
 195	                PreferKey.containerOpacity to data.containerOpacity,
 196	                PreferKey.overrideBaseCardCornerRadius to data.overrideBaseCardCornerRadius,
 197	                PreferKey.baseCardCornerRadius to data.baseCardCornerRadius,
 198	                PreferKey.overrideBaseCardBorder to data.overrideBaseCardBorder,
 199	                PreferKey.baseCardBorderWidth to data.baseCardBorderWidth,
 200	                PreferKey.baseCardBorderColor to data.baseCardBorderColor,
 201	                PreferKey.baseCardBorderColorNight to data.baseCardBorderColorNight,
 202	                PreferKey.disableSplicedColumnGroupCornerRadius to
 203	                    data.disableSplicedColumnGroupCornerRadius,
 204	                PreferKey.enableItemDivider to data.enableItemDivider,
 205	                PreferKey.itemDividerWidth to data.itemDividerWidth,
 206	                PreferKey.itemDividerLength to data.itemDividerLength,
 207	                PreferKey.itemDividerColor to data.itemDividerColor,
 208	                PreferKey.enableBlur to data.enableBlur,
 209	                PreferKey.enableProgressiveBlur to data.enableProgressiveBlur,

```


## 第 3 项：本地形状令牌层的实现现状

### 3.2.1 `data/ThemeCardStyle.ets` 全文（带行号，共 176 行）

```
1	/**
2	 * 设置卡片外观的运行时解析。
3	 *
4	 * 上游把这组配置放在 `ThemeSettings`（`domain/model/settings/ThemeSettings.kt:24-31`）里，
5	 * 由 `ui/widget/components/card/GlassCard.kt:77-100` 与
6	 * `ui/widget/components/SplicedColumnGroup.kt:49-70` 消费：
7	 *
8	 * - `containerOpacity`（0..100，默认 100）→ 容器底色 alpha（`GlassCard.kt:155`）
9	 * - `disableSplicedColumnGroupCornerRadius`（默认 false）→ 分组圆角直接压 0
10	 * - `overrideBaseCardCornerRadius` + `baseCardCornerRadius`（0..40，默认 16）→ 覆盖卡片圆角
11	 * - `overrideBaseCardBorder` + `baseCardBorderWidth`（0..5，默认 1）+ 日/夜边框色 → 覆盖卡片边框
12	 *
13	 * 本地 24 处设置分组卡片都是「`theme_surface_secondary` 底 + 圆角 16」的同一种写法，
14	 * 所以这里把四个值解析成组件能直接用的原始类型（数字/颜色串），由 `pages/Index.ets`
15	 * 写进 `AppStorage`，各卡片组件用 `@StorageProp` 读——避免把八个字段逐层透传进二十多个 struct。
16	 */
17	export interface ThemeCardStyleSnapshot {
18	  /** 容器底色不透明度 0..100，默认 100。对齐上游 `containerOpacity`。 */
19	  containerOpacity: number;
20	  /** 关闭设置分组圆角。对齐上游 `disableSplicedColumnGroupCornerRadius`。 */
21	  disableSplicedColumnGroupCornerRadius: boolean;
22	  /** 覆盖卡片圆角总开关。对齐上游 `overrideBaseCardCornerRadius`。 */
23	  overrideBaseCardCornerRadius: boolean;
24	  /** 卡片圆角数值 0..40，默认 16。对齐上游 `baseCardCornerRadius`。 */
25	  baseCardCornerRadius: number;
26	  /** 覆盖卡片边框总开关。对齐上游 `overrideBaseCardBorder`。 */
27	  overrideBaseCardBorder: boolean;
28	  /** 边框宽度 0..5，默认 1。对齐上游 `baseCardBorderWidth`。 */
29	  baseCardBorderWidth: number;
30	  /** 日间边框色，空串表示用默认描边色。对齐上游 `baseCardBorderColor`（上游 0 = 未设置）。 */
31	  baseCardBorderColorDay: string;
32	  /** 夜间边框色，空串表示用默认描边色。对齐上游 `baseCardBorderColorNight`。 */
33	  baseCardBorderColorNight: string;
34	  /** 显示分隔线。对齐上游 `ThemeSettings.kt:63 enableItemDivider`（默认 false）。 */
35	  enableItemDivider: boolean;
36	  /** 分隔线宽度 0..5，默认 1。对齐上游 `ThemeSettings.kt:64 itemDividerWidth`。 */
37	  itemDividerWidth: number;
38	  /** 分隔线长度 30..100（百分比），默认 80。对齐上游 `ThemeSettings.kt:65 itemDividerLength`。 */
39	  itemDividerLength: number;
40	  /** 分隔线颜色，空串表示未设置。对齐上游 `ThemeSettings.kt:66 itemDividerColor`（上游 0 = 未设置）。 */
41	  itemDividerColor: string;
42	}
43	
44	/** 分组卡片的默认圆角，与本地现有 24 处 `borderRadius(16)` 一致。 */
45	export const CARD_RADIUS_DEFAULT: number = 16;
46	/** 卡片圆角上限，对齐上游 `ThemeConfigScreen.kt:617` 滑块的 0..40。 */
47	export const CARD_RADIUS_MIN: number = 0;
48	export const CARD_RADIUS_MAX: number = 40;
49	/** 边框宽度区间，对齐上游 `ThemeConfigScreen.kt:640` 滑块的 0..5。 */
50	export const CARD_BORDER_WIDTH_MIN: number = 0;
51	export const CARD_BORDER_WIDTH_MAX: number = 5;
52	export const CARD_BORDER_WIDTH_DEFAULT: number = 1;
53	/** 容器不透明度区间，对齐上游 `ThemeConfigScreen.kt:585` 滑块的 0..100。 */
54	export const CONTAINER_OPACITY_MIN: number = 0;
55	export const CONTAINER_OPACITY_MAX: number = 100;
56	export const CONTAINER_OPACITY_DEFAULT: number = 100;
57	/** 分隔线宽度区间，对齐上游 `ThemeConfigScreen.kt:684` 滑块的 0..5。 */
58	export const DIVIDER_WIDTH_MIN: number = 0;
59	export const DIVIDER_WIDTH_MAX: number = 5;
60	export const DIVIDER_WIDTH_DEFAULT: number = 1;
61	/** 分隔线长度区间（百分比），对齐上游 `ThemeConfigScreen.kt:696` 滑块的 30..100。 */
62	export const DIVIDER_LENGTH_MIN: number = 30;
63	export const DIVIDER_LENGTH_MAX: number = 100;
64	export const DIVIDER_LENGTH_DEFAULT: number = 80;
65	/** 未设置分隔线颜色时的兜底色，对齐上游 `SettingItemDivider.kt:29` 的 `Color.Gray.copy(alpha = 0.3f)`。 */
66	export const DIVIDER_COLOR_FALLBACK: string = '#4D808080';
67	
68	/** 卡片底色在浅色/深色下的基色，取 `base|dark/element/color.json` 的 `theme_surface_secondary`。 */
69	const SURFACE_SECONDARY_LIGHT: string = '#FFFFFF';
70	const SURFACE_SECONDARY_DARK: string = '#1A1B21';
71	/** 未配置边框色时的兜底描边色，取 `theme_text_tertiary`（近似上游 `outlineVariant`）。 */
72	const BORDER_FALLBACK_LIGHT: string = '#6A6D77';
73	const BORDER_FALLBACK_DARK: string = '#92949E';
74	
75	function clampInt(value: number, min: number, max: number, fallback: number): number {
76	  if (!Number.isFinite(value)) { return fallback; }
77	  const rounded = Math.round(value);
78	  if (rounded < min) { return min; }
79	  if (rounded > max) { return max; }
80	  return rounded;
81	}
82	
83	/** 容器不透明度归一，非法值回落 100。 */
84	export function normalizeContainerOpacity(value: number): number {
85	  return clampInt(value, CONTAINER_OPACITY_MIN, CONTAINER_OPACITY_MAX, CONTAINER_OPACITY_DEFAULT);
86	}
87	
88	/** 卡片圆角归一，非法值回落 16。 */
89	export function normalizeCardCornerRadius(value: number): number {
90	  return clampInt(value, CARD_RADIUS_MIN, CARD_RADIUS_MAX, CARD_RADIUS_DEFAULT);
91	}
92	
93	/** 边框宽度归一，非法值回落 1。 */
94	export function normalizeCardBorderWidth(value: number): number {
95	  return clampInt(value, CARD_BORDER_WIDTH_MIN, CARD_BORDER_WIDTH_MAX, CARD_BORDER_WIDTH_DEFAULT);
96	}
97	
98	/** 分隔线宽度归一，非法值回落 1。 */
99	export function normalizeDividerWidth(value: number): number {
100	  return clampInt(value, DIVIDER_WIDTH_MIN, DIVIDER_WIDTH_MAX, DIVIDER_WIDTH_DEFAULT);
101	}
102	
103	/** 分隔线长度归一，非法值回落 80。 */
104	export function normalizeDividerLength(value: number): number {
105	  return clampInt(value, DIVIDER_LENGTH_MIN, DIVIDER_LENGTH_MAX, DIVIDER_LENGTH_DEFAULT);
106	}
107	
108	/**
109	 * 解析出实际生效的分隔线宽度；0 表示不画。
110	 *
111	 * 上游 `SettingItemDivider.kt:22-23` 在 `enableItemDivider` 为假时整条不渲染，
112	 * 所以这里把「开关关掉」也折算成宽度 0，组件只需判一个数。
113	 */
114	export function resolveDividerWidth(snapshot: ThemeCardStyleSnapshot): number {
115	  if (!snapshot.enableItemDivider) { return 0; }
116	  return normalizeDividerWidth(snapshot.itemDividerWidth);
117	}
118	
119	/** 解析出分隔线长度（百分比）。对齐上游 `SettingItemDivider.kt:26`。 */
120	export function resolveDividerLength(snapshot: ThemeCardStyleSnapshot): number {
121	  return normalizeDividerLength(snapshot.itemDividerLength);
122	}
123	
124	/** 解析出分隔线颜色；未设置时回落半透明灰。对齐上游 `SettingItemDivider.kt:27-31`。 */
125	export function resolveDividerColor(snapshot: ThemeCardStyleSnapshot): string {
126	  if (snapshot.itemDividerColor.length > 0) { return snapshot.itemDividerColor; }
127	  return DIVIDER_COLOR_FALLBACK;
128	}
129	
130	/**
131	 * 解析出实际生效的圆角。
132	 *
133	 * 顺序与上游 `SplicedColumnGroup.kt:49-53` 一致：先看「关闭分组圆角」，再看「覆盖卡片圆角」，
134	 * 都不满足才是默认 16。
135	 */
136	export function resolveCardCornerRadius(snapshot: ThemeCardStyleSnapshot): number {
137	  if (snapshot.disableSplicedColumnGroupCornerRadius) { return 0; }
138	  if (snapshot.overrideBaseCardCornerRadius) { return normalizeCardCornerRadius(snapshot.baseCardCornerRadius); }
139	  return CARD_RADIUS_DEFAULT;
140	}
141	
142	/** 解析出实际生效的边框宽度；0 表示不画边框。对齐上游 `GlassCard.kt:83-96`。 */
143	export function resolveCardBorderWidth(snapshot: ThemeCardStyleSnapshot): number {
144	  if (!snapshot.overrideBaseCardBorder) { return 0; }
145	  return normalizeCardBorderWidth(snapshot.baseCardBorderWidth);
146	}
147	
148	/**
149	 * 解析出实际生效的边框色。
150	 *
151	 * 上游 `GlassCard.kt:84-86` 按日夜选 `baseCardBorderColor` / `baseCardBorderColorNight`，
152	 * 值为 0（未设置）时回落到 `colorScheme.outlineVariant`。
153	 */
154	export function resolveCardBorderColor(snapshot: ThemeCardStyleSnapshot, isDark: boolean): string {
155	  const configured = isDark ? snapshot.baseCardBorderColorNight : snapshot.baseCardBorderColorDay;
156	  if (configured.length > 0) { return configured; }
157	  return isDark ? BORDER_FALLBACK_DARK : BORDER_FALLBACK_LIGHT;
158	}
159	
160	/**
161	 * 解析出卡片底色（带 alpha 的 ARGB 串）；返回空串表示「用 `theme_surface_secondary` 资源」。
162	 *
163	 * 上游 `GlassCard.kt:75-76` 与 `:155` 是把 `containerOpacity / 100f` 乘到容器色的 alpha 上，
164	 * 只影响底色、不影响文字——所以这里返回带 alpha 的颜色，而不是给整块加 `.opacity()`。
165	 *
166	 * 100% 时故意返回空串：让组件继续用 `$r('app.color.theme_surface_secondary')`，
167	 * 深浅色切换仍由 `base|dark` 两套资源目录负责，不把颜色值复制进代码。
168	 */
169	export function resolveCardBackgroundColor(snapshot: ThemeCardStyleSnapshot, isDark: boolean): string {
170	  const opacity = normalizeContainerOpacity(snapshot.containerOpacity);
171	  if (opacity >= CONTAINER_OPACITY_MAX) { return ''; }
172	  const base = isDark ? SURFACE_SECONDARY_DARK : SURFACE_SECONDARY_LIGHT;
173	  const alpha = Math.round(255 * opacity / 100);
174	  const hex = alpha.toString(16).toUpperCase().padStart(2, '0');
175	  return `#${hex}${base.substring(1)}`;
176	}
177	
```

接口 `ThemeCardStyleSnapshot` 定义于 data/ThemeCardStyle.ets:17。逐字段如下。

| 接口字段 | 类型 | 默认值来源常量 | 归一化函数 | clamp 区间 | 行号 |
| --- | --- | --- | --- | --- | --- |
| containerOpacity | number | CONTAINER_OPACITY_DEFAULT = 100 data/ThemeCardStyle.ets:56) | normalizeContainerOpacity data/ThemeCardStyle.ets:84) | 0..100 data/ThemeCardStyle.ets:54-55) | data/ThemeCardStyle.ets:19 |
| disableSplicedColumnGroupCornerRadius | boolean | 直接读快照 | resolveCardCornerRadius data/ThemeCardStyle.ets:136) | 不参与 clamp | data/ThemeCardStyle.ets:21 |
| overrideBaseCardCornerRadius | boolean | 直接读快照 | resolveCardCornerRadius data/ThemeCardStyle.ets:136) | 不参与 clamp | data/ThemeCardStyle.ets:23 |
| baseCardCornerRadius | number | CARD_RADIUS_DEFAULT = 16 data/ThemeCardStyle.ets:45) | normalizeCardCornerRadius data/ThemeCardStyle.ets:89) | 0..40 data/ThemeCardStyle.ets:47-48) | data/ThemeCardStyle.ets:25 |
| overrideBaseCardBorder | boolean | 直接读快照 | resolveCardBorderWidth data/ThemeCardStyle.ets:145) | 不参与 clamp | data/ThemeCardStyle.ets:27 |
| baseCardBorderWidth | number | CARD_BORDER_WIDTH_DEFAULT = 1 data/ThemeCardStyle.ets:52) | normalizeCardBorderWidth data/ThemeCardStyle.ets:94) | 0..5 data/ThemeCardStyle.ets:50-51) | data/ThemeCardStyle.ets:29 |
| baseCardBorderColorDay | string | BORDER_FALLBACK_LIGHT = #6A6D77 data/ThemeCardStyle.ets:70) | resolveCardBorderColor data/ThemeCardStyle.ets:154) | 不参与 clamp | data/ThemeCardStyle.ets:31 |
| baseCardBorderColorNight | string | BORDER_FALLBACK_DARK = #92949E data/ThemeCardStyle.ets:71) | resolveCardBorderColor data/ThemeCardStyle.ets:154) | 不参与 clamp | data/ThemeCardStyle.ets:33 |
| enableItemDivider | boolean | 直接读快照 | resolveDividerWidth data/ThemeCardStyle.ets:114) | 不参与 clamp | data/ThemeCardStyle.ets:35 |
| itemDividerWidth | number | DIVIDER_WIDTH_DEFAULT = 1 data/ThemeCardStyle.ets:60) | normalizeDividerWidth data/ThemeCardStyle.ets:99) | 0..5 data/ThemeCardStyle.ets:58-59) | data/ThemeCardStyle.ets:37 |
| itemDividerLength | number | DIVIDER_LENGTH_DEFAULT = 80 data/ThemeCardStyle.ets:64) | normalizeDividerLength data/ThemeCardStyle.ets:104) | 30..100 data/ThemeCardStyle.ets:62-63) | data/ThemeCardStyle.ets:39 |
| itemDividerColor | string | DIVIDER_COLOR_FALLBACK = #4D808080 data/ThemeCardStyle.ets:66) | resolveDividerColor data/ThemeCardStyle.ets:125) | 不参与 clamp | data/ThemeCardStyle.ets:41 |

补充常量：`SURFACE_SECONDARY_LIGHT = #FFFFFF` (data/ThemeCardStyle.ets:68)、`SURFACE_SECONDARY_DARK = #1A1B21` (data/ThemeCardStyle.ets:69)、`BORDER_FALLBACK_LIGHT = #6A6D77` (data/ThemeCardStyle.ets:70)、`BORDER_FALLBACK_DARK = #92949E` (data/ThemeCardStyle.ets:71)；`clampInt` 定义于 data/ThemeCardStyle.ets:75。

### 3.2.2 十二个上游字段与本地字段对照

| 上游字段 | 上游类型/默认 | 本地对应字段 | 本地类型/默认 | 名称是否一致 |
| --- | --- | --- | --- | --- |
| containerOpacity | Int / 100 (domain/model/settings/ThemeSettings.kt:27) | containerOpacity (data/ThemeCardStyle.ets:19) | number / 100 | 一致 |
| overrideBaseCardCornerRadius | Boolean / false (domain/model/settings/ThemeSettings.kt:28) | overrideBaseCardCornerRadius (data/ThemeCardStyle.ets:23) | boolean / 直接读快照 | 一致 |
| baseCardCornerRadius | Float / 16f (domain/model/settings/ThemeSettings.kt:29) | baseCardCornerRadius (data/ThemeCardStyle.ets:25) | number / 16 | 一致 |
| overrideBaseCardBorder | Boolean / false (domain/model/settings/ThemeSettings.kt:30) | overrideBaseCardBorder (data/ThemeCardStyle.ets:27) | boolean / 直接读快照 | 一致 |
| baseCardBorderWidth | Float / 1f (domain/model/settings/ThemeSettings.kt:31) | baseCardBorderWidth (data/ThemeCardStyle.ets:29) | number / 1 | 一致 |
| baseCardBorderColor | Int / 0 (domain/model/settings/ThemeSettings.kt:32) | baseCardBorderColorDay (data/ThemeCardStyle.ets:31) | string / 空串由 BORDER_FALLBACK_LIGHT 兜底 | 不一致（上游 baseCardBorderColor，本地 baseCardBorderColorDay） |
| baseCardBorderColorNight | Int / 0 (domain/model/settings/ThemeSettings.kt:33) | baseCardBorderColorNight (data/ThemeCardStyle.ets:33) | string / 空串由 BORDER_FALLBACK_DARK 兜底 | 一致 |
| disableSplicedColumnGroupCornerRadius | Boolean / false (domain/model/settings/ThemeSettings.kt:34) | disableSplicedColumnGroupCornerRadius (data/ThemeCardStyle.ets:21) | boolean / 直接读快照 | 一致 |
| enableItemDivider | Boolean / false (domain/model/settings/ThemeSettings.kt:63) | enableItemDivider (data/ThemeCardStyle.ets:35) | boolean / 直接读快照 | 一致 |
| itemDividerWidth | Float / 1f (domain/model/settings/ThemeSettings.kt:64) | itemDividerWidth (data/ThemeCardStyle.ets:37) | number / 1 | 一致 |
| itemDividerLength | Float / 80f (domain/model/settings/ThemeSettings.kt:65) | itemDividerLength (data/ThemeCardStyle.ets:39) | number / 80 | 一致 |
| itemDividerColor | Int / 0 (domain/model/settings/ThemeSettings.kt:66) | itemDividerColor (data/ThemeCardStyle.ets:41) | string / 空串由 DIVIDER_COLOR_FALLBACK 兜底 | 一致 |

### 3.2.3 `pages/Index.ets` 的 `themeCardStyleSnapshot()` 与 `publishThemeCardStyle()`（:3672-:3730，带行号）

```
3672	
3673	  /** 当前卡片外观快照，供 `ThemeCardStyle` 的解析函数使用。 */
3674	  private themeCardStyleSnapshot(): ThemeCardStyleSnapshot {
3675	    return {
3676	      containerOpacity: this.themeContainerOpacity,
3677	      disableSplicedColumnGroupCornerRadius: this.themeDisableGroupCorner,
3678	      overrideBaseCardCornerRadius: this.themeOverrideCardCorner,
3679	      baseCardCornerRadius: this.themeCardCornerRadius,
3680	      overrideBaseCardBorder: this.themeOverrideCardBorder,
3681	      baseCardBorderWidth: this.themeCardBorderWidth,
3682	      baseCardBorderColorDay: this.themeCardBorderColorDay,
3683	      baseCardBorderColorNight: this.themeCardBorderColorNight,
3684	      enableItemDivider: this.themeEnableItemDivider,
3685	      itemDividerWidth: this.themeItemDividerWidth,
3686	      itemDividerLength: this.themeItemDividerLength,
3687	      itemDividerColor: this.themeItemDividerColor
3688	    };
3689	  }
3690	
3691	  /** 容器背景图的当前值，供 `publishThemeCardStyle` 写进 AppStorage。 */
3692	  private themeContainerBackgroundSource(): string {
3693	    if (!this.themeEnableContainerBackgroundImage) { return ''; }
3694	    const isDark = this.themeMode === THEME_MODE_DARK;
3695	    return isDark ? this.themeLargeContainerBackgroundDark : this.themeLargeContainerBackgroundLight;
3696	  }
3697	
3698	  /** 项目背景图的当前值（日夜各一套），供 `publishThemeCardStyle` 写进 AppStorage。 */
3699	  private themeItemBackgroundSource(): string {
3700	    if (!this.themeEnableContainerBackgroundImage) { return ''; }
3701	    const isDark = this.themeMode === THEME_MODE_DARK;
3702	    return isDark ? this.themeItemBackgroundDark : this.themeItemBackgroundLight;
3703	  }
3704	
3705	  /**
3706	   * 把解析后的卡片外观写进 `AppStorage`，供二十多个设置卡片组件用 `@StorageProp` 读取。
3707	   *
3708	   * 上游是 CompositionLocal（`LocalAppUiConfiguration.current.theme`）随处可取；
3709	   * ArkUI 没有等价物，`AppStorage` 是最接近的全局可观察通道，且改动会触发所有
3710	   * `@StorageProp` 组件重渲染——这正是「调滑块，全 App 卡片立刻变」需要的行为。
3711	   */
3712	  private publishThemeCardStyle(): void {
3713	    const snapshot = this.themeCardStyleSnapshot();
3714	    const context = this.getUIContext().getHostContext();
3715	    const isDark = context === undefined ? false
3716	      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
3717	    AppStorage.setOrCreate('themeCardRadius', resolveCardCornerRadius(snapshot));
3718	    AppStorage.setOrCreate('themeCardBorderWidth', resolveCardBorderWidth(snapshot));
3719	    AppStorage.setOrCreate('themeCardBorderColor', resolveCardBorderColor(snapshot, isDark));
3720	    AppStorage.setOrCreate('themeCardBackground', resolveCardBackgroundColor(snapshot, isDark));
3721	    AppStorage.setOrCreate('themeDividerWidth', resolveDividerWidth(snapshot));
3722	    AppStorage.setOrCreate('themeDividerLength', resolveDividerLength(snapshot));
3723	    AppStorage.setOrCreate('themeDividerColor', resolveDividerColor(snapshot));
3724	    AppStorage.setOrCreate('themeContainerBackground', this.themeContainerBackgroundSource());
3725	    AppStorage.setOrCreate('themeItemBackground', this.themeItemBackgroundSource());
3726	    // 纯黑只在深色下生效，对齐上游 `ThemeEngine.kt:132-146 applyAmoledIfNeeded` 的 `darkTheme && isAmoled`。
3727	    AppStorage.setOrCreate('themePureBlack', isDark && this.themePureBlack);
3728	    // 全 App 背景图：页面底色要让位给根 Stack 里的背景图，否则各页自己的不透明底色会把图盖住。
3729	    AppStorage.setOrCreate('themeAppBackground', this.appBackgroundSource());
3730	  }
```

- `themeCardStyleSnapshot()` 定义于 pages/Index.ets:3674，函数体 :3674-:3689。十二个字段取自 Index 自身成员：containerOpacity 读 this.themeContainerOpacity (:3676)、disableSplicedColumnGroupCornerRadius 读 this.themeDisableGroupCorner (:3677)、overrideBaseCardCornerRadius 读 this.themeOverrideCardCorner (:3678)、baseCardCornerRadius 读 this.themeCardCornerRadius (:3679)、overrideBaseCardBorder 读 this.themeOverrideCardBorder (:3680)、baseCardBorderWidth 读 this.themeCardBorderWidth (:3681)、baseCardBorderColorDay 读 this.themeCardBorderColorDay (:3682)、baseCardBorderColorNight 读 this.themeCardBorderColorNight (:3683)、enableItemDivider 读 this.themeEnableItemDivider (:3684)、itemDividerWidth 读 this.themeItemDividerWidth (:3685)、itemDividerLength 读 this.themeItemDividerLength (:3686)、itemDividerColor 读 this.themeItemDividerColor (:3687)。函数内无读取失败分支；这些成员的磁盘偏好读取发生在 pages/Index.ets:2648 与 :2797-:2801。
- `publishThemeCardStyle()` 定义于 pages/Index.ets:3712，函数体 :3712-:3730，`AppStorage.setOrCreate` 写入 11 个键：

| 键 | 来源 | 行号 |
| --- | --- | --- |
| themeCardRadius | resolveCardCornerRadius(snapshot) | pages/Index.ets:3717 |
| themeCardBorderWidth | resolveCardBorderWidth(snapshot) | pages/Index.ets:3718 |
| themeCardBorderColor | resolveCardBorderColor(snapshot, isDark) | pages/Index.ets:3719 |
| themeCardBackground | resolveCardBackgroundColor(snapshot, isDark) | pages/Index.ets:3720 |
| themeDividerWidth | resolveDividerWidth(snapshot) | pages/Index.ets:3721 |
| themeDividerLength | resolveDividerLength(snapshot) | pages/Index.ets:3722 |
| themeDividerColor | resolveDividerColor(snapshot) | pages/Index.ets:3723 |
| themeContainerBackground | this.themeContainerBackgroundSource() | pages/Index.ets:3724 |
| themeItemBackground | this.themeItemBackgroundSource() | pages/Index.ets:3725 |
| themePureBlack | isDark && this.themePureBlack | pages/Index.ets:3727 |
| themeAppBackground | this.appBackgroundSource() | pages/Index.ets:3729 |

- 调用 `this.publishThemeCardStyle()` 的行（21 处）：pages/Index.ets:2660、pages/Index.ets:2835、pages/Index.ets:2879、pages/Index.ets:2888、pages/Index.ets:2897、pages/Index.ets:2906、pages/Index.ets:2915、pages/Index.ets:2924、pages/Index.ets:2941、pages/Index.ets:2953、pages/Index.ets:2962、pages/Index.ets:2971、pages/Index.ets:2980、pages/Index.ets:2995、pages/Index.ets:3359、pages/Index.ets:3414、pages/Index.ets:3425、pages/Index.ets:3434、pages/Index.ets:3479、pages/Index.ets:3556、pages/Index.ets:3594。定义行 pages/Index.ets:3712、注释行 pages/Index.ets:218/:3172/:3691/:3698 不计入。

### 3.2.4 每个广播键的消费方（排除 pages/Index.ets 的写入行）

#### themeCardRadius（命中文件 11 个，命中行 39 行）

```
./components/settings/UiSection.ets:15:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./components/settings/UiSection.ets:45:      .borderRadius(this.themeCardRadius)
./components/UiTokens.ets:59:// 卡片圆角**不在这里**：它由主题系统拥有（themeCardRadius，
./pages/AppBackupSettingsPage.ets:87:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/AppBackupSettingsPage.ets:154:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppBackupSettingsPage.ets:195:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:45:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/AppLabSettingsPage.ets:58:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:69:            }.margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:84:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppReadAloudSettingsPage.ets:29:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/AppReadAloudSettingsPage.ets:66:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:46:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/CustomThemePage.ets:227:      .borderRadius(this.themeCardRadius)
./pages/CustomThemePage.ets:320:            .borderRadius(this.themeCardRadius)
./pages/CustomThemePage.ets:336:              .borderRadius(this.themeCardRadius)
./pages/CustomThemePage.ets:350:              .borderRadius(this.themeCardRadius)
./pages/CustomThemePage.ets:389:              .borderRadius(this.themeCardRadius)
./pages/PrivacyNoticePage.ets:66:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/PrivacyNoticePage.ets:76:    }.width('100%').padding(16).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ProfileSubPages.ets:3375:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/ProfileSubPages.ets:3401:    }.width('100%').padding(12).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat).margin({ bottom: 8 })
./pages/ProfileSubPages.ets:5300:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/ProfileSubPages.ets:5325:          }.width('100%').backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ReadAloudEnginePage.ets:34:  @StorageProp('themeCardRadius') cardRadius: number = 16;
./pages/ThemeManagePage.ets:34:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/ThemeManagePage.ets:338:      .borderRadius(this.themeCardRadius)
./pages/ThemeManagePage.ets:378:            .borderRadius(this.themeCardRadius)
./pages/ThemeManagePage.ets:389:              .borderRadius(this.themeCardRadius)
./pages/ThemeManagePage.ets:436:          .borderRadius(this.themeCardRadius)
./pages/ThemeSettingsPage.ets:470:  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
./pages/ThemeSettingsPage.ets:538:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:605:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:747:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:763:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:790:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:800:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:892:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:895:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 20 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
```

#### themeCardBorderWidth（命中文件 9 个，命中行 37 行）

```
./components/settings/UiSection.ets:16:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./components/settings/UiSection.ets:46:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/AppBackupSettingsPage.ets:88:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/AppBackupSettingsPage.ets:154:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppBackupSettingsPage.ets:195:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:46:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/AppLabSettingsPage.ets:58:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:69:            }.margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:84:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppReadAloudSettingsPage.ets:30:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/AppReadAloudSettingsPage.ets:66:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:47:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/CustomThemePage.ets:228:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:321:            .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:337:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:351:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:390:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/PrivacyNoticePage.ets:67:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/PrivacyNoticePage.ets:76:    }.width('100%').padding(16).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ProfileSubPages.ets:3376:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/ProfileSubPages.ets:3401:    }.width('100%').padding(12).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat).margin({ bottom: 8 })
./pages/ProfileSubPages.ets:5301:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/ProfileSubPages.ets:5325:          }.width('100%').backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeManagePage.ets:35:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/ThemeManagePage.ets:339:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:379:            .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:390:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:437:          .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeSettingsPage.ets:471:  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
./pages/ThemeSettingsPage.ets:538:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:605:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:747:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:763:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:790:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:800:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:892:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:895:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 20 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
```

#### themeCardBorderColor（命中文件 9 个，命中行 37 行）

```
./components/settings/UiSection.ets:17:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./components/settings/UiSection.ets:46:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/AppBackupSettingsPage.ets:89:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/AppBackupSettingsPage.ets:154:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppBackupSettingsPage.ets:195:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:47:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/AppLabSettingsPage.ets:58:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:69:            }.margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:84:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppReadAloudSettingsPage.ets:31:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/AppReadAloudSettingsPage.ets:66:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:48:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/CustomThemePage.ets:228:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:321:            .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:337:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:351:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/CustomThemePage.ets:390:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/PrivacyNoticePage.ets:68:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/PrivacyNoticePage.ets:76:    }.width('100%').padding(16).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ProfileSubPages.ets:3377:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/ProfileSubPages.ets:3401:    }.width('100%').padding(12).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat).margin({ bottom: 8 })
./pages/ProfileSubPages.ets:5302:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/ProfileSubPages.ets:5325:          }.width('100%').backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeManagePage.ets:36:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/ThemeManagePage.ets:339:      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:379:            .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:390:              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeManagePage.ets:437:          .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
./pages/ThemeSettingsPage.ets:472:  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
./pages/ThemeSettingsPage.ets:538:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:605:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:747:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:763:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:790:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:800:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:892:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:895:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 20 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
```

#### themeDividerWidth（命中文件 1 个，命中行 5 行）

```
./components/ThemeItemDivider.ets:7: * 关闭时整条不渲染（这里由 `themeDividerWidth <= 0` 表示）；宽度取 `itemDividerWidth`、
./components/ThemeItemDivider.ets:16:  @StorageProp('themeDividerWidth') themeDividerWidth: number = 0;
./components/ThemeItemDivider.ets:21:    if (this.themeDividerWidth > 0) {
./components/ThemeItemDivider.ets:25:          .height(this.themeDividerWidth)
./components/ThemeItemDivider.ets:27:          .borderRadius(this.themeDividerWidth / 2)
```

#### themeDividerLength（命中文件 1 个，命中行 2 行）

```
./components/ThemeItemDivider.ets:17:  @StorageProp('themeDividerLength') themeDividerLength: number = 80;
./components/ThemeItemDivider.ets:24:          .width(`${this.themeDividerLength}%`)
```

#### themeDividerColor（命中文件 1 个，命中行 2 行）

```
./components/ThemeItemDivider.ets:18:  @StorageProp('themeDividerColor') themeDividerColor: string = '';
./components/ThemeItemDivider.ets:26:          .backgroundColor(this.themeDividerColor.length > 0 ? this.themeDividerColor : DIVIDER_COLOR_FALLBACK)
```

#### themeContainerBackground（命中文件 9 个，命中行 41 行）

```
./components/settings/UiSection.ets:19:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./components/settings/UiSection.ets:48:        this.themeContainerBackground.length > 0
./components/settings/UiSection.ets:49:          ? 'file://' + this.themeContainerBackground
./pages/AppBackupSettingsPage.ets:91:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/AppBackupSettingsPage.ets:154:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppBackupSettingsPage.ets:195:          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:49:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/AppLabSettingsPage.ets:58:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:69:            }.margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppLabSettingsPage.ets:84:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/AppReadAloudSettingsPage.ets:33:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/AppReadAloudSettingsPage.ets:66:          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:50:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/CustomThemePage.ets:322:            .backgroundImage(this.themeContainerBackground.length > 0
./pages/CustomThemePage.ets:323:              ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:338:              .backgroundImage(this.themeContainerBackground.length > 0
./pages/CustomThemePage.ets:339:                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:352:              .backgroundImage(this.themeContainerBackground.length > 0
./pages/CustomThemePage.ets:353:                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/CustomThemePage.ets:391:              .backgroundImage(this.themeContainerBackground.length > 0
./pages/CustomThemePage.ets:392:                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/PrivacyNoticePage.ets:70:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/PrivacyNoticePage.ets:76:    }.width('100%').padding(16).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ProfileSubPages.ets:3379:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/ProfileSubPages.ets:3401:    }.width('100%').padding(12).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat).margin({ bottom: 8 })
./pages/ProfileSubPages.ets:5304:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/ProfileSubPages.ets:5325:          }.width('100%').backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeManagePage.ets:38:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/ThemeManagePage.ets:340:      .backgroundImage(this.themeContainerBackground.length > 0
./pages/ThemeManagePage.ets:341:        ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeManagePage.ets:380:            .backgroundImage(this.themeContainerBackground.length > 0
./pages/ThemeManagePage.ets:381:              ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:474:  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
./pages/ThemeSettingsPage.ets:538:            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:605:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:747:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:763:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:790:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:800:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:892:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ThemeSettingsPage.ets:895:          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 20 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
```

#### themeItemBackground（命中文件 7 个，命中行 26 行）

```
./pages/BookshelfPage.ets:127:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/BookshelfPage.ets:2467:          .margin({ left: 16, right: 16, bottom: 10 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/DiscoverPage.ets:24:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/DiscoverPage.ets:149:            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(24).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/HomePage.ets:25:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/HomePage.ets:266:            }.width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(17).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/HomePage.ets:278:              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(17).alignItems(HorizontalAlign.Center).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/HomePage.ets:320:          }.width('100%').padding(16).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(16).margin({ top: 12 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/HomePage.ets:357:          }.width('100%').padding(16).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(16).margin({ top: 12, bottom: 18 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/HomePage.ets:488:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/HomePage.ets:500:      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).onClick(() => this.onSelect()).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/ProfilePage.ets:22:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/ProfilePage.ets:63:          }.width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).margin({ bottom: 13 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SearchPage.ets:25:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SearchPage.ets:424:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SearchPage.ets:434:    }.width('100%').padding(12).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionPage.ets:19:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SubscriptionPage.ets:118:          .margin({ left: 16, right: 16, bottom: 10 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionPage.ets:128:              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(13).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionPage.ets:134:              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(13).margin({ left: 10 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionPage.ets:145:                    }.width(48).height(48).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionSubPages.ets:14:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SubscriptionSubPages.ets:105:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SubscriptionSubPages.ets:151:          .margin({ left: 16, right: 16, bottom: 8 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
./pages/SubscriptionSubPages.ets:266:  @StorageProp('themeItemBackground') themeItemBackground: string = '';
./pages/SubscriptionSubPages.ets:312:          .margin({ left: 16, right: 16, bottom: 8 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
```

第 0 项 A 段统计的是全仓 `grep -ro` 出现次数（含 pages/Index.ets 写入行与 data/ThemeCardStyle.ets 注释）；本段统计排除 pages/Index.ets 后的消费行，两者分母不同。全仓出现次数参照值：themeCardRadius 12 文件/50 处、themeCardBorderWidth 10/57、themeCardBorderColor 10/66、themeDividerWidth 2/7、themeDividerLength 2/4、themeDividerColor 2/5、themeContainerBackground 10/71、themeItemBackground 8/73。

### 3.2.5 `themeContainerBackground` / `themeItemBackground` 的来源字段

- `themeContainerBackgroundSource()` 定义于 pages/Index.ets:3692，函数体 :3692-:3696：开关判断 `if (!this.themeEnableContainerBackgroundImage) { return ''; }` (:3693)、`const isDark = this.themeMode === THEME_MODE_DARK;` (:3694)、返回 `isDark ? this.themeLargeContainerBackgroundDark : this.themeLargeContainerBackgroundLight` (:3695)。
- `themeItemBackgroundSource()` 定义于 pages/Index.ets:3699，函数体 :3699-:3703：开关 (:3700)、日夜判断 (:3701)、返回 `isDark ? this.themeItemBackgroundDark : this.themeItemBackgroundLight` (:3702)。
- 二者是图片文件路径字符串（组件以 `file://` + 路径传给 `.backgroundImage()`，见 components/settings/UiSection.ets:48-:50、pages/AppBackupSettingsPage.ets:154），不是颜色值。
- 对应上游字段：pages/Index.ets:2717-:2720 与 :3636-:3639 的导出/导入对象字段依次为 `largeContainerBackgroundImageLight`、`largeContainerBackgroundImageDark`、`itemBackgroundImageLight`、`itemBackgroundImageDark`。

```
./pages/Index.ets:2717:        largeContainerBackgroundImageLight: this.themeLargeContainerBackgroundLight,
./pages/Index.ets:2718:        largeContainerBackgroundImageDark: this.themeLargeContainerBackgroundDark,
./pages/Index.ets:2719:        itemBackgroundImageLight: this.themeItemBackgroundLight,
./pages/Index.ets:2720:        itemBackgroundImageDark: this.themeItemBackgroundDark,
./pages/Index.ets:2798:    this.themeLargeContainerBackgroundLight = theme.largeContainerBackgroundImageLight;
./pages/Index.ets:2799:    this.themeLargeContainerBackgroundDark = theme.largeContainerBackgroundImageDark;
./pages/Index.ets:2800:    this.themeItemBackgroundLight = theme.itemBackgroundImageLight;
./pages/Index.ets:2801:    this.themeItemBackgroundDark = theme.itemBackgroundImageDark;
./pages/Index.ets:3636:      largeContainerBackgroundImageLight: this.themeLargeContainerBackgroundLight,
./pages/Index.ets:3637:      largeContainerBackgroundImageDark: this.themeLargeContainerBackgroundDark,
./pages/Index.ets:3638:      itemBackgroundImageLight: this.themeItemBackgroundLight,
./pages/Index.ets:3639:      itemBackgroundImageDark: this.themeItemBackgroundDark,
```

### 3.2.6 `components/UiTokens.ets` 的三个圆角常量与消费点

```
58	
59	// 卡片圆角**不在这里**：它由主题系统拥有（themeCardRadius，
60	// 归一化函数在 data/ThemeCardStyle.ets 的 normalizeCardCornerRadius）。
61	// 这里只定义卡片内部的固定圆角。
62	
63	/** 行内输入框、菜单弹层的圆角 */
64	export const RADIUS_INNER: number = 8;
65	/** 底部弹层（bindSheet）圆角 */
66	export const RADIUS_SHEET: number = 16;
67	/** 菜单（bindMenu）圆角 */
68	export const RADIUS_MENU: number = 16;
69	
```

| 常量 | 值 | 定义行 | 消费点 |
| --- | --- | --- | --- |
| RADIUS_INNER | 8 | components/UiTokens.ets:64 | components/settings/UiColorSheet.ets:2 (import)、components/settings/UiColorSheet.ets:122 (`.borderRadius(RADIUS_INNER)`)、components/settings/UiInput.ets:6 (import)、components/settings/UiInput.ets:83 (`.borderRadius(RADIUS_INNER)`) |
| RADIUS_SHEET | 16 | components/UiTokens.ets:66 | pages/BookInfoEditPage.ets:9 (import)；`grep -rn 'RADIUS_SHEET' --include=*.ets .` 全仓仅 2 行命中（定义行 + import 行），.borderRadius 消费 0 行 |
| RADIUS_MENU | 16 | components/UiTokens.ets:68 | 本地零命中（除定义行外） |

### 3.2.7 `components/settings/UiSection.ets` 全文（57 行，带行号）

```
1	import {
2	  FONT_SECTION_TITLE, ROW_PADDING_H, SECTION_GAP, SECTION_TITLE_BOTTOM, SECTION_TITLE_TOP
3	} from '../UiTokens';
4	
5	/**
6	 * 设置页的区块容器：可选的区块标题 + 一张卡片。
7	 *
8	 * 取代七份私有实现（Ai/Cover/Cache/Privacy/Read/Translation/OtherSettings 的 Section）。
9	 * 阅读菜单的 MenuSettingSection 不在范围内：它是深色专用，不跟随主题。
10	 */
11	@Component
12	export struct UiSection {
13	  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
14	  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
15	  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
16	  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
17	  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
18	  @StorageProp('themeCardBackground') themeCardBackground: string = '';
19	  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
20	
21	  /** 区块标题。传空串表示不要标题，只渲染卡片。 */
22	  @Prop title: string = '';
23	
24	  @BuilderParam content: () => void = this.emptyContent;
25	
26	  @Builder
27	  emptyContent() {
28	  }
29	
30	  build() {
31	    Column() {
32	      if (this.title.length > 0) {
33	        Text(this.title)
34	          .fontSize(FONT_SECTION_TITLE)
35	          .fontWeight(FontWeight.Medium)
36	          .fontColor(this.themeColorAccent)
37	          .alignSelf(ItemAlign.Start)
38	          .padding({ left: ROW_PADDING_H, top: SECTION_TITLE_TOP, bottom: SECTION_TITLE_BOTTOM })
39	      }
40	      Column() {
41	        this.content();
42	      }
43	      .margin({ left: 16, right: 16 })
44	      .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
45	      .borderRadius(this.themeCardRadius)
46	      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
47	      .backgroundImage(
48	        this.themeContainerBackground.length > 0
49	          ? 'file://' + this.themeContainerBackground
50	          : $r('app.media.transparent_pixel'),
51	        ImageRepeat.NoRepeat
52	      )
53	    }
54	    .width('100%')
55	    .margin({ bottom: SECTION_GAP })
56	  }
57	}
58	
```

- `@StorageProp`：`themeColorAccent` 默认 `#3F5BD9` (components/settings/UiSection.ets:13)、`themeColorSurfaceSecondary` 默认 `#FFFFFF` (:14)、`themeCardRadius` 默认 16 (:15)、`themeCardBorderWidth` 默认 0 (:16)、`themeCardBorderColor` 默认 `#6A6D77` (:17)、`themeCardBackground` 默认空串 (:18)、`themeContainerBackground` 默认空串 (:19)。`@Prop title` 默认空串 (:22)。
- `.borderRadius(this.themeCardRadius)` 位于 components/settings/UiSection.ets:45；`.border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })` 位于 :46；`.backgroundImage(...)` 位于 :48-:51。

### 3.2.8 `components/ThemeItemDivider.ets` 全文（31 行，带行号）

```
1	import { DIVIDER_COLOR_FALLBACK } from '../data/ThemeCardStyle';
2	
3	/**
4	 * 设置条目之间的分隔线。
5	 *
6	 * 对齐上游 `ui/widget/components/divider/SettingItemDivider.kt:16-45`：
7	 * 关闭时整条不渲染（这里由 `themeDividerWidth <= 0` 表示）；宽度取 `itemDividerWidth`、
8	 * 长度取 `itemDividerLength`（百分比，水平居中）；颜色未设置时回落到
9	 * `Color.Gray.copy(alpha = 0.3f)`，两端用圆角修圆。
10	 *
11	 * 三个取值都由 `pages/Index.ets` 的 `publishThemeCardStyle()` 写进 AppStorage，
12	 * 所以任意页面里的分隔线都跟着同一份状态走。
13	 */
14	@Component
15	export struct ThemeItemDivider {
16	  @StorageProp('themeDividerWidth') themeDividerWidth: number = 0;
17	  @StorageProp('themeDividerLength') themeDividerLength: number = 80;
18	  @StorageProp('themeDividerColor') themeDividerColor: string = '';
19	
20	  build() {
21	    if (this.themeDividerWidth > 0) {
22	      Row() {
23	        Row()
24	          .width(`${this.themeDividerLength}%`)
25	          .height(this.themeDividerWidth)
26	          .backgroundColor(this.themeDividerColor.length > 0 ? this.themeDividerColor : DIVIDER_COLOR_FALLBACK)
27	          .borderRadius(this.themeDividerWidth / 2)
28	      }.width('100%').justifyContent(FlexAlign.Center)
29	    }
30	  }
31	}
32	
```

- `@StorageProp`：`themeDividerWidth` 默认 0 (components/ThemeItemDivider.ets:16)、`themeDividerLength` 默认 80 (:17)、`themeDividerColor` 默认空串 (:18)。未设置颜色时用 `DIVIDER_COLOR_FALLBACK` (:26)，常量定义于 data/ThemeCardStyle.ets:66。

### 3.2.9 `UiSection(` 的全部调用点

```
pages/AppAiSettingsPage.ets:32:          UiSection({ title: '供应商' }) {
pages/AppAiSettingsPage.ets:36:          UiSection({ title: '模型' }) {
pages/AppAiSettingsPage.ets:40:          UiSection({ title: '任务' }) {
pages/AppAiSettingsPage.ets:46:          UiSection({ title: 'Skills' }) {
pages/AppCoverSettingsPage.ets:335:          UiSection({ title: '' }) {
pages/AppCoverSettingsPage.ets:370:          UiSection({ title: '' }) {
pages/AppCoverSettingsPage.ets:387:          UiSection({ title: '白天' }) {
pages/AppCoverSettingsPage.ets:409:          UiSection({ title: '夜间' }) {
pages/AppDownloadCacheSettingsPage.ets:155:          UiSection({ title: 'HTTP缓存' }) {
pages/AppDownloadCacheSettingsPage.ets:158:          UiSection({ title: '下载' }) {
pages/AppDownloadCacheSettingsPage.ets:166:          UiSection({ title: '图片缓存' }) {
pages/AppDownloadCacheSettingsPage.ets:170:          UiSection({ title: '网络' }) {
pages/AppDownloadCacheSettingsPage.ets:177:          UiSection({ title: '高级' }) {
pages/AppPrivacySettingsPage.ets:209:          UiSection({ title: '解锁凭据' }) {
pages/AppPrivacySettingsPage.ets:231:          UiSection({ title: '验证时机' }) {
pages/AppPrivacySettingsPage.ets:242:          UiSection({ title: '权限与数据' }) {
pages/AppTranslationSettingsPage.ets:42:          UiSection({ title: '翻译提供商' }) {
pages/AppTranslationSettingsPage.ets:46:          UiSection({ title: '翻译选项' }) {
pages/AppTranslationSettingsPage.ets:62:              UiSection({ title: '应用 AI 接口' }) {
pages/OtherSettingsPage.ets:145:          UiSection() {
pages/OtherSettingsPage.ets:160:          UiSection({ title: '主界面' }) {
pages/OtherSettingsPage.ets:165:          UiSection({ title: '阅读' }) {
pages/OtherSettingsPage.ets:177:          UiSection({ title: '高级' }) {
```

| 文件 | 调用行 | 传参数量 | 是否传 title |
| --- | --- | --- | --- |
| pages/AppAiSettingsPage.ets | 32 | 1 | 是 |
| pages/AppAiSettingsPage.ets | 36 | 1 | 是 |
| pages/AppAiSettingsPage.ets | 40 | 1 | 是 |
| pages/AppAiSettingsPage.ets | 46 | 1 | 是 |
| pages/AppCoverSettingsPage.ets | 335 | 1 | 是 |
| pages/AppCoverSettingsPage.ets | 370 | 1 | 是 |
| pages/AppCoverSettingsPage.ets | 387 | 1 | 是 |
| pages/AppCoverSettingsPage.ets | 409 | 1 | 是 |
| pages/AppDownloadCacheSettingsPage.ets | 155 | 1 | 是 |
| pages/AppDownloadCacheSettingsPage.ets | 158 | 1 | 是 |
| pages/AppDownloadCacheSettingsPage.ets | 166 | 1 | 是 |
| pages/AppDownloadCacheSettingsPage.ets | 170 | 1 | 是 |
| pages/AppDownloadCacheSettingsPage.ets | 177 | 1 | 是 |
| pages/AppPrivacySettingsPage.ets | 209 | 1 | 是 |
| pages/AppPrivacySettingsPage.ets | 231 | 1 | 是 |
| pages/AppPrivacySettingsPage.ets | 242 | 1 | 是 |
| pages/AppTranslationSettingsPage.ets | 42 | 1 | 是 |
| pages/AppTranslationSettingsPage.ets | 46 | 1 | 是 |
| pages/AppTranslationSettingsPage.ets | 62 | 1 | 是 |
| pages/OtherSettingsPage.ets | 145 | 0 | 否 |
| pages/OtherSettingsPage.ets | 160 | 1 | 是 |
| pages/OtherSettingsPage.ets | 165 | 1 | 是 |
| pages/OtherSettingsPage.ets | 177 | 1 | 是 |

合计 23 处、6 个页面文件。参照值「22 处」与本次 23 处一致；OtherSettingsPage.ets:145 的零参数调用也计入。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
cat data/ThemeCardStyle.ets
cat components/settings/UiSection.ets
cat components/ThemeItemDivider.ets
awk 'NR>=3672 && NR<=3730 {printf "%d\t%s\n", NR, $0}' pages/Index.ets
grep -n 'this\.publishThemeCardStyle()' pages/Index.ets
grep -rn 'themeCardRadius|themeCardBorderWidth|themeCardBorderColor|themeDividerWidth|themeDividerLength|themeDividerColor|themeContainerBackground|themeItemBackground' --include=*.ets .
grep -rn 'RADIUS_INNER|RADIUS_SHEET|RADIUS_MENU' --include=*.ets .
grep -rn 'UiSection(' --include=*.ets .
```

以上命令完整输出已分别贴入 3.2.1-3.2.9。消费方八键（排除 pages/Index.ets）的命中行数依次为：themeCardRadius=39、themeCardBorderWidth=37、themeCardBorderColor=37、themeDividerWidth=5、themeDividerLength=2、themeDividerColor=2、themeContainerBackground=41、themeItemBackground=26。


## 第 4 项：阅读域的圆角散值

### 4.2.1 阅读域十个文件的 `borderRadius` 全量统计

```
pages/ReaderPage.ets
  数字: {"1":4,"2":4,"3":1,"4":2,"8":4,"10":3,"12":12,"16":6,"18":6,"20":9,"22":1,"24":2,"28":3}
  变量: {"readerTopBarButtonOuterSize":1,"readMenuBottomCornerRadius":1,"capsuleCoverSize":2,"outerSize":1}
pages/ReaderSettingsPage.ets
  数字: {"4":4,"7":1,"8":12,"9":6,"10":19,"11":8,"12":25,"13":3,"16":3,"18":6,"22":2}
  变量: {"asSheet":1}
pages/ReaderMarkingEditor.ets
  数字: {"4":1,"7":1,"10":2,"12":1,"14":1,"16":2,"18":1,"20":1}
  变量: {}
pages/ReaderSearchPage.ets
  数字: {"8":2,"12":2,"16":1,"18":2,"20":1,"22":1,"24":1,"26":1}
  变量: {}
pages/ReaderHighlightRuleSheet.ets
  数字: {"6":1,"10":3,"12":5,"14":2,"16":1,"18":2,"20":3,"22":2}
  变量: {}
pages/ReaderTextProcessingSheet.ets
  数字: {"4":1,"10":2,"12":5,"16":1,"18":5}
  变量: {}
pages/ReadAloudPlayerPage.ets
  数字: {"12":1,"16":4}
  变量: {"style":1}
pages/ReadAloudConfigPanel.ets
  数字: {"4":1,"8":1,"12":3}
  变量: {}
pages/ReaderAloudSettingsPage.ets
  数字: {"4":1,"12":4,"20":2,"22":2,"24":3}
  变量: {}
pages/ReaderBookmarkEditor.ets
  数字: {"18":1,"20":1}
  变量: {}
合计: {"1":4,"2":4,"3":1,"4":10,"6":1,"7":2,"8":19,"9":6,"10":29,"11":8,"12":58,"13":3,"14":3,"16":18,"18":23,"20":17,"22":8,"24":6,"26":1,"28":3}
不同数值个数: 20

```

本次复算与参照值一致：20 个不同数值，12 出现 58 次（最多）、10 为 29、18 为 23、8 为 19、16 为 18、20 为 17，其余 14/13/11/9/7/6/4/3/2/1/22/24/26/28 各若干。

### 4.2.2 按概念分类的明细（224 处，含 224 处数字形式）

| 文件:行 | 圆角值 | 修饰的组件 | 概念 |
| --- | --- | --- | --- |
| pages/ReaderPage.ets:4292 | 20 | ActionButton,MergedGlassDivider,ForEach（.height(40).borderRadius(20).margin({ left: 6 })） | 卡片 |
| pages/ReaderPage.ets:4335 | 20 | Weight,Items,Shadow（.borderRadius(20)） | 卡片 |
| pages/ReaderPage.ets:4468 | 12 | Image,FloatingIconCustomUri,Stack（.objectFit(ImageFit.Cover).borderRadius(12)） | 头像/图标 |
| pages/ReaderPage.ets:4480 | 18 | MenuAccentTint,MenuForeground,ReaderControlGlyph（.width(36).height(36).borderRadius(18)） | 头像/图标 |
| pages/ReaderPage.ets:4676 | 12 | TestBehavior,Image,Color（.backgroundColor(this.themeColorSurfaceSecondary).） | 头像/图标 |
| pages/ReaderPage.ets:4751 | 18 | Text,Size,Color（.backgroundColor('#B9C6FF').borderRadius(18)） | 按钮 |
| pages/ReaderPage.ets:4754 | 20 | Content,Click,Color（}.width('86%').padding(18).backgroundColor(this.th） | 卡片 |
| pages/ReaderPage.ets:4764 | 4 | Column,Click,Color（Row().width(32).height(4).backgroundColor('#C5C6CD） | 抓手/小圆点 |
| pages/ReaderPage.ets:5581 | 20 | Image,Color,MenuForeground（.borderRadius(20)） | 头像/图标 |
| pages/ReaderPage.ets:5633 | 18 | Color,Text,Size（.borderRadius(18)） | 卡片 |
| pages/ReaderPage.ets:5641 | 18 | Color,Text,Size（.borderRadius(18)） | 卡片 |
| pages/ReaderPage.ets:5646 | 20 | Color,Click,DismissDayNightReminder（.borderRadius(20)） | 卡片 |
| pages/ReaderPage.ets:5697 | 12 | Color,SelectionCardColor,Size（.borderRadius(12)） | 卡片 |
| pages/ReaderPage.ets:5750 | 12 | Color,SelectionCardColor,OpenSettings（.borderRadius(12)） | 卡片 |
| pages/ReaderPage.ets:5827 | 12 | Color,SelectionCardColor,OpenSettings（.borderRadius(12)） | 卡片 |
| pages/ReaderPage.ets:7751 | 1 | Row,InfoBatteryPercent,String（.height('100%').backgroundColor(tint).borderRadius） | 进度条/指示条 |
| pages/ReaderPage.ets:7753 | 1 | Color,Radius,Row（Column().width(2).height(5).backgroundColor(tint).） | 抓手/小圆点 |
| pages/ReaderPage.ets:7759 | 1 | Row,InfoBatteryPercent,String（.height('100%').backgroundColor(tint).borderRadius） | 进度条/指示条 |
| pages/ReaderPage.ets:7765 | 1 | Row,InfoBatteryPercent,String（.height('100%').backgroundColor(tint).borderRadius） | 进度条/指示条 |
| pages/ReaderPage.ets:7766 | 2 | Color,Radius,Row（}.width(22).height(10).backgroundColor('#33FFFFFF'） | 按钮 |
| pages/ReaderPage.ets:7771 | 2 | Row,InfoBatteryPercent,String（.height('100%').backgroundColor(tint).borderRadius） | 进度条/指示条 |
| pages/ReaderPage.ets:7772 | 2 | Color,Radius,Row（}.width(24).height(9).backgroundColor('#33FFFFFF')） | 按钮 |
| pages/ReaderPage.ets:8121 | 24 | Color,Size,Text（.borderRadius(24)） | 胶囊/按钮 |
| pages/ReaderPage.ets:8293 | 2 | Row,SelectChapterIndex（.width(4).height(44).borderRadius(2)） | 进度条/指示条 |
| pages/ReaderPage.ets:8429 | 28 | Image,Color,MenuForeground（.width(56).height(56).borderRadius(28)） | 头像/图标 |
| pages/ReaderPage.ets:8439 | 28 | Image,Color,MenuForeground（.width(56).height(56).borderRadius(28)） | 头像/图标 |
| pages/ReaderPage.ets:8469 | 8 | Size,Color,MenuAccentTint（.backgroundColor(this.readerMenuBaseColor()).borde） | 按钮 |
| pages/ReaderPage.ets:8479 | 16 | Overflow,Weight,Size（.backgroundColor(this.readerMenuContainerBaseColor） | 卡片 |
| pages/ReaderPage.ets:8491 | 16 | Weight,Content,Text（.backgroundColor(this.readerMenuContainerBaseColor） | 卡片 |
| pages/ReaderPage.ets:8502 | 16 | Weight,Content,Text（.backgroundColor(this.readerMenuContainerBaseColor） | 卡片 |
| pages/ReaderPage.ets:8511 | 16 | Weight,Content,AppGlyph（.backgroundColor(this.readerMenuContainerBaseColor） | 卡片 |
| pages/ReaderPage.ets:8540 | 24 | Color,Click,KeepReadingAnchor（.borderRadius(24)） | 胶囊/按钮 |
| pages/ReaderPage.ets:8591 | 4 | Column,Click,Color（Row().width(32).height(4).backgroundColor('#C5C6CD） | 抓手/小圆点 |
| pages/ReaderPage.ets:8603 | 16 | Size,Color,Text（.backgroundColor(this.themeAppBackground.length > ） | 卡片 |
| pages/ReaderPage.ets:8639 | 16 | MenuSelectedFill,Color,Ratio（: this.themeColorSurfaceSecondary).borderRadius(16） | 卡片 |
| pages/ReaderPage.ets:8654 | 3 | ForEach,MoreActionPages,Row（Row().width(6).height(6).borderRadius(3).margin({ ） | 抓手/小圆点 |
| pages/ReaderPage.ets:8683 | 12 | AppGlyph,Text,Size（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8686 | 20 | Click,ImageStyle,Color（}.width('86%').padding(16).backgroundColor(this.th） | 头像/图标 |
| pages/ReaderPage.ets:8708 | 12 | AppGlyph,PageAnimIndex,Text（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8717 | 12 | AppGlyph,PageAnimIndex,Text（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8720 | 20 | Click,PageAnim,Color（}.width('86%').padding(16).backgroundColor(this.th） | 卡片 |
| pages/ReaderPage.ets:8746 | 12 | UiSwitchControl,Items,Weight（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8752 | 12 | Size,Color,Text（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8758 | 8 | Size,Color,TextInput（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderPage.ets:8761 | 12 | Change,Color,Radius（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8766 | 8 | Size,Color,TextInput（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderPage.ets:8769 | 12 | Change,Color,Radius（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderPage.ets:8778 | 20 | Click,SimulatedReading,Align（}.width('86%').padding(16).backgroundColor(this.th） | 卡片 |
| pages/ReaderPage.ets:8819 | 10 | Size,Color,TextInput（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderPage.ets:8824 | 10 | Size,Color,Weight（.borderRadius(10).padding(12)） | 卡片 |
| pages/ReaderPage.ets:8837 | 18 | Text,Size,Color（.width(84).padding({ top: 10, bottom: 10 }).backgr） | 卡片 |
| pages/ReaderPage.ets:8849 | 22 | SaveChapterContent,ChapterIndex,RawText（.width('92%').height('76%').padding(18).background） | 胶囊/按钮 |
| pages/ReaderPage.ets:8889 | 10 | Weight,Size,Color（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderPage.ets:8926 | 20 | Click,Charset,Text（.width('86%').padding(18).backgroundColor(this.the） | 卡片 |
| pages/ReaderPage.ets:9087 | 18 | Color,Image,Paused（.borderRadius(18)） | 头像/图标 |
| pages/ReaderPage.ets:9112 | 28 | Color（.borderRadius(28)） | 卡片 |
| pages/ReaderPage.ets:9237 | 8 | Size,Color,Text（.backgroundColor('#B3261E').borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:638 | 8 | Text,Size,Color（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:643 | 8 | Text,Size,Color（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:646 | 12 | Click,BackgroundImageChange,Color（}.width('100%').padding(12).backgroundColor(this.r） | 头像/图标 |
| pages/ReaderSettingsPage.ets:662 | 8 | Weight,Align,Color（.backgroundColor(selectedIndex === index ? this.rs） | 按钮 |
| pages/ReaderSettingsPage.ets:667 | 12 | Click,Select,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:723 | 12 | TextInput,TitleSegDistanceChange,MenuSettingSlider（.width('100%').height(44).backgroundColor(this.rse） | 输入框 |
| pages/ReaderSettingsPage.ets:774 | 4 | Column,Content,With（Row().width(32).height(4).backgroundColor(this.rse） | 抓手/小圆点 |
| pages/ReaderSettingsPage.ets:785 | 16 | Image,Color,Stack（}.width(32).height(32).borderRadius(16)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:808 | 16 | Image,Color,Stack（}.width(32).height(32).borderRadius(16)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:895 | 12 | Color,Image,Stack（.borderRadius(12)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:901 | 13 | Color,Click,DetailSheet（.borderRadius(13)） | 卡片 |
| pages/ReaderSettingsPage.ets:948 | 8 | Text,PageAnimationLabel,Size（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:954 | 13 | Click,DetailSheet,Image（}.padding(13).backgroundColor(this.rsetCardBg).bor） | 头像/图标 |
| pages/ReaderSettingsPage.ets:958 | 8 | Text,PageAnimationEInkLabel,Size（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:960 | 13 | Click,DetailSheet,Color（}.padding(13).backgroundColor(this.rsetCardBg).bor） | 卡片 |
| pages/ReaderSettingsPage.ets:1064 | 8 | Align,Text,Size（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:1072 | 8 | Align,Text,Size（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:1086 | 12 | Change,Tips,Color（}.width('100%').backgroundColor(this.rsetCardBg).b） | 卡片 |
| pages/ReaderSettingsPage.ets:2083 | 10 | Ratio,Color,Row（.borderRadius(10).clip(true)） | 卡片 |
| pages/ReaderSettingsPage.ets:2095 | 7 | Size,Color,Text（.width(14).height(14).borderRadius(7).margin({ top） | 卡片 |
| pages/ReaderSettingsPage.ets:2105 | 10 | Text,Size,Color（.padding({ top: 9, bottom: 9 }).backgroundColor(th） | 卡片 |
| pages/ReaderSettingsPage.ets:2573 | 4 | Column,Color,Click（Row().width(32).height(4).backgroundColor(this.rse） | 抓手/小圆点 |
| pages/ReaderSettingsPage.ets:2679 | 10 | Size,Color,TextInput（.backgroundColor(this.rsetInnerBg).borderRadius(10） | 输入框 |
| pages/ReaderSettingsPage.ets:2697 | 10 | Text,Size,Color（.backgroundColor(this.themeColorAccent).borderRadi） | 卡片 |
| pages/ReaderSettingsPage.ets:2758 | 10 | Text,Size,Color（.backgroundColor(this.rsetCardBg).borderRadius(10)） | 卡片 |
| pages/ReaderSettingsPage.ets:2772 | 10 | Text,CurrentFontDisplayName,Size（.padding(12).backgroundColor(this.rsetCardBg).bord） | 卡片 |
| pages/ReaderSettingsPage.ets:2780 | 10 | Color,FontTargetPath,Align（? this.rsetSelectedBg : this.rsetCardBg).borderRad） | 卡片 |
| pages/ReaderSettingsPage.ets:2787 | 10 | Text,Size,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:2792 | 10 | Text,Size,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:2810 | 10 | Text,Size,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:2824 | 8 | Color,Weight,Align（.borderRadius(8).margin({ right: 4 })） | 卡片 |
| pages/ReaderSettingsPage.ets:2830 | 10 | Image,Color,Stack（}.width(40).height(40).backgroundColor(this.rsetIn） | 头像/图标 |
| pages/ReaderSettingsPage.ets:2864 | 8 | Weight,Align,Text（.backgroundColor(this.textBold === (READER_BODY_WE） | 按钮 |
| pages/ReaderSettingsPage.ets:2868 | 12 | Click,TextBoldChange,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:2965 | 10 | Image,Color,Text（}.width('100%').padding(12).backgroundColor(this.r） | 头像/图标 |
| pages/ReaderSettingsPage.ets:2981 | 9 | Click,TextMenuEntry,Image（.backgroundColor(this.rsetCardBg).borderRadius(9).） | 头像/图标 |
| pages/ReaderSettingsPage.ets:2989 | 10 | Image,Color,Text（}.width('100%').padding(12).backgroundColor(this.r） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3005 | 9 | Click,TextMenuEntry,Image（.backgroundColor(this.rsetCardBg).borderRadius(9).） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3013 | 10 | Image,Color,Text（}.width('100%').padding(12).backgroundColor(this.r） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3023 | 9 | Click,TextMenuEntry,Image（.backgroundColor(this.rsetCardBg).borderRadius(9).） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3030 | 18 | Text,Size,Color（.backgroundColor(this.rsetAccent).borderRadius(18)） | 按钮 |
| pages/ReaderSettingsPage.ets:3053 | 10 | Color,Weight,Content（.borderRadius(10).margin({ right: columnIndex < 2 ） | 卡片 |
| pages/ReaderSettingsPage.ets:3068 | 9 | Color,Image,Text（).borderRadius(9).margin({ bottom: 5 }).onClick(()） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3085 | 10 | Size,Color,TextInput（.backgroundColor(this.rsetInnerBg).borderRadius(10） | 输入框 |
| pages/ReaderSettingsPage.ets:3090 | 10 | Size,Color,TextInput（.backgroundColor(this.rsetInnerBg).borderRadius(10） | 输入框 |
| pages/ReaderSettingsPage.ets:3098 | 18 | Text,Size,Color（.backgroundColor(this.rsetInnerBg).borderRadius(18） | 按钮 |
| pages/ReaderSettingsPage.ets:3102 | 18 | Text,Size,Color（.backgroundColor(this.rsetAccent).borderRadius(18)） | 按钮 |
| pages/ReaderSettingsPage.ets:3168 | 12 | Color,Image,Fit（}.width(62).height(62).backgroundColor(this.rsetIn） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3176 | 12 | Blank,Items,Size（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:3195 | 8 | Text,Size,Color（.padding(9).backgroundColor(this.rsetInnerBg).bord） | 按钮 |
| pages/ReaderSettingsPage.ets:3271 | 10 | Color,Image,Text（).borderRadius(10).margin({ bottom: 6 }).onClick((） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3276 | 10 | Size,Color,TextInput（.backgroundColor(this.rsetInnerBg).borderRadius(10） | 输入框 |
| pages/ReaderSettingsPage.ets:3281 | 18 | Text,Size,Color（.backgroundColor(this.rsetAccent).borderRadius(18)） | 按钮 |
| pages/ReaderSettingsPage.ets:3318 | 22 | Effect,Weight,Bar（}.width('88%').height('86%').backgroundColor('#F21） | 胶囊/按钮 |
| pages/ReaderSettingsPage.ets:3480 | 4 | Column,Click,Color（Row().width(32).height(4).backgroundColor(this.rse） | 抓手/小圆点 |
| pages/ReaderSettingsPage.ets:3512 | 18 | Color,Image,Stack（}.width(36).height(36).borderRadius(18).background） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3546 | 12 | ActionEnd（.backgroundColor(this.rsetCardBg).borderRadius(12)） | 卡片 |
| pages/ReaderSettingsPage.ets:3686 | 4 | Column,Click,ButtonConfigSheet（Row().width(32).height(4).backgroundColor(this.rse） | 抓手/小圆点 |
| pages/ReaderSettingsPage.ets:3730 | 16 | Color,Image,ButtonCustomIcon（}.width(32).height(32).borderRadius(16).background） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3736 | 18 | Color,Image,Stack（}.width(36).height(36).borderRadius(18).background） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3771 | 12 | ActionEnd（.backgroundColor(this.rsetCardBg).borderRadius(12)） | 卡片 |
| pages/ReaderSettingsPage.ets:3794 | 22 | SheetWidth,SheetHeight,Self（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderSettingsPage.ets:3862 | 9 | Color,Content,Image（.borderRadius(9)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3882 | 9 | Color,Content,Image（.borderRadius(9)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:3907 | 11 | Color,Weight,Align（.borderRadius(11).padding(9).margin({ left: index ） | 卡片 |
| pages/ReaderSettingsPage.ets:3911 | 12 | Click,Change,Radius（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:3954 | 12 | Change,OrCreate（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:3978 | 11 | Color,Weight,Align（.borderRadius(11).padding(9).onClick(() => this.on） | 卡片 |
| pages/ReaderSettingsPage.ets:3982 | 11 | Color,Weight,Align（.borderRadius(11).padding(9).margin({ left: 8 }).o） | 卡片 |
| pages/ReaderSettingsPage.ets:3984 | 12 | Radius,Click,Change（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4012 | 12 | Change,UiSwitchControl,Click（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4045 | 12 | Content,Click,Change（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4079 | 8 | Size,Color,Text（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:4081 | 12 | Text,Size,Color（}.width('100%').height(46).padding(8).backgroundCo） | 卡片 |
| pages/ReaderSettingsPage.ets:4114 | 8 | Size,Color,Text（.backgroundColor(this.rsetInnerBg).borderRadius(8)） | 按钮 |
| pages/ReaderSettingsPage.ets:4116 | 12 | Text,Size,Color（}.width('100%').height(50).padding(10).backgroundC） | 卡片 |
| pages/ReaderSettingsPage.ets:4146 | 11 | Row,Items,Weight（Column().width(22).height(22).backgroundColor('#E6） | 按钮 |
| pages/ReaderSettingsPage.ets:4147 | 11 | Column,Color,Radius（Column().width(22).height(22).backgroundColor(this） | 按钮 |
| pages/ReaderSettingsPage.ets:4150 | 12 | Text,Size,Color（}.width('100%').padding(10).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4178 | 12 | Change,UiSwitchControl,Items（}.width('100%').padding(10).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4201 | 12 | Text,Size,Color（}.width('100%').padding(10).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4234 | 12 | Change,Color,Slider（}.width('100%').padding(10).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4264 | 11 | Color,Column,Row（.borderRadius(11)） | 卡片 |
| pages/ReaderSettingsPage.ets:4268 | 11 | Color,Column,Radius（.borderRadius(11).margin({ left: 5 })） | 卡片 |
| pages/ReaderSettingsPage.ets:4271 | 12 | Text,Size,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4292 | 12 | Text,Size,Color（}.width('100%').padding(12).backgroundColor(this.r） | 卡片 |
| pages/ReaderSettingsPage.ets:4324 | 11 | Content,Color,Image（.borderRadius(11).clip(true)） | 头像/图标 |
| pages/ReaderSettingsPage.ets:4366 | 12 | Color,Weight,Align（.borderRadius(12)） | 卡片 |
| pages/ReaderSettingsPage.ets:4377 | 12 | Image,Color,Stack（.width(36).height(36).borderRadius(12)） | 头像/图标 |
| pages/ReaderMarkingEditor.ets:375 | 4 | Row,ForEach,Column（.width(20).height(20).borderRadius(4)） | 卡片 |
| pages/ReaderMarkingEditor.ets:384 | 7 | Row,Click,Color（Row().width(28).height(28).borderRadius(7)） | 卡片 |
| pages/ReaderMarkingEditor.ets:403 | 12 | Size,Color,Text（.width('100%').padding(10).backgroundColor(this.th） | 按钮 |
| pages/ReaderMarkingEditor.ets:446 | 10 | Text,Size,Color（}.edgeEffect(EdgeEffect.None).height(76).width('10） | 按钮 |
| pages/ReaderMarkingEditor.ets:487 | 10 | Color,Items,Weight（.borderRadius(10).margin({ bottom: 4 })） | 卡片 |
| pages/ReaderMarkingEditor.ets:501 | 14 | Size,Color,Text（.backgroundColor(this.effect === item ? this.theme） | 输入框 |
| pages/ReaderMarkingEditor.ets:512 | 16 | Stack,ForEach,Flex（Row().width(32).height(32).backgroundColor(item).b） | 按钮 |
| pages/ReaderMarkingEditor.ets:519 | 16 | Stack,Click,Color（Row().width(32).height(32).borderRadius(16)） | 卡片 |
| pages/ReaderMarkingEditor.ets:553 | 18 | Text,Size,Color（.backgroundColor(this.themeColorSecondaryContainer） | 按钮 |
| pages/ReaderMarkingEditor.ets:556 | 20 | Click,Save,Color（}.width('calc(100% - 32vp)').padding(16).backgroun） | 卡片 |
| pages/ReaderSearchPage.ets:365 | 22 | Image,Color,Stack（}.width(40).height(40).backgroundColor(this.themeA） | 头像/图标 |
| pages/ReaderSearchPage.ets:372 | 18 | Color,Image,Stack（}.width(36).height(36).borderRadius(18)） | 头像/图标 |
| pages/ReaderSearchPage.ets:378 | 18 | Color,Image,Stack（}.width(36).height(36).borderRadius(18)） | 头像/图标 |
| pages/ReaderSearchPage.ets:408 | 24 | Click,Search,Image（}.padding({ left: 14, right: 10, top: 7, bottom: 7） | 头像/图标 |
| pages/ReaderSearchPage.ets:425 | 16 | Color,Size,Text（.borderRadius(16)） | 卡片 |
| pages/ReaderSearchPage.ets:484 | 12 | Color,Click,SearchHistory（.borderRadius(12)） | 卡片 |
| pages/ReaderSearchPage.ets:495 | 20 | Color,Text,Size（.borderRadius(20)） | 卡片 |
| pages/ReaderSearchPage.ets:537 | 8 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderSearchPage.ets:543 | 8 | Size,Color,Text（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderSearchPage.ets:550 | 12 | Color,Radius,Size（.borderRadius(12)） | 卡片 |
| pages/ReaderSearchPage.ets:578 | 26 | Color,Image,AppGlyph（.borderRadius(26)） | 头像/图标 |
| pages/ReaderHighlightRuleSheet.ets:231 | 10 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:234 | 10 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:245 | 12 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:600 | 14 | Items,Click,Text（}.width('100%').padding(12).backgroundColor(this.t） | 卡片 |
| pages/ReaderHighlightRuleSheet.ets:642 | 22 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 胶囊/按钮 |
| pages/ReaderHighlightRuleSheet.ets:647 | 22 | Text,Size,Color（.backgroundColor('#B9C6FF').borderRadius(22).onCli） | 胶囊/按钮 |
| pages/ReaderHighlightRuleSheet.ets:668 | 12 | Text,ScopeLabel,Size（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:706 | 12 | Text,Label,Size（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:728 | 6 | Color,BackgroundColor,TextColor（.borderRadius(6)） | 卡片 |
| pages/ReaderHighlightRuleSheet.ets:734 | 16 | Items,DecorationType,Radius（.padding(10).backgroundColor(this.themeColorSurfac） | 卡片 |
| pages/ReaderHighlightRuleSheet.ets:764 | 12 | Text,DisplayName,Size（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:786 | 12 | Color,Text,Size（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:819 | 10 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceElevated).b） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:857 | 20 | Text,Size,Color（.backgroundColor('#B9C6FF').borderRadius(20)） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:875 | 18 | Text,Size,Color（.backgroundColor(this.themeColorErrorContainer).bo） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:878 | 18 | Content,Click,Delete（}.width('82%').padding(18).backgroundColor(this.th） | 输入框 |
| pages/ReaderHighlightRuleSheet.ets:902 | 14 | Change,PresetSelection,PresetSelectable（}.width('100%').padding(12).backgroundColor(this.t） | 卡片 |
| pages/ReaderHighlightRuleSheet.ets:921 | 20 | Size,Color,Text（.backgroundColor('#B9C6FF').borderRadius(20)） | 按钮 |
| pages/ReaderHighlightRuleSheet.ets:926 | 20 | Color,Click,Presets（.borderRadius(20).zIndex(3)） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:170 | 4 | Column,Click,Close（Row().width(34).height(4).backgroundColor('#C5C6CD） | 按钮 |
| pages/ReaderTextProcessingSheet.ets:181 | 16 | Size,Color,Text（.backgroundColor(this.themeAppBackground.length > ） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:187 | 18 | Align,Weight,Text（.backgroundColor(this.activeTab === 0 ? this.theme） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:191 | 18 | Align,Weight,Text（.backgroundColor(this.activeTab === 1 ? this.theme） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:218 | 12 | Click,ReplaceResetToDefault,Text（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:227 | 12 | Weight,Change,Color（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:230 | 12 | AppGlyph,Stack,Color（}.width(38).height(42).backgroundColor(this.themeC） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:234 | 12 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderTextProcessingSheet.ets:256 | 18 | Text,Size,Color（.backgroundColor(this.themeColorSurfaceTertiary).b） | 输入框 |
| pages/ReaderTextProcessingSheet.ets:309 | 10 | RuleEnabledChange,UiSwitchControl,Items（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:326 | 12 | Change,Color,Weight（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:352 | 10 | Click,Text,Size（.backgroundColor(this.themeColorSurfaceSecondary).） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:382 | 18 | Click,Text,Size（}.width('88%').padding(18).backgroundColor(this.th） | 卡片 |
| pages/ReaderTextProcessingSheet.ets:406 | 18 | ContentProcessDelete,Click,Text（}.width('88%').padding(18).backgroundColor(this.th） | 卡片 |
| pages/ReadAloudPlayerPage.ets:220 | 16 | Ratio,Fit,Image（.borderRadius(16).shadow({ radius: 24, color: '#66） | 头像/图标 |
| pages/ReadAloudPlayerPage.ets:226 | 16 | Size,Color,Text（.width('52%').aspectRatio(5 / 7).borderRadius(16)） | 卡片 |
| pages/ReadAloudPlayerPage.ets:271 | 16 | Height,Weight,Color（.borderRadius(16)） | 卡片 |
| pages/ReadAloudPlayerPage.ets:448 | 16 | Text,Size,Color（.backgroundColor(this.dark ? '#33FFFFFF' : '#E8E9E） | 按钮 |
| pages/ReadAloudPlayerPage.ets:488 | 12 | Content,Text,Size（.borderRadius(12).onClick(() => this.onAction())） | 卡片 |
| pages/ReadAloudConfigPanel.ets:108 | 12 | Blur,Color,Content（.borderRadius(12)） | 卡片 |
| pages/ReadAloudConfigPanel.ets:123 | 4 | Color,Row,Column（.borderRadius(4)） | 卡片 |
| pages/ReadAloudConfigPanel.ets:277 | 12 | Blur,Color,Size（.borderRadius(12)） | 卡片 |
| pages/ReadAloudConfigPanel.ets:301 | 8 | Text,Size,Color（.backgroundColor(glassColor(this.themeColorSurface） | 按钮 |
| pages/ReadAloudConfigPanel.ets:311 | 12 | Blur,Color,Size（.borderRadius(12)） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:78 | 4 | Color,Row,Column（.borderRadius(4)） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:112 | 24 | Color,Content,Weight（.backdropBlur(12).borderRadius(24)） | 胶囊/按钮 |
| pages/ReaderAloudSettingsPage.ets:117 | 20 | Color,Click,Next（.backdropBlur(16).borderRadius(20)） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:163 | 12 | Align,Text,Size（.borderRadius(12).backgroundColor(this.themeColorA） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:176 | 12 | TimerChange（.backgroundColor(glassColor(this.themeColorSurface） | 按钮 |
| pages/ReaderAloudSettingsPage.ets:185 | 22 | Weight,Align,Color（.backgroundColor(glassColor(this.themeColorSurface） | 胶囊/按钮 |
| pages/ReaderAloudSettingsPage.ets:190 | 22 | Weight,Align,Color（.backgroundColor(glassColor(this.themeColorSurface） | 胶囊/按钮 |
| pages/ReaderAloudSettingsPage.ets:196 | 20 | Color,Click,TurnChapter（.backdropBlur(16).borderRadius(20)） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:265 | 24 | Weight,Image,Color（.backgroundColor(glassColor(this.themeColorSurface） | 头像/图标 |
| pages/ReaderAloudSettingsPage.ets:290 | 12 | Size,Change,Color（.backgroundColor(glassColor(this.themeColorSurface） | 卡片 |
| pages/ReaderAloudSettingsPage.ets:315 | 12 | Size,Image,Color（.backgroundColor(glassColor(this.themeColorSurface） | 头像/图标 |
| pages/ReaderAloudSettingsPage.ets:345 | 24 | Image,Color（.width(48).height(48).borderRadius(24)） | 头像/图标 |
| pages/ReaderBookmarkEditor.ets:59 | 18 | Text,Size,Color（.backgroundColor('#454B62').borderRadius(18)） | 按钮 |
| pages/ReaderBookmarkEditor.ets:62 | 20 | Click,Save,Color（}.width('calc(100% - 36vp)').padding(18).backgroun） | 卡片 |


### 4.2.3 「卡片」概念的圆角值验证

阅读域「卡片」概念在 components 层面出现 18/20/22/24/26 五种值。逐处如下（均出自 pages/ReaderSearchPage.ets）：

| 值 | 文件:行 | 源码 |
| --- | --- | --- |
| 18 | pages/ReaderSearchPage.ets:372 | }.width(36).height(36).borderRadius(18) |
| 18 | pages/ReaderSearchPage.ets:378 | }.width(36).height(36).borderRadius(18) |
| 20 | pages/ReaderSearchPage.ets:495 | .borderRadius(20) |
| 22 | pages/ReaderSearchPage.ets:365 | .borderRadius(22) |
| 24 | pages/ReaderSearchPage.ets:408 | .borderRadius(24) |
| 26 | pages/ReaderSearchPage.ets:578 | .borderRadius(26) |
其中 :365 修饰 40×40 返回按钮、:408 修饰搜索框容器、:495/:578 修饰结果卡片；18 修饰 36×36 图标按钮。参照判断「一个文件里就有 18/20/22/24/26 五档」在本文件成立，但五档对应的组件概念不完全相同。

### 4.2.4 变量形式的圆角定义追溯

| 变量名 | 使用处 | 定义文件:行 | 定义时的值 |
| --- | --- | --- | --- |
| readerTopBarButtonOuterSize | pages/ReaderPage.ets:4263 | pages/ReaderPage.ets:1537 | 方法 `private readerTopBarButtonOuterSize(): number`，注释 pages/ReaderPage.ets:1533 记为 `outerSize = if (glassEnabled) 48.dp else 40.dp`，内层内容区恒 40 |
| readMenuBottomCornerRadius | pages/ReaderPage.ets:8398 | pages/ReaderPage.ets:353 | `@Prop readMenuBottomCornerRadius: number = 32`；注释 pages/ReaderPage.ets:352 记上游 ReadSettings.kt:94 默认 32，夹 0-32 |
| capsuleCoverSize | pages/ReaderPage.ets:9062/:9071 | pages/ReaderPage.ets:521 | `private readonly capsuleCoverSize: number = 48` |
| outerSize | pages/ReaderPage.ets:9244 | pages/ReaderPage.ets:9224 | `@Prop outerSize: number = 40` |
| asSheet | pages/ReaderSettingsPage.ets:852 | pages/ReaderSettingsPage.ets:359 | `@Prop @Watch('onAsSheetChanged') asSheet: boolean = false`；:852 为 `.borderRadius(this.asSheet ? 22 : 0)` |
| style | pages/ReadAloudPlayerPage.ets:469 | pages/ReadAloudPlayerPage.ets:464-:471 内的 `this.style` | `.borderRadius(this.style === 2 ? 27 : 22)`，:468 宽高为 54/44，相当于半宽 |

### 4.2.5 上游阅读域 24 处圆角与本地散值对照

| 上游文件:行 | 上游值 | 对应的本地位置 | 本地值 | 差值 |
| --- | --- | --- | --- | --- |
| ui/book/read/MarkingSelectionMenu.kt:481 | 12.dp | pages/ReaderMarkingEditor.ets / pages/ReaderPage.ets 选区菜单卡片(:5697/:5750/:5827) | 12 | 0 |
| ui/book/read/MarkingSelectionMenu.kt:553 | 16.dp | 本地无对应 | — | — |
| ui/book/read/ReadAloudCapsule.kt:290 | cornerRadius 变量 | pages/ReadAloudPlayerPage.ets:469 | style===2 ? 27 : 22 | 变量不同名 |
| ui/book/read/ReadBookMenuBar.kt:193 | 40.dp | pages/ReaderPage.ets:353（readMenuBottomCornerRadius 注释指向此值） | 32 | 8 |
| ui/book/read/ReadBookMenuBar.kt:435 | mainCorner 变量 | pages/ReaderPage.ets:8377-:8380 | readMenuBottomCornerRadius = 32 | 变量不同名 |
| ui/book/read/ReadBookMenuBar.kt:437 | 变量（多行） | 本地无对应 | — | — |
| ui/book/read/ReadBookMenuBar.kt:445 | mainCorner 变量 | pages/ReaderPage.ets:8398 | readMenuBottomCornerRadius = 32 | 变量不同名 |
| ui/book/read/ReadBookMenuBar.kt:447 | topStart/topEnd = mainCorner | 本地无对应 | — | — |
| ui/book/read/ReadBookMenuBarSearch.kt:150 | 16.dp | pages/ReaderSearchPage.ets:372/:378 | 18 | 2 |
| ui/book/read/ReadBookMenuBarTitle.kt:499 | 50（胶囊） | pages/ReaderPage.ets:4263 | readerTopBarButtonOuterSize() / 2 = 20 或 24 | 胶囊值不同 |
| ui/book/read/ReadBookMenuBarTitle.kt:833 | 50（胶囊） | 本地无对应 | — | — |
| ui/book/read/ReadBookMenuBarTool.kt:425 | 8.dp | pages/ReaderPage.ets:8469 | 8 | 0 |
| ui/book/read/sheet/AiCastDialogSheet.kt:546 | 12.dp | pages/ReadAloudConfigPanel.ets:12 等 | 12 | 0 |
| ui/book/read/sheet/AiCastDialogSheet.kt:586 | 12.dp | 本地无对应 | — | — |
| ui/book/read/sheet/CastSheetCard.kt:59 | corner 变量 | 本地无对应 | — | — |
| ui/book/read/sheet/MarkingSheet.kt:367 | 8.dp | pages/ReaderMarkingEditor.ets 中 8 的圆角 | 8 | 0 |
| ui/book/read/sheet/ReaderAudioDownloadSheet.kt:391 | 3.dp | 本地无对应 | — | — |
| ui/book/read/sheet/ReaderBookSheet.kt:572 | 10.dp | pages/ReaderSettingsPage.ets:2679 | 10 | 0 |
| ui/book/read/sheet/ReaderBookSheet.kt:639 | 10.dp | 本地无对应 | — | — |
| ui/book/read/sheet/ReaderBookSheet.kt:1040 | 8.dp | pages/ReaderPage.ets:8469 | 8 | 0 |
| ui/book/read/sheet/TextProcessingSheet.kt:158 | 6.dp | 本地无对应 | — | — |
| ui/book/read/sheet/TextProcessingSheet.kt:515 | 10.dp | 本地无对应 | — | — |
| ui/book/read/sheet/TextProcessingSheet.kt:558 | 10.dp | 本地无对应 | — | — |
| ui/book/read/TranslationThinkingCapsule.kt:45 | 24.dp | pages/ReaderPage.ets:8121 | 24 | 0 |

对照中「本地无对应」按第 4.1 节要求不硬凑。上游值取 ui/book/read/ 下 `RoundedCornerShape(` 24 处原文（见第 1 项），本地值取 entry/src/main/ets/ 下十个阅读域文件的 `borderRadius(` 数字形式。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
PYTHONIOENCODING=utf-8 python -c "<第4.2.1节给出的统计脚本>"
grep -nE 'borderRadius\((18|20|22|24|26)\)' entry/src/main/ets/pages/ReaderSearchPage.ets
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
grep -rn 'RoundedCornerShape(' --include=*.kt ui/book/read/
```

统计脚本完整输出已贴入 4.2.1；上游 24 处原文逐条列于 4.2.5 第一列。


## 第 5 项：上游的面板容器 —— AppModalBottomSheet 全解

### 5.2.1 `ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt` 全文（274 行，带行号）

```
1	package io.legado.app.ui.widget.components.modalBottomSheet
2	
3	import androidx.compose.animation.animateContentSize
4	import androidx.compose.foundation.layout.Box
5	import androidx.compose.foundation.layout.Column
6	import androidx.compose.foundation.layout.ColumnScope
7	import androidx.compose.foundation.layout.WindowInsets
8	import androidx.compose.foundation.layout.fillMaxWidth
9	import androidx.compose.foundation.layout.heightIn
10	import androidx.compose.foundation.layout.navigationBarsPadding
11	import androidx.compose.foundation.layout.padding
12	import androidx.compose.material3.BottomSheetDefaults
13	import androidx.compose.material3.ExperimentalMaterial3Api
14	import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
15	import androidx.compose.material3.MaterialExpressiveTheme
16	import androidx.compose.material3.ModalBottomSheet
17	import androidx.compose.material3.MotionScheme
18	import androidx.compose.material3.Shapes
19	import androidx.compose.material3.SheetValue.Expanded
20	import androidx.compose.material3.SheetValue.Hidden
21	import androidx.compose.material3.Text
22	import androidx.compose.material3.Typography
23	import androidx.compose.material3.rememberBottomSheetState
24	import androidx.compose.runtime.Composable
25	import androidx.compose.runtime.CompositionLocalProvider
26	import androidx.compose.runtime.getValue
27	import androidx.compose.runtime.mutableStateOf
28	import androidx.compose.runtime.remember
29	import androidx.compose.runtime.setValue
30	import androidx.compose.ui.Alignment
31	import androidx.compose.ui.Modifier
32	import androidx.compose.ui.platform.LocalDensity
33	import androidx.compose.ui.platform.LocalWindowInfo
34	import androidx.compose.ui.text.style.TextAlign
35	import androidx.compose.ui.text.style.TextOverflow
36	import androidx.compose.ui.unit.DpSize
37	import androidx.compose.ui.unit.dp
38	import io.legado.app.ui.theme.LegadoTheme
39	import io.legado.app.ui.theme.LocalLegadoThemeColors
40	import io.legado.app.ui.theme.ProvideAppContentColor
41	import io.legado.app.ui.theme.ProvideAppDensity
42	import io.legado.app.ui.theme.ThemeResolver
43	import io.legado.app.ui.widget.components.menuItem.LocalUseMiuixWindowPopup
44	import top.yukonga.miuix.kmp.window.WindowBottomSheet
45	
46	@OptIn(ExperimentalMaterial3Api::class, ExperimentalMaterial3ExpressiveApi::class)
47	@Composable
48	fun AppModalBottomSheet(
49	    show: Boolean,
50	    onDismissRequest: () -> Unit,
51	    modifier: Modifier = Modifier,
52	    title: String? = null,
53	    startAction: @Composable (() -> Unit)? = null,
54	    endAction: @Composable (() -> Unit)? = null,
55	    animateContentSize: Boolean = true,
56	    contentWindowInsets: @Composable () -> WindowInsets = { BottomSheetDefaults.modalWindowInsets },
57	    contentPaddingEnabled: Boolean = true,
58	    sheetGesturesEnabled: Boolean = true,
59	    content: @Composable ColumnScope.() -> Unit
60	) {
61	    val colorScheme = LocalLegadoThemeColors.current.colorScheme
62	    val sheetContainerColor = LegadoTheme.colorScheme.surfaceContainer
63	    val sheetContentColor = LegadoTheme.colorScheme.onSurface
64	    val sheetDragHandleColor = LegadoTheme.colorScheme.onSurfaceVariant
65	
66	    if (ThemeResolver.isMiuixEngine(LegadoTheme.composeEngine)) {
67	        WindowBottomSheet(
68	            show = show,
69	            modifier = modifier,
70	            title = title,
71	            startAction = startAction?.let { action ->
72	                {
73	                    ProvideAppDensity {
74	                        ProvideAppContentColor(sheetContentColor) {
75	                            CompositionLocalProvider(LocalUseMiuixWindowPopup provides true) {
76	                                Box(
77	                                    modifier = if (contentPaddingEnabled) Modifier
78	                                    else Modifier.padding(start = 16.dp),
79	                                ) { action() }
80	                            }
81	                        }
82	                    }
83	                }
84	            },
85	            endAction = endAction?.let { action ->
86	                {
87	                    ProvideAppDensity {
88	                        ProvideAppContentColor(sheetContentColor) {
89	                            CompositionLocalProvider(LocalUseMiuixWindowPopup provides true) {
90	                                Box(
91	                                    modifier = if (contentPaddingEnabled) Modifier
92	                                    else Modifier.padding(end = 16.dp),
93	                                ) { action() }
94	                            }
95	                        }
96	                    }
97	                }
98	            },
99	            insideMargin = if (contentPaddingEnabled) DpSize(16.dp, 0.dp) else DpSize(0.dp, 0.dp),
100	            backgroundColor = sheetContainerColor,
101	            dragHandleColor = sheetDragHandleColor,
102	            onDismissRequest = onDismissRequest,
103	            enableWindowDim = true,
104	        ) {
105	            ProvideAppDensity {
106	                ProvideAppContentColor(sheetContentColor) {
107	                    CompositionLocalProvider(LocalUseMiuixWindowPopup provides true) {
108	                        Column(
109	                            modifier = Modifier
110	                                .fillMaxWidth()
111	                                .let {
112	                                    if (contentPaddingEnabled) {
113	                                        it.padding(bottom = 24.dp)
114	                                    } else {
115	                                        it.navigationBarsPadding()
116	                                    }
117	                                }
118	                                .let { contentModifier ->
119	                                    if (animateContentSize) contentModifier.animateContentSize() else contentModifier
120	                                },
121	                            content = content
122	                        )
123	                    }
124	                }
125	            }
126	        }
127	    } else {
128	        if (show) {
129	            val sheetState = rememberBottomSheetState(
130	                initialValue = Hidden,
131	                enabledValues = setOf(Hidden, Expanded)
132	            )
133	            val density = LocalDensity.current
134	            val maxHeight = with(density) {
135	                val containerHeight = LocalWindowInfo.current.containerSize.height.toDp()
136	                containerHeight * 0.8f
137	            }
138	
139	            MaterialExpressiveTheme(
140	                colorScheme = colorScheme,
141	                typography = Typography(),
142	                motionScheme = MotionScheme.expressive(),
143	                shapes = Shapes()
144	            ) {
145	                ModalBottomSheet(
146	                    onDismissRequest = onDismissRequest,
147	                    sheetState = sheetState,
148	                    containerColor = sheetContainerColor,
149	                    contentColor = sheetContentColor,
150	                    dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) },
151	                    contentWindowInsets = contentWindowInsets,
152	                    sheetGesturesEnabled = sheetGesturesEnabled,
153	                ) {
154	                    ProvideAppDensity {
155	                        Column(
156	                            modifier = Modifier
157	                                .fillMaxWidth()
158	                                .let {
159	                                    if (contentPaddingEnabled) {
160	                                        it.padding(start = 16.dp, end = 16.dp, bottom = 16.dp)
161	                                    } else {
162	                                        it
163	                                    }
164	                                }
165	                                .heightIn(max = maxHeight)
166	                                .let { contentModifier ->
167	                                    if (animateContentSize) contentModifier.animateContentSize() else contentModifier
168	                                }
169	                                .then(modifier)
170	                        ) {
171	                            val hasHeader =
172	                                !title.isNullOrEmpty() || startAction != null || endAction != null
173	
174	                            if (hasHeader) {
175	                                Box(
176	                                    modifier = Modifier
177	                                        .fillMaxWidth()
178	                                        .padding(bottom = 16.dp),
179	                                    contentAlignment = Alignment.Center
180	                                ) {
181	                                    if (startAction != null) {
182	                                        Box(
183	                                            modifier = Modifier
184	                                                .align(Alignment.CenterStart)
185	                                                .let {
186	                                                    if (contentPaddingEnabled) it else it.padding(
187	                                                        start = 16.dp
188	                                                    )
189	                                                }
190	                                        ) {
191	                                            startAction()
192	                                        }
193	                                    }
194	
195	                                    if (!title.isNullOrEmpty()) {
196	                                        Text(
197	                                            text = title,
198	                                            style = LegadoTheme.typography.titleMediumEmphasized,
199	                                            color = sheetContentColor,
200	                                            textAlign = TextAlign.Center,
201	                                            maxLines = 1,
202	                                            overflow = TextOverflow.Ellipsis,
203	                                            modifier = Modifier.padding(horizontal = 56.dp)
204	                                        )
205	                                    }
206	
207	                                    if (endAction != null) {
208	                                        Box(
209	                                            modifier = Modifier
210	                                                .align(Alignment.CenterEnd)
211	                                                .let {
212	                                                    if (contentPaddingEnabled) it else it.padding(
213	                                                        end = 16.dp
214	                                                    )
215	                                                }
216	                                        ) {
217	                                            endAction()
218	                                        }
219	                                    }
220	                                }
221	                            }
222	
223	                            content()
224	                        }
225	                    }
226	                }
227	            }
228	        }
229	    }
230	}
231	
232	/**
233	 * 专为 nullable 数据设计的 AppModalBottomSheet 重载。
234	 * 当 [data] 不为 null 时显示弹窗；当 [data] 变为 null 时，自动缓存最后一次数据并播放退出动画。
235	 */
236	@OptIn(ExperimentalMaterial3Api::class, ExperimentalMaterial3ExpressiveApi::class)
237	@Composable
238	fun <T> AppModalBottomSheet(
239	    data: T?,
240	    onDismissRequest: () -> Unit,
241	    modifier: Modifier = Modifier,
242	    title: String? = null,
243	    startAction: @Composable (() -> Unit)? = null,
244	    endAction: @Composable (() -> Unit)? = null,
245	    animateContentSize: Boolean = true,
246	    contentWindowInsets: @Composable () -> WindowInsets = { BottomSheetDefaults.modalWindowInsets },
247	    sheetGesturesEnabled: Boolean = true,
248	    content: @Composable ColumnScope.(T) -> Unit
249	) {
250	    var cachedData by remember { mutableStateOf(data) }
251	
252	    if (data != null) {
253	        cachedData = data
254	    }
255	
256	    val currentData = cachedData
257	    AppModalBottomSheet(
258	        show = data != null,
259	        onDismissRequest = onDismissRequest,
260	        modifier = modifier,
261	        title = title,
262	        startAction = startAction,
263	        endAction = endAction,
264	        animateContentSize = animateContentSize,
265	        contentWindowInsets = contentWindowInsets,
266	        sheetGesturesEnabled = sheetGesturesEnabled,
267	        content = {
268	            if (currentData != null) {
269	                content(currentData)
270	            }
271	        }
272	    )
273	}
274	
```

两个重载：

1. `fun AppModalBottomSheet(...)` 定义于 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:48，参数逐项：`show: Boolean` (:49)、`onDismissRequest: () -> Unit` (:50)、`modifier: Modifier = Modifier` (:51)、`title: String? = null` (:52)、`startAction: @Composable (() -> Unit)? = null` (:53)、`endAction: @Composable (() -> Unit)? = null` (:54)、`animateContentSize: Boolean = true` (:55)、`contentWindowInsets: @Composable () -> WindowInsets = { BottomSheetDefaults.modalWindowInsets }` (:56)、`contentPaddingEnabled: Boolean = true` (:57)、`sheetGesturesEnabled: Boolean = true` (:58)、`content: @Composable ColumnScope.() -> Unit` (:59)。
2. `fun <T> AppModalBottomSheet(...)` 定义于 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:238，参数：`data: T?` (:239)、`onDismissRequest` (:240)、`modifier = Modifier` (:241)、`title: String? = null` (:242)、`startAction` (:243)、`endAction` (:244)、`animateContentSize: Boolean = true` (:245)、`contentWindowInsets` (:246)、`sheetGesturesEnabled: Boolean = true` (:247)、`content: @Composable ColumnScope.(T) -> Unit` (:248)。该重载无 `show` 与 `contentPaddingEnabled`，用 `data != null` 作为 show (:258)，并缓存最后一份数据 :250-:256。

- Miuix 分支：判断 `ThemeResolver.isMiuixEngine(LegadoTheme.composeEngine)` 位于 :66，为真时走 `WindowBottomSheet(...)` :67-:126；`insideMargin = if (contentPaddingEnabled) DpSize(16.dp, 0.dp) else DpSize(0.dp, 0.dp)` (:99)，`backgroundColor = sheetContainerColor` (:100)、`dragHandleColor = sheetDragHandleColor` (:101)、`enableWindowDim = true` (:103)；内容 Column 在 contentPaddingEnabled 时 `padding(bottom = 24.dp)` (:113)，否则 `navigationBarsPadding()` (:115)。
- 默认分支：`if (show)` 位于 :128；`rememberBottomSheetState(initialValue = Hidden, enabledValues = setOf(Hidden, Expanded))` 位于 :129-:132；`maxHeight` 算式 :134-:137：`val containerHeight = LocalWindowInfo.current.containerSize.height.toDp()` (:135)、`containerHeight * 0.8f` (:136)；`MaterialExpressiveTheme(... shapes = Shapes())` :139-:144；`ModalBottomSheet(...)` :145-:153，其中容器色 :148、内容色 :149、`dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) }` :150。
- 内容内边距：`if (contentPaddingEnabled) it.padding(start = 16.dp, end = 16.dp, bottom = 16.dp) else it` (:159-:164)；`.heightIn(max = maxHeight)` (:165)。
- `animateContentSize`：默认分支挂在 `.let { contentModifier -> if (animateContentSize) contentModifier.animateContentSize() else contentModifier }` (:166-:168)；Miuix 分支同类写法在 :118-:120。
- 标题行：`val hasHeader = !title.isNullOrEmpty() || startAction != null || endAction != null` (:171-:172)；`if (hasHeader)` 分支 :174-:221；外层 Box `fillMaxWidth().padding(bottom = 16.dp)`、居中 (:175-:180)；标题 `Text` :196-:204，样式 `titleMediumEmphasized` (:198)、`maxLines = 1` (:201)、`overflow = TextOverflow.Ellipsis` (:202)、`modifier = Modifier.padding(horizontal = 56.dp)` (:203)；startAction 左侧 padding 在非 contentPaddingEnabled 时为 16.dp (:186-:188)，endAction 右侧同理 (:212-:214)。

### 5.2.2 参数与行为对应表

| 参数 | 默认值 | 控制什么 | 源码行号 |
| --- | --- | --- | --- |
| show | 无默认（必填） | 默认分支是否渲染 ModalBottomSheet | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:49、:128 |
| onDismissRequest | 无默认（必填） | 关闭回调 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:50、:146、:259 |
| modifier | Modifier | 挂到内容 Column 末尾 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:51、:169 |
| title | null | 标题行是否出现及标题文本 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:52、:172、:195-:204 |
| startAction | null | 标题行左侧动作 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:53、:181-:193 |
| endAction | null | 标题行右侧动作 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:54、:207-:219 |
| animateContentSize | true | 内容变化时做尺寸动画 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:55、:119、:167 |
| contentWindowInsets | { BottomSheetDefaults.modalWindowInsets } | 传给 ModalBottomSheet 的 insets | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:56、:151 |
| contentPaddingEnabled | true | 控制 16.dp 内边距与 Miuix insideMargin | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:57、:99、:112-:117、:159-:164 |
| sheetGesturesEnabled | true | 手势开关 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:58、:152 |
| content | 无默认（必填） | 面板内容 builder | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:59、:223 |
| data（重载） | 无默认（必填） | 非空即显示，空则缓存最后数据 | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:239、:250-:258 |

### 5.2.3 容器色 / 内容色 / 抓手色来源

| 用途 | 取值 | 源码行号 |
| --- | --- | --- |
| 容器色 | `LegadoTheme.colorScheme.surfaceContainer` | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:62（赋给 sheetContainerColor）、:100、:148 |
| 内容色 | `LegadoTheme.colorScheme.onSurface` | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:63（赋给 sheetContentColor）、:74/:88、:106、:149、:199 |
| 抓手色 | `LegadoTheme.colorScheme.onSurfaceVariant` | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:64（赋给 sheetDragHandleColor）、:101、:150 |

`val colorScheme = LocalLegadoThemeColors.current.colorScheme` 位于 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:61。

### 5.2.4 `rememberBottomSheetState` 配置原文

```kotlin
129	            val sheetState = rememberBottomSheetState(
130	                initialValue = Hidden,
131	                enabledValues = setOf(Hidden, Expanded)
132	            )
```

`initialValue = Hidden`（:130）、`enabledValues = setOf(Hidden, Expanded)`（:131）。其中 `Hidden` 与 `Expanded` 从 `SheetValue` 导入，见 :19-:20。

### 5.2.5 遮罩（scrim）

- `grep -rn 'scrim' --include=*.kt ui/widget/components/modalBottomSheet/ ui/book/read/` 命中 6 行，原文：

```
ui/book/read/sheet/BgmSceneSheet.kt:113|val scrimAlpha = rememberSheetScrimAlpha(opened)
ui/book/read/sheet/BgmSceneSheet.kt:119|.background(LegadoTheme.colorScheme.scrim.copy(alpha = 0.42f * scrimAlpha))
ui/book/read/sheet/CastSheetCard.kt:217|fun rememberSheetScrimAlpha(visible: Boolean): Float {
ui/book/read/sheet/CastSheetCard.kt:226|label = "castSheetScrim",
ui/book/read/sheet/ReadAloudCastSheet.kt:126|val scrimAlpha = rememberSheetScrimAlpha(opened)
ui/book/read/sheet/ReadAloudCastSheet.kt:132|.background(LegadoTheme.colorScheme.scrim.copy(alpha = 0.42f * scrimAlpha))
```

- 两处 `0.42f * scrimAlpha` 位于 BgmSceneSheet.kt:119 与 ReadAloudCastSheet.kt:132，二者是宿主自己贴在整屏 Box 上的背景层（源码 `.background(...)`），不在 AppModalBottomSheet.kt 内；AppModalBottomSheet.kt 内没有 `scrim` 字样，M3 `ModalBottomSheet` 的遮罩由容器自身提供。

### 5.2.6 `rememberSheetScrimAlpha` 全文（ui/book/read/sheet/CastSheetCard.kt:215-:228）

```
215	/** 整屏遮罩的淡入淡出，与卡片同一条窗口动画口径；宿主贴在遮罩 Box 的 graphicsLayer 上。 */
216	@Composable
217	fun rememberSheetScrimAlpha(visible: Boolean): Float {
218	    var armed by remember { mutableStateOf(false) }
219	    LaunchedEffect(Unit) { armed = true }
220	    return animateFloatAsState(
221	        targetValue = if (armed && visible) 1f else 0f,
222	        animationSpec = tween(
223	            durationMillis = if (visible) ENTER_ALPHA_MS else EXIT_MS,
224	            delayMillis = if (visible) ENTER_DELAY_MS else 0,
225	        ),
226	        label = "castSheetScrim",
227	    ).value
228	}
```

`visible` 参数在 :217，目标值 `if (armed && visible) 1f else 0f` 位于 :221，`armed` 由 `LaunchedEffect(Unit) { armed = true }` 在 :219 置位；进入/退出时长取 `ENTER_ALPHA_MS` / `EXIT_MS` (:223)、延迟取 `ENTER_DELAY_MS` (:224)，动画标签 `castSheetScrim` (:226)。调用处把 `opened` 传入（BgmSceneSheet.kt:113、ReadAloudCastSheet.kt:126）。

### 5.2.7 `ui/widget/components/modalBottomSheet/` 目录文件清单

| 文件名 | 行数 | 作用 |
| --- | --- | --- |
| AppModalBottomSheet.kt | 274 | 面板容器两个重载，含 Miuix / M3 双分支 |
| OptionSheet.kt | 87 | 两列 FlowRow 选项面板，内部调用 AppModalBottomSheet（:31-:35），并定义 OptionCard（:55-:87） |

`OptionSheet.kt` 全文（87 行）：

```
1	package io.legado.app.ui.widget.components.modalBottomSheet
2	
3	import androidx.compose.foundation.layout.Arrangement
4	import androidx.compose.foundation.layout.Column
5	import androidx.compose.foundation.layout.FlowRow
6	import androidx.compose.foundation.layout.RowScope
7	import androidx.compose.foundation.layout.Spacer
8	import androidx.compose.foundation.layout.fillMaxSize
9	import androidx.compose.foundation.layout.fillMaxWidth
10	import androidx.compose.foundation.layout.height
11	import androidx.compose.foundation.layout.size
12	import androidx.compose.material3.ExperimentalMaterial3Api
13	import androidx.compose.runtime.Composable
14	import androidx.compose.ui.Alignment
15	import androidx.compose.ui.Modifier
16	import androidx.compose.ui.graphics.vector.ImageVector
17	import androidx.compose.ui.unit.dp
18	import io.legado.app.ui.theme.LegadoTheme
19	import io.legado.app.ui.widget.components.card.NormalCard
20	import io.legado.app.ui.widget.components.icon.AppIcon
21	import io.legado.app.ui.widget.components.text.AppText
22	
23	@OptIn(ExperimentalMaterial3Api::class)
24	@Composable
25	fun OptionSheet(
26	    show: Boolean,
27	    onDismissRequest: () -> Unit,
28	    title: String,
29	    content: @Composable RowScope.() -> Unit
30	) {
31	    AppModalBottomSheet(
32	        show = show,
33	        title = title,
34	        onDismissRequest = onDismissRequest
35	    ) {
36	        Column(
37	            modifier = Modifier
38	                .fillMaxWidth(),
39	            horizontalAlignment = Alignment.CenterHorizontally
40	        ) {
41	            FlowRow(
42	                modifier = Modifier.fillMaxWidth(),
43	                horizontalArrangement = Arrangement.spacedBy(12.dp),
44	                verticalArrangement = Arrangement.spacedBy(12.dp),
45	                maxItemsInEachRow = 2
46	            ) {
47	                content()
48	            }
49	            Spacer(modifier = Modifier.height(24.dp))
50	        }
51	    }
52	}
53	
54	@Composable
55	fun RowScope.OptionCard(
56	    icon: ImageVector,
57	    text: String,
58	    onClick: () -> Unit
59	) {
60	    NormalCard(
61	        onClick = onClick,
62	        modifier = Modifier
63	            .weight(1f)
64	            .height(100.dp),
65	        cornerRadius = 12.dp,
66	        containerColor = LegadoTheme.colorScheme.onSheetContent
67	    ) {
68	        Column(
69	            modifier = Modifier.fillMaxSize(),
70	            horizontalAlignment = Alignment.CenterHorizontally,
71	            verticalArrangement = Arrangement.Center
72	        ) {
73	            AppIcon(
74	                imageVector = icon,
75	                contentDescription = null,
76	                modifier = Modifier.size(32.dp),
77	                tint = LegadoTheme.colorScheme.primary
78	            )
79	            Spacer(modifier = Modifier.height(8.dp))
80	            AppText(
81	                text = text,
82	                style = LegadoTheme.typography.labelMedium,
83	                maxLines = 1
84	            )
85	        }
86	    }
87	}
```

### 5.2.8 面板内部公共子组件目录

| 目录 | 文件名 | 行数 |
| --- | --- | --- |
| ui/widget/components/settingItem/ | ClickableSettingItem.kt | 56 |
| ui/widget/components/settingItem/ | CompactSettingItems.kt | 312 |
| ui/widget/components/settingItem/ | InputSettingItem.kt | 133 |
| ui/widget/components/settingItem/ | ListSettingItem.kt | 87 |
| ui/widget/components/settingItem/ | SettingItem.kt | 195 |
| ui/widget/components/settingItem/ | SliderSettingItem.kt | 269 |
| ui/widget/components/settingItem/ | SwitchSettingItem.kt | 63 |
| ui/widget/components/settingItem/ | TinySettingItems.kt | 828 |

`ui/widget/components/modalBottomSheet/` 见 5.2.7；`ui/widget/components/settingItem/` 共 8 个文件，文件名与行数见上表。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
cat ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt
cat ui/widget/components/modalBottomSheet/OptionSheet.kt
grep -rn 'scrim' --include=*.kt ui/widget/components/modalBottomSheet/ ui/book/read/
ls -l ui/widget/components/modalBottomSheet/ ui/widget/components/settingItem/
wc -l ui/widget/components/modalBottomSheet/*.kt ui/widget/components/settingItem/*.kt
```

完整输出已贴入 5.2.1-5.2.8。


## 第 6 项：本地阅读域的五类手写弹层

### 6.2.1 阅读域手写弹层清单（`alignContent: Alignment.Bottom`）

`grep -rn 'alignContent: Alignment.Bottom' --include=*.ets entry/src/main/ets/` 全仓 23 处（其中 `Alignment.BottomStart/BottomEnd` 4 处另计），纯 `Alignment.Bottom` 19 处；十个阅读域文件内 12 处（其中 ReaderSearchPage.ets:511 为 `Alignment.BottomEnd`）。原文：

```
components/BookCard.ets:14|Stack({ alignContent: Alignment.BottomStart }) {
components/BookCover.ets:321|Stack({ alignContent: Alignment.BottomStart }) {
pages/BookInfoPage.ets:769|Stack({ alignContent: Alignment.BottomEnd }) {
pages/BookshelfPage.ets:2706|Stack({ alignContent: Alignment.Bottom }) {
pages/CatalogPage.ets:1076|Stack({ alignContent: Alignment.Bottom }) {
pages/HomePage.ets:246|Stack({ alignContent: Alignment.Bottom }) {
pages/HomePage.ets:313|Stack({ alignContent: Alignment.Bottom }) {
pages/ReadAloudConfigPanel.ets:113|Stack({ alignContent: Alignment.Bottom }) {
pages/ReadAloudEnginePage.ets:285|Stack({ alignContent: Alignment.BottomEnd }) {
pages/ReadAloudPlayerPage.ets:503|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderAloudSettingsPage.ets:68|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderHighlightRuleSheet.ets:604|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderMarkingEditor.ets:428|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderPage.ets:4760|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderPage.ets:8528|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderPage.ets:8584|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderSearchPage.ets:511|Stack({ alignContent: Alignment.BottomEnd }) {
pages/ReaderSettingsPage.ets:3476|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderSettingsPage.ets:3682|Stack({ alignContent: Alignment.Bottom }) {
pages/ReaderTextProcessingSheet.ets:166|Stack({ alignContent: Alignment.Bottom }) {
pages/ReadRecordOverviewPage.ets:110|Stack({ alignContent: Alignment.Bottom }) {
pages/SearchPage.ets:522|Stack({ alignContent: Alignment.Bottom }) {
pages/TxtTocRulePreviewPage.ets:240|Stack({ alignContent: Alignment.BottomEnd }) {
```

阅读域 12 处与参照值 12 处一致，行号差异：参照写 ReaderPage.ets:8526/:8582，实测为 :8528/:8584（+2 行）。参照写 ReaderSettingsPage.ets:3476/:3682，实测一致。参照写 ReadAloudConfigPanel.ets:113，实测一致。另参照未列 pages/ReaderBookmarkEditor.ets（该文件 :31 有遮罩但无 Align.Bottom 的 Stack）。

### 6.2.2 每一处弹层的完整结构（源码段各取 Stack 起 76 行）


#### pages/ReaderPage.ets:4760

```
4760	    Stack({ alignContent: Alignment.Bottom }) {
4761	      Column().width('100%').height('100%').backgroundColor('#99000000')
4762	        .onClick(() => this.moreActionConfigVisible = false)
4763	      Column() {
4764	        Row().width(32).height(4).backgroundColor('#C5C6CD').borderRadius(4).margin({ top: 10, bottom: 14 })
4765	        Row() {
4766	          Text('更多操作配置').fontSize(17).fontColor('#E5E6EB').layoutWeight(1)
4767	          Text('取消').fontSize(13).fontColor('#C7C9D1').margin({ right: 18 })
4768	            .onClick(() => this.moreActionConfigVisible = false)
4769	          Text('保存').fontSize(13).fontColor('#C6D3FF')
4770	            .onClick(() => {
4771	              this.onMoreActionsChange(this.draftMoreActions.map(
4772	                (item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({ id: item.id, enabled: item.enabled })
4773	              ));
4774	              this.moreActionConfigVisible = false;
4775	            })
4776	        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
4777	        // 上游 MoreActionsConfigContent 用 ReorderableConfigList：右侧开关 + 左侧拖拽把手，
4778	        // 没有上下箭头。ArkUI 里改为 List + 长按拖拽排序。
4779	        // 注意 onMove 挂在 ForEach 上（不是 List 上），List 只负责提供容器。
4780	        // 也不能用 Scroll 再包 List：两层滚动容器会让 List 拿不到自己的滚动手势，onMove 一起失效。
4781	        // 不调 `editMode(true)`：该 API 自 API 9 起已废弃且无替代物，长按拖拽由 onMove 自身驱动；
4782	        // 批 4 上机实测（`uinput -M -g` 4 秒慢拖）在去掉它之后仍能换序。
4783	        List() {
4784	          ForEach(this.draftMoreActions, (config: ReaderMoreActionConfig) => {
4785	            ListItem() {
4786	              this.moreActionConfigRow(config)
4787	            }.width('100%').margin({ bottom: 8 })
4788	          }, (config: ReaderMoreActionConfig) => config.id)
4789	            .onMove((from: number, to: number) => this.moveMoreActionTo(from, to))
4790	        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
4791	        .padding({ left: 14, right: 14, bottom: 12 })
4792	      }.width('100%').height('62%').backgroundColor('#D91A1B21')
4793	        .borderRadius({ topLeft: 24, topRight: 24 })
4794	    }.width('100%').height('100%')
4795	  }
4796	
4797	  private getWholeBookProgress(): number {
4798	    const chapterCount = this.getChapterCount();
4799	    const chapterIndex = this.getChapterIndex();
4800	    if (this.effectivePageAnim() !== 3) {
4801	      // 页层批次 4：分母与分子都取当前章（窗口表还含邻章页，不能拿 length 当章页数）。
4802	      const position = chapterPosition(this.localReaderPages, this.currentPageIndex);
4803	      const pageCount = position?.pageCount ?? this.localReaderPages.length;
4804	      const localPageIndex = position?.pageIndex ?? this.currentPageIndex;
4805	      if (pageCount === 0 && chapterIndex === 0) { return 0; }
4806	      const chapterProgress = pageCount > 0 ? (localPageIndex + 1) / pageCount : 1;
4807	      let progress = (chapterIndex + chapterProgress) / chapterCount * 100;
4808	      if (progress >= 100 && (chapterIndex + 1 !== chapterCount || localPageIndex + 1 !== pageCount)) {
4809	        progress = 99.9;
4810	      }
4811	      return Math.max(0, Math.min(100, progress));
4812	    }
4813	    // 页层批次 4：滚动模式的分母章节取「可见页所属章」，不是宿主章号。
4814	    // 跨章瞬间宿主的 `book.chapterIndex` 要等 `selectChapter` 落盘才更新，
4815	    // 而页表与 `readerProgress` 已经按新章算了；两边不同源就会在页脚上闪一次
4816	    // 「33.3% → 0.0% → 33.3%」（用户看到的整本进度回跳）。
4817	    const visibleChapter = this.currentChapterPosition()?.chapterIndex ?? chapterIndex;
4818	    return Math.max(0, Math.min(100,
4819	      (visibleChapter + this.readerProgress / 100) / chapterCount * 100));
4820	  }
4821	
4822	  private needsFullBookPageData(): boolean {
4823	    const values: number[] = [
4824	      this.infoSettings.tipHeaderLeft, this.infoSettings.tipHeaderMiddle, this.infoSettings.tipHeaderRight,
4825	      this.infoSettings.tipFooterLeft, this.infoSettings.tipFooterMiddle, this.infoSettings.tipFooterRight
4826	    ];
4827	    const templates: string[] = [
4828	      this.infoSettings.customTipHeaderLeft, this.infoSettings.customTipHeaderMiddle,
4829	      this.infoSettings.customTipHeaderRight, this.infoSettings.customTipFooterLeft,
4830	      this.infoSettings.customTipFooterMiddle, this.infoSettings.customTipFooterRight
4831	    ];
4832	    for (let index = 0; index < values.length; index++) {
4833	      const value = values[index] ?? 0;
4834	      const template = templates[index] ?? '';
4835	      if (value === 19 || value === 20 || (value === 18 &&
```


#### pages/ReaderPage.ets:8528

```
8528	        Stack({ alignContent: Alignment.Bottom }) {
8529	          Row() {
8530	            Row() {
8531	              AppGlyph({ name: 'profileHistory', glyphSize: 18, tint: '#DDE1F0' }).margin({ right: 8 })
8532	              Text('返回原阅读位置').fontSize(14).fontColor('#ECEEF4')
8533	            }.layoutWeight(1).onClick(() => this.onRestoreReadingAnchor())
8534	            Text('关闭').fontSize(13).fontColor('#BFC2CD').padding({ left: 12, right: 6 })
8535	              .onClick(() => this.onKeepReadingAnchor())
8536	          }
8537	          .width('88%')
8538	          .padding({ left: 16, right: 14, top: 12, bottom: 12 })
8539	          .backgroundColor('#D92B2D35')
8540	          .borderRadius(24)
8541	          .margin({ bottom: 96 })
8542	          .alignSelf(ItemAlign.Center)
8543	        }
8544	        .width('100%')
8545	        .height('100%')
8546	        .hitTestBehavior(HitTestMode.Transparent)
8547	      }
8548	      if (this.autoPageSettingsVisible) {
8549	        Column() {
8550	          Blank().layoutWeight(1)
8551	          Column() {
8552	            Row() {
8553	              Text('自动翻页').fontSize(17).fontWeight(FontWeight.Medium).fontColor('#ECECF0')
8554	              Blank()
8555	              Text('×').fontSize(23).fontColor('#C8C9D0').onClick(() => this.autoPageSettingsVisible = false)
8556	            }.width('100%').padding({ bottom: 18 })
8557	            Row() {
8558	              Text('翻页间隔').fontSize(14).fontColor(this.themeColorTextSecondary)
8559	              Blank()
8560	              Text(`${this.autoReadSpeedSeconds} 秒`).fontSize(14).fontColor(this.themeColorTextSecondary)
8561	            }.width('100%')
8562	            Slider({ value: this.autoReadSpeedSeconds, min: 1, max: 120, step: 1, style: SliderStyle.InSet })
8563	              .width('100%').selectedColor('#B9C6FF').trackColor('#565A6B').blockColor('#B9C6FF')
8564	              .onChange((value: number, mode: SliderChangeMode) => {
8565	                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
8566	                  this.setAutoPageSpeed(value);
8567	                }
8568	              })
8569	            Row() {
8570	              Text('目录').fontSize(13).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)
8571	                .onClick(() => { this.autoPageSettingsVisible = false; this.onOpenCatalog(); })
8572	              Text('停止').fontSize(13).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)
8573	                .onClick(() => { this.autoPageActive = false; this.autoPageSettingsVisible = false; this.stopAutoPageTimer(); })
8574	              Text('翻页设置').fontSize(13).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)
8575	                .onClick(() => { this.autoPageSettingsVisible = false; this.onOpenSettings(); })
8576	            }.width('100%').padding({ top: 18, bottom: 10 })
8577	          }.width('100%').padding({ left: 20, right: 20, top: 18, bottom: 22 })
8578	            .backgroundColor('#D931282A').borderRadius({ topLeft: 24, topRight: 24 })
8579	        }.width('100%').height('100%').backgroundColor('#66000000')
8580	          .onClick(() => this.autoPageSettingsVisible = false)
8581	      }
8582	
8583	      if (this.controlsVisible && this.overflowVisible) {
8584	        Stack({ alignContent: Alignment.Bottom }) {
8585	          Column().width('100%').height('100%').backgroundColor('#88000000')
8586	            .onClick(() => {
8587	              this.overflowVisible = false;
8588	              this.imageStyleMenuVisible = false;
8589	            })
8590	          Column() {
8591	            Row().width(32).height(4).backgroundColor('#C5C6CD').borderRadius(4)
8592	              .alignSelf(ItemAlign.Center).margin({ top: 10, bottom: 14 })
8593	            Row() {
8594	              BookCover({ book: this.book, mini: true }).margin({ right: 12 })
8595	              Column() {
8596	                Text(this.book.title).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
8597	                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
8598	                Text(this.displayChapterTitle).fontSize(11).fontColor('#B7B8C1').maxLines(1)
8599	                  .margin({ top: 4 })
8600	              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
8601	              Text(`${this.getChapterIndex() + 1} / ${this.getChapterCount()}`)
8602	                .fontSize(11).fontColor('#E5E6EB').padding({ left: 10, right: 10, top: 7, bottom: 7 })
8603	                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(16)
```


#### pages/ReaderPage.ets:8584

```
8584	        Stack({ alignContent: Alignment.Bottom }) {
8585	          Column().width('100%').height('100%').backgroundColor('#88000000')
8586	            .onClick(() => {
8587	              this.overflowVisible = false;
8588	              this.imageStyleMenuVisible = false;
8589	            })
8590	          Column() {
8591	            Row().width(32).height(4).backgroundColor('#C5C6CD').borderRadius(4)
8592	              .alignSelf(ItemAlign.Center).margin({ top: 10, bottom: 14 })
8593	            Row() {
8594	              BookCover({ book: this.book, mini: true }).margin({ right: 12 })
8595	              Column() {
8596	                Text(this.book.title).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
8597	                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
8598	                Text(this.displayChapterTitle).fontSize(11).fontColor('#B7B8C1').maxLines(1)
8599	                  .margin({ top: 4 })
8600	              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
8601	              Text(`${this.getChapterIndex() + 1} / ${this.getChapterCount()}`)
8602	                .fontSize(11).fontColor('#E5E6EB').padding({ left: 10, right: 10, top: 7, bottom: 7 })
8603	                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(16)
8604	            }.width('100%').padding({ left: 16, right: 16, bottom: 14 })
8605	            // 上游 ReaderMoreActionsSheet.kt:314-416：4 列正方形格子，每页 chunked(8) 分页。
8606	            Swiper() {
8607	              ForEach(this.getMoreActionPages(), (page: ReaderMoreAction[], pageIndex: number) => {
8608	                Grid() {
8609	                  ForEach(page, (action: ReaderMoreAction) => {
8610	                    GridItem() {
8611	                      Column() {
8612	                        if (this.showMenuIcon) {
8613	                          AppGlyph({ name: action.glyph,
8614	                            tint: action.id === 're_segment' && this.book.reSegment === true ? this.readerMenuAccentTint() : this.readerMenuForeground(),
8615	                            glyphSize: 22 }).margin({ bottom: 8 })
8616	                        }
8617	                        Text(action.id === 're_segment' && this.book.reSegment === true
8618	                          ? '重新分段（已启用）' : action.label)
8619	                          .fontSize(11).fontColor('#E1DADD').textAlign(TextAlign.Center)
8620	                          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
8621	                        if (!action.migrated) {
8622	                          Text('未迁移').fontSize(9).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
8623	                        }
8624	                        // 上游 ReaderMenuActionSquare.kt:72-84：格子底部 16dp 点击带 + 12dp 展开箭头，
8625	                        // 只有需要二次选择的条目才有（换源 / 刷新 / 自定义按钮）。
8626	                        if (this.moreActionHasSubmenu(action.id)) {
8627	                          Divider().color(this.readerMenuForegroundAlpha('26')).strokeWidth(1).width('100%')
8628	                          // 这条 16 高的点击带是独立点击区：点它只展开二级菜单，不触发格子本身的主操作。
8629	                          Row() {
8630	                            AppGlyph({ name: 'profileExpandMore', tint: this.readerMenuForeground(), glyphSize: 12 })
8631	                          }.width('100%').height(16).justifyContent(FlexAlign.Center)
8632	                            .onClick(() => {
8633	                              this.moreActionMenuId = this.moreActionMenuId === action.id ? '' : action.id;
8634	                            })
8635	                        }
8636	                      }.width('100%').aspectRatio(1).justifyContent(FlexAlign.Center)
8637	                        .backgroundColor(this.moreActionMenuId === action.id
8638	                          ? this.readerMenuSelectedFill()
8639	                          : this.themeColorSurfaceSecondary).borderRadius(16)
8640	                        .onClick(() => this.selectMoreAction(action))
8641	                    }
8642	                  }, (action: ReaderMoreAction) => action.id)
8643	                }.edgeEffect(EdgeEffect.None).columnsTemplate('1fr 1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
8644	              }, (page: ReaderMoreAction[], pageIndex: number) => `page-${pageIndex}`)
8645	            }.loop(false).indicator(false)
8646	              .onChange((index: number) => {
8647	                this.moreActionPage = index;
8648	                // 翻页时清掉三角展开态：展开的那一格已经不在视野里。
8649	                this.moreActionMenuId = '';
8650	              })
8651	              .width('100%').layoutWeight(1)
8652	            Row() {
8653	              ForEach(this.getMoreActionPages(), (page: ReaderMoreAction[], pageIndex: number) => {
8654	                Row().width(6).height(6).borderRadius(3).margin({ right: 5 })
8655	                  .backgroundColor(pageIndex === this.moreActionPage ? '#E5E6EB' : '#5A5C66')
8656	              }, (page: ReaderMoreAction[], pageIndex: number) => `dot-${pageIndex}`)
8657	            }.width('100%').justifyContent(FlexAlign.Center).padding({ bottom: 12 })
8658	          }
8659	          .width('100%').height('52%').backgroundColor(this.themeColorSurfaceSecondary)
```


#### pages/ReaderSettingsPage.ets:3476

```
3476	    Stack({ alignContent: Alignment.Bottom }) {
3477	      Column().width('100%').height('100%').backgroundColor('#99000000')
3478	        .onClick(() => this.bottomActionConfigVisible = false)
3479	      Column() {
3480	        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
3481	        Row() {
3482	          Text('底栏按钮配置').fontSize(17).fontColor(this.rsetTextPrimary).layoutWeight(1)
3483	          Text('取消').fontSize(13).fontColor(this.rsetTextSecondary).margin({ right: 18 })
3484	            .onClick(() => this.bottomActionConfigVisible = false)
3485	          Text('保存').fontSize(13).fontColor(this.rsetAccent)
3486	            .onClick(() => {
3487	              this.onBottomActionsChange(this.draftBottomActions.map(
3488	                (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
3489	              ));
3490	              this.bottomActionConfigVisible = false;
3491	            })
3492	        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
3493	        Scroll() {
3494	          Column() {
3495	            ForEach(this.draftBottomActions, (item: ReaderBottomActionConfig, index: number) => {
3496	              Row() {
3497	                this.BottomActionConfigIcon(item.id, item.enabled)
3498	                Column() {
3499	                  Text(this.getBottomActionLabel(item.id)).fontSize(14)
3500	                    .fontColor(item.enabled ? this.rsetTextPrimary : this.rsetTextDisabled)
3501	                  if (this.getBottomActionOption(item.id)?.scopeLabel) {
3502	                    Text(this.getBottomActionOption(item.id)?.scopeLabel ?? '')
3503	                      .fontSize(10).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
3504	                  }
3505	                  if (this.getBottomActionOption(item.id)?.migrated === false) {
3506	                    Text('未迁移').fontSize(10).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
3507	                  }
3508	                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
3509	                Stack({ alignContent: Alignment.Center }) {
3510	                  Image(item.enabled ? $r('app.media.app_visibility') : $r('app.media.reader_visibility_off'))
3511	                    .width(20).height(20).fillColor(item.enabled ? this.rsetTextSecondary : this.rsetTextDisabled)
3512	                }.width(36).height(36).borderRadius(18).backgroundColor(this.rsetInnerBg)
3513	                  .onClick(() => this.toggleBottomAction(item.id, !item.enabled))
3514	                // 上游 ReorderableConfigList.kt:239-249 只有拖拽把手，没有上下箭头；
3515	                // 拖动时整行抬升 4dp（:65-131 的 animateDpAsState），松手才落到草稿顺序里。
3516	                Stack({ alignContent: Alignment.Center }) {
3517	                  Image($r('app.media.reader_drag_handle')).width(20).height(20).fillColor(this.rsetTextTertiary)
3518	                }.width(36).height(36).margin({ left: 4 })
3519	                  .hitTestBehavior(HitTestMode.Block)
3520	                  .gesture(
3521	                    PanGesture({ direction: PanDirection.Vertical, distance: 1 })
3522	                      .onActionStart(() => {
3523	                        this.bottomDragIndex = index;
3524	                        this.bottomDragOffset = 0;
3525	                      })
3526	                      .onActionUpdate((event: GestureEvent) => {
3527	                        const offset: number = event.offsetY;
3528	                        // 每越过一行高度就换一次位置，并把已消费的位移扣掉，避免一次拖动跳多格。
3529	                        while (offset - this.bottomDragOffset > BOTTOM_ACTION_ROW_HEIGHT / 2) {
3530	                          if (!this.moveDraftBottomAction(this.bottomDragIndex, 1)) { break; }
3531	                          this.bottomDragIndex = this.bottomDragIndex + 1;
3532	                          this.bottomDragOffset = this.bottomDragOffset + BOTTOM_ACTION_ROW_HEIGHT;
3533	                        }
3534	                        while (offset - this.bottomDragOffset < -BOTTOM_ACTION_ROW_HEIGHT / 2) {
3535	                          if (!this.moveDraftBottomAction(this.bottomDragIndex, -1)) { break; }
3536	                          this.bottomDragIndex = this.bottomDragIndex - 1;
3537	                          this.bottomDragOffset = this.bottomDragOffset - BOTTOM_ACTION_ROW_HEIGHT;
3538	                        }
3539	                      })
3540	                      .onActionEnd(() => {
3541	                        this.bottomDragIndex = -1;
3542	                        this.bottomDragOffset = 0;
3543	                      })
3544	                  )
3545	              }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
3546	                .backgroundColor(this.rsetCardBg).borderRadius(12).margin({ bottom: 8 })
3547	                // 关闭态整行透明度 0.38（上游 ReorderableConfigList 关态口径）。
3548	                .opacity(item.enabled ? 1 : 0.38)
3549	                // 拖动中的行抬升 4dp。
3550	                .translate({ y: this.bottomDragIndex === index ? 0 : 0 })
3551	                .shadow(this.bottomDragIndex === index
```


#### pages/ReaderSettingsPage.ets:3682

```
3682	    Stack({ alignContent: Alignment.Bottom }) {
3683	      Column().width('100%').height('100%').backgroundColor('#99000000')
3684	        .onClick(() => this.closeButtonConfigSheet())
3685	      Column() {
3686	        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
3687	        Row() {
3688	          // 同一个 sheet 服务两个入口：顶栏操作按钮与浮动图标（上游 FloatingBarIconConfigSheet
3689	          // 同样复用 ButtonIconConfigSheet，只换标题与保存目标）。
3690	          Text(this.floatingIconConfigVisible ? '浮动图标' : '顶栏按钮配置')
3691	            .fontSize(17).fontColor(this.rsetTextPrimary).layoutWeight(1)
3692	          Text('取消').fontSize(13).fontColor(this.rsetTextSecondary).margin({ right: 18 })
3693	            .onClick(() => this.closeButtonConfigSheet())
3694	          Text('保存').fontSize(13).fontColor(this.rsetAccent)
3695	            .onClick(() => {
3696	              const saved = this.draftTopActions.map(
3697	                (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
3698	              );
3699	              if (this.floatingIconConfigVisible) {
3700	                this.onFloatingIconsChange(saved);
3701	              } else {
3702	                this.onTopActionsChange(saved);
3703	              }
3704	              this.closeButtonConfigSheet();
3705	            })
3706	        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
3707	        Scroll() {
3708	          Column() {
3709	          ForEach(this.draftTopActions, (item: ReaderBottomActionConfig, index: number) => {
3710	            Row() {
3711	              this.BottomActionConfigIcon(item.id, item.enabled)
3712	              Column() {
3713	                Text(this.getTopActionLabel(item.id)).fontSize(14)
3714	                  .fontColor(item.enabled ? this.rsetTextPrimary : this.rsetTextDisabled)
3715	                if (this.getBottomActionOption(item.id)?.scopeLabel) {
3716	                  Text(this.getBottomActionOption(item.id)?.scopeLabel ?? '')
3717	                    .fontSize(10).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
3718	                }
3719	                if (this.getBottomActionOption(item.id)?.migrated === false) {
3720	                  Text('未迁移').fontSize(10).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
3721	                }
3722	              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
3723	              // 自定义图标：启用态才出现，未设置显示「+」、已设置显示「×」（上游
3724	              // ReorderableConfigList.kt:203-228 的 SmallTonalButton / SmallPlainButton）。
3725	              if (item.enabled) {
3726	                Stack({ alignContent: Alignment.Center }) {
3727	                  Image(this.hasButtonCustomIcon(item.id)
3728	                    ? $r('app.media.profile_close') : $r('app.media.app_add'))
3729	                    .width(16).height(16).fillColor(this.rsetTextSecondary)
3730	                }.width(32).height(32).borderRadius(16).backgroundColor(this.rsetInnerBg).margin({ right: 6 })
3731	                  .onClick(() => { this.editButtonCustomIcon(item.id); })
3732	              }
3733	              Stack({ alignContent: Alignment.Center }) {
3734	                Image(item.enabled ? $r('app.media.app_visibility') : $r('app.media.reader_visibility_off'))
3735	                  .width(20).height(20).fillColor(item.enabled ? this.rsetTextSecondary : this.rsetTextDisabled)
3736	              }.width(36).height(36).borderRadius(18).backgroundColor(this.rsetInnerBg)
3737	                .onClick(() => this.toggleTopAction(item.id, !item.enabled))
3738	              // 上游 ReorderableConfigList.kt:239-249 只有拖拽把手，没有上下箭头；
3739	              // 拖动时整行抬升 4dp（:65-131），松手才落进草稿顺序。
3740	              Stack({ alignContent: Alignment.Center }) {
3741	                Image($r('app.media.reader_drag_handle')).width(20).height(20).fillColor(this.rsetTextTertiary)
3742	              }.width(36).height(36).margin({ left: 4 })
3743	                .hitTestBehavior(HitTestMode.Block)
3744	                // distance 用 1vp：把手很窄，默认阈值在细长把手上经常量不到位移，
3745	                // 拖动会整个被外层 Scroll 吃掉，表现为「怎么拖都不动」。
3746	                .gesture(
3747	                  PanGesture({ direction: PanDirection.Vertical, distance: 1 })
3748	                    .onActionStart(() => {
3749	                      this.topDragIndex = index;
3750	                      this.topDragOffset = 0;
3751	                    })
3752	                    .onActionUpdate((event: GestureEvent) => {
3753	                      const offset: number = event.offsetY;
3754	                      while (offset - this.topDragOffset > BOTTOM_ACTION_ROW_HEIGHT / 2) {
3755	                        if (!this.moveTopAction(this.topDragIndex, 1)) { break; }
3756	                        this.topDragIndex = this.topDragIndex + 1;
3757	                        this.topDragOffset = this.topDragOffset + BOTTOM_ACTION_ROW_HEIGHT;
```


#### pages/ReaderMarkingEditor.ets:428

```
428	    Stack({ alignContent: Alignment.Bottom }) {
429	      Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.onClose())
430	      Column() {
431	        Row() {
432	          Text(this.isNew ? '划线与笔记' : '编辑标记').fontSize(19).fontWeight(FontWeight.Medium)
433	            .fontColor('#E5E6EB').layoutWeight(1)
434	          Text('关闭').fontSize(13).fontColor(this.themeColorAccent).onClick(() => this.onClose())
435	        }.width('100%').margin({ bottom: 10 })
436	        Text(this.marking.bookName).fontSize(13).fontColor('#D9DAE0').maxLines(1).width('100%')
437	        Text(this.marking.chapterName).fontSize(12).fontColor(this.themeColorAccent).maxLines(1).width('100%')
438	          .margin({ top: 3, bottom: 8 })
439	        // 取色面板展开后内容会超出一屏，中间这部分必须能滚动，
440	        // 否则「笔记」与底部按钮会被挤出屏幕而无法保存。
441	        Scroll() {
442	          Column() {
443	            Scroll() {
444	              Text(this.marking.selectedText).fontSize(13).fontColor(this.themeColorTextSecondary).lineHeight(20)
445	                .width('100%')
446	            }.edgeEffect(EdgeEffect.None).height(76).width('100%').padding(9).backgroundColor(this.themeColorSurfacePrimary).borderRadius(10)
447	            // 样式来源：对齐上游 MarkingSheet.kt:175 的 TinyDropdownSettingItem。
448	            Row() {
449	              Text('样式来源').fontSize(13).fontColor(this.themeColorTextSecondary).layoutWeight(1)
450	              Text(this.useRule ? '复用已有规则' : '自定义样式')
451	                .fontSize(13).fontColor(this.themeColorAccent)
452	                .padding({ left: 8, right: 8, top: 5, bottom: 5 })
453	                .onClick(() => { this.styleSourceVisible = !this.styleSourceVisible; })
454	                .bindPopup(this.styleSourceVisible, {
455	                  builder: this.StyleSourceMenu,
456	                  placement: Placement.BottomRight,
457	                  popupColor: '#00000000',
458	                  enableArrow: false,
459	                  autoCancel: true,
460	                  width: MARKING_MENU_WIDTH,
461	                  onStateChange: (event: PopupStateChangeParam) => { this.styleSourceVisible = event.isVisible; }
462	                })
463	            }.width('100%').margin({ top: 10, bottom: 5 })
464	            if (this.useRule) {
465	              if (this.highlightRules.length === 0) {
466	                Text('还没有高亮规则，可切到「自定义样式」直接设置')
467	                  .fontSize(12).fontColor(this.themeColorTextTertiary).width('100%')
468	                  .padding({ top: 10, bottom: 10 })
469	              } else {
470	                Column() {
471	                  ForEach(this.highlightRules, (rule: ReaderHighlightRule) => {
472	                    Row() {
473	                      Text(this.selectedRuleId === rule.id ? '✓' : '')
474	                        .fontSize(13).fontColor(this.themeColorAccent).width(18)
475	                      Column() {
476	                        Text(this.ruleLabel(rule)).fontSize(13)
477	                          .fontColor(this.selectedRuleId === rule.id ? '#E7E9F5' : '#C5C7D0')
478	                          .maxLines(2).width('100%')
479	                        if (this.ruleHint(rule).length > 0) {
480	                          Text(this.ruleHint(rule)).fontSize(11).fontColor(this.themeColorTextTertiary)
481	                            .width('100%').margin({ top: 2 })
482	                        }
483	                      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
484	                    }.width('100%')
485	                      .padding({ left: 8, right: 8, top: 9, bottom: 9 })
486	                      .backgroundColor(this.selectedRuleId === rule.id ? this.themeColorSecondaryContainer : this.themeColorSurfaceHighest)
487	                      .borderRadius(10).margin({ bottom: 4 })
488	                      .onClick(() => this.pickRule(rule))
489	                  }, (rule: ReaderHighlightRule) => rule.id)
490	                }.width('100%')
491	              }
492	            }
493	            if (!this.useRule) {
494	            Text('样式').fontSize(13).fontColor(this.themeColorTextSecondary).margin({ top: 10, bottom: 5 })
495	              .alignSelf(ItemAlign.Start)
496	            Flex({ wrap: FlexWrap.Wrap }) {
497	              ForEach(READER_MARKING_EFFECTS, (item: ReaderMarkingEffect, index: number) => {
498	                Text(READER_MARKING_LABELS[index] ?? '划线')
499	                  .fontSize(11).fontColor(this.effect === item ? '#E7E9F5' : '#B9BBC5')
500	                  .padding({ left: 9, right: 9, top: 7, bottom: 7 }).margin({ right: 6, bottom: 5 })
501	                  .backgroundColor(this.effect === item ? this.themeColorSecondaryContainer : this.themeColorSurfaceTertiary).borderRadius(14)
502	                  .onClick(() => this.effect = item)
503	              }, (item: ReaderMarkingEffect) => item)
```


#### pages/ReaderSearchPage.ets:511

```
511	        Stack({ alignContent: Alignment.BottomEnd }) {
512	          List({ scroller: this.resultScroller }) {
513	            ForEach(this.matches, (match: ReaderSearchMatch, matchIndex: number) => {
514	              ListItem() {
515	                // 上游角标是 Box 内 Modifier.align(Alignment.TopEnd) 的绝对定位行
516	                // （SearchContentScreen.kt:491-517），不是排在正文后面，所以这里用 Stack 叠放。
517	                Stack({ alignContent: Alignment.TopEnd }) {
518	                  Column() {
519	                    Row() {
520	                      // 上游 SearchResultItem：章名 titleSmall(14sp Medium) primary 色。
521	                      Text(match.chapterTitle).fontSize(14).fontWeight(FontWeight.Medium)
522	                        .fontColor(this.themeColorAccent)
523	                        .layoutWeight(1).maxLines(1)
524	                    }
525	                    .width('100%')
526	                    .alignItems(VerticalAlign.Top)
527	                    // 上游章名与摘录之间有 HorizontalDivider(surface 色)。
528	                    Divider().color(this.themeColorSurfacePrimary).margin({ top: 8, bottom: 8 })
529	                    this.highlightedExcerpt(match)
530	                  }
531	                  .width('100%')
532	                  // 上游角标圆角 8、padding 4/2，百分比一位小数且 >0 才显示。
533	                  Row() {
534	                    if (match.isCurrentChapter) {
535	                      Text('当前章节').fontSize(10).fontColor(this.themeColorTextPrimary)
536	                        .padding({ left: 4, right: 4, top: 2, bottom: 2 })
537	                        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(8)
538	                    }
539	                    if (match.progressPercent > 0) {
540	                      Text(match.progressPercent.toFixed(1) + '%')
541	                        .fontSize(10).fontColor(this.themeColorTextPrimary)
542	                        .padding({ left: 4, right: 4, top: 2, bottom: 2 })
543	                        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(8).margin({ left: 4 })
544	                    }
545	                  }
546	                }
547	                .width('100%')
548	                .padding(16)
549	                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
550	                .borderRadius(12)
551	                .onClick(() => this.onOpenResult(match.chapterIndex, match.position,
552	                  this.matches.map((item: ReaderSearchMatch): ReaderSearchNavItem => {
553	                    return {
554	                      chapterIndex: item.chapterIndex,
555	                      position: item.position,
556	                      chapterTitle: item.chapterTitle
557	                    } as ReaderSearchNavItem;
558	                  }), matchIndex))
559	              }
560	              .margin({ left: 16, right: 16, bottom: 8 })
561	            }, (match: ReaderSearchMatch) => match.key)
562	          }
563	          .layoutWeight(1)
564	          .scrollBar(BarState.Off)
565	
566	          // 上游 FAB 显示条件：(isSearching || results.isNotEmpty()) && query.isNotBlank()。
567	          if ((this.searching || this.matches.length > 0) && this.query.trim().length > 0) {
568	            Stack({ alignContent: Alignment.Center }) {
569	              if (this.searching) {
570	                AppGlyph({ name: 'profileClose', glyphSize: 22, tint: this.themeColorTextPrimary })
571	              } else {
572	                Image($r('app.media.app_locate')).width(22).height(22).fillColor(this.themeColorTextPrimary)
573	              }
574	            }
575	            .width(48)
576	            .height(48)
577	            .backgroundColor(this.themeColorSurfaceElevated)
578	            .borderRadius(26)
579	            .margin({ right: 20, bottom: 20 })
580	            .onClick(() => {
581	              if (this.searching) { this.stopSearch(); }
582	              else { this.locateCurrentChapter(); }
583	            })
584	          }
585	        }
586	        .layoutWeight(1)
```


#### pages/ReaderHighlightRuleSheet.ets:604

```
604	    Stack({ alignContent: Alignment.Bottom }) {
605	      Column().width('100%').height('100%').backgroundColor('#99000000')
606	        .onClick(() => this.onDismiss())
607	      Column() {
608	        Row() {
609	          Text(this.editorVisible ? (this.editId.length > 0 ? '编辑高亮规则' : '新建高亮规则') : '高亮规则')
610	            .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#E5E6EB').layoutWeight(1)
611	          Text('关闭').fontSize(13).fontColor('#C7C9D1').padding(8).onClick(() => this.onDismiss())
612	        }.width('100%').padding({ bottom: 12 })
613	        if (!this.editorVisible) {
614	          Text('仅匹配当前章节正文全局规则；不修改原文或划线笔记。')
615	            .fontSize(12).fontColor('#AEB0BA').width('100%').margin({ bottom: 6 })
616	          if (this.chapterLength > ReaderHighlightRuleEngine.maximumChapterCharacters) {
617	            Text('当前章节超过 150000 个 UTF-16 字符，出于防卡顿保护，本章暂不执行正则。')
618	              .fontSize(11).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
619	          }
620	          if (this.draftRules.length > ReaderHighlightRuleEngine.maximumRuleCount) {
621	            Text('规则数超过 64 条，本次阅读暂不执行正则。')
622	              .fontSize(11).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
623	          }
624	          if (this.draftRules.length === 0) {
625	            Column() {
626	              Text('还没有阅读高亮规则').fontSize(15).fontColor('#E5E6EB')
627	              Text('添加规则后，命中内容会在正文中即时套用样式。')
628	                .fontSize(12).fontColor('#AEB0BA').margin({ top: 6 })
629	            }.width('100%').padding({ top: 26, bottom: 26 }).alignItems(HorizontalAlign.Center)
630	          } else {
631	            Scroll() {
632	              Column() {
633	                ForEach(this.draftRules, (rule: ReaderHighlightRule, index: number) => {
634	                  this.buildRuleItem(rule, index)
635	                }, (rule: ReaderHighlightRule) => this.ruleItemKey(rule))
636	              }.width('100%')
637	            }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
638	          }
639	          Row() {
640	            Text('预设规则').fontSize(14).fontColor('#C7C9D1')
641	              .padding({ left: 16, right: 16, top: 11, bottom: 11 })
642	              .backgroundColor(this.themeColorSurfaceElevated).borderRadius(22)
643	              .onClick(() => this.openPresets())
644	            Blank().layoutWeight(1)
645	            Text('＋ 新建规则').fontSize(14).fontColor(this.themeColorOnPrimary)
646	              .padding({ left: 18, right: 18, top: 11, bottom: 11 })
647	              .backgroundColor('#B9C6FF').borderRadius(22).onClick(() => this.startCreate())
648	          }.width('100%').margin({ top: 12 })
649	        } else {
650	          Scroll() {
651	            Column() {
652	              // 分区 1：规则信息（上游 HighlightRuleEditSheet.kt:363-418）
653	              this.SectionTitle('规则信息')
654	              Text('规则名称').fontSize(12).fontColor('#BFC2CD').width('100%')
655	              TextInput({ text: this.editName, placeholder: '例如：对话高亮' })
656	                .onChange((value: string) => this.editName = value)
657	                .fontSize(14).margin({ top: 6, bottom: 12 })
658	              Text('HOS 正则表达式').fontSize(12).fontColor('#BFC2CD').width('100%')
659	              TextInput({ text: this.editPattern, placeholder: '输入正文匹配正则' })
660	                .onChange((value: string) => this.editPattern = value)
661	                .fontSize(14).margin({ top: 6, bottom: 6 })
662	              Text('使用 HOS RegExp 子集；最长 256 字符，拒绝常见高回溯结构；没有硬超时。')
663	                .fontSize(11).fontColor('#AEB0BA').width('100%').margin({ bottom: 12 })
664	              Row() {
665	                Text('作用范围').fontSize(13).fontColor('#C7C9D1').layoutWeight(1)
666	                Text(this.targetScopeLabel()).fontSize(13).fontColor('#B9C6FF')
667	                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
668	                  .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12).onClick(() => this.cycleTargetScope())
669	              }.width('100%').margin({ bottom: 10 })
670	              Row() {
671	                Text('启用').fontSize(13).fontColor('#C7C9D1').layoutWeight(1)
672	                UiSwitchControl({
673	                  checked: this.editEnabled,
674	                  interactive: false,
675	                  onChange: (isOn: boolean) => this.editEnabled = isOn
676	                })
677	              }.width('100%').margin({ bottom: 4 })
678	                .onClick(() => this.editEnabled = !this.editEnabled)
679	
```


#### pages/ReaderTextProcessingSheet.ets:166

```
166	    Stack({ alignContent: Alignment.Bottom }) {
167	      Column().width('100%').height('100%').backgroundColor('#88000000')
168	        .onClick(() => this.onClose())
169	      Column() {
170	        Row().width(34).height(4).backgroundColor('#C5C6CD').borderRadius(4)
171	          .alignSelf(ItemAlign.Center).margin({ top: 10, bottom: 14 })
172	        Row() {
173	          BookCover({ book: this.book, mini: true }).width(44).height(60).margin({ right: 12 })
174	          Column() {
175	            Text(this.book.title).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
176	              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
177	            Text(this.chapterTitle).fontSize(11).fontColor('#B7B8C1').maxLines(1).margin({ top: 4 })
178	          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
179	          Text(this.activeTab === 0 ? '替换净化' : '正文处理')
180	            .fontSize(11).fontColor(this.themeColorTextSecondary).padding({ left: 10, right: 10, top: 7, bottom: 7 })
181	            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(16)
182	        }.width('100%').padding({ left: 16, right: 16, bottom: 12 })
183	
184	        Row() {
185	          Text('替换净化').fontSize(14).fontColor(this.activeTab === 0 ? '#ECECF2' : '#A9ABB4')
186	            .textAlign(TextAlign.Center).layoutWeight(1)
187	            .backgroundColor(this.activeTab === 0 ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary).borderRadius(18)
188	            .padding({ top: 10, bottom: 10 }).onClick(() => this.activeTab = 0)
189	          Text('正文处理').fontSize(14).fontColor(this.activeTab === 1 ? '#ECECF2' : '#A9ABB4')
190	            .textAlign(TextAlign.Center).layoutWeight(1)
191	            .backgroundColor(this.activeTab === 1 ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary).borderRadius(18)
192	            .padding({ top: 10, bottom: 10 }).onClick(() => this.activeTab = 1)
193	          if (this.activeTab === 0) {
194	            Stack({ alignContent: Alignment.Center }) {
195	              AppGlyph({ name: 'profileFindReplace', glyphSize: 18, tint: this.themeColorTextSecondary })
196	            }.width(38).height(38).onClick(() => this.openFullReplaceRules())
197	          }
198	        }.width('100%').padding({ left: 16, right: 16, bottom: 10 })
199	
200	        if (this.activeTab === 0) {
201	          Row() {
202	            Column() {
203	              Text('本书启用替换净化').fontSize(13).fontColor(this.themeColorTextPrimary)
204	              Text(this.replaceEnabled ? '按已启用规则处理正文' : '本书暂不应用替换规则')
205	                .fontSize(11).fontColor('#999BA5').margin({ top: 3 })
206	            }.alignItems(HorizontalAlign.Start).layoutWeight(1)
207	            UiSwitchControl({
208	              checked: this.replaceEnabled,
209	              interactive: false,
210	              onChange: (enabled: boolean) => this.onReplaceEnabledChange(enabled)
211	            })
212	            if (!this.replaceUsesDefault) {
213	              Text('使用默认').fontSize(11).fontColor('#B9C8FF').margin({ left: 8 })
214	                .onClick(() => this.onReplaceResetToDefault())
215	            }
216	          }.width('calc(100% - 32vp)').padding({ left: 14, right: 14, top: 10, bottom: 10 })
217	            .margin({ left: 16, right: 16, bottom: 8 })
218	            .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
219	          Row() {
220	            Row() {
221	              AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
222	              TextInput({ text: this.replaceQuery, placeholder: '搜索规则…' })
223	                .fontSize(13).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
224	                .backgroundColor(Color.Transparent).layoutWeight(1)
225	                .onChange((value: string) => this.replaceQuery = value)
226	            }.layoutWeight(1).height(42).padding({ left: 12, right: 12 })
227	              .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
228	            Stack({ alignContent: Alignment.Center }) {
229	              AppGlyph({ name: 'profileFindReplace', glyphSize: 18, tint: '#A9ABB4' })
230	            }.width(38).height(42).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
231	              .onClick(() => this.onReplaceEnabledChange(!this.replaceEnabled))
232	            Text(this.replaceFilter).fontSize(12).fontColor(this.themeColorTextSecondary)
233	              .padding({ left: 12, right: 12, top: 12, bottom: 12 })
234	              .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(12)
235	              .onClick(() => { this.replaceFilterVisible = !this.replaceFilterVisible; })
236	              .bindPopup(this.replaceFilterVisible, {
237	                builder: this.replaceFilterMenu,
238	                placement: Placement.BottomRight,
239	                popupColor: '#00000000',
240	                enableArrow: false,
241	                autoCancel: true,
```


#### pages/ReadAloudPlayerPage.ets:503

```
503	      Stack({ alignContent: Alignment.Bottom }) {
504	        Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.onDismiss())
505	        Column() {
506	          Row() {
507	            Text(this.title).fontSize(16).fontWeight(FontWeight.Medium)
508	              .fontColor(this.dark ? '#FFFFFF' : this.textPrimaryDark())
509	            Blank()
510	            Text('关闭').fontSize(14).fontColor(this.accentColor()).onClick(() => this.onDismiss())
511	          }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 12 })
512	          this.content()
513	        }
514	        .width('100%').backgroundColor(this.dark ? '#1C1D22' : this.surface)
515	        .borderRadius({ topLeft: 20, topRight: 20 })
516	        .padding({ bottom: 20 + 0 })
517	      }
518	      .width('100%').height('100%')
519	    }
520	  }
521	
522	  private textPrimaryDark(): string {
523	    return '#1B1C22';
524	  }
525	
526	  private accentColor(): string {
527	    return '#CF3E40';
528	  }
529	}
530	
```


#### pages/ReadAloudConfigPanel.ets:113

```
113	    Stack({ alignContent: Alignment.Bottom }) {
114	      Column()
115	        .width('100%').height('100%')
116	        .backgroundColor('#66000000')
117	        .onClick(() => this.onBack())
118	
119	      Column() {
120	        Row()
121	          .width(32).height(4)
122	          .backgroundColor(this.themeColorTextTertiary)
123	          .borderRadius(4)
124	          .opacity(0.6)
125	          .margin({ top: 10, bottom: 12 })
126	
127	        Row() {
128	          Image($r('app.media.reader_back')).width(22).height(22)
129	            .fillColor(this.themeColorTextPrimary)
130	            .onClick(() => this.onBack())
131	          Text('朗读设置').fontSize(16).fontWeight(FontWeight.Medium)
132	            .fontColor(this.themeColorTextPrimary).margin({ left: 10 })
133	          Blank()
134	        }.width('100%').padding({ left: 16, right: 16, bottom: 14 })
135	
136	        Tabs({ barPosition: BarPosition.Start, index: this.selectedTab }) {
137	          // ---- 常规 ----
138	          TabContent() {
139	            Scroll() {
140	              Column() {
141	                ConfigGlassRow({ label: '默认朗读界面',
142	                  value: this.interfaceLabels[this.defaultInterfaceIndex] ?? '',
143	                  onNext: (): void => {
144	                    this.defaultInterfaceIndex = (this.defaultInterfaceIndex + 1) % this.interfaceValues.length;
145	                    this.commit();
146	                  } })
147	                ConfigGlassRow({ label: '听书界面背景',
148	                  value: this.bgLabels[this.bgModeIndex] ?? '',
149	                  onNext: (): void => {
150	                    this.bgModeIndex = (this.bgModeIndex + 1) % this.bgLabels.length;
151	                    this.commit();
152	                  } })
153	                ConfigGlassSwitch({ label: '显示朗读胶囊', checked: this.capsuleVisible,
154	                  onChange: (value: boolean): void => { this.capsuleVisible = value; this.commit(); } })
155	                // 上游胶囊样式/自动收起仅在胶囊开启时出现，跟着开关走。
156	                if (this.capsuleVisible) {
157	                  ConfigGlassSwitch({ label: '胶囊自动收起', checked: this.autoCollapse,
158	                    onChange: (value: boolean): void => { this.autoCollapse = value; this.commit(); } })
159	                  ConfigSectionTitle({ label: '胶囊外观' })
160	                  ConfigNote({ text: '上游有独立的胶囊样式页（圆角/背景/头像形状），本工程未实现。' })
161	                  ConfigGlassRow({ label: '复位朗读胶囊位置', value: '',
162	                    onNext: (): void => this.onResetCapsulePosition() })
163	                }
164	              }
165	            }.width('100%').height('100%')
166	          }.tabBar(this.tabCard('常规', 0))
167	
168	          // ---- 引擎与音色 ----
169	          TabContent() {
170	            Scroll() {
171	              Column() {
172	                ConfigSectionTitle({ label: '引擎' })
173	                ConfigGlassRow({ label: '朗读引擎与音色', value: '',
174	                  onNext: (): void => this.onOpenEngine() })
175	                ConfigNote({ text: '系统 TTS 设置：鸿蒙无对应的系统朗读设置页，未实现。' })
176	
177	                ConfigSectionTitle({ label: '合成与缓存' })
178	                AloudSliderSetting({ label: '预合成并发数',
179	                  valueText: `${this.preSynthesisConcurrency}`,
180	                  value: this.preSynthesisConcurrency, min: 1, max: 8, step: 1,
181	                  onChange: (value: number): void => { this.preSynthesisConcurrency = Math.round(value); },
182	                  onCommit: (): void => this.commit() })
183	                AloudSliderSetting({ label: '段落间隔', valueText: `${this.paragraphInterval} 毫秒`,
184	                  value: this.paragraphInterval, min: 0, max: 2000, step: 50,
185	                  onChange: (value: number): void => { this.paragraphInterval = Math.round(value); },
186	                  onCommit: (): void => this.commit() })
187	                AloudSliderSetting({ label: '缓存清理时间', valueText: this.cacheCleanTime === 0
188	                  ? '不清理' : `${this.cacheCleanTime} 分钟`,
```


#### pages/ReaderAloudSettingsPage.ets:68

```
68	    Stack({ alignContent: Alignment.Bottom }) {
69	      Column()
70	        .width('100%').height('100%')
71	        .backgroundColor('#66000000')
72	        .onClick(() => this.onBack())
73	
74	      Column() {
75	        Row()
76	          .width(32).height(4)
77	          .backgroundColor(this.themeColorTextTertiary)
78	          .borderRadius(4)
79	          .opacity(0.6)
80	          .margin({ top: 10, bottom: 12 })
81	
82	        Row() {
83	          Image($r('app.media.reader_back'))
84	            .width(22).height(22)
85	            .fillColor(this.themeColorTextPrimary)
86	            .onClick(() => this.onBack())
87	          Text('朗读设置')
88	            .fontSize(16).fontWeight(FontWeight.Medium)
89	            .fontColor(this.themeColorTextPrimary)
90	            .margin({ left: 10 })
91	          Blank()
92	        }
93	        .width('100%')
94	        .padding({ left: 16, right: 16, bottom: 12 })
95	
96	        Scroll() {
97	          Column() {
98	            // 上游顺序：上一句 / 暂停 / 停止 / 下一句（ReadAloudScreen.kt:77-104）。
99	            Row() {
100	              AloudTonalIcon({ icon: 'previous', onAction: () => this.onPrevious() })
101	              AloudTonalIcon({ icon: this.aloudState === 1 ? 'pause' : 'play',
102	                onAction: () => this.onPauseToggle() })
103	              AloudTonalIcon({ icon: 'stop', onAction: () => this.onStop() })
104	              Row() {
105	                Image($r('app.media.reader_next')).width(18).height(18)
106	                  .fillColor(this.themeColorTextPrimary)
107	                Text('下一句').fontSize(13).fontColor(this.themeColorTextPrimary).margin({ left: 6 })
108	              }
109	              .layoutWeight(1).height(48)
110	              .justifyContent(FlexAlign.Center)
111	              .backgroundColor(glassColor(this.themeColorSurfaceElevated, 0.7))
112	              .backdropBlur(12).borderRadius(24)
113	              .onClick(() => this.onNext())
114	            }
115	            .width('100%').padding(8)
116	            .backgroundColor(glassColor(this.themeColorSurfaceSecondary, 0.45))
117	            .backdropBlur(16).borderRadius(20)
118	            .margin({ left: 12, right: 12, bottom: 8 })
119	
120	            Text(this.unitTotal > 0 ? `第 ${this.unitIndex + 1} / ${this.unitTotal} 句` : '未开始朗读')
121	              .fontSize(12).fontColor(this.themeColorTextTertiary)
122	              .width('100%').textAlign(TextAlign.Center).margin({ bottom: 10 })
123	
124	            // TinyClickableSettingItem：定时（上游 set_timer）。ValueStepper 风格值在右、chevron 尾。
125	            ConfigGlassRow({ label: '定时', value: this.timerLabel,
126	              onNext: (): void => { this.showTimerPicker = !this.showTimerPicker; } })
127	
128	            if (this.showTimerPicker) {
129	              Column() {
130	                Row() {
131	                  Text('关闭').fontSize(14).fontColor(this.themeColorTextPrimary).layoutWeight(1)
132	                  if (this.timerLabel === '关闭') { Text('✓').fontSize(14).fontColor(this.themeColorAccent) }
133	                }.width('100%').padding(12)
134	                .onClick(() => {
135	                  this.timerLabel = '关闭';
136	                  this.onTimerChange('minute', 0, 0);
137	                  this.showTimerPicker = false;
138	                })
139	                Row() {
140	                  Text('按时长').fontSize(14).fontColor(this.themeColorTextPrimary)
141	                  Blank()
142	                  Text(`${this.timerMinutes} 分钟`).fontSize(12).fontColor(this.themeColorTextSecondary)
143	                }.width('100%').padding(12)
```

### 6.2.3 弹层总表

| 文件:行 | 用途 | 遮罩色 | 面板底色 | 高度 | 宽度 | 圆角 | 内边距 | 抓手色 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pages/ReaderPage.ets:4760 | 更多操作配置 | #99000000 (pages/ReaderPage.ets:4761) | themeColorSurfaceSecondary (pages/ReaderPage.ets:4754) | 未设置（内容自适应，见 :4754 面板块） | 86% (pages/ReaderPage.ets:4754) | 20 (pages/ReaderPage.ets:4754) | 18 (pages/ReaderPage.ets:4754) | #C5C6CD (pages/ReaderPage.ets:4764) |
| pages/ReaderPage.ets:8528 | 底栏操作配置 | #66000000 (pages/ReaderPage.ets:8579) | themeColorSurfaceSecondary (pages/ReaderPage.ets:8603) | 52% (pages/ReaderPage.ets:8659) | 100% (pages/ReaderPage.ets:8639) | 16 (pages/ReaderPage.ets:8639) | 16/20 (pages/ReaderPage.ets:8604) | 未设置 |
| pages/ReaderPage.ets:8584 | 阅读器溢出菜单 | #88000000 (pages/ReaderPage.ets:8585) | themeColorSurfaceSecondary (pages/ReaderPage.ets:8686) | 未设置（内容自适应） | 86% (pages/ReaderPage.ets:8686) | 20 (pages/ReaderPage.ets:8686) | 16 (pages/ReaderPage.ets:8686) | #C5C6CD (pages/ReaderPage.ets:8591) |
| pages/ReaderSettingsPage.ets:3476 | 底栏按钮配置 | #99000000 (pages/ReaderSettingsPage.ets:3477) | themeColorSurfaceSecondary（经 settingsContent） | 62% (pages/ReaderSettingsPage.ets:3556) | 100% (pages/ReaderSettingsPage.ets:3556) | 未设置 | 18/12 (pages/ReaderSettingsPage.ets:3492) | this.rsetHandle (pages/ReaderSettingsPage.ets:3480) |
| pages/ReaderSettingsPage.ets:3682 | 顶栏按钮配置 | #99000000 (pages/ReaderSettingsPage.ets:3683) | themeColorSurfaceSecondary（经 settingsContent） | 62% (pages/ReaderSettingsPage.ets:3780) | 100% (pages/ReaderSettingsPage.ets:3780) | 未设置 | 18/12 (pages/ReaderSettingsPage.ets:3706) | this.rsetHandle (pages/ReaderSettingsPage.ets:3686) |
| pages/ReaderMarkingEditor.ets:428 | 标注编辑 | #99000000 (pages/ReaderMarkingEditor.ets:429) | themeColorSurfacePrimary (pages/ReaderMarkingEditor.ets:538) | layoutWeight(1) (pages/ReaderMarkingEditor.ets:541) | 100% (pages/ReaderMarkingEditor.ets:538) | 未设置 | 10 (pages/ReaderMarkingEditor.ets:538) | 未设置 |
| pages/ReaderSearchPage.ets:511 | 搜索 | 未设置（Stack 内无全屏遮罩 Column） | themeColorSurfaceSecondary (pages/ReaderSearchPage.ets:578) | 未设置（内容自适应） | 100% (pages/ReaderSearchPage.ets:578) | 26 (pages/ReaderSearchPage.ets:578) | 18 (pages/ReaderSearchPage.ets:578) | 未设置 |
| pages/ReaderHighlightRuleSheet.ets:604 | 高亮规则 | #99000000 (pages/ReaderHighlightRuleSheet.ets:605) | themeColorSurfaceElevated (pages/ReaderHighlightRuleSheet.ets:865) | 82% (pages/ReaderHighlightRuleSheet.ets:865) | 90% (pages/ReaderHighlightRuleSheet.ets:865) | 未设置 | 18 (pages/ReaderHighlightRuleSheet.ets:865) | 未设置 |
| pages/ReaderTextProcessingSheet.ets:166 | 文本处理 | #88000000 (pages/ReaderTextProcessingSheet.ets:167) | themeColorSurfaceSecondary (pages/ReaderTextProcessingSheet.ets:364) | 72% (pages/ReaderTextProcessingSheet.ets:364) | 100% (pages/ReaderTextProcessingSheet.ets:364) | 未设置 | 16 (pages/ReaderTextProcessingSheet.ets:364) | 未设置 |
| pages/ReadAloudPlayerPage.ets:503 | 朗读播控 | #99000000 (pages/ReadAloudPlayerPage.ets:504) | dark ? #1C1D22 : surface (pages/ReadAloudPlayerPage.ets:514) | 未设置（布局撑满） | 100% (pages/ReadAloudPlayerPage.ets:514) | 未设置 | 16 (pages/ReadAloudPlayerPage.ets:511) | 未设置 |
| pages/ReadAloudConfigPanel.ets:113 | 朗读配置 | #66000000 (pages/ReadAloudConfigPanel.ets:116) | 未设置（内容块无底色） | 70% (pages/ReadAloudConfigPanel.ets:219) | 100% (pages/ReadAloudConfigPanel.ets:219) | 未设置 | 16 (pages/ReadAloudConfigPanel.ets:134) | themeColorTextTertiary@0.6 (pages/ReadAloudConfigPanel.ets:121-:124) |
| pages/ReaderAloudSettingsPage.ets:68 | 朗读设置 | #66000000 (pages/ReaderAloudSettingsPage.ets:71) | 未设置（内容块无底色） | 80% (pages/ReaderAloudSettingsPage.ets:235) | 100% (pages/ReaderAloudSettingsPage.ets:235) | 未设置 | 12 (pages/ReaderAloudSettingsPage.ets:133) | themeColorTextTertiary@0.6 (pages/ReaderAloudSettingsPage.ets:76-:79) |

表中「未设置」表示该 Stack 段内没有对应的属性行；面板底色「经 settingsContent」表示底色由 @Builder `settingsContent` 内的卡片承担。

### 6.2.4 遮罩色全量统计

```
#99000000 11
#88000000 6
#D91A1B21 3
#66000000 3
#33FFFFFF 2
#52000000 2
#E6242127 1
#A0000000 1
#01000000 1
#D92B2D35 1
#D931282A 1
#F21A1B21 1
#B3000000 1
半透明色值个数: 13 合计: 34
```

本次复算：13 种 34 处，#99000000 11 处、#88000000 6 处、#D91A1B21 3 处、#66000000 3 处。参照值合计 35 处，本次 34 处，差 1 处，差在 #33FFFFFF（本次 2 处，参照未列）；其余数值一致。该脚本只抓 `backgroundColor('#'+8位)` 字面量；其余形态（变量如 `this.rsetInnerBg`、`.opacity()`、`Color.Transparent`）未计入，逐处见 6.2.2 源码段。

### 6.2.5 `.height('N%')` / `.width('N%')` 全量

```
pages/ReaderPage.ets:4325|.width('100%').textOverflow({ overflow: TextOverflow.Ellipsis })
pages/ReaderPage.ets:4329|.width('100%').margin({ top: 2 }).textOverflow({ overflow: TextOverflow.Ellipsis })
pages/ReaderPage.ets:4496|.width('100%')
pages/ReaderPage.ets:4675|}.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
pages/ReaderPage.ets:4738|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderPage.ets:4745|}.width('100%').padding({ bottom: 14 })
pages/ReaderPage.ets:4747|.fontSize(14).fontColor('#B7B8C1').width('100%')
pages/ReaderPage.ets:4753|}.width('100%').justifyContent(FlexAlign.End).margin({ top: 20 })
pages/ReaderPage.ets:4754|}.width('86%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
pages/ReaderPage.ets:4755|}.width('100%').height('100%')
pages/ReaderPage.ets:4761|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderPage.ets:4776|}.width('100%').padding({ left: 18, right: 18, bottom: 12 })
pages/ReaderPage.ets:4787|}.width('100%').margin({ bottom: 8 })
pages/ReaderPage.ets:4790|}.width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderPage.ets:4792|}.width('100%').height('62%').backgroundColor('#D91A1B21')
pages/ReaderPage.ets:4794|}.width('100%').height('100%')
pages/ReaderPage.ets:5378|.width('100%')
pages/ReaderPage.ets:5385|.width('100%')
pages/ReaderPage.ets:5557|.width('100%')
pages/ReaderPage.ets:5790|.width('100%')
pages/ReaderPage.ets:5794|Row().width('80%').height(1).backgroundColor(this.readerMenuForegroundAlpha('66'))
pages/ReaderPage.ets:5804|.width('100%')
pages/ReaderPage.ets:5814|Row().width('80%').height(1).backgroundColor(this.readerMenuForegroundAlpha('66'))
pages/ReaderPage.ets:5819|.width('100%')
pages/ReaderPage.ets:7751|.height('100%').backgroundColor(tint).borderRadius(1)
pages/ReaderPage.ets:7759|.height('100%').backgroundColor(tint).borderRadius(1)
pages/ReaderPage.ets:7765|.height('100%').backgroundColor(tint).borderRadius(1)
pages/ReaderPage.ets:7771|.height('100%').backgroundColor(tint).borderRadius(2)
pages/ReaderPage.ets:7787|}.width('100%').height(18)
pages/ReaderPage.ets:7789|Column().width('100%').height(1).backgroundColor(this.getReaderInfoDividerColor())
pages/ReaderPage.ets:7791|}.width('100%').padding({
pages/ReaderPage.ets:7821|}.layoutWeight(1).height('100%')
pages/ReaderPage.ets:7831|.width('100%')
pages/ReaderPage.ets:7832|.height('100%')
pages/ReaderPage.ets:7856|.width('100%')
pages/ReaderPage.ets:7892|.width('100%')
pages/ReaderPage.ets:7893|.height('100%')
pages/ReaderPage.ets:7961|.width('100%')
pages/ReaderPage.ets:7962|.height('100%')
pages/ReaderPage.ets:8129|.width('100%')
pages/ReaderPage.ets:8130|.height('100%')
pages/ReaderPage.ets:8168|}.width('100%').padding({ left: 16, right: 16, top: 12 + this.appTopInset, bottom: 4 })
pages/ReaderPage.ets:8173|.width('100%').padding({ left: 16, right: 16, top: 4, bottom: 4 })
pages/ReaderPage.ets:8194|}.width('100%')
pages/ReaderPage.ets:8197|.width('100%')
pages/ReaderPage.ets:8251|.width('100%').height(52)
pages/ReaderPage.ets:8310|}.width('100%').height(this.readerBottomActionOuterSize())
pages/ReaderPage.ets:8338|}.width('100%').justifyContent(FlexAlign.SpaceBetween)
pages/ReaderPage.ets:8340|}.width('100%').justifyContent(FlexAlign.Center)
pages/ReaderPage.ets:8343|.width('100%')
pages/ReaderPage.ets:8385|.width('100%')
pages/ReaderPage.ets:8386|.height('100%')
pages/ReaderPage.ets:8403|.width('100%').height('100%')
pages/ReaderPage.ets:8410|.width('100%')
pages/ReaderPage.ets:8411|.height('100%')
pages/ReaderPage.ets:8445|.width('100%')
pages/ReaderPage.ets:8446|.height('100%')
pages/ReaderPage.ets:8478|.width('100%').height(40).padding({ left: 12, right: 12 })
pages/ReaderPage.ets:8515|.width('100%').margin({ top: 8 })
pages/ReaderPage.ets:8517|.width('100%')
pages/ReaderPage.ets:8521|.width('100%').height('100%')
pages/ReaderPage.ets:8537|.width('88%')
pages/ReaderPage.ets:8544|.width('100%')
pages/ReaderPage.ets:8545|.height('100%')
pages/ReaderPage.ets:8556|}.width('100%').padding({ bottom: 18 })
pages/ReaderPage.ets:8561|}.width('100%')
pages/ReaderPage.ets:8563|.width('100%').selectedColor('#B9C6FF').trackColor('#565A6B').blockColor('#B9C6FF')
pages/ReaderPage.ets:8576|}.width('100%').padding({ top: 18, bottom: 10 })
pages/ReaderPage.ets:8577|}.width('100%').padding({ left: 20, right: 20, top: 18, bottom: 22 })
pages/ReaderPage.ets:8579|}.width('100%').height('100%').backgroundColor('#66000000')
pages/ReaderPage.ets:8585|Column().width('100%').height('100%').backgroundColor('#88000000')
pages/ReaderPage.ets:8604|}.width('100%').padding({ left: 16, right: 16, bottom: 14 })
pages/ReaderPage.ets:8627|Divider().color(this.readerMenuForegroundAlpha('26')).strokeWidth(1).width('100%')
pages/ReaderPage.ets:8631|}.width('100%').height(16).justifyContent(FlexAlign.Center)
pages/ReaderPage.ets:8636|}.width('100%').aspectRatio(1).justifyContent(FlexAlign.Center)
pages/ReaderPage.ets:8643|}.edgeEffect(EdgeEffect.None).columnsTemplate('1fr 1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
pages/ReaderPage.ets:8651|.width('100%').layoutWeight(1)
pages/ReaderPage.ets:8657|}.width('100%').justifyContent(FlexAlign.Center).padding({ bottom: 12 })
pages/ReaderPage.ets:8659|.width('100%').height('52%').backgroundColor(this.themeColorSurfaceSecondary)
pages/ReaderPage.ets:8662|.width('100%')
pages/ReaderPage.ets:8663|.height('100%')
pages/ReaderPage.ets:8668|Column().width('100%').height('100%').backgroundColor('#88000000')
pages/ReaderPage.ets:8675|}.width('100%').padding({ bottom: 12 })
pages/ReaderPage.ets:8682|}.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
pages/ReaderPage.ets:8686|}.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
pages/ReaderPage.ets:8687|}.width('100%').height('100%')
pages/ReaderPage.ets:8692|Column().width('100%').height('100%').backgroundColor('#88000000')
pages/ReaderPage.ets:8700|}.width('100%').padding({ bottom: 12 })
pages/ReaderPage.ets:8707|}.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
pages/ReaderPage.ets:8716|}.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
pages/ReaderPage.ets:8720|}.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
pages/ReaderPage.ets:8721|}.width('100%').height('100%')
pages/ReaderPage.ets:8726|Column().width('100%').height('100%').backgroundColor('#88000000')
pages/ReaderPage.ets:8734|}.width('100%').padding({ bottom: 12 })
pages/ReaderPage.ets:8745|}.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
pages/ReaderPage.ets:8751|}.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
pages/ReaderPage.ets:8760|}.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
pages/ReaderPage.ets:8768|}.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
pages/ReaderPage.ets:8777|}.width('100%')
pages/ReaderPage.ets:8778|}.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
pages/ReaderPage.ets:8779|}.width('100%').height('100%')
pages/ReaderPage.ets:8793|Column().width('100%').height('100%').backgroundColor('#52000000')
pages/ReaderPage.ets:8800|}.width('100%').padding({ bottom: 14 })
pages/ReaderPage.ets:8816|.width('100%').padding({ top: 4, bottom: 10 })
pages/ReaderPage.ets:8818|.width('100%').height(48).fontSize(15).fontColor(this.themeColorTextPrimary)
pages/ReaderPage.ets:8822|.width('100%').layoutWeight(1).margin({ top: 10 })
pages/ReaderPage.ets:8847|}.width('100%').padding({ top: 14 })
pages/ReaderPage.ets:8849|.width('92%').height('76%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(22)
pages/ReaderPage.ets:8851|}.width('100%').height('100%')
pages/ReaderPage.ets:8878|Column().width('100%').height('100%').backgroundColor('#52000000')
pages/ReaderPage.ets:8885|.width('100%').margin({ bottom: 16 })
pages/ReaderPage.ets:8894|}.width('100%')
pages/ReaderPage.ets:8904|}.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
pages/ReaderPage.ets:8910|}.width('100%')
pages/ReaderPage.ets:8911|}.edgeEffect(EdgeEffect.None).width('100%').height(220).margin({ top: 8 })
pages/ReaderPage.ets:8923|}.width('100%').margin({ top: 12 })
pages/ReaderPage.ets:8926|.width('86%').padding(18).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(20)
pages/ReaderPage.ets:8928|.width('100%').height('100%')
pages/ReaderPage.ets:8946|}.width('100%').height(48).padding({ left: 16, right: 16 })
pages/ReaderPage.ets:8950|.width('100%')
pages/ReaderPage.ets:8951|.height('100%')
pages/ReaderPage.ets:8955|.width('100%')
pages/ReaderPage.ets:8956|.height('100%')
pages/ReaderPage.ets:9003|.width('100%')
pages/ReaderPage.ets:9021|.width('100%')
pages/ReaderPage.ets:9025|.width('100%').height('100%')
pages/ReaderPage.ets:9040|.width('100%')
pages/ReaderPage.ets:9044|.width('100%')
pages/ReaderPage.ets:9045|.height('100%')
pages/ReaderPage.ets:9148|.width('100%')
pages/ReaderPage.ets:9149|.height('100%')
pages/ReaderPage.ets:9255|.width('100%')
pages/ReaderSettingsPage.ets:646|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:656|}.width('100%')
pages/ReaderSettingsPage.ets:666|}.width('100%').margin({ top: 8 })
pages/ReaderSettingsPage.ets:667|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:723|.width('100%').height(44).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:760|}.width('100%').padding({ bottom: 16 })
pages/ReaderSettingsPage.ets:761|}.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:794|}.width('100%').padding({ left: 16, right: 16, bottom: 16 })
pages/ReaderSettingsPage.ets:800|.textAlign(TextAlign.Center).width('100%')
pages/ReaderSettingsPage.ets:816|}.width('100%').padding({ left: 16, right: 16, bottom: 16 })
pages/ReaderSettingsPage.ets:829|.width('100%')
pages/ReaderSettingsPage.ets:848|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:943|}.width('100%').height(56).scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:961|}.width('100%').padding({ left: 14, right: 14, bottom: 14 })
pages/ReaderSettingsPage.ets:963|.width('100%')
pages/ReaderSettingsPage.ets:1026|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:1027|}.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:1076|}.width('100%').height(56).padding({ left: 12, right: 12 })
pages/ReaderSettingsPage.ets:1081|.width('100%').padding({ left: 12, right: 12 })
pages/ReaderSettingsPage.ets:1086|}.width('100%').backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:1099|}.width('100%').padding({ left: 14, right: 14, bottom: 8 })
pages/ReaderSettingsPage.ets:1111|.width('100%')
pages/ReaderSettingsPage.ets:1114|}.width('100%').layoutWeight(1)
pages/ReaderSettingsPage.ets:1149|}.width('100%').padding({ top: 4, bottom: 8 })
pages/ReaderSettingsPage.ets:1150|}.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:1693|}.width('100%').padding({ left: 14, right: 14, bottom: 8 })
pages/ReaderSettingsPage.ets:1696|Text('内容').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 6, bottom: 4 })
pages/ReaderSettingsPage.ets:1716|Text('分隔线').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 10, bottom: 4 })
pages/ReaderSettingsPage.ets:1728|.width('100%').padding({ left: 4, top: 10, bottom: 4 })
pages/ReaderSettingsPage.ets:1770|}.width('100%').padding({ left: 14, right: 14, bottom: 12 })
pages/ReaderSettingsPage.ets:1772|}.width('100%').layoutWeight(1)
pages/ReaderSettingsPage.ets:1780|Text('屏幕设置').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 6, bottom: 4 })
pages/ReaderSettingsPage.ets:1797|Text('翻页控制').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 10, bottom: 4 })
pages/ReaderSettingsPage.ets:1807|.width('100%').padding({ left: 18, right: 18, bottom: 8 })
pages/ReaderSettingsPage.ets:1829|Text('其他').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 10, bottom: 4 })
pages/ReaderSettingsPage.ets:1870|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').textAlign(TextAlign.Center).padding(12)
pages/ReaderSettingsPage.ets:1871|}.width('100%').padding({ left: 14, right: 14, bottom: 12 })
pages/ReaderSettingsPage.ets:1873|}.width('100%').layoutWeight(1)
pages/ReaderSettingsPage.ets:2074|.layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
pages/ReaderSettingsPage.ets:2078|Row().width('100%').height(12).visibility(
pages/ReaderSettingsPage.ets:2082|.width('100%').aspectRatio(44 / 56).backgroundColor(this.rsetCardBg)
pages/ReaderSettingsPage.ets:2099|.width('100%')
pages/ReaderSettingsPage.ets:2571|Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.detailSheetVisible = false)
pages/ReaderSettingsPage.ets:2577|}.width('100%').padding({ left: 18, right: 18, bottom: 12 })
pages/ReaderSettingsPage.ets:2579|Text(this.detailSheetDescription).fontSize(13).fontColor(this.rsetTextSecondary).width('100%').padding({ left: 18, right: 18, top: 10, bottom: 18 })
pages/ReaderSettingsPage.ets:2603|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2670|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding(10)
pages/ReaderSettingsPage.ets:2671|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2676|Text('样式名称').fontSize(12).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 6, bottom: 6 })
pages/ReaderSettingsPage.ets:2694|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding(10)
pages/ReaderSettingsPage.ets:2696|.width('100%').padding({ top: 11, bottom: 11 })
pages/ReaderSettingsPage.ets:2703|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2726|}.width('100%').padding({ top: 10, bottom: 10 })
pages/ReaderSettingsPage.ets:2740|.width('100%')
pages/ReaderSettingsPage.ets:2748|}.width('100%').margin({ top: 12 })
pages/ReaderSettingsPage.ets:2753|}.width('100%').margin({ top: 8 })
pages/ReaderSettingsPage.ets:2762|}.width('100%').alignItems(VerticalAlign.Center)
pages/ReaderSettingsPage.ets:2764|}.width('100%')
pages/ReaderSettingsPage.ets:2766|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2770|Text('当前字体').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 8, bottom: 6 })
pages/ReaderSettingsPage.ets:2771|Text(this.getCurrentFontDisplayName()).fontSize(14).fontColor(this.rsetTextPrimary).width('100%')
pages/ReaderSettingsPage.ets:2773|Text('系统字体').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 14, bottom: 6 })
pages/ReaderSettingsPage.ets:2783|}.width('100%')
pages/ReaderSettingsPage.ets:2787|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10)
pages/ReaderSettingsPage.ets:2792|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10)
pages/ReaderSettingsPage.ets:2796|.fontSize(11).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
pages/ReaderSettingsPage.ets:2798|Text('已导入字体').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 10, bottom: 6 })
pages/ReaderSettingsPage.ets:2810|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10).margin({ bottom: 6 })
pages/ReaderSettingsPage.ets:2814|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2815|}.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:2832|}.width('100%').padding({ left: 18, right: 18, bottom: 8 })
pages/ReaderSettingsPage.ets:2849|.layoutWeight(1).width('100%')
pages/ReaderSettingsPage.ets:2850|}.width('100%').layoutWeight(1)
pages/ReaderSettingsPage.ets:2859|Text('字重').fontSize(13).fontColor(this.rsetTextPrimary).width('100%').margin({ bottom: 8 })
pages/ReaderSettingsPage.ets:2867|}.width('100%')
pages/ReaderSettingsPage.ets:2868|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:2893|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2923|.width('100%').textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 })
pages/ReaderSettingsPage.ets:2928|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2945|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
pages/ReaderSettingsPage.ets:2946|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:2965|}.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 8, bottom: 5 })
pages/ReaderSettingsPage.ets:2980|}.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
pages/ReaderSettingsPage.ets:2989|}.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 5, bottom: 5 })
pages/ReaderSettingsPage.ets:3004|}.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
pages/ReaderSettingsPage.ets:3013|}.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 5, bottom: 5 })
pages/ReaderSettingsPage.ets:3022|}.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
pages/ReaderSettingsPage.ets:3035|}.width('100%').padding({ top: 10 })
pages/ReaderSettingsPage.ets:3036|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3042|.fontSize(12).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 4, bottom: 10 })
pages/ReaderSettingsPage.ets:3056|}.width('100%')
pages/ReaderSettingsPage.ets:3059|.fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 8, bottom: 6 })
pages/ReaderSettingsPage.ets:3066|}.width('100%').padding(10).backgroundColor(
pages/ReaderSettingsPage.ets:3076|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').textAlign(TextAlign.Center).padding(12)
pages/ReaderSettingsPage.ets:3077|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3082|Text('上一页按键').fontSize(12).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 6, bottom: 6 })
pages/ReaderSettingsPage.ets:3087|Text('下一页按键').fontSize(12).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 12, bottom: 6 })
pages/ReaderSettingsPage.ets:3093|.fontSize(11).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 10, bottom: 6 })
pages/ReaderSettingsPage.ets:3095|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding({ bottom: 14 })
pages/ReaderSettingsPage.ets:3108|}.width('100%')
pages/ReaderSettingsPage.ets:3109|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3140|}.width('100%').padding({ top: 10, bottom: 6 }).onClick(() => this.showEyeProtectionTimePicker(true))
pages/ReaderSettingsPage.ets:3146|}.width('100%').padding({ top: 6, bottom: 8 }).onClick(() => this.showEyeProtectionTimePicker(false))
pages/ReaderSettingsPage.ets:3150|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').textAlign(TextAlign.Center).padding(12)
pages/ReaderSettingsPage.ets:3151|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3155|Text('当前标记').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 4, bottom: 8 })
pages/ReaderSettingsPage.ets:3176|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:3188|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
pages/ReaderSettingsPage.ets:3189|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3198|}.width('100%').padding({ bottom: 8 })
pages/ReaderSettingsPage.ets:3211|Text('边距会立即保存并应用到阅读页。').fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
pages/ReaderSettingsPage.ets:3212|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3218|}.width('100%')
pages/ReaderSettingsPage.ets:3220|.width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
pages/ReaderSettingsPage.ets:3229|}.width('100%').margin({ top: 12 })
pages/ReaderSettingsPage.ets:3231|.width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
pages/ReaderSettingsPage.ets:3240|}.width('100%').margin({ top: 12 })
pages/ReaderSettingsPage.ets:3242|.width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
pages/ReaderSettingsPage.ets:3251|}.width('100%').margin({ top: 12 })
pages/ReaderSettingsPage.ets:3253|.width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
pages/ReaderSettingsPage.ets:3259|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3269|}.width('100%').padding(12).backgroundColor(
pages/ReaderSettingsPage.ets:3279|.fontSize(10).fontColor(this.themeColorTextTertiary).width('100%').padding({ top: 8, bottom: 8 })
pages/ReaderSettingsPage.ets:3314|.width('100%').textAlign(TextAlign.Center).padding(12)
pages/ReaderSettingsPage.ets:3315|}.width('100%').padding({ left: 18, right: 18, bottom: 16 })
pages/ReaderSettingsPage.ets:3316|}.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:3318|}.width('88%').height('86%').backgroundColor('#F21A1B21').borderRadius(22)
pages/ReaderSettingsPage.ets:3319|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3477|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderSettingsPage.ets:3492|}.width('100%').padding({ left: 18, right: 18, bottom: 12 })
pages/ReaderSettingsPage.ets:3545|}.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
pages/ReaderSettingsPage.ets:3554|}.width('100%').padding({ left: 14, right: 14, bottom: 12 })
pages/ReaderSettingsPage.ets:3555|}.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:3556|}.width('100%').height('62%').backgroundColor('#D91A1B21')
pages/ReaderSettingsPage.ets:3558|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3683|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderSettingsPage.ets:3706|}.width('100%').padding({ left: 18, right: 18, bottom: 12 })
pages/ReaderSettingsPage.ets:3770|}.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
pages/ReaderSettingsPage.ets:3778|}.width('100%').padding({ left: 14, right: 14, bottom: 12 })
pages/ReaderSettingsPage.ets:3779|}.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
pages/ReaderSettingsPage.ets:3780|}.width('100%').height('62%').backgroundColor('#D91A1B21')
pages/ReaderSettingsPage.ets:3782|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3788|Column().width('100%').height('100%').backgroundColor('#88000000').onClick(() => this.onBack())
pages/ReaderSettingsPage.ets:3818|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3823|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3842|}.width('100%').height('100%')
pages/ReaderSettingsPage.ets:3901|Text('底栏图标样式').fontSize(13).fontColor(this.rsetTextPrimary).width('100%').margin({ bottom: 10 })
pages/ReaderSettingsPage.ets:3910|}.width('100%')
pages/ReaderSettingsPage.ets:3911|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:3935|}.width('100%')
pages/ReaderSettingsPage.ets:3937|.width('100%').selectedColor(this.rsetAccent).trackColor(this.rsetTrack).blockColor(this.rsetAccent)
pages/ReaderSettingsPage.ets:3954|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:3973|Text(this.title).fontSize(13).fontColor(this.rsetTextPrimary).width('100%').margin({ bottom: 10 })
pages/ReaderSettingsPage.ets:3983|}.width('100%')
pages/ReaderSettingsPage.ets:3984|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4012|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4033|}.width('100%').margin({ bottom: 10 })
pages/ReaderSettingsPage.ets:4044|}.width('100%').justifyContent(FlexAlign.SpaceBetween)
pages/ReaderSettingsPage.ets:4045|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4056|Text(this.title).fontSize(12).fontColor(this.rsetAccent).width('100%')
pages/ReaderSettingsPage.ets:4081|}.width('100%').height(46).padding(8).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4116|}.width('100%').height(50).padding(10).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4150|}.width('100%').padding(10).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4178|}.width('100%').padding(10).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4201|}.width('100%').padding(10).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4226|}.width('100%')
pages/ReaderSettingsPage.ets:4228|.width('100%').selectedColor(this.rsetAccent).trackColor(this.rsetTrack).blockColor(this.rsetAccent)
pages/ReaderSettingsPage.ets:4234|}.width('100%').padding(10).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4271|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4292|}.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
pages/ReaderSettingsPage.ets:4316|}.width('100%').layoutWeight(1)
pages/ReaderSettingsPage.ets:4320|}.width('100%').height(12).justifyContent(FlexAlign.Center)
pages/ReaderSettingsPage.ets:4382|.width('100%')
pages/ReaderMarkingEditor.ets:369|}.width('100%').margin({ bottom: 6 })
pages/ReaderMarkingEditor.ets:380|}.width('100%')
pages/ReaderMarkingEditor.ets:382|}.width('100%')
pages/ReaderMarkingEditor.ets:399|}.width('100%').margin({ top: 8 })
pages/ReaderMarkingEditor.ets:401|.fontSize(11).fontColor(this.themeColorTextTertiary).width('100%').margin({ top: 6 })
pages/ReaderMarkingEditor.ets:403|.width('100%').padding(10).backgroundColor(this.themeColorSurfaceHighest).borderRadius(12)
pages/ReaderMarkingEditor.ets:429|Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.onClose())
pages/ReaderMarkingEditor.ets:435|}.width('100%').margin({ bottom: 10 })
pages/ReaderMarkingEditor.ets:436|Text(this.marking.bookName).fontSize(13).fontColor('#D9DAE0').maxLines(1).width('100%')
pages/ReaderMarkingEditor.ets:437|Text(this.marking.chapterName).fontSize(12).fontColor(this.themeColorAccent).maxLines(1).width('100%')
pages/ReaderMarkingEditor.ets:445|.width('100%')
pages/ReaderMarkingEditor.ets:446|}.edgeEffect(EdgeEffect.None).height(76).width('100%').padding(9).backgroundColor(this.themeColorSurfacePrimary).borderRadius(10)
pages/ReaderMarkingEditor.ets:463|}.width('100%').margin({ top: 10, bottom: 5 })
pages/ReaderMarkingEditor.ets:467|.fontSize(12).fontColor(this.themeColorTextTertiary).width('100%')
pages/ReaderMarkingEditor.ets:478|.maxLines(2).width('100%')
pages/ReaderMarkingEditor.ets:481|.width('100%').margin({ top: 2 })
pages/ReaderMarkingEditor.ets:484|}.width('100%')
pages/ReaderMarkingEditor.ets:490|}.width('100%')
pages/ReaderMarkingEditor.ets:504|}.width('100%')
pages/ReaderMarkingEditor.ets:530|}.width('100%')
pages/ReaderMarkingEditor.ets:538|.backgroundColor(this.themeColorSurfacePrimary).height(82).width('100%')
pages/ReaderMarkingEditor.ets:540|}.width('100%').alignItems(HorizontalAlign.Start)
pages/ReaderMarkingEditor.ets:541|}.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
pages/ReaderMarkingEditor.ets:555|}.width('100%').margin({ top: 10 })
pages/ReaderMarkingEditor.ets:560|}.width('100%').height('100%')
pages/ReaderSearchPage.ets:386|.width('100%')
pages/ReaderSearchPage.ets:428|.width('100%')
pages/ReaderSearchPage.ets:431|.width('100%')
pages/ReaderSearchPage.ets:439|}.width('100%').padding({ left: 16, right: 16, top: 13, bottom: 8 })
pages/ReaderSearchPage.ets:453|}.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
pages/ReaderSearchPage.ets:459|}.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
pages/ReaderSearchPage.ets:481|.width('100%')
pages/ReaderSearchPage.ets:505|}.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
pages/ReaderSearchPage.ets:509|}.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
pages/ReaderSearchPage.ets:525|.width('100%')
pages/ReaderSearchPage.ets:531|.width('100%')
pages/ReaderSearchPage.ets:547|.width('100%')
pages/ReaderSearchPage.ets:589|.width('100%')
pages/ReaderSearchPage.ets:590|.height('100%')
pages/ReaderHighlightRuleSheet.ets:221|Text(label).fontSize(12).fontColor('#9AA0B2').width('100%')
pages/ReaderHighlightRuleSheet.ets:235|}.width('100%').margin({ bottom: 8 })
pages/ReaderHighlightRuleSheet.ets:246|}.width('100%').margin({ bottom: 8 })
pages/ReaderHighlightRuleSheet.ets:259|}.width('100%').margin({ bottom: 8 })
pages/ReaderHighlightRuleSheet.ets:600|}.width('100%').padding(12).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14).margin({ bottom: 8 })
pages/ReaderHighlightRuleSheet.ets:605|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderHighlightRuleSheet.ets:612|}.width('100%').padding({ bottom: 12 })
pages/ReaderHighlightRuleSheet.ets:615|.fontSize(12).fontColor('#AEB0BA').width('100%').margin({ bottom: 6 })
pages/ReaderHighlightRuleSheet.ets:618|.fontSize(11).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
pages/ReaderHighlightRuleSheet.ets:622|.fontSize(11).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
pages/ReaderHighlightRuleSheet.ets:629|}.width('100%').padding({ top: 26, bottom: 26 }).alignItems(HorizontalAlign.Center)
pages/ReaderHighlightRuleSheet.ets:636|}.width('100%')
pages/ReaderHighlightRuleSheet.ets:648|}.width('100%').margin({ top: 12 })
pages/ReaderHighlightRuleSheet.ets:654|Text('规则名称').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:658|Text('HOS 正则表达式').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:663|.fontSize(11).fontColor('#AEB0BA').width('100%').margin({ bottom: 12 })
pages/ReaderHighlightRuleSheet.ets:669|}.width('100%').margin({ bottom: 10 })
pages/ReaderHighlightRuleSheet.ets:677|}.width('100%').margin({ bottom: 4 })
pages/ReaderHighlightRuleSheet.ets:682|Text('字色（可空）').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:686|Text('背景色（可空）').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:690|Text('边框色（可空，留白不描边）').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:707|}.width('100%').margin({ bottom: 10 })
pages/ReaderHighlightRuleSheet.ets:708|Text('SVG 路径（mode 5 自定义下划线，可空）').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:712|Text('线条颜色（可空）').fontSize(12).fontColor('#BFC2CD').width('100%')
pages/ReaderHighlightRuleSheet.ets:733|}.width('100%').height(72).alignItems(VerticalAlign.Center)
pages/ReaderHighlightRuleSheet.ets:766|}.width('100%').margin({ bottom: 6 })
pages/ReaderHighlightRuleSheet.ets:768|Text('清除自定义字体').fontSize(12).fontColor(this.themeColorError).width('100%')
pages/ReaderHighlightRuleSheet.ets:788|}.width('100%').margin({ bottom: 6 })
pages/ReaderHighlightRuleSheet.ets:790|Text('清除背景图').fontSize(12).fontColor(this.themeColorError).width('100%')
pages/ReaderHighlightRuleSheet.ets:821|}.width('100%').margin({ bottom: 8 })
pages/ReaderHighlightRuleSheet.ets:845|}.width('100%')
pages/ReaderHighlightRuleSheet.ets:859|}.width('100%').margin({ top: 8 })
pages/ReaderHighlightRuleSheet.ets:862|Text(this.errorMessage).fontSize(12).fontColor(this.themeColorError).width('100%').margin({ top: 8 })
pages/ReaderHighlightRuleSheet.ets:865|.width('100%').height('82%').padding(18).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
pages/ReaderHighlightRuleSheet.ets:877|}.width('100%').justifyContent(FlexAlign.End).margin({ top: 12 })
pages/ReaderHighlightRuleSheet.ets:878|}.width('82%').padding(18).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(18).zIndex(2)
pages/ReaderHighlightRuleSheet.ets:883|.width('100%')
pages/ReaderHighlightRuleSheet.ets:885|.fontSize(12).fontColor('#AEB0BA').width('100%').margin({ top: 6, bottom: 12 })
pages/ReaderHighlightRuleSheet.ets:902|}.width('100%').padding(12).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
pages/ReaderHighlightRuleSheet.ets:908|}.width('100%')
pages/ReaderHighlightRuleSheet.ets:923|}.width('100%').margin({ top: 10 })
pages/ReaderHighlightRuleSheet.ets:925|.width('90%').height('72%').padding(18).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
pages/ReaderHighlightRuleSheet.ets:929|.width('100%').height('100%').zIndex(1200)
pages/ReaderTextProcessingSheet.ets:167|Column().width('100%').height('100%').backgroundColor('#88000000')
pages/ReaderTextProcessingSheet.ets:182|}.width('100%').padding({ left: 16, right: 16, bottom: 12 })
pages/ReaderTextProcessingSheet.ets:198|}.width('100%').padding({ left: 16, right: 16, bottom: 10 })
pages/ReaderTextProcessingSheet.ets:245|}.width('100%').padding({ left: 16, right: 16, bottom: 10 })
pages/ReaderTextProcessingSheet.ets:308|}.width('100%').padding({ left: 2, right: 12, top: 10, bottom: 10 })
pages/ReaderTextProcessingSheet.ets:315|}.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 8 })
pages/ReaderTextProcessingSheet.ets:316|}.edgeEffect(EdgeEffect.None).layoutWeight(1).width('100%').scrollBar(BarState.Off)
pages/ReaderTextProcessingSheet.ets:351|}.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
pages/ReaderTextProcessingSheet.ets:356|}.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 8 })
pages/ReaderTextProcessingSheet.ets:357|}.edgeEffect(EdgeEffect.None).layoutWeight(1).width('100%').scrollBar(BarState.Off)
pages/ReaderTextProcessingSheet.ets:362|}.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })
pages/ReaderTextProcessingSheet.ets:364|.width('100%').height('72%').backgroundColor(this.themeColorSurfaceSecondary)
pages/ReaderTextProcessingSheet.ets:369|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderTextProcessingSheet.ets:374|Text('处理前').fontSize(12).fontColor('#A9ABB4').width('100%')
pages/ReaderTextProcessingSheet.ets:376|.width('100%').margin({ top: 4, bottom: 12 })
pages/ReaderTextProcessingSheet.ets:377|Text('处理后').fontSize(12).fontColor('#A9ABB4').width('100%')
pages/ReaderTextProcessingSheet.ets:379|.fontSize(14).fontColor(this.themeColorTextPrimary).width('100%').margin({ top: 4, bottom: 16 })
pages/ReaderTextProcessingSheet.ets:382|}.width('88%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(18).onClick(() => {})
pages/ReaderTextProcessingSheet.ets:383|}.width('100%').height('100%')
pages/ReaderTextProcessingSheet.ets:387|Column().width('100%').height('100%').backgroundColor('#99000000')
pages/ReaderTextProcessingSheet.ets:393|.width('100%').margin({ top: 10, bottom: 20 })
pages/ReaderTextProcessingSheet.ets:405|}.width('100%')
pages/ReaderTextProcessingSheet.ets:406|}.width('88%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(18).onClick(() => {})
pages/ReaderTextProcessingSheet.ets:407|}.width('100%').height('100%')
pages/ReaderTextProcessingSheet.ets:408|}    }.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:143|.width('100%').height('100%').objectFit(ImageFit.Cover)
pages/ReadAloudPlayerPage.ets:145|Column().width('100%').height('100%').backgroundColor('#B3000000')
pages/ReadAloudPlayerPage.ets:150|Image(this.coverUri).width('100%').height('100%').objectFit(ImageFit.Cover).blur(48)
pages/ReadAloudPlayerPage.ets:152|Column().width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:158|Column().width('100%').height('100%').backgroundColor(this.isDarkBg() ? '#33000000' : '#33FFFFFF')
pages/ReadAloudPlayerPage.ets:161|Column().width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:165|.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:185|.width('100%').padding({ left: 20, right: 20, top: 12, bottom: 12 })
pages/ReadAloudPlayerPage.ets:192|.fontSize(12).fontColor(this.fgTert()).width('100%')
pages/ReadAloudPlayerPage.ets:205|.width('100%').padding({ left: 24, right: 24, top: 14, bottom: 14 })
pages/ReadAloudPlayerPage.ets:209|}.width('100%').layoutWeight(1)
pages/ReadAloudPlayerPage.ets:210|}.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:219|.width('52%').aspectRatio(5 / 7).objectFit(ImageFit.Cover)
pages/ReadAloudPlayerPage.ets:226|.width('52%').aspectRatio(5 / 7).borderRadius(16)
pages/ReadAloudPlayerPage.ets:236|.width('100%').lineHeight(29).textAlign(TextAlign.Start)
pages/ReadAloudPlayerPage.ets:240|.width('100%').lineHeight(23).margin({ top: 10 }).textAlign(TextAlign.Start)
pages/ReadAloudPlayerPage.ets:243|.width('86%').layoutWeight(1).justifyContent(FlexAlign.Center)
pages/ReadAloudPlayerPage.ets:257|}.width('100%').justifyContent(FlexAlign.Center).padding({ bottom: 8 })
pages/ReadAloudPlayerPage.ets:258|}.width('100%').height('100%').padding({ left: 24, right: 24 })
pages/ReadAloudPlayerPage.ets:269|.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 12 })
pages/ReadAloudPlayerPage.ets:278|.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:293|.width('92%')
pages/ReadAloudPlayerPage.ets:303|}.width('92%').justifyContent(FlexAlign.SpaceBetween)
pages/ReadAloudPlayerPage.ets:312|}.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: 6 })
pages/ReadAloudPlayerPage.ets:321|}.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: 8, bottom: 6 })
pages/ReadAloudPlayerPage.ets:323|.width('100%')
pages/ReadAloudPlayerPage.ets:343|.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
pages/ReadAloudPlayerPage.ets:360|.width('90%').margin({ top: 16 })
pages/ReadAloudPlayerPage.ets:366|Button('保存').width('90%').backgroundColor(this.accent).onClick(() => {
pages/ReadAloudPlayerPage.ets:382|.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
pages/ReadAloudPlayerPage.ets:410|.width('100%').padding({ top: this.appTopInset })
pages/ReadAloudPlayerPage.ets:421|.width('100%').layoutWeight(1)
pages/ReadAloudPlayerPage.ets:425|.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:431|.width('100%').height('100%')
pages/ReadAloudPlayerPage.ets:504|Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.onDismiss())
pages/ReadAloudPlayerPage.ets:511|}.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 12 })
pages/ReadAloudPlayerPage.ets:514|.width('100%').backgroundColor(this.dark ? '#1C1D22' : this.surface)
pages/ReadAloudPlayerPage.ets:518|.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:115|.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:134|}.width('100%').padding({ left: 16, right: 16, bottom: 14 })
pages/ReadAloudConfigPanel.ets:165|}.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:198|}.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:210|}.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:219|.width('100%').height('70%')
pages/ReadAloudConfigPanel.ets:224|.width('100%').height('100%')
pages/ReadAloudConfigPanel.ets:237|.width('100%').textAlign(TextAlign.Center)
pages/ReadAloudConfigPanel.ets:250|.width('100%').padding({ left: 16, right: 16, top: 4, bottom: 8 })
pages/ReadAloudConfigPanel.ets:273|.width('100%').constraintSize({ minHeight: 56 })
pages/ReadAloudConfigPanel.ets:307|.width('100%').constraintSize({ minHeight: 56 })
pages/ReaderAloudSettingsPage.ets:70|.width('100%').height('100%')
pages/ReaderAloudSettingsPage.ets:93|.width('100%')
pages/ReaderAloudSettingsPage.ets:115|.width('100%').padding(8)
pages/ReaderAloudSettingsPage.ets:122|.width('100%').textAlign(TextAlign.Center).margin({ bottom: 10 })
pages/ReaderAloudSettingsPage.ets:133|}.width('100%').padding(12)
pages/ReaderAloudSettingsPage.ets:143|}.width('100%').padding(12)
pages/ReaderAloudSettingsPage.ets:147|.width('100%').selectedColor(this.themeColorAccent)
pages/ReaderAloudSettingsPage.ets:154|}.width('100%').padding(12)
pages/ReaderAloudSettingsPage.ets:158|.width('100%').selectedColor(this.themeColorAccent)
pages/ReaderAloudSettingsPage.ets:162|.width('100%').textAlign(TextAlign.Center).padding(12)
pages/ReaderAloudSettingsPage.ets:175|.width('100%').padding(8)
pages/ReaderAloudSettingsPage.ets:194|.width('100%').padding(8)
pages/ReaderAloudSettingsPage.ets:228|.width('100%').padding({ top: 14, bottom: 18 })
pages/ReaderAloudSettingsPage.ets:230|.width('100%')
pages/ReaderAloudSettingsPage.ets:235|.width('100%').height('80%')
pages/ReaderAloudSettingsPage.ets:240|.width('100%').height('100%')
pages/ReaderAloudSettingsPage.ets:288|.width('100%').constraintSize({ minHeight: 56 })
pages/ReaderAloudSettingsPage.ets:313|.width('100%').constraintSize({ minHeight: 56 })
pages/ReaderBookmarkEditor.ets:31|Column().width('100%').height('100%').backgroundColor('#99000000').onClick(() => this.onClose())
pages/ReaderBookmarkEditor.ets:43|.backgroundColor(this.themeColorSurfacePrimary).height(118).width('100%')
pages/ReaderBookmarkEditor.ets:48|.backgroundColor(this.themeColorSurfacePrimary).height(92).width('100%')
pages/ReaderBookmarkEditor.ets:61|}.width('100%').margin({ top: 14 })
pages/ReaderBookmarkEditor.ets:63|}.width('100%').height('100%')
```

其中属于弹层（含遮罩层与面板层）的百分比：pages/ReaderPage.ets:4738/:4755/:4761/:4794 (100%)、:4754 (86%)、:4792 (62%)、:8579/:8585/:8663/:8668/:8692/:8726/:8779/:8793/:8878/:8928 (100%)、:8597 (88%)、:8659 (52%)、:8686/:8720/:8778/:8926 (86%)、:8849 (92%/76%)、:8787 (82%);pages/ReaderSettingsPage.ets:3318 (88%/86%)、:3477/:3558/:3683/:3782/:3818/:3823/:3842 (100%)、:3556/:3780 (62%)、:3788 (100%);pages/ReaderHighlightRuleSheet.ets:865 (82%/90%)、:925 (90%/72%);pages/ReaderTextProcessingSheet.ets:364 (72%);pages/ReadAloudConfigPanel.ets:219 (70%);pages/ReaderAloudSettingsPage.ets:235 (80%)。其余 100%/88% 行属于普通页面布局，不属于弹层。

### 6.2.6 `settingsSheetHeight()` 与 `settingsSheetWidth()` 全文（pages/ReaderSettingsPage.ets:2555-:2566）

```
2555	  private settingsSheetHeight(): string {
2556	    // 上游 AppModalBottomSheet.kt:134-137 的高度上限是容器高的 0.8，:165 再 heightIn(max = maxHeight)；
2557	    // 内容高度由 rememberPagerAnimatedHeight（PagerHeight.kt:30）按页内容实测值插值驱动。
2558	    // 本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比），
2559	    // 所以按上游口径把三档收敛成「上限 80%」+ 全局页更矮一点，并靠 Swiper 的 200ms 过渡让切页不硬跳。
2560	    if (this.selectedSettingsTab >= 2) { return '80%'; }
2561	    return this.selectedSettingsTab === 0 ? '62%' : '68%';
2562	  }
2563	
2564	  private settingsSheetWidth(): string {
2565	    return this.selectedSettingsTab === 3 ? '100%' : '88%';
2566	  }
```

源码注释原文（pages/ReaderSettingsPage.ets:2556-:2559）：`// 上游 AppModalBottomSheet.kt:134-137 的高度上限是容器高的 0.8，:165 再 heightIn(max = maxHeight);` / `// 内容高度由 rememberPagerAnimatedHeight（PagerHeight.kt:30）按页内容实测值插值驱动。` / `// 本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比），` / `// 所以按上游口径把三档收敛成「上限 80%」+ 全局页更矮一点，并靠 Swiper 的 200ms 过渡让切页不硬跳。`
另一处相关注释位于 pages/ReaderSettingsPage.ets:830-:831：`// 上游高度由内容驱动、切页时弹簧过渡；本地高度是 settingsSheetHeight() 的固定百分比，` / `// 这里只能给属性变化一个 200ms 过渡，做不出「内容多高面板就多高」。`
三档：selectedSettingsTab >= 2 返回 '80%' (:2560)，=== 0 返回 '62%' (:2561)，否则 '68%' (:2561)。宽度：selectedSettingsTab === 3 返回 '100%' (:2565)，否则 '88%' (:2565)。调用处 pages/ReaderSettingsPage.ets:3791。

### 6.2.7 抓手（drag handle）实现

```
pages/ReadAloudConfigPanel.ets:121|.width(32).height(4)
pages/ReaderAloudSettingsPage.ets:76|.width(32).height(4)
pages/ReaderPage.ets:4764|Row().width(32).height(4).backgroundColor('#C5C6CD').borderRadius(4).margin({ top: 10, bottom: 14 })
pages/ReaderPage.ets:8591|Row().width(32).height(4).backgroundColor('#C5C6CD').borderRadius(4)
pages/ReaderSettingsPage.ets:774|Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
pages/ReaderSettingsPage.ets:2573|Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
pages/ReaderSettingsPage.ets:3480|Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
pages/ReaderSettingsPage.ets:3686|Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
```

颜色来源逐处：pages/ReadAloudConfigPanel.ets:122 与 pages/ReaderAloudSettingsPage.ets:77 为 `this.themeColorTextTertiary` 加 `.opacity(0.6)` (:124/:79)；pages/ReaderPage.ets:4764/:8591 为字面量 `#C5C6CD`；pages/ReaderSettingsPage.ets:774/:2573/:3480/:3686 为 `this.rsetHandle`（另 :2573 位于 detailSheet，使用 Alignment.Center 而非 Bottom）。抓手尺寸均为 32×4、圆角 4。

### 6.2.8 上游抓手与本地抓手尺寸/颜色对照

上游默认分支抓手原文：`dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) }`（ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:150），`sheetDragHandleColor = LegadoTheme.colorScheme.onSurfaceVariant`（:64）。M3 `BottomSheetDefaults.DragHandle` 的默认尺寸与圆角数值未查到：查了 `find "D:/Program Files/Huawei/DevEco Studio/sdk" -name "*.d.ts"` 与上游 gradle cache 均无 Compose Material3 sources（见第 1 项与第 11 项未查到清单）。本地尺寸 32×4、圆角 4（pages/ReaderPage.ets:4764 等），颜色来源见 6.2.7。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'alignContent: Alignment.Bottom' --include=*.ets .
grep -rn 'width(32).height(4)|height(4).width(32)' --include=*.ets .
grep -nE "\.(height|width)('[0-9]+%'" pages/*.ets
PYTHONIOENCODING=utf-8 python -c "<第6.2.4节遮罩统计脚本>"
```

完整输出已贴入 6.2.1-6.2.7。


## 第 7 项：本地非阅读域的面板实现（对照面）

### 7.2.1 19 处 `bindSheet(` 的全部配置

`grep -rn 'bindSheet(' --include=*.ets entry/src/main/ets/` 命中 19 处、11 个文件，逐处配置原文（各取 bindSheet 起 15 行）：

### pages/AppBackupSettingsPage.ets:258
```
258	      .bindSheet(this.activeSheet.length > 0, this.backupSheetContent(), {
259	        height: 520,
260	        dragBar: true,
261	        showClose: false,
262	        backgroundColor: this.themeColorSurfaceSecondary,
263	        onDisappear: () => this.activeSheet = ''
264	      })
265	  }
266	
267	  @Builder
268	  private backupSheetContent() {
269	    Column() {
270	      Row() {
271	        Text(this.activeSheet === 'backup' ? '备份' : this.activeSheet === 'restore' ? '恢复' :
272	          this.activeSheet === 'ignoreBackup' ? '备份排除项' : this.activeSheet === 'ignoreRestore' ?
```

### pages/AppCoverSettingsPage.ets:433
```
433	      .bindSheet(this.activeSheet.length > 0, this.CoverSettingsSheetContent(), {
434	        height: 620,
435	        dragBar: true,
436	        showClose: false,
437	        backgroundColor: this.themeColorSurfaceElevated,
438	        onDisappear: () => this.activeSheet = ''
439	      })
440	  }
441	
442	  /** 一个 bindSheet 承载所有设置页 sheet：'rule' 是封面规则，'album' 里再按 albumView 分四层。 */
443	  @Builder
444	  private CoverSettingsSheetContent() {
445	    Column() {
446	      if (this.activeSheet === 'color') {
447	        // 取色面板：对应上游 ColorPickerSheet。四行色共用这一个分支，
```

### pages/AppTranslationSettingsPage.ets:125
```
125	      .bindSheet(this.showOptions, this.ChoiceSheet(), {
126	        height: SheetSize.FIT_CONTENT,
127	        dragBar: true, showClose: false, backgroundColor: this.themeColorSurfaceSecondary,
128	        onDisappear: () => this.showOptions = false
129	      })
130	  }
131	}
132	
```

### pages/BookInfoPage.ets:1119
```
1119	      .bindSheet(this.deleteSheetVisible || this.logSheetVisible, this.InfoSheetContent(), {
1120	        height: this.logSheetVisible ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
1121	        dragBar: true,
1122	        showClose: false,
1123	        backgroundColor: '#17181E',
1124	        onDisappear: () => {
1125	          if (this.deleteSheetVisible) {
1126	            this.deleteSheetVisible = false;
1127	            // 每次打开都从未勾选起步（:339）。
1128	            this.deleteSourceChecked = false;
1129	          }
1130	          this.logSheetVisible = false;
1131	        }
1132	      })
1133	  }
```

### pages/BookshelfManagePage.ets:752
```
752	      .bindSheet(this.showDeleteConfirm || this.showExportSheet || this.showGroupSelect,
753	        this.ManageSheet(), {
754	          height: SheetSize.FIT_CONTENT, dragBar: true, showClose: false, backgroundColor: '#17181E',
755	          onDisappear: () => {
756	            this.showDeleteConfirm = false;
757	            this.showExportSheet = false;
758	            this.showGroupSelect = false;
759	          }
760	        })
761	  }
762	}
763	
```

### pages/BookshelfPage.ets:2881
```
2881	      .bindSheet(this.showGroupManager || this.showLayoutSheet || this.showLogSheet || this.showTagColorPage || this.showBatchDeleteSheet || this.showPasswordPanel, this.ShelfSheetContent(), {
2882	        height: SheetSize.LARGE, dragBar: true, showClose: false, backgroundColor: '#17181E',
2883	        onDisappear: () => { this.showGroupManager = false; this.showLayoutSheet = false; this.showLogSheet = false; this.showTagColorPage = false; this.showTagColorPicker = false; this.showRulePasteAuthorization = false; this.showBatchDeleteSheet = false; this.showPasswordPanel = false; }
2884	      })
2885	
2886	      // 全屏加载态（:156）。上游 BookshelfScreen.kt:1575-1602 是一层不可取消的 Dialog，
2887	      // 本地不走 CustomDialog（全仓零先例），改成页面内遮罩：同样的视觉，同样的不可取消。
2888	      if (this.busyText.length > 0) {
2889	        Column() {
2890	          Column() {
2891	            LoadingProgress().width(40).height(40).color(this.themeColorAccent)
2892	            Text(this.busyText).fontSize(13).fontColor(this.themeColorTextSecondary)
2893	              .margin({ top: 16 }).textAlign(TextAlign.Center).maxLines(2)
2894	          }
2895	          .padding(24).borderRadius(12)
```

### pages/HomePage.ets:405
```
405	      .bindSheet(this.showHomeOptions || this.showGoalDialog, this.homeSheetContent(), {
406	        height: SheetSize.FIT_CONTENT,
407	        dragBar: true,
408	        showClose: false,
409	        backgroundColor: this.themeColorSurfaceElevated,
410	        onDisappear: () => { this.showHomeOptions = false; this.showGoalDialog = false; }
411	      })
412	  }
413	
414	  /** 确认设定阅读目标：解析输入、钳到 [1, 1440]（与上游 coerceIn 同口径）后回写偏好。 */
415	  private confirmGoal(): void {
416	    const parsed: number = parseInt(this.goalDraft, 10);
417	    const minutes: number = isNaN(parsed)
418	      ? this.goalMinutes
419	      : Math.min(MAX_DAILY_READING_GOAL_MINUTES, Math.max(1, parsed));
```

### pages/OtherSettingsPage.ets:223
```
223	      .bindSheet(this.activeSheet.length > 0, this.SettingsSheetContent(), {
224	        height: this.activeSheet === 'directLink' ? 620 : 300,
225	        dragBar: true,
226	        showClose: false,
227	        backgroundColor: this.themeColorSurfaceElevated,
228	        onDisappear: () => this.activeSheet = ''
229	      })
230	  }
231	
232	  private directLinkMenuItems(): UiMenuItem[] {
233	    return [
234	      { key: 'import_default', title: '导入默认规则' },
235	      { key: 'copy_rule', title: '拷贝规则' },
236	      { key: 'paste_rule', title: '粘贴规则' }
237	    ];
```

### pages/ProfileSubPages.ets:236
```
236	      .bindSheet(this.showGroupFilter, this.GroupFilterSheet(), {
237	        height: SheetSize.MEDIUM,
238	        dragBar: true,
239	        showClose: false,
240	        backgroundColor: '#17181E',
241	        onDisappear: () => this.showGroupFilter = false
242	      })
243	  }
244	}
245	
246	@Component
247	export struct ReplaceRulesPage {
248	  @State replaceRuleMenuVisible: boolean = false;
249	  @State ruleRowMenuVisible: boolean = false;
250	  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
```

### pages/ProfileSubPages.ets:782
```
782	      .bindSheet(this.ruleActionSheet.length > 0, this.RuleActionSheet(), {
783	        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
784	        height: this.ruleActionSheet === 'confirmDelete' ? SheetSize.FIT_CONTENT : SheetSize.MEDIUM,
785	        dragBar: true,
786	        showClose: false,
787	        backgroundColor: '#17181E',
788	        onDisappear: () => this.ruleActionSheet = ''
789	      })
790	  }
791	}
792	
793	@Component
794	export struct ReplaceRuleEditPage {
795	  @State ruleActionsMenuVisible: boolean = false;
796	  @State groupMenuVisible: boolean = false;
```

### pages/ProfileSubPages.ets:1251
```
1251	      .bindSheet(this.activeSheet.length > 0, this.EditPageSheet(), {
1252	        height: SheetSize.MEDIUM,
1253	        dragBar: true,
1254	        showClose: false,
1255	        backgroundColor: '#17181E',
1256	        onDisappear: () => this.activeSheet = ''
1257	      })
1258	  }
1259	}
1260	
1261	/**
1262	 * 替换规则的分组管理面板。
1263	 * 规则列表页与规则编辑页共用这一份实现：此前两处各写一套，
1264	 * 列表页能用而编辑页的「删除选中」仍是占位提示，同一功能出现两种行为。
1265	 */
```

### pages/ProfileSubPages.ets:2092
```
2092	      .bindSheet(this.showAddRule, this.ruleEditorSheet(), {
2093	        height: 620,
2094	        dragBar: true,
2095	        showClose: false,
2096	        backgroundColor: this.themeColorSurfaceElevated,
2097	        onDisappear: () => this.showAddRule = false
2098	      })
2099	      .bindSheet(this.confirmSheet === 'confirmDelete', this.DeleteConfirmSheet(), {
2100	        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
2101	        height: SheetSize.FIT_CONTENT,
2102	        dragBar: true,
2103	        showClose: false,
2104	        backgroundColor: '#17181E',
2105	        onDisappear: () => this.confirmSheet = ''
2106	      })
```

### pages/ProfileSubPages.ets:2099
```
2099	      .bindSheet(this.confirmSheet === 'confirmDelete', this.DeleteConfirmSheet(), {
2100	        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
2101	        height: SheetSize.FIT_CONTENT,
2102	        dragBar: true,
2103	        showClose: false,
2104	        backgroundColor: '#17181E',
2105	        onDisappear: () => this.confirmSheet = ''
2106	      })
2107	  }
2108	
2109	  /**
2110	   * 删除确认面板：批量删除与条目菜单的单条删除共用，确认前不动数据。
2111	   * 与上游 RuleListScaffold.kt:75-86 的 AppAlertDialog 语义一致。
2112	   */
2113	  @Builder
```

### pages/ProfileSubPages.ets:2431
```
2431	      .bindSheet(this.showRuleEditor, this.DictionaryRuleSheet(), {
2432	        height: SheetSize.LARGE,
2433	        dragBar: true,
2434	        showClose: false,
2435	        backgroundColor: '#17181E',
2436	        onDisappear: () => { this.showRuleEditor = false; this.showPasteAuthorization = false; }
2437	      })
2438	  }
2439	}
2440	
2441	interface DictionaryRuleClipboardData {
2442	  name?: string;
2443	  urlRule?: string;
2444	  showRule?: string;
2445	  enabled?: boolean;
```

### pages/ProfileSubPages.ets:2883
```
2883	      .bindSheet(this.showRuleEditor, this.TagRuleEditorSheet(), {
2884	        height: SheetSize.LARGE,
2885	        dragBar: true,
2886	        showClose: false,
2887	        backgroundColor: '#17181E',
2888	        onDisappear: () => { this.showRuleEditor = false; this.showPasteAuthorization = false; }
2889	      })
2890	  }
2891	}
2892	
2893	interface HighlightTagRuleClipboardData {
2894	  id?: number;
2895	  title?: string;
2896	  pattern?: string;
2897	  enabled?: boolean;
```

### pages/ProfileSubPages.ets:4629
```
4629	      .bindSheet(this.showActionsSheet || this.showCalendarSheet || this.showClearConfirm || this.showDeleteConfirm || this.showMergeSheet, this.ReadRecordSheetContent(), {
4630	        height: (this.showClearConfirm || this.showDeleteConfirm) ? SheetSize.FIT_CONTENT : (this.showCalendarSheet ? 570 : 500),
4631	        dragBar: !(this.showClearConfirm || this.showDeleteConfirm),
4632	        showClose: false,
4633	        backgroundColor: this.themeColorSurfaceElevated,
4634	        onDisappear: () => {
4635	          this.showActionsSheet = false; this.showCalendarSheet = false;
4636	          this.showClearConfirm = false; this.showDeleteConfirm = false; this.showMergeSheet = false;
4637	          // 对齐上游 remember 语义：面板关闭后档位复位为次数，下次打开默认按次数
4638	          this.heatmapMode = 0;
4639	        }
4640	      })
4641	  }
4642	
4643	  /** 清空确认面板，与替换净化的删除确认同款交互。 */
```

### pages/ProfileSubPages.ets:5490
```
5490	      .bindSheet(this.showReasoningSheet, this.ReasoningSheet(), {
5491	        height: SheetSize.FIT_CONTENT,
5492	        dragBar: true,
5493	        showClose: false,
5494	        backgroundColor: '#17181E',
5495	        onDisappear: () => this.showReasoningSheet = false
5496	      })
5497	  }
5498	}
5499	
5500	@Component
5501	struct ModuleHeader {
5502	  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
5503	  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
5504	  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
```

### pages/SubscriptionSubPages.ets:172
```
172	      .bindSheet(this.activeSheet.length > 0, this.subscriptionSheet(), {
173	        height: SheetSize.FIT_CONTENT,
174	        dragBar: true,
175	        showClose: false,
176	        backgroundColor: this.themeColorSurfaceSecondary,
177	        onDisappear: () => this.activeSheet = ''
178	      })
179	  }
180	
181	  @Builder
182	  private subscriptionSheet() {
183	    Column() {
184	      Row() {
185	        Text(this.activeSheet === 'ruleEditor' ? '规则订阅' : this.activeSheet === 'addGroup' ?
186	          '添加到分组' : '从分组移除')
```

### pages/TxtTocRulePreviewPage.ets:378
```
378	      .bindSheet(this.sheetRuleName.length > 0, this.ChapterListSheet(), {
379	        height: 520,
380	        dragBar: true,
381	        showClose: false,
382	        backgroundColor: this.themeColorSurfaceElevated,
383	        onDisappear: () => this.sheetRuleName = ''
384	      })
385	  }
386	}
387	
```

| 文件:行 | 宿主组件/Builder | height 取值 | dragBar | showClose | backgroundColor | 其他选项 |
| --- | --- | --- | --- | --- | --- | --- |
| pages/AppBackupSettingsPage.ets:258 | backupSheetContent | 520 | true | false | this.themeColorSurfaceSecondary | onDisappear (:263) |
| pages/AppCoverSettingsPage.ets:433 | CoverSettingsSheetContent | 620 | true | false | this.themeColorSurfaceElevated | onDisappear (:438) |
| pages/AppTranslationSettingsPage.ets:125 | ChoiceSheet | SheetSize.FIT_CONTENT | true | false | this.themeColorSurfaceSecondary | onDisappear (:128) |
| pages/BookInfoPage.ets:1119 | InfoSheetContent | this.logSheetVisible ? SheetSize.LARGE : SheetSize.FIT_CONTENT | true | false | '#17181E' | onDisappear (:1124) |
| pages/BookshelfManagePage.ets:752 | ManageSheet | SheetSize.FIT_CONTENT | true | false | '#17181E' | onDisappear (:755) |
| pages/BookshelfPage.ets:2881 | ShelfSheetContent | SheetSize.LARGE | true | false | '#17181E' | onDisappear (:2883) |
| pages/HomePage.ets:405 | homeSheetContent | SheetSize.FIT_CONTENT | true | false | this.themeColorSurfaceElevated | onDisappear (:410) |
| pages/OtherSettingsPage.ets:223 | SettingsSheetContent | this.activeSheet === 'directLink' ? 620 : 300 | true | false | this.themeColorSurfaceElevated | onDisappear (:228) |
| pages/ProfileSubPages.ets:236 | GroupFilterSheet | SheetSize.MEDIUM | true | false | '#17181E' | onDisappear (:241) |
| pages/ProfileSubPages.ets:782 | RuleActionSheet | this.ruleActionSheet === 'confirmDelete' ? SheetSize.FIT_CONTENT : SheetSize.MEDIUM | true | false | '#17181E' | onDisappear (:788) |
| pages/ProfileSubPages.ets:1251 | EditPageSheet | SheetSize.MEDIUM | true | false | '#17181E' | onDisappear (:1256) |
| pages/ProfileSubPages.ets:2092 | ruleEditorSheet | 620 | true | false | this.themeColorSurfaceElevated | onDisappear (:2097) |
| pages/ProfileSubPages.ets:2099 | DeleteConfirmSheet | SheetSize.FIT_CONTENT | true | false | '#17181E' | onDisappear (:2105) |
| pages/ProfileSubPages.ets:2431 | DictionaryRuleSheet | SheetSize.LARGE | true | false | '#17181E' | onDisappear (:2436) |
| pages/ProfileSubPages.ets:2883 | TagRuleEditorSheet | SheetSize.LARGE | true | false | '#17181E' | onDisappear (:2888) |
| pages/ProfileSubPages.ets:4629 | ReadRecordSheetContent | (this.showClearConfirm || this.showDeleteConfirm) ? SheetSize.FIT_CONTENT : (this.showCalendarSheet ? 570 : 500) | !(clear||delete) | false | this.themeColorSurfaceElevated | onDisappear (:4634) |
| pages/ProfileSubPages.ets:5490 | ReasoningSheet | SheetSize.FIT_CONTENT | true | false | '#17181E' | onDisappear (:5495) |
| pages/SubscriptionSubPages.ets:172 | subscriptionSheet | SheetSize.FIT_CONTENT | true | false | this.themeColorSurfaceSecondary | onDisappear (:177) |
| pages/TxtTocRulePreviewPage.ets:378 | ChapterListSheet | 520 | true | false | this.themeColorSurfaceElevated | onDisappear (:383) |

本地 19 处均未出现 `preferType` 选项（grep 命中见第 8 项 SDK 对照）。`SheetSize` 取值分类计数见 7.2.3。参照值「SheetSize.FIT_CONTENT 6 处、MEDIUM 4 处、LARGE 4 处、条件式 2 处」与本次统计差异写在 7.2.3。

### 7.2.2 `detents` 是否使用

本地零命中：`grep -rn 'detents' --include=*.ets entry/src/main/ets/` 输出为空。

### 7.2.3 `SheetSize.` 使用全量

```
pages/AppTranslationSettingsPage.ets:127|height: SheetSize.FIT_CONTENT,
pages/BookInfoPage.ets:1121|height: this.logSheetVisible ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
pages/BookshelfManagePage.ets:755|height: SheetSize.FIT_CONTENT, dragBar: true, showClose: false, backgroundColor: '#17181E',
pages/BookshelfPage.ets:2883|height: SheetSize.LARGE, dragBar: true, showClose: false, backgroundColor: '#17181E',
pages/HomePage.ets:407|height: SheetSize.FIT_CONTENT,
pages/ProfileSubPages.ets:238|height: SheetSize.MEDIUM,
pages/ProfileSubPages.ets:785|height: this.ruleActionSheet === 'confirmDelete' ? SheetSize.FIT_CONTENT : SheetSize.MEDIUM,
pages/ProfileSubPages.ets:1253|height: SheetSize.MEDIUM,
pages/ProfileSubPages.ets:2102|height: SheetSize.FIT_CONTENT,
pages/ProfileSubPages.ets:2433|height: SheetSize.LARGE,
pages/ProfileSubPages.ets:2885|height: SheetSize.LARGE,
pages/ProfileSubPages.ets:4631|height: (this.showClearConfirm || this.showDeleteConfirm) ? SheetSize.FIT_CONTENT : (this.showCalendarSheet ? 570 : 500),
pages/ProfileSubPages.ets:5492|height: SheetSize.FIT_CONTENT,
pages/SubscriptionSubPages.ets:174|height: SheetSize.FIT_CONTENT,
```

按枚举分类：FIT_CONTENT 出现在 9 行（含 3 行条件式），MEDIUM 3 行（含 1 行条件式），LARGE 4 行（含 1 行条件式）；另有 6 处写固定数值（520/620/300/570/500）。参照值 FIT_CONTENT 6 / MEDIUM 4 / LARGE 4 与本次 9/3/4 差异：本次把三元条件式行各计 1 行、且 ProfileSubPages.ets:783、:2100 注释行未计入；MEDIUM 少 1 是参照可能计入了别处。

### 7.2.4 本地有没有抽过面板容器组件

`grep -rln 'bindSheet(' --include=*.ets entry/src/main/ets/components/` 输出：本地 components/ 下零命中。

`ls entry/src/main/ets/components/` 目录树与各文件行数：

```
FILE components/AppGlyph.ets 190行
FILE components/BookCard.ets 54行
FILE components/BookCover.ets 392行
FILE components/BookGroupCard.ets 124行
FILE components/CollapsingSettingsHeader.ets 34行
FILE components/CoverTextLayout.ets 175行
FILE components/ProfileUiMetrics.ets 8行
FILE components/PullRefreshIndicator.ets 208行
FILE components/ReadAloudGlassWidgets.ets 147行
FILE components/ReadRecordHeatmap.ets 211行
DIR components/settings
FILE components/settings/UiAction.ets 120行
FILE components/settings/UiChoice.ets 64行
FILE components/settings/UiColorModeRow.ets 89行
FILE components/settings/UiColorSheet.ets 216行
FILE components/settings/UiDropdown.ets 104行
FILE components/settings/UiInput.ets 125行
FILE components/settings/UiSection.ets 58行
FILE components/settings/UiSlider.ets 73行
FILE components/settings/UiSwitch.ets 81行
FILE components/ThemeItemDivider.ets 32行
FILE components/ThemeSelectors.ets 199行
FILE components/TopBar.ets 328行
FILE components/UiMenu.ets 148行
FILE components/UiSwitchControl.ets 267行
FILE components/UiTokens.ets 84行
```

### 7.2.5 写死面板底色统计

```
pages/BookInfoPage.ets:589|}.backgroundColor('#17181E').fontColor('#F1F2F6').radius(20)
pages/BookInfoPage.ets:764|}.width('100%').height('100%').backgroundColor('#17181E')
pages/BookshelfPage.ets:1414|}.width('100%').height('100%').backgroundColor('#17181E')
pages/BookshelfPage.ets:1591|}.width('100%').height('100%').backgroundColor('#17181E')
pages/BookshelfPage.ets:2167|}.width('100%').height('100%').backgroundColor('#17181E')
pages/BookshelfPage.ets:2217|}.width('100%').height('100%').backgroundColor('#17181E')
pages/BookshelfPage.ets:2274|}.width('100%').height('100%').backgroundColor('#17181E')
pages/HomePage.ets:345|}.layoutWeight(1).justifyContent(FlexAlign.Center).padding({ top: 8, bottom: 8 }).backgroundColor('#17181E').borderRadius(14)
pages/HomePage.ets:350|}.layoutWeight(1).justifyContent(FlexAlign.Center).padding({ top: 8, bottom: 8 }).backgroundColor('#17181E').borderRadius(14).margin({ left: 8 })
pages/HomePage.ets:355|}.layoutWeight(1).justifyContent(FlexAlign.Center).padding({ top: 8, bottom: 8 }).backgroundColor('#17181E').borderRadius(14).margin({ left: 8 })
pages/ProfileSubPages.ets:162|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:440|}.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
pages/ProfileSubPages.ets:489|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:980|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:1377|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:2132|}.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
pages/ProfileSubPages.ets:2324|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:2810|}.width('100%').height('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:5409|}.width('100%').backgroundColor('#17181E')
pages/ProfileSubPages.ets:5487|}.width('82%').height('100%').backgroundColor('#17181E')
pages/SearchPage.ets:564|}.width('100%').height('58%').backgroundColor('#17181E')
```

共 21 处；其中作为 bindSheet `backgroundColor` 的 7 处（pages/BookInfoPage.ets:1123、pages/BookshelfManagePage.ets:754、pages/BookshelfPage.ets:2882、pages/ProfileSubPages.ets:240/:787/:1255/:2104/:2435/:2887/:5494 等，见 7.2.1 表），其余为页面内 Column/Text 底色。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'bindSheet(' --include=*.ets .
grep -rn 'detents' --include=*.ets .
grep -rn 'SheetSize\.' --include=*.ets .
grep -rln 'bindSheet(' --include=*.ets components/
grep -rn "backgroundColor('#17181E')\|backgroundColor('#1A1B21')" --include=*.ets .
```

完整输出已贴入 7.2.1-7.2.5。


## 第 8 项：ArkUI 的 `bindSheet` 能力边界（SDK 声明）

SDK 文件：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts`（930344 字节）。本项只读取声明文件，未跑探针、未装模拟器。

### 8.2.1 `SheetSize` 枚举（common.d.ts:7947-:7973）

```
7941	 * @syscap SystemCapability.ArkUI.ArkUI.Full
7942	 * @stagemodelonly
7943	 * @crossplatform
7944	 * @atomicservice [since 11]
7945	 * @since 10
7946	 */
7947	declare enum SheetSize {
7948	    /**
7949	     * Defines the sheet size medium height type. The height is half the screen height
7950	     *
7951	     * @syscap SystemCapability.ArkUI.ArkUI.Full
7952	     * @stagemodelonly
7953	     * @crossplatform
7954	     * @atomicservice [since 11]
7955	     * @since 10
7956	     */
7957	    MEDIUM = 0,
7958	    /**
7959	     * Defines the sheet size large height type. The height is almost screen height.
7960	     *
7961	     * @syscap SystemCapability.ArkUI.ArkUI.Full
7962	     * @stagemodelonly
7963	     * @crossplatform
7964	     * @atomicservice [since 11]
7965	     * @since 10
7966	     */
7967	    LARGE = 1,
7968	    /**
7969	     * Defines the sheet size fit content height type. The height fit content.
7970	     *
7971	     * @syscap SystemCapability.ArkUI.ArkUI.Full
7972	     * @stagemodelonly
7973	     * @crossplatform
7974	     * @atomicservice [since 12]
```

三个枚举值：`MEDIUM = 0`（:7957，JSDoc：`Defines the sheet size medium height type. The height is half the screen height`，@since 10）、`LARGE = 1`（:7964，`Defines the sheet size large height type. The height is almost screen height.`，@since 10）、`FIT_CONTENT = 2`（:7972，`Defines the sheet size fit content height type. The height fit content.`，@since 11 / @atomicservice [since 12]）。

### 8.2.2 `SheetOptions` 完整字段表（common.d.ts:11753-:12156，接口共 404 行）

| 字段 | 类型 | 默认值（JSDoc @default） | 版本（@since） | JSDoc 首句 | 行号 |
| --- | --- | --- | --- | --- | --- |
| height | SheetSize | Length | SheetSize.LARGE | 10 | Defines sheet height | 11768 |
| dragBar | boolean | true | 10 | Defines whether the control bar is displayed. | 11775 |
| maskColor | ResourceColor | 未标注 | 10 | Defines sheet maskColor | 11785 |
| detents | [(SheetSize | Length), (SheetSize | Length)?, (SheetSize | Length)?] | 未标注 | 11 | Defines sheet detents | 11794 |
| blurStyle | BlurStyle | BlurStyle.NONE | 11 | Defines sheet background blur Style | 11807 |
| showClose | boolean | Resource | true | 11 | Defines whether the close icon is displayed | 11819 |
| preferType | SheetType | 未标注 | 11 | Defines the sheet prefer type | 11837 |
| title | SheetTitleOptions | CustomBuilder | 未标注 | 11 | Defines the sheet title | 11843 |
| shouldDismiss | (sheetDismiss: SheetDismiss) => void | 未标注 | 11 | Callback function when the sheet interactive dismiss | 11853 |
| onWillDismiss | Callback<DismissSheetAction> | 未标注 | 12 | Callback function when the sheet will dismiss | 11863 |
| onWillSpringBackWhenDismiss | Callback<SpringBackAction> | 未标注 | 12 | Sheet springs back callback when dismiss | 11872 |
| enableOutsideInteractive | boolean | false | 11 | Set whether interaction is allowed outside the sheet | 11883 |
| width | Dimension | 未标注 | 12 | Defines the sheet's width. | 11893 |
| borderWidth | Dimension | EdgeWidths | LocalizedEdgeWidths | 未标注 | 12 | Defines the sheet's border width. | 11902 |
| borderColor | ResourceColor | EdgeColors | LocalizedEdgeColors | 未标注 | 12 | Defines the sheet's border color. | 11914 |
| borderStyle | BorderStyle | EdgeStyles | 未标注 | 12 | Defines the sheet's border style. | 11923 |
| shadow | ShadowOptions | ShadowStyle | 未标注 | 12 | Defines the sheet's shadow. | 11932 |
| onHeightDidChange | Callback<number> | 未标注 | 12 | Called when height of the sheet is changed | 11941 |
| mode | SheetMode | SheetMode.OVERLAY | 12 | Determine the level sheet shows, whether sheet should be displayed within the page | 11951 |
| scrollSizeMode | ScrollSizeMode | ScrollSizeMode.FELLOW_DETEND | 12 | Determine sheet scroll size mode. | 11961 |
| onDetentsDidChange | Callback<number> | 未标注 | 12 | Called when detents of the sheet changed | 11971 |
| onWidthDidChange | Callback<number> | 未标注 | 12 | Called when width of the sheet changed | 11981 |
| onTypeDidChange | Callback<SheetType> | 未标注 | 12 | Called when the sheet type changed | 11990 |
| uiContext | UIContext | 未标注 | 12 | The UIContext that the sheet belongs to | 12000 |
| keyboardAvoidMode | SheetKeyboardAvoidMode | SheetKeyboardAvoidMode.TRANSLATE_AND_SCROLL | 13 | Determine the mode of sheet how to avoid keyboard. | 12010 |
| enableHoverMode | boolean | false | 14 | Defines whether to respond to the hover mode. | 12021 |
| hoverModeArea | HoverModeAreaType | HoverModeAreaType.BOTTOM_SCREEN | 14 | Defines the sheet's display area in hover mode. | 12031 |
| effectEdge | number | 3 | 18 | Sets whether the sheet edge has spring effect. | 12043 |
| radius | LengthMetrics | BorderRadiuses | LocalizedBorderRadiuses | 未标注 | 15 | Defines sheet radius | 12060 |
| detentSelection | SheetSize | Length | detents[0] | 15 | Select a detent from detents property | 12070 |
| placement | Placement | Placement.Bottom | 18 | The placement of popup sheet type. | 12080 |
| placementOnTarget | boolean | true | 18 | placement On target node | 12091 |
| showInSubWindow | boolean | false | 19 | Whether to display in the sub window. | 12101 |
| enableFloatingDragBar | boolean | false | 20 | Defines whether the sheet dragbar is floating, when its displayed. | 12111 |
| modalTransition | ModalTransition | ModalTransition.DEFAULT | 未列（JSDoc 尾段） | Defines transition type when preferType is SheetType.CONTENT_COVER | 12127 |
| radiusRenderStrategy | RenderStrategy | 未标注 | 23 | JSDoc 未给独立首句 | 12144 |
| systemMaterial | SystemUiMaterial | 未标注 | 26.0.0 | Set system-styled materials for sheet. | 12155 |

接口首行 `declare interface SheetOptions extends BindOptions {` 位于 common.d.ts:11753，闭合 `}` 位于 :12156。`BindOptions` 的字段不在本表内。

### 8.2.3 三个关键问题的 SDK 原文依据

#### Q1：「内容多高、面板多高」

- `SheetSize.FIT_CONTENT = 2` 的 JSDoc 原文（common.d.ts:7971）：`Defines the sheet size fit content height type. The height fit content.`
- `height?: SheetSize | Length`，`@default SheetSize.LARGE`、`@since 10`（common.d.ts:11761-:11768）。`height` 类型写作 `SheetSize | Length`；SDK 声明文件内 SheetOptions 的 height JSDoc 中没有出现关于传「auto」或 undefined 的说明。
- `detents?: [(SheetSize | Length), (SheetSize | Length)?, (SheetSize | Length)?]`，JSDoc 原文 `Defines sheet detents`，`@since 12`（common.d.ts:11788-:11795）。`detentSelection?: SheetSize | Length`，JSDoc 原文 `Select a detent from detents property`，`@default detents[0]`、`@since 15`（common.d.ts:12063-:12070）。字段表原文里没有「依次切换」字样；`detentSelection` 的默认值写法为 `detents[0]`。
- `grep -n 'onSizeChange|onHeightChange|sheetContentSize' common.d.ts` 命中 7 行：

```
9934|* Defines the callback type used in onSizeChange.
22530|* > 2. **onSizeChange** is a synchronous callback triggered during the layout process. Directly modifying state
22531|* > variables within **onSizeChange** may cause the changes to be included in the animation closure. Specifically,
22533|* > executed. If the **onSizeChange** callback is triggered synchronously during the pre-animation layout phase, the
22537|* > **onSizeChange** to defer the UI processing logic to asynchronous execution.
22548|onSizeChange(event: SizeChangeCallback): T;
26612|* Sets the callback for the [onSizeChange]{@link CommonMethod#onSizeChange} event, which is triggered when the
```

其中 `onSizeChange(event: SizeChangeCallback): T;` 定义于 common.d.ts:22548（挂在 CommonMethod 上），注释 :22530-:22537 提到该回调同步触发于布局过程；SheetOptions 内有 `onHeightDidChange?: Callback<number>`（common.d.ts:11941），声明文件里没有 `sheetContentSize` 命中。

#### Q2：圆角 / 背景色 / 遮罩

- 圆角：`radius?: LengthMetrics | BorderRadiuses | LocalizedBorderRadiuses`（common.d.ts:12060，JSDoc `Defines sheet radius`，`@since 15`）；`radiusRenderStrategy?: RenderStrategy`（:12144，`@since 23`）。`SheetOptions` 内没有名为 `borderRadius` 的字段；有 `borderWidth`（:11902）、`borderColor`（:11914）、`borderStyle`（:11923）。
- 背景色：`SheetOptions` 内没有 `backgroundColor` 字段；唯一含 backgroundColor 字样的行是 common.d.ts:12147 的 JSDoc：`Set system-styled materials for sheet. Different materials have different effects, which can influence the backgroundColor, border, shadow, and other visual attributes of sheet.`，对应字段 `systemMaterial?: SystemUiMaterial`（:12155，`@since 26.0.0`）。
- 遮罩：`maskColor?: ResourceColor`（common.d.ts:11785，JSDoc `Defines sheet maskColor`，`@since 10`，未标注 @default）。
- 模糊：`blurStyle?: BlurStyle`（common.d.ts:11807），`@default BlurStyle.NONE`、`@since 11`。
- `preferType?: SheetType`（common.d.ts:11837），JSDoc 原文标注 `@type { ?(SheetType.CENTER | SheetType.POPUP) } [since 11 - 11]`、`@type { ?SheetType } [since 12]`、`@since 11`。`declare enum SheetType` 位于 common.d.ts:11477，枚举值：`BOTTOM = 0`（:11487，`Defines bottom sheet type.`）、`CENTER = 1`（:11497，`Defines center sheet type.`）、`POPUP = 2`（:11507，`Defines popup sheet type.`）、`SIDE = 3`（:11517，`Defines side sheet type.`，@since 20）、`CONTENT_COVER = 4`（:11527，`Defines content cover type.`，@since 20）。`SheetOptions` 的 `modalTransition` JSDoc 提到 `when preferType is SheetType.CONTENT_COVER`（:12120）。

#### Q3：自定义抓手

- `dragBar?: boolean`（common.d.ts:11775），`@default true`、`@since 10`，JSDoc `Defines whether the control bar is displayed.`。
- `grep -n 'dragBar' common.d.ts` 命中 1 行：

```
11775|dragBar?: boolean;
```

`SheetOptions` 内没有 `dragBarBuilder` 字段；有 `enableFloatingDragBar?: boolean`（common.d.ts:12111，`@default false`、`@since 20`，JSDoc `Defines whether the sheet dragbar is floating, when its displayed.`）。`grep -n 'isModal' common.d.ts` 零命中；`SheetOptions` 区间 11753-12156 内 `onAppear|onDisappear` 零命中。

### 8.2.4 `bindSheet` 函数签名（common.d.ts:21629-:21649）

```
21629	    /**
21630	     * Binds a sheet to the component, which is displayed when the component is touched.
21631	     *
21632	     * > **NOTE**
21633	     * >
21634	     * > This API cannot be called within [attributeModifier]{@link CommonMethod#attributeModifier}.
21635	     *
21636	     * @param { boolean } isShow - Whether to display the sheet.<br>**true**: Display the sheet.<br>**false**: Hide the
21637	     *     sheet.<br>Since API version 10, this parameter supports two-way binding through
21638	     *     [$](docroot://ui/state-management/arkts-two-way-sync.md).<br>Since API version 18, this attribute supports two
21639	     *     -way binding through [!!](docroot://ui/state-management/arkts-new-binding.md).
21640	     * @param { CustomBuilder } builder - Content of the sheet.
21641	     * @param { SheetOptions } options - Optional attributes of the sheet.
21642	     * @returns { T } Current component.
21643	     * @syscap SystemCapability.ArkUI.ArkUI.Full
21644	     * @stagemodelonly
21645	     * @crossplatform
21646	     * @atomicservice [since 11]
21647	     * @since 10
21648	     */
21649	    bindSheet(isShow: boolean, builder: CustomBuilder, options?: SheetOptions): T;
21650	    /**
```

签名：`bindSheet(isShow: boolean, builder: CustomBuilder, options?: SheetOptions): T;`。参数顺序：isShow（是否显示）、builder（内容）、options（可选属性）。`builder` 类型为 `CustomBuilder`。配套类型：`SheetTitleOptions`（common.d.ts:11446，`title: ResourceStr` 必填、`subtitle?: ResourceStr`，@since 11）、`SheetDismiss`（common.d.ts:11675，`dismiss: () => void`，@since 11）、`DismissSheetAction`（common.d.ts:11697，`dismiss: Callback<void>`，@since 12）。`grep -n 'SheetButtonOptions' common.d.ts` 零命中。

### 8.2.5 `onWillDismiss` / `shouldDismiss` / `SheetDismiss`

```
11404|* modal based on the reason. Nesting **onWillDismiss** callbacks is not allowed.
11412|onWillDismiss?: Callback<DismissContentCoverAction>;
11675|declare interface SheetDismiss {
11853|shouldDismiss?: (sheetDismiss: SheetDismiss) => void;
11863|onWillDismiss?: Callback<DismissSheetAction>;
12814|* 1. No more **onWillDismiss** callback is allowed in an **onWillDismiss** callback.
12823|onWillDismiss?: boolean | Callback<DismissPopupAction>;
13657|* No more **onWillDismiss** callback is allowed in an **onWillDismiss** callback.
13665|onWillDismiss?: boolean | Callback<DismissPopupAction>;
14238|* No more **onWillDismiss** callback is allowed in an **onWillDismiss** callback.
14247|onWillDismiss?: boolean | Callback<DismissPopupAction>;
```

`shouldDismiss?: (sheetDismiss: SheetDismiss) => void` 位于 common.d.ts:11853；`onWillDismiss?: Callback<DismissSheetAction>` 位于 :11863；`SheetDismiss` 定义于 :11675（含 `dismiss` 方法 :11685）；`DismissSheetAction` 定义于 :11697。`SheetOptions` 的 `enableOutsideInteractive?: boolean` 位于 :11883（`@default false`）。

### 8.2.6 `isModal` 与 `onAppear` / `onDisappear`

`grep -n 'isModal' common.d.ts` 零命中；`SheetOptions` 区间 common.d.ts:11753-:12156 内 `onAppear` / `onDisappear` 零命中；该区间内有 `onHeightDidChange`（:11941）、`onDetentsDidChange`（:11971）、`onWidthDidChange`（:11981）、`onTypeDidChange`（:11990）四个尺寸/类型变化回调。

**本项命令与原始输出摘录**

```bash
cd "D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component"
grep -n 'declare enum SheetSize' common.d.ts
sed -n '7941,7974p' common.d.ts
grep -n 'declare interface SheetOptions' common.d.ts
sed -n '11753,12156p' common.d.ts
grep -n 'bindSheet|SheetType|dragBar|onSizeChange|onWillDismiss|shouldDismiss|SheetDismiss|SheetTitleOptions|SheetButtonOptions|isModal|onAppear|onDisappear' common.d.ts
sed -n '21629,21650p' common.d.ts
```

以上命令输出已贴入 8.2.1-8.2.6。本项只列 SDK 声明原文与行号，未写实现可行性结论。


## 第 9 项：上游面板的 125 个调用点分布

### 9.2.1 按目录分组的调用点计数

```
total 128
=== 按二级目录 ===
ui/book 74 / ui/widget 17 / ui/config 15 / ui/main 7 / ui/login 3 / ui/rss 3 / ui/about 2 / ui/ai 2 / ui/dict 2 / feature/explore 1 / ui/highlightTagRule 1 / ui/tagGroupRule 1
=== 按文件 top 30 ===
ui/book/readaloud/cloudtts/CloudTtsScreen.kt 6、ui/book/audio/AudioPlayScreen.kt 4、ui/book/manage/BookshelfManageScreen.kt 4、ui/book/info/BookInfoSheets.kt 3、ui/book/manga/MangaReaderSheets.kt 3、ui/book/search/SearchScreen.kt 3、ui/login/SourceLoginSheets.kt 3、ui/main/home/HomeScreen.kt 3、ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt 3（定义文件内）、ui/about/AboutSheets.kt 2、ui/book/read/sheet/AiCastDialogSheet.kt 2、ui/book/read/sheet/HighlightRuleEditSheet.kt 2、ui/book/readRecord/ReadRecordScreen.kt 2、ui/book/source/manage/BookSourceScreen.kt 2、ui/config/backupConfig/BackupConfigScreen.kt 2、ui/dict/DictSheet.kt 2、ui/rss/article/RssSortScreen.kt 2、其余 1 处文件若干。
```

本次复算：全仓 `AppModalBottomSheet(` 128 处，其中定义文件 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt 内 3 处（两个函数声明 :48/:238 与一处委托调用 :257），排除定义文件后 125 个调用点；涉及文件数 97（含定义文件）。与参照值一致。

### 9.2.2 阅读域 30 处逐条（文件:行 + title 参数）

| 文件:行 | 标题参数原文（调用后 8 行内检索） |
| --- | --- |
| ui/book/read/ReadBookScreen.kt:714 | stringResource(R.string.aloud_config) |
| ui/book/read/sheet/AiCastDialogSheet.kt:325 | title |
| ui/book/read/sheet/AiCastDialogSheet.kt:861 | stringResource(R.string.ai_select_model) |
| ui/book/read/sheet/AiRewritePresetConfigSheet.kt:43 | stringResource(R.string.ai_rewrite_presets) |
| ui/book/read/sheet/AiTextCleanSheet.kt:42 | stringResource(R.string.ai_text_clean) |
| ui/book/read/sheet/AiTextRewriteSheet.kt:63 | stringResource(R.string.ai_text_rewrite) |
| ui/book/read/sheet/AutoReadSheet.kt:45 | stringResource(R.string.auto_page_speed) |
| ui/book/read/sheet/BgmSceneTableSheet.kt:89 | stringResource(R.string.cast_bgm_scene_table) |
| ui/book/read/sheet/BgTextConfigSheet.kt:87 | styleName |
| ui/book/read/sheet/ChangeChapterSourceSheet.kt:65 | if (state.showToc) state.selectedSourceName else stringResource(R.string.chapter_change_source) |
| ui/book/read/sheet/ChapterSummarySheet.kt:40 | state.chapterTitle.ifBlank { |
| ui/book/read/sheet/ContentEditSheet.kt:102 | stringResource(R.string.edit_chapter) |
| ui/book/read/sheet/ContentProcessesSheet.kt:54 | stringResource(R.string.content_processes) |
| ui/book/read/sheet/EffectiveReplacesSheet.kt:67 | stringResource(R.string.effective_replaces) |
| ui/book/read/sheet/EyeProtectionConfigSheet.kt:49 | stringResource(R.string.eye_protection) |
| ui/book/read/sheet/FloatingBarIconConfigSheet.kt:104 | title |
| ui/book/read/sheet/HighlightRuleConfigSheet.kt:127 | stringResource(R.string.highlight_rule_config) |
| ui/book/read/sheet/HighlightRuleEditSheet.kt:327 | title ?: stringResource(titleRes) |
| ui/book/read/sheet/HighlightRuleEditSheet.kt:1235 | stringResource(R.string.nine_patch_editor) |
| ui/book/read/sheet/MarkingSheet.kt:122 | selection?.bookText?.takeIf { it.isNotBlank() } ?: editingAnchorText |
| ui/book/read/sheet/MoreConfigSheet.kt:46 | stringResource(R.string.more_setting) |
| ui/book/read/sheet/PhotoSheet.kt:38 | stringResource(R.string.photo) |
| ui/book/read/sheet/ReadAloudConfigContent.kt:599 | title |
| ui/book/read/sheet/ReaderAudioDownloadSheet.kt:113 | stringResource(R.string.read_aloud_audio_download_entry) |
| ui/book/read/sheet/ReaderBookSheet.kt:256 | 未传 title |
| ui/book/read/sheet/ReaderMoreActionsSheet.kt:95 | 未传 title |
| ui/book/read/sheet/ShadowSetSheet.kt:42 | stringResource(R.string.text_shadow_set) |
| ui/book/read/sheet/TextProcessingSheet.kt:132 | 未传 title |
| ui/book/read/sheet/TextSelectMenuConfigSheet.kt:125 | stringResource(R.string.edit_select_menu) |
| ui/book/read/sheet/UnderlineConfigSheet.kt:50 | stringResource(R.string.text_underline) |

其中 ui/book/read/ReadBookScreen.kt:714 1 处，ui/book/read/sheet/ 目录 29 处（27 个文件，AiCastDialogSheet.kt 与 HighlightRuleEditSheet.kt 各 2 处）。

### 9.2.3 `ui/book/read/sheet/` 目录清单（46 个文件，17591 行）

| 文件名 | 行数 | 是否调用 AppModalBottomSheet |
| --- | --- | --- |
| AiCastDialogSheet.kt | 1281 | 是（2处） |
| AiRewritePresetConfigSheet.kt | 209 | 是（1处） |
| AiTextCleanSheet.kt | 221 | 是（1处） |
| AiTextRewriteSheet.kt | 462 | 是（1处） |
| AutoReadSheet.kt | 174 | 是（1处） |
| BgTextConfigSheet.kt | 312 | 是（1处） |
| BgmSceneSheet.kt | 337 | 否 |
| BgmSceneTableSheet.kt | 356 | 是（1处） |
| CastSheetCard.kt | 229 | 否 |
| ChangeChapterSourceSheet.kt | 339 | 是（1处） |
| ChapterSummarySheet.kt | 138 | 是（1处） |
| CharsetConfigSheet.kt | 80 | 否 |
| ClickActionConfigSheet.kt | 231 | 否 |
| ContentEditSheet.kt | 206 | 是（1处） |
| ContentProcessesSheet.kt | 271 | 是（1处） |
| CustomTipTarget.kt | 59 | 否 |
| DownloadSheet.kt | 83 | 否 |
| EffectiveReplacesSheet.kt | 169 | 是（1处） |
| EyeProtectionConfigSheet.kt | 134 | 是（1处） |
| FloatingBarIconConfigSheet.kt | 151 | 是（1处） |
| GlobalThemePage.kt | 563 | 否 |
| HighlightRuleConfigSheet.kt | 295 | 是（1处） |
| HighlightRuleEditSheet.kt | 1460 | 是（2处） |
| MarkingSheet.kt | 470 | 是（1处） |
| MoreConfigSheet.kt | 467 | 是（1处） |
| PageAnimConfigSheet.kt | 49 | 否 |
| PageKeyConfigSheet.kt | 148 | 否 |
| PhotoSheet.kt | 106 | 是（1处） |
| ReadAloudCastSheet.kt | 326 | 否 |
| ReadAloudConfigContent.kt | 620 | 是（1处） |
| ReadAloudConfigUiMapping.kt | 38 | 否 |
| ReadAloudScreen.kt | 251 | 否 |
| ReadStyleSheet.kt | 152 | 否 |
| ReaderAudioDownloadSheet.kt | 425 | 是（1处） |
| ReaderBookSheet.kt | 1434 | 是（1处） |
| ReaderMoreActionsSheet.kt | 474 | 是（1处） |
| ShadowSetSheet.kt | 107 | 是（1处） |
| SimulatedReadingSheet.kt | 127 | 否 |
| SystemMenuPage.kt | 906 | 否 |
| TextProcessingSheet.kt | 603 | 是（1处） |
| TextSelectMenuConfigSheet.kt | 461 | 是（1处） |
| ThemeListContent.kt | 883 | 否 |
| ToolButtonConfigSheet.kt | 23 | 否 |
| TypographyPage.kt | 346 | 否 |
| TypographyTabs.kt | 1251 | 否 |
| UnderlineConfigSheet.kt | 164 | 是（1处） |

参照值「46 个文件、17545 行」与本次 46 个文件、17591 行差异为行数 +46。

### 9.2.4 一个面板的完整范例：`ui/book/read/sheet/PhotoSheet.kt`（106 行）

挑选理由：它是 sheet/ 目录内调用了 AppModalBottomSheet 的文件中行数最少的一个（106 行；次少为 ShadowSetSheet.kt 107 行、UnderlineConfigSheet.kt 164 行），便于一次看全「声明 → 内容 → 关闭」的形态。全文：

```
1	package io.legado.app.ui.book.read.sheet
2	
3	import android.graphics.Bitmap
4	import android.graphics.drawable.BitmapDrawable
5	import androidx.compose.foundation.layout.fillMaxSize
6	import androidx.compose.foundation.layout.padding
7	import androidx.compose.runtime.Composable
8	import androidx.compose.ui.Modifier
9	import androidx.compose.ui.platform.LocalContext
10	import androidx.compose.ui.res.stringResource
11	import androidx.compose.ui.unit.dp
12	import androidx.compose.ui.viewinterop.AndroidView
13	import com.bumptech.glide.load.engine.DiskCacheStrategy
14	import com.bumptech.glide.load.resource.bitmap.DownsampleStrategy
15	import com.bumptech.glide.request.RequestOptions
16	import io.legado.app.R
17	import io.legado.app.help.book.BookHelp
18	import io.legado.app.help.glide.ImageLoader
19	import io.legado.app.help.glide.OkHttpModelLoader
20	import io.legado.app.model.BookCover
21	import io.legado.app.model.ImageProvider
22	import io.legado.app.model.ReadBook
23	import io.legado.app.ui.widget.components.modalBottomSheet.AppModalBottomSheet
24	import io.legado.app.ui.widget.image.PhotoView
25	import io.legado.app.utils.ImageSaveUtils.saveImageToGallery
26	import io.legado.app.utils.toastOnUi
27	import java.io.ByteArrayOutputStream
28	
29	@Composable
30	fun PhotoSheet(
31	    show: Boolean,
32	    src: String,
33	    sourceOrigin: String? = null,
34	    onDismissRequest: () -> Unit,
35	) {
36	    val context = LocalContext.current
37	
38	    AppModalBottomSheet(
39	        show = show,
40	        onDismissRequest = onDismissRequest,
41	        title = stringResource(R.string.photo),
42	    ) {
43	        AndroidView(
44	            factory = { ctx ->
45	                PhotoView(ctx).apply {
46	                    // Try to load from ImageProvider first
47	                    val bitmap = ImageProvider.get(src)
48	                    if (bitmap != null) {
49	                        setImageBitmap(bitmap)
50	                    } else {
51	                        // Try to load from local file
52	                        val file = ReadBook.book?.let { book ->
53	                            BookHelp.getImage(book, src)
54	                        }
55	                        if (file?.exists() == true) {
56	                            ImageLoader.load(ctx, file)
57	                                .error(R.drawable.image_loading_error)
58	                                .dontTransform()
59	                                .downsample(DownsampleStrategy.NONE)
60	                                .diskCacheStrategy(DiskCacheStrategy.NONE)
61	                                .into(this)
62	                        } else {
63	                            // Load from URL
64	                            val request = ImageLoader.load(ctx, src).apply {
65	                                sourceOrigin?.let { origin ->
66	                                    apply(
67	                                        RequestOptions().set(
68	                                            OkHttpModelLoader.sourceOriginOption,
69	                                            origin
70	                                        )
71	                                    )
72	                                }
73	                            }
74	                            request.error(BookCover.defaultDrawable)
75	                                .dontTransform()
76	                                .downsample(DownsampleStrategy.NONE)
77	                                .into(this)
78	                        }
79	                    }
80	
81	                    // Long press to save
82	                    setOnLongClickListener {
83	                        val drawable = drawable
84	                        val bmp = (drawable as? BitmapDrawable)?.bitmap
85	                        if (bmp != null) {
86	                            val byteArray = ByteArrayOutputStream().use { stream ->
87	                                bmp.compress(Bitmap.CompressFormat.JPEG, 100, stream)
88	                                stream.toByteArray()
89	                            }
90	                            val success = saveImageToGallery(context, byteArray)
91	                            context.toastOnUi(
92	                                if (success) context.getString(R.string.save_success)
93	                                else "保存失败"
94	                            )
95	                        }
96	                        true
97	                    }
98	                }
99	            },
100	            modifier = Modifier
101	                .fillMaxSize()
102	                .padding(vertical = 8.dp),
103	        )
104	    }
105	}
106	
```

该文件在 ui/book/read/sheet/PhotoSheet.kt:38 调用 AppModalBottomSheet，banner 标题经 `stringResource(...)` 传入（:41-:43 附近），关闭经 `onDismissRequest = onDismiss`（:44 附近），内容为一个 `PhotoPicker` 类网格（:50 起）。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
PYTHONIOENCODING=utf-8 python -c "<9.2.1 目录分组脚本>"
grep -rn 'AppModalBottomSheet(' --include=*.kt ui/book/read/
ls -l ui/book/read/sheet/
wc -l ui/book/read/sheet/*.kt
cat ui/book/read/sheet/PhotoSheet.kt
```

完整输出已贴入 9.2.1-9.2.4。


## 第 10 项：主题包与备份里的形状字段

### 10.2.1 上游主题包导出字段与序列化/回落

`domain/model/settings/ThemeExportData.kt:39-:50` 的形状相关字段（含行号）：

| 字段名 | 类型 | 默认值 | 行号 |
| --- | --- | --- | --- |
| containerOpacity | Int | 100 | domain/model/settings/ThemeExportData.kt:39 |
| overrideBaseCardCornerRadius | Boolean | false | :40 |
| baseCardCornerRadius | Float | 16f | :41 |
| overrideBaseCardBorder | Boolean | false | :42 |
| baseCardBorderWidth | Float | 1f | :43 |
| baseCardBorderColor | Int | 0 | :44 |
| baseCardBorderColorNight | Int | 0 | :45 |
| disableSplicedColumnGroupCornerRadius | Boolean | false | :46 |
| enableItemDivider | Boolean | false | :47 |
| itemDividerWidth | Float | 1f | :48 |
| itemDividerLength | Float | 80f | :49 |
| itemDividerColor | Int | 0 | :50 |

导出：`data/repository/ThemePackageSettingsRepository.kt:10` 的 `exportCurrent(): ThemeExportData = ThemeExportData(` 逐字段写入（:50-:64 含十二形状键）；导入：`applyAndAwait(data)` 在 :147，`ThemeExportData.toPreferenceValues(): Map<String, Any?>` 在 :157，写入时用 `PreferKey.*` 键名并给出 data 字段值；`help/config/ThemeImportExport.kt:251-:255` 通过 `GSON.fromJson(root, ThemeExportData::class.java)` 反序列化，缺省字段回落到上述默认值。

```
45	        ),
46	        bookInfoAuthorSearchFallback = boolean(
47	            PreferKey.bookInfoAuthorSearchFallback,
48	            false,
49	        ),
50	        containerOpacity = int(PreferKey.containerOpacity, 100),
51	        overrideBaseCardCornerRadius = boolean(PreferKey.overrideBaseCardCornerRadius, false),
52	        baseCardCornerRadius = float(PreferKey.baseCardCornerRadius, 16f),
53	        overrideBaseCardBorder = boolean(PreferKey.overrideBaseCardBorder, false),
54	        baseCardBorderWidth = float(PreferKey.baseCardBorderWidth, 1f),
55	        baseCardBorderColor = int(PreferKey.baseCardBorderColor, 0),
56	        baseCardBorderColorNight = int(PreferKey.baseCardBorderColorNight, 0),
57	        disableSplicedColumnGroupCornerRadius = boolean(
58	            PreferKey.disableSplicedColumnGroupCornerRadius,
59	            false,
60	        ),
61	        enableItemDivider = boolean(PreferKey.enableItemDivider, false),
62	        itemDividerWidth = float(PreferKey.itemDividerWidth, 1f),
63	        itemDividerLength = float(PreferKey.itemDividerLength, 80f),
64	        itemDividerColor = int(PreferKey.itemDividerColor, 0),
65	        enableBlur = boolean(PreferKey.enableBlur, false),
66	        enableProgressiveBlur = boolean(PreferKey.enableProgressiveBlur, false),
```

### 10.2.2 上游备份中的形状字段

`grep -rn 'baseCardCornerRadius|overrideBaseCardCornerRadius|enableItemDivider|itemDividerWidth' --include=*.kt help/storage/` 输出：零命中。`help/storage/Backup.kt` 内形状键未以字面量出现。

### 10.2.3 上游 config.xml 写出机制

`help/storage/Backup.kt:258-:260`：`val configMap = AppConfigStore.preferences.asMap().mapKeys { it.key.name }.toMutableMap()`，即对偏好做全量遍历；:282-:303 的 `configMap.forEach { (key, value) -> ... }` 逐个写出，过滤条件为 `key !in setOf(PreferKey.saveTabPosition, PreferKey.showBrightnessView, PreferKey.brightnessVwPos)` 与 `BackupConfig.keyIsNotIgnore(key, true)`（:284-:290），白名单外没有形状键的字面量。源码：

```
258	        val configMap = AppConfigStore.preferences.asMap()
259	            .mapKeys { it.key.name }
260	            .toMutableMap()
261	        if (PreferKey.bookshelfSelectedGroupId !in configMap) {
262	            (configMap[PreferKey.saveTabPosition] as? Long)?.let {
263	                configMap[PreferKey.bookshelfSelectedGroupId] = it
264	            }
265	        }
266	        if (PreferKey.readBrightnessMode !in configMap) {
267	            when (val legacy = configMap[PreferKey.showBrightnessView]) {
268	                is String -> configMap[PreferKey.readBrightnessMode] = legacy
269	                is Boolean -> configMap[PreferKey.readBrightnessMode] = if (legacy) "1" else "0"
270	            }
271	        }
272	        if (PreferKey.readBrightnessControlPosition !in configMap) {
273	            when (val legacy = configMap[PreferKey.brightnessVwPos]) {
274	                is String -> configMap[PreferKey.readBrightnessControlPosition] = legacy
275	                is Boolean -> configMap[PreferKey.readBrightnessControlPosition] =
276	                    if (legacy) "1" else "0"
277	            }
278	        }
279	        val xmlBuilder = StringBuilder()
280	        xmlBuilder.append("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n")
281	        xmlBuilder.append("<map>\n")
282	        configMap.forEach { (key, value) ->
283	            // 这些旧键在其他 Legado 变体中有不同类型或含义，备份只导出独立键。
284	            if (key !in setOf(
285	                    PreferKey.saveTabPosition,
286	                    PreferKey.showBrightnessView,
287	                    PreferKey.brightnessVwPos
288	                )
289	                && BackupConfig.keyIsNotIgnore(key, true)
290	            ) {
291	                val finalValue = if (key == PreferKey.webDavPassword) {
292	                    aes.runCatching { encryptBase64(value.toString()) }.getOrDefault(value.toString())
293	                } else value
294	
295	                when (finalValue) {
296	                    is String -> xmlBuilder.append("    <string name=\"$key\">${finalValue.replace("&", "&amp;").replace("<", "&lt;")}</string>\n")
297	                    is Int -> xmlBuilder.append("    <int name=\"$key\" value=\"$finalValue\" />\n")
298	                    is Long -> xmlBuilder.append("    <long name=\"$key\" value=\"$finalValue\" />\n")
299	                    is Float -> xmlBuilder.append("    <float name=\"$key\" value=\"$finalValue\" />\n")
300	                    is Boolean -> xmlBuilder.append("    <boolean name=\"$key\" value=\"$finalValue\" />\n")
301	                }
302	            }
303	        }
304	        xmlBuilder.append("</map>")
305	        FileUtils.createFileIfNotExist(backupPath + File.separator + "config.xml")
306	            .writeText(xmlBuilder.toString())
```

### 10.2.4 本地备份 `BackupRepository.ets` 三段命中

```
data/BackupRepository.ets:483|['showStatusBar', 'boolean'], ['swipeAnimation', 'boolean'], ['disableSplicedColumnGroupCornerRadius', 'boolean'],
data/BackupRepository.ets:484|['overrideBaseCardCornerRadius', 'boolean'], ['overrideBaseCardBorder', 'boolean'], ['enableItemDivider', 'boolean'],
data/BackupRepository.ets:495|['titleBarIconPosition', 'int'], ['containerOpacity', 'int'], ['backgroundImageBlurring', 'int'],
data/BackupRepository.ets:499|['itemDividerColor', 'color'], ['readMenuLensRadius', 'float'], ['bottomBarLensRadius', 'float'],
data/BackupRepository.ets:500|['baseCardCornerRadius', 'float'], ['baseCardBorderWidth', 'float'], ['itemDividerWidth', 'float'],
data/BackupRepository.ets:501|['itemDividerLength', 'float'], ['titleBarMode', 'string'], ['readMenuPaletteStyle', 'string'],
data/BackupRepository.ets:538|'composeEngine', 'customContrast', 'customMode', 'useMiuixMonet', 'containerOpacity',
```

三段性质：

- :483-:484 与 :495-:501 位于 `private static readonly missingPreferenceTypes: Map<string, string>`（data/BackupRepository.ets:475），是「键 → 写出类型」声明表，注释在 :468-:473（`键集口径：四个 settings store 的 store.get/store.put 字面量键 ∩ PreferKey 去重值 ∖ 已知写出 105 键 ∖ alwaysIgnoredPreferenceKeys`）。
- :538 位于 `preferenceKeysByCategory` 的 `themeConfig` 分组（data/BackupRepository.ets:534 起），是备份分类选择时的键清单；:538 只含 `containerOpacity`，其余形状键不在该分组清单内。
- :3192-:3211 与 :3364-:3413 使用 `excludedKeys`/`ignoredCategories` 过滤 config.xml 行，形状键出现与否取决于传入的 ignored 分类。

### 10.2.5 本地主题包 `ThemePackageRepository.ets` 形状字段

```
data/ThemePackageRepository.ets:64|containerOpacity: number;
data/ThemePackageRepository.ets:65|overrideBaseCardCornerRadius: boolean;
data/ThemePackageRepository.ets:66|baseCardCornerRadius: number;
data/ThemePackageRepository.ets:67|overrideBaseCardBorder: boolean;
data/ThemePackageRepository.ets:68|baseCardBorderWidth: number;
data/ThemePackageRepository.ets:69|baseCardBorderColor: number;
data/ThemePackageRepository.ets:70|baseCardBorderColorNight: number;
data/ThemePackageRepository.ets:71|disableSplicedColumnGroupCornerRadius: boolean;
data/ThemePackageRepository.ets:72|enableItemDivider: boolean;
data/ThemePackageRepository.ets:73|itemDividerWidth: number;
data/ThemePackageRepository.ets:74|itemDividerLength: number;
data/ThemePackageRepository.ets:75|itemDividerColor: number;
data/ThemePackageRepository.ets:183|containerOpacity: 100,
data/ThemePackageRepository.ets:184|overrideBaseCardCornerRadius: false,
data/ThemePackageRepository.ets:185|baseCardCornerRadius: 16,
data/ThemePackageRepository.ets:186|overrideBaseCardBorder: false,
data/ThemePackageRepository.ets:187|baseCardBorderWidth: 1,
data/ThemePackageRepository.ets:188|baseCardBorderColor: 0,
data/ThemePackageRepository.ets:189|baseCardBorderColorNight: 0,
data/ThemePackageRepository.ets:190|disableSplicedColumnGroupCornerRadius: false,
data/ThemePackageRepository.ets:191|enableItemDivider: false,
data/ThemePackageRepository.ets:192|itemDividerWidth: 1,
data/ThemePackageRepository.ets:193|itemDividerLength: 80,
data/ThemePackageRepository.ets:194|itemDividerColor: 0,
data/ThemePackageRepository.ets:301|config.containerOpacity = snapshot.containerOpacity;
data/ThemePackageRepository.ets:302|config.overrideBaseCardCornerRadius = snapshot.overrideBaseCardCornerRadius;
data/ThemePackageRepository.ets:303|config.baseCardCornerRadius = snapshot.baseCardCornerRadius;
data/ThemePackageRepository.ets:304|config.overrideBaseCardBorder = snapshot.overrideBaseCardBorder;
data/ThemePackageRepository.ets:305|config.baseCardBorderWidth = snapshot.baseCardBorderWidth;
data/ThemePackageRepository.ets:306|config.baseCardBorderColor = colorToArgbInt(snapshot.baseCardBorderColorDay);
data/ThemePackageRepository.ets:307|config.baseCardBorderColorNight = colorToArgbInt(snapshot.baseCardBorderColorNight);
data/ThemePackageRepository.ets:308|config.disableSplicedColumnGroupCornerRadius = snapshot.disableSplicedColumnGroupCornerRadius;
data/ThemePackageRepository.ets:309|config.enableItemDivider = snapshot.enableItemDivider;
data/ThemePackageRepository.ets:310|config.itemDividerWidth = snapshot.itemDividerWidth;
data/ThemePackageRepository.ets:311|config.itemDividerLength = snapshot.itemDividerLength;
data/ThemePackageRepository.ets:312|config.itemDividerColor = colorToArgbInt(snapshot.itemDividerColor);
data/ThemePackageRepository.ets:366|containerOpacity: number;
data/ThemePackageRepository.ets:367|overrideBaseCardCornerRadius: boolean;
data/ThemePackageRepository.ets:368|baseCardCornerRadius: number;
data/ThemePackageRepository.ets:369|overrideBaseCardBorder: boolean;
data/ThemePackageRepository.ets:370|baseCardBorderWidth: number;
data/ThemePackageRepository.ets:371|baseCardBorderColorDay: string;
data/ThemePackageRepository.ets:372|baseCardBorderColorNight: string;
data/ThemePackageRepository.ets:373|disableSplicedColumnGroupCornerRadius: boolean;
data/ThemePackageRepository.ets:374|enableItemDivider: boolean;
data/ThemePackageRepository.ets:375|itemDividerWidth: number;
data/ThemePackageRepository.ets:376|itemDividerLength: number;
data/ThemePackageRepository.ets:377|itemDividerColor: string;
data/ThemePackageRepository.ets:450|containerOpacity: source.containerOpacity,
data/ThemePackageRepository.ets:451|overrideBaseCardCornerRadius: source.overrideBaseCardCornerRadius === true,
data/ThemePackageRepository.ets:452|baseCardCornerRadius: source.baseCardCornerRadius,
data/ThemePackageRepository.ets:453|overrideBaseCardBorder: source.overrideBaseCardBorder === true,
data/ThemePackageRepository.ets:454|baseCardBorderWidth: source.baseCardBorderWidth,
data/ThemePackageRepository.ets:455|baseCardBorderColorDay: colorFromArgbInt(source.baseCardBorderColor),
data/ThemePackageRepository.ets:456|baseCardBorderColorNight: colorFromArgbInt(source.baseCardBorderColorNight),
data/ThemePackageRepository.ets:457|disableSplicedColumnGroupCornerRadius: source.disableSplicedColumnGroupCornerRadius === true,
data/ThemePackageRepository.ets:458|enableItemDivider: source.enableItemDivider === true,
data/ThemePackageRepository.ets:459|itemDividerWidth: source.itemDividerWidth,
data/ThemePackageRepository.ets:460|itemDividerLength: source.itemDividerLength,
data/ThemePackageRepository.ets:461|itemDividerColor: colorFromArgbInt(source.itemDividerColor),
data/ThemePackageRepository.ets:529|containerOpacity: readNumber('containerOpacity', base.containerOpacity),
data/ThemePackageRepository.ets:530|overrideBaseCardCornerRadius: readBoolean('overrideBaseCardCornerRadius', base.overrideBaseCardCornerRadius),
data/ThemePackageRepository.ets:531|baseCardCornerRadius: readNumber('baseCardCornerRadius', base.baseCardCornerRadius),
data/ThemePackageRepository.ets:532|overrideBaseCardBorder: readBoolean('overrideBaseCardBorder', base.overrideBaseCardBorder),
data/ThemePackageRepository.ets:533|baseCardBorderWidth: readNumber('baseCardBorderWidth', base.baseCardBorderWidth),
data/ThemePackageRepository.ets:534|baseCardBorderColor: readNumber('baseCardBorderColor', base.baseCardBorderColor),
data/ThemePackageRepository.ets:535|baseCardBorderColorNight: readNumber('baseCardBorderColorNight', base.baseCardBorderColorNight),
data/ThemePackageRepository.ets:536|disableSplicedColumnGroupCornerRadius: readBoolean('disableSplicedColumnGroupCornerRadius',
data/ThemePackageRepository.ets:537|base.disableSplicedColumnGroupCornerRadius),
data/ThemePackageRepository.ets:538|enableItemDivider: readBoolean('enableItemDivider', base.enableItemDivider),
data/ThemePackageRepository.ets:539|itemDividerWidth: readNumber('itemDividerWidth', base.itemDividerWidth),
data/ThemePackageRepository.ets:540|itemDividerLength: readNumber('itemDividerLength', base.itemDividerLength),
data/ThemePackageRepository.ets:541|itemDividerColor: readNumber('itemDividerColor', base.itemDividerColor),
```

- 接口字段：data/ThemePackageRepository.ets:64-:75（12 个形状键，Int/number 类型）。
- 默认值对象：:183-:194（containerOpacity 100、overrideBaseCardCornerRadius false、baseCardCornerRadius 16、overrideBaseCardBorder false、baseCardBorderWidth 1、baseCardBorderColor 0、baseCardBorderColorNight 0、disableSplicedColumnGroupCornerRadius false、enableItemDivider false、itemDividerWidth 1、itemDividerLength 80、itemDividerColor 0）。
- 写入主题包：:301-:312（颜色经 `colorToArgbInt` 转 int）；从包回填：:450-:461（`colorFromArgbInt`）；从存储读取：:529-:541（`readNumber`/`readBoolean` 带默认值）。

### 10.2.6 上下游偏好键名一致性

| 上游偏好键（PreferKey.kt） | 本地备份/主题包键 | 是否一致 |
| --- | --- | --- |
| containerOpacity (constant/PreferKey.kt:228) | containerOpacity (data/BackupRepository.ets:495、data/ThemePackageRepository.ets:64) | 一致 |
| overrideBaseCardCornerRadius (:229) | overrideBaseCardCornerRadius (data/BackupRepository.ets:484、data/ThemePackageRepository.ets:65) | 一致 |
| baseCardCornerRadius (:230) | baseCardCornerRadius (data/BackupRepository.ets:500、data/ThemePackageRepository.ets:66) | 一致 |
| overrideBaseCardBorder (:231) | overrideBaseCardBorder (data/BackupRepository.ets:484、data/ThemePackageRepository.ets:67) | 一致 |
| baseCardBorderWidth (:232) | baseCardBorderWidth (data/BackupRepository.ets:500、data/ThemePackageRepository.ets:68) | 一致 |
| baseCardBorderColor (:233) | baseCardBorderColor (data/ThemePackageRepository.ets:69)；data/BackupRepository.ets 零命中 | 不一致（上游有，本地备份零命中） |
| baseCardBorderColorNight (:234) | baseCardBorderColorNight (data/BackupRepository.ets:498、data/ThemePackageRepository.ets:70) | 一致 |
| disableSplicedColumnGroupCornerRadius (:235) | disableSplicedColumnGroupCornerRadius (data/BackupRepository.ets:483、data/ThemePackageRepository.ets:71) | 一致 |
| enableItemDivider (:269) | enableItemDivider (data/BackupRepository.ets:484、data/ThemePackageRepository.ets:72) | 一致 |
| itemDividerWidth (:277) | itemDividerWidth (data/BackupRepository.ets:500、data/ThemePackageRepository.ets:73) | 一致 |
| itemDividerLength (:278) | itemDividerLength (data/BackupRepository.ets:501、data/ThemePackageRepository.ets:74) | 一致 |
| itemDividerColor (:279) | itemDividerColor (data/BackupRepository.ets:499、data/ThemePackageRepository.ets:75) | 一致 |

上游 `PreferKey.kt` 的十二键行号取自第 2 项复算：:228/:229/:230/:231/:232/:233/:234/:235/:269/:277/:278/:279。

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
cat domain/model/settings/ThemeExportData.kt
grep -rn 'ThemeExportData' --include=*.kt .
grep -rn 'baseCardCornerRadius|overrideBaseCardCornerRadius|enableItemDivider|itemDividerWidth' --include=*.kt help/storage/
sed -n '258,306p' help/storage/Backup.kt
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -n 'disableSplicedColumnGroupCornerRadius|overrideBaseCardCornerRadius|baseCardCornerRadius|overrideBaseCardBorder|baseCardBorderWidth|enableItemDivider|itemDividerWidth|itemDividerLength|itemDividerColor|containerOpacity' data/BackupRepository.ets
grep -n 'containerOpacity|baseCardCornerRadius|itemDivider' data/ThemePackageRepository.ets
```

完整输出已贴入 10.2.1-10.2.6。


## 第 11 项：面板高度做不做得成 —— 已有的探针证据

### 11.2.1 本地那句注释的原文与上下文

`grep -rn '探针实证|内容自适应|固定百分比' --include=*.ets entry/src/main/ets/` 在 entry/src/main/ets/ 内命中 10 行，其中与面板高度直接相关的是：

```
entry/src/main/ets/pages/ReaderSettingsPage.ets:830|// 上游高度由内容驱动、切页时弹簧过渡；本地高度是 settingsSheetHeight() 的固定百分比，
entry/src/main/ets/pages/ReaderSettingsPage.ets:2558|// 本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比），
```

上下文（pages/ReaderSettingsPage.ets:2555-:2566）逐字：

```
2555	  private settingsSheetHeight(): string {
2556	    // 上游 AppModalBottomSheet.kt:134-137 的高度上限是容器高的 0.8，:165 再 heightIn(max = maxHeight)；
2557	    // 内容高度由 rememberPagerAnimatedHeight（PagerHeight.kt:30）按页内容实测值插值驱动。
2558	    // 本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比），
2559	    // 所以按上游口径把三档收敛成「上限 80%」+ 全局页更矮一点，并靠 Swiper 的 200ms 过渡让切页不硬跳。
2560	    if (this.selectedSettingsTab >= 2) { return '80%'; }
2561	    return this.selectedSettingsTab === 0 ? '62%' : '68%';
2562	  }
```

另一处上下文 pages/ReaderSettingsPage.ets:830-:832 逐字：

```
830	        // 上游高度由内容驱动、切页时弹簧过渡；本地高度是 settingsSheetHeight() 的固定百分比，
831	        // 这里只能给属性变化一个 200ms 过渡，做不出「内容多高面板就多高」。
832	        .animation({ duration: 200, curve: Curve.EaseOut })
```

### 11.2.2 探针工程痕迹

`grep -rln '探针|Probe|probe' --include=*.ets entry/src/main/ets/ | head -20` 输出 11 行，逐行：

```
entry/src/main/ets/bookSource/WebBookService.ets:2|// 对应上游 model/webBook/WebBook.kt（510 行）。链路范式来自 P0-ter 探针（已上机验证）。
entry/src/main/ets/data/BackupRepository.ets:1748|const probe: Object = JSON.parse(voicesTrimmed);
entry/src/main/ets/data/BackupRepository.ets:1749|wellFormed = probe !== null;
entry/src/main/ets/data/BackupRepository.ets:3711|try { if (fileIo.lstatSync(path).isDirectory()) { return; } } catch (probeError) { console.error(...) }
entry/src/main/ets/pages/Index.ets:5881|* 目录实际能不能被应用写入：在目录下开一个探针文件再删掉。
entry/src/main/ets/pages/Index.ets:5888|const probePath = ...legado-probe-...txt...
entry/src/main/ets/pages/Index.ets:5890|const probe = fileIo.openSync(probePath,
entry/src/main/ets/pages/Index.ets:5893|fileIo.writeSync(probe.fd, 'probe');
entry/src/main/ets/pages/Index.ets:5895|fileIo.closeSync(probe);
entry/src/main/ets/pages/Index.ets:5897|fileIo.unlinkSync(probePath);
entry/src/main/ets/pages/ReaderPage.ets:2564|// 探针已在分页模式验证：不崩、不串章、换章前邻章页已就绪。
entry/src/main/ets/pages/ReaderSettingsPage.ets:2558|// 本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比），
```

上述 11 行里除 pages/ReaderSettingsPage.ets:2558 外，其余 10 行描述的是别的探针（文件写入、文本分页、书源链路）。面板高度探针的页面代码本地零命中；只剩注释。

### 11.2.3 `docs/KNOWN-ISSUES.md` 相关条目

```
docs/KNOWN-ISSUES.md:1316|**KI-THEME4 形状设置只有设置类页面跟随，阅读域完全不读；面板没有公共容器，高度/圆角/遮罩各写各的** —— 状态：**未修**。
docs/KNOWN-ISSUES.md:1416|源码注释自陈：「本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比）」。宽度同样写死：`settingsSheetWidth()`（`:2557-2559`）= `selectedSettingsTab === 3 ? '100%' : '88%'`。另有三处：`ReaderPage.ets:4786 height('62%')`、`:8643 height('52%')`、`:8833 height('76%') width('92%')`；`ReaderSettingsPage.ets:3311 height('86%') width('88%')`、`:3549 height('62%')`、`:3773 height('62%')`。
docs/KNOWN-ISSUES.md:1447|**面板这块要先探针再动手**：ArkUI 上「内容自适应高度 + 上限 80%」是否成立，本地源码注释已经写了「探针实证做不到」，但那次探针只测了固定百分比面板换成两行文字后高度不变 —— 还没测过用 `bindSheet` 的 `detents` 或 `SheetSize.FIT_CONTENT` 能不能做到。不确认这一点就动 5 个弹层，等于赌。
docs/KNOWN-ISSUES.md:1545|关联：KI-THEME2（M3 色位缺口）、KI-THEME3（菜单取色链）、KI-THEME4（形状与面板）、[`docs/parity/ZIP-THEME.md`](../../../../ZIP-THEME.md)、[`docs/FEATURES.md`](../../../../../FEATURES.md) 5.2。
```

其中 KI-THEME4 原文摘录（docs/KNOWN-ISSUES.md:1314-:1449）：

```
1314	## 形状与面板：令牌有但阅读域不读，面板没有公共容器（r354 盘点）
1316	**KI-THEME4 形状设置只有设置类页面跟随，阅读域完全不读；面板没有公共容器，高度/圆角/遮罩各写各的** —— 状态：**未修**。
1318	颜色之外还有两层差距，性质完全不同：形状是「令牌层齐备、消费面缺失」，面板是「压根没有抽象层」。
1394	上游 **30 处** `AppModalBottomSheet(` 全走同一个容器（`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt`），关键三条：
1398	| 高度 | `animateContentSize = true`（`:60` 默认）+ `heightIn(max = 容器高 × 0.8f)`（`:134-137`/`:165`）→ 内容多高面板多高 | 写死百分比 |
1400	| 抓手 | `BottomSheetDefaults.DragHandle`（`:150`），颜色 `onSurfaceVariant`（`:64`） | 尺寸对、颜色分两派 |
1416	源码注释自陈：「本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比）」。宽度同样写死：`settingsSheetWidth()`（`:2557-2559`）= `selectedSettingsTab === 3 ? '100%' : '88%'`。另有三处：`ReaderPage.ets:4786 height('62%')`、`:8643 height('52%')`、`:8833 height('76%') width('92%')`；`ReaderSettingsPage.ets:3311 height('86%') width('88%')`、`:3549 height('62%')`、`:3773 height('62%')`。
1447	**面板这块要先探针再动手**：ArkUI 上「内容自适应高度 + 上限 80%」是否成立，本地源码注释已经写了「探针实证做不到」，但那次探针只测了固定百分比面板换成两行文字后高度不变 —— 还没测过用 `bindSheet` 的 `detents` 或 `SheetSize.FIT_CONTENT` 能不能做到。不确认这一点就动 5 个弹层，等于赌。
```

说明：本节引用的文档原文里含「未修」「没测过」等表述，均为 docs/KNOWN-ISSUES.md 的原文逐字摘录，不是本取证产出的判定。

### 11.2.4 `docs/ARCHITECTURE.md` / `docs/GLOSSARY.md` / `docs/FEATURES.md`

- `docs/ARCHITECTURE.md`：`grep -n '面板|BottomSheet|形状|圆角'` 命中 1 行（docs/ARCHITECTURE.md:83），内容是 `@AnimatableExtend` / `AnimatableArithmetic<T>` 的形变能力叙述，未出现面板高度结论。原文见下。
- `docs/GLOSSARY.md`：命中 1 行（docs/GLOSSARY.md:81），是「弹层」词条定义。原文：`**弹层**：从页面浮出的临时界面层，包括底部面板、居中对话框与浮窗形态。Android 侧对应 *Sheet*.kt 与 *Dialog*.kt，基座为 AppModalBottomSheet。`
```
docs/ARCHITECTURE.md:83|**动效这条上 ArkUI 反而给得更多**，但没人用：上游要画非规则形状的连续形变（播放键的圆↔八瓣、下拉刷新的软爆裂、加载圈的 morph），只能靠 Compose 的 `RoundedPolygon` / 逐点插值自己算；ArkUI 提供了 `@AnimatableExtend` + `AnimatableArithmetic<T>`（`component/common.d.ts:1029` / `:1195`，均 `@since 10`），把「怎么在两个点集之间插值」交给业务实现四个方法（`plus`/`subtract`/`multiply`/`equals`），框架逐帧回调。r356 上机实测：驱动 `Polygon.points` 插值速率 **118.6–240 次/秒**，`springMotion` 下 `multiply` 仍被逐帧调用，128 顶点无卡顿。本仓 `grep AnimatableExtend` **0 命中**——能力在，一行没用（见[已知问题](../../../../../KNOWN-ISSUES.md)的 KI-THEME6）。
```

- `docs/FEATURES.md` 5.2 节范围：`grep -n '^### 5.2|^### 5.3' docs/FEATURES.md` 定位后，其中 :360-:367 是形状/面板段。原文逐字（含文档自己的结论表述，均为引用）：

```
360	**六、形状设置阅读域不读，面板没有公共容器**
364	- **形状：令牌齐备，阅读域不跟随。** 上游没有自定义 `Shapes`，形状由 `SplicedColumnGroup`（`ui/widget/components/SplicedColumnGroup.kt:50-54`，三档圆角 0 / `baseCardCornerRadius` / 16dp）加各组件就地写值决定。本地这块做得好：`data/ThemeCardStyle.ets` 字段齐全，`pages/Index.ets:3710-3727` 广播 10 个键，`themeCardRadius` 有 **12 个文件 40 处**消费，设置类页面全部跟随。但**九个阅读域文件对 `themeCardRadius` / `themeCardBorderWidth` / `themeDividerWidth` 全部 0 命中** —— 外观页把卡片圆角从 16 拖到 40，进阅读器一个角都不动。而阅读域自己把「卡片圆角」用了 18/20/22/24/26 五种值，`pages/ReaderSearchPage.ets` 一个文件里就出现五档。
365	- **面板：没有公共容器。** 上游 30 处面板全走 `AppModalBottomSheet`，高度由内容驱动（`animateContentSize` + `heightIn(max = 容器高 × 0.8f)`）、内边距固定 16、抓手与容器色统一。本地阅读域是 **5 个手写 `Stack({ alignContent: Alignment.Bottom })` 弹层**，全仓 19 处 `bindSheet(` 阅读域一处都没有。后果四条：高度写死百分比（`pages/ReaderSettingsPage.ets:2548-2555` 三档 62%/68%/80%，源码注释自陈「探针实证做不到内容自适应」）、遮罩 9 种值、内边距 7 种值、抓手尺寸对但颜色分两派（`pages/ReaderPage.ets:4758` 与 `:8575` 写死 `'#C5C6CD'`）。
367	三块性质不同、修法也不同：颜色要补数据（432 个色值），形状要接消费点（不新建抽象），面板要新建组件并迁 5 个弹层。**面板这块要先探针**——ArkUI 上「内容自适应高度 + 上限 80%」是否成立还没测过 `bindSheet` 的 `detents` / `SheetSize.FIT_CONTENT`，不确认就动 5 个弹层等于赌。完整量化与逐文件圆角清单见 [已知问题](../../../../../KNOWN-ISSUES.md) 的 KI-THEME4。
```

说明：以上 :364-:367 是 docs/FEATURES.md 原文逐字引用，含该文档自己的结论用语；本取证产出不据此下判断。

### 11.2.5 6 处 `SheetSize.FIT_CONTENT` 的实际表现有没有被记录

`grep -rn 'FIT_CONTENT' --include=*.ets entry/src/main/ets/ docs/ tmp/` 命中 12 行：9 行是代码配置（entry/src/main/ets/pages/AppTranslationSettingsPage.ets:126、BookInfoPage.ets:1120、BookshelfManagePage.ets:754、HomePage.ets:406、ProfileSubPages.ets:784/:2101/:4630/:5491、SubscriptionSubPages.ets:173）；3 行是 docs 讨论（docs/FEATURES.md:367、docs/KNOWN-ISSUES.md:1447、tmp3/batch-spec-full.md:1651）。命中行中没有任何一处记录 `FIT_CONTENT` 的实际运行效果（例如「在小内容上也占满屏」这类描述），该说法本地零命中。

### 11.2.6 上游 `animateContentSize` 的语义

上游调用：`androidx.compose.animation.animateContentSize` 导入于 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:3；使用于 :119 与 :167。上游源码仓库与本机 SDK 目录内均未找到 Compose Animation 的源码或 JSDoc（`find "D:/Program Files/Huawei/DevEco Studio/sdk" -iname '*animation*' -o -iname '*compose*'` 的输出是 C++ compose.h 与 ArkUI ComposeListItem 声明，无 Compose Multiplatform 的 animateContentSize 定义）。因此该 API 的官方 JSDoc 原文：未查到（见 11.2.7）。本项只记录本地源码中的调用形态：`.let { contentModifier -> if (animateContentSize) contentModifier.animateContentSize() else contentModifier }`（ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:166-:168）。

### 11.2.7 未查到清单（本项非空）

| 问题 | 查了什么命令 | 输出是什么 | 为什么没结论 |
| --- | --- | --- | --- |
| 那次面板高度探针的具体代码 | `grep -rln '探针|Probe|probe' --include=*.ets entry/src/main/ets/ | head -20` | 11 行，其中面板高度相关只 pages/ReaderSettingsPage.ets:2558 一句注释 | 探针页面已从本地源码删除，无从读到当时的写法 |
| 探针的实测数据（改内容后高度数值） | `grep -rn '固定百分比|面板高度' docs/ entry/` 与上述 grep | 只有注释与文档转述，无数值记录 | 本地没有留下测量记录 |
| `animateContentSize` 官方 JSDoc | `find "D:/Program Files/Huawei/DevEco Studio/sdk" -iname '*animation*' -o -iname '*compose*'`；`find /n/HarmonyProjects/legado-with-MD3 -iname '*Animation*sources*' -o -iname '*compose-animation*'` | SDK 输出 C++ compose.h 与 ArkUI ComposeListItem 声明；上游输出为空 | 本机没有 Compose Material3/Animation sources jar，声明文件也不是 Android SDK |
| `SheetSize.FIT_CONTENT` 在本地的真实面板上是否占满屏 | `grep -rn 'FIT_CONTENT' --include=*.ets entry/src/main/ets/ docs/ tmp/` | 12 行，全是配置或讨论，无效果记录 | 本任务限定静态取证、不跑设备；本地也没有相关注释 |
| M3 `BottomSheetDefaults.DragHandle` 默认宽/高/圆角数值 | `grep -rn 'DragHandle' /n/HarmonyProjects/legado-with-MD3` 与本项 find | 只有调用处，无定义 | 依赖库源码不在仓库内 |

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -rn '探针实证|内容自适应|固定百分比' --include=*.ets entry/src/main/ets/
grep -rln '探针|Probe|probe' --include=*.ets entry/src/main/ets/ | head -20
grep -n '面板|BottomSheet|自适应|SheetSize|KI-THEME4' docs/KNOWN-ISSUES.md
grep -n '面板|BottomSheet|形状|圆角' docs/ARCHITECTURE.md docs/GLOSSARY.md docs/FEATURES.md
grep -rn 'FIT_CONTENT' --include=*.ets entry/src/main/ets/ docs/ tmp/
```

完整输出已贴入 11.2.1-11.2.7。


## 第 12 项：文档引用是否站得住 + 未查到清单

### 12.2.1 逐条核实 `tmp/_shape_section.md` 的文件:行锚点

文件：`N:\HarmonyProjects\tmp\_shape_section.md`，139 行。用正则抽出 25 个 `路径:行` 锚点，逐条打开目标文件取该行原文（上游文件以 `app/src/main/java/io/legado/app/` 为前缀，本地以 `entry/src/main/ets/` 为前缀）：

```
ui/theme/ThemeComponents.kt:283|命中|shapes = Shapes()
ui/widget/components/menuItem/RoundDropdownMenu.kt:100|命中|shapes = Shapes()
ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:143|命中|shapes = Shapes()
ui/widget/components/SplicedColumnGroup.kt:50|命中|val cornerRadius = when {
ui/config/themeConfig/ThemeConfigScreen.kt:580|命中|)
domain/model/settings/ThemeSettings.kt:27|命中|val containerOpacity: Int = 100,
entry/src/main/ets/pages/Index.ets:3710|命中|* `@StorageProp` 组件重渲染——这正是「调滑块，全 App 卡片立刻变」需要的行为。
components/settings/UiSection.ets:44|命中|.backgroundColor(this.themeCardBackground.length > 0 ? ... )
pages/ReaderPage.ets:4754|命中|}.width('86%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
pages/ReaderSettingsPage.ets:3469|命中|rest.splice(insert < 0 ? rest.length : insert, 0, moved);
pages/ReaderSettingsPage.ets:2548|命中|（空行，正文起于 :2555）
components/UiTokens.ets:64|命中|export const RADIUS_INNER: number = 8;
components/settings/UiColorSheet.ets:122|命中|.borderRadius(RADIUS_INNER)
components/settings/UiInput.ets:83|命中|.borderRadius(RADIUS_INNER)
pages/BookInfoEditPage.ets:9|命中|import { SPACE_8, SPACE_12, SPACE_16, RADIUS_SHEET } ...
data/BackupRepository.ets:484|命中|['overrideBaseCardCornerRadius', 'boolean'], ...
```

另有 9 个裸文件名锚点（无目录前缀），逐条按同目录或上游 ui/ 前缀解析：

```
ReaderPage.ets:4786 → pages/ReaderPage.ets:4786|"this.moreActionConfigRow(config)"，与文档说的 height('62%') 不符（实际在 pages/ReaderPage.ets:4792）
ReaderSettingsPage.ets:3311 → pages/ReaderSettingsPage.ets:3311|"this.detailInfoSlot !== undefined"，与文档说的 height('86%') width('88%') 不符（实际在 :3318）
BgmSceneSheet.kt:119 → ui/book/read/sheet/BgmSceneSheet.kt:119|".background(LegadoTheme.colorScheme.scrim.copy(alpha = 0.42f * scrimAlpha))"，命中
ReadAloudCastSheet.kt:132 → ui/book/read/sheet/ReadAloudCastSheet.kt:132|同上 .background(...scrim...)，命中
SearchBookItem.kt:142 → 按 ui/widget/components/SearchBookItem.kt:142 查：文件不存在
ReadAloudConfigPanel.ets:121 → pages/ReadAloudConfigPanel.ets:121|".width(32).height(4)"，命中
ReaderAloudSettingsPage.ets:76 → pages/ReaderAloudSettingsPage.ets:76|".width(32).height(4)"，命中
ReaderPage.ets:4758 → pages/ReaderPage.ets:4758|"@Builder"，文档指的面板卡在 :4754
ReaderSettingsPage.ets:768 → pages/ReaderSettingsPage.ets:768|"}"，不是抓手行（抓手在 :774）
```

结论口径（只报事实）：25 个带路径锚点里 24 个文件存在且行号未越界，1 个（pages/ReaderSettingsPage.ets:2548）落在空行；裸文件名锚点中 3 个行号指向的内容与文档断言不符、1 个文件不存在、5 个命中。

### 12.2.2 特别核实六条断言

1. 「`pages/ReaderSettingsPage.ets` 的 `settingsSheetHeight()` 在 :2548-:2555」：`grep -n 'private settingsSheetHeight' pages/ReaderSettingsPage.ets` 输出 `pages/ReaderSettingsPage.ets:2555|private settingsSheetHeight(): string {`；:2548 是空行。函数实际位置 :2555-:2562，`settingsSheetWidth()` 在 :2564-:2566（见第 6 项 6.2.6）。行号已偏移 +7。
2. 「阅读域九个文件对三键全部 0 命中」：第 0 项 B 段用十个文件复算，六个形状键合计 0 命中；本地存在 `pages/ReaderBookmarkEditor.ets`（65 行），`docs/FEATURES.md:364` 写的是「九个阅读域文件」。本次按十文件清单统计，结果仍为 0。
3. 「本地阅读域只有 5 个手写弹层」：`grep -rn 'alignContent: Alignment.Bottom' --include=*.ets entry/src/main/ets/` 阅读域十文件命中 12 处（第 6 项 6.2.1），`docs/FEATURES.md:365` 写的是 5 个。差在文档写于更早快照，本次逐文件 grep 得 12 处。
4. 「阅读域遮罩 9 种值」：第 6 项 6.2.4 脚本复算 13 种 34 处（#99000000 11、#88000000 6、#D91A1B21 3、#66000000 3、#33FFFFFF 2、#52000000 2、#E6242127 1、#A0000000 1、#01000000 1、#D92B2D35 1、#D931282A 1、#F21A1B21 1、#B3000000 1）。文档 9 种与本次 13 种相差 4 种。
5. 「`UiTokens` 三个圆角常量消费面只 4 处」：第 3 项 3.2.6 复算 `RADIUS_INNER` 有 2 处 `.borderRadius` 消费（components/settings/UiColorSheet.ets:122、components/settings/UiInput.ets:83）加 2 处 import；`RADIUS_SHEET` 仅 1 处 import（pages/BookInfoEditPage.ets:9）；`RADIUS_MENU` 零命中。以「.borderRadius 消费」计为 2 处，以「全部文本命中（含定义/import/注释）」计为 7 行。
6. 「ui/book/read/ 26 处 RoundedCornerShape」：第 1 项与第 4 项复算为 24 处（`grep -rn 'RoundedCornerShape(' --include=*.kt ui/book/read/`），`docs/KNOWN-ISSUES.md:1338` 写 26 处。差 2 处；且 `docs/KNOWN-ISSUES.md:1338` 同时写「sheet/ 目录内零命中」，本次实测 sheet/ 内 11 处（第 1 项 1.6）。

### 12.2.3 `docs/parity/ZIP-THEME.md` 形状/面板相关行

`grep -n '圆角|形状|面板|BottomSheet|分隔线' docs/parity/ZIP-THEME.md` 命中 23 行，其中形状相关的状态列原文（逐行）：

```
docs/parity/ZIP-THEME.md:101|**A36** 关闭设置分组圆角 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:102|**A37** 覆盖卡片圆角（总开关） | ... | 已接 | ...
docs/parity/ZIP-THEME.md:103|**A38** 卡片圆角数值 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:108|**A43** 显示分隔线 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:109|**A44** 分隔线宽度 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:110|**A45** 分隔线长度 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:111|**A46** 分隔线颜色 | ... | 已接 | ...
docs/parity/ZIP-THEME.md:269| SplicedColumnGroup.kt | composeEngine | A36（设置分组圆角） |
docs/parity/ZIP-THEME.md:279| PillDivider.kt | composeEngine | A46（分隔线渲染端） |
docs/parity/ZIP-THEME.md:425| AppModalBottomSheet.kt | composeEngine | F4 |
```

### 12.2.4 KI-THEME2 / 3 / 4 / 5 四条标题与状态

```
docs/KNOWN-ISSUES.md:1091|**KI-THEME2 ...** —— 状态：**部分修**（r354 补 11 色位广播、收口阅读域硬编码；余下见本节末「r354 本轮」）。...
docs/KNOWN-ISSUES.md:1226|**KI-THEME3 ...** —— 状态：**部分修**（r353 修掉 3/4/5/7/9 五条，1/2/6/8 待 M3 色位补齐）。
docs/KNOWN-ISSUES.md:1316|**KI-THEME4 形状设置只有设置类页面跟随，阅读域完全不读；面板没有公共容器，高度/圆角/遮罩各写各的** —— 状态：**未修**。
docs/KNOWN-ISSUES.md:1455|**KI-THEME5 除颜色/菜单取色/形状面板外，主题体系还有六块从未盘过；本条只做粗测，未逐行取证** —— 状态：**未修**。
```

KI-THEME4 正文里与形状/面板相关的段落原文（含该文档自己的判断用语，均为引用）：

```
1318	颜色之外还有两层差距，性质完全不同：形状是「令牌层齐备、消费面缺失」，面板是「压根没有抽象层」。
1338	**2. 各组件就地写 `RoundedCornerShape(N.dp)`**，阅读域共 **26 处**：... 注意 `ui/book/read/sheet/` 目录内 `RoundedCornerShape` **零命中** —— 所有 sheet 内容都是裸 `Column`，圆角由 `ModalBottomSheet` 容器自己给。
1394	上游 **30 处** `AppModalBottomSheet(` 全走同一个容器（`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt`），关键三条：
1398	| 高度 | `animateContentSize = true`（`:60` 默认）+ `heightIn(max = 容器高 × 0.8f)`（`:134-137`/`:165`）→ 内容多高面板多高 | 写死百分比 |
1400	| 抓手 | `BottomSheetDefaults.DragHandle`（`:150`），颜色 `onSurfaceVariant`（`:64`） | 尺寸对、颜色分两派 |
1447	**面板这块要先探针再动手**：... 还没测过用 `bindSheet` 的 `detents` 或 `SheetSize.FIT_CONTENT` 能不能做到。...
```

### 12.2.5 `docs/ARCHITECTURE.md` 第七节之后的形状/面板段落

`grep -n '形状|圆角|面板|BottomSheet' docs/ARCHITECTURE.md` 命中 1 行（docs/ARCHITECTURE.md:83），内容是 `@AnimatableExtend` / `AnimatableArithmetic<T>` 的形变能力叙述（原文已贴于第 11 项 11.2.4），未出现面板高度/形状令牌的结论句。

### 12.2.6 `docs/FEATURES.md` 5.2 节形状段落

`grep -n '^### 5.2|^### 5.3' docs/FEATURES.md` 输出为空（该文档用「**六、形状设置…**」而非 `### 5.2` 标题）。形状/面板段落在 docs/FEATURES.md:360-:367，原文逐字引用已贴于第 11 项 11.2.4。

### 12.2.7 未查到清单（本项非空）

| 问题 | 查了什么命令 | 输出是什么 | 为什么没结论 |
| --- | --- | --- | --- |
| `tmp/_shape_section.md` 所引 `ReaderSettingsPage.ets:2548` 那个版本的源码状态 | `sed -n 2548p` 现文件；`git log --oneline -5 -- entry/src/main/ets/pages/ReaderSettingsPage.ets` 未逐提交回看 | 现文件该行为空行；历史版本未逐个比对 | 文档抓取时的行号快照未标注 revision，无法定位是哪一版 |
| `SearchBookItem.kt:142`（文档写作 `0.58f` 遮罩） | 按 `ui/widget/components/SearchBookItem.kt:142` 与上游全仓同名文件查找 | 文件不存在 | 上游该文件已改名或删除，无从验证该断言 |
| 文档所说「阅读域遮罩 9 种」的那一版统计口径 | `grep -rn` + 第 6 项脚本 | 本次 13 种 34 处 | 文档未写脚本与分母，无法复现旧的 9 种口径 |
| `_shape_section.md` 里 `ui/config/themeConfig/ThemeConfigScreen.kt:580` 的预期内容 | `sed -n 580p` | 该行是 `)` | 文档写的是区段起始提示而非具体断言，无法判定偏移方向 |

**本项命令与原始输出摘录**

```bash
cd /n/HarmonyProjects
sed -n '1,139p' tmp/_shape_section.md
grep -n '圆角|形状|面板|BottomSheet|分隔线' legado-with-md3-harmonyos/docs/parity/ZIP-THEME.md
grep -n '^\*\*KI-THEME[2345]' legado-with-md3-harmonyos/docs/KNOWN-ISSUES.md
grep -n '形状|圆角|面板|BottomSheet' legado-with-md3-harmonyos/docs/ARCHITECTURE.md legado-with-md3-harmonyos/docs/GLOSSARY.md legado-with-md3-harmonyos/docs/FEATURES.md
grep -n '^### 5.2|^### 5.3' legado-with-md3-harmonyos/docs/FEATURES.md
```

完整输出已贴入 12.2.1-12.2.7。


## 汇总表（最后一节，必填）

| 项 | 拿到了什么 | 关键数字 | 最需要判断方注意的一处事实 |
| --- | --- | --- | --- |
| 第 0 步 | 两仓基线、八键广播分母、阅读域十文件行数、上下游面板/圆角计数 | 本地 HEAD e3839cb、上游 bba5c64；themeCardRadius 12 文件 50 处；bindSheet 19 处；alignContent: Alignment.Bottom 全仓 23 处 | 本地 git status 有 6 项未提交改动（4 M + 2 ??），全程未动 |
| 第 1 项 | 上游无自定义 Shapes；M3 默认 Shapes() 四处；SplicedColumnGroup 与 SettingItemDivider 全文；阅读域 24 处圆角 | Shapes() 4 处；MaterialTheme.shapes 10 处；RoundedCornerShape ui/book/read/ 24 处、sheet/ 11 处 | ui/book/read/sheet/ 内 RoundedCornerShape 实测 11 处，与 docs/KNOWN-ISSUES.md:1338 的「零命中」不同 |
| 第 2 项 | ThemeSettings 十二字段、ThemeConfigScreen 控件段、中英文案、PreferKey、ThemeExportData、读写链 | 圆角 0f..40f/steps 79；边框宽与分隔线宽 0f..5f/steps 49；长度 30f..100f/steps 14 | data/ThemeCardStyle.ets:66 的 DIVIDER_COLOR_FALLBACK #4D808080 对应上游 Color.Gray.copy(alpha = 0.3f) |
| 第 3 项 | ThemeCardStyle.ets 全文、publishThemeCardStyle 11 键、八键消费清单、UiSection/ThemeItemDivider 全文 | publishThemeCardStyle() 21 处调用；UiSection 22 处调用；UiTokens 圆角常量 .borderRadius 消费 2 处 | pages/Index.ets:3712-:3730 广播 11 个键，其中 themePureBlack / themeAppBackground 两个键不属于形状令牌 |
| 第 4 项 | 阅读域 borderRadius 全量统计、224 条概念分类、上游 24 处对照 | 20 个不同值，12 出现 58 次；pages/ReaderSearchPage.ets 有 18/20/22/24/26 五档 | pages/ReaderPage.ets:353 的 readMenuBottomCornerRadius 默认 32，上游 ui/book/read/ReadBookMenuBar.kt:193 为 40.dp |
| 第 5 项 | AppModalBottomSheet.kt 全文 274 行、两个重载、Miuix/M3 分支、scrim 函数 | maxHeight = containerHeight × 0.8f（:136）；内边距 16.dp（:160）；抓手 onSurfaceVariant（:64） | ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:129-:132 的 state 为 Hidden + setOf(Hidden, Expanded) |
| 第 6 项 | 阅读域 12 处手写弹层结构、遮罩统计、抓手、高度函数与探针注释 | 遮罩 13 种 34 处；抓手 32×4 共 8 处；settingsSheetHeight() 三档 62/68/80% | pages/ReaderSettingsPage.ets:2558 源码注释自陈内容自适应做不到，探针代码本地已删 |
| 第 7 项 | 19 处 bindSheet 配置表、SheetSize 分类、components 树、写死底色统计 | FIT_CONTENT 9 行、MEDIUM 3 行、LARGE 4 行；detents 本地零命中；components/ 下 bindSheet 零命中 | 本地 19 处 bindSheet 全部无 preferType 选项 |
| 第 8 项 | SDK SheetSize / SheetOptions / SheetType / bindSheet 声明原文与行号 | SheetOptions 38 字段（common.d.ts:11753-:12156）；FIT_CONTENT = 2（:7972）；radius @since 15（:12060） | common.d.ts:12147 的 backgroundColor 只出现在 systemMaterial 的 JSDoc 里，SheetOptions 无 backgroundColor 字段 |
| 第 9 项 | 上游调用点目录分布、阅读域 30 处、sheet 目录 46 文件、PhotoSheet 全文 | 全仓 128 处含定义 3 处，调用 125 处，97 文件；sheet/ 46 文件 17591 行 | 阅读域 30 处全过 ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt |
| 第 10 项 | ThemeExportData 十二字段、config.xml 全量遍历、本地备份三段、主题包五段读写 | 本地主题包 12 字段；上游备份 help/storage/ 对四键零命中 | help/storage/Backup.kt:258-:260 用 preferences.asMap() 全量写出 config.xml，形状键随偏好整体带出 |
| 第 11 项 | 探针注释原文、探针痕迹、文档相关条目、未查到清单 5 条 | 探针代码本地 0 命中；FIT_CONTENT 实际效果记录 0 处 | 那次面板高度探针的页面代码已从本地源码删除，只剩 pages/ReaderSettingsPage.ets:2558 一句注释 |
| 第 12 项 | _shape_section.md 25+9 锚点核实、六条断言核实、文档引用、未查到清单 4 条 | 带路径锚点 24/25 命中；裸文件名锚点 5 命中/3 偏移/1 不存在 | docs/FEATURES.md:365 写 5 个手写弹层、遮罩 9 种，本次实测 12 处、13 种 |

---

**全文字:行锚点数量自查**：`grep -oE '[A-Za-z_/.-]+\.(ets|kt|ts|d\.ts):[0-9]+' 产出文件 | wc -l` 本次自数 = 1873。

<!--SENTINEL-->

---

## 判定词自查说明

对全文 `grep -n '已接|未接|不适用|要接|不接|应该|建议|优先|可以补|风险'`，命中项逐条说明如下；这些命中全部是上游/文档原文引用，不是本取证产出的判定。

- 命中「已接」共 7 处：第 12 项 12.2.3 引用的 docs/parity/ZIP-THEME.md:101/:102/:103/:108/:109/:110/:111 状态列原文（每行末尾 `| 已接 |`）。本取证只抄状态列，不下判定。
- 命中「要接」共 1 处：第 11 项 11.2.4 引用的 docs/FEATURES.md:367 原文「形状要接消费点」等句。该处已注明「以上是 docs/FEATURES.md 原文逐字引用，含该文档自己的结论用语；本取证产出不据此下判断」。
本取证产出自身（除原文引用外）未使用判定词汇；查不到处一律写「未查到」并附命令与输出。
