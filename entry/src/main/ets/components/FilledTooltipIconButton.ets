/**
 * 选择态工具栏的主操作填充图标按钮，对齐上游
 * `ui/widget/components/SelectionBottomBar.kt:223-245`（M3 分支）的 primaryAction：
 * `TooltipBox(PlainTooltip { AppText(primaryAction.text) }) {
 *   FilledIconButton(Modifier.width(64.dp),
 *     colors = FilledIconButtonDefaults.filledIconButtonColors(
 *       containerColor = secondaryContainer, contentColor = onSecondaryContainer)) {
 *     AppIcon(primaryAction.icon, contentDescription = primaryAction.text)
 *   }
 * }`。
 *
 * 要点：
 * - 按钮本体是纯图标（上游文字只出现在气泡里，不常驻），contentDescription 走无障碍文本；
 * - 触摸设备上 M3 Tooltip 靠**长按**触发（Tooltip.kt:98/:162），ArkUI 的 bindTips 依赖鼠标悬浮、
 *   手机触屏不弹，所以这里沿用 AppFab.ets 的 bindPopup + LongPressGesture 自建气泡；
 * - 气泡度量照 M3 Tooltip 默认：圆角 4、BodySmall(12/16)、内边距水平 8 垂直 4、
 *   最小 40x24、最大宽 200、箭头 16x8、与锚点间距 4、无遮罩无阴影。
 *   容器/文字色位上游用 inverseSurface/inverseOnSurface，本地调色板未发布这两个色位，
 *   用 surfaceContainerHighest + textPrimary 作同层对比度最高的组合（同 AppFab.ets:21-24）。
 */
import { AppGlyph, AppGlyphName } from './AppGlyph';
import { BODY_SMALL, BODY_SMALL_LINE_HEIGHT } from './typography/TypographyTokens';

@Component
export struct FilledTooltipIconButton {
  // 兜底值只在主题令牌尚未广播时生效；运行时一律由 AppStorage 覆盖。
  @StorageProp('themeColorSecondaryContainer') containerColor: string = '#E3E5F5';
  @StorageProp('themeColorOnSecondaryContainer') contentColor: string = '#101C4E';
  @StorageProp('themeColorSurfaceHighest') tipBackground: string = '#E1E2E7';
  @StorageProp('themeColorTextPrimary') tipTextColor: string = '#1A1B20';

  @Prop icon: AppGlyphName = 'delete';
  @Prop iconSize: number = 20;
  /** 气泡文案 = 上游 primaryAction.text（本仓两处均为「删除」）。 */
  @Prop label: string = '';
  /** 上游 FilledIconButton 固定 width(64.dp)；高度沿用本地已验收的 48vp 命中区。 */
  @Prop buttonWidth: number = 64;
  @Prop buttonHeight: number = 48;
  /** 圆角由调用方按各自历史形态传：替换规则页 16、书源页 24（48 高的一半＝胶囊）。 */
  @Prop buttonRadius: number = 16;

  onAction: () => void = () => {};

  /** 长按气泡显隐；bindPopup 的 onStateChange 负责复位。 */
  @State private tipVisible: boolean = false;

  /** 气泡内容：M3 PlainTooltip 的 BodySmall + 水平 8 / 垂直 4 + 4 圆角 + 最大宽 200。 */
  @Builder TipContent() {
    Text(this.label)
      .fontSize(BODY_SMALL)
      .lineHeight(BODY_SMALL_LINE_HEIGHT)
      .fontColor(this.tipTextColor)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .constraintSize({ minWidth: 40, minHeight: 24, maxWidth: 200 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: this.icon, glyphSize: this.iconSize, tint: this.contentColor })
    }
    .width(this.buttonWidth)
    .height(this.buttonHeight)
    .borderRadius(this.buttonRadius)
    .backgroundColor(this.containerColor)
    .accessibilityText(this.label)
    // 长按弹 PlainTooltip；短按仍是主操作本身。
    .gesture(
      LongPressGesture({ repeat: false, duration: 500 })
        .onAction(() => { this.tipVisible = true; })
    )
    .onClick(() => this.onAction())
    // 上游 TooltipAnchor.Above，带 16x8 箭头、4 圆角、无遮罩；点其它位置即消失。
    .bindPopup(this.tipVisible && this.label.length > 0, {
      builder: () => { this.TipContent(); },
      placement: Placement.Top,
      popupColor: this.tipBackground,
      enableArrow: true,
      arrowWidth: 16,
      arrowHeight: 8,
      radius: 4,
      autoCancel: true,
      mask: false,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.tipVisible = false; }
      }
    })
  }
}
