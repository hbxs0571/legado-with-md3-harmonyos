/**
 * 主路由枚举。
 *
 * 对齐上游 `app/src/main/java/io/legado/app/ui/main/MainRoute.kt` 的 sealed class 路由树：
 * 上游每个 `object` / `data class` 对应这里一个枚举值，值即路由名。
 * 拆到独立文件的原因：`model/Book.ets` 是书籍领域模型，路由属于导航层，
 * 混在一起会让任何只想要 `Book` 的模块被迫 import 整棵路由树。
 */

export enum AppRoute {
  HOME = 'home',
  BOOKSHELF = 'bookshelf',
  DISCOVER = 'discover',
  SUBSCRIPTIONS = 'subscriptions',
  SUBSCRIPTION_RULES = 'subscriptionRules',
  SUBSCRIPTION_FAVORITES = 'subscriptionFavorites',
  SUBSCRIPTION_SOURCE_MANAGE = 'subscriptionSourceManage',
  PROFILE = 'profile',
  READER = 'reader',
  CATALOG = 'catalog',
  /**
   * 全屏目录页，对齐上游 `useNewTocSheet` 关闭时走的 `TocScreen`
   * （ReadBookViewModel.kt:190-207 的 openBookNavigation 二分支）。
   * 与 `CATALOG`（阅读页内底部弹层，对应 ReaderBookSheet）是同一份数据的两套呈现。
   */
  CATALOG_FULLSCREEN = 'catalogFullscreen',
  READER_SETTINGS = 'readerSettings',
  READER_SEARCH = 'readerSearch',
  BOOK_INFO = 'bookInfo',
  /** 书籍信息编辑独立成页，从详情页顶栏的编辑按钮进入。 */
  BOOK_INFO_EDIT = 'bookInfoEdit',
  READ_ALOUD_SETTINGS = 'readAloudSettings',
  SEARCH = 'search',
  /** 本地书多选后的导入确认页（批 10 的 :555）。 */
  LOCAL_BOOK_IMPORT = 'localBookImport',
  /** 按给定 exploreUrl 直接看结果的一页，对齐上游 MainRouteExploreShow（MainNavGraph.kt:583-591）。 */
  EXPLORE_SHOW = 'exploreShow',
  PROFILE_SUBPAGE = 'profileSubpage',
  /** 知识库四组页面，对齐上游 MainNavGraph.kt:1490/1557/1574/1653/1670/1683/1700。 */
  BOOK_CHARACTER_LIST = 'bookCharacterList',
  BOOK_CHARACTER_DETAIL = 'bookCharacterDetail',
  BOOK_CHARACTER_NETWORK = 'bookCharacterNetwork',
  BOOK_KNOWLEDGE_LIST = 'bookKnowledgeList',
  BOOK_KNOWLEDGE_DETAIL = 'bookKnowledgeDetail',
  BOOK_EVENT_LIST = 'bookEventList',
  BOOK_EVENT_DETAIL = 'bookEventDetail',
  /**
   * RSS 文章列表（上游 MainRouteRssSort，MainNavGraph.kt:1242）。
   * 只补阅读链路：列表 + 阅读页，源管理/收藏/订阅规则仍走既有入口。
   */
  RSS_ARTICLES = 'rssArticles',
  /** RSS 阅读页（上游 MainRouteRssRead，RssReadRouteScreen.kt）。 */
  RSS_READ = 'rssRead',
  /**
   * RSS 源调试页（上游 `MainRouteRssSourceDebug`，`MainNavKey.kt:68`
   * `data class MainRouteRssSourceDebug(val sourceUrl: String? = null)`）。
   *
   * 入口是订阅源编辑页顶栏的「调试」动作（`RssSourceEditScreen.kt:68` 的 `SaveDebug` →
   * `RssSourceEditEffect.Debug` → `MainNavGraph.kt:486` `onDebug`）。
   */
  RSS_SOURCE_DEBUG = 'rssSourceDebug',
  /**
   * RSS 源编辑页（上游 `MainRouteRssSourceEdit`，`MainNavKey.kt:64`
   * `data class MainRouteRssSourceEdit(val sourceUrl: String? = null)`）。
   *
   * 两个入口都在订阅源管理页：列表行尾的编辑按钮（`RssSourceScreen.kt:392` 的
   * `onClickEdit = { onEditSource(item.source) }`）与默认 FAB（`:291` 的
   * `onAddClick = { onAddSource() }`，sourceUrl 为空表示新建）。保存后上游把
   * `savedSourceUrl` 回传给调用方（`MainNavGraph.kt:472-482`），本地同样带回。
   */
  RSS_SOURCE_EDIT = 'rssSourceEdit',
  /**
   * 远程书籍导入页（上游 MainRouteImportRemote，MainNavGraph.kt:532 的
   * `onNavigateToRemoteImport = { onNavigateToRoute(MainRouteImportRemote) }`）。
   * 入口是书架「更多」菜单第一项「远程书籍」（BookshelfScreen.kt:695）。
   */
  REMOTE_BOOK = 'remoteBook',
  /**
   * 有声书播放页（上游 `MainRouteAudioPlay`，`MainIntent.kt:257` /
   * `MainActivity.createAudioPlayIntent`）。
   *
   * 入口是「书架上点开一本音频书」（上游 `ContextExtensions.kt:77/96`、
   * `FragmentExtensions.kt:60`：`book.isAudio -> createAudioPlayIntent`）。
   */
  AUDIO_PLAY = 'audioPlay'
}

