# 下载与缓存页 · 界面与功能完整实现任务书

> 目标页：上游 `DownloadCacheConfigScreen.kt`（275 行）+ `DownloadCacheConfigViewModel.kt`（111 行）+ `DownloadCacheConfigContract.kt`（35 行）。
> 本地对应页：`entry/src/main/ets/pages/AppDownloadCacheSettingsPage.ets`（187 行）。
> 本任务书分三个阶段。**阶段 A 只出对照表，写完停下等确认。用户确认之前，一行代码都不许改。**

## 一、这份任务书是什么

它要求你把这个设置页做到「界面与上游一致、功能真的生效」。不是补一句注释，也不是加一个开关就算完成。

三件事在本任务书范围之外，做了要回退：

1. **不改上游仓库**。`legado-with-MD3/` 只读，一个字节都不写。你要改的是 `legado-with-md3-harmonyos/`。
2. **不改七表状态列**。`docs/parity/*.md` 的状态列由另一套流程管，本任务书不碰。表里描述过时的地方，你在对照表里写清「文档写 X，实测 Y」，但不许顺手改状态列。
3. **不把「本地没有」写成「平台做不到」**。只有能指到 SDK 声明文件具体行号缺了什么，才允许写「平台无此能力」。指不出来就写「本地未实现」——这两句话的分量完全不同。

交付只有两件：

- 阶段 A：一份对照表（路径见 3.2），写完停下。
- 阶段 B / C：代码改动 + 验收记录（贴命令与输出）。

## 二、起点

### 2.1 两仓基线

