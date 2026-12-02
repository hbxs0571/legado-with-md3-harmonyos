# 朗读（TTS）实现任务书

## 性质

这是一份**实现任务书**。你按批改代码、构建、上机验证、单独提交。

**用户口径（m51865 之后）：怎么还原上游怎么来。** 所以分批顺序、界面形态、字段命名、占位替换，一律以上游 `N:\HarmonyProjects\legado-with-MD3` 为准。上游有的就照做，上游没有的不自己发明。

**但平台做不到的必须如实标注**，不许为了「看起来对齐上游」造一个拨了没反应的控件。第 2 节那张表里写「不能调」的三行是硬限制，读到那里先确认。

## 开工第一件事

读这三份，按顺序：

1. `N:/HarmonyProjects/tmp/readaloud-evidence.md` —— 1,112 行取证材料，13 项。**这是唯一事实来源**，本文所有上游行号都出自它。
2. `N:/HarmonyProjects/tmp/readaloud-judge.md` —— 判断段结论，含「能做/不能做/降级做」三张表。
3. 本文第 2 节「平台能力边界」。**先读这一节再动手**，它决定后面每一批能走到哪。

然后确认基线：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log --oneline -1        # 应为 3246bda 或其后
git status --short          # 应为空（tmp/ 已被 .gitignore 忽略）
```

上游：`N:\HarmonyProjects\legado-with-MD3`，HEAD `bba5c64`，源码前缀 `app/src/main/java/io/legado/app/`。

## 平台的硬边界（先读，别在这三处反复试）

下面每一条都是**实测或读 SDK 声明得出的**，不是推断。

| 能力 | 结论 | 证据 |
| --- | --- | --- |
| 系统 TTS 出声 | **能** | 探针 `onStart → onComplete`，elapsedMs 591 / 2138，无 onError |
| 系统 TTS 引擎数 | **最多 3 个** | @hms.ai.textToSpeech.d.ts 第 362 行 注释原文「A maximum of three instances are supported for all apps on the same device」；探针第 4 个报 `1002300005 TTS Engine is busy!` |
| 系统 TTS **调语速** | **做不到** | `TextToSpeechEngine` 全部方法只有 7 个：`setListener :79` / `speak :98` / `listVoices :111` `:124` / `stop :135` / `isBusy :149` / `shutdown :158`。**没有 setSpeechRate，没有 setPitch，没有 setVolume** |
| 系统 TTS **调音量** | **做不到** | 同上；`SpeakParams.extraParams` 只认 `style` / `locate` / `name` / `isBackStage` 四键（`:344-375`） |
| 系统 TTS 音色条数 | **3 条** | 探针 `listVoices`：中文聆小珊女声 person:13 / 中文凌飞哲男声 person:21 / English US Voice person:8 |
| 系统 TTS 在线音色 | **不支持** | `CreateEngineParams.online`：0 = 在线（当前不支持）/ 1 = 离线（支持） |
| 系统 TTS 单次文本上限 | **10,000 字符** | `speak` JSDoc；超长抛 `1002300001` |
| 系统 TTS 出音频文件 | **做不到** | 引擎无 synthesize-to-file 方法；`onData` 是可选成员且设备实测**未回调** |
| AVPlayer 调速 | **能**，10 档 | @ohos.multimedia.media.d.ts 第 3114 行 `setSpeed(speed: PlaybackSpeed)`；枚举 `:6243-6380`：0.125 / 0.25 / 0.5 / 0.75 / 1.0 / 1.25 / 1.5 / 1.75 / 2.0 / 3.0 |
| AVPlayer 音量 | **能** | `:2363 setVolume(volume: number)` |
| AVPlayer 定位 | **能** | `:2350 seek(timeMs: number, mode?: SeekMode)` |
| AudioRenderer 变速 | **能**，0.25–4.0 连续 | @ohos.multimedia.audio.d.ts 第 6344 行 `setSpeed(speed: number)`，注释原文「Playback rate, which ranges from 0.25 to 4.0」 |
| 音频均衡/混响/变声 | **平台没有** | 全 SDK `grep 'class AudioEqualizer\|interface AudioEqualizer\|AudioEffectType'` **零命中**；`AudioEffectMode` 只有 `EFFECT_NONE=0` / `EFFECT_DEFAULT=1`（`:7852` 起） |
| 后台长时任务 | **能** | 权限 `ohos.permission.KEEP_BACKGROUND_RUNNING`，`PermissionDefinitions.json` 实测 `level=normal grant=system_grant since=8` |
| 后台播放须连 AVSession | **是（API 20 起）** | @ohos.resourceschedule.backgroundTaskManager.d.ts 第 1139 行：「if an application requests or updates a continuous task of the AUDIO_PLAYBACK type without connecting to AVSession, a notification will appear in the notification panel」 |
| AVSession 元数据 | **能** | @ohos.multimedia.avsession.d.ts 第 313 / 328 行 `setAVMetadata`，接口 `AVMetadata :2972` |
| 跨应用悬浮窗 | **三方应用做不到** | `SYSTEM_FLOAT_WINDOW` 等级 **system_basic**（SDK 的 PermissionDefinitions.json 第 615 行）；`USE_FLOAT_BALL` 同为 system_basic；`FLOAT_VIEW` 要 **26.0.0**（基线 20 用不了） |

### 这三条决定了三处「不能照上游做」

**① 语速滑杆**：上游 `ttsSpeechRate` 是 0..80，`TTSReadAloudService.kt:58` 算 `(值+5)/10` 得 0.5–8.5 倍速传给 `setSpeechRate`。本地系统 TTS **没有这个接口**。

处理方式：**字段保留**（备份互通要写 `ttsSpeechRate`），**滑杆保留**（不然设置页比上游少一行），但松手时**不假装生效**——把值存进去，界面上在滑杆下方加一行说明「系统朗读不支持调速，此设置用于 HTTP 朗读源」。不许写 `onUnavailableAction('尚未迁移')`，那是占位态。

**② 胶囊**：上游是系统悬浮窗，退出阅读器仍可见。本地只能做**应用内浮层**。视觉照上游做，但退出阅读器就没了。这个限制写进 `docs/KNOWN-ISSUES.md`，不要假装对齐。

**③ 变声器**：上游靠 `android.media.audiofx.Equalizer` / `PresetReverb`（`VoiceEffectAudio.kt:4-5`）。鸿蒙没有音频效果 API。`AppReadAloudSettingsPage.ets:47` 那行保留，但点开要说清「平台不支持音频效果」，不要做一个空页面。

## 通用规矩（每批都适用）

1. **一次只做一批**。构建 + 装包 + 上机 + 单独提交，四件事都完才算这批做完。
2. **不许写「已完成」「已对齐上游」「已验证」**。要写具体现象：「点播放后 3 秒内出声」「底栏五项都可点」。
3. `git add` 只写显式路径，**绝不用 `-A`**——工作区里可能有别的会话的 `tmp/`。
4. **换行符按原样**。开工前 `git ls-files --eol <file>` 确认，改完保持。`ReaderPage.ets` / `ReaderCanvasSurface.ets` / `Index.ets` 都是 `i/lf w/crlf`，写回要用 CRLF。
5. **同一文件不要混用 python 脚本与 `edit` 工具**（先用脚本改、紧接着用 edit 会报 `FS_STALE_VERSION`，这是历史 101 次编辑失败的主因）。
6. **新增设置键要改五处**（照本地 `reader/ReaderCanvasStyleCodec.ets` 的既有范式）：interface 加字段 / `DEFAULT_*` 给默认值 / `load()` 读 / `save()` 写 / `toAndroidValues()` 与 `mergeAndroidValues()` 做备份映射。
7. **新增表要改三处**（`data/RdbSchema.ets`）：`create*` 常量 + 追加进 `allStatements`（`:575` 附近那个数组）+ `version` 加一（`:17`）。列是后加的用 `ensure()` 里的幂等 `ALTER`（现有 `books.format` / `highlightRules.borderColor` 两个先例，靠吞 `duplicate column` 做到幂等）。
8. **构建**：`bash scripts/build-hap.sh`。首次可能报 `hvigor ENOENT`（假失败，重跑即过）。装包 `hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap`（**cwd 必须在仓库根，用相对路径**，绝对路径会被拼错）。
9. **上机验证要有证据**：截图存 `N:/HarmonyProjects/tmp/shots/`，或 `hilog` 摘录。模拟器无扬声器输出属正常，那就用 `hilog` 证明代码走到了 `onComplete`——这不叫「验过出声」，报告里要写「模拟器无音频输出，合成链路走到 onComplete」。

## 分批总表

九批。前八批是功能，第九批是收口。每批都独立可交付。

| 批 | 内容 | 依赖 | 能验收什么 |
| --- | --- | --- | --- |
| 1 | 朗读偏好仓库 + 数据模型补列 | 无 | 存取值往返、单测 |
| 2 | 正文切段器（四档） | 批 1 | 500 字样例切出 17/17/17/20 单元 |
| 3 | 系统 TTS 封装 + 串行播放链 | 批 1、批 2 | 点播放能听见（模拟器看 hilog） |
| 4 | 朗读位置回写 + 正文高亮 | 批 3 | 朗读时当前段有底色，翻页跟着走 |
| 5 | 朗读面板（12 处占位替换） | 批 3 | 面板五格可用、上一句/暂停/停止都生效 |
| 6 | 朗读胶囊 | 批 3 | 胶囊出现、可收起、可拖 |
| 7 | 后台长时任务 + AVSession | 批 3 | 退后台继续念、通知栏有控制 |
| 8 | HTTP TTS 源与音色目录 | 批 1、批 3 | 配一个源、选音色、能念 |
| 9 | 代码级对齐上游（语义、边界、注册表） | 批 1–8 | 逐节核对，见第九批 |

**为什么 9 不是 8**：第 8 批只把 HTTP 源跑通；上游在 `HttpReadAloudService.kt`（2,149 行）里有大量行为——缓存 key、并发限流、流式播放、预合成、预下载、章节切换。这些不放进第 8 批，因为第 8 批已经够大。第 9 批按**判定表**逐条处理：能做到的做，做不到的上报，不做的写理由。

## 批 1：朗读偏好仓库 + 数据模型

### 1.1 要建什么

新文件 `entry/src/main/ets/data/ReadAloudSettingsRepository.ets`。照 `data/ReaderSettingsRepository.ets` 的既有范式写，不要另起一套：

- 偏好名 `legado_read_aloud_settings`（`ReaderSettingsRepository.ets:782` 是 `private static readonly preferenceName`，照抄结构）。
- `static async load(context: Context): Promise<ReadAloudSettingsSnapshot>`
- `static save(context: Context, settings: ReadAloudSettingsSnapshot): Promise<void>`，内部走 `saveQueue` 串行（`:783` 范式）。

### 1.2 字段：只做本地能消费的子集

上游 `ReadAloudSettings` 36 个字段（全表见 `readaloud-evidence.md` 9.1 节）。**本批只建下面 14 个**，其余等对应批次再加：

| 字段 | 类型 | 默认值 | 上游 PreferKey | 本批是否消费 |
| --- | --- | --- | --- | --- |
| `ttsSpeechRate` | number | 5 | `ttsSpeechRate` `:47` | 批 8（HTTP 源） |
| `ttsFollowSys` | boolean | true | `ttsFollowSys` `:46` | 批 8 |
| `ttsParagraphInterval` | number | 0 | `ttsParagraphInterval` `:453` | 批 3（段落间隔） |
| `contentSplitMode` | string | `'default'` | `readAloudContentSplitMode` `:454` | 批 2 |
| `contentSplitSymbols` | string | `''` | `readAloudContentSplitSymbols` `:455` | 批 2 |
| `useMultiSpeaker` | boolean | true | `useMultiSpeaker` `:294` | 批 2 |
| `showReadAloudCapsule` | boolean | true | `showReadAloudCapsule` `:181` | 批 6 |
| `capsuleAutoCollapse` | boolean | true | `capsuleAutoCollapse` `:182` | 批 6 |
| `capsuleOffsetX` | number | 0 | 无 PreferKey，键名 `read_aloud_capsule_offset_x` | 批 6 |
| `capsuleOffsetY` | number | 0 | 无 PreferKey，键名 `read_aloud_capsule_offset_y` | 批 6 |
| `ttsTimer` | number | 0 | `ttsTimer` `:172` | 批 5（定时） |
| `timerMode` | string | `'minute'` | `readAloudTimerMode` `:173` | 批 5 |
| `timerChapters` | number | 0 | `readAloudTimerChapters` `:174` | 批 5 |
| `defaultInterface` | string | `'classic'` | `defaultReadAloudInterface` `:183` | 批 5 |

**键名必须逐字对齐上表第四列**（备份互通要求）。`capsuleOffsetX/Y` 是唯一两个例外——上游它们走私有 `floatPreferencesKey`，本地照抄键名字符串即可。

### 1.3 备份映射

`BackupRepository.ets` 已经读写 `httpTTS.json` 与 `httpTtsVoices.json` 两个文件（`:589` 文件名列表 / `:615` 类别项 / `:1270-1290` 写出 / `:1703-1745` 恢复），**本批不动这两个**。本批只需保证新仓库的 14 个键在 `config.xml` 里能读写——照 `data/ReaderSettingsRepository.ets` 现有的 `toAndroidValues()` / `mergeAndroidValues()` 做法加进去。

注意上游只有**一个**朗读键不进备份：`readAloudWakeLock`（`BackupConfig.kt:20`）。本批这 14 个字段**全部导出**。

### 1.4 数据模型补列

本地 `model/ReadAloudVoice.ets` 48 行、`model/HttpTts.ets` 39 行，都已 14/15 字段逐字对齐上游。**本批不动这两个。**

要动的是 `ReadAloudVoice` 的消费面：现在两张表的唯一消费方是备份（`BackupRepository.ets`）。本批先加一个最小的读接口：

```ets
// data/ReadAloudVoiceRepository.ets 已有：load :47 / getAll :62 / loadHttpVoices :71 / exportVoices :86
//            / importVoices :91 / save :118 / replaceHttpVoices :146 / replaceAll :191
//            / readRows :205 / readSourceIds :215 / readAll :230
// 本批新增一个：按源取音色（批 8 要用）
static async listBySource(sourceId: string): Promise<ReadAloudVoice[]>
```

判据：`WHERE engineType = 'http' AND engineId = :sourceId AND excluded = 0`。**`excluded` 不能漏**——上游 `ReadAloudVoice.excluded` 的注释是「不是删除，行必须留着，否则下次导入同一个源会把它当成新音色重新插回来」。

### 1.5 验收

- 构建通过。
- 写一个临时探针（或在已有页面里临时调），`save` 14 个键后 `load` 回来逐字段比对，14/14 相等。
- 把应用杀掉重开，值仍在（证明落盘不是内存）。
- 用 python 解设备偏好文件确认键名：`/data/app/el2/100/base/io.legado.harmony/haps/entry/preferences/legado_read_aloud_settings`，14 个键名与表一致。

---

## 批 2：正文切段器

### 2.1 上游真身

| 档位 | 切出的单元 | 切分函数 | `allowRoleSplits` |
| --- | --- | --- | --- |
| `Default` | `forMode` 里被映射成 `Paragraph`，按换行切出的行段落 | `ReadAloudContentSplit.kt:80-99`、`:176-185`、`:212` | false（`forMode` 内写死） |
| `Paragraph` | 行段落即单元 | 同上 | false |
| `Page` | 调用方给已切好的页，本文件透明返回 | 同上 | false |
| `Symbols` | 按选中标点切；空集回退四个句末标点 | `:90-95`、`:212-243` | true |

**注意 `Default` 的真实语义**：`ReadAloudSettings.kt:17-23` 的 `allowsRoleSplits` 属性写的是 `Default -> true`、`Symbols -> true`，但 `ContentSplitPolicies.forMode`（`:80-99`）里 `Default` 分支是 `mode = Paragraph, symbols = emptySet(), allowRoleSplits = false`。**两处不一致，`forMode` 才是运行时真值**——因为它建的才是真正拿去切段的 policy 对象。本文以 `forMode` 为准。

### 2.2 要建什么

新文件 `entry/src/main/ets/readaloud/SpeechSegmenter.ets`。

```ets
export interface SpeechUnit {
  /** 该单元在整章正文里的字符起点（不含）。 */
  start: number;
  /** 该单元在整章正文里的字符终点（不含）。 */
  end: number;
  /** 单元文本。 */
  text: string;
}

