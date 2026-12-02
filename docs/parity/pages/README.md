# 页面级对照表中心

本目录按**一级界面**收拢页面级逐属性对照表，以及与之配套的取证材料、实现任务书和实现报告。

## 与 `docs/parity/` 七张能力台账的关系

七张能力台账（`BOOKSHELF.md`、`READER-CONFIG.md`、`TXT-READER.md`、`ZIP-BOOKMARK.md`、`ZIP-BOOKSHELF-LAYOUT.md`、`ZIP-COVER.md`、`ZIP-THEME.md`）按**上游功能块**组织，一行一条能力，跨多个页面，**不按页面切分**，因此留在上一级目录不动；`scripts/parity-rows.py` 只扫描 `docs/parity/*.md` 一级文件，本子目录不影响盘面核算。

查页面差异看本目录；查某条能力在全仓的接入状态看七张台账。

## 目录

| 一级界面 | 目录 | 文件数 | 核心对照表 |
| --- | --- | --- | --- |
| 书架 | [`bookshelf/`](bookshelf/) | 9 | `property-diff-shelf.md` / `property-diff-card.md` / `property-diff-group.md` |
| 书籍详情 | [`bookinfo/`](bookinfo/) | 4 | `property-diff-bookinfo.md` / `property-diff-bookinfoedit.md` |
| 阅读 | [`reader/`](reader/) | 9 | 无独立逐属性表（差异分散在七表与取证材料里） |
| 搜索 | [`search/`](search/) | 2 | `property-diff-search.md` |
| 我的 | [`profile/`](profile/) | 2 | `property-diff-profile.md` |
| 阅读记录 | [`readrecord/`](readrecord/) | 4 | `property-diff-readrecord.md` |
| 书源 | [`booksource/`](booksource/) | 10 | `property-diff-list.md` / `edit` / `debug` / `login` |
| 设置 | [`settings/`](settings/) | 15 | `property-diff-settings.md` / `backup` / `downloadcache` |
| 朗读 | [`readaloud/`](readaloud/) | 7 | 无独立逐属性表（差异在取证材料里） |
| 封面 | [`cover/`](cover/) | 3 | 无独立逐属性表（差异在取证材料里） |

合计 10 个页面目录、65 份文件（2026-12-02 快照）。

## 文件命名

| 前缀 / 后缀 | 含义 |
| --- | --- |
| `property-diff-*.md` | 逐属性对照表：属性 / 上游（行号 + 原文）/ 本地（行号 + 原文）/ 结论 |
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
| `../STATUS.md` / `../KEYWORDS.md` | ZIP 兼容总账与对照关键词表 |
| `../../PLATFORM-GAPS.md` | 平台能力缺口清单 |
| `../../BUGS.md` | 已知缺陷表 |

## 不收什么

历史中间稿（`_p*.md` 分片、`.bak`、v1/v2 旧版、过程脚本与截图）不进来；需要时到 `tmp` 里按文件名找。

## 更新纪律

新增页面级对照表时，放进对应页面目录并在本表登记；文件名保持 `<类型>-<页面>.md`。移动或改名后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
