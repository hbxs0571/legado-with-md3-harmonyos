// 页签行，对齐上游 ui/widget/components/tabRow/AppTabRow.kt 的 Material 分支
// （PrimaryTabRow / PrimaryScrollableTabRow）：
// - 容器 transparent、divider 为空（不画分隔线）；
// - 每项 AppText(style = labelLargeEmphasized, maxLines 1, padding horizontal 8dp)，
//   选中 primary、未选 onSurfaceVariant；
// - 指示条走 M3 PrimaryIndicator 默认值：高度 3dp、圆角 3dp、颜色 primary、
//   宽度跟随文字宽度（上游是 Tab 内部 indicator，随 label 宽度自适应）。
//
// 两种形态对应上游两个组件：
// - `scrollable = false`（默认）→ `PrimaryTabRow`：等宽均分，适合页签数量固定的场景；
// - `scrollable = true` → `PrimaryScrollableTabRow(minTabWidth = 0.dp, edgePadding = 0.dp)`：
//   宽度随文字内容，横向可滚动。发现主页的分类页签用它（分类数量由书源决定，可能很多）。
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
  /**
   * 是否走可滚动形态（上游 `AppTabRow(isScrollable = true)` 默认 true，
   * 但本地既有 8 处调用点都是等宽均分，故这里默认 false，由调用方显式打开）。
   */
  @Prop scrollable: boolean = false;
  onSelect: (index: number) => void = (_index: number): void => {};

  /** 页签内的文字 + 指示条，两种形态共用。 */
  @Builder
  private tabContent(title: string, index: number) {
    Column() {
      Text(title)
        .fontSize(LABEL_LARGE_EMPHASIZED)
        .fontColor(index === this.selectedIndex ? this.themeColorAccent : this.themeColorTextTertiary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .padding({ left: TAB_TEXT_PADDING_H, right: TAB_TEXT_PADDING_H })
        .textAlign(TextAlign.Center);
      // 指示条：选中项才画，宽度跟随该页签格子（上游 Tab 的 indicator 随 label 居中）。
      Row()
        .height(INDICATOR_HEIGHT)
        .width('60%')
        .borderRadius(INDICATOR_RADIUS)
        .backgroundColor(index === this.selectedIndex ? this.themeColorAccent : Color.Transparent)
        .margin({ top: 6 });
    }
    .height(TAB_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .onClick(() => this.onSelect(index));
  }

  build() {
    if (this.scrollable) {
      // 可滚动形态（PrimaryScrollableTabRow）：内容宽度随文字，横向滚动，不画滚动条。
      Scroll() {
        Row() {
          ForEach(this.titles, (title: string, index: number) => {
            this.tabContent(title, index);
          }, (title: string, index: number): string => `${index}:${title}`);
        }
        .height(TAB_HEIGHT);
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .width('100%')
      .backgroundColor(Color.Transparent);
    } else {
      // 等宽形态（PrimaryTabRow）：每项 layoutWeight(1) 均分。
      Row() {
        ForEach(this.titles, (title: string, index: number) => {
          Column() {
            this.tabContent(title, index);
          }
          .layoutWeight(1);
        }, (title: string, index: number): string => `${index}:${title}`);
      }
      .width('100%')
      .backgroundColor(Color.Transparent);
    }
  }
}
