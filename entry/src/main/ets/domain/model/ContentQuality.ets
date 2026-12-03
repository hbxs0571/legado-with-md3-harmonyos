// 正文清洗/质量筛查的模型，对齐上游 `domain/model/ContentQuality.kt`。
//
// 上游是四个 data class + 一个 enum：配置（章节范围、关键词、跳过开头字数）、
// 阶段（章节数 → 清洗 → 关键词匹配 → 排除 → 完成）、进度、单本结果。
export interface ContentQualityConfig {
  /** 章节范围描述（上游 `chapterSpec`，如 "0-20"）。 */
  chapterSpec: string;
  /** 命中即算「相关」的关键词。 */
  keywords: string[];
  /** 每章跳过开头多少字再匹配（避开章节标题与广告头）。 */
  skipHeadChars: number;
}

/** 上游 `ContentQualityStage`：阶段顺序即枚举顺序。 */
export enum ContentQualityStage {
  ChapterCount = 0,
  ContentCleaning = 1,
  KeywordMatching = 2,
  Excluding = 3,
  Completed = 4
}

export interface ContentQualityProgress {
  stage: ContentQualityStage;
  processedBooks: number;
  totalBooks: number;
  /** 当前正在处理的书名；上游默认空串。 */
  currentBookName: string;
}

/** 上游 `ContentQualityProgress` 的默认值（`currentBookName = ""`）。 */
export function contentQualityProgress(stage: ContentQualityStage, processedBooks: number,
  totalBooks: number, currentBookName: string = ''): ContentQualityProgress {
  return {
    stage: stage,
    processedBooks: processedBooks,
    totalBooks: totalBooks,
    currentBookName: currentBookName
  };
}

export interface ContentQualityResult {
  bookKey: string;
  sourceName: string;
  sampledChapterCount: number;
  matchedChapterCount: number;
  keywordHits: number;
  excluded: boolean;
  /** 上游可空；本地用空串表示「无错误」，非空即错误原因。 */
  errorMessage: string;
}
