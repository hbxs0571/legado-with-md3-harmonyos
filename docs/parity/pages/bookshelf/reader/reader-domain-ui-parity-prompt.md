# 【实现任务】阅读域 UI 对齐上游

## 性质

本任务只做一件事：把阅读域（阅读页菜单、阅读设置面板、划词菜单、更多操作面板）的界面按上游 Compose 源码重画一遍。

三句话说明边界：

1. **只动界面，不动排版引擎。** `entry/src/main/ets/reader/` 下七个文件（画布、分页、卷曲、正文过滤、样式编解码、页标识、文字背景）一行都不许改。正文画得对不对不在本任务范围。
2. **不动一切上游没有的东西。** 本任务不是「把上游 114 个文件搬过来」，也不是「把本地独有功能删掉」。上游没有的形态，按上游该位置本来的形态处理；实在没有对应位置的，保持原样并在回报里写明。
3. **不做朗读、不做 AI、不做书源。** 上游朗读 10 个文件 3,659 行、AI 6 个文件 3,695 行、书源类四个动作，本地都没有对应实现。本任务只在界面上如实标注它们未接，不做实现。

## 起点

- 仓库：`N:/HarmonyProjects/legado-with-md3-harmonyos`，基线分支 `main`。
- 上游对照工程：`N:/HarmonyProjects/legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`。本任务书里所有「上游 `xxx.kt:N`」都相对于这个前缀。
- API 基线：`build-profile.json5` 的 `compatibleSdkVersion` 与 `targetSdkVersion` 都是 `6.0.0(20)`。
- 设备：模拟器 `127.0.0.1:5555`（Mate 90 Pro，1280×2832，密度 3.5，视口 365×809vp）。
- 本任务涉及的三个文件（行号是开工时的实测值，随改动会漂，**每次动手前先 grep 现查**）：
  - `entry/src/main/ets/pages/ReaderPage.ets` —— 7,885 行
  - `entry/src/main/ets/pages/ReaderSettingsPage.ets` —— 4,084 行
  - `entry/src/main/ets/data/ReaderSelectionMenu.ets` —— 162 行

## 开工第一件事：四条前置验证

这四条不验证完不许改任何界面代码。每条都要在回报里贴出实测结果。

### P1 菜单底色到底该取哪个键

这是整份任务书的地基，**先证后改**。

上游菜单栏的背景色来源是一条链，不是单点：

```
ReadBookMenuBar.kt:1033  readMenuColors(readBarStyle)
    -> ReadMenuColors(background = LegadoTheme.colorScheme.surfaceContainerHigh, content = ...)
ReadBookColorTheme.kt:286-298  withCustomReadMenuColors(...)
    -> surfaceContainerHigh = menuBackgroundColor   (= readMenuBgColor / readMenuBgColorNight)
    -> surfaceContainerLow  = menuContainerColor    (= readMenuContainerColor / Night)
ReadBookColorTheme.kt:270-284  withReadSurfaceColors(...)   // readBarStyle == 1 时走这条
    -> background / surface / surfaceDim / surfaceBright / surfaceContainerLowest = 阅读背景色
    -> surfaceContainer = 容器色；surfaceContainerHigh 不覆盖，由纸色种子派生
```

也就是说：

- **菜单栏背景 = `surfaceContainerHigh` = 菜单背景色**（`readBarStyle == 2` 时的 `readMenuBgColor`/`Night`）；
- **按钮与项容器底色 = `surfaceContainerLow` = 菜单容器色**（`readMenuContainerColor`/`Night`，为空时回落菜单背景色，见 `ReadBookColorTheme.kt:322-328`）。

本地现状正好反了：

- `entry/src/main/ets/pages/ReaderPage.ets:1264` `readerBottomBarFillColor()` 与 `:1302` `readerTopBarFillColor()` 都取 `readerMenuContainerBaseColor()`，即**容器色当成了菜单栏背景**；
- 真正该用容器色的按钮，底色全是硬编码：顶栏 `readerTopBarButtonFillColor()`（`:1328`，`titleBarIconStyle === 1` 时 `'#2A2B31'`）、底栏 `ReaderBottomAction`（`:7811`，`iconStyle === 1` 时 `'#292A31'`）、快捷行 `ReaderControl`（`:7775`，`'#303139'`）。

**P1 要做的事**：在设备上把阅读设置 → 菜单 → 全局 → 「工具栏样式」切到「自定义」、把「菜单背景颜色」设成一个明显的色（例如 `#3A5F3A`）、「菜单容器颜色」设成另一个明显的色（例如 `#5F3A3A`），然后截图对比：菜单栏底色现在是哪一个、按钮底色是哪一个。**先记录改前的样子**，因为批 1 要改的就是这条映射，验收时用同一组颜色再拍一次。

把这两个颜色的取值路径记下来（设备偏好文件 `/data/app/el2/100/base/io.legado.harmony/haps/entry/preferences/` 下，grep `readMenuBgColor` 与 `readMenuContainerColor`）。验完把这两个颜色改回空串。

### P2 设置面板的两页 Pager 能不能做

批 5 要把设置面板改成上游那种「两页横向 Pager + 底部页签栏」，而且要在 Pager 里再嵌一个纵向 Scroll。虽然当前 `entry/src/main/ets/pages/ReaderSettingsPage.ets:800` 附近已经有一层 `Swiper`，但那是套在 `Scroll` 外面，形态不一样。

**P2 要做的事**：写一个临时探针页，结构照批 5 的目标写：`Column{ Swiper{ page0: Scroll{ Column 高 1200vp 的内容 }; page1: Scroll{ Column 高 800vp 的内容 } }.layoutWeight(1); 页签行 }`。验三件事：

1. 两页内容高度不同时，外层容器不会把矮的那页拉成等高而留白（上游用 `rememberPagerAnimatedHeight` 做动画高度，本地若做不到，退化成固定高度也算过）；
2. 在页内纵向滚动不会误触发横向翻页；
3. 点页签能切页，切页时高度变化不闪。

探针验完删掉，重新构建确认没有残留文件。

### P3 ArkUI 有没有 elevation 的等价物

上游划词菜单卡片是 `NormalCard`，靠 `elevation = 12.dp` 投影把卡片从正文里托起来。本地是纯背景色块。

**P3 要做的事**：查 SDK 里 `shadow` 与 `pointLight` 两个属性在当前基线下的可用性（`@ohos.arkui` 的 `.shadow(ShadowOptions)`，注意 `ShadowOptions` 的 `radius`/`color`/`offsetX`/`offsetY` 与上游 elevation 不是一回事——上游 elevation 是环境光 + 键光两层，本地只能近似）。给出你的结论：能用 `shadow` 近似到「能看出卡片浮起」的程度，还是只能用描边替代。**这一条决定批 6 的验收怎么写**，结论要写进回报。

### P4 构建环境

```bash
export DEVECO_STUDIO_HOME='D:/Program Files/Huawei/DevEco Studio'
bash scripts/build-hap.sh
```

期望：`BUILD SUCCESSFUL`。若报 `00308018 spawn java ENOENT`，那是脚本的 PATH 问题，不是你的代码问题——先跑一次原始构建把基线确认下来，再动手。

装上设备：

```bash
hdc install -r entry\\build\\default\\outputs\\default\\entry-default-unsigned.hap
```

`hdc install` 的路径参数必须是**相对文件名**且 `cwd` 在仓库根，传绝对路径会被拼错成 `N:\...\tmp\N:/...` 而报 `Error opening file`。

## 通用规矩

1. **一次只做一批。** 每批做完：构建 → 装包 → 上机看 → 单独提交。不许一次改三批再一起验。
2. **行号会漂。** 本任务书里所有 `文件:行号` 都是开工时的快照。动手前用 grep 现查一遍；查到不在原位就按符号名找，不要硬按行号改。改了行号也不用回改本任务书。
3. **改完不许写「已完成」「已对齐上游」「已验证」。** 写「本批改了哪几处、上机看到什么、哪几处没验到」。
4. **`git add` 只写显式路径。** 本仓库有其他会话在并行改文件，`git add -A` 会把别人的半成品一起提交。
5. **换行符按原样写回。** 改之前 `file <路径>` 看一眼是 CRLF 还是 LF，改完用同一个换行符写回。`entry/src/main/ets` 下 208 个 `.ets` 里 71 个 CRLF、137 个 LF，**不要按批次假设**。
6. **同一个文件不要混用脚本改和编辑器改。** 用 python 脚本改完紧接着用 edit 工具改同一个文件，会因为文件哈希变化被拒（本仓库已累计 101 次）。选一种方式做到底。
7. **配色一律走方法，不许在 build 里写字面量。** 批 1 之后，`ReaderPage.ets` 与 `ReaderSettingsPage.ets` 里凡是菜单相关的十六进制字面量都应当能追到一个「意图名」，例如「菜单栏底色」「项容器底色」「选中态底色」。新增字面量前先问：这个色对应上游哪个语义色位。
8. **每批收尾跑三项体检**：
   ```bash
   PYTHONIOENCODING=utf-8 python scripts/doc-links.py docs
   PYTHONIOENCODING=utf-8 python scripts/parity-pipes.py
   PYTHONIOENCODING=utf-8 python scripts/parity-rows.py --file TXT-READER.md
   ```
9. **跳过浅色模式的验收。** 本仓库的现行约束是：功能照做，验收只走深色主路径，不做浅色截图对照与配色核对。跳过的项不等于验过，回报里要单列。

## 八批总表

| 批 | 标题 | 涉及文件 | 改动规模 | 前置 |
| --- | --- | --- | --- | --- |
| 1 | 菜单配色地基：底色映射纠正 + 硬编码收口 | ReaderPage.ets | 大（十几处方法 + 二十几处字面量） | P1 |
| 2 | 顶栏：胶囊书源入口、书名行数、菜单文字阴影、按钮尺寸 | ReaderPage.ets | 中 | 批 1 |
| 3 | 底栏：按钮尺寸与文字、进度条、渐变方向 | ReaderPage.ets | 中 | 批 1 |
| 4 | 更多操作面板：动作池补齐、二级菜单三角、配置面板改真拖拽 | ReaderPage.ets | 大 | 批 3 |
| 5 | 设置面板层级：两页 Pager + 四页签，信息/更多拆出独立路由 | ReaderSettingsPage.ets | 很大 | P2、批 1 |
| 6 | 划词菜单卡片：底色与投影、展开态高度上限、条目改竖排、更多菜单进出场 | ReaderPage.ets | 中 | P3 |
| 7 | 搜索结果浮层：左右钮改 FAB、结果条底色与三枚按钮内部 | ReaderPage.ets | 小 | 批 3 |
| 8 | 存废与故障项：页眉档位、快捷动作行、亮度条数值 | ReaderPage.ets | 小 | 批 2 |

## 批 1：菜单配色地基

### 为什么要先做这一批

后面六批全是「把某一处的形态改对」，而这一批改的是**颜色的来源**。不先做，后面每改一处都要再回头调色，改两遍。

具体错在哪：本地的菜单栏底色取的是**容器色**，而按钮的容器底色是**硬编码**。上游正好相反——菜单栏底色取**菜单背景色**，按钮容器色取**容器色**。

### 1.1 先把上游这条链读一遍（不是复述，是照着读）

```
ReadBookMenuBar.kt:1033-1040
  private fun readMenuColors(readBarStyle: Int): ReadMenuColors = when (readBarStyle) {
      2 -> ReadMenuColors(LegadoTheme.colorScheme.surfaceContainerHigh, LegadoTheme.colorScheme.primary)
      else -> ReadMenuColors(LegadoTheme.colorScheme.surfaceContainerHigh, LegadoTheme.colorScheme.onSurface)
  }
```

两件事：**底色恒是 `surfaceContainerHigh`**（两档只差 content 色）；`readBarStyle == 2` 时 content 是 primary，否则 onSurface。

`surfaceContainerHigh` 会被人为改写，改写点是 `ReadBookColorTheme.kt:291-297`：

```
private fun ColorScheme.withCustomReadMenuColors(accentColor, menuBackgroundColor, menuContainerColor) = copy(
    primary = accentColor,
    onPrimary = accentColor.contrastContentColor(),
    surfaceTint = accentColor,
    surfaceContainerHigh = menuBackgroundColor,     // <-- 菜单栏底色
    surfaceContainerLow  = menuContainerColor,      // <-- 项与按钮容器色
)
```

而 `menuBackgroundColor` / `menuContainerColor` 的取值是 `ReadBookColorTheme.kt:304-328`：

- `readMenuBackgroundColor(isDark)` = `readMenuBgColor`/`Night`，为 0 时回落 `durConfig.menuBgColor(isNight)`（纸色派生）；
- `readMenuContainerColor(isDark)` = `readMenuContainerColor`/`Night`，为 0 时**直接回落 `readMenuBackgroundColor`**。

所以三者关系是：

```
菜单栏底色   = 菜单背景色  = readMenuBgColor(/Night)，空则纸色派生
项容器底色   = 菜单容器色  = readMenuContainerColor(/Night)，空则 = 菜单背景色
选中态底色   = secondaryContainer（M3 由种子派生的容器变体，本任务近似）
图标/文字色  = selected ? primary : onSurfaceVariant   (ReadBookMenuBarTitle.kt:422-425)
```

### 1.2 本地要改的方法

本地现在有五个方法，改完要有六个（新增一个「项容器」与「选中态」的取值口径，并统一收口）：

| 方法 | 现在（行号为开工快照） | 改成 |
| --- | --- | --- |
| `readerMenuBaseColor()` | `:1373` 三档推导（跟随系统/跟随背景/自定义）+ tint 覆盖 | **保留不动**，它是对的 |
| `readerMenuContainerBaseColor()` | `:1391` 容器色，空则回落 base | **保留不动**，语义正确 |
| `readerTopBarFillColor()` | `:1302` 取容器色 | 取**菜单背景色**（= `readerMenuBaseColor()`） |
| `readerBottomBarFillColor()` | `:1264` 取容器色 | 同上 |
| `readerTopBarButtonFillColor()` | `:1328` 硬编码 `'#2A2B31'` | 取**容器色**（= `readerMenuContainerBaseColor()`） |
| `readerTopBarButtonBorderWidth()` | `:1336` | 保留，但描边色要跟着容器色走，见 1.3 |

新增三个方法，放在 `readerMenuContainerBaseColor()` 之后：

