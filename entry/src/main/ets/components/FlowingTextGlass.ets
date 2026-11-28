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
 * ## 为什么用 Canvas 而不用组件的 `.blendMode()`
 *
 * ArkUI 的组件级 `.blendMode(BlendMode.DST_IN, BlendApplyType.OFFSCREEN)` 实测**不等于**逐像素
 * DstIn：把纹理层换成整屏纯绿、文字挂 DST_IN 后，屏幕上的绿整块消失（只剩 1 个绿像素），
 * 说明组件级遮罩用的是整体 alpha 而不是字形轮廓。这条路做不出「纹理填进笔画」的效果。
 *
 * 改用 `Canvas` 的 `globalCompositeOperation = 'destination-in'`：这是标准 Canvas2D 语义，
 * 与上游 Skia 的 `drawContext.canvas.saveLayer(paint{DstIn})` 逐像素等价。
 * 绘制顺序：
 * 1. `source-over` 画纹理：按「本行在屏幕上的位置」从整屏纹理里裁出对应一块；
 * 2. `destination-in` 用 `fillText` 画文字：笔画处全留、字外全清。
 *
 * ## 为什么用 overlay 而不是 Stack
 *
 * 玻璃分支里若把 `Canvas` 与撑高用的 `Text` 并列放在 `Stack` 里，`Canvas.height('100%')`
 * 会向上取 `Stack` 高度，而 `Stack` 高度又由子决定 → 循环依赖，实测 `Text` 与 `Stack`
 * 的高度都塌成 0（日志 `[GLASSCV] text h=0` / `geo h=0`）。
 * 改成：布局与高度完全交给 `Text`，`Canvas` 用 `.overlay()` 叠上去，不参与布局。
 *
 * ## 坐标系
 *
 * 纹理是整屏 vp 尺寸（快照按 0.25 缩放后再还原回来的），本行在屏幕上的位置由
 * `.onAreaChange` 的 `globalPosition` 提供（vp）。两者同坐标系，直接相减即可。
 */

import { image } from '@kit.ImageKit';

