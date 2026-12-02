# 动效（Motion）实现任务书：5 批

## 性质（先读这段，再看下面）

这是一份**实现任务书**。判断已经做完（见 `N:/HarmonyProjects/tmp/motion-judge.md`，375 行），你只做实现。

事实来自两处：①取证材料 `N:/HarmonyProjects/tmp/motion-evidence.md`（1710 行）；②**我按 HEAD `00c8ac5` 现跑命令重算的数字**。两处冲突时以本任务书为准 —— 取证写作期间工作区在被并发会话持续修改，取证自己声明过这一点。

本任务书里的**所有行号都是快照，不是指针**。你读到的与这里不符时，以你读到的为准，并在提交信息里写明差异。

**⚠️ `pages/Index.ets` 正在被另一个会话持续修改**（写作期间实测 12131 → 12208 → 12214 行）。这份稿里所有 `Index.ets:` 行号都是抓取时刻的快照，**一律按文中给出的 `grep -n` 命令现取**，不要直接跳转。其余文件相对稳定。

### 这一轮只做 5 件事

| 批 | 主题 | 量 | 你能看见的变化 |
| --- | --- | --- | --- |
| 1 | 折叠阈值收口到 `UiTokens` | 19 处 + 1 处 60 | 无（纯换写法） |
| 2 | `duration: 220` 收口到 `DURATION_FADE` | 33 处 | 无（纯换写法） |
| 3 | 两处页面级 Scroll 补回弹 | **2 处** | 书源调试页 / 书源编辑页能下拉回弹 |
| 4 | 设置子页转场（KI-MOTION1） | 35 个分支 | 设置子页有转场 |
| 5 | 共享 settings 组件按压反馈 | 3 个组件 | 设置行按下有底色 |

第 1、2 批用户看不见变化，但它们是**第 3～5 批的前置**：不收口常量，后面三批会继续往代码里写新字面量。**按顺序做，不要跳。**

---

