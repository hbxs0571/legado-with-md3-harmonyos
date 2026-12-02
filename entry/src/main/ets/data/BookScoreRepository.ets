/**
 * 书评分存储，对齐上游 `ui/book/changesource/ObservableSourceConfig.kt`。
 *
 * 上游用 `SharedPreferences("SourceConfig")`，键是 `"${origin}_${name}_${author}"`，
 * 值是一个 Int（0 = 未置顶，>0 = 已置顶）。`ChangeSourceSearchUseCase.kt:360-366` 的
 * `topSource` / `bottomSource` 就是把它写 1 / 写 0；换源候选列表的排序
 * （`ChangeBookSourceComposeViewModel.kt:361-372 filterResults()`）第一条比较项就是
 * `compareByDescending { ObservableSourceConfig.getBookScore(it) }`。
 *
 * 本地没有 SharedPreferences，用 `LocalPreferencesRepository`（同一份 preferences 库）
 * 承载，键名加前缀 `bookScore_` 以免与换源设置那五个键撞名。
 * 源评分（上游 `SourceConfig.getSourceScore(origin)`，排序第二条）本地尚未实现，
 * 排序时按 0 处理（等价于全部相同，不影响次序）。
 */
import { LocalPreferencesRepository } from './LocalPreferencesRepository';

/** 书评分键前缀，对齐上游 `ObservableSourceConfig.bookScoreKey` 的命名空间。 */
const BOOK_SCORE_PREFIX: string = 'bookScore_';

export class BookScoreRepository {
  /** 上游 `bookScoreKey(origin, name, author)` = `"${origin}_${name}_${author}"`。 */
  private static keyOf(origin: string, name: string, author: string): string {
    return `${BOOK_SCORE_PREFIX}${origin}_${name}_${author}`;
  }

  /** 读书评分；未设置过返回 0（上游 `sp.getInt(key, 0)`）。 */
  static get(origin: string, name: string, author: string): number {
    return LocalPreferencesRepository.getInt(
      BookScoreRepository.keyOf(origin, name, author), 0);
  }

  /** 写书评分并落盘（上游 `setBookScore` → `SourceConfig.setBookScore` + 同步 StateFlow）。 */
  static async set(context: Context, origin: string, name: string, author: string,
    score: number): Promise<void> {
    await LocalPreferencesRepository.putInt(
      context, BookScoreRepository.keyOf(origin, name, author), score);
  }

  /**
   * 置顶 / 取消置顶，对齐上游 `ChangeBookSourceComposeViewModel.kt:541-545 onBookScoreClick`：
   * `topSource(searchBook)`（= 写 1）之后再 `setBookScore(currentScore > 0 ? 0 : 1)`，
   * 净效果就是「当前为 0 则置 1，当前 >0 则清 0」。
   */
  static async toggle(context: Context, origin: string, name: string,
    author: string): Promise<number> {
    const current = BookScoreRepository.get(origin, name, author);
    const next = current > 0 ? 0 : 1;
    await BookScoreRepository.set(context, origin, name, author, next);
    return next;
  }

  /** 置顶，上游 `ChangeSourceSearchUseCase.kt:360-362 topSource` = `setBookScore(…, 1)`。 */
  static async top(context: Context, origin: string, name: string, author: string): Promise<void> {
    await BookScoreRepository.set(context, origin, name, author, 1);
  }

  /** 置底，上游 `ChangeSourceSearchUseCase.kt:364-366 bottomSource` = `setBookScore(…, 0)`。 */
  static async bottom(context: Context, origin: string, name: string,
    author: string): Promise<void> {
    await BookScoreRepository.set(context, origin, name, author, 0);
  }
}
