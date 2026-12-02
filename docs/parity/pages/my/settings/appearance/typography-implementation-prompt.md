# 排版（Typography）语义层 —— 实现提示词

> 本文是**给实现方的施工指令**，不是给验收方看的报告。前置材料是 `N:\HarmonyProjects\tmp\typography-evidence.md`（1617 行，含每条的 文件:行号 与命令输出）。本文每个数字都引自那份材料或我复核后的实测值，出冲突以本文的复核值为准。
>
> **写作时点基线**：本地 `legado-with-md3-harmonyos` HEAD `19bc35f`（比取证时的 `60c50a0` 又多两个提交：`1525440`、`19bc35f`，都是 docs）；上游 `legado-with-MD3` HEAD `bba5c64`。两个仓库本轮都没改。

---

## 零、先看这一节：这份活儿真正的难点在哪

不是「把 1282 个数字换成常量」。真难点是三条：

1. **上游的 24 个槽位是靠 `CompositionLocal` 隐式继承的，ArkUI 没有这个机制**。SDK 全目录 `grep -rn 'CompositionLocal'` 零命中，`ProvideTextStyle` / `LocalTextStyle` / `CompositionLocalProvider` 同样零命中。所以本地无论怎么做，调用点都必须**显式**写出槽位名。这意味着「像上游一样一处定义、处处自动继承」这个目标**在 ArkUI 上不可能达成**——能达成的上限是「一处定义数值，调用点写一个短名字」。这一点先接受，别在设计里假装能绕过。

2. **ArkUI 没有 em 单位**。上游行高是 `(reference.lineHeight.value / reference.fontSize.value).em`（`Typography.kt:90`），一个相对比例，字号一改行高自动跟。ArkUI 的 `lineHeight` 收 `number | string | Resource`，数字单位是 fp，字符串支持 "10" / "10fp" 这类，**不支持 em**（`component/units.d.ts` 全文搜 em 零命中）。所以本地必须把「比例 × 字号」在令牌里算成绝对 fp 值。好消息是本地已有全局 `setFontSizeScale`（`pages/Index.ets:3869`），fp 会被它缩放，所以绝对 fp 的行为和 em 一致——**这条要写进注释，否则后来人会以为丢了响应式**。

3. **本地 1282 处字面量里，有 106 处是 15 号字，而上游 10 个 sp 值里没有 15**。这是本次改造唯一真正需要拍板的取舍，见第五节。

---

## 一、事实基线（施工前必须记住的 22 个数）

### 1.1 上游那套

| 项 | 值 | 锚点 |
| --- | --- | --- |
| `LegadoTypography` 槽位数 | **24**（headline/title/body/label 各 3 档 × 普通 + `*Emphasized`） | `ui/theme/LegadoTheme.kt:85-115` |
| 有无 display 类 | **无** | 同上 |
| M3 侧的槽位数 | 15（display/headline/title/body/label 各 3 档） | `ui/theme/Typography.kt:18-40` |
| 去重后的字号集合 | **10 个**：11、12、13、14、16、17、18、20、24、32 | `Typography.kt:19-39` 的 15 条 .sp 注释 |
| `*Emphasized` 变体定义 | 12 条 `.copy(fontWeight = FontWeight.Medium)` | `Typography.kt:99/101/103/105/107/109/111/113/115/117/119/121` |
| `*Emphasized` 实际引用 | **138 处**（10 个槽位非零） | grep 命令见取证材料第 3 项（材料写 135，实测 138） |
| `typography.X` 总引用 | **696 处 / 186 文件** | 取证材料第 0 步 C 组 |
| 前缀归属 | `LegadoTheme.typography` 677 / `MaterialTheme.typography` 19 / `LocalLegadoTypography.current` 0 | 取证材料 2.1 |
| 直写 `fontSize = N.sp` | **20 处** | 取证材料 2.5 |
| `TextStyle(` 直接构造 | 11 处 | 取证材料 2.6（任务文写 13，实测 11） |
| miuix 版本 | `0.9.4` | `gradle/libs.versions.toml:98` |
| material3 版本 | `1.5.0-beta01` | `gradle/libs.versions.toml:57` |

### 1.2 本地这盘

| 项 | 值 | 锚点 |
| --- | --- | --- |
| `.fontSize(数字)` | **1282 处** | 取证材料第 0 步 A 组（文档写 1,189，实测 1282） |
| 用到的字号种类 | **20 种** | 同上 |
| `.fontSize(变量)` | **77 处** | 第 0 步 B 组 |
| 含字面量的文件数 | **53**（全仓 253 个 .ets） | 本次复核 grep -rlE |
| 按目录 | `pages/` 1254、`components/` 28、其余 0 | 第 4.5 项 |
| `UiTokens.ets` 的 `FONT_*` | **9 个**，真正有消费 **6 个**，零消费 **3 个** | 第 4.2 项 |
| 零消费的三个 | `FONT_PAGE_TITLE`(28)、`FONT_PAGE_TITLE_COLLAPSED`(20)、`FONT_INPUT_LABEL`(13) | `components/UiTokens.ets:13/15/29` |
| 只被 1 个文件消费 | `FONT_LABEL_SMALL` → `pages/ProfileSubPages.ets:5384` | 第 4.2 项 |
| import `UiTokens` 的文件 | **12 个**（8 个 components/settings/ + 4 个 pages/） | 第 4.3 项 |
| 其它字号常量定义 | **14 条**（ProfileUiMetrics.ets 5 条、TopBar.ets 3 条、UiMenu.ets 1 条、BookInfoEditPage.ets 2 条、ThemeSettingsRepository.ets 3 条） | 第 4.4 项 |
| `.fontWeight(` | **173 处**：Medium 129 / Bold 25 / Regular 8 / 三元 11 | 第 7.1 项 |
| `.lineHeight(` | **33 处** | 第 7.3 项 |
| `.letterSpacing(` 方法调用 | **1 处**（`pages/ReaderPage.ets:5374`） | 第 7.5 项（任务文写 45，实测 1） |
| `.fontFamily(` | **5 处** | 第 7.6 项 |
| `.maxLines(` / `.textOverflow(` / `.textAlign(` | 149 / 91 / 158 | 第 8.1 项 |
| wordBreak / heightAdaptivePolicy / textCase / decoration | 0 / 0 / 0 / 1 | 第 8.1 项 |
| `Text(` 总数 | 1258 | 第 8.2 项 |
| `.font({...})` 批量写法 | **0 处** | 第 5.5 项 |
| 项目 SDK | `compatibleSdkVersion` / `targetSdkVersion` 都是 `6.0.0(20)` | `build-profile.json5:6-7` |

