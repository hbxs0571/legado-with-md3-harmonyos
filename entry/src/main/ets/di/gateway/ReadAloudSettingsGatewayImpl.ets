import { ReadAloudSettings } from '../../domain/model/settings/ReadAloudSettings';
import { ReadAloudSettingsGateway } from '../../domain/gateway/ReadAloudSettingsGateway';
import {
  DEFAULT_READ_ALOUD_SETTINGS,
  ReadAloudSettingsSnapshot,
  ReadAloudSettingsRepository
} from '../../data/repository/ReadAloudSettingsRepository';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/**
 * 听书设置网关实现。
 *
 * 上游 `ReadAloudSettingsRepository.kt` 的 `currentSettings` 是 `AppConfigStore.preferences` 的同步投影，
 * 本地由 `ReadAloudSettingsRepository.currentSettings()`（load 后缓存的快照）承担同一职责。
 *
 * 三方字段口径（上游 36 / 领域 36 / 本地 38）差异只有三处：
 * - `ttsPreSynthesisConcurrency`（上游）↔ `preSynthesisConcurrency`（本地，去掉了 tts 前缀）
 * - `contentSplitSymbols`：上游 `Set<String>`、领域 `string[]`、本地逗号分隔 `string`
 * - `preDownloadNum` / `playerBgMode` 是本地扩展字段，写回时从 fallback 原样保留
 */
export class ReadAloudSettingsGatewayImpl implements ReadAloudSettingsGateway {
  get currentSettings(): ReadAloudSettings {
    return toDomain(appContainer().readAloudSettings.currentSettings());
  }

  get settings(): Promise<ReadAloudSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: ReadAloudSettings) => ReadAloudSettings): Promise<void> {
    const repository: ReadAloudSettingsRepository = appContainer().readAloudSettings;
    const context = appContext();
    await repository.load(context);
    const local: ReadAloudSettingsSnapshot = toLocal(transform(toDomain(repository.currentSettings())),
      repository.currentSettings());
    await repository.save(context, local);
  }

  private async loadSettings(): Promise<ReadAloudSettings> {
    const repository: ReadAloudSettingsRepository = appContainer().readAloudSettings;
    await repository.load(appContext());
    return toDomain(repository.currentSettings());
  }
}

/** 本地逗号串 → 领域数组；空串对应上游的空集合。 */
function symbolsToDomain(value: string): string[] {
  if (value === '') {
    return [];
  }
  return value.split(',');
}

/** 领域数组 → 本地逗号串；空数组对应上游的空集合。 */
function symbolsToLocal(value: string[] | undefined, fallback: string): string {
  if (value === undefined) {
    return fallback;
  }
  return value.join(',');
}

/** 空串与 undefined 在两侧表达同一件事（未设置）。 */
function textToDomain(value: string): string | undefined {
  return value === '' ? undefined : value;
}

function textToLocal(value: string | undefined, fallback: string): string {
  return value === undefined ? fallback : value;
}

function numberOr(value: number | undefined, fallback: number): number {
  return value === undefined ? fallback : value;
}

function booleanOr(value: boolean | undefined, fallback: boolean): boolean {
  return value === undefined ? fallback : value;
}

function stringOr(value: string | undefined, fallback: string): string {
  return value === undefined ? fallback : value;
}

function toDomain(local: ReadAloudSettingsSnapshot): ReadAloudSettings {
  return {
    ttsEngine: textToDomain(local.ttsEngine),
    voicePreviewText: textToDomain(local.voicePreviewText),
    ttsParagraphInterval: local.ttsParagraphInterval,
    audioCacheCleanTime: local.audioCacheCleanTime,
    ignoreAudioFocus: local.ignoreAudioFocus,
    mediaButtonOnExit: local.mediaButtonOnExit,
    readAloudByMediaButton: local.readAloudByMediaButton,
    pauseReadAloudWhilePhoneCalls: local.pauseReadAloudWhilePhoneCalls,
    readAloudWakeLock: local.readAloudWakeLock,
    keepReadAloudOnExit: local.keepReadAloudOnExit,
    showReadAloudCapsule: local.showReadAloudCapsule,
    capsuleAutoCollapse: local.capsuleAutoCollapse,
    capsuleOffsetX: local.capsuleOffsetX,
    capsuleOffsetY: local.capsuleOffsetY,
    mediaButtonPerNext: local.mediaButtonPerNext,
    readAloudByPage: local.readAloudByPage,
    contentSplitMode: local.contentSplitMode,
    contentSplitSymbols: symbolsToDomain(local.contentSplitSymbols),
    androidMediaControlEnabled: local.androidMediaControlEnabled,
    systemMediaControlCompatibilityChange: local.systemMediaControlCompatibilityChange,
    streamReadAloudAudio: local.streamReadAloudAudio,
    ttsTimer: local.ttsTimer,
    finishCurrentChapterAfterTimer: local.finishCurrentChapterAfterTimer,
    timerMode: local.timerMode,
    timerChapters: local.timerChapters,
    ttsFollowSys: local.ttsFollowSys,
    ttsSpeechRate: local.ttsSpeechRate,
    speechAnalysisMode: local.speechAnalysisMode,
    speechAnalysisReasoningLevel: local.speechAnalysisReasoningLevel,
    useMultiSpeaker: local.useMultiSpeaker,
    multiRoleCast: local.multiRoleCast,
    bgmAssign: local.bgmAssign,
    defaultInterface: local.defaultInterface,
    contentSelectSpeakMode: local.contentSelectSpeakMode,
    audioPreDownloadNum: local.audioPreDownloadNum,
    ttsPreSynthesisConcurrency: local.preSynthesisConcurrency
  };
}

