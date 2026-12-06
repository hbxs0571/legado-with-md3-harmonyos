/**
 * 与 Android RssSource 实体逐字段对齐的 RSS 订阅源。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RssSource.kt
 * `@Entity(tableName = "rssSources", indices = [(Index(value = ["sourceUrl"], unique = true))])`
 *
 * 结构对齐说明（批1）：
 * 本地此前把整条订阅源存成一列 `sourceJson`，只把 5 个标量派生出来。上游是 45 列逐列存储
 * （RSS 的规则字段本身就是 String，不是嵌套对象，所以没有 TypeConverter）。本文件改为逐字段声明。
 *
 * 默认值全部照抄上游实体声明，不要按「更合理」改写：
 * `enabled=true` / `enabledCookieJar=true?` / `singleUrl=false` / `articleStyle=0` / `enableJs=true` /
 * `loadWithBaseUrl=true` / `showWebLog=false` / `lastUpdateTime=0` / `customOrder=0` / `type=0` /
 * `preload=false` / `cacheFirst=false` / `redirectPolicy="ASK_CROSS_ORIGIN"`。
 */
export interface RssSource {
  /** 主键；上游 var sourceUrl: String = ""。 */
  sourceUrl: string;
  /** 上游 var sourceName: String = ""。 */
  sourceName: string;
  /** 上游 var sourceIcon: String = ""。 */
  sourceIcon: string;
  /** 上游 var sourceGroup: String? = null。 */
  sourceGroup?: string | null;
  /** 上游 var sourceComment: String? = null。 */
  sourceComment?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "1") var enabled: Boolean = true。 */
  enabled: boolean;
  /** 上游 var variableComment: String? = null。 */
  variableComment?: string | null;
  /** 上游 override var jsLib: String? = null。 */
  jsLib?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "0") override var enabledCookieJar: Boolean? = true。 */
  enabledCookieJar?: boolean | null;
  /** 上游 override var concurrentRate: String? = null。 */
  concurrentRate?: string | null;
  /** 上游 override var header: String? = null。 */
  header?: string | null;
  /** 上游 override var loginUrl: String? = null。 */
  loginUrl?: string | null;
  /** 上游 override var loginUi: String? = null。 */
  loginUi?: string | null;
  /** 上游 var loginCheckJs: String? = null。 */
  loginCheckJs?: string | null;
  /** 上游 var coverDecodeJs: String? = null。 */
  coverDecodeJs?: string | null;
  /** 分类 URL；上游 var sortUrl: String? = null。 */
  sortUrl?: string | null;
  /** 是否单篇文章；上游 var singleUrl: Boolean = false。 */
  singleUrl: boolean;
  /** 文章样式；上游 @ColumnInfo(defaultValue = "0") var articleStyle: Int = 0。 */
  articleStyle: number;
  /** 列表规则；上游 var ruleArticles: String? = null。 */
  ruleArticles?: string | null;
  /** 下一页规则；上游 var ruleNextPage: String? = null。 */
  ruleNextPage?: string | null;
  /** 标题规则；上游 var ruleTitle: String? = null。 */
  ruleTitle?: string | null;
  /** 发布日期规则；上游 var rulePubDate: String? = null。 */
  rulePubDate?: string | null;
  /** 描述规则；上游 var ruleDescription: String? = null。 */
  ruleDescription?: string | null;
  /** 图片规则；上游 var ruleImage: String? = null。 */
  ruleImage?: string | null;
  /** 链接规则；上游 var ruleLink: String? = null。 */
  ruleLink?: string | null;
  /** 正文规则；上游 var ruleContent: String? = null。 */
  ruleContent?: string | null;
  /** 正文白名单；上游 var contentWhitelist: String? = null。 */
  contentWhitelist?: string | null;
  /** 正文黑名单；上游 var contentBlacklist: String? = null。 */
  contentBlacklist?: string | null;
  /** 上游 var shouldOverrideUrlLoading: String? = null。 */
  shouldOverrideUrlLoading?: string | null;
  /** 上游 var style: String? = null。 */
  style?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "1") var enableJs: Boolean = true。 */
  enableJs: boolean;
  /** 上游 @ColumnInfo(defaultValue = "1") var loadWithBaseUrl: Boolean = true。 */
  loadWithBaseUrl: boolean;
  /** 上游 var injectJs: String? = null。 */
  injectJs?: string | null;
  /** 上游 var preloadJs: String? = null。 */
  preloadJs?: string | null;
  /** 上游 var startHtml: String? = null。 */
  startHtml?: string | null;
  /** 上游 var startStyle: String? = null。 */
  startStyle?: string | null;
  /** 上游 var startJs: String? = null。 */
  startJs?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "0") var showWebLog: Boolean = false。 */
  showWebLog: boolean;
  /** 上游 @ColumnInfo(defaultValue = "0") var lastUpdateTime: Long = 0。 */
  lastUpdateTime: number;
  /** 上游 @ColumnInfo(defaultValue = "0") var customOrder: Int = 0。 */
  customOrder: number;
  /** 上游 @ColumnInfo(defaultValue = "0") var type: Int = 0。 */
  type: number;
  /** 上游 @ColumnInfo(defaultValue = "0") var preload: Boolean = false。 */
  preload: boolean;
  /** 上游 @ColumnInfo(defaultValue = "0") var cacheFirst: Boolean = false。 */
  cacheFirst: boolean;
  /** 上游 var searchUrl: String? = null。 */
  searchUrl?: string | null;
  /** 上游 var redirectPolicy: String = "ASK_CROSS_ORIGIN"。 */
  redirectPolicy: string;
}

/**
 * 造一个只填了 `sourceUrl` 的空壳源，其余字段取上游实体默认值。
 *
 * 对齐上游 `RssSortViewModel.initDataSource`（:45-50）里那一句
 * `rssSource = RssSource(sourceUrl = src)`：库里查不到这个地址时不报错，而是造一个空壳，
 * 这样后续 `sortUrls()` 仍能走「全空退回 `("", sourceUrl)`」的兜底，页面不会因为源缺失而空白。
 */
export function emptyRssSource(sourceUrl: string): RssSource {
  return {
    sourceUrl: sourceUrl,
    sourceName: '',
    sourceIcon: '',
    sourceGroup: null,
    sourceComment: null,
    enabled: true,
    variableComment: null,
    jsLib: null,
    enabledCookieJar: true,
    concurrentRate: null,
    header: null,
    loginUrl: null,
    loginUi: null,
    loginCheckJs: null,
    coverDecodeJs: null,
    sortUrl: null,
    singleUrl: false,
    articleStyle: 0,
    ruleArticles: null,
    ruleNextPage: null,
    ruleTitle: null,
    rulePubDate: null,
    ruleDescription: null,
    ruleImage: null,
    ruleLink: null,
    ruleContent: null,
    contentWhitelist: null,
    contentBlacklist: null,
    shouldOverrideUrlLoading: null,
    style: null,
    enableJs: true,
    loadWithBaseUrl: true,
    injectJs: null,
    preloadJs: null,
    startHtml: null,
    startStyle: null,
    startJs: null,
    showWebLog: false,
    lastUpdateTime: 0,
    customOrder: 0,
    type: 0,
    preload: false,
    cacheFirst: false,
    searchUrl: null,
    redirectPolicy: 'ASK_CROSS_ORIGIN'
  };
}