```ets
/**
 * 菜单项 / 按钮的容器底色。
 * 上游 `ReadBookMenuBarTitle.kt:1008-1016` 的 `readMenuIconButtonContainerColor(selected, iconStyle)`：
 * 选中走 secondaryContainer，`iconStyle == 1`（色调）走 surfaceContainerLow，其余透明。
 * `iconStyle == 1` 的 surfaceContainerLow 就是本地的菜单容器色（见 `ReadBookColorTheme.kt:296`）。
 */
private readerMenuItemFill(selected: boolean, iconStyle: number): string {
  if (selected) { return this.readerMenuSelectedFill(); }
  if (iconStyle === 1) { return this.readerMenuContainerBaseColor(); }
  return 'Transparent';
}

/**
 * 选中态容器底色。
 * 上游是 `secondaryContainer`，由 M3 色调调色板从种子色派生；本地没有派生能力，
 * 用「强调色向菜单背景色压 70%」近似。验收只判「选中项能不能一眼认出来」，不做像素对照。
 */
private readerMenuSelectedFill(): string {
  return mixHexColor(this.readerMenuAccentTint(), this.readerMenuBaseColor(), 0.7);
}

/** 两个 `#RRGGBB` / `#AARRGGBB` 之间线性插值；`otherRatio` 是第二个色的占比，0..1。 */
function mixHexColor(first: string, second: string, otherRatio: number): string {
  // 实现要点：各自折成 6 位 RGB（复用 readerMenuRgb 的解析口径），
  // 逐通道 Math.round(a * (1 - t) + b * t)，再拼回 #RRGGBB。
  // 解析失败时返回 first。
}
```

`mixHexColor` 放模块级函数（文件末尾、struct 定义之前），不要放进 struct。

### 1.3 字面量收口

改完 1.2 后，这三处硬编码必须消失：

**① `ReaderControl` 的底色**（struct 在 `:7762`，build 在 `:7772-7778`）：

现在：`.width(36).height(36).backgroundColor(this.active ? '#454B62' : '#303139').borderRadius(20)`

改成：新增 `@Prop itemFill: string = '#00000000';` 与 `@Prop itemFillSelected: string = '#00000000';` 两个入参，build 里 `.backgroundColor(this.active ? this.itemFillSelected : this.itemFill)`。调用点 `:7105-7109` 五个都要补这两个参数。

**② `ReaderBottomAction` 的底色、描边、文字**（struct 在 `:7782`，build 在 `:7797-7820`）：

现在：
```ets
.backgroundColor(this.active ? '#454B62' : (this.iconStyle === 1 ? '#292A31' : '#00000000'))
.border({ width: this.iconStyle === 2 ? 1 : 0, color: '#8B8E98' })
Text(this.label).fontSize(9).fontColor('#E1E2E7').margin({ top: 3 })
```

改成：

```ets
.backgroundColor(this.active ? this.itemFillSelected : this.itemFill)
.border({ width: this.iconStyle === 2 ? 1 : 0, color: this.menuForegroundAlpha })
Text(this.label).fontSize(11).fontColor(this.menuForeground).margin({ top: 2 })
```

新增三个 `@Prop`：`itemFill`、`itemFillSelected`、`menuForegroundAlpha`（传 `readerMenuForegroundAlpha('73')` 的结果）。

注意 `fontSize(9)` → `fontSize(11)` 是**批 3 的改动**，这里先不碰，把字号留在批 3 一起改。本批只改颜色与描边色。

**③ `ReaderControl` 与 `ReaderBottomAction` 的选中态 `'#454B62'`** 全部改由 `itemFillSelected` 传入，取值是 `readerMenuSelectedFill()`。

### 1.4 渐变方向与底色叠加

上游 `ui/widget/components/reader/ReaderMenuVisuals.kt:12-25`：

```kotlin
style == Fill -> SolidColor(color.copy(alpha))
else -> Brush.verticalGradient(
    if (placement == Top) listOf(opaque, Color.Transparent)
    else listOf(Color.Transparent, opaque)
)
```

**顶栏「上浓下透明」，底栏「上透明下浓」**。本地两个方法（`:1276` 与 `:1307`）都是「上浓下淡」，方向在底栏是反的，且第二段是 `alpha - 0.25` 不是全透明。

改法，两处对称：

```ets
// 顶栏（readerTopBarGradient）
const opaque = this.readerMenuTintAlphaString(base);
const clear = '#' + '00' + this.readerMenuRgb(base);
return { angle: 180, colors: [[opaque, 0.0], [clear, 1.0]] };

// 底栏（readerBottomBarGradient）
return { angle: 180, colors: [[clear, 0.0], [opaque, 1.0]] };
```

`angle: 180` 是自上而下，位置 0 在顶部、位置 1 在底部，与上游的 verticalGradient 一致。

**同时必须改叠加方式。** 现在挂载点（顶栏 `:7091-7092`、底栏 `:7223-7224`）是同时设 `.backgroundColor(...)` 与 `.linearGradient(...)`。渐变的透明端会露出 background 的实色，方向一改就露馅。改法：

```ets
.backgroundColor(this.readMenuTopBarBlurStyle === 1 ? Color.Transparent : this.readerTopBarFillColor())
.linearGradient(this.readerTopBarGradient())
```

底栏同理，判据换成 `readMenuBottomBarBlurStyle === 1`。

### 1.5 这一批**不要**动的东西

- `readerMenuBaseColor()` / `readerMenuContainerBaseColor()` / `readerMenuAccentTint()` / `readerMenuTintColor()` / `readerMenuForeground()` / `readerMenuBorderSettings()` / `readerMenuTintAlphaString()` 七个方法的**内部逻辑**一行都不改。它们逐条照抄了上游 `ReadBookMenuBarShared.kt`，是对的。
- `readerMenuBlurRadiusVp()` 与 `.backdropBlur(...)` 保留。
- 三种遮罩色 `#99000000` / `#F21A1B21` / `#D91A1B21` 保留。
- 菜单底色在「跟随系统」「跟随背景」两档下的推导保留。

### 1.6 上机验收

1. 把菜单栏样式切到「自定义」，`菜单背景颜色` 设 `#3A5F3A`、`菜单容器颜色` 设 `#5F3A3A`，打开菜单截图：**顶栏与底栏的底色是绿的**，**顶栏按钮、底栏按钮、快捷动作行五个圆钮的底色是红的**。改前是反的（栏是红、按钮是硬编码灰）。
2. 把 `菜单容器颜色` 清空，再截图：按钮底色应当变成与菜单栏同色（绿），不是灰。
3. 把 `工具栏样式` 切成「跟随阅读背景」，截图：菜单栏底色跟着纸色走。
4. 底栏模糊样式切「渐变」，截图：底栏应当**越往下越实**、越往上越透（能看见正文从底栏上沿透出来）；顶栏相反。
5. 底栏模糊样式切「纯色」，截图：整条底栏是均一色，没有渐变。
6. 点开「替换净化」（有 `replace_badge` 角标的按钮），让任一按钮进入选中态，截图：选中底色能一眼区分于未选中。
7. 构建无新增告警（既有的 `data/ReaderBookmarkBadgeRepository.ets` throw 告警不算新增）。

验完把两个颜色清空、工具栏样式改回「跟随阅读背景」。

## 批 2：顶栏

批 1 改完颜色后，这一批改的是顶栏的形状与内容。上游 `MenuTitleBar` 在 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt:82`。

### 2.1 书名行数：1 → 2

上游两处书名都是 `maxLines = 2`：

- 行内书名 `ReadBookMenuBarTitle.kt:213`：`AppText(bookName, style = ..., maxLines = 2, overflow = Ellipsis)`
- 独占行书名 `:241`：`AppText(bookName, ..., maxLines = 2)`

本地三处都是 `maxLines(1)`：

- `entry/src/main/ets/pages/ReaderPage.ets:7062`（行内）
- `entry/src/main/ets/pages/ReaderPage.ets:7077`（独占行）
- `entry/src/main/ets/pages/ReaderPage.ets:3599`（胶囊内书名）

前两处改 `maxLines(2)`。第三处**保持 1**：胶囊是 40vp 定高，放不下两行（上游 `TitleCapsuleGlassLayout` 的书名也是 `maxLines = 1`，见 `:556`）。

同时删掉行内书名与独占行书名上的 `.textOverflow({ overflow: TextOverflow.Ellipsis })` 之前先确认：`maxLines(2)` + `Ellipsis` 是正确组合，上游就是这两个一起用。**不用删**。

### 2.2 菜单文字阴影

上游所有菜单文字都带同一层阴影，定义在 `ui/book/read/ReadBookMenuBarShared.kt:19`：

```kotlin
val menuTextShadow = Shadow(
    color = Color.Black.copy(alpha = 0.12f),
    offset = Offset.Zero,
    blurRadius = 12f
)
```

用在书名的 `titleMedium + menuTextShadow`（`:212`）、章名的 `labelSmallEmphasized + menuTextShadow`（`:261`）、工具按钮文字的 `labelSmall + menuTextShadow`（`ReadBookMenuBarTool.kt:355`）。

本地一处都没有。加一个方法：

```ets
/**
 * 菜单文字阴影。对齐上游 `ReadBookMenuBarShared.kt:19`：黑色 12% 不透明、无偏移、模糊 12。
 * ArkUI 的 `.textShadow` 参数是（radius, color, offsetX, offsetY），radius 与上游 blurRadius 同量级。
 */
private readerMenuTextShadow(): ShadowOptions {
  return { radius: 12, color: '#1F000000', offsetX: 0, offsetY: 0 };
}
```

`#1F000000` 是 31/255 ≈ 12%。挂在：行内书名、独占行书名、章名、底栏按钮文字（批 3）、胶囊内书名与章名（批 3 一起）。

**注意**：`.textShadow(...)` 在 ArkUI 里是 Text 组件的属性，`ShadowOptions` 的 `radius` 单位是 vp。上游 `blurRadius = 12f` 在 Compose 里是 px 语义下的模糊半径，两者不严格等价——**验收只看「文字在浅色纸面上边缘更稳」，不做像素对照**。

### 2.3 顶栏按钮尺寸：40 → 玻璃时 48

上游 `ReadBookMenuBarTitle.kt:439-440`：

```kotlin
val outerSize = if (glassEnabled) 48.dp else 40.dp
val innerSize = 40.dp
```

外层 48、内层内容区 40——多出的 8 是给玻璃/描边的呼吸空间。本地三处都是写死 40：

- `entry/src/main/ets/pages/ReaderPage.ets:3538`（`topActionButton`）
- `entry/src/main/ets/pages/ReaderPage.ets:3753`（`readerFloatingIconButton`，写死 36）
- `entry/src/main/ets/pages/ReaderPage.ets:7810`（`ReaderBottomAction` 内层 Stack）

改法：给 `topActionButton` 加一个外层尺寸决策。玻璃开启（`readMenuTopBarLiquidGlassButtons`）时 48，否则 40；**内层图标仍 20**。

```ets
private readerTopBarButtonOuterSize(): number {
  return this.readMenuTopBarLiquidGlassButtons ? 48 : 40;
}
```

把 `:3538` 的 `.width(40).height(40)` 换成 `.width(this.readerTopBarButtonOuterSize()).height(this.readerTopBarButtonOuterSize())`，`borderRadius` 相应改成 `outerSize / 2`。

**合并胶囊模式不受影响**：`:3569` 的 `Row().height(40)` 是**容器**高度，上游 `MenuTitleBarMergedGlassButton` 的 `Box{ Row(height 40.dp) }` 也是 40，不需要跟着变。但注意：如果外层按钮变 48，合并胶囊里的按钮会被撑破 40 的容器——所以**合并模式下 outerSize 必须锁 40**：

```ets
private readerTopBarButtonOuterSize(): number {
  if (this.readerTopBarMergeEnabled()) { return 40; }
  return this.readMenuTopBarLiquidGlassButtons ? 48 : 40;
}
```

### 2.4 胶囊补书源入口

上游 `ReadBookMenuBarTitle.kt:596-628`：胶囊右端有一个 8dp 圆点，热区 24dp、占满行高，点开 `ReadMenuSourceDropdown`（登录 / 章节付费 / 编辑书源 / 禁用书源四项，按条件显示）。

条件是 `!isLocalBook && bookSource != null`。

**本批的判法**：本地 `book.isLocal` 在 `entry/src/main/ets/data/BookRepository.ets:995` / `:1149` / `:1211` / `:2625` 全部写死 `true`（导入链只做本地书），且书源引擎未接入——**这个圆点永远不该出现**。所以本批不实现书源下拉，但要按下面的步骤留一个明确的空位，避免以后接书源时又得回来改结构：

在 `readerTitleCapsule()`（`ReaderPage.ets:3597`）的 `Column` 之后加一个 `if (!this.book.isLocal)` 分支，分支内容现在是**空的**（只写注释说明「书源入口未实现，见本批 2.4」），并在回报里写明「留了空位但不可达」。

**不要**为了「看起来像上游」画一个假圆点。

### 2.5 胶囊的容器色与描边

上游 `:503-515` 三分支：

```kotlin
val containerColor = if (iconStyle == 1) colorScheme.surfaceContainerLow else Color.Transparent
val border = when {
    readMenuBorderWidth > 0 -> BorderStroke(readMenuBorderWidth.dp, readMenuBorderColor)
    iconStyle == 2 -> BorderStroke(1.dp, colorScheme.onSurfaceVariant.copy(alpha = 0.45f))
    else -> null
}
```

本地 `:3609-3610` 已经是 `readerTopBarButtonFillColor()` + `readerTopBarButtonBorderWidth()`，批 1 改完 `readerTopBarButtonFillColor()` 取容器色后就自然对齐了。**本批只需复核**：胶囊描边宽度用 `readerTopBarButtonBorderWidth()`，但那个方法判的是 `titleBarIconStyle === 2 && !readMenuTopBarLiquidGlassButtons`；上游胶囊的描边优先级是「有菜单边框配置线 > iconStyle==2 的 1dp 线」。

改法：胶囊单独一个描边方法：

```ets
private readerTitleCapsuleBorder(): BorderOptions {
  const configured = this.readerMenuBorderSettings();
  if (configured.width > 0) { return configured; }
  if (this.titleBarIconStyle === 2) {
    return { width: 1, color: this.readerMenuForegroundAlpha('73') };
  }
  return { width: 0 };
}
```

（`'73'` 是 45%，与上游 `0.45f` 同口径，`readerMenuForegroundAlpha` 就是干这个的。）

然后把 `:3610` 的 `.border(...)` 换成 `.border(this.readerTitleCapsuleBorder())`。

### 2.6 章名行补右侧书源名位

上游 `:288-311`：章名行右侧还有一个书源名 `AppText(bookSourceName, padding start 8)`，点开同一个下拉。条件同样是 `!isLocalBook && bookSource != null`。

与 2.4 同理：本地不可达。本批在 `:7085-7088` 的章名 `Text` 之后加一个 `if (!this.book.isLocal)` 的空分支 + 注释，不实现。

### 2.7 这一批不要动

- `readerTopActionGroup()` 的合并/非合并两分支结构（`:3556-3578`），它已对齐上游 `spacedBy(6)` 与 `MergedGlassDivider`。
- `getVisibleTopActions()` 的 `slice(0, 6)` 与紧凑时退「更多」（`:3501-3522`）。
- 四个可见性判定方法（`:3621`/`:3627`/`:3631`/`:3637`），它们与上游逐条一致。
- 返回按钮 `:7051-7053` 的 40×40（上游 `MenuTitleGlassButton` 走 `ReadMenuGlassButtonSurface`，`iconStyle` 决定底色；但返回按钮的**尺寸**恒按 `outerSize` 算。若 2.3 改了 outerSize，返回按钮是否跟着变？**上游会跟着变**——它用的是同一个原语。所以 `:7051` 的 `.width(40).height(40)` 也要换成 `readerTopBarButtonOuterSize()`。这条一并做。）

