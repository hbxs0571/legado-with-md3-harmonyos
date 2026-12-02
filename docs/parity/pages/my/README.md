# 我的

层级：一级 Tab

入口：底部导航「我的」

本目录收录与「我的」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`information-architecture.md`](information-architecture.md) | 「我的」页 · 信息架构 |
| [`property-diff-profile.md`](property-diff-profile.md) | 「我的」页 · 逐属性对照表 |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`book-source/`](book-source/) | 书源管理 |
| [`read-record/`](read-record/) | 阅读记录 |
| [`settings/`](settings/) | 设置 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
