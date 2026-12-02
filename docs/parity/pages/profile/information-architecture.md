# 「我的」页 · 信息架构

> 这份文档回答一个问题：**「我的」这一页由哪几层组成、每层装什么、信息按什么规律排。**
> 它不是第二份差异表——逐属性像不像看 [`property-diff-profile.md`](property-diff-profile.md)，这里只讲结构。

---

## 〇、材料与边界

| 项 | 内容 |
| --- | --- |
| 结构依据 | [`property-diff-profile.md`](property-diff-profile.md) 的 129 条属性行（A 页面骨架 12 / B Web 服务块 19 / C 组标题与分组 18 / D 行体 19 / E 图标映射 18 / F 交互状态导航无障碍 18 / G 文案 25） |
| 上游源码 | `app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt` 304 行、`MyViewModel.kt` 101 行 |
| 本地源码 | `entry/src/main/ets/pages/ProfilePage.ets` 142 行（2 个 struct）、`entry/src/main/ets/pages/Index.ets:12337` 唯一渲染点、`:13229`–`:13457` 子页分发链 |
| 行号时点 | 上游 `bba5c64` 系列；本地 2026-11-25 复读，与属性表 2026-11-23 的快照**逐行一致**（`ProfilePage.ets` 仍 142 行） |
| 不覆盖 | 子页内部结构（`ProfileSubPages.ets` 的 13 个大页）、miuix 引擎分支（本仓对标 M3 引擎）、运行时观感 |

**结论符号沿用属性表**：`✓` 一致 / `⚠` 真差距 / `⚠*` 轻微。本文只在需要指向具体差异时用符号，多数段落只描述结构。

---

## 一、这一页是什么

### 1.1 页面类型

**全局功能入口页**，不是内容页。特征三条：

1. **自身不持数据**：13 个可点行全是导航，没有一条在本页展示业务数据（书签数、缓存大小、阅读时长都不在本页出现）。
2. **唯一的「值」是运行态**：Web 服务开/关，以及服务运行时它的地址。上游把这一个值放大成一整块带条件展开的控制区。
3. **深度为 1**：本页只向外跳，不向内嵌子列表；跳到哪一页由 13 个行各自决定，页与页之间没有共享状态。

### 1.2 入口与体量

| 项 | 值 |
| --- | --- |
| 进入方式 | 主界面底栏 tab，唯一渲染点 `pages/Index.ets:12337` `ProfilePage({ ... })` |
| 本页体量 | `pages/ProfilePage.ets` 142 行，2 个 struct：`ProfilePage`（:15）、`ProfileRow`（:99） |
| 上游体量 | `MyScreen.kt` 304 行（`MyScreen` :111 + `WebServiceSettingBlock` :255）、`MyViewModel.kt` 101 行 |
| 对外扇出 | **13 个出口**：12 个下游页面（12 个 `ProfileRoute`）+ 1 个退出；页面全部由 `Index.ets` 的 if 链承载 |
| 对内依赖 | 8 个 `@StorageProp` 主题色位 + 4 个排版常量 + 3 个组件（`AppTopBar`、`UiSwitchControl`、`AppGlyph`） |

### 1.3 与上游的对应关系

上游这一页是「一个 Composable + 一个 ViewModel」的 UDF 三元组：

| 角色 | 上游 | 本地 |
| --- | --- | --- |
| 视图 | `MyScreen.kt:111` `MyScreen(state, onIntent, onOpenSettings, onNavigateToChat, onNavigate)` | `ProfilePage.ets:15` `ProfilePage`（三个回调 `onOpenDetail` / `onExit` / `onUnavailableAction`） |
| 状态 | `MyUiState.kt` 2 字段（`isWebServiceRun`、`webServiceAddress`） | **无**（只有 1 个 UI 态 `collapsedHeader`） |
| 意图 | `MyIntent` 2 个（`ToggleWebService`、`StartWebService`） | **无** |
| 效果 | `MyEffect` 1 个（`RequestLocalNetworkPermission`） | **无** |
| 导航事件 | `PrefClickEvent` 14 个子类 | `ProfileRoute` 枚举（本页用 12 个）+ `onExit` |

视图层结构对得上，**状态与意图层整层缺失**——这一条决定了本页现在是「静态导航页」而上游是「带一个活控件的导航页」。

---

## 二、结构总图

### 2.1 上游

