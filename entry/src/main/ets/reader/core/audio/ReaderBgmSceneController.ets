/**
 * BGM场景（选词插入/保存/删除）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { BgmSceneStore } from '../../cast/BgmSceneStore';
import { Book } from '../../../model/Book';
import { CastCapsuleStyleStore } from '../../cast/CastCapsuleStyleStore';
import { CastMarkers } from '../../cast/CastMarkers';
import { LocalReaderCastOptions } from '../../cast/CastLineLayout';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderSelectionState } from '../selection/ReaderSelection';
import { appContainer } from '../../../di/AppContainer';
import { selectionBodyStart, selectionIncludesTitle } from '../selection/ReaderSelection';
import { settings } from '@kit.BasicServicesKit';

/** ReaderBgmSceneController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderBgmSceneHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBgmSceneOrdinal(): number;
  setBgmSceneOrdinal(next: number): void;
  getBgmSceneTableVisible(): boolean;
  setBgmSceneTableVisible(next: boolean): void;
  getBgmSceneVisible(): boolean;
  setBgmSceneVisible(next: boolean): void;
  getBook(): Book;
  getLocalSemanticContent(): string;
  getCanvasSelection(): ReaderSelectionState | undefined;
  setCanvasSelection(next: ReaderSelectionState | undefined): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  aiToast(message: string): void;
  getChapterIndex(): number;
  loadReaderCastOptions(): Promise<void>;
}

/** BGM场景（选词插入/保存/删除） 逻辑。构造时接管宿主引用。 */
export class ReaderBgmSceneController {
  private host: ReaderBgmSceneHost;

  constructor(host: ReaderBgmSceneHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get bgmSceneOrdinal(): number {
    return this.host.getBgmSceneOrdinal();
  }

  set bgmSceneOrdinal(next: number) {
    this.host.setBgmSceneOrdinal(next);
  }

  get bgmSceneTableVisible(): boolean {
    return this.host.getBgmSceneTableVisible();
  }

  set bgmSceneTableVisible(next: boolean) {
    this.host.setBgmSceneTableVisible(next);
  }

  get bgmSceneVisible(): boolean {
    return this.host.getBgmSceneVisible();
  }

  set bgmSceneVisible(next: boolean) {
    this.host.setBgmSceneVisible(next);
  }

  get book(): Book {
    return this.host.getBook();
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  get canvasSelection(): ReaderSelectionState | undefined {
    return this.host.getCanvasSelection();
  }

  set canvasSelection(next: ReaderSelectionState | undefined) {
    this.host.setCanvasSelection(next);
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.getReaderCanvasRenderControllerLogic();
  }

  set readerCanvasRenderControllerLogic(next: ReaderCanvasRenderController) {
    this.host.setReaderCanvasRenderControllerLogic(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  aiToast(message: string): void {
    this.host.aiToast(message);
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  loadReaderCastOptions(): Promise<void> {
    return this.host.loadReaderCastOptions();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 上游 `ReadBookController.kt:2124-2145 openBgmSceneAtSelection(before)`。
   *
   * 「前」= 胶囊插在这一段上面，场景从这一段起生效；「后」= 插到下一段上面，
   * 也就是这一场景到下一段才切换。选区含标题时 `bodyStart` 会被压成 0，
   * 落不到正确的段上，上游直接判不可用，本地同样拒绝。
   */
  openBgmSceneAtSelection(before: boolean): void {
    const selection = this.canvasSelection;
    if (selection === undefined) {
      this.aiToast('请先选择一段正文');
      return;
    }
    if (selectionIncludesTitle(selection)) {
      this.aiToast('无法在这里插入背景音乐');
      return;
    }
    const bodyStart = selectionBodyStart(selection);
    if (bodyStart === undefined) {
      this.aiToast('无法在这里插入背景音乐');
      return;
    }
    const positions = BgmSceneStore.positionsToOrdinals(this.localSemanticContent);
    let ordinal = -1;
    let last = -1;
    positions.forEach((value: number, position: number) => {
      if (position <= bodyStart) {
        ordinal = value;
      }
      last = value;
    });
    const target = ordinal + (before ? 0 : 1);
    if (target < 0 || target > last) {
      this.aiToast('无法在这里插入背景音乐');
      return;
    }
    this.bgmSceneOrdinal = target;
    this.bgmSceneVisible = true;
  }

  /** 上游 `UpdateBgmScene`：写一条配乐标记后重排（胶囊是正文元素，改完必须重排）。 */
  async saveBgmScene(ordinal: number, poolName: string, trackName: string, volume: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await BgmSceneStore.put(context, this.book.id, this.getChapterIndex(), ordinal, poolName, trackName, volume);
    } catch (error) {
      this.aiToast('保存背景音乐失败：' + String(error));
      return;
    }
    this.bgmSceneVisible = false;
    this.bgmSceneTableVisible = false;
    await this.loadReaderCastOptions();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
  }

  /** 上游 `DeleteBgmScene` / 场景面板的「清除这段配乐」。 */
  async deleteBgmScene(ordinal: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().bgmScene.delete(context, this.book.id, this.getChapterIndex(), ordinal);
    } catch (error) {
      this.aiToast('删除背景音乐失败：' + String(error));
      return;
    }
    this.bgmSceneVisible = false;
    this.bgmSceneTableVisible = false;
    await this.loadReaderCastOptions();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
  }
}