export class SpeechSegmenter {
  /** 四档切段。mode 取 'default' | 'paragraph' | 'page' | 'symbols'。 */
  static segment(body: string, mode: string, symbols: string): SpeechUnit[];
}
```

实现要点：

1. **按换行切**（`Paragraph` / `Default` / `Page` 三档同源）：`body.split('\n')`，空行丢弃，记录每段的 `start`/`end` 时把被丢掉的换行符算进去（`end` 要跳过换行符，否则下一段 `start` 对不上）。
2. **`Page` 档的特殊性**：上游这个档位是「调用方提供已切好的页，本文件透明返回」。本地调用方（批 3）手里有 `localReaderPages`，每页有 `startPosition`/`endPosition`（`pages/LocalReaderPaginator.ets:84-85`）。所以 `segment()` 遇到 `page` 档时返回空数组，由调用方自己按页切。**这是唯一一档不自己切的**，写进函数注释。
3. **`Symbols` 档**：`symbols` 是逗号分隔的字符集（上游是 `Set<String>`，本地用字符串避免 Set 序列化问题）。空串回退四个句末标点 `。！？…`（上游 `sentenceEnds` 有六个含半角 `!` `?`，照收）。切法：扫到标点时把「到该标点为止（含连续标点）」作为一段。
4. **不实现角色拆分**。上游 `RuleBasedSpeechSegmenter.kt`（232 行）做引号配对、冒号前后分角色、心想/心道识别——那是为「多角色朗读」服务的，而多角色依赖 AI 分配（范围之外，见判断段 3.2）。本批只切段，`allowRoleSplits` **不出现在本地代码里**，避免留一个永假的分支。

### 2.3 验收（必须真跑）

用真实书：`N:/HarmonyProjects/测试/Book/txt/[look sky for]与神相争而覆灭者.txt`（UTF-8，8,529 字符，2 章）。取第一章从「第1章」标题起前 500 个非换行字符。

判据（取证实测值，不是推算）：

| 档 | 单元数 |
| --- | --- |
| Default | 17 |
| Paragraph | 17 |
| Page | 17（由调用方切，探针里用同样的换行切法构造） |
| Symbols | 20 |

Symbols 多出的 3 个来自引号后跟句末标点：`"我亲爱的小络瑜啊，你还是那么矮。` 与 `"` 会被切成两段。**如果你切出 20 但内容分布不同，说明切法有偏差**，要贴出逐段首尾 10 字对比。

---

## 批 3：系统 TTS 封装 + 串行播放链

### 3.1 上游的分层（照这个分层，不要合成一个文件）

| 层 | 上游 | 这一环做什么 |
| --- | --- | --- |
| 入口 | `ReadMenuActionDefs.kt:407-418` | 底栏项；点击 = 开始/停止朗读，长按 = 打开朗读面板 |
| 委托 | `ReadBookViewModel.kt:895-900` | 接住意图 |
| 控制器 | `ReadBookController.kt:2509` | 切开关状态 |
| 书模型 | `ReadBook.kt:1291` | 组装启动参数 |
| 启动 | `ReadAloud.kt:188-256` | 选 service 类 |
| 服务入口 | `BaseReadAloudService.kt:402-434` | 处理 play 意图 |
| 取段组装 | `BaseReadAloudService.kt:446-606` | 取正文、建队列、首次播放 |
| 播放调度 | `BaseReadAloudService.kt:728-744` | 抽象 `play()`，转子类 |
| 出声 | `TTSReadAloudService.kt:185` `:253` `:277` | 调 `help/TTS.kt` |
| 播完推进 | `TTSReadAloudService.kt:610-627` `:702-713` | `onDone → advanceOnce → nextParagraph → play` |

`BaseReadAloudService` 的抽象成员**只有 3 个**（`:747 playStop()` / `:790 upSpeechRate()` / `:1807 aloudServicePendingIntent()`）。本地不需要 PendingIntent，也不需要 `upSpeechRate`（平台不支持调速）——所以本批**不建抽象基类**，直接写一个 `ReadAloudPlayer`。理由：抽象基类的价值在于「两个子类共用」；本批只有一个系统 TTS 实现，HTTP 那条到批 8 再说，那时光看两个实现是否能真共用再抽。**提前抽象等于赌一个还不存在的第二实现。**

### 3.2 要建什么

新文件 `entry/src/main/ets/readaloud/SystemTtsPlayer.ets`。

```ets
export enum ReadAloudState { IDLE = 0, PLAYING = 1, PAUSED = 2 }

