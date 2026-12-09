/**
 * 书籍信息编辑页的状态契约。
 *
 * 对齐上游 `app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditViewModel.kt`（192 行）：
 * - `enum class BookInfoEditType { TEXT, AUDIO, IMAGE }`
 * - `data class BookInfoEditUiState(...)` 共 11 个字段
 * - 状态变更全部是 `fun onXxxChange(...)` + `_uiState.value = _uiState.value.copy(...)`，
 *   上游没有 sealed 的 Intent 类；这里为了和第十一表 cache（`CacheManageContract.ets`）
 *   保持同一套写法，把这些 onChange 收敛成一个 `BookInfoEditIntentKind` 枚举 + 工厂，
 *   页面只留一份 `uiState` 和一个 `dispatch(intent)`。
 *
 * 与 Kotlin 的差异（ArkTS 没有 nullable 联合类型的默认值写法）：
 * - `coverUrl` / `intro` / `remark` 上游是 `String?`，这里用 `''` 表示 null。
 * - `book` 上游是 `Book?`，这里用 `Book | undefined`。
 */

import { Book, BookMediaType } from '../../model/Book';
import { Strings } from '../../lib/Strings';

/** 对齐上游 `enum class BookInfoEditType { TEXT, AUDIO, IMAGE }`。 */
export type BookInfoEditType = 'text' | 'audio' | 'image';

/**
 * 把本地的四值 `BookMediaType` 归一成上游的三值 `BookInfoEditType`。
 *
 * 上游 `BookInfoEditViewModel.kt:63-67`：
 * `selectedType = when { it.isImage -> IMAGE; it.isAudio -> AUDIO; else -> TEXT }`
 * —— `webFile` 既不是 image 也不是 audio，因此落到 TEXT。本地 `BookMediaType` 多出
 * 一个 `webFile`（`model/Book.ets:1`），直接赋值会类型不匹配，必须走这道归一化。
 */
export function normalizeBookInfoEditType(raw: BookMediaType | undefined): BookInfoEditType {
  if (raw === 'image') {
    return 'image';
  }
  if (raw === 'audio') {
    return 'audio';
  }
  return 'text';
}

/** 上游 `BookInfoEditType` 的三项，顺序与 Kotlin 声明一致。 */
export const BOOK_INFO_EDIT_TYPES: BookInfoEditType[] = ['text', 'audio', 'image'];

/** 书籍类型的中文名，对齐上游 `BookInfoEditScreen.kt` 里三处 `R.string.book_type_xxx`。 */
export function bookInfoEditTypeLabel(type: BookInfoEditType): string {
  if (type === 'audio') {
    return '音频';
  }
  if (type === 'image') {
    return '图片';
  }
  return Strings.get('book_type_text');
}

/**
 * 对齐上游 `data class BookInfoEditUiState` 的 11 个字段，顺序与声明一致。
 */
export class BookInfoEditUiState {
  /** 书名（上游 `name`）。 */
  name: string = '';
  /** 作者（上游 `author`）。 */
  author: string = '';
  /** 封面地址（上游 `coverUrl: String?`，空串表示 null）。 */
  coverUrl: string = '';
  /** 简介（上游 `intro: String?`，空串表示 null）。 */
  intro: string = '';
  /** 备注（上游 `remark: String?`，空串表示 null）。 */
  remark: string = '';
  /** 书源分类拆分结果（上游 `sourceKindList`），只读展示，不参与保存。 */
  sourceKindList: string[] = [];
  /** 当前标签列表（上游 `kindList`），保存时 `join(',')` 回 customTag。 */
  kindList: string[] = [];
  /** 进入页面时的标签快照（上游 `originalKindList`），「重置」按钮用。 */
  originalKindList: string[] = [];
  /** 书籍类型（上游 `selectedType`）。 */
  selectedType: BookInfoEditType = 'text';
  /** 固定书籍类型（上游 `fixedType`）。 */
  fixedType: boolean = false;
  /** 正在编辑的书（上游 `book: Book?`）。 */
  book: Book | undefined = undefined;
}

/** 上游 `loadBook()` 之前的状态。 */
export function emptyBookInfoEditUiState(): BookInfoEditUiState {
  return new BookInfoEditUiState();
}

