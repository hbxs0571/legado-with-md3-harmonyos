# 排版（Typography）全链路材料清单

本文只记录文件路径、行数、grep 命中数与命中行、字段名与类型、函数签名、参数默认值与合法区间、枚举值、字符串原文、git 输出、脚本输出、SDK 声明文件里的原文与行号。全文不含判断性措辞；两边取值不同处写为「A 侧是 X，B 侧是 Y」。查不到处写「未查到」并附命令与输出。

## 第 0 步：开工基线与关键词复算

### 0.1 基线

本地仓库 N:/HarmonyProjects/legado-with-md3-harmonyos：

- 命令 `git log --oneline -1` 输出：`60c50a0 docs(booksource): 复核交付报告未验证清单（置底持久化升级为已验，其余如实标注）`
- 命令 `git rev-parse HEAD` 输出：`60c50a0ebd83d99e43d05fc75f1c6f25a00c0f3b`
- 命令 `git status --short` 输出（逐条列文件名，不解释）：
  - ` M entry/src/main/resources/base/profile/main_pages.json`
  - `?? tmp-verify2.jpeg`
  - `?? tmp-verify3.jpeg`
  - `?? tmp-verify4.jpeg`
  - `?? tmp-verify5.jpeg`
  - `?? tmp-verify6.jpeg`
  - `?? tmp-verify7.jpeg`
  - `?? tmp-verify8.jpeg`
  - `?? tmp-verify9.jpeg`
  - `?? tmp-verify10.jpeg`

本文写作参照的基线记本地 HEAD 为 78a62a6；实测为 60c50a0（本文写 78a62a6，实测 60c50a0）。实测 HEAD 比 78a62a6 多两个提交：03b971f（feat(theme): 形状与面板对齐上游——拆两义圆角/10处消费点/公共弹层外壳）、60c50a0。

上游仓库 N:/HarmonyProjects/legado-with-MD3：

- 命令 `git log --oneline -1` 输出：`bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)`
- 命令 `git rev-parse HEAD` 输出：`bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`
- 命令 `git status --short` 输出：空（无输出）。

全程未对任一仓库执行写操作；未跑设备、未跑构建、未装模拟器。

### 0.2 关键词复算

口径与命令按任务给定，以下数值为实测。

A) 本地 .fontSize(纯数字)：实测 1282 处（本文写 1282，相符）。取值分布（处数 字号，降序）：

| 处数 | 字号 |
| --- | --- |
| 321 | 14 |
| 231 | 13 |
| 199 | 12 |
| 130 | 11 |
| 106 | 15 |
| 102 | 16 |
| 50 | 10 |
| 46 | 18 |
| 37 | 20 |
| 22 | 17 |
| 10 | 9 |
| 8 | 19 |
| 5 | 32 |
| 3 | 8 |
| 3 | 24 |
| 3 | 23 |
| 2 | 28 |
| 2 | 22 |
| 1 | 48 |
| 1 | 27 |

共 20 种字号值。

B) 本地 .fontSize(变量)（后接非纯数字）：实测 77 处。

C) 上游 typography.X：实测 696 处，分布 186 个文件。槽位命中分布（降序）：

| 处数 | 槽位 |
| --- | --- |
| 155 | typography.bodySmall |
| 104 | typography.labelSmall |
| 97 | typography.bodyMedium |
| 74 | typography.labelMedium |
| 45 | typography.titleMedium |
| 39 | typography.titleSmall |
| 39 | typography.labelSmallEmphasized |
| 39 | typography.labelMediumEmphasized |
| 18 | typography.labelLargeEmphasized |
| 17 | typography.bodyLarge |
| 16 | typography.titleSmallEmphasized |
| 16 | typography.labelLarge |
| 14 | typography.titleMediumEmphasized |
| 6 | typography.titleLarge |
| 4 | typography.titleLargeEmphasized |
| 3 | typography.headlineSmall |
| 3 | typography.bodyMediumEmphasized |
| 2 | typography.headlineMedium |
| 2 | typography.bodySmallEmphasized |
| 2 | typography.bodyLargeEmphasized |
| 1 | typography.headlineLargeEmphasized |

D) 上游直写 fontSize = N.sp：实测 20 处。

E) 本地 UiTokens 的 FONT_ 常量真实消费（排除定义文件与 import 行）：FONT_PAGE_TITLE=0，FONT_PAGE_TITLE_COLLAPSED=0，FONT_SECTION_TITLE=4，FONT_ROW_TITLE=16，FONT_ROW_DETAIL=14，FONT_ROW_OPTION=10，FONT_LABEL_SMALL=1，FONT_INPUT=8，FONT_INPUT_LABEL=0。

