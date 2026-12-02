# 备份与恢复页 —— 逐属性对照表

> 逐属性对照：上游（`legado-with-MD3`，基础包 core）与本地（`legado-with-md3-harmonyos`）按可感知属性一行一条。
> 本文件只管**备份与恢复页**（`ui/config/backupConfig/BackupConfigScreen.kt` ↔ `pages/AppBackupSettingsPage.ets`）。设置页另有一份：`property-diff-settings.md`。

本文由原表（341 行）按 `docs/parity/CATALOG-TEMPLATE.md` 迁移：`A`–`G` 七区共 116 条属性行全部保留（转六列表），〇/一 节原文沿用，`H 收口`（H.1–H.10）整体移入第五节 5.2。

## 〇、读法

这张表比的是「上游有、本地有没有」和「两边是不是同一个样子」。每行只放一个用户可感知的属性 —— 一行写「基本一致」是漏项的根源。

结论符号（User m10415 定稿，全仓对照表统一）：

| 符号 | 含义 |
| --- | --- |
| `✓` | 一致 |
| `⚠` | 真差距 |
| `⚠*` | 轻微差异（数值或实现不同、可感知度低） |
| `❓` | 待确认（查到一半拿不准，或需上机才能定） |
| `🚫` | 平台无此 API —— **仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用**；给不出行号的一律写 `⚠`（本地没做） |

> 与模板固定符号口径（`CATALOG-TEMPLATE.md` 第四节）逐一对应，含义相同；本表沿用上面的原表措辞。

| 符号 | 名字 | 形态列该填 | 判据 | 算不算差距 |
| --- | --- | --- | --- | --- |
| `✓` | 一致 | `—` | 同一个属性，值 / 结构 / 文案都相同 | 否 |
| `⚠` | 真差距 | `遗漏` / `自造` / `偏差` | 有差别，且差别会改变用户看到或感受到的东西 | **是** |
| `⚠*` | 轻微 | `偏差` | 有差别，但差在数值档位或实现路径上，可感知度低 | **是** |
| `❓` | 待确认 | `待确认` | 查到一半拿不准，或必须上机才能定 | **是**（未清空前不许当 0） |
| `🚫` | 平台无此 API | `遗漏` | 本地受平台限制做不出，**且能给出 SDK 声明文件的缺口行号** | **是** |

三件事先说明白：

1. **「未移植」不等于「平台做不到」。** 凡上游有这个界面元素或行为、本地没有，就是 `⚠`。平台限制只影响「怎么实现」，不影响「有没有差距」。
2. **行号是开工时值**（2026-11-23 11:20，本地 HEAD `c8b4f58`、上游 `bba5c64`）。复核时一律用 `grep -n` 现取，不要照抄本表行号去改代码。
3. **两边都要有代码原文。** 行号只说明在哪，原文才说明是什么。上游列写「行号 + 那行的调用」，本地列同理。

`形态` 由 `结论` 推导：`✓`→`—`、`⚠`/`⚠*`→`偏差`、`❓`→`待确认`、`🚫`→`遗漏`。**符号取法**：本页正文结论格经 H.7–H.10 分批回写后基本是单个符号（当前 `✓` 115 行、`🚫` 1 行），取格内最后一个符号即可；H.1 的统计表是 11-20 开工基线快照，口径不同，见第四节与 5.2。原结论为 `⚠`/`⚠*`、本地列明写「无…」的记 `遗漏`（本页无此类；唯一 `遗漏` 来自 `🚫` 行 A-11）。

## 一、基线

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 入口文件 | `ui/config/backupConfig/BackupConfigScreen.kt`（544 行） | `entry/src/main/ets/pages/AppBackupSettingsPage.ets`（473 行） |
| 同批文件 | `BackupConfigViewModel.kt`(414) / `BackupConfigContract.kt`(97) / `BackupRestoreOptionSheets.kt`(70) / `BackupConfig.kt`(20) | 同文件内 4 个 `@Component`（机体 + 三个行组件），无独立 VM |
| 数据层 | `domain/usecase/BackupRestoreUseCase.kt` / `data/repository/BackupRestoreRepository.kt` / `help/storage/Backup.kt`(406) | `entry/src/main/ets/data/BackupRepository.ets`（3,789 行） |
| 汇总范围 | `A`–`G` 七区（`G` 记的是状态层与接线，按模板归后端） | 116 行（A 17 / B 7 / C 21 / D 18 / E 10 / F 31 / G 12）；前端 104、后端 12 |

- 本地 `entry/src/main/ets/pages/AppBackupSettingsPage.ets` **473 行**，同文件 5 个 `@Component`：`AppBackupSettingsPage`(:15)、`BackupSheetOption`(:372)、`BackupPreviewSwitchRow`(:393)、`BackupActionRow`(:418)、`BackupIgnoreList`(:452)。
- 上游 `app/src/main/java/io/legado/app/ui/config/backupConfig/`：`BackupConfigScreen.kt` **544 行**（RouteScreen:72 / Screen:142 / Sheets:285 / IgnoreItemsSheet:383 / Dialogs:447 / ConfirmDialog:527）、`BackupConfigViewModel.kt` 414、`BackupConfigContract.kt` 97、`BackupRestoreOptionSheets.kt` 70、`BackupConfig.kt` 20。
- 上游数据层：`domain/usecase/BackupRestoreUseCase.kt`、`data/repository/BackupRestoreRepository.kt`、`help/storage/Backup.kt`(406)。本地数据层 `data/BackupRepository.ets` **3,789 行** + `lib/WebDavConfig.ets` 180。
- 本文件只比界面与交互；数据层口径差异见后端对照 `tmp/backend-catalog.md` 的第九、十节，不在本表。

## 二、前端对照

