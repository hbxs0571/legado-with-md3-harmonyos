/**
 * 由上游 `BookshelfSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface BookshelfSettings {
  bookGroupStyle?: number;
  hideEmptyGroups?: boolean;
  bookshelfSort?: number;
  bookshelfSortOrder?: number;
  showUnread?: boolean;
  showUnreadNew?: boolean;
  showTip?: boolean;
  showBookCount?: boolean;
  showLastUpdateTime?: boolean;
  showBookIntro?: boolean;
  bookshelfShowIntro?: boolean;
  bookshelfShowTag?: boolean;
  bookshelfShowCustomTags?: boolean;
  bookshelfShowSourceTags?: boolean;
  bookshelfShowWordCount?: boolean;
  bookshelfShowLatestChapter?: boolean;
  bookshelfIntroMaxLines?: number;
  showWaitUpCount?: boolean;
  showBookshelfFastScroller?: boolean;
  shouldShowExpandButton?: boolean;
  bookshelfRefreshingLimit?: number;
  bookshelfLayoutModePortrait?: number;
  bookshelfLayoutGridPortrait?: number;
  bookshelfLayoutModeLandscape?: number;
  bookshelfLayoutGridLandscape?: number;
  bookshelfLayoutListPortrait?: number;
  bookshelfLayoutListLandscape?: number;
  bookshelfFolderLayoutModePortrait?: number;
  bookshelfFolderLayoutGridPortrait?: number;
  bookshelfFolderLayoutModeLandscape?: number;
  bookshelfFolderLayoutGridLandscape?: number;
  bookshelfFolderLayoutListPortrait?: number;
  bookshelfFolderLayoutListLandscape?: number;
  bookshelfGridLayout?: number;
  bookshelfLayoutCompact?: boolean;
  bookshelfListCoverCenter?: boolean;
  bookshelfListIntroBelowContent?: boolean;
  bookshelfShowDivider?: boolean;
  bookshelfTitleSmallFont?: boolean;
  bookshelfTitleCenter?: boolean;
  bookshelfTitleMaxLines?: number;
  bookshelfCoverShadow?: boolean;
  bookshelfCardColor?: number;
  bookshelfCardColorDark?: number;
  bookshelfGroupListStyle?: number;
  bookshelfGroupCoverCount?: number;
  bookshelfListCoverWidth?: number;
  bookshelfGridCoverWidth?: number;
  bookshelfSearchActionDirectToSearch?: boolean;
  autoRefreshBook?: boolean;
  saveTabPosition?: number;
}
