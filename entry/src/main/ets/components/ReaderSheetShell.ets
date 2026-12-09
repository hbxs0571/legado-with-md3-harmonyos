/**
 * 阅读域底部弹层的统一外壳，对应上游
 * ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt 的 Material 默认分支。
 *
 * 逐项对齐（每项带上游出处）：
 * - scrim：上游 `ModalBottomSheet.kt:106` 取 `BottomSheetDefaults.ScrimColor`，即
 *   `SheetDefaults.kt:529-532` 的 `ScrimTokens.ContainerColor.value.copy(ContainerOpacity)`；
 *   `ScrimTokens.kt` 的 `ContainerOpacity = 0.32f`、`PaletteTokens.kt:66-67` 的 `Neutral0` 是纯黑，
 *   合成 `#52000000`。传空串不画。
 * - scrim 淡入淡出：`ModalBottomSheet.kt:143-149` 的 `animateFloatAsState(targetValue =
 *   if (isScrimVisible) 1f else 0f, animationSpec = MotionSchemeKeyTokens.DefaultEffects.value())`，
 *   即 `ExpressiveMotionTokens.kt:24-25` 的 `SpringDefaultEffectsDamping = 1.0f` /
 *   `SpringDefaultEffectsStiffness = 1600.0f`。
 * - 面板滑入滑出：`BottomSheet.kt:135-137` 的 `showMotion = defaultSpatialSpec()`（`ExpressiveMotionTokens.kt:17-18`
 *   `SpringDefaultSpatialDamping = 0.8f` / `SpringDefaultSpatialStiffness = 380.0f`）与
 *   `hideMotion = fastEffectsSpec()`（`:30-31` `SpringFastEffectsDamping = 1.0f` /
 *   `SpringFastEffectsStiffness = 3800.0f`），`:138-141` 的 `SideEffect` 把它们写进 SheetState。
 * - 下滑手势关闭：`ModalBottomSheet.kt:161 gesturesEnabled = sheetGesturesEnabled`（默认 true），
 *   判据是 `SheetDefaults.kt:557 PositionalThreshold = 56.dp` 与 `:559 VelocityThreshold = 125.dp`。
 * - 返回键关闭：`ModalBottomSheet.kt:162 backHandlerEnabled = properties.shouldDismissOnBackPress`，
 *   `ModalBottomSheetProperties.shouldDismissOnBackPress` 默认 true。ArkUI 的 `onBackPress`
 *   只挂在 @Entry 页面上，故由 `ReaderSheetBackStack` 显式登记（见该文件头注释）。
 * - 抓手：上游 `SheetDefaults.kt:570-590 DragHandle`，`width = 32.dp`、`height = 4.dp`、
 *   `shape = MaterialTheme.shapes.extraLarge`（`ShapeTokens.kt:29` 的 `RoundedCornerShape(28.dp)`），
 *   外层 `padding(vertical = DragHandleVerticalPadding)`，即上下各 22dp（`SheetDefaults.kt:788-789`）。
 *   上游 Material 分支的 dragHandle 是 `AppModalBottomSheet.kt:150` 的恒画写法，没有关闭开关。
 * - 顶部圆角：MaterialExpressiveTheme(shapes = Shapes()) 的 extraLarge = 28vp，全仓统一。
 * - 最大宽度：`SheetDefaults.kt:536 SheetMaxWidth = 640.dp`，`BottomSheet.kt:124 maxWidth =
 *   BottomSheetDefaults.SheetMaxWidth` —— 大屏上弹层不拉满。
 * - 高度：上游 heightIn(max = 容器高 * 0.8f)。panelHeight 传 'auto' 时不设 height，
 *   改用 constraintSize({maxHeight:'80%'}) 交给内容撑开并以屏幕 80% 为上限。
 * - 内容内边距：上游 contentPaddingEnabled 时 start/end/bottom 各 16vp。本地各面板
 *   内容区大多已自带 16vp 左右 padding，外壳默认不再叠加（否则双倍缩进）。
 *
 * 注意：对齐上游不等于改造成 bindSheet——阅读页是自绘 Canvas + 自绘浮层，
 * bindSheet 是页面级平台浮层，两者叠一起返回手势/遮挡顺序都要重做。
 */
