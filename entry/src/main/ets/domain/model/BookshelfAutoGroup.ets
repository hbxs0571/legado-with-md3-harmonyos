/**
 * 由上游 `BookshelfAutoGroup.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface BookshelfAutoGroupBook {
  bookUrl: string;
  name: string;
  author: string;
  intro: string;
  kind: string;
  currentGroupNames: string[];
}

export interface BookshelfAutoGroupSource {
  books: BookshelfAutoGroupBook[];
  existingGroupNames: string[];
}

export interface BookshelfAutoGroupPreflight {
  analyzedBookCount: number;
  effectiveInputCharLimit: number;
  estimatedRequestCount: number;
}

export interface BookshelfAutoGroupOptions {
  incrementalOnly?: boolean;
  includeBookIntro?: boolean;
  enableDeepThinking?: boolean;
}

export interface BookshelfAutoGroupProgress {
  currentBatch: number;
  totalBatches: number;
}

export interface BookshelfAutoGroupErrorReason {
}

export interface BookshelfAutoGroupException {
  reason: BookshelfAutoGroupErrorReason;
}

export interface BookshelfAutoGroupPlan {
  groups: BookshelfAutoGroupPlanGroup[];
  ignoredBooks?: BookshelfAutoGroupIgnoredBook[];
}

export interface BookshelfAutoGroupPlanGroup {
  key: string;
  name: string;
  description: string;
  reuseExisting: boolean;
  books: BookshelfAutoGroupPlanBook[];
}

export interface BookshelfAutoGroupPlanBook {
  bookUrl: string;
  name: string;
  author: string;
  currentGroupNames: string[];
  reason: string;
}

export interface BookshelfAutoGroupIgnoredBook {
  bookUrl: string;
  name: string;
  author: string;
  reason: string;
}

export interface BookshelfAutoGroupApplyResult {
  createdGroupCount: number;
  reusedGroupCount: number;
  updatedBookCount: number;
  ignoredBookCount: number;
}