### 2.8 上机验收

1. 书名很长的书（例如 `yushen` 那本），把 `标题栏模式` 切到「在应用栏上显示」，打开菜单截图：**书名能显示两行**，不截断成一行。
2. 切到「在独立行上显示」，截图：独占行书名也是两行。
3. 打开「标题栏胶囊」，截图：胶囊内书名仍是一行（40vp 装不下两行，这是对的），章名在下方、比书名淡。
4. 菜单文字在浅色纸面上**边缘更稳**（对着深色纸面看不出来，这是正常的）。
5. 打开「顶栏液态玻璃按钮」，截图：顶栏按钮比前一档**略大**（48 对 40），但图标大小不变。
6. 打开「合并标题栏按钮」，截图：合并胶囊的整体高度仍是 40，按钮没被撑破。
7. 构建无新增告警。

## 批 3：底栏

上游底栏在 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt:53` `MenuBottomBar`（461 行）。本地对应 `entry/src/main/ets/pages/ReaderPage.ets:7120-7236` 那段 `Column` 加 `struct ReaderBottomAction`（`:7782`）。

### 3.1 按钮尺寸跟随玻璃开关

上游 `ReadBookMenuBarBottom.kt:245`：

```kotlin
Modifier.width(if (buttonGlassEnabled) 48.dp else 40.dp)
```

本地两处写死 40：`ReaderPage.ets:7202` 的调用点 `.width(40)`、`:7810` 的内层 Stack `.width(40).height(40)`。

改法：加一个方法，两处都用它：

```ets
/** 底栏按钮外径。上游 `ReadBookMenuBarBottom.kt:245`：玻璃开关打开时 48，否则 40。 */
private readerBottomActionOuterSize(): number {
  return this.readerBottomBarButtonGlassEnabled() ? 48 : 40;
}
```

`readerBottomBarButtonGlassEnabled()`（`:1294`）已经有了，直接复用。

因为按钮宽度变了，`Swiper` 的高度也必须跟着变——`:7211` 现在是：

```ets
.height((this.showBottomActionText ? 64 : 48) * Math.max(1, Math.min(2, this.bottomRowCount)) + 21)
```

其中 `64` / `48` 是「图标 40 + 文字」与「只有图标」两种高度。改成：

```ets
.height((this.showBottomActionText ? this.readerBottomActionOuterSize() + 24 : this.readerBottomActionOuterSize() + 8)
  * Math.max(1, Math.min(2, this.bottomRowCount)) + 21)
```

`+24` / `+8` 是从旧值反推的：40+24=64、40+8=48。这样 40 档时结果与现在完全一致（验收第 1 条可以证明没有回归）。

### 3.2 按钮文字：9 → 11，且允许横向溢出

上游两件事：

1. 字号 `labelSmall` = **11sp**（`ui/theme/Typography.kt:38` `footnote2 = 11.sp`）。
2. `ReadBookMenuBarTool.kt:355-364` 的文字用了 `wrapContentWidth(align = CenterHorizontally, unbounded = true)` —— **不受父宽约束**，四个字以上可以横向溢出，不换行也不截断。

本地 `ReaderPage.ets:7815`：

```ets
Text(this.label).fontSize(9).fontColor('#E1E2E7').margin({ top: 3 })
```

改法分两步：

```ets
Text(this.label)
  .fontSize(11)
  .fontColor(this.menuForeground)
  .maxLines(1)
  .margin({ top: 2 })
  .width('100%').textAlign(TextAlign.Center)
```

**注意 3.2 与 3.1 的冲突**：上游 `unbounded = true` 让文字可以超出按钮宽度；ArkUI 里没有直接等价物（`Text` 放在 `layoutWeight(1)` 的 `Column` 里会被压缩）。本地现在的做法是 `Column().layoutWeight(1)`（`:7817`），文字会被压扁。

**取舍（写进回报）**：本批**不做 unbounded**，只把字号改到 11 并保持单行 + 居中。理由是：真做出来会让相邻按钮的文字互相重叠（本地按钮宽度是 48/40 且用 `SpaceBetween` 排布，没有上游那种 `unbounded` 的横向留白预算）。如果实现方实测发现 11 号字在 8 列布局下必然截断，则退化成 10 号并在回报里写明。

### 3.3 进度条：去掉硬编码轨道色，改走强调色

上游 `ReadMenuSlider`（`ReadBookMenuBarTool.kt:67-113`）：

- 普通档 → `BaseReaderMenuSlider`，即 `AppSlider(modifier.padding(horizontal = 5.dp))`，颜色走主题；
- 玻璃档 → `ReadMenuLiquidSlider`，**轨道色 = `accentColor.copy(alpha = ...)`**，拇指是 40×24 的胶囊。

本地 `ReaderPage.ets:7143-7146`：

```ets
.selectedColor(this.readerMenuAccentTint()).trackColor('#5A3F47').blockColor('#00000000')
.trackThickness(6).blockSize({ width: 12, height: 12 })
.showSteps(true).stepColor(this.readerMenuAccentTint()).stepSize(3)
```

加一个 5vp 宽自绘拇指（`:7171-7176`）。

三处要改：

**① `trackColor`** 从 `'#5A3F47'` 改成 `readerMenuForegroundAlpha('33')`（前景色 20%）。上游轨道是强调色带透明度，本地用前景色 20% 近似——理由是强调色在浅色纸面上做 6vp 轨道会太跳。**这一条是近似，不是等价**，回报里写明。

**② `blockColor` 从透明改回强调色**，删掉自绘的 5vp 竖条（`:7171-7176` 那个 `Row{ Blank ratio + Column 5×40 + Blank }`）。上游的拇指是可见的（普通档是 M3 默认滑块拇指，玻璃档是 40×24 胶囊）；本地用透明 + 自绘竖条的结果是**拇指拖到哪看不出来**，验收时只能靠「正文有没有跟着翻」。

```ets
.selectedColor(this.readerMenuAccentTint())
.trackColor(this.readerMenuForegroundAlpha('33'))
.blockColor(this.readerMenuAccentTint())
.trackThickness(6)
.blockSize({ width: 14, height: 14 })
```

`showSteps(true).stepColor(...).stepSize(3)` **保留**（上游 `AppSlider` 的 steps 也在）。

**③ 顺手确认 `getProgressSliderThumbRatio()` 是否还有别的消费者**。删掉自绘竖条后，如果 `:3447` 那个方法只被 `:7172` 用，一并删；若别处还在用就保留。动手前 grep。

### 3.4 底栏高度别再用算式

上游 `MenuBottomBar` 的根 `Column` 挂的是 `.animateContentSize()`（`ReadBookMenuBarBottom.kt:100`）——**高度由内容撑开**，翻页、显隐文字时平滑过渡。

本地 `:7211` 用算式硬算，且有 `+ 21` 这个魔数。批 3.1 已经把它参数化了一次。**本批不改成 `animateContentSize`**，理由是 ArkUI 的 `.animation` / `AnimatedContent` 与 Compose `animateContentSize` 语义不同（前者要指定属性变化），硬套容易在 `Swiper` 里引发布局抖动。

改成：保留算式，但**把 `+ 21` 提成具名常量**并加注释说明它的来源：

```ets
/** 底栏动作区上下内边距（`padding({ top: 4, bottom: 17 })`）之和。 */
private static readonly BOTTOM_ACTION_PADDING: number = 21;
```

### 3.5 上一章 / 下一章按钮

上游 `ReadBookMenuBarBottom.kt:161-196` 的两个换章按钮是 `BottomBarGlassIconButton`，**尺寸同底栏按钮**（`buttonGlassEnabled ? 48 : 40`）。

本地 `:7130-7132` 与 `:7179-7181` 写死 40。跟着改成 `readerBottomActionOuterSize()`。

**注意**：`Row` 的 `.height(40)`（`:7182`）也要跟着改，否则 48 档会被压扁；改成 `readerBottomActionOuterSize()`。

### 3.6 这一批不要动

- `readSliderMode !== '1'` 只包中间滑块的判法（`:7133`），这是对的，上游同口径。
- 底栏容器的悬浮几何（`:7220-7235`），已对齐上游 `:416-440`。
- 底栏动作页 `Swiper` 的 `chunked` 分页（`getBottomActionPages()` `:3476`）。
- 角标 `getBottomActionBadgeCount()`（`:3662`）与 `:7803-7809` 的绘制。

### 3.7 上机验收

1. 玻璃开关关闭，打开菜单截图：底栏按钮与改前**一模一样**（40 档的算式结果与旧常量一致）。
2. 打开「底栏按钮液态玻璃」，截图：底栏按钮明显变大（48），换章按钮同样变大，文字没被裁掉。
3. 打开「显示底栏图标名称」，截图：文字是 11 号（比改前大一号），单行居中。
4. 拖动底栏进度条，截图：**能看见拇指**（强调色圆形），不再是一条看不见的透明块。
5. 左右翻页，截图：底栏高度不变（不抖动）。
6. 构建无新增告警。

## 批 4：更多操作面板

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt`（473 行）`ReaderMoreActionsSheet` `:78`，格子原语在 `ui/widget/components/reader/ReaderMenuActionSquare.kt`（86 行）。本地对应 `ReaderPage.ets` 的 `READER_MORE_ACTIONS` `:85-109`、`getVisibleMoreActions()` `:3867`、`selectMoreAction()` `:3947`、溢出面板 `:7418-7488`、配置面板 `moreActionConfigurationSheet()` `:4017` 与 `moreActionConfigRow()` `:3913`。

这一批是七批里工作量最大的，拆成六步，**每步做完都可以单独构建**。

### 4.1 动作池：本地缺的是 5 项，不是 6 项

上游「更多操作」面板的内容由两样东西决定，先分清，否则会改错列表：

- **默认顺序与默认开关**来自 `internal val MoreActionIds`（`ui/book/read/ReadBookContract.kt:545-552`），**正好 28 项**，类型是 `List<String>`，只有 id。`ReaderMoreActionsSheet.kt:91-93` 写 `state.menuConfig.moreActionItems.ifEmpty { MoreActionIds.map { ReadBookButtonConfigItem(it, true) } }` —— 用户没配过时整池全开。
- **图标、文案、适用条件、点击行为**来自 `private fun moreActionSpecs(...)`（`ReaderMoreActionsSheet.kt:307-420`），也是 28 项，但**定义顺序与 `MoreActionIds` 不同**（`moreActionSpecs` 把 `toc_rule` / `charset` 提到 `ai_chat` 之前，`highlight_rule` / `read_style` 也提前）。**格子顺序由 config 决定，所以照 `MoreActionIds` 抄，不要照 `moreActionSpecs` 抄。**
- 「配置更多操作」那一格是运行时追加的（`ReaderMoreActionsSheet.kt:117-122` 的 `orderedVisibleActions(config, specs) + MoreActionSpec(id = "configure_more_actions", ...)`），**不属于上面任何一个池，凑数时不要把它算进 28**。本地对应 `MORE_ACTION_CONFIG_ENTRY`（`ReaderPage.ets:110-112`）在 `getVisibleMoreActions()` 末尾追加（`:3875`），**这一处已经是对的，别动**。

本地要改的是**两个**列表，不是一处：

| 文件 | 位置 | 现有条数 | 字段 |
| --- | --- | --- | --- |
| `entry/src/main/ets/pages/ReaderPage.ets` | `:85-109` `READER_MORE_ACTIONS` | 23 | `id` / `label` / `glyph` / `scopeLabel` / `migrated` |
| `entry/src/main/ets/data/ReaderMoreActionsRepository.ets` | `:9-33` `READER_MORE_ACTION_DEFAULTS` | 23 | 只有 `id` / `enabled` |

两个列表**必须同序、同步增删**。只改前者，格子能出现在面板里但存不进配置；只改后者，配置里有个 id 而 `READER_MORE_ACTIONS` 找不到它（`getVisibleMoreActions()` `:3870` 的 `find` 返回 `undefined` 后直接跳过），格子永远不显示。

缺的**5 项**（上游 28 − 本地 23）：

| id | 上游图标 | 上游适用条件 | 本地处理 |
| --- | --- | --- | --- |
| `source_login` | `AutoMirrored.Filled.Login` | `isReadMenuActionApplicable("source_login", state)` | 加进两池，`migrated: false` |
| `source_pay` | `Payment` | `isReadMenuActionApplicable("source_pay", state)` | 加进两池，`migrated: false` |
| `edit_source` | `Edit` | `isReadMenuActionApplicable("edit_source", state)` | 加进两池，`migrated: false` |
| `disable_source` | `Block` | `isReadMenuActionApplicable("disable_source", state)` | 加进两池，`migrated: false` |
| `ai_chat` | `AutoMirrored.Filled.Chat` | 无 `applicable`（恒真） | 加进两池，`migrated: false` |

**`ai_summary` 与 `ai_rewrite` 不要加**。它们不在 `MoreActionIds` 里——那两个属于共享图标池 `ReadBookButtonIds`（`ReadBookContract.kt:523-546`，22 项，喂顶栏 / 浮动图标 / 底栏），本地 `READER_ACTION_OPTIONS`（`data/ReaderSettingsRepository.ets:653-681`）**已经有了**。加进 `READER_MORE_ACTIONS` 会让同一件事在两池各出现一次。

补完后的全量顺序照 `MoreActionIds`（28 项，`configure_more_actions` 不入池）：

`source_custom_button` / `source_login` / `source_pay` / `edit_source` / `disable_source` / `change_source` / `refresh` / `download` / `audio_download` / `ai_chat` / `edit_content` / `add_bookmark` / `text_processing` / `reverse_content` / `re_segment` / `del_ruby` / `del_h` / `toc_rule` / `charset` / `image_style` / `page_anim` / `simulated_reading` / `get_progress` / `cover_progress` / `highlight_rule` / `read_style` / `bottom_button_config` / `log`

对照本地 23 项现状：把上游那 5 项剔除后，剩下的 23 项**逐位与上游一致**（`toc_rule` / `charset` 就在 `del_h` 之后、`image_style` 之前，`highlight_rule` / `read_style` 就在 `cover_progress` 之后）。所以这不是「重排」，是**按上游位置插入 5 行**：`source_login` / `source_pay` / `edit_source` / `disable_source` 插在 `source_custom_button` 之后、`change_source` 之前（第 2–5 位），`ai_chat` 插在 `audio_download` 之后、`edit_content` 之前（第 10 位）。

