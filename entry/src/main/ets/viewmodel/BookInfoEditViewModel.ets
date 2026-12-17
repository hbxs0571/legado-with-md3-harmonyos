/**
 * 书籍信息编辑容器（上游 `ui/book/info/edit/BookInfoEditViewModel.kt`，191 行）。
 *
 * 上游形态：
 * - `var book: Book?` + `private val _uiState = MutableStateFlow(BookInfoEditUiState())`
 * - `loadBook(bookUrl)`：`bookRepository.getBook(bookUrl)` 后整份构造 UiState；
 * - 一批 `onXxxChange(...)`：全部是 `_uiState.value = _uiState.value.copy(...)`；
 * - `resetKinds()`：`kindList = originalKindList.toList()`；
 * - `save(onSuccess)`：见 `SaveBookInfoUseCase` 头注释的十步；
 * - `coverChangeTo(context, uri)`：把选中的图片复制进 covers 目录，成功后
 *   `coverUrl = 新路径`（**不落库，等保存**）。
 *
 * 本地没有 Flow，用「状态对象 + 推送 sink」代替：`bindStateSink()` 绑定时立即回推当前值，
 * 每次状态变更再推一次；页面收到的是**新对象**（ArkTS 的 `@State` 只跟踪一层，
 * 就地改字段不触发重绘，必须整体替换）。
 *
 * ## 与上游的两处偏离（都是本地数据形态决定的，不是取舍）
 *
 * 1. **`loadBook` 收 `Book` 而不是 `bookUrl`。** 上游编辑页是新开 Activity，只能拿 URL 重新查；
 *    本地 `BookInfoEditPage` 由 `Index` 直接下发 `@Prop book`（`pages/Index.ets:17027`），
 *    再按 URL 回查一次纯属多余，且会在「刚导入还没落库」时查不到。字段映射与上游
 *    `loadBook()` 完全一致，只把数据来源从查询换成入参。
 *
 * 2. **`resetCover()` 走「提取内嵌封面 + 落库」，不是上游的纯内存赋值。**
 *    上游是 `copy(coverUrl = book?.coverUrl ?: "")` —— 因为上游 `book.coverUrl` 始终是
 *    书源自带的原值，用户选的图存在另一个字段 `customCoverUrl` 里。
 *    本地 `Book` 没有这个分工：`coverUri` 是「当前生效封面」（`chooseCustomCover` 会把它
 *    改写成 `file://...`），`customCoverUri` 才是「用户本地选的图」。也就是说
 *    「书源原值」在本地内存里已经被覆盖掉了，拿 `book.coverUri` 回退等于回退到用户刚选的图。
 *    所以「恢复默认封面」只能靠 `BookRepository.restoreEmbeddedCover`（从
 *    `filesDir/covers/<id>.img` 重新提取）并立即落库 —— 这是本地既有行为
 *    （`pages/Index.ets:12888 restoreBookCover`），保留不变。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookMediaType } from '../model/Book';
import { displayIntroOf } from '../model/Book';
import {
  BookInfoEditIntent, BookInfoEditUiState, cloneBookInfoEditUiState, emptyBookInfoEditUiState,
  normalizeBookInfoEditType, splitBookInfoTags
} from '../data/model/BookInfoEditContract';
import { SaveBookInfoParams, SaveBookInfoResult, SaveBookInfoUseCase } from '../domain/usecase/SaveBookInfoUseCase';
import { BookRepository } from '../data/repository/BookRepository';

/**
 * 容器向页面推的一次性提示（对齐上游 `AppLog.put(msg, it, true)` 的「弹出来」那一半）。
 * 上游保存失败走 `AppLog.put`，本地没有日志弹窗，改由页面转成 `onUnavailableAction`。
 */
export interface BookInfoEditEffect {
  message: string;
}

export class BookInfoEditViewModel {
  private state: BookInfoEditUiState = emptyBookInfoEditUiState();
  private stateSink: ((state: BookInfoEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: BookInfoEditEffect) => void) | undefined = undefined;
  private readonly saveUseCase: SaveBookInfoUseCase;
  private readonly books: BookRepository;
  /** 正在保存：防止连点重复写库（上游 `execute{}` 没有这个守卫，本地页面原先有）。 */
  private saving: boolean = false;
  private disposed: boolean = false;

