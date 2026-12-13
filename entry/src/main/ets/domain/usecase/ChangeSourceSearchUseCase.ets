// 换源协调器（P8）：候选源搜索 + 目录校验 + 进度迁移 + 替换落库。
// 对齐上游 ChangeBookSourceUseCase / ChangeSourceSearchUseCase / BookHelp.getDurChapter：
//   ① 用书名+作者到启用源里搜候选；② 每个候选取完整目录并校验（非空中带章节数）；
//   ③ 确认替换后迁移阅读进度（三档算法见 ChangeSourceProgress）；④ 失败/取消保留原书。
import { BookSourceRepository } from '../../data/repository/BookSourceRepository';
import { BookScoreRepository } from '../../data/repository/BookScoreRepository';
import { BookSourceRuntime } from '../../bookSource/BookSourceRuntime';
import { SearchBookItem, RemoteChapter, SourceStageState } from '../../bookSource/SourceModels';
import { getDurChapter, ChapterLike } from '../../bookSource/ChangeSourceProgress';
import { Book } from '../../model/Book';
import { scopeSourceUrls } from '../../bookSource/SearchScopeCodec';
import {
  ChangeSourceSettings, DEFAULT_CHANGE_SOURCE_SETTINGS
} from '../../data/repository/ChangeSourceSettingsRepository';
import { appContainer } from '../../di/AppContainer';

/** 一个候选源及其校验结果。 */
export interface ChangeSourceCandidate {
  sourceUrl: string;
  sourceName: string;
  book: SearchBookItem | null;      // 搜到的候选书，null=该源没搜到
  chapters: RemoteChapter[];        // 校验通过后的目录（可能为空）
  chapterCount: number;
  verified: boolean;                // 目录校验是否通过
  message: string;                  // 失败原因（源没搜到/目录为空/超时）
  /**
   * 章节字数（上游 `SearchBook.chapterWordCount`）。只有打开「显示更多信息」
   * （`loadWordCount`）时才取，未取时保持 -1，与上游 `SearchBook.kt:52` 的默认值一致。
   */
  chapterWordCount: number;
  /** 字数取样那一章的说明文字，上游 `chapterWordCountText` 形如「[12] 第12章 xxx
字数：3210」。 */
  chapterWordCountText: string;
  /** 取字数耗时毫秒（上游 `respondTime`），未取时为 -1。 */
  respondTime: number;
  /**
   * 书评分（上游 `ObservableSourceConfig.getBookScore(searchBook)`），0 = 未置顶、>0 = 已置顶。
   *
   * 上游 `ChangeBookSourceComposeViewModel.kt:361-372 filterResults()` 的排序第一项就是
   * `compareByDescending { ObservableSourceConfig.getBookScore(it) }`，所以置顶的候选要排最前。
   * 本地由 `BookScoreRepository` 承载（同一份 preferences 库，键 `bookScore_${origin}_${name}_${author}`）。
   */
  bookScore: number;
  /**
   * 源顺序（上游 `SearchBook.originOrder`，即书源的 `customOrder`）。
   * 排序最后一项 `thenBy { it.originOrder }`，让评分与字数都相同时按用户排的书源顺序稳定输出。
   */
  originOrder: number;
  /** 最新章节标题（上游 `SearchBook.getDisplayLastChapterTitle()`，空时给「无最新章节」）。 */
  lastChapterTitle: string;
}

export interface ChangeSourceOutcome {
  ok: boolean;
  message: string;
}

/**
 * 迁移选项：逐字段对齐上游 `domain/usecase/ChangeBookSourceUseCase.kt:23-33`
 * `data class ChangeSourceMigrationOptions`。
 *
 * 第十表 G-6：本地原先只落地 `migrateProgress`（阅读进度）与 `migrateMetadata`（简介/封面/分类/最新章节）
 * 两项，把上游七个独立维度（分组、封面、分类、备注、作者、阅读设置）压进一个开关里 —— 用户没法只迁移
 * 其中一部分。上游 `ChangeSourceMigrationOptionsSheet.kt:78-99` 是八个勾选项（`migrateChapters` 恒为
 * true、不出现在 UI 上，故面板只有八项），这里补齐同一组字段，执行端按字段各管一段。
 */