### 1.3 20 个字号值的完整分布（迁移的靶子）

| 字号 | 处数 | 上游有对应？ |
| --- | --- | --- |
| 14 | 321 | 有（titleSmall / labelLarge） |
| 13 | 231 | 有（labelMedium） |
| 12 | 199 | 有（bodySmall） |
| 11 | 130 | 有（labelSmall） |
| **15** | **106** | **无** ← 见第五节 |
| 16 | 102 | 有（titleMedium / bodyMedium） |
| 10 | 50 | **无** |
| 18 | 46 | 有（titleLarge） |
| 20 | 37 | 有（headlineSmall / displaySmall） |
| 17 | 22 | 有（bodyLarge） |
| 9 | 10 | **无** |
| 19 | 8 | **无** |
| 32 | 5 | 有（headlineLarge / displayLarge） |
| 8 | 3 | **无** |
| 24 | 3 | 有（headlineMedium / displayMedium） |
| 23 | 3 | **无** |
| 28 | 2 | **无**（这是 FONT_PAGE_TITLE 的值） |
| 22 | 2 | **无** |
| 48 | 1 | **无** |
| 27 | 1 | **无** |

合计 1282。上游 10 个值**全部在本地出现**（交集 = 上游全集），本地另有 10 个值上游没有：8、9、10、15、19、22、23、27、28、48。这 10 个值合计 **196 处**。

---

## 二、目标产物

新增**一个**文件：`entry/src/main/ets/components/typography/TypographyTokens.ets`（目录新建）。

它要 export 四类东西：

1. **24 个槽位常量**，名字与上游 `LegadoTypography` 字段逐一对应，全部 UPPERCASE_SNAKE；
2. **每个槽位的行高常量**（ArkUI 无 em，必须预乘）；
3. **一个 `TextStyleToken` 接口**，把「字号 + 行高 + 字重」打包，供 `AttributeModifier` 或 `.font({...})` 消费；
4. **一张 `resolveTextStyle(slot)` 查表函数**，让调用点能用一个槽位名同时拿到三件套。

**不要**动 `components/UiTokens.ets`（理由见第七节）；新文件与它并存，各自管各自的语义面。

---

## 三、施工前的三个探针（不验就动手，后面全是返工）

这三条在 ArkUI 上的行为**项目内没有既有实测**，取证材料也没覆盖。必须先写探针跑一遍，把结论贴进 `docs/KNOWN-ISSUES.md` 的排版段。

### 探针 A：`@Extend` 能不能跨文件用

现状：全仓只有 1 处 `@Extend`，在 `pages/ReadAloudPlayerPage.ets:11`，就地定义就地用：

    @Extend(Text)
    function playerText(size: number, color: string, weight: FontWeight): void {
      .fontSize(size)
      .fontColor(color)
      .fontWeight(weight)
    }

已知的**反面**证据在 `docs/KNOWN-ISSUES.md:1609`：`@AnimatableExtend` 装饰的函数**必须**与使用它的 `build()` 在同一文件，抽到 `ProbeShared.ets` 后 import 会报 `Property 'animatablePoints' does not exist on type 'PolygonAttribute'` 与 `File '...ProbeShared.ets' is not a module`。根因是二者用了不同的 Map：`@Extend` 走**模块级**全局 Map（`_component_map.EXTEND_ATTRIBUTE`），`@AnimatableExtend` 走**文件级** Map（`storedFileInfo.getCurrentArkTsFile().animatableExtendAttribute`）。

**推论**：`@Extend` 跨文件**理论上可以**，但项目内**从未验证过**。探针要验的是：
1. 在 `components/typography/TextExtend.ets` 定义 `@Extend(Text) function slotTitleMedium(v: TextStyleToken)`；
2. 在 `pages/XXX.ets` 里 import 这个函数（**注意：ArkTS 里 @Extend 不是普通函数，能否 import 本身就是待验项**）；
3. 编译 + 上机看字号是否真的变。

如果验不通：`@Extend` 这条路对整个仓作废，只能走探针 B 或 C。**别猜，跑。**

### 探针 B：`AttributeModifier` 在 Text 上

SDK 侧依据是充分的：`TextAttribute extends CommonMethod<TextAttribute>`（`component/text.d.ts:92`），`CommonMethod` 有 `attributeModifier(modifier: AttributeModifier<T>): T`（`component/common.d.ts:22368`），`AttributeModifier<T>` 定义在 `component/common.d.ts:16148`，@since 11，本项目 API 20 可用。`applyNormalAttribute?(instance: T): void`（:16168）是入口。

要验的是**实际效果与开销**：
1. 写一个 `class SlotTitleMedium implements AttributeModifier<TextAttribute>`，applyNormalAttribute 里设 fontSize / lineHeight / fontWeight；
2. 在 `Text('x').attributeModifier(new SlotTitleMedium())` 用；
3. 上机确认**字号、行高、字重三者都生效**（行高最容易漏，因为 .lineHeight 在 TextAttribute 上）；
4. 量一次首屏耗时，确认没有明显劣化（每处 new 一个 class 实例）。

这条是**最正规**的路径：类型安全、可传参、可组合、能被 IDE 补全，且不依赖任何未文档化的 loader 行为。

### 探针 C：`.font({ size, weight, family })` 一次设三件

