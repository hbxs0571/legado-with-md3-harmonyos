// 加入书架时的「疑似重复」数据模型。
//
// 对齐上游 `domain/model/BookshelfConflict.kt`：
// - `ConflictBookSummary` 是面板里展示的一本书（上游 `@Stable data class`）；
// - `BookshelfConflict` 是「待加入的书 + 书架里疑似同一作品的已有书」。
//
// 上游 `displayCover` 是计算属性；ArkTS 的 class 没有属性 getter，写成 `displayCover()` 方法，
// 调用点都带括号（`ConflictBookSummary.fromBook` 与面板里的封面渲染）。
import { Book } from '../../model/Book';

/** 冲突面板里展示的一本书，对齐上游 `ConflictBookSummary`。 */
export class ConflictBookSummary {
  bookUrl: string = '';
  name: string = '';
  author: string = '';
  coverUrl: string = '';
  customCoverUrl: string = '';
  origin: string = '';
  sourceName: string = '';
  totalChapterNum: number = 0;
  latestChapterTitle: string = '';

  /** 上游 `displayCover`：自定义封面优先，空串回落原始封面。 */
  displayCover(): string {
    if (this.customCoverUrl.length > 0) { return this.customCoverUrl; }
    return this.coverUrl;
  }

  /** 从本地书架条目构造（书架里已有的那一本）。 */
  static fromBook(book: Book): ConflictBookSummary {
    const summary = new ConflictBookSummary();
    summary.bookUrl = book.contentPath !== undefined && book.contentPath.length > 0 ? book.contentPath : book.id;
    summary.name = book.title;
    summary.author = book.author;
    summary.coverUrl = book.coverUri !== undefined ? book.coverUri : '';
    summary.customCoverUrl = book.customCoverUri !== undefined ? book.customCoverUri : '';
    summary.origin = book.origin !== undefined ? book.origin : '';
    summary.sourceName = book.originName !== undefined ? book.originName : '';
    const chapterCount = book.chapterCount !== undefined ? Number.parseInt(book.chapterCount, 10) : 0;
    summary.totalChapterNum = Number.isNaN(chapterCount) ? 0 : chapterCount;
    summary.latestChapterTitle = book.latestChapterTitle !== undefined ? book.latestChapterTitle : '';
    return summary;
  }
}

/** 一次冲突：待加入的书 + 书架里疑似同一作品的已有书（对齐上游 `BookshelfConflict`）。 */
export class BookshelfConflict {
  incoming: ConflictBookSummary = new ConflictBookSummary();
  candidates: ConflictBookSummary[] = [];
}
