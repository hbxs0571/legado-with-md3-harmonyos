/**
 * RSS 源调试页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/rss/source/debug/RssSourceDebugContract.kt`（40 行，全文）。
 *
 * **本地复用书源调试的三个枚举**（`bookSource/BookSourceDebugModels.ets` 的
 * `DebugStatus` / `DebugFilter` / `DebugEntry`）—— 上游 `RssSourceDebugContract.kt:5-7`
 * 本身就是从 `io.legado.app.ui.book.source.debug` 引这三个类型，本地同口径复用，
 * 不另造一套 RSS 专用枚举。
 */
import { DebugStatus, DebugFilter, DebugEntry } from '../../bookSource/BookSourceDebugModels';

/**
 * 上游 `:11 RssSourceDebugTarget`：RSS 只有三段，比书源少「详情/目录」。
 *
 * 上游是 enum；本地同名 enum，取值顺序与上游一致。
 */
export enum RssSourceDebugTarget {
  Search = 0,
  Sort = 1,
  Content = 2
}

/** 上游 `:24-25 RssSourceDebugExampleUi`：一条可直接套用的示例（标题 / 目标段 / 值）。 */
export interface RssSourceDebugExampleUi {
  title: string;
  target: RssSourceDebugTarget;
  value: string;
}

/**
 * 上游 `:13-22 RssSourceDebugUiState`（8 字段）。
 *
 * `selectedEntryId` 为 `undefined` 表示没打开详情；上游用 `Long?`，
 * 本地 `DebugEntry.id` 是 number，两者语义一致。
 */
export interface RssSourceDebugUiState {
  sourceName: string;
  query: string;
  target: RssSourceDebugTarget;
  status: DebugStatus;
  filter: DebugFilter;
  entries: DebugEntry[];
  examples: RssSourceDebugExampleUi[];
  selectedEntryId: number | undefined;
}

/** 上游 `RssSourceDebugUiState()` 的默认值：目标 Search、状态 Loading、过滤 All。 */
export function emptyRssSourceDebugUiState(): RssSourceDebugUiState {
  return {
    sourceName: '',
    query: '',
    target: RssSourceDebugTarget.Search,
    status: 'Loading',
    filter: 'All',
    entries: [],
    examples: [],
    selectedEntryId: undefined
  };
}

/** 上游 `:27-38 RssSourceDebugIntent` 10 类的判别值。 */
export type RssSourceDebugIntentKind =
  | 'Load' | 'SetQuery' | 'SelectTarget' | 'SelectFilter' | 'UseExample'
  | 'ShowEntry' | 'DismissEntry' | 'Start' | 'Stop' | 'Clear';

/**
 * 上游 `RssSourceDebugIntent`：十类。`Load` 的 `sourceUrl` 可空（新建源还没 url）。
 */
export interface RssSourceDebugIntent {
  kind: RssSourceDebugIntentKind;
  /** 仅 `Load` 使用；`''` 表示「没有源地址」。 */
  sourceUrl: string;
  textValue: string;
  target: RssSourceDebugTarget;
  filter: DebugFilter;
  example: RssSourceDebugExampleUi | undefined;
  entryId: number;
}

/** 上游 `Load(sourceUrl)`。 */
export function rssSourceDebugIntentLoad(sourceUrl: string | undefined): RssSourceDebugIntent {
  return {
    kind: 'Load', sourceUrl: sourceUrl === undefined ? '' : sourceUrl, textValue: '',
    target: RssSourceDebugTarget.Search, filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `SetQuery(value)`。 */
export function rssSourceDebugIntentSetQuery(value: string): RssSourceDebugIntent {
  return {
    kind: 'SetQuery', sourceUrl: '', textValue: value,
    target: RssSourceDebugTarget.Search, filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `SelectTarget(value)`。 */
export function rssSourceDebugIntentSelectTarget(value: RssSourceDebugTarget): RssSourceDebugIntent {
  return {
    kind: 'SelectTarget', sourceUrl: '', textValue: '', target: value,
    filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `SelectFilter(value)`。 */
export function rssSourceDebugIntentSelectFilter(value: DebugFilter): RssSourceDebugIntent {
  return {
    kind: 'SelectFilter', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: value, example: undefined, entryId: 0
  };
}

/** 上游 `UseExample(value)`。 */
export function rssSourceDebugIntentUseExample(value: RssSourceDebugExampleUi): RssSourceDebugIntent {
  return {
    kind: 'UseExample', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: value, entryId: 0
  };
}

/** 上游 `ShowEntry(id)`。 */
export function rssSourceDebugIntentShowEntry(id: number): RssSourceDebugIntent {
  return {
    kind: 'ShowEntry', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: undefined, entryId: id
  };
}

/** 上游 `DismissEntry`。 */
export function rssSourceDebugIntentDismissEntry(): RssSourceDebugIntent {
  return {
    kind: 'DismissEntry', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `Start`。 */
export function rssSourceDebugIntentStart(): RssSourceDebugIntent {
  return {
    kind: 'Start', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `Stop`。 */
export function rssSourceDebugIntentStop(): RssSourceDebugIntent {
  return {
    kind: 'Stop', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `Clear`。 */
export function rssSourceDebugIntentClear(): RssSourceDebugIntent {
  return {
    kind: 'Clear', sourceUrl: '', textValue: '', target: RssSourceDebugTarget.Search,
    filter: 'All', example: undefined, entryId: 0
  };
}

/** 上游 `:40 RssSourceDebugEffect`：只有 `ShowMessage` 一支。 */
export interface RssSourceDebugEffect {
  kind: string;
  value: string;
}

/** 上游 `ShowMessage(value)`。 */
export function rssSourceDebugEffectShowMessage(value: string): RssSourceDebugEffect {
  return { kind: 'ShowMessage', value: value };
}
