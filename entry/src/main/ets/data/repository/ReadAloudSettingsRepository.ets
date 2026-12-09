import { preferences } from '@kit.ArkData';

/**
 * 朗读（TTS）偏好仓库。
 *
 * 对应上游 36 字段 ReadAloudSettings 里本地能消费的 32 个子集，键名逐字对齐上游
 * PreferKey（见 readaloud-evidence.md 9.1 第四列）：
 * capsuleOffsetX/Y 没有 PreferKey 常量，上游走 floatPreferencesKey，键名是
 * read_aloud_capsule_offset_x / read_aloud_capsule_offset_y，本地照抄这两个字符串。
 *
 * 偏好名与 ReaderSettingsRepository 同范式，独立成一个 store，避免阅读设置的
 * 键空间被朗读键污染；备份写出/恢复靠 toAndroidValues / mergeAndroidValues 做桥接。
 */
export interface ReadAloudSettingsSnapshot {
  /** 语速档 0..80；系统 TTS 不支持调速，仅 HTTP 朗读源消费（批 8）。 */
  ttsSpeechRate: number;
  /** HTTP 源是否跟随系统语速（true 用 1.0 倍）；系统 TTS 不消费。 */
  ttsFollowSys: boolean;
  /** 段间停顿毫秒数；系统 TTS 在 onComplete 后延时下一段（批 3）。 */
  ttsParagraphInterval: number;
  /** 切段模式：default | paragraph | page | symbols（批 2）。 */
  contentSplitMode: string;
  /** symbols 档的标点集，逗号分隔；空串回退 。！？…（批 2）。 */
  contentSplitSymbols: string;
  /**
   * 多角色音色开关。上游语义是**选旁白音色**，不参与切段：
   * `BuildSpeechPlanUseCase.narrationVoice` 里该值为真时优先用本书绑定的旁白音色、并以默认音色作 fallback，
   * 为假时只用默认音色。与 `contentSplitMode` 无关——`ContentSplitPolicies.resolve` 虽收了同名的
   * `useMultiSpeaker` 形参，但函数体只判 `mode == Default`，形参未被使用。
   *
   * 本地没有角色音色体系（角色绑定依赖 AI 分配，属范围之外），故本字段只做备份互通，无业务消费者。
   */
  useMultiSpeaker: boolean;
  /** 朗读胶囊显隐（批 6）。 */
  showReadAloudCapsule: boolean;
  /** 胶囊自动收起（批 6）。 */
  capsuleAutoCollapse: boolean;
  /** 胶囊水平偏移，对应上游 read_aloud_capsule_offset_x（批 6）。 */
  capsuleOffsetX: number;
  /** 胶囊垂直偏移，对应上游 read_aloud_capsule_offset_y（批 6）。 */
  capsuleOffsetY: number;
  /** 定时分钟数，0 表示关闭（批 5）。 */
  ttsTimer: number;
  /** 定时模式：minute | chapter（批 5）。 */
  timerMode: string;
  /** 按章节定时时的章节数（批 5）。 */
  timerChapters: number;
  /**
   * 分钟定时到点后是否读完当前章再停，对应上游
   * `ReadAloudSettings.finishCurrentChapterAfterTimer`（默认 false，只对分钟模式有意义）。
   */
  finishCurrentChapterAfterTimer: boolean;
  /** 朗读界面档位：classic | player（从设置面板选择默认进入哪一档）。 */
  defaultInterface: string;
  /** 预合成并发数 1..8，默认 3（上游 ttsPreSynthesisConcurrency，经 HTTP 源消费）。 */
  preSynthesisConcurrency: number;
  /** 音频缓存定时清理分钟数 0..10080，默认 10（上游 audioCacheCleanTime）。 */
  audioCacheCleanTime: number;
  /** 播放器背景模式 0..3（上游 readAloudPlayerBgMode，对应 Blur 等四档）。 */
  playerBgMode: number;
  /**
   * 多人配音开关，对应上游 `ReadAloudSettings.multiRoleCast`（`ReadAloudSettings.kt:98`，默认 false）。
   * 为真时正文排版会把引号对换成角色胶囊（上游 `ReadBook.kt:529` 据此取 `CastAssignmentStore.labelsForChapter`）。
   */
  multiRoleCast: boolean;
  /**
   * 配乐标记开关，对应上游 `ReadAloudSettings.bgmAssign`（`ReadAloudSettings.kt:103`，默认 false）。
   * 为真时正文段落前会插入 `♪ 声音池名` 胶囊（上游 `ReadBook.kt:530` 据此取 `BgmSceneStore.labelsForChapter`）。
   */
  bgmAssign: boolean;
  /**
   * 听书预加载章节数，对应上游 `ReadAloudSettings.preDownloadNum`
   * （`ReadBookContract.kt:299` 默认 10，键名 `preDownloadNum`，见 `PreferKey.kt:132`）。
   * 与下载缓存页的 `preloadBehind` 是两套独立配置：后者管「阅读页翻页预取」，
   * 这一项管「开始朗读时向后预合成多少章」，取值 0..100。
   */
  preDownloadNum: number;
  /**
   * 音频预合成章数，对应上游 `ReadAloudSettings.audioPreDownloadNum`
   * （`ReadAloudSettings.kt:106` 默认 10，键名 `PreferKey.kt:451`）。
   *
   * 与 `preDownloadNum` 是**两个不同的上游键**：`preDownloadNum` 是正文预下载
   * （`PreferKey.kt:132`，管缓存清理窗口 `BookHelp.kt:200`，也就是朗读设置面板里那条同名滑条），
   * 本键专管「当前章播起来后向后预合成多少章的音频」
   * （消费点 `HttpReadAloudService.kt:1103` 的 `preDownloadAudios` 与 `:1374` 的流式版，
   * 两处都是 `for (i in 1..limit)`）。取值 0..100，0 表示不预合成。
   */
  audioPreDownloadNum: number;
  /**
   * 章节分片方式，对应上游 `ReadAloudSettings.speechAnalysisMode`
   * （`ReadAloudSpeechModels.kt:178` 的 `SpeechAnalysisMode`：rule / rule_with_ai / ai_understanding，
   * 默认 "rule"）。本地只有规则分片一种实现，AI 两档当前无推理能力，故仅作配置与备份互通。
   */
  speechAnalysisMode: string;
  /**
   * 章节分析的推理级别，对应上游 `ReadAloudSettings.speechAnalysisReasoningLevel`
   * （`ReadAloudSettings.kt:92`，默认 `AiReasoningLevel.OFF.storageValue` 即 "off"；
   * 键名 `PreferKey.kt:293`，唯一业务消费点 `BaseReadAloudService.kt:653`）。
   *
   * 语义：AI 分片（rule_with_ai / ai_understanding）时发给模型的思考档位。上游注释原话
   * 「默认开启思考的模型（智谱 GLM、DeepSeek 等）只把内容放在推理字段里，会导致分析失败」，
   * 所以默认必须是 OFF 而不是随模型默认。七档取值见 `model/AiGeneration.ets` 的
   * `AI_REASONING_LEVELS`（与上游 `AiReasoningLevel` 逐档一致）。
   */
  speechAnalysisReasoningLevel: string;
  /**
   * 忽略音频焦点，对应上游 `ReadAloudSettings.ignoreAudioFocus`（`ReadAloudSettings.kt:57`，默认 false）。
   * 真机语义是「允许与其他应用同时播放音频」：鸿蒙侧 AVPlayer 的 `audioInterruptMode`
   * 从 `SHARE_MODE` 切到 `INDEPENDENT_MODE`（`@ohos.multimedia.audio.d.ts:1583-1601`）。
   * 上游 `ReadAloudConfigContent.kt:176-183` 的开关文案是「允许与其他应用同时播放音频」。
   */
  ignoreAudioFocus: boolean;
  /**
   * 来电期间暂停朗读，对应上游 `ReadAloudSettings.pauseReadAloudWhilePhoneCalls`
   * （`ReadAloudSettings.kt:61`，默认 false）。上游 `BaseReadAloudService.kt:1900-1910` 要求
   * 本项与 `ignoreAudioFocus` 同时为真才注册电话状态监听，所以面板上它依赖上一项（`:184-192` 的 `enabled`）。
   */
  pauseReadAloudWhilePhoneCalls: boolean;
  /**
   * 朗读服务唤醒锁，对应上游 `ReadAloudSettings.readAloudWakeLock`（`ReadAloudSettings.kt:63`，默认 false）。
   * 鸿蒙等价物是 `@ohos.runningLock` 的 `RunningLockType.BACKGROUND`（`@ohos.runningLock.d.ts:118`，
   * 权限 `ohos.permission.RUNNING_LOCK` 的 `availableLevel` 是 `normal`，普通应用可申请）。
   */
  readAloudWakeLock: boolean;
  /**
   * 退出阅读时继续朗读，对应上游 `ReadAloudSettings.keepReadAloudOnExit`
   * （`ReadAloudSettings.kt:66`，默认 false）。上游语义是「关闭阅读界面后不停朗读，继续在后台播放」。
   */
  keepReadAloudOnExit: boolean;
  /**
   * 媒体按钮 • 上一首/下一首，对应上游 `ReadAloudSettings.mediaButtonPerNext`
   * （`ReadAloudSettings.kt:73`，默认 false）。上游 `MediaButtonReceiver.kt:54`/`:62` 用它把媒体键
   * 在「上一段/下一段」与「上一章/下一章」之间切换；鸿蒙侧是 AVSession 的
   * `on('playNext')`/`on('playPrevious')`（`@ohos.multimedia.avsession.d.ts:887-927`）。
   */
  mediaButtonPerNext: boolean;
  /**
   * 流式播放音频，对应上游 `ReadAloudSettings.streamReadAloudAudio`
   * （`ReadAloudSettings.kt:77`，默认 false）。上游语义「即边下边播，网络不好时播放会断断续续，仅TTS源有效」；
   * 鸿蒙等价物是 `AVDataSrcDescriptor` + `createMediaSourceWithDataSource`（`@ohos.multimedia.media.d.ts:160-167`）。
   */
  streamReadAloudAudio: boolean;
  /**
   * 安卓媒体控制，对应上游 `ReadAloudSettings.androidMediaControlEnabled`
   * （`ReadAloudSettings.kt:75`，默认 false）。**平台边界**：上游语义是「用 Android Notification
   * MediaStyle 替换默认朗读通知」，鸿蒙的通知与媒体中心由 AVSession 统一承载，没有这个替换位。
   * 本字段只做存储与备份互通，不接消费者。
   */
  androidMediaControlEnabled: boolean;
  /**
   * 使用媒体通道，对应上游 `ReadAloudSettings.systemMediaControlCompatibilityChange`
   * （`ReadAloudSettings.kt:76`，默认 **true**）。**平台边界**：上游语义是「使用OEM厂商提供的媒体通道，
   * 可能解决一些通知无法显示的问题」，鸿蒙无 OEM 媒体通道选择位。本字段只做存储与备份互通。
   */
  systemMediaControlCompatibilityChange: boolean;
  /**
   * 全程响应耳机按键，对应上游 `ReadAloudSettings.mediaButtonOnExit`
   * （`ReadAloudSettings.kt:57`，默认 **true**，键名 `PreferKey.kt:145` 的 `mediaButtonOnExit`）。
   * 上游语义「即使退出软件也响应耳机按键」。
   */
  mediaButtonOnExit: boolean;
  /**
   * 耳机按键启动朗读，对应上游 `ReadAloudSettings.readAloudByMediaButton`
   * （`ReadAloudSettings.kt:58`，默认 false，键名 `PreferKey.kt:216` 的 `readAloudByMediaButton`）。
   */
  readAloudByMediaButton: boolean;
  /**
   * 按页朗读（旧开关），对应上游 `ReadAloudSettings.readAloudByPage`
   * （`ReadAloudSettings.kt:73`，默认 false，键名 `PreferKey.kt:43` 的 `readAloudByPage`）。
   *
   * 上游 `ReadAloudSettingsRepository.kt:135-149 compatContentSplitMode()` 会把它**一次性**迁移进
   * `readAloudContentSplitMode`（迁移标记 `ReadAloudContentSplitMigrated` 保证只搬一次）。本地保留
   * 本字段只为备份互通与迁移读取，不参与运行时判定。
   */
  readAloudByPage: boolean;
  /**
   * 正文选中后朗读的触发方式，对应上游 `ReadAloudSettings.contentSelectSpeakMode`
   * （`ReadAloudSettings.kt:105`，默认 0，键名 `PreferKey.kt:291` 的 `contentReadAloudMod`）。
   * 上游唯一消费点 `ReadBookViewModel.kt:1497`。
   */
  contentSelectSpeakMode: number;
  /**
   * 试听文本，对应上游 `ReadAloudSettings.voicePreviewText`（`ReadAloudSettings.kt:54`，默认 null
   * 即用内置默认）。上游 `PreferKey.kt:45` 的键名是 `voicePreviewText`。
   */
  voicePreviewText: string;
  /**
   * 朗读引擎标识，对应上游 `ReadAloudSettings.ttsEngine`（`ReadAloudSettings.kt:53`，默认 null）。
   * 上游 `PreferKey.kt:44` 的键名是 `appTtsEngine`。空串等价上游的 null。
   */
  ttsEngine: string;
}

