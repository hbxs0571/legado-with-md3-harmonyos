# 朗读（ReadAloud）

朗读（TTS）全链路：系统 TTS、云 TTS、HTTP TTS、键盘辅助。

## 文件

| 文件 | 类型 | 说明 |
| --- | --- | --- |
| [`readaloud-evidence.md`](readaloud-evidence.md) | 取证材料 | 朗读（TTS）全链路取证材料（1,112 行） |
| [`readaloud-impl-prompt.md`](readaloud-impl-prompt.md) | 任务书 | 朗读（TTS）实现任务书（902 行） |
| [`cloudtts-impl-prompt.md`](cloudtts-impl-prompt.md) | 任务书 | 云 TTS 实现任务书：引擎、七家 provider、合成器、界面 |
| [`httptts-evidence.md`](httptts-evidence.md) | 取证材料 | httpTTS（在线朗读源与音色）取证材料 |
| [`httptts-impl-prompt.md`](httptts-impl-prompt.md) | 任务书 | httpTTS 数据层与 ZIP 双向读写实现任务书 |
| [`keyboardassists-evidence.md`](keyboardassists-evidence.md) | 取证材料 | 键盘辅助（keyboardAssists）取证材料 |
| [`keyboardassists-impl-prompt.md`](keyboardassists-impl-prompt.md) | 任务书 | 键盘辅助实现任务书 |

## 相关能力台账

全仓状态统计见 `docs/parity/` 下七张表；本页涉及的条目分散在各表的对应功能块，用 `python scripts/parity-rows.py --list` 按关键词查。
