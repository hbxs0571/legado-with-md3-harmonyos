/**
 * 由上游 `PlaybackCapsuleState.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 *
 * 生成器把上游 `enum class PlaybackCapsuleSource { ReadAloud, AudioBook }` 转成了空 interface
 * （它只认 `enum class` 带构造参数的那种），这里按本仓领域枚举的既有写法
 * （见 `domain/model/PrivateAccess.ets` 的 `PrivateUnlockScope`）改成字符串枚举，
 * 取值与上游枚举名逐字一致，便于和 Kotlin 端日志/备份对照。
 */

/** 上游 `enum class PlaybackCapsuleSource`：胶囊当前承载的是哪一路播放。 */
export enum PlaybackCapsuleSource {
  /** 朗读（系统 TTS / HTTP TTS）。 */
  ReadAloud = 'ReadAloud',
  /** 有声书（音频播放服务）。 */
  AudioBook = 'AudioBook'
}

export interface PlaybackCapsuleState {
  source?: PlaybackCapsuleSource | undefined;
  bookUrl?: string;
  bookName?: string;
  author?: string;
  coverPath?: string | undefined;
  sourceOrigin?: string | undefined;
  isPaused?: boolean;
  progress?: number;
  inBookshelf?: boolean;
  chapterTitle?: string;
  chapterIndex?: number;
}

/** 上游 `PlaybackCapsuleState()` 无参构造：全部取默认值。 */
export function defaultPlaybackCapsuleState(): PlaybackCapsuleState {
  return {
    source: undefined,
    bookUrl: '',
    bookName: '',
    author: '',
    coverPath: undefined,
    sourceOrigin: undefined,
    isPaused: true,
    progress: 0,
    inBookshelf: true,
    chapterTitle: '',
    chapterIndex: -1
  };
}

/** 逐字段复制，避免调用方拿到内部快照后改到状态本体。 */
export function copyPlaybackCapsuleState(state: PlaybackCapsuleState): PlaybackCapsuleState {
  return {
    source: state.source,
    bookUrl: state.bookUrl,
    bookName: state.bookName,
    author: state.author,
    coverPath: state.coverPath,
    sourceOrigin: state.sourceOrigin,
    isPaused: state.isPaused,
    progress: state.progress,
    inBookshelf: state.inBookshelf,
    chapterTitle: state.chapterTitle,
    chapterIndex: state.chapterIndex
  };
}

/**
 * 上游 `selectPlaybackCapsule(readAloud, audioBook, currentSource)`（同文件末尾）：
 * 正在播放的会话优先；都暂停时保留当前会话；都停止（source 为 null）时回退到空状态。
 *
 * 逐行照抄上游语义：
 * ```
 * val candidates = listOf(readAloud, audioBook).filter { it.source != null }
 * val playing = candidates.filter { !it.isPaused }
 * val preferred = playing.ifEmpty { candidates }
 * return preferred.firstOrNull { it.source == currentSource }
 *     ?: preferred.firstOrNull() ?: PlaybackCapsuleState()
 * ```
 * 注意「都暂停时保留当前会话」是靠 `playing.ifEmpty { candidates }` 实现的——
 * 候选全在暂停态时 preferred 退化成全部候选，再用 currentSource 挑，等价于「保留当前会话」。
 */
export function selectPlaybackCapsule(readAloud: PlaybackCapsuleState,
  audioBook: PlaybackCapsuleState,
  currentSource: PlaybackCapsuleSource | undefined): PlaybackCapsuleState {
  const candidates: PlaybackCapsuleState[] = [];
  if (readAloud.source !== undefined) {
    candidates.push(readAloud);
  }
  if (audioBook.source !== undefined) {
    candidates.push(audioBook);
  }
  const playing: PlaybackCapsuleState[] = candidates.filter(
    (item: PlaybackCapsuleState): boolean => item.isPaused !== true);
  const preferred: PlaybackCapsuleState[] = playing.length > 0 ? playing : candidates;
  for (const item of preferred) {
    if (item.source === currentSource) {
      return item;
    }
  }
  if (preferred.length > 0) {
    return preferred[0];
  }
  return defaultPlaybackCapsuleState();
}
