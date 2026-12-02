# 阅读器

层级：书架 → 阅读器

入口：点书进入阅读

本目录收录与「阅读器」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`evidence-reader-chrome.md`](evidence-reader-chrome.md) | 阅读界面顶栏 / 底栏 / 系统栏避让 / 主界面底部导航 —— 逐条对照 |
| [`layer2-evidence.md`](layer2-evidence.md) | 阅读页「页层」取证材料（上游 ↔ 本地对照） |
| [`layer2-impl-prompt.md`](layer2-impl-prompt.md) | 第二层实现：阅读页「页层」（分四批，一次交付、一次验收） |
| [`reader-algo-evidence.md`](reader-algo-evidence.md) | 阅读域上游算法取证 |
| [`reader-domain-impl-prompt.md`](reader-domain-impl-prompt.md) | 阅读域系列页 · 完整实现提示词 |
| [`reader-domain-ui-parity-prompt.md`](reader-domain-ui-parity-prompt.md) | 【实现任务】阅读域 UI 对齐上游 |
| [`reader-evidence-prompt.md`](reader-evidence-prompt.md) | 【取证任务】阅读器（TXT 阅读 + 阅读配置）材料清单 |
| [`reader-experience-gap-list.md`](reader-experience-gap-list.md) | 阅读体验差距清单（本地阅读器 vs 上游 legado） |

## 子目录

| 目录 | 页面 |
| --- | --- |
| [`reader-settings/`](reader-settings/) | 阅读设置 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