export class SystemTtsPlayer {
  /** 准备要念的单元序列。切段在批 2 完成，这里只接结果。 */
  load(units: SpeechUnit[], startIndex: number): void;
  /** 开始/恢复。 */
  play(): void;
  pause(): void;
  stop(): void;
  /** 上一句 / 下一句。越界返回 false，由调用方决定换章。 */
  previous(): boolean;
  next(): boolean;
  /** 当前念到第几个单元。界面与高亮都读这个。 */
  currentIndex(): number;
  /** 状态变化回调，界面订阅它更新按钮。 */
  onStateChange: (state: ReadAloudState) => void;
  /** 每念完一个单元回调一次（高亮推进用）。 */
  onUnitAdvance: (index: number) => void;
}
```

### 3.3 实现上的五个关键点

**① 引擎只能有 3 个**。全设备共享，不是本应用独占。所以：
- 单例持有引擎，**不要每次播放都 `createEngine`**。
- `stop()` 之后不要立刻 `shutdown()`——按上游 `help/TTS.kt` 的做法（`onDone` 后 60 秒才释放：`handler.postDelayed(clearTtsRunnable, 60000L)`），本地用一个 60 秒定时器延迟 `shutdown`，期间再 `play()` 就取消定时器复用引擎。
- `createEngine` 失败报 `1002300005` 时，等 500ms 重试一次，仍失败就上报「朗读引擎繁忙，请稍后重试」，**不要无限重试**。

**② 串行，不要并发**。上游 `TTSReadAloudService.kt:267-275` 两种队列模式：
- `QUEUE_ADD`：接上一句（`continuesCurrentSpeech && paragraphStartPos == 0 && !isDelay`）。注释原文说明原因：「引擎是『整句合成好才报 onDone』的，回调比耳朵听到的出声早好几秒（约 5 秒），这时 QUEUE_FLUSH 会把还没播出去的尾巴直接丢掉」。
- `QUEUE_FLUSH`：起播、暂停后恢复、手动上下段、半句续念。

本地没有队列模式，所以等价做法是：**`speak()` 之后等 `onComplete` 再发下一句**，不在 `onStart` 就发。这是关键——`onStart` 只表示「开始合成」，`onComplete` 才表示「念完了」。

**③ 段落间隔**：`ttsParagraphInterval > 0` 时，`onComplete` 后 `setTimeout(interval)` 再发下一句。这就是上游 `isDelay` / `delay(interval)` 的等价物（`TTSReadAloudService.kt:232-240`）。

**④ 空白单元要跳过**：上游 `TTSReadAloudService.kt:246-251` 有 `if (spoken.text.isBlank()) { pendingUtterances.remove(utteranceId); ttsUtteranceListener.onDone(utteranceId); return@execute }`——全标点的段落不能送进引擎（会静默不回调，卡死整条链）。本地照做：`text.trim()` 为空就 `advance()` 到下一句，**不进 `speak`**。

**⑤ 单次 10,000 字符上限**：`speak` 超长抛 `1002300001`。切段器按换行切，正常网文的段落远小于这个数，但**必须防**：`text.length > 10000` 时按 10000 硬切分多次 speak，或直接跳过并打日志。选前者（不能因为一段超长就整章念不了）。

### 3.4 错误处理

`setListener` 的 `onError(requestId, errorCode, errorMessage)`（@hms.ai.textToSpeech.d.ts 第 220 行）必须实现：

- `1002300001`：文本超长或空 → 跳过该单元，`advance()`。
- `1002300005`：引擎忙 → 500ms 后重试一次。
- 其余：停止播放，上报错误给界面。

### 3.5 接线（本批只接到「能播放」这一步，界面在批 5）

`entry/src/main/ets/pages/ReaderPage.ets:4216` 现在是：

```ets
else if (kind === 'voice') { this.onUnavailableAction('朗读播放尚未迁移'); }
```

本批改成调一个新的 `onToggleReadAloud()` 回调，由 `pages/Index.ets` 实现（那里持有当前书与章节正文）。**先不做面板**——点了就直接开始念，再点停止。这样批 3 能独立验收。

`ReaderPage.ets:873` 已有 `onOpenReadAloud: () => void`（长按用），本批**不动它**。

### 3.6 验收

- 构建通过。
- 打开一本书，点底栏「朗读」，`hilog | grep` 能看到：
  - `createEngine` 成功
  - 每句一条 `speak start` / `speak complete`
  - 连续 5 句以上不中断（证明串行链没断）
- 再点一次「朗读」能停。
- **出声要如实回答**：模拟器无扬声器输出，写「模拟器无音频输出，合成链路走到 onComplete，连续 5 句无中断」。不要写「验证可以出声」。
- 退出阅读页后再进来，引擎能复用（第二次 `createEngine` 不应该出现）。

---

## 批 4：朗读位置回写 + 正文高亮

### 4.1 上游怎么做的（先看清粒度，别做错）

**上游高亮粒度是段落索引，不是字符区间。**

`feature/reader/core/model/ReaderPage.kt:376` 的字段是 `val readAloudParagraphIndex: Int? = null,`——一个整数。绘制时 `feature/reader/ReaderCanvasSurface.kt:2991-3002` 判 `paragraphIndex == readAloudParagraphIndex` 就给整段上色。

位置来源：`ReadBookController.kt:859` 用 `bodyParagraphAt(directReaderPages, ...)` 把朗读进度换算成段落索引。颜色取 `accentColor`（即 `textAccentColor`），**没有朗读专用颜色或 alpha**。

这一点很重要：上游不是「高亮当前这一句」，是「高亮当前这一段」。想做句级高亮是**比上游更细**，不是对齐上游。本批照上游做段级。

### 4.2 本地已有的地基

本地**已经有**逐字符区间上色的机制，不需要新写绘制：

- `reader/ReaderCanvasSurface.ets:692` 的 `ReaderCanvasDrawRequest` 有一个 `highlights: ReaderCanvasStyleRange[]` 字段（`:702`）。
- `:3298 styleRangesForItem()` 会把每个 range 按当前行项裁剪成行内相对坐标。
- `:2894 drawBackgroundBands()` 用 `paragraph.getRectsForRange()` 取矩形后画底色，已支持圆角与边框。
- `:2502 drawSelection()` 是另一套（选区），本批不动。

**所以批 4 的工作量在「算出段落的字符区间并塞进 `request.highlights`」，不在绘制。**

### 4.3 段落 → 字符区间

`data/LocalTextSemantics.ets:15-23` 的 `LocalSemanticParagraph` 有 `startPosition` / `endPosition`。这是**渲染坐标**。

要用这个之前必须分清两套坐标（`LocalTextSemantics.ets:40` / `:45`）：

| 函数 | 方向 | 用在哪 |
| --- | --- | --- |
| `toSourcePosition(document, renderPosition)` | 渲染 → 原文 | 存书签、存进度、上报给上游格式 |
| `toRenderPosition(document, sourcePosition)` | 原文 → 渲染 | 恢复进度、跳转 |

本地 `ReaderPage.ets:2967` / `:2994-2995` 已经在用 `toSourcePosition`，`:2779` 用 `toRenderPosition`。**`request.highlights` 收的是渲染坐标**（因为 `styleRangesForItem` 是拿 `item.startPosition` 比的，而 `LocalReaderLineItem.startPosition` 就是渲染坐标）。所以：

直接拿 `LocalSemanticParagraph.startPosition/endPosition` 塞进去即可，**不要转原文坐标**。

### 4.4 要改什么

**① `ReaderCanvasDrawRequest` 加一个字段**（`reader/ReaderCanvasSurface.ets:692` 那个类）：

```ets
/**
 * 朗读中的段落区间（渲染坐标）。空数组表示当前没在朗读。
 * 上游 ReaderPage.kt:376 的 readAloudParagraphIndex 是段落索引，本地存区间
 * 是因为绘制层只认区间；索引与区间的换算在 ReaderPage 里做，画布不碰段落语义。
 */
