/**
 * 朗读悬浮胶囊的窗口适配器。
 *
 * ## 上游对应
 * `service/readaloud/ReadAloudOverlayWindow.kt`（315 行）。上游注释原文：
 * 「Android 平台窗口适配器。随现有朗读或有声书前台服务创建/销毁，不另建服务或播放状态。
 * 只在本应用没有可见 Activity 且获准悬浮时挂载 WRAP_CONTENT 窗口。」
 *
 * 上游做四件事：
 * 1. 监听三条输入（朗读设置、播放状态、应用可见性）+ 悬浮权限变更，任何一条变化都重算显隐；
 * 2. 显示时 `addWindow()`：`TYPE_APPLICATION_OVERLAY` 窗口 + `ComposeView` 画 `ReadAloudCapsule`；
 * 3. 拖动松手把「完整封面的中心」写回设置（`capsuleOffsetX/Y`）；
 * 4. 折叠/展开只改窗口尺寸，保持屏幕上中心坐标不变。
 *
 * ## 本地平台边界（有 SDK 证据，不是简化）
 * 鸿蒙**没有**等价的跨应用悬浮窗给普通应用：
 * - `@ohos.window.d.ts:1905` `function createWindow(config: Configuration): Promise<Window>`，
 *   其声明注释 `@ohos.window.d.ts:1883` 写明 `@permission ohos.permission.SYSTEM_FLOAT_WINDOW [since 12]`；
 * - 该权限在 `toolchains/lib/PermissionDefinitions.json` 里 `availableLevel = system_basic`，
 *   普通应用（normal APL）拿不到，签名也拿不到；
 * - `WindowType.TYPE_FLOAT = 8`（`@ohos.window.d.ts:121`）同样只对系统应用开放。
 * 所以本类**不创建窗口**，只保留上游那套「该不该显示」的判定与位置计算，
 * 供应用内胶囊复用；真正的绘制仍在 `pages/ReaderPage.ets` 的应用内浮层里。
 *
 * ## 保留什么、不保留什么
 * - 保留：`shouldShow()` 的四项合取、`applyPosition()` 的坐标换算（走 `readaloud/CapsulePosition.ets`
 *   的纯函数，与上游 `feature/readaloud/overlay/CapsulePosition.kt` 一一对应）、
 *   `savePosition()` 的「存完整封面中心」语义、`onConfigurationChanged()` 的「尺寸变了重算位置」。
 * - 不保留：`WindowManager` 的增删视图、`ComposeView` 的 `ViewCompositionStrategy`、
 *   `AppOpsManager` 的权限监听（鸿蒙无此机制，改为订阅 `AppVisibility`）。
 */
import { AppVisibility } from '../lib/AppVisibility';
import { AppLog } from '../lib/AppLog';
import { ReadAloudSettingsSnapshot } from '../data/repository/ReadAloudSettingsRepository';
import { PlaybackCapsuleState } from '../domain/model/PlaybackCapsuleState';
import { PlaybackCapsuleSource } from '../domain/model/PlaybackCapsuleState';
import { capsulePresentationOffsetX, capsuleWindowY } from '../readaloud/CapsulePosition';

/**
 * 上游 `ReadAloudOverlayWindow.kt:284-291` 的同名纯函数：
 * 悬浮胶囊只在「开关开着 + 应用不在前台 + 有悬浮权限 + 当前播放源就是本应用」时显示。
 *
 * 本地没有悬浮权限这一项（拿不到就是拿不到，见文件头），传 `permissionGranted = false`
 * 时函数恒为假——这正是本地应有的结果，不是把判断短路掉。
 */
export function shouldShowExternalCapsule(enabled: boolean, appVisible: boolean,
  permissionGranted: boolean, ownerSource: PlaybackCapsuleSource | undefined,
  selectedSource: PlaybackCapsuleSource | undefined): boolean {
  return enabled && !appVisible && permissionGranted && ownerSource === selectedSource;
}

/** 窗口位置（像素），上游 `WindowManager.LayoutParams` 的 x / y。 */
export interface CapsuleWindowPosition {
  x: number;
  y: number;
}

export class ReadAloudOverlayWindow {
  private readonly ownerSource: PlaybackCapsuleSource;
  private settings: ReadAloudSettingsSnapshot;
  private playerState: PlaybackCapsuleState;
  /** 上游 `windowOffsetX/Y`：完整封面的中心偏移（dp），来自设置。 */
  private windowOffsetX: number;
  private windowOffsetY: number;
  /** 上游 `windowExpansion`：0 = 折叠（迷你封面），1 = 展开。 */
  private windowExpansion: number = 1;
  private closed: boolean = false;
  private disposers: Array<() => void> = [];