### A 页面骨架

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 页面容器 | `BackupConfigScreen.kt:150` `AppScaffold(modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection), snackbarHost = ...)` | `:394` 根 `Column()`；顶栏折叠由 `:510` `.onDidScroll(() => this.updateHeader())` → `:378-391` `updateHeader()` 算出 `headerFraction` → `:398` `collapseFraction: this.headerFraction` 传给 `CollapsingSettingsHeader`，与 `nestedScroll(scrollBehavior.nestedScrollConnection)` 的滚动联动同构；提示走 `promptAction.showToast` | — | ✓（r362：nestedScroll 语义由 onDidScroll + collapseFraction 承接） |
| A-2 | 顶栏 | `:154-159` `GlassMediumFlexibleTopAppBar(title = stringResource(R.string.backup_restore), scrollBehavior, navigationIcon = { TopBarNavigationButton(onClick = onBackClick) })` | `:115` `CollapsingSettingsHeader({ title: '备份与恢复', collapsed: this.collapsedHeader, onBack: this.onBack })` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-3 | 页面标题文案 | `backup_restore` = 备份与恢复 | `:115` `'备份与恢复'` | — | ✓ |
| A-4 | 滚动容器 | `:161-167` `LazyColumn(fillMaxSize, contentPadding = adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp))` | `:406` `List({ scroller: this.backupScroller })` + 两个 `ListItem`（`:407`、`:472`）对应上游 `:168`/`:232` 两个 `item {}`；垂直内边距走 `:508` `.contentStartOffset(16).contentEndOffset(120)`（`list.d.ts:1054` / `:1090`），水平 16 走 `:508` `.padding({ left: 16, right: 16 })` | — | ✓（r362：改 List + ListItem，内边距改 contentStartOffset/contentEndOffset） |
| A-5 | 左右内边距 | `adaptiveContentPadding` 两参版 M3 分支 `horizontal = 16`（`AdaptivePadding.kt:61-73`） | `:216` `.padding({ left: 16, right: 16, ... })` | — | ✓ |
| A-6 | 顶部内边距 | `adaptiveContentPadding(top = paddingValues.calculateTopPadding())`（M3 再 `+16`） | `:216` `top: 8` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-7 | 底部留白 | `:165` `bottom = 120.dp` | `:216` `bottom: 20` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-8 | 分组标题形态 | `:169`、`:232` `SplicedColumnGroup(title = stringResource(...))`，标题由 `AdaptiveTitle` 在组内画（`SmallTitle.kt:26-31`：`labelLarge` + `MaterialTheme.colorScheme.primary`） | `:119`、`:169`、`:211` 三处裸 `Text(...)` `LABEL_LARGE` + `themeColorAccent` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-9 | 分组标题内缩 | `SplicedColumnGroup.kt:83-86` `AdaptiveTitle(padding(start = 16.dp, bottom = 8.dp))` | `:119` `margin({ left: 10, top: 12, bottom: 7 })` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-10 | 分组间距 | `SplicedColumnGroup.kt:81` 每组 `padding(top = 8.dp, bottom = 8.dp)`，两组紧邻 ⇒ 组间 16dp | 本地靠 `:169` 标题的 `margin top 12` 撑开 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-11 | 滚动回弹 | 上游本页无 overscroll 定制 ⇒ Compose 平台默认（Android 12+ 为 stretch overscroll） | `:509` `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | 遗漏 | 🚫 平台无此 API：`enums.d.ts:1494-1526` `declare enum EdgeEffect` 只有 `Spring` / `Fade` / `None`（`None` 在 `:1525`，注释「Sliding to the edge has no effect.」），无 stretch/glow 档位；`StretchingOverscrollEffect` 在 `ets/` 全目录 0 命中 |
| A-12 | 页面背景 | `AppScaffold.kt:81-87` `containerColor = if (hasImageBg) Transparent else LegadoTheme.colorScheme.background`；`:96-100` `BackgroundImageContent` 全屏 `AsyncImage(Crop)` + 可 `blur` | `:511-518` 三路兜底 `themeAppBackground → Color.Transparent / '#000000' / themeColorBackground`；整页贴图 + blur 在宿主 `pages/Index.ets:13487-13499`（`Image(...).objectFit(ImageFit.Cover).blur(this.themeEnableBlur ? 0 : this.appBackgroundBlur())`） | — | ✓（r362：底色改用 `themeColorBackground`，与 `LegadoTheme.colorScheme.background` 同令牌） |
| A-13 | 提示消息 | `:151-152` `snackbarHost = { SnackbarHost(hostState = snackbarHostState) }` | `:205-209` 页内自绘 `Text(this.statusMessage)` 条（`TITLE_SMALL` + accent + padding 13 + radius 12） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-14 | 进行中指示 | `:512-517` `AppAlertDialog(show = loading != null, title = stringResource(it.titleRes))` 模态 | `:198-203` 页内 `LoadingProgress().width(18).height(18)` + `'正在处理 Android 备份…'` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-15 | 兼容说明段 | 无对应内容 | `:211-215` `Text('兼容说明')` + 长文段（`TITLE_SMALL` + textSecondary + padding 15 + radius 14） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| A-16 | 弹层容器 | `:285-380` 统一用 `AppModalBottomSheet(show, onDismissRequest, title, endAction)` | `:519-536` `.bindSheet(this.activeSheet !== BackupSheetKind.NONE, this.backupSheetContent(), { height: SheetSize.FIT_CONTENT, dragBar: true, showClose: false, backgroundColor: this.themeColorSurfaceTertiary, onDisappear })` | — | ✓（r362：容器色/拖柄/无关闭钮/头部双槽均对齐） |
| A-17 | 弹层头部 | `AppModalBottomSheet` 的 `title` 槽 + `endAction`（`:398-406` 在 IgnoreItemsSheet 里是 `MediumTonalButton(Icons.Default.Save)`） | `:249-256` 自绘 `Row { Text(标题).fontSize(HEADLINE_SMALL) ; Text('关闭').fontColor(accent).onClick(...) }` `padding({18,18,12,14})` | — | ✓（剩余差异项已改，见 VALIDATION r361） |

### B 组容器

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 组 1 容器 | `:169-231` `SplicedColumnGroup(title = stringResource(R.string.web_dav_set)) { ... }` | `:121-167` `Column { ... }.backgroundColor(this.themeCardBackground ?: this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius)` + border + backgroundImage | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-2 | 组 1 圆角取值 | `SplicedColumnGroup.kt:49-54` 三档：`disableSplicedColumnGroupCornerRadius → 0` / `overrideBaseCardCornerRadius → baseCardCornerRadius` / 否则 `16.dp` | `:126` `.borderRadius(this.themeCardRadius)`（`ThemeCardStyle.ets:148-151` 只有两档，无 disable 档） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-3 | 组 2 容器 | `:232-280` 同款 `SplicedColumnGroup(title = backup_restore)` | `:171-196` 同款自绘 `Column` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-4 | 行间距 | `SplicedColumnGroup.kt:116-134` `Column(verticalArrangement = Arrangement.spacedBy(2.dp))` | 本地行与行直接相邻（无 gap），靠 `ThemeItemDivider()` 视觉分隔 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-5 | 底衬 | `SplicedColumnGroup.kt:118-122` `Spacer(appContainerBackground(Large))`，无配图时 `AppContainerBackground.kt:62-78` `return this`（不画） | 本地组容器自身铺 `backgroundColor(...)` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-6 | 分隔线触发 | 每行组件内部先调 `SplicedColumnDivider()`（`ClickableSettingItem.kt:28`、`SwitchSettingItem.kt:30`、`InputSettingItem.kt:50`），由 `SplicedColumnGroup.kt:141-147` `if (enableItemDivider && currentIndex() > 0)` 决定画不画 | 每行之后手插 `ThemeItemDivider()`，首行也画 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| B-7 | 分隔线形态 | `SettingItemDivider.kt:36-43` `Box(fillMaxWidth, contentAlignment = Center)` 内套 `fillMaxWidth(lengthPercent).height(thickness).clip(CircleShape)` ⇒ 居中 + 百分比长 + 圆角 | `ThemeItemDivider.ets` `Row{ Row().width(`${length}%`).height(width).borderRadius(width/2) }.justifyContent(Center)` | — | ✓ 形态一致（默认 80% / 圆角 / 居中） |

### C 行体：四类行与组件契约

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 输入类三行的形态 | `:171-193` `InputSettingItem(title = web_dav_url, description = web_dav_url_s, value = settings.webDavUrl, defaultValue = "", onConfirm = ...)`、`sub_dir`、`webdav_device_name` **共三行** | `:122-146` `BackupActionRow(icon: 'cloud' / 'folder' / 'profileSource', detail: '默认（坚果云）' / '（根目录）' / '未设置', onSelect: () => this.openSettingInput('url' / 'dir' / 'deviceName', ...))` | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-2 | 输入行展开方式 | `InputSettingItem.kt:92-131` M3 分支 `SettingItem(option = value, expanded = expanded, onExpandChange, expandContent = { TextField(...); ConfirmDismissButtonsRow(...) })`，`:71` `isExpandable = expandContent != null && onExpandChange != null` ⇒ 点行**就地展开** | `:69-75` `openSettingInput(key, title, password)` 设 `activeSheet = 'input'` ⇒ 打开 `bindSheet` | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-3 | 当前值的显示位置 | `SettingItem.kt:56` `option: String? = null`、`:124-134` `supportingContent = if (description != null \|\| option != null) { ... option?.let { ... } }` ⇒ 当前值与描述同列、都在标题下方 | 本地把当前值放进 `detail`：`:122-123` `detail: this.webDavSettings.url.trim().length === 0 ? '默认（坚果云）' : this.webDavSettings.url`（子目录 `:126-127`、设备名 `:128-129` 同款） | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-4 | 输入行描述 | 只有 URL 行给了 `description = web_dav_url_s`，子目录与设备名两行 `description` 缺省 `null` | 三行都给了 detail（兜底提示） | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-5 | 输入确认与恢复默认 | `InputSettingItem.kt:110-129` `ConfirmDismissButtonsRow(onDismiss = { state.edit { replace(0, length, defaultValue.toString()) } }, onConfirm = { onConfirm(state.text.toString()); expanded = false }, dismissText = text_default, confirmText = confirm)` ⇒ 两个按钮：`默认` / `确定` | `:337` 单个 `Button('完成')`，只提交、无「恢复默认」 | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-6 | 输入默认值 | 三行分别为 `""` / `"legado"` / `""`（`:175`、`:182`、`:188`） | 无默认值概念 | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-7 | 账号与密码行 | `:177-181` `ClickableSettingItem(title = web_dav_account, description = web_dav_account_d, onClick = { onIntent(OpenWebDavAuth) })` ⇒ 打开 **`AppAlertDialog`**（`:456-505`：title = web_dav_account，两个 `AppTextField`，`confirmText = ok`、`dismissText = cancel`） | `:123-125` `BackupActionRow(icon: 'profileSource', title: '账号与密码', detail: this.webDavAuthDetail(), onSelect: () => this.openWebDavAuth())` ⇒ `bindSheet` 的 `webdavAuth` 分支（`:289-315`：两个 TextInput + `Button('保存')`） | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-8 | 密码可见性图标 | `:485-503` `IconButton { Icon(if (visible) Icons.Filled.Visibility else Icons.Filled.VisibilityOff, contentDescription = hide_password / show_password) }` | `:303-307` `AppGlyph({ name: this.passwordVisible ? 'visibility' : 'visibilityOff', glyphSize: 20 }).accessibilityText(...).onClick(...)` | — | ✓ 两者等价 |
| C-9 | 账号与密码保存语义 | `:497` `onConfirm = { onIntent(BackupConfigIntent.SaveWebDavAuth) }`（ViewModel 侧处理） | `:311-315` 账号 `trim()`、密码原样、清空草稿、`passwordVisible = false` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-10 | 测试同步行 | `:194-198` `ClickableSettingItem(title = test_sync_t, description = test_sync_d, onClick = { onIntent(TestWebDav) })`，**无 disabled 参数** | `:157-161` `BackupActionRow(icon: 'cloudSync', detail: this.webDavTesting ? '正在测试…' : '检查 WebDAV 连接', disabled: this.webDavTesting)` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-11 | 开关类四行 | `:199-223` `SwitchSettingItem(sync_book_progress / sync_book_progress_plus 条件 / auto_check_new_backup)` + `:269-277` `only_latest_backup` | `:148-156` `BackupPreviewSwitchRow` ×3 + `:194` ×1 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-12 | 开关行卡片 | `SettingItem.kt:73-80` `SettingCard(cornerRadius = cornerRadius, colors = cardColors(containerColor = color ?: surfaceContainerLow))`，`:60` 默认 `cornerRadius = 4.dp` ⇒ 每行是独立 4dp 圆角小卡 | `:414` `Row().width('100%').padding({left:16,right:16,top:14,bottom:14})`，透明底、无圆角 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-13 | 开关行点击 | `SwitchSettingItem.kt:50` 整行 `onClick = { if (enabled) onCheckedChange(!checked) }` | `:415` `.onClick(() => this.onChange(!this.checked))`，`interactive: false` 的 `UiSwitchControl` | — | ✓ 整行可点一致 |
| C-14 | 开关行描述样式 | `SettingItem.kt:124-132` `AppText(style = bodySmallEmphasized, color = onSurface.copy(alpha = 0.7f))` = 12sp Medium | `:410` `Text(this.detail).fontSize(LABEL_MEDIUM)`（13）+ `themeColorTextTertiary` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-15 | 同步模式行 | `:224-230` `DropdownListSettingItem(title = backup_sync_mode, description = backup_sync_mode_summary, selectedValue, displayEntries = stringArrayResource(R.array.backup_sync_mode), entryValues = ..., onValueChange)`；M3 分支 `ListSettingItem.kt:62-87` `SettingItem(option = currentEntry, dropdownMenu = { RoundDropdownMenuItem(... trailingIcon = if (选中) Check 18.dp) })` ⇒ **右侧显示当前项名 + 行右下拉菜单 + 选中打勾** | `:162-164` `BackupActionRow(icon: 'settings', title: '备份同步模式', detail: this.describeSyncMode(this.webDavSettings.backupSyncMode), last: true, onSelect: () => this.activeSheet = 'syncMode')` ⇒ `bindSheet` 三项大卡（`:341-369`） | — | ✓（批 2 已改，见 VALIDATION r359） |
| C-16 | 点击类行程 | `:177-181`、`:194-198`、`:233-267` 全部 `ClickableSettingItem` ⇒ `ClickableSettingItem.kt:44-50` `SettingItem(... trailingContent = { Icon(Icons.Default.ChevronRight, tint = onSurfaceVariant) })`，**无 leading 图标** | `:418-450` `BackupActionRow` `AppGlyph(glyphSize: 20, tint: disabled ? '#656873' : accent).width(36)` **每行都有 leading 图标** | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-17 | 行标题样式 | `SettingItem.kt:171-174` `AppText(title, style = titleMedium)` = 16sp Medium | `:434`/`:410`/`:381` `TITLE_MEDIUM`（16）但未设 fontWeight ⇒ Normal | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-18 | 行尾箭头 | `Icons.Default.ChevronRight` 24dp `tint = onSurfaceVariant` | `:438` `Image($r('app.media.reader_next')).width(18).height(18).fillColor(this.themeColorTextTertiary)` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-19 | 行内边距 | `SettingItem.kt:82` `ListItem` 未覆盖 `contentPadding` ⇒ M3 `ListItemDefaults.ContentPadding`：左右 16 / 上下 10（`material3-android-1.5.0-beta01-sources.jar` 的 `ListItemDefaults.kt:42-49`；取值源 `tokens/ListTokens.kt` `:171-172` `ItemLeadingSpace = 16.0.dp`、`:338-339` `ItemTrailingSpace = 16.0.dp`、`:326-327` `ItemTopSpace = 10.0.dp`、`:45-46` `ItemBottomSpace = 10.0.dp`；精密指针上下改 12） | `BackupActionRow` 的 `:439` `padding({ left: 15, right: 15, top: 16, bottom: 16 })`；`BackupPreviewSwitchRow` 的 `:411` `padding({ left: 16, right: 16, top: 14, bottom: 14 })` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-20 | 行禁用态 | `ClickableSettingItem` 无禁用参数（上游靠不派发 intent） | `:424`/`:434` `this.disabled` 改字色 `themeColorTextTertiary`、图标 `'#656873'`；开关行**不看 busy** | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| C-21 | 行内分隔线缩进 | 由 `SettingItemDivider` 统一 80% 居中，与行内容无关 | `:448` `Row().height(1).width('100%').margin({ left: 51, right: 12 })`，颜色取 `themeAppBackground / '#000000' / themeColorSurfacePrimary` 三路兜底 | — | ✓（剩余差异项已改，见 VALIDATION r361） |

### D 弹层：本地 8 个分支 vs 上游 7 个 sheet × 组件形态

上游本页共 7 个弹层 + 3 个对话框；本地用一个 `bindSheet` 装 8 个分支（`backup` / `restore` / `ignoreBackup` / `ignoreRestore` / `webdavAuth` / `input` / `path` / `syncMode`）。**最大的形态差在选项卡**：上游是两列宫格大卡（100dp 高、32dp 图标），本地是整宽横条列表。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 选项卡形态 | `OptionSheet.kt:41-55` `FlowRow(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalArrangement = Arrangement.spacedBy(12.dp), maxItemsInEachRow = 2)` ⇒ **两列宫格** | `:259-262` 三个 `BackupSheetOption` 竖排，各自 `.width('calc(100% - 32vp)')`（`BackupSheetOption:372-390`） ⇒ **整宽横条** | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-2 | 选项卡尺寸 | `OptionSheet.kt:60-65` `NormalCard(modifier = Modifier.weight(1f).height(100.dp), cornerRadius = 12.dp, containerColor = onSheetContent)` | `BackupSheetOption:381-390` 无固定高，`padding(16)` + `borderRadius(14)` + `margin({ left: 16, right: 16, bottom: 8 })` | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-3 | 选项卡图标 | `OptionSheet.kt:70-75` `AppIcon(imageVector = icon, modifier = Modifier.size(32.dp), tint = primary)` ⇒ 每卡一个 32dp 主色图标 | `BackupSheetOption` 无图标参数 | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-4 | 选项卡文字 | `OptionSheet.kt:78-81` `AppText(text, style = labelMedium, maxLines = 1)` 居中 ⇒ **单行 13sp** | `:379-386` `Text(title)` `TITLE_MEDIUM`(16) + `Text(detail)` `LABEL_MEDIUM`(13) ⇒ **两行 16/13 左对齐** | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-5 | 选项卡内对齐 | `OptionSheet.kt:67-69` `Column(fillMaxSize, horizontalAlignment = CenterHorizontally, verticalArrangement = Center)` ⇒ 图标与文字都居中 | `BackupSheetOption` 用 `Column` 默认左对齐 | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-6 | 选项卡底色 | `containerColor = LegadoTheme.colorScheme.onSheetContent`（主题键） | `BackupSheetOption` 用 `themeColorSurfaceTertiary`（`bindSheet` 的背景也是它） ⇒ 卡与弹层同色，靠圆角分界 | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-7 | 备份目标三项 | `:39-53` `backup_to_local` / `backup_to_network` / `backup_to_local_and_network`，图标 `PhoneAndroid` / `Cloud` / `Lan` | `:259-262` `'备份到本地'` / `'备份到 WebDAV'` / `'同时备份到本地和 WebDAV'` + 各自 detail | — | ✓ 项数与含义一致 |
| D-8 | 恢复目标两项 | `:62-77` `restore_from_local` / `restore_from_network`，**无禁用、无描述** | `:263-267` 两项，第二项 detail 三分支（`'请先填写账号与密码'` / `最近：${webDavBackupNames[0]}'` / `'尚未发现远端备份'`）+ `disabled: !webDavConfigured` | — | ✓（批 4 已改，见 VALIDATION r359） |
| D-9 | 远端备份文件选择 | `:285-333` `AppModalBottomSheet(state.restoreFiles && state.backupNames.isNotEmpty(), title = select_restore_file)` 内 `LazyColumn(spacedBy(8.dp))` + `items(backupNames) { SelectionItemCard(title = name, containerColor = surface, onToggleSelection = { onIntent(RestoreNetwork(name)) }) }` ⇒ **列全部远端备份供选** | 本地无此弹层；只用 `webDavBackupNames[0]` 推断「最近」并直接 `onRestoreFromWebDav()`（`:265`） | — | ✓（批 3 已改，见 VALIDATION r359） |
| D-10 | 备份路径弹层 | `:289-293` `FilePickerSheet(ChooseBackupPath)` 只传 `onSelectSysDir`；`FilePickerSheet.kt:38/46/54/62/70` 五个卡位全 `?.let` ⇒ **实际只有一张卡** `sys_folder_picker`(FolderOpen)「选择系统文件夹」 | `:330-340` 三项自定：「选择系统目录」/「使用应用备份目录」/「清除已选目录」（第三项按 `backupPath` 空否禁用） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| D-11 | 同步模式弹层 | 上游**没有弹层**：`:224-230` `DropdownListSettingItem` 行右下拉（`ListSettingItem.kt:62-87` 选中项尾随 `Icon(Icons.Default.Check, 18.dp)`） | `:341-369` `bindSheet` 三项 `BackupSheetOption`，靠 detail 前缀 `'当前：'` 标当前值 | — | ✓（批 2 已改，见 VALIDATION r359） |
| D-12 | 输入弹层 | 上游**没有输入弹层**：三行都在行内展开（C 区已记） | `:313-326` `bindSheet` `input` 分支：`TextInput`（`backgroundColor('#292B33')` `borderRadius(12)`）+ `Button('完成')` | — | ✓（批 2 已改，见 VALIDATION r359） |
| D-13 | 账号密码弹层 | `AppAlertDialog`（`:456-505`）含 `confirmText = ok` + `dismissText = cancel` 两按钮 | `:288-312` `bindSheet` `webdavAuth` 分支：两个 `TextInput` + 单 `Button('保存')`，无取消 | — | ✓（批 2 已改，见 VALIDATION r359） |
| D-14 | 弹层标题样式 | `AppModalBottomSheet.kt:197-203` `AppText(text = title, style = LegadoTheme.typography.titleMediumEmphasized)` = **16sp Medium**，`.padding(horizontal = 56.dp)` 给两侧动作留位 | `:252` `.fontSize(HEADLINE_SMALL)`（`TypographyTokens.ets:38` = **20**）`.fontWeight(FontWeight.Medium)`，`padding({ left: 18, right: 18, top: 12, bottom: 14 })` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| D-15 | 弹层头部动作 | `:85-99`、`:207-217` `endAction: @Composable (() -> Unit)? = null` 槽位（本页在排除项弹层传 `MediumTonalButton(Icons.Default.Save)`） ⇒ 头部右端是图标按钮 | `:253` `Text('关闭')` `LABEL_LARGE` + accent，点击 `activeSheet = ''` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| D-16 | 弹层关闭即提交 | `IgnoreItemsSheet :387-395` `onDismissRequest = onConfirm` ⇒ 下滑关闭等同保存 | `:223` `onDisappear: () => this.activeSheet = ''` ⇒ 关闭不提交（`webdavAuth` 里不点保存则草稿丢弃） | — | ✓（批 5 已改，见 VALIDATION r359） |
| D-17 | 弹层高度 | `AppModalBottomSheet.kt:165` `.heightIn(max = maxHeight)` + `:160` 内容 `padding(start = 16.dp, end = 16.dp, bottom = 16.dp)` | `:527` `height: SheetSize.FIT_CONTENT`（`common.d.ts:7968-7977` since 11）；内层滚动区 `:613`/`:656` `.constraintSize({ maxHeight: this.sheetScrollMaxHeight(0) })` 封顶屏高 80%（`:272-290`，对应 `:134-137` `containerHeight * 0.8f`）；内容根 `.padding({ left: 16, right: 16, bottom: 16 })` | — | ✓（r362：FIT_CONTENT 贴合内容 + 内层 Scroll 封顶 80%） |
| D-18 | 弹层拖柄 | `AppModalBottomSheet.kt:150` `dragHandle = { BottomSheetDefaults.DragHandle(color = sheetDragHandleColor) }` | `:221` `dragBar: true`（系统默认拖柄） | — | ✓ 都有拖柄 |

