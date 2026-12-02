# 阅读记录

层级：我的 → 阅读记录

入口：我的页「阅读记录」行

本目录收录与「阅读记录」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`property-diff-readrecord.md`](property-diff-readrecord.md) | 阅读记录页 · 逐属性对照表 |
| [`readrecord-evidence-r1.md`](readrecord-evidence-r1.md) | readRecord 实现任务 · 证据包 r1 |
| [`readrecord-evidence.md`](readrecord-evidence.md) | 阅读记录（Read Record）全链路取证材料清单 |
| [`readrecord-impl-prompt.md`](readrecord-impl-prompt.md) | 【实现任务】阅读记录对齐上游（判断段 + 实现） |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
