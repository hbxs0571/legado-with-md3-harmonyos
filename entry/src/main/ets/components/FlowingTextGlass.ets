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
 * ## 为什么改离屏 `drawing.Canvas`，而不是 ArkUI 组件的 `Canvas`
 *
 * 原先用 ArkUI 组件的 `Canvas` + `globalCompositeOperation = 'destination-in'`：真机实测
 * 该 `Canvas` 在 `Stack` 里一次像素都不出 —— 同位置放一条纯红 `Row` 能看到（说明子树在
 * 渲染），换成 `Canvas` 后截图零像素；`getImageData` 同帧读也恒为 0。
 * 所以改走 NDK 同源的 `@ohos.graphics.drawing`：用 `PixelMap` 建离屏画布，绘制是同步的，
 * 画完直接把 `PixelMap` 交给 `Image` 组件显示，不依赖渲染管线提交时机。
 *
 * ## 绘制顺序（与上游 DstIn 等价）
 *
 * 与上游同构，不是「把 DstIn 挂到文字 brush 上」：
 * 1. `drawImageRectWithSrc` 先把纹理铺满整块画布；
 * 2. `saveLayer(dst, brush{ blendMode = DST_IN })` 开离屏层并把 DstIn 挂在**层**上；
 * 3. 层内用白色 `SRC_OVER` 画文字；
 * 4. `restore()` 时整层以 DstIn 合到下面的纹理上 → r = 纹理 × 文字 alpha。
 *
 * 直接给文字 brush 设 DstIn 不等价（没有独立层就没有 isolate），实测产出一片空白。
 *
 * ## 坐标系
 *
 * 纹理是整屏 vp 尺寸（快照按 0.25 缩放后再还原回来的），本行在屏幕上的位置由
 * `.onAreaChange` 的 `globalPosition` 提供（vp）。离屏画布按像素绘制，所有 vp 乘 density。
 */

import { image } from '@kit.ImageKit';
import { drawing, common2D } from '@kit.ArkGraphics2D';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 纹理载体。
 *
 * 不能直接把 `image.PixelMap | undefined` 当 `@Prop` 传：ArkUI 的 `@Prop` 是单向深拷贝，
 * 而对联合类型（含 undefined）的属性在「undefined → 有值」这一步不触发子组件重建，
 * 实测子组件收到的永远是初始的 undefined。
 *
 * 走 `@Consume` 取宿主页面的 `@Provide('flowTexture')`：传的是同一引用，且能驱动重建。
 */
export class FlowTextureHolder {
  pixelMap: image.PixelMap | undefined = undefined;
  widthVp: number = 0;
  heightVp: number = 0;

  constructor(pixelMap?: image.PixelMap, widthVp?: number, heightVp?: number) {
    this.pixelMap = pixelMap;
    this.widthVp = widthVp === undefined ? 0 : widthVp;
    this.heightVp = heightVp === undefined ? 0 : heightVp;
  }
}

export function emptyFlowTexture(): FlowTextureHolder {
  return new FlowTextureHolder();
}

@Component
export struct FlowingTextGlass {
  /**
   * 已模糊 + 已混合的一整屏纹理；pixelMap 为空时退化为普通文字。
   *
   * `@Prop` 是深拷贝、`PixelMap` 拷不过去；`@StorageProp` 广播普通 class 实例实测不驱动
   * 子组件重建。`@Provide`/`@Consume` 传的是同一引用。
   */
  @Consume('flowTexture') @Watch('onTextureChange') texture: FlowTextureHolder;
  /** 文字内容。 */
  @Prop @Watch('onGeometryChange') text: string = '';
  /** 是否启用玻璃效果；false 时按普通文字渲染。 */
  @Prop @Watch('onGeometryChange') active: boolean = false;

  // ---- 文字样式：逐项与调用点原来那行 Text 一致，切到玻璃层后不能变样 ----
  @Prop @Watch('onGeometryChange') fontSize: number = 16;
  @Prop @Watch('onGeometryChange') lineHeight: number = 0;
  @Prop fontColor: string = '#E5E6EB';
  @Prop @Watch('onGeometryChange') fontWeight: FontWeight = FontWeight.Normal;
  @Prop @Watch('onGeometryChange') maxLines: number = 3;
  @Prop textAlign: TextAlign = TextAlign.Start;

  /** 本行在屏幕上的位置（vp），用来从整屏纹理里裁出对应一块。 */
  @State private originX: number = 0;
  @State private originY: number = 0;
  /** 本行宽度（vp）。 */
  @State @Watch('onGeometryChange') private selfWidth: number = 0;
  /** 折行结果，随宽度变化重算。 */
  @State private lines: string[] = [];
  /** 玻璃层高度（vp）= 行高 × 折行数，必须作为状态字段参与布局。 */
  @State private glassHeight: number = 0;
  /** 离屏绘制产物；玻璃态时由 `Image` 显示它，非玻璃态为 undefined。 */
  @State private bitmap: image.PixelMap | undefined = undefined;

