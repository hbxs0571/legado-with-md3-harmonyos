// 多源搜索结果合并器（P3）：照上游 SearchBooksUseCase.SearchResultMerger 的四桶口径。
// 同 key（书名+作者）的来源并进 origins；桶内按 origins.size 降序 —— 多源命中排前面。
import { SearchBookItem } from './SourceModels';

/** 合并后的条目：原始条目 + 命中的全部书源 URL。 */
export interface MergedBook {
  book: SearchBookItem;
  origins: string[];
  /** 展示用的来源数（UI 卡片角标）。 */
  originCount: number;
}

/** 单桶：JS Map 保持插入顺序，等价于上游 LinkedHashMap。 */
type Bucket = Map<string, MergedBook>;

export class SearchResultMerger {
  private keyword: string;
  private exactMatch: boolean;
  private equalBooks: Bucket = new Map<string, MergedBook>();
  private tagsBooks: Bucket = new Map<string, MergedBook>();
  private containsBooks: Bucket = new Map<string, MergedBook>();
  private otherBooks: Bucket = new Map<string, MergedBook>();
  /** bookUrl → 所在桶的 key，处理同 URL 跨源重复。 */
  private urlIndex: Map<string, string> = new Map<string, string>();
  /** 结果上限，等价上游 `merger.resultLimitReached`；搜索页用它算 `hasMore`，故对外可读。 */
  static readonly MAX_RESULTS: number = 1000;

  constructor(keyword: string, exactMatch: boolean) {
    this.keyword = keyword.trim().toLocaleLowerCase();
    this.exactMatch = exactMatch;
  }

  /** 四桶归类（对齐上游 classifyBucket :300-315）。返回 null 表示该条被过滤掉。 */
  private classify(book: SearchBookItem): Bucket | null {
    const name = book.name.toLocaleLowerCase();
    const author = book.author.toLocaleLowerCase();
    if (name === this.keyword || author === this.keyword) { return this.equalBooks; }
    const kind = (book.kind ?? '').toLocaleLowerCase();
    if (kind.includes(this.keyword)) { return this.exactMatch ? null : this.tagsBooks; }
    if (name.includes(this.keyword) || author.includes(this.keyword)) {
      return this.exactMatch ? null : this.containsBooks;
    }
    return this.exactMatch ? null : this.otherBooks;
  }

  private static makeKey(book: SearchBookItem): string {
    return book.name + '\u0000' + book.author;
  }

  private static findBucket(buckets: Bucket[], key: string): Bucket | null {
    for (const bucket of buckets) {
      if (bucket.has(key)) { return bucket; }
    }
    return null;
  }

  private allBuckets(): Bucket[] {
    return [this.equalBooks, this.tagsBooks, this.containsBooks, this.otherBooks];
  }

  /** 合并一条结果：同 URL 或同 key 时并进已有条目的 origins。 */
  merge(book: SearchBookItem): void {
    if (book.name.length === 0 && book.bookUrl.length === 0) { return; }
    const buckets = this.allBuckets();
    const existingKey = this.urlIndex.get(book.bookUrl);
    if (existingKey !== undefined) {
      const bucket = SearchResultMerger.findBucket(buckets, existingKey);
      const existing = bucket?.get(existingKey);
      if (bucket !== null && existing !== undefined) {
        SearchResultMerger.addOrigin(existing, book.origin);
        return;
      }
    }
    const target = this.classify(book);
    if (target === null) { return; }
    const key = SearchResultMerger.makeKey(book);
    const current = target.get(key);
    if (current !== undefined) {
      SearchResultMerger.addOrigin(current, book.origin);
      return;
    }
    const merged: MergedBook = { book: book, origins: [book.origin], originCount: 1 };
    target.set(key, merged);
    this.urlIndex.set(book.bookUrl, key);
    this.trimIfNeeded();
  }

  private static addOrigin(target: MergedBook, origin: string): void {
    if (origin.length > 0 && !target.origins.includes(origin)) {
      target.origins.push(origin);
      target.originCount = target.origins.length;
    }
  }

  /**
   * 超过上限时删一条（对齐上游 `trimSearchBooks`，`SearchBooksUseCase.kt:341-347`）。
   *
   * 上游口径是**按优先级从低到高、同级删末条**：
   * `removeLast(otherBooks) ?: removeLast(tagsBooks) ?: removeLowestOrigin(containsBooks) ?: removeLowestOrigin(equalBooks)`。
   * 注意后两个桶删的是**来源数最少**的那条（`minByOrNull { it.value.origins.size }`），不是末条 ——
   * 低优先级桶里「最后进来」的未必最不可靠，而 contains/equal 桶里「来源少」才是真的弱证据。
   */
  private trimIfNeeded(): void {
    if (this.count() <= SearchResultMerger.MAX_RESULTS) { return; }
    if (this.removeLast(this.otherBooks) !== undefined) { return; }
    if (this.removeLast(this.tagsBooks) !== undefined) { return; }
    if (this.removeLowestOrigin(this.containsBooks) !== undefined) { return; }
    this.removeLowestOrigin(this.equalBooks);
  }

  /** 上游 `removeLast(bucket)`：删该桶的**最后一条**（`bucket.keys.lastOrNull()`）。 */
  private removeLast(bucket: Bucket): MergedBook | undefined {
    const keys: string[] = Array.from(bucket.keys());
    if (keys.length === 0) { return undefined; }
    const lastKey: string = keys[keys.length - 1];
    const removed: MergedBook | undefined = bucket.get(lastKey);
    bucket.delete(lastKey);
    if (removed !== undefined) { this.urlIndex.delete(removed.book.bookUrl); }
    return removed;
  }

  /** 上游 `removeLowestOrigin(bucket)`：删该桶里**来源数最少**的一条。 */
  private removeLowestOrigin(bucket: Bucket): MergedBook | undefined {
    let targetKey: string | undefined = undefined;
    let lowest: number = Number.MAX_SAFE_INTEGER;
    for (const entry of Array.from(bucket.entries())) {
      if (entry[1].originCount < lowest) {
        lowest = entry[1].originCount;
        targetKey = entry[0];
      }
    }
    if (targetKey === undefined) { return undefined; }
    const removed: MergedBook | undefined = bucket.get(targetKey);
    bucket.delete(targetKey);
    if (removed !== undefined) { this.urlIndex.delete(removed.book.bookUrl); }
    return removed;
  }

  count(): number {
    let total = 0;
    for (const bucket of this.allBuckets()) { total += bucket.size; }
    return total;
  }

  /** 桶内按来源数降序重排，桶间按 equal→tags→contains→other 拼接。 */
  getSortedList(): MergedBook[] {
    const result: MergedBook[] = [];
    for (const bucket of this.allBuckets()) {
      const items = Array.from(bucket.values());
      items.sort((a: MergedBook, b: MergedBook) => b.originCount - a.originCount);
      for (const item of items) { result.push(item); }
    }
    return result;
  }
}