```text
AppScaffold                                  MyScreen.kt:119  nestedScroll + GlassMediumFlexibleTopAppBar
└─ Column  verticalScroll, padding(top = +16, bottom = 120)      :131-141
   ├─ SplicedColumnGroup(title = "")                            :142-152   ← 无标题组
   │  └─ WebServiceSettingBlock                                 :255-304
   │     ├─ SwitchSettingItem                                   :261-271   图标+标题+描述+开关（一行）
   │     └─ AnimatedVisibility(isWebServiceRun)                 :273-302   条件区
   │        └─ Row(End)  [SmallPlainButton, 12dp, SmallPlainButton]  :278-301
   ├─ SplicedColumnGroup(title = "规则")                          :154-191   5 行
   │  └─ ClickableSettingItem ×5                                :157-190
   └─ SplicedColumnGroup(title = "其它")                          :193-248   8 行
      └─ ClickableSettingItem ×8                                :196-247
```

### 2.2 本地

```text
Column                                        ProfilePage.ets:31
├─ AppTopBar(title='我的', collapsed)           :32-35   折叠由 :85-93 的 onScroll 布尔驱动
└─ Scroll(edgeEffect.Spring)  weight=1        :36      scrollBar Off
   └─ Column  padding 16/16/120, minHeight 100%  :84
      ├─ Column  圆角14, margin-bottom 13, bg surfaceElevated   :38-64   ← Web 块（无组标题）
      │  ├─ Row  [AppGlyph20 | Text×2 | UiSwitchControl(52×32)]  :39-49
      │  └─ Column [Row(End) [自绘按钮 ×2]]                     :50-63   ← 无条件渲染
      ├─ Text('规则')  14sp accent, margin left12/bottom8       :65
      ├─ Column  圆角14, bg surfaceSecondary [ProfileRow ×5]     :66-72
      ├─ Text('其它')  14sp accent, margin left12/top16/bottom8  :73
      └─ Column  圆角14, bg surfaceSecondary [ProfileRow ×8]     :74-83
```

### 2.3 两棵树对齐后的三条事实

1. **层级骨架一一对应**：都是「顶栏 → 滚动容器 → 三组 → 行」四层，组数与行数完全一致（3 组 / 14 行）。这是本页对得最齐的部分。
2. **分节手段不同**：上游靠 `SplicedColumnGroup`（组内行各自成 4dp 小卡 + 2dp 行距 + 主题可控分隔线）；本地靠「一个大圆角容器 + 恒画 1vp 分隔线」。同一层级，两种视觉语言。
3. **第三层缺一个成员**：上游的「组」是有标题、无标题、可覆盖圆角三态的一等成员；本地的组只是 `Column` 加了个圆角，没有组状态（不可配圆角、不可关分隔线、不可换背景类型）。

---

## 三、六层拆解

「我的」页可以切成六层，层的边界就是「谁负责给谁留位置」。

| 层 | 职责（这一层只回答什么） | 条目数 | 上游落点 | 本地落点 | 属性表分区 |
| --- | --- | --- | --- | --- | --- |
| L0 页面容器 | 页面占满窗口、背景、滚动回弹边界 | 1 | `MyScreen.kt:119` `AppScaffold` | `ProfilePage.ets:31` `Column` + `:94` 背景三层兜底 | A（12） |
| L1 顶栏 | 页面身份（标题）+ 收起形态 | 1 | `:124` `GlassMediumFlexibleTopAppBar` | `:32-35` `AppTopBar` | A、F |
| L2 内容区 | 滚动、左右边距、底部留白 | 1 | `:131-141` `Column(verticalScroll)` | `:36` `Scroll` + `:84` `Column.padding` | A |
| L3 分组 | 把行切成三块，给出「这是什么类」的标题 | 3 | `:142` / `:154` / `:193` `SplicedColumnGroup` | `:38` / `:66` / `:74` `Column` + `:65` / `:73` 组标题 | B、C |
| L4 行 | 一条可点或可拨的条目 | 14 | `SwitchSettingItem` ×1 + `ClickableSettingItem` ×13 | `ProfileRow` ×13 + Web 行内联 ×1 | B、D |
| L5 行内元素 | 图标、标题、描述、尾随控件 | 每行 3–4 个 | `SettingItem` 的 leading / headline / supporting / trailing | `:128-135` 的 `AppGlyph` / `Text` / `Image` / `UiSwitchControl` | D、E |

### 3.1 L0 · 页面容器：只做三件事

| 职责 | 上游 | 本地 |
| --- | --- | --- |
| 满窗 + 背景 | `AppScaffold` 默认容器背景（主题 `appBackground`） | `:94` 三层兜底：`themeAppBackground` 有图 → `Transparent`；`themePureBlack` → `#000000`；否则 `themeColorSurfacePrimary` |
| 回弹 | Compose 平台默认（本页无 overscroll 定制） | `:85` `edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` |
| 最小高度 | `fillMaxSize()` | `:84` `constraintSize({ minHeight: '100%' })` |

本层不承载任何业务信息，但**背景色位是分页视觉身份的根**：本地在这一层用 `themeColorSurfacePrimary`，而两组行用 `themeColorSurfaceSecondary`、Web 块用 `themeColorSurfaceElevated` —— 三个色位在同一页出现，见 7.3。