  constructor(books: BookRepository) {
    this.books = books;
    this.saveUseCase = new SaveBookInfoUseCase(books);
  }

  /** 绑定状态出口；绑定即回推当前值（与第十一表 cache 容器同一约定）。 */
  bindStateSink(sink: (state: BookInfoEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.state);
  }

  bindEffectSink(sink: (effect: BookInfoEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): BookInfoEditUiState {
    return this.state;
  }

  /** 页面离开时调用：断开两个 sink，之后的推送全部丢弃。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 对齐上游 `loadBook()` 的字段映射（`:59-84`）：
   * `name/author` 直取、`coverUrl = getDisplayCover()`、`intro = getDisplayIntro()`、
   * `sourceKindList = kind.splitNotBlank(",","\n").distinct()`、
   * `kindList = originalKindList = customTag 的同款拆分`、
   * `selectedType = isImage ? IMAGE : isAudio ? AUDIO : TEXT`、`fixedType = config.fixedType`。
   */
  loadBook(book: Book): void {
    const next = emptyBookInfoEditUiState();
    next.name = book.title;
    next.author = book.author;
    // 上游 `getDisplayCover()`：自定义封面优先，否则回落到书源封面。
    const customCover: string = book.customCoverUri ?? '';
    next.coverUrl = customCover.length > 0 ? customCover : (book.coverUri ?? '');
    next.intro = displayIntroOf(book);
    next.remark = book.remark ?? '';
    next.sourceKindList = splitBookInfoTags(book.kind ?? '');
    const customTags: string[] = splitBookInfoTags(book.customTag ?? '');
    next.kindList = customTags;
    next.originalKindList = customTags.slice(0);
    next.selectedType = normalizeBookInfoEditType(book.bookType);
    next.fixedType = book.fixedType === true;
    next.book = book;
    this.state = next;
    this.publish();
  }

  /**
   * 用户从外部改了书（例如换了封面后 `Index` 回写了新 `Book`）时同步进来。
   * 只换 `book` 引用，不动编辑中的文本 —— 否则用户正在输入的改名会被冲掉。
   */
  attachBook(book: Book): void {
    const next = cloneBookInfoEditUiState(this.state);
    next.book = book;
    this.state = next;
    this.publish();
  }

  onIntent(intent: BookInfoEditIntent): void {
    const next = cloneBookInfoEditUiState(this.state);
    if (intent.kind === 'LoadBook') {
      if (next.book !== undefined) {
        this.loadBook(next.book);
      }
      return;
    } else if (intent.kind === 'SetName') {
      next.name = intent.value;
    } else if (intent.kind === 'SetAuthor') {
      next.author = intent.value;
    } else if (intent.kind === 'SetCoverUrl') {
      next.coverUrl = intent.value;
    } else if (intent.kind === 'SetIntro') {
      next.intro = intent.value;
    } else if (intent.kind === 'SetRemark') {
      next.remark = intent.value;
    } else if (intent.kind === 'SetKindList') {
      // 上游 `onKindListChange`：`kindList.distinct()`。
      const deduped: string[] = [];
      for (let i = 0; i < intent.kindList.length; i++) {
        const item: string = intent.kindList[i];
        if (deduped.indexOf(item) < 0) {
          deduped.push(item);
        }
      }
      next.kindList = deduped;
    } else if (intent.kind === 'SetSelectedType') {
      next.selectedType = intent.type;
    } else if (intent.kind === 'SetFixedType') {
      next.fixedType = intent.fixedType;
    } else if (intent.kind === 'ResetKinds') {
      // 上游 `resetKinds()`：`originalKindList.toList()`。
      next.kindList = next.originalKindList.slice(0);
    }
    this.state = next;
    this.publish();
  }

  /**
   * 保存（上游 `save(onSuccess)`）。十步细节见 `SaveBookInfoUseCase`。
   *
   * `params` 由页面组装：`category`、`customTag`（`kindList.join(',')`）与 `groupNames`
   * 都是本地页面独有的态（上游没有分组多选，`category` 直接取 `book.category`），
   * 容器不持有它们，避免容器里出现两套「谁才是权威」的字段。
   *
   * 成功时把落库后的书同步进 `uiState.book`，页面不需要再回写一遍。
   */
  async save(context: Context, params: SaveBookInfoParams): Promise<SaveBookInfoResult> {
    if (this.saving) {
      return { ok: false, message: '' };
    }
    const target: Book | undefined = this.state.book;
    if (target === undefined) {
      return { ok: false, message: '当前书籍不在本地书架，未保存书籍信息' };
    }
    this.saving = true;
    try {
      const result = await this.saveUseCase.execute(context, target, params);
      if (result.ok && result.book !== undefined) {
        const next = cloneBookInfoEditUiState(this.state);
        next.book = result.book;
        // 保存后书源分类与「原始标签快照」都跟着落库值走，否则再点「重置标签」会退回旧快照。
        next.sourceKindList = splitBookInfoTags(result.book.kind ?? '');
        next.originalKindList = next.kindList.slice(0);
        this.state = next;
        this.publish();
      } else if (result.message.length > 0) {
        this.emit(result.message);
      }
      return result;
    } finally {
      this.saving = false;
    }
  }

  /**
   * 「选择本地图片做封面」（上游 `coverChangeTo(context, uri)`）。
   *
   * 上游接收已选好的 `uri` 再复制；本地 `BookRepository.chooseCustomCover` 内部自己起
   * 系统图片选择器并复制，语义等价（都是「选一张图 → 落到 covers 目录 → 更新 coverUrl」），
   * 差别只在「谁弹选择器」，所以这里不再拆成两步。
   *
   * 上游成功后只改 `uiState.coverUrl`（**不落库，等保存**），本地同样不落库。
   * 返回新 `Book` 供页面回写 `Index.selectedBook`（封面预览要用它），
   * 但 `uiState.coverUrl` 才是保存时提交的值。
   */
  async chooseCover(context: Context): Promise<Book | undefined> {
    const target: Book | undefined = this.state.book;
    if (target === undefined) {
      return undefined;
    }
    try {
      const updated: Book | undefined = await this.books.chooseCustomCover(context, target);
      if (updated === undefined) {
        // 用户取消选择，不算失败。
        return undefined;
      }
      const next = cloneBookInfoEditUiState(this.state);
      next.book = updated;
      next.coverUrl = updated.customCoverUri ?? (updated.coverUri ?? '');
      this.state = next;
      this.publish();
      return updated;
    } catch (error) {
      this.emit(error instanceof Error ? error.message : '选择封面失败');
      return undefined;
    }
  }

  /**
   * 「恢复默认封面」（本地语义，偏离原因见文件头第 2 条）。
   * 提取内嵌封面后**立即落库**，与本地原有行为一致。
   */
  async restoreCover(context: Context): Promise<Book | undefined> {
    const target: Book | undefined = this.state.book;
    if (target === undefined) {
      return undefined;
    }
    try {
      const updated: Book = this.books.restoreEmbeddedCover(context, target);
      await this.books.saveImportedBooks(context, [updated]);
      const next = cloneBookInfoEditUiState(this.state);
      next.book = updated;
      next.coverUrl = updated.coverUri ?? '';
      this.state = next;
      this.publish();
      return updated;
    } catch (error) {
      this.emit(error instanceof Error ? error.message : '恢复封面失败');
      return undefined;
    }
  }

  /**
   * 换封面面板选中的网络封面（上游 `onCoverUrlChange` 的一个入口）：
   * 只改编辑态，不落库；面板选中即视为用户已经确认要用这张。
   */
  applyCoverUrl(coverUrl: string): void {
    const next = cloneBookInfoEditUiState(this.state);
    next.coverUrl = coverUrl;
    this.state = next;
    this.publish();
  }

  /** 书籍类型的三档中文名（页面下拉用），顺序对齐上游 `listOf(TEXT, AUDIO, IMAGE)`。 */
  static typeOptions(): BookMediaType[] {
    return ['text', 'audio', 'image'];
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.state);
    }
  }

  private emit(message: string): void {
    if (this.disposed) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink({ message: message });
    }
  }
}
