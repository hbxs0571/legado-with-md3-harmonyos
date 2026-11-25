import { relationalStore } from '@kit.ArkData';
import { RssArticle } from '../model/RssArticle';import { RdbCodec } from './RdbCodec';
import { RdbSchema } from './RdbSchema';
import { RdbStore } from './RdbStore';

/**
 * RSS 文章仓储，对齐上游 `data/dao/RssArticleDao.kt`（47 行）。
 *
 * 上游是 Room 的 Flow 查询，本地没有 Flow：`listByOriginSort` 一次性返回数组，
 * 界面在写入后自己再取一次（阅读链路只有「刷新」与「加载更多」两个写入点）。
 *
 * 两条与上游一致的硬约束：
 * ① `order` 列名带反引号，SQL 里必须写成 `` `order` ``，否则 SQLite 直接语法错误；
 * ② 列表查询必须左连接 `rssReadRecords` 取 `read` 标记，上游
 *    `flowByOriginSort` 用 `ifNull(t2.read, 0) as read`，本地同样不落 rssArticles.read 列。
 */
export class RssArticleRepository {
  /** 列表查询：对齐上游 flowByOriginSort 的列序与 order by。 */
  private static readonly selectByOriginSort: string =
    'SELECT t1.`origin`, t1.`link`, t1.`sort`, t1.`title`, t1.`order`, t1.`pubDate`, t1.`description`, ' +
    't1.`content`, t1.`image`, t1.`groupName`, t1.`variable`, t1.`type`, t1.`durPos`, ' +
    'ifNull(t2.`read`, 0) AS `read` ' +
    'FROM `rssArticles` AS t1 LEFT JOIN `rssReadRecords` AS t2 ON t1.`link` = t2.`record` ' +
    'WHERE t1.`origin` = ? AND t1.`sort` = ? ORDER BY t1.`order` DESC';
  private static readonly selectByLink: string =
    'SELECT `origin`, `link`, `sort`, `title`, `order`, `pubDate`, `description`, `content`, `image`, ' +
    '`groupName`, `variable`, `type`, `durPos` FROM `rssArticles` WHERE `origin` = ? AND `link` = ? LIMIT 1';
  private static readonly insertSql: string =
    'INSERT OR REPLACE INTO `rssArticles` ' +
    '(`origin`, `link`, `sort`, `title`, `order`, `pubDate`, `description`, `content`, `image`, ' +
    '`groupName`, `variable`, `type`, `durPos`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
  private static readonly appendSql: string =
    'INSERT OR IGNORE INTO `rssArticles` ' +
    '(`origin`, `link`, `sort`, `title`, `order`, `pubDate`, `description`, `content`, `image`, ' +
    '`groupName`, `variable`, `type`, `durPos`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';