### 3.2 L1 · 顶栏：只有标题，没有动作

- **内容**：标题「我的」（上游 `stringResource(R.string.my)`，本地 `:33` 硬编码），无右侧动作（上游 `actions = {}`，本地不传 `actions`）。`✓`
- **形态**：上游是 Glass 族 Medium 折叠顶栏（玻璃材质 + 连续 `collapsedFraction`）；本地是 `AppTopBar`（M3 实色 + 布尔两态）。`⚠`
- **折叠驱动器**：上游由 `nestedScroll` 把滚动位移连续映射给顶栏；本地在 `:85-93` 用 `Math.abs(yOffset) > 70` 判布尔，再 `animateTo(springMotion(0.35, 0.86))` 补间。**本地只有上阈值、没有展开迟滞**（本仓其余 19 处是 `> 70 ? true : < 24 ? false`），在 70 附近来回滚会反复触发弹簧。`⚠`

这一层不参与信息组织，但它决定了「页头占多少高度」——而 L2 的上边距恰好少算了这一层之后的那 16dp（见 7.1）。

### 3.3 L2 · 内容区：三种边距

| 边距 | 上游 | 本地 |
| --- | --- | --- |
| 左右 | `adaptiveContentPadding` → M3 引擎 `16.dp` | `:84` `left: 16, right: 16` `✓` |
| 顶部 | 顶栏高度 + **再加 16dp**（`AdaptivePadding.kt:61-73` `adjustedTop = top + 16`） | 无额外顶部内边距（`AppTopBar` 之后直接是第一块）`⚠` |
| 底部 | `120.dp` | `:84` `bottom: 120` `✓` |

内容区本身不含信息，但顶部那 16dp 决定了「第一块离顶栏多远」——本地少这一层，观感上首块贴得更紧。

### 3.4 L3 · 分组：本页真正的信息组织者

三组，见第四节。要点：上游的组是**带状态的容器**（`SplicedColumnGroup` 有 `enableItemDivider` / `disableSplicedColumnGroupCornerRadius` / `overrideBaseCardCornerRadius` / `AppContainerBackgroundType.Large` 四个可配项），本地的组是 `Column` + 固定圆角 14 + 固定背景。

### 3.5 L4 · 行：14 条，两种性质

| 性质 | 条数 | 上游组件 | 本地实现 | 是否可点 |
| --- | --- | --- | --- | --- |
| **开关行** | 1（Web 服务） | `SwitchSettingItem`（`SettingItem` + `AdaptiveSwitch`） | `:39-49` 内联 `Row` + `UiSwitchControl` | 开关可拨、行不可点 |
| **入口行** | 13（规则 5 + 其它 8） | `ClickableSettingItem`（M3 引擎路由到 `SettingItem`） | `ProfileRow`（:99-139） | 整行可点，右箭头提示 |
| **按钮行** | 2（拷贝 URL、浏览器打开） | `SmallPlainButton` ×2，包在 `AnimatedVisibility` 里 | `:52-61` 自绘 `Row` | 可点，但都落 `onUnavailableAction` |

**按钮行不是独立层**：它在语义上属于「开关行打开后的二级操作」，上游用 `AnimatedVisibility(visible = isWebServiceRun)` 把它和开关绑成一块；本地把它写成了常驻兄弟节点。这是 L4 内部唯一的结构错位。

### 3.6 L5 · 行内元素：一条行里最多四个位置

```text
[leading 图标]  [headline 标题]        [trailing 控件]
                [supporting 描述]
```

| 位置 | 上游 | 本地 | 说明 |
| --- | --- | --- | --- |
| leading | `Icon(imageVector, tint = onSurfaceVariant)`，M3 默认 24dp | `AppGlyph(glyphSize: 20)` 外套 34×34 的 `Stack`，`tint` 硬编码 `#C5C7D0` | 图形 20 vs 24；容器 34 是本地自加 |
| headline | `titleMedium` 16sp **Medium** | `:131` 16sp **Normal** | 字号同、字重差一档 |
| supporting | `bodySmallEmphasized` 12sp Medium，`onSurface` 70% alpha | `:132` 12sp Normal，`themeColorTextTertiary` | 字重差一档、色源不同 |
| trailing | 入口行是 `ChevronRight` 24dp；开关行是 M3 Switch | 入口行是 `reader_next` 位图 16×16 + `#AEB0BA`；开关行是 `UiSwitchControl` 52×32 | 尺寸与实现都不同 |

**描述位是条件位**：13 个入口行里只有「书源管理」传了 `detail`，其余 12 行 `detail: ''`，由 `:132` 的 `if (this.detail.length > 0)` 跳过渲染。上游同一条规则（`SettingItem.kt:124` 判 `description != null`）。`✓`

