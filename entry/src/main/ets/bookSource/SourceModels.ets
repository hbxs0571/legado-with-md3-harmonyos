// 在线书源的本地数据模型（P2）。
// 与引擎 SearchBook/BookChapter 解耦：UI 层只认这里的接口，引擎类型不外泄。

/** 搜索结果里的一本书。字段对齐上游 SearchBook，但用本地轻量接口。 */
export interface SearchBookItem {
  bookUrl: string;
  origin: string;       // 书源 URL，作为在线书的来源标识
  originName: string;   // 书源名
  name: string;
  author: string;
  kind: string;
  coverUrl: string;
  intro: string;
  lastChapter: string;
  wordCount: string;
  updateTime: string;
  tocUrl: string;       // 有的源搜索结果直接给目录地址
  /**
   * 书籍类型位掩码（对应上游 `SearchBook.type: Int = BookType.text`，`SearchBook.kt:34`）。
   *
   * 上游 `BookList.getSearchItem`（`BookList.kt:212`）逐条写
   * `searchBook.type = bookSource.getBookType()`，`getInfoItem` 路径则经
   * `book.toSearchBook()`（`Book.kt:385-403`）带过来。
   * 取值由 `bookTypeOfSource(bookSourceType)` 换算，见 `model/Book.ets`。
   */
  type?: number;
  /**
   * 本条结果的变量 JSON 串（对应上游 `SearchBook.variable`）。
   *
   * 上游 `BookList.kt:211-216` 每条结果都新建一个 SearchBook 并 `setRuleData(searchBook)`，
   * 所以 `ruleSearch.bookUrl` 里的 `java.put('headers', …)` 只落在这一条上；
   * `Book.toSearchBook()`（`Book.kt:385-405`）反向复制时也带着它。
   * 七猫官方源就是靠这条把签名头带到详情阶段。
   */
  variable?: string;
  /**
   * 生成这条结果时那一页的 HTML（对应上游 `SearchBook.infoHtml`，`SearchBook.kt:65`）。
   *
   * 上游 `BookList.kt` 在两种情况下会把它填上：
   *   - `:71` 与 `:104` 的 `getInfoItem` 分支，直接把这一页 body 赋给 `searchBook.infoHtml`；
   *   - `:135` 逐条解析时 `if (baseUrl == searchBook.bookUrl) searchBook.infoHtml = body`
   *     —— 搜索结果给出的书地址就是当前页时，这一页本身就是详情页。
   * 它的唯一用途是 `WebBook.getBookInfoAwait`（`WebBook.kt:251-258`）：加书时若已有详情页
   * HTML 就不再发一次请求，直接拿它跑 `BookInfo.analyzeBookInfo`。
   * 上游标 `@Ignore` 不落库，本地同样只在内存里传递。
   */
  infoHtml?: string;
  /**
   * 详情页解析时若 `tocUrl` 就等于当前页地址，这一页同时是目录页，
   * 上游把 body 存进 `Book.tocHtml`（`BookInfo.kt:167-168`），供目录/正文阶段直接复用。
   */
  tocHtml?: string;
}

/** 详情页结果。tocUrl 为空时用 bookUrl 当目录地址。 */
export interface RemoteBookDetail {
  bookUrl: string;
  origin: string;
  originName: string;
  name: string;
  author: string;
  kind: string;
  coverUrl: string;
  intro: string;
  lastChapter: string;
  wordCount: string;
  updateTime: string;
  tocUrl: string;
  /**
   * 书籍类型位掩码（对应上游 `Book.type`，`data/entities/Book.kt:78`）。
   *
   * 上游 `WebBook.getBookInfoAwait`（`WebBook.kt:246-250`）在 `!book.config.fixedType` 时
   * `removeAllBookType()` 后 `addType(bookSource.getBookType())`，所以详情阶段结束后
   * 书的媒体类型位就是书源类型；本地由宿主按同一口径写回 `Book.type`。
   */
  type?: number;
  /**
   * 本阶段结束后书籍变量的 JSON 串（对应上游 `Book.variable`，`data/entities/BaseBook.kt:14-25`）。
   *
   * 上游 `AnalyzeRule` 的 `java.put`/`@put:` 与 `java.get`/`@get:` 共用同一条
   * chapter → book → ruleData → source 链（`AnalyzeRule.kt:801-827`），所以详情阶段
   * 由 `ruleBookInfo.name` 的 `@put:{"bid":…}` 写进去的键，正文阶段 `java.get('bid')` 能读到。
   * 本地四个阶段是四次独立调用，只能靠这个字段把变量带回宿主、再喂给下一阶段。
   */
  variable: string;
  /**
   * 本阶段结束时的 AnalyzeRule 上下文快照（JSON 串）。
   *
   * 上游详情阶段用的是同一个 `AnalyzeRule(book, bookSource)` 实例（`BookInfo.kt:41`），
   * 所以 `ruleBookInfo.init` 里的 `java.put` 对后续字段可见；本地 init 与字段是两批求值，
   * 靠这个快照把 init 写进去的键带到字段批。
   */
  contextValues: string;
  /**
   * 网页文件的下载直链（对应上游 BookInfoRule.downloadUrls / Book.downloadUrls）。
   * 非网页书的书源不填，取到的空数组与上游 isNullOrEmpty 判据一致。
   */
  downloadUrls: string[];
  /**
   * 详情页解析时 `tocUrl` 就等于当前页地址的话，这一页同时也是目录页，
   * 上游把 body 存进 `Book.tocHtml`（`BookInfo.kt:167-168`），目录/正文阶段直接复用，
   * 不再重复抓一次。标 `@Ignore` 不落库。
   */
  tocHtml?: string;
}

/**
 * 四阶段之间传递的变量快照。
 *
 * 上游靠同一个 `AnalyzeRule` 实例 + `RuleDataInterface` 自然贯通（`BookList.kt:174/216`
 * 的 `setRuleData(book/searchBook)`、`WebBook.kt:339/420` 的 `ruleData = book`），
 * 本地每次调用都新建实例，所以显式携带：调用方传进上一阶段的产出，阶段结束后回填。
 *
 * 用类而不是接口，是因为它在调用链上要就地更新（搜索 → 详情 → 目录 → 正文）。
 */
export class SourceStageState {
  /** `Book.variable` 的 JSON 串。 */
  bookVariable: string = '';
  /** `BookChapter.variable` 的 JSON 串（只有正文阶段会写）。 */
  chapterVariable: string = '';
  /** `AnalyzeRule` 上下文快照（搜索阶段还没有 book，`java.put` 落在这一层）。 */
  contextValues: string = '';
}

/** 目录里的一章。 */
export interface RemoteChapter {
  url: string;
  title: string;
  isVip: boolean;
  isPay: boolean;
  /**
   * 是否是卷标题行，对应上游 BookChapter.isVolume。
   * 批3（r359）起由 ruleToc.isVolume 求值写入；缺省（undefined）按普通章节处理。
   */
  isVolume?: boolean;
  /**
   * 本章求值结束时的章节变量 JSON 串（对应上游 `BookChapter.variable`）。
   *
   * 上游目录阶段逐条 `analyzeRule.setChapter(bookChapter)`（`BookChapterList.kt:232-271`），
   * 章节级 `java.put` 落在该章上，正文阶段再以同一个 chapter 作 ruleData
   * （`WebBook.kt:420-427`），所以章级变量能跨阶段读到。
   */
  variable?: string;
}
