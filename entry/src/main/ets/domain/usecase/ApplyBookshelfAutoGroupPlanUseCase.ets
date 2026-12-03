/**
 * 应用「书架自动分组」方案（上游 `domain/usecase/ApplyBookshelfAutoGroupPlanUseCase.kt`，60 行）。
 *
 * 上游全文：
 * ```
 * class ApplyBookshelfAutoGroupPlanUseCase(private val gateway: BookshelfAutoGroupGateway) {
 *     suspend fun execute(plan, options): BookshelfAutoGroupApplyResult {
 *         val normalizedPlan = normalize(plan)
 *         require(normalizedPlan.groups.isNotEmpty()) { "No applicable grouping plan" }
 *         return gateway.applyPlan(normalizedPlan, options)
 *     }
 *
 *     internal fun normalize(plan, existingGroupNames: Set<String> = emptySet()): BookshelfAutoGroupPlan {
 *         val assignedBookUrls = linkedSetOf<String>()
 *         val groupsByName = linkedMapOf<String, BookshelfAutoGroupPlanGroup>()
 *         plan.groups.forEach { group ->
 *             val name = group.name.trim().take(MAX_GROUP_NAME_CHARS)
 *             if (name.isBlank()) return@forEach
 *             val uniqueBooks = group.books.filter { assignedBookUrls.add(it.bookUrl) }
 *             if (uniqueBooks.isEmpty()) return@forEach
 *             val existing = groupsByName[name]
 *             groupsByName[name] = if (existing == null) {
 *                 group.copy(name = name, books = uniqueBooks, reuseExisting = name in existingGroupNames)
 *             } else {
 *                 existing.copy(books = existing.books + uniqueBooks,
 *                     reuseExisting = name in existingGroupNames)
 *             }
 *         }
 *         val ignoredBookUrls = linkedSetOf<String>()
 *         val ignoredBooks = plan.ignoredBooks.filter { book ->
 *             book.bookUrl !in assignedBookUrls && ignoredBookUrls.add(book.bookUrl)
 *         }
 *         return BookshelfAutoGroupPlan(groupsByName.values.toList(), ignoredBooks)
 *     }
 *
 *     private companion object { const val MAX_GROUP_NAME_CHARS = 24 }
 * }
 * ```
 *
 * 归一化解决三件事，都不能省：
 * - **组名 trim + 截 24 字**：AI 返回的组名常带首尾空白与超长描述，不截会让分组名溢出 UI。
 * - **同一本书只进一个组**：`assignedBookUrls.add()` 返回 false 即已分配，后来的组丢掉这本书
 *   —— 顺序即优先级，先出现的组赢。
 * - **同名组合并**：AI 偶尔会把同一组名拆成两段返回，合并后 `books` 拼接、`reuseExisting` 重算。
 * - **`ignoredBooks` 排除已分配的**：否则同一本书既进组又进「未分组」。
 */
import { BookshelfAutoGroupGateway } from '../gateway/BookshelfAutoGroupGateway';
import {
  BookshelfAutoGroupApplyResult, BookshelfAutoGroupIgnoredBook, BookshelfAutoGroupOptions,
  BookshelfAutoGroupPlan, BookshelfAutoGroupPlanBook, BookshelfAutoGroupPlanGroup
} from '../model/BookshelfAutoGroup';

/** 上游 `private companion object { MAX_GROUP_NAME_CHARS = 24 }`。 */
const MAX_GROUP_NAME_CHARS: number = 24;

export class ApplyBookshelfAutoGroupPlanUseCase {

  private readonly gateway: BookshelfAutoGroupGateway;

  constructor(gateway: BookshelfAutoGroupGateway) {
    this.gateway = gateway;
  }

  /**
   * 归一化后应用方案。归一化后一组都不剩时抛错（上游 `require`）。
   *
   * @param existingGroupNames 已存在的分组名，用于给 `reuseExisting` 打标；
   *   上游 `execute` 不传（空集），`normalize` 的默认参数留给单测与调用方按需指定。
   */
  async execute(plan: BookshelfAutoGroupPlan,
    options: BookshelfAutoGroupOptions): Promise<BookshelfAutoGroupApplyResult> {
    const normalizedPlan: BookshelfAutoGroupPlan = this.normalize(plan, []);
    if (normalizedPlan.groups.length === 0) {
      throw new Error('No applicable grouping plan');
    }
    return this.gateway.applyPlan(normalizedPlan, options);
  }

  /** 上游 `internal fun normalize`。 */
  normalize(plan: BookshelfAutoGroupPlan, existingGroupNames: string[]): BookshelfAutoGroupPlan {
    // 有序去重：`assignedBookUrls` 记已分配的 bookUrl，`groupsByName` 保持首次出现顺序。
    const assignedBookUrls: Set<string> = new Set<string>();
    const groupOrder: string[] = [];
    const groupsByName: Map<string, BookshelfAutoGroupPlanGroup> =
      new Map<string, BookshelfAutoGroupPlanGroup>();

    for (const group of plan.groups) {
      const name: string = group.name.trim().substring(0, MAX_GROUP_NAME_CHARS);
      if (name.trim().length === 0) {
        continue;
      }
      const uniqueBooks: BookshelfAutoGroupPlanBook[] = [];
      for (const book of group.books) {
        if (!assignedBookUrls.has(book.bookUrl)) {
          assignedBookUrls.add(book.bookUrl);
          uniqueBooks.push(book);
        }
      }
      if (uniqueBooks.length === 0) {
        continue;
      }
      const reuseExisting: boolean = existingGroupNames.indexOf(name) >= 0;
      const existing: BookshelfAutoGroupPlanGroup | undefined = groupsByName.get(name);
      if (existing === undefined) {
        groupOrder.push(name);
        groupsByName.set(name, {
          key: group.key,
          name: name,
          description: group.description,
          reuseExisting: reuseExisting,
          books: uniqueBooks
        });
      } else {
        const mergedBooks: BookshelfAutoGroupPlanBook[] = [];
        for (const book of existing.books) {
          mergedBooks.push(book);
        }
        for (const book of uniqueBooks) {
          mergedBooks.push(book);
        }
        groupsByName.set(name, {
          key: existing.key,
          name: existing.name,
          description: existing.description,
          reuseExisting: reuseExisting,
          books: mergedBooks
        });
      }
    }

    const groups: BookshelfAutoGroupPlanGroup[] = [];
    for (const name of groupOrder) {
      const group = groupsByName.get(name);
      if (group !== undefined) {
        groups.push(group);
      }
    }

    // 「未分组」里排除已分配的（否则同一本书既进组又进未分组），并按 bookUrl 去重。
    const ignoredBookUrls: Set<string> = new Set<string>();
    const ignoredBooks: BookshelfAutoGroupIgnoredBook[] = [];
    const sourceIgnored: BookshelfAutoGroupIgnoredBook[] = plan.ignoredBooks ?? [];
    for (const book of sourceIgnored) {
      if (!assignedBookUrls.has(book.bookUrl) && !ignoredBookUrls.has(book.bookUrl)) {
        ignoredBookUrls.add(book.bookUrl);
        ignoredBooks.push(book);
      }
    }

    return { groups: groups, ignoredBooks: ignoredBooks };
  }
}
