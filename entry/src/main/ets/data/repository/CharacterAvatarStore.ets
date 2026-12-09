/**
 * 人物头像的落盘与裁剪，对齐上游 `ui/book/knowledge/CharacterAvatarImage.kt`（128 行）。
 *
 * 上游口径（`CharacterAvatarImage.kt`）：
 * - `saveCharacterAvatar(context, sourceUri, crop, outputSize = 512)`：解码原图 → 按
 *   `crop.viewportSize / zoom / offsetX / offsetY` 算出取景框对应的原图像素矩形 → 画到
 *   512×512 画布 → 以 JPEG 92 存进 `filesDir/character_avatars/<uuid>.jpg` → 返回文件 URI。
 * - `deleteCharacterAvatar(context, avatarUri)`：只删 `character_avatars` 目录内的文件。
 * - `decodeCharacterAvatarBitmap(context, uri, maxSideSize = 2048)`：链接头像先取图再裁，
 *   本地走 `BookImageService.fetchBytes`（同一套 `HttpClient.executeBinary`）。
 *
 * 本地用 `image.ImageSource.createPixelMap({ desiredRegion, desiredSize, cropAndScaleStrategy })`
 * 一步完成「裁 + 缩」，比上游「先 decode 整图再 Canvas.drawBitmap」省内存，语义等价：
 * - `desiredRegion` = 上游 `sourceRect`（原图像素坐标，已夹进图内）；
 * - `desiredSize` = `outputSize × outputSize`；
 * - `CROP_FIRST` 保证先裁后缩（SDK `DecodingOptions` 注释明确：两者同时给必须指定顺序，推荐 CROP_FIRST）。
 */
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { BookImageService } from '../../bookSource/BookImageService';

/** 头像落盘目录名（上游 `File(context.filesDir, "character_avatars")`）。 */
const AVATAR_DIR_NAME: string = 'character_avatars';
/** 输出边长（上游 `outputSize: Int = 512`）。 */
const AVATAR_OUTPUT_SIZE: number = 512;
/** JPEG 质量（上游 `Bitmap.CompressFormat.JPEG, 92`）。 */
const AVATAR_JPEG_QUALITY: number = 92;
/** 链接头像解码上限（上游 `maxSideSize: Int = 2048`）。 */
const AVATAR_DECODE_MAX_SIDE: number = 2048;

/** 裁剪参数，字段与上游 `CharacterAvatarCrop` 一一对应（单位都是 px）。 */
export interface CharacterAvatarCrop {
  zoom: number;
  offsetX: number;
  offsetY: number;
  viewportSize: number;
}

/** 原图像素尺寸。 */
interface AvatarImageSize {
  width: number;
  height: number;
}

/** 原图像素矩形（对应上游 `RectF sourceRect`）。 */
interface AvatarSourceRect {
  left: number;
  top: number;
  width: number;
  height: number;
}

export class CharacterAvatarStore {
  /** 头像目录，不存在则创建（上游 `File(context.filesDir, "character_avatars").apply { mkdirs() }`）。 */
  static dirOf(context: Context): string {
    const dir: string = `${context.filesDir}/${AVATAR_DIR_NAME}`;
    if (!fileIo.accessSync(dir)) {
      fileIo.mkdirSync(dir, true);
    }
    return dir;
  }

