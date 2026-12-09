import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { normalizeOpacityPercent } from './ThemeSettingsRepository';

/**
 * 主题容器/项目背景图的「已套用透明度」实现。
 *
 * 上游 `AppContainerBackground.kt:55-70` 在 `.paint(painter, alpha = theme.appColumnBackgroundOpacity / 100f)`
 * 里把透明度乘进绘制 alpha；ArkUI 的 `backgroundImage()` 没有 alpha 参数
 * （`common.d.ts:16976-17012` 的 `BackgroundImageOptions` 只有 `syncLoad`/`repeat`），
 * 也没有等价的 `paint(alpha=)` 入口。
 *
 * 实测两条候选路径（`entry/src/ohosTest/ets/test/ThemeBackgroundOpacity.test.ets`）：
 * - `PixelMap.opacitySync(rate)` **只改绘制元数据、不改像素**（8×8 全不透明图 `opacitySync(0.5)`
 *   后 `readPixelsToBufferSync` 读回的 alpha 仍是 255，日志 `[BGOPACITY] alphaBefore=255 alphaAfter=255`）。
 * - **把 alpha 逐像素乘进 RGBA 缓冲，重新编码成 PNG 落盘**：实测 200 → 80（rate 0.4），
 *   落盘后 PNG 解码回来仍是 80，链路成立。
 *
 * 所以这里走第二条：烘焙出一份带透明度的副本文件，把「原图路径」换成「副本路径」。
 * 好处是 30 个消费点（15 个文件的 `.backgroundImage(...)`）一个字都不用改 ——
 * 它们拿到的仍是一个路径，只是这张图本身已经半透明了。
 *
 * 透明度为 100 时**不生成副本**，直接用原图，绝大多数用户不动滑块就走零开销路径。
 */

/** 副本文件名里的中间标记：`<stem>.bgop<rate千分比>.png`。 */
const BAKED_MARK = '.bgop';

/** 抓取副本路径用的临时缓冲区大小上限，避免对超大图算错长度。 */
const MAX_BAKE_PIXELS = 4096 * 4096;

/**
 * 副本路径构造：`<dir>/<stem>.bgop<rate千分比>.png`。
 *
 * 千分比而非百分比，是为了让 0..100 的 101 个取值各有一份稳定命名，
 * 调滑块来回切不会互相覆盖也不会无限增殖。
 */
export function bakedBackgroundPath(sourcePath: string, opacityPercent: number): string {
  if (sourcePath.length === 0) {
    return '';
  }
  const slash = sourcePath.lastIndexOf('/');
  const dir = slash >= 0 ? sourcePath.substring(0, slash) : '';
  const file = slash >= 0 ? sourcePath.substring(slash + 1) : sourcePath;
  const dot = file.lastIndexOf('.');
  const stem = dot > 0 ? file.substring(0, dot) : file;
  const rateThousand = normalizeOpacityPercent(opacityPercent) * 10;
  const name = `${stem}${BAKED_MARK}${rateThousand}.png`;
  return dir.length > 0 ? `${dir}/${name}` : name;
}

/**
 * 烘焙一份带透明度的副本，返回应交给 `.backgroundImage()` 的路径。
 *
 * @param sourcePath 原图沙箱绝对路径（不带 `file://`）
 * @param opacityPercent 0..100；100 直接返回原路径不生成副本；0 返回空串（等价上游不画）
 * @returns 副本路径；烘焙失败时返回原路径（宁可没透明度也别丢图）
 */
