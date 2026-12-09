// 阅读时按设置预下载相邻章节（对齐上游 `ReadBook.preDownload()`，`ReadBook.kt:1929-1960`）。
//
// 为什么单独一个模块而不是塞进 ChapterDownloadQueue：队列的职责是「跑任务」，
// 而预下载的职责是「按当前位置决定要不要给队列喂哪几章」。两者生命周期也不同——
// 队列跨书常驻，预下载跟着阅读位置走，换章/退页就要换一批。放一起会让
// 「停止下载」和「取消预下载」两个动作互相干扰。
//
// 与上游的机制差异（诚实口径）：
// ① 上游用协程 `preDownloadTask?.cancel()` 取消上一轮，本地没有协程，
//    改用自增代号 `generation`：每轮开头取一个号，循环每步都核对代号，
//    不是当前代就退出。效果等价于「旧任务在下一个检查点自然结束」。
// ② 上游两个 `launch` 分别跑向前/向后，用 `Semaphore(2)` 限并发。
//    本地 `ChapterDownloadQueue` 本身就是串行队列（并发恒 1），天然不超过 2，
//    所以这里只负责按节奏入队，不另做并发控制。
// ③ 上游 `delay(1000)` 在每章 `download` 之前，作用是给站点留出间隔。
//    本地照抄：每章入队前等 1000ms。
//
// 跳过判据（与上游逐条对应）：
// - `downloadedChapters.contains(i)` → 队列 `prefetch` 内部判 `isChapterCached`，已缓存不入队；
// - `downloadFailChapters[i] >= 3` → `ChapterDownloadQueue.failCountOf(...) >= 3` 跳过；
// - `addLoading(index)` 去重 → 队列 `prefetch` 内部判 `tasks.has(key)`。
import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../model/Book';
import { AppLog } from '../lib/AppLog';
import { CacheSettingsRepository, CacheSettings } from '../data/repository/CacheSettingsRepository';
import { BookRepository } from '../data/repository/BookRepository';
import { RefreshTocUseCase } from '../domain/usecase/RefreshTocUseCase';
import { ChapterDownloadQueue } from './ChapterDownloadQueue';
import { appContainer } from '../di/AppContainer';

/** 上游 `ReadBook.kt:1938` / `:1950`：同一章失败三次后预下载不再碰它。 */
const MAX_FAIL_COUNT: number = 3;
/** 上游 `ReadBook.kt:1553`：每章 `download` 前 `delay(1000)`，给站点留间隔。 */
const CHAPTER_INTERVAL_MS: number = 1000;

export class ChapterPreDownload {
  /** 当前轮次代号；每轮 `schedule` 递增，旧轮在下一个检查点自行退出。 */
  private static generation: number = 0;

  /** 取消当前预下载轮次（对齐上游 `cancelPreDownloadTask()`，`ReadBook.kt:1962-1968`）。 */
  static cancel(): void {
    ChapterPreDownload.generation += 1;
  }

  /**
   * 按当前阅读位置重新排一轮预下载。对齐上游 `ReadBook.preDownload()`：
   * 本地书直接返回；两个方向都为 0 也直接返回；否则取消旧轮、起新一轮。
   *
   * `chapters` 传 `undefined` 时自己查一遍目录（上游逐章 `bookChapterDao.getChapter`，
   * 本地查一次整表更省，语义等价）。
   */
  static schedule(context: Context, book: Book, chapterIndex: number, chapters?: BookChapter[]): void {
    // 上游 `if (book?.isLocal == true) return`：本地书没有「下载」这回事。
    if (book.isLocal === true) {
      return;
    }
    const settings: CacheSettings = appContainer().cacheSettings.get();
    // 本地字段方向：`preloadBehind` = 上游 `preDownloadNum`（向后/当前章之后），
    // `preloadAhead` = 上游 `preDownloadNumPrev`（向前/当前章之前）。
    const backward: number = Math.max(0, Math.floor(settings.preloadBehind));
    const forward: number = Math.max(0, Math.floor(settings.preloadAhead));
    if (backward <= 0 && forward <= 0) {
      ChapterPreDownload.cancel();
      return;
    }
    ChapterPreDownload.generation += 1;
    const generation: number = ChapterPreDownload.generation;
    ChapterPreDownload.run(generation, context, book, chapterIndex, forward, backward, chapters)
      .catch((error: Error) => {
        AppLog.put(`[PreDownload] 预下载失败: ${error.message}`);
      });
  }

  private static async run(generation: number, context: Context, book: Book, chapterIndex: number,
    forward: number, backward: number, chapters?: BookChapter[]): Promise<void> {
    let rows: BookChapter[] = chapters ?? [];
    if (rows.length === 0) {
      // 上游 `downloadIndex` 逐章 `appDb.bookChapterDao.getChapter(book.bookUrl, index) ?: return`，
      // 那是查库不是查内存。本地一次查整表再按下标取，语义等价（都是「按 index 取到那一章」），
      // 但省掉了每章一次查询；`cachedChapters` 只读内存缓存，目录没进内存时会是空的，
      // 不能拿它当唯一来源。
      rows = await appContainer().book.getChapterList(context, book.contentPath ?? '');
    }
    if (rows.length === 0) {
      // 目录查不到：上游逐章 `getChapter(...) ?: return`，拿不到就整轮结束，不猜章节。
      return;
    }
    const chapterSize: number = rows.length;
    // 向后：当前章之后的 backward 章（上游 `for (i in durChapterIndex + 1..maxChapterIndex)`，
    // 其中 `maxChapterIndex = min(durChapterIndex + backward, chapterSize)` —— 注意是
    // `chapterSize` 而不是 `chapterSize - 1`，越界那一章交给下面的 `downloadIndex` 判据处理）。
    if (backward > 0) {
      const maxIndex: number = Math.min(chapterIndex + backward, chapterSize);
      for (let index = chapterIndex + 1; index <= maxIndex; index++) {
        if (!ChapterPreDownload.step(generation)) {
          return;
        }
        // 上游 `if (index > chapterSize - 1) { upToc(); return }`：走到目录末尾就刷新目录。
        // 注意那个 `return` 在 `downloadIndex` 内部（`ReadBook.kt:1543-1544`），只结束这一章的处理，
        // 外面的 for 循环与并列的向前那段 `launch` 都还在跑；本地是串行实现，若在这里 return
        // 会把向前那段一起吞掉（实测：第 3 章、forward=2/backward=10 时向前两章一个都没入队），
        // 所以只能 `continue`——越界那一章不下载，循环自然结束。
        if (index > chapterSize - 1) {
          ChapterPreDownload.refreshToc(context, book);
          continue;
        }
        await ChapterPreDownload.feed(book, rows, index);
      }
    }
    // 向前：当前章之前的 forward 章（上游 `for (i in durChapterIndex - 1 downTo minChapterIndex)`，
    // 其中 `minChapterIndex = maxOf(durChapterIndex - forward, 0)`）。
    if (forward > 0) {
      const minIndex: number = Math.max(chapterIndex - forward, 0);
      for (let index = chapterIndex - 1; index >= minIndex; index--) {
        if (!ChapterPreDownload.step(generation)) {
          return;
        }
        await ChapterPreDownload.feed(book, rows, index);
      }
    }
  }

  /** 把一章喂给下载队列；跳过失败三次以上的章。 */
  private static async feed(book: Book, rows: BookChapter[], index: number): Promise<void> {
    if (index < 0 || index >= rows.length) {
      return;
    }
    const bookUrl: string = book.contentPath ?? book.androidOriginalPath ?? '';
    if (ChapterDownloadQueue.failCountOf(bookUrl, index) >= MAX_FAIL_COUNT) {
      return;
    }
    // 上游 `delay(1000)` 在 `download` 之前；本地入队后立刻返回，所以这里就是入队节奏。
    await ChapterPreDownload.sleep(CHAPTER_INTERVAL_MS);
    ChapterDownloadQueue.prefetch(book, rows[index]);
  }

  /** 每步核对代号：不是当前代就说明被新一轮或 cancel 顶掉了，退出。 */
  private static step(generation: number): boolean {
    return generation === ChapterPreDownload.generation;
  }

  /**
   * 走到目录末尾时刷新目录（对齐上游 `upToc()`，`ReadBook.kt:1814-1833`）。
   *
   * 上游三道门全在 `upToc()` 自己身上：`!book.canUpdate` 返回、距上次检查不足
   * 10 分钟返回、取目录后只在「章数变多」时才重写章节表。本地 `RefreshTocUseCase`
   * 的 `needsCheck` 与 `execute` 把这三道门都实现了（非本地书 + 允许更新 + 10 分钟），
   * 所以这里直接调它，不再另写一遍判定。
   *
   * 不等待结果：上游 `upToc()` 也是发出去就不管（`.onSuccess(IO) { ... }`），
   * 刷新完由 `BookRepository` 的章节缓存与书架状态各自更新。
   */
  private static refreshToc(context: Context, book: Book): void {
    if (!RefreshTocUseCase.needsCheck(book)) {
      return;
    }
    const bookUrl: string = book.contentPath ?? '';
    if (bookUrl.length === 0) {
      return;
    }
    RefreshTocUseCase.execute(context, bookUrl).then(() => {
      AppLog.put(`[PreDownload] 目录已刷新 bookUrl=${bookUrl}`);
    }).catch((error: Error) => {
      // 上游 `onFailure` 只打 updateError 位（由 use case 自己做），这里只记日志。
      AppLog.put(`[PreDownload] 目录刷新失败: ${error.message}`);
    });
  }

  private static sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(resolve, ms);
    });
  }
}
