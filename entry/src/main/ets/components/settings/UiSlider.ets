import { BODY_SMALL_EMPHASIZED, LABEL_MEDIUM_EMPHASIZED, TITLE_MEDIUM } from '../typography/TypographyTokens';

import { ThemeItemDivider } from '../ThemeItemDivider';
import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2 } from '../UiTokens';

/** 设置行：标题 +（可选）数值 + 滑块 +（可选）说明。 */
@Component
export struct UiSlider {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';

  @Prop title: string = '';
  @Prop detail: string = '';
  @Prop value: number = 0;
  @Prop minValue: number = 0;
  @Prop maxValue: number = 100;
  @Prop stepValue: number = 1;
  @Prop showDivider: boolean = true;
  /**
   * 上游 `SliderSettingItem(decimal = true)`：取值按 0.1 取整，而不是按整数取整。
   *
   * 默认 `false`，与既有 30 个挂载点的整数语义完全一致；只有 AI 模型编辑页的温度
   * （`0f..2f` / `steps = 19`）这类浮点场景才传 `true`。
   */
  @Prop decimal: boolean = false;

  onChange: (value: number) => void = (_value: number) => {};

  /** 上游 `format(v)`：整数不带小数点，其余原样。 */
  private formatValue(value: number): string {
    return value % 1 === 0 ? `${Math.round(value)}` : `${value}`;
  }

  build() {
    Column() {
    Column() {
      Row() {
        Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        Blank()
        // 有说明时数值只出现在说明里，避免同一个数字显示两次（照 ThemeSettingsSlider 的做法）
        if (this.detail.length === 0) {
          Text(this.formatValue(this.value)).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium).fontColor(this.themeColorAccent)
        }
      }
      .width('100%')

      Slider({
        value: this.value,
        min: this.minValue,
        max: this.maxValue,
        step: this.stepValue,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .selectedColor(this.themeColorAccent)
        .trackColor(this.themeColorSurfaceTertiary)
        .onChange((value: number, mode: SliderChangeMode) => {
          // 只在这三个时机上报，拖动中的每一帧不回调，避免父级频繁落盘。
          if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click ||
            mode === SliderChangeMode.End) {
            // 上游 `snap(v)`：`decimal` 时按 0.1 取整，否则按整数取整。
            const snapped = this.decimal ? Math.round(value * 10) / 10 : Math.round(value);
            const clamped = Math.max(this.minValue, Math.min(this.maxValue, snapped));
            this.onChange(clamped);
          }
        })

      if (this.detail.length > 0) {
        Text(this.detail)
          .fontSize(BODY_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextTertiary)
          .width('100%')
          .margin({ top: SPACE_2 })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
      if (this.showDivider) {
        ThemeItemDivider()
      }
    }.width('100%')
  }
}