  /** 重入保护：onGeometryChange 内部会写 @State，避免自触发死循环。 */
  private reflowing: boolean = false;

  private glassOn(): boolean {
    return this.active && this.texture.pixelMap !== undefined;
  }

  private lineHeightVp(): number {
    return this.lineHeight > 0 ? this.lineHeight : this.fontSize * 1.4;
  }

  /** 字重转 drawing.Font 的加粗开关（drawing.Font 没有数值字重，只有 enableEmbolden）。 */
  private isBold(): boolean {
    return this.fontWeight === FontWeight.Bold || this.fontWeight === FontWeight.Bolder
      || this.fontWeight === FontWeight.Medium;
  }

  private onTextureChange(): void {
    this.onGeometryChange();
  }

  /** 把文字按 maxWidth 逐字折行（离屏 Canvas 没有自动换行）。 */
  private wrapLines(density: number): string[] {
    const lines: string[] = [];
    const widthPx: number = this.selfWidth * density;
    if (widthPx <= 0 || this.text.length === 0) {
      return lines;
    }
    const font = new drawing.Font();
    font.setSize(this.fontSize * density);
    let current: string = '';
    for (let i = 0; i < this.text.length; i++) {
      const ch: string = this.text.charAt(i);
      const next: string = current + ch;
      const measured: number = font.measureText(next, drawing.TextEncoding.TEXT_ENCODING_UTF16);
      if (current.length > 0 && measured > widthPx) {
        lines.push(current);
        current = ch;
        if (lines.length >= this.maxLines) {
          return lines;
        }
      } else {
        current = next;
      }
    }
    if (current.length > 0 && lines.length < this.maxLines) {
      lines.push(current);
    }
    return lines;
  }

  /**
   * 重算折行与画布尺寸，并重绘离屏位图。
   *
   * 玻璃层高度不读 `onAreaChange` 的 height：`Text` 在 `Column` + `justifyContent(Center)`
   * 里回报的高度恒为 0（实测回报恒为 0）。改为按行高 × 折行数自算 ——
   * 这也是 Text 自身的高度，两者一致。
   */
  private onGeometryChange(): void {
    if (this.reflowing) {
      return;
    }
    if (this.selfWidth <= 0) {
      return;
    }
    this.reflowing = true;
    try {
      const density: number = this.getUIContext().vp2px(1);
      this.lines = this.wrapLines(density);
      const lineCount: number = Math.max(1, this.lines.length);
      this.glassHeight = this.lineHeightVp() * lineCount;
      this.bitmap = this.glassOn() ? this.renderGlass(density, this.lines, lineCount) : undefined;
    } finally {
      this.reflowing = false;
    }
  }

