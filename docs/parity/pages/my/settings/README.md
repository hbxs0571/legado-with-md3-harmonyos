# 设置

层级：我的 → 设置

入口：我的页「设置」行

本目录收录与「设置」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`property-diff-settings.md`](property-diff-settings.md) | 设置页 —— 逐属性对照表 |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`appearance/`](appearance/) | 外观 |
| [`backup/`](backup/) | 备份与恢复 |
| [`cover/`](cover/) | 封面设置 |
| [`download-cache/`](download-cache/) | 下载与缓存 |
| [`read-aloud/`](read-aloud/) | 朗读设置 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
