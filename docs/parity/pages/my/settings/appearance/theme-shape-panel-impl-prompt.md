# 形状与面板 · 实现提示词（Sh 判断 → 实现批 1–4）

> 交付对象：实现会话。判断段已由主会话完成，本文件只写「怎么做」，不再讨论「要不要做」。
> 判断结论与本文件冲突时，以本文件为准；本文件与上游源码冲突时，以**上游源码**为准，并把冲突写进交付说明。

## 一、性质与边界

这是**收敛**任务，不是**新增**任务。

本地已经有一层形状令牌（`data/ThemeCardStyle.ets` 12 字段 + `Index.ets` 的 `publishThemeCardStyle()` 广播 11 键 + `components/settings/UiSection.ets` 消费 5 键），设置页 `pages/ThemeSettingsPage.ets` 的控件也齐。缺的是两件事：

1. **阅读域完全不消费这些键**（`pages/Reader*.ets` 十个文件对 8 个形状键合计 0 命中）；
2. **面板外壳是手写的**（12 处 `Stack(Alignment.Bottom)` + 固定百分比高度），而上游是 `AppModalBottomSheet` → 内容驱动高度 + 上限 80%。

**不要做的事（判断段已定，实现段不得自决扩大）**：

| 不做 | 依据 |
| --- | --- |
| 把阅读域 95 处圆角统一成 `themeCardRadius` 一个值 | 上游阅读域 `NormalCard(` 48 处/18 文件**几乎每处显式传不同 `cornerRadius`**（8 / 12 / 14 / 16 / 20 五种，见 `sheet/GlobalThemePage.kt:130/:229`、`sheet/ReaderBookSheet.kt:543/:982`、`sheet/HighlightRuleEditSheet.kt:745/:944`）。统一成一个值 = 偏离上游 |
| 分隔线令牌（`themeDivider*`）接进阅读域 | 上游 `SettingItemDivider(` 全仓 3 处：定义 `ui/widget/components/divider/SettingItemDivider.kt:19`，调用只有 `ui/widget/components/SplicedColumnGroup.kt:144` 与 `:156`。**阅读域 0 处**。本地阅读域 `Divider()` 只有 `pages/ReaderPage.ets` 3 处、无手工 1px 线 —— 现状已与上游一致 |
| `disableSplicedColumnGroupCornerRadius` 作用到阅读域卡片 | 上游 `GlassCard.kt` 的 `BaseCard` **完全不看**这个字段（只 `SplicedColumnGroup.kt` 内生效），且 `SplicedColumnGroup(` 全仓 51 处里阅读域仅 `sheet/AiCastDialogSheet.kt:870` 一处 |
| 面板圆角改走主题形状令牌 | 上游面板圆角来自 `MaterialExpressiveTheme(shapes = Shapes())`（`ui/widget/components/AppModalBottomSheet.kt` 默认分支），是 M3 默认顶部 28dp，**与主题形状令牌无关** |
| 把 12 处手写弹层改造成 `bindSheet` | 改动面远超本任务（阅读器是自绘 Canvas 页，浮层层级与 `bindSheet` 的平台层级会打架）；本任务只统一**外壳参数**，不动挂载方式 |

## 二、起点（动手前必须自己复算一遍）

| 项 | 值 |
| --- | --- |
| 仓库 | `N:\HarmonyProjects\legado-with-md3-harmonyos` |
| 上游参照 | `N:\HarmonyProjects\legado-with-MD3`（只读，不改） |
| 构建 | `cd /n/HarmonyProjects/legado-with-md3-harmonyos && export DEVECO_STUDIO_HOME='/d/Program Files/Huawei/DevEco Studio' && bash scripts/build-hap.sh` |
| 装机验证 | 模拟器 `127.0.0.1:5555`（`bash scripts/emu.sh status` 先探活） |

**动手第一件事**：跑一遍下面的脚本，把数字抄进你的工作记录。这些数字是本文件的基线，跑出来不一样说明起点变了，先停下报告。

```python
# 在仓库根执行：python shape-baseline.py
import os, re, collections
ROOT = "entry/src/main/ets"
SHAPE_KEYS = ["themeCardRadius","themeCardBorderWidth","themeCardBorderColor","themeDividerWidth",
              "themeDividerLength","themeDividerColor","themeContainerBackground","themeItemBackground"]
READER_FILES = ["ReaderPage","ReaderSettingsPage","ReaderMarkingEditor","ReaderSearchPage",
                "ReaderHighlightRuleSheet","ReaderTextProcessingSheet","ReadAloudPlayerPage",
                "ReadAloudConfigPanel","ReaderAloudSettingsPage","ReaderBookmarkEditor"]

def walk():
    for dp, _, fns in os.walk(ROOT):
        for fn in fns:
            if fn.endswith(".ets"):
                yield os.path.join(dp, fn)

print("== A. 八个形状键的消费面 ==")
for k in SHAPE_KEYS:
    files = set(); hits = 0
    for f in walk():
        t = open(f, encoding="utf-8").read()
        c = t.count(k)
        if c: files.add(f); hits += c
    print(f"  {k}: {hits} 处 / {len(files)} 文件")

print("== B. 阅读域十个文件对八个形状键 ==")
tot = 0
for name in READER_FILES:
    f = os.path.join(ROOT, "pages", name + ".ets")
    if not os.path.exists(f): print(f"  {name}: 文件不存在"); continue
    t = open(f, encoding="utf-8").read()
    c = sum(t.count(k) for k in SHAPE_KEYS)
    tot += c
print(f"  合计 = {tot}  （基线应为 0）")

print("== C. 阅读域 borderRadius 数值分布 ==")
vals = collections.Counter()
for name in READER_FILES:
    f = os.path.join(ROOT, "pages", name + ".ets")
    if not os.path.exists(f): continue
    for m in re.finditer(r"borderRadius\((\d+)\)", open(f, encoding="utf-8").read()):
        vals[int(m.group(1))] += 1
for v, c in sorted(vals.items(), key=lambda x: -x[1]):
    print(f"  {v}: {c}")

print("== D. 阅读域固定百分比高度 ==")
for name in READER_FILES:
    f = os.path.join(ROOT, "pages", name + ".ets")
    if not os.path.exists(f): continue
    for i, line in enumerate(open(f, encoding="utf-8"), 1):
        m = re.search(r"\.height\('(\d+)%'", line)
        if m and m.group(1) != "100":
            print(f"  {name}.ets:{i} height {m.group(1)}%")
```

