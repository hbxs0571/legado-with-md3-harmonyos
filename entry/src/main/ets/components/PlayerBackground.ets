/**
 * 听书播放页的背景层，对应上游 `ui/widget/components/player/PlayerBackground.kt`。
 *
 * 从 `pages/ReadAloudPlayerPage.ets` 的 `@Builder BackgroundLayer()` 抽成独立组件：
 * 形变宿主（`components/ReadAloudMorphHost.ets`）的视觉面与播放页内容层是两层，
 * 背景要单独一层吃「胶囊的脸 → 播放页底色」的交接透明度，抽出来才能被两边各自挂载。
 *
 * 四档逐条对齐上游：
 * - 纯色(0)：`PlayerBackground.kt:70-77` 的 `surface` 实色。
 * - 封面模糊(1)：`:32-38` → `CoverBlurBackdrop`（三层：封面模糊 48dp / 主色混合 0.38 / surface 0.52）。
 * - 流动光(2)：`:40-64` 在设备支持运行时着色器时用 `CoverBlurBackdrop(64dp)` + `BgEffectBackground`。
 *   鸿蒙 SDK 无运行时着色器能力（全 SDK 搜 `RuntimeShader`/`makeShader`/`AGSL` 命中 0），
 *   按上游「不支持」那一支的 48dp 打底，再叠一层静态渐变补足观感。
 * - 透明(3)：`:66-68` 空 Box，直接透出下层。
 */

import { CoverBlurBackdrop } from './CoverBlurBackdrop';

@Component
export struct PlayerBackground {
  /** 背景档：0 纯色 / 1 封面模糊 / 2 流动光 / 3 透明。 */
  @Prop bgIndex: number = 0;
  /** 封面 `file://` 地址。 */
  @Prop coverUri: string = '';
  /** 取色得到的主色。 */
  @Prop seedColor: string = '';
  /** 深色底（决定文字与遮罩方向）。 */
  @Prop dark: boolean = false;
  /** 纯色档的底色（上游 `surface`）。 */
  @Prop surfaceColor: string = '#17181D';

  /** 该色是否偏亮：决定纯色档是否回退到默认暗底（与播放页 `isLightColor` 同判据）。 */
  private isLightColor(hex: string): boolean {
    if (hex.length < 7) {
      return false;
    }
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return (r * 299 + g * 587 + b * 114) / 1000 > 160;
  }

  build() {
    Stack() {
      if (this.bgIndex === 1 && this.coverUri.length > 0) {
        // Blur(1)：三层依次是「封面铺满 + 高斯模糊 48dp」「lerp(secondaryContainer, seedColor, 0.42)
        // alpha 0.38」「surface alpha 0.52」。
        CoverBlurBackdrop({ coverUri: this.coverUri, seedColor: this.seedColor, blurRadius: 48 })
      } else if (this.bgIndex === 2) {
        // FlowingLight(2)：见文件头注释的降级说明。
        if (this.coverUri.length > 0) {
          CoverBlurBackdrop({ coverUri: this.coverUri, seedColor: this.seedColor, blurRadius: 48 })
        }
        Column().width('100%').height('100%')
          .linearGradient({
            angle: 135,
            colors: this.dark
              ? [['#CC1A1A2E', 0], ['#CC2E1A3E', 0.5], ['#CC101820', 1]]
              : [['#CCB3C8FF', 0], ['#CCE8C8FF', 0.5], ['#CCFFD9C8', 1]]
          })
      } else if (this.bgIndex === 3) {
        // Transparent(3)：上游是空 Box，直接透出下层。本地浮层透出阅读页，仅叠极淡遮罩保证文字可读。
        Column().width('100%').height('100%')
          .backgroundColor(this.dark ? '#33000000' : '#33FFFFFF')
      } else {
        // Solid(0)：上游 `surface` 实色。
        Column().width('100%').height('100%')
          .backgroundColor(this.isLightColor(this.surfaceColor) ? this.surfaceColor : '#17181D')
      }
    }
    .width('100%').height('100%')
  }
}
