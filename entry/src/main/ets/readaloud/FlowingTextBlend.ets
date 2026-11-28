import { image } from '@kit.ImageKit';

/**
 * H-20 流光文字混合：把 miuix `textureBlur` 的逐条混合管线搬到 ArkTS。
 *
 * 上游 `ui/book/readaloud/player/ReadAloudPlayerScreen.kt:139` 的
 * `Modifier.textureBlur(blurRadius = 150f, colors = BlurDefaults.blurColors(blendColors =
 * flowingTextBlend()), contentBlendMode = ComposeBlendMode.DstIn)` 由 miuix 私有库里一条 GPU
 * RuntimeShader 完成三件事：
 * ① 采样已渲染的 backdrop 纹理并做高斯模糊；
 * ② 按 `colors.blendColors` 顺序逐条把颜色混合上去；
 * ③ 用内容（文字）的 alpha 当蒙版（`DstIn`：r = d × sa），即「模糊背景只在笔画里显示」。
 *
 * 本地等价实现拆成两步：
 * - 本文件负责 ②：对已经模糊好的背景图逐像素跑同一套混合公式；
 * - 播放页负责 ③：`Text(...).blendMode(BlendMode.DST_IN, BlendApplyType.OFFSCREEN)`
 *   —— 这与上游 `canvas.saveLayer(bounds, paint{blendMode = DstIn}) + drawContent()`
 *   （`DrawBackdropModifier.kt:1025-1034`）是同一语义。
 *
 * 混合公式逐字照抄 miuix `miuix-blur/src/commonMain/kotlin/top/yukonga/miuix/kmp/blur/internal/
 * Shaders.kt`：模式编号取自同目录 `BlurDefaults.kt:90-148` 的 `BlurBlendMode`，
 * 主循环照 `BLEND_MODE_SHADER_MAIN_EXTENDED`（`Shaders.kt:1084-1105`）。
 */

/** 一条混合层，对齐 miuix `BlendColorEntry(color, mode)`。 */
export interface FlowBlendEntry {
  /** 0xAARRGGBB。 */
  colorArgb: number;
  /** miuix `BlurBlendMode.value`。 */
  mode: number;
}

/** `BlurBlendMode.ColorDodge`（`BlurDefaults.kt:113`）。 */
export const FLOW_MODE_COLOR_DODGE: number = 18;
/** `BlurBlendMode.ColorBurn`（`BlurDefaults.kt:114`）。 */
export const FLOW_MODE_COLOR_BURN: number = 19;
/** `BlurBlendMode.LinearLight`（`BlurDefaults.kt:130`，自定义模式 100）。 */
export const FLOW_MODE_LINEAR_LIGHT: number = 100;
/** `BlurBlendMode.Lab`（`BlurDefaults.kt:145`，自定义模式 106）。 */
export const FLOW_MODE_LAB: number = 106;

/**
 * 上游 `ReadAloudPlayerScreen.kt:752-771 flowingTextBlend()`：
 * 暗色 `0xe6a1a1a1 ColorDodge` / `0x4de6e6e6 LinearLight` / `0xff1af500 Lab`；
 * 亮色 `0xcc4a4a4a ColorBurn` / `0xff4f4f4f LinearLight` / `0xff1af200 Lab`。
 */
export function flowingTextBlendEntries(dark: boolean): FlowBlendEntry[] {
  if (dark) {
    return [
      { colorArgb: 0xe6a1a1a1, mode: FLOW_MODE_COLOR_DODGE },
      { colorArgb: 0x4de6e6e6, mode: FLOW_MODE_LINEAR_LIGHT },
      { colorArgb: 0xff1af500, mode: FLOW_MODE_LAB }
    ];
  }
  return [
    { colorArgb: 0xcc4a4a4a, mode: FLOW_MODE_COLOR_BURN },
    { colorArgb: 0xff4f4f4f, mode: FLOW_MODE_LINEAR_LIGHT },
    { colorArgb: 0xff1af200, mode: FLOW_MODE_LAB }
  ];
}

// ---------------------------------------------------------------------------
// 混合原语（全部在 0..1 的 straight-alpha 空间，与 shader 的 half 分支一致）
// ---------------------------------------------------------------------------

function clamp01(v: number): number {
  if (v < 0) {
    return 0;
  }
  if (v > 1) {
    return 1;
  }
  return v;
}

/** `Shaders.kt:771-775 blendColorDodge`（unpremultiplied）。 */
function blendColorDodge(base: number, blend: number): number {
  if (blend >= 1) {
    return blend;
  }
  return Math.min(base / (1 - blend), 1);
}

/** `Shaders.kt:756-760 blendColorBurn`。 */
function blendColorBurn(base: number, blend: number): number {
  if (blend <= 0) {
    return blend;
  }
  return 1 - Math.min((1 - base) / blend, 1);
}

/** `Shaders.kt:797-808 blendLinearLight`（含 opacity 插值分支）。 */
function blendLinearLightChannel(base: number, blend: number): number {
  if (blend < 0.5) {
    // blendLinearBurn(base, 2 * blend) = max(base + 2*blend - 1, 0)
    return Math.max(base + 2 * blend - 1, 0);
  }
  // blendLinearDodge(base, 2 * (blend - 0.5)) = min(base + 2*(blend-0.5), 1)
  return Math.min(base + 2 * (blend - 0.5), 1);
}

// --- Lab（`Shaders.kt:813-887`，sRGB ↔ XYZ ↔ Lab，D65） ---

function rgb2xyz(c: number[]): number[] {
  const f = (v: number): number => (v > 0.04045 ? Math.pow((v + 0.055) / 1.055, 2.4) : v / 12.92);
  const r: number = f(c[0]) * 100;
  const g: number = f(c[1]) * 100;
  const b: number = f(c[2]) * 100;
  return [
    r * 0.4124 + g * 0.3576 + b * 0.1805,
    r * 0.2126 + g * 0.7152 + b * 0.0722,
    r * 0.0193 + g * 0.1192 + b * 0.9505
  ];
}

function xyz2lab(c: number[]): number[] {
  const wx: number = 95.047;
  const wy: number = 100.0;
  const wz: number = 108.883;
  const f = (v: number): number => (v > 0.008856 ? Math.pow(v, 1 / 3) : 7.787 * v + 16 / 116);
  const x: number = f(c[0] / wx);
  const y: number = f(c[1] / wy);
  const z: number = f(c[2] / wz);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}

function lab2xyz(lab: number[]): number[] {
  let y: number = (lab[0] + 16) / 116;
  let x: number = lab[1] / 500 + y;
  let z: number = y - lab[2] / 200;
  const f = (v: number): number => {
    const c: number = Math.pow(v, 3);
    return c > 0.008856 ? c : (v - 16 / 116) / 7.787;
  };
  const fx: number = f(x);
  const fy: number = f(y);
  const fz: number = f(z);
  return [fx * 95.047, fy * 100.0, fz * 108.883];
}

function xyz2rgb(xyz: number[]): number[] {
  const x: number = xyz[0] / 100;
  const y: number = xyz[1] / 100;
  const z: number = xyz[2] / 100;
  let r: number = x * 3.2406 + y * -1.5372 + z * -0.4986;
  let g: number = x * -0.9689 + y * 1.8758 + z * 0.0415;
  let b: number = x * 0.0557 + y * -0.2040 + z * 1.0570;
  const f = (v: number): number => (v > 0.0031308 ? 1.055 * Math.pow(v, 1 / 2.4) - 0.055 : 12.92 * v);
  r = f(r);
  g = f(g);
  b = f(b);
  return [clamp01(r), clamp01(g), clamp01(b)];
}

function rgb2lab(c: number[]): number[] {
  return xyz2lab(rgb2xyz(c));
}

function lab2rgb(lab: number[]): number[] {
  return xyz2rgb(lab2xyz(lab));
}

/** `Shaders.kt:889-893 labNormalized`。 */
function labNormalized(lab: number[]): number[] {
  return [lab[0] / 100, (lab[1] + 128) / 255, (lab[2] + 128) / 255];
}

/** `Shaders.kt:895-897 labDenormalized`。 */
function labDenormalized(lab: number[]): number[] {
  return [lab[0] * 100, lab[1] * 255 - 128, lab[2] * 255 - 128];
}

/** `Shaders.kt:873-878 labColor`：`lab.r = (n - m) * lab.r + m * 100`。 */
function labColor(rgb: number[], m: number, n: number): number[] {
  const lab: number[] = rgb2lab(rgb);
  lab[0] = (n - m) * lab[0] + m * 100;
  return lab2rgb(lab);
}

/**
 * `Shaders.kt:946-968 getBlendModeColor` 的逐条分发（只实现流光用到的四个模式）。
 * 调用约定与 shader 一致：标准模式（≤28）在 premultiplied 空间走 `doBlend`，
 * 自定义模式（≥100）在 straight 空间、alpha 由公式内部处理。
 *
 * @param bgCh 背景通道（shader 里 `ch` 与 `bg` 传的是同一个值）
 * @param layer 该层的 straight 通道
 * @param layerA 该层的 alpha
 */
function getBlendModeColor(bgCh: number[], layer: number[], layerA: number, mode: number): number[] {
  if (mode === FLOW_MODE_COLOR_DODGE) {
    // `half4 blendColorDodge(half4 src, half4 dst)` → `blendColorDodge(dst.rgb, src.rgb, src.a)`
    // shader 调用处是 `getBlendModeColor(bg, bg, mode, lc)`，即 bc = bg，bg 参数 = bg。
    // 但标准模式分支传的是 `doBlend(mode, bc, bg)`（bc 为 src、bg 为 dst）；
    // 这里为清晰起见显式按「base = dst = bgCh，blend = src = layer」计算。
    const out: number[] = [0, 0, 0];
    for (let i = 0; i < 3; i++) {
      const blended: number = blendColorDodge(bgCh[i], layer[i]);
      out[i] = blended * layerA + bgCh[i] * (1 - layerA);
    }
    return out;
  }
  if (mode === FLOW_MODE_COLOR_BURN) {
    const out: number[] = [0, 0, 0];
    for (let i = 0; i < 3; i++) {
      const blended: number = blendColorBurn(bgCh[i], layer[i]);
      out[i] = blended * layerA + bgCh[i] * (1 - layerA);
    }
    return out;
  }
  if (mode === FLOW_MODE_LINEAR_LIGHT) {
    // `half4 blendLinearLight(half4 src, half4 dst)` → `blendLinearLight(dst.rgb, src.rgb, src.a)`，
    // 且 dst.a 原样保留。
    const out: number[] = [0, 0, 0];
    for (let i = 0; i < 3; i++) {
      const blended: number = blendLinearLightChannel(bgCh[i], layer[i]);
      out[i] = blended * layerA + bgCh[i] * (1 - layerA);
    }
    return out;
  }
  if (mode === FLOW_MODE_LAB) {
    // `mix(ch, labColor(bg, bc.r, bc.g), bc.a)`
    const mapped: number[] = labColor(bgCh, layer[0], layer[1]);
    const out: number[] = [0, 0, 0];
    for (let i = 0; i < 3; i++) {
      out[i] = mapped[i] * layerA + bgCh[i] * (1 - layerA);
    }
    return out;
  }
  // 其余模式不参与流光配方；按 SrcOver 兜底（`Shaders.kt:968 blendSrcOver`）。
  const out: number[] = [0, 0, 0];
  for (let i = 0; i < 3; i++) {
    out[i] = layer[i] * layerA + bgCh[i] * (1 - layerA);
  }
  return out;
}

// ---------------------------------------------------------------------------
// 对整张背景图跑一遍混合
// ---------------------------------------------------------------------------

/** 一次性把背景图按上游配方混好的结果。 */
export interface FlowBlendTexture {
  pixelMap: image.PixelMap;
  width: number;
  height: number;
}

function argbChannels(argb: number): number[] {
  const r: number = (argb >> 16) & 0xFF;
  const g: number = (argb >> 8) & 0xFF;
  const b: number = argb & 0xFF;
  return [r / 255, g / 255, b / 255];
}

function argbAlpha(argb: number): number {
  return ((argb >> 24) & 0xFF) / 255;
}

/**
 * 把一张**已经模糊好**的背景 PixelMap 按流光配方混合，返回新的 PixelMap。
 *
 * 逐像素流程严格照 `Shaders.kt:1084-1105` 的 `BLEND_MODE_SHADER_MAIN_EXTENDED`：
 * 每一层先按 `layerColor` 的 alpha 反预乘成 straight，再调 `getBlendModeColor`，
 * 最后把结果重新预乘。输入图按 RGBA_8888 straight 处理（模糊图通常全不透明）。
 *
 * @param source 模糊后的背景图（`effectKit` 输出）
 * @param dark 是否暗色主题，决定用哪三条配方
 */
export function blendFlowingTextTexture(
  source: image.PixelMap, dark: boolean): FlowBlendTexture {
  const info: image.ImageInfo = source.getImageInfoSync();
  const width: number = info.size.width;
  const height: number = info.size.height;
  const byteCount: number = source.getPixelBytesNumber();
  const buffer: ArrayBuffer = new ArrayBuffer(byteCount);
  source.readPixelsToBufferSync(buffer);
  const px: Uint8Array = new Uint8Array(buffer);

  const entries: FlowBlendEntry[] = flowingTextBlendEntries(dark);
  const layerRgb: number[][] = [];
  const layerAlpha: number[] = [];
  for (let i = 0; i < entries.length; i++) {
    layerRgb.push(argbChannels(entries[i].colorArgb));
    layerAlpha.push(argbAlpha(entries[i].colorArgb));
  }

  const pixelCount: number = Math.floor(byteCount / 4);
  for (let p = 0; p < pixelCount; p++) {
    const o: number = p * 4;
    // 当前色（premultiplied，与 shader 里 child.eval 后的形态一致）
    let pr: number = px[o] / 255;
    let pg: number = px[o + 1] / 255;
    let pb: number = px[o + 2] / 255;
    let pa: number = px[o + 3] / 255;

    for (let li = 0; li < entries.length; li++) {
      const mode: number = entries[li].mode;
      const lcA: number = layerAlpha[li];
      const lcRgb: number[] = layerRgb[li];

      if (mode <= 28) {
        // 标准模式：premultiplied 直算（`doBlend`），这里只有 ColorDodge/ColorBurn 用到，
        // 它们的 `half` 变体已经在 getBlendModeColor 里按 straight 做了 opacity 插值，
        // 因此统一走下面的 straight 分支，保证与自定义模式同一条路径。
        const bgStr: number[] = pa > 0.0001 ? [pr / pa, pg / pa, pb / pa] : [0, 0, 0];
        const blended: number[] = getBlendModeColor(bgStr, lcRgb, lcA, mode);
        const outA: number = pa;
        pr = blended[0] * outA;
        pg = blended[1] * outA;
        pb = blended[2] * outA;
        pa = outA;
        continue;
      }

      // 自定义模式：先反预乘，公式内部处理 alpha，再重新预乘。
      const bgA: number = pa;
      const bgStr: number[] = bgA > 0.0001 ? [pr / bgA, pg / bgA, pb / bgA] : [0, 0, 0];
      const blended: number[] = getBlendModeColor(bgStr, lcRgb, lcA, mode);
      const outA: number = bgA;
      pr = blended[0] * outA;
      pg = blended[1] * outA;
      pb = blended[2] * outA;
      pa = outA;
    }

    px[o] = Math.round(clamp01(pr) * 255);
    px[o + 1] = Math.round(clamp01(pg) * 255);
    px[o + 2] = Math.round(clamp01(pb) * 255);
    px[o + 3] = Math.round(clamp01(pa) * 255);
  }

  const options: image.InitializationOptions = {
    size: { width: width, height: height },
    srcPixelFormat: image.PixelMapFormat.RGBA_8888,
    pixelFormat: image.PixelMapFormat.RGBA_8888,
    editable: false
  };
  const out: image.PixelMap = image.createPixelMapSync(buffer, options);
  return { pixelMap: out, width: width, height: height };
}

/** 上游 `blurRadius = 150f` 会被 miuix 的 `MaxBlurRadius = 100f` 钳到 100dp（`BlurDefaults.kt:193`）。 */
export const FLOW_BLUR_RADIUS_DP: number = 100;
