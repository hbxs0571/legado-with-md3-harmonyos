/**
 * 阅读页正文画布视图族（批12 从 pages/ReaderPage.ets 的 build() 抽出）。
 *
 * 这一段是 build() 里 `if (this.usesReaderCanvas())` 整块：正文 Canvas、
 * 书签角标、画布选区菜单、行内快速标记面板、取色弹层，以及挂在最外层 Stack 上的
 * 三组手势（长按选词 / 横向翻页 / 纵向连续滚动 / 下拉书签）。
 *
 * 抽出手法沿用 `ReaderTopBarView.ets` 的既定做法：控制器与页面方法按值传入，
 * 写页面 @State 走 `setXxx` 回调，读页面字段一律走 `getXxx: () => T` 而不是传值快照——
 * 这段里多个字段是「先读后写」的手势状态机（`scrollDragLastY` / `canvasSuppressTap` /
 * `canvasSelectionDragging` 等），deps 对象一次 build 只构造一次，若传值，
 * 后续帧的手势回调读到的会是构造时的旧值，滚动回弹 / 长按选区 / 书签下拉三条行为会坏。
 *
 * 渲染结构、顺序与修饰链逐字保持不变，z 序不变。
 */
import { ReaderQuickMarkPanel } from '../../components/ReaderQuickMarkPanel';
import { UiColorSheet } from '../../components/settings/UiColorSheet';
import { Strings } from '../../lib/Strings';
import { ReaderMarkingEffect } from '../../model/ReaderMarking';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { ReaderPaddingSettings } from '../../data/repository/ReaderSettingsRepository';
import { readerLengthToNumber } from '../core/style/ReaderCanvasStyleCodec';
import { ReaderAccessibilityController } from '../core/a11y/ReaderAccessibilityController.ets';
import { ReaderTapDispatchController } from '../core/tap/ReaderTapDispatchController.ets';
import { ReaderCanvasRenderController } from '../core/canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasSelectionController } from '../core/canvas/ReaderCanvasSelectionController.ets';
import { ReaderInfoController } from '../core/info/ReaderInfoController.ets';
import { ReaderBookmarkController } from '../core/mark/ReaderBookmarkController.ets';
import { ReaderQuickMarkController } from '../core/mark/ReaderQuickMarkController.ets';
import { ReaderPaginationController } from '../core/page/ReaderPaginationController.ets';
import { ReaderPageTurnController } from '../core/page/ReaderPageTurnController.ets';
import { ReaderProgressController } from '../core/page/ReaderProgressController.ets';
import { bookmarkBadgeRibbon, ReaderReminderViewDeps } from './ReaderReminderView.ets';
import { readerMarkingSelectionMenu, ReaderSelectionMenuViewDeps } from './ReaderSelectionMenuView.ets';

// 与 `ReaderPage.CANVAS_ID` / `ReaderPage.STACK_ID` 同值（`:1017` / `:1025`）。
// 不动页面上的定义，也不动 `ReaderCanvasSelectionController` 里的镜像 `ReaderPageStatics`。
const READER_CANVAS_ID: string = 'reader_canvas';
const READER_ROOT_STACK_ID: string = 'reader_root_stack';

export interface ReaderCanvasViewDeps {
  // ---- 控制器（画布段直接读它们的只读方法 / 调用动作） ----
  readerAccessibilityControllerLogic: ReaderAccessibilityController;
  readerTapDispatchControllerLogic: ReaderTapDispatchController;
  readerCanvasRenderControllerLogic: ReaderCanvasRenderController;
  readerCanvasSelectionControllerLogic: ReaderCanvasSelectionController;
  readerInfoControllerLogic: ReaderInfoController;
  readerBookmarkControllerLogic: ReaderBookmarkController;
  readerQuickMarkControllerLogic: ReaderQuickMarkController;
  readerPaginationControllerLogic: ReaderPaginationController;
  readerPageTurnControllerLogic: ReaderPageTurnController;
  readerProgressControllerLogic: ReaderProgressController;

  // ---- 页面方法与 ArkUI 上下文 ----
  // getUIContext 是 ArkUI 组件基类的内置方法，不能拿来当页面访问器名，故用 uiContext。
  uiContext: () => UIContext;
  usesReaderCanvas: () => boolean;
  quickMarkPanelWidth: () => number;
  readerStatusBarReserve: () => number;
  readerReminderViewDeps: () => ReaderReminderViewDeps;
  readerSelectionMenuViewDeps: () => ReaderSelectionMenuViewDeps;
  effectivePageAnim: () => number;