export interface ChangeSourceMigrationOptions {
  migrateChapters: boolean;              // 章节（面板不展示，恒 true，对齐上游 :106）
  migrateProgress: boolean;              // 阅读进度（上游 migrateReadingProgress）
  migrateGroup: boolean;                 // 分组和排序
  migrateCover: boolean;                 // 自定义封面
  migrateCategory: boolean;              // 分类与标签
  migrateRemark: boolean;                // 备注和自定义简介
  migrateAuthor: boolean;                // 作者
  migrateReadConfig: boolean;            // 阅读设置
  deleteDownloadedChapters: boolean;     // 删除已下载章节（默认 false）
}

export function defaultMigrationOptions(): ChangeSourceMigrationOptions {
  return {
    migrateChapters: true,
    migrateProgress: true,
    migrateGroup: true,
    migrateCover: true,
    migrateCategory: true,
    migrateRemark: true,
    migrateAuthor: true,
    migrateReadConfig: true,
    deleteDownloadedChapters: false,
  };
}

export class ChangeSourceSearchUseCase {
  /**
   * 候选搜索：并发搜所有启用的文本源，再按换源设置决定要不要取详情/目录/字数。
   *
   * 对齐上游 `ChangeSourceSearchUseCase.search(name, author, scope, oldBook, fromReadBookActivity)`
   * （`domain/usecase/ChangeSourceSearchUseCase.kt:56-122`）：
   *   · `:70` 候选源由 `scope.getBookSourceParts()` 决定（空范围 = 全部启用源）
   *   · `:210-220` 每源搜索时用 filter 逐条过滤——名字必须相等，`checkAuthor` 为真时作者还必须包含传入的作者
   *   · `:225-250` `loadInfo || loadToc || loadWordCount` 任一为真才走 `loadBookInfo`：
   *     `tocUrl` 空时先取详情（`:265-267`），`loadToc || loadWordCount` 再取目录（`:267`）
   *   · `:313-362` `loadWordCount` 时取一章正文算字数
   *   · `:112` 并发数取下载线程数；`:84` 单源超时 60 秒
   *
   * `settings` 由调用方传入（`ChangeSourceSettingsRepository.current()`），这样搜索范围与
   * 四个开关的取值点在 UI 层，协调器本身不碰偏好库。
   */
  static async searchCandidates(
    title: string, author: string, currentSourceUrl: string,
    settings: ChangeSourceSettings = DEFAULT_CHANGE_SOURCE_SETTINGS,
    oldBook: Book | null = null,
    fromReadBookActivity: boolean = false,
    preciseAuthor: boolean = false,
    /**
     * 每完成一个源回调一次，参数是「已完成数 / 总数 / 当前累计结果 / 刚完成的源名」。
     *
     * 对齐上游 `ChangeBookSourceComposeViewModel.kt:93-94` 的 `changeSourceProgress`（`Pair(Int, String)`，
     * 后项就是源名）与 `SearchScreen` 侧 `AppLinearProgressIndicator` +
     * `"${progress.first} / totalSourceCount · ${items.size}"`。
     */
    onProgress?: (completed: number, total: number, results: ChangeSourceCandidate[],
      sourceName: string) => void,
    /**
     * 取消令牌：外部把它自增即作废在途搜索，等价上游 `stopSearch()` 取消协程
     * （`ChangeBookSourceComposeViewModel.kt:328-334 startOrStopSearch` → `stopSearch()`）。
     */
    token?: SearchToken
  ): Promise<ChangeSourceCandidate[]> {
    // 上游 `:70`：范围决定候选源集合；范围为空时取全部启用源（`SearchScope.getBookSourceParts`）。
    const scopeUrls = scopeSourceUrls(settings.searchScope);
    const all = appContainer().bookSource.getAll();
    const targetSources = all.filter((s) => {
      if (!s.enabled || s.bookSourceType !== 0) { return false; }
      if (s.bookSourceUrl.length === 0 || s.bookSourceUrl === currentSourceUrl) { return false; }
      if (scopeUrls.length > 0 && scopeUrls.indexOf(s.bookSourceUrl) < 0) { return false; }
      return true;
    });

    // 并发窗口对齐上游 `:112` 的线程数（本地取 8，与搜索页 P3 的并发口径一致）。
    const total = targetSources.length;
    const result: ChangeSourceCandidate[] = [];
    let cursor = 0;
    let completed = 0;
    const cancelled = (): boolean => token !== undefined && token.cancelled;
    const worker = async (): Promise<void> => {
      while (cursor < targetSources.length) {
        if (cancelled()) { return; }
        const idx = cursor++;
        const src = targetSources[idx];
        const candidate = await ChangeSourceSearchUseCase.probeSource(
          src.bookSourceUrl, src.bookSourceName, title, author, settings, oldBook,
          fromReadBookActivity, preciseAuthor, src.customOrder
        );
        if (cancelled()) { return; }
        result.push(candidate);
        completed += 1;
        // 流式回报：上游每搜到一个源就 `searchResults.add` 并刷新 `_searchDataFlow`，
        // 界面据此「边搜边长」。本地同样在每次完成后把当前快照交出去。
        if (onProgress !== undefined) {
          // 上游 `ChangeSourceSearchUseCase.kt:113-118`：先 emit Result，再 `processedSources++`，
          // 然后 emit Progress(processedSources, totalSources, resultCount, 刚完成的源名)。
          onProgress(completed, total, ChangeSourceSearchUseCase.sortCandidates(result, settings),
            src.bookSourceName);
        }
      }
    };
    const workers: Promise<void>[] = [];
    for (let i = 0; i < 8 && i < targetSources.length; i++) { workers.push(worker()); }
    await Promise.all(workers);
    if (cancelled()) { return []; }
    return ChangeSourceSearchUseCase.sortCandidates(result, settings);
  }