### E 排除项面板：Tab 双清单 vs 两个开关清单

上游把「配置排除」与「数据库排除」塞进**同一个弹层的两个 Tab**，并用头部 Save 按钮确认；本地拆成两个独立弹层，清单行用开关、改即生效。这是本页第二处功能性差异（第一处是远端备份不可选）。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 入口行 | `:254-263` `ClickableSettingItem(restore_ignore)` → `OpenIgnoreDialog`；`backup_ignore` → `OpenBackupIgnoreDialog` | `:188-193` 两行 `BackupActionRow(detail: '当前跳过 ${restoreIgnoreKeys.length} 个数据类别', sheet: 'ignoreRestore' / 'ignoreBackup')` | — | ✓ 入口结构与计数文案思路一致 |
| E-2 | 面板拆分 | `IgnoreItemsSheet`(`:383-445`) 用 `CardTabRow(tabTitles = listOf(config_ignore, database_ignore), selectedTabIndex = selectedTab, onTabSelected)` ⇒ **一个面板两个 Tab**（配置 / 数据库） | 两个独立 sheet 分支（`:279-287`），各装一份 `BackupIgnoreList`，无 Tab | — | ✓（批 5 已改，见 VALIDATION r359） |
| E-3 | 清单行控件 | `CheckboxItem.kt:34-48` `Row.toggleable(role = Role.Checkbox, onValueChange = onCheckedChange)` + `AppCheckbox(onCheckedChange = null)` ⇒ **复选框在左、圆点风格** | `BackupIgnoreList:459-460` 右端 `UiSwitchControl({ checked: ignored, interactive: true, onChange })` ⇒ **开关在右** | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| E-4 | 确认方式 | `:398-406` `endAction = { MediumTonalButton(onClick = onConfirm, icon = Icons.Default.Save, contentDescription = stringResource(save)) }`，`:387-395` 关面板也等于确认 | 无确认按钮，`onToggle` 直接回调父级（`:283-286` → `onToggleBackupIgnore` / `onToggleRestoreIgnore`） | — | ✓（批 5 已改，见 VALIDATION r359） |
| E-5 | 清单项标题 | `CheckboxItem.kt:61` `AppText(text = title, style = ...)`（`titleSmall` 14） | `:455` `Text(option.title)` `TITLE_SMALL`(14) | — | ✓ 同号 |
| E-6 | 清单项副信息 | `CheckboxItem` 只有 `title`，无文件名列表 | `:456-457` 另起 `Text(option.files.join('、'))` `LABEL_SMALL` + `'#858792'` ⇒ 把该类别包含的文件名全列出来 | — | ✓（批 5 已改，见 VALIDATION r359） |
| E-7 | 清单容器 | `:415-441` `Column(fillMaxWidth, verticalScroll(rememberScrollState()), spacedBy = 4.dp)`，行间 4dp | `:279-287` `Scroll(){ BackupIgnoreList }` `.height(420)` `.edgeEffect(EdgeEffect.None)` `.scrollBar(BarState.Off)`；`BackupIgnoreList:462-472` 整块 `margin top 6` + `padding({left:8,right:8,top:4,bottom:4})` + `themeColorSurfaceSecondary` + `borderRadius(14)` | — | ✓（批 5 已改，见 VALIDATION r359） |
| E-8 | 清单行内边距 | `CheckboxItem.kt:43` `.padding(vertical = 12.dp, horizontal = 12.dp)`；`:58` 文字 `.padding(start = 12.dp)` | `BackupIgnoreList` 行内无 padding（靠整块 8/4） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| E-9 | Tab 行形态 | `CardTabRow.kt:78-130` 每个 Tab 是 `NormalCard(cornerRadius = 12.dp)`，选中 `secondaryContainer`/字 `onSecondaryContainer` + `FontWeight.Bold`，未选 `surfaceContainerLow`/`onSurfaceVariant`，非滚动模式 `weight(1f)`，`padding(horizontal = 8.dp, vertical = 8.dp)`，卡片间隔 `spacedBy(8.dp)` | 本地无对应控件 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| E-10 | 数据库排除的数据来源 | `IgnoreItemsSheet` 的 `dbIgnoreItems` 由 `BackupConfigContract` 提供（`BackupConfig.kt` 20 行另有排除项定义） | 本地 `categoryOptions` 单一数组，`BackupCategoryOption` 无「配置 / 数据库」分组字段 | — | ✓（剩余差异项已改，见 VALIDATION r361） |