基线（本文件写作时的实测值，**你的复算必须对上**）：

- A（口径：`出现次数 / 文件数`）：`themeCardRadius` 50/12 / `themeCardBorderWidth` 57/10 / `themeCardBorderColor` 66/10 / `themeDividerWidth` 7/2 / `themeDividerLength` 4/2 / `themeDividerColor` 5/2 / `themeContainerBackground` 71/10 / `themeItemBackground` 73/8
- B：阅读域十个文件合计 **0**
- C（口径 `borderRadius(纯数字)`，按次数降序）：12×58、10×29、18×23、8×19、16×18、20×17、4×10、22×8、11×8、24×6、9×6、1×4、2×4、28×3、13×3、14×3、7×2、3×1、26×1、6×1 —— 共 20 档、285 处
- D：非 100% 百分比高度共 **11 处**，行号：`pages/ReaderPage.ets:4792` 62% / `:8659` 52% / `:8849` 76% / `pages/ReaderSettingsPage.ets:3318` 86% / `:3556` 62% / `:3780` 62% / `pages/ReaderHighlightRuleSheet.ets:865` 82% / `:925` 72% / `pages/ReaderTextProcessingSheet.ets:364` 72% / `pages/ReadAloudConfigPanel.ets:219` 70% / `pages/ReaderAloudSettingsPage.ets:235` 80%。另有 `pages/ReaderSettingsPage.ets:3791` 走 `settingsSheetHeight()`（`pages/ReaderSettingsPage.ets:2555` 返回 62%/68%/80%），不在逐行扫描里

> 注意 `ReaderSettingsPage.ets` 的面板高度不在 D 的逐行扫描里，它是 `settingsSheetHeight()` 返回值，要单独看 `pages/ReaderSettingsPage.ets:2555`。

## 三、批次总表

| 批 | 内容 | 改哪些文件 | 前置 | 能不能单独交付 |
| --- | --- | --- | --- | --- |
| 0 | 三条探针：内容自适应高度 / Swiper 页高动画 / 遮罩与抓手可替换性 | 只加探针页，不改生产代码 | 无 | 是（结论就是交付物） |
| 1 | 修令牌解析层的三处语义偏差 | `data/ThemeCardStyle.ets` | 无 | 是（但用户看不到变化） |
| 2 | 阅读域卡片圆角/边框按上游逐处取值接入 | 6 个 `pages/Reader*.ets` | 批 1 | 是（用户可见） |
| 3 | 12 处手写弹层的外壳参数统一 | 9 个 `pages/Reader*.ets` + 新组件 | 无 | 是（用户可见） |
| 4 | 面板高度改成内容驱动 + 80% 上限 | 同批 3 | 批 0 结论、批 3 | 是（用户可见） |
| 5 | 收尾：文档、参数卡、构建、装机 | 文档 | 2/3/4 | 否 |

**批 1 与批 2 可以先做，批 3 与批 4 也可以先做**——两组互不依赖。但批 4 依赖批 3 的外壳组件，批 2 依赖批 1 的解析函数。

---

## 批 0 · 三条探针（先做，结论决定批 4 怎么写）

**为什么必须先探**：`pages/ReaderSettingsPage.ets:2558` 的注释写「本地做不到内容自适应（探针实证：把信息页内容换成两行文字，面板高度不变，仍是固定百分比）」。这条注释是**用 `.height()` 固定值测出来的**，不能证明 ArkUI 做不到内容驱动高度。批 4 的整个做法取决于这个结论，不许凭注释续写。

### 探针 1：`constraintSize` 能不能做「内容驱动 + 上限」

SDK 依据（`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts:17399`）：

```ts
constraintSize(value: ConstraintSizeOptions): T;
```

同文件 `:17384` 的 JSDoc 原文：`constraintSize takes precedence over width and height.` / `Default value: {minWidth: 0, maxWidth: Infinity, minHeight: 0, maxHeight: Infinity}` / `Unit: vp`。

要验的是：**不给 `.height()`，只给 `.constraintSize({ maxHeight: 内容高上限 })`，Column 是否按内容撑高、超过上限才被夹住。**

探针写法（新建一个临时页，验完删掉）：

```ts
@Entry
@Component
struct HeightProbe {
  @State lines: number = 2;

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#66000000')
      Column() {
        ForEach(Array.from({ length: this.lines }, (_, i) => i), (i: number) => {
          Text(`第 ${i + 1} 行内容`).fontSize(14).width('100%').padding(8)
        }, (i: number) => String(i))
      }
      .width('100%')
      // 关键：不写 .height()，只写上限
      .constraintSize({ maxHeight: '80%' })
      .backgroundColor('#1A1B21')
      .borderRadius({ topLeft: 28, topRight: 28 })
    }.width('100%').height('100%')
  }
}
```

