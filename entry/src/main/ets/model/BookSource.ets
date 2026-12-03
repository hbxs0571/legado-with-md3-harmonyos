/**
 * 与 Android BookSource 实体逐字段对齐的书源。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/BookSource.kt
 * `@Entity(tableName = "book_sources", indices = [(Index(value = ["bookSourceUrl"], unique = false))])`
 *
 * 结构对齐说明（批1）：
 * 本地此前把整条书源存成一列 `sourceJson`，其余字段是它的派生列。这与上游的列级结构不一致——
 * 上游 `book_sources` 是 33 列，六个 rule 字段由 `BookSource.Converters`（`BookSource.kt:284-334`）
 * 各自 `GSON.toJson(...)` 存成 TEXT。因此本文件改为逐字段声明，`ruleXxx` 一律是「JSON 文本」，
 * 与上游 Room 列的类型一致：读写时由调用方 `JSON.parse` / `JSON.stringify`，本实体不持有对象。
 *
 * 两处照抄上游的反常之处，不要「修正」：
 * ① `ruleReview` 的转换器在上游是空实现——`reviewRuleToString` 恒返回字符串 `"null"`、
 *    `stringToReviewRule` 恒返回 null（`BookSource.kt:328-333`），所以该列存的一直是 `"null"`。
 * ② `enabledCookieJar` 上游是 `Boolean? = true`（可空布尔），列默认值 0。
 */
export interface BookSource {
  /** 地址，包括 http/https；上游 @PrimaryKey var bookSourceUrl: String = ""。 */
  bookSourceUrl: string;
  /** 名称；上游 var bookSourceName: String = ""。 */
  bookSourceName: string;
  /** 分组；上游 var bookSourceGroup: String? = null。 */
  bookSourceGroup?: string | null;
  /**
   * 类型；上游 @BookSourceType.Type var bookSourceType: Int = 0。
   * 取值对齐 `constant/BookSourceType.kt`：0 文本 / 1 音频 / 2 图片 / 3 文件（只提供下载）/ 4 视频。
   */
  bookSourceType: number;
  /** 详情页 url 正则；上游 var bookUrlPattern: String? = null。 */
  bookUrlPattern?: string | null;
  /** 手动排序编号；上游 @ColumnInfo(defaultValue = "0") var customOrder: Int = 0。 */
  customOrder: number;
  /** 是否启用；上游 @ColumnInfo(defaultValue = "1") var enabled: Boolean = true。 */
  enabled: boolean;
  /** 启用发现；上游 @ColumnInfo(defaultValue = "1") var enabledExplore: Boolean = true。 */
  enabledExplore: boolean;
  /** js 库；上游 override var jsLib: String? = null。 */
  jsLib?: string | null;
  /** 启用 okhttp CookieJar 自动保存 cookie；上游 @ColumnInfo(defaultValue = "0") override var enabledCookieJar: Boolean? = true。 */
  enabledCookieJar?: boolean | null;
  /** 并发率；上游 override var concurrentRate: String? = null。 */
  concurrentRate?: string | null;
  /** 请求头；上游 override var header: String? = null。 */
  header?: string | null;
  /** 登录地址；上游 override var loginUrl: String? = null。 */
  loginUrl?: string | null;
  /** 登录 UI；上游 override var loginUi: String? = null。 */
  loginUi?: string | null;
  /** 登录检测 js；上游 var loginCheckJs: String? = null。 */
  loginCheckJs?: string | null;
  /** 封面解密 js；上游 var coverDecodeJs: String? = null。 */
  coverDecodeJs?: string | null;
  /** 注释；上游 var bookSourceComment: String? = null。 */
  bookSourceComment?: string | null;
  /** 自定义变量说明；上游 var variableComment: String? = null。 */
  variableComment?: string | null;
  /** 最后更新时间，用于排序；上游 var lastUpdateTime: Long = 0。 */
  lastUpdateTime: number;
  /** 响应时间，用于排序；上游 var respondTime: Long = 180000L。 */
  respondTime: number;
  /** 智能排序的权重；上游 var weight: Int = 0。 */
  weight: number;
  /** 发现 url；上游 var exploreUrl: String? = null。 */
  exploreUrl?: string | null;
  /** 发现筛选规则；上游 var exploreScreen: String? = null。 */
  exploreScreen?: string | null;
  /** 发现规则（JSON 文本）；上游 var ruleExplore: ExploreRule? = null，由 TypeConverter 转 TEXT。 */
  ruleExplore?: string | null;
  /** 搜索 url；上游 var searchUrl: String? = null。 */
  searchUrl?: string | null;
  /** 搜索规则（JSON 文本）；上游 var ruleSearch: SearchRule? = null。 */
  ruleSearch?: string | null;
  /** 书籍信息页规则（JSON 文本）；上游 var ruleBookInfo: BookInfoRule? = null。 */
  ruleBookInfo?: string | null;
  /** 目录页规则（JSON 文本）；上游 var ruleToc: TocRule? = null。 */
  ruleToc?: string | null;
  /** 正文页规则（JSON 文本）；上游 var ruleContent: ContentRule? = null。 */
  ruleContent?: string | null;
  /** 段评规则（JSON 文本）；上游 var ruleReview: ReviewRule? = null，但转换器恒写 "null"。 */
  ruleReview?: string | null;
  /** 是否监听事件来执行回调规则；上游 @ColumnInfo(defaultValue = "0") var eventListener: Boolean = false。 */
  eventListener: boolean;
  /** 由书源控制的自定义按钮；上游 @ColumnInfo(defaultValue = "0") var customButton: Boolean = false。 */
  customButton: boolean;
  /** 首页模块定义，JSON 数组；上游 var homepageModules: String? = null。 */
  homepageModules?: string | null;
  /**
   * 运行时临时变量，**不落库**。
   *
   * 上游 `BookSource.kt:110` 的 `private var temporaryVariable: String? = null` 配合
   * `BaseSource.kt:265-271` 的 `getVariable()`：临时变量非空时**优先返回它**，否则才读
   * 持久化的 `sourceVariable_<key>`。用途只有一处 —— `ExploreBooksUseCase.resolveRequest`
   * 里 `base.copy().also { it.setTemporaryVariable(args) }`，把发现页传进来的分类参数灌给
   * 书源 JS（`java.getVariable()` 读得到）。
   *
   * 本地没有 `@Ignore` 概念，但 DAO 的 INSERT 是显式列清单（`BookSourceDao.ets:942` 33 列），
   * 不列它就不会进表，所以加在这里是安全的。
   */
  temporaryVariable?: string | null;
}
