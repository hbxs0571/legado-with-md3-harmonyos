/**
 * 朗读会话可复用的排版环境快照。
 *
 * ## 上游对应
 * `model/ReadBook.kt:119-127`：
 * ```
 * data class ReaderPaginationEnvironment(
 *     val widthPx: Int, val heightPx: Int, val style: ReaderAndroidPaginationStyle,
 *     val contentPaddingLeftPx: Int = 0, val contentPaddingTopPx: Int = 0,
 *     val contentPaddingRightPx: Int = 0, val contentPaddingBottomPx: Int = 0,
 * )
 * ```
 * 上游把它挂在 `ReadBook.paginationEnvironment` 上，朗读会话
 * `ReadAloudBookSession.prepareChapter()` 直接 `requireNotNull(request.environment)
 * { "朗读分页环境未就绪" }` 取用。
 *
 * ## 平台适配（本地必须多出来的东西）
 * 上游的 `style` 是 `ReaderAndroidPaginationStyle`，里面装着 `TextPaint`（Android 原生
 * 文本测量对象）与 `ReaderTextStyle`。本地没有 `TextPaint`：断行与测宽走
 * `ReaderTextLayoutEngine` + `ReaderFontRepository.measureTextWidthForPagination`，
 * 两者都要求一个 `UIContext`，而 `UIContext` 只能在页面组件里拿（`this.getUIContext()`）。
 *
 * 因此本地把「排版动作本身」也放进环境：`paginate` 是一个由阅读页在
 * `rebuildReaderPages()` 里构造的闭包，捕获了当轮的 UIContext、字体、行高、内边距、
 * 标题块与胶囊布局。朗读会话在别的线程/别的页面要重排同一章时，调它即可，
 * 不需要自己去碰 UIContext。
 *
 * 这是**平台适配层**，不是能力削减：上游 `style` 承载「怎么排」，本地 `paginate`
 * 承载「怎么排」，两者在会话侧都只表现为「拿环境去排一版页」。
 *
 * ## 生命周期
 * 闭包捕获页面组件，页面销毁后不可再调用。所以环境由阅读页在
 * `aboutToAppear` / `rebuildReaderPages` 时 `register`，在 `aboutToDisappear` 时
 * `clear`；朗读会话取用前先 `current()`，拿到 `undefined` 就按上游同款文案抛
 * 「朗读分页环境未就绪」。
 */
import { LocalSemanticDocument } from '../data/model/LocalTextSemantics';
import { LocalReaderPage } from '../pages/LocalReaderPaginator';
import { ReaderChapterPaginationSnapshot } from './core/navigation/ReaderChapterPaginationSnapshot';

/**
 * 排版动作：把一份语义文档排成本章页表。
 *
 * 参数与阅读页 `rebuildReaderPages()` 内部调用 `LocalReaderPaginator.paginate` 的
 * 实参一一对应，只是省去了页面自己已知的那些（字体、内边距、标题块、胶囊布局）。
 */
export type ReaderPaginateFn = (document: LocalSemanticDocument, chapterIndex: number) => LocalReaderPage[];

export interface ReaderPaginationEnvironment {
  /** 列内文字可用宽度（vp），上游 `contentWidthPx`。 */
  contentWidth: number;
  /** 正文区可用高度（vp），上游 `heightPx` 减上下内边距后的等价量。 */
  contentHeight: number;
  /** 正文行高（vp）。 */
  lineHeight: number;
  /** 段间距（vp）。 */
  paragraphSpacing: number;
  /** 正文字号（fp）。 */
  fontSize: number;
  /** 书级图片样式：DEFAULT / FULL / TEXT / SINGLE。 */
  imageStyle: string;
  /** 列数（1 或 2），上游 `columnCount(widthPx, heightPx)`。 */
  columnCount: number;
  /** 标题模式（0 顶部 / 1 居中 / 2 隐藏），上游 `titleMode`。 */
  titleMode: number;
  /** 段落缩进串，上游 `paragraphIndent`。 */
  paragraphIndent: string;
  /**
   * 特殊样式适配开关，上游 `ReadSettings.adaptSpecialStyle`。
   *
   * 上游 `ReadAloudBookSession.prepareChapter()` 里它来自
   * `readSettings.currentSettings.adaptSpecialStyle`；本地阅读页排版时用的也是同一个设置，
   * 所以随环境一起带出去，朗读会话重排同一章时不必再去读一次设置。
   */
  adaptSpecialStyle: boolean;
  /** 正文两端对齐，上游 `textFullJustify`。 */
  textFullJustify: boolean;
  /** 当前排版样式名，上游 `styleName`（朗读按它取高亮规则）。 */
  styleName: string;
  /** 页眉占位高度（vp），上游 `headerExtentPx`。 */
  headerExtent: number;
  /** 页脚占位高度（vp），上游 `footerExtentPx`。 */
  footerExtent: number;
  /** 排版动作（见文件头「平台适配」）。 */
  paginate: ReaderPaginateFn;
}