text.d.ts:103 `font(value: Font): TextAttribute`（@since 10），text.d.ts:119 `font(fontValue: Font, options?: FontSettingOptions)`（@since 12）。`Font` 接口在 `component/units.d.ts:2021`，字段 `size?: Length`（:2031，数字单位 fp）、`weight?: FontWeight | number | string`（:2042）、`family?: string | Resource`（:2053）、`style?: FontStyle`（:2063）。

**关键缺口**：`Font` 接口**没有 lineHeight 字段**。所以 `.font({...})` 只能设字号 / 字重 / 字体族，行高仍得单独 `.lineHeight()`。这条决定了它不能独立承担槽位表达——**除非**你接受行高走第二行。

另外 `FontSettingOptions`（`component/text_common.d.ts:1510`）只有一个字段 `enableVariableFontWeight?: boolean`，用途是让 fontWeight 接受 100–900 的非整百值。**这条对本次改造有用**：上游 `resolveWeight` 会把 `textBold=500` 原样返回（`LegacyReaderPaginationStyleFactory.kt:113-118`，in 100..900 -> configured），本地要给 500 就必须开这个开关。

### 探针结论怎么用

| 探针 | 通过 | 不通过 |
| --- | --- | --- |
| A `@Extend` 跨文件 | 调用点最短（.slotTitleMedium()），但只对 Text 有效，且参数只能是简单类型 | 整条弃用 |
| B `AttributeModifier` | **首选**。类型安全、可组合、能进 Builder | 退回 C |
| C `.font({...})` + `.lineHeight()` | 永远可用，但两行 | — |

**默认路线：B 为主，C 作为不需要行高的场景的快捷方式。A 只在探针通过且团队偏好短语法时用。**
---

## 四、24 个槽位的完整数值表（本文的核心交付物）

### 4.1 怎么算出来的

上游链路是三跳：

**第一跳**（`Typography.kt:68-93`）：给每个 miuix 样式设行高比 —— `lineHeight = (reference.lineHeight.value / reference.fontSize.value).em`（:90）。reference 是 M3 `Typography()` 无参构造的对应槽位。

**第二跳**（`Typography.kt:18-40`）：把 miuix 样式映射到 15 个 M3 槽位，注释里写了每个的字号。

**第三跳**（`Typography.kt:95-123`）：`toLegadoTypography()` 从 15 个 M3 槽位派生 24 个 Legado 槽位，`*Emphasized` = 同名 `.copy(fontWeight = FontWeight.Medium)`。

所以每个 Legado 槽位的**字号** = 它上游 miuix 源样式的字号；**行高** = 该字号 × 该 miuix 源样式绑定的行高比。

### 4.2 行高比的来源与它的可信度（必须标注）

M3 `Typography()` 无参构造的默认行高比来自 Material3 官方规范：

| M3 槽位 | fontSize | lineHeight | 比 |
| --- | --- | --- | --- |
| displayLarge | 57 | 64 | 1.1228 |
| displayMedium | 45 | 52 | 1.1556 |
| displaySmall | 36 | 44 | 1.2222 |
| headlineLarge | 32 | 40 | **1.25** |
| headlineMedium | 28 | 36 | **1.2857** |
| headlineSmall | 24 | 32 | **1.3333** |
| titleLarge | 22 | 28 | **1.2727** |
| titleMedium | 16 | 24 | **1.5** |
| titleSmall | 14 | 20 | **1.4286** |
| bodyLarge | 16 | 24 | **1.5** |
| bodyMedium | 14 | 20 | **1.4286** |
| bodySmall | 12 | 16 | **1.3333** |
| labelLarge | 14 | 20 | **1.4286** |
| labelMedium | 12 | 16 | **1.3333** |
| labelSmall | 11 | 16 | **1.4545** |

**可信度声明（这一条不许省）**：上表是 Material3 公开规范值。取证时在本地找 material3 源码**没找到** —— `~/.gradle` 不存在、`find /c/Users/Frigirea/.gradle -iname '*material3*'` 无输出、上游 `app/build` 目录不存在。**所以这张表无法从本地依赖源码核到。** 实现时必须在真机上量一次真实行高，对不上就以上机值为准，并把实测值写回注释。

### 4.3 miuix 样式 → 行高比的绑定（Typography.kt:68-86 原文对应）

| miuix 样式 | 绑定的 M3 reference | 行高比 |
| --- | --- | --- |
| `main` | bodyLarge | 1.5 |
| `paragraph` | bodyLarge | 1.5 |
| `body1` | bodyMedium | 1.4286 |
| `body2` | bodySmall | 1.3333 |
| `button` | labelLarge | 1.4286 |
| `footnote1` | labelMedium | 1.3333 |
| `footnote2` | labelSmall | 1.4545 |
| `headline1` | titleMedium | 1.5 |
| `headline2` | titleMedium | 1.5 |
| `subtitle` | titleSmall | 1.4286 |
| `title1` | headlineLarge | 1.25 |
| `title2` | headlineMedium | 1.2857 |
| `title3` | headlineSmall | 1.3333 |
| `title4` | titleLarge | 1.2727 |

**注意 labelLarge 与 labelMedium 共用一个 miuix 源**：`labelLarge = miuixStyles.footnote1.copy(fontSize = 14.sp)`（`Typography.kt:36`）、`labelMedium = miuixStyles.footnote1`（:37）。`footnote1` 的行高比绑定的是 labelMedium 的 1.3333。**`copy(fontSize = 14.sp)` 会把 14 与 1.3333 组合**，得行高 18.67 —— 不是 labelLarge 自己的 1.4286。这一点极易算错，原文就在 :36-37。

### 4.4 24 个槽位的最终数值表

推导：字号来自 `Typography.kt:19-39` 的 miuix 源；行高 = 字号 × 4.3 表里该 miuix 源的行高比。

