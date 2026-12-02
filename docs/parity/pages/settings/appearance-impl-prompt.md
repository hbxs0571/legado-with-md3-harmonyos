# 外观页与外观体系实现任务书

> 给你：这是要执行的活，不是讨论稿。你按批做，每批一次提交，每批写一段报告。
> 本文所有行号都是**写这份任务书时**的值。开工第一步先复算（第六节），行号对不上以你现取的为准。

---

## 一、这份任务书是什么

两件事，八批。

### 1.1 外观页

| | 位置 | 行数 |
| --- | --- | --- |
| 上游 | `app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt` | 1362 |
| 本地 | `entry/src/main/ets/pages/ThemeSettingsPage.ets` | 957 |

这一页在 parity 表里 A 块 47 行已有 41 行判 `已接`。**`已接` 的意思是「功能接通了」，不是「长得像上游」。**
本任务书批 1–3 攻的正是那 41 行：同样是「点开有反应」，上游那一行是 64dp 卡片、16dp 圆角、1dp 强调色描边、
选中态两道边框，本地可能是一个 `UiAction` 加一行字。这种差距 parity 表不会记，但用户一眼就看得见。

判据只有一句：**上游这一行在哪个文件的哪一行、长成什么样；本地对应的一行现在长成什么样；两者差在哪。**

### 1.2 外观体系

`docs/KNOWN-ISSUES.md` 把主题体系拆成 KI-THEME1–6 六条。已经有人做过的部分（不要重做）：

- **KI-THEME3 菜单取色** —— 实现任务书已交付并执行（含 M3 种子色派生 30 个文件的移植）
- **排版（Typography）** —— 24 槽位已落，字面量归零
- **图标（Iconography）** —— 实现任务书已交付，批 1–4 在执行
- **动效（Motion）** —— 实现任务书已交付，六批已执行

本任务书接的是**剩下没做的**，批 4–8：

| 批 | 线 | 文档条目 | 一句话 |
| --- | --- | --- | --- |
| 4 | 色位 | KI-THEME2 | 上游定义 53 个色位、`ui/` 里真引用 34 个；本地广播 23 个 |
| 5 | 形状与面板 | KI-THEME4 | 形状设置只有设置类页面跟随；面板公共容器只盖住阅读域 |
| 6 | 模糊与玻璃 | KI-THEME5 四 | 主界面通了，阅读域与朗读域 18 处硬编码 |
| 7 | 阴影与形变 | KI-THEME5 五 + KI-THEME6 | 本地比上游更拟物；`@AnimatableExtend` 探针可用但从未用过 |
| 8 | 无障碍 | KI-THEME5 六 | 差两个数量级 |

### 1.3 八批的顺序与依赖

```text
批 1  外观页页头 / 主题预览卡 / 分组卡片骨架
批 2  外观页七个分组逐行形态（A 块 47 行）
批 3  外观页的八个 sheet / 对话框（其中导航图标、标签颜色两个归属待定）
批 4  色位缺口（KI-THEME2）
批 5  形状与面板（KI-THEME4）
批 6  模糊与玻璃（KI-THEME5 四）
批 7  阴影与组件级形变（KI-THEME5 五 + KI-THEME6）
批 8  无障碍（KI-THEME5 六）
```

批 1→2→3 必须按序（同一页从骨架到真行到弹层）。批 4–8 之间无依赖，可换序，但**批 5 必须在批 1–2 之后**
（它要复用的分组卡片正是批 1 建的那一个）。

### 1.4 本文不写什么

本文**没有**「不做什么」这一节。上游有、本地没有的，一律进第十八节的待办账本，标 `未做，挂号`，
做不完体现在你的报告里，不体现在任务书里删项。

本文**没有**「只许改这些文件」这种权限闸。见 5.3 的申报制。

---

## 二、起点

开工前跑这三行，把输出贴进报告第一块：

```bash
cd <workspace>/legado-with-md3-harmonyos && git log -1 --format='%h %ad %s' --date=short && git status --short | wc -l
cd <workspace>/legado-with-MD3 && git log -1 --format='%h %ad %s' --date=short
cd <workspace>/legado-with-md3-harmonyos && python scripts/parity-rows.py | tail -3
```

写这份任务书时（2026-11-22 05:19）：本地 HEAD `3e63a8e`、脏文件 37 个、盘面 `1226 = 已接 1104 / 未接 99 / 不适用 23`；
2026-11-22 20:52 复核：本地 HEAD `5fe9b27`、脏文件 0、盘面 `1226 = 已接 1113 / 未接 90 / 不适用 23`（此后仍会前进，以你实测为准）；
上游 `bba5c64`（2026-10-26）。**你的实测值才是值**，对不上按本文的规矩写成「本文写 X，实测 Y」。

上游仓 `N:/HarmonyProjects/legado-with-MD3` 是**只读**：不许 commit、不许 push、不许 checkout。
本地仓长期有并发会话没提交的改动（复核那一刻恰好是 0 个脏文件，但随时会变），`git add` 只 add 你点名的路径（见 5.4）。

### 2.1 口径底本

外观页每一行的上游行号与本地落点，**先把这张表当底本，再自己复核**：

```bash
sed -n '56,113p' docs/parity/ZIP-THEME.md
```

那是 `## A 主题设置页` 的 47 行。表里「上游能力 / 上游位置 / 本地位置 / 状态 / 差异说明」五列已经有人填过，
**但「状态=已接」只代表功能接通**。你要补的是第六列那种东西：形态对不对。

外观体系五条线的现状数字在：

```bash
sed -n '1092,1230p' docs/KNOWN-ISSUES.md   # KI-THEME2 色位
sed -n '1332,1500p' docs/KNOWN-ISSUES.md   # KI-THEME4 形状与面板
sed -n '1540,1700p' docs/KNOWN-ISSUES.md   # KI-THEME5 六块
sed -n '1655,1780p' docs/KNOWN-ISSUES.md   # KI-THEME6 组件级形变
```

---

## 三、你的产出

代码之外，只写一个文件：`tmp/appearance-impl-report.md`。四块，顺序固定。

**第一块 · 每批改动前后各一行**

```text
批 1  <改了哪些文件:行号>  <一句话：从什么形态改成什么形态>
批 2  ...
```

**第二块 · 第 0 步的九条复算**（第六节列了九条），每条写本文值、你的实测值、命令原文。

**第三块 · 没做的与为什么**

第十八节的待办账本原样带过来，每行补一列「本轮状态」。做了写 `已做（批次N）`，没做保持 `未做，挂号`。
**不许把账本里任何一行删掉。**

**第四块 · 构建结果原文 + 日志路径**

构建命令见 5.5。日志写 `tmp/appearance-build-batchN.log`，报告里贴最后两行（`CompileArkTS ... after` 与 `BUILD SUCCESSFUL`）。

---

## 四、开工前必须接受的七条事实

这七条都是实测，不是估计。你可以复算，但复算出来不一致时，按本文的规矩记录差异，不要直接改本文的结论去凑你的数字。

### 4.1 外观页的差距不在条目数，在形态

A 块 47 行的盘面是 42 已接 / 5 未接 / 0 不适用（写这份任务书时记的是 41 / 5 / 1，2026-11-22 20:52 逐行复核实测为 42 / 5 / 0，未接的仍是 A3 / A7 / A8 / A19 / A23）。本地页面上你能看到的分组是七组 + 一个「恢复默认主题配置」独立卡片，
与上游的 `SplicedColumnGroup` 七组一一对得上（分组口径：theme 3 / 无标题 11 / main_activity 6 / book_info_page 4 / eye_protection 5 / blur_effects 2 / container 8）。

**差距在每一行的长相**。举三个已经能看出来的例子（你要逐个复核，这三个只是示范）：

1. **分组卡片**。上游 `SplicedColumnGroup.kt` 的圆角是 `disableSplicedColumnGroupCornerRadius → 0dp` /
   `overrideBaseCardCornerRadius → baseCardCornerRadius.dp` / **else 16dp**；边框是 `overrideBaseCardBorder ? BorderStroke(...) : null`，
   **默认不画边框**。本地 `pages/ThemeSettingsPage.ets` 的七段卡片都写 `.borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })` ——
   圆角走的是「普通卡片」那个键，边框**永远画**。这是形态差异，不是数据差异。
2. **组内分隔线**。上游由 `SplicedColumnGroupState.currentIndex` 自增 + `enableItemDivider` 统一决定（`SplicedColumnGroup.kt` 里那个 `IntArray(1)` 持有者），
   本地是每两行之间手插一个 `ThemeItemDivider()`。行数一改，本地就要手工补/删分隔线，容易错位。
3. **组标题**。上游 `AdaptiveTitle(text = title, padding(start = 16.dp, bottom = 8.dp))`；本地是 `ThemeSectionTitle({ title: 'xxx' })` 再自己`.margin({ top: 20 })`。
   两个组之间的垂直间距、标题的左缩进与下间距，都要逐组对一遍。

### 4.2 五条未接里，有一条不是「平台做不到」

A 块未接的 5 条：

| 行 | 能力 | 上游 | 为什么未接 | 这一轮要不要碰 |
| --- | --- | --- | --- | --- |
| A3 | Miuix 引擎下的动态取色 | `ThemeConfigScreen.kt:199` | 本地无引擎概念，上游只在 Miuix 引擎下出现 | 不碰（等 A7 一起看） |
| A7 | 主题引擎切换（Miuix / Material） | `:273` | ArkUI 只有一套控件体系 | 不碰 |
| A8 | 切换图标（启动器图标） | `:284` | Android 靠 `activity-alias`；**鸿蒙有受限等价接口** | **要碰**，见下 |
| A19 | 多窗布局 | `:389` | 上游是应用内列表-详情双栏，不是 OS 多窗口；本地无响应式断点基础 | 只做呈现，不做双栏壳 |
| A23 | 作者搜索回退 | `:425` | 消费端依赖 `relatedBooks`（在线书源），本地无 | 只做开关呈现 |

