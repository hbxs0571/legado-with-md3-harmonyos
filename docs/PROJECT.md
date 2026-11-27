# 项目队列与工作边界

项目名称为 Legado with MD3 for HarmonyOS。目标是在 HarmonyOS 上以 ArkTS、ArkUI 和 Stage 模型实现本地阅读体验，并安全兼容部分 Android ZIP 备份数据。此文件记录机器无关的功能队列；当前公开进度见 PROGRESS.md。

## 对标对象：上游的基础包（core）

「与上游一致」里的「上游」，指上游发布的**基础包**（`legado-<版本>-core-<abi>.apk`），不是漫画增强版（`comic`），也不是 Material 3 规范本身。

上游 `HapeLee/legado-with-MD3` 每个 release 提供两种安装包，release 说明原文：

- `core`：「基础包，不含本地推理运行时；云端 OCR、AI 识图/翻译可用。」
- `comic`：「漫画增强版，内置本地 OCR、擦字与气泡检测，体积明显更大。」

因此 comic 独有的四项能力——本地推理运行时、本地 OCR、擦字、气泡检测——不在对标范围，也不进对照表：对照表每一行的前提是「上游基础包有此行为」。

**这条口径只排除上面四项。** 「漫画增强版」不等于「漫画相关都不做」——漫画阅读本身（图片书按页渲染、`comicStyleSelect` 阅读样式档，`ReadBookConfig.kt:98`）不在排除之列；其余漫画相关能力有没有交集，逐条按上游源码判，不在这条口径里预判。

**代码基线与发布包的时序**：本地上游副本是 `bba5c64`（2026-10-26），早于这次拆分（最新发布版 `3.26.30` 为 2026-11-19）。该基线的 `app/build.gradle.kts:133-138` 只有一个 `create("app")` flavor，没有 core/comic 两种变体；源码里的 `ReadSessionState.isComic`（`ReadBook.kt:714`）说的是「这本书是不是图片书」，与包类型无关。判一项能力属哪个包，只能按 release 说明列出的 comic 专属清单，不能按源码里的 flavor 推断。

该基线本身不含 comic 能力，已实测：在 `legado-with-MD3` 跑 `git grep -I -i -w <词> HEAD -- "*.kt" "*.kts" "*.toml" "*.xml"`，`onnx` / `onnxruntime` / `tflite` / `mlkit` / `paddle` / `inference` / `inpaint` / `eraser` / `bubbleDetect` / `speechRecogniz` / `Ocr` 全部 0 命中。所以现有七表不需要因为这条口径改任何一行。

**Material 3 规范不是对标对象。** 上游的主题派生（色位、tone 值）来自 `material-color-utilities` 一系的库；查阅规范只用来解释「上游为什么是这个颜色」，两者冲突时以基础包的实际呈现为准。

## 功能队列

队列按用户使用顺序排列（2026-11-11 确定）：先让书架能用，再让阅读器能用，然后补朗读，其余三项按同样力度收口。每项「现在能做到什么、卡在这几处、算做完的判据」写在[功能交付清单](FEATURES.md)的对应章，本文件只记顺序与边界。

1. 书架：本地六种格式（TXT / EPUB / PDF / MOBI·AZW3 / UMD / 压缩包）的导入、分组、搜索、详情与目录更新。在线来源与书单导入导出不在本段。
2. 阅读器：续读语义、分页与滚动两种模式、目录、书内搜索、替换净化、书签划线与笔记、TXT 目录规则验收、阅读配置全部生效。
3. 朗读（界面用语；技术上是 TTS）：系统语音合成与 HTTP TTS 音源，朗读设置页、听书界面与后台播放。
4. 阅读记录：日期边界、跨午夜切分、扫描修复、别名合并、三层持久化与热力图已可用；余下补三视图章号与私密书脱敏。
5. 外观：主题包、日夜模式、调色板、自定义配色、背景图、护眼、模糊与容器设置。
6. 备份与恢复：Android ZIP 28 类双向映射已完成；余下补旧版数据导入、系统目录选择与 WebDAV 的四个半占位开关。

队列表示实施顺序，不表示对应能力都从零开始。领取某块时应保留已有行为，明确区分原生功能、Android ZIP 数据映射与安全归档。每个模块都需说明页面入口、真实行为、未迁移项和验证结果；跨模块改动应有明确调用方，不因清空路由清单而扩大范围。

## 页面与行为

以 Android 对应页面、直接组件、文案与图标为结构参考。当前模块覆盖的页面应具备对应的布局区域、可操作控件、滚动、状态反馈和正确返回关系。未迁移的动作须显示真实状态，不能以预览代替已接入功能。

验收重点是页面可达、结构完整、内容可读、操作有效、返回正确和状态真实。只有源码无法确定布局、行为存在疑点或出现回归时才进行针对性截图比对；不以逐像素一致作为默认门槛。

## 在线服务（已纳入范围）

