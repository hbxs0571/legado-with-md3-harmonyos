/**
 * 书库自动分组计划解析器（上游 `domain/usecase/BookshelfAutoGroupPlanParser.kt`，176 行）。
 *
 * 职责：把模型回复的「自由文本 + JSON」解析成结构化的 `BookshelfAutoGroupPlan`。
 *
 * **与上游的两处结构差异**（都不是简化）：
 * 1. **手写 JSON 提取**。上游用 Gson 的 `JsonParser.parseString` 逐个候选试解析；
 *    本地用 `JSON.parse` + `typeof` 判别，语义等价（都是「第一个能解析成对象且带
 *    `groups`/`ignoredBooks` 的片段」）。
 * 2. **`Uuid.random().toString()` 换成 `util.generateRandomUUID(false)`**：本地没有
 *    Kotlin 的 `kotlin.uuid.Uuid`。
 */
import { util } from '@kit.ArkTS';
import {
  BookshelfAutoGroupBook, BookshelfAutoGroupErrorReason, BookshelfAutoGroupException,
  BookshelfAutoGroupIgnoredBook, BookshelfAutoGroupPlan, BookshelfAutoGroupPlanBook,
  BookshelfAutoGroupPlanGroup
} from '../model/BookshelfAutoGroup';

/** 上游 `MAX_GROUP_NAME_CHARS`。 */
export const MAX_AUTO_GROUP_NAME_CHARS: number = 24;
/** 上游 `MAX_DESCRIPTION_CHARS`。 */
export const MAX_AUTO_GROUP_DESCRIPTION_CHARS: number = 120;
/** 上游 `MAX_REASON_CHARS`。 */
export const MAX_AUTO_GROUP_REASON_CHARS: number = 60;
/** 上游 `SENTENCE_ENDINGS`：截理由时到第一个句末标点就停。 */
const SENTENCE_ENDINGS: string = '。！？.!?';

/** 取 JSON 对象里的字符串字段；缺失或不是字符串时给 `undefined`。 */
function stringOrUndefined(item: Record<string, Object>, key: string): string | undefined {
  const value = item[key];
  return typeof value === 'string' ? value : undefined;
}

/** 取 JSON 对象里的数组字段；缺失或不是数组时给 `undefined`。 */
function arrayOrUndefined(item: Record<string, Object>, key: string): Object[] | undefined {
  const value = item[key];
  return Array.isArray(value) ? value as Object[] : undefined;
}

/** 试解析成 JSON 对象；不是对象或解析失败一律 `undefined`（上游 `runCatching {...}.getOrNull()`）。 */
function tryParseJsonObject(text: string): Record<string, Object> | undefined {
  try {
    const parsed: Object = JSON.parse(text) as Object;
    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
      return undefined;
    }
    return parsed as Record<string, Object>;
  } catch (error) {
    return undefined;
  }
}

/** 元素是对象就给对象，否则 `undefined`（= 上游 `JsonElement.objectOrNull()`）。 */
function objectOrUndefined(element: Object): Record<string, Object> | undefined {
  if (element === null || typeof element !== 'object' || Array.isArray(element)) {
    return undefined;
  }
  return element as Record<string, Object>;
}

/**
 * 上游 `String?.toShortReason()`：trim → 到第一个句末标点（含）为止 → 再截到 60 字。
 *
 * 顺序不能换：先找句末再截，能保住「一整句」；反过来会从句子中间切断。
 */
export function toShortReason(reason: string | undefined): string {
  const trimmed: string = reason === undefined ? '' : reason.trim();
  let end: number = -1;
  for (let index = 0; index < trimmed.length; index++) {
    if (SENTENCE_ENDINGS.includes(trimmed.charAt(index))) {
      end = index;
      break;
    }
  }
  const limit: number = end >= 0 ? end + 1 : MAX_AUTO_GROUP_REASON_CHARS;
  return trimmed.substring(0, Math.min(limit, MAX_AUTO_GROUP_REASON_CHARS));
}

