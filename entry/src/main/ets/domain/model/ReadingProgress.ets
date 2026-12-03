/**
 * 由上游 `ReadingProgress.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface ReadingProgress {
  name: string;
  author: string;
  durChapterIndex: number;
  durChapterPos: number;
  durChapterTime: number;
  durChapterTitle: string | undefined;
}
