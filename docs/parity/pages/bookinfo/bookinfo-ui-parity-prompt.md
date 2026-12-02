# 【实现任务】书籍详情页与全局菜单、开关、边缘到边缘还原上游

## 性质

这是一份**实现任务书**，判断段已经做完，结论写在各批正文里，不要重新判断、不要重新取证。

范围只有一件事：把用户指出的五处 UI 差距按上游源码还原。用户原话（2026-11-15）逐条列了五个问题：

1. 详情页中间动作卡片区，本地多出一张「禁用阅读记录」卡。
2. 右上角三个按钮里，**编辑按钮的 UI 与上游不一致**；点开后上游是**另开一个整页**，本地是一个浮窗。
3. 三个点点开的浮窗**选项比上游少很多**；而且「其他很多界面」的浮窗都和上游样式不一样 —— 本地像原生控件、完全没重绘过，上游是「稍微浅色一点的背景，每个选项是一个深色的独立卡片，文字左对齐，有些启用了的卡片右边带一个勾」。
4. **所有开关按钮**的样式和上游不一样，看着像原生的。
5. 上游很多界面的 UI 会**延展到状态栏**，本地很多没有，包括详情页。

第 3、4 条不是「详情页的事」，是**全局组件的事**：本地全仓 42 处 `bindMenu` 调用、35 处 `Toggle` 用的都是系统原生控件，没有一处自绘。所以本任务先把两个组件建起来（批 1、批 2），再做全局几何（批 3），然后才是详情页（批 4）与编辑页（批 5），最后把组件推到其余页面（批 6）。

## 起点

- 仓库 `N:\HarmonyProjects\legado-with-md3-harmonyos`，HEAD `eaad7e4`，`## main...origin/main` 已同步。
- 上游 `N:\HarmonyProjects\legado-with-MD3`，Android 源码前缀 `app/src/main/java/io/legado/app/`。
- 模拟器 `127.0.0.1:5555`（Mate 90 Pro，1280×2832，密度 3.5，视口 365×809vp）；设备脚本 `bash scripts/emu.sh status|cap|start`。
- **API 基线已抬到 `6.0.0(20)`**（`build-profile.json5:6-7` 的 compatible/target 都是 `6.0.0(20)`，`97c653b`）。不要再按 `5.0.0(12)` 判断任何 API 可用性。
- 构建：`export DEVECO_STUDIO_HOME='D:/Program Files/Huawei/DevEco Studio'` 后 `bash scripts/build-hap.sh`。脚本自己处理两个路径风格，不要手工 export `JAVA_HOME`。
- 装机：`hdc install -r entry\build\default\outputs\default\entry-default-unsigned.hap`，**cwd 切到仓库根、传相对路径**（传绝对路径会被拼成 `N:/HarmonyProjects\tmp\N:/...` 报 `Error opening file`）。`hdc.exe` 在 `D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe`。
- 截图：`hdc shell snapshot_display -f /data/local/tmp/cap.jpeg` + `hdc file recv /data/local/tmp/cap.jpeg <相对名>`（**cwd 先在截图目录**）。
- 布局取证：`hdc shell uitest dumpLayout -p /data/local/tmp/l.json` + `hdc file recv`；节点取 `attributes.text` 与 `attributes.bounds`（格式 `[x1,y1][x2,y2]`）。

## 开工第一件事：四条前置验证

**这四条不过，后面的批不要开工。** 每条都要在回报里写实测输出。

### P1 状态栏避让区能不能读到

批 3 要靠 `getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height` 算顶部 inset。先确认模拟器上能读到非零值。

验证方法：在任意页面临时加

```ets
window.getLastWindow(getContext(this)).then((w: window.Window) => {
  const area: window.AvoidArea = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
  hilog.info(0x0000, 'InsetProbe', 'visible=%{public}s top=%{public}d', String(area.visible), area.topRect.height);
});
```

期望：`hdc shell hilog -x | grep InsetProbe` 能看到 `visible=true top=<非 0>`。若 `topRect.height` 恒 0，改用 `TYPE_CUTOUT` + `TYPE_SYSTEM_GESTURE` 联合判断，并在回报里写清实际拿到什么。

### P2 `bindPopup` 能不能承担菜单

批 1 的菜单挂在 `bindPopup` 上。先做一个最小探针：一个按钮 + `.bindPopup(this.show, { builder: this.Panel, popupColor: '#FF0000', enableArrow: false, autoCancel: true, width: 240 })`，`@Builder Panel()` 里画一个 `Column().height(120).width('100%').backgroundColor('#00FF00')`。

要回答三个问题，并附截图：

1. 弹层有没有自己画一圈背景和圆角？把 `popupColor` 设成 `'#00000000'` 时，内层绿色容器外面还看得见弹层底吗？**这个决定菜单底色画在哪一层**（批 1 的 1.3 节给了两条路，按实测选一条）。
2. `width: 240` 生效后，`@Builder` 内 `Column().width('100%')` 是不是正好 240？
3. `autoCancel: true` 点空白处能不能关？`onStateChange({ isVisible })` 有没有回调？

### P3 自绘开关的手感

批 2 的开关是 `Stack` 画出来的（轨道 + 滑块 + 勾），不是 `Toggle`。做一个最小探针，只验三件事：

1. 点击能切换、动画不卡（用 `curves.springMotion(0.35, 0.9)`）；
2. 在 `Row` 里作为右侧元素时**垂直居中**、不被拉伸；
3. 长按会不会触发文本选择（不会就对了）。

### P4 构建环境

`bash scripts/build-hap.sh` 跑一次全量，确认 `BUILD SUCCESSFUL`。基线 20 下已知会有 `data/ReaderBookmarkBadgeRepository.ets` 的 `arkts-limited-throw` 告警，那是既有告警，不是你引入的。

## 通用规矩

1. **一次一批**：每批做完就「构建 + 装包 + 上机看 + 单独提交」，不许一次改完八批再构建。批 3 尤其要单独提交，它是全局改动，出问题要能单独回退。
2. **不许写「已完成」「已对齐上游」「已验证」「完整支持」**。写「改了什么、上机看到什么、哪一条没验到」。做不到就停在那一批，在回报里说清楚停在哪、为什么。
3. `git add` **只列显式路径**，绝不用 `git add -A` —— 工作区里有别的会话的 `tmp3/` 与 `tmp/`。
4. **改文件前先 `file` 实测换行符，按原样写回**。本仓 `.ets` 混着 CRLF 与 LF（208 个文件里 71 个 CRLF / 137 个 LF），`core.autocrlf=true` 只归一化仓库侧，工作区被整份改成 LF 时 `git diff` 会看不出、但工具链会乱。
5. **同一个文件不要混用脚本和编辑器**：用 python 改过的文件紧接着用编辑器改会报 `FS_STALE_VERSION`（哈希已变）。一条路走到底。
6. 大批量字符替换用脚本，并且**每条替换都断言 `s.count(old) == 1`**，不满足就 `sys.exit(1)` —— 同一条 old 在多处出现时静默改错是最常见的翻车方式。
7. 新增 `AppRoute` 成员要**五处同步**：`entry/src/main/ets/model/Book.ets` 的 `export enum AppRoute`、`pages/Index.ets` 的 import、跳转处、`handleSystemBack()` 分支、挂载分支。漏一处就是死页面。
8. 新增 `AppGlyph` 图标要先在 `entry/src/main/resources/base/media/` 放同名 svg，再在 `components/AppGlyph.ets:1` 的 `AppGlyphName` union 末尾追加名字、在 build 里加一个 `else if` 分支；**漏了 build 分支会静默回落成 `app_web`**。
9. 每条验收都要是**屏幕上能看到什么**，不是「键落库了」「代码调到了」。用户明确禁止把构建通过当设备验收通过。


## 六批总表

| 批 | 主题 | 主要产出 | 为什么这个顺序 |
| --- | --- | --- | --- |
| 1 | 卡片式菜单组件 | 新建 `components/UiMenu.ets`（`UiMenuPanel` / `UiMenuItem`） | 第 3 条诉求，且详情页溢出菜单要用它；纯新增文件，不改现有行为 |
| 2 | 自绘开关组件 | `components/UiSwitchControl.ets` 新建 + `components/settings/UiSwitch.ets` 换用 | 第 4 条诉求，独立于菜单 |
| 3 | 边缘到边缘 | `EntryAbility` + `pages/Index.ets` 根容器 + `AppTopBar` 的 inset 支持 | 第 5 条诉求；**改动面最大**，必须在动具体页面之前单独落地、单独验证 |
| 4 | 详情页还原 | `pages/BookInfoPage.ets` 重写骨架 + 溢出菜单按本地能力补齐 8 项（上游 19 项逐条判定）+ 概要区去进度条 + 背景渐变 + FAB | 第 1、2、3 条诉求的落地处 |
| 5 | 书籍信息编辑页 | 新建 `pages/BookInfoEditPage.ets` + `AppRoute.BOOK_INFO_EDIT` | 第 2 条诉求的「新开一个界面」 |
| 6 | 推广到其余页面 | 其余文件里的 `bindMenu` 与 `Toggle` 换用新组件（清单见 6.1 / 6.2；阅读域两个文件按禁止清单第 5 条不做） | 前三批的组件稳定后再推，避免返工 |

批 3 与批 6 是全局改动，做不完时**允许只做一部分并在回报里列清楚还剩哪些文件/哪些页面**；但这不算完成本任务，要在回报开头说明。

## 批 1：卡片式菜单组件

### 1.1 上游真身

两个文件，都在 `app/src/main/java/io/legado/app/ui/widget/components/menuItem/`。

**`RoundDropdownMenu.kt`**：