**顺序不会冲掉用户已存的配置**：读的是 `moreActionsConfig` 里存的 id 序列，数组顺序只决定「没配过时」的默认格子顺序。存量设备存的是旧 23 项序列，新加的 5 个 id 靠 `normalize()`（`data/ReaderMoreActionsRepository.ets:65-83`）兜底——`:77-81` 已经在做「不在 `seen` 里的按 `READER_MORE_ACTION_DEFAULTS` 顺序追加到末尾」，**这段是对的，不要改**。所以老设备升级后这 5 项会自动出现在配置列表末尾，且全是「未迁移」，不需要额外迁移代码。

`glyph` 照 `AppGlyphName` union（`entry/src/main/ets/components/AppGlyph.ets:1`）现有的取，**不要新增字形名**——那会牵动全部调用方。现成可用的：`source_login` 用 `profileWeb`、`source_pay` 用 `profileSell`、`edit_source` 用 `edit`、`disable_source` 用 `lock`、`ai_chat` 用 `sparkles`。觉得别扭就用 `info`，也别去改 `AppGlyph.ets`。

`scopeLabel` 照上游 `readMenuActionScopeLabelRes` 的口径填：`source_login` / `source_pay` / `edit_source` / `disable_source` 一律写 `仅网络书`（本地恒不可用，这个标签只是说明它本来属于哪类书）；`ai_chat` 留空串。

### 4.2 适用条件收口

`isMoreActionApplicable()`（`ReaderPage.ets:3842-3850`）现在是：

```ets
private isMoreActionApplicable(id: string): boolean {
  if (id === 'source_custom_button') { return false; }
  if (id === 'change_source' || id === 'refresh' || id === 'download') { return !this.book.isLocal; }
  if (id === 'toc_rule') { return this.book.isLocal && this.book.format === 'txt'; }
  if (id === 'charset') { return this.book.isLocal; }
  if (id === 'del_ruby' || id === 'del_h') { return this.book.isLocal && this.book.format === 'epub'; }
  if (id === 'get_progress' || id === 'cover_progress') { return false; }
  return true;
}
```

注意最后那句 `return true` 是**兜底**：4.1 新加的五项如果什么都不写，会直接变成格子。所以这批必须显式判。

改成：

```ets
private isMoreActionApplicable(id: string): boolean {
  if (id === 'source_custom_button') { return false; }
  // 书源四项 + AI 对话：本地 book.isLocal 恒 true（data/BookRepository.ets:995/1149/1211/2625 全写死），
  // 上游条件是 !isLocalBook 一类，写 !isLocal 与写 false 行为完全等价；
  // 直接写 false 并留这行注释，免得后来接书源的人以为「条件已经写好了，只是这本书没开」。
  if (id === 'source_login' || id === 'source_pay') { return false; }
  if (id === 'edit_source' || id === 'disable_source') { return false; }
  // AI 在范围之外，见 docs/PROJECT.md:46-48。
  if (id === 'ai_chat') { return false; }
  if (id === 'change_source' || id === 'refresh' || id === 'download') { return !this.book.isLocal; }
  if (id === 'toc_rule') { return this.book.isLocal && this.book.format === 'txt'; }
  if (id === 'charset') { return this.book.isLocal; }
  if (id === 'del_ruby' || id === 'del_h') { return this.book.isLocal && this.book.format === 'epub'; }
  // 上游条件是 inBookshelf && isReadingProgressSyncConfigured。本地 WebDAV 已落地（lib/WebDav.ets），
  // inBookshelf 也判得出，但进度同步的读写入口本批不做，放进格子就是个点不动的格。
  if (id === 'get_progress' || id === 'cover_progress') { return false; }
  return true;
}
```

三条写进回报：

1. **五项恒 `false` 是有意的偏离**。真按上游写 `!this.book.isLocal`，行为完全一样（`isLocal` 恒 `true`），但代码会误导后来人。这五项**保留在动作池里**（`migrated: false`），所以会出现在「配置更多操作」面板里、带「未迁移」标记，只是永远不会成为格子。
2. **`ai_summary` / `ai_rewrite` 不在这里判**——它们不在 `READER_MORE_ACTIONS` 里（见 4.1），本节只处理 `ai_chat`。
3. **不要顺手把 `download` 改成 `false`**。本地 `isLocal` 恒 `true` 让它已经恒假，这条本来就对，别动。

### 4.3 格子补「更多」三角

先把上游的账对上，这里有两个容易混的概念：

- **画不画三角（`hasMore`）只有 3 项**：`ReaderMoreActionsSheet.kt:199-200` 写死 `val hasMore = action.id == "change_source" || action.id == "refresh" || action.id == "source_custom_button"`。
- **会不会展开（`expanded = true`）有 5 项**：上面三项通过 `onMoreClick = { expanded = true }`（`:212`）展开；`image_style` / `page_anim` 是 `onClick = { expanded = true }`（`:204-208`）——**这两项连三角都没有，点整格就开菜单**。

格子原语 `ui/widget/components/reader/ReaderMenuActionSquare.kt`：`:39` `hasMore: Boolean = false`、`:41` `onMoreClick: (() -> Unit)? = null`、`:62` `Spacer(Modifier.height(if (hasMore) 6.dp else 8.dp))`、`:72-75` `if (hasMore && onMoreClick != null) { HorizontalDivider(color = surfaceContainer); Box(Modifier.fillMaxWidth().height(16.dp).clickable(onClick = onMoreClick)) { Icon(ExpandMore, 12.dp) } }`。

本地判定 `moreActionHasSubmenu()`（`ReaderPage.ets:3863-3865`）——`id === 'change_source' || id === 'refresh' || id === 'source_custom_button'`——**与上游完全一致，不要动**。问题在另外两处：

1. 格子（`:7445-7469`）把 `.onClick(() => this.selectMoreAction(action))` 挂在**整个 `Column`** 上，三角那条 `Row`（`:7461-7465`）只是画出来的、没有自己的点击区。结果是**看起来能点、点了走的却是主操作**。
2. `image_style` / `page_anim` 在 `selectMoreAction()`（`:3976-3980`）里直接开面板，**这与上游行为一致，不要改**。

**本批只做第 1 处**。三角那条 `Row` 加自己的 `.onClick`，点它只切 `moreActionMenuId`，不触发主操作。

**不要**把 `image_style` / `page_anim` 加进 `moreActionHasSubmenu()`。任务书早期版本要求「三角补到 5 项」是错的：上游那两项不画三角，加了会多出三种上游没有的视觉。

改法三步。

**① 新增两个 `@State`**（放在 `moreActionPage` 附近，`:6xx` 那一片 `@State` 区）：

```ets
// 哪一格展开了二级菜单（空串 = 都没展开）。
@State private moreActionMenuId: string = '';
```

**② 三角那条 `Row` 加点击区**（`:7461-7465`）：

```ets
if (this.moreActionHasSubmenu(action.id)) {
  Divider().color(this.readerMenuForegroundAlpha('26')).strokeWidth(1).width('100%')
  // 上游 ReaderMenuActionSquare.kt:72-75：这条 16 高的点击带是独立点击区，
  // 点它只展开二级菜单，不触发格子本身的主操作。
  Row() {
    AppGlyph({ name: 'profileExpandMore', tint: this.readerMenuForeground(), glyphSize: 12 })
    }.width('100%').height(16).justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.moreActionMenuId = this.moreActionMenuId === action.id ? '' : action.id;
    })
}
```

注意两点：`Divider` 要加 `width('100%')`，否则默认按内容宽、画出来只有一小截；分隔线颜色用 `readerMenuForegroundAlpha('26')`（= 0.15），与本地其它分隔线同口径，别新写一个 `'#4A4C5666'`。

**③ 二级菜单本体先不做，只留状态**。原因写清楚：`change_source` / `refresh` / `source_custom_button` 三项的主操作本身都未迁移（`migrated: false`），画一个点不动的菜单没有意义。所以 `moreActionMenuId` 这一批只是「记住展开的是哪一格」，格子背景跟着变色即可——在格子 `Column` 的 `.backgroundColor(...)` 那行（`:7467`）改成：

```ets
.backgroundColor(this.moreActionMenuId === action.id
  ? this.readerMenuSelectedFill()
  : '#202127')
```

`readerMenuSelectedFill()` 是批 1 新增的方法（见 1.5）。如果按批 1 的排期还没落地，这一批就先不接选中色，把 `.backgroundColor('#202127')` 原样留着，`.onClick` 照加——**点击区与选中色是两件事，别因为批 1 没做完就把 ③ 也停了**。

**④ 清状态的时机**：面板关闭 / 翻页 / 选中动作时把 `moreActionMenuId` 清空。最小实现是在 `selectMoreAction()`（`:3947`）第一句加 `this.moreActionMenuId = '';`，以及 `getMoreActionPages()` 里页码变化时清（`onChange` `:7474`）。不接二级菜单本体时这条影响很小，但加了不影响任何现有行为，顺手加。

### 4.4 配置面板改真拖拽

上游 `MoreActionsConfigContent`（`ReaderMoreActionsSheet.kt:276-306`）用 `ReorderableConfigList(initialEntries, onDismiss = onCancel, onConfirm)`，条目是 `ConfigListEntry(id, enabled, icon, label, subtitle)` —— 右侧是**开关**，左侧有拖拽把手，**没有上下箭头**。

本地 `moreActionConfigRow()`（`:3913-3945`）右侧是「眼睛图标切换可见性 + 上下箭头 + 一个画着拖拽把手但不能拖的图标」，共四个可点区。

三步改造：

**① 眼睛图标换成 `UiSwitchControl`**（`entry/src/main/ets/components/UiSwitchControl.ets`，批 2 那批已做好的自绘开关）：

```ets
UiSwitchControl({
  checked: config.enabled,
  interactive: true,
  onChange: (value: boolean) => { this.setMoreActionEnabled(config.id, value); }
})
```

需要一个新方法 `setMoreActionEnabled(id, enabled)`（现有的 `toggleMoreAction(id)` 是取反，加一个显式设值的版本，或直接把 `toggleMoreAction` 改名成 `setMoreActionEnabled` 并在调用点传 `!config.enabled`）。

**② 上下箭头删掉**，改真拖拽。本地在 `pages/BookshelfPage.ets:2481` 有用过 `.onMove` 修好的先例（`Grid` 的 `editMode`）。但这里是 `List`/`Scroll` 里的行。

**做法**：把 `Scroll` 内那个 `ForEach` 换成 `List`：

```ets
List() {
  ForEach(this.draftMoreActions, (config: ReaderMoreActionConfig, index: number) => {
    ListItem() {
      this.moreActionConfigRow(config, index)
    }.width('100%')
  }, (config: ReaderMoreActionConfig) => config.id)
}
.width('100%').layoutWeight(1)
.onMove((from: number, to: number) => { this.moveMoreActionTo(from, to); })
.editMode(true)
```

新方法：

```ets
private moveMoreActionTo(from: number, to: number): void {
  if (from === to || from < 0 || to < 0
    || from >= this.draftMoreActions.length || to >= this.draftMoreActions.length) {
    return;
  }
  const updated = this.draftMoreActions.slice();
  const moved = updated.splice(from, 1)[0];
  if (moved === undefined) { return; }
  updated.splice(to, 0, moved);
  this.draftMoreActions = updated;
}
```

**③ 拖拽把手保留但不再可点**（`.hitTestBehavior(HitTestMode.None)`），它现在只是视觉提示。`moveMoreAction(index, delta)` 与两个箭头图标一并删掉。

**若 List 的 onMove 在 `Scroll`/弹层里不生效**：这是可能的（`onMove` 是 `List`/`Grid` 自身的编辑态手势，嵌在 `bindSheet` 或高度受限容器里可能拿不到手势）。**先写探针验**，验不过就退化成「保留上下箭头 + 把手仅视觉」并在回报里写明「上游的真拖拽在本容器里做不到，保留箭头作为替代操作」。**不要**假装做了拖拽。

### 4.5 格子尺寸与间距

上游 `MoreActionsPager`（`ReaderMoreActionsSheet.kt:142-190`）：

- `pages = actions.chunked(8)` —— 每页 8 格（2 行 × 4 列），本地 `getMoreActionPages()`（`:3853`）已是 `chunked(8)`，**这一条已对齐**；
- `itemSize = (maxWidth - 56.dp) / 4`；`rowCount = if (actions.size > 4) 2 else 1`；
- 页高 `itemSize * rowCount + if (rowCount == 2) 24.dp else 16.dp`；
- 每页 `Column(padding start 16 / end 16 / bottom 16, spacedBy 8)`；每行 `Row(fillMaxWidth, spacedBy 8)`；**不足 4 个用 `Spacer(weight 1f)` 补齐**。

本地 `:7418-7488` 用 `Grid { GridItem }` + `columnsTemplate('1fr 1fr 1fr 1fr')` + `rowsGap(8).columnsGap(8)`，效果等价但**最后一行不足 4 格时的对齐方式不同**：Grid 会让它们左对齐挤在一起，上游是每格固定 `itemSize` 宽、用 Spacer 撑开。

**这一条不改**。Grid 的左对齐在 4 列等宽场景下视觉差异极小（最后一格不满时右侧留白），改成 Row + Spacer 会让代码复杂很多。回报里写明「与上游的最后一行对齐方式不同，判定为可接受差异」。

### 4.6 这一批不要动

- `getMoreActionPages()` 的 `chunked(8)`。
- `moreActionUnavailableSheet()`（`:3994`）与 `moreActionConfigurationSheet()`（`:4017`）的容器几何。
- 配置面板里的「未迁移」小字（`:3924-3926`），它是有用的如实标注。

### 4.7 上机验收

1. 打开「配置更多操作」面板截图：列表总行数从 23 变成 28，能看见 `书源登录` / `书源支付` / `编辑书源` / `停用书源` / `AI 对话` 五项，五项都带「未迁移」小字。
2. 同上一张图里确认右侧是**开关**、没有上下箭头；拖一下某一项，松手后顺序变了，点保存再重开面板顺序保持。**若拖不动**，截图证明箭头已删且把手不可点，并在回报里写明这一条没做到。
3. 回到更多操作面板截图：格子**仍然是 23 格，且顺序与改之前逐格一致**。原因：那 5 项在 `isMoreActionApplicable` 里恒 `false`，`getVisibleMoreActions()`（`:3867-3876`）会把它们整个滤掉，一个格子都不占。**格子没变是对的，不是漏做**，真正的验证在上一张图的配置列表里。
4. 点「换源」格子**底部那条三角**，截图：格子底色变（若批 1 已落地）且**没有**弹「尚未迁移」；再点格子主体，截图：弹「此操作尚未迁移」。这两张图证明三角与主体是两个点击区。
5. 点「图片样式」格子的主体，截图：仍然直接开出四项菜单（默认/铺满/文字/单图）——这一条是「没改」的证据，用来对照第 4 条。
6. 构建无新增告警。

## 批 5：设置面板页签行与高度