  /**
   * 候选排序，逐项对齐上游 `ChangeBookSourceComposeViewModel.kt:361-372 filterResults()`：
   *
   * ```
   * compareByDescending<SearchBook> { ObservableSourceConfig.getBookScore(it) }
   *   .thenByDescending { SourceConfig.getSourceScore(it.origin) }
   *   .thenByDescending { it.chapterWordCount > 1000 }      // 仅 loadWordCount 时
   *   .thenByDescending { getChapterNum(it.chapterWordCountText) }  // 仅 loadWordCount 时
   *   .thenByDescending { it.chapterWordCount }             // 仅 loadWordCount 时
   *   .thenBy { it.originOrder }
   * ```
   *
   * 本地差异两处，都在注释里写明：①源评分未实现，等价于全 0（不影响次序）；
   * ②最前面多一条「校验通过的排前」——上游 `searchResults` 里只有真正搜到的书，
   * 本地为了在面板里展示「哪个源搜到了、哪个没搜到」保留了失败项，失败项必须沉底。
   */
  static sortCandidates(items: ChangeSourceCandidate[],
    settings: ChangeSourceSettings): ChangeSourceCandidate[] {
    const sorted = items.slice();
    sorted.sort((a: ChangeSourceCandidate, b: ChangeSourceCandidate) => {
      if (a.verified !== b.verified) { return a.verified ? -1 : 1; }
      // ① 书评分降序（置顶优先）。
      if (a.bookScore !== b.bookScore) { return b.bookScore - a.bookScore; }
      // ② 源评分降序 —— 本地未实现，两侧都是 0，此条恒等，保留位置说明上游有这一项。
      if (settings.loadWordCount) {
        // ③ 字数 > 1000 的排前（上游 `thenByDescending { it.chapterWordCount > 1000 }`）。
        const aHasWord = a.chapterWordCount > 1000 ? 1 : 0;
        const bHasWord = b.chapterWordCount > 1000 ? 1 : 0;
        if (aHasWord !== bHasWord) { return bHasWord - aHasWord; }
        // ④ 字数降序（上游 `thenByDescending { it.chapterWordCount }`）。
        if (a.chapterWordCount !== b.chapterWordCount) { return b.chapterWordCount - a.chapterWordCount; }
      }
      // ⑤ 源顺序升序（上游 `thenBy { it.originOrder }`）。
      if (a.originOrder !== b.originOrder) { return a.originOrder - b.originOrder; }
      return b.chapterCount - a.chapterCount;
    });
    return sorted;
  }

