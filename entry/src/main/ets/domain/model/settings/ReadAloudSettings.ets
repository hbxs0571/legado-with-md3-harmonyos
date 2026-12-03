/**
 * 由上游 `ReadAloudSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * 听书内容划分方式：决定一段正文被切成多少个朗读单元。
 * Default 跟随多角色朗读开关：开启时按句末标点切分（多角色需要句级片段才能分角色），
 * 未开启时按整段切分。其余取值是显式的固定粒度，不受多角色开关影响。
 *
 * 上游 `ReadAloudSettings.kt:11-35`（`enum class ReadAloudContentSplitMode(val storageValue: String)`）。
 */
export enum ReadAloudContentSplitMode {
  Default = 'default',
  Paragraph = 'paragraph',
  Page = 'page',
  Symbols = 'symbols'
}

/**
 * 上游 `companion object { fun fromStorage(value: String) = entries.firstOrNull { it.storageValue == value } ?: Default }`。
 */
export function readAloudContentSplitModeFromStorage(value: string): ReadAloudContentSplitMode {
  if (value === ReadAloudContentSplitMode.Paragraph) {
    return ReadAloudContentSplitMode.Paragraph;
  }
  if (value === ReadAloudContentSplitMode.Page) {
    return ReadAloudContentSplitMode.Page;
  }
  if (value === ReadAloudContentSplitMode.Symbols) {
    return ReadAloudContentSplitMode.Symbols;
  }
  return ReadAloudContentSplitMode.Default;
}

/**
 * 按符号划分时是否允许单元内再按引号/冒号切成多个角色片段。
 * 上游 `allowsRoleSplits`：Default 与 Symbols 为 true，Paragraph / Page 为 false。
 */
export function readAloudContentSplitAllowsRoleSplits(mode: ReadAloudContentSplitMode): boolean {
  return mode === ReadAloudContentSplitMode.Default || mode === ReadAloudContentSplitMode.Symbols;
}

/**
 * 朗读定时模式。两者互斥：同时只有一个倒计时在跑。
 * Minute 到点即停（或按 ReadAloudSettings.ttsTimer 归零收尾）；
 * Chapter 读满 ReadAloudSettings.timerChapters 章后停在章末。
 *
 * 上游 `ReadAloudSettings.kt:37-45`。
 */
export enum ReadAloudTimerMode {
  Minute = 'minute',
  Chapter = 'chapter'
}

/** 上游 `companion object { fun fromStorage(value) = entries.firstOrNull { it.storageValue == value } ?: Minute }`。 */
export function readAloudTimerModeFromStorage(value: string): ReadAloudTimerMode {
  return value === ReadAloudTimerMode.Chapter ? ReadAloudTimerMode.Chapter : ReadAloudTimerMode.Minute;
}

export interface ReadAloudSettings {
  /** 朗读引擎标识；上游默认 null，本地用 undefined 表达同一件事。 */
  ttsEngine?: string | undefined;
  /** 试听用的文本；undefined = 用内置默认（上游 `ReadAloudSettings.kt:54` 默认 null）。 */
  voicePreviewText?: string | undefined;
  ttsParagraphInterval?: number;
  audioCacheCleanTime?: number;
  ignoreAudioFocus?: boolean;
  mediaButtonOnExit?: boolean;
  readAloudByMediaButton?: boolean;
  pauseReadAloudWhilePhoneCalls?: boolean;
  readAloudWakeLock?: boolean;
  /** 退出阅读界面时不停朗读，继续在后台/胶囊里播放（上游 `ReadAloudSettings.kt:66`，默认 false）。 */
  keepReadAloudOnExit?: boolean;
  showReadAloudCapsule?: boolean;
  capsuleAutoCollapse?: boolean;
  /** 胶囊相对屏幕底部中央默认中心的 dp 水平偏移（上游 `ReadAloudSettings.kt:70`，默认 0f）。 */
  capsuleOffsetX?: number;
  capsuleOffsetY?: number;
  mediaButtonPerNext?: boolean;
  readAloudByPage?: boolean;
  contentSplitMode?: string;
  /**
   * 「按符号」划分方式选中的标点；空集合表示使用默认句末标点
   * （上游 `ReadAloudSettings.kt:74 val contentSplitSymbols: Set<String> = emptySet()`）。
   */
  contentSplitSymbols?: string[];
  androidMediaControlEnabled?: boolean;
  systemMediaControlCompatibilityChange?: boolean;
  streamReadAloudAudio?: boolean;
  ttsTimer?: number;
  /**
   * 分钟定时到点后不立刻停，读完当前章再停（上游 `ReadAloudSettings.kt:88`，默认 false）。
   * 只对 `Minute` 模式有意义：章节模式本身就是「读满 N 章后在章末停」。
   */
  finishCurrentChapterAfterTimer?: boolean;
  timerMode?: string;
  /** 章节定时：还剩几章；0 表示未开启（上游 `ReadAloudSettings.kt:94`）。 */
  timerChapters?: number;
  ttsFollowSys?: boolean;
  ttsSpeechRate?: number;
  speechAnalysisMode?: string;
  /**
   * AI 分片时的推理级别（上游 `ReadAloudSettings.kt:92`，默认 `AiReasoningLevel.OFF`）。
   * 默认必须是 off：默认开启思考的模型只把内容放进推理字段，会导致分析失败。
   */
  speechAnalysisReasoningLevel?: string;
  useMultiSpeaker?: boolean;
  /**
   * 多角色分配：开启后正文对话引号内渲染角色胶囊，点击可分配角色
   * （上游 `ReadAloudSettings.kt:98`，默认 false；与 `useMultiSpeaker` 独立）。
   */
  multiRoleCast?: boolean;
  /** 背景音乐分配：正文段首配乐胶囊 + 朗读时的独立配乐轨（上游 `ReadAloudSettings.kt:103`，默认 false）。 */
  bgmAssign?: boolean;
  defaultInterface?: string;
  contentSelectSpeakMode?: number;
  audioPreDownloadNum?: number;
  ttsPreSynthesisConcurrency?: number;
}
