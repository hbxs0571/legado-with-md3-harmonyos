// 页签行，对齐上游 ui/widget/components/tabRow/AppTabRow.kt 的 Material 分支
// （PrimaryTabRow / PrimaryScrollableTabRow）：
// - 容器 transparent、divider 为空（不画分隔线）；
// - 每项 AppText(style = labelLargeEmphasized, maxLines 1, padding horizontal 8dp)，
//   选中 primary、未选 onSurfaceVariant；
// - 指示条走 M3 PrimaryIndicator 默认值：高度 3dp、圆角 3dp、颜色 primary、
//   宽度跟随文字宽度（上游是 Tab 内部 indicator，随 label 宽度自适应）。
//
// 与 PlayerCardTabRow（CardTabRow：每项一张圆角卡片）是两个不同的上游组件，不要互换。

import { LABEL_LARGE_EMPHASIZED } from './typography/TypographyTokens';

/** 指示条高度，对齐 M3 PrimaryIndicator 默认 activeIndicatorHeight = 3.dp。 */
const INDICATOR_HEIGHT: number = 3;
/** 指示条圆角，对齐 M3 PrimaryIndicator 默认 activeIndicatorShape = RoundedCornerShape(3.dp)。 */
const INDICATOR_RADIUS: number = 3;
/** 页签文字左右内边距，对齐上游 AppTab 的 padding(horizontal = 8.dp)。 */
const TAB_TEXT_PADDING_H: number = 8;
/** 页签高度，对齐 M3 Tab 默认 TabHeight = 48.dp。 */
const TAB_HEIGHT: number = 48;

@Component
export struct AppTabRow {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';

  @Prop titles: string[] = [];
  @Prop selectedIndex: number = 0;
  onSelect: (index: number) => void = (_index: number): void => {};

  build() {
    Row() {
      ForEach(this.titles, (title: string, index: number) => {
        Column() {
          Text(title)
            .fontSize(LABEL_LARGE_EMPHASIZED)
            .fontColor(index === this.selectedIndex ? this.themeColorAccent : this.themeColorTextTertiary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .padding({ left: TAB_TEXT_PADDING_H, right: TAB_TEXT_PADDING_H })
            .layoutWeight(1)
            .textAlign(TextAlign.Center);
          // 指示条：选中项才画，宽度跟随该页签格子（上游 Tab 的 indicator 随 label 居中）。
          Row()
            .height(INDICATOR_HEIGHT)
            .width('60%')
            .borderRadius(INDICATOR_RADIUS)
            .backgroundColor(index === this.selectedIndex ? this.themeColorAccent : Color.Transparent)
            .margin({ top: 6 });
        }
        .layoutWeight(1)
        .height(TAB_HEIGHT)
        .justifyContent(FlexAlign.Center)
        .onClick(() => this.onSelect(index));
      }, (title: string, index: number): string => `${index}:${title}`);
    }
    .width('100%')
    .backgroundColor(Color.Transparent);
  }
}