**通过判据**（三条都要满足）：

1. `lines = 2` 时面板明显矮（贴内容）；`lines = 30` 时面板停在屏幕 80% 高度、内部若不加 Scroll 会溢出。
2. 用 `onAreaChange` 打印面板实测高度，两个 `lines` 值下高度不同。
3. 面板始终贴底，不因高度变化而浮到中间。

**不通过时**：记下实测现象（截图 + `onAreaChange` 数值），批 4 改成「保留固定百分比但按页签分档 + 补齐 12 处缺档」，并在交付说明里写清不通过的证据。**不许**把「探针 1 没通过」写成「ArkUI 不支持内容自适应」——要写清是哪一步不成立。

### 探针 2：Swiper 切页时的高度过渡

上游是 `rememberPagerAnimatedHeight`（`ui/widget/components/pager/PagerHeight.kt:30`）：每页 `onSizeChanged` 记实测高度 → `derivedStateOf` 按 `currentPage + offsetFraction` 在相邻两页高度间插值 → `animateDpAsState` 用弹簧（`Spring.DampingRatioNoBouncy` / `Spring.StiffnessMedium`）过渡。

ArkUI 等价物要验：

- 每页套一层可测容器，`onAreaChange((_o, n) => { this.pageHeights[i] = Number(n.height) })` 能否拿到**内容**高度（而不是父给的约束高度）；
- `animateTo({ duration: 220, curve: Curve.Friction }, () => { this.panelHeight = target })` 能否驱动 `.height(this.panelHeight)` 平滑变化。

**通过判据**：两页内容高度差 ≥ 100vp 时，切页面板高度平滑过渡而不是瞬跳；日志里两页实测高度确实不同。

### 探针 3：遮罩色与抓手能否统一替换

阅读域现状（实测）：半透明遮罩 **13 种 34 处**，抓手 **8 处两种色**（`themeColorTextTertiary` + `.opacity(0.6)` 两处，字面量 `#C5C6CD` 两处，`rsetHandle` 四处）。

上游：遮罩是平台 scrim（`ModalBottomSheet` 自带，没有业务色），抓手是 `BottomSheetDefaults.DragHandle(color = sheetDragHandleColor)` 且 `sheetDragHandleColor` = `onSurfaceVariant`。

要验的只有一件事：**把 34 处遮罩换成同一个令牌值时，有没有哪一处是「非遮罩语义」被误伤**。做法：把 34 处按「点击关闭的遮罩层 / 面板自身底色 / 卡片临时叠层」分三类，逐类给结论。这一步是**读代码分类**，不用跑设备。

---

## 批 1 · 修令牌解析层的三处语义偏差

改一个文件：`entry/src/main/ets/data/ThemeCardStyle.ets`。

### 偏差 1：`resolveCardCornerRadius` 把两个开关串成一条链

现状（`data/ThemeCardStyle.ets` 内）：

```ts
export function resolveCardCornerRadius(snapshot: ThemeCardStyleSnapshot): number {
  if (snapshot.disableSplicedColumnGroupCornerRadius) { return 0; }
  if (snapshot.overrideBaseCardCornerRadius) { return normalizeCardCornerRadius(snapshot.baseCardCornerRadius); }
  return CARD_RADIUS_DEFAULT;
}
```

上游 `GlassCard.kt` 的 `BaseCard` 只有一行：

```kotlin
val resolvedCornerRadius = if (themeSettings.overrideBaseCardCornerRadius) {
    themeSettings.baseCardCornerRadius.dp
} else { cornerRadius }
```

`disableSplicedColumnGroupCornerRadius` 只出现在 `SplicedColumnGroup.kt:49-70`，**`BaseCard` 完全不看它**。

后果：用户打开「关闭设置分组圆角」，本地**所有卡片**圆角变 0；上游只影响 `SplicedColumnGroup` 那 51 处。

修法：拆成两个函数，语义各自独立。

```ts
/** 分组卡片（SplicedColumnGroup 语义）：关掉分组圆角就直接压 0。 */
export function resolveGroupCornerRadius(snapshot: ThemeCardStyleSnapshot): number {
  if (snapshot.disableSplicedColumnGroupCornerRadius) { return 0; }
  return resolveCardCornerRadius(snapshot, CARD_RADIUS_DEFAULT);
}

/**
 * 普通卡片（上游 GlassCard.kt BaseCard 语义）。
 * @param perCardRadius 调用点自己声明的圆角，对应上游 NormalCard(cornerRadius = N.dp) 的 N。
 *        未打开「覆盖卡片圆角」时原样返回它，打开时被 themeCardRadius 覆盖。
 */
export function resolveCardCornerRadius(snapshot: ThemeCardStyleSnapshot, perCardRadius: number): number {
  if (snapshot.overrideBaseCardCornerRadius) { return normalizeCardCornerRadius(snapshot.baseCardCornerRadius); }
  return perCardRadius;
}
```

**`resolveCardCornerRadius` 的签名变了（多一个必填参数）**，所有现有调用点必须一起改。实测调用点共 3 处：`pages/Index.ets:3717` 的 `AppStorage.setOrCreate('themeCardRadius', resolveCardCornerRadius(snapshot))`、`pages/Index.ets:3718` 的 `resolveCardBorderWidth(snapshot)`，以及 `components/settings/UiSection.ets` 里对 `themeCardRadius` / `themeCardBorderWidth` 两个 `@StorageProp` 的消费（消费的是广播值，不直接调函数，不用改）。