---

## 四、分组语义：为什么是三组，为什么这么排

### 4.1 三组不是按「功能多不多」切的

| 组 | 标题 | 条数 | 划分依据（从内容反推） |
| --- | --- | --- | --- |
| 组 1 | **无标题** | 1 行开关 + 2 按钮 | **状态型控制**。它是「一个开关及其从属操作」，不是「一类功能入口」。给标题反而错位——上游用 `title = ""` 明确表达这一点 |
| 组 2 | 规则 | 5 | **内容处理流水线**，按数据流从上游到下游排 |
| 组 3 | 其它 | 8 | **全局单例功能 + 数据归档 + 元信息 + 退出**，按使用频率与危险度排 |

### 4.2 规则组的顺序是一条流水线

```text
书源管理  →  替换净化  →  TXT 目录规则  →  字典规则  →  标签规则
  ↓源          ↓清洗         ↓分章           ↓查词         ↓标注
外部内容     进入正文       变成章节        词典释义       高亮标签
```

五行的顺序不是随意的：它按「一本书进到应用里之后被加工的五道工序」排列。改顺序会破坏这条隐含的阅读线索。本地顺序与上游一致（`:67`–`:71`）。`✓`

### 4.3 其它组的顺序是「常用 → 少用 → 危险」

| 位置 | 行 | 语义 |
| --- | --- | --- |
| 前 2 | AI 对话、设置 | 高频入口，放最上面 |
| 中 4 | 书签、阅读记录、缓存管理、文件管理 | 数据归档类，按「内容 → 记录 → 占用 → 磁盘」排 |
| 后 2 | 关于、退出 | 元信息与终局操作，放最下 |

「退出」永远在最后一行，这是把危险操作与日常入口分开的最朴素手段。本地 `:82` 与上游 `:241-247` 一致。`✓`

### 4.4 组的边界之后还有一条隐含规则：组标题只在有分类含义时出现

上游三组里只有两组有标题。这不是遗漏——**标题是分类的声明**，第一组不需要声明分类，因为它的成员不是「一类」，而是「一个控件的整体」。

本地守住了这条：`:38-64` 的 Web 块没有组标题，`:65`「规则」与 `:73`「其它」有。`✓` 这是本页结构层面对得最准的一处。

---

## 五、条目矩阵：14 行各是什么

### 5.1 主表

| # | 组 | 标题 | 描述 | 上游图标 | 本地图标 | 本地目标 | 行号 | 行为 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | ① 无标题 | Web 服务 | 有（固定一句） | `Filled.Web` | `profileWeb` ✓ | 开关，无外跳 | `:39-49` | **无功能**：`checked` 写死 `false`，拨了弹「Web 服务尚未迁移」 |
| 2 | ② 规则 | 书源管理 | 有（新建 · 导入 · 编辑或管理书源） | `Filled.Source` | `profileSource` ✓ | `BOOK_SOURCE_MANAGE` | `:67` | 真动作 |
| 3 | ② 规则 | 替换净化 | 无 | `Filled.FindReplace` | `profileFindReplace` ✓ | `REPLACE_RULES` | `:68` | 真动作 |
| 4 | ② 规则 | TXT 目录规则 | 无 | `AutoMirrored.Filled.Rule` | `profileRule` ✓ | `TXT_TOC_RULES` | `:69` | 真动作 |
| 5 | ② 规则 | 字典规则 | 无 | `AutoMirrored.Filled.LibraryBooks` | `navBookshelfFilled` ⚠* | `DICTIONARY_RULES` | `:70` | 真动作 |
| 6 | ② 规则 | 标签规则 | 无 | `Filled.Sell` | `profileSell` ✓ | `HIGHLIGHT_TAG_RULES` | `:71` | 真动作 |
| 7 | ③ 其它 | AI 对话 | 无 | `Filled.AutoAwesome` | `profileAutoAwesome` ✓ | `AI_CHAT` | `:75` | 真动作 |
| 8 | ③ 其它 | 设置 | 无 | `Filled.Settings` | `profileSettings` ✓ | `APP_SETTINGS` | `:76` | 真动作 |
| 9 | ③ 其它 | 书签 | 无 | `Filled.Bookmark` | `profileBookmark` ✓ | `ALL_BOOKMARKS` | `:77` | 真动作 |
| 10 | ③ 其它 | 阅读记录 | 无 | `Filled.History` | `profileHistory` ✓ | `READ_RECORDS` | `:78` | 真动作 |
| 11 | ③ 其它 | 缓存管理 | 无 | `Filled.Download` | `profileDownload` ✓ | `CACHE_MANAGEMENT` | `:79` | 真动作 |
| 12 | ③ 其它 | 文件管理 | 无 | `Filled.Folder` | `profileFolder` ✓ | `FILE_MANAGER` | `:80` | 真动作 |
| 13 | ③ 其它 | 关于 | 无 | `Filled.Info` | `profileInfo` ✓ | `ABOUT` | `:81` | 真动作 |
| 14 | ③ 其它 | 退出 | 无 | `AutoMirrored.Filled.ExitToApp` | `profileExitToApp` ✓ | `onExit()`（无 route） | `:82` | 真动作，无二次确认 |