import { curves } from '@kit.ArkUI';
import { popReaderSheetDismiss, pushReaderSheetDismiss } from './ReaderSheetBackStack';

/** 滑入：ExpressiveMotionTokens SpringDefaultSpatialDamping / SpringDefaultSpatialStiffness。 */
const SHOW_DAMPING: number = 0.8;
const SHOW_STIFFNESS: number = 380.0;
/** 滑出：ExpressiveMotionTokens SpringFastEffectsDamping / SpringFastEffectsStiffness。 */
const HIDE_DAMPING: number = 1.0;
const HIDE_STIFFNESS: number = 3800.0;
/** scrim：ExpressiveMotionTokens SpringDefaultEffectsDamping / SpringDefaultEffectsStiffness。 */
const SCRIM_DAMPING: number = 1.0;
const SCRIM_STIFFNESS: number = 1600.0;
/** `SheetDefaults.kt:536 SheetMaxWidth = 640.dp`。 */
const SHEET_MAX_WIDTH_VP: number = 640;
/** `SheetDefaults.kt:557 PositionalThreshold = 56.dp`。 */
const DISMISS_POSITION_VP: number = 56;
/** `SheetDefaults.kt:559 VelocityThreshold = 125.dp`（Compose 按 dp/秒 计）。 */
const DISMISS_VELOCITY_VP: number = 125;
/** 滑入起始位移（vp）：Compose 是从屏幕底部（面板自身高度之外）上移到位。 */
const SLIDE_IN_OFFSET_VP: number = 400;

@Component
export struct ReaderSheetShell {
  @StorageProp('rsetHandle') rsetHandle: string = '#6A6D77';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1A1B21';
  /** 遮罩色，空串表示不画遮罩。 */
  @Prop scrimColor: string = '#52000000';
  /** 面板底色，空串表示用 surfaceContainer（对应 themeColorSurfaceTertiary）。 */
  @Prop panelColor: string = '';
  @Prop panelWidth: string = '100%';
  /** 面板高度；'auto' 表示内容驱动不设 height。 */
  @Prop panelHeight: string = '70%';
  /** 是否由外壳补 start/end/bottom 16vp 内边距，默认关闭（各面板内容已自带）。 */
  @Prop contentPadding: boolean = false;
  /** 下滑关闭手势，对应上游 `sheetGesturesEnabled`（默认 true）。 */
  @Prop gesturesEnabled: boolean = true;
  onDismiss: () => void = () => {};
  @BuilderParam content: () => void = this.emptyContent;

  /** 是否已出现（驱动 scrim 透明度与面板位移的转场）。 */
  @State private appeared: boolean = false;
  /** 下滑位移（vp），松手回弹或关闭。 */
  @State private dragOffset: number = 0;

  private dismissRef: () => void = () => {};
  /** 本次拖拽的起点位移，拖动过程中累加相对位移。 */
  private dragStartOffset: number = 0;

  @Builder
  emptyContent() {
  }

  aboutToAppear(): void {
    // 返回键登记：上游每个弹层弹出即接管返回键（`shouldDismissOnBackPress = true`）。
    this.dismissRef = (): void => {
      this.onDismiss();
    };
    pushReaderSheetDismiss(this.dismissRef);
    // 首帧后再打开转场，否则 appear 与 build 同帧、看不到动画。
    setTimeout(() => {
      this.appeared = true;
    }, 0);
  }

  aboutToDisappear(): void {
    popReaderSheetDismiss(this.dismissRef);
  }

  private showCurve(): ICurve {
    // ArkUI 的 springMotion 用 response/dampingFraction 表达，上游是 dampingRatio/stiffness。
    // 刚度越大回弹越快、response 越小：按 stiffness 反比折算，保持「滑入明显慢于滑出」
    // 这一上游对比关系（380 → 0.30s，3800 → 0.12s）。
    const response = Math.max(0.1, Math.min(0.6, 114 / SHOW_STIFFNESS));
    return curves.springMotion(response, SHOW_DAMPING);
  }

