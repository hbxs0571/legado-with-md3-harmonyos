/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/ExploreBooksUseCase.kt`
 * 逐条转换。上游全文 96 行，见下（`resolveRequest` / `ExploreResult` / `ExploreRequest` /
 * 两个异常类 / 两个常量全部照搬）。
 *
 * ```
 * class ExploreBooksUseCase(private val gateway: ExploreBooksGateway) {
 *     companion object {
 *         const val MAX_RANKING_BOOKS = 20
 *         const val MAX_RANKING_PAGES = 3
 *     }
 *
 *     suspend fun execute(sourceUrl, moduleUrl: String?, args: String?, page = 1, key: String? = null)
 *         : ExploreResult = withContext(Dispatchers.IO) {
 *         val request = resolveRequest(sourceUrl, moduleUrl, args, key)
 *         val books = gateway.exploreBooks(request.source, request.url, page, key = key)
 *         if (books.isNotEmpty()) gateway.saveSearchBooks(books)
 *         ExploreResult(request.url, books)
 *     }
 *
 *     suspend fun executeForRanking(sourceUrl, moduleUrl: String?, args: String?): List<SearchBook> {
 *         val request = resolveRequest(sourceUrl, moduleUrl, args)
 *         var books = gateway.exploreBooks(request.source, request.url, page = 1)
 *         var page = 1
 *         while (books.size < MAX_RANKING_BOOKS && page < MAX_RANKING_PAGES) {
 *             page++
 *             val next = try { gateway.exploreBooks(request.source, request.url, page) }
 *                        catch (_: Exception) { emptyList() }
 *             if (next.isEmpty()) break
 *             books = (books + next)
 *         }
 *         val result = books.take(MAX_RANKING_BOOKS)
 *         if (result.isNotEmpty()) gateway.saveSearchBooks(result)
 *         result
 *     }
 *
 *     private suspend fun resolveRequest(sourceUrl, moduleUrl: String?, args: String?, key: String? = null)
 *         : ExploreRequest {
 *         val base = gateway.getBookSource(sourceUrl) ?: throw SourceNotFound(sourceUrl)
 *         val source = args?.takeIf(String::isNotBlank)
 *             ?.let { base.copy().also { s -> s.setTemporaryVariable(it) } } ?: base
 *         val url = moduleUrl
 *             ?: (if (key != null) source.searchUrl else null)
 *             ?: source.exploreUrl
 *             ?: throw NoExploreUrl(sourceUrl)
 *         return ExploreRequest(source, url)
 *     }
 *
 *     data class ExploreResult(val resolvedUrl: String, val books: List<SearchBook>)
 *     private data class ExploreRequest(val source: BookSource, val url: String)
 *     class SourceNotFound(url: String) : Exception("Source not found: ${url.take(60)}")
 *     class NoExploreUrl(url: String) : Exception("No explore URL for source: ${url.take(60)}")
 * }
 * ```
 *
 * ## 三处必须照搬的语义
 * 1. **`args` 走临时变量**：`base.copy().also { it.setTemporaryVariable(args) }` —— 复制一份再灌，
 *    **绝不改原对象**（原对象是仓储里的共享实例）。本地对应 `copyBookSource(source)` +
 *    `temporaryVariable` 字段（见 `model/BookSource.ets` 的字段注释与
 *    `LegadoSourceMapper.fromLocal` 里 `src.variable = local.temporaryVariable ?? ''`）。
 * 2. **url 三级回退**：`moduleUrl` → 有 key 时用 `searchUrl` → `exploreUrl` → 抛 `NoExploreUrl`。
 *    注意「有 key 但 searchUrl 为空」会继续落到 `exploreUrl`，不是直接抛。
 * 3. **`executeForRanking` 翻页容错**：翻页异常吞成空列表并 break，**已取到的部分照样返回**；
 *    上限 20 本、最多 3 页（`page < 3` 判定在 `page++` 之前，所以最多取第 1、2、3 页）。
 */

import { SearchBook } from '../../data/entities/SearchBook';
import { BookSource } from '../../model/BookSource';
import { ExploreBooksGateway } from '../gateway/ExploreBooksGateway';

/** 排名类模块自动加载的最大书本数（上游 `MAX_RANKING_BOOKS`）。 */
export const MAX_RANKING_BOOKS: number = 20;

/** 排名类模块自动加载的最大页数（上游 `MAX_RANKING_PAGES`）。 */
export const MAX_RANKING_PAGES: number = 3;

/** 上游 `ExploreResult(resolvedUrl, books)`。 */
export interface ExploreResult {
  readonly resolvedUrl: string;
  readonly books: SearchBook[];
}

/** 上游 `private data class ExploreRequest(source, url)`。 */
interface ExploreRequest {
  readonly source: BookSource;
  readonly url: string;
}

/** 上游 `SourceNotFound(url)`：`"Source not found: ${url.take(60)}"`。 */
export class SourceNotFoundError extends Error {
  constructor(url: string) {
    super(`Source not found: ${url.substring(0, 60)}`);
    this.name = 'SourceNotFoundError';
  }
}

/** 上游 `NoExploreUrl(url)`：`"No explore URL for source: ${url.take(60)}"`。 */
export class NoExploreUrlError extends Error {
  constructor(url: string) {
    super(`No explore URL for source: ${url.substring(0, 60)}`);
    this.name = 'NoExploreUrlError';
  }
}

export class ExploreBooksUseCase {
  private readonly gateway: ExploreBooksGateway;

  constructor(gateway: ExploreBooksGateway) {
    this.gateway = gateway;
  }

  /**
   * 上游 `execute(sourceUrl, moduleUrl, args, page = 1, key = null)`。
   *
   * @throws `SourceNotFoundError` 书源不存在。
   * @throws `NoExploreUrlError` 三级回退都拿不到 url。
   */
  async execute(sourceUrl: string, moduleUrl: string | undefined, args: string | undefined,
    page: number = 1, key: string | undefined = undefined): Promise<ExploreResult> {
    const request = await this.resolveRequest(sourceUrl, moduleUrl, args, key);
    const books = await this.gateway.exploreBooks(request.source, request.url, page, key);
    if (books.length > 0) {
      await this.gateway.saveSearchBooks(books);
    }
    return { resolvedUrl: request.url, books: books };
  }

  /**
   * 上游 `executeForRanking(sourceUrl, moduleUrl, args)`：排名类模块自动翻页取到 20 本。
   *
   * 翻页异常吞成空列表并 break，**已取到的部分照样返回**（上游 `try/catch` 只包翻页那一步）。
   */
  async executeForRanking(sourceUrl: string, moduleUrl: string | undefined,
    args: string | undefined): Promise<SearchBook[]> {
    const request = await this.resolveRequest(sourceUrl, moduleUrl, args, undefined);
    let books: SearchBook[] = await this.gateway.exploreBooks(request.source, request.url, 1);
    let page = 1;
    // 上游 `page < MAX_RANKING_PAGES` 判定在 `page++` 之前 —— 最多取第 1、2、3 页。
    while (books.length < MAX_RANKING_BOOKS && page < MAX_RANKING_PAGES) {
      page++;
      let next: SearchBook[] = [];
      try {
        next = await this.gateway.exploreBooks(request.source, request.url, page);
      } catch (error) {
        // 上游 `catch (_: Exception) { emptyList() }`：翻页失败当成没有下一页。
        next = [];
      }
      if (next.length === 0) {
        break;
      }
      books = books.concat(next);
    }
    const result = books.slice(0, MAX_RANKING_BOOKS);
    if (result.length > 0) {
      await this.gateway.saveSearchBooks(result);
    }
    return result;
  }

  /** 上游 `resolveRequest(sourceUrl, moduleUrl, args, key = null)`。 */
  private async resolveRequest(sourceUrl: string, moduleUrl: string | undefined,
    args: string | undefined, key: string | undefined): Promise<ExploreRequest> {
    const base = await this.gateway.getBookSource(sourceUrl);
    if (base === undefined || base === null) {
      throw new SourceNotFoundError(sourceUrl);
    }
    // 上游 `args?.takeIf(String::isNotBlank)?.let { base.copy().also { it.setTemporaryVariable(it) } }`
    // —— **复制一份再灌**，绝不改仓储里的共享实例。
    let source: BookSource = base;
    if (args !== undefined && args.trim().length > 0) {
      source = copyBookSource(base);
      source.temporaryVariable = args;
    }
    // 上游三级回退：moduleUrl → (有 key 时 searchUrl) → exploreUrl → 抛。
    let url: string | undefined = moduleUrl;
    if (url === undefined || url.length === 0) {
      if (key !== undefined) {
        const searchUrl = source.searchUrl;
        if (searchUrl !== undefined && searchUrl !== null && searchUrl.length > 0) {
          url = searchUrl;
        }
      }
    }
    if (url === undefined || url.length === 0) {
      const exploreUrl = source.exploreUrl;
      if (exploreUrl !== undefined && exploreUrl !== null && exploreUrl.length > 0) {
        url = exploreUrl;
      }
    }
    if (url === undefined || url.length === 0) {
      throw new NoExploreUrlError(sourceUrl);
    }
    return { source: source, url: url };
  }
}

/**
 * 上游 `base.copy()` 的本地等价物。
 *
 * ArkTS 禁对象展开（`arkts-no-spread`）也没有 `Object.assign`，所以只能逐字段复制。
 * **必须复制全部字段**：少复制一个，发现页就少一条规则、少一个 header，
 * 表现为「换了书源就不出结果」这种极难查的问题。
 */
export function copyBookSource(source: BookSource): BookSource {
  return {
    bookSourceUrl: source.bookSourceUrl,
    bookSourceName: source.bookSourceName,
    bookSourceGroup: source.bookSourceGroup,
    bookSourceType: source.bookSourceType,
    bookUrlPattern: source.bookUrlPattern,
    customOrder: source.customOrder,
    enabled: source.enabled,
    enabledExplore: source.enabledExplore,
    enabledCookieJar: source.enabledCookieJar,
    concurrentRate: source.concurrentRate,
    jsLib: source.jsLib,
    searchUrl: source.searchUrl,
    exploreUrl: source.exploreUrl,
    exploreScreen: source.exploreScreen,
    header: source.header,
    loginUrl: source.loginUrl,
    loginUi: source.loginUi,
    loginCheckJs: source.loginCheckJs,
    coverDecodeJs: source.coverDecodeJs,
    bookSourceComment: source.bookSourceComment,
    variableComment: source.variableComment,
    lastUpdateTime: source.lastUpdateTime,
    respondTime: source.respondTime,
    weight: source.weight,
    ruleExplore: source.ruleExplore,
    ruleSearch: source.ruleSearch,
    ruleBookInfo: source.ruleBookInfo,
    ruleToc: source.ruleToc,
    ruleContent: source.ruleContent,
    ruleReview: source.ruleReview,
    eventListener: source.eventListener,
    customButton: source.customButton,
    homepageModules: source.homepageModules,
    temporaryVariable: source.temporaryVariable
  };
}
