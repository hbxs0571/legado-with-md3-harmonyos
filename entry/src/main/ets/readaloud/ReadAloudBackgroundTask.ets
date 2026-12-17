import { avSession } from '@kit.AVSessionKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { PlatformBackgroundTask, PlatformBackgroundStart } from '../platform/BackgroundTask';
import { PlatformNotification, PlatformNotificationText } from '../platform/Notification';
import { ReadAloudState } from './SystemTtsPlayer';
import { EventBus } from '../help/event/EventBusChannel';
import { ALOUD_STATE } from '../constant/EventBus';

/** 朗读常驻通知的固定 id（更新同一条而不是堆叠）。 */
const NOTIFICATION_ID: number = 9001;

/**
 * 批7：朗读后台长时任务 + AVSession。
 *
 * 为什么两件事必须一起做：基线 targetSdk 20，@ohos.resourceschedule.backgroundTaskManager.d.ts
 * :1139 明确——API20 起 AUDIO_PLAYBACK 长时任务若未连接 AVSession，会弹一条不受控的系统通知；
 * 连接 AVSession 后通知由 AVSession 发送（带播放控制条）。所以 begin() 先把 AVSession 激活，
 * 再申请长时任务。
 *
 * 平台边界（如实记录，见任务书 7.5）：
 * - 系统 TTS 的 speak 不暴露音频焦点控制，上游 ignoreAudioFocus 开关本地不实现、也不做假焦点。
 * - 上游 keepReadAloudOnExit 字段本地偏好仓库本就没有；鸿蒙没有「退出应用后仍保留功能」的对应位，
 *   行为是「回桌面长时任务继续、从最近任务划掉则结束」，差异写进注释，不发明字段。
 * - AVSession 的 seek 不接：朗读是段落级，没有时间轴 seek 语义。
 */
export interface ReadAloudControlHandlers {
  onPlay: () => void;
  onPause: () => void;
  onNext: () => void;
  onPrevious: () => void;
  onStop: () => void;
  /**
   * 输出设备断开（拔耳机 / 断蓝牙）时回调，上游 `BaseReadAloudService.kt:292-299` 的
   * `ACTION_AUDIO_BECOMING_NOISY` 广播就是干这个：一旦声音要改从外放出，立刻暂停，
   * 避免在公共场合突然放声。
   */
  onAudioBecomingNoisy: () => void;
}

export class ReadAloudBackgroundTask {
  private static session: avSession.AVSession | null = null;
  private static runningContext: Context | null = null;
  private static bgRunning: boolean = false;
  /** 收尾进行中的 Promise：重入时复用，避免 stopBackgroundRunning/撤销通知被并发调用两次。 */
  private static ending: Promise<void> | null = null;
  /** 朗读常驻通知是否已发布（用于 [cancelNotification] 的幂等判断）。 */
  private static notificationPublished: boolean = false;
  private static handlers: ReadAloudControlHandlers | null = null;

  /** Index 注册控制回调（AVSession 控制条上的按键接到播放器/面板逻辑）。 */
  static setControlHandlers(handlers: ReadAloudControlHandlers): void {
    ReadAloudBackgroundTask.handlers = handlers;
  }

  /** 开始朗读：先激活 AVSession，再申请 AUDIO_PLAYBACK 长时任务。 */
  static async begin(context: Context): Promise<void> {
    ReadAloudBackgroundTask.runningContext = context;
    await ReadAloudBackgroundTask.ensureNotificationPermission(context);
    try {
      await ReadAloudBackgroundTask.ensureSession(context);
    } catch (error) {
      const be = error as BusinessError;
      console.warn(`[ReadAloud] AVSession 激活失败: ${ReadAloudBackgroundTask.errorText(be)}`);
    }
    try {
      await ReadAloudBackgroundTask.startBackground(context);
    } catch (error) {
      const be = error as BusinessError;
      console.warn(`[ReadAloud] 长时任务申请失败: ${ReadAloudBackgroundTask.errorText(be)}`);
    }
  }

