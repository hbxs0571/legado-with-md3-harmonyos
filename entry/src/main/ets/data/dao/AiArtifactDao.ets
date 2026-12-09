/**
 * 上游 `data/dao/AiArtifactDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { AiArtifact } from '../../model/AiAssistant';

export class AiArtifactDao {
  /**
   * 上游 `@Query("select * from ai_artifacts where bookUrl = :bookUrl and taskType = :taskType order by chapterIndex, updatedAt desc")`
   * `fun observeBookArtifacts(bookUrl: String, taskType: String): Flow<List<AiArtifact>>`
   */
  static async observeBookArtifacts(context: Context, bookUrl: string, taskType: string): Promise<AiArtifact[]> {
    const sql: string = 'select * from ai_artifacts where bookUrl = ? and taskType = ? order by chapterIndex, updatedAt desc';
    const args: RdbValue[] = [bookUrl, taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiArtifact[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiArtifactDao.readAiArtifact(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_artifacts         where bookUrl = :bookUrl           and (:chapterIndex is null or chapterIndex = :chapterIndex)           and taskType = :taskType           and contentHash = :contentHash           and promptHash = :promptHash           and modelProfileId = :modelProfileId           and status = ${AiArtifact.STATUS_SUCCESS}         order by updatedAt desc         limit 1")`
   * `suspend fun getCachedArtifact( bookUrl: String, chapterIndex: Int?, taskType: String, contentHash: String, promptHash: String, modelProfileId: String ): AiArtifact?`
   */
  static async getCachedArtifact(context: Context, bookUrl: string, chapterIndex: number | undefined, taskType: string, contentHash: string, promptHash: string, modelProfileId: string): Promise<AiArtifact | undefined> {
    const sql: string = 'select * from ai_artifacts\n        where bookUrl = ?\n          and (? is null or chapterIndex = ?)\n          and taskType = ?\n          and contentHash = ?\n          and promptHash = ?\n          and modelProfileId = ?\n          and status = 2\n        order by updatedAt desc\n        limit 1';
    const args: RdbValue[] = [bookUrl, chapterIndex ?? null, chapterIndex ?? null, taskType, contentHash, promptHash, modelProfileId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiArtifactDao.readAiArtifact(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from ai_artifacts         where (:bookUrl is null or bookUrl = :bookUrl)           and (:taskType is null or taskType = :taskType)           and (:chapterIndex is null or chapterIndex = :chapterIndex)         order by updatedAt desc         limit :limit")`
   * `suspend fun queryArtifacts( bookUrl: String?, taskType: String?, chapterIndex: Int?, limit: Int ): List<AiArtifact>`
   */
  static async queryArtifacts(context: Context, bookUrl: string | undefined, taskType: string | undefined, chapterIndex: number | undefined, limit: number): Promise<AiArtifact[]> {
    const sql: string = 'select * from ai_artifacts\n        where (? is null or bookUrl = ?)\n          and (? is null or taskType = ?)\n          and (? is null or chapterIndex = ?)\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl ?? null, bookUrl ?? null, taskType ?? null, taskType ?? null, chapterIndex ?? null, chapterIndex ?? null, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiArtifact[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiArtifactDao.readAiArtifact(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_artifacts         where bookUrl = :bookUrl           and taskType = :taskType           and chapterIndex = :chapterIndex           and contentHash = :contentHash           and status = ${AiArtifact.STATUS_SUCCESS}         order by updatedAt desc         limit :limit")`
   * `suspend fun queryArtifactsByContentHash( bookUrl: String, taskType: String, chapterIndex: Int, contentHash: String, limit: Int ): List<AiArtifact>`
   */
  static async queryArtifactsByContentHash(context: Context, bookUrl: string, taskType: string, chapterIndex: number, contentHash: string, limit: number): Promise<AiArtifact[]> {
    const sql: string = 'select * from ai_artifacts\n        where bookUrl = ?\n          and taskType = ?\n          and chapterIndex = ?\n          and contentHash = ?\n          and status = 2\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, taskType, chapterIndex, contentHash, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiArtifact[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiArtifactDao.readAiArtifact(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from ai_artifacts where bookUrl = :bookUrl and taskType = :taskType")`
   * `suspend fun deleteBookArtifacts(bookUrl: String, taskType: String)`
   */
  static async deleteBookArtifacts(context: Context, bookUrl: string, taskType: string): Promise<void> {
    const sql: string = 'delete from ai_artifacts where bookUrl = ? and taskType = ?';
    const args: RdbValue[] = [bookUrl, taskType];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(artifact: AiArtifact)`
   */
  static async upsert(context: Context, artifact: AiArtifact): Promise<void> {
    const sql: string = 'insert or replace into `ai_artifacts` (`id`, `taskType`, `bookUrl`, `chapterIndex`, `contentHash`, `promptHash`, `modelProfileId`, `status`, `output`, `errorMessage`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      artifact.id,
      artifact.taskType,
      artifact.bookUrl,
      artifact.chapterIndex ?? null,
      artifact.contentHash,
      artifact.promptHash,
      artifact.modelProfileId,
      artifact.status,
      artifact.output ?? null,
      artifact.errorMessage ?? null,
      artifact.schemaVersion,
      artifact.createdAt,
      artifact.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `AiArtifactDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `ai_artifacts`';
    await RdbQuery.execute(context, sql);
  }

  private static readAiArtifact(resultSet: relationalStore.ResultSet): AiArtifact {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      taskType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'taskType')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      contentHash: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'contentHash')),
      promptHash: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'promptHash')),
      modelProfileId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'modelProfileId')),
      status: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'status')),
      output: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'output')),
      errorMessage: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'errorMessage')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
