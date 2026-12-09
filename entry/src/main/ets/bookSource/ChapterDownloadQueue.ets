// 章节下载队列（批2 前置，:455 :457 :459 :466 :145 :439 :441 :442 :443 :445 :446）。
//
// 为什么放 bookSource/ 不放 data/：它只依赖 OnlineBookProvider（接口在 data/，实现是本目录的
// OnlineBookService）与 model/Book，与提供器同层；放 data/ 会形成 data ← bookSource 的反向依赖。
//
// 职责边界（任务书批2 明确的三条，别越界）：
// 1. 只负责「驱动」与「记账」：取正文、落缓存都在 OnlineBookService.getContent 里完成，
//    队列**不再写一次缓存**，否则双写。
// 2. 串行执行，并发恒为 1。上游有 concurrentRate 概念，本地书源还没接并发控制，
//    真并发只会打爆对方站点，本批不做。
// 3. 失败不重试：标 failed 继续下一章（重试是另一件事）。
//
// 关于「停止后不再写缓存」的真实保证（诚实口径）：队列在每次开始新章节前判停止；
// 被停掉的队列不会再取下一章。正在抓取的那一章已经发出请求，本批无法做请求级取消
//（上游靠协程 cancel，本地 rcp 请求没有取消通道），它落盘取决于停止请求是否早于开抓 ——
// 停止早于开抓时以 allowCache=false 调用，provider 会跳过第 ③ 步写盘。

import { Book, BookChapter } from '../model/Book';
import { ImageSaveProgress, OnlineBookProvider } from '../data/model/OnlineBookProvider';
import { EventBus } from '../help/event/EventBusChannel';
import { UP_DOWNLOAD, UP_DOWNLOAD_STATE } from '../constant/EventBus';

export type DownloadState = 'idle' | 'queued' | 'running' | 'paused' | 'done' | 'failed';

/**
 * 章节下载的阶段，对齐上游 `CacheChapterProgressPhase`（CacheDownloadModels.kt:51-54）。
 *
 * 第十一表 F-5/F-6：上游一章的下载分两步——先抓正文（CONTENT），再抓正文里的图片（IMAGES），
 * 缓存页的章节行据此显示「下载正文」→「正文已下载」/「下载图片」→「图片 N/M」四档文案。
 */
export type ChapterDownloadPhase = 'content' | 'images';

/**
 * 单章下载进度，对齐上游 `CacheChapterProgress`（CacheDownloadModels.kt:56-63）。
 * `fraction` 就是上游那个派生属性的本地写法：total 为 0 时按 0 算。
 */
export interface ChapterProgress {
  phase: ChapterDownloadPhase;
  completed: number;
  total: number;
}

export interface DownloadTask {
  bookUrl: string;
  chapterIndex: number;
  state: DownloadState;
  error?: string;
  /** 当前阶段，对齐上游 `chapterProgress[chapterIndex].phase`。 */
  phase: ChapterDownloadPhase;
  /** 当前阶段已完成数。 */
  progressCompleted: number;
  /** 当前阶段总数；正文阶段恒为 1（上游 `reportContentDownloadProgress` 就是 `completed=0, total=1`）。 */
  progressTotal: number;
  /**
   * 这一章累计失败次数，对齐上游 `ReadBook.downloadFailChapters`（`ReadBook.kt:199`）。
   *
   * 上游用它做预下载的跳过判据：`if ((downloadFailChapters[i] ?: 0) >= 3) continue`
   * （`ReadBook.kt:1938` / `:1950`），即同一章失败三次后预下载不再碰它。
   * 计数放在任务对象上而不是另建一张表：任务在 `tasks` 里跨多次入队存活，
   * 天然承担上游那张 Map 的生命周期；成功时清零（对齐 `CacheBookModel.kt:833`
   * 的 `downloadFailChapters.remove`），失败时 +1（`:838-839` / `:844-845`）。
   */
  failCount: number;
}

export interface DownloadSnapshot {
  total: number;
  done: number;
  running: number;
  failed: number;
  paused: boolean;
  /** 排队中（还没开抓）的章数，对齐上游 `waitingCount`。 */
  waiting: number;
  /** 已暂停（可恢复）的章数，对齐上游 `pausedCount`。 */
  pausedCount: number;
  /** 失败待重试的章号，对齐上游 `errorIndices`。 */
  errorIndices: number[];
  /**
   * 正在下载的章节的阶段进度，键是 `bookUrl#chapterIndex`，对齐上游 `chapterProgress: Map<Int, CacheChapterProgress>`。
   * 只有 state 为 running 的章会有条目——上游 `chapterProgressUi` 也是先判 `isDownloading` 再看 progress。
   */
  chapterProgress: Map<string, ChapterProgress>;
}