```kotlin
RoundDropdownMenu(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    shape: Shape = MaterialTheme.shapes.medium,
    shadowElevation: Dp = 4.dp,
    verticalSpacing: Dp = 8.dp,
    content: @Composable ColumnScope.() -> Unit
)
```

非 miuix 分支：`DropdownMenu(containerColor = LegadoTheme.colorScheme.surfaceContainerLow, shape, shadowElevation)`，里面套 `MaterialExpressiveTheme` + `Column(verticalArrangement = Arrangement.spacedBy(8.dp))`。

**`RoundDropdownMenuItem.kt`**：

```kotlin
RoundDropdownMenuItem(
    text: String,
    color: Color? = null,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    isSelected: Boolean = false,
    leadingIcon: ImageVector? = null,
    trailingIcon: ImageVector? = null,
    enabled: Boolean = true,
    contentPadding: PaddingValues = MenuDefaults.DropdownMenuItemContentPadding,
    interactionSource: MutableInteractionSource? = null
)
```

非 miuix 分支的结构，一层层抄：

1. 外层 `Surface(onClick, modifier.padding(horizontal = 8.dp).fillMaxWidth(), shape = MaterialTheme.shapes.small, color = legadoColorScheme.surface, contentColor)`；
2. 内层 `Row(padding = contentPadding, heightIn(min = 48.dp), widthIn(min = 120.dp), verticalAlignment = CenterVertically)`；
3. 可选 `leadingIcon`；
4. `Box(weight = 1f, contentAlignment = CenterStart) { Text(style = labelLargeEmphasized, modifier = widthIn(max = 200.dp)) }`；
5. 右端 `AppIcon(Icons.Default.Check, size = 18.dp, tint = if (isSelected) contentColor else Color.Transparent)` —— **未选中时不是不画，是画一个透明的 Check**，这样有无勾都不改变行宽与文字右边界。

配色：`isSelected` 走 `legadoColorScheme.primary`，否则 `onSurface`；`enabled = false` 时整体 `alpha = 0.38f`。

用户描述的那句「稍微浅色一点的背景，每个选项是一个深色的独立卡片」指的就是这两层：外层容器 `surfaceContainerLow`（比页面底稍亮一档），每个选项自己的 `Surface(color = surface)`。深色主题下 `surfaceContainerLow = #1A1B21`、`surface = #111217`，所以确实是「浅底容器 + 更深的卡片」—— 注意方向上用户说的是「容器浅、卡片深」，别做反。

### 1.2 本地现状

**全仓 42 处 `bindMenu` 调用、123 处 `MenuItem(`，全部是 `Menu(){ MenuItem({content}) }` 系统原生列表，没有一处自绘。** 按文件：`pages/ProfileSubPages.ets` 16、`pages/BookshelfPage.ets` 8、`pages/BookshelfManagePage.ets` 4、`pages/CatalogPage.ets` 3、`pages/SubscriptionSubPages.ets` 2，其余 9 个文件各 1（`pages/SubscriptionPage.ets` / `pages/CustomThemePage.ets` / `pages/DiscoverPage.ets` / `pages/HomePage.ets` / `pages/OtherSettingsPage.ets` / `pages/ReaderMarkingEditor.ets` / `pages/ReaderTextProcessingSheet.ets` / `pages/BookInfoPage.ets` / `components/settings/UiDropdown.ets`），合计 42。

口径：`grep -rn 'bindMenu(' entry/src/main/ets --include=*.ets | wc -l` 得 43 行，其中 `pages/CustomThemePage.ets:222` 是注释，实际调用 42 处。

能拿到的主题键（`AppStorage`，共 27 个）：`themeColorSurfacePrimary` / `themeColorSurfaceSecondary` / `themeColorSurfaceTertiary` / `themeColorSurfaceElevated` / `themeColorTextPrimary` / `themeColorTextSecondary` / `themeColorTextTertiary` / `themeColorAccent` / `themeAppBackground` / `themePureBlack`。**没有 `surfaceContainerLow` / `surfaceContainer` / `outlineVariant`**，对应关系写在 `data/ThemePalette.ets:20-22`：`surfaceContainerLow → theme_surface_secondary`、`surfaceContainer → theme_surface_tertiary`、`surfaceContainerHigh → theme_surface_elevated`。

所以上游的两层色在本地是：**容器 = `themeColorSurfaceSecondary`，卡片 = `themeColorSurfacePrimary`**。深色默认值分别是 `#1A1B21` 与 `#111217`，正好对上。

已有能直接用的东西：`$r('app.media.profileCheck')`（`AppGlyph` 名字 `profileCheck`）就是那个勾，`components/AppGlyph.ets` 里已有映射。

### 1.3 要建的东西

新建 `entry/src/main/ets/components/UiMenu.ets`，导出两个东西：`UiMenuItem`（数据结构）与 `UiMenuPanel`（面板组件）。**不导出挂载函数** —— 挂载方式由调用方按 1.4 节自己写（`bindPopup` 或绝对定位浮层），做成函数反而绑死了其中一条路。


```ets
// entry/src/main/ets/components/UiMenu.ets

/** 一个菜单项。key 由调用方定义，面板只负责把它回传。 */
export interface UiMenuItem {
  key: string;
  title: string;
  /** 右侧打勾。上游不是「不画勾」而是「画一个透明的勾」，这样有无勾行宽不变。 */
  selected?: boolean;
  disabled?: boolean;
}
```

`UiMenuPanel` 的结构与数值（全部对齐上游）：

| 部位 | 规格 | 上游出处 |
| --- | --- | --- |
| 容器底色 | `themeColorSurfaceSecondary`（深色 `#1A1B21`） | `surfaceContainerLow` |
| 容器圆角 | 16 | `shapes.medium` |
| 容器内边距 | 上下 8，左右 0 | `DropdownMenu` 默认 8dp |
| 项间间距 | 8 | `spacedBy(8.dp)` |
| 项左右外边距 | 8 | `modifier.padding(horizontal = 8.dp)` |
| 项底色 | `themeColorSurfacePrimary`（深色 `#111217`） | `legadoColorScheme.surface` |
| 项圆角 | 8 | `shapes.small` |
| 项内边距 | 左右 12，上下 12 | `MenuDefaults.DropdownMenuItemContentPadding` |
| 项最小高 | 48 | `heightIn(min = 48.dp)` |
| 文字 | 14 号 Medium，左对齐 | `labelLargeEmphasized` |
| 文字右边界 | 距右侧勾 8 | `Box(weight = 1f)` + `widthIn(max = 200.dp)` |
| 勾 | 18×18，选中 `themeColorAccent`，未选中**透明** | `Icons.Default.Check, size = 18.dp, tint = if (isSelected) contentColor else Color.Transparent` |
| 文字色 | 选中 `themeColorAccent`，未选中 `themeColorTextPrimary` | `primary` / `onSurface` |
| 禁用 | 整项 `opacity(0.38)` 且不响应点击 | `alpha = 0.38f` |
| 面板总宽 | `@Prop panelWidth: number = 260` | 上游内容驱动；本地给固定宽，超长文案 `maxLines(1)` + `TextOverflow.Ellipsis` |

`@Prop` 与回调：

```ets
@Component
export struct UiMenuPanel {
  @Prop items: UiMenuItem[] = [];
  @Prop panelWidth: number = 260;
  /** 点中某一项。面板自己不关自己，关闭由调用方在回调里做。 */
  onSelect: (key: string) => void = () => {};
}
```

**为什么面板不自己关自己**：它挂在 `bindPopup` 上，显隐状态在调用方页面里。面板去改调用方的状态需要再加一个回调，不如让 `onSelect` 一起做。批 1 所有调用点都写 `this.menuVisible = false;` 再分发。

### 1.4 怎么挂上去（两条路，P2 实测选一条）

**路 A（首选）：`bindPopup` + `popupColor` 透明，面板自己画容器。**

```ets
Button(/* 触发按钮 */)
  .bindPopup(this.menuVisible, {
    builder: this.MenuPopup,
    placement: Placement.BottomRight,
    popupColor: '#00000000',
    enableArrow: false,
    autoCancel: true,
    width: 260,
    onStateChange: (event) => { this.menuVisible = event.isVisible; }
  })

@Builder
MenuPopup() {
  UiMenuPanel({
    items: this.menuItems,
    panelWidth: 260,
    onSelect: (key: string) => { this.menuVisible = false; this.onMenuAction(key); }
  })
}
```

**路 B（P2 发现 `popupColor` 无法透明、或弹层自带阴影/内边距盖不住时）**：`bindPopup` 只放一个透明的全屏锚点，真正的面板用页面内 `Stack` 的绝对定位浮层画（`position({ x, y })` + `.zIndex(1200)` + 一层 `#33000000` 的点击关闭层）。这条路要自己算锚点坐标，麻烦但可控。

两条路都**不要**用 `bindMenu` —— 它就是系统原生列表，正是这次要替掉的东西。

### 1.5 验收

1. 深色主题下（默认），点开菜单：外层容器比页面底稍亮、每个选项是更深的独立圆角卡片、文字左对齐、项与项之间有 8vp 间隙。截图与上游截图并排比。
2. 切浅色主题，同样的结构反向成立（容器 `#FFFFFF`、卡片 `#F5F6F8`），**不许出现白底白字**。
3. 带 `selected: true` 的项右侧有一个 accent 色的勾；不带勾的项，文字右边界与带勾项**在同一条竖线上**（这是透明占位存在的意义，用 `dumpLayout` 量两个 Text 的 `bounds` 右边界必须相同）。
4. `disabled: true` 的项灰掉（0.38），点了没反应。
5. 点空白处能关；点某一项能关且回调收到正确的 `key`。
6. 构造一个 19 项的长菜单（上游 `BookInfoOverflowMenu` 就是这个长度；本地详情页 4.5 节只做 8 项，但组件本身要扛得住极端情况）：面板不超出屏幕、能滚动。**若一屏放不下，面板高度定 `min(内容高, 屏高 * 0.7)` 并加 `Scroll`。**