readAloudRangeStart: number = -1;
readAloudRangeEnd: number = -1;
```

**为什么用两个 number 而不是复用 `highlights`**：`highlights` 是高亮规则（用户配的、持久化的、备份里的），朗读是临时状态。混进去有两个实际后果——每次朗读状态变都要重建整个 `highlights` 数组（那里可能有几十条规则），且读规则的地方会读到一条不属于规则的区间。分开是两个字段，代价可忽略。

**② 在 `drawBackgroundBands` 之前插入朗读底色**。位置在 `:2894` 那个方法内部最前面，或者在调用它的地方之前单独画。选前者更省事：

```ets
// drawBackgroundBands 内部，在 this.styleRangesForItem(item, request) 之前：
if (request.readAloudRangeStart >= 0 && request.readAloudRangeEnd > request.readAloudRangeStart) {
  const s = Math.max(request.readAloudRangeStart, item.startPosition);
  const e = Math.min(request.readAloudRangeEnd, item.endPosition);
  if (e > s) {
    // 用 getRectsForRange 取盒，按 readAloudColorArgb 画底色
  }
}
```

注意 `drawBackgroundBands` 在 `request.highlights.length === 0` 时会**早退**（`:3299-3303` 的 `styleRangesForItem`）。朗读底色不能挂在这个早退后面，否则用户一条高亮规则都没配时朗读底色就不出现。**这是本批最容易做错的一处。**

**③ 颜色**：用 `request.style.textAccentColorArgb` 之类的既有字段，或新加 `readAloudColorArgb`。上游就取 `accentColor`，本地 `data/ReaderSettingsRepository.ets:528-532` 已有 `textAccentColor` / `textAccentColorNight`，**直接复用**，不要新增颜色设置项。透明度：上游没给朗读专用 alpha，所以用全色。如果实测太扎眼，加一个固定 `0x33` alpha 并写进注释说明是本地取值（有偏离要写明）。

### 4.5 位置回写

朗读到第 N 个单元 → 找到该单元落在哪个段落 → 得到 `startPosition/endPosition` → 写进 `ReaderCanvasDrawRequest`。

**① 换算在哪做**：`pages/ReaderPage.ets`。它同时持有 `localSemanticDocument`（有 `paragraphs`）和 `localReaderPages`。

**② 翻页跟随**：朗读进入当前页之后的页时，要自动翻过去。本地有现成的：

- `ReaderPage.ets:41` 已经 import 了 `locateChapterPage` / `locateOrNull` / `rebasePageIndex`。
- `:5950 seekToChapterPage(chapterPageIndex)` 已存在（由之前的进度条批次加）。

所以跟随只要：算出目标段落在第几页 → 若不在当前页 → `seekToChapterPage`。**不要新写翻页逻辑。**

**③ 换章**：读到章末最后一段时，调 `onTurnChapterBoundary(1)`（`ReaderPage.ets:913` 声明，`Index.ets:8799-8809` 实现）。回调返回后新章正文就绪，重新切段、从第 0 段继续。

**上游的静默放弃坑**：`ReadAloudBookSession.kt:109` 的 `syncReaderInput` 与 `BaseReadAloudService.kt:1021` 的 `syncReaderLayout` 都是「拿不到布局就 return」，上游注释说这样会「在章节分页未完成处静默放弃且无重试」（`ReadBook.kt:618` / `:635`），于是上游加了 `resumeReadAloudWaitingForChapter`（`:639-645`）来补。

本地对应：`onTurnChapterBoundary` 是异步的（`Index.ets` 里要 `selectChapter`），回调返回前 `localReaderPages` 还是旧章的。所以换章时必须**等**：

```ets
// 换章后不要立即恢复朗读，等正文到位
this.onTurnChapterBoundary(1);
// 下一帧或用一个 pending 标志，在 onReaderContentChanged 之类的内容变更回调里检查并恢复
```

`ReaderPage.ets` 里已有内容变更回调（上一轮阅读域修复加的 `onReaderContentChanged`），**复用那个**。找不到就搜 `onReaderContentChanged` 或 `readerContentChanged`。不要用固定 `setTimeout` 猜时间——那正是上游踩过的坑。

### 4.6 验收

- 构建通过。
- 开一本书点朗读，屏幕上看：**当前段有底色**（不是当前句）。
- 朗读推进到下一页时，正文自动翻过去（不是停在本页念后面的内容）。
- 手动翻页后，朗读**继续念原来的位置**（上游 `ReadBook.kt:1052 followReadAloudAfterManualNavigation` 的语义），画布上的高亮还在原来那页。**本条容易做反**——不要做「手动翻页就跳到新页」的跟随。
- 读到章末自动进下一章，且新章第一段立即有高亮。
- 停止朗读后底色消失。

---

## 批 5：朗读面板（12 处占位替换）

### 5.1 现状

`entry/src/main/ets/pages/ReaderAloudSettingsPage.ets` 241 行，12 处 `onUnavailableAction` 全部会弹「尚未迁移」。取证已把 12 处逐条对到上游 `ui/book/read/sheet/ReadAloudScreen.kt` 的控件，**无一处「上游无对应」**：

| 本地行 | 本地控件 | 上游 |
| --- | --- | --- |
| `:51` | 上一句 | `ReadAloudScreen.kt:77-81` |
| `:53` | 暂停 | `:83-89` |
| `:55` | 停止 | `:91-98` |
| `:65` | 下一句 | `:100-104` |
| `:86` | 定时 | `:109-113` |
| `:97` | 上一章 | `:121-125` |
| `:107` | 下一章 | `:126-130` |
| `:125` | 背景音乐音量 | `:141-151` |
| `:149` | 语速 | `:161-173` |
| `:163` | 后台 | `:191-195` |
| `:165` | 设置 | `:196-200` |
| `:167` | 听书界面 | `:201-205` |

### 5.2 逐个怎么换

**能真正生效的（本批做完）**：

| 行 | 换成什么 |
| --- | --- |
| `:51` 上一句 | 调 `SystemTtsPlayer.previous()`；返回 false 时（已在第一个单元）不动作，不弹提示 |
| `:53` 暂停 | 调 `pause()`。按钮图标按状态切：暂停中显示播放图标（`reader_play`），播放中显示暂停图标（`reader_pause`） |
| `:55` 停止 | 调 `stop()`，关闭面板 |
| `:65` 下一句 | 调 `next()`；返回 false 时上报「已是本章最后一句」，**不要自动换章**（换章由批 4 的自动推进负责） |
| `:97` 上一章 | 调 `onTurnChapterBoundary(-1)`，然后停止朗读（上游换章后由 `resumeReadAloudWaitingForChapter` 恢复，本地按批 4 的等待逻辑做） |
| `:107` 下一章 | 调 `onTurnChapterBoundary(1)`，同上 |
| `:86` 定时 | 打开一个底部选择器，三档：关闭 / 按时长 / 按章节。时长档选分钟数写 `ttsTimer`，章节档写 `timerChapters`，模式写 `timerMode`。**定时到点后做什么**：上游 `finishCurrentChapterAfterTimer` 默认 false，即到点立刻停；照做 |

**保留但改成如实说明的**：

| 行 | 为什么 |
| --- | --- |
| `:149` 语速 | **系统朗读不支持调速**（见开头平台边界表）。滑杆保留、值存 `ttsSpeechRate`，但松手后不调任何 API，并在滑杆下方加一行小字：「系统朗读不支持调速，此设置用于 HTTP 朗读源」。**不许**弹「尚未迁移」——那不是尚未迁移，是平台做不到 |
| `:125` 背景音乐音量 | 上游 `bgmAssign` 默认关闭，且 BGM 整块归朗读域后做（用户已定 m45789 / m45811）。本批把该行**隐藏**（不是弹提示），等 BGM 那批再放出来。判据：`if (this.bgmEnabled)`，`bgmEnabled` 本批恒 false 并在注释里说明原因 |

**留到后续批的**：

| 行 | 留给谁 |
| --- | --- |
| `:163` 后台 | 批 7（长时任务）。本批仍弹提示，但改成「后台朗读将在后续版本提供」——**这句话只能在批 7 之前写**，批 7 做完必须删掉弹提示改成真的 |
| `:165` 设置 | 批 5 之后的小批：上游 `ReadAloudConfigContent.kt` 有 34 个 `title = stringResource`，本批不一次做完。本批先接上一个只有三个开关的设置面板（`showReadAloudCapsule` / `capsuleAutoCollapse` / `ttsParagraphInterval`），其余行留占位 |
| `:167` 听书界面 | 上游有两套界面（`defaultReadAloudInterface` = classic / player）。`player` 那套是 Activity 级全屏浮层，本地要新写一页。**本批不做**，仍弹提示 |

### 5.3 面板本身要不要改

**要改一处**：现在是 `Stack({ alignContent: Alignment.Bottom })` + `Column().height('84%')`（`:179`），照 `pages/ReaderSettingsPage.ets` 的浮层范式。上游 `ReadAloudScreen.kt` 是从底部升起的高度自适应 sheet。

但**不要为此重写整个页面**——上一轮（阅读域 UI 对齐）已经统一过一批浮层高度，改之前先 `grep` 看 `bindSheet` 的既有高度写法，照那个来。如果发现现写法与其它面板一致，就**不改**，保持一致比单点对齐上游更重要。

### 5.4 状态从哪来

面板要显示「当前在念第几句 / 共几句」「是在播还是暂停」。这些来自 `SystemTtsPlayer`（批 3）的 `currentIndex()` / `onStateChange`。

`ReaderAloudSettingsPage.ets:8-10` 现有三个 `@State`（`rate` / `musicVolume` / `timerLabel`），本批新增：

```ets
@State aloudState: number = 0;      // 0 空闲 / 1 播放中 / 2 暂停
@State unitIndex: number = 0;       // 当前第几句（0 基）
@State unitTotal: number = 0;       // 本章共几句
```

`rate` 初值现在是硬编码 `40`（`:8`），改成从 `ReadAloudSettingsRepository.load()` 读 `ttsSpeechRate`。`timerLabel` 同理从 `ttsTimer`/`timerMode` 推。

### 5.5 验收

逐条点：

- 上一句 / 暂停 / 停止 / 下一句 —— 四个都真的作用到播放（通过 hilog 或听感确认，模拟器靠 hilog）。
- 暂停后图标变播放，再点恢复。
- 上一章 / 下一章 —— 章节真的换了（正文变了）。
- 定时选 1 分钟后，1 分钟到朗读停。
- 语速滑杆拖动后值存住了（杀掉重开还在），但没有弹「尚未迁移」，也没有实际变速（**这是正确行为**）。
- 背景音乐音量那一行**不出现**。

---

## 批 6：朗读胶囊

### 6.1 先明确一件事

**上游胶囊是系统悬浮窗，鸿蒙三方应用做不到。** 依据：`SYSTEM_FLOAT_WINDOW` 权限等级 `system_basic`（SDK 的 PermissionDefinitions.json 第 615 行），三方应用拿不到。

所以本地做**应用内浮层**：阅读页上一层 `Stack` 里的浮层。视觉照上游，但**退出阅读器就没了**。这条限制写进 `docs/KNOWN-ISSUES.md`（新开 KI 条目，编号顺延当前最大号）。

### 6.2 上游胶囊的参数

| 项 | 值 | 来源 |
| --- | --- | --- |
| 显隐开关 | `showReadAloudCapsule`，默认 true | `ReadAloudSettings.kt:60`（PreferKey.kt:181） |
| 自动收起 | `capsuleAutoCollapse`，默认 true | `ReadAloudSettings.kt:61`（PreferKey.kt:182） |
| 位置 | `capsuleOffsetX` / `capsuleOffsetY`，默认 0/0 | `:183-184`，键名 `read_aloud_capsule_offset_x/y` |
| 复位 | 上游设置面板有一项 `reset_read_aloud_capsule_position` | `ReadAloudConfigContent.kt:243` |
| 外观 | 上游有独立页 `CastCapsuleStyleScreen.kt`（774 行） | 本地批 6 不做，见 9.4 |

本批只做：显隐、位置可拖、自动收起、复位。**外观定制页（774 行那页）不做**——`AppReadAloudSettingsPage.ets:51`「朗读胶囊设置」那行继续留占位。

### 6.3 要建什么

在 `pages/ReaderPage.ets` 的 `build()` 顶层 `Stack` 里加一个胶囊结构。**不要新建页面**——胶囊必须在阅读页之上且能拖，新建页做不到。

```ets
@State capsuleVisible: boolean = false;
@State capsuleX: number = 0;
@State capsuleY: number = 0;
@State capsuleCollapsed: boolean = false;
```

拖拽用 `.gesture(PanGesture().onActionUpdate(...))`，松手时把 `capsuleX/Y` 存进偏好（`capsuleOffsetX/Y`）。

**位置钳位**：松手时必须把坐标限制在屏幕内（`Math.max(0, Math.min(capsuleX, screenW - capsuleW))`），否则拖出屏幕就再也找不回来——上游没这个 bug 是因为系统悬浮窗有自己的边界管理。这是本地**必须多写**的一段。

### 6.4 胶囊上显示什么

上游胶囊只有三个元素：一个进度环 / 一个播放暂停按钮 / 一个展开按钮。**不要加书名、不要加章节名**（那是 `player` 界面的事）。

### 6.5 验收

- 朗读时胶囊出现；停止后消失。
- 点胶囊的暂停能暂停；展开按钮能打开朗读面板。
- 拖到屏幕边缘松手，胶囊停在里面（不会消失在屏幕外）。
- 杀掉应用重开，胶囊位置记住。
- 设置面板里关掉 `showReadAloudCapsule` 后胶囊不出现。
- **如实写**：退出阅读器后胶囊不存在（平台限制），不要写「胶囊已实现」。

---

## 批 7：后台长时任务 + AVSession

### 7.1 为什么这两件事必须一起做

@ohos.resourceschedule.backgroundTaskManager.d.ts 第 1139 行 原文：

> 从 API version 20 起，如果应用请求或更新 **AUDIO_PLAYBACK** 类型的长时任务而**未连接 AVSession**，任务请求或更新成功后会在通知面板出现一条通知。一旦连接 AVSession，通知将由 AVSession 发送，而不是由后台任务模块发送。

当前基线是 `6.0.0(20)`（`build-profile.json5`），所以这条**已经生效**。只做长时任务不接 AVSession 的后果不是「不弹通知」，是「弹一条不受控的、没有播放控制的系统通知」。

### 7.2 `module.json5` 要改什么

现状（`entry/src/main/module.json5`）只有 3 个权限，**无 `backgroundModes`**。要加：

```json5
{
  "name": "ohos.permission.KEEP_BACKGROUND_RUNNING"
}
```

加进 `requestPermissions` 数组。权限等级 `normal`、`system_grant`（`PermissionDefinitions.json` 实测 `level=normal grant=system_grant since=8`），**不需要运行时申请**。

然后在 abilities 那一项里加：

```json5
"backgroundModes": ["audioPlayback"]
```

注意 JSON 里这个键在 `EntryAbility` 的配置对象里，与 `skills` 同级。

### 7.3 要建什么

新文件 `entry/src/main/ets/readaloud/ReadAloudBackgroundTask.ets`：

```ets
export class ReadAloudBackgroundTask {
  /** 开始朗读时调。内部同时做长时任务与 AVSession 两件事。 */
  static async begin(context: Context): Promise<void>;
  /** 停止朗读时调。 */
  static async end(): Promise<void>;
  /** 状态变化时同步给 AVSession（播放/暂停/停止）。 */
  static async updateState(state: ReadAloudState): Promise<void>;
  /** 当前念到的章节名（AVSession 元数据用）。 */
  static async updateMeta(title: string, chapter: string): Promise<void>;
}
```

### 7.4 实现要点

**① 长时任务**：

```ets
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent } from '@kit.AbilityKit';

