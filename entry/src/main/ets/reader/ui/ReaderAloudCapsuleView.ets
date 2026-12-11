import { HEADLINE_SMALL } from '../../components/typography/TypographyTokens';
import { Strings } from '../../lib/Strings';
import { ReaderReadAloudCapsuleController } from '../core/readaloud/ReaderReadAloudCapsuleController.ets';

/**
 * 听书悬浮胶囊（折叠态只露封面、展开态揭示播放暂停 + 进度环）。
 *
 * 结构照上游 `ReadAloudCapsule.kt`：封面圆图（点击展开 / 开 player）+ 播放暂停 + 进度环内含停止。
 * 日白夜黑底色不跟随主题（上游 capsuleSurfaceColor）。
 *
 * 从 ReaderPage 抽出的原因：这一块写入 3 个 @State（dragBaseX / dragBaseY / capsuleX），
 * 全局 @Builder 只读参数表达不了回写，只能做成 @Component + @Link。
 */
@Component
export struct ReaderAloudCapsuleView {
  /** 胶囊中心 X（vp）：贴边吸附与折叠判定都改它。 */
  @Link capsuleX: number;
  /** 胶囊中心 Y（vp）。 */
  @Link capsuleY: number;
  /** 折叠态：只露封面。 */
  @Link capsuleCollapsed: boolean;
  /** 拖拽起点 X，PanGesture 每帧算增量用。 */
  @Link capsuleDragBaseX: number;
  /** 拖拽起点 Y。 */
  @Link capsuleDragBaseY: number;
  /** 封面旋转角（播放时 20 秒一圈）。 */
  @Link capsuleCoverAngle: number;
  /** 渲染宽度（vp）：折叠 56 / 展开 140，animateTo 320ms 插值。 */
  @Link capsuleWidthAnim: number;

  /** 封面图 URI，空串表示没有封面。 */
  @Prop coverUri: string = '';
  /** 书名，无封面时取首字当占位。 */
  @Prop bookTitle: string = '';
  /** 夜间模式：决定底与前景色。 */
  @Prop readerNightMode: boolean = false;
  /** 正文宽度（vp）：贴边吸附与出屏钳位的边界。 */
  @Prop readerContentWidth: number = 0;
  /** 当前朗读区段起点，-1 表示没有可播放区段（进度环归零）。 */
  @Prop aloudSpanStart: number = -1;

  /** 胶囊状态机：位置钳位、折叠计时、形变锚点上报都在这里。 */
  capsule: ReaderReadAloudCapsuleController | undefined = undefined;
  /** 播放/暂停切换（页面侧接线到系统 TTS）。 */
  onPauseToggle: () => void = () => {};
  /** 停止朗读。 */
  onStop: () => void = () => {};

  /** 胶囊尺寸（vp），位置钳位用；折叠态只露封面、展开态揭示按钮。 */
  private readonly capsuleCoverSize: number = 48;
  private readonly capsuleWidthCollapsed: number = 56;
  private readonly capsuleHeight: number = 56;

