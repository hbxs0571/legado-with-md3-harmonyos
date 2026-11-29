import { avSession } from '@kit.AVSessionKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent, Want, common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ReadAloudState } from './SystemTtsPlayer';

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

/**
 * 上游 `ReadAloudOverlayWindow.kt:284-291` 的 `shouldShowExternalCapsule`：
 * 悬浮胶囊只在「开关开着 + 应用不在前台 + 有悬浮权限 + 当前播放源就是本应用」时显示。
 *
 * 本地没有跨应用悬浮窗（鸿蒙的 `window.createWindow` 只能在本应用窗口栈里画），
 * 这个纯函数保留下来是给「应用内胶囊是否显示」用的：`appVisible` 恒真时恒为假，
 * 与上游「前台不画悬浮胶囊」一致。
 */
export function shouldShowExternalCapsule(enabled: boolean, appVisible: boolean,
  permissionGranted: boolean, ownerSource: string | null, selectedSource: string | null): boolean {
  return enabled && !appVisible && permissionGranted && ownerSource === selectedSource;
}

export class ReadAloudBackgroundTask {
  private static session: avSession.AVSession | null = null;
  private static runningContext: Context | null = null;
  private static bgRunning: boolean = false;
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
  static async end(): Promise<void> {
    const context = ReadAloudBackgroundTask.runningContext;
    if (ReadAloudBackgroundTask.bgRunning && context !== null) {
      try {
        await backgroundTaskManager.stopBackgroundRunning(context);
      } catch (error) {
        console.warn(`[ReadAloud] 长时任务结束失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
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
    try {
      const request: notificationManager.NotificationRequest = {
        id: NOTIFICATION_ID,
        notificationSlotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: chapter
          }
        },
        // 常驻、不可划走（上游 setOngoing(true)）
        isOngoing: true,
        // 只响一次（上游 setOnlyAlertOnce(true)）
        isUnremovable: false,
        tapDismissed: false
      };
      await notificationManager.publish(request);
      ReadAloudBackgroundTask.notificationPublished = true;
    } catch (error) {
      console.warn(`[ReadAloud] 常驻通知发布失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
    }
  }

  /** 撤销朗读常驻通知（与 [publishNotification] 成对）。 */
  private static async cancelNotification(): Promise<void> {
    if (!ReadAloudBackgroundTask.notificationPublished) {
      return;
    }
    try {
      await notificationManager.cancel(NOTIFICATION_ID);
    } catch (error) {
      console.warn(`[ReadAloud] 常驻通知撤销失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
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
      const enabled: boolean = await notificationManager.isNotificationEnabled();
      if (enabled) {
        return;
      }
      // requestEnableNotification 要求 UIAbilityContext（要挂对话框）。
      const uiContext = context as common.UIAbilityContext;
      await notificationManager.requestEnableNotification(uiContext);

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
    const want: Want = {
      bundleName: 'io.legado.harmony',
      abilityName: 'EntryAbility'
    };
    const info: wantAgent.WantAgentInfo = {
      wants: [want],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0
    };
    const agent = await wantAgent.getWantAgent(info);
    // 让媒体中心控制条点进来回到应用（AVSession 自己的 launch ability）。
    const session = ReadAloudBackgroundTask.session;
    if (session !== null) {
      try {
        await session.setLaunchAbility(agent);
      } catch (error) {
        console.warn(`[ReadAloud] setLaunchAbility 失败: ${ReadAloudBackgroundTask.errorText(error as BusinessError)}`);
      }
    }
    await backgroundTaskManager.startBackgroundRunning(
      context, backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent);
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
