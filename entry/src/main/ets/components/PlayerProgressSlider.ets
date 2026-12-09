/**
 * 播放器通用进度条，逐行对齐上游 `ui/widget/components/player/PlayerProgressSlider.kt`：
 * - 整体高度 18dp，轨道高 2dp、圆角 1dp，居中；
 * - 轨道上每 4dp 一根刻度线（宽 1.5dp、高 2dp、圆头），颜色 `onSurface` 38%；
 * - 已播放段从 0 画到进度点，宽 2dp、平头，颜色 `onSurface`；
 * - 拖动中只改预览值，松手才回调 `onValueChange`；
 * - 拖动时整条轨道纵向放大 1.35 倍，200ms 过渡。
 *
 * 上游用 Compose `Canvas` + `detectHorizontalDragGestures`；本地用 ArkUI `Canvas` +
 * `PanGesture`，绘制顺序与几何数值逐项照抄。
 */
@Component
export struct PlayerProgressSlider {
  /** 当前值（字符位置）。 */
  @Prop @Watch('onValueChanged') value: number = 0;
  /** 取值范围上界；下界恒为 0（上游 valueRange.start 恒 0）。 */
  @Prop maxValue: number = 1;
  /** 已播放段颜色，上游 `colorScheme.onSurface`。 */
  @Prop activeColor: string = '#E5E6EB';
  /** 未播放刻度颜色，上游 `onSurface.copy(alpha = 0.38f)`。 */
  @Prop inactiveColor: string = '#61E5E6EB';
  onValueChange: (value: number) => void = (_value: number) => {};

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  /** 拖动中的预览比例（0..1）；未拖动时由 value 派生。 */
  @State previewFraction: number = 0;
  @State dragging: boolean = false;
  @State trackScale: number = 1;
  @State sliderWidth: number = 1;

  /** 轨道高度 2dp、刻度间距 4dp、刻度高 2dp、刻度宽 1.5dp（上游同值）。 */
  private static readonly TRACK_HEIGHT: number = 2;
  private static readonly TICK_SPACING: number = 4;
  private static readonly TICK_HEIGHT: number = 2;
  private static readonly TICK_WIDTH: number = 1.5;
  /** 整体高度 18dp（上游 `.height(18.dp)`）。 */
  private static readonly BOX_HEIGHT: number = 18;
  /** 拖动放大倍数与过渡时长（上游 `1.35f` / `tween(200)`）。 */
  private static readonly DRAG_SCALE: number = 1.35;
  private static readonly SCALE_DURATION: number = 200;

  aboutToAppear(): void {
    this.previewFraction = this.fractionOf(this.value);
  }

  /** 值 → 0..1 比例；上界至少 1 避免除零（上游 `coerceAtLeast(1f)`）。 */
  private fractionOf(value: number): number {
    const span = Math.max(1, this.maxValue);
    return Math.max(0, Math.min(1, value / span));
  }

  /** 值外部变化时同步预览；拖动中不打断（上游 `LaunchedEffect(value) { if (!isDragging) ... }`）。 */
  onValueChanged(): void {
    if (!this.dragging) {
      this.previewFraction = this.fractionOf(this.value);
      this.paintTrack();
    }
  }

  private paintTrack(): void {
    const width = this.sliderWidth;
    const height = PlayerProgressSlider.BOX_HEIGHT;
    this.ctx.clearRect(0, 0, width, height);
    const centerY = height / 2;
    const progressX = width * this.previewFraction;
    const trackRadius = PlayerProgressSlider.TRACK_HEIGHT / 2;
    // 上游用 clipPath(圆角矩形) 把刻度与进度线裁进轨道范围，这里等价于限定 y 区间，
    // 因为所有元素本来就画在轨道中线附近，只有刻度需要裁掉超出圆角的部分。
    this.ctx.save();
    this.ctx.beginPath();
    this.ctx.moveTo(trackRadius, centerY - trackRadius);
    this.ctx.lineTo(width - trackRadius, centerY - trackRadius);
    this.ctx.arc(width - trackRadius, centerY, trackRadius, -Math.PI / 2, Math.PI / 2);
    this.ctx.lineTo(trackRadius, centerY + trackRadius);
    this.ctx.arc(trackRadius, centerY, trackRadius, Math.PI / 2, Math.PI * 1.5);
    this.ctx.closePath();
    this.ctx.clip();
    // 刻度线：每 4dp 一根。
    this.ctx.strokeStyle = this.inactiveColor;
    this.ctx.lineWidth = PlayerProgressSlider.TICK_WIDTH;
    this.ctx.lineCap = 'round';
    let tickX = 0;
    while (tickX <= width) {
      this.ctx.beginPath();
      this.ctx.moveTo(tickX, centerY - PlayerProgressSlider.TICK_HEIGHT / 2);
      this.ctx.lineTo(tickX, centerY + PlayerProgressSlider.TICK_HEIGHT / 2);
      this.ctx.stroke();
      tickX += PlayerProgressSlider.TICK_SPACING;
    }
    // 已播放段。
    if (progressX > 0) {
      this.ctx.strokeStyle = this.activeColor;
      this.ctx.lineWidth = PlayerProgressSlider.TRACK_HEIGHT;
      this.ctx.lineCap = 'butt';
      this.ctx.beginPath();
      this.ctx.moveTo(0, centerY);
      this.ctx.lineTo(progressX, centerY);
      this.ctx.stroke();
    }
    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(PlayerProgressSlider.BOX_HEIGHT)
      // 上游 `PlayerProgressSlider.kt:33-143` 是纯 Canvas + 拖动手势，没有 semantics、
      // 也没有 contentDescription；读屏按上游口径跳过这一块。
      .accessibilityLevel('no')
      // 上游 `.graphicsLayer { scaleY = trackScale }`：只放大纵向。
      .scale({ x: 1, y: this.trackScale, centerX: '50%', centerY: '50%' })
      .onReady(() => {
        this.paintTrack();
      })
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        const width = Number(newValue.width);
        if (width > 0) {
          this.sliderWidth = width;
          this.paintTrack();
        }
      })
      .gesture(
        PanGesture({ direction: PanDirection.Horizontal, distance: 1 })
          .onActionStart((event: GestureEvent) => {
            this.dragging = true;
            this.animateTrackScale(PlayerProgressSlider.DRAG_SCALE);
            this.updatePreview(event.fingerList[0].localX);
          })
          .onActionUpdate((event: GestureEvent) => {
            this.updatePreview(event.fingerList[0].localX);
          })
          .onActionEnd(() => {
            this.dragging = false;
            this.animateTrackScale(1);
            this.onValueChange(this.previewFraction * Math.max(1, this.maxValue));
          })
          .onActionCancel(() => {
            // 上游 onDragCancel 只复位拖动标志，不提交值。
            this.dragging = false;
            this.animateTrackScale(1);
            this.previewFraction = this.fractionOf(this.value);
            this.paintTrack();
          })
      )
  }

  /** 预览值更新：把 x 折算成比例（上游 `updatePreview`）。 */
  private updatePreview(x: number): void {
    const width = Math.max(1, this.sliderWidth);
    this.previewFraction = Math.max(0, Math.min(1, x / width));
    this.paintTrack();
  }

  private animateTrackScale(target: number): void {
    this.getUIContext().animateTo({
      duration: PlayerProgressSlider.SCALE_DURATION,
      curve: Curve.EaseOut
    }, () => {
      this.trackScale = target;
    });
  }
}