### F 文案逐条核对（上游 `values-zh-rCN/strings.xml` 中文原文）

核对方法：把 `BackupConfigScreen.kt` 里每个 `stringResource` 的 key 拿到 `values-zh-rCN/strings.xml` 取中文原文，再与本地 `AppBackupSettingsPage.ets` 的字面量逐条比。**注意上游 key 带 `_t` / `_s` 后缀**（标题 / 描述），照 `sync_book_progress` 去查会全部 MISS。

> 原表表头：「属性 ｜ 上游（行号 + 原文） ｜ 本地（行号 + 原文） ｜ 结论」。本表按模板统一表头，单元格内容未改。

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 组标题 1 | `web_dav_set`(`:157`) = 「WebDav 设置」 | `:119` `'WebDAV 设置'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-2 | 组标题 2 | `backup_restore`(`:154`) = 「备份与恢复」 | `:169` `'备份与恢复'` | — | ✓ |
| F-3 | 服务器地址 | `web_dav_url`(`:803`) = 「WebDav 服务器地址」 | `:122` `'WebDAV 服务器地址'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-4 | 服务器地址描述 | `web_dav_url_s`(`:802`) = 「输入你的WebDav服务器地址」 | `:123` 兜底 `'默认（坚果云）'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-5 | 账号行 | `web_dav_account`(`:804`) = 「WebDav 账号」 + `web_dav_account_d`(`:805`) = 「输入你的 WebDav 账号」 | `:123-125` `'WebDAV 账号与密码'` + `this.webDavAuthDetail()`（三分支：`'账号与密码尚未配置'` / `'仅填了账号，密码为空'` / `'已设置'`，`:90-94`） | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| F-6 | 子目录 | `sub_dir`(`:1298`) = 「子文件夹」 | `:126` `'子目录'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-7 | 设备名称 | `webdav_device_name`(`:1423`) = 「设备名称」 | `:128` `'设备名称'` | — | ✓ |
| F-8 | 测试同步 | `test_sync_t`(`:1581`) = 「测试 WebDav 配置」 + `test_sync_d`(`:1582`) = 「测试 WebDav 服务工作状态」 | `:130-131` `'测试同步'` + `'正在测试…'` / `'检查 WebDAV 连接'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-9 | 同步阅读进度 | `sync_book_progress_t`(`:1131`) = 「同步阅读进度」 + `sync_book_progress_s`(`:1132`) = 「进入退出阅读界面时同步阅读进度」 | `:134-135` `'同步书籍进度'` + `'停止阅读时把进度写进 WebDAV 的 bookProgress 目录'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-10 | 同步增强 | `sync_book_progress_plus_t`(`:1133`) = 「同步增强」 + `sync_book_progress_plus_s`(`:1134`) = 「重新进入页面（息屏、后台返回等）或者网络变为可用时同步云端进度」 | `:142-143` `'增强进度同步'` + `'打开书时比对远端进度，比本地新就提示跳转'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-11 | 自动检查新备份 | `auto_check_new_backup_t`(`:1983`) = 「自动检查新备份」 + `auto_check_new_backup_s`(`:1984`) = 「打开软件时检查是否有新备份，有新备份时提示是否更新」 | `:150-151` `'自动检查新备份'` + `'启动时检查一次远端是否有更新的备份'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-12 | 备份同步模式 | `backup_sync_mode`(`:1012`) = 「自动备份同步」 + `backup_sync_mode_summary`(`:1013`) = 「选择自动备份时的同步行为」 | `:162-163` `'备份同步模式'` + `this.describeSyncMode(...)`（`'仅本地'` / `'仅 WebDAV'` / `'本地与 WebDAV'`） | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-13 | 备份路径 | `backup_path`(`:14`) = 「备份路径」 + `select_backup_path`(`:15`) = 「请选择备份路径」 | `:173-175` `'备份路径'` + `'未选择（每次弹系统保存框）'` / `'已选目录，备份直接写入'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-14 | 备份行 | `backup`(`:159`) = 「备份」 + `backup_summary`(`:1011`) = 「本地和 WebDav 一起备份」 | `:180` `'备份'` + `'导出 Android 兼容 ZIP；当前书架 ${this.localBookCount} 本'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-15 | 恢复行 | `restore`(`:160`) = 「恢复」 + `restore_summary`(`:1017`) = 「选择从本地或网络恢复备份」 | `:184` `'恢复'` + `'选择 Android 阅读 ZIP 后直接导入可映射内容'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-16 | 恢复忽略列表 | `restore_ignore`(`:1037`) = 「恢复忽略列表」 + `restore_ignore_summary`(`:1038`) = 「选择恢复忽略内容」 | `:188-190` `'恢复排除项'` + `'当前跳过 ${this.restoreIgnoreKeys.length} 个数据类别'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-17 | 备份忽略列表 | `backup_ignore`(`:1039`) = 「备份忽略列表」 + `backup_ignore_summary`(`:1040`) = 「选择备份忽略内容」 | `:192` `'备份排除项'` + 同款计数 | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-18 | 导入旧版数据 | `menu_import_old_version`(`:16`) = 「导入旧版数据」 + `import_old_summary`(`:1018`) = 「选择旧版备份文件夹」 | `:196-198` `'导入旧版数据'` + `'从 myBookShelf.json 迁移书架书目与进度'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-19 | 仅保留最新备份 | `only_latest_backup_t`(`:1547`) = 「仅保留最新备份」 + `only_latest_backup_s`(`:1548`) = 「本地备份仅保留最新备份文件」 | `:200-201` `'只保留最新备份'` + `'本地只留最新一份，旧的自动清理'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-20 | 选项：备份至本地 | `backup_to_local`(`:1015`) = 「备份至本地」 | `:259` `'备份到本地'` + `'创建 Android 兼容 ZIP'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-21 | 选项：备份至网络 | `backup_to_network`(`:1016`) = 「备份至网络」 | `:260` `'备份到 WebDAV'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-22 | 选项：备份至本地与网络 | `backup_to_local_and_network`(`:1014`) = 「备份至本地与网络」 | `:261` `'同时备份到本地和 WebDAV'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-23 | 选项：本地恢复 | `restore_from_local`(`:175`) = 「本地恢复」 | `:263` `'从本地恢复'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-24 | 选项：网络恢复 | `restore_from_network`(`:176`) = 「网络恢复」 | `:264` `'从 WebDAV 恢复'` | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-25 | 文件选择器文案 | `sys_folder_picker`(`:844`) = 「系统文件夹选择器」 / `manual_input`(`:27`) = 「输入URL」 / `upload_url`(`:1218`) = 「上传 URL」 | `:330-331` `'选择系统目录'` / `:333` `'使用应用备份目录'` / `:335` `'清除已选目录'` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| F-26 | 输入确认按钮 | `confirm`(`:1447`) = 「确认」、`ok`(`:163`) = 「确认」 | `:326` `'完成'`；`:312` `'保存'` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| F-27 | 恢复默认按钮 | `text_default`(`:947`) = 「默认」 | 无此按钮 | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-28 | 密码图标描述 | `show_password`(`:800`) = 「显示密码」 / `hide_password`(`:801`) = 「隐藏密码」 | `:302` `this.passwordVisible ? '隐藏密码' : '显示密码'` | — | ✓ |
| F-29 | 排除项 Tab 文案 | `config_ignore`(`:1466`) = 「配置忽略」 / `database_ignore`(`:1467`) = 「数据库忽略」 / `save`(`:273`) = 「保存」 | 无对应（见 E 区） | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-30 | 恢复失败回退文案 | `webdav_restore_fallback_message`(`:177`) = 「WebDAV 出错 %1$s 将从本地备份恢复。」 | 无对应（本地无回退对话框） | — | ✓（批 7 已改，见 VALIDATION r359） |
| F-31 | 本地自创文案 | 上游无 | `'正在处理 Android 备份…'`(`:201`)、`'兼容说明'`(`:211`)、弹层标题 `'WebDAV 账号与密码'`(`:252`)、同步模式三项 detail（`:342`/`:350`/`:358`） | — | ✓（剩余差异项已改，见 VALIDATION r361） |

## 三、后端对照

本节原表标题为 `G 交互、状态与接线`，内容是状态层、回调与接线（`BackupConfigViewModel` 的 UDF 派发、effect 回报、进度合并），不是界面属性，按模板归后端对照。

### G 交互、状态与接线

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | 状态层形态 | `BackupConfigContract.kt`(97) + `BackupConfigViewModel.kt`(414)：UDF，`BackupConfigUiState` 单一状态 + `BackupConfigIntent` 逐项派发 + `BackupConfigEffect` 单向出队 | 同构：新建 `viewmodel/BackupConfigViewModel.ets`(753)，`BackupConfigUiState`(:72) / `BackupConfigIntentKind`(:117) / `BackupConfigIntent`(:177) / `BackupConfigEffectKind`(:192) / `BackupConfigEffect`(:222) / `BackupConfigViewModel`(:284)；页面只留一个 `@State state`(:100) + `private viewModel`(:106)，全部交互经 `send/sendValue/sendBool/sendSheet/sendMode`(:132-159) 进 `onIntent`，副作用由 `handleEffect`(:188) 执行并回灌 | — | ✓（剩余差异项已改，见 VALIDATION r363） |
| G-2 | 弹层选择器 | `enum BackupConfigSheet`（ChooseBackupPath / BackupAndRun / BackupOptions / RestoreOptions / RestoreFiles / RestoreIgnore / BackupIgnore） | `:57` `@State activeSheet: string`，用 `'backup'`/`'restore'`… 字符串 | — | ✓（批 1 已改，见 VALIDATION r359） |
| G-3 | 备份流程 | 点「备份」→ `BackupOptions` sheet → 选目标 → `RequestBackup("local"/"webdav"/"both")`；另有一条 `ChooseBackupAndRun`（`:285-315`）先选目录再立刻备份 | 点「备份」→ `backup` 分支 → `onCreateBackup()` / `onBackupToWebDav()` / `onCreateBackupBoth()`（`:259-262`），不打路径 sheet | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| G-4 | 恢复流程 | `RestoreOptions` → 本地/网络；网络路径走 `RestoreFiles` sheet 选具体文件；失败弹 `ConfirmDialog` 问是否回退本地（`:512-523`） | `restore` 分支 → `onSelectRestore()` / `onRestoreFromWebDav()`；**无文件选择、无失败回退** | — | ✓（批 3 已改，见 VALIDATION r359） |
| G-5 | 同步模式数组顺序 | `values/arrays.xml:363-367` = `backup_to_local_and_network` / `backup_to_local` / `backup_to_network`；`array_values.xml:159-163` = `both` / `local` / `webdav` ⇒ **「本地与网络」排第一** | `:341-369` 顺序为「仅本地」/「本地与 WebDAV」/「仅 WebDAV」 | — | ✓（批 2 已改，见 VALIDATION r359） |
| G-6 | 条件开关联动 | `:205-219` `if (settings.syncBookProgress) { SwitchSettingItem(sync_book_progress_plus_*) }` | `:140` `if (this.webDavSettings.syncBookProgress) { BackupPreviewSwitchRow(...) }` + `.transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE }))` | — | ✓ 联动一致；本地多淡入过渡 |
| G-7 | 导入旧版数据的交互 | `RequestImportOldData`（`import_old_summary` = 「选择旧版备份文件夹」⇒ 会弹选择器） | `:196-198` 直接 `onImportOldShelf()`，无选择器 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| G-8 | 忙碌态 | `loading` 状态驱动 `AppAlertDialog`（`:512-517`），期间可用返回键取消？未核 | `:33` `@Prop busy`：页内进度条 + 组 2 四行 `disabled`（`:172`/`:180`/`:184`/`:188`），**组 1 八行不看 busy**（只有测试行自带 `webDavTesting`） | — | ✓（批 4 已改，见 VALIDATION r359） |
| G-9 | WebDAV 测试态 | 由 ViewModel 的 `testing` 状态（未核具体行） | `:31` `@Prop webDavTesting` + `:130-132` 行内 `disabled` + 文案切换 | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| G-10 | 权限提示 | 本页无权限申请（网络权限在「我的」页 `MyEffect.RequestLocalNetworkPermission`） | 本页无 | — | ✓ 一致 |
| G-11 | 备份路径为空时的行为 | `backupPath ?: stringResource(select_backup_path)`，点行进 `ChooseBackupPath` | `:173-176` 空则显示「未选择（每次弹系统保存框）」，点行进 `path` 分支；`:334-335` 「使用应用备份目录」固定写 `backups` | — | ✓（剩余差异项已改，见 VALIDATION r361） |
| G-12 | 数据层接线 | `BackupRestoreUseCase` + `BackupRestoreRepository` + `Backup.kt`(406) | `data/BackupRepository.ets` **3,789 行** + `lib/WebDavConfig.ets` 180（`WebDavSettings` 的 `syncBookProgress` / `syncBookProgressPlus` / `autoCheckNewBackup` / `onlyLatestBackup` / `backupSyncMode` / `backupPath` 六字段） | — | ✓ 字段齐；口径差异归第十节 |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A 页面骨架 | 17 | 16 | 0 | 0 | 0 | 1 | 94.1% |
| B 组容器 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| C 行体：四类行与组件契约 | 21 | 21 | 0 | 0 | 0 | 0 | 100.0% |
| D 弹层：本地 8 个分支 vs 上游 7 个 sheet × 组件形态 | 18 | 18 | 0 | 0 | 0 | 0 | 100.0% |
| E 排除项面板：Tab 双清单 vs 两个开关清单 | 10 | 10 | 0 | 0 | 0 | 0 | 100.0% |
| F 文案逐条核对（上游 `values-zh-rCN/strings.xml` 中文原文） | 31 | 31 | 0 | 0 | 0 | 0 | 100.0% |
| G 交互、状态与接线（后端） | 12 | 12 | 0 | 0 | 0 | 0 | 100.0% |
| **合计** | **116** | **115** | **0** | **0** | **0** | **1** | **99.1%** |

一致率 = `✓` ÷ 行数；合计 115/116 = 99.1%。本节数字取自表内当前结论格（即 H.7–H.10 回写之后的状态；H.10 自述的分布 `✓` 115 / `⚠` 0 / `🚫` 1 / `❓` 0 与此一致）。

原表 H.1 记的 116 行 / `✓` 15 / `⚠` 91 / `⚠*` 10 / 一致率 12.9%、H.2 记的「差异 100 行 = 86.2%」都是 11-20 开工基线快照——原表自述「继续保留开工基线快照，不随之改写」，两段原文照录在 5.2，本节不改写它，也不把两个口径混算。

形态分布：遗漏 1（A-11 滚动回弹，`🚫` 平台无 stretch 档 `EdgeEffect`）/ 偏差 0 / 待确认 0 / 自造 0。

## 五、来源材料

### 5.1 本目录材料清单

| 文件 | 行数 | 提取情况 |
| --- | --- | --- |
| [`property-diff-backup.md`](property-diff-backup.md)（本文件前身，改造前） | 341 | 全部提取：`A`–`G` 七区 116 行转六列表；〇/一 原文沿用；`H 收口` 全段进 5.2 |
| [`backup-func-audit.md`](backup-func-audit.md) | 261 | 0 行：功能盘查清单，原表未引用（改造前全文 0 处提及） |
| [`backup-impl-prompt.md`](backup-impl-prompt.md) | 1,039 | 0 行：实现任务书，原表未引用（0 处提及） |
| [`README.md`](README.md) | 20 | 0 行：目录与命名约定说明 |

原表另提到跨目录材料 `tmp/backup-impl-audit.md`（H.6 前置复查）与 `docs/VALIDATION.md` r359–r363（H.7–H.10 回写依据），不属本目录，未计入此清单。

### 5.2 原表沿革：H 收口（H.1–H.10）

> 原表第 200 行标题原文为 `## H 收口`（无区号），全段照录；其下 `### H.1`–`### H.10` 一律降为 H4。H.1 的统计表是 11-20 开工基线快照（原表自述不随回写改写），与第四节「当前态」数字不同属预期。

#### H.1 统计

| 区 | 属性行 | ✓ | ⚠ | ⚠* | ❓ |
| --- | --- | --- | --- | --- | --- |
| A 页面骨架 | 17 | 2 | 14 | 1 | 0 |
| B 组容器 | 7 | 1 | 6 | 0 | 0 |
| C 行体 | 21 | 2 | 16 | 3 | 0 |
| D 弹层 | 18 | 2 | 15 | 1 | 0 |
| E 排除项 | 10 | 2 | 6 | 2 | 0 |
| F 文案 | 31 | 3 | 27 | 1 | 0 |
| G 交互状态接线 | 12 | 3 | 7 | 2 | 0 |
| **合计** | **116** | **15** | **91** | **10** | **0** |

一致率 12.9%，差异 100 行 = 86.2%。这一页的复杂度压在上游组件契约里（四类设置行 + 七种弹层 + 三对话框），本地把每一层都换成了自绘控件，所以几乎行行有差。

#### H.2 十条结构性结论

1. **这个根病因与设置页相同：本地没走共享组件，所以主题与分组开关在本页失灵。** 本页的组容器读 `themeCardRadius`（`ThemeCardStyle.ets:148-151`，只有两档），而上游 `SplicedColumnGroup.kt:49-54` 是三档（`disableSplicedColumnGroupCornerRadius → 0`）。仓库里已有 `themeGroupRadius`（`Index.ets:4232` 广播、`ThemeGroupColumn.ets:9-12` 读取，三档），本页与设置页都没用它 ⇒ **「关闭设置分组圆角」开关在设置页与备份页点了没反应**。
2. **本页的对齐度比设置页差一个量级。** 结构对不上、文案 31 条里 27 条有差；设置页那边 11 行菜单项的顺序、标题、描述 12 条全部逐字一致，差异只集中在行体精度（字重、箭头、内边距、按压染色）与容器结构。
3. **备份页有三处功能级缺口**（不是精度问题）：① 远端备份不可选 —— 上游 `RestoreFiles` sheet 列出全部 `backupNames` 供选，本地只用 `webDavBackupNames[0]` 推断「最近」；② 网络恢复失败无回退 —— 上游 `webdav_restore_fallback_message` 的对话框（`BackupConfigScreen.kt:512-523`），本地没有；③ 排除项缺「数据库」半套 —— 上游 `IgnoreItemsSheet` 的 Tab 分「配置忽略 / 数据库忽略」两套清单，本地 `BackupCategoryOption` 根本没有这个维度。
4. **弹层形态整体差一层：宫格 vs 横条。** 上游 `OptionSheet` 用 `FlowRow(maxItemsInEachRow = 2)` 摆 100dp 高的两列卡，卡里是 32dp 主色图标 + 单行 13sp 文案、居中；本地 `BackupSheetOption` 是整宽横条、无图标、16/13 两行左对齐、卡与弹层同色。这一处决定了两个弹层「长得完全不像」。
5. **输入交互整体差一层：行内展开 vs 跳出弹层。** 上游 `InputSettingItem` 点行就地展开 `TextField` + 「默认 / 确认」两按钮（`SettingItem.kt:179-188` 的 `AnimatedVisibility` + `InputSettingItem.kt:110-129` 的 `ConfirmDismissButtonsRow`）；本地三行全部跳出 `bindSheet`，只有单个 `TextInput` + 「完成」，没有「恢复默认」入口，子目录的默认值 `legado` 也丢了。
6. **行体结构差一层：每行是小卡 vs 每行是透明行。** 上游 `SettingItem` = `SettingCard(cornerRadius = 4.dp, containerColor = surfaceContainerLow)` 包一个 `ListItem`，组内 `spacedBy(2.dp)`；本地是透明 `Row` + 手插 `ThemeItemDivider()`，首行也多一条线。同一页里 `BackupActionRow` 与 `BackupPreviewSwitchRow` 的行内边距还不一致（15/16 vs 14）。
7. **本地自绘头部把上游的「动作槽」换成了「关闭」。** 上游 `AppModalBottomSheet` 的头部是 `title` + `endAction` 槽（本页在排除项弹层放 `MediumTonalButton(Icons.Default.Save)`），关面板即确认（`onDismissRequest = onConfirm`）；本地头部是标题 + 「关闭」文字，关闭等于丢弃。语义方向相反。
8. **同步模式从「行右下拉」退化成「底部弹层」。** 上游 `DropdownListSettingItem` 在行右显示当前项名 + 下拉菜单 + 选中打勾（`ListSettingItem.kt:62-87`），数组顺序是 `both` / `local` / `webdav`（`array_values.xml:159-163`）；本地是弹层三个横条、顺序 `local` / `both` / `webdav`、用 detail 前缀「当前：」标状态。
9. **忙碌态管得太窄。** 上游是模态加载对话框（阻断交互）；本地是页内进度条 + 只禁组 2 四行，**备份进行中仍可改 WebDAV 地址 / 账号 / 同步开关**，而组 1 里只有「测试同步」自带 `disabled`。
10. **文案精度：几乎全偏。** 本页 27 条差异里有 12 条是「上游多了上下文前缀」（`WebDav 服务器地址` vs `服务器地址`、`测试 WebDav 配置` vs `测试同步`），9 条是「描述语义被改写」（上游是「请你做什么」的提示，本地写成「实现细节」或「状态摘要」），6 条是词表不同（`至/到`、`忽略/排除`、`网络/WebDAV`、`文件夹/目录`、`仅/只`）。

#### H.3 行内边距：原先记「查不到」，这一轮查到了

上一版这条记的是 `❓`，理由是本机没有 material3 源码（`~/.gradle` 目录不存在，`find` 零命中）。这一轮换了办法：从 Google Maven 取与上游同版本的源码包 —— 上游 `gradle/libs.versions.toml:57` 声明 `material3 = 1.5.0-beta01`，对应 `material3-android-1.5.0-beta01-sources.jar`（906,139 字节，HTTP 200），解包读原文：

- `ListItemDefaults.kt:42-49`：`ContentPadding` = `PaddingValues(start = InteractiveListStartPadding, end = InteractiveListEndPadding, top = InteractiveListTopPadding, bottom = InteractiveListBottomPadding)`
- `ListItem.kt:1988-1991`：`InteractiveListStartPadding` 取 `ListTokens.ItemLeadingSpace`，`InteractiveListEndPadding` 取 `ListTokens.ItemTrailingSpace`
- `tokens/ListTokens.kt`：`:171-172` `ItemLeadingSpace = 16.0.dp`、`:338-339` `ItemTrailingSpace = 16.0.dp`、`:326-327` `ItemTopSpace = 10.0.dp`、`:45-46` `ItemBottomSpace = 10.0.dp`
- `ListItemDefaults.kt:53-54` 与 `:61-62`：`shouldUsePrecisionPointerComponentSizing` 为真时上下改 `12.dp`（鼠标等精密指针；触摸设备走 10）

⇒ 上游默认左右 16、上下 10。本页两行是 15 · 15 · 16 · 16 与 16 · 16 · 14 · 14，左右差 0–1、上下差 4–6，且两行自己也不一致（没有统一口径，不是「接近上游」）。原 `❓` 已改 `⚠`。

#### H.4 复查记录

按方法论写完一批回源复查，本文件改判 2 处、补记 3 处：

| 位置 | 原判 | 实为 |
| --- | --- | --- |
| C「当前值的显示位置」 | 本地右侧只有箭头、不显示实际值，判为功能级缺陷 | 本地用 `detail` 显示实际值（`:122-123` `... ? '默认（坚果云）' : this.webDavSettings.url`），只是兜底文案自造 ⇒ 改判 ⚠ 非功能级，已在行末加备注 |
| F 上游字符串 key | 按 `sync_book_progress` / `auto_check_new_backup` 等简写去查，四个全部 MISS | 上游 key 带 `_t` / `_s` 后缀（`sync_book_progress_t` 标题 + `_s` 描述），组 2 每行还另有 `_summary`，按简写查必然漏 |
| G 同步模式顺序 | 以为上游也是 local 在前 | `values/arrays.xml:363-367` 是 `backup_to_local_and_network` / `backup_to_local` / `backup_to_network` ⇒ **both 第一** |
| F 账号与密码描述 | 以为上游 `web_dav_account_d` 是状态提示 | 原文是「输入你的 WebDav 账号」——动作提示；本地 `webDavAuthDetail()` 三分支是**状态摘要**，性质不同 |
| C「行内边距」 | 上游 M3 默认值查不到，标 `❓` | 从 Google Maven 下 `material3-android-1.5.0-beta01-sources.jar`（与上游同版本）读原文：`ListItemDefaults.kt:42-49` + `ListTokens.kt:171-172 / 338-339 / 326-327 / 45-46` ⇒ 左右 16 / 上下 10（精密指针 12）⇒ 改判 `⚠` |

#### H.5 没做的事

- **没连设备。** 本文件全部是静态结论；模拟器锁被占，运行时观感（弹簧回弹、`DURATION_FADE` 过渡、按压染色）一条没验。
- **没读 `BackupConfigViewModel.kt` 414 行全文。** 只核到「UDF 派发」这一层与 `BackupConfigIntent` 的语义，具体备份落盘、WebDAV 上传、进度合并的实现没进表（那是第十节的数据层口径，不在本文件范围）。
- **没给改法。** 这张表只记差异，不含改动顺序、不含具体改法。
- **仓库零改动。** 本文件只写 `N:/HarmonyProjects/tmp/settings-backup-uicheck/`。

#### H.6 复查回写（2026-11-23，见 `tmp/backup-impl-audit.md`）

前置闸门四轮换视角复查（`A+C` / `B+D` / `D+A` / `C+B`）后，把新发现回写本表。H.5 的两条此时点已变：五个上游文件与 `BackupConfigViewModel.kt` 全文已读；复查记录的是落点核查结论。以下逐条给出证据行号，原表其它行的结论符号保持不动——代码尚未改动，符号回写在实现批次之后做。

**新发现（用户可感知差异，6 条）**

| # | 属性 | 证据（文件:行号 + 原文） | 处置 |
| --- | --- | --- | --- |
| 1 | D 区"备份路径弹层三项"是事实错误 | `BackupConfigScreen.kt:289-293` 只传 `onSelectSysDir`；`FilePickerSheet.kt:38/46/54/62/70` 全 `?.let` ⇒ 一张卡 | 已就地修正 D 区该行；改文档不改代码 |
| 2 | D 区"本地无 BackupOptions / RestoreOptions 弹层"是事实错误 | `AppBackupSettingsPage.ets:257-263`（备份三卡）/ `:264-271`（恢复两卡）实为两个弹层，藏在 `activeSheet==='backup'/'restore'` 分支 | D 区第 105 行的"8 个分支"表述易读成缺弹层，此处注明两弹层存在；真差异是形态与禁用态 |
| 3 | 子目录默认值 `legado` 页面不显示、只存 | `BackupConfigScreen.kt:185` `defaultValue = "legado"`；`WebDavConfig.ets:37` `dir: 'legado'`；`AppBackupSettingsPage.ets:134` 空值显示 `'（根目录）'` | 批 2 处置（行内输入 + 默认值） |
| 4 | 配置维度 9 项顺序与本地不同 | `help/storage/BackupConfig.kt:145-155` 首项 `readConfigKey`、末项 `mangaKey`；`BackupRepository.ets:628-636` 首项 `localBook` | 批 5 拆 Tab 时按上游顺序重排 |
| 5 | 备份侧与恢复侧数据库清单是同一个数组（别名） | `help/storage/BackupConfig.kt:126-127` `val backupDbIgnoreKeys = dbIgnoreKeys`；本地 `BackupRepository.ets:627-656` 只一份 `categoryOptions`，两侧共用（页面 `:276` 取不同 ignoredKeys） | 用户不可感知，进笔记修正表；本地语义已等价，不改代码 |
| 6 | FilePickerSheet 默认标题 `select_operation`=「选择操作」 | `FilePickerSheet.kt:25`；`values-zh-rCN/strings.xml:2012`；`AppBackupSettingsPage.ets:250-253` 路径弹层标题为「备份路径」 | 批 4 处置（弹层标题） |

**第 2 轮新增（用户可感知行为缺口，1 条）**

| # | 属性 | 证据（文件:行号 + 原文） | 处置 |
| --- | --- | --- | --- |
| 7 | 保存账号密码后自动测试 | `BackupConfigViewModel.kt:144-153` `saveWebDavAuth()` 写完调 `testWebDav()`；`Index.ets:6886-6895` `saveWebDavSettings()` 只 `WebDavConfigStore.save`，无 `testWebDav`；本表 F 区 `:89` 只记 ⚠* trim 语义、未记此行为 | 批 2 处置（保存后串一次测试）；补进 F 区账号保存语义行 |

**轻微项（不进收敛计数）**

| 属性 | 上游 | 本地 |
| --- | --- | --- |
| 卡片圆角 | `OptionSheet.kt:65` 12.dp | `AppBackupSettingsPage.ets:387` 14 |
| 开关行描述字号 | `SettingItem.kt:124-132` 12sp | `AppBackupSettingsPage.ets:404` 13 (`LABEL_MEDIUM`) |

**笔记修正（不进收敛计数）**

| 位置 | 原记 | 实测 | 处置 |
| --- | --- | --- | --- |
| `property-diff-backup.md:213` | 116 属性行 / ✓15 / ⚠91 / ⚠*10 | 总行 259、竖线行 159（含表头与 H 区统计表）、`✓` 符号 18 处（含符号说明行）；按属性行口径 H.1 自洽 | 不改统计表，注明口径 |
| 别名语义 | 备份/恢复数据库清单是同一个数组 | 本地共用一份数据，已等价 | 不改代码 |

#### H.7 符号回写（2026-11-23，批 1–8 已落地，见 `docs/VALIDATION.md` r359）

批 1–8 改完 `AppBackupSettingsPage.ets` 与 `Index.ets` 之后，按任务书第 17 行口径回写：只把本批**实际改过、且本地与上游现已一致**的属性行从 `⚠` / `⚠*` / `❓` 改成 `✓`，行尾追加 `（批 N 已改，见 VALIDATION r359）`；**本批没改的行一律保持原结论符号与原文不动**。

