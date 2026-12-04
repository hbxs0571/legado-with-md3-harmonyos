/**
 * 音频播放页契约。
 *
 * 上游 `ui/book/audio/AudioPlayContract.kt`（98 行）逐条对齐。
 *
 * 本文件把上游 import 的三个常量对象就地定义成枚举，因为本地没有对应文件：
 *  - `Status`（`constant/Status.kt`：STOP=0 / PLAY=1 / PAUSE=3）→ `PlayStatus`
 *  - `ReadAloudBgMode`（`constant/PreferKey.kt:509`：Solid=0 / Blur=1 /
 *    FlowingLight=2 / Transparent=3）→ `ReadAloudBgMode`
 *  - `CoverRatio`（`constant/PreferKey.kt:516`：Square=0 / Circle=1 / Book=2 /
 *    Unrestricted=3）→ `CoverRatio`
 *  - `AudioPlay.PlayMode`（`model/AudioPlay.kt:42`：LIST_END_STOP / SINGLE_LOOP /
 *    RANDOM / LIST_LOOP，`next()` 按此顺序循环）→ `AudioPlayMode`
 *
 * `PlayerChapterUi` 复用 `pages/ReadAloudPlayerPage.ets:45` 的 `PlayerChapterRow`
 * （字段同名同义），与 `ReadAloudPlayerContract.ets` 保持同一个类型。
 *
 * 播放引擎已落地（批4）：`model/AudioPlay.ets`（上游 `model/AudioPlay.kt` 481 行移植）+
 * `background/AudioPlayService.ets`（上游 `service/AudioPlayService.kt` 755 行移植，
 * 鸿蒙侧用 AVPlayer 替代 ExoPlayer）。这份契约目前仍没有 ViewModel 消费——播放页
 * 尚未接线，状态形状按上游写全，接线时直接复用。
 */
import { PlayerChapterRow } from '../../pages/ReadAloudPlayerPage';

/** 上游 `constant/Status.kt`。 */
export enum PlayStatus {
  STOP = 0,
  PLAY = 1,
  PAUSE = 3
}

/** 上游 `constant/PreferKey.kt:509 object ReadAloudBgMode`。 */
export enum ReadAloudBgMode {
  Solid = 0,
  Blur = 1,
  FlowingLight = 2,
  Transparent = 3
}

/** 上游 `constant/PreferKey.kt:516 object CoverRatio`。 */
export enum CoverRatio {
  Square = 0,
  Circle = 1,
  Book = 2,
  Unrestricted = 3
}

/** 上游 `model/AudioPlay.kt:42 enum class PlayMode`。 */
export enum AudioPlayMode {
  LIST_END_STOP = 0,
  SINGLE_LOOP = 1,
  RANDOM = 2,
  LIST_LOOP = 3
}

/** 上游 `PlayMode.next()`：四种模式按声明顺序循环。 */
export function audioPlayModeNext(mode: AudioPlayMode): AudioPlayMode {
  switch (mode) {
    case AudioPlayMode.LIST_END_STOP:
      return AudioPlayMode.SINGLE_LOOP;
    case AudioPlayMode.SINGLE_LOOP:
      return AudioPlayMode.RANDOM;
    case AudioPlayMode.RANDOM:
      return AudioPlayMode.LIST_LOOP;
    default:
      return AudioPlayMode.LIST_END_STOP;
  }
}

/** 上游 `AudioPlayContract.kt:46 AudioLyricLine`。 */
export interface AudioLyricLine {
  timestampMs: number;
  text: string;
}

/** 上游 `AudioPlayContract.kt:52 AudioPlaySheet`（6 支）。 */
export type AudioPlaySheetKind =
  'SkipCredits' | 'Gain' | 'Log' | 'CoverRatioOptions' | 'Speed' | 'Timer';

export interface AudioPlaySheet {
  kind: AudioPlaySheetKind;
}

export function audioPlaySheetSkipCredits(): AudioPlaySheet {
  return { kind: 'SkipCredits' };
}

export function audioPlaySheetGain(): AudioPlaySheet {
  return { kind: 'Gain' };
}

export function audioPlaySheetLog(): AudioPlaySheet {
  return { kind: 'Log' };
}

export function audioPlaySheetCoverRatioOptions(): AudioPlaySheet {
  return { kind: 'CoverRatioOptions' };
}

export function audioPlaySheetSpeed(): AudioPlaySheet {
  return { kind: 'Speed' };
}

export function audioPlaySheetTimer(): AudioPlaySheet {
  return { kind: 'Timer' };
}

