import { RssArticle } from '../model/RssArticle';
import { RssArticleDao } from './dao/RssArticleDao';

/**
 * RSS 文章仓储，对齐上游 `data/repository/RssArticleRepository.kt`：
 * 每个方法都是一行转发 `rssArticleDao`，事务由 DAO 统一开。
 *
 * 批1 结构对齐：本地此前把 `group` 改名 `groupName`，与上游列名不一致。上游列名就叫 `group`
 * （SQL 关键字，落库时加反引号），已改回。
 *
 * 上游是 Room 的 Flow 查询，本地没有 Flow：`listByOriginSort` 一次性返回数组，
 * 界面在写入后自己再取一次（阅读链路只有「刷新」与「加载更多」两个写入点）。
 *
 * 列表查询必须左连接 `rssReadRecords` 取 `read` 标记（上游
 * `flowByOriginSort` 用 `ifNull(t2.read, 0) as read`），本地同样不落 rssArticles.read 列，
 * 这段 SQL 在 `RssArticleDao.flowByOriginSort` 里。
 */
export class RssArticleRepository {
  /** 按 (origin, sort) 取文章列表，带 read 标记；对齐上游 flowByOriginSort。 */
  static async listByOriginSort(context: Context, origin: string, sort: string): Promise<RssArticle[]> {
    return await RssArticleDao.flowByOriginSort(context, origin, sort);
  }

  /** 按 (origin, link) 取单篇；对齐上游 getByLink，找不到返回 undefined。 */
  static async findByLink(context: Context, origin: string, link: string): Promise<RssArticle | undefined> {
    return await RssArticleDao.getByLink(context, origin, link);
  }

  /** 按 (origin, link) 批量查是否已在库；本地扩展，语义同上游「查首末两条」但一次问清。 */
  static async existingLinks(context: Context, origin: string, links: string[]): Promise<Set<string>> {
    const found: Set<string> = new Set<string>();
    const hits: string[] = await RssArticleDao.existingLinks(context, origin, links);
    hits.forEach((link: string) => {
      found.add(link);
    });
    return found;
  }

  /** 覆盖写入；对齐上游 insert（OnConflictStrategy.REPLACE）。 */
  static async insert(context: Context, articles: RssArticle[]): Promise<void> {
    if (articles.length === 0) {
      return;
    }
    await RssArticleDao.insert(context, articles);
  }

  /** 只补新增；对齐上游 append（OnConflictStrategy.IGNORE），用于「加载更多」。 */
  static async append(context: Context, articles: RssArticle[]): Promise<void> {
    if (articles.length === 0) {
      return;
    }
    await RssArticleDao.append(context, articles);
  }

  /** 清理比给定 order 更旧的文章；对齐上游 clearOld。 */
  static async clearOld(context: Context, origin: string, sort: string, order: number): Promise<void> {
    await RssArticleDao.clearOld(context, origin, sort, order);
  }

  /** 更新单篇；对齐上游 update。 */
  static async update(context: Context, article: RssArticle): Promise<void> {
    await RssArticleDao.update(context, [article]);
  }

  /** 源地址变更时整体改 origin；对齐上游 updateOrigin。 */
  static async updateOrigin(context: Context, origin: string, oldOrigin: string): Promise<void> {
    await RssArticleDao.updateOrigin(context, origin, oldOrigin);
  }

  /** 删掉某个源的全部文章；对齐上游 delete(origin)。 */
  static async deleteByOrigin(context: Context, origin: string): Promise<void> {
    await RssArticleDao.delete(context, origin);
  }
}
