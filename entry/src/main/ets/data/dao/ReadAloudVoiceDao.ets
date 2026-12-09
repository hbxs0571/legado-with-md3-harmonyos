/**
 * 上游 `data/dao/ReadAloudVoiceDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookVoiceBinding } from '../repository/CastRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';

export class ReadAloudVoiceDao {
  /**
   * 上游 `@Query("select * from read_aloud_voices where excluded = 0 order by available desc, enabled desc, displayName collate nocase")`
   * `fun observeVoices(): Flow<List<ReadAloudVoiceEntity>>`
   */
  static async observeVoices(context: Context): Promise<ReadAloudVoice[]> {
    const sql: string = 'select * from read_aloud_voices where excluded = 0 order by available desc, enabled desc, displayName collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadAloudVoice[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readReadAloudVoice(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from read_aloud_voices order by available desc, enabled desc, displayName collate nocase")`
   * `suspend fun getVoices(): List<ReadAloudVoiceEntity>`
   */
  static async getVoices(context: Context): Promise<ReadAloudVoice[]> {
    const sql: string = 'select * from read_aloud_voices order by available desc, enabled desc, displayName collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadAloudVoice[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readReadAloudVoice(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from read_aloud_voices where enabled = 1 and available = 1 and excluded = 0 and (engineType != 'http' or exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)) order by displayName collate nocase")`
   * `suspend fun getEnabledVoices(): List<ReadAloudVoiceEntity>`
   */
  static async getEnabledVoices(context: Context): Promise<ReadAloudVoice[]> {
    const sql: string = 'select * from read_aloud_voices where enabled = 1 and available = 1 and excluded = 0 and (engineType != \'http\' or exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)) order by displayName collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadAloudVoice[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readReadAloudVoice(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(*) from read_aloud_voices where excluded = 1")`
   * `suspend fun countExcludedVoices(): Int`
   */
  static async countExcludedVoices(context: Context): Promise<number> {
    const sql: string = 'select count(*) from read_aloud_voices where excluded = 1';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select emotionCatalogJson from read_aloud_voices where engineType = 'http' and engineId = :engineId and managedBy = 'http_source_catalog' and emotionCatalogJson != '[]' order by id limit 1")`
   * `fun getHttpEmotionCatalog(engineId: String): String?`
   */
  static async getHttpEmotionCatalog(context: Context, engineId: string): Promise<string | undefined> {
    const sql: string = 'select emotionCatalogJson from read_aloud_voices where engineType = \'http\' and engineId = ? and managedBy = \'http_source_catalog\' and emotionCatalogJson != \'[]\' order by id limit 1';
    const args: RdbValue[] = [engineId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalText(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("delete from read_aloud_voices where engineType = 'http' and engineId = :engineId")`
   * `suspend fun deleteHttpVoices(engineId: String)`
   */
  static async deleteHttpVoices(context: Context, engineId: string): Promise<void> {
    const sql: string = 'delete from read_aloud_voices where engineType = \'http\' and engineId = ?';
    const args: RdbValue[] = [engineId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from read_aloud_voices where engineType = 'http' and not exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)")`
   * `suspend fun deleteOrphanedHttpVoices()`
   */
  static async deleteOrphanedHttpVoices(context: Context): Promise<void> {
    const sql: string = 'delete from read_aloud_voices where engineType = \'http\' and not exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("select * from read_aloud_voices where id = :id limit 1")`
   * `suspend fun getVoice(id: String): ReadAloudVoiceEntity?`
   */
  static async getVoice(context: Context, id: string): Promise<ReadAloudVoice | undefined> {
    const sql: string = 'select * from read_aloud_voices where id = ? limit 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadAloudVoiceDao.readReadAloudVoice(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from book_voice_bindings where bookUrl = :bookUrl order by subjectType, subjectId")`
   * `fun observeBindings(bookUrl: String): Flow<List<BookVoiceBindingEntity>>`
   */
  static async observeBindings(context: Context, bookUrl: string): Promise<BookVoiceBinding[]> {
    const sql: string = 'select * from book_voice_bindings where bookUrl = ? order by subjectType, subjectId';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookVoiceBinding[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readBookVoiceBinding(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_voice_bindings where bookUrl = :bookUrl order by subjectType, subjectId")`
   * `suspend fun getBindings(bookUrl: String): List<BookVoiceBindingEntity>`
   */
  static async getBindings(context: Context, bookUrl: string): Promise<BookVoiceBinding[]> {
    const sql: string = 'select * from book_voice_bindings where bookUrl = ? order by subjectType, subjectId';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookVoiceBinding[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readBookVoiceBinding(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_voice_bindings where bookUrl = :bookUrl and subjectType = :subjectType and subjectId = :subjectId limit 1")`
   * `suspend fun getBinding( bookUrl: String, subjectType: String, subjectId: String, ): BookVoiceBindingEntity?`
   */
  static async getBinding(context: Context, bookUrl: string, subjectType: string, subjectId: string): Promise<BookVoiceBinding | undefined> {
    const sql: string = 'select * from book_voice_bindings where bookUrl = ? and subjectType = ? and subjectId = ? limit 1';
    const args: RdbValue[] = [bookUrl, subjectType, subjectId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadAloudVoiceDao.readBookVoiceBinding(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertVoices(voices: List<ReadAloudVoiceEntity>)`
   */
  static async upsertVoices(context: Context, voices: ReadAloudVoice[]): Promise<void> {
    const sql: string = 'insert or replace into `read_aloud_voices` (`id`, `engineType`, `engineId`, `speakerId`, `displayName`, `traitsJson`, `emotionCatalogJson`, `managedBy`, `enabled`, `available`, `excluded`, `revision`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of voices) {
        const args: RdbValue[] = [
          item.id,
          item.engineType,
          item.engineId,
          item.speakerId,
          item.displayName,
          item.traitsJson,
          item.emotionCatalogJson,
          item.managedBy,
          item.enabled,
          item.available,
          item.excluded,
          item.revision,
          item.createdAt,
          item.updatedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertVoice(voice: ReadAloudVoiceEntity)`
   */
  static async upsertVoice(context: Context, voice: ReadAloudVoice): Promise<void> {
    const sql: string = 'insert or replace into `read_aloud_voices` (`id`, `engineType`, `engineId`, `speakerId`, `displayName`, `traitsJson`, `emotionCatalogJson`, `managedBy`, `enabled`, `available`, `excluded`, `revision`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      voice.id,
      voice.engineType,
      voice.engineId,
      voice.speakerId,
      voice.displayName,
      voice.traitsJson,
      voice.emotionCatalogJson,
      voice.managedBy,
      voice.enabled,
      voice.available,
      voice.excluded,
      voice.revision,
      voice.createdAt,
      voice.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun deleteVoice(voice: ReadAloudVoiceEntity)`
   */
  static async deleteVoice(context: Context, voice: ReadAloudVoice): Promise<void> {
    const sql: string = 'delete from `read_aloud_voices` where `id` = ?';
    const args: RdbValue[] = [voice.id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertBinding(binding: BookVoiceBindingEntity)`
   */
  static async upsertBinding(context: Context, binding: BookVoiceBinding): Promise<void> {
    const sql: string = 'insert or replace into `book_voice_bindings` (`bookUrl`, `subjectType`, `subjectId`, `voiceId`, `locked`, `source`, `confidence`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      binding.bookUrl,
      binding.subjectType,
      binding.subjectId,
      binding.voiceId,
      binding.locked,
      binding.source,
      binding.confidence,
      binding.createdAt,
      binding.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun deleteBinding(binding: BookVoiceBindingEntity)`
   */
  static async deleteBinding(context: Context, binding: BookVoiceBinding): Promise<void> {
    const sql: string = 'delete from `book_voice_bindings` where `bookUrl` = ? and `subjectType` = ? and `subjectId` = ?';
    const args: RdbValue[] = [binding.bookUrl, binding.subjectType, binding.subjectId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `ReadAloudVoiceDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `read_aloud_voices`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 备份写出用：只取 engineType='http' 且 engineId 仍能在 httpTTS 里找到对应源的行。
   *
   * 上游没有这条查询——上游 `Backup.kt` 写音色时直接从 `ReadAloudVoiceDao.getVoices()`
   * 取全表再在内存里筛；本地在 SQL 层筛，是因为备份包里的孤儿音色会让恢复端
   * 生成一批指向不存在源的行（`Restore.kt:584` 只做反序列化，不校验 engineId）。
   */
  static async getHttpVoices(context: Context): Promise<ReadAloudVoice[]> {
    const sql: string = 'select * from read_aloud_voices where engineType = \'http\' and exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId) order by displayName collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadAloudVoice[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readReadAloudVoice(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 取 httpTTS 的 id 集合并转成字符串。
   *
   * 上游没有这条查询：`read_aloud_voices.engineId` 是 TEXT，而 `httpTTS.id` 是 INTEGER，
   * 比较时必须先 CAST。本地仓储在「恢复音色时排除孤儿行」处需要这个集合，
   * 放在 DAO 里是为了不再让仓储自己写 SQL。
   */
  static async getSourceIds(context: Context): Promise<string[]> {
    const sql: string = 'select cast(`id` as text) from `httpTTS`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: string[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.text(resultSet, 0));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 删掉全部 http 引擎音色（不动系统 TTS / 云 TTS 的行）。
   *
   * 上游没有这条查询：上游 `Restore.kt:583-586` 恢复音色时逐条 `deleteVoice`，
   * 本地在「恢复前先清掉旧 http 行」处需要整批删除，语义等价，只是少一次往返。
   */
  static async deleteAllHttpVoices(context: Context): Promise<void> {
    const sql: string = 'delete from `read_aloud_voices` where `engineType` = \'http\'';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 读全部 http 行，含 engineId 已不在 httpTTS 表里的孤儿行。
   *
   * 对应上游 `ReadAloudVoiceRepository.selectHttpAll`（目录同步的回收阶段必须看见孤儿，
   * 否则孤儿行永远删不掉）。与 getHttpVoices 的差别只在有没有 exists 过滤。
   */
  static async getAllHttpVoices(context: Context): Promise<ReadAloudVoice[]> {
    const sql: string = 'select * from `read_aloud_voices` where `engineType` = \'http\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadAloudVoice[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudVoiceDao.readReadAloudVoice(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 本地扩展（上游 `ReadAloudVoiceDao` 没有）：删书时清掉本书全部音色绑定。
   *
   * 上游删书时靠逐角色 `deleteBinding`；本地仓储按书清理需要一条语句。
   */
  static async deleteBindingsForBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM book_voice_bindings WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  private static readBookVoiceBinding(resultSet: relationalStore.ResultSet): BookVoiceBinding {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      subjectType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'subjectType')),
      subjectId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'subjectId')),
      voiceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceId')),
      locked: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'locked')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readReadAloudVoice(resultSet: relationalStore.ResultSet): ReadAloudVoice {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      engineType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'engineType')),
      engineId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'engineId')),
      speakerId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'speakerId')),
      displayName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'displayName')),
      traitsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'traitsJson')),
      emotionCatalogJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'emotionCatalogJson')),
      managedBy: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'managedBy')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      available: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'available')),
      excluded: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'excluded')),
      revision: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'revision')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
