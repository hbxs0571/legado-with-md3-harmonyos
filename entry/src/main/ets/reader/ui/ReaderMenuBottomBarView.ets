import { ProgressiveBackdrop } from '../../components/ProgressiveBackdrop';
import { ReaderBottomAction } from '../../components/ReaderMenuToolButton';
import { Strings } from '../../lib/Strings';
import { ReaderControlKind } from '../../data/repository/ReaderSettingsRepository';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController.ets';
import { ReaderTopActionController } from '../core/menu/ReaderTopActionController.ets';
import { ReaderPageTurnController } from '../core/page/ReaderPageTurnController.ets';
import { ReaderProgressController } from '../core/page/ReaderProgressController.ets';
import { readerBrightnessBar, ReaderBrightnessViewDeps } from './ReaderBrightnessView.ets';

/**
 * 阅读菜单底栏（Main 态 + 展开态外壳）。对齐上游 `ReadBookMenuBarBottom.kt` 的 `MenuBottomBar`
 * 与 `ReadBookMenuBar.kt:634-740` 的 `AnimatedContent`：
 * 横排亮度条（可选）+ 换章进度行 + 底栏动作分页，整体是一块 Surface。
 *
 * 为什么不留在 `pages/ReaderPage.ets` 里：上游这一块本来就是一个独立 Composable，
 * 本地页面把它内联在 build() 里，既是批12「阅读页按上游分层重排」的搬出对象，
 * 也让页面 build() 少掉两百多行。
 *
 * 三条 ArkUI 约束（前两条实测，改动前先看）：
 * 1. **容器几何留在调用点**，本组件内部根节点不写 `.width/.alignSelf/.backgroundColor/
 *    .borderRadius/.margin`：`.alignSelf` 是父 Flex 的属性，写在子组件内部根节点上作用于
 *    「组件内的根节点」而非「组件在父容器里的位置」；`.position` 写进子组件内部会让偏移基准
 *    塌成内容尺寸（`ReaderAloudCapsuleView` 实测踩过）。背景色与圆角必须与宽度同层才能对齐，
 *    所以整条修饰链跟着调用点走，与原内联写法逐字一致。
 * 2. 模糊层（ProgressiveBackdrop）必须是 Stack 的第一个子节点：`backdropBlur` 采样的是「组件背后
 *    已绘制的内容」，放进 `background(CustomBuilder)` 会采到空层。
 * 3. 高度实测挂在**内层内容 Column** 上，不挂在 Stack 上：Stack 高度会把上一帧模糊层参与布局，
 *    量出来偏小约一半，模糊层盖不住内容（设备实测）。
 */

/** 底栏动作区顶部内边距：上游 `Spacer(Modifier.height(12.dp))`（`ReadBookMenuBarBottom.kt:213`）。 */
const BOTTOM_ACTION_TOP_PADDING: number = 12;
/** 底栏动作区多行间距：上游 `Column(verticalArrangement = Arrangement.spacedBy(12.dp))`。 */
const BOTTOM_ACTION_ROW_GAP: number = 12;

/**
 * Slider 拇指行程两端的内缩（vp）。2026-11-20 在 1280x2832、密度 3.5 的模拟器上实测：
 * 把系统圆点拇指临时涂成 `#FF00FF` 后按像素量它的真实边界中点（涂透明时量不到，
 * 早先只能靠「选中色段端点」间接推，端点被刻度点覆盖，误差大）。
 * Slider bounds X0=341px/X1=939px（W=598px=170.86vp），max=14；
 * 注入点击后读回的 v 与拇指中点：v=0 -> 389.50px，v=14 -> 889.00px。
 * A1=(389.50-341)/3.5=13.857vp，A2=(939-889.00)/3.5=14.286vp，均值 14.071 -> 取 14.07。
 * 复核：travel=170.86-2*14.07=142.72vp=499.5px，与实测 889.00-389.50=499.5px 吻合。
 * 对照实验：把外层 padding 从 5vp 改成 18vp 各构建一次，两端内缩逐像素相同
 * （48.5px / 50.0px），说明该内缩是 Slider 相对自身 bounds 的固定量，与 padding 无关。
 */