  // ---- 只读状态（全部走函数，见文件头「不能传值快照」） ----
  getReaderCanvasContext: () => DrawingRenderingContext;
  getPaddingSettings: () => ReaderPaddingSettings;
  getPageTurnOffsetX: () => number;
  getPageTurnOffsetY: () => number;
  getPageTurnOpacity: () => number;
  getBookmarkPullOffset: () => number;
  getCanvasSelectionMenuVisible: () => boolean;
  getCanvasSelectionMenuProgress: () => number;
  getCanvasSelectionMenuClosing: () => boolean;
  getCanvasSelectionMenuX: () => number;
  getCanvasSelectionMenuY: () => number;
  getCanvasSelectionMenuWidthVp: () => number;
  getCanvasSelectionMenuHeightVp: () => number;
  getCanvasSelectionStart: () => number;
  getReaderContentWidth: () => number;
  getViewportHeight: () => number;
  getQuickMarkVisible: () => boolean;
  getQuickMarkStyle: () => ReaderMarkingEffect;
  getQuickMarkColor: () => string;
  getQuickMarkNote: () => string;
  getQuickMarkExistingId: () => string;
  getQuickMarkAnchorX: () => number;
  getQuickMarkAnchorY: () => number;
  getQuickMarkColorPickerVisible: () => boolean;
  getQuickMarkColorSeed: () => string;
  getReaderHighlightRules: () => ReaderHighlightRule[];
  getThemeColorSurfaceTertiary: () => string;
  getReaderBackgroundImage: () => string;
  getPaperColor: () => string;
  getCanvasLongPressX: () => number;
  getCanvasLongPressY: () => number;
  getCanvasSuppressTap: () => boolean;
  getCanvasSelectionDragging: () => number;
  getCanvasHandleStartX: () => number;
  getCanvasHandleStartY: () => number;
  getCanvasHandleEndX: () => number;
  getCanvasHandleEndY: () => number;
  getCanvasHandleGrabOffsetY: () => number;
  getScrollGestureDragged: () => boolean;
  getScrollDragLastY: () => number;
  getScrollDragBoundaryTurned: () => boolean;
  getScrollDragHitBoundary: () => boolean;
  getSwipeToAddBookmark: () => boolean;
  getOnTurnChapterBoundary: () => (delta: number) => void;

  // ---- 写状态（页面 @State，全局 @Builder 没有 this，只能回调转交） ----
  setReaderCanvasReady: (value: boolean) => void;
  setReaderCanvasOffsetYVp: (value: number) => void;
  setCanvasSelectionMenuWidthVp: (value: number) => void;
  setCanvasSelectionMenuHeightVp: (value: number) => void;
  setCanvasSelectionMenuX: (value: number) => void;
  setCanvasSelectionMenuY: (value: number) => void;
  setCanvasSelectionDragging: (value: number) => void;
  setCanvasLongPressX: (value: number) => void;
  setCanvasLongPressY: (value: number) => void;
  setCanvasSuppressTap: (value: boolean) => void;
  setCanvasHandleGrabOffsetX: (value: number) => void;
  setCanvasHandleGrabOffsetY: (value: number) => void;
  setCanvasHandleDragCenterYPx: (value: number | undefined) => void;
  setReaderContentWidth: (value: number) => void;
  setViewportHeight: (value: number) => void;
  setHorizontalDragLocked: (value: boolean) => void;
  setHorizontalDragLastOffsetVp: (value: number) => void;
  setPageTurnAnimating: (value: boolean) => void;
  setScrollDragLastY: (value: number) => void;
  setScrollDragBoundaryTurned: (value: boolean) => void;
  setScrollDragHitBoundary: (value: boolean) => void;
  setScrollGestureDragged: (value: boolean) => void;
  setBookmarkWillRemove: (value: boolean) => void;
  setBookmarkPullOffset: (value: number) => void;
  setBookmarkPullArmed: (value: boolean) => void;
  setQuickMarkStyle: (value: ReaderMarkingEffect) => void;
  setQuickMarkColor: (value: string) => void;
  setQuickMarkNote: (value: string) => void;
  setQuickMarkColorPickerVisible: (value: boolean) => void;
}

