/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/MangaReaderDataGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { MangaBookPresentation, MangaChapterContent, MangaProgressState, OpenedMangaBook } from '../model/manga/MangaReaderSessionModels';

export interface MangaReaderDataGateway {
  observeBookPresentation(bookUrl: string): Promise<MangaBookPresentation>;
  openBook(bookUrl: string | undefined, inBookshelf: boolean, chapterChanged: boolean): Promise<OpenedMangaBook>;
  loadChapter(bookUrl: string, chapterIndex: number): Promise<MangaChapterContent>;
  prefetchChapter(bookUrl: string, chapterIndex: number): Promise<void>;
  /**
   * Releases chapter-scoped resources outside the active reader window.
   */
  retainChapterResources(bookUrl: string, chapterIndexes: number[]): Promise<void>;
  releaseAllChapterResources(): Promise<void>;
  persistProgress(bookUrl: string, chapterIndex: number, pageIndex: number): Promise<void>;
  applyProgress(bookUrl: string, progress: MangaProgressState): Promise<void>;
  resume(bookUrl: string): Promise<void>;
  pause(bookUrl: string, inBookshelf: boolean): Promise<void>;
  syncProgress(bookUrl: string): Promise<MangaProgressState | undefined>;
}