| # | Legado 槽位 | 上游行号 | 字号(fp) | 行高比 | **行高(fp)** |
| --- | --- | --- | --- | --- | --- |
| 1 | `headlineLarge` | LegadoTheme.kt:86 | 32 | 1.25（title1） | **40** |
| 2 | `headlineLargeEmphasized` | :87 | 32 | 1.25 | **40** |
| 3 | `headlineMedium` | :88 | 24 | 1.2857（title2） | **30.86** |
| 4 | `headlineMediumEmphasized` | :89 | 24 | 1.2857 | **30.86** |
| 5 | `headlineSmall` | :90 | 20 | 1.3333（title3） | **26.67** |
| 6 | `headlineSmallEmphasized` | :91 | 20 | 1.3333 | **26.67** |
| 7 | `titleLarge` | :93 | 18 | 1.2727（title4） | **22.91** |
| 8 | `titleLargeEmphasized` | :94 | 18 | 1.2727 | **22.91** |
| 9 | `titleMedium` | :95 | 16 | 1.5（headline2） | **24** |
| 10 | `titleMediumEmphasized` | :96 | 16 | 1.5 | **24** |
| 11 | `titleSmall` | :97 | 14 | 1.4286（subtitle） | **20** |
| 12 | `titleSmallEmphasized` | :98 | 14 | 1.4286 | **20** |
| 13 | `bodyLarge` | :101 | 17 | 1.5（paragraph） | **25.5** |
| 14 | `bodyLargeEmphasized` | :102 | 17 | 1.5 | **25.5** |
| 15 | `bodyMedium` | :103 | 16 | 1.4286（body1） | **22.86** |
| 16 | `bodyMediumEmphasized` | :104 | 16 | 1.4286 | **22.86** |
| 17 | `bodySmall` | :105 | 12 | 1.3333（body2） | **16** |
| 18 | `bodySmallEmphasized` | :106 | 12 | 1.3333 | **16** |
| 19 | `labelLarge` | :108 | 14 | 1.3333（footnote1 copy 14） | **18.67** |
| 20 | `labelLargeEmphasized` | :109 | 14 | 1.3333 | **18.67** |
| 21 | `labelMedium` | :110 | 13 | 1.3333（footnote1） | **17.33** |
| 22 | `labelMediumEmphasized` | :111 | 13 | 1.3333 | **17.33** |
| 23 | `labelSmall` | :112 | 11 | 1.4545（footnote2） | **16** |
| 24 | `labelSmallEmphasized` | :113 | 11 | 1.4545 | **16** |

**去重后的字号仍是 10 个**：11、12、13、14、16、17、18、20、24、32。
**去重后的行高是 11 个**：16、17.33、18.67、20、22.86、22.91、24、25.5、26.67、30.86、40。

字重：普通槽位照上游默认（不设 = Normal）；`*Emphasized` 一律 `FontWeight.Medium`。

---

## 五、本地 20 个值 → 24 槽位的映射决策

### 5.1 三类情况

**A 类：精确命中上游字号（10 个值 / 1086 处）** —— 直接对号，无争议。

| 本地 | 处数 | 落到哪个槽位 | 依据 |
| --- | --- | --- | --- |
| 14 | 321 | `labelLarge`（18.67）或 `titleSmall`（20） | 按语义分，见 5.2 |
| 13 | 231 | `labelMedium` | 唯一命中 13 |
| 12 | 199 | `bodySmall` | 唯一命中 12 |
| 11 | 130 | `labelSmall` | 唯一命中 11 |
| 16 | 102 | `titleMedium` 或 `bodyMedium` | 按语义分，见 5.2 |
| 18 | 46 | `titleLarge` | 唯一命中 18 |
| 20 | 37 | `headlineSmall` | 唯一命中 20 |
| 17 | 22 | `bodyLarge` | 唯一命中 17 |
| 32 | 5 | `headlineLarge` | 唯一命中 32 |
| 24 | 3 | `headlineMedium` | 唯一命中 24 |

**B 类：上游没有，但语义明确** —— 见 5.3。
**C 类：孤值（1–3 处）** —— 见 5.4。

### 5.2 同号但语义不同的两处，得靠上下文分

**14 号字 321 处**横跨两种语义：
- **设置行主标题**语义 → `titleSmall`（14 / 20）。本地参照 `FONT_ROW_TITLE` 是 16，但页面层大量写 14（取证材料第 6 项 B 类实测分布 `{16: 4, 14: 3, 13: 2}`）。
- **标签 / 按钮**语义 → `labelLarge`（14 / 18.67）。

**16 号字 102 处**同样：
- **标题 / 行主标题** → `titleMedium`（16 / 24）
- **正文** → `bodyMedium`（16 / 22.86）

**这两组的唯一区别是行高（20 vs 18.67、24 vs 22.86），差 1.33 / 1.14 fp。** 肉眼在单行上看不出来，只在多行折行时暴露。

**建议的判定规则（写进迁移脚本）**：
1. `Text` 上有 `.maxLines(1)` 或 `.textOverflow` → 单行，两者等价，一律取**行高较小的那个**（`labelLarge` / `bodyMedium`），避免撑高行。
2. `Text` 绑定的是 `this.detail` / `this.message` / `book.description` / `chapter.title` 这类可变长文本 → 取**行高较大的那个**（`titleSmall` / `titleMedium`）。
3. 判断不了 → 取行高较大的那个，并在批次记录里标 待人工确认。

### 5.3 B 类：106 处 15 号字怎么归（本批最大单点取舍）

**事实**：
- 15 号字 106 处，分布 31 个文件，最集中 `pages/ProfileSubPages.ets` 37 处。
- 抽样看语义（`pages/ProfileSubPages.ets:705/793/797/799/824/826/852/869/878/989`）：
  - `Text('启用').fontSize(15)` → 设置行右侧当前值
  - `Text('取消').fontSize(15)` / `Text('确定').fontSize(15)` / `Text('导入').fontSize(15)` / `Text('拉取').fontSize(15)` → **按钮**
  - `Text(label).fontSize(15)...layoutWeight(1)` → 设置行主标题
  - `.fontSize(15)...placeholderColor(...)` → 输入框内文字
  - `Text(option).fontSize(15)` → 下拉选项
