/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/ResolveBookShelfStateUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（36 行）：
 * ```
 * data class BookShelfKey(val name: String, val author: String, val url: String?)
 *
 * class ResolveBookShelfStateUseCase {
 *     fun execute(name: String, author: String, url: String?, shelf: Set<BookShelfKey>): BookShelfState {
 *         // 同源同地址即视为已在书架（书名可能在书架里被改过，不能作为唯一依据）
 *         if (url != null && shelf.any { it.url == url }) {
 *             return BookShelfState.IN_SHELF
 *         }
 *         val exactMatch = shelf.any { it.name == name && it.author == author && it.url == url }
 *         if (exactMatch) return BookShelfState.IN_SHELF
 *         val sameNameAuthor = shelf.any { it.name == name && it.author == author && it.url != url }
 *         if (sameNameAuthor) return BookShelfState.SAME_NAME_AUTHOR
 *         return BookShelfState.NOT_IN_SHELF
 *     }
 * }
 * ```
 * 三段判定顺序不能调换：先按 url 认（书名可能被改过），再精确匹配，
 * 最后才是「同名同作者但不同源」。
 */

import { BookShelfState } from '../model/BookShelfState';

/** 上游 `data class BookShelfKey(name, author, url)`。 */
export interface BookShelfKey {
  name: string;
  author: string;
  /** 上游 `String?`：无书源地址的本地书传 undefined。 */
  url?: string | undefined;
}

export class ResolveBookShelfStateUseCase {
  execute(name: string, author: string, url: string | undefined,
    shelf: BookShelfKey[]): BookShelfState {
    // 同源同地址即视为已在书架（书名可能在书架里被改过，不能作为唯一依据）
    if (url !== undefined) {
      for (let index = 0; index < shelf.length; index++) {
        if (shelf[index].url === url) {
          return BookShelfState.IN_SHELF;
        }
      }
    }

    const sameName = (entry: BookShelfKey): boolean =>
      entry.name === name && entry.author === author;
    const sameUrl = (entry: BookShelfKey): boolean => entry.url === url;

    for (let index = 0; index < shelf.length; index++) {
      if (sameName(shelf[index]) && sameUrl(shelf[index])) {
        return BookShelfState.IN_SHELF;
      }
    }

    for (let index = 0; index < shelf.length; index++) {
      if (sameName(shelf[index]) && !sameUrl(shelf[index])) {
        return BookShelfState.SAME_NAME_AUTHOR;
      }
    }

    return BookShelfState.NOT_IN_SHELF;
  }
}
