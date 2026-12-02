# 备份与恢复

层级：我的 → 设置 → 备份与恢复

入口：设置页「备份与恢复」行

本目录收录与「备份与恢复」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`backup-func-audit.md`](backup-func-audit.md) | 备份与恢复功能盘查清单 |
| [`backup-impl-prompt.md`](backup-impl-prompt.md) | 备份与恢复页 · 界面与功能完整实现 |
| [`property-diff-backup.md`](property-diff-backup.md) | 备份与恢复页 —— 逐属性对照表 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