`pages/Index.ets:3717` / `:3718` 这两处广播的是**默认值**（供 `UiSection` 的 `@StorageProp` 默认值兜底用），改法：

```ts
AppStorage.setOrCreate('themeCardRadius', resolveCardCornerRadius(snapshot, CARD_RADIUS_DEFAULT));
AppStorage.setOrCreate('themeCardBorderWidth', resolveCardBorderWidth(snapshot, 0));
```

改完用 `grep -rn "resolveCardCornerRadius\|resolveCardBorderWidth" entry/src/main/ets` 确认没有遗漏。

### 偏差 2：`resolveCardBorderWidth` 不覆盖时返回 0

上游 `BaseCard`：

```kotlin
val resolvedBorder = if (themeSettings.overrideBaseCardBorder) {
    /* 用 baseCardBorderWidth + 配置色 */
} else { border }   // ← 不覆盖时保留调用点自己传的 BorderStroke
```

修法同上，改成带 fallback 的形态：

```ts
export function resolveCardBorderWidth(snapshot: ThemeCardStyleSnapshot, perCardWidth: number): number {
  if (!snapshot.overrideBaseCardBorder) { return perCardWidth; }
  return normalizeCardBorderWidth(snapshot.baseCardBorderWidth);
}
```

阅读域绝大多数卡片**本来就没有边框**，所以 `perCardWidth` 传 `0` 就等价于现状 —— 这一改对阅读域视觉零变化，只是让语义对上游。

### 偏差 3：`resolveCardBorderColor` 的回落色

现状空串回落 `BORDER_FALLBACK_LIGHT = '#6A6D77'` / `BORDER_FALLBACK_DARK = '#92949E'`。上游回落是 `LegadoTheme.colorScheme.outlineVariant`。这两个值是否等于本地 `themeColorOutlineVariant` 的深/浅色值 —— **必须自己查** `pages/Index.ets` 里 `themeColorOutlineVariant` 的赋值来源，对上了就保留，对不上改成读同一个令牌。这一步是核对，不是重写。

### 批 1 完成判据

- `grep -rn "resolveCardCornerRadius\|resolveCardBorderWidth" entry/src/main/ets` 每个调用点都显式传了 per-card 值；
- `bash scripts/build-hap.sh` 通过；
- 装到模拟器，进「设置 → 主题 → 容器设置」，打开/关闭「关闭设置分组圆角」，**除分组卡片外其他卡片圆角不变**（这是与修复前的可见差别）；
- 打开/关闭「覆盖卡片圆角」，卡片圆角跟着滑块变。

---

## 批 2 · 阅读域卡片按上游逐处取值

**这一步不是「统一圆角」，是「把每处圆角换成上游那一处的值」。**

### 判据（唯一）

对阅读域每一处 `.borderRadius(N)`（口径：与 `backgroundColor(...)` 写在同一个组件上的那些，基线 95 处）：

1. **先在本地找到这处卡片的上游对应物**。找法：看本地这处卡片里出现的文案 / 图标 / 交互，去上游 `ui/book/read/` 里搜同一文案或同一 composable 名。
2. **上游那处是 `NormalCard(...)` 或 `GlassCard(...)`** → 读它显式传的 `cornerRadius`；没显式传就用 `MiuixCardDefaults.CornerRadius`（外部库常量，仓库内无定义，**记下「未定义」这个事实**，不要猜数值）。
3. **上游那处不是 `NormalCard`/`GlassCard`**（是 `IconButton`、`Surface`、裸 `RoundedCornerShape`、`Box`）→ 读它自己的 `RoundedCornerShape(N.dp)` 或 `shape = ...`。
4. **本地找不到上游对应物**（本地自造的卡片）→ **不改**，在代码注释里写 `// 上游无对应物：<说明>`。

改完后的写法：

```ts
@StorageProp('themeCardRadius') themeCardRadius: number = 16;
// 上游 sheet/GlobalThemePage.kt:130 NormalCard(cornerRadius = 12.dp)
.borderRadius(resolveCardCornerRadius(this.themeCardStyleSnapshot(), 12))
```

> **不要**给每个 struct 都加一份 `@StorageProp`。`resolveCardCornerRadius` 需要的是完整快照，不是单个数字。做法：在 `data/ThemeCardStyle.ets` 里加一个 `export function readCardStyleSnapshot(): ThemeCardStyleSnapshot`，从 `AppStorage` 读那 12 个字段拼快照（`Index.ets` 的 `publishThemeCardStyle()` 已经把 11 个键写进 `AppStorage`，缺的那个是 `containerOpacity`，确认它有没有被广播，没有就一起补）。

### 阅读域已知的上游圆角取值（起点，不是全部）