上游 `app/src/main/java/io/legado/app/ui/book/read/sheet/ReadStyleSheet.kt`（**151 行**，注意在 `sheet/` 子目录，不在 `ui/book/read/` 根下）的 `ReadStyleContent` `:40`，页签原语 `ui/widget/components/tabRow/CardTabRow.kt`，高度动画 `ui/widget/components/pager/PagerHeight.kt`，按钮 `ui/widget/components/button/series/SmallTonalButton.kt`，路由页外壳 `ui/book/read/ReadBookMenuBar.kt:914-966` 的 `ReadBookMenuRoutePage`。本地对应 `entry/src/main/ets/pages/ReaderSettingsPage.ets`（4,084 行，**LF**）的 `settingsContent()` `:737-791`、`menuSettingsContent()` `:969-1000`、`informationSettingsContent()` `:1537-1618`、`moreSettingsContent()` `:1620-1719`。

这一批只碰外壳，不动三个页面里的任何一行设置项（那些是批 4 与外层任务的范围）。

### 5.1 页签行统一成一个组件（必做，先做这一步）

本地现在有**三套**自绘页签行，样式各不相同：

| 位置 | 条目 | 字号 | 圆角 | 间距 | 选中字重 |
| --- | --- | --- | --- | --- | --- |
| `settingsContent` 底部四 tab（`:772-785`） | 全局 / 菜单 / 信息 / 更多 | 10 | 15 | 无（`layoutWeight(1)` 紧贴） | 无 |
| `menuSettingsContent` 三 tab（`:976-988`） | 菜单栏 / 底栏布局 / 顶栏布局 | 11 | 15 | 无 | 无 |
| `informationSettingsContent` 两 tab（`:1545-1556`） | 页眉 / 页脚 | 11 | 14 | `margin({left:8})` | 无 |

上游 `CardTabRow.kt` 只有一套，逐条抄下来是：

- `:70` `animSpec = if (isSelectionChanged) tween<Color>(200) else snap()`；`:63-68` 用 `lastSelectedTabIndex` 判「是不是真的换了选中项」。
- `:72-79` 外层 `Row(fillMaxWidth, horizontalArrangement = Arrangement.spacedBy(8.dp))`。
- `:80-113` 每项底色 `animateColorAsState(selected ? secondaryContainer : surfaceContainerLow)`；文字色 `onSecondaryContainer` / `onSurfaceVariant`；`NormalCard(cornerRadius = 12.dp)`，非滚动模式给 `Modifier.weight(1f)`。
- `:115-121` 内层 `Box.padding(horizontal = 8.dp, vertical = 8.dp)`。
- `:122-140` 文字 `labelMediumEmphasized`（**13sp**，`Typography.kt:37` 的 `labelMedium = footnote1 // 13.sp`），选中时 `FontWeight.Bold`、未选中 `Normal`，`maxLines = 1`，`textAlign = Center`。

**注意「未选中也要有底色」**：上游未选中是 `surfaceContainerLow`，不是透明。本地底部四 tab 未选中已经给了 `rsetChipBgAlt`，另外两处给了 `rsetCardBg`，这点本来就对，只是色值要收敛成一个。

做法：在 `ReaderSettingsPage.ets` 里新增一个私有 `@Component struct ReaderTabRow`（放在文件尾部现有私有 struct 区，`struct MenuSettingOption` `:4032` 那一带），三处调用点全部换掉。

```ets
@Component
struct ReaderTabRow {
  @Prop titles: string[] = [];
  @Prop selectedIndex: number = 0;
  // 右侧方形附加钮（上游 info/padding 页那个「页边距」入口，CardTabRow 的 tabEndContent）
  @Prop trailingIcon: Resource | undefined = undefined;
  onSelect: (index: number) => void = () => {};
  onTrailing: () => void = () => {};
  @StorageProp('rsetSelectedBg') rsetSelectedBg: string = '#454B62';
  @StorageProp('rsetSelectedText') rsetSelectedText: string = '#ECECF0';
  @StorageProp('rsetChipBgAlt') rsetChipBgAlt: string = '#1E1F25';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';

  build() {
    Row({ space: 8 }) {
      ForEach(this.titles, (title: string, index: number) => {
        Text(title)
          .fontSize(13)
          .fontWeight(index === this.selectedIndex ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(index === this.selectedIndex ? this.rsetSelectedText : this.rsetTextTertiary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({ left: 8, right: 8, top: 8, bottom: 8 })
          .backgroundColor(index === this.selectedIndex ? this.rsetSelectedBg : this.rsetChipBgAlt)
          .borderRadius(12)
          // ArkUI 的 .animation() 只在属性变化时生效，首次挂载是直接落终值，
          // 与上游 CardTabRow 的「首次 snap、换选中才 tween(200)」语义相同，不需要额外判首次。
          .animation({ duration: 200, curve: Curve.EaseOut })
          .onClick(() => this.onSelect(index))
      }, (title: string, index: number) => index.toString() + '-' + title)

      if (this.trailingIcon !== undefined) {
        Stack() {
          Image(this.trailingIcon).width(18).height(18).fillColor(this.rsetTextPrimary)
        }
        .width(36).height(36).borderRadius(12)
        .backgroundColor(this.rsetChipBgAlt)
        .onClick(() => this.onTrailing())
      }
    }
    .width('100%')
  }
}
```

三处调用点替换后的样子（标题数组直接沿用中文，不要换成上游的 `read_config_global_theme` 这类资源名——本地设置页全部是中文字面量，混进来会很不一致）：

```ets
// 1) settingsContent 底部四 tab（原 :772-785）
ReaderTabRow({
  titles: ['全局', '菜单', '信息', '更多'],
  selectedIndex: this.selectedSettingsTab,
  onSelect: (index: number) => this.selectSettingsTab(index)
})
.padding({ left: 14, right: 14, top: 10, bottom: 16 })

// 2) menuSettingsContent 三 tab（原 :976-988）
ReaderTabRow({
  titles: ['菜单栏', '底栏布局', '顶栏布局'],
  selectedIndex: this.selectedMenuSettingsTab,
  onSelect: (index: number) => { this.selectedMenuSettingsTab = index; }
})
.padding({ left: 14, right: 14, bottom: 8 })

// 3) informationSettingsContent 两 tab + 右侧页边距方钮（原 :1545-1560）
Row() {
  ReaderTabRow({
    titles: ['页眉', '页脚'],
    selectedIndex: this.infoSubTab,
    trailingIcon: $r('app.media.app_padding'),
    onSelect: (index: number) => { this.infoSubTab = index; },
    onTrailing: (): void => { this.openDetailSheet('页边距', '页面内边距与正文留白设置'); }
  }).layoutWeight(1)
}
.width('100%')
.padding({ left: 14, right: 14, bottom: 8 })
```

**顺手修掉一个既有 bug**：底部四 tab 里第 1 个的 `fontColor` 写死成 `this.rsetSelectedText`、后三个写死成 `this.rsetTextTertiary`（`:773`、`:776`、`:779`、`:782`），等于第一个无论是否选中都是高亮文字色。换成本组件后这个 bug 自然消失，**但回报里要点出来修了什么**，别让它悄悄没了。

### 5.2 面板高度：先探针，再决定做到哪一档

上游的高度机制是「面板高度跟着内容走」：

- `ReadStyleSheet.kt:65-66` `pageHeights = remember { mutableStateMapOf<Int, Int>() }` + `animatedHeight by rememberPagerAnimatedHeight(pagerState, pageHeights)`；`:91-93` 每页 `onSizeChanged { pageHeights[page] = size.height }`。
- `PagerHeight.kt:30` `rememberPagerAnimatedHeight` 按 `currentPage + currentPageOffsetFraction` 在**相邻两页高度之间线性插值**，再 `animateDpAsState` 用 `spring(dampingRatio = Spring.DampingRatioNoBouncy, stiffness = Spring.StiffnessMedium)` 平滑（源码注释写了理由：快速滑过高-低-高会剧跳，所以用弹簧）。
- `AppModalBottomSheet.kt:134-137` 外层上限是容器高的 `0.8f`，`:165` `heightIn(max = maxHeight)`。

本地现在是写死百分比：`settingsSheetHeight()` `:2331-2336` 返回 tab0 `'62%'` / tab1 `'68%'` / tab2 `'70%'` / tab3 `'86%'`。

**先做探针，别直接改。** 在 `ReaderSettingsPage.ets` 里临时把 `informationSettingsContent()` 的 `Scroll` 换成一个极短的内容（两行文字），构建上机，看面板高度是不是跟着缩了。

- **如果跟着缩** → 说明容器高度是内容驱动的，直接按下面 A 档做。
- **如果没跟着缩、仍是 70%** → 高度来自 `settingsSheetHeight()`，按 B 档做（只做切页过渡动画，不做内容自适应），**并在回报里写一句「内容自适应高度在 ArkUI 的 Swiper 上未成立，原因是 `settingsSheetHeight()` 写死百分比」**。

#### A 档（内容自适应，探针通过才做）

给每页的**内层 `Column`**（不是外层 `Scroll`）挂 `onAreaChange` 量内容高，然后按相邻两页插值。外层 `Scroll` 的高度等于容器给的高度，量它没有意义。

```ets
@State settingsPageHeights: number[] = [0, 0];
@State settingsPageScrollOffset: number = 0;   // 0..1，Swiper 换页过程中的插值系数
@State settingsPagerHeight: number = 0;

// 内容高变化时重算
private reportSettingsPageHeight(page: number, height: number): void {
  if (!Number.isFinite(height) || height <= 0) { return; }
  const current = this.settingsPageHeights[page];
  if (Math.abs(current - height) < 0.5) { return; }
  const next: number[] = this.settingsPageHeights.slice();
  next[page] = height;
  this.settingsPageHeights = next;
  this.applySettingsPagerHeight();
}

// 按「当前页 + 偏移系数」在相邻两页高度之间插值，对应上游 rememberPagerAnimatedHeight
private applySettingsPagerHeight(): void {
  const from = this.settingsPageHeights[this.selectedSettingsTab];
  const toIndex = this.selectedSettingsTab + (this.settingsPageScrollOffset > 0 ? 1 : -1);
  const to = toIndex >= 0 && toIndex < this.settingsPageHeights.length ? this.settingsPageHeights[toIndex] : from;
  let target = from;
  if (Number.isFinite(from) && Number.isFinite(to) && from > 0 && to > 0) {
    target = from + (to - from) * Math.abs(this.settingsPageScrollOffset);
  }
  if (!Number.isFinite(target) || target <= 0) { return; }
  // 上游是 spring(NoBouncy, StiffnessMedium)；本地统一用 springMotion(0.35, 0.9)，注意弹簧曲线不能配 duration
  this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.9) }, () => {
    this.settingsPagerHeight = target;
  });
}
```

挂法：

```ets
Swiper() {
  Scroll() {
    Column() { /* globalSettingsPage 现有内容 */ }
      .width('100%')
      .onAreaChange((_old: Area, area: Area) => {
        this.reportSettingsPageHeight(0, parseFloat(String(area.height)));
      })
  }.layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)

  Scroll() {
    Column() { /* menuSettingsTabPage 现有内容 */ }
      .width('100%')
      .onAreaChange((_old: Area, area: Area) => {
        this.reportSettingsPageHeight(1, parseFloat(String(area.height)));
      })
  }.layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
}
```

`Swiper` 的 `.onChange((index: number) => …)` 里除了原有 `selectSettingsTab`，再补 `this.settingsPageScrollOffset = 0; this.applySettingsPagerHeight();`。若 `Swiper` 能挂 `.onAnimationStart` / `.onAnimationEnd` 拿到过程中的偏移就用来更新 `settingsPageScrollOffset`，**拿不到就直接置 0、只做「换页后到新高度」的一次过渡**，这也够用——如实写清用了哪一种。

外层面板容器的高度从 `settingsSheetHeight()` 的百分比改成：

```ets
.constraintSize({
  maxHeight: this.settingsPagerHeight > 0 ? this.settingsPagerHeight + 150 : '80%'
})
```

（`+ 150` 是抓手 28 + 标题行 ~52 + 页签行 ~56 的粗略总量，落地时用实测值替换，别照抄这个数。）`settingsSheetWidth()` 保持原样。

#### B 档（探针不通过时做这个）

`settingsSheetHeight()` 的三档改成上游口径：

```ets
private settingsSheetHeight(): string {
  // 上游 AppModalBottomSheet.kt:134-137 上限是容器高的 0.8；本地 tab3 原来给到 86% 已超上限。
  if (this.selectedSettingsTab >= 2) { return '80%'; }
  return this.selectedSettingsTab === 0 ? '62%' : '68%';
}
```

再给 `Swiper` 挂 `.animation({ duration: 200, curve: Curve.EaseOut })`，让 tab0 ↔ tab1 切页时高度变化有个过渡。**这一档做不出上游那种「内容多高面板就多高」，回报里必须写清楚。**

### 5.3 面板头部按上游路由页做（必做）

上游两个入口的形态不同，必须分开处理：

- **信息**：`ReadBookMenuBar.kt:660-668` 的 `onOpenInformationConfig → OpenReadMenuRoute(InformationConfig)`，是**菜单内的路由页**，外壳 `ReadBookMenuRoutePage`（`:914-966`）：`Column(fillMaxWidth, heightIn(max), padding(top = 16.dp, bottom = 16.dp + bottomPadding))`，标题行 `Row(fillMaxWidth, padding(start = 16.dp, end = 16.dp, bottom = 16.dp), CenterVertically)` 内 = `SmallTonalButton(back)` + `AppText(title, weight(1f), padding(start = 12.dp), titleMedium)` + `Spacer(width(48.dp))`。
- **更多**：`onOpenMoreConfig → ShowSheet(MoreConfig)`，是**独立底部弹层**，`AppModalBottomSheet(title = more_setting)`：抓手 + **居中标题**（`titleMediumEmphasized`，`padding(horizontal = 56.dp)`）+ 内容，**没有返回钮**。

本地现在是同一个头部三处共用（`:742-760`）：返回钮 38×38 圆角 19、图标 22、标题 17 号 `margin({left:10})`，标题文字按 tab 在「阅读界面 / 信息 / 更多设置」之间切。

改成分支：

```ets
if (this.selectedSettingsTab === 2) {
  // 信息：上游路由页形态 —— 左返回 32×32、标题 16 号、右侧 48 占位
  Row() {
    Stack() {
      Image($r('app.media.reader_back')).width(18).height(18).fillColor(this.rsetTextSecondary)
    }
    .width(32).height(32).borderRadius(16)
    .backgroundColor(this.rsetChipBgAlt)          // 上游 Tonal = surfaceContainerLow
    .onClick((): void => { this.selectedSettingsTab = this.previousMainSettingsTab; })
    Text('信息')
      .fontSize(16).fontColor(this.rsetTextPrimary).maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .layoutWeight(1).margin({ left: 12 })
    Row().width(48)                              // 上游右端 Spacer(48.dp)，让标题真正居中
  }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
} else if (this.selectedSettingsTab === 3) {
  // 更多：上游是独立弹层，标题居中、无返回钮（返回靠底部页签切回）
  Text('更多设置')
    .fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.rsetTextPrimary)
    .textAlign(TextAlign.Center).width('100%')
    .padding({ left: 56, right: 56, bottom: 16 })
} else {
  // 全局 / 菜单：上游 ReadStyleContent 自己不带标题行（标题在 ReadBookMenuRoutePage 上），
  // 本地这一层是全屏页与 sheet 共用的，保留返回钮但按路由页尺寸收口。
  Row() {
    Stack() {
      Image($r('app.media.reader_back')).width(18).height(18).fillColor(this.rsetTextSecondary)
    }
    .width(32).height(32).borderRadius(16)
    .backgroundColor(this.rsetChipBgAlt)
    .onClick((): void => { this.onBack(); })
    Text('阅读界面')
      .fontSize(16).fontColor(this.rsetTextPrimary).maxLines(1)
      .layoutWeight(1).margin({ left: 12 })
    Row().width(48)
  }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
}
```

