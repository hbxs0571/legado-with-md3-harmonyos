/**
 * `BookshelfSettingsGateway` 的实现，逐项对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookshelfSettingsRepository.kt`。
 *
 * 上游形态：
 * - `currentSettings` = `AppConfigStore.preferences.toBookshelfSettings()`（同步读内存快照）
 * - `settings` = `preferencesFlow.map(::toBookshelfSettings).distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应：
 * - `data/BookshelfLayoutRepository` 就是「每个字段单独一个 key」的存储，键名与 Android PreferKey 一致，
 *   `get()` 是同步读缓存、`load(context)` 从 preferences 全量读、`save(context, settings)` 全量写。
 * - 因此 `currentSettings` 直接转 `get()`；`settings` 走一次 `load`；`update` 是
 *   「load → current → transform → save」，语义与上游 `atomicUpdate` 的读改写等价
 *   （本地 `save` 内部有 `saveQueue` 串行化，不会并发互相覆盖）。
 *
 * 三处字段口径差异（必须逐项映射，不能按同名直转）：
 * 1. 上游 `shouldShowExpandButton` ↔ 本地 `showBookshelfTabMenu`（同一个 `PreferKey.shouldShowExpandButton` 键，
 *    本地改了个更贴合界面的名字）。
 * 2. 上游 `saveTabPosition: Long` ↔ 本地 `saveTabPosition: string`
 *    （上游存 Long，本地 preferences 只有 string 可用；空串表示「没存过」，转成 `-1` 即 `BookGroup.IdAll`）。
 * 3. 本地多三个字段：`customTagColorsJson` / `enableCustomTagColors`（本地自定义标签配色扩展）、
 *    以及 `showBookIntro` 之外的本地扩展——这些在映射回本地时**保留原值**，不能被领域侧的可选字段冲掉。
 */
import { common } from '@kit.AbilityKit';
import { BookshelfSettings } from '../../domain/model/settings/BookshelfSettings';
import { BookshelfSettingsGateway } from '../../domain/gateway/BookshelfSettingsGateway';
import { BookshelfLayoutSettings } from '../../model/BookshelfLayout';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

/** 上游 `BookGroup.IdAll = -1L`：表示「记住全部分组页签」。 */
const BOOK_GROUP_ID_ALL: number = -1;

/** 把上游的 Long 分组 id 转成本地存的字符串；`undefined`/非法值统一落 `-1`。 */
function groupIdToStorage(value: number | undefined): string {
  if (value === undefined || !Number.isFinite(value)) {
    return `${BOOK_GROUP_ID_ALL}`;
  }
  return `${Math.trunc(value)}`;
}

/** 把本地存的字符串转回上游 Long；空串或解析失败落 `-1`。 */
function storageToGroupId(value: string): number {
  if (value.length === 0) {
    return BOOK_GROUP_ID_ALL;
  }
  const parsed: number = Number.parseInt(value, 10);
  return Number.isFinite(parsed) ? parsed : BOOK_GROUP_ID_ALL;
}

/** 领域侧字段全是可选，取不到就用本地当前值兜底——这样「没被 transform 改到的字段」保持原样。 */
function numberOr(value: number | undefined, fallback: number): number {
  return value === undefined ? fallback : value;
}

function booleanOr(value: boolean | undefined, fallback: boolean): boolean {
  return value === undefined ? fallback : value;
}

export class BookshelfSettingsGatewayImpl implements BookshelfSettingsGateway {
  /** 上游 `currentSettings` 同步读内存快照。 */
  get currentSettings(): BookshelfSettings {
    return this.toDomain(appContainer().bookshelfLayout.get());
  }

  /** 上游 `settings` 是 Flow，本地一次性读全量。 */
  get settings(): Promise<BookshelfSettings> {
    return this.loadSettings();
  }

