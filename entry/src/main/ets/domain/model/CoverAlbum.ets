/**
 * 封面相册的领域模型，对齐上游 `domain/model/CoverAlbum.kt`。
 *
 * 唯一与上游不同形的是 `CoverAlbumImageInput`：上游是
 * `data class CoverAlbumImageInput(val displayName: String, val openStream: () -> InputStream)`，
 * 用「给一个能打开流的函数」把图片来源抽象出来（Android 侧调用方传的是 ContentResolver 流）。
 * ArkTS 没有 `java.io.InputStream`，文件统一用 URI 打开（`fileIo.openSync(uri)`），
 * 所以这里换成 `sourceUri`——语义同样是「调用方只给来源，仓储负责打开并复制」。
 * 这是平台适配层，不是简化：本地仓储照旧按内容哈希命名、去重、落进 `<albumId>/`。
 */

export interface CoverAlbum {
  id: string;
  name: string;
  lightImages: CoverAlbumImage[];
  darkImages: CoverAlbumImage[];
}

export interface CoverAlbumImage {
  id: string;
  fileName: string;
  path: string;
}

export interface CoverAlbumSelection {
  albumId?: string | undefined;
}

export interface CoverAlbumImageInput {
  displayName: string;
  /** 图片来源 URI（picker 返回值或 `file://` 绝对路径）。 */
  sourceUri: string;
}
