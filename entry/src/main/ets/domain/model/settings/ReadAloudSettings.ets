/**
 * 由上游 `ReadAloudSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * 听书内容划分方式：决定一段正文被切成多少个朗读单元。
 * Default 跟随多角色朗读开关：开启时按句末标点切分（多角色需要句级片段才能分角色），
 * 未开启时按整段切分。其余取值是显式的固定粒度，不受多角色开关影响。
 */
export interface ReadAloudContentSplitMode {
  storageValue: string;
}

/**
 * 听书内容划分方式：决定一段正文被切成多少个朗读单元。
 * Default 跟随多角色朗读开关：开启时按句末标点切分（多角色需要句级片段才能分角色），
 * 未开启时按整段切分。其余取值是显式的固定粒度，不受多角色开关影响。
 * /
 * enum class ReadAloudContentSplitMode(val storageValue: String) {
 * Default("default"),
 * Paragraph("paragraph"),
 * Page("page"),
 * Symbols("symbols");
 * /** 按符号划分时是否允许单元内再按引号/冒号切成多个角色片段。 */
 * val allowsRoleSplits: Boolean
 * get() = when (this) {
 * Default -> true
 * Symbols -> true
 * Paragraph, Page -> false
 * }
 * companion object {
 * fun fromStorage(value: String): ReadAloudContentSplitMode =
 * entries.firstOrNull { it.storageValue == value } ?: Default
 * }
 * }
 * /**
 * 朗读定时模式。两者互斥：同时只有一个倒计时在跑。
 * Minute 到点即停（或按 ReadAloudSettings.ttsTimer 归零收尾）；
 * Chapter 读满 ReadAloudSettings.timerChapters 章后停在章末。
 */
export interface ReadAloudTimerMode {
  storageValue: string;
}

export interface ReadAloudSettings {
  ttsEngine?: string | undefined;
  ttsParagraphInterval?: number;
  audioCacheCleanTime?: number;
  ignoreAudioFocus?: boolean;
  mediaButtonOnExit?: boolean;
  readAloudByMediaButton?: boolean;
  pauseReadAloudWhilePhoneCalls?: boolean;
  readAloudWakeLock?: boolean;
  showReadAloudCapsule?: boolean;
  capsuleAutoCollapse?: boolean;
  capsuleOffsetY?: number;
  mediaButtonPerNext?: boolean;
  readAloudByPage?: boolean;
  contentSplitMode?: string;
  androidMediaControlEnabled?: boolean;
  systemMediaControlCompatibilityChange?: boolean;
  streamReadAloudAudio?: boolean;
  ttsTimer?: number;
  timerMode?: string;
  ttsFollowSys?: boolean;
  ttsSpeechRate?: number;
  speechAnalysisMode?: string;
  useMultiSpeaker?: boolean;
  defaultInterface?: string;
  contentSelectSpeakMode?: number;
  audioPreDownloadNum?: number;
  ttsPreSynthesisConcurrency?: number;
}