### 1.6 一个迁移示范（不做全量）

本批只改**一处**，用它当范式：`entry/src/main/ets/components/settings/UiDropdown.ets:82` 的 `OptionMenu()`。它现在是 `Menu{ ForEach(options){ MenuItem({content: labelOf(item)}).height(48).onClick(...) } }`，改成 `UiMenuPanel`，并保留原来的箭头旋转逻辑（`onAppear`/`onDisappear` 驱动 `@State menuVisible`）—— 注意 `bindPopup` 的 `onStateChange` 也要驱动同一个状态，否则箭头不转。

**其余 41 处 `bindMenu` 留到批 6**（42 减去本批这一处）。


## 批 2：自绘开关组件

### 2.1 上游真身

`app/src/main/java/io/legado/app/ui/widget/components/IconSwitch.kt`（139 行）。三个函数，签名逐字抄：

```kotlin
@Composable
fun AdaptiveSwitch(
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    checkedIcon: ImageVector = Icons.Filled.Check,
    uncheckedIcon: ImageVector? = null,
    showIcon: Boolean = true,
    includeStateSemantics: Boolean = true
)  // miuix 引擎 → MiuixSwitch；否则 → IconSwitch 透传

@Composable
fun TinySwitch(...)  // 同签名，非 miuix 分支 modifier.scale(0.72f)

@Composable
fun IconSwitch(
    modifier: Modifier, checked: Boolean, onCheckedChange: (Boolean) -> Unit,
    enabled: Boolean = true,
    checkedIcon: ImageVector = Icons.Filled.Check,
    uncheckedIcon: ImageVector? = null,
    showIcon: Boolean = true,
    colors: SwitchColors = SwitchDefaults.colors(),
    includeStateSemantics: Boolean = true
) {
    Switch(checked, onCheckedChange, enabled, colors, thumbContent = {
        if (!showIcon) return@Switch
        val icon = if (checked) checkedIcon else uncheckedIcon
        if (icon != null) Icon(icon, null, Modifier.size(SwitchDefaults.IconSize))
    })
}
```

**核心就一句：M3 `Switch` + 滑块里一颗勾。** `uncheckedIcon` 默认是 `null`，所以未选中态滑块里什么都没有 —— 这是上游的默认表现，不要给未选中态加任何图标。

另一个上游文件 `ui/widget/components/settingItem/SwitchSettingItem.kt` 决定「整行可点」：

```kotlin
SettingItem(
    ...
    semanticRole = Role.Switch,
    semanticToggleState = checked,
    onClick = { if (enabled) onCheckedChange(!checked) },
    trailingContent = { AdaptiveSwitch(modifier = Modifier.clearAndSetSemantics {}, checked, onCheckedChange, enabled, includeStateSemantics = false) }
)
```

**整行点一下就是切换**，右侧开关本身清掉语义（避免无障碍读两遍）。本地 `components/settings/UiSwitch.ets` 现在是「只有 Toggle 能点，整行点了没反应」，这一条要一并修。

### 2.2 本地现状

`components/settings/UiSwitch.ets`（74 行）第 55 行：

```ets
Toggle({ type: ToggleType.Switch, isOn: this.preview ? this.previewValue : this.value })
  .selectedColor(this.themeColorAccent)
  .enabled(!this.disabled)
  .opacity(this.disabled ? 0.4 : 1)
  .onChange((isOn: boolean) => { ... })
```

`Toggle` 全仓 35 处 / 16 文件（`Switch` 31、`Checkbox` 4），`UiSwitch` 被调用 63 次 / 6 个文件。SDK 的 `toggle.d.ts`（427 行）只有 `selectedColor` / `switchPointColor` / `switchStyle(SwitchStyle)` / `onChange`，**没有任何「滑块里放图标」的能力**（`SwitchStyle` 只有 `unselectedColor`），所以必须自绘。

### 2.3 要建的组件

新建 `entry/src/main/ets/components/UiSwitchControl.ets`，只导出 `UiSwitchControl` 一个 struct，**不含标题、不含整行布局** —— 它就是个纯控件，这样 `UiSwitch` 的行布局与直接替换 `Toggle` 的页面都能用。

```ets
@Component
export struct UiSwitchControl {
  @Prop checked: boolean = false;
  @Prop enabled: boolean = true;
  /** 关掉后滑块里不画任何图标（对齐上游 showIcon = false）。 */
  @Prop showIcon: boolean = true;
  /** 缩放系数，对齐上游 TinySwitch 的 0.72。 */
  @Prop scaleValue: number = 1;
  /**
   * 是否由控件自己处理点击。默认 true（单独用）；
   * 被外层整行包住时传 false，只画不点，否则冒泡会切成两次（见 2.4）。
   */
  @Prop interactive: boolean = true;
  onChange: (checked: boolean) => void = () => {};
}
```

几何常量（对齐 M3 Switch 公开规格，全部设成模块级 `const` 方便一次性调）：

```ets
const SWITCH_TRACK_WIDTH: number = 52;
const SWITCH_TRACK_HEIGHT: number = 32;
const SWITCH_THUMB_ON: number = 24;
const SWITCH_THUMB_OFF: number = 16;
const SWITCH_ICON_SIZE: number = 16;
```

画法（`Stack` + `alignContent: Alignment.Start`，两层）：

1. 轨道：`Column().width(52).height(32).borderRadius(16)`；
   - 选中：`.backgroundColor(themeColorAccent)`；
   - 未选中：`.backgroundColor(themePureBlack ? '#3A3A3A' : themeColorSurfaceTertiary)`。
2. 滑块：`Stack({ alignContent: Alignment.Center }).width(thumbSize).height(thumbSize).borderRadius(thumbSize / 2).backgroundColor(选中态)`；选中态滑块色取 `themeColorSurfacePrimary`（深色 `#111217`，与 accent 蓝形成对比，也就是上游 M3 的 `onPrimary`）；未选中取 `themeColorSurfaceSecondary`（深色 `#1A1B21`）。
   滑块左偏移：选中 `52 - 24 - 4 = 24`，未选中 `8`。
3. 勾：`if (this.showIcon && this.checked) { AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: <选中态滑块色的反色> }) }`。深色主题下勾用 `themeColorAccent` 会糊，用 `'#111217'`（即滑块色本身之上再压一层对比）—— 具体取哪个色，**以 P3 探针截图里能看清为准**，看不清就换 `themeColorTextPrimary`。

动效：用 `animateTo({ curve: curves.springMotion(0.35, 0.9) }, () => { ... })` 包住「偏移 + 尺寸 + 底色」三处变化，不要用 `.animation()` 逐属性挂（会和其他页面的 `animateTo` 打架）。

交互：`Row` 或 `Stack` 外层 `.onClick(() => { if (!this.enabled) { return; } this.onChange(!this.checked); })`，禁用态 `.opacity(0.38)` —— 上游禁用是 0.38 不是 0.4，`UiSwitch` 原来的 `0.4` 顺手改掉。

### 2.4 接到 `UiSwitch` 上

`components/settings/UiSwitch.ets` 的 `Toggle(...)` 整段换成 `UiSwitchControl`，并把**整行**变成可点：

```ets
Row() {
  Column({ space: SPACE_2 }) { /* 标题 + 说明，原样保留 */ }
    .layoutWeight(1).alignItems(HorizontalAlign.Start)
  UiSwitchControl({
    checked: this.preview ? this.previewValue : this.value,
    enabled: !this.disabled,
    interactive: false,   // 由外层整行负责点击
    onChange: (checked: boolean) => {
      if (this.preview) { this.previewValue = checked; } else { this.onChange(checked); }
    }
  })
}
.width('100%')
.padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
.onClick(() => {
  if (this.disabled) { return; }
  const next: boolean = !(this.preview ? this.previewValue : this.value);
  if (this.preview) { this.previewValue = next; } else { this.onChange(next); }
})
.opacity(this.disabled ? 0.38 : 1)
```

关键是**把 `.onClick` 挂到整个 `Row` 上**，而不是留在控件里。控件内部再挂一次会让点开关本身变成「切两次」（冒泡）。做法：`UiSwitchControl` 加一个 `@Prop interactive: boolean = true`，当被外层行包住时传 `false`，控件只画不点。

### 2.5 验收

1. 打开「外观」页看任意一个开关：**选中时滑块里有一颗勾**，未选中时滑块里空白。这是与原生 `Toggle` 最直观的差别，截图对比。
2. **整行可点**：点标题文字那一侧也能切换，不是只有开关本体能点。
3. 禁用态：灰到 0.38，点了完全没反应（不是「点了会回弹」）。
4. `preview: true` 的开关（本地有 3 处用这个模式表示「未接后端」）仍然能点、能自己记住状态。
5. 浅色主题下轨道未选中色是浅灰（`themeColorSurfaceTertiary` = `#F0F1F5`），滑块是白（`themeColorSurfaceSecondary` = `#FFFFFF`），**不许出现白轨道 + 白滑块看不清边界**。若出现，给轨道加 1px 的 `themeColorTextTertiary` 描边并把这条写进回报。
6. 逐页看一遍用了 `UiSwitch` 的 6 个文件（`OtherSettingsPage` 17 处、`AppCoverSettingsPage` 10、`AppPrivacySettingsPage` 6、`AppLabSettingsPage` 2、`AppDownloadCacheSettingsPage` 1；`AppReadSettingsPage` 是孤儿页零路由，改完只能编译验证，在回报里写「未验证（无路由）」）。