const SLIDER_THUMB_TRAVEL_INSET: number = 14.07;

@Component
export struct ReaderMenuBottomBarView {
  // ---- 控制器（页面持有的普通成员；与已经落地的 ReaderAloudCapsuleView 同一套传参方式）----
  menuStyle: ReaderMenuStyleController | undefined = undefined;
  topActions: ReaderTopActionController | undefined = undefined;
  pageTurn: ReaderPageTurnController | undefined = undefined;
  progress: ReaderProgressController | undefined = undefined;
  brightnessDeps: ReaderBrightnessViewDeps | undefined = undefined;

  // ---- 与页面双向同步的态 ----
  /** 当前进度值（页码档=页号，章节档=章节号）。块外还有 4 处读写，必须 @Link。 */
  @Link sliderProgressIndex: number;
  /** 底栏内容实测高度（vp）：渐变模糊层按它定高，块外 `onReaderMenuRouteExpandedChanged` 会置 0。 */
  @Link barHeightVp: number;
  /** 底栏动作当前分页；块外只有 `getCurrentBottomActionPage` 读它。 */
  @Link currentBottomActionPage: number;

  // ---- 块内自用的瞬态（块外无人读，随块一起下沉）----
  /** 进度条轨道实测宽度（vp），由 Slider 的 `onAreaChange` 写入，自绘拇指按它定位。 */
  @State private trackWidth: number = 0;
  // 分页档拖动进度条时，上一次已经跳到的预览页号。
  // 对齐上游 `ReadBookMenuBarBottom.kt:77` 的 previewPageIndex：拖动过程中
  // 系统会连续派发同一个整数值，重复跳同一页会让画布反复重绘而闪烁。
  @State private dragPreviewPageIndex: number = -1;

  // ---- 只读输入 ----
  /** 等价上游 `route != ReadBookMenuRoute.Main`（`ReadBookMenuBar.kt:374`）。 */
  @Prop expanded: boolean = false;
  @Prop showBrightnessView: string = '0';
  @Prop brightnessAuto: boolean = true;
  @Prop brightnessVwPos: string = '1';
  @Prop readBrightness: number = 100;
  @Prop brightnessPreview: number = -1;
  @Prop readSliderMode: string = '0';
  @Prop showBottomActionText: boolean = true;
  @Prop bottomIconStyle: number = 1;
  @Prop bottomRowCount: number = 1;
  /** 悬浮档：只影响内层内容的底部内边距（上游 `ReadBookMenuBar.kt:629/641` 两种 bottomPadding）。 */
  @Prop readMenuFloatingBottomBar: boolean = true;
  @Prop appBottomInset: number = 0;

  /** 进度条上限（页码档=本章页数-1，章节档=章节数-1），由页面按当前分页态算。 */
  getProgressSliderMaximum: () => number = () => 0;
  /** 当前是否页码档（决定拖动是否即时翻页）。 */
  isPageProgressMode: () => boolean = () => false;
  /** 章节档松手/点击跳章。 */
  onSelectChapterIndex: (chapterIndex: number) => void = () => {};
  /** 展开态的面板（页面以 @BuilderParam 透传，内含 settingsSlot）。 */
  @BuilderParam expandedContent: () => void = this.emptyExpandedContent;

  @Builder
  emptyExpandedContent() {
  }

