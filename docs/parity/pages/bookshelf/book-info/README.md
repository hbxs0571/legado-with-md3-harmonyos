# 书籍详情

层级：书架 → 书籍详情

入口：点书籍进入详情

本目录收录与「书籍详情」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`bookinfo-ui-parity-prompt.md`](bookinfo-ui-parity-prompt.md) | 【实现任务】书籍详情页与全局菜单、开关、边缘到边缘还原上游 |
| [`evidence-bookinfo.md`](evidence-bookinfo.md) | 详情页与书籍信息编辑页：本地 ArkTS vs 上游 Kotlin 逐条对照 |
| [`property-diff-bookinfo.md`](property-diff-bookinfo.md) | 书籍详情页 · 逐属性对照表 |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`edit/`](edit/) | 书籍信息编辑 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
