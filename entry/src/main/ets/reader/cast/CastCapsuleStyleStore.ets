import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { CastCapsuleStyle } from './CastCapsuleStyle';

/**
 * 三颗胶囊（角色 / 未分配占位 / 配乐）的样式仓储。
 *
 * 对齐上游 `help/readaloud/cast/CastCapsuleStyleStore.kt`（154 行）：
 *   - 库名 `cast_prefs`，键就是 `role` / `placeholder` / `bgm`，值是样式 JSON；
 *   - `signature` 每次写入 +1，渲染侧据此判断「要不要重排」——头像位移会改胶囊宽度，
 *     身份没变时旧页还挂着量好的宽度，必须让分页重来一遍；
 *   - `current(type)` 按深浅模式解析出「当前实际生效」的那份（夜里取 night 值、清空 night 字段），
 *     用 `(signature shl 1) or night` 做缓存键，避免每帧重建。
 *
 * 上游底图存在 `filesDir/cast_capsule_images/` 下、由 `CastCapsuleImageCache` 解码；
 * 本地底图同样落在 `filesDir/cast_capsule_images/`（`saveImage`/`deleteImage`），
 * 解码与 LRU 在画布侧 `ReaderCanvasSurface.bgImageCache` 完成。
 */

/** 上游 `CastCapsuleStyleStore.ROLE`。 */
export const CAST_STYLE_ROLE: string = 'role';
/** 上游 `CastCapsuleStyleStore.PLACEHOLDER`。 */
export const CAST_STYLE_PLACEHOLDER: string = 'placeholder';
/** 上游 `CastCapsuleStyleStore.BGM`。 */
export const CAST_STYLE_BGM: string = 'bgm';

/** 上游 `CastCapsuleStyleStore.TYPES`。 */
export const CAST_STYLE_TYPES: string[] = [CAST_STYLE_ROLE, CAST_STYLE_PLACEHOLDER, CAST_STYLE_BGM];

/** 上游 `CastCapsuleStyleStore.PREFS`。 */
const CAST_PREFS_NAME: string = 'cast_prefs';

/** 上游 `CastCapsuleStyleStore.IMAGE_DIR`：胶囊底图目录（相对 `filesDir`）。 */
const CAST_CAPSULE_IMAGE_DIR: string = 'cast_capsule_images';

/** 样式 JSON 的形状：与 CastCapsuleStyle 的字段一一对应，便于 JSON.parse 后重建实例。 */
interface CastCapsuleStyleJson {
  cornerRadius?: number;
  bgColor?: number;
  bgColorNight?: number;
  bgImage?: string;
  bgImageNight?: string;
  avatarRadius?: number;
  avatarScale?: number;
  avatarDx?: number;
  avatarDy?: number;
  showAvatar?: boolean;
  showName?: boolean;
  showPool?: boolean;
}

export class CastCapsuleStyleStore {
  /** 每次写入 +1；渲染侧用它判断样式是否变过（变了就得重排，因为胶囊宽度会变）。 */
  static signature: number = 0;

  private static store: preferences.Preferences | undefined = undefined;
  /** 原始（未按深浅模式解析）的样式快照，避免每次 current 都读盘。 */
  private static rawCache: Map<string, CastCapsuleStyle> = new Map<string, CastCapsuleStyle>();
  /** 解析后的缓存，键 = `(signature << 1) | night`。 */
  private static resolvedCache: Map<string, CastCapsuleStyle> = new Map<string, CastCapsuleStyle>();

  /** 打开库。多次调用只真正执行一次。 */
  static async load(context: Context): Promise<void> {
    if (CastCapsuleStyleStore.store !== undefined) {
      return;
    }
    CastCapsuleStyleStore.store = await preferences.getPreferences(context, CAST_PREFS_NAME);
  }

  /** 上游 `raw(type)`：读原始样式（不做深浅模式解析）。 */
  static raw(type: string): CastCapsuleStyle {
    const cached = CastCapsuleStyleStore.rawCache.get(type);
    if (cached !== undefined) {
      return cached;
    }
    const store = CastCapsuleStyleStore.store;
    if (store === undefined) {
      return CastCapsuleStyle.defaultStyle();
    }
    const json = store.getSync(type, '') as string;
    const style = CastCapsuleStyleStore.parseStyle(json);
    CastCapsuleStyleStore.rawCache.set(type, style);
    return style;
  }

  /**
   * 上游 `current(type)`：按当前深浅模式解析出实际生效的样式。
   * 夜里把 night 值搬到前台并清空 night 字段——绘制侧只认 `bgColor` / `bgImage` 两个字段。
   */
  static current(type: string, isNight: boolean): CastCapsuleStyle {
    const cacheKey = `${CastCapsuleStyleStore.signature}|${isNight ? 1 : 0}|${type}`;
    const cached = CastCapsuleStyleStore.resolvedCache.get(cacheKey);
    if (cached !== undefined) {
      return cached;
    }
    const base = CastCapsuleStyleStore.raw(type);
    const resolved = new CastCapsuleStyle();
    resolved.copyFrom(base);
    resolved.bgColor = base.backgroundColor(isNight);
    resolved.bgImage = base.backgroundImage(isNight);
    resolved.bgColorNight = 0;
    resolved.bgImageNight = '';
    CastCapsuleStyleStore.resolvedCache.set(cacheKey, resolved);
    return resolved;
  }

