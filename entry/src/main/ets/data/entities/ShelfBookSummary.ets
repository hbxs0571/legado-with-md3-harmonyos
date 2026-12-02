/**
 * 书架摘要行（上游 `data/entities/ShelfBookSummary.kt`）。
 *
 * 上游 `BookDao.getShelfBookSummaries()` 用它给「书籍缓存 / 备份」之类的后台任务
 * 提供一份轻量书架快照：只含展示与比对需要的 10 列，不读简介与规则这些大字段。
 * 过滤条件是 `type & 1024 = 0`（`BookType.notShelf` 位为 0，即真正在书架上的书）。
 */
export interface ShelfBookSummary {
  /** 书籍 URL。 */
  bookUrl: string;
  /** 书名。 */
  name: string;
  /** 作者。 */
  author: string;
  /** 封面地址。 */
  coverUrl: string | null;
  /** 用户自定义封面地址。 */
  customCoverUrl: string | null;
  /** 书源 URL。 */
  origin: string;
  /** 书源名称快照。 */
  originName: string;
  /** 总章节数。 */
  totalChapterNum: number;
  /** 最新章节标题。 */
  latestChapterTitle: string | null;
  /** 当前章节最后阅读时间戳。 */
  durChapterTime: number;
}