type DownloadListener = (snapshot: DownloadSnapshot) => void;

/** 任务键：bookUrl + '#' + index，避免不同书的同名章号撞在一起。 */
function taskKey(bookUrl: string, chapterIndex: number): string {
  return `${bookUrl}#${chapterIndex}`;
}

export class ChapterDownloadQueue {
  private static provider: OnlineBookProvider | undefined = undefined;
  /** 待跑任务，先进先出；单本与多本混排，顺序即入队顺序。 */
  private static pending: DownloadTask[] = [];
  /** 状态表：键 taskKey，值是每次入队/开跑时新建的 DownloadTask（界面读它）。 */
  private static tasks: Map<string, DownloadTask> = new Map<string, DownloadTask>();
  /** 入队时记下 Book 与 BookChapter，出队跑的时候要传给提供器。 */
  private static books: Map<string, Book> = new Map<string, Book>();
  private static chapters: Map<string, BookChapter> = new Map<string, BookChapter>();
  private static listeners: DownloadListener[] = [];
  /** 已暂停的书（bookUrl 集合）。暂停的任务留在 pending 里等着，回来接着跑。 */
  private static pausedBooks: Set<string> = new Set<string>();
  /** 被停止的书；空串表示没停（全局停止时清空 pending，靠这个集合挡住「同一 tick 内又入队」）。 */
  private static stoppedBooks: Set<string> = new Set<string>();
  /** 用户显式点过下载的书键，按点击先后；排序第一级用它（I-2）。 */
  private static downloadOrder: string[] = [];
  /**
   * 全局暂停标记（对齐上游 `CacheBook.hasPausedDownloads`，A-2）。
   *
   * 上游 `BookCacheManageViewModel.kt:444-452` 用它做计数折叠：全局暂停时，
   * 一本书的 waitingCount / downloadingCount 一律归零、全部计入 pausedCount，
   * 这样书卡上显示的是「暂停 N」而不是「下载中 N · 等待 M」。
   * 本地 `pauseAll()` 设 true，`resume()` / 任何一次 `enqueue` 设 false。
   */
  private static globalPaused: boolean = false;
  private static looping: boolean = false;

  /** 安装提供器。EntryAbility.onCreate 里与 BookRepository.installOnlineProvider 用同一个实例。 */
  static install(provider: OnlineBookProvider): void {
    ChapterDownloadQueue.provider = provider;
  }

  /**
   * 入队一批章节。已缓存的不入队（「下载全部」只下没下过的），
   * 已在队里的不重复入队（同章点两次不会跑两遍）。
   */
  static enqueue(book: Book, chapters: BookChapter[]): void {
    const provider = ChapterDownloadQueue.provider;
    if (provider === undefined) {
      return;
    }
    const bookUrl = ChapterDownloadQueue.bookKey(book);
    if (bookUrl.length === 0) {
      return;
    }
    // 重新入队即视为「这本书要跑」，把先前的停止/暂停标记摘掉。
    ChapterDownloadQueue.stoppedBooks.delete(bookUrl);
    ChapterDownloadQueue.pausedBooks.delete(bookUrl);
    // 有章被显式入队 = 用户重新开始下载，全局暂停标记要清掉（否则计数一直归到 paused）。
    ChapterDownloadQueue.globalPaused = false;
    ChapterDownloadQueue.rememberDownloadOrder(bookUrl);
    let added = 0;
    for (let index = 0; index < chapters.length; index++) {
      const chapter = chapters[index];
      const key = taskKey(bookUrl, chapter.index);
      const existing = ChapterDownloadQueue.tasks.get(key);
      if (existing !== undefined) {
        // 之前停过或失败过的章：重新入队要把它们放回待跑队列，否则「停止后接着下」永远醒不过来。
        if (existing.state === 'paused' || existing.state === 'failed') {
          existing.state = 'queued';
          existing.error = undefined;
          ChapterDownloadQueue.books.set(bookUrl, book);
          ChapterDownloadQueue.chapters.set(key, chapter);
          ChapterDownloadQueue.pending.push(existing);
          added++;
        }
        continue;
      }
      if (provider.isChapterCached(book, chapter)) {
        // 已经下过：直接记 done，让界面一进来就显示对勾，而不是「未下载」。
        const cached: DownloadTask = {
          bookUrl: bookUrl, chapterIndex: chapter.index, state: 'done',
          phase: 'content', progressCompleted: 1, progressTotal: 1, failCount: 0
        };
        ChapterDownloadQueue.tasks.set(key, cached);
        continue;
      }
      const task: DownloadTask = {
        bookUrl: bookUrl, chapterIndex: chapter.index, state: 'queued',
        phase: 'content', progressCompleted: 0, progressTotal: 1, failCount: 0
      };
      ChapterDownloadQueue.tasks.set(key, task);
      ChapterDownloadQueue.books.set(bookUrl, book);
      ChapterDownloadQueue.chapters.set(key, chapter);
      ChapterDownloadQueue.pending.push(task);
      added++;
    }
    ChapterDownloadQueue.publish();
    if (added > 0) {
      ChapterDownloadQueue.run();
    }
  }

