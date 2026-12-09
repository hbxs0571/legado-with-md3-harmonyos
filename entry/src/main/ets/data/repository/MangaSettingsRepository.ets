import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { MangaSettings } from '../../domain/model/settings/MangaSettings';

/**
 * 漫画设置（对应上游 `data/repository/MangaSettingsRepository.kt` 的
 * `MangaSettingsRepository` 与同文件 `toMangaSettings` / `toPrefMap`，共 46 项）。
 *
 * 键名逐条照抄上游 `PreferKey`（`constant/PreferKey.kt`）；默认值逐条照抄
 * `toMangaSettings()` 里的 `?:` 兜底。注意 `chapterPrefetchCount` 默认 0
 * （上游注释：预取会排入离线缓存下载器，必须显式开启）。
 */

const KEY_SHOW_MANGA_UI: string = 'showMangaUi';
const KEY_DISABLE_MANGA_SCALE: string = 'disableMangaScale';
const KEY_DISABLE_MANGA_SCROLL_ANIMATION: string = 'disableMangaScrollAnimation';
const KEY_DISABLE_MANGA_CROSS_FADE: string = 'disableMangaCrossFade';
const KEY_MANGA_SCROLL_MODE: string = 'mangaScrollMode';
const KEY_MANGA_PRE_DOWNLOAD_NUM: string = 'mangaPreDownloadNum';
const KEY_MANGA_CHAPTER_PREFETCH_COUNT: string = 'mangaChapterPrefetchCount';
const KEY_MANGA_AUTO_OFFLINE_CACHE: string = 'mangaAutoOfflineCache';
const KEY_MANGA_AUTO_PAGE_SPEED: string = 'mangaAutoPageSpeed';
const KEY_MANGA_FOOTER_CONFIG: string = 'mangaFooterConfig';
const KEY_DISABLE_CLICK_SCROLL: string = 'disableClickScroll';
const KEY_MANGA_LONG_CLICK: string = 'mangaLongClick';
const KEY_MANGA_BACKGROUND: string = 'mangaBackground';
const KEY_MANGA_AUTO_BACKGROUND: string = 'mangaAutoBackground';
const KEY_MANGA_PAGE_SCALE_TYPE: string = 'mangaPageScaleType';
const KEY_MANGA_ZOOM_START_POSITION: string = 'mangaZoomStartPosition';
const KEY_MANGA_WIDE_PAGE_MODE: string = 'mangaWidePageMode';
const KEY_MANGA_DOUBLE_PAGE_MODE: string = 'mangaDoublePageMode';
const KEY_MANGA_DOUBLE_PAGE_COVER_SINGLE: string = 'mangaDoublePageCoverSingle';
const KEY_MANGA_DOUBLE_PAGE_INVERT: string = 'mangaDoublePageInvert';
const KEY_MANGA_DOUBLE_PAGE_SHIFT: string = 'mangaDoublePageShift';
const KEY_MANGA_COLOR_FILTER: string = 'mangaColorFilter';
const KEY_HIDE_MANGA_TITLE: string = 'hideMangaTitle';
const KEY_ENABLE_MANGA_E_INK: string = 'enableMangaEInk';
const KEY_MANGA_E_INK_THRESHOLD: string = 'mangaEInkThreshold';
const KEY_ENABLE_MANGA_GRAY: string = 'enableMangaGray';
const KEY_WEBTOON_SIDE_PADDING_DP: string = 'webtoonSidePaddingDp';
const KEY_MANGA_VOLUME_KEY_PAGE: string = 'mangaVolumeKeyPage';
const KEY_REVERSE_VOLUME_KEY_PAGE: string = 'reverseVolumeKeyPage';
const KEY_MANGA_MENU_TOP_BAR_LIQUID_GLASS: string = 'mangaMenuTopBarLiquidGlass';
const KEY_MANGA_MENU_BOTTOM_BAR_LIQUID_GLASS: string = 'mangaMenuBottomBarLiquidGlass';
const KEY_MANGA_MENU_BOTTOM_BAR_FLOATING: string = 'mangaMenuBottomBarFloating';
const KEY_MANGA_MENU_BOTTOM_BAR_BLUR: string = 'mangaMenuBottomBarBlur';
const KEY_MANGA_MENU_TOP_BAR_COMPACT: string = 'mangaMenuTopBarCompact';
const KEY_MANGA_MENU_COLOR_SOURCE: string = 'mangaMenuColorSource';
const KEY_MANGA_MENU_SEED_COLOR: string = 'mangaMenuSeedColor';
const KEY_MANGA_MENU_PALETTE_STYLE: string = 'mangaMenuPaletteStyle';
const KEY_CLICK_ACTION_TL: string = 'mangaClickActionTopLeft';
const KEY_CLICK_ACTION_TC: string = 'mangaClickActionTopCenter';
const KEY_CLICK_ACTION_TR: string = 'mangaClickActionTopRight';
const KEY_CLICK_ACTION_ML: string = 'mangaClickActionMiddleLeft';
const KEY_CLICK_ACTION_MC: string = 'mangaClickActionMiddleCenter';
const KEY_CLICK_ACTION_MR: string = 'mangaClickActionMiddleRight';
const KEY_CLICK_ACTION_BL: string = 'mangaClickActionBottomLeft';
const KEY_CLICK_ACTION_BC: string = 'mangaClickActionBottomCenter';
const KEY_CLICK_ACTION_BR: string = 'mangaClickActionBottomRight';

