/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookContentProcessGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookContentProcess } from '../../model/BookContentProcess';

export interface BookContentProcessGateway {
  getForChapter(bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]>;
  flowForChapter(bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]>;
  nextOrder(bookUrl: string): Promise<number>;
  upsert(process: BookContentProcess): Promise<void>;
  setEnabled(id: string, enabled: boolean): Promise<void>;
  delete(id: string): Promise<void>;
}