  build() {
    Row() {
      // 封面圆图：折叠态唯一元素；点击折叠时展开、完全展开时开听书界面 player。
      Stack({ alignContent: Alignment.Center }) {
        if (this.coverUri !== undefined && this.coverUri.length > 0) {
          Image(this.coverUri)
            .width(this.capsuleCoverSize).height(this.capsuleCoverSize)
            .borderRadius(this.capsuleCoverSize / 2)
            .objectFit(ImageFit.Cover)
        } else {
          Text(this.bookTitle.length > 0 ? this.bookTitle.substring(0, 1) : '书')
            .fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Bold)
            .fontColor(this.readerNightMode ? '#1B1C22' : '#FFFFFF')
        }
      }
      .width(this.capsuleCoverSize).height(this.capsuleCoverSize)
      .borderRadius(this.capsuleCoverSize / 2)
      .backgroundColor(this.readerNightMode ? '#E5E6EB' : '#3A3B42')
      .clip(true)
      .rotate({ angle: this.capsuleCoverAngle })
      .onClick(() => this.capsule?.onCapsuleCoverClick())

      // 展开态揭示：播放暂停 + 进度环内含停止（上游 CapsuleContent:400-455）。
      if (!this.capsuleCollapsed) {
        Row() {
          // 播放暂停按钮：isPaused ? PlayArrow : Pause。
          Stack({ alignContent: Alignment.Center }) {
            Image($r(this.capsule?.capsulePaused() ? 'app.media.reader_play' : 'app.media.reader_pause'))
              .width(20).height(20)
              .fillColor(this.readerNightMode ? '#FFFFFF' : '#000000')
          }
          .width(36).height(36)
          .borderRadius(18)
          .backgroundColor(this.readerNightMode ? '#1AFFFFFF' : '#1A000000')
          .onClick(() => {
            this.onPauseToggle();
            this.capsule?.resetCapsuleCollapseTimer();
          })
          .accessibilityText(this.capsule?.capsulePaused() ? Strings.get('resume_read_aloud') : Strings.get('pause_read_aloud'))

          // 进度环 + 中间停止按钮（上游 CircularProgressIndicator + Close）。
          Stack({ alignContent: Alignment.Center }) {
            Progress({
              value: this.aloudSpanStart >= 0 ? (this.capsule?.currentAloudProgress() ?? 0) : 0,
              total: 100, type: ProgressType.Ring
            })
              .width(36).height(36)
              .color(this.readerNightMode ? '#99FFFFFF' : '#99000000')
            Image($r('app.media.profile_close'))
              .width(16).height(16)
              .fillColor(this.readerNightMode ? '#FFFFFF' : '#000000')
              .onClick(() => this.onStop())
              // 上游取 ReadAloudCapsule.kt:447 stop_read_aloud
              .accessibilityText(Strings.get('stop_read_aloud'))
          }
          .width(36).height(36)
        }
        .width(84).height(40)
        .margin({ left: 4 })
      }
    }
    .width(this.capsuleWidthAnim)
    .height(this.capsuleHeight)
    .padding({ left: 4, right: 4 })
    .backgroundColor(this.readerNightMode ? '#FF000000' : '#FFFFFFFF')
    .borderRadius(28)
    .shadow({ radius: 12, color: '#66000000', offsetY: 2 })
    // 形变起点：胶囊面板的矩形、圆角与底色（上游 ReadAloudMorphState.reportPanelStart）。
    .onAreaChange((_oldArea: Area, newArea: Area) => {
      this.capsule?.reportCapsuleMorphAnchors(newArea);
    })
    .gesture(
      PanGesture()
        .onActionStart(() => {
          this.capsuleDragBaseX = this.capsuleX;
          this.capsuleDragBaseY = this.capsuleY;
          this.capsule?.resetCapsuleCollapseTimer();
        })
        .onActionUpdate((event: GestureEvent) => {
          this.capsule?.clampCapsule(this.capsuleDragBaseX + event.offsetX, this.capsuleDragBaseY + event.offsetY);
        })
        .onActionEnd(() => {
          // 上游 snapCapsuleOffsetX：松手时距边缘 72vp 内吸附到边线（中心偏移 ±W/2）。
          const edge = this.readerContentWidth / 2;
          const offsetX = this.capsuleX - edge;
          if (edge - Math.abs(offsetX) <= 72) {
            // 上游语义：吸附保存 ±edge（capsuleDockSide 据此判贴边折叠）；
            // 渲染中心由 capsuleRenderX 钳到可见范围，应用内浮层不出屏。
            this.capsuleX = offsetX < 0 ? 0 : this.readerContentWidth;
          }
          this.capsule?.persistCapsulePosition();
          // 上游 capsuleDockSide != 0：吸附到边缘即折叠。
          const halfW = this.capsuleWidthCollapsed / 2;
          if (this.capsuleX <= halfW || this.capsuleX >= this.readerContentWidth - halfW) {
            this.capsule?.setCapsuleCollapsed(true);
          }
          this.capsule?.resetCapsuleCollapseTimer();
        })
    )
    .onClick(() => this.capsule?.resetCapsuleCollapseTimer())
    .zIndex(950)
  }
}