export async function bakeBackgroundAlpha(sourcePath: string, opacityPercent: number): Promise<string> {
  if (sourcePath.length === 0) {
    return '';
  }
  const opacity = normalizeOpacityPercent(opacityPercent);
  if (opacity >= 100) {
    // 100% 不需要副本；之前拖滑块留下的同源副本此时全是垃圾，一并清掉。
    pruneOtherBaked(sourcePath, sourcePath);
    return sourcePath;
  }
  if (opacity <= 0) {
    // 完全透明等价于不画，返回空串让消费点退回 transparent_pixel。
    return '';
  }
  const target = bakedBackgroundPath(sourcePath, opacity);
  if (target.length === 0) {
    return sourcePath;
  }
  if (fileIo.accessSync(target)) {
    return target;
  }
  let source: image.ImageSource | undefined = undefined;
  let decoded: image.PixelMap | undefined = undefined;
  let scaled: image.PixelMap | undefined = undefined;
  let packer: image.ImagePacker | undefined = undefined;
  try {
    source = image.createImageSource(sourcePath);
    decoded = await source.createPixelMap();
    const info = decoded.getImageInfoSync();
    const pixelCount = info.size.width * info.size.height;
    if (pixelCount <= 0 || pixelCount > MAX_BAKE_PIXELS) {
      return sourcePath;
    }
    const byteLength = pixelCount * 4;
    const buffer = new ArrayBuffer(byteLength);
    decoded.readPixelsToBufferSync(buffer);
    const pixels = new Uint8Array(buffer);
    const rate = opacity / 100;
    for (let i = 3; i < byteLength; i += 4) {
      const alpha = pixels[i];
      pixels[i] = Math.max(0, Math.min(255, Math.round(alpha * rate)));
    }
    // 关键：解码出来的 PixelMap 是只读的（`writeBufferToPixels` 报 `62980248 Pixelmap not allow modify`），
    // 所以不能原地写回，而是用改好的缓冲**新建**一张可编辑图再编码。
    // alphaType 用 UNPREMUL：缓冲里是未预乘的 RGBA，若标成 PREMUL 编码器会再乘一次 alpha 导致发暗。
    const createOptions: image.InitializationOptions = {
      size: { width: info.size.width, height: info.size.height },
      srcPixelFormat: image.PixelMapFormat.RGBA_8888,
      pixelFormat: image.PixelMapFormat.RGBA_8888,
      editable: false,
      alphaType: image.AlphaType.UNPREMUL
    };
    scaled = image.createPixelMapSync(buffer, createOptions);
    packer = image.createImagePacker();
    const packingOptions: image.PackingOption = { format: 'image/png', quality: 100 };
    const encoded = await packer.packing(scaled, packingOptions);
    if (encoded.byteLength <= 0) {
      return sourcePath;
    }
    const file = fileIo.openSync(target, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, encoded);
    } finally {
      fileIo.closeSync(file);
    }
    // 拖滑块时每个整数取值都会生成一份副本，同源只留当前这份，否则目录里堆满中间版本。
    pruneOtherBaked(sourcePath, target);
    return target;
  } catch (error) {
    // 烘焙失败不该让背景图消失：退回原图，只是少了透明度。
    console.warn(`[BakedBackground] 生成带透明度的副本失败，退回原图：${error}`);
    return sourcePath;
  } finally {
    if (packer !== undefined) {
      packer.release();
    }
    if (scaled !== undefined) {
      scaled.release();
    }
    if (decoded !== undefined) {
      decoded.release();
    }
    if (source !== undefined) {
      source.release();
    }
  }
}

/**
 * 清掉某个原图派生出来的副本里、除了 `keepPath` 之外的那些。
 *
 * 拖动透明度滑块时每停一次就会按当时的整数百分比生成一份副本，
 * 若不清，目录里会堆出十几份只差 alpha 的文件。`keepPath` 为空表示一份都不留。
 */
function pruneOtherBaked(sourcePath: string, keepPath: string): void {
  if (sourcePath.length === 0) {
    return;
  }
  const slash = sourcePath.lastIndexOf('/');
  if (slash < 0) {
    return;
  }
  const dir = sourcePath.substring(0, slash);
  const file = sourcePath.substring(slash + 1);
  const dot = file.lastIndexOf('.');
  const stem = dot > 0 ? file.substring(0, dot) : file;
  const prefix = `${stem}${BAKED_MARK}`;
  const keepName = keepPath.length > slash + 1 ? keepPath.substring(slash + 1) : '';
  let names: string[] = [];
  try {
    names = fileIo.listFileSync(dir);
  } catch (error) {
    return;
  }
  for (const name of names) {
    if (!name.startsWith(prefix) || name === keepName) {
      continue;
    }
    try {
      fileIo.unlinkSync(`${dir}/${name}`);
    } catch (error) {
      // 已不在就算了。
    }
  }
}

/**
 * 清掉某个原图派生出来的所有副本。
 *
 * 上游换图/移除背景图时会删旧文件（`ThemeConfigViewModel.kt:501-525 removeContainerBackground`）；
 * 本地副本是派生产物，换图后旧副本不再被引用。启动清理的统一引用集合也会兜住，
 * 但换图当下主动清一次更干净，避免同目录堆一堆中间版本。
 */
export function removeBakedBackgrounds(sourcePath: string): void {
  if (sourcePath.length === 0) {
    return;
  }
  const slash = sourcePath.lastIndexOf('/');
  if (slash < 0) {
    return;
  }
  const dir = sourcePath.substring(0, slash);
  const file = sourcePath.substring(slash + 1);
  const dot = file.lastIndexOf('.');
  const stem = dot > 0 ? file.substring(0, dot) : file;
  const prefix = `${stem}${BAKED_MARK}`;
  let names: string[] = [];
  try {
    names = fileIo.listFileSync(dir);
  } catch (error) {
    return;
  }
  for (const name of names) {
    if (!name.startsWith(prefix)) {
      continue;
    }
    try {
      fileIo.unlinkSync(`${dir}/${name}`);
    } catch (error) {
      // 已不在就算了，副本清理失败不影响功能。
    }
  }
}