/** 上游 `AudioPlayContract.kt:13-43 AudioPlayUiState`，26 个字段逐一照抄。 */
export interface AudioPlayUiState {
  bookUrl: string;
  bookName: string;
  author: string;
  coverPath: string | undefined;
  sourceOrigin: string | undefined;
  chapterIndex: number;
  chapterTitle: string;
  chapters: PlayerChapterRow[];
  lyricLines: AudioLyricLine[];
  status: PlayStatus;
  isLoading: boolean;
  position: number;
  duration: number;
  speed: number;
  timerMinutes: number;
  playMode: AudioPlayMode;
  bgMode: ReadAloudBgMode;
  coverRatio: CoverRatio;
  canLogin: boolean;
  wakeLockEnabled: boolean;
  mediaControlEnabled: boolean;
  canPrevious: boolean;
  canNext: boolean;
  openCredits: number;
  closeCredits: number;
  audioGain: number;
  activeSheet: AudioPlaySheet | undefined;
}

/** 上游 `AudioPlayUiState()` 默认值。 */
export function emptyAudioPlayUiState(): AudioPlayUiState {
  return {
    bookUrl: '',
    bookName: '',
    author: '',
    coverPath: undefined,
    sourceOrigin: undefined,
    chapterIndex: 0,
    chapterTitle: '',
    chapters: [],
    lyricLines: [],
    status: PlayStatus.STOP,
    isLoading: false,
    position: 0,
    duration: 0,
    speed: 1,
    timerMinutes: 0,
    playMode: AudioPlayMode.LIST_END_STOP,
    bgMode: ReadAloudBgMode.Blur,
    coverRatio: CoverRatio.Unrestricted,
    canLogin: false,
    wakeLockEnabled: false,
    mediaControlEnabled: false,
    canPrevious: false,
    canNext: false,
    openCredits: 0,
    closeCredits: 0,
    audioGain: 0,
    activeSheet: undefined
  };
}

/** 上游 `AudioPlayUiState.isPlaying get() = status == Status.PLAY`。 */
export function audioPlayIsPlaying(state: AudioPlayUiState): boolean {
  return state.status === PlayStatus.PLAY;
}

/**
 * 上游 `AudioPlayContract.kt:61-88 AudioPlayIntent`（26 支）。
 *
 * 这里用 enum 而不是字符串字面量联合：ArkTS 里字面量联合类型只能当类型用，
 * `switch (intent.kind) { case AudioPlayIntentKind.Init: … }` 会报
 * `only refers to a type, but is being used as a value here`。
 */
export enum AudioPlayIntentKind {
  Init = 'Init',
  Refresh = 'Refresh',
  TogglePlay = 'TogglePlay',
  Stop = 'Stop',
  PreviousChapter = 'PreviousChapter',
  NextChapter = 'NextChapter',
  SelectChapter = 'SelectChapter',
  SeekTo = 'SeekTo',
  ChangePlayMode = 'ChangePlayMode',
  SetSpeed = 'SetSpeed',
  SetTimer = 'SetTimer',
  SetOpenCredits = 'SetOpenCredits',
  SetCloseCredits = 'SetCloseCredits',
  SetAudioGain = 'SetAudioGain',
  CycleBgMode = 'CycleBgMode',
  SetCoverRatio = 'SetCoverRatio',
  OpenSheet = 'OpenSheet',
  DismissSheet = 'DismissSheet',
  ChangeSource = 'ChangeSource',
  Login = 'Login',
  CopyPlayUrl = 'CopyPlayUrl',
  EditSource = 'EditSource',
  ToggleWakeLock = 'ToggleWakeLock',
  ToggleMediaControl = 'ToggleMediaControl',
  SourceEdited = 'SourceEdited',
  BackPressed = 'BackPressed'
}

export interface AudioPlayIntent {
  kind: AudioPlayIntentKind;
  /** `Init` 的 bookUrl。 */
  textValue: string;
  /** `Init` 的 inBookshelf。 */
  boolValue: boolean;
  /** `SelectChapter` 的 index / `SetTimer` 的分钟 / `SetOpenCredits`、
   *  `SetCloseCredits` 的秒 / `SetAudioGain` 的增益 / `SetCoverRatio` 的值 /
   *  `SeekTo` 的毫秒位置。 */
  numberValue: number;
  /** `SetSpeed` 的倍速（小数，单独一个槽位以免与整数语义混用）。 */
  speedValue: number;
  /** `OpenSheet` 的弹窗。 */
  sheet: AudioPlaySheet | undefined;
}

function audioPlayIntent(kind: AudioPlayIntentKind): AudioPlayIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    numberValue: 0,
    speedValue: 0,
    sheet: undefined
  };
}

export function audioPlayIntentInit(bookUrl: string, inBookshelf: boolean): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.Init);
  it.textValue = bookUrl;
  it.boolValue = inBookshelf;
  return it;
}

