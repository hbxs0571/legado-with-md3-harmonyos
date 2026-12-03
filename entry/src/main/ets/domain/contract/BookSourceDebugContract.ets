/**
 * 书源调试页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/source/debug/BookSourceDebugContract.kt`（56 行，全文）。
 *
 * **三个枚举与 `DebugEntry` 直接复用 `bookSource/BookSourceDebugModels.ets`**：
 * 那个文件头注释即声明「对齐上游 Debug.EventKind 与 BookSourceDebugContract 的三个枚举」，
 * 并已带 `matchesFilter` / `targetTitle` / `targetHint` / `filterTitle` / `kindTitle` 五个
 * 与上游 `BookSourceDebugScreen.kt` 同口径的纯函数。ArkTS 是名义类型，
 * 另立一套同形枚举会让两处不可互赋，所以这里只 import，不重定义。
 */
import { DebugEntry, DebugEventKind, DebugFilter, DebugStatus, DebugTarget } from '../../bookSource/BookSourceDebugModels';

/**
 * 上游 `:13-20 BookSourceDebugEntryUi`（5 字段）。
 *
 * 本地 `DebugEntry` 的 `elapsedMs` 对上游 `elapsedMillis`，其余字段同名同义 ——
 * 直接复用，不包一层壳。
 */
export type BookSourceDebugEntryUi = DebugEntry;

/**
 * 上游 `:22-27 BookSourceDebugExampleUi`（3 字段）：示例请求，点一下填进查询框。
 */
export interface BookSourceDebugExampleUi {
  title: string;
  target: DebugTarget;
  value: string;
}

/**
 * 上游 `:29-39 BookSourceDebugUiState`（8 字段）。
 *
 * 默认值逐项照抄：`target=Search`、`status=Loading`、`filter=All`、`selectedEntryId=undefined`。
 * `status` 默认 `Loading` 而非 `Idle` —— 进页面第一件事是加载书源，不是等用户点。
 */
export interface BookSourceDebugUiState {
  sourceName: string;
  query: string;
  target: DebugTarget;
  status: DebugStatus;
  filter: DebugFilter;
  entries: BookSourceDebugEntryUi[];
  examples: BookSourceDebugExampleUi[];
  /** `undefined` = 没有选中条目（对应上游 `Long?` 的 null）。 */
  selectedEntryId: number | undefined;
}

/** 上游 `BookSourceDebugUiState()` 的默认值。 */
export function emptyBookSourceDebugUiState(): BookSourceDebugUiState {
  return {
    sourceName: '',
    query: '',
    target: 'Search',
    status: 'Loading',
    filter: 'All',
    entries: [],
    examples: [],
    selectedEntryId: undefined
  };
}

/** 上游 `:41-52 BookSourceDebugIntent` 10 类的判别值。 */
export type BookSourceDebugIntentKind =
  | 'Load' | 'SetQuery' | 'SelectTarget' | 'SelectFilter' | 'UseExample'
  | 'ShowEntry' | 'DismissEntry' | 'Start' | 'Stop' | 'Clear';

/**
 * 上游 `BookSourceDebugIntent`。
 *
 * 参数承载：
 * - `Load(sourceUrl?)` → `textValue`（空串表示 `null`，对应「新建/未指定书源」）；
 * - `SetQuery(value)` → `textValue`；
 * - `SelectTarget(target)` / `SelectFilter(filter)` → `textValue`（存枚举字面量）；
 * - `UseExample(example)` → `example`；
 * - `ShowEntry(id)` → `numberValue`。
 */
export interface BookSourceDebugIntent {
  kind: BookSourceDebugIntentKind;
  textValue: string;
  numberValue: number;
  example: BookSourceDebugExampleUi | undefined;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function debugIntent(kind: BookSourceDebugIntentKind): BookSourceDebugIntent {
  return { kind: kind, textValue: '', numberValue: 0, example: undefined };
}

/** 上游 `Load(sourceUrl)`。 */
export function bookSourceDebugIntentLoad(sourceUrl: string | undefined): BookSourceDebugIntent {
  const intent = debugIntent('Load');
  intent.textValue = sourceUrl === undefined ? '' : sourceUrl;
  return intent;
}

/** 上游 `SetQuery(value)`。 */
export function bookSourceDebugIntentSetQuery(value: string): BookSourceDebugIntent {
  const intent = debugIntent('SetQuery');
  intent.textValue = value;
  return intent;
}

/** 上游 `SelectTarget(target)`。 */
export function bookSourceDebugIntentSelectTarget(target: DebugTarget): BookSourceDebugIntent {
  const intent = debugIntent('SelectTarget');
  intent.textValue = target;
  return intent;
}

/** 上游 `SelectFilter(filter)`。 */
export function bookSourceDebugIntentSelectFilter(filter: DebugFilter): BookSourceDebugIntent {
  const intent = debugIntent('SelectFilter');
  intent.textValue = filter;
  return intent;
}

/** 上游 `UseExample(example)`：把示例的 `value` 填进查询框，并把 `target` 一起切过去。 */
export function bookSourceDebugIntentUseExample(example: BookSourceDebugExampleUi): BookSourceDebugIntent {
  const intent = debugIntent('UseExample');
  intent.example = example;
  return intent;
}

/** 上游 `ShowEntry(id)`。 */
export function bookSourceDebugIntentShowEntry(id: number): BookSourceDebugIntent {
  const intent = debugIntent('ShowEntry');
  intent.numberValue = id;
  return intent;
}

/** 上游 `DismissEntry`。 */
export function bookSourceDebugIntentDismissEntry(): BookSourceDebugIntent {
  return debugIntent('DismissEntry');
}

/** 上游 `Start`。 */
export function bookSourceDebugIntentStart(): BookSourceDebugIntent {
  return debugIntent('Start');
}

/** 上游 `Stop`。 */
export function bookSourceDebugIntentStop(): BookSourceDebugIntent {
  return debugIntent('Stop');
}

/** 上游 `Clear`。 */
export function bookSourceDebugIntentClear(): BookSourceDebugIntent {
  return debugIntent('Clear');
}

/** 上游 `:54-56 BookSourceDebugEffect`：只有 `ShowMessage`。 */
export interface BookSourceDebugEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function bookSourceDebugEffectShowMessage(message: string): BookSourceDebugEffect {
  return { kind: 'ShowMessage', message: message };
}

/** 事件种类 `DebugEventKind` 的类型再导出，供只 import 本契约的页面使用。 */
export type BookSourceDebugEventKind = DebugEventKind;