function toLocal(domain: ReadAloudSettings, fallback: ReadAloudSettingsSnapshot): ReadAloudSettingsSnapshot {
  return {
    ttsSpeechRate: numberOr(domain.ttsSpeechRate, fallback.ttsSpeechRate),
    ttsFollowSys: booleanOr(domain.ttsFollowSys, fallback.ttsFollowSys),
    ttsParagraphInterval: numberOr(domain.ttsParagraphInterval, fallback.ttsParagraphInterval),
    contentSplitMode: stringOr(domain.contentSplitMode, fallback.contentSplitMode),
    contentSplitSymbols: symbolsToLocal(domain.contentSplitSymbols, fallback.contentSplitSymbols),
    useMultiSpeaker: booleanOr(domain.useMultiSpeaker, fallback.useMultiSpeaker),
    showReadAloudCapsule: booleanOr(domain.showReadAloudCapsule, fallback.showReadAloudCapsule),
    capsuleAutoCollapse: booleanOr(domain.capsuleAutoCollapse, fallback.capsuleAutoCollapse),
    capsuleOffsetX: numberOr(domain.capsuleOffsetX, fallback.capsuleOffsetX),
    capsuleOffsetY: numberOr(domain.capsuleOffsetY, fallback.capsuleOffsetY),
    ttsTimer: numberOr(domain.ttsTimer, fallback.ttsTimer),
    timerMode: stringOr(domain.timerMode, fallback.timerMode),
    timerChapters: numberOr(domain.timerChapters, fallback.timerChapters),
    finishCurrentChapterAfterTimer:
      booleanOr(domain.finishCurrentChapterAfterTimer, fallback.finishCurrentChapterAfterTimer),
    defaultInterface: stringOr(domain.defaultInterface, fallback.defaultInterface),
    preSynthesisConcurrency: numberOr(domain.ttsPreSynthesisConcurrency, fallback.preSynthesisConcurrency),
    audioCacheCleanTime: numberOr(domain.audioCacheCleanTime, fallback.audioCacheCleanTime),
    playerBgMode: fallback.playerBgMode,
    multiRoleCast: booleanOr(domain.multiRoleCast, fallback.multiRoleCast),
    bgmAssign: booleanOr(domain.bgmAssign, fallback.bgmAssign),
    preDownloadNum: fallback.preDownloadNum,
    audioPreDownloadNum: numberOr(domain.audioPreDownloadNum, fallback.audioPreDownloadNum),
    speechAnalysisMode: stringOr(domain.speechAnalysisMode, fallback.speechAnalysisMode),
    speechAnalysisReasoningLevel:
      stringOr(domain.speechAnalysisReasoningLevel, fallback.speechAnalysisReasoningLevel),
    ignoreAudioFocus: booleanOr(domain.ignoreAudioFocus, fallback.ignoreAudioFocus),
    pauseReadAloudWhilePhoneCalls:
      booleanOr(domain.pauseReadAloudWhilePhoneCalls, fallback.pauseReadAloudWhilePhoneCalls),
    readAloudWakeLock: booleanOr(domain.readAloudWakeLock, fallback.readAloudWakeLock),
    keepReadAloudOnExit: booleanOr(domain.keepReadAloudOnExit, fallback.keepReadAloudOnExit),
    mediaButtonPerNext: booleanOr(domain.mediaButtonPerNext, fallback.mediaButtonPerNext),
    streamReadAloudAudio: booleanOr(domain.streamReadAloudAudio, fallback.streamReadAloudAudio),
    androidMediaControlEnabled:
      booleanOr(domain.androidMediaControlEnabled, fallback.androidMediaControlEnabled),
    systemMediaControlCompatibilityChange:
      booleanOr(domain.systemMediaControlCompatibilityChange, fallback.systemMediaControlCompatibilityChange),
    mediaButtonOnExit: booleanOr(domain.mediaButtonOnExit, fallback.mediaButtonOnExit),
    readAloudByMediaButton: booleanOr(domain.readAloudByMediaButton, fallback.readAloudByMediaButton),
    readAloudByPage: booleanOr(domain.readAloudByPage, fallback.readAloudByPage),
    contentSelectSpeakMode: numberOr(domain.contentSelectSpeakMode, fallback.contentSelectSpeakMode),
    voicePreviewText: textToLocal(domain.voicePreviewText, fallback.voicePreviewText),
    ttsEngine: textToLocal(domain.ttsEngine, fallback.ttsEngine)
  };
}

/** 未 load 时 `currentSettings()` 返回的默认值，导出供测试与降级路径共用。 */
export const READ_ALOUD_GATEWAY_DEFAULTS: ReadAloudSettings = toDomain(DEFAULT_READ_ALOUD_SETTINGS);
