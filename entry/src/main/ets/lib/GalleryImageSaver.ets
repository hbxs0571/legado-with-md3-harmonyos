/**
 * 网页图片落相册的共享通道。
 *
 * 上游是 `ReadRssViewModel.webData2bitmap` + `ImageSaveUtils.saveImageToGallery`，
 * 与 `WebViewRouteScreen` 的长按存图共用同一段逻辑。本地原先在 `WebViewModel` 内以
 * 两个私有静态方法实现，RSS 阅读页需要同样能力时抽出为共享 lib，避免两份复制。
 *
 * 平台差异（用户可见）：HarmonyOS 的 `photoAccessHelper.createAsset` 不能指定相册子目录，
 * 因此没有上游 `folderName = "Legado"` 那一层相册目录；文件以 `WEB_<时间戳>.jpg` 落系统相册。
 */

import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import { WantLauncher } from './WantLauncher';
import { BookImageService } from '../bookSource/BookImageService';
import { appContext } from '../di/AppContext';

/**
 * 上游 `webData2bitmap(data)`：`URLUtil.isValidUrl(data)` 走网络字节，否则按 data URI 取
 * `data.split(",")[1]` 做 Base64 解码。网络分支用 `BookImageService.fetchBytes`：它带着
 * 该源的 Cookie 与 UA，等价于上游那个共用的 `okHttpClient`。
 */
export async function imageBytesOf(webPic: string, sourceOrigin: string): Promise<Uint8Array> {
  if (WantLauncher.isHttpUrl(webPic)) {
    return await BookImageService.fetchBytes(sourceOrigin, webPic);
  }
  const comma = webPic.indexOf(',');
  const payload = comma >= 0 ? webPic.substring(comma + 1) : webPic;
  const bytes = new util.Base64Helper().decodeSync(payload);
  if (bytes.length === 0) {
    throw new Error('NULL');
  }
  return bytes;
}

/**
 * 上游 `ImageSaveUtils.saveImageToGallery(context, bytes, folderName = "Legado")`。
 * 照 `components/ReaderImagePreview.ets:170-203` 的写法：ImageSource → PixelMap →
 * ImagePacker(JPEG 100) → `photoAccessHelper.createAsset` → `fileIo` 写入。
 */
export async function saveBytesToGallery(bytes: Uint8Array): Promise<void> {
  const context = appContext();
  let source: image.ImageSource | undefined = undefined;
  let pixelMap: image.PixelMap | undefined = undefined;
  let packer: image.ImagePacker | undefined = undefined;
  try {
    source = image.createImageSource(bytes.buffer as ArrayBuffer);
    pixelMap = await source.createPixelMap();
    packer = image.createImagePacker();
    const options: image.PackingOption = { format: 'image/jpeg', quality: 100 };
    const packed = await packer.packToData(pixelMap, options);
    const data = new Uint8Array(packed);
    const helper = photoAccessHelper.getPhotoAccessHelper(context);
    const assetUri = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg',
      { title: 'WEB_' + Date.now() });
    const file = fileIo.openSync(assetUri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, data.buffer);
    } finally {
      fileIo.closeSync(file);
    }
  } finally {
    if (packer !== undefined) {
      await packer.release();
    }
    if (pixelMap !== undefined) {
      await pixelMap.release();
    }
    if (source !== undefined) {
      source.release();
    }
  }
}
