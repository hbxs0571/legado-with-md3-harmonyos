/**
 * 由上游 `PlaybackCapsuleState.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface PlaybackCapsuleSource {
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