export function audioPlayIntentRefresh(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.Refresh);
}

export function audioPlayIntentTogglePlay(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.TogglePlay);
}

export function audioPlayIntentStop(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.Stop);
}

export function audioPlayIntentPreviousChapter(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.PreviousChapter);
}

export function audioPlayIntentNextChapter(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.NextChapter);
}

export function audioPlayIntentSelectChapter(index: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SelectChapter);
  it.numberValue = index;
  return it;
}

export function audioPlayIntentSeekTo(positionMs: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SeekTo);
  it.numberValue = positionMs;
  return it;
}

export function audioPlayIntentChangePlayMode(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.ChangePlayMode);
}

export function audioPlayIntentSetSpeed(value: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetSpeed);
  it.speedValue = value;
  return it;
}

export function audioPlayIntentSetTimer(minutes: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetTimer);
  it.numberValue = minutes;
  return it;
}

export function audioPlayIntentSetOpenCredits(seconds: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetOpenCredits);
  it.numberValue = seconds;
  return it;
}

export function audioPlayIntentSetCloseCredits(seconds: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetCloseCredits);
  it.numberValue = seconds;
  return it;
}

export function audioPlayIntentSetAudioGain(gainMb: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetAudioGain);
  it.numberValue = gainMb;
  return it;
}

export function audioPlayIntentCycleBgMode(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.CycleBgMode);
}

export function audioPlayIntentSetCoverRatio(value: number): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.SetCoverRatio);
  it.numberValue = value;
  return it;
}

export function audioPlayIntentOpenSheet(sheet: AudioPlaySheet): AudioPlayIntent {
  const it = audioPlayIntent(AudioPlayIntentKind.OpenSheet);
  it.sheet = sheet;
  return it;
}

export function audioPlayIntentDismissSheet(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.DismissSheet);
}

export function audioPlayIntentChangeSource(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.ChangeSource);
}

export function audioPlayIntentLogin(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.Login);
}

export function audioPlayIntentCopyPlayUrl(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.CopyPlayUrl);
}

export function audioPlayIntentEditSource(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.EditSource);
}

export function audioPlayIntentToggleWakeLock(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.ToggleWakeLock);
}

export function audioPlayIntentToggleMediaControl(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.ToggleMediaControl);
}

export function audioPlayIntentSourceEdited(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.SourceEdited);
}

export function audioPlayIntentBackPressed(): AudioPlayIntent {
  return audioPlayIntent(AudioPlayIntentKind.BackPressed);
}

/** 上游 `AudioPlayContract.kt:90-98 AudioPlayEffect`（7 支）。 */
export type AudioPlayEffectKind =
  'Finish' | 'ShowToast' | 'OpenChangeSource' | 'OpenLogin' | 'CopyPlayUrl' |
  'OpenEditSource' | 'OpenBookReader';

export interface AudioPlayEffect {
  kind: AudioPlayEffectKind;
  /** `ShowToast` 的文案 / `OpenChangeSource` 的书名 / `OpenLogin`、
   *  `OpenEditSource` 的书源地址 / `OpenBookReader` 的书 URL。 */
  textValue: string;
  /** `OpenChangeSource` 的作者。 */
  secondText: string;
}

function audioPlayEffect(kind: AudioPlayEffectKind): AudioPlayEffect {
  return { kind: kind, textValue: '', secondText: '' };
}

export function audioPlayEffectFinish(): AudioPlayEffect {
  return audioPlayEffect('Finish');
}

export function audioPlayEffectShowToast(message: string): AudioPlayEffect {
  const it = audioPlayEffect('ShowToast');
  it.textValue = message;
  return it;
}

export function audioPlayEffectOpenChangeSource(bookName: string, author: string): AudioPlayEffect {
  const it = audioPlayEffect('OpenChangeSource');
  it.textValue = bookName;
  it.secondText = author;
  return it;
}

export function audioPlayEffectOpenLogin(sourceUrl: string): AudioPlayEffect {
  const it = audioPlayEffect('OpenLogin');
  it.textValue = sourceUrl;
  return it;
}

export function audioPlayEffectCopyPlayUrl(): AudioPlayEffect {
  return audioPlayEffect('CopyPlayUrl');
}

export function audioPlayEffectOpenEditSource(sourceUrl: string): AudioPlayEffect {
  const it = audioPlayEffect('OpenEditSource');
  it.textValue = sourceUrl;
  return it;
}

export function audioPlayEffectOpenBookReader(bookUrl: string): AudioPlayEffect {
  const it = audioPlayEffect('OpenBookReader');
  it.textValue = bookUrl;
  return it;
}