| 上游文件:行号 | 值 | 用途 |
| --- | --- | --- |
| `ui/book/read/MarkingSelectionMenu.kt:277` | 16dp | 划词菜单 |
| `ui/book/read/TextActionSelectionMenu.kt:177`/`:222`/`:290` | 12dp | 文本操作菜单 |
| `ui/book/read/sheet/AiCastDialogSheet.kt:969`/`:1066` | 20dp | AI 角色对话框 |
| `ui/book/read/sheet/AiCastDialogSheet.kt:1225` | 16dp | 同上 |
| `ui/book/read/sheet/GlobalThemePage.kt:130`/`:150`/`:418`/`:452` | 12dp | 主题页卡片 |
| `ui/book/read/sheet/GlobalThemePage.kt:229`/`:327`/`:384`/`:514` | 8dp | 主题页小卡片 |
| `ui/book/read/sheet/HighlightRuleEditSheet.kt:745`/`:767` | 8dp | 高亮规则 |
| `ui/book/read/sheet/HighlightRuleEditSheet.kt:944` | 16dp | 高亮规则 |
| `ui/book/read/sheet/ReaderBookSheet.kt:543` | 14dp | 书籍面板 |
| `ui/book/read/sheet/ReaderBookSheet.kt:860`/`:912`/`:1250`/`:1369` | 12dp | 书籍面板 |
| `ui/book/read/sheet/ReaderBookSheet.kt:982` | 8dp | 书籍面板 |
| `ui/book/read/sheet/TextSelectMenuConfigSheet.kt:186`/`:240` | 12dp | 文本菜单配置 |
| `ui/book/read/sheet/TextSelectMenuConfigSheet.kt:390` | 8dp | 同上 |
| `ui/book/read/sheet/ThemeListContent.kt:611`/`:798` | 8dp | 主题列表 |
| `ui/book/read/sheet/TypographyPage.kt:190` | 12dp | 排版页 |
| `ui/book/read/sheet/TypographyTabs.kt:170` | 12dp | 排版页签 |
| `ui/book/read/sheet/ReaderAudioDownloadSheet.kt:318` | 12dp | 音频下载 |

**本地读数与上表对不上的那些（`10` / `18` / `22` / `9` / `13` / `11` / `7` / `6` / `4` / `3` / `2` / `1` / `24` / `26` / `28`）**：`24`/`26`/`28` 多在弹层容器上（归批 3），其余要么有上游依据、要么是本地自造。逐处判定，**不许批量替换**。

### 批 2 完成判据

- 95 处逐处有归属：`改` / `保持（有上游依据）` / `保持（上游无对应物）`，三类计数相加 = 95；
- 交付说明里给一张表，每行 `本地文件:行号 | 上游文件:行号 | 原值 → 新值 | 依据`；
- 构建通过；装模拟器，打开「覆盖卡片圆角」拉到 0 和 40，阅读设置面板里所有卡片圆角跟着变；关掉开关，恢复各自原值。

## 批 3 · 12 处手写弹层的外壳参数统一

### 现状（实测，全部原文已核）

| # | 位置 | 宽 | 高 | 顶部圆角 | 底色 | 遮罩 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `pages/ReaderPage.ets:4792` | 100% | 62% | 24 | `#D91A1B21` | `#99000000` (`:4761`) |
| 2 | `pages/ReaderPage.ets:8659` | 100% | 52% | 26 | `themeColorSurfaceSecondary` | `#88000000` (`:8668`) |
| 3 | `pages/ReaderPage.ets:8849` | 92% | 76% | 22 | — | — |
| 4 | `pages/ReaderPage.ets:8926` | 86% | 内容 | 20 | — | — |
| 5 | `pages/ReaderSettingsPage.ets:3556` | 100% | 62% | 24 | `#D91A1B21` | — |
| 6 | `pages/ReaderSettingsPage.ets:3780` | 100% | 62% | 24 | `#D91A1B21` | `#88000000` (`:3788`) |
| 7 | `pages/ReaderSettingsPage.ets:3791` | `settingsSheetWidth()` | `settingsSheetHeight()` | 22 | `themeColorSurfaceTertiary` | `#88000000` (`:3788`) |
| 8 | `pages/ReaderSettingsPage.ets:3318` | 88% | 86% | 22 | `#F21A1B21` | — |
| 9 | `pages/ReaderHighlightRuleSheet.ets:865` | 100% | 82% | 24 | `themeAppBackground`/`#121212`/`themeColorSurfaceElevated` | — |
| 10 | `pages/ReaderHighlightRuleSheet.ets:925` | 90% | 72% | — | — | — |
| 11 | `pages/ReaderTextProcessingSheet.ets:364` | 100% | 72% | 24 | `themeColorSurfaceSecondary` | `#99000000` (`:369`) |
| 12 | `pages/ReadAloudConfigPanel.ets:219` | 100% | 70% | 28 | `glassColor(surfacePrimary, 0.82)` + `backdropBlur(30)` | — |
| 13 | `pages/ReaderAloudSettingsPage.ets:235` | 100% | 80% | 28 | `glassColor(surfacePrimary, 0.78)` + `backdropBlur(30)` | — |
| 14 | `pages/ReadAloudPlayerPage.ets:514` | 100% | 内容 | 20 | 深色 `#1C1D22` / surface | `#99000000` (`:504`) |
| 15 | `pages/ReaderMarkingEditor.ets:428` | — | `layoutWeight(1)` | — | — | — |

> 表中 15 行，去掉 3 行非底部弹层（#3 #4 #8 是居中卡片不是贴底弹层），真弹层 12 处，与基线 D 的 11 处百分比高度 + 1 处 `settingsSheetHeight()` 对上。

### 上游口径（`ui/widget/components/AppModalBottomSheet.kt` 默认分支，原文）

- 容器色 `sheetContainerColor`、内容色 `sheetContentColor`、抓手色 `sheetDragHandleColor`；
- 内容内边距：`contentPaddingEnabled` 为真时 `padding(start = 16.dp, end = 16.dp, bottom = 16.dp)`；
- 高度：`heightIn(max = 容器高 * 0.8f)`；
- 圆角：`MaterialExpressiveTheme(..., shapes = Shapes())` → M3 默认顶部 extraLarge（**28dp**），全仓同一个值；
- 抓手：`BottomSheetDefaults.DragHandle(color = sheetDragHandleColor)`，尺寸由平台定。