  /**
   * 离屏绘制玻璃层。
   *
   * 与上游 `saveLayer(contentBlendMode = DstIn)` 等价：先铺纹理，再用 `BlendMode.DST_IN`
   * 的 brush 画文字 → 结果只剩笔画覆盖处的纹理。
   */
  private renderGlass(density: number, lines: string[], lineCount: number): image.PixelMap | undefined {
    const widthPx: number = Math.max(1, Math.ceil(this.selfWidth * density));
    const lineHPx: number = this.lineHeightVp() * density;
    const heightPx: number = Math.max(1, Math.ceil(lineHPx * lineCount));
    const tex: image.PixelMap | undefined = this.texture.pixelMap;
    if (tex === undefined) {
      return undefined;
    }
    try {
      // 离屏画布：RGBA_8888 + 非预乘 alpha，初值全透明。
      const options: image.InitializationOptions = {
        size: { width: widthPx, height: heightPx },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        alphaType: image.AlphaType.UNPREMUL,
        editable: true
      };
      const buffer: ArrayBuffer = new ArrayBuffer(widthPx * heightPx * 4);
      const target: image.PixelMap = image.createPixelMapSync(buffer, options);
      const canvas: drawing.Canvas = new drawing.Canvas(target);

      // ① 铺纹理：从整屏纹理里裁出「本行在屏幕上那一块」。
      //    纹理是整屏按 texScale 缩过的；texScale = 纹理像素宽 / 整屏像素宽。
      const info = tex.getImageInfoSync();
      const texScale: number = this.texture.widthVp > 0
        ? info.size.width / (this.texture.widthVp * density)
        : 1;
      const srcLeft: number = this.originX * density * texScale;
      const srcTop: number = this.originY * density * texScale;
      const srcWidth: number = widthPx * texScale;
      const srcHeight: number = heightPx * texScale;
      const src: common2D.Rect = {
        left: Math.max(0, srcLeft),
        top: Math.max(0, srcTop),
        right: Math.min(info.size.width, srcLeft + srcWidth),
        bottom: Math.min(info.size.height, srcTop + srcHeight)
      };
      const dst: common2D.Rect = { left: 0, top: 0, right: widthPx, bottom: heightPx };
      if (src.right > src.left && src.bottom > src.top) {
        canvas.drawImageRectWithSrc(tex, src, dst);
      }

      // ② 对齐上游 `saveLayer(contentBlendMode = DstIn)` 的语义：
      //    开一个离屏层并把 DstIn 挂在层上，层内只画文字（白色、SRC_OVER），
      //    restore 时整层以 DstIn 合到下面的纹理上 → r = d(纹理) × sa(文字 alpha)，
      //    结果只剩笔画覆盖处的纹理。
      //    注意：把 DstIn 直接挂文字 brush 上不是同一语义（没有层就没有 isolate），
      //    实测产出一片空白。
      //    层 brush 显式给不透明色：`saveLayer` 文档写明「brush 的 alpha、滤镜与混合模式
      //    在合成时生效」（`@ohos.graphics.drawing.d.ts:2234`），只设 blendMode 时颜色
      //    默认 alpha=0，DstIn 会把整层乘成透明。
      const layerBrush = new drawing.Brush();
      layerBrush.setColor({ alpha: 255, red: 0, green: 0, blue: 0 });
      layerBrush.setBlendMode(drawing.BlendMode.DST_IN);
      canvas.saveLayer(dst, layerBrush);
      const font = new drawing.Font();
      font.setSize(this.fontSize * density);
      font.enableEmbolden(this.isBold());
      const brush = new drawing.Brush();
      brush.setColor({ alpha: 255, red: 255, green: 255, blue: 255 });
      brush.setBlendMode(drawing.BlendMode.SRC_OVER);
      canvas.attachBrush(brush);
      const metrics = font.getMetrics();
      const ascent: number = metrics.ascent;
      const descent: number = metrics.descent;
      for (let i = 0; i < lines.length; i++) {
        const line: string = lines[i];
        const lineWidth: number = font.measureText(line, drawing.TextEncoding.TEXT_ENCODING_UTF16);
        let left: number = 0;
        if (this.textAlign === TextAlign.Center) {
          left = (widthPx - lineWidth) / 2;
        } else if (this.textAlign === TextAlign.End) {
          left = widthPx - lineWidth;
        }
        // 基线：让字形在行盒里垂直居中。
        const baseline: number = i * lineHPx + (lineHPx - (descent - ascent)) / 2 - ascent;
        const blob = drawing.TextBlob.makeFromString(line, font, drawing.TextEncoding.TEXT_ENCODING_UTF16);
        canvas.drawTextBlob(blob, left, baseline);
      }
      canvas.detachBrush();
      canvas.restore();
      return target;
    } catch (e) {
      const err = e as BusinessError;
      console.warn(`[FlowingTextGlass] 离屏绘制失败 ${err.code}: ${err.message}`);
      return undefined;
    }
  }

  build() {
    // 布局与高度由 Text 决定（玻璃时 Text 只用于占位量高，字色转透明）。
    // 玻璃层是 `Image`，高度取算出的数值 —— 用 `height('100%')` 会与 Stack 高度
    // 互相依赖，实测两者都塌成 0。
    Stack({ alignContent: Alignment.TopStart }) {
      Text(this.text)
        .fontSize(this.fontSize)
        .fontColor(this.glassOn() ? Color.Transparent : this.fontColor)
        .fontWeight(this.fontWeight)
        .maxLines(this.maxLines)
        .lineHeight(this.lineHeight > 0 ? this.lineHeight : undefined)
        .textAlign(this.textAlign)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .onAreaChange((_old: Area, cur: Area) => {
          this.originX = Number(cur.globalPosition.x);
          this.originY = Number(cur.globalPosition.y);
          this.selfWidth = Number(cur.width);
          this.onGeometryChange();
        })
      if (this.bitmap !== undefined) {
        Image(this.bitmap)
          .width(this.selfWidth)
          .height(this.glassHeight)
          .objectFit(ImageFit.Fill)
          .interpolation(ImageInterpolation.High)
      }
    }
    .width('100%')
    // 高度必须显式给：`Stack` 在 `Column` 里自适应高度时，`Text` 的实测高度回报为 0
    // （日志实测 `text area 273x0`），`Stack` 跟着塌成 0，`Image` 有尺寸也被父级裁掉。
    // 用「行高 × 折行数」自算的高度，与 `Text` 的自然高度一致。
    .height(this.glassHeight > 0 ? this.glassHeight : undefined)
  }
}
