/**
 * 书籍事件列表与事件详情契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/knowledge/BookEventListContract.kt`（58 行，全文）。
 * 一份文件承载列表页与详情页两套状态 —— 上游同样放在同一个 Contract 文件里，
 * 因为详情页由列表页直接导航进入、字段高度重合。
 */

/**
 * 上游 `:1-8 EventListUiState`（3 字段）。
 *
 * `entries` 上游是 `ImmutableList<EventListItemUi>`，本地同形数组。
 */
export interface EventListUiState {
  bookUrl: string;
  isLoading: boolean;
  entries: EventListItemUi[];
}

/** 上游 `EventListUiState()` 的默认值。 */
export function emptyEventListUiState(): EventListUiState {
  return { bookUrl: '', isLoading: false, entries: [] };
}

/**
 * 上游 `:10-18 EventListItemUi`（6 字段）：列表里一行事件。
 *
 * `importance` 上游是 `Int`（1-5），用于排序与星标展示。
 */
export interface EventListItemUi {
  id: string;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  importance: number;
  characterName: string;
}

/** 上游 `:20-23 EventListIntent` 2 类的判别值。 */
export type EventListIntentKind = 'OpenEvent' | 'AddEvent';

/** 上游 `EventListIntent`。 */
export interface EventListIntent {
  kind: EventListIntentKind;
  /** `OpenEvent.eventId`。 */
  textValue: string;
}

/** 上游 `OpenEvent(eventId)`。 */
export function eventListIntentOpenEvent(eventId: string): EventListIntent {
  return { kind: 'OpenEvent', textValue: eventId };
}

/** 上游 `AddEvent`。 */
export function eventListIntentAddEvent(): EventListIntent {
  return { kind: 'AddEvent', textValue: '' };
}

/**
 * 上游 `:25-27 EventListEffect` 两支：
 * - `OpenEventDetail(bookUrl, eventId)`：`eventId` 为空表示新建（上游 `eventId: String?`）；
 * - `ShowToast(message)`：加载失败时带 `event_list_load_failed` 或异常文案。
 */
export interface EventListEffect {
  kind: string;
  /** `OpenEventDetail` 用。 */
  bookUrl: string;
  /** `OpenEventDetail` 用；空串 = 新建。 */
  eventId: string;
  message: string;
}

/** 上游 `OpenEventDetail(bookUrl, eventId)`。 */
export function eventListEffectOpenEventDetail(bookUrl: string, eventId: string): EventListEffect {
  return { kind: 'OpenEventDetail', bookUrl: bookUrl, eventId: eventId, message: '' };
}

/** 上游 `ShowToast(message)`。 */
export function eventListEffectShowToast(message: string): EventListEffect {
  return { kind: 'ShowToast', bookUrl: '', eventId: '', message: message };
}

/**
 * 上游 `:29-40 EventDetailUiState`（9 字段）。
 *
 * `eventId` 为 `undefined` 表示新建；`isSaving` 单独一个布尔是因为保存走网络
 * （AI 补全章节归属），期间要禁用表单。
 */
export interface EventDetailUiState {
  bookUrl: string;
  eventId: string | undefined;
  isLoading: boolean;
  isSaving: boolean;
  characterName: string;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  importance: number;
}

/**
 * 上游 `EventDetailUiState()` 的默认值。
 *
 * `importance` 上游是 `Int = 0`（`BookEventListContract.kt:44`）。此处原先写成 3，
 * 与上游不符——上游事件星级 0 表示未评级，3 是 UI 里自行拍的中间值，已按上游改回 0。
 */
export function emptyEventDetailUiState(): EventDetailUiState {
  return {
    bookUrl: '',
    eventId: undefined,
    isLoading: false,
    isSaving: false,
    characterName: '',
    chapterTitle: '',
    eventTimeText: '',
    content: '',
    importance: 0
  };
}

/** 上游 `:42-49 EventDetailIntent` 6 类的判别值。 */
export type EventDetailIntentKind =
  | 'SetCharacterName' | 'SetChapterTitle' | 'SetEventTimeText'
  | 'SetContent' | 'SetImportance' | 'Save';

/** 上游 `EventDetailIntent`。 */
export interface EventDetailIntent {
  kind: EventDetailIntentKind;
  /** 文本类 Intent 的新值。 */
  textValue: string;
  /** `SetImportance.value`。 */
  numberValue: number;
}

/** 上游 `SetCharacterName(value)`。 */
export function eventDetailIntentSetCharacterName(value: string): EventDetailIntent {
  return { kind: 'SetCharacterName', textValue: value, numberValue: 0 };
}

/** 上游 `SetChapterTitle(value)`。 */
export function eventDetailIntentSetChapterTitle(value: string): EventDetailIntent {
  return { kind: 'SetChapterTitle', textValue: value, numberValue: 0 };
}

/** 上游 `SetEventTimeText(value)`。 */
export function eventDetailIntentSetEventTimeText(value: string): EventDetailIntent {
  return { kind: 'SetEventTimeText', textValue: value, numberValue: 0 };
}

/** 上游 `SetContent(value)`。 */
export function eventDetailIntentSetContent(value: string): EventDetailIntent {
  return { kind: 'SetContent', textValue: value, numberValue: 0 };
}

/** 上游 `SetImportance(value)`。 */
export function eventDetailIntentSetImportance(value: number): EventDetailIntent {
  return { kind: 'SetImportance', textValue: '', numberValue: value };
}

/** 上游 `Save`。 */
export function eventDetailIntentSave(): EventDetailIntent {
  return { kind: 'Save', textValue: '', numberValue: 0 };
}

/** 上游 `:51-58 EventDetailEffect`：只有 `ShowToast`。 */
export interface EventDetailEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowToast(message)`。 */
export function eventDetailEffectShowToast(message: string): EventDetailEffect {
  return { kind: 'ShowToast', message: message };
}