  /**
   * 上游 `atomicUpdate`：读 → transform → 只写被改动的键。
   * 本地 `save` 是全量写，但因为映射是双向完整的（51 ↔ 53 全部覆盖），
   * 结果与「只写改动键」等价；并发由仓储内部的 `saveQueue` 串行化。
   */
  async update(transform: (value: BookshelfSettings) => BookshelfSettings): Promise<void> {
    const context: common.Context = appContext();
    const repository = appContainer().bookshelfLayout;
    await repository.load(context);
    const before: BookshelfLayoutSettings = repository.get();
    const next: BookshelfSettings = transform(this.toDomain(before));
    await repository.save(context, this.toLocal(next, before));
  }

  private async loadSettings(): Promise<BookshelfSettings> {
    const repository = appContainer().bookshelfLayout;
    await repository.load(appContext());
    return this.toDomain(repository.get());
  }

  /** 本地 → 领域。领域字段全可选，这里全部填上，调用方不必再判空。 */
  private toDomain(local: BookshelfLayoutSettings): BookshelfSettings {
    return {
      bookGroupStyle: local.bookGroupStyle,
      hideEmptyGroups: local.hideEmptyGroups,
      bookshelfSort: local.bookshelfSort,
      bookshelfSortOrder: local.bookshelfSortOrder,
      showUnread: local.showUnread,
      showUnreadNew: local.showUnreadNew,
      showTip: local.showTip,
      showBookCount: local.showBookCount,
      showLastUpdateTime: local.showLastUpdateTime,
      showBookIntro: local.showBookIntro,
      bookshelfShowIntro: local.bookshelfShowIntro,
      bookshelfShowTag: local.bookshelfShowTag,
      bookshelfShowCustomTags: local.bookshelfShowCustomTags,
      bookshelfShowSourceTags: local.bookshelfShowSourceTags,
      bookshelfShowWordCount: local.bookshelfShowWordCount,
      bookshelfShowLatestChapter: local.bookshelfShowLatestChapter,
      bookshelfIntroMaxLines: local.bookshelfIntroMaxLines,
      showWaitUpCount: local.showWaitUpCount,
      showBookshelfFastScroller: local.showBookshelfFastScroller,
      shouldShowExpandButton: local.showBookshelfTabMenu,
      bookshelfRefreshingLimit: local.bookshelfRefreshingLimit,
      bookshelfLayoutModePortrait: local.bookshelfLayoutModePortrait,
      bookshelfLayoutGridPortrait: local.bookshelfLayoutGridPortrait,
      bookshelfLayoutModeLandscape: local.bookshelfLayoutModeLandscape,
      bookshelfLayoutGridLandscape: local.bookshelfLayoutGridLandscape,
      bookshelfLayoutListPortrait: local.bookshelfLayoutListPortrait,
      bookshelfLayoutListLandscape: local.bookshelfLayoutListLandscape,
      bookshelfFolderLayoutModePortrait: local.bookshelfFolderLayoutModePortrait,
      bookshelfFolderLayoutGridPortrait: local.bookshelfFolderLayoutGridPortrait,
      bookshelfFolderLayoutModeLandscape: local.bookshelfFolderLayoutModeLandscape,
      bookshelfFolderLayoutGridLandscape: local.bookshelfFolderLayoutGridLandscape,
      bookshelfFolderLayoutListPortrait: local.bookshelfFolderLayoutListPortrait,
      bookshelfFolderLayoutListLandscape: local.bookshelfFolderLayoutListLandscape,
      bookshelfGridLayout: local.bookshelfGridLayout,
      bookshelfLayoutCompact: local.bookshelfLayoutCompact,
      bookshelfListCoverCenter: local.bookshelfListCoverCenter,
      bookshelfListIntroBelowContent: local.bookshelfListIntroBelowContent,
      bookshelfShowDivider: local.bookshelfShowDivider,
      bookshelfTitleSmallFont: local.bookshelfTitleSmallFont,
      bookshelfTitleCenter: local.bookshelfTitleCenter,
      bookshelfTitleMaxLines: local.bookshelfTitleMaxLines,
      bookshelfCoverShadow: local.bookshelfCoverShadow,
      bookshelfCardColor: local.bookshelfCardColor,
      bookshelfCardColorDark: local.bookshelfCardColorDark,
      bookshelfGroupListStyle: local.bookshelfGroupListStyle,
      bookshelfGroupCoverCount: local.bookshelfGroupCoverCount,
      bookshelfListCoverWidth: local.bookshelfListCoverWidth,
      bookshelfGridCoverWidth: local.bookshelfGridCoverWidth,
      bookshelfSearchActionDirectToSearch: local.bookshelfSearchActionDirectToSearch,
      autoRefreshBook: local.autoRefreshBook,
      saveTabPosition: storageToGroupId(local.saveTabPosition)
    };
  }