## 批 3：边缘到边缘（内容延展到状态栏）

### 3.1 上游怎么做的

三件事合起来才叫「延展到状态栏」：

1. **窗口级**：`base/BaseActivity.kt:128` 与 `base/BaseComposeActivity.kt:73` 都调 `enableEdgeToEdge()`。
2. **内容级**：`ui/widget/components/AppScaffold.kt:41` 的 `contentDrawsBehindBars = alwaysDrawBehindBars || themeSettings.enableBlur || themeSettings.enableProgressiveBlur`，详情页传的是 `alwaysDrawBehindBars = true`（`BookInfoScreen.kt:303` 附近）。
3. **视觉级**：页面自己的背景层画满屏（详情页是渐变背景），顶栏在顶部时**完全透明**、滚动后才变实底。

### 3.2 本地现状（决定性）

- `entryability/EntryAbility.ets:42-54` `applySystemBar()` 给状态栏**设实色**（`#111217` / `#F6F4F0`）。
- **全仓 `setWindowLayoutFullScreen` 零命中**，`setWindowSystemBarEnable` 也零命中（唯一隐藏栏的是 `READER_SETTINGS` 的阅读页：`pages/ReaderPage.ets:1144` `setSpecificSystemBarEnabled('status', show, false)`）。
- `expandSafeArea` 全仓只有 4 处：`pages/DiscoverPage.ets:195`（TOP）、`pages/Index.ets:10140` / `:10144`（BOTTOM）/ `:10153`（TOP+BOTTOM）。**顶层从不向上延展。**
- **没有任何地方读 `TYPE_SYSTEM` 拿状态栏高度**，`getWindowAvoidArea` 只在 `pages/ReaderPage.ets:1227` / `:1229` 用 `TYPE_CUTOUT`。

### 3.3 三步改法

**第一步：`EntryAbility` 打开全屏布局。**

在 `onWindowStageCreate` 里 `loadContent('pages/Index')` 之后加：

```ets
window.getLastWindow(this.context).then((win: window.Window) => {
  win.setWindowLayoutFullScreen(true).catch(() => {});
}).catch(() => {});
```

**同时必须改 `applySystemBar()`**：全屏布局下状态栏背景色不再由系统画，`statusBarColor` 设成透明才不会在状态栏区域压一条实色横条：

```ets
statusBarColor: '#00000000',
statusBarContentColor: isDark ? '#E5FFFFFF' : '#E5000000',
navigationBarColor: '#00000000',       // 若底部导航栏也要透出内容
navigationBarContentColor: isDark ? '#E5FFFFFF' : '#E5000000'
```

⚠️ **这一步会同时改变所有页面的观感**（原本被状态栏遮住的内容会往上顶）。所以批 3 必须**单独提交**，并且提交前要把所有主页面都过一遍：书架、发现、订阅、我的、阅读器、目录、搜索、详情页。哪一个页面的顶栏被状态栏压字，就在该页面加顶部 inset（见第二步）。

**第二步：页面根容器向上延展 + 顶栏吃 inset。**

在 `pages/Index.ets` 根 `Stack` 上（约 `:10144` 已有一处 BOTTOM 的 `expandSafeArea`）补 TOP：

```ets
.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
```

`components/TopBar.ets` 的 `AppTopBar` 加一个顶部内边距。**不要在每个页面手写**，加在组件里：

```ets
@StorageProp('appTopInset') appTopInset: number = 0;   // 单位 vp，由 Index 广播
```

然后 `AppTopBar` 的外层 `Column` 加 `.padding({ top: this.appTopInset })`，**总高相应加 `appTopInset`**（`totalHeight()` 返回值 + `appTopInset`），否则收起态会把标题行压扁。

inset 的取值：由 `pages/Index.ets` 在 `aboutToAppear` 里读一次并广播：

```ets
window.getLastWindow(getContext(this)).then((w: window.Window) => {
  const area: window.AvoidArea = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
  const topPx: number = area.visible ? area.topRect.height : 0;
  const topVp: number = this.getUIContext().px2vp(topPx);
  AppStorage.setOrCreate('appTopInset', topVp);
}).catch(() => {});
```

参考本地唯一的避让区先例 `pages/ReaderPage.ets:1223-1247` `applyReaderDisplayCutout()`：它也是 `getLastWindow` → `getWindowAvoidArea` → `px2vp`，并且**先判 `area.visible !== true` 置 0**。照抄这个结构。

**第三步：详情页的特殊处理（批 4 做，这里只说明为什么）。**

详情页顶栏在顶部时是全透明的，内容直接画在状态栏底下 —— 这正是上游 `BookInfoTransparentTopAppBar` 的 `resolvedColor`：`isAtTop ? Color.Transparent : scrolledContainerColor`。所以详情页**不要**用 `AppTopBar` 的不透明底，而是自己画一条透明的、只吃 inset 的顶栏。这一点在批 4 里说。

### 3.4 边界与坑（实测记录，必须遵守）

1. **`expandSafeArea` 的 d.ts 明确约束**（`component/common.d.ts:17204-17247`）：组件设了固定宽高（含 `'auto'`）时只能延展 `[SafeAreaEdge.TOP, SafeAreaEdge.START]`；父容器是可滚动容器时该属性不生效（只能传播给子节点）；生效前提是组件边界与非安全区重叠。**若 `expandSafeArea()` 无效，必须手动调坐标**（d.ts 原话）。
2. `setWindowLayoutFullScreen(true)` 的语义（`@ohos.window.d.ts:4546` 文档原文）：布局不避让状态栏与三键导航栏、组件可与它们重叠，**但状态栏与导航栏仍然可见**。所以它不是「隐藏状态栏」，收起状态栏仍然要用 `setSpecificSystemBarEnabled`（只有阅读页这么干）。
3. 打开全屏布局后，**软键盘弹出时的避让也要复查**：`pages/Index.ets` 的搜索框、编辑页的输入框在键盘弹出时不能被顶到状态栏里去。
4. 阅读器页面（`AppRoute.READER`）自己已经管状态栏显隐，**不要在阅读态套 `appTopInset`**，否则会双份留白。判据：`this.route === AppRoute.READER` 时 `appTopInset` 传 0。
5. 护眼层（`pages/Index.ets:10153` 已 `expandSafeArea([SYSTEM], [TOP, BOTTOM])`）在打开全屏布局后要再确认一次它仍然盖满整屏。

### 3.5 验收

1. 在**每一个主页面**截图（书架 / 发现 / 订阅 / 我的 / 详情页 / 目录 / 搜索 / 设置），状态栏文字下面是页面自己的内容或顶栏底色，**不是一条与页面脱节的深色横条**。
2. 顶栏标题与状态栏文字**不重叠**：`dumpLayout` 量顶栏内标题 `Text` 的 `bounds.y1`，必须大于状态栏高度（`appTopInset` 换算成 px）。
3. 滚到底、跳回来、切深浅色、转横屏（`pages/Index.ets:551` 附近有横竖屏分支）各看一次，顶栏不抖、不出现双重留白。
4. 底部导航栏（`pages/Index.ets:10140` 的 Row）在全屏布局下仍然可见、不被手势条盖住。
5. 打开任意一个带输入框的面板，软键盘弹出时输入框可见。
6. **回归项**：阅读器页面进/出各一次，状态栏显隐恢复正常（阅读页原逻辑不能被批 3 改坏）。


## 批 4：详情页还原

本地 `entry/src/main/ets/pages/BookInfoPage.ets` **882 行**，上游 `ui/book/info/` 目录 **2479 + 2164 + 397 + 335 + 297 + 182 + 167 + 30 + 20 + 578 + 191 = 6840 行**（`BookInfoScreen.kt` / `BookInfoViewModel.kt` / `BookInfoContract.kt` / `BookInfoRouteScreen.kt` / `BookInfoSheets.kt` / `ShelfDeleteSheet.kt` / `BookInfoReadRecordSheet.kt` / `BookInfoBackdropStyle.kt` / `BookInfoCoverSizing.kt` / `edit/BookInfoEditScreen.kt` / `edit/BookInfoEditViewModel.kt`）。

**本批不追求行数对齐**，只做用户指出的五点。ViewModel 那一层本地是 `pages/Index.ets` 在当，不要照搬。

### 4.1 五个问题的落点（先看清楚改哪里）

| 用户原话 | 上游 | 本地 | 本批动作 |
| --- | --- | --- | --- |
| 「多了一个禁用阅读记录啥的」 | `BookInfoActions`（`BookInfoScreen.kt:1391-1493`）**只有 4 张卡** | `BookInfoPage.ets:522-536`（实测 `:522` 起 `Row()`，五项分布在 `:523-535`），第 5 项是 `clock` + 「禁用阅读记录」（`:531-535`） | **删掉第 5 张卡**；这个功能只保留在溢出菜单里（4.5 节 `book_disable_read_record`） |
| 「书籍信息编辑按钮 UI 和上游不一致」「点开后应新打开一个界面」 | 顶栏三按钮用 `TopBarActionButton`；编辑是 `BookInfoEditScreen`（整页 + 顶栏保存） | 顶栏自绘 `BookInfoIconButton`（40×40 圆底 `#171820`）；编辑是页面内浮窗（`:630-747`） | **顶栏换成 `TopBarButton`**（4.3 节）；**编辑浮窗整块删掉，改跳批 5 的新页面** |
| 「三个点点开的浮窗少了很多选项」「浮窗样式不一样」 | `BookInfoOverflowMenu` **19 项**，`RoundDropdownMenu` 卡片式 | `BookInfoMoreMenu`（`:367-382`）**只有 5 项**，系统原生 `Menu` | 上游 19 项**逐条判定**、本地能做 8 项（4.5 节），并**换成批 1 的 `UiMenuPanel`** |
| 「所有的开关按钮样式都不一样」 | `AdaptiveSwitch` = M3 Switch + 滑块勾 | 系统 `Toggle` | 批 2 已解决；本批只换 `BookInfoPage.ets:666`（唯一的 `ToggleType.Switch`）。`:325` / `:679` 是 `ToggleType.Checkbox`（复选框），**不换**（见 6.2 与禁止清单第 6 条） |
| 「上游很多界面会延展到状态栏」 | `AppScaffold(alwaysDrawBehindBars = true)` + 透明顶栏 | `Blank().height(66)` 顶栏占位 + 实色顶栏 | 批 3 已做底座；本批把详情页改成**渐变背景 + 透明顶栏** |