  /** 暂停一本书（任务留在队列里，resume 或再次 enqueue 能接着跑）。 */
  static pause(bookUrl: string): void {
    ChapterDownloadQueue.pausedBooks.add(bookUrl);
    const tasks = ChapterDownloadQueue.tasks;
    tasks.forEach((task: DownloadTask) => {
      if (task.bookUrl === bookUrl && task.state === 'queued') {
        task.state = 'paused';
      }
    });
    ChapterDownloadQueue.publish();
  }

  /**
   * 暂停单章（对齐上游 `CacheBook.pauseChapter`，G-11 / F-7）。
   *
   * 与整本 `pause` 的区别：只把这一章标 paused 并移出待跑队列，其余章照跑。
   * 返回是否真的暂停了（章不在队里 / 已跑完 / 已在跑 都返回 false，与上游「没什么可暂停的」一致）。
   */
  static pauseChapter(bookUrl: string, chapterIndex: number): boolean {
    const key = taskKey(bookUrl, chapterIndex);
    const task = ChapterDownloadQueue.tasks.get(key);
    if (task === undefined) {
      return false;
    }
    // 正在抓的那一章没有请求级取消通道（见文件头诚实口径），不谎报「已暂停」。
    if (task.state !== 'queued') {
      return false;
    }
    task.state = 'paused';
    ChapterDownloadQueue.pending = ChapterDownloadQueue.pending.filter((item: DownloadTask) => item !== task);
    ChapterDownloadQueue.publish();
    return true;
  }

  /**
   * 解冻单章（对齐上游 `CacheBook.resumeChapter`，G-10 / F-8）。
   *
   * 上游语义：返回 true 表示「本来就有暂停的章、这次只是解冻」，调用方因此不再重复入队。
   * 本地同构：把这本书里所有 paused 的章放回待跑队列并返回 true；没有暂停章返回 false。
   */
  static resumeChapter(bookUrl: string, chapterIndex: number): boolean {
    const key = taskKey(bookUrl, chapterIndex);
    const task = ChapterDownloadQueue.tasks.get(key);
    if (task === undefined || task.state !== 'paused') {
      return false;
    }
    task.state = 'queued';
    ChapterDownloadQueue.pausedBooks.delete(bookUrl);
    ChapterDownloadQueue.stoppedBooks.delete(bookUrl);
    ChapterDownloadQueue.pending.push(task);
    ChapterDownloadQueue.publish();
    ChapterDownloadQueue.run();
    return true;
  }

  /**
   * 解冻一本书（对齐上游 `CacheBook.resumeBook`，G-8）。
   *
   * 返回 true 表示「这本书本来有暂停的章、这次只做解冻」；调用方据此跳过重新入队。
   */
  static resumeBook(bookUrl: string): boolean {
    let resumed = 0;
    ChapterDownloadQueue.tasks.forEach((task: DownloadTask) => {
      if (task.bookUrl !== bookUrl || task.state !== 'paused') {
        return;
      }
      task.state = 'queued';
      ChapterDownloadQueue.pending.push(task);
      resumed++;
    });
    if (resumed === 0) {
      return false;
    }
    ChapterDownloadQueue.pausedBooks.delete(bookUrl);
    ChapterDownloadQueue.stoppedBooks.delete(bookUrl);
    ChapterDownloadQueue.publish();
    ChapterDownloadQueue.run();
    return true;
  }