### 做法

**新建一个外壳组件**，比如 `entry/src/main/ets/components/ReaderSheetShell.ets`：

```ts
@Component
export struct ReaderSheetShell {
  /** 面板宽度，默认贴满；上游 contentPaddingEnabled 时内容左右各留 16vp。 */
  @Prop panelWidth: string = '100%';
  /** 面板高度。批 4 之前传百分比；批 4 之后由内容驱动，传 'auto' 时不设 height。 */
  @Prop panelHeight: string = '70%';
  /** 遮罩色。默认对齐上游 scrim；传空串表示不画遮罩。 */
  @Prop scrimColor: string = '#66000000';
  @Prop onDismiss: () => void = () => {};
  /** 面板底色。默认 themeColorSurfaceTertiary（对齐 surfaceContainer）。 */
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1A1B21';
  @StorageProp('rsetHandle') rsetHandle: string = '#6A6D77';
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {}

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.scrimColor.length > 0) {
        Column().width('100%').height('100%').backgroundColor(this.scrimColor)
          .onClick(() => this.onDismiss())
      }
      Column() {
        // 抓手：对齐上游 BottomSheetDefaults.DragHandle，32x4 圆角 2
        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(2)
          .margin({ top: 10, bottom: 14 })
        this.content()
      }
      .width(this.panelWidth)
      .height(this.panelHeight === 'auto' ? undefined : this.panelHeight)
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius({ topLeft: 28, topRight: 28 })
      .alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%')
  }
}
```

### 必须逐条对齐的五个参数

| 参数 | 上游值 | 依据 |
| --- | --- | --- |
| 顶部圆角 | **28** | `AppModalBottomSheet.kt` 的 `Shapes()` → M3 extraLarge；本地 12 处现值 20/22/24/26/28 五种，全部改 28 |
| 抓手宽高 | 32×4，圆角 2 | 上游由 `BottomSheetDefaults.DragHandle` 平台定；本地 8 处现值 32×4 **圆角 4**（`ReaderPage.ets:4764`、`:8591`、`ReaderSettingsPage.ets:774`/`:2573`/`:3480`/`:3686`、`ReadAloudConfigPanel.ets:121`、`ReaderAloudSettingsPage.ets:76`）。**圆角 2 还是 4 需要对着上游截图量**，量不出来就保持本地现值并在交付说明里写明「未取证」 |
| 抓手色 | `onSurfaceVariant` | 本地三种：`themeColorTextTertiary` + `.opacity(0.6)`（两处）、字面量 `#C5C6CD`（两处）、`rsetHandle`（四处）。统一到 `rsetHandle`（= `themeColorTextTertiary`），**去掉 `.opacity(0.6)`**，`#C5C6CD` 改 `rsetHandle` |
| 内容内边距 | `start/end 16, bottom 16` | 本地各面板自己写 `padding(18)` / `padding({left:16,right:16,...})` 不一。统一成外壳给 `padding({ left: 16, right: 16, bottom: 16 })`，各面板内部的 padding 相应去掉，**不要两处都留** |
| 遮罩 | 平台 scrim，业务不设色 | 本地 13 种 34 处。**只改「点击关闭的整屏遮罩层」这一类**，统一成 `#66000000`；面板自身底色与卡片临时叠层不动（探针 3 的分类结论） |

### 明确不做

- **不把 12 处改造成 `bindSheet`**。理由是层级：阅读页是自绘 Canvas + 自绘浮层，`bindSheet` 是页面级平台浮层，两者叠一起时返回手势、下拉关闭、遮挡顺序都要重做，超出本任务。
- **不动 `pages/ReaderMarkingEditor.ets:428` 的 `layoutWeight(1)`** —— 它本来就不固定高度，是唯一已经内容驱动的一处。
- **不动 `pages/ReadAloudConfigPanel.ets` 与 `pages/ReaderAloudSettingsPage.ets` 的 `glassColor(...)` + `backdropBlur(30)`** —— 这两个面板的玻璃底与模糊是上游朗读域本来就有的（`GlassCard` 的 `alpha` + 平台 blur），不是本次要收的东西。只改它们的圆角（28 已经对了）与抓手。

### 批 3 完成判据

- 12 处顶部圆角全部 28；
- 抓手 8 处同一色同一尺寸，无 `.opacity(0.6)`；
- 遮罩「点击关闭」类全部同一色；
- 构建通过；装模拟器逐个打开这 12 个面板截图，圆角与抓手一致。

---

## 批 4 · 面板高度改成内容驱动 + 80% 上限

**前置：批 0 探针 1 与探针 2 都通过。任何一条不通过，本批改成「保留固定百分比但补齐缺档」，并在交付说明里写清不通过的证据。**

### 上游机制（原文，照这个实现）

`AppModalBottomSheet.kt` 默认分支：

```kotlin
val maxHeight = with(density) {
    val containerHeight = LocalWindowInfo.current.containerSize.height.toDp()
    containerHeight * 0.8f
}
// 内容 Column:
.fillMaxWidth()
// contentPaddingEnabled 时 padding(start=16, end=16, bottom=16)
.heightIn(max = maxHeight)
// animateContentSize 时 .animateContentSize()
```

`PagerHeight.kt:30` 的 `rememberPagerAnimatedHeight`：每页 `onSizeChanged` 记实测高度 → 按 `currentPage + currentPageOffsetFraction` 在相邻两页高度间线性插值 → `animateDpAsState` 弹簧（`DampingRatioNoBouncy` / `StiffnessMedium`）。源码注释说明为什么用弹簧：**快速滑过「高-低-高」页时线性插值目标会剧烈跳动**。