### 4.2 背景层：补上五段竖向渐变

本地 `:431-441` 只有两层（模糊封面图 + seed 叠加色），**缺上游的第三层渐变**。上游 `BookInfoBackdrop`（`BookInfoScreen.kt:927-1023`）是三层：

1. `Crossfade(tween(800))` 里的封面图：`BookCoverImage(fillMaxWidth().height(480.dp), blur(24.dp) if style.blurCover, Crop, size(384,384))`；
2. `if (style.applySeedOverlay)` 铺 `seedOverlay.copy(alpha = 0.34f)`，其中 `seedOverlay = lerp(colorScheme.secondaryContainer, LegadoTheme.seedColor, 0.42f)`；
3. **固定层竖向渐变**（本地缺的就是这层）：

```kotlin
Box(Modifier.fillMaxSize().background(Brush.verticalGradient(colorStops = arrayOf(
    0f    to Color.Transparent,
    0.20f to seedOverlay.copy(alpha = 0.10f),        // 无 seed 时 Transparent
    0.40f to seedOverlay.copy(alpha = 0.18f),        // 无 seed 时 surface.copy(alpha = 0.35f)
    0.60f to surface.copy(alpha = 0.85f),
    0.80f to surface,
    1f    to surface
)))
```

ArkUI 对应实现：`linearGradient`。

```ets
Column()
  .width('100%').height(480)
  .linearGradient({
    angle: 180,
    colors: [
      ['#00000000', 0.0],
      [this.seedGradientColor(0.10), 0.20],
      [this.seedGradientColor(0.18), 0.40],
      [this.surfaceAlphaColor(0.85), 0.60],
      [this.themeColorSurfacePrimary, 0.80],
      [this.themeColorSurfacePrimary, 1.0]
    ]
  })
```

`seedGradientColor(alpha)`：有 seed 色时返回 `seedOverlayColor()` 的 8 位形式（把 alpha 换掉），无 seed 时 0.10 与 0.18 两档都返回 `'#00000000'`；`surfaceAlphaColor(0.85)` 返回 `themeColorSurfacePrimary` 的 8 位形式。

**已有的 `seedOverlayColor()`（`:151`）现在返回 `'#57' + 主色后 6 位`（alpha 0x57 = 34%），就是上游的 0.34。批 4 保留它给第 2 层用，另外加两个带自定义 alpha 的小函数。**

上游第 1 层的 `size(Size(384,384))` 是给 Coil 的解码尺寸提示，ArkUI 的 `Image` 没有对应参数，**忽略**。

### 4.3 顶栏：透明 + 三个 `TopBarButton`

上游 `BookInfoTransparentTopAppBar`（`:738-805`）：

```kotlin
MediumFlexibleTopAppBar(
    title = { AppText("") },              // 空标题
    navigationIcon = { TopBarNavigationButton(onBackPressed) },
    actions = { Box(Modifier.padding(end = 12.dp)) { TopBarActionsRow { BookInfoTopBarActions } } },
    scrollBehavior = M3GlassScrollBehavior.m3Behavior,
    colors = TopAppBarDefaults.topAppBarColors(
        containerColor = resolvedColor,
        scrolledContainerColor = resolvedColor
    )
)
// resolvedColor = if (scrollBehavior.collapsedFraction <= 0.001f) Color.Transparent
//                 else GlassTopAppBarDefaults.scrolledContainerColor()
```

`BookInfoTopBarActions`（`:878-903`）的顺序与条件：

- `privateLocked` 为真 → 什么都不画，直接 return；
- **`inBookshelf` 为真才画编辑按钮**（`Icons.Default.Edit`）；
- 无条件画分享按钮（`Icons.Default.Share`）；
- 最后是 `BookInfoOverflowAction`（`Box{ TopBarActionButton(AppIcons.MoreVert); BookInfoOverflowMenu }`）。

本地改法（**不要用 `AppTopBar`** —— 它有展开大标题与不透明底，与上游详情页顶栏不同形态）：

```ets
Row() {
  // 返回键：TopBarBackButton 自身就是 40×40 的圆形热区，直接放。
  TopBarBackButton({ onSelect: () => this.onBack() })
  Blank()
  Row({ space: topBarActionSpacing(this.themeTopBarButtonStyle) }) {
    TopBarButton({ icon: 'edit', onSelect: () => this.onOpenEditPage() })
    TopBarButton({ icon: 'share', onSelect: () => this.onUnavailableAction('书籍分享尚未迁移') })
    // menuMode: true 必须保留，否则内层 onClick 会抢掉 bindPopup 的点击。
    TopBarButton({ icon: 'more', menuMode: true })
      .bindPopup(this.overflowVisible, { /* 批 1 的 1.4 节路 A 参数 */ })
  }
  .height(topBarButtonSize(this.themeTopBarButtonStyle))
  .borderRadius(topBarButtonSize(this.themeTopBarButtonStyle) / 2)
  .backgroundColor(this.collapsedHeader ? this.capsuleColor() : '#00000000')
}
.width('100%')
.height(64 + this.appTopInset)
.padding({ left: TOP_BAR_SIDE_PADDING, right: TOP_BAR_ACTIONS_END, top: this.appTopInset })
.backgroundColor(this.collapsedHeader ? this.themeColorSurfacePrimary : '#00000000')
.animation({ duration: 220, curve: Curve.EaseInOut })
```

这段代码需要三样东西先就位（都已在 `components/TopBar.ets` 里导出，照抄 import 即可）：

```ets
import { TopBarButton, TopBarBackButton, topBarButtonSize, topBarActionSpacing, TOP_BAR_SIDE_PADDING, TOP_BAR_ACTIONS_END } from '../components/TopBar';
```

并且 `BookInfoPage` 自己要声明两个 `@StorageProp`（它现在没有这两个）：

```ets
@StorageProp('themeTopBarButtonStyle') themeTopBarButtonStyle: string = 'tonal';
@StorageProp('appTopInset') appTopInset: number = 0;
```

**要删的东西**：`BookInfoIconButton` 私有 struct（`:841-851`，40×40 圆底 `#171820`）与它的两个调用点 `:609` / `:610`。用户说的「编辑按钮 UI 与上游不一致」指的就是这个自绘圆底按钮 —— 上游根本没有圆底，按钮底色是由 `topBarButtonStyle` 五档决定的。

`TopBarButton` 已支持 `menuMode`（`components/TopBar.ets:223`）：置 true 时不注册 `onClick`，让外层的 `bindPopup` / `bindMenu` 拿到手势。**漏了 `menuMode: true` 会点不开菜单。**

`capsuleColor()` 取 `AppTopBar` 里的同名逻辑：`themeAppBackground` 非空 → 透明；`glass` / `liquid` → `themeColorSurfaceTertiary`；其余 `themeColorSurfaceSecondary`。

### 4.4 动作卡：五项 → 四项

上游 `BookInfoActions` 恰 4 张，`Row(fillMaxWidth, background = surface, padding(h16/v8), spacedBy 8dp)`，每张 `weight(1f)`：

| # | 图标 | 文案 | 点击 |
| --- | --- | --- | --- |
| 1 | 书架（三态） | 五态（见下） | 从详情页入口进来时本地恒「已在书架」 |
| 2 | `FormatListBulleted` → 本地 `list` | 查看目录 | `onOpenCatalog` |
| 3 | `Code` → 本地 `app_code`/`swap` | 换源 | 本地 `onUnavailableAction('在线换源将在 P5 接入')` |
| 4 | `Timeline` → 本地 `profileTimeline` | 阅读记录 | `onOpenReadRecords` |

上游书架卡五态：`click_to_remove`=点击删除 / `long_press_group`=长按分组 / `already_in_bookshelf`=已在书架 / `bookshelf_conflict_hint`=疑似重复 / `add_to_bookshelf`=放入书架。**本地详情页只能从书架点进来，没有 `inBookshelf == false` 的状态**（全仓 `inBookshelf` / `isInShelf` / `isOnShelf` 只 2 处命中，都是 `pages/Index.ets:7323 removeLocalBookFromShelf` 与 `:8007` 传参）。

所以本地书架卡只有两态，**如实实现，不要编出「放入书架」**：

- 常态：`bookmark` 图标 + 「已在书架」，点击走 `requestRemoveFromShelf()`（已有，`:235`）；
- `sameNameCopies().length > 0` 且不是自己时：右上角加一个小红点（`Stack` 里 `Column().width(8).height(8).borderRadius(4).backgroundColor('#F2B8B5')` 定位在右上）。文案仍是「已在书架」。

删掉第 5 张卡后 `Row` 里正好 4 张，`layoutWeight(1)` 会自动摊匀，不需要改别的。