开工第一步，自己跑一遍并记下行号，**不要抄本文的数字**：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git rev-parse --short HEAD && git status --short
cd /n/HarmonyProjects/legado-with-MD3 && git rev-parse --short HEAD && git status --short
```

本地仓有多个会话在同时改。开工前必须记录 `git status --short` 的完整输出，收工时逐行对比：**你只许增加自己那几行，其他行一个字都不许变**。出现了别人的改动，说明你碰到了不该碰的文件。

### 2.2 上游体量（实测）

| 文件 | 行数 | 作用 |
|---|---|---|
| `legado-with-MD3/app/src/main/java/io/legado/app/ui/config/downloadCacheConfig/DownloadCacheConfigScreen.kt` | 275 | 界面本体 |
| `.../downloadCacheConfig/DownloadCacheConfigViewModel.kt` | 111 | 状态与四个清理动作 |
| `.../downloadCacheConfig/DownloadCacheConfigContract.kt` | 35 | UiState 4 字段 / Dialog 枚举 4 项 / Intent 11 项 / Effect 空接口 |
| `.../downloadCacheConfig/DownloadCacheConfig.kt` | 17 | 已废弃的转发类，别照它写 |

上游 UiState 只有 4 个字段：`settings`、`coverCacheSizeMb`、`mangaCacheSizeMb`、`dialog`。设置值本身在 `DownloadCacheSettings`（8 字段）里，不在 UiState 里摊平。

**注意**：`DownloadCacheConfigEffect` 是空接口，一个成员都没有。上游这页没有任何一次性事件。所以本页不存在「本地缺 Effect 通道」这个问题，对照表里不许把空接口写成缺口。

### 2.3 本地体量（实测）

| 文件 | 行数 | 作用 |
|---|---|---|
| `entry/src/main/ets/pages/AppDownloadCacheSettingsPage.ets` | 187 | 页面本体 |
| `entry/src/main/ets/data/CacheSettingsRepository.ets` | 146 | 偏好仓储，15 字段 |
| `entry/src/main/ets/data/CoverCacheService.ets` | 约 300 | 在线封面落盘缓存（`filesDir/cover_cache`） |
| `entry/src/main/ets/bookSource/OnlineBookService.ets` | 约 400 | 在线书章节缓存（`filesDir/book_cache/<folder>`） |
| `entry/src/main/ets/bookSource/BookImageService.ets` | 约 300 | 在线书正文图片缓存（`images` 子目录） |

本地这页现在长这样（行号是本文写作时的，你要重取）：

- `:16` `@Component export struct AppDownloadCacheSettingsPage`
- `:24` `@Prop books: Book[]`（清理缓存逐本用）
- `:26` `@State cacheSettings: CacheSettings = CacheSettingsRepository.get()`
- `:29` `@State coverCacheSize: string = '0.0 MB'`
- `:32` `aboutToAppear()` 重取设置 + 算封面缓存
- `:38` `saveSettings()`
- `:48` `computeCoverCacheSizeMb()` 遍历 `${context.filesDir}/covers`
- `:66` `confirmClearCoverCache()`、`:76` `doClearCoverCache()`
- `:95` `confirmClearBookCache()`、`:117` `clearBookCache()`
- `:106` `confirmVacuumDatabase()`、`:127` `vacuumDatabase()`
- `:139` `updateHeader()`
- `:152` `CollapsingSettingsHeader`
- `:156` 一、HTTP缓存 → 只有「封面缓存」一行
- `:159` 二、下载 → 更新和搜索线程 / 书籍缓存下载线程 / 向后预下载 / 向前预下载 / 整本正文内存缓存上限
- `:167` 三、图片缓存 → 图片绘制缓存 / 漫画保留数量
- `:171` 四、网络 → 用户代理
- `:178` 五、高级 → 清理缓存 / 压缩数据库
- 挂载点：`entry/src/main/ets/pages/Index.ets:15664`（`ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS` 分支，传 `books` / `onBack` / `onUnavailableAction`）

### 2.4 可用的设置行组件

`entry/src/main/ets/components/settings/` 下 13 个文件，本页可能用到的：

| 组件 | 定义 | 语义 |
|---|---|---|
| `UiSection` | `components/settings/UiSection.ets:12` | 区块容器，读 `themeGroupRadius`（不是 `themeCardRadius`） |
| `UiAction` | `components/settings/UiAction.ets:17` | 可点行，带 `detail` / `option` / `swatchColor` / 右箭头 |
| `UiSlider` | `components/settings/UiSlider.ets:8` | 标题 + 常驻 Slider，`minValue` / `maxValue` / `stepValue`，**无 defaultValue、无展开态** |
| `UiInput` | `components/settings/UiInput.ets:17` | 点一下行内展开输入框 + 「默认 / 确定」，**有 defaultValue** |
| `UiSwitch` | `components/settings/UiSwitch.ets` | 开关行 |
| `UiChoice` | `components/settings/UiChoice.ets` | 选择行 |
| `UiDropdown` | `components/settings/UiDropdown.ets` | 下拉行 |
| `ThemeGroupColumn` | `components/settings/ThemeGroupColumn.ets` | 分组容器（外观页在用，本页未用） |

`UiSlider` 与上游 `SliderSettingItem` 的差别是结构级的，不是参数级的：上游那一行是**折叠态只显示标题与当前值，点开才出现滑块**，展开后下面还有「编辑 / 滑块」切换与「默认」按钮；`UiSlider` 是滑块一直摊在行里。这一点阶段 A 必须单独列一行结论，阶段 B 必须处理。

### 2.5 构建与上机纪律

- 构建必须 `danger-full-access`，否则 hvigor 报 `spawn EPERM`：export `JAVA_HOME=D:/Program Files/Huawei/DevEco Studio/jbr`、`DEVECO_SDK_HOME=D:/Program Files/Huawei/DevEco Studio/sdk`，再跑 `node C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js --no-daemon --mode module -p product=default -p module=entry@default assembleHap`。
- 强制重编：先删 `entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache` 三个目录。只删 `default@CompileArkTS` 或加 `--rebuild` 都会报 UP-TO-DATE。
- 模拟器：`bash scripts/emu.sh`，工作目录必须是 `/n/HarmonyProjects/legado-with-md3-harmonyos/`。**用之前先确认没有别的会话占着**（`bash scripts/emu.sh who`）；锁记录的会话名是所有者名，`start --session <所有者>`。用完 `release`。用户明确禁止上机时，阶段 B/C 的验收就只交静态证据，并在交付里写明「没上机，原因是……」。
- `hdc` 的全部命令在 workspace-write 沙箱下可以直接跑（`hdc install -r` / `hdc shell uitest dumpLayout` / `snapshot_display` 都不需要提权），只有 hvigor 构建需要 `danger-full-access`。

## 三、阶段 A：出对照表，然后停下

### 3.1 为什么要先出表

这页的问题不是「少几个控件」，而是**一堆控件在那儿、拨了没用**。只看界面会得出「都接好了」的结论。所以先用逐属性对照表把「界面上有什么」和「值到底被谁用」分开核，再决定改什么。

阶段 A 的唯一产出是一份 Markdown 对照表。**写完就停。** 用户确认之后才开始改代码——这不是建议，是本任务书最重要的门禁。阶段 A 结束时 `git status --short -- entry/` 必须与开工时一字不差（只能有别人的改动，不能有你的）。

### 3.2 产出路径与写法

- 目录：`N:/HarmonyProjects/tmp/downloadcache-uicheck/`
- 主文件：`N:/HarmonyProjects/tmp/downloadcache-uicheck/property-diff-downloadcache.md`
- 增量追加：写一个 `append.py`，每次把一小节源文件（`_s1.md`、`_s2.md` …）追加进主文件，`PYTHONIOENCODING=utf-8 python append.py _sN.md`。**不要一次性写整份大文件**——写到一半上下文断了，重来的成本比增量高得多。
- 追加时 `s.rstrip() + chr(10) + chr(10) + 新内容`；表格单元格里出现 `|` 必须写成 `\|`。
- 每追加完一节，立刻跑一次体检：`python scripts/md-check.py tmp/downloadcache-uicheck/property-diff-downloadcache.md`（在 `legado-with-md3-harmonyos/` 里跑）。

### 3.3 表格式

每节一张表，表头固定四列：

```
| 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 结论 |
|---|---|---|---|
```

结论列只许用这五个符号，不许自创：

- `✓` 一致：行为、文案、数值、范围、触发条件都对得上。
- `⚠` 真差距：用户能感知到不同（少一行、拨了没用、清的东西不一样、文案不同、顺序不同）。
- `⚠*` 轻微：数值或实现不同，可感知度低（例如多 1vp 内边距、动画曲线不同但落点相同）。
- `❓` 待确认：需要上机才能定，或需要用户拍板。**用了必须写清「要验什么、怎么验」。**
- `🚫` 平台无此 API：**只有能给出 SDK 声明文件的具体路径与行号时才允许用**。给不出行号，一律退回 `⚠`。

「代码原文」不是转述。上游写 `defaultValue = 8f` 就写 `defaultValue = 8f`，不许写成「默认值 8」。本地写 `minValue: 1, maxValue: 8` 就照抄。

每节表后面跟一段「结论汇总」：`✓ n / ⚠ n / ⚠* n / ❓ n / 🚫 n`，以及本节最要紧的三条。

### 3.4 必查的十三节

按这个顺序核，一节一张表。**顺序不许改**：从外到内，先确认这一页真的存在、真的能进，再往下核控件。

#### 第 1 节 页面边界与入口

核：路由枚举、Index 里的挂载分支、传了什么参、`onBack` 回到哪、`onUnavailableAction` 在什么条件下被调、页面是否可能被并发挂载两份。

上游这页是 Navigation3 的一个 destination，参数是 `key: DownloadCacheConfigKey`（见 `DownloadCacheConfigScreen.kt:28-37`）。本地是 `ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS` 的一个 if 分支。要核的不是「都有路由」，而是：**进入路径是否唯一、返回是否回到来源页、有没有第二个入口绕过了参数**。

#### 第 2 节 顶栏

核：标题文案、返回按钮形态、折叠行为、`collapsed` 与 `titleRevealStep` 的取值、滚动到底时的表现。上游用 `GlassMediumFlexibleTopAppBar`，本地用 `CollapsingSettingsHeader`。

这一节要特别注意**别把「形态不同」直接判成差距**：两套顶栏组件本来就是不同实现，判据是「用户看到的信息与交互位置是否一致」，不是「类名是否一样」。

#### 第 3 节 内容容器与内边距

核：滚动容器类型、上下内边距、`paddingValues.calculateTopPadding()` 在本地对应什么、底部 120.dp 在本地是多少、内容不足一屏时是否可滚、有无回弹。

上游 `LazyColumn` + `adaptiveContentPadding(top = ..., bottom = 120.dp)`（`:61-66`）——**bottom 120 是为了给悬浮导航让位**，本地没有悬浮导航，所以要核的是这个 120 在本地是「照抄」还是「已经按平台改」，以及改了之后有没有别的东西依赖它。

#### 第 4 节 区块容器

核：五个区块各自用什么容器、圆角读哪个键（`themeGroupRadius` 还是 `themeCardRadius`）、组内分隔线、组间距。

上游用 `SplicedColumnGroup`（三档圆角可配）。本地 `UiSection` 读 `themeGroupRadius`。这一节要和 `docs/BUGS.md` 里已知的「组容器读错圆角键」问题对照看——**如果本页也有同类问题，单独列一行，不要并进「圆角值不同」这种含糊结论**。

#### 第 5 节 HTTP缓存节

这一节是全页最要紧的，因为**上游自己就在这里不自洽**：

- 显示：`coverCacheSizeMb` 由 `HttpHelper.getHttpCacheSize(HttpCacheType.COVER)` 算出，算的是 `appCtx.cacheDir/http_cache` 这一个目录（`HttpHelper.kt:177-181`）。
- 清理：`clearHttpCache(COVER)` 清的是 `okHttpClient.cache?.delete()` **再加** `CoverFileCache.clear()`（`:183-193`）。

也就是说上游「显示的大小」与「清掉的东西」不是同一批文件。这不是 bug 报告，是本任务的判据来源：本地要对齐的是**这套行为**，还是**用户理解的语义**，必须由用户拍板。对照表里把两侧各清什么列清楚，结论标 ❓，写明「需要用户决定以哪边为准」。

本地还有第二个目录：`cover_cache`（`CoverCacheService`，上限 100MB，`entries` 与 `.img` 文件）。本页**完全没统计、也没清理**它。这一条要单独成行。

漫画缓存行：上游有（`mangaCacheSizeMb` + `ClearMangaCache`），本地没有。要核本地有没有等价物——`OnlineBookService` 的 `book_cache` 目录、`BookImageService` 的 `images` 子目录，是不是同一件事。**核完给出三种结论之一：等价物存在可复用 / 等价物存在但语义不同 / 确实没有。** 不许停在前两种的模糊描述上。

#### 第 6 节 下载节

上游四行：更新和搜索线程（1..256）、书籍缓存下载线程（1..8）、向后预下载（0..100）、向前预下载（0..100）。本地五行：前四行 + **整本正文内存缓存上限（1..512）**。

要核的：

1. 四个数字的范围与步长是否一致（上游 `steps = 0` 表示连续，本地 `stepValue` 是多少）。
2. 「默认」按钮：上游每行展开后有「默认」，按下去把值重置成 `defaultValue`。本地 `UiSlider` 没有这个概念。**这一条要在第 11 节组件级里成行，本节只记现象。**
3. 五个设置键的消费链：`updateSearchThreads`（两处真消费）、`bookContentCacheMb`（一处真消费）、`bookDownloadThreads` / `preloadBehind` / `preloadAhead`（三者零消费）。逐个查「写入点 / 读回给界面 / 业务消费」三列。**判据：只有某个分支、计算或 API 调用因为这个值而改变行为，才算业务消费。只赋给 @State 再显示，不算。**
4. 本地第五行「整本正文内存缓存上限」是自造的。要核它对应的 `bookContentCacheBytes` 有没有真消费（有一处，`data/BookRepository.ets:2275`），以及上游有没有对应物。**如果上游确实没有，结论不是「删掉」，而是「由用户决定留还是删」。**

#### 第 7 节 图片缓存节

上游两行：图片绘制缓存（1..2047，detail 文案是 `当前最大缓存 %1$s MB`）、漫画保留数量（0..100，detail 是 `保留已读章节数量 %s`）。

要核：本地两行的范围是否一致；两个 detail 文案是否逐字一致（注意上游前者用 `%1$s` 是字符串占位、后者 `%s`）；`imageDrawCacheMb` 与 `comicKeepCount` 的业务消费（目前看是零）。

**零消费不等于零价值**：如果这个值是给 `CoverCacheService` 或图片解码器用的，说明还没接；如果上下游压根没人读，那它是幽灵字段。两种结论的修法完全不同，必须查清再下结论。

#### 第 8 节 网络节

两行：用户代理（输入框）、Cronet 开关。

用户代理：上游 `InputSettingItem`（title `user_agent`，value `settings.userAgent`，默认 `''`）。本地 `UiInput`。要核的是**这个值有没有人用**。已知本地三处写死 UA（`BookImageService.ets:158` 的 `Mozilla/5.0`、`CloudTtsProviders.ets:777` 的 `Legado`、`ProfileSubPages.ets:4496` 的 `null`）。要么把它接到这三处，要么老实写「设了没用」。

Cronet 开关：本地整行删了，注释写「鸿蒙平台无此能力」。**这一条要按 🚫 的取证标准办**：给出 SDK 声明文件路径 + 行号，证明平台没有 Chromium 网络栈；给不出来就降级为 ⚠ 并在结论里写「本地删行的理由未取证」。上游这行还存在，且 `cronetEnabled` 在本地仓储里也还留着字段——字段留、界面删、零消费，这三件事要各占一行说清。

#### 第 9 节 高级节

两行：清理缓存、压缩数据库。

清理缓存是本页**语义差最大**的一行。上游 `clear_cache_summary` 写「清除已下载书籍和字体缓存」，实际做三件事（`DownloadCacheConfigViewModel.kt:89-110`）：`clearBookCacheUseCase.executeAll()`（删 `downloadDir/cache` 图片缓存目录）+ 删 `cacheDir` 整目录 + 删 `externalCacheDir` 整目录。

本地 `clearBookCache()` 做的是：逐本 `BookRepository.discardImportedCopy(book)`（**删 `contentPath`，也就是删掉用户导入的书本体**）+ `clearChapterCache()`（清内存缓存 Map）。

这两件事**根本不是同一件事**。用户点「清理缓存」，上游清的是缓存，本地清的是书。要核：本地删完之后书还能不能打开、书架上的书是否变成打不开、有没有二次确认拦着。**这一条要单独在报告最前面点名。**

压缩数据库：上游 `execSQL('VACUUM')`。本地也 `executeSql('VACUUM')`。要核的是：本地 RDB 是不是 WAL 模式（如果是，VACUUM 后需不需要 checkpoint）、有没有事务包裹、执行期间 UI 有没有反馈、失败有没有提示。ArkTS 的 RDB 与 Android SQLite 不是同一套，**结论里不许写「等价」就完事**。

#### 第 10 节 四个确认对话框

上游四个 `AppAlertDialog`：ClearBookCache / ClearCoverCache / ClearMangaCache / ShrinkDatabase。标题分别用 `clear_cache` / `cover_cache` / `manga_cache` / `shrink_database`，正文三个用 `sure_del`（是否确认删除?）、压缩用 `sure`（确认）。

本地有两个 `showAlertDialog`（封面缓存、清理缓存、压缩数据库三个确认，共三处调用）。要核：

- 四个 vs 三个（本地缺漫画缓存那个，随第 5 节结论一起处理）。
- 正文文案是否逐字一致，尤其压缩数据库那条上游是「确认」不是「是否确认删除?」。
- 按钮文案与顺序（上游确认/取消的排列）。
- 确认后有没有 loading 态、能不能重复点、失败有没有提示。

#### 第 11 节 设置项行的形态（组件级）

这一节不比页面，比**行的行为**。上游三种行组件各有明确形态：

- `SliderSettingItem`：折叠态显示「标题 + 当前值 + 描述」，点开才出现滑块；展开后上方是滑块、下方是「编辑 / 滑块」切换与「默认」按钮；拖动时描述区实时显示滑块值，松手才写设置。
- `InputSettingItem`：折叠态显示「标题 + 当前值」，点开出现输入框 + 「默认 / 确定」；「默认」只把输入框填成默认值、**不收起也不回调**；「确定」才写设置并收起。
- `ClickableSettingItem`：整行可点，右侧是 detail 文本 + 箭头。

本地：`UiSlider` 是滑块常驻、无展开、无默认按钮；`UiInput` 有展开与「默认 / 确定」；`UiAction` 是整行可点 + detail。

**这一节的结论决定阶段 B 要不要动组件。** 如果只为这一页改 `UiSlider`，要评估其他页（全仓有多少页在用 `UiSlider`）——把用它的页面数、改造面列出来，让用户决定是「改组件（影响多页）」还是「本页内联一套」。不要自己拍板。

#### 第 12 节 数据层

上游 `DownloadCacheSettings` 8 字段；本地 `CacheSettings` 15 字段。做一张并列表：

```
| 上游字段 | 上游默认 | 本地字段 | 本地默认 | 界面有没有 | 业务消费处数 |
|---|---|---|---|---|---|
```

要核的是三件事：①8 个上游字段本地是否都有、默认值是否一致（已知三处不一致：`threadCount` 上游 16 / 本地 `updateSearchThreads` 16 一致，但**滑块 defaultValue 写的是 8**；`bitmapCacheSize` 上游默认 50、滑块 default 32；`imageRetainNum` 上游默认 0、滑块 default 10）；②本地多出来的 7 个字段有没有消费方；③字段落盘的键名与仓储名（本地 `legado_cache_settings`）是否可能与其他仓储冲突。

**默认值这三处不一致是本页最容易被忽略的错**：用户点一次「默认」，值会变成滑块上的 defaultValue 而不是设置模型里的默认值。上游这里也不一致（它是 `defaultValue` 参数独立于 `DownloadCacheSettings` 默认值），所以这不是「本地错」，而是「两边都错得不一样」——要如实写清，不要只写本地。

#### 第 13 节 副作用与清理语义

把页面四个动作（清封面缓存、清漫画缓存、清书籍缓存、压缩数据库）各列一行，写清：上游删哪些路径 / 本地删哪些路径 / 有没有内存缓存要跟着清 / 删完界面要重算什么。

已知本地容易漏的两处：①`CoverCacheService` 有 `resolvedCache`（内存里记住的封面文件映射）与 `lastTrimTime`，删目录不清它会指向已删文件；②`BookRepository.clearChapterCache()` 清了 `chapterCache` Map，但 `BookRepository` 里可能还有别的静态缓存（窗口、字符索引）。**逐个静态字段数一遍，别靠猜。**

### 3.5 对照表必须回答的十个问题

表是过程，这十问是交付。每问用一段话回答，必须带 `文件:行号`。

1. **八行控件，本地各有几行？** 逐行给「有 / 没有 / 有但不做同一件事」，不许汇总成「基本都有」。
2. **每个设置键的消费链是什么？** 固定三列写：`写入点 N 处` / `读回给界面 N 处` / `业务消费 N 处`。零消费的键要单独列出来。
3. **本地缺「默认」按钮吗？** 缺的话，用户现在怎么把值恢复到出厂？有没有别的补偿路径（长按、双击、设置页重装）？
4. **封面缓存的显示与清理是不是同一批文件？** 两侧各清什么，本地缺哪个目录。
5. **漫画缓存能不能用在线书图片缓存顶上？** 给出三选一结论与理由。
6. **Cronet 行删掉有 SDK 行号证据吗？** 没有就说明现在是无证据删除。
7. **「清理缓存」这一行，本地删的是书还是缓存？** 删完用户看到什么，有没有可能丢数据。
8. **VACUUM 在 ArkTS RDB 上与 Android 等价到什么程度？** 差在哪，需不需要补 checkpoint 或事务。
9. **用户代理设了之后，哪个请求会用它？** 如果没人用，列出三处写死 UA 的位置。
10. **这页有几处「值存了但没人读」？** 给出总数与清单——这是本任务最可能的真实交付。

### 3.6 阶段 A 的五条硬要求

1. **每条结论必须两边都有行号。** 只写「上游有、本地没有」不算结论；要写「本地没有」并附 0 命中命令与输出。
2. **「本地没有 X」必须附命令。** 形如 `grep -rn '关键词' entry/src/main/ets --include=*.ets`，把命中数一起贴出来。命中 0 才算没有。**不许写「应该没有」「大概不存在」「预计 0 处」。**
3. **先核业务消费，再核界面。** 顺序反了会得出「界面都在，所以都接好了」的错误结论——本页恰恰是反例。
4. **附录的 12 条已知事实必须逐条复核**，在报告末尾列一张表：`编号 / 结论（复核一致 / 复核不同） / 不同处是什么`。**不许直接抄，也不许跳过。** 这些事实是别人用同样方法核出来的，但仓库在动，可能已经过时。
5. **阶段 A 收工时 `git status --short -- entry/` 必须与开工时一致。** 出现你自己改的 `.ets` 文件，说明你越界了。

### 3.7 阶段 A 的完成判据（这就是门禁）

全部满足才算阶段 A 完成，才可以请用户确认：

- [ ] 主文件存在，十三节齐全，每节有表 + 结论汇总计数。
- [ ] `python scripts/md-check.py tmp/downloadcache-uicheck/property-diff-downloadcache.md` 返回 0 FAIL。
- [ ] 自跑一次表格列数检查，零错列（`scripts/parity-pipes.py` 只扫 `docs/`，`tmp/` 要自己扫）。
- [ ] 十问全部有答案，每条带行号。
- [ ] 附录 12 条逐条复核完毕，末尾有对照表。
- [ ] `git status --short -- entry/` 与开工一致，`git diff --stat` 为零。
- [ ] 报告开头有一段「本次没做的事」，写清没上机、没改代码、没核的东西。

**到这里停下。** 把报告路径和摘要交给用户，等确认。用户说可以，才进阶段 B。

## 四、阶段 B：界面（用户确认后才开始）

阶段 B 不推翻阶段 A 的结论，而是**按结论逐批改**。每批独立可验收、可回滚。顺序不许乱：先形态、再缺行、再文案数值、再对话框、最后容器。

### B1 设置项行的形态与「默认」按钮

这是本页最大的一处结构差。做的事：让本页四行滑块具备「折叠态只显示标题与当前值、点开才出滑块、展开后有默认按钮」。

两种做法，**由用户选**，不要自己定：

- 甲：改 `components/settings/UiSlider.ets`。影响面是全仓所有用它的页面，阶段 A 必须给出用过它的页面清单与调用点数。
- 乙：本页内联一套行组件。影响面只在这一页，代价是多一份重复实现。

无论哪种，「默认」按钮按下去必须写**设置模型里的默认值**，不是滑块上的 defaultValue 参数——上游那三个不一致（线程 8 vs 16、图片绘制 32 vs 50、漫画保留 10 vs 0）说明它的 defaultValue 本身就不可靠。**本地要写对的那一个**，并在报告里写清「上游这里不一致，本地取模型默认值」。

### B2 缺行补齐

按阶段 A 第 5 节的结论办：如果漫画缓存可以复用在线的图片缓存目录上，就补一行「漫画缓存」，点击清那个目录；如果语义不同，就**不补行**并在页面上不出现。不许补一个点了没用的假行。

### B3 文案与数值对齐

逐字对齐的地方：五个节名、每行的标题与描述、两个 detail 的格式（`当前最大缓存 X MB` / `保留已读章节数量 X`）、对话框正文（三个「是否确认删除?」+ 一个「确认」）、数值范围与步长。

**逐字**指标点也要对。上游用的是中文问号 `?` 还是半角 `?`，本地用的哪一种，都要在对照表里落过。

### B4 对话框与状态反馈

四个动作各自：确认前能不能点到一半、确认后有没有 loading、重复点会怎样、失败有没有提示、成功后界面哪些数字要重算。上游四个对话框共用同一个 `AppAlertDialog` 形态，本地 `showAlertDialog` 也要保持同一形态——**不许一个用系统弹窗、一个用自定义面板**。

### B5 容器与内边距

五个区块的圆角必须读 `themeGroupRadius`（不是 `themeCardRadius`）。这一条有先例：备份与恢复页、设置页都因为这个键读错，导致「关闭设置分组圆角」在这两页失灵。**本页如果也有，一并改，并在报告里写明。**

底部内边距 120.dp 是给悬浮导航让位的，本地没有悬浮导航，按实际可用空间给值并在对照表里记「上游 120 是为什么，本地为什么是 N」。

## 五、阶段 C：功能（用户确认后才开始）

阶段 C 才是「让开关真的生效」。每批必须做到「改完能拿出一条证据说明这个值被读了」。

### C1 数据层对齐

8 个上游字段本地必须都有、默认值必须与 `DownloadCacheSettings.kt:3-12` 一致。本地多出来的 7 个字段：有消费方的留，没消费方的**要么接要么删**，不许留在仓储里当装饰。删字段要同步改 `DEFAULT_CACHE_SETTINGS`、拷贝函数、load/save 三处，并跑一次全仓引用检查确认零命中。

### C2 六个零消费键

`bookDownloadThreads` / `preloadBehind` / `preloadAhead` / `imageDrawCacheMb` / `comicKeepCount` / `userAgent`。逐个决定：接通（说明接到哪个消费点、怎么验）或删除（说明为什么上游有本地不要）。

接通不是把值传进去就完事。以 `bookDownloadThreads` 为例：要找到章节下载的并发池，把硬编码的并发度换成这个值，并给出「改成 1 和改成 8 时行为确实不同」的证据（打日志、计数、或单测）。

### C3 把「清缓存」和「删书」拆开

现在本地「清理缓存」会删掉导入书的本体文件。阶段 C 必须把它拆成两件事，或者至少让按钮做的事与文案一致：

- 文案是「清除已下载书籍和字体缓存」→ 就该只清缓存目录与字体缓存。
- 要删书本体，必须是另一个动作、另一个文案、另一次确认，且明确写「删除后需要重新导入」。

**这一条优先于 C1/C2**：它有可能造成用户数据丢失。改完要写清「删之前后各有哪些文件存在」，用 `ls` 输出做证据。

### C4 封面缓存的两个目录

`covers`（导入书内嵌封面）与 `cover_cache`（在线封面，100MB 上限）。要么都统计、都允许清，要么明确只清其中一个并在文案里写清。清理时必须同步清 `CoverCacheService` 的内存态（`resolvedCache`、`lastTrimTime`），否则会指向已删文件。

### C5 VACUUM 补强

确认本地 RDB 是否 WAL；如果是，VACUUM 之后要不要 `PRAGMA wal_checkpoint`。执行期加反馈，失败给提示，不要静默。

### C6 用户代理接通

三处写死 UA 的位置二选一：改成读设置，或明确保留写死并在代码里注明原因。选了前者就要保证「设为空串时回落到原来的默认 UA」，不能变成空头。

### C7 每批的验收要求

每批交付必须包含：

1. 改动清单：`文件:行号` + 改了什么 + 为什么。
2. 一条能复现的证据：命令 + 原始输出。UI 改动用 `hdc shell uitest dumpLayout` 抓树或 `snapshot_display` 截图；逻辑改动用日志或断言。
3. 没验的部分写清楚，不许留空。

**只有 md 改动的提交不算完成。** 一个批次里如果只有文档变化，视为没做。

## 六、验收

阶段 B/C 每个批次之后，在 `docs/VALIDATION.md` 追加一段（这是唯一允许追加的 `docs/` 文件），格式照现有段落：改动点、命令、原始输出、没做的。

四条通用验收下限：

1. **构建通过**：`assembleHap` 成功，且是删了三个目录之后的真编译，不是 UP-TO-DATE。
2. **页面能进**：`hdc shell uitest dumpLayout` 抓得到这一页的树，标题文本在树里。
3. **改动可复现**：把你跑的命令原样贴出来，别人照着能跑。
4. **后端批次的验收不许靠点 UI 摸索。** 阶段 C 的每条都是「这个值到底被谁读了」，用 Hypium 用例（`hdc shell 'aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000'`）、调试探针、`hdc file recv` 核对落盘或 hilog 打点来验；点界面只能证明这一屏画对了。界面批次（阶段 B）才用 `uitest dumpLayout` 抓树断言，且点之前必须先拿树。详见 `docs/CODE-CONVENTIONS.md` 第十三节。
5. **后端批次按真实链路验收**：每个后端批次交一张链路卡（触发 / 中间 / 落点 / 回读 / 断言 / 输入），最少覆盖「拨设置 → 落盘 → 杀进程重进 → 界面显示新值」与一条失败路径。模板与反例见 `docs/CODE-CONVENTIONS.md` 第十三节第 6 小节。

如果用户禁止上机，就只交静态证据，并在 `docs/VALIDATION.md` 段首写「未上机，原因：用户要求不使用模拟器」——**不许因为没上机就不写**。

## 七、硬约束

1. 每条断言必须有 `文件:行号`。说不出行号的结论，不许写进报告。
2. 写「本地没有 X」，必须附检索命令与 0 命中输出。
3. 禁词：`应该`、`大概`、`估计`、`预计`、`可能`（作推测用时）、`显然`、`应该是`、`按理说`、`大概就是`、`基本都`、`差不多`、`应该没问题`、`应该是这样`、`理论上`。引用上游原文时带引号并注明出处，不受此限。
4. 两仓只读：`legado-with-MD3/` 一个字节都不写。本地仓里不属于本任务的改动（`git status --short` 里别人的行）一个都不许碰。
5. 提交只 add 自己改的文件，并且用 pathspec 形式：`git commit -F msg.txt -- <路径列表>`。提交前先看 `git status --short` 第一列——这个仓库多个会话共用同一个 index，直接 `git commit` 会吞掉别人的暂存。
6. 数字必须自算。本文写的数字都只是线索；你跑出来的才是值。凡与本文不一致的，写「本文写 X，实测 Y」。
7. 查不到了就写「未查到」并附命令，不许用推测补空。
8. 阶段 A 没被确认之前，不许改 `entry/` 下任何文件。这条违反一次，整份任务作废。
9. **为验证临时做的改造，测完必须复原。** 探针入口、hilog 打点、临时放宽的守卫、临时改的并发度 / 默认值 / 路径、造的测试数据，都不属于交付；复原后用 `git status --short` 与 `git diff` 自证，并重跑一次构建（复原是代码改动，不重编会被 UP-TO-DATE 掩盖）。详见 `docs/CODE-CONVENTIONS.md` 第十三节第 5 小节。

## 八、完成态

- [ ] 阶段 A 十三节齐全，十问有答案，附录 12 条逐条复核，md-check 0 FAIL。
- [ ] 用户确认过阶段 A 报告（在对话里明确说可以）。
- [ ] B1 行形态落地（含默认按钮，且写的是模型默认值）。
- [ ] B2 漫画缓存行按结论处理（补真行或不补，不许补假行）。
- [ ] B3 文案、范围、步长、detail 格式逐字对齐。
- [ ] B4 四个对话框形态一致，有 loading，不能重复点，失败有提示。
- [ ] B5 五个区块读 `themeGroupRadius`。
- [ ] C1 八个上游字段齐全且默认值与上游一致，多出字段全部有结论。
- [ ] C2 六个零消费键全部有结论（接通或删除），不留装饰。
- [ ] C3 清缓存与删书拆开，文案与实际行为一致。
- [ ] C4 封面两个目录的统计与清理口径写清并落地。
- [ ] C5 VACUUM 补强（WAL 判定 + 事务/checkpoint + 反馈）。
- [ ] C6 用户代理接通或明确保留写死并注明原因。
- [ ] 每个批次有可复现证据，`docs/VALIDATION.md` 有对应段落。
- [ ] 收工 `git status --short` 与开工逐行对比，只有你自己的文件是新增的。

## 九、如果卡住

| 卡在哪 | 怎么办 |
|---|---|
| 上游这段看不懂（Kotlin 协程 / miuix 分支） | 只抄它的行为与数值，不抄实现。在报告里写「上游这段没读懂，我按 X 的事实核」 |
| 本地找不到对应物 | 先换三个同义关键词再搜；仍是 0 命中，写「未查到」+ 命令，标 ❓ |
| 同一个值两处写死不同（例 UA） | 全列出来，不要挑一个改，让用户选口径 |
| 构建起不来 | 先删 `loader_out` / `loader` / `cache` 三个目录；仍失败把完整报错贴出来，记进 `N:/HarmonyProjects/错误.txt` |
| 模拟器被别的会话占着 | `bash scripts/emu.sh who` 看是谁，不要 `--force` 抢锁；改用静态证据 |
| 上机验收做不了 | 交静态证据 + 明写未上机原因，**不许当成已验** |

## 附录：十二条已知事实（必须逐条复核）

这些是别人用同样方法核过的结论，仓库在动，可能已经过时。逐条复核后在报告末尾给一张表。

| 编号 | 事实 | 复核方式 |
|---|---|---|
| A1 | 上游 `DownloadCacheConfigEffect` 是空接口，零成员 | 读 `DownloadCacheConfigContract.kt:35` 往后到文件末 |
| A2 | 上游滑块行是折叠态 + 展开后「默认」按钮 | 读 `SliderSettingItem.kt` 全文，找 expanded / ConfirmDismissButtonsRow / text_default |
| A3 | 三处 defaultValue 与模型默认值不一致：线程 8 vs 16、图片绘制 32 vs 50、漫画保留 10 vs 0 | 对照 `DownloadCacheConfigScreen.kt` 的 defaultValue 与 `DownloadCacheSettings.kt:3-12` |
| A4 | 上游封面缓存显示只算 `cacheDir/http_cache`，清理连 `CoverFileCache` 一起清 | 读 `HttpHelper.kt:172-193` |
| A5 | 上游清缓存删 `downloadDir/cache` + `cacheDir` 整目录 + `externalCacheDir` | 读 `DownloadCacheConfigViewModel.kt:89-110` 与 `BookHelp.kt:119-121` |
| A6 | 本地封面有两个目录，页面只统计与清理第一个 | 读 `data/CoverCacheService.ets` 的 `CACHE_DIR_NAME` / `clear` / `totalBytes`，再看页面 `computeCoverCacheSizeMb` |
| A7 | 本地六个页面键零业务消费 | 对六个键各跑一次 `grep -rn <键名> entry/src/main/ets --include=*.ets` |
| A8 | 本地 UA 三处写死 | `grep -rn 'User-Agent' entry/src/main/ets --include=*.ets` |
| A9 | 本地没有漫画缓存行 | 在页面文件里 grep 漫画 |
| A10 | 本地「整本正文内存缓存上限」是自造，有消费方 | 看 `data/CacheSettingsRepository.ets` 的 `bookContentCacheMb` 与 `data/BookRepository.ets` 里的 `bookContentCacheBytes` 引用 |
| A11 | 本地「清理缓存」实际删的是导入书本体 | 读页面 `clearBookCache()` 与 `data/BookRepository.ets` 的 `discardImportedCopy` |
| A12 | `docs/parity/BOOKSHELF.md` 对本页的描述已过时 | 读该文件里「下载与缓存设置页」那一行，与当前页面代码对比 |

复核完在报告里写：`A1 复核一致` / `A4 复核不同：不同处是……`。**不许直接抄，也不许跳过。**

---

最后一句：**别人看的是你写下的行号，不是你的判断。**
