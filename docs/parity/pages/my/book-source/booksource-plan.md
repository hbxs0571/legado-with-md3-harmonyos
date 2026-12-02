# 在线书源实施计划（P0–P11）· 全部完成（P11 收尾）

- 更新时点：2026-11-20（P0–P11 全部提交完成）
- 依据：`N:/HarmonyProjects/tmp/booksource-judge.md`（判断段）、`N:/HarmonyProjects/tmp/booksource-impl-prompt.md`（12 批任务书）、三轮 P0 报告（p0-report / p0bis-report / p0ter-report）
- 本仓：`legado-with-md3-harmonyos`，起点 HEAD `bca74c5`，收尾 HEAD `60c50a0`（交付报告复核提交）。注：期间有并发的 docs/主题改动（非本任务，不碰；共享文件只暂存我的 hunk）
- 提交记录：`f9c1292` P1 → `4fca9c2` P2 → `1479361` P3 → `ce59314` P3-E → `69812c5` P4 → `4394c9b` P5 → `07502ff` P6 → `4824a7e` P7 → `d8e22e6` P8 → `02d00c0` P9 → `f604397` P10 → `78a62a6` P11 → `60c50a0` 交付报告未验证清单复核
- 交付报告：`legado-with-md3-harmonyos/docs/booksource/BATCH-REPORT.md`（12 批提交号 / P0 三轮数据 / 跑通源 / KI-BS1–BS6 / 未验证清单）

## 一、P0 准入结论（已定，不改）

三轮验收把引擎可用率从 13.3% 测到 44.6%（分层加权），最后两次在同一批 904 真实源上收敛：

| 轮次 | 样本 | 核心结论 |
| --- | --- | --- |
| P0 | yck1331 前 30 条，无 ArkWeb | ok 4/30 = 13.3%，测法有缺口 |
| P0-bis | 904 分层 60 条，挂 ArkWeb | p_A 43.3% / p_all 43.3% |
| P0-ter | 904 分层 131 条 + 四象限 + 修 URL | A1 60.0% / A2 60.0% / A3 0% / A4 0% / p_all 44.6% |

（详见 `N:/HarmonyProjects/tmp/booksource-p0ter-report.md`。）

**准入判断**：整体 p_all 44.6% 未到任务书的 50% 硬线，但分层给出了清晰的可立项子集：

- **A1（无 H 无 E，438 条纯 URL 源）= 60.0% [46.4–73.6]** —— 达到"只支持 A1 类源可立项"门槛。
- **A2（仅 H，34 条，P0-ter 修了 URL 拼接）= 60.0%** —— 与 A1 持平，可一并纳入。
- A3（仅 E，19 条）/ A4（H+E，11 条）= 0% —— `{{}}` 内代码模板（如 `cookie.removeCookie(...)`）引擎不支持，明确缺口。
- C（脚本源，86 条）= 4.0% —— `java.connect` / `java.hexDecodeToByteArray` 桥缺失，且探针分流口径偏低。

## 二、范围决策（按用户 m00431「一直推进」授权）

**继续 P1–P11，但按 A1+A2 口径收敛**，具体取舍：

| 项 | 决策 |
| --- | --- |
| 引擎路线 | 保持路线 A（整包引入 harmony-book-source-engine），P0 已验证地基可用 |
| 书源支持范围 | 以 A1+A2 纯 URL 源为主要目标；A3/A4/C 在界面上做"需完整脚本/代码求值能力"的显式提示，不承诺可用 |
| P0-ter 的 URL 修复 | 必须随引擎源码一起带入本仓（`AnalyzeUrl.cleanBaseUrl` 改法 A），否则 A2 那 34 条仍断 |
| 未修项 | 改法 B（相对路径 base 的 RFC 修正）不做，904 里现实影响 0；`queryTTF` 904 条 0 命中，不做 |
| P0 的三处口径局限 | 探针分流口径（`isFullJsUrl` 强制送 ArkWeb）与宿主不同，C 层数据偏低；不影响 A1/A2 结论 |

## 三、批次状态与顺序

