/**
 * 章节缓存下载的后台承载。
 *
 * ## 上游对应
 * `service/CacheBookService.kt`（约 700 行）。上游是 Android 前台 Service：
 * `startService<CacheBookService> { action = start; putExtra("bookUrl", ...) }` 之后
 * 由 `CacheBook` 在 Service 里串行抓章节，用户切走应用也继续，`stopSelf()` 才结束。
 * 通知栏显示「正在缓存《书名》 N/M」，`IntentAction.pause/resume/stop/remove` 分别对应
 * 暂停、继续、停止、移除任务。
 *
 * ## 本地怎么落
 * 抓取逻辑早在 `bookSource/ChapterDownloadQueue.ets`（663 行，串行主循环 + 暂停/停止/订阅）。
 * 本类只做 Service 那一层的事：申请 DATA_TRANSFER 长时任务、把队列快照同步到通知、
 * 在队列空时自动收尾。业务逻辑一行都不复制。
 *
 * ## 为什么必须是 DATA_TRANSFER
 * 缓存章节是「持续写盘」的动作，`@ohos.resourceschedule.backgroundTaskManager.d.ts:1133`
 * 的 `DATA_TRANSFER = 1` 正是给这类任务用的。它要求持续更新（`:1124` 长时间不更新会被
 * `SYSTEM_CANCEL_DATA_TRANSFER_NOT_UPDATE` 取消），所以队列每推进一章都刷新一次通知。
 */
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { ChapterDownloadQueue, DownloadSnapshot } from '../bookSource/ChapterDownloadQueue';
import { BackgroundTaskHost, NOTIFICATION_ID_CACHE_BOOK } from './BackgroundTaskHost';
import { Book } from '../model/Book';
import { BookChapter } from '../model/Book';

export class CacheBookService {
  private static readonly host: BackgroundTaskHost = new BackgroundTaskHost(
    'CacheBookService', backgroundTaskManager.BackgroundMode.DATA_TRANSFER, NOTIFICATION_ID_CACHE_BOOK);
  /** 队列订阅的取消函数；服务运行期间持有，收尾时调它。 */
  private static unsubscribe: (() => void) | null = null;
  /** 当前正在缓存的书名，用于通知文案（上游 `CacheBook.book?.name`）。 */
  private static currentBookName: string = '';

  /** 上游 `CacheBookService.isRun`。 */
  static isRun(): boolean {
    return CacheBookService.host.isRunning();
  }

  /**
   * 开始缓存（上游 `IntentAction.start`）。
   *
   * `enqueue` 本身是同步入队，真正抓取由队列自己的串行循环推进；
   * 这里负责把长时任务开起来并订阅进度。
   */
  static async start(context: Context, book: Book, chapters: BookChapter[]): Promise<void> {
    if (chapters.length === 0) {
      return;
    }
    CacheBookService.currentBookName = book.title;
    await CacheBookService.host.begin(context, '正在缓存章节', `《${book.title}》 准备中`);
    CacheBookService.attach();
    ChapterDownloadQueue.enqueue(book, chapters);
  }

  /** 停止全部缓存（上游 `IntentAction.stop`）。已下载的文件保留。 */
  static async stop(): Promise<void> {
    ChapterDownloadQueue.stop();
    await CacheBookService.end();
  }

  /** 只停一本（上游 `IntentAction.remove` 的单书语义）。 */
  static stopBook(bookUrl: string): void {
    ChapterDownloadQueue.stop(bookUrl);
  }

  /** 暂停全部（上游 `IntentAction.pause`）。 */
  static pauseAll(): void {
    ChapterDownloadQueue.pauseAll();
  }

  /** 继续（上游 `IntentAction.resume`）。 */
  static resume(): void {
    ChapterDownloadQueue.resume();
  }

  private static attach(): void {
    if (CacheBookService.unsubscribe !== null) {
      return;
    }
    CacheBookService.unsubscribe = ChapterDownloadQueue.subscribe((snapshot: DownloadSnapshot) => {
      CacheBookService.onSnapshot(snapshot);
    });
  }

  private static onSnapshot(snapshot: DownloadSnapshot): void {
    if (snapshot.total === 0) {
      // 队列空了：任务自然结束，收尾（上游 `stopSelf()`）。
      CacheBookService.end().catch(() => {});
      return;
    }
    const done: number = snapshot.done + snapshot.failed;
    const text: string = snapshot.pausedCount > 0
      ? `《${CacheBookService.currentBookName}》 已暂停 ${snapshot.pausedCount} 章`
      : `《${CacheBookService.currentBookName}》 ${done}/${snapshot.total}`;
    CacheBookService.host.update('正在缓存章节', text).catch(() => {});
    // 全部跑完也收尾，不必等下一次 enqueue。
    if (done >= snapshot.total && snapshot.running === 0) {
      CacheBookService.end().catch(() => {});
    }
  }

  private static async end(): Promise<void> {
    const unsubscribe = CacheBookService.unsubscribe;
    if (unsubscribe !== null) {
      unsubscribe();
      CacheBookService.unsubscribe = null;
    }
    CacheBookService.currentBookName = '';
    await CacheBookService.host.end();
  }
}