**三处尺寸的依据**（别自己发挥）：

- `SmallTonalButton` 走 `SeriesButton(size = if (text == null) smallContainerSize() else null, …)`，而 `SmallPlainButton.kt:11-14` 里 `smallContainerSize() = squareSize(SmallButtonSize)`、`SmallButtonSize = 32.dp`、`smallIconSize = 18.dp`。→ **32×32、图标 18**。
- 形状是 `SmallButtonShape = RoundedCornerShape(50)`（`SeriesIconButton.kt:56`）→ 本地 `borderRadius(16)` 就是半径一半的圆。
- Tonal 底色 `LegadoTheme.colorScheme.surfaceContainerLow`（`SeriesIconButton.kt:277-310` 的 `containerColor(style)` 分支）→ 本地取 `rsetChipBgAlt`（`'#1E1F25'`，与 `DEFAULT_DARK.surfaceContainerLow = '#1A1B21'` 最接近）。**不要用 `rsetInnerBg`（`'#292A31'`）**，那是 `ui/` 公共组件里输入框那种层级，比上游 Tonal 重一档。
- 标题 `titleMedium`（`Typography.kt:29`，**16.sp**）→ `fontSize(16)`。当前 17 号要大一号，改掉。
- 标题行 `padding(start 16, end 16, bottom 16)`，标题 `padding(start 12)` → 本地 `padding({left:16,right:16,bottom:16})` + `margin({left:12})`。当前 `bottom:14` 偏小。

抓手（`showHandle` 时的 32×4）保持不动——上游 `BottomSheetDefaults.DragHandle` 也是这么画的，只有一个细节：上游手柄色是 `onSurfaceVariant`，本地 `rsetHandle`（`'#C5C6CD'`）语义一致，不改。

### 5.4 tab2 / tab3 的容器尺寸

上游：信息是路由页（同一层菜单内，宽度不变）；更多是独立弹层（全宽、上限 80%）。本地 `settingsSheetWidth()` `:2338-2340` 已经是 `tab3 → '100%'` 否则 `'88%'`，方向对，保留。

只有一处要一起改：`asSheet` 时 tab2（信息）的容器位置是 `offset({ y: -18 })` + `alignContent: tab2 ? Center : Bottom`（`:3567-3585`）。上游信息页不是底部弹层、没有「贴近底部」这个概念，所以给 tab2 加 `-18` 偏移在形态上是没问题的（它是居中），**但要把理由写进注释**，否则下一个改这块的人会以为是历史遗留乱写的。

### 5.5 收尾

1. 探针页用完删掉，`grep -rn 'TmpPager\|ProbePage' entry/src/main/ets` 确认零命中后重新构建。
2. 上机逐条看（深色主路径）：
   - 底部四 tab：四个按钮等宽、之间有 8vp 间隙、圆角 12、文字 13 号；选中项加粗 + 深底亮字；切到「信息」时**第一个按钮不再是亮字**（原 bug 已修）。
   - 菜单三 tab：同上，三个等宽。
   - 信息两 tab：两个按钮 + 右侧方形页边距钮同处一行，方钮圆角 12、36×36。
   - 信息页头部：返回钮明显比改动前小（32 vs 38），标题 16 号。
   - 更多页头部：标题水平居中、**没有返回钮**。
   - 切页时高度变化（A 档：跟着内容缩；B 档：有 200ms 过渡）。
3. 提交：`git add -- entry/src/main/ets/pages/ReaderSettingsPage.ets` 单独一个 commit。

### 5.6 回报要写的四件事

1. 探针结果（内容变短面板是否跟着缩），以及最终走的是 A 档还是 B 档。
2. `Swiper` 有没有拿到换页过程中的偏移量；拿不到时用了哪种退化写法。
3. 三处调用点的替换是否全部完成（给 `grep -c "ReaderTabRow({" entry/src/main/ets/pages/ReaderSettingsPage.ets` 的实测数字，应为 3）。
4. 底部四 tab 那个文字色 bug 的现状（修了 / 没修 / 找不到原位置）。

**不要写「设置面板已与上游对齐」。** 这一批只做了页签行、头部尺寸和高度过渡，`moreSettingsContent()` 里那 7 个 `showNotMigrated` 开关、`menuSettingsTabPage` 里还没接的项、以及信息页的字体文件选择与取色器都还是原样。

## 批 6：划词菜单卡片

上游 `app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt`（**725 行**）。本地对应 `entry/src/main/ets/pages/ReaderPage.ets` 的 `readerMarkingSelectionMenu()` `:4856-4935`、`readerSelectionMoreMenu()` `:4945-4993`、`readerSelectionMenuIcon(id)` `:5045-5057`，挂载点 `:6844-6872`。

这一批的落点只有一个 `@Builder`，但形状要改三处，**展开态与折叠态是两套完全不同的卡片**，别当成同一套微调。

### 6.1 先看清楚上游三个卡片各是什么

| 形态 | 触发条件 | 上游容器 | 底色 | elevation | 圆角 | 卡片外留白 |
| --- | --- | --- | --- | --- | --- | --- |
| 展开态（多行） | `expandTextMenu == true` | `:166-190` `NormalCard` 包 `MultiLineMenuView` | `surfaceBright` | **12.dp** | 12.dp | `menuShadowPadding = 12.dp` |
| 折叠态（单行快条） | `else` | `:218-244` `NormalCard` 包 `QuickMenuView` | `surfaceBright` | **6.dp** | 12.dp | `menuShadowPadding = 12.dp` |
| 更多二级弹层 | `!expandTextMenu && anchor != null` | `:263+` `Popup` | 同宿主（继承） | — | 12.dp | `shadowPadding` |

三个关键常量（`:107-108`）：

```kotlin
val menuCardWidth = with(localDensity) { containerSize.width.toDp() } - 32.dp
val menuShadowPadding = 12.dp
```

**`menuShadowPadding` 不是内边距，是给投影留的外边距。** 卡片自己在 `Box(padding = menuShadowPadding)` 里，等于卡片整体向内缩 12dp，投影落在这 12dp 的空白上，不会被裁掉。本地完全没有这一层，所以投影一加就会被父容器裁切——这是本批最容易做错的地方。

### 6.2 底色：别再写 `#242127`

本地三处卡片底色全是硬编码 `'#242127'`：`readerMarkingSelectionMenu()` 的展开态 `:4870`、折叠态 `:4919`，`readerSelectionMoreMenu()` 的容器 `:4990`。

上游取 `LegadoTheme.colorScheme.surfaceBright`，而这个色位在阅读页被**改写成了阅读背景色**。链条在 `ui/book/read/ReadBookColorTheme.kt`：

- `:53-63` `rememberReadBookColorTheme` 三分支：`readBarStyle == 1` → `rememberReadBackgroundTheme`（`:66-109`）；`== 2` → `rememberCustomReadMenuTheme`（`:112-163`）；`else -> null`（不覆盖主题）。
- `:270-284` `withReadSurfaceColors(backgroundColor, containerColor)`：`background / surface / surfaceDim / **surfaceBright** / surfaceContainerLowest` **全部 = `resolvedBackground`**；`surfaceContainer = resolvedContainer`；`surfaceContainerHigh` 不动。

所以：**`readBarStyle == 1` 时划词卡片底色就是阅读背景色**；其余两档才回落到主题的 `surfaceBright`（深色主题下是比 `surface` 亮一档的容器色）。

本地 `data/ThemePalette.ets` 没有 `surfaceBright` 这个键（`:514-521` 只广播八个键），**不要为此新增主题键**——那会牵动与阅读域无关的换肤链路。新增一个方法近似，并写清近似理由：

```ets
/**
 * 划词卡片的容器底色。
 * 上游取 `surfaceBright`，它在 `ReadBookColorTheme.kt:270-284` 的 `withReadSurfaceColors`
 * 里被改成「阅读背景色」；本地没有这个色位，按同一语义直接用纸色（`paperColor`）。
 * 其余两档（跟随系统 / 跟随菜单）上游回落到主题的 surfaceBright，本地用菜单底色近似，
 * 差别是「比正文背景亮一档还是暗一档」，验收只判卡片能不能从正文里分出来。
 */
private readerSelectionCardColor(): string {
  if (this.readBarStyle === 1) { return this.paperColor; }
  return this.readerMenuBaseColor();
}
```

**但只用底色区分不出来。** `readBarStyle == 1` 时卡片与正文同色，全靠投影把它托起来——这正是上游给 12dp / 6dp elevation 的原因。所以 6.3 的投影是本批的硬要求，不是可选项。

### 6.3 投影：先探针，再选一档

本地全仓 `.shadow(` 只有 4 处先例（`entry/src/main/ets/components/BookCover.ets:299`、`entry/src/main/ets/pages/BookInfoPage.ets:730`、`entry/src/main/ets/pages/ReaderSettingsPage.ets:3342` 与 `:3566`），其中 `BookInfoPage.ets:730` 是最接近的：`.shadow({ radius: 12, color: '#33000000', offsetY: 4 })`。

上游 elevation 是环境光 + 键光两层，ArkUI 只有单层 `shadow`，做不出等效。**给两档，探针决定用哪档**：

- **A 档（shadow）**：`.shadow({ radius: 12, color: '#40000000', offsetX: 0, offsetY: 4 })`。验「能不能看出卡片浮起来」。
- **B 档（描边兜底）**：`.shadow(...)` 看不到效果时，改成 `.border({ width: 1, color: this.readerMenuForegroundAlpha('26') })`，并在回报里写「单层 shadow 不足以托起同色卡片，改用描边」。

**探针怎么做**：临时把 `readerSelectionCardColor()` 直接返回 `this.paperColor`，构建上机，长按正文出一行划词卡。看得见卡片边界 → A 档；看不见 → B 档。探完把方法改回正式实现。

### 6.4 展开态：条目从横排改竖排，补高度上限与「编辑菜单项」

本地现在（`:4859-4873`）：

```ets
Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
  ForEach(this.resolveSelectionMenuItems(), (item: ReaderSelectionMenuItem) => {
    Row() {
      if (this.showSelectMenuIcon) { this.readerSelectionMenuIcon(item.id) }
      Text(item.title).fontSize(14).fontColor('#E5E6EB').margin({ left: this.showSelectMenuIcon ? 6 : 0 })
    }
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .onClick(() => this.runSelectionMenuAction(item.id))
  }, …)
}.backgroundColor('#242127').borderRadius(12)
```

上游 `MultiLineMenuView`（`:311-352`）逐条对照：

| 项 | 上游 | 本地现状 | 改成 |
| --- | --- | --- | --- |
| 排列 | `FlowRow`，横向 8dp、纵向 0dp | `Flex(wrap)` 居中 | `Flex({wrap: Wrap, justifyContent: Center})`，横向 8vp、纵向 0（`Row({space:8})` 做不到换行，用 `Flex` + 每项 `margin({right:8})` 或 `Flex` 的 `space` 参数） |
| 高度上限 | `.heightIn(max = 300.dp)` + 竖向滚动 | **无** | `Scroll{ … }.constraintSize({maxHeight:300})` |
| 条目布局 | `Column` 竖排（图标在上、文字在下），居中 | `Row` 横排 | 改 `Column` |
| 图标尺寸 | 16dp | 16 | 不变 |
| 图标与文字间距 | `Spacer(4.dp)` | `margin-left 6` | 4 |
| 文字字号 | `labelMedium` = **13sp** | 14 | 13 |
| 条目内边距 | 展开态 `verticalPadding = 12.dp` | `top/bottom 10` | 12 |
| 末尾「编辑菜单项」 | 有，`Settings` 16 + `Spacer(6)` + `labelSmallEmphasized`（11sp），`padding(H16 V12)` | **无** | 补 |

改完的展开态：

```ets
Column() {
  Scroll() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
      ForEach(this.resolveSelectionMenuItems(), (item: ReaderSelectionMenuItem) => {
        this.selectionMenuColumnItem(item, 12, 8);
      }, (item: ReaderSelectionMenuItem) =>
        `${item.id}-${this.showSelectMenuIcon}-${this.expandTextMenu}-${this.selectionMenuMoreVisible}`)

      // 上游 MultiLineMenuView 末尾追加的「编辑菜单项」行（:330-350）
      Row() {
        AppGlyph({ name: 'settings', glyphSize: 16, tint: this.readerMenuForeground() })
        Text('编辑菜单项').fontSize(11)
          .fontColor(this.readerMenuForeground()).margin({ left: 6 })
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .onClick(() => {
        this.canvasSelectionMenuVisible = false;
        this.animateCanvasSelectionMenu(false);
        this.paintReaderCanvas();
        this.onOpenSettings();
      })
    }
  }
  .scrollable(ScrollDirection.Vertical)
  .scrollBar(BarState.Off)
  .align(Alignment.Top)
  .constraintSize({ maxHeight: 300, maxWidth: Math.max(160, this.readerContentWidth - 32) })
  .backgroundColor(this.readerSelectionCardColor())
  .borderRadius(12)
  // 探针选 A 档保留这行；选 B 档换成：
  // .border({ width: 1, color: this.readerMenuForegroundAlpha('26') })
  .shadow({ radius: 12, color: '#40000000', offsetX: 0, offsetY: 4 })
}
// menuShadowPadding：给投影留的外边距。必须在外层 Column 上，
// 不能与上面那组属性写在同一层——同一层的 padding 是内边距，会连底色一起缩进去，
// 投影仍然贴边被裁。
.padding(12)
```

`selectionMenuColumnItem` 是新增的 `@Builder`，展开态与折叠态共用条目形状：

```ets
@Builder
selectionMenuColumnItem(item: ReaderSelectionMenuItem, verticalPadding: number, endPadding: number) {
  Column() {
    if (this.showSelectMenuIcon) {
      this.readerSelectionMenuIcon(item.id)
      Blank().height(4)              // 上游 Spacer(4.dp)，图标在上、文字在下
    }
    Text(item.title)
      .fontSize(13)
      .fontColor(this.readerMenuForeground())
      .maxLines(1)
  }
  .padding({ left: 0, right: endPadding, top: verticalPadding, bottom: verticalPadding })
  .alignItems(HorizontalAlign.Center)
  .onClick(() => this.runSelectionMenuAction(item.id))
}
```

