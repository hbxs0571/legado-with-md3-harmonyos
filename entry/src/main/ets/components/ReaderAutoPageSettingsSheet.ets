// 自动翻页设置面板：抽自 ReaderPage.ets 的 build 内联块（原 :13236-13269，35 行）。
// 上游对应 `ReadBookMenuBar.kt` 里自动滚动那一段的设置卡片（文案取自
// `app/src/main/res/values/strings.xml` 的 `auto_next_page` / `auto_next_page_stop`）。
import { Strings } from '../lib/Strings';
import { BODY_LARGE, HEADLINE_MEDIUM, LABEL_MEDIUM, TITLE_SMALL } from './typography/TypographyTokens';

/**
 * 自动翻页设置面板（底部弹层）。
 *
 * 页面侧用法：`if (this.autoPageSettingsVisible) { ReaderAutoPageSettingsSheet({...}) }`。
 * 面板本身不持有计时器，间隔变化与停止都通过回调交回页面。
 */
@Component
export struct ReaderAutoPageSettingsSheet {
  /** 当前间隔（秒），由页面持有（`@Prop autoReadSpeedSeconds`）。 */
  @Prop speedSeconds: number = 10;
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#9AA0AA';
  /** 拖动滑块：页面按新秒数重置剩余时间并落库。 */
  onSpeedChange: (seconds: number) => void = (_seconds: number) => {};
  /** 点「目录」：先关面板再开目录。 */
  onOpenCatalog: () => void = () => {};
  /** 点「页面设置」：先关面板再开设置。 */
  onOpenSettings: () => void = () => {};
  /** 点「停止」：关自动翻页并清计时器。 */
  onStop: () => void = () => {};
  /** 关闭面板（点遮罩或 ×）。 */
  onDismiss: () => void = () => {};

  build() {
    Column() {
      Blank().layoutWeight(1)
      Column() {
        Row() {
          Text(Strings.get('auto_next_page')).fontSize(BODY_LARGE).fontWeight(FontWeight.Medium).fontColor('#ECECF0')
          Blank()
          Text('×').fontSize(HEADLINE_MEDIUM).fontColor('#C8C9D0').onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 18 })
        Row() {
          Text('翻页间隔').fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
          Blank()
          Text(`${this.speedSeconds} 秒`).fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
        }.width('100%')
        Slider({ value: this.speedSeconds, min: 1, max: 120, step: 1, style: SliderStyle.InSet })
          .width('100%').selectedColor('#B9C6FF').trackColor('#565A6B').blockColor('#B9C6FF')
          .onChange((value: number, mode: SliderChangeMode) => {
            if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
              this.onSpeedChange(value);
            }
          })
        Row() {
          Text('目录').fontSize(LABEL_MEDIUM).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)
            .onClick(() => this.onOpenCatalog())
          Text(Strings.get('stop')).fontSize(LABEL_MEDIUM).fontColor('#E2E3E8').textAlign(TextAlign.Center).layoutWeight(1)
            .onClick(() => this.onStop())
          Text(Strings.get('manga_reader_page_settings')).fontSize(LABEL_MEDIUM).fontColor('#E2E3E8')
            .textAlign(TextAlign.Center).layoutWeight(1)
            .onClick(() => this.onOpenSettings())
        }.width('100%').padding({ top: 18, bottom: 10 })
      }.width('100%').padding({ left: 20, right: 20, top: 18, bottom: 22 })
        .backgroundColor('#D931282A').borderRadius({ topLeft: 24, topRight: 24 })
    }.width('100%').height('100%').backgroundColor('#66000000')
      .onClick(() => this.onDismiss())
  }
}
