/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/CoverAlbumUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（38 行）：
 * ```
 * class CoverAlbumUseCase(private val gateway: CoverAlbumGateway) {
 *     val albums = gateway.albums
 *     val selection = gateway.selection
 *     fun selectedImagePaths(isDark: Boolean) = gateway.selectedImagePaths(isDark)
 *     suspend fun createAlbum(name: String) = gateway.createAlbum(name)
 *     suspend fun importAlbum(name, lightImages, darkImages) = gateway.importAlbum(...)
 *     suspend fun renameAlbum(albumId: String, name: String) = gateway.renameAlbum(albumId, name)
 *     suspend fun deleteAlbum(albumId: String) = gateway.deleteAlbum(albumId)
 *     suspend fun addImages(albumId, isDark, images) = gateway.addImages(...)
 *     suspend fun removeImage(albumId, isDark, imageId) = gateway.removeImage(...)
 *     suspend fun selectAlbum(albumId: String?) = gateway.selectAlbum(albumId)
 * }
 * ```
 * 上游 `albums`/`selection` 是 Flow；本地网关对应成员已经是 `Promise`，
 * 这里原样转出（`get albums` / `get selection`），不另包一层。
 */

import { CoverAlbumGateway } from '../gateway/CoverAlbumGateway';
import { CoverAlbum, CoverAlbumImageInput, CoverAlbumSelection } from '../model/CoverAlbum';

export class CoverAlbumUseCase {
  private readonly gateway: CoverAlbumGateway;

  constructor(gateway: CoverAlbumGateway) {
    this.gateway = gateway;
  }

  get albums(): Promise<CoverAlbum[]> {
    return this.gateway.albums;
  }

  get selection(): Promise<CoverAlbumSelection> {
    return this.gateway.selection;
  }

  selectedImagePaths(isDark: boolean): string[] {
    return this.gateway.selectedImagePaths(isDark);
  }

  async createAlbum(name: string): Promise<string> {
    return await this.gateway.createAlbum(name);
  }

  async importAlbum(name: string, lightImages: CoverAlbumImageInput[],
    darkImages: CoverAlbumImageInput[]): Promise<string> {
    return await this.gateway.importAlbum(name, lightImages, darkImages);
  }

  async renameAlbum(albumId: string, name: string): Promise<void> {
    await this.gateway.renameAlbum(albumId, name);
  }

  async deleteAlbum(albumId: string): Promise<void> {
    await this.gateway.deleteAlbum(albumId);
  }

  async addImages(albumId: string, isDark: boolean,
    images: CoverAlbumImageInput[]): Promise<void> {
    await this.gateway.addImages(albumId, isDark, images);
  }

  async removeImage(albumId: string, isDark: boolean, imageId: string): Promise<void> {
    await this.gateway.removeImage(albumId, isDark, imageId);
  }

  async selectAlbum(albumId: string | undefined): Promise<void> {
    await this.gateway.selectAlbum(albumId);
  }
}