**图标映射**（本地 `AppGlyph` 74 个名字里能对上的）：查看目录用 `list`，换源用 `swap`，阅读记录用 `profileTimeline`，书架用 `bookmark`。`app_code.svg` 虽然存在但 `AppGlyph` 里没有映射（要加就得改 `components/AppGlyph.ets:1` 的 union + build 分支），**本批用 `swap` 即可**。

### 4.5 溢出菜单：5 项 → 本地能力内的全部项

上游 19 项的全表与条件（`BookInfoScreen.kt:1034-1143`，`BookInfoMenuAction` 枚举 20 项见 `BookInfoContract.kt:376`）：

| # | 上游 key | 中文文案 | 上游条件 | 本地能不能做 |
| --- | --- | --- | --- | --- |
| 1 | custom_button | 自定义按钮 | `hasCustomButton` | **不做**（依赖书源自定义按钮，本地无书源） |
| 2 | edit | 编辑 | `inBookshelf` | **做** → 跳批 5 编辑页 |
| 3 | refresh | 刷新 | 无条件 | **做** → `onRefreshBookInfo(book)`（已接） |
| 4 | read_record | 阅读记录 | 无条件 | **做** → `onOpenReadRecords` |
| 5 | book_disable_read_record | 独立关闭阅读记录 | `inBookshelf && book != null`，`isSelected = book.disableReadRecord` | **做** → `onToggleDisableReadRecord(book, !book.disableReadRecord)`（已接）**带勾** |
| 6 | re_sync_webdav | 重新同步远程书籍 | `isLocal` | **不做**（本地 `isLocal` 恒真，且无远程书概念） |
| 7 | upload_to_remote | 上传 WebDav | `isLocal` | **不做**（同上） |
| 8 | login | 登录 | `hasLogin` | **不做**（无书源） |
| 9-10 | set_source_variable / set_book_variable | 设置源变量 / 设置书籍变量 | `bookSourceUi != null` | **不做**（无书源；书籍变量也无消费方） |
| 11-12 | copy_book_url / copy_toc_url | 拷贝书籍 URL / 拷贝目录 URL | `bookSourceUi != null` | **只做 copy_book_url** → 用 `book.androidOriginalPath ?? book.contentPath` 写剪贴板；`copy_toc_url` 不做（本地目录无 URL） |
| 13 | to_top | 置顶 | 无条件 | **做** → `onTopBook`（已接） |
| 14 | allow_update | 允许更新 | `isLocal == false`，`isSelected = book.canUpdate` | **不做**（本地恒 `isLocal`，且 `model/Book.ets` 无 `canUpdate` 字段） |
| 15 | split_long_chapter | 拆分超长章节 | `isLocal && book.type == text`，`isSelected = book.splitLongChapter` | **不做**（全仓 `splitLongChapter` / `split_long_chapter` **零命中**，既无字段也无消费方，凭空做就是编） |
| 16 | delete_alert | 删除提醒 | 无条件，`isSelected = state.deleteAlertEnabled` | **做** → `onToggleDeleteAlert`（已接）**带勾** |
| 17 | clear_cache | 清理缓存 | 无条件 | **不做**（本地没有「缓存」这个概念：`isLocal` 恒真，缓存管理页那套是按本地口径另立的语义，与上游「已下载章节」不是一回事） |
| 18 | log | 日志 | 无条件 | **不做**（本地零 `hilog` 日志页） |
| 19 | private_mark_book / private_unmark_book | 标记为私密 / 取消私密标记 | `isSelected = state.bookPrivate` | **做** → `onSetPrivate(book, !isPrivate)` **带勾** |

**最终 8 项，顺序照上游**（去掉的那些不留空位）。上游 19 项里本地能做的是下面这 8 项：

```
编辑                     → 跳编辑页
刷新                     → onRefreshBookInfo
阅读记录                 → onOpenReadRecords
独立关闭阅读记录  [勾]   → onToggleDisableReadRecord
拷贝书籍 URL             → 写剪贴板
置顶                     → onTopBook
删除提醒          [勾]   → onToggleDeleteAlert
标记为私密 / 取消私密标记 [勾] → onSetPrivate
```

**这 8 项之外不许自己加。** 原来本地那 5 项里的「导出为 EPUB」不在上游 19 项里 —— 上游导出 EPUB 在别处（`ExportBookService`）。它要么删掉，要么留在菜单末尾并**在回报里写明这是本地扩展、上游菜单没有这一项**。推荐**留在末尾**（功能真实存在、用户在用），但必须标注。

剪贴板写法（照本地已验的范式 `pages/BookshelfPage.ets:1082`）：

```ets
import { pasteboard } from '@kit.BasicServicesKit';
const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
await pasteboard.getSystemPasteboard().setData(data);
```

**写剪贴板不需要 `PasteButton` 授权，读才需要。**

### 4.6 概要区：删进度条，文案改上游

上游 `BookInfoSummary`（`:1534-1634`）：

```kotlin
Column(padding(start 16, end 16, top 8, bottom 16), spacedBy 4dp) {
    AnimatedTextLine(toc_s + durChapterTitle, titleMedium, Bold)         // 在读 · 第 12 章
    AnimatedTextLine(lasted_show + latestChapterTitle, bodyMedium, onSurfaceVariant)  // 最新 · ...
    Row(spacedBy 8dp) {
        read_chapter_total  // 共 %d 章, labelMedium, primary, Bold
        AppText(竖线)
        读状态三态  // 未读 / 已读完 / 已读 %d 章, labelMedium, secondary
        if (tocLoadFailed) error_load_toc  // error 色
    }
    Spacer(4.dp) + 备注卡（有备注时）
    Spacer(4.dp) + BookInfoIntro
}
```

**上游没有进度条。** 本地 `:550-554` 那条 `Row().width(`${…progress}%`).height(5)` 删掉（行号以实测为准：`:551` 是内层 `Row().width(...)`，`:550` 起是外层 `Row(){…}`）。

三行文案改成上游口径（中文资源 `values-zh-rCN/strings.xml` 逐字）：`在读 · %s` / `最新 · %s` / `共 %d 章` + `|` + `未读`|`已读完`|`已读 %d 章`。

**本地与上游的三处实际差异**（先看清再改，别改错方向）：

1. 第一行本地是三元：`progress > 0 ? 在读 · ${lastChapter} : 尚未开始阅读`；上游恒显示 `在读 · %s` 后面接 `durChapterTitle`。本地 `lastChapter` 来自 `durChapterTitle`（`readBookRow` 索引 7），语义对得上，**但「尚未开始阅读」这个分支上游没有**。改法：保留本地三元（它是更诚实的表达），只把后半段文案对齐；**不许硬改成恒显示「在读 ·」**。
2. 第二行本地已经有值：`最新 · ${lastChapter.length > 0 ? lastChapter : '尚无章节信息'}` —— 但 `lastChapter` 是「当前阅读章」，**不是上游的 `latestChapterTitle`（最新章节）**。`readBookRow` 索引 24 已经读出了 `latestChapterTitle`（`entry/src/main/ets/data/BookRepository.ets:940` 起的 `readBookRow`，字段在 `model/Book.ets` 里也有），**改成用它**；为空串时显示 `最新 · `（上游就是拼接空串）。这一个是本批**真正的**修法。
3. 第三行本地已实现三态（`private readStateLabel()`：`未读` / `已读完` / `已读 ${chapterIndex + 1} 章`），**与上游一致，不用改**。别再写成「没有三态」。

顺带两条颜色对齐：`共 N 章` 与读状态上游分别是 `primary` / `onSurfaceVariant`，本地两个都是 `themeColorAccent`；分隔竖线上游是 `onSurfaceVariant` 的 `AppText`，本地是 `#777B88` 硬编码。改成 `themeColorAccent` + `themeColorTextSecondary` + `themeColorTextTertiary`。

### 4.7 头部块：去掉硬编码底色与假占位

本地 `:444-518` 的 `Stack{ Column{ Blank().height(66) … }.backgroundColor('#55343845') }`：

1. `Blank().height(66)` 是**顶栏占位**，不是安全区 inset。批 3 已经拿到真实 `appTopInset`，这里改成 `Blank().height(64 + this.appTopInset)`。
2. `'#55343845'` 是硬编码紫灰。上游这一块**没有自己的底色** —— 底色来自 4.2 的渐变层（`BookInfoHeader` 的 `Brush.verticalGradient(Transparent → … → surface)`，是给整块头部用的，不是整页）。所以本地这一层**删掉 `backgroundColor`**，让渐变透上来。
3. 封面右侧三行文字（书名 23 / 作者 17 / 状态+来源）与上游一致，**不动**。
4. 标签行（category / groupNames / format / fileSize / customTags）与上游的「分组 + kindLabels」数据不同，**本地这套保留**，只在回报里注明上游那行只有分组与类型标签。


### 4.8 底部「阅读」按钮：常驻底栏 → FAB

上游（`BookInfoScreenContent` 的 `AppScaffold` 参数）：

```kotlin
floatingActionButton = {
    if (!state.privateLocked) {
        ExtendedFloatingActionButton(
            onClick = { onAction(BookInfoAction.ReadClick) },
            containerColor = colorScheme.primaryContainer,
            contentColor = colorScheme.onPrimaryContainer,
            icon = { AppIcon(Icons.Default.Book) },
            text = { AppText(R.string.reading) }
        )
    }
}
```

本地 `:620-628` 是 `Row{Blank(); Row{icon+文字}.width(104).backgroundColor('#46476B')}` 常驻底栏。

改成 FAB：`Stack({ alignContent: Alignment.BottomEnd })` 里放，`.margin({ right: 16, bottom: 16 + 底部安全区 })`，`Row{ AppGlyph + Text }`，`.height(56)`、`.borderRadius(16)`、`.backgroundColor(themeColorAccent)`、`.padding({ left: 16, right: 20 })`、`.shadow({ radius: 12, color: '#33000000', offsetY: 4 })`。

