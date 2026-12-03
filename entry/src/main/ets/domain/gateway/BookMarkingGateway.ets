/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookMarkingGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookMarking } from '../../data/entities/BookMarking';

export interface BookMarkingGateway {
  /**
   * 全部划线与笔记，供书签管理页按书聚合和跨书搜索。
   */
  flowAll(): Promise<BookMarking[]>;
  /**
   * 按「书名+作者」查，供保存去重/定位；chapterIndex 可空。
   */
  getByBook(bookName: string, bookAuthor: string, chapterIndex: number | undefined): Promise<BookMarking[]>;
  /**
   * 按「书名+作者」流式订阅全部章节，供目录 Sheet 笔记页跨源展示。
   */
  flowByBook(bookName: string, bookAuthor: string): Promise<BookMarking[]>;
  getById(id: string): Promise<BookMarking | undefined>;
  upsert(bookMarking: BookMarking): Promise<void>;
  setEnabled(id: string, enabled: boolean): Promise<void>;
  delete(id: string): Promise<void>;
}
