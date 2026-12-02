/**
 * 与 Android BookCastMemory 实体对齐的「本书角色记忆」。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/BookCastMemory.kt`
 * `@Entity(tableName = "book_cast_memory")`，主键 `bookUrl`。
 *
 * 用途：AI 分配角色时跨章节读写的轻量人物档案（主名｜别名/身份｜人物关系｜声音池）。
 * 只属于本书，不是全局；用于把同一个人的不同称呼（化名、代号、年龄阶段）归并成一个角色，
 * 避免 AI 因称呼不同而重复建档。
 */
export interface BookCastMemory {
  /** 主键；上游 `@PrimaryKey val bookUrl: String`。 */
  bookUrl: string;
  /** 上游 `val memory: String = ""`。 */
  memory: string;
  /** 上游 `val updatedAt: Long = System.currentTimeMillis()`。 */
  updatedAt: number;
}