/**
 * 纹理载体。
 *
 * 不能直接把 `image.PixelMap | undefined` 当 `@Prop` 传：ArkUI 的 `@Prop` 是单向深拷贝，
 * 而对联合类型（含 undefined）的属性在「undefined → 有值」这一步不触发子组件重建，
 * 实测子组件收到的永远是初始的 undefined。
 *
 * 走 `@StorageProp` 广播载体实例：AppStorage 存引用，宿主每次生成新纹理时
 * `setOrCreate` 一个新实例，引用变化即驱动本组件重建。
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
   * 用 `@Consume` 取宿主页面 `ReadAloudPlayerPage` 的 `@Provide('flowTexture')`：
   * `@StorageProp` 广播普通 class 实例时实测不驱动子组件重建（日志只打了
   * `[GLASSCV] tex-changed on=true` 而 `onReady` 一次都没触发，说明 build 没重跑），
   * `@Prop` 又是深拷贝、`PixelMap` 拷不过去。`@Provide`/`@Consume` 传的是同一引用。
   */
  @Consume('flowTexture') @Watch('onTextureChange') texture: FlowTextureHolder;
  /** 文字内容。 */
  @Prop text: string = '';
  /** 是否启用玻璃效果；false 时按普通文字渲染。 */
  @Prop active: boolean = false;

  // ---- 文字样式：逐项与调用点原来那行 Text 一致，切到玻璃层后不能变样 ----
  @Prop fontSize: number = 16;
  @Prop lineHeight: number = 0;
  @Prop fontColor: string = '#E5E6EB';
  @Prop fontWeight: FontWeight = FontWeight.Normal;
  @Prop maxLines: number = 3;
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

  /** 画布就绪标志：onReady 之前 ctx 尺寸为 0，画了也没用。 */
  private ctxReady: boolean = false;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private glassOn(): boolean {
    return this.active && this.texture.pixelMap !== undefined;
  }

  private lineHeightVp(): number {
    return this.lineHeight > 0 ? this.lineHeight : this.fontSize * 1.4;
  }

  private onTextureChange(): void {
    this.onGeometryChange();
  }

  /**
   * 玻璃层高度不读 `onAreaChange`：`Text` 在 `Column` + `justifyContent(Center)` 里
   * 回报的高度恒为 0（实测 `[GLASSCV] area h=0`），拿不到真实值。
   * 改为按行高 × 折行数自算 —— 这也是 Text 自身的高度，两者一致。
   */
  private onGeometryChange(): void {
    if (this.selfWidth <= 0) {
      return;
    }
    this.lines = this.wrapLines();
    this.glassHeight = this.lineHeightVp() * Math.max(1, this.lines.length);
    this.paint();
  }

  /** 字重转 Canvas font 的数值（Canvas 的 font 字符串只认 normal/bold 或数值）。 */
  private weightValue(): string {
    if (this.fontWeight === FontWeight.Bold || this.fontWeight === FontWeight.Bolder) {
      return '700';
    }
    if (this.fontWeight === FontWeight.Medium) {
      return '500';
    }
    if (this.fontWeight === FontWeight.Lighter) {
      return '300';
    }
    return '400';
  }

  private fontSpec(): string {
    // Canvas 的 font 只认 CSS 长度单位，写 `vp` 会让整串解析失败（fillText 静默不绘制，
    // destination-in 于是把纹理全清成透明）。ArkUI Canvas 的坐标本身就是 vp，用 px 数值即可。
    return `${this.weightValue()} ${this.fontSize}px sans-serif`;
  }

  /** 把文字按 maxWidth 逐字折行（Canvas 没有自动换行）。 */
  private wrapLines(): string[] {
    const lines: string[] = [];
    if (this.selfWidth <= 0 || this.text.length === 0) {
      return lines;
    }
    this.ctx.font = this.fontSpec();
    let current: string = '';
    for (let i = 0; i < this.text.length; i++) {
      const ch: string = this.text.charAt(i);
      const next: string = current + ch;
      if (current.length > 0 && this.ctx.measureText(next).width > this.selfWidth) {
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

  private paint(): void {
    const w: number = this.selfWidth;
    const lines: string[] = this.lines.length > 0 ? this.lines : [this.text];
    const lineH: number = this.lineHeightVp();
    const h: number = lineH * lines.length;
    if (w <= 0 || h <= 0) {
      return;
    }
    this.ctx.clearRect(0, 0, w, h);
    // 用 createPattern 把整屏纹理变成填充图案，再 fillText 用它填字 —— 笔画里就是纹理。
    // 不能用 drawImage + source-in / destination-in：实测 ArkUI Canvas 的混合模式对
    // drawImage 不生效（source-over 下 opaque=73535，换 source-in/destination-in 后 opaque=0）。
    this.ctx.globalCompositeOperation = 'source-over';
    this.ctx.font = this.fontSpec();
    this.ctx.textBaseline = 'middle';
    const tex = this.texture.pixelMap;
    if (tex !== undefined) {
      const density = this.getUIContext().vp2px(1);
      const info = tex.getImageInfoSync();
      // 纹理是整屏按 texScale 缩过的，画布坐标是 vp：纹理 1px = 1/k vp。
      const texScale = info.size.width / (this.texture.widthVp * density);
      const k = density * texScale;
      const bitmap = new ImageBitmap(tex);
      const pattern = this.ctx.createPattern(bitmap, 'no-repeat');
      if (pattern !== null) {
        const m = new Matrix2D();
        m.scale(1 / k, 1 / k);
        m.translate(-this.originX, -this.originY);
        pattern.setTransform(m);
        this.ctx.fillStyle = pattern;
      } else {
        this.ctx.fillStyle = this.fontColor;
      }
    } else {
      this.ctx.fillStyle = this.fontColor;
    }
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      const cy = this.lineHeightVp() / 2 + i * this.lineHeightVp();
      let x = 0;
      if (this.textAlign === TextAlign.Center) {
        x = (w - this.ctx.measureText(line).width) / 2;
      } else if (this.textAlign === TextAlign.End) {
        x = w - this.ctx.measureText(line).width;
      }
      this.ctx.fillText(line, x, cy);
    }
  }

  @Builder
  glassLayer() {
    // 高度必须写死数值：overlay 里的 `height('100%')` 解析不出宿主 Text 的自适应高度，
    // 实测画布 `ch=0`（日志 `[GLASSCV] paint ... cw=273 ch=0`），drawImage 出不了像素。
    Canvas(this.ctx)
      .width('100%')
      .height(this.glassHeight)
      .onReady(() => {
        this.paint();
      })
  }

  build() {
    // 布局与高度由 Text 决定（玻璃时字色转透明，只留纹理）；
    // Canvas 高度写成算出来的数值 —— 用 `height('100%')` 会与 Stack 的高度互相依赖，
    // 实测两者都塌成 0；overlay 里的 Canvas 实测也不出像素，所以仍用 Stack + 数值高度。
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
        })
      if (this.glassOn()) {
        Canvas(this.ctx)
          .width('100%')
          .height(this.glassHeight)
          .onReady(() => {
            this.ctxReady = true;
            this.paint();
          })
      }
    }
    .width('100%')
  }
}
