/**
 * 封面相册（自定义封面来源）契约。
 *
 * 上游 `ui/config/coverConfig/CoverAlbumContract.kt`（68 行）逐条对齐。
 * 本地差异：`ImmutableList` 用普通数组；`CoverAlbumItemUi` 的图片项
 * 复用 `domain/model/CoverAlbum.ets` 里已有的同义类型不成立（那边是
 * `CoverAlbumImageInput`，是"待导入的输入"而不是"已入库的项"），
 * 因此这里按上游独立定义 `CoverAlbumImageUi`。
 */

/** 上游 `CoverAlbumContract.kt:16-19 CoverAlbumImageUi`。 */
export interface CoverAlbumImageUi {
  id: string;
  path: string;
}

/** 上游 `CoverAlbumContract.kt:8-13 CoverAlbumItemUi`。 */
export interface CoverAlbumItemUi {
  id: string;
  name: string;
  lightImages: CoverAlbumImageUi[];
  darkImages: CoverAlbumImageUi[];
}

/** 上游 `CoverAlbumContract.kt:22-25 CoverAlbumSelectionUiState`。 */
export interface CoverAlbumSelectionUiState {
  albums: CoverAlbumItemUi[];
  selectedAlbumId: string | undefined;
}

export function emptyCoverAlbumSelectionUiState(): CoverAlbumSelectionUiState {
  return { albums: [], selectedAlbumId: undefined };
}

/** 上游 `CoverAlbumDialog`（3 支）。 */
export type CoverAlbumDialogKind = 'Create' | 'Rename' | 'Delete';

export interface CoverAlbumDialog {
  kind: CoverAlbumDialogKind;
  /** `Rename` / `Delete` 的相册 id。 */
  albumId: string;
  /** `Rename` 的当前名 / `Delete` 的相册名。 */
  name: string;
}

export function coverAlbumDialogCreate(): CoverAlbumDialog {
  return { kind: 'Create', albumId: '', name: '' };
}

export function coverAlbumDialogRename(albumId: string, currentName: string): CoverAlbumDialog {
  return { kind: 'Rename', albumId: albumId, name: currentName };
}

export function coverAlbumDialogDelete(albumId: string, name: string): CoverAlbumDialog {
  return { kind: 'Delete', albumId: albumId, name: name };
}

/** 上游 `CoverAlbumContract.kt:28-33 CoverAlbumManageUiState`。 */
export interface CoverAlbumManageUiState {
  albums: CoverAlbumItemUi[];
  selectedAlbumId: string | undefined;
  editingAlbumId: string | undefined;
  dialog: CoverAlbumDialog | undefined;
}

export function emptyCoverAlbumManageUiState(): CoverAlbumManageUiState {
  return { albums: [], selectedAlbumId: undefined, editingAlbumId: undefined, dialog: undefined };
}

/** 上游 `CoverAlbumIntent`（12 支）。 */
export type CoverAlbumIntentKind =
  'CreateClick' | 'EditClick' | 'RenameClick' | 'DeleteClick' |
  'SaveName' | 'ConfirmDelete' | 'AddImagesClick' | 'ImagesSelected' |
  'RemoveImage' | 'DismissEditor' | 'DismissDialog';

export interface CoverAlbumIntent {
  kind: CoverAlbumIntentKind;
  albumId: string;
  /** `AddImagesClick` / `ImagesSelected` / `RemoveImage` 区分浅色与深色图集。 */
  isDark: boolean;
  /** `SaveName` 的新名字。 */
  name: string;
  /** `ImagesSelected` 选中的图片路径集合。 */
  uriStrings: string[];
  /** `RemoveImage` 的图片 id。 */
  imageId: string;
}

function coverAlbumIntent(kind: CoverAlbumIntentKind): CoverAlbumIntent {
  return { kind: kind, albumId: '', isDark: false, name: '', uriStrings: [], imageId: '' };
}

export function coverAlbumIntentCreateClick(): CoverAlbumIntent {
  return coverAlbumIntent('CreateClick');
}

export function coverAlbumIntentEditClick(albumId: string): CoverAlbumIntent {
  const it = coverAlbumIntent('EditClick');
  it.albumId = albumId;
  return it;
}

export function coverAlbumIntentRenameClick(albumId: string): CoverAlbumIntent {
  const it = coverAlbumIntent('RenameClick');
  it.albumId = albumId;
  return it;
}

export function coverAlbumIntentDeleteClick(albumId: string): CoverAlbumIntent {
  const it = coverAlbumIntent('DeleteClick');
  it.albumId = albumId;
  return it;
}

export function coverAlbumIntentSaveName(name: string): CoverAlbumIntent {
  const it = coverAlbumIntent('SaveName');
  it.name = name;
  return it;
}

export function coverAlbumIntentConfirmDelete(): CoverAlbumIntent {
  return coverAlbumIntent('ConfirmDelete');
}

export function coverAlbumIntentAddImagesClick(albumId: string, isDark: boolean): CoverAlbumIntent {
  const it = coverAlbumIntent('AddImagesClick');
  it.albumId = albumId;
  it.isDark = isDark;
  return it;
}

export function coverAlbumIntentImagesSelected(
  albumId: string, isDark: boolean, uriStrings: string[]): CoverAlbumIntent {
  const it = coverAlbumIntent('ImagesSelected');
  it.albumId = albumId;
  it.isDark = isDark;
  it.uriStrings = uriStrings;
  return it;
}

export function coverAlbumIntentRemoveImage(
  albumId: string, isDark: boolean, imageId: string): CoverAlbumIntent {
  const it = coverAlbumIntent('RemoveImage');
  it.albumId = albumId;
  it.isDark = isDark;
  it.imageId = imageId;
  return it;
}

export function coverAlbumIntentDismissEditor(): CoverAlbumIntent {
  return coverAlbumIntent('DismissEditor');
}

export function coverAlbumIntentDismissDialog(): CoverAlbumIntent {
  return coverAlbumIntent('DismissDialog');
}

/** 上游 `CoverAlbumEffect`（2 支）。 */
export type CoverAlbumEffectKind = 'SelectImages' | 'ShowMessage';

export interface CoverAlbumEffect {
  kind: CoverAlbumEffectKind;
  albumId: string;
  isDark: boolean;
  message: string;
}

export function coverAlbumEffectSelectImages(albumId: string, isDark: boolean): CoverAlbumEffect {
  return { kind: 'SelectImages', albumId: albumId, isDark: isDark, message: '' };
}

export function coverAlbumEffectShowMessage(message: string): CoverAlbumEffect {
  return { kind: 'ShowMessage', albumId: '', isDark: false, message: message };
}
