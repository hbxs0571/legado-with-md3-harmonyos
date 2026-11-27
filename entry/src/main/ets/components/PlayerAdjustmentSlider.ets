// 播放器通用的调整滑杆，对齐上游 ui/widget/components/player/PlayerAdjustmentSlider.kt：
// NormalCard（圆角 24、surfaceContainerHigh 底、上下各 4dp 外边距）内
// 「标题 + 值 TextCard」一行、滑杆、两端标签（startLabel/endLabel）一行。
//
// 无状态：拖动只回传 onValueChange，松手回传 onValueChangeFinished，
// 由调用方持有预览值（上游是 sheet 内的 `var speedPreview by remember(state.speed)`）。

import { LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL } from './typography/TypographyTokens';

@Component
export struct PlayerAdjustmentSlider {
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#CF3E40';

  @Prop title: string = '';
  @Prop value: number = 0;
  @Prop valueLabel: string = '';
  @Prop startLabel: string = '';
  @Prop endLabel: string = '';
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  /** 播放页自绘明暗体系：true 时按深色背景给前景色。 */
  @Prop dark: boolean = false;
  @Prop sliderEnabled: boolean = true;

  onValueChange: (value: number) => void = (_value: number): void => {};
  onValueChangeFinished: () => void = () => {};

  private cardBg(): string {
    // 上游 containerColor = surfaceContainerHigh；深色场景用半透明白压在同色底上。
    return this.dark ? '#33FFFFFF' : this.themeColorSurfaceElevated;
  }

  private titleColor(): string {
    return this.dark ? '#FFFFFF' : this.themeColorTextPrimary;
  }

  private labelColor(): string {
    return this.dark ? '#B3B3B8' : this.themeColorTextSecondary;
  }

  build() {
    Column({ space: 8 }) {
      Row() {
        Text(this.title).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
          .fontColor(this.titleColor()).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.valueLabel).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
          .fontColor(this.dark ? '#E8E8EA' : this.themeColorTextSecondary)
          .padding({ left: 12, right: 12, top: 5, bottom: 5 })
          .backgroundColor(this.dark ? '#33FFFFFF' : '#E8E9ED').borderRadius(16)
      }.width('100%')

      Slider({
        value: this.value,
        min: this.min,
        max: this.max,
        step: this.step,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .selectedColor(this.dark ? '#FFFFFF' : this.themeColorAccent)
        .trackColor(this.dark ? '#66FFFFFF' : '#66000000')
        .enabled(this.sliderEnabled)
        .onChange((value: number, mode: SliderChangeMode): void => {
          this.onValueChange(value);
          if (mode === SliderChangeMode.End) {
            this.onValueChangeFinished();
          }
        })

      Row() {
        Text(this.startLabel).fontSize(LABEL_SMALL).fontColor(this.labelColor())
        Text(this.endLabel).fontSize(LABEL_SMALL).fontColor(this.labelColor())
      }.width('100%').justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.cardBg())
    .borderRadius(24)
    .margin({ top: 4, bottom: 4 })
  }
}
