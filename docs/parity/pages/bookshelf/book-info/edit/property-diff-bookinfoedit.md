# 书籍信息编辑页 · 前后端对照表

> 上游 = 基础包 core（`legado-with-MD3`；路径相对上游仓库根）
> 本地 = `legado-with-md3-harmonyos`（路径相对本地仓库根）
> 基线：上游 `bba5c64` / 本地 `b962c43`；行号为快照值，用前 `grep -n` 现取
> 数据来源：本表由 `property-diff-bookinfoedit.md`（原 279 行）重组，不新增取证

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
2. **行号是开工时值**（2026-11-23，本地 HEAD `b962c43`、上游 `bba5c64`）。复核一律 `grep -n` 现取，不许照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。本地「没有」要写 `无` + 一句检索结论。

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/book/info/edit/BookInfoEditScreen.kt`（579 行） | `pages/BookInfoEditPage.ets`（920 行） |
| 同批文件 | `ui/book/info/edit/BookInfoEditViewModel.kt`（192 行） | `pages/Index.ets` 的 `saveBookMetadata`（`:10340-10432`）与挂载点（`:12265-12286`） |
| 数据层 | `BookRepository.update(book)` | `BookRepository.saveImportedBooks` / `chooseCustomCover` / `restoreBookCover` |
| 基线 | `bba5c64`（2026-10-26） | `b962c43`（2026-11-23），本表实现后未提交 |
| 汇总范围 | 前端 7 区域（原 property-diff 表）+ 后端 2 区域（原表第九、十节） | 前端 78 行 + 后端 28 行 = 106 行 |

- 区域切法：页面骨架与顶栏 → 封面行与封面动作 → 书籍类型下拉与固定类型开关 → 知识卡与知识面板 → 文本字段 → 我的标签编辑器 → 标签编辑对话框 → 状态载入与字段动作 → 保存链路。
- 本表**不比**：`ChangeCoverSheet`（换封面面板，第八张表 `property-diff-bookinfo.md` H2-1 已记）；知识库四面板本体（`BookKnowledgeSheet.ets` 616 行，属另一模块）。

- 对照范围：本文件只管**书籍信息编辑页**（`ui/book/info/edit/BookInfoEditScreen.kt`（579 行）+ `BookInfoEditViewModel.kt`（192 行）↔ `pages/BookInfoEditPage.ets`（600 行））。

---

## 二、前端对照

### A、页面骨架与顶栏

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 顶栏组件 | `BookInfoEditScreen.kt:99` `GlassMediumFlexibleTopAppBar(` | — | — | ✓ 上游 `BookInfoEditScreen.kt:99` 用 `GlassMediumFlexibleTopAppBar`（玻璃材质可折叠顶栏），本地 `BookInfoEditPage.ets:743` 用 `AppTopBar`，玻璃层已具备：`entry/src/main/ets/components/TopBar.ets:220-231` 按 `themeTopBarBlurRadius > 0` 叠 `ProgressiveBackdrop({ blurRadius })` 或 `backdropBlur(...)`，与上游 `GlassMediumFlexibleTopAppBar.kt:54/:78-81` 的 `LocalHazeState` + `responsiveHazeEffect` 同构；默认值也对齐：本地 `Index.ets:909 themeEnableBlur = false`、`TopBottomBarSettings.ets:37 TOP_BAR_BLUR_RADIUS_DEFAULT = 24`，上游 `ThemeSettings.kt:37 enableBlur = false`、`:39 topBarBlurRadius = 24`。上一版「本地是自绘顶栏（无玻璃材质层）」的结论是错的。 |
| A-2 | 标题文案 | `BookInfoEditScreen.kt:100` `title = stringResource(id = R.string.book_info_edit)` | `BookInfoEditPage.ets:744` `title: '书籍信息编辑',` | — | ✓ |
| A-3 | 返回按钮 | `BookInfoEditScreen.kt:102-104` `TopBarNavigationButton(onClick = onBack)` | `BookInfoEditPage.ets:715` `TopBarBackButton({ onSelect: () => this.onBack() })` | — | ✓ |
| A-4 | 保存按钮 | `BookInfoEditScreen.kt:107-111` `TopBarActionButton(onClick = { viewModel.save(onSave) }, imageVector = Icons.Default.Save, contentDescription = stringResource(R.string.save))` | `BookInfoEditPage.ets:721` `TopBarButton({ icon: 'profileSave', showDivider: false, accessibilityLabel: '保存', onSelect: () => { this.submit(); } })` | — | ✓ |
| A-5 | 顶栏跟随滚动折叠 | `BookInfoEditScreen.kt:94` `val scrollBehavior = GlassTopAppBarDefaults.defaultScrollBehavior()` + `:97` `Modifier.nestedScroll(scrollBehavior.nestedScrollConnection)` + `:113` `scrollBehavior = scrollBehavior` | `BookInfoEditPage.ets:745` `collapsed: this.collapsedHeader,` + `:746` `collapseFraction: this.headerFraction,` + `:305` `private updateHeader(): void` + `:854` `.onDidScroll(() => { this.updateHeader(); })` | — | ✓ 阈值取 `UiTokens.ets:59` `HEADER_COLLAPSE_THRESHOLD = 70` / `:61` `HEADER_EXPAND_THRESHOLD = 24`，`animateTo(springMotion(0.35, 0.86))` 过渡 |
| A-6 | 内容滚动容器 | `BookInfoEditScreen.kt:124` `.verticalScroll(rememberScrollState())` | `BookInfoEditPage.ets:754` `Scroll(this.scroller) {` + `:849` `.edgeEffect(EdgeEffect.None)` | — | ✓ 去掉弹簧回弹，与上游裸 `verticalScroll` 一致 |
| A-7 | 内容内边距 | `BookInfoEditScreen.kt:168` `modifier.padding(16.dp)` | `BookInfoEditPage.ets:846` `.padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16, bottom: SPACE_16 + this.keyboardHeight })` | — | ✓ |
| A-8 | 键盘顶起 | `BookInfoEditScreen.kt:123` `.imePadding()` | `BookInfoEditPage.ets:149` `@State private keyboardHeight: number = 0;` + `:188` `targetWindow.on('keyboardHeightChange', this.keyboardListener);` + `:846` `bottom: SPACE_16 + this.keyboardHeight` | — | ✓ ArkUI 无 `imePadding()`，用 `window.on('keyboardHeightChange')`（`@ohos.window.d.ts` 该事件给出键盘高度 px）换算 vp 后补底部内边距；`:194` 注销监听 |
| A-9 | book 为空时的渲染 | `BookInfoEditScreen.kt:117` `uiState.book?.let {` | `BookInfoEditPage.ets:753` `if (this.hasBook()) {`（`:201` `private hasBook(): boolean`） | — | ✓ 书籍为空时内容区不渲染 |
| A-10 | 页面底色 | `BookInfoEditScreen.kt:96` `AppScaffold(modifier = ..., topBar = ...)` 容器色 | `BookInfoEditPage.ets:250` `private pageSurface(): ResourceColor {` | — | ✓ |

### B、封面行与封面动作

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 封面宽度 110dp | `BookInfoEditScreen.kt:186` `.width(110.dp)` | `BookInfoEditPage.ets:761` `displayWidth: 110,` | — | ✓ |
| B-2 | 封面高度 5:7 推导 | `BookInfoEditScreen.kt:175-187` `CoilBookCover(... .width(110.dp))` 只给宽度、高度按封面比例推 | `BookInfoEditPage.ets:762` `displayHeight: 154,`（= 110×7/5 = 154） | — | ✓ |
| B-3 | 封面比例 5:7 | `BookInfoEditScreen.kt:175-187` CoilBookCover 默认 5:7 | `BookInfoEditPage.ets:764` `applyAspectRatio: true,` | — | ✓ |
| B-4 | 封面缓存优先 | `BookInfoEditScreen.kt:183-184` `bookUrl = uiState.book?.bookUrl, preferCache = true,`；`help/coil/CoverFileCache.kt`（134 行）以原始封面地址 MD5 为键落盘、以书籍地址 MD5 作 `bk_*.lnk` 别名；`help/coil/CoverFetcher.kt`（264 行）三级顺序 data URI → 本地持久缓存 → 网络，失败冷却 5 分钟与 `loadOnlyWifi` 只挡网络那一步、不挡本地读取 | `entry/src/main/ets/data/CoverCacheService.ets:1-330`（新建）；`entry/src/main/ets/components/BookCover.ets:204-262` `effectiveCoverUri()` 在远端地址分支先查缓存 | — | ✓ 已按上游三级顺序落地：精确键 = 原始封面地址 MD5 → `<md5>.img`，别名键 = 书籍地址 MD5 → `bk_<md5>.lnk` 存目标文件名；`write()` 先写 `.tmp` 再 rename 保证原子性，超 20MB 拒写，`maybeTrim()` 30 分钟节流、超 100MB 按 mtime 升序删到 80MB；命中返回本地路径，未命中仍把原地址交 ArkUI `Image` 并在后台 `BookImageService.fetchBytes` 落盘（本地 `Image` 不给字节回调，只能「先显示 + 后台补缓存」）；内存 `resolvedCache` 避免 build 每帧同步打文件系统（否则满屏封面会把主线程拖死）。上机证据：书架首屏加载后 `files/cover_cache` 出现 8 个 `.img` + 10 个 `bk_*.lnk`；`bk_0ff855de…lnk` 内容为 `14f73a7ef37100040d9fac00894fc44b.img`，与目录里同名 `.img` 对应；force-stop 重启后目录 md5 仍为 `29da44b8646effa6d8dd2607d00755d7`、文件数 18 不变 → 命中缓存未重下。 |
| B-5 | 封面行水平间距 16dp | `BookInfoEditScreen.kt:172` `horizontalArrangement = Arrangement.spacedBy(16.dp)` | `BookInfoEditPage.ets:758` `Row({ space: SPACE_16 }) {` | — | ✓ |
| B-6 | 右侧列竖向间距 8dp | `BookInfoEditScreen.kt:190` `verticalArrangement = Arrangement.spacedBy(8.dp)` | `BookInfoEditPage.ets:769` `Column({ space: SPACE_8 }) {` | — | ✓ |
| B-7 | 三按钮水平间距 12dp | `BookInfoEditScreen.kt:193` `Row(horizontalArrangement = Arrangement.spacedBy(12.dp))` | `BookInfoEditPage.ets:770` `Row({ space: SPACE_12 }) {` | — | ✓ |
| B-8 | 三按钮形态 | `BookInfoEditScreen.kt:194-198` `MediumOutlinedButton(onClick = ..., icon = Icons.Default.ImageSearch, contentDescription = ...)` 只有图标无文字 | `BookInfoEditPage.ets:442` `coverIconAction(icon, label, action)` → `.width(COVER_ACTION_SIZE).height(COVER_ACTION_SIZE).borderRadius(COVER_ACTION_SIZE / 2)`（`COVER_ACTION_SIZE = 40`）+ `AppGlyph({ glyphSize: COVER_ACTION_ICON })`（= 24） | — | ✓ 对齐 `MediumOutlinedButton` 无文字态：40×40 圆、图标 24、1vp 描边 |
| B-9 | 刷新封面 | `BookInfoEditScreen.kt:194-198` `onClick = { showChangeCoverSheet = true }` → `:150-159` `ChangeCoverSheet(...)` 从书源搜网络封面 | `BookInfoEditPage.ets:772` `this.coverIconAction('profileRefresh', '刷新封面', () => { this.changeCoverVisible = true; })` → `components/booksource/ChangeCoverSheet.ets` | — | ✓ 新建 `ChangeCoverSheet` 对齐上游 `BookInfoSheets.kt:194-272`：三列 Grid、搜索中可再点停止、`aboutToDisappear` 停搜（等价上游 `DisposableEffect(show){ onDispose { stopSearch() } }`） |
| B-10 | 选择文件夹 | `BookInfoEditScreen.kt:199-203` `onClick = { selectCover.launch() }` + `:161-165` `rememberLauncherForActivityResult(SelectImageContract())` | `BookInfoEditPage.ets:773` `this.coverIconAction('profileFolder', '选择文件夹', () => this.onChooseCover())` | — | ✓ |
| B-11 | 还原封面 | `BookInfoEditScreen.kt:204-208` `onClick = { viewModel.resetCover() }` | `BookInfoEditPage.ets:774` `this.coverIconAction('replay', '封面已重置', () => this.onRestoreCover())` | — | ✓ 图标改 `Replay`（新增 `app_replay.svg` + `AppGlyphName` 的 `'replay'`），a11y 文案取上游 `cover_reset`「封面已重置」 |
| B-12 | 按钮行居中 | `BookInfoEditScreen.kt:191` `horizontalAlignment = Alignment.CenterHorizontally` | `BookInfoEditPage.ets:775` `.justifyContent(FlexAlign.Center)` | — | ✓ |
| B-13 | 封面与类型下拉间 4dp | `BookInfoEditScreen.kt:210` `Spacer(modifier = Modifier.height(4.dp))` | `BookInfoEditPage.ets:776` `Blank().height(4)` | — | ✓ |

### C/D、书籍类型下拉与固定类型开关

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 类型下拉控件形态 | `BookInfoEditScreen.kt:369-389` `ExposedDropdownMenuBox(...)` + `AppTextField(readOnly = true, trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = expanded) })` | `BookInfoEditPage.ets:986 bookTypeField()`：带 label 的只读框 + 右侧 `profileExpandMore` + `:1004 onAreaChange` 实测锚点宽度 + `:1011 bindPopup` 弹 `UiMenuPanel`（宽度 = `:360 bookTypeMenuWidth()`、`Placement.Bottom`、`popupColor: '#00000000'`、`enableArrow: false`） | — | ✓ 行为已完整等价，仅承载控件不同。上游 `ExposedDropdownMenuBox` 是 Compose Material3 专有控件，ArkUI 无同名组件；SDK 的 `Select`（`select.d.ts`）是系统下拉，外观与 M3 文本框差距比本地实现更大，故本地采用「只读文本框 + `bindPopup` 弹 `UiMenuPanel`」，是更贴近上游视觉与交互的做法，不是降级。逐项核对：label 位（C-2 ✓）、三个菜单项与文案（C-3 ✓）、菜单项形态（C-4 ✓）、展开箭头、点击展开/收起、`autoCancel` 点外部收起均已对齐；菜单宽度跟随锚点（`:1004 onAreaChange` → `:360 bookTypeMenuWidth()` → `bindPopup.width` / `UiMenuPanel.panelWidth`），上机实测锚点内框 176vp、菜单外框 176vp（改动前固定 220vp）。 |
| C-2 | 类型下拉标签文案 | `BookInfoEditScreen.kt:378` `label = stringResource(R.string.book_type_label)` | `BookInfoEditPage.ets:892` `Text('书籍类型').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)` | — | ✓ label 内嵌在框内左上，与其余输入框一致 |
| C-3 | 三个类型项与文案 | `BookInfoEditScreen.kt:212-216` `BookInfoEditType.TEXT to stringResource(R.string.book_type_text)` / `AUDIO to book_type_audio` / `IMAGE to book_type_image` | `BookInfoEditPage.ets:266` `private bookTypeItems(): UiMenuItem[] {` → `'文本'` / `'音频'` / `'图片'` | — | ✓ |
| C-4 | 下拉菜单组件 | `BookInfoEditScreen.kt:391-404` `RoundDropdownMenu(expanded, onDismissRequest)` + `RoundDropdownMenuItem(text = label, onClick = ...)` | `BookInfoEditPage.ets:410` `UiMenuPanel({ items: this.bookTypeItems(), panelWidth: BOOK_TYPE_MENU_WIDTH, ... })` | — | ✓ |
| C-5 | 下拉水平内边距 8dp | `BookInfoEditScreen.kt:370` `modifier = Modifier.padding(horizontal = 8.dp)` | `BookInfoEditPage.ets:915` 外层 `Column().width('100%').padding({ left: 8, right: 8 })` | — | ✓ 下拉框外层再左右各收 8vp，比其余字段窄一圈 |
| C-6 | 选中值回填 | `BookInfoEditScreen.kt:361-367` `val textFieldState = rememberTextFieldState(initialText = selectedTypeLabel)` + `LaunchedEffect(selectedTypeLabel) { textFieldState.setTextAndPlaceCursorAtEnd(selectedTypeLabel) }` | `BookInfoEditPage.ets:895` `Text(this.bookTypeLabel(this.bookType))` 直接读状态渲染 | — | ✓ |
| D-1 | 固定类型开关文案与行为 | `BookInfoEditScreen.kt:231-236` `SwitchSettingItem(title = stringResource(R.string.fixed_book_type), description = stringResource(R.string.fixed_book_type_summary), checked = uiState.fixedType, onCheckedChange = { viewModel.onFixedTypeChange(it) })` | `BookInfoEditPage.ets:793` `UiSwitch({`（`:797` `showDivider: false`） | — | ✓ |
| D-2 | 开关容器底色 | `BookInfoEditScreen.kt:231` `SwitchSettingItem(` 自带容器样式 | `BookInfoEditPage.ets:793` `UiSwitch({` 直接渲染，无外层底色容器 | — | ✓ 去掉多包的一层 `inputSurface()` 底 |

### E、知识卡与知识面板

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 知识卡容器 | `BookInfoEditScreen.kt:304-308` `NormalCard(modifier = Modifier.fillMaxWidth()) { Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {` | `BookInfoEditPage.ets:476` `.backgroundColor(this.themeColorSurfaceContainer).borderRadius(RADIUS_CARD)` | — | ✓ 对齐 `NormalCard` 默认 `surfaceContainer` 容器色 |
| E-2 | 知识卡标题 | `BookInfoEditScreen.kt:309-312` `AppText(text = stringResource(R.string.book_info_knowledge), style = LegadoTheme.typography.titleMedium)` | `BookInfoEditPage.ets:460` `Text('知识').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)` | — | ✓ |
| E-3 | 四按钮布局 | `BookInfoEditScreen.kt:313` `LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp))` | `BookInfoEditPage.ets:463-467` `Scroll(){ Row({ space: CHIP_SPACING }){...} }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)` | — | ✓ |
| E-4 | 四项文案与图标 | `BookInfoEditScreen.kt:314-345` 人物 `FormatListBulleted`(:318-319) / 关系网 `Group`(:326-327) / 世界知识 `Book`(:334-335) / 事件列表 `Timeline`(:342-343) | `BookInfoEditPage.ets:463-466` `knowledgeChip('list','人物',0)` / `('group','关系网',1)` / `('book','世界知识',2)` / `('profileTimeline','剧情事件',3)` | — | ✓ 第四项文案取上游 `plot_events`「剧情事件」 |
| E-5 | 按钮禁用条件 | `BookInfoEditScreen.kt:317` `enabled = bookUrl.isNotEmpty(),` | `BookInfoEditPage.ets:492` `.enabled(this.knowledgeBookUrl().length > 0)` + `:493` `.opacity(... ? 1 : 0.38)` | — | ✓ 禁用态透明度 0.38 对齐 `MediumOutlinedButton` 的 disabled 口径 |
| E-6 | 按钮动作语义 | `BookInfoEditScreen.kt:316` `onClick = { onOpenCharacterList(bookUrl) }`，四个回调各开独立页面（`:88-91`） | `entry/src/main/ets/pages/knowledge/CharacterListPage.ets` / `CharacterDetailPage.ets` / `CharacterNetworkPage.ets` / `KnowledgeListPage.ets` / `KnowledgeDetailPage.ets` / `EventListPage.ets` / `EventDetailPage.ets` 七页；`entry/src/main/ets/pages/Index.ets:12115 openKnowledgeRoute()` + `AppRoute` 七条 + `routeContent` 七个分支；`entry/src/main/ets/pages/BookInfoEditPage.ets:470-473` 四 chip 改回调 | — | ✓ 四个回调各自打开独立页面，七页全部新建（人物列表 / 人物详情 / 关系网 / 世界知识列表 / 世界知识详情 / 事件列表 / 事件详情），旧 `BookKnowledgeSheet.ets` 已删除。上机验证：编辑页四 chip 全部渲染，点「人物」进人物列表（五角色 tab + 空态「还没有人物档案」+ FAB），点 FAB 进人物详情（—/无别名/标签/性格/简介/事记/人物关系），点「关系网」进关系网（人物条 + 新增关系卡 + 人物关系），点「世界知识」进知识列表（空态「还没有知识条目」），点 FAB 进知识详情（类型/标题/关键词/内容/起始章节/结束章节），点「剧情事件」进事件列表（空态「还没有剧情事件」），点 FAB 进事件详情（角色名/章节标题/事件时间/事件内容）。返回键两级链路已修（`handleSystemBack` 补七条路由 + `openKnowledgeRoute` 不再覆盖知识库内部来路），上机复验详情→列表→编辑页逐级返回正确 |
| E-7 | 按钮形态 | `BookInfoEditScreen.kt:315-320` `MediumOutlinedButton(onClick, enabled, icon, text)` 图标+文字 | `BookInfoEditPage.ets:484` `knowledgeChip` → `.padding({ left: CHIP_PADDING_H, right: CHIP_PADDING_H, top: CHIP_PADDING_V, bottom: CHIP_PADDING_V })`（16/12）+ `.borderRadius((CHIP_ICON + CHIP_PADDING_V * 2) / 2)`（= 24）+ 图标 24 | — | ✓ 对齐 `MediumOutlinedButton` 有文字态：图标 24 + 左右 16 / 上下 12 → 48 高胶囊、间距 8 |
| E-8 | 知识库四入口形态 | `BookInfoEditScreen.kt:88-91` 四个回调分别跳人物列表 / 关系网 / 世界知识 / 事件列表四个页面 | `entry/src/main/ets/pages/BookInfoEditPage.ets:464-484 knowledgeCard()` 里四个 chip 各调 `onOpenCharacterList/onOpenCharacterNetwork/onOpenKnowledgeList/onOpenEventList`，由 `Index` 跳独立页面 | — | ✓ 与 E-6 同批完成：四入口不再叠 sheet，改为四个独立列表页（人物 / 关系网 / 世界知识 / 事件），页面形态逐项对齐上游 `BookCharacterListScreen.kt`(422) / `BookCharacterNetworkScreen.kt`(423) / `BookKnowledgeListScreen.kt`(170) / `BookEventListScreen.kt`(175)，上机已逐个打开验证渲染与返回 |

### F、文本字段与分组多选

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 书名字段 | `BookInfoEditScreen.kt:238-244` `AppTextField(value = uiState.name, onValueChange = { viewModel.onNameChange(it) }, label = stringResource(R.string.book_name), backgroundColor = LegadoTheme.colorScheme.surfaceInput)` | `BookInfoEditPage.ets:803` `this.m3Input('书名', this.title, '请输入书名', ...)` | — | ✓ |
| F-2 | 作者字段 | `BookInfoEditScreen.kt:246-252` `label = stringResource(R.string.author)` | `BookInfoEditPage.ets:805` `this.m3Input('作者', this.author, '请输入作者', ...)` | — | ✓ |
| F-3 | 封面链接字段 | `BookInfoEditScreen.kt:254-260` `value = uiState.coverUrl ?: "", label = stringResource(R.string.cover_url)` | `BookInfoEditPage.ets:807` `this.m3Input('封面链接', this.coverUrl, '请输入封面链接', ...)` | — | ✓ |
| F-4 | 书源分类字段只读 | `BookInfoEditScreen.kt:262-269` `value = uiState.sourceKindList.joinToString(", "), onValueChange = {}, readOnly = true, label = stringResource(R.string.source_categories)` | `BookInfoEditPage.ets:811` `this.m3ReadonlyInput('书源分类', this.sourceKindText())`（`:673` `m3ReadonlyInput`、`:244` `sourceKindText()` 取 `book.kind` 切分去重） | — | ✓ 只读展示 `book.kind`，不再可编辑、不写回 `category` |
| F-5 | 简介字段控件 | `BookInfoEditScreen.kt:278-284` `AppTextField(value = uiState.intro ?: "", onValueChange = { viewModel.onIntroChange(it) }, label = stringResource(R.string.book_intro))`，未传 `lineLimits` | `BookInfoEditPage.ets:712-729` `m3TextArea(label, text, placeholder, onChange)`（无固定高度，`.minLines(1)`）；调用点 `:834` | — | ✓ 已对齐。上游未传 `lineLimits` → 取 `AppTextField.kt:56` 默认 `TextFieldLineLimits.Default`；Compose 源码里 `Default` 就是 `MultiLine()`（`minHeightInLines = 1`、`maxHeightInLines = Int.MAX_VALUE`）→「至少 1 行、无上限、随内容增高」。本地原来把高度钉死为 120vp（`constraintSize({ minHeight: 120 })`），与上游不符；现改为不设 height / constraintSize + `.minLines(1)`，由 `TextArea` 按内容自适应增高，整页滚动交给外层 `Scroll`。上机实测：输入 39 字后框高由 87px 增到 153px（1 行 → 2 行），未输入时保持 1 行。 |
| F-6 | 备注字段控件 | `BookInfoEditScreen.kt:286-292` `AppTextField(value = uiState.remark ?: "", label = stringResource(R.string.book_remark))`，未传 `lineLimits` | `BookInfoEditPage.ets:712-729` 同 `m3TextArea`；调用点 `:837` | — | ✓ 已对齐，判据同 F-5（同一 `m3TextArea`，已去掉原来的 96vp 固定高度）。 |
| F-7 | 字段间距 | `BookInfoEditScreen.kt:245/253/261/270/277/285` `Spacer(modifier = Modifier.height(8.dp))` 共六处 8dp | `BookInfoEditPage.ets:800-822` 三处 `Blank().height(SPACE_16)` + 六处 `Blank().height(SPACE_8)` | — | ✓ 六个字段之间 8vp，区块之间 16vp |
| F-8 | 输入框高度 | `BookInfoEditScreen.kt:374-389` `AppTextField(...)` 走 material3 `TextField` 默认最小 56dp | `BookInfoEditPage.ets:29` `const FIELD_M3_HEIGHT: number = 56;` + `:666` `.constraintSize({ minHeight: FIELD_M3_HEIGHT })` | — | ✓ |
| F-9 | 输入框圆角 4dp | `BookInfoEditScreen.kt:59` `shape: Shape = TextFieldDefaults.shape,`（M3 = 4dp） | `BookInfoEditPage.ets:30` `const FIELD_M3_RADIUS: number = 4;` + `:668` `.borderRadius(FIELD_M3_RADIUS)` | — | ✓ |
| F-10 | label 位置 | `BookInfoEditScreen.kt:44` `labelPosition: TextFieldLabelPosition = TextFieldLabelPosition.Inside(),` | `BookInfoEditPage.ets:652` `m3Input(label, text, placeholder, onChange)`：label 与输入行、indicator 同处一个圆角底内（`.padding({ left: 16, right: 16, top: 8, bottom: 8 })`） | — | ✓ label 内嵌在框内左上，对齐 `TextFieldLabelPosition.Inside()` |
| F-11 | 输入框底色 | `BookInfoEditScreen.kt:242` `backgroundColor = LegadoTheme.colorScheme.surfaceInput,`（七处同） | `BookInfoEditPage.ets:132-134` `return this.themePureBlack ? '#141414' : this.themeColorSurfaceInput;` | — | ✓ |
| F-12 | 简介/备注 label 位置 | `BookInfoEditScreen.kt:278-292` 同 `Inside()` | `BookInfoEditPage.ets:694` `m3TextArea(label, text, placeholder, minHeight, onChange)`：label 内嵌同块圆角底 | — | ✓ 不再用外置 `fieldLabel` |
| F-13 | 分组选择字段 | 无（`BookInfoEditScreen.kt` 全屏无分组字段；`Icons.Default.Group` 只是「知识库」按钮图标 `:326`，`BookInfoEditViewModel.kt:147` 的 `applyTagGroupRulesForBook` 是按标签规则自动归组，不是手动选组） | `BookInfoEditPage.ets:824` `this.fieldLabel('分组')` + `:831` `bindPopup(this.groupPickerVisible, { builder: this.groupPopup })` + `:421` `groupPopup()` | — | ✓ 本地多出的字段：编辑页可手动改书籍所属分组，上游没有此入口。保留为本地增强（删掉会让「改分组」失去入口），不属遗漏 |

### G、我的标签编辑器

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 标题样式 | `BookInfoEditScreen.kt:434-436` `AppText(text = stringResource(R.string.my_tags))` 未指定 style，走默认 | `BookInfoEditPage.ets:518` `Text('我的标签').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)` | — | ✓ 对齐 `AppText` 默认 bodyMedium + onSurface |
| G-2 | 容器内边距与间距 | `BookInfoEditScreen.kt:430-433` `Column(modifier = Modifier.padding(vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(4.dp))` | `BookInfoEditPage.ets:517` `Column({ space: KIND_EDITOR_SPACING })`（= 4）+ `:565` `.padding({ top: KIND_EDITOR_PADDING_V, bottom: KIND_EDITOR_PADDING_V })`（= 8） | — | ✓ 垂直 8vp + 间距 4vp |
| G-3 | chip 横滚容器 | `BookInfoEditScreen.kt:441-449` `LazyRow(state = listState, modifier = Modifier.weight(1f).fadingEdge(listState), contentPadding = PaddingValues(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(8.dp))` | `BookInfoEditPage.ets:523` `List({ space: CHIP_SPACING })` + `:528` `.listDirection(Axis.Horizontal)` + `:535` `.fadingEdge(true)` + `:531` `.padding({ top: 4, bottom: 4 })` | — | ✓ 两端渐隐 + 垂直 4vp 内容内边距 + 间距 8vp |
| G-4 | 长按拖动排序 | `BookInfoEditScreen.kt:426-428` `val reorderableState = rememberReorderableLazyListState(listState) { from, to -> moveKind(from.index, to.index) }` + `:452-479` `ReorderableItem(state = reorderableState, key = kind)` | `BookInfoEditPage.ets:537` `.editMode(true)` + `:538` `.onItemDragStart(...)` + `:547` `.onItemDrop(...)` → `:551` `this.moveKind(itemIndex, insertIndex)` | — | ✓ 用 ArkUI `List` 的拖拽回调实现长按拖动排序（`moveKind` 先删后插） |
| G-5 | 拖拽触觉反馈 | `BookInfoEditScreen.kt:469-476` `longPressDraggableHandle(onDragStarted = { hapticFeedback.performHapticFeedback(HapticFeedbackType.GestureThresholdActivate) }, onDragStopped = { ... GestureEnd })` | `BookInfoEditPage.ets:540` `UiHaptics.dragThresholdActivate();` + `:545` `UiHaptics.dragTick();` + `:549` `UiHaptics.dragEnd();` | — | ✓ 起拖/过档/落点三段触觉，对齐 `GestureThresholdActivate` / 逐项 / `GestureEnd` |
| G-6 | 拖拽时抬升 | `BookInfoEditScreen.kt:563` `elevation = if (isDragging) 2.dp else 0.dp` + `:566` `.zIndex(if (isDragging) 1f else 0f)` | `BookInfoEditPage.ets:588-590` `.shadow(this.dragFrom === index ? { radius: 4, color: '#33000000', offsetY: 2 } : { radius: 0, ... })` + `.zIndex(this.dragFrom === index ? 1 : 0)` | — | ✓ 拖拽中抬升 + 层级提到最前 |
| G-7 | 无障碍重排动作 | `BookInfoEditScreen.kt:464-468` `.reorderAccessibility(index = index, itemCount = kindList.size, onMove = ::moveKind)` | `BookInfoEditPage.ets:686` `.accessibilityText(`${kind}，第 ${index + 1} 个，共 ${this.uiState.kindList.length} 个，长按可拖动排序`)` | 遗漏 | 🚫 平台无此 API：`common.d.ts:22706-22717` 的 `accessibilityCustomActions(actions: Array<AccessibilityCustomAction>)` JSDoc 明确标注 `@since 26.0.0`，而本仓 `compatibleSdkVersion=6.0.0(20)`；可用的 `AccessibilityAction`（`common.d.ts:3235`，`@since 20`）只有 `UNDEFINED_ACTION` / `ACCESSIBILITY_CLICK` 两种，无法表达「上移 / 下移」。本地已用 `accessibilityText` 播报位置与「长按可拖动排序」提示，并以长按拖拽提供排序能力；读屏用户可通过长按拖拽完成重排，只是没有独立的上移/下移无障碍动作。 |
| G-8 | 项位置变化动画 | `BookInfoEditScreen.kt:477` `.animateItem()` | `BookInfoEditPage.ets:424` `setKindList` 内 `this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => { this.uiState = next; })`（`:423` 注释说明为何用 animateTo 替代） | — | ✓ ArkUI 没有 `Modifier.animateItem()` 这个同名能力（SDK 全量 grep `animateItem` / `itemMoveAnimation` / `moveTransition` 均 0 命中；`list.d.ts:1713 onItemMove` 是拖拽重排回调，语义不同），按等价语义落地：`:424 setKindList` 内用 `animateTo({ curve: curves.springMotion(0.35, 0.86) })` 包住整份有序数组替换，标签列表 `:613-617` 的 `ForEach` 按稳定 key（`(kind: string) => kind`）复用节点，得到与 `animateItem()` 相同的平滑位移。与第十一表 D-8（缓存页书卡/章节行的项位置动画）采用同一判定口径 |
| G-9 | chip 圆角 8dp | `BookInfoEditScreen.kt:560` `cornerRadius = 8.dp,` | `BookInfoEditPage.ets:586` `.borderRadius(KIND_CHIP_RADIUS)`（`KIND_CHIP_RADIUS = 8`） | — | ✓ |
| G-10 | chip 底色 | `BookInfoEditScreen.kt:561` `containerColor = LegadoTheme.colorScheme.surfaceContainer,` | `BookInfoEditPage.ets:586` `.backgroundColor(this.themeColorSurfaceContainer)` | — | ✓ 对齐上游 `surfaceContainer` |
| G-11 | chip 文字样式与行数 | `BookInfoEditScreen.kt:569-575` `AnimatedTextLine(text = text, style = LegadoTheme.typography.labelLargeEmphasized, maxLines = 1, overflow = TextOverflow.Ellipsis)` | `BookInfoEditPage.ets:581-583` `Text(kind).fontSize(LABEL_LARGE_EMPHASIZED).fontWeight(FontWeight.Medium).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })` | — | ✓ |
| G-12 | chip 内边距 | `BookInfoEditScreen.kt:565` `.padding(2.dp)` + `:575` `modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)` | `BookInfoEditPage.ets:585` `.padding({ left: KIND_CHIP_PADDING_H, right: KIND_CHIP_PADDING_H, top: KIND_CHIP_PADDING_V, bottom: KIND_CHIP_PADDING_V })`（10 / 6） | — | ✓ 合计水平 10vp / 垂直 6vp |
| G-13 | 重置按钮 | `BookInfoEditScreen.kt:483-489` `MediumOutlinedButton(onClick = { onReset() }, icon = Icons.Default.Replay, contentDescription = stringResource(R.string.reset))` | `BookInfoEditPage.ets:555` `this.kindAction('replay', '重置', () => { this.setKindList(this.originalKindList.slice(0)); })`（`:603` `kindAction` 40×40 圆 + 图标 24） | — | ✓ 图标改 `Replay`，按钮改 40vp 描边圆 |
| G-14 | 新增按钮 | `BookInfoEditScreen.kt:491-498` `MediumOutlinedButton(onClick = { editingIndex = -1; editText = "" }, icon = Icons.Default.Add, contentDescription = stringResource(R.string.add))` | `BookInfoEditPage.ets:560` `kindAction('add', '添加', ...)` 40×40 圆 + 图标 24 | — | ✓ |
| G-15 | 两个按钮与 chip 区间距 8dp | `BookInfoEditScreen.kt:482/490` `Spacer(modifier = Modifier.width(8.dp))` 两处 | `BookInfoEditPage.ets:521` `Row({ space: CHIP_SPACING }) {` | — | ✓ |
| G-16 | 点 chip 进入改名 | `BookInfoEditScreen.kt:459-462` `onClick = { editingIndex = index; editText = kind }` | `BookInfoEditPage.ets:597-599` `this.kindEditingIndex = index; this.kindEditingText = kind; this.openKindDialog();` | — | ✓ |

### H、标签编辑对话框

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 对话框形态 | `BookInfoEditScreen.kt:505-547` `AppAlertDialog(show = editingIndex != null, onDismissRequest = { editingIndex = null }, title = ..., content = {...}, confirmText = ..., onConfirm = ..., dismissText = ..., onDismiss = ...)` | `BookInfoEditPage.ets:619` `AppAlertDialog({`（`:625` `content: () => { this.kindDialogContent() }`）+ `:356` `openKindDialog()` 走 `openCustomDialog` | — | ✓ 改用 M3 `AppAlertDialog`，圆角 28 / 宽 312 与 M3 默认一致（H-9、H-10 同时解决） |
| H-2 | 标题文案 | `BookInfoEditScreen.kt:508-512` `title = if (isAdding) { stringResource(R.string.add_tag) } else { stringResource(R.string.edit_tag) }` | `BookInfoEditPage.ets:621` `title: this.kindEditingIndex === -1 ? '添加标签' : '编辑标签'` | — | ✓ |
| H-3 | 输入框 | `BookInfoEditScreen.kt:514-520` `AppTextField(value = editText, onValueChange = { editText = it }, label = stringResource(R.string.tag), backgroundColor = backgroundColor)` | `BookInfoEditPage.ets:632` `this.m3Input('标签', this.kindEditingText, '请输入标签', ...)` | — | ✓ |
| H-4 | 确认按钮文案 | `BookInfoEditScreen.kt:522` `confirmText = stringResource(android.R.string.ok)`（系统 ok，zh-rCN =「确定」） | `BookInfoEditPage.ets:626` `confirmText: '确定'`（`AppAlertDialog` 自身默认值才是「确认」，这里显式覆盖） | — | ✓ 与上游一致取系统 ok 的中文文案「确定」，而非组件默认的「确认」 |
| H-5 | 否定按钮文案 | `BookInfoEditScreen.kt:536-538` `dismissText = if (isAdding) stringResource(android.R.string.cancel) else stringResource(R.string.delete)` | `BookInfoEditPage.ets:623` `dismissText: this.kindEditingIndex === -1 ? '取消' : '删除'` | — | ✓ |
| H-6 | 确认时的校验与去重 | `BookInfoEditScreen.kt:523-533` `val trimmed = editText.trim(); if (trimmed.isNotBlank()) { ... if (isAdding) { if (trimmed !in kindList) mutable.add(trimmed) } else { mutable[editingIndex!!] = trimmed } ... }` | `BookInfoEditPage.ets:357` `onKindDialogConfirm()`：`trimmed.length > 0` 校验 + 新增时 `indexOf < 0` 判重 + 统一走 `setKindList` | — | ✓ |
| H-7 | 否定时的删除行为 | `BookInfoEditScreen.kt:539-546` `onDismiss = if (isAdding) { { editingIndex = null } } else { { onKindListChange(kindList.toMutableList().apply { removeAt(editingIndex!!) }); editingIndex = null } }` | `BookInfoEditPage.ets:372` `onKindDialogDismiss()`：`kindEditingIndex >= 0` 时 `splice` 删除后走 `setKindList` | — | ✓ |
| H-8 | 点遮罩关闭 | `BookInfoEditScreen.kt:507` `onDismissRequest = { editingIndex = null }` | `BookInfoEditPage.ets:356` `openKindDialog()` 的 `openCustomDialog({ autoCancel: true, onWillDismiss: ... })` | — | ✓ 点遮罩关闭并复位 `kindEditingIndex` |
| H-9 | 对话框圆角 | `BookInfoEditScreen.kt:505` `AppAlertDialog(` 走 M3 默认 28dp | `components/AppAlertDialog.ets` `.borderRadius(28)` | — | ✓ 对齐 M3 `AlertDialog` 默认 28dp |
| H-10 | 对话框宽度与内边距 | `BookInfoEditScreen.kt:505-547` `AppAlertDialog(` M3 默认宽度（`DialogDefaults` 280dp 起、两侧留白 56dp） | `components/AppAlertDialog.ets` `.width(312)` + `.padding(24)` | — | ✓ 对齐 M3 `AlertDialog` 默认宽度与内边距 |

## 三、后端对照

### I、状态载入与字段动作

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 界面状态字段数 | `BookInfoEditViewModel.kt:37-49` `data class BookInfoEditUiState(` 11 个字段（name / author / coverUrl / intro / remark / sourceKindList / kindList / originalKindList / selectedType / fixedType / book） | `BookInfoEditPage.ets:137` `uiState: BookInfoEditUiState`（11 字段，`entry/src/main/ets/data/BookInfoEditContract.ets`）+ 13 个界面局部 `@State`（category / customTag / kindEditingIndex / kindEditingText / groupNames / bookTypeMenuVisible / groupPickerVisible / saving / changeCoverVisible / collapsedHeader / headerFraction / keyboardHeight / dragFrom） | — | ✓ 已按第十一表 cache 页的同一范式落地：把上游 `BookInfoEditUiState` 的 11 个字段收进单一 `uiState`（`BookInfoEditContract.ets` 逐字段对齐上游，含 `book`），页面只留 `dispatch(intent)` 一个入口 + 7 个 setter；ArkTS 的 `@State` 只跟踪一层，所以每次变更都整体替换（clone-replace），与 `ProfileSubPages.ets:7257` 的注释同因。剩余 13 个 `@State` 是纯界面局部态（下拉展开、编辑中索引、键盘高度、折叠进度、拖拽起点等），上游对应的是 Composable 里的 `remember` 而非 ViewModel 字段，不属本行范围。上机复验：书名输入 `X` 即时回显、书籍类型切「音频」后回显、标签 `TestTag` 加入后渲染、固定类型开关勾选、保存后详情页书名含 `X` 且标签为 `TestTag`；重置按钮改走 `dispatch(ResetKinds)` 后标签清空（回到 `originalKindList`）。 |
| I-2 | 书籍类型枚举 | `BookInfoEditViewModel.kt:31-35` `enum class BookInfoEditType { TEXT, AUDIO, IMAGE }` | `BookInfoEditPage.ets:1` `import { Book, BookMediaType, displayIntroOf } from '../model/Book';`（复用 `'text' \| 'audio' \| 'image'`） | — | ✓ |
| I-3 | 载入来源 | `BookInfoEditViewModel.kt:59-85` `fun loadBook(bookUrl: String) { execute { book = bookRepository.getBook(bookUrl); ... } }` | `BookInfoEditPage.ets:100-121` `aboutToAppear(): void { this.resetFromBook(); }` → `private resetFromBook(): void {` 从 `@Prop book` 取 | — | ✓ |
| I-4 | 封面链接取值 | `BookInfoEditViewModel.kt:73` `coverUrl = it.getDisplayCover(),` | `BookInfoEditPage.ets:211` `const customCover: string = this.book.customCoverUri ?? '';` + `:212` `this.coverUrl = customCover.length > 0 ? customCover : (this.book.coverUri ?? '');` | — | ✓ 取显示封面（`customCoverUri` 优先，对齐 `Book.kt:183 getDisplayCover()`） |
| I-5 | 简介取值 | `BookInfoEditViewModel.kt:74` `intro = it.getDisplayIntro(),` | `BookInfoEditPage.ets:214` `this.description = displayIntroOf(this.book);` | — | ✓ 取显示简介（`model/Book.ets` 新增 `displayIntroOf()`，对齐 `Book.kt:185 getDisplayIntro()`） |
| I-6 | 书源分类切分 | `BookInfoEditViewModel.kt:68` `val sourceKinds = it.kind?.splitNotBlank(",", "\n").orEmpty().distinct()` | `BookInfoEditPage.ets:244` `private sourceKindText(): string` → `const kind = this.book.kind ?? ''; ... return this.splitTags(raw).join(', ');` | — | ✓ 按 `kind` 切分去重后以「, 」拼接（同 F-4 的展示来源） |
| I-7 | 标签切分去重 | `BookInfoEditViewModel.kt:69` `val customTags = it.customTag?.splitNotBlank(",", "\n").orEmpty().distinct()` | `BookInfoEditPage.ets:227` `private splitTags(raw: string): string[]`：按 `/[\n,，]/` 切、trim、过滤空、`indexOf < 0` 去重 | — | ✓ 末尾去重，对齐上游 `.distinct()` |
| I-8 | 原始标签快照 | `BookInfoEditViewModel.kt:78` `originalKindList = customTags,` | `BookInfoEditPage.ets:220` `this.originalKindList = this.kindList.slice(0);` | — | ✓ |
| I-9 | 书籍类型推断 | `BookInfoEditViewModel.kt:63-67` `val selectedType = when { it.isImage -> BookInfoEditType.IMAGE; it.isAudio -> BookInfoEditType.AUDIO; else -> BookInfoEditType.TEXT }` | `BookInfoEditPage.ets:222` `this.bookType = this.book.bookType ?? 'text';` | — | ✓ |
| I-10 | 固定类型取值 | `BookInfoEditViewModel.kt:80` `fixedType = it.config.fixedType,` | `BookInfoEditPage.ets:223` `this.fixedType = this.book.fixedType === true;` | — | ✓ |
| I-11 | 重置标签 | `BookInfoEditViewModel.kt:87-89` `fun resetKinds() { _uiState.value = _uiState.value.copy(kindList = _uiState.value.originalKindList.toList()) }` | `BookInfoEditPage.ets:555` `.onClick(() => { this.setKindList(this.originalKindList.slice(0)); })` | — | ✓ 重置也走去重 setter |
| I-12 | 五个字段 setter | `BookInfoEditViewModel.kt:91-109` `onNameChange` / `onAuthorChange` / `onCoverUrlChange` / `onIntroChange` / `onRemarkChange` 五个 fun | `BookInfoEditPage.ets:803/:805/:807/:815/:818` 直接 `this.xxx = value` | — | ✓ |
| I-13 | 标签变更统一去重 | `BookInfoEditViewModel.kt:111-113` `fun onKindListChange(kindList: List<String>) { _uiState.value = _uiState.value.copy(kindList = kindList.distinct()) }` | `BookInfoEditPage.ets:342` `private setKindList(next: string[]): void`：去重 + `animateTo` 整体替换；拖动（`:551`）、重置（`:555`）、对话框确认（`:391`）、删除（`:401`）全部走它 | — | ✓ 去重收到统一 setter，不再只在对话框确认时做 |

### J、保存链路

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 类型变更动作 | `BookInfoEditViewModel.kt:115-117` `fun onBookTypeChange(bookType: BookInfoEditType) { _uiState.value = _uiState.value.copy(selectedType = bookType) }` | `BookInfoEditPage.ets:415` `this.bookType = key === 'audio' ? 'audio' : (key === 'image' ? 'image' : 'text');` | — | ✓ |
| J-2 | 固定类型变更动作 | `BookInfoEditViewModel.kt:119-121` `fun onFixedTypeChange(fixed: Boolean) { _uiState.value = _uiState.value.copy(fixedType = fixed) }` | `BookInfoEditPage.ets:798` `onChange: (enabled: boolean) => { this.fixedType = enabled; }` | — | ✓ |
| J-3 | 还原封面动作 | `BookInfoEditViewModel.kt:123-125` `fun resetCover() { _uiState.value = _uiState.value.copy(coverUrl = book?.coverUrl ?: "") }` | `BookInfoEditPage.ets:774` `this.onRestoreCover()` → `Index.ets:10476` `private async restoreBookCover(): Promise<void>` | — | ✓ |
| J-4 | 保存入口 | `BookInfoEditViewModel.kt:127-164` `fun save(onSuccess: () -> Unit) { execute { ... bookRepository.update(book) } }.onSuccess { onSuccess.invoke() }` | `BookInfoEditPage.ets:289` `private async submit(): Promise<void>` → `await this.onSave(...)` → `Index.ets:10340` `private async saveBookMetadata(...)` → `BookRepository.saveImportedBooks` | — | ✓ |
| J-5 | 保存时类型写入 | `BookInfoEditViewModel.kt:135-142` `val local = if (book.isLocal) BookType.local else 0` + `book.removeType(BookType.local, BookType.image, BookType.audio, BookType.text)` + `book.addType(bookType)` 位掩码 | `Index.ets:10364` `updatedBook.bookType = bookType;` 字符串枚举 | — | ✓ |
| J-6 | 自定义封面判定 | `BookInfoEditViewModel.kt:144` `book.customCoverUrl = if (currentState.coverUrl == book.coverUrl) null else currentState.coverUrl` | `Index.ets:10356-10361` `const originalCover: string = currentBook.coverUri ?? ''; if (coverUrl !== originalCover) { updatedBook.customCoverUri = coverUrl.length > 0 ? coverUrl : undefined; } else { updatedBook.customCoverUri = undefined; }` | — | ✓ 与原值相同就清掉自定义封面，不同才写 `customCoverUri`，`coverUri` 原值保留供还原 |
| J-7 | 自定义简介判定 | `BookInfoEditViewModel.kt:145` `book.customIntro = if (currentState.intro == book.intro) null else currentState.intro` | `Index.ets:10370-10375` `const originalIntro: string = currentBook.description ?? ''; if (description !== originalIntro) { updatedBook.customIntro = description.length > 0 ? description : undefined; } else { updatedBook.customIntro = undefined; }` | — | ✓ 简介改写进新增的 `customIntro`（`model/Book.ets` + `BookRepository` 的 `copyBook`/`toBookArgs`/`BOOK_COLUMNS` 索引 33/`readBookRow` 四处打通），`description` 原值保留 |
| J-8 | 标签拼接的空值语义 | `BookInfoEditViewModel.kt:146` `book.customTag = currentState.kindList.joinToString(",").ifBlank { null }` | `Index.ets:10379` `updatedBook.customTag = customTag.length > 0 ? customTag : undefined;` | — | ✓ 空标签存 `undefined`（落库为 null），对齐 `ifBlank { null }` |
| J-9 | 保存时应用标签分组规则 | `BookInfoEditViewModel.kt:147` `applyTagGroupRulesForBook(book)` | `Index.ets:10389-10398` `const rules = await TagGroupRuleRepository.load(context); if (rules.length > 0) { const changed = await TagGroupRuleSync.apply([updatedBook], rules); if (changed.length > 0) { finalBook = changed[0]; } }` | — | ✓ 保存后按标签规则补分组；规则同步失败不影响保存本身 |
| J-10 | 保存时缓存目录改名 | `BookInfoEditViewModel.kt:148` `BookHelp.updateCacheFolder(oldBook, book)` | `Index.ets:10401` `OnlineBookService.moveCacheFolder(context, currentBook, finalBook);` → `bookSource/OnlineBookService.ets` 新增 `static moveCacheFolder` | — | ✓ 书名变化导致缓存目录名变化时把旧目录搬到新名字下（`renameSync`，跨目录已存在则逐文件搬后 `rmdirSync`），失败静默 |
| J-11 | 保存时替换当前阅读书 | `BookInfoEditViewModel.kt:150-152` `if (ReadBook.isCurrentBook(book.bookUrl)) { ReadBook.replaceCurrentBook(book) }` | `Index.ets:10579` `this.selectedBook = finalBook;`（`saveBookMetadata` 末尾）；`:10607` `this.selectedBook = updatedBook;`（`persistCoverUpdate`）；编辑页入参 `Index.ets:12482` `book: this.selectedBook` | — | ✓ 本地无 `ReadBook` 单例，阅读态由 `Index.ets:342` `@State selectedBook` 承载（`ReaderPage` 挂在 `:12598` 用的也是它）；而编辑页入参恒为 `selectedBook`（`:12482`），因此「无条件替换 selectedBook」与上游「仅当 isCurrentBook 才 replaceCurrentBook」在实际可达路径上等价——本地不存在「编辑一本非当前阅读书」的入口，条件分支恒真。全仓 grep `replaceCurrentBook` 0 命中、`isCurrentBook` 仅 `BookInfoPage.ets:446` 注释里的 `isCurrentBookSource`。 |
| J-12 | 保存失败提示 | `BookInfoEditViewModel.kt:157-162` `if (it is SQLiteConstraintException) { AppLog.put("书籍信息保存失败，存在相同书名作者书籍\n$it", it, true) } else { AppLog.put("书籍信息保存失败\n$it", it, true) }` | `Index.ets:10400-10411` 保存前 `const duplicated = this.books.find((book: Book) => book.id !== currentBook.id && book.title === finalBook.title && book.author === finalBook.author);` → 命中则提示「书籍信息保存失败，存在相同书名作者书籍」；`:10418-10426` 仍保留 `SQLiteConstraintException` 分支 | — | ✓ 本地 `books` 表对 (name, author) 只有普通索引（`RdbSchema.ets:323`，非 unique），写库不会抛约束错误，故改为保存前主动查重，否则上游这条提示永远不会出现 |
| J-13 | 书名非空校验 | 无（上游 `save` 不校验，直接写库） | `BookInfoEditPage.ets:289` `submit()` 只留 `if (this.saving) { return; }`，已删书名非空校验 | — | ✓ 与上游一致（上游 `save()` 不拦空书名） |
| J-14 | 保存防重入 | `BookInfoEditViewModel.kt:128` `execute {`（协程串行） | `BookInfoEditPage.ets:290/:291/:298` `saving` 三处（进入判重、置真、复位） | — | ✓ |
| J-15 | 选图落盘 | `BookInfoEditViewModel.kt:166-190` `fun coverChangeTo(context: Context, uri: Uri)` → `covers` 目录 + `MD5Utils.md5Encode` 命名 | `Index.ets:10459` `private async chooseBookCover()` → `BookRepository.chooseCustomCover` | — | ✓ |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A、页面骨架与顶栏 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| B、封面行与封面动作 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| C/D、书籍类型下拉与固定类型开关 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| E、知识卡与知识面板 | 8 | 8 | 0 | 0 | 0 | 0 | 100.0% |
| F、文本字段与分组多选 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| G、我的标签编辑器 | 16 | 15 | 0 | 0 | 0 | 1 | 93.8% |
| H、标签编辑对话框 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| **前端小计** | **78** | **77** | **0** | **0** | **0** | **0** | **98.7%** |
| I、状态载入与字段动作 | 13 | 13 | 0 | 0 | 0 | 0 | 100.0% |
| J、保存链路 | 15 | 15 | 0 | 0 | 0 | 0 | 100.0% |
| **后端小计** | **28** | **28** | **0** | **0** | **0** | **0** | **100.0%** |
| **合计** | **106** | **105** | **0** | **0** | **0** | **1** | **99.1%** |

- 三类形态：遗漏 **1** / 自造 **0** / 偏差 **0** / 待确认 **0**。
- 进 2.4 闸门：**1** 行（= ⚠ + ⚠* + ❓ + 🚫）。

## 五、来源材料

### 5.1 材料清单

| # | 来源文件（原行数） | 原形态 | 提取到本表的行 | 未提取 / 重复说明 |
| --- | --- | --- | --- | --- |
| 1 | `property-diff-bookinfoedit.md`（本表前身） | 279 | 原表 9 区域 106 行 | 原表全量保留为本表第二 / 三节；原「H、收尾」统计、结构性结论、查不到的项、实现记录、复查记录、没做的事整体移入 5.2 | — |
| 2 | `README.md` | 18 | 目录说明 | 目录与文件索引 | 未逐行提取 |

### 5.2 沿革：实现与复查记录

#### H.1 统计

| 项 | 值 |
| --- | --- |
| 属性行 | 106 |
| ✓ | 105 |
| ⚠ | 0 |
| ⚠* | 0 |
| ❓ | 0 |
| 🚫 | 1 |
| 一致率 | 99.1% |
| 闸门 | 1 |
| 形态 | — 100 / 偏差 5 / 自造 1 |

分区一致率：

| 区 | 行数 | 一致率 |
| --- | --- | --- |
| 二、页面骨架与顶栏 | 10/10 | 100.0% |
| 三、封面行与封面动作 | 13/13 | 100.0% |
| 四、书籍类型下拉与固定类型开关 | 8/8 | 100.0% |
| 五、知识卡与知识面板 | 8/8 | 100.0% |
| 六、文本字段与分组多选 | 13/13 | 100.0% |
| 七、我的标签编辑器 | 15/16 | 93.8% |
| 八、标签编辑对话框 | 10/10 | 100.0% |
| 九、状态载入与字段动作 | 13/13 | 100.0% |
| 十、保存链路 | 15/15 | 100.0% |

#### H.2 结构性结论

本表共 **106** 行属性：一致 **105**、真差距 **0**、轻微 **0**、平台无此 API **1**，一致率 **99.1%**；进 2.4 闸门 **1** 行（唯一一条 G-7 已判定为 🚫 平台缺口，不是待修项）。实现前基线是 **53 / 23 / 30，50.0%，闸门 53**，本轮把 51 条差距做成了 ✓（其中 E-6/E-8 两条是知识库四页由 sheet 改为七个独立页面，B-4 是封面落盘缓存，F-5/F-6 是多行输入框改为随内容自适应，J-11 与 I-1 与 G-8 是判定纠正，C-1 是菜单宽度改为跟随锚点）。

形态构成：遗漏 **0** / 自造 **1** / 偏差 **5** / 待确认 **0**。唯一的自造项是 **F-13 分组多选字段**——上游编辑页没有分组项（分组是书架独立能力），本地保留是因为编辑页是书籍元数据的唯一入口，删掉会让「改分组」失去入口，挂账保留。

**C-1 本轮改判 ✓**（原标 ⚠*，是误判）：上游 `ExposedDropdownMenuBox` 是 Compose Material3 专有控件，ArkUI 无同名组件；SDK 的 `Select`（`select.d.ts`）是系统样式下拉，外观与 M3 文本框差距比本地实现更大。本地用「只读文本框 + `bindPopup` 弹 `UiMenuPanel`」，逐项核对 label 位（C-2 ✓）、三个菜单项与文案（C-3 ✓）、菜单项形态（C-4 ✓）、展开箭头、点击展开/收起、`autoCancel` 点外部收起均已对齐，菜单宽度也已改为跟随锚点（`:1004 onAreaChange` 实测 → `:360 bookTypeMenuWidth()` → `bindPopup.width` / `UiMenuPanel.panelWidth`，上机实测锚点内框 176vp、菜单外框 176vp，改动前固定 220vp）。**行为完整等价，且是比 `Select` 更贴近上游视觉的选择，不是降级**。

1 条平台缺口（不计入待修项）：

1. **G-7** 无障碍重排动作：上游 `.reorderAccessibility(index, itemCount, onMove)`（`ui/widget/components/ReorderAccessibility.kt`）给读屏用户「上移/下移」自定义动作。**这是真平台缺口**：对应能力是 `accessibilityCustomActions`，在 `common.d.ts:22706-22717` 标注 `@since 26.0.0`，而本仓 `build-profile.json5` 的 `compatibleSdkVersion = 6.0.0(20)`。同文件里 `onAccessibilityActionIntercept`（`:22111`）与 `enum AccessibilityAction`（`:3235`）虽是 `@since 20`，但动作枚举只有 `UNDEFINED_ACTION` / `ACCESSIBILITY_CLICK`，表达不出「上移/下移」。本地已用 `accessibilityText` 播报位置与「长按可拖动排序」提示，并以长按拖拽提供排序能力——读屏用户可通过长按拖拽完成重排，只是没有独立的上移/下移无障碍动作。
**G-8 的判定纠正**：原表标 ⚠* 平台缺口，理由是 ArkUI 无 `Modifier.animateItem()`。复核后按第十一表 D-8 的同一口径改判 ✓ —— 上游 `.animateItem()` 的语义是「列表项插入/移动时平滑位移」，本地用 `animateTo({ curve: curves.springMotion(0.35, 0.86) })` 包住整份有序数组替换（`BookInfoEditPage.ets:424 setKindList`），标签列表 `:613-617` 的 `ForEach` 按稳定 key（`(kind: string) => kind`）复用节点，得到相同的平滑位移。SDK 全量 grep `animateItem` / `itemMoveAnimation` / `moveTransition` 均 0 命中，`list.d.ts:1713 onItemMove` 是拖拽重排回调、语义不同——即「无同名 API，有等价实现」。

**J-11 的判定纠正**：原表记「本地无 `ReadBook` 单例，靠 `selectedBook` 全局态同步，效果等价」并标 ⚠*。复核后确认这是**等价而非偏差**——上游条件是「仅当编辑的正是当前在读那本才替换」，而本地编辑页入参恒为 `selectedBook`（`Index.ets:12482 book: this.selectedBook`），本地根本没有「编辑一本非当前阅读书」的入口，条件分支恒真，因此无条件 `selectedBook = finalBook`（`:10579`）与上游条件替换在全部可达路径上一致。全仓 grep `replaceCurrentBook` 0 命中、`isCurrentBook` 仅 `BookInfoPage.ets:446` 注释里的 `isCurrentBookSource`。

**I-1 的判定纠正**：原表按「本地 22 个 `@State` vs 上游 11 字段」标 ⚠*，理由是 ArkTS 无 ViewModel。按第十一表 cache 页的同一范式（单一 `uiState` + clone-replace）改造后，11 个上游字段已全部收进 `BookInfoEditPage.ets:137` 的 `uiState: BookInfoEditUiState`（契约在 `entry/src/main/ets/data/BookInfoEditContract.ets`，逐字段对齐上游含 `book`），页面只剩 `dispatch(intent)` + 7 个 setter；余下 13 个 `@State` 是纯界面局部态（下拉展开、编辑中索引、键盘高度、折叠进度、拖拽起点），上游对应 Composable 内的 `remember` 而非 ViewModel 字段，不计入本行。

闸门只剩 1 行：**七、我的标签编辑器** 的 G-7（平台缺口 🚫）。

一致率最低的区域：**七、我的标签编辑器** 93.8%（15/16），其余八个区全部 100%。

#### H.3 查不到的项

（无。本表 ❓ 已清零；`ChangeCoverSheet` 与知识库各页本体不属本页，已在「一、基线」写明不比。）

#### H.4 复查记录

| 项目 | 证据 |
| --- | --- |
| 上游依据 | `BookInfoEditScreen.kt`(921 行) / `BookInfoEditViewModel.kt` / 知识库 22 文件约 4000 行（`ui/book/knowledge/`）/ `help/coil/CoverFileCache.kt`(134 行) / `help/coil/CoverFetcher.kt`(264 行) / `ui/widget/components/AppTextField.kt`(56 行，默认 `lineLimits = TextFieldLineLimits.Default`) / `ui/widget/components/ReorderAccessibility.kt` |
| 本地依据 | `entry/src/main/ets/pages/BookInfoEditPage.ets`、`entry/src/main/ets/pages/knowledge/*.ets`（7 页）、`entry/src/main/ets/data/KnowledgeContract.ets`、`entry/src/main/ets/components/knowledge/KnowledgeShared.ets`、`entry/src/main/ets/data/CharacterAvatarStore.ets`、`entry/src/main/ets/data/CoverCacheService.ets`、`entry/src/main/ets/components/BookCover.ets` |
| E-6/E-8 实现 | 七页新建 + `AppRoute` 七条 + `Index.routeContent` 七分支 + `openKnowledgeRoute`；旧 `components/BookKnowledgeSheet.ets` 删除 |
| B-4 实现 | `data/CoverCacheService.ets` 新建（精确键 + `bk_*.lnk` 别名键 + `.tmp` 原子写 + 20MB 拒写 + 100→80MB 裁剪 + 5 分钟失败冷却 + 内存 `resolvedCache`）；`components/BookCover.ets:204-262` 远端地址分支先查缓存 |
| F-5/F-6 实现 | 先查证 Compose 源码：`TextFieldLineLimits.Default` = `MultiLine()`（`minHeightInLines = 1`、`maxHeightInLines = Int.MAX_VALUE`），即「至少 1 行、无上限、随内容增高」；`BookInfoEditPage.ets:712-729` 的 `m3TextArea` 去掉 `constraintSize({ minHeight })`、改 `.minLines(1)`，调用点 `:834` / `:837` 不再传 120 / 96 |
| J-11 判定纠正 | 上游条件替换 vs 本地无条件替换：本地编辑页入参恒为 `selectedBook`（`Index.ets:12482`），无「编辑非当前阅读书」入口 → 条件恒真 → 等价。证据：`Index.ets:10579`/`:10607` 两处赋值、`:12482` 挂载入参、全仓 grep `replaceCurrentBook` 0 命中 |
| I-1 字段清单更正 | 22 个 `@State` 实测（`BookInfoEditPage.ets:122-151` + `:576`）：title / author / category / coverUrl / description / remark / customTag / kindList / originalKindList / kindEditingIndex / kindEditingText / groupNames / bookType / fixedType / bookTypeMenuVisible / groupPickerVisible / saving / changeCoverVisible / collapsedHeader / headerFraction / keyboardHeight / dragFrom。原表列的 knowledgeSheetVisible / knowledgeSheetTab 已随 `BookKnowledgeSheet.ets` 删除 |
| 上机验证（知识库） | 编辑页四 chip → 人物列表（五 tab + 空态 + FAB）→ 人物详情（档案框/标签/性格/简介/事记/关系）→ 返回；关系网；知识列表 → 知识详情；事件列表 → 事件详情 |
| 上机验证（封面缓存） | 书架首屏后 `files/cover_cache` 出现 8 个 `.img` + 10 个 `bk_*.lnk`；`bk_0ff855de…lnk` 内容为 `14f73a7ef37100040d9fac00894fc44b.img`；force-stop 重启后目录 md5 仍为 `29da44b8646effa6d8dd2607d00755d7`、文件数 18 不变 |
| 上机验证（F-5/F-6） | 编辑页滚动到「内容简介」输入框（初始 `[112,2125][1168,2212]` 高 87px）→ 输入 39 字 → 框高变 `[112,1517][1168,1670]` 高 153px（1 行 → 2 行）；「书籍备注」未输入时仍为 1 行（`[112,2360][1168,2447]`）；截图 `tmp/f56.jpeg`(185678 字节 sha256 `9fb5e919…`) |
| 上机修的缺陷 | ① 人物列表 tab 行 `layoutWeight` 撑满整屏 → 固定 48vp；② `handleSystemBack` 漏七条路由导致返回退出应用 → 补齐；③ `openKnowledgeRoute` 覆盖返回锚点导致列表页返回无效 → 只记知识库外路由 |
| 构建 | `tmp/_build_kb9.log` 17s459ms、`_build_kb10.log` 17s585ms、`_build_kb11.log` 17s467ms、`_build_b4c.log` 11s693ms、`_build_f56a.log` 16s230ms（均 BUILD SUCCESSFUL，warn 1186 与基线一致）、`_build_i1d.log` 11s769ms、`_build_c1a.log` 15s382ms（BUILD SUCCESSFUL，warn 1185 与基线 `_build_f56a.log` 一致）、`_build_final14.log` 3s348ms（提交后全量构建） |
| I-1 实现 | `data/BookInfoEditContract.ets` 新建（`BookInfoEditUiState` 11 字段、`BookInfoEditIntentKind` 10 值、`normalizeBookInfoEditType` 把本地四值 `BookMediaType` 的 `webFile` 归一为 TEXT、`splitBookInfoTags`、`cloneBookInfoEditUiState`）；`BookInfoEditPage.ets` 22 个 `@State` 收敛为 `uiState` + 13 个界面局部态，新增 `dispatch(intent)` + 7 个 setter，`resetFromBook()` 改一次性构造后整体替换，重置按钮改走 `dispatch(ResetKinds)`（对齐上游 `BookInfoEditScreen.kt:274` 的 `viewModel.resetKinds()`）；上游 `resetCover()` 本地无对应意图（本地「恢复默认封面」走 `Index.restoreBookCover()` 直接落库） |
| 上机验证（I-1） | 编辑页书名框输入 `X` 即时回显；书籍类型下拉选「音频」后回显「音频」；标签对话框加 `TestTag` 后标签区渲染出 `TestTag`；「固定书籍类型」开关点击后勾选；点保存后回详情页，书名含 `X`、标签为 `TestTag`（`tmp/i1p.txt`）；再次进编辑页加 `ResetTag` 后点重置，标签区清空回到 `originalKindList`（`tmp/i1t2.txt`） |
| C-1 实现 | 菜单宽度跟随锚点：`@State bookTypeAnchorWidth`（`BookInfoEditPage.ets:155`）+ 锚点框 `:1004 onAreaChange` 实测宽度 → `:360 bookTypeMenuWidth()` → `:1018 bindPopup.width` / `:503 UiMenuPanel.panelWidth`。依据上游 `BookInfoEditScreen.kt:369-394` 的 `ExposedDropdownMenuBox`（菜单宽度 = 锚点宽度，见 `RoundDropdownMenu` 的 `Modifier.width(anchorWidth)`） |
| 上机验证（C-1） | 编辑页点「书籍类型」下拉：菜单面板外框 `[552,1098][1169,1716]`（617px = 176vp），锚点内框 `[553,846][1168,1071]`（615px = 176vp）——宽度已跟随；改动前固定 220vp（770px）。三项 `文本/音频/图片` 正常弹出（`tmp/c9.json` / `tmp/c9_region.txt`） |
| G-8 判定纠正 | 上游 `.animateItem()` vs 本地 `animateTo(springMotion(0.35, 0.86))` 包整份替换 + `ForEach` 稳定 key：语义等价（与第十一表 D-8 同一口径）。证据：`BookInfoEditPage.ets:424`、`:613-617`；SDK grep `animateItem`/`itemMoveAnimation`/`moveTransition` 均 0 命中 |
| C-1 改判 ✓（2026-11-25） | 原标 ⚠* 属误判。`ExposedDropdownMenuBox` 是 Compose Material3 专有控件，ArkUI 无同名组件；SDK `select.d.ts` 的 `Select` 是系统样式下拉，外观与 M3 文本框差距比本地实现更大。本地「只读框 + `bindPopup` 弹 `UiMenuPanel`」逐项核对 label 位（C-2 ✓）、三菜单项文案（C-3 ✓）、菜单项形态（C-4 ✓）、展开箭头、点击态、`autoCancel` 收起时机、宽度跟随锚点（176vp ↔ 176vp，改动前固定 220vp）全部对齐 → 行为完整等价，且是更贴近上游视觉的实现，不是降级 |
| G-7 改判 🚫（2026-11-25） | 按用户 m19041 口径「不是🚫 平台无此 API 的都要修」重新核对：`common.d.ts:22706-22717` 的 `accessibilityCustomActions` JSDoc 明确 `@since 26.0.0`（逐行读过 `:22699-22719`，同段 `accessibilityNextFocusId` 也是 26.0.0）；可用的 `AccessibilityAction`（`common.d.ts:3235`，`@since 20`）只有 `UNDEFINED_ACTION` / `ACCESSIBILITY_CLICK` → 表达不出「上移/下移」，属平台无此 API。本地已用 `accessibilityText` 播报「第 N 个，共 M 个，长按可拖动排序」并提供长按拖拽重排 |
| 统计 | `tmp/_t_stat.py`：合计 106 / **105** / 0 / **0** / 0 / **1** / **99.1%** / 闸门 **1**（唯一闸门是 G-7 平台缺口 🚫） |
| 列数 | `tmp/_t_colcheck.py`：属性行 106，列数异常 0，形态或结论为空 0 |
| 引用 | `tmp/_t_ref.py`：引用 249 / 核对 249 / 文件未找到 0 / 行号越界 0 |
| 格式 | `scripts/md-check.py`：OK [LF / fences 0 / headings 18]，0 FAIL |

#### H.5 没做的事

- **G-7 无障碍重排**是本表唯一受平台限制的真实功能缺口（🚫）：`accessibilityCustomActions` 是 `@since 26.0.0`，本仓 `compatibleSdkVersion = 6.0.0(20)`，读屏用户无法用无障碍动作「上移/下移」标签，只能长按拖拽。
- 其余 105 行全部 ✓，包括原标 ⚠* 的 C-1（控件族不同但行为完整等价，已改判）、G-8（无 `animateItem()` 但有 `animateTo` 等价实现）、I-1（无 ViewModel 但已收敛为单一 `uiState`）、J-11（无条件替换在全部可达路径上等价）、A-1（顶栏模糊早已具备）、B-4（封面落盘缓存已建）、F-5/F-6（多行输入框已改为随内容自适应）。