- 上游相邻档位：14（`titleSmall` / `labelLarge`）与 16（`titleMedium` / `bodyMedium`）。**15 正好夹在中间，两边都不是。**

**三个可选做法，各有权衡，选一个写进决策记录**：

| 做法 | 做什么 | 代价 |
| --- | --- | --- |
| **甲：分成两档** | 按钮 / 输入框 / 选项 → 归 14（`labelLarge`）；设置行主标题 / 右侧值 → 归 16（`titleMedium`） | 需逐处判定 106 次；按钮会小 1fp |
| **乙：一律归 16** | 全 106 处 → `titleMedium`（16 / 24） | 全仓按钮集体大 1fp，输入框大 1fp |
| **丙：保留 15 作为本地第 25 个槽位** | 新增 `LOCAL_BODY_COMPACT = 15`，注明「上游无对应，本地补充」 | 破坏「24 槽位 = 上游全集」的对齐承诺 |

**我倾向甲**，理由是：15 在本地承担的正是上游 `CreateSettingItem` 那一层「行主文字」的角色，上游那个角色就是 `titleMedium`(16)；而按钮在本地是自绘的、上游用 `Button` 组件（M3 按钮默认 `labelLarge`=14）。但这**必须你拍板**，因为它是产品视觉决策，不是技术事实。

**其余 B 类值**（10 / 9 / 19 / 23 / 28 / 22 / 48 / 27，合计 90 处）：
- **10 号（50 处）**：实测 31 处在 `pages/ReaderSettingsPage.ets`（阅读设置页的参数说明小字）、7 处 `pages/CatalogPage.ets`、3 处 `pages/ReaderSearchPage.ets`、2 处 `components/ReadRecordHeatmap.ets`（热力图日期标签）+ 其它零散。归 `labelSmall`(11) 大 1fp；归 `bodySmall`(12) 大 2fp。实测 `pages/ReaderSettingsPage.ets:1878` 是「滑动翻页阈值（0 = 系统默认值）」这类提示语。建议归 `labelSmall`，接受 +1fp。**注意 `components/ReadRecordHeatmap.ets` 的 2 处是数据可视化标签，密度敏感，变大 1fp 可能挤行，单独看。**
- **9 号（10 处）**：`components/BookCover.ets:255/262/341` 是封面上的「缺正文」「已加密」角标。特殊场景，建议保留 `LOCAL_COVER_BADGE`，不进 24 槽位体系。
- **19 号（8 处）**：实测全部是**弹层/抽屉的标题**（`pages/BookshelfPage.ets:856/1333/1422/1898`「删除所选书籍」「分组管理」「书架布局」、`pages/ChangeSourceSheet.ets:117`「换源」、`pages/ReaderMarkingEditor.ets:432`「划线与笔记」、`pages/ReaderBookmarkEditor.ets:34`、`pages/BookInfoPage.ets:927`）。上游这类没有专门槽位——M3 弹层标题走 `headlineSmall`(24) 或 `titleLarge`(22)，19 比两者都小。建议归 `titleLarge`(18)，差 1fp，方向是变小。**注意别和 lineHeight 的 19 混**（第 7.3 项 33 处 lineHeight 里也有 19、20、21 这些值）。
- **23 / 27 / 22 / 48 / 28**：孤值，见 5.4。

### 5.4 C 类：孤值逐处看

| 字号 | 处数 | 锚点 | 处理建议 |
| --- | --- | --- | --- |
| 48 | 1 | `pages/ReadAloudPlayerPage.ets:226` | 听书大标题 → `headlineLarge`(32)？差太多。建议保留 `LOCAL_DISPLAY_HERO = 48` |
| 28 | 2 | `pages/BookInfoPage.ets:1066`、`pages/ReadAloudEnginePage.ets:286` | 与 `FONT_PAGE_TITLE`(28) 同值 → 正好收进这个已零消费的常量 |
| 27 | 1 | `pages/ReaderSearchPage.ets:457` | 孤值 → 归 28，差 1fp |
| 24 | 3 | `pages/HomePage.ets:316`、`pages/ProfileSubPages.ets:6167`、`pages/TxtTocRulePreviewPage.ets:193` | → `headlineMedium` |
| 23 | 3 | `pages/BookInfoPage.ets:827`、`pages/ReaderPage.ets:8555`、`pages/ReaderSearchPage.ets:391` | 归 24（`headlineMedium`），差 1fp |
| 22 | 2 | `pages/ReaderPage.ets:8886`、`pages/SubscriptionSubPages.ets:156` | 归 20 差 2fp、归 24 差 2fp。建议保留 `LOCAL_TITLE_COLLAPSED = 22`，它正好等于 `TOP_BAR_TITLE_COLLAPSED_SIZE`（`components/TopBar.ets:16`） |
| 8 | 3 | `components/BookCover.ets:255/262/341` | 封面角标。保留 `LOCAL_COVER_BADGE = 8`（注意 9 号的那 10 处若也归这里，取 9） |

**结论**：24 槽位之外，本地还需要一批 `LOCAL_*` 常量（封面角标、听书大标题、折叠标题），**并且必须在注释里写明「上游无对应」**。假装全都能映射到 24 槽位是自欺。
---

## 六、文件该怎么写（骨架）