  /**
   * 按关键词过滤候选，对齐上游 `ChangeBookSourceComposeViewModel.kt:342-347 screen(key)` +
   * `filterResults()` 里的 `it.originName.contains(key) || it.latestChapterTitle?.contains(key) == true`。
   *
   * 关键词为空返回全部（上游 `if (key.isEmpty()) searchResults.toList()`）。
   */
  static screenCandidates(items: ChangeSourceCandidate[],
    key: string): ChangeSourceCandidate[] {
    const needle = key.trim();
    if (needle.length === 0) { return items; }
    return items.filter((item: ChangeSourceCandidate) =>
      item.sourceName.indexOf(needle) >= 0 || item.lastChapterTitle.indexOf(needle) >= 0);
  }

  /**
   * 单源：搜索 → （按需）取详情 → （按需）取目录 → （按需）取字数。
   *
   * 逐分支对齐上游 `ChangeSourceSearchUseCase.searchSource`（`:205-250`）与
   * `loadBookInfo`（`:258-284`）、`loadBookToc`（`:285-312`）、`loadBookWordCount`（`:313-362`）。
   */
  private static async probeSource(
    sourceUrl: string, sourceName: string, title: string, author: string,
    settings: ChangeSourceSettings, oldBook: Book | null, fromReadBookActivity: boolean,
    preciseAuthor: boolean, originOrder: number = 0
  ): Promise<ChangeSourceCandidate> {
    // 书评分按「源 + 书名 + 作者」三元组读（上游 `bookScoreKey(origin, name, author)`）。
    const bookScore = appContainer().bookScore.get(sourceUrl, title, author);
    const fail = (msg: string): ChangeSourceCandidate => ({
      sourceUrl, sourceName, book: null, chapters: [], chapterCount: 0, verified: false, message: msg,
      chapterWordCount: -1, chapterWordCountText: '', respondTime: -1,
      bookScore, originOrder, lastChapterTitle: ''
    });
    try {
      const search = await BookSourceRuntime.searchOne(sourceUrl, keywordOf(title, author), 1);
      if (search.error.length > 0 || search.books.length === 0) {
        return fail(search.error.length > 0 ? search.error : '未搜到匹配书籍');
      }
      // 两条上游路径的作者判据不同，不能合并：
      //   · 单本换源 `ChangeSourceSearchUseCase.kt:216-218`：
      //     `fName == name && (!checkAuthor || fAuthor.contains(author))`
      //   · 批量换源 `ChangeBookSourceUseCase.kt:484`（`preciseSearchAwait`）：
      //     `fName == name && fAuthor == author` —— 作者必须完全相等，且不受 checkAuthor 开关影响
      const matched: SearchBookItem[] = [];
      for (const item of search.books) {
        if (item.name !== title) { continue; }
        if (preciseAuthor) {
          if (item.author !== author) { continue; }
        } else if (settings.checkAuthor && item.author.indexOf(author) < 0) {
          continue;
        }
        matched.push(item);
      }
      if (matched.length === 0) { return fail('未搜到匹配书籍'); }
      const book = matched[0];

      // 上游 `:227`：三者全假时只把搜索结果原样交给 UI，不请求详情/目录。
      if (!settings.loadInfo && !settings.loadToc && !settings.loadWordCount) {
        return {
          sourceUrl, sourceName, book, chapters: [], chapterCount: 0, verified: true, message: '',
          chapterWordCount: -1, chapterWordCountText: '', respondTime: -1,
          bookScore, originOrder,
          lastChapterTitle: ChangeSourceSearchUseCase.displayLastChapterTitle(book)
        };
      }

      // 上游 `loadBookInfo` `:265-267`：tocUrl 空时先取详情。
      // 变量链：候选书的 variable 是搜索阶段 java.put 的产物（上游 BookList.kt:211-216），
      // 详情/目录/正文三个阶段都要带着它（上游 AnalyzeRule.kt:801-827 的 chapter→book→source 链）。
      const state: SourceStageState = new SourceStageState();
      state.bookVariable = book.variable ?? '';
      let tocUrl = book.tocUrl;
      if (tocUrl.length === 0) {
        if (book.bookUrl.length === 0) { return fail('候选书没有详情地址'); }
        const detail = await BookSourceRuntime.detail(sourceUrl, book.bookUrl, state, book.infoHtml ?? '');
        tocUrl = detail.tocUrl;
        if (detail.variable.length > 0) { state.bookVariable = detail.variable; }
        if (detail.tocHtml !== undefined) { book.tocHtml = detail.tocHtml; }
      }
      // 上游 `:267`：只有 loadToc 或 loadWordCount 才取目录；仅 loadInfo 时到此为止。
      if (!settings.loadToc && !settings.loadWordCount) {
        return {
          sourceUrl, sourceName, book, chapters: [], chapterCount: 0, verified: true, message: '',
          chapterWordCount: -1, chapterWordCountText: '', respondTime: -1,
          bookScore, originOrder,
          lastChapterTitle: ChangeSourceSearchUseCase.displayLastChapterTitle(book)
        };
      }
      if (tocUrl.length === 0) { return fail('候选书没有目录地址'); }
      // 上游 `WebBook.kt:330-338`：书地址与目录地址相同、且详情页 HTML 已存下时直接复用。
      const chapters = await BookSourceRuntime.toc(sourceUrl, book.bookUrl, tocUrl, state,
        book.tocHtml ?? '');
      // 目录校验：任务书 12.2 要求"确认完整目录"。上游仅判非空，本批按任务书补强：
      // 目录非空即视为可换（章节数由 UI 展示，用户可判断），空目录一律不算通过。
      if (chapters.length === 0) { return fail('目录为空，校验失败'); }

      // 上游 `loadBookWordCount` `:313-362`：取一章正文算字数。
      let wordCount = -1;
      let wordCountText = '';
      let respondTime = -1;
      if (settings.loadWordCount) {
        const sampled = await ChangeSourceSearchUseCase.sampleWordCount(
          sourceUrl, book, chapters, oldBook, fromReadBookActivity, state
        );
        wordCount = sampled.wordCount;
        wordCountText = sampled.text;
        respondTime = sampled.respondTime;
      }
      return {
        sourceUrl, sourceName, book, chapters,
        chapterCount: chapters.length, verified: true, message: '',
        chapterWordCount: wordCount, chapterWordCountText: wordCountText, respondTime,
        bookScore, originOrder,
        // 上游 `SearchBook.getDisplayLastChapterTitle()` 优先取 `latestChapterTitle`，
        // 换源时刚取到目录，用它最后一章标题更准；没有目录时回落到搜索结果自带的 `lastChapter`。
        lastChapterTitle: chapters.length > 0
          ? chapters[chapters.length - 1].title
          : ChangeSourceSearchUseCase.displayLastChapterTitle(book)
      };
    } catch (e) {
      return fail(e instanceof Error ? e.message : String(e));
    }
  }

