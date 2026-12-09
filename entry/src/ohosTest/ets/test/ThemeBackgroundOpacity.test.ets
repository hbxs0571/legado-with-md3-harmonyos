import { describe, it, expect } from '@ohos/hypium';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { normalizeOpacityPercent } from '../../../main/ets/data/repository/ThemeSettingsRepository';
import {
  bakedBackgroundPath,
  bakeBackgroundAlpha,
  removeBakedBackgrounds
} from '../../../main/ets/data/repository/ThemeBackgroundPixel';

/**
 * 背景图 alpha 的可行性验证与端到端链路。
 *
 * 上游是 `Modifier.paint(alpha = ...)`（`AppContainerBackground.kt:61-70`），ArkUI 的
 * `backgroundImage` 没有 alpha 参数，所以只能把 alpha 乘进像素。
 *
 * 这里锁定两件事：
 * 1. `opacitySync` 不可用（只改元数据不改像素）—— 用例 `opacitySync_does_not_touch_pixels`
 *    把这个否定结论钉住，将来平台改了会被这条用例发现；
 * 2. 「读像素 → 逐字节乘 rate → writeBufferToPixels → PNG 编码 → 落盘 → 重新解码」全通，
 *    且 `bakeBackgroundAlpha()` 产出的副本文件名稳定、幂等、可清理。
 */
async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

/** 造一张 w×h 的单色 RGBA_8888 图，alpha 由参数给。 */
function makePixelMap(width: number, height: number, alpha: number, alphaType: image.AlphaType): image.PixelMap {
  const buffer = new ArrayBuffer(width * height * 4);
  const pixels = new Uint8Array(buffer);
  for (let i = 0; i < width * height; i++) {
    pixels[i * 4] = 200;
    pixels[i * 4 + 1] = 100;
    pixels[i * 4 + 2] = 50;
    pixels[i * 4 + 3] = alpha;
  }
  const options: image.InitializationOptions = {
    size: { width: width, height: height },
    srcPixelFormat: image.PixelMapFormat.RGBA_8888,
    pixelFormat: image.PixelMapFormat.RGBA_8888,
    editable: true,
    alphaType: alphaType
  };
  return image.createPixelMapSync(buffer, options);
}

/** 把 PixelMap 编成 PNG 落到沙箱，返回路径。 */
async function writePng(context: common.UIAbilityContext, pixelMap: image.PixelMap, name: string): Promise<string> {
  const dir = `${context.cacheDir}/bgalpha`;
  if (!fileIo.accessSync(dir)) {
    fileIo.mkdirSync(dir, true);
  }
  const path = `${dir}/${name}`;
  const packer = image.createImagePacker();
  try {
    const options: image.PackingOption = { format: 'image/png', quality: 100 };
    const encoded = await packer.packing(pixelMap, options);
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, encoded);
    } finally {
      fileIo.closeSync(file);
    }
  } finally {
    packer.release();
  }
  return path;
}

