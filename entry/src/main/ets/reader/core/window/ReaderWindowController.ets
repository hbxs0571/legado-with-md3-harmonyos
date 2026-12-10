/**
 * 阅读页窗口控制：屏幕方向、屏幕常亮、系统栏、状态栏图标、窗口亮度。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。上游对应
 * `ReadBookController.kt` 的窗口属性段（`screenBrightness` / `BRIGHTNESS_OVERRIDE_NONE` /
 * `requestedOrientation` / `KEEP_SCREEN_ON`），以及 `base/BaseActivity.kt:167` 的
 * `isAppearanceLightStatusBars`。
 *
 * 搬迁纪律：方法体逐字照抄，只在 class 内新增访问器把 `this.xxx` 桥接到 host 的 get/set 对，
 * 因此页面侧的方法体一行未改。
 */

import { Context } from '@kit.AbilityKit';
import { settings } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { UIContext } from '@kit.ArkUI';

/** 窗口控制所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderWindowHost {
  // ---- 只读状态（页面 @Prop / @State 的 get/set 桥）----
  getScreenOrientation(): string;
  getKeepLight(): string;
  getDarkStatusIcon(): boolean;
  getHideStatusBar(): boolean;
  getHideNavigationBar(): boolean;
  getReadBrightness(): number;
  getBrightnessAuto(): boolean;
  getControlsVisible(): boolean;
  getReaderWindowActive(): boolean;
  setReaderWindowActive(next: boolean): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
}

/**
 * 窗口控制逻辑。构造时接管宿主引用，其余方法体与页面原实现逐字一致。
 */
export class ReaderWindowController {
  private host: ReaderWindowHost;

  // 请求序号：每次发起窗口调用前自增，回来时比对，丢弃过期结果。
  private keepLightRequestId: number = 0;
  private readerOrientationRequestId: number = 0;
  private readerSystemBarRequestId: number = 0;
  private readerStatusBarIconRequestId: number = 0;
  private readerBrightnessRequestId: number = 0;
  // 屏幕常亮定时器句柄；-1 表示没有待触发的定时器。
  private keepLightTimer: number = -1;
  // 进入阅读页前的窗口方向，用于退出时还原。
  private originalReaderOrientation: window.Orientation = window.Orientation.UNSPECIFIED;
  private originalReaderOrientationCaptured: boolean = false;

  constructor(host: ReaderWindowHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get screenOrientation(): string {
    return this.host.getScreenOrientation();
  }

  get keepLight(): string {
    return this.host.getKeepLight();
  }

  get darkStatusIcon(): boolean {
    return this.host.getDarkStatusIcon();
  }

  get hideStatusBar(): boolean {
    return this.host.getHideStatusBar();
  }

  get hideNavigationBar(): boolean {
    return this.host.getHideNavigationBar();
  }

  get readBrightness(): number {
    return this.host.getReadBrightness();
  }

  get brightnessAuto(): boolean {
    return this.host.getBrightnessAuto();
  }

  get controlsVisible(): boolean {
    return this.host.getControlsVisible();
  }

  get readerWindowActive(): boolean {
    return this.host.getReaderWindowActive();
  }

  set readerWindowActive(next: boolean) {
    this.host.setReaderWindowActive(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  onScreenOrientationChanged(): void {
    this.applyReaderOrientation(this.screenOrientation);
  }

  onKeepLightChanged(): void {
    if (this.readerWindowActive) { this.applyKeepLight(); }
  }

  clearKeepLight(): void {
    if (this.keepLightTimer >= 0) {
      clearTimeout(this.keepLightTimer);
      this.keepLightTimer = -1;
    }
    const requestId = ++this.keepLightRequestId;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId === this.keepLightRequestId) { targetWindow.setWindowKeepScreenOn(false).catch(() => {}); }
    }).catch(() => {});
  }

  renewKeepLightTimeout(): void {
    if (this.readerWindowActive) { this.applyKeepLight(); }
  }

