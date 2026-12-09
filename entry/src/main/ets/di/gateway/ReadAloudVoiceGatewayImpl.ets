/**
 * 朗读声音网关实现。
 *
 * 上游 `data/repository/ReadAloudVoiceRepository.kt` 直接转发 `ReadAloudVoiceDao`，
 * `withTransaction` 用的是 `database.withTransaction { }`。本地对应物就是 `RdbQuery.inTransactionWith`，
 * 语义一致：已在事务里时并入外层，不再单开子事务（relationalStore 不支持 SQL 层 savepoint）。
 */

import { common } from '@kit.AbilityKit';
import { BookVoiceBinding } from '../../data/repository/CastRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { ReadAloudVoiceDao } from '../../data/dao/ReadAloudVoiceDao';
import { ReadAloudVoiceGateway } from '../../domain/gateway/ReadAloudVoiceGateway';
import { RdbQuery } from '../../data/repository/RdbQuery';
import { appContext } from '../AppContext';

export class ReadAloudVoiceGatewayImpl implements ReadAloudVoiceGateway {
  withTransaction<T>(block: () => Promise<T>): Promise<T> {
    return RdbQuery.inTransactionWith(appContext(), block);
  }

  async countExcludedVoices(): Promise<number> {
    return await ReadAloudVoiceDao.countExcludedVoices(appContext());
  }

  async observeVoices(): Promise<ReadAloudVoice[]> {
    return await ReadAloudVoiceDao.observeVoices(appContext());
  }

  async getVoices(): Promise<ReadAloudVoice[]> {
    return await ReadAloudVoiceDao.getVoices(appContext());
  }

  async getEnabledVoices(): Promise<ReadAloudVoice[]> {
    return await ReadAloudVoiceDao.getEnabledVoices(appContext());
  }

  async getVoice(id: string): Promise<ReadAloudVoice | undefined> {
    return await ReadAloudVoiceDao.getVoice(appContext(), id);
  }

  async upsertVoice(voice: ReadAloudVoice): Promise<void> {
    await ReadAloudVoiceDao.upsertVoice(appContext(), voice);
  }

  async deleteVoice(voice: ReadAloudVoice): Promise<void> {
    await ReadAloudVoiceDao.deleteVoice(appContext(), voice);
  }

  async observeBindings(bookUrl: string): Promise<BookVoiceBinding[]> {
    return await ReadAloudVoiceDao.observeBindings(appContext(), bookUrl);
  }

  async getBindings(bookUrl: string): Promise<BookVoiceBinding[]> {
    return await ReadAloudVoiceDao.getBindings(appContext(), bookUrl);
  }

  async getBinding(bookUrl: string, subjectType: string, subjectId: string): Promise<BookVoiceBinding | undefined> {
    return await ReadAloudVoiceDao.getBinding(appContext(), bookUrl, subjectType, subjectId);
  }

  async upsertBinding(binding: BookVoiceBinding): Promise<void> {
    await ReadAloudVoiceDao.upsertBinding(appContext(), binding);
  }

  async deleteBinding(binding: BookVoiceBinding): Promise<void> {
    await ReadAloudVoiceDao.deleteBinding(appContext(), binding);
  }
}
