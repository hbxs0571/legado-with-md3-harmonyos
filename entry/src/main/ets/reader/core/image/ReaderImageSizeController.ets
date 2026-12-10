/**
 * 图片尺寸（异步加载/同步预热）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import image from '@ohos.multimedia.image';
import { LocalTextSemantics } from '../../../data/model/LocalTextSemantics';

interface ReaderContentSegment {
  kind: 'text' | 'image';
  value: string;
  startPosition: number;
}

interface ReaderIntrinsicImageSize {
  width: number;
  height: number;
}

/**
 * 页面 struct 上被本簇方法引用的静态常量镜像（改名 ReaderPageStatics，
 * 避免与页面同名 struct 在类型空间冲突）。
 * struct 搬不走，但这些值是布局/标识常量，镜像后方法体只需把前缀换成本类名。
 */
class ReaderPageStatics {
  static readonly IMAGE_SIZES_DEBOUNCE_MILLIS: number = 100;
}

/** ReaderImageSizeController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderImageSizeHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getImageSizes(): Map<string, ReaderIntrinsicImageSize>;
  setImageSizes(next: Map<string, ReaderIntrinsicImageSize>): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  getReaderContentSegments(): ReaderContentSegment[];
  scheduleImageSizesPaginationRebuild(): void;
}

/** 图片尺寸（异步加载/同步预热） 逻辑。构造时接管宿主引用。 */
export class ReaderImageSizeController {
  private host: ReaderImageSizeHost;

  constructor(host: ReaderImageSizeHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get imageSizes(): Map<string, ReaderIntrinsicImageSize> {
    return this.host.getImageSizes();
  }

  set imageSizes(next: Map<string, ReaderIntrinsicImageSize>) {
    this.host.setImageSizes(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getReaderContentSegments(): ReaderContentSegment[] {
    return this.host.getReaderContentSegments();
  }

  scheduleImageSizesPaginationRebuild(): void {
    this.host.scheduleImageSizesPaginationRebuild();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  async loadContentImageSizes(): Promise<void> {
    const segments = this.getReaderContentSegments();
    const nextSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);
    let changed = false;
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index];
      if (segment === undefined || segment.kind !== 'image' || nextSizes.has(segment.value)) {
        continue;
      }
      let source: image.ImageSource | undefined = undefined;
      try {
        source = image.createImageSource(segment.value);
        const info = await source.getImageInfo();
        if (info.size.width > 0 && info.size.height > 0) {
          const density = info.density > 0 ? info.density / 160 : 1;
          const widthPx = info.size.width / density;
          const heightPx = info.size.height / density;
          const context = this.getUIContext();
          nextSizes.set(segment.value, {
            width: context.px2vp(widthPx),
            height: context.px2vp(heightPx)
          });
          changed = true;
        }
      } catch (error) {
        console.error(`[ReaderPage] 读取图片尺寸失败: ${error}`);
      } finally {
        if (source !== undefined) {
          try {
            await source.release();
          } catch (error) {
            console.error(`[ReaderPage] 释放图片源失败: ${error}`);
          }
        }
      }
    }
    if (changed) {
      this.imageSizes = nextSizes;
      // 不在这里直接重排：尺寸是一张张异步到齐的，20 张图就会排 20 次全章。
      // 交给防抖窗口，窗口末尾只排一次，且这一轮跳过语义解析与高亮匹配。
      this.scheduleImageSizesPaginationRebuild();
    }
    // 批 3 确认打点：异步图片尺寸是否变化、是否会调度第二次 rebuild。
    console.info(`[ReaderBench] imageSizesReloaded rebuildAgain=${changed}`);
  }

  /**
   * 首次排版前把本章图片尺寸量好（上游 `ReadBookController.kt:239-248` 的口径）。
   *
   * 上游在排版期就用 `ImageProvider.getImageSize` 拿到真实尺寸，异步解码完成只重绘，
   * 所以图片出现时正文不会跳。本地原来是「先按行高正方形占位排版、尺寸到了再重排」，
   * 每张图加载完都会把整章行位推一遍。这里在首排之前同步量一次，
   * 量到的尺寸直接进 `imageSizes`，之后的分页就用真实尺寸，不再有二次重排。
   *
   * 同步接口会阻塞当前线程（SDK 明确警告），所以只处理本章、只处理尚未量过的图，
   * 且章节图片数量很少时收益最大；量失败就退回异步路径，不阻塞开书。
   */
  primeContentImageSizesSync(): void {
    const segments = this.getReaderContentSegments();
    let pending = 0;
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index];
      if (segment !== undefined && segment.kind === 'image' && !this.imageSizes.has(segment.value)) {
        pending++;
      }
    }
    if (pending === 0) {
      return;
    }
    const nextSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);
    let changed = false;
    const context = this.getUIContext();
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index];
      if (segment === undefined || segment.kind !== 'image' || nextSizes.has(segment.value)) {
        continue;
      }
      let source: image.ImageSource | undefined = undefined;
      try {
        source = image.createImageSource(segment.value);
        const info = source.getImageInfoSync();
        if (info.size.width > 0 && info.size.height > 0) {
          const density = info.density > 0 ? info.density / 160 : 1;
          nextSizes.set(segment.value, {
            width: context.px2vp(info.size.width / density),
            height: context.px2vp(info.size.height / density)
          });
          changed = true;
        }
      } catch (error) {
        console.warn(`[ReaderPage] 同步读取图片尺寸失败，退回异步: ${error}`);
      } finally {
        if (source !== undefined) {
          try {
            source.release();
          } catch (error) {
            console.warn(`[ReaderPage] 释放图片源失败: ${error}`);
          }
        }
      }
    }
    if (changed) {
      this.imageSizes = nextSizes;
    }
  }
}