  /** 停止朗读：结束长时任务并销毁 AVSession（通知条随之消失）。 */
  static end(): Promise<void> {
    // 停止会同时来自 stop() 触发的 onStateChange(IDLE) 和调用方显式收尾；
    // 两路并发进入会让长时任务被 stop 两次（第二次报 9800005）、通知被撤销两次。
    if (ReadAloudBackgroundTask.ending !== null) {
      return ReadAloudBackgroundTask.ending;
    }
    const run = ReadAloudBackgroundTask.endInternal();
    ReadAloudBackgroundTask.ending = run;
    void run.finally((): void => {
      if (ReadAloudBackgroundTask.ending === run) {
        ReadAloudBackgroundTask.ending = null;
      }
    });
    return run;
  }

  private static async endInternal(): Promise<void> {
    const context = ReadAloudBackgroundTask.runningContext;
    if (ReadAloudBackgroundTask.bgRunning && context !== null) {
      const message = await PlatformBackgroundTask.stop(context);
      if (message.length > 0) {
        console.warn(`[ReadAloud] 长时任务结束失败: ${message}`);
      }
      ReadAloudBackgroundTask.bgRunning = false;
    }
    const session = ReadAloudBackgroundTask.session;
    if (session !== null) {
      try {
        await session.destroy();
      } catch (error) {
        console.warn(`[ReadAloud] AVSession 销毁失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
      }
      ReadAloudBackgroundTask.session = null;
    }
    await ReadAloudBackgroundTask.cancelNotification();
    ReadAloudBackgroundTask.runningContext = null;
  }

  /** 播放状态同步到 AVSession 控制条：播放/暂停/停止。 */
  static async updateState(state: ReadAloudState): Promise<void> {
    // 上游 `BaseReadAloudService.kt:385/743/766` 三处 `postEvent(EventBus.ALOUD_STATE, Status.*)`：
    // 停止/播放/暂停各发一次。本地 AVSession 是唯一的「播放状态」出口，在这里一并广播，
    // 供胶囊、播放页等不直接持有播放器的界面取用。
    EventBus.post(ALOUD_STATE, state);
    const session = ReadAloudBackgroundTask.session;
    if (session === null) {
      return;
    }
    let playback: avSession.PlaybackState = avSession.PlaybackState.PLAYBACK_STATE_STOP;
    if (state === ReadAloudState.PLAYING) {
      playback = avSession.PlaybackState.PLAYBACK_STATE_PLAY;
    } else if (state === ReadAloudState.PAUSED) {
      playback = avSession.PlaybackState.PLAYBACK_STATE_PAUSE;
    }
    const playbackState: avSession.AVPlaybackState = { state: playback };
    try {
      await session.setAVPlaybackState(playbackState);
    } catch (error) {
      console.warn(`[ReadAloud] AVSession 状态同步失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
    }
  }

  /**
   * 发布朗读常驻通知（通知栏条）。
   *
   * 长时任务的 `bgmode` 通知在 HarmonyOS 上不进通知栏（实测只有 `SYS_UI` 的
   * `HaReportBase` 上报记录，`A01a01/NC` 无任何投递日志），因此通知栏那一条必须
   * 应用自己发。上游同样如此：`BaseReadAloudService.kt:1695-1760 createForegroundNotification()`
   * 用 `NotificationCompat` 发一条 `setOngoing(true)` 的媒体通知，标题=书名
   * （`setContentTitle(bookSession.book?.name)`）、正文=章节名（`setContentText(chapterTitle)`）、
   * 三个动作 = 上一章/暂停/下一章。这里按同一语义发一条常驻通知，`id` 固定以便更新。
   */
  private static async publishNotification(title: string, chapter: string): Promise<void> {
    const item: PlatformNotificationText = {
      id: NOTIFICATION_ID,
      title: title,
      text: chapter,
      // 常驻、不可划走（上游 setOngoing(true)）
      ongoing: true,
      // 只响一次（上游 setOnlyAlertOnce(true)）—— 朗读通知用社交通信槽位，与后台任务通知分开。
      slotType: PlatformNotification.SLOT_SOCIAL
    };
    const message = await PlatformNotification.publish(item);
    if (message.length > 0) {
      console.warn(`[ReadAloud] 常驻通知发布失败: ${message}`);
      return;
    }
    ReadAloudBackgroundTask.notificationPublished = true;
  }

  /** 撤销朗读常驻通知（与 [publishNotification] 成对）。 */
  private static async cancelNotification(): Promise<void> {
    if (!ReadAloudBackgroundTask.notificationPublished) {
      return;
    }
    const message = await PlatformNotification.cancel(NOTIFICATION_ID);
    if (message.length > 0) {
      console.warn(`[ReadAloud] 常驻通知撤销失败: ${message}`);
    }
    ReadAloudBackgroundTask.notificationPublished = false;
  }

  /** 元数据：书名放 title、章节名放 artist，并设媒体中心队列项（控制条卡片靠它显示文字）。 */
  static async updateMeta(title: string, chapter: string): Promise<void> {
    const session = ReadAloudBackgroundTask.session;
    if (session === null) {
      return;
    }
    const metadata: avSession.AVMetadata = {
      assetId: 'legado_readaloud',
      title: title,
      artist: chapter
    };
    try {
      await session.setAVMetadata(metadata);
      // 媒体中心/通知栏控制条卡片需要 queueItem 的 description 才显示书名与章节名。
      // 不填 mediaImage：任务书 7.4③ 明确封面上传不在本批范围。
      const description: avSession.AVMediaDescription = {
        assetId: 'legado_readaloud',
        title: title,
        subtitle: chapter
      };
      const queueItem: avSession.AVQueueItem = { itemId: 1, description: description };
      await session.setAVQueueItems([queueItem]);
      await session.setAVQueueTitle(title);
    } catch (error) {
      console.warn(`[ReadAloud] AVSession 元数据同步失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
    }
    // 通知栏那一条必须应用自己发（长时任务的 bgmode 通知不进通知栏，见 publishNotification 注释）。
    // 与上游一致：标题=书名、正文=章节名，换章时原地更新同一条。
    await ReadAloudBackgroundTask.publishNotification(title, chapter);
  }

  /** 一个 ability 只能创建一个 AVSession；已存在则复用，销毁后置 null 由本方法重建。 */
  /**
   * 通知开关授权。
   *
   * 长时任务（AUDIO_PLAYBACK）的常驻通知条是系统按 bundle 发的，但平台默认把新装应用的
   * 通知开关关着 —— `bm dump -n io.legado.harmony` 实测 `allowEnableNotification: false`，
   * 此时系统通知栏一律丢弃，用户看到的就是「后台在念但没有任何通知」。
   *
   * 上游同样要过这一关：`BaseService.kt:109-115 checkPermission()` 用
   * `PermissionsCompat` 请求 `POST_NOTIFICATIONS`（Android 13 起默认拒绝），
   * 并配 `R.string.notification_permission_rationale` 说明。
   * 本地对应 `notificationManager.requestEnableNotification`，只在未授权时弹一次。
   */
  private static async ensureNotificationPermission(context: Context): Promise<void> {
    try {
      const enabled: boolean = await PlatformNotification.isEnabled();
      if (enabled) {
        return;
      }
      // requestEnableNotification 要求 UIAbilityContext（要挂对话框）。
      const uiContext = context as common.UIAbilityContext;
      const message = await PlatformNotification.requestEnable(uiContext);
      if (message.length > 0) {
        console.warn(`[ReadAloud] 通知授权请求失败: ${message}`);
      }
    } catch (error) {
      const be = error as BusinessError;
      console.warn(`[ReadAloud] 通知授权请求失败: ${ReadAloudBackgroundTask.errorText(be)}`);
    }
  }

  private static async ensureSession(context: Context): Promise<void> {
    if (ReadAloudBackgroundTask.session !== null) {
      return;
    }
    const session = await avSession.createAVSession(context, 'legado_readaloud', 'audio');
    session.on('play', (): void => { ReadAloudBackgroundTask.dispatch('play'); });
    session.on('pause', (): void => { ReadAloudBackgroundTask.dispatch('pause'); });
    session.on('stop', (): void => { ReadAloudBackgroundTask.dispatch('stop'); });
    session.on('playNext', (): void => { ReadAloudBackgroundTask.dispatch('next'); });
    session.on('playPrevious', (): void => { ReadAloudBackgroundTask.dispatch('previous'); });
    // 耳机拔出 / 蓝牙断开：上游靠 ACTION_AUDIO_BECOMING_NOISY 广播暂停朗读，
    // 鸿蒙没有这个广播，但 AVSession 的 outputDeviceChange 会在输出设备断开时
    // 给出 STATE_DISCONNECTED，语义等价（声音不再进耳机就暂停）。
    session.on('outputDeviceChange', (state: avSession.ConnectionState,
      _device: avSession.OutputDeviceInfo): void => {
      if (state === avSession.ConnectionState.STATE_DISCONNECTED) {
        ReadAloudBackgroundTask.dispatch('noisy');
      }
    });
    // seek 不接：朗读是段落级进度，没有秒级时间轴语义（任务书 7.4②）。
    await session.activate();
    ReadAloudBackgroundTask.session = session;
    console.info('[ReadAloud] AVSession activated');
  }

  private static dispatch(action: 'play' | 'pause' | 'stop' | 'next' | 'previous' | 'noisy'): void {
    console.info(`[ReadAloud] AVSession control ${action}`);
    const handlers = ReadAloudBackgroundTask.handlers;
    if (handlers === null) {
      return;
    }
    if (action === 'play') { handlers.onPlay(); }
    else if (action === 'pause') { handlers.onPause(); }
    else if (action === 'stop') { handlers.onStop(); }
    else if (action === 'next') { handlers.onNext(); }
    else if (action === 'noisy') { handlers.onAudioBecomingNoisy(); }
    else { handlers.onPrevious(); }
  }

  /** 造 wantAgent（点通知回到应用），再申请 AUDIO_PLAYBACK 长时任务。 */
  private static async startBackground(context: Context): Promise<void> {
    // 幂等：续章路径会再走一次 begin()，长时任务已经在跑就不再申请
    // （同一 ability 重复 startBackgroundRunning 会返回错误码，且没有必要）。
    if (ReadAloudBackgroundTask.bgRunning) {
      return;
    }
    const started: PlatformBackgroundStart =
      await PlatformBackgroundTask.startWithAgent(context, PlatformBackgroundTask.MODE_AUDIO_PLAYBACK);
    // 让媒体中心控制条点进来回到应用（AVSession 自己的 launch ability）。
    // 与长时任务共用同一个 agent：重造一个只是多一次 IPC，系统按 want 内容去重后行为一样。
    const session = ReadAloudBackgroundTask.session;
    const agent = started.agent;
    if (session !== null && agent !== undefined) {
      try {
        await session.setLaunchAbility(agent);
      } catch (error) {
        console.warn(`[ReadAloud] setLaunchAbility 失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
      }
    }
    if (!started.granted) {
      // 申请失败按原逻辑抛出，由 begin() 的 catch 记一条 warn 并继续朗读（前台执行）。
      throw new Error(started.message);
    }
    ReadAloudBackgroundTask.bgRunning = true;
    console.info('[ReadAloud] 长时任务 AUDIO_PLAYBACK 已开启');
  }

  /** 长时任务是否在跑：退出阅读页要判断朗读能否留在后台（`keepReadAloudOnExit`）。 */
  static isRunning(): boolean {
    return ReadAloudBackgroundTask.bgRunning;
  }


  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}
