/**
 * 阅读信息栏（模板解析/图形/电量/字号/颜色）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReaderInfoSettings, ReaderPaddingSettings } from '../../../data/repository/ReaderSettingsRepository';
import { ReaderMenuStyleController } from '../menu/ReaderMenuStyleController.ets';
import { TimeBatteryEvents } from '../../../lib/TimeBatteryEvents';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition } from '../navigation/ReaderPageIdentity';

/** ReaderInfoController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderInfoHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getCurrentPageIndex(): number;
  getDisplayChapterTitle(): string;
  getHideStatusBar(): boolean;
  getInfoSettings(): ReaderInfoSettings;
  getLocalReaderPages(): LocalReaderPage[];
  getPaddingSettings(): ReaderPaddingSettings;
  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerMenuStyleControllerLogic: ReaderMenuStyleController;
  currentChapterPageCount(): number;
  currentChapterPageIndex(): number;
  getChapterCount(): number;
  getChapterIndex(): number;
  getReadingTextColor(): string;
  getWholeBookPageCount(): number;
  getWholeBookPageIndex(): number;
  getWholeBookPageText(): string;
  getWholeBookProgress(): number;
  invalidateReaderCanvas(): void;
}

/** 阅读信息栏（模板解析/图形/电量/字号/颜色） 逻辑。构造时接管宿主引用。 */
export class ReaderInfoController {
  private host: ReaderInfoHost;