### 6.1 文件头注释（照抄，已含全部关键事实）

    /**
     * 排版语义层：24 个槽位的字号 / 行高 / 字重。
     *
     * 对齐上游 app/src/main/java/io/legado/app/ui/theme/LegadoTheme.kt:85-115 的
     * data class LegadoTypography。上游那 24 个槽位靠 CompositionLocal 隐式继承，
     * 调用点只写 LegadoTheme.typography.titleMedium；ArkUI 没有这个机制
     * （SDK 全目录 grep -rn 'CompositionLocal' 零命中），所以本地调用点必须显式写出槽位名，
     * 这是能力边界，不是设计取舍。
     *
     * 行高为什么是绝对 fp 而不是比例：
     * 上游 ui/theme/Typography.kt:90 用 (reference.lineHeight.value / reference.fontSize.value).em
     * 表达相对行高，字号改了行高自动跟。ArkUI 的 lineHeight 收 number | string | Resource，
     * 数字单位 fp，字符串支持 "10" / "10fp"，不支持 em（component/units.d.ts 全文搜 em 零命中）。
     * 所以这里把「比例 × 字号」预乘成绝对 fp。全局字号缩放的响应性没有丢：
     * pages/Index.ets:3869 的 setFontSizeScale 会缩放 fp，行高跟着一起缩，效果与上游 em 一致。
     *
     * 数值来源与可信度：
     * 字号取自 Typography.kt:19-39 的 15 条 .sp 注释（去重后 10 个值）；
     * 行高比取自 Material3 Typography() 无参构造的官方规范值（如 bodyLarge 16/24 = 1.5）。
     * 后者无法从本地依赖源码核到——取证时 ~/.gradle 不存在、上游 app/build 不存在，
     * 没有 material3 源码可比。上机量过真实行高后，以上机值为准并更新本注释。
     */

### 6.2 常量（按类分组）

    // ── headline 类 ──────────────────────────────────────
    /** 上游 LegadoTheme.kt:86。32fp / 40fp，对应 M3 headlineLarge（miuix title1）。 */
    export const HEADLINE_LARGE: number = 32;
    export const HEADLINE_LARGE_LINE_HEIGHT: number = 40;
    /** 上游 LegadoTheme.kt:87。与 HEADLINE_LARGE 同号，仅字重改 Medium。 */
    export const HEADLINE_LARGE_EMPHASIZED: number = 32;
    export const HEADLINE_LARGE_EMPHASIZED_LINE_HEIGHT: number = 40;
    // ... 其余 20 个同构

### 6.3 打包接口与查表

    /** 一个槽位的完整文字样式。行高已预乘成绝对 fp（见文件头说明）。 */
    export interface TextStyleToken {
      size: number;
      lineHeight: number;
      weight: FontWeight;
    }

    /** 槽位名，与上游 LegadoTypography 的 24 个字段一一对应（小驼峰保持上游拼法）。 */
    export type TypographySlot =
      | 'headlineLarge' | 'headlineLargeEmphasized'
      | 'headlineMedium' | 'headlineMediumEmphasized'
      | 'headlineSmall' | 'headlineSmallEmphasized'
      | 'titleLarge' | 'titleLargeEmphasized'
      | 'titleMedium' | 'titleMediumEmphasized'
      | 'titleSmall' | 'titleSmallEmphasized'
      | 'bodyLarge' | 'bodyLargeEmphasized'
      | 'bodyMedium' | 'bodyMediumEmphasized'
      | 'bodySmall' | 'bodySmallEmphasized'
      | 'labelLarge' | 'labelLargeEmphasized'
      | 'labelMedium' | 'labelMediumEmphasized'
      | 'labelSmall' | 'labelSmallEmphasized';

    export function resolveTextStyle(slot: TypographySlot): TextStyleToken { /* 24 分支查表 */ }

**为什么用 `TypographySlot` 联合类型而不是字符串**：ArkTS 严格模式下字符串字面量联合类型可用，且 IDE 会给 24 个候选——这是把「调用点必须显式写槽位」这条约束做得尽量好受的唯一办法。

---

## 七、为什么不动 `components/UiTokens.ets`

三条硬事实：
1. 它已经被 **12 个文件** import，其中 8 个是 `components/settings/` 下的公共组件。改它的 9 个 `FONT_*` 值等于一次改全仓设置页视觉。
2. 它的 9 个常量里 **3 个零消费**（`FONT_PAGE_TITLE` / `FONT_PAGE_TITLE_COLLAPSED` / `FONT_INPUT_LABEL`），**1 个只被 1 个文件消费**（`FONT_LABEL_SMALL`）。零消费的三个不是垃圾——`FONT_PAGE_TITLE`=28 正好能接 5.4 节那 3 处孤值。
3. 它的文件头注释（:2-8）已经写着「UI 度量令牌：字号、间距、圆角的唯一来源」「改这个文件等于改全仓视觉，务必单独构建 + 上机看过再提交」—— 也就是说它被当成**唯一来源**在设计，但实测 1282 处字面量绕过了它。**这不是它该被删的理由，是它该被接上的理由。**

**正确做法**：新文件管「语义槽位」，`UiTokens.ets` 管「度量常量」。两者关系：

    import { TITLE_SMALL } from './typography/TypographyTokens';
    /** @deprecated 语义重复：设置行主标题请直接用 TITLE_SMALL。本常量保留仅供既有 import。 */
    export const FONT_ROW_TITLE: number = TITLE_SMALL;

但这会改变 `FONT_ROW_TITLE` 的值（16 → 14），等于改全仓设置页。**所以这一步必须单独一批、单独上机看，不能和迁移混在一起。**

**顺序建议**：先把新文件建起来、让**新写的页面**用它；等迁移到 60% 左右、视觉基线稳定了，再回头统一 `UiTokens` 的 9 个值。

---

## 八、迁移 1282 处的分批

### 8.1 按值分批，不按文件分批

理由：按文件分会让同一批里混着 10 个不同字号，视觉回归时不知道该看什么。按值分，每批只改一种字号，回归目标单一。

| 批 | 内容 | 处数 | 可验收性 |
| --- | --- | --- | --- |
| **批 0** | 建 `TypographyTokens.ets` + 三个探针 + 上机量真实行高 | 0 | 探针结论进 KNOWN-ISSUES.md |
| **批 1** | 14 号 321 处（语义分流见 5.2） | 321 | 设置页 + 阅读设置页逐屏比对 |
| **批 2** | 13 号 231 处 → `labelMedium` | 231 | 单值单映射，回归最快 |
| **批 3** | 12 号 199 处 → `bodySmall` | 199 | 同上 |
| **批 4** | 11 号 130 处 → `labelSmall` | 130 | 同上 |
| **批 5** | **15 号 106 处**（等 5.3 拍板） | 106 | 按钮/输入框/选项三分屏比对 |
| **批 6** | 16 号 102 处（语义分流见 5.2） | 102 | 同上 |
| **批 7** | 10 / 18 / 20 / 17 / 32 / 24 共 153 处 | 153 | 按值逐值回归 |
| **批 8** | 孤值 14 处 + 8 / 9 / 19 / 22 / 23 / 27 / 28 / 48 | 40 | 逐处人工看 |