/** 32 字段默认值，全部照上游 ReadAloudSettings.kt 的 data class 默认值。 */
export const DEFAULT_READ_ALOUD_SETTINGS: ReadAloudSettingsSnapshot = {
  ttsSpeechRate: 5,
  ttsFollowSys: true,
  mediaButtonOnExit: true,
  readAloudByMediaButton: false,
  readAloudByPage: false,
  contentSelectSpeakMode: 0,
  ttsParagraphInterval: 0,
  contentSplitMode: 'default',
  contentSplitSymbols: '',
  useMultiSpeaker: true,
  showReadAloudCapsule: true,
  capsuleAutoCollapse: true,
  capsuleOffsetX: 0,
  capsuleOffsetY: 0,
  ttsTimer: 0,
  timerMode: 'minute',
  timerChapters: 0,
  finishCurrentChapterAfterTimer: false,
  defaultInterface: 'classic',
  preSynthesisConcurrency: 3,
  audioCacheCleanTime: 10,
  playerBgMode: 1,
  multiRoleCast: false,
  bgmAssign: false,
  preDownloadNum: 10,
  audioPreDownloadNum: 10,
  speechAnalysisMode: 'rule',
  speechAnalysisReasoningLevel: 'off',
  ignoreAudioFocus: false,
  pauseReadAloudWhilePhoneCalls: false,
  readAloudWakeLock: false,
  keepReadAloudOnExit: false,
  mediaButtonPerNext: false,
  streamReadAloudAudio: false,
  androidMediaControlEnabled: false,
  systemMediaControlCompatibilityChange: true,
  voicePreviewText: '',
  ttsEngine: ''
};