读法：**13 行真动作 + 1 行无功能**。断的不是入口，是唯一那个开关。

### 5.2 二级操作（Web 块内，不属于 14 行）

| 按钮 | 上游图标 | 本地图标 | 上游动作 | 本地动作 |
| --- | --- | --- | --- | --- |
| 拷贝 URL | `Filled.ContentCopy`（复制） | `profileContentPaste` **图形是粘贴** ⚠ | `CopyUrl(uiState.webServiceAddress)` | `onUnavailableAction('Web 服务尚未迁移')` |
| 浏览器打开 | `Filled.OpenInBrowser`（24 网格） | `web` → `app_web.svg`（**960 网格**）⚠ | `OpenUrl(uiState.webServiceAddress)` | 同上 |

这两个按钮在本地上游都没有功能，成因与开关相同——**下面没有 Web 服务对象**。

### 5.3 信息密度

| 指标 | 上游 | 本地 |
| --- | --- | --- |
| 行数 | 14（含 1 开关） | 14（含 1 开关）+ 2 个常驻按钮 |
| 有描述的行 | 1（书源管理）+ 开关行会变 | 1（书源管理）+ 开关行固定 |
| 有尾随控件 | 1 开关 + 13 箭头 | 1 开关 + 13 箭头 |
| 可点目标 | 16（14 行 + 2 按钮） | 16（14 行 + 2 按钮） |
| 一屏是否放得下 | 未实测 | 未实测 |

---

## 六、导航模型

### 6.1 上游：一个事件对象，14 个子类

整页只向外部发一种东西——`PrefClickEvent`（`MyViewModel.kt:25-40`）：

| 子类 | 带参数 | 由谁发 |
| --- | --- | --- |
| `CopyUrl(url)` | 是，`webServiceAddress` | 拷贝 URL 按钮 `:286` |
| `OpenUrl(url)` | 是，`webServiceAddress` | 浏览器打开按钮 `:296` |
| `ToggleWebService` | 否 | 开关 `:270` 经 `onIntent(MyIntent.ToggleWebService)` |
| `StartActivity(Class)` | 是，Activity 类 | 文件管理 `:231` |
| `ExitApp` | 否 | 退出 `:245` |
| `OpenBookSourceManage` / `OpenReplaceRules` / `OpenTxtTocRule` / `OpenDictRule` / `OpenHighlightTagRule` / `OpenAllBookmark` / `OpenReadRecord` / `OpenBookCacheManage` / `OpenAbout` | 否（9 个 object） | 对应的 9 个入口行 |

**关键结构点：事件对象可以带参数。** `CopyUrl(url)` 与 `OpenUrl(url)` 把「服务地址」这个值从状态层送进导航层；本地的 `ProfileRoute` 是纯枚举，装不下参数。

### 6.2 本地：三个回调 + 一个枚举

| 通道 | 声明 | 用途 |
| --- | --- | --- |
| `onOpenDetail(destination: ProfileRoute)` | `ProfilePage.ets:24` | 12 个入口行 |
| `onExit()` | `:25` | 退出 |
| `onUnavailableAction(message: string)` | `:26` | Web 块三处占位 |

`ProfileRoute` 枚举共 **38 个值**（`model/Book.ets:262-302`），本页只用其中 12 个，其余 26 个是设置页与各编辑器内部的路由（`APP_THEME_SETTINGS`、`REPLACE_RULE_EDIT` 等）。**枚举是全应用共用的一张路由表，本页只是它的一个消费者。**

### 6.3 14 行的完整映射