**关于宽度**：`maxWidth` 给的是**卡片本体**，口径照上游 `menuCardWidth = 屏幕宽 - 32`（`TextActionSelectionMenu.kt:107`），所以写 `readerContentWidth - 32`。外层 `Column` 再加 `padding(12)`，总占位是 `readerContentWidth - 8`，仍在一屏内。

**为什么不把 `.padding(12)` 写进卡片那一层**：ArkUI 的 `.padding(...)` 是**内边距**，会连 `backgroundColor` 一起向内缩；写着写着就变成「卡片变小 12、文字再缩 12」，投影依旧贴着父容器边缘被裁。`menuShadowPadding` 在 Compose 里是 `Box(padding = ...)` 的外层留白，对应到 ArkUI 就是「外面再包一层带 padding 的容器」。**这一层结构不要省**，省了投影就白加。

如果上机看到条目换行位置不对，用 `onAreaChange` 实测宽度替换上面的算式，别硬调数字。

**Scroll 里放 Flex wrap 有个已知风险**：父容器宽度不确定时 `Flex` 可能不换行。上机先验这一条（拖动选到多个条目看是否折行）；不换行就先给内层 `Flex` 加 `.width(this.readerContentWidth - 32 - 24)` 固定宽，再试。

### 6.5 折叠态：条目也改竖排，字号 14 → 13

本地折叠态（`:4874-4931`）结构是对的：`Row{ Scroll(横向){ Row{ ForEach 条目 } }; 分隔线; 三点钮 }`，对应上游 `QuickMenuView`（`:354-418`）的 `Row{ LazyRow(weight 1, fill=false); VerticalDivider; Box }`。要改的只有条目内部的形状与几个数：

| 项 | 上游 | 本地现状 | 改成 |
| --- | --- | --- | --- |
| 条目布局 | `Column` 竖排居中 | `Row` 横排 | 用 6.4 的 `selectionMenuColumnItem(item, 12, 8)` |
| 文字字号 | `labelMedium` 13sp | 14 | 13 |
| 首项左内边距 | 16dp | 16 | 不变 |
| 非首项左内边距 | 10dp | 10 | 不变 |
| 右内边距 | 8dp | 8 | 不变 |
| 上下内边距 | 12dp | 10 | 12 |
| 分隔线 | `outlineVariant.copy(alpha = 0.4f)`、高 20、宽 1 | `'#4A4C5666'`、高 20、宽 1 | 用 `readerMenuForegroundAlpha('66')`（`0x66` ≈ 40%） |
| 三点钮内边距 | `start 12, end 16, top 12, bottom 12` | 同 | 不变 |
| 三点钮图标 | `MoreVert` 16dp | `AppGlyph('more')` 16 | 不变 |

折叠态的 `Row` 外层那串 `.scale(...)` / `.opacity(...)` / `.animation({duration:400, curve:Curve.EaseOut})`（`:4924-4930`）与上游 `quickMenuScale`（tween 400）+ `quickMenuAlpha`（tween **360**）对得上，**只是 alpha 的时长该是 360 不是 400**。ArkUI 一个 `.animation()` 管全部属性，做不到两个时长；保留 400 并在注释里写明这是把上游两档合并成一个值，**不要为此拆成两个动画**（拆了会互相干扰）。

### 6.6 更多二级弹层：只改底色与投影

本地 `readerSelectionMoreMenu()`（`:4945-4993`）的结构与上游 `MoreMenuView`（`:468-545`）已经逐项对齐：

| 项 | 上游 | 本地 | 结论 |
| --- | --- | --- | --- |
| 返回箭头 | `ArrowBack` 20dp，`padding(start 16, end 16, top 12, bottom 8)` | `reader_back` 20×20，同 padding | 已对 |
| 第一条分隔线 | 高 1、宽 `fillMaxWidth(0.8)`、alpha 0.4 | 高 1、宽 `'80%'`、`'#4A4C5666'` | 色值改 `readerMenuForegroundAlpha('66')` |
| 滚动区 | `heightIn(max = 240.dp)` + 竖向滚动 | `constraintSize({maxHeight:240})` + 竖向滚动 | 已对 |
| 条目 | `Row` 横排，`padding(H16 V12)`，图标 20 + `Spacer(12)` | `Row` 横排，同 padding，图标 20 + margin 12 | 已对（**这一层不要改成竖排**，上游这一层就是横排） |
| 第二条分隔线 | 同第一条 | 同 | 色值改 |
| 「编辑菜单项」 | `Settings` 20 + `Spacer(12)` + `labelMedium`（13sp），`padding(L16 R16 T8 B12)` | 同结构，13 号 | 已对 |
| 容器 | `width(IntrinsicSize.Max)` | `constraintSize({maxWidth:'92%'})` | 保留 |

**所以要改的只有两件**：

1. `'#242127'` → `this.readerSelectionCardColor()`；两处 `'#4A4C5666'` → `this.readerMenuForegroundAlpha('66')`。
2. 加 `.shadow(...)`（同 6.3 选的那一档）+ `.padding(12)`。**但这里有个坑**：本地这个弹层是用 `.margin({top:6})` 贴在折叠卡下方的（`:4990`），加 `padding(12)` 会让它和折叠卡之间凭空多出 12vp。改法是把这个弹层放进一个 `Column().padding(12)` 里，`margin({top:6})` 移到外层，并相应把 `margin top` 从 6 调成 −6（让视觉间距回到原样）。**调不出来就保持 `margin({top:6})` 不加 padding、放弃这层的投影**，回报里写清楚选了哪种。

### 6.7 进出场

- 卡片整体的进出场（`:6850-6858`）：`.opacity(canvasSelectionMenuProgress)` + `.scale(0.94 → 1)`，本地 `animateCanvasSelectionMenu(show)`（`:6093`）的 400/320ms。**这一层不用改**，它是「长按选中 → 菜单弹出」的动画，上游 `AnimatedVisibility` 那一段本地等价。
- 更多弹层自己的进出场：上游是 `AnimatedVisibility(enter = fadeIn(360) + scaleIn(0.94, tween(400)), exit = fadeOut(240) + scaleOut(0.96, tween(280)))`。本地完全没有——`selectionMenuMoreVisible` 一变弹层就硬切。**补一个淡入即可**：

```ets
// readerSelectionMoreMenu() 的根容器上补
.opacity(this.selectionMenuMoreVisible ? 1 : 0)
.scale({
  x: this.selectionMenuMoreVisible ? 1 : 0.94,
  y: this.selectionMenuMoreVisible ? 1 : 0.94,
  centerX: '100%', centerY: '0%'    // 上游 0.94 是从锚点方向长出来，这里贴折叠卡右端
})
.animation({ duration: 300, curve: Curve.EaseOut })
```

进 360/退 240 两个时长本地做不到分开（`.animation()` 只认一个），取中间 300。**不要为此引入 `@State` 加 `animateTo` 双路径**，收益不值。

### 6.8 上机验收（深色主路径）

1. 长按正文任意词 → 折叠态出卡。**卡片与正文背景能分出来**（A 档看投影，B 档看描边）。
2. 折叠态条目：图标在上、文字在下、三者居中对齐；文字明显比改前小一号。
3. 划一段长文字让菜单项变多，或到设置里把几个项切成「折叠」→ 点三点钮 → 二级弹层从折叠卡右端淡入并放大到 1。
4. 把「选中文字菜单」的展开性切成展开 → 长按出**多行卡**：条目折行排列、行间距正常、卡片最高不超过 300vp（项多了内部可滚动）。
5. 展开态最后一项是「编辑菜单项」，点它 → 菜单收起 + 打开阅读设置。
6. 把菜单栏样式切到「跟随阅读背景」，纸色设成浅色 → 划词卡片底色跟着变（不是固定深灰）。
7. 构建无新增告警。

### 6.9 回报要写的四件事

1. 投影走的 A 档（shadow）还是 B 档（描边），依据是探针看到什么。
2. `Scroll` 里 `Flex(wrap)` 是否正常换行；不换行时用了什么替代宽度。
3. 更多弹层那层 `padding(12)` 与 `margin({top:6})` 最终怎么处理的（加投影 / 放弃投影）。
4. `readerSelectionCardColor()` 在「跟随阅读背景」下是否确实取到纸色（给一次实测的色值）。

## 批 7：搜索结果浮层

上游两个文件：`app/src/main/java/io/legado/app/ui/book/read/ReadBookSearchBar.kt`（**92 行**，只管左右两枚浮动钮）与 `ui/book/read/ReadBookMenuBarSearch.kt`（**201 行**，底部结果条）。本地全部挤在 `entry/src/main/ets/pages/ReaderPage.ets` 的 `:7270-7356`（约 87 行），由 `searchResultOverlayVisible()` `:3702` 控制显隐。

这一批是八批里最小的一批，改的是三处：浮动钮的形制、pill 的底色来源、三枚按钮内部。

### 7.1 左右两枚浮动钮：从描边圆钮改成带投影的 FAB

上游 `ReadBookSearchBar.kt:41-91`：

```kotlin
Box(Modifier.fillMaxSize()) {
    AnimatedVisibility(visible = searchVisible && hasResults && currentIndex > 0, enter = fadeIn(), exit = fadeOut(),
        modifier = Modifier.align(Alignment.CenterStart).padding(start = 16.dp)) {
        AppFloatingActionButton(
            onClick = { onIntent(ReadBookIntent.NavigateSearchResultByOffset(-1)) },
            containerColor = LegadoTheme.colorScheme.surfaceContainerLow,
            contentColor = LegadoTheme.colorScheme.onSurfaceVariant,
        ) { Icon(Icons.AutoMirrored.Filled.ArrowBack, modifier = Modifier.size(20.dp)) }
    }
    // 右侧对称：visible = … && currentIndex < totalResults - 1，padding(end = 16.dp)
}
```

三个信息：

1. **`AppFloatingActionButton` 没传 size，用 M3 默认 56dp**（`AppFloatingActionButton.kt:60-132` 里两种分支都是 Material3 `FloatingActionButton` 或 Miuix FAB，都没传 `shape`/`size`）。本地是 44×44。
2. 底色 `surfaceContainerLow`、图标色 `onSurfaceVariant`，**不是菜单栏底色**。本地现在用 `readerBottomBarFillColor()`（批 1 之后会变成菜单背景色），语义不对。
3. 有 FAB 阴影（M3 默认 elevation 6dp），本地只有描边。

改法：

```ets
// 左侧
if (this.searchNavIndex > 0) {
  Stack({ alignContent: Alignment.Center }) {
    Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.readerMenuForeground())
  }
  .width(56).height(56).borderRadius(28)
  .backgroundColor(this.readerMenuContainerBaseColor())   // 上游 surfaceContainerLow == 菜单容器色
  .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 2 })
  .onClick(() => this.onOpenSearchNavItem(this.searchNavIndex - 1))
}
```

右侧同样，`reader_arrow_forward` + `searchNavIndex < this.searchNavItems.length - 1` + `:onOpenSearchNavItem(this.searchNavIndex + 1)`。

**去掉 `.border(this.readerMenuBorderSettings())`**：上游 FAB 没有描边（`border` 默认 null）。`readerMenuBorderSettings()` 是「菜单栏边框」开关的产物，只该用在菜单栏和卡片上。

如果 `.shadow(...)` 在深色纸色上几乎看不出（批 6 探针已给出结论就直接沿用），补一道极淡的描边 `.border({ width: 1, color: this.readerMenuForegroundAlpha('14') })` 代替，**不要两样都上**。

**56 比 44 大一圈**，`padding({left:16,right:16})` 保留（上游就是 16dp）。若上机发现按钮压到正文可读区过多，就去读设置里的「阅读界面 → 页边距」实测宽度，别硬缩——上游就是 56。

### 7.2 结果条：底色、宽度与三枚按钮内部

上游 `ReadBookMenuBarSearch.kt` 的结构：

```
Column(fillMaxWidth, padding(top = 12, bottom = bottomPadding), animateContentSize)
  └ Column(fillMaxWidth, padding(horizontal = 16), spacedBy(8))
      └ SearchInfoPill(fillMaxWidth)               // 结果 N / M + 百分比 + 分隔线 + 章名
  └ Spacer(8)
  └ Row(fillMaxWidth, padding(horizontal = 16), spacedBy(8), CenterVertically)
      ├ SearchMenuActionButton(weight = 2f,    Search 图标 + '所有结果')
      ├ SearchMenuActionButton(weight = 1f,    Menu 图标   + '主菜单')
      └ SearchMenuActionButton(weight = 0.55f, Close 图标  + null)
```

`SearchPillSurface`（`:143-165`）：`height(40.dp)` + `clip(RoundedCornerShape(16.dp))` + **`background(surfaceContainerLow)`** + `padding(horizontal = 12.dp)`。**pill 与三枚按钮共用这一个容器原语**——本地也是共用同一个底色，这点本来就对。

`SearchMenuActionButton`（`:176-201`）：`Icon(tint = **primary**, size = 16.dp)` + （有文字时）`Spacer(8.dp)` + `Text(labelMediumEmphasized = **13sp**, color = onSurfaceVariant)`。

对照本地（`:7305-7350`）：

| 项 | 上游 | 本地现状 | 改成 |
| --- | --- | --- | --- |
| 结果条容器底色 | `surfaceContainerLow`（= 菜单容器色） | `readerBottomBarFillColor()` | `this.readerMenuContainerBaseColor()` |
| 结果条外层宽度 | 父 `Column` 给 `padding(horizontal 16)`，即满宽减 32 | `width('88%')` + `alignSelf(Center)` | `width('100%')` + `.padding({left:16, right:16})` |
| 结果条底部间距 | 父 `Column` 的 `padding(bottom = bottomPadding)`，主菜单外时为 0，另加 `bottom 24` 由调用处给 | `margin({bottom:24})` | 保留 24（这是本地阅读页底部安全区，上游在别处补） |
| 结果条顶部间距 | `padding(top = 12)` | 无 | 补 12 |
| N / M 文字 | `labelSmallEmphasized` = **11sp** | 13 | 11 |
| 百分比徽标 | `TextCard`：`labelSmallEmphasized` 11sp、`cornerRadius 8`、`horizontalPadding 8`、`verticalPadding 4`、底色 `surfaceContainer` | 11sp、圆角 8、padding `H6 V2`、底色 `readerMenuForegroundAlpha('1A')` | 底色改 `this.readerMenuBaseColor()`（`surfaceContainer` 语义），padding 改 `H8 V4` |
| 分隔线 | `outlineVariant` 实色、高 8、宽 1 | `readerMenuForegroundAlpha('33')`、高 8、宽 1 | 改用 `'66'`（`0x66` ≈ 40%，`outline` 在深色下就是这个量级） |
| 章名文字 | `labelSmallEmphasized` 11sp | 12 | 11 |
| 三枚按钮文字色 | `onSurfaceVariant` | `readerMenuForeground()` | 不变（`onSurfaceVariant` 在菜单里就是前景色） |
| 三枚按钮图标色 | **`primary`** | `readerMenuForeground()` | **`this.readerMenuAccentTint()`** |
| 三枚按钮文字字号 | `labelMediumEmphasized` 13sp | 12 | 13 |
| 第二枚按钮文字 | 上游是 `main_menu`「主菜单」 | 本地是纯图标、无文字 | 补 `Text('主菜单')` + `Spacer 8` |
| 按钮内边距 | 各 `padding(horizontal 12)` | 无（`justifyContent(Center)` 居中） | 补 `padding({left:12,right:12})` |
| 按钮底色 | `surfaceContainerLow`（与 pill 同一个原语） | `readerBottomBarFillColor()` | `this.readerMenuContainerBaseColor()` |

