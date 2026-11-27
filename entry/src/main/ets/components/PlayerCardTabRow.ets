// 播放器页签行，对齐上游 ui/widget/components/tabRow/CardTabRow.kt：
// Row(spacedBy 8dp) 内每项一张 NormalCard（圆角 12、选中 secondaryContainer + onSecondaryContainer、
// 未选 surfaceContainerLow + onSurfaceVariant、文字 labelMediumEmphasized、选中加粗、居中单行）。
//
// 与 ReaderSettingsPage 内的 ReaderTabRow 是同一上游组件的两份落地：
// 那一份绑定阅读设置浮层的 rset* 深色广播且未 export，播放页有自己的明暗体系（fg()/barBg()），
// 因此这里单独一份，配色由 dark 开关切换。

import { LABEL_MEDIUM_EMPHASIZED } from './typography/TypographyTokens';

@Component
export struct PlayerCardTabRow {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#CF3E40';
  @Prop titles: string[] = [];
  @Prop selectedIndex: number = 0;
  /** 播放页自绘明暗体系：true 时按深色背景给前景色。 */
  @Prop dark: boolean = false;
  onSelect: (index: number) => void = (_index: number): void => {};

  private selectedBg(): string {
    // 上游 secondaryContainer；播放页深色场景用半透明白近似同一层级。
    return this.dark ? '#4DFFFFFF' : '#E8DEF8';
  }

  private unselectedBg(): string {
    // 上游 surfaceContainerLow。
    return this.dark ? '#1FFFFFFF' : '#F3F3F8';
  }

  private selectedFg(): string {
    return this.dark ? '#FFFFFF' : '#1D192B';
  }

  private unselectedFg(): string {
    return this.dark ? '#B3B3B8' : '#49454F';
  }

  build() {
    Row({ space: 8 }) {
      ForEach(this.titles, (title: string, index: number) => {
        Text(title)
          .fontSize(LABEL_MEDIUM_EMPHASIZED)
          .fontWeight(index === this.selectedIndex ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(index === this.selectedIndex ? this.selectedFg() : this.unselectedFg())
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({ left: 8, right: 8, top: 8, bottom: 8 })
          .backgroundColor(index === this.selectedIndex ? this.selectedBg() : this.unselectedBg())
          .borderRadius(12)
          .animation({ duration: 200, curve: Curve.EaseOut })
          .onClick(() => this.onSelect(index))
      }, (title: string, index: number) => `${index}_${title}`)
    }
    .width('100%')
  }
}
