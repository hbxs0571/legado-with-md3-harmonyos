/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/CoverAlbumGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { CoverAlbum, CoverAlbumImageInput, CoverAlbumSelection } from '../model/CoverAlbum';

export interface CoverAlbumGateway {
  readonly albums: Promise<CoverAlbum[]>;
  readonly selection: Promise<CoverAlbumSelection>;
  selectedImagePaths(isDark: boolean): string[];
  createAlbum(name: string): Promise<string>;
  importAlbum(name: string, lightImages: CoverAlbumImageInput[], darkImages: CoverAlbumImageInput[]): Promise<string>;
  renameAlbum(albumId: string, name: string): Promise<void>;
  deleteAlbum(albumId: string): Promise<void>;
  addImages(albumId: string, isDark: boolean, images: CoverAlbumImageInput[]): Promise<void>;
  removeImage(albumId: string, isDark: boolean, imageId: string): Promise<void>;
  selectAlbum(albumId: string | undefined): Promise<void>;
}
