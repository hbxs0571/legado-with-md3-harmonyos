/**
 * 书源校验的后台承载。
 *
 * ## 上游对应
 * `service/BookSourceCheckService.kt`（184 行）。上游是 Android 前台 Service：
 * `BookSourceCheckService.start(context, ids, keyword)` 把 `CheckRequest(ids, keyword)`
 * 塞进 Intent 后 `startForegroundServiceCompat`，Service 里持 `PARTIAL_WAKE_LOCK`
 * 跑 `StartBookSourceCheckUseCase`，`checkGateway.state` 每次变化都刷新通知
 * 「正在校验 N/M - 源名」，跑完发完成通知（取消过则用 `book_source_check_cancelled`
 * 文案），`IntentAction.stop` 取消任务。
 *
 * ## 本地怎么落
 * 校验逻辑早在 `bookSource/BookSourceCheckCoordinator.ets`（`check`/`subscribe`/
 * `currentState`）。本类只做 Service 那一层：申请长时任务、把
 * `BookSourceCheckState` 同步到通知、跑完收尾。
 *
 * ## 为什么用 DATA_TRANSFER 而不是 TASK_KEEPING
 * 校验是持续网络 I/O，`TASK_KEEPING = 9`（`backgroundTaskManager.d.ts:1216`）只给
 * 短时任务延长用且对普通应用基本申请不到；`DATA_TRANSFER = 1` 是本地已在
 * `ExportBackgroundTask` 验证可用的模式。
 */
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { BookSourceCheckCoordinator, BookSourceCheckOptions, BookSourceCheckState } from '../bookSource/BookSourceCheckCoordinator';
import { BackgroundTaskHost, NOTIFICATION_ID_BOOK_SOURCE_CHECK } from './BackgroundTaskHost';

export class BookSourceCheckService {
  private static readonly host: BackgroundTaskHost = new BackgroundTaskHost(
    'BookSourceCheckService', backgroundTaskManager.BackgroundMode.DATA_TRANSFER,
    NOTIFICATION_ID_BOOK_SOURCE_CHECK);
  /** 通知监听器；与 `BookSourceCheckCoordinator.subscribe` 成对出现。 */
  private static listener: ((state: BookSourceCheckState) => void) | null = null;
  /** 取消过就换完成文案（上游 `showFinishedNotification` 的 `cancelledCount > 0` 分支）。 */
  private static cancelled: boolean = false;

  /** 上游 `BookSourceCheckService.isRun`。 */
  static isRun(): boolean {
    return BookSourceCheckCoordinator.currentState().isRunning;
  }

  /**
   * 开始校验（上游 `IntentAction.start`）。
   *
   * `ids` 为空时上游直接 `stopWithoutResultNotification()`；这里同样直接返回，
   * 不开长时任务、不发通知。
   */
  static async start(context: Context, sourceUrls: string[], keyword: string,
    options: BookSourceCheckOptions): Promise<void> {
    if (sourceUrls.length === 0) {
      return;
    }
    BookSourceCheckService.cancelled = false;
    await BookSourceCheckService.host.begin(context, '正在校验书源', '准备中');
    BookSourceCheckService.attach();
    try {
      await BookSourceCheckCoordinator.check(sourceUrls, keyword, options, context);
    } finally {
      // 上游在 `finally { showFinishedNotification(); releaseWakeLock(); stopSelf() }`。
      await BookSourceCheckService.finish();
    }
  }

  /** 取消（上游 `IntentAction.stop`）。已完成的源结果保留。 */
  static stop(): void {
    BookSourceCheckService.cancelled = true;
    BookSourceCheckService.finish().catch(() => {});
  }

  private static attach(): void {
    if (BookSourceCheckService.listener !== null) {
      return;
    }
    BookSourceCheckService.listener = (state: BookSourceCheckState) => {
      BookSourceCheckService.onState(state);
    };
    BookSourceCheckCoordinator.subscribe(BookSourceCheckService.listener);
  }

  private static onState(state: BookSourceCheckState): void {
    const text: string = `${state.currentSourceName || '准备中'} ${state.completed}/${state.total}`;
    BookSourceCheckService.host.update('正在校验书源', text).catch(() => {});
  }

  private static async finish(): Promise<void> {
    const listener = BookSourceCheckService.listener;
    if (listener !== null) {
      BookSourceCheckCoordinator.unsubscribe(listener);
      BookSourceCheckService.listener = null;
    }
    const state: BookSourceCheckState = BookSourceCheckCoordinator.currentState();
    const title: string = BookSourceCheckService.cancelled ? '书源校验已取消' : '书源校验完成';
    const text: string = BookSourceCheckService.cancelled
      ? `已校验 ${state.completed}/${state.total} 个源`
      : `共校验 ${state.total} 个源，完成 ${state.completed} 个`;
    // 上游 `showFinishedNotification` 保留通知但去掉 ongoing，这里同样保留内容再收尾。
    await BookSourceCheckService.host.update(title, text).catch(() => {});
    await BookSourceCheckService.host.end();
  }
}