/**
 * 从模型回复里抠出第一段「长得像计划」的 JSON 对象。
 *
 * 上游逐个 `{` 起步做括号配平（**跳过字符串里的括号与转义**），每配平一次试解析，
 * 第一个带 `groups` 或 `ignoredBooks` 且两者都是数组（或缺席）的对象胜出。
 * 全都不是就抛 `InvalidResponse`。
 */
export function extractFirstPlanObject(text: string): Record<string, Object> {
  for (let start = 0; start < text.length; start++) {
    if (text.charAt(start) !== '{') {
      continue;
    }
    let depth: number = 0;
    let inString: boolean = false;
    let escaped: boolean = false;
    for (let index = start; index < text.length; index++) {
      const char: string = text.charAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (char === '\\') {
          escaped = true;
        } else if (char === '"') {
          inString = false;
        }
        continue;
      }
      if (char === '"') {
        inString = true;
      } else if (char === '{') {
        depth++;
      } else if (char === '}') {
        depth--;
        if (depth === 0) {
          const candidate: string = text.substring(start, index + 1);
          const parsed: Record<string, Object> | undefined = tryParseJsonObject(candidate);
          if (parsed !== undefined && hasPlanShape(parsed)) {
            return parsed;
          }
          break;
        }
      }
    }
  }
  throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.InvalidResponse);
}

/** 上游 `JsonObject.hasPlanShape()`。 */
function hasPlanShape(root: Record<string, Object>): boolean {
  const groups = root['groups'];
  const ignoredBooks = root['ignoredBooks'];
  const hasKnownField: boolean = groups !== undefined || ignoredBooks !== undefined;
  const groupsOk: boolean = groups === undefined || Array.isArray(groups);
  const ignoredOk: boolean = ignoredBooks === undefined || Array.isArray(ignoredBooks);
  return hasKnownField && groupsOk && ignoredOk;
}

/**
 * 同名分组合并（上游 `mergeGroups`）：按首次出现顺序保留，后出现的同名组只并书。
 *
 * `reuseExisting` 在首次出现时按 `name in existingNames` 定，合并时不再重算 ——
 * 因为名字没变，结论也不会变。
 */
function mergeGroups(groups: BookshelfAutoGroupPlanGroup[],
  existingNames: string[]): BookshelfAutoGroupPlanGroup[] {
  const byName: Map<string, BookshelfAutoGroupPlanGroup> = new Map<string, BookshelfAutoGroupPlanGroup>();
  const order: string[] = [];
  for (let index = 0; index < groups.length; index++) {
    const group = groups[index];
    const existing: BookshelfAutoGroupPlanGroup | undefined = byName.get(group.name);
    if (existing === undefined) {
      byName.set(group.name, {
        key: group.key,
        name: group.name,
        description: group.description,
        reuseExisting: existingNames.includes(group.name),
        books: group.books
      });
      order.push(group.name);
    } else {
      const mergedBooks: BookshelfAutoGroupPlanBook[] = existing.books.slice();
      for (let bookIndex = 0; bookIndex < group.books.length; bookIndex++) {
        mergedBooks.push(group.books[bookIndex]);
      }
      byName.set(group.name, {
        key: existing.key,
        name: existing.name,
        description: existing.description,
        reuseExisting: existing.reuseExisting,
        books: mergedBooks
      });
    }
  }
  const out: BookshelfAutoGroupPlanGroup[] = [];
  for (let index = 0; index < order.length; index++) {
    const group = byName.get(order[index]);
    if (group !== undefined) {
      out.push(group);
    }
  }
  return out;
}

