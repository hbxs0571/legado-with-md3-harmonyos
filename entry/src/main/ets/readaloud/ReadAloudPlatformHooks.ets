import { runningLock } from '@kit.BasicServicesKit';
import { call, observer } from '@kit.TelephonyKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 朗读会话的系统资源挂载（上游 `BaseReadAloudService` 里那几项 Android 专属开关的鸿蒙等价物）。
 *
 * 逐项对应上游：
 * - `readAloudWakeLock`（`ReadAloudSettings.kt:63`）→ 上游 Android `PowerManager.WakeLock`；
 *   鸿蒙等价物是 `@ohos.runningLock` 的 `RunningLockType.BACKGROUND`（`@ohos.runningLock.d.ts:118`，
 *   注释说明它锁的是「running」而不是屏幕点亮，与上游 PARTIAL_WAKE_LOCK 同义）。
 *   权限 `ohos.permission.RUNNING_LOCK` 在 `PermissionDefinitions.json:565` 里是
 *   `grantMode: system_grant` / `availableLevel: normal`，普通应用声明即可，无需运行时申请。
 * - `pauseReadAloudWhilePhoneCalls`（`ReadAloudSettings.kt:61`）→ 上游
 *   `BaseReadAloudService.kt:1921-1935` 用 `TelephonyManager.listen(LISTEN_CALL_STATE)`；
 *   鸿蒙等价物是 `@ohos.telephony.observer` 的 `on('callStateChange')`（`@ohos.telephony.observer.d.ts:375`）。
 *   该接口在 SDK 里**没有 `@permission` 标注**（`number` 只对系统应用可见，`state` 第三方可读），
 *   所以不需要 `GET_TELEPHONY_STATE`（那是 system_basic，普通应用拿不到）。
 * - 上游 `:1900-1910` 的注册条件是 `ignoreAudioFocus && pauseReadAloudWhilePhoneCalls` 同时为真，
 *   本模块的 `apply()` 逐字照搬这个条件。
 */
export class ReadAloudPlatformHooks {
  private static lock: runningLock.RunningLock | null = null;
  private static lockHeld: boolean = false;
  private static callListenerOn: boolean = false;
  private static pauseOnCall: () => void = (): void => {};
  private static resumeAfterCall: () => void = (): void => {};
  /** 通话期间是否由本模块暂停过朗读（用户原本就暂停的不该被自动恢复）。 */
  private static pausedByCall: boolean = false;

  /**
   * 按设置同步系统资源。可在每次朗读启动时、以及开关改动后调用。
   *
   * @param context ability context，用于申请权限与创建 RunningLock
   * @param wakeLock 上游 `readAloudWakeLock`
   * @param ignoreAudioFocus 上游 `ignoreAudioFocus`
   * @param pauseOnCall 上游 `pauseReadAloudWhilePhoneCalls`
   * @param callbacks 来电暂停/挂断恢复要做的事（由调用方接到播放器上）
   */
  static async apply(context: Context, wakeLock: boolean, ignoreAudioFocus: boolean,
    pauseOnCall: boolean, pause: () => void, resume: () => void): Promise<void> {
    ReadAloudPlatformHooks.pauseOnCall = pause;
    ReadAloudPlatformHooks.resumeAfterCall = resume;
    await ReadAloudPlatformHooks.applyWakeLock(context, wakeLock);
    // 上游 BaseReadAloudService.kt:1900-1910：两个开关同时为真才注册电话状态监听。
    ReadAloudPlatformHooks.applyCallListener(ignoreAudioFocus && pauseOnCall);
  }

  /** 朗读结束：释放唤醒锁、注销电话监听。 */
  static async release(): Promise<void> {
    await ReadAloudPlatformHooks.applyWakeLock(null, false);
    ReadAloudPlatformHooks.applyCallListener(false);
    ReadAloudPlatformHooks.pausedByCall = false;
  }

