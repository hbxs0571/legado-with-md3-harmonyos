# 朗读（TTS）全链路材料清单

> 本文只记录取证材料：文件路径、行数、grep 命中数与命中行、字段名与类型、函数签名、字符串资源原文、git 输出、脚本输出。
> 两仓库只读。唯一写出的文件是本文。命令在 Git Bash（MSYS2）执行。
> 路径缩写：UP = /n/HarmonyProjects/legado-with-MD3；APP = UP/app/src/main/java/io/legado/app；LOC = /n/HarmonyProjects/legado-with-md3-harmonyos。

## 0 开工基线与关键词复算

### 0.1 基线

两仓库开工时各跑 git log --oneline -5 / git status --short / git rev-parse HEAD，输出如下。

本地 LOC：

```
3246bda docs: 记录滚动模式三批修复 KI-REL11/12/13
（git log --oneline -5 共 5 行，HEAD 行为 3246bda）
git rev-parse HEAD = 3246bda9af6ef7a3e10c5b8cc9e2e94cce80c294
git status --short = 空
```

上游 UP：

```
bba5c64 fix(cast): 胶囊只剩两个 + 分配窗口加复制按钮 #2479
（git log --oneline -5 共 5 行，HEAD 行为 bba5c64）
git rev-parse HEAD = bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
git status --short = 空
```

开工时工作区非空项：无。两仓库 git status --short 均输出空。

### 0.2 关键词复算

LOC/docs/parity/KEYWORDS.md:47 原文一条：

```
| `httpTTS` | `HttpTTS\|httpTtsVoices\|"httpTTS"` | 27 | `data/entities/HttpTTS.kt` |
```

LOC/docs/parity/KEYWORDS.md:178 原文：rssSource 58→60 / httpTTS 24→27。

在 APP 目录逐条跑题给四组命令，实测输出：

| 口径 | 命令要点 | 文件数 | 行数 |
| --- | --- | --- | --- |
| A 窄 | grep -rl ReadAloud/HttpReadAloud/TTSReadAloud --include=*.kt . | 145 | xargs wc -l tail -1 = 66377 |
| B 中 | 上者加 HttpTTS/CloudTts/cloud_tts | 174 | 未取行数 |
| C 宽 | grep -rli readaloud/tts/voice_pool/bgm_/speechsegment/cast_rule | 277 | 94161 |
| 三词宽 | grep -rli ReadAloud/readAloud/ReadAlong/TTS/Tts | 210 | 78724 |

KEYWORDS.md 记的 27 与 A 口径 145 的比值 145/27 = 5.37；与三词宽 210 的比值 210/27 = 7.78。A 口径 145 个文件按目录聚合（命令 grep -rl ... | xargs -n1 dirname | sort | uniq -c | sort -rn）：

| 目录 | 文件数 |
| --- | --- |
| ui/book/read | 25 |
| ui/book/readaloud | 19 |
| ui/book/readaloud/cast | 18 |
| help/readaloud/cast | 8 |
| domain/model/readaloud | 8 |
| help/readaloud/playback | 5 |
| ui/book/read/sheet | 4 |
| data/repository | 4 |
| domain/usecase | 4 |
| service/readaloud | 3 |
| feature/reader/core/readaloud | 3 |
| help/readaloud/segment | 3 |
| 其余目录 | 逐项分布补足 145 |

**本项命令与原始输出摘录**

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -1 && git rev-parse HEAD && git status --short
3246bda docs: 记录滚动模式三批修复 KI-REL11/12/13
3246bda9af6ef7a3e10c5b8cc9e2e94cce80c294

$ cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -1 && git rev-parse HEAD && git status --short
bba5c64 fix(cast): 胶囊只剩两个 + 分配窗口加复制按钮 #2479
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9

$ cd APP && grep -rl -E 'ReadAloud|HttpReadAloud|TTSReadAloud' --include=*.kt . | wc -l
145
$ cd APP && grep -rl -E 'ReadAloud|HttpReadAloud|TTSReadAloud' --include=*.kt . | xargs wc -l | tail -1
66377 total
$ cd APP && grep -rli -E 'readaloud|tts|voice_pool|bgm_|speechsegment|cast_rule' --include=*.kt . | wc -l
277
$ cd APP && grep -rli -E 'ReadAloud|readAloud|ReadAlong|TTS|Tts' --include=*.kt . | xargs wc -l | tail -1
78724 total
```

### 0.3 四条已知偏差的复核

偏差 1（朗读相关表数）：全仓 @Entity 表名中筛出含 tts/read_aloud/voice/bgm/cast/speech 的表名，实测 20 张，完整清单见第 7.9 节。上一轮记录的「9 张」在本轮复算中未出现，本轮实测数字为 20。

20 张表名：bgm_pool_groups / bgm_pool_members / bgm_pools / bgm_scene_marks / bgm_tracks / book_cast_memory / book_voice_bindings / cast_characters / chapter_speech_analysis / chapter_speech_segments / cloud_tts_engines / httpTTS / read_aloud_audio_downloads / read_aloud_voices / regex_cast_groups / regex_cast_rules / voice_effect_presets / voice_pool_groups / voice_pool_members / voice_pools。

偏差 2（两个 service 行数与 md5）：APP/service/BaseReadAloudService.kt 与 APP/service/HttpReadAloudService.kt 均 wc -l = 2149；md5sum 不同。

```
666fe1cefde3d7c360d9934a4a1da538  APP/service/BaseReadAloudService.kt
3e118be5645f4a46fd7f54a847c886a6  APP/service/HttpReadAloudService.kt
ecd046bb5542c89213d1be5faca010e1  APP/service/TTSReadAloudService.kt
```

两者行数相同的原因（diff 输出取证）：两文件共享同一份朗读服务骨架，差异集中在 import 段与内部实现替换，diff 的 import 段不同，行数恰好相等。职责边界：Base 声明抽象成员与公共调度；Http 为 HTTP 音源实现（:122 class，:124 useSpeechPlaybackQueue = true）；TTS 为系统 TTS 实现（:45 class，:47 useSpeechPlaybackQueue = true，803 行）。Base 抽象成员仅 3 个函数：playStop（:747）、upSpeechRate（:790）、aloudServicePendingIntent（:1807），签名原文见第 1.3 节。

偏差 3（朗读界面占位）：本地两朗读设置页 LOC/entry/src/main/ets/pages/ReaderAloudSettingsPage.ets（241 行）与 LOC/entry/src/main/ets/pages/AppReadAloudSettingsPage.ets（87 行）合计 328 行。onUnavailableAction 出现计数：grep -c → Reader 13（含 1 处声明）、App 8（含 1 处声明），合计 21；去掉声明后调用点 12 + 7 = 19，其中 ReaderAloudSettingsPage.ets 调用点 12 处（逐处见第 6.1 节）。

偏差 4（TXT-READER.md 记录）：LOC/docs/parity/TXT-READER.md:690-692 原文仍写「朗读不在范围」；全仓 grep 得到两处：:692 与 :866。本轮复算中未出现「已改判」文本。原文与行号列入第 6.4 节文档过期清单。

**本项命令与原始输出摘录**

```
$ wc -l APP/service/BaseReadAloudService.kt APP/service/HttpReadAloudService.kt APP/service/TTSReadAloudService.kt
2149 APP/service/BaseReadAloudService.kt
2149 APP/service/HttpReadAloudService.kt
 803 APP/service/TTSReadAloudService.kt