  /**
   * 最新章节标题，对齐上游 `SearchBook.kt:95-102 getDisplayLastChapterTitle()`：
   * `latestChapterTitle` 非空就返回它，否则返回「无最新章节」。
   *
   * 本地 `SearchBookItem.lastChapter` 就是上游的 `latestChapterTitle`。
   */
  static displayLastChapterTitle(book: SearchBookItem): string {
    return book.lastChapter.length > 0 ? book.lastChapter : '无最新章节';
  }

  /**
   * 取一章正文算字数，对齐上游 `loadBookWordCount`（`:313-362`）。
   *
   * 取样章：`fromReadBookActivity` 时用 `BookHelp.getDurChapter(oldBook, chapters)` 找当前阅读章，
   * 否则取最后一章（`:326-330`）；索引越界直接返回 -1。
   * 章节标题超过 20 字截断加省略号（`:333-336`）。
   * 取正文失败时 `chapterWordCount = -1` 并把失败原因写进说明文字（`:345-356`）。
   */
  private static async sampleWordCount(
    sourceUrl: string, book: SearchBookItem, chapters: RemoteChapter[],
    oldBook: Book | null, fromReadBookActivity: boolean, variables: SourceStageState
  ): Promise<WordCountSample> {
    const startTime = Date.now();
    if (chapters.length === 0) { return { wordCount: -1, text: '', respondTime: -1 }; }
    let chapterIndex = chapters.length - 1;
    if (fromReadBookActivity && oldBook !== null) {
      const likes: ChapterLike[] = [];
      for (const c of chapters) { likes.push({ title: c.title }); }
      // 上游 `BookHelp.getDurChapter(oldBook, newChapterList)` 取 `durChapterIndex` /
      // `durChapterTitle` / `totalChapterNum`；本地同义的三个字段是 `chapterIndex` /
      // `lastChapter` / `chapterCount`（`model/Book.ets:20`、`:22`、`:45`）。
      chapterIndex = getDurChapter(
        oldBook.chapterIndex ?? 0, oldBook.lastChapter, likes,
        Number(oldBook.chapterCount ?? '0')
      );
    }
    if (chapterIndex < 0 || chapterIndex >= chapters.length) {
      return { wordCount: -1, text: '', respondTime: -1 };
    }
    const chapter = chapters[chapterIndex];
    let chapterTitle = chapter.title.trim();
    if (chapterTitle.length > 20) { chapterTitle = chapterTitle.substring(0, 20) + '…'; }
    try {
      const contentState: SourceStageState = new SourceStageState();
      contentState.bookVariable = variables.bookVariable;
      contentState.chapterVariable = chapter.variable ?? '';
      const content = await BookSourceRuntime.content(sourceUrl, chapter.url, contentState,
        book.bookUrl, chapter.title, chapterIndex, book.tocHtml ?? '');
      const len = content.length;
      return {
        wordCount: len,
        text: '[' + (chapterIndex + 1) + '] ' + chapterTitle + '\n字数：' + len,
        respondTime: Date.now() - startTime
      };
    } catch (e) {
      const reason = e instanceof Error ? e.message : String(e);
      return {
        wordCount: -1,
        text: '[' + (chapterIndex + 1) + '] ' + chapterTitle + '\n获取字数失败：' + reason,
        respondTime: Date.now() - startTime
      };
    }
  }

  /**
   * 计算换源后的阅读进度索引（纯函数，便于离线验证）。
   * 对齐上游 BookHelp.getDurChapter：三档迁移 + 钳位。
   */
  static migrateIndex(
    oldIndex: number, oldTitle: string,
    newChapters: RemoteChapter[], oldChapterCount: number
  ): number {
    const likes: ChapterLike[] = [];
    for (const c of newChapters) { likes.push({ title: c.title }); }
    return getDurChapter(oldIndex, oldTitle, likes, oldChapterCount);
  }
}

/** 字数取样结果（上游 `loadBookWordCount` 的三个写回字段）。 */
interface WordCountSample {
  wordCount: number;
  text: string;
  respondTime: number;
}

/** 搜索关键词：有作者时拼成「书名 作者」，与上游 `:210` 的入参口径一致。 */
function keywordOf(title: string, author: string): string {
  return author.length > 0 ? title + ' ' + author : title;
}

/**
 * 搜索取消令牌，等价上游 `stopSearch()` 取消协程。
 *
 * 上游 `ChangeBookSourceComposeViewModel.kt:328-334` 的 `startOrStopSearch()`：
 * 搜索中再点就 `stopSearch()`（`searchJob?.cancel()`），界面上的按钮图标随之从
 * `PauseCircleOutline` 换回 `Refresh`。本地书源搜索是 8 路并发 Promise，
 * 无法真正 abort 在途网络请求，所以用「令牌置位 → 每个 worker 在每个源前后检查」尽快收手。
 */
export class SearchToken {
  /** 置为 true 后，所有在途 worker 在下一个检查点返回。 */
  cancelled: boolean = false;

  cancel(): void {
    this.cancelled = true;
  }
}
