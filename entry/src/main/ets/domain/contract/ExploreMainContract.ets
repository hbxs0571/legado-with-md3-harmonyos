import { ExploreKind } from '../../bookSource/ExploreKind';

/**
 * 发现主页状态契约。对齐上游 `feature/explore/ExploreMainViewModel.kt`（238 行）。
 *
 * 上游三块：`ExploreMainSourceItem`（:24）、`ExploreMainUiState`（:30）、
 * `ExploreMainIntent`（:49）。本地照搬，字段名与默认值一一对应。
 */

/** 发现主页可选书源的一项。上游 `ExploreMainViewModel.kt:24`。 */
export interface ExploreMainSourceItem {
  url: string;
  name: string;
}

/** 发现主页 UI 状态。上游 `ExploreMainViewModel.kt:30-40`。 */
export interface ExploreMainUiState {
  /** 首屏数据是否就位（上游 `ready`）。 */
  ready: boolean;
  /** 是否停在「内容」模式（上游 `showContent`，落 `exploreMainContent`）。 */
  showContent: boolean;
  /** 可选书源（上游 `sources`）。 */
  sources: ExploreMainSourceItem[];
  /** 当前选中书源（上游 `selectedSourceUrl`，空串表示无）。 */
  selectedSourceUrl: string;
  /** 当前选中分类键（上游 `selectedKindKey`，空串表示无）。 */
  selectedKindKey: string;
  /** 已加载的分类（上游 `kinds`）。 */
  kinds: ExploreKind[];
  /** 分类加载中（上游 `kindsLoading`）。 */
  kindsLoading: boolean;
  /** 分类加载失败信息（上游 `kindsError`，空串表示无）。 */
  kindsError: string;
}

/** 空状态。默认值与上游 `ExploreMainUiState()` 的构造默认值一致。 */
export function emptyExploreMainUiState(): ExploreMainUiState {
  return {
    ready: false,
    showContent: false,
    sources: [],
    selectedSourceUrl: '',
    selectedKindKey: '',
    kinds: [],
    kindsLoading: false,
    kindsError: ''
  };
}

/** 状态容器用的可变模型，逐字段显式复制。 */
export class ExploreMainUiStateModel implements ExploreMainUiState {
  ready: boolean = false;
  showContent: boolean = false;
  sources: ExploreMainSourceItem[] = [];
  selectedSourceUrl: string = '';
  selectedKindKey: string = '';
  kinds: ExploreKind[] = [];
  kindsLoading: boolean = false;
  kindsError: string = '';

  clone(): ExploreMainUiStateModel {
    const copy = new ExploreMainUiStateModel();
    copy.ready = this.ready;
    copy.showContent = this.showContent;
    copy.sources = this.sources.map((item: ExploreMainSourceItem): ExploreMainSourceItem => {
      return { url: item.url, name: item.name };
    });
    copy.selectedSourceUrl = this.selectedSourceUrl;
    copy.selectedKindKey = this.selectedKindKey;
    copy.kinds = this.kinds.slice(0);
    copy.kindsLoading = this.kindsLoading;
    copy.kindsError = this.kindsError;
    return copy;
  }
}

/** 上游 `ExploreMainIntent`（:49-54）四支。 */
export enum ExploreMainIntentKind {
  SelectSource = 'SelectSource',
  SelectKind = 'SelectKind',
  ShowContent = 'ShowContent',
  RetryKinds = 'RetryKinds'
}

/** 扁平槽位：四支里只有 SelectSource/SelectKind 带字符串、ShowContent 带布尔。 */
export interface ExploreMainIntent {
  kind: ExploreMainIntentKind;
  textValue: string;
  boolValue: boolean;
}

export function exploreMainIntentSelectSource(sourceUrl: string): ExploreMainIntent {
  return { kind: ExploreMainIntentKind.SelectSource, textValue: sourceUrl, boolValue: false };
}

export function exploreMainIntentSelectKind(kindKey: string): ExploreMainIntent {
  return { kind: ExploreMainIntentKind.SelectKind, textValue: kindKey, boolValue: false };
}

export function exploreMainIntentShowContent(enabled: boolean): ExploreMainIntent {
  return { kind: ExploreMainIntentKind.ShowContent, textValue: '', boolValue: enabled };
}

export function exploreMainIntentRetryKinds(): ExploreMainIntent {
  return { kind: ExploreMainIntentKind.RetryKinds, textValue: '', boolValue: false };
}

/** 上游换源时 `viewModelStore.clear()` 的等价物：通知宿主清掉该源下的分类页状态。 */
export enum ExploreMainEffectKind {
  ClearCategory = 'ClearCategory'
}

export interface ExploreMainEffect {
  kind: ExploreMainEffectKind;
  sourceUrl: string;
}

export function exploreMainEffectClearCategory(sourceUrl: string): ExploreMainEffect {
  return { kind: ExploreMainEffectKind.ClearCategory, sourceUrl: sourceUrl };
}