  applyKeepLight(): void {
    if (this.keepLightTimer >= 0) {
      clearTimeout(this.keepLightTimer);
      this.keepLightTimer = -1;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const seconds = Number.parseInt(this.keepLight, 10);
    let systemTimeout = 60000;
    try {
      systemTimeout = Number.parseInt(settings.getValueSync(context, settings.display.SCREEN_OFF_TIMEOUT, '60000'), 10);
    } catch (error) { console.error(`[ReaderPage] 读取系统息屏超时失败: ${error}`); }
    const shouldKeepOn = this.readerWindowActive && (seconds < 0 || (seconds > 0 &&
      seconds * 1000 > (Number.isFinite(systemTimeout) ? systemTimeout : 60000)));
    const requestId = ++this.keepLightRequestId;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId === this.keepLightRequestId) { targetWindow.setWindowKeepScreenOn(shouldKeepOn).catch(() => {}); }
    }).catch(() => {});
    if (shouldKeepOn && seconds > 0) {
      this.keepLightTimer = setTimeout(() => this.clearKeepLight(), seconds * 1000);
    }
  }

  applyReaderOrientation(value: string, captureOriginal: boolean = false): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerOrientationRequestId;
    let orientation: window.Orientation = window.Orientation.UNSPECIFIED;
    if (value === '1') { orientation = window.Orientation.PORTRAIT; }
    else if (value === '2') { orientation = window.Orientation.LANDSCAPE; }
    else if (value === '3') { orientation = window.Orientation.AUTO_ROTATION; }
    else if (value === '4') { orientation = window.Orientation.PORTRAIT_INVERTED; }
    else if (value === '5') { orientation = window.Orientation.LANDSCAPE_INVERTED; }
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerOrientationRequestId) { return; }
      if (captureOriginal && !this.originalReaderOrientationCaptured) {
        this.originalReaderOrientation = targetWindow.getPreferredOrientation();
        this.originalReaderOrientationCaptured = true;
      }
      targetWindow.setPreferredOrientation(orientation).catch(() => {});
    }).catch(() => {});
  }

  restoreReaderOrientation(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerOrientationRequestId;
    const orientation = this.originalReaderOrientationCaptured
      ? this.originalReaderOrientation : window.Orientation.UNSPECIFIED;
    this.originalReaderOrientationCaptured = false;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerOrientationRequestId) { return; }
      targetWindow.setPreferredOrientation(orientation).catch(() => {});
    }).catch(() => {});
  }

  syncReaderSystemBars(forceVisible: boolean = false): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerSystemBarRequestId;
    const showStatusBar = forceVisible || this.controlsVisible || !this.hideStatusBar;
    const showNavigationBar = forceVisible || this.controlsVisible || !this.hideNavigationBar;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerSystemBarRequestId) { return; }
      Promise.all([
        targetWindow.setSpecificSystemBarEnabled('status', showStatusBar, false),
        targetWindow.setSpecificSystemBarEnabled('navigation', showNavigationBar, false),
        targetWindow.setSpecificSystemBarEnabled('navigationIndicator', showNavigationBar, false)
      ]).catch(() => {});
    }).catch(() => {});
  }

  /**
   * 按 `darkStatusIcon` 调系统状态栏图标色。
   * 上游是 `WindowCompat.getInsetsController(...).isAppearanceLightStatusBars = !isDarkTheme`
   * （`base/BaseActivity.kt:167`）；HOS 侧对应 `setWindowSystemBarProperties` 的 `statusBarContentColor`。
   * 深浅用 `#E5FFFFFF` / `#E5000000`，与 EntryAbility 里的默认值同一口径。
   */
  applyReaderStatusBarIcon(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerStatusBarIconRequestId;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerStatusBarIconRequestId) { return; }
      targetWindow.setWindowSystemBarProperties({
        statusBarContentColor: this.darkStatusIcon ? '#E5000000' : '#E5FFFFFF'
      }).catch(() => {});
    }).catch(() => {});
  }

  /** 退出阅读页时把状态栏图标恢复成应用默认（EntryAbility 里设的浅色）。 */
  restoreReaderStatusBarIcon(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerStatusBarIconRequestId;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerStatusBarIconRequestId) { return; }
      targetWindow.setWindowSystemBarProperties({ statusBarContentColor: '#E5FFFFFF' }).catch(() => {});
    }).catch(() => {});
  }

  onDarkStatusIconChanged(): void {
    if (this.readerWindowActive) { this.applyReaderStatusBarIcon(); }
  }

  /**
   * 按 `readBrightness` 设窗口亮度。
   * 上游是 `window.attributes.screenBrightness = readBrightness / 100f`
   * （`ReadBookController.kt:3179-3187`，`brightnessAuto` 为真时用 `BRIGHTNESS_OVERRIDE_NONE` 交回系统）。
   * HOS 侧对应 `setWindowBrightness`：传 -1 表示恢复系统亮度。
   */
  applyReaderBrightness(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerBrightnessRequestId;
    // 自动亮度时把亮度交回系统：上游用 BRIGHTNESS_OVERRIDE_NONE，HOS 对应 -1。
    const value = this.brightnessAuto ? -1 : Math.max(0, Math.min(1, this.readBrightness / 100));
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerBrightnessRequestId) { return; }
      targetWindow.setWindowBrightness(value).catch(() => {});
    }).catch(() => {});
  }

  /** 退出阅读页时把窗口亮度交回系统（对应上游 `lp.screenBrightness = originalScreenBrightness`，`ReadBookController.kt:3192`）。 */
  restoreReaderBrightness(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerBrightnessRequestId;
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerBrightnessRequestId) { return; }
      targetWindow.setWindowBrightness(-1).catch(() => {});
    }).catch(() => {});
  }

  onReadBrightnessChanged(): void {
    if (this.readerWindowActive) { this.applyReaderBrightness(); }
  }

  /**
   * 亮度拖动预览：只改窗口亮度，不写设置、不触发持久化。
   * 对应上游 `BrightnessBar.updateSliderValue` 里的 `onBrightnessPreview(target)`——
   * 上游注释「直接先改亮度，如果在这里 onBrightnessChange，会 ANR」，
   * 所以拖动中每格都写偏好会卡；落盘只在松手的 `commitSliderValue` 里做。
   */
  previewReaderBrightness(value: number): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const requestId = ++this.readerBrightnessRequestId;
    const ratio = Math.max(0, Math.min(1, value / 100));
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      if (requestId !== this.readerBrightnessRequestId) { return; }
      targetWindow.setWindowBrightness(ratio).catch(() => {});
    }).catch(() => {});
  }
}