// 造 wantAgent（点通知回到应用）
const info: wantAgent.WantAgentInfo = {
  wants: [{ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' }],
  actionType: wantAgent.OperationType.START_ABILITY,
  requestCode: 0,
};
const agent = await wantAgent.getWantAgent(info);
await backgroundTaskManager.startBackgroundRunning(context,
  backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent);
```

对应 `end()` 是 `backgroundTaskManager.stopBackgroundRunning(context)`。

**② AVSession**：

```ets
import { avSession } from '@kit.AVSessionKit';

const session = await avSession.createAVSession(context, 'legado_readaloud', 'audio');
await session.activate();
```

注册四个控制回调（`@ohos.multimedia.avsession.d.ts` 实测存在）：

| 回调 | 行 | 接到哪 |
| --- | --- | --- |
| `on('play')` | `:829` | `SystemTtsPlayer.play()` |
| `on('pause')` | `:859` | `pause()` |
| `on('playNext')` | `:897` | `next()` |
| `on('playPrevious')` | `:927` | `previous()` |

外加 `on('stop')` 与 `on('seek')`，`stop` 接 `stop()`，`seek` 本批**不接**（朗读是段落级，没有时间轴 seek 的语义；接了也只能映射到「第几句」）。

**③ 元数据**：`setAVMetadata`（`:313` / `:328`）。填两个字段就够：`title`（书名）、`artist` 或 `subtitle`（章节名）。**不要填封面**——OCR 与图片解码不在本批范围，且封面上传有额外开销。

**④ 状态同步**：`setAVPlaybackState`（`:367` / `:381`）。`AVPlaybackState`（`:3419`）的 `state` 字段取 `PlaybackState`。播放 → `PLAYBACK_STATE_PLAY`，暂停 → `PLAYBACK_STATE_PAUSE`，停止 → `PLAYBACK_STATE_STOP`。

### 7.5 三个容易漏的点

**① 音频焦点**。上游有 `ignoreAudioFocus` 开关（`ReadAloudSettings.kt` 第 5 项），鸿蒙对应 `InterruptEvent`（@ohos.multimedia.audio.d.ts 第 1754 行 起）。但系统 TTS 的 `speak` **不暴露音频焦点控制**——引擎自己管。所以本地**不实现这个开关**，也不做假的焦点处理。来电话时系统 TTS 会不会自动暂停，要**实测**并在报告里如实写。

**② 退出应用**。上游有 `keepReadAloudOnExit`（`PreferKey.kt:180`，`ReadAloudSettings.kt` 默认 false）。本地对应的是：用户返回桌面时，长时任务继续跑 → 朗读继续。关掉应用（从最近任务划掉）时，长时任务自动结束。**`keepReadAloudOnExit` 字段保留但不消费**，因为鸿蒙没有「退出应用后仍保留某功能」的对应位；行为差异写进注释。

**③ 锁屏**。长时任务的 `AUDIO_PLAYBACK` 类型允许后台播放，但锁屏后是否继续取决于系统策略。**必须实测**：锁屏 30 秒后看 `hilog` 是否还在推进。测不出来就写「未验证」，不要写「应该可以」。

### 7.6 验收

- 开始朗读 → 按 Home 键回桌面 → **朗读继续**（hilog 还有 `speak complete`，或通知栏有控制条）。
- 通知栏 / 锁屏的控制条上有播放、暂停、上一句、下一句。逐个点，都作用到播放。
- 通知栏显示书名与章节名。
- 停止朗读 → 通知条消失。
- 从最近任务划掉应用 → 朗读停止（长时任务随应用结束）。
- 锁屏 30 秒后朗读是否继续 —— **如实记录结果，测不出来就写未验证**。

---

## 批 8：HTTP TTS 源与音色目录

### 8.1 为什么这一批在最后

它是唯一需要**用户自己填源**的一批。前面七批跑完，朗读已经能用（系统 TTS）；这一批加的是「换成用户自己的 TTS 接口」。所以它晚做不阻塞任何东西。

### 8.2 本地已经有的（不要重写）

| 东西 | 位置 | 状态 |
| --- | --- | --- |
| `httpTTS` 表 | `data/RdbSchema.ets:421` | 15 列，与上游 `HttpTTS.kt` 逐字对齐 |
| `read_aloud_voices` 表 | `:440` | 15 列 + 唯一索引 `:459` |
| 源模型 | `model/HttpTts.ets` | 39 行，15 字段 |
| 音色模型 | `model/ReadAloudVoice.ets` | 48 行，14 列 + 两个常量 |
| 源仓储 | `data/HttpTtsRepository.ets` | 208 行，`load` / `getAll` / `exportSources` / `importSources` / `save` / `replaceAll` / `readAll` |
| 音色仓储 | `data/ReadAloudVoiceRepository.ets` | 296 行，`load` / `getAll` / `loadHttpVoices` / `exportVoices` / `importVoices` / `save` / `replaceHttpVoices` / `replaceAll` / `readRows` / `readSourceIds` / `readAll` |
| 备份读写 | `data/BackupRepository.ets:589` / `:615` / `:1270-1290` / `:1703-1745` | 已通 |

**本批新增的都是「消费方」，数据层几乎不动。**

### 8.3 上游 HTTP 合成做了什么（`HttpTtsAudioSynthesizer.kt` 全文 159 行，已通读）

1. 按 `voice.engineId` 查源，查不到抛异常（本地对应 `HttpTtsRepository.getAll()` 里 find）。
2. 取配额：`HttpTtsSynthesisLimiter.acquire(source.id, source.synthesisThreadCount)`，**上限夹 `1..8`**（`:21` 的 `limit.coerceIn(1, 8)`）。
3. 造请求：`AnalyzeUrl(source.url, speakText=text, speakSpeed=(source.speed ?: 5) + 5, currentToneID=voice.speakerId, currentSpeakerName=voice.displayName, currentEmotionName, currentEmotionTag, source, readTimeout=300s)`。
4. `loginCheckJs` 非空时 `evalJS` 校验响应。
5. 校验 `Content-Type`：是 `application/json` 或 `text/*` 就判定「TTS服务器返回错误」。
6. 流式写入文件，空文件算失败。

### 8.4 本地做不到的三处（必须如实标注）

| 上游能力 | 本地 | 原因 |
| --- | --- | --- |
| `AnalyzeUrl` 模板替换 + JS | **做不到** | 上游 `AnalyzeUrl` 依赖 Rhino（`model/analyzeRule/AnalyzeUrl.kt:8-10` import `com.script.rhino.RhinoScriptEngine`），支持 `{{...}}` 内嵌 JS 与 `@js:` 段。鸿蒙没有 JS 引擎（`QuickJS` 需要引第三方 HAR，且是书源那一条线的依赖）。**本地只做纯 URL 拼接**，不做模板、不跑 JS |
| `loginCheckJs` | **做不到** | 同上。字段保留（备份互通）但不执行 |
| `jsLib` | **做不到** | 同上。字段保留但不执行 |

这三条的结果：**用户填的源必须是不需要脚本的纯 URL 源**。这要写进说明，不能装作支持。

### 8.5 URL 拼接规则（本批的核心）

上游靠 `AnalyzeUrl` 把 `speakText` / `speakSpeed` / `currentToneID` 等变量填进 URL 模板。本地改成**固定规则**：

```
{url}?text={URL编码后的正文}&speed={speakSpeed}&tone={speakerId}
```

**但这不够——不同源的参数名不一样。** 所以照上游的做法，给源加一个字段存「参数名映射」。上游没这个字段（它用模板），本地要加列。

加三列到 `httpTTS` 表（`ensure()` 里幂等 `ALTER`，照 `books.format` 的先例）：

| 列 | 类型 | 默认 | 含义 |
| --- | --- | --- | --- |
| `textParam` | TEXT | `'text'` | 正文参数名 |
| `speedParam` | TEXT | `'speed'` | 语速参数名，空串表示不发 |
| `toneParam` | TEXT | `'tone'` | 音色参数名，空串表示不发 |

这样纯 URL 源也能接大部分自建 TTS。**这三列是本地扩展，不写进 `httpTTS.json`**——否则上游读到未知字段可能报错，且备份互通的目标是上游能读本地包。

### 8.6 播放：AVPlayer 而不是系统 TTS

HTTP 源返回的是**音频字节**（格式由源决定，上游不转码——`HttpTtsAudioSynthesizer.kt` 里没有格式转换）。本地用 `@kit.MediaKit` 的 `AVPlayer`：

- 合成到临时文件（`context.cacheDir` 下），`AVPlayer` 用 `fdSrc` 或 `url` 播。
- 播完 `on('stateChange')` 收到 `completed` → 下一段（@ohos.multimedia.media.d.ts 第 1935 行 的 `AVPlayerState` 里就是 `'completed'`）。
- 清理：一段播完就删临时文件；退出朗读清整个缓存目录。

**这里才有 `setSpeed` 可用**——所以 `ttsSpeechRate` 这个设置在 HTTP 源下**真的生效**（`AVPlayer.setSpeed`，10 档）。这就是批 5 里那句「此设置用于 HTTP 朗读源」的依据。

### 8.7 音色目录

`read_aloud_voices` 表的音色来自「源目录同步」。上游的做法是源自带一个目录 JSON（`HttpTtsCatalogParser.kt` 163 行解析、`HttpTtsCatalogExporter.kt` 37 行导出）。

本地最小做法：源列表页加一个「从源拉取音色」按钮，请求 `{url}?catalog=1`（或用户填一个独立的 catalog URL），解析出 `[{speakerId, displayName}]`，写进 `read_aloud_voices` 表，`managedBy = 'http_source_catalog'`（常量 `READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG` 已存在）。

**`excluded` 语义照抄**：用户排除掉的音色不能删行，只能置 `excluded = 1`（模型注释已写明原因）。

### 8.8 界面

`AppReadAloudSettingsPage.ets:55`「朗读引擎与音色」那行（87 行文件里的第 5 行）接上一个新页 `pages/ReadAloudEnginePage.ets`：

- 源列表（增删改查）+ 每个源下面展开它的音色列表
- 新增/编辑源的表单：名称 / URL / contentType / 三个参数名 / 音色 ID 参数 / 语速参数
- 「从源拉取音色」按钮

**`AppReadAloudSettingsPage.ets:39/43/47/51/59/63` 六行本批不动**（角色声音池、背景音乐池、变声器、胶囊设置、多角色识别、正则角色管理——这些各自依赖不在本批范围的能力）。

### 8.9 验收

- 能新增一个源、保存、重开还在。
- 点「从源拉取音色」，音色出现在列表里（**如果没有可用源，就写「未验证：无可用外部源」**，不要伪造）。
- 选中一个 HTTP 源后点朗读，能出声（或 hilog 显示合成成功 + AVPlayer 走到 `completed`）。
- 拖语速滑杆，HTTP 源下真的变速（这条**能验**，与系统 TTS 不同）。
- 导出备份，用 python 解 `httpTTS.json` 确认三个新列**没写进去**。

---

## 批 9：代码级对齐上游（逐条判定，不做假）

前八批跑完朗读已经能用。这一批处理「上游有、本地还没有」的行为。**每一条都要下判断并写进报告**，四选一：

- `做了` —— 附改了什么、怎么验的。
- `做不到` —— 附平台依据（SDK 文件与行号）。
- `不接` —— 附理由（范围之外 / 默认关闭 / 平台无对应物）。
- `顺延` —— 附为什么现在不做。

**不许出现第五种结果**（比如悄悄跳过）。

### 9.1 判定表

| # | 上游行为 | 上游位置 | 本地判定与做法 |
| --- | --- | --- | --- |
| 1 | 音频缓存 key | `HttpReadAloudService.kt:1571` `MD5Utils.md5Encode16("$sourceKey-\|-$speechRate-\|-$content")`；`httpTtsAudioCacheSourceKey` 在 `HttpTtsAudioSynthesizer.kt` 尾部 | **做**。缓存 key 必须含源、语速、正文三者，缺一样就会串音 |
| 2 | 并发限流 | `HttpTtsSynthesisLimiter.kt` 全文 40 行，上限 `coerceIn(1, 8)` | **做**。照写一个 `Map<sourceId, active>` + 等待队列；上限取 `source.synthesisThreadCount` 再夹 `1..8` |
| 3 | 409 重试 / 断流 | `HttpTtsAudioSynthesizer.kt` 的 `FilterInputStream` 包装，`close()` 里 `compareAndSet` 只关一次 | **做**。至少做到「流关闭只执行一次」，避免重复释放配额 |
| 4 | 流式播放 | `HttpReadAloudService.kt:435-437` `useStreamPlayback() = streamReadAloudAudio && !hasFileSynthesisCue()` | **做不到**。系统 TTS 的 `onData` 设备实测未回调；HTTP 源的流式要 `AVPlayer` 支持边下边播（可以用 `AVPlayer.url` 播网络流，但朗读是逐段合成，每段一个请求，流式收益有限）。如实写 |
| 5 | 预合成 | `ttsPreSynthesisConcurrency`（默认 3），`HttpReadAloudService.kt:155` `:641` `:1104` `:1375` | **做（仅 HTTP 源）**。下一段的音频在念当前段时就开始合成，缓存起来。并发取设置值 |
| 6 | 预下载 | `audioPreDownloadNum`（默认 10），`:1103` `:1374` | **顺延**。要整章音频文件落盘才有意义，且要管缓存清理；工作量与收益不成比例 |
| 7 | 章节衔接 | `ReadBook.kt:639-645 resumeReadAloudWaitingForChapter` | **做**（批 4 已做基础版）。本批补「上游那四个判据」：见 9.2 |
| 8 | 手动翻页跟随 | `ReadBook.kt:1037-1067`，`followReadAloudAfterManualNavigation()` `:1052-1057` | **做**（批 4 已做）。本批补 `readAloudDetachReminderEnabled`：手动翻页偏离朗读位置时提示「回到朗读位置」 |
| 9 | `contentSelectSpeakMod` | `PreferKey.kt:291`，唯一消费 `ReadBookViewModel.kt:1496-1506` | **不接**。它控制「长按朗读是从当前段落开始还是从当前位置开始」，本地当前只有一个入口，没有二选一 |
| 10 | `readAloudByPage` | `PreferKey.kt:43`，经 `ReadAloudSettingsRepository.kt:138-147` 迁移成 `contentSplitMode = Page` | **不接**（作为独立开关）。它已经是 `contentSplitMode` 的旧表示，批 2 已含 `Page` 档 |
| 11 | 34 个设置项 | `ReadAloudConfigContent.kt`（三 Tab：general / voice / casting） | **做一部分**。见 9.3 的逐项判定 |
| 12 | 七个上游子页 | 4,419 行 | **大部分不接**。见 9.4 |
| 13 | `defaultReadAloudInterface` 两档 | `ReadAloudSettingsRepository.kt:69-71`（classic / player） | **顺延**。`player` 是全屏浮层，本地要新写一页；`classic` 就是现有面板 |
| 14 | `readAloudPlayerBgMode` 四档 | `PreferKey.kt:509-514`（Solid / Blur / FlowingLight / Transparent） | **顺延**。属于 `player` 界面，随 13 一起做 |
| 15 | `ttsFollowSys` | `HttpReadAloudService.kt:138` `if (readAloudSettings.ttsFollowSys) 5 else readAloudSettings.ttsSpeechRate` | **做（仅 HTTP）**。true 时用 1.0 倍速（即 `(5+5)/10`），false 时用设置值 |
| 16 | 音效（正则角色命中改放音频） | `TTSReadAloudService.kt` 的 `playCueSounds(nowSpeak)` | **不接**。依赖角色识别，而角色识别依赖 AI 分配（范围之外） |

### 9.2 章节衔接的四个判据

上游 `ReadBook.kt:639-645` 的四判据（`:640` / `:642` / `:643` / `:644`），本地对应：

| 上游判据 | 本地等价 |
| --- | --- |
| 朗读仍在运行 | `SystemTtsPlayer.state !== IDLE` |
| 正在等章 | 批 4 那个 pending 标志 |
| 新章已就绪（分页完成） | `localReaderPages.length > 0` **且** `localReaderPages[0].startPosition` 对应的是新章（不是旧章残留） |
| 当前位置在章首附近 | 换章后从第 0 段开始（不沿用旧偏移） |

**第三个判据最容易做错**：`localReaderPages` 在换章过程中不会立刻清空，旧的页表还在。上游踩过的坑（`ReadBook.kt:618` / `:635` 注释：「`newReadAloud` 会在『章节分页未完成』处静默放弃且无重试」）就是这个。本地必须**用章节号比对**，不能只看数组非空。

### 9.3 34 个设置项的判定

上游 `ReadAloudConfigContent.kt` 的 34 个 `title = stringResource`。逐个：

| 上游项 | 行 | 判定 |
| --- | --- | --- |
| `default_read_aloud_interface` | `:120` | 顺延（随 9.1 第 13 条） |
| `read_aloud_player_background` | `:131` | 顺延（随 9.1 第 14 条） |
| `show_read_aloud_capsule` | `:147` | **做**（批 6） |
| `capsule_auto_collapse` | `:157` | **做**（批 6） |
| `capsule_style_title` | `:167` | 不接（外观定制页 774 行，属另一域） |
| `ignore_audio_focus_title` | `:176` | 不接（系统 TTS 不暴露焦点控制，见批 7 的 7.5① ） |
| `pause_read_aloud_while_phone_calls_title` | `:184` | 不接（鸿蒙用 `InterruptEvent` 自动处理，无需开关） |
| `read_aloud_wake_lock` | `:193` | 不接（鸿蒙无 wakelock 概念，靠长时任务） |
| `read_aloud_keep_on_exit` | `:201` | 不接（鸿蒙无「退出后保留」对应位，见批 7 的 7.5② ） |
| `pref_media_button_per_next` | `:210` | **做**：映射到 AVSession 的 `playNext` 回调（批 7 已注册） |
| `read_aloud_android_media_control` | `:218` | 不接（Android 专有） |
| `system_media_control_compatibility_change` | `:226` | 不接（Android 专有） |
| `stream_read_aloud_audio` | `:234` | 不接（9.1 第 4 条做不到） |
| `reset_read_aloud_capsule_position` | `:243` | **做**（批 6） |
| `read_aloud_engines_and_voices` | `:253` | **做**（批 8） |
| `sys_tts_config` | `:258` | 顺延（跳系统 TTS 设置页，鸿蒙没有这个系统页面） |
| `tts_cache_manage` | `:262` | **做**：显示缓存目录大小 + 清空按钮 |
| `read_aloud_preload` | `:269` / `:316` | 顺延（随 9.1 第 6 条） |
| `tts_pre_synthesis_concurrency` | `:279` / `:320` | **做**（9.1 第 5 条） |
| `tts_paragraph_interval` | `:292` / `:326` | **做**（批 3 已实现行为，本批加设置项） |
| `audio_cache_clean_time` | `:303` / `:330` | **做**：定时清理缓存 |
| `clear_cache` | `:335` | **做** |
| `speech_analysis_mode` | `:341` | 不接（AI 语音分析，范围之外） |
| `speech_analysis_reasoning_level` | `:357` | 不接（同上） |
| `read_aloud_content_split_mode` | `:379` | **做**（批 2 已有四档，本批加选择器） |
| `use_multi_speaker` | `:448` | 不接（多角色依赖 AI 分配） |
| `multi_role_cast` | `:456` | 不接（同上） |
| `read_aloud_character_casting` | `:465` | 不接（同上） |
| `cast_voice_pool` | `:470` | 不接（角色池，同上） |
| `bgm_assign` | `:480` | 顺延（BGM 归朗读域后做） |
| `cast_bgm_pool` | `:489` | 顺延（同上） |
| `cast_bgm_scene_table` | `:501` | 顺延（同上） |
| `ai_scene_assign_entry` | `:509` | 不接（AI，范围之外） |

**统计**：做 11 / 顺延 6 / 不接 17。这个分布本身就是结论——上游设置面板一半以上依赖本地没有的能力。

### 9.4 七个上游子页

| 页 | 行数 | 判定 |
| --- | --- | --- |
| 角色声音池 `VoicePoolScreen.kt` | 460 | 不接（角色体系依赖 AI 分配） |
| 背景音乐池 `BgmPoolScreen.kt` | 689 | 顺延（BGM 域） |
| 变声器 `VoiceEffectScreen.kt` | 468 | 不接（平台无音频效果 API） |
| 朗读胶囊设置 `CastCapsuleStyleScreen.kt` | 774 | 不接（外观定制，批 6 只做显隐/位置/收起） |
| 朗读引擎与音色 `CloudTtsScreen.kt` | 1,337 | **部分做**：批 8 做了 HTTP 源部分；七家云端 provider 不接（范围之外） |
| 多角色识别 `MultiRoleRecognitionScreen.kt` | 157 | 不接（AI） |
| 正则角色管理 `RegexCastRuleScreen.kt` | 534 | 不接（同上） |

### 9.5 验收

这条批次的验收不是「功能能用」，是**判定表每条都有结论**：

- 9.1 的 16 条：每条标明做了/做不到/不接/顺延，做了的附改动与验证。
- 9.2 的四个判据：贴出本地实现代码。
- 9.3 的 34 项：统计数（做 11 / 顺延 6 / 不接 17）与表一致。
- 9.4 的 7 页：同上。
- 报告里**不许出现「基本对齐」「大部分支持」这类表述**，只许出现「做了 / 做不到 / 不接 / 顺延」。

---

## 收尾

### 一、必须写进文档的四件事

1. **`docs/KNOWN-ISSUES.md` 新增三条**（编号顺延当前最大号，不要复用）：
   - 系统朗读不支持调速（`TextToSpeechEngine` 无 setSpeechRate），`ttsSpeechRate` 仅对 HTTP 源生效。
   - 朗读胶囊是应用内浮层，退出阅读器即消失（`SYSTEM_FLOAT_WINDOW` 是 system_basic 权限，三方应用拿不到）。
   - 变声器不可实现（平台无音频效果 API，上游依赖 `android.media.audiofx.Equalizer`）。
2. **`docs/FEATURES.md` 朗读章要重写**。现在那章有至少三处失真：`:166` 说有 4 个 `@State`（实测 3，`followSystem` 根本不存在）、`:183` 的「跟随系统」开关不存在、行号整体偏移。按本批实测重写。
3. **`docs/PROJECT.md:42` 两处数字要改**：「8 处『朗读播放尚未迁移』占位」实测是 **7** 处；「朗读链路 15 个文件」这个数字**全仓找不到出处**，要么删掉要么改成实测口径（窄 145 / 宽 210）。
4. **`docs/parity/TXT-READER.md` 里 20 余处「朗读不在范围」要改判**。至少这些行：`:692`、`:866`、`:638-640`、`:690-692`、`:765-768`、`:868`、`:872`、`:876-882`。它们与 2026-11-09「在线服务纳入范围」的决策直接矛盾。改判口径照 `docs/parity/READER-CONFIG.md:583-587` 那种「已纳入范围、按批推进」的写法。

### 二、盘面数字

`docs/parity/` 七表**本批不改**。朗读代码落地不等于盘面成立——盘面要等这九批全部做完、上机验过之后再重算。现在改动会得到一个「写进去但没验过」的数字。

### 三、不许做的三件事

1. **不许在报告里写「已对齐上游」**。本批有 17 个设置项不接、4 个页码子页不接、3 处平台做不到，这不叫对齐。
2. **不许为了让界面看起来完整而把不接的项做成「点了弹提示」**。要么隐藏，要么如实说明。占位态是过渡期的临时措施，不是交付态。
3. **不许改盘面表凑数字**。

### 四、交付物清单

每批单独提交，提交信息写清批号与内容。全部做完后交一份**批次报告**，含：

1. 九批各自的提交号。
2. 9.1 / 9.3 / 9.4 三张判定表的实际结论（不是照抄本文，是你做完之后的结论）。
3. 所有「未验证」项的清单与原因。
4. 所有「做不到」项的平台依据（SDK 文件:行号）。