| 行 | 上游事件 | 本地 route | 承载组件 | `Index.ets` 分发行 |
| --- | --- | --- | --- | --- |
| Web 开关 | `MyIntent.ToggleWebService` | —（无 route） | — | — |
| 书源管理 | `OpenBookSourceManage` | `BOOK_SOURCE_MANAGE` | `BookSourceManagePage` | `:13229` |
| 替换净化 | `OpenReplaceRules` | `REPLACE_RULES` | `ReplaceRulesPage` | `:13254` |
| TXT 目录规则 | `OpenTxtTocRule` | `TXT_TOC_RULES` | `TxtTocRulesPage` | `:13310` |
| 字典规则 | `OpenDictRule` | `DICTIONARY_RULES` | `DictionaryRulesPage` | `:13330` |
| 标签规则 | `OpenHighlightTagRule` | `HIGHLIGHT_TAG_RULES` | `HighlightTagRulesPage` | `:13343` |
| AI 对话 | `onNavigateToChat`（独立回调） | `AI_CHAT` | `AiChatPage` | `:13454` |
| 设置 | `onOpenSettings`（独立回调） | `APP_SETTINGS` | `AppSettingsHomePage` | `:13457` |
| 书签 | `OpenAllBookmark` | `ALL_BOOKMARKS` | `AllBookmarksPage` | `:13356` |
| 阅读记录 | `OpenReadRecord` | `READ_RECORDS` | `ReadRecordsPage` | `:13359` |
| 缓存管理 | `OpenBookCacheManage` | `CACHE_MANAGEMENT` | `CacheManagementPage` | `:13391` |
| 文件管理 | `StartActivity(FileManageActivity)` | `FILE_MANAGER` | `FileManagerPage` | `:13431` |
| 关于 | `OpenAbout` | `ABOUT` | `AboutAppPage` | `:13446` |
| 退出 | `ExitApp` | —（走 `onExit`） | 退出应用 | — |

上游把 AI 对话与设置**单独走回调**（`onNavigateToChat` / `onOpenSettings`），没有塞进 `PrefClickEvent` —— 因为它们是「切到别的顶层页面」，与「在设置栈里压一页」不是同一种导航。本地把两者都收进 `ProfileRoute`，抹平了这个语义差。

### 6.4 三条结构性差异

1. **事件不可参数化**：本地 route 是枚举，没有载荷。要接 Web 服务时，「把地址拷到剪贴板」这个动作需要新开一条回调或给 route 加参数结构。
2. **返回没有刷新通道**：上游有 `FlowEventBus` 的 `EventBus.WEB_SERVICE`（`MyViewModel.kt:68-82`），从任何地方改服务状态都能回推本页。本地 `@State` 只有 `collapsedHeader`，子页返回后本页不会重新取值——**当前没有可刷新的东西，但结构上也没留位置**。
3. **`onUnavailableAction` 是本地新增的第四通道**：上游没有对应物（上游所有点击都有真动作）。它现在挂在 Web 块三处，是「未实现」的显式出口。

---

## 七、视觉节奏：信息架构的空间语言

信息架构不只在「分几组」，还在「组与组之间留多少、行与行之间留多少」。**等距的留白暗示同级，加倍的留白暗示新分类。**

### 7.1 竖向间距栈

| 位置 | 上游 | 本地 | 语义 |
| --- | --- | --- | --- |
| 顶栏 → 首块 | 顶栏高 + **16dp**（`AdaptivePadding.kt:61-73`） | **0**（`AppTopBar` 之后直接第一块） | 页头与内容的分离度 |
| 组内上/下内边距 | `8dp + 8dp`（`SplicedColumnGroup.kt:81`） | 组 1 有 `margin(bottom: 13)`；组 2/3 无 | 组自身的呼吸 |
| 组与组之间 | 16dp（前组 bottom 8 + 后组 top 8） | 组 1→组 2 是 13；组 2→组 3 靠标题 `margin(top: 16)` | **这是「新分类开始」的信号** |
| 组标题与组体 | `bottom = 8dp` | `bottom: 8` ✓ | — |
| 组标题左缩进 | 16dp | 12dp ⚠ | 标题与组体是否对齐 |
| 行与行之间 | `Arrangement.spacedBy(2.dp)`（`:129`） | **0**（行直接相邻，靠 1vp 分隔线） | 行是否被视为独立个体 |
| 行内标题-描述 | `spacedBy(2.dp)` | `margin(top: 4)` ⚠ | 两行文本的黏合度 |

**本地的问题不是「间距不对」，是「间距不承担语义」**：组 1 的 13 是一个上游不存在的数值，组 2 到组 3 的间隔靠标题的单侧 margin 撑，而组内行距是 0 —— 于是「组内」和「组间」的视觉差只有「有没有标题」这一条线索。

### 7.2 行的规格

| 规格 | 上游 | 本地 |
| --- | --- | --- |
| 行是独立卡片 | 是：4dp 圆角 + `surfaceContainerLow`（`SettingItem.kt:73-80`） | 否：透明行 + 1vp 分隔线 |
| 单行高度 | `ListItem` 默认 `minHeight` 56dp | 约 50vp（图标容器 34 + padding 8+8） |
| 双行高度 | 默认 72dp | 仍约 50vp（不随内容变高） |
| 左右内边距 | 16dp 起（ListItem 默认） | 14vp ⚠ |
| 分隔线 | 主题可控（`enableItemDivider`）、居中、按百分比收窄、圆角 | 恒画、左 48 右 14 缩进、直角、1vp 固定 |
| 分隔线颜色 | `itemDividerColor` 或 `Gray@30%` | 用**页面背景色位** `themeColorSurfacePrimary` 反扮 |