  /**
   * 底栏进度条自绘拇指的水平偏移（相对 Stack 中心）。
   * 上游 `ReadBookMenuBarTool.kt:74-160` 的 handle 是 4dp×44dp 竖条，
   * 位置由 value 在 valueRange 里的比例算出。ArkUI 系统 Slider 的 InSet 样式轨道两端
   * 各留半个拇指宽度，所以可用行程是 `轨道宽 - 拇指宽`，中心点再平移半个行程。
   */
  private sliderThumbOffset(): number {
    const maximum = Math.max(0, this.getProgressSliderMaximum());
    if (maximum <= 0 || this.trackWidth <= 0) { return 0; }
    const ratio = Math.max(0, Math.min(1, this.sliderProgressIndex / maximum));
    const travel = Math.max(0, this.trackWidth - SLIDER_THUMB_TRAVEL_INSET * 2);
    return ratio * travel - travel / 2;
  }

  build() {
    Stack() {
      // 底栏同顶栏分两种铺法：模糊层必须作为 Stack 的第一个子节点才采得到正文，方向取反
      // （上游 `ReaderMenuEffects.kt:35-39` 底栏是 `verticalGradient(0f, 1f)`，上淡下浓）。
      // 外层 padding 挪到内层内容 Column，模糊层才能铺满整个底栏、与圆角边框对齐。
      if (this.menuStyle !== undefined && this.menuStyle.readerBottomBarProgressive() && this.barHeightVp > 0) {
        ProgressiveBackdrop({ blurRadius: this.menuStyle.readerBottomBarBlurRadiusVp(), reversed: true })
          .width('100%')
          .height(this.barHeightVp)
      }
      Column() {
        // 上游 `ReadBookMenuBar.kt:634-740`：`AnimatedContent(targetState = contentTarget)`
        // 按 route 切内容 —— Main 走 `MenuBottomBar`，其余走 `ReadBookMenuRoutePage`。
        // 本地展开态只承载阅读设置，内容由 `settingsSlot` 经 @BuilderParam 传入。
        if (this.expanded) {
          this.expandedContent()
        } else {
          // 横排亮度条贴在底栏里（上游 `ReadBookMenuBarBottom.kt:139`）；
          // 竖排的是独立浮层，不跟底栏一起排版，见页面 `showBrightnessView === '2'` 的分支。
          if (this.showBrightnessView === '1' && this.brightnessDeps !== undefined) {
            readerBrightnessBar({ deps: this.brightnessDeps, vertical: false,
              brightnessAuto: this.brightnessAuto, brightnessVwPos: this.brightnessVwPos,
              readBrightness: this.readBrightness, brightnessPreview: this.brightnessPreview })
          }
          // 上游 `ReadBookMenuBarBottom.kt:161-196`：`AnimatedVisibility(readSliderMode != "1")`
          // 只包住**中间那根 Slider**，两侧的上一章/下一章按钮在 `readSliderMode == "1"` 时仍然保留。
          // 本地原先把整行一起藏掉，隐藏进度条后连换章按钮都没了。
          Row() {
            // 换章按钮尺寸跟随玻璃开关：上游 `ReadBookMenuBarBottom.kt:161-196` 用的是
            // 与底栏按钮同一个 `BottomBarGlassIconButton`（`buttonGlassEnabled ? 48 : 40`）。
            Stack({ alignContent: Alignment.Center }) {
              Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.menuForeground())
            }.width(this.outerSize()).height(this.outerSize())
              .onClick(() => this.pageTurn?.turnReaderChapter(-1))
              // 上游取 ReadBookMenuBarBottom.kt:177 previous_chapter
              .accessibilityText(Strings.get('previous_chapter'))
            if (this.readSliderMode !== '1') {
              // 上游 `ReadMenuSlider`（`ReadBookMenuBarTool.kt:67-113`）普通档走
              // `AppSlider` → material3 `Slider` 默认外观，也就是 M3 的形态：
              // 16dp 粗轨道 + 4dp×44dp 的竖条 handle + 轨道上的小圆点刻度。
              // ArkUI 系统 Slider 的 DEFAULT 拇指只能是圆点、SHAPE 需要 RectAttribute 实例
              // （组件构建器造不出来），所以这里拆成两层：系统 Slider 负责轨道/刻度/拖拽，
              // 拇指改成自绘的竖条叠在上面，按同一百分比定位。
              Stack({ alignContent: Alignment.Center }) {
                Slider({
                  value: this.sliderProgressIndex,
                  min: 0,
                  max: Math.max(0, this.getProgressSliderMaximum()),
                  step: 1,
                  style: SliderStyle.InSet
                })
                  .width('100%').height(52)
                  .selectedColor(this.menuAccentTint())
                  .trackColor(this.menuForegroundAlpha('33'))
                  // 系统圆点拇指涂透明，位置让给下面的竖条。
                  .blockColor(Color.Transparent)
                  .blockBorderColor(Color.Transparent)
                  .trackThickness(16)
                  // 刻度是轨道上的小暗点，不是一排强调色亮点。
                  .showSteps(true).stepColor(this.menuForegroundAlpha('73')).stepSize(4)
                  .enabled(Math.max(0, this.getProgressSliderMaximum()) > 0)
                  .onAreaChange((_oldArea: Area, newArea: Area) => {
                    const width = Number(newArea.width);
                    if (!Number.isNaN(width) && width > 0) { this.trackWidth = width; }
                  })
                  // 无障碍文案：上游 `ReadBookMenuBarBottom.kt:84-95` 按 `progressBarBehavior`
                  // 念「第 x / 共 y 页」或「第 x / 共 y 章」。本地没有读屏器自定义能力，
                  // 用 `accessibilityText` 把同一句挂在滑块上。
                  .accessibilityText(this.progressAccessibilityText())
                  .onChange((value: number, mode: SliderChangeMode) => {
                    const maximum = this.getProgressSliderMaximum();
                    const index = Math.max(0, Math.min(maximum, Math.round(value)));
                    // 松手/点击之后不再处于拖动过程，清掉预览页号，下一次拖动重新从 -1 起算。
                    if (mode !== SliderChangeMode.Moving) {
                      this.dragPreviewPageIndex = -1;
                    }
                    this.sliderProgressIndex = index;
                    if (this.isPageProgressMode()) {
                      // 拖动过程中同一个整数值会被连续派发，已经停在这一页就不再重绘。
                      if (mode === SliderChangeMode.Moving && index === this.dragPreviewPageIndex) {
                        return;
                      }
                      this.dragPreviewPageIndex = index;
                      this.progress?.seekToChapterPage(index);
                    } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
                      this.onSelectChapterIndex(index);
                    }
                  })
                // 自绘竖条拇指：M3 的 handle 是 4dp 宽、44dp 高的圆角竖条（上游
                // `ReadBookMenuBarTool.kt:320`），ArkUI 系统 Slider 的拇指只能是圆点
                // （SHAPE 档要 RectAttribute 实例，组件构建器造不出来），所以在轨道上
                // 按同一百分比叠一根竖条。竖条尺寸就地写字面量，只有这一处用。
                // Stack 是 Center 对齐，offset 从中心起算。
                Row()
                  .width(4).height(44).borderRadius(2)
                  .backgroundColor(this.menuForeground())
                  .offset({ x: this.sliderThumbOffset() })
                  .hitTestBehavior(HitTestMode.None)
              }.layoutWeight(1).height(52)
                // 内缩 18vp/侧，上游是三层叠加：`ReadBookMenuBarBottom.kt:165` 的 16dp
                // 行内边距已由外层 Row 承担，这里只补
                // `ReadBookMenuBarBottom.kt:194-196` 的 `padding(horizontal = 8.dp)`
                // + `ReadBookMenuBarTool.kt:104` 的 5dp + `ReaderMenuPrimitives.kt:121` 的 5dp
                // = 8+5+5 = 18vp。玻璃拇指档（`ReadMenuLiquidSlider`，
                // `ReadBookMenuBarTool.kt:81` 起）不叠那两层 5dp，是 13vp。
                .padding({ left: 18, right: 18 })
            }
            Stack({ alignContent: Alignment.Center }) {
              Image($r('app.media.reader_arrow_forward')).width(20).height(20).fillColor(this.menuForeground())
            }.width(this.outerSize()).height(this.outerSize())
              .onClick(() => this.pageTurn?.turnReaderChapter(1))
              // 上游取 ReadBookMenuBarBottom.kt:206 next_chapter
              .accessibilityText(Strings.get('next_chapter'))
          }.width('100%').height(this.outerSize())
            // 上游 `ReadBookMenuBarBottom.kt:162-169`：`padding(vertical = 4.dp).padding(horizontal = 16.dp)`。
            .padding({ left: 16, right: 16, top: 4, bottom: 4 })
          if (this.bottomActionPages().length > 0) {
            Swiper() {
              ForEach(this.bottomActionPages(), (rows: ReaderControlKind[][], _pageIndex: number) => {
                // 上游 `ReadBookMenuBarBottom.kt:245-247`：`Column(verticalArrangement =
                // Arrangement.spacedBy(12.dp))`——多行按钮之间是 12dp，本地原来行行相贴。
                Column({ space: BOTTOM_ACTION_ROW_GAP }) {
                  ForEach(rows, (row: ReaderControlKind[], _rowIndex: number) => {
                    Row() {
                      ForEach(row, (kind: ReaderControlKind) => {
                        ReaderBottomAction({
                          kind: kind,
                          label: this.actionLabel(kind),
                          showLabel: this.showBottomActionText,
                          badgeCount: this.actionBadgeCount(kind),
                          active: this.actionActive(kind),
                          iconStyle: this.bottomIconStyle,
                          menuForeground: this.menuForeground(),
                          menuAccent: this.menuAccentTint(),
                          itemFill: this.menuItemFill(false, this.bottomIconStyle),
                          itemFillSelected: this.menuSelectedFill(),
                          menuForegroundAlpha: this.menuForegroundAlpha('73'),
                          outerSize: this.outerSize(),
                          onSelect: () => this.topActions?.selectBottomAction(kind),
                          onLongSelect: () => this.topActions?.longSelectBottomAction(kind)
                        }).width(this.outerSize())
                      }, (kind: ReaderControlKind) => kind)
                    }.width('100%').justifyContent(FlexAlign.SpaceBetween)
                  }, (_row: ReaderControlKind[], rowIndex: number) => `${_pageIndex}-${rowIndex}`)
                }.width('100%').justifyContent(FlexAlign.Center)
              }, (_rows: ReaderControlKind[][], pageIndex: number) => `${pageIndex}`)
            }
              .width('100%')
              .index(this.bottomActionPageIndex())
              // 高度算式参数化：`+ 24` / `+ 8` 是「按钮高 + 标签行高」多出来的部分；
              // 行数 > 1 时还要补 `(行数 - 1) * 12` 的行间距（上游 spacedBy(12.dp)），
              // 再加本行的上下内边距（top 12 + bottom 玻璃档 6）。
              .height((this.showBottomActionText ? this.outerSize() + 24 : this.outerSize() + 8)
                * Math.max(1, Math.min(2, this.bottomRowCount))
                + Math.max(0, Math.max(1, Math.min(2, this.bottomRowCount)) - 1) * BOTTOM_ACTION_ROW_GAP
                + BOTTOM_ACTION_TOP_PADDING
                + (this.buttonGlassEnabled() ? 6 : 0))
              .loop(false)
              .indicator(false)
              .onChange((pageIndex: number) => this.currentBottomActionPage = pageIndex)
              // 上游 `ReadBookMenuBarBottom.kt:213` 是 `Spacer(Modifier.height(12.dp))` 隔开
              // seekbar 行与工具行；`:261` 工具行 `padding(bottom = toolButtonsBottomPadding)`
              // 即玻璃档 6dp。本地原先写 top 4 / bottom 17，两项都不对。
              .padding({
                left: 8,
                right: 8,
                top: 12,
                bottom: this.buttonGlassEnabled() ? 6 : 0
              })
          }
        }
      }.width('100%').padding({
        left: 8,
        right: 8,
        // 上游 `ReadBookMenuBarBottom.kt:118-125`：`padding(top = 8.dp, bottom = contentBottomPadding)`，
        // `contentBottomPadding = bottomPadding - toolButtonsBottomPadding`（夹 0 以上）；
        // `bottomPadding` 非悬浮时是 `navBarHeight + 16.dp`（`ReadBookMenuBar.kt:629`），
        // 工具行自己再补 `toolButtonsBottomPadding`（玻璃档 6dp），两者相加 = navBarHeight + 16。
        // 本地 `appBottomInset` 等价 navBarHeight。悬浮档走 `:641` 的 else 分支，`bottomPadding` 是 16.dp
        // （不是 0——只有路由页 `:655/698/...` 才是 `navBarHeight else 0.dp`）。
        top: 8,
        bottom: (this.readMenuFloatingBottomBar ? 16 : this.appBottomInset + 16)
          - (this.buttonGlassEnabled() ? 6 : 0)
      })
        // 高度实测挂在内层内容 Column 上，理由见文件头第 3 条。
        .onAreaChange((_oldValue: Area, newValue: Area) => {
          const height = px2vp(Number(newValue.height));
          if (height > 0 && Math.abs(height - this.barHeightVp) > 0.5) {
            this.barHeightVp = height;
          }
        })
    }
    // 容器几何（宽度 / 对齐 / 背景 / 渐变 / 描边 / 模糊 / 圆角 / 外边距）由调用点补，
    // 理由见文件头第 1 条：这些修饰必须与页面那一层同层，写进本组件内部根节点不生效或错层。
  }

  // ---- 样式委托人：控制器缺省时退回中性值，避免 undefined 调用把整块渲染打断 ----
  private menuForeground(): string {
    return this.menuStyle?.readerMenuForeground() ?? '#FFFFFF';
  }

  private menuAccentTint(): string {
    return this.menuStyle?.readerMenuAccentTint() ?? '#B1D18A';
  }

  private menuForegroundAlpha(suffix: string): string {
    return this.menuStyle?.readerMenuForegroundAlpha(suffix) ?? '#33FFFFFF';
  }

  private menuSelectedFill(): string {
    return this.menuStyle?.readerMenuSelectedFill() ?? '#33FFFFFF';
  }

  private menuItemFill(selected: boolean, iconStyle: number): string {
    return this.menuStyle?.readerMenuItemFill(selected, iconStyle) ?? '#00000000';
  }

  private outerSize(): number {
    return this.menuStyle?.readerBottomActionOuterSize() ?? 40;
  }

  private buttonGlassEnabled(): boolean {
    return this.menuStyle?.readerBottomBarButtonGlassEnabled() ?? false;
  }

  // ---- 动作委托人 ----
  private bottomActionPages(): ReaderControlKind[][][] {
    return this.topActions?.getBottomActionPages() ?? [];
  }

  private bottomActionPageIndex(): number {
    return this.topActions?.getBottomActionPageIndex() ?? 0;
  }

  private actionLabel(kind: ReaderControlKind): string {
    return this.topActions?.getBottomActionLabel(kind) ?? kind;
  }

  private actionBadgeCount(kind: ReaderControlKind): number {
    return this.topActions?.getBottomActionBadgeCount(kind) ?? 0;
  }

  private actionActive(kind: ReaderControlKind): boolean {
    return this.topActions?.isReaderActionActive(kind) ?? false;
  }

  private progressAccessibilityText(): string {
    return this.topActions?.getProgressAccessibilityText() ?? '';
  }
}