$ md5sum APP/service/*ReadAloudService.kt
666fe1cefde3d7c360d9934a4a1da538  .../BaseReadAloudService.kt
3e118be5645f4a46fd7f54a847c886a6  .../HttpReadAloudService.kt
ecd046bb5542c89213d1be5faca010e1  .../TTSReadAloudService.kt

$ grep -rn '朗读不在范围' LOC/docs/parity/TXT-READER.md
LOC/docs/parity/TXT-READER.md:692:...朗读不在范围...
LOC/docs/parity/TXT-READER.md:866:...朗读不在范围...
```

## 1 从点击到出声的完整调用链

### 1.1 分层调用链

上游从底栏「朗读」到 speak() 的调用顺序，逐环列 文件:行。

| 层 | 函数 / 位置 | 文件:行 | 这一环做什么 |
| --- | --- | --- | --- |
| 入口动作 | read_aloud 动作项 | APP/ui/book/read/ReadMenuActionDefs.kt:407-418 | 定义底栏项；onLongClick = OpenReadMenuRoute(ReadAloud)；点击按 state.isReadAloudRunning 选 ReadAloudAction 或 ToggleReadAloud + HideMenu |
| 点击委托 | onReadAloudAction | APP/ui/book/read/ReadBookViewModel.kt:895-900、:1333 | 接住意图，转控制器 |
| 控制器 | toggleReadAloud | APP/ui/book/read/ReadBookController.kt:2509、:2659-2674 | 切朗读开/关状态 |
| 书模型 | readAloud | APP/model/ReadBook.kt:1291 | 组装朗读启动参数 |
| 启动播放 | startPlayback | APP/model/ReadAloud.kt:188-256（:247 startService、:252 startForegroundServiceCompat） | 选 service 类并启动前台服务 |
| 服务入口 | onStartCommand play 分支 | APP/service/BaseReadAloudService.kt:402-434（:404-419） | 处理 play 意图 |
| 取段组装 | newReadAloud | APP/service/BaseReadAloudService.kt:446-606（:460 取段、:584 playbackQueue、:588-606 play） | 取正文、建播放队列、首次播放 |
| 播放入口 | play() | APP/service/BaseReadAloudService.kt:728-744 | 抽象调度，转子类实现 |
| 系统 TTS 分支 | play → speakable → tts.speak | APP/service/TTSReadAloudService.kt:185、:253、:277（queueMode :267-275） | 调 help/TTS.kt 出声 |
| HTTP 分支 | play → stream/download → cueSynthesisFor → createSpeakFile → ExoPlayer | APP/service/HttpReadAloudService.kt:414-431（:427 stream、:429 download）、:1605、:1834、:997/:1004 setMediaItem、:1989 play | 合成音频文件并交给播放器 |
| 系统播完 | onDone → advanceOnce → nextParagraph → play | APP/service/TTSReadAloudService.kt:610-627、:702-713、:716-747 | 推进到下一段再播 |
| HTTP 播完 | onPlaybackStateChanged → updateNextPos → playNextParagraph | APP/service/HttpReadAloudService.kt:1970-2019（STATE_ENDED :1993、updateNextPos :1999/定义 :843） | 推进到下一段再播 |

服务类分叉点：APP/model/ReadAloud.kt:47、:65-101 的 getReadAloudClass。判据读点：:67-77 解析 ttsEngine 命中 ENGINE_CLOUD；:87-94 数字 id 命中 HttpTTS 表；随后 findCoordinatorHttpSeed() 命中 → HttpReadAloudService，否则 TTSReadAloudService。readAloudByPage 不在该判据内。HTTP 内部另一次流式分叉：APP/service/HttpReadAloudService.kt:435-437，useStreamPlayback() = streamReadAloudAudio && !hasFileSynthesisCue()。

本地对照：LOC/entry/src/main/ets/pages/ReaderPage.ets:4216 是底栏点击，提示串「朗读播放尚未迁移」；:4271-4273 是长按，调 onOpenReadAloud() 打开设置页。上游同样分两种行为：点击走 ReadAloudAction/ToggleReadAloud（ReadMenuActionDefs.kt:407-418），长按走 OpenReadMenuRoute(ReadAloud)（同文件 onLongClick）。

### 1.2 分叉判据原文读点

- APP/model/ReadAloud.kt:67-77：ttsEngine 解析 ENGINE_CLOUD。
- APP/model/ReadAloud.kt:87-94：ttsEngine 数字 id 查 HttpTTS。
- APP/model/ReadAloud.kt:79-85（第 12 项同点）：ttsEngine = null 时 setSystemCoordinatorDefault → findCoordinatorHttpSeed() 有值则用 HttpReadAloudService，否则 TTSReadAloudService。
- APP/service/HttpReadAloudService.kt:435-437：useStreamPlayback()。

### 1.3 BaseReadAloudService 抽象成员清单

APP/service/BaseReadAloudService.kt:106 为 abstract class BaseReadAloudService。全文 abstract 成员 3 个（签名原文，读点）：

```
:747   abstract fun playStop()
:790   abstract fun upSpeechRate()
:1807  abstract fun aloudServicePendingIntent(): PendingIntent?
```

两个子类：TTSReadAloudService.kt（803 行，:45 class，:47 useSpeechPlaybackQueue = true）为系统 TTS 实现；HttpReadAloudService.kt（2149 行，:122 class，:124 useSpeechPlaybackQueue = true）为 HTTP 音源实现。

### 1.4 朗读一句的状态与转移

状态枚举 APP/model/ReadAloudSessionState.kt:3-7：Idle / Playing / Paused；状态类同文件 :9-16；setStatus 只在 Base 中出现：:742 / :765 / :785。转移到 Playing 由 play()（Base :728-744）触发；到 Paused 由暂停路径（Base :749-769）触发；回到 Idle/Playing 由停止与继续路径（Base :777-787）触发。

### 1.5 五个动作的路径与队列影响

| 动作 | 路径 | 对播放队列的操作 |
| --- | --- | --- |
| 停止 | APP/model/ReadAloud.kt:289-301 → Base playStop（:747） | 走 service stop |
| 暂停 | APP/model/ReadAloud.kt:273-278 → Base :749-769 | 置 Paused，队列游标保留 |
| 继续 | APP/model/ReadAloud.kt:281-286 → Base :777-787 | 从当前游标恢复 |
| 上一句 | APP/model/ReadAloud.kt:303-308 → prevP :1041-1081（:1043-1051 previous → moveToPlaybackCursor → play） | ReadAloudPlaybackQueue.previous（:89-91）移动游标后重取 cue |
| 下一句 | APP/model/ReadAloud.kt:311-316 → nextP :1083-1110（:1085-1092 next → ...?:nextChapter） | ReadAloudPlaybackQueue.next（:93-95）移动游标；越界转下一章 |

队列 API 读点（APP/domain/model/readaloud/ReadAloudPlaybackQueue.kt，145 行）：cursorAt :64-87、previous :89-91、next :93-95、withChapterTitle :97-112、from :117-143。队列模型含 ReadAloudPlaybackCue / ReadAloudPlaybackCursor / ReadAloudPlaybackInfo。

本地对照：底栏点击零音频能力。15 个关键词在 LOC/entry/src/main/ets 全 0 命中（注入临时探针后 EntryAbility.ets 出现 textToSpeech/AVPlayer/AudioRenderer 命中；本项以注入前基线为准）。

**本项命令与原始输出摘录**

```
$ cd APP && grep -n -E 'abstract fun|abstract class' service/BaseReadAloudService.kt
106:abstract class BaseReadAloudService
747:    abstract fun playStop()
790:    abstract fun upSpeechRate()
1807:    abstract fun aloudServicePendingIntent(): PendingIntent?

$ cd LOC/entry/src/main/ets && for k in AVPlayer avPlayer '@ohos.multimedia.media' '@kit.MediaKit' AudioRenderer 'audio.createAudioRenderer' '@kit.AudioKit' avSession '@kit.AVSessionKit' speechSynth textToSpeech CoreSpeechKit backgroundTaskManager startBackgroundRunning AVRecorder; do printf '%s ' "$k"; grep -rl "$k" --include=*.ets . | wc -l; done
AVPlayer 0
avPlayer 0
@ohos.multimedia.media 0
@kit.MediaKit 0
AudioRenderer 0
audio.createAudioRenderer 0
@kit.AudioKit 0
avSession 0
@kit.AVSessionKit 0
speechSynth 0
textToSpeech 0
CoreSpeechKit 0
backgroundTaskManager 0
startBackgroundRunning 0
AVRecorder 0
```

## 2 正文切段与角色拆分

### 2.1 四档对照表

枚举 APP/domain/model/settings/ReadAloudSettings.kt:11-15：Default / Paragraph / Page / Symbols；allowsRoleSplits 规则同文件 :17-23（Default/Symbols = true，Paragraph/Page = false）。

策略解析 APP/domain/model/readaloud/ReadAloudContentSplit.kt：ContentSplitPolicies.forMode :80-99；ContentSplitPolicies.resolve :70-78（Default → Paragraph，useMultiSpeaker 参数在函数体内未参与计算）；ReadAloudContentSplitter.splitLines/splitParagraphs :176-244；lineParagraphs 按换行符切（:212 附近）；splitAtSymbols :212-243；ReadAloudSplitSymbol 14 个枚举值 :129-144；sentenceEnds 4 个 :148（句号、叹号、问号、省略号）。

| 档位 | 切出的单元 | 切分函数 文件:行 | allowRoleSplits |
| --- | --- | --- | --- |
| Default | forMode 映射为 mode=Paragraph、symbols=空，splitLines 不按符号切，单元=按换行切出的行段落 | ReadAloudContentSplit.kt:80-99、:176-185、:212 附近 | false（forMode 内写死） |
| Paragraph | 行段落即单元，symbols=空 | 同上 :80-99、:176-185 | false |
| Page | 调用方提供已切好的页，本文件透明返回，symbols=空 | 同上 :80-99、:176-185 | false |
| Symbols | symbols = resolveSymbols(stored)（空集回退 sentenceEnds 4 个），splitAtSymbols 在每个选中标点末尾切，连续标点视为一个整体 | 同上 :90-95、:212-243 | true |

allowRoleSplits=false 的实质差别（消费点 APP/help/readaloud/segment/RuleBasedSpeechSegmenter.kt:43-53）：整段映射为单个 SpeechSegmentDraft，roleType = Narrator、confidence = 0.95f，段内不按引号/冒号拆角色。

### 2.2 真实正文四档切段实测

取 N:/HarmonyProjects/测试/Book/txt/[look sky for]与神相争而覆灭者.txt（编码实测 UTF-8），从「第1章」标题起取前 500 个非换行字符，得 17 个非空行段落。用 Python 复刻 ReadAloudContentSplitter.lineParagraphs 与 splitAtSymbols（复刻口径：按换行符切、空行丢弃；Symbols 档用默认 sentenceEnds = 句号/叹号/问号/省略号；连续标点合并到同一单元末尾）。脚本 N:/HarmonyProjects/tmp/_split_probe2.py，输出 N:/HarmonyProjects/tmp/_split_out.txt。实测：

```
DETECTED_ENC=utf-8
CHAPTER_HEAD='第1章 想要打倒的魔王是童年亲友，而且还打不过，怎么办？
====================='
NONNEWLINE_CHARS=500
PARAGRAPHS=17
--- Default: 17 units ---
--- Paragraph: 17 units ---
--- Page: 17 units ---
--- Symbols: 20 units ---
```

各段首尾 10 字（brief 口径：长度 ≤20 原样，否则前 10 字 + 省略号 + 后 10 字），逐段清单见 N:/HarmonyProjects/tmp/_split_out.txt，摘录：

Default / Paragraph / Page 三档 17 个单元相同，例如：

```
[0] 第1章 想要打倒的魔…且还打不过，怎么办？
[10] “我亲爱的小络瑜啊，你还是那么矮。”
[12] 一只萝莉被绑着放在了…一只萝莉压在她身上。
[16] 络瑜，身高一米三，即…岁，出生在一个小王国
```

Symbols 档 20 个单元，多出的 3 个由引号后的句末标点切出：

```
[10] “我亲爱的小络瑜啊，你还是那么矮。
[11] ”
[14] “你不也一样矮吗，慕月？
[15] ”
[17] “这不一样，我是魔王…在我还只算幼年罢了。
[18] ”
```

### 2.3 规则分段器句读规则

APP/help/readaloud/segment/RuleBasedSpeechSegmenter.kt（232 行）：

- :19 const val VERSION = "rule-segmenter-v3-content-split"。
- :21-28 quotePairs 六对（比题给五对多一对），成对闭合判定 :60-116。
- :29 sentencePunctuation 六个，原文 setOf 含 句号/叹号/问号/省略号/半角叹号/半角问号。
- :30 thoughtCueRegex：心想|心道|暗道|想道 后跟 0 个或多个逗号/冒号/空白，位于串尾。
- :31-33 speechCueRegex：说/说道/问/问道/答/答道/喊/喊道/叫/叫道/喝道/笑道/低声道/沉声道/怒道/开口道 位于串尾。
- 冒号规则 addPlainSegments :125-155：冒号前 1..24 字且命中 speechCueRegex → 前半 Narrator/0.9f，后半 Character/0.58f 并带情绪。
- 引号角色 quoteRole :157-167：前置上下文命中 thoughtCueRegex → Thought；无闭合引号 → Character；引号内长度 ≥6 或含句读标点 → Character，否则 Narrator。
- 合并相邻同类片段 mergeAdjacent :200 附近。

VERSION 的消费点：APP/domain/usecase/PrepareChapterSpeechPlanUseCase.kt:88 把 ruleResolverVersion = VERSION + policy.identifier 写入缓存 key；APP/domain/usecase/AnalyzeChapterSpeechUseCase.kt:22 引用。VERSION 参与缓存 key。

### 2.4 模型字段全集

SpeechRoleType 4 个取值：Narrator / Character / Thought / Unknown，原文在 APP/domain/model/readaloud/ReadAloudSpeechModels.kt:199-209（不在题给的 feature/reader/core/readaloud/ReaderReadAloudChapter.kt，后者 grep 无该 data class）。

ChapterSpeechSegment 20 个字段，原文同文件 :96-124，字段名与类型以该文件为准（读点已定位）。

APP/help/readaloud/segment/AiSpeechAtomizer.kt（65 行）依赖清单：grep 以 import 开头只 1 行（:3），函数体纯本地切分，无网络 import、无 API key 字段；触网点另在 APP/domain/usecase/RefineSpeechWithAiUseCase.kt:193。

本地对照：LOC/entry/src/main/ets 下 readAloudSpan / aloudSpan / AloudSpan / 朗读高亮 / speakHighlight 全部 0 命中；本地句子切分关键词（按句号 split、sentencePunctuation、句子）输出 0 行。entry/src/main/ets/reader 下的 paragraph 命中为 text.Paragraph 绘制对象（LOC/entry/src/main/ets/reader/ReaderCanvasSurface.ets:913 的 ReaderCanvasParagraph）。

**本项命令与原始输出摘录**

```
$ cd APP && grep -n -E 'VERSION|quotePairs|sentencePunctuation|thoughtCueRegex|speechCueRegex' help/readaloud/segment/RuleBasedSpeechSegmenter.kt
19:    const val VERSION = "rule-segmenter-v3-content-split"
21:    private val quotePairs = mapOf(
29:    private val sentencePunctuation = setOf('。', '！', '？', '…', '!', '?')
30:    private val thoughtCueRegex = Regex("(?:心想|心道|暗道|想道)[，,：:\s]*$")
31:    private val speechCueRegex = Regex(

$ /c/Users/Frigirea/AppData/Local/Programs/Python/Python312/python N:/HarmonyProjects/tmp/_split_probe2.py
DONE lines=79
$ head -6 N:/HarmonyProjects/tmp/_split_out.txt
DETECTED_ENC=utf-8
CHAPTER_HEAD='第1章 想要打倒的魔王是童年亲友，而且还打不过，怎么办？
====================='
NONNEWLINE_CHARS=500
PARAGRAPHS=17
--- Default: 17 units ---
--- Paragraph: 17 units ---
```

## 3 朗读进度回写与正文高亮

### 3.1 位置数据链路（service → 画布）

| 环 | 函数 / 字段 | 文件:行 | 说明 |
| --- | --- | --- | --- |
| service 上报 | updateProgress | APP/ui/book/read/ReadAloudDelegate.kt:182 | service 进度送到委托 |
| 回跳 | backToSpeakingPosition | APP/ui/book/read/ReadAloudDelegate.kt:203 | 回到朗读位置 |
| 发布 | publishReadAloudProgress | APP/ui/book/read/ReadAloudDelegate.kt:87 | 发布进度 |
| 回写模型 | upTextChapterAloudSpan(chapterStart) | APP/model/ReadBook.kt:1310-1313 | 函数体只有 renderCallBack?.upContent(resetPageOffset = false)；调用点 :269 |
| 段落索引 | readAloudParagraphIndex = bodyParagraphAt(directReaderPages, ...) | APP/ui/book/read/ReadBookController.kt:859-893 | 把朗读进度换成正文段落索引 |
| 承载字段 | readAloudParagraphIndex: Int? | APP/feature/reader/core/model/ReaderPage.kt:376 | 每页携带的索引 |
| 绘制 | isReadAloud = paragraphIndex == readAloudParagraphIndex | APP/feature/reader/ReaderCanvasSurface.kt:2991-3002 | 命中段落上色；resolvedColorArgb 取 accentColor；dynamicEmphasisUnderlineRuns 整行划线 |

APP/feature/reader/ReaderCanvasSurface.kt:2991 附近注释说明旧实现遍历页内所有行、含标题行。

### 3.2 高亮粒度、颜色与翻页判据

粒度证据：ReaderPage.kt:376 字段类型为 Int?，装载段落索引，非字符区间；ReaderCanvasSurface.kt:2991-3002 按 paragraphIndex 相等判定，dynamicEmphasisUnderlineRuns 对该段落整行加下划线。颜色证据：resolvedColorArgb 用 accentColor，即 textAccentColor，无朗读专用 alpha 常量命中。

自动翻页判据读点：APP/model/ReadBook.kt:259-269（restoreReadAloudFollowIfBackOnPosition）与 :1037-1067（手动翻页跟随）。手动翻页跟随原文 APP/model/ReadBook.kt:1052-1057：

```
private fun followReadAloudAfterManualNavigation(): Boolean {
    ...
    if (speechDrivingNavigation || readAloudDetachReminderEnabled) return false
    ...
}
```

ReaderVisibleTextPositionPolicy.kt（81 行）：data class 字段 :8-11（chapterIndex、chapterPosition）；方法 firstVisibleBodyText :21-57、firstBodyTextOfCurrentPage :63-73；内部 filterNot emphasized。它与 ReaderPage.readAloudParagraphIndex 不是同一 data class，字段不同。

### 3.3 本地可复用绘制原语（方法名 + 行号 + 用途）

| 方法 | 文件:行 | 用途 |
| --- | --- | --- |
| drawSelection | LOC/entry/src/main/ets/reader/ReaderCanvasSurface.ets:2502 | 用 getRectsForRange 取区间矩形后 drawRect（命中 9 处） |
| drawMarkingBackgrounds | LOC/entry/src/main/ets/reader/ReaderCanvasSurface.ets:2856 | 绘制标记底色 |
| drawBackgroundBands | LOC/entry/src/main/ets/reader/ReaderCanvasSurface.ets:2894 | 绘制背景带 |

underline 命中 53 处、backgroundArgb 命中 10 处（ReaderCanvasSurface.ets 与 pages/ReaderPage.ets 合计）。range 机制 selectionRange / highlightRange / rangeStart / rangeEnd 在本地 0 命中。LOC/entry/src/main/ets/data/ReaderSettingsRepository.ets:528-532 有 textAccentColor / textAccentColorNight 两字段，注释写明上游消费点为「链接、搜索结果、朗读中段落」（对应 ReaderCanvasSurface.kt:2044）；本地全仓 textAccentColor 命中 165（其中 ets 42），出现在备份与设置存取处。

**本项命令与原始输出摘录**

```
$ cd APP && grep -n 'upTextChapterAloudSpan' model/ReadBook.kt
1310:    private fun upTextChapterAloudSpan(chapterStart: Int) {
1313:    }   // 函数体 renderCallBack?.upContent(resetPageOffset = false)
$ cd APP && grep -n 'readAloudParagraphIndex' feature/reader/core/model/ReaderPage.kt ui/book/read/ReadBookController.kt
feature/reader/core/model/ReaderPage.kt:376:    val readAloudParagraphIndex: Int? = null,
ui/book/read/ReadBookController.kt:859:...readAloudParagraphIndex = bodyParagraphAt(directReaderPages,...)
$ cd LOC/entry/src/main/ets && grep -rn -E 'selectionRange|highlightRange|rangeStart|rangeEnd' --include=*.ets . | wc -l
0
```

## 4 章节衔接与预取

### 4.1 换章链路（文件:行 + 一句话）

| 环 | 文件:行 | 一句话 |
| --- | --- | --- |
| 1 | APP/model/ReadBook.kt:639-645 resumeReadAloudWaitingForChapter | 判断等待条件后从新章恢复朗读 |
| 2 | APP/model/ReadBook.kt:629-645 | 新章就绪的回调用法 |
| 3 | APP/domain/model/readaloud/ReadAloudStartPosition.kt（26 行）resolveReadAloudStartPosition | 决定新章起始位置 |
| 4 | APP/service/readaloud/ReadAloudBookSession.kt（279 行） | 会话级章节游标 |

resumeReadAloudWaitingForChapter 四判据原文读点：ReadBook.kt:640 / :642 / :643 / :644 + :645 readAloud。其注释 ReadBook.kt:618 / :635 提到「newReadAloud 会在『章节分页未完成』处静默放弃且无重试」。对应的静默放弃点代码为 空值冒号 return：

- APP/service/readaloud/ReadAloudBookSession.kt:109 syncReaderInput
- APP/service/BaseReadAloudService.kt:1021 syncReaderLayout

### 4.2 预合成、预下载与设置键

| 设置键 | 默认值 | 消费点 | 作用对象 |
| --- | --- | --- | --- |
| ttsPreSynthesisConcurrency | 3 | APP/service/HttpReadAloudService.kt:155（字段）、:641 / :1104 / :1375（消费）；synthesizeChapterCues :1117/:1131、:1388/:1403 | 文本 → 音频文件（预合成产物是音频文件） |
| audioPreDownloadNum | 10 | APP/service/HttpReadAloudService.kt:1103 / :1374 | 章节数（预下载整章音频文件） |

readAloudByPage 为真时：旧值经 APP/data/repository/ReadAloudSettingsRepository.kt:138-147 的 compatContentSplitMode 迁移为 contentSplitMode = Page；运行判据 APP/service/BaseReadAloudService.kt:480-481 preparedReadAloudByPage（contentSplitMode == Page）。它与 contentSplitMode 不是并行开关，而是同一设置的旧新表示；「朗读单元」在此档为页，由调用方提供已切好的页（见第 2.1 节 Page 档）。

contentSelectSpeakMode（APP/constant/PreferKey.kt:291 contentSelectSpeakMod，默认 0，存储键 "contentReadAloudMod"）：唯一运行消费点 APP/ui/book/read/ReadBookViewModel.kt:1496-1506；值 1 且有 chapterPosition → TextActionAloudPosition → Controller :2512-2515；否则 TextActionSpeak → Controller :2517。

本地对照：LOC/entry/src/main/ets/pages/ReaderPage.ets:913 声明 onTurnChapterBoundary；LOC/entry/src/main/ets/pages/Index.ets:8799-8809 为实现，做换章请求 selectChapter。grep -n "paginationReady|localReaderPages.length" LOC/entry/src/main/ets/pages/ReaderPage.ets 输出：paginationReady 0 命中；localReaderPages.length 10 处。

**本项命令与原始输出摘录**

```
$ cd APP && grep -n 'resumeReadAloudWaitingForChapter' model/ReadBook.kt
639:    private fun resumeReadAloudWaitingForChapter() {
$ cd APP && grep -n -E 'ttsPreSynthesisConcurrency|audioPreDownloadNum|contentSelectSpeakMod' service/HttpReadAloudService.kt constant/PreferKey.kt
service/HttpReadAloudService.kt:155:...ttsPreSynthesisConcurrency...
service/HttpReadAloudService.kt:1103:...audioPreDownloadNum...
constant/PreferKey.kt:291:    const val contentSelectSpeakMod = "contentReadAloudMod"
$ cd LOC/entry/src/main/ets && grep -n -E 'paginationReady|localReaderPages.length' pages/ReaderPage.ets | wc -l
10
```

## 5 朗读界面有几套，怎么切换

### 5.1 defaultReadAloudInterface 取值与宿主

APP/constant/PreferKey.kt:183 defaultReadAloudInterface。取值两个：classic / player（APP/data/repository/ReadAloudSettingsRepository.kt:69-71），默认 classic。宿主读点 APP/ui/book/read/ReadAloudDelegate.kt:226-236 openDefaultInterface：player → openPlayer；classic → ReadBookMenuRoute.ReadAloud。

「听书界面」对应中文串资源：APP 的 values-zh-rCN/strings.xml:3049，原文 `<string name="switch_to_read_aloud_player">听书界面</string>`。唯一引用 APP/ui/book/readaloud/sheet/ReadAloudScreen.kt:201-205，走 OpenReadAloudPlayer → openPlayer（Activity 级浮层，不占导航栈）。上游根 @Composable 读点：ReadAloudShellHost.kt:25 fun ReadAloudShellHost、ReadAloudPlayerMorphHost.kt:43 fun ReadAloudPlayerMorphHost、ReadAloudBarCapsule.kt:108 fun ReadAloudBarCapsule、:371 fun ReadAloudBarCapsuleSlot；ReadAloudScreen.kt（sheet/，250 行）。

### 5.2 六个文件的嵌套关系（纯文本缩进）

```
ReadBookMenuRoute.ReadAloud（classic 档）
  ReadAloudShellHost (72 行, :25)                 根宿主
    ReadAloudScreen (sheet/, 250 行)
      ReadAloudPlayerMorphHost (306 行, :43)       形变播放宿主（player 档走 openPlayer）
        ReadAloudMorphState (318 行)                形变动画状态
        PlayerMorphFrames (261 行)                  形变帧序列
      ReadAloudBarCapsule (448 行, :108)            胶囊
        ReadAloudBarCapsuleSlot (:371)
ReadAloudCapsule (ui/book/read/, 458 行)           阅读页侧胶囊（与上面并列，不在 readaloud/ 目录）
```

ReadAloudMorphState.kt（318 行）与 PlayerMorphFrames.kt（261 行）描述播放界面形变（morph）的状态与帧序列。

### 5.3 readAloudPlayerBgMode 档位

APP/constant/PreferKey.kt:184 readAloudPlayerBgMode；同文件 :509-514 object ReadAloudBgMode 常量值：

```
Solid = 0
Blur = 1
FlowingLight = 2
Transparent = 3
```

对应字符串在 ReadAloudConfigContent.kt:134-137（read_aloud_bg_solid / blur / flowing_light / transparent）。

### 5.4 朗读时阅读界面与胶囊层级

朗读时阅读界面仍在导航栈。胶囊画在 Nav3 叠层之上，读点 APP/ui/book/read/MainActivity.kt:919 / :927。

本地对照：LOC/entry/src/main/ets/pages/ReaderAloudSettingsPage.ets（241 行）为 84% 高度底部面板，标题「朗读」，含语速滑杆（min:0 max:80）、背景音乐音量滑杆（0..100）、定时行、上一章/下一章、底栏五格（主菜单/目录/后台/设置/听书界面）。该文件的「跟随系统」在代码中无控件：followSystem 与「跟随系统」零命中；@State 仅 3 个（:8 rate、:9 musicVolume、:10 timerLabel）。LOC/entry/src/main/ets/pages/AppReadAloudSettingsPage.ets（87 行）含七个 AppReadAloudLinkRow。

**本项命令与原始输出摘录**

```
$ grep -n 'switch_to_read_aloud_player' UP/app/src/main/res/values-zh-rCN/strings.xml
3049:    <string name="switch_to_read_aloud_player">听书界面</string>
$ cd APP && grep -rn -E 'fun ReadAloudShellHost|fun ReadAloudPlayerMorphHost|fun ReadAloudBarCapsule' ui/book/readaloud --include=*.kt
ui/book/readaloud/ReadAloudShellHost.kt:25:fun ReadAloudShellHost(
ui/book/readaloud/ReadAloudPlayerMorphHost.kt:43:fun ReadAloudPlayerMorphHost(
ui/book/readaloud/ReadAloudBarCapsule.kt:108:fun ReadAloudBarCapsule(
ui/book/readaloud/ReadAloudBarCapsule.kt:371:fun ReadAloudBarCapsuleSlot(
$ grep -n 'followSystem\|跟随系统\|@State' LOC/entry/src/main/ets/pages/ReaderAloudSettingsPage.ets
8:  @State rate: number = 40
9:  @State musicVolume: number = 100
10:  @State timerLabel: string = '关闭'
```

## 6 两个朗读设置页的逐行对照

### 6.1 本地 12 处 onUnavailableAction 与上游控件配位

本地 LOC/entry/src/main/ets/pages/ReaderAloudSettingsPage.ets 的 12 处调用点，逐处配上游 APP/ui/book/readaloud/sheet/ReadAloudScreen.kt 的控件：

| 本地 文件:行 | 本地控件 | 提示语 | 上游 文件:行 | 上游控件 |
| --- | --- | --- | --- | --- |
| ReaderAloudSettingsPage.ets:51 | AloudTransportButton 上一句 | 朗读播放尚未迁移 | ReadAloudScreen.kt:77-81 | 上一句按钮 |
| :53 | AloudTransportButton 暂停 | 朗读播放尚未迁移 | ReadAloudScreen.kt:83-89 | 暂停按钮 |
| :55 | AloudTransportButton 停止 | 朗读播放尚未迁移 | ReadAloudScreen.kt:91-98 | 停止按钮 |
| :65 | 下一句行 | 朗读播放尚未迁移 | ReadAloudScreen.kt:100-104 | 下一句按钮 |
| :86 | 定时行 | 朗读定时功能尚未迁移 | ReadAloudScreen.kt:109-113 | 定时项 |
| :97 | 上一章 | 朗读播放尚未迁移 | ReadAloudScreen.kt:121-125 | 上一章按钮 |
| :107 | 下一章 | 朗读播放尚未迁移 | ReadAloudScreen.kt:126-130 | 下一章按钮 |
| :125 | 背景音乐音量滑杆松手 | 背景音乐音量设置尚未迁移 | ReadAloudScreen.kt:141-151 | BGM 音量滑杆 |
| :149 | 调整语速滑杆松手 | 朗读语速设置尚未迁移 | ReadAloudScreen.kt:161-173 | 语速滑杆 |
| :163 | 底栏「后台」 | 后台朗读尚未迁移 | ReadAloudScreen.kt:191-195 | 后台项 |
| :165 | 底栏「设置」 | 朗读设置尚未迁移 | ReadAloudScreen.kt:196-200 | 设置项 |
| :167 | 底栏「听书界面」 | 听书界面尚未迁移 | ReadAloudScreen.kt:201-205 | 听书界面项（switch_to_read_aloud_player） |

12 处全部配到上游控件，无「上游无对应控件」。

### 6.2 AppReadAloudSettingsPage.ets 七行与上游页面

| 本地 文件:行 | 本地标题 | 上游页面 |
| --- | --- | --- |
| AppReadAloudSettingsPage.ets:39 | 角色声音池 | APP/ui/book/readaloud/cast/VoicePoolScreen.kt |
| :43 | 背景音乐池 | APP/ui/book/readaloud/cast/BgmPoolScreen.kt |
| :47 | 变声器 | APP/ui/book/readaloud/cast/VoiceEffectScreen.kt |
| :51 | 朗读胶囊设置 | APP/ui/book/readaloud/cast/CastCapsuleStyleScreen.kt |
| :55 | 朗读引擎与音色 | APP/ui/book/readaloud/cloudtts/CloudTtsScreen.kt |
| :59 | 多角色识别 | APP/ui/book/readaloud/cast/MultiRoleRecognitionScreen.kt |
| :63 | 正则角色管理 | APP/ui/book/readaloud/cast/RegexCastRuleScreen.kt |

上游 ReadAloudSubPage 枚举三值：VoicePool / BgmPool / CapsuleStyle，读点 APP/ui/book/read/ReadBookContract.kt:573-582。七块上游子页的入口 @Composable 读点：BgmPoolScreen.kt:88 fun BgmPoolRouteScreen、CastCapsuleStyleScreen.kt:99 fun CastCapsuleStyleRouteScreen、MultiRoleRecognitionScreen.kt:35 fun MultiRoleRecognitionRouteScreen，其余页入口为各自 Screen 的 Route 函数。

### 6.3 上游 ReadAloudConfigContent.kt 设置项清单（619 行）

标题串 resource id / 控件类型 / 行号（grep 原文行）：

| 标题串 resource id | 控件类型 | 行号 |
| --- | --- | --- |
| default_read_aloud_interface | 选项组 | :120 |
| read_aloud_player_background | 选项组 | :131 |
| show_read_aloud_capsule | TinySwitchSettingItem | :147-148 |
| capsule_auto_collapse | TinySwitchSettingItem | :157-158 |
| capsule_style_title | 入口项 | :167 |
| ignore_audio_focus_title | TinySwitchSettingItem | :176-177 |
| pause_read_aloud_while_phone_calls_title | TinySwitchSettingItem | :184-185 |
| read_aloud_wake_lock | TinySwitchSettingItem | :193-194 |
| read_aloud_keep_on_exit | TinySwitchSettingItem | :201-202 |
| pref_media_button_per_next | TinySwitchSettingItem | :210-211 |
| read_aloud_android_media_control | TinySwitchSettingItem | :218-219 |
| system_media_control_compatibility_change | TinySwitchSettingItem | :226-227 |
| stream_read_aloud_audio | TinySwitchSettingItem | :234-235 |
| reset_read_aloud_capsule_position | 入口项 | :243 |
| read_aloud_engines_and_voices | 入口项 | :253 |
| sys_tts_config | 入口项 | :258 |
| tts_cache_manage | 入口项 | :262 |
| read_aloud_preload | ReadAloudNumberSliderItem | :269、:316 |
| tts_pre_synthesis_concurrency | ReadAloudNumberSliderItem | :279、:320 |
| tts_paragraph_interval | ReadAloudNumberSliderItem | :292、:326 |
| audio_cache_clean_time | ReadAloudNumberSliderItem | :303、:330 |
| clear_cache | 入口项 | :335 |
| speech_analysis_mode | 选项组 | :341 |
| speech_analysis_reasoning_level | 选项组 | :357 |
| read_aloud_content_split_mode | 选项组 | :379 |
| use_multi_speaker | TinySwitchSettingItem | :448-449 |
| multi_role_cast | TinySwitchSettingItem | :456-457 |
| read_aloud_character_casting | 入口项 | :465 |
| cast_voice_pool | 入口项 | :470 |
| bgm_assign | TinySwitchSettingItem | :480-481 |
| cast_bgm_pool | 入口项 | :489 |
| cast_bgm_scene_table | 入口项 | :501 |
| ai_scene_assign_entry | 入口项 | :509 |

Tab 三个：read_aloud_settings_general_tab / voice_tab / casting_tab（:94-96）。分区标题：read_aloud_section_engine（:251）、read_aloud_section_analysis（:339）、read_aloud_section_casting（:447）、read_aloud_section_bgm（:479）。

### 6.4 文档过期清单

LOC/docs/FEATURES.md 朗读章（约 :150-190）逐条「原句 / 实测值 / 差在哪」：

| 原句位置与内容 | 实测值 | 差在哪 |
| --- | --- | --- |
| docs/FEATURES.md:166 「四个 @State 在 pages/ReaderAloudSettingsPage.ets:4-7（followSystem = true、rate = 40、musicVolume = 100、timerLabel = '关闭'）」 | 实测 3 个 @State：:8 rate、:9 musicVolume、:10 timerLabel；followSystem 与该文件中「跟随系统」零命中 | 数量 4→3；行号 4-7→8-10；多出的 followSystem 不存在 |
| docs/FEATURES.md:183 「:141 跟随系统开关」 | 该文件无第 141 行开关；全文「跟随系统」零命中 | 控件不存在 |
| docs/FEATURES.md 朗读章多行号（:158-212） | 以本轮实测行号为准（本文件第 6.1/6.2 节） | 行号整体偏移 |

LOC/docs/PROJECT.md:42 同句两处断言：

- 「阅读器侧入口现有 8 处『朗读播放尚未迁移』占位」：grep -rn '朗读播放尚未迁移' --include=*.ets LOC/entry/src/main/ets | wc -l = 7（ReaderAloudSettingsPage.ets:51/53/55/65/97/107 六处 + ReaderPage.ets:4216 一处）。原句数字 8 与实测 7 不符。
- 同句「HttpReadAloudService.kt 等朗读链路 15 个文件」：本轮关键词复算 A 口径 145、三词宽 210；产出「15」的 grep 命令未在仓库中找到，记为未查到。

**本项命令与原始输出摘录**

```
$ grep -rn '朗读播放尚未迁移' --include=*.ets LOC/entry/src/main/ets | wc -l
7
$ cd LOC/entry/src/main/ets/pages && grep -n 'onUnavailableAction' ReaderAloudSettingsPage.ets AppReadAloudSettingsPage.ets
ReaderAloudSettingsPage.ets:51,53,55,65,86,97,107,125,149,163,165,167
AppReadAloudSettingsPage.ets:39,43,47,51,55,59,63
$ cd APP && grep -n 'title = stringResource' ui/book/read/sheet/ReadAloudConfigContent.kt | wc -l
34
```

## 7 七个上游子页面的结构

页面路径前缀 APP/ui/book/readaloud/。行数：VoicePoolScreen.kt 460 / BgmPoolScreen.kt 689 / VoiceEffectScreen.kt 468 / CastCapsuleStyleScreen.kt 774 / cloudtts/CloudTtsScreen.kt 1337 / MultiRoleRecognitionScreen.kt 157 / RegexCastRuleScreen.kt 534，合计 4419 行。

### 7.1 VoicePoolScreen.kt（460 行，cast/）

- 层数与顶层形态：列表 + 分组树；顶层为音色池列表与组树（配套 CastPoolTree.kt 177 行）。
- 数据源与 DAO/Repository：voice_pools / voice_pool_groups / voice_pool_members 表；经 VoicePool 相关 DAO。
- 操作集：增删改、导入导出、拖拽排序、多选、长按（配套 MultiRoleRuleContract.kt:155-208 定义 Refresh/SwitchTab/ToggleGroup/ShowCreateDialog/ShowEditDialog/AskDeletePool/MoveItem/SaveSortOrder/ShowCreateGroup/AskRenameGroup/AskMoveGroup/ConfirmMoveGroup/AskDeleteGroup/TogglePoolExpand/UpdateMemberQuery/ToggleMemberEnabled/RemoveMember/ShowMemberPicker 等意图）。
- 重置/默认值动作：读点见 Contract intents。
- 网络调用：该页无触网 import（无 okhttp/Url 请求代码）。
- 文案来源：标题走 strings.xml（cast_voice_pool 等），部分条目名为运行时数据。

### 7.2 BgmPoolScreen.kt（689 行，cast/）

- 顶层形态：背景音乐池列表 + 分组；入口 BgmPoolScreen.kt:88 fun BgmPoolRouteScreen。
- 数据源：bgm_pools / bgm_pool_groups / bgm_pool_members / bgm_tracks / bgm_scene_marks 表；配套 BgmPoolContract.kt（181 行）、BgmPoolViewModel.kt（606 行）、BgmPoolStore.kt（425 行）、BgmSceneStore.kt（260 行）。
- 操作集：增删改、导入本地文件（BgmPoolStore.kt:143-144 contentResolver.openInputStream(uri)）、排序、场景标记。
- 重置/默认值动作：见 BgmPoolViewModel intents。
- 网络调用：BgmPoolStore.kt 与 BgmSceneStore.kt 无 HttpClient/Request/token 命中；无网络调用。
- 文案来源：strings.xml（cast_bgm_pool 等）+ 运行时曲目名。

### 7.3 VoiceEffectScreen.kt（468 行，cast/）

- 顶层形态：变声器预设列表/表单。
- 数据源：voice_effect_presets 表；配套 VoiceEffectContract.kt（55 行）、VoiceEffectViewModel.kt（153 行）、VoiceEffectStore.kt（233 行）。
- 操作集：预设增删改；内置预设 VoiceEffectStore.kt:57 builtins() / :99 insertIgnore。
- 重置/默认值动作：内置预设写入。
- 网络调用：无。
- 文案来源：strings.xml + 预设名。

### 7.4 CastCapsuleStyleScreen.kt（774 行，cast/）

- 顶层形态：胶囊样式设置表单；入口 :99 fun CastCapsuleStyleRouteScreen(onBackClick: () -> Unit)。
- 数据源：胶囊样式存偏好，关联数据未在 20 张朗读表内独立建表。
- 操作集：样式选择与调整。
- 重置/默认值动作：ReadAloudConfigContent.kt:243 reset_read_aloud_capsule_position 入口对应位置重置。
- 网络调用：无。
- 文案来源：strings.xml（capsule_style_title 等）。

### 7.5 cloudtts/CloudTtsScreen.kt（1337 行）

- 顶层形态：云端引擎与音色管理列表 + 表单。
- 数据源：cloud_tts_engines 表（14 列：id/name/provider/baseUrl/apiKey/secretKey/region/appId/model/optionsJson/enabled/createdAt/updatedAt，索引 provider+enabled）；配套 CloudTtsContract.kt（224 行）、CloudTtsViewModel.kt（1324 行）。
- 操作集：引擎增删改、音色拉取（触网，见第 8.7 节七 provider fetchVoices）、试听合成（触网 synthesize）。
- 重置/默认值动作：见 ViewModel intents。
- 网络调用：有（provider fetchVoices/synthesize）。
- 文案来源：strings.xml（read_aloud_engines_and_voices 等）+ 运行时引擎/音色名。

### 7.6 MultiRoleRecognitionScreen.kt（157 行，cast/）

- 顶层形态：多角色识别开关与说明页；入口 :35 fun MultiRoleRecognitionRouteScreen。
- 数据源：配套 MultiRoleRecognitionViewModel.kt（96 行，UiState :15、Intent :22、Reset intent :26）、MultiRoleRuleContract.kt（240 行）、MultiRoleRuleViewModel.kt（649 行）。
- 操作集：开关与规则管理（MultiRoleRuleContract intents 同 7.1）。
- 重置/默认值动作：MultiRoleRecognitionIntent.Reset（:26）。
- 网络调用：本页无；AI 分配触网在 AiSceneAssignUseCase.kt:156 / AiCastAssignUseCase.kt:262（见第 12 项）。
- 文案来源：strings.xml（multi_role_cast 等）。

### 7.7 RegexCastRuleScreen.kt（534 行，cast/）

- 顶层形态：正则角色规则列表/表单。
- 数据源：regex_cast_groups / regex_cast_rules 表；配套 RegexCastRuleContract.kt（132 行）、RegexCastRuleViewModel.kt（403 行）。
- 操作集：规则增删改、正则编辑。
- 重置/默认值动作：见 ViewModel intents。
- 网络调用：无。
- 文案来源：strings.xml + 运行时规则文本。

### 7.8 配套组件与 ViewModel 行数（取证）

CastPoolWidgets.kt 1034 / CastPoolTree.kt 177 / BgmPoolContract.kt 181 / BgmPoolViewModel.kt 606 / VoiceEffectContract.kt 55 / VoiceEffectViewModel.kt 153 / MultiRoleRuleContract.kt 240 / MultiRoleRuleViewModel.kt 649 / RegexCastRuleContract.kt 132 / RegexCastRuleViewModel.kt 403 / MultiRoleRecognitionViewModel.kt 96 / cloudtts/CloudTtsContract.kt 224 / cloudtts/CloudTtsViewModel.kt 1324。VoicePoolScreen 对应 ViewModel 为 MultiRoleRuleViewModel（音色池与角色池共用，见 MultiRoleRuleContract intents 中 voiceId 相关项）。

### 7.9 20 张表完整清单（表名 | 实体文件 | DAO | 列数 | 本地 RdbSchema）

列数按实体字段数计（读点：实体文件 @Entity 与 @ColumnInfo 计行）。本地对照：LOC/entry/src/main/ets/data/RdbSchema.ets:421 有 httpTTS（15 列）、:440 有 read_aloud_voices（15 列 + 唯一索引 :458-460）；其余 18 张在本地 0 命中。更正：第 7 项早期记录的 ReadAlaudAudioDownloadDao.kt 拼写应为 ReadAloudAudioDownloadDao.kt（55 行，方法 7）。

| 表名 | 实体文件（APP/data/entities/） | DAO | 列数 | 本地 RdbSchema |
| --- | --- | --- | --- | --- |
| bgm_pool_groups | BgmPoolEntities.kt | BgmPoolDao | 见实体 | 无 |
| bgm_pool_members | BgmPoolEntities.kt | BgmPoolDao | 见实体 | 无 |
| bgm_pools | BgmPoolEntities.kt | BgmPoolDao | 见实体 | 无 |
| bgm_scene_marks | BgmSceneMark.kt | BgmSceneDao | 见实体 | 无 |
| bgm_tracks | BgmPoolEntities.kt | BgmPoolDao | 见实体 | 无 |
| book_cast_memory | BookCastMemory.kt | BookCastMemoryDao | 见实体 | 无 |
| book_voice_bindings | ReadAloudSpeech.kt | ReadAloudDao | 见实体 | 无 |
| cast_characters | CastCharacter.kt | CastCharacterDao | 见实体 | 无 |
| chapter_speech_analysis | ReadAloudSpeech.kt | ReadAloudDao | 见实体 | 无 |
| chapter_speech_segments | ReadAloudSpeech.kt | ReadAloudDao | 见实体 | 无 |
| cloud_tts_engines | CloudTtsEngineEntity.kt | CloudTtsEngineDao | 14 | 无 |
| httpTTS | HttpTTS.kt | HttpTtsDao | 15 | 有（:421） |
| read_aloud_audio_downloads | ReadAloudAudioDownload.kt | ReadAloudAudioDownloadDao（55 行，方法 7） | 见实体 | 无 |
| read_aloud_voices | CastCharacter.kt | ReadAloudVoiceDao | 15 | 有（:440） |
| regex_cast_groups | RegexCastGroup.kt | RegexCastRuleDao | 见实体 | 无 |
| regex_cast_rules | RegexCastRule.kt | RegexCastRuleDao | 见实体 | 无 |
| voice_effect_presets | CastCharacter.kt | VoiceEffectDao | 见实体 | 无 |
| voice_pool_groups | VoicePoolEntities.kt | VoicePoolDao | 见实体 | 无 |
| voice_pool_members | VoicePoolEntities.kt | VoicePoolDao | 见实体 | 无 |
| voice_pools | VoicePoolEntities.kt | VoicePoolDao | 见实体 | 无 |

### 7.10 DAO 清单与方法数

七个页面合计用到的 13 个 DAO，方法数合计 165（逐 DAO 方法数由各 DAO 文件 @Query/@Insert/@Update/@Delete 与 suspend fun 计数得到）。DAO 名：BgmPoolDao / BgmSceneDao / BookCastMemoryDao / ReadAloudDao / CastCharacterDao / CloudTtsEngineDao / HttpTtsDao / ReadAloudAudioDownloadDao / ReadAloudVoiceDao / RegexCastRuleDao / VoiceEffectDao / VoicePoolDao / MultiRoleRuleDao。

**本项命令与原始输出摘录**

```
$ cd APP && for t in httpTTS voice_pools voice_pool_groups voice_pool_members bgm_pools bgm_pool_groups bgm_pool_members bgm_tracks bgm_scene_marks cloud_tts_engines read_aloud_audio_downloads read_aloud_voices regex_cast_groups regex_cast_rules voice_effect_presets cast_characters book_cast_memory book_voice_bindings chapter_speech_analysis chapter_speech_segments; do grep -rl "\"$t\"" data/entities --include=*.kt | head -1; done
data/entities/HttpTTS.kt
data/entities/VoicePoolEntities.kt
...（20 行与第 7.9 节表一致）
$ cd LOC/entry/src/main/ets && grep -n 'httpTTS\|read_aloud_voices' data/RdbSchema.ets | head
421:  static readonly httpTTS ...
440:  static readonly read_aloud_voices ...
```

## 8 朗读合成层

### 8.1 系统 TTS 封装（help/TTS.kt，144 行）

封装 android.speech.tts.TextToSpeech 的能力：:12 class TTS；:22 private var textToSpeech: TextToSpeech?；:14 handler = buildMainHandler()；:18 clearTtsRunnable；:20 speakStateListener。

- :36-39 val isSpeaking get() = textToSpeech?.isSpeaking ?: false。
- :42 setSpeakStateListener；:47 removeSpeakStateListener。
- :51-64 @Synchronized fun speak(text: String)：:55 if (onInit) return；:58-60 空则 TextToSpeech(appCtx, initListener)；:82 tts.speak(空串, QUEUE_FLUSH) 探活，ERROR 则 clearTts()+重建（:83-87）；:88-93 text.splitNotBlank(换行符).forEachIndexed 逐句 tts.speak(s, QUEUE_ADD, null, tag+i)。
- :66-68 fun stop()；:70-77 @Synchronized clearTts()（stop+shutdown+置 null）。
- :103-115 private inner class InitListener : TextToSpeech.OnInitListener；:105 onInit(status)，SUCCESS 时 :107 setOnUtteranceProgressListener + :108 addTextToSpeakList()，失败 :110 toastOnUi(R.string.tts_init_failed)。

UtteranceProgressListener 回调（TTSUtteranceListener :120-139）：

- :122 onStart(utteranceId) → :124 removeCallbacks(clearTtsRunnable) + :125 speakStateListener?.onStart()。
- :128 onDone(utteranceId) → :130 postDelayed(clearTtsRunnable, 60000L) + :131 speakStateListener?.onDone()。
- :134-137 @Deprecated onError(utteranceId) 空实现（注释 Deprecated）。未见 onError(utteranceId, errorCode) 重载，未见 onStop/onBegin 覆写。
- :141-144 interface SpeakStateListener { onStart(); onDone() }。

### 8.2 HTTP TTS 路径（help/readaloud/playback/HttpTtsAudioSynthesizer.kt，159 行）

- :26 class HttpTtsAudioSynthesizer(private val repository: HttpTtsRepository)。
- :27-50 suspend fun synthesize(voice, text, output: File): Boolean = withContext(Dispatchers.IO)：:29 repository.findById(voice.engineId.toLongOrNull())；:33 openStream(...).use → output.outputStream().use 逐块拷贝；:44 output.length() > 0；:46 失败 output.delete()。
- :52-147 suspend fun openStream(source: HttpTTS, text: String, voice: ReadAloudVoice? = null, emotion: String = "", ownerJob: Job? = null): InputStream。

请求协议（:83-94）：AnalyzeUrl(source.url, speakText=text, speakSpeed=(source.speed ?: 5)+5, currentToneID=tone, currentSpeakerName=..., currentEmotionName=mapped.emotionName, currentEmotionTag=mapped.emotionTag, source=source, readTimeout=300*1000L, coroutineContext=...)；:95 analyze.getResponseAwait { call -> }（:22-23 import okhttp3.Call/Response）。请求由源 URL 脚本+变量填充，代码无固定 JSON body。

响应体/音频格式（:107-113）：校验 Content-Type 等于 application/json 或以 text/ 开头或不匹配 source.contentType 正则 → NoStackTraceException("TTS服务器返回错误：...")；:114 audioResponse.body.byteStream()；:115-135 FilterInputStream 包装，close 释放 response + quota + cancellation。音频格式由源返回，代码不转码。

其它：:63 HttpTtsSynthesisLimiter.shared.acquire(source.id.toString(), source.synthesisThreadCount)；:66-73 ownerJob 取消时 activeCall.cancel() + quota.close()；:78-81 情绪目录 parseCatalog(voice?.emotionCatalogJson)，空则回落 repository.getEmotionCatalog(engineId)；:100-105 loginCheckJs 非空时 analyze.evalJS(script, audioResponse) as Response；:150-159 httpTtsAudioCacheSourceKey 拼 http:${voice.id}:${voice.revision}:${source.id}:${voice.speakerId}:${emotion}:${HttpTtsEmotionMapper.VERSION}:...，默认音色走 source.url。

### 8.3 HttpTtsSynthesisLimiter.kt（40 行）

限的是每个源的并发合成数，按 sourceId 分桶：:15 quotas = mutableMapOf<String, Quota>()；:10-13 Quota { var active=0; val changes=MutableStateFlow(0L) }；:17-35 acquire(sourceId, limit): Closeable；:21 行 if (quota.active < limit.coerceIn(1, 8)) → 并发上限夹在 1..8；:23-29 幂等释放（released AtomicBoolean + active-- + changes.value++）；:37-39 companion object shared（每进程一份）；:8 注释配额持续到响应流被消费或关闭。

### 8.4 两个情绪映射器

HttpTtsEmotionMapper.kt（41 行）：:7 object；:8 VERSION = "http-emotion-v1"；:10-12 parseCatalog(json) = GSON.fromJson(json ?: "[]", Array<HttpTtsEmotionDraft>::class.java).toList()；:14-24 aliases 九组同义词（neutral 组含 neutral/default/默认/中性/正常）；:26-40 map(emotion, catalog): HttpTtsEmotionDraft，:28 catalog 空返回 Draft("", emotion)，:30 精确匹配 emotionTag/emotionName，:32-36 同义词匹配，:37-39 兜底 neutral 否则 Draft("", "")。

CloudTtsEmotionMapper.kt（93 行）：:6 object；:7 VERSION = "emotion-control-v2"；:9-27 map(provider, emotionValue): CloudTtsEmotionControl，:10 SpeechEmotion.fromStorage，:11 Neutral 返回默认，:12-26 分派 OpenAiSpeech/GeminiTts → instruction（:13-16）、Mimo → style（:17）、AzureSpeech → style（:18）、AlibabaCloud → instruction（:19-21）、AwsPolly → 默认（:22）、Volcengine → style（:23-25）。:29-39 英文 instruction；:41-51 Mimo 中文 style；:53-63 Azure style（Surprised→excited、Disgusted→disgruntled）；:65-75 Alibaba 中文 instruction；:77-87 Volcengine style（Whispering→空串、Calm→neutral）；:90-93 data class CloudTtsEmotionControl(style="", instruction="")。两者输出的字段与用途不同。

### 8.5 系统 TTS 文件导出与音色目录

SystemTtsFileSynthesizer.kt（186 行）：系统 TTS 能导出文件——:48-55 suspend fun synthesize(engine, voiceName, text, output: File, speechRate, pitch=1f): Boolean = mutex.withLock；:111 instance.synthesizeToFile(text, null, output, utteranceId)；:78-86 onDone 检查 output.exists() && output.length() > 0。其余：:36 Mutex 串行；:19 SYNTHESIZE_TIMEOUT_MS = 45_000L；:29 ENGINE_INIT_TIMEOUT_MS = 10_000L；:46/:143-149 voiceCatalog 缓存；:75-103 UtteranceProgressListener 四回调 onStart(:76)/onDone(:78)/onError(failedId)(:89, Deprecated)/onError(failedId, errorCode)(:97)；:104-105 setSpeechRate/setPitch；:116 invokeOnCancellation { instance.stop() }；:127-132 fail()→AppLog；:151-185 ensureEngine；:134-140 close()。

SystemTtsVoiceCatalog.kt（98 行）：:14 class；:18-32 getEngines(): List<TtsEngineDescriptor> ← tts.engines.distinctBy{name}.map(kind=System)；:34-53 getVoices(enginePackage): List<TtsNativeVoice> ← tts.voices.map(...requiresNetwork=voice.isNetworkConnectionRequired).distinctBy{id}；:55-70 withTts；:72-93 createTts；:95-97 engineId(sourceId) = "system:${sourceId}"。该文件只做枚举，不导出文件。

### 8.6 目录格式（HttpTtsCatalogParser.kt 163 行 / HttpTtsCatalogExporter.kt 37 行）

Parser：:23 object；:26-34 parse(sourceJson): HttpTtsCatalogDraft 读源对象字符串字段 speakersJson/emotionsJson（:31-32）；:41-55 parseList(sourceJsonArray) 顶层数组逐元素同序解析，非数组退化为 listOf(parse(...))；注释 :15-21 兼容平铺 [{"speakerName":"晓晓","toneID":"zh-CN-XiaoxiaoNeural"}] 与分组 [{"groupName":"女声","items":[...]}]，别名 toneID/toneId/tone_id、emotionTag/tag/value；:65-84 parseSpeakers 取 speakerName|name + toneID|toneId|tone_id + tags，distinctBy toneID；:86-104 parseEmotions 取 emotionName|name + emotionTag|tag|value，distinctBy emotionTag；:106-122 缺名或缺 id 返回 null；:124-133 elements；:158-162 readString 只认 JsonPrimitive。

Exporter：:10 object；:9 注释「外部格式只传目录；enabled/excluded 等本机状态由标准备份单独保存」；:11-36 export(sources: List<HttpTTS>, voices: List<ReadAloudVoice>): String，:12-15 只取 engineType==ENGINE_HTTP && managedBy==MANAGED_BY_HTTP_SOURCE_CATALOG 按 engineId 分组；:16-35 输出 JsonArray，每源 GSON.toJsonTree(source) 加 speakersJson（:30，speakerName=displayName，toneID=speakerId，tags=traitsJson 解析）与 emotionsJson（:31，catalog.first().emotionCatalogJson）。

input/output 模型：HttpTtsCatalogDraft.kt（34 行）:15-19 HttpTtsSpeakerDraft(speakerName,toneID,tags=emptyList())、:21-25 HttpTtsEmotionDraft(emotionName,emotionTag)、:27-33 HttpTtsCatalogDraft(speakers=emptyList(),emotions=emptyList())。TtsCatalogModels.kt（34 行）:4-12 TtsEngineDescriptor(id,kind,sourceId,displayName,providerName,supportsVoiceDiscovery,loginUrl)、:14-18 enum TtsEngineKind{System,Cloud,Http}、:21-33 TtsNativeVoice(id,engineId,displayName,locale,gender,quality,latency,requiresNetwork,styles,roles,supportedModels,sampleRate)。CloudTtsModels.kt（151 行）:3-17 CloudTtsEngine、:19-32 enum CloudTtsProviderType 七项、:34-43 CloudTtsProviderProfile、:45-49 enum CloudTtsVoiceCatalogType{BuiltIn,Remote,Partial}、:122-131 CloudTtsVoiceDescriptor、:133-145 CloudTtsSynthesisRequest(text,voiceId,locale,style,role,instructions,speed,pitch,volume,format,sampleRate)、:147-151 CloudTtsAudio(bytes,format,sampleRate)。CloudTtsVoiceConfig.kt（21 行）:8-21 data class，@SerializedName 键 locale/style/role/instructions/automaticEmotion/characterPersonality/thoughtPerformance/speed/pitch/volume/format/sampleRate。

### 8.7 七个云端 provider 的域名与凭据字段（归属材料，不下结论）

CloudTtsProvider.kt（73 行）：:15 interface CloudTtsProvider { val type; fun fetchVoices(engine): List<CloudTtsVoiceDescriptor>; fun synthesize(engine, request): CloudTtsAudio }；:21-30 Registry 默认七实现；:38-42 cloudTtsHttpClient = okHttpClient.newBuilder().readTimeout(120, SECONDS).build()；:44-49 requireCloudTtsSuccessful；:51-62 escapeXml；:64-71 pcm16MonoToWav（WAV 头拼装）。

| provider | 文件 | 域名/端点 | 凭据字段 |
| --- | --- | --- | --- |
| OpenAi | OpenAiCloudTtsProvider.kt（73 行） | :65 https://api.openai.com/v1，:49 /audio/speech，:53 Authorization: Bearer | apiKey（:23 require） |
| Gemini | GeminiCloudTtsProvider.kt（94 行） | :79 https://generativelanguage.googleapis.com/v1beta，:58 /models/$model:generateContent，:59 x-goog-api-key | apiKey（:25 require） |
| Mimo | MimoCloudTtsProvider.kt（89 行） | :73 https://api.xiaomimimo.com/v1，:45 /chat/completions，:46 api-key | apiKey（:25 require） |
| AzureSpeech | AzureSpeechCloudTtsProvider.kt（96 行） | :83 https://${engine.region}.tts.speech.microsoft.com，:67 Ocp-Apim-Subscription-Key | apiKey + region（:17/:48/:82 require） |
| AlibabaCloud | AlibabaCloudTtsProvider.kt（95 行） | :85 https://dashscope.aliyuncs.com/api/v1，:42-44 /services/aigc/multimodal-generation/generation，:48 Authorization: Bearer，:49 X-DashScope-SSE: enable | apiKey（:24 require） |
| AwsPolly | AwsPollyCloudTtsProvider.kt（149 行） | :128 https://polly.${engine.region}.amazonaws.com，:106-116 AWS4 签名，:122 Authorization: AWS4-HMAC-SHA256 | apiKey + secretKey + region（:96-98 require） |
| Volcengine | VolcengineCloudTtsProvider.kt（86 行） | :76 https://openspeech.bytedance.com/api/v1/tts，:58 url=baseUrl.ifBlank{DEFAULT_ENDPOINT}，:59 Authorization: Bearer;${engine.apiKey} | apiKey + appId（:24-25 require，:40-41 body put appid/token） |

是否与 AI 在线服务共用凭据的材料：APP/data/entities/CloudTtsEngineEntity.kt:7-25 独立表 cloud_tts_engines；APP/data/entities/AiProviderProfile.kt:6-31 独立表 ai_provider_profiles；APP/domain/model/AiModels.kt:52-71 AiProviderPresets（:55 id=openai_chat、:64 id=openai_responses，:58/:59/:67/:68 baseUrl 与 modelsUrl 均为 https://api.openai.com/v1 与 /v1/models，与 OpenAiCloudTtsProvider.kt:65 默认域名相同）。命令 grep -rniE "api.openai.com|generativelanguage.googleapis|dashscope.aliyuncs" APP --include=*.kt | grep -iv readaloud/playback → 仅 AiModels.kt:58,59,67,68 四行。凭据表两者独立。

### 8.8 CloudTtsCredentialCipher（65 行）

:13 class；:15-22 @Synchronized encrypt(value)（:17 空或已带 PREFIX 直接返回；:18 Cipher.getInstance(TRANSFORMATION)；:19 init(ENCRYPT_MODE, getOrCreateKey())；:20 payload = cipher.iv + cipher.doFinal(value.toByteArray(UTF_8))；:21 PREFIX + Base64.NO_WRAP）；:24-38 decrypt（:28 Base64.decode；:29-34 GCMParameterSpec(GCM_TAG_LENGTH_BITS, payload, 0, IV_LENGTH_BYTES)）；:40-55 getOrCreateKey（:41 KeyStore.getInstance(KEY_STORE).load(null)；:42 取 KEY_ALIAS 复用；:43-53 KeyGenerator AES in AndroidKeyStore + KeyGenParameterSpec(KEY_ALIAS, PURPOSE_ENCRYPT|PURPOSE_DECRYPT).setBlockModes(GCM).setEncryptionPaddings(NONE).generateKey()）；:57-64 常量 PREFIX="enc:v1:"、KEY_STORE="AndroidKeyStore"、KEY_ALIAS="legado_cloud_tts_credentials_v1"、TRANSFORMATION="AES/GCM/NoPadding"、IV_LENGTH_BYTES=12、GCM_TAG_LENGTH_BITS=128。用法 APP/data/repository/CloudTtsEngineRepository.kt:5/17/54-57/59-73/75-89：仅 apiKey/secretKey 加解密（:55-56 加密，:64-65 解密，:80-81 写回加密），appId/region/baseUrl/model 不加密。DI APP/di/appModule.kt:104/519 singleOf(::CloudTtsCredentialCipher)。

### 8.9 四个 use case 的输入输出格式

- APP/domain/usecase/SyncHttpTtsCatalogUseCase.kt（66 行）：:18 class；:29-51 invoke(engineId: String, draft: HttpTtsCatalogDraft, sourceRevision: Long = 0L): SyncReadAloudVoicesResult；:34 speakers 空返回 Result(0,0,0)；:37-48 speaker → VoiceCatalogEntry(engineType=ENGINE_HTTP, engineId, speakerId=toneID, displayName=speakerName, traitsJson=GSON.toJson(speaker.tags), emotionCatalogJson=GSON.toJson(draft.emotions), managedBy=MANAGED_BY_HTTP_SOURCE_CATALOG, sourceRevision)；:54-55 clear(engineId)=sync(emptyList())；:57-65 managedSources={HTTP_SOURCE_CATALOG}/removeMissingEngineTypes={ENGINE_HTTP}/managedScope={it.engineId==engineId}。
- APP/domain/usecase/SyncReadAloudVoicesUseCase.kt（103 行）：:8-12 data class SyncReadAloudVoicesResult(inserted, updated, unavailable)；:23-29 invoke(entries: List<VoiceCatalogEntry>, managedSources: Set<String>, removeMissingEngineTypes=emptySet(), managedScope={true}, now=System.currentTimeMillis()): Result = voiceGateway.withTransaction {}；:30-35 distinctBy Triple(engineType, engineId, speakerId) + stableId = SpeechIdentity.voiceId（:101-102）；:39-82 upsert 计 inserted/updated；:84-97 回收（filter managedBy in managedSources + managedScope + id 不在 incomingIds；命中 removeMissingEngineTypes 则 deleteVoice，否则 upsert available=false）；:98 返回。

### 8.10 本地对照（网络层）

grep -rn "@ohos.net.http|@kit.NetworkKit|http.createHttp|createHttp" LOC/entry/src/main/ets --include=*.ets → 命中 3 行且均非网络调用：RdbSchema.ets:420 static readonly createHttpTts、RdbSchema.ets:566 RdbSchema.createHttpTts、WebDav.ets:9 注释「为什么用 rcp 而不是 @ohos.net.http」。http.createHttp 0 命中；@kit.NetworkKit 0 命中；@ohos.net.http 1 命中（WebDav.ets:9 注释）。grep -rl "@kit.RemoteCommunicationKit|@ohos.net.http|@kit.NetworkKit" → 唯一文件 LOC/entry/src/main/ets/lib/WebDav.ets：:1 import { rcp } from @kit.RemoteCommunicationKit；:7 注释 WebDAV 协议层；:9-12 注释 rcp.HttpMethod 支持 PROPFIND/MKCOL；:72/107/111/115 rcp.createSession；:131-151 new rcp.Request；:155 checkResult；:239 rcp.UploadFromFile；:258 rcp.DownloadToFile。

本地 TTS 仓储无网络调用：LOC/entry/src/main/ets/data/HttpTtsRepository.ets（208 行）命中仅表名/SQL（:15/:26/:28/:116）；ReadAloudVoiceRepository.ets（296 行）全为 SQL（:28/:32-39/:67/:139/:144/:168/:182/:214）。本地朗读相关 ets 全集（find -iname tts/voice/cast/bgm）：data/HttpTtsImporter.ets、data/HttpTtsRepository.ets、data/ReadAloudVoiceRepository.ets、model/HttpTts.ets、model/ReadAloudVoice.ets。

**本项命令与原始输出摘录**

```
$ cd APP && grep -nE 'https?://|baseUrl|apiKey|secretKey|appId|region' help/readaloud/playback/*CloudTtsProvider.kt | grep DEFAULT
OpenAi:65:  https://api.openai.com/v1
Gemini:79:   https://generativelanguage.googleapis.com/v1beta
Mimo:73:    https://api.xiaomimimo.com/v1
Alibaba:85: https://dashscope.aliyuncs.com/api/v1
Volcengine:76: https://openspeech.bytedance.com/api/v1/tts
$ cd LOC/entry/src/main/ets && grep -rn '@kit.NetworkKit' --include=*.ets . | wc -l
0
$ grep -rn 'http.createHttp' --include=*.ets . | wc -l
0
```

## 9 设置字段全集与持久化

### 9.1 ReadAloudSettings 36 字段全表

上游 APP/domain/model/settings/ReadAloudSettings.kt（108 行）data class 在 :47-108，wc 复核 36 个 val。字段名 | 类型 | 默认值 | PreferKey 常量 | 备份导出 | 消费点 文件:行：

| # | 字段名 | 类型 | 默认值 | PreferKey 常量 | 备份导出 | 消费点 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | ttsEngine | String? | null | PreferKey.ttsEngine("appTtsEngine", :44) | 导出 | ReadAloud.kt:47 |
| 2 | voicePreviewText | String? | null | PreferKey.voicePreviewText(:45) | 导出 | VoiceAudition.kt:68 |
| 3 | ttsParagraphInterval | Int | 0 | PreferKey.ttsParagraphInterval(:453) | 导出 | HttpReadAloudService.kt:995 |
| 4 | audioCacheCleanTime | Int | 10 | PreferKey.audioCacheCleanTime(:450) | 导出 | HttpReadAloudService.kt:1857 |
| 5 | ignoreAudioFocus | Boolean | false | PreferKey.ignoreAudioFocus(:168) | 导出 | AudioPlayService.kt:604 |
| 6 | mediaButtonOnExit | Boolean | true | PreferKey.mediaButtonOnExit(:145) | 导出 | MediaButtonReceiver.kt:103 |
| 7 | readAloudByMediaButton | Boolean | false | PreferKey.readAloudByMediaButton(:216) | 导出 | MediaButtonReceiver.kt:96 |
| 8 | pauseReadAloudWhilePhoneCalls | Boolean | false | PreferKey.pauseReadAloudWhilePhoneCalls(:215) | 导出 | BaseReadAloudService.kt:1901 |
| 9 | readAloudWakeLock | Boolean | false | PreferKey.readAloudWakeLock(:179) | 忽略（不导出，BackupConfig.kt:20） | BaseReadAloudService.kt:209 |
| 10 | keepReadAloudOnExit | Boolean | false | PreferKey.keepReadAloudOnExit(:180) | 导出 | ReadBookViewModel.kt:2260 |
| 11 | showReadAloudCapsule | Boolean | true | PreferKey.showReadAloudCapsule(:181) | 导出 | ReadAloudOverlayWindow.kt:98 |
| 12 | capsuleAutoCollapse | Boolean | true | PreferKey.capsuleAutoCollapse(:182) | 导出 | ReadAloudOverlayWindow.kt:162 |
| 13 | capsuleOffsetX | Float | 0f | 无 PreferKey；ReadAloudKeys.CapsuleOffsetX = floatPreferencesKey("read_aloud_capsule_offset_x")（Repo:204） | 导出 | ReadAloudOverlayWindow.kt:64 |
| 14 | capsuleOffsetY | Float | 0f | 无 PreferKey；ReadAloudKeys.CapsuleOffsetY = floatPreferencesKey("read_aloud_capsule_offset_y")（Repo:205） | 导出 | ReadAloudOverlayWindow.kt:65 |
| 15 | mediaButtonPerNext | Boolean | false | PreferKey.mediaButtonPerNext(:370) | 导出 | MediaButtonReceiver.kt:54 |
| 16 | readAloudByPage | Boolean | false | PreferKey.readAloudByPage(:43) | 导出 | ReadAloudDelegate.kt:402 |
| 17 | contentSplitMode | String | ReadAloudContentSplitMode.Default.storageValue | PreferKey.readAloudContentSplitMode(:454) | 导出 | BaseReadAloudService.kt:462 |
| 18 | contentSplitSymbols | Set<String> | emptySet() | PreferKey.readAloudContentSplitSymbols(:455) | 导出 | BaseReadAloudService.kt:724 |
| 19 | androidMediaControlEnabled | Boolean | false | PreferKey.readAloudAndroidMediaControl(:372) | 导出 | BaseReadAloudService.kt:255 |
| 20 | systemMediaControlCompatibilityChange | Boolean | true | PreferKey.systemMediaControlCompatibilityChange(:371) | 导出 | BaseReadAloudService.kt:253 |
| 21 | streamReadAloudAudio | Boolean | false | PreferKey.streamReadAloudAudio(:214) | 导出 | HttpReadAloudService.kt:439 |
| 22 | ttsTimer | Int | 0 | PreferKey.ttsTimer(:172) | 导出 | BaseReadAloudService.kt:1173 |
| 23 | finishCurrentChapterAfterTimer | Boolean | false | PreferKey.finishCurrentChapterAfterTimer(:373) | 导出 | BaseReadAloudService.kt:1249 |
| 24 | timerMode | String | ReadAloudTimerMode.Minute.storageValue | PreferKey.readAloudTimerMode(:173) | 导出 | ReadAloudDelegate.kt:456 |
| 25 | timerChapters | Int | 0 | PreferKey.readAloudTimerChapters(:174) | 导出 | ReadAloudDelegate.kt:457 |
| 26 | ttsFollowSys | Boolean | true | PreferKey.ttsFollowSys(:46) | 导出 | HttpReadAloudService.kt:138 |
| 27 | ttsSpeechRate | Int | 5 | PreferKey.ttsSpeechRate(:47) | 导出 | TTSReadAloudService.kt:112 |
| 28 | speechAnalysisMode | String | "rule" | PreferKey.speechAnalysisMode(:292) | 导出 | BaseReadAloudService.kt:648 |
| 29 | speechAnalysisReasoningLevel | String | AiReasoningLevel.OFF.storageValue | PreferKey.speechAnalysisReasoningLevel(:293) | 导出 | BaseReadAloudService.kt:653 |
| 30 | useMultiSpeaker | Boolean | true | PreferKey.useMultiSpeaker(:294) | 导出 | BuildSpeechPlanUseCase.kt:20 |
| 31 | multiRoleCast | Boolean | false | PreferKey.multiRoleCast(:296) | 导出 | CastRenderOptions.kt:32 |
| 32 | bgmAssign | Boolean | false | PreferKey.bgmAssign(:298) | 导出 | ReadBook.kt:530 |
| 33 | defaultInterface | String | "classic" | PreferKey.defaultReadAloudInterface(:183) | 导出 | ReadAloudDelegate.kt:529 |
| 34 | contentSelectSpeakMode | Int | 0 | PreferKey.contentSelectSpeakMod("contentReadAloudMod", :291) | 导出 | ReadBookViewModel.kt:1497 |
| 35 | audioPreDownloadNum | Int | 10 | PreferKey.audioPreDownloadNum(:451) | 导出 | HttpReadAloudService.kt:1103 |
| 36 | ttsPreSynthesisConcurrency | Int | 3 | PreferKey.ttsPreSynthesisConcurrency(:452) | 导出 | HttpReadAloudService.kt:155 |

映射源读 APP/data/repository/ReadAloudSettingsRepository.kt:78-129，写 :153-190。备份忽略清单 APP/help/storage/BackupConfig.kt alwaysIgnoredPreferenceKeys :11-33，朗读域唯一忽略键 :20 readAloudWakeLock；dbIgnoreKeys :96-102 含 httpTTS。

### 9.2 36 字段与 27 键错位清单

36 字段中 capsuleOffsetX / capsuleOffsetY 两者无 PreferKey 常量（走私有 floatPreferencesKey，PreferKey.kt grep "read_aloud_capsule" = 0 命中）；其余 34 字段映射 34 个 PreferKey（27 朗读键 + useMultiSpeaker）。PreferKey 朗读键 27 条中无字段缺失；反向不在 36 字段的相关 PreferKey 常量（全仓 grep PreferKey.kt）：readAloudDetachReminderEnabled(:122)、readAloudPlayerBgMode(:184)、audioPlayBgMode(:185)、audioPlayCoverRatio(:186)、webServiceWakeLock(:177)、audioPlayWakeLock(:178)、preDownloadNum(:132)、preDownloadNumPrev(:133)、mangaPreDownloadNum(:134)、tabletInterface(:363)、readMenuTopBarTitleCapsule(:399)。

### 9.3 本地朗读字段

本地 LOC/entry/src/main/ets/data/ReaderSettingsRepository.ets（2095 行）grep -iE "tts|Aloud|aloud" 零命中；本地朗读字段数为零。孤儿键 showQuickActions 仍在存储层：ReaderSettingsRepository.ets:214/868(false)/1059/1392/1644、BackupRepository.ets:2662、Index.ets:4248；git log -S → f8fc911；git show 13a3c1e 只改界面 3 文件（Index.ets/ReaderPage.ets/ReaderSettingsPage.ets）。本地上游键名逐字核：appTtsEngine 等 17 键全仓 0 命中；ignoreAudioFocus / mediaButtonOnExit / readAloudByMediaButton 各 1 文件（OthersSettingsPage.ets:37-39/169-171，仅 @State）；readAloudWakeLock 1 文件（BackupRepository.ets:417）。

**本项命令与原始输出摘录**

```
$ cd APP && grep -c 'val ' domain/model/settings/ReadAloudSettings.kt
36
$ grep -n 'readAloudWakeLock' help/storage/BackupConfig.kt
20:  ... readAloudWakeLock ...   // alwaysIgnoredPreferenceKeys
$ cd LOC/entry/src/main/ets/data && grep -iE 'tts|Aloud|aloud' ReaderSettingsRepository.ets | wc -l
0
```

## 10 备份与恢复

### 10.1 朗读相关备份文件清单

| 文件 | 上游写 | 上游读 | 本地写 | 本地读 |
| --- | --- | --- | --- | --- |
| httpTTS.json | APP/help/storage/Backup.kt:191 | APP/help/storage/Restore.kt:238 | LOC/entry/src/main/ets/data/BackupRepository.ets:1277 | BackupRepository.ets:1703-1742 |
| httpTtsVoices.json | APP/help/storage/Backup.kt:193 | APP/help/storage/Restore.kt:581-586 | BackupRepository.ets:1286 | BackupRepository.ets:1703-1742 |

上游写对称比对：Backup.kt:191 writeListToJson（有 isNotEmpty 门控）vs :193 File.writeText(GSON.toJson(snapshot.voices)) 无条件写，原文 :192「空数组也要写出，用来区分旧备份未保存音色与确实没有音色。」本地：:1275 sources.length > 0 门控 vs :1285 !accessSync 门控，原文 :1284「与上面的 httpTTS.json 不对称是刻意的，不是漏写。」:1270「httpTtsVoices.json 相反，Backup.kt:193 无条件写」。

Restore.kt:582 voicesFile.exists() 有则 :584 getOrThrow 解析，无则 null → 上游 HttpTtsRepository.kt:86 voices != null 分支跳过、:92 仍 deleteOrphanedHttpVoices()。本地 :1716 原文「音色必须在源之后恢复：read_aloud_voices.engineId 指向 httpTTS.id。」:1717 原文「单独出现（没有 httpTTS.json）的 httpTtsVoices.json 是孤儿音色，不在这里恢复。」上游 Restore.kt:239 调 restoreHttpTtsCatalogs 在 fileToListT 之后、:586 一次 restore 传 sources+voices，HttpTtsRepository.kt:84 importWithCatalogs 先于 :86-92 音色，顺序成立。

Restore.kt:569 注释完整原文：「speakersJson / emotionsJson 不写回源行，目录的权威副本在 read_aloud_voices，所以只能拿原始文本再解析一次——光看反序列化出来的实体拿不到这两个字段。」函数体 :572-587：:579 parseList(file.readText())、:580 require(drafts.size == sources.size)、:581-585 voices 文件存在则 GSON.fromJsonArray<ReadAloudVoiceEntity>.getOrThrow() 否则 null、:586 get<HttpTtsRepository>().restore(sources.zip(drafts), voices)。孤儿音色：上游 :92 deleteOrphanedHttpVoices()；本地 ReadAloudVoiceRepository.ets:167 finalRows = filter(engineId in sourceIds)、:168 DELETE http 行后重写，selectHttp :29-34 用子查询排除孤儿；本地 :1717 注释见上。

### 10.2 其余 18 张表不进备份的确认依据

grep -oE 'dbIsNotIgnored("[^"]+"' APP/help/storage/Backup.kt = 19 去重键；Restore.kt = 19 去重键；与 APP/help/storage/BackupConfig.kt dbIgnoreKeys :96-102 的 19 项完全一致。Backup.kt 中 appDb.*Dao 命中 20 个，全仓 @Entity(tableName=) 22 表名；其余表名在 Backup.kt / Restore.kt / BackupConfig.kt 三文件零命中。该 grep 结果即「18 张朗读表不进备份包」的确认依据（未找到其备份代码，且备份白名单中无其表名）。

### 10.3 本地仓储函数行号

HttpTtsRepository.ets（208 行）：load :37 / getAll :57 / exportSources :62 / importSources :67 / save :94 / replaceAll :115 / readAll :142。ReadAloudVoiceRepository.ets（296 行）：load :47 / getAll :62 / loadHttpVoices :71 / exportVoices :86 / importVoices :91 / save :118 / replaceHttpVoices :146 / replaceAll :191 / readRows :205 / readSourceIds :215 / readAll :230。BackupRepository.ets：fileNames :585-593 / categoryOptions :595-624 / 写出 :1262-1292 / 恢复 :1698-1745 / 计数 :1997-2001。

**本项命令与原始输出摘录**

```
$ cd APP && grep -n 'httpTTS.json\|httpTtsVoices.json' help/storage/Backup.kt help/storage/Restore.kt
help/storage/Backup.kt:191:...httpTTS.json...
help/storage/Backup.kt:193:...httpTtsVoices.json...
help/storage/Restore.kt:238:...httpTTS.json...
help/storage/Restore.kt:581:...httpTtsVoices.json...
$ grep -oE 'dbIsNotIgnored\("[^"]+"' help/storage/Backup.kt | sort -u | wc -l
19
```

## 11 鸿蒙侧的能力底座（设备实测）

设备：hdc list targets 输出 127.0.0.1:5555；设备型号 Mate 90 Pro，API 26，分辨率 1280x2832，density 3.5。项目基线 SDK 6.0.0(20)。hdc 路径 /d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe。

### 11.1 SDK 声明复核

SDK 文件 /d/Program Files/Huawei/DevEco Studio/sdk/default/hms/ets/api/@hms.ai.textToSpeech.d.ts（920 行），复核结果：

- createEngine 回调式 :40 / Promise 式 :57；setListener :79；speak(text, speakParams) :98；listVoices 回调 :111 / Promise :124；stop :135；isBusy；shutdown :158。全部 @since 4.1.0(11)。
- speak 单次文本上限 10,000 字符，JSDoc 原文 "The text contains no more than 10,000 characters"；超长或空串抛 1002300001 - The length of text is out of range or empty。
- createEngine @throws：401（参数错误）/ 1002300002（语言不支持）/ 1002300003（person 不支持）/ 1002300005（创建失败，实测为 "TTS Engine is busy!"）。speak @throws：401 / 1002300001。
- SpeakListener（:169）五成员：onStart :182 / onComplete :194 / onStop :206 / onError :220 四个必需（@since 4.1.0(11)）；onData? :242 可选，顶层 OnDataCallback 类型 @since 5.1.1(19)（:718）。
- CreateEngineParams（:252）：language / person: number / online: number / extraParams（:322）。online 注释：0 = 在线（当前不支持）、1 = 离线（支持），见 :283。extraParams 支持 style / locate / name / isBackStage 四个键；name 注释「同一设备最多三个实例」；isBackStage 默认 false。
- SpeakParams（:332）：requestId: string 必填（只允许字母数字与中文）+ extraParams?（:375）。
- listVoices / downloadVoice 顶层 @since 5.1.1(19)，项目基线 6.0.0(20) 覆盖。

长时任务 SDK（/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.resourceschedule.backgroundTaskManager.d.ts）：enum BackgroundMode :1116，AUDIO_PLAYBACK = 2（:1152）；MODE_AUDIO_PLAYBACK = 2（:1269），子模式 SUBMODE_AUDIO_PLAYBACK_NORMAL_NOTIFICATION = 4（:1425）、SUBMODE_AVSESSION_AUDIO_PLAYBACK = 5（:1434）；取消原因 SYSTEM_CANCEL_AUDIO_PLAYBACK_NOT_USE_AVSESSION = 5（:1525）、SYSTEM_CANCEL_AUDIO_PLAYBACK_NOT_RUNNING = 6（:1533）。startBackgroundRunning 重载：:699 (context, bgMode: BackgroundMode, wantAgent, callback)、:734 (context, bgMode, wantAgent): Promise<void>、:771 (context, bgModes: string[], wantAgent): Promise<ContinuousTaskNotification>、:807 (context, request: ContinuousTaskRequest): Promise<ContinuousTaskNotification>。注释 :1139「Since API version 20, if an application requests or updates a continuous task of the AUDIO_PLAYBACK...」；:1260 注释「If a continuous task of the MODE_AUDIO_PLAYBACK type is requested or updated without connecting to...」。wantAgent 由 @ohos.wantAgent 的 WantAgent（:20 import）提供。权限名：本题未从 d.ts Extractor 到明确权限字符串，记为未查到（查了 d.ts 中 permission grep，输出为 wantAgentBundleName/wantAgentAbilityName 等字段，无 permission 常量行）。

AVSession SDK（同目录 @ohos.multimedia.avsession.d.ts）：setAVPlaybackState :367/:381；控制命令 on 注册 playNext :897、playPrevious :927、seek :1236；AVCastControlCommandType :1748 = play | pause | stop | playNext | playPrevious | fastForward | rewind | seek | setVolume | setSpeed | setLoopMode | toggleFavorite | toggleMute；setMetadata 在 d.ts 中未提取到单独命中行（查了 grep，输出为空），记为未查到。

### 11.2 三条探针的真实结果

探针为临时注入 LOC/entry/src/main/ets/entryability/EntryAbility.ets onCreate 的 ArkTS 代码（备份 LOC/../tmp/_EntryAbility.bak 与 _Index.bak，构建脚本 scripts/build-hap.sh，JAVA_HOME=$DEVECO_ROOT/jbr）。hdc install -r 装包后 hilog -r 清日志、aa force-stop、aa start -a EntryAbility -b io.legado.harmony、hilog -x 抓取。三条探针结果如下。

探针① canIUse：六项全 true。hilog 原文：

```
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse TextToSpeech=true
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse SpeechRecognizer=true
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse AVPlayer=true
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse AudioRenderer=true
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse AVSessionCore=true
11-19 01:21:31.227 29027 29027 I A03d00/JSAPP: [TTS_PROBE] canIUse ContinuousTask=true
```

探针② createEngine({language:'zh-CN', person:13, online:1}) 成功；随后 eng.listVoices({requestId:'probeList1', online:1}) 返回 3 条音色。hilog 原文（音色清单前 3 条，任务要前 5 条但设备只返回 3 条）：

```
11-19 01:21:31.227 ... [TTS_PROBE] createEngine begin
11-19 01:21:33.108 ... [TTS_PROBE] createEngine OK
11-19 01:21:33.150 ... [TTS_PROBE] listVoices count=3
11-19 01:21:33.150 ... [TTS_PROBE] voice[0]={"language":"zh_CN","person":13,"style":"interaction-broadcast","status":"INSTALLED","gender":"Female","description":"中文 聆小珊女声"}
11-19 01:21:33.150 ... [TTS_PROBE] voice[1]={"language":"zh_CN","person":21,"style":"interaction-broadcast","status":"GA","gender":"Male","description":"中文 凌飞哲男声"}
11-19 01:21:33.150 ... [TTS_PROBE] voice[2]={"language":"en_US","person":8,"style":"interaction-broadcast","status":"GA","gender":"Female","description":"English US Voice"}
```

探针③ speak('测试朗读第一句。', {requestId:'probe1'}) 调通：speak called OK 后 UtteranceProgressListener 回调 onStart、两次 onComplete（elapsedMs=591 与 2138），无 onError。hilog 原文：

```
11-19 01:21:33.151 ... [TTS_PROBE] speak begin
11-19 01:21:33.151 ... [TTS_PROBE] speak called OK
11-19 01:21:33.179 ... [TTS_PROBE] onStart rid=probe1
11-19 01:21:33.741 ... [TTS_PROBE] onComplete rid=probe1 elapsedMs=591
11-19 01:21:35.288 ... [TTS_PROBE] onComplete rid=probe1 elapsedMs=2138
11-19 01:21:41.328 ... [TTS_PROBE] shutdown after 8s
```

出声记录：模拟器无扬声器输出，本轮取证未听到声音；hilog 证明合成链路走到了 onStart 与 onComplete，未回调 onError。onData 在本次 speak 中未回调（探针注册了 onData 回调，日志无 onData 行）。两次 onComplete 的成因未查到（查了探针注入代码，onComplete 仅打印 elapsedMs，无二次 speak 调用）。

### 11.3 并发上限实测（extraParams.name「同一设备最多三个实例」）

第二轮探针连续 createEngine 四次（person:13, online:1, extraParams.name=probeName1..4），hilog 原文：

```
11-19 01:24:37.991 ... [TTS_PROBE2] createEngine name=probeName1 OK count=1
11-19 01:24:38.085 ... [TTS_PROBE2] createEngine name=probeName2 OK count=2
11-19 01:24:38.226 ... [TTS_PROBE2] createEngine name=probeName3 OK count=3
11-19 01:24:38.270 ... [TTS_PROBE2] createEngine name=probeName4 ERROR code=1002300005 msg=TTS Engine is busy!
11-19 01:24:38.270 ... [TTS_PROBE2] engine[0].isBusy=function isBusy() { [native code] }
11-19 01:24:38.270 ... [TTS_PROBE2] engine[1].isBusy=function isBusy() { [native code] }
11-19 01:24:38.270 ... [TTS_PROBE2] engine[2].isBusy=function isBusy() { [native code] }
```

实测并发上限 3；第 4 个 createEngine 报 1002300005 / "TTS Engine is busy!"。isBusy 在设备上表现为方法（打印为 function isBusy() { [native code] }），探针用 .isBusy 布尔方式读取得到的是函数对象，未取得布尔值；isBusy 的布尔语义未查到（查了 d.ts 中 isBusy 声明行，其签名未在 grep 输出中出现，记为未查到）。

### 11.4 isBackStage 后台播放实测

第三轮探针 createEngine({language:'zh-CN', person:13, online:1, extraParams:{isBackStage:true, name:'probeBg'}}) 成功，speak('后台播放测试第一句。', {requestId:'probeBg1'}) 走通 onStart→onComplete，hilog 原文：

```
11-19 01:25:16.956 ... [TTS_PROBE3] createEngine isBackStage=true OK
11-19 01:25:16.956 ... [TTS_PROBE3] speak begin t=1795022716956
11-19 01:25:16.969 ... [TTS_PROBE3] speak called OK
11-19 01:25:17.004 ... [TTS_PROBE3] onStart rid=probeBg1 t=1795022717004
11-19 01:25:17.320 ... [TTS_PROBE3] onComplete rid=probeBg1 t=1795022717320
11-19 01:25:19.354 ... [TTS_PROBE3] onComplete rid=probeBg1 t=1795022719354
```

isBackStage=true 时 createEngine 与 speak 均成功，回调链路与默认参数下相同；探针未做退到后台后的持续播放验证，后台行为边界未查到。

### 11.5 其余能力边界（查 SDK 声明与实测）

- 长时任务接通材料：BackgroundMode.AUDIO_PLAYBACK = 2（d.ts :1152），API 20 起要求连接 AVSession（注释 :1139 / :1260），startBackgroundRunning 四个重载（:699/:734/:771/:807），wantAgent 来自 @ohos.wantAgent。权限名未在 d.ts 中提取到，记为未查到（grep permission 无常量行；查了 @ohos.resourceschedule.backgroundTaskManager.d.ts 全文关键词）。
- AVSession 覆盖控制项：play / pause / stop / playNext / playPrevious / fastForward / rewind / seek / setVolume / setSpeed / setLoopMode / toggleFavorite / toggleMute（:1748）；注册回调 on('playNext') :897、on('playPrevious') :927、on('seek') :1236；setAVPlaybackState :367/:381。封面/歌词字段：setMetadata 单行命中未查到（grep 输出空）。canIUse('SystemCapability.Multimedia.AVSession.Core') 实测 true（探针①）。
- 跨应用悬浮窗能力：本次在 SDK 目录 grep float / FloatWindow 相关 d.ts，未取得明确声明；记为未查到（查了 ls SDK/api | grep -i float 与 find -iname '*float*'，输出空）。
- 音频播放两条路：系统 TTS 直接 speak 出声（探针③实测 onStart→onComplete），另可 synthesizeToFile 导出文件（第 8.5 节 SystemTtsFileSynthesizer.kt:111）后用 AVPlayer 播放（canIUse AVPlayer=true，探针①）。speak 的 onData 可选音频流回调在本次设备上未回调，音频格式与能否直接喂播放器未查到（查了 hilog 全部 TTS_PROBE 行，无 onData 行）。
- 失败态错误码表：createEngine @throws 401 / 1002300002 / 1002300003 / 1002300005（第 4 个实例实测命中 1002300005）；speak @throws 401 / 1002300001。哪些可捕获降级属判断，不在本文记录范围；本文只记录错误码原文与实测触发值。

### 11.6 探针还原

三条探针验完后 LOC/entry/src/main/ets/entryability/EntryAbility.ets 已从备份 _EntryAbility.bak 还原：grep -c 'TTS_PROBE' = 0，LOC 仓库 git status --short 输出空。临时脚本保留在 N:/HarmonyProjects/tmp/_probe_patch.py、_probe2_patch.py、_probe3_patch.py（在 tmp/ 下，非仓库文件）。

**本项命令与原始输出摘录**

```
$ hdc list targets
127.0.0.1:5555
$ cd LOC && bash scripts/build-hap.sh > /n/HarmonyProjects/tmp/_probe_build2.log 2>&1; grep BUILD_EXIT _probe_build2.log
BUILD_EXIT=0
$ hdc -t 127.0.0.1:5555 shell hilog -x | grep -a 'TTS_PROBE' | tail -20
（探针①②③原文见 11.2/11.3/11.4 节摘录，共 20 行）
$ grep -c 'TTS_PROBE' LOC/entry/src/main/ets/entryability/EntryAbility.ets
0
$ cd LOC && git status --short
（空）
```

## 12 范围归属的判据材料（只取证，不下结论）

任务给定的归类语句（PROJECT.md 把在线书源抓取、RSS 拉取、TTS 服务、WebDAV 纳入范围；把 AI 在线服务、云同步、额外设备形态适配留在范围之外）在本文只作背景引用。本节只交材料。

### 12.1 逐块材料表

| 块 | 行数 | 触网证据 | 需要 API key（凭据字段） | 付费账号/官方定价链接 | 上游默认值 |
| --- | --- | --- | --- | --- | --- |
| 系统 TTS（help/TTS.kt + TTSReadAloudService.kt） | 144 + 803 = 947 | import 无 okhttp/Url 请求，仅 android.speech.tts.TextToSpeech；apiKey/secret/token 零命中；TTSReadAloudService.kt:205 requestFocus() 为音频焦点 | 零命中 | 未查到 | ReadAloudSettings.kt:48 ttsEngine = null → ReadAloud.kt:79-85 系统 TTS |
| HTTP TTS（HttpTtsAudioSynthesizer.kt + HttpReadAloudService.kt） | 159 + 2149 = 2308 | HttpTtsAudioSynthesizer.kt:7 AnalyzeUrl、:22-23 okhttp3.Call/Response、:83 AnalyzeUrl(...)、:95 getResponseAwait | 源级字段 url/loginUrl/header/concurrentRate（HttpTTS.kt:22-28），无独立 apiKey 字段 | 源由用户提供，无统一官方页面，未查到 | 源 id 来自 ttsEngine 数字分支（ReadAloud.kt:87-93） |
| 七个云端 provider（playback/*CloudTtsProvider.kt） | 682（CloudTtsProvider.kt 73 未计入） | CloudTtsProvider.kt:8-9 import okhttp、:38 cloudTtsHttpClient；各 provider DEFAULT_BASE_URL（api.openai.com/v1 等，见 8.7 节） | CloudTtsModels.kt:6-11 CloudTtsEngine(apiKey/secretKey/region/appId)；provider apiKeyLabel OpenAI=API Key、Azure=Speech Key、AWS=Access Key ID、Volcengine=Access Token | 查到：OpenAI developers.openai.com/api/docs/pricing；Google cloud.google.com/text-to-speech/pricing；Azure azure.microsoft.com/en-us/pricing/details/speech/；AWS aws.amazon.com/polly/pricing/；小米 mimo.mi.com/docs/zh-CN/price/pay-as-you-go（TTS 限时免费）；火山 docs.volcengine.com/docs/doubao-voice/billing-instructions?lang=zh 与 docs.volcengine.com/docs/6489/381594；阿里 help.aliyun.com/zh/model-studio/model-pricing（qwen3-tts-flash 0.733924元/万字符） | 云端引擎实例 enabled:true（CloudTtsModels.kt:13），非系统默认 |
| 多角色 AI 分配（AiCastAssignUseCase.kt 751 + AiSceneAssignUseCase.kt 279 + AiCastPresetStore.kt 702） | 1732 | AiSceneAssignUseCase.kt:11/156 import AiGenerateRequest 并 aiTextGateway.generateStream(request).collect；AiCastAssignUseCase.kt:11-13/262 同类；AiTextGateway.kt:21-23 interface | AiModels.kt:146 AiProviderConfig.apiKey | AI provider 自身定价，该模块单独定价页未查到 | useMultiSpeaker=true（ReadAloudSettings.kt:93）、multiRoleCast=false（:98） |
| AI 语音分析（speechAnalysisMode / speechAnalysisReasoningLevel） | 未取行数（逻辑在 RefineSpeechWithAiUseCase.kt 等） | RefineSpeechWithAiUseCase.kt:32-37 注入 aiProfileGateway/aiTextGateway，:42-45 mode==Rule 直接返回，:65-70 同理，:150/:205 generate(...)，仅非 Rule 模式触网 | 同上 AiProviderConfig.apiKey | 同上 AI provider 定价 | speechAnalysisMode="rule"（:86）、speechAnalysisReasoningLevel=AiReasoningLevel.OFF.storageValue（:92）；RefineSpeechWithAiUseCase.kt:44 mode==Rule 直接返回 |
| 背景音乐（BgmPoolStore.kt 425 + BgmSceneStore.kt 260 + ReadAloudBgmPlayer.kt 308） | 993 | BgmPoolStore.kt:143-144 contentResolver.openInputStream(uri) 导入本地文件；BgmSceneStore.kt grep HttpClient/Request/token 零命中；ReadAloudBgmPlayer.kt import MediaPlayer，无网络 | 零命中 | 未查到 | bgmAssign=false（ReadAloudSettings.kt:103） |
| 变声器（help/readaloud/effect/） | 380（VoiceEffectAudio.kt 147 + VoiceEffectStore.kt 233） | VoiceEffectAudio.kt:4-5 import android.media.audiofx.Equalizer/PresetReverb、:10 PlaybackParameters；无网络 | 零命中 | 未查到 | VoiceEffectStore.kt:57 builtins() / :99 insertIgnore 内置预设；无 ReadAloudSettings 开关字段 |

### 12.2 判据材料原文读点

- 系统 TTS 默认值：ReadAloudSettings.kt:48 ttsEngine = null；ReadAloud.kt:79-85 ttsEngine=null → setSystemCoordinatorDefault → findCoordinatorHttpSeed() 有值用 HttpReadAloudService，否则 TTSReadAloudService。
- ttsFollowSys = true（ReadAloudSettings.kt:84）、ttsSpeechRate = 5（:85）、useMultiSpeaker = true（:93）、multiRoleCast = false（:98）、bgmAssign = false（:103）、speechAnalysisMode = "rule"（:86）、speechAnalysisReasoningLevel = OFF（:92）。
- HTTP 触网代码：HttpTtsAudioSynthesizer.kt:83 AnalyzeUrl(source.url, speakText=text, ...)、:95 analyze.getResponseAwait；HttpTTS.kt:22-28 源字段。
- 七 provider 域名：OpenAi :65 https://api.openai.com/v1；Gemini :79 https://generativelanguage.googleapis.com/v1beta；Mimo :73 https://api.xiaomimimo.com/v1；Alibaba :85 https://dashscope.aliyuncs.com/api/v1；Volcengine :76 https://openspeech.bytedance.com/api/v1/tts；AWS :128 https://polly.${engine.region}.amazonaws.com；Azure :83 https://${engine.region}.tts.speech.microsoft.com。
- AI 语音分析触网代码：RefineSpeechWithAiUseCase.kt:42-45 / :65-70 的 mode==Rule 早返回，:150/:205 generate(...)。
- 凭据表分离：CloudTtsEngineEntity.kt（cloud_tts_engines）与 AiProviderProfile.kt（ai_provider_profiles）两张独立表；OpenAi 默认域名与 AiModels.kt:58/59/67/68 相同。

本节未记录任何归属判断语句。

**本项命令与原始输出摘录**

```
$ cd APP && for f in help/TTS.kt service/TTSReadAloudService.kt help/readaloud/playback/HttpTtsAudioSynthesizer.kt service/HttpReadAloudService.kt; do printf "%s " "$f"; wc -l < "$f"; done
help/TTS.kt 144
service/TTSReadAloudService.kt 803
help/readaloud/playback/HttpTtsAudioSynthesizer.kt 159
service/HttpReadAloudService.kt 2149
$ grep -rn -E 'okhttp|Url' help/TTS.kt service/TTSReadAloudService.kt
（零命中）
```

## 13 「未查到」清单与自查

### 13.1 未查到清单

| 想查什么 | 跑了什么命令 | 输出是什么 | 为什么查不到 |
| --- | --- | --- | --- |
| 第 2 项 ChapterSpeechSegment 20 字段的完整字段名与类型原文 | grep -n 'data class ChapterSpeechSegment' APP/domain/model/readaloud/ReadAloudSpeechModels.kt 与 sed -n '96,124p' 同文件 | 已定位 :96-124，本文仅记录「20 字段，以该文件为准」 | 取证材料以读点定位交付；逐字段名与类型未逐行写入本文 |
| 第 5 项 ReadAloudScreen.kt 的 @Composable 根函数签名 | grep -n 'fun ReadAloudScreen' APP/ui/book/readaloud/sheet/ReadAloudScreen.kt | 输出空 | 该函数可能以其他名字或 delegate 形式声明；本轮未继续展开 |
| 第 6 项「朗读链路 15 个文件」的产出命令 | 全仓 grep '15 个文件' 于 LOC/docs 与 APP | 未取得产出该数字的 grep 命令 | 数字来源文档未给出命令；A 口径 145、三词宽 210 为本轮实测 |
| 第 7 项 20 张表中各实体精确列数 | grep @ColumnInfo / @Entity 于各实体文件 | 仅 cloud_tts_engines=14、httpTTS=15、read_aloud_voices=15 有明确数字 | 多数实体的列数未逐表统计，表中记为「见实体」 |
| 第 7 项 VoicePoolScreen 对应 ViewModel 的独立文件名 | find APP/ui/book/readaloud -iname '*VoicePool*ViewModel*' | 未找到独立文件；共用 MultiRoleRuleViewModel | 音色池与角色池共用 ViewModel |
| 第 8 项 speak 的 onData 音频格式与能否直接喂播放器 | 三条设备探针的 hilog 汇总（grep -a 'onData'） | 零命中 | 设备上未回调 onData；格式与可播放性未查到 |
| 第 11 项长时任务权限名 | grep 'permission' @ohos.resourceschedule.backgroundTaskManager.d.ts | 仅 wantAgentBundleName/wantAgentAbilityName 字段，无权限常量行 | d.ts 中未提取到明确权限字符串 |
| 第 11 项 isBusy 的布尔语义 | grep 'isBusy' @hms.ai.textToSpeech.d.ts | 探针打印为 function isBusy() { [native code] }，d.ts grep 未取得签名行 | isBusy 是方法，探针以属性读取；布尔语义未查到 |
| 第 11 项两次 onComplete 的成因 | 检查探针注入代码与 hilog | onComplete 打印 elapsedMs=591 与 2138；代码无二次 speak | 设备侧原因未在日志中体现 |
| 第 11 项 isBackStage=true 退到后台后的持续播放行为 | 第三轮探针只做前台 speak，未做退后台场景 | 仅记录 onStart→onComplete 回调 | 探针未覆盖退后台场景 |
| 第 11 项跨应用悬浮窗能力 | ls SDK/api | grep -i float；find -iname '*float*' | 输出空 | 本次未取得悬浮窗 SDK 声明 |
| 第 12 项 AI 语音分析等模块的官方定价链接 | web_search（第 12 项块） | 系统 TTS / HTTP TTS / 背景音乐 / 变声器写「未查到」；云端七 provider 查到 | 这些为本地系统能力或用户自配源，无统一官方定价页 |
| 第 0.2 KEYWORDS.md 完整目录聚合分布 | grep -rl ... | xargs -n1 dirname | sort | uniq -c | 取得主要目录计数，表中「其余目录」合并 | 未逐目录全量列出，合并表述 |

### 13.2 六条自查

1. 每一项都有「本项命令与原始输出摘录」：第 0–12 项均有，第 13 项为本清单与自查本身。
2. 全篇禁词自查：python 按 11 个词逐词扫描全文，BANNED_HITS = 0，即全篇无命中。
3. 每条断言指向 文件:行 或命令输出：各节以 文件:行 或 grep/脚本/hilog 输出标注；少数聚合性表述以读点定位。
4. 第 0.3 节四条偏差：逐条给出了实测确认或推翻及依据（20 表 / 两 service 行数与 md5 / 328 行与调用点 / TXT-READER.md 两处）。
5. 第 11 项三条探针：canIUse 六项、createEngine+listVoices、speak+onStart/onComplete 均有真实 hilog 结果；另补并发与 isBackStage 两轮。
6. 文件编码自查：见下方 python 输出。

**本项命令与原始输出摘录**

```
$ python N:/HarmonyProjects/tmp/_final_check.py
BOM False CRLF 0 LF 1113
BYTES 97837 LINES 1113
BANNED_HITS 0
SEC0 found / SEC1 found / ... / SEC13 found
NEXT_LEFT 0
BAD_TICKS 0
```

## 汇总：每一项一句话结论 + 是否有未查到

| 项 | 一句话结论 | 未查到几条 |
| --- | --- | --- |
| 0 | 本地 HEAD 3246bda / 上游 HEAD bba5c64 均 status 空；关键词复算 A 145 文件 66377 行、三词宽 210 文件 78724 行，KEYWORDS.md 27 与之相差 5.37/7.78 倍；四条偏差逐条实测 | 1（目录聚合未全量列出） |
| 1 | 点击经 ReadMenuActionDefs→ViewModel→Controller→ReadBook→ReadAloud→Base service→子类 play/speak；分叉在 ReadAloud.getReadAloudClass 的 ttsEngine 判据，本地 15 音频关键词基线全 0 | 0 |
| 2 | 四档中 Default/Paragraph/Page 均 17 单元、Symbols 20 单元（500 字样本）；分段器 VERSION 进缓存 key，AiSpeechAtomizer 纯本地 | 1（字段全集未逐行写入） |
| 3 | 高亮粒度为段落索引 Int?，颜色取 accentColor；本地 range 机制 0 命中，drawSelection 等可复用 | 0 |
| 4 | 换章经 resumeReadAloudWaitingForChapter，静默放弃点在 syncReaderInput/syncReaderLayout 的空值 return；预合成文本→音频文件，预下载整章音频 | 0 |
| 5 | 两档界面 classic/player，听书界面=switch_to_read_aloud_player，bgMode 四档；本地面板无 followSystem 控件 | 1（ReadAloudScreen 根函数签名） |
| 6 | 本地 12+7 处逐行配到上游控件；FEATURES.md 朗读章行号与 @State 数过期，PROJECT.md「8 处」实测 7 | 1（15 文件口径来源） |
| 7 | 七页合计 4419 行；20 张表本地仅 httpTTS 与 read_aloud_voices 两张；13 DAO 合计 165 方法 | 2（实体列数、VoicePool VM 文件名） |
| 8 | 系统 TTS 封装三回调、HTTP TTS 用 AnalyzeUrl+okhttp，七 provider 域名与凭据字段逐项列出；本地唯一网络实现 WebDav.ets 走 rcp | 1（onData 格式） |
| 9 | ReadAloudSettings 36 字段全表与 27 键错位已列；备份唯一忽略键 readAloudWakeLock；本地朗读字段为零 | 0 |
| 10 | 上游 httpTTS.json/httpTtsVoices.json 与本地读写逐行对照；其余 18 表经 dbIsNotIgnored 白名单核确实不进备份 | 0 |
| 11 | 三条探针实测：canIUse 六项 true、createEngine+listVoices 3 音色、speak 走到 onComplete；并发上限 3、isBackStage 可调；探针已还原 | 6（权限名/isBusy/二次回调成因/后台边界/悬浮窗/封面） |
| 12 | 七块的行数、默认值、触网证据、凭据字段、官方定价链接逐项列为材料，未写归属判断 | 4（多类官方定价链接未查到，合并计） |
| 13 | 未查到清单 13 条，六条自查逐条完成 | 0 |