  /**
   * 解冻全部（对齐上游 `CacheBook.resume`，G-6）。
   *
   * 返回 true 表示「这次只做解冻、不用再入队」；全局暂停标记也一并清掉。
   */
  static resume(): boolean {
    let resumed = 0;
    ChapterDownloadQueue.tasks.forEach((task: DownloadTask) => {
      if (task.state !== 'paused') {
        return;
      }
      task.state = 'queued';
      ChapterDownloadQueue.pending.push(task);
      resumed++;
    });
    ChapterDownloadQueue.pausedBooks.clear();
    ChapterDownloadQueue.stoppedBooks.clear();
    // 解冻全部 = 全局暂停结束（A-2）。
    ChapterDownloadQueue.globalPaused = false;
    if (resumed === 0) {
      return false;
    }
    ChapterDownloadQueue.publish();
    ChapterDownloadQueue.run();
    return true;
  }

  /**
   * 全局暂停（对齐上游 `CacheBook.pause(context)`，G-7）。
   *
   * 与 `stop()` 的区别：`stop()` 清任务不可恢复，`pause()` 只标暂停、回来还能续。
   * 上游 StopAllDownloads 调的正是 pause，所以缓存页 FAB 的停止按钮应走这里。
   */
  static pauseAll(): void {
    ChapterDownloadQueue.tasks.forEach((task: DownloadTask) => {
      if (task.state === 'queued') {
        task.state = 'paused';
        ChapterDownloadQueue.pausedBooks.add(task.bookUrl);
      }
    });
    ChapterDownloadQueue.pending = [];
    // A-2：上游 `CacheBook.pause(context)` 之后 `hasPausedDownloads` 为真，
    // 书卡的 waiting/downloading 计数归零、全部计入 paused。
    ChapterDownloadQueue.globalPaused = true;
    ChapterDownloadQueue.publish();
  }

  /**
   * 全局暂停标记（对齐上游 `CacheBook.hasPausedDownloads`，A-2）。
   *
   * 页面用它把「全局暂停中」的书的 waitingCount / downloadingCount 折进 pausedCount，
   * 否则暂停后书卡仍显示「下载中 N · 等待 M」，与上游不一致。
   */
  static hasPausedDownloads(): boolean {
    return ChapterDownloadQueue.globalPaused;
  }

  /**
   * 停止下载（不删已下载的缓存文件），等价于「不再往下跑」而不是丢弃进度。
   * 传 bookUrl 只停那一本，不传停全部。
   */
  static stop(bookUrl?: string): void {
    const target = bookUrl === undefined ? '' : bookUrl;
    if (target.length === 0) {
      ChapterDownloadQueue.pending = [];
      ChapterDownloadQueue.tasks.clear();
      ChapterDownloadQueue.chapters.clear();
      ChapterDownloadQueue.books.clear();
      ChapterDownloadQueue.pausedBooks.clear();
      ChapterDownloadQueue.stoppedBooks.clear();
      ChapterDownloadQueue.publish();
      return;
    }
    // 单书停止：保留任务表，把还没开抓的章标成「已暂停」，界面因此显示已暂停、
    // 再点一次「下载」能接着下；正在抓的那一章按 allowCache=false 落不了盘。
    ChapterDownloadQueue.pending = ChapterDownloadQueue.pending.filter((task: DownloadTask) => {
      if (task.bookUrl !== target) {
        return true;
      }
      task.state = 'paused';
      return false;
    });
    ChapterDownloadQueue.stoppedBooks.add(target);
    ChapterDownloadQueue.pausedBooks.add(target);
    ChapterDownloadQueue.publish();
  }

  /** 订阅快照变化，返回取消订阅函数；页面 aboutToDisappear 必须调它。 */
  static subscribe(listener: DownloadListener): () => void {
    ChapterDownloadQueue.listeners.push(listener);
    listener(ChapterDownloadQueue.snapshot(''));
    return () => {
      ChapterDownloadQueue.listeners = ChapterDownloadQueue.listeners.filter((item: DownloadListener) => item !== listener);
    };
  }

