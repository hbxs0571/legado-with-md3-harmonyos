/**
 * `BookSearchGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/SearchRepository.kt` 里
 * `SearchRepositoryImpl : SearchRepository, BookSearchGateway` 的那三个方法。
 *
 * 上游这三个方法全是 DAO 直转，没有业务逻辑：
 *
 * ```
 * override suspend fun getBookSourceParts(scope: BookSearchScope): List<BookSourcePart> {
 *     val parts = when {
 *         scope.isAll -> appDb.bookSourceDao.allEnabledPart
 *         scope.isSource -> scope.sourceUrls.mapNotNull { appDb.bookSourceDao.getBookSourcePart(it) }
 *         else -> scope.groupNames.flatMap { appDb.bookSourceDao.getEnabledPartByGroup(it) }
 *     }
 *     return (parts.ifEmpty { appDb.bookSourceDao.allEnabledPart })
 *         .sortedBy { it.customOrder }
 * }
 * override suspend fun getBookSource(sourceUrl: String): BookSource? =
 *     appDb.bookSourceDao.getBookSource(sourceUrl)
 * override suspend fun saveSearchBooks(books: List<SearchBook>) {
 *     if (books.isNotEmpty()) appDb.searchBookDao.insert(books)
 * }
 * ```
 *
 * 两处容易做错的地方：
 *   1. **空结果要回退全量**（`ifEmpty { allEnabledPart }`）——范围选中了分组但该分组没启用源时，
 *      上游不是返回空列表，而是退回「全部启用的源」，否则搜索页会一条源都跑不了。
 *   2. **结果按 `customOrder` 升序**——只有非空分支排，回退分支同样要排，所以排序在回退之后。
 *
 * 本地的 `BookSearchScope` 只有 `{ raw: string }`（`domain/model/BookSearchScope.ets`），
 * 解析逻辑全在 `bookSource/SearchScopeCodec.ets` 的纯函数里，这里调它们。
 */
import { BookSearchScope } from '../../domain/model/BookSearchScope';
import { BookSearchGateway } from '../../domain/gateway/BookSearchGateway';
import { BookSourcePart } from '../../data/entities/BookSourcePart';
import { SearchBook } from '../../data/entities/SearchBook';
import { BookSource } from '../../model/BookSource';
import { BookSourceDao } from '../../data/dao/BookSourceDao';
import { SearchBookDao } from '../../data/dao/SearchBookDao';
import {
  scopeGroupNames, scopeIsAll, scopeIsSource, scopeSourceUrls
} from '../../bookSource/SearchScopeCodec';
import { appContext } from '../AppContext';

export class BookSearchGatewayImpl implements BookSearchGateway {
  /**
   * 上游 `getBookSourceParts(scope)`：三个分支 + 空结果回退全量 + 按 `customOrder` 排序。
   *
   * 本地 `scope.raw` 是用户选择的原始串（`bookSource/SearchScopeCodec` 的编码格式），
   * 三个判定函数都吃 `raw`，所以这里只需要把 `scope.raw` 传进去。
   */
  async getBookSourceParts(scope: BookSearchScope): Promise<BookSourcePart[]> {
    const context = appContext();
    const raw: string = scope.raw;
    let parts: BookSourcePart[] = [];
    if (scopeIsAll(raw)) {
      parts = await BookSourceDao.allEnabledPart(context);
    } else if (scopeIsSource(raw)) {
      const sourceUrls: string[] = scopeSourceUrls(raw);
      const collected: BookSourcePart[] = [];
      for (let index = 0; index < sourceUrls.length; index++) {
        const part = await BookSourceDao.getBookSourcePart(context, sourceUrls[index]);
        if (part !== undefined) {
          collected.push(part);
        }
      }
      parts = collected;
    } else {
      const groupNames: string[] = scopeGroupNames(raw);
      const collected: BookSourcePart[] = [];
      for (let index = 0; index < groupNames.length; index++) {
        const byGroup: BookSourcePart[] = await BookSourceDao.getEnabledPartByGroup(context, groupNames[index]);
        for (let inner = 0; inner < byGroup.length; inner++) {
          collected.push(byGroup[inner]);
        }
      }
      parts = collected;
    }
    // 上游 `parts.ifEmpty { appDb.bookSourceDao.allEnabledPart }`：范围筛不出源就退回全量。
    const effective: BookSourcePart[] = parts.length > 0 ? parts : await BookSourceDao.allEnabledPart(context);
    // 上游 `.sortedBy { it.customOrder }`：回退分支同样要排。
    return effective.sort((left: BookSourcePart, right: BookSourcePart): number => left.customOrder - right.customOrder);
  }

  /** 上游 `getBookSource(sourceUrl)` = `bookSourceDao.getBookSource(sourceUrl)`。 */
  async getBookSource(sourceUrl: string): Promise<BookSource | undefined> {
    return await BookSourceDao.getBookSource(appContext(), sourceUrl);
  }

  /**
   * 上游 `saveSearchBooks(books)` = `if (books.isNotEmpty()) searchBookDao.insert(books)`。
   *
   * 注意本地有两条落库通道：`data/SearchBookRepository.save(context, SearchBookItem[])`
   * 走的是「展示态 → 表行」的字段映射与截断，而网关的入参已经是**表行本身**
   * （`data/entities/SearchBook`），所以这里直接进 DAO，不绕仓储——绕了会做二次截断
   * 并把 `variable`/`originOrder`/`respondTime` 三个字段覆盖成默认值。
   */
  async saveSearchBooks(books: SearchBook[]): Promise<void> {
    if (books.length === 0) {
      return;
    }
    await SearchBookDao.insert(appContext(), books);
  }
}