  /**
   * 领域 → 本地。`fallback` 是写之前读到的本地快照，用来保住领域侧没有的本地扩展字段
   * （`customTagColorsJson` / `enableCustomTagColors`）。
   */
  private toLocal(domain: BookshelfSettings, fallback: BookshelfLayoutSettings): BookshelfLayoutSettings {
    return {
      bookGroupStyle: numberOr(domain.bookGroupStyle, fallback.bookGroupStyle),
      hideEmptyGroups: booleanOr(domain.hideEmptyGroups, fallback.hideEmptyGroups),
      bookshelfSort: numberOr(domain.bookshelfSort, fallback.bookshelfSort),
      bookshelfSortOrder: numberOr(domain.bookshelfSortOrder, fallback.bookshelfSortOrder),
      showUnread: booleanOr(domain.showUnread, fallback.showUnread),
      showUnreadNew: booleanOr(domain.showUnreadNew, fallback.showUnreadNew),
      showTip: booleanOr(domain.showTip, fallback.showTip),
      showBookCount: booleanOr(domain.showBookCount, fallback.showBookCount),
      showLastUpdateTime: booleanOr(domain.showLastUpdateTime, fallback.showLastUpdateTime),
      showBookIntro: booleanOr(domain.showBookIntro, fallback.showBookIntro),
      bookshelfShowIntro: booleanOr(domain.bookshelfShowIntro, fallback.bookshelfShowIntro),
      bookshelfShowTag: booleanOr(domain.bookshelfShowTag, fallback.bookshelfShowTag),
      bookshelfShowCustomTags: booleanOr(domain.bookshelfShowCustomTags, fallback.bookshelfShowCustomTags),
      bookshelfShowSourceTags: booleanOr(domain.bookshelfShowSourceTags, fallback.bookshelfShowSourceTags),
      bookshelfShowWordCount: booleanOr(domain.bookshelfShowWordCount, fallback.bookshelfShowWordCount),
      bookshelfShowLatestChapter: booleanOr(domain.bookshelfShowLatestChapter, fallback.bookshelfShowLatestChapter),
      bookshelfIntroMaxLines: numberOr(domain.bookshelfIntroMaxLines, fallback.bookshelfIntroMaxLines),
      showWaitUpCount: booleanOr(domain.showWaitUpCount, fallback.showWaitUpCount),
      showBookshelfFastScroller: booleanOr(domain.showBookshelfFastScroller, fallback.showBookshelfFastScroller),
      showBookshelfTabMenu: booleanOr(domain.shouldShowExpandButton, fallback.showBookshelfTabMenu),
      bookshelfRefreshingLimit: numberOr(domain.bookshelfRefreshingLimit, fallback.bookshelfRefreshingLimit),
      bookshelfLayoutModePortrait: numberOr(domain.bookshelfLayoutModePortrait, fallback.bookshelfLayoutModePortrait),
      bookshelfLayoutGridPortrait: numberOr(domain.bookshelfLayoutGridPortrait, fallback.bookshelfLayoutGridPortrait),
      bookshelfLayoutModeLandscape: numberOr(domain.bookshelfLayoutModeLandscape, fallback.bookshelfLayoutModeLandscape),
      bookshelfLayoutGridLandscape: numberOr(domain.bookshelfLayoutGridLandscape, fallback.bookshelfLayoutGridLandscape),
      bookshelfLayoutListPortrait: numberOr(domain.bookshelfLayoutListPortrait, fallback.bookshelfLayoutListPortrait),
      bookshelfLayoutListLandscape: numberOr(domain.bookshelfLayoutListLandscape, fallback.bookshelfLayoutListLandscape),
      bookshelfFolderLayoutModePortrait: numberOr(domain.bookshelfFolderLayoutModePortrait,
        fallback.bookshelfFolderLayoutModePortrait),
      bookshelfFolderLayoutGridPortrait: numberOr(domain.bookshelfFolderLayoutGridPortrait,
        fallback.bookshelfFolderLayoutGridPortrait),
      bookshelfFolderLayoutModeLandscape: numberOr(domain.bookshelfFolderLayoutModeLandscape,
        fallback.bookshelfFolderLayoutModeLandscape),
      bookshelfFolderLayoutGridLandscape: numberOr(domain.bookshelfFolderLayoutGridLandscape,
        fallback.bookshelfFolderLayoutGridLandscape),
      bookshelfFolderLayoutListPortrait: numberOr(domain.bookshelfFolderLayoutListPortrait,
        fallback.bookshelfFolderLayoutListPortrait),
      bookshelfFolderLayoutListLandscape: numberOr(domain.bookshelfFolderLayoutListLandscape,
        fallback.bookshelfFolderLayoutListLandscape),
      bookshelfGridLayout: numberOr(domain.bookshelfGridLayout, fallback.bookshelfGridLayout),
      bookshelfLayoutCompact: booleanOr(domain.bookshelfLayoutCompact, fallback.bookshelfLayoutCompact),
      bookshelfListCoverCenter: booleanOr(domain.bookshelfListCoverCenter, fallback.bookshelfListCoverCenter),
      bookshelfListIntroBelowContent: booleanOr(domain.bookshelfListIntroBelowContent,
        fallback.bookshelfListIntroBelowContent),
      bookshelfShowDivider: booleanOr(domain.bookshelfShowDivider, fallback.bookshelfShowDivider),
      bookshelfTitleSmallFont: booleanOr(domain.bookshelfTitleSmallFont, fallback.bookshelfTitleSmallFont),
      bookshelfTitleCenter: booleanOr(domain.bookshelfTitleCenter, fallback.bookshelfTitleCenter),
      bookshelfTitleMaxLines: numberOr(domain.bookshelfTitleMaxLines, fallback.bookshelfTitleMaxLines),
      bookshelfCoverShadow: booleanOr(domain.bookshelfCoverShadow, fallback.bookshelfCoverShadow),
      bookshelfCardColor: numberOr(domain.bookshelfCardColor, fallback.bookshelfCardColor),
      bookshelfCardColorDark: numberOr(domain.bookshelfCardColorDark, fallback.bookshelfCardColorDark),
      bookshelfGroupListStyle: numberOr(domain.bookshelfGroupListStyle, fallback.bookshelfGroupListStyle),
      bookshelfGroupCoverCount: numberOr(domain.bookshelfGroupCoverCount, fallback.bookshelfGroupCoverCount),
      bookshelfListCoverWidth: numberOr(domain.bookshelfListCoverWidth, fallback.bookshelfListCoverWidth),
      bookshelfGridCoverWidth: numberOr(domain.bookshelfGridCoverWidth, fallback.bookshelfGridCoverWidth),
      bookshelfSearchActionDirectToSearch: booleanOr(domain.bookshelfSearchActionDirectToSearch,
        fallback.bookshelfSearchActionDirectToSearch),
      autoRefreshBook: booleanOr(domain.autoRefreshBook, fallback.autoRefreshBook),
      saveTabPosition: groupIdToStorage(domain.saveTabPosition),
      // 以下三个是本地扩展，领域侧没有对应字段，原样保留。
      customTagColorsJson: fallback.customTagColorsJson,
      enableCustomTagColors: fallback.enableCustomTagColors
    };
  }
}