/**
 * 32 个键写进 Android config.xml 时的标签类型，键名即偏好键名（上游 PreferKey）。
 * 供 BackupRepository 逐个 upsert 时选标签用；contentSplitSymbols 上游是 Set<String>，
 * 本地按任务书用逗号串存，写出用 string 标签（本地扩展，读回仍是同一个串）。
 */
export const READ_ALOUD_SETTINGS_ANDROID_TYPES: Map<string, string> = new Map<string, string>([
  ['ttsSpeechRate', 'int'],
  ['ttsFollowSys', 'boolean'],
  ['mediaButtonOnExit', 'boolean'],
  ['readAloudByMediaButton', 'boolean'],
  ['readAloudByPage', 'boolean'],
  ['contentReadAloudMod', 'int'],
  ['ttsParagraphInterval', 'int'],
  ['readAloudContentSplitMode', 'string'],
  ['readAloudContentSplitSymbols', 'string'],
  ['useMultiSpeaker', 'boolean'],
  ['showReadAloudCapsule', 'boolean'],
  ['capsuleAutoCollapse', 'boolean'],
  ['read_aloud_capsule_offset_x', 'float'],
  ['read_aloud_capsule_offset_y', 'float'],
  ['ttsTimer', 'int'],
  ['readAloudTimerMode', 'string'],
  ['readAloudTimerChapters', 'int'],
  ['defaultReadAloudInterface', 'string'],
  ['ttsPreSynthesisConcurrency', 'int'],
  ['audioCacheCleanTime', 'int'],
  ['readAloudPlayerBgMode', 'int'],
  ['multiRoleCast', 'boolean'],
  ['bgmAssign', 'boolean'],
  ['finishCurrentChapterAfterTimer', 'boolean'],
  ['preDownloadNum', 'int'],
  ['audioPreDownloadNum', 'int'],
  ['speechAnalysisMode', 'string'],
  ['speechAnalysisReasoningLevel', 'string'],
  ['ignoreAudioFocus', 'boolean'],
  ['pauseReadAloudWhilePhoneCalls', 'boolean'],
  ['readAloudWakeLock', 'boolean'],
  ['keepReadAloudOnExit', 'boolean'],
  ['mediaButtonPerNext', 'boolean'],
  ['streamReadAloudAudio', 'boolean'],
  ['readAloudAndroidMediaControl', 'boolean'],
  ['systemMediaControlCompatibilityChange', 'boolean'],
  ['voicePreviewText', 'string'],
  ['appTtsEngine', 'string']
]);