/** 上游 `MangaSettings` 的默认值（逐条照抄 `toMangaSettings()` 的 `?:` 兜底）。 */
export function defaultMangaSettings(): MangaSettings {
  return {
    showMangaUi: true,
    disableMangaScale: true,
    disableMangaScrollAnimation: false,
    disableMangaCrossFade: false,
    scrollMode: 4,
    preDownloadNum: 10,
    // 上游注释：预取会排入离线缓存下载器，必须显式开启，所以默认 0。
    chapterPrefetchCount: 0,
    autoOfflineCache: false,
    autoPageSpeed: 3,
    footerConfig: '',
    disableClickScroll: false,
    longClick: true,
    background: 0xFF000000,
    autoBackground: false,
    pageScaleType: 0,
    zoomStartPosition: 0,
    widePageMode: 0,
    doublePageMode: 0,
    doublePageCoverSingle: true,
    doublePageInvert: false,
    doublePageShift: false,
    colorFilter: '',
    hideTitle: false,
    enableEInk: false,
    eInkThreshold: 150,
    enableGray: false,
    webtoonSidePaddingDp: 0,
    volumeKeyPage: false,
    reverseVolumeKeyPage: false,
    menuTopBarLiquidGlass: false,
    menuBottomBarLiquidGlass: false,
    menuBottomBarFloating: true,
    menuBottomBarBlur: false,
    menuTopBarCompact: false,
    menuColorSource: 0,
    menuSeedColor: 0xFF6750A4,
    menuPaletteStyle: 'tonalSpot',
    clickActionTL: -1,
    clickActionTC: -1,
    clickActionTR: 1,
    clickActionML: 2,
    clickActionMC: 0,
    clickActionMR: 1,
    clickActionBL: 2,
    clickActionBC: 1,
    clickActionBR: 1
  };
}