  /**
   * 上游 `saveCharacterAvatar`：按裁剪参数把图裁成 512×512 JPEG 落盘，返回文件 URI。
   * 失败抛错（调用方 toast）。
   */
  static async save(context: Context, sourceUri: string, crop: CharacterAvatarCrop): Promise<string> {
    const source: image.ImageSource | undefined = image.createImageSource(sourceUri);
    if (source === undefined) {
      throw new Error('头像原图无法解码');
    }
    let pixelMap: image.PixelMap | undefined = undefined;
    let packer: image.ImagePacker | undefined = undefined;
    try {
      const info: image.ImageInfo = await source.getImageInfo();
      const imageSize: AvatarImageSize = { width: info.size.width, height: info.size.height };
      if (imageSize.width <= 0 || imageSize.height <= 0) {
        throw new Error('头像原图尺寸异常');
      }
      const rect: AvatarSourceRect = CharacterAvatarStore.sourceRectOf(imageSize, crop);
      const options: image.DecodingOptions = {
        desiredRegion: {
          x: Math.round(rect.left),
          y: Math.round(rect.top),
          size: { width: Math.round(rect.width), height: Math.round(rect.height) }
        },
        desiredSize: { width: AVATAR_OUTPUT_SIZE, height: AVATAR_OUTPUT_SIZE },
        // 两者同时给时必须显式指定顺序，SDK 注释推荐 CROP_FIRST（先裁后缩）。
        cropAndScaleStrategy: image.CropAndScaleStrategy.CROP_FIRST
      };
      pixelMap = await source.createPixelMap(options);
      packer = image.createImagePacker();
      const packOptions: image.PackingOption = { format: 'image/jpeg', quality: AVATAR_JPEG_QUALITY };
      const packed: ArrayBuffer = await packer.packToData(pixelMap, packOptions);
      const dir: string = CharacterAvatarStore.dirOf(context);
      const target: string = `${dir}/${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}.jpg`;
      const file = fileIo.openSync(target, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE
        | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, packed);
      } finally {
        fileIo.closeSync(file);
      }
      return fileUri.getUriFromPath(target);
    } finally {
      if (packer !== undefined) { await packer.release(); }
      if (pixelMap !== undefined) { pixelMap.release(); }
      source.release();
    }
  }

  /**
   * 链接头像：先取回字节落临时文件，再走同一套裁剪（上游 `decodeCharacterAvatarBitmap` 的
   * http/https 分支用 Coil 取图，本地用 `BookImageService.fetchBytes`）。
   */
  static async saveFromUrl(context: Context, url: string, crop: CharacterAvatarCrop): Promise<string> {
    const bytes: Uint8Array = await BookImageService.fetchBytes('', url);
    const tmp: string = `${context.cacheDir}/avatar-src-${Date.now().toString(36)}.img`;
    const file = fileIo.openSync(tmp, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE
      | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
    } finally {
      fileIo.closeSync(file);
    }
    try {
      return await CharacterAvatarStore.save(context, fileUri.getUriFromPath(tmp), crop);
    } finally {
      if (fileIo.accessSync(tmp)) { fileIo.unlinkSync(tmp); }
    }
  }

  /** 上游 `deleteCharacterAvatar`：只删 `character_avatars` 目录内的文件。 */
  static delete(context: Context, avatarUri: string): void {
    if (avatarUri.length === 0) { return; }
    const dir: string = `${context.filesDir}/${AVATAR_DIR_NAME}`;
    let path: string = avatarUri;
    const schemeIndex: number = avatarUri.indexOf('://');
    if (schemeIndex >= 0) {
      // file://<bundle>/<absolute path> 形式，取 scheme 之后的绝对路径段。
      const rest: string = avatarUri.substring(schemeIndex + 3);
      const slash: number = rest.indexOf('/');
      path = slash >= 0 ? rest.substring(slash) : '';
    }
    if (path.length === 0 || !path.startsWith(dir)) { return; }
    try {
      if (fileIo.accessSync(path)) { fileIo.unlinkSync(path); }
    } catch (_) {
      // 文件已不在就当作删掉了，与上游 runCatching 一致。
    }
  }

  /**
   * 上游 `saveCharacterAvatar` 里算 `sourceRect` 的那段（逐行照搬）：
   * ```
   * baseScale = max(viewportSize / bitmap.width, viewportSize / bitmap.height)
   * totalScale = baseScale * zoom
   * imageLeft = (viewportSize - bitmap.width * totalScale) / 2 + offsetX
   * imageTop  = (viewportSize - bitmap.height * totalScale) / 2 + offsetY
   * sourceRect = RectF((0 - imageLeft) / totalScale, (0 - imageTop) / totalScale,
   *                    (viewportSize - imageLeft) / totalScale, (viewportSize - imageTop) / totalScale)
   * sourceRect.offset(clamp(left, 0, width - sourceRect.width) - left, ...)
   * ```
   */
  static sourceRectOf(imageSize: AvatarImageSize, crop: CharacterAvatarCrop): AvatarSourceRect {
    const viewport: number = Math.max(1, crop.viewportSize);
    const baseScale: number = Math.max(viewport / imageSize.width, viewport / imageSize.height);
    const totalScale: number = baseScale * Math.max(1, crop.zoom);
    const imageLeft: number = (viewport - imageSize.width * totalScale) / 2 + crop.offsetX;
    const imageTop: number = (viewport - imageSize.height * totalScale) / 2 + crop.offsetY;
    const rawLeft: number = (0 - imageLeft) / totalScale;
    const rawTop: number = (0 - imageTop) / totalScale;
    const rawWidth: number = (viewport - imageLeft) / totalScale - rawLeft;
    const rawHeight: number = (viewport - imageTop) / totalScale - rawTop;
    // 上游是 offset(clamp(left, 0, width - rectWidth) - left, ...)，即整体平移进图内。
    const maxLeft: number = Math.max(0, imageSize.width - rawWidth);
    const maxTop: number = Math.max(0, imageSize.height - rawHeight);
    return {
      left: Math.min(Math.max(rawLeft, 0), maxLeft),
      top: Math.min(Math.max(rawTop, 0), maxTop),
      width: Math.max(1, Math.min(rawWidth, imageSize.width)),
      height: Math.max(1, Math.min(rawHeight, imageSize.height))
    };
  }

  /** 链接头像解码上限常量对外暴露，供页面校验 URL 长度时参考（与上游同名常量同值）。 */
  static decodeMaxSide(): number {
    return AVATAR_DECODE_MAX_SIDE;
  }
}