`TextCard.kt` 的默认值（读自 `ui/widget/components/card/TextCard.kt:31-55`）：`cornerRadius = 8.dp`、`horizontalPadding = 8.dp`、`verticalPadding = 4.dp`、`textStyle = labelSmallEmphasized`、`backgroundColor = LegadoTheme.colorScheme.surfaceContainer`。本地按这个改。

**注意「所有结果」那枚按钮的文字不要改成本地其它说法**——本地已经是「所有结果」，与上游 `all_results` 一致。

### 7.3 进出场

上游左右钮是 `AnimatedVisibility(fadeIn() / fadeOut())`（默认 300ms 淡入淡出），结果条没有任何独立进出场（它随菜单一起出）。本地左右钮是 `if (…) { … }` 硬切，结果条也是。

**给左右钮加淡入即可，别给结果条加**：

```ets
if (this.searchNavIndex > 0) {
  Stack({ alignContent: Alignment.Center }) { … }
  …
  .opacity(1)
  .animation({ duration: 300, curve: Curve.EaseOut })
}
```

`if` 分支里的组件首次挂载时 `.animation()` 不会播（ArkUI 只对属性变化生效），所以这一条**做不出真正的淡入**。真要做需要把两枚钮常挂、用 `.opacity(this.searchNavIndex > 0 ? 1 : 0)` 加 `.enabled(...)` 控制可点。**这一条可选**：做与不做都行，做了写清用的是哪种写法，不做就在回报里写明「左右钮仍是硬切」。

### 7.4 上机验收（深色主路径）

1. 打开一本有目录的书 → 搜索一个出现多次的词 → 跳到结果。**左右两枚圆形按钮明显比改前大一圈**（56 vs 44），有立体感，看不见硬描边。
2. 结果条不再只有屏幕 88% 宽贴中间，而是左右各留 16vp 的边距；pill 与三枚按钮**上下左右对齐**。
3. 第二枚按钮现在有「主菜单」文字与图标并排。
4. 三枚按钮的图标是强调色，文字是前景色 —— 两者不同色。
5. 到第一条结果（最左边那个「上一结果」钮消失）、到最后一条（右钮消失）。
6. 打开主菜单（点第二枚「主菜单」）→ 结果条让位；关掉菜单 → 结果条回来。
7. 构建无新增告警。

### 7.5 回报要写的三件事

1. 56 尺寸是否压到了正文（给一张截图或一句量化判断）。
2. 左右钮的淡入做了还是没做（用了哪种写法）。
3. `shadow` 在深色纸色上是否可见，选了 shadow 还是 shadow+淡描边。

## 批 8：存废与故障项

这一批是收尾批，四项互不相干，做完各自单独提交也行。三项是修 bug，一项是**判断本地独有形态要不要留**。

### 8.1 页眉可见性（这是一条真 bug，先做）

本地 `entry/src/main/ets/pages/ReaderPage.ets:6536-6539` 原文：

```ets
private isReaderHeaderVisible(): boolean {
  // HOS 目前保留系统状态栏；Android 模式0在状态栏显示时隐藏页眉。
  return this.infoSettings.headerMode === 1;
}
```

上游 `app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderPageDecorationFactory.kt:333`：

```kotlin
// headerMode: 1 -> true; 2 -> false; else -> ReadBookConfig.hideStatusBar
```

也就是**三档**：显示（1）/ 隐藏（2）/ 跟随状态栏（0，状态栏显示时隐藏页眉）。本地只实现了前两档，`headerMode == 0` 时恒返回 `false`。

那条注释「HOS 目前保留系统状态栏」也不成立：`syncReaderSystemBars()`（`:1134`）里 `const showStatusBar = forceVisible || this.controlsVisible || !this.hideStatusBar;` 已经会在 `hideStatusBar` 为真时 `setSpecificSystemBarEnabled('status', false, false)`。

改成：

```ets
private isReaderHeaderVisible(): boolean {
  // 上游 LegacyReaderPageDecorationFactory.kt:333 三档：1 显示 / 2 隐藏 / 0（含其它值）跟随状态栏。
  // 「跟随状态栏」= 状态栏显示时隐藏页眉，所以取 hideStatusBar 的反面；
  // 这一档下页眉与状态栏互斥，两者不同时出现。
  const mode = this.infoSettings.headerMode;
  if (mode === 1) { return true; }
  if (mode === 2) { return false; }
  return this.hideStatusBar;
}
```

**必须一起处理的一件事**：`hideStatusBar` 是 `@Prop @Watch('onSystemBarSettingsChanged')`（`:394`），而该 watch 只调 `syncReaderSystemBars()`（`:1050-1052`），**不触发重排版**。改完 8.1 之后，切「隐藏状态栏」会让 `isReaderHeaderVisible()` 的结果变化，但正文不会重排，页眉区会留一条空白或者压住正文。

补一句：

```ets
onSystemBarSettingsChanged(): void {
  this.syncReaderSystemBars();
  // 页眉在 headerMode == 0 时跟随状态栏显隐（见 isReaderHeaderVisible），
  // 所以这一个开关也改变了正文可用高度，必须触发重排版。
  if (this.infoSettings.headerMode !== 1 && this.infoSettings.headerMode !== 2) {
    this.onPaginationInputsChanged();
  }
}
```

`onPaginationInputsChanged()` 是 `infoSettings` 的 watch（`:399`），直接复用。**不要新写一个重排入口**。

**这一项要额外做一次设备实证**：

1. 到「阅读界面 → 信息 → 页眉 → 显示模式」选「状态栏显示时隐藏」（`headerMode = 0`）。
2. 到「更多 → 隐藏状态栏」打开 → **页眉出现**，正文下移。
3. 关掉「隐藏状态栏」→ **页眉消失**，正文上移，且没有残留空白。
4. 切到「显示」（`headerMode = 1`）→ 页眉恒在，与状态栏无关。
5. 切到「隐藏」（`headerMode = 2`）→ 页眉恒无。

设备偏好文件在 `/data/app/el2/100/base/io.legado.harmony/haps/entry/preferences/`，`headerMode` 是浮点串（`0.000000` / `1.000000` / `2.000000`）。验完恢复原值。

### 8.2 快捷动作行：这是本地独有形态，要判存废不是修

**先把事实说清**：上游 `ui/book/read/` 下**没有**「顶栏下方五个圆钮」这个形态。在 `app/src/main/java/io/legado/app` 全目录 grep `quickAction` 只有 4 处命中，全在 `ui/main/homepage/HomepageModuleManageSheet.kt`（首页模块管理的「快捷操作」分组），与阅读页无关。

本地这一行的挂载点 `:7099-7110`（`if (this.showQuickActions) { Row() { 五枚 ReaderControl } … }`），开关字段 `showQuickActions` 存在 `entry/src/main/ets/data/ReaderSettingsRepository.ets:214`（默认 `false`，`:863`）。

所以本项**不是「对齐上游」，是「判断这块本地扩展要不要留」**。三条路，按顺序判断：

**路线 A（先做这个）**：把它从「本地独有形态」变成「上游有对应位置的形态」。上游顶栏右侧的动作区（`ReadBookMenuBarTitle.kt`）本来就是放这三枚（搜索 / 目录 / 朗读）的地方，而本地的顶栏动作区已经把它们放进去了（`readerTopActionGroup()`）。所以这一行的功能是**重复入口**。

做法：`showQuickActions` 的默认值已经是 `false`，**先确认默认关掉之后界面上一切功能都还有别的入口**（搜索在顶栏、目录在底栏、朗读在更多操作、设置在三枚点里、自动翻页在底栏）。确认完写进回报。

**路线 B**：如果发现某枚按钮（最可能是「自动翻页」）在关掉这一行后**没有别的入口**，那就只保留那一枚，把 `ReaderControl` 的挂载从五行减到一行，并把它挪进顶栏动作区，**不再单独占一行**。

**路线 C**：如果用户明确要求保留这一行，那就只做表面收口——`ReaderControl` 的底色已由批 1 的 `itemFill` / `itemFillSelected` 接管，本批不动；只把它的尺寸对齐顶栏按钮（`readerTopBarButtonOuterSize()`，见批 2），让这一行看起来与顶栏同一套。

**这一项不要自己拍板**。做完事实核对（哪几枚有替代入口）后，**在回报里列出三条路线的实测依据，等指令**。别把这一行删掉——它是用户可能在用的功能。

### 8.3 亮度条的数值显示（真差）

本地 `ReaderBrightnessBar(vertical)` `:4735-4756` 有两处与上游不一致。上游 `ReadBookMenuBarBottom.kt:316-466` 的 `BrightnessBar`：

```kotlin
if (vertical) {
    Column(modifier.width(if (buttonGlassEnabled) 64.dp else 56.dp).padding(vertical = 12.dp, horizontal = 4.dp),
           horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        ReadMenuGlassIconButton(… auto …)
        AppVerticalSlider(… height = 168.dp …)
        ReadMenuGlassIconButton(… position …)
        // 没有数值文字
    }
} else {
    val buttonSize = if (buttonGlassEnabled) 48.dp else 40.dp
    Row(modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp), …) {
        ReadMenuGlassIconButton(… auto …)
        ReadMenuSlider(… modifier.weight(1f).padding(horizontal = 8.dp) …)
        Spacer(Modifier.width(buttonSize))          // 纯占位，不显示数值
    }
}
```

| 项 | 上游 | 本地现状 | 改成 |
| --- | --- | --- | --- |
| 竖排宽度 | `buttonGlassEnabled ? 64 : 56` | 写死 56 | `.width(this.readerBottomBarButtonGlassEnabled() ? 64 : 56)` |
| 竖排底部数值 | **没有** | `Text('${Math.round(readBrightness)}')` 11 号 `'#B7B8C1'` | **删掉** |
| 横排右端 | `Spacer(width = buttonSize)`（`buttonGlassEnabled ? 48 : 40`）纯占位 | `Text(数值)` `.width(32)` | 换成 `Row().width(this.readerBottomBarButtonGlassEnabled() ? 48 : 40)` |
| 横排 slider 两侧 | `padding(horizontal = 8)` | 无（靠 `Row({space:8})`） | 保留现有 `space: 8` 即可，等价 |
| 自动亮度时能否拖动 | `updateSliderValue` 里 `if (brightnessAuto) return`（**滑不动**），且 `enabled = !brightnessAuto` | `onChange` 无条件回写 | `Slider` 加 `.enabled(!this.brightnessAuto)` |
| 拖动中先预览、松手才提交 | `updateSliderValue` 调 `onBrightnessPreview`，`commitSliderValue` 才调 `onBrightnessChange` | 只调 `onReadBrightnessChange` | 本批不改（要新开预览回调，牵动 Index 侧，**写进回报作为遗留**） |

**删数值是硬要求**：上游这两个位置本来就没有数值文字，本地那个 `11 号 '#B7B8C1'` 是纯本地发明。删掉之后竖排底部会空出 11vp 高度，属正常。

`readerBottomBarButtonGlassEnabled()` 已存在（`:1293-1295`，返回 `this.readMenuBottomBarLiquidGlassButtons`），直接用。

### 8.4 顺手项：`ReaderControlGlyph` 的 `active` 被忽略

`ReaderControlGlyph`（`:7824` 起）有 **15 个分支不看 `active`**，只按 `kind` 取图标与颜色。`ReaderControl` 已经把选中态的**底色**传进来了（批 1 的 `itemFillSelected`），所以视觉上能看出选中，只是图标本身不变色。

上游的等价物是 `ReadMenuGlassIconButton(selected = …)`，图标会换成 `primary`。**这一条可选**：

- 做：`ReaderControlGlyph` 的每个分支里 `tint` 从 `menuForeground` 改成 `active ? menuAccent : menuForeground`。15 个分支逐个改，纯机械。
- 不做：写进回报说明「底色能表达选中，图标不变色」，并在 `ReaderControlGlyph` 顶部加一行注释说明这是有意为之。

**8.2 走路线 C 时才需要做这一条**（A/B 路线下这一行要么关掉要么挪走）。

### 8.5 上机验收（深色主路径）

1. 8.1 的五步全部走一遍，重点看「关掉隐藏状态栏后有没有残留空白」。
2. 亮度条：设置里把「亮度条显示」切成横排 → **右端不再显示数字**、按钮与 slider 间距均匀；切成竖排 → **底部没有数字**、滑块高 168 不变。
3. 打开「亮度跟随系统」→ **滑块拖不动**（灰掉或拖了没反应）；关掉 → 能拖动并改变亮度。
4. 打开「底栏按钮液态玻璃」→ 竖排亮度条整体变宽一档（56 → 64）。
5. 8.2 的路线依据核对完成（每枚按钮的替代入口在界面上都存在）。

### 8.6 回报要写的四件事

1. 8.1 前后各一张设备截图（`headerMode = 0` + 隐藏状态栏开/关），以及 `onSystemBarSettingsChanged` 补的重排是否生效。
2. 8.2 三条路线各自的实测依据（哪几枚按钮在关掉这一行后仍有替代入口，在哪）。
3. 亮度条删数值后竖排/横排的实际观感（有没有突然变空）。
4. 「拖动预览 / 松手提交」这一条没做的原因，以及要接它需要改哪几处（便于之后单独排期）。

---

## 收尾：八批做完之后

1. **跑三项体检**：`PYTHONIOENCODING=utf-8 python scripts/doc-links.py docs`、`python scripts/parity-pipes.py`、`python scripts/parity-rows.py --file TXT-READER.md`。
2. **上机总验收**：把 `docs/VALIDATION.md` 里阅读界面那一节需要的截图补齐（深色主路径）。
3. **不要改文档里的盘面数字**。这一批只动界面，七张对照表里没有一行状态会因此从 `未接` 变 `已接` —— 上游那些行本来就是「界面在、消费面缺」或「功能未实现」，本次没有新增功能。**如果实现过程中发现某一行确实可以改判，单独提出来，附代码位置，先问再改。**
4. **回报格式**：八批各一段，每段三句 —— 改了哪个文件哪几处、上机看到什么、哪几处没验到。不要写「已对齐上游」这种结论。
