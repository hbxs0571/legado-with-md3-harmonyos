export type BookMediaType = 'text' | 'audio' | 'image' | 'webFile';

/** 本地书籍的正文形态。与上游 BookExtensions.kt:74-89 的五个谓词一一对应。 */
export type LocalBookFormat = 'txt' | 'epub' | 'pdf' | 'mobi' | 'umd';

/**
 * 书籍类型位常量，逐位对齐上游 `constant/BookType.kt`。
 *
 * 上游 `Book.type` 是 Int 位掩码，一本书可以同时带多位（例如「文本 + 本地」= 8 | 256）。
 * 数值 >= 8 是与老版本类型（0..3）区分的分界，所以 4（视频）单独一位。
 */
export const BOOK_TYPE_VIDEO: number = 4;        // 0b100
export const BOOK_TYPE_TEXT: number = 8;         // 0b1000
export const BOOK_TYPE_UPDATE_ERROR: number = 16; // 0b10000
export const BOOK_TYPE_AUDIO: number = 32;       // 0b100000
export const BOOK_TYPE_IMAGE: number = 64;       // 0b1000000
export const BOOK_TYPE_WEB_FILE: number = 128;   // 0b10000000
export const BOOK_TYPE_LOCAL: number = 256;      // 0b100000000
export const BOOK_TYPE_ARCHIVE: number = 512;    // 0b1000000000
export const BOOK_TYPE_NOT_SHELF: number = 1024; // 0b100_0000_0000

/** 上游 `BookType.allBookType = text or image or audio or webFile`（232）。 */
export const BOOK_TYPE_ALL: number = BOOK_TYPE_TEXT | BOOK_TYPE_IMAGE | BOOK_TYPE_AUDIO | BOOK_TYPE_WEB_FILE;
/** 上游 `BookType.allBookTypeLocal`（488）。 */
export const BOOK_TYPE_ALL_LOCAL: number = BOOK_TYPE_ALL | BOOK_TYPE_LOCAL;
/** 上游 `BookType.localTag`：本地书的 `Book.origin` 取值。 */
export const BOOK_TYPE_LOCAL_TAG: string = 'loc_book';
/** 上游 `BookType.webDavTag`。 */
export const BOOK_TYPE_WEBDAV_TAG: string = 'webDav::';

/**
 * 上游 `BookSourceExtensions.kt:128-135 getBookType()`：把书源的 bookSourceType
 * 换成书籍的 type 位。
 *
 * `BookSourceType.file`(3) 是「只提供下载服务的网站」，所以同时带 text 与 webFile 两位（136）。
 */
export function bookTypeOfSource(bookSourceType: number): number {
  if (bookSourceType === 3) { return BOOK_TYPE_TEXT | BOOK_TYPE_WEB_FILE; }
  if (bookSourceType === 2) { return BOOK_TYPE_IMAGE; }
  if (bookSourceType === 1) { return BOOK_TYPE_AUDIO; }
  return BOOK_TYPE_TEXT;
}

/** 上游 `BookExtensions.kt:327 isType`：`type and bookType > 0`。 */
export function bookHasType(type: number, bit: number): boolean {
  return (type & bit) > 0;
}

/**
 * 上游 `BookExtensions.kt:295-300 getRemoteUrl()`：从 `origin` 里取出远端地址。
 *
 * 上传到 WebDAV 的本地书，`origin` 形如 `webDav::<远端 URL>`，可能还带
 * `,{"serverID":-1}` 属性段（上游 `CustomUrl.toString()` 的形态）。上游这里
 * 只做前缀剥离、**不剥属性段** —— 属性段由协议层 `WebDav.kt:86` 的
 * `URL(CustomUrl(path).getUrl())` 在建立连接时自动去掉。本地 `lib/WebDav.ets`
 * 直接拿字符串拼请求，所以这里必须顺手把属性段切掉，否则远端路径会带上
 * `,{"serverID":-1}` 这段非 URL 文本。
 */