  /** 上游 `set(type, style)`：写盘 + signature +1 + 清缓存。 */
  static async set(context: Context, type: string, style: CastCapsuleStyle): Promise<void> {
    await CastCapsuleStyleStore.load(context);
    const store = CastCapsuleStyleStore.store;
    if (store === undefined) {
      return;
    }
    await store.put(type, CastCapsuleStyleStore.styleToJson(style));
    await store.flush();
    CastCapsuleStyleStore.rawCache.set(type, style);
    CastCapsuleStyleStore.invalidate();
  }

  /** 上游 `reset(type)`：删掉这个键，回默认。 */
  static async reset(context: Context, type: string): Promise<void> {
    await CastCapsuleStyleStore.load(context);
    const store = CastCapsuleStyleStore.store;
    if (store === undefined) {
      return;
    }
    await store.delete(type);
    await store.flush();
    CastCapsuleStyleStore.rawCache.delete(type);
    CastCapsuleStyleStore.invalidate();
  }

  /** 样式变过之后调一次：signature +1 并清掉解析缓存，让 current 重新算。 */
  static invalidate(): void {
    CastCapsuleStyleStore.signature += 1;
    CastCapsuleStyleStore.resolvedCache.clear();
  }

  /** 上游 `preload(style)`：底图预加载。真正的解码在画布侧（`bgImageCache`），这里只保留调用点。 */
  static preload(style: CastCapsuleStyle): void {
    if (style.bgImage.length === 0 && style.bgImageNight.length === 0) {
      return;
    }
  }

  /**
   * 把选中的图片复制进应用目录，返回绝对路径。
   *
   * 对齐上游 `CastCapsuleStyleStore.saveImage(context, uri)`（`help/readaloud/cast/CastCapsuleStyleStore.kt`）：
   * 内容 URI 的授权会过期，落盘后才管长期显示；文件名带时间戳，不按内容摘要去重
   * （上游就是 `capsule_${System.currentTimeMillis()}.img`）。
   */
  static saveImage(context: Context, sourcePath: string): string {
    const directory = CastCapsuleStyleStore.imageDirectory(context);
    const target = `${directory}/capsule_${Date.now()}.img`;
    const source = fileIo.openSync(sourcePath, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(source.fd).size;
      if (size <= 0) {
        throw new Error('打不开这张图片');
      }
      fileIo.copyFileSync(source.fd, target);
    } finally {
      fileIo.closeSync(source);
    }
    return target;
  }

  /**
   * 换图或清除时把旧文件删掉，只删自己那个目录里的。
   * 对齐上游 `deleteImage(uri)` 的 canonicalFile 父目录比对。
   */
  static deleteImage(path: string): void {
    if (path.length === 0) {
      return;
    }
    const separator = path.lastIndexOf('/');
    if (separator < 0) {
      return;
    }
    const parent = path.substring(0, separator);
    if (parent.indexOf(`/${CAST_CAPSULE_IMAGE_DIR}`) < 0) {
      return;
    }
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (error) {
      console.warn(`胶囊底图删除失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 底图目录（相对 `filesDir`），对齐上游 `IMAGE_DIR = "cast_capsule_images"`。 */
  static imageDirectory(context: Context): string {
    const directory = `${context.filesDir}/${CAST_CAPSULE_IMAGE_DIR}`;
    try {
      if (!fileIo.accessSync(directory)) {
        fileIo.mkdirSync(directory, true);
      }
    } catch (_) {
      // 目录建不出来时后续复制会抛真实错误，这里不吞掉信息
    }
    return directory;
  }

  private static styleToJson(style: CastCapsuleStyle): string {
    const json: CastCapsuleStyleJson = {
      cornerRadius: style.cornerRadius,
      bgColor: style.bgColor,
      bgColorNight: style.bgColorNight,
      bgImage: style.bgImage,
      bgImageNight: style.bgImageNight,
      avatarRadius: style.avatarRadius,
      avatarScale: style.avatarScale,
      avatarDx: style.avatarDx,
      avatarDy: style.avatarDy,
      showAvatar: style.showAvatar,
      showName: style.showName,
      showPool: style.showPool
    };
    return JSON.stringify(json);
  }

  private static parseStyle(json: string): CastCapsuleStyle {
    const style = CastCapsuleStyle.defaultStyle();
    if (json.length === 0) {
      return style;
    }
    try {
      const parsed = JSON.parse(json) as CastCapsuleStyleJson;
      style.cornerRadius = parsed.cornerRadius ?? style.cornerRadius;
      style.bgColor = parsed.bgColor ?? style.bgColor;
      style.bgColorNight = parsed.bgColorNight ?? style.bgColorNight;
      style.bgImage = parsed.bgImage ?? style.bgImage;
      style.bgImageNight = parsed.bgImageNight ?? style.bgImageNight;
      style.avatarRadius = parsed.avatarRadius ?? style.avatarRadius;
      style.avatarScale = parsed.avatarScale ?? style.avatarScale;
      style.avatarDx = parsed.avatarDx ?? style.avatarDx;
      style.avatarDy = parsed.avatarDy ?? style.avatarDy;
      style.showAvatar = parsed.showAvatar ?? style.showAvatar;
      style.showName = parsed.showName ?? style.showName;
      style.showPool = parsed.showPool ?? style.showPool;
    } catch (error) {
      // 存了坏 JSON 时回落默认样式，不阻断阅读
      console.info(`胶囊样式解析失败，回落默认：${error instanceof Error ? error.message : String(error)}`);
      return CastCapsuleStyle.defaultStyle();
    }
    return style;
  }
}