/**
 * 对齐上游那批 `fun onXxxChange(...)` / `resetKinds()` / `loadBook()`。
 *
 * 上游另有 `resetCover()`（`BookInfoEditViewModel.kt:123-125`，
 * `copy(coverUrl = book?.coverUrl ?: "")`），本地不设对应意图：本地「恢复默认封面」
 * 按钮走 `onRestoreCover` → `Index.restoreBookCover()`（`entry/src/main/ets/pages/Index.ets:10648`），
 * 直接提取内嵌封面并落库、立即生效，不经编辑态中转。
 */
export type BookInfoEditIntentKind =
  | 'LoadBook'
  | 'SetName'
  | 'SetAuthor'
  | 'SetCoverUrl'
  | 'SetIntro'
  | 'SetRemark'
  | 'SetKindList'
  | 'SetSelectedType'
  | 'SetFixedType'
  | 'ResetKinds';

export class BookInfoEditIntent {
  kind: BookInfoEditIntentKind = 'LoadBook';
  /** 文本类意图的新值（SetName / SetAuthor / SetCoverUrl / SetIntro / SetRemark）。 */
  value: string = '';
  /** SetKindList 的新列表。 */
  kindList: string[] = [];
  /** SetSelectedType 的新类型。 */
  type: BookInfoEditType = 'text';
  /** SetFixedType 的新值。 */
  fixedType: boolean = false;
}

/** 构造一个只带 kind 的意图，其余字段取默认值。 */
export function bookInfoEditIntent(kind: BookInfoEditIntentKind): BookInfoEditIntent {
  const intent = new BookInfoEditIntent();
  intent.kind = kind;
  return intent;
}

/** 构造文本类意图。 */
export function bookInfoEditTextIntent(kind: BookInfoEditIntentKind, value: string): BookInfoEditIntent {
  const intent = new BookInfoEditIntent();
  intent.kind = kind;
  intent.value = value;
  return intent;
}

/** 构造 SetKindList 意图。 */
export function bookInfoEditKindListIntent(kindList: string[]): BookInfoEditIntent {
  const intent = new BookInfoEditIntent();
  intent.kind = 'SetKindList';
  intent.kindList = kindList;
  return intent;
}

/** 构造 SetSelectedType 意图。 */
export function bookInfoEditTypeIntent(type: BookInfoEditType): BookInfoEditIntent {
  const intent = new BookInfoEditIntent();
  intent.kind = 'SetSelectedType';
  intent.type = type;
  return intent;
}

/** 构造 SetFixedType 意图。 */
export function bookInfoEditFixedTypeIntent(fixedType: boolean): BookInfoEditIntent {
  const intent = new BookInfoEditIntent();
  intent.kind = 'SetFixedType';
  intent.fixedType = fixedType;
  return intent;
}

/**
 * 按 `,` `\n` 切分并 trim 去重，对齐上游 `splitNotBlank(",", "\n").distinct()`。
 * 本地额外兼容中文逗号 `，`（与 `BookInfoEditPage.splitTags` 原有行为一致）。
 */
export function splitBookInfoTags(raw: string): string[] {
  const parts: string[] = raw.split(/[\n,，]/);
  const result: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    const item: string = parts[i].trim();
    if (item.length > 0 && result.indexOf(item) < 0) {
      result.push(item);
    }
  }
  return result;
}

/**
 * 整体替换 `uiState`：ArkTS 的 `@State` 只跟踪一层，就地改字段不会触发重绘，
 * 必须换一个新对象（与第十一表 cache 页 `ProfileSubPages.ets:7257` 同一做法）。
 */
export function cloneBookInfoEditUiState(source: BookInfoEditUiState): BookInfoEditUiState {
  const next = new BookInfoEditUiState();
  next.name = source.name;
  next.author = source.author;
  next.coverUrl = source.coverUrl;
  next.intro = source.intro;
  next.remark = source.remark;
  next.sourceKindList = source.sourceKindList.slice(0);
  next.kindList = source.kindList.slice(0);
  next.originalKindList = source.originalKindList.slice(0);
  next.selectedType = source.selectedType;
  next.fixedType = source.fixedType;
  next.book = source.book;
  return next;
}
