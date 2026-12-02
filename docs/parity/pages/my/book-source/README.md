# 书源管理

层级：我的 → 书源管理

入口：我的页「书源管理」行

本目录收录与「书源管理」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`booksource-chain-impl-prompt.md`](booksource-chain-impl-prompt.md) | 书源链路：目录落库 + 正文续页替换 + 阅读页菜单接线的实现说明书 |
| [`booksource-evidence.md`](booksource-evidence.md) | 在线书源（Book Source）全链路取证材料清单 |
| [`booksource-impl-prompt.md`](booksource-impl-prompt.md) | 在线书源（Book Source）：实现提示词 |
| [`booksource-plan.md`](booksource-plan.md) | 在线书源实施计划（P0–P11）· 全部完成（P11 收尾） |
| [`booksource-ui-impl-prompt.md`](booksource-ui-impl-prompt.md) | 书源一族 UI 还原 —— 实现任务书（四批） |
| [`booksource-ui-impl-report.md`](booksource-ui-impl-report.md) | 书源一族 UI 还原实现报告 |
| [`property-diff-list.md`](property-diff-list.md) | 书源页 · 逐属性对照表（排查产物，未改任何代码） |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`debug/`](debug/) | 书源调试 |
| [`edit/`](edit/) | 书源编辑 |
| [`login/`](login/) | 书源登录 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