**A8 的受限等价接口**（不要因为「鸿蒙没有 activity-alias」就跳过）：

```bash
grep -n 'DynamicIcon\|selectDynamicIcon' '<DEVECO>/sdk/default/hms/ets/api/@hms.core.appgalleryservice.appInfoManager.d.ts'
```

写这份任务书时实测：`queryDynamicIcons()` / `selectDynamicIcon(iconId)` / `disableDynamicIcon()` 都在，@since 5.0.3(15)；
入口 `@kit.AppGalleryKit`。**限制**：图标须先在 AppGallery Connect「分发 > 服务 > 图标管理」上传并审核，
应用只能从已审过的集合里挑，且服务需邮件申请开通（beta）。

所以 A8 这一行的做法是：**把入口做成真的**（走这个接口 + 明确的「需在 AGC 上传图标」提示），
而不是继续 `onUnavailableAction('启动图标设置尚未迁移')`。做不到「任意选图」是平台限制，做不到「点了有反应」是实现缺陷。

### 4.3 色位：上游 53 个定义、34 个真引用、本地广播 23 个

```bash
cd <workspace>/legado-with-MD3
sed -n '26,80p' app/src/main/java/io/legado/app/ui/theme/LegadoTheme.kt | grep -c 'val '
cd <workspace>/legado-with-md3-harmonyos
grep -ho "setOrCreate('themeColor[A-Za-z]*'" -r entry/src/main/ets | sort -u | wc -l
```

写这份任务书时实测：上游 `data class LegadoColorScheme`（`ui/theme/LegadoTheme.kt:26`–`:83`）有 **53 个 `val`**——`:27`–`:74` 的 48 个 M3 标准位，加 `:76`/`:77`/`:78` 的 `cardContainer`/`onCardContainer`/`onSheetContent`、`:79` 的 `cardPrimaryContainer`、`:82` 的 `surfaceInput` 五个 Legado 扩展；
本地 `AppStorage.setOrCreate('themeColor*')` **23 个唯一键**。KI-THEME2 记的是「34 个在用 / 本地落 9 个」，r354 补了 11 个到 20，
现在是 23。**缺口的准确名单要你在批 4 里自己算出来**，不要抄任何一个旧数字。

本地的 23 个键（写这份任务书时实测，供你对表）：

```text
Accent Error ErrorContainer OnError OnErrorContainer OnPrimary OnPrimaryContainer OnSecondaryContainer
OnTertiaryContainer OutlineVariant PrimaryContainer Scrim SecondaryContainer SurfaceBright SurfaceElevated
SurfaceHighest SurfacePrimary SurfaceSecondary SurfaceTertiary TertiaryContainer TextPrimary TextSecondary TextTertiary
```

注意本地这套命名与上游不是一一对应：`SurfacePrimary` = `surface`、`SurfaceSecondary` = `surfaceContainerLow`、
`SurfaceTertiary` = `surfaceContainer`、`SurfaceElevated` = `surfaceContainerHigh`、`SurfaceHighest` = `surfaceContainerHighest`
（绑定在 `entry/src/main/ets/data/ThemePalette.ets` 的 `publishPaletteColors()`）。**这个映射表本身就是批 4 要交的第一件东西**。

### 4.4 模糊：21 处，18 处是硬编码

```bash
grep -rn 'backdropBlur(' entry/src/main/ets --include=*.ets
```

写这份任务书时实测 **21 处**。KI-THEME5 记的 24 处偏多，`docs/KNOWN-ISSUES.md:1637` 的分文件数字也要复算。
上游对应物是 `ui/theme/HazeStyle.kt` 的 `hazeSource` / `hazeEffect` / `HazeState`（20 个文件用），
与 ArkUI 的 `backdropBlur` 是**采样范围不同**的两种东西（上游跨组件采样，本地只采自身背景）。
对齐的目标不是「改成 haze」，是**让每一处的半径与透明度都来自偏好键**，与上游四档预设（`ultraThinPlus` / `ultraThin` / `regular` / `custom`）语义对上。

### 4.5 阴影：本地 18 处，上游 3 处 —— 方向相反

```bash
grep -rn '\.shadow(' entry/src/main/ets --include=*.ets | wc -l
cd <workspace>/legado-with-MD3 && grep -rn 'Modifier.shadow\|\.shadow(' app/src/main/java --include=*.kt | wc -l
```

写这份任务书时实测：本地 **17 处**（含注释误命中，真实调用数要你自己数），上游 `.shadow(` **3 处**
（`BookItem.kt:274`、`CoilBookCover.kt:388`、`ReadAloudBarCapsule.kt:186`）。

2026-11-22 20:52 复核实测：本地 **18 处** = 真实 ArkUI 调用 **13 处** + M3 移植的 `colors.shadow()` **3 处**（`dynamic_scheme.ets:367`、`material_dynamic_colors.ets:107` / `:340`）+ 注释 **1 处**（`BookGroupCard.ets:34`）。多出来的那 1 处来自书源批次，不是外观成果。
KI-THEME5 记本地 11 处、删除 3 处，这个数现在变了 —— 说明有人又在加。

**这块的方向要看清**：上游同时用投影与色位分层（`tonalElevation` / `shadowElevation` **12 处**），
不是「只靠色位分层不靠投影」。所以批 7 不是「把 18 处全删」，是**逐处找上游锚点**：
有锚点的对齐数值与色位，没锚点的按上游「能用色位就不用投影」的倾向处理，并在报告里留证据。

### 4.6 无障碍：84 vs 847+279

```bash
grep -ro 'accessibilityText(' entry/src/main/ets --include=*.ets | wc -l
grep -ro 'accessibilityGroup(' entry/src/main/ets --include=*.ets | wc -l
cd <workspace>/legado-with-MD3 && grep -ro 'contentDescription' app/src/main/java/io/legado/app/ui | wc -l
cd <workspace>/legado-with-MD3 && grep -ro 'semantics' app/src/main/java/io/legado/app/ui | wc -l
```

写这份任务书时实测：本地 `accessibilityText(` **60** / `accessibilityGroup(` **0** / `accessibilityLevel(` 1；
2026-11-22 20:52 复核实测：**84 / 1 / 2**。
上游 `contentDescription` **847** / `semantics` **279**。

**84 这个数的构成必须看清**：比图标任务书起草时的 18 涨了 66，但增量分两批 —— 图标批 2（`7ea91b8` 11-21 22:00）补的 42 处，以及 11-22 05:19 之后**书源批次**补的 24 处（`556ff1e` / `1b0263e` / `f96b594` / `e5385eb` / `9de523f` / `3fb98a8` / `288b617`）。
**外观域本身只有 6 处**（`ThemeSettingsPage` 2 + `ThemeSelectors` 2 + `TopBar` 2），其余 78 处全在书源 / 阅读器 / 书架。
所以批 8 不要再从 18 或 60 起算，从你跑出来的数起算，先算出「还差哪些」—— 但**别把那 78 处算进本批的工作量**，它们不属于外观体系。

### 4.7 组件级形变：能力可用，但本仓从未用过

KI-THEME6 的上机结论是：`@AnimatableExtend` 能在 ArkUI 上驱动 `Polygon.points` 逐帧插值，四条硬约束都撞出来了
（见 `docs/KNOWN-ISSUES.md` 的「组件级形变」节）。**但代码里零使用**。

```bash
grep -rn '@AnimatableExtend' entry/src/main/ets --include=*.ets
```

上游十二类「会变的控件」本地只有两类有等价物。批 7 要交的第一件东西是**那张十二类的对照表**（上游类 / 上游绘制模型 / 本地类 / 能否承载），
第二件才是挑其中能在本轮做完的做掉。**不要为了凑数去改不需要变的控件。**

---

## 五、通用规矩（八批都守）

### 5.1 什么叫「还原上游」

三条，按优先级：

1. **上游有对应位置的，按下游语义逐处还原**。不是「按数值就近映射」。上游 `SplicedColumnGroup` 的圆角默认 16dp 且
   受两个开关控制，本地就不许写一个固定的 `16` 了事 —— 三个取值来源都要接。
2. **上游没有的，本地也不要有**。自造一个上游不存在的字号槽位、色位、圆角档位，是缺陷不是「适配」。
3. **平台确实没有的能力，写清缺在哪一行**，并停下来问；不许用近似物顶上然后记成「已对齐」。

反面例子（本仓真实发生过，别重复）：把「纵向缺回弹 22 处」用「从开口行起 60 行窗口内找 `edgeEffect`」这种近似法数出来，
实际用括号配对重扫只有 20 处 —— 其中 `AppCoverSettingsPage.ets:334` 的 `edgeEffect` 在 `:432`，相距 98 行，被算成了「缺」。

### 5.2 行号一律现取

本文写的每一个 `文件:行号` 都是**写这份任务书时**的值，开工时可能已经不对（本地仓有 30+ 个并发会话在改）。
规矩是：

- 引用上行号前，先跑 `grep -n '<锚点串>' <文件>` 现取
- 报告里写行号时，同时写你取它的命令
- **不许**从本文或 `docs/parity/` 任何表里抄行号当证据