  /** 某本书的进度快照；传空串是全书汇总。 */
  static snapshot(bookUrl: string): DownloadSnapshot {
    const target = bookUrl;
    let total = 0;
    let done = 0;
    let running = 0;
    let failed = 0;
    let waiting = 0;
    let pausedCount = 0;
    const errorIndices: number[] = [];
    const chapterProgress: Map<string, ChapterProgress> = new Map<string, ChapterProgress>();
    ChapterDownloadQueue.tasks.forEach((task: DownloadTask) => {
      if (target.length > 0 && task.bookUrl !== target) {
        return;
      }
      total++;
      if (task.state === 'done') {
        done++;
      } else if (task.state === 'running') {
        running++;
        // 第十一表 F-5：只有正在跑的章才有阶段进度，形状对齐上游 chapterProgress。
        chapterProgress.set(taskKey(task.bookUrl, task.chapterIndex), {
          phase: task.phase,
          completed: task.progressCompleted,
          total: task.progressTotal
        });
      } else if (task.state === 'failed') {
        failed++;
        errorIndices.push(task.chapterIndex);
      } else if (task.state === 'queued') {
        waiting++;
      } else if (task.state === 'paused') {
        pausedCount++;
      }
    });
    return {
      total: total,
      done: done,
      running: running,
      failed: failed,
      paused: target.length > 0 ? ChapterDownloadQueue.pausedBooks.has(target) : false,
      waiting: waiting,
      pausedCount: pausedCount,
      errorIndices: errorIndices,
      chapterProgress: chapterProgress
    };
  }

  /** 单章状态（章节行图标、缓存页六档都用它，不许各页自己另建一份）。 */
  static chapterState(bookUrl: string, chapterIndex: number): DownloadState {
    const task = ChapterDownloadQueue.tasks.get(taskKey(bookUrl, chapterIndex));
    return task === undefined ? 'idle' : task.state;
  }

  /**
   * 单章阶段进度，对齐上游 `chapterProgress[chapterIndex]`。
   * 只有正在跑的章有值（与 `snapshot().chapterProgress` 同一口径），其余返回 undefined。
   */
  static chapterProgressOf(bookUrl: string, chapterIndex: number): ChapterProgress | undefined {
    const task = ChapterDownloadQueue.tasks.get(taskKey(bookUrl, chapterIndex));
    if (task === undefined || task.state !== 'running') {
      return undefined;
    }
    return { phase: task.phase, completed: task.progressCompleted, total: task.progressTotal };
  }

  /** 该书是否还有排队/在跑的任务（书架卡片「下载中」状态用）。 */
  static isBookDownloading(bookUrl: string): boolean {
    const snapshot = ChapterDownloadQueue.snapshot(bookUrl);
    if (snapshot.paused) {
      return false;
    }
    return snapshot.running > 0 || snapshot.done + snapshot.failed < snapshot.total;
  }

  /** 队列长度（排着 + 在跑），界面上要显示「等待下载 N」时用它。 */
  static pendingCount(): number {
    return ChapterDownloadQueue.pending.length;
  }

  /**
   * 用户显式点过下载的书的顺序（对齐上游 `CacheBook.explicitDownloadOrder()`，I-2）。
   *
   * 上游 `BookCacheListSort.kt:11-15` 用这份顺序做排序第一级：用户主动点过的书排在前面，
   * 且按点击先后。本地在每次 `enqueue` 时把书键记进来（重复点不改变已有位置），
   * 排序时同样用 index 做键。
   */
  static explicitDownloadOrder(): string[] {
    return ChapterDownloadQueue.downloadOrder.slice(0);
  }

  /** 记录一次「用户显式下载这本书」，已在表里则保持原位置（FIFO 语义）。 */
  private static rememberDownloadOrder(bookUrl: string): void {
    if (bookUrl.length === 0) {
      return;
    }
    if (ChapterDownloadQueue.downloadOrder.indexOf(bookUrl) >= 0) {
      return;
    }
    ChapterDownloadQueue.downloadOrder.push(bookUrl);
  }

  /**
   * 单章累计失败次数，对齐上游 `ReadBook.downloadFailChapters[index]`。
   * 预下载用它做跳过判据（三次即放弃），没有任务时按 0 计。
   */
  static failCountOf(bookUrl: string, chapterIndex: number): number {
    const task = ChapterDownloadQueue.tasks.get(taskKey(bookUrl, chapterIndex));
    return task === undefined ? 0 : task.failCount;
  }

