/**
 * 可缓存书籍（上游 `domain/model/CacheableBook.kt`）。
 *
 * 上游 `BookDao.getCacheableBooks(bookUrls)` 只取缓存预下载需要判断的几列：
 * 类型位拆成 `isLocal` / `isAudio` 两个派生布尔，`totalChapterNum - 1` 直接算成
 * `lastChapterIndex`。这样调用方不必把整行 Book 读出来再算。
 */
export interface CacheableBook {
  /** 书籍 URL。 */
  bookUrl: string;
  /** 派生：`type & 256`（BookType.local）。 */
  isLocal: boolean;
  /** 派生：`type & 32`（BookType.audio）。 */
  isAudio: boolean;
  /** 当前章节序号。 */
  durChapterIndex: number;
  /** 派生：`totalChapterNum - 1`，空书为 -1。 */
  lastChapterIndex: number;
}