`docs/parity/UNMIGRATED-TRIAGE.md:541` 自己承认过 J14 + L55 共 69 条的代码引用「未逐条复核」；
`docs/KNOWN-ISSUES.md` 里也有行号漂移的历史（`readerMenuBaseColor()` 一处差 43 行）。抄行号等于把未复核的推断当证据。

### 5.3 申报制：可以改名单外的文件，但要申报

**没有「只许改这些文件」这种限制。** 上游行为需要动哪个文件，就动哪个文件。
唯一要求是三步：

1. 报告里写一行：`需要动 <文件>:<行号>，因为上游 <行为> 要这样做`（带上游的文件行号）
2. 连同主改动**一次提交**，报告里单独列一行说明它为什么在这个批里
3. **只有一种情况要停下来问**：另一个会话正在写同一个文件（`git status --short` 显示它 `MM` 且 mtime 在近十分钟内）。
   这是**协调**，不是权限。停下来问的是「你俩谁先写」，不是「许不许写」。

明确不属于禁区、需要就能动：`entry/src/main/ets/data/`、`model/`、`bookSource/`、`entry/src/main/resources/`、
`entry/src/main/resources/base/profile/main_pages.json`、`pages/Index.ets`（这是主题状态的唯一写入点，批 4 几乎必然要动它）。

### 5.4 提交：pathspec 形式，一次一批

```bash
git status --short                     # 先看别人的暂存区里有什么
git add <你改的每个文件>
git commit -F tmp/_msg_appearance_batchN.txt -- <同样的路径列表>
```

**必须用 pathspec 形式**（`commit -- <paths>`），因为本仓多个会话共用同一个 index。
不用 pathspec 会把别人 `git add` 过的文件一起提交 —— 这事在 2026-11-21 真发生过一次（吞了对方 11 个已暂存文件，16 files / +1742 −37）。

万一吞了：`git reset --soft HEAD~1` → `git reset -q` → 只 add 自己 → 重提交 → **把对方的文件重新 `git add` 回去**。
完整记录在 `错误.txt` 的 `E-004`。

提交信息格式沿用仓库惯例：`type(scope): 中文描述（:行号 / 要点）`。

### 5.5 构建