## 一、开工基线（读到就先校一遍）

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log --oneline -1
git status --short | wc -l      # 起草时 9～15 项，全部是并发会话的产物
wc -l entry/src/main/ets/pages/Index.ets            # 起草时 12131，收尾复测 12214（并发会话在改）
wc -l entry/src/main/ets/pages/ProfileSubPages.ets  # 起草时 6628
wc -l entry/src/main/ets/components/UiTokens.ets    # 起草时 65
```

起草时的固定值（**这些不要「顺手更新」，它们是本轮的验收基线**）：

| 项 | 值 |
| --- | --- |
| 本地 HEAD | `00c8ac5`（`chore(parity): 批6 七行改判`） |
| 上游 | `N:/HarmonyProjects/legado-with-MD3` HEAD `bba5c64`，`git status --short` = 0 |
| API 基线 | `build-profile.json5:6` `compatibleSdkVersion "6.0.0(20)"`、`:7` `targetSdkVersion "6.0.0(20)"`、`:8` `runtimeOS "HarmonyOS"` |
| 包名 | `io.legado.harmony`（`AppScope/app.json5:3`） |
| 设备 | `127.0.0.1:5555`（模拟器在线，1280×2832，密度 3.5，视口 365×809vp） |
| 盘面 | `python scripts/parity-rows.py` = 1226 = 已接 1070 / 未接 133 / 不适用 23 / 待定 0 |

工作区那 9～15 项未提交改动**全是别人的**，原样留着，不要 `checkout`、不要 `stash`、不要 `add`。

---

## 二、五条红线（每条都能 grep 验证，违反任一条本轮作废）

### 红线 1：`edgeEffect` 只许改 2 处，多一处都不行

`docs/VALIDATION.md:1589` 写「`edgeEffect(EdgeEffect.Spring` 全仓 97 处」，**这是 2026-11-16 的旧数字，现在是 55**。中间那 42 处的主体是提交 `3db4c1c`（`feat(scroll): 按容器语义分类收回回弹`，2026-11-17）**主动收的**，提交说明原文：

> 甲类 46 处 —— 页面级主滚动，保留 Spring 并显式 `{ alwaysEnabled: false }`。Scroll 的 alwaysEnabled 默认 true (scroll.d.ts:1254)，意味着内容撑不满一屏也照弹，这是用户「有些界面根本就不能下拉还是做了回弹」的直接成因
> 乙类 44 处 —— 浮层内滚动……改 EdgeEffect.None。
> 计数：Spring 97 → 53，None 46，alwaysEnabled: true 6。

如果你按「97 处」去补，会做出两件错事：把 44 处 `None` 改回 `Spring`（用户会重新看到浮层面板被推出去弹回）、把甲类的 `{ alwaysEnabled: false }` 删掉（用户会重新看到「有些界面根本就不能下拉还是做了回弹」）。

**可执行判据**：本轮开工时先记下 `grep -rn 'edgeEffect(EdgeEffect.Spring' entry/src/main/ets --include=*.ets | wc -l`（起草时 **55**）。收工时这个数只能是 **57**。多 1 少 1 都是做错了。

### 红线 2：`springMotion` 不许配 `duration`

SDK 原文，`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts:3416`（`AnimateParam.duration` 的 JSDoc 第 5 条）：

> 5. The **duration** parameter does not take effect when [springMotion]{@link @ohos.curves:curves.springMotion}, [responsiveSpringMotion]{@link @ohos.curves:curves.responsiveSpringMotion}, and [interpolatingSpring]{@link @ohos.curves:curves.interpolatingSpring} are configured for **curve**.

本地现状**已经是对的**：`grep -rn 'animateTo({ curve: curves.springMotion(' --include=*.ets . | wc -l` = **25**，且 `grep -rn 'springMotion' --include=*.ets . | grep 'duration' | grep -v UiTokens.ets` = **0**。**不要动这 25 处，也不要在改别的时顺手给它补 `duration`。**

收工时：`grep -c 'duration.*springMotion\|springMotion.*duration'` 在 `.ets` 里应仍只有 `components/UiTokens.ets:54` 那一条注释。

### 红线 3：`ThemeSettingsPage.ets` 那 18 处**不要补 `curve`**

`pages/ThemeSettingsPage.ets` 19 处 `.transition(...)` 里，18 处是 `{ duration: 220 }`（不带 `curve`），1 处（`:529`）是 `{ duration: 220, curve: Curve.EaseInOut }`。

`AnimateParam.curve` 的默认值写在 `component/common.d.ts:3502`：`@default Curve.EaseInOut`。**所以「不传」与「传 EaseInOut」行为完全相同。** 批 2 只换 `220` → `DURATION_FADE`，**不要顺手给 18 处补 `curve: Curve.EaseInOut`** —— 那会让 diff 从 19 行变成 19 行 × 2 个改动点，却没有行为变化。

### 红线 4：不许把 `UiTokens` 的动效常量改成「新值」

四个常量的值与现场字面量**已经完全一致**，本轮只做接线：

| 常量 | 值 | 现场字面量 | 一致 |
| --- | --- | --- | --- |
| `components/UiTokens.ets:59` `DURATION_FADE` | 220 | `duration: 220` | ✓ |
| `components/UiTokens.ets:61` `DURATION_PAGE_SWITCH` | 300 | `duration: 300` | ✓ |
| `components/UiTokens.ets:63` `HEADER_COLLAPSE_THRESHOLD` | 70 | `offset > 70` | ✓ |
| `components/UiTokens.ets:65` `HEADER_EXPAND_THRESHOLD` | 24 | `offset < 24` | ✓ |

`DURATION_PAGE_SWITCH` 本轮**不接线**（它的消费面是页面转场，属于另一批）。改常量值 = 改行为，超出本轮范围。

### 红线 5：`git add` 只写显式路径，绝不 `git add -A`

工作区里有别人会话的产物。`git add -A` 一次就会把他们的改动混进你的提交。

---

## 三、通用规矩（每批都要守）

1. **一次一批**。每批改完就构建、装包、上机看一眼、单独提交。做不完就停在那一批，不要攒。
2. **不写「已完成」「已对齐上游」「已验证」**。做了什么写什么；只做了一部分就写只做了一部分；探针跑不通就写跑不通。
3. **改文件前先 `file <path>` 看换行符，按原样写回**。本仓 `.ets` 混着 CRLF 与 LF，整份换行符被改会让 `git diff` 变成全文重写。**同一个文件不要混用脚本与编辑器改**（脚本落盘后紧跟的 `edit` 必然报 `FS_STALE_VERSION`）。
4. **每个断言都要有 `文件:行号`**。给不出行号的断言等于没写。
5. **查不到就写「未查到」**，附上你实际执行的命令与输出。不许猜、不许用「应该」「大概」。
6. **不许改 `docs/parity/` 任何一行**。那是盘面表，有独立的改判流程。本轮 5 批全是代码与 `docs/KNOWN-ISSUES.md` / `docs/VALIDATION.md`（批 6 才碰文档，见第四节末尾）。
7. **不许动 `third_party/`**。

---

## 四、批 1：折叠阈值收口到 `UiTokens`（19 处 + 1 处 60）

### 4.1 现状

`grep -rn 'offset > 70' --include=*.ets entry/src/main/ets | wc -l` = **19**，19 行**逐字相同**：

```typescript
const shouldCollapse = offset > 70 ? true : offset < 24 ? false : this.collapsedHeader;
```

19 处逐条（`文件:行`）：

| # | 位置 |
| --- | --- |
| 1 | `pages/AppAiSettingsPage.ets:18` |
| 2 | `pages/AppBackupSettingsPage.ets:103` |
| 3 | `pages/AppCoverSettingsPage.ets:303` |
| 4 | `pages/AppDownloadCacheSettingsPage.ets:140` |
| 5 | `pages/AppLabSettingsPage.ets:36` |
| 6 | `pages/AppPrivacySettingsPage.ets:194` |
| 7 | `pages/AppReadAloudSettingsPage.ets:21` |
| 8 | `pages/AppTranslationSettingsPage.ets:27` |
| 9 | `pages/CustomThemePage.ets:84` |
| 10 | `pages/DiscoverPage.ets:185` |
| 11 | `pages/HomePage.ets:376` |
| 12 | `pages/OpenSourceLicensePage.ets:22` |
| 13 | `pages/OtherSettingsPage.ets:131` |
| 14 | `pages/PrivacyNoticePage.ets:16` |
| 15 | `pages/ProfileSubPages.ets:6171` |
| 16 | `pages/ProfileSubPages.ets:6284` |
| 17 | `pages/SearchPage.ets:174` |
| 18 | `pages/ThemeManagePage.ets:68` |
| 19 | `pages/ThemeSettingsPage.ets:303` |

**第三套口径**：`pages/BookshelfPage.ets:2874` 是

```typescript
const shouldCollapse = Math.abs(this.bookshelfScroller.currentOffset().yOffset) > 60;
```

只有折叠侧、没有展开侧，值也不同（60 vs 70）。

### 4.2 要改什么

**第一步：19 处换成常量。** 每处改成：

```typescript
const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
```

并在文件顶部加 import。19 个文件里**只有 `pages/AppLabSettingsPage.ets:4` 已经有 `UiTokens` 的 import**（`import { ROW_PADDING_H, SECTION_TITLE_BOTTOM, SECTION_TITLE_TOP } from '../components/UiTokens';`），把两个常量追加进它的花括号即可。**其余 18 个文件都要新加一行**：

```typescript
import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
```

**import 路径按文件所在目录判**：19 个文件全在 `entry/src/main/ets/pages/` 下，所以一律是 `'../components/UiTokens'`。**不许照抄 `components/settings/*.ets` 里的 `'../UiTokens'`** —— 那是从 `components/settings/` 往上一级，路径不同。

**第二步：`BookshelfPage.ets:2874` 的 60 —— 先停，问一句。**

这个 60 没有注释解释来历（`:2872` 附近只有「顶部折叠是位移，用弹簧收尾更自然」这句，讲的是动画不是阈值）。它可能是当初为书架单独调的。**改它是行为变化，不是机械动作。** 两种做法：

- **默认做法（推荐）**：保持 60 不动，只在那行上方加一句注释 `// 书架折叠阈值 60，与设置子页的 70 有意不同（未查到当初的定值依据）`，并在提交信息里写清「未对齐 60→70，原因是未查到定值依据」。
- **可选做法**：改成 `HEADER_COLLAPSE_THRESHOLD`（70）。**做之前先在会话里问用户一句**，得到明确同意再改。

两者都合规，**唯一不合规的是「悄悄改成 70 然后不提」**。

### 4.3 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'offset > 70' --include=*.ets . | wc -l              # 必须是 0
grep -rn 'HEADER_COLLAPSE_THRESHOLD' --include=*.ets . | wc -l  # 必须是 20（1 定义 + 19 消费）
grep -rn 'HEADER_EXPAND_THRESHOLD' --include=*.ets . | wc -l    # 必须是 20（1 定义 + 19 消费）
grep -rln 'HEADER_COLLAPSE_THRESHOLD' --include=*.ets . | wc -l # 必须是 20 个文件（UiTokens + 19 页）
```

**上机**：进「设置 → 外观」，上下滚动，折叠头行为与改前完全一致（这一批不该有任何视觉变化，如果有，说明改错了）。

### 4.4 提交说明模板

```
refactor(motion): 折叠阈值收口到 UiTokens（19 处字面量 → 常量）

改了什么：19 个页面里逐字相同的 `offset > 70 ? true : offset < 24 ? false : ...`
换成 HEADER_COLLAPSE_THRESHOLD / HEADER_EXPAND_THRESHOLD，两个常量原本已
定义在 components/UiTokens.ets:63/:65 且值与字面量一致，只是零消费。
18 个文件新加 import，AppLabSettingsPage.ets 复用已有 import。

没改什么：BookshelfPage.ets:2874 的 60 保持不动（未查到当初的定值依据，
改成 70 是行为变化，留给用户决定）。

验证：grep 'offset > 70' = 0；两个常量各 20 处命中（1 定义 + 19 消费）；
上机进外观页滚动，折叠行为与改前一致。
```

---

## 五、批 2：`duration: 220` 收口到 `DURATION_FADE`（33 处）

### 5.1 现状

`grep -rn 'duration: 220' --include=*.ets entry/src/main/ets | wc -l` = **35**。三类：

| 类 | 处数 | 处置 |
| --- | --- | --- |
| JSDoc 注释（`components/UiTokens.ets:58`） | 1 | **不改代码，改注释文字**（见 5.3） |
| `animateTo` 的面板高度动画（`pages/ReaderSettingsPage.ets:1034`） | 1 | **不动**，它是 `animatePanelTo` 的高度补间，不是淡入淡出 |
| `.transition(...)` / `.animation({...})` 里的淡入淡出 | **33** | **换成 `DURATION_FADE`** |

### 5.2 33 处逐条

**`pages/ThemeSettingsPage.ets` 19 处**（全部是 `.transition(TransitionEffect.OPACITY.animation({ duration: 220 }))`，只有 `:529` 带 `curve`）：

`:529` `:665` `:687` `:696` `:764` `:799` `:801` `:804` `:806` `:817` `:827` `:830` `:857` `:871` `:878` `:885` `:896` `:902` `:909`

**其余 14 处**：

| 位置 | 形态 |
| --- | --- |
| `pages/AppBackupSettingsPage.ets:162` | `.transition(TransitionEffect.OPACITY.animation({ duration: 220 }))` |
| `pages/AppLabSettingsPage.ets:70` | 带 `curve: Curve.EaseInOut` |
| `pages/AppPrivacySettingsPage.ets:239` | 带 `curve: Curve.EaseInOut` |
| `pages/AppTranslationSettingsPage.ets:71` | 带 `curve: Curve.EaseInOut` |
| `pages/BookInfoPage.ets:1145` | `.animation({ duration: 220, curve: Curve.EaseInOut })` |
| `pages/Index.ets:3458` | `const fade = TransitionEffect.OPACITY.animation({ duration: 220 });`（`readerRouteTransition` 内） |
| `pages/Index.ets:3492` | `.animation({ duration: 220, curve: Curve.FastOutSlowIn })`（`routeTransition` 的消失支） |
| `pages/ProfileSubPages.ets:1442` | 带 `curve: Curve.EaseInOut` |
| `pages/ProfileSubPages.ets:5242` | 带 `curve: Curve.EaseInOut` |
| `pages/ProfileSubPages.ets:5592` | 带 `curve: Curve.EaseInOut` |
| `pages/SearchPage.ets:406` | 带 `curve: Curve.EaseInOut` |
| `pages/SubscriptionSubPages.ets:153` | 带 `curve: Curve.EaseInOut` |
| `pages/SubscriptionSubPages.ets:169` | 带 `curve: Curve.EaseInOut` |
| `pages/SubscriptionSubPages.ets:314` | 带 `curve: Curve.EaseInOut` |

### 5.3 怎么改

把 `duration: 220` 换成 `duration: DURATION_FADE`，文件顶部加：

```typescript
import { DURATION_FADE } from '../components/UiTokens';
```

涉及 11 个文件（`ThemeSettingsPage` / `AppBackupSettingsPage` / `AppLabSettingsPage` / `AppPrivacySettingsPage` / `AppTranslationSettingsPage` / `BookInfoPage` / `Index` / `ProfileSubPages` / `SearchPage` / `SubscriptionSubPages`）。**`AppLabSettingsPage` 已有 import**（批 1 又加过两个常量），追加 `DURATION_FADE` 即可。**其余 10 个文件**（除 `Index.ets` 外都在 `pages/`）用 `'../components/UiTokens'`；`Index.ets` 也在 `pages/`，同路径。

**`pages/Index.ets:3458` 与 `:3492` 特别注意**：这两处在 `readerRouteTransition()` / `routeTransition()` 里，是**路由转场**不是淡入淡出。值同为 220，语义也确实是「淡入淡出时长」，**可以换**。但换完之后 `routeTransition()` 的 280 仍然是字面量（`DURATION_PAGE_SWITCH` 是 300，对不上），**不要为了「统一」把 280 改成 300 —— 那是行为变化**。

同时改 `components/UiTokens.ets:58` 那条注释：

```typescript
// 改前：/** 淡入淡出时长（全仓 duration: 220 出现 60 次，是绝对主流值，保持不动） */
// 改后：/** 淡入淡出时长（全仓 33 处淡入淡出用它，是绝对主流值） */
```

注意「60 次」是错的（实测 35，其中 33 是淡入淡出），而**接线之后字面量只剩 2 处**（`ReaderSettingsPage.ets:1034` 与这条注释自身），所以注释不能再写「全仓 N 处」。

### 5.4 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'duration: 220' --include=*.ets . | wc -l        # 必须是 2（ReaderSettingsPage:1034 + UiTokens 注释）
grep -rn 'duration: DURATION_FADE' --include=*.ets . | wc -l  # 必须是 33
grep -rn 'DURATION_FADE' --include=*.ets . | wc -l       # 必须是 35（1 定义 + 1 注释 + 33 消费）
```

**上机**：①设置 → 外观，展开任意开关组，淡入淡出观感不变；②书架 → 详情页，进/出转场不变；③订阅页三个子页切换不变。

### 5.5 提交说明模板

```
refactor(motion): duration: 220 收口到 DURATION_FADE（33 处）

改了什么：11 个文件里 33 处淡入淡出 duration: 220 换成 DURATION_FADE
（components/UiTokens.ets:59，值同为 220，原本零消费）。UiTokens.ets:58
注释里的『全仓 60 次』改正为『33 处淡入淡出用它』（60 是错的，实测 35，
其中 33 是淡入淡出、1 处是面板高度动画、1 处是注释自身）。

没改什么：ReaderSettingsPage.ets:1034 的 animateTo 220 不动（面板高度补间，
不是淡入淡出）；ThemeSettingsPage 那 18 处不补 curve（AnimateParam.curve
默认就是 Curve.EaseInOut，见 common.d.ts:3502）；routeTransition 的 280
不改成 DURATION_PAGE_SWITCH(300)（那是行为变化）。

验证：grep 'duration: 220' = 2；'duration: DURATION_FADE' = 33；
上机：外观页展开组、书架进详情页、订阅三子页切换，观感与改前一致。
```

---

## 六、批 3：两处页面级 Scroll 补回弹（只有 2 处）

### 6.1 只有 2 处，不是 22 处也不是 42 处

我扫过两遍，第一遍错了。**第一遍的错法要记住，否则你会重犯**：用「从 `Scroll(` 行起 60 行窗口内找 `edgeEffect`」近似配对，会把大量**早已有** edgeEffect 的容器误判为缺失 —— 因为 Scroll 的闭合大括号与整条修饰链普遍落在开口行 60 行之外。

证据：`pages/AppCoverSettingsPage.ets:334` 开口，`edgeEffect` 在 **`:432`**（相距 98 行）；`pages/AppBackupSettingsPage.ets:120` 开口，`edgeEffect` 在 **`:278`**（相距 158 行）。两个都被 60 行窗口判成了「缺」。

改用真正的括号配对重扫（从容器开口行起累加 `{ } ( )` 直到深度归零，再从闭合行往后吞连续的 `.修饰` 行，含跨行括号）：**容器 139 个，`Scroll` / `Grid` / `WaterFlow` 里没有 `edgeEffect` 的 20 处 —— 横向 11、纵向 9。**

纵向 9 处里，只有 **2 处**是页面级主滚动：

| # | 位置 | 结构证据 |
| --- | --- | --- |
| 1 | `pages/BookSourceDebugPage.ets:176`（闭合 `:238`） | 同级有 `AppTopBar`（`:169`），修饰链 `:239 .width('100%').padding(...)` / `:240 }.width('100%').layoutWeight(1).scrollBar(BarState.Off)`，整条链**无 edgeEffect** |
| 2 | `pages/BookSourceEditPage.ets:382`（闭合 `:396`） | `Tabs` 在 `:381`，Scroll 在 `TabContent()` 内；修饰链 `.width('100%').layoutWeight(1).scrollBar(BarState.Off)`，**无 edgeEffect**；`Tabs` 自身 `:400-402` 只有 `.onChange` / `.layoutWeight(1)` / `.barMode(BarMode.Scrollable)` |

### 6.2 另外 7 处明确不动

| 位置 | 为什么不动 |
| --- | --- |
| `pages/BookSourceDebugPage.ets:249-252` | 详情浮层内 |
| `pages/ChangeSourceSheet.ets:128-134` | `@Component` 条件覆盖浮层 |
| `pages/ReadAloudConfigPanel.ets:136-162` | 在 `ReaderSheetShell`（`panelHeight: '70%'`）内 |
| `pages/ReadAloudConfigPanel.ets:167-195` | 同上 |
| `pages/ReadAloudConfigPanel.ets:200-207` | 同上 |
| `pages/ReadAloudEnginePage.ets:210-235` | `@Builder editorSheet()` 弹出的浮层 |
| `pages/SourceLoginPage.ets:168-183` | `pages/Index.ets` 末尾的「P9 书源登录页：条件覆盖层」（`grep -n "SourceLoginPage({" pages/Index.ets` 现取，写作时 `:12134`） |

这 7 处**连 `edgeEffect` 都没写**，而 `Scroll` 的默认就是 `EdgeEffect.None`（`component/scroll.d.ts:1249`），行为上已等价于 `3db4c1c` 的乙类。**不要给它们补，也不要给它们加 `.edgeEffect(EdgeEffect.None)`** —— 写了等于制造无意义的 diff。

### 6.3 怎么改

两处都在修饰链末尾追加 `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })`：

```typescript
// pages/BookSourceDebugPage.ets:240 附近
}.width('100%').layoutWeight(1).scrollBar(BarState.Off)
  .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })   // 新增

// pages/BookSourceEditPage.ets:396 附近
}.width('100%').layoutWeight(1).scrollBar(BarState.Off)
  .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })   // 新增
```

**为什么必须显式写 `{ alwaysEnabled: false }`**：`component/scroll.d.ts:1254` 写明 `Scroll` 的 `alwaysEnabled` **默认 true** —— 内容不满一屏也照弹。`3db4c1c` 的甲类 46 处全部显式写了 `false`，就是为了这条。只写 `.edgeEffect(EdgeEffect.Spring)` 会让「内容少也弹」，正是用户抱怨过的那个问题。

**`BarState.Off` 那几个修饰的顺序不要动**，只在末尾追加。

### 6.4 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'edgeEffect(EdgeEffect.Spring' --include=*.ets . | wc -l   # 55 → 57
grep -rn 'edgeEffect(EdgeEffect.None' --include=*.ets . | wc -l     # 必须不变（记下开工值）
grep -n 'edgeEffect' pages/BookSourceDebugPage.ets       # 1 处
grep -n 'edgeEffect' pages/BookSourceEditPage.ets        # 1 处
```

**上机**（这两处都是书源相关页面，必须连真书源才看得到内容，但滚动本身不需要）：
1. 进书源管理 → 点任一源进编辑页 → 切到「搜索」tab → 内容不足一屏时**慢速下拉，不应该弹**（`alwaysEnabled: false` 生效）；内容超一屏时滚到顶再下拉，**应该弹**
2. 进书源调试页 → 同样两步
3. 反向验证：随便找一个浮层面板（如朗读配置面板）慢速下拉，**不应该弹** —— 确认你没把浮层内的也改了

### 6.5 提交说明模板

```
feat(motion): 书源调试页与编辑页主滚动补回弹（2 处）

改了什么：BookSourceDebugPage.ets:240 与 BookSourceEditPage.ets:396 两处
页面级 Scroll 的修饰链末尾追加 .edgeEffect(EdgeEffect.Spring,
{ alwaysEnabled: false })。两处原本连 edgeEffect 都没写，而 Scroll 的默认是
EdgeEffect.None（scroll.d.ts:1249），所以内容超出时完全不弹。

为什么只有两处：全仓 Scroll/Grid/WaterFlow 里没有 edgeEffect 的纵向容器共 9 处，
另 7 处都在浮层/弹层（ChangeSourceSheet、ReadAloudConfigPanel×3、
ReadAloudEnginePage、SourceLoginPage、BookSourceDebugPage:249），按 3db4c1c 的
乙类分类应当保持不弹，故不动。

没改什么：edgeEffect(EdgeEffect.None 的处数一模一样（未动任何乙类）；
甲类 46 处的 { alwaysEnabled: false } 未动；BookshelfPage 的 6 处
alwaysEnabled: true 未动；横向 11 处未动。

验证：edgeEffect(EdgeEffect.Spring 55 → 57；
上机：书源编辑页搜素 tab、书源调试页，内容不足一屏慢速下拉不弹、
超一屏滚到顶下拉弹；反向验朗读配置浮层慢速下拉仍不弹。
```

---

## 七、批 4：设置子页转场（KI-MOTION1，35 个分支）

### 7.1 先证伪旧文档的归因

`docs/KNOWN-ISSUES.md:1069` 原文说根因是「子页在 `ProfileSubPages.ets` 内部按 `profileSubpage` 状态用 if 换子树」。**这句话是错的。**

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -c 'profileSubpage' entry/src/main/ets/pages/ProfileSubPages.ets   # 0
wc -l entry/src/main/ets/pages/ProfileSubPages.ets                      # 6628
```

`ProfileSubPages.ets` 里 **`profileSubpage` 零命中**。它只是 15 个 struct 的宿主（`BookSourceManagePage:86` / `ReplaceRulesPage:1015` / `ReplaceRuleEditPage:1562` / `ReplaceRuleGroupSheet:2041` / `TxtTocRulesPage:2313` / `DictionaryRulesPage:2932` / `DictionaryRuleEditPage:3224` / `HighlightTagRulesPage:3394` / `HighlightTagRuleEditPage:3676` / `AllBookmarksPage:3861` / `ReadRecordsPage:4417` / `CacheManagementPage:5823` / `AboutAppPage:6135` / `AppSettingsHomePage:6254` / `AiChatPage:6330`），被 `pages/Index.ets:18-24` import。

### 7.2 真实结构

```bash
grep -n 'this.route === AppRoute.PROFILE_SUBPAGE' entry/src/main/ets/pages/Index.ets
# 9456（导航回退判断组）
# PROFILE_SUBPAGE 渲染分支组（grep -n 现取，写作时 :10519）  ← 要改的是这里
grep -c 'this.profileSubpage ===' entry/src/main/ets/pages/Index.ets   # 42（全文件；其中渲染分支组 35 个）
grep -c '.transition(' entry/src/main/ets/pages/Index.ets   # 全文件；渲染分支组那段是 0
```

`pages/Index.ets` 的 `} else if (this.route === AppRoute.PROFILE_SUBPAGE) {`（写作时 `:10519`）之后，其下第一行起是 **35 个** `if (this.profileSubpage === ProfileRoute.XXX) {` 分支，每个渲染一个整页组件；末尾的 `} else {` 分支渲染 `ReaderSettingsPage`（写作时 `:11392` 起）。这一段 `.transition(` **计数为 0**。

对比：`Index.ets` 的另外 9 个路由分支各挂了一次转场，写法都一样 —— 在子组件的闭合 `)` 之后、`} else if` 之前单独一行：

```typescript
// SEARCH 分支末尾（现成范例，行号现取）
        })
        .transition(this.routeTransition())
        } else if (this.route === AppRoute.PROFILE_SUBPAGE) {
```

9 个挂载点：`grep -n "transition(this.routeTransition())" pages/Index.ets` 出 **8** 行、`grep -n "transition(this.readerRouteTransition())"` 出 **1** 行。

### 7.3 怎么改：35 个分支各挂一次

**每个分支的根容器闭合 `})` 之后，加一行 `.transition(this.routeTransition())`。** 例如第一个分支（写作时 `:10520`）：

```typescript
// 改前
        if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_MANAGE) {
          BookSourceManagePage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            // ...
          })
        } else if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_EDIT) {

// 改后
        if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_MANAGE) {
          BookSourceManagePage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            // ...
          })
          .transition(this.routeTransition())      // ← 新增
        } else if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_EDIT) {
```

**`routeTransition()` 是 `private` 方法**（写作时 `pages/Index.ets:3643`），35 处都在同一个 struct 的 `build()` 里调用，**不需要改成 public**。

**末分支 `else` 也要挂**：那个 `} else {` 里 `ReaderSettingsPage({ ... })` 闭合之后同样加一行。**所以总新增 36 行，不是 35 行**：35 个 `if/else if` + 1 个 `else`。

**`ReaderSettingsPage` 在多处被实例化**（`Index.ets` 里共 4 处），**只改 PROFILE_SUBPAGE 的 `else` 里那一个（写作时 `:11393` 起）**，其余三处不在 PROFILE_SUBPAGE 分支里。

### 7.4 不许做的事

- **不许改 `ProfileSubPages.ets`。** 一个字都不改。那 15 个 struct 的根容器在 `profileSubpage` 变化时是被 `Index.ets` 整体替换的，在它们内部挂 `.transition` 等于挂在会被销毁的组件上。
- **不许给 `Index.ets` 加 key 化外壳。** 「加一层 `if (this.profileSubpage !== this.previousProfileSubpage)` 强制重建」这条路 ArkUI 没有 `key()` 等价物，没上机证据前不许试。
- **不许把 `routeTransition()` 的参数改掉。** 280/220ms 与 40/-60vp 位移是 `docs/VALIDATION.md:1570-1572` 登记过的刻意偏差，改它属于另一批。

### 7.5 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
# 用行号区间判据在接线后会失效（新增 36 行会推高行号），改用全文件计数：
# 判据见下一行
grep -c '.transition(this.routeTransition())' entry/src/main/ets/pages/Index.ets
# 必须是 44（原有 8 处 + 新增 36）；开工值是 8
git diff --stat entry/src/main/ets/pages/Index.ets
# 只该 +36 行、不该 -任何行
git diff entry/src/main/ets/pages/ProfileSubPages.ets
# 必须为空
```

**上机（这一批必须上机，改动全是视觉的）**：
1. 设置 → 点「外观」→ 应该看到新页从右滑入 + 淡入，旧页左移淡出
2. 返回 → 应该看到反向动画
3. 连点两次返回 → **不应出现半透明中间态残留**（这是 `KNOWN-ISSUES.md:1071` 的验收条件）
4. 再进一个子页（如「阅读设置」→ 走的是 `else` 分支的 `ReaderSettingsPage`）→ 同样有转场
5. 进**非设置**页（书架 → 详情页）→ 转场与改前一致，没有变成两次动画

### 7.6 提交说明模板

```
feat(motion): 设置子页补转场，修 KI-MOTION1 的归因错误

改了什么：pages/Index.ets 的 PROFILE_SUBPAGE 分支里，35 个
if (this.profileSubpage === ...) 分支 + 1 个 else 分支的根容器各加一行
.transition(this.routeTransition())，共 +36 行。

为什么改这里而不是 ProfileSubPages.ets：KNOWN-ISSUES.md:1069 的根因是错的。
grep -c 'profileSubpage' ProfileSubPages.ets = 0，换子树完全发生在 Index.ets
（35 个 profileSubpage 分支，该段 .transition 计数原本为 0）。
ProfileSubPages.ets 只是 15 个 struct 的宿主，一字未改。

没改什么：routeTransition() 的 280/220ms 与 40/-60vp 未动（VALIDATION.md:1570-1572
登记过的刻意偏差）；ProfileSubPages.ets 未改；ReaderSettingsPage 的其余 3 处
实例化点（:10046 :10918 :11616）未加转场。

验证：该段 .transition(this.routeTransition()) = 36，全文件 9 → 45；
git diff ProfileSubPages.ets 为空；
上机：设置→外观有滑入淡入、返回有反向、连点两次返回无半透明残留、
阅读设置（走 else 分支）同样有转场、书架→详情页转场与改前一致。
```

---

## 八、批 5：共享 settings 组件按压反馈（3 个组件）

### 8.1 现状

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'clickEffect' --include=*.ets . | wc -l   # 7
grep -rn 'stateStyles' --include=*.ets . | wc -l   # 3（1 真调用 + 2 注释）
grep -rn '\.onClick(' --include=*.ets . | wc -l    # 759
```

`components/settings/` 下 9 个文件逐个统计：

| 文件 | 行数 | `clickEffect` | `stateStyles` | `.onClick(` |
| --- | --- | --- | --- | --- |
| `UiAction.ets` | 117 | 0 | **1**（`:106`） | 1（`:110`） |
| `UiChoice.ets` | 63 | 0 | 0 | 1（`:52`） |
| `UiColorModeRow.ets` | 90 | 0 | 0 | 4 |
| `UiColorSheet.ets` | 213 | 0 | 0 | 3 |
| `UiDropdown.ets` | 103 | 0 | 0 | 1（`:88`） |
| `UiInput.ets` | 123 | 0 | 0 | 3 |
| `UiSection.ets` | 59 | 0 | 0 | 0 |
| `UiSlider.ets` | 72 | 0 | 0 | 0 |
| `UiSwitch.ets` | 80 | 0 | 0 | 1（`:71`） |

**`UiAction` 是现成的范例**（`components/settings/UiAction.ets:104-110`）：

```typescript
      .width('100%')
      .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
      .stateStyles({
        pressed: { .backgroundColor(this.pressedBackground()) },
        normal: { .backgroundColor(Color.Transparent) }
      })
      .onClick(() => this.onSelect());
```

`pressedBackground()` 在 `:48-54`：

```typescript
  private pressedBackground(): string {
    const accent = this.themeColorAccent;
    // 主题色是 #RRGGBB，前面补两位 alpha 变成 #AARRGGBB（ArkUI 八位色值口径）。
    if (accent.length === 7 && accent.charAt(0) === '#') {
      return '#26' + accent.substring(1);
    }
    return this.themeColorSurfaceTertiary;
  }
```

### 8.2 只改 3 个组件，不改 759 处 onClick

| 组件 | 挂在哪一行 | `@StorageProp` 里有没有 `themeColorAccent` |
| --- | --- | --- |
| `components/settings/UiChoice.ets` | `:52` 的 `.onClick(...)` 之前（`:50` 的 `.padding(...)` 之后） | 有（`:17`） |
| `components/settings/UiDropdown.ets` | `:88` 的 `.onClick(...)` 之前（`:87` 的 `.padding(...)` 之后） | 有 |
| `components/settings/UiSwitch.ets` | `:71` 的 `.onClick(...)` 之前（`:70` 的 `.padding(...)` 之后） | 有（`:23`） |

**`UiSwitch` 要注意 `disabled`**：`:74` 有 `.opacity(this.disabled ? 0.38 : 1)`。按下反馈在 `disabled` 时不该出现 —— 但 ArkUI 的 `stateStyles` 会在组件被禁用时自动不触发（`disabled` 与 `enabled(false)` 才受控，`opacity` 不影响）。`UiSwitch` 的禁用是「`applyValue` 里早返回」，**没有设 `enabled(false)`**，所以 `stateStyles` 仍会播。

处理方式：给 `UiSwitch` 的 `stateStyles` 里的 `pressed` 分支加一层判断，或者更简单 —— **沿用 `applyValue` 的语义，把 `pressedBackground()` 在 `disabled` 时返回 `Color.Transparent`**：

```typescript
  private pressedBackground(): string {
    if (this.disabled) {
      return '#00000000';
    }
    const accent = this.themeColorAccent;
    if (accent.length === 7 && accent.charAt(0) === '#') {
      return '#26' + accent.substring(1);
    }
    return this.themeColorSurfaceTertiary;
  }
```

`UiChoice` / `UiDropdown` 没有 `disabled` 概念（看一遍代码就能确认），照抄 `UiAction` 原版即可。**但每个文件都要各自写一份 `pressedBackground()`** —— ArkTS 的 `@Component struct` 不能从别的 struct 继承方法，也没有 `@Styles` 能跨 struct 用（`components/UiSwitchControl.ets:57` 的注释提到过这一点）。

### 8.3 为什么用 `stateStyles` 而不是 `clickEffect`

`components/UiMenu.ets:114-116` 的注释把理由写清楚了：

> 按压反馈用轻缩放而不是换底色：菜单项底色（surface）与可用的「深一档」（surfaceContainer）在深色主题下只差 1 级，肉眼分不出来。scale 取 0.97 而不是 LIGHT 默认的 0.9：菜单项是满宽行，缩 10% 两侧会露出菜单底色。

设置行也是满宽行，缩放会把两侧挤进来。`UiAction` 用底色变化，无几何副作用，是这三类该走的路线。

### 8.4 不许做的事

- **不许给 `UiColorModeRow` / `UiColorSheet` / `UiInput` 加。** 它们的 `onClick` 在内部子元素（色块、输入框、展开按钮）上，不是整行可点，加了会让「点行内任意位置都变色」。留给下一批。
- **不许给 `UiSection` / `UiSlider` 加。** 它们 `.onClick(` 计数为 0，没有可点的东西。
- **不许增删 `.padding(...)` 或 `.width('100%')`。** `stateStyles` 的 `pressed` 换底色要跟 `normal` 的透明底尺寸一致，padding 一改，底色块大小就变，行高会跳。

### 8.5 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -c 'stateStyles' components/settings/UiChoice.ets     # 1
grep -c 'stateStyles' components/settings/UiDropdown.ets   # 1
grep -c 'stateStyles' components/settings/UiSwitch.ets     # 1
grep -c 'pressedBackground' components/settings/UiChoice.ets     # 2（定义 + 调用）
grep -c 'pressedBackground' components/settings/UiDropdown.ets   # 2
grep -c 'pressedBackground' components/settings/UiSwitch.ets     # 2
grep -rn 'clickEffect' --include=*.ets . | wc -l   # 仍 7（本批不加 clickEffect）
```

**上机**：
1. 设置 → 外观 → 点「主题模式」这类 `UiChoice` 行：按住不放应看到底色变深，抬手恢复
2. 设置 → 备份与恢复 → 点任一下拉行（`UiDropdown`）：同上
3. 任一设置子页 → 点开关行（`UiSwitch`）：同上，且**整行都该有反馈**，不只开关那一点
4. 切到白天 / 夜间各看一遍（`#26` + 主题色的效果在两个主题下都要看得见）
5. 找一个 disabled 的开关（如果有），按下去**不该有底色**

### 8.6 提交说明模板

```
feat(motion): 三个共享设置行组件补按压反馈

改了什么：components/settings/ 下的 UiChoice（:52）、UiDropdown（:88）、
UiSwitch（:71）三个整行可点组件各加一份 stateStyles（pressed 换底色、
normal 透明），并各自加一个 pressedBackground() 私有方法（照 UiAction.ets:48-54
的写法，把主题色 #RRGGBB 前补 #26 变成 15% alpha）。UiSwitch 的版本在
disabled 时返回 #00000000。

为什么用底色不用缩放：这三类都是满宽设置行，clickEffect 的缩放会把两侧
内容挤进来（UiMenu.ets:114-116 记过同一件事）。

没改什么：UiColorModeRow / UiColorSheet / UiInput 未动（它们的 onClick 在内部
子元素上，不是整行可点）；UiSection / UiSlider 未动（无 onClick）；
clickEffect 总处数仍为 7。

验证：三个文件 stateStyles 各 1 处、pressedBackground 各 2 处；
上机：主题模式行、备份下拉行、开关行按住均有底色、抬手恢复，
白天/夜间都可见，disabled 开关按下无底色。
```

---

## 九、批 6（最后一批）：文档更正

**这一批只改文档，不动代码。放在最后做，因为要等前 5 批把新数字定下来。**

### 9.1 `docs/KNOWN-ISSUES.md` 动效节（`:1562` 起）

| 行 | 改前 | 改后 |
| --- | --- | --- |
| `:1566` | `tween(` **143 处**、`spring(` **15 处** | **154** / **16** |
| `:1567` | `duration:` 字面量 **82 处** | **77**（批 2 之后写实际值，并在括号里注「已收口 33 处到 `DURATION_FADE`」） |
| `:1567` | 时长 **11 种** + `220(34) 500(21) 300(8) 200(5) 180(2)` + 其余各 1 | **10 种** + `220(35) 500(24) 300(8) 200(2) 180(2) 160(2)` + 其余各 1 |
| `:1567` | 另有 **7 处**跟变量 | **8 处** |
| `:1567` | `curve` 只有 **3 种**：`EaseInOut 25 / EaseOut 5 / FastOutSlowIn 2` | **4 种**：`EaseInOut 23 / EaseOut 5 / FastOutSlowIn 3 / Friction 1` |
| `:1567` | 「**本地没有动效令牌**」 | 「动效令牌已定义在 `components/UiTokens.ets:59-65`（四个常量），批 1/2 已接线；`DURATION_PAGE_SWITCH` 仍未消费」 |
| `:1568` | 220 出现 **34 次**、「**没有常量收口**」 | **35 次**；「已收口到 `DURATION_FADE`，字面量只剩 2 处」 |
| `:1619` | 能力概览表 `82 处 11 种时长` / 「值得，成本小（收口常量）」 | `77 处 10 种` / 「已做 —— 常量收口」 |

### 9.2 `docs/KNOWN-ISSUES.md:1069`–`:1071` KI-MOTION1 三段

| 段 | 改前 | 改后 |
| --- | --- | --- |
| 现象（`:1068`） | 保持 | 改为「r347 后仍瞬切，**批 X 已修**」并注明提交号 |
| 根因（`:1069`） | 「子页在 `ProfileSubPages.ets` 内部按 `profileSubpage` 状态用 if 换子树」 | 「`ProfileSubPages.ets` 的 `profileSubpage` 零命中；换子树在 `pages/Index.ets` 的 PROFILE_SUBPAGE 分支里那 35 个 `profileSubpage` 分支」 |
| 补法（`:1070`） | 「在 `ProfileSubPages.ets` 的每个子页根容器上挂 `.transition(...)`」 | 「在 `pages/Index.ets` 那 36 个分支的根容器上各挂一次 `.transition(this.routeTransition())`（已做）」 |
| 验收（`:1071`） | 保持 | 保持，或改成「已按此验收通过，见提交 X」 |

### 9.3 `docs/VALIDATION.md` 三处

| 行 | 改法 |
| --- | --- |
| `:1589` | `97 处` 后面加一句：「此后 `3db4c1c` 按容器语义主动收窄到 53（现 55），本判据的数字已被该提交取代，不再是当前值」 |
| `:1590` | `6 处` → `7 处` |
| `:1591` | 行号 `HomePage.ets:219` / `BookshelfPage.ets:2595` → `:236` / `:2641` |
| `:1552` | 批 2 描述（`88 处 Scroll` + `Grid 9 处`）后面加注：「被 `3db4c1c` 收窄，现 Spring 55 处」 |
| `:1569` | 偏差第 1 条的「要真做必须改 `ProfileSubPages.ets` 内部十几处 `if`」→ 同 9.2 的根因改法 |

### 9.4 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n '143 处\|82 处\|11 种\|没有常量收口\|本地没有动效令牌' docs/KNOWN-ISSUES.md
# 应只剩历史段落（如有明确标注为旧值）或 0 命中
grep -n 'ProfileSubPages.ets 内部' docs/KNOWN-ISSUES.md docs/VALIDATION.md
# 必须 0 命中
python scripts/parity-rows.py | tail -2
# 必须仍是 1226 = 已接 1070 / 未接 133 / 不适用 23（本批不碰盘面）
```

---

## 十、附一：本轮明确不做的事

| # | 不做的事 | 为什么 |
| --- | --- | --- |
| 1 | 补回弹超出那 2 处 | 红线 1；会推翻 `3db4c1c` |
| 2 | 给 7 处浮层内 Scroll 加 `.edgeEffect(EdgeEffect.None)` | 它们现在不写，`Scroll` 默认就是 `None`，写了等于无意义 diff |
| 3 | 给横向 11 处加回弹 | 上游横向列表没有纵向回弹；`VALIDATION.md:1574` 也记过「横向回弹会露出白边」 |
| 4 | 给 `ThemeSettingsPage` 18 处补 `curve` | 红线 3；默认就是 `EaseInOut` |
| 5 | 把 `routeTransition()` 的 280 改成 `DURATION_PAGE_SWITCH`(300) | 改行为；且 `DURATION_PAGE_SWITCH` 的消费面在页面转场，语义待定 |
| 6 | 改 `BookshelfPage.ets:2874` 的 60 → 70 | 行为变化，未查到定值依据；批 1 只加注释 |
| 7 | 接线 `DURATION_PAGE_SWITCH` | 语义未定（280 与 300 不符），留给令牌层批次 |
| 8 | 改 `ProfileSubPages.ets` 一个字 | 见 7.4 |
| 9 | key 化外壳强制重建 | ArkUI 没有 `key()` 等价物，未上机验证 |
| 10 | 给 `UiColorModeRow` / `UiColorSheet` / `UiInput` 加按压反馈 | 它们的 onClick 在内部子元素上，不是整行可点 |
| 11 | 把 759 处 `onClick` 全补反馈 | 上游只有按钮给反馈；且量太大，不可验收 |
| 12 | 删 `ReaderPageTransitionPolicy.BASE_DURATION_MILLIS`（零消费） | 判断稿 4.5 列为 `KEEP`，死代码归令牌层批次 |
| 13 | 补 3 处 `createAnimator` 的无注释 | 判断稿 5.3 列为 `HOLD`，要作者确认 |
| 14 | 动模糊域 `backdropBlur`（实测 26、文档写 24） | 不属于动效域 |
| 15 | 改 `docs/parity/` 任何一行 | 盘面有独立改判流程 |

---

## 十一、附二：完成判据

- [ ] 批 1 收工：`grep -rn 'offset > 70'` = 0；`HEADER_COLLAPSE_THRESHOLD` 与 `HEADER_EXPAND_THRESHOLD` 各 **20 处**命中（1 定义 + 19 消费）
- [ ] 批 1 收工：`grep -rn 'HEADER_COLLAPSE_THRESHOLD' -l` = **20 个文件**；`BookshelfPage.ets:2874` 的 60 明确处置过（保持 + 注释，或用户同意后改）
- [ ] 批 2 收工：`grep -rn 'duration: 220'` = **2**；`grep -rn 'duration: DURATION_FADE'` = **33**；`DURATION_FADE` 总命中 **35**
- [ ] 批 2 收工：`ThemeSettingsPage.ets` 那 18 处**没有**新增 `curve`（`git diff` 里看不到 `+.*curve: Curve.EaseInOut`）
- [ ] 批 3 收工：`grep -rn 'edgeEffect(EdgeEffect.Spring'` = **57**（开工 55 + 2）；`edgeEffect(EdgeEffect.None` 处数与开工一致
- [ ] 批 3 收工：只有 `BookSourceDebugPage.ets` 与 `BookSourceEditPage.ets` 两个文件出现在 `edgeEffect` 的 diff 里
- [ ] 批 4 收工：`grep -c 'transition(this.routeTransition())' entry/src/main/ets/pages/Index.ets` = **44**（开工 8 + 新增 36）；`transition(this.readerRouteTransition())` 仍 **1**
- [ ] 批 4 收工：`git diff entry/src/main/ets/pages/ProfileSubPages.ets` **为空**
- [ ] 批 4 收工：`git diff --stat Index.ets` 只有 `+`，没有 `-`（除可能的上下文行）
- [ ] 批 5 收工：三个组件 `stateStyles` 各 **1** 处、`pressedBackground` 各 **2** 处；`clickEffect` 全仓仍 **7** 处
- [ ] 批 6 收工：`grep -n 'ProfileSubPages.ets 内部' docs/KNOWN-ISSUES.md docs/VALIDATION.md` = **0 命中**
- [ ] 批 6 收工：`python scripts/parity-rows.py` 仍是 **1226 = 1070 / 133 / 23**
- [ ] 每批都单独提交，提交信息里有「改了什么 / 没改什么 / 验证」，没有「已完成」「已对齐上游」「已验证」
- [ ] 每批的 `git add` 都是显式路径，没有 `git add -A`
- [ ] 每批都构建过（`bash scripts/build-hap.sh` 或 `hvigor.js ... assembleHap`），零 error
- [ ] 每批都装过包、上机看过（批 1、2 是「观感不变」的验证，批 3、4、5 是「变化符合预期」的验证）
- [ ] 收工时的 `edgeEffect(EdgeEffect.Spring` 总数是 **57**，不是 97、不是 55、不是别的

---

## 十二、如果你中途卡住

1. **某个行号对不上** → 用 `grep -n` 现取。本任务书所有行号写于 HEAD `00c8ac5`，工作区在被并发会话改动。**以你读到的为准**，并在提交信息里写明差异。
2. **`grep` 计数与任务书不符** → 先检查是不是命令写错了（漏 `--include=*.ets`、`grep -rn` 少了 `r`、`wc -l` 差最后一行无换行）。确认命令无误就以你的结果为准，并在提交信息里写明「任务书写 X，实测 Y」。
3. **构建报 `00308018 spawn EPERM`** → 需要 `sandbox_permissions: danger-full-access`，只对构建这一步。**`hdc` 不需要** —— `hdc list targets` / `hdc install` / `hdc shell` 在 workspace-write 下都能直接跑。
4. **`scripts/build-hap.sh` 报 `ENOENT ... hvigor.js`** → 改用：

   ```bash
   cd /n/HarmonyProjects/legado-with-md3-harmonyos
   rm -rf entry/build/default/intermediates/loader_out entry/build/default/intermediates/loader entry/build/default/cache
   export JAVA_HOME='/d/Program Files/Huawei/DevEco Studio/jbr'
   export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
   export PATH="$JAVA_HOME/bin:$PATH"
   node 'C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js' --no-daemon --mode module -p product=default -p module=entry@default assembleHap
   ```

   **必须删那三个目录**，否则 `CompileArkTS` 报 UP-TO-DATE 假成功。
5. **截图取不回** → `hdc file recv` 会路径解析错，改用 `hdc shell "base64 /data/local/tmp/x.jpeg" > tmp/x.b64` 再本地解码。
6. **某个能力在本仓查不到** → 写「未查到」并附命令与输出。不许猜一个地方改上去。
7. **不许为了凑数编造**。交一份有 3 条「未查到」的诚实实现，好过交一份全是断言的假实现。

---

## 交付时要说清的四件事

1. **改了什么** —— 每批列文件:行号。
2. **为什么这么改** —— 每处依据（本任务书哪一节 / 哪条红线）。
3. **什么没改** —— 对照第十节那 15 条，逐条说清是「没做」还是「不该做」。
4. **什么没验** —— 没上机的、上机了但没截图的、截图了但没次数型证据的，分开写。