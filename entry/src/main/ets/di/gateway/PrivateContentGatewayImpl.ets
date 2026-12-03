/**
 * `PrivateContentGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/PrivateContentRepository.kt`（37 行）。
 *
 * 上游五个方法：
 * - `flowPrivateBookUrls()` = `bookDao.flowPrivateBookUrls().map { it.toSet() }`
 * - `factsOf(bookUrl)` = `bookDao.privateFacts(bookUrl)`
 * - `factsOfByName(name, author)` = 先 `bookDao.getBook(name, author)`，取不到返回 null
 * - `setBooksPrivate(bookUrls, isPrivate)` = 空集直接 return，否则 `bookDao.setBooksPrivate`
 *
 * 上游接口的 `isBookPrivate(bookUrl)` 是默认实现 `= factsOf(bookUrl).isPrivate`，
 * ArkTS 接口不能带实现体，这里按同一口径落。
 *
 * 上游只负责「单本标记」这一半；「所属分组私密」那一半由书架按 group 掩码在内存侧求并集。
 */
import { PrivateBookFacts } from '../../domain/model/PrivateAccess';
import { PrivateContentGateway } from '../../domain/gateway/PrivateContentGateway';
import { BookDao } from '../../data/dao/BookDao';
import { BookEntity } from '../../data/entities/BookEntity';
import { appContext } from '../AppContext';

export class PrivateContentGatewayImpl implements PrivateContentGateway {
  /** 上游 `bookDao.flowPrivateBookUrls().map { it.toSet() }`——本地一次性取全量。 */
  async flowPrivateBookUrls(): Promise<string[]> {
    const urls: (string | undefined)[] = await BookDao.flowPrivateBookUrls(appContext());
    const result: string[] = [];
    for (const url of urls) {
      if (url !== undefined && url.length > 0) {
        result.push(url);
      }
    }
    return result;
  }

  async factsOf(bookUrl: string): Promise<PrivateBookFacts> {
    return BookDao.privateFacts(appContext(), bookUrl);
  }

  /** 上游 `bookDao.getBook(name, author) ?: return@withContext null`。 */
  async factsOfByName(name: string, author: string): Promise<PrivateBookFacts | undefined> {
    const book: BookEntity | undefined = await BookDao.getBookByName(appContext(), name, author);
    if (book === undefined) {
      return undefined;
    }
    return BookDao.privateFacts(appContext(), book.bookUrl);
  }

  /** 上游接口默认实现 `= factsOf(bookUrl).isPrivate`。 */
  async isBookPrivate(bookUrl: string): Promise<boolean> {
    const facts: PrivateBookFacts = await this.factsOf(bookUrl);
    return facts.isPrivate;
  }

  /** 上游 `if (bookUrls.isEmpty()) return` 在调用方就短路，这里同样短路。 */
  async setBooksPrivate(bookUrls: string[], isPrivate: boolean): Promise<void> {
    if (bookUrls.length === 0) {
      return;
    }
    await BookDao.setBooksPrivate(appContext(), bookUrls, isPrivate);
  }
}