### ArkUI 实现要点

1. **面板 Column 不写 `.height()`，只写 `.constraintSize({ maxHeight: '80%' })`**（探针 1 已验通过才这么写）。
2. **面板内部的内容区用 `Scroll` 包住**（内容超过 80% 时内部滚动），并把 `layoutWeight(1)` 去掉 —— 内容驱动时 `layoutWeight` 会把剩余空间吃掉，高度就不再是内容高度。
3. **Swiper 页高测量**：每页根容器加 `.onAreaChange((_old, now) => { this.pageHeights[i] = Number(now.height) })`；切页时用 `animateTo({ duration: 220, curve: Curve.Friction }, () => { this.animatedHeight = this.pageHeights[next] })` 驱动外壳的 `.height(this.animatedHeight)`。
4. **首次进入**：`pageHeights` 还没测到值时，先用 `constraintSize` 的内容驱动兜住，测到后再切到动画高度。**不要**给一个假初始值。
5. **`settingsSheetHeight()` 与 `settingsSheetWidth()` 两个函数**：批 4 之后 `settingsSheetHeight()` 应当被删除（高度不再由它决定）；`settingsSheetWidth()` 保留（宽度上游是 `contentPaddingEnabled` 决定的内边距，不是宽度百分比，本地 `===3 -> 100%` 那档要对照上游确认是哪个面板）。**删函数之前先确认没有别的调用点**。

### 阅读设置面板（`pages/ReaderSettingsPage.ets`）的额外注意

这是唯一一个内部有 Swiper（`:820`，两页 `globalSettingsPage()` + `menuSettingsContent()`）的面板，也正是上游 `rememberPagerAnimatedHeight` 的场景。另外两个页签（`selectedSettingsTab === 2` 信息页、`=== 3` 更多）不是 Swiper 页，各自内容驱动即可。

**注意 `:2560` 的现有分档**：`>=2 -> 80%` / `===0 -> 62%` / else `68%`。批 4 之后这三个数字全部作废。

### 批 4 完成判据

- 阅读设置面板：切「全局 ↔ 菜单」两页，高度随内容平滑变化；内容多的页不超过屏幕 80%；内容少的页明显矮；
- 信息页（`=== 2`）内容只有两行时面板明显矮 —— **这一条正是旧注释说做不到的那一条，必须截图证明现在做得到**；
- 其余 11 个面板逐个打开，无内容被截断、无空白过多；
- 构建通过 + 装机。

## 批 5 · 收尾

1. **参数卡**：把本批用到的每个数值（圆角 28 / 抓手 32×4 / 内边距 16 / 高度上限 80% / 动画 220ms）连同上游 `文件:行号` 写进一张表，放在交付说明里。
2. **文档**：`docs/KNOWN-ISSUES.md:1316` 的 KI-THEME4（状态「**未修**」）与 `docs/KNOWN-ISSUES.md:1447` 那句「还没测过用 `bindSheet` 的 `detents` 或 `SheetSize.FIT_CONTENT` 能不能做到」——批 4 做完后这两处要按实际结论改写，**不要只说「已修」**，要说清用的是 `constraintSize` 还是 `FIT_CONTENT`、以及为什么。
3. **删掉过期注释**：`pages/ReaderSettingsPage.ets:2556-2559` 与 `:830-832` 那两段「本地做不到内容自适应」的注释，批 4 做完后它们就是错的。
4. **`docs/CURRENT.md`** 更新 revision、证据、下一原子动作。
5. **构建 + 装机**，截图存档。

---

## 四、硬约束

1. **不许自造控件**。上游阅读域没有的形状设置项一个都不加。用户截图那张表里的「19 处文件重命名 / 5 个弹层高度硬编码」是盘点口径，不是要求你把它们全改成令牌 —— 每处都要有上游依据。
2. **参数不靠记忆靠重取**。本文件里的行号是**写作时**的定位起点，会漂。每批开工先用 `grep -n` 现取一遍再动手。
3. **不要一次改超过 2 个文件再构建**。阅读域这 6 个文件都是几千行的巨型文件（`ReaderPage.ets` 九千多行），一次改太多，构建报错时定位成本极高。
4. **同一文件不要混用脚本与编辑器**（会报 `file changed since it was read`）。定位片段只取一到两行，大段替换用整份写入；脚本整份重写必须沿用原换行符。
5. **`ReaderPage.ets` 的 `build()` 有三处**（`:7826` 主阅读页 / `:9228` / `:9274`），改之前先确认改的是哪一处。
6. **`@BuilderParam` 必须箭头包一层**：`() => { this.xxx() }`，直接传方法引用会把 builder 的 `this` 重绑。先例注释在 `pages/ProfileSubPages.ets:4761` 与 `:5918`。
7. **不做浅色专项验收**（`AGENTS.md` 已明确）。但深色主路径必须逐个面板看过。
8. **每次交付说清四件事**：改了什么、为什么改、什么没改、什么没验。

---