这条是整页观感差异的根：**上游看起来是一叠小方块，本地是一条长条。** 分节靠留白（2dp 缝 + 卡片圆角），本地靠线。

### 7.3 色位：同一页出现三套背景

| 区块 | 上游色位 | 本地色位 | 备注 |
| --- | --- | --- | --- |
| 页面 | 主题 `appBackground` | `themeColorSurfacePrimary`（+ 纯黑 / 自定义图兜底） | 一致量级 |
| 组容器（纯色） | `AppContainerBackgroundType.Large` | 组 1 `themeColorSurfaceElevated`；组 2/3 `themeColorSurfaceSecondary` | **同页两套组背景** ⚠ |
| 行卡片 | `surfaceContainerLow` | 无（透明） | 上游行比组再深/浅一档 |
| 行内图标 | `onSurfaceVariant` | `#C5C7D0` 硬编码 | 夜间不变色 |
| 行内箭头 | `onSurfaceVariant` | `#AEB0BA` 硬编码（**另一个灰**） | 同一行两个灰 ⚠ |
| 行标题 | `onSurface` | `themeColorTextSecondary` | 取的是次级文字 |
| 行描述 | `onSurface` 70% alpha | `themeColorTextTertiary` | 三级文字 |
| 组标题 | `primary` | `themeColorAccent` ✓ | 等价 |

**结构性后果**：主题换色时，Web 块与两组行会**分开变**（三套兜底逻辑、两个色位），而硬编码的灰根本不变。信息架构上，这三块本来同级，视觉上却像三个来源。

### 7.4 字体层级

| 文本 | 上游 | 本地 |
| --- | --- | --- |
| 页面标题 | M3 Medium top app bar 默认（22sp） | `AppTopBar` 内部固定 |
| 组标题 | `labelLarge` 14sp Normal | 14sp（`PROFILE_SECTION_TITLE_SIZE`）✓ |
| 行标题 | `titleMedium` 16sp **Medium** | 16sp **Normal** ⚠ |
| 行描述 | `bodySmallEmphasized` 12sp **Medium** | 12sp **Normal** ⚠ |
| 按钮文字 | `labelMedium`（`SmallPlainButton.kt:43`） | `BODY_SMALL` ⚠ |

字号全部对上，**字重整体轻一档**：上游行标题与描述都是 Medium，本地两处都是 Normal。IA 上这意味着「主信息」与「辅助信息」的强弱对比比上游弱。

---

## 八、状态层：这一页唯一「活」的信息在哪

### 8.1 上游的五件套

| 构件 | 内容 | 位置 |
| --- | --- | --- |
| `MyUiState` | `isWebServiceRun`、`webServiceAddress` | `MyViewModel.kt:20-23` |
| `MyIntent` | `ToggleWebService`、`StartWebService` | `:42-47` |
| `MyEffect` | `RequestLocalNetworkPermission` | `:49-52` |
| 初始化 | 从 `WebService.isRun` / `hostAddress` 取值 | `:58-63` |
| 订阅 | `FlowEventBus.with(EventBus.WEB_SERVICE)` 回推 | `:68-82` |
| 意图处理 | `ToggleWebService` 三分支：运行中→停；已授权→启；未授权→发权限 effect | `:84-99` |

### 8.2 这些状态改变了哪些信息

| 状态 | 影响的信息 | 只有在有状态时才成立的结构 |
| --- | --- | --- |
| `isWebServiceRun = false` | 描述显示固定文案；按钮区消失 | 描述位是**动态位**（可显示两种内容之一） |
| `isWebServiceRun = true` | 描述变成**服务地址**；按钮区展开 | 按钮区是**从属区**（依附开关存在） |
| `webServiceAddress` | 拷贝/打开两个按钮的参数 | 导航事件**可带载荷** |

### 8.3 本地的情况

- `@State` 只有 `collapsedHeader`（`:27`），与业务无关，只驱动顶栏。
- 描述位是常量，按钮区无条件渲染 —— 不是「画错了」，是**没有可以驱动它们的值**。
- 三个点击落到 `onUnavailableAction`，这条通道在上游不存在。

**结论**：本页的 IA 目前是**纯静态树**：层级、条目、文案、顺序全对，缺的是「一层会变的信息」。补这一层不是改 UI，而是先要有 `WebService` 这个对象。

---

## 九、五条结构性结论

