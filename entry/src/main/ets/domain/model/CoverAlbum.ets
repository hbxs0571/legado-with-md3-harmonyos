/**
 * 由上游 `CoverAlbum.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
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
  openStream: () -> InputStream,;
}