文字仍是「阅读」/「缺少正文」两态（本地已有这个判断）。**FAB 是浮动在内容上的**，所以 `LazyColumn`/`Scroll` 的底部 `contentPadding` 要留出 `88`（上游就是 `+88.dp`），否则最后一行内容被 FAB 盖住。

### 4.9 下拉刷新（可选，做之前先问）

上游内容区包了 `AppPullToRefresh(isRefreshing = isTocLoading, onRefresh = { onMenuAction(Refresh) })`。本地**详情页没有刷新**，唯一范例是 `pages/HomePage.ets:157` 的 `Refresh({ refreshing })` + `:279` `.refreshOffset(64).onRefreshing(...)`。

**本批默认不做**：刷新在本地等价于「重新解析目录」，而本地书目录是导入时一次性建好的，没有「重新拉取」的语义。硬加会变成一个点了没反应的按钮。**如果要做，必须先回答「本地刷新到底刷新什么」，答不上就不做，并在回报里写这一条未做及原因。**

### 4.10 验收

1. **动作卡 4 张**：书架/查看目录/换源/阅读记录，**没有第 5 张**。截图与上游对比。
2. **顶栏三按钮无圆底**（不再是 40×40 的 `#171820` 圆），点开更多是**卡片式菜单**（浅容器 + 深卡片 + 左对齐 + 有勾）。
3. **菜单项数**：至少 8 项（本批清单）；「独立关闭阅读记录」「删除提醒」「私密」三项在对应状态有 accent 色勾。
4. **点「编辑」跳到新页面**（批 5），不是浮窗。原浮窗代码（`:630-747`）已删净，`grep metadataEditorVisible` 应为 0。
5. **概要区没有进度条**；第二行显示的是**最新章节**（`latestChapterTitle`）而不是当前阅读章；第三行三态「未读 / 已读完 / 已读 N 章」与「共 N 章」按 accent + textSecondary 分色。
6. **背景向下渐变到页面底色**：滚到最底部时背景自然过渡到 `themeColorSurfacePrimary`，**不是一圈硬边界**。
7. **内容延展到状态栏**：状态栏文字浮在背景图上，顶栏透明；向上滚一点顶栏渐变实底。深色浅色各看一次。
8. 「阅读」按钮是右下角浮动的 FAB，滚到底部时最后一段简介不被它盖住。
9. 私密书进入（`isBookLocked`）时顶栏只剩返回键、FAB 不出现（对齐上游 `if (!state.privateLocked)`）。
10. 回归：从书架点进详情、返回，路由与返回栈正常（`pages/Index.ets:7832` 的 `handleSystemBack` 分支）。

## 批 5：书籍信息编辑页（新整页）

### 5.1 上游真身

`app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt`（578 行），骨架：

```kotlin
AppScaffold(
    topBar = {
        GlassMediumFlexibleTopAppBar(
            title = { AppText(R.string.book_info_edit) },        // 「书籍信息编辑」
            navigationIcon = { TopBarNavigationButton(onBack) },
            actions = { TopBarActionButton(Icons.Default.Save, onSave) },
            scrollBehavior = GlassTopAppBarDefaults.defaultScrollBehavior()
        )
    },
    content = { paddingValues ->
        BookInfoEditContent(
            modifier = Modifier.fillMaxSize().padding(paddingValues)
                .consumeWindowInsets(paddingValues).imePadding()
                .verticalScroll(rememberScrollState())
        )
    }
)
```

`BookInfoEditContent`（`:139-294`）`Column(padding 16.dp)` 自上而下：

1. `Row(spacedBy 16, CenterVertically)`：`CoilBookCover(width = 110.dp)` + `Column(weight 1f, spacedBy 8, CenterHorizontally)`：三个 `MediumOutlinedButton`（刷新封面 `ImageSearch` / 选文件夹 `FolderOpen` / 还原 `Replay`）+ `BookTypeDropdown`（三档 text / audio / image）；
2. `Spacer(16)`；
3. `BookKnowledgeEditCard`：标题「知识」+ `LazyRow(spacedBy 8)` 四个按钮（人物列表 / 关系网 / 世界知识 / 事件列表），`enabled = bookUrl.isNotEmpty()`；
4. `Spacer(16)`；
5. `SwitchSettingItem(fixed_book_type, description = fixed_book_type_summary)`；
6. `Spacer(16)`；
7. 若干 `AppTextField`：书名 / 作者 / 封面链接 / 书源分类（**readOnly**）/ 标签编辑器 / 内容简介 / 书籍备注，两两之间 `Spacer(8)`，全部 `backgroundColor = surfaceInput`。

中文文案（`values-zh-rCN/strings.xml` 逐字）：`书籍信息编辑` / `刷新封面` / `选择文件夹` / `还原封面` / `固定书籍类型` / `知识` / `人物列表` / `关系网` / `世界知识` / `事件列表` / `书名` / `作者` / `封面链接` / `书源分类` / `内容简介` / `书籍备注`。

### 5.2 本地能做的与不能做的

| 上游块 | 本地 | 做不做 |
| --- | --- | --- |
| 顶栏「书籍信息编辑」+ 返回 + 保存 | `AppTopBar`（`components/TopBar.ets`）可直接用，`actions` 里塞一个 `TopBarButton({ icon: 'profileSave' })` | **做** |
| 封面 110 宽 + 刷新/选文件夹/还原 | `BookCover`（`components/BookCover.ets` 339 行）可直接用；三个动作本地已有回调 `onChooseCover` / `onRestoreCover`（`:7295` / `:7312`）；「选文件夹」= 用 `picker.DocumentSelectMode.FOLDER`，本地先例 `data/ReaderFontRepository.ets:115-124` | **做**（选文件夹与「刷新封面」合并成一个动作：本地封面来自本地文件，没有「从网络刷新」） |
| `BookTypeDropdown` 三档 | 本地界面里是 `BookTypeChoice` 三枚横排 chip（`BookInfoPage.ets:828-839`） | **做**，改用批 1 的 `UiMenuPanel` 弹菜单（更贴上游 `ExposedDropdownMenuBox`） |
| 知识卡四个按钮 | **本地没有人物/关系网/知识/事件四项功能**（`grep` 定位：这是书源体系的一部分） | **不做**。改成一段说明文字「人物、关系网、世界知识、事件列表随在线书源接入」，或整块不出现 |
| 固定书籍类型开关 | 本地已有 `metadataFixedType` + `onSaveMetadata` 的 `metadataFixedType` 参数 | **做**（用批 2 的 `UiSwitch`） |
| 八个输入框 | 本地保存链路 `pages/Index.ets:7234 saveBookMetadata(title, author, category, description, remark, customTag, groupNames, bookType, metadataFixedType)` 已收 9 个参数 | **做**：书名 / 作者 / 分类 / 简介 / 备注 / 自定义标签 / 分组多选 / 书籍类型 |
| 封面链接输入框 | 本地封面是本地文件，无 URL | **不做** |
| 书源分类 readOnly | 本地 `book.category` 是导入时填的 | **做**，但可编辑（本地无书源，readOnly 没有意义） |

### 5.3 路由与接线

1. `entry/src/main/ets/model/Book.ets` 的 `export enum AppRoute` 加成员（照 `LOCAL_BOOK_IMPORT = 'localBookImport'` 的写法）：

```ets
BOOK_INFO_EDIT = 'bookInfoEdit',
```

2. `pages/Index.ets`：`import { BookInfoEditPage } from '../pages/BookInfoEditPage';`（放 `:33` 附近的 import 区）；
3. 跳转：`pages/BookInfoPage.ets` 的编辑回调里 `this.onOpenEditPage()`，Index 侧实现为

```ets
private openBookInfoEdit(): void {
  this.route = AppRoute.BOOK_INFO_EDIT;
}
```
4. `handleSystemBack()`（`:7832` 附近）加一支：`if (this.route === AppRoute.BOOK_INFO_EDIT) { this.route = AppRoute.BOOK_INFO; return true; }` —— **返回详情页，不是返回书架**；
5. 挂载（`:7990` 的 `else if` 链里）

```ets
} else if (this.route === AppRoute.BOOK_INFO_EDIT) {
  BookInfoEditPage({
    book: this.selectedBook,
    groups: this.bookGroups,          // 用 Index 里已有的分组源
    onBack: () => { this.route = AppRoute.BOOK_INFO; },
    onSave: (title, author, category, description, remark, customTag,
             groupNames, bookType, fixedType) =>
      this.saveBookMetadata(title, author, category, description, remark,
                           customTag, groupNames, bookType, fixedType),
    onChooseCover: () => this.chooseBookCover(this.selectedBook),
    onRestoreCover: () => this.restoreBookCover(this.selectedBook),
    onUnavailableAction: (message: string) => this.showUnavailableAction(message)
  });
}
```

`saveBookMetadata` 签名（`pages/Index.ets:7234`，9 参 + 返回 `Promise<boolean>`）与它内部对 `groupName` 的拼接（`groupNames.join('、')`，空则 `'本地未分组'`）**原样复用，不要重写**。

### 5.4 验收