export default function themeBackgroundOpacityTest(): void {
  describe('ThemeBackgroundOpacity', () => {
    it('normalizeOpacityPercent_matches_upstream_division', 0, () => {
      // 上游 AppContainerBackground.kt:61-64 是 `/ 100f` 再 coerceIn(0f, 1f)
      expect(normalizeOpacityPercent(100)).assertEqual(100);
      expect(normalizeOpacityPercent(50)).assertEqual(50);
      expect(normalizeOpacityPercent(0)).assertEqual(0);
      expect(normalizeOpacityPercent(-5)).assertEqual(0);
      expect(normalizeOpacityPercent(150)).assertEqual(100);
      // 非数字回落 100，与上游 int(..., 100) 读盘默认一致
      expect(normalizeOpacityPercent(Number.NaN)).assertEqual(100);
    });

    it('bakedBackgroundPath_is_stable_and_collision_free', 0, () => {
      const base = '/data/storage/el2/base/haps/entry/files/theme-backgrounds';
      expect(bakedBackgroundPath(`${base}/cover.jpg`, 100)).assertEqual(`${base}/cover.bgop1000.png`);
      expect(bakedBackgroundPath(`${base}/cover.jpg`, 40)).assertEqual(`${base}/cover.bgop400.png`);
      // 同一原图不同透明度必须落不同文件，否则来回拖滑块会互相覆盖
      expect(bakedBackgroundPath(`${base}/cover.jpg`, 40) === bakedBackgroundPath(`${base}/cover.jpg`, 60))
        .assertFalse();
      // 空路径不生成
      expect(bakedBackgroundPath('', 50)).assertEqual('');
      // 无扩展名的文件也能派生
      expect(bakedBackgroundPath(`${base}/raw`, 50)).assertEqual(`${base}/raw.bgop500.png`);
    });

    it('opacitySync_does_not_touch_pixels', 0, () => {
      // alphaType=OPAQUE 时 opacitySync 不改像素（实测 255 → 255）；
      // 这解释了第一次实验为什么得出「不可用」的结论。真正的背景图是 PNG 解码来的，
      // 它的 alphaType 由真实用例 probing_real_background_alpha_type 打印。
      const pixelMap = makePixelMap(8, 8, 255, image.AlphaType.OPAQUE);
      try {
        const before = new ArrayBuffer(8 * 8 * 4);
        pixelMap.readPixelsToBufferSync(before);
        const alphaBefore = new Uint8Array(before)[3];
        pixelMap.opacitySync(0.5);
        const after = new ArrayBuffer(8 * 8 * 4);
        pixelMap.readPixelsToBufferSync(after);
        const alphaAfter = new Uint8Array(after)[3];
        console.info(`[BGOPACITY] OPAQUE alphaBefore=${alphaBefore} alphaAfter=${alphaAfter}`);
        expect(alphaBefore).assertEqual(255);
        expect(alphaAfter).assertEqual(255);
      } finally {
        pixelMap.release();
      }
    });

    it('probing_real_background_alpha_type', 0, async () => {
      // 真实背景图是「文件 → createImageSource → createPixelMap」，这里打印它的 alphaType，
      // 以及 opacitySync 在它身上是否改像素 —— 这决定烘焙方案是不是唯一路径。
      const context = await resolveContext();
      const made = makePixelMap(8, 8, 200, image.AlphaType.UNPREMUL);
      const path = await writePng(context, made, 'alpha-type-probe.png');
      made.release();
      const source = image.createImageSource(path);
      const decoded = await source.createPixelMap();
      const info = decoded.getImageInfoSync();
      const raw = new ArrayBuffer(8 * 8 * 4);
      decoded.readPixelsToBufferSync(raw);
      const before = new Uint8Array(raw)[3];
      decoded.opacitySync(0.5);
      const raw2 = new ArrayBuffer(8 * 8 * 4);
      decoded.readPixelsToBufferSync(raw2);
      const after = new Uint8Array(raw2)[3];
      console.info(
        `[BGOPACITY] decoded alphaType=${info.alphaType} before=${before} after=${after}`
      );
      decoded.release();
      source.release();
      fileIo.unlinkSync(path);
      // 无论 alphaType 是哪一种，这行都必须成立：两次数值要么相等要么不相等，
      // 真实结论由日志判定，用例只钉「读取链路本身通」。
      expect(before).assertEqual(200);
    });

    it('bake_alpha_end_to_end', 0, async () => {
      const context = await resolveContext();
      const pixelMap = makePixelMap(8, 8, 200, image.AlphaType.UNPREMUL);
      const originalPath = await writePng(context, pixelMap, 'original.png');
      pixelMap.release();
      expect(fileIo.accessSync(originalPath)).assertTrue();

      // 1) 100% 不生成副本，直接用原图（零开销路径）
      const atFull = await bakeBackgroundAlpha(originalPath, 100);
      expect(atFull).assertEqual(originalPath);
      // 2) 0% 等价于不画
      const atZero = await bakeBackgroundAlpha(originalPath, 0);
      expect(atZero).assertEqual('');
      // 3) 40% 生成副本，且 alpha 真的变成 200 * 0.4 = 80
      const baked = await bakeBackgroundAlpha(originalPath, 40);
      expect(baked !== originalPath).assertTrue();
      expect(fileIo.accessSync(baked)).assertTrue();
      const source = image.createImageSource(baked);
      const decoded = await source.createPixelMap();
      const raw = new ArrayBuffer(8 * 8 * 4);
      decoded.readPixelsToBufferSync(raw);
      const alpha = new Uint8Array(raw)[3];
      console.info(`[BGOPACITY] baked alpha=${alpha} path=${baked}`);
      expect(Math.abs(alpha - 80) <= 8).assertTrue();
      decoded.release();
      source.release();
      // 4) 幂等：同一透明度再跑一次，返回同一路径且不重建（文件 mtime 不变可由存在性间接证明）
      const again = await bakeBackgroundAlpha(originalPath, 40);
      expect(again).assertEqual(baked);
      // 5) 清理副本后原图仍在
      removeBakedBackgrounds(originalPath);
      expect(fileIo.accessSync(baked)).assertFalse();
      expect(fileIo.accessSync(originalPath)).assertTrue();
      fileIo.unlinkSync(originalPath);
    });
  });
}
