/**
 * 朗读播放页契约。
 *
 * 上游 `ui/book/readaloud/player/ReadAloudPlayerContract.kt`（108 行）逐条对齐。
 * 本地差异：`ImmutableList` 用普通数组；`PlayerChapterUi` 用本地已有的
 * `PlayerChapterRow`（`pages/ReadAloudPlayerPage.ets:45`，字段同名同义）；
 * `ReadAloudVoiceItemUi` 复用 `readaloud/ReadAloudVoiceCatalog.ets:19`
 * （比上游多一个 `systemPerson`，是本地系统 TTS 回传所需，不是新增语义）。
 */
import { PlayerChapterRow } from '../../pages/ReadAloudPlayerPage';
import { ReadAloudVoiceItemUi } from '../../readaloud/ReadAloudVoiceCatalog';
import { ReadAloudTimerMode } from '../model/settings/ReadAloudSettings';

/** 上游 `ReadAloudPlayerContract.kt:9-13 ReadAloudTextLineUi`。 */
export interface ReadAloudTextLineUi {
  text: string;
  chapterPosition: number;
}

/** 上游 `ReadAloudPlayerSheet`（3 支）。 */
export type ReadAloudPlayerSheetKind = 'Speed' | 'Timer' | 'Voice';

export interface ReadAloudPlayerSheet {
  kind: ReadAloudPlayerSheetKind;
}

export function readAloudPlayerSheetSpeed(): ReadAloudPlayerSheet {
  return { kind: 'Speed' };
}

export function readAloudPlayerSheetTimer(): ReadAloudPlayerSheet {
  return { kind: 'Timer' };
}

export function readAloudPlayerSheetVoice(): ReadAloudPlayerSheet {
  return { kind: 'Voice' };
}

/** 上游 `ReadAloudPlayerContract.kt:15-53 ReadAloudPlayerUiState`（22 字段）。 */
export interface ReadAloudPlayerUiState {
  bookUrl: string;
  bookName: string;
  author: string;
  coverPath: string | undefined;
  sourceOrigin: string | undefined;
  chapterIndex: number;
  chapterTitle: string;
  chapters: PlayerChapterRow[];
  chapterText: string;
  textLines: ReadAloudTextLineUi[];
  activeTextLine: number;
  currentText: string;
  nextText: string;
  chapterPosition: number;
  chapterLength: number;
  engineName: string;
  speakerName: string;
  isPaused: boolean;
  /**
   * 朗读服务是否在跑（上游 `BaseReadAloudService.isRun`）。
   *
   * 全局胶囊的显隐以它为准，而不是会话状态：会话状态只在 play/pause/stop
   * 事件里更新，服务仍在跑时可能停在旧值。
   */
  readAloudRunning: boolean;
  speed: number;
  timerMinutes: number;
  /** 分钟定时到点后读完本章再停；只对分钟模式有意义。 */
  finishCurrentChapterAfterTimer: boolean;
  /** 定时模式：分钟 / 章节；两者互斥。 */
  timerMode: string;
  /** 章节定时剩余章数；0 表示未开启。 */
  timerChapters: number;
  bgMode: number;
  activeSheet: ReadAloudPlayerSheet | undefined;
  voices: ReadAloudVoiceItemUi[];
}

export function emptyReadAloudPlayerUiState(): ReadAloudPlayerUiState {
  return {
    bookUrl: '',
    bookName: '',
    author: '',
    coverPath: undefined,
    sourceOrigin: undefined,
    chapterIndex: -1,
    chapterTitle: '',
    chapters: [],
    chapterText: '',
    textLines: [],
    activeTextLine: -1,
    currentText: '',
    nextText: '',
    chapterPosition: 0,
    chapterLength: 1,
    engineName: '',
    speakerName: '',
    isPaused: false,
    readAloudRunning: false,
    speed: 10,
    timerMinutes: 0,
    finishCurrentChapterAfterTimer: false,
    timerMode: ReadAloudTimerMode.Minute,
    timerChapters: 0,
    bgMode: 0,
    activeSheet: undefined,
    voices: []
  };
}

/** 上游 `ReadAloudPlayerIntent`（20 支）。 */
export type ReadAloudPlayerIntentKind =
  'Refresh' | 'TogglePause' | 'StopReadAloud' |
  'PreviousChapter' | 'NextChapter' | 'PreviousParagraph' | 'NextParagraph' |
  'SwitchToClassic' | 'CycleBgMode' |
  'SelectChapter' | 'SetBgMode' | 'SetSpeed' | 'SetTimer' |
  'SetTimerMode' | 'SetTimerChapters' | 'SetFinishCurrentChapterAfterTimer' |
  'OpenSheet' | 'DismissSheet' | 'SeekTo' | 'SelectVoice';

export interface ReadAloudPlayerIntent {
  kind: ReadAloudPlayerIntentKind;
  /** 数值型意图（章节下标、背景模式、语速、定时分钟、章数、跳转位置）用这个槽位。 */
  numberValue: number;
  /** 文本型意图（定时模式、音色 id）用这个槽位。 */
  textValue: string;
  /** 布尔型意图（读完本章再停）用这个槽位。 */
  boolValue: boolean;
  /** `OpenSheet` 用这个槽位。 */
  sheet: ReadAloudPlayerSheet | undefined;
}

function playerIntent(kind: ReadAloudPlayerIntentKind): ReadAloudPlayerIntent {
  return { kind: kind, numberValue: 0, textValue: '', boolValue: false, sheet: undefined };
}

export function readAloudPlayerIntentRefresh(): ReadAloudPlayerIntent {
  return playerIntent('Refresh');
}

export function readAloudPlayerIntentTogglePause(): ReadAloudPlayerIntent {
  return playerIntent('TogglePause');
}

/** 悬浮胶囊上的停止按钮与经典控制面板同义。 */
export function readAloudPlayerIntentStopReadAloud(): ReadAloudPlayerIntent {
  return playerIntent('StopReadAloud');
}

export function readAloudPlayerIntentPreviousChapter(): ReadAloudPlayerIntent {
  return playerIntent('PreviousChapter');
}

export function readAloudPlayerIntentNextChapter(): ReadAloudPlayerIntent {
  return playerIntent('NextChapter');
}

export function readAloudPlayerIntentPreviousParagraph(): ReadAloudPlayerIntent {
  return playerIntent('PreviousParagraph');
}

export function readAloudPlayerIntentNextParagraph(): ReadAloudPlayerIntent {
  return playerIntent('NextParagraph');
}

export function readAloudPlayerIntentSwitchToClassic(): ReadAloudPlayerIntent {
  return playerIntent('SwitchToClassic');
}

export function readAloudPlayerIntentCycleBgMode(): ReadAloudPlayerIntent {
  return playerIntent('CycleBgMode');
}

export function readAloudPlayerIntentSelectChapter(index: number): ReadAloudPlayerIntent {
  const it = playerIntent('SelectChapter');
  it.numberValue = index;
  return it;
}

export function readAloudPlayerIntentSetBgMode(value: number): ReadAloudPlayerIntent {
  const it = playerIntent('SetBgMode');
  it.numberValue = value;
  return it;
}

export function readAloudPlayerIntentSetSpeed(value: number): ReadAloudPlayerIntent {
  const it = playerIntent('SetSpeed');
  it.numberValue = value;
  return it;
}

export function readAloudPlayerIntentSetTimer(minutes: number): ReadAloudPlayerIntent {
  const it = playerIntent('SetTimer');
  it.numberValue = minutes;
  return it;
}

/** 切换定时模式；切到分钟模式会清掉章节配额，反之亦然。 */
export function readAloudPlayerIntentSetTimerMode(value: string): ReadAloudPlayerIntent {
  const it = playerIntent('SetTimerMode');
  it.textValue = value;
  return it;
}

/** 章节定时剩余章数；0 表示关闭章节定时。 */
export function readAloudPlayerIntentSetTimerChapters(value: number): ReadAloudPlayerIntent {
  const it = playerIntent('SetTimerChapters');
  it.numberValue = value;
  return it;
}

/** 分钟定时到点后是否读完本章再停。 */
export function readAloudPlayerIntentSetFinishCurrentChapterAfterTimer(value: boolean): ReadAloudPlayerIntent {
  const it = playerIntent('SetFinishCurrentChapterAfterTimer');
  it.boolValue = value;
  return it;
}

export function readAloudPlayerIntentOpenSheet(sheet: ReadAloudPlayerSheet): ReadAloudPlayerIntent {
  const it = playerIntent('OpenSheet');
  it.sheet = sheet;
  return it;
}

export function readAloudPlayerIntentDismissSheet(): ReadAloudPlayerIntent {
  return playerIntent('DismissSheet');
}

export function readAloudPlayerIntentSeekTo(chapterPosition: number): ReadAloudPlayerIntent {
  const it = playerIntent('SeekTo');
  it.numberValue = chapterPosition;
  return it;
}

export function readAloudPlayerIntentSelectVoice(voiceId: string): ReadAloudPlayerIntent {
  const it = playerIntent('SelectVoice');
  it.textValue = voiceId;
  return it;
}

/** 上游 `ReadAloudPlayerEffect`（2 支）。 */
export type ReadAloudPlayerEffectKind = 'ReturnToClassic' | 'TtsCacheCleared';

export interface ReadAloudPlayerEffect {
  kind: ReadAloudPlayerEffectKind;
}

export function readAloudPlayerEffectReturnToClassic(): ReadAloudPlayerEffect {
  return { kind: 'ReturnToClassic' };
}

export function readAloudPlayerEffectTtsCacheCleared(): ReadAloudPlayerEffect {
  return { kind: 'TtsCacheCleared' };
}