/**
 * 进程级持有者（对齐上游 `ReadBook.paginationEnvironment` 的静态可达性）。
 *
 * 上游 `ReadBook` 是单例 object，朗读会话直接读它。本地阅读页是 struct 组件，
 * 外部够不到，所以用一个极薄的静态壳转发——只存引用，不做任何加工。
 */
export class ReaderPaginationEnvironmentStore {
  private static environment: ReaderPaginationEnvironment | undefined = undefined;

  /** 阅读页在排完页后注册当轮环境（上游每次重建页表都会更新 `ReadBook.paginationEnvironment`）。 */
  static register(environment: ReaderPaginationEnvironment | undefined): void {
    ReaderPaginationEnvironmentStore.environment = environment;
  }

  /** 取当前环境；阅读页不在时返回 `undefined`（上游对应 `ReadBook.paginationEnvironment` 为 null）。 */
  static current(): ReaderPaginationEnvironment | undefined {
    return ReaderPaginationEnvironmentStore.environment;
  }

  /** 阅读页销毁时清空，避免持有已下树组件的闭包。 */
  static clear(): void {
    ReaderPaginationEnvironmentStore.environment = undefined;
  }
}

/**
 * 阅读器当前章的分页快照持有者。
 *
 * 上游 `ReadBook.readerPagination(index)` 从 `readerPaginationSnapshots` 里按章号取，
 * `readerChapterInputFor(index)` 从 `readerChapterInputWindow` 里取。本地页表本身就是
 * `LocalReaderPage[]`（带 `chapterIndex` / `pageIndex`），所以快照直接从页表现算，
 * 但「当前在排哪一章、它的快照是什么」需要一个跨组件的读点给朗读会话用。
 *
 * 语义与上游一致：**只有书与章都对得上才复用**（`ReadAloudBookSession.syncReaderInput`
 * 的判据），所以这里同时记下书标识与章号，由会话自己比对。
 */
export interface ReaderPaginationSnapshotEntry {
  /** 书标识（本地 `bookUrlOf(book)`，即 `contentPath`）。 */
  bookUrl: string;
  /** 章号。 */
  chapterIndex: number;
  /** 该章的紧凑分页快照。 */
  snapshot: ReaderChapterPaginationSnapshot;
  /** 该章的整张页表（会话取页文本时用）。 */
  pages: LocalReaderPage[];
  /** 该章语义正文（朗读单元与页表同坐标）。 */
  body: string;
}

export class ReaderPaginationSnapshotStore {
  private static entry: ReaderPaginationSnapshotEntry | undefined = undefined;

  static register(entry: ReaderPaginationSnapshotEntry | undefined): void {
    ReaderPaginationSnapshotStore.entry = entry;
  }

  /** 上游 `ReadBook.readerPagination(chapterIndex)`：章号不符即视为没有。 */
  static forChapter(chapterIndex: number): ReaderPaginationSnapshotEntry | undefined {
    const entry = ReaderPaginationSnapshotStore.entry;
    if (entry === undefined || entry.chapterIndex !== chapterIndex) { return undefined; }
    return entry;
  }

  static current(): ReaderPaginationSnapshotEntry | undefined {
    return ReaderPaginationSnapshotStore.entry;
  }

  static clear(): void {
    ReaderPaginationSnapshotStore.entry = undefined;
  }
}