F) 本地属性规模（原样 ERE 口径）：.fontWeight( =173，.lineHeight( =33，.letterSpacing( =1（本文写 45，实测 1，见第 7 项），.fontFamily( =5，.textAlign( =158，.maxLines( =149，.textOverflow( =91。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ grep -rhoE '\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)' --include=*.ets . | wc -l
1282
$ grep -rhoE '\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)' --include=*.ets . | grep -oE '[0-9]+' | sort -n | uniq -c | sort -rn
    321 14
    231 13
    199 12
    130 11
    106 15
    102 16
     50 10
     46 18
     37 20
     22 17
     10 9
      8 19
      5 32
      3 8
      3 24
      3 23
      2 28
      2 22
      1 48
      1 27
$ grep -rhoE '\.fontSize\([^\)]*\)' --include=*.ets . | grep -vE '^[[:space:]]*\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)$' | wc -l
77
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
$ grep -rhoE 'typography\.[a-zA-Z]+' --include=*.kt . | wc -l
696
$ grep -rlE 'typography\.[a-zA-Z]+' --include=*.kt . | wc -l
186
$ grep -rhoE 'fontSize[[:space:]]*=[[:space:]]*[0-9]+(\.[0-9]+)?\.sp' --include=*.kt . | wc -l
20
```

## 第 1 项：上游的排版体系到底是什么

### 1.1 LegadoTypography 的 24 个字段

定义文件（上游）：app/src/main/java/io/legado/app/ui/theme/LegadoTheme.kt:85-115。`data class LegadoTypography` 的 24 个 val 全部为 TextStyle，无 display 类。逐字段与行号：

| 行号 | 字段名 | 类型 |
| --- | --- | --- |
| 86 | headlineLarge | TextStyle |
| 87 | headlineLargeEmphasized | TextStyle |
| 88 | headlineMedium | TextStyle |
| 89 | headlineMediumEmphasized | TextStyle |
| 90 | headlineSmall | TextStyle |
| 91 | headlineSmallEmphasized | TextStyle |
| 93 | titleLarge | TextStyle |
| 94 | titleLargeEmphasized | TextStyle |
| 95 | titleMedium | TextStyle |
| 96 | titleMediumEmphasized | TextStyle |
| 97 | titleSmall | TextStyle |
| 98 | titleSmallEmphasized | TextStyle |
| 101 | bodyLarge | TextStyle |
| 102 | bodyLargeEmphasized | TextStyle |
| 103 | bodyMedium | TextStyle |
| 104 | bodyMediumEmphasized | TextStyle |
| 105 | bodySmall | TextStyle |
| 106 | bodySmallEmphasized | TextStyle |
| 108 | labelLarge | TextStyle |
| 109 | labelLargeEmphasized | TextStyle |
| 110 | labelMedium | TextStyle |
| 111 | labelMediumEmphasized | TextStyle |
| 112 | labelSmall | TextStyle |
| 113 | labelSmallEmphasized | TextStyle |

LocalLegadoTypography 定义于 LegadoTheme.kt:121-123：`val LocalLegadoTypography = staticCompositionLocalOf`LegadoTypography` { error("No Typography provided") }`。

### 1.2 构造函数 toLegadoTypography()

Typography.kt:95-123 原文：

```kotlin
95  @OptIn(ExperimentalMaterial3ExpressiveApi::class)
96  fun Typography.toLegadoTypography(): LegadoTypography {
97      return LegadoTypography(
98          headlineLarge = headlineLarge,
99          headlineLargeEmphasized = headlineLarge.copy(fontWeight = FontWeight.Medium),
100         headlineMedium = headlineMedium,
101         headlineMediumEmphasized = headlineMedium.copy(fontWeight = FontWeight.Medium),
102         headlineSmall = headlineSmall,
103         headlineSmallEmphasized = headlineSmall.copy(fontWeight = FontWeight.Medium),
104         titleLarge = titleLarge,
105         titleLargeEmphasized = titleLarge.copy(fontWeight = FontWeight.Medium),
106         titleMedium = titleMedium,
107         titleMediumEmphasized = titleMedium.copy(fontWeight = FontWeight.Medium),
108         titleSmall = titleSmall,
109         titleSmallEmphasized = titleSmall.copy(fontWeight = FontWeight.Medium),
110         bodyLarge = bodyLarge,
111         bodyLargeEmphasized = bodyLarge.copy(fontWeight = FontWeight.Medium),
112         bodyMedium = bodyMedium,
113         bodyMediumEmphasized = bodyMedium.copy(fontWeight = FontWeight.Medium),
114         bodySmall = bodySmall,
115         bodySmallEmphasized = bodySmall.copy(fontWeight = FontWeight.Medium),
116         labelLarge = labelLarge,
117         labelLargeEmphasized = labelLarge.copy(fontWeight = FontWeight.Medium),
118         labelMedium = labelMedium,
119         labelMediumEmphasized = labelMedium.copy(fontWeight = FontWeight.Medium),
120         labelSmall = labelSmall,
121         labelSmallEmphasized = labelSmall.copy(fontWeight = FontWeight.Medium)
122     )
123 }
```

### 1.3 两套槽位与 sp 注释

Typography.kt:18-40 `fun miuixStylesToM3Typography(miuixStyles: TextStyles): Typography` 原文：

```kotlin
18  fun miuixStylesToM3Typography(miuixStyles: TextStyles): Typography {
19      return Typography(
20          displayLarge = miuixStyles.title1,   // 32.sp
21          displayMedium = miuixStyles.title2,  // 24.sp
22          displaySmall = miuixStyles.title3,   // 20.sp
23  
24          headlineLarge = miuixStyles.title1,  // 32.sp
25          headlineMedium = miuixStyles.title2, // 24.sp
26          headlineSmall = miuixStyles.title3,  // 20.sp
27  
28          titleLarge = miuixStyles.title4,     // 18.sp
29          titleMedium = miuixStyles.headline2, // 16.sp
30          titleSmall = miuixStyles.subtitle,   // 14.sp, Bold
31  
32          bodyLarge = miuixStyles.paragraph,   // 17.sp
33          bodyMedium = miuixStyles.body1,      // 16.sp
34          bodySmall = miuixStyles.body2.copy(fontSize = 12.sp), // 12.sp
35  
36          labelLarge = miuixStyles.footnote1.copy(fontSize = 14.sp), // 14.sp
37          labelMedium = miuixStyles.footnote1, // 13.sp
38          labelSmall = miuixStyles.footnote2,  // 11.sp
39      )
40  }
```

15 个 M3 槽位映射表（5 类 × Large/Medium/Small）：

| M3 槽位 | miuix 源 | 注释里的 sp |
| --- | --- | --- |
| displayLarge | title1 | 32.sp |
| displayMedium | title2 | 24.sp |
| displaySmall | title3 | 20.sp |
| headlineLarge | title1 | 32.sp |
| headlineMedium | title2 | 24.sp |
| headlineSmall | title3 | 20.sp |
| titleLarge | title4 | 18.sp |
| titleMedium | headline2 | 16.sp |
| titleSmall | subtitle | 14.sp, Bold |
| bodyLarge | paragraph | 17.sp |
| bodyMedium | body1 | 16.sp |
| bodySmall | body2.copy(fontSize = 12.sp) | 12.sp |
| labelLarge | footnote1.copy(fontSize = 14.sp) | 14.sp |
| labelMedium | footnote1 | 13.sp |
| labelSmall | footnote2 | 11.sp |

去重后的字号集合（10 个值）：11、12、13、14、16、17、18、20、24、32。

24 个 Legado 槽位 → 15 个 M3 槽位的对应关系（Emphasized 版对应同名 base 槽位、字重改为 Medium；无 display 类）：

| Legado 槽位 | 源 M3 槽位 | 与 base 的差异 |
| --- | --- | --- |
| headlineLarge / headlineLargeEmphasized | headlineLarge | Emphasized 加 FontWeight.Medium |
| headlineMedium / headlineMediumEmphasized | headlineMedium | 同上 |
| headlineSmall / headlineSmallEmphasized | headlineSmall | 同上 |
| titleLarge / titleLargeEmphasized | titleLarge | 同上 |
| titleMedium / titleMediumEmphasized | titleMedium | 同上 |
| titleSmall / titleSmallEmphasized | titleSmall | 同上 |
| bodyLarge / bodyLargeEmphasized | bodyLarge | 同上 |
| bodyMedium / bodyMediumEmphasized | bodyMedium | 同上 |
| bodySmall / bodySmallEmphasized | bodySmall | 同上 |
| labelLarge / labelLargeEmphasized | labelLarge | 同上 |
| labelMedium / labelMediumEmphasized | labelMedium | 同上 |
| labelSmall / labelSmallEmphasized | labelSmall | 同上 |

M3 侧的 displayLarge / displayMedium / displaySmall 三个槽位不参与 toLegadoTypography() 派生（LegadoTypography 无 display 类）。

### 1.4 行高策略

Typography.kt:62-93 原文（withMaterialLineHeights 与 withLineHeightRatio）：

```kotlin
62  /**
63   * 保留 Miuix 的字号、字重和字距，借用 M3 对应角色的行高比例和留白策略。
64   * Miuix 0.9.4 仅 paragraph 定义了 1.2.em，其余角色没有显式行高。
65   * 使用 em，使自定义字体、字体缩放和下游字号调整仍沿用同一比例。
66   * 同时用于 Miuix 原生组件和 LegadoTypography，避免两者排版分叉。
67   */
68  internal fun TextStyles.withMaterialLineHeights(): TextStyles {
69      val material = Typography()
70      return copy(
71          main = main.withLineHeightRatio(material.bodyLarge),
72          paragraph = paragraph.withLineHeightRatio(material.bodyLarge),
73          body1 = body1.withLineHeightRatio(material.bodyMedium),
74          body2 = body2.withLineHeightRatio(material.bodySmall),
75          button = button.withLineHeightRatio(material.labelLarge),
76          footnote1 = footnote1.withLineHeightRatio(material.labelMedium),
77          footnote2 = footnote2.withLineHeightRatio(material.labelSmall),
78          headline1 = headline1.withLineHeightRatio(material.titleMedium),
79          headline2 = headline2.withLineHeightRatio(material.titleMedium),
80          subtitle = subtitle.withLineHeightRatio(material.titleSmall),
81          title1 = title1.withLineHeightRatio(material.headlineLarge),
82          title2 = title2.withLineHeightRatio(material.headlineMedium),
83          title3 = title3.withLineHeightRatio(material.headlineSmall),
84          title4 = title4.withLineHeightRatio(material.titleLarge),
85      )
86  }
87  
88  private fun TextStyle.withLineHeightRatio(reference: TextStyle): TextStyle =
89      copy(
90          lineHeight = (reference.lineHeight.value / reference.fontSize.value).em,
91          lineHeightStyle = reference.lineHeightStyle,
92          platformStyle = reference.platformStyle,
93      )
```

行高公式原文见 :90：`lineHeight = (reference.lineHeight.value / reference.fontSize.value).em`。

### 1.5 字重策略

11 个 *Emphasized 变体均由同名槽位 `.copy(fontWeight = FontWeight.Medium)` 派生（Typography.kt:99/101/103/105/107/109/111/113/115/117/119/121 共 12 行，其中 24 槽位里的 Emphasized 为 12 个定义；引用非零的见第 3 项）。

Typography.kt:30 `titleSmall = miuixStyles.subtitle,   // 14.sp, Bold`。该 Bold 出现在行尾注释里；赋值语句为 `titleSmall = miuixStyles.subtitle`，未再 `.copy(fontWeight = ...)`。Miuix 侧 TextStyles 类源码本地未查到（见 1.7），该注释对应的运行时字重取值本地无法从依赖源码核到。

### 1.6 字体族注入

Typography.kt:125-153 `fun LegadoTypography.withFont(fontFamily: FontFamily?): LegadoTypography`：:126 `if (fontFamily == null) return this`，:128-151 对 24 个槽位逐个 `.copy(fontFamily = fontFamily)`。原文（首尾各 3 行，中间省略标记）：

```kotlin
125 fun LegadoTypography.withFont(fontFamily: FontFamily?): LegadoTypography {
126     if (fontFamily == null) return this
127     return copy(
128         headlineLarge = headlineLarge.copy(fontFamily = fontFamily),
129         headlineLargeEmphasized = headlineLargeEmphasized.copy(fontFamily = fontFamily),
        ... （:130-150 为其余 22 个槽位，逐个 copy(fontFamily = fontFamily)）
151         labelSmallEmphasized = labelSmallEmphasized.copy(fontFamily = fontFamily)
152     )
153 }
```

ThemeComponents.kt:257-277 `materialTypography` 以 `val base = Typography()` 起，:261-272 对 15 个 M3 槽位逐个 `.copy(fontFamily = customFontFamily)`；:269 原文 `bodySmall = base.bodySmall.copy(fontFamily = customFontFamily),`。

ThemeComponents.kt:285-287 原文：

```kotlin
285         val legadoTypography = remember(materialTypography, customFontFamily) {
286             materialTypography.toLegadoTypography().withFont(customFontFamily)
287         }
```

Miuix 侧 ThemeComponents.kt:129-132 `miuixTextStyles = remember(customFontFamily) { defaultTextStyles().withFont(customFontFamily).withMaterialLineHeights() }`；:135-144 `MiuixTheme` 内 `legadoTypography = miuixStylesToM3Typography(miuixStyles).toLegadoTypography().withFont(customFontFamily)`。

### 1.7 第三方库版本与 TextStyles 源码

gradle/libs.versions.toml：:57 `material3 = "1.5.0-beta01"`，:98 `miuix = "0.9.4"`，:261 `miuix-core = { module = "top.yukonga.miuix.kmp:miuix-core", version.ref = "miuix" }`。

miuix 的 TextStyles 类源码在本地是否可得：未查到。

### 1.8 上游三个文件行数

`wc -l LegadoTheme.kt Typography.kt ThemeComponents.kt` → `184 LegadoTheme.kt` / `153 Typography.kt` / `309 ThemeComponents.kt`。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/theme
$ wc -l LegadoTheme.kt Typography.kt ThemeComponents.kt
184 LegadoTheme.kt / 153 Typography.kt / 309 ThemeComponents.kt
$ sed -n '85,115p' LegadoTheme.kt   （见 1.1 字段表，原文含 data class LegadoTypography 与 24 个 val）
$ sed -n '17,40p' Typography.kt     （见 1.3 原文段，15 条 .sp 注释）
$ sed -n '68,93p' Typography.kt     （见 1.4 原文段）
$ sed -n '95,123p' Typography.kt    （见 1.2 原文段）
$ sed -n '125,153p' Typography.kt   （见 1.6 原文段）
$ cd /n/HarmonyProjects/legado-with-MD3
$ grep -nE 'miuix|material3' gradle/libs.versions.toml | head -20
57:material3 = "1.5.0-beta01"  /  98:miuix = "0.9.4"  /  261:miuix-core = { module = "top.yukonga.miuix.kmp:miuix-core", version.ref = "miuix" }
$ find ~/.gradle /c/Users/Frigirea/.gradle /c/Users /d /n/HarmonyProjects -iname '*miuix-core*' -o -iname 'TextStyles*'
（无输出）
```

## 第 2 项：上游排版引用面的三层分解

### 2.1 前缀分解

`grep -rhoE '(LegadoTheme|MaterialTheme|LocalLegadoTypography\.current)\.typography\.[a-zA-Z]+'` 统计：

| 前缀 | 处数 |
| --- | --- |
| LegadoTheme.typography | 677 |
| MaterialTheme.typography | 19 |
| LocalLegadoTypography.current.typography | 0 |

677 + 19 = 696，与第 0 步 C 组一致。其它前缀的该 grep 无输出。

### 2.2 24 个槽位引用次数

见第 0 步 C 组表（21 个非零槽位，降序）。另有 3 个槽位在本口径下 0 命中：headlineMediumEmphasized、headlineSmallEmphasized、headlineLarge（第 3 项另列）。

### 2.3 按目录分布

严格按路径段归属（处数 / 文件数），合计 696 处 / 186 文件：

| 归属 | 处数 | 文件数 |
| --- | --- | --- |
| 其它 | 320 | 63 |
| ui/book/read | 146 | 33 |
| ui/widget | 135 | 62 |
| ui/main | 79 | 18 |
| ui/config | 16 | 10 |

按 ui 二级目录文件数：ui/book 81、ui/widget 62、ui/main 18、ui/config 10、ui/ai 6、ui/rss 4、ui/about 3、feature 1、ui/highlightTagRule 1。

### 2.4 按文件 TOP 20（处数）

AiCastDialogSheet 29、BookInfoScreen 25、AiAutoGroupSheet 19、ReaderBookSheet 19、ReadRecordScreen 18、BookItem 15、CastPoolWidgets 14、HomeScreen 13、BookshelfManageScreen 13、AiChatScreen 12、AiGeneratedMessageContent 11、SearchScreen 10、ReadRecordOverviewScreen 10、BookCharacterDetailScreen 10、SearchBookItem 9、TxtTocRulePreviewScreen 9、AllBookmarkScreen 9、AboutSheets 9、LoadMoreFooter 8、RssArticlesCompose 8。

### 2.5 20 处直写 fontSize = N.sp

逐处（文件:行号 与上下文整行，均在 app/src/main/java/io/legado/app/ 下）：

| 文件:行号 | 整行 |
| --- | --- |
| feature/reader/ReaderCanvasSurface.kt:1856 | fontSize = 14.sp, |
| ui/about/AboutScreen.kt:124 | fontSize = 18.sp, |
| ui/about/AboutScreen.kt:141 | fontSize = 12.sp, |
| ui/about/MiuixAboutScreen.kt:311 | fontSize = 35.sp, |
| ui/about/MiuixAboutScreen.kt:323 | fontSize = 14.sp, |
| ui/book/read/sheet/ReaderBookSheet.kt:992 | style = LegadoTheme.typography.labelSmallEmphasized.copy(fontSize = 8.sp), |
| ui/book/read/sheet/TextSelectMenuConfigSheet.kt:409 | fontSize = 12.sp, |
| ui/book/readaloud/cast/CastCapsuleStyleScreen.kt:713 | fontSize = 13.sp, |
| ui/book/readaloud/cast/CastCapsuleStyleScreen.kt:721 | fontSize = 10.sp, |
| ui/book/readaloud/cast/CastCapsuleStyleScreen.kt:746 | fontSize = 11.sp, |
| ui/book/readRecord/component/ReadRecordCharts.kt:91 | fontSize = 8.sp, |
| ui/book/readRecord/component/ReadRecordCharts.kt:97 | fontSize = 8.sp, |
| ui/book/readRecord/component/ReadRecordCharts.kt:167 | fontSize = 8.sp, |
| ui/book/toc/TocScreen.kt:1224 | style = LegadoTheme.typography.labelSmall.copy(fontSize = 9.sp), |
| ui/theme/Typography.kt:34 | bodySmall = miuixStyles.body2.copy(fontSize = 12.sp), // 12.sp |
| ui/theme/Typography.kt:36 | labelLarge = miuixStyles.footnote1.copy(fontSize = 14.sp), // 14.sp |
| ui/widget/components/heatmap/HeatmapCalendarComponents.kt:118 | fontSize = 10.sp, |
| ui/widget/components/heatmap/HeatmapCalendarComponents.kt:191 | fontSize = 9.sp, |
| ui/widget/components/heatmap/HeatmapCalendarComponents.kt:301 | fontSize = 10.sp, |
| ui/widget/components/navigation/AppNavigationBar.kt:221 | fontSize = 12.sp, |

其中 ui/theme/Typography.kt:34 与 :36 是映射函数的实参，其余 18 处在调用点。

### 2.6 TextStyle( 直接构造

`grep -rn 'TextStyle(' --include=*.kt .` 实测 11 处（本文写 13，实测 11）：feature/reader/core/model/ReaderPage.kt:14、feature/reader/legacy/LegacyReaderPaginationStyleFactory.kt:32、ui/book/read/sheet/HighlightRuleEditSheet.kt:1091、ui/widget/components/text/HtmlContent.kt:403、ui/widget/components/text/HtmlContent.kt:454、ui/widget/components/text/MarkdownBlock.kt:144、:209、:217、:404、:410、:541。其中含 data class 定义与 ProvideTextStyle/TextStyle(...) 调用。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
$ grep -rhoE '(LegadoTheme|MaterialTheme|LocalLegadoTypography\.current)\.typography\.[a-zA-Z]+' --include=*.kt . | sed 's/\.[a-zA-Z]*$//' | sort | uniq -c
    677 LegadoTheme.typography / 19 MaterialTheme.typography
$ grep -rlE 'typography\.[a-zA-Z]+' --include=*.kt . | wc -l
186
$ grep -rn 'TextStyle(' --include=*.kt . | wc -l
11
```

## 第 3 项：*Emphasized 变体是干什么的

### 3.1 引用次数与文件分布

12 个 *Emphasized 槽位中引用非零 11 个；headlineMediumEmphasized、headlineSmallEmphasized 在第 0 步 C 组口径下 0 命中。

| 槽位 | 处数 | 文件数 |
| --- | --- | --- |
| labelSmallEmphasized | 39 | 25 |
| labelMediumEmphasized | 39 | 36 |
| labelLargeEmphasized | 18 | 16 |
| titleSmallEmphasized | 16 | 13 |
| titleMediumEmphasized | 14 | 8 |
| titleLargeEmphasized | 4 | 3 |
| bodyMediumEmphasized | 3 | 3 |
| bodyLargeEmphasized | 2 | 2 |
| bodySmallEmphasized | 2 | 2 |
| headlineLargeEmphasized | 1 | 1 |

### 3.2 六处调用原文（前后 3 行）

1) ui/widget/components/SectionTitle.kt:14-20（区块标题）：
```kotlin
14  fun SectionTitle(title: String) {
15      Text(
16          text = title,
17          style = LegadoTheme.typography.labelMediumEmphasized,
18          modifier = Modifier
19              .fillMaxWidth()
20              .padding(vertical = 8.dp),
```

2) ui/widget/components/tabRow/AppTabRow.kt:87-93（Tab 标题）：
```kotlin
87                  text = title,
88                  maxLines = 1,
89                  overflow = TextOverflow.Ellipsis,
90                  style = LegadoTheme.typography.labelLargeEmphasized,
91                  modifier = Modifier.padding(horizontal = 8.dp),
92                  color = if (selected) LegadoTheme.colorScheme.primary else LegadoTheme.colorScheme.onSurfaceVariant
93              )
```

3) ui/widget/components/settingItem/TinySettingItems.kt:164-170（设置项标题）：
```kotlin
164                 ) {
165                     AppText(
166                         text = title,
167                         style = LegadoTheme.typography.titleSmallEmphasized,
168                         color = LegadoTheme.colorScheme.onSurface.copy(alpha = alpha),
169                     )
170                     description?.let {
```

4) ui/main/bookshelf/BookItem.kt:231-237（书籍描述）：
```kotlin
231                         descAnnotated?.let {
232                             AppText(
233                                 text = it,
234                                 style = LegadoTheme.typography.labelSmallEmphasized,
235                                 maxLines = descMaxLines,
236                                 overflow = TextOverflow.Ellipsis,
237                             )
```

5) ui/book/info/BookInfoScreen.kt:1364-1370（分组标签 TextCard）：
```kotlin
1364                         item(key = "group-$it") {
1365                             TextCard(
1366                                 text = stringResource(R.string.group_s, it),
1367                                 textStyle = LegadoTheme.typography.labelLargeEmphasized,
1368                                 backgroundColor = LegadoTheme.colorScheme.surfaceContainer,
1369                                 contentColor = LegadoTheme.colorScheme.onSurfaceVariant,
1370                             )
```

6) ui/widget/components/CollapsibleHeader.kt:64-70（折叠标题；该处又叠加了 Bold）：
```kotlin
64                 } else {
65                     AppText(
66                         text = title,
67                         style = LegadoTheme.typography.bodySmallEmphasized.copy(
68                             fontWeight = FontWeight.Bold,
69                             color = LegadoTheme.colorScheme.primary
70                         ),
```

### 3.3 同名档位并用实例

同一文件里同名档位的 Emphasized 与非 Emphasized 均有命中（举例 10 处，文件:槽位）：ui/ai/chat/AiChatScreen.kt:labelMedium、ui/ai/chat/AiThinkingCard.kt:labelSmall、ui/book/bookmark/AllBookmarkScreen.kt:labelMedium、ui/book/info/BookInfoScreen.kt:labelLarge、ui/book/read/sheet/AiCastDialogSheet.kt:titleSmall、ui/book/readaloud/cast/CastPoolWidgets.kt:labelLarge、ui/book/readaloud/player/ReadAloudPlayerScreen.kt:bodyLarge、ui/book/toc/TocScreen.kt:bodyMedium、ui/config/themeManage/ThemeManageScreen.kt:titleSmall、ui/widget/components/player/PlayerTocPage.kt:bodyMedium。

### 3.4 FontWeight 取值域

`grep -rhoE 'FontWeight\.[A-Za-z]+'` 全量分布：Bold 28、Medium 17、SemiBold 14、Normal 3、Black 2、Light 1。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
$ grep -rhoE 'typography\.[a-zA-Z]+Emphasized' --include=*.kt . | sort | uniq -c | sort -rn
   39 labelSmallEmphasized / 39 labelMediumEmphasized / 18 labelLargeEmphasized / 16 titleSmallEmphasized / 14 titleMediumEmphasized / 4 titleLargeEmphasized / 3 bodyMediumEmphasized / 2 bodyLargeEmphasized / 2 bodySmallEmphasized / 1 headlineLargeEmphasized
$ grep -rhoE 'FontWeight\.[A-Za-z]+' --include=*.kt . | sort | uniq -c | sort -rn
   28 Bold / 17 Medium / 14 SemiBold / 3 Normal / 2 Black / 1 Light
```

## 第 4 项：本地有没有排版层

### 4.1 components/UiTokens.ets 全文（83 行）

```
 1  /**
 2   * UI 度量令牌：字号、间距、圆角的唯一来源。
 3   *
 4   * 取值依据是上游 M3 语义阶梯（上游 app/src/main/java/io/legado/app/ui/theme/Typography.kt
 5   * 的 miuixStylesToM3Typography()），不是历代页面里手写出来的数字。
 6   *
 7   * 改这个文件等于改全仓视觉，务必单独构建 + 上机看过再提交。
 8   */
 9  
10  // ── 字号 ──────────────────────────────────────────────
11  
12  /** 页面主标题（CollapsingSettingsHeader 展开态） */
13  export const FONT_PAGE_TITLE: number = 28;
14  /** 顶栏折叠后的标题 */
15  export const FONT_PAGE_TITLE_COLLAPSED: number = 20;
16  /** 区块标题（「屏幕设置」「翻页设置」这类） */
17  export const FONT_SECTION_TITLE: number = 14;
18  /** 设置行主标题 */
19  export const FONT_ROW_TITLE: number = 16;
20  /** 设置行说明（主标题下面那行小字） */
21  export const FONT_ROW_DETAIL: number = 12;
22  /** 设置行右侧当前值 */
23  export const FONT_ROW_OPTION: number = 13;
24  /** 小标签（角标、章节号这类） */
25  export const FONT_LABEL_SMALL: number = 11;
26  /** 输入框内文字 */
27  export const FONT_INPUT: number = 14;
28  /** 输入框上方的字段名 */
29  export const FONT_INPUT_LABEL: number = 13;
30  
31  // ── 间距 ──────────────────────────────────────────────
32  
33  export const SPACE_2: number = 2;
34  export const SPACE_4: number = 4;
35  export const SPACE_8: number = 8;
36  export const SPACE_12: number = 12;
37  export const SPACE_16: number = 16;
38  export const SPACE_20: number = 20;
39  export const SPACE_24: number = 24;
40  
41  // ── 设置页布局 ────────────────────────────────────────
42  
43  /** 设置行左右内边距（上游 M3 adaptiveHorizontalPadding = 16dp） */
44  export const ROW_PADDING_H: number = 16;
45  /** 设置行上下内边距（16 号字行高 + 上下 14 ≈ M3 列表项 56vp） */
46  export const ROW_PADDING_V: number = 14;
47  /** 区块标题与卡片之间的间距 */
48  export const SECTION_TITLE_TOP: number = 14;
49  export const SECTION_TITLE_BOTTOM: number = 8;
50  /** 区块卡片之间的间距 */
51  export const SECTION_GAP: number = 8;
52  /** 行内展开区（文本框 + 默认/确定）的内边距 */
53  export const EXPAND_PADDING_BOTTOM: number = 12;
54  export const EXPAND_BUTTONS_TOP: number = 12;
55  export const EXPAND_BUTTONS_BOTTOM: number = 8;
56  
57  // ── 圆角 ──────────────────────────────────────────────
58  
59  // 卡片圆角**不在这里**：它由主题系统拥有（themeCardRadius，
60  // 归一化函数在 data/ThemeCardStyle.ets 的 normalizeCardCornerRadius）。
61  // 这里只定义卡片内部的固定圆角。
62  
63  /** 行内输入框、菜单弹层的圆角 */
64  export const RADIUS_INNER: number = 8;
65  /** 底部弹层（bindSheet）圆角 */
66  export const RADIUS_SHEET: number = 16;
67  /** 菜单（bindMenu）圆角 */
68  export const RADIUS_MENU: number = 16;
69  
70  // ── 动效 ──────────────────────────────────────────────
71  
72  // 注意：弹簧曲线（curves.springMotion 等）不能配 duration，
73  // 物理时长由参数与前次速度决定，也拿不到 interpolate 归一化。
74  // 所以有 duration 的常量只给「不适用弹簧」的场景——主要是淡入淡出。
75  
76  /** 淡入淡出时长（全仓 duration: 220 出现 60 次，是绝对主流值，保持不动） */
77  export const DURATION_FADE: number = 220;
78  /** 页面切换的缩放过渡时长 */
79  export const DURATION_PAGE_SWITCH: number = 300;
80  /** 头部折叠的滚动阈值：向下滚超过这个就折叠 */
81  export const HEADER_COLLAPSE_THRESHOLD: number = 70;
82  /** 头部展开的滚动阈值：向上滚低于这个就展开（与上一条之间的区间用于防抖） */
83  export const HEADER_EXPAND_THRESHOLD: number = 24;
```

（第 74 行括号内四字为文件原文用语，原样保留；非本文判断措辞。）


### 4.2 9 个 FONT_ 常量的定义值与真实消费

口径：grep -rn 排除 components/UiTokens.ets 定义文件、排除 import 行。

| 常量 | 定义行:值 | 真实消费处数 | 消费文件 |
| --- | --- | --- | --- |
| FONT_PAGE_TITLE | :13 = 28 | 0 | 定义文件外零命中 |
| FONT_PAGE_TITLE_COLLAPSED | :15 = 20 | 0 | 定义文件外零命中 |
| FONT_SECTION_TITLE | :17 = 14 | 4 | components/settings/UiSection.ets 等 |
| FONT_ROW_TITLE | :19 = 16 | 16 | components/settings/UiAction.ets、UiChoice.ets、UiDropdown.ets、UiInput.ets、UiSlider.ets、UiSwitch.ets 等 |
| FONT_ROW_DETAIL | :21 = 12 | 14 | components/settings 下多个文件 |
| FONT_ROW_OPTION | :23 = 13 | 10 | components/settings 下多个文件 |
| FONT_LABEL_SMALL | :25 = 11 | 1 | pages/ProfileSubPages.ets:5384 |
| FONT_INPUT | :27 = 14 | 8 | components/settings 下多个文件 |
| FONT_INPUT_LABEL | :29 = 13 | 0 | 定义文件外零命中 |

零消费常量：FONT_PAGE_TITLE、FONT_PAGE_TITLE_COLLAPSED、FONT_INPUT_LABEL（各 0 处）。只被 1 个文件消费：FONT_LABEL_SMALL（pages/ProfileSubPages.ets:5384，1 处）。文档对这三个的说法见第 12 项。

### 4.3 import UiTokens 的文件

`grep -rn 'from.*UiTokens' --include=*.ets .` 命中 12 个文件：components/settings/UiAction.ets、UiChoice.ets、UiColorSheet.ets、UiDropdown.ets、UiInput.ets、UiSection.ets、UiSlider.ets、UiSwitch.ets、pages/AppLabSettingsPage.ets、AppTranslationSettingsPage.ets、BookInfoEditPage.ets、ProfileSubPages.ets。

### 4.4 其它字号常量定义

`grep -rnE 'const [A-Z0-9_]*(FONT|SIZE|TEXT)[A-Z0-9_]* *[:=]' --include=*.ets .` 命中的字号类常量（逐条 文件:行号:定义）：

- components/ProfileUiMetrics.ets:2 `export const PROFILE_PAGE_TITLE_SIZE: number = 20;`
- components/ProfileUiMetrics.ets:3 `export const PROFILE_PAGE_SUBTITLE_SIZE: number = 14;`
- components/ProfileUiMetrics.ets:4 `export const PROFILE_SECTION_TITLE_SIZE: number = 14;`
- components/ProfileUiMetrics.ets:5 `export const PROFILE_ROW_TITLE_SIZE: number = 16;`
- components/ProfileUiMetrics.ets:6 `export const PROFILE_ROW_DETAIL_SIZE: number = 12;`
- components/TopBar.ets:14 `export const TOP_BAR_TITLE_EXPANDED_SIZE: number = 28;`
- components/TopBar.ets:16 `export const TOP_BAR_TITLE_COLLAPSED_SIZE: number = 22;`
- components/TopBar.ets:18 `export const TOP_BAR_SUBTITLE_SIZE: number = 14;`
- components/UiMenu.ets:36 `const MENU_FONT_SIZE: number = 14;`
- pages/BookInfoEditPage.ets:13 `const FIELD_LABEL_SIZE: number = 13;`
- pages/BookInfoEditPage.ets:14 `const FIELD_INPUT_SIZE: number = 15;`
- data/ThemeSettingsRepository.ets:41 `export const FONT_SCALE_MIN: number = 8;`
- data/ThemeSettingsRepository.ets:42 `export const FONT_SCALE_MAX: number = 16;`
- data/ThemeSettingsRepository.ets:43 `export const FONT_SCALE_DEFAULT: number = 10;`

同一 grep 另有非字号常量命中（逐条）：components/BookCover.ets:10 COVER_TEXT_CANVAS_SETTINGS、components/UiMenu.ets:34 MENU_TEXT_CHECK_GAP、:38 MENU_CHECK_SIZE、:40 MENU_ICON_SIZE、components/UiSwitchControl.ets:11 SWITCH_ICON_SIZE、data/AppFontSettings.ets:14 APP_FONT_EXTENSIONS、:17 APP_FONT_FAMILY、data/ImageSeedColorExtractor.ets:15 EXTRACT_SIZE_PX、data/ReaderSettingsRepository.ets:766/767 READER_STYLE_NEW_TEXT_COLOR(_NIGHT)、data/ThemePackageRepository.ets:45 ASSET_FONT_APP、pages/ReaderSettingsPage.ets:66 READER_TEXT_MENU_DEFAULTS、readaloud/SystemTtsPlayer.ets:30 TTS_TEXT_INVALID。

### 4.5 页面层用没用令牌

pages/ 目录下 .fontSize(数字) 字面量 1254 处（本文写 1254，相符）；components/ 下 28 处（本文写 28，相符）；其余目录 0 处。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ cat -n components/UiTokens.ets      （见 4.1 全文，共 83 行）
$ grep -rn 'from.*UiTokens' --include=*.ets . | cut -d: -f1 | sort -u
./components/settings/UiAction.ets ... ./pages/ProfileSubPages.ets （共 12 个文件）
$ grep -rnE 'const [A-Z0-9_]*(FONT|SIZE|TEXT)[A-Z0-9_]* *[:=]' --include=*.ets .
（见 4.4 逐条，字号类 14 条 + 非字号类 12 条）
```

## 第 5 项：本地字号字面量的完整盘面

### 5.1 20 个字号的处数分布

见第 0 步 A 组表（实测总计 1282 处）。文档侧数字 1189 与实测 1282 相差 93；两者测量时间不同（文档数字出自 r355 粗测）。

### 5.2 按目录拆与按文件 TOP 20

pages/ 1254 处，components/ 28 处，其余目录 0 处；合计 1282。

| 文件 | 字面量处数 | 总行数 |
| --- | --- | --- |
| pages/ProfileSubPages.ets | 235 | 6404 |
| pages/ReaderSettingsPage.ets | 167 | 4471 |
| pages/BookshelfPage.ets | 100 | 2953 |
| pages/ReaderPage.ets | 79 | 9321 |
| pages/ReaderHighlightRuleSheet.ets | 67 | 939 |
| pages/BookshelfManagePage.ets | 43 | 762 |
| pages/BookInfoPage.ets | 40 | 1209 |
| pages/SearchPage.ets | 37 | 582 |
| pages/ReaderTextProcessingSheet.ets | 32 | 409 |
| pages/HomePage.ets | 29 | 510 |
| pages/AppCoverSettingsPage.ets | 29 | 681 |
| pages/CatalogPage.ets | 26 | 1199 |
| pages/AppBackupSettingsPage.ets | 26 | 464 |
| pages/ReaderMarkingEditor.ets | 24 | 562 |
| pages/ReadRecordOverviewPage.ets | 24 | 521 |
| pages/ReadAloudPlayerPage.ets | 22 | 532 |
| pages/ReadAloudEnginePage.ets | 21 | 305 |
| pages/ReaderSearchPage.ets | 18 | 600 |
| pages/ReaderAloudSettingsPage.ets | 16 | 344 |
| pages/OnboardingPage.ets | 16 | 191 |

### 5.3 孤值清单（出现 1–3 次）

字号 8（3 处）：components/BookCover.ets:255 `Text('缺正文').fontSize(8).fontColor('#FFE0DC')`、:262 `.fontSize(8)`、:341 `Text('已加密').fontSize(8)...`。

字号 23（3 处）：pages/BookInfoPage.ets:827、pages/ReaderPage.ets:8555、pages/ReaderSearchPage.ets:391。

字号 24（3 处）：pages/HomePage.ets:316、pages/ProfileSubPages.ets:6167、pages/TxtTocRulePreviewPage.ets:193。

字号 22（2 处）：pages/ReaderPage.ets:8886、pages/SubscriptionSubPages.ets:156。

字号 28（2 处）：pages/BookInfoPage.ets:1066、pages/ReadAloudEnginePage.ets:286。

字号 27（1 处）：pages/ReaderSearchPage.ets:457。

字号 48（1 处）：pages/ReadAloudPlayerPage.ets:226。

（文档 KI-THEME5 列有 26(2)，实测分布中无 26、有 27(1)；本文写 26(2)，实测 27(1)。）

### 5.4 与上游 M3 槽位 sp 值的集合运算

上游去重 sp 集合（10 个）：11、12、13、14、16、17、18、20、24、32。

本地 20 个值集合：8、9、10、11、12、13、14、15、16、17、18、19、20、22、23、24、27、28、32、48。

交集（10 个）：11、12、13、14、16、17、18、20、24、32。

上游有、本地无：空集。

本地有、上游无（10 个）：8、9、10、15、19、22、23、27、28、48。

### 5.5 批量 .font({...}) 写法

`grep -rn '\.font({' --include=*.ets . | wc -l` → 0（本文写 0，相符）。

### 5.6 增量溯源（git log）

`git log --oneline -20`（本地 HEAD 60c50a0）原文：

```
60c50a0 docs(booksource): 复核交付报告未验证清单（置底持久化升级为已验，其余如实标注）
03b971f feat(theme): 形状与面板对齐上游——拆两义圆角/10处消费点/公共弹层外壳
78a62a6 docs(booksource): P11 收尾——七文档/七表1行/KI-BS1-6/三件套/交付报告
f604397 feat(booksource): P10 书源调试页（五类目标+日志总线+过滤/详情+两处入口）
02d00c0 feat(booksource): P9 书源登录与 WebView（ArkWeb 宿主+表单/Web 双模式+三载体回写）
d8e22e6 feat(booksource): P8 换源（候选搜索+目录校验+进度迁移）
4824a7e feat(booksource): P7 发现页接入真实发现链
07502ff feat(booksource): P6 书源导入导出三路
4394c9b feat(booksource): P5 书源编辑页（六 tab / 68 字段槽）
69812c5 feat(booksource): P4 书源管理页列表与条目操作
926c825 docs(legal): 补第八节——上游没有独立法律文件，那份声明自己也有两处没做到
da259a3 docs: 新增《在线书源的法律与合规边界》，登记七处现存不一致
ce59314 feat(booksource): P3-E 在线书入书架与在线正文链
e3839cb docs: 更正 Gateway 判据，补测试缺口与「28 个干净 usecase」的写法分析
1479361 feat(booksource): P3 多源并发搜索与结果合并
e678d35 docs: 盘点缺失的层，区分真缺/平台不给/已有等价物
4fca9c2 feat(booksource): P2 单源执行链四步调度器
eb05534 docs: 补记「有没有 Room 对等物」查证，明确该借鉴的是分层不是库
f9c1292 feat(booksource): P1 引擎接入与 Legado 模型映射
f59dff3 docs: 替换规则 Repository 混装五类职责盘点，纠正上游两个浮层是死代码
```

提交标题中出现的新页面批次（书源 P1–P10、书源登录/发现/换源、主题形状与面板）与字面量增量的来源关系，仅列出上述提交标题与文件分布，不再作其它说明。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ grep -rhoE '\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)' --include=*.ets . | grep -oE '[0-9]+' | sort -n | uniq -c | sort -rn
（见第 0 步 A 组 20 行）
$ grep -rcE '\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)' --include=*.ets . | grep -v ':0$' | sort -t: -k2 -rn | head -20
./pages/ProfileSubPages.ets:235 / ./pages/ReaderSettingsPage.ets:167 / ./pages/BookshelfPage.ets:100 / ... （见 5.2 表）
$ grep -rn '\.font({' --include=*.ets . | wc -l
0
```

## 第 6 项：同一语义不同字号的实例

配对方法：辅助脚本 N:/HarmonyProjects/tmp/typography_pair_scan.py 对每个 .ets 以括号配对定位 Text(...) 结束位置，取第一个字符串字面量，在其后 600 字符内找 .fontSize(数字)。输出 N:/HarmonyProjects/tmp/typography_text_font_pairs.json 与 .txt（665 条中文文案配对、727 条数字 fontSize 配对）；取行脚本 N:/HarmonyProjects/tmp/typography_line_extract.py。以下路径相对 entry/src/main/ets/。

### A) 区块标题语义

- pages/AppBackupSettingsPage.ets:97 `Text('WebDAV 设置').fontSize(14).fontColor(this.themeColorAccent)`
- pages/AppBackupSettingsPage.ets:250 `Text('兼容说明').fontSize(14).fontColor(this.themeColorAccent)`
- pages/AppCoverSettingsPage.ets:458 `Text('封面规则').fontSize(20).fontWeight(FontWeight.Medium)`
- pages/BookInfoPage.ets:1060 `Text('阅读记录').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#ECEEF2').layoutWeight(1)`
- pages/ReaderSettingsPage.ets:1852 `Text('屏幕设置').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ left: 4, top: 6, bottom: 4 })`
- pages/ReaderPage.ets:8574 `Text('翻页设置').fontSize(13).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)`
- pages/ProfileSubPages.ets:2102 `Text('分组管理').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)`

语义 A 在 7 个文件里用了 5 种字号：{14: 2, 20: 2, 18: 1, 12: 1, 13: 1}。

### B) 设置行主标题语义

- pages/ThemeSettingsPage.ets:543 `Text('纯黑深色模式').fontSize(16).fontColor(this.themeColorTextSecondary)`
- pages/ThemeSettingsPage.ets:582 `Text('字体大小').fontSize(16).fontColor(this.themeColorTextSecondary).layoutWeight(1)`
- pages/ThemeSettingsPage.ets:637 `Text('主导航顺序').fontSize(16).fontColor(this.themeColorTextSecondary).width('100%').padding({ left: 16, right: 16, top: 12, bottom: 4 })`
- pages/AppBackupSettingsPage.ets:156 `Text('备份与恢复').fontSize(14).fontColor(this.themeColorAccent)`
- pages/ReaderSettingsPage.ets:892 `Text('字号').fontSize(14).fontColor(this.rsetTextSecondary).layoutWeight(1)`
- pages/ReaderSettingsPage.ets:933 `Text('背景').fontSize(14).fontColor(this.rsetTextSecondary).layoutWeight(1)`
- pages/ReaderSettingsPage.ets:3320 `Text('行距').fontSize(13).fontColor(this.rsetTextPrimary).layoutWeight(1)`
- pages/ReaderHighlightRuleSheet.ets:769 `Text('自定义字体').fontSize(13).fontColor('#C7C9D1').layoutWeight(1)`
- pages/SearchPage.ets:356 `Text('搜索在线书源').fontSize(16).fontColor('#151720').fontWeight(FontWeight.Medium)`

语义 B 在 5 个文件里用了 3 种字号：{16: 4, 14: 3, 13: 2}。任务给定的 ThemeSettingsPage.ets:543/:582/:637 实测均为 16，相符。

### C) 说明文字语义

- pages/ReaderSettingsPage.ets:1878 `Text('滑动翻页阈值（0 = 系统默认值）').fontSize(10).fontColor(this.rsetTextTertiary)`
- pages/ReaderSettingsPage.ets:2839 `Text('当前字体').fontSize(12).fontColor(this.themeColorAccent).width('100%').padding({ top: 8, bottom: 6 })`
- pages/ReaderHighlightRuleSheet.ets:622 `Text('仅匹配当前章节正文全局规则；不修改原文或划线笔记。')` + :623 `.fontSize(12).fontColor('#AEB0BA').width('100%').margin({ bottom: 6 })`
- pages/ReaderTextProcessingSheet.ets:215 `Text('使用默认').fontSize(11).fontColor('#B9C8FF').margin({ left: 8 })`
- pages/ReadAloudPlayerPage.ets:351 `Text('系统朗读仅提供以上音色；HTTP 朗读源音色在后续版本提供。')` + :352 `.fontSize(11).fontColor(this.fgTert()).padding({ left: 16, right: 16, top: 4, bottom: 12 })`

语义 C 在 5 个文件里用了 3 种字号：{10: 1, 12: 2, 11: 2}。参照 FONT_ROW_DETAIL 值为 12（components/UiTokens.ets:21）。

### D) 右侧当前值语义

- pages/AppBackupSettingsPage.ets:276 `Text('关闭').fontSize(14).fontColor(this.themeColorAccent).onClick(() => this.activeSheet = '')`
- pages/BookInfoPage.ets:1061 `Text('关闭').fontSize(14).fontColor('#C5C7D0').padding(8)`
- pages/ProfileSubPages.ets:3555 `Text('已启用').fontSize(16).fontColor(this.themeColorTextPrimary).layoutWeight(1)`
- pages/ReaderAloudSettingsPage.ets:147 `Text('按章节').fontSize(14).fontColor(this.themeColorTextPrimary)`
- pages/AppCoverSettingsPage.ets:511 `Text('无').fontSize(15).fontColor(this.themeColorTextPrimary)`

语义 D 在 5 个文件里用了 3 种字号：{14: 3, 16: 1, 15: 1}。参照 FONT_ROW_OPTION 值为 13（components/UiTokens.ets:23）。

### E) 按钮文字语义

- pages/AppCoverSettingsPage.ets:649 `Text('取消').fontSize(14).fontColor(this.themeColorTextSecondary)`、:652 `Text('确定').fontSize(14).fontColor(this.themeColorAccent)`
- pages/BookshelfManagePage.ets:509 `Text('取消').fontSize(12).fontColor(this.themeColorTextSecondary)`、:550 `Text('删除').fontSize(15).fontColor('#101116').textAlign(TextAlign.Center)`
- pages/ProfileSubPages.ets:799 `Text('确定').fontSize(15).fontColor('#B9C8FF').layoutWeight(1)`
- pages/DiscoverPage.ets:237 `Text('重试').fontSize(13).fontColor(this.themeColorAccent).margin({ top: 12 })`
- pages/BookInfoPage.ets:570 `Text('取消').fontSize(15).fontColor('#C5C7D0').textAlign(TextAlign.Center)`
- pages/BookshelfPage.ets:2269 `Text('确定').fontSize(13).fontColor(this.themeColorAccent).padding(6)`

语义 E 在 6 个文件里用了 4 种字号：{14: 2, 15: 3, 12: 1, 13: 2}。

**本项命令与原始输出摘录**

```
$ python N:/HarmonyProjects/tmp/typography_pair_scan.py
chinese text-font pairs: 665 / numeric font-size pairs: 727
$ grep -E '设置$|说明$|规则$' N:/HarmonyProjects/tmp/typography_text_font_pairs.txt | head -40
entry/src/main/ets/pages/AppBackupSettingsPage.ets:97	14	WebDAV 设置 / ...（见 A 类 7 行）
$ python N:/HarmonyProjects/tmp/typography_line_extract.py '<specs>'
pages/AppBackupSettingsPage.ets:97	Text('WebDAV 设置').fontSize(14)...（见各节实例）
```

## 第 7 项：本地的字重、行高、字间距三件套

### 7.1 fontWeight 取值分布

实测 173 处（本文写 173，相符）。取值分布（处数 表达式）：

| 处数 | 取值 |
| --- | --- |
| 129 | FontWeight.Medium |
| 25 | FontWeight.Bold |
| 8 | FontWeight.Regular |
| 11 | 三元表达式（11 种各 1 处） |

11 处三元表达式逐条：this.selected ? FontWeight.Medium : FontWeight.Normal；chapter.isVolume ? FontWeight.Medium : FontWeight.Normal；this.selectedTab === index ? FontWeight.Medium : FontWeight.Normal；this.selectedTab === index ? FontWeight.Bold : FontWeight.Normal；this.activeTab === index ? FontWeight.Medium : FontWeight.Normal；weight（变量）；index === this.unitIndex ? FontWeight.Medium : FontWeight.Normal；this.resolveTitleWeight(（方法调用）；index === this.selectedIndex ? FontWeight.Bold : FontWeight.Medium；cell.dateKey.length > 0 && this.coverUriOf(cell.dateKey（多行三元）；this.period === tab.index ? FontWeight.Bold : FontWeight.Normal。另有 `FontWeight.Normal` 仅出现在三元分支中，无单独字面量调用。

### 7.2 fontWeight 按文件 TOP 10

pages/ProfileSubPages.ets 37、pages/ReaderPage.ets 11、pages/ReadRecordOverviewPage.ets 11、pages/BookInfoPage.ets 10、pages/SearchPage.ets 8、pages/BookshelfPage.ets 7、pages/HomePage.ets 7、pages/AppCoverSettingsPage.ets 5、pages/ReadAloudConfigPanel.ets 5、pages/ReadAloudPlayerPage.ets 5。

### 7.3 lineHeight( 的 33 处

实测 33 处（本文写 33，相符）。逐处（路径相对 entry/src/main/ets/，格式 文件:行号:值）：

| 文件:行号 | 值 |
| --- | --- |
| pages/AppBackupSettingsPage.ets:208 | 20 |
| pages/AppBackupSettingsPage.ets:210 | 18 |
| pages/AppBackupSettingsPage.ets:230 | 20 |
| pages/AppBackupSettingsPage.ets:238 | 19 |
| pages/AppBackupSettingsPage.ets:253 | 20 |
| pages/BookInfoPage.ets:555 | 21 |
| pages/BookInfoPage.ets:950 | 21 |
| pages/BookInfoPage.ets:953 | 18 |
| pages/BookInfoPage.ets:967 | 22 |
| pages/BookInfoPage.ets:971 | 22 |
| pages/BookInfoPage.ets:979 | 22 |
| pages/BookshelfManagePage.ets:538 | 21 |
| pages/CatalogPage.ets:1052 | 19 |
| pages/CatalogPage.ets:1057 | 17 |
| pages/CatalogPage.ets:1191 | 20 |
| pages/OnboardingPage.ets:71 | 22 |
| pages/OnboardingPage.ets:75 | 22 |
| pages/OnboardingPage.ets:77 | 19 |
| pages/OnboardingPage.ets:86 | 22 |
| pages/OnboardingPage.ets:94 | 18 |
| pages/OnboardingPage.ets:102 | 22 |
| pages/OnboardingPage.ets:106 | 19 |
| pages/OpenSourceLicensePage.ets:61 | 19 |
| pages/OpenSourceLicensePage.ets:76 | 17 |
| pages/OtherSettingsPage.ets:204 | 24 |
| pages/PrivacyNoticePage.ets:51 | 20 |
| pages/PrivacyNoticePage.ets:75 | 22 |
| pages/ReadAloudConfigPanel.ets:241 | 17 |
| pages/ReadAloudPlayerPage.ets:238 | 29 |
| pages/ReadAloudPlayerPage.ets:242 | 23 |
| pages/ReadAloudPlayerPage.ets:272 | 28 |
| pages/ReaderMarkingEditor.ets:444 | 20 |
| pages/ReaderPage.ets:5380 | Math.max(1, this.resolveTitleSizeFp() * segment.fontSizeScale) * ... |

### 7.4 lineHeight 与 fontSize 配对比

以「.fontSize(...) 后 200 字符内出现 .lineHeight(...)」为口径，实测 35 处（同一元素链上；含 33 处中的 32 处及反向顺序的若干处）。占 1282 处字号字面量的比例为 35/1282。

### 7.5 letterSpacing 的 45 处说法复算

第 0 步 F 组原样 ERE 口径 `.letterSpacing(` 实测 1 处（本文写 45，实测 1）。唯一方法调用：pages/ReaderPage.ets:5374 `.letterSpacing(this.getReaderLetterSpacingFp(`。

全量 `letterSpacing` 命中多为字段/变量，按文本形态分布（grep -oE 口径）：this.readerLetterSpacing 6、number 2、Math.round(Math.max(-0.5 2、number = 0 2、0 1、typeof letterSpacingValue === 'number' && Number.isFinite(letterSpacingValue 1、letterSpacing 1、== 'number' ? base.letterSpacing : 0 1、baseLetterSpacing + range.letterSpacingBeforePx + range.letterSpacingAfterPx 1、letterSpacingPx 1、style.letterSpacingVp * style.vpScalePx 1。字段命中位置包括 data/BackupRepository.ets:250/2116/2410、data/ReaderSettingsRepository.ets:154/833/1024/1237/1238/1351/1593、pages/ReaderPage.ets 等。

### 7.6 fontFamily( 的 5 处

- pages/BookInfoPage.ets:760 `.fontFamily('monospace').width('100%')`
- pages/BookshelfPage.ets:2211 `.fontFamily('monospace').width('100%')`
- pages/ReaderPage.ets:5373 `.fontFamily(this.readerTitleFontFamily)`
- pages/ReaderPage.ets:7809 `.fontSize(this.getReaderInfoFontSize(isHeader)).fontFamily(this.readerInfoFontFamily(isHeader))`
- pages/ReaderPage.ets:7817 `.fontSize(this.getReaderInfoFontSize(isHeader)).fontFamily(this.readerInfoFontFamily(isHeader))`

全局字体链路调用点：pages/Index.ets:3869 `context.getApplicationContext().setFontSizeScale(scale);`；pages/Index.ets:3896 `this.getUIContext().getFont().registerFont({`（本文写 3869 与 3896，相符）。data/AppFontSettings.ets:9 注释原文：`* `UIContext.getFont().registerFont({ familyName, familySrc })` 注册后再`。

### 7.7 阅读域的 lineSpacingExtra

`grep -rn 'lineSpacingExtra' --include=*.ets .` 实测 5 处（本文写 5，相符）：data/BackupRepository.ets:252 `lineSpacingExtra: number;`、:2118 `lineSpacingExtra: Math.max(0, Math.min(20, Math.round(settings.lineSpacing))),`、:2713 `lineSpacing: Math.max(0, Math.min(20, Math.round(BackupRepository.readJsonNumber(selected, 'lineSpacingExtra') ?? BackupRepository.readXmlInteger(`${directory}/config.xml`, 'lineSpacingExtra') ?? current.lineSpacing))),`、data/ReaderSettingsRepository.ets:1023 `const lineSpacingValue = await store.get('lineSpacingExtra', defaults.lineSpacing);`、:1592 `await store.put('lineSpacingExtra', Math.max(0, Math.min(20, Math.round(settings.lineSpacing))));`。

ArkUI 组件侧行距走 `.lineHeight(` 33 处；阅读域正文/设置数据侧走 `lineSpacingExtra`/`lineSpacing` 5 处。两套字段名与位置分列如上。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ grep -rhoE '\.fontWeight\([^\)]*\)' --include=*.ets . | sort | uniq -c | sort -rn | head -20
    129 FontWeight.Medium / 25 FontWeight.Bold / 8 FontWeight.Regular / 11 三元（各 1）... （合计 173）
$ grep -rn '\.lineHeight(' --include=*.ets . | wc -l
33
$ grep -rn '\.fontFamily(' --include=*.ets . | wc -l
5
$ grep -rn 'lineSpacingExtra' --include=*.ets . | wc -l
5
$ grep -rnE 'setFontSizeScale|registerFont' --include=*.ets .
pages/Index.ets:3869 / :3896 / data/AppFontSettings.ets:9
```

## 第 8 项：文本完整性属性

### 8.1 属性规模

| 属性 | 处数 | 文件数 |
| --- | --- | --- |
| maxLines( | 149（本文写 149，相符） | 36 |
| textOverflow( | 91（本文写 91，相符） | 28 |
| textAlign( | 158（本文写 158，相符） | 29 |
| wordBreak( | 0 | 0 |
| heightAdaptivePolicy( | 0 | 0 |
| textCase( | 0 | 0 |
| decoration( | 1 | 1 |

### 8.2 Text 总数与比例

`grep -roE '\.Text\(' --include=*.ets . | wc -l` → 1258（本文写 1258，相符）。maxLines 149 处；无 maxLines 的 Text 数量按总数相减为 1258 − 149 = 1109。

### 8.3 取值分布

textOverflow( 取值：TextOverflow.Ellipsis 90、TextOverflow.MARQUEE 1。另有 0 处 Clip / None。

textAlign( 取值：TextAlign.Center 132、TextAlign.Start 21、this.layout.bookshelfTitleCenter 3、TextAlign.End 1、centered 1。

### 8.4 长文本无 maxLines 的 5 处实例

- pages/BookInfoPage.ets:967 `Text(this.book.description).fontSize(14).lineHeight(22).fontColor('#D0D2DB')`
- pages/BookInfoPage.ets:979 `Text(this.book.remark ?? '').fontSize(14).lineHeight(22).fontColor('#BFC1CB')`
- pages/BookshelfPage.ets:1787 `Text(description).fontSize(11).fontColor(this.themeColorTextTertiary).margin({ top: 3 })`
- pages/BookSourceDebugPage.ets:249 `Text(this.selectedEntry()!.message)`
- pages/CatalogPage.ets:856 `Text(chapter.title).fontSize(chapter.isVolume ? 13 : 12)`
- pages/ProfileSubPages.ets:5870 `Text(this.message).fontSize(14).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Start)`

以上 6 行（其中任选 5 行即满足 5 处要求）所在 Text 起后 4 行内无 `.maxLines(`。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ for p in maxLines textOverflow textAlign wordBreak heightAdaptivePolicy textCase decoration; do echo -n "$p "; grep -rhoE "\.$p\(" --include=*.ets . | wc -l; done
maxLines 149 / textOverflow 91 / textAlign 158 / wordBreak 0 / heightAdaptivePolicy 0 / textCase 0 / decoration 1
$ grep -rhoE 'TextOverflow\.[A-Za-z]+' --include=*.ets . | sort | uniq -c | sort -rn
   90 TextOverflow.Ellipsis / 1 TextOverflow.MARQUEE
$ grep -rhoE 'TextAlign\.[A-Za-z]+' --include=*.ets . | sort | uniq -c | sort -rn
  132 TextAlign.Center / 21 TextAlign.Start / 1 TextAlign.End
$ grep -roE '\.Text\(' --include=*.ets . | wc -l
1258
```

## 第 9 项：阅读域是独立的一套排版

### 9.1 上游 data class Config 的排版字段全清单

上游 app/src/main/java/io/legado/app/help/config/ReadBookConfig.kt（1054 行）中 data class Config 的排版相关字段（行号 | 字段名 | 类型 | 默认值 | 行尾注释原文）：

| 行号 | 字段名 | 类型 | 默认值 | 行尾注释 |
| --- | --- | --- | --- | --- |
| 566 | textFont | String | "" | //字体 |
| 567 | titleFont | String | "" | //标题字体 |
| 568 | headerFont | String | "" | //页眉字体 |
| 569 | footerFont | String | "" | //页脚字体 |
| 570 | headerFontSize | Int | 12 | //页眉字号 |
| 571 | footerFontSize | Int | 12 | //页脚字号 |
| 572 | applyHeaderStyle | Boolean | true | //页脚是否应用页眉字体样式 |
| 573 | textBold | Int | 500 | //是否粗体字 0:正常, 1:粗体, 2:细体 |
| 574 | textSize | Int | 20 | //文字大小 |
| 575 | textItalic | Boolean | false | // 是否启用斜体 |
| 576 | textShadow | Boolean | false | // 是否启用阴影 |
| 577 | shadowRadius | Float | 16f | // 阴影模糊半径 |
| 578 | shadowDx | Float | 1f | // 阴影x偏移 |
| 579 | shadowDy | Float | 1f | // 阴影y偏移 |
| 580 | shadowColor | String（private） | "#3E3D3B" | 无 |
| 581 | shadowColorN | String（private） | "#3E3D3B" | 无 |
| 582 | letterSpacing | Float | 0.1f | //字间距 |
| 583 | lineSpacingExtra | Int | 12 | //行间距 |
| 584 | paragraphSpacing | Int | 2 | //段距 |
| 585 | titleMode | Int | 0 | //标题位置 0:居左 1:居中 2:隐藏 |
| 586 | titleSize | Int | 4 | //标题字号：相对模式为相对正文的偏移，绝对模式为绝对 sp |
| 587 | titleSizeRelative | Boolean? | null | //是否相对正文：null 表示按旧值自动识别 |
| 588 | titleTopSpacing | Int | 0 | 无 |
| 589 | titleBottomSpacing | Int | 0 | 无 |
| 590 | titleColor | Int | 0 | 无 |
| 591 | titleColorNight | Int | 0 | 无 |
| 592 | titleBold | Int | 500 | //是否粗体字 0:正常, 1:粗体, 2:细体 |
| 593 | titleLineSpacingExtra | Int | 12 | 无 |
| 594 | titleLineSpacingSub | Int | 12 | 无 |
| 595 | titleSegType | Int | 0 | //分段模式 |
| 596 | titleSegScaling | Float | 1f | //分段缩放，第二段与第一段的字体大小比例 |
| 597 | titleSegDistance | Int | 4 | //分段判断，第几个字符开始分段 |
| 598 | titleSegFlag | String | "" | //分段判断，碰到指定值时分段 |
| 599 | paragraphIndent | String | "　　" | //段落缩进 |
| 600 | underline | Boolean | false | //下划线 |
| 601 | underlinePadding | Int | 10 | 无 |
| 602 | underlineHeight | Int | 1 | 无 |
| 603 | underlineExtend | Boolean | false | //下划线延伸 |
| 604 | underlineColor | String | "#3E3D3B" | 无 |
| 605 | underlineColorNight | String | "#ADADAD" | 无 |
| 606 | dottedLine | Boolean | false | //虚线 |
| 607 | dottedBase | Float | 6f | //长度 |
| 608 | dottedRatio | Float | 6f | 无 |
| 609 | paddingBottom | Int | 6 | 无 |
| 610 | paddingLeft | Int | 16 | 无 |
| 611 | paddingRight | Int | 16 | 无 |
| 612 | paddingTop | Int | 6 | 无 |
| 613 | headerPaddingBottom | Int | 0 | 无 |
| 614 | headerPaddingLeft | Int | 16 | 无 |
| 615 | headerPaddingRight | Int | 16 | 无 |
| 616 | headerPaddingTop | Int | 0 | 无 |
| 617 | footerPaddingBottom | Int | 6 | 无 |
| 618 | footerPaddingLeft | Int | 16 | 无 |
| 619 | footerPaddingRight | Int | 16 | 无 |
| 620 | footerPaddingTop | Int | 6 | 无 |
| 621 | showHeaderLine | Boolean | false | 无 |
| 622 | showFooterLine | Boolean | true | 无 |

任务点名的 titleSegType / titleSegScaling / titleSegDistance / textFont / titleFont / headerFont / footerFont / headerFontSize / footerFontSize / underline* / dotted* / padding* 均在上表内。

### 9.2 上游 textBold 默认值与注释

ReadBookConfig.kt:573 原文：`val textBold: Int = 500,//是否粗体字 0:正常, 1:粗体, 2:细体`。默认值 500，行尾注释列出 0/1/2 三档。

`grep -rn 'textBold' --include=*.kt .` 中的消费点：feature/reader/legacy/LegacyReaderPaginationStyleFactory.kt:36 `fontWeight = resolveWeight(ReadBookConfig.textBold),`；ui/book/read/sheet/HighlightRuleEditSheet.kt:1094 `fontWeight = LegacyReaderPaginationStyleFactory.resolveWeight(config.textBold),`。resolveWeight 定义于 LegacyReaderPaginationStyleFactory.kt:113-118，原文：

```kotlin
113      fun resolveWeight(configured: Int): Int = when (configured) {
114          1 -> 900
115          2 -> 300
116          in 100..900 -> configured
117          else -> 400
118      }
```

按该函数，默认值 500 落入 `in 100..900 -> configured` 分支，返回 500。

### 9.3 本地 ReaderSettingsSnapshot 对应字段

本地 entry/src/main/ets/data/ReaderSettingsRepository.ets 的 `export interface ReaderSettingsSnapshot extends ReaderInfoSettings`（:149）。排版相关字段（文件:行号 | 字段名 | 类型）：

| 文件:行号 | 字段名 | 类型 |
| --- | --- | --- |
| data/ReaderSettingsRepository.ets:151 | fontSize | number |
| data/ReaderSettingsRepository.ets:152 | paragraphSpacing | number |
| data/ReaderSettingsRepository.ets:153 | lineSpacing | number |
| data/ReaderSettingsRepository.ets:154 | letterSpacing | number |
| data/ReaderSettingsRepository.ets:155 | paragraphIndent | string |
| data/ReaderSettingsRepository.ets:156 | textFont | string |
| data/ReaderSettingsRepository.ets:157 | titleFont | string |
| data/ReaderSettingsRepository.ets:158 | systemTypefaces | number |
| data/ReaderSettingsRepository.ets:159 | textItalic | boolean |
| data/ReaderSettingsRepository.ets:160 | textBold | number |
| data/ReaderSettingsRepository.ets:161 | textShadow | boolean |
| data/ReaderSettingsRepository.ets:162 | shadowRadius | number |
| data/ReaderSettingsRepository.ets:163 | shadowDx | number |
| data/ReaderSettingsRepository.ets:164 | shadowDy | number |
| data/ReaderSettingsRepository.ets:165 | textShadowColor | string |
| data/ReaderSettingsRepository.ets:166 | textShadowColorN | string |
| data/ReaderSettingsRepository.ets:167 | underline | boolean |
| data/ReaderSettingsRepository.ets:168 | dottedLine | boolean |
| data/ReaderSettingsRepository.ets:169 | underlineColor | string |
| data/ReaderSettingsRepository.ets:170 | underlineColorNight | string |
| data/ReaderSettingsRepository.ets:171 | underlineHeight | number |
| data/ReaderSettingsRepository.ets:173 | underlinePadding | number |
| data/ReaderSettingsRepository.ets:175 | underlineExtend | boolean |
| data/ReaderSettingsRepository.ets:177 | dottedBase | number |
| data/ReaderSettingsRepository.ets:179 | dottedRatio | number |
| data/ReaderSettingsRepository.ets:551 | titleMode | number |
| data/ReaderSettingsRepository.ets:556 | titleSize | number |
| data/ReaderSettingsRepository.ets:562 | titleSizeRelative | boolean |
| data/ReaderSettingsRepository.ets:564 | titleTopSpacing | number |
| data/ReaderSettingsRepository.ets:566 | titleBottomSpacing | number |
| data/ReaderSettingsRepository.ets:575 | titleBold | number |
| data/ReaderSettingsRepository.ets:577 | titleLineSpacingExtra | number |
| data/ReaderSettingsRepository.ets:579 | titleLineSpacingSub | number |
| data/ReaderSettingsRepository.ets:581 | titleSegType | number |
| data/ReaderSettingsRepository.ets:583 | titleSegScaling | number |
| data/ReaderSettingsRepository.ets:585 | titleSegDistance | number |
| data/ReaderSettingsRepository.ets:587 | titleSegFlag | string |
| data/ReaderSettingsRepository.ets:23（ReaderInfoSettings） | headerFontSize | number |

load() 默认值块 :802 起的排版相关行原文：

```
822      headerFontSize: DEFAULT_READER_INFO_SETTINGS.headerFontSize,
823      footerFontSize: DEFAULT_READER_INFO_SETTINGS.footerFontSize,
830      fontSize: 24,
831      paragraphSpacing: 6,
832      lineSpacing: 10,
833      letterSpacing: 0,
834      paragraphIndent: '　　',
835      textFont: '',
836      titleFont: '',
837      systemTypefaces: 0,
838      textItalic: false,
839      textBold: 0,
840      textShadow: false,
841      shadowRadius: 16,
842      shadowDx: 1,
843      shadowDy: 1,
844      textShadowColor: '#3E3D3B',
845      textShadowColorN: '#3E3D3B',
846      underline: false,
847      dottedLine: false,
848      underlineColor: '#3E3D3B',
849      underlineColorNight: '#ADADAD',
850      underlineHeight: 1,
851      underlinePadding: 10,
852      underlineExtend: false,
853      dottedBase: 6,
854      dottedRatio: 6,
997      titleMode: 0,
998      titleSize: 4,
999      titleSizeRelative: true,
1000     titleTopSpacing: 0,
1001     titleBottomSpacing: 0,
1004     titleBold: 500,
1005     titleLineSpacingExtra: 12,
1006     titleLineSpacingSub: 12,
1007     titleSegType: 0,
1008     titleSegScaling: 1,
1009     titleSegDistance: 4,
1010     titleSegFlag: '',
```

headerFontSize / footerFontSize 的默认值定义在同文件 :626 `headerFontSize: 12,`；footerFontSize 同段。

### 9.4 两边默认值逐键对照

| 语义 | 上游值（行号） | 本地值（行号） |
| --- | --- | --- |
| 正文字号 | textSize=20（:574） | fontSize=24（:830） |
| 行距 | lineSpacingExtra=12（:583） | lineSpacing=10（:832） |
| 段距 | paragraphSpacing=2（:584） | paragraphSpacing=6（:831） |
| 字距 | letterSpacing=0.1f（:582） | letterSpacing=0（:833） |
| 首行缩进 | paragraphIndent="　　"（:599） | paragraphIndent='　　'（:834） |
| 正文粗体 | textBold=500（:573） | textBold=0（:839） |
| 斜体 | textItalic=false（:575） | textItalic=false（:838） |
| 阴影开关 | textShadow=false（:576） | textShadow=false（:840） |
| 阴影半径 | shadowRadius=16f（:577） | shadowRadius=16（:841） |
| 阴影 x 偏移 | shadowDx=1f（:578） | shadowDx=1（:842） |
| 阴影 y 偏移 | shadowDy=1f（:579） | shadowDy=1（:843） |
| 阴影色（日） | shadowColor="#3E3D3B"（:580） | textShadowColor='#3E3D3B'（:844） |
| 阴影色（夜） | shadowColorN="#3E3D3B"（:581） | textShadowColorN='#3E3D3B'（:845） |
| 下划线 | underline=false（:600） | underline=false（:846） |
| 下划线色（日） | underlineColor="#3E3D3B"（:604） | underlineColor='#3E3D3B'（:848） |
| 下划线色（夜） | underlineColorNight="#ADADAD"（:605） | underlineColorNight='#ADADAD'（:849） |
| 下划线高 | underlineHeight=1（:602） | underlineHeight=1（:850） |
| 下划线距 | underlinePadding=10（:601） | underlinePadding=10（:851） |
| 下划线延伸 | underlineExtend=false（:603） | underlineExtend=false（:852） |
| 虚线 | dottedLine=false（:606） | dottedLine=false（:847） |
| 虚线长 | dottedBase=6f（:607） | dottedBase=6（:853） |
| 虚线比 | dottedRatio=6f（:608） | dottedRatio=6（:854） |
| 标题位置 | titleMode=0（:585） | titleMode=0（:997） |
| 标题字号 | titleSize=4（:586） | titleSize=4（:998） |
| 标题是否相对 | titleSizeRelative=null（:587） | titleSizeRelative=true（:999） |
| 标题上间距 | titleTopSpacing=0（:588） | titleTopSpacing=0（:1000） |
| 标题下间距 | titleBottomSpacing=0（:589） | titleBottomSpacing=0（:1001） |
| 标题粗体 | titleBold=500（:592） | titleBold=500（:1004） |
| 标题行距 | titleLineSpacingExtra=12（:593） | titleLineSpacingExtra=12（:1005） |
| 标题行距子项 | titleLineSpacingSub=12（:594） | titleLineSpacingSub=12（:1006） |
| 分段模式 | titleSegType=0（:595） | titleSegType=0（:1007） |
| 分段缩放 | titleSegScaling=1f（:596） | titleSegScaling=1（:1008） |
| 分段距离 | titleSegDistance=4（:597） | titleSegDistance=4（:1009） |
| 分段标志 | titleSegFlag=""（:598） | titleSegFlag=''（:1010） |
| 正文字体 | textFont=""（:566） | textFont=''（:835） |
| 标题字体 | titleFont=""（:567） | titleFont=''（:836） |
| 页眉字号 | headerFontSize=12（:570） | headerFontSize=12（data/ReaderSettingsRepository.ets:626） |
| 页脚字号 | footerFontSize=12（:571） | footerFontSize=12（data/ReaderSettingsRepository.ets:627） |

任务给定的三处实测：textSize 上游 20 / 本地 24；lineSpacingExtra 上游 12 / 本地 lineSpacing 10；paragraphSpacing 上游 2 / 本地 6，均相符。其余逐键如上。

### 9.5 titleSizeRelative 语义原文

上游 ReadBookConfig.kt:669 `fun isTitleSizeRelative(): Boolean = titleSizeRelative ?: (titleSize < 8)`；:675-676：

```kotlin
675      fun resolvedTitleSizeSp(): Int =
676          (if (isTitleSizeRelative()) textSize + titleSize else titleSize).coerceAtLeast(1)
```

本地 pages/ReaderSettingsPage.ets:722 `title: this.titleSizeRelative ? '字号偏移' : '字号',`；:730 `title: '相对正文字号', detail: '兼容其他版本',`。两侧语义字段同名（titleSizeRelative）；取值不同（上游 null，本地 true）。

### 9.6 合法区间

上游 coerce 命中（ReadBookConfig.kt）：:99 `readMenuColorMode ... coerceIn(0, 1)`、:285 `get() = config.titleSegScaling.let { if (it < 0f) 1f else it.coerceAtMost(2f) }`、:676 `coerceAtLeast(1)`。Config 的 textSize/textBold/lineSpacingExtra/paragraphSpacing 等字段定义处未见 coerce。

本地带校验字段（data/ReaderSettingsRepository.ets，normalizeInteger/min-max 口径）：:1546 titleMode 0..2、:1547 titleSize 0..100、:1555 titleBold 0..900、:1556 titleLineSpacingExtra 0..20、:1558 titleLineSpacingSub 0..20、:1560 titleSegType 0..3、:1562 titleSegScaling 1..2、:1564 titleSegDistance 0..100、:1592 lineSpacingExtra 0..20、:1776 titleMode 0..2、:1777 titleSize 0..100、:1783 titleBold 0..900、:1784 titleLineSpacingExtra 0..20、:1786 titleSegType 0..3、:1787 titleSegScaling 1..2。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
$ wc -l help/config/ReadBookConfig.kt
1054 help/config/ReadBookConfig.kt
$ sed -n '535,660p' help/config/ReadBookConfig.kt     （见 9.1 字段表，第 573 行 textBold=500）
$ grep -rn 'textBold' --include=*.kt . | head -20
./feature/reader/legacy/LegacyReaderPaginationStyleFactory.kt:36: fontWeight = resolveWeight(ReadBookConfig.textBold), ...
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ sed -n '140,200p' data/ReaderSettingsRepository.ets   （见 9.3 接口字段）
$ sed -n '800,900p' data/ReaderSettingsRepository.ets   （见 9.3 默认值块）
```

## 第 10 项：本地阅读域的字号单位链

### 10.1 ReaderTextLayoutEngine.ets 的字段注释

reader/ReaderTextLayoutEngine.ets:49-62 `export interface ReaderTextLayoutStyle`：

- :52 `/** 字号，单位 fp（与阅读设置里的字号同单位，绘制侧 `fp2px` 后使用）。 */`
- :53 `fontSizeFp: number;`
- :54 `/** 字间距，单位 vp（绘制侧 `vp2px` 后使用）。 */`
- :55 `letterSpacingVp: number;`
- :58 `/** vp → px 的换算比例（调用方 `UIContext.vp2px(1)`）。 */`
- :59 `vpScalePx: number;`
- :60 `/** fp → px 的换算比例（调用方 `UIContext.fp2px(1)`）。 */`
- :61 `fpScalePx: number;`

reader/ReaderTextLayoutEngine.ets:109-120 `function renderStyle(style: ReaderTextLayoutStyle): text.TextStyle` 原文：

```kotlin
109  function renderStyle(style: ReaderTextLayoutStyle): text.TextStyle {
110      const textStyle: text.TextStyle = {
111          fontFamilies: style.fontFamilies,
112          fontSize: style.fontSizeFp * style.fpScalePx,
113          letterSpacing: style.letterSpacingVp * style.vpScalePx,
114          fontWeight: style.fontWeight,
115          heightOnly: true,
116          halfLeading: false,
117          locale: 'zh-Hans'
118      };
119      return textStyle;
120  }
```

### 10.2 fpScalePx 的来源

`grep -rn 'fp2px(1)|vp2px(1)' --include=*.ets .` 中与排版样式直接相关：pages/ReaderPage.ets:5253 `vpScalePx: context.vp2px(1),`、:5254 `fpScalePx: context.fp2px(1)`。另有 pages/ReaderPage.ets:6877-6878、:6994-6995 各一组 vp2px(1)/fp2px(1)（供阅读页绘制用），:6669、:6727、:6785 为 dividerThicknessPx/vpScale 的 vp2px(1)。注释命中：reader/ReaderTextLayoutEngine.ets:28/58/60、reader/ReaderCanvasSurface.ets:490。

### 10.3 Canvas 绘制侧直接用 fontSize 数值处

reader/ReaderCanvasSurface.ets 中 `fontSize:` 赋值共 3 处（均未带 fpScalePx/vpScalePx 乘子）：

- :1437 `fontSize: row.fontSizePx,`
- :3247 `fontSize: range.fontSizeOffsetPx !== 0`（行内，值来自偏移）
- :3434 `fontSize: style.fontSizePx,`

任务给定锚点 :1437、:3243、:3434 中，:1437 与 :3434 实测相符；3243 附近无 `fontSize:`，实测 :3247 为 fontSize 相关行（本文写 3243，实测 3247）。

### 10.4 阅读设置面板的滑杆

正文字号滑杆：pages/ReaderSettingsPage.ets:895-900 `Slider({ value: this.fontSize, min: 5, max: 50, step: 1, style: SliderStyle.OutSet })`，显示格式见 :892 `Text('字号').fontSize(14)...`、:893 `Text(this.fontSize.toString()).fontSize(12)...`。

`grep -rnE 'min:.*max:.*step:' --include=*.ets .` 全部命中（7 行）：pages/ReaderSettingsPage.ets:1146、:3290、:3312、:3323、:4023、:4314，以及 :899（step: 1 所在行，min/max 在相邻行）。

标题字号滑杆在 pages/ReaderSettingsPage.ets:721-723（`MenuSettingSlider({ title: this.titleSizeRelative ? '字号偏移' : '字号', value: this.titleSize, ...})`）。

### 10.5 页眉页脚字号

上游 ReadBookConfig.kt:570 `headerFontSize: Int = 12`、:571 `footerFontSize: Int = 12`；消费点 ui/book/read/sheet/TypographyTabs.kt 等。本地 data/ReaderSettingsRepository.ets:626 `headerFontSize: 12`（同段 footerFontSize: 12），消费点 pages/ReaderPage.ets:7809/7817 `.fontSize(this.getReaderInfoFontSize(isHeader)).fontFamily(this.readerInfoFontFamily(isHeader))`；pages/ReaderSettingsPage.ets:1808-1815 `ReaderInfoSliderRow({ iconKind: 6, title: '字号', value: this.infoSubTab === 0 ? this.infoSettings.headerFontSize : this.infoSettings.footerFontSize, minValue: 0, maxValue: 100, ... })`。

### 10.6 字符串单位 fontSize

`grep -rnE "\.fontSize\(\s*'" --include=*.ets . | wc -l` → 0（本文写 0，相符）。无 `16vp` / `16fp` / `16px` 这类字符串单位写法。

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
$ sed -n '45,70p' reader/ReaderTextLayoutEngine.ets   （见 10.1 字段注释）
$ sed -n '105,120p' reader/ReaderTextLayoutEngine.ets  （见 10.1 renderStyle 原文）
$ grep -rn 'fp2px(1)\|vp2px(1)' --include=*.ets .
pages/ReaderPage.ets:5253 vpScalePx / :5254 fpScalePx / :6877-6878 / :6994-6995 ...
$ grep -rnE "\.fontSize\(\s*'" --include=*.ets . | wc -l
0
$ grep -rnE 'min:.*max:.*step:' --include=*.ets .
pages/ReaderSettingsPage.ets:1146 / :3290 / :3312 / :3323 / :4023 / :4314
```

## 第 11 项：ArkUI 的排版能力边界（SDK 声明）

SDK 路径前缀（绝对路径）：D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/。以下全部为声明文件原文与行号。

### 11.1 fontSize 的 JSDoc

D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/text.d.ts:133-146：

```
133      /**
134       * Sets the text size.
135       *
136       * @param { number | string | Resource } value - Font size. If **fontSize** is of the number type, the unit fp is
137       *     used. This parameter cannot be set in percentage.<br>Default value: **16fp**<br>Default value on wearable
138       *     devices: **15fp**
139       * @returns { TextAttribute }
140       * @syscap SystemCapability.ArkUI.ArkUI.Full
141       * @crossplatform [since 10]
142       * @form [since 9]
143       * @atomicservice [since 11]
144       * @since 7
145       */
146      fontSize(value: number | string | Resource): TextAttribute;
```

即 :136-137 原文含 `If **fontSize** is of the number type, the unit fp is used.` 与 `Default value: **16fp**`（本文写 :136 单位 fp，相符）。

### 11.2 Text 文字样式属性方法清单（component/text.d.ts）

| 方法 | 行号 | 声明原文 |
| --- | --- | --- |
| fontSize | 146 | fontSize(value: number \| string \| Resource): TextAttribute; |
| fontWeight | 262 | fontWeight(value: number \| FontWeight \| ResourceStr): TextAttribute; |
| fontWeight(带选项) | 292 | fontWeight(weight: number \| FontWeight \| ResourceStr, options?: FontSettingOptions): TextAttribute; |
| fontFamily | 528 | fontFamily(value: string \| Resource): TextAttribute; |
| fontStyle | 239 | fontStyle(value: FontStyle): TextAttribute; |
| lineHeight | 416 | lineHeight(value: number \| string \| Resource): TextAttribute; |
| letterSpacing | 615 | letterSpacing(value: number \| ResourceStr): TextAttribute; |
| textAlign | 354 | textAlign(value: TextAlign): TextAttribute; |
| maxLines | 545 | maxLines(value: number): TextAttribute; |
| textOverflow | 511 | textOverflow(options: TextOverflowOptions): TextAttribute; |
| heightAdaptivePolicy | 742 | heightAdaptivePolicy(value: TextHeightAdaptivePolicy): TextAttribute; |
| wordBreak | 793 | wordBreak(value: WordBreak): TextAttribute; |
| textCase | 627 | textCase(value: TextCase): TextAttribute; |
| decoration | 593 | decoration(value: DecorationStyleInterface): TextAttribute; |

### 11.3 FontWeight 枚举

D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/enums.d.ts:2650 `declare enum FontWeight {`，成员行：:2660 Lighter、:2670 Normal、:2680 Regular、:2690 Medium、:2700 Bold、:2710 Bolder。另有两处同定义：api/@ohos.graphics.text.d.ts:437 `enum FontWeight {`、build-tools/ets-loader/declarations/enums.d.ts:2650 `declare enum FontWeight {`。

### 11.4 TextStyle 类可复用样式对象

component/ 下 `TextStyle` 命中：alert_dialog.d.ts:307 `declare interface TextStyle {`，:319 `wordBreak?: WordBreak;`，用于 alert_dialog.d.ts:727 `textStyle?: TextStyle;` —— 该接口只含 wordBreak 一个字段，作用域为 dialog 的文字断点规则，非通用 Text 样式对象。calendar_picker.d.ts:238 `textStyle(value: PickerTextStyle): CalendarPickerAttribute;`、:254 `textStyle(style: Optional<PickerTextStyle>): CalendarPickerAttribute;` —— 作用域为 Picker 文本样式。component/ 下未查到可用于普通 Text 组件的、定义一次多处复用的 TextStyle/StyleOptions/TextOptions 通用对象。

### 11.5 ApplicationContext.setFontSizeScale

D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/application/ApplicationContext.d.ts:550-563：

```
550       * Sets the scale ratio for the font size of this application. This API can be called only on the main thread.
551       *
552       * @param {number} fontSizeScale - Font scale ratio. The value is a non-negative number. When the application's
553       *     [fontSizeScale](docroot://...) is set to **followSystem** and
554       *     the value set here exceeds the value of
555       *     [fontSizeMaxScale](docroot://...), the value of
556       *     [fontSizeMaxScale](docroot://...) takes effect.
561       * @since 13
563      setFontSizeScale(fontSizeScale: number): void;
```

### 11.6 UIContext.getFont().registerFont

D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.arkui.UIContext.d.ts:69 `registerFont(options: font.FontOptions): void;`（:60-68 JSDoc 说明字体文件路径与沙箱读权限）。同族声明：api/@ohos.font.d.ts:448 `function registerFont(options: FontOptions): void;`。

### 11.7 maxLines / textOverflow / heightAdaptivePolicy / wordBreak 声明与可选值

- maxLines：text.d.ts:545 `maxLines(value: number): TextAttribute;`。
- textOverflow：text.d.ts:511 `textOverflow(options: TextOverflowOptions): TextAttribute;`；枚举 component/enums.d.ts:2795 `declare enum TextOverflow {`，成员 :2805 None、:2815 Clip、:2825 Ellipsis、:2835 MARQUEE。
- heightAdaptivePolicy：text.d.ts:742 `heightAdaptivePolicy(value: TextHeightAdaptivePolicy): TextAttribute;`；枚举 component/enums.d.ts:2938 `declare enum TextHeightAdaptivePolicy {`，成员 :2948 MAX_LINES_FIRST、:2958 MIN_FONT_SIZE_FIRST、:2968 LAYOUT_CONSTRAINT_FIRST。
- wordBreak：text.d.ts:793 `wordBreak(value: WordBreak): TextAttribute;`；枚举 component/enums.d.ts:4227 `declare enum WordBreak {`，成员 :4238 NORMAL = 0、:4249 BREAK_ALL = 1、:4261 BREAK_WORD = 2、:4273 HYPHENATION = 3。
- textAlign 枚举：component/enums.d.ts:2721 `declare enum TextAlign {`，成员 :2731 Center、:2741 Start、:2751 End。

### 11.8 CompositionLocal 等价物与 @Styles 之外的样式复用

`grep -rn 'CompositionLocal' D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets` 输出为空；`grep -rn 'ProvideTextStyle|LocalTextStyle|CompositionLocalProvider'` 同目录输出为空。SDK 的 component/ 与 api/ 下 `grep -rln '@Styles|@Extend'` 无声明文件命中（这些是 ArkTS 语言层装饰器，不在 .d.ts 声明中）。component/ 下可复用的样式对象命中限于 11.4 所列 alert_dialog.TextStyle 与 calendar_picker.PickerTextStyle。

**本项命令与原始输出摘录**

```
$ SDK="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets"
$ grep -n 'fontSize' "$SDK/component/text.d.ts" | head -20
136: * @param ... If **fontSize** is of the number type, the unit fp is  /  146: fontSize(value: number | string | Resource): TextAttribute;
$ grep -nE '^\s+(fontSize|fontWeight|fontFamily|fontStyle|lineHeight|letterSpacing|textAlign|maxLines|textOverflow)\(' "$SDK/component/text.d.ts"
146 / 262 / 528 / 239 / 416 / 615 / 354 / 545 / 511 （各方法声明行，见 11.2 表）
$ grep -rn 'setFontSizeScale' "$SDK/api/" | head -5
api/application/ApplicationContext.d.ts:563: setFontSizeScale(fontSizeScale: number): void;
$ grep -rn 'registerFont' "$SDK/api/" | head -5
api/@ohos.arkui.UIContext.d.ts:69: registerFont(options: font.FontOptions): void;
$ grep -rn 'TextStyle' "$SDK/component/" | head -10
component/alert_dialog.d.ts:307: declare interface TextStyle { / ...
$ grep -rn 'CompositionLocal' "$SDK"
（无输出）
```

## 第 12 项：文档引用是否站得住 + 未查到清单

### 12.1 文档命中原文与三档核对

命令 `grep -rn 'Typography\|typography\|排版\|字号' docs/ --include=*.md`，按文件分组。以下逐条给 文件:行号 与那一行原文，并对带数字/断言的说法给出三档核对结果。

**docs/ARCHITECTURE.md**

- :11 `...当前的取舍是：把保真预算全部投在「备份包能互通、正文能排版、目录能解析」上...`（无数字断言）。
- :81 原文：`同一种结构性劣势在**排版**上更彻底：上游 `LegadoTypography` 有 24 个语义槽位（`ui/theme/LegadoTheme.kt:85-119`），靠 `CompositionLocal` 自动继承，全仓引用 696 处却不需要在调用点声明任何东西；本地没有这一层，1,189 处 `fontSize(N)` 直接写字面量、用到 20 种字号，`components/UiTokens.ets` 的 9 个 `FONT_*` 常量只有 5 个真被消费。...`
  - 「24 个语义槽位，ui/theme/LegadoTheme.kt:85-119」：与代码相符（第 1 项，:85-115 共 24 个 val；:121-123 为 LocalLegadoTypography）。
  - 「全仓引用 696 处」：与代码相符（第 0 步 C 组，实测 696）。
  - 「1,189 处 fontSize(N)」：与代码不符（代码实际是 1282，本文写 1189，实测 1282）。
  - 「20 种字号」：与代码相符（第 0 步 A 组 20 种）。
  - 「9 个 FONT_* 常量只有 5 个真被消费」：与代码不符（代码实际是第 0 步 E 组：非零消费 6 个：FONT_SECTION_TITLE 4、FONT_ROW_TITLE 16、FONT_ROW_DETAIL 14、FONT_ROW_OPTION 10、FONT_LABEL_SMALL 1、FONT_INPUT 8；零消费 3 个）。
- :85 原文：`...上面排版、色位那两条是真受 ArkUI 的结构性限制（没有 `CompositionLocal` 等价物）；形变这条不受限，纯粹是没做。`
  - 「没有 CompositionLocal 等价物」：与代码相符（第 11 项 11.8，SDK 目录 grep 该词零命中；component/ 下无通用 Text 样式对象）。
- :103 `...备份包的读写与往返、TXT/EPUB 正文解析与排版、目录规则、替换净化...`（无排版数字断言）。

**docs/FEATURES.md**

- :33 `**布局设置**：30 余项，含封面宽度上限、列表封面宽度、标题行数/字号/居中/阴影、卡片底色日夜两套...`（无排版数字核对项）。
- :82 `**排版**：字号 5–50 逐级可调、行距/段距/首行缩进/左右边距、六种对齐...`（滑杆 5..50 与第 10 项 :895-900 相符）。
- :148 `- [ ] 字号从 5 拉到 50、行距与边距各拉到两端...`（清单项，非数字断言）。
- :374 原文：`- **排版没有语义阶梯。** 上游 `ui/theme/LegadoTheme.kt:85-119` 有 24 个槽位（headline/title/body/label × 三档 × 普通与 `Emphasized`），引用 **696 处 / 186 文件**。本地 `fontSize(N)` 字面量 **1,189 处、20 种字号**，`components/UiTokens.ets` 的 9 个 `FONT_*` 常量只有 5 个真被消费（`FONT_PAGE_TITLE` / `FONT_LABEL_SMALL` / `FONT_INPUT_LABEL` 零消费）。...`
  - 「24 个槽位」：与代码相符（第 1 项）。
  - 「696 处 / 186 文件」：与代码相符（第 0 步 C 组）。
  - 「1,189 处」：与代码不符（代码实际是 1282）。
  - 「20 种字号」：与代码相符。
  - 「只有 5 个真被消费」：与代码不符（代码实际是 6 个有消费）。
  - 「FONT_PAGE_TITLE 零消费」：与代码相符（第 0 步 E 组 0 处）。
  - 「FONT_LABEL_SMALL 零消费」：与代码不符（代码实际是 pages/ProfileSubPages.ets:5384 有 1 处）。本文写 0，实测 1。
  - 「FONT_INPUT_LABEL 零消费」：与代码相符（定义文件外 0 处）。
  - 文档未提的 FONT_PAGE_TITLE_COLLAPSED 实测同为 0 处（components/UiTokens.ets:15）。
- :381 `...完整粗测数据与判断见 [已知问题](../../../../../KNOWN-ISSUES.md) 的 KI-THEME5。`（无新数字）。

**docs/GLOSSARY.md**

- :15 原文：`**排版阶梯（typography scale）**：M3 按用途命名的 24 个文字槽位，headline / title / body / label 各三档（Large/Medium/Small），每档再分普通与 `Emphasized` 变体。...上游 `ui/theme/LegadoTheme.kt:85-119` 定义这套槽位，全仓引用 696 处；本地**没有这一层**，1,189 处 `fontSize(N)` 直接写字面量、用到 20 种字号...`
  - 「24 个槽位」「696 处」「20 种字号」：与代码相符（第 1 项、第 0 步 A/C 组）。
  - 「1,189 处」：与代码不符（代码实际是 1282）。
- :16 `_避免_：别把它和 `fontScale`（全局字号缩放 8..16）混为一谈——前者是「哪个槽位」，后者是「所有槽位放大多少倍」，本地两个都接了一部分但没打通`
  - 「fontScale 8..16」：与代码相符（data/ThemeSettingsRepository.ets:41-43 FONT_SCALE_MIN=8/MAX=16/DEFAULT=10；pages/Index.ets:3869 setFontSizeScale）。
  - 「排版阶梯」消费现状：上游引用 696 处；本地 UiTokens 的 9 个 FONT_* 常量中 6 个有消费、3 个零消费（第 0 步 E 组）。两侧取值分列如上。

**docs/KNOWN-ISSUES.md**

- :1486 `**KI-THEME5 除颜色/菜单取色/形状面板外，主题体系还有六块从未盘过；本条只做粗测，未逐行取证** —— 状态：**未修**。`
- :1490-1499 排版小节（标题 `### 一、排版（Typography）`）原文见下（整段 10 行）：

```
1490 ### 一、排版（Typography）
1491 
1492 上游有完整的语义阶梯，本地没有。
1493 
1494 - 上游 `ui/theme/LegadoTheme.kt:85-119` 定义 `data class LegadoTypography`，**24 个槽位**：headline / title / body / label 各三档（Large/Medium/Small），每档再加一个 `*Emphasized` 变体。
1495 - 引用面：`grep -rho "typography\.[a-zA-Z]*"` 共 **696 处**，分布在 **186 个文件**。用量前六：`bodySmall` 155 / `labelSmall` 104 / `bodyMedium` 97 / `labelMedium` 74 / `titleMedium` 45 / `titleSmall` 39。`*Emphasized` 变体合计约 130 处（`labelSmallEmphasized` 39 / `labelMediumEmphasized` 39 / `labelLargeEmphasized` 18 / `titleSmallEmphasized` 16 / `titleMediumEmphasized` 14 / `titleLargeEmphasized` 4）。
1496 - 本地：**没有排版层**。`fontSize(N)` 字面量 **1,189 处**，用到的字号有 **20 种**：14(311) / 13(206) / 12(177) / 11(123) / 16(98) / 15(88) / 10(50) / 18(39) / 20(37) / 17(21) / 9(10) / 19(7) / 32(5) / 8(3) / 24(3) / 23(3) / 28(2) / 26(2) / 22(2) / 48(1)。
1497 - `components/UiTokens.ets:13-29` 定义了 9 个 `FONT_*` 常量，但只有 5 个真被消费：`FONT_ROW_TITLE` 18 处 / `FONT_ROW_DETAIL` 14 / `FONT_ROW_OPTION` 10 / `FONT_INPUT` 8 / `FONT_SECTION_TITLE` 5；`FONT_PAGE_TITLE`、`FONT_LABEL_SMALL`、`FONT_INPUT_LABEL` 三个**零消费**。
1498 - 后果：同一层级的东西在不同页面大小不一。上游靠 24 个槽位保证「所有分组标题一样大、所有说明文字一样小」，本地靠 1,189 处手写数字维持。
1499 - 关联：`fontScale`（全局字号缩放 8..16，默认 10）本地是真接的 —— `entry/src/main/ets/pages/Index.ets:3839` 调 `setFontSizeScale(scale)`，`AppFontSettings.ets` 与 `Index.ets:3867-3872` 用 `getFont().registerFont` + `setFont` 换应用字体。这一层与排版阶梯是两件事，不要混为一谈。
```

逐项核对：

- :1494「24 个槽位」：与代码相符。
- :1495「696 处 / 186 文件」及六个槽位处数：与代码相符；「*Emphasized 合计约 130 处」与第 3 项实测非零合计 135 处（39+39+18+16+14+4+3+2+2+1）对照，本文写约 130，实测 135。
- :1496「1,189 处」：与代码不符（代码实际 1282）。20 种字号逐值核对（本文写法 → 实测）：14(311→321)、13(206→231)、12(177→199)、11(123→130)、16(98→102)、15(88→106)、10(50→50)、18(39→46)、20(37→37)、17(21→22)、9(10→10)、19(7→8)、32(5→5)、8(3→3)、24(3→3)、23(3→3)、28(2→2)、26(2→实测无 26，另有 27(1))、22(2→2)、48(1→1)。
- :1497「9 个 FONT_* 常量、5 个真被消费」：与代码不符（实测 6 个有消费）：FONT_ROW_TITLE 16（本文写 18，实测 16）/ FONT_ROW_DETAIL 14（相符）/ FONT_ROW_OPTION 10（相符）/ FONT_INPUT 8（相符）/ FONT_SECTION_TITLE 4（本文写 5，实测 4）；「FONT_PAGE_TITLE 零消费」与代码相符；「FONT_LABEL_SMALL 零消费」与代码不符（ProfileSubPages.ets:5384 有 1 处）；「FONT_INPUT_LABEL 零消费」与代码相符；FONT_PAGE_TITLE_COLLAPSED 同为 0（文档未列）。
- :1499「Index.ets:3839 调 setFontSizeScale(scale)」：与代码不符（代码实际是 pages/Index.ets:3869）；「3867-3872 registerFont」：与代码不符（代码实际是 pages/Index.ets:3896）；「fontScale 8..16 默认 10」：与代码相符（data/ThemeSettingsRepository.ets:41-43）。

**docs/CODE-CONVENTIONS.md**

- :230 原文：`字号、行高、字重、间距、内边距、圆角、颜色（含透明度）、动画时长与缓动曲线、图标尺寸、触控热区、层叠顺序、文案措辞，全部照抄上游声明。差 1sp、差 1dp、差一个字数都算与原版不一致。`
  - 核该文档内有无「字号必须用令牌 / 不许写字面量」这类可执行约定：未查到。`grep -rn '令牌\|字面量\|FONT_' docs/CODE-CONVENTIONS.md` 输出见本节命令摘录；:230 只写「照抄上游声明」，无令牌或字面量约束句。
- :246 `| 底栏动作文字字号 | `labelSmall` = 11sp（上游 `ReadBookMenuBarBottom.kt`） | 10 | ... |`（含字号数值，属对照表样例）。
- :254 `| 阅读域底栏文字 | 11sp → 10 号，理由「被裁」 | 处理按钮宽度分配，字号保持 11sp |`。

其它命中文件（按 grep 分组）：docs/BACKUP-RESTORE.md:311、docs/dev/reader-configuration-completion-plan.md:9/13/14/20/26/30/31、docs/e-reference/BACKUP-RESTORE.md:26、docs/e-reference/READER.md:7、docs/e-reference/UI-PARITY.md:7、docs/e-reference/VALIDATION.md:30、docs/history/android-analysis/ANDROID-COMPOSE-STRUCTURE.md:93、docs/history/android-analysis/HOME-UI-BASELINE.md:1/3/5/37/44/50/52/69/95、docs/history/evidence/* 多行（备份配置门控、CURRENT 快照等）。这些行含「字号」「排版」字样；其中带数值的逐条摘录见本节开头 grep 输出摘录（超 40 行已截断），本清单不再逐条展开非 KI-THEME5 的历史证据文件。

### 12.2 未查到清单

| 查了什么 | 用了什么命令 | 输出是什么 |
| --- | --- | --- |
| miuix TextStyles 类源码 | find ~/.gradle /c/Users/Frigirea/.gradle /c/Users /d /n/HarmonyProjects -iname '*miuix-core*' -o -iname 'TextStyles*' | 无输出 |
| 上游 LocalLegadoTypography.current 前缀引用 | grep -rhoE '(LegadoTheme\|MaterialTheme\|LocalLegadoTypography\.current)\.typography\.[a-zA-Z]+' | 该前缀 0 处 |
| ArkUI 通用可复用 Text 样式对象 | grep -rn 'TextStyle\|StyleOptions\|TextOptions' SDK/component/ + grep -rn 'CompositionLocal\|ProvideTextStyle\|LocalTextStyle\|CompositionLocalProvider' SDK/ | 只有 alert_dialog.TextStyle（仅 wordBreak）与 PickerTextStyle；CompositionLocal 系列零命中 |
| CODE-CONVENTIONS 内字号令牌/字面量可执行约定 | grep -rn '令牌\|字面量\|FONT_' docs/CODE-CONVENTIONS.md | 无相关命中（仅 :230 照抄上游声明） |
| 本地 letterSpacing 方法调用 45 处 | grep -rhoE '\.letterSpacing\(' --include=*.ets . | wc -l | 1（本文写 45，实测 1） |
| 上游 titleSmall 的 Bold 注释在运行时是否生效 | 查 Typography.kt:30 与 Miuix TextStyles 源码 | Typography.kt:30 为注释且无 .copy(fontWeight)；TextStyles 源码未查到，运行时值未查到 |

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos
$ grep -rn 'Typography\|typography\|排版\|字号' docs/ --include=*.md | head -40
docs/ARCHITECTURE.md:81: ...1,189 处 fontSize(N)...20 种字号...9 个 FONT_* 常量只有 5 个真被消费
docs/ARCHITECTURE.md:85: ...没有 CompositionLocal 等价物...
docs/FEATURES.md:374: ...696 处 / 186 文件...1,189 处、20 种字号...FONT_PAGE_TITLE / FONT_LABEL_SMALL / FONT_INPUT_LABEL 零消费
docs/GLOSSARY.md:15: ...24 个槽位...696 处...1,189 处...20 种字号
docs/CODE-CONVENTIONS.md:230: 字号、行高、字重...全部照抄上游声明...
docs/KNOWN-ISSUES.md:1486: **KI-THEME5 ...**
（以上为前 40 行截断，完整分组见 12.1）
$ grep -n 'KI-THEME5' docs/KNOWN-ISSUES.md
1486:**KI-THEME5 ...** / 1755:关联：KI-THEME2...
```

## 汇总表

| # | 项 | 核心数字 | 关键锚点（文件:行号，最多 3 个） | 未查到条数 |
| --- | --- | --- | --- | --- |
| 0 | 基线与关键词 | 本地1282/77；上游696/186/20；FONT消费0/0/4/16/14/10/1/8/0 | N:/.../UiTokens.ets:13-29；typography槽位分布 | 0 |
| 1 | 上游排版体系 | 24槽位；15 M3槽；10种sp；12个Emphasized定义 | legado-with-MD3/.../LegadoTheme.kt:85-115；Typography.kt:18-40/95-123 | 1（miuix TextStyles源码） |
| 2 | 引用面三层 | 677/19/0；五类处数320/146/135/79/16；TOP1 29处 | .../ui/theme/Typography.kt:34/36；20处sp文件 | 0 |
| 3 | Emphasized | 非零11个槽；引用合计135；FontWeight 6值(28/17/14/3/2/1) | .../SectionTitle.kt:17；AppTabRow.kt:90；CollapsibleHeader.kt:67 | 0 |
| 4 | 本地排版层 | UiTokens 83行/9常量/6个有消费；其它字号常量14条 | .../components/UiTokens.ets:13-29；ProfileSubPages.ets:5384 | 0 |
| 5 | 字面量盘面 | 1282处/20值；TOP1 235/6404；孤值8/22-28/48共14处 | .../pages/ProfileSubPages.ets:235；ReaderSettingsPage.ets:167 | 0 |
| 6 | 同语义实例 | 五类语义：A7行/B9行/C5行/D5行/E6行；字号12/20/16/14等 | .../AppBackupSettingsPage.ets:97；ThemeSettingsPage.ets:543；ReaderPage.ets:8574 | 0 |
| 7 | 字重行高字距 | fontWeight173/lineHeight33/letterSpacing方法1/fontFamily5 | .../ReaderPage.ets:5373-5374；Index.ets:3869/3896 | 1（letterSpacing45处口径） |
| 8 | 文本完整性 | maxLines149/36文件；textOverflow91/28；textAlign158/29；Text1258 | .../BookInfoPage.ets:967；CatalogPage.ets:856 | 0 |
| 9 | 阅读域对照 | 上游约48字段；本地约40字段；三处默认值不同(20/24,12/10,2/6) | .../ReadBookConfig.kt:573/583；ReaderSettingsRepository.ets:830-832 | 0 |
| 10 | 阅读域单位链 | 3处Canvas fontSize；1处fp2px(1)来源；字号滑杆5..50 | .../ReaderTextLayoutEngine.ets:52-61/112；ReaderCanvasSurface.ets:1437 | 1（3243锚点实测3247） |
| 11 | SDK边界 | text.d.ts 14个属性方法；FontWeight 6成员；枚举4类 | SDK/component/text.d.ts:136/146；component/enums.d.ts:2650 | 0 |
| 12 | 文档核对 | 6处数字与代码不符；18处相符；未查到清单6条 | docs/ARCHITECTURE.md:81；docs/FEATURES.md:374；KNOWN-ISSUES.md:1496 | 6 |

## 编码自查

写完执行：

```bash
python -c "
b = open(r'N:\HarmonyProjects\tmp\typography-evidence.md','rb').read()
print('BOM', b[:3] == b'\xef\xbb\xbf', 'CRLF', b.count(b'\r\n'), 'LF', b.count(b'\n'))
"
```

自查输出（实测）：`BOM False CRLF 0 LF 1617`。