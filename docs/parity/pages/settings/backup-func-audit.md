# 备份与恢复功能盘查清单

盘查对象：上游 `N:\HarmonyProjects\legado-with-MD3`（Android，Compose）与本地 `N:\HarmonyProjects\legado-with-md3-harmonyos`（ArkTS）。
本文件只记事实与缺口，边查边写。每一条都带两端的 `文件:行号`，行号以本次盘查当时的内容为准。

---

## 一、上游功能面（按文件）

### 1.1 `app/src/main/java/io/legado/app/help/storage/Backup.kt`（406 行）

| 功能 | 行号 | 说明 |
| --- | --- | --- |
| 备份文件清单 30 项 | `:67-99` | `backupFileNames` |
| 备份文件名 | `:102-111` | `"backup{yyyy-MM-dd}-{deviceName}.zip"`，deviceName 非空才带后缀，过 `normalizeFileName()` |
| 是否需要自动备份 | `:113-116` | `lastBackup + 1 天 < now` |
| 每日自动备份 | `:118-133` | `autoBack()`：双重 `shouldBackup` 检查 + `hasBackUp(name)` 已存在则只更新 `lastBackup` |
| autoBack 调用点 | `ui/main/MainActivity.kt:1214`、`ui/book/read/ReadBookController.kt:1855`、`:2579`、`MangaReaderDataRepository.kt:213` | 启动、阅读页 onPause、`ReadBookEffect.BackupNow` |
| 备份主流程 | `:143-356` | 写 `lastBackup` → 逐类写 JSON → config.xml → 落盘 → 上传 WebDAV → `upBgs` 上传背景图 |
| 逐类写入与忽略门禁 | `:149-195` | 每类 `dbIsNotIgnored(key, true)` |
| 空列表不落盘 | `:358-375` | `writeListToJson` 里 `if (list.isNotEmpty())` |
| readConfig / shareReadConfig / themeConfig / directLinkUpload / coverRule 五个独立开关 | `:196-224` | directLinkUpload **无忽略开关** |
| config.xml 生成 | `:226-300` | 三条兼容映射、`keyIsNotIgnore` 过滤、`webDavPassword` 单独 AES、按类型写 XML |
| 落盘文件名 | `:301-312` | `onlyLatestBackup` 时 `backup.zip`，否则 `zipFileName` |
| WebDAV 上传 | `:314-320` | 用 `zipFileName`（与落盘名可能不同），失败只记日志 |
| 备份后上传背景图 | `:346-356` | `AppWebDav.upBgs(...)` |
| 清理临时文件 | `:378-406` | 两个 `copyBackup` 重载 + `clearCache()` |

### 1.2 `help/storage/Restore.kt`（609 行）

| 功能 | 行号 |
| --- | --- |
| 入口 `restore(context, uri)` | `:91-112` |
| 书架恢复（三方合并） | `:130-156` `planBookRestore` + `runInTransaction` |
| 逐类恢复（21 类） | `:157-299` |
| servers.json 明文/密文双分支 | `:300-317` |
| directLinkUploadRule.json → ACache | `:318-325` |
| themeConfig 覆盖 + `upConfig()` | `:326-335` |
| coverRule 覆盖 | `:336-345` |
| readConfig + shareReadConfig 覆盖 + `refresh()` + `ReadConfigUpdateBus.post` | `:346-376` |
| config.xml → `applyConfigMap` | `:377-387` |
| 恢复收尾四步 | `:389-397` |
| 本地书可用性判定 | `:407-424` |
| 阅读记录三条恢复 + 别名合并 | `:426-503` |
| `applyConfigMap` | `:519-560` |
| `readXmlToMap` / `fileToListT` | `:562-609` |
| httpTTS 目录与音色恢复 | `:572-587` |

### 1.3 `help/AppWebDav.kt`（481 行）

| 功能 | 行号 |
| --- | --- |
| 默认地址与三子目录 | `:70-73` |
| `isConfigured` / `isOk` / `isJianGuoYun` | `:101-109` |
| `rootWebDavUrl` 拼接 | `:111-122` |
| `upConfig()` 建四目录 | `:124-171` |
| `ensureConfigured()` | `:173-181` |
| `checkAuthorization` | `:190-197` |
| `getBackupNames()` | `:199-215` |
| `restoreWebDav(name)` | `:217-228` |
| `hasBackUp(name)` | `:230-236` |
| `lastBackUp()` | `:238-254` |
| `testWebDav()` | `:256-282` |
| `backUpWebDav(fileName)` | `:290-296` |
| `getAllBgWebDavFiles` / `upBgs` / `downBgs` | `:301-340`（`downBgs` 只有取集合，无下载实现） |
| `exportWebDav` 两个重载 | `:341-368`，调用点 `ExportBookService.kt:335/490/960` |
| `uploadBookProgress` 两个重载 | `:369-408` |
| `getProgressUrl` / `getProgressFileName` | `:410-416` |
| `getBookProgress` | `:421-447` |
| `downloadAllBookProgress()` | `:449-480`，唯一调用点 `App.kt:247-251` |

### 1.4 主页备份卡片（`ui/main/home/HomeScreen.kt` + `HomeContract.kt` + `HomeViewModel.kt`）

| 功能 | 行号 |
| --- | --- |
| 卡片 UI `WebDavBackupCard` | `HomeScreen.kt:1165-1272` |
| 四态文案 | `HomeScreen.kt:1180-1195`：加载中 / 有备份（`home_latest_backup_value` 带日期）/ 读取失败（error 色）/ 无备份 |
| 三按钮 | `HomeScreen.kt:1246-1268`：备份 `CloudUpload` / 恢复 `CloudDownload` / 设置 `Settings`，`enabled = !isActionRunning` |
| 卡片可见性开关 | `HomeScreen.kt:715-724`，`HomeDashboardSection.WebDavBackup` |
| 状态字段 | `HomeContract.kt:25-28` `latestBackup` / `isBackupLoading`(默认 true) / `isBackupLoadError` / `isBackupActionRunning` |
| `HomeBackupUi` | `HomeContract.kt:44-48` `name` + `lastModify` |
| 备份目的地枚举 | `HomeContract.kt:111-115` `Local("local")` / `WebDav("webdav")` / `LocalAndWebDav("both")` |
| 备份 intent | `HomeContract.kt:61-67` `BackupClick` / `BackupDestinationSelected` / `BackupDirectorySelected` |
| 恢复 intent | `HomeContract.kt:68-73` `RestoreClick` / `RestoreFromLocal` / `RestoreFromNetwork` / `RestoreLocalFileSelected` / `ConfirmRestore` |
| 备份/恢复 sheet | `HomeContract.kt:106-109` `BackupOptions` / `RestoreOptions` |
| 恢复确认对话框 | `HomeContract.kt:101` `ConfirmRestore(backupName)` |
| `requestBackup` | `HomeViewModel.kt:215-235`：WebDav 直传；否则读 `backupPath`，空则 emit `SelectBackupDirectory`，非 content scheme 则 emit `RequestBackupStoragePermission` |
| `backup` | `HomeViewModel.kt:238-273`：`backupActionMutex.tryLock()` 门禁 → `isActionRunning=true` → 写 `backupPath` → 非 Local 先 `refreshConfig()` → `backupRestoreUseCase.backup(path, mode)` → 成功 `ShowMessage(backup_success)`，非 Local 再 `refreshLatestBackup()` |
| `restore` | `HomeViewModel.kt:301-323`：`backupActionMutex` 门禁 → `webDavBackupUseCase.restore(name)` |
| `requestRestore` | `HomeViewModel.kt:198-213`：无备份 → 按 `isLoadError` 给两种文案；有则开 `ConfirmRestore(backup.name)` 对话框 |
| `refreshLatestBackup` / `loadLatestBackup` | `HomeViewModel.kt:328-360` |
| `backupActionMutex` | `HomeViewModel.kt:46` |

### 1.5 引导页（`feature/onboarding/`）

| 功能 | 行号 |
| --- | --- |
| 契约 4 文件：Contract / RouteScreen / Screen / ViewModel | `OnboardingContract.kt` / `OnboardingRouteScreen.kt` / `OnboardingScreen.kt` / `OnboardingViewModel.kt` |
| WebDAV 三输入 | `OnboardingContract.kt:33-35` `UpdateWebDavUrl` / `UpdateWebDavAccount` / `UpdateWebDavPassword` |
| 应用访问密码输入 | `OnboardingContract.kt:38` `UpdateAppAccessPassword`（写入 `LocalConfig.password`，即备份加密密码来源） |
| 保存并测试 | `OnboardingContract.kt:39` `SaveAndTestWebDav` → `OnboardingViewModel.kt:90-101`（`saveWebDavConfig()` + `webDavBackupUseCase.test()`，失败 `onboarding_webdav_test_error`） |
| 拉远端备份列表 | `OnboardingContract.kt:40` `FetchBackups` → `OnboardingViewModel.kt:167-201`（`refreshConfig()` + `getBackupNames()`，坚果云超 700 个给提示） |
| 从远端恢复 | `OnboardingContract.kt:41` `RestoreBackup(name)` → `OnboardingViewModel.kt:204-229` |
| 从本地恢复 | `OnboardingContract.kt:43-44` `StartLocalRestore` / `RestoreLocalFile(uri)` → `OnboardingViewModel.kt:231-250` |
| 恢复后效果 | `OnboardingContract.kt:60` `ApplyDayNight` |

### 1.6 导出书籍到 WebDAV（`service/ExportBookService.kt`）

| 功能 | 行号 |
| --- | --- |
| 导出设置开关 | `:333` / `:488` / `:958` `if (currentExportSettings.exportToWebDav)` |
| 实际调用 | `:335` / `:490` / `:960` `AppWebDav.exportWebDav(bookDoc.uri, filename)` |
| 目标目录 | `AppWebDav.kt:341-368` 写 `buildRootUrl + "books/"`，`Content-Type: text/plain` |

### 1.7 书架管理页的导出设置（`ui/main/bookshelf/BookshelfManageScreen.kt`）

导出设置共 11 项（`:1040-1152`），其中第 9 项是「导出到 WebDav」：

| 项 | 行号 | 上游控件 |
| --- | --- | --- |
| 导出格式 | `:1040-1054` | `TinyDropdownSettingItem`（`export_type`） |
| 导出字符集 | `:1055-1067` | `TinyDropdownSettingItem`（`export_charset`） |
| 自定义字符集 | `:1068-1076` | `TinyClickableSettingItem`，点开对话框输入 |
| 导出文件夹 | `:1077-1082` | `TinyClickableSettingItem`，描述取 `ACache.getAsString(exportBookPathKey)` |
| 导出文件名 | `:1083-1092` | `TinyClickableSettingItem`，点开对话框输入 |
| 替换规则 | `:1093-1102` | `TinySwitchSettingItem`（`exportUseReplace`） |
| 自定义导出 | `:1103-1112` | `TinySwitchSettingItem`（`enableCustomExport`） |
| 导出包含章节名 | `:1113-1122` | `TinySwitchSettingItem`（`!exportNoChapterName`） |
| **导出到 WebDav** | `:1123-1132` | `TinySwitchSettingItem`（`exportToWebDav`） |
| 导出图片文件 | `:1133-1142` | `TinySwitchSettingItem`（`exportPictureFile`） |
| 并行导出 | `:1143-1152` | `TinySwitchSettingItem`（`parallelExportBook`） |

设置持久化：`PreferKey.kt:93` `const val exportToWebDav = "webDavCacheBackup"`；`BookExportSettingsRepository.kt:37` `exportToWebDav = compatDsBoolean(PreferKey.exportToWebDav) ?: false`，`:50` 回写；`BookExportSettings.kt:8` 默认 `false`。
实际生效点：`ExportBookService.kt:333/488/958` 三处 `if (currentExportSettings.exportToWebDav) { AppWebDav.exportWebDav(bookDoc.uri, filename) }`（`:335/490/960`）。

### 1.8 其它上游文件

| 文件 | 行号 | 内容 |
| --- | --- | --- |
| `help/storage/BackupRestoreLock.kt` | 全 15 行 | `Mutex` + `withLock` |
| `help/storage/BackupAES.kt` | 全 10 行 | `SymmetricCryptoAndroid("AES", MD5Utils.md5Encode(LocalConfig.password ?: "").encodeToByteArray(0,16))` |
| `help/storage/BackupConfig.kt` | `:11-38` / `:41-67` / `:96-102` / `:145-183` / `:413-488` | 20 项恒忽略键 / 四份忽略配置文件 / 19 项数据库键 / 9 项偏好键 / 判定与保存函数 |
| `help/WebDavManager.kt` | 全 354 行 | 21 个方法的门面 |
| `lib/webdav/WebDav.kt` | 全 512 行 | WebDAV 协议层，含 `upload(byteArray)` 与 `upload(uri)` 重载 |
| `utils/UrlUtil.kt` | `:26-40` | `replaceReservedChar` 15 条替换 |
| `utils/StringExtensions.kt` | `:169` | `normalizeFileName()` |
| `utils/AppPattern.kt` | `:38` | `fileNameRegex2 = Regex("[\\\\/:*?\"<>|]")` |
| `domain/model/settings/BackupSettings.kt` | 全文件 | 11 字段，无 `lastBackupTime` |
| `domain/usecase/WebDavBackupUseCase.kt` | 全 41 行 | 每个方法先 `syncConfig()` |
| `data/repository/BackupRestoreRepository.kt` | 全 24 行 | IO 调度 + `backupLocked` / `Restore.restore` |
| `data/repository/WebDavBackupRepository.kt` | 全 56 行 | 六个方法转发 `AppWebDav` |
| `data/repository/WebDavReadingProgressRepository.kt` | 全 59 行 | `ensureConfigured()` 后读写进度 |
| `ui/main/MainActivity.kt` | `:1089-1112` | `backupSync()`：远端更新时弹恢复确认对话框 |
| `ui/main/MainActivity.kt` | `:1207-1215` | `onDestroy` 里 `Backup.autoBack(this)` |
| `ui/config/onboarding/OnboardingViewModel.kt` | `:104/176/204` | 引导页拉远端备份列表并可恢复 |
| `App.kt` | `:247-251` | 启动时 `upConfig()` + `downloadAllBookProgress()` |

---

## 二、本地对应实现（`entry/src/main/ets/`）

| 文件 | 行数 | 承担的上游职责 |
| --- | --- | --- |
| `data/BackupRepository.ets` | 3790 | `Backup.kt` + `Restore.kt` + `BackupConfig.kt` 的大部分 |
| `data/BackupCrypto.ets` | 67 | `BackupAES.kt` |
| `lib/WebDav.ets` | 414 | `lib/webdav/WebDav.kt` |
| `lib/WebDavSync.ets` | 280 | `AppWebDav.kt` + `WebDavManager.kt` 的子集 |
| `lib/WebDavConfig.ets` | 180 | `BackupSettings.kt` + 存储 |
| `model/BookProgress.ets` | — | 进度文件名 |
| `pages/AppBackupSettingsPage.ets` | 962 | `BackupConfigScreen.kt` |
| `viewmodel/BackupConfigViewModel.ets` | 753 | `BackupConfigViewModel.kt` |
| `pages/Index.ets` | 13522 | 宿主侧全部 IO 接线 |

---

## 三、缺口清单（40 条，逐条状态见「本地」列）

| 编号 | 缺口 | 上游 | 本地 |
| --- | --- | --- | --- |
| 1 | 备份文件名不含 `deviceName`，也无 `normalizeFileName` 等价处理 | `Backup.kt:102-111` | 已补齐（2026-11-23）：`data/BackupRepository.ets` 的 `backupFileName(onlyLatest, deviceName)` 按上游 `getNowZipFileName()` 拼成 `backup<yyyy-MM-dd>-<deviceName>.zip`（只有日期，无时分秒）并过 `normalizeFileName`；两处调用都传 `this.webDavSettings.deviceName`（`lib/WebDavConfig.ets` 的 `WebDavSettings.deviceName`，设置页可改）。构建 `BUILD SUCCESSFUL` |
| 2 | 备份后不上传背景图 | `Backup.kt:346-356` 调 `AppWebDav.upBgs` | 已补齐（2026-11-23）：`lib/WebDavSync.ets` 新增 `hasBackup` / `listRemoteBackgrounds` / `uploadBackgrounds`（对齐 `AppWebDav.kt:298-338`：远端已有同名且本地存在才传）；`pages/Index.ets` 的 `allBackgroundImagePaths()` 收集八项路径、`uploadBackgroundsAfterBackup` 在两处备份流程末尾调用。构建 `BUILD SUCCESSFUL` |
| 3 | 无每日自动备份 | `Backup.kt:113-133` + `MainActivity.kt:1214` + `ReadBookController.kt:1855` | 已补齐（2026-11-23）：`pages/Index.ets` 新增 `autoBackupIfDue()`（带 `BackupRestoreLock`）+ `runAutoBackupIfDue()`，判据照 `Backup.kt:113-133` 的 `shouldBackup()`（`lastBackupTime + 24h` 未到直接返回；已配置 WebDAV 且远端已有同名备份则只更新 `lastBackupTime` 不上传；未配置时只在有固定 `backupPath` 时写本地副本，不弹系统保存框）；触发点 `entryability/EntryAbility.ets` 的 `onBackground()` 发 `autoBackup` 事件，`pages/Index.ets` 的 `aboutToAppear` 注册监听。构建 `BUILD SUCCESSFUL` |
| 4 | 启动时不批量对齐远端阅读进度 | `AppWebDav.kt:449-480`，调用点 `App.kt:247-251` | 已补齐（2026-11-23）：`lib/WebDavSync.ets` 新增 `downloadAllBookProgress(context, books)` —— 建「文件名 → lastModified」表（新旧两种命名规则都收），`lastModify <= book.syncTime` 跳过，进度比较 `durChapterIndex >` 或（相等且 `durChapterPos >`）才覆盖；`model/Book.ets` 加 `syncTime?: number`、`data/BookRepository.ets` 的 `BOOK_COLUMNS`/`toBookArgs`/`readBookRow` 打通该列；`pages/Index.ets` 新增 `alignAllBookProgress`，在 `aboutToAppear` 里 `checkNewWebDavBackup` 之后调用。构建 `BUILD SUCCESSFUL` |
| 5 | 恢复后不重新应用桌面图标 | `Restore.kt:389-397` `LauncherIconHelp.changeIcon` | 已补齐（2026-11-23，核对后确认既有能力等价）：`pages/Index.ets:8036` 的 `restoreWithSelection` 收尾已调 `this.applyThemeLauncherIcon()`（`:4838` 定义 → `selectLauncherIcon(iconId)` 切换桌面图标别名），注释在 `:8031-8035` 逐条对应上游三步（`setLanguage` 本地无语言切换 / `LauncherIconHelp.changeIcon` → `applyThemeLauncherIcon` / `ThemeConfigStore.applyDayNight` → `applyThemeMode`）。上游 `LauncherIconHelp.kt:33-60 changeIcon` 是 `setComponentEnabledSetting` 逐个别名开关，本地 `selectLauncherIcon` 是 HarmonyOS 侧等价能力 |
| 6 | `directLinkUploadRule.json` 只出现在清单里，备份不写、恢复不读 | `Backup.kt:249-253` + `Restore.kt:318-325` | 已补齐（2026-11-23）：新建 `lib/DirectLinkUpload.ets`（`DirectLinkRule` + `DIRECT_LINK_RULE_FILE_NAME = 'directLinkUploadRule.json'` + `DirectLinkUploadStore` 读写 preferences `legado_direct_link_upload` + `upload()` 走 rcp `MultipartForm`/`FormFieldFileValue`）；`data/BackupRepository.ets` 的 `buildBackupArchive` 写该文件、`restore()` 读该文件，备份与恢复两侧都有分支。构建 `BUILD SUCCESSFUL` |
| 7 | 备份加密密码恒为空串 | `BackupAES.kt` 用 `LocalConfig.password`（应用访问密码） | 已补齐（2026-11-23）：新建 `lib/LocalPasswordStore.ets`（preferences `legado_local_password`、键 `password`，与上游 `LocalPreferencesKeys.PASSWORD` 同名）；`data/BackupRepository.ets` 的 servers.json 与 config.xml 的 `web_dav_password` 加解密都先 `await LocalPasswordStore.load(context)` 再派生密钥（原来恒传空串）；`data/PrivateAccessRepository.ets` 的 `setPassword` 末尾同步写一份，`pages/Index.ets` 的引导页本地密码输入即时落盘。构建 `BUILD SUCCESSFUL in 22 s 778 ms` |
| 8 | 备份不写 `searchHistory.json`，本地也无该数据源 | `Backup.kt:180-182` + `Restore.kt:214-221` | 已补齐（2026-11-23）：`data/RdbSchema.ets` 新增 `search_keywords` 表（`word` 主键 / `usage` / `lastUseTime`）并把版本 10 → 11；新建 `model/SearchKeyword.ets` + `data/SearchKeywordRepository.ets`（`loadAll`/`saveKeyword`/`deleteKeyword`/`clearAll`/`importKeywords`/`exportKeywords`）；`data/BackupRepository.ets` 的 `buildBackupArchive` 写 `searchHistory.json`、`restore()` 有对应分支；`pages/SearchPage.ets` 搜索历史区由写死空态改为真数据（`rememberKeyword` / `deleteHistoryKeyword` / `confirmClearHistory`）。上机已验证搜索历史可写可删。构建 `BUILD SUCCESSFUL` |
| 9 | 恢复不覆盖 readConfig.json / shareReadConfig.json 文件 | `Restore.kt:346-376` `copyFileAtomic` + `refresh()` + `ReadConfigUpdateBus.post` | **非缺口（2026-11-23 复核）**：本地没有「配置文件即真源」的结构（样式表在 `ReaderSettingsRepository` 的 `backgroundStyles` 里），等价做法已实现 —— `data/BackupRepository.ets:2596 restoreReaderSettings` 先 `stylesFromAndroidReadConfig(records, current.backgroundStyles)` 按 `readConfig.json` 数组整份重建样式表（注释 `:2607-2611` 写明这一对应关系），再按 `config.xml` 的 `readStyleSelect` 取选中的那份应用全部阅读参数；`shareLayout` 为真时改读 `shareReadConfig.json`（`:2619-2625`，对齐上游 `ReadBookConfig.kt:196` 的 `config get() = if (shareLayout) shareConfig else durConfig`）。上游 `ReadConfigUpdateBus.post` 的四个 `ConfigUpdateAction` 在本地对应「恢复后 `this.settings` 整份刷回 @State 并下发」，阅读器开着时由 `applyThemeMode`/设置快照重建排版 |
| 10 | 恢复收尾缺 `setLanguage` + `applyDayNight` | `Restore.kt:389-397`；`data/repository/AppLocaleRepository.kt:49-56`/`:83-94`；`constant/PreferKey.kt:5`；`res/values/array_values.xml:87-92` | 已补齐（2026-11-24）：新建 `lib/AppLocaleRepository.ets` —— 四档 `auto`/`zh`/`tw`/`en` 与上游 `normalizeLanguage`（`AppLocaleRepository.kt:83-86`）逐档一致，`setLanguage(context, language)` 走「归一化 → 值变化才写偏好（preferences `legado_app_locale`、键 `language` 与 `PreferKey.language` 同名）→ 调平台」，`applyPersisted(context)` 在启动时重放（对应上游 `AppLocaleRepository.kt:36-44` 初始化即对齐平台 locale）；平台层用 `i18n.System.setAppPreferredLanguage`（`@ohos.i18n.d.ts:314`，`auto` 传 `default` 跟随系统，简繁按 `zh-Hans`/`zh-Hant`，见 `platformLanguageOf`）。接线四处 —— `pages/OtherSettingsPage.ets` 的「语言」下拉改四档值 `APP_LANGUAGE_VALUES` + `labelOf: appLanguageLabel`（原来选项是显示文案本身、选中只改 @State 不落盘），`changeLanguage` 调 `AppLocaleRepository.setLanguage`，`aboutToAppear` 读回落盘值；`pages/Index.ets` 的 `restoreStartupState` 开头调 `AppLocaleRepository.applyPersisted`；`data/BackupRepository.ets` 的 config.xml 写出侧补 `language` 键（上游 `Backup.kt:258-303` 的 `asMap()` 全量导出且 `language` 不在 `alwaysIgnoredPreferenceKeys` 里）、恢复侧新增 `restoreLanguage` 从 config.xml 读回并交给平台（对齐 `Restore.kt:392` 收尾重放）；`pages/Index.ets:8031-8037` 的收尾注释同步更新。`applyDayNight` 与桌面图标两项此前已对上（见第 5 条）。构建 `BUILD SUCCESSFUL in 21 s 544 ms` |
| 11 | 远端有更新备份时只弹 toast，不弹恢复确认框 | `MainActivity.kt:1097-1111` | 已补齐（2026-11-23）：`pages/Index.ets` 的 `checkNewWebDavBackup` 重写 —— 判据改「远端最新备份时间与本地 `lastBackupTime` 相差 ≤ 60 秒才算同一份」，命中先写回 `lastBackupTime` 再 `showAlertDialog` 问是否恢复（原来只 `showUnavailableAction` 一条提示）。构建 `BUILD SUCCESSFUL` |
| 12 | 忽略配置只有两份扁平数组 | `BackupConfig.kt:41-67` 四份（restoreIgnore/backupIgnore/dbIgnore/backupDbIgnore）；`:96-102` dbIgnoreKeys 19 项；`:145-155` ignoreKeys 9 项；`:413-439` `keyIsNotIgnore(key, isBackup)` 分两层查 | 已补齐（2026-11-23）：`BackupIgnoreLists` 改四份、`loadIgnoreLists`/`saveIgnoreLists` 用四个同名偏好键、新增 `BackupIgnoreScope` + `preferenceIgnoreKeys`(9)/`databaseIgnoreKeys`(19)/`isCategoryIgnored`/`ignoreScopeOf`；备份与恢复两侧 20+ 处判据改走分层查表；`pages/Index.ets` 四个 `@State` + `backupIgnoreScope()`/`restoreIgnoreScope()`；`viewmodel/BackupConfigViewModel.ets` 四组忽略项各由对应那份键喂、四个 Save intent 分别出 `ignore`/`backupIgnore`/`dbIgnore`/`backupDbIgnore`；页面 `persistIgnoreItems` 按 scope 只交对应维度。构建 `BUILD SUCCESSFUL in 22 s 852 ms` |
| 13 | 恒忽略键里 `backupPath` 被写成 `backupUri` | `BackupConfig.kt:11-38` 有 `backupPath` | **非缺口（2026-11-23 更正）**：上游 `constant/PreferKey.kt:79 const val backupPath = "backupUri"` —— 常量名是 `backupPath`、值是 `"backupUri"`，`BackupConfig.kt` 的 `alwaysIgnoredPreferenceKeys` 收的是这个常量的值，所以本地 `data/BackupRepository.ets` 写 `backupUri` 与上游一致 |
| 14 | 阅读进度远端文件名规则不同 | `AppWebDav.kt:410-416` `"${name}_${author}".normalizeFileName()` + `replaceReservedChar` | 已补齐（2026-11-23）：`model/BookProgress.ets` 新增 `normalizeFileName` + `replaceReservedChar`（19 对转义，逐条照 `UrlUtil.kt:26-46`）+ `bookProgressFileName`；`lib/WebDavSync.ets` 读时先探新名再回退旧名 |
| 15 | `WebDav.ets` 无 `upload(byteArray)` 与 `upload(uri)` 重载 | `WebDav.kt:410`、`:431` | 已补齐（2026-11-23）：`lib/WebDav.ets` 新增 `uploadBytes(data: ArrayBuffer, remoteUrl, contentType)`、`uploadUri(uri, remoteUrl, contentType)`、`readUriBytes(uri)`（fileIo 读全量后转 ArrayBuffer）；`lib/WebDavSync.ets` 的 `uploadBookProgress` 改走 `uploadBytes`，不再落临时文件。构建 `BUILD SUCCESSFUL` |
| 16 | 无备份恢复互斥锁 | `BackupRestoreLock.kt:6-14` `object` + `Mutex` + `withLock`；五处调用 `Backup.kt:121`/`:138`、`Restore.kt:92`/`:119`、`AppWebDav.kt:220` | 已补齐（2026-11-23）：新建 `lib/BackupRestoreLock.ets`（Promise 队列实现同样的串行语义，`isRunning()` + `withLock`）；`pages/Index.ets` 七个入口全部改「带锁薄包装 + `run*` 实现」——`createLocalBackup`→`runLocalBackup`、`autoBackupIfDue`→`runAutoBackupIfDue`（锁内二次判 `shouldBackup`，对齐 `Backup.kt:121`）、`createLocalBackupBoth`→`runLocalBackupBoth`（内部走不带锁的 `runLocalBackup`）、`restoreNetwork`→`runRestoreNetwork`、`backupToWebDav`→`runBackupToWebDav`、`restoreFromWebDav`→`runRestoreFromWebDav`、`selectLocalBackup`→`runSelectLocalBackup`；`restoreWithSelection` 不再套锁（由三个已持锁的入口调用，队列不可重入）。构建 `BUILD SUCCESSFUL in 20 s 928 ms` |
| 17 | 书架管理页导出设置缺 6 项 | `BookshelfManageScreen.kt:1040-1152` 共 11 项 | 已补齐（2026-11-23）：新建 `data/BookExportSettings.ets`（10 字段 + `BookExportSettingsStore`，键名与上游 `PreferKey.kt` 同名）；`pages/BookshelfManagePage.ets` 的 `ExportSettingsContent()` 重写成 11 项 —— 导出格式 `UiDropdown`(EXPORT_TYPES)、导出字符集 `UiDropdown`(COMMON_EXPORT_CHARSETS)、自定义字符集（`openCustomExportInput` 对话框，空回落 UTF-8）、导出文件夹（`DocumentSelectMode.FOLDER` + `fileShare.persistPermission` + 可写探测，键 `exportBookPath` 与上游 ACache 同名）、导出文件名（对话框，五占位符 `{name}/{author}/{group}/{source}/{remark}`）、替换净化、自定义导出、导出包含章节名、导出到WebDav、导出插图文件、并行导出（六个开关）；新增 `CustomExportDialogContent` 对齐 `:1248-1371`（全本/范围两单选 + 范围校验 `regexEpisode` + 每卷章数 + 分卷文件名模板 + `Analyzed:` 预览）。构建 `BUILD SUCCESSFUL in 16 s 850 ms` |
| 17b | 无「导出到 WebDav」实际生效点 | `ExportBookService.kt:333/488/958` → `:335/490/960` `AppWebDav.exportWebDav(bookDoc.uri, filename)`，写 `rootUrl + "books/"`，`Content-Type: text/plain` | 已补齐（2026-11-23）：`lib/WebDavSync.ets` 新增 `exportBytesToWebDav` / `exportFileToWebDav`（`buildExportsUrl` = `root + 'books/'`，MIME `text/plain`）；新建 `data/BookExporter.ets` 作为执行层，`exportOne`/`exportSegmented` 在落盘后按 `exportToWebDav` 上传；`pages/Index.ets` 的 `exportBookAsEpub`/`exportBookSegmented` 与书架管理页三条入口都走同一份设置与目录 |
| 18 | 引导页不能从 WebDAV 恢复 | `OnboardingViewModel.kt:90-250`（`SaveAndTestWebDav` / `FetchBackups` / `RestoreBackup` / `StartLocalRestore` / `RestoreLocalFile` / `ApplyDayNight`） | 已补齐（2026-11-23）：`pages/OnboardingPage.ets` 第 2 页整段重写成上游 `OnboardingScreen.kt:161-217` 的 `WebDavPage` —— 三个可编辑输入框（服务器地址 / 账号 / 密码）+「恢复」「保存」两颗按钮 + 本地密码说明 + 第四个本地密码输入框；新增 `BackupSelectorContent` / `RestoreErrorContent` 两个 `@Builder` 走 `openCustomDialog`（对齐上游 `BackupSelectorDialog` / `RestoreErrorDialog`）；`pages/Index.ets` 新增 `onboardingWebDavUrl/Account/Password/AppPassword`、`onboardingBusyText`、`onboardingBackupNames`、`onboardingRestoreError` 七个 `@State` 与 `syncOnboardingInputs` / `persistOnboardingWebDav` / `saveAndTestOnboardingWebDav` / `fetchOnboardingBackups` / `restoreOnboardingBackup` / `dismissOnboardingBackupSelector` / `restoreOnboardingLocal` / `dismissOnboardingRestoreError` / `updateOnboardingAppPassword` 九个方法，渲染处补传 17 个参数。本地密码输入即时落盘（对齐上游 `UpdateAppAccessPassword` 直接写 `LocalConfig.password`）。构建 `BUILD SUCCESSFUL in 20 s 87 ms` |
| 19 | 主页备份卡片四态与上游不一致 | `HomeScreen.kt:1180-1195` 四态（加载中 / 有备份带格式化日期 / 读取失败用 error 色 / 无备份），`isBackupLoading` 默认 `true` | 已补齐（2026-11-23）：`pages/HomePage.ets` 把 `webDavBackupName` + `webDavState` 换成 `latestBackupName` / `latestBackupTime` / `backupLoading` / `backupLoadError` / `backupActionRunning` 五个 `@Prop`；新增 `backupSubtitleText()` 按上游 `HomeScreen.kt:1173-1195` 的四态顺序出文案（加载中 / `最近备份：<格式化日期>` / 无法获取 / 暂无），失败态文字色用 `themeColorError`；新增 `formatBackupTime(timestamp)` 用 `intl.DateTimeFormat` 的 `dateStyle: 'medium'` + `timeStyle: 'short'`（对应上游 `DateFormat.getDateTimeInstance(MEDIUM, SHORT)`）；`pages/Index.ets` 的 `homeLatestBackupName`/`homeLatestBackupTime`/`homeBackupLoading`/`homeBackupLoadError`/`homeBackupActionRunning` 五个 `@State` 由 `refreshLatestBackup`/`loadLatestBackup` 维护，`homeBackupRefreshToken` 对应上游 `backupRefreshJob?.cancel()` 的作废语义。构建 `BUILD SUCCESSFUL in 19 s 721 ms` |
| 20 | 主页备份/恢复/设置三按钮的样式与禁用态 | `HomeScreen.kt:1246-1268` `SmallTonalButton`，`enabled = !isActionRunning` | 已补齐（2026-11-23）：`pages/HomePage.ets` 新增 `@Builder BackupTonalButton(icon, label, buttonEnabled, action)`，底色 `themeColorSurfaceSecondary`（= surfaceContainerLow）、禁用时换 `themeColorOutlineVariant` 且内容 `opacity(0.38)`、圆角 50、内距 8/4、图标与文字间距 4（对齐上游 `SmallTonalButton.kt:12-51` 与 `SeriesIconButton.kt:288-303`）；三颗按钮的 `buttonEnabled` 都传 `!this.backupActionRunning`，`onClick` 里先判 `buttonEnabled`；`backupActionRunning` 由 `pages/Index.ets` 的 `homeBackupActionRunning` 驱动，配合 `homeBackupActionBusy` 互斥（对应上游 `backupActionMutex.tryLock()`）。构建 `BUILD SUCCESSFUL in 19 s 721 ms` |
| 21 | 备份/恢复成功后不刷新主页卡片 | `HomeViewModel.kt:257-259` 备份成功且非 Local 时 `refreshLatestBackup()`；`:311` 恢复成功 `ShowMessage(restore_success)` | 已补齐（2026-11-23）：`pages/Index.ets` 新增 `refreshLatestBackup(context)` / `loadLatestBackup(context, token)`，`restoreHomeDashboardSettings` 末尾调它（原 `loadHomeWebDavBackupState` 已删）；`runHomeBackup(destination)` 在目的地非 `local` 时（即含 WebDAV 的上传）完成后调 `refreshLatestBackup`，对齐上游「成功且非 Local 才刷新」；`runHomeRestore` 走完恢复同样刷新。构建 `BUILD SUCCESSFUL in 19 s 721 ms` |
| 22 | 主页备份入口固定走 WebDAV，无三选一 | `HomeContract.kt:111-115` 三目的地 + `HomeViewModel.kt:215-235` 目录选择/权限申请 | 已补齐（2026-11-23）：`pages/HomePage.ets` 新增 `backupSheet` / `restoreOptionSheetContent()` / `backupOptionSheetContent()` / `BackupOptionCard`，复用既有 `bindSheet`（条件扩成 `showHomeOptions \|\| showGoalDialog \|\| backupSheet.length > 0`）出上游 `BackupOptionSheet`（本地 / 网络 / 本地与网络三卡）与 `RestoreOptionSheet`（本地 / 网络两卡）；`pages/Index.ets` 新增 `openHomeBackupOptions` / `openHomeRestoreOptions` / `closeHomeBackupSheet` / `runHomeBackup(destination: 'local' \| 'webdav' \| 'both')` / `runHomeRestore(destination: 'local' \| 'webdav')`，按目的地分派到 `createLocalBackup` / `backupToWebDav` / `createLocalBackupBoth` 与 `selectLocalBackup` / `requestHomeRestore`。构建 `BUILD SUCCESSFUL in 19 s 721 ms` |
| 23 | 主页恢复无确认对话框（走的是页面跳转） | `HomeContract.kt:101` `ConfirmRestore(backupName)` + `HomeViewModel.kt:198-213` 无备份时按 `isLoadError` 给两种文案 | 已补齐（2026-11-23）：`pages/Index.ets` 删掉 `confirmWebDavRestoreFromHome`（原来确认后先跳备份设置页再恢复），新增 `requestHomeRestore(context)` —— 无备份时按 `homeBackupLoadError` 给「无法获取备份信息」/「暂无 WebDAV 备份」两种文案（对齐上游 `HomeViewModel.kt:198-213`），有备份则弹 `showAlertDialog` 标题「恢复确认」正文「恢复 WebDAV 备份 X？当前数据可能被覆盖。」（对齐上游 `HomeScreen.kt:1346-1358` 的 `restore_confirmation` + `home_webdav_restore_confirmation`），确认后 `performHomeRestore` 原地恢复，不再跳页。构建 `BUILD SUCCESSFUL in 19 s 721 ms` |
| 24 | 本地无 `LocalConfig.password`（应用访问密码）这个概念 | `LocalConfig.kt:31` `var password: String?`；`OnboardingViewModel.kt:87` 写入；唯一消费方 `BackupAES.kt:9` | 已补齐（2026-11-23）：新建 `lib/LocalPasswordStore.ets`（preferences `legado_local_password`、键 `password` 与上游 `LocalPreferencesKeys.PASSWORD` 同名，`load`/`save`/`clear`）；写入点三处 —— 引导页第 2 页本地密码输入即时落盘、`data/PrivateAccessRepository.ets` 的 `setPassword` 末尾同步写、备份/恢复时读取；消费点 `data/BackupRepository.ets` 的 servers.json 与 config.xml `web_dav_password` 加解密。明文存储是按「跨端互通」定的：上游 `LocalConfig.password` 也是明文，只存校验值会让备份恒用空密码 |
| 25 | 本地 config.xml 恢复缺 `normalizeConfigMap` 的四条归一化 | `RestoreConfigNormalizer.kt:12-58`：①`webDavPassword` AES 解密失败且本地已有密码则丢弃、②`Double→Float`、③`bookInfoBackgroundBlur` 迁移到 `bookInfoNetworkCoverBackground` + `bookInfoDefaultCoverBackground`、④旧键 `showBrightnessView`/`brightnessVwPos` → `readBrightnessMode`/`readBrightnessControlPosition` | 已补齐（2026-11-23）：`data/BackupRepository.ets` 的 `filterAndroidConfigXml` 重写（把 `showBrightnessView`/`brightnessVwPos` 收进 excludedKeys），新增 `normalizeAndroidConfigXml` 对齐上游三条 —— 旧亮度键迁移（Boolean → `'1'/'0'`，新键已存在则跳过）、`bookInfoBackgroundBlur` → 两个新键、`web_dav_password` 解密失败且本地已有密码则丢弃（新增 `removeXmlPreference`）；`Double→Float` 无对应（上游是 JSON 解析产物，本地 config.xml 里都是字符串）。两方法都改 `async` 并带 `context`，调用点 `restore()` 与 `copyPreservedEntries` 都改 `await`。构建 `BUILD SUCCESSFUL in 22 s 778 ms` |
| 26 | 本地无「清理无用背景图 / 清理缓存」的启动动作 | `App.kt:232-236` `Backup.clearCache()` + `ReadStyleGateway.clearUnusedBackgrounds()` + `ThemeConfigStore.clearBg()` | 已补齐（2026-11-23）：`pages/Index.ets` 新增 `cleanupStartupArtifacts(context)` / `purgeUnreferencedFiles(directory, keep)` / `removePathQuietly(path)`，挂在 `restoreStartupState` 末尾（`checkNewWebDavBackup`、`alignAllBookProgress` 之后，必须等引用集合已恢复）；清两类 —— ① `filesDir/theme-backgrounds` 与 `filesDir/reader-background` 里不在引用集合中的文件（对齐 `ReadStyleRepository.kt:88-104` 与 `ThemeConfigStore.kt:176-193` 的「遍历目录删掉不等于当前值」），② `cacheDir` 下 `legado-android-backup-`/`legado-android-restore-`/`legado-webdav-restore-`/`legado-progress-pull-`/`legado-progress-align-` 五类临时目录与压缩包（对齐 `Backup.kt:402-405 clearCache()`）；同时把 `allBackgroundImagePaths()` 从四项补到八项，加入四个主题容器背景图（`themeLargeContainerBackgroundLight/Dark`、`themeItemBackgroundLight/Dark`），否则它们会被当成无用文件删掉。上游 `readConfig`/`readConfig.zip` 缓存清理在本地无对应文件（本地阅读配置走 preferences）。构建 `BUILD SUCCESSFUL in 19 s 113 ms` |
| 27 | 本地无 `writeListToJson` 之外的空值守卫差异（已核） | `Backup.kt:358-375` | **已核一致**：`data/BackupRepository.ets` 逐类都有 `if (length > 0)` 才落盘（`buildBackupArchive` 里每一类列表写出前都判长度，注释直接引 `Backup.kt:359`）⇒ 与上游 `writeListToJson` 的 `if (list.isNotEmpty())` 一致，无需改动 |
| 28 | 旧格式导入只覆盖书架，不覆盖旧书源与旧替换规则 | `ImportOldData.kt:28` `importUri`、`:100` `importOldBookshelf`、`:106` `importOldSource`、`:112` `importOldReplaceRule`、`:121` `fromOldBooks`、`:162` `fromOldBookSources`、`:173` `fromOldBookSource`、`:249` `toNewRule`、`:303/317` `toNewUrls`/`toNewUrl`、`:364` `uaToHeader` | 已补齐（2026-11-23）：新建 `data/OldDataImporter.ets`（约 480 行）—— `toNewRule`/`toNewUrls`/`toNewUrl`/`uaToHeader` 逐条照 `ImportOldData.kt:249-368`，`parseOldSources` 走 `fromOldSource`（缺 `bookSourceUrl` 抛错整份失败，对齐上游）、`parseOldReplaceRules` 走 `fromOldReplaceRule`；`pages/Index.ets` 的 `importOldBookShelf()` 整段重写成上游 `importUri` 的三分支（`myBookShelf.json` / `myBookSource.json` / `myBookReplaceRule.json`），新增 `directoryOf`/`copyUriTo`/`copyPathTo`/`importOldDataFiles`/`describeOldDataOutcome`。构建 `BUILD SUCCESSFUL in 18 s 961 ms` |
| 29 | 恢复 `bookSource.json` 失败时不回退到旧格式导入 | `Restore.kt:176-189`：insert 失败后 `File(path,"bookSource.json").exists()` → `ImportOldData.importOldSource(json)` | 已补齐（2026-11-23）：`data/BackupRepository.ets` 的 `bookSource.json` 恢复分支改为「新格式解析出 0 条且原文非空」时回退 `OldDataImporter.parseOldSources(text)`，命中则用旧格式结果，计数取两侧 `skipped` 之和；注释引 `Restore.kt:176-189`。构建 `BUILD SUCCESSFUL in 15 s 506 ms` |
| 30 | readRecord 恢复后不认领「作者为空」的历史记录 | `Restore.kt:295` `reconcileReadRecordAliases()` + `:490-511`（取 `bookAuthor.isBlank()` 的记录，按 `bookDao.findByName` 找唯一作者后 `mergeIndependentReadRecordsInto`） | 已补齐（2026-11-23）：`data/ReadRecordRepository.ets` 新增 `static async reconcileAliases(context, books)` —— 过滤 `bookAuthor` 为空的记录，按书名收非空作者集合，**只有唯一作者才认领**（多作者不猜），命中后把会话整体改判到（书名，唯一作者）再走 `mergeReadRecords` 重算派生表；`data/BackupRepository.ets` 的 `restore()` 在 `restoreFromBackup` 之后调它，注释引 `Restore.kt:295` 与 `:490-511`。构建 `BUILD SUCCESSFUL in 22 s 233 ms` |
| 31 | 直链上传功能本体缺失 | `help/DirectLinkUpload.kt`（116 行）`object`：`:23 ruleFileName`、`:26 upLoad(...)`、`:81 getRule`、`:85 getConfig`、`:90 putConfig`、`:94 delConfig`、`:98 getSummary` | 已补齐（2026-11-23）：新建 `lib/DirectLinkUpload.ets`（约 330 行）—— `DirectLinkRule{uploadUrl, downloadUrlRule, summary, compress}`、`DEFAULT_DIRECT_LINK_RULES` 三条默认规则、`DirectLinkUploadStore`（preferences `legado_direct_link_upload`，`loadRule`/`saveRule`/`deleteRule`/`parse`）、`DirectLinkUpload.upload`（`parseRequest` 拆地址与选项、`multipart/form-data` 时用 `rcp.MultipartForm` + `FormFieldFileValue` 替换 `fileRequest` 占位、`compress` 时压 zip、响应体交 `AnalyzeRule` 求 `downloadUrlRule`）；`pages/OtherSettingsPage.ets` 直链面板接线（导入默认/复制/粘贴/保存/测试），原 6 处 `onUnavailableAction` 占位已替换。构建 `BUILD SUCCESSFUL` |
| 32 | WebDAV 错误响应体不解析 `s:exception` / `s:message` | `lib/webdav/WebDav.kt:484-505` `checkResult`：非 2xx 时解析 `s:exception` 与 `s:message` 拼进异常；`:489-493` 若响应头存在但不支持 BasicAuth 则记 `AppLog.put("服务器不支持BasicAuth认证")` | 已补齐（2026-11-23）：`lib/WebDav.ets` 的 `checkResult` 重写 —— 401 先 `logBasicAuthSupport` 记一条（读 `www-authenticate` 响应头），再取响应体交 `WebDav.parseDavError(body)`（先 `s:message` 再 `s:exception`，`ObjectNotFound` 归一成「远端路径不存在」），取到就把服务端原文拼进异常文案，取不到才回落原固定文案。SDK 依据：`rcp.Response.body?: ArrayBuffer`（`@hms.collaboration.rcp.d.ts:3095`）、`ResponseHeaders['www-authenticate']`（`:792`）。构建 `BUILD SUCCESSFUL` |
| 33 | 自动备份只有「切到后台」一个触发点，缺另外三个 | `Backup.autoBack` 四个调用点：`MainActivity.kt:1214`（`onDestroy`）、`ReadBookController.kt:1855`（`onPause` 里 `if (!BuildConfig.DEBUG) Backup.autoBack(activity)`）、`ReadBookController.kt:2579`（`is ReadBookEffect.BackupNow -> Backup.autoBack(activity)`）、`data/repository/manga/MangaReaderDataRepository.kt:213`（`if (inBookshelf && !BuildConfig.DEBUG)`）。`BackupNow` 由 `ReadBookViewModel.kt:1707-1717 startBackupJob()` 发出（`delay(5 * 60 * 1000)` 后 `uploadBookProgress(book)` + `_effects.tryEmit(ReadBookEffect.BackupNow)`），`startBackupJob()` 五个调用点 `ReadBookController.kt:1135`/`:2334`/`:2877`/`:2963`/`:2983` | 已补齐（2026-11-24）：① 应用退出 —— `entryability/EntryAbility.ets` 新增 `onDestroy()`，`emit('pauseReadSession')` + `emit('autoBackup')`，注释引 `MainActivity.kt:1208-1215`；② 阅读满 5 分钟定时 —— `pages/Index.ets` 新增 `READER_BACKUP_INTERVAL_MS = 5 * 60 * 1000`、`readerBackupTimerId`、`scheduleReaderBackup` / `clearReaderBackupTimer` / `runReaderBackupTick`，在 `startReaderSession` 末尾与 `pulseReaderSession` 里调度、`stopReaderSession` 与 `aboutToDisappear` 清理，对齐上游 `startBackupJob` 的 `delay(5 * 60 * 1000)`；③ 阅读页暂停 —— `stopReaderSession` 里调 `pushBookProgress` 后接 `autoBackupIfDue()`。漫画那条在本地无对应物（本地无漫画阅读器） |
| 34 | 阅读进度只上传、不与远端比对，也不回写 `syncTime` | `model/ReadBook.kt:817-835 uploadProgress(toast, successAction)` 上传成功后 `onProgressUploaded`（`:837-847`：`appDb.bookDao.upSyncTime(bookUrl, syncTime)` + 内存 `syncTime = maxOf(...)`）；`:838-877 syncProgress(newProgressAction, uploadSuccessAction, syncSuccessAction)` 先 `AppWebDav.getBookProgress(book)`，远端空或本地更新才上传、远端更新走 `newProgressAction`、相等走 `syncSuccessAction`。调用：`ReadBookViewModel.kt:1676-1685`（离开阅读页按 `syncBookProgressPlus` 二选一）、`:1695-1700`（网络恢复且 `syncBookProgressPlus` 时 `syncProgress(newProgressAction = { sureNewProgress(progress) })`）、`ReadBookLoadDelegate.kt:203-209`（开书后按 `syncBookProgressPlus` 二选一）、`ReadBookController.kt:653`（`ReaderTapAction.SYNC_PROGRESS`） | 已补齐（2026-11-24）：① `data/BookRepository.ets` 新增 `static async updateBookSyncTime(context, bookUrl, syncTime)`（窄 UPDATE `books.syncTime`，对应上游 `upSyncTime`）；② `pages/Index.ets` 的 `pushBookProgress(book, context, forceUpload = false)` 按 `syncBookProgressPlus` 二分 —— 开关关闭直接上传；打开则先 `downloadBookProgress` 比对，远端更靠前返回 remote 由调用方提示，本地更靠前才上传并 `markProgressUploaded`（内部调 `updateBookSyncTime`）；③ 新增 `markProgressUploaded` / `promptNewerRemoteProgress` / `applyRemoteProgress`；④ 网络恢复时机 —— `lib/NetworkProbe.ets` 新增 `isAvailable` / `onAvailable` / `setAvailable`（只在无→有通知一次），`aboutToAppear` 注册 `syncProgressOnNetworkAvailable`（内部先判 `syncBookProgressPlus` 与「当前确实在读一本书」，对齐上游 `ReadBookViewModel.kt:1695-1700`）；⑤ 离开阅读页按 `syncBookProgressPlus` 二选一在 `stopReaderSession` 里实现，远端更新时弹确认（对应 `sureNewProgress`）。`ReaderTapAction.SYNC_PROGRESS` 那个手动入口本地无对应菜单项，属阅读器交互层，不在本缺口范围 |
| 35 | 恢复 `httpTTS.json` 时不重建源自带目录（`speakersJson` / `emotionsJson`），音色表只按 `httpTtsVoices.json` 快照覆盖 | `Restore.kt:237-241` + `:565-589 restoreHttpTtsCatalogs`（`require(drafts.size == sources.size)`、`voicesFile` 存在则 `getOrThrow`、`restore(sources.zip(drafts), voices)`）；`HttpTtsRepository.kt:53-61` `importWithCatalogs` + `:79-94 restore`；`SyncHttpTtsCatalogUseCase.kt:35-60`（`draft.speakers.isEmpty()` 直接返回）；`SyncReadAloudVoicesUseCase.kt:31-110`（`metadataChanged` / `revision` 三分支 / 保留 `excluded` / 回收段 delete 或置 `available=false`）；`SpeechIdentity.kt:8-9` `voiceId = "voice:" + sha256(engineType\0engineId\0speakerId) 前 32 位` | 已补齐（2026-11-23）：① `data/HttpTtsImporter.ets` 新增 `speakersJson`/`emotionsJson` 字段解析与 `parseCatalogs(text)`（对齐 `HttpTtsCatalogParser.parseList`：平铺项在前、`items` 分组展开在后、`toneID`/`emotionTag` 去重、缺 `speakerName` 或 `toneID` 的项丢弃）；② 新建 `data/HttpTtsCatalogSync.ets` —— `voiceIdOf(engineType, engineId, speakerId)` 用 `cryptoFramework` 算 SHA-256 取前 32 位拼 `voice:` 前缀，`syncCatalog`/`clear`/`sync` 逐条对齐两份 usecase（含「`draft.speakers` 为空则什么都不做」的守卫，避免旧备份把已有目录整批删掉），`sameVoice` 逐 14 字段比较等价 Kotlin data class `!=`；③ `data/ReadAloudVoiceRepository.ets` 新增 `insertVoice`/`deleteVoice`/`deleteHttpVoicesSql`/`deleteOrphanedHttp`，并把 `columns`/`insertSql`/`selectHttpAll`/`readRows`/`readSourceIds` 改为公开（目录恢复要在同一事务里先读后写）；④ `data/HttpTtsRepository.ets` 新增 `restoreWithCatalogs(context, entries, voices)`（同一事务：逐条写源 + `syncCatalog` → voices 非空时按 `restoredIds` 先删后插 → 清孤儿），`replaceAll` 的 17 个绑定值抽成 `sourceArgs` 共用；⑤ `data/BackupRepository.ets` 的 `httpTTS.json` 分支改走该入口 —— 目录条数与源条数不一致直接抛错（对齐上游 `require`）、`httpTtsVoices.json` 结构坏时中止整份恢复（对齐上游 `getOrThrow`，不再静默跳过），新增/覆盖计数按恢复前的 id 集合判定。构建 `BUILD SUCCESSFUL in 21 s 494 ms` |
| 36 | 恢复阅读记录时未把 `deviceId`、书名、作者归一到本地分区 | `Restore.kt:426-478`（`restoreReadRecord` / `restoreReadRecordDetail` / `restoreReadRecordSession` 逐条 `copy(deviceId = LOCAL_READ_RECORD_DEVICE_ID, bookName = ReadRecordIdentity.bookName(...), bookAuthor = ReadRecordIdentity.author(...))`）；`data/entities/readRecord/ReadRecordIdentity.kt` 的 `normalize(value) = value.replace(Regex("[\\p{Z}\\s]+"), " ").trim()`；`:89 LOCAL_READ_RECORD_DEVICE_ID = ""` | 已补齐（2026-11-24）：`data/ReadRecordRepository.ets` 新增 `canonicalSummaries`(`:783`)/`canonicalDetails`(`:797`)/`canonicalSessions`(`:815`)，`restoreFromBackup` 开头把三份输入过一遍（`deviceId` 强制 `localRecordDeviceId = ''`、`bookName`/`bookAuthor` 过 `normalizeIdentity`），三处写入循环改遍历 canonical 版本。对齐上游 `Restore.kt:426-478` 的逐条 `copy(deviceId = LOCAL_READ_RECORD_DEVICE_ID, ...)` 与 `ReadRecordIdentity.normalize` |
| 37 | 恢复后缺 `reconcileRestoredReadRecordTotals`（按会话取大值重算汇总与明细） | `Restore.kt:295-298` 在 `reconcileReadRecordAliases()` 之后调用；`data/repository/ReadRecordRepository.kt:961-987` 事务内逐 record / detail 取 `maxOf(已有值, 会话重算值)` 并 `minPositive(firstReadTime, …)` | 已补齐（2026-11-24）：`data/ReadRecordRepository.ets` 的派生层合并从「覆盖」改 `mergeSummaryMax`(`:1307`)/`mergeDetailMax` 取大值（`:1274` 调用点，注释说明「旧版备份只有汇总没有会话时，覆盖会让时长缩水」），新增 `static async reconcileRestoredReadRecordTotals(context)`(`:1343`) —— 按会话重算汇总与每日明细（`Math.max(record.readTime, sessionTime)`、`splitByDate` 累加当日、`isStartDate` 才累加 `chapterIndex`、`boundsOnDate` 收敛 first/last）；`data/BackupRepository.ets:2155` 在 `reconcileAliases` 之后 `await ReadRecordRepository.reconcileRestoredReadRecordTotals(context)`，注释引 `Restore.kt:295-298` |
| 38 | 备份一开始就写 `lastBackup`（在建包与落盘之前） | `Backup.kt:146-149` `LocalConfig.lastBackup = System.currentTimeMillis()` + `FileUtils.delete(backupPath)`，位于 `writeListToJson` 之前 | 已补齐（2026-11-24）：`pages/Index.ets` 的 `runLocalBackup`(`:7191`) / `runAutoBackupIfDue`(`:7326`) / `runBackupToWebDav`(`:7907`) 三个入口各在建包与落盘之前 `await this.markBackupDone(context);`，对齐上游「一进 `backup()` 就写 `lastBackup`」。`runAutoBackupIfDue` 的 24 小时窗口判断在 `:7319`（写 `markBackupDone` 之前），本次写入不会影响同一轮判断；写入后两处成功分支仍各调一次 `markBackupDone`（`:7349` 上传成功 / `:7367` 写本地成功）刷新为实际完成时间。构建 `BUILD SUCCESSFUL in 28 s 283 ms` |
| 39 | 备份路径 `backupPath` 的次要消费方：崩溃日志与关于页日志导出 | `CrashHandler.kt:175-195` 崩溃时把日志写到 `backupPath/crash/crash-<time>-<ts>.log`；`ui/about/AboutViewModel.kt:130-210` 的 `clearCrashLogs`/`loadCrashLogFiles`/`saveLog`/`createHeapDump` 都读写 `backupPath/crash/` 与把日志、堆转储存进备份目录 | 已补齐（2026-11-24）：① 设置项 —— `data/OtherSettingsRepository.ets` 加 `recordHeapDump`（接口字段 + 默认 false + key 常量 + cached + publish + get + load + save 七处），`pages/OtherSettingsPage.ets` 的「记录堆转储」开关改真落盘（新增 `confirmRecordHeapDump`，四处 `otherSettings` 字面量补字段）；② 落盘层 —— 新建 `data/CrashLogRepository.ets`（`saveCrashInfo`/`saveCrashInfoSync`/`listCrashLogs`/`readCrashLog`/`clearCrashLogs`/`exportLogs`/`createHeapDump`/`createHeapDumpSync`/`copyHeapDumpToBackup`/`backupFolderSync`）：崩溃日志写 `backupPath/crash/crash-<yyyy-MM-dd-HH-mm-ss>-<ts>.log` 与 `cacheDir/crash/`（删 7 天前），列表两目录合并后按名字倒序去重，导出把 `logs`+`crash`+`logcat.txt` 打成 `logs.zip` 拷进备份目录，堆转储用 `hidebug.dumpJsHeapData` 产出 `.heapsnapshot` 再拷进 `heapDump/`；③ 捕获层 —— 新建 `lib/CrashHandler.ets`（`install`/`uninstall`/`handle`/`saveCrashInfo`/`dumpHeapSafely`/`isOutOfMemory`/`exitProcess`），用 `errorManager.on('globalErrorOccurred')` 替代上游 `Thread.setDefaultUncaughtExceptionHandler`，回调内全同步（`saveCrashInfoSync` → OOM 且开关打开则 `createHeapDumpSync` → `process.ProcessManager.exit(10)`），`entryability/EntryAbility.ets` 的 `onCreate` 里 `CrashHandler.install(this.context)`；④ 关于页 —— `pages/ProfileSubPages.ets` 的 `AboutAppPage` 三行接线（`showCrashLogsPanel`/`readCrashLogFile`/`clearCrashLogs`/`saveLog`/`createHeapDump`）+ `CrashLogSheet` 面板（空态「没有崩溃日志」、列表逐条可点、第二档显示正文与「返回」、头部「清空」）。**平台差异**：SDK 无 `hprof` 导出，堆转储产物是 `.heapsnapshot`；无 `System.gc()`，抓快照前那一步在本地无对应动作；`logcat -d` 用 `AppLog.getAll()` 替代（本地无应用内 logcat 通道）。构建 `BUILD SUCCESSFUL in 23 s 729 ms` |
| 40 | 备份设置的旧偏好键兼容读取（`compatDs` 系列） | `data/repository/FeatureSettingsRepositories.kt:256-268 toBackupSettings()` 逐项 `compatDsString`/`compatDsBoolean` 带默认值（`webDavDir ?: "legado"`、`syncBookProgress ?: true`、`backupSyncMode ?: "both"` 等）；`:270-282 toPrefMap()` 11 键写出 | **已核实一致（次要，2026-11-24 次要第 1 轮）**：本地 `lib/WebDavConfig.ets` 的 `WebDavConfigStore.load` 逐键读 preferences 并对 11 字段用同默认值（`:32-44 defaultWebDavSettings`、`:58 cloneWebDavSettings`），`syncBookProgress ?: true` / `backupSyncMode ?: 'both'` / `webDavDir ?: 'legado'` 与上游 `compatDs` 默认值一致；写出侧 `save` 写全 11 键。上游 `compatDs` 是 DataStore 旧键兼容层，本地无 DataStore 迁移史，无需对应物 |

---

## 四、已核实一致

| 项 | 上游 | 本地 |
| --- | --- | --- |
| 备份文件清单 30 项 | `Backup.kt:67-99` | `data/BackupRepository.ets:618-624` 逐项相同 |
| AES 参数 | `BackupAES.kt` `AES` + md5 hex 前 16 位 | `data/BackupCrypto.ets:34-35` 一致（空密码 key = `d41d8cd98f00b204`） |
| servers.json 明文/密文双分支 | `Restore.kt:300-317` | `data/BackupRepository.ets:1612-1648` |
| config.xml 偏好键与过滤 | `Backup.kt:226-300` | `data/BackupRepository.ets:2101` `toAndroidReadConfig` + `:3126` 起过滤 |
| readConfig 字段映射 | `Restore.kt:346-376` + `ReadBookConfig` | `data/BackupRepository.ets:2308` `restoreReaderSettings` |
| themeConfig 恢复 + `upConfig` | `Restore.kt:326-335` | `data/BackupRepository.ets:1864-1876` |
| coverRule 恢复 | `Restore.kt:336-345` | `data/BackupRepository.ets:1897-1910` |
| 空列表不落盘 | `Backup.kt:358-375` | `data/BackupRepository.ets:809` 注释引 `Backup.kt:359`，`:814/831/839/847/855/868/884/1001-1037/1311` 逐类 `if (length > 0)` ⇒ 一致 |
| 备份设置默认值 11 字段 | `BackupSettings.kt` | `lib/WebDavConfig.ets:1-60` 逐字段一致（本地多 `lastBackupTime`） |

---

## 五、盘查进度

- [x] `help/storage/Backup.kt` 全文
- [x] `help/storage/Restore.kt` 全文
- [x] `help/AppWebDav.kt` 全文
- [x] `help/storage/BackupConfig.kt` 全文
- [x] `help/storage/BackupAES.kt`、`BackupRestoreLock.kt`
- [x] `lib/webdav/WebDav.kt` 方法面
- [x] `domain/` 三个 gateway + 两个 usecase + 三个 repository
- [x] `ui/main/MainActivity.kt` 备份相关段
- [x] `App.kt` 启动同步段
- [x] `help/WebDavManager.kt` 全文逐方法（结论：与 `AppWebDav` 并存的第二套实现，`grep WebDavManager` 只命中自身 `:71` 类声明 ⇒ 死代码）
- [x] `ui/config/backupConfig/BackupConfigScreen.kt` intent → 功能映射逐项（上游 47 处 `onIntent(...)` 派发点 `:85-521`，本地 `viewmodel/BackupConfigViewModel.ets` 的 `onIntent` 覆盖 47 个 case，逐项对应见 1.1 与 1.8 节的 intent 派发表）
- [x] `ui/main/HomeScreen.kt` 备份入口 UI（`WebDavBackupCard` `:1165-1272`、`HomeSheets` `:1361-1400`、`HomeDialogs` `:1303-1359`）
- [x] `ui/config/onboarding/OnboardingViewModel.kt` 引导恢复全流程
- [x] `service/ExportBookService.kt` 的 `exportWebDav` 三处调用（`:333`/`:488`/`:958`）
- [x] 本地 `pages/Index.ets` 备份相关全部方法逐条比对（方法面已枚举：`createLocalBackup:6516` / `markBackupDone:6609` / `cleanupOldBackups:6625` / `createLocalBackupBoth:6653` / `chooseBackupPath:6706` / `useDownloadDirAsBackupPath:6745` / `clearBackupPath:6766` / `checkNewWebDavBackup:6830` / `saveWebDavSettings:6895` / `saveWebDavAuth:6907` / `restoreNetwork:6917` / `testWebDav:6944` / `backupToWebDav:6962` / `restoreFromWebDav:6989` / `selectLocalBackup:7022` / `restoreWithSelection:7049` / `toggleBackupIgnore:7353` / `toggleRestoreIgnore:7358` / `saveBackupIgnoreLists:7370` / `loadHomeWebDavBackupState:2026` / `confirmWebDavRestoreFromHome:2058`；上游无对应物的本地专有方法：`createLocalBackupBoth`、`useDownloadDirAsBackupPath`、`clearBackupPath`、`selectLocalBackup`）
- [x] 本地 `lib/WebDavSync.ets` 与 `AppWebDav.kt` 逐方法比对（`test` 对应 `testWebDav` + 四目录 `makeAsDir`；`listBackups` 对应 `getBackupNames`；`uploadBackup` 对应 `backUpWebDav`；`latestBackup` 对应 `lastBackUp`；`downloadBackup` 对应 `restoreWebDav` 的下载段；`uploadBookProgress`/`downloadBookProgress` 对应 `uploadBookProgress`/`getBookProgress`；`hasBackup`/`exportFileToWebDav`/`exportBytesToWebDav`/`uploadBackgrounds`/`downloadAllBookProgress`/`uploadBytes`/`uploadUri` 为本轮补齐，逐条见第三节对应编号）
- [x] 本地 `pages/HomePage.ets` 备份卡片与上游 `WebDavBackupCard` 对比
- [x] 循环排查「主要」收敛（2026-11-24）：第 1 轮查出第 36/37/38 条（readRecord 身份归一 / reconcileRestoredReadRecordTotals / lastBackup 写入时机），第 2、3 轮无新增 ⇒ 停止主要排查
- [x] 循环排查「次要」收敛（2026-11-24）：第 1 轮查出第 39/40 条（关于页与崩溃日志复用 backupPath / 备份设置 compatDs 默认值），第 2、3 轮无新增（`ReadConfig.syncBookProgressPlus` 与 `ThemeConfig.autoCheckNewBackup` 是上游无人消费的死转发；`HighlightRuleAssetTransfer` 属阅读配置 zip 导入、`DatabaseMigrations` 属库升级、`CloudTtsCredentialCipher` 属云 TTS 凭据，均不在备份恢复链路）⇒ 停止次要排查，全盘完成
- [x] 第 33/34/36/37/38/39 条的实施（盘查阶段结束后的统一实施；各自构建通过，最后一次 `BUILD SUCCESSFUL in 23 s 729 ms`，逐条落点见第三节编号）
