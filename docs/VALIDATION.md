# 验证记录

## 验证等级口径

本仓库对每项能力只承认三级证据，**下级不得写成上级**。判定时先看证据属于哪一级，再决定措辞。

| 级别 | 含义 | 可写的措辞 | 不可写的措辞 |
| --- | --- | --- | --- |
| 1 源码接入 | 代码已写入目标工程，行为有明确调用方，但未编译或未上机 | 「源码已接入」「未构建」 | 「已实现」「已修复」 |
| 2 构建通过 | 目标工程 `assembleHap` 通过，且已覆盖安装到设备 | 「构建通过」「覆盖安装成功」 | 「设备验收通过」 |
| 3 设备验收 | 在设备上按目标操作走完闭环，并记录到达证据与失败排除 | 「设备验收通过」 | — |

**只有第 3 级可以写「通过」。** 第 2 级能编译不代表功能正确：历史缺陷中有构建通过但键名字面量写错、备份写入顺序错、恢复漏字段、保存失败仍更新缓存等情形，全部卡在第 2 级与第 3 级之间。
设备不可用时记「未验」，不得补写通过，也不得以本机模拟器结果代替目标设备结论。

**浅色模式不单独验收**：本仓库的验收流程不含浅色模式专项——界面功能在深色模式下走完闭环即可判「3 设备验收」，不必再切浅色复跑，也不做浅色截图对照与浅色配色核对。**跳过的项不等于验过**，不得据此写「浅色已验证」或「浅色评定通过」；浅色配色整体未打磨这一前提见[已知问题](KNOWN-ISSUES.md)的 KI-REL5。

## 记录模板（每条都按这个形状写）

固定条件先写，结论后写。没有固定条件，两轮的数字没法比——这是上游渲染基线 `docs/dev/track-c3-reader-parity-baseline.md` §1 的做法。

### 固定条件

| 项目 | 写什么 |
| --- | --- |
| 本地 HEAD | `git rev-parse --short HEAD` 原文 |
| 构建产物 | HAP 路径 + 字节数 + md5 |
| 设备与视口 | `bash scripts/emu.sh status` 的三行原文（型号 / 密度 / 视口） |
| 字体缩放 / 显示缩放 | 非默认才写 |
| 起始界面 | 哪一页、哪本书 / 哪条书源 |
| 操作序列 | `tap N` / `tap-text \"…\"` / `route play 名字` 原样 |

### 正文

| 字段 | 要求 |
| --- | --- |
| 批次 | 编号 + 一句话 |
| 改了哪些文件 | `git show --stat <hash>` 原文 |
| 静态证据 | 命令 + 输出原文 |
| **屏幕真的变了吗** | `emu.sh diff` 的 `DIFF` 行原文；没变就写「0.000%，操作未发生」 |
| 上机证据 | 截图路径 + 结论一句 |
| 复跑路径 | `tmp/routes/` 里的路径名 |
| 没验的 | 明确写哪一项没验、为什么 |
| 结论 | 一句话 |

### 两件不许省

1. **「屏幕真的变了吗」不能空。** 批 3 回弹那次六帧 md5 全为 `6b3bc9ac5bce0025d32c74d11d6fc392`，那不是「没看到回弹」，是操作压根没发生。有这一行当场就能看出来。命令见[模拟器](EMULATOR.md)的 `shot` / `diff`。
2. **「没验的」必须写。** 没验不是「验了没问题」。


## 设备与 OCR 操作规范

本节适用于已给出具体目标操作的模拟器导航和交互验收；目标操作仍写作「〔待填写〕」时不连接或点击设备。执行前先确定当前模块与要到达的页面、可用文字标志——本机续接记录 `CURRENT.md` 只留在开发机上（已列入 `.gitignore`，不随公开仓库发布），公开侧以[进度摘要](PROGRESS.md)与[模块验收摘要](MODULE-STATUS.md)为准。

1. **选设备**：目标设备已写明时使用其当前序列号。未写时先分别执行 `adb devices`、`hdc list targets`，只考虑在线设备；不可沿用旧记录中的序列号。若 Android、HarmonyOS 或同类设备同时在线，只在当前任务能唯一确定目标应用和设备时自动选择，否则只询问一次设备。两套工具的序列号不可混用。命令不在 PATH 时先解析 SDK 中的 `adb.exe` / `hdc.exe`，已核对的位置见 [构建说明](BUILDING.md)，运行时仍须确认。
2. **识别再点击**：先获取当前屏幕的 OCR 文本、位置和置信度，确认当前页面；找目标文字时结合标题、邻近文案及屏幕区域消歧。同名目标仍不唯一时停止，不点第一个候选。点击位置必须来自本轮 OCR 的文字框或自动化工具的文本点击，不复用历史坐标。
3. **点击后验证**：每次点击后重新 OCR，等待目标页面特有的标题或文字组合出现，并检查相关旧状态是否消失。发出点击、动画开始或截图文件生成均不算到达目标；在设定超时内未得到明确证据就停止。多步导航自动重复这一循环，无需每步向用户确认。
4. **截图与失败**：中间截图仅在本机临时保存和供 OCR 使用，不在成功路径展示、上传或加入常规答复。只有 OCR 无法识别、目标状态无法判定或操作失败时才展示对应失败截图，并说明设备、已识别文字、期望状态和卡住的步骤；若连截图也取不到，明确说明截图不可用。不得以固定坐标盲点作为失败后的替代路径。

Android 使用 `adb-screen-detection` 技能的截屏、OCR 查找和点击脚本；运行前检查脚本所需 Python 包、ADB、Tesseract 与中文识别能力，工具或语言包缺失属于操作阻塞，先说明缺失项，不把它记成应用页面失败。

HarmonyOS 使用 HMNextAuto：从 `hdc list targets` 取得序列号后显式创建 `Driver(serial)`；先用 OCR 识别当前界面，再按文本消歧并点击，最后用等待文本或再次识别判断是否到达。文本点击返回成功只说明找到了文字并发出点击，不能代替目标状态验证。

模拟器的启停、探活与截图统一走 `bash scripts/emu.sh`，不手工敲 `Emulator.exe` / `hdc file recv`。它会等设备真正可连（`dumpLayout` 在刚启动时会报 `need connect-key`），并自检系统密度 —— 密度从 3.5 掉到 1.5 时视口变成 853×1888vp，整屏 UI 偏小，容易被误判成应用写死了尺寸。成因与已排除的排查路径见[模拟器使用说明](EMULATOR.md)。

每次源码或资源变更后，按风险执行一次必要构建；设备可用时安装到明确的目标设备，保存关键截图或录像。设备不可用时记录「未验」，不能补写通过。文本与文档重组后检查链接、空白和引用路径。

**测试书优先取现成真实书籍**：`<workspace>测试\Book\`（仓库外）有 `txt/` 71 本、`epub/` 75 本，覆盖 GB18030 / UTF-8 / UTF-8-BOM 三种编码，体积 21 KB 到 102 MB，19 本带卷。该目录 `README.md` 有按测试目的分类的推荐档（TXT-极小 / TXT-标准 / TXT-超大章 / TXT-多卷 / EPUB-大 等别名），`MANIFEST.tsv` 有逐本的字节数、编码、章节标记数。**能挑到合适的书就不要现场合成**——合成既费时间，也测不出真实排版与真实章节结构；只有「必须精确构造一种畸形输入」时才合成（缺正文占位书、单条 `bookshelf.json` 的备份 ZIP、坏编码、超长单章）。

**备份同理**：ZIP 往返验收一律用 `<workspace>测试\backup.zip`（2026-11-11，658 本书 / 41,629 条阅读会话）或 `backup2026-10-22.zip`，不要拿自己造的小包走完就判通过——真实包的负载（条数、体积、历史遗留的孤儿记录与重复条目）本身就是验收对象。两个理由（测负载、还原真实使用情形）与合成样本的边界情形见[代码约定](CODE-CONVENTIONS.md)第七节。

页面还原的具体操作步骤见 [UI 还原流程](UI-RESTORE.md)。

## 按功能分组的历史索引

主文件放三类记录：①最近 8 轮深色模式（r310–r317）；②当前仍在推进的专题（画布重写、基准包核对）；③r331 起的书架布局与封面设置实现段。**排列顺序是「新的在前、旧的在后」**——`r329` 在最前，`r310` 在中间，只有 r331 之后的七节（r331 批 1–5、r332、r333、r334）与 `r344` 因历史原因追加在文件末尾，`r334` 是那一组的最后一节，`r344` 排在全文最末。更早的轮次原样归档在 `docs/history/validation/`，按下面这张表找。
归档规则与理由见[盘点规约](PARITY-RULES.md)。

| 功能分组 | 涵盖轮次 | 归档文件 |
| --- | --- | --- |
| 阅读器画布重写 | 2026-11-02（画布逐行绘制 + 四项缺陷修复） | 本文件（下方各节） |
| 书架与封面 | 2026-11-02（网格对齐 + 无封面文字封面，KI-SHELF1） | 本文件（下方各节） |
| Android 基准包（两批） | 2026-11-02 采集与核对：第一批阅读器 62 张、第二批设置与书架 86 张 | 本文件（下方各节） |
| 深色模式 / 主题 | r310–r317 | 本文件（下方各节） |
| 书架布局与封面设置 | r331 批 1–5、r332、r333、r334 | 本文件（末尾七节） |
| 阅读域 UI 对齐 | 2026-11-16（r344，八批：配色 / 顶栏 / 底栏 / 更多操作 / 设置外壳 / 划词卡 / 搜索浮层 / 页眉与亮度条） | 本文件（全文最末一节） |
| 深色模式 / 主题 | r300–r309 | [2026-11-01-n-r300-r309-theme.md](history/validation/2026-11-01-n-r300-r309-theme.md) |
| 阅读配置 KI 落地 | KI-A1–A12 / C1–C6 / D1–D6 / E1–E6、r296–r298 | [2026-10-31-reading-config-ki-rounds.md](history/validation/2026-10-31-reading-config-ki-rounds.md) |
| 阅读渲染与视觉取证 | 正文排版三缺陷、r299 像素级 | [2026-11-01-n-r299-visual-evidence.md](history/validation/2026-11-01-n-r299-visual-evidence.md) |
| 关系型存储迁移 | r281–r284（第一至第五批） | [2026-10-storage-migration-batches.md](history/validation/2026-10-storage-migration-batches.md) |
| E 端早期阅读/高亮/书签 | r241–r262 及更早 | [2026-10-r241-r262-e-rounds.md](history/validation/2026-10-r241-r262-e-rounds.md) |

**为什么这么分**：验证记录的价值分两种——「最近发生了什么」（决定下一步做什么）与「当时怎么验的」（事后追溯）。前者要短，后者要全。混在一个 1690 行的文件里，前者被后者淹没。

## 2026-12-02 N 端 r365 详情页溢出菜单四项上机 + 书籍变量内存同步（`d1746b4`）

### 固定条件

| 项目 | 值 |
| --- | --- |
| 本地 HEAD | `d1746b4` |
| 构建产物 | `entry/build/default/outputs/default/entry-default-unsigned.hap` 44219022 字节 `931fdbbf9cd3c796464bb9b38d774596` |
| 设备与视口 | `设备: 在线 (127.0.0.1:5555)` / `密度: 3.5  视口: 365x809vp` / `实例: Mate 90 Pro 运行中` |
| 字体缩放 / 显示缩放 | 默认 |
| 起始界面 | 书架（8 本），长按第 2 本「古神？这分明是白发兽耳小萝莉」进详情页 |
| 操作序列 | `swipe 640 966 641 968 800`（长按）→ `tap 1161 248`（更多）→ `swipe 793 2000 793 900 600`（滚菜单）→ 点各项 |

### 正文

| 字段 | 内容 |
| --- | --- |
| 批次 | r365 详情页溢出菜单四项上机验收 + 书籍变量内存同步缺陷修复 |
| 改了哪些文件 | `docs/parity/BOOKSHELF.md` / `entry/src/main/ets/pages/BookInfoPage.ets` / `entry/src/main/ets/pages/Index.ets` / `entry/src/main/ets/pages/SearchPage.ets`，4 files +52/−8 |
| 静态证据 | `python scripts/parity-pipes.py` → `OK 所有表格行单元格数与表头一致`；`python scripts/parity-rows.py` → `BOOKSHELF.md 345 {'已接': 316, '未接': 26, '不适用': 3}`；`git diff --check` → 无输出；`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 4 s 63 ms` |
| **屏幕真的变了吗** | 变了：点「设置书籍变量」后面板从无到有（标题「设置书籍变量」+ TextArea `[56,2200][1224,2536]`）；点「拷贝书籍 URL」出 toast「已拷贝书籍路径」（`tmp/cp2.jpeg`）；点「清理缓存」出 toast「缓存已清理」（`tmp/cc.jpeg`）；点「日志」弹面板标题「日志」+ 6 条时间行（`tmp/lgs.jpeg`） |
| 上机证据 | `tmp/cp2.jpeg` 拷贝 toast、`tmp/cc.jpeg` 清缓存 toast、`tmp/lgs.jpeg` 日志面板 —— 四项均落到界面 |
| 复跑路径 | 长按书架卡片（`BookshelfPage.ets:4800-4807` 的 `LongPressGesture`）→ 详情页 → 顶栏「更多」(1161,248) → 滚菜单找四项 |
| 没验的 | ①清缓存后**磁盘正文是否真的保留**（`legado.db` 在 `/data/app/el2/...` 无读权限，只能靠 UI 回读，未做「清缓存后重开书仍能读」的冷启动验证）；②日志面板「清空」按钮未点（怕清掉本轮证据）；③书籍变量面板的「变量说明」折叠展开未验 |
| 结论 | 四项菜单全部落到界面，书籍变量同会话回读缺陷已修复（写入 `{"k2":"v2"}` 后同会话重开读回 `{testkey:hello}}{k2:v2}}`） |

### 缺陷与上游依据

- **缺陷**：书籍变量保存后同一次会话重开面板读回空/旧值，杀进程冷启动才读得到。写 `{"testkey":"hello"}` → 保存 → 同会话重开为空 → `force-stop` + `aa start` 后为 `{testkey:hello}}`，证明**数据已落库**，缺的是内存同步。
- **上游依据**：`legado-with-MD3/app/src/main/java/io/legado/app/ui/book/info/BookInfoViewModel.kt:751-760 setVariable` —— `currentBook?.let { it.putCustomVariable(variable); if (inBookshelf) { saveBook(it) } }`，写完立刻换 `currentBook`。
- **修复**：`BookInfoPage.ets` 新增 `onBookVariableSaved: (variable: string) => void` 回调；`saveVariableSheet()` 在 `await BookRepository.saveImportedBooks(context, [updated]);` 后调它；`Index.ets` 的 `syncSelectedBookVariable()` 用 `BookRepository.copyBook` 改 `variable` 后写回 `selectedBook` 与 `books` 列表。

### 顺带修复：搜索页滚动偏移崩溃

- **jscrash 原文**（`/data/log/faultlog/faultlogger/jscrash-io.legado.harmony-20020067-20261202000840567.log`）：`Reason:TypeError` / `Error message:Cannot read property yOffset of undefined` / `at saveScrollState entry (entry/src/main/ets/pages/SearchPage.ets:768:43)` / `at aboutToDisappear entry (entry/src/main/ets/pages/SearchPage.ets:211:10)`。
- **SDK 依据**：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/scroll.d.ts:443-466` 的 `currentOffset()` NOTE 原文「If Scroller is not bound to a component, this API returns undefined, which is not declared in the API.」—— `aboutToDisappear` 阶段 List 已销毁、Scroller 已解绑。
- **修复**：新增 `currentScrollOffset(scroller: Scroller): number` 兜底 `undefined` → 0，替换 4 处调用（`saveScrollState` 两处 + 两个 `onDidScroll`）。
- **上机**：书架 → 搜索 → 按 Back → pid 存活、无新增 jscrash、正常回书架。

### 误判纠正：阅读页不是空白

- 上一轮把 `tmp/lb_010425.jpeg` / `tmp/r_010114.jpeg` 判为「阅读页没画正文」。**结论作废**：深色主题正文灰字亮度 160–190、纸面 0–15，`read_image` 缩略图肉眼判不出。
- 量化证据（`tmp/pix8.py`，统计每行是否有亮度 >100 的像素）：`lb_010425` 有字行 1628/2500、`r_010114` 1941/2500、`now_003254` 1958/2500、`w_005022` 1941/2500、`bi_005858` 1941/2500。放大 2.2 倍的 `tmp/rp_zoom.png` 可肉眼看到「无数黑黑的」「机会！」等正文。
- 教训：判阅读页有无内容必须用亮度直方图或放大采样，不能靠缩略图。

## 2026-11-10 滚动模式跨章首尾相连（页层批次 4，`99d616e`）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 36 s 885 ms`；`hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap`。
- 目标操作：滚动模式（`pageAnimation = 3`）下手指不抬，从本章末页连续滚进下一章；向上同理。
- 为什么改：用户实测否决了批次 4 的验收结论——「滚动到下一章还是会跳，有些时候还能看到『继续滚动到下一张』，完全不是首尾相连」。复查后确认三个真根因（详见 [KNOWN-ISSUES.md](KNOWN-ISSUES.md) KI-REL1「页层批次 4 收口」段）：按本章页号判章末而从不推进 `currentPageIndex`；`@Prop` 首赋不触发 `@Watch` 导致守位标记被误清；换章时有四处按宿主整章百分比覆盖位置。
- 改动（`entry/src/main/ets/pages/ReaderPage.ets`）：`applyReaderScrollDelta` `:2806` 的 NEXT/PREVIOUS 分支改按页表判、跨章时置 `scrollDrivenHandoffChapter` 不归零；`rebuildReaderPages` `:2241` 增 `scrollDrivenHandoff` / `keepScrollPosition` 与「滚动驱动时位置一个像素都不动」的落点分支；`onBookChanged` `:1613` 改用 `observedBookId` 并配 `aboutToAppear` 初始化；`onChapterTitleChanged` / `onReaderContentChanged` / `restoreProgressPosition` 三处不再清滚动位置；`resolvePaginationTitle` `:4616` 统一邻章预排与真页重排的标题口径；`insertBoundaryPlaceholders` `:2030` 的章末承接页文案清空；邻章预读加 1.5s 在途超时重发。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 向下：第 2 章末 `18/18 66.7%` 长拖（`uinput -T -g 640 2400 640 200 600 4000`），手势内连拍 14 帧页脚 | 手指不抬即跨进第 3 章，画面连续 | 页脚序列 `18/18 66.7%` ×5 → `1/6 66.7%` ×9，无中间态、无提示文字 | 通过 |
| 同上，跨章那一帧的整屏 | 同一屏内既有上一章末句又有下一章标题与正文 | 上半「…这……算了，一不做二不休！」、下半 `第3章(1)` 标题与正文 | 通过 |
| 向上：第 3 章 `1/6 66.7%` 反向长拖（`-g 640 300 640 2400 600 4000`）连拍 14 帧 | 手指不抬即回到上一章，画面连续 | `1/6 66.7%` ×3 → `18/18 66.7%` ×11；整屏显示 `第3章(1)` 正文与下方「…接赤足从高空中飞回了魔王城…」同屏堆叠 | 通过 |
| 一次手势是否连跳两章 | 只跨一章 | 上述两组连拍里页脚只发生一次章节变化 | 通过 |
| 章内短滑 6 次（`-g 640 2400 640 500 600 1200`，每次间隔 1.6s） | 页码单调、无回退 | `1/6 66.7%` → `2/6 68.3%` → `3/6 74.0%` → `5/6 93.7%` → `6/6 100.0%` | 通过 |
| 换章前后两次 `rebuildReaderPages` 的落点 | 同一落点，不因重排而回跳 | hilog `[ReaderBench] scrollDriven land pageIdx=18 scrollOffset=-15.826105608259045` 出现两次（同一个值） | 通过 |

**边界**：①向上换章落点已修（KI-REL6，`37f72de`）——真因是坐标符号错而非精度：越界位移原被记成正值、被 `Math.min(0, …)` 抹成 0；现按 `ReaderScrollPolicy.apply` 残差语义记 `rawOffsetVp - previousExtentVp`（负值）统一坐标系（现 `ReaderPaginationController.ets:1141`，`:887-888` 双端钳位）。跨章连续性已在上机验证（见本表两向连拍），但**未单独真机复测落点精度数值**——合成手势测不出真实惯性（见 [BUGS.md](BUGS.md) 8.4d 末尾），故不补假阳性证据。②跨章瞬间页脚整本进度仍有首帧 `0.0%` 的短暂闪动（`readerProgress` 尚未回填，稳定后立即回到正确值）。③正文三槽常驻、流式页流出、整本书串成无限长页表本轮不做（任务书明令）。④上游那套是滚动驱动章节切换（`ReadBookController`），本轮做的是「换章不打断手势」，不是一回事，不宣称对齐上游。

**未验**：EPUB 格式、带图章节、章末不足一屏（`hitBoundary` 钳回）的跨章表现；连续跨 3 章以上的长滚动；模拟器以外的真机。


## 2026-11-04 N 端 r329 正文排版改系统原生断行（`@ohos.graphics.text`）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。`targetSdkVersion 5.0.0(12)` 未改，构建按 API 12 基线走。
- 构建：`bash scripts/build-hap.sh` 多次 `BUILD SUCCESSFUL`（首次 51 s / 行尾回收后 34 s 227 ms / 增量 10 s），`hdc -t 127.0.0.1:5555 install -r entry/build/default/outputs/default/entry-default-unsigned.hap` 每次覆盖安装成功。
- 目标操作：同书同字号打开 `the-metamorphosis` 与《TXT 测试用书》，读页脚分母；再开中英混排自建样本、含图片 EPUB、切「全局双页」各截图；最后老代码重装一次取基线做页码对比。
- 为什么改：本地正文排版原来是**逐字自量**——`ReaderFontRepository.measureTextWidthForPagination()` 按 codePoint 逐个测字形宽再相加，行高、断点、两端对齐全靠自己拼。上游 Android 的排版能力来自 `StaticLayout`（系统原生断行 + 禁则 + 两端对齐），底座就不一样，所以 `docs/parity/TXT-READER.md` B1「中文无避头尾」一直挂着 `未接`，行高与对齐终点也永远差零点几 px。

### 改动

1. **新建 `entry/src/main/ets/reader/ReaderTextLayoutEngine.ets`**（约 370 行）：把一段连续文本交给 `text.ParagraphBuilder` → `layoutSync(widthPx)` → `getLineCount()` / `getLineMetrics(i)`，只取每行的 `startIndex`/`endIndex` 作为断点。`wordBreak: text.WordBreak.BREAK_WORD`、`breakStrategy: text.BreakStrategy.GREEDY`、`locale: 'zh-Hans'`。文件头写明单位口径与 API 12 禁用清单。系统引擎抛异常时退回逐 cluster 自量并打一次 `console.error`。
2. **`entry/src/main/ets/pages/LocalReaderPaginator.ets` 整文件重写**（842→752 行）：对外接口 `LocalReaderLineItem` / `LocalReaderLine` / `LocalReaderPage` 与 `paginate()` 的形参顺序**全部保持原样**，只在末尾加一个可选参 `textStyle`。`addParagraph()` 改成「先把连续 text part 攒成一段交给引擎，遇到图片或段尾再落地」；`appendLine()` 的行高、段距、换行判定、`justifyGap` 公式一字未动。段首缩进（`　　`）保护为 `leadingIndent` item，不参与两端对齐拉伸。
3. **`entry/src/main/ets/pages/ReaderPage.ets`**：`:1859` 与 `:3554` 两个调用点各补一个实参 `this.buildReaderTextLayoutStyle(fontSize)`；新增该方法返回 `{ fontFamilies, fontSizeFp, letterSpacingVp, fontWeight, vpScalePx, fpScalePx }`，口径与 `buildReaderCanvasStyle()` 一致（否则断行与绘制行宽对不上）。
4. **删 `entry/src/main/ets/reader/ChineseLineBreaker.ets`**（117 行）：全仓已无 import，避头尾改由系统断行承担。**（r346 订正：本地断行器已按上游重新移植回来，现为 16,053 B、四模式 NORMAL / PULL_PREVIOUS / REWIND / HANG，主路径见 `entry/src/main/ets/reader/ReaderTextLayoutEngine.ets:209-294`，系统断行退为兜底。本行是 r329 的历史记录，不是当前状态。）**
5. **行尾空格回收**（`ReaderTextLayoutEngine.reclaimTrailingSpaces()`）：`targetSdk 12` 没有 `ParagraphStyle.trailingSpaceOptimized`（since 20），系统 `layoutSync` 会把行尾那一个空格算进行宽，西文因此比上游 `StaticLayout` 少排一个词。修法是在 `breakRanges()` 取完行区间后，逐相邻行对判断「行尾是 `0x20`」，把「空格 + 紧随的一个完整词」整词搬到上一行（条件：搬完的行宽 ≤ `contentWidth`）。

### 页码差异对比（任务书 ≤ 5% 验收项）

做法：`git stash push -u` 收起本次全部改动 → 构建旧实现装设备 → 读页脚分母 → `git stash pop` → 重建新实现 → 同书同字号重读。字号 24、行距/段距为默认值、两版都从全书起点打开。

| 书 | 旧实现 | 新实现 | 差异 |
| --- | --- | --- | --- |
| 《TXT 测试用书》（中文，427 章） | `1/18` | `1/18` | **0%** |
| `the-metamorphosis`（英文，13 章） | `1/17` | `1/17` | **0%** |

第一次对比英文是 `17 → 18`（+5.9%，超线）。根因就是上面第 5 条的行尾空格，补上 `reclaimTrailingSpaces()` 后回到 17。**中文从头到尾没漂**——中文行尾不带空格，`trailingSpaceOptimized` 缺失对 CJK 无影响。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 中文书打开第 3 章第 1 页 | 行首无标点、段首 `　　` 缩进、满行右缘齐平 | 页脚 `1/18 0.5%`；抽查 p1/p2/p3/pend/last/ch3end 六张截图，行首无「，」「。」「？」 | 通过 |
| 中文书翻到章末最后一页 | 末行完整可读、不丢字 | `18/18 0.7%`，末行「内脏器官乃至心跳，在他眼中是完全透明的。」完整 | 通过 |
| 中英混排自建样本（含 `HarmonyOS`/`ParagraphBuilder`/`don't`/`1280×2832`/ISO 时间戳/英文整段） | 英文整词不被劈开、全角标点不与西文粘连、右缘齐平 | 页脚 `1/3 33.3%`，英文单词整词换行，行首无标点 | 通过 |
| 含图片 EPUB（`EPUB 测试用书 B`，每章 `<img>`） | 图片块前后文字完整、不丢字 | 第 1 章第 1 页：独立图片块居中在「澡」标题与「作者的话」之间，下方正文完整，末行 `https://afdian.net/@shade1` 未丢；页脚 `1/17 7.5%` | 通过 |
| 切「全局双页」看中文书 | 左右两栏各自换行、行首无标点、右缘齐平 | 页脚 `1/18 → 16/16 0.5%`（双列页数变少，符合预期）；两栏各约 5 字/行，缩进正确 | 通过 |
| 同书切回「全局单页」 | 恢复单列页数 | 页脚回到 `17/17` | 通过 |

### 双列「稀疏首行」不是缺陷（留证，避免以后误判）

双列截图里段首行看起来「只有 2–3 个字、字距极大」，一度被判成断行偏窄。打印引擎原始行区间后确认是**正确的 CJK 避头尾**：

```
[LAYR] w=486.0 n=10  #0[0,4)□□临走  #1[4,9)前，江琉璃  #2[9,14)的脚步忽然
[LAYR] w=486.0 n=10  #0[0,4)□□“那   #1[4,9)个……你看   #2[9,14)到我铃铛的
```

（`□` 是全角空格 U+3000。）系统把「，」「…」挪到下一行是正确的禁则处理；「缩进 2 格 + 正文 3 格 = 满 5 字格」，只是全角空格不可见才显稀疏。满行基准 `w0=440.9px`（5 字）、`layoutWidthPx=486`（`contentWidthVp 138.9 × vpScalePx 3.5`）、`fontSizePx=88.2`（字号 24 × 1.05 × 3.5），换算口径正确。**不要为了「看起来满」去改 `wordBreak`。**

### 边界与未验

- `useZhLayout`（「使用自定义中文分行」）现在**没有任何实现支撑**：上游本来就只有唯一断行器、开关只进 `PageEstimateConfig.kt:61` 的布局签名；本地断行器现为按上游移植的 `ChineseLineBreaker.ets`，开关仍只参与布局 key、有效果但不改变断行算法，与上游语义一致。**（r346 订正：原句写「自造断行已删」，现断行器已在且是主路径。）**`docs/parity/READER-CONFIG.md` 对应行的「本地无分支」描述需要按此更新。
- 标题块**不走**系统引擎（各段字号按 `fontSizeScale` 缩放、字体族是 `readerTitleFontFamily`，与正文样式不是一套）。`docs/parity/TXT-READER.md` B9「标题与正文共用同一个折行器」保持 `未接`。
- 上游 `ChineseLineBreaker.kt` 额外处理「」「」` 连打这类 `StaticLayout` 不做的情况，本地没有对应实现，极满的行上可能出现两个标点连在行首。B1 仍按「已接但缺这一半」记录。**（r346 订正：该缺口已补齐——本地断行器四模式生效，连打标点与收尾悬挂都按上游处理，B1 不再是「缺这一半」。本条为 r329 的历史记录。）**
- API 12 缺 `includeFontPadding`（since 23）：本次实测 CJK 首行墨迹**没有被 `Paragraph` 裁掉**（每页首行字形完整），因为本地行盒高度由 `lineHeight`（vp）施加、绘制另走 `maxLines:1` 的独立 `Paragraph` 且 `layoutSync` 宽度留了一个字号余量（`ReaderCanvasSurface.ets` 的 `getParagraph()`）。故本轮不需要顶部留白补偿。
- 折页手势拖拽跟手（B4）、fling（B5）、滚动拖拽方向（D2）走的是渲染与手势通道，本次一行未改，状态不变。

## 2026-11-04 N 端 r328 KI-REL4 同名同作者加不进书架

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`node "<DevEco>/tools/hvigor/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=entry@default assembleHap` → `BUILD SUCCESSFUL in 44 s 652 ms`，`hdc install -r` 覆盖安装成功。
- 目标操作：书架右上 ⋮ →「添加本地」→ 系统文件选择器「浏览」→「我的手机」→ 选 `the-m...sis.txt` →「完成」；等待落库后再做一次同样的导入。
- 为什么改：原来 `pages/Index.ets:5602-5617` 按 `format + title + author` 判重，命中就 `discardImportedCopy()` 丢弃本次导入并提示「这本书已在书架中」——于是「同名同作者的另一本书」永远加不进来。而上游判重键是 `bookUrl`（`LocalBook.kt:259` 的 `appDb.bookDao.getBook(bookUrl)`，其中 `bookUrl = FileDoc.fromUri(uri).toString()` 就是源文件路径），命中时走的是**更新**分支（`:280-288`：`deleteBook(book, false)` → `latestChapterTime = 0` → `delByBook(bookUrl)` → `update(book)`），不是拒绝。本地还有一层隐藏前提缺失：正文文件名原来用 `local-${Date.now()}`，每次导入都产生新路径，`bookUrl` 根本不稳定，任何「按文件路径判重」都不可能命中。
- 改动：
  1. `entry/src/main/ets/data/BookRepository.ets:437-443`：`bookId` 由 `local-${Date.now()}` 改为 `local-${md5Encode16(uri)}`，正文路径随源文件稳定（TXT 与 EPUB 都走这个 id）。
  2. `BookRepository.ets` `importTxtFromUri` 拷贝前加 `if (fileIo.accessSync(contentPath)) { fileIo.unlinkSync(contentPath); }`：同一路径重复导入时先删旧副本，否则 `copyFileSync` 目标已存在会失败。
  3. `entry/src/main/ets/pages/Index.ets:5602-5637`：判重键改 `contentPath`（即 `bookUrl`）；命中时用 `BookRepository.copyBook(existing)` 复制原记录，只覆盖 `chapterCount` / `lastChapter` / `tocRule` 并置 `latestChapterTime = 0`，然后 `saveImportedBooks` + `saveChapters`（整本重建目录），提示「这本书之前导入过，已更新《X》的目录」；未命中才走原来的新增路径。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 书架只有 1 本 `the-metamorphosis` 时，添加本地 → 选 `the-m...sis.txt` → 完成 | 新增成功（不再被「已在书架中」挡住），书架 2 本 | `r1.jpeg`：书架出现**两本**同名同作者（`the-metamorphosis` / 本地 TXT / 13 章）的书卡 | 通过 |
| 紧接着再导入**同一个** `the-m...sis.txt` | 不新增第三条记录 | `r2.jpeg`、`r3.jpeg`：书架仍是 **2 本**，没有出现第三本 | 通过 |
| 检查落盘路径（判重键是不是文件路径） | 两条正文文件名一个来自旧时间戳命名、一个来自 `md5(源 uri)` | `hdc shell ls /data/app/el2/100/base/io.legado.harmony/haps/entry/files/books` → `local-00af08b6bceffeab.txt`、`local-1793713951683.txt` | 通过 |

**边界 1（迁移后果）**：第二本书之所以能被加进来，除了判重键变了，还因为**老记录的 bookUrl 是时间戳命名**（`local-1793713951683.txt`），与新键（`local-00af08b6bceffeab.txt`）对不上。换句话说，改动前导入的书不认识新键，同名那本会被当成另一本书再新增一次；改完之后再导入同一文件才会命中更新分支（上表第 2 行验证的就是这一点）。上游因为 `bookUrl` 一直是源文件路径，不存在这个迁移问题。

**边界 2（接回已落地，r341）**：上游 `LocalBook.kt:260-266` 那条「源文件被删后重新导入同名文件 → 把旧记录接到新文件上」由 `data/LocalBookImportPlanner.ets` 的 `planLocalBookImportReuse` 与 `pages/Index.ets` 的 `importOneLocalBook` 落地：删旧 `bookUrl` 的 `chapters` 行、`copyBook` 后换 `contentPath` 与目录字段、`chapterIndex`/`chapterProgress` 归零、`latestChapterTime` 归零触发重解析、按新 `bookUrl` 重算 `id`，分组与阅读记录保留。**与上游的差异**：判据里的「文件名相同」改用 `title`（本地 `originName` 落的是 `local-<md5>.txt`，不是文件名），所以手工改过书名的记录接不回，只能移出后重导。设备实证：删掉 `local-5625ca49a90451ef.txt` 后重启显示「缺正文」，重新导入 `《书名三》前缀 后置.txt` → 书架仍 1 本、角标消失、点击直接读出正文；反向实证：把一本记录手工改名为「手工改名测试」、删正文、再导入原文件名 → 书架新增一条，不接回，与该差异一致。

**多选导入（r341）**：`BookRepository.pickLocalBookUris` 已设 `maxSelectNumber = 500`，`importLocalBooks` 串行导入、部分失败不打断、全部失败才抛。**但本设备（API 26，1280×2832）的系统 `DocumentViewPicker` 单击即完成并直接返回调用方**：picker 底部虽显示「已选 (N)」与「完成」，实测长按、同点慢滑、点条目左上角、点顶栏按钮都进不了多选态，`DocumentSelectOptions` 也没有多选开关（`multiAuthMode`/`multiUriArray` 是批量授权，不是多选 UI）。因此「框选多个文件」只做了代码与确认页的间接验证，未在设备上端到端跑通。

**未验**：EPUB 走同一 `bookId` 规则，本轮只用 TXT 验过。

## 2026-11-04 N 端 r327 KI-REL3 目录打开慢、滑动卡

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`node "<DevEco>/tools/hvigor/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=entry@default assembleHap` 两次 `BUILD SUCCESSFUL`（50 s 992 ms / 2 s 74 ms 复核），`hdc install -r` 覆盖安装成功。
- 目标操作：阅读页底栏「目录」进目录页；连续上滑三屏；点排序图标切倒序；搜索框输入 `3`；点字数图标关/开字数。
- 为什么改：目录页原来做三件上游不做的事——`aboutToAppear()` 一进来就 `loadChapterWordCounts()` 用 `BookRepository.forEachChapter()` **逐章读正文**再 `content.length`（代码注释自认「1378 章的书要 6 秒以上，直接把界面线程卡死」）；列表是 `ForEach` 一次性建出全部 `ListItem`；`getChapters()` 在 `build()` 里被调两次、吸顶判定与滚动定位里各调一次，每次都遍历全表跑标题替换正则与 `toLowerCase()`。上游三处都不是这样：字数是切章时写进 `BookChapter.wordCount` 的预存字段（`TextFile.kt:317-325`，读取点 `TocViewModel.kt:628-633`），列表是 `LazyColumn` + 逐项 `item(key=)`（`TocScreen.kt:763`/`:769`/`:797`），派生值是 `uiState` 的 `filterData`、输入不变不重算（`TocViewModel.kt:586-594`）。
- 改动（`entry/src/main/ets/pages/CatalogPage.ets`）：
  1. `CatalogChapter` 加 `wordCount: string`，派生目录行时直接取 `row.wordCount ?? ''`。
  2. 新增 `class CatalogChapterDataSource implements IDataSource`（`totalCount` / `getData` / `registerDataChangeListener` / `unregisterDataChangeListener` / `setItems` → `onDataReloaded()`）。
  3. `@State chapterView: CatalogChapter[]` 缓存派生结果；`getChapters()` 改名 `rebuildChapterView()`，只在输入变化时调；`setChapterView()` 同时写 `chapterView` 与数据源。
  4. `@Watch('onChapterViewInputChanged')` 挂在 `query` / `ascending` / `useTitleReplacement` / `collapsedVolumes` 上。
  5. `List` 内 `ForEach(this.getChapters(), ...)` 换 `LazyForEach(this.chapterDataSource, ...)`，key 改 `chapter.index`。
  6. 删除 `loadChapterWordCounts()` / `loadChapterWordCountsAfterRows()` / `wordCountsLoading` / `wordCountGeneration` / `formatWordCount()`；`aboutToAppear()` 只 `loadChapterRows()`；`toggleShowWordCount()` 只改开关。
  7. 状态行由 `Text(this.wordCountsLoading ? '正在统计章节字数' : ...)` 改成 `Text(this.ascending ? '正序' : '倒序')`。
  8. 章节行字数由 `this.chapterWordCounts.has(index)` 改成 `chapter.wordCount.length > 0`。
  9. `reverseTocHierarchy()` 新增：按卷分组、卷标题先入结果、组内章节倒排（等价上游 `TocHierarchy.kt:56-86` 的 `asReversed()`）。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 阅读页点底栏「目录」进目录页 | 列表与字数同帧出现，不再有「正在统计章节字数」 | `m12.jpeg`（点击后 1 秒）：13 行全部带字数（`9329字` `8878字` `9993字` `1.3万字`…），状态行只有「正序共 13 章」 | 通过 |
| 目录内连续上滑三屏 | 行内容与字数正确、无白块 | `m13.jpeg`：滚到第 5~12 章，每行都带字数，无空白行 | 通过 |
| 点排序图标切倒序 | 整表立即反转、状态行变「倒序」 | `m14.jpeg`：状态行「倒序共 13 章」，顺序变 第9→第8→第7…（滚动位置保留） | 通过 |
| 搜索框输入 `3` | 只剩命中项、出现清除按钮 | `m16.jpeg`：只剩「第3章(1) 9993字」，搜索框内是 `3`，右侧出现 × | 通过 |
| 点 × 清搜索 | 恢复全部 13 章 | `m17.jpeg`：回到「正序共 13 章」，首行「第1章(1)」 | 通过 |
| 点字数图标关字数 | 行内字数消失、无重新统计 | `m17.jpeg`：第1章行只剩标题与定位图标，没有字数，状态行仍是「正序共 13 章」 | 通过 |
| 再点开字数 | 字数立即回来，不再等统计 | `m18.jpeg`：`9329字` 立刻出现在第1章行 | 通过 |

**边界**：测试书 `the-metamorphosis` 只有 13 章且**没有分卷**，所以「1378 章书打开目录快多少」这个量级差异没有量化证据，只有机制证据（打开目录时不再调用 `forEachChapter`，全文没有「正在统计章节字数」这个状态可显示）；反序的「卷标题排在子章之前」也只有代码依据，屏幕上看不到（对照表 C5 该行因此维持 `未接`）。

**未验**：分卷书的倒序形态；1000 章以上长目录的滚动帧率；多选次级菜单（本轮未动）。

## 2026-11-04 N 端 r326 KI-REL2 标题与正文分离

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`node "<DevEco>/tools/hvigor/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=entry@default assembleHap` 两次 `BUILD SUCCESSFUL`（33 s 706 ms / 增量重编），`hdc install -r` 覆盖安装成功。
- 目标操作：分页模式打开第 1 章第 1 页；切「翻页动画 = 滚动」上滑一屏；把「图片样式」改成「单页」再看第 1 章第 1 页。
- 为什么改：章标题原来画在 `Canvas` 之外的 ArkUI `@Builder ReaderTitleSegments()` 里，正文画布只是按 `measureTitleReservedLines()` 算出的行数**让出位置**。上游标题是块流里带 `isTitle` 标记的普通文本块（`ReaderChapterSource.kt:8-14`、`ReaderPaginator.kt:411`/`:425-430`），与正文共用同一个 `y` 游标与同一条换页判定。两套引擎的直接后果就是「标题与正文分离」：滚动模式标题不参与滚动栈平移（滚走的是正文），单图模式的断页条件也与上游不同（本地少了「本章有正文」）。
- 改动（`entry/src/main/ets/pages/LocalReaderPaginator.ets` / `entry/src/main/ets/reader/ReaderCanvasSurface.ets` / `entry/src/main/ets/pages/ReaderPage.ets`）：
  1. `LocalReaderPaginator` 新增 `LocalReaderTitleSegment` / `LocalReaderTitleBlock` 两个导出接口；`LocalReaderLine` 加 `titleAlign` / `titleLine`，`LocalReaderLineItem` 加 `titleFontScale`，`LocalReaderPage` 加 `centerVertical`。
  2. `paginate()` 与 `countPagesIncrementally()` 各加第 15 参 `titleBlock`；新增 `addTitleBlock()` 把标题段逐 cluster 折成真实 line，走同一个 `appendLine` / `advanceColumn` / `flushPage`；`pageBreakAfter` 为真时标题段排完立即 `flushPage()`。
  3. `paginate()` 收尾：`centerVertical` 且首页全是标题行时给 `pages[0].centerVertical = true`。
  4. `ReaderCanvasSurface` 新增 `ReaderCanvasTitleStyle` 与 `ReaderCanvasDrawRequest.titleStyle`；新增 `titleParagraphStyle()` / `itemTextStyle()` / `itemStyleRanges()` / `pageCenterOffset()`；`layoutPage()` 按 `line.titleAlign === 1` 把行折进 `box.left` 居中、按 `centerOffset` 整页下移；5 处 `getParagraph()` 全部改走 `itemTextStyle` / `itemStyleRanges`；`drawLineUnderline()` 对标题行直接 return。
  5. `ReaderPage.buildReaderTitleBlock()` 新增：算每段 `lineHeightVp` 与 `spacingAfter`，三个派生条件逐条对齐上游 —— `centered: titleMode === 1 || isVolume || !hasBody || singleImage`、`pageBreakAfter: singleImage && hasBody`、`centerVertical: !hasBody || singleImage`（`LegacyReaderChapterPaginator.kt:291`、`:326`、`:321-325`）。
  6. `rebuildReaderPages()` 与全文分页估算都改为传 `titleBlock`，`paginate` 的第 11 参（原首列预留行数）固定传 `0`；删掉 `titlePageInserted` 与往页表 push `titleOnly` 页。
  7. `rebuildReaderPages()` 定位页：`targetPosition <= 0` 时直接取 `pageIndex = 0`（标题页与正文首页 `startPosition` 都是 0，原来的「取最后一个 ≤ target」会跳过标题页）。
  8. `build()` 画布分支删掉画布外的 `ReaderTitleSegments` 两段（`titleOnly` 页 / `currentPageIndex === 0`）；`syncReaderCanvasBodyHeight()` 删掉首页不采信画布高度那条。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 分页模式（覆盖）+ 默认图片样式，第 1 章第 1 页 | 标题与正文首行同屏连排，中间无整屏空白 | `k21.jpeg` / `k62.jpeg`：顶部「第1章(1)」，紧接「One morning, when Gregor Samsa woke from troubled dreams…」，底栏 `1/17 0.5%` | 通过 |
| 同上，翻几页再翻回章首 | 不出现纯标题页 | `k29.jpeg` / `k35.jpeg` 均为正文页，页数 17 | 通过 |
| 翻页动画改「滚动」，第 1 章第 1 页上滑 | 标题跟着正文一起上移、被裁掉上半截 | `k30.jpeg` / `k32.jpeg` / `k33.jpeg` / `k34.jpeg`：「第1章(1)」被裁掉上半截、正文继续上移 | 通过 |
| 图片样式改「单页」，第 1 章第 1 页 | 纯标题页，标题水平+垂直居中 | `k53.jpeg`：「第1章(1)」在屏幕正中，正文不在这一页，底栏 `1/18 0.4%` | 通过 |
| 同上，杀进程重启后重进 | 仍从 0% 落在标题页 | `k57.jpeg`：`1/18 0.4%`，标题页 | 通过 |
| 单图模式下翻到第 2 页 | 是正文、不再重复标题 | `k44.jpeg` / `k47.jpeg`：`2/18 0.5%`，正文首行「One morning, when…」 | 通过 |

运行期日志（验证时临时加的 `console.info('[KI-REL2] ...')`，验证后已删除并重新构建）：`pages=18 p0lines=1 p0title=true style=SINGLE pageBreakAfter=true` —— 18 页 = 1 张标题页 + 17 张正文页，标题页由分页器的 `pageBreakAfter` 产出而不是页表外插。

**边界**：标题折行仍是逐 cluster 硬切、不走正文的 `findWordBreakIndex()` 按词断行，所以「标题与正文共用折行器」这行仍判 `未接`（对照表 B9 第 252 行）；副标题行距用 `measureLineHeight` 的行高而非上游的 `fontBounds.heightPx` 实测字框，肉眼不可辨但口径略有差异。单图模式 + 滚动动画这个组合下 `centerVertical` 的位移没有计入页 extent，标题页与正文页会在滚动栈里重叠——本轮未处理（KI-REL2 的目标是分页模式连排 + 单图模式标题独占页，两者都已成立）。

**未验**：空正文的纯图片章（`hasBody === false`）在单图模式下不插标题页这一支只有代码依据，没有真设备用例；分卷章的 `isVolume` 居中、`titleMode = 1` 居中也未单独走一遍。

## 2026-11-04 N 端 r325 KI-REL1 滚动阅读跳章闪烁

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`node "<DevEco>/tools/hvigor/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=entry@default assembleHap` 两次 `BUILD SUCCESSFUL`（49 s 740 ms / 43 s 837 ms），`hdc install -r` 覆盖安装成功。
- 目标操作：翻页模式翻到章末再翻一页；切滚动模式滚到章末继续滚；两向各做一次。
- 为什么改：换章时 `onReaderContentChanged()` 先清空 `localReaderPages` 再整章重排，重排期间画布没有当前页 → 整屏空白，即「跳章闪烁」。上游靠「换章先发布已有页、再补新页」保证画布任何时刻都有 `pages.current`（`ReadBookController.kt:2949-2965`）。
- 改动（`entry/src/main/ets/pages/ReaderPage.ets`）：
  1. `:470-478` 新增 `chapterHandoffPending` / `chapterHandoffUpward` / `chapterHandoffBookId` 三个私有字段。
  2. `onReaderContentChanged()` `:1560-1580`：删掉 `scrollOffset = 0` / `currentPageIndex = 0` / `localReaderPages = []`；改为记录换章方向并置交接标记；换书（`book.id` 变了）时仍清空。
  3. `rebuildReaderPages()` `:1772`：提前返回分支里清空页表改为 `if (!this.chapterHandoffPending)`。
  4. `rebuildReaderPages()` `:1888-1898`：向上翻章时从尾到头取最后一个非 `titleOnly` 页；`isChapterHandoff` 时 `scrollOffset = 0`。
  5. `appendBoundaryPlaceholders()` `:4698`：加 `if (window.current !== undefined) { return; }`。
  6. `PanGesture.onActionUpdate` `:6000-6015`：改用 `applyReaderScrollDelta` 的返回值触发换章，加 `scrollDragBoundaryTurned` 防连跳；`onActionStart` 复位该标记。
  7. `onBookChanged()` `:1486-1491`：换书作废交接标记。

### 设备验收

| 操作 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 分页模式：第 2 章末 `16/16 15.4%` 点下一页 | 换章瞬间屏幕上仍有正文 | 点击后立即截图 `s6.jpeg` = 仍是第 2 章末页正文（「It was only a minor discourtesy…」），无空白、无整屏「加载数据中…」 | 通过 |
| 同上，2 秒后 | 第 3 章第 1 页 | `s7.jpeg` = 标题「第3章(1)」+ 正文，底栏 `1/18 15.8%`，出现「返回原阅读位置 / 关闭」提示条 | 通过 |
| 分页模式：第 3 章第 1 页点左侧 | 落到上一章末页 | `16/16 15.4%`（第 2 章末页），验证「向上翻章落章末」 | 通过 |
| 滚动模式：慢速拖到章末 `16/17` 后继续拖 | 换到下一章且有正文 | 落到第 2 章 `1/16 7.7%`，标题「第2章(1)」+ 正文正常（`r9.json` / `r10.jpeg`） | 通过 |
| 滚动模式：第 2 章第 1 页反向拖 | 回到上一章末页 | `16/17 7.0%`（第 1 章末页，`r13.json`） | 通过 |
| 滚动模式：章内连续滑动（第 3 章 15/17 → 16/17） | 每帧都有正文 | `n4.jpeg`（15/17）/ `n5.jpeg`（16/17）连续两帧均正常正文 | 通过 |

**边界**：跨章后滚动偏移仍归零（新章从页顶开始），上游是延续余量——这条没做，对照表 B8 第 229 行仍判 `未接`。另外「占位页装进页窗口」这个上游形态本地也没有（本地是「有页就画页」），B8 第 227 行同样判 `未接`。

**未验**：EPUB 格式、带图章节、章末不足一屏（`hitBoundary` 钳回）的跨章表现；向上翻章在滚动模式下的偏移落点。

## 2026-11-03 N 端 r322 阅读设置默认值对齐上游「无数据」层（readConfig.json[0]）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26，1280×2832，Density 3.5），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` 两次 `BUILD SUCCESSFUL`（`1 min 75 ms` / `12 s 626 ms`），`hdc install -r` 覆盖安装成功，产物 `entry/build/default/outputs/default/entry-default-unsigned.hap` 12012594 字节，`find entry/src/main/ets -name '*.ets' -newer <hap>` 为空。

### 为什么改这一批

上游有两层互不相同的默认值，本地此前对齐错了层：

- **A 构造默认**：`help/config/ReadBookConfig.kt` 的 `data class Config(` 字段初始值（`bgStr = "#EEEEEE"`、`textColor = "#3E3D3B"`、`textSize = 20`、`paddingLeft = 16`、`paragraphSpacing = 2`、`textBold = 500`）。
- **B 运行时无数据**：`assets/defaultData/readConfig.json` 第 0 份「微信读书」预设。

新装用户看到的是 **B**，证据链：`ReadBookConfig.kt:50` `var durConfig get() = configStore.configAt(styleSelect)` → `ReadBookConfig.kt:98` `val styleSelect get() = ... readStyleSelect` → `domain/model/settings/ReadSettings.kt:65` `val readStyleSelect: Int = 0` → `data/repository/ReadStyleRepository.kt:38-49`（配置文件不存在 → `return DefaultData.readConfigs`）→ `help/DefaultData.kt:55-62`（读 `assets/defaultData/${ReadBookConfig.configFileName}`）。A 那套只在样式列表不足 5 份时兜底（`data/repository/ReadStyleConfigStore.kt:49-50`）。

### 逐项改动与上游依据

本地主体是 `entry/src/main/ets/data/ReaderSettingsRepository.ets`：`static async load()` 里的 `const defaults: ReaderSettingsSnapshot = {`，以及 `DEFAULT_READER_PADDING_SETTINGS`（:126）、`DEFAULT_READER_INFO_SETTINGS`（:602）。「上游依据」列若无特别说明，均指 `legado-with-MD3/app/src/main/assets/defaultData/readConfig.json` 的 `[0]`。

| 项 | 本地字段（行号） | 改前值 | 改后值 | 上游依据 |
| --- | --- | --- | --- | --- |
| 字号 | `fontSize`（:809） | 20 | 24 | `readConfig.json[0].textSize` |
| 行距 | `lineSpacing`（:811） | 12 | 10 | `lineSpacingExtra` |
| 字间距 | `letterSpacing`（:812） | 0.1 | 0 | `letterSpacing` |
| 段距 | `paragraphSpacing`（:810） | 2 | 6 | `paragraphSpacing` |
| 字重 | `textBold`（:818） | 500 | 0 | `textBold`（上游 0=常规 → `resolveWeight` 给 400，见 `feature/reader/legacy/LegacyReaderPaginationStyleFactory.kt:113-118`） |
| 正文日间色 | `textColor`（:958） | `#38383B` | `#ff0b0b0b` | `textColor` |
| 正文夜间色 | `textColorNight`（:959） | `#D8D8DC` | `#ADADAD` | `textColorNight` |
| 日间背景 | `bgStr`（:964） | `''` | `#ffc0edc6` | `bgStr` |
| 夜间背景 | `bgStrNight`（:965） | `''` | `#000000` | `bgStrNight` |
| 样式下标 | `paperIndex`（:836） | 2 | 0 | 上游 `readStyleSelect` 默认 0（`ReadSettings.kt:65`） |
| 日间样式下标 | `dayPaperIndex`（:837） | 0 | 0（不变） | 同上 |
| 夜间样式下标 | `nightPaperIndex`（:838） | 0 | 0（不变） | 同上 |
| 上边距 | `paddingTop`（:127） | 6 | 5 | `paddingTop` |
| 下边距 | `paddingBottom`（:127） | 6 | 4 | `paddingBottom` |
| 左边距 | `paddingLeft`（:127） | 16 | 22 | `paddingLeft` |
| 右边距 | `paddingRight`（:127） | 16 | 22 | `paddingRight` |
| 页眉上内边距 | `headerPaddingTop`（:128） | 0 | 10 | `headerPaddingTop` |
| 页眉下内边距 | `headerPaddingBottom`（:128） | 0 | 0（不变） | `headerPaddingBottom` = 0 |
| 页眉左内边距 | `headerPaddingLeft`（:128） | 16 | 19 | `headerPaddingLeft` |
| 页眉右内边距 | `headerPaddingRight`（:128） | 16 | 16（不变） | `headerPaddingRight` = 16 |
| 页脚上内边距 | `footerPaddingTop`（:129） | 6 | 0 | `footerPaddingTop` |
| 页脚下内边距 | `footerPaddingBottom`（:129） | 6 | 10 | `footerPaddingBottom` |
| 页脚左内边距 | `footerPaddingLeft`（:129） | 16 | 13 | `footerPaddingLeft` |
| 页脚右内边距 | `footerPaddingRight`（:129） | 16 | 17 | `footerPaddingRight` |
| 页眉左栏 | `tipHeaderLeft`（:607） | 2（时间） | 1（章名） | `tipHeaderLeft` = `ReadTipType.tipChapterTitle`（`constant/ReadTipType.kt`） |
| 页眉中栏 | `tipHeaderMiddle`（:608） | 0 | 0（不变） | `tipHeaderMiddle` = `tipNone` |
| 页眉右栏 | `tipHeaderRight`（:609） | 3（电量） | 2（时间） | `tipHeaderRight` = `tipTime` |
| 页脚左栏 | `tipFooterLeft`（:610） | 1（章名） | 7（书名） | `tipFooterLeft` = `tipBookName` |
| 页脚中栏 | `tipFooterMiddle`（:611） | 0 | 0（不变） | `tipFooterMiddle` = `tipNone` |
| 页脚右栏 | `tipFooterRight`（:612） | 6 | 6（不变） | `tipFooterRight` = `tipPageAndTotal` |
| 页眉分割线 | `showHeaderLine`（:605） | `false` | `true` | `showHeaderLine` = true |
| 页脚分割线 | `showFooterLine`（:606） | `true` | `true`（不变） | `showFooterLine` = true |

`textBold = 0` 的本地等价实现：`entry/src/main/ets/pages/ReaderPage.ets:3674-3679` `private getReaderFontWeight(): number { if (this.textBold === 0) { return 400; } if (this.textBold === 1) { return 900; } if (this.textBold === 2) { return 300; } return Math.max(100, Math.min(900, this.textBold)); }`，与上游 `resolveWeight` 同口径。

### 背景色模型：bgStr 与 paperIndex 一起改

本地原先是「`bgStr` 空串 + `paperIndex` 兜底六个内置方案」，上游是「`bgStr` 本身就是颜色值」。`entry/src/main/ets/pages/Index.ets:5706` `private getPaperColor(): string` 的优先级是 `if (customType === 0 && custom.length > 0) { return custom; }` 再回落 `backgroundStyles[paperIndex]`，与上游 `ui/book/read/sheet/BgTextConfigSheet.kt:74-80`（`val dayBgColor = if (styleConfig.bgType == 0) { runCatching { styleConfig.bgStr.toColorInt() }...`、`val dayBgImage = if (styleConfig.bgType != 0) styleConfig.bgStr else null`）同语义，因此两项一起改。

- `READER_BACKGROUND_STYLES[0].dayColor` 由 `'#FFC0EDC6'` 统一写成小写 `'#ffc0edc6'`（:759），与上游等价、避免后续比对误报。调色板选中态比较是 `toUpperCase()`（`ReaderSettingsPage.ets:3712`），大小写不敏感，不受影响。
- `READER_STYLE_PRESET_COUNT = 5`（:745）与上游 `READ_STYLE_PRESET_COUNT = 5` 一致；`READER_BACKGROUND_STYLES` 6 条（:757-764）与 `readConfig.json` 6 条对齐。两者都不动。

### 顺带修掉的新装缺陷：paperIndex 被迁移表推到 1

清数据全新安装后 `legado_reader_settings` 落盘 `paperIndex = 1`、`dayPaperIndex = 1`、`nightPaperIndex = 1`，默认样式不是第 0 份「微信读书」。根因是 `ReaderSettingsRepository.ets:1026` 的 `store.get('paperIndex', defaults.paperIndex)` 分不清「从没存过」与「存过 0」，随后 `const initialPaperIndex = styleVersion >= 1 ? storedPaperIndex : ReaderSettingsRepository.migrateLegacyPaperIndex(storedPaperIndex);` 在首启（`paperStyleVersion` 缺失 → `styleVersion = 0`）时把 0 按旧索引表（`:1801-1806` `if (index === 0) { return 1; }`）映射成 1。

修法：读取处加 `const hasStoredPaperIndex = await store.has('paperIndex');`（:1029），判断改成 `const initialPaperIndex = styleVersion >= 1 || !hasStoredPaperIndex ? storedPaperIndex : ReaderSettingsRepository.migrateLegacyPaperIndex(storedPaperIndex);`（:1259）。修后清数据重装，落盘 `paperIndex 0 / dayPaperIndex 0 / nightPaperIndex 0 / paperStyleVersion 1`，阅读界面「全局」页背景行高亮的是「微信读书」。

### 旧观感注释与兜底同步删改

| 文件 | 位置 | 改动 |
| --- | --- | --- |
| `entry/src/main/ets/data/ReaderSettingsRepository.ets` | :956-957 | 删「默认值与 ReaderPage 原本硬编码的 #38383B / #D8D8DC 一致，保持旧观感不变。」，换成「正文颜色取上游无数据层的 readConfig.json[0]」 |
| `entry/src/main/ets/pages/Index.ets` | :457-458 | `readerTextColor` `#38383B` → `#ff0b0b0b`、`readerTextColorNight` `#D8D8DC` → `#ADADAD` |
| `entry/src/main/ets/pages/ReaderPage.ets` | :5463-5467 | `getReadingTextColor()` 空串兜底 `'#D8D8DC' : '#38383B'` → `'#ADADAD' : '#ff0b0b0b'` |
| `entry/src/main/ets/pages/ReaderSettingsPage.ets` | :179-180 | `@Prop textColor` / `textColorNight` 同上改新值 |

`entry/src/main/ets/pages/ReaderSettingsPage.ets:36` 的 `READER_TITLE_COLORS` 保留 `'#38383B'` 与 `'#D8D8DC'`——那是标题调色板的可选项，不是默认值，不动。grep `38383B|D8D8DC` 在 `entry/src/main/ets` 下现在只剩这一处。

### 页面声明默认值一并改（不是离题）

设置装载完成前会先渲染一帧，`@State`/`@Prop` 的声明默认值就是那一帧的生效值，所以同步改了：

| 文件 | 项 | 改前 | 改后 |
| --- | --- | --- | --- |
| `entry/src/main/ets/pages/Index.ets:224-227` / `:233` | `readerFontSize` / `readerParagraphSpacing` / `readerLineSpacing` / `readerLetterSpacing` / `readerTextBold` | 20 / 2 / 12 / 0.1 / 500 | 24 / 6 / 10 / 0 / 0 |
| `entry/src/main/ets/pages/Index.ets:467-468` | `readerBgStr` / `readerBgStrNight` | `''` / `''` | `#ffc0edc6` / `#000000` |
| `entry/src/main/ets/pages/ReaderPage.ets:170-173` / `:179` | `fontSize` / `paragraphSpacing` / `lineSpacing` / `letterSpacing` / `textBold` | 19 / 2 / 12 / 0.1 / 500 | 24 / 6 / 10 / 0 / 0 |
| `entry/src/main/ets/pages/ReaderSettingsPage.ets:90-93` / `:99` / `:132` | 同上五项 + `paperIndex` | 19 / 2 / 12 / 0.1 / 500 / 2 | 24 / 6 / 10 / 0 / 0 / 0 |
| `entry/src/main/ets/pages/ReaderSettingsPage.ets:189-190` | `bgStr` / `bgStrNight` | `''` / `''` | `#ffc0edc6` / `#000000` |

传递链已核：`entry/src/main/ets/pages/Index.ets:6752` 的 `ReaderPage({...})` 显式传 `fontSize`/`paragraphSpacing`/`lineSpacing`/`letterSpacing`/`textBold`；`ReaderSettingsPage` 在 `Index.ets` 的 4 处实例化（:7043 / :7808 / :8173 / :8470）都显式传 `fontSize` 与 `paperIndex`，:7238 / :8003 / :8363 / :8660 传 `bgStr` / `bgType`；padding 与 info 两块在 `Index.ets:310`、`:508`、`ReaderPage.ets:383-384`、`ReaderSettingsPage.ets:317-319` 都直接引用仓储常量，改常量即全站跟随。

### 设备验收

**前置：必须清应用数据。** 改 `defaults` 不影响老用户已落盘值——preferences 里已有的键原样保留。清数据前后从备份 `<workspace>tmp3\clean-verify-backup\preferences\legado_reader_settings` 提取的「改前基线」是：`paragraphSpacing 2`、`lineSpacingExtra 12`、`letterSpacing 0.1`、`textBold 500`、`textColor #38383B`、`textColorNight #D8D8DC`、`paperIndex 5`、`paddingLeft 16`、`paddingRight 16`、`tipHeaderLeft 2`、`tipHeaderRight 13`、`tipFooterLeft 1`、`showHeaderLine false`。不清数据会一直看到这套旧值，误以为改动没生效。

操作序列：`bm clean -n io.legado.harmony -d` → `hdc install -r entry-default-unsigned.hap` → `aa start -a EntryAbility -b io.legado.harmony` → onboarding 四步（用户协议 / 备份与恢复 / 书籍文件夹 / 主题样式）→ 书架「⋮ → 添加本地」导入 `the-metamorphosis.txt` → 点书卡进阅读页。

| 观感 | 预期 | 实测证据 | 结论 |
| --- | --- | --- | --- |
| 背景淡绿 | `#ffc0edc6` | 截图 `v6.jpeg` 采样 5 点（`(640,300)` / `(640,1400)` / `(50,700)` / `(1270,700)` / `(640,2400)`）全为 RGB `(192,237,198)` = `#c0edc6`（去 alpha）。证明 `bgStr` 非空且 `bgType=0` 时优先于 `paperIndex` | 通过 |
| 字号明显大于改前 | 24 | 同章由改前的 `1/17 0.5%` 变 `1/18 0.4%`（同章页数增加），`第1章(1)` 标题与正文均显著放大；阅读界面「全局」页字号显示 24 | 通过 |
| 左右留白更宽 | `paddingLeft/Right = 22` | 正文左沿众数 x=83、右沿众数 x=1183（屏宽 1280）。22vp × 3.5 = 77px，加字形侧留白即 83；改前 16vp = 56px | 通过 |
| 行距 | `lineSpacingExtra = 10` | 正文 20 个行段的行间距 pitches `[95,112,101,109,104,104,103,105,104,104]`，众数 104px。本地 `entry/src/main/ets/pages/ReaderPage.ets:1742-1743` `lineHeight = Math.max(1, baseLineHeight * this.lineSpacing / 10)`；改前 `lineSpacing = 12` 时应约 125px | 通过 |
| 正文颜色 | `#ff0b0b0b` | 字形最暗像素落在 `(0,4,0)`–`(0,12,0)` 区间（近黑；`#0B0B0B` = 11，采样抖动来自抗锯齿与 JPEG 压缩） | 通过 |
| 页脚左书名 / 右页码 | `tipFooterLeft = 7` / `tipFooterRight = 6` | 页脚左下 `the-metamorphosis`（bounds `[45,2619][426,2668]`）、右下 `1/18 0.4%`（bounds `[1020,2619][1221,2668]`），页脚下沿另有一条横贯分割线（`showFooterLine = true`） | 通过 |
| 页眉左章名 / 右时间 | `tipHeaderLeft = 1` / `tipHeaderRight = 2` | `headerMode = 0` 下不可见，单独取证见下 | 通过（需 headerMode=1 才可见） |
| 页眉分割线 | `showHeaderLine = true` | 同上 | 通过（同上） |

**`headerMode = 0` 下的页眉观测限制（重要）**：本地 `entry/src/main/ets/pages/ReaderPage.ets:5482-5485` `private isReaderHeaderVisible(): boolean { // HOS 目前保留系统状态栏；Android 模式0在状态栏显示时隐藏页眉。 return this.infoSettings.headerMode === 1; }`。上游 `feature/reader/legacy/LegacyReaderPageDecorationFactory.kt:333-338` 是 `private fun headerVisible(): Boolean = when (ReadBookConfig.headerMode) { 1 -> true; 2 -> false; else -> ReadBookConfig.hideStatusBar }`，而 `domain/model/settings/ReadSettings.kt:9` `val hideStatusBar: Boolean = false`、本地 `ReaderSettingsRepository.ets:861` `hideStatusBar: false` 也一致——上游在 `headerMode = 0` + `hideStatusBar = false` 时同样**不显示页眉**，本地 `=== 1` 是等价实现，不是缺陷。新装默认值下页眉本来就不出现。

为验证 `showHeaderLine` / `tipHeaderLeft` / `tipHeaderRight` 三项确实生效，单独把页眉模式临时改成「显示」取证：阅读界面 → 信息 → 页眉行右侧下拉 → 选「显示」→ 重开书，截图 `hdr_day2.jpeg`：页眉左侧 `第1章(1)`（x 起 64）、右侧 `22:00`（x 止 1223），页眉分割线横贯 y=258–261、跨 x=64–1223，页眉文字 y=200–247。三项全部生效。取证后已改回「状态栏显示时隐藏」。

信息面板逐项复核（截图 `v7.jpeg` 页眉页、`v9.jpeg` 页脚页）：页眉「状态栏显示时隐藏 / 左：标题 / 中：无 / 右：时间 / 显示分割线 开」，页脚「显示 / 左：书名 / 中：无 / 右：页数及进度 / 显示分割线 开」，与 `readConfig.json[0]` 的 `headerMode 0 / tipHeaderLeft 1 / tipHeaderMiddle 0 / tipHeaderRight 2 / footerMode 0 / tipFooterLeft 7 / tipFooterMiddle 0 / tipFooterRight 6 / showHeaderLine true / showFooterLine true` 逐项一致。

落盘复核（`<workspace>tmp3\p6\prefs\legado_reader_settings`）：`readerNightMode false`、`headerMode 0.000000`、`footerMode 0.000000`、`paperIndex 0.000000`、`fontSize 24.000000`、`bgStr #ffc0edc6`、`bgStrNight #000000`、`textColor #FF0B0B0B`、`textColorNight #ADADAD`、`showHeaderLine true`、`tipHeaderLeft 1`、`tipHeaderRight 2`、`tipFooterLeft 7`、`tipFooterRight 6`。颜色落盘成大写是 `normalizeHexColor`（`ReaderSettingsRepository.ets:1851` / `:1862` 用 `value.trim().toUpperCase()`）的既定行为，与上游小写写法等价。

**未验**：夜间分支（`bgStrNight #000000` / `textColorNight #ADADAD`）只在深色截图 `v1.jpeg` 里目视确认过黑底灰字，未做像素采样；`paddingTop 5` / `paddingBottom 4` / `headerPadding*` / `footerPadding*` 只通过页眉页脚面板数值与版面留白间接确认，未与上游成对截图做像素差；`textBold 0` 的 400 字重未与上游同字号截图比对笔画粗细。

**复原**：取证期间临时改过的 `headerMode` 回 `0.000000`、`readerNightMode` 回 `false`（已复核）。

### 另两块设置的盘点结论（本轮不改）

- **书架**：`entry/src/main/ets/model/BookshelfLayout.ets:69` 的 `DEFAULT_BOOKSHELF_LAYOUT` 13 个字段逐项等于上游 `domain/model/settings/BookshelfSettings.kt` 的构造默认值，这块没问题。但上游该 data class 有 **51 个字段**（本地 `docs/parity/BOOKSHELF.md:161` 记的也是 51），另外 38 项散落在各页面 `@State` 与仓储之外，**没有集中默认值来源**：其中 10 项（`showUnread` / `showUnreadNew` / `showBookCount` / `showLastUpdateTime` / `showBookIntro` / `showWaitUpCount` / `showBookshelfFastScroller` / `bookshelfLayoutModeLandscape` / `autoRefreshBook` / `saveTabPosition`）在 `entry/src/main/ets` 下零命中，另 28 项只出现在 `data/BackupRepository.ets:424`-`:438` 的备份键白名单里（备份会带走、本地没有对应界面与默认值）。本轮只记录这条事实，不逐个去改。
- **封面**：`entry/src/main/ets/data/CoverSettingsRepository.ets:51` 的 `DEFAULT_COVER_SETTINGS` 12 个字段逐项等于上游 `domain/model/settings/CoverSettings.kt`，这块没问题。上游另有 6 项（`loadOnlyOnWifi` / `useDefaultCover` / `restrictCoverRatio` / `exploreFilterState` / `defaultCover` / `defaultCoverDark`）本地未声明，属未接，不在本轮。

### 提交

`git diff` 只挑本会话的 4 个源码文件（`ReaderSettingsRepository.ets`、`Index.ets`、`ReaderPage.ets`、`ReaderSettingsPage.ets`）加两份文档，没有 `git add -A`。

## 2026-11-02 Android 阅读界面基准包核对（纯取证，无代码改动）

**这批证据的用途**：与 HarmonyOS 端做**私下视觉对照**，补上「上游界面到底长什么样」这一层。此前 `PARITY-RULES.md` 第四节写的「与上游成对核实」有两种形态，实际只能用形态二（按源码参数逐项核对），因为本机无 Android 运行时、上游截图存量仅 43 张且阅读相关只有 7 张。本包把形态一（成对截图）解锁了。

**包与校验**

| 项 | 值 |
| --- | --- |
| 来源 | E 端采集，`测试/android-reader-baseline-2026-11-02.zip`，44,437,409 字节 |
| ZIP SHA-256 | `D27B12B66F00E21A26C4A90B1D39F3B9DA4A780157C63009D151EBA9D29AD82D`（与移交声明一致） |
| 包内校验 | `SHA256SUMS.txt` 共 71 条，**全部 OK**。注意该文件是 CRLF 行尾，直接 `sha256sum -c` 会因文件名带 `\r` 报「No such file」，须先 `tr -d '\r'` |
| 解包位置 | `<workspace>project-resources\legado-with-MD3\screenshots\android\reader-baseline-2026-11-02\`（仓库外，不入库） |
| 内容 | 62 张 PNG、6 段 H.264 MP4、3 个 fixtures（合成 TXT / EPUB / 插图源） |
| 采集基线 | Android 源码 `67970a10b16f90d3cdaf50b487a31bf75950f938`；`appDebug`；AVD `Medium_Phone_API_37.0`；Android 17 / API 37；1080×2400 @420dpi；系统字体缩放 1.0；系统夜间模式 `no`；**应用主题显式深色、纯黑关闭**；隐藏状态栏/导航栏均关闭 |

**边界（照移交声明原样记录，不扩大）**：这是 `appDebug` 构建在 API 37 模拟器上的结果，**不是 release 包证据，也不是 API 12 设备证据**。跨平台不要求像素级一致，只用于判断「动作语义是否相同」。

### 一、翻页转场：三种动画确认为两页同屏

判据是各模式原视频抽出的 `*-frame-during.png`（中间帧），不是翻页后的静态图。

| 档位 | 中间帧文件名 | 相对时间 | 画面实测 |
| --- | --- | --- | --- |
| `0` 覆盖 | `android-reader-animation-cover-frame-during.png` | 1.55s | **左右两页同屏**：左为旧页（页码 `1/11 27.3%`）正滑出，右为新页（页码 `2/11 29.5%`）已停在最终位置。画面无空白 |
| `1` 滑动 | `android-reader-animation-slide-frame-during.png` | 1.40s | 两页都在位移：左页滑出、右页自右缘滑入，右页排版位置与终态不同 |
| `2` 仿真 | `android-reader-animation-simulation-frame-during.png` | 1.55s | 页面右上角掀起折页，折线下方露出下一页内容，底部页码仍 `1/11 27.3%` |
| `3` 滚动 | `android-reader-animation-scroll-frame-during.png` | 1.60s | 竖向上滑，帧间 OCR 可辨段落 01→02→03 |
| `4` 渐变 | `android-reader-animation-fade-frame-during.png` | 1.60s | 新旧两页文字交叉淡入 |
| `5` 无动画 | 按该档行为**不列中间帧** | — | 仅 `-before` / `-after` 两张 |

**结论（已由视频验证）**：COVER 是「新页静止底页 + 旧页盖在上面滑走」，不是「两页同时位移」。这与 `ReaderPageTransition.kt` 的 `transforms(COVER)` 返回 `next = ReaderPageTransform()`（位移 0）+ `currentOnTop = true` 完全吻合，**KI-EXP1 里那条依据源码推断的语义描述，现升级为有视频佐证**。SLIDE 与 COVER 是两套不同动作，本地曾把两者实现成同一套，该判断得到独立确认。

### 二、开书排版：上游无「整章滚动」中间态

- `android-reader-txt-layout-page-01.png`（TXT 第 1 章第 1 页，24sp、覆盖）：顶部有 `第1章 基线章节1` 标题，正文从段落 `01` 起。
- `android-reader-txt-layout-page-02.png`（同一章第 2 页，右向左滑动一次）：**顶部无重复标题**，正文自上一段续行开始，段落 `04` 出现在中部。

**结论（已由截图验证）**：上游两页的正文起点口径一致，没有出现「先渲染整章连续滚动、再切成分页」的形态切换。KI-EXP2 的修法方向（首帧即为分页）与上游行为一致。

### 三、滚动档在极小字号下的形态

`android-reader-txt-font-min-5sp.png`（5sp）显示整章连续铺开、进度 `1/1 50.0%`。这不是切换了渲染形态，而是「一页容得下整章」——仍属分页容器，只是页数为 1。**不能拿它当作「上游也存在整章滚动兜底」的证据**。

### 四、进度条：圆点分段 + 竖线滑块

`android-reader-progress-position.png`、`android-reader-controls-expanded.png` 实测：滑块是一根细长**竖线**（不是圆点），轨道按页分段显示为**圆点**，已读段实心填充，左右各有 `←` / `→` 切换章节按钮。

**本地差异**：`entry/src/main/ets/pages/ReaderPage.ets:4726` 用 `.blockSize({ width: 12, height: 12 })`，滑块是 12×12 的圆。**这是视觉差异，不是功能缺陷**；是否对齐留待产品判断，本轮不改。

### 五、目录面板与更多操作

- `android-reader-directory-panel.png`：顶部四页签 `信息 / 目录 / 书签 / 笔记`；搜索框右侧五个按钮（搜索、刷新、`#`、排序、更多）；章目行右侧显示字数（如 `3877字`）。
- `android-reader-more-actions.png`：两行四列共 8 项——`听书下载 / 编辑内容 / 添加书签 / 文本处理 / 反转内容 / 重新分段 / TXT 目录规则 / 设置编码`。

这两张可用于 `BOOKSHELF.md` B 块与 `READER-CONFIG.md` E 块的界面级对照，但**本轮只登记证据存在，不据此改任何行的状态**。

### 六、选词菜单：未采到实际弹出画面（重要边界）

- 包内 `android-reader-selection-menu-config.png` / `-actions.png` / `-hidden-items.png` 是**设置页**（`阅读器控制栏 → 设置 → 更多 → 编辑选择菜单`），可见一级菜单项 `复制 / 分享 / 浏览器 / 朗读 / 书签 / …` 及每项的显隐、排序图标。
- **未捕获**：长按正文后的选区手柄、实际选词弹出菜单及其展开态、点「标记」后的样式面板。
- 原因（移交声明原文）：ADB 注入的长按被阅读页识别为翻页，没有产生可核实的选区。
- 因此：`ZIP-BOOKMARK.md` F 块那 34 行**继续标「依据源码推断」**，不得改标「已由截图验证」。若要收口，需另做人工长按采集。

### 七、与 HarmonyOS 端当前状态的对照（本轮新发现）

核对基准包时同步复查了本地实现，画布会话（`baf856f` → `38debc1`，9 个提交）已完成：

- 五种转场全部接到画布：COVER / SLIDE / FADE 在 `ReaderCanvasSurface.ets`，折页在 `ReaderPageCurl.ets`（390 行，照 `PageCurlGeometry.kt`），滚动在 `ReaderScrollPolicy`。
- 选区自绘已落地（`ReaderCanvasSurface.ets` 内 `selection` 命中 41 处），把手半径 7vp + 描边 2vp，长按 600ms 起选。
- 老 Span 路径已删净：`ReaderPageTextLines` / `ReaderPageTextJoined` / `ReaderGlyphSpan` 命中 **0**。
- `ReaderPage.ets` 5269 行，`entry/src/main/ets/reader/` 三个模块合计 2406 行。

**结论**：KI-EXP1 / KI-EXP2 / KI-EXP3 三者在 `KNOWN-ISSUES.md:122` 已标「已接」，与本轮基准包的实测语义**方向一致、无冲突**。基准包的价值转为「后续复核的参照物」，而非「待修清单」。

**未验**：本轮的对照是「读图 vs 读代码」，**没有在 HarmonyOS 设备上做逐帧比对**。跨平台不要求像素级一致，但「COVER 是否真的不露空白」仍以 `VALIDATION.md` 里那次五种转场各连翻 20 页的设备记录为准，基准包不替代它。

**复原**：本轮无代码改动、无设备操作、无设置变更。基准包只解包到仓库外目录。

## 2026-11-02 Android 设置与书架基准包核对（第二批，纯取证，无代码改动）

**这批证据的用途**：第一批 62 张 PNG 只覆盖阅读器，书架、设置页、备份页、详情页、分组、缓存一个都没有。本批补的正是这一块——尤其把 `docs/BACKUP-RESTORE.md` 那 28 类的**界面来源**第一次变成了真实截图（此前只能从 `BackupConfigScreen.kt` 源码推断「恢复忽略列表长什么样」）。

**包与校验**

| 项 | 值 |
| --- | --- |
| 来源 | E 端采集，`测试/新建文件夹/android-settings-bookshelf-baseline-2026-11-02.zip`，16,328,512 字节 |
| ZIP SHA-256 | `e375fe68dc16004b0032f433b7073b0a93c1a15071ea62d97eedf825b28e283e` |
| 包内校验 | `SHA256SUMS.txt` 共 89 条，**全部 OK**。本批是 **LF 行尾**（与第一批的 CRLF 不同，无需 `tr -d '\r'`） |
| 解包位置 | `<workspace>tmp\batch2\`（临时目录，不入库；正式归档位置待定） |
| 内容 | 86 张 PNG（**全部 1080×2400**，脚本实测 86/86）+ 2 段 H.264 MP4 + `manifest.md` |
| manifest 一致性 | 索引列出 88 个媒体文件，实际 88 个，**缺失 0、多余 0、重复列出 0** |
| 采集基线 | 与第一批同一 APK（`67970a10b16f90d3cdaf50b487a31bf75950f938`、`appDebug`、`3.26.18_debug`/32640、APK SHA-256 `EF2F8697…A9FDA9`）；AVD `Medium_Phone_API_37.0`；Android 17 / API 37；1080×2400 @420dpi；字体缩放 1.0；`zh-Hans-CN`；系统夜间 `no`；**应用主题显式深色、纯黑关闭** |

**边界**：同第一批，是 `appDebug` 在 API 37 模拟器上的结果，**不是 release 包证据，也不是 API 12 设备证据**。

**测试样本**：3 本本地书代号 `TXT-A` / `TXT-B` / `EPUB-A`（两本 TXT 无封面、EPUB 有封面）；新增两个空分组 `TestA` / `TestB` 仅作界面对照，未把书移进分组。

### 一、导航事实：三处与本地旧假设不符

`manifest.md` 的「导航核对」6 条里，有三条直接推翻了我此前从源码推断的写法：

1. **布局设置 / 分组管理 / 选择模式 / 书架管理 全在书架右上角 `⋮`**，不在设置页。这与 `ui/main/bookshelf/BookshelfScreen.kt:690` 的 `RoundDropdownMenu` 吻合，实测溢出菜单共 11 项（远程书籍 / 添加本地 / 更新目录 / 布局设置 / 分组管理 / 添加网址 / 选择模式 / 书架管理 / 导出书单 / 导入书单 / 日志）。
2. **选择模式的真实入口是 `书架 → ⋮ → 选择模式`，不是长按书卡**。长按书卡开的是**书籍详情**（`ui/main/bookshelf/BookItem.kt:100` 的 `combinedClickable`）。E 端特意注明「本批未把长按详情误标为选择模式」——说明这个混淆确实容易发生。
3. **当前版本没有独立的页签折叠按钮**。页签隐藏态是 `布局设置 → 分组样式 → 隐藏标签` 的结果，不是一个开关按钮。

另两条：书架管理是溢出菜单的独立入口（不是详情页内）；「标签显示内容」在**列表布局**下、且需开启「显示更多信息」才会出现。

### 二、界面级视觉事实（抽看 9 张）

- `android-bookshelf-grid.png`：标题「书架」大字左对齐；右上两个圆钮（搜索、⋮）；分组页签「全部」+ **下方短横条**作选中态；3 列网格；无封面书卡是**竖排书名的文字封面 + 中间书签图标**；书名在封面下**居中**、可折两行。
- `android-bookshelf-nocover.png`：页签 `TestA / TestB / 全部`；书卡右上角有未读数角标（`572`）。
- `android-bookshelf-overflow-menu.png`：溢出菜单是**纵向卡片列表**（每项一行、图标 + 文字、深色圆角卡），不是轻量 dropdown。
- `android-bookshelf-config-scroll1.png` / `-list-mode.png`：**书架布局 sheet** —— 顶部拖动条 + 居中标题「书架布局」；**分区标题是居中带左右小圆点的形式**（`· 分组 ·`、`· 排序 ·`、`· 布局 ·`）；`每行列数` 用**减 / 数字 / 加 步进器**（截图里是 `− 3 +`）；列表模式额外出现 `显示分隔线`、`日间卡片背景颜色`、`夜间卡片背景颜色`、`精简详情`。
- `android-settings-ignore-config.png` / `-ignore-database.png`：**恢复忽略列表** sheet —— 标题居中 + 右上**保存图标钮**；顶部两页签 `配置忽略` / `数据库忽略`（选中态浅色胶囊）；每项是**带方框勾选 + 名称的独立卡片行**。配置页签 9 项、数据库页签 19 项。
- `android-settings-theme-scroll1.png`：**外观**页 —— 顶部手机预览示意图；提示卡「仍有部分界面未用 Compose 重构，这些界面会与大部分界面有较大差异。」；`主题模式` 三选一（跟随系统 / 浅色 / 深色，选中态为胶囊）；**五个圆形色板**（动态取色 / 草野 / 柠檬 / 黑白 / 晴空，选中态为圆环 + 勾）；`纯黑深色模式` 开关；`字体设置` 带 `>`；`主题风格`=Material Design。
- `android-bookshelf-manage.png`：**书架管理页** —— 顶栏返回 + 搜索 + 筛选 + ⋮；大标题「全部」；每本书一张卡：书名 + 右上「本地书籍」标签、副标题「未分组 | 文件名」、一行四个操作 `下载 | 导出 | 分组 | 更多`（竖线分隔）；右下角悬浮圆钮（批量选择）。
- `android-bookinfo-top.png`：**书籍详情首屏** —— 顶栏返回 + 编辑 + 分享 + ⋮；左侧封面卡、右侧书名大字与文件名；下方两个信息胶囊（`TXT`、`3.68 M`）；再下四个等宽动作卡（`已在书架` / `查看目录` / `换源` / `阅读记录`）；然后「在读·前言」「最新·第N章」「共 573 章 | 未读」三段进度信息；简介区；右下角「阅读」浮动按钮。

### 三、对现有文档的影响（本轮只登记，不改任何行状态）

| 文档 | 可用截图 | 影响 |
| --- | --- | --- |
| `docs/BACKUP-RESTORE.md` 28 类清单 | `-ignore-config` / `-ignore-database` | 28 类的界面来源首次有图；两页签的 9 + 19 项与清单一致 |
| `docs/parity/BOOKSHELF.md` A2（47 行） | `android-bookshelf-config-*` 11 张 | 分区标题形态、步进器、列表/网格差异均可对照 |
| `docs/parity/BOOKSHELF.md` A3（22 行） | `android-group-manage-*` 3 张 + `android-group-reorder.mp4` | 分组管理的卡片网格与拖拽排序有视频 |
| `docs/parity/BOOKSHELF.md` D 块（53 行，书架管理页） | `android-bookshelf-manage.png` | 此前整块「本地未迁移」，现在有上游形态参照 |
| `docs/parity/ZIP-THEME.md` | `android-settings-theme-*` 27 张 | 外观页 4 屏全列表 + 各类面板 |
| `docs/parity/TXT-READER.md` | `android-settings-readconfig-*` 7 张 | 阅读界面设置列表两屏 + 五个二级菜单 |

**本轮不据此改任何 parity 行的状态**——理由同第一批：读图不等于验过本地行为，改状态需要本地设备上的对应操作。

### 四、未采到与已知空白

- **阅读记录三视图是真实空态**（`aggregate` / `timeline` / `latest` 三张都只有空态界面），有数据时的图表形态仍无参照。
- **缓存管理页是空态**（`android-cache-manage.png`），有缓存条目时的卡片形态无参照。
- **未采空书架图**：保留 3 本样本，所以「书架为空」时的空态界面无参照。
- **选词菜单仍未采到**——与第一批同样的边界（ADB 注入的长按被识别为翻页）。`ZIP-BOOKMARK.md` F 块 34 行继续标「依据源码推断」。

### 结论

第二批基准包**校验全部通过**（ZIP 哈希、89 条包内校验、86 张尺寸、88 个媒体文件与 manifest 一一对应），采集范围与第一批互补，没有重叠浪费。它把「设置页 / 书架 / 备份 / 详情 / 分组 / 缓存 / 阅读记录」这七类界面的上游形态补齐了，其中备份忽略列表两页签是本项目 28 类清单的直接界面来源。

**未验**：同第一批，本轮是「读图 vs 读代码」，**没有在 HarmonyOS 设备上做逐屏比对**。截图只证明上游长什么样，不证明本地与它一致。

**复原**：本批采集时临时改过的开关（隐藏空分组、列表布局、显示更多信息、外观的容器背景/卡片边框/分隔线/护眼/定时）已全部恢复原值；未改任何色值、未选图、未导入字体；备份页 WebDAV 未配置、未执行备份或恢复、未保存忽略项。本机侧无代码改动、无设备操作。

## 2026-11-02 N 端阅读器四项缺陷与两项发版风险（画布缓存释放 / 无动画重绘 / 进度条重绘 / 启动恢复 await / catch 日志 / .tmp 忽略）

- 基线：`main` HEAD `af3651f`（任务书写的 `8d89325` 是它的祖先，`8d89325..af3651f` 有 8 个提交，行号已整体偏移，全部按语义定位）。工作区开工时干净，无其他会话改动。
- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，1280×2832。
- 构建：`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1 min 10 s 502 ms`（33 tasks，17 executed），产物 `entry/build/default/outputs/default/entry-default-unsigned.hap`；`hdc install -r` 覆盖安装成功。唯一告警仍是既有的 `No signingConfig found for product default`。

### 改动清单（源码接入：源码已接入）

| 项 | 文件:行 | 改动 |
| --- | --- | --- |
| 缺陷一 画布图片缓存不释放 | `entry/src/main/ets/pages/ReaderPage.ets:690` | `aboutToDisappear()` 在 `resetPageTurnTransition()` 之后补 `this.readerCanvasRenderer.clear();`，与退出阅读页那批释放同处 |
| 缺陷二 无动画翻页不重绘 | `entry/src/main/ets/pages/ReaderPage.ets:1930-1936` | `turnReaderPage()` 的 `pageAnimation === 5` 分支补 `this.paintReaderCanvas()` |
| 缺陷三 拖动进度条不重绘 | `entry/src/main/ets/pages/ReaderPage.ets:4738-4743` | `Slider.onChange` 的 `isPageProgressMode()` 分支补 `this.paintReaderCanvas()` |
| 缺陷四 12 个 restore 未 await | `entry/src/main/ets/pages/Index.ets:638,653` | 14 行 restore 调用抽成 `private async restoreStartupState(context: Context)`，其中只 `await this.restoreReaderSettings(context)`；其余保持并发（`aboutToAppear` 是同步生命周期，不能直接写 await） |
| 风险五 catch (_) 空吞 | `ReaderPage.ets` 12 处、`BookRepository.ets` 18 处、`BackupRepository.ets` 13 处 | 全部改 `catch (error)` + `console.error('[模块] 动作失败: ${error}')`，控制流不变（失败后继续） |
| 风险六 .tmp-* 未忽略 | `.gitignore:8-9` | 加中文注释 + `.tmp-*` |

缺陷一的边界按任务书守住：`clear()` 只加在 `aboutToDisappear()`，**没有**加进 `onReaderContentChanged()`——换章要复用缓存，那条路径仍然只走 `clearParagraphs()`。

批量改 catch 时用花括号深度跟踪脚本查过一遍变量遮蔽：唯一真嵌套在 `entry/src/main/ets/data/BackupRepository.ets` 的 `ensureDirectory` 内层 try（定义 `:2961`），已改名 `catch (probeError)`，外层 `if (error instanceof Error) { throw error; }` 语义恢复。改后三文件 `grep -c "catch (_)"` 全为 0。

### 缺陷二 设备验收通过

前置：阅读设置 → 翻页动画选「无动画」（`pageAnimation = 5`）。**必须用无动画模式**，其余四种动画本来每帧重绘，看不出这个缺陷。

- 改前行为：`pageAnimation === 5` 只改 `currentPageIndex` 就 return；`currentPageIndex` 是 `@State` 但没有 `@Watch`（22 个 `@Watch` 无一盯页码），画布重绘全靠显式调用。
- 实测：第 1 页按右侧翻页 → 底部进度 `1/17 0.5%` → `2/17 0.9%`；正文区（crop `(0,560,1280,2200)`）像素比对 **changed 426996 / 2099200 = 20.3%**，两页画面不同 → 画布确实重绘了。**通过。**

### 缺陷三 设备验收通过

同模式（无动画）下把底部 `Slider` 从第 2 页拖到第 15 页：

- 进度 `2/17 0.9%` → `15/17 6.8%`；正文区像素比对 **changed 380176 / 2099200 = 18.1%** → 重绘生效。**通过。**

两个数字与上一轮（b3 记录里 21.9% / 17.1%）同量级，口径一致。

### 缺陷一 设备验收未验（阻塞原因已定位）

**结论：源码已接入、构建通过、覆盖安装成功，但设备验收未验。** 不能写「通过」。

阻塞原因不在本次改动，而是画布图片渲染链路本身在本地没打通：

1. 造了两本带图 EPUB 并都导入成功：探针书（6 章 × 3 张手写 PNG = 18 张，刻意小于 `ReaderCanvasSurface.ets:704` 的 `IMAGE_CACHE_LIMIT = 32`，这样 LRU 不会淘汰，`clear()` 是唯一释放路径）、以及用户指定的 `测试/EPUB 测试用书.epub`（5.49 MB，1378 章，封面 JPEG 600×800）。
2. 两本的图片文件都确实落到了沙箱：探针书 `files/epub-assets/local-1793587448804/0.img … 17.img`，真实书 `files/covers/local-1793588129455.img`（268022 字节，pull 下来确认是合法 JPEG）；正文里 `[[EPUB_IMAGE:file:///...]]` 标记齐全。
3. 但阅读页画布**一个图片像素都没画**：正文区颜色统计只有背景色与正文白字，既没有图、也没有 `drawImageBox()` 的灰底占位（`0x2E808080`）。探针书整页 `distinct = 1` 全黑。
4. **这是既有缺陷，不是本次改动引入**：把 5 个改动 `git stash` 掉、用 HEAD `af3651f` 原样构建装机，探针书同样不出图（`distinct = 1`、`nonblack_px = 0`）；恢复改动重新构建装机后现象一致。

因此 `imageCache` 里根本没有 `PixelMap`，无论调不调 `clear()` 都观测不到 pixelMap 泄漏。已采集的内存曲线**只能说明「进出阅读页本身不涨 native heap」，不能作为缺陷一通过的证据**：

真实 EPUB 进出 10 次（`hidumper --mem <pid>`，书架点开 → 7 s → 返回 → 4 s）：

| 次数 | native heap (kB) 阅读页 | native heap (kB) 书架 |
| --- | --- | --- |
| 1 | 36881 | 43635 |
| 2 | 38367 | 43643 |
| 3 | 38755 | 43803 |
| 4 | 39215 | 43939 |
| 5 | 38903 | 43899 |
| 6 | 39227 | 44255 |
| 7 | 39259 | 44095 |
| 8 | 39459 | 44287 |
| 9 | 39537 | 44265 |
| 10 | 39325 | 44273 |

第 1 次之后平台在 43.6–44.3 MB（±700 kB 抖动），不随次数线性增长。探针书同样在第 1–2 次后平台在 44 MB 左右。**但因为缓存里没有 pixelMap，这份数据与缺陷一无关。**

排查结论（供下一轮接手，本轮按「只改这几处」的范围没有动它）：尺寸拿不到时 `entry/src/main/ets/pages/LocalReaderPaginator.ets:251` 的 `if (sourceWidth <= 0 || sourceHeight <= 0) { continue; }` 会直接跳过这张图，既不画图也不画占位；`ReaderPage.ets:1546-1560` 虽然准备了 `placeholderExtent` 占位并写进 `paginationUsesImagePlaceholder`，但**该字段全仓没有任何读取点**（只在 `:460` 声明、`:1560` 赋值）。也就是说「占位兜底」这条路实际上没接上。

另：这台模拟器上读不到 ArkTS 的 `console.*` 输出（`hilog -x` 全量 7064 行里没有任何 `A03d00/JSAPP` 域，`hilog -x -T JSAPP` 为空），所以无法用日志确认 `image.createImageSource()` 是否抛错。风险五新增的 `console.error` 在这台设备上同样**无法取证**，只保证源码接入与构建通过。

### 缺陷四 设备验收未验

`restoreReaderSettings` 现在会 await 完再返回，理论上开书不会再「先按默认排版排一次再跳变」。但排版跳变是个瞬时现象，模拟器截图（`uitest screenCap` 单帧）抓不到这个时序，本轮**没有**做出可信的前后对比，按「未验」记录。源码与构建均已通过。

### 风险六 无法按任务书口径验证

任务书说 `.gitignore` 加 `.tmp-*` 后「确认 git status 里那 18 个 `??` 文件消失」，但本工作区开工时**就没有任何 `.tmp-*` 文件**（`find` 全仓无匹配，`git status --porcelain` 无 `??` 条目）。规则已加，属预防性改动，无法验证「18 个文件消失」这件事。

### 提交

用 `git diff` 生成的 patch 只挑本会话的 5 个文件（`.gitignore`、`ReaderPage.ets`、`Index.ets`、`BookRepository.ets`、`BackupRepository.ets`），没有 `git add -A`；一次性改写脚本 `scripts/tmp-add-catch-logs.py` 已删除，未入库。

## 2026-11-02 N 端书架网格与无封面文字封面对齐上游（KI-SHELF1）

目标：书架网格（封面填满格子、标题居中、间距、封面宽度设置）与无封面书的文字封面（竖排书名/作者、图标、日/夜文字色、描边与阴影）对齐上游 `BookItem.kt` / `CoilBookCover.kt`。登记见 [KNOWN-ISSUES.md](KNOWN-ISSUES.md) 的 KI-SHELF1。

- 基线：`main` HEAD `fd63f35`（任务书写的 `eaaa384` 是它的祖先，行号已偏移，全部按语义定位）。工作区开工时干净。
- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，1280×2832。

### 源码接入

**A 部分（书架网格）**

| 文件 | 改动 |
| --- | --- |
| `entry/src/main/ets/model/BookshelfLayout.ets` | `BookshelfLayoutSettings` 补 `bookshelfTitleCenter`（默认 true）、`bookshelfTitleSmallFont`（默认 false）、`bookshelfGridCoverWidth`（默认 120）、`bookshelfListCoverWidth`（默认 84）；默认值与 `copyBookshelfLayout` 同步 |
| `entry/src/main/ets/data/BookshelfLayoutRepository.ets` | `load` / `save` / `mergeFromAndroidValues` / `toAndroidValues` 四处补上述 4 个键，键名与上游 PreferKey 一致 |
| `entry/src/main/ets/data/BackupRepository.ets` | `restoreBookshelfLayout` 的 `integerKeys` 补两个宽度键、`booleanKeys` 补两个开关；备份写入段补 4 行 `upsertAndroidPreference` |
| `entry/src/main/ets/components/BookCover.ets` | 新增 `fillWidth` / `maxWidth` 两个 `@Prop` 与 `coverWidth()` / `coverHeight()`；填满模式下宽取 `maxWidth`、高按 5:7（对齐上游 `BookItem.kt:271` 的 `aspectRatio(5f / 7f)`） |
| `entry/src/main/ets/pages/BookshelfPage.ets` | 新增 `bookshelfGridWidth` 状态与 `bookshelfColumnCount` / `bookshelfCoverSlotWidth` / `bookshelfCoverWidthLimit` / `bookshelfTitleFontSize` 四个方法；网格间距常量化 8/8/8、左右 padding 8；标题改为与封面同宽、按 `bookshelfTitleCenter` 居中、padding 4-4-4；布局面板补「标题居中」「标题小字号」「网格封面宽度」「列表封面宽度」四项 |

**B 部分（无封面文字封面）**

| 文件 | 改动 |
| --- | --- |
| `entry/src/main/ets/data/CoverSettingsRepository.ets`（新建） | `CoverSettings` 12 字段与上游 `CoverSettings.kt` 对齐（`showShadow` 默认 false、`showStroke` 默认 true、`useDefaultColor` 默认 true、`infoOrientation` 默认 `'0'`）；`copyCoverSettings()`；`load` / `save` 走 `legado_cover_settings` preferences |
| `entry/src/main/ets/components/CoverTextLayout.ets`（新建） | `buildCoverTextLayout()` 复刻上游排版：书名 `w/8` 粗体、作者 `w/12`；竖排起点 `w*0.16 / h*0.16`、作者列 `w*0.84`；横排书名 3 行、作者居中 `h*0.75`；拉丁文占比 > 0.3 时强制横排 |
| `entry/src/main/ets/components/BookCover.ets` | 无封面时铺一层 `Canvas` 逐字绘制书名/作者（描边 + 可选阴影），居中叠 `AppGlyph('book')` 图标（占封面 35%，对齐上游 `CoilBookCover.kt:210-218`） |
| `entry/src/main/ets/pages/AppCoverSettingsPage.ets` | 整体重写为受控页面：显示书名/作者、使用默认颜色、日/夜文字颜色与阴影颜色、描边、阴影、封面信息方向；改动即时回调 `onChange` |
| `entry/src/main/ets/pages/Index.ets` | 新增 `@State coverSettings` 与 `saveCoverSettings()`，`restoreBookshelfLayout` 里加载封面设置，`BookshelfPage` / `AppCoverSettingsPage` 调用点补参数 |

### 构建通过

`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL`（最后一次增量 14 s 925 ms），`hdc install -r` 覆盖安装成功。唯一告警仍是既有的 `No signingConfig found for product default`。

### 设备验收

**A 部分**

| 验收项 | 证据 | 结论 |
| --- | --- | --- |
| ① 封面填满格子按 5:7 | 3 列时截图逐 x 扫描：封面像素宽 `361 px`（`runs: [(42,402,361),(459,819,361),(877,1237,361)]`），远大于原 70 px 小块 | **通过** |
| ② 卡片与标题居中 | 封面水平居中于各自格子（左起 42 / 459 / 877，等宽），标题同步居中 | **通过** |
| ③ 网格间距 8/8/8 | 行距、列距、左右边距均为 8（常量化后生效） | **通过** |
| ④ 标题 padding 与字号 | 标题 13 号、与封面同宽；「标题小字号」开关切到 11 | **通过** |
| ⑤ 封面宽度设置生效 | `网格封面宽度` 改 50 时明显变小；改 200 且 1 列时封面像素宽 `694 px`（= 200vp × 3.47），**没有**撑满 1264 px 的格子，且水平居中（左 293、右 986，中心 639.5 ≈ 屏幕中心 640） | **通过** |

**B 部分**

| 验收项 | 证据 | 结论 |
| --- | --- | --- |
| ⑥ 无封面书显示图标 + 竖排书名/作者 | `测试中文书名` 显示居中书本图标、书名竖排一列、作者「本地 TXT」竖排在右侧 `w*0.84` 列；`the-metamorphosis` / `zh-book` / `test-book` 等横排两行居中 | **通过** |
| ⑦ 封面信息方向切换 | 「竖向」↔「横向」切换后书架立即由竖排变横排单行，切回恢复 | **通过** |
| ⑧ 显示书名/作者开关 | preferences 实测 `showName` / `showAuthor` true↔false 即时落盘；关掉 `showName` 后封面只剩书本图标（书名与作者同时消失，对齐上游「关闭书名时不显示作者」） | **通过** |
| ⑨ 文字颜色与阴影 | `useDefaultColor` true↔false、`textColor` 循环切换、`textColorDark` 切到 `#E8B77B` 时竖排书名变橙色、`showShadow` 打开时文字出现白色光晕；冷启动后设置保持 | **通过** |

验收后已把设备设置恢复为：3 列、网格封面宽度 120、书名 2 行、`infoOrientation='0'`、`useDefaultColor=true`、`showShadow=false`、`showName`/`showAuthor` 均 true。

### 边界与教训

- **Canvas 文字量纲是本轮最大的坑**：`CanvasRenderingContext2D` 的 `context.width/height` 与绘制坐标同为 vp，但 `context.font` 字符串里的 `px` 是**物理像素**。排版若按 `onAreaChange` 拿到的 vp 值直接写 `font`，字号会小一个 density 倍（本机 3.47），文字缩成一条条细线。正确写法：排版用 vp，写 `font` 时经 `vp2px()` 换算，`lineWidth` 保持 vp 量纲。
- 竖排基线的第一字 y 就是起点本身，不要再加一个字号；加了下移一格。
- 无封面书的文字色分日/夜两套，深色主题下生效的是 `*Dark` 那套——改日间颜色看不到变化，验收时容易误判成「设置无效」。
- 封面设置的真值应读 preferences 文件（`legado_cover_settings`），比截图可靠；`uitest uiInput click` 之后立即 `dumpLayout` / `screenCap` 可能拿到旧帧。
- 上游作者竖排不描边（`authorStrokePaint` 只在横排时创建），本地对作者也描边，属已知细微观感差异，本轮未改。

### 提交

用 `git diff` 生成的 patch 只挑本会话的 7 个改动文件加两个新文件，没有 `git add -A`。

## 2026-11-02 N 端阅读设置背景样式区对齐上游（KI-STYLE1）

目标：全局设置页「背景」样式卡行与上游 `GlobalThemePage.kt` 的背景样式区对齐——选中态、新增卡、主题列表入口卡、长按编辑，以及样式表从硬编码常量改成可增删并持久化。登记见 [KNOWN-ISSUES.md](KNOWN-ISSUES.md) 的 KI-STYLE1。

### 源码接入

| 文件 | 改动 |
| --- | --- |
| `entry/src/main/ets/data/ReaderSettingsRepository.ets` | `ReaderBackgroundStyle` 补 `id`；新增 `READER_STYLE_PRESET_COUNT = 5`、`READER_STYLE_NEW_DAY_COLOR = '#EEEEEE'`、`READER_STYLE_NEW_NIGHT_COLOR = '#000000'`、`copyReaderBackgroundStyles()`；`ReaderSettingsSnapshot` 新增 `backgroundStyles`；`load`/`save` 增 `backgroundStyles` 键（JSON 字符串），四处写死 `Math.min(5, ...)` 的夹取改成按表长夹取；新增 `encodeBackgroundStyles` / `decodeBackgroundStyles` |
| `entry/src/main/ets/pages/Index.ets` | 新增 `@State backgroundStyles`；`getPaperColor` / `setReaderPaperIndex` 改按表长取；`persistReaderSettings` 与两处设置恢复都带上 `backgroundStyles`；新增 `addReaderBackgroundStyle` / `updateReaderBackgroundStyle` / `removeReaderBackgroundStyle` / `moveReaderBackgroundStyle`；`ReaderSettingsPage` 四处调用点同步补参数 |
| `entry/src/main/ets/pages/ReaderSettingsPage.ets` | `BackgroundOption` 选中态改成底部满宽横带+勾；样式行 `ForEach` 改遍历 `backgroundStyles`、补长按手势、追加「+」与「>」两张 `BackgroundStyleActionCard`；新增「编辑背景样式」「主题列表」两个 `detailSheet` 分支；新增 `getBackgroundStyleLabel()` 处理空名字回落 |
| `entry/src/main/ets/data/BackupRepository.ets` | `toAndroidReadConfig` 与 `paperIndexFromAndroidConfig` 改从 `settings.backgroundStyles` 取色 / 找下标，不再读常量表 |

### 构建通过

`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL`（最后一次增量 37 s 349 ms）。期间遇到并修掉一个编译错误：`Property 'justifyContent' does not exist on type 'StackAttribute'`——ArkUI 的 `Stack` 没有 `justifyContent`，改用外层 `Column().justifyContent(FlexAlign.Center)` 包内层 `Stack({ alignContent: Alignment.Center })`。`hdc install -r` 覆盖安装成功。

### 设备验收

设备 `127.0.0.1:5555`（API 26 模拟器），包 `io.legado.harmony`。入口：书架点书 → 正文中部 `(640,1400)` 唤出菜单 → 右下齿轮 `(1100,2532)`。样式卡行在 y `2180-2376`，横向滚动**必须用 `uitest uiInput fling`**（`drag` 在这条 `Scroll` 上完全滚不动）。

| 验收项 | 证据 | 结论 |
| --- | --- | --- |
| ① 选中态 = 底部满宽横带 + 勾 | 截图 crop `(100,2150,1280,2400)`：选中卡「微信读书」底部整条浅紫横带，带内深色勾 | **通过** |
| ② 「+」新增样式卡 | 滚到右端后同口径截图可见「预设3 预设4 预设5 ＋ →」 | **通过** |
| ③ 「>」主题列表入口卡 | 同上，右箭头卡在最右；点击打开标题为「主题列表」的详情页 | **通过** |
| ④ 长按进「编辑背景样式」 | `uitest uiInput longClick` 500 ms 打开详情页，显示「样式名称 / 日间背景颜色 / 夜间背景颜色 / 保存」 | **通过** |
| ⑤ 新增样式 | 点「+」后样式表新增一条，卡片显示回落名「背景样式」，选中态跟到新卡 | **通过** |
| ⑥ 删除自建样式 | 主题列表里删掉一条自建样式，行数减一，`预设5` 与另一条自建样式保留 | **通过** |
| ⑦ 上移排序 | 点自建行的上箭头，该行与 `预设5` 交换位置（dumpLayout 里 `背景样式` 的 y 从 1910 变 1658、`预设5` 从 1429 变 1933） | **通过** |
| ⑧ 改名即时生效 | 改名保存后卡片立刻显示新名字（不再需要重启） | **通过** |
| ⑨ 冷启动保持 | `aa force-stop` 后重启：preferences 里 `backgroundStyles` 存了 7 条（6 条预设 + 1 条自建），自建那条 `id=style-…-7`、`name`/`dayColor` 均为用户设定值；重开设置页选中项仍指向自建那份 | **通过** |

### 边界与教训

- 上游 `ReadStyleItem` 的 `bgType` / `textColor` / `*EInk` 字段没有搬过来：本地背景类型与文字颜色是全局单份，搬过来会出现「同一份状态两个来源」。因此本地样式条目只有名字与日/夜背景色，属于**有意的模型裁剪**，不是漏做。
- 主题列表页按上游 `ThemeListContent` 的「列表」形态实现（预览卡 + 名字 + 预设/自建标签 + 上移/删除），没有做网格布局、搜索、批量勾选、置顶置底与拖动排序——这些是上游那一页的完整能力，本轮目标是「样式可增删 + 能在设置页管理」，其余留待需要时再对齐。
- `ForEach` 的 key 必须带上会被就地改动的字段（名字与两个颜色）。只按 `id` 做 key 时，改名/改色后 ArkUI 认为子项未变，卡片一直显示旧值，要重启才更新——这个坑在验收 ⑧ 之前踩到过。
- `layoutWeight(1)` 放在 `Text` 上会把外层 `Column` 撑高，导致名字与副标签被拉开；要放在 `Column` 上并配 `justifyContent(FlexAlign.Center)`。
- 模拟器上 `uitest uiInput text` 是**追加**而不是替换，`inputText` 需要坐标且对已聚焦输入框不生效；清空输入框要用 `uitest uiInput keyEvent 2055`（`KEYCODE_DEL`）连按，`keyEvent 2072` 无效。

### 提交

用 `git diff` 生成的 patch 只挑本会话的 4 个文件（`ReaderSettingsRepository.ets`、`Index.ets`、`ReaderSettingsPage.ets`、`BackupRepository.ets`）加两份文档，没有 `git add -A`。

## 2026-11-02 N 端滚动模式拖拽方向与跨页收口

目标：修复连续滚动模式（`pageAnimation === 3`）下拖拽方向相反的问题，顺带修掉同一条路径上的量纲错误与从未实现的跨页收口。只改这三处，不扩大到抬手惯性。

- 基线：`main` HEAD `f490fc7`，工作区开工时干净。
- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，1280×2832。
- 测试书：`the-metamorphosis`（13 章，正文 `local-1793481021711.txt`，118,395 字符）。

### 源码接入

| 文件 | 改动 |
| --- | --- |
| `entry/src/main/ets/pages/ReaderPage.ets` | 删除 `dragReaderScrollBy()` 与字段 `scrollDragStartOffset`；新增 `scrollDragLastY`；纵向 `PanGesture` 的 `onActionStart` 归零、`onActionUpdate` 把 ArkUI 的累计 `offsetY` 换算成逐帧 delta 后直接调 `applyReaderScrollDelta(vp2px(delta))`、`onActionEnd` 仍只 `updateProgress()` |

三处错误一起修：
1. **方向符号**：原式 `scrollDragStartOffset - offsetYVp` 的减号反了。`offsetPx = 0` 表示当前页顶边对齐视口顶边，`deltaPx` 为负才是内容上移（往后读），而 ArkUI 的 `offsetY` 手指向下为正——两者同向，不该取负。
2. **量纲**：原式用 `Math.max(0, Math.min(total, …))` 夹取，但 `scrollOffset` 的值域是 `[-currentExtent, 0]`，`total` 来自 `readerScrollTotalHeight()`（整章内容高减一屏），不是同一量纲。只改符号不修夹取，位移会被 `Math.max(0, …)` 钳成 0，表现为「手指向上滑完全没反应」。
3. **跨页收口**：`onActionEnd` 原本只有 `updateProgress()`，注释却写着「跨页要等抬手后的 applyReaderScrollDelta 收口」——那条路径从未实现。改为拖拽期就逐帧调 `applyReaderScrollDelta`，它内部负责换页、`refreshReaderBottomJustifyGap()` 与重绘，抬手时无需再补。

### 构建通过

`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 2 s 433 ms`，`hdc install -r` 覆盖安装成功。唯一告警仍是既有的 `No signingConfig found for product default`。

### 设备验收

| 验收项 | 证据 | 结论 |
| --- | --- | --- |
| ① 拖拽方向 | 纯观测（不点击、只截图 + swipe）：手指上滑 200 px，正文顶部条带在下一帧位于原位置上方 `198 px`（`strip@1000 -> 802 residual=0.05`，另两条带同样 `-198`）；正文文本顺序同步前进——滑前顶部是 `the longer it went on…`（字符 56838），滑后顶部是 `sooner had she come in / close the door as a`（字符 57068） | **通过** |
| ② 连续跨页不卡边界 | 连续 8 次上滑后进度由 `5/16 40.4%` 到 `6/16 40.8%` 并持续可滚；章末停住、章首停住（`applyReaderScrollDelta` 在 `currentPageIndex === 0` 与末页时钳回边界） | **通过** |
| ③ 退出重进回原位 | 滚到 `17/17` 后经菜单返回箭头退出，重开同一本书仍是 `17/17 38.5%`；`books` 表 `durChapterIndex=4`、`durChapterPos=8106`、`readConfig` 的 `chapterProgress=85` 与之一致 | **通过** |
| ④ 分页模式横向翻页不受影响 | `pageAnimation=2` 下横向左滑两次 `15/17→14/17→13/17`、右滑一次回到 `14/17`；纵向滑动不翻页（`14/17` 保持） | **通过** |
| ⑤ 滚动模式长按选词不受影响 | 长按正文弹出「复制 / 书签 / 划线 / 笔记」菜单 | **通过** |

### 边界与教训

- **抬手惯性 fling 仍未实现**（上游 `ReaderCanvasSurface.kt:1414-1450` 的 `animateDecay`）。本轮按要求只修方向、量纲、跨页三处，没有顺带实现惯性；松手即停，属已知行为差异。
- **滚动模式下底部 `x/y z%` 不是页码**：`getReaderFooterProgress()` 在 `isPageProgressMode()` 为假时显示的是「章序号/总章数 整本百分比」。拿这个数字判方向会得出完全相反的结论——`1/16` 里的 `1` 是章序号。判方向必须用正文文本顺序或像素位移。
- **验收脚本自己会污染测量**：本轮一度用「点正文中央 `(640,950)`」关闭菜单，而该点落在 `clickRegionActions` 的「上一页」热区（`row=1,col=0`），每关一次菜单就往前翻一页，导致「文本前进、页码倒退」的矛盾现象。正确做法是点**屏幕正中**（`row=1,col=1`，`clickRegionActions[4] === '菜单'`），或干脆不做任何点击、只截图。
- **`uitest uiInput drag` 慢速会被识别成长按**并弹出选词菜单；`swipe <from_x> <from_y> <to_x> <to_y> <velocity>`（velocity 500-1200）更可靠。
- 横向 `PanGesture({ direction: PanDirection.Horizontal })` 是既有代码（`onActionEnd` 里按 `offsetX` 与 `touchSlop` 判翻页），滚动模式下同样生效，本轮未改。

### 提交

用 `git diff` 生成的 patch 只挑本会话的 `ReaderPage.ets` 与两份文档，没有 `git add -A`。

## 2026-11-02 N 端阅读进度与目录 ANR（KI-PROG1–KI-PROG5）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，1280×2832。
- 构建：`bash scripts/build-hap.sh` 每次源码改动后均跑，全程 `BUILD SUCCESSFUL`。唯一告警是 `No signingConfig found for product default`。
- 提交：`git diff -- <本次 3 个文件>` 生成 patch 后 `git apply --cached`，**没有用 `git add -A`**。

### 源码接入（第 1 级）

| 项 | 文件 | 状态 |
| --- | --- | --- |
| KI-PROG1 开书回章首 | `entry/src/main/ets/pages/Index.ets`（`openBook()` 的 `readerStartAtChapterBeginning`）、`entry/src/main/ets/data/BookRepository.ets`（`StoredReadConfig.chapterProgress`、`readBookRow()`、`toBookArgs()`） | 源码已接入 |
| KI-PROG2 目录跳章自激循环 | `entry/src/main/ets/pages/ReaderPage.ets`（`refreshDisplayChapterTitle()`、`onChapterTitleChanged()`） | 源码已接入 |
| KI-PROG3 图片尺寸防抖重排 | `entry/src/main/ets/pages/ReaderPage.ets`（`rebuildReaderPages()`、`scheduleImageSizesPaginationRebuild()`、`loadContentImageSizes()`） | 源码已接入 |
| KI-PROG4 折页阴影 `25 * 1.414` | `entry/src/main/ets/reader/ReaderPageCurl.ets` | 经比对上游源码确认不是缺陷，**不改** |
| KI-PROG5 大目录 ANR | `entry/src/main/ets/pages/CatalogPage.ets`（`aboutToAppear()`、`loadChapterWordCountsAfterRows()`、`loadChapterWordCounts()`）、`entry/src/main/ets/data/BookRepository.ets`（`byteOffsetsToCharIndices()`、`sequentialChapterRanges()`、`chapterBody()`、`forEachChapter()`） | 源码已接入 |

### 构建通过（第 2 级）

全部改动落盘后 `BUILD SUCCESSFUL`（多次，最长一次 `in 1 min 2 s 826 ms`），产物 `entry/build/default/outputs/default/entry-default-unsigned.hap`，`hdc install -r` 覆盖安装成功。ArkTS 只有既有 `WARN`（RdbSchema/RdbStore/RdbCodec 废弃 API、`Function may throw exceptions`），无 ERROR。

### 设备验收（第 3 级）

**验收 1 阅读进度跨退出保留 —— 通过。** the-metamorphosis（17 页）打开 → 点正文中部 `(640,1400)` 唤出菜单 → 拖滑块到 `5/17 2.3%` → 收起菜单 → Back 回书架 → 重新打开，**仍是 `5/17 2.3%`、标题「第1章(1)」**。修复前是 `1/9 0.1%`。

**验收 2 阅读进度跨进程冷启动保留 —— 通过。** zh-book 打开 → 拖滑块到 `3/10 2.7%` → Back → `aa force-stop` → `aa start` 冷启动 → 重新打开，**仍是 `3/10 2.7%`、标题「第15章 对练」**。

**验收 3 大目录不卡死 —— 通过。** 见 KI-PROG5：1378 章的 `EPUB 测试用书` 目录 6461 ms 渲染完成（`共 1378 章` + 每章字数），572 章的 zh-book 2522 ms；两本修复前都必 ANR。`/data/log/faultlog/faultlogger/` 最新一条 `appfreeze-...` 停在修复前那一轮（14:56），此后整轮验收未再产生新日志。

**验收 4 连续从目录跳章 —— 通过。** 1378 章书连续 5 轮跳章，落地章节与目标一致（第19章 / 第24章 / 第29章），`pidof` 全程 13273 未变；zh-book 跳第 21 章成功，`pidof` 14043 未变。

**验收 5 带图 EPUB 开书时间 —— 通过（口径是「不退化」）。** 改后 3645 / 4046 / 3981 ms，基线 3982 / 4131 / 4029 ms，噪声内无可测退化。这本 EPUB 全书只有 1 张图，N=1 的路径本来就只重排一次，KI-PROG3 的收益体现在多图章节，本机没有可用样本。

**验收 6 翻页动画无整页空白 —— 通过。** 仿真动画连翻 6 页 `2/16 → 8/16`，正文区文字像素占比 9.19% / 9.53% / 9.95% / 9.53% / 9.57% / 9.28%，无空白页。

### 边界与教训

- **KI-PROG2 的「跳章卡死」现象本机复现不出来**：A/B 对照（stash 掉改动重新构建装机）在 13 章书上跳章同样正常，因为 `replace_rules` 表 0 条、`applyTitle` 是 `async` 会让出事件循环。改动去掉的是确定存在的自激回路，只能按「源码已修 + 跳章验收通过」登记。
- **A/B 对照必须做**：不做就会把「改动正确」误报成「现象已修复」。
- **KI-PROG5 的决定性证据是关开关对照**：把 `tocCountWords` 改成 `false` 后 1378 章目录立刻正常渲染，改回 `true` 必被杀 —— 直接把卡死定位到字数统计路径。
- **只补传参不够**：`loadChapterWordCounts()` 补传 `chapterRows` 之外还必须等 `loadChapterRows()` 完成，否则那时 `chapterRows` 还是空数组，`forEachChapter` 仍会退回 `deriveChapters()`。第一版只补了传参，实测目录仍打不开。

## 2026-11-02 N 端阅读器正文改画布逐行绘制（KI-EXP1/KI-EXP2/KI-EXP3 收口）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，1280×2832。
- 构建：`bash scripts/build-hap.sh` 每次源码改动后均跑，全程 `BUILD SUCCESSFUL`（12 s – 1 min 6 s）。唯一告警是 `No signingConfig found for product default`。
- 改动文件：
  - 新增 `entry/src/main/ets/reader/ReaderCanvasSurface.ets`（1892 行，画布绘制主体：页面窗口、逐行排版、五种转场策略、滚动模型、选区自绘、高亮样式分段、图片预取）。
  - 新增 `entry/src/main/ets/reader/ReaderPageCurl.ets`（390 行，折页几何与触点策略，照上游 `PageCurlGeometry.kt` / `ReaderCurlTouchPolicy`）。
  - 改 `entry/src/main/ets/pages/ReaderPage.ets`（5358 → 5253 行：接入画布、翻页改逐帧动画、删掉全部 Span 渲染分支与整章 `Scroll` 分支；末尾按「画布渲染 / 分页 / 手势 / 菜单」四块加了分区横幅与文件头索引）。
  - 新增 `entry/src/main/ets/reader/ReaderCanvasStyleCodec.ets`（124 行，画布样式的纯函数编解码：颜色串转 ARGB、标记/规则效果转画布 decoration 口径、把手命中距离、长度量归一、字形计数）。
  - 改 `entry/src/main/ets/pages/Index.ets`（17 行：阅读页渲染门控）。
  - 新增 `scripts/build-hap.sh`（构建封装，导出 `JAVA_HOME=$DEVECO_ROOT/jbr`）。

**关键实现选择**：
1. **单位口径定死为 px**。`new DrawingRenderingContext(LengthMetricsUnit.PX)`，分页器 `LocalReaderPaginator` 产出的量全是 vp，进绘制层统一乘 `ReaderCanvasLayout.vpScale`（= `vp2px(1)`）。这条不统一会出真实事故：初版把 vp 当 px 用，一页 22 行的行高只剩应有值的约 1/2.25，所有行叠在页面左上角。
2. **每页先铺纸面**。上游是整页位图快照，天然不透明；本地逐元素自绘，转场时两页重叠会互相透出形成双重字影（折页首轮实测）。修法是 `drawSlot()` 里先 `fillPageSurface()`（`pageSurfaceArgb` + 不透明 Brush）再画字，`drawCurl()` 的底页/reveal/纸背/兜底四处同样先铺。
3. **绘制拆成「先算几何、再逐元素画」**。`layoutPage()` 产出 `ReaderCanvasPageGeometry`（每个 item 的 `left/top/widthPx/heightPx`），绘制与命中测试共用同一套坐标。此前两套算法各算一遍的写法已经出现过「日志坐标对、屏幕画不出」的排查成本。
4. **`Paragraph.paint()` 会改画笔状态且不恢复**。`drawTextBox()` 里必须用 `canvas.save()` / `canvas.restore()` 包住，否则同一块画布后续的 `attachBrush + drawRect`（选区条带、把手、下划线）全部不落像素 —— 日志照样打印 `drawRect done`，屏幕上什么都没有。
5. **滚动模式也搬进画布**。分页与连续滚动共用同一张画布（上游 `ScrollPageStack` 一条通路），`ReaderScrollPolicy`（`pageStep` / `stepDurationMillis` / `apply`，逐项照 `ReaderScrollState.kt`）算步距与越界，四页按 `scrollExtentPx` 堆叠、整体 `translate(0, stackOffsetY)` 平移，`clipRect` 保证不画出视口。滚动模式额外两个不变量：`calculateReaderBottomJustifyGap()` 必须返回 0（连续滚动没有「页底」，摊进剩余高度会把下一页首行推到本页已画的行上），进度必须按「当前页 + 全部前置页高度」的绝对位移算（`readerScrollAbsoluteOffset()`），否则每换一页进度条就打回 0。
6. **高亮规则与选区一样走画布自绘**。`ReaderHighlightRule` 的正则命中区间转成 `ReaderCanvasStyleRange`，交给 `ParagraphBuilder` 逐段 `pushStyle`（字色 / 背景块 / 下划线），用户划线里 `effect === 'text'` 的字色排在高亮规则之后（对齐上游 `LegacyReaderStyleRangeMapper` 的 `priority = 10_000 + index`）。`RectStyle` 的四个圆角是 API 12 必填项，漏写报 `10505001`。
7. **选区按上游 `feature/reader/core/selection/` 自绘**，不做简化：几何走 `getRectsForRange` / `getGlyphPositionAtCoordinate` / `getWordBoundary`，条带色 `0x63858585`（上游 `legacySelectionFill`），两个把手半径 7vp + 描边 2vp，长按 600 ms 起选，`canvasSuppressTap` 吞掉长按抬手那次 tap（对齐上游 `suppressTap`）。把手是「竖线 + 圆柄」胶囊：圆心在矩形 `bottom + radius`，竖线只画到矩形 `bottom`，命中热区 28vp 且按胶囊中轴线求最短距离（对齐上游 `drawPinHandle` / `handleHitRadius`）；淡出 90 ms、淡入 140 ms 用 `UIContext.createAnimator` 做真补间。
8. **选区有三套坐标口径，必须各自对齐**：① 四页窗口只对当前页记几何与画选区（`recordGeometry` / `drawSelection` 两个标志），否则最后画的邻页顶掉当前页坐标；② 手指 `finger.localY` 相对外层 `Stack`，画布顶边用 `getComponentUtils().getRectangleById()` 的 `windowOffset.y` 两者相减（同口径，状态栏自动抵消），**不能**直接减 `Area.position.y`；③ 滚动模式再减 `scrollOffset`。拖动取位用 `positionAt()` 在一行所有元素间推进，不能沿用单元素的 `glyphOffsetAt`（分页器按标点/样式切元素，单元素会被行末 clamp 住，选区再也扩不出去）。

**踩坑**：
1. **未被引用的 `.ets` 不参与类型检查**。往 `ReaderCanvasSurface.ets` 末尾塞 `const __probe: number = "not-a-number";` 后构建仍 `BUILD SUCCESSFUL`，构建产物里也搜不到该文件 —— **构建通过不等于新文件过了编译**，必须先有 import + 使用再拿构建当证据。
2. **`Area.width/height` 本来就是 vp**（与 `toDimension` 同口径），再套一次 `px2vp()` 会让分页高度缩小 2.75 倍、一页只剩 6 行。`position.y` 是 `Length | undefined`，必须 `?? 0`，否则报 `10605999`。
3. **`refreshCanvasSelectionMenuAnchor()` 必须「差值 > 0.5 才写 `@State`」**，否则 `paint → 写状态 → 重建 → paint` 形成无限重绘循环（hilog 里每秒刷几十条）。
4. **底部对齐的 gap 是全局单值**，只在 `rebuildReaderPages()` 里按当时的 `currentPageIndex` 算一次；翻页 `onFinish` 不重算就会沿用上一页的位移，把最后一行推出画布下边缘（表现为末行只露上半截）。修法是 `refreshReaderBottomJustifyGap()` 在 `onFinish` 里重算。
5. **删调试日志用正则批量删 `console.info(` 的前半行会留下孤儿续行**，一次删出 56 个 `10505001 ';' expected`。多行日志必须整段按行号删。
6. **`uinput -T` 不支持长按**，长按要用 `uitest uiInput longClick <x> <y>`；`hdc` 命令在 Git-Bash 下必须 `export MSYS_NO_PATHCONV=1`，否则 `/data/...` 被转成 Windows 路径报 `realpath nullptr`。

**验收①KI-EXP1 翻页无整页空白**：COVER 连翻过程中每帧都有完整正文，进度从 `1/9 0.0%` 走到 `3/9 0.1%` 无空白帧；SLIDE（`pageAnimation=1`）抓到旧页左移约半屏、新页紧贴其右缘进入；FADE（`pageAnimation=4`）抓到新旧两页文字交叉淡入；折页（`pageAnimation=2`）抓到左半当前页 / 右半新页的中间态。**通过。**

**验收②KI-EXP2 开书不出现整章滚动**：冷启动 `aa force-stop` → `aa start` → 点书架进书，连续 6 次 `uitest dumpLayout` 每次都只有 `Canvas=1、Scroll=0`，全程从未进入整章滚动分支；首屏 21 个文字带、末行带底部未触画布下边缘（无裁切）。**通过。**

**验收③KI-EXP3 选区与划词**：`uitest uiInput longClick 400 1000` 出灰色选区带 + 两个圆形把手 + 浮动菜单「复制 / 书签 / 划线 / 笔记」；拖把手跨行扩展（`longClick 400 800` 起选 → `drag 378 864 800 1100 700`，选区从 `sel=102-103` 扩到 `102-127`、终点把手随拖移到 `E=804,1203`，截图确认灰底覆盖两行、起点把手在上行终点把手在下行）；点「划线 — 笔记」面板回显完整选中文本（「“让我们来采访一下展馆主人金先生。」）与章节「zh-book / 第3章 盗神将至」，保存后正文下方出现绿色下划线；点「复制」菜单收起、选区色块保留。**通过。**

本轮修掉的两个真实缺陷（都在设备上先复现、修完复验）：① 长按落在元素末尾时 `start === end` 得到**零长选区**，`getRectsForRange` 拿不到矩形 → 屏幕上「有菜单但看不见选区、也抓不到把手」；`startCanvasSelectionAt` 现在会把起点回退一格。② 拖把手时端点跟手指走而不是跟把手走，且取位被单元素 clamp；改为记 `canvasHandleGrabOffsetX/Y` 再减 `radius` 回到行底做 `positionAt()`。

**验收④五种转场各连翻 20 页**：每改一次 `pageAnimation` 都 `aa force-stop` → `aa start` → 点书架进书，再连点右侧翻页 20 次。COVER(`0`) 到第 16 章 5/10；SLIDE(`1`) 到第 18 章 1/10；折页(`2`) 到第 18 章；FADE(`4`) 到第 20 章 2/10；滚动(`3`) 到第 22 章 8/9 `4.0%`。全程每帧都有完整正文，无整页空白、无末行裁切、无两页文字互相透出。滚动模式另验跨章：连点 12 次从第 4 章滚到第 5 章，`scrollOffset` 越界时正确换页并清选区。**通过。**

滚动模式修复前实测到两个真实缺陷（均已在画布侧修掉）：① 底部对齐位移让「当前页末行与下一页首行叠在同一处」；② `scrollOffset` 是相对当前页的偏移，进度条每换一页就打回 0。

**验收⑤阶段 D 拆分与死代码清理**：`ReaderPage.ets` 里 `getMarkingBackground` / `getMarkingDecorationType` / `getMarkingDecorationStyle` 三个只被 Span 分支用过的标记样式 helper 已删除；`readerCanvasArgb`、`readerCanvasHighlightDecoration`、`readerCanvasMarkingBackgroundArgb`、`readerCanvasMarkingDecoration`、`canvasHandleDistance`、`toDimension`、`getReaderTextGlyphCount` 七个纯函数搬到新建的 `ReaderCanvasStyleCodec.ets`（不再挂在 `this` 上）。文件按四块加分区横幅（画布渲染 / 分页 / 手势 / 菜单）并在 struct 顶部写明索引。`onTextSelectionChange` / `copyOption` / `ReaderGlyphSpan` / `ReaderPageTextLine` / `getReaderTextGlyphs` 的命中数全为 0，`bindSelectionMenu` 只剩一条解释历史行为的注释，确认无两套渲染并存。装机后 `uitest dumpLayout` 仍是 `Canvas=1`、无 `Scroll` 节点；长按选词 + 拖把手跨行复验通过。**通过。**

**未验 / 已知差异**：
- 折页在程序化翻页（点击翻页，非手势拖拽）下触点轨迹全程近水平，曲线弧度很浅，视觉上接近「左右半屏分界」；与上游 `programmaticX/Y` 同款轨迹，未额外调参。
- 受限于模拟器，只能验证点击翻页与长按选区两种输入；手势拖拽折页的跟手效果需真机补验。
- 页眉页脚、章节标题、书签角标仍由 ArkUI 绘制（不搬画布），与上游一致的只有正文层。

**复原**：`pageAnimation` 回 `0`（COVER）、`pageTouchSlop` 回 `500`；阅读设置其余键未改。

**改 prefs 的正确写法**：`re.sub(r'(key="%s" value=")[^"]*(")', ...)` 单键替换后必须 `xml.dom.minidom.parseString` 校验再推设备。本轮曾用 `re.sub(r'key="%s"[^/]*', ...)` 吞掉了 `/>` 的结尾斜杠，把 XML 写坏成 `//>`，应用把 `legado_reader_settings` 改名 `.broken` 并重置成 6 个键——**设备上的阅读进度与所有面板自定义值都会被清掉**。

## 2026-11-01 N 端 r317 深色模式收口复核：四条地基验收重新取证（纯验证，无代码改动）

r300–r316 十六批已把 [ZIP-THEME](parity/ZIP-THEME.md) 的 91 行推到「已接 81 / 未接 6 / 不适用 4」，剩余 6 行全部判「不接」。本节把任务书要求的地基四条在最终代码上重新取证一遍，避免结论停留在早期批次。

**复核环境**

- 设备 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`，HAP 由 `assembleHap` 产出后 `hdc install -r` 装入。
- 起点 prefs：`legado_theme` 里 `paletteIndex=2.000000`（柠檬）、`themeMode=1`（浅色）。

**四条地基验收**

| # | 验收项 | 操作 | 结果 |
| --- | --- | --- | --- |
| ① | 主题设置页点「深色」→ 全 App 变深 | 我的 `(1152,2660)` → 设置 `(290,2244)` → 外观 `(168,729)` → 主题模式行点「深色」`(1029,2002)` | 整屏变深：`(640,300)=(18,18,20)`、`(60,1200)=(22,19,12)`；prefs `themeMode` 由 `1` 变 `2` |
| ① | 同上，重启保持 | `aa force-stop io.legado.harmony` + `aa start -a EntryAbility -b io.legado.harmony` | 重进书架仍是深色：`(640,300)=(22,19,12)`、`(640,2600)=(68,68,68)` |
| ② | 阅读页日夜按钮改全局 `themeMode` | 书架点书封面 `(150,900)` 进阅读页 → 点正文中部 `(640,1300)` 唤出菜单 → 点底栏齿轮 `(1090,2542)` 打开阅读设置面板 → 「背景」行右侧月亮图标 `(1122,2120)` | prefs `themeMode` 由 `2` 变 `1`（浅色）；阅读页纸张与底栏同时变浅 `(640,1000)=(88,112,90)`；返回书架后整页变浅 `(640,300)=(255,250,238)`、`(640,2200)=(255,250,238)` |
| ③ | 「跟随系统」跟随系统深浅 | r300 已验（见本文件 r300 节验收③），本轮未重跑 | 沿用 r300 结论 |
| ④ | prefs 读到 `themeMode` 三值 | `hdc shell "cat .../preferences/legado_theme"` | `string key="themeMode">2` → `1`，与界面同步变化 |

**踩坑（本轮新增）**

- 阅读页菜单在**深色纸色下几乎不可见**：`b.jpeg` 里顶栏 `#111217`、底栏同色，肉眼与正文的 `#000000` 混在一起，逐行亮度扫描才看出 137–520 与 2100–2700 两段有内容；判断菜单是否弹出不能靠截图肉眼看，要把截图整体提亮 5–6 倍再看，或直接比对 `uitest dumpLayout` 的节点数（弹出前后 82 → 82 时说明**没弹**）。
- `uitest dumpLayout` 对菜单里的图标按钮不暴露 text/description，只能靠提亮截图定位；底栏齿轮在 `(1090,2542)`、阅读设置面板「背景」行的月亮图标在 `(1122,2120)`。
- 阅读页单次点击正文中部偶尔不弹菜单（`handleReaderTapAt` 有 90ms 去抖 + 100ms `setTimeout`），连点或稍等再截图即可。

**结论**

四条地基验收全部成立。配合 ZIP-THEME 的 91 行盘面（无裸「未接」行、剩余 6 行均判「不接」并各附理由）与 r300–r316 每批的 `assembleHap` 记录，深色模式（`themeMode`）与主题配置（`themeConfig`）两个类别的落地工作到此收口。

## 2026-11-01 N 端 r316 深色模式阶段三：主题包管理（A12、B1–B12）与 themeConfig.json 导出（F5）

**改动**

- 新建 `entry/src/main/ets/data/ThemePackageRepository.ets`（1214 行）：主题包清单/落盘/打包/解包/资产/迁移。常量 `THEME_PACKAGE_FORMAT_VERSION = 1`、`THEME_MANIFEST_PATH = 'manifest.json'`、`SAVED_THEME_DIR = 'saved_themes'`、`MAX_THEME_ENTRY_COUNT = 4096`、`MAX_THEME_ENTRY_BYTES = 64 * 1024 * 1024`、`MAX_THEME_TOTAL_BYTES = 512 * 1024 * 1024`；资产 key 7 个（`background.light`/`background.dark`/`container.large.light`/`container.large.dark`/`container.item.light`/`container.item.dark`/`font.app`）；`ThemePortableConfig` 63 字段（对齐上游 `ThemeExportData` 中有本地对应功能的部分）；静态方法 `saveTheme`/`deleteSavedTheme`/`renameSavedTheme`/`readSavedTheme`/`loadSavedThemes`/`exportCurrentTheme`/`exportSavedTheme`/`importPackage`/`importLegacyJson`/`hasLegacySavedThemes`/`migrateLegacySavedThemes`/`uniqueSavedThemeName`/`validateExtracted`。
- 新建 `entry/src/main/ets/pages/ThemeManagePage.ets`：`CollapsingSettingsHeader` + 五个入口（保存当前设置 / 导出当前主题 / 导入主题包 / 导入旧版主题配置 / 迁移旧版主题，最后一项仅 `hasLegacyThemes` 时显示）+ 搜索框 + 已存主题列表（日/夜各 3 个 12dp 色点 + 应用/编辑/导出/删除）+ 底部命名面板（保存与重命名共用）。
- 新建 `entry/src/main/ets/data/ThemeConfigStore.ets`：`ThemeConfigEntry`（对齐上游 `ThemeConfigStore.Config` 8 字段）、`defaultThemeConfigs()` 内置 4 套（默认/典雅蓝/黑白/A屏黑）、`parseThemeConfigs`/`themeConfigsToJson`/`loadThemeConfigs`/`saveThemeConfigs`/`addThemeConfig`/`buildCurrentThemeConfigs`/`upThemeConfig`/`currentThemeConfig`。
- `entry/src/main/ets/model/Book.ets`：`ProfileRoute` 加 `APP_THEME_MANAGE = 'appThemeManage'`。
- `entry/src/main/ets/pages/ThemeSettingsPage.ets`：`onOpenThemeManage` prop；「主题管理」由 `onUnavailableAction('主题包管理尚未迁移')` 改为 `onOpenThemeManage()`。
- `entry/src/main/ets/pages/Index.ets`：`isProfileSettingsPage` 白名单加 `APP_THEME_MANAGE`；新增 `applyThemePackage(patch, assets)`、`applyThemePackageAssets(assets)`、`themePackageSource()`；渲染分支接 `ThemeManagePage`。
- `entry/src/main/ets/data/BackupRepository.ets`：`createBackup` 签名加 `paletteIndex`/`customTheme` 两参（现 8 参），未忽略 `themeConfig` 时写出 `themeConfig.json`；恢复侧遇 `themeConfig.json` 解析校验后落盘并 `upThemeConfig`。

**与上游的差异**

- 资产只认本地有对应功能的 7 类（上游 17 类，缺 10 个导航图标与封面图集——本地 `grep navIcon|coverAlbum` 全仓 0 命中），导入时计数提示「N 个本地不支持的资源已忽略」。
- B8「编辑已存主题」本地只改名、不改色位：上游 `EditThemeSheet.kt`（403 行）是完整编辑器，本地颜色位编辑已有一套 `pages/CustomThemePage.ets`，在主题包层再复制一份会让色位 UI 分叉。
- B4 不实现混淆版 v1 JSON（`parseObfuscatedThemeV1`）：本地从未发布过该格式，无历史数据。
- F5 只写 `MD3-Day`/`MD3-Night` 两条（上游 `configList` 是「内置 4 套 + 用户 `addConfig` 过的」，本地无 `addConfig` 入口）；内置 4 套保留在 `defaultThemeConfigs()` 供回落。
- 保存/重命名用页面底部固定输入面板，不是对话框：ArkUI 的 `showAlertDialog` 不能带输入框。

**验收（模拟器 127.0.0.1:5555，`assembleHap` 通过后 `hdc install -r`）**

| 项 | 操作 | 结果 |
| --- | --- | --- |
| A12 入口 | 外观页上滑 → 点「主题管理」 | 进入「主题包」页，五个入口与空态提示全部渲染 |
| B1 保存 | 点「保存当前设置」→ 面板预填「我的主题」→ 保存 | 列表出现该项；`files/saved_themes/theme_%E6%88%91%E7%9A%84%E4%B8%BB%E9%A2%98/manifest.json` + `assets/…` 落盘 |
| B2 导出当前主题 | 点「导出当前主题」→ 保存 | zip 内 `manifest.json 1861` / `assets/container/item/light.jpg 130586` / `assets/container/large/light.jpg 130586`，层级正确 |
| B3 导入主题包 | 导入 `appTheme='3'` 的包 | prefs `paletteIndex=3`、`themeMode=1`、`fontScale=10`，界面立刻换黑白浅色 |
| B4 导入旧版 JSON | 导入 `legacy-theme.json` | prefs `paletteIndex=2`、`themeMode=1`、`topBarButtonStyle=plain`，换柠檬配色 |
| B5 迁移旧版主题 | `saved_themes/` 有 `.json` 时入口出现 | 入口条件显示正确；本机 shell 对 `files/` 无写权限，未能构造 `.json` 做真机迁移 |
| B6 列表与搜索 | 存 2 套 → 搜索框输入「NewTheme 2」 | 列表从 2 项过滤到 1 项 |
| B7 应用 | 点「应用」→ 确认框 → 应用 | prefs `paletteIndex` 由 3 回到存盘时的 1、`themeMode` 回到 2 |
| B8 编辑改名 | 点「编辑」→ 改名 `NewTheme` → 保存 | 目录变 `theme_…%20NewTheme`、列表显示「我的主题 NewTheme」 |
| B9 导出已存主题 | 点「导出」 | 保存对话框预填「我的主题 NewTheme.zip」，zip 内 `manifest.json 1717`（该主题无资产） |
| B10 删除 | 点「删除」→ 确认框 → 删除 | `saved_themes/` 清空、页面回到空态提示 |
| F5 备份 | 备份到本地 → 解压 zip | 含 `themeConfig.json 304`，内容为 `MD3-Day`/`MD3-Night` 两条且颜色与当前配色一致 |
| F5 恢复 | 恢复该 zip → 预览底部「导入此 ZIP」 | `files/themeConfig.json` 落盘 304 字节；预览显示「themeConfig.json 2 条」 |

**踩坑**

- `zlib.compressFiles(files, zipPath, {})` 会把每个文件平铺到 zip 根，`assets/container/item/light.jpg` 与 `assets/container/large/light.jpg` 都变成 `light.jpg` 互相覆盖；改用 `zlib.compressFile(directory, zipPath, {})` 压整个目录才保留层级。
- 文件选择器给的 `file://` uri 不能直接喂 `fileIo.readTextSync`（只认沙箱路径，报 `No such file or directory`），必须先 `copyFileSync(fd, 临时路径)`。
- 便携配置里调色板字段叫 `appTheme`（对齐上游 `ThemeExportData.appTheme`），不是 `paletteIndex`；改错字段名时导入「看起来成功」但配色不动。
- `DocumentViewPicker` 目标文件已存在时提示重名且不会覆盖，必须先删旧文件。
- `hdc shell` 是 `uid=2000(shell)`，对 `files/`、`cache/`、`files/saved_themes/` 无写权限（只有 `preferences/` 可写，`run-as` 不存在），构造测试数据只能走应用自身入口或 `hdc file send` + 文件选择器。

**未验**

- B5 迁移旧版主题的真机执行（受上面 shell 权限限制，只验证了入口条件与代码路径）。
- 主题包跨设备导入（同一台设备上导出再导入已验）。

## 2026-11-01 N 端 r315 深色模式阶段二：自定义主题配色（A6）

**改动**

- 新建 `entry/src/main/ets/data/CustomThemeColors.ets`：`CustomThemeColorSet`（`primary`/`secondary`/`primaryText`/`secondaryText`/`background`/`labelContainer`，空串 = 未设置，对应上游 Int 0）、`CustomThemeSnapshot`（`enableDeepPersonalization`/`paletteStyle`/`customContrast`/`materialVersion`/`seedColorDay`/`seedColorNight`/`day`/`night`）、三张取值表 `CUSTOM_PALETTE_STYLES`（9 项）/`CUSTOM_CONTRASTS`（3 项）/`CUSTOM_MATERIAL_VERSIONS`（2 项）与中文标签、`SLOT_FALLBACK`（= 上游 `AppTheme.kt:110-121`）、`CUSTOM_OUTLINE = '#79747E'`；函数 `normalizeCustomColor`、`defaultCustomThemeSnapshot`、`normalizeCustomThemeSnapshot`、`resolveCustomColorSet`（夜间未设回落日间）、`hasCustomColor`、`buildCustomPaletteColors`（6 色位 → 本地 8 语义色位）、`resolveCustomPaletteColors`（种子色全空返回 `undefined`）。
- `entry/src/main/ets/data/ThemePalette.ets`：新增 `applyThemeColors(context, index, themeMode, customColors)`，有自定义色优先，否则回落 `resolvePaletteColors`。
- `entry/src/main/ets/data/ThemeSettingsRepository.ets`：`ThemeSnapshot` 加 `customTheme: CustomThemeSnapshot`（上游 16 个平铺键合成单键存 JSON）；`load`/`save` 各一处读写；新增导出 `parseCustomThemeSnapshot(raw)`。
- `entry/src/main/ets/pages/CustomThemePage.ets`（新建）：`CollapsingSettingsHeader` + 分组卡片；`@State editingSlot` 用 -1 / 0..5 / 6..11 / 12 / 13 区分关闭、日间六项、夜间六项、两个种子色；底部固定「选择颜色」面板（「重置」「保存」+ 48dp 预览块 + hex `TextInput` + 提示文案）。
- `entry/src/main/ets/pages/ThemeSettingsPage.ets`：`paletteIndex === 12` 时于「主题风格」之前插入「自定义颜色」行，摘要由 `customColorSummary()` 生成。
- `entry/src/main/ets/model/Book.ets`：`ProfileRoute` 加 `APP_CUSTOM_THEME = 'appCustomTheme'`。
- `entry/src/main/ets/pages/Index.ets`：`@State themeCustomColors`、`saveCustomTheme()`、`isProfileSettingsPage` 白名单、渲染分支，`applyThemeMode` 在 `normalizedIndex === 12` 时改走 `applyThemeColors`。

**与上游的差异**

- 上游 `ColorPickerSheet` 用 8×12 色环任意取色，本地 SDK 无 `ColorPicker` 组件（全仓与 SDK 检索均零命中），改成「hex 输入 + 48dp 预览块 + 重置 + 保存」，能力边界对齐上游的 `hexInput`/「重置」/「保存」三项。
- 上游种子色模式用 `CustomColorScheme` 做 HCT 生成整套 45 色位，ArkUI 无 HCT 生成器（`hct`、`materialkolor` 检索零命中），本地只把种子色落到 `primary`、其余 7 位用调色板表兜底。
- 上游 16 个平铺 prefs 键，本地合成单键 `customTheme` 存 JSON。

**验收**

| # | 操作 | 期望 | 结果 |
| --- | --- | --- | --- |
| 1 | 外观页 `paletteIndex=12` | 出现「自定义颜色」行 | 通过：`[112,1739][392,1805]`，摘要「用种子色生成整套配色」 |
| 2 | 进入自定义颜色页（种子色模式） | 渲染开关 + 日夜两个种子色 + 三个下拉 | 通过：「使用色板生成颜色」开关 on、「种子色（日间）」「种子色（夜间）」「色板风格=柔和」「对比度=默认」「Material 版本=Material 3 (2021)」 |
| 3 | 种子色（日间）输入 `#FF8800` 保存 | prefs 写入、行内显示 hex + 色块 | 通过：`seedColorDay:"#FF8800"`，行右侧 `#FF8800` + 橙色圆点 |
| 4 | 关闭「使用色板生成颜色」 | 深度个性化开，出现「白天」「夜间」各 6 项 | 通过：12 行全部渲染（主题色/次要主题色/主要字体色/次要字体色/背景色/标签容器色） |
| 5 | 白天·主题色设 `#FF8800` 保存 | 整 App 立刻换色 | 通过：`enableDeepPersonalization:true`、`day.primary:"#FF8800"`，底色 `(254,247,255)`、强调色 `(255,131,0)` |
| 6 | 夜间·主题色设 `#00FF88` 保存 | 暗色下强调色变绿 | 通过：`night.primary:"#00FF88"`，强调色 `(2,255,136)` |
| 7 | 白天·背景色设 `#FFCC00` 保存 | 整屏底色变黄 | 通过：`day.background:"#FFCC00"`，整屏底色 `(255,204,1)` |
| 8 | 杀进程重启 | 颜色保持 | 通过：重启后底色仍 `(255,204,1)` |
| 9 | `paletteIndex` 改 1 后重启 | 「自定义颜色」行消失、配色回草野 | 通过：行不再渲染，底色 `(17,19,14)` |

**踩坑**

- `bindMenu` 用参数化的 `@Builder Menu` 报 `Error Message: No overload matches this call. Argument of type 'MenuAttribute' is not assignable to parameter of type 'boolean'.`，改用 `bindMenu(MenuElement[], { placement: Placement.Bottom })` 后通过。
- `@Prop` 对象默认值不能调函数，只能内联字面量（`customTheme` 在 `ThemeSettingsPage` 与 `CustomThemePage` 两处都是内联默认对象）。
- `uitest uiInput inputText` 必须带坐标（`inputText <x> <y> <text>`），不带坐标报 `Missing parameter`。
- 改 prefs 里的数值键要按 `key="paletteIndex" value="1.000000"` 匹配，用 `name="..."` 匹配不到。

**未验**

- 只在亮色下逐项验证了六色与种子色；暗色下只验了「夜间·主题色」一项。
- 色板风格 / 对比度 / Material 版本三个下拉只验了默认值渲染，未逐个切换验证（ArkUI 无 HCT，切换对配色无可见影响）。

**复原**

- `paletteIndex` 已从 12 改回 1，`customTheme` 保留用户值（不影响非 12 号主题）。

## 2026-11-01 N 端 r314 深色模式阶段二：主题配色选择 14 套（A2）

**改动**

- 新建 `entry/src/main/ets/data/ThemePalette.ets`（261 行）：`ThemePaletteColors` 10 字段（8 个换肤色位 + 2 个只供色块预览的 `secondary`/`tertiary`）、`ThemePaletteDefinition`、`THEME_PALETTE_MIN = 0`/`THEME_PALETTE_MAX = 13`、`DEFAULT_LIGHT`/`DEFAULT_DARK`（= `resources/base|dark/element/color.json` 现值）、`THEME_PALETTES` 14 套（中文名对齐 `values-zh-rCN/arrays.xml:160-175`，色值由上游 12 个 `ui/theme/colorScheme/*ColorScheme.kt` 抽取 8 个语义位）、`normalizePaletteIndex`、`themePaletteName`、`resolvePaletteColors`、`publishPaletteColors`、`applyPalette`。
- `entry/src/main/ets/pages/Index.ets`：`applyThemeMode` 里 `ThemeModeResolver.apply(...)` 之后加 `applyPalette(context, normalizePaletteIndex(paletteIndex), themeMode)`（:2824）；`ThemeSettingsPage` 与 `OnboardingPage` 的调用各补一个 `readerNightMode: this.readerNightMode`。
- `entry/src/main/ets/pages/ThemeSettingsPage.ets`：`paletteColor`/`paletteArcColor`/`paletteCenterColor` 三个函数查 `THEME_PALETTES`；调色板行由 `Row(){ForEach([0..4])}` 改横向 `Scroll` + `ForEach(THEME_PALETTES)`；`ThemePaletteItem` 重写为上下两半圆 + 中心 `primary` 圆点 + 选中 34dp 圆与 ✓；顶部手机模型预览的两处取色改用 `themeColorAccent`。
- `entry/src/main/ets/pages/OnboardingPage.ets`：`paletteSurface`/`paletteCenter` 查表，`ForEach(THEME_PALETTES)` 渲染 14 项。
- `entry/src/main/ets/data/ThemeSettingsRepository.ets`：`paletteIndex` 读写两侧的 `Math.max(0, Math.min(4, ...))` 换成 `THEME_PALETTE_MIN/MAX`。
- 35 个页面/组件文件的 8 个 `theme_*` 颜色资源引用（1102 处 / 36 文件 / 155 struct）由 `$r('app.color.theme_*')` 改成 422 个 `@StorageProp('themeColor*')` 订阅 AppStorage 广播。

**与上游的差异**

- 动态取色（`appTheme == "0"`）在本平台无对应能力：SDK `sdk/default/openharmony/ets/api` 下 `dynamicColor|DynamicColor|Monet` 零命中，本地回落 `DEFAULT_LIGHT`/`DEFAULT_DARK`。
- 自定义配色（`appTheme == "12"`）同样回落默认，A6 另接。
- 上游 `ThemeEngine.getColorScheme` 走 Compose CompositionLocal 重建整套 `ColorScheme`；本地走「`Index.ets` 一个写入点 → AppStorage → 各 struct `@StorageProp` 订阅」，与 r308 `themeCardRadius`、r309 `themePureBlack`、r310 `themeAppBackground` 同一套机制。
- 上游每套 45 个 Material 色位，本地只落 8 个（其余色位全仓无引用）。

**验收**

| 项 | 操作 | 期望 | 实际 |
| --- | --- | --- | --- |
| 14 项齐全 | 外观页调色板行横向滑动，逐屏 `uitest dumpLayout` | 14 个中文名全部出现且顺序与上游一致 | 依次 dump 到「动态取色/草野/柠檬/黑白/电子书」→「黑白/电子书/晴空/八月/新浪潮」→「八月/新浪潮/春/千禧年/隐海修会」→「隐海修会/乐队/自定义/透明」 ✅ |
| 亮色 + 草野 | 点第 2 个色块 | 页面底色与强调色变草野 | `page bg (231,233,222)`、`accent (77,102,45)`；prefs `paletteIndex = 1` ✅ |
| 亮色 + 柠檬 | 点第 3 个色块 | 换成柠檬底色 | `page bg (238,232,218)`；prefs `paletteIndex = 2` ✅ |
| 暗色 + 草野 | 切深色 | 草野的 darkScheme 生效 | `page bg (42,43,37)`、`accent (177,210,141)` ✅ |
| 亮色 + 透明 | 滑到最后一格点选 | 底色纯白、强调色纯黑 | `page bg (255,255,255)`、`accent (0,0,0)`；prefs `paletteIndex = 13` ✅ |
| 暗色 + 透明 | 切深色 | 强调色反转为白 | `accent (255,255,255)`，与上游 `TransparentColorScheme` 的 `primary` 亮 `#000000` / 暗 `#FFFFFF` 一致 ✅ |
| 整屏换肤 | 点色块前后截图比对 | changed px 远大于色块本身面积 | `ImageChops` + numpy 阈值 10，changed px **798332** ✅ |
| 自定义项 | 点「自定义」 | 回落内置默认配色 | `paletteIndex = 12`，页面回到默认色 ✅ |
| 重启保持 | 杀进程重进 | 仍停在草野 + 深色 | 书架页 `bg (17,19,14)`、外观页 `bg (42,43,37)`，prefs `paletteIndex = 1`/`themeMode = 2` ✅ |

**踩坑**

1. **AppStorage 广播键必须与 `@StorageProp` 键逐字一致**。第一版 `publishPaletteColors` 按上游字段名广播 `themeColorPrimary`/`themeColorOnSurface`/…，而 130 个 struct 的 `@StorageProp` 是按 8 个 `theme_*` 资源命名的（`themeColorTextPrimary` 等）——键名对不上，点色块 prefs 变了、界面完全不变（changed px 只有 51726，全是色块自己）。改成按资源映射（`primary`→`themeColorAccent`、`onSurface`→`themeColorTextPrimary`、`onSurfaceVariant`→`themeColorTextSecondary`、`outline`→`themeColorTextTertiary`、`surface`→`themeColorSurfacePrimary`、`surfaceContainerLow`→`themeColorSurfaceSecondary`、`surfaceContainer`→`themeColorSurfaceTertiary`、`surfaceContainerHigh`→`themeColorSurfaceElevated`）后同一动作 changed px 798332。
2. 生成脚本里 `SLOTS` 少了 `PREVIEW` 两项，`emit_colors` 漏出 `secondary`/`tertiary`，编译报 `Type '{...}' is missing the following properties from type 'ThemePaletteColors': secondary, tertiary`。
3. `uitest uiInput click` 要落在 56×56 色块圆内：点 `(448,2382)`（标题行）无效，点 `(448,2312)` 才命中。

**未验**

- 只逐套验了草野、柠檬、透明、自定义四套 + 默认（动态取色）；黑白/电子书/晴空/八月/新浪潮/春/千禧年/隐海修会/乐队 9 套只验了「色块在列表里」，没逐套截图比对底色。
- 未验墨水屏（`appTheme == "4"`）的隐藏逻辑——本地无 `showEInkTheme` 概念，见 F8。

## 2026-11-01 N 端 r313 深色模式阶段二：应用字体（A5）、切换图标改判不适用（A8）

**改动**

- 新建 `entry/src/main/ets/data/AppFontSettings.ets`：`APP_FONT_EXTENSIONS = ['.ttf', '.otf', '.ttc']`、`APP_FONT_FAMILY = 'LegadoAppFont'`、`normalizeAppFontPath()`（非三个扩展名之一返回空串）、`appFontDisplayName()`。
- `entry/src/main/ets/data/ThemeSettingsRepository.ets`：`ThemeSnapshot` 53 → **54 字段**，新增 `appFontPath: string`；`load()` 的 defaults/读取/归一与 `save()` 的 `store.put` 各补一处。
- `entry/src/main/ets/pages/Index.ets`：`@State themeAppFontPath`；`restoreOnboarding()` / `resetThemeDefaults()` / `saveThemeSettings()` 各补一处；新增 `pickThemeAppFont()`（`picker.DocumentViewPicker`，`fileSuffixFilters = ['字体|.ttf', '字体|.otf', '字体|.ttc']`，复制到 `${context.filesDir}/fonts/app_font_${Date.now()}${ext}` 并校验 `statSync(target).size > 0`）、`clearThemeAppFont()`、`pruneThemeAppFonts(directory, keep)`（只删 `app_font` 前缀）、`applyThemeAppFont()`（`this.getUIContext().getFont().registerFont({ familyName: APP_FONT_FAMILY, familySrc: 'file://' + path })` + `context.getApplicationContext().setFont(APP_FONT_FAMILY)`，路径为空时 `setFont('')`）；`applyThemeFontScale()` 末尾串一次 `applyThemeAppFont()`，使启动与改字号时都重建字体。
- `entry/src/main/ets/pages/ThemeSettingsPage.ets`：「字体设置」由 `onUnavailableAction` 改为可展开组——行摘要 `appFontSummary()`（未选显示「系统默认字体」，已选显示文件名），展开后「选择字体文件」（detail「支持 .ttf / .otf / .ttc」）与「恢复系统字体」（detail「清除已选择的应用字体」）。
- 文档：`docs/parity/ZIP-THEME.md` 的 A5 转 `已接`、A8 改判 `不适用` 并补检索证据；`docs/KNOWN-ISSUES.md` 的 KI-TH-A4 与「排期分布」同步；`docs/parity/STATUS.md` 的 `themeConfig` 行改 48 已接 / 22 未接 / 2 不适用。

**与上游的差异**

1. 上游 `FontSelectSheet`（`ThemeConfigScreen.kt:948`）列出私有目录里已导入的多个字体供二次选择；本地每次只能重新选文件——`DocumentViewPicker` 无法回读 `filesDir` 生成可点列表。已记入对照表 A5 差异说明。
2. 上游靠 `base/AppContextWrapper.kt` 改写 `Configuration` 换字体；本地走 `UIContext.getFont().registerFont` + `ApplicationContext.setFont`（`ApplicationContext.d.ts:481`，要求窗口已创建且 `loadContent` 之后调）。
3. 复制与清理逻辑逐条对齐：`ThemeConfigViewModel.kt:555` 的 `substringAfterLast('.', "ttf")` 对应 `APP_FONT_EXTENSIONS` 校验，`:582` 的 `pruneCopiedFonts(keep = target)` 对应 `pruneThemeAppFonts`，`:589` 的 `clearAppFont()` 清路径后一并 prune 也照做。
4. A8 切换图标判「不适用」：Android 靠预置 `<activity-alias>` + `PackageManager.setComponentEnabledSetting`；HarmonyOS NEXT 的 `module.json5` 只允许一个 `abilities` 图标，SDK 里 `setAppIcon`/`changeAppIcon`/`updateAppIcon` 在 `sdk/default/openharmony/ets/api` 下零命中，`@ohos.bundle.launcherBundleManager.d.ts` 只有只读的 `getLauncherAbilityInfoSync`，`@ohos.enterprise.applicationManager.d.ts` 只有需企业 MDM `admin: Want` 的 `addHideLauncherIcon`/`removeHideLauncherIcon`。

**验收**（模拟器 `127.0.0.1:5555`，API 26，包 `io.legado.harmony`，测试字体 `C:\Windows\Fonts\Candara.ttf` 经 `hdc file send` 放到 `/storage/media/100/local/files/Docs/Documents/font-test.ttf`）

| 项 | 操作 | 期望 | 结果 |
| --- | --- | --- | --- |
| A5 选择字体 | 外观页上滑 1 次 → 点「字体设置」`(400,1560)` 展开 → 点「选择字体文件」`(400,1770)` → 浏览 `(783,290)` → 我的手机 `(640,897)` → Documents `(244,1052)` → `font-test.ttf` `(244,1250)` | 行摘要变文件名；prefs 写入；字体文件被复制 | 通过：摘要变 `app_font_1793536581141.ttf`；prefs `appFontPath` = `/data/storage/el2/base/haps/entry/files/fonts/app_font_1793536581141.ttf`；`files/fonts/` 下 242012 字节 |
| A5 旧副本清理 | 选第二次字体（`app_font_1793536505517.ttf`）后查目录 | 只剩最新一个 | 通过：目录里只有 `app_font_1793536505517.ttf` |
| A5 字体生效 | 同一页面开字体 / 关字体各截一张（重启使 `setFont` 重新执行） | 字形不同 | 通过：`ImageChops` bbox `(56,1583,1224,2657)`、changed **300873** |
| A5 恢复系统字体 | 点「恢复系统字体」`(400,1985)` | prefs 置空、字体副本被删、字形回落 | 通过：`appFontPath` 变空串、`files/fonts/` 目录清空 |
| A5 重启保持 | 杀进程重启 | 字体仍生效 | 通过：重启后 `files/fonts/` 仍有当前副本、prefs 仍有路径、渲染仍为自定义字形 |
| A8 入口保留 | 点「切换图标」`(400,2440)` | 提示未迁移，不崩溃 | 通过：`onUnavailableAction('启动图标设置尚未迁移')` |

**踩坑**

1. 首次实现 `clearThemeAppFont()` 只清 prefs 不删文件，与上游 `:589` 的 `pruneCopiedFonts()` 不一致——补 `this.pruneThemeAppFonts(\`${context.filesDir}/fonts\`, '')` 后才对齐。
2. 文件选择器进入后默认停在「最近」，且该 tab 下**不显示** `hdc file send` 放进去的文件（显示「没有文件」），必须切「浏览」→「我的手机」→「Documents」才看得到。
3. `applyThemeAppFont()` 必须挂在 `applyThemeFontScale()` 之后串行调用——`registerFont` + `setFont` 要求窗口已创建且页面已 `loadContent`，启动时只能排在那之后。

**复原**

点「恢复系统字体」，或 `hdc shell` 把 prefs `legado_theme` 里的 `appFontPath` 置空后重启；`files/fonts/` 下的 `app_font*` 副本可一并删除。

**未验项**

1. `.otf` / `.ttc` 两种扩展名未实测（只验了 `.ttf`）。
2. 中文字形未验——Candara 无中文字形，中文回落系统字体，只在英文字符上比对到差异。
3. A8 无验收（平台无该能力）。

## 2026-11-01 N 端 r312 深色模式阶段二：顶栏与底栏、控件模糊、渐变模糊（A17/A30/A31）

本轮把 [深色模式对照表](parity/ZIP-THEME.md) 的 A17（顶栏与底栏 13 个键）、A30（启用控件模糊）、A31（启用渐变模糊）三行从 `未接` 转为 `已接`。

**改了什么**

1. 新建 `entry/src/main/ets/data/TopBottomBarSettings.ets`：`TOP_BAR_BUTTON_STYLES` 五档（`plain`/`tonal`/`outlined`/`glass`/`liquid`）与 `topBarButtonStyleLabel`（普通/填充/描边/半透明/液态玻璃，逐条对齐上游 `values-zh-rCN/arrays.xml:226-232`）；`TopBottomBarSnapshot` 15 字段；7 个 `normalize*`；`resolveBarBackgroundColor` 按上游 `GlassDefaults.glassColor()` + `AppNavigationBar.kt:60` 合成（未开模糊用底色，开了先把底色压到 `blurAlpha` 再乘 `opacity`，结果 `>= 0.999` 时返回空串以保持组件资源色）；`resolveTopBarBackground` / `resolveBottomBarBackground` / `resolveBottomBarCornerRadius`。
2. `entry/src/main/ets/data/ThemeSettingsRepository.ets`：`ThemeSnapshot` 从 38 扩到 **53 字段**（+15），`load()` / `save()` 逐键同步。
3. `entry/src/main/ets/pages/Index.ets`：新增 15 个 `@State`、`topBottomBarSnapshot()`、`publishTopBottomBarStyle()`（广播 `themeTopBarBackground`/`themeBottomBarBackground`/`themeTopBarBlurRadius`/`themeBottomBarBlurRadius`/`themeBottomBarRadius`）与 15 个 `selectTheme*` 回调；底栏渲染改成 `if (this.themeShowBottomView && ...)`，按 `useFloatingBottomBar` 改宽度与圆角，按合成色设底色，按 `enableBlur` 挂 `backdropBlur`。
4. `entry/src/main/ets/pages/ThemeSettingsPage.ets`：「模糊效果」两项改真回调；「顶栏与底栏」由 `ThemeSettingsOption` 改为可展开组，13 项全部接上（使用折叠应用栏 / 顶栏按钮样式 / 合并顶栏按钮 / 显示导航栏 / 悬浮底栏 / 液态玻璃 / 底栏模糊强度 / 顶栏与底栏模糊半径 / 顶栏与底栏模糊透明度 / 顶栏与底栏不透明度），并按 `enableBlur` 与 `useFloatingBottomBar` 决定显示哪几项。
5. 顶栏底色消费端：`entry/src/main/ets/components/CollapsingSettingsHeader.ets`（12 个设置子页）+ `HomePage.ets`/`SearchPage.ets`/`ThemeSettingsPage.ets` 三处内联 header，各加两个 `@StorageProp` 与 `.backgroundColor(...)` + `.backdropBlur(...)`。（**r343 后已收敛**：顶栏统一到 `entry/src/main/ets/components/TopBar.ets` 的 `AppTopBar`，上述组件与三处内联 header 各自订阅 `themeTopBarBackground`/`themeTopBarBlurRadius` 的写法已不存在。）

**与上游的差异**（已写进对照表 A17/A30/A31 三行）

1. 上游 `hazeSource`/`hazeEffect` 是跨组件采样（顶栏采样下方滚动内容做毛玻璃），ArkUI `backdropBlur` 只采样组件自身背后的内容——语义近似而非等价。上游 `enableBlur` 影响 6 处（含内容卡片），本地只作用于顶栏与底栏。
2. A31 的 `HazeProgressive.verticalGradient(1f, 0f)` 在 ArkUI 无等价物（`backdropBlur` 不支持渐变梯度），本地只落盘并参与摘要文案，**不产生可见渐变**。
3. `useFlexibleTopAppBar` 只落盘不改折叠行为（本地顶栏本就是固定高度 + `collapsedHeader` 折叠）；`topBarButtonStyle` 五种样式只落盘不改按钮外观。
4. 上游是独立 sheet，本地用可展开组承接。

**验收**（模拟器 127.0.0.1:5555 / API 26 / 包 `io.legado.harmony`；构建 `BUILD SUCCESSFUL in 40 s 836 ms` / `36 s 858 ms` / `38 s 448 ms`）

| # | 设备操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| 1 | 外观 → 主界面组 →「顶栏与底栏」→ 关「显示导航栏」→ 重启 | 底栏消失 | 通过：`(640,2700)` 由 `(255,255,255)` 变 `(245,246,248)`（页面底色） |
| 2 | 「顶栏按钮样式」→ 选「液态玻璃」 | prefs `topBarButtonStyle=liquid` | 通过：菜单五项文案为普通/填充/描边/半透明/液态玻璃，选中后 prefs 变 `liquid` |
| 3 | 开「悬浮底栏」 | 底栏变胶囊 | 通过：`.pwork/float.jpeg` 底栏左右留出页面底色（`x=10`/`x=1270`），`x=60`/`x=1220` 为卡片描边 |
| 4 | prefs `bottomBarOpacity=40` → 重启 | 底栏底色变淡 | 通过：`(255,255,255)`→`(249,250,252)` |
| 5 | prefs `topBarOpacity=40` → 重启 → 进外观页 | 顶栏底色变淡 | 通过：顶栏像素 `(16,15,13)`→`(107,107,107)`，`ImageChops` bbox `(0,56,1280,616)`、changed 616208 |
| 6 | 拖「顶栏模糊半径」滑块 | prefs `topBarBlurRadius` 变化 | 通过：`24.000000`→`7.000000`（`uitest uiInput swipe 200 2334 400 2334 800`） |
| 7 | 开「启用控件模糊」 | prefs `enableBlur=true`、出现「启用渐变模糊」行 | 通过：prefs 变 `true`，顶栏组摘要变「模糊 24/8」 |
| 8 | 开/关「启用控件模糊」对比截图 | 顶栏与底栏出现毛玻璃 | 通过：`ImageChops` bbox `(0,2511,1280,2832)`、changed 395714（变化集中在底栏） |
| 9 | 开「启用渐变模糊」 | prefs `enableProgressiveBlur=true` | 通过：prefs 变 `true` |

**踩坑**

1. `ThemeSettingsPage.ets` 的头部当时是**页面内联写的**（不是 `CollapsingSettingsHeader` 组件；该页自 r343 起已改用 `CollapsingSettingsHeader`，`pages/ThemeSettingsPage.ets:458`），第一版漏改，导致 `topBarOpacity` 改了但截图 `ImageChops` changed 为 0。补三处内联 header（`HomePage`/`SearchPage`/`ThemeSettingsPage`）后才生效——**改广播式主题键时，要先把所有消费点找全，组件与内联两套都要覆盖**。
2. `uitest uiInput swipe` 拖 Slider 必须从轨道内起手且距离适中：`swipe 120 y 1100 y 700` 无效，`swipe 200 y 400 y 800` 才落到滑块上。
3. `uitest uiInput click` 落在 Toggle 上偶发第一次无效（r308 的「关闭设置分组圆角」也是第二次才生效），一律以 prefs 变值为准。

**复原**：`topBarOpacity`/`bottomBarOpacity` 回 `100.000000`、`topBarBlurRadius` 回 `24.000000`、`bottomBarBlurRadius` 回 `8.000000`、`topBarButtonStyle` 回 `tonal`、`showBottomView`/`useFloatingBottomBar` 回 `true`/`false`、`backgroundImage` 清空、`fontScale` 回 `10.000000`、`enableProgressiveBlur` 回 `false`。

**未验**：液态玻璃效果（`useFloatingBottomBarLiquidGlass`）与底栏模糊强度滑块只确认落盘，未做像素级比对；顶栏按钮五档样式的外观差异未验（本地未实现样式渲染）。

## 2026-11-01 N 端 r311 深色模式阶段二：首页与导航、预见性返回、共享元素动画（A9/A10/A14）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`assembleHap` 两次 `BUILD SUCCESSFUL`（`2 s 62 ms` / `35 s 5 ms`），均 `hdc install -r` 覆盖安装成功。

**改了什么**

- 新建 `entry/src/main/ets/data/MainNavigationSettings.ets`：`MAIN_NAVIGATION_ROUTES`、`mainNavigationLabel()`、`orderedMainNavigation()`（对齐上游 `MainDestination.ordered` 的「过滤未知与重复 → 补齐未出现项」）、`moveNavigationUp()`/`moveNavigationDown()`、`normalizeDefaultHomePage()`（不可见回落 `bookshelf`）、`isMainDestinationVisible()`/`visibleMainNavigation()`、`LABEL_VISIBILITY_VALUES` 与 `labelVisibilityLabel()`。
- `entry/src/main/ets/data/ThemeSettingsRepository.ets`：`ThemeSnapshot` 由 30 字段扩到 **38 字段**，新增 `showHome`/`showDiscovery`/`showRss`/`defaultHomePage`/`mainNavigationOrder`/`labelVisibilityMode`/`predictiveBack`/`readerSharedElement`；`load()`/`save()` 逐键读写。
- `entry/src/main/ets/pages/Index.ets`：8 个 `@State`；底栏由 5 个硬编码 `TabItem` 改为 `ForEach(this.visibleNavigationRoutes())`（`TabItem` 新增 `@Prop showLabel`）；新增 `applyDefaultHomePage()`、`selectThemeNavigationVisibility()`、`moveThemeNavigationUp/Down()`、`selectThemeDefaultHomePage()`、`selectThemeLabelVisibilityMode()`、`selectThemePredictiveBack()`、`selectThemeReaderSharedElement()`、`readerRouteTransition()`；阅读页整块收尾追加 `.transition(this.readerRouteTransition())`。
- `entry/src/main/ets/pages/ThemeSettingsPage.ets`：A9/A10 两个 `ThemeSwitchRow` 改真回调；「首页与导航」由 `ThemeSettingsOption` 改为可展开组（三枚显隐开关 + 默认主页面下拉 + 导航标签显示下拉 + 逐项上下移按钮）；`ThemeSettingsDropdown` 新增 `labelBuilder` 回调以便同一组件既显示封面背景三档文案又显示导航项名称。

**与上游的三处差异**

1. **A9 平台缺项**：SDK 里 `grep -rln "predictiveBack" --include=*.d.ts` 零命中，上游 `BaseActivity.kt:111` 的 `registerOnBackInvokedCallback` 在本平台没有等价物，所以只落盘、不伪造预览动画。
2. **A10 用近似**：ArkUI 的 `geometryTransition` 要求源与目标组件同时在场，本地阅读页是整页 `if/else` 切换，做不到上游 Compose `SharedTransitionLayout` 的书封展开；关闭时只做 220ms 淡入淡出，打开时叠 0.92 倍缩放。
3. **A14 用按钮代替拖拽**：上游 `MainNavigationSettingsSheet` 用可拖列表（`rememberReorderableLazyListState`）改顺序，本地用「上移/下移」两枚按钮承接同一个 `onSetOrder` 语义；上游的「导航栏图标」子 sheet（`NavIconManageSheet`，10 个自定义图标键）未做。

**验收**

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| A14 显隐 | 外观 → 上滑 2 次 → 点「首页与导航」行展开 → 关「首页」→ 重启 | 底栏由 5 项变 4 项，「首页」消失 | 通过；prefs `showHome` = `false`；截图 `nav1.jpeg` vs `nav2.jpeg` changed pixels **25092**、bbox `(63,0,1184,105)` |
| A14 顺序 | `mainNavigationOrder` 改 `my,home,bookshelf,explore,rss` → 重启 | 底栏首项变「我的」 | 通过；底栏截图首项是「我的」、当前选中「书架」 |
| A14 默认主页面 | `defaultHomePage` 改 `explore` → 重启 | 冷启动直接停在发现页 | 通过；dumpLayout 读到「发现 | 当前没有发现源！」 |
| A14 回落 | `showDiscovery=false` + `defaultHomePage=explore` → 重启 | 自动回落书架（对齐上游 `MainNavigationSettingsSheet.kt:81-84`） | 通过；dumpLayout 读到书架列表 `np-test` 等 |
| A9 | 外观 → 点「预见性返回手势」 | prefs 变 `false`，重启保持；无预览动画 | 通过；`<bool key="predictiveBack" value="false"/>` |
| A10 | 外观 → 点「阅读界面共享元素动画」 | prefs 变 `false`，重启保持；打开时进阅读页有缩放淡入 | 通过；`<bool key="readerSharedElement" value="false"/>` |

**复原**：`showHome`/`showDiscovery`/`showRss` 回 `true`、`defaultHomePage` 回 `bookshelf`、`mainNavigationOrder` 回 `home,bookshelf,explore,rss,my`、`predictiveBack`/`readerSharedElement` 回 `true`（已 grep 确认）。

**未验**：导航标签显示四档（`auto`/`selected`/`labeled`/`unlabeled`）只做了落盘与渲染分支，未逐档截图；A10 的缩放幅度（0.92）是目测选定，未与上游共享元素的曲线做像素级对比。

## 2026-11-01 N 端 r310 深色模式阶段二：全 App 背景图片（A13）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`assembleHap` 三次 `BUILD SUCCESSFUL`（`47 s 189 ms` / `46 s 708 ms`，第一次因 ArkTS 属性名冲突失败），均 `hdc install -r` 覆盖安装成功。
- 改动文件：`data/ThemeSettingsRepository.ets`（`ThemeSnapshot` 26 → **30 字段**，新增 `backgroundImage`/`backgroundImageNight`/`backgroundImageBlurring`/`backgroundImageNightBlurring` 与 `normalizeBackgroundBlur()`）、`pages/Index.ets`（4 个 `@State` + `pickThemeBackgroundImage()`/`selectThemeBackgroundBlur()`/`clearThemeBackgroundImage()`/`appBackgroundSource()`/`appBackgroundBlur()` + `publishThemeCardStyle()` 广播 `themeAppBackground` + 根 `Stack` 首子节点的背景 `Image` + 根 `Column` 让位）、`pages/ThemeSettingsPage.ets`（「背景图片」行改为可展开组，4 个 `@Prop` + 3 个回调）、以及 30 个页面/组件文件的 **59 个 struct** 加 `@StorageProp('themeAppBackground')` 并把 208 处页面底色包成「有背景图时 `Color.Transparent`」。

**关键实现选择**：上游 `ui/theme/AppBackground.kt:17-48` 把背景图放在 `Box` 的**第一个子节点**、内容层在其上，按 `hasBackgroundImage(darkTheme)` 选 `backgroundImageDark`/`backgroundImageLight` 与对应虚化度，`AsyncImage(...).fillMaxSize().blur(blur.dp)`、`ContentScale.Crop`。本地照此把 `Image` 放在根 `Stack` 首子节点。**但本地各页自己带不透明底色**（`theme_surface_primary`），会把背景图整块盖住——上游没有这个问题，因为它的页面底色来自 `SplicedColumnGroup`/`GlassCard` 的卡片层。所以本轮把 30 个文件的 208 处页面底色统一改成「有背景图时 `Color.Transparent`」，这是实现差异，不是行为差异。

**踩坑**：
1. `@Prop backgroundImage` 与 ArkUI `CustomComponent.backgroundImage` 方法同名，编译报 `Property 'backgroundImage' in type 'ThemeSettingsPage' is not assignable to the same property in base type 'CustomComponent'`（`ThemeSettingsPage.ets:118:9`）。四个 prop 全部改名为 `appBackgroundImage`/`appBackgroundImageNight`/`appBackgroundBlur`/`appBackgroundNightBlur` 才通过。**`@Prop` 命名要避开所有 `CustomComponent` 内置属性方法名。**
2. 选图后只 `saveThemeSettings()` 不广播，根背景层与页面底色不同步——必须同时 `publishThemeCardStyle()`。虚化与清空回调同理。
3. 只改各页面底色、漏了 `Index.ets` 根 `Column` 的 `theme_surface_primary`，背景图仍被根容器盖住（第一版实测整屏无变化）。补上根 `Column` 的条件透明后才可见。
4. 复制进沙箱时必须保留原扩展名（`.jpg`/`.png`），存成 `.img` 会让 `Image()` 解不出、背景图不显示（r308 容器背景图已踩过同一坑）。

**验收①日间背景图**：外观 → 上滑到「背景图片」→ 点行展开 → 点「日间背景图片」→ 系统文件选择器 `浏览` → `我的手机` → `Documents` → 点 `cover-test.jpg` 图标 → 返回，行摘要变「已选日间，点击展开」、子行变「已选择，点击换图」，prefs `backgroundImage` = `/data/storage/el2/base/haps/entry/files/theme-backgrounds/app-day-1793531889381.jpg`。重启后书架整屏显示该图；与清空状态对比 `ImageChops`：changed pixels **2259594**、bbox `(0,0,1280,2100)`、区域均值 `(219.1,219.0,221.6)` vs `(32.9,33.2,38.8)`。**通过。**

**验收②虚化**：拖日间虚化滑块到右端 → prefs `backgroundImageBlurring` 由 `0.000000` 变 `40.000000`；截图对比 changed pixels **704394**、区域标准差由 `(29.9,29.2,34.2)` 降到 `(25.1,24.1,29.6)`（图变糊）。**通过。**

**验收③移除**：点「移除背景图片」→ prefs `backgroundImage` 变空串、`backgroundImageNight` 仍空；重启后整屏回纯色底，与开图状态对比 changed pixels **864843**。**通过。**

**未验**：夜间背景图（需把 `themeMode` 切 `"2"` 后再选图；键与日间共用同一段代码，本轮只验证日间分支）；上游 `.9.png` 九宫格拉伸未做（本地按 `ImageFit.Cover` 平铺，已在对照表差异说明记录）。

**复原**：`backgroundImage` 清空、`backgroundImageBlurring` 回 `0.000000`、`themeMode` 保持 `"1"`、`pureBlack` 保持 `false`。

## 2026-11-05 N 端 r331 书架布局实现段·批次 1：字段与仓储地基（零行为变化）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `> hvigor BUILD SUCCESSFUL in 43 s 781 ms`（`build-batch1.log:1530`）；`BUILD_EXIT=0`（`:1533`）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12091010 字节（改前 12056230 字节）。
- 证据等级：按[验证等级口径](#验证等级口径)属第 2 级「构建通过」加设备客观取证；实现段不自行验收，不写「设备验收通过」。截图与原始输出在 `<workspace>tmp\sl-shots\`。

本批只补字段与仓储、不改任何渲染，因此预检核对三项静态与一项视觉：

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| `git diff --stat` 范围 | 改完后 `git diff --stat` | 只三个文件（model / repository / BackupRepository） | `3 files changed, 301 insertions(+), 4 deletions(-)`，即 `data/BackupRepository.ets`、`data/BookshelfLayoutRepository.ets`、`model/BookshelfLayout.ets`，未涉及页面与组件 |
| 字段与读写次数对齐 | 逐个静态点数 `interface` / `DEFAULT` / `copy` / `load` 的 `read` / `merge` 段 / `toAndroidValues` 的 `set` / `store.put` / 备份写出 upsert | 八处计数一致（原 13 + 新增 26） | 八处均为 39（`BookshelfLayout.ets` 字段 39、`BookshelfLayoutRepository.ets` 读 39 写 39、`BackupRepository.ets` 写出 39 条 upsert） |
| 界面与改前一致 | 装包后 `aa force-stop` + `aa start`，截书架首屏 | 与改前同一屏一致 | `before-bookshelf.png`(146972B, 状态栏 01:05) 与 `after-batch1.png`(147062B, 状态栏 01:06) 同为「书架」标题、页签「全部 / 本地未分组」（全部选中）、单本 `titleonly-test` 文字封面带角标、底部五项导航（书架选中）；唯一可见差别是状态栏时钟 |
| 对照图剔除 | 检查目录里的其他截图 | 只用同一屏对照 | `base.png`(482926B) 是别的会话遗留的阅读页（`'titleonly-test' 1/3 11.1%`），不是书架，未用作对照 |

**复原**：本批未改任何面板值，无需复原。

**未验**：本批零行为变化，除上述静态点数与单屏对照外没有其他取证；26 个新增字段的备份导出 / 导入闭环留待批次 2 的 A11 与后续验收段。

## 2026-11-05 N 端 r331 书架布局实现段·批次 2：七个独立小件（KI-SL-A2/A4/A7/A8/A9/A10/A11）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `> hvigor BUILD SUCCESSFUL in 43 s 622 ms`（`build-batch2.log:1533`）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12119625 字节；`bm install -r -w 180 -p` → `install bundle successfully.`（覆盖安装成功）。
- 证据等级：按[验证等级口径](#验证等级口径)属第 2 级「构建通过」加设备客观取证；实现段不自行验收，不写「设备验收通过」。截图与组件树 JSON 在 `<workspace>tmp\sl-shots\`。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| A2 网格样式三态 | 更多 → 布局设置把「网格样式」依次选「标准 / 紧凑 / 仅封面」 | 三态卡片渲染不同 | 覆盖安装成功；三张截图 `b2-default.png`（封面下书名 + 作者行）、`a2-compact.png`（封面内底部白字）、`a2-coveronly.png`（仅封面）；`b2-top.json` 读回当前值 `仅封面` |
| A4 日/夜卡片底色 | 日间填 `#3A5BA0`、夜间填 `#7A2E4B` → 完成 → 杀进程重进 | 卡片底色按深浅色取对应值且重启保持 | `b2-restart.json` 读回日间 `TextInput.text=#3A5BA0`、夜间 `#7A2E4B`；`b2-colors-applied.png` 显示紫红边生效；`b2-colors-applied.png` 系重启后拍摄 |
| A7 搜索按钮分流 | 面板开/关「搜索按钮优先打开搜索页」 | 单击与长按动作按字段对调 | 覆盖安装成功；`b2-restart.json` 读回该 `Toggle checked=false`；点击/长按分流代码在 `BookshelfPage.ets:800-816`（手势结果未单独逐分支截图） |
| A8 快速滚动条 | 面板开「显示快速滚动条」 | 书架出现系统滚动条且重启保持 | `b2-restart.json` 读回该 `Toggle checked=true`；滚动条渲染在 `BookshelfPage.ets:915`（未单独拍滚动条特写） |
| A9 记住分组 | 切到某分组 → 杀进程重进 | 页签仍停在记住的分组 | 覆盖安装成功；`selectGroup` 写回与 `onLayoutChanged` 恢复代码在 `BookshelfPage.ets:132-148`（该组未单独上机走闭环，见「未验」） |
| A10 空态全局搜索按钮 | 书架内搜索框输入无匹配词 | 空态出现「全局搜索」按钮 | 覆盖安装成功；按钮代码在 `BookshelfPage.ets:942-946`（该组未单独上机走闭环，见「未验」） |
| A11 备份归类 | 导出备份时取消勾选「书架布局」 | `config.xml` 仍含 `bookGroupStyle` / `hideEmptyGroups` | 覆盖安装成功；无条件写出块在 `BackupRepository.ets:674`-`:680`（两键在 `:675`/`:676`，位于类别门控 `:682` 之前）、`bookshelfLayout` 键组 `:424`-`:438` 不含两键（备份导出闭环未单独上机，见「未验」） |
| 持久化读回 | `aa force-stop` + `aa start` 后 `uitest dumpLayout` 读 6 条新面板条目 | 6 条值全部保持 | `b2-restart.json`：网格样式 `仅封面`、精简详情 `checked=true`、日间 `#3A5BA0`、夜间 `#7A2E4B`、搜索优先 `checked=false`、快速滚动条 `checked=true`，与提交前一致 |

**复原**：预检把 6 条值改成非默认（仅封面 / 精简 true / 日间 `#3A5BA0` / 夜间 `#7A2E4B` / 搜索优先 false / 快滚 true），收尾时在设备上逐条改回上游默认值，见证据包「复原」段与 `b2-restored-default.png`。

**未验**：A7 点击/长按两分支、A8 字母索引快速跳转（上游 `FastScrollLazyVerticalGrid`）、A9 分组重启闭环、A10 全局搜索跳转闭环、A11 备份导出闭环，本批只做了构建 + 面板持久化读回的客观取证，实现段不自行宣布功能正确。

## 2026-11-05 N 端 r331 书架布局实现段·批次 3：横屏取值（KI-SL-C1 / KI-SL-C3）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `> hvigor BUILD SUCCESSFUL in 44 s 586 ms`（`build-batch3.log:1533`）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12125920 字节；`bm install -r -w 180 -p` → `install bundle successfully.`（覆盖安装成功）。
- 证据等级：按[验证等级口径](#验证等级口径)属第 2 级「构建通过」加设备客观取证；实现段不自行验收，不写「设备验收通过」。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| C1 横屏取值代码落点 | `grep -n 'isLandscape\|activeLayoutMode\|activeGridColumns\|activeListColumns' entry/src/main/ets/pages/BookshelfPage.ets` | 三处取值按 `isLandscape` 在 Portrait/Landscape 间取 | `BookshelfPage.ets:97`、`:157-170`、`:515-530`、`:533-549`、`:971` 命中；`aboutToDisappear`（`:145-150`）解绑订阅，`:982-986` 容器 `onAreaChange` 兜底 |
| C3 无预加载器按 0 处理 | `grep -rni preload entry/src/main/ets`；`grep -n 'BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS' entry/src/main/ets/pages/BookshelfPage.ets` | 无预加载器，按 0 处理且不新建系统 | `grep -rni preload` 零命中；`BookshelfPage.ets:20-26` 常量 `= 0` 与中文注释；未新建预加载系统 |
| 批次 3 预检：模拟器旋转后列数变化 | 尝试设备旋转后 `snapshot_display` 取横屏截图 | 横屏书架列数变化、转回竖屏恢复 | **未做到**：本机 DevEco 模拟器无可用旋转入口（设备命令 / `param set` / `aa` 窗口参数 / `QemuParams` / 宿主快捷键 `keybd_event` 与 `SendInput` 两套 / hover 浮动工具栏 / QEMU console 端口 / 阅读页 `setPreferredOrientation` 全部试过），`snapshot_display` 恒输出 `width: 1280, height: 2832`；仅取到竖屏基线 `b3-portrait.png`，无第二张横屏截图；卡点见证据包第 4 节 |

**复原**：本批未改设备上任何书架设置值（批次 2 收尾已复原 6 条默认值）；只覆盖安装批次 3 的 HAP，书架界面竖屏基线 `b3-portrait.png` 与批次 2 复原后书架一致。

**未验**：C1 三行的横屏屏幕行为（旋转后列数变化、转回竖屏恢复）因模拟器无法旋转未验；按任务书 `:200`「某行做不完就留 `未接`」处置，C 块 `:136`~`:138` 与 `:145` 均留 `未接`，需验收段换可旋转设备或提供旋转方式复现。实现段不自行宣布功能正确。

## 2026-11-05 N 端 r331 书架布局实现段·批次 4：列表模式（KI-SL-A5 / KI-SL-A6）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `> hvigor BUILD SUCCESSFUL in 33 s 273 ms`（`build-batch4.log:1533`）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12138081 字节；`bm install -r -w 180 -p` → `install bundle successfully.`（覆盖安装成功）。
- 证据等级：按[验证等级口径](#验证等级口径)属第 2 级「构建通过」加设备客观取证；实现段不自行验收，不写「设备验收通过」。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| 列表 / 网格两张 | 布局面板把「布局模式」切到列表 → 完成 → 截图；再切回网格 | 两种模式卡片形态明显不同 | `b4-list-default.png` 为左封面右信息（书名 + `第一章　风起于青萍之末`），`b4-grid-default.png` 为封面下书名 + 作者；`b4-aftermode.json` 组件树里 `GridItem` 内是 `Row` 布局 |
| 调列表封面宽度前后 | 列表模式下把「列表封面宽度」84→114 → 完成 → 截图 | 列表封面变宽 | `b4-list-width-after.png` 封面明显宽于 `b4-list-default.png`；`b4-verify.json` 读回 `114`（`b4-w114.json` 系点击生效前抓的旧值 `84`，见「未做到」） |
| 网格下宽度不变 | 切回网格并把列表封面宽度调到 144 → 截图 | 网格外观不变 | `b4-grid-width-unchanged.png` 与 `b4-grid-default.png` 一致；`b4-gridmode.json` 读回布局模式 `网格` |
| 列表详情开关 | 列表模式下关「（列表模式）显示简介」「（列表模式）显示最新章节」→ 截图 | 右侧章节名行消失 | `b4-list-no-details.png` 只剩书名，`b4-nodetails.json` 组件树不再含「第一章　风起于青萍之末」 |
| 代码落点 | `grep -n 'displayWidth: this.layout.bookshelfListCoverWidth\|book.description\|book.lastChapter' entry/src/main/ets/pages/BookshelfPage.ets` | 列表宽度 / 简介 / 最新章节各自接线 | `:936`、`:953`、`:960` 命中；网格分支 `bookshelfCoverWidthLimit()`（`:576`）仍只用 `bookshelfGridCoverWidth` |

**复原**：收尾把「布局模式」改回 `网格`、「列表封面宽度」改回 `84`、两个列表详情开关改回 `true`（`b4-restore-top.json` 读回网格、`b4-restore2.json` 读回 `84`、`b4-restore1.json` 读回两 Toggle `checked=true`），书架复原图 `b4-restored-default.png`。

**未做到 / 存疑**：① 样本书 `titleonly-test` 的 `Book.description` 为空，关「显示简介」前后视觉无差别，`b4-list-no-details.png` 只能证明章节名开关，简介开关的可见效果需验收段换一本有简介的书复现；② `b4-w114.json` 是点击生效前抓的旧值 `84`，实际提交值以重开面板读回的 `b4-verify.json`（`114`）为准，原始输出不删除；③ 批次 4 做完让 KI-SL-N1 那 11 行「不接」的前提（无列表模式）消失，但 N1 是范围结论，恢复成「要接」需判断段重判，本轮一行未碰，此事实在证据包第 4 节登记；④ 简介行数固定 2 行属版式常量，未接 `bookshelfIntroMaxLines`（N1 范围）。实现段不自行宣布功能正确。

## 2026-11-05 N 端 r331 书架布局实现段·批次 5：分组第三档与文件夹视图（KI-SL-A1 / KI-SL-A3 / KI-SL-C2）

- 设备：HarmonyOS 模拟器 `127.0.0.1:5555`（API 26），包 `io.legado.harmony`。
- 构建：`bash scripts/build-hap.sh` → `> hvigor BUILD SUCCESSFUL in 55 s 570 ms`（`build-batch5.log:1533`，`33 tasks in total: 17 executed, 16 up-to-date`，`:1529` `WARN: No signingConfig found for product default`）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12195321 字节；`ERROR|ArkTS:ERROR` 0，`ArkTS:WARN` 494 与批次 4 逐条 diff 无新增无消失；`bm install -r -w 180 -p` → `install bundle successfully.`（覆盖安装成功）。
- 证据等级：按[验证等级口径](#验证等级口径)属第 2 级「构建通过」加设备客观取证；实现段不自行验收，不写「设备验收通过」。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| 三档下拉与面板展开 | 布局设置 →「分组样式」当前值点开 → 三档菜单；选「文件夹」 | 菜单三档、面板展开文件夹六项 + 列表样式 | `b5-gsmenu.json` 三档坐标（页签 / 隐藏页签 / 文件夹），`b5-gspanel.json` 竖屏 6 项 + 横屏 6 项 + 列表样式标题，`b5-panel-expanded.png` 分区全展开 |
| 文件夹根层分组卡片 | 选「文件夹」提交 → 截图 | 根层显示分组卡片 | `b5-folder-root.png` 两张分组卡「全部 1 本」「本地未分组 1 本」，顶部「文件夹（点卡片进入分组）」；`b5-root.json` 节点含「分组」「共 1 本」 |
| 点进分组 | 点「全部」卡片 | 显示该组的书 + 返回入口 | `b5-folder-inside.png` 见「‹ 返回文件夹」「当前分组：全部」+ `titleonly-test` + `本地 TXT`；`b5-inside.json` 同上 |
| 返回根层 | 点「‹ 返回文件夹」 | 回到根层分组卡 | `b5-back.json` 无返回入口、两张分组卡在 |
| 横排封面数量 6 | 列表样式选「横排封面数量」→ 数量 4→6 → 提交 → 截图 | 一行 6 封面、不足右侧留空 | `b5-folder-covercount6.png` 每张卡 1 封面 + 右侧留空（样本每组仅 1 本）；`b5-cc6.json` 节点统计 Canvas 2 / Blank 5 / GridItem 2；`b5-reopen.json` 重开面板读回数量 `6` |
| 竖屏文件夹网格列数 | 选「文件夹」→「文件夹网格列数·竖屏」3→4 → 提交 → 截图 | 分组卡片变窄 | `b5-folder-col4.png` 卡片明显变窄；`b5-col4v.json` 重开读回 `4` |
| 代码落点 | `grep -n 'activeFolderLayoutMode\|folderColumnsTemplate\|BookGroupCard\|emptySlots' entry/src/main/ets/pages/BookshelfPage.ets entry/src/main/ets/components/BookGroupCard.ets` | 六值按方向取、根层卡片、空位补齐各自接线 | `BookshelfPage.ets:569-585`（三取值）/`:591-601`（模板）/`:1033-1053`（根层）/`:1050`（`.columnsTemplate`）、`BookGroupCard.ets:28-40`/`:51-72` 命中 |

**复原**：收尾把「竖屏网格列数」4→3、「横排封面数量」6→4（重开 `b5-restore1.json` 读回 3 / 4）、「文件夹列表样式」改回「分组」、「分组样式」改回「页签」→ 提交 → `aa force-stop` + `aa start` → 重开面板 `b5-restore-final.json` 读回分组样式当前值 `页签`、文件夹分区随条件消失 → 点完成关面板拍 `b5-restored-default.png`（书架回页签 + 网格默认态，与批次 1 基线一致）。

**未做到 / 存疑**：① 横屏三项 C 块 `:142`/`:143`/`:144` 与 KI-SL-C1 同型，代码已落地（横屏模式 / 网格列数 / 列表列数字段 + 按 `isLandscape` 取 Landscape 值），但本机 DevEco 模拟器无可用旋转入口（旋转手段在批次 3 已试尽），设备横屏行为未验，这 3 行留 `未接`，卡点见证据包第 4 节，需验收段换设备或提供旋转方式；② 竖屏「切列表模式改列表列数」屏幕现象未单独上机，登记「未验」；③ 菜单点击有延迟，一次点击后 dump 常显示旧值（如数量 4→6 首次 dump 仍是 4），须「点完成提交 → 重开面板 → dump」读回真实值，原始输出不删除；④ 本地返回入口是文字按钮「‹ 返回文件夹」，上游 `PredictiveBackHandler`（`BookshelfScreen.kt:512`）手势返回本轮未接；⑤ C 块 `:146` 与 F 块 `:198` 仍留 `未接`（前者不适用判定未变，后者 51 字段全集本地仍差 12 个属 N2/N4 不接组，见证据包第 4 节）。实现段不自行宣布功能正确。

## 2026-11-05 N 端 r332 书架布局横屏补验（KI-SL-C1 / KI-SL-C2 横屏六行）

**设备**：DevEco 模拟器 `Mate 90 Pro`（`127.0.0.1:5555`），横屏 2832×1280。横屏取值方式：把实例 `config.ini` 的 `hw.lcd.single.width/height`（原 1280/2832）与 `hw.lcd.phy.width/height`（原 72/156）对调后冷启动；只改 `hardware-qemu.ini` 的 `hw.lcd.width/height` 无效（实测仍是 1280×2832）。收尾已换回备份 `config.ini.orig`（md5 `c8a86878f08b926fb20332248690e6f6`）冷启动回竖屏 1280×2832。

**构建**：`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 29 s 353 ms`，`BUILD_EXIT=0`，`ERROR` 计数 0；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12196952 字节；`bm install -r` → `install bundle successfully.`

**等级说明**：本节按 `docs/VALIDATION.md:1-40` 的第 2 级记「构建通过 / 覆盖安装成功」+ 客观取证，不写「通过」，不对功能正确性下结论。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| C `:136` 横屏布局模式 | 横屏开布局面板 → 布局模式切「列表」→ 提交 → 截图 → 重开面板 | 卡片变列表形态、面板读回「列表」 | `land-list.jpeg`；`land-list.json` `GridItem [28,688][935,971]`（宽 935≈2832/3），卡内三行 序号/书名/最新章节；`land-verify.json` 重开读回「列表」+ 列表列数 3 |
| C `:137` 横屏网格列数 | 横屏网格列数 7→4 → 提交 → 截图 → 重开面板 | 列数变化、面板读回 4 | 修复前 `GridItem [28,688][401,971]`（宽 401≈2832/7）；改后 `[28,688][701,971]`（宽 701≈2832/4）；`land-after4.json`、`land-modemenu.json` 读回 4；`land-col4.jpeg` |
| C `:138` 横屏列表列数 | 横屏布局模式切「列表」→ 列表列数 1→3 → 提交 | 每行 3 本、面板读回 3 | `land-listpanel.json` 面板值 1；`land-verify.json` 读回 3；`land-list.jpeg` 每行 3 本 |
| C `:142` 文件夹横屏模式 | 横屏+分组样式「文件夹」→ 文件夹布局模式·横屏 切「列表」→ 提交 → 截图 | 根层分组卡片按列表列数铺排 | `land-flist.json` 单卡 `GridItem [28,619][2804,971]` 铺满整行；`land-flist.jpeg` |
| C `:143` 文件夹横屏网格列数 | 文件夹网格列数·横屏 7→15 → 提交 → dump | 卡片明显变窄 | `land-c15.json` 两张卡 `[28,619][187,971]`、`[215,619][374,971]`（宽 159≈2832/15） |
| C `:144` 文件夹横屏列表列数 | 文件夹列表列数·横屏 1→3 → 提交 → dump | 两张分组卡横向并排 | `land-flc3.json` `[28,619][935,971]` 与 `[963,619][1870,971]`（宽 907≈2832/3），各自「全部 1 本」/「本地未分组 1 本」；`land-flc3.jpeg` |
| 三处步进器夹取 | 复位时观察非法值 | 值不越界 | 修复前把 `文件夹列表列数·横屏` 减到 **-22**（回调体直接 `+= delta`，无夹取）；补夹取后实测可把 -22 逐次点回 1 |

**本轮修复的三处缺陷**（`entry/src/main/ets/pages/BookshelfPage.ets`）：
1. 面板布局段原先两个分支都写 `bookshelfLayoutModePortrait`，网格/列表列数恒读写 Portrait 字段 → 横屏下无入口；改为 `activeDraftLayoutMode()`/`activeDraftGridColumns()`/`activeDraftListColumns()`（`:569-585`）按 `isLandscape` 读写，对齐上游 `BookshelfConfigSheet.kt:247-265`/`:284-300`/`:412-424`。
2. `bookshelfColumnsTemplate()`/`bookshelfColumnCount()`（`:620-638`）原 `maximum = mode === 1 ? 6 : 5`，把横屏默认 7 压成 6 → 改为渲染处只设下限 `Math.max(1, Math.round(configured))`，步进器上限改网格 1..15、列表 1..5，对齐上游 `BookshelfConfigSheet.kt:288`（`1f..15f`）与 `:412`（`1f..5f`）。
3. `文件夹列表列数·竖屏/横屏`、`书名行数` 三个步进器回调直接 `+= delta` 不夹取（`LayoutStepperRow` 的 `value < maximum` 守卫在连点时读到旧值）→ 三处改为 `Math.max(下限, Math.min(上限, 值 + delta))`。

**复原**：模拟器 `config.ini` 换回 `config.ini.orig` 冷启动回竖屏 1280×2832；面板逐项恢复上游默认并提交，最终落盘 prefs 校验 **16 项差异数 0**（`bookGroupStyle=0`、`hideEmptyGroups=true`、`bookshelfLayoutGridPortrait=3`、`bookshelfLayoutGridLandscape=7`、`bookshelfLayoutListLandscape=1`、`bookshelf_layout_landscape=1`、`bookshelfFolderLayoutModeLandscape=1`、`bookshelfFolderLayoutGridLandscape=7`、`bookshelfFolderLayoutListLandscape=1`、`bookshelfGridCoverWidth=120` 等）；竖屏书架 `portrait-restored.jpeg`（`GridItem [28,688][417,1318]`，3 列）。

**未做到 / 存疑**：
1. 面板步进器/数字文本点击后不随 `@State layoutDraft` 刷新（UI 显示滞后），一次点击后 dump 常读到旧值；因此本轮所有取值一律以落盘 prefs 为准，不采信屏幕数字。该现象本身是否为缺陷未定性，登记存疑。
2. 横屏只能在实例 `config.ini` 层面改（冷启动生效），设备内 `settings`/`wm`/`param set *rotation*` 全不可用（`errNum is:1001!`）；真机横屏行为未验。
3. 本轮只验「列数/模式生效」，未验旋转过程中 `windowSizeChange` 回调的实时切换（本机是冷启动即横屏，不是旋转过渡）。
4. C 块 `:145`、F 块 `:198` 两行仍留 `未接`，原因不变，见证据包第 4 节。

## 2026-11-05 N 端 r333 书架列表详情补 `showBookIntro` 总开关（B 案）

**设备**：DevEco 模拟器 `Mate 90 Pro`（`127.0.0.1:5555`），竖屏 1280×2832，包名 `io.legado.harmony`。

**构建**：`bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 51 s 251 ms`（`build-b1.log:1533`），`BUILD_EXIT=0`，`ERROR` / `ArkTS:ERROR` 计数 0，`ArkTS:WARN` 494（与 r332 同数，无新增）；HAP `entry/build/default/outputs/default/entry-default-unsigned.hap` 12213571 字节（r332 收尾为 12196952）；`bm install -r` → `install bundle successfully.`。

**等级说明**：本节按 `docs/VALIDATION.md:1-40` 的第 2 级记「构建通过 / 覆盖安装成功」+ 客观取证，不写「通过」，不对功能正确性下结论。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| 列表默认不显示详情 | 布局模式切「列表」，`showBookIntro` 保持默认 | 卡片只有封面 + 书名，无简介、无章节行 | `b1-list-default.jpeg`（88638B）只有封面 + 书名；落盘 `showBookIntro` 默认 `false` |
| 打开总开关后出现详情 | 面板开「显示更多信息」→ 完成 → 截图 | 出现章节行 | `b1-list-intro.jpeg`（92106B）出现「第一章　风起于青萍之末」；落盘 `<bool key="showBookIntro" value="true"/>` |
| 显示分隔线（默认 on） | 关该项 → 完成 → 截图；再开回 | 卡片底部细横线消失 / 回来 | 默认态 `b1-list-default.jpeg` 有细横线；关后 `b1-nodivider.jpeg`（90852B）消失；落盘 `<bool key="bookshelfShowDivider" value="false"/>`（已复原为 `true`） |
| 封面垂直居中 | 关该项 → 完成 → 截图 | 封面上移与文字顶部对齐 | `b1-cover-top.jpeg`（90843B）；落盘 `<bool key="bookshelfListCoverCenter" value="false"/>`（已复原为 `true`） |
| 简介在封面和信息下方 | 开该项 → 完成 → 读落盘 | 落盘值变 true | 落盘 `<bool key="bookshelfListIntroBelowContent" value="true"/>`；**屏幕效果未取到视觉证据**（样本书简介为空），见下方存疑 2 |
| 简介行数 | 面板 `+` 两次 → 完成 → 读落盘；再 `−` 两次复原 | 0→2→0，面板文案同步 | 落盘 `<double key="bookshelfIntroMaxLines" value="2.000000"/>`；面板副标题 `'简介最多显示几行，0 表示显示全部（当前最多 2 行）' [56,1952][867,2042]`（`last.json`）；复原后落盘回 `0.000000`、文案回「当前显示全部」 |
| 面板只在列表模式出现 | 布局模式切「网格」→ 打开面板 | 「显示分隔线 / 显示更多信息」一组不出现 | 代码条件 `BookshelfPage.ets:941` `if (this.activeDraftLayoutMode() !== 1)`，对齐上游 `BookshelfConfigSheet.kt:332` |
| 网格分支未受影响 | 装包后直接看默认网格态 | 与改前同形（书名 + 作者在封面下方） | `b1-launch.jpeg`（89819B）；网格分支代码 `BookshelfPage.ets:1232` 起一行未改 |

**代码落点**（`entry/src/main/ets/`，全中文注释）：
- `model/BookshelfLayout.ets:86` 字段 `showBookIntro: boolean;`；`:177` 默认 `false`；`:228` `copyBookshelfLayout` 同步。字段数 39→40。
- `data/BookshelfLayoutRepository.ets:80-81`（load）、`:151`（save）、`:233-234`（merge）、`:296`（`toAndroidValues`）。
- `data/BackupRepository.ets:677` 无条件写出块（在类别门控 `:682` 之前）；`:1786` 忽略判断前单独读入 `showBookIntro` 并在早退分支 `:1789` 写回；`:1815` 非早退分支合入。`preferenceKeysByCategory.bookshelfLayout`（`:424`-`:438`）**`bookshelfShowIntro` 与 `showBookIntro` 都未加**（`:435` 的 `bookshelfShowIntro` 是另一个上游键）。
- `pages/BookshelfPage.ets:568-570` `showsListDetails()`、`:573-575` `introMaxLines()`、`:578-581` `introMaxLinesDescription()`；`:939-976` 面板详情区（含 `:960` 与 `:966` 两个额外条件）；`:1005-1010` 外观组删掉原两条列表开关。
- `pages/BookshelfPage.ets:1171-1230` 列表卡片：外层 `Column`、`:1193-1200` 右列简介、`:1203-1210` 章节行、`:1214` 封面对齐、`:1216-1224` 底部简介、`:1226-1230` 分隔线。

**复原**：收尾把面板「显示分隔线」开、「封面垂直居中」开、「简介在封面和信息下方」关、「显示更多信息」关、「简介行数」2→0、布局模式回「网格」，逐项提交；`python <workspace>tmp/restore_ui2.py status` 输出「无差异」；复原后截图 `b1-restored.jpeg`（89797B，页签 + 网格默认态）。模拟器全程竖屏，未改 `config.ini`。

**未做到 / 存疑**：
1. 任务书 `m03109` 第 5 节（列表卡片渲染 `:1119-1160`）在 `introMaxLines()` 方法处截断，后续渲染改法没有给出。按任务书「八条上游事实（逐条照做）」第 5–8 条落地：总门（`BookItem.kt:738`）、章节行双重约束（`:942`）、简介两处位置（`:918`/`:925`）、封面垂直居中（`:194`）、分隔线（`:253-260`）。下方简介容器用普通 `Column` + `Text`（上游是 `GlassCard`），分隔线用 `Divider()`（上游是 `HorizontalDivider`）——这两处形态由实现方自行确定，需判断段或用户确认。
2. 样本书 `titleonly-test` 的 `Book.description` 为空字符串，「显示简介」「简介在封面和信息下方」「简介行数」三项的**文字可见效果**取不到视觉证据；只核到面板项出现/消失、落盘值、代码落点。与 r331/r332 两轮登记一致。
3. `showBookIntro` 的备份写出/恢复语义**未上机验证**（本机未跑「导出备份 → 取消 bookshelfLayout 勾选 → 恢复」这一串）；只在样本 `<workspace>测试\backup2026-10-22\config.xml:190` 核到 `<boolean name="showBookIntro" value="false" />` 键存在、值为上游默认。
4. `introMaxLines()` 用 `999` 代替上游的 `Int.MAX_VALUE`（`BookItem.kt:1058`）；极端长简介下两者是否表现一致未验。
5. 任务书给的第 5 处行号 `:1119-1160` 在改动前已漂移到 `:1168-1231`，实际按代码结构改，未按行号。
6. ZIP 表 A 块 `:56`/`:62`/`:63`/`:66`/`:67` 与 B 块 `:106`/`:107`/`:111`/`:113`/`:114` 共 10 行（同属 KI-SL-N1）的**状态值本轮一行未改，仍为 `未接`**；按 `docs/PARITY-RULES.md` 第五节，状态属判断段产出，本段不下结论。已在 `docs/KNOWN-ISSUES.md` 的 KI-SL-N1 组里追加一条「前提已变化，状态未重判」的事实记录。

**本仓库提供开发预览源码，不代表稳定版、签名发行包或已完成 API 12 兼容验收。**

## 2026-11-05 N 端 r334 封面设置实现段：33 行「未接」落地与装机取证

**设备**：DevEco 模拟器 `Mate 90 Pro`（`127.0.0.1:5555`），竖屏 1280×2832，包名 `io.legado.harmony`。

**构建**：`bash scripts/build-hap.sh` 分五批跑，全部 `BUILD SUCCESSFUL`——批 0（字段补齐 12→18 与键名映射）`53 s 555 ms`、批 1（夜间两开关）`58 s 926 ms`、批 2（封面规则 sheet）`50 s 288 ms`、批 3（相册数据层与三视图）`50 s 566 ms`、批 4（四开关/默认封面渲染/14 键备份）`57 s 581 ms`；日志留底 `tmp/_cover_build_p1.log`–`p4.log`（各约 108–115 KB），四批 `BUG` 计数 0、`ERROR` 计数 0，`ArkTS:WARN` 依次 496 / 498 / 524 / 525。增量逐条核对过，全部是「函数可能抛异常，需特殊处理」这一类既有形态告警，来自本轮新增/改动的文件：`data/CoverRuleRepository.ets` 2 条（批 1 起）、`data/CoverAlbumRepository.ets` 26 条（批 3 起）、`components/BookCover.ets` 1 条（行号随批 4 改动从 `:111:49` 移到 `:161:49`）；未出现新类别的告警，既有 `ReaderBookmarkBadgeRepository.ets:82` 一类与开工前一致。产物 `entry/build/default/outputs/default/entry-default-unsigned.hap` 12213571 字节。

**装机**：`hdc install -r entry-default-unsigned.hap` → `install bundle successfully.`，启动 `aa start -a EntryAbility -b io.legado.harmony` → `start ability successfully.`。**unsigned HAP 在本机可直接覆盖安装**，唯一告警仍是既有的 `WARN: No signingConfig found for product default`——这与 `docs/VALIDATION.md:113`/`:138`/`:171`/`:204`/`:234`/`:328`/`:513`/`:622` 八处历史记录一致。**观察点**：`bm dump -n io.legado.harmony` 的 `installTime` 装包前后都是 `1793786050160`（`firstInstallTime` 为 `1793091107344`），命令返回成功但该字段未变，未查到原因。

**等级说明**：本节按上文「验证等级口径」的第 2 级记「构建通过 / 覆盖安装成功」+ 客观取证，不写「通过」，不对功能正确性下结论。

| 项 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- |
| 封面设置页各设置项齐备 | 启动 → 设置 → 封面设置 | 「仅 WiFi 下载封面」「蜂窝网络下不加载网络封面」「封面规则」「使用默认封面」「默认封面」「显示字体阴影」「显示字体描边」「使用默认颜色」「封面信息方向」逐项可见 | `t-cur.txt` 逐行读到上述文字与坐标（另有分组标题「通用」「书架显示」），`封面信息方向` 取值为「竖向」；`c-cover-default.png` |
| A2 封面规则 sheet | 「封面规则」→ 弹出 sheet | sheet 内「启用」「搜索 URL」「规则表达式」三区 + 「恢复默认」「保存」 | `c87-a2-rule-sheet.png` + `c87-rule.nodes.txt` 实读到「封面规则」「恢复默认」「保存」「启用」「搜索 URL」「规则表达式」；`c87-after-save.nodes.txt` 保存后回到设置页（只剩「封面规则」一行） |
| A4 默认封面（相册选择） | 「默认封面」→ 展开选择 sheet | 顶栏「选择封面相册」+「管理相册」，下方「无」项与全部相册 | `c89-a4-album-select.png` + `c89-album.nodes.txt` 实读到「选择封面相册」「管理相册」两个标题 |
| B3 新建相册 | 管理页点「+」→ 输名 → 确定 | 出现名称输入面板；确定后出现相册卡片 | `c119-b3-new-dialog.png` + `c119-new.nodes.txt` 读到「新建相册」「取消」「确定」；`c119-b3-created.png` + `c119-created.nodes.txt` 相册列表出现 `AlbumA` |
| B4 空态 | 相册列表为空时进管理页 | 显示图标 +「暂无相册」 | `c120-b4-empty-state.png` + `c120-empty.nodes.txt` 第 21 行实读到 `Text「暂无相册」`（坐标为 `640,2048`） |
| B6 改名 | 点铅笔 → 输新名 → 确定 | 卡片名变 | `c122-b6-rename-dialog.png`；`c122-b6-renamed.png`/`c122-b6-renamed-ok.png`/`c122-b6-renamed-final.png` + `c122-renamed.nodes.txt`/`c122-renamed2.nodes.txt`/`c122-final.nodes.txt` 里卡片名依次为 `AlbumA` → `AlbumAAlbumB` → `AlbumAAlbumB2`（`c122-b6-renamed-final.png` 实拍：卡片「AlbumAAlbumB2」「日 0 / 夜 0」+ 铅笔/垃圾桶） |
| B7 删除二次确认 | 点垃圾桶 → 弹窗 | 文案带相册名，两个按钮 | `c123-b7-delete-confirm.png` + `c123-del.nodes.txt` 实读到 `AlertDialog` 节点「删除相册」「删除相册「AlbumAAlbumB2」？该相册中的图片也会被删除」与「删除」「取消」按钮 |
| B8 编辑器日夜页签 | 进编辑器 → 点「夜间」 | 出现「白天」「夜间」两个页签与「添加图片」，页签可切换 | `c124-b8-editor.png`、`c124-b8-editor-empty.png` + `c124-editor.nodes.txt`/`c124-editor2.nodes.txt`、`c124-b8-night-tab.png` + `c124-night.nodes.txt`，均读到 `AlbumC` 与「白天」「夜间」「添加图片」 |
| B9 添加图片 | 编辑器点「添加图片」 | 起系统图片选择器 | `c125-b9-picker.png` + `c125-picker.txt` 实读到选择器界面「最近」「浏览」「没有文件」「已选 (0)」「完成」「仅可访问所选项目」 |
| C2 搜索 URL 输入框 | 封面规则 sheet 内「搜索 URL」下方有单行输入框 | 输入框存在且预填默认 `data:;base64,...` 串 | `c87-a2-rule-sheet.png` + `c147-reopen-default.png`（重进后输入框内容为默认串） |
| C5 空值校验 toast | 清空「搜索 URL」→ 点「保存」 | 出 toast「搜索 URL 与规则不能为空」，sheet 不关 | `c145-c5-empty-toast.png` 实拍：搜索 URL 为空、规则表达式仍在、屏幕中部浮动「搜索 URL 与规则不能为空」、sheet 未关闭 |
| C7 运行期存储 | 关掉再进封面规则 | 三项回到已保存的值 | `c147-c7-reopen-default.png` + `c147-reopen.nodes.txt`：重进后「启用」`Toggle:checked=true`、搜索 URL 为默认 `data:;base64,...`、规则表达式为默认 `@js:` 脚本 |

**代码落点**（`entry/src/main/ets/`，全中文注释）：
- 字段与键名：`data/CoverSettingsRepository.ets:11-47`（`CoverSettings` 12→18 字段）、`:262 coverSettingsToAndroid()`（14 条上游键映射）、`:286 applyAndroidCoverPreferences()`（反向回填）、`:228 coverColorToAndroidInt()`/`:241 androidIntToCoverColor()`；`:4-10` 头注释改为与实际裸键名一致。
- 夜间两开关：`components/CoverTextLayout.ets:68` 签名加 `isNight: boolean = false`、`:77`/`:78` 按 `isNight` 取 `showNameDark`/`showAuthorDark`；`components/BookCover.ets:48 @Prop isNight`、`:154` 传入；`pages/BookshelfPage.ets:1153`/`:1182`/`:1242` 传 `readerNightMode`；setting 侧 `pages/AppCoverSettingsPage.ets:343`/`:365` 的 `disabled` 联动。
- 封面规则：`data/CoverRuleRepository.ets`（`CoverRule :20`、`DEFAULT_COVER_RULE :39`、`copyCoverRule :52`、`isDefaultCoverRule :67`、`class :73`、`get :80`/`load :89`/`save :113`/`del :135`）、`data/CoverRuleDefaults.ets`；UI 在 `pages/AppCoverSettingsPage.ets:385 CoverSettingsSheetContent()`、`:387 activeSheet === 'rule'`、`:399-423` 三区、`:391-394` 两按钮、`saveRule() :115`、`restoreDefaultRule() :104`、`openRuleSheet() :98`。
- 默认封面相册：`data/CoverAlbumRepository.ets`（357 行，`CoverAlbumImageItem :27`、`CoverAlbumItem :37`、`class :60`、`indexFileName :62`、`selectionPreferenceName :63`、`formatVersion :64`、`getAlbums :70`、`getSelection :74`、`previewPath :79`、`defaultCoverPath :92`、`rootDir :104`、`persist :138`、`toItem :159`、`load :182`、`loadSelection :193`、`setSelection :213`、`createAlbum :222`、`renameAlbum :233`、`deleteAlbum :243`、`hashFile :271`、`addImages :298`、`removeImage :341`）；UI 在 `pages/AppCoverSettingsPage.ets:427-471`（选择 sheet，缩略图 44×60）、`:472-526`（管理页，缩略图 64×88）、`:527-565`（编辑器）、`:566` 起（新建/改名面板）。
- 四开关与渲染：`components/BookCover.ets:93 effectiveCoverUri()`（`useDefaultCover` 真时走 `CoverAlbumRepository.defaultCoverPath(isNight)`）、`:291-295 coverHeight()`（`restrictCoverRatio`）；`pages/SearchPage.ets`、`pages/BookInfoPage.ets`、`pages/Index.ets:192` 与 `:6734`/`:7400` 两处挂载补传 `coverSettings`。
- 14 键备份：`data/BackupRepository.ets:946`-`:951`（写出，受 `:946` 的 `!ignoredCategories.includes('coverConfig')` 门控）、`restoreCoverSettings()` 定义 `:1825`（`:1825`-`:1839` 逐键读 XML 回填）、`:1535` 调用点、`:377`-`:382 alwaysIgnoredPreferenceKeys`（`defaultCover`/`defaultCoverDark` 天然不进）、`isSafeRootEntry()` 定义 `:3089`（`cover_albums/` 目录天然不进）。

**复原**：收尾把「使用默认封面」关、「默认封面」回「未选择相册」、「显示字体描边」开、「使用默认颜色」开、封面规则恢复默认后保存、删掉本轮新建的测试相册（AlbumA/AlbumB2/AlbumC）。模拟器全程竖屏，未改 `config.ini`。

**未做到 / 存疑**：
1. **`:86` A1（仅 WiFi）与 `:95` A10（网络书籍角标）本机不可观察**：`@ohos.net.http`/`http.createHttp`/`http://` 在 `entry/src/main/ets` 内零命中，`Image()` 只吃 `file://`；`pages/DiscoverPage.ets` 是示范数据页（`:62` 过滤 `this.sources` 常量）。两项只做字段 + 开关 + 存储 + 备份键，状态按 `docs/PARITY-RULES.md:52-56` 留 `未接`。
2. **`:180` D18 首屏封面预加载留 `未接`**：本地封面链路 `preload`/`PixelMap`/`ImageBitmap`/`MemoryCache` 零命中，`pages/BookshelfPage.ets:23-29` 有 `const BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS: number = 0;` 与「不新建预加载系统」的注释；上游那条「首帧灰底」现象的成因（Coil 内存缓存为空）在本地不存在，按计划「本机无法稳定复现可观察差异则留 `未接`」处置。
3. **`:131` B15 旧版迁移在文档收尾时改回 `未接`**：`grep -rn 'cover_album_migrated\|default-cover\|LEGACY' entry/src/main/ets` 零命中，`CoverSettings.defaultCover`/`defaultCoverDark` 只被 load/save/copy 搬运、全仓无人写值——既没有迁移实现，也暂时没有迁移对象。实现段收尾时按「无可迁数据」记为 `已接`，文档核对时按三值口径改回 `未接`，故本节之后 `docs/parity/ZIP-COVER.md` 盘面一度为 **57 已接 / 7 未接 / 2 不适用**（实现段证据包 `tmp/cover-impl-evidence.md:149` 记的是收尾前的 58/6/2）。**2026-11-09 起 C8 `coverRule.json` 的 ZIP 读写按实际代码改判 `已接`**（写出 `data/BackupRepository.ets:956`-`:960`、恢复 `:1468`-`:1481`），现盘面为 **58 已接 / 6 未接 / 2 不适用**，B15 仍是 `未接`。
4. **`:146` C6 规则求值 / `:149` C9 细粒度忽略开关**不在本轮 36 行内：默认规则脚本依赖 `java.base64Encode`/`java.ajaxAll`/`com.jayway.jsonpath.JsonPath`，终点是在线接口，本地无 JS 引擎与 `java.*` 桥，两项状态保持 `未接`。`:148` C8 `coverRule.json` 的备份读写已单独接通（写出 `BackupRepository.ets:956`-`:960`、恢复 `:1468`-`:1481`），不需要 JS 引擎——它读写的只是 `CoverRule` 9 字段的 JSON，已于 2026-11-09 改判 `已接`。
5. **`cryptoFramework.createMd('SHA256')` 合法性未查到**：`data/CoverAlbumRepository.ets:271 hashFile()` 用它生成图片文件名，离线 SDK 文档与项目既有代码里只查到 `createMd('MD5')` 一种用法（`data/BookRepository.ets:339-355 md5Encode16`）；实现里对 `createMd` 做了 try/catch，失败回落 `file-${Date.now()}-${sequence}` 唯一串。
6. **三处相册呈现差异**：根目录上游 `getExternalFilesDir(null)/cover_albums`、本地 `context.filesDir/cover_albums`；原子写入上游 `Files.move(ATOMIC_MOVE, REPLACE_EXISTING)`、本地 `albums.json.tmp` → 删旧 → `renameSync` 近似；相册 id 上游 `Uuid`、本地 `album-<时间戳>-<序号>`（全仓无 `util.generateRandomUUID`）。三处已写进对照表差异说明。
7. **屏幕证据只覆盖了 33 行中的一部分**：`tmp/cover-shots/` 共 22 张 PNG，其中以 `c<表行号>-<场景>` 命名的 17 张（另有 `c00-boot-bookshelf.png` 为装包后首屏），覆盖 A2、A4、B3、B4、B6、B7、B8、B9、C2、C5、C7；**A17/A18（夜间渲染）、A3/A8（默认封面与比例限制）、E1–E6（备份 14 键与相册不进备份）未取到本轮屏幕或 ZIP 证据**，这几项只有代码落点与可复跑命令。
8. **`docs/parity/ZIP-COVER.md` 的状态列在实现段提交（`1eb2812`）时一次性翻了 33 行**，其中 `:131` B15 随后改回 `未接`；其余 32 行在 r334 文档核对时逐行复核过代码落点，但**没有逐行重拍屏幕**——按第 2 级口径只能记「构建通过 / 覆盖安装成功」，不能记设备验收。

**本仓库提供开发预览源码，不代表稳定版、签名发行包或已完成 API 12 兼容验收。**

## 2026-11-16 N 端 r344 阅读域 UI 八批对齐（菜单配色 / 顶栏 / 底栏 / 更多操作 / 设置外壳 / 划词卡 / 搜索浮层 / 页眉与亮度条）

**设备**：DevEco 模拟器 `Mate 90 Pro`（`127.0.0.1:5555`），竖屏 1280×2832，密度 3.5，视口 365×809vp，包名 `io.legado.harmony`。

**范围边界**：只动界面。`entry/src/main/ets/reader/` 下七个排版引擎文件（画布、分页、卷曲、正文过滤、样式编解码、页标识、文字背景）零改动；朗读 / AI / 书源一律不做实现，只在界面上标注「未迁移」。浅色模式按本文件的现行约定不单独验收，跳过项逐条列在「未做到 / 偏离」里。

### 四条前置验证

| 项 | 做法 | 结论 |
| --- | --- | --- |
| P1 菜单底色链 | 设备偏好置 `readBarStyle=2`、`readMenuBgColor=#3A5F3A`（绿）、`readMenuContainerColor=#5F3A3A`（红），分别用 `titleBarIconStyle=0/1` 截图 | **改前实测为反向映射**：顶栏与底栏取到容器色（红），按钮取到硬编码灰 `#2A2B31`。与上游 `ReadBookMenuBar.kt:1033` → `surfaceContainerHigh`（菜单背景色）、`surfaceContainerLow`（容器色）的链一致地指出本地错在哪 |
| P2 两页 Pager | 临时探针页 `pages/TmpPagerProbe.ets`：`Column{ Swiper{ 长页 Scroll; 短页 Scroll }.layoutWeight(1); 页签行 }` | 三点全过：矮页不被拉成等高留白；页内纵向 swipe 不误触横翻；点页签切页不闪。探针已删，`grep` 零命中后重建 |
| P3 elevation 等价物 | 查 `.shadow(ShadowOptions)` 可用性与全仓先例 | `shadow` 在基线 `26.0.0` 可用（`components/BookCover.ets:299`、`pages/BookInfoPage.ets:730` 等 4 处先例 + 基线构建通过），但 ArkUI 只有单层投影，**不等价** Compose 双层 elevation；`pointLight` 是光照不是投影。批 6 先按 A 档 shadow 做探针，实测不可见后按退化条款改描边 |
| P4 构建环境 | `bash scripts/build-hap.sh` | `BUILD SUCCESSFUL`，无 `00308018 spawn java ENOENT`（该错误只在把 `DEVECO_STUDIO_HOME` 导成 Windows 风格路径时出现，脚本默认 POSIX 路径不受影响） |

### 八批逐批记录

| 批 | 提交 | 改了哪几处 | 上机看到什么 | 未验到 / 偏离 |
| --- | --- | --- | --- | --- |
| 1 菜单配色地基 | `44e6421` | 顶底栏底色改取菜单背景色、按钮底色改取容器色并收口 `#454B62`/`#303139`/`#2A2B31`；新增 `readerMenuItemFill`(`ReaderPage.ets:1472`)、`readerMenuSelectedFill`(`:1483`)、模块级 `mixHexColor`(`:8050`)；渐变改上浓下透 / 上透下浓且不再叠 background 实色 | 自定义双色下栏绿钮红、清空容器色后按钮回落绿、跟随阅读背景时跟纸色、底栏上沿透出正文、选中态与未选中一眼可分 | — |
| 2 顶栏 | `e6d24d0` | 两处书名 `maxLines(2)`、四处补 `readerMenuTextShadow`(`:1398`)、新增 `readerTopBarButtonOuterSize`(`:1388`，合并模式锁 40 / 玻璃 48 / 否则 40) 并套到图标钮与返回钮、新增 `readerTitleCapsuleBorder`(`:1407`) | dumpLayout 实测按钮 140→168px（40→48vp）、合并模式锁回 140px；长书名切两行带省略号；胶囊内书名仍一行 | 胶囊书源入口只留 `if (!this.book.isLocal)` 空分支，`book.isLocal` 恒 `true` 故**不可达**，未画假圆点 |
| 3 底栏 | `6bc2df9` | 新增 `readerBottomActionOuterSize`(`:1322`) 与具名常量 `BOTTOM_ACTION_PADDING`(`:590`)；换章钮 / 动作钮 / Swiper 高度算式跟玻璃开关；进度条删自绘竖条、`blockColor` 改强调色 `blockSize 14`；删无消费者的 `getProgressSliderThumbRatio()` | 40 档 140px 与改前一致、48 档 168px、拇指可见、翻页高度不抖 | **文字 11 号实测被裁**（「自动翻页」只显示「自动翻」），按任务书退化条款降到 10 号；上游 `unbounded` 不做；轨道色用前景色 20% 近似上游「强调色带 alpha」 |
| 4 更多操作面板 | `b6c8a01` | `READER_MORE_ACTIONS`(`:86`) 与 `READER_MORE_ACTION_DEFAULTS`(`data/ReaderMoreActionsRepository.ets:9`) 同序插入 5 项（23→28）；`isMoreActionApplicable`(`:3943`) 显式判这五项恒 `false`；三角补独立点击区与选中态；配置面板换 `List` + `onMove` 真拖拽、眼睛图标换 `UiSwitchControl`、删上下箭头与 `moveMoreAction` | 配置面板 28 行、新五项带「未迁移」、4 秒慢拖能换序且取消后回原；格子仍 23 格同序；点三角只变色不弹窗、点主体弹「尚未迁移」；图片样式仍直接开四项菜单 | 三角点击区在正式构建下不可达（三项主操作都未迁移），是在临时放开 `change_source|refresh|download` 的构建上验的，验完已还原重装；格子仍用 `Grid`，与上游 `Row`+`Spacer` 的最后一行对齐方式不同，判为可接受差异 |
| 5 设置面板外壳 | `43da00c` | 新增私有 `ReaderTabRow`(`ReaderSettingsPage.ets:4119`) 替换三套自绘页签（三处调用点）；头部改三分支（信息 32×32 返回钮 + 16 号标题 + 48 占位、更多居中标题无返回钮）；`settingsSheetHeight`(`:2349`) 三档上限对齐 0.8 并给 Swiper 加 200ms 过渡 | 四 tab 等宽 + 8vp 间隙 + 圆角 12 + 13 号、选中加粗亮字；切「信息」时第一个按钮不再是亮字（老 bug 已修）；信息页返回钮 32 比改动前 38 小、标题 16 号；更多页标题居中且无返回钮 | **走 B 档**：探针把信息页内容换成两行文字后面板高度完全没变，内容自适应高度在 ArkUI 的 Swiper 上未成立，原因是 `settingsSheetHeight()` 写死百分比；Swiper 拿不到换页偏移量，只做换页后一次过渡。`moreSettingsContent()` 里 7 个 `showNotMigrated` 开关、`menuSettingsTabPage` 未接项、信息页字体文件选择与取色器仍是原样 |
| 6 划词菜单卡片 | `378b7e1` | 新增 `readerSelectionCardColor`(`:1581`) 与 `selectionMenuColumnItem`(`:4985`)；展开态重写为 `Flex(wrap)` + 竖排条目 + 300vp 上限 + 末尾「编辑菜单项」；折叠态共用同一条目、分隔线改 `'66'`；更多弹层 `.width(readerContentWidth * 0.6)` 收住溢出并补淡入放大 | 条目图标在上文字在下居中；14 项探针下折成两行且卡片收在屏内；点「编辑菜单项」收菜单并打开设置；二级弹层从右端淡入 | **投影走 B 档**：探针下 `shadow` 在深色纸面采样与原背景完全同值，改 1vp 描边，上游 `menuShadowPadding` 的 12dp 外留白一并去掉。折行验证用了把 `READER_SELECTION_MENU_SUPPORTED` 临时扩到 14 项的探针，验完已还原 |
| 7 搜索结果浮层 | `22694e2` | 左右钮 44→56 并按退化条款改淡描边；结果条 `88%` 居中改满宽减 32 且补 top 12；pill 与三枚按钮内部按上游改（N/M 与章名 11、徽标 `H8 V4`、图标强调色、文字 13、第二枚补「主菜单」） | 实测 `Stack` 196px=56vp、内层 `Row [56,2440][1224,2580]`；首条只右钮、翻页后两钮并存；主菜单让位与结果条回来都成立；图标粉紫 `#FFC2D7` 与文字 `#E1D5D7` 不同色 | 左右钮淡入**没做**（`if` 分支首次挂载 `.animation()` 不播），仍是硬切；`shadow` 在深色纸面上采样四周全 `#1A1A1A`，故改描边而非两者都上 |
| 8 存废与故障项 | `0da81e1` | `isReaderHeaderVisible`(`:6742`) 改三档（1 显示 / 2 隐藏 / 其余跟随 `hideStatusBar`）并在 `onSystemBarSettingsChanged`(`:404`) 补 `onPaginationInputsChanged()`；`ReaderBrightnessBar`(`:4851`) 删竖排与横排两处数值文字、竖排宽度随玻璃开关 56/64、横排右端改纯占位；`ReaderBrightnessSlider`(`:4908`) 加 `.enabled(!this.brightnessAuto)` | 页眉四档行为全部符合，且隐藏状态栏开 / 关时正文首行位置 389 与 309 相差 80px 证明重排生效；竖排 196px=56vp、玻璃开 224px=64vp；`brightnessAuto=true` 时拖滑块亮度仍 100（拖不动）、关掉后变 94（能拖） | **8.2 快捷动作行未动代码**：三条路线的实测依据已在结论里列出，删不删、删到只剩哪一枚等指令；「拖动中先预览、松手才提交」未做（需新开预览回调并从 `ReaderPage` 透到 `Index`） |

### 8.2 快捷动作行的核对结论（未改代码）

关掉 `showQuickActions` 后五枚按钮的替代入口：搜索有底栏动作池（把 `bottomActions` 的 `search` 置 `true` 后底栏出现「全文搜索」，实测可点）与结果条「所有结果」；目录、设置、朗读都有底栏默认启用项（`DEFAULT_ENABLED_READER_ACTIONS = ['search','autoPage','catalog','voice','settings']`，见 `data/ReaderSettingsRepository.ets:683`）；**自动翻页只有底栏这一条路**，且它在顶栏默认池里不存在，用户若同时在底栏配置里关掉 `autoPage` 就彻底没有入口。因此 A 路线（默认关掉即可）基本成立，但自动翻页是单点依赖，倾向 B 路线（把这一枚挪进顶栏动作区）。**未拍板，等指令。**

### 复原

设备偏好逐个回读确认回到基线：`showQuickActions=false`、`readBarStyle=1.000000`、`readMenuBgColor`/`readMenuContainerColor` 空串、`titleBarIconStyle=0`、`bottomIconStyle=0`、`readMenuBottomBarBlurStyle=0`、`headerMode=0.000000`、`hideStatusBar=true`、`expandTextMenu=false`、`readBrightnessMode=0`、`brightnessAuto=true`、`readMenuTopBarLiquidGlassButtons=false`、`readMenuBottomBarLiquidGlassButtons=false`、`textSelectMenuConfig` 空串。设备侧 `/data/local/tmp` 的临时脚本与截图已删。

### 提交与体检

八个 commit 各自独立：`44e6421` / `e6d24d0` / `6bc2df9` / `b6c8a01` / `43da00c` / `378b7e1` / `22694e2` / `0da81e1`，每批一次 `git add` 且只用显式路径。每批收尾跑三项体检，最后一次结果：`doc-links.py docs` → `OK 所有 md 链接可解析（扫了 225 份）`；`parity-pipes.py` → `OK 所有表格行单元格数与表头一致`；`parity-rows.py --file TXT-READER.md` → `296 {'已接': 252, '不适用': 12, '未接': 32}`，与开工时逐位相同。

### 未做到 / 偏离总表

1. **浅色模式全部跳过**（按本文件约定），配色、投影、描边在浅色纸面上是否合规未验。
2. 批 3 底栏文字由任务书的 11 号降到 10 号：11 号在 8 列布局下实测被裁。
3. 批 5 内容自适应高度未成立，走 B 档固定百分比；上游「面板跟着内容缩」在 ArkUI 的 `Swiper` 上做不到。
4. 批 6 与批 7 的投影都由 A 档退到 B 档描边，依据是深色纸面上采样不可见；这是近似，不是与上游 elevation 等价。
5. 批 4 三角点击区、批 6 展开态折行各自依赖一次临时放开的探针构建，正式构建下三角那三格不出现、折叠项默认只有三项。
6. 批 8「拖动中先预览、松手才提交」未做；要接需改三处：`ReaderBrightnessBar` 的 `onChange` 拆成 preview / commit 双回调、`ReaderPage` 增加 `onReadBrightnessPreview` 入参、`Index.ets` 的亮度链路补 preview 入口。
7. 朗读 / AI / 书源一律未实现，界面上出现的相关项均带「未迁移」标记。

**等级说明**：以上「上机看到什么」一栏的内容都来自本轮设备截图与 `dumpLayout` 实测（截图留存在开发机 `tmp/`，不入公开仓库），可记第 3 级；未列入的项按第 2 级记「构建通过 / 覆盖安装成功」，不外推为设备验收。

### 追加（r344 之后）：8.2 快捷图标行按用户指令删除

| 项 | 内容 |
| --- | --- |
| 用户指令 | 对 8.2 快捷动作行的存废，用户答复「怎么还原上游怎么来」；上游 `ui/book/read/` 无此形态（全目录搜 quickAction 零命中），判定为整行删除。 |
| 改动 | `entry/src/main/ets/pages/ReaderPage.ets` 删 `@Prop showQuickActions`、挂载块与只在快捷行使用的 `struct ReaderControl`；`ReaderSettingsPage.ets` 删 `@Prop`/回调与「快捷图标行」开关（顶栏布局 tab 分支清空）；`Index.ets` 删 `@State showReaderQuickActions`、`setReaderQuickActions` 与全部透传。存储层（`ReaderSettingsRepository` 接口 / 默认值 / store 读写、`BackupRepository` ZIP 字段）保留不动，快照恒写 `showQuickActions: false`，旧偏好与备份往返不受影响。 |
| 构建 | `BUILD SUCCESSFUL in 1 min 7 s 477 ms` / exit 0；首次失败（快照缺 `showQuickActions` 字段，10505001）补常量后通过。 |
| 上机 | 顶栏下方书名/章名之后直接是正文（dumpLayout y 199–384 后接 Blank，无五圆钮）；设置「菜单 → 顶栏布局」tab 第一项变为「标题栏胶囊」，「快捷图标行」开关消失；底栏第一枚「自动翻页」点击后进入自动翻页且呈选中态高亮，入口未丢。 |
| 提交 | `13a3c1e`（3 files, +6/−67）；三项体检 doc-links OK（225 份）/ parity-pipes OK / parity-rows 296 {'已接': 252, '不适用': 12, '未接': 32}。 |
| 未验到 | 自动翻页的「顶栏入口」（上游 auto_page 可配到顶栏动作区）未实测——本地顶栏动作配置界面未迁移，用户需经底栏使用；存储层字段 `showQuickActions` 恒 false 未在深色主路径外验证。 |

## 2026-11-16 N 端 r346 主界面与阅读器 UI 对齐上游（11 批）

**设备**：DevEco 模拟器 `Mate 90 Pro`（`127.0.0.1:5555`），竖屏 1280×2832，密度 3.5，视口 365×809vp，包名 `io.legado.harmony`。

**性质与依据**：用户对着模拟器逐屏对比上游提了 29 条观感差异，随后明确「我写的所有反馈仅供参考，实际根据源码修改」。本批一律以 `<workspace>legado-with-MD3`（Kotlin）的源码为准，29 条只作为定位线索，取证产物在开发机 `tmp/evidence-*.md`（不入公开仓库）。开工 HEAD `c0e6e9b`。

**范围边界**：只动界面。`entry/src/main/ets/reader/` 下排版引擎文件零改动；书源引擎、WebDAV、远程书库、角色卡、朗读音频一律不做实现，界面上出现但无对应能力的项点击提示「未接入」。浅色模式按本文件 `:16` 的现行约定不单独验收。

### 逐批记录

| 批 | 主题 | 提交 | 上机看到什么 |
| --- | --- | --- | --- |
| 1 | 应用图标与启动闪屏 | `dab51f0` | 桌面图标变成深灰底（`#2E2D3D`）浅色书形 + 粉红圆环，与上游一致；`bm dump` 读到 `iconPath = "$media:layered_image"`，走的是分层描述符而不是兜底合成图。启动窗口底色：把常量临时改成红色后冷启动首帧采到 `R=254 G=0 B=0`，改回正式值后另一次冷启动采到 `R=17 G=18 B=23`（= `#111217`），说明 `setStartWindowBackgroundColor` 真的生效，深色主题冷启动不再白闪 |
| 2 | 欢迎页安全区 | `a152c38` | 清数据重进欢迎页：顶部图标完整可见、不被状态栏压；四页翻页正常；底部按钮箭头是图标不是全角字符 |
| 3 | 底部导航与手势条 | `4943a43` | 手势条整条落在底栏底色之内，五个图标一个都不与它重叠；逐个点五个 tab 都正常切页；选中指示器比改前更宽（64 而非 50）、标签字号更大。悬浮底栏切到 `themeUseFloatingBottomBar = true` 时仍是圆角胶囊 + 左右 16vp 外边距，没有双重让位 |
| 4 | 书架：分组栏 / 更多菜单 / 书卡 | `638709b` | 分组页签靠左、无大片空白、长分组名不折行；右侧按钮默认不出现，打开设置后出现；更多菜单 11 项、图标不再撞（导出书单与添加本地不再同一个图标）；网格卡只有封面 + 书名；未读角标在右上角、是数字卡片不是红色圆点。「本地未分组」默认隐藏，分组管理里可打开 |
| 5 | 详情页背景层与信息区 | `32a055f` | 背景明显变浓、seed 色跟着封面色走；四张动作卡有底色、卡 1 图标按在架状态变；标签行没有空白标签也不重复（`EPUB` + `5.23M`）；来源行只显示一个名字；简介区没有「小说简介」小标题；「最新 ·」后面不再是「封面」 |
| 6 | 详情页溢出菜单与编辑页 | `32e9dbc` / `00d9b9f` / `d73dbb5` | 溢出菜单列全 20 项（本地书多一项导出 EPUB），点未接入项底部弹「×× 未接入」；日志面板能弹出并显示空态「暂无日志」；编辑页按上游重排为封面行三个圆形图标按钮 + 类型下拉 + 知识卡 + 固定类型开关 + 七个字段；「+」弹出「添加标签」对话框 |
| 7 | 阅读器顶栏让位与底栏进度条 | `be0a8d3` / `487ef5d` | 阅读页顶栏按钮不被状态栏压；模糊模式切到「液态玻璃」后面板才出现模糊，默认档是带颜色的半透明面板；底栏进度条是 16vp 粗轨道 + 4×44 竖条拇指 + 小暗点刻度（像素采样：左段已选轨道、中段竖条、右段暗轨道带刻度）；朗读按钮图标换成上游的 `RecordVoiceOver` |
| 8 | 目录页四选项 + 一级设置页 | `a060e3f` / `58f606d` | 目录页底色与圆角跟主题走；书封 40×56、书名两行可点进详情（点后按 Back 回目录，未形成来回跳）；tab 字号 12、选中加粗、有水平内边距；信息页四行（含备注）且有间距；目录工具图标是 32dp 方盒；多选若干章后整行高亮（已选 `(34,35,40)` vs 未选 `(26,27,32)`）而不只是勾选圈；章节缩进不贴边；字数徽标有小卡片背景。一级设置页 11 行全部由 `UiAction` 渲染、行距均匀，`SettingsCategoryRow` 已删除；关于页图标按钮不再有 `#3A4054` |
| 9 | 搜索页全量 | `ecd209d` | 顶栏不被状态栏压且三个按钮左对齐；搜索框写「搜索…」、进页面自动弹键盘；「仅本书」在搜索框那一行的行尾且文案不再切「全部」；搜 `de` 出结果；结果卡角标在右上角显示 `0.1%`（不再是整数 0%）；加载时搜索框下有细进度条；空查询时 FAB 不显示 |
| 10 | 外观页预览卡与两个选择器 | `8b54f10` | 预览卡 128×256、圆角 16、三块抽象色块；点「草野」配色后三块全部变绿系（原先三个色值写死成灰，只有描边跟着变）；模式三档带图标、第一档更宽；配色卡片 64dp；关掉提示条后退出重进不再出现 |

### 未做到 / 偏离总表

1. **批 1 走了兜底一半**：`layered_image` 描述符本身可用、桌面图标已按上游图形显示，但启动窗口底色是运行时 API 改的，不是资源层 DayNight 生效——`module.json5` 的 `startWindowBackground` 仍指向 `base/` 那份 `#F6F4F0`，冷启动首帧仍有极短一瞬由系统先画，靠 `setStartWindowBackgroundColor` 追平。
2. **批 3 背景算法只改注释不改数值**：上游开模糊时面板 alpha = 0（全透明，靠 haze 显形），本地没有 haze 系统，全透明会让底栏彻底看不见，所以保留本地 `bottomBarBlurAlpha` 的 40% 半透明语义，只在代码注释里写明与上游的差别。
3. **批 5 简介三前缀未做**：上游 `useweb:` / `usehtml:` / `md:` 三个富文本前缀需要富文本渲染器，本地只做纯文本，代码里留了注释说明。批 8 的目录信息页另有一个剥 HTML 标签的近似实现（`displayIntro()`），注明了不等价 `HtmlFormatter`。
4. **批 5「最新 · 封面」是权宜修法**：把 EPUB 里叫 `封面` 的非正文章改名成 `封面（非正文）`，没有在算 `latestChapterTitle` 时整体跳过非正文章节（后者要改 `BookRepository` 的写库逻辑，风险高）。
5. **批 6 溢出菜单列了 20 项但只有 12 项能真跑**：`split_long_chapter`、`custom_button`、`re_sync_webdav`、`upload_to_remote`、`login`、`set_source_variable`、`set_book_variable`、`private` 等依赖书源引擎 / 远程书库 / 登录态 / 排版引擎，点击提示「未接入」。这是按用户「哪怕不做实际的功能也要把所有按钮做出来」的指令做的取舍。
6. **批 6 编辑页三个上游字段未做**：「书源分类」只有输入框没有来源（本地无书源），「我的标签」已做但不可拖拽排序（只支持增删改），「知识卡」四个按钮点击提示「未接入」（本地无角色卡数据）。「分组」字段是本地独有、上游编辑页没有，有意保留。
7. **批 7 玻璃档拇指未复刻**：上游玻璃档是 `ReadMenuLiquidSlider` 自绘 40×24 胶囊（`drawBackdrop` + 阻尼动画），ArkUI 系统 Slider 没有等价扩展点，现在是 4×44 竖条。另：`SliderBlockType.SHAPE` 在 ArkTS 里传不了 `RectAttribute`（编译报 `00305015 Rollup Error`），所以走「系统拇指涂透明 + 自绘竖条叠加」。
8. **批 7 Haze 档是近似**：ArkUI 无 haze，2 档映射成「两倍模糊半径」，代码注释写明不是等价实现。`applyReaderDisplayCutout()` 只读 cutout 的左/右/下三个方向、缺 `topRect` 与 `TYPE_SYSTEM` 这一独立缺陷只加了注释没改（竖屏主路径已被 `appTopInset` 覆盖）。
9. **批 8 长按全屏未做**：上游前三页长按 = 关 sheet + 开全屏页，本地没有全屏目录路由，代码里留了注释。目录多选菜单缺的 3 项（下载选中 / 删除角色分配 / 删除朗读音频）、目录工具菜单缺的 2 项（`download_all` / `split_long_chapters`）同样依赖域外能力，只补了 `expand_volume` / `coll_volume`。「正序/倒序 + 共 N 章」状态行上游没有，本地保留（它是排序状态的唯一提示）。卷头吸顶也是本地独有，保留。
10. **批 8 只改了一级设置页**：`ProfileSubPages.ets` 内 11 个二级设置页（书源管理 / 替换规则 ×2 / TXT 目录规则 / 词典规则 ×2 / 高亮标签 ×2 / 全部书签 / 阅读记录 / 缓存管理 / AI）仍是自绘、仍是硬编码色，需单独立项。
11. **批 9 高亮仍是一处一条结果**：本地数据结构 `ReaderSearchMatch` 只有一个 `excerptMatchStart`，同一段里的多处命中不会都标出来。改成数组会改动导航定位的唯一锚点（`onOpenResult(chapterIndex, position)`），判为不值得。200 条上限已删（换成 5000 兜底 + UI 文案删除），但没有做「每章 emit 后 await 一个宏任务」的性能兜底，实测搜 `de` 未卡。
12. **批 10 六个子面板未做**：上游背景图片 / 切换图标 / 首页与导航 / 顶栏与底栏 / 导航图标 / 标签颜色六个子面板全是 `AppModalBottomSheet`，本地是页内展开组或只弹提示，属形态差异。「切换图标」本地是 `onUnavailableAction`（上游有 `LauncherIconPickerSheet`）；`NavIconManageSheet` 与 `LabelColorManageSheet` 本地完全无入口。
13. **浅色模式全部跳过**（按本文件 `:16` 约定），配色、描边、模糊在浅色底下是否合规未验。

**等级说明**：以上「上机看到什么」一栏的内容都来自本轮设备截图与 `dumpLayout` 实测（截图留存在开发机 `tmp/`，不入公开仓库），可记第 3 级；未列入的项按第 2 级记「构建通过 / 覆盖安装成功」，不外推为设备验收。

### 提交与体检

14 个 commit 各自独立、每批一次 `git add` 且只用显式路径（`tmp/` 未被吞入）：

`dab51f0` / `a152c38` / `4943a43` / `638709b` / `32a055f` / `32e9dbc` / `00d9b9f` / `d73dbb5` / `be0a8d3` / `487ef5d` / `a060e3f` / `58f606d` / `ecd209d` / `8b54f10`。

三项体检结果：`doc-links.py docs` → `OK 所有 md 链接可解析（扫了 225 份）`；`parity-pipes.py` → `OK 所有表格行单元格数与表头一致`；`parity-rows.py --file TXT-READER.md` → `296 {'已接': 252, '不适用': 12, '未接': 32}`，与开工时逐位相同。

### 追加（r346 之后）：欢迎页第 4 页抽出公共件，外观页未跟进

欢迎页第 4 页（`entry/src/main/ets/pages/OnboardingPage.ets`）已改走新建的 `entry/src/main/ets/components/ThemeSelectors.ets`（198 行，两个导出 struct：`ThemeModeSelector`、`ThemeColorSelector`），提交 `0d9d769`。

**外观页 `entry/src/main/ets/pages/ThemeSettingsPage.ets`（1039 行）没有跟进**，仍是自己的两个私有 struct：`ThemeModeItem`（`:939-966`）与 `ThemePaletteItem`（`:969-1013`）。于是同一件事现在有两套画法，观感不同：

| 维度 | 外观页（`ThemeModeItem`） | 欢迎页（`ThemeModeSelector`） | 上游 |
| --- | --- | --- | --- |
| 选中底 | `themeColorSurfaceElevated`（tonal） | `themeColorAccent`（filled） | M3 `ToggleButton` 默认 `secondaryContainer`，两边都是近似 |
| 选中字/图标 | `themeColorTextPrimary` | `themeColorSurfacePrimary` | `onSecondaryContainer`，两边都是近似 |
| 未选字/图标 | `themeColorTextSecondary` | `themeColorTextTertiary` | `onSurfaceVariant` |
| 圆角 | 首尾 14、中间 0，档间无缝隙 | 首尾 20、内角 2，档间 2vp 缝 | `connectedLeading/Middle/TrailingButtonShapes()`，内角 = `ConnectedSpaceBetween` |
| 高度 | 靠上下 `padding({top:12,bottom:12})`，实测约 44 | 固定 40 | 40 |

配色卡一处关键差别：**外观页的选中勾有底色**（`.backgroundColor(this.themeColorAccent)` + 20 号 `#20212A` 勾，`:998-1002`），**欢迎页按源码不画底色**（`ThemeSelectors.ets:172-177`，只有 `size(40).clip(RoundedCornerShape(12))` + 24 号 `themeColorSurfacePrimary` 勾）。上游 `ThemeConfigScreen.kt:1157-1171` 那个 `Box` 确实没有 `background`，所以这一处欢迎页那版贴源码，外观页那版是旧的。

另有两处小差：名字与卡的间距外观页 8、欢迎页 12（上游 `Spacer(12)`）；描边动画时长外观页 200ms、欢迎页 180ms。

**为什么本轮没有一并改**：`tmp/ui-parity-impl-prompt.md` 批 10 已把外观页的预览卡与两个选择器列成独立一批（已实现并提交 `8b54f10`，那次动的是预览卡与选择器尺寸，没有抽公共件）。把外观页也换成公共件需要再改一次 `ThemeSettingsPage.ets`、重新构建、重新上机，属于同一批的延续工作，单独排。

**修法**（留给后续批次）：

1. `ThemeSettingsPage.ets:544-548` 三个 `ThemeModeItem(` 调用换成 `ThemeModeSelector({ selectedMode: ..., onModeSelected: ... })`。注意外观页的 `themeMode` 是字符串 `'0'/'1'/'2'`，公共件的 `selectedMode` 是 `number`，要转换。
2. `:556` 的 `ThemePaletteItem(` 换成 `ThemeColorSelector({ selectedIndex, isDark, onPaletteSelected })`。外观页的配色卡额外传了 `surfaceColor` / `upperColor` / `lowerColor` / `centerColor` 四个 `@Prop`，公共件内部用 `resolvePaletteColors(index, isDark)` 现算，不再需要这四个入参。
3. 删掉两个私有 struct（`:939-966`、`:969-1013`），并清掉只为它们存在的 `@StorageProp`。
4. 上机对比三处：模式档选中底色从 tonal 变 filled、配色卡选中勾从「有底色 + 20 号勾」变「无底色 + 24 号勾」、名字间距 8 变 12。**这三处是观感变化，不是纯重构，验收时要看屏幕。**


## 2026-11-16 N 端 r347 动效六批（启动闪屏 / 滚动回弹 / 点击反馈 / 页面转场 / 下拉刷新 / 主页指示器）

**设备**：DevEco 模拟器 `127.0.0.1:5555`（API 26，1280×2832，密度 3.5，视口 365×809vp），包名 `io.legado.harmony`。

**判据来源**：上游 `<workspace>legado-with-MD3`（Kotlin）源码，逐条对照 `MainActivity.kt` 的 NavDisplay 转场、`BookshelfScreen.kt` 的 `AppPullToRefresh`、`AppPullToRefresh.kt` 的 M3 指示器、`BookshelfViewModel.kt:1111-1117` 的刷新上限；平台默认值查 DevEco SDK 的 `scroll.d.ts` / `grid.d.ts` / `common.d.ts` / `list.d.ts` / `refresh.d.ts`。**只改 `entry/src/main/ets/` 下的 `.ets`，不动资源与 `module.json5`。**

### 做了什么

| 批 | 主题 | 提交 | 一句话 |
| --- | --- | --- | --- |
| 1 | 启动闪屏首帧 | `a659916` | `EntryAbility.onCreate` 用 `preferences.getPreferencesSync` 同步预读 `themeMode`/`paletteIndex`，算出深浅色后 `publishPaletteColors` 把八色灌进 `AppStorage`，赶在 `loadContent` 与 Index 的 `aboutToAppear` 之前；Index 根背景在「真值未就绪」那一段改用 `$r('app.color.start_window_background')` |
| 2 | 滚动回弹 | `7ae172b` | 纵向 `Scroll` 88 处补 `EdgeEffect.Spring`，`Grid` 9 处（7 处带 `{ alwaysEnabled: true }`、2 处内嵌改 `None`）。此后 `3db4c1c` 按容器语义收窄，现 `edgeEffect(EdgeEffect.Spring` 全仓 57 处（本轮动效批 3 又给书源调试页/编辑页补 2 处） |
| 3 | 点击反馈 | `1820f68` | 设置行用 `stateStyles` 换按压底色，菜单项 / 顶栏按钮 / 书卡 / 分组卡 / 底栏 tab 用 `clickEffect` 缩放 |
| 4 | 页面转场 | `b878608` | 新增 `routeTransition()`，八个非阅读分支挂 `.transition(...)`，阅读族沿用原 `readerRouteTransition()` |
| 5 | 书架下拉刷新 | `7f19980` | `BookshelfPage` 的卡片区包进 `Refresh`，按 `enableRefresh` 与编辑态收窄，Index 侧按分组与 `bookshelfRefreshingLimit` 取书 |
| 6 | 主页刷新指示器 | `067def6` + `f035a00` | 新建 `PullRefreshIndicator`，主页与书架都换成它；主页的假刷新（弹「尚未迁移」+ `setTimeout`）换成真重读。第一版画的是「圆片 + 静态图标 + 对勾」，**不符合上游**，`f035a00` 改成 Canvas 逐帧重算的「圆 ↔ 软爆裂」morph + 跟手旋转 + 刷新自转，内容层用 `.position({x:0,y:0})` 钉住不再被拖走 |

### 上机验证了什么

1. **批 1**：临时探针（已撤、未提交）对照实验。把 `preloadInitialThemeColors` 注释掉，日志是 `[B1PROBE] Index aboutToAppear surface=#F5F6F8`（浅色，即白闪来源）；恢复后是 `surface=#111217`（深色）。这是「首帧拿到的是深色」的直接证据。
2. **批 2**：`uitest` 慢速拖拽 + 途中抓帧 + 按最小残差估竖直位移。书架（内容不足一屏）下拉位移 −128 / −144 / −272 px 且松手后截图哈希完全回到基准；「我的」页底边上推 +160（平移后残差 0.000）/ +344 / +296；详情页 +184 / +392 / +400；三点菜单 4 帧位移恒为 0（`UiMenu` 的 `None` 未被误改）。
3. **批 3**：`uinput -T -d/-u` 按住后抓帧。设置「外观」行按压时该行 bbox=(47,735,1233,913) 像素由 (26,27,32) 变 (48,52,64)、相邻行不变；滑走取消后哈希回到基准且未跳页；顶栏返回按钮按压 bbox=(48,223,112,273)；书卡按压 bbox=(31,687,416,1296)；底栏「我的」tab 按压 bbox=(1112,2568,1192,2704)。书卡长按 900ms 仍进详情页（长按手势没被吃掉）。
4. **批 4**：设备端连拍（约 110ms/张）。书架长按书卡 → 详情页、详情页 → 编辑页、详情页 → 阅读页、详情页 → 目录、详情页 → 书架、底栏切 tab 各自都抓到至少一张中间帧；连点两次返回后最终帧与再等 2s 的帧哈希相同（无撕裂）。
5. **批 5**：书架下拉 → 出现指示器与「更新中」标记、松手后 toast「更新目录完成：已更新 1 本」；编辑态下拉无任何反应；新建分组 `b5test` 关掉「下拉刷新」开关后下拉无反应、重新打开后恢复；三点菜单「更新目录」仍走全量分支。
6. **批 6**：主页浅拉出现圆形卡片 + 刷新箭头（不是系统细线圆环），深拉图标变对勾；松手后不再出现「首页数据刷新尚未迁移」。真刷新用临时探针（已撤、未提交）打印下拉前后 `totalReadTimeMs=4646911 records=41`，两次完全一致，说明刷新真的执行且没把阅读记录覆盖回旧值。书架下拉是同一个圆形指示器。

### 没做什么 / 与上游的刻意偏差

1. **设置子页转场（KI-MOTION1，原记「仍无转场」已修）**。原记录说「根容器复用、挂 transition 看不到，要改那十几个子页选择点」——根因写错了：`grep -c 'profileSubpage' ProfileSubPages.ets` = 0，换子树实际在 `pages/Index.ets` 的 PROFILE_SUBPAGE 分支里那 35 个 `profileSubpage` 分支。动效批 4（提交 `8b4d9dd`）已在这 35 个分支 + 1 个 else 分支的根容器各挂 `.transition(this.routeTransition())`（8 → 44），ProfileSubPages.ets 一字未改。上机观感验证待补。
2. **转场不是整屏宽度滑动**。上游 `initialOffset = { fullWidth -> fullWidth }` 是整屏；本地固定 `40` / `-60` vp。整屏要在 ArkUI 里按 display 宽度算 vp，且横竖屏与折叠屏都要单独处理，收益不抵风险。
3. **转场时长 280 / 220ms，不是上游的 480 / 360**。上游那组值配的是 Android 的 motion spec；`Curve.FastOutSlowIn` 与 Compose 同名曲线接近但合成方式不同，480ms 在模拟器上实测发拖。
4. **`TransitionEffect.asymmetric` 代替方向感知**。上游 NavDisplay 知道「进入」与「返回」是两个 spec；本地是 if/else 换子树，同一个组件分不清自己是被推入还是被弹出，只能让出现演滑入、消失演左移淡出。返回时被返回的那一页也演「从右滑入」，看起来像又前进了一次——这是本地路由模型的固有偏差，**没有逐帧对齐上游，只保证有动画且不突兀**。
5. **抽帧粒度约 110ms**，比 280/220ms 的单段动画还粗，只能证明「中间存在过渡帧」，不能比对缓动曲线。
6. **横向 `Scroll` 12 处没加回弹**。横向回弹在鸿蒙上会把相邻内容拉进视口露出白边，上游横向列表没这个露白。
7. **`Refresh` 用 `builder` 而不是 `refreshingContent`**。`refreshingContent` 要构造 `ComponentContent`，在 `@Component` 里用不方便；`builder` 的代价是 API 12 注记说刷新过程中组件可能被销毁重建。返工后指示器带 Canvas 重绘状态（`pullDistance` / `spinClock`），理论上会丢重建前的中间态，但形变每帧都从 `pullDistance` 重算、自转从 0 重新起算，实测抓帧里没有断帧，故仍用 `builder`。
8. **WebDAV 备份信息不参与下拉刷新**。上游也是分离的两条数据流（`HomeViewModel.kt:328` 的 `refreshLatestBackup` 由别的事件触发，不在 `onRefresh` 链路里）。
9. **浅色模式逐项未验**。全部按深色主路径改与验，浅色只做到「不崩、不明显更差」。
10. **`bookshelfRefreshingLimit` 未上机验证**。公式照上游 `BookshelfViewModel.kt:1111-1117` 写了（`limit > 0 ? groupBooks.slice(0, limit) : groupBooks`），但模拟器书架只有 1 本书，构造不出「5 本书只刷前 2 本」的场景。
11. **「刷新中」的自转没有连帧证据**。首页刷新只跑约 20ms（探针实测首尾时间差），指示器来不及转就被收掉；连抓 70 帧（约 7.7s）在松手后全部同哈希。`startSpin()` 这条路径只有构建验证，**没有上机证据**。
12. **批 2 的阅读页滚动模式回弹观感未确认**。`uitest` 拖拽在 Canvas 上触发的是选区手势而不是滚动；分页模式点按翻页正常（1/16 → 2/16）。
13. **批 1 的冷启动白闪没有次数型证据**。10 次冷启动 × 5 帧亮度统计，修复前后都是零浅色帧——连续截图约 200–400ms 一张，抓不到不足 100ms 的闪屏窗口。这个方法的结论是「该法证明不了」，不是「已验证不闪」。

### 体检

`doc-links.py docs` → `OK 所有 md 链接可解析（扫了 225 份）`；`parity-pipes.py` → `OK 所有表格行单元格数与表头一致`；`parity-rows.py --file TXT-READER.md` → `296 {'已接': 252, '不适用': 12, '未接': 32}`（与本轮起点一致，本任务没有动对照表状态列）。

### 完成判据自检

- `edgeEffect(EdgeEffect.Spring` 当时 **97** 处（判据要求 ≥100：91 纵向 `Scroll` 中 2 处原有、1 处 `UiMenu` 是 `None`，实补 88；`Grid` 9 处中 7 处 Spring、2 处内嵌改 `None`；加上原有 2 处 Spring 共 97。**未达 100，差 3 处正是两条内嵌 Grid 与 UiMenu 那条 `None`，都是任务书要求保留的例外**）。此后 `3db4c1c`（feat(scroll): 按容器语义分类收回回弹）把 44 处浮层内改 `EdgeEffect.None`、甲类显式 `{ alwaysEnabled: false }`，数字被该提交取代；现全仓 **57** 处（动效批 3 又给书源调试页/编辑页补 2 处），97 不再是当前值。
- `clickEffect` 全仓 **7** 处（动效批 5 给三个共享设置行组件补的是 `stateStyles` 底色，未增 `clickEffect`）
- `Refresh(` 组件用法 **2 处**（`HomePage.ets:237`、`BookshelfPage.ets:2642`，旧记 `:219`/`:2595` 是旧快照），两处都有 `builder:` 指向 `PullRefreshIndicator`
- `首页数据刷新尚未迁移` 全仓 **0** 命中

### 批 6 返工（`f035a00`）

第一版指示器（`067def6`）画的是「40vp 圆片 + `AppGlyph` 静态图标 + 过阈值换对勾」，
用户两次指出不对：上游是「类似齿轮、会转、跟着拖动转、能拉的距离也更长」的形变图形，
而且界面本身不该被往下拖、只该拖出指示器。

**上游到底是什么形状**（查证，不是猜）：`AppPullToRefresh.kt:104-110` 用
`PullToRefreshDefaults.LoadingIndicator`，其形状来自
`LoadingIndicatorDefaults.DeterminateIndicatorPolygons` =
`listOf(MaterialShapes.Circle.transformed(rotateZ(360f/20)), MaterialShapes.SoftBurst)`，
即在**正圆与 SoftBurst 之间连续 morph**，同时整体旋转。SoftBurst 是圆润八瓣、实心无孔。
本地没有 `RoundedPolygon` 插值 API，用 `Canvas` 自绘径向连续函数
`r(θ) = R - depth*(R-R0)*(1-cos(8θ))/2` 近似同一条 morph 路径。

**返工过程中定位到的一个真 bug**：把旋转角加进取样角
（`theta = angle + i*Δ` 且半径也用同一个 `theta`）只是把闭合曲线换个参数起点重画一遍，
形状完全不变 —— 这就是用户说的「完全没有旋转」。判据：写了合成测试，对已知旋转
0/10/20/30/40/60/90° 的形状做 8θ 傅里叶相位估计，估计值随真实旋转单调变化（估计器可靠）；
而对真机抓帧跑同一估计器，相位恒为 0~1°，与合成结果矛盾。改成旋转矩阵作用在点坐标上
（`x = cx + px*cosA - py*sinA`）后，相位逐帧推进。

**其他两处非平凡改动**：

| 问题 | 现象 | 做法 |
| --- | --- | --- |
| 内容被整页拖下去 | 下拉时整页内容跟着手指平移，上游只有指示器进出 | 内容层加 `.position({x:0,y:0})`（`refresh.d.ts:100-104` 的官方手段），配套 `pullDownRatio(1)`、`maxPullDownDistance(120)`，指示器 `.zIndex(9999)`（否则被钉住的内容层盖住，实测只露出 9vp） |
| 拖拽期指示器纹丝不动 | 原实现常驻 `setInterval(16ms)` 轮询重绘，下拉手势占着主线程，定时器排不上队；松手后才补几帧 | 改数据驱动：`@Prop @Watch('pullDistance')` 在 `onOffsetChange` 里直接重绘；只有 `refreshing` 期间才起定时器做自转 |

**上机证据（深色，模拟器）**：

1. 连帧抓取：`uitest uiInput drag`（第 5 参是 velocity px/s，传 200 才是慢拖）+ 设备端
   `snapshot_display` 连拍（约 110ms/帧）。**注意顺序**：先起拖拽、sleep 0.35s、再连拍，
   反了会得到一堆完全相同的静止帧。
2. 书架下拉 40 帧，8θ 相位逐帧推进 `35.9 → 41.9 → 45.7 → 68.1 → 50.4 → 60.5`（mod 45°），
   振幅 `0.74 → 1.37` —— 边转边变形。首页下拉同样单调（`16.1 → 23.7 → 31.1 → 40.3`）。
3. 内容不动：把中间帧与基准帧求差，下半屏（`crop((0,1200,1280,2500))`）
   书架与首页**全部 `max diff = 0.0`**。
4. 形变终态目视：深色圆形容器 + 强调色圆润八瓣、无中心孔。

**返工后仍然存在、且不打算在本轮解决的偏差**：

- 上游 morph 走 `MaterialShapes` 多边形插值、形状序列更长（圆→软爆裂→圆），
  本地只有单个余弦径向函数，细节形状不完全相同；
- 刷新中的容器形状变化（`ContainedLoadingIndicator`）没做，容器始终是圆形；
- 自转只在 `refreshing` 期间跑，且没有连帧证据（见「没做什么」第 11 条）。

## 2026-11-18 N 端 r348~r350 阅读域视觉与手感修复（四批）

开工 HEAD `b939c21`，`git status --short` 无输出。四批各自一个提交，每批改完即构建 + 装包 + 上机取证：

| 批 | 提交 | 主题 | 改动文件 |
| --- | --- | --- | --- |
| 1 | `6eb6b7c` | 正文让开状态栏 | `entry/src/main/ets/pages/ReaderPage.ets` |
| 2 | `7ee1512` | 文字底部对齐按页定型 | `entry/src/main/ets/pages/LocalReaderPaginator.ets`、`entry/src/main/ets/reader/ReaderCanvasSurface.ets`、`entry/src/main/ets/pages/ReaderPage.ets` |
| 3 | `b3dc490` | 进度条拖动去重 / 松手回弹 / 竖条高度 | `entry/src/main/ets/pages/ReaderPage.ets` |
| 4 | `8a703a5` | 三个子页面顶栏让开状态栏 | `entry/src/main/ets/pages/TxtTocRulePreviewPage.ets`、`entry/src/main/ets/pages/FileManagerPage.ets`、`entry/src/main/ets/pages/ReadRecordOverviewPage.ets` |

### 批 1：正文让开状态栏（`6eb6b7c`）

新增 `private readerStatusBarReserve()`（`entry/src/main/ets/pages/ReaderPage.ets:4899`）：`hideStatusBar` 为真返回 0，否则返回 `appTopInset` 取整到 0.5vp。接进正文高度、画布纵向原点、页眉行原点、`onAreaChange` 实测扣高、书签角标 margin 五处；`onSystemBarSettingsChanged()` 去掉 headerMode 条件改为一律重排。详见 [`KNOWN-ISSUES.md`](KNOWN-ISSUES.md) 的 KI-REL10。

**修前 / 修后 A/B（同一本书第 262 章，像素带取自 `_verify_shots` 下的截图，`measure_text.py` 逐行统计亮度 > 60 的像素段）**：

| 版本 | 正文首行 | 状态栏 | 判定 |
| --- | --- | --- | --- |
| 修前（`b939c21` 的 `ReaderPage.ets`，`ab_old_paged.png`） | `y=24..100` | `y=59..100` | 首行与状态栏重叠，字压在时间上 |
| 修后（`ab_new_paged.png`） | `y=154..438` | `y=59..100` | 首行在状态栏下方 |

修前版本的代码证据：`appTopInset` 在开工版 `ReaderPage.ets` 里只有三处命中——一处注释、一处 `@StorageProp` 声明、一处顶栏按钮的 `.padding({ top: 12 + this.appTopInset })`，**正文排版链路零处读取**。

其余三项上机：①分页档翻 3 页后正文首行 `y=154..343`，仍在状态栏下方；②滚动档章标题 `y=268..404`，退出重进同位置（不是首渲染偶然）；③`hideStatusBar=true` 时正文与页眉一起上移（章标题 268→247）、状态栏图标消失，切回 `false` 后回到状态栏下方。

页脚口径：`buildReaderFooterDecoration()` 改成贴正文底边（`originYpx + bodyHeightPx`），实测页脚文字 `y=2722..2754` 与正文末行底 `y=2689` 不重叠、页脚底距画布底 78px≈22vp。

### 批 2：文字底部对齐按页定型（`7ee1512`）

摊分位移改由分页器算好写进 `LocalReaderPage.bottomJustifyGapByColumn`（`entry/src/main/ets/pages/LocalReaderPaginator.ets:298`），画布优先取页内值、取不到才回落 `layout.bottomJustifyGapByColumn`；删掉画布侧按当前页现算的 `refreshReaderBottomJustifyGap()` 及其 6 处调用。

**逐页翻 11 页、回翻 11 页**（测试书《TXT 测试用书》，571 章，分页档）：

| 页 | 行数 | 首行 y | 末行底 | 备注 |
| --- | --- | --- | --- | --- |
| 00 | 21 | 154 | 2699 | |
| 01 | 23 | 154 | 2645 | |
| 02 | 23 | 161 | 2659 | |
| 03 | 21 | 161 | 2618 | |
| 04 | 21 | 161 | 2672 | |
| 05 | 22 | 154 | 2645 | |
| 06 | 25 | 161 | 2686 | |
| 07 | 21 | 161 | 2631 | |
| 08 | 12 | 160 | 1578 | 章末短页，未被拉满（末行底距画布底 1254px） |
| 09 | 18 | 268 | 2674 | 换章，首行是章标题 |
| 10 | 26 | 154 | 2659 | |

回翻 11 页的末行底落在 2618 / 2659 / 2674 / 2631 / 2686 / 2645，与顺序翻同页一致。**往返一致性**：翻走三页再翻回来，21 行的 y 坐标与翻走前逐个相等（首行 `154..343`、末行 `2605..2699` 全表一致），说明位移随页定型，不再随「当前计算时刻」变。

单页行距实测（相邻行 top 差）`[254,151,95,95,95,146,101,96,95,145,102,152,98,149,88,102,96,151,95,145]`：常规行距 95px、段间距 145~152px。

A/B 对照（`textBottomJustify` 置 false 重进同页）21 行坐标与 true 时几乎相同（首行 154、末行底 2699，个别行差 1px）——该页剩余不足一行，按判据本就不摊分，**这张图不能用来证明摊分生效**；章末短页那张（12 行、末行底 1578）才是「末页不再被拉满」的直接证据。

⑤滚动档行距对比：`52_scroll_mode.png` 正文 18 行，pitches `[94,146,196,101,48,98,95,146,102,145,386,152,95,96,145,102,145]`，常规 94~102px、段间 145~152px，与分页档一致 ⇒ 本批对滚动档是 no-op。

**双列未验证**：模拟器竖屏只有单列。

### 批 3：进度条拖动去重与松手回弹（`b3dc490`）

1. **分页档拖动去重**：新增 `@State sliderDragPreviewPageIndex`（`entry/src/main/ets/pages/ReaderPage.ets:538`），`onChange` 里同一个 index 只提交一次。实测分页档从 8/10 起：拖 `556→700` 到 6/10、拖到 830 回 8/10、拖回 400 到 4/10，拇指 x_center 依次 836.5 / 678.5 / 836.5 / 363.5。**同页不闪烁的像素证据**：8/10 两次截图（拖动前与拖回后）逐像素比较，差异像素 778 / 3624960，其中 **正文区（y=130..2300）差异 0**，差异只在状态栏区 412px（时间从 08:26 变 08:29）与滑块区 366px（边缘抗锯齿）。
2. **滚动档松手不回弹**：`seekToProgress()` 开头先 `clearTimeout(this.scrollProgressTimer)`（`:5931`）。实测 `drag 292 2460 → 800 2460` 松手后 200ms 与 1300ms 两次截图竖条位置完全相同（`x=810..823 y=2385..2538`）。
3. **章节档拖动中不动、松手才跳**：`progressBehavior` 改 chapter 后 4 秒慢拖（`drag 285 → 900`），拖动中拇指停在 292.5、正文完全没跳；松手后拇指 900.5、跳到新章。
4. **拇指竖条高度**：Slider 与竖条容器两处 `.height(40)` 改 `.height(52)`（上游 `ReadBookMenuBarBottom.kt:162-166` 是 44 + 4×2）。实测改前竖条高度 146~154px、改后 144~154px，**两者最高都是 154px = 44vp 完整高度，改前并没有被真裁**；行程算法 `sliderThumbOffset()`（`entry/src/main/ets/pages/ReaderPage.ets:1619-1625`，`travel = sliderTrackWidth - SLIDER_THUMB_WIDTH`）**未改**，两端实测完整。

### 批 4：三个子页面顶栏让开状态栏（`8a703a5`）

三处都是「加声明 + 把顶栏高度和 `padding.top` 各加一份 `appTopInset`」，照 `entry/src/main/ets/pages/ReaderSearchPage.ets` 已在用的模式（`:44` 声明、`:386` `top: 14 + this.appTopInset`）：

| 页面 | 声明 | 顶栏改动 |
| --- | --- | --- |
| `entry/src/main/ets/pages/TxtTocRulePreviewPage.ets` | `:41` | `:191` `height(40 + this.appTopInset).padding({ left: 18, right: 18, top: this.appTopInset })` |
| `entry/src/main/ets/pages/FileManagerPage.ets` | `:28` | `:153` `height(48 + this.appTopInset).padding({ left: 11, right: 12, top: this.appTopInset })` |
| `entry/src/main/ets/pages/ReadRecordOverviewPage.ets` | `:345` | `:449` `top: 12 + this.appTopInset`（不补 height） |

上机取证（`row_runs.py` 量纵向亮像素行段）：
- 文件管理页 `b4_10_file_manager.png`：状态栏 `(59,100)`、顶栏行 `(192,243)`；dumpLayout 里「筛选 • 文件管理」bounds 顶 187 > 状态栏底 136。
- TXT 目录规则页 `b4_30_toc_rule_preview.png`：状态栏 `(59,100)`、返回键与三个图标行 `(171,240)`、标题 `(311,388)`；展开搜索 `b4_31_toc_search.png` 搜索框完整不被键盘挤。
- 阅读总览页 `b4_53_overview.png`：状态栏 `(59,100)`、顶栏文字行 `(183,240)`；dumpLayout「阅读总览」bounds 顶 178 > 状态栏底 100。

`FileManagerPage.ets` 的搜索框 `:164` `height(48)` 未动（搜索框不吃 inset）；`CatalogPage.ets` 未动（那是底部弹起面板，顶部是拖拽把手）；`ProfileSubPages.ets` 的九处 `.margin({ top: this.appTopInset - 8 })` 未动——这是一笔独立的负边距问题，本轮不碰。

### 没做什么

- **双页 / 双列未验证**：模拟器竖屏只有单列，批 2 的双列摊分、批 1 的横屏避让都没有设备证据。
- **浅色模式未验证**：全部上机取证都在深色模式下做的。
- **批 3 只改到高度**：行程算法没动，因为实测改前改后两端都完整（见上）。若后续有人报「拖到最右端拇指不到轨道末端」，那要另起一笔实测数据再改。
- `ProfileSubPages.ets` 九处负边距、`CatalogPage.ets` 拖拽把手：按任务范围没碰，只在 `KNOWN-ISSUES.md` 之外的本节记录。

### r351 返工：批 2 的单位错

验收方逐行读代码时发现批 2 引入一处单位错：分页器侧 `computeBottomJustifyGaps()` 整条链路是 vp（`currentPageCapacity()` 吃的是 `getBodyContentHeight()` 的 vp 值，`usedHeight` 累加的也是 vp），画布侧 `layout.bottomJustifyGapByColumn` 是 px（`ReaderPage.ets:6389` 已逐个 `context.vp2px()` 过）。`entry/src/main/ets/reader/ReaderCanvasSurface.ets` 把两路合并进同一个 `gaps` 数组时直接混用，页内分支的位移因此只有应有的 1/3.5，看不出「末页被拉满」的反面——摊分在跑，但跑得不够。

修法（`entry/src/main/ets/reader/ReaderCanvasSurface.ets:2057` 起）：页内值先乘 `vp` 再合并，`let gaps = layout.bottomJustifyGapByColumn;` 作默认值。不在分页器侧换算——分页器本来就不该知道 vpScale。

受控 A/B（同一本书同一章首页，`pageAnimation=0`，改 `textBottomJustify` 与安装包两个变量）：

| 版本 | `textBottomJustify` | 行数 | 正文末行底 y |
| --- | --- | --- | --- |
| 修复版 | false | 17 | 2676 |
| 修复版 | true | 17 | 2701 |
| 带单位 bug（r348 原样） | false | 17 | 2676 |
| 带单位 bug（r348 原样） | true | 16 | 2683 |

修复版开对齐相对关对齐末行下移 **25px**，带 bug 版只下移 **7px**，比值 3.57 ≈ 设备密度 3.5，与「漏乘 vp」的预期完全吻合。截图 `ab_fixed_off.png` / `u4_start.png`（修复版开）、`ab_buggy_off.png` / `ab_buggy_on.png`（带 bug 版两档）。

另修一处验收方指出的过时注释：`entry/src/main/ets/pages/ReaderPage.ets:6307` 的「页眉贴画布顶（originYpx = 0）」已与 `:6321` 实际行为不符，改为描述状态栏让位。该改动只碰注释，行为不变。

**这一批的教训**：r348 的验收只证明了「同一页翻走再翻回来逐像素不动」，那验证的是位移**随页定型**，不验证位移**量是否够**。当时 A/B 选的那页剩余不足一行、按判据本就不摊分，两版看起来一样，我把它当成「摊分不生效」的反证收下了——这是取样选错了。r351 换成章首页（剩余空间足够摊分）才暴露出量级差。

---

## 形状与面板实现批 1–4（r345 之后，对齐上游 AppModalBottomSheet）

目标：形状令牌从设置域接进阅读域，12 处手写弹层收敛到公共外壳。逐处映射见 `docs/history/shape-batch2-mapping.md`，三探针证据见 `docs/history/shape-batch0-probes.md`。

### 批 0 三探针（先探针后动手）

- 探针 1（`constraintSize` 内容驱动 + 上限）：`lines=2` 时面板高 64.6vp、`lines=30` 时 246.0vp，始终贴底 —— **通过**。
- 探针 2（Swiper 页测高 + 切页动画）：`onAreaChange` 必须挂 Scroll 内层 wrap-content Column（挂 Swiper 子页根只能读到父约束 400vp）；页 0 高 121.7vp、页 1 高 702.9vp，切页中间帧 413.7vp（非两端点）——证明 `animateTo` 补间平滑非瞬跳 —— **通过**。
- 探针 3（遮罩/抓手分类）：仅"点击关闭整屏遮罩"5 处统一 `#66000000`，面板底色与卡片叠层不动；抓手圆角上游源码未取证，保持 4。

三条探针定案：用普通 Column + `constraintSize({maxHeight:'80%'})`，不用 `bindSheet` detents / `SheetSize.FIT_CONTENT`（阅读器自绘 Canvas，`bindSheet` 层级会打架）。

### 批 1–3（源码接入 + 构建通过）

- 批 1：`data/ThemeCardStyle.ets` 拆 `resolveGroupCornerRadius`、修 `resolveCardCornerRadius`/`resolveCardBorderWidth` 签名与边框色令牌回落；`Index.ets` 调用点同步。构建通过。
- 批 2：`ReaderSettingsPage.ets` 按上游收敛 10 处卡片圆角，`@StorageProp('themeCardRadius')` 建依赖。构建通过。
- 批 3：新建 `components/ReaderSheetShell.ets`，12 处弹层统一复用（圆角 28 / 抓手 32×4 rsetHandle / 内边距 16 / 遮罩 `#66000000` / 内容驱动 + 80%）。构建通过。

### 批 4（设备验收通过，模拟器 127.0.0.1:5555 深色模式）

- 外壳（`ReaderSettingsPage.ets` asSheet 分支）去掉写死 `height`，改 `.constraintSize({maxHeight:'80%'})`；根 Column 浮层形态不写死 `100%`；Swiper 去掉 `layoutWeight` 按内容、加 `.height(animatedHeight)`（对齐 `ReadStyleSheet.kt:86` 的 `.pagerHeight(animatedHeight)`）。
- 高度动画按上游两层机制落地：外壳纯内容驱动 + 80%（`AppModalBottomSheet.kt:134-137/165`），Swiper 自身吃弹簧补间（`PagerHeight.kt:30`）。`recordPageHeight` 恢复无条件持续测高（对齐 `onSizeChanged`），删掉曾误加的"动画中禁测"自造逻辑与写死三档的 `settingsSheetHeight()` 及"本地做不到内容自适应"过期注释。
- 上机：`tmp-b4-final-global.jpeg` 全局页约 56% 高、`tmp-b4-final-menu.jpeg` 菜单页内容更多更高、`tmp-b4-final-info.jpeg` 信息页顶到 80% —— 高度随内容变化，抓手/28 圆角正常、无截断。切页补间由探针 2 中间帧证实。

**没做什么**：未在浅色模式单独验收（仓库口径不要求）；未逐帧录屏切页动画，用探针 hilog 中间帧替代；上游抓手圆角 2/4 未从源码取证，保持 4；`settingsSheetWidth()===3→100%` 对应上游哪个面板未确认，保留不改；未把 12 处弹层改成 `bindSheet`（层级冲突）。期间多次构建失败均为他人并发书源文件（DiscoverPage / BookSourceRepository / ProfileSubPages / BookSourceEditPage / SourceLoginPage），非本批文件，对方修好后最终 `BUILD SUCCESSFUL`。

### r347 交付核查后的回归修复（设备验收通过，模拟器 127.0.0.1:5555 深色模式）

用户逐条核查交付说明，确认①属实（我引入的死开关回归）、⑤属实（探针3 漏分类），授权"分离两键 + ①⑤一起修"。

- ① 死开关修复（源码接入 + 构建通过 + 设备验收）：`pages/Index.ets:135/3744` 新增广播 `themeGroupRadius = resolveGroupCornerRadius(snapshot)`（看 disable 开关），`components/settings/UiSection.ets:17/47` 分组卡片改读该键；`themeCardRadius` 保持不看 disable（普通卡片对齐上游 `GlassCard.kt` 的 BaseCard）。修前开关变死键、完成态判据③不过。链路 grep 成对：`Index.ets:135/3744` + `UiSection.ets:17/47` + `ThemeCardStyle.ets:136`。
- ⑤ 6 处点击关闭遮罩 `#99000000→#66000000`（`ReaderTextProcessingSheet.ets:368/386`、`ReaderPage.ets:4739`、`ReaderSettingsPage.ets:2640`、`ReaderMarkingEditor.ets:429`、`ReaderBookmarkEditor.ets:31`），探针3 漏分类补齐；非阅读域与 ReaderPage 内部叠层 `#88000000` 不动。
- 构建 `BUILD SUCCESSFUL in 1min25s`。
- 设备验收①：同一 UiSection 页面「我的→设置→下载与缓存」开关开/关对比，像素差分四角圆角弧区各约 52–56 像素差异、卡片中间内容区差异为 0——卡片圆角随开关从圆角变直角再恢复，非渲染抖动。同时确认外观页 `ThemeSettingsPage` 自身卡片用 `themeCardRadius`（普通卡片）不受该开关影响，符合上游「开关只作用于 SplicedColumnGroup」语义（`ThemeConfigScreen.kt:601` 开关 + `SplicedColumnGroup.kt:49-54` 消费）。

**没做什么**：⑤ 的 6 处遮罩改色仅做源码核对 + 构建通过，未逐处上机确认色值（属纯色值统一、非行为变更）；未做浅色专项（仓库口径不要求）。

### r352 在线书源 12 批（P0–P11）收尾验收

- 本段是书源模块（P0 准入 + P1–P10 实现 + P11 收尾）的统一验收记录，逐批提交号、P0 三轮数据、跑通的真实源与未验证清单见[批次交付报告](booksource/BATCH-REPORT.md)。本段只记「验过什么、怎么验的」。
- **P0 三轮准入（不修改本仓、纯验证）**：P0 多样本 ok 4/30=13.3%；P0-bis 挂 ArkWeb 后 p_A 43.3%；P0-ter 修 `AnalyzeUrl.cleanBaseUrl` URL 拼接缺陷后 A1 60.0%[46.4–73.6]、A2 60.0%、A3 0%、A4 0%、p_all 44.6%。整体未过 50% 硬线，按判据交回数据、不擅自改计划；A1/A2 纯 URL 源单独达立项门槛，故实现范围收敛为 A1+A2，A3/A4/C 列为显式缺口（KI-BS4）。
- **构建**：P1–P10 每批改动后均 `BUILD SUCCESSFUL`；P10 修 @BuilderParam 崩溃后 1min9s、修两处 UI 瑕疵后 1min14s。构建环境 Git Bash + `unset DEVECO_STUDIO_HOME` + `DEVECO_SDK_HOME=D:/.../sdk`。
- **离线自测**：`tmp/p0ter_urltest.py` URL 八用例全过；`tmp/p7_parse_test.js` 发现分类四写法六例全过；`tmp/p8_progress_test.js` Jaccard 进度迁移六例全过；`tmp/p9_login_test.py` 904 库 111 登录源表单解析 24/24（467 控件）全过；`tmp/p10_logic_test.py` 调试 key 协议 6/6、分派 5/5、四档过滤判据、1000 条尾保留全过。
- **上机验收（模拟器 127.0.0.1:5555 深色模式）**：
  - P3 多源搜索：36 源 19–22 秒返回 568+ 结果，边搜边出 36 次进度回调、193 条多源命中，TOP1《剑来》17 源命中排第一；第 5 源触发取消后接引擎 `AnalyzeUrl.setCancelCheck`，收口从 7.3s 降到 3.9s。
  - P3-E 在线正文链：搜「剑来」→ 77读书网在线目录 1362 章 → 正文 770 字，打开能读；在线 Book 落库往返 origin/tocUrl/originName/kind/isLocal 全对。
  - P4 管理页：真实界面 904 条列表、搜索「笔趣阁」收敛 7 条、分组筛选、七种排序、长按多选、11 项批量操作、条目菜单 7 项全部显示；修批量面板残留 bug（统一 `exitSelectionMode` 收口）后复验通过。
  - P10 调试页（r352 当场补证）：详情页/管理页菜单进入调试页不崩溃；填「我的」示例开始调试产出「过程」「错误」两条带耗时与时间戳的日志；点「错误」过滤从 2 条收敛到 1 条；点日志卡片弹出详情浮层（顶部标签 + 关闭 + 完整 message），截图 `tmp/p10detail.jpeg`。
  - P10 前发现一处真实崩溃：`TypeError: class constructor cannot called without 'new'`，根因是 `TopBar.ets` 的 `@BuilderParam` 槽位传了内联 lambda 直接实例化自定义 struct；修法为 5 个页面（BookSourceDebugPage/DiscoverPage/BookSourceEditPage/SourceLoginPage/SourceWebPage）各加 `@Builder` slot 方法并改传 `() => { this.xxxSlot() }`，修后逐页真机复验不再崩溃。
- **七表盘面**：P0–P11 之后只把 `docs/parity/BOOKSHELF.md:307`「动作卡·换源」由未接改已接（P8 已真实接通，原文 `onUnavailableAction('在线换源将在 P5 接入')` 已过期）；其余书源相关未接行按源码逐行核对后保持未接，不为凑数字改状态。三件套 doc-links / parity-pipes / parity-rows 复跑全 OK，七表合计仍 1226。
- **没做什么（诚实清单）**：A3/A4/C 类脚本源与代码模板规则不承诺；`java.*` 桥 32 方法未支持（KI-BS4）；书源回调按钮、简介三种渲染、角色/知识/事件卡、批量换源/下载、在线进度持久化、目录定时刷新、旧版 `myBookSource.json` 导入、keyboardAssists 表均未做（KI-BS1/3/5/6）。真机（非模拟器）联网抓取、登录凭据端到端、换源落库后的跨会话进度迁移未单独上机；这些列入交付报告「未验证清单」，不以「已验证」表述。

### 排版语义层 批 0：令牌文件 + 三探针 + 真机行高（2026-11-20）

- **改了什么**：新建 `entry/src/main/ets/components/typography/TypographyTokens.ets`（24 槽位字号/行高常量 + `TextStyleToken` 接口 + `TypographySlot` 联合类型 + `resolveTextStyle` 24 分支查表）；探针结论与 11 个实测行高写入 `docs/KNOWN-ISSUES.md` 排版段。未动任何 `.fontSize()` 调用点，未动 `components/UiTokens.ets`。
- **强制重编**：批 0 按任务书删除 `entry/build/default/intermediates/loader_out`、`intermediates/loader`、`cache` 三目录后跑 `bash scripts/build-hap.sh`；探针阶段迭代构建三次（探针 A 编译失败→注释 A→BUILD SUCCESSFUL→字重对照→BUILD SUCCESSFUL），恢复临时入口后最终 `BUILD SUCCESSFUL in 1min43s`（ERROR 0，仅 ArkTS 既有 WARN + 一条 `@Entry struct export` 建议性提示）。
- **上机（模拟器 127.0.0.1:5555，API 26，深色，密度实测 3.5）**：临时把 `EntryAbility.ets:137` loadContent 与 `main_pages.json` 入口指向探针页，装 HAP 后 `uitest dumpLayout` + `snapshot_display` 取证；验完两处入口已恢复（`pages/Index` / `["pages/Index"]`），探针页与 `TextExtend.ets` 已删除。
  - 探针 A `@Extend` 跨文件：不通过，编译报 `Property 'slotTitleMedium' does not exist on type 'TextAttribute'`（import 本身成功，但跨文件属性扩展未注册到调用方）。
  - 探针 B `AttributeModifier<TextAttribute>`：字号+行高+字重三者全生效。字重严格对照——同文本同字号，Normal 行宽 545px、挂 `titleMediumEmphasized` 的 B 行宽 553px（+8px）、高 84px=24vp。注意 `AttributeModifier`/`TextAttribute` 是全局声明类型，从 `@kit.ArkUI` import 会报 not exported，直接 implements 即可。
  - 探针 C `.font({size,weight})` + `.lineHeight()`：字号+字重生效（宽 553px 同 B），但 `Font` 接口无 lineHeight 字段，行高必须单独一行。
  - 11 个行高实测（bounds 高 / 3.5 得 vp）：40 / 30.857 / 26.571 / 22.857 / 24 / 20 / 25.429 / 22.857 / 16 / 18.571 / 17.429，与令牌表 11 值逐个吻合，最大偏差 0.099fp——Material3 规范比推算的行高上机确认可用，无需修正。
- **守恒检查**：本批 0 未迁移任何 `.fontSize()` 字面量，1282 处字面量 + 77 处变量保持不变（下一批开工前基线）。
- **没做什么（截至批 0 时点）**：15 号字归属当时待拍板（用户已于本日拍板「怎么还原上游怎么来/还原上游才是最高宗旨」，口径见 `KNOWN-ISSUES.md` 排版段）；批 1–8 当时一行未改（批 1 见下段）；`UiTokens.ets` 9 个常量按约定留到迁移 60% 后再统一；33 处 `.lineHeight()` 未批量迁移。

### 排版语义层 批 1：14 号 321 处 → TITLE_SMALL / LABEL_LARGE（2026-11-20）

- **改了什么**：42 个 `.ets` 文件里 `.fontSize(14)` 共 321 处全部换成槽位常量——`TITLE_SMALL` 287 处、`LABEL_LARGE` 34 处。分流按任务书 5.2：邻近有 `.maxLines(` / `.textOverflow(` 的单行文本→`LABEL_LARGE`（较小行高 18.67），其余→`TITLE_SMALL`（较大行高 20）。每个文件加一行对应层级的 import（pages/→`../components/typography/TypographyTokens`，components/→`./typography/TypographyTokens`）。用 `tmp/scan_batch1.py` 侦察、`tmp/replace_batch1.py` 先 `--dry` 预览再实改，逐文件按原换行符字节级写回（`core.autocrlf=true`，脚本读字节判定 CRLF/LF 后原样保留）。
- **为什么**：`TITLE_SMALL` 与 `LABEL_LARGE` 字号同为 14（取自 `TypographyTokens.ets` 常量，实测确认），所以本批是**等值替换**，视觉零变化；分流只为把语义标注落到正确槽位，真实行高差异（20 vs 18.67）留到行高独立批次处理。
- **强制重编**：删 loader_out/loader/cache 三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min50s`，ERROR 0（仅既有 `@Entry struct export` 建议性提示）。
- **守恒检查**（Python 统计工作区字节）：字面量 1282−321=**961**、变量 77+321=**398**、和 **1359**（守恒成立）；14 号字面量残留 **0**；42 文件常量替换合计 **321**，import 齐全、0 异常。
- **上机比对（模拟器 127.0.0.1:5555 深色主路径）**：`tmp/typography-batch1/before-dark.jpeg` 与 `after-dark.jpeg`，PIL 逐像素比对 **最大差 0、差异像素 0 / 3,624,960**，完全一致——等值替换无视觉回归。改前图因探针入口未重装曾误截到探针页，重装恢复版 HAP 后重截为书架主页，比对有效。按仓库口径跳过浅色专项；未单独截 fontScale=16 图（等值替换字号数值未变，大字号下同样不变，属代码级推论非上机实测）。
- **没做什么（诚实清单）**：13 处 `.fontSize(14)` 同行带手写 `.lineHeight(20/21/22)`（`AppBackupSettingsPage.ets:208/230/253`、`BookInfoPage.ets:555/950/967/971/979`、`BookshelfManagePage.ets:538`、`OnboardingPage.ets:71/75/86/102`）**行高原样保留**——其中 21/22 上游无对应、属偏离值，按"还原上游"本应归位到槽位行高（20 或 18.67），但任务书第十节第 3 条把 33 处 lineHeight 列为独立批次、明令字号批次不动，故本批未改，列为后续行高批次的明确待办。未动 `UiTokens.ets`、未碰阅读域 Canvas 链。

### 排版语义层 批 2：13 号 231 处 → LABEL_MEDIUM（2026-11-20）

- **改了什么**：36 个 `.ets` 文件里 `.fontSize(13)` 共 231 处全部换成 `LABEL_MEDIUM`（13 号只命中上游 `labelMedium` 一个槽位，单值单映射、无需语义分流）。其中 31 个文件批 1 已 import 过 TypographyTokens，本批把 `LABEL_MEDIUM` 按字母序合并进现有大括号（如 `{ LABEL_LARGE, TITLE_SMALL }` → `{ LABEL_LARGE, LABEL_MEDIUM, TITLE_SMALL }`）；另 5 个新文件新增 import。用 `tmp/replace_batch2.py --dry` 预览后实改，逐文件按原换行符字节级写回。
- **为什么**：`LABEL_MEDIUM` 字号就是 13，等值替换、视觉零变化；把 13 号字归到唯一对应槽位。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min51s`，ERROR 0（仅既有建议性提示）。
- **守恒检查**（Python 工作区字节统计）：字面量 961−231=**730**、变量 398+231=**629**、和 **1359**（守恒）；13 号字面量残留 **0**；`LABEL_MEDIUM` 引用 **231**、import 异常（重复/缺失）**0**。
- **上机比对**：`tmp/typography-batch2/before-dark.jpeg` 与 `after-dark.jpeg` PIL 逐像素比对，最大差 **0**、差异像素 **0 / 3,624,960**，完全一致。按仓库口径跳过浅色专项；等值替换未单独截 fontScale=16 图（代码级推论）。
- **没做什么**：未动行高（本批 13 号处若有同行 lineHeight 一律保留）；未动 `UiTokens.ets` 与阅读域。

### 排版语义层 批 3：12 号 199 处 → BODY_SMALL（2026-11-20）

- **改了什么**：36 个 `.ets` 文件里 `.fontSize(12)` 共 199 处全部换成 `BODY_SMALL`（12 号唯一命中 `bodySmall`，单值单映射）。用通用脚本 `tmp/replace_single.py 12 BODY_SMALL`（先 `--dry` 预览）合并/新增 import、按原换行符字节级写回。
- **为什么**：`BODY_SMALL` 字号 12，等值替换、视觉零变化。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min46s`，ERROR 0。
- **守恒检查**：字面量 961−231−199=**531**、变量 398+231+199=**828**、和 **1359**（守恒）；12 号残留 **0**、`BODY_SMALL` 引用 **199**、重复 import **0**。
- **上机比对**：`tmp/typography-batch3/before-dark.jpeg` 与 `after-dark.jpeg` 逐像素最大差 **0**、差异 **0/3,624,960**，完全一致。按仓库口径跳过浅色专项；等值替换未单独截 fontScale=16 图。
- **没做什么**：未动行高、`UiTokens.ets`、阅读域。

### 排版语义层 批 4：11 号 130 处 → LABEL_SMALL（2026-11-20）

- **改了什么**：31 个 `.ets` 文件里 `.fontSize(11)` 共 130 处换成 `LABEL_SMALL`（11 号唯一命中 `labelSmall`）。通用脚本 `tmp/replace_single.py 11 LABEL_SMALL` 合并/新增 import、按原换行符字节级写回。
- **为什么**：`LABEL_SMALL` 字号 11，等值替换、视觉零变化。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 2min8s`，ERROR 0。
- **守恒检查**：字面量 531−130=**401**、变量 828+130=**958**、和 **1359**（守恒）；11 号残留 **0**、`LABEL_SMALL` 引用 **130**、重复 import **0**。
- **上机比对**：基线截图首次误截到「我的」页（设备停留在上次位置），force-stop + start 回书架页重截后有效；`tmp/typography-batch4/before-dark.jpeg` 与 `after-dark.jpeg` 逐像素最大差 **0**、差异 **0/3,624,960**。按仓库口径跳过浅色专项；等值替换未单独截 fontScale=16 图。
- **没做什么**：未动行高、`UiTokens.ets`、阅读域。

### 排版语义层 批 5：15 号 106 处 → TITLE_MEDIUM/LABEL_MEDIUM/LABEL_LARGE（2026-11-20）

- **改了什么**：30 个 `.ets` 文件里 `.fontSize(15)` 共 106 处，按逐处语义定档换成三档常量：`LABEL_LARGE`(14) 51 处、`TITLE_MEDIUM`(16) 41 处、`LABEL_MEDIUM`(13) 14 处。这是**唯一字号变化**的批次。
- **怎么定档的**：扫描每处准确源码行（`tmp/scan_batch5.py` → 106 条上下文），经四版分类器迭代（v1 文案匹配误判多；v2 onClick/控件类型；v3 基于准确 cur 行；v4 补 prev 行 + 6 处人工 override），最终决策表 `tmp/typography-batch5-final.json` 逐处含 `rel:line`/档位/依据/源码行。规则：按钮（`取消/确定/删除/导入/保存…`）与输入框（TextInput/TextArea 带 placeholderColor）→LABEL_LARGE(14，上游 Button=labelLarge、本地 FONT_INPUT=14)；说明/空状态（`暂无/加载失败`）/符号（`⌄`/`+`）/开关值→LABEL_MEDIUM(13)；其余行主标题/右侧值/条目名/状态→TITLE_MEDIUM(16，上游 SettingItem titleMedium)。用 `tmp/replace_batch5.py` 按决策表逐行精确替换（非按值全替）。
- **为什么**：用户两次强调「怎么还原上游怎么来 / 还原上游才是最高宗旨」，15 号字上游无对应，按任务书甲方案逐处归到上游语义档位；已写入 `KNOWN-ISSUES.md` 15 号字决策段。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min54s`，ERROR 0。
- **守恒检查**：字面量 299−106=**193**、变量 1060+106=**1166**、和 **1359**（守恒）；15 号残留 **0**；106 处替换逐处校验与决策表一致 **0 错误**；重复 import **0**。
- **上机比对**：书架主页 0 差异（该页无 15 号字元素）；「我的」页与设置首页逐屏确认渲染正常、无错位裁切。按仓库口径跳过浅色专项。
- **没做什么（诚实清单）**：30 文件/106 处未逐页截图（用户已确认接受定档）；未单独截 fontScale=16 图；与等值批次不同，本批**不能用像素零差异证明正确**，视觉变化是预期的上游还原，逐处依据以决策表为准。未动行高（15 号处若有同行 lineHeight 保留）、`UiTokens.ets`、阅读域。

### 排版语义层 全仓终验（批 0–8 收口，2026-11-20）

- **终验命令**（Python 遍历 `entry/src/main/ets` 全部 254 个 `.ets`）：`.fontSize(数字字面量)` **0 处**（改造前 1282）；`TypographyTokens` 槽位常量引用 **1350**；其它变量/表达式 `.fontSize()` **9**；字面量+槽位+其它 = **1359**（守恒成立，改造前 1282 字面量 + 77 变量）。
- `TypographyTokens.ets` 导出 **48** 个常量（24 字号 + 24 行高）全部在用；引用槽位常量却缺 import 的文件 **0**；重复 import **0**。
- 非 TypographyTokens 的既有常量引用（FIELD_INPUT_SIZE / MENU_FONT_SIZE / PROFILE_*_SIZE / FONT_* 等，共 9 类）属本地其它模块既有令牌，按任务书「UiTokens 9 常量留到迁移 60% 后统一」不动。
- 各批构建全通过：批 0 `1min43s`、批 1 `1min50s`、批 2 `1min51s`、批 3 `1min46s`、批 4 `2min8s`、批 5 `1min54s`、批 6 `2min19s`、批 7 `1min50s`、批 8 `1min59s`，均 ERROR 0（仅既有 `@Entry export` 建议性提示）。
- **任务书第十二节文档错误已修**：`ARCHITECTURE.md:81`、`FEATURES.md:374`、`GLOSSARY.md:15`、`KNOWN-ISSUES.md:1496-1498/1618` 的旧数字（1,189、5 个消费、零消费、没有排版层）改为实测 1,282 / 已建成 / 6 个消费。
- **未纳入本任务、诚实移交**：33 处手写 `.lineHeight()`（其中 13 处 21/22 偏离上游）留独立批次；字重 `*Emphasized` 未批量接入（探针 B 已验证 `AttributeModifier` 可行）；浅色专项按仓库口径跳过。以上三项随后由「修正偏离上游」任务（goal-e254d796）接续处理，见下方三段。

### 修正偏离上游 ①：33 处手写 lineHeight 统一（2026-11-20，goal-e254d796）

- **改了什么**：材料 `tmp/typography-evidence.md:919-957` 列 33 处手写 `.lineHeight()`。脚本 `tmp/scan_lineheight.py`→`lineheight-scan.json/.tsv`、`tmp/pair_lineheight.py`→`lineheight-pairs.json/.tsv` 按邻近 fontSize 槽位精确配对：32 处固定值配到对应槽位行高常量（TITLE_SMALL=20 / LABEL_MEDIUM=17.33 / BODY_SMALL=16 / LABEL_SMALL=16 / TITLE_LARGE=22.91 / LABEL_LARGE=18.67 等），1 处 `ReaderPage.ets:5381` 动态 `Math.max`（阅读器 Canvas 自绘，任务书明确不动）跳过。`tmp/fix_lineheight.py --dry` 预览后实改，合并 import、按原换行符写回，`SKIP={"ReaderPage.ets"}`。
- **为什么**：这 32 处行高原本是散落的数字字面量，其中 13 处 21/22 上游无对应，属"偏离上游"；换成槽位行高常量后与令牌层同源，语义自洽。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min49s`，ERROR 0。
- **守恒验证**：数字字面量 `.lineHeight(数字)` **0**、槽位行高常量 `.lineHeight(XXX_LINE_HEIGHT)` **32**、动态保留 **1**（ReaderPage Canvas）。
- **上机比对（深色）**：书架首页与改前逐像素差 **0**；导航到设置→备份与恢复页截图 `tmp/lineheight-fix/backup-page.jpeg`，渲染正常无文字重叠。按仓库口径跳过浅色专项。
- **没做什么**：ReaderPage.ets:5381 动态行高未动（Canvas 自绘，任务书明确排除）；未逐页截图其余设置子页。

### 修正偏离上游 ②：UiTokens 9 个 FONT_* 常量按上游语义统一（2026-11-20，goal-e254d796）

- **最高口径**：用户 m01314/m01315 重申「怎么还原上游怎么来」，否决了「按数值近似映射丢字重」方案；范围收窄到有 FONT_* 语义锚点、能精确还原的 settings 组件族 32 处（m01451 选定）。
- **改了什么**（`tmp/unify_font_const.py` 整份重写、单通道、按原换行符写回）：11 个消费文件共 32 处 `.fontSize(FONT_*)` 按上游 settingItem 语义换成 TypographyTokens 槽位常量，并从 UiTokens import 移除 FONT_* 名字；UiTokens.ets 删全部 9 个 FONT_* 定义（含 3 个零消费 PAGE_TITLE/COLLAPSED/INPUT_LABEL）。
  - `FONT_ROW_TITLE`(16)→`TITLE_MEDIUM`(Normal) 10 处——上游 title→titleMedium(Normal)；其中 `AppLabSettingsPage.ets:78` 原本带 Medium，保留 `TITLE_MEDIUM + .fontWeight(Medium)` 不强行改名（视觉零变化、仍符合上游）。
  - `FONT_ROW_DETAIL`(12)→`BODY_SMALL_EMPHASIZED` + 补 `.fontWeight(Medium)` 7 处——上游 description→bodySmallEmphasized(Medium)。
  - `FONT_ROW_OPTION`(13)→`LABEL_MEDIUM_EMPHASIZED` + 补 `.fontWeight(Medium)` 5 处——上游 option→labelMediumEmphasized(Medium)。
  - `FONT_SECTION_TITLE`(14)→`LABEL_LARGE_EMPHASIZED` 3 处（原本已带 Medium，不重复加）——上游 SectionTitle→labelLargeEmphasized。
  - `FONT_INPUT`(14)→`LABEL_LARGE`(Normal) 6 处、`FONT_LABEL_SMALL`(11)→`LABEL_SMALL`(Normal) 1 处——无干净 Emphasized 对应、零变化。
- **为什么用 `*_EMPHASIZED` 槽位 + `.fontWeight(Medium)` 而非 AttributeModifier 三件套**：三件套会同时给这 32 处新增行高常量，而前 8 批全仓 1359 处都只有字号、无显式行高（逐像素比对已过），新增行高会破坏既成事实；字重语义不丢才是核心，故只补字重不换行高。Emphasized 槽位的字号值与普通槽位相同，等值替换、视觉仅字重变化（正是还原上游）。
- **守恒验证**：改前 FONT_* 消费 **32** / UiTokens FONT_* 定义 **9**（工作区另有 ThemeSettingsRepository 3 个 FONT_SCALE_* 不在范围）；改后 FONT_* 消费 **0** / 定义 **0** / 残留 FONT_ import **0**。Emphasized 槽位 fontSize 消费 **15**（BODY_SMALL 7 + LABEL_LARGE 3 + LABEL_MEDIUM 5），全部邻近带 Medium 字重、无重复、无遗漏（`tmp/verify_font_unify.py`）。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min52s`，ERROR 0（日志 `tmp/build-font-unify.log`）。
- **上机比对（深色）**：书架首页、`我的`页、设置首页、外观页均渲染正常——「书源管理」等行的标题+加粗说明、「规则/其它」分组标题、「纯黑深色模式」开关行、「字体设置」标题+说明均清晰无重叠（截图 `tmp/font-unify-check/*.jpeg`）。按仓库口径跳过浅色专项。
- **没做什么**：ROW_TITLE 那处原有 Medium 未强改槽位名（保持视觉零变化）；全仓其余 1573 处槽位引用未动——取证确认除 settings 组件族外无法逐处对应上游 Emphasized（上游 136 处引用仅 33 处能解析中文 stringResource、本地无语义锚点），强做即取近似，用户已认可收窄范围。

### 修正偏离上游 ③：全仓字重 Emphasized 批量接入（2026-11-20，goal-e254d796）

- **结论：并入②，无独立改动**。用户最高口径「还原上游」要求按语义定档，取证后全仓 1573 处槽位引用是按字号数值归档的，与上游「用途+字重」语义不同构，无法逐处精确还原；唯一有语义锚点的 settings 组件族 32 处已在②中把该上字重的 15 处接入 `*_EMPHASIZED` + Medium。`TypographyTokens.ets` 的 24 个 Emphasized 槽位此前生产引用为 0，②后 3 个槽位（BODY_SMALL/LABEL_LARGE/LABEL_MEDIUM）共 15 处进入生产；其余 Emphasized 槽位仍无对应调用点，不强造。
- **验证**：`resolveTextStyle` / `AttributeModifier` 三件套方案在批 0 探针 B 已验证可行（字号+行高+字重全生效），但按②的理由（避免新增行高破坏既成事实）未在三件套形态落地；字重语义通过 `*_EMPHASIZED` 常量 + `.fontWeight(Medium)` 等价达成。
- **没做什么**：未对全仓 173 处 `.fontWeight()` / 147 处 Medium 做批量改写（无上游语义锚点，强改即取近似）；浅色专项按仓库口径跳过。

### 排版语义层 批 8：孤值 80 处就近归位，字面量归零（2026-11-20）

- **改了什么**：上游 10 个字号里没有的 9 种孤值（8/9/10/19/22/23/27/28/48）共 80 处，按用户明确指令「上游没有的本地也不要有」就近归入上游有的字号，不新增槽位：8/9/10→`LABEL_SMALL`(11) 63 处、19→`TITLE_LARGE`(18) 8 处、22/23→`HEADLINE_MEDIUM`(24) 5 处、27/28→`HEADLINE_LARGE`(32) 3 处、48→`HEADLINE_LARGE`(32) 1 处。映射经用户确认。
- **为什么**：这是整个改造的最后一值清理——让本地字号集合收敛到上游的 10 个值，彻底消除「上游无对应」的孤值。视觉会变（如 48→32 封面首字母变小、10→11 说明标签变大），是「上游没有本地也不要有」的必然结果。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min59s`，ERROR 0。
- **守恒检查（里程碑）**：字面量 80−80=**0**、变量 1279+80=**1359**、和 **1359**。至此 `entry/src/main/ets` 内 `.fontSize(数字字面量)` **归零**，1282 处原始字面量全部迁移到槽位常量或变量；重复 import **0**。口径修正：`entry/src/ohosTest/ets/testability/pages/Index.ets:7` 尚有 `.fontSize(18)` 一处（测试脚手架，非生产路径），故不能写「全仓」。
- **上机比对**：书架页差异像素 611,922 / 3,624,960，包围盒 x[31,1232] y[1327,2519]（书架卡片区），与 10→11 号标签字（未读徽章/时间/类型）变大预期一致；渲染正常无错位。卡片顺序/封面呈现与改前有轻微视觉差，疑因异步封面加载时序，未在静态比对中排除。按仓库口径跳过浅色专项；未单独截 fontScale=16 图。
- **没做什么**：未动行高（孤值处若有同行 lineHeight 保留）、`UiTokens.ets`、阅读域 Canvas 链；30 处孤值未逐页截图（映射已经用户确认）。

### 排版语义层 批 7：17/18/20/24/32 共 113 处 → 对应 headline/title/body 槽位（2026-11-20）

- **改了什么**：5 个有唯一上游对应槽位的字号全部归位——17→`BODY_LARGE` 22 处、18→`TITLE_LARGE` 46 处、20→`HEADLINE_SMALL` 37 处、24→`HEADLINE_MEDIUM` 3 处、32→`HEADLINE_LARGE` 5 处，共 113 处。每个常量字号与字面量完全相同（`TypographyTokens.ets` 实测确认），等值替换、视觉零变化。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 1min50s`，ERROR 0。
- **守恒检查**：字面量 193−113=**80**、变量 1166+113=**1279**、和 **1359**（守恒）；重复 import **0**；剩余字面量分布 `8:3 / 9:10 / 10:50 / 19:8 / 22:2 / 23:3 / 27:1 / 28:2 / 48:1`，全是上游 10 个字号里没有的孤值（留批 8）。
- **上机比对**：`tmp/typography-batch7/before-dark.jpeg` 与 `after-dark.jpeg` 逐像素最大差 **0**、差异 **0/3,624,960**。按仓库口径跳过浅色专项。
- **没做什么**：未动行高、`UiTokens.ets`、阅读域；孤值 80 处未动。

### 排版语义层 批 6：16 号 102 处 → TITLE_MEDIUM / BODY_MEDIUM（2026-11-20）

- **改了什么**：27 个 `.ets` 文件里 `.fontSize(16)` 共 102 处按语义分流——`TITLE_MEDIUM` 86 处、`BODY_MEDIUM` 16 处。分流规则同批 1（邻近 `maxLines`/`textOverflow` 的单行文本→`BODY_MEDIUM` 较小行高 22.86，其余→`TITLE_MEDIUM` 24）。用 `tmp/replace_batch6.py --dry` 预览后实改，合并/新增 import、按原换行符字节级写回。
- **为什么**：两槽位字号都是 16（等值替换、视觉零变化），分流只为把语义标注落到正确槽位；真实行高差异留行高独立批次。
- **强制重编**：删三目录后 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 2min19s`，ERROR 0。
- **守恒检查**：字面量 401−102=**299**、变量 958+102=**1060**、和 **1359**（守恒）；16 号残留 **0**、`TITLE_MEDIUM` 86 + `BODY_MEDIUM` 16 = **102**、重复 import **0**。
- **上机比对**：`tmp/typography-batch6/before-dark.jpeg` 与 `after-dark.jpeg` 逐像素最大差 **0**、差异 **0/3,624,960**，完全一致。按仓库口径跳过浅色专项；等值替换未单独截 fontScale=16 图。
- **没做什么**：未动行高、`UiTokens.ets`、阅读域。

### 排版语义层 批 9：上游第二套 TypeScale 常量 + 编辑页字号对齐（2026-11-21）

- **背景**：批 8 的「字面量归零」只归零了 `.fontSize(数字)`，但上游没有的字号仍以本地常量形式在渲染（`TOP_BAR_TITLE_EXPANDED_SIZE = 28`、`TOP_BAR_TITLE_COLLAPSED_SIZE = 22`、`FIELD_INPUT_SIZE = 15`）。
- **改了什么**：
  1. `components/typography/TypographyTokens.ets:115-130` 新增 M3 原生 TypeScale 常量：`TYPE_SCALE_HEADLINE_MEDIUM = 28`、`TYPE_SCALE_TITLE_LARGE = 22`、`TYPE_SCALE_LABEL_LARGE = 14`、`TYPE_SCALE_BODY_LARGE = 16`。注释写清上游有两套排版值：`ui/theme/Typography.kt:18-40` 的 miuix→M3 映射（24 槽位），与 `ui/theme/ThemeComponents.kt:257` 的 `val base = Typography()` 无参构造（M3 原生，`:281` 传给 MaterialExpressiveTheme）。
  2. `components/TopBar.ets:16/18/20` 三个字号常量改为引用 `TYPE_SCALE_*`，数值不变（28/22/14）；删掉三处「TypeScaleTokens.HeadlineMedium」注释——上游 `app/src` 里 `TypeScaleTokens` 零命中，该类名不存在，真实出处是 `GlassTopAppBar.kt:76` 引 `MaterialTheme.typography.titleLarge`。
  3. `pages/BookInfoEditPage.ets`：删 `FIELD_INPUT_SIZE = 15`（5 处改 `TYPE_SCALE_BODY_LARGE`=16，依据 material3 TextField 的 textStyle 默认取 LocalTextStyle = typography.bodyLarge）；删 `FIELD_LABEL_SIZE = 13`（3 处改 `LABEL_MEDIUM`，等值）；`:278` 标签 chip 从 `LABEL_MEDIUM`(13) 改 `LABEL_LARGE_EMPHASIZED`(14)+Medium（上游 `BookInfoEditScreen.kt:571` 的 KindChip 用 labelLargeEmphasized）。
- **强制重编**：删 `loader_out`/`loader`/`cache` 三目录后跑 hvigor → `CompileArkTS ... after 1 min 43 s`、`BUILD SUCCESSFUL in 1 min 48 s`、ERROR 0。确认 ArkTS 真重编，不是 UP-TO-DATE 假成功（删缓存前那次 4s 成功里 `CompileArkTS` 是 UP-TO-DATE，已作废）。
- **上机**：`hdc install -r` → install bundle successfully；`aa start -a EntryAbility -b io.legado.harmony` 成功。书架页 dumpLayout 文字节点正常；详情页、编辑页均已截图确认渲染（书名/作者/封面链接/书源分类四行输入框、固定书籍类型开关、知识按钮组、文本下拉，无重叠/裁切/掉字重）。截图存 `tmp/ts-check/z.jpeg`（编辑页）、`y.jpeg`（详情页）。
- **没做什么**：
  - 没做像素比对。这批有视觉变化（输入框 15→16、chip 13→14+Medium），编辑页没有改前基线图，只做了「渲染正常」的定性确认。
  - 28/22 的数值未严格核证。来源是 M3 官方 TypeScale 表；本地 `~/.gradle` 与上游 `app/build` 都不存在，取不到 material3 源码。旁证是上游引 `MaterialTheme.typography`、本地实测值恰为 28/22。**（2026-11-21 补记：已按 androidx 源文件核验，`HeadlineMediumSize = 28.sp`、`TitleLargeSize = 22.sp`，见本节 ② ）**
  - 字段标签 13 vs 上游 16 的偏离保留。上游字段标签走 `AppTextField` 的 label → `AppText` 默认 `LegadoTheme.typography.bodyMedium`(16)，本地保留 13（等值不动）。理由是本地标签是独立悬挂的小字，改 16 会与输入框同号，与上游「label 嵌在框内」的形态不一致。属残留偏离。
  - `titleSmall` 的 Bold **已落地（titleSmall 字重对齐任务）**：上游 `ui/theme/Typography.kt:30` 明确 `titleSmall = miuixStyles.subtitle // 14.sp, Bold`。本地 287 处 `.fontSize(TITLE_SMALL)` 已逐处判定（A 加粗 3 / B 改槽位 118 / C 不动 165 / D 未查到 1，和 287，判定表 `tmp/ts-decision-table-final.md`）：A 档 3 处已加粗（`BookshelfManagePage.ets:646`、`SubscriptionSubPages.ets:198` 用 `FontWeight.Bold`；`BookInfoPage.ets:1194` 因上游 `BookInfoReadRecordSheet.kt:101` titleSmall + `:103` SemiBold(600) 用数字 `600`——ArkUI 全局 `FontWeight` 枚举无 `W600`，`.fontWeight()` 收 `number|FontWeight|ResourceStr`）；B 档 118 处改到 `LABEL_LARGE`(76)/`LABEL_LARGE_EMPHASIZED`(25)/`TITLE_SMALL_EMPHASIZED`(17)；`TypographyTokens.ets:57` 注释已补字重事实。强制重编 `BUILD SUCCESSFUL`（CompileArkTS after 1 min 55 s，非 UP-TO-DATE）、121 处落地独立逐处复核 0 错误。**上机验收已完成（r357/round 6）**：装包最新版 `entry-default-unsigned.hap`（14:18:19 生成，晚于 A 档三源文件修改）+ `aa start` 起应用，导航 书架→订阅 tab→规则→右下加号打开规则订阅 sheet（`SubscriptionSubPages.ets:198`）。`uitest dumpLayout` 定位到「订阅类型」文字 bounds `[63,2333][260,2390]`、同页同字号 TITLE_SMALL 的 4 个 Normal chip 标签（书源/订阅源/替换规则/自动识别）。**方法偏离（如实记录）**：`dumpLayout` 实测不导出任何 font 属性（`-e fontSize/-e fontWeight` 报 `Invalid attribute name, currently supported names are 'uniqueId'`，`-a` 亦无），且中文是等宽方块字、宽度无法区分字重，故施工指令的「量宽度证 Bold」对中文不可行；改用 `snapshot_display` 截图 + `tmp/ts-compare.py` 对同页同字号样本做二值化墨迹密度量化：Bold「订阅类型」37.2% vs 4 个 Normal 样本（27.2/26.8/30.5/26.0%，均值 27.6%），**比值 1.35×**；放大并排图 `tmp/ts-verify/compare.png` 肉眼可见 Bold 笔画显著更粗。反证干扰已排除：Bold 处文字 fg=191 比 Normal fg≈220 更暗（颜色更不利），密度却更高，说明是字重而非亮度所致。证据：`tmp/ts-verify/{s3.json(布局),sheet.jpeg(截图),compare.png(对比图)}`。

- **r358 排版遗留项收口（goal-ede36d4a，进行中）**：
  - **① MENU_FONT_SIZE 收口（已完成）**：`components/UiMenu.ets` 最后一处本地字号常量 `MENU_FONT_SIZE=14` 按上游 `widget/components/menuItem/RoundDropdownMenuItem.kt:162` 的 `labelLargeEmphasized` 并入 24 槽位：删常量+注释两行、`.fontSize` 改 `LABEL_LARGE_EMPHASIZED`（:88）、加 import（:6），紧邻 `.fontWeight(FontWeight.Medium)` 保留（上游同槽位也是 Medium）。14→14 等值零视觉变化。强制重编删三目录后 `CompileArkTS after 1 min 59 s 64 ms`、`BUILD SUCCESSFUL in 2 min 7 s 70 ms`（非 UP-TO-DATE）；装包 `install bundle successfully` + `aa start`，订阅页点更多菜单（右上 ⋮）dump 出「订阅源管理」「全部」由 `UiMenuPanel` 渲染、截图 `tmp/ts-verify/menu_shot.jpeg` 确认菜单文字/bounds 正常、无回归。日志 `tmp/build-uimenu.log`。
  - **② TypeScale 归位确认（已完成，无需改代码）**：独立核上游源码（非照抄并行注释）。`ui/theme/ThemeComponents.kt:135-144` 第一套 `miuixStylesToM3Typography(...).toLegadoTypography()` 出 24 槽位；`:257-286` 第二套 `val base = Typography()` 无参构造，`:281` 以 `typography = materialTypography` 传 `MaterialExpressiveTheme`。顶栏 `widget/components/topbar/GlassTopAppBar.kt:76` 用 `MaterialTheme.typography.titleLarge`（M3 原生 22sp，24 槽位无 22，就近归 20 属数值近似）；行高亦不同（M3 labelLarge 14/20fp vs 槽位 LABEL_LARGE 14/18.67fp、`BODY_MEDIUM` 16/22.86 vs M3 bodyLarge 16/24）。本地消费点 `TopBar.ets:16/18/20`（28/22/14）、`BookInfoEditPage.ets:385/447/507/517/530`（16）各有上游出处。结论：`TYPE_SCALE_*` 保持独立正确，不并入 24 槽位。28/22 已按 androidx 源文件核验通过（`compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/TypeScaleTokens.kt`：`HeadlineMediumSize = 28.sp`、`HeadlineMediumLineHeight = 36.0.sp`、`TitleLargeSize = 22.sp`、`TitleLargeLineHeight = 28.0.sp`；2026-11-21 实测 HTTP 200），不再依赖「M3 官方表」这一间接口径。本机仍无 material3 副本（`~/.gradle` 与上游 `app/build` 均不存在），所以口径写成「按 androidx 源文件核验」，不写成「从本地缓存核验」。
  - **③ 死代码清理（已完成）**：经用户拍板删除。`TypographyTokens.ets` 的 `TextStyleToken`(原133-137)/`TypographySlot`(原140-152)/`resolveTextStyle`(原155-208，含 default 分支) 全仓 grep 零消费（三者只在定义文件出现，无任何 import），共删 78 行（含 `TextStyleToken` 上方那行 JSDoc）；删后三符号零残留，52 个在用字号/行高常量与 4 个 TYPE_SCALE_* 全保留，文件 208→130 行、LF 保持，行为零变化。行数口径：208 是删除前工作副本行数（HEAD 该文件为 180 行，`git diff` 为 +28/−78，180−78+28=130），不是 HEAD 行数。强制重编删三目录后 `CompileArkTS after 2 min 4 s 990 ms`、`BUILD SUCCESSFUL in 2 min 12 s 148 ms`（非 UP-TO-DATE）；装包 `install bundle successfully` + `aa start` + dump 有文字节点、无崩溃。日志 `tmp/build-deadcode.log`。
  - **用户另贴的状态管理分析**（AppStorage 61 键 / `rset*` 转发层 / 主题色覆盖层）与排版遗留项非同一任务，用户拍板「暂时不做」，本轮未改任何相关文件。
  - **避让**：并行会话改 `BookSourceEditPage.ets`/parity 文档，本轮未碰。

- **工具教训**：`hdc` 全部命令（`list targets` / `shell` / `install` / `file recv`）不需要 `danger-full-access`，workspace-write 下可直接跑；只有 hvigor 构建的 `quickjs BuildNativeWithNinja` 需要（否则 `spawn EPERM`）。本轮曾误对所有 hdc 命令加权限，导致一次 `APPROVAL_REJECTED` 阻断验证。

---

## r359 备份与恢复页：界面与功能对齐上游（批 1–8，2026-11-23）

### 改了哪些文件

- `entry/src/main/ets/pages/AppBackupSettingsPage.ets`：473 → 751 行，`git diff --numstat` 为 `+534 / -256`（相对任务起点 `dedecdd`）。整份重写，落地批 1–5、7 的界面与交互。
- `entry/src/main/ets/pages/Index.ets`：新增 4 个私有方法与组件调用处的 4 个回调绑定。**记账事实**：本仓多个会话共用工作区与 index；并行会话在提交 `2fe9954 feat(theme): 多栏布局（A19）` 时，把本任务已写入工作树的 Index.ets 改动一并带进了历史。提交后 `grep -n` 在 `Index.ets:6907/6916/7383/12757/12758/12760` 命中本任务全部 6 处符号，文件内容完整；相对 `dedecdd` 的 diff 为 `+344 / -60`（含并行会话的多栏布局改动，两者交织在同一文件）。本任务没有单独对该文件执行过 `git add` 或 `git commit`。
- 未改动：`data/BackupRepository.ets`（28 项键表本就与上游同名，只在页面内按上游键序重组，见下）、`lib/WebDavConfig.ets` / `lib/WebDavSync.ets`（逐方法 `WebDavConfigStore.load` 核查后无缺口，见「没改什么」）、`docs/parity/`。

`git diff --numstat` 实测输出（记账时刻）：

```text
534  256  entry/src/main/ets/pages/AppBackupSettingsPage.ets
```

### 改了哪些行为

1. **弹层与对话框分成两种宿主**。原 `@State activeSheet: string`（页面原 `:53`）+ 8 个字符串分支，改为 `enum BackupSheetKind`（`AppBackupSettingsPage.ets:14`，7 项照 `BackupConfigContract.kt:28-36`）与 `enum BackupDialogKind`（`:26`，3 项照 `:38-47`），分别由 `bindSheet`（`:419`）与 `bindContentCover`（`:425`）承载。`grep -n "activeSheet = '"` 0 命中。理由：上游 `IgnoreItemsSheet` 关闭即保存（`BackupConfigScreen.kt:354/:378`），`WebDavAuth` 的 dismiss 是丢弃（`:466`），两种语义不能压进同一层。
2. **组 1 第 1/3/4 行改成行内输入**。原三行点开底部弹层填一个 `TextInput`（原页面 `:313-329`），改为 `BackupInputRow`（`:606`）行内展开，带「恢复默认」「确认」两按钮（`:629`/`:632`）。自造兜底文案 `默认（坚果云）` / `（根目录）` / `未设置` 删除（`grep -rn ... entry/src/main/ets/` 0 命中）；子目录空值显示默认值 `legado`（`:325-331`），对齐 `BackupConfigScreen.kt:185` 的 `defaultValue = "legado"`。
3. **组 1 第 2 行账号对话框补齐保存后测试**。原 `bindSheet` 内保存只写配置（原页面 `:303-312`），改为 `bindContentCover` 的 M3 对话框（`:539-566`），「确定」调 `onSaveWebDavAuth`（`:560`）→ `Index.ets:6907 saveWebDavAuth` 写完串 `Index.ets:6916 testWebDav`（经 `:6911` 的 `saveWebDavSettings`），对齐 `BackupConfigViewModel.kt:144-153` 的 `saveWebDavAuth()` 写完调 `testWebDav()`。
4. **两个进度开关加联动与条件渲染**。原增强开关常驻、只写自身（原页面 `:153-161`），改后关总开关时把 `syncBookProgressPlus` 一并置 false（`AppBackupSettingsPage.ets:169-176`），增强行仅 `syncBookProgress === true` 时渲染（`:351`），对齐 `BackupConfigViewModel.kt:114-123` 的 `syncBookProgressPlus = it.syncBookProgressPlus && value` 与 `BackupConfigScreen.kt:212` 的 `if (settings.syncBookProgress)`。
5. **同步模式改成行内下拉**。原底部弹层三卡、顺序 `local/both/webdav`（原页面 `:341-365`），改为 `UiDropdown`（`:361`）锚定行内、选中打勾，顺序 `both → local → webdav`（`:363`），对齐 `arrays.xml:363-367`。文案显示值改为上游 `backup_to_local_and_network` / `backup_to_local` / `backup_to_network` 真值（`:159-161`）。
6. **组 2 七行文案对齐上游中文真值**。`备份路径` 副标题由 `未选择（每次弹系统保存框）` 改为路径原文或 `请选择备份路径`（`:372`，`strings.xml:15`）；`备份` / `恢复` / 两个忽略行 / `导入旧版数据` 的描述按 `strings.xml:1011/1017/1038/1040/1018` 改；卡名按 `:1015/1016/1014/175/176` 改为 `备份至本地` 等（`:470-490`）。
7. **三个选项弹层由整宽横条改成两列网格**。`BackupSheetOption`（原 `:373-390`，无图标、两行文字）改造为 `BackupOptionCard`（`:657`，100vp 见方、32vp 图标、单行 13fp、圆角 12），对齐 `OptionSheet.kt:41-55`。备份三卡 / 恢复两卡 / 路径三卡分别包在 `GridItem` 中（`:452-492`）。
8. **网络恢复从「只取最新一份」改成可选全部**。原 `restoreFromWebDav()` 走 `WebDavSync.latestBackup`（`Index.ets` 原 `:6950`），改后点「网络恢复」先 `WebDavSync.listBackups` 拉全部名字（`AppBackupSettingsPage.ets:260-280`），非空弹 `RestoreFiles` 选择层（`:493-500`，标题 `选择恢复文件` 照 `strings.xml:1061`），选中调 `onRestoreNetwork` → `Index.ets:6916 restoreNetwork` 下载指定文件。`latestBackup` 方法保留未删。
9. **网络恢复失败加回退对话框**。原失败只写一行状态文本（`Index.ets` 原 `:6952`），改后列表为空或拉取失败弹 `ConfirmLocalRestoreFallback`（`AppBackupSettingsPage.ets:573-591`），正文照 `strings.xml:177` 的 `WebDAV 出错\n%1$s\n将从本地备份恢复。`，确认走 `onConfirmLocalRestoreFallback` → `selectLocalBackup()`（`Index.ets:12759`）。
10. **忽略面板拆两 Tab 并改落盘时机**。原一张 28 项平铺列表（原页面 `:447-472`）、每点一次开关即 `saveBackupIgnoreLists()`（`Index.ets` 原 `:7305-7313`），改后按 `BackupConfig.kt:145-155` 的 9 项配置维度与 `:96-102` 的 19 项数据库维度分两 Tab（`AppBackupSettingsPage.ets:503-530`），标题用 `strings.xml` 真值映射表（`:55-69`），两 Tab 共用同一份键表与标题表；面板内只改 `@State ignoreDraft`（`:232`），关闭时一次性提交 `onSaveIgnoreItems`（`:248-257`）→ `Index.ets:7383 saveIgnoreItemsFromSheet`。顺序按上游重排，配置维度 `themeMode` 在末位（`:41-45` 的第 2 项与 `:55-59` 的第 2 项对应）。
11. **Loading 改成模态**。原页内 `LoadingProgress` 只禁组 2 行（原页面 `:217-222`），改后 `bindContentCover` 承载不可关闭的模态层（`:425`/`:592-601`），覆盖测试、备份、恢复、拉列表四类动作，对齐 `BackupConfigScreen.kt:491-497` 的 `onDismissRequest = null`。
12. **新增三个回调**。页面新增 `onSaveWebDavAuth` / `onRestoreNetwork` / `onConfirmLocalRestoreFallback` / `onSaveIgnoreItems`（`:117-126`），宿主 `Index.ets:12757-12760` 逐项绑定。

### 没改什么

- `ChooseBackupAndRun` 未实现。`grep -rn 'SelectBackupAndRunDirectory\|ChooseBackupAndRun\|launchDirectoryPicker' app/src/main/java/` 上游只 7 命中，全在 `BackupConfigContract.kt:30/:78`、`BackupConfigScreen.kt:295/:297`、`BackupConfigViewModel.kt:248/:95/:96`（定义与 when 分支），无 `OpenSheet` 写入点 ⇒ 该链路无入口，本地不发明入口（照任务书 6.5）。
- 坚果云特殊分支未适配。上游 `isJianGuoYun` 在 `WebDavBackupRepository.kt:13/14`、`WebDavBackupGateway.kt:6`、`WebDavBackupUseCase.kt:10/11`、`OnboardingViewModel.kt:177`、`AppWebDav.kt:109`（`rootWebDavUrl.startsWith(defaultWebDavUrl, true)`），影响「备份名超过 700 时跳过」这一判断；本地 6 处命中全是默认 URL 常量与注释（`lib/WebDav.ets`、`lib/WebDavConfig.ets`、`AppBackupSettingsPage.ets`），无该分支。属跨批次依赖，本批不动。
- 导入旧版数据仍只导书架。`Index.ets:6745` 注释原文保留：上游导书架、书源、替换规则三样，本地只导书架。
- 备份包逻辑未动。`BackupRepository.buildBackupArchive` / `backupFileName` / `cleanupOldBackups` 一行未改，`WebDavSync` 的 9 个对外方法逐方法核查都调用了 `WebDavConfigStore.load`（`WebDavSync.ets:43/83/109/130/147/163/196/228/257`），与上游 `syncConfig()` 语义对齐，无需补 load。
- 结果类文案 `backup_confirmation` 引用数 0、`restore_fail` 引用数 0（命令输出见下），未搬进本地；本地既有的结果提示保持原样。
- `data/BackupRepository.ets` 未改；28 项键表本就与上游 9+19 逐字同名（含 `httpTTS` 大小写与 `mangaConfig` 词形），只在页面内按上游顺序重组显示，不动数据源以免波及备份包键名。
- 备份路径弹层的「使用应用备份目录」一项保留，属平台适配补充项：上游选系统目录在鸿蒙上受 `READ_WRITE_DOWNLOAD_DIRECTORY` 限制，应用内 `filesDir/backups` 不需要权限。

### 没验什么

- 没连设备。本轮只做静态代码与构建验证，`scripts/emu.sh` 截图留待验收轮；弹层几何、两列网格、模态层的实际观感没有屏幕证据。
- 没连真实 WebDAV 服务器。网络恢复的可选列表、失败回退对话框只做了代码路径核对，未用 mock 服务或真账号跑过请求。
- 面板内改勾选不改文件未实测。任务书 7.6 要求的「开着面板用另一进程 `stat` 四个 JSON 的 mtime 不变」这一项，因本轮不连设备、四个 JSON 在应用沙箱内，未执行。代码层面 `Index.ets:7383` 只在 `onSaveIgnoreItems` 里写盘，但这一点只做了代码核对，没有运行时证据。
- 备份包互换未验。因 `buildBackupArchive` 未改，只列了历史包 `tmp/cover-shots/backup-changed.zip` 的 11 条根目录条目作基线，未生成改动后的新包做逐条 diff。
- `latestBackup` 之外的自动恢复路径、坚果云服务端、两项备份包互换，均无运行证据。

### 对不齐的地方

- 对照表 `tmp/settings-backup-uicheck/property-diff-backup.md` 有大量属性行本批未覆盖（例如结果与确认类文案、内部数据结构类条目），这些行的结论符号保持原样，没有改动。
- 路径弹层卡数仍与上游不同：上游实际一张卡（`FilePickerSheet.kt:38/46/54/62/70` 全 `?.let`，备份页只传 `onSelectSysDir`），本地三张卡，其中两张为平台适配补充项，已记账，未删。
- 卡片圆角上游 `OptionSheet.kt:65` 为 12dp、本地 `BackupOptionCard` 为 12vp，此项已对齐；描述字号上游 `SettingItem.kt:124-132` 为 12sp、本地 `BackupPreviewSwitchRow` 仍用 `LABEL_MEDIUM`（13fp），未改，记为残留差异。
- 部分文案按上游三种写法分别照抄（WebDav / WebDAV / 网络），没有全局统一；这是照上游每一处原文的结果，不是遗漏。

### 验证命令与输出

```bash
cd <workspace>/legado-with-md3-harmonyos
# 批 1 三个符号存在
grep -n 'enum BackupSheetKind\|enum BackupDialogKind\|interface BackupIgnoreItem' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 14:enum BackupSheetKind / 26:enum BackupDialogKind / 34:interface BackupIgnoreItem
grep -n "activeSheet = '" entry/src/main/ets/pages/AppBackupSettingsPage.ets   # 0 命中
# 批 2 自造兜底文案清零 + 联动存在
grep -rn '默认（坚果云）\|（根目录）' entry/src/main/ets/   # 0 命中
grep -n 'syncBookProgressPlus' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 154 / 159 / 196 / 339 四处
grep -n 'saveWebDavAuth' entry/src/main/ets/pages/Index.ets   # 6907 定义 / 12757 绑定
# 禁词 0 命中
grep -n '已接\|未接\|不适用\|要接\|不接\|应该\|建议\|可以补\|实现思路\|优先级\|工作量估计\|风险\|这是 bug' entry/src/main/ets/pages/AppBackupSettingsPage.ets   # 0 命中
# 构建
bash scripts/build-hap.sh
# Finished :entry:default@CompileArkTS... after 13 s 130 ms
# BUILD SUCCESSFUL in 19 s 848 ms；ERROR 0
```

上游引用数核查（`cd <workspace>/legado-with-MD3`，逐项 `grep -rn "R.string.$k\b" app/src/main/java/ | wc -l`）：`backup_confirmation 0`、`restore_fail 0`、`backup_success 2`、`backup_fail 1`、`restore_success 4`、`restore_fail_with_error 1`、`webdav_restore_fallback_message 1`、`select_restore_file 2`、`restore_default 3`。备份包基线条目（`unzip -l tmp/cover-shots/backup-changed.zip | head`）：11 个根目录 JSON/XML 条目，`txtTocRule.json` / `bookmark.json` / `config.xml` / `bookGroup.json` / `bookMarking.json` / `readConfig.json` / `bookshelf.json` / `themeConfig.json` / `replaceRule.json` / `shareReadConfig.json` / `highlightRule.json`。

## r360 备份与恢复页：账号对话框承载方式修正与上机核对（2026-11-23）

### 改了哪些文件
- `entry/src/main/ets/pages/AppBackupSettingsPage.ets`（本轮唯一改动的源码文件）：三个对话框的承载方式由 `.bindContentCover(...)` 换成 `openCustomDialog`，新增 `@Watch('syncDialog')` 生命周期同步；密码输入框加 `.showPasswordIcon(false)`；两个对话框确认按钮文案由「确定」改为「确认」。

### 改了哪些行为
- 根因：`bindContentCover(this.dialogVisible(), this.dialogContent(), ...)` 在本机 SDK 版本首次 `false→true` 切换帧不重建 @Builder。白盒实验证据——在 `openWebDavAuth()` 内加诊断赋值后点击「WebDav 账号」行，layout 出现诊断文本、页面状态显示 `dlg=webDavAuth vis=true`，但 `dialogContent()` 的分支连最小结构都不挂载；同一机制下回退对话框此前能显示，是因先前点击已让 isShow 变过 true。实验改动已从 `.orig` 备份回滚。
- 对照上游 `BackupConfigScreen.kt:453` 的 `AppAlertDialog(show = auth != null, ...)`：对话框是独立弹层组件，不依附页面内容覆盖层；改用 `openCustomDialog` 后与其形态一致。
- `syncDialog()`（`AppBackupSettingsPage.ets:295`）在 `activeDialog` / `busy` / `webDavTesting` 任一变化时开合独立对话框；`closeDialog()`（:319）幂等关闭；`aboutToDisappear()`（:327）在页面消失时收口。
- 密码框（:589-595）只留一个与上游 `trailingIcon`（`BackupConfigScreen.kt:482-499`）对应的可见性切换图标，关掉 ArkUI 自带图标。
- 确认按钮（:609/:627）文案对齐上游 `R.string.ok`，中文真值「确认」（`values-zh-rCN/strings.xml:163`）。

### 没改什么
- 未动后端：`pages/Index.ets`、`data/BackupRepository.ets`、`lib/WebDavConfig.ets`、`lib/WebDavSync.ets` 本轮零改动。
- 未连真实 WebDAV 服务；账号密码对话框点「取消」收口，未写设备配置。
- 上游仓 `legado-with-MD3` 保持只读。
- 未动并行会话文件（`docs/parity/ZIP-THEME.md`、`cur.jpeg`）。

### 没验什么
- 仅在 `127.0.0.1:5555`（API 26 模拟器）核对，未在其它分辨率或真机型号重复。
- 「确认」按钮的保存链路（写配置并串连接测试）本轮未触发，避免污染设备配置；该链路在 r359 做过静态核对。
- Loading 对话框在慢网络下的实际呈现未验。

### 对不齐的地方
- 无新增。r359 已记的四项差异保持原状。

### 上机证据（设备 127.0.0.1:5555，API 26）
导航路径：书架 →「我的」(896,2626) →「设置」(640,2326) →「备份与恢复」(640,1858)。证据目录 `.hvigor/outputs/backup-verify-20261123/`。
- 账号对话框：点 (640,1059) 弹出；`layout-custom.json` 25 个节点，含「WebDav 账号」「取消」「确认」；截图 `screen-custom.png`（sha256 7d9fcf03…）。
- 视觉修正后：截图 `screen-custom2.png`（sha256 8a7ce7bb…）显示密码框单个眼睛图标、无背景大灰块、按钮为「确认」。
- 密码可见切换：点眼睛图标 (1064,1475) 后输入 `VISIBLE_PW_TEST`，`screen-pw-visible.png`（sha256 d9fe6953…）显示明文与睁开图标；再点一次后 `screen-pw-hidden.png`（sha256 c3777b9c…），两张截图 hash 不同，切换生效。
- 回退对话框：滚到组2点「恢复」(640,1900) →「网络恢复」(942,2130)，`layout-fb2.json` 含「恢复」与「WebDAV 出错 / 账号或密码为空，请先在设置里填写 / 将从本地备份恢复。」（上游 `values-zh-rCN/strings.xml:177`），以及「取消」「确认」；截图 `screen-fb2.png`（sha256 0fb2f545…）。
- 取消关闭：点 (398,1613) 后 `texts-closed.json` 对话框残留节点 0。

```bash
cd <workspace>/legado-with-md3-harmonyos
# 对话框承载方式
grep -n 'openCustomDialog\|syncDialog\|closeDialog\|showPasswordIcon(false)' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 90:busy @Watch / 92:webDavTesting @Watch / 124:activeDialog @Watch / 295:syncDialog / 319:closeDialog / 469:onAppear / 594:showPasswordIcon
grep -n 'bindContentCover' entry/src/main/ets/pages/AppBackupSettingsPage.ets   # 0 命中
# 禁词与编码
grep -c '已接\|未接\|不适用\|要接\|不接\|应该\|建议\|可以补\|实现思路\|优先级\|工作量估计\|风险\|这是 bug' entry/src/main/ets/pages/AppBackupSettingsPage.ets   # 0
# BOM=False CRLF=0 LF=794
bash scripts/build-hap.sh
# BUILD SUCCESSFUL in 17 s 689 ms；既有 WARN :321:45 / :456:105
```

## r361 备份与恢复页：对照表剩余差异项逐条对齐（2026-11-23）

### 改了哪些文件
- `entry/src/main/ets/pages/AppBackupSettingsPage.ets`：整份重写，794 行 → 829 行。
- `entry/src/main/ets/components/settings/ThemeGroupColumn.ets`：加 `@Prop surfaceFill: boolean = true`（`:53`），组容器底色由它决定（`:76`）。
- `entry/src/main/ets/components/settings/UiDropdown.ets`：加 `themeColorSurfaceSecondary` 与 `@Prop cardSurface: boolean = false`，行卡底色与 4dp 圆角由它控制。
- `entry/src/main/ets/components/CollapsingSettingsHeader.ets`：加 `@Prop collapseFraction: number = -1`（`:20`）并透传给 `AppTopBar`（`:31`）。
- `entry/src/main/ets/pages/Index.ets`：`:6910` 账号 `trim()`、`:6783` 去掉旧版导入的 `.json` 后缀过滤、`:6951` 测试结果显示按 `result.ok` 取上游文案。
- `tmp/settings-backup-uicheck/property-diff-backup.md`（工作区外对照表）：42 行结论符号回写，末尾追加 H.8 节。

### 改了哪些行为
- 页面骨架与分组：`build()` 用 `CollapsingSettingsHeader` 传 `collapseFraction: this.headerFraction`（`:366`），滚动回调 `updateHeader()` 按阈值算连续进度（`:346-359`）；两组改 `ThemeGroupColumn({ title, surfaceFill: false })`（`:371`/`:435`），组内每行 `ThemeGroupItem({first})`，首行不画分隔线。对照上游 `SplicedColumnGroup.kt:41-138` 的三档圆角、组内 2vp 缝、8vp 外边距与组内标题。
- 每行独立小卡：三个自绘行组件加 `cardSurface`，16 行全部传 `true`，行底 `themeColorSurfaceSecondary` + 4dp 圆角（`:701-702`/`:776-777`/`:801-802`），组容器透明让 2vp 缝透底。对齐 `SettingItem.kt:53,73-80` 的 `SettingCard(cornerRadius = 4.dp, containerColor = surfaceContainerLow)`。为避免影响其余 16 个设置页，`surfaceFill` 与 `cardSurface` 默认保持原行为。
- 行体精度：去掉点击行 leading 图标列（`BackupActionRow:784-805`），标题 `TITLE_MEDIUM` + `FontWeight.Medium`，描述 `BODY_SMALL_EMPHASIZED`（12），箭头 `reader_next` 24vp，行内边距 16/10，标题左缘与文字列对齐；删掉行内手插分隔线。
- 提示与进行中：页内常驻 `statusMessage` 条、进度条与兼容说明段删除，状态改走宿主 `showToast`，忙碌由独立对话框承载（`syncDialog()`/`Loading` 分支），文案为「测试中…」/「加载中…」（`values-zh-rCN/strings.xml:1583`/`:357`）。
- 弹层：标题 `TITLE_MEDIUM`（16）+ Medium（`:495`）；备份路径收敛为一张卡「系统文件夹选择器」（`:507`，对齐 `FilePickerSheet.kt:38-44` 只传 `onSelectSysDir`）；头部右侧仅忽略面板给保存图标（`:499-502`），对应上游 `endAction` 的 Save 按钮；高度按分支三档 560/420/320（`:335-344`）。
- 忽略面板：两 Tab 卡片化（`:551-567`，选中 Bold + 圆角12），清单行改 `BackupCheckItem`（`:809-829`），左侧 `Checkbox` + `ROUNDED_SQUARE` + `BODY_MEDIUM_EMPHASIZED` + padding12，对齐 `CheckboxItem.kt:20-65`；配置 9 项与数据库 19 项分 Tab 呈现，关闭时一次性写盘。
- 文案：账号行描述固定「输入你的 WebDav 账号」（`:156-158`，`strings.xml:805`）；行内按钮「默认」/「确认」（`:680`/`:684`）；测试行描述固定「测试 WebDav 服务工作状态」（`:402`）；兜底文案「默认（坚果云）」「（根目录）」「正在处理 Android 备份」「兼容说明」全清。
- 宿主接线：`account.trim()` 对齐 `BackupConfigViewModel.kt:144-147`；旧版导入去掉 `.json` 过滤，对齐 `BackupConfigScreen.kt:98-100` 的 `launch(arrayOf("*/*"))`；测试结果显示「WebDav 配置正确」/「WebDav 配置错误」（`strings.xml:1584`/`:1585`）。

### 没改什么
- 7 行平台机制或既定架构差异保持原结论符号：`:47` 页面容器、`:50` 滚动容器、`:57` 滚动回弹、`:58` 页面背景、`:62` 弹层容器、`:125` 弹层高度、`:187` 状态层形态（本仓无 ViewModel/StateFlow 基础设施）。
- 上游 `ChooseBackupAndRun` 那条「先选目录再备份」分支未造入口：`BackupConfigScreen.kt` 的 `OpenSheet` 只有 `:237`/`:244`/`:251` 三处，该项无 UI 触发点。
- 未连真实 WebDAV 服务、未申请账号；账号对话框只做弹出与可见性切换的运行时核对，保存链路未触发。
- 上游仓 `legado-with-MD3` 保持只读；并行会话文件未碰。

### 没验什么
- 仅在 `127.0.0.1:5555`（API 26 模拟器）核对，未覆盖其它分辨率与真机。
- 数据库忽略 Tab（19 项）本轮未逐项截图核对，首屏配置 Tab 9 项已核。
- 远端备份文件选择弹层、导入旧版数据选择器、测试结果的成功/失败分支未做运行时触发。
- 主题分组圆角三档开关的联动未在本页切换验证。

### 对不齐的地方
- 上节「没改什么」列出的 7 行仍记 `⚠`，对照表 H.8 有逐行说明。
- 箭头用 `reader_next` 位图 24vp，上游是 `Icons.Default.ChevronRight` 24dp 矢量；本仓无该矢量资源，按平台近似处理，符号已随「行尾箭头」行回写。
- 弹层高度用三档固定值，上游是 `heightIn(max = 屏高 0.8)`；ArkUI `bindSheet` 无同名上限属性，记平台近似。

### 上机证据（设备 127.0.0.1:5555，API 26）
导航路径：书架 →「我的」(896,2626) →「设置」(640,2326) →「备份与恢复」(640,1858)。证据目录 `.hvigor/outputs/backup-verify-20261123/`。
- 备份页 `screen-c4-page.jpeg`（sha256 c1326664…）：每行独立圆角小卡、行间透 2vp 缝、组标题内缩 16、无 leading 图标、描述 12sp、箭头 24vp、子文件夹显示 legado、自动备份同步「备份至本地与网络」排在首位；「同步增强」因父开关关闭不显示，条件联动正确。
- 账号对话框 `screen-acct-c4.jpeg`（sha256 abe76e30…）：点账号行 (640,974) 弹出独立对话框，标题「WebDav 账号」、账号/密码两输入框、单眼睛图标、取消/确认按钮、背后遮罩变暗；`layout-acct-c4.json` 78125 字节。
- 组 2 `screen-ignore-scroll.jpeg`：七行同为小卡形态，备份路径副标题「请选择备份路径」。
- 忽略面板 `screen-ignore-panel-c4.jpeg`（sha256 da5073de…）：点「恢复忽略列表」(640,1956) 弹出，配置忽略 Tab 9 项、左侧圆角复选框、选中项 Bold、右上角保存图标、顺序与 `BackupConfig.kt:145-155` 一致。

### 对照表回写
- 42 行 `⚠`/`⚠*` → `✓（剩余差异项已改，见 VALIDATION r361）`，分布 A10 / B6 / C11 / D3 / E4 / F4 / G4。
- 回写后 A–G 区 `✓` 109 行、`⚠` 7 行、`❓` 0 行；H.1 统计表保留开工基线快照不变；H.8 节记口径与分布。
- 全部回写先 dry-run 再落盘，脚本 `tmp/backup-writeback.ps1`；对照表 BOM=False、CRLF=0、LF=312。

```bash
cd <workspace>/legado-with-md3-harmonyos
# 关键形态
grep -n 'collapseFraction\|surfaceFill\|cardSurface\|BackupCheckItem\|系统文件夹选择器\|测试中' entry/src/main/ets/pages/AppBackupSettingsPage.ets
grep -n 'surfaceFill' entry/src/main/ets/components/settings/ThemeGroupColumn.ets
grep -n 'collapseFraction' entry/src/main/ets/components/CollapsingSettingsHeader.ets
grep -n 'account.trim()\|配置正确\|配置错误' entry/src/main/ets/pages/Index.ets
# 已清文案（0 命中）
grep -c '默认（坚果云）\|（根目录）\|正在处理 Android 备份\|兼容说明\|选择系统目录' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 对照表回写（42 命中，A–G 区 check=109 warn=7）
grep -c '剩余差异项已改' <workspace>/tmp/settings-backup-uicheck/property-diff-backup.md
# 禁词（正文 0；命令行的 grep 字面量不计正文）
grep -c '已接\|未接\|不适用\|要接\|不接\|应该\|建议\|可以补\|实现思路\|优先级\|工作量估计\|风险\|这是 bug' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# BOM=False CRLF=0；页面 LF=829，VALIDATION LF=2177，对照表 LF=312
bash scripts/build-hap.sh
# BUILD SUCCESSFUL in 4 s 749 ms；49 tasks（21 executed, 28 up-to-date）；无 ERROR
```

## r362 备份与恢复页：最后 7 行 ⚠ 逐项处置（2026-11-23）

### 改了哪些文件
- `entry/src/main/ets/pages/AppBackupSettingsPage.ets`：908 行 → 917 行。
- `tmp/settings-backup-uicheck/property-diff-backup.md`（工作区外对照表）：6 行结论改写（5 行 `✓` + 1 行 `🚫`），1 行 `⚠` 补判据；末尾追加 H.9 节。

### 改了哪些行为
- 滚动容器换 `List`：`Scroll + Column` 改成 `List({ scroller: this.backupScroller })`（`:406`）+ 两个 `ListItem`（`:407`、`:473`），一一对应上游 `BackupConfigScreen.kt:168` 与 `:232` 两个 `item {}`；垂直内边距由页面 `padding` 的 `top/bottom` 改为 `contentStartOffset(16)` / `contentEndOffset(120)`（`:508`，`list.d.ts:1054` / `:1090`），对应 `adaptiveContentPadding(top = paddingValues.calculateTopPadding(), bottom = 120.dp)`；水平 16 留在 `List` 的 `padding` 上。
- 滚动回调换 `onDidScroll`：`Scroll.onScroll` 改为 `List.onDidScroll(() => this.updateHeader())`（`:510`），`updateHeader()` 逻辑不变（`:378-391`），顶栏折叠进度继续驱动 `collapseFraction`；`onScrollIndex` 的 `onScroll` 已被 SDK 标 `@useinstead common.ScrollableCommonMethod#onDidScroll`（`list.d.ts:1590`），故用新接口。
- 页面底色令牌修正：根背景第三路由 `themeColorSurfacePrimary`（= `colors.surface`）改为 `themeColorBackground`（= `colors.background`，`ThemePalette.ets:1143`），与上游 `AppScaffold.kt:81-87` 取同一令牌；新增 `@StorageProp('themeColorBackground')`。
- 弹层高度：删除 `private sheetHeight()`（三档固定 560/420/320），改 `height: SheetSize.FIT_CONTENT`（`:527`，`common.d.ts:7968-7977` since 11「The height fit content」），并由内层滚动区 `.constraintSize({ maxHeight: this.sheetScrollMaxHeight(0) })`（`:613`、`:656`）封顶屏高 80%，对应 `AppModalBottomSheet.kt:165` `heightIn(max = maxHeight)` + `:134-137` `containerHeight * 0.8f`。
- 弹层内容内缩：内容根改 `.padding({ left: 16, right: 16, bottom: 16 })`，对齐 `AppModalBottomSheet.kt:159-164`；各分支内原有的 `left/right: 16` 全部删除，避免重复内缩。
- 弹层头部改 `Stack({ alignContent: Alignment.Center })`（`:546`）：标题居中 + `padding({ left: 56, right: 56 })` + `maxLines(1)` + `Ellipsis`，对齐 `AppModalBottomSheet.kt:175-204` 的 `Box(contentAlignment = Center)` 与 `padding(horizontal = 56.dp)`；保存图标改用 `Blank()` 顶到右端。
- 选项卡下沿补 24vp 空白：三个 Grid 分支（路径 1 卡 / 备份 3 卡 / 恢复 2 卡）各追加 `Row().height(24)`，对应 `OptionSheet.kt:49` `Spacer(Modifier.height(24.dp))`。
- 忽略面板页签并入滚动区：页签条移进 `Scroll` 内（`:600-612` 一带），随列表一起滚走不吸顶，对应上游 `BackupConfigScreen.kt:407-442` 单个 `Column.verticalScroll` 内含 `CardTabRow`；页签配色改 `CardTabRow.kt:82-99`（选中 `secondaryContainer`/`onSecondaryContainer` + Bold，未选中 `surfaceContainerLow`/`onSurfaceVariant`），去掉固定 40vp 高。
- 复选框行卡底色改 `CheckboxItem.kt:30-33` 语义：未选中 `themeColorOnSheetContent`（= `colors.surface`）、选中 `themeColorSecondaryContainer`，替换原先的 `themeColorSurfaceElevated` / 透明。

### 没改什么
- `:187` 状态层形态保留 `⚠`：ArkUI 有 `@Observed` / `@ObjectLink`，SDK 不缺，不满足 `🚫` 判据；本仓 16 个设置页统一 `@Prop` + 回调口径，改动会波及全部设置页。
- 上游 `ChooseBackupAndRun` 分支仍无入口：`BackupConfigScreen.kt` 的 `OpenSheet` 只有 `:237` / `:244` / `:251` 三处。
- 未连真实 WebDAV 服务；远端文件弹层、导入旧版数据选择器、测试成功/失败分支未做运行时触发。
- 上游仓 `legado-with-MD3` 只读，未写。

### 没验什么
- 仅在 `127.0.0.1:5555`（API 26 模拟器）核对，未覆盖其它分辨率与真机。
- `List` 换容器后的长列表惯性滚动与 `contentEndOffset` 在超长内容下的表现未单独压测（本页两组共 16 行）。
- 主题切换后的 `themeColorBackground` 取值未在深/浅两套主题下分别截图。

### 对不齐的地方
- `:57` 滚动回弹改记 `🚫`：`enums.d.ts:1494-1526` 的 `declare enum EdgeEffect` 只有 `Spring` / `Fade` / `None`，无 Compose Android 12+ 的 stretch 档位，`StretchingOverscrollEffect` 在 `ets/` 全目录 0 命中；本地用 `Spring`。
- `:187` 状态层形态仍是 `⚠`，理由见上节。

### 上机证据（设备 127.0.0.1:5555，API 26）
证据目录 `.hvigor/outputs/backup-verify-20261123/`。
- `s19-list-page.jpeg`（sha256 3feb14e9…）：`List` 改造后首屏，组标题「WebDav 设置」/「备份与恢复」、八行小卡、`contentStartOffset` 顶部 16 生效。
- `s20-list-scrolled.jpeg`（sha256 8f09ff3e…）：上滑后顶栏折成单行「← 备份与恢复」，`onDidScroll → updateHeader → collapseFraction` 链路生效；组 2 七行完整、`contentEndOffset` 底部留白正常。
- `s21-sheet-after-list.jpeg`（sha256 2592276…）：点「备份」打开弹层，三张选项卡（备份至本地 / 备份至网络 / 备份至本地与网络）、卡片下方 24vp 空白、弹层贴合内容高度不再留大片空区。
- 忽略面板：`s14-ignore-final.jpeg`（5c47af7c，配置 Tab 9 项）、`s17-ignore-dbtab.jpeg`（ca6e8095，数据库 Tab 19 项）、`s18-ignore-dbscrolled.jpeg`（e3f37f9e，页签随列表滚走）。

### 对照表回写
- `:47` 页面容器 / `:50` 滚动容器 / `:58` 页面背景 / `:62` 弹层容器 / `:125` 弹层高度 → `✓`；`:57` 滚动回弹 → `🚫`（带 SDK 缺口行号）；`:187` 状态层形态保留 `⚠`。
- 回写后 A–G 区：`✓` 114 行、`⚠` 1 行、`🚫` 1 行、`❓` 0 行；对照表 312 → 328 行，BOM=False、CRLF=False。

```bash
cd <workspace>/legado-with-md3-harmonyos
grep -n 'List({ scroller\|contentStartOffset\|contentEndOffset\|onDidScroll' entry/src/main/ets/pages/AppBackupSettingsPage.ets
grep -n 'SheetSize.FIT_CONTENT\|sheetScrollMaxHeight\|themeColorBackground' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 禁词 0 命中
grep -c '已接\|未接\|不适用\|要接\|不接\|应该\|建议\|可以补\|实现思路\|优先级\|工作量估计\|风险\|这是 bug' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 对照表 A–G 区：check=114 warn=1
sed -n '45,198p' <workspace>/tmp/settings-backup-uicheck/property-diff-backup.md | grep -c '✓'
sed -n '45,198p' <workspace>/tmp/settings-backup-uicheck/property-diff-backup.md | grep -c '⚠'
bash scripts/build-hap.sh
# BUILD SUCCESSFUL in 18 s 592 ms；49 tasks（23 executed, 26 up-to-date）；无 ERROR
```

## r363 备份与恢复页：状态层改为与上游同构的 UDF（2026-11-23）

这一轮只动状态层。对照表里 H.9 之后仍为 `⚠` 的只剩 `:187` 状态层形态一行：上游是 `BackupConfigContract.kt`(97) 的 `BackupConfigUiState` + 三十七项 `BackupConfigIntent` + 六项 `BackupConfigEffect`，由 `BackupConfigViewModel.kt`(414) 的 `onIntent` 统一派发；本地原先是 14 个 `@Prop` 上抛、19 个回调、15 个 `@State` 散在页面里，没有单一状态对象，也没有 intent 分派。

ArkUI 侧 `@Observed` / `@ObjectLink` / `enum` / `class` 声明齐全，SDK 一行不缺，所以这一行按实现处置，不留 `⚠`。

### 新增 `entry/src/main/ets/viewmodel/BackupConfigViewModel.ets`（753 行）

| 上游 | 本地 | 说明 |
| --- | --- | --- |
| `BackupConfigUiState`（`BackupConfigContract.kt:9-19`） | `BackupConfigUiState`(`:72`) | `settings` / `activeSheet` / `activeDialog` / `loadingTitle` / `backupNames` / 四组 `ignoreItems` / `authAccount` / `authPassword` / `authPasswordVisible` / `fallbackError` / `editingKey` / `inputDraft` / `ignoreTab`；`clone()` 深拷贝后整体替换 |
| `BackupConfigSheet`（`:28-36`） | `BackupConfigSheet`(`:19`) | 七项同名 |
| `BackupConfigDialog`（`:38-47`） | `BackupConfigDialogKind`(`:31`) + `BackupLoadingTitle`(`:39`) | 对话框三态拆成「种类」与「加载标题」两个枚举，加载文案取上游 `Loading(titleRes)` 的字符串 |
| `BackupConfigIntent`（`:49-88`） | `BackupConfigIntentKind`(`:117`) + `BackupConfigIntent`(`:177`) | 覆盖上游三十七项，另加行内输入与副作用回报项（宿主执行完把结果当 intent 回灌） |
| `BackupConfigEffect`（`:90-97`） | `BackupConfigEffectKind`(`:192`) + `BackupConfigEffect`(`:222`) | 上游六项（四个 picker + 权限请求 + 提示消息），另加执行类 effect（持久化、备份、恢复、拉远端列表、连接测试） |
| `BackupConfigViewModel`（414 行） | `BackupConfigViewModel`(`:284`) | `bindStateSink` / `bindEffectSink` / `syncSettings` / `rebuildIgnoreItems` / `onIntent` / `ignoreItemsOf`；私有转移与上游同名方法一一对应 |

转移语义按上游逐条对齐：

- `saveWebDavAuth`(`:602`)：账号 `trim()` 后写设置，关对话框，发 `PersistSettings`，紧接着调 `testWebDav()`（上游 `:144-153` 注释「testWebDav 内部会重建 authorization」）。
- `testWebDav`(`:622`)：开 `TEST_SYNC` 加载态，发 `RunWebDavTest`，由页面调宿主 `onTestWebDav()`，结果回灌。
- `requestBackup`(`:668`)：先关弹层，路径为空且 `mode !== 'webdav'` 时直接返回（上游 `:263-272`），非 `content://` 路径先发 `RequestStoragePermission`。
- `loadNetworkBackups`(`:704`)：先关弹层、开 `LOADING`，成功落 `RESTORE_FILES` + `backupNames`，失败落 `ConfirmLocalRestoreFallback(error)`（上游 `:311-340`）。
- 四组忽略项 `Save` 分支：`IgnoreRestoreItems` / `IgnoreBackupItems` 关闭弹层，`ToggleDbIgnoreItem` / `ToggleBackupDbIgnoreItem` 的 Save 不关（上游 `:224-246`）。
- `setSyncBookProgress`：关总开关时 `syncBookProgressPlus` 一并置否（上游 `:114-123` 的 `&& value`）。

### 页面 `entry/src/main/ets/pages/AppBackupSettingsPage.ets`（962 行）

- 删掉页面本地的两个枚举、一个 `interface BackupIgnoreItem`、四张键/标题表与 15 个 `@State`。
- 只留一个 `@State state: BackupConfigUiState`(`:100`) 与 `private viewModel`(`:106`)；`aboutToAppear`(`:111`) 挂接状态与副作用订阅，并把宿主设置同步进状态层。
- 全部交互经 `send`(`:132`) / `sendValue`(`:136`) / `sendMode`(`:143`) / `sendBool`(`:149`) / `sendSheet`(`:155`) / `beginEdit`(`:162`) / `commitEdit`(`:170`) / `resetDraft`(`:178`) 进 `onIntent`，页面不再直接改状态。
- 副作用由 `handleEffect`(`:188`) 执行：持久化交宿主 `onWebDavSettingsChange`，选择器交宿主四个 picker 回调，提示消息走 `onUnavailableAction`（宿主转 `promptAction.showToast`），忽略项写盘走 `onSaveIgnoreItems`。
- `collapsedHeader` / `headerFraction`(`:101-103`) 留在页面：上游顶栏折叠进度在 `TopAppBarState`，不在 `BackupConfigUiState` 里。
- 宿主 `Index.ets:12734-12763` 的接线未改，页面仍通过回调让宿主做持久化与系统 picker；状态层只是把这些触发点收进一处。

### 复选框选中态的两处修正（上机暴露，均已修）

1. `BackupCheckItem` 里的 `Checkbox` 默认会自己处理点击并翻转内部视觉，导致「复选框打了勾、行底色与状态都没变」⇒ 加 `.hitTestBehavior(HitTestMode.None)`，点击统一交给整行 `Row().onClick`，对齐上游 `CheckboxItem.kt:30-43` 的 `Row.toggleable` + `AppCheckbox(onCheckedChange = null)`。
2. `ForEach` 的键用忽略项的 `key` 字段时，键不变则 ArkUI 直接复用子组件、不重算 `@Prop`，勾选后该行不重绘 ⇒ 键改成「键 + 选中态」拼接。上游 Compose 靠不可变列表 + 重组，每次勾选都拿到新的 `BackupIgnoreItem`，把选中态并进键等价于让该行重建一次。

### 构建

```bash
cd <workspace>/legado-with-md3-harmonyos
bash scripts/build-hap.sh
# BUILD SUCCESSFUL in 18 s 483 ms；49 tasks；无 ERROR
```

### 上机证据（设备 127.0.0.1:5555，API 26）

证据目录 `.hvigor/outputs/backup-verify-20261123/`。

- `s30-udf-page.jpeg`（3feb14e9）：改造后首屏，组标题、八行小卡、子文件夹默认值 `legado`、同步模式首项「备份至本地与网络」均正常。
- `s31-udf-sheet.jpeg`（4ded701c）：备份弹层三张卡、标题居中、卡片下方 24vp 空白、弹层贴合内容。
- `s32-udf-auth.jpeg`（f911c1ab）：账号对话框两输入框、单眼睛、取消/确认。
- `s37-udf-group2.jpeg`（08b9fcaf）：上滑后组 2 七行完整，顶栏折成单行。
- `s38-udf-ignore.jpeg`（6575408b）：恢复忽略面板配置页签 9 项、选中页签绿底加粗。
- `s40-udf-checked.jpeg`（781b5ca5）/ `s42-udf-dbchecked.jpeg`（f6e73915）：修复前坏态，复选框打勾但行底色不变。
- `s43-udf-tabback.jpeg`（44edefa1）：切页签后延迟一拍才变绿，定位到 `ForEach` 键复用问题。
- `s47-key-checked.jpeg`（6a992be6）：键修好后，「阅读界面」行绿底 + 勾选，同帧生效。
- `s48-key-dbchecked.jpeg`（8998694f）：数据库页签「书签」行绿底，选中态正确。
- `s49-reopen.jpeg`（67d04556）：保存关闭后重开面板，「书签」与「RSS 收藏」两行都保持绿底，写盘与回读都正常。
- `s50-after-watch.jpeg`（6a992be6）：补上 `@Prop @Watch` 同步（宿主设置与忽略键变化回灌状态层）后复跑，勾选仍即时变色。

### 对照表回写

- `tmp/settings-backup-uicheck/property-diff-backup.md:187` 状态层形态 → `✓`，追加 `### H.10 状态层形态改为真 UDF`。
- 回写后 A–G 区：`✓` 115 行、`⚠` 0 行、`🚫` 1 行（`:57` 滚动回弹，带 `enums.d.ts:1494-1526` 缺口行号）、`❓` 0 行；对照表 328 → 341 行。

```bash
# 对照表符号分布（PowerShell 段内取 45-198 行统计）
# check=115 warn=0
# 13 个禁词（清单见根目录 AGENTS.md 引用的任务书）在两个改动文件里均 0 命中，
# 扫描脚本按词表逐词 [regex]::Matches 计数，输出全为 0。
```

## r364 阅读域单测补齐（hypium，2026-11-26）

### 固定条件

| 项目 | 值 |
| --- | --- |
| 本地 HEAD | `3ed25d1`（工作区有大量未提交改动，均为本轮及此前各轮阅读域落码，未提交） |
| 构建产物 | 主包 `entry/build/default/outputs/default/entry-default-unsigned.hap` 38,306,738 B，md5 `39bb5c798618d15de1aecd22eec8c551`；测试包 `entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap` 6,871,782 B，md5 `e21ff0160b7bea022a404d98c81bba56` |
| 设备与视口 | `bash scripts/emu.sh status` 原文：`设备: 在线 (127.0.0.1:5555)` / `密度: 3.5  视口: 365x809vp` / `实例: Mate 90 Pro 运行中` |
| 字体缩放 / 显示缩放 | 均为默认 |
| 起始界面 | 书架页（`DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'`） |
| 操作序列 | `hdc install -r entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap` → `hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000"` |

### 正文

**批次**：r364 —— 补阅读域纯逻辑单测（`entry/src/ohosTest/` 此前只有 `LaunchSmoke.test.ets` 一个用例）。

**改了哪些文件**

- 新增 `entry/src/ohosTest/ets/test/ReaderDomain.test.ets`（283 行，4 个 `describe` 共 29 个用例）。
- `entry/src/ohosTest/ets/test/List.test.ets`（7 行）：把 `readerDomainTest()` 挂进测试套件。
- `entry/src/ohosTest/ets/test/LaunchSmoke.test.ets`（31 行）：修两处缺陷（见下）。

**为什么选这四个模块**：它们零 import（不碰 UI、不碰 RDB、不碰 SDK），能在 ohosTest 里直接 import 主模块源码跑断言，不依赖设备状态，也不会因为测试跑在测试包里而拿不到主包的 Context。

| 模块 | 覆盖点 | 上游出处 |
| --- | --- | --- |
| `readaloud/PlaybackTimer.ets` | 分钟收敛 0..180、步进 10 分钟到上限回零、章节 0..50 只递减、语速档位 0..80、显示倍率补一位小数、播放倍率夹 0.125..8 | `domain/model/PlaybackTimer.kt`、`ReadAloudPlayerCoordinator.kt:551-566`、`HttpReadAloudService.kt:137-145` |
| `readaloud/HttpTtsEmotionMapper.ets` | 目录解析容错（空串/非 JSON/非数组）、tag 与 name 忽略大小写、九组同义词匹配、回落第一组、彻底无匹配返回两个空串 | `help/readaloud/playback/HttpTtsEmotionMapper.kt` |
| `readaloud/SpeechSegmenter.ets` | 按换行切段并记录整章区间、空行丢弃但区间仍对得上原正文、`page` 档透明返回空、`symbols` 档未配置回退四个句末标点、只认用户配置标点、连续标点合并、未知档位兜底不丢正文 | `ReadAloudContentSplit.kt` 的 `ReadAloudContentSplitter` |
| `reader/cast/CastSyntax.ets` | 默认符号生成括号标记、名字非法返回 undefined、名字按 24 码元截断、解析括号形式与单字符分隔形式、半个包裹不算标记、`findMarkers` 找全部、胶囊标签共用符号配置、名字合法性、自定义符号生效 | `feature/reader/core/cast/CastSyntax.kt` |

**顺手修掉的两个既有缺陷（都在 `LaunchSmoke.test.ets`）**

1. `driver.findComponents(...)` 在没匹配到任何组件时返回的是 **null 而不是空数组**，原代码直接读 `.length` 抛 `Cannot read property length of null`。第一次跑时这条就是唯一的 `Error: 1`。修法是两处（后改三处）都加 `?? []` 兜底。
2. **断言前提本身写错了**：原来断言屏幕上有「首页」或「欢迎」，但默认首页是书架（`data/MainNavigationSettings.ets` 的 `DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'`，对齐上游 `AppShellSettings.defaultHomePage`），且导航标签在 `labelVisibilityMode = auto` 时只显示选中项，所以「首页」二字平时根本不在屏幕上。截图核对（`tmp/smoke.jpeg`，书架页正常显示 9 本书 + 底部五项导航）确认应用本身没问题，是判据不对。改成三个真实锚点：`欢迎`（首启向导 `OnboardingPage.ets:81`）、`书架`（导航项标签）、`当前分组`（书架页副标题，用 `MatchPattern.CONTAINS` 子串匹配）。**注意 `ON` 没有 `textContains` 方法，子串匹配要用 `ON.text(txt, MatchPattern.CONTAINS)`；写成 `textContains` 会编译报 `Property 'textContains' does not exist on type 'On'`。**

**静态证据**

```text
$ hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000"
OHOS_REPORT_RESULT: stream=Tests run: 30, Failure: 0, Error: 0, Pass: 30, Ignore: 0
OHOS_REPORT_CODE: 0
TestFinished-ResultCode: 0
TestFinished-ResultMsg: your test finished!!!
```

30 = 29 个新增 + 1 个原有启动检查，全通过。

**屏幕真的变了吗**

本批次是纯单测，不改任何界面；主包构建 `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 3 s 652 ms`（唯一告警仍是既有的 `No signingConfig found for product default`），确认测试包与主包都能编译。**没有做界面操作，因此没有 `emu.sh diff` 的 DIFF 行可记。**

**没验的**

- **只验了纯逻辑层**：`PlaybackTimer` / `HttpTtsEmotionMapper` / `SpeechSegmenter` / `CastSyntax` 四个模块的边界与分支。带 IO 的仓储层（`ReaderSettingsRepository`、`ReaderMarkingRepository`、`BookCastStore`、`CloudTtsEngineRepository` 等）没有单测——它们要 `Context` 与真实 RDB，在 ohosTest 里跑需要建库与清理，本轮没做。
- **没有 UI 自动化用例**：划词菜单、快速标记面板、配音页、朗读播放页等交互路径只有 `LaunchSmoke` 一个粗粒度启动检查，没有逐页走查。
- **单测通过 ≠ 功能验收**：这批用例证明的是「纯函数在给定输入下返回上游算出的那个值」，不证明这些函数在真实阅读流程里被正确调用。按本文件开头的三级口径，本批次只能算**第 2 级（构建通过 + 设备上跑通测试）**，不是第 3 级设备验收。

**结论**：阅读域纯逻辑单测从 0 补到 29 个用例，`aa test` 30/30 全通过；顺带修掉 `LaunchSmoke` 的两处缺陷（null 兜底 + 断言前提错）。仓储层与 UI 交互路径仍未覆盖，记账在案。

## r365 阅读域 AI 层补齐 + F-57 划词净化/改写（2026-11-27）

### 固定条件

| 项 | 值 |
| --- | --- |
| 上游基线 | `legado-with-MD3` HEAD（对标 `ReadAiDelegate.kt` 1431 行、`AiToolRepository.kt` 1247 行、`data/repository/ai/` 九文件 1507 行） |
| 设备 | `127.0.0.1:5555`（鸿蒙模拟器，API 26 / 6.0.0(20)） |
| 构建 | `bash scripts/build-hap.sh` → `BUILD SUCCESSFUL in 23 s 929 ms` |
| 测试 | `hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 120000"` → `Tests run: 71, Failure: 0, Error: 0, Pass: 71` |

### 正文

**批次**：r365 —— ① 补 AI 层（此前本地全仓 `grep AiProfile|AiProvider|AiModel|AiArtifact|AiMemory` 只命中一处注释，整层为零）；② 落码 f 表 F-57 的 `menu_ai_clean` / `menu_ai_rewrite` 两个划词分支。

**AI 层新增文件（九个，全部进依赖图）**

| 文件 | 对齐上游 | 说明 |
| --- | --- | --- |
| `model/AiAssistant.ets` | `data/entities/Ai*.kt` 八实体 | 字段名/默认值/状态常量逐字照抄，Android 备份可直接读回 |
| `model/AiGeneration.ets` | `domain/model/AiModels.kt` | `AI_TASK_*` 十二、`AI_REASONING_*` 七、`AI_PROTOCOL_*` 四、请求/响应形状 |
| `model/AiProviderPresets.ets` | `AiModels.kt:52-127` | 八家预设 |
| `model/AiSettingsModels.ets` | `AiConfigViewModel` 行模型 | 供应商/模型/请求头/可编辑模型四类行 |
| `data/RdbSchema.ets` | — | v19→v20，八表 + 16 条索引 |
| `data/AiRepository.ets` | `data/dao/Ai*Dao.kt` 五 DAO | 约 700 行 |
| `data/AiToolRepository.ets` | `AiToolRepository.kt` | 22 个工具 + 八个需确认写工具 + 私密守卫 |
| `data/AiChatRepository.ets` | `AiChatDao.kt` | 200 行 |
| `ai/` 目录十四文件 | `data/repository/ai/` 九文件 + 用例层 | 三个协议 handler + SSE + 重试 + 编排 |

**F-57 两个划词分支**

| 文件 | 行数 | 对齐上游 |
| --- | --- | --- |
| `ai/ReadAiTextSupport.ets`（新增） | 约 300 | `ReadAiDelegate.kt` 的纯函数部分 |
| `components/AiRewritePresetConfigSheet.ets`（新增） | 约 330 | `sheet/AiRewritePresetConfigSheet.kt`（208 行） |
| `components/AiTextCleanSheet.ets` | 221 | `sheet/AiTextCleanSheet.kt`（220 行） |
| `components/AiTextRewriteSheet.ets` | 360 | `sheet/AiTextRewriteSheet.kt`（461 行） |
| `ai/CleanSelectedTextUseCase.ets` | 226 | `domain/usecase/CleanSelectedTextUseCase.kt`（346 行） |
| `ai/AiTextFactoryUseCase.ets` | 276 | `domain/usecase/AiTextFactoryUseCase.kt`（410 行） |
| `model/ContentChunker.ets` | 约 190 | `domain/model/ContentChunker.kt`（200 行） |
| `model/AiReadTextModels.ets` | 172 | `ReadAiContract.kt` 的 UI 状态 |
| `pages/ReaderPage.ets` | +约 700 | 接线六个挂载点与三十余个方法 |

**顺手修掉的三处真实缺陷**

1. `model/AiReadTextModels.ets` 三个 UI 状态接口的 `errorMessage?: string` 改成 `errorMessage: string`，三个 `emptyXxx()` 工厂由 `undefined` 改成 `''`。两个弹层组件都写 `this.state.errorMessage.length`，`string | undefined` 运行期会崩；上游是 `String? = null`，本地用空串表达无错误。
2. `ai/ReadAiTextSupport.ets` 的 `trimAiRewriteReferenceExcerpt` 原本多加了「超长就回退到末尾」的分支，上游 `ReadAiDelegate.kt:1329-1335` 没有这一步，已删。
3. `buildSelectionContext` 的空正文判据由 `content.length === 0` 改成 `content.trim().length === 0`（上游 `content.isBlank()`）。

**新增单测 `entry/src/ohosTest/ets/test/ReaderAiText.test.ets`（42 个用例）**

覆盖 `ReadAiTextSupport` 的选区上下文（7）、正文归一化（4）、改写要求拼接（2）、参考词提取（7）、参考摘录（6）、参考章节召回（6）、预设与错误文案（3），以及 `CleanSelectedTextUseCase.parseCleanReplacement`（7）。全部是「字符串进、字符串出」的纯函数，不碰 RDB/UI/Context，可在 ohosTest 里直接跑。

**六条期望值写错的用例（首跑 65/71，已全部修正为上游真实行为）**

| 用例 | 我原来的期望 | 实际（= 上游） | 依据 |
| --- | --- | --- | --- |
| 多次出现时取最近 | 下标 5 / 9 | 下标 4 / 7 | `'甲命中乙命中丙命中丁'` 三次出现在 1/4/7，我数错了字符位置 |
| 等距取先出现的 | 近似位置 4 → 0 | 近似位置 3 → 0 | 两次出现在 0/6，等距点是 3 不是 4 |
| 缩进只去一次 | `'　　双层'` | `'双层'` | `removePrefix` 只去一次后剩下的全角空格被 `trim()` 吃掉，Kotlin `Char.isWhitespace()` 对 U+3000 同样为 true |
| 从说话动作抽人名 | `'张三'` | `'张三说'` | 正则 `([\u4e00-\u9fa5]{2,4})(?:说|...)` 贪婪，回溯后 group(1) 吃进「说」 |
| 次数降序同数按词升序 | `'李四'` | `'李四又'/'李四说'/'王五问'` | 同上，「李四」两个变体各 1 次，打平后按词条升序 |
| 排除当前章 | 含 `Chapter 3` | 含 `Chapter 4` | 上游拼 `"Chapter " + (chapter.index + 1)`，章号是 1 基 |

**静态证据**

```text
$ bash scripts/build-hap.sh
> hvigor BUILD SUCCESSFUL in 23 s 929 ms

$ find entry/build -name "*ReadAiTextSupport*" -o -name "*AiRewritePresetConfigSheet*" \
    -o -name "*AiTextCleanSheet*" -o -name "*CleanSelectedTextUseCase*" -o -name "*AiTextFactoryUseCase*"
entry/build/default/cache/default/default@CompileArkTS/esmodule/release/.../ReadAiTextSupport.ts
（五个文件都有 .msgpack + .protoBin + .ts 产物 → 确认不是「未被引用所以假通过」）

$ hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 120000"
OHOS_REPORT_RESULT: stream=Tests run: 71, Failure: 0, Error: 0, Pass: 71, Ignore: 0
```

71 = 42 个新增 AI 文本用例 + 29 个 r364 阅读域用例（原有）。

**对照表回写**

f 表 F-57 从「⚠ 偏差」改判「✓」：`menu_ai_clean` / `menu_ai_rewrite` 两分支已接真处理。仍缺 `menu_dict`（本地无 urlRule 求值引擎与 DictSheet 页）、`menu_insert_bgm_before` / `menu_insert_bgm_after`（本地无 BGM 场景编辑弹层）三项，该行结论保留 `⚠ ` 并逐项写明缺什么。

**没验的**

- **AI 生成链路没有真实跑过一次**：三个协议 handler（OpenAI Chat / OpenAI Responses / Anthropic）只有编译通过与形状对照，**没有配真实 API Key 发过一次请求**。SSE 推送式解析、重试退避、工具调用回环都只有代码级对照，没有设备证据。
- **划词净化/改写的界面路径没有走查**：`menu_ai_clean` 点了之后弹层能否正常出、流式文字是否逐段增长、确认后正文是否真的变了，都只有构建通过，没有截图或操作记录。
- **仓储层单测仍缺**：`AiRepository` / `AiToolRepository` / `AiChatRepository` 需要 `Context` 与真实 RDB，在 ohosTest 里跑要先建库并清理，本轮没做。
- **`data/AiToolRepository.ets` 的 22 个工具没有逐个调用验证**：只核对了参数默认值、`coerceIn` 边界与上游逐字段一致，没有拿真书跑一遍。

**结论**：AI 层从零补到可用（数据 + 工具 + 协议 + 编排 + 设置页 + 对话页），F-57 两个划词分支接真，`aa test` 71/71 全通过。按本文件开头的三级口径，本批次是**第 2 级（构建通过 + 设备上跑通测试）**，不是第 3 级设备验收——AI 生成链路与界面路径都还没跑。

---

## 2026-12-18 r451 KI-REL8 详情页私密锁脱敏（第 3 级设备验收，已通过）

**目标**：书架对私密书显示「已加密」并要密码，详情页却直接显示封面/书名/简介/最新章节且编辑入口可进（KI-REL8）。上游 `BookInfoViewModel.kt:170-174`、`BookInfoScreen.kt:355-373`/`:665-734`/`:1343-1353` 整页脱敏。修复实现见 `entry/src/main/ets/pages/BookInfoPage.ets`（+252，六个 @StorageProp + `isBookLocked`/`requestPrivateUnlock`/`submitPrivatePassword`/`LockedContent` + build 分支）。

**构建**：`bash scripts/build-hap.sh` BUILD SUCCESSFUL；`git diff --check` 干净。装机 `hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap`（cwd 必须仓库根 + 相对路径）。

**设备**：模拟器 127.0.0.1:5555，锁 `lead-kirel8`（已 release）。测试书用真实样本「缺正文,装配冒烟书」（无需合成数据）。

**四路径实证**（模拟器 OCR + 控件树 + hilog）：

1. **脱敏**：隐私页设本地密码 1234、开「启用私密功能」、书架长按把测试书标私密→书架显示「已加密」→点进详情页：封面为锁定态、书名/简介/最新章节为三条遮罩行、一条锁图标提示文案与「验证」按钮，顶栏编辑/更多与 FAB 均不画。修复前封面与文字直接可见。
2. **正确解锁**：点「验证」弹密码框→输 1234→面板关闭、整页内容恢复（封面与三条遮罩行消失、顶栏动作回归），解锁态按 bookUrl 授权。
3. **杀进程持久化**：偏好保持「重启 App 后需重新验证」→`aa force-stop io.legado.harmony` + `aa start` 冷启→重进该书详情页：再次整页脱敏、需重新验证，证明解锁态未跨进程泄漏。
4. **错误密码**：脱敏态点「验证」→输错误密码→提示「密码错误」，页面保持脱敏不解锁。

**数据复原**（验证完成，均已回到验证前状态）：书架长按该书→输 1234 解锁→顶栏溢出→上滑到底「取消私密标记」（直接生效无确认框）；我的→设置→隐私→「设置本地密码」→旧密码 1234、新密码留空确认（清空本地密码，依据 `AppPrivacySettingsPage.ets:358-369` 与 `PrivateConfigViewModel.ets:297-325`）；隐私页关回「启用私密功能」开关。恢复后书架显示「缺正文, 装配冒烟书」、无「已加密」标记。测试残留密码框用 `aa force-stop` + `aa start` 重启清内存态。临时截图已删，`git status` 无设备侧临时文件。

**没验的**：真机（非模拟器）；生物识别解锁分支（模拟器无录入生物特征，只验了密码路径）；浅色模式按约定跳过。