  /**
   * 预下载单章入队（对齐上游 `ReadBook.downloadIndex` 走的 `download(scope = downloadScope, ...)`）。
   *
   * 与 `enqueue` 的两点区别，都是上游的既有语义：
   * ① 不摘 `stoppedBooks` / `pausedBooks` / `globalPaused`——用户主动停掉的书不会因为
   *    预下载而自己复活（上游 `downloadIndex` 直接调 `download(...)`，不经过
   *    `CacheBookModel.enqueue`，所以没有复活效果）；
   * ② 已缓存或已在队里的章直接返回 false，不重复入队（对齐 `BookHelp.hasContent` 判据与
   *    `addLoading` 的去重）。
   *
   * 失败过的章**要允许重试**：上游 `addLoading` 只判 `loadingChapters`（在途），失败的章下一次
   * 预下载还会再试，直到 `downloadFailChapters[i] >= 3` 才被跳过（`ReadBook.kt:1938`/`:1950`）。
   * 所以这里遇到 `state === 'failed'` 的任务要复活它并保留 `failCount`，否则「失败三次才放弃」
   * 会退化成「失败一次就放弃」。
   *
   * 返回是否真的新入队。
   */
  static prefetch(book: Book, chapter: BookChapter): boolean {
    const provider = ChapterDownloadQueue.provider;
    if (provider === undefined) {
      return false;
    }
    const bookUrl = ChapterDownloadQueue.bookKey(book);
    if (bookUrl.length === 0) {
      return false;
    }
    const key = taskKey(bookUrl, chapter.index);
    const existing = ChapterDownloadQueue.tasks.get(key);
    if (existing !== undefined) {
      if (existing.state !== 'failed') {
        return false;
      }
      // 复活失败过的章：保留 failCount（上游 `downloadFailChapters` 只在成功时移除）。
      existing.state = 'queued';
      existing.error = undefined;
      existing.phase = 'content';
      existing.progressCompleted = 0;
      existing.progressTotal = 1;
      ChapterDownloadQueue.books.set(bookUrl, book);
      ChapterDownloadQueue.chapters.set(key, chapter);
      ChapterDownloadQueue.pending.push(existing);
      ChapterDownloadQueue.publish();
      ChapterDownloadQueue.run();
      return true;
    }
    const task: DownloadTask = {
      bookUrl: bookUrl, chapterIndex: chapter.index,
      state: provider.isChapterCached(book, chapter) ? 'done' : 'queued',
      phase: 'content', progressCompleted: 0, progressTotal: 1, failCount: 0
    };
    ChapterDownloadQueue.tasks.set(key, task);
    if (task.state === 'done') {
      return false;
    }
    ChapterDownloadQueue.books.set(bookUrl, book);
    ChapterDownloadQueue.chapters.set(key, chapter);
    ChapterDownloadQueue.pending.push(task);
    ChapterDownloadQueue.publish();
    ChapterDownloadQueue.run();
    return true;
  }

  /** 清空所有记账（换账号/测试用，不删磁盘缓存）。 */
  static reset(): void {
    ChapterDownloadQueue.pending = [];
    ChapterDownloadQueue.tasks.clear();
    ChapterDownloadQueue.books.clear();
    ChapterDownloadQueue.chapters.clear();
    ChapterDownloadQueue.pausedBooks.clear();
    ChapterDownloadQueue.stoppedBooks.clear();
    ChapterDownloadQueue.downloadOrder = [];
    ChapterDownloadQueue.publish();
  }

  /** 串行主循环：一次取一个任务跑，跑完再取下一个。 */
  private static run(): void {
    if (ChapterDownloadQueue.looping) {
      return;
    }
    ChapterDownloadQueue.looping = true;
    ChapterDownloadQueue.step();
  }