1. **骨架全对，活体全无。** 3 组 / 14 行 / 顺序 / 文案 / 组标题有无 —— 结构与上游一致；唯 1 个开关与它带出的 2 个按钮是空的，根因不在本页（`WebService` 全仓零实现）。
2. **组是一等公民还是 `Column`，决定了两页的观感。** 上游的组带四个可配项（分隔线开关、两档圆角覆盖、容器背景类型），本地的组没有任何状态，圆角与背景写死。
3. **行不是卡片是第二个观感根因。** 上游行 = 4dp 小卡 + 2dp 缝；本地行 = 透明行 + 1vp 线。分节手段从「留白」退化成「线」。
4. **文案与图标在本地被耦合。** `getGlyphName()`（`:110-125`）用中文标题字符串分派图标，13 个 `if (this.title === '…')` + `return 'book'` 兜底。IA 视角下，「图标」本该是与「文案」并列的独立维度，本地把它变成了文案的函数。
5. **同一页三套背景逻辑。** 页面 1 套、组 1 一套、组 2/3 一套，另加两个硬编码灰 —— 三个同级区块因此看起来不同级。

---

## 十、目标 IA（若要重建，结构上应长这样）

只列结构目标，不写实现步骤。

| 层 | 目标 |
| --- | --- |
| L0/L2 | 顶栏之后补 16vp 顶部内边距；背景只保留一条兜底链 |
| L1 | 折叠改为「上阈值 + 下迟滞」两段判定（本仓其余 19 处已有范式） |
| L3 | 三组都用同一个分组容器（本仓已有 `components/ThemeGroupColumn.ets`），组的圆角/分隔线/背景由主题键决定，不由页面写死 |
| L4 | 行恢复成 4dp 圆角 `surfaceContainerLow` 小卡 + 2dp 行距；改回卡片后，1vp 分隔线应留给主题开关控制而非恒画 |
| L4 | 按钮区回归「开关的从属区」：只在运行时出现，带纵向展开/收起 |
| L5 | 图标与文案解耦（行自己传图标名，不按标题分派）；图标 24、尾随箭头 24、tint 走主题 |
| L5 | 行标题与描述的字重补到 Medium |
| 状态 | 补一层 `WebService` 状态（运行态 + 地址），描述位动态、按钮参数化 |
| 导航 | 事件可带载荷（或给对应动作单独开回调），别把「拷贝地址」挤进纯枚举 route |

---

## 十一、与其它页的一致性

| 对比项 | 本页 | 仓内现状 |
| --- | --- | --- |
| 分组容器 | 自绘 `Column` + 圆角 14 | `components/settings/ThemeGroupColumn.ets` 里的 `ThemeGroupColumn` / `ThemeGroupItem` 已存在，目前只有 `pages/ThemeSettingsPage.ets`（9 处）与 `pages/AppBackupSettingsPage.ets`（3 处）在用；本页未引用 |
| 组圆角 | 写死 14 | 主题有 `themeGroupRadius` 三档（关闭 / 基础卡 / 16），本页不读 |
| 设置行组件 | 自绘 `ProfileRow` | `components/settings/` 下有 `UiAction` / `UiChoice` / `UiSwitch` / `UiSection` 等行与分组控件；本页未引用 |
| 图标色 | 硬编码 `#C5C7D0` / `#AEB0BA` | 仓内多数页已改引主题色位；本页两处硬编码 |
| 文案 | 硬编码中文 25 处 | 仓内无 i18n 体系（不构成本页独有问题） |

一句话：**这一页用自绘件完成了与上游同构的骨架，代价是与本仓已有的分组/行组件体系脱钩。** 这也是它成了「同一主题下看起来像另一个应用」的原因之一。

---

## 十二、事实边界

- **本文不判断该不该改、什么时候改。** 只描述结构现状与目标形态。
- **没上机。** 全部结论来自源码静态比对；折叠手感、「一叠小卡 vs 一条长条」的实际观感强度未抓帧验证。
- **上游只比 M3 引擎。** 上游 `if (miuix)` 分支（`ArrowPreference` 等）未纳入——本仓对标基础包 M3 引擎。
- **子页未覆盖。** `ProfileSubPages.ets` 里有 11 个页面级 `export struct`（书源管理、替换净化、TXT 目录、字典、标签、书签、阅读记录、缓存、About、设置首页、AI 对话）+ 3 个编辑页；文件管理是独立文件 `pages/FileManagerPage.ets:19`。这些子页各有自己的 IA，不在本文范围。
- **行号时点**：本页 2026-11-25 实测（`ProfilePage.ets` 142 行、`Index.ets` 分发链 `:13229`–`:13457`）；属性表为 2026-11-23 快照，两轮一致。
- **硬编码中文实测 22 个不同串 / 出现 37 处**（脚本按行抓 `'…'` 中含汉字的字面量）：其中 13 处在 `getGlyphName()`（`:111-123`）里复写行标题常量，9 处颜色常量是十六进制不是文案。用户可见的不同文案 22 条，含本地独有的「Web 服务尚未迁移」（出现 3 次）。