/** 上游 `Preferences.toMangaSettings()` 的等价物。 */
export function mangaSettingsFromValues(values: Map<string, SettingsValue>): MangaSettings {
  const d = defaultMangaSettings();
  return {
    showMangaUi: AppSettingsStore.readBoolean(values, KEY_SHOW_MANGA_UI, d.showMangaUi as boolean),
    disableMangaScale: AppSettingsStore.readBoolean(
      values, KEY_DISABLE_MANGA_SCALE, d.disableMangaScale as boolean),
    disableMangaScrollAnimation: AppSettingsStore.readBoolean(
      values, KEY_DISABLE_MANGA_SCROLL_ANIMATION, d.disableMangaScrollAnimation as boolean),
    disableMangaCrossFade: AppSettingsStore.readBoolean(
      values, KEY_DISABLE_MANGA_CROSS_FADE, d.disableMangaCrossFade as boolean),
    scrollMode: AppSettingsStore.readInt(values, KEY_MANGA_SCROLL_MODE, d.scrollMode as number),
    preDownloadNum: AppSettingsStore.readInt(values, KEY_MANGA_PRE_DOWNLOAD_NUM, d.preDownloadNum as number),
    chapterPrefetchCount: AppSettingsStore.readInt(
      values, KEY_MANGA_CHAPTER_PREFETCH_COUNT, d.chapterPrefetchCount as number),
    autoOfflineCache: AppSettingsStore.readBoolean(
      values, KEY_MANGA_AUTO_OFFLINE_CACHE, d.autoOfflineCache as boolean),
    autoPageSpeed: AppSettingsStore.readInt(values, KEY_MANGA_AUTO_PAGE_SPEED, d.autoPageSpeed as number),
    footerConfig: AppSettingsStore.readString(values, KEY_MANGA_FOOTER_CONFIG, d.footerConfig as string),
    disableClickScroll: AppSettingsStore.readBoolean(
      values, KEY_DISABLE_CLICK_SCROLL, d.disableClickScroll as boolean),
    longClick: AppSettingsStore.readBoolean(values, KEY_MANGA_LONG_CLICK, d.longClick as boolean),
    background: AppSettingsStore.readInt(values, KEY_MANGA_BACKGROUND, d.background as number),
    autoBackground: AppSettingsStore.readBoolean(
      values, KEY_MANGA_AUTO_BACKGROUND, d.autoBackground as boolean),
    pageScaleType: AppSettingsStore.readInt(values, KEY_MANGA_PAGE_SCALE_TYPE, d.pageScaleType as number),
    zoomStartPosition: AppSettingsStore.readInt(
      values, KEY_MANGA_ZOOM_START_POSITION, d.zoomStartPosition as number),
    widePageMode: AppSettingsStore.readInt(values, KEY_MANGA_WIDE_PAGE_MODE, d.widePageMode as number),
    doublePageMode: AppSettingsStore.readInt(values, KEY_MANGA_DOUBLE_PAGE_MODE, d.doublePageMode as number),
    doublePageCoverSingle: AppSettingsStore.readBoolean(
      values, KEY_MANGA_DOUBLE_PAGE_COVER_SINGLE, d.doublePageCoverSingle as boolean),
    doublePageInvert: AppSettingsStore.readBoolean(
      values, KEY_MANGA_DOUBLE_PAGE_INVERT, d.doublePageInvert as boolean),
    doublePageShift: AppSettingsStore.readBoolean(
      values, KEY_MANGA_DOUBLE_PAGE_SHIFT, d.doublePageShift as boolean),
    colorFilter: AppSettingsStore.readString(values, KEY_MANGA_COLOR_FILTER, d.colorFilter as string),
    hideTitle: AppSettingsStore.readBoolean(values, KEY_HIDE_MANGA_TITLE, d.hideTitle as boolean),
    enableEInk: AppSettingsStore.readBoolean(values, KEY_ENABLE_MANGA_E_INK, d.enableEInk as boolean),
    eInkThreshold: AppSettingsStore.readInt(values, KEY_MANGA_E_INK_THRESHOLD, d.eInkThreshold as number),
    enableGray: AppSettingsStore.readBoolean(values, KEY_ENABLE_MANGA_GRAY, d.enableGray as boolean),
    webtoonSidePaddingDp: AppSettingsStore.readInt(
      values, KEY_WEBTOON_SIDE_PADDING_DP, d.webtoonSidePaddingDp as number),
    volumeKeyPage: AppSettingsStore.readBoolean(values, KEY_MANGA_VOLUME_KEY_PAGE, d.volumeKeyPage as boolean),
    reverseVolumeKeyPage: AppSettingsStore.readBoolean(
      values, KEY_REVERSE_VOLUME_KEY_PAGE, d.reverseVolumeKeyPage as boolean),
    menuTopBarLiquidGlass: AppSettingsStore.readBoolean(
      values, KEY_MANGA_MENU_TOP_BAR_LIQUID_GLASS, d.menuTopBarLiquidGlass as boolean),
    menuBottomBarLiquidGlass: AppSettingsStore.readBoolean(
      values, KEY_MANGA_MENU_BOTTOM_BAR_LIQUID_GLASS, d.menuBottomBarLiquidGlass as boolean),
    menuBottomBarFloating: AppSettingsStore.readBoolean(
      values, KEY_MANGA_MENU_BOTTOM_BAR_FLOATING, d.menuBottomBarFloating as boolean),
    menuBottomBarBlur: AppSettingsStore.readBoolean(
      values, KEY_MANGA_MENU_BOTTOM_BAR_BLUR, d.menuBottomBarBlur as boolean),
    menuTopBarCompact: AppSettingsStore.readBoolean(
      values, KEY_MANGA_MENU_TOP_BAR_COMPACT, d.menuTopBarCompact as boolean),
    menuColorSource: AppSettingsStore.readInt(
      values, KEY_MANGA_MENU_COLOR_SOURCE, d.menuColorSource as number),
    menuSeedColor: AppSettingsStore.readInt(values, KEY_MANGA_MENU_SEED_COLOR, d.menuSeedColor as number),
    menuPaletteStyle: AppSettingsStore.readString(
      values, KEY_MANGA_MENU_PALETTE_STYLE, d.menuPaletteStyle as string),
    clickActionTL: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_TL, d.clickActionTL as number),
    clickActionTC: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_TC, d.clickActionTC as number),
    clickActionTR: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_TR, d.clickActionTR as number),
    clickActionML: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_ML, d.clickActionML as number),
    clickActionMC: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_MC, d.clickActionMC as number),
    clickActionMR: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_MR, d.clickActionMR as number),
    clickActionBL: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_BL, d.clickActionBL as number),
    clickActionBC: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_BC, d.clickActionBC as number),
    clickActionBR: AppSettingsStore.readInt(values, KEY_CLICK_ACTION_BR, d.clickActionBR as number)
  };
}

