/**
 * 流光档的文字玻璃：把「模糊 + 混合后的背景纹理」裁进文字笔画里，
 * 对齐上游 `ReadAloudPlayerScreen.kt:133-147` 的
 * `Modifier.textureBlur(blurRadius = 150f, colors = ..., contentBlendMode = ComposeBlendMode.DstIn)`。
 *
 * 上游 miuix 的 `DrawBackdropModifier.kt:1025-1034` 做法是：
 * ```
 * contentPaint.blendMode = contentBlendMode   // DstIn
 * canvas.saveLayer(bounds, contentPaint)
 * drawContent()                               // 画文字
 * canvas.restore()                            // 离屏层以 DstIn 合到下方模糊背景
 * ```
 * `DstIn` 的定义是 r = d × sa，所以「模糊背景 × 文字 alpha」= 模糊背景只出现在笔画里。
 *
 * ArkUI 的 `.blendMode(BlendMode.DST_IN, BlendApplyType.OFFSCREEN)` 完全同构
 * （`component/common.d.ts:10341` 的 `DST_IN = 7` 注释 "r = d * sa: Only the part of the
 * target pixels that overlap with the source pixels is displayed"；
 * `:10605` 的 `BlendApplyType.OFFSCREEN = 1` 注释 "The content of the component and its child
 * components are drawn on the offscreen canvas, and then blended with the existing content on
 * the canvas"）。
 *
 * 本组件把「纹理层 + 文字层」放进同一个裁剪框：
 * - 纹理层是一整屏的图，用 `.position()` 反向平移「本行在屏幕上的位置」，与屏幕坐标对齐；
 * - 文字层撑满裁剪框并带 DST_IN，于是框内只有笔画处保留纹理，其余透明、透出下层背景。
 *
 * 每行的屏幕位置由 `.onAreaChange` 的 `globalPosition` 提供（单位 vp），滚动时随布局更新。
 * 纹理尺寸与位置全部用 vp，避免与 px 混用导致错位。
 */

import { image } from '@kit.ImageKit';

@Component
export struct FlowingTextGlass {
  /** 已模糊 + 已混合的一整屏纹理；undefined 时退化为普通文字。 */
  @Prop texture: image.PixelMap | undefined = undefined;
  /** 整屏纹理的宽高（vp），纹理层据此定尺寸做反向平移。 */
  @Prop screenWidthVp: number = 0;
  @Prop screenHeightVp: number = 0;
  /** 文字内容。 */
  @Prop text: string = '';
  /** 是否启用玻璃效果；false 时按普通文字渲染（不挂 DST_IN）。 */
  @Prop active: boolean = false;

  // ---- 文字样式：逐项与调用点原来那行 Text 一致，切到玻璃层后不能变样 ----
  @Prop fontSize: number = 16;
  @Prop lineHeight: number = 0;
  @Prop fontColor: string = '#E5E6EB';
  @Prop fontWeight: FontWeight = FontWeight.Normal;
  @Prop maxLines: number = 3;
  @Prop textAlign: TextAlign = TextAlign.Start;

  /** 本行在屏幕上的位置（vp），纹理层据此反向平移对齐。 */
  @State private originX: number = 0;
  @State private originY: number = 0;

  private glassOn(): boolean {
    return this.active && this.texture !== undefined;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.glassOn()) {
        // 纹理层：整屏图反向平移，使本行区域显示屏幕上同一位置的内容。
        Image(this.texture)
          .width(this.screenWidthVp)
          .height(this.screenHeightVp)
          .objectFit(ImageFit.Fill)
          .position({ x: -this.originX, y: -this.originY })
          .draggable(false)
          .interpolation(ImageInterpolation.Medium)
      }
      Text(this.text)
        .fontSize(this.fontSize)
        .fontColor(this.fontColor)
        .fontWeight(this.fontWeight)
        .maxLines(this.maxLines)
        .lineHeight(this.lineHeight > 0 ? this.lineHeight : undefined)
        .textAlign(this.textAlign)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        // DstIn + OFFSCREEN：离屏层（自身）以 DstIn 合到下方已画好的纹理上，
        // 等价上游 `canvas.saveLayer(bounds, paint{DstIn}) + drawContent()`。
        .blendMode(this.glassOn() ? BlendMode.DST_IN : BlendMode.NONE, BlendApplyType.OFFSCREEN)
    }
    .width('100%')
    .clip(true)
    .onAreaChange((_old: Area, cur: Area) => {
      const x: number = Number(cur.globalPosition.x);
      const y: number = Number(cur.globalPosition.y);
      if (x !== this.originX || y !== this.originY) {
        this.originX = x;
        this.originY = y;
      }
    })
  }
}
