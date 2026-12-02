/**
 * 与 Android BookMarking 实体对齐的「划线与批注」。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/BookMarking.kt`
 * `@Entity(tableName = "book_marks", indices = [(Index(value = ["bookUrl","chapterIndex"]))])`，
 * 主键是字符串 `id`（上游由调用方生成的 UUID 串）。
 *
 * 与本地 `model/ReaderMarking.ets` 的 `ReaderMarking` 区别：本地展示模型用
 * `chapterPosition`/`endPosition`/`selectedText`/`color` 这些扁平字段，
 * 而这张表把位置与样式各自序列化成一列 JSON（`anchorJson`/`styleJson`）——
 * 上游这么设计是为了让锚点算法与渲染样式能独立演进而不动表结构。
 * 两者在仓储边界转换：`anchorJson` 复用上游
 * `io.legado.app.domain.model.TextProcessAnchor`，`styleJson` 复用 `TextProcessStyle`。
 * 表上没有 kind 列 —— 样式即类型，单实线/波浪线/虚线/背景色/字体色全部由 styleJson 表达。
 */
export interface BookMarking {
  /** 主键；上游 `@PrimaryKey val id: String`（UUID 串）。 */
  id: string;
  /** 上游 `val bookUrl: String`。 */
  bookUrl: string;
  /** 上游 `val bookName: String = ""`。 */
  bookName: string;
  /** 上游 `val bookAuthor: String = ""`。 */
  bookAuthor: string;
  /** 上游 `val chapterIndex: Int? = null`，可空（跨章划线时为 null）。 */
  chapterIndex: number | null;
  /** 位置锚点的 JSON 串；上游 `val anchorJson: String`。 */
  anchorJson: string;
  /** 样式 JSON 串；上游 `val styleJson: String? = null`。 */
  styleJson: string | null;
  /** 用户批注；上游 `val note: String = ""`。 */
  note: string;
  /** 上游 `val chapterName: String = ""`。 */
  chapterName: string;
  /** 是否启用；上游 `val enabled: Boolean = true`。 */
  enabled: boolean;
  /** 创建时间戳；上游 `val createdAt: Long`。 */
  createdAt: number;
  /** 最后修改时间戳；上游 `val updatedAt: Long`。 */
  updatedAt: number;
}