export function bookRemoteUrl(book: Book): string | undefined {
  const origin = book.origin ?? '';
  if (!origin.startsWith(BOOK_TYPE_WEBDAV_TAG)) { return undefined; }
  const rest = origin.substring(BOOK_TYPE_WEBDAV_TAG.length);
  // 上游 `AnalyzeUrl.kt:799 paramPattern = Regex("\\s*,\\s*(?=\\{)")`：
  // 属性段是「逗号 + JSON 对象」，只在这个形状处切，URL 里正常出现的逗号不受影响。
  const attributeStart = rest.search(/\s*,\s*(?=\{)/);
  return attributeStart >= 0 ? rest.substring(0, attributeStart) : rest;
}

/**
 * 书籍。字段与上游 Book 实体对齐，章节已拆到 chapters 表，
 * 因此这里不再有 chapterTitles / chapterOffsets / chapterVolumes 三个数组。
 */
export interface Book {
  /** 由 bookUrl（本地书就是文件路径）派生：取文件名去掉扩展名。 */
  id: string;
  title: string;
  author: string;
  category: string;
  /** 旧版单分组名称，用于兼容 v1-v12 书架记录。 */
  groupName?: string;
  /** Android Book.group 的位掩码值对应的分组名称集合。 */
  groupNames?: string[];
  chapterIndex?: number;
  chapterProgress?: number;
  lastChapter: string;
  /**
   * 全书阅读进度，百分比范围 0–100。
   * 派生值，不落库：由 BookRepository.readProgress 按章序与章内进度算出。
   */
  progress: number;
  coverUri?: string;
  /** 用户自定义封面的应用内副本路径。 */
  customCoverUri?: string;
  /** 对齐 Android 的文本、音频、图片书籍类型。 */
  bookType?: BookMediaType;
  /**
   * 书籍类型位掩码，逐位对齐上游 `Book.type: Int = BookType.text`（`data/entities/Book.kt:78`）。
   *
   * 与 `bookType` 的分工：`bookType` 是本仓既有的「单一媒体形态」视图，供书架标签、封面、
   * 阅读器分流用；`type` 是上游原样的位掩码，能同时表达「文本 + 本地 + 更新失败」这类组合，
   * 也是 `books.type` 列的直接镜像（读写都按位，见 `BookRepository.bookTypeMask`）。
   * 缺省视为 0（上游老数据 0..3 的「类型未升级」态，见 `BookExtensions.upType`）。
   */
  type?: number;
  /** 对齐 Android 固定书籍类型设置。 */
  fixedType?: boolean;
  contentPath?: string;
  format?: LocalBookFormat;
  chapterCount?: string;
  /** 与 Android Book.imageStyle 同值：DEFAULT / FULL / TEXT / SINGLE。 */
  imageStyle?: string;
  /** 与 Android Book.config.pageAnim 同值：0..5，-1 = 默认（跟随全局）。缺省 = 跟随全局。 */
  pageAnim?: number;
  /** 与 Android Book.config.readSimulating 同值。缺省 false。 */
  readSimulating?: boolean;
  /** 与 Android Book.config.startDate 同值，ISO 日期串 yyyy-MM-dd。 */
  startDate?: string;
  /** 与 Android Book.config.startChapter 同值。 */
  startChapter?: number;
  /** 与 Android Book.config.dailyChapters 同值，上游默认 3。 */
  dailyChapters?: number;
  /** 与 Android Book.config.reSegment 对应，按书启用正文重分段。 */
  reSegment?: boolean;
  /**
   * 超长章节是否自动再拆，对应上游 Book.config.splitLongChapter（Book.kt:485）。
   * **缺省 true**：undefined 不是 false，读用 `!== false`，写只在 false 时落键。
   * 翻这个开关会改变整本书的目录，必须重算目录才生效。
   */
  splitLongChapter?: boolean;
  /**
   * 目录是否倒序，对应上游 `Book.config.reverseToc`（`Book.kt:478`，默认 false）。
   * 上游是书级持久化字段（`Book.kt:242-247 setReverseToc/getReverseToc` 直接写 config），
   * 由目录页「反转目录」菜单项与工具栏切换按钮共用同一个值。
   */
  reverseToc?: boolean;
  /** 上游 Book.delTag 位掩码：hTag=2、rubyTag=4，按书启用 EPUB 正文净化开关。 */
  delTag?: number;
  /**
   * 与 Android Book.config.useReplaceRule 对应，按书覆盖正文净化开关。
   * 不在 readConfig 里存这个字段即为「跟随全局默认」（上游存 null 同理）。
   */
  useReplaceRule?: boolean;
  /** 本地 TXT 当前使用的字符集；为空时按文件 BOM/内容自动识别。 */
  charset?: string;
  description?: string;
  /**
   * 用户自定义简介，对齐上游 `data/entities/Book.kt:72` 的 `customIntro`。
   *
   * 上游展示层走 `getDisplayIntro()`（`:185`）：customIntro 非空就显示它，否则回退 intro。
   * 本地原来没有这个字段，编辑页保存时直接覆盖 description（即 intro），
   * 书源更新简介会把用户的改写冲掉；补上之后写入独立列、展示走 `displayIntroOf()`。
   */
  customIntro?: string;
  /** 用户为书目添加的备注。 */
  remark?: string;
  /** 用户自定义标签，沿用 Android 逗号分隔存储。 */
  customTag?: string;
  androidOriginalPath?: string;
  androidCharacterPosition?: number;
  /**
   * 导入时的源文件名（含扩展名）。上游本地书的 originName 就是它，详情页来源行直接显示；
   * 本地 originName 列被当作 androidOriginalPath 读，所以另存一份，避免动那条语义。
   */
  originFileName?: string;
  /**
   * 导入时源文件的字节大小。上游 upKind() 用 FileDoc.fromFile(bookUrl).size 取它，
   * 本地 bookUrl 指向转出的正文副本，取不到源大小，只能在导入时记下来。
   */
  sourceSize?: number;
  /** 导入时选中的 TXT 章节正则；留空表示沿用旧版默认识别。 */
  tocRule?: string;
  /** 最近一次更新目录的时间戳，对应上游 Book.latestChapterTime。 */
  latestChapterTime?: number;
  /** 最新章节标题，对应上游 Book.latestChapterTitle。 */
  latestChapterTitle?: string;
  /** 刷新目录发现的新章数，对应上游 Book.lastCheckCount。 */
  lastCheckCount?: number;
  /**
   * 是否允许自动更新目录，对应上游 Book.canUpdate（books 表 canUpdate 列，默认 1）。
   * 上游缺省为 true；本地用 !== false 判断，缺省视为允许，避免老数据被当成禁止更新。
   */
  canUpdate?: boolean;
  /**
   * 最近一次检查目录的时间戳，对应上游 Book.lastCheckTime（books 表 lastCheckTime 列）。
   * 批3（r359）接上消费点：自动刷新目录用它做 10 分钟节流，缺省视为「从没查过」。
   */
  lastCheckTime?: number;
  /**
   * 最近一次刷新目录是否出错，对应上游 Book.upError。
   * 上游把它存在 books.type 位掩码的 16 位上（BookType.upError），本地同样按位读写。
   */
  upError?: boolean;
  /**
   * 单本私密标记，对应上游 Book.isPrivate（books 表 isPrivate 列，:294）。
   * 分组级私密标记在 BookGroup 上，两者取并集判定，见 PrivateAccessRepository.isPrivateBook。
   */
  isPrivate?: boolean;
  /** 全书字数（格式化字符串），对应上游 Book.wordCount。 */
  wordCount?: string;
  /** 最后阅读这本书的时间戳，对应上游 Book.durChapterTime。 */
  durChapterTime?: number;
  /**
   * 与 WebDAV 同步阅读进度的时间戳，对应上游 Book.syncTime（books 表 syncTime 列）。
   * 启动批量对齐时用它和远端文件的 lastModify 比：远端不比它新就跳过，
   * 与远端对齐后写成本次时间，避免每次启动重复覆盖。上游写法见 help/AppWebDav.kt:449-480。
   */
  syncTime?: number;
  /** 手动排序序号，对应上游 Book.order；按「手动排序」时使用。 */
  order?: number;
  /** 单独为这本书关闭阅读记录，对应上游 Book.disableReadRecord。 */
  disableReadRecord?: boolean;
  /**
   * 是否本地书。上游 Book 没有这个数据字段，它是 BookExtensions.isLocal 计算属性
   * （origin == 'loc_book' 或 type & 256）。本仓保留该字段仓储层按 origin 回填，
   * 语义与上游计算属性一致：本地书 true、在线书 false。
   */
  isLocal: boolean;
  /** 书源 URL。本地书固定 'loc_book'，在线书为书源 bookSourceUrl（对齐上游 Book.origin）。 */
  origin?: string;
  /** 书源名称（对齐上游 Book.originName）。 */
  originName?: string;
  /**
   * 未上架标记（对齐上游 BookType.notShelf = 0b100_0000_0000，即 type 位 1024）。
   * 批8（:1153 :369）：从搜索结果进详情页看过的书先以该标记落库，
   * 书架、分组计数、本地搜索结果都按「不在架」过滤，直到用户点「放入书架」才清除该位。
   */
  notShelf?: boolean;
  /** 在线书的目录 URL（对齐上游 Book.tocUrl）。本地书该列存章节正则，见 tocRule。 */
  tocUrl?: string;
  /** 分类（对齐上游 Book.kind，与 books 表 kind 列同列）。 */
  kind?: string;
  /**
   * 网页文件的下载直链列表（对应上游 Book.downloadUrls）。
   *
   * 上游 `data/entities/Book.kt:169` 标 @Ignore，不落库，每次进详情页由
   * `BookInfo.kt:171` 从 `ruleBookInfo.downloadUrls` 现取；本地同样不落库，
   * 由 `BookInfoPage` 按需向书源取一次。
   */
  downloadUrls?: string[];
  /**
   * 搜索结果里带过来的详情页 HTML（对应上游 `Book.infoHtml`，`data/entities/Book.kt:161`）。
   *
   * 上游标 `@Ignore` 不落库，只在「搜索结果 → 加书」这一跳里传递：搜索命中的那一页
   * 本身就是详情页时，`BookList.kt:71/:104/:135` 把 body 存进 `SearchBook.infoHtml`，
   * `WebBook.getBookInfoAwait`（`WebBook.kt:251-258`）看到它非空就不再发请求。
   * 本地同样不落库，加完书即可丢弃。
   */
  infoHtml?: string;
  /**
   * 详情页同时充当目录页时的 HTML（对应上游 `Book.tocHtml`，`data/entities/Book.kt:165`）。
   *
   * 上游 `BookInfo.kt:167-168` 在 `tocUrl == baseUrl` 时写入，`@Ignore` 不落库；
   * 目录阶段（`WebBook.kt:330-338`）与正文阶段（`WebBook.kt:410-418`）看到它非空且地址相等时
   * 直接复用，不再重复抓同一页。
   */
  tocHtml?: string;
  /**
   * books.variable 列的原始 JSON 字符串（对应上游 Book.variable）。
   *
   * 上游 `Book.getCustomVariable()` 读 `variableMap["custom"]`、`putCustomVariable()` 写回；
   * 本地保存整条 JSON 原文，写库时由 `BookRepository.buildBookVariable()` 合并
   * 已知字段（delTag / originFileName / sourceSize）后再落库，避免丢未知键。
   */
  variable?: string;
}

/**
 * 展示用简介，对齐上游 `data/entities/Book.kt:185` 的 `Book.getDisplayIntro()`：
 * `if (customIntro.isNullOrEmpty()) intro else customIntro`。
 *
 * 本地 `description` 对应上游 `intro`（书源给的简介），`customIntro` 是用户改写后的值。
 * 编辑页保存时若用户没改动简介，`customIntro` 保持 undefined，展示自然回落到 `description`。
 */
export function displayIntroOf(book: Book): string {
  const custom = book.customIntro;
  if (custom !== undefined && custom.length > 0) { return custom; }
  return book.description ?? '';
}

/**
 * 章节。对应上游 BookChapter 实体与 chapters 表，
 * 章节不再是 Book 的字段，读取时按 bookUrl 从表里查。
 */
export interface BookChapter {
  /** 章节唯一标识，由 originName + index + title 的 MD5 前 16 位合成。 */
  url: string;
  title: string;
  /** 是否为分卷标题；分卷行本身也是目录里的一行。 */
  isVolume: boolean;
  /** 卷层级：卷标题为 0，卷内章节为 1。 */
  tocLevel: number;
  bookUrl: string;
  index: number;
  /** 章节在整本书原始文件里的起始字节偏移；无目录时为 undefined。 */
  start?: number;
  /** 章节结束字节偏移（开区间）。 */
  end?: number;
  /** 格式化后的字数，如「1.2万字」「850字」。 */
  wordCount?: string;
  /** 本章对应的资源路径（相对解压根），纯目录项为空串；写入 chapters.resourceUrl。 */
  resourceUrl?: string;
  /** 本章正文在资源里的起始片段 id（url 的 # 之后部分）；undefined 表示从文件头开始。 */
  startFragmentId?: string;
  /** 本章正文的结束片段 id，由下一章的 startFragmentId 反向写入。 */
  endFragmentId?: string;
  /** 下一章的 url（上游 putVariable("nextUrl", …)）；最后一章为 undefined。 */
  nextUrl?: string;
  /** 是否 VIP 章节（上游 BookChapter.isVip）；章节付费判定要用。 */
  isVip?: boolean;
  /** 是否已购买（上游 BookChapter.isPay）；章节付费判定要用。 */
  isPay?: boolean;
  /**
   * 本章 url 的基准地址，用来把相对 url 拼成绝对地址
   * （上游 `BookChapter.kt:48` `var baseUrl: String = ""`，`getAbsoluteURL(baseUrl, url)`）。
   */
  baseUrl?: string;
  /** 章节标签串（上游 `BookChapter.kt` 的 `tag`），书源规则里 java.put 落的章级标记。 */
  tag?: string;
  /** 段评图标地址（上游 `BookChapter.kt:61` `var reviewImg: String? = null`）；无段评时为空。 */
  reviewImg?: string;
  /**
   * 章节变量的 JSON 串（对应上游 `BookChapter.variable`）。
   *
   * 上游目录阶段逐章 `analyzeRule.setChapter(bookChapter)`（`BookChapterList.kt:232-271`），
   * 章级 `java.put` 落在这一章；正文阶段同一个 chapter 作 ruleData（`WebBook.kt:420-427`），
   * 所以章级变量能跨阶段读到。在线书落库时带上它。
   */
  variable?: string;
}

/**
 * 封面底色。上游 BookCoverModel 从内置封面图里按书名挑一张，
 * 本地没有内置图，改为按书名哈希固定映射到一组底色，保证同一本书每次颜色一致。
 */
export function bookCoverColor(book: Book): string {
  const palette: string[] = [
    '#39424B', '#4A3B52', '#2F4A46', '#4B3B2F', '#3A3F5C',
    '#523B3B', '#37474F', '#4C4A33', '#3D4B3A', '#4A3A4E'
  ];
  const seed = book.title.length > 0 ? book.title : (book.author.length > 0 ? book.author : '书');
  let hash = 0;
  for (let index = 0; index < seed.length; index++) {
    hash = (hash * 31 + seed.charCodeAt(index)) % 100000007;
  }
  return palette[hash % palette.length];
}

/** 封面上的占位文字，取书名首字；上游 BookCoverModel 同样以书名首字作兜底。 */
export function bookCoverMark(book: Book): string {
  return book.title.length > 0 ? book.title.substring(0, 1) : '书';
}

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
   * 远程书籍导入页（上游 MainRouteImportRemote，MainNavGraph.kt:532 的
   * `onNavigateToRemoteImport = { onNavigateToRoute(MainRouteImportRemote) }`）。
   * 入口是书架「更多」菜单第一项「远程书籍」（BookshelfScreen.kt:695）。
   */
  REMOTE_BOOK = 'remoteBook'
}