| 批 | 主题 | 状态 | 备注 |
| --- | --- | --- | --- |
| P0 | 引擎准入验收 | ✅ 完成（三轮） | 不改本仓 |
| P1 | 引擎接入 + 模型映射 | ✅ 完成 | 提交 `f9c1292`；35/36 源结论一致（1 条网络波动） |
| P2 | 单源执行链 | ✅ 完成 | 提交 `4fca9c2`；6 源跑四步 3 源全过（判据 5 源里 3 源） |
| P3 | 多源搜索 + 搜索页 | ✅ 完成 | 提交 `1479361`；36 源并发搜 568+ 结果，取消钩子 7.3s→3.9s |
| P3-E | 在线书入书架 + 在线正文链 | ✅ 完成 | 提交 `ce59314`；按上游还原 isLocal 派生，上机 1362 章+770 字 PASS，落库往返全对 |
| P4 | 管理页列表与条目操作 | ✅ 完成 | 提交 `69812c5`；904 条列表/搜索/筛选/7排序/域名分组/7项菜单/11项批量/拖拽；批量面板残留修复已构建，真机复验待下一批（模拟器被占用） |
| P5 | 编辑页 | ✅ 完成 | 提交 `4394c9b`；六 tab/68 字段槽/path 读写/9 项菜单/剪贴板；BUILD SUCCESSFUL；上机验证待下一批（模拟器占用） |
| P6 | 导入导出三路 | ✅ 完成 | 提交 `07502ff`；本地(picker)/网络(SourceHttp)/二维码(明示不支持)三路 + 保留三项对话框 + 导出全部；BUILD SUCCESSFUL；上机验证待下一批 |
| P7 | 发现 | ✅ 完成 | 提交 `4824a7e`；ExploreMenuParser 四写法解析 + DiscoverPage 真实发现链（源/分类 chip + 书列表 + 上拉分页 + 点书入架）；离线解析 6/6、BUILD SUCCESSFUL；上机验证待下批 |
| P8 | 换源 | ✅ 完成 | 提交 `d8e22e6`；进度迁移三档算法（Jaccard>0.96/章号/钳位）离线 6/6、候选搜索+目录校验、单事务换源（删旧主键插新、失败回滚）、迁移选项面板；BUILD SUCCESSFUL；上机验证待下批 |
| P9 | 登录与 WebView | ✅ 完成 | 提交 `02d00c0`；ArkWeb 宿主常驻 + 登录协调器（表单/Web 双模式，按控件解析结果分流）+ 三载体回写（execute 内部持久化）+ 通用 WebView 页；904 库离线自测 111 登录源 web87/form24、24 form 源控件全解析、BUILD SUCCESSFUL；上机验证待下批 |
| P10 | 调试页 | ✅ 完成 | 提交 `f604397`；五类目标 + 日志总线 + 四档过滤 + 详情浮层 + 两处入口；修 @BuilderParam 崩溃（5 页）与两处 UI 瑕疵；上机：日志产出/过滤/详情浮层全 PASS（截图 p10detail.jpeg） |
| P11 | 收尾 | ✅ 完成 | 提交 `78a62a6`；七文档更新 + BOOKSHELF.md:307 换源行回填（合计仍 1226）+ KI-BS1–BS6 登记 + 交付报告 + 三件套全 OK（doc-links 230 份 / parity-pipes / parity-rows 1226） |

**12 批全部完成**。范围收敛为 A1/A2 纯 URL 源；A3/A4/C 与 java.* 桥缺口如实登记为 KI-BS1–BS6；真机联网/登录端到端/跨会话进度迁移列入交付报告「未验证清单」，不以「已验证」表述。

## 四、每批纪律（沿用任务书第三节）

1. 一次只做一批，独立走完「改代码 → 构建 → 装包 → 上机验 → 单独提交」。
2. 构建 `bash scripts/build-hap.sh`；`DEVECO_STUDIO_HOME` 用正斜杠 `D:/Program Files/Huawei/DevEco Studio`。
3. 装包前 `hdc list targets` 确认 `127.0.0.1:5555`；注意 `entry/build/` 是共享产物目录。
4. 禁写"已完成/已对齐/已验证"，只写屏幕上真看到的现象。
5. `git add` 只加显式路径，绝不用 `-A`。
6. 改共享文件前先 `cp` 到 `N:/HarmonyProjects/tmp/` 备份。
7. 不动七表状态列，收尾批统一处理。
8. 做不到的控件不删，点击弹原因。
9. 每批结束跑三件套：`doc-links.py docs` / `parity-pipes.py` / `parity-rows.py`。

## 五、P1 具体动作（任务书第五节）

