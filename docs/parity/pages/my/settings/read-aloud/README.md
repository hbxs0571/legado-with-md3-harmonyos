# 朗读设置

层级：我的 → 设置 → 朗读设置

入口：设置页「朗读设置」行

本目录收录与「朗读设置」相关的逐属性对照表、取证材料、实现任务书与报告。

## 文件

| 文件 | 说明 |
| --- | --- |
| [`property-diff-readaloud.md`](property-diff-readaloud.md) | 朗读设置页前后端逐属性对照（五节模板；前端 106 行 + 后端 99 行 = 205 行） |
| [`cloudtts-impl-prompt.md`](cloudtts-impl-prompt.md) | 云 TTS（Cloud TTS）实现任务书 —— 引擎、七家 provider、合成器、界面 |
| [`httptts-evidence.md`](httptts-evidence.md) | httpTTS（在线朗读源与音色）取证材料清单 |
| [`httptts-impl-prompt.md`](httptts-impl-prompt.md) | 【实现任务】httpTTS（在线朗读源与音色）数据层与 ZIP 双向读写 |
| [`keyboardassists-evidence.md`](keyboardassists-evidence.md) | keyboardAssists（键盘辅助）取证材料清单 |
| [`keyboardassists-impl-prompt.md`](keyboardassists-impl-prompt.md) | 【实现任务】键盘辅助（keyboardAssists）：6 行表行落盘 + 两项开关实测 |
| [`readaloud-evidence.md`](readaloud-evidence.md) | 朗读（TTS）全链路材料清单 |
| [`readaloud-impl-prompt.md`](readaloud-impl-prompt.md) | 朗读（TTS）实现任务书 |

## 约定

- 文件名保持 `<类型>-<页面>.md`：`property-diff-*` 逐属性对照、`*-evidence*` 取证、`*-prompt*` 任务书、`*-report*` 报告。
- 新增或移动文件后跑 `python scripts/md-check.py` 与 `python scripts/parity-pipes.py`。