/** 上游 `MangaSettings.toPrefMap()` 的等价物。 */
export function mangaSettingsToValues(settings: MangaSettings): Map<string, SettingsValue> {
  const d = defaultMangaSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  values.set(KEY_SHOW_MANGA_UI, settings.showMangaUi ?? (d.showMangaUi as boolean));
  values.set(KEY_DISABLE_MANGA_SCALE, settings.disableMangaScale ?? (d.disableMangaScale as boolean));
  values.set(KEY_DISABLE_MANGA_SCROLL_ANIMATION,
    settings.disableMangaScrollAnimation ?? (d.disableMangaScrollAnimation as boolean));
  values.set(KEY_DISABLE_MANGA_CROSS_FADE,
    settings.disableMangaCrossFade ?? (d.disableMangaCrossFade as boolean));
  values.set(KEY_MANGA_SCROLL_MODE, settings.scrollMode ?? (d.scrollMode as number));
  values.set(KEY_MANGA_PRE_DOWNLOAD_NUM, settings.preDownloadNum ?? (d.preDownloadNum as number));
  values.set(KEY_MANGA_CHAPTER_PREFETCH_COUNT,
    settings.chapterPrefetchCount ?? (d.chapterPrefetchCount as number));
  values.set(KEY_MANGA_AUTO_OFFLINE_CACHE, settings.autoOfflineCache ?? (d.autoOfflineCache as boolean));
  values.set(KEY_MANGA_AUTO_PAGE_SPEED, settings.autoPageSpeed ?? (d.autoPageSpeed as number));
  values.set(KEY_MANGA_FOOTER_CONFIG, settings.footerConfig ?? (d.footerConfig as string));
  values.set(KEY_DISABLE_CLICK_SCROLL, settings.disableClickScroll ?? (d.disableClickScroll as boolean));
  values.set(KEY_MANGA_LONG_CLICK, settings.longClick ?? (d.longClick as boolean));
  values.set(KEY_MANGA_BACKGROUND, settings.background ?? (d.background as number));
  values.set(KEY_MANGA_AUTO_BACKGROUND, settings.autoBackground ?? (d.autoBackground as boolean));
  values.set(KEY_MANGA_PAGE_SCALE_TYPE, settings.pageScaleType ?? (d.pageScaleType as number));
  values.set(KEY_MANGA_ZOOM_START_POSITION, settings.zoomStartPosition ?? (d.zoomStartPosition as number));
  values.set(KEY_MANGA_WIDE_PAGE_MODE, settings.widePageMode ?? (d.widePageMode as number));
  values.set(KEY_MANGA_DOUBLE_PAGE_MODE, settings.doublePageMode ?? (d.doublePageMode as number));
  values.set(KEY_MANGA_DOUBLE_PAGE_COVER_SINGLE,
    settings.doublePageCoverSingle ?? (d.doublePageCoverSingle as boolean));
  values.set(KEY_MANGA_DOUBLE_PAGE_INVERT, settings.doublePageInvert ?? (d.doublePageInvert as boolean));
  values.set(KEY_MANGA_DOUBLE_PAGE_SHIFT, settings.doublePageShift ?? (d.doublePageShift as boolean));
  values.set(KEY_MANGA_COLOR_FILTER, settings.colorFilter ?? (d.colorFilter as string));
  values.set(KEY_HIDE_MANGA_TITLE, settings.hideTitle ?? (d.hideTitle as boolean));
  values.set(KEY_ENABLE_MANGA_E_INK, settings.enableEInk ?? (d.enableEInk as boolean));
  values.set(KEY_MANGA_E_INK_THRESHOLD, settings.eInkThreshold ?? (d.eInkThreshold as number));
  values.set(KEY_ENABLE_MANGA_GRAY, settings.enableGray ?? (d.enableGray as boolean));
  values.set(KEY_WEBTOON_SIDE_PADDING_DP, settings.webtoonSidePaddingDp ?? (d.webtoonSidePaddingDp as number));
  values.set(KEY_MANGA_VOLUME_KEY_PAGE, settings.volumeKeyPage ?? (d.volumeKeyPage as boolean));
  values.set(KEY_REVERSE_VOLUME_KEY_PAGE, settings.reverseVolumeKeyPage ?? (d.reverseVolumeKeyPage as boolean));
  values.set(KEY_MANGA_MENU_TOP_BAR_LIQUID_GLASS,
    settings.menuTopBarLiquidGlass ?? (d.menuTopBarLiquidGlass as boolean));
  values.set(KEY_MANGA_MENU_BOTTOM_BAR_LIQUID_GLASS,
    settings.menuBottomBarLiquidGlass ?? (d.menuBottomBarLiquidGlass as boolean));
  values.set(KEY_MANGA_MENU_BOTTOM_BAR_FLOATING,
    settings.menuBottomBarFloating ?? (d.menuBottomBarFloating as boolean));
  values.set(KEY_MANGA_MENU_BOTTOM_BAR_BLUR, settings.menuBottomBarBlur ?? (d.menuBottomBarBlur as boolean));
  values.set(KEY_MANGA_MENU_TOP_BAR_COMPACT, settings.menuTopBarCompact ?? (d.menuTopBarCompact as boolean));
  values.set(KEY_MANGA_MENU_COLOR_SOURCE, settings.menuColorSource ?? (d.menuColorSource as number));
  values.set(KEY_MANGA_MENU_SEED_COLOR, settings.menuSeedColor ?? (d.menuSeedColor as number));
  values.set(KEY_MANGA_MENU_PALETTE_STYLE, settings.menuPaletteStyle ?? (d.menuPaletteStyle as string));
  values.set(KEY_CLICK_ACTION_TL, settings.clickActionTL ?? (d.clickActionTL as number));
  values.set(KEY_CLICK_ACTION_TC, settings.clickActionTC ?? (d.clickActionTC as number));
  values.set(KEY_CLICK_ACTION_TR, settings.clickActionTR ?? (d.clickActionTR as number));
  values.set(KEY_CLICK_ACTION_ML, settings.clickActionML ?? (d.clickActionML as number));
  values.set(KEY_CLICK_ACTION_MC, settings.clickActionMC ?? (d.clickActionMC as number));
  values.set(KEY_CLICK_ACTION_MR, settings.clickActionMR ?? (d.clickActionMR as number));
  values.set(KEY_CLICK_ACTION_BL, settings.clickActionBL ?? (d.clickActionBL as number));
  values.set(KEY_CLICK_ACTION_BC, settings.clickActionBC ?? (d.clickActionBC as number));
  values.set(KEY_CLICK_ACTION_BR, settings.clickActionBR ?? (d.clickActionBR as number));
  return values;
}

export class MangaSettingsRepository {
  current(): MangaSettings {
    return mangaSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<MangaSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  async update(
    context: Context,
    transform: (value: MangaSettings) => MangaSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = mangaSettingsFromValues(values);
      return mangaSettingsToValues(transform(current));
    });
  }
}