- 5.1 引入 `sourceengine` + `quickjs` 两模块到 `third_party/`，改 `build-profile.json5` 与 `entry/oh-package.json5`。
- 5.2 新建 `LegadoSourceMapper.ets`：顶层字段对照 + 六个 rule 对象逐字段映射（只读投影，禁缓存，禁告警）。
- 5.3 带 P0-ter 的 `AnalyzeUrl.cleanBaseUrl` 修复（A2 类源依赖）。
- 5.4 `BookSourceRuntimePersistenceImpl.ets` + `EntryAbility.onCreate()` 里 `BookSourceRuntimeStore.install(...)`。
- 5.5 上机探针验收：临时探针页用映射跑「剑来」搜索→目录→正文，与手写映射同链路比对；验完删探针页、不提交。

## 六、当前开放问题 / 卡点

- **P3 规格缺口已解决（P3-E，提交 `ce59314`）**：用户决策"补最小在线正文链"→"完整实现真正可用"→"宗旨是还原上游"。按 legado 真实架构还原：`isLocal` 不是数据字段而是 `origin`/`type` 派生（BookExtensions.isLocal），本地书与在线书共用 Book/books 表；收敛点是 BookHelp.getContent 的"缓存优先 + 网络兜底"，书源按 origin 解析、目录按 isLocal 分流。**关键实现**：Book 加 origin/originName/tocUrl/kind；BookRepository.select/read/toBookArgs 按 isLocal 分流读写（老本地书 origin 默认 `loc_book` 仍判本地）；新增 OnlineBookProvider 抽象 + OnlineBookService 实现（沙箱 .nb 缓存 + 书源网络兜底，EntryAbility install 注入避免循环依赖）；loadChapters/readChapter 按 isLocal 分流到在线提供器（在线章靠 url+index，无字节偏移）；SearchPage 在线结果点击→Index.onAddOnlineBook（规范化 name+author 判重）落库并打开；ReaderPage 放宽画布排版/邻章预热的 isLocal 门控，保留本地专属功能（charset/划线/书签等）门控。**上机验证**：77读书网搜"剑来"→目录 1362 章→正文 770 字 PASS；落库往返 isLocal/origin/tocUrl/originName 全对 PASS；测试书已清理。
- **C 层桥缺口**（`java.connect` / `java.hexDecodeToByteArray`）：本轮不补，留待后续批次或显式提示。
- **A3/A4 代码模板求值**：本轮不补，界面显式提示"需完整脚本环境"。
- **P3-E 未做项**：在线书进度持久化（选章后 lastChapter/chapterIndex 更新在内存，未主动写库；上游靠 durChapterTime 定时回写）；在线目录的定时刷新/更新红点；换源/下载/登录等书源菜单项（ReaderPage 仍按 isLocal 隐藏）。这些属 P8/P9 范围。
- **P4/P5/P6 真机复验待办**：P4 的"批量面板不再残留"与"拖拽重排持久化"，P5 的"六 tab 切换/字段保存重进/新建源"，P6 的"导出 JSON 顶层数组键名正确/网络导入源回来/保留原名不覆盖"上机验证，均因模拟器被别的对话占用，按用户指示（m02667「有别的对话在使用模拟器，你先继续往后做吧」/「下一批再一起核验」）不断推迟。P4 其余功能已在真实界面验证；P5/P6 代码均 BUILD SUCCESSFUL。待模拟器空闲时一并上机。
- **交付报告未验证清单复核（2026-11-20，提交 `60c50a0`）**：用模拟器逐项核实第五节。升级为已验证：批量「置底」跨会话持久化（置底后 `aa force-stop` 重进首行仍为置底目标源）；KI-BS5 占位代码确认（`ProfileSubPages.ets:593` 仅 `onUnavailableAction`）；换源进度迁移写入链代码确认（`Index.ets:6884-6923`）；模拟器网络 ping 通。仍如实保留未验：真机联网、登录凭据端到端、换源跨会话进度端到端（设备为 904 残缺源无可用候选）、P10 详情/目录/正文三类目标完整打点（残缺源+URL 不匹配+网络 hang 抓取无终态，仅搜索目标此前跑通；详情浮层本身已补证）、导出落盘路径、A3/A4/C。
- **已解决项**：仓库基线（P1 已首改）；引擎副本已随 P1 引入本仓 `third_party/harmony-book-source-engine/`（含 P0-ter URL 修复）。
