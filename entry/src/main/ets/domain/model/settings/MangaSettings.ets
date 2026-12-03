/**
 * 由上游 `MangaSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface MangaSettings {
  showMangaUi?: boolean;
  disableMangaScale?: boolean;
  disableMangaScrollAnimation?: boolean;
  disableMangaCrossFade?: boolean;
  scrollMode?: number;
  preDownloadNum?: number;
  chapterPrefetchCount?: number;
  autoOfflineCache?: boolean;
  autoPageSpeed?: number;
  footerConfig?: string;
  disableClickScroll?: boolean;
  longClick?: boolean;
  background?: number;
  autoBackground?: boolean;
  pageScaleType?: number;
  zoomStartPosition?: number;
  widePageMode?: number;
  doublePageMode?: number;
  doublePageCoverSingle?: boolean;
  doublePageInvert?: boolean;
  doublePageShift?: boolean;
  colorFilter?: string;
  hideTitle?: boolean;
  enableEInk?: boolean;
  eInkThreshold?: number;
  enableGray?: boolean;
  webtoonSidePaddingDp?: number;
  volumeKeyPage?: boolean;
  reverseVolumeKeyPage?: boolean;
  menuTopBarLiquidGlass?: boolean;
  menuBottomBarLiquidGlass?: boolean;
  menuBottomBarFloating?: boolean;
  menuBottomBarBlur?: boolean;
  menuTopBarCompact?: boolean;
  menuColorSource?: number;
  menuSeedColor?: number;
  menuPaletteStyle?: string;
  clickActionTL?: number;
  clickActionTC?: number;
  clickActionTR?: number;
  clickActionML?: number;
  clickActionMC?: number;
  clickActionMR?: number;
  clickActionBL?: number;
  clickActionBC?: number;
  clickActionBR?: number;
}