export function copyReadAloudSettings(settings: ReadAloudSettingsSnapshot): ReadAloudSettingsSnapshot {
  return {
    ttsSpeechRate: settings.ttsSpeechRate,
    ttsFollowSys: settings.ttsFollowSys,
    mediaButtonOnExit: settings.mediaButtonOnExit,
    readAloudByMediaButton: settings.readAloudByMediaButton,
    readAloudByPage: settings.readAloudByPage,
    contentSelectSpeakMode: settings.contentSelectSpeakMode,
    ttsParagraphInterval: settings.ttsParagraphInterval,
    contentSplitMode: settings.contentSplitMode,
    contentSplitSymbols: settings.contentSplitSymbols,
    useMultiSpeaker: settings.useMultiSpeaker,
    showReadAloudCapsule: settings.showReadAloudCapsule,
    capsuleAutoCollapse: settings.capsuleAutoCollapse,
    capsuleOffsetX: settings.capsuleOffsetX,
    capsuleOffsetY: settings.capsuleOffsetY,
    ttsTimer: settings.ttsTimer,
    timerMode: settings.timerMode,
    timerChapters: settings.timerChapters,
    finishCurrentChapterAfterTimer: settings.finishCurrentChapterAfterTimer,
    defaultInterface: settings.defaultInterface,
    preSynthesisConcurrency: settings.preSynthesisConcurrency,
    audioCacheCleanTime: settings.audioCacheCleanTime,
    playerBgMode: settings.playerBgMode,
    multiRoleCast: settings.multiRoleCast,
    bgmAssign: settings.bgmAssign,
    preDownloadNum: settings.preDownloadNum,
    audioPreDownloadNum: settings.audioPreDownloadNum,
    speechAnalysisMode: settings.speechAnalysisMode,
    speechAnalysisReasoningLevel: settings.speechAnalysisReasoningLevel,
    ignoreAudioFocus: settings.ignoreAudioFocus,
    pauseReadAloudWhilePhoneCalls: settings.pauseReadAloudWhilePhoneCalls,
    readAloudWakeLock: settings.readAloudWakeLock,
    keepReadAloudOnExit: settings.keepReadAloudOnExit,
    mediaButtonPerNext: settings.mediaButtonPerNext,
    streamReadAloudAudio: settings.streamReadAloudAudio,
    androidMediaControlEnabled: settings.androidMediaControlEnabled,
    systemMediaControlCompatibilityChange: settings.systemMediaControlCompatibilityChange,
    voicePreviewText: settings.voicePreviewText,
    ttsEngine: settings.ttsEngine
  };
}

export class ReadAloudSettingsRepository {
  private readonly preferenceName: string = 'legado_read_aloud_settings';
  private saveQueue: Promise<void> = Promise.resolve();
  /**
   * 同步快照：`currentSettings()` 的唯一数据源。
   *
   * 上游 `ReadAloudSettingsRepository.currentSettings` 是 `AppConfigStore.preferences` 的同步投影，
   * 而本地 `load()` 是异步读 preferences 库。为了让网关的 `currentSettings`（同步 getter）
   * 有真实来源，`load()` 成功与失败两条路径都要落这个快照；未 load 过时回落到默认值，
   * 与 `ReaderSettingsRepository.cachedSnapshot` 同范式。
   */
  private cachedSnapshot: ReadAloudSettingsSnapshot | undefined = undefined;

