/**
 * 封面相册网关实现。
 *
 * 上游 `data/repository/CoverAlbumRepository.kt` 的九个网关方法逐条落到本地
 * `data/CoverAlbumRepository`。本地那份是「同步缓存 + 异步读写」的形状
 * （`getAlbums()`/`getSelection()` 供设置页 aboutToAppear 同步取值），
 * 网关要的是 `Promise`，所以每次操作前先 `load`/`loadSelection` 保证缓存是最新的。
 *
 * 三处口径对齐上游：
 * 1. `createAlbum`/`renameAlbum` 对名字 `trim()`（上游 `:100`、`:140`）；
 * 2. `selectAlbum(undefined)` 落成空串（上游 `persistSelection(null)`，本地用空串表示未选择）；
 * 3. `selectAlbum` 选一个不存在的 id 时什么都不做（上游 `:225` 的 `return@withLock`）。
 */

import { common } from '@kit.AbilityKit';
import { CoverAlbum, CoverAlbumImage, CoverAlbumImageInput, CoverAlbumSelection } from '../../domain/model/CoverAlbum';
import { CoverAlbumGateway } from '../../domain/gateway/CoverAlbumGateway';
import { CoverAlbumImageItem, CoverAlbumItem, CoverAlbumRepository } from '../../data/repository/CoverAlbumRepository';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 本地相册项 → 领域模型（字段一一对应，`CoverAlbumImageItem` 与 `CoverAlbumImage` 同形）。 */
function toDomainAlbum(item: CoverAlbumItem): CoverAlbum {
  const toImages = (images: CoverAlbumImageItem[]): CoverAlbumImage[] => {
    return images.map((image: CoverAlbumImageItem): CoverAlbumImage => {
      return { id: image.id, fileName: image.fileName, path: image.path };
    });
  };
  return {
    id: item.id,
    name: item.name,
    lightImages: toImages(item.lightImages),
    darkImages: toImages(item.darkImages)
  };
}

function sourceUris(images: CoverAlbumImageInput[]): string[] {
  return images.map((image: CoverAlbumImageInput): string => image.sourceUri);
}

export class CoverAlbumGatewayImpl implements CoverAlbumGateway {
  private readonly repository: CoverAlbumRepository = appContainer().coverAlbum;

  get albums(): Promise<CoverAlbum[]> {
    return this.loadAlbums();
  }

  get selection(): Promise<CoverAlbumSelection> {
    return this.loadSelection();
  }

  selectedImagePaths(isDark: boolean): string[] {
    return this.repository.selectedImagePaths(isDark);
  }

  async createAlbum(name: string): Promise<string> {
    const context: common.Context = appContext();
    const id: string = await this.repository.createAlbum(context, name.trim());
    return id;
  }

  async importAlbum(
    name: string, lightImages: CoverAlbumImageInput[], darkImages: CoverAlbumImageInput[]
  ): Promise<string> {
    const context: common.Context = appContext();
    const id: string = await this.repository.importAlbum(
      context, name.trim(), sourceUris(lightImages), sourceUris(darkImages));
    return id;
  }

  async renameAlbum(albumId: string, name: string): Promise<void> {
    await this.repository.renameAlbum(appContext(), albumId, name.trim());
  }

  async deleteAlbum(albumId: string): Promise<void> {
    await this.repository.deleteAlbum(appContext(), albumId);
  }

  async addImages(albumId: string, isDark: boolean, images: CoverAlbumImageInput[]): Promise<void> {
    // 上游 `:161` 开头就是 `if (images.isEmpty()) return@withContext`，空批次不落盘。
    if (images.length === 0) {
      return;
    }
    await this.repository.importImages(appContext(), albumId, isDark, sourceUris(images));
  }

  async removeImage(albumId: string, isDark: boolean, imageId: string): Promise<void> {
    await this.repository.removeImage(appContext(), albumId, isDark, imageId);
  }

  async selectAlbum(albumId: string | undefined): Promise<void> {
    const context: common.Context = appContext();
    const albums: CoverAlbumItem[] = await this.repository.load(context);
    if (albumId !== undefined && !albums.some((item: CoverAlbumItem) => item.id === albumId)) {
      return;
    }
    await this.repository.setSelection(context, albumId === undefined ? '' : albumId);
  }

  private async loadAlbums(): Promise<CoverAlbum[]> {
    const items: CoverAlbumItem[] = await this.repository.load(appContext());
    return items.map((item: CoverAlbumItem): CoverAlbum => toDomainAlbum(item));
  }

  private async loadSelection(): Promise<CoverAlbumSelection> {
    const selected: string = await this.repository.loadSelection(appContext());
    return selected.length > 0 ? { albumId: selected } : {};
  }
}