1. 详情页点「编辑」→ **进入一个新页面**（顶栏标题「书籍信息编辑」、左上返回、右上保存），不是浮窗。
2. 改书名 → 点保存 → 回到详情页，**标题已经变了**；再返回书架，卡片上的书名也变了（证明写库真的落盘）。
3. 改作者、分类、简介、备注、自定义标签、分组各改一项并保存，逐项在详情页可见。
4. 固定书籍类型开关切换后保存，重进编辑页状态保持。
5. 点「还原封面」→ 封面回默认；点「替换封面」→ 打开选择器 → 选一张 → 详情页封面变了。
6. 书名清空后点保存 → **不能保存**，给出提示（`saveBookMetadata` 里已有这条判断，`onUnavailableAction('书名不能为空，未保存书籍信息')`）。
7. 系统返回键 → 回详情页（不是回书架）；再按一次 → 回书架。
8. 深色浅色各看一次，无白底白字 / 黑底黑字。
9. 输入框获得焦点时软键盘不遮住正在编辑的那个框（上游有 `.imePadding()`）。


## 批 6：推广到其余页面

批 1、批 2 的两个组件在批 4 / 批 5 里已经用真页面验证过，这一批把它们推到其余地方。**按文件一个一个来，每个文件改完就构建 + 上机看那一个页面，不许一次性全改。**

### 6.1 菜单：42 处 `bindMenu` 的迁移优先级

实测口径（HEAD `eaad7e4`）：`grep -rn 'bindMenu(' entry/src/main/ets --include=*.ets | wc -l` 得 43 行，其中 `pages/CustomThemePage.ets:222` 是注释行，**实际调用 42 处**。下表按文件分布，合计 42。

| 优先级 | 文件 | `bindMenu` 处数 | 理由 |
| --- | --- | --- | --- |
| 1 | `pages/BookInfoPage.ets` | 1（`:614`，批 4 已换） | 用户直接点名 |
| 2 | `pages/BookshelfPage.ets` | 8（`:1179` `:1184` `:1286` `:1587` `:2158` `:2212` `:2219` `:2232`） | 用户最常去的一页 |
| 3 | `pages/ProfileSubPages.ets` | 16 | 「我的」下的子页，用户在那儿挑设置 |
| 4 | `pages/CatalogPage.ets` | 3（`:608` `:630` `:755`） | 阅读时高频 |
| 5 | `pages/BookshelfManagePage.ets` | 4（`:516` `:621` `:625` `:653`） | 管理页 |
| 6 | `pages/SubscriptionSubPages.ets` | 2（`:93` `:225`） / `pages/SubscriptionPage.ets` 1（`:71`） | 订阅 |
| 7 | 其余单点（`pages/CustomThemePage.ets:242` `pages/DiscoverPage.ets:77` `pages/HomePage.ets:63` `pages/OtherSettingsPage.ets:204` `pages/ReaderMarkingEditor.ets:432` `pages/ReaderTextProcessingSheet.ets:214` `components/settings/UiDropdown.ets:82`） | 各 1 | `UiDropdown` 在批 1 已做；`CustomThemePage` 见下方注释 1 |

**注意两处特殊情况：**

1. `pages/CustomThemePage.ets:222` 有一条注释说明它用 `bindMenu(Array<MenuElement>)` 而**不是** `@Builder Menu`，因为「选项逐行不同」。迁到 `UiMenuPanel` 时要把 `Array<MenuElement>` 转成 `UiMenuItem[]`（`[{ key: x.id, title: x.label }]`），这段注释要一起更新。
2. `TopBarButton({ menuMode: true }).bindMenu(...)` 这种写法有 2 处（`pages/BookshelfPage.ets:2158`、`pages/HomePage.ets:63`），换成 `bindPopup` 后 **`menuMode: true` 必须保留**，否则内层手势抢不到点击。

**`pages/ReaderPage.ets` / `ReaderSettingsPage.ets` 里的菜单不在本批范围** —— 阅读菜单是深色专用、不跟随主题（`components/settings/UiSection.ets` 的注释里写明了「阅读菜单的 `MenuSettingSection` 不在范围内」）。动了会和阅读体验打架。

### 6.2 开关：31 处 `Toggle(Switch)` 的迁移

| 优先级 | 文件 | 处数 |
| --- | --- | --- |
| 1 | `components/settings/UiSwitch.ets`（批 2 已换） | 1 |
| 2 | `pages/OtherSettingsPage.ets` 经 `UiSwitch` 的 17 处（批 2 自动跟随） | 0 手工 |
| 3 | `pages/BookshelfPage.ets`（`:1202` `:1294` `:1303` `:1315` `:1612`） | 5 |
| 4 | `pages/ProfileSubPages.ets`（`:616` `:1343` `:2438` `:2638` `:3821` `:3826`） | 6 |
| 5 | `pages/BookInfoPage.ets`（`:666`，批 4 已换；`:325` `:679` 是 Checkbox 不换） | 1 |
| 6 | `pages/ReaderTextProcessingSheet.ets`（`:189` `:273` `:311`）/ `ReaderHighlightRuleSheet.ets`（`:231` `:554` `:637`） | 6 |
| 7 | `pages/ReaderSettingsPage.ets`（`:3773` `:3934`）/ `pages/ReaderPage.ets`（`:7568`） | 3 —— **本批不做**（阅读域，见禁止清单第 5 条） |
| 8 | `pages/ThemeSettingsPage.ets`（`:529` `:958`）2 / `BookshelfManagePage.ets:534` 1 / `AppBackupSettingsPage.ets`（`:396` `:448`）2 / `CustomThemePage.ets:261` 1 / `HomePage.ets:296` 1 / `ProfilePage.ets:47` 1 / `ReaderAloudSettingsPage.ets:138` 1 | 9 |
| 合计 | — | **31**（与全仓 `ToggleType.Switch` 的总数一致；另有 4 处 `Checkbox` 不换） |

第 7 档的 `ReaderSettingsPage` / `ReaderPage` 在**阅读域**，按禁止清单第 5 条不做 —— 所以本批实际手工迁移的是 31 − 1（`UiSwitch` 批 2 已换）− 1（`BookInfoPage` 批 4 已换）− 3（阅读域）= **26 处**。

**`ToggleType.Checkbox` 的 4 处（`pages/AppCoverSettingsPage.ets:472`、`pages/BookInfoPage.ets:325` `:679`、`pages/BookshelfManagePage.ets:490`）不要换** —— 复选框不是开关，上游的复选框是另一个组件（`ui/widget/components/checkBox/AppCheckbox`），用户说的是「开关按钮」。本批不动它们，在回报里说明。

### 6.3 验收

每改一个文件，就在设备上**把那一个页面的菜单和开关各点一遍**并截图。批末汇总：

1. 逐文件列出：改了几处菜单、几处开关、截图文件名。
2. 深色 + 浅色各截图至少各页面一张，确认没有白底白字。
3. 明确列出**没有迁的**（阅读菜单、复选框、以及任何你判断不该动的），并写理由。

## 交付方式

每批单独提交，commit message 按仓库习惯：

```
feat(ui): 卡片式菜单与自绘开关组件（批1/批2）
feat(ui): 打开边缘到边缘布局，内容延展到状态栏（批3）
feat(bookinfo): 详情页按上游还原——四张动作卡、透明顶栏、卡片式溢出菜单（批4）
feat(bookinfo): 书籍信息编辑独立成页（批5）
refactor(ui): 菜单与开关推广到其余页面（批6）
```

每批提交后在回报里写：

- 本批 commit 哈希；
- 上机看到什么（逐条对应验收项，哪条过、哪条没过）；
- **哪一条没验到**（比如孤儿页只能编译验证、某个入口点不到），写清原因；
- 有没有顺带发现但没改的问题。

## 禁止清单

1. **不许写「已完成」「已对齐上游」「已验证」「完整支持」**。
2. 不许把构建通过当设备验收通过。每条验收必须有设备上的现象（截图或 `dumpLayout` 数值）。
3. 不许为了凑项数**编造功能**。上游 19 项里本地做不了的（书源变量、WebDAV 重同步、拆分超长章节、清理缓存、日志）已经在 4.5 节逐条列出为什么不做，**照那张表做，不许自己加**。
4. 不许用 `git add -A`。
5. 不许改 `pages/ReaderPage.ets` / `ReaderSettingsPage.ets` 的阅读菜单与深色专用样式。
6. 不许把 `Toggle` 的 4 处 `Checkbox` 当成开关换掉。
7. 批 3 如果发现全屏布局把某些页面改坏了（顶栏压字、内容被状态栏盖住、双击返回失效），**停下，把坏在哪写清楚，不要硬推**。批 3 是全局改动，回退成本最低的做法是不提交。

## 完成态

**只有以下全部成立才算完成：**

1. `bindPopup` 上的菜单在深色与浅色下都是「浅容器 + 深卡片 + 左对齐 + 选中带勾」，且已覆盖批 6 表里的文件（阅读菜单与未列入的除外，需说明）。
2. 全仓 `Toggle` 的 `Switch` 形态已被自绘开关替换（除阅读菜单域），选中态滑块里有勾，整行可点。
3. 全部主页面内容延展到状态栏，顶栏不被状态栏压字，阅读器进出正常。
4. 详情页：动作卡 4 张、无进度条、顶栏透明三按钮无圆底、溢出菜单至少 8 项且带勾项正确、背景渐变到底、FAB 不遮内容。
5. 详情页「编辑」进入独立整页，保存后详情页与书架都更新。
6. 文档体检全过：`PYTHONIOENCODING=utf-8 python scripts/doc-links.py docs`（本任务不动文档时它也应保持 OK）。若本任务改了 `docs/parity/*.md`，另外跑 `python scripts/parity-pipes.py` 与 `python scripts/parity-rows.py --file <文件名>.md`（`--file` 接裸文件名）。
7. 每批都有 commit，且都推到了 `origin/main`（推送命令：`git -c http.proxy=http://127.0.0.1:7897 -c https.proxy=http://127.0.0.1:7897 push origin main`）。

