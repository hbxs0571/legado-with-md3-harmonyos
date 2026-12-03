/**
 * `ExploreBooksGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ExploreRepository.kt`。
 *
 * 上游三个方法：
 *
 * ```
 * override suspend fun getBookSource(sourceUrl: String): BookSource? =
 *     bookSourceRepository.getBookSource(sourceUrl)
 *
 * override suspend fun exploreBooks(
 *     bookSource: BookSource,
 *     url: String,
 *     page: Int,
 *     key: String?,
 * ): List<SearchBook> = WebBook.exploreBookSuspend(bookSource, url, page, key = key, isSearch = key != null)
 *
 * override suspend fun saveSearchBooks(books: List<SearchBook>) {
 *     if (books.isNotEmpty()) appDb.searchBookDao.insert(books)
 * }
 * ```
 *
 * 关键语义在 `isSearch = key != null`：带 `key` 时走**搜索规则**并允许 `bookUrlPattern`
 * 命中详情页，不带 `key` 才是纯发现。本地 `bookSource/WebBookService.exploreBook`
 * 已按上游补齐了这两个参数（见该文件注释），这里把 `key != null` 换算成布尔传下去。
 *
 * 返回类型是落库实体 `SearchBook`，而 `WebBookService.exploreBook` 返回展示态
 * `SearchBookItem`，所以这里要做一次字段映射——映射口径照上游 `SearchBook.init`
 * 的截断规则（`kind` 1000 / `intro` 5000 / `latestChapterTitle` 200），
 * 以及 `data/SearchBookRepository` 里已经落定的同一套换算。
 */
import { SearchBook } from '../../data/entities/SearchBook';
import { BookSource } from '../../model/BookSource';
import { ExploreBooksGateway } from '../../domain/gateway/ExploreBooksGateway';
import { SearchBookItem } from '../../bookSource/SourceModels';
import { WebBookService } from '../../bookSource/WebBookService';
import { LegadoSourceMapper } from '../../bookSource/LegadoSourceMapper';
import { BookSourceDao } from '../../data/dao/BookSourceDao';
import { SearchBookDao } from '../../data/dao/SearchBookDao';
import { bookTypeOfSource } from '../../model/Book';
import { appContext } from '../AppContext';

/** 上游 `SearchBook.init` 的三个截断长度（`SearchBook.kt:47-52`）。 */
const KIND_LIMIT: number = 1000;
const INTRO_LIMIT: number = 5000;
const CHAPTER_TITLE_LIMIT: number = 200;

function clip(text: string, limit: number): string {
  return text.length > limit ? text.substring(0, limit) : text;
}

export class ExploreBooksGatewayImpl implements ExploreBooksGateway {
  /** 上游 `getBookSource(sourceUrl)`。 */
  async getBookSource(sourceUrl: string): Promise<BookSource | undefined> {
    return await BookSourceDao.getBookSource(appContext(), sourceUrl);
  }

  /**
   * 上游 `exploreBooks(bookSource, url, page, key)`。
   *
   * `key === undefined` → 纯发现；`key` 是空串也算「带 key」吗？上游是 Kotlin 的
   * `String?`，空串与 null 不同——`isSearch = key != null`，所以**空串也算搜索**。
   * 这里用 `key !== undefined` 判定，与上游一致。
   */
  async exploreBooks(bookSource: BookSource, url: string, page: number,
    key?: string | undefined): Promise<SearchBook[]> {
    const keyword: string = key === undefined ? '' : key;
    const isSearch: boolean = key !== undefined;
    // 本地存的是轻量 `model/BookSource`，引擎要的是它自己的 `BookSource`，
    // 与发现页、书源校验等调用点同一口径：先过 `LegadoSourceMapper.fromLocal`。
    const engineSource = LegadoSourceMapper.fromLocal(bookSource);
    const items: SearchBookItem[] = await WebBookService.exploreBook(
      engineSource, url, page, keyword, isSearch);
    const now: number = Date.now();
    const rows: SearchBook[] = [];
    for (let index = 0; index < items.length; index++) {
      const item: SearchBookItem = items[index];
      if (item.bookUrl.length === 0) {
        continue;
      }
      rows.push({
        bookUrl: item.bookUrl,
        origin: item.origin,
        originName: item.originName,
        type: item.type !== undefined ? item.type : bookTypeOfSource(bookSource.bookSourceType),
        name: item.name,
        author: item.author,
        kind: clip(item.kind, KIND_LIMIT),
        coverUrl: item.coverUrl,
        intro: clip(item.intro, INTRO_LIMIT),
        wordCount: item.wordCount,
        latestChapterTitle: clip(item.lastChapter, CHAPTER_TITLE_LIMIT),
        tocUrl: item.tocUrl,
        time: now,
        variable: item.variable !== undefined ? item.variable : null,
        originOrder: 0,
        chapterWordCountText: null,
        chapterWordCount: -1,
        respondTime: -1
      });
    }
    return rows;
  }

  /** 上游 `saveSearchBooks(books)` = `if (books.isNotEmpty()) searchBookDao.insert(books)`。 */
  async saveSearchBooks(books: SearchBook[]): Promise<void> {
    if (books.length === 0) {
      return;
    }
    await SearchBookDao.insert(appContext(), books);
  }
}
