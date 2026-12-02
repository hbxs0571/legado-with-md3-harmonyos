/**
 * 章节缓存信息（上游 `data/model/BookChapterCacheInfo.kt`）。
 *
 * 上游 `BookChapterDao.getChapterCacheInfoList(bookUrl)` 只取四列给缓存预下载用：
 * 判断哪些章节要下载正文，不需要把 `BookChapter` 的全部 18 列读出来。
 */
export interface BookChapterCacheInfo {
  /** 章节地址。 */
  url: string;
  /** 章节标题。 */
  title: string;
  /** 是否卷名（卷名没有正文，不参与缓存）。 */
  isVolume: boolean;
  /** 章节序号。 */
  index: number;
}