export class BookshelfAutoGroupPlanParser {
  /**
   * 解析模型回复（上游 `parse(response, booksByPromptId, existingGroupNames)`）。
   *
   * `booksByPromptId` 的键是**发给模型时用的短 id**，不是 bookUrl —— 模型只认短 id。
   * 没被任何分组或 `ignoredBooks` 认领的书，最后统一进 `ignoredBooks`（`reason` 空串），
   * 这样调用方拿到的计划能覆盖全部输入书，不会「静默丢书」。
   */
  parse(response: string, booksByPromptId: Map<string, BookshelfAutoGroupBook>,
    existingGroupNames: string[]): BookshelfAutoGroupPlan {
    const root: Record<string, Object> = extractFirstPlanObject(response);
    const assignedIds: Set<string> = new Set<string>();
    const groups: BookshelfAutoGroupPlanGroup[] = [];

    const rawGroups: Object[] | undefined = arrayOrUndefined(root, 'groups');
    if (rawGroups !== undefined) {
      for (let index = 0; index < rawGroups.length; index++) {
        const groupObject: Record<string, Object> | undefined = objectOrUndefined(rawGroups[index]);
        if (groupObject === undefined) {
          continue;
        }
        const rawName: string | undefined = stringOrUndefined(groupObject, 'name');
        const name: string = rawName === undefined ? '' : rawName.trim().substring(0, MAX_AUTO_GROUP_NAME_CHARS);
        if (name.length === 0) {
          continue;
        }
        const books: BookshelfAutoGroupPlanBook[] = [];
        const rawBooks: Object[] | undefined = arrayOrUndefined(groupObject, 'books');
        if (rawBooks !== undefined) {
          for (let bookIndex = 0; bookIndex < rawBooks.length; bookIndex++) {
            const bookObject: Record<string, Object> | undefined = objectOrUndefined(rawBooks[bookIndex]);
            if (bookObject === undefined) {
              continue;
            }
            const promptId: string | undefined = stringOrUndefined(bookObject, 'id');
            if (promptId === undefined) {
              continue;
            }
            const book: BookshelfAutoGroupBook | undefined = booksByPromptId.get(promptId);
            if (book === undefined) {
              continue;
            }
            if (assignedIds.has(promptId)) {
              continue;
            }
            assignedIds.add(promptId);
            books.push({
              bookUrl: book.bookUrl,
              name: book.name,
              author: book.author,
              currentGroupNames: book.currentGroupNames,
              reason: toShortReason(stringOrUndefined(bookObject, 'reason'))
            });
          }
        }
        if (books.length === 0) {
          continue;
        }
        const rawDescription: string | undefined = stringOrUndefined(groupObject, 'description');
        const description: string = rawDescription === undefined ? ''
          : rawDescription.trim().substring(0, MAX_AUTO_GROUP_DESCRIPTION_CHARS);
        groups.push({
          key: util.generateRandomUUID(false),
          name: name,
          description: description,
          reuseExisting: existingGroupNames.includes(name),
          books: books
        });
      }
    }

    const ignored: BookshelfAutoGroupIgnoredBook[] = [];
    const rawIgnored: Object[] | undefined = arrayOrUndefined(root, 'ignoredBooks');
    if (rawIgnored !== undefined) {
      for (let index = 0; index < rawIgnored.length; index++) {
        const ignoredObject: Record<string, Object> | undefined = objectOrUndefined(rawIgnored[index]);
        if (ignoredObject === undefined) {
          continue;
        }
        const promptId: string | undefined = stringOrUndefined(ignoredObject, 'id');
        if (promptId === undefined) {
          continue;
        }
        const book: BookshelfAutoGroupBook | undefined = booksByPromptId.get(promptId);
        if (book === undefined) {
          continue;
        }
        if (assignedIds.has(promptId)) {
          continue;
        }
        assignedIds.add(promptId);
        ignored.push({
          bookUrl: book.bookUrl,
          name: book.name,
          author: book.author,
          reason: toShortReason(stringOrUndefined(ignoredObject, 'reason'))
        });
      }
    }

    // 上游最后这一段：模型漏掉的书一律补进 ignoredBooks，理由留空。
    booksByPromptId.forEach((book: BookshelfAutoGroupBook, promptId: string) => {
      if (assignedIds.has(promptId)) {
        return;
      }
      assignedIds.add(promptId);
      ignored.push({
        bookUrl: book.bookUrl,
        name: book.name,
        author: book.author,
        reason: ''
      });
    });

    return {
      groups: mergeGroups(groups, existingGroupNames),
      ignoredBooks: ignored
    };
  }
}