  constructor(settings: ReadAloudSettingsSnapshot, playerState: PlaybackCapsuleState,
    ownerSource: PlaybackCapsuleSource = PlaybackCapsuleSource.ReadAloud) {
    this.settings = settings;
    this.playerState = playerState;
    this.ownerSource = ownerSource;
    this.windowOffsetX = settings.capsuleOffsetX;
    this.windowOffsetY = settings.capsuleOffsetY;
  }

  /**
   * 上游 `init` 里的三条 collect + `startWatchingMode`。本地改成一个订阅：
   * `AppVisibility` 的值变化会回调过来，调用方把新的设置与播放状态一并喂进 `update()`。
   */
  start(onVisibilityChanged: (visible: boolean) => void): void {
    if (this.closed) {
      return;
    }
    this.disposers.push(AppVisibility.observe(onVisibilityChanged));
  }

  /** 上游 `settingsGateway.settings.collect { settings = updated; refreshVisibility() }` 的等价入口。 */
  updateSettings(settings: ReadAloudSettingsSnapshot): void {
    this.settings = settings;
    this.windowOffsetX = settings.capsuleOffsetX;
    this.windowOffsetY = settings.capsuleOffsetY;
  }

  /** 上游 `player.state.collect { playerState = it; refreshVisibility() }` 的等价入口。 */
  updatePlayerState(state: PlaybackCapsuleState): void {
    this.playerState = state;
  }

  /** 上游 `shouldShow()`。`permissionGranted` 由调用方传入——本地恒为 false。 */
  shouldShow(permissionGranted: boolean): boolean {
    if (this.closed) {
      return false;
    }
    return shouldShowExternalCapsule(this.settings.showReadAloudCapsule, AppVisibility.isVisible(),
      permissionGranted, this.ownerSource, this.playerState.source);
  }

  /**
   * 上游 `applyPosition(updateWindow = true)`：把 dp 偏移换算成像素坐标。
   *
   * `screenWidthPx` / `density` / `footprintWidthPx` / `heightPx` 由调用方给出——
   * 上游从 `service.resources.displayMetrics` 与 `windowManager.maximumWindowMetrics` 取，
   * 本地这两者在页面里，不在这个类里。
   */
  applyPosition(screenWidthPx: number, density: number, footprintWidthPx: number,
    heightPx: number): CapsuleWindowPosition {
    const screenWidthDp: number = density > 0 ? screenWidthPx / density : 0;
    const footprintWidthDp: number = density > 0 ? footprintWidthPx / density : 0;
    const offsetXDp: number = capsulePresentationOffsetX(this.windowOffsetX, screenWidthDp,
      footprintWidthDp, this.windowExpansion);
    const offsetYDp: number = capsuleWindowY(this.windowOffsetY, density, heightPx);
    return {
      x: Math.round(offsetXDp * density),
      y: offsetYDp
    };
  }

  /** 上游 `moveWindow(xDp, yDp, expansion)`：拖动与折叠都走这里，只改三个字段。 */
  moveWindow(offsetXDp: number, offsetYDp: number, expansion: number): void {
    this.windowOffsetX = offsetXDp;
    this.windowOffsetY = offsetYDp;
    this.windowExpansion = expansion;
  }

  /**
   * 上游 `savePosition(x, y)` 的落点：把「完整封面的中心」交出去。
   *
   * 上游注释原文：「保存完整封面的中心，不能用半封面窗口的中心反推，否则切回应用会跳位。」
   * 本地不在这个类里直接写偏好（偏好写入要 `Context`，而本类刻意不持 `Context`），
   * 由调用方把这两个值交给 `ReadAloudSettingsRepository.save`。
   */
  positionToSave(): CapsuleWindowPosition {
    return { x: this.windowOffsetX, y: this.windowOffsetY };
  }

  /** 上游 `onConfigurationChanged() = removeWindow(); refreshVisibility()`：本地只需重算位置。 */
  onConfigurationChanged(): void {
    // 位置是相对屏幕底部中央的偏移（上游 `CapsulePosition.kt` 头注释），
    // 尺寸变化后由调用方重新调 `applyPosition` 即可，这里没有窗口要移除。
  }

  /** 上游 `close()`：取消订阅、置关闭位。 */
  close(): void {
    this.closed = true;
    const snapshot: Array<() => void> = this.disposers.slice();
    this.disposers = [];
    for (let index = 0; index < snapshot.length; index++) {
      const dispose = snapshot[index];
      if (dispose === undefined) {
        continue;
      }
      try {
        dispose();
      } catch (error) {
        AppLog.put('关闭朗读悬浮窗失败', error);
      }
    }
  }
}