## 五、完成态（逐条可验）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 1 | 阅读域十个文件对 8 个形状键命中数 > 0 | 跑基线脚本 B 段 |
| 2 | 95 处卡片逐处有归属，三类计数 = 95 | 交付说明的表 |
| 3 | 打开「关闭设置分组圆角」，非分组卡片圆角不变 | 模拟器实操 |
| 4 | 打开「覆盖卡片圆角」拉 0 / 40，阅读设置面板卡片跟着变 | 模拟器实操 |
| 5 | 12 处弹层顶部圆角全部 28 | `grep -n "topLeft: 2[0-9]" pages/Reader*.ets` 只剩 28 |
| 6 | 抓手 8 处同色同尺寸，无 `.opacity(0.6)` | `grep -n "opacity(0.6)" pages/Reader*.ets` 无抓手相关 |
| 7 | 面板高度内容驱动，信息页两行内容时明显矮 | 截图 |
| 8 | 切页高度平滑过渡 | 录屏或逐帧截图 |
| 9 | 构建通过 | `bash scripts/build-hap.sh` 无 ERROR |
| 10 | 装机可启动、12 个面板逐个打开无异常 | 模拟器 |
| 11 | 过期注释已删、KI-THEME4 已按实际改写 | 读文件 |

---

## 六、中途卡住怎么办

| 卡点 | 处理 |
| --- | --- |
| 探针 1 不通过（`constraintSize` 不按内容撑高） | 记下 `onAreaChange` 实测数值与截图，批 4 改成「保留百分比 + 补齐缺档」，交付说明写明不通过的具体现象。**不许**写成「ArkUI 不支持」 |
| 探针 2 不通过（Swiper 页高测不到内容高） | 同上，改成「切页时保留固定高度、只做 200ms 过渡」，并在文档里说明拿不到内容高度 |
| 某处卡片找不到上游对应物 | 不改，代码注释写 `// 上游无对应物：<检索证据>`，交付说明里列出全部这类条目 |
| `MiuixCardDefaults.CornerRadius` 数值查不到 | 记「外部库常量，仓库内无定义」，该处不改，交付说明写明 |
| 抓手圆角 2 还是 4 量不出来 | 保持本地现值 4，交付说明写明「未取证」 |
| 构建报错定位不到 | 一次只回退一个文件，二分定位；不要整批回退 |
| 阅读域某个文件改动后行号全漂 | 重跑 `grep -n` 现取，不要用本文件的旧行号 |

---

## 七、能不能和在线书源并行推进

**结论：能，但有三条硬边界。**

| 边界 | 说明 |
| --- | --- |
| 文件集基本不重叠 | 形状批改 `pages/Reader*.ets`（9 个）+ `data/ThemeCardStyle.ets` + `components/ReaderSheetShell.ets`（新建）+ `pages/ThemeSettingsPage.ets`。书源侧当前工作区未提交改动是 `EntryAbility.ets` / `Index.ets` / `ProfileSubPages.ets` / `main_pages.json` / `P4ProbePage.ets` / `rawfile/p4-904-sources.json` —— **唯一交集是 `Index.ets`**，形状批只有一种情况要碰它：`publishThemeCardStyle()` 若缺 `containerOpacity` 广播需要补一行。**约定：形状批要改 `Index.ets` 之前先说一声，书源侧改 `Index.ets` 之前也说一声。** |
| 构建目录共享，必须串行 | 两个会话同时 `bash scripts/build-hap.sh` 会互相踩 `build/` 与 `.hvigor` 缓存，症状是莫名其妙的 `ENOENT` / 增量产物错乱。**约定：谁要构建，先在对话里说一声，构建完再说一声。** |
| 模拟器只有一个 | `127.0.0.1:5555` 同时只能装一个 HAP，两边互相覆盖。**约定：装机验证也串行。** |

**建议排法**：形状批先做批 0 探针（不构建、不装机，只读代码 + 一个临时页，冲突面为零），书源侧同时推进；探针结论出来后再约构建窗口。

---

## 八、本文件没查到 / 需要实现方自己补的

| 项 | 状态 |
| --- | --- |
| `MiuixCardDefaults.CornerRadius` 的具体数值 | 仓库内无定义（`GlassCard.kt:23` 是外部库 import），**未查到** |
| 上游抓手圆角是 2 还是 4 | 源码在平台侧，**未查到**，需要对着上游 App 截图量 |
| 上游 scrim 的具体色值 | 平台默认，源码里没有业务色，**未查到**；本地统一成 `#66000000` 是取值建议不是取证结论 |
| 阅读域 95 处卡片与上游 48 处 `NormalCard` 的逐处映射 | **未做**，这是批 2 的工作量主体 |
| `themeColorOutlineVariant` 深/浅色值是否等于上游 `outlineVariant` | **未核对**，批 1 偏差 3 要做 |
| `containerOpacity` 是否已进 `AppStorage` | **未核对**（`publishThemeCardStyle()` 广播的是 11 键，快照是 12 字段），批 1 要做 |
| `settingsSheetWidth()` 的 `===3 -> 100%` 对应上游哪个面板 | **未核对** |

---

## 附：判断段结论摘要（供实现时对齐意图）

- **该做**：①修令牌解析层的三处语义偏差（这是真 bug，用户打开「关闭设置分组圆角」会误伤所有卡片）②阅读域卡片按上游逐处取值（不是统一值）③12 处弹层外壳参数统一（圆角 28 / 抓手 / 遮罩 / 内边距）④面板高度内容驱动。
- **不该做**：把阅读域圆角统一成一个值、分隔线令牌接阅读域、`disableSplicedColumnGroupCornerRadius` 作用到卡片、面板圆角走主题令牌、12 处改造成 `bindSheet`。
- **最容易被误判为「已对齐」的地方**：本地圆角散值看起来「乱」，但上游阅读域本来就是 8/12/14/16/20 五种散值逐处指定 —— 本地真正的问题是**多出 10/18/22/9/13/11/7/6 这些上游没有的值**，以及**没有「覆盖卡片圆角」这条通路**。
