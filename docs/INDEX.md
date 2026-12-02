# HarmonyOS 开发文档

此目录包含可公开的项目说明、功能队列、模块说明和验收口径。实际进度以进度摘要与验证记录为准；本机续接记录、过程截图、备份和历史工作日志不包含在公开文档中。

| 主题 | 文档 |
| --- | --- |
| 功能优先顺序与边界 | [项目队列](PROJECT.md) |
| 六个核心模块到哪算做完 | [功能交付清单](FEATURES.md) |
| 当前公开进度 | [进度摘要](PROGRESS.md) |
| 模块边界（哪些验过、哪些没验） | [模块验收摘要](MODULE-STATUS.md) |
| 编码规约与已踩缺陷 | [编码规约](CODE-CONVENTIONS.md) |
| 盘点方法、验收等级与取证 / 判断 / 实现三段分工（验收只看输入干不干净） | [盘点规约](PARITY-RULES.md) |
| 移交前协作教训 | [E 端会话教训](E-SESSION-LESSONS.md) |
| 已知问题与验收边界 | [已知问题](KNOWN-ISSUES.md) |
| 模块入口与责任范围 | [模块概览](MODULES.md) |
| 本地与上游的结构差异、为什么不重构 | [架构说明](ARCHITECTURE.md) |
| Compose 与 ArkUI 的语义差异、照着上游搬代码时的替换规则 | [Compose 与 ArkUI 语义对照](COMPOSE-ARKUI-MAP.md) |
| 平台做不到或机制不同的能力（挂在 README 上的那份清单） | [平台能力缺口](PLATFORM-GAPS.md) |
| 本地阅读行为 | [阅读模块](READER.md) |
| Android ZIP 兼容范围 | [备份恢复](BACKUP-RESTORE.md) |
| ZIP 兼容度总账与盘点方法 | [ZIP 兼容总账](parity/STATUS.md)、[对照关键词](parity/KEYWORDS.md) |
| 书架 / 元数据 / 进度对照 | [书架对照表](parity/BOOKSHELF.md) |
| 书架布局对照 | [书架布局总账](parity/ZIP-BOOKSHELF-LAYOUT.md) |
| 书签 / 划线 / 笔记对照 | [书签对照表](parity/ZIP-BOOKMARK.md) |
| 阅读配置字段对照 | [阅读配置总账](parity/READER-CONFIG.md) |
| TXT 阅读链路对照 | [TXT 阅读总账](parity/TXT-READER.md) |
| 封面设置对照 | [封面设置总账](parity/ZIP-COVER.md) |
| 深色模式 / 主题设置对照 | [深色模式对照表](parity/ZIP-THEME.md) |
| 155 条未接项按卡点分类与逐条落点 | [未接项三分类总账](parity/UNMIGRATED-TRIAGE.md) |
| 页面级对照表中心（按 5 个一级 Tab 分类，二级/三级页面逐层嵌套的对照表 + 取证 / 任务书 / 报告） | [页面级对照表中心](parity/pages/README.md) |
| 页面级对照表格式规范（五节 / 六列 / 前后端分节 / 非对照表材料处理） | [对照表模板规范](parity/CATALOG-TEMPLATE.md) |
| 已知缺陷（参数缺口判定与解决方案） | [缺陷表](BUGS.md) |
| 改动可靠性（四类风险、四层门禁、待建脚本与优先级） | [改动可靠性方案](CHANGE-RELIABILITY.md) |
| UI 可用性验收 | [UI 验收口径](UI-PARITY.md) |
| 页面还原流程 | [UI 还原流程](UI-RESTORE.md) |
| 公共 UI 组件（统一顶栏、设置行控件与度量常量） | `entry/src/main/ets/components/TopBar.ets`、`components/settings/`、`components/UiTokens.ets` |
| 本地前端组件清单（`components/` 与设计令牌，本地↔上游等价物，写页面前先查） | [前端组件清单](parity/COMPONENT-CATALOG-UI.md) |
| 本地后端清单（`data/` `reader/` `bookSource/` `lib/` 四子域与按功能索引） | [后端清单](parity/COMPONENT-CATALOG-DATA.md) |
| 构建和验证记录 | [构建说明](BUILDING.md)、[验证记录](VALIDATION.md) |
| 模拟器启停 / 探活 / 截图（含密度掉档排查） | [模拟器使用说明](EMULATOR.md)、`scripts/emu.sh` |
| 核对脚本（七表计数、竖线体检、Markdown 结构体检、链接体检、锚点校验、证据包 lint、临时改造残留、上游接触面） | `scripts/parity-rows.py`、`scripts/parity-pipes.py`、`scripts/md-check.py`、`scripts/doc-links.py`、`scripts/anchor-check.py`、`scripts/evidence-lint.py`、`scripts/debug-leftover-check.py`、`scripts/upstream-surface.sh`（说明见 [盘点规约](PARITY-RULES.md) 第六节） |
| 阅读配置盘点辅助脚本 | `scripts/reader-config-annotate.py`、`scripts/reader-config-diff.py`、`scripts/reader-config-pending.py` |
| 构建与设备脚本 | `scripts/build-hap.sh`、`scripts/emu.sh` |
| Hypium / UI 自动化测试 | [测试目标与运行说明](HYPIUM-UI-TEST.md) |
| 资源许可与来源 | [资源许可清单](RESOURCE-LICENSES.md)、[来源哈希表](RESOURCE-SOURCES-SHA256-2026-10-26.csv) |
| 资源公开范围 | [素材说明](ASSETS.md) |
| 术语 | [术语表](GLOSSARY.md) |
| 发行边界 | [开源与发行](RELEASE.md) |
| 在线书源的法律与合规边界（功能性质、许可合规、陈述一致性） | [在线书源合规](LEGAL-ONLINE-SOURCE.md) |

本仓库是 HarmonyOS 工程的公开源码基线。功能队列表示优先级，不代表所有页面、数据格式或设备组合均已完成验收。