  private hideCurve(): ICurve {
    const response = Math.max(0.1, Math.min(0.6, 456 / HIDE_STIFFNESS));
    return curves.springMotion(response, HIDE_DAMPING);
  }

  private scrimCurve(): ICurve {
    const response = Math.max(0.1, Math.min(0.6, 480 / SCRIM_STIFFNESS));
    return curves.springMotion(response, SCRIM_DAMPING);
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.scrimColor.length > 0) {
        // 遮罩只负责点击关闭，本身没有语义：上游 AppModalBottomSheet.kt:143 的 scrim 也没给 contentDescription，
        // 读屏不该把它念成一个按钮（任务书 B11.5 第三条）。
        Column().width('100%').height('100%').backgroundColor(this.scrimColor)
          .opacity(this.appeared ? 1 : 0)
          .animation({ curve: this.scrimCurve() })
          .accessibilityLevel('no')
          .onClick(() => this.onDismiss())
      }
      Column() {
        // 抓手：上游 AppModalBottomSheet.kt:150 的 dragHandle 恒画（BottomSheetDefaults.DragHandle），
        // 没有关闭开关；几何取 SheetDefaults.kt:570-590 的 32×4 + extraLarge 圆角 28 + 上下各 22dp 外边距。
        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 })
          .accessibilityLevel('no')
        this.content()
      }
      .width(this.panelWidth)
      .constraintSize({ maxWidth: SHEET_MAX_WIDTH_VP })
      // 'auto'：不写 height，靠内容撑开。
      // 上限恒为 80%：上游 `AppModalBottomSheet.kt:134-137` 算 `containerHeight * 0.8f`，
      // `:165` 的 `heightIn(max = maxHeight)` 挂在 Column 上对所有面板恒生效。
      .height(this.panelHeight === 'auto' ? undefined : this.panelHeight)
      .constraintSize({ maxHeight: '80%' })
      .padding(this.contentPadding ? { left: 16, right: 16, bottom: 16 } : {})
      .backgroundColor(this.panelColor.length > 0 ? this.panelColor : this.themeColorSurfaceTertiary)
      .borderRadius({ topLeft: 28, topRight: 28 })
      .alignItems(HorizontalAlign.Start)
      // 滑入：从面板下方上移到位；滑出沿用同一条转场（位移回到底部）。
      .translate({ y: this.dragOffset + (this.appeared ? 0 : SLIDE_IN_OFFSET_VP) })
      .animation({ curve: this.appeared ? this.showCurve() : this.hideCurve() })
      .gesture(
        PanGesture({ direction: PanDirection.Vertical, distance: 1 })
          .onActionStart(() => {
            this.dragStartOffset = this.dragOffset;
          })
          .onActionUpdate((event: GestureEvent) => {
            if (!this.gesturesEnabled) {
              return;
            }
            // 只允许向下拖：向上不跟随，与 Compose 的 anchoredDraggable 同向。
            const next = this.dragStartOffset + event.offsetY;
            this.dragOffset = next > 0 ? next : 0;
          })
          .onActionEnd((event: GestureEvent) => {
            if (!this.gesturesEnabled) {
              this.dragOffset = 0;
              return;
            }
            // Compose 的 VelocityThreshold 单位是 dp/秒，ArkUI 的 velocityY 单位是 vp/s，同量纲。
            // 不能用「位移 / 耗时」估速度：快速轻扫时耗时只有几毫秒，除法会把位移放大成巨大速度。
            const shouldDismiss = this.dragOffset > DISMISS_POSITION_VP ||
              Math.abs(event.velocityY) > DISMISS_VELOCITY_VP;
            if (shouldDismiss) {
              this.onDismiss();
            } else {
              this.dragOffset = 0;
            }
          })
      )
    }
    .width('100%').height('100%')
  }
}