  private static async applyWakeLock(context: Context | null, enabled: boolean): Promise<void> {
    if (enabled) {
      if (ReadAloudPlatformHooks.lock === null && context !== null) {
        try {
          ReadAloudPlatformHooks.lock = await runningLock.create(
            'legado_read_aloud', runningLock.RunningLockType.BACKGROUND);
        } catch (error) {
          console.warn(`[ReadAloudHook] 创建唤醒锁失败: ${ReadAloudPlatformHooks.errorText(error as BusinessError)}`);
          return;
        }
      }
      const lock = ReadAloudPlatformHooks.lock;
      if (lock !== null && !ReadAloudPlatformHooks.lockHeld) {
        try {
          // 上游 WakeLock 是 acquire() 无超时长期持有；鸿蒙 hold() 的 timeout 传 -1 表示不超时。
          lock.hold(-1);
          ReadAloudPlatformHooks.lockHeld = true;
          console.info('[ReadAloudHook] 唤醒锁已持有');
        } catch (error) {
          console.warn(`[ReadAloudHook] 持有唤醒锁失败: ${ReadAloudPlatformHooks.errorText(error as BusinessError)}`);
        }
      }
      return;
    }
    const lock = ReadAloudPlatformHooks.lock;
    if (lock !== null && ReadAloudPlatformHooks.lockHeld) {
      try {
        lock.unhold();
        ReadAloudPlatformHooks.lockHeld = false;
        console.info('[ReadAloudHook] 唤醒锁已释放');
      } catch (error) {
        console.warn(`[ReadAloudHook] 释放唤醒锁失败: ${ReadAloudPlatformHooks.errorText(error as BusinessError)}`);
      }
    }
  }

  private static applyCallListener(enabled: boolean): void {
    if (enabled === ReadAloudPlatformHooks.callListenerOn) {
      return;
    }
    const callback = (info: observer.CallStateInfo): void => {
      // 上游 BaseReadAloudService.kt:1937-1955 的 LISTEN_CALL_STATE 分支：
      // RINGING/OFFHOOK 暂停，IDLE 时若是自己暂停的才恢复。
      if (info.state === call.CallState.CALL_STATE_RINGING
        || info.state === call.CallState.CALL_STATE_OFFHOOK) {
        if (!ReadAloudPlatformHooks.pausedByCall) {
          ReadAloudPlatformHooks.pausedByCall = true;
          console.info('[ReadAloudHook] 来电暂停朗读');
          ReadAloudPlatformHooks.pauseOnCall();
        }
      } else if (info.state === call.CallState.CALL_STATE_IDLE
        && ReadAloudPlatformHooks.pausedByCall) {
        ReadAloudPlatformHooks.pausedByCall = false;
        console.info('[ReadAloudHook] 通话结束恢复朗读');
        ReadAloudPlatformHooks.resumeAfterCall();
      }
    };
    try {
      if (enabled) {
        observer.on('callStateChange', callback);
        ReadAloudPlatformHooks.callListenerOn = true;
        console.info('[ReadAloudHook] 电话状态监听已注册');
      } else {
        observer.off('callStateChange', callback);
        ReadAloudPlatformHooks.callListenerOn = false;
        console.info('[ReadAloudHook] 电话状态监听已注销');
      }
    } catch (error) {
      console.warn(`[ReadAloudHook] 电话状态监听切换失败: ${ReadAloudPlatformHooks.errorText(error as BusinessError)}`);
    }
  }

  /**
   * 唤醒锁权限预检：`ohos.permission.RUNNING_LOCK` 是 system_grant + normal，
   * 声明在 module.json5 即可，不需要运行时弹窗；这里只在权限缺失时打一行日志便于排查。
   */
  static async checkPermissions(context: common.UIAbilityContext): Promise<boolean> {
    const permissions: Permissions[] = ['ohos.permission.RUNNING_LOCK'];
    try {
      const manager = abilityAccessCtrl.createAtManager();
      const result = await manager.checkAccessToken(
        context.applicationInfo.accessTokenId, permissions[0]);
      const granted = result === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
      if (!granted) {
        console.warn('[ReadAloudHook] 未授予 ohos.permission.RUNNING_LOCK，唤醒锁不生效');
      }
      return granted;
    } catch (error) {
      console.warn(`[ReadAloudHook] 权限检查失败: ${ReadAloudPlatformHooks.errorText(error as BusinessError)}`);
      return false;
    }
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}
