/**
 * 由上游 `MangaReaderSessionModels.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface MangaBookState {
  bookUrl: string;
  name: string;
  author: string;
  coverUrl: string | undefined;
  customCoverUrl: string | undefined;
  sourceOrigin: string | undefined;
  sourceName: string;
  sourceType: number | undefined;
  inBookshelf: boolean;
  scrollMode: number | undefined;
  sidePaddingDp: number | undefined;
  isLocal: boolean;
}

export interface MangaBookPresentation {
  scrollMode: number | undefined;
  sidePaddingDp: number | undefined;
}

export interface OpenedMangaBook {
  book: MangaBookState;
  chapterIndex: number;
  pageIndex: number;
  chapterCount: number;
  newerProgress?: MangaProgressState | undefined;
}

export interface MangaLoadToken {
  sessionId: MangaSessionId;
  revision: number;
  bookUrl: string;
  chapterIndex: number;
}

export interface MangaChapterState {
}

export interface MangaSessionState {
  sessionId: MangaSessionId;
  revision?: number;
  book?: MangaBookState | undefined;
  chapterIndex?: number;
  pageIndex?: number;
  chapterCount?: number;
  previousChapter?: MangaChapterState;
  currentChapter?: MangaChapterState;
  nextChapter?: MangaChapterState;
  resumed?: boolean;
  openError?: string | undefined;
}

export interface MangaSessionCommand {
}

export interface MangaSessionEvent {
}

export interface MangaProgressState {
  bookName: string;
  bookAuthor: string;
  chapterIndex: number;
  pageIndex: number;
  chapterTitle: string | undefined;
  updatedAt: number;
}

export interface MangaChapterContent {
  chapterIndex: number;
  chapterTitle: string;
  chapterUrl: string | undefined;
  pages: MangaPageContent[];
  isVolume: boolean;
}

export interface MangaPageContent {
  imageUrl: string;
  pageIndex: number;
  pageCount: number;
}
