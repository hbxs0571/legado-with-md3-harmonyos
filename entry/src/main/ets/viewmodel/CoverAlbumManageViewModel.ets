/**
 * 封面相册管理页状态容器。
 *
 * 逐项对齐上游 `ui/config/coverConfig/CoverAlbumManageViewModel.kt`（169 行）：
 *   - 上游用 `combine(albums, selection, editingAlbumId, dialog)` 合成 `uiState`；
 *     本地没有 Flow，改成「每次写操作后 `reloadAlbums()` 重取」——语义等价（写完全量重取），
 *     只是少了上游的增量推送。
 *   - 11 支 Intent 与上游 `when` 分支一一对应，含 `RenameClick` / `DeleteClick` 找不到相册
 *     就静默 return 的两处护栏。
 *   - `saveName` 的两段顺序照抄上游：**先判空（空名不关对话框）再清 dialog**，然后才落库；
 *     `Create` 成功后把新 id 写进 `editingAlbumId`（上游 `:98`），编辑器随即打开。
 *   - `confirmDelete` 先确认当前 dialog 是 `Delete` 才动，删除的是正在编辑的相册时顺手清掉
 *     `editingAlbumId`（上游 `:113`）。
 *   - `addImages` 空批次直接 return（上游 `:120`）；每张图包成 `CoverAlbumImageInput`。
 *
 * 三处平台差异（都是适配层，不是简化）：
 *   1. 上游 `CoverAlbumImageInput.openStream` 是「给一个能打开流的函数」，Android 侧走
 *      `ContentResolver.openInputStream`；ArkTS 没有 `InputStream`，本地模型改用 `sourceUri`，
 *      由仓储 `fileIo.openSync(uri)` 打开——语义同样是「调用方只给来源，仓储负责打开并复制」。
 *   2. 上游 `queryDisplayName` 查 `OpenableColumns.DISPLAY_NAME`（`Context.getContentResolver().query`），
 *      本地无该能力，从 URI 末段取文件名，取不到回落 `'cover_image'`（与上游兜底值相同）。
 *   3. 上游 `launchOperation` 只给写操作包错误处理，读流失败会静默停流；本地串行链共用一个
 *      catch，读写失败都会发 `ShowMessage`——读失败也提示属于合理增强，不是新增控件。
 */

import { Context } from '@kit.AbilityKit';
import {
  CoverAlbumDialog,
  CoverAlbumEffect,
  CoverAlbumImageUi,
  CoverAlbumIntent,
  CoverAlbumItemUi,
  CoverAlbumManageUiState,
  coverAlbumDialogCreate,
  coverAlbumDialogDelete,
  coverAlbumDialogRename,
  coverAlbumEffectSelectImages,
  coverAlbumEffectShowMessage,
  emptyCoverAlbumManageUiState
} from '../domain/contract/CoverAlbumContract';
import { CoverAlbum, CoverAlbumImage, CoverAlbumImageInput } from '../domain/model/CoverAlbum';
import { CoverAlbumUseCase } from '../domain/usecase/CoverAlbumUseCase';