```bash
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
node C:/Users/<user>/.hvigor/project_caches/<hash>/workspace/node_modules/@ohos/hvigor/bin/hvigor.js \
  --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

`hvigorw.bat` 与 Git Bash 直连都起不来，只能用上面这条。**构建必须 `danger-full-access`**
（workspace-write 下报 `spawn EPERM`）；`hdc` 全部命令不需要提权。

**强制重编**（改的不是 ArkTS 代码、或报 UP-TO-DATE 但你要确认时）：删这三个目录再编 ——
`entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache`。
`--rebuild` 与只删 `default@CompileArkTS` 都不够。

### 5.6 模拟器：先查锁

```bash
bash scripts/emu.sh who          # 有别人在用时，等；不要抢
bash scripts/emu.sh claim --session <你的名字> --for '<用途>'
bash scripts/emu.sh release --session <你的名字>
```

上机取证的工具链见 `docs/EMULATOR.md`。三条真机口径先记住：

- 一次 `bash scripts/emu.sh tree` 拿全树，之后按序号 `tap <序号>` 连点，不要每验一个点 dump 一次
- `tree --all` 的序号与 `tap` 的序号**不是同一套**（`--all` 含不可点节点）
- 点任何控件都没反应时，**先怀疑 App 卡死**：`dumplayout` 的 md5 三次不变就是卡死，`aa force-stop io.legado.harmony && aa start -a EntryAbility -b io.legado.harmony` 重启

长时间录制路径用 `bash scripts/emu.sh route`（`add` / `show` / `play` / `list` / `check` / `rm`），路径文件落在 `tmp/routes/`。

**本任务书的主体是静态还原，不需要上机。** 只有批 3（弹层）与批 6（模糊）的验收需要看到屏幕，其余用源码 + 构建即可。
要不要上机由你判断，判断依据写进报告。

---

## 六、第 0 步：复算九条现状

开工第一步，把下面九条各跑一遍，输出贴进报告第二块。**对不上就按「本文写 X，实测 Y」写**，不要改本文也不要改你的数去凑。

| # | 这条是什么 | 本文写 | 命令 |
| --- | --- | --- | --- |
| 1 | 两仓基线 | 本地 `5fe9b27` / 上游 `bba5c64` | 见第二节三行 |
| 2 | 盘面三层 | 1226 / 1113 / 90 / 23 | `python scripts/parity-rows.py` |
| 3 | 外观页 A 块 47 行状态分布 | 42 已接 / 5 未接 / 0 不适用 | `sed -n '56,113p' docs/parity/ZIP-THEME.md` 后逐行数 |
| 4 | 上游 `LegadoColorScheme` 字段数 | 53 | 见 4.3 |
| 5 | 本地 `themeColor*` 广播键数 | 23 | 见 4.3 |
| 6 | 本地 `backdropBlur(` | 21 | 见 4.4 |
| 7 | 本地 `.shadow(` | 18 | 见 4.5 |
| 8 | 本地无障碍三件套 | 84 / 1 / 2 | 见 4.6 |
| 9 | 本地 `@AnimatableExtend` | 0 | 见 4.7 |

**先记住一处盘面矛盾**：`docs/parity/ZIP-THEME.md:52` 的汇总行写 `| **合计** | **91** | **81** | **7** | **3** |`，而 `python scripts/parity-rows.py` 报 `91` = `82 已接 / 8 未接 / 1 不适用`（总量同为 91，分布差 1 / 1 / 2）。第 3 条按**逐行数**报，并在报告里写明这处差异；**不要去改表中汇总行**，改了就与脚本口径打架。

另外这四条是**必须自己算出来的新数**（本文没给）：

| # | 算什么 | 怎么算 |
| --- | --- | --- |
| 10 | 外观页七个分组各自的**可见行数** | `sed -n '485,921p' entry/src/main/ets/pages/ThemeSettingsPage.ets` 逐组数 `UiAction` / `ThemeSwitchRow` / `UiSlider` / `UiDropdown` / `Slider` 的调用数，与 ZIP-THEME A 块的分组口径（3/11/6/4/5/2/8）对表 |
| 11 | 上游 53 个色位里**本地缺哪些** | 把上游 53 个字段名与本地 23 个键的映射列成两列，缺的写第二列空 |
| 12 | 上游 34 个「真引用」色位是哪些 | `cd <workspace>/legado-with-MD3 && grep -rho 'colorScheme\.[a-zA-Z]*' app/src/main/java \| sort \| uniq -c \| sort -rn` |
| 13 | 本地 `.shadow(` 18 处里**真实调用**几处（去掉注释误命中与 M3 移植的 `colors.shadow()`） | 逐处看上下文 |

第 10 条是批 2 的分组基线，第 11/12 条是批 4 的靶子清单。**这两个数算错了，后面两批都会白做。**

---

## 七、批 1：外观页的骨架与三处结构

### 7.1 要害问题

外观页不是「控件少了」，是**骨架形态不对**。三处结构错误贯穿全页，改任何一行控件之前必须先修它们，否则逐行对齐完还是不像。

1. **分组卡片**用的是「普通卡片」的圆角与边框键，而上游 `SplicedColumnGroup` 有三个来源（0 / `baseCardCornerRadius` / 16dp）且**默认不画边框**。本地是「永远画边框、永远用 `themeCardRadius`」。
2. **分隔线**本地是 13 处手插的 `ThemeItemDivider()`，上游是 `SplicedColumnGroupState.currentIndex` 自增 + `enableItemDivider` 统一控制。手插的后果是「显示分隔线」这个开关管不到它们。
3. **主题预览卡的书块色位取错**：本地注释写 `surfaceContainerHigh`，上游 `ThemeCard` 明写 `colors.secondaryContainer`。

### 7.2 要做什么

#### A. 页头

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt:108-118`：

```text
AppScaffold(
    modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
    topBar = {
        GlassMediumFlexibleTopAppBar(
            title = stringResource(R.string.theme_setting),
            scrollBehavior = scrollBehavior,
            navigationIcon = { TopBarNavigationButton(onClick = onBackClick) }
        )
    }
)
```

本地 `entry/src/main/ets/pages/ThemeSettingsPage.ets:487` 是 `CollapsingSettingsHeader({ title: '外观', collapsed })`。

要交的结论：`GlassMediumFlexibleTopAppBar` 在本地有无对应物、`title` 中的字号槽位与字重是否与上游 `R.string.theme_setting` 那处一致、`nestedScroll` 的折叠行为本地是否等价。若本地 `CollapsingSettingsHeader` 已是全仓统一页头，**不许为这一页另造页头**——写成报告里的差异条目，改为在 `CollapsingSettingsHeader` 内部对齐上游形态。

#### B. 主题预览卡（这一块有完整精确参数，逐格照做）

上游定义在 `ThemeConfigScreen.kt:1185-1278`。逐层参数如下，全部 dp，坐标为 ConstraintLayout 的 constraint：

| 层 | 尺寸 | 位置 | 形状 | 色位 |
| --- | --- | --- | --- | --- |
| 外层 Column | `horizontalAlignment = CenterHorizontally` | — | — | — |
| Card | `width 128dp` × `height 256dp` | — | `MaterialTheme.shapes.large` | 底色 `colors.surface`，边框 `BorderStroke(1.dp, colors.primary)` |
| 顶条 `colorTop` | 48 × 16 | `top = 12dp`，`start = 12dp` | `RoundedCornerShape(8dp)` | `onSurfaceVariant` |
| 书块 `colorBook` | 56 × 80 | `top = colorTop.bottom + 8dp`，`start = colorTop.start` | `RoundedCornerShape(8dp)` | **`secondaryContainer`** |
| 书块角标 | 16 × 12 | `align = TopEnd`，`padding 4dp` | `RoundedCornerShape(4dp)` | `secondary` |
| 底条 `colorBottom` | `fillMaxWidth` × 40 | `bottom = parent.bottom`，`start/end` 各 4dp | **无圆角** | `surfaceContainer` |
| 底条圆点 | 20 直径 | `align = Center` | `CircleShape` | `primary` |

**本地已有的两处偏离必须改**：

- `entry/src/main/ets/pages/ThemeSettingsPage.ets:490` 附近注释写「书块 56×80 `surfaceContainerHigh`」——上游是 `secondaryContainer`。注释与代码一起改成 `secondaryContainer`，并在报告里写明这是批 1 修的。
- 底条如果本地加了圆角，删掉；上游 `colorBottom` 的 `Modifier` 链上没有 `clip`。

**墨色来源**：上游 `getThemeColors(...)`（`ThemeConfigScreen.kt:1330`）不是取当前生效色位，而是按 `value / isDark / isAmoled / paletteStyle / customLightSeedColor / customNightSeedColor` **重新算出一套预览色**。本地 `previewPalette`（`:319`）要核的是「这七个入参是否都在、是否都用上」。缺哪个入参就补哪个，不许只画当前主题的一套色。

#### C. 分组卡片

上游 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/SplicedColumnGroup.kt` 的圆角三来源：

```text
disableSplicedColumnGroupCornerRadius -> 0.dp
overrideBaseCardCornerRadius         -> themeSettings.baseCardCornerRadius.dp
else                                 -> 16.dp
```

边框：

```text
if (overrideBaseCardBorder)
    BorderStroke(baseCardBorderWidth.dp,
        configuredColor.takeIf { it != 0 }?.let(::Color)
            ?: LegadoTheme.colorScheme.outlineVariant)
else null
```

也就是说 **默认不画边框**；只有 `overrideBaseCardBorder` 为真才画，且颜色优先取用户配置的 `baseCardBorderColor` / `baseCardBorderColorNight`（按 `LegadoTheme.isDark` 分支），配置为 0 时回落到 `outlineVariant`。

本地现状：七段卡片都写 `.borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })`。

要做的：在 `pages/ThemeSettingsPage.ets` 里抽一个**本地分组容器**（例如 `ThemeGroupColumn`），把三来源与「默认不画边框」的语义实现出来，七段全部改用它。本地已有 `disableSplicedColumnGroupCornerRadius` 与 `overrideBaseCardCornerRadius` 对应的偏好键就拿现成的；没有就按上游键名加，加键要在报告里列出来。

#### D. 组标题与分隔线

组标题：上游 `AdaptiveTitle(text = title, modifier = Modifier.padding(start = 16.dp, bottom = 8.dp))`；外层 `Column(modifier.padding(top = 8.dp, bottom = 8.dp))`。本地是 `ThemeSectionTitle({ title })` 外加各自的 `.margin({ top: 20 })`（`:618` / `:770` / `:786` / `:813` / `:823`）。**这五处 `margin` 要删，间距交给容器**。

分隔线：上游靠 `currentIndex`/`incrementIndex` 在 `SplicedColumnGroupState` 里自增、由 `enableItemDivider` 统一开关。上游源码有一条注释值得照抄进本地注释：

> 换成 `mutableStateOf` 会让每轮组合重新失效别的作用域，画面不变却持续重组。

本地 13 处手插 `ThemeItemDivider()` 的位置（`:542` / `:564` / `:568` / `:578` / `:583` / `:586` / `:588` / `:599` / `:601` / `:605` / `:608` / `:610` / `:613`，以开工时现取的为准）全部改为由容器统一插入，并让「显示分隔线」开关（本地 `:890`）真正作用到它们——**现在是开关拨了这 13 条不动**，这一点必须在报告里单独写一行。

### 7.3 批 1 验收

1. 主题预览卡七层尺寸/位置/圆角/色位与 7.2B 的表逐格一致，`secondaryContainer` 那一处有 `git diff` 可见的改动。
2. 七段分组卡片全部走同一个容器组件，`grep -c 'themeCardRadius' pages/ThemeSettingsPage.ets` 的数字在报告里给出（改前改后各一个数）。
3. 「显示分隔线」开关拨动后，`ThemeItemDivider` 的渲染数量随之变化——静态可判：开关变量是否被传到容器。
4. 五处组标题的 `margin({ top: 20 })` 归零。

---

## 八、批 2：A 块 47 行的「已接但形态不对」

### 8.1 要害问题

`docs/parity/ZIP-THEME.md:56-113` 的 A 块 47 行里，**只有 5 行未接**（A3 / A7 / A8 / A19 / A23），**其余 42 行状态全是「已接」**。

所以批 2 不是去补控件——控件都在。批 2 要收的是这 42 行里「功能已通但形态与上游不一致」的部分。这些不一致 parity 表自己就记着，但记在「差异说明」列里没有被当成待办，于是每一轮都被当成「已接」翻过去。

### 8.2 要做什么

先把 47 行读一遍，把「差异说明」列里所有形态类描述摘出来做成台账。下表是我已核过的 12 条，**每条都要在批 2 里处置**：

| # | 行 | 上游是什么 | 本地现在是什么 | 处置 |
| --- | --- | --- | --- | --- |
| 1 | A5 字体设置 | `FontSelectSheet`（`ThemeConfigScreen.kt:948`）列出 `filesDir/fonts` 里**已导入的多个字体**供二次选择 + 文件夹选择器 | 只能「选择字体文件 / 恢复系统字体」，每次重新选文件 | 做等价界面：扫 `files/theme-fonts` 或现有 `fonts/` 目录，列出已有字体网格 + 「导入新字体」；上游那三条（选中字体/清除/空态文案）都要在 |
| 2 | A10 共享元素动画 | Compose `SharedTransitionLayout` | 打开时「淡入 + 0.92 倍缩放」，关闭时纯淡入淡出，220ms | 用 ArkUI `geometryTransition` 真做（源与目标同时在场即可）；做不成就在报告里写清卡在哪一行，不许保留 0.92 缩放当交付 |
| 3 | A14 首页与导航 | `MainNavigationSettingsSheet.kt`；另含**导航图标子 sheet** `NavIconManageSheet`，10 个自定义图标键 | 三开关 + 默认页 + 标签显示 + 上/下移；**导航图标子 sheet 完全没有** | 补导航图标子 sheet：10 个键、每个键可选图标与「跟随主题」；上游体量现取 |
| 4 | A14 排序 | 可拖列表（`rememberReorderableLazyListState`） | 上移/下移按钮 | 换成拖拽重排（ArkUI `onDragStart`/`onDrop` + `ListItem` 拖拽），保留上下移作为无障碍回退 |
| 5 | A17 顶栏与底栏 | 独立 sheet `TopBottomBarSettingsSheet.kt`，13 个键 | 可展开组内 13 项 | 改成 sheet。**先核 13 个键是否真齐**，缺一个就补一个 |
| 6 | A30 控件模糊 | `hazeSource`/`hazeEffect` 跨组件采样，`AppScaffold`/`GlassDefaults`/`BookshelfViewModel`/`HomepageModuleFeed` 等 **6 处**读取 | 只作用于顶栏与底栏，内容卡片不模糊 | 把 `backdropBlur` 铺到上游那 6 处的等价组件上；ArkUI 采样范围不同这件事写进注释与报告，但**不能以「近似」为理由只做两处** |
| 7 | A31 渐变模糊 | `HazeProgressive.verticalGradient(1f, 0f)` 从上到下渐隐 | 只落盘，无可见渐变 | 用「多层不同半径的 `backdropBlur` 叠 + 渐变遮罩」或 `Stack` 内分段模糊实现垂直渐变；做到哪一档，报告写哪一档 |
| 8 | A20 封面取色 | `QuantizerCelebi` 量化 + `Score` 打分取种子色；叠层是 `lerp(secondaryContainer, seedColor, 0.42f)` 再 `alpha 0.34` | 缩到 16×16 取像素均值 + 饱和度 ×1.6；叠层直接用主色 `alpha 0.34` | 移植量化+打分（自写 `QuantizerCelebi` 与 `Score` 的等价实现，上游 repo 内有源码可直接对照）；叠层补 `lerp(secondaryContainer, seed, 0.42)` |
| 9 | A22 默认封面背景 | 按 `usesDefaultCover` 在两个键之间选 | 本地无内置默认封面图，键只落盘不渲染 | 补一个内置默认封面资源并接上渲染，或先给出「为什么本平台无默认封面」的 `文件:行号` 证据 |
| 10 | A3 / A7 引擎 | Miuix 引擎分支 | 本地无引擎概念 | 不动代码。这两条是全表唯一真·平台无能力（ArkUI 只有一套控件体系）。报告里要写出「为什么这不是没做」的判据 |
| 11 | A8 切换图标 | `activity-alias` + `PackageManager.setComponentEnabledSetting` | 入口在位，`onUnavailableAction('启动图标设置尚未迁移')` | 接 `@kit.AppGalleryKit` 的 `queryDynamicIcons`/`selectDynamicIcon`（`sdk/default/hms/ets/api/@hms.core.appgalleryservice.appInfoManager.d.ts:65`/`:80`/`:91`，@since 5.0.3(15)）。**不可用时的文案要写成真实原因**（需 AGC 审核），不许写「尚未迁移」 |
| 12 | A19 / A23 | 应用内双栏 / 作者搜索回退 | 均无界面条目 | 两条都是 DEP，不是不做。报告写清依赖哪一条（A19 依赖双栏壳，A23 依赖 `BOOKSHELF.md:324` 相关书籍横幅） |

### 8.3 怎么做：逐行核对的方法

47 行不许抽样。逐行的动作固定四步：

1. 从 `docs/parity/ZIP-THEME.md` 取该行的「上游位置」列，去上游仓读那个 `文件:行号` 的实际形态（调用哪个组件、什么参数、什么尺寸）。
2. 取「本地位置」列，去本地读对应实现。
3. 两者逐项比：**控件类型 / 尺寸 / 间距 / 圆角 / 色位 / 文案来源 / 交互（点开是 sheet 还是展开组）** 七个维度。
4. 有差异就改；改不动就写进报告「这一行差在哪、上游在 `文件:行号`、本地在 `文件:行号`、卡在什么」。

**口径警告**：parity 表里「已接」两个字只说明功能通，**不说明形态像**。批 2 交付后要能回答「47 行里还有几行的形态与上游不同」，这个数字由你自己数出来，文末写进报告。

### 8.4 批 2 验收

1. 8.2 表 12 条每条有处置结论（改了 / 报告写了卡点）。
2. `docs/parity/ZIP-THEME.md` 的 A 块差异说明列更新：改了的写「批 2 已对齐」，没改的写真实卡点——**不许留「近似」「暂不」这类词**。
3. 盘面 `python scripts/parity-rows.py` 合计仍 **1226**。A 块状态列若因本批有变动，须在报告里逐行列出「从 X 改成 Y，依据是 `文件:行号`」。

---

## 九、批 3：八个 sheet / 对话框的等价实现

### 9.1 要害问题

外观页上「点开才有内容」的条目，上游是**独立 sheet 或对话框**，本地大量用「页面内展开组」承接。展开组不是 sheet：它没有遮罩、没有上滑手势、没有 sheet 的圆角与最大高度、返回键行为也不同。

上一批已把四条（A5 字体 / A14 导航 / A17 顶栏底栏 / A8 图标）登记为待办，**它们的实现在本批做，批 2 只负责判定**。本批一共八个对象：

| # | 上交对象 | 上游文件 | 行数 | 对应 parity 行 | 本地现状 |
| --- | --- | --- | --- | --- | --- |
| 1 | `BackgroundImageManageSheet` | `ui/config/themeConfig/BackgroundImageManageSheet.kt` | 199 | A13 | 页面内展开组（日间/夜间各一 + 两个虚化滑块 + 移除） |
| 2 | `TopBottomBarSettingsSheet` | 同目录 | 177 | A17 | 页面内展开组 13 项 |
| 3 | `MainNavigationSettingsSheet` | 同目录 | 195 | A14 | 页面内展开组 |
| 4 | `NavIconManageSheet` | 同目录 | 225 | A14 子 sheet | **完全没有** |
| 5 | `FontSelectSheet` | `ui/widget/components/FontSelectSheet.kt` | 158 | A5 | 「选择字体文件 / 恢复系统字体」两点 |
| 6 | `LauncherIconPickerSheet` | `ui/config/themeConfig/LauncherIconPickerSheet.kt` | 198 | A8 | 入口在，`onUnavailableAction('启动图标设置尚未迁移')` |
| 7 | `LabelColorManageSheet` | 同目录 | 161 | **七表里查不到对应行，见 9.3** | 未查 |
| 8 | `TimePickerDialog` | `ui/widget/components/dialog/TimePickerDialog.kt` | 69 | A28 / A29 | 已用系统时间选择器 `showTimePickerDialog` |

上游 `ui/config/themeConfig/` 目录共 **11 文件 3430 行**：`ThemeConfigScreen.kt` 1362 / `ThemeConfigViewModel.kt` 618 / `NavIconManageSheet.kt` 225 / `BackgroundImageManageSheet.kt` 199 / `LauncherIconPickerSheet.kt` 198 / `MainNavigationSettingsSheet.kt` 195 / `TopBottomBarSettingsSheet.kt` 177 / `LabelColorManageSheet.kt` 161 / `ThemeConfigRouteScreen.kt` 123 / `ThemeConfigContract.kt` 111 / `ThemeConfig.kt` 61。

### 9.2 要做什么

统一要求：本地新建一个**外观弹层族**，放在 `entry/src/main/ets/components/theme/`（新目录，允许新建文件），统一用本地现有的 modal sheet 组件（`components/AppModalBottomSheet.ets` 或等价物，开工时现取名字）。八个对象的形态按上游逐个照做：

- **尺寸**：上游 sheet 的最大高度、圆角、内容 padding 逐个取现成的参数（`AppModalBottomSheet` 的 `ModalBottomSheet` 参数），不许沿用页面展开组的内边距。
- **交互**：上滑打开、下滑或点遮罩关闭、返回键关闭。三条都要能在设备上验证。
- **内容**：不是把展开组的内容原样搬进去，而是按上游 sheet 的布局重排——上游哪个 sheet 用网格就用网格，用列表就用列表。

逐个对象的必做点：

**① `BackgroundImageManageSheet`**：日/夜两张图各带一个虚化滑块（0..40），另加**双态预览**（上游 sheet 里同时显示日间与夜间两张缩略）。本地现在是「先选图 → 再拖滑块」，是否需要切换预览态由上游 sheet 的实际结构决定，去读，不要猜。

**② `TopBottomBarSettingsSheet`**：13 个键。**先把 13 个键名逐个列出来**（`grep -n 'SettingItem' TopBottomBarSettingsSheet.kt`），再与本地 `pages/ThemeSettingsPage.ets:674-760` 区间逐个对，缺的补、多的删。

**③ `MainNavigationSettingsSheet`**：三开关 + 默认页 + 标签显示 + 排序。排序在本 sheet 里做（见批 2 第 4 条，拖拽重排）。

**④ `NavIconManageSheet`**（本地完全没有）：**225 行是整块新功能**。它管理导航栏每个 tab 的自定义图标（10 个键 + 默认/跟随主题）。要交：完整界面 + 键 + 落盘 + 底栏渲染读取。这一条工作量最大，报告里单独一节。

**⑤ `FontSelectSheet`**：网格列出已导入字体 + 「导入新字体」+ 清除。字体目录与复制逻辑本地已有（`data/AppFontSettings.ets` + `Index.ets` 的 `pickThemeAppFont`/`pruneThemeAppFonts`），本批只补**列出与二次选择**。

**⑥ `LauncherIconPickerSheet`**：先用 `@kit.AppGalleryKit` 的 `queryDynamicIcons()` 查已审图标集合。查到就渲染成上游那个选择网格；查不到（未开服务 / 未上传）时**按钮文案写真实原因**（「需在 AppGallery Connect 上传图标后可用」），不许写「尚未迁移」。

**⑦ `LabelColorManageSheet`**：见 9.3。

**⑧ `TimePickerDialog`**：上游是自绘对话框（69 行），本地用系统 `showTimePickerDialog`。**先判定系统选择器是否够**：够就保留并在 parity 里写清「平台系统选择器，语义等价」；不够（例如上游有「24 小时制跟随」之类参数）再自绘。

### 9.3 `LabelColorManageSheet` 必须先查归属，不许先动手

这个 sheet（161 行）在 `docs/parity/ZIP-THEME.md` 的 A 块 47 行里**找不到对应行**。可能有两种情况：

- 它是别的页的 sheet，只是文件放在 `themeConfig/` 目录下；那就不属外观页范围，本批不做，但要在报告里写清它挂在哪个页、七表里由哪一份负责。
- 它确实属于外观页而七表漏盘了；那就是**盘面缺口**，要在报告里单列，并按 `docs/PARITY-RULES.md` 的规约补一行（补行要用户批准，本批只登记不动表）。

判定命令（必须贴输出）：

```bash
cd "$WORKSPACE/legado-with-MD3"
grep -rn 'LabelColorManageSheet' app/src/main/java --include=*.kt 2>&1
grep -rn 'labelColor\|bookTagColor\|tagColor' app/src/main/java --include=*.kt 2>&1 | head -30
```

### 9.4 批 3 验收

1. 八个对象逐个有结论：已做成 sheet / 保留原形态并写清理由 / 属别页（写清归属）/ 平台无能力（写清判据）。
2. 设备上打开每一个 sheet，截图存 `tmp/`，报告里贴路径。**未开模拟器锁不许开设备**。
3. 返回键关闭、点遮罩关闭、下滑关闭三条行为逐 sheet 记一行。
4. `NavIconManageSheet` 那一条要有「改前底栏 icon 数量与来源 / 改后」的对照。

---

## 十、批 4：色位（KI-THEME2）

### 10.1 要害问题

上游 `LegadoColorScheme`（`ui/theme/LegadoTheme.kt:26`–`:83`）定义 **53 个色位**：

- `:27`–`:74` **48 个 M3 标准位**（primary/onPrimary/primaryContainer/…/tertiaryFixedDim/onTertiaryFixedVariant）
- `:76`/`:77`/`:78` **`cardContainer` / `onCardContainer` / `onSheetContent`**
- `:79` **`cardPrimaryContainer`**
- `:82` **`surfaceInput`**（源码带注释「输入框背景色覆盖；未配置时由当前主题引擎提供默认色」）

本地 `AppStorage.setOrCreate('themeColor*')` 只有 **23 个唯一键**，且**名字是自造的语义名**，不是上游色位名：

```text
Accent Error ErrorContainer OnError OnErrorContainer OnPrimary OnPrimaryContainer
OnSecondaryContainer OnTertiaryContainer OutlineVariant PrimaryContainer Scrim
SecondaryContainer SurfaceBright SurfaceElevated SurfaceHighest SurfacePrimary
SurfaceSecondary SurfaceTertiary TertiaryContainer TextPrimary TextSecondary TextTertiary
```

两边的映射**23 条全部明确**（`data/ThemePalette.ets` 的 `publishPaletteColors()`，`:997`–`:1022` 逐行写着来源）：**14 条同名**（`Error`=`error`、`OnError`=`onError`、`ErrorContainer`=`errorContainer`、`PrimaryContainer`=`primaryContainer`、`OnPrimary`=`onPrimary`、`OnPrimaryContainer`=`onPrimaryContainer`、`SecondaryContainer`=`secondaryContainer`、`OnSecondaryContainer`=`onSecondaryContainer`、`TertiaryContainer`=`tertiaryContainer`、`OnTertiaryContainer`=`onTertiaryContainer`、`OnErrorContainer`=`onErrorContainer`、`OutlineVariant`=`outlineVariant`、`SurfaceBright`=`surfaceBright`、`Scrim`=`scrim`），**9 条异名**（`SurfacePrimary`=`surface`、`SurfaceSecondary`=`surfaceContainerLow`、`SurfaceTertiary`=`surfaceContainer`、`SurfaceElevated`=`surfaceContainerHigh`、`SurfaceHighest`=`surfaceContainerHighest`、`Accent`=`primary`、`TextPrimary`=`onSurface`、`TextSecondary`=`onSurfaceVariant`、`TextTertiary`=`outline`）。其余 **30** 个上游色位在本地**没有对应键**；本地那 9 个异名键是「自造语义位」，上游没有同名物。

**还有一条写这份任务书时没查出来的**：`ThemePaletteColors` 接口有 **25 个字段**（`entry/src/main/ets/data/ThemePalette.ets:31` 起，`:32`–`:72`），但 `publishPaletteColors()` 只广播 **23 个** —— `secondary`（`:70`）与 `tertiary`（`:72`）**有值、不上屏**，函数体里根本没有对应的 `setOrCreate`。上游 `LegadoColorScheme` 这两个位都在（`:31` / `:35`）。批 4 补键时优先补这两条：数值来源已有，只差一次广播。

### 10.2 要做什么

这不是「加 30 个常量」的活，是**先把映射关系建全，再决定哪些要补**。顺序不能反。

**第一步：建 53 行映射表**（本批唯一必须先完成的东西）。每行五列：

| 上游色位 | 上游定义行 | 上游 `ui/` 内引用数 | 本地承接（键名 / 无） | 判定 |
| --- | --- | --- | --- | --- |

- 「上游 `ui/` 内引用数」用 `git grep -c` 逐位统计（在 `legado-with-MD3` 跑 `git grep -c "colorScheme\.<位名>" HEAD -- 'app/src/main/java/io/legado/app/ui'`），**34 个真引用这个数字要自己复算**，parity 表写 34 是旧值，可能已变。
- 「判定」只许四值：`已接-同名` / `已接-异名（映射见右）` / `缺-需补` / `缺-无上游消费者（不补）`。

**第二步：按表补键**。规则：

1. **引用数为 0 的上游色位不补**——补了没人读，等于造假令牌。判定写 `缺-无上游消费者（不补）`，报告里带上引用数为 0 的命令输出。
2. **引用数 > 0 且本地无承接的一律补**，键名直接用上游色位名（`themeColorSurfaceContainerHigh` 这种），不要再造新语义名。
3. **本地现有的 23 个键在补完后不许删**：它们可能被 3247 处引用着，删了就编译不过。做法是保留旧键、新增上游名键，并在 `publishPaletteColors()` 里让旧键从对应的上游名键取值（等价别名），旧键标记为「过渡别名」，在报告里列出「谁是别名、指向谁、还有多少处引用」。

**第三步：把别名收敛**。本批只登记收敛计划（哪个别名还有 N 处引用、下一批换成上游名），**不批量改 3247 处**——那是另一批的活，本批动了会与并发会话冲突。

### 10.3 三处必须核的既有说法

1. `docs/KNOWN-ISSUES.md:1092`（KI-THEME2）写「上游 34 个在用 / 本地落 9 个」——**本地已是 23 个**，这条已过时。批 4 要更正它，并把「27 处降级点」逐个核（27 这个数也要复算）。
2. `docs/parity/ZIP-THEME.md` 的 A2 差异说明列写「本地只广播 9 个」——同上，已过时。
3. `docs/parity/ZIP-THEME.md:54` 附近声称上游「53 个色位、其中 34 个真被引用」——53 已核实，34 要复算。

**这三处更正属本批交付内容之一**，改完要在报告里贴 `git diff` 片段。

### 10.4 批 4 验收

1. 53 行映射表完整，无空行，「判定」列四值只用这四种。
2. 补进去的每个键都能在 `publishPaletteColors()` 里找到写入点，且至少有一处 `@StorageProp` 消费——**补了不消费的键要撤掉**。
3. 旧 23 键一个没删，别名指向关系在报告里成表。
4. 全仓 `@StorageProp('themeColor*')` 的键种类数从 23 变成多少，两次数都写出来。

---

## 十一、批 5：形状与面板（KI-THEME4）

### 11.1 要害问题

形状设置（圆角、边框、分隔线）与面板公共容器，**目前只覆盖了一部分界面**。KI-THEME4 的一句话概括是「形状设置只有设置类页面跟随；面板公共容器只盖住阅读域」。

这意味着：用户在「关闭设置分组圆角」里拨了开关，书架、首页、发现、订阅、详情的卡片不变；同理面板容器的统一外观在阅读页之外不生效。

### 11.2 开工前先读三处

1. `docs/KNOWN-ISSUES.md:1332` 起 KI-THEME4 的**全文**（不是只看标题行），它列了哪几类页面没跟随。
2. `N:/HarmonyProjects/tmp/theme-shape-panel-impl-prompt.md`（37,995 B）——**形状面板已经有人做过一轮**，先把那份做了什么、没做什么读清楚，别重复。
3. `entry/src/main/ets/data/ThemeCardStyle.ets`（11,580 B）：`resolveCardCornerRadius` / `resolveCardBorder` / `resolveCardBackgroundColor` / 分隔线三函数是这条线的全部入口。

### 11.3 要做什么

**A. 形状令牌的全 App 铺开**

先在本地成一张表：哪些 `.ets` 里有卡片/面板/对话框，各自用的是不是 `ThemeCardStyle` 的那套函数。做法：

```bash
cd <workspace>/legado-with-md3-harmonyos
git grep -l 'themeCardRadius\|themeCardBorderWidth\|themeDividerWidth' HEAD -- 'entry/src/main/ets' | wc -l
git grep -c 'borderRadius(' HEAD -- 'entry/src/main/ets' | sort -t: -k2 -rn | head -20
git grep -n '\.border({' HEAD -- 'entry/src/main/ets' | head -30
```

然后逐类改：**凡是硬编码 `.borderRadius(数字)` 或 `.border({ width: 数字` 的卡片/面板，改走 `ThemeCardStyle` 的函数**。列表类（`ListItem`）与图标按钮不算卡片，不动。

**B. 面板公共容器的扩散**

`Compositor`/面板公共容器（上游 `SheetContent`/`NormalCard` 那一层）本地只盖阅读域。要交的是：

- 本地「面板公共容器」到底是哪个组件（开工时现取，不许沿用本文猜的名字）
- 它现在被哪些页面用、阅读域之外哪些面板没用
- 把没用上的接上，接不上的写清卡在哪（例如某面板是完全自绘的 canvas）

### 11.4 批 5 验收

1. 「硬编码圆角/边框的卡片」数量有改前改后两个数，命令与输出都贴。
2. 拨「关闭设置分组圆角」，**书架 / 首页 / 发现 / 订阅 / 详情五个页面的卡片都随之变直角**——这条要上机验，五个页面逐个截图。
3. 面板公共容器的使用面从「N 处」扩到「M 处」，N 与 M 都给出。

---

## 十二、批 6：模糊与玻璃（KI-THEME5 第四块）

### 12.1 要害问题

上游的模糊是一套**跨组件采样**：`HazeStyle.kt` 提供 `hazeSource(state)` / `hazeEffect(state)` / `HazeState`，被 `ui/` 下 **20 个文件**使用，四档预设 `ultraThinPlus` / `ultraThin` / `regular` / `custom`。

本地用 ArkUI `backdropBlur(value)`，语义不同：它采样**组件自身背后**的内容，不是上游那种「源组件注册 + 效果组件采样源」。`backdropBlur(` 实测 **21 处**。

批 3 的第 6、7 条说的是「开关要落到哪些组件上」，本批说的是「模糊本身怎么铺」——两者有重叠，**开工时先看批 3 报告里第 6、7 条做到哪一步，别重复做**。

### 12.2 要做什么

**A. 把 21 处 `backdropBlur` 逐个登记**

每处三列：`文件:行号` / 半径值来源（硬编码数字 / 令牌 / 设置键）/ 对应上游哪个 `hazeEffect` 调用点（或「上游无对应物」）。

**B. 补上游有、本地无的模糊面**

parity 表 A30 的差异说明写：上游 `enableBlur` 被 `AppScaffold` / `GlassDefaults` / `BookshelfViewModel` / `HomepageModuleFeed` 等 **6 处**读取。这 6 处逐个核：本地有没有等价组件、模糊加在哪一层。

**C. 渐变模糊（A31）**

上游 `HazeProgressive.verticalGradient(1f, 0f)` 是从上到下渐隐。ArkUI `backdropBlur` 不支持梯度，实现路径有两条，**先试第一条**：

1. 用 `Stack` 叠三层不同半径的模糊区（例如 3 段：强 / 中 / 弱），配合 `linearGradient` 遮罩做过渡带。段数与被测出的边界由设备截图判定，不许只写「做了渐变」）。
2. 若第一条在某组件上做不到（例如 `Scroll` 内无法稳定叠加），如实写出「哪个组件做不到、为什么、上游在 `文件:行号`」，**不许因此把整个 A31 标为平台无能力**。

**D. 玻璃卡片**

上游 `GlassCard` / `GlassDefaults.glassColor()` 的算法：未开模糊直接用底色；开了先把底色压到 `blurAlpha` 再乘 `opacity`；结果 `>= 0.999` 时返回空串以示「保持组件资源色」。本地已在 A17 里做过顶栏底栏的等价合成。本批要把它抽成**公共函数**，让所有玻璃卡片共用一套，不许每处各写一遍。

### 12.3 批 6 验收

1. 21 处 `backdropBlur` 全部有登记行，改前改后的半径值都在表里。
2. 玻璃卡片合成只剩一处实现（`grep -c` 给数）。
3. 渐变模糊：至少一处做到可见渐变，设备截图贴路径；做不到的组件逐条写清原因。

---

## 十三、批 7：阴影与组件级形变（KI-THEME5 第五块 + KI-THEME6）

### 13.1 要害问题（这条方向与别的批相反）

本地 `.shadow(` **18 处**（2026-11-22 20:52 复核；其中真实 ArkUI 调用 **13 处**，另 3 处是 M3 移植的 `colors.shadow()`、1 处是注释）。上游全仓 `.shadow(` 只有 **3 处**：

- `ui/widget/components/BookItem.kt:274`
- `ui/widget/cover/CoilBookCover.kt:388`
- `ui/widget/components/ReadAloudBarCapsule.kt:186`

另加 `tonalElevation` / `shadowElevation` **12 处**。

**所以这不是「补阴影」，是「本地比上游更拟物」——要把多出来的阴影删掉，只保留有上游锚点的那几处。**

### 13.2 要做什么

**A. 18 处逐个定案**（13 处真实 ArkUI 调用逐个定案；3 处 `colors.shadow()` 与 1 处注释只登记、不改）。每处：`文件:行号` / 参数（radius/color/offsetY） / 上游对应物 / 定案。定案只许四值：

- `保留`：上游有 `.shadow(` 或 `tonalElevation` 的同一处，且参数一致
- `改 tonalElevation`：上游是同位置的 `tonalElevation`，本地错用了 `shadow`
- `删`：上游该处无任何阴影
- `留-平台差异`：ArkUI 无 `tonalElevation` 的等价机制，用极轻 shadow 必然近似——这**只能用在真没有等价 API 时**，且必须有 SDK 声明文件的检索证据

**B. 组件级形变（KI-THEME6）**

`@AnimatableExtend` 本地 **0 处**使用，KI-THEME6 上机已证可用。上游哪里需要它：形状/尺寸/颜色随状态的连续插值（上游用 `animateFloatAsState` + 自定义 shape）。步骤：

1. 先列出上游用「自定义 `Shape` + 连续插值」的地方（`grep -rn 'Shape\b' app/src/main/java/io/legado/app/ui --include=*.kt | head` 起步）
2. 在本地找出与之对应的组件（卡片、胶囊、进度条）
3. 用 `@AnimatableExtend` 做一处**可上机验证**的形变（例如卡片圆角随滚动位置插值），再把结果写进报告

**一条硬要求**：形变要么做出来，要么写清「上游这一处在 `文件:行号`，本地对应组件在 `文件:行号`，做不出来是因为 X」。不许用「能力可用但没需求」结案——上游用了就是需求。

### 13.3 批 7 验收

1. 18 处逐个有定案，`grep -c '\.shadow('` 改前改后两个数都给出（删了几处、保留几处）。
2. 保留的每一处都指向一个上游 `文件:行号`。
3. `@AnimatableExtend` 的处数从 0 变成 N，N>0 且有设备证据；若 N=0，报告里逐条写明每个对应组件卡在哪。

---

## 十四、批 8：无障碍（KI-THEME5 第六块）

### 14.1 要害问题

本地与上游在这条线上的量级差不是「少一点」：

| 指标 | 上游 | 本地 |
| --- | --- | --- |
| 描述性文字 | `contentDescription` **847** | `accessibilityText(` **84** |
| 语义分组 | `semantics` **279** | `accessibilityGroup(` **1** |
| 层级控制 | — | `accessibilityLevel(` **2** |
| 可点控件 | — | `.onClick(` **846** |

口径：上游统计范围 `app/src/main/java/io/legado/app/ui`，本地 `entry/src/main/ets`。

**注意 84 的来源**：图标任务书起草时是 **18**；图标批 2（`7ea91b8` 11-21 22:00）补到 60；11-22 05:19 之后的**书源批次**又补了 24 处到 84（五个提交见 4.6）。前 84 处全是已有成果，本批的起点是 **84**，**不许从 18 或 60 起算、也不许把已有的 84 处记成自己做的**。

另外：这 84 处里**外观域只占 6 处**（`ThemeSettingsPage` 2 + `ThemeSelectors` 2 + `TopBar` 2），其余 78 处分布在书源 / 阅读器 / 书架 —— 批 8 的本职是外观体系，别把别的域的缺口算成自己的工作量，也别去改它们。

### 14.2 要做什么

**A. 先建 846 个 `onClick` 的可达性台账**——这是本批唯一的大表，也是唯一能把「还差多少」说清的东西。分三类：

- **类 A：有可见文字**（`Text`/`Button` 自带标签）→ 不需要 `accessibilityText`，但**需要 `accessibilityGroup`** 让读屏一次读完而不是逐字念
- **类 B：icon-only 或图形控件**（`Image`/`Canvas`/纯 `AppGlyph`）→ 必须 `accessibilityText`，文案取上游对应处的 `contentDescription`
- **类 C：装饰性**（分隔线、背景图、占位块）→ 应设 `accessibilityLevel('no')`，现在只有 2 处

**B. 文案必须逐条取上游 `strings.xml` 中文原文**。规则不变（图标任务书批 2 已定）：上游 `contentDescription` 为 null 的地方**不许自己编文案**；上游该处根本没有描述时，本地也不加。

**C. `accessibilityGroup` 从 0 到有**。上游 `semantics(mergeDescendants = true)` 279 处，本地 0。逐处对应关系由 `mergeDescendants` 的位置决定，不许全页扫一遍乱加。

**D. 现阶段不许做的事**：不许为了把 60 变成 847 去批量套模板文案。**文案错了比没有更糟**。类 A 优先做 `accessibilityGroup`，类 C 优先做 `accessibilityLevel`，类 B 才需要文案。

### 14.3 批 8 验收

1. 846 个 `onClick` 分成 A/B/C 三类，三类各有计数，加起来等于 846（对不上就说明漏了）。
2. 类 B 里每一个的上游文案来源给出 `strings.xml` 的 key 名与行号，或写「上游无描述，不加」。
3. `accessibilityGroup(` 从 0 涨到 N，N 每一条有上游 `semantics` 对应行。
4. `accessibilityLevel(` 从 1 涨到 M，含装饰性元素。
5. 三个数（`accessibilityText` / `accessibilityGroup` / `accessibilityLevel`）改前改后各一对，命令与输出都贴。

---

## 十五、八批做完后的收尾验收

### 15.1 汇总表（每批一行，做完填格）

| 批 | 主题 | 开工前实测 | 完工后实测 | 关键命令 | 报告节 |
| --- | --- | --- | --- | --- | --- |
| 1 | 骨架与卡片形态 | `secondaryContainer` 错成 `surfaceContainerHigh`；5 处组标题各带 `margin top 20` | | `git grep -c 'themeCardRadius' -- 'entry/src/main/ets/pages/ThemeSettingsPage.ets'` | |
| 2 | A 块 47 行形态 | 42 已接 / 5 未接 | | `git grep -c 'SettingItem' -- '<上游 themeConfig 目录>'` | |
| 3 | 八个 sheet | 0 个 sheet / 全为展开组 | | `ls entry/src/main/ets/components/theme/` | |
| 4 | 色位 | 上游 53 / 本地 23 键 | | `git grep -ho "themeColor[A-Za-z]*" -- 'entry/src/main/ets' \| sort -u \| wc -l` | |
| 5 | 形状与面板 | 硬编码圆角卡片数 = ? | | `git grep -c 'borderRadius(' -- 'entry/src/main/ets'` | |
| 6 | 模糊与玻璃 | `backdropBlur(` 21 | | `git grep -c 'backdropBlur(' -- 'entry/src/main/ets'` | |
| 7 | 阴影与形变 | `.shadow(` 17 / `@AnimatableExtend` 0 | | `git grep -c '\.shadow(' -- 'entry/src/main/ets'` | |
| 8 | 无障碍 | 60 / 0 / 1（Text/Group/Level） | | 见 14.3 第 5 条 | |

**「开工前实测」列的数字是本文给的，不是你的结果。** 你自己跑一遍，对不上就写「本文写 X，实测 Y」，然后以你跑出来的为准。

### 15.2 全批共用验收

1. `python scripts/parity-rows.py` 合计仍 **1226**。ZIP-THEME 分表 91（写本文时 82/8/1，以你跑的为准）——本批若有改判，逐行列出「从 X 改成 Y，依据 `文件:行号`」。
2. `python scripts/md-check.py docs -r -q` 的相对值不恶化（改前的 FAIL 数记下来，改后不许变多）。
3. 八批的改动里，凡改到 A 块 47 行任一行的，都要回 `docs/parity/ZIP-THEME.md` 更新该行的差异说明列。
4. 主题管理页（上游 `ThemeManageRouteScreen.kt` 101 + `ThemeManageScreen.kt` 331 + `ThemeManageViewModel.kt` 303）与自定义主题页（`CustomThemeContract.kt` 62 + `CustomThemeRouteScreen.kt` 38 + `CustomThemeScreen.kt` 269 + `CustomThemeViewModel.kt` 118）**不在本任务书范围**，属 A12/A6 的目标页，另行开单。本批若碰到它们的入口（`ThemeSettingsPage.ets:600` 与 `:581`），只改入口形态，不进去改内容。

---

## 十六、硬约束（八条，全部可机械检查）

1. **每条断言必须带 `文件:行号`**。写「本地没有 X」必须同时给搜索根、完整命令（含 `2>&1`）、完整输出或明确的 0 命中——见工作区 `错误.txt` 的 E-014 与 `docs/CODE-CONVENTIONS.md` 第十一节。
2. **行号一律现取**。本文所有行号都是 2026-11-22 05:1x 的值，仓库在并发推进。引用前用 `grep -n` 重新取一次；对不上就以你取的为准并写「本文写 X，实测 Y」。
3. **数字必须由命令产出**。禁用「约 / 若干 / 几十处 / 大概」。口径（文件范围、HEAD 还是工作副本、出现次数还是文件数）与数字写在**同一句**里。
4. **不许自己造上游没有的东西**：不加装饰性阴影/分隔线/圆角、不加过渡动画、不加色位、不改上游语义、不给装饰元素编无障碍文案。
5. **改文件按 5.3 的申报制**。名单外文件可改，但要在报告里写「需要动 `<文件>:<行号>`，因为上游 `<行为>` 如此」。唯一要停下来问的情况是：另一个会话正在写同一文件。
6. **上游仓只读**。不做 `git add`/`commit`/`reset`/`checkout`/`stash`，不 push。
7. **不许 push**。本地提交即可。提交用 `git commit -F <文件> -- <路径列表>` 的 pathspec 形式，不夹带并发会话已暂存的文件（工作区 `错误.txt` 的 E-004 记着一次吞掉别人 11 个文件的完整事故）。
8. **注释禁词**：`已修` `未修` `已接` `未接` `待补` `应该` `建议` `这是 bug`。允许的写法举例：「批 1：原先取 `surfaceContainerHigh`，与上游 `ThemeConfigScreen.kt:1244` 的 `secondaryContainer` 不符，已按上游取色。」

---

## 十七、完成态（逐条打勾，没做到就留空）

- [ ] 批 1 的主题预览卡七层与 7.2B 表逐格一致，`secondaryContainer` 那一处有 `git diff`
- [ ] 批 1 的五处组标题 `margin({ top: 20 })` 归零，「显示分隔线」开关能作用到原来手插的 13 处
- [ ] 批 2 的 A 块 47 行逐行核过，8.2 表 12 条每条有处置结论
- [ ] 批 2 交付了「47 行里还有几行形态不同」这个数字
- [ ] 批 3 的八个 sheet 逐个有结论，`NavIconManageSheet` 那 225 行已实现
- [ ] 批 3 的 `LabelColorManageSheet` 归属已查清（属本页 / 属别页，附命令输出）
- [ ] 批 4 的 53 行映射表完整，四值判定无第五种
- [ ] 批 4 补的每个键都有写入点与至少一处消费，旧 23 键一个没删
- [ ] 批 4 更正了 KI-THEME2 的「9 个」与 parity A2 的「9 个」两处过时数字
- [ ] 批 5 硬编码圆角卡片改前改后两个数都有，五个页面拨开关都变直角（截图五张）
- [ ] 批 6 的 21 处 `backdropBlur` 全部登记，玻璃合成只剩一处实现
- [ ] 批 6 渐变模糊至少一处可见，做不到的组件逐条写原因
- [ ] 批 7 的 18 处 `.shadow(` 逐个定案（13 处真实调用 + 3 处 `colors.shadow()` + 1 处注释），保留的每处指向上游 `文件:行号`
- [ ] 批 7 `@AnimatableExtend` 处数 N 给出，N=0 时逐条写明卡点
- [ ] 批 8 的 846 个 `onClick` 分 A/B/C 三类且三类之和等于 846
- [ ] 批 8 的类 B 文案逐条有 `strings.xml` 来源或「上游无描述」
- [ ] `accessibilityGroup` 与 `accessibilityLevel` 改前改后两对数都给出
- [ ] `python scripts/parity-rows.py` 合计仍 1226，`git diff --stat docs/parity/` 的变动逐行说明
- [ ] `python scripts/md-check.py docs -r -q` 的 FAIL 数不多于开工时
- [ ] 报告 `tmp/appearance-impl-report.md` 四块齐全（每批改动前后各 1 行 / 第 0 步复算 / 待办账本 / 构建结果原文 + 日志路径）

---

## 十八、待办账本（上游有、本地没有，本批吃不下的全部挂号）

这一节是**不删项的账本**。每做完一批就把该批没做完的往里加一行，**不许把「没做」写成「不做」从任务书里删掉**。格式固定六列，状态列只许「本批做完」「未做，挂号」「平台无能力」「依赖未落地」。

| 能力 | 上游体量 / 位置 | 本地现状 | 状态 | 依赖 | 备注 |
| --- | --- | --- | --- | --- | --- |
| 导航图标管理 sheet | `NavIconManageSheet.kt` 225 行，10 个自定义图标键 | 完全没有 | 未做，挂号 | 无 | 批 3 第 4 条 |
| 标签颜色管理 sheet | `LabelColorManageSheet.kt` 161 行 | 未查 | 未做，挂号 | 先定归属 | 批 3 第 7 条 |
| 启动器图标切换 | `LauncherIconPickerSheet.kt` 198 行 + `activity-alias` 机制 | 入口在，`onUnavailableAction` | 未做，挂号 | AGC 审核 + 服务开通 | 批 3 第 6 条 |
| Miuix 引擎两条 | `ThemeConfigScreen.kt:199` / `:273` | 无引擎概念 | 平台无能力 | — | ArkUI 只有一套控件体系 |
| 多窗（应用内双栏） | `ThemeConfigScreen.kt:389` | 无界面条目、无双栏壳 | 依赖未落地 | 响应式断点基础 | A19 改判 DEP |
| 作者搜索回退 | `ThemeConfigScreen.kt:425` | 无界面条目 | 依赖未落地 | `BOOKSHELF.md:324` 相关书籍横幅 | A23 改判 DEP |
| 默认封面背景 | `ThemeConfigScreen.kt:416` | 键落盘，无内置默认封面 | 未做，挂号 | 需一张内置封面资源 | 批 2 第 9 条 |
| 封面取色算法 | `QuantizerCelebi` + `Score`（上游 repo 内有源码） | 16×16 均值 + 饱和度 ×1.6 | 未做，挂号 | 无 | 批 2 第 8 条 |
| 主题管理页 | `ThemeManageScreen.kt` 331 + VM 303 + Route 101 | `ThemeManagePage.ets` 存在 | 未做，挂号 | 另开任务书 | 15.2 第 4 条 |
| 自定义主题页 | `CustomThemeScreen.kt` 269 + VM 118 + Contract 62 + Route 38 | `CustomThemePage.ets` 存在 | 未做，挂号 | 另开任务书 | 15.2 第 4 条 |

**账本只加不删。** 一批做完发现分不出人手做的，就往里加一行，不许回头改前面的章节把那条从「要做」改成「不做」。

---

## 十九、如果卡住

| 情形 | 怎么办 |
| --- | --- |
| 行号全对不上 | 以你现取的为准，报告里写「本文写 X，实测 Y」，不要猜 |
| 某个 sheet 的上游布局读不懂 | 读它的 `Preview` 或 `@Preview` 注解，没有就按控件树顺序推，并在报告里注明「布局按控件顺序推定」 |
| 某处 ArkUI 确实没有等价 API | 先在 SDK 声明目录搜（`grep -rn '<关键词>' "$DEVECO/sdk/default/openharmony/ets" "$DEVECO/sdk/default/hms/ets" 2>&1`），把命令与结论贴出来，再判「平台无能力」；**搜不到不许写「应该没有」** |
| 补的色位没人消费 | 撤掉，不要留着当摆设 |
| 设备被别的会话占着 | `bash scripts/emu.sh who` 看持有者，等它释放；不许抢，也不许绕过锁直接发 `hdc` 命令 |
| 构建起不来 | 先看是不是沙箱：hvigor 需要 `danger-full-access`，`hdc` 不需要。强制重编删 `entry/build/default/intermediates/loader_out`、`loader`、`cache` 三目录 |
| 提交吞了别人的暂存 | `git reset --soft HEAD~1` → `git reset -q` → 只 add 自己那批 → 重提交 → 把对方文件重新 `git add`（工作区 `错误.txt` E-004 有完整记录） |
| 改完发现某条本来就已接 | 直接写「本条开工前已接，依据 `文件:行号`」，**不要为了凑进度把它记成本批做的** |

**别人看的是你写下的行号与命令输出，不是你的判断。**
