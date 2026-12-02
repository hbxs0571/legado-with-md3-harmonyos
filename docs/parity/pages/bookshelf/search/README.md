# 搜索

层级：书架 → 搜索

入口：书架右上角搜索

本目录收录与「搜索」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`evidence-search.md`](evidence-search.md) | 正文搜索页逐条对照（本地 ArkTS vs 上游 Android Kotlin） |
| [`property-diff-search.md`](property-diff-search.md) | 搜索页 · 逐属性对照表 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