  private static step(): void {
    const provider = ChapterDownloadQueue.provider;
    if (provider === undefined) {
      ChapterDownloadQueue.looping = false;
      return;
    }
    const task = ChapterDownloadQueue.takeNextRunnable();
    if (task === undefined) {
      ChapterDownloadQueue.looping = false;
      ChapterDownloadQueue.publish();
      return;
    }
    const key = taskKey(task.bookUrl, task.chapterIndex);
    const book = ChapterDownloadQueue.books.get(task.bookUrl);
    const chapter = ChapterDownloadQueue.chapters.get(key);
    if (book === undefined || chapter === undefined) {
      ChapterDownloadQueue.tasks.delete(key);
      ChapterDownloadQueue.chapters.delete(key);
      ChapterDownloadQueue.step();
      return;
    }
    task.state = 'running';
    // 第十一表 F-5：正文阶段，对齐上游 reportContentDownloadProgress 的 completed=0/total=1。
    task.phase = 'content';
    task.progressCompleted = 0;
    task.progressTotal = 1;
    ChapterDownloadQueue.publish();
    // 停止请求早于开抓时不允许落盘（见文件头的诚实口径）。
    const allowCache = !ChapterDownloadQueue.stoppedBooks.has(task.bookUrl);
    provider.getContent(book, chapter, allowCache).then((content: string) => {
      // 正文抓完：completed=1/total=1，上游 chapterProgressUi 在 CONTENT 阶段判 completed>=total 显示「正文已下载」。
      task.phase = 'content';
      task.progressCompleted = 1;
      task.progressTotal = 1;
      // 成功即清零，对齐上游 `CacheBookModel.kt:833` 的 `downloadFailChapters.remove(chapter.index)`。
      task.failCount = 0;
      ChapterDownloadQueue.publish();
      if (!allowCache) {
        // 已被停止：不再继续抓图片，与「停止后不再写缓存」同一条口径。
        task.state = 'done';
        ChapterDownloadQueue.publish();
        ChapterDownloadQueue.step();
        return;
      }
      // 第十一表 F-5/F-6：第二阶段抓正文里的图片，对齐上游 CacheBookModel 的
      // reportImageDownloadProgress（CacheBookModel.kt:712-726）——总数由 provider 在第一次回调里给出。
      task.phase = 'images';
      task.progressCompleted = 0;
      task.progressTotal = 0;
      ChapterDownloadQueue.publish();
      provider.ensureChapterImages(book, chapter, content, (progress: ImageSaveProgress) => {
        task.progressCompleted = progress.completed;
        task.progressTotal = progress.total;
        ChapterDownloadQueue.publish();
      }).then(() => {
        task.state = 'done';
        ChapterDownloadQueue.publish();
        ChapterDownloadQueue.step();
      }).catch((error: Error) => {
        // 图片抓失败不推翻正文：正文已经落盘，标 done 更接近上游「图片失败只记 failures」。
        // 但本地没有单独的图片失败计数，保守起见仍标 failed，让用户能重跑这一章。
        // 失败计数 +1，对齐上游 `CacheBookModel.kt:838-839`（图片阶段失败也计入
        // `downloadFailChapters`，预下载据此在三次后跳过该章）。
        task.state = 'failed';
        task.error = error.message;
        task.failCount += 1;
        ChapterDownloadQueue.publish();
        ChapterDownloadQueue.step();
      });
    }).catch((error: Error) => {
      // 失败不重试，标 failed 继续下一章。失败计数 +1，对齐上游 `CacheBookModel.kt:844-845`。
      task.state = 'failed';
      task.error = error.message;
      task.failCount += 1;
      ChapterDownloadQueue.publish();
      ChapterDownloadQueue.step();
    });
  }

  /** 取下一个可跑的任务：跳过被暂停的书；被停止的书任务已被清掉。 */
  private static takeNextRunnable(): DownloadTask | undefined {
    const pending = ChapterDownloadQueue.pending;
    for (let index = 0; index < pending.length; index++) {
      const task = pending[index];
      if (ChapterDownloadQueue.pausedBooks.has(task.bookUrl)) {
        continue;
      }
      pending.splice(index, 1);
      return task;
    }
    return undefined;
  }

  private static publish(): void {
    const listeners = ChapterDownloadQueue.listeners;
    const snapshot: DownloadSnapshot = ChapterDownloadQueue.snapshot('');
    for (let index = 0; index < listeners.length; index++) {
      try {
        listeners[index](snapshot);
      } catch (_) {
      }
    }
    // 上游 `CacheBookService.kt` 每次队列变化都 `postEvent(EventBus.UP_DOWNLOAD_STATE, ...)`
    // （下载状态）与 `postEvent(EventBus.UP_DOWNLOAD, ...)`（进度）。本地队列是同一份状态源，
    // 在这里一并广播，供非订阅 `subscribe()` 的界面（如书架卡片的角标）取用。
    EventBus.post(UP_DOWNLOAD_STATE, snapshot);
    EventBus.post(UP_DOWNLOAD, snapshot);
  }

  /** 队列里用的书键：与 BookRepository 的 bookUrl 口径一致。 */
  private static bookKey(book: Book): string {
    const url = book.contentPath ?? '';
    if (url.length > 0) {
      return url;
    }
    return book.androidOriginalPath ?? '';
  }
}