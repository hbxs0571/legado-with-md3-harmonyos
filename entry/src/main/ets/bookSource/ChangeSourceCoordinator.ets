// 换源协调器（P8）：候选源搜索 + 目录校验 + 进度迁移 + 替换落库。
// 对齐上游 ChangeBookSourceUseCase / ChangeSourceSearchUseCase / BookHelp.getDurChapter：
//   ① 用书名+作者到启用源里搜候选；② 每个候选取完整目录并校验（非空中带章节数）；
//   ③ 确认替换后迁移阅读进度（三档算法见 ChangeSourceProgress）；④ 失败/取消保留原书。
import { BookSourceRepository } from '../data/BookSourceRepository';
import { BookSourceRuntime } from './BookSourceRuntime';
import { SearchBookItem, RemoteChapter, SourceStageState } from './SourceModels';
import { getDurChapter, ChapterLike } from './ChangeSourceProgress';
import { Book } from '../model/Book';
import { scopeSourceUrls } from './SearchScopeCodec';
import {
  ChangeSourceSettings, DEFAULT_CHANGE_SOURCE_SETTINGS
} from '../data/ChangeSourceSettingsRepository';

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

export class ChangeSourceCoordinator {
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
    preciseAuthor: boolean = false
  ): Promise<ChangeSourceCandidate[]> {
    // 上游 `:70`：范围决定候选源集合；范围为空时取全部启用源（`SearchScope.getBookSourceParts`）。
    const scopeUrls = scopeSourceUrls(settings.searchScope);
    const all = BookSourceRepository.getAll();
    const targetSources = all.filter((s) => {
      if (!s.enabled || s.bookSourceType !== 0) { return false; }
      if (s.bookSourceUrl.length === 0 || s.bookSourceUrl === currentSourceUrl) { return false; }
      if (scopeUrls.length > 0 && scopeUrls.indexOf(s.bookSourceUrl) < 0) { return false; }
      return true;
    });

    // 并发窗口对齐上游 `:112` 的线程数（本地取 8，与搜索页 P3 的并发口径一致）。
    const result: ChangeSourceCandidate[] = [];
    let cursor = 0;
    const worker = async (): Promise<void> => {
      while (cursor < targetSources.length) {
        const idx = cursor++;
        const src = targetSources[idx];
        const candidate = await ChangeSourceCoordinator.probeSource(
          src.bookSourceUrl, src.bookSourceName, title, author, settings, oldBook,
          fromReadBookActivity, preciseAuthor
        );
        result.push(candidate);
      }
    };
    const workers: Promise<void>[] = [];
    for (let i = 0; i < 8 && i < targetSources.length; i++) { workers.push(worker()); }
    await Promise.all(workers);
    // 上游 `:355-370` 的排序：书评分 → 源评分 → 字数三项 → 源顺序。
    // 本地没有书评分/源评分（上游存在 `SourceConfig` 里），其余三项照搬。
    result.sort((a: ChangeSourceCandidate, b: ChangeSourceCandidate) => {
      if (a.verified !== b.verified) { return a.verified ? -1 : 1; }
      if (settings.loadWordCount) {
        const aHasWord = a.chapterWordCount > 1000 ? 1 : 0;
        const bHasWord = b.chapterWordCount > 1000 ? 1 : 0;
        if (aHasWord !== bHasWord) { return bHasWord - aHasWord; }
        if (a.chapterWordCount !== b.chapterWordCount) { return b.chapterWordCount - a.chapterWordCount; }
      }
      return b.chapterCount - a.chapterCount;
    });
    return result;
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
    preciseAuthor: boolean
  ): Promise<ChangeSourceCandidate> {
    const fail = (msg: string): ChangeSourceCandidate => ({
      sourceUrl, sourceName, book: null, chapters: [], chapterCount: 0, verified: false, message: msg,
      chapterWordCount: -1, chapterWordCountText: '', respondTime: -1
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
          chapterWordCount: -1, chapterWordCountText: '', respondTime: -1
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
          chapterWordCount: -1, chapterWordCountText: '', respondTime: -1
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
        const sampled = await ChangeSourceCoordinator.sampleWordCount(
          sourceUrl, book, chapters, oldBook, fromReadBookActivity, state
        );
        wordCount = sampled.wordCount;
        wordCountText = sampled.text;
        respondTime = sampled.respondTime;
      }
      return {
        sourceUrl, sourceName, book, chapters,
        chapterCount: chapters.length, verified: true, message: '',
        chapterWordCount: wordCount, chapterWordCountText: wordCountText, respondTime
      };
    } catch (e) {
      return fail(e instanceof Error ? e.message : String(e));
    }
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
