/**
 * 书架卡片行（上游 `ui/main/bookshelf/BookShelfItem.kt`）。
 *
 * 上游 `BookDao` 有 31 个 `flowBookShelfXxx` 方法共用同一条 SELECT，返回的就是这个类型。
 * 它不是表实体，是「books 表的一批列 + 两处派生值」的查询结果：
 * `intro` 取 `ifnull(customIntro, ifnull(listIntro, intro))`，
 * `canUpdate` 由 INTEGER 位读成布尔。
 */
export interface BookShelfItem {
  /** 书籍 URL，书架卡片点击后按它打开书。 */
  bookUrl: string;
  /** 书名。 */
  name: string;
  /** 作者。 */
  author: string;
  /** 书源 URL；本地书是 `loc_book`。 */
  origin: string;
  /** 书源名称快照。 */
  originName: string;
  /** 封面地址。 */
  coverUrl: string | null;
  /** 用户自定义封面地址，优先于 coverUrl。 */
  customCoverUrl: string | null;
  /** 当前阅读到的章节标题。 */
  durChapterTitle: string | null;
  /** 当前章节最后阅读时间戳。 */
  durChapterTime: number;
  /** 当前章节内字符偏移。 */
  durChapterPos: number;
  /** 最新章节标题。 */
  latestChapterTitle: string | null;
  /** 最新章节时间戳。 */
  latestChapterTime: number;
  /** 上次检查发现的新章节数；> 0 时卡片亮「有更新」红点。 */
  lastCheckCount: number;
  /** 总章节数。 */
  totalChapterNum: number;
  /** 当前章节序号。 */
  durChapterIndex: number;
  /** 类型位掩码（BookType）。 */
  type: number;
  /** 分组位掩码。 */
  group: number;
  /** 书架排序号。 */
  order: number;
  /** 是否允许更新目录。 */
  canUpdate: boolean;
  /** 展示用简介：`customIntro` → `listIntro` → `intro` 依次回退。 */
  intro: string | null;
  /** 分类串。 */
  kind: string | null;
  /** 用户自定义标签。 */
  customTag: string | null;
  /** 格式化字数文本。 */
  wordCount: string | null;
}
