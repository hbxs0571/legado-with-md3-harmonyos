/**
 * 上游 `data/dao/RssArticleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RssArticle } from '../../model/RssArticle';

export class RssArticleDao {
  /**
   * 上游 `@Query("select * from rssArticles where origin = :origin and link = :link and sort = :sort")`
   * `fun get(origin: String, link: String, sort: String): RssArticle?`
   */
  static async get(context: Context, origin: string, link: string, sort: string): Promise<RssArticle | undefined> {
    const sql: string = 'select * from rssArticles where origin = ? and link = ? and sort = ?';
    const args: RdbValue[] = [origin, link, sort];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RssArticleDao.readRssArticle(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from rssArticles where origin = :origin and link = :link")`
   * `fun getByLink(origin: String, link: String): RssArticle?`
   */
  static async getByLink(context: Context, origin: string, link: string): Promise<RssArticle | undefined> {
    const sql: string = 'select * from rssArticles where origin = ? and link = ?';
    const args: RdbValue[] = [origin, link];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RssArticleDao.readRssArticle(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select t1.link, t1.sort, t1.origin, t1.`order`, t1.title, t1.content,              t1.description, t1.image, t1.`group`, t1.pubDate, t1.variable, t1.type, t1.durPos, ifNull(t2.read, 0) as read         from rssArticles as t1 left join rssReadRecords as t2         on t1.link = t2.record  where t1.origin = :origin and t1.sort = :sort         order by `order` desc")`
   * `fun flowByOriginSort(origin: String, sort: String): Flow<List<RssArticle>>`
   */
  static async flowByOriginSort(context: Context, origin: string, sort: string): Promise<RssArticle[]> {
    const sql: string = 'select t1.link, t1.sort, t1.origin, t1.`order`, t1.title, t1.content, \n            t1.description, t1.image, t1.`group`, t1.pubDate, t1.variable, t1.type, t1.durPos, ifNull(t2.read, 0) as read\n        from rssArticles as t1 left join rssReadRecords as t2\n        on t1.link = t2.record  where t1.origin = ? and t1.sort = ?\n        order by `order` desc';
    const args: RdbValue[] = [origin, sort];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssArticle[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssArticleDao.readRssArticle(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from rssArticles where origin = :origin and sort = :sort and `order` < :order")`
   * `fun clearOld(origin: String, sort: String, order: Long)`
   */
  static async clearOld(context: Context, origin: string, sort: string, order: number): Promise<void> {
    const sql: string = 'delete from rssArticles where origin = ? and sort = ? and `order` < ?';
    const args: RdbValue[] = [origin, sort, order];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update rssArticles set origin = :origin where origin = :oldOrigin")`
   * `fun updateOrigin(origin: String, oldOrigin: String)`
   */
  static async updateOrigin(context: Context, origin: string, oldOrigin: string): Promise<void> {
    const sql: string = 'update rssArticles set origin = ? where origin = ?';
    const args: RdbValue[] = [origin, oldOrigin];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssArticles where origin = :origin")`
   * `fun delete(origin: String)`
   */
  static async delete(context: Context, origin: string): Promise<void> {
    const sql: string = 'delete from rssArticles where origin = ?';
    const args: RdbValue[] = [origin];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rssArticle: RssArticle)`
   */
  static async insert(context: Context, rssArticle: RssArticle[]): Promise<void> {
    const sql: string = 'insert or replace into `rssArticles` (`origin`, `sort`, `title`, `order`, `link`, `pubDate`, `description`, `content`, `image`, `group`, `read`, `variable`, `type`, `durPos`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssArticle) {
        const args: RdbValue[] = [
          item.origin,
          item.sort,
          item.title,
          item.order,
          item.link,
          item.pubDate ?? null,
          item.description ?? null,
          item.content ?? null,
          item.image ?? null,
          item.group,
          item.read,
          item.variable ?? null,
          item.type,
          item.durPos,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun append(vararg rssArticle: RssArticle)`
   */
  static async append(context: Context, rssArticle: RssArticle[]): Promise<void> {
    const sql: string = 'insert or ignore into `rssArticles` (`origin`, `sort`, `title`, `order`, `link`, `pubDate`, `description`, `content`, `image`, `group`, `read`, `variable`, `type`, `durPos`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssArticle) {
        const args: RdbValue[] = [
          item.origin,
          item.sort,
          item.title,
          item.order,
          item.link,
          item.pubDate ?? null,
          item.description ?? null,
          item.content ?? null,
          item.image ?? null,
          item.group,
          item.read,
          item.variable ?? null,
          item.type,
          item.durPos,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg rssArticle: RssArticle)`
   */
  static async update(context: Context, rssArticle: RssArticle[]): Promise<void> {
    const sql: string = 'update `rssArticles` set `title` = ?, `order` = ?, `pubDate` = ?, `description` = ?, `content` = ?, `image` = ?, `group` = ?, `read` = ?, `variable` = ?, `type` = ?, `durPos` = ? where `origin` = ? and `link` = ? and `sort` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssArticle) {
        const args: RdbValue[] = [
          item.title,
          item.order,
          item.pubDate ?? null,
          item.description ?? null,
          item.content ?? null,
          item.image ?? null,
          item.group,
          item.read,
          item.variable ?? null,
          item.type,
          item.durPos,
          item.origin,
          item.link,
          item.sort,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `RssArticleDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `rssArticles`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 批量查这些 link 里哪些已在库；本地扩展，上游没有对应查询。
   *
   * 上游判重是「查首末两条」（`RssArticleDao.kt` 里没有 in 查询），
   * 本地在「加载更多」时要一次问清整批，避免逐条往返。
   */
  static async existingLinks(context: Context, origin: string, links: string[]): Promise<string[]> {
    if (links.length === 0) {
      return [];
    }
    const placeholders: string = links.map((): string => '?').join(', ');
    const sql: string = 'select `link` from `rssArticles` where `origin` = ? and `link` in (' +
      placeholders + ')';
    const args: RdbValue[] = [origin];
    for (const link of links) {
      args.push(link);
    }
    const resultSet = await RdbQuery.query(context, sql, args);
    const found: string[] = [];
    try {
      while (resultSet.goToNextRow()) {
        found.push(RdbCodec.text(resultSet, 0));
      }
    } finally {
      resultSet.close();
    }
    return found;
  }

  private static readRssArticle(resultSet: relationalStore.ResultSet): RssArticle {
    return {
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      sort: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sort')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      link: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'link')),
      pubDate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'pubDate')),
      description: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'description')),
      content: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'content')),
      image: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'image')),
      group: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'group')),
      read: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'read')),
      variable: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      durPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durPos')),
    };
  }
}
