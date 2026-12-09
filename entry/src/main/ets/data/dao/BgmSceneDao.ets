/**
 * 上游 `data/dao/BgmSceneDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BgmSceneMark } from '../repository/CastRepository';

export class BgmSceneDao {
  /**
   * 上游 `@Query("SELECT * FROM bgm_scene_marks WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex ORDER BY paragraphOrdinal")`
   * `suspend fun getChapter(bookUrl: String, chapterIndex: Int): List<BgmSceneMark>`
   */
  static async getChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<BgmSceneMark[]> {
    const sql: string = 'SELECT * FROM bgm_scene_marks WHERE bookUrl = ? AND chapterIndex = ? ORDER BY paragraphOrdinal';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BgmSceneMark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmSceneDao.readBgmSceneMark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM bgm_scene_marks WHERE bookUrl = :bookUrl")`
   * `suspend fun countForBook(bookUrl: String): Int`
   */
  static async countForBook(context: Context, bookUrl: string): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM bgm_scene_marks WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("DELETE FROM bgm_scene_marks WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex AND paragraphOrdinal = :ordinal")`
   * `suspend fun delete(bookUrl: String, chapterIndex: Int, ordinal: Int)`
   */
  static async delete(context: Context, bookUrl: string, chapterIndex: number, ordinal: number): Promise<void> {
    const sql: string = 'DELETE FROM bgm_scene_marks WHERE bookUrl = ? AND chapterIndex = ? AND paragraphOrdinal = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex, ordinal];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_scene_marks WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex")`
   * `suspend fun deleteChapter(bookUrl: String, chapterIndex: Int)`
   */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const sql: string = 'DELETE FROM bgm_scene_marks WHERE bookUrl = ? AND chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_scene_marks WHERE bookUrl = :bookUrl")`
   * `suspend fun deleteForBook(bookUrl: String)`
   */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM bgm_scene_marks WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_scene_marks SET trackName = :newName, updatedAt = :now WHERE trackName = :oldName AND poolName IN (:poolNames)")`
   * `suspend fun renameTrackInPools( oldName: String, newName: String, poolNames: List<String>, now: Long = System.currentTimeMillis(), )`
   */
  static async renameTrackInPools(context: Context, oldName: string, newName: string, poolNames: string[], now: number): Promise<void> {
    const poolNamesPlaceholders: string = poolNames.map(() => '?').join(', ');
    const sql: string = 'UPDATE bgm_scene_marks SET trackName = ?, updatedAt = ? WHERE trackName = ? AND poolName IN ' + '(' + poolNamesPlaceholders + ')';
    const args: RdbValue[] = [newName, now, oldName, ...poolNames];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun put(mark: BgmSceneMark)`
   */
  static async put(context: Context, mark: BgmSceneMark): Promise<void> {
    const sql: string = 'insert or replace into `bgm_scene_marks` (`bookUrl`, `chapterIndex`, `paragraphOrdinal`, `poolName`, `trackName`, `enabled`, `volume`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      mark.bookUrl,
      mark.chapterIndex,
      mark.paragraphOrdinal,
      mark.poolName,
      mark.trackName,
      mark.enabled,
      mark.volume,
      mark.createdAt,
      mark.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `BgmSceneDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `bgm_scene_marks`';
    await RdbQuery.execute(context, sql);
  }

  private static readBgmSceneMark(resultSet: relationalStore.ResultSet): BgmSceneMark {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      paragraphOrdinal: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'paragraphOrdinal')),
      poolName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolName')),
      trackName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'trackName')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      volume: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'volume')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