export enum ProfileRoute {
  BOOK_SOURCE_MANAGE = 'bookSourceManage',
  /** P5 书源编辑页（新建与编辑共用）。 */
  BOOK_SOURCE_EDIT = 'bookSourceEdit',
  REPLACE_RULES = 'replaceRules',
  REPLACE_RULE_EDIT = 'replaceRuleEdit',
  DICTIONARY_RULE_EDIT = 'dictionaryRuleEdit',
  TXT_TOC_RULES = 'txtTocRules',
  /** 目录规则预览页：挑一条规则看它能切出多少章，选中后直接应用到当前书。 */
  TXT_TOC_RULE_PREVIEW = 'txtTocRulePreview',
  DICTIONARY_RULES = 'dictionaryRules',
  HIGHLIGHT_TAG_RULE_EDIT = 'highlightTagRuleEdit',
  HIGHLIGHT_TAG_RULES = 'highlightTagRules',
  AI_CHAT = 'aiChat',
  APP_SETTINGS = 'appSettings',
  APP_THEME_SETTINGS = 'appThemeSettings',
  APP_CUSTOM_THEME = 'appCustomTheme',
  APP_THEME_MANAGE = 'appThemeManage',
  APP_OTHER_SETTINGS = 'appOtherSettings',
  APP_READ_SETTINGS = 'appReadSettings',
  APP_ALOUD_SETTINGS = 'appAloudSettings',
  /** 批8：朗读引擎与音色页（HTTP TTS 源与音色目录管理）。 */
  ALOUD_ENGINE = 'aloudEngine',
  /** 朗读缓存管理页（上游 MainRouteTtsCache -> TtsCacheRouteScreen）。 */
  TTS_CACHE = 'ttsCache',
  /** 多角色识别页（上游 MultiRouteMultiRoleRecognition -> MultiRoleRecognitionRouteScreen）。 */
  MULTI_ROLE_RECOGNITION = 'multiRoleRecognition',
  /** 朗读胶囊设置页（上游 CastCapsuleStyleRouteScreen）。 */
  CAST_CAPSULE_STYLE = 'castCapsuleStyle',
  /** 角色声音池页（上游 MainRouteVoicePool -> VoicePoolRouteScreen）。 */
  VOICE_POOL = 'voicePool',
  /** 背景音乐池页（上游 MainRouteBgmPool -> BgmPoolRouteScreen）。 */
  BGM_POOL = 'bgmPool',
  /** 变声器页（上游 MainRouteVoiceEffect -> VoiceEffectRouteScreen）。 */
  VOICE_EFFECT = 'voiceEffect',
  /** 正则角色管理页（上游 MainRouteRegexCast -> RegexCastRuleRouteScreen）。 */
  REGEX_CAST = 'regexCast',
  /** 人物配音页（上游 MainRouteBookVoiceCasting -> BookVoiceCastingScreen）。 */
  BOOK_VOICE_CASTING = 'bookVoiceCasting',
  APP_COVER_SETTINGS = 'appCoverSettings',
  APP_DOWNLOAD_CACHE_SETTINGS = 'appDownloadCacheSettings',
  APP_BACKUP_SETTINGS = 'appBackupSettings',
  APP_AI_SETTINGS = 'appAiSettings',
  /** AI 服务商配置页（上游 AiProviderEditRouteScreen）。 */
  AI_PROVIDER_EDIT = 'aiProviderEdit',
  APP_TRANSLATION_SETTINGS = 'appTranslationSettings',
  APP_PRIVACY_SETTINGS = 'appPrivacySettings',
  APP_LAB_SETTINGS = 'appLabSettings',
  ALL_BOOKMARKS = 'allBookmarks',
  READ_RECORDS = 'readRecords',
  /** 阅读记录总览页：跨书统计、排行、热力图、读书日历。 */
  READ_RECORD_OVERVIEW = 'readRecordOverview',
  CACHE_MANAGEMENT = 'cacheManagement',
  BOOKSHELF_MANAGE = 'bookshelfManage',
  FILE_MANAGER = 'fileManager',
  PRIVACY_NOTICE = 'privacyNotice',
  OPEN_SOURCE_LICENSE = 'openSourceLicense',
  ABOUT = 'about'
}