  constructor(host: ReaderInfoHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get displayChapterTitle(): string {
    return this.host.getDisplayChapterTitle();
  }

  get hideStatusBar(): boolean {
    return this.host.getHideStatusBar();
  }

  get infoSettings(): ReaderInfoSettings {
    return this.host.getInfoSettings();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get paddingSettings(): ReaderPaddingSettings {
    return this.host.getPaddingSettings();
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerMenuStyleControllerLogic(): ReaderMenuStyleController {
    return this.host.readerMenuStyleControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  currentChapterPageCount(): number {
    return this.host.currentChapterPageCount();
  }

  currentChapterPageIndex(): number {
    return this.host.currentChapterPageIndex();
  }

  getChapterCount(): number {
    return this.host.getChapterCount();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  getReadingTextColor(): string {
    return this.host.getReadingTextColor();
  }

  getWholeBookPageCount(): number {
    return this.host.getWholeBookPageCount();
  }

  getWholeBookPageIndex(): number {
    return this.host.getWholeBookPageIndex();
  }

  getWholeBookPageText(): string {
    return this.host.getWholeBookPageText();
  }

  getWholeBookProgress(): number {
    return this.host.getWholeBookProgress();
  }

  invalidateReaderCanvas(): void {
    this.host.invalidateReaderCanvas();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  getReaderInfoValue(type: number, customTemplate: string): string {
    const currentPage = this.localReaderPages[this.currentPageIndex];
    const chapterCount = this.getChapterCount();
    // 页层批次 4：页码 / 本章页数按当前章现算，窗口表含邻章页不能直接用 length。
    const pageCount = this.currentChapterPageCount();
    const localPageIndex = this.currentChapterPageIndex() + 1;
    const chapterTitle = this.displayChapterTitle;
    // 批4：时间与电量改读事件驱动缓存（上游 `ReadBookViewModel.pageTime` /
    // `pageBatteryPercent`，由 `TimeBatteryReceiver` 的广播刷新），不再每帧现算。
    const timeText = TimeBatteryEvents.currentTimeText();
    const batteryPercent = TimeBatteryEvents.currentBatteryPercent();
    const progressText = `${this.getWholeBookProgress().toFixed(1)}%`;
    const fullPageIndex = this.getWholeBookPageIndex();
    const fullPageCount = this.getWholeBookPageCount();
    // Android 的自定义占位符在整本页数暂不可用时回退到本章页码和页数。
    const customFullPageIndex = fullPageIndex > 0 ? `${fullPageIndex}` : `${localPageIndex}`;
    const customFullPageCount = fullPageCount > 0 ? `${fullPageCount}` : `${Math.max(1, pageCount)}`;
    let value = '';
    if (type === 1) { value = chapterTitle; }
    else if (type === 2) { value = timeText; }
    else if (type === 3 || type === 10 || type === 13 || type === 14 || type === 15) { value = `${batteryPercent}%`; }
    else if (type === 4) { value = `${localPageIndex}/${pageCount > 0 ? pageCount : '-'}`; }
    else if (type === 5) { value = progressText; }
    else if (type === 6) { value = `${localPageIndex}/${pageCount > 0 ? pageCount : '-' }  ${progressText}`; }
    else if (type === 7) { value = this.book.title; }
    else if (type === 8 || type === 9 || type === 16) { value = `${timeText} ${batteryPercent}%`; }
    else if (type === 11) { value = `${this.getChapterIndex() + 1}/${chapterCount}`; }
    else if (type === 12 || type === 17) { value = chapterTitle; }
    else if (type === 18) {
      value = customTemplate
        .replaceAll('{BookName}', this.book.title)
        .replaceAll('{ChapterTitle}', chapterTitle)
        .replaceAll('{Time}', timeText)
        .replaceAll('{BatteryPercent}', `${batteryPercent}%`)
        .replaceAll('{ChapterIndex}', `${this.getChapterIndex() + 1}`)
        .replaceAll('{ChapterSize}', `${chapterCount}`)
        .replaceAll('{PageIndex}', `${localPageIndex}`)
        .replaceAll('{PageSize}', `${pageCount > 0 ? pageCount : '-'}`)
        .replaceAll('{PageRemaining}', `${pageCount > 0 ? Math.max(0, pageCount - localPageIndex) : '-'}`)
        .replaceAll('{ReadProgress}', progressText)
        .replaceAll('{FullPageIndex}', customFullPageIndex)
        .replaceAll('{FullPageSize}', customFullPageCount);
    } else if (type === 19) { value = this.getWholeBookPageText(); }
    else if (type === 20) { value = `${this.getWholeBookPageText()}  ${progressText}`; }
    if (currentPage === undefined && type === 4) { return '-'; }
    return value;
  }

  getReaderInfoType(isHeader: boolean, position: number): number {
    if (isHeader) {
      if (position === 0) { return this.infoSettings.tipHeaderLeft; }
      if (position === 1) { return this.infoSettings.tipHeaderMiddle; }
      return this.infoSettings.tipHeaderRight;
    }
    if (position === 0) { return this.infoSettings.tipFooterLeft; }
    if (position === 1) { return this.infoSettings.tipFooterMiddle; }
    return this.infoSettings.tipFooterRight;
  }

  getReaderInfoTemplate(isHeader: boolean, position: number): string {
    if (isHeader) {
      if (position === 0) { return this.infoSettings.customTipHeaderLeft; }
      if (position === 1) { return this.infoSettings.customTipHeaderMiddle; }
      return this.infoSettings.customTipHeaderRight;
    }
    if (position === 0) { return this.infoSettings.customTipFooterLeft; }
    if (position === 1) { return this.infoSettings.customTipFooterMiddle; }
    return this.infoSettings.customTipFooterRight;
  }

  /** 图形型 tip：只在页眉页脚画图标/电池，不画文字（上游 LegacyReaderPageDecorationFactory.kt:253-263）。 */
  isReaderInfoGraphic(type: number): boolean {
    // 上游 LegacyReaderPageDecorationFactory.kt:250-262：3/8/13/14/15/16 是电池，12/17 是箭头，均非纯文字。
    return type === 3 || type === 8 || type === 12 || type === 13 || type === 14 || type === 15 ||
      type === 16 || type === 17;
  }

  /**
   * 图形型 tip 里仍带文字的那几种（上游 LegacyReaderPageDecorationFactory.kt:264-271）：
   * 8/16 带时间，12/17 带章节名，3/13/14/15 文字为空只画图标。
   */
  readerInfoGraphicKeepsText(type: number): boolean {
    return type === 8 || type === 12 || type === 16 || type === 17;
  }

  /**
   * 同一种 tip 只显示在最靠前的位置（上游 LegacyReaderPageDecorationFactory.kt:241-245）。
   * 这样左中右三栏重复选中同一项时，不会三处都显示同一段文字。
   */
  isReaderInfoDuplicated(isHeader: boolean, position: number): boolean {
    const type = this.getReaderInfoType(isHeader, position);
    if (type === 0) { return false; }
    const template = this.getReaderInfoTemplate(isHeader, position);
    for (let index = 0; index < position; index++) {
      if (this.getReaderInfoType(isHeader, index) !== type) { continue; }
      // 自定义模板要连模板一起比：同是「自定义」但模板不同的两处都该显示。
      if (type === 18 && this.getReaderInfoTemplate(isHeader, index) !== template) { continue; }
      return true;
    }
    return false;
  }

  readerInfoBatteryPercent(): number {
    return TimeBatteryEvents.currentBatteryPercent();
  }

  getReaderInfoFontSize(isHeader: boolean): number {
    const size = isHeader || this.infoSettings.applyHeaderStyle
      ? this.infoSettings.headerFontSize : this.infoSettings.footerFontSize;
    return size > 0 ? size : 12;
  }

  getReaderInfoColor(isHeader: boolean): string {
    const useHeaderStyle = isHeader || this.infoSettings.applyHeaderStyle;
    // 批5：上游 ReadBookConfig.tipHeaderColor 按 isNightTheme() 判（ReadBookConfig.kt:442）。
    const isNightPaper = this.readerMenuStyleControllerLogic.readerMenuIsNight();
    const configuredColor = useHeaderStyle
      ? (isNightPaper ? this.infoSettings.tipHeaderColorNight : this.infoSettings.tipHeaderColor)
      : (isNightPaper ? this.infoSettings.tipFooterColorNight : this.infoSettings.tipFooterColor);
    if (configuredColor === 0) { return this.getReadingTextColor(); }
    const unsignedColor = configuredColor < 0 ? configuredColor + 4294967296 : configuredColor;
    const hexColor = unsignedColor.toString(16).padStart(8, '0');
    return `#${hexColor.substring(2)}`;
  }

  getReaderInfoDividerColor(): string {
    // `-1` 是「跟随主题」的默认值。上游 `LegacyReaderPageDecorationFactory.kt:152` 取
    // `R.color.divider`，`app/src/main/res/values/colors.xml:591` 为 `#66666666`（alpha 0x66）。
    // 本地原先返回不带 alpha 的 6 位不透明深灰，比上游实心得多，页脚那道线才会抢注意力。
    if (this.infoSettings.tipDividerColor === -1) { return '#66666666'; }
    if (this.infoSettings.tipDividerColor === 0) { return this.getReadingTextColor(); }
    const unsignedColor = this.infoSettings.tipDividerColor < 0
      ? this.infoSettings.tipDividerColor + 4294967296 : this.infoSettings.tipDividerColor;
    const hexColor = unsignedColor.toString(16).padStart(8, '0');
    return `#${hexColor.substring(2)}`;
  }

  /**
   * 时间/电量变化后重画阅读窗口。
   *
   * 上游 `ReadBookController.kt:2432`：
   * ```kotlin
   * is ReadBookEffect.UpTime, is ReadBookEffect.UpBattery -> {
   *     // 时间/电量是烘进页眉页脚 decoration 的动态信息（`directReaderWindow` 里现建），
   *     // 必须重发窗口才会刷新；页表还没落地（装载期整窗占位）时也要强制重建。
   *     val index = directReaderPageIndex
   *     if (index != null && directReaderPages.isNotEmpty()) {
   *         publishDirectReaderWindow(index)
   *     } else {
   *         publishLoadingReaderWindow(force = true)
   *     }
   * }
   * ```
   * 本地页眉页脚同样在绘制期现建（`buildReaderHeaderDecoration` /
   * `buildReaderFooterDecoration`），所以重画一帧即可；不重排——时间/电量不参与分页。
   */
  onReaderTimeOrBatteryChanged(): void {
    this.invalidateReaderCanvas();
  }

  isReaderHeaderVisible(): boolean {
    // 上游 `LegacyReaderPageDecorationFactory.kt:333` 三档：1 显示 / 2 隐藏 / 0（含其它值）跟随状态栏。
    // 「跟随状态栏」= 状态栏显示时隐藏页眉，所以取 hideStatusBar 的反面；这一档下两者互斥、不同时出现。
    const mode = this.infoSettings.headerMode;
    if (mode === 1) { return true; }
    if (mode === 2) { return false; }
    return this.hideStatusBar;
  }

  isReaderFooterVisible(): boolean {
    return this.infoSettings.footerMode !== 1;
  }

  /**
   * 页眉页脚在正文之外占掉的纵向高度。
   *
   * 必须与 `ReaderInfoRow()` 的真实布局逐项对上，否则会多排一次版：
   * 公式算高了 → 画布实测更矮 → `syncReaderCanvasBodyHeight` 触发 `rebuildReaderPages()`，
   * 用户看到开书时正文跳一下。真实占位 = 内容行 18 + 分隔线 1（可选）+ padding 上下各 2。
   * 上游 `ReaderCanvasSurface.kt:3035` 的页脚也是这个构成（18 + divider + padding）。
   */
  getReaderInfoReserve(isHeader: boolean): number {
    const top = isHeader ? this.paddingSettings.headerPaddingTop : this.paddingSettings.footerPaddingTop;
    const bottom = isHeader ? this.paddingSettings.headerPaddingBottom : this.paddingSettings.footerPaddingBottom;
    const showLine = isHeader ? this.infoSettings.showHeaderLine : this.infoSettings.showFooterLine;
    return 18 + (showLine ? 1 : 0) + 4 + top + bottom;
  }
}
