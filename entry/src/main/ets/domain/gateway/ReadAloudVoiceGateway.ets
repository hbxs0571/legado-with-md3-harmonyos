/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadAloudVoiceGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookVoiceBinding } from '../../data/repository/CastRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';

export interface ReadAloudVoiceGateway {
  /**
   * 在一致的存储事务中同步目录，与引擎的导入/删除共用事务边界。
   */
  withTransaction<T>(block: () => Promise<T>): Promise<T>;
  countExcludedVoices(): Promise<number>;
  observeVoices(): Promise<ReadAloudVoice[]>;
  getVoices(): Promise<ReadAloudVoice[]>;
  getEnabledVoices(): Promise<ReadAloudVoice[]>;
  getVoice(id: string): Promise<ReadAloudVoice | undefined>;
  upsertVoice(voice: ReadAloudVoice): Promise<void>;
  deleteVoice(voice: ReadAloudVoice): Promise<void>;
  observeBindings(bookUrl: string): Promise<BookVoiceBinding[]>;
  getBindings(bookUrl: string): Promise<BookVoiceBinding[]>;
  getBinding(bookUrl: string, subjectType: string, subjectId: string): Promise<BookVoiceBinding | undefined>;
  upsertBinding(binding: BookVoiceBinding): Promise<void>;
  deleteBinding(binding: BookVoiceBinding): Promise<void>;
}