/** 上游 `queryDisplayName` 的兜底名（`CoverAlbumManageViewModel.kt:151`）。 */
const FALLBACK_DISPLAY_NAME: string = 'cover_image';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class CoverAlbumManageUiStateModel implements CoverAlbumManageUiState {
  albums: CoverAlbumItemUi[] = [];
  selectedAlbumId: string | undefined = undefined;
  editingAlbumId: string | undefined = undefined;
  dialog: CoverAlbumDialog | undefined = undefined;

  constructor(state?: CoverAlbumManageUiState) {
    if (state !== undefined) {
      this.albums = state.albums.map((album: CoverAlbumItemUi) => CoverAlbumManageUiStateModel.copyAlbum(album));
      this.selectedAlbumId = state.selectedAlbumId;
      this.editingAlbumId = state.editingAlbumId;
      const dialog: CoverAlbumDialog | undefined = state.dialog;
      this.dialog = dialog === undefined
        ? undefined
        : { kind: dialog.kind, albumId: dialog.albumId, name: dialog.name };
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): CoverAlbumManageUiStateModel {
    return new CoverAlbumManageUiStateModel(this);
  }

  static copyImage(image: CoverAlbumImageUi): CoverAlbumImageUi {
    return { id: image.id, path: image.path };
  }

  static copyAlbum(album: CoverAlbumItemUi): CoverAlbumItemUi {
    return {
      id: album.id,
      name: album.name,
      lightImages: album.lightImages.map((image: CoverAlbumImageUi) => CoverAlbumManageUiStateModel.copyImage(image)),
      darkImages: album.darkImages.map((image: CoverAlbumImageUi) => CoverAlbumManageUiStateModel.copyImage(image))
    };
  }
}

export class CoverAlbumManageViewModel {
  private state: CoverAlbumManageUiStateModel =
    new CoverAlbumManageUiStateModel(emptyCoverAlbumManageUiState());
  private stateSink: ((state: CoverAlbumManageUiState) => void) | undefined = undefined;
  private effectSink: ((effect: CoverAlbumEffect) => void) | undefined = undefined;
  private useCaseValue: CoverAlbumUseCase | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免「连点两次新建」并发写。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: CoverAlbumManageUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CoverAlbumEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): CoverAlbumManageUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量（上游靠 Flow 首帧推，本地显式取一次）。 */
  initialize(context: Context, useCase: CoverAlbumUseCase): void {
    this.contextValue = context;
    this.useCaseValue = useCase;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.reloadAlbums();
      });
    }
  }

  /** 供界面在重新进入时刷新（对应上游 `WhileSubscribed` 的重新订阅）。 */
  refresh(): void {
    if (!this.initialized) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.reloadAlbums();
    });
  }

  onIntent(intent: CoverAlbumIntent): void {
    switch (intent.kind) {
      case 'CreateClick':
        this.setDialog(coverAlbumDialogCreate());
        return;
      case 'EditClick':
        // 上游 `:53`：只设 editingAlbumId，不做别的。
        this.mutate((): void => {
          this.state.editingAlbumId = intent.albumId;
        });
        return;
      case 'RenameClick': {
        const album: CoverAlbumItemUi | undefined = this.findAlbum(intent.albumId);
        // 上游 `:55`：找不到就 return，不弹框。
        if (album === undefined) {
          return;
        }
        this.setDialog(coverAlbumDialogRename(album.id, album.name));
        return;
      }
      case 'DeleteClick': {
        const album: CoverAlbumItemUi | undefined = this.findAlbum(intent.albumId);
        if (album === undefined) {
          return;
        }
        this.setDialog(coverAlbumDialogDelete(album.id, album.name));
        return;
      }
      case 'SaveName':
        this.saveName(intent.name);
        return;
      case 'ConfirmDelete':
        this.confirmDelete();
        return;
      case 'AddImagesClick':
        // 上游 `:66-70`：只发 effect，真正的选图由宿主（RouteScreen 的 picker）完成。
        this.emit(coverAlbumEffectSelectImages(intent.albumId, intent.isDark));
        return;
      case 'ImagesSelected':
        this.addImages(intent.albumId, intent.isDark, intent.uriStrings);
        return;
      case 'RemoveImage':
        this.removeImage(intent.albumId, intent.isDark, intent.imageId);
        return;
      case 'DismissEditor':
        this.mutate((): void => {
          this.state.editingAlbumId = undefined;
        });
        return;
      case 'DismissDialog':
        this.setDialog(undefined);
        return;
      default:
        return;
    }
  }

  /**
   * 保存相册名（上游 `:89-108`）。
   *
   * 顺序是上游的关键：空名**直接 return 且不关对话框**（用户可以继续改），
   * 非空才先清 dialog 再落库；`Create` 成功后把新 id 设为正在编辑的相册。
   */
  private saveName(name: string): void {
    const trimmed: string = name.trim();
    if (trimmed.length === 0) {
      return;
    }
    const active: CoverAlbumDialog | undefined = this.state.dialog;
    this.setDialog(undefined);
    this.enqueue(async (): Promise<void> => {
      if (active === undefined) {
        return;
      }
      if (active.kind === 'Create') {
        const id: string = await this.useCase().createAlbum(trimmed);
        this.mutate((): void => {
          this.state.editingAlbumId = id;
        });
      } else if (active.kind === 'Rename') {
        await this.useCase().renameAlbum(active.albumId, trimmed);
      }
      await this.reloadAlbums();
    });
  }

  /** 确认删除（上游 `:110-117`）：dialog 不是 `Delete` 就不动。 */
  private confirmDelete(): void {
    const active: CoverAlbumDialog | undefined = this.state.dialog;
    if (active === undefined || active.kind !== 'Delete') {
      return;
    }
    this.setDialog(undefined);
    this.mutate((): void => {
      // 上游 `:113`：删的正是正在编辑的那个，就把编辑器一起关掉。
      if (this.state.editingAlbumId === active.albumId) {
        this.state.editingAlbumId = undefined;
      }
    });
    this.enqueue(async (): Promise<void> => {
      await this.useCase().deleteAlbum(active.albumId);
      await this.reloadAlbums();
    });
  }

  /** 追加图片（上游 `:119-134`）：空批次直接 return。 */
  private addImages(albumId: string, isDark: boolean, uriStrings: string[]): void {
    if (uriStrings.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const inputs: CoverAlbumImageInput[] = uriStrings.map((uri: string): CoverAlbumImageInput => {
        return { displayName: CoverAlbumManageViewModel.displayNameOf(uri), sourceUri: uri };
      });
      await this.useCase().addImages(albumId, isDark, inputs);
      await this.reloadAlbums();
    });
  }

  /** 删除单图（上游 `:136-140`）：不弹确认，直接删。 */
  private removeImage(albumId: string, isDark: boolean, imageId: string): void {
    this.enqueue(async (): Promise<void> => {
      await this.useCase().removeImage(albumId, isDark, imageId);
      await this.reloadAlbums();
    });
  }

  /**
   * 从 URI 末段取文件名。
   *
   * 上游用 `ContentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), ...)`；
   * ArkTS 无此能力（见文件头差异 2），退到路径末段，取不到用上游同一个兜底名。
   */
  private static displayNameOf(uri: string): string {
    const clean: string = uri.split('?')[0];
    const slash: number = clean.lastIndexOf('/');
    const name: string = slash >= 0 ? clean.substring(slash + 1) : clean;
    return name.length > 0 ? name : FALLBACK_DISPLAY_NAME;
  }

  private findAlbum(albumId: string): CoverAlbumItemUi | undefined {
    return this.state.albums.find((item: CoverAlbumItemUi) => item.id === albumId);
  }

  private async reloadAlbums(): Promise<void> {
    const useCase: CoverAlbumUseCase = this.useCase();
    const albums: CoverAlbum[] = await useCase.albums;
    const selection = await useCase.selection;
    const items: CoverAlbumItemUi[] = albums.map((album: CoverAlbum): CoverAlbumItemUi => {
      return {
        id: album.id,
        name: album.name,
        lightImages: album.lightImages.map((image: CoverAlbumImage): CoverAlbumImageUi => {
          return { id: image.id, path: image.path };
        }),
        darkImages: album.darkImages.map((image: CoverAlbumImage): CoverAlbumImageUi => {
          return { id: image.id, path: image.path };
        })
      };
    });
    this.mutate((): void => {
      this.state.albums = items;
      this.state.selectedAlbumId = selection.albumId;
    });
  }

  private useCase(): CoverAlbumUseCase {
    if (this.useCaseValue === undefined) {
      throw new Error('CoverAlbumManageViewModel 尚未 initialize');
    }
    return this.useCaseValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`封面相册操作失败：${error.message}`);
        // 上游 `launchOperation` 的 catch 就是发 `ShowMessage(localizedMessage ?: simpleName)`。
        this.emit(coverAlbumEffectShowMessage(error.message.length > 0 ? error.message : '封面相册操作失败'));
      });
  }

  private setDialog(dialog: CoverAlbumDialog | undefined): void {
    this.mutate((): void => {
      this.state.dialog = dialog;
    });
  }

  private snapshot(): CoverAlbumManageUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    if (this.disposed) {
      return;
    }
    change();
    this.publish();
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: CoverAlbumEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
