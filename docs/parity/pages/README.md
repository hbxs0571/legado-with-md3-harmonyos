# 页面级对照表中心

本目录按 **5 个一级 Tab** 组织页面级文档：**首页 / 书架 / 发现 / 订阅 / 我的**。

所有 `property-diff-*.md` 统一按 [`../CATALOG-TEMPLATE.md`](../CATALOG-TEMPLATE.md) 的五节结构编写：〇读法 / 一基线 / 二前端对照 / 三后端对照 / 四汇总 / 五来源材料；每行固定六列（`#` / 属性 / 上游 / 本地 / 形态 / 结论）。

- 一级界面（底部导航 Tab）的文档放在 `<tab>/` 根目录。
- 二级界面（从一级界面点一次进入）放在对应一级目录下的子目录。
- 三级界面（点两次进入）放在二级目录下的子目录，依此类推。

## 目录一览

| 层级 | 目录 | 页面 |
| --- | --- | --- |
| 一级 | [`home/`](home/) | 首页 |
| 一级 | [`bookshelf/`](bookshelf/) | 书架 |
| 二级 | [`bookshelf/bookshelf-manage/`](bookshelf/bookshelf-manage/) | 书架管理 |
| 二级 | [`bookshelf/group-manage/`](bookshelf/group-manage/) | 分组管理 |
| 二级 | [`bookshelf/book-info/`](bookshelf/book-info/) | 书籍详情 |
| 三级 | [`bookshelf/book-info/edit/`](bookshelf/book-info/edit/) | 书籍信息编辑 |
| 二级 | [`bookshelf/reader/`](bookshelf/reader/) | 阅读器 |
| 三级 | [`bookshelf/reader/reader-settings/`](bookshelf/reader/reader-settings/) | 阅读设置 |
| 二级 | [`bookshelf/search/`](bookshelf/search/) | 搜索 |
| 一级 | [`explore/`](explore/) | 发现 |
| 二级 | [`explore/explore-show/`](explore/explore-show/) | 发现结果页 |
| 一级 | [`rss/`](rss/) | 订阅 |
| 一级 | [`my/`](my/) | 我的 |
| 二级 | [`my/settings/`](my/settings/) | 设置 |
| 三级 | [`my/settings/appearance/`](my/settings/appearance/) | 外观 |
| 三级 | [`my/settings/backup/`](my/settings/backup/) | 备份与恢复 |
| 三级 | [`my/settings/download-cache/`](my/settings/download-cache/) | 下载与缓存 |
| 三级 | [`my/settings/cover/`](my/settings/cover/) | 封面设置 |
| 三级 | [`my/settings/read-aloud/`](my/settings/read-aloud/) | 朗读设置 |
| 二级 | [`my/book-source/`](my/book-source/) | 书源管理 |
| 三级 | [`my/book-source/edit/`](my/book-source/edit/) | 书源编辑 |
| 三级 | [`my/book-source/debug/`](my/book-source/debug/) | 书源调试 |
| 三级 | [`my/book-source/login/`](my/book-source/login/) | 书源登录 |
| 二级 | [`my/read-record/`](my/read-record/) | 阅读记录 |

合计 69 份页面级文档（2026-12-02 快照）：书架 24 / 我的 44 / 发现 1 / 首页 0 / 订阅 0。另有 25 个目录 `README.md` 负责登记，不计入份数。

本目录根部还平铺 1 份**全局文档** [`property-diff-architecture.md`](property-diff-architecture.md)：它对照的是两套工程的骨架（导航 / 状态归属 / 契约 / 主题下发 / 数据层 / 领域构件 / 异步 / 网络 / 日志 / 目录），不属于任何一级 Tab，因此不放进 `<tab>/` 子目录，也不计入上面 69 份。

## 与 `docs/parity/` 七张能力台账的关系

七张能力台账（`BOOKSHELF.md`、`READER-CONFIG.md`、`TXT-READER.md`、`ZIP-BOOKMARK.md`、`ZIP-BOOKSHELF-LAYOUT.md`、`ZIP-COVER.md`、`ZIP-THEME.md`）按**上游功能块**组织，一行一条能力，跨多个页面，**不按页面切分**，因此留在上一级目录不动；`scripts/parity-rows.py` 只扫描 `docs/parity/*.md` 一级文件，本子目录不影响盘面核算。

查页面差异看本目录；查某条能力在全仓的接入状态看七张台账。

## 文件命名

| 前缀 / 后缀 | 含义 |
| --- | --- |
| `property-diff-*.md` | 前后端对照表：固定五节、六列，格式见 [`../CATALOG-TEMPLATE.md`](../CATALOG-TEMPLATE.md) |
| `action-diff-*.md` | 按动作（而非属性）逐项对照 |
| `*-evidence*.md` | 取证材料：实读源码得到的证据原文与命令 |
| `*-prompt*.md` | 任务书：取证 / 判断 / 实现任务说明 |
| `*-report*.md` | 实现报告 |
| `information-architecture.md` | 页面信息架构分析 |

## 全局文档（不按页面归属，仍在原位）

| 文件 | 用途 |
| --- | --- |
| `../BOOKSHELF.md` 等七张表 | 能力台账，一行一条能力，全仓盘面口径 |
| `../COMPONENT-CATALOG-UI.md` | 本地前端组件与设计令牌清单 |
| `../COMPONENT-CATALOG-DATA.md` | 本地后端四子域清单 |
| `../UNMIGRATED-TRIAGE.md` | 155 条未接的十二桶分类与逐条落点 |
| `./property-diff-architecture.md` | 前后端架构对照表：19 区 59 行，骨架层面对照，不按页面归属 |
| `../STATUS.md` / `../KEYWORDS.md` | ZIP 兼容总账与对照关键词表 |
| `../../PLATFORM-GAPS.md` | 平台能力缺口清单 |
| `../../BUGS.md` | 已知缺陷表 |

## 不收什么

历史中间稿（`_p*.md` 分片、`.bak`、v1/v2 旧版、过程脚本与截图）不进来；需要时到 `tmp` 里按文件名找。

## 更新纪律

新增页面级文档时，先判断它属于哪个一级 Tab、是几级页面（点几次进入），放进对应层级目录并在该目录 `README.md` 登记；文件名保持 `<类型>-<页面>.md`。移动或改名后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。