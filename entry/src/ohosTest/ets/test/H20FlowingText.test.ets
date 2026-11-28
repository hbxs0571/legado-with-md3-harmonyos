import { describe, it, expect } from '@ohos/hypium';
import { image } from '@kit.ImageKit';
import { effectKit } from '@kit.ArkGraphics2D';
import { drawing } from '@kit.ArkGraphics2D';

/**
 * H-20 流光文字混合可行性验证。
 *
 * 上游 `ReadAloudPlayerScreen.kt:139` 的 `Modifier.textureBlur(blurRadius = 150f, colors = 六条
 * BlendColorEntry, contentBlendMode = DstIn)` 由 miuix 私有库一条 GPU RuntimeShader 完成：
 * 采样已渲染 backdrop 纹理 → 高斯模糊 → 按 colors 逐条混合 → 用内容 alpha 当蒙版（DstIn）。
 *
 * 本测试只验 ArkUI 侧每一步是否真实可用（不验视觉效果，视觉留给真机截图）：
 * ① `image.createPixelMapSync` 能否造出可读写的 PixelMap；
 * ② `effectKit.createEffect(pm).blur(radius).getEffectPixelMap()` 能否真的模糊（逐像素求差）；
 * ③ `readPixelsToBufferSync` 能否读到 RGBA 字节（逐像素混合的前提）；
 * ④ `drawing.ShaderEffect.createImageShader` + `Brush.setShaderEffect` 能否建起来（文字被背景填充的载体）。
 */
export default function h20FlowingTextTest(): void {
  describe('H20FlowingText', () => {
    it('pixelmap_blur_readpixels_imageshader_chain', 0, async () => {
      // ① 造一张 64x64 的红黑棋盘（棋盘高频，模糊后必然大幅变化，便于判定 blur 真的生效）
      const width: number = 64;
      const height: number = 64;
      const src: ArrayBuffer = new ArrayBuffer(width * height * 4);
      const srcBytes: Uint8Array = new Uint8Array(src);
      for (let y = 0; y < height; y++) {
        for (let x = 0; x < width; x++) {
          const i: number = (y * width + x) * 4;
          const on: boolean = ((x >> 3) + (y >> 3)) % 2 === 0;
          srcBytes[i] = on ? 0xFF : 0x00;
          srcBytes[i + 1] = on ? 0x00 : 0x00;
          srcBytes[i + 2] = on ? 0x00 : 0xFF;
          srcBytes[i + 3] = 0xFF;
        }
      }
      const options: image.InitializationOptions = {
        size: { width: width, height: height },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        editable: true,
        alphaType: image.AlphaType.OPAQUE
      };
      const pm: image.PixelMap = image.createPixelMapSync(src, options);
      expect(pm !== null).assertTrue();

      const before: ArrayBuffer = new ArrayBuffer(pm.getPixelBytesNumber());
      pm.readPixelsToBufferSync(before);
      const beforeBytes: Uint8Array = new Uint8Array(before);
      expect(beforeBytes.length).assertEqual(width * height * 4);
      // 首像素应为红
      console.info(`[H20] src px0 = ${beforeBytes[0]},${beforeBytes[1]},${beforeBytes[2]},${beforeBytes[3]}`);

      // ② effectKit 模糊（radius 单位是 px）
      const filter: effectKit.Filter = effectKit.createEffect(pm);
      filter.blur(16);
      const blurred: image.PixelMap = await filter.getEffectPixelMap();
      expect(blurred !== null).assertTrue();
      const binfo: image.ImageInfo = blurred.getImageInfoSync();
      console.info(`[H20] blurred ${binfo.size.width}x${binfo.size.height}`);

      // ③ 读回并逐像素求差
      const after: ArrayBuffer = new ArrayBuffer(blurred.getPixelBytesNumber());
      blurred.readPixelsToBufferSync(after);
      const afterBytes: Uint8Array = new Uint8Array(after);
      expect(afterBytes.length).assertEqual(beforeBytes.length);

      let diffSum: number = 0;
      let diffCount: number = 0;
      for (let i = 0; i + 3 < beforeBytes.length; i += 4) {
        const d: number = Math.abs(beforeBytes[i] - afterBytes[i]) +
          Math.abs(beforeBytes[i + 1] - afterBytes[i + 1]) +
          Math.abs(beforeBytes[i + 2] - afterBytes[i + 2]);
        if (d > 6) {
          diffCount++;
        }
        diffSum += d;
      }
      const total: number = width * height;
      console.info(`[H20] total=${total} diffPixels=${diffCount} diffSum=${diffSum}`);
      // 棋盘被模糊后应有大量像素变化
      expect(diffCount * 100 > total).assertTrue();

      // ④ 图像着色器（文字以背景填充的载体）
      const sampling: drawing.SamplingOptions = new drawing.SamplingOptions(drawing.FilterMode.FILTER_MODE_LINEAR);
      const matrix: drawing.Matrix = new drawing.Matrix();
      matrix.setScale(1, 1, 0, 0);
      const shader: drawing.ShaderEffect = drawing.ShaderEffect.createImageShader(
        blurred, drawing.TileMode.CLAMP, drawing.TileMode.CLAMP, sampling, matrix);
      expect(shader !== null).assertTrue();
      const brush: drawing.Brush = new drawing.Brush();
      brush.setShaderEffect(shader);
      // DST_IN 是「只保留与源重叠的目标像素」，与上游 contentBlendMode = DstIn 同一语义
      brush.setBlendMode(drawing.BlendMode.DST_IN);
      console.info('[H20] brush-shader-blendmode ok');

      pm.release();
      blurred.release();
    });
  });
}
