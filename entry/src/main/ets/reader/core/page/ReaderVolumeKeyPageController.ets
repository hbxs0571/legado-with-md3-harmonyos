/**
 * 音量键翻页（按键解析/消费/同步）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Action, KeyCode, KeyEvent, inputConsumer } from '@kit.InputKit';

/** ReaderVolumeKeyPageController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderVolumeKeyPageHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getCapsuleAloudState(): number;
  getControlsVisible(): boolean;
  getKeyPageOnLongPress(): boolean;
  getNextKeys(): string;
  getPrevKeys(): string;
  getStartPositionPending(): boolean;
  setStartPositionPending(next: boolean): void;
  getVolumeKeyPage(): boolean;
  getVolumeKeyPageOnPlay(): boolean;
  getOnStartAtChapterBeginningResolved(): () => void;
  setOnStartAtChapterBeginningResolved(next: () => void): void;
  getReaderWindowActive(): boolean;
  setReaderWindowActive(next: boolean): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  handleReaderKeyDown(code: number, longPress: boolean): boolean;
  handleReaderKeyPage(delta: number, longPress: boolean): void;
}

/** 音量键翻页（按键解析/消费/同步） 逻辑。构造时接管宿主引用。 */
export class ReaderVolumeKeyPageController {
  private host: ReaderVolumeKeyPageHost;

  /**
   * 为单个键生成独立回调。SDK（inputConsumer.d.ts 的 on('keyPressed') 注释）要求
   * 「不同按键必须使用不同 callback，否则订阅不生效」——共用同一个 handler 时只有
   * 先订阅的那个键生效，后订阅的会被覆盖（实测：音量上键可翻页、下键无反应）。
   */
  private makePageKeyHandler(code: number): (event: KeyEvent) => void {
    return (event: KeyEvent): void => {
      if (event.action !== Action.DOWN || !this.readerWindowActive || this.controlsVisible) { return; }
      this.handleReaderKeyDown(code, false);
    };
  }
  private subscribedPageKeySignature: string = '';
  private subscribedVolumeKeyLongPress: boolean | undefined = undefined;
  private volumeKeysSubscribed: boolean = false;

  constructor(host: ReaderVolumeKeyPageHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get capsuleAloudState(): number {
    return this.host.getCapsuleAloudState();
  }

  get controlsVisible(): boolean {
    return this.host.getControlsVisible();
  }

  get keyPageOnLongPress(): boolean {
    return this.host.getKeyPageOnLongPress();
  }

  get nextKeys(): string {
    return this.host.getNextKeys();
  }

  get prevKeys(): string {
    return this.host.getPrevKeys();
  }

  get startPositionPending(): boolean {
    return this.host.getStartPositionPending();
  }

  set startPositionPending(next: boolean) {
    this.host.setStartPositionPending(next);
  }

  get volumeKeyPage(): boolean {
    return this.host.getVolumeKeyPage();
  }

  get volumeKeyPageOnPlay(): boolean {
    return this.host.getVolumeKeyPageOnPlay();
  }

  get onStartAtChapterBeginningResolved(): () => void {
    return this.host.getOnStartAtChapterBeginningResolved();
  }

  set onStartAtChapterBeginningResolved(next: () => void) {
    this.host.setOnStartAtChapterBeginningResolved(next);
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

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  handleReaderKeyDown(code: number, longPress: boolean): boolean {
    return this.host.handleReaderKeyDown(code, longPress);
  }

  handleReaderKeyPage(delta: number, longPress: boolean): void {
    this.host.handleReaderKeyPage(delta, longPress);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 音量键翻页，对齐上游 ReadBookController.kt:2779-2789 的 volumeKeyPage：
   * 开关关闭、或朗读中且不允许朗读期翻页时，把按键交还系统（返回 false）。
   */
  handleVolumeKeyPage(delta: number, longPress: boolean): boolean {
    if (!this.volumeKeyPage) { return false; }
    if (!this.volumeKeyPageOnPlay && this.capsuleAloudState === 1) { return false; }
    this.handleReaderKeyPage(delta, longPress);
    return true;
  }

  syncVolumeKeyPage(): void {
    if (!this.readerWindowActive || (!this.volumeKeyPage && this.prevKeys.length === 0 && this.nextKeys.length === 0)
      || this.controlsVisible) {
      this.releaseVolumeKeys();
      return;
    }
    const signature = `${this.volumeKeyPage}|${this.keyPageOnLongPress}|${this.prevKeys}|${this.nextKeys}`;
    if (this.volumeKeysSubscribed && this.subscribedVolumeKeyLongPress === this.keyPageOnLongPress
      && this.subscribedPageKeySignature === signature) { return; }
    if (this.volumeKeysSubscribed) { this.releaseVolumeKeys(); }
    for (const code of this.collectPageKeyCodes()) {
      try {
        inputConsumer.on('keyPressed', {
          key: code, action: 1, isRepeat: this.keyPageOnLongPress
        }, this.makePageKeyHandler(code));
      } catch (error) {
        console.error(`[ReaderPage] 订阅翻页键 ${code} 失败: ${error}`);
        // 该系统键不允许应用级抢占（inputConsumer 只在 API 21+ 放开媒体键，其余仅音量键），
        // 交给面板说明与 onKeyEvent 兜底，这里静默跳过，避免整组订阅失败。
      }
    }
    this.volumeKeysSubscribed = true;
    this.subscribedVolumeKeyLongPress = this.keyPageOnLongPress;
    this.subscribedPageKeySignature = signature;
  }

  /**
   * 该键是否允许用系统级 inputConsumer 抢占。上游是任意物理键（ReadBookController.kt:2699 的 onKeyDown），
   * 本地 SDK 只放开音量键（API 20 及以下）与媒体三键（API 21+），其余键无法从这里接管。
   */
  isConsumablePageKey(code: number): boolean {
    return code === KeyCode.KEYCODE_VOLUME_UP || code === KeyCode.KEYCODE_VOLUME_DOWN
      || code === KeyCode.KEYCODE_MEDIA_NEXT || code === KeyCode.KEYCODE_MEDIA_PREVIOUS
      || code === KeyCode.KEYCODE_MEDIA_PLAY_PAUSE;
  }

  /** 把「英文逗号分隔的键值串」解析成去重的键值数组，非法项直接丢弃。 */
  parsePageKeyCodes(value: string): number[] {
    const codes: number[] = [];
    for (const piece of value.split(',')) {
      const trimmed = piece.trim();
      if (trimmed.length === 0) { continue; }
      const parsed = Number(trimmed);
      if (!Number.isInteger(parsed) || parsed <= 0) { continue; }
      if (!codes.includes(parsed)) { codes.push(parsed); }
    }
    return codes;
  }

  /** 需要订阅的键集合：用户映射的可接管键 + 音量键开关打开时的两个默认键。 */
  collectPageKeyCodes(): number[] {
    const codes: number[] = [];
    const mapped = this.parsePageKeyCodes(this.prevKeys).concat(this.parsePageKeyCodes(this.nextKeys));
    for (const code of mapped) {
      if (this.isConsumablePageKey(code) && !codes.includes(code)) { codes.push(code); }
    }
    if (this.volumeKeyPage) {
      if (!codes.includes(KeyCode.KEYCODE_VOLUME_UP)) { codes.push(KeyCode.KEYCODE_VOLUME_UP); }
      if (!codes.includes(KeyCode.KEYCODE_VOLUME_DOWN)) { codes.push(KeyCode.KEYCODE_VOLUME_DOWN); }
    }
    return codes;
  }

  /**
   * 该键映射到哪个方向：-1 上一页、1 下一页、0 未映射。
   * 自定义映射优先于内置语义，对齐上游 isPrevKey/isNextKey 在 onKeyDown 里排在所有内置键之前的顺序。
   */
  matchPageKey(code: number): number {
    if (this.parsePageKeyCodes(this.prevKeys).includes(code)) { return -1; }
    if (this.parsePageKeyCodes(this.nextKeys).includes(code)) { return 1; }
    return 0;
  }

  releaseVolumeKeys(): void {
    try { inputConsumer.off('keyPressed'); } catch (error) { console.error(`[ReaderPage] 取消翻页键订阅失败: ${error}`); }
    this.volumeKeysSubscribed = false;
    this.subscribedVolumeKeyLongPress = undefined;
    this.subscribedPageKeySignature = '';
  }

  resolveStartPosition(): void {
    if (!this.startPositionPending) { return; }
    this.startPositionPending = false;
    this.onStartAtChapterBeginningResolved();
  }
}