/** 正文画布（含书签角标 / 选区菜单 / 快速标记 / 取色弹层 / 四组手势）。 */
@Builder
export function readerCanvasLayer(deps: ReaderCanvasViewDeps) {
if (deps.usesReaderCanvas()) {
  Stack({ alignContent: Alignment.TopEnd }) {
    Column() {
      // 页眉也搬进画布（见 headerDecoration）：这里不再放 ArkUI 节点，
      // 否则 Canvas 会被压矮一整条页眉，正文原点又会与 layout.originYpx 重复偏移。
      // 章标题不再是画布外的 ArkUI 组件：它已经作为带 `titleFontScale` 的标题行
      // 排进块流，跟着正文一起翻页、一起滚动（上游 `ReaderPaginator.kt:1112-1116`）。
      // 旧实现在这里插 `ReaderTitleSegments`，滚动模式下标题不参与滚动栈平移，
      // 就是 KI-REL2「标题与正文分离」。
      // 正文：单个 Canvas 逐行绘制（对齐上游 ReaderCanvasSurface）。
      // 四页窗口按 z 序画进同一张画布，因此不能有多个 Canvas 抢同一个 context。
      Canvas(deps.getReaderCanvasContext())
        .id(READER_CANVAS_ID)
        .width('100%')
        .layoutWeight(1)
        // 画布是纯绘制、自身没有任何文字节点，读屏软件原本读不到正文。
        // 上游用 `clearAndSetSemantics` 把整页文本、书签状态、翻页动作一次性挂上去
        // （`ReaderCanvasSurface.kt:922-980`），这里同样把描述、状态与两个自定义动作挂在画布上。
        .accessibilityText(deps.readerAccessibilityControllerLogic.getCanvasAccessibilityDescription())
        .accessibilityStateDescription(deps.readerAccessibilityControllerLogic.getCanvasAccessibilityStateDescription())
        .accessibilityCustomActions(deps.readerAccessibilityControllerLogic.canvasAccessibilityActions())
        // 上游 `ReaderCanvasSurface.kt:935` 在 clearAndSetSemantics 里给画布挂
        // `onClick(label = menuDescription) { showComposeAccessibilityMenu(); true }`：
        // 读屏用户双击画布呼出阅读菜单。ArkUI 侧精确等价物是 accessibilityRole + 拦截
        // ACCESSIBILITY_CLICK —— 只拦读屏双击，普通触摸点击照旧走翻页手势，不会互相抢。
        // （上游的 click label 文案「菜单」在 ArkUI 没有承载位，不加近似文案。）
        .accessibilityRole(AccessibilityRoleType.PAPER_PAGE)
        .onAccessibilityActionIntercept((action: AccessibilityAction): AccessibilityActionInterceptResult => {
          if (action === AccessibilityAction.ACCESSIBILITY_CLICK) {
            deps.readerTapDispatchControllerLogic.showReaderComposeActionMenu();
            return AccessibilityActionInterceptResult.ACTION_INTERCEPT;
          }
          return AccessibilityActionInterceptResult.ACTION_CONTINUE;
        })
        .onReady(() => {
          deps.setReaderCanvasReady(true);
          deps.readerCanvasRenderControllerLogic.paintReaderCanvas();
        })
        .onAreaChange((oldArea: Area, newArea: Area) => {
          // 菜单要定位在外层 Stack 里，记下画布自己的纵向偏移（Area 的 position 单位是 vp）
          deps.setReaderCanvasOffsetYVp(readerLengthToNumber(newArea.position.y ?? 0));
          // 页眉页脚都搬进画布后 Canvas 实测高度里同时含状态栏占位与这两段预留，
          // 都要扣掉才是「正文区高」；漏一段就会让实测值比公式多一整条装饰，
          // syncReaderCanvasBodyHeight 再触发 rebuildReaderPages()，批 3 的抖动就回来了。
          deps.readerCanvasRenderControllerLogic.syncReaderCanvasBodyHeight(readerLengthToNumber(newArea.height) -
            deps.readerStatusBarReserve() -
            (deps.readerInfoControllerLogic.isReaderHeaderVisible() ? deps.readerInfoControllerLogic.getReaderInfoReserve(true) : 0) -
            (deps.readerInfoControllerLogic.isReaderFooterVisible() ? deps.readerInfoControllerLogic.getReaderInfoReserve(false) : 0));
          deps.readerCanvasRenderControllerLogic.paintReaderCanvas();
        })
      // 页脚已搬进画布（见 footerDecoration）：这里不再放 ArkUI 节点，
      // 否则 Canvas 会被压矮一整条页脚、装饰线又会浮在界面层而不是纸上。
    }
    .width('100%')
    .height('100%')
    // 左右内边距一律由每一列自己带（见正文那层 Row）。外层再加一次会让单页
    // 的左边距变成两倍（16vp → 32vp），右边距则被列宽顶出屏幕。
    .padding({
      left: 0,
      right: 0,
      top: deps.getPaddingSettings().paddingTop,
      bottom: deps.getPaddingSettings().paddingBottom
    })
    .translate({ x: deps.getPageTurnOffsetX(), y: deps.getPageTurnOffsetY() + deps.getBookmarkPullOffset() })
    .opacity(deps.getPageTurnOpacity())
    // 书签角标贴在正文区右上角；与正文同属这层 Stack，翻页动画和下拉偏移一并作用。
    if (deps.readerBookmarkControllerLogic.shouldShowBookmarkBadge()) {
      Column() {
        bookmarkBadgeRibbon(deps.readerReminderViewDeps())
      }
      // 上游 leftPx = 页宽 - 右内边距 - 6dp - 角标宽度，即右边距为「右内边距 + 6dp」；
      // topPx = 正文视口顶边，与页眉不重叠。
      .margin({
        top: deps.readerStatusBarReserve() +
          deps.getPaddingSettings().paddingTop + (deps.readerInfoControllerLogic.isReaderHeaderVisible() ? deps.readerInfoControllerLogic.getReaderInfoReserve(true) : 0),
        right: deps.getPaddingSettings().paddingRight + 6
      })
      .translate({ x: deps.getPageTurnOffsetX(), y: deps.getPageTurnOffsetY() + deps.getBookmarkPullOffset() })
      .opacity(deps.getPageTurnOpacity())
    }
    // 画布选区菜单：浮在选区上方（放不下就挪到下方），复用老路径同一套菜单项
    if ((deps.getCanvasSelectionMenuVisible() || deps.getCanvasSelectionMenuProgress() > 0.01) &&
      deps.getCanvasSelectionStart() >= 0) {
      Column() {
        readerMarkingSelectionMenu(deps.readerSelectionMenuViewDeps())
      }
      .position({ x: deps.getCanvasSelectionMenuX(), y: deps.getCanvasSelectionMenuY() })
      // 进出场逐档对齐上游 SelectionMenuMotion.kt：入场 fadeIn 360 / scaleIn 400、
      // 退场 fadeOut 320 / scaleOut 280；缩放值入场 0.94→1、退场 1→0.96。
      // 本地只有一条 progress 在跑（整段时长取入场 400、退场 320），所以：
      //   透明度入场乘 400/360 先到 1（等价 360ms 走完），退场不缩放时长（320ms 走完）；
      //   缩放入场 0.94 + 0.06p、退场 0.96 + 0.04p。
      .opacity(deps.getCanvasSelectionMenuClosing()
        ? deps.getCanvasSelectionMenuProgress()
        : Math.min(1, deps.getCanvasSelectionMenuProgress() * 400 / 360))
      .scale({
        x: deps.getCanvasSelectionMenuClosing()
          ? 0.96 + 0.04 * deps.getCanvasSelectionMenuProgress()
          : 0.94 + 0.06 * deps.getCanvasSelectionMenuProgress(),
        y: deps.getCanvasSelectionMenuClosing()
          ? 0.96 + 0.04 * deps.getCanvasSelectionMenuProgress()
          : 0.94 + 0.06 * deps.getCanvasSelectionMenuProgress()
      })
      // 卡片是按内容自适应宽高的，锚点需要实测尺寸才能把它夹进屏幕
      .onAreaChange((_oldArea: Area, newArea: Area) => {
        const widthVp = Number(newArea.width);
        const heightVp = Number(newArea.height);
        if (Math.abs(widthVp - deps.getCanvasSelectionMenuWidthVp()) > 0.5) {
          deps.setCanvasSelectionMenuWidthVp(widthVp);
        }
        if (Math.abs(heightVp - deps.getCanvasSelectionMenuHeightVp()) > 0.5) {
          deps.setCanvasSelectionMenuHeightVp(heightVp);
        }
        // 上面更新的是「下一帧」锚点用的实际尺寸。展开态条目折行后实测比上一帧宽，
        // 右端会顶出屏幕被裁（实测 1056px 卡片停在 x=224，右侧 80px 不可见）。
        // 这里用刚量到的尺寸把位置收回屏内，位置变化不会再改尺寸，不会自激。
        if (widthVp > 0 && deps.getReaderContentWidth() > 0) {
          const maxX = Math.max(4, deps.getReaderContentWidth() - widthVp - 4);
          if (deps.getCanvasSelectionMenuX() > maxX) {
            deps.setCanvasSelectionMenuX(maxX);
          }
        }
        if (heightVp > 0 && deps.getViewportHeight() > 0) {
          const maxY = Math.max(0, deps.getViewportHeight() - heightVp - 4);
          if (deps.getCanvasSelectionMenuY() > maxY) {
            deps.setCanvasSelectionMenuY(maxY);
          }
        }
      })
    }
    // 批5（:127）行内快速标记面板：锚在划词菜单让出来的位置（菜单本来就贴着选区），
    // 七种样式 + 备注 + 应用/删除；落库走 Index 侧标记仓储，不经过标记编辑 Sheet。
    if (deps.getQuickMarkVisible()) {
      // 上游是 Popup(dismissOnClickOutside = true)：这里用透明遮罩承担「点外部关闭」，
      // 遮罩本身不画任何东西，只截获点击。
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Transparent)
        .onClick(() => deps.readerQuickMarkControllerLogic.closeQuickMarkPanel())
      Column() {
        ReaderQuickMarkPanel({
          panelWidth: deps.quickMarkPanelWidth(),
          quickStyle: deps.getQuickMarkStyle(),
          quickColor: deps.getQuickMarkColor(),
          quickNote: deps.getQuickMarkNote(),
          existingMarking: deps.getQuickMarkExistingId().length > 0,
          highlightRules: deps.getReaderHighlightRules(),
          // 点样式/颜色/规则都立即落库（上游 MarkingSelectionMenu 的 onApply 即点即调）
          onStyleChange: (style: ReaderMarkingEffect, color: string) => {
            deps.setQuickMarkStyle(style);
            deps.setQuickMarkColor(color);
            deps.readerQuickMarkControllerLogic.applyQuickMarking();
          },
          onColorChange: (color: string) => {
            deps.setQuickMarkColor(color);
            deps.readerQuickMarkControllerLogic.applyQuickMarking();
          },
          onRulePick: (rule: ReaderHighlightRule) => {
            deps.setQuickMarkStyle(deps.readerQuickMarkControllerLogic.quickMarkRuleEffect(rule));
            const ruleColor = deps.readerQuickMarkControllerLogic.quickMarkRuleColor(rule);
            if (ruleColor.length > 0) {
              deps.setQuickMarkColor(ruleColor);
            }
            deps.readerQuickMarkControllerLogic.applyQuickMarking();
          },
          onCustomColor: () => {
            deps.readerQuickMarkControllerLogic.openQuickMarkColorPicker();
          },
          onNoteChange: (note: string) => {
            deps.setQuickMarkNote(note);
            // 预览跟着备注走（上游 previewStyle 变化触发重组 → 画布重绘）
            deps.readerCanvasRenderControllerLogic.paintReaderCanvas();
          },
          // 备注 450ms 防抖到期后自动落库（上游 LaunchedEffect(note) { delay(450); onApply })
          onAutoApply: () => {
            deps.readerQuickMarkControllerLogic.applyQuickMarkingKeepingPanel();
          },
          onDelete: () => {
            deps.readerQuickMarkControllerLogic.deleteQuickMarking();
          }
        })
      }
      .position({ x: deps.getQuickMarkAnchorX(), y: deps.getQuickMarkAnchorY() })
      .onAreaChange((_old: Area, now: Area) => {
        deps.readerQuickMarkControllerLogic.onQuickMarkPanelSizeChanged(Number(now.height));
      })
      // 进出场对齐上游 `SelectionMenuMotion`：入场 fadeIn 360 + scaleIn 400（0.94 → 1），
      // 退场 fadeOut 320 + scaleOut 280（1 → 0.96），上游用 AnimatedVisibility 承载同一套规格。
      .transition(TransitionEffect.asymmetric(
        TransitionEffect.OPACITY.animation({ duration: 360, curve: Curve.FastOutSlowIn })
          .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 })
            .animation({ duration: 400, curve: Curve.FastOutSlowIn })),
        TransitionEffect.OPACITY.animation({ duration: 320, curve: Curve.FastOutSlowIn })
          .combine(TransitionEffect.scale({ x: 0.96, y: 0.96 })
            .animation({ duration: 280, curve: Curve.FastOutSlowIn }))))
    }
    // 上游 MarkingSelectionMenu.kt:369-380：自定义颜色弹 ColorPickerSheet，
    // 选完把颜色写回并立即落库（useRules = false; selectedRuleId = null）。
    if (deps.getQuickMarkColorPickerVisible()) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#52000000')
        .onClick(() => { deps.setQuickMarkColorPickerVisible(false); })
      Column() {
        UiColorSheet({
          title: Strings.get('select_color'),
          initialColor: deps.getQuickMarkColorSeed(),
          resetColor: '#63C37D',
          onCancel: () => { deps.setQuickMarkColorPickerVisible(false); },
          onConfirm: (color: string) => {
            deps.setQuickMarkColorPickerVisible(false);
            deps.setQuickMarkColor(color);
            deps.readerQuickMarkControllerLogic.applyQuickMarking();
          }
        })
      }
      .width(deps.quickMarkPanelWidth())
      .constraintSize({ maxHeight: '70%' })
      .alignSelf(ItemAlign.Center)
      .margin({ bottom: 24 })
      .backgroundColor(deps.getThemeColorSurfaceTertiary())
      .borderRadius(28)
      .clip(true)
    }
  }
  .id(READER_ROOT_STACK_ID)
  .width('100%')
  .height('100%')
  // 有自定义背景图片时这层不能压不透明底色，否则图片被盖住。
  .backgroundColor(deps.getReaderBackgroundImage().length > 0 ? '#00000000' : deps.getPaperColor())
  .onAreaChange((oldArea: Area, newArea: Area) => {
    deps.setReaderContentWidth(readerLengthToNumber(newArea.width));
    deps.setViewportHeight(readerLengthToNumber(newArea.height));
    deps.readerPaginationControllerLogic.rebuildReaderPages();
  })
  .gesture(GestureGroup(GestureMode.Parallel,
    // 画布选区（阶段 C）：长按选词 → 拖把手。上游 LONG_PRESS_TIMEOUT_MILLIS = 600L。
    LongPressGesture({ repeat: false, duration: 600 })
      .onAction((event: GestureEvent) => {
        const finger = event.fingerList !== undefined && event.fingerList.length > 0
          ? event.fingerList[0] : undefined;
        if (finger === undefined) {
          return;
        }
        const context = deps.uiContext();
        deps.setCanvasLongPressX(context.vp2px(finger.localX));
        // 手势挂在最外层 Stack 上，文字画布的局部坐标 = 手指坐标 - 画布自身偏移
        deps.setCanvasLongPressY(deps.readerCanvasSelectionControllerLogic.canvasContentY(
          deps.readerCanvasSelectionControllerLogic.canvasViewportY(context, finger.localY)));
        deps.readerCanvasSelectionControllerLogic.startCanvasSelectionAt(deps.getCanvasLongPressX(), deps.getCanvasLongPressY());
        deps.setCanvasSuppressTap(true);
      }),
    TapGesture().onAction((event: GestureEvent) => {
      const finger = event.fingerList[0];
      if (finger !== undefined) {
        if (deps.getCanvasSuppressTap()) {
          deps.setCanvasSuppressTap(false);
          // 抬手即收起放大镜：上游 ReaderCanvasSurface.kt:1383 在 released 分支把
          // selectionMagnifierSource 置 null。长按起选时显示、抬手不收起的话，
          // 放大镜浮层会一直盖在划词菜单上方，把左侧几项的点击全吃掉。
          deps.readerCanvasSelectionControllerLogic.hideSelectionMagnifier();
          return;
        }
        if (deps.getCanvasSelectionStart() >= 0) {
          // 有选区时单击先收掉选区与菜单，不要误触翻页/菜单热区
          deps.readerCanvasSelectionControllerLogic.clearCanvasSelection();
          return;
        }
        // 本次手势只要拖动过，这次 tap 一律丢弃（见 scrollTapSuppressUntil 的注释）。
        // `GestureGroup(GestureMode.Parallel, …)` 下 Pan 与 Tap 会同时成立，
        // 一次上滑结束时会多出一次「按抬手点分区执行」的 tap。不能靠时间闸门：
        // 设备实测 TapGesture 的 onAction 先于 Pan 的 onActionEnd 求值，
        // 那时刻闸门还没刷新。用「本手势拖动过」这个既成事实判定才稳。
        if (deps.getScrollGestureDragged()) {
          return;
        }
        deps.readerTapDispatchControllerLogic.handleReaderTapAt(finger.localX, finger.localY);
      }
    }),
    PanGesture({ direction: PanDirection.Horizontal })
      .onActionStart((event: GestureEvent) => {
        // 先判有没有抓到选区把手：抓到了这一段拖动就只挪把手，不翻页
        if (deps.getCanvasSelectionStart() < 0) {
          deps.setCanvasSelectionDragging(0);
          deps.setHorizontalDragLocked(false);
          deps.setHorizontalDragLastOffsetVp(0);
          return;
        }
        const context = deps.uiContext();
        const finger = event.fingerList !== undefined && event.fingerList.length > 0
          ? event.fingerList[0] : undefined;
        if (finger === undefined) {
          return;
        }
        const hitX = context.vp2px(finger.localX);
        const hitY = deps.readerCanvasSelectionControllerLogic.canvasContentY(deps.readerCanvasSelectionControllerLogic.canvasViewportY(context, finger.localY));
        deps.setCanvasSelectionDragging(deps.readerCanvasSelectionControllerLogic.canvasHandleHit(hitX, hitY));
        if (deps.getCanvasSelectionDragging() !== 0) {
          const fingerX = context.vp2px(finger.localX);
          const fingerY = deps.readerCanvasSelectionControllerLogic.canvasContentY(
            deps.readerCanvasSelectionControllerLogic.canvasViewportY(context, finger.localY));
          const centerX = deps.getCanvasSelectionDragging() === 1
            ? deps.getCanvasHandleStartX() : deps.getCanvasHandleEndX();
          const centerY = deps.getCanvasSelectionDragging() === 1
            ? deps.getCanvasHandleStartY() : deps.getCanvasHandleEndY();
          deps.setCanvasHandleGrabOffsetX(fingerX - centerX);
          deps.setCanvasHandleGrabOffsetY(fingerY - centerY);
          deps.readerCanvasSelectionControllerLogic.fadeCanvasHandleForDrag(deps.getCanvasSelectionDragging());
          // F-66：抓到手柄立刻按当前端点显示放大镜（上游 :1149 同一时机）。
          // 上游 draggedHandleCenter = change.position - handleGrabOffset，
          // 抓取瞬间它就等于原圆心，所以这里同样用「手指 − 偏移」而不是手指本身。
          deps.setCanvasHandleDragCenterYPx(fingerY - deps.getCanvasHandleGrabOffsetY());
          deps.readerCanvasSelectionControllerLogic.syncSelectionMagnifier(deps.getCanvasSelectionDragging());
        }
      })
      .onActionUpdate((event: GestureEvent) => {
        if (deps.getCanvasSelectionDragging() === 0) {
          // 拖拽期就把页面跟着手指挪（上游 ReaderCanvasSurface.kt:1304-1330）：
          // 越过 touch-slop 时锁定方向并记下锁定点，之后位移从锁定点算起。
          deps.readerPageTurnControllerLogic.updateHorizontalPageDrag(event);
          return;
        }              const context = deps.uiContext();
        const finger = event.fingerList !== undefined && event.fingerList.length > 0
          ? event.fingerList[0] : undefined;
        if (finger === undefined) {
          return;
        }
        deps.readerCanvasSelectionControllerLogic.dragCanvasSelectionTo(context.vp2px(finger.localX),
          deps.readerCanvasSelectionControllerLogic.canvasContentY(deps.readerCanvasSelectionControllerLogic.canvasViewportY(context, finger.localY)));
      })
      .onActionEnd((event: GestureEvent) => {
        if (deps.getCanvasSelectionDragging() !== 0) {
          deps.setCanvasSelectionDragging(0);
          deps.readerCanvasSelectionControllerLogic.restoreCanvasHandleAlpha();
          // F-66：松手即收起放大镜（上游 finally 里 selectionDragHandleCenter = null，
          // `selectionMagnifierSource` 由 selectionCursorCenter 返回 null 自然失效）。
          deps.readerCanvasSelectionControllerLogic.hideSelectionMagnifier();
          deps.readerCanvasRenderControllerLogic.paintReaderCanvas();
          return;
        }
        deps.readerPageTurnControllerLogic.finishHorizontalPageDrag(event);
      }),
    // 连续滚动的纵向拖动：delta 符号直接沿用 ArkUI 的 offsetY（手指向下为正），
    // 与上游 ReaderCanvasSurface.kt 拿 moveDelta.y 当 delta 同口径。
    // 拖拽期就会跨页（applyReaderScrollDelta 内部改 currentPageIndex），
    // 所以抬手时不需要再收口。
    PanGesture({ direction: deps.readerPageTurnControllerLogic.usesCanvasScroll() ? PanDirection.Vertical : PanDirection.None })
      .onActionStart(() => {
        deps.readerPageTurnControllerLogic.cancelTurnAnimator();
        deps.setPageTurnAnimating(false);
        deps.setScrollDragLastY(0);
        deps.setScrollDragBoundaryTurned(false);
        deps.setScrollDragHitBoundary(false);
        // 复位「本手势拖动过」：Parallel 手势组里 Pan 与 Tap 同时成立，
        // 抬手那一刻的 TapGesture 会按抬手点分区再翻一页（见 scrollGestureDragged）。
        deps.setScrollGestureDragged(false);
      })
      .onActionUpdate((event: GestureEvent) => {
        // ArkUI 的 offsetY 是相对手势起点的累计量，apply 要的是逐帧 delta
        const rawDeltaVp = event.offsetY - deps.getScrollDragLastY();
        // 基准跳变保护（2026-11-29 修，滚动回弹第五轮）。
        //
        // ArkUI 的 `event.offsetY` 是「相对手势起点」的累计量，本地靠相邻帧差分
        // 还原逐帧增量。而上游拿的是 `positionChange().y`（`ReaderCanvasSurface.kt`
        // 的 `moveDelta.y`），那是逐帧位置差，根本没有「累计基准」这回事。
        //
        // 换章重排会重建手势节点，`offsetY` 基准随之归零，而 `scrollDragLastY`
        // 还留着旧值 ⇒ 差分算出一帧巨大的反向位移。设备上量到的实例：章末短页
        // （extent 220vp、offset 在页顶 -20vp）之后，一帧内 `currentPageIndex`
        // 从 10 退到 9、`scrollOffset` 从 -20 跳到 -690，直接换回上一章。
        // 这就是「向上滑却往回弹」的直接来源。
        //
        // 判据取半屏：真实手指一帧不可能移动超过半屏，超过就是基准重建。
        if (Math.abs(rawDeltaVp) > deps.getViewportHeight() * 0.5) {
          deps.setScrollDragLastY(event.offsetY);
          return;
        }
        const deltaVp = rawDeltaVp;
        if (deltaVp === 0) {
          return;
        }
        deps.setScrollGestureDragged(true);
        deps.setScrollDragLastY(event.offsetY);
        // KI-REL1：拖动期到达章末就要换章。此前这里丢掉返回值，章末只亮
        // 「继续滑动以加载下一章…」提示页而不换章；慢速拖到章末再松手时速度不足
        // 8vp，惯性直接 return，于是永远停在本章末页——这正是「跳章」的另一半。
        // 与分页翻页、惯性滚动同口径：命中边界就转成换章。
        //
        // 页层批次 4：这里**不再**在发过请求后丢弃后续帧。旧实现一命中边界就把
        // `scrollDragBoundaryTurned` 当闸门、`return` 掉所有帧，而换章要
        // `await readChapter` 读盘，那段时间手指还在动、画面却完全不动 ——
        // 用户只能松手再滑一次。现在帧照常喂给 `applyReaderScrollDelta`：
        // 章末之后是占位页/邻章页，位移能继续往前走，画面跟着手指走。
        // 闸门只负责「一次拖动只发一次换章请求」，防连跳。
        const hitBoundary = deps.readerPaginationControllerLogic.applyReaderScrollDelta(deps.uiContext().vp2px(deltaVp));
        if (hitBoundary) {
          deps.setScrollDragHitBoundary(true);
        }
        if (hitBoundary && !deps.getScrollDragBoundaryTurned()) {
          deps.setScrollDragBoundaryTurned(true);
          deps.readerPageTurnControllerLogic.cancelTurnAnimator();
          deps.readerProgressControllerLogic.updateProgress();
          deps.getOnTurnChapterBoundary()(deltaVp < 0 ? 1 : -1);
        }
      })
      .onActionEnd((event: GestureEvent) => {
        deps.readerProgressControllerLogic.updateProgress();
        // 抬手惯性（上游 ReaderCanvasSurface.kt:1414-1452 animateDecay）。
        // 速度沿用 ArkUI 给的 velocityY（vp/s，手指向下为正），与 delta 同号。
        //
        // 2026-11-29 修（滚动回弹）：拖动期撞过边界就不起惯性，对齐上游
        // :1415 的 if (scrollHitBoundary == null)。撞边界时偏移已经被钳在
        // 页边界上，再起 fling 只会每帧重走钳位分支、把画面反复拽回同一处。
        if (!deps.getScrollDragHitBoundary()) {
          deps.readerPageTurnControllerLogic.startReaderScrollFling(event.velocityY ?? 0);
        }
      }),
    PanGesture({ direction: deps.getSwipeToAddBookmark() && deps.effectivePageAnim() !== 3 &&
      deps.getCanvasSelectionStart() < 0
      ? PanDirection.Vertical : PanDirection.None })
      .onActionStart(() => {
        deps.setBookmarkWillRemove(deps.readerBookmarkControllerLogic.hasBookmarkOnCurrentPage());
        deps.setBookmarkPullOffset(0);
        deps.setBookmarkPullArmed(false);
      })
      .onActionUpdate((event: GestureEvent) => deps.readerBookmarkControllerLogic.updateBookmarkPull(event))
      .onActionEnd((event: GestureEvent) => deps.readerBookmarkControllerLogic.finishBookmarkPull(event))
  ))
}
}
