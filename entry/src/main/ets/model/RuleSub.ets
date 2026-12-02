/**
 * 与 Android RuleSub 实体逐字段对齐的规则订阅。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RuleSub.kt
 * `@Entity(tableName = "ruleSubs")`，`@PrimaryKey val id: Long = System.currentTimeMillis()`，7 列。
 *
 * 结构对齐说明（批1）：本地此前把末列 `update` 折进 `sourceJson`。上游该列就叫 `update`
 * （SQL 关键字，落库时按上游 Room 导出的写法直接写 `update`，不加反引号），
 * 语义是「上次更新时间」，由 `RuleSubDao` 读写。这里改回逐字段声明。
 *
 * `RuleSubType` 四值照抄上游 `RuleSub.kt` 的 object 常量：
 * 0 书源 / 1 订阅源 / 2 替换规则 / 3 自动识别。
 */
export interface RuleSub {
  /** 主键；上游 @PrimaryKey val id: Long = System.currentTimeMillis()。 */
  id: number;
  /** 上游 var name: String = ""。 */
  name: string;
  /** 上游 var url: String = ""。 */
  url: string;
  /** 上游 var type: Int = RuleSubType.BOOK_SOURCE（0）。 */
  type: number;
  /** 上游 var customOrder: Int = 0。 */
  customOrder: number;
  /** 上游 var autoUpdate: Boolean = false。 */
  autoUpdate: boolean;
  /** 上次更新时间；上游 var update: Long = System.currentTimeMillis()。 */
  update: number;
}