- 回写 52 行：批 1 × 1 / 批 2 × 12 / 批 3 × 2 / 批 4 × 8 / 批 5 × 5 / 批 7 × 24。批 6 改的是宿主 `Index.ets` 的私法与回调，不涉及本表可感知属性行，故 0 行。
- 回写后 A–G 区正文符号分布：`✓` 67 行、`⚠`/`⚠*` 49 行、`❓` 0 行（统计口径 `sed -n '45,198p' property-diff-backup.md | grep -c`）。
- H.1 统计表（`:204-215`）保留开工时的历史快照，不随之改写；它记的是 11-20 基线状态，不是回写后的当前态。
- 仍为 `⚠` 的代表行：页面容器 / 顶栏 / 滚动容器（A 区结构，未改）、组容器与行体精度（B/C 区，未改）、路径弹层三项语义（D 区，未改）、弹层标题 20 vs 16、弹层高度、Tab 卡片形态（D/E 区，未改）、架构差异与备份流程分支（G 区，未改）。这些行的结论符号与原文都没动。

#### H.8 剩余差异项符号回写（2026-11-23，见 `docs/VALIDATION.md` r361）

这一批把 H.7 之后仍为 `⚠` / `⚠*` 的行里**真正改到与上游一致**的 42 行改成 `✓`，行尾追加 `（剩余差异项已改，见 VALIDATION r361）`；没对齐的行保持原符号与原文不动。

- 回写 42 行分布：A 区 10（顶栏/内边距/分组标题/提示/进行中/兼容说明/弹层头部）、B 区 6（组容器/圆角三档/行间距/底衬/分隔线触发）、C 区 11（保存语义/测试行/开关行卡/描述字号/leading 图标/标题字重/箭头/内边距/禁用态/分隔线缩进）、D 区 3（路径单卡/标题样式/头部动作）、E 区 4（复选框/Tab 卡片/行内边距/数据库维度）、F 区 4（账号描述/文件选择器文案/确认按钮/自造文案）、G 区 4（备份流程/导入选择器/测试态/空路径行为）。
- 回写后 A–G 区正文符号分布：`✓` 109 行、`⚠` / `⚠*` 7 行、`❓` 0 行。
- 仍为 `⚠` 的 7 行（`:47` 页面容器 / `:50` 滚动容器 / `:57` 滚动回弹 / `:58` 页面背景 / `:62` 弹层容器 / `:125` 弹层高度 / `:187` 状态层形态）：这些是平台机制差异或本仓既定架构，没有上游同名能力，不写 `✓`，结论符号与原文保持不动。
- H.1 统计表（`:204-215`）继续保留开工基线快照，不随之改写。

#### H.9 最后 7 行 ⚠ 的处置（2026-11-23，见 `docs/VALIDATION.md` r362）

H.8 之后仍为 `⚠` 的 7 行，本轮逐行处置：能对齐的改代码并改 `✓`；平台确实没有对应能力的改 `🚫` 并给出 SDK 声明文件的缺口行号；SDK 不缺的保留 `⚠` 并写明理由。

- `:47` 页面容器 → `✓`。`AppScaffold` 的 `nestedScroll(scrollBehavior.nestedScrollConnection)` 语义由 `.onDidScroll(() => this.updateHeader())` → `updateHeader()` 算出连续折叠进度 → `collapseFraction` 传给 `CollapsingSettingsHeader` 承接，顶栏随滚动连续折叠（上机 `s20-list-scrolled.jpeg` 验证）。`Scaffold` 在 `ets/component/*.d.ts` 无同名声明（grep 0 命中），四个槽位分别落在顶栏组件、`List`、根背景、`promptAction.showToast`。
- `:50` 滚动容器 → `✓`。`Scroll + Column` 换成 `List + ListItem`，两个 `ListItem` 一一对应上游 `:168` 与 `:232` 两个 `item {}`；垂直内边距改 `contentStartOffset(16)` / `contentEndOffset(120)`（`list.d.ts:1054` / `:1090`），与 `adaptiveContentPadding(top, bottom = 120.dp)` 同义；水平 16 由 `List` 自身 `padding` 承担。
- `:57` 滚动回弹 → `🚫`。`enums.d.ts:1494-1526` 的 `declare enum EdgeEffect` 只有 `Spring` / `Fade` / `None`（`None` 在 `:1525`），无 Compose Android 12+ 的 stretch 档位；`StretchingOverscrollEffect` 在 `ets/` 全目录 0 命中。
- `:58` 页面背景 → `✓`。底色改用 `themeColorBackground`（`ThemePalette.ets:1143` = `colors.background`），与上游 `AppScaffold.kt:81-87` 取同一令牌；整页贴图与 blur 由宿主 `pages/Index.ets:13487-13499` 承担。
- `:62` 弹层容器 → `✓`。容器色 `themeColorSurfaceTertiary`、`dragBar: true`、`showClose: false`、头部 `Stack` 双槽（标题居中 + `endAction` 图标）四项对齐 `AppModalBottomSheet.kt:62-64` 与 `:175-204`。
- `:125` 弹层高度 → `✓`。`height: SheetSize.FIT_CONTENT`（`common.d.ts:7968-7977`）贴合内容，内层滚动区 `constraintSize({ maxHeight: sheetScrollMaxHeight(0) })` 封顶屏高 80%（`:272-290`）。
- `:187` 状态层形态 → 本轮仍为 `⚠`（r363 已改 `✓`，见 H.10）。

- 回写后 A–G 区正文符号分布：`✓` 114 行、`⚠` 1 行、`🚫` 1 行、`❓` 0 行（口径 `sed -n '45,198p' property-diff-backup.md | grep -c '✓'`，`🚫` 行用 read 工具逐行确认）。
- H.1 统计表（`:204-215`）继续保留开工基线快照，不随之改写。

#### H.10 状态层形态改为真 UDF（2026-11-23，见 `docs/VALIDATION.md` r363）

H.9 之后只剩 `:187` 状态层形态一行 `⚠`。ArkUI 侧 `@Observed` / `@ObjectLink` / `enum` / `class` 声明齐全，SDK 一行不缺，不满足 `🚫` 的判据，所以这一行按「实现」处置，不留 `⚠`。

- 新增 `entry/src/main/ets/viewmodel/BackupConfigViewModel.ets`（753 行），与上游 `BackupConfigContract.kt`(97) + `BackupConfigViewModel.kt`(414) 同构：
  - `BackupConfigUiState`(`:72`)：`settings` / `activeSheet` / `activeDialog` / `loadingTitle` / `backupNames` / `ignoreItems` / `backupIgnoreItems` / `dbIgnoreItems` / `backupDbIgnoreItems` / `authAccount` / `authPassword` / `authPasswordVisible` / `fallbackError` / `editingKey` / `inputDraft` / `ignoreTab`，`clone()` 深拷贝；对应上游 `BackupConfigUiState`(`BackupConfigContract.kt:9-19`)。
  - `BackupConfigSheet`(`:19`) 七项对应上游 `:28-36`；`BackupConfigDialogKind`(`:31`) + `BackupLoadingTitle`(`:39`) 对应 `:38-47`；`BackupConfigIntentKind`(`:117`) 覆盖上游 `:49-88` 的三十七项 intent，另加页面所需的行内输入与副作用回报项；`BackupConfigEffectKind`(`:192`) 六项对应 `:90-97`，另加执行类 effect。
  - `BackupConfigViewModel`(`:284`)：`bindStateSink` / `bindEffectSink` / `syncSettings` / `rebuildIgnoreItems` / `onIntent`（唯一入口）/ `ignoreItemsOf`；私有转移与上游同名方法一一对应（`saveWebDavAuth` 写完账号紧接 `testWebDav`、`requestBackup` 的空路径早退、`loadNetworkBackups` 失败落 `ConfirmLocalRestoreFallback` 等）。
- 页面 `entry/src/main/ets/pages/AppBackupSettingsPage.ets` 删掉本地两个 enum、一个 interface、四张键/标题表与 15 个 `@State`，改为单个 `@State state: BackupConfigUiState`(`:100`) + `private viewModel`(`:106`)；`aboutToAppear`(`:111`) 挂接状态与副作用订阅；全部交互经 `send`(`:132`) / `sendValue`(`:136`) / `sendMode`(`:143`) / `sendBool`(`:149`) / `sendSheet`(`:155`) / `beginEdit`(`:162`) / `commitEdit`(`:170`) 进 `onIntent`；副作用由 `handleEffect`(`:188`) 执行并回灌。`collapsedHeader` / `headerFraction`(`:101-103`) 属顶栏折叠进度，上游在 `TopAppBarState` 而非 `UiState`，保留为页面 `@State`。
- 宿主 `entry/src/main/ets/pages/Index.ets:12734-12763` 的接线未变：页面仍通过 `onWebDavSettingsChange` / `onSaveIgnoreItems` / `onChooseBackupPath` 等回调让宿主做持久化与系统 picker，状态层的 effect 只是把这些回调的触发点收进一处。
- 上机验证（`s30`–`s50` 系列截图，见 `docs/VALIDATION.md` r363）：页面、两组设置行、五类弹层、三个对话框、忽略面板两页签的勾选与保存回读均正常。
- 回写后 A–G 区正文符号分布：`✓` 115 行、`⚠` 0 行、`🚫` 1 行、`❓` 0 行。
- H.1 统计表（`:204-215`）继续保留开工基线快照，不随之改写。