在线书源抓取、RSS 拉取、TTS 服务、WebDAV 属于本项目范围之内，四项进度不同：**WebDAV 已落地**（上传、下载、远端列表与凭据设置，走 `rcp`，见 `entry/src/main/ets/lib/WebDav.ets`，并入功能队列第 6 项）；**朗读服务（TTS）已落地**（功能队列第 3 项，系统合成与 HTTP 两条链）；**在线书源已落地**（2026-11-20 按 12 批 P0–P11 完成，见[批次报告](booksource/BATCH-REPORT.md)：904 条书源管理/编辑、多源并发搜索与合并、在线书入架与正文读取、发现、单本换源、登录、调试）；**RSS 拉取仍未排期**，页面上相关入口仍是未迁移占位。

纳入范围只表示「要做」，不表示「已经做了」。书源排在 RSS 之前，因为书源是阅读链路的直接上游；RSS 相对独立，可最后做。书源虽已落地，但范围收敛为 A1/A2 纯 URL 源，脚本源与 `java.*` 桥能力缺口如实登记为 KI-BS1–BS6，详见批次报告。

**书源的技术可行性已经实测过**（r359，工程外验证工程，主仓零改动）：社区实现 `wip3l/harmony-book-source-engine` 的规则引擎与 QuickJS 运行时能在本机基线下编译、在模拟器上加载并跑出正确结果，CSS 选择器 / 属性 / 列表 / JSONPath / `@js:` 脚本规则七项全通过。但它只提供引擎，不提供搜索与发现的调度层，那部分要另搬约 8,000 行。完整实测数据、两种接入方式的成败差别与尚未验证的项见 [已知问题](KNOWN-ISSUES.md) 的「书源引擎：能接、已上机验证、但还差调度层」。

### 落地前提（四项共用）

- **网络层**：`rcp`（RemoteCommunicationKit）已引入并落地在 `lib/WebDav.ets`，但它只覆盖 WebDAV 动词，书源/RSS 需要的通用 HTTP（重试、并发上限、Cookie）仍未建，`@ohos.net.http` 也可以直接用于这两项。
- **凭据按不可信数据对待**：备份里带的脚本与凭据照旧不执行、不连接外部服务；用户输入的账号密码要落到本机凭据存储，不进备份明文。WebDAV 账号密码目前明文存 preferences，属已知限制。
- **API 基线已抬到 `26.0.0`**：`97c653b` 先抬到 `6.0.0(20)`，本轮再抬到 26（为 `@since 22` 的 `UIContext.getMagnifier()`）。抬基线的理由、代价与 hvigor 的拦截方式见[构建说明](BUILDING.md)。
- **每项都要有独立的收发证明**：能抓一本书的目录与正文、能播一段 TTS、能拉到一篇文章、能备份并还原一次，才算接完。

### 四项各自的接触面（排期时按此估体量）

| 项 | 上游接触面 | 依赖的本地缺口 |
| --- | --- | --- |
| 在线书源抓取 | `model/webBook/`（6 个 `.kt`，`WebBook.kt` 509 行）、`service/`（13 个） | **已落地（P0–P11）**：`third_party/harmony-book-source-engine/` 引入 `sourceengine`+`quickjs`；新建 `bookSource/` 调度层（WebBookService 四步、SearchCoordinator 多源并发、ExploreCoordinator、OnlineBookService、ChangeSource 换源、Login/Bridge、Debug）与 `pages/BookSourceManagePage`/`BookSourceEditPage`/`DiscoverPage`/`SourceLoginPage`/`BookSourceDebugPage`。范围收敛为 A1/A2 纯 URL 源，脚本源与 `java.*` 桥缺口见 [批次报告](booksource/BATCH-REPORT.md) KI-BS1–BS6 |
| 朗读 / TTS 服务 | `HttpReadAloudService.kt` 等上游朗读链路（含 readaloud 路径约 143 个 `.kt`） | 九批已落地：系统/HTTP 两条合成播放链、面板、胶囊、听书界面、后台控制条；上游朗读设置项按实测判定为做 6 / 顺延 12 / 不接 15（共 33 项，见批次报告），七个子页大部分不接；阅读器侧「朗读播放尚未迁移」占位实测 0 处。**第三条引擎路径（七家云端 provider + `cloud_tts_engines` 表）整层未建**——属本项目范围内的未做项，不是平台受限，见 [KNOWN-ISSUES](KNOWN-ISSUES.md)「云端 TTS 整层未建」 |
| RSS 拉取 | `model/rss/`（3 个 `.kt`，`Rss.kt` 160 行） | 网络层、订阅源管理与筛选（现有 4 处「订阅源筛选尚未迁移」占位） |
| WebDAV | 12 个文件名含 `webdav` 的 `.kt`（按内容计则 62 个），含 `WebDavBackupRepository.kt` | **已无缺口**（2026-11-11 落地）：lib/WebDav.ets + lib/WebDavSync.ets + lib/WebDavConfig.ets，设置页 `onUnavailableAction` 从 14 处降到 3 处（清掉 11 处调用，保留旧版数据导入、备份目录两处与属性声明本身） |

## 范围之外

AI 在线服务、云同步、额外设备形态适配，以及上游漫画增强版（`comic`）独有能力（本地推理运行时、本地 OCR、擦字、气泡检测）均不因出现在页面、源码或备份归档中而视为要实现。备份中的脚本与凭据按不可信数据处理，不执行，也不连接外部服务。

功能状态与设备验证结果请查看 [进度摘要](PROGRESS.md) 和 [验证记录](VALIDATION.md)。
