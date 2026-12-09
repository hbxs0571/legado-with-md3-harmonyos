/**
 * 长时任务（后台继续执行）的平台适配层（批10 S-3）。
 *
 * ## 为什么要有这一层
 * 任务书 S-3：业务文件不再直接 import `@ohos.*` 平台专属模块。本文件收口
 * `@kit.BackgroundTasksKit` 的 `backgroundTaskManager`，让 8 个服务文件
 * （`background/AudioPlayService.ets` / `BackgroundTaskHost.ets` /
 * `BookSourceCheckService.ets` / `CacheBookService.ets` / `DownloadService.ets` /
 * `HttpReadAloudService.ets`、`data/ExportBackgroundTask.ets`、
 * `readaloud/ReadAloudBackgroundTask.ets`）不再各自 import 平台包。
 *
 * ## 上游对应
 * 上游 `service/` 下 10 个 Android `Service` 用 `startForeground()` 保活；
 * 鸿蒙没有常驻 Service，等价能力是 `backgroundTaskManager.startBackgroundRunning()`。
 *
 * ## 关键约束（照抄 SDK，不自行放宽）
 * - `BackgroundMode` 由各服务自己声明：`DATA_TRANSFER` 要求持续更新进度、
 *   `AUDIO_PLAYBACK` 要求连 AVSession（`@ohos.resourceschedule.backgroundTaskManager.d.ts:1139`，
 *   API 20 起不连会弹不受控通知）。
 * - 申请失败不抛：上游 `ForegroundServiceStartNotAllowedException` 也是捕获后继续
 *   （`WebTileService.kt:69`），调用方按「前台执行」继续。
 */
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent, Want, WantAgent } from '@kit.AbilityKit';

/** 长时任务类型。透传 `backgroundTaskManager.BackgroundMode`，避免调用方 import 平台包。 */
export type PlatformBackgroundMode = backgroundTaskManager.BackgroundMode;

/**
 * 点通知回到应用用的 WantAgent。
 *
 * 单独导出这个类型是因为 `ReadAloudBackgroundTask.ets:288` 还要把它交给
 * `AVSession.setLaunchAbility()`（媒体中心控制条点进来要回到应用）——那条路径
 * 复用同一个 agent，不能让调用方自己去 `wantAgent.getWantAgent`。
 */
export type PlatformLaunchAgent = WantAgent;

/**
 * 申请长时任务。
 *
 * @param context 申请用的 Context（通常是 UIAbilityContext）。
 * @param mode 长时任务类型，由服务自己声明。
 * @param abilityName 点通知要回到的 Ability，默认 `EntryAbility`。
 * @returns 申请结果；失败时返回 `{ granted: false, message }` 而不是抛。
 */
export interface PlatformBackgroundGrant {
  granted: boolean;
  message: string;
}

/** 申请结果 + 本次用的 agent（朗读路径要把它交给 AVSession）。 */
export interface PlatformBackgroundStart {
  granted: boolean;
  message: string;
  /** 申请成功时的 agent；`launchAgent` 自己失败时为 `undefined`。 */
  agent?: PlatformLaunchAgent;
}

export class PlatformBackgroundTask {
  /** `DATA_TRANSFER = 1`（`@ohos.resourceschedule.backgroundTaskManager.d.ts:1133`）：持续网络/写盘。 */
  static readonly MODE_DATA_TRANSFER: PlatformBackgroundMode = backgroundTaskManager.BackgroundMode.DATA_TRANSFER;
  /** `AUDIO_PLAYBACK = 2`：音频播放，必须连 AVSession。 */
  static readonly MODE_AUDIO_PLAYBACK: PlatformBackgroundMode = backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK;

  /**
   * 造一个「点通知回到 EntryAbility」的 WantAgent。
   *
   * 与 `start()` 分开，是因为 `ReadAloudBackgroundTask.ets:288` 要把它交给
   * `AVSession.setLaunchAbility()`，那条路径不申请长时任务，但仍需要同一个 agent。
   */
  static async launchAgent(abilityName: string = 'EntryAbility'): Promise<PlatformLaunchAgent> {
    const want: Want = { bundleName: 'io.legado.harmony', abilityName: abilityName };
    const info: wantAgent.WantAgentInfo = {
      wants: [want],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0
    };
    return await wantAgent.getWantAgent(info);
  }

  /**
   * 申请长时任务。返回结果对象而不是抛异常 —— 失败要退化成前台执行，
   * 这是上游既有行为，不是错误。
   */
  static async start(context: Context, mode: PlatformBackgroundMode,
    abilityName: string = 'EntryAbility'): Promise<PlatformBackgroundGrant> {
    try {
      const agent = await PlatformBackgroundTask.launchAgent(abilityName);
      await backgroundTaskManager.startBackgroundRunning(context, mode, agent);
      return { granted: true, message: '' } as PlatformBackgroundGrant;
    } catch (error) {
      return { granted: false, message: PlatformBackgroundTask.errorText(error) } as PlatformBackgroundGrant;
    }
  }

  /**
   * 申请长时任务，同时返回 agent 供调用方复用。
   *
   * 朗读那条路径申请完还要 `session.setLaunchAbility(agent)`，重造一个 agent 会得到
   * 另一个 requestCode 相同的实例，系统按 want 内容去重后行为一样但多一次 IPC；
   * 这里一次拿到两个，避免重复申请。
   */
  static async startWithAgent(context: Context, mode: PlatformBackgroundMode,
    abilityName: string = 'EntryAbility'): Promise<PlatformBackgroundStart> {
    let agent: PlatformLaunchAgent | undefined = undefined;
    try {
      agent = await PlatformBackgroundTask.launchAgent(abilityName);
      await backgroundTaskManager.startBackgroundRunning(context, mode, agent);
      return { granted: true, message: '', agent: agent } as PlatformBackgroundStart;
    } catch (error) {
      return { granted: false, message: PlatformBackgroundTask.errorText(error), agent: agent } as PlatformBackgroundStart;
    }
  }

  /** 释放长时任务。失败时返回原因字符串，成功返回空串。 */
  static async stop(context: Context): Promise<string> {
    try {
      await backgroundTaskManager.stopBackgroundRunning(context);
      return '';
    } catch (error) {
      return PlatformBackgroundTask.errorText(error);
    }
  }

  private static errorText(error: Object): string {
    const typed = error as Error;
    return typed.message !== undefined && typed.message.length > 0 ? typed.message : String(error);
  }
}
