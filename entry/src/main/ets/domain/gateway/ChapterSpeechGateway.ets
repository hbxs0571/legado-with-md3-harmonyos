/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ChapterSpeechGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ChapterSpeechAnalysis, ChapterSpeechSegment } from '../../model/readaloud/ReadAloudSpeechModels';

export interface ChapterSpeechGateway {
  getAnalysis(bookUrl: string, chapterIndex: number, contentHash: string, resolverVersion: string): Promise<ChapterSpeechAnalysis | undefined>;
  upsertAnalysis(analysis: ChapterSpeechAnalysis): Promise<void>;
  saveAnalysis(analysis: ChapterSpeechAnalysis, segments: ChapterSpeechSegment[]): Promise<void>;
  getSegments(analysisId: string): Promise<ChapterSpeechSegment[]>;
  replaceSegments(analysisId: string, segments: ChapterSpeechSegment[]): Promise<void>;
  deleteChapter(bookUrl: string, chapterIndex: number): Promise<void>;
}
