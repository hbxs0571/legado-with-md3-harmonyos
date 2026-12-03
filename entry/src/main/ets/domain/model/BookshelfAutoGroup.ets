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

/**
 * 上游 `BookshelfAutoGroupErrorReason`（`BookshelfAutoGroup.kt:37-43`）是 enum class，
 * 生成器按 sealed 处理时漏成了空 interface，这里补回五个取值。
 */
export enum BookshelfAutoGroupErrorReason {
  EmptyBookshelf = 'EmptyBookshelf',
  MissingModel = 'MissingModel',
  CapacityTooSmall = 'CapacityTooSmall',
  GroupCapacityExceeded = 'GroupCapacityExceeded',
  InvalidResponse = 'InvalidResponse'
}

/**
 * 上游 `BookshelfAutoGroupException(reason)`：解析失败时抛出去，调用方按 `reason` 分支提示。
 *
 * ArkTS 的 `Error` 子类必须显式 `super(...)`，`reason` 单独存一份（`message` 是给人看的）。
 */
export class BookshelfAutoGroupException extends Error {
  readonly reason: BookshelfAutoGroupErrorReason;

  constructor(reason: BookshelfAutoGroupErrorReason) {
    super(`书库自动分组失败：${reason}`);
    this.reason = reason;
  }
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
