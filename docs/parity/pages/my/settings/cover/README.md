# 封面设置

层级：我的 → 设置 → 封面设置

入口：设置页「封面设置」行

本目录收录与「封面设置」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`cover-evidence.md`](cover-evidence.md) | 封面设置（coverConfig）全盘取证 |
| [`cover-impl-evidence.md`](cover-impl-evidence.md) | 封面设置 r334 收尾逐条验 · 材料包 |
| [`cover-impl-prompt.md`](cover-impl-prompt.md) | 【实现任务】封面设置（coverConfig）36 行「未接」落地 |
| [`property-diff-cover.md`](property-diff-cover.md) | 封面设置页前后端对照表（五节模板：前端 63 行 + 后端 53 行） |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