合计 1282。

### 8.2 每批的固定动作

1. **改前先截 3 张图**：该批涉及的主页面（浅色 / 深色 / 大字号 `fontScale`=16），存 `tmp/typography-batchN/`。
2. **只改 `.fontSize(数字)`，不动 `.lineHeight(`**。33 处 lineHeight 是独立的一批事（见第十节第 3 条）。
3. **改完强制重编**（删 `entry/build/default/intermediates/loader_out`、`intermediates/loader`、`cache` 三个目录，否则 hvigor 会报 UP-TO-DATE 骗人）。
4. **装到设备后截同样的 3 张图**，与改前逐像素比对。
5. 用 `grep -cE '\.fontSize\([[:space:]]*N[[:space:]]*\)'` 确认该值的处数归零。

### 8.3 迁移脚本的口径（必须与取证一致）

取证用的正则是这两个，**不要自己重写**，否则数字对不上：

    # 字面量
    grep -rhoE '\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)' --include=*.ets .
    # 变量
    grep -rhoE '\.fontSize\([^)]*\)' --include=*.ets . | grep -vE '^[[:space:]]*\.fontSize\([[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*\)$'

改造完一个值后，两条命令的总数应当守恒：`字面量 + 变量 = 1282 + 77 = 1359`。**每批收工都跑一遍这个守恒检查。**

---

## 九、和阅读域的关系：两套，别混

### 9.1 阅读正文走的是自绘 Canvas，不吃 ArkUI 的 Text

字段在 `data/ReaderSettingsRepository.ets` 的 `ReaderSettingsSnapshot`（:149 起），排版字段 38 个（:151-:587）。

**三处默认值与上游不同（都已复核，是事实不是猜测）**：

| 语义 | 上游 | 本地 | 锚点 |
| --- | --- | --- | --- |
| 正文字号 | `textSize = 20` | `fontSize = 24` | 上游 `ReadBookConfig.kt:574` / 本地 :830 |
| 行距 | `lineSpacingExtra = 12` | `lineSpacing = 10` | 上游 :583 / 本地 :832 |
| 段距 | `paragraphSpacing = 2` | `paragraphSpacing = 6` | 上游 :584 / 本地 :831 |

**这次改造不碰阅读域。** 理由：阅读域的字号不经过 `.fontSize()`，它走 `buildReaderTextLayoutStyle(fontSize)` → `ReaderTextLayoutEngine` → `text.TextStyle` 的 `fontSize: style.fontSizeFp * style.fpScalePx`（`reader/ReaderTextLayoutEngine.ets:112`）。那是另一条链。

### 9.2 但有三处会互相干扰，必须知道

**（1）本地正文有个 * 1.05 的放大，上游没有**：

    // pages/ReaderPage.ets:2631
    const fontSize = this.fontSize * 1.05;

行距与段距是乘数算法：

    // pages/ReaderPage.ets:2635 / 2746 / 4947
    const lineHeight = Math.max(1, baseLineHeight * this.lineSpacing / 10);
    // pages/ReaderPage.ets:2642 / 2755 / 4951
    const paragraphSpacing = baseLineHeight * this.paragraphSpacing / 10;

上游对应的是 `LegacyReaderPaginationStyleFactory.kt:97` `lineSpacingExtra = ReadBookConfig.lineSpacingExtra / 10f`，以及 `ReaderPaginator.kt:285` `paragraphSpacingPx = paginationStyle.bodyTextHeightPx * paginationStyle.paragraphSpacing / 10f`。**乘数 /10 的口径两边一致**，这算对上了。但那个 `1.05` 是上游没有的——**实现前必须先查清楚它为什么加**，别在排版改造里顺手删掉。

**（2）语义 D（右侧当前值）与语义 E（按钮）大量在阅读域**

取证材料第 6 项实测：
- D 类 `{14: 3, 16: 1, 15: 1}`，参照 `FONT_ROW_OPTION` = 13
- E 类 `{14: 2, 15: 3, 12: 1, 13: 2}`

**这两类的实际值和参照值全都不一致**（参照 13，实际 14/15/16）。迁移时不要硬套 `FONT_ROW_OPTION`，先记录现状再统一。

**（3）`lineSpacingExtra` 是另一套字段名**

组件侧行距走 `.lineHeight(` 共 33 处；阅读域数据侧走 `lineSpacingExtra`/`lineSpacing` 共 5 处（`data/BackupRepository.ets:252/2118/2713`、`data/ReaderSettingsRepository.ets:1023/1592`）。两套字段名、两套位置，**不要试图统一**。
---

## 十、不要做的事

1. **不要改 `components/UiTokens.ets` 的 9 个 `FONT_*` 值**（在第七节说的 60% 之前）。会一次性改全仓设置页视觉，且无法定位是哪一处的锅。
2. **不要碰 `pages/ReaderPage.ets` 的阅读正文绘制**（`buildReaderTextLayoutStyle` 及其 3 个调用点 :2686 / :2841 / :5040）。那是另一条链。
3. **不要给 `.lineHeight` 做批量迁移**。33 处里已有 12 处实测：20/14、21/14、22/14、19/13、17/12、24/15、21/14 —— 比例在 1.43 到 1.60 之间乱跳，不是一套规则。要先把这 33 处逐个判定完再动。
4. **不要引入 em 的仿造实现**（比如自己算 fontSize * ratio 然后写回常量）。ArkUI 的 fp 已经吃全局 `setFontSizeScale`，再叠一层会双重缩放。
5. **不要相信 hvigor 的 UP-TO-DATE**。`--rebuild` 在这个仓库不可靠，实测连删 `cache/default/default@CompileArkTS` 后仍报 UP-TO-DATE。唯一可靠的强制重编是删 `entry/build/default/intermediates/loader_out`、`intermediates/loader`、`cache` 三个目录。
6. **不要用 PowerShell 管道读中文 git / python 输出**，会被编码破坏成乱码。用 `PYTHONIOENCODING=utf-8` 写文件后用 read 工具读。
7. **不要把 `localReaderLetterSpacing` 的字段当字距调**。全仓 `.letterSpacing(` 方法调用只有 1 处（`pages/ReaderPage.ets:5374`），其余 45 处「命中」全是字段名/变量名，不是 UI 属性。
8. **不要在批 0 之前改任何 `.ets`**。三个探针没出结论，整套方案的形态可能是错的。

---

## 十一、验收标准

### 批 0（探针）
- [ ] `@Extend` 跨文件结论（通过 / 不通过 + 报错原文）
- [ ] `AttributeModifier` 在 Text 上字号 + 行高 + 字重三者是否都生效
- [ ] `.font({...})` 是否真的不能带行高
- [ ] 真机上量出的 11 个行高值（与 4.4 表逐个对照，偏差 > 0.5fp 要记录）
- [ ] 结论写进 `docs/KNOWN-ISSUES.md` 的排版段

### 每批（批 1–8）
- [ ] 该值的字面量处数归零（`grep -cE` 验证）
- [ ] `字面量 + 变量 = 1359` 守恒（1282 + 77）
- [ ] 浅色 / 深色 / `fontScale`=16 三张比对图，逐像素看过
- [ ] 强制重编通过、`ERROR` 计数 0
- [ ] 该批改动文件清单写进 `docs/VALIDATION.md`

### 全部完成
- [ ] `grep -rhoE '\.fontSize\([[:space:]]*[0-9]+'` 处数从 1282 降到 0（或只剩 `LOCAL_*` 明确登记的）
- [ ] 四处文档数字全部更新（见第十二节）
- [ ] `docs/KNOWN-ISSUES.md:1497` 的「只有 5 个真被消费」改成 6 个，`FONT_LABEL_SMALL` 的零消费说法删掉（实测 `pages/ProfileSubPages.ets:5384` 有 1 处）

---

## 十二、已知的文档错误清单（顺手修，别照抄）

| 位置 | 现在写的 | 实测 |
| --- | --- | --- |
| `docs/ARCHITECTURE.md:81` | 1,189 处 | **1282** |
| `docs/ARCHITECTURE.md:81` | 9 个 FONT_* 常量只有 5 个真被消费 | **6 个** |
| `docs/FEATURES.md:374` | 1,189 处、20 种字号 | 1282 / 20 |
| `docs/FEATURES.md:374` | FONT_PAGE_TITLE / FONT_LABEL_SMALL / FONT_INPUT_LABEL 零消费 | `FONT_LABEL_SMALL` 有 1 处；`FONT_PAGE_TITLE_COLLAPSED` 才是零消费（文档未提） |
| `docs/GLOSSARY.md:15` | 1,189 处 | 1282 |
| `docs/KNOWN-ISSUES.md:1496` | 1,189 处 + 逐值分布 | 1282；14(311)→321、13(206)→231、12(177)→199、11(123)→130、16(98)→102、15(88)→106、18(39)→46、17(21)→22、19(7)→8、26(2)→无 26 另有 27(1) |
| `docs/KNOWN-ISSUES.md:1497` | FONT_ROW_TITLE 18 处 / FONT_SECTION_TITLE 5 | **16** / **4** |
| `docs/KNOWN-ISSUES.md:1499` | Index.ets:3839 调 setFontSizeScale / 3867-3872 registerFont | **:3869** / **:3896** |
| `docs/KNOWN-ISSUES.md:1495` | *Emphasized 变体合计约 130 处 | **138 处** |
| `docs/CODE-CONVENTIONS.md:230` | 「全部照抄上游声明」 | 无「字号必须用令牌 / 不许写字面量」这类可执行约定（`grep '令牌|字面量|FONT_'` 无相关命中） |

---

## 十三、一句话交接

**先跑三个探针，再拍板 15 号字归哪档，然后按值分 8 批迁 1282 处，每批强制重编 + 三图比对。24 个槽位的字号是硬数据（32/24/20/18/16/14/17/12/13/11），行高是推算值（Material3 规范比 × 字号，本地无源码可核，必须上机量一次确认）。`UiTokens` 的 9 个常量留到 60% 之后再统一，别一开始就动。**

---

## 附录：本文与取证材料的数字差异清单

取证材料（`typography-evidence.md`）里有 5 处数字与我这次复核不同，实现时以**本文**为准，原因如下：

| 项 | 取证材料 | 本文复核 | 原因 |
| --- | --- | --- | --- |
| `*Emphasized` 引用合计 | 135 | **138** | 材料第 3 项的分项相加漏了 `headlineLargeEmphasized`(1)、`bodyMediumEmphasized`(3)、`bodySmallEmphasized`(2)、`bodyLargeEmphasized`(2) 的完整性；实测 `grep -rhoE 'typography\.[a-zA-Z]+Emphasized' | wc -l` = 138，分项 39+39+18+16+14+4+3+2+2+1 = 138，自洽 |
| 含字面量文件数 | 未列 | **53** | 本次复核 `grep -rlE` 新增 |
| 全仓 .ets 文件数 | 未列 | **253** | 本次复核 `find -name '*.ets' | wc -l` 新增 |
| 全仓 .ets 总行数 | 未列 | **103699** | 本次复核 `find | xargs wc -l` 新增 |
| `@Extend` / `AttributeModifier` 在本仓的使用 | 未查 | `@Extend` 1 处、`AttributeModifier` 0 处 | 探针设计的依据 |

其余数字（1282 / 77 / 696 / 186 / 20 / 33 / 173 / 149 / 91 / 158 / 1258 / 5 / 1 / 12）与取证材料一致，已抽查复核。
