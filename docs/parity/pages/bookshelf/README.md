# 书架

层级：一级 Tab

入口：底部导航「书架」

本目录收录与「书架」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`action-diff-backend.md`](action-diff-backend.md) | 后端动作台账 |
| [`bookshelf-evidence-prompt.md`](bookshelf-evidence-prompt.md) | 【取证任务】书架对照表 211 行未接：材料清单 |
| [`bookshelf-layout-acceptance.md`](bookshelf-layout-acceptance.md) | 书架布局（bookshelfLayout）40 行「要接」验收 |
| [`bookshelf-ui-impl-prompt.md`](bookshelf-ui-impl-prompt.md) | 书架（Bookshelf）系列 UI 实现任务书 —— 逐属性对照 + 分批落地 |
| [`property-diff-card.md`](property-diff-card.md) | 书籍卡片页 · 逐属性对照表 |
| [`property-diff-shelf.md`](property-diff-shelf.md) | 书架主页面 · 逐属性对照表 |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`book-info/`](book-info/) | 书籍详情 |
| [`bookshelf-manage/`](bookshelf-manage/) | 书架管理 |
| [`group-manage/`](group-manage/) | 分组管理 |
| [`reader/`](reader/) | 阅读器 |
| [`search/`](search/) | 搜索 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