  /** 从偏好 store 读 32 键；任一读取异常都不覆盖已经读到的值，返回当前快照。 */
  async load(context: Context): Promise<ReadAloudSettingsSnapshot> {
    const settings: ReadAloudSettingsSnapshot = copyReadAloudSettings(DEFAULT_READ_ALOUD_SETTINGS);
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      settings.ttsSpeechRate = await store.get('ttsSpeechRate', DEFAULT_READ_ALOUD_SETTINGS.ttsSpeechRate) as number;
      settings.ttsFollowSys = await store.get('ttsFollowSys', DEFAULT_READ_ALOUD_SETTINGS.ttsFollowSys) as boolean;
      settings.mediaButtonOnExit = await store.get('mediaButtonOnExit', DEFAULT_READ_ALOUD_SETTINGS.mediaButtonOnExit) as boolean;
      settings.readAloudByMediaButton = await store.get('readAloudByMediaButton', DEFAULT_READ_ALOUD_SETTINGS.readAloudByMediaButton) as boolean;
      settings.readAloudByPage = await store.get('readAloudByPage', DEFAULT_READ_ALOUD_SETTINGS.readAloudByPage) as boolean;
      settings.contentSelectSpeakMode = await store.get('contentReadAloudMod', DEFAULT_READ_ALOUD_SETTINGS.contentSelectSpeakMode) as number;
      settings.ttsParagraphInterval = await store.get('ttsParagraphInterval', DEFAULT_READ_ALOUD_SETTINGS.ttsParagraphInterval) as number;
      settings.contentSplitMode = await store.get('readAloudContentSplitMode', DEFAULT_READ_ALOUD_SETTINGS.contentSplitMode) as string;
      settings.contentSplitSymbols = await store.get('readAloudContentSplitSymbols', DEFAULT_READ_ALOUD_SETTINGS.contentSplitSymbols) as string;
      settings.useMultiSpeaker = await store.get('useMultiSpeaker', DEFAULT_READ_ALOUD_SETTINGS.useMultiSpeaker) as boolean;
      settings.showReadAloudCapsule = await store.get('showReadAloudCapsule', DEFAULT_READ_ALOUD_SETTINGS.showReadAloudCapsule) as boolean;
      settings.capsuleAutoCollapse = await store.get('capsuleAutoCollapse', DEFAULT_READ_ALOUD_SETTINGS.capsuleAutoCollapse) as boolean;
      settings.capsuleOffsetX = await store.get('read_aloud_capsule_offset_x', DEFAULT_READ_ALOUD_SETTINGS.capsuleOffsetX) as number;
      settings.capsuleOffsetY = await store.get('read_aloud_capsule_offset_y', DEFAULT_READ_ALOUD_SETTINGS.capsuleOffsetY) as number;
      settings.ttsTimer = await store.get('ttsTimer', DEFAULT_READ_ALOUD_SETTINGS.ttsTimer) as number;
      settings.timerMode = await store.get('readAloudTimerMode', DEFAULT_READ_ALOUD_SETTINGS.timerMode) as string;
      settings.timerChapters = await store.get('readAloudTimerChapters', DEFAULT_READ_ALOUD_SETTINGS.timerChapters) as number;
      settings.finishCurrentChapterAfterTimer = await store.get('finishCurrentChapterAfterTimer', DEFAULT_READ_ALOUD_SETTINGS.finishCurrentChapterAfterTimer) as boolean;
      settings.defaultInterface = await store.get('defaultReadAloudInterface', DEFAULT_READ_ALOUD_SETTINGS.defaultInterface) as string;
      settings.preSynthesisConcurrency = await store.get('ttsPreSynthesisConcurrency', DEFAULT_READ_ALOUD_SETTINGS.preSynthesisConcurrency) as number;
      settings.audioCacheCleanTime = await store.get('audioCacheCleanTime', DEFAULT_READ_ALOUD_SETTINGS.audioCacheCleanTime) as number;
      settings.playerBgMode = await store.get('readAloudPlayerBgMode', DEFAULT_READ_ALOUD_SETTINGS.playerBgMode) as number;
      settings.multiRoleCast = await store.get('multiRoleCast', DEFAULT_READ_ALOUD_SETTINGS.multiRoleCast) as boolean;
      settings.bgmAssign = await store.get('bgmAssign', DEFAULT_READ_ALOUD_SETTINGS.bgmAssign) as boolean;
      settings.preDownloadNum = await store.get('preDownloadNum', DEFAULT_READ_ALOUD_SETTINGS.preDownloadNum) as number;
      settings.audioPreDownloadNum = await store.get('audioPreDownloadNum', DEFAULT_READ_ALOUD_SETTINGS.audioPreDownloadNum) as number;
      settings.speechAnalysisMode = await store.get('speechAnalysisMode', DEFAULT_READ_ALOUD_SETTINGS.speechAnalysisMode) as string;
      settings.speechAnalysisReasoningLevel = await store.get('speechAnalysisReasoningLevel', DEFAULT_READ_ALOUD_SETTINGS.speechAnalysisReasoningLevel) as string;
      settings.ignoreAudioFocus = await store.get('ignoreAudioFocus', DEFAULT_READ_ALOUD_SETTINGS.ignoreAudioFocus) as boolean;
      settings.pauseReadAloudWhilePhoneCalls = await store.get('pauseReadAloudWhilePhoneCalls', DEFAULT_READ_ALOUD_SETTINGS.pauseReadAloudWhilePhoneCalls) as boolean;
      settings.readAloudWakeLock = await store.get('readAloudWakeLock', DEFAULT_READ_ALOUD_SETTINGS.readAloudWakeLock) as boolean;
      settings.keepReadAloudOnExit = await store.get('keepReadAloudOnExit', DEFAULT_READ_ALOUD_SETTINGS.keepReadAloudOnExit) as boolean;
      settings.mediaButtonPerNext = await store.get('mediaButtonPerNext', DEFAULT_READ_ALOUD_SETTINGS.mediaButtonPerNext) as boolean;
      settings.streamReadAloudAudio = await store.get('streamReadAloudAudio', DEFAULT_READ_ALOUD_SETTINGS.streamReadAloudAudio) as boolean;
      settings.androidMediaControlEnabled = await store.get('readAloudAndroidMediaControl', DEFAULT_READ_ALOUD_SETTINGS.androidMediaControlEnabled) as boolean;
      settings.systemMediaControlCompatibilityChange = await store.get('systemMediaControlCompatibilityChange', DEFAULT_READ_ALOUD_SETTINGS.systemMediaControlCompatibilityChange) as boolean;
      settings.voicePreviewText = await store.get('voicePreviewText', DEFAULT_READ_ALOUD_SETTINGS.voicePreviewText) as string;
      settings.ttsEngine = await store.get('appTtsEngine', DEFAULT_READ_ALOUD_SETTINGS.ttsEngine) as string;
      this.cachedSnapshot = settings;
    } catch (error) {
      console.error(`朗读偏好读取失败：${error instanceof Error ? error.message : String(error)}`);
      this.cachedSnapshot = settings;
    }
    return settings;
  }

  /**
   * 同步读当前快照。
   *
   * 与上游 `currentSettings` 语义一致：调用方拿到的就是「此刻的偏好值」。
   * 未 `load()` 过时返回默认值而不是抛错——上游 `AppConfigStore.preferences` 在首次读取前
   * 同样是默认值语义（DataStore 的 initialPreferences）。
   */
  currentSettings(): ReadAloudSettingsSnapshot {
    return this.cachedSnapshot !== undefined ? this.cachedSnapshot : DEFAULT_READ_ALOUD_SETTINGS;
  }

  /** 写 32 键，串行队列 + flush，范式与 ReaderSettingsRepository.save 一致。 */
  save(context: Context, settings: ReadAloudSettingsSnapshot): Promise<void> {
    const operation = this.saveQueue.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(context, this.preferenceName);
      await store.put('ttsSpeechRate', settings.ttsSpeechRate);
      await store.put('ttsFollowSys', settings.ttsFollowSys);
      await store.put('mediaButtonOnExit', settings.mediaButtonOnExit);
      await store.put('readAloudByMediaButton', settings.readAloudByMediaButton);
      await store.put('readAloudByPage', settings.readAloudByPage);
      await store.put('contentReadAloudMod', settings.contentSelectSpeakMode);
      await store.put('ttsParagraphInterval', settings.ttsParagraphInterval);
      await store.put('readAloudContentSplitMode', settings.contentSplitMode);
      await store.put('readAloudContentSplitSymbols', settings.contentSplitSymbols);
      await store.put('useMultiSpeaker', settings.useMultiSpeaker);
      await store.put('showReadAloudCapsule', settings.showReadAloudCapsule);
      await store.put('capsuleAutoCollapse', settings.capsuleAutoCollapse);
      await store.put('read_aloud_capsule_offset_x', settings.capsuleOffsetX);
      await store.put('read_aloud_capsule_offset_y', settings.capsuleOffsetY);
      await store.put('ttsTimer', settings.ttsTimer);
      await store.put('readAloudTimerMode', settings.timerMode);
      await store.put('readAloudTimerChapters', settings.timerChapters);
      await store.put('finishCurrentChapterAfterTimer', settings.finishCurrentChapterAfterTimer);
      await store.put('defaultReadAloudInterface', settings.defaultInterface);
      await store.put('ttsPreSynthesisConcurrency', settings.preSynthesisConcurrency);
      await store.put('audioCacheCleanTime', settings.audioCacheCleanTime);
      await store.put('readAloudPlayerBgMode', settings.playerBgMode);
      await store.put('multiRoleCast', settings.multiRoleCast);
      await store.put('bgmAssign', settings.bgmAssign);
      await store.put('preDownloadNum', settings.preDownloadNum);
      await store.put('audioPreDownloadNum', settings.audioPreDownloadNum);
      await store.put('speechAnalysisMode', settings.speechAnalysisMode);
      await store.put('speechAnalysisReasoningLevel', settings.speechAnalysisReasoningLevel);
      await store.put('ignoreAudioFocus', settings.ignoreAudioFocus);
      await store.put('pauseReadAloudWhilePhoneCalls', settings.pauseReadAloudWhilePhoneCalls);
      await store.put('readAloudWakeLock', settings.readAloudWakeLock);
      await store.put('keepReadAloudOnExit', settings.keepReadAloudOnExit);
      await store.put('mediaButtonPerNext', settings.mediaButtonPerNext);
      await store.put('streamReadAloudAudio', settings.streamReadAloudAudio);
      await store.put('readAloudAndroidMediaControl', settings.androidMediaControlEnabled);
      await store.put('systemMediaControlCompatibilityChange', settings.systemMediaControlCompatibilityChange);
      await store.put('voicePreviewText', settings.voicePreviewText);
      await store.put('appTtsEngine', settings.ttsEngine);
      await store.flush();
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    const withCache = operation.then((): void => {
      this.cachedSnapshot = settings;
    });
    return withCache;
  }

  /** 备份写出：转成 config.xml 键值对，键名即上游 PreferKey。 */
  toAndroidValues(settings: ReadAloudSettingsSnapshot): Map<string, string> {
    const values = new Map<string, string>();
    values.set('ttsSpeechRate', `${settings.ttsSpeechRate}`);
    values.set('ttsFollowSys', `${settings.ttsFollowSys}`);
    values.set('mediaButtonOnExit', `${settings.mediaButtonOnExit}`);
    values.set('readAloudByMediaButton', `${settings.readAloudByMediaButton}`);
    values.set('readAloudByPage', `${settings.readAloudByPage}`);
    values.set('contentReadAloudMod', `${settings.contentSelectSpeakMode}`);
    values.set('ttsParagraphInterval', `${settings.ttsParagraphInterval}`);
    values.set('readAloudContentSplitMode', settings.contentSplitMode);
    values.set('readAloudContentSplitSymbols', settings.contentSplitSymbols);
    values.set('useMultiSpeaker', `${settings.useMultiSpeaker}`);
    values.set('showReadAloudCapsule', `${settings.showReadAloudCapsule}`);
    values.set('capsuleAutoCollapse', `${settings.capsuleAutoCollapse}`);
    values.set('read_aloud_capsule_offset_x', `${settings.capsuleOffsetX}`);
    values.set('read_aloud_capsule_offset_y', `${settings.capsuleOffsetY}`);
    values.set('ttsTimer', `${settings.ttsTimer}`);
    values.set('readAloudTimerMode', settings.timerMode);
    values.set('readAloudTimerChapters', `${settings.timerChapters}`);
    values.set('finishCurrentChapterAfterTimer', `${settings.finishCurrentChapterAfterTimer}`);
    values.set('defaultReadAloudInterface', settings.defaultInterface);
    values.set('ttsPreSynthesisConcurrency', `${settings.preSynthesisConcurrency}`);
    values.set('audioCacheCleanTime', `${settings.audioCacheCleanTime}`);
    values.set('readAloudPlayerBgMode', `${settings.playerBgMode}`);
    values.set('multiRoleCast', `${settings.multiRoleCast}`);
    values.set('bgmAssign', `${settings.bgmAssign}`);
    values.set('preDownloadNum', `${settings.preDownloadNum}`);
    values.set('audioPreDownloadNum', `${settings.audioPreDownloadNum}`);
    values.set('speechAnalysisMode', settings.speechAnalysisMode);
    values.set('speechAnalysisReasoningLevel', settings.speechAnalysisReasoningLevel);
    values.set('ignoreAudioFocus', `${settings.ignoreAudioFocus}`);
    values.set('pauseReadAloudWhilePhoneCalls', `${settings.pauseReadAloudWhilePhoneCalls}`);
    values.set('readAloudWakeLock', `${settings.readAloudWakeLock}`);
    values.set('keepReadAloudOnExit', `${settings.keepReadAloudOnExit}`);
    values.set('mediaButtonPerNext', `${settings.mediaButtonPerNext}`);
    values.set('streamReadAloudAudio', `${settings.streamReadAloudAudio}`);
    values.set('readAloudAndroidMediaControl', `${settings.androidMediaControlEnabled}`);
    values.set('systemMediaControlCompatibilityChange', `${settings.systemMediaControlCompatibilityChange}`);
    values.set('voicePreviewText', settings.voicePreviewText);
    values.set('appTtsEngine', settings.ttsEngine);
    return values;
  }

  /**
   * 备份恢复：只覆盖 values 里确实存在的键，缺失的保持当前值，
   * 与上游恢复时逐项 readPreference 的语义、BookshelfLayoutRepository 范式一致。
   */
  mergeAndroidValues(
    current: ReadAloudSettingsSnapshot,
    values: Map<string, string>
  ): ReadAloudSettingsSnapshot {
    const merged = copyReadAloudSettings(current);
    const rate = this.parseAndroidInt(values.get('ttsSpeechRate'));
    if (rate !== undefined) { merged.ttsSpeechRate = rate; }
    const followSys = this.parseAndroidBoolean(values.get('ttsFollowSys'));
    if (followSys !== undefined) { merged.ttsFollowSys = followSys; }
    const mediaOnExit = this.parseAndroidBoolean(values.get('mediaButtonOnExit'));
    if (mediaOnExit !== undefined) { merged.mediaButtonOnExit = mediaOnExit; }
    const byMediaButton = this.parseAndroidBoolean(values.get('readAloudByMediaButton'));
    if (byMediaButton !== undefined) { merged.readAloudByMediaButton = byMediaButton; }
    const byPage = this.parseAndroidBoolean(values.get('readAloudByPage'));
    if (byPage !== undefined) { merged.readAloudByPage = byPage; }
    const selectSpeakMode = this.parseAndroidInt(values.get('contentReadAloudMod'));
    if (selectSpeakMode !== undefined) { merged.contentSelectSpeakMode = selectSpeakMode; }
    const interval = this.parseAndroidInt(values.get('ttsParagraphInterval'));
    if (interval !== undefined) { merged.ttsParagraphInterval = interval; }
    const splitMode = values.get('readAloudContentSplitMode');
    if (splitMode !== undefined) { merged.contentSplitMode = splitMode; }
    const splitSymbols = values.get('readAloudContentSplitSymbols');
    if (splitSymbols !== undefined) { merged.contentSplitSymbols = splitSymbols; }
    const multiSpeaker = this.parseAndroidBoolean(values.get('useMultiSpeaker'));
    if (multiSpeaker !== undefined) { merged.useMultiSpeaker = multiSpeaker; }
    const capsule = this.parseAndroidBoolean(values.get('showReadAloudCapsule'));
    if (capsule !== undefined) { merged.showReadAloudCapsule = capsule; }
    const autoCollapse = this.parseAndroidBoolean(values.get('capsuleAutoCollapse'));
    if (autoCollapse !== undefined) { merged.capsuleAutoCollapse = autoCollapse; }
    const offsetX = this.parseAndroidFloat(values.get('read_aloud_capsule_offset_x'));
    if (offsetX !== undefined) { merged.capsuleOffsetX = offsetX; }
    const offsetY = this.parseAndroidFloat(values.get('read_aloud_capsule_offset_y'));
    if (offsetY !== undefined) { merged.capsuleOffsetY = offsetY; }
    const timer = this.parseAndroidInt(values.get('ttsTimer'));
    if (timer !== undefined) { merged.ttsTimer = timer; }
    const timerMode = values.get('readAloudTimerMode');
    if (timerMode !== undefined) { merged.timerMode = timerMode; }
    const timerChapters = this.parseAndroidInt(values.get('readAloudTimerChapters'));
    if (timerChapters !== undefined) { merged.timerChapters = timerChapters; }
    const finishChapter = this.parseAndroidBoolean(values.get('finishCurrentChapterAfterTimer'));
    if (finishChapter !== undefined) { merged.finishCurrentChapterAfterTimer = finishChapter; }
    const defaultInterface = values.get('defaultReadAloudInterface');
    if (defaultInterface !== undefined) { merged.defaultInterface = defaultInterface; }
    const concurrency = this.parseAndroidInt(values.get('ttsPreSynthesisConcurrency'));
    if (concurrency !== undefined) { merged.preSynthesisConcurrency = concurrency; }
    const cleanTime = this.parseAndroidInt(values.get('audioCacheCleanTime'));
    if (cleanTime !== undefined) { merged.audioCacheCleanTime = cleanTime; }
    const bgMode = this.parseAndroidInt(values.get('readAloudPlayerBgMode'));
    if (bgMode !== undefined) { merged.playerBgMode = bgMode; }
    const multiRoleCast = this.parseAndroidBoolean(values.get('multiRoleCast'));
    if (multiRoleCast !== undefined) { merged.multiRoleCast = multiRoleCast; }
    const bgmAssign = this.parseAndroidBoolean(values.get('bgmAssign'));
    if (bgmAssign !== undefined) { merged.bgmAssign = bgmAssign; }
    const preDownloadNum = this.parseAndroidInt(values.get('preDownloadNum'));
    if (preDownloadNum !== undefined) { merged.preDownloadNum = preDownloadNum; }
    const audioPreDownloadNum = this.parseAndroidInt(values.get('audioPreDownloadNum'));
    if (audioPreDownloadNum !== undefined) { merged.audioPreDownloadNum = audioPreDownloadNum; }
    const speechAnalysisMode = values.get('speechAnalysisMode');
    if (speechAnalysisMode !== undefined) { merged.speechAnalysisMode = speechAnalysisMode; }
    const speechAnalysisReasoningLevel = values.get('speechAnalysisReasoningLevel');
    if (speechAnalysisReasoningLevel !== undefined) { merged.speechAnalysisReasoningLevel = speechAnalysisReasoningLevel; }
    const ignoreAudioFocus = this.parseAndroidBoolean(values.get('ignoreAudioFocus'));
    if (ignoreAudioFocus !== undefined) { merged.ignoreAudioFocus = ignoreAudioFocus; }
    const pauseOnCall = this.parseAndroidBoolean(values.get('pauseReadAloudWhilePhoneCalls'));
    if (pauseOnCall !== undefined) { merged.pauseReadAloudWhilePhoneCalls = pauseOnCall; }
    const wakeLock = this.parseAndroidBoolean(values.get('readAloudWakeLock'));
    if (wakeLock !== undefined) { merged.readAloudWakeLock = wakeLock; }
    const keepOnExit = this.parseAndroidBoolean(values.get('keepReadAloudOnExit'));
    if (keepOnExit !== undefined) { merged.keepReadAloudOnExit = keepOnExit; }
    const mediaPerNext = this.parseAndroidBoolean(values.get('mediaButtonPerNext'));
    if (mediaPerNext !== undefined) { merged.mediaButtonPerNext = mediaPerNext; }
    const streamAudio = this.parseAndroidBoolean(values.get('streamReadAloudAudio'));
    if (streamAudio !== undefined) { merged.streamReadAloudAudio = streamAudio; }
    const androidMedia = this.parseAndroidBoolean(values.get('readAloudAndroidMediaControl'));
    if (androidMedia !== undefined) { merged.androidMediaControlEnabled = androidMedia; }
    const mediaCompat = this.parseAndroidBoolean(values.get('systemMediaControlCompatibilityChange'));
    if (mediaCompat !== undefined) { merged.systemMediaControlCompatibilityChange = mediaCompat; }
    const previewText = values.get('voicePreviewText');
    if (previewText !== undefined) { merged.voicePreviewText = previewText; }
    const engine = values.get('appTtsEngine');
    if (engine !== undefined) { merged.ttsEngine = engine; }
    return merged;
  }

  private parseAndroidInt(raw: string | undefined): number | undefined {
    if (raw === undefined) { return undefined; }
    const value = Number.parseInt(raw, 10);
    return Number.isNaN(value) ? undefined : value;
  }

  private parseAndroidFloat(raw: string | undefined): number | undefined {
    if (raw === undefined) { return undefined; }
    const value = Number.parseFloat(raw);
    return Number.isNaN(value) ? undefined : value;
  }

  private parseAndroidBoolean(raw: string | undefined): boolean | undefined {
    if (raw === undefined) { return undefined; }
    if (raw === 'true') { return true; }
    if (raw === 'false') { return false; }
    return undefined;
  }
}
