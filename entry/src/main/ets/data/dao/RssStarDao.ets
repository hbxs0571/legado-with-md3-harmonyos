/**
 * 上游 `data/dao/RssStarDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RssStar } from '../../model/RssStar';

export class RssStarDao {
  /**
   * 上游 `@Query("select * from rssStars order by starTime desc")`
   * `val all: List<RssStar>`
   */
  static async all(context: Context): Promise<RssStar[]> {
    const sql: string = 'select * from rssStars order by starTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssStar[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssStarDao.readRssStar(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select `group` from rssStars group by `group` order by `group`")`
   * `fun flowGroups(): Flow<List<String>>`
   */
  static async flowGroups(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select `group` from rssStars group by `group` order by `group`';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from rssStars where `group` = :group order by starTime desc")`
   * `fun flowByGroup(group: String): Flow<List<RssStar>>`
   */
  static async flowByGroup(context: Context, group: string): Promise<RssStar[]> {
    const sql: string = 'select * from rssStars where `group` = ? order by starTime desc';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssStar[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssStarDao.readRssStar(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from rssStars where origin = :origin and link = :link")`
   * `fun get(origin: String, link: String): RssStar?`
   */
  static async get(context: Context, origin: string, link: string): Promise<RssStar | undefined> {
    const sql: string = 'select * from rssStars where origin = ? and link = ?';
    const args: RdbValue[] = [origin, link];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RssStarDao.readRssStar(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from rssStars order by starTime desc")`
   * `fun liveAll(): Flow<List<RssStar>>`
   */
  static async liveAll(context: Context): Promise<RssStar[]> {
    const sql: string = 'select * from rssStars order by starTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssStar[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssStarDao.readRssStar(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("update rssStars set origin = :origin where origin = :oldOrigin")`
   * `fun updateOrigin(origin: String, oldOrigin: String)`
   */
  static async updateOrigin(context: Context, origin: string, oldOrigin: string): Promise<void> {
    const sql: string = 'update rssStars set origin = ? where origin = ?';
    const args: RdbValue[] = [origin, oldOrigin];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssStars where origin = :origin")`
   * `fun delete(origin: String)`
   */
  static async deleteByOrigin(context: Context, origin: string): Promise<void> {
    const sql: string = 'delete from rssStars where origin = ?';
    const args: RdbValue[] = [origin];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssStars where origin = :origin and link = :link")`
   * `fun delete(origin: String, link: String)`
   */
  static async delete(context: Context, origin: string, link: string): Promise<void> {
    const sql: string = 'delete from rssStars where origin = ? and link = ?';
    const args: RdbValue[] = [origin, link];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssStars where `group` = :group")`
   * `fun deleteByGroup(group: String)`
   */
  static async deleteByGroup(context: Context, group: string): Promise<void> {
    const sql: string = 'delete from rssStars where `group` = ?';
    const args: RdbValue[] = [group];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssStars")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from rssStars';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rssStar: RssStar)`
   */
  static async insert(context: Context, rssStar: RssStar[]): Promise<void> {
    const sql: string = 'insert or replace into `rssStars` (`origin`, `sort`, `title`, `starTime`, `link`, `pubDate`, `description`, `content`, `image`, `group`, `variable`, `type`, `durPos`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssStar) {
        const args: RdbValue[] = [
          item.origin,
          item.sort,
          item.title,
          item.starTime,
          item.link,
          item.pubDate ?? null,
          item.description ?? null,
          item.content ?? null,
          item.image ?? null,
          item.group,
          item.variable ?? null,
          item.type,
          item.durPos,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg rssStar: RssStar)`
   */
  static async update(context: Context, rssStar: RssStar[]): Promise<void> {
    const sql: string = 'update `rssStars` set `sort` = ?, `title` = ?, `starTime` = ?, `pubDate` = ?, `description` = ?, `content` = ?, `image` = ?, `group` = ?, `variable` = ?, `type` = ?, `durPos` = ? where `origin` = ? and `link` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssStar) {
        const args: RdbValue[] = [
          item.sort,
          item.title,
          item.starTime,
          item.pubDate ?? null,
          item.description ?? null,
          item.content ?? null,
          item.image ?? null,
          item.group,
          item.variable ?? null,
          item.type,
          item.durPos,
          item.origin,
          item.link,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readRssStar(resultSet: relationalStore.ResultSet): RssStar {
    return {
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      sort: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sort')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      starTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'starTime')),
      link: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'link')),
      pubDate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'pubDate')),
      description: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'description')),
      content: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'content')),
      image: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'image')),
      group: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'group')),
      variable: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      durPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durPos')),
    };
  }
}
