/**
 * 私密书籍事实（上游 `domain/model/PrivateAccess.kt:110`）。
 *
 * 上游 `BookDao.getPrivateBookFacts(bookUrl)` 一次查出两件事：
 * 这本书是否在私密分组里（`isPrivate`），以及它的分组位掩码（`groupMask`）。
 * 分组为空时 `groupMask` 兜底 0——书不存在也返回 0，调用方不必判空。
 */
export interface PrivateBookFacts {
  /** 派生：书籍所在分组里只要有一个 `isPrivate = 1`，就为 true。 */
  isPrivate: boolean;
  /** 分组位掩码；书不存在时为 0。 */
  groupMask: number;
}
