import { Book, BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_LOCAL, BOOK_TYPE_TEXT, BOOK_TYPE_WEB_FILE } from '../model/Book';
import { RemoteBookDetail } from './SourceModels';
import { appContainer } from '../di/AppContainer';

/**
 * 把在线书详情合并进书籍对象，返回**新**实例（不改入参）。
 *
 * 上游这段逻辑在 `ui/book/info/BookInfo.kt:150-175` 里，写在 `loadBookInfo` 的协程体内：
 * 详情阶段只回填「书源能给出、而本地还空着」的字段，已存在的用户改动不被覆盖；
 * `tocUrl` 与 `tocHtml` 例外，总是按最新一次详情覆盖（目录地址可能变）。
 *
 * 为什么单独成文件：换源流程（`pages/Index.ets` 的 `openBookInfo`）与有声书播放页
 * （`viewmodel/AudioPlayViewModel.ets` 的 `loadBookInfo`）都要用同一套合并规则。
 * 上游两处都调同一个 `WebBook.getBookInfoAwait`（它内部改 book 实例），本地
 * `WebBookService.getBookInfo` 只返回结果对象，合并这一步必须共用一份实现，
 * 否则两处口径会漂。
 */
export function mergeOnlineBookDetail(book: Book, detail: RemoteBookDetail): Book {
  const merged = appContainer().book.copyBook(book);
  // 上游 `BookInfo.kt:163-165`：tocUrl 取 ruleBookInfo.tocUrl 的解析结果，
  // 解析不到才回退 baseUrl；`WebBookService.getBookInfo` 已按同一口径做过 resolve + 回退。
  if (detail.tocUrl.length > 0) {
    merged.tocUrl = detail.tocUrl;
  }
  if (merged.author.length === 0 && detail.author.length > 0) {
    merged.author = detail.author;
  }
  if (detail.kind.length > 0) {
    merged.kind = detail.kind;
  }
  if (detail.coverUrl.length > 0 && (merged.coverUri ?? '').length === 0) {
    merged.coverUri = detail.coverUrl;
  }
  if (detail.intro.length > 0) {
    merged.description = detail.intro;
  }
  if (detail.lastChapter.length > 0) {
    merged.latestChapterTitle = detail.lastChapter;
  }
  if (detail.wordCount.length > 0) {
    merged.wordCount = detail.wordCount;
  }
  // 上游 `WebBook.kt:246-250`：`if (!book.config.fixedType) { removeAllBookType(); addType(getBookType()) }`
  // —— 用户没固定类型时，媒体位以书源类型为准（图片源拿到的书就是漫画书，音频源就是有声书）。
  if (merged.fixedType !== true && detail.type !== undefined) {
    const localBit: number = merged.isLocal ? BOOK_TYPE_LOCAL : 0;
    const nonMedia: number = (merged.type ?? 0) &
      ~(BOOK_TYPE_TEXT | BOOK_TYPE_IMAGE | BOOK_TYPE_AUDIO | BOOK_TYPE_WEB_FILE);
    merged.type = nonMedia | detail.type | localBit;
  }
  // 变量链：详情阶段 `@put:` 写进去的键（七猫的 bid）必须落库，
  // 否则目录/正文阶段的 `java.get` 读不到（上游 Book.variable，`BaseBook.kt:14-25`）。
  if (detail.variable.length > 0) {
    merged.variable = detail.variable;
  }
  // 上游 `BookInfo.kt:167-168`：tocUrl 与当前页同址时把这一页存进 tocHtml，
  // 目录/正文阶段看到它就不再重复抓同一页（`WebBook.kt:330-338` / `:410-418`）。
  if (detail.tocHtml !== undefined && detail.tocHtml.length > 0) {
    merged.tocHtml = detail.tocHtml;
  }
  return merged;
}
