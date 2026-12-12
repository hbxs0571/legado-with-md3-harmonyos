/**
 * 正文图片尺寸的异步加载（纯 IO，无页面状态）
 *
 * 批12 判据③：`loadImageSizesForDocument` 原先在 `pages/ReaderPage.ets` 上，由
 * `ReaderPaginationController` 通过 Host 接口反向调回页面执行——分页引擎要的 IO
 * 却在壳层。搬到 core 后页面只留一行转发，Host 接口签名不变。
 *
 * 搬迁纪律：方法体逐字照抄，只把 `this.getUIContext()` 改成入参。
 */

import image from '@ohos.multimedia.image';
import { LocalSemanticDocument } from '../../../data/model/LocalTextSemantics';

/** 图片固有尺寸（vp）。与页面侧 `ReaderIntrinsicImageSize` 同形。 */
export interface ReaderIntrinsicImageSize {
  width: number;
  height: number;
}

/**
 * 逐段扫描语义文档里的图片，量出固有尺寸填进 `sizes`（已存在的不重复量）。
 *
 * 尺寸按图片自身 density 归一到 vp：`info.density / 160` 是「每 vp 多少 px」的比例，
 * 所以先用它把 px 折回 vp，再交给 `UIContext.px2vp` 换算到当前显示密度。
 *
 * @param document 语义文档
 * @param sizes 目标尺寸表（原地写；调用方持有引用）
 * @param context UIContext（换 px→vp 用）
 */
export async function loadImageSizesForDocument(document: LocalSemanticDocument,
  sizes: Map<string, ReaderIntrinsicImageSize>, context: UIContext): Promise<void> {
  for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
    const paragraph = document.paragraphs[paragraphIndex];
    if (paragraph === undefined) { continue; }
    for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
      const part = paragraph.parts[partIndex];
      if (part?.kind !== 'image' || sizes.has(part.value)) { continue; }
      let source: image.ImageSource | undefined = undefined;
      try {
        source = image.createImageSource(part.value);
        const info = await source.getImageInfo();
        if (info.size.width > 0 && info.size.height > 0) {
          const density = info.density > 0 ? info.density / 160 : 1;
          sizes.set(part.value, {
            width: context.px2vp(info.size.width / density),
            height: context.px2vp(info.size.height / density)
          });
        }
      } catch (error) {
        console.error(`[ReaderPage] 读取正文图片尺寸失败: ${error}`);
      } finally {
        if (source !== undefined) {
          try { await source.release(); } catch (error) { console.error(`[ReaderPage] 释放图片源失败: ${error}`); }
        }
      }
    }
  }
}