  /** 按 (origin, sort) 取文章列表，带 read 标记；对齐上游 flowByOriginSort。 */
  static async listByOriginSort(context: Context, origin: string, sort: string): Promise<RssArticle[]> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(RssArticleRepository.selectByOriginSort, [origin, sort]);
    try {
      return RssArticleRepository.readAll(resultSet, true);
    } finally {
      resultSet.close();
    }
  }

  /** 按 (origin, link) 取单篇；对齐上游 getByLink，找不到返回 undefined。 */
  static async findByLink(context: Context, origin: string, link: string): Promise<RssArticle | undefined> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(RssArticleRepository.selectByLink, [origin, link]);
    try {
      const rows = RssArticleRepository.readAll(resultSet, false);
      return rows.length > 0 ? rows[0] : undefined;
    } finally {
      resultSet.close();
    }
  }

  /** 按 (origin, link) 批量查是否已在库；对齐上游「查首末两条判断是否还有新内容」。 */
  static async existingLinks(context: Context, origin: string, links: string[]): Promise<Set<string>> {
    const found: Set<string> = new Set<string>();
    if (links.length === 0) {
      return found;
    }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const placeholders: string = links.map((): string => '?').join(', ');
    const sql: string =
      'SELECT `link` FROM `rssArticles` WHERE `origin` = ? AND `link` IN (' + placeholders + ')';
    const args: relationalStore.ValueType[] = [origin];
    links.forEach((link: string) => {
      args.push(link);
    });
    const resultSet = await store.querySql(sql, args);
    try {
      const index = RdbCodec.column(resultSet, 'link');
      while (resultSet.goToNextRow()) {
        found.add(RdbCodec.text(resultSet, index));
      }
    } finally {
      resultSet.close();
    }
    return found;
  }

  /** 覆盖写入；对齐上游 insert（OnConflictStrategy.REPLACE）。 */
  static async insert(context: Context, articles: RssArticle[]): Promise<void> {
    if (articles.length === 0) {
      return;
    }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    store.beginTransaction();
    try {
      for (let index = 0; index < articles.length; index++) {
        const article = articles[index];
        if (article === undefined) {
          continue;
        }
        await store.executeSql(RssArticleRepository.insertSql, RssArticleRepository.argsOf(article));
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
      throw new Error(`RSS 文章写入失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 只补新增；对齐上游 append（OnConflictStrategy.IGNORE），用于「加载更多」。 */
  static async append(context: Context, articles: RssArticle[]): Promise<void> {
    if (articles.length === 0) {
      return;
    }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    store.beginTransaction();
    try {
      for (let index = 0; index < articles.length; index++) {
        const article = articles[index];
        if (article === undefined) {
          continue;
        }
        await store.executeSql(RssArticleRepository.appendSql, RssArticleRepository.argsOf(article));
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw new Error(`RSS 文章追加失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 清理比给定 order 更旧的文章；对齐上游 clearOld。 */
  static async clearOld(context: Context, origin: string, sort: string, order: number): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql(
      'DELETE FROM `rssArticles` WHERE `origin` = ? AND `sort` = ? AND `order` < ?', [origin, sort, order]);
  }

  /** 更新单篇；对齐上游 update。 */
  static async update(context: Context, article: RssArticle): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql(
      'UPDATE `rssArticles` SET `title` = ?, `order` = ?, `pubDate` = ?, `description` = ?, `content` = ?, ' +
        '`image` = ?, `groupName` = ?, `variable` = ?, `type` = ?, `durPos` = ? ' +
        'WHERE `origin` = ? AND `link` = ? AND `sort` = ?',
      [
        article.title, article.order, article.pubDate ?? null, article.description ?? null,
        article.content ?? null, article.image ?? null, article.groupName, article.variable ?? null,
        article.type, article.durPos, article.origin, article.link, article.sort
      ]);
  }

  /** 源地址变更时整体改 origin；对齐上游 updateOrigin。 */
  static async updateOrigin(context: Context, origin: string, oldOrigin: string): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql('UPDATE `rssArticles` SET `origin` = ? WHERE `origin` = ?', [origin, oldOrigin]);
  }

  /** 删掉某个源的全部文章；对齐上游 delete(origin)。 */
  static async deleteByOrigin(context: Context, origin: string): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql('DELETE FROM `rssArticles` WHERE `origin` = ?', [origin]);
  }

  /** 写库参数；列序与 insertSql / appendSql 一致。 */
  private static argsOf(article: RssArticle): relationalStore.ValueType[] {
    return [
      article.origin, article.link, article.sort, article.title, article.order,
      article.pubDate ?? null, article.description ?? null, article.content ?? null,
      article.image ?? null, article.groupName, article.variable ?? null, article.type, article.durPos
    ];
  }

  /** 读结果集；withRead 为真时多读一列 read（列表查询的 ifNull 别名）。 */
  private static readAll(resultSet: relationalStore.ResultSet, withRead: boolean): RssArticle[] {
    const originIndex = RdbCodec.column(resultSet, 'origin');
    const linkIndex = RdbCodec.column(resultSet, 'link');
    const sortIndex = RdbCodec.column(resultSet, 'sort');
    const titleIndex = RdbCodec.column(resultSet, 'title');
    const orderIndex = RdbCodec.column(resultSet, 'order');
    const pubDateIndex = RdbCodec.column(resultSet, 'pubDate');
    const descriptionIndex = RdbCodec.column(resultSet, 'description');
    const contentIndex = RdbCodec.column(resultSet, 'content');
    const imageIndex = RdbCodec.column(resultSet, 'image');
    const groupIndex = RdbCodec.column(resultSet, 'groupName');
    const variableIndex = RdbCodec.column(resultSet, 'variable');
    const typeIndex = RdbCodec.column(resultSet, 'type');
    const durPosIndex = RdbCodec.column(resultSet, 'durPos');
    const readIndex = withRead ? RdbCodec.column(resultSet, 'read') : -1;
    const articles: RssArticle[] = [];
    while (resultSet.goToNextRow()) {
      const article: RssArticle = {
        origin: RdbCodec.text(resultSet, originIndex),
        link: RdbCodec.text(resultSet, linkIndex),
        sort: RdbCodec.text(resultSet, sortIndex),
        title: RdbCodec.text(resultSet, titleIndex),
        order: RdbCodec.integer(resultSet, orderIndex),
        pubDate: RdbCodec.optionalText(resultSet, pubDateIndex),
        description: RdbCodec.optionalText(resultSet, descriptionIndex),
        content: RdbCodec.optionalText(resultSet, contentIndex),
        image: RdbCodec.optionalText(resultSet, imageIndex),
        groupName: RdbCodec.text(resultSet, groupIndex, '默认分组'),
        read: readIndex >= 0 ? RdbCodec.boolean(resultSet, readIndex, false) : false,
        variable: RdbCodec.optionalText(resultSet, variableIndex),
        type: RdbCodec.integer(resultSet, typeIndex, 0),
        durPos: RdbCodec.integer(resultSet, durPosIndex, 0)
      };
      articles.push(article);
    }
    return articles;
  }
}
