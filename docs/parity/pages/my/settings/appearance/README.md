# 外观

层级：我的 → 设置 → 外观

入口：设置页「外观」行

本目录收录与「外观」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`appearance-impl-prompt.md`](appearance-impl-prompt.md) | 外观页与外观体系实现任务书 |
| [`property-diff-appearance.md`](property-diff-appearance.md) | 外观页前后端对照表（五节模板：前端 222 行 + 后端 21 行） |
| [`icon-evidence.md`](icon-evidence.md) | 图标（Icon）语义层 —— 取证文件 |
| [`icon-impl-prompt.md`](icon-impl-prompt.md) | 图标（Icon）语义层 —— 实现提示词 |
| [`motion-evidence.md`](motion-evidence.md) | 动效（Motion）全链路取证材料清单 |
| [`motion-impl-prompt.md`](motion-impl-prompt.md) | 动效（Motion）实现任务书：5 批 |
| [`theme-shape-panel-evidence.md`](theme-shape-panel-evidence.md) | 形状与面板（Shape & Panel）全链路取证材料清单 |
| [`theme-shape-panel-impl-prompt.md`](theme-shape-panel-impl-prompt.md) | 形状与面板 · 实现提示词（Sh 判断 → 实现批 1–4） |
| [`typography-evidence.md`](typography-evidence.md) | 排版（Typography）全链路材料清单 |
| [`typography-implementation-prompt.md`](typography-implementation-prompt.md) | 排版（Typography）语义层 —— 实现提示词 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
