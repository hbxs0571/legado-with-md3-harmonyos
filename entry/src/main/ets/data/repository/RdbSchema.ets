import { relationalStore } from '@kit.ArkData';
import { RdbMigrations } from '../migrations/RdbMigrations';

/**
 * 建表 SQL 与版本管理。
 *
 * 表结构逐列对齐上游 Room 实体（Bookmark.kt / BookMarking.kt / SearchContentHistory.kt），
 * 不添加本地扩展列。上游用 KSP 注解生成建表语句，这里只能手写，
 * 所以列名、类型、默认值都必须照着实体一个字一个字核对。
 *
 * 排序规则：列定义带 COLLATE LOCALES。
 * relationalStore 里注册的规则名是 LOCALES（实测 PRAGMA collation_list = LOCALES/RTRIM/NOCASE/BINARY），
 * 不是 SQLite 文档与上游 Room 写的 LOCALIZED —— 写 LOCALIZED 会报 errno 25。
 * 列定义带上之后，查询里即使漏写 COLLATE 也会按拼音序。
 */
export class RdbSchema {
  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。ZIP 兼容总账批 3 追加五张 G2 表（dictRules / homepage_modules / homepage_custom_sets / highlight_tag_rules / tag_group_rules）后升到 4；httpTTS 数据层追加 `httpTTS` 与 `read_aloud_voices` 两张表及一个唯一索引后升到 5；老库靠 ensure() 里的 IF NOT EXISTS 补齐；books 表补 format 列后升到 6；第七批（server 类）追加 `servers` 表与排序索引后升到 7；第八批（高亮规则边框）给 highlightRules 补 borderColor / borderWidth / borderRadius 三列后升到 8；朗读批 8 给 httpTTS 补 textParam / speedParam / toneParam 三个本地扩展列后升到 9。v10：知识库批追加 `book_character_profiles` / `book_character_relations` / `book_character_events` / `book_knowledge_entries` / `book_outline_nodes` 五张表与其索引（同批 `keyboardAssists` 表也在这次升级里）。v11：备份功能盘查批追加 `search_keywords` 表与其唯一索引（上游 SearchKeyword.kt 的实体表）。v12：探索页批追加 `searchBooks` 表与其 bookUrl 唯一索引、origin 普通索引（上游 SearchBook.kt 的实体表）。v13：RSS 阅读链路批追加 `rssArticles` / `rssReadRecords` 两表与 rssReadRecords 的 origin 索引（上游 RssArticle.kt / RssReadRecord.kt 的实体表）。v13 同批追加 cast 三表（chapter_role_assignments / cast_characters / bgm_scene_marks）与其索引（上游 ChapterRoleAssignment.kt / CastCharacter.kt / BgmSceneMark.kt 的实体表）。v14：云 TTS 批追加 `cloud_tts_engines` 表与其 (provider, enabled) 索引（上游 CloudTtsEngineEntity.kt 的实体表）。v15：音色绑定批追加 `book_voice_bindings` 表与其两个索引（上游 ReadAloudSpeech.kt:48-70 的 BookVoiceBindingEntity）。v16：角色声音池批追加 `voice_pool_groups` / `voice_pools` / `voice_pool_members` 三表与其索引（上游 VoicePoolEntities.kt 的三个实体表；分组可嵌套、池成员是多对多独立表）。v17：背景音乐池批追加 `bgm_pool_groups` / `bgm_pools` / `bgm_pool_members` / `bgm_tracks` 四表与其索引（上游 BgmPoolEntities.kt 的四个实体表；配乐库扁平、池成员多对多、分组可嵌套）。v18：变声器批追加 `voice_effect_presets` 表与其 (enabled, order) 索引（上游 VoiceEffectPreset.kt 的实体表；主键用名字而不是 id，角色表按名字引用，导库换设备后仍认得）。v19：正则角色批追加 `regex_cast_rules` / `regex_cast_groups` 两表与其索引（上游 RegexCastRule.kt / RegexCastGroup.kt 的实体表；规则自增 id、分组用 UUID 且 (parentId, name) 唯一）。v20：AI 助手批追加 `ai_provider_profiles` / `ai_model_profiles` / `ai_chat_conversations` / `ai_chat_messages` / `ai_memory` / `ai_artifacts` / `ai_prompt_presets` / `ai_task_presets` 八张表与其索引（上游 data/entities/ 下八个 AI Room 实体；ai_memory 是复合主键 conversationId + key）。v21：听书音频下载批追加 `read_aloud_audio_downloads` 表与其 bookUrl 索引（上游 ReadAloudAudioDownload.kt 的 Room 实体；复合主键 bookUrl + chapterIndex，files 是本章音频文件名清单）。v22：AI 声道分析批追加 `chapter_speech_analysis` / `chapter_speech_segments` 两表与其索引（上游 data/entities/ReadAloudSpeech.kt:70-130 的两个 Room 实体；分析表主键 id、按 bookUrl + chapterIndex + contentHash + resolverVersion 唯一，片段表主键 id、按 analysisId + paragraphIndex + start + end 唯一）。 */
  /**
   * v23：架构对齐批 1 —— 补齐上游有、本地缺失的四张表
   * （book_cast_memory / caches / cookies / exact_chapter_page_counts）。
   */
  static readonly version: number = 24;

  /** bookmarks：上游 Bookmark.kt，主键 time，索引 (bookName, bookAuthor)。 */
  static readonly createBookmarks: string =
    'CREATE TABLE IF NOT EXISTS bookmarks (' +
    'time INTEGER PRIMARY KEY, ' +
    "bookName TEXT NOT NULL DEFAULT '' COLLATE LOCALES, " +
    "bookAuthor TEXT NOT NULL DEFAULT '' COLLATE LOCALES, " +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    'chapterPos INTEGER NOT NULL DEFAULT 0, ' +
    "chapterName TEXT NOT NULL DEFAULT '', " +
    "bookText TEXT NOT NULL DEFAULT '', " +
    "content TEXT NOT NULL DEFAULT ''" +
    ')';

  static readonly createBookmarksIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bookmarks_bookName_bookAuthor ' +
    'ON bookmarks (bookName, bookAuthor)';

  /**
   * book_marks：上游 BookMarking.kt，主键 id，索引 (bookUrl, chapterIndex)。
   * chapterIndex 可空（上游 Int? = null），anchorJson 必填，styleJson 可空。
   */
  static readonly createBookMarks: string =
    'CREATE TABLE IF NOT EXISTS book_marks (' +
    'id TEXT PRIMARY KEY, ' +
    'bookUrl TEXT NOT NULL, ' +
    "bookName TEXT NOT NULL DEFAULT '' COLLATE LOCALES, " +
    "bookAuthor TEXT NOT NULL DEFAULT '' COLLATE LOCALES, " +
    'chapterIndex INTEGER, ' +
    'anchorJson TEXT NOT NULL, ' +
    'styleJson TEXT, ' +
    "note TEXT NOT NULL DEFAULT '', " +
    "chapterName TEXT NOT NULL DEFAULT '', " +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL, ' +
    'updatedAt INTEGER NOT NULL' +
    ')';

  static readonly createBookMarksIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_marks_bookUrl_chapterIndex ' +
    'ON book_marks (bookUrl, chapterIndex)';

  /**
   * search_content_history：上游 SearchContentHistory.kt，
   * 主键 id AUTOINCREMENT，索引 (bookName, bookAuthor, query) UNIQUE。
   */
  static readonly createSearchContentHistory: string =
    'CREATE TABLE IF NOT EXISTS search_content_history (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'bookName TEXT COLLATE LOCALES, ' +
    'bookAuthor TEXT COLLATE LOCALES, ' +
    "query TEXT NOT NULL DEFAULT '', " +
    'time INTEGER NOT NULL' +
    ')';

  static readonly createSearchContentHistoryIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_search_content_history_bookName_bookAuthor_query ' +
    'ON search_content_history (bookName, bookAuthor, query)';

  /**
   * search_keywords：上游 SearchKeyword.kt（`@Entity(tableName = "search_keywords")`），
   * 主键是关键词本身，另建 word 唯一索引（上游 `indices = [(Index(value = ["word"], unique = true))]`）。
   * 与 search_content_history 不是一回事：后者是阅读页内「本书内搜索」的记录，
   * 这张表是书源搜索框的全局关键词，备份的 searchHistory.json 收的是这张表。
   */
  static readonly createSearchKeywords: string =
    'CREATE TABLE IF NOT EXISTS search_keywords (' +
    "`word` TEXT NOT NULL DEFAULT '', " +
    '`usage` INTEGER NOT NULL DEFAULT 1, ' +
    '`lastUseTime` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`word`))';

  static readonly createSearchKeywordsIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_search_keywords_word ON search_keywords (`word`)';

  /**
   * searchBooks：上游 SearchBook.kt（`@Entity(tableName = "searchBooks")`）。
   * 主键 bookUrl，bookUrl 唯一索引 + origin 普通索引，origin 外键指向 book_sources.bookSourceUrl。
   * 探索页每抓一页就把结果落进来（上游 `SaveSearchBooksUseCase`），换源与封面挑选都靠这张表。
   *
   * 外键在这里只作声明：relationalStore 默认不开 PRAGMA foreign_keys（同 chapters 表），
   * 所以 CASCADE 不会真的级联，删源时由书源仓储自己清这张表。
   */
  static readonly createSearchBooks: string =
    'CREATE TABLE IF NOT EXISTS `searchBooks` (' +
    '`bookUrl` TEXT NOT NULL, ' +
    "`origin` TEXT NOT NULL DEFAULT '', " +
    "`originName` TEXT NOT NULL DEFAULT '', " +
    '`type` INTEGER NOT NULL DEFAULT 8, ' +
    "`name` TEXT NOT NULL DEFAULT '', " +
    "`author` TEXT NOT NULL DEFAULT '', " +
    '`kind` TEXT, ' +
    '`coverUrl` TEXT, ' +
    '`intro` TEXT, ' +
    '`wordCount` TEXT, ' +
    '`latestChapterTitle` TEXT, ' +
    "`tocUrl` TEXT NOT NULL DEFAULT '', " +
    '`time` INTEGER NOT NULL DEFAULT 0, ' +
    '`variable` TEXT, ' +
    '`originOrder` INTEGER NOT NULL DEFAULT 0, ' +
    '`chapterWordCountText` TEXT, ' +
    '`chapterWordCount` INTEGER NOT NULL DEFAULT -1, ' +
    '`respondTime` INTEGER NOT NULL DEFAULT -1, ' +
    'PRIMARY KEY(`bookUrl`), ' +
    'FOREIGN KEY(`origin`) REFERENCES `book_sources`(`bookSourceUrl`) ' +
    'ON UPDATE NO ACTION ON DELETE CASCADE' +
    ')';

  static readonly createSearchBooksIndexBookUrl: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_searchBooks_bookUrl ON `searchBooks` (`bookUrl`)';

  static readonly createSearchBooksIndexOrigin: string =
    'CREATE INDEX IF NOT EXISTS index_searchBooks_origin ON `searchBooks` (`origin`)';

  /**
   * book_groups：上游 BookGroup.kt，主键 groupId，无索引。
   * order 是 SQL 关键字，必须带反引号（上游 Room 生成的语句也带）。
   */
  static readonly createBookGroups: string =
    'CREATE TABLE IF NOT EXISTS `book_groups` (' +
    '`groupId` INTEGER NOT NULL, ' +
    '`groupName` TEXT NOT NULL, ' +
    '`cover` TEXT, ' +
    '`order` INTEGER NOT NULL, ' +
    '`enableRefresh` INTEGER NOT NULL DEFAULT 1, ' +
    '`show` INTEGER NOT NULL DEFAULT 1, ' +
    '`bookSort` INTEGER NOT NULL DEFAULT -1, ' +
    '`isPrivate` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`groupId`)' +
    ')';

  /**
   * replace_rules：上游 ReplaceRule.kt，主键 id AUTOINCREMENT，索引 (id)。
   * group 是 SQL 关键字，必须带反引号。
   * 上游实体字段名是 order，列名是 sortOrder（@ColumnInfo 改名）。
   */
  static readonly createReplaceRules: string =
    'CREATE TABLE IF NOT EXISTS `replace_rules` (' +
    '`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, ' +
    "`name` TEXT NOT NULL DEFAULT '', " +
    '`group` TEXT, ' +
    "`pattern` TEXT NOT NULL DEFAULT '', " +
    "`replacement` TEXT NOT NULL DEFAULT '', " +
    '`scope` TEXT, ' +
    '`scopeTitle` INTEGER NOT NULL DEFAULT 0, ' +
    '`scopeContent` INTEGER NOT NULL DEFAULT 1, ' +
    '`excludeScope` TEXT, ' +
    '`isEnabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`isRegex` INTEGER NOT NULL DEFAULT 1, ' +
    '`timeoutMillisecond` INTEGER NOT NULL DEFAULT 3000, ' +
    '`sortOrder` INTEGER NOT NULL DEFAULT 0' +
    ')';

  static readonly createReplaceRulesIndex: string =
    'CREATE INDEX IF NOT EXISTS `index_replace_rules_id` ON `replace_rules` (`id`)';

  /**
   * txtTocRules：上游 TxtTocRule.kt，主键 id，无索引。
   * id 不是自增（内置规则的 id 为负数，见上游 deleteDefault 的 `where id < 0`）。
   */
  static readonly createTxtTocRules: string =
    'CREATE TABLE IF NOT EXISTS `txtTocRules` (' +
    '`id` INTEGER NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`chapterRule` TEXT NOT NULL, ' +
    '`volumeRule` TEXT NOT NULL, ' +
    '`example` TEXT, ' +
    '`serialNumber` INTEGER NOT NULL, ' +
    '`enable` INTEGER NOT NULL, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  /**
   * highlightRules：上游 HighlightRule.kt，主键 id，无索引。
   * 注意 15 个 REAL 列（含新增的 borderWidth / borderRadius）：读的时候必须用 RdbCodec.real()（内部 getDouble），
   * 用 getLong 会静默截断（实测 0.1 变 0），九宫格边距与字距会全变 0。
   */
  static readonly createHighlightRules: string =
    'CREATE TABLE IF NOT EXISTS `highlightRules` (' +
    '`id` TEXT NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`pattern` TEXT NOT NULL, ' +
    '`sampleText` TEXT NOT NULL, ' +
    '`targetScope` INTEGER NOT NULL, ' +
    '`enabled` INTEGER NOT NULL, ' +
    '`position` INTEGER NOT NULL, ' +
    '`textColor` INTEGER, ' +
    '`bgColor` INTEGER, ' +
    '`underlineMode` INTEGER NOT NULL, ' +
    '`underlineColor` INTEGER, ' +
    '`underlineWidth` REAL NOT NULL, ' +
    '`underlineOffset` REAL NOT NULL, ' +
    '`underlineSvgPath` TEXT, ' +
    '`bgImage` TEXT, ' +
    '`bgImageFit` INTEGER NOT NULL, ' +
    '`bgImageScale` REAL NOT NULL, ' +
    '`configName` TEXT, ' +
    '`fontPath` TEXT, ' +
    '`fontWeight` INTEGER NOT NULL, ' +
    '`isItalic` INTEGER NOT NULL, ' +
    '`fontSizeOffset` INTEGER NOT NULL, ' +
    '`npLeft` REAL NOT NULL, ' +
    '`npRight` REAL NOT NULL, ' +
    '`npTop` REAL NOT NULL, ' +
    '`npBottom` REAL NOT NULL, ' +
    '`manualNineSlice` INTEGER NOT NULL DEFAULT 1, ' +
    '`letterSpacingBefore` REAL NOT NULL DEFAULT 0, ' +
    '`letterSpacingAfter` REAL NOT NULL DEFAULT 0, ' +
    '`lineSpacingTop` REAL NOT NULL DEFAULT 0, ' +
    '`lineSpacingBottom` REAL NOT NULL DEFAULT 0, ' +
    '`bgLengthOffsetLeft` REAL NOT NULL DEFAULT 0, ' +
    '`bgLengthOffsetRight` REAL NOT NULL DEFAULT 0, ' +
    '`borderColor` INTEGER, ' +
    '`borderWidth` REAL NOT NULL DEFAULT 1, ' +
    '`borderRadius` REAL NOT NULL DEFAULT 4, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  /**
   * book_content_processes：上游 BookContentProcess.kt，主键 id，3 条索引。
   * chapterIndex 可空（上游 Int? = null，null 表示整本生效）。
   */
  static readonly createBookContentProcesses: string =
    'CREATE TABLE IF NOT EXISTS `book_content_processes` (' +
    '`id` TEXT NOT NULL, ' +
    '`bookUrl` TEXT NOT NULL, ' +
    '`chapterIndex` INTEGER, ' +
    '`kind` TEXT NOT NULL, ' +
    '`stage` TEXT NOT NULL, ' +
    '`target` TEXT NOT NULL, ' +
    '`anchorJson` TEXT NOT NULL, ' +
    '`actionJson` TEXT NOT NULL, ' +
    '`styleJson` TEXT, ' +
    '`source` TEXT NOT NULL, ' +
    '`aiArtifactId` TEXT, ' +
    '`sourceContentHash` TEXT, ' +
    '`enabled` INTEGER NOT NULL, ' +
    '`sortOrder` INTEGER NOT NULL, ' +
    '`status` INTEGER NOT NULL, ' +
    '`schemaVersion` INTEGER NOT NULL, ' +
    '`createdAt` INTEGER NOT NULL, ' +
    '`updatedAt` INTEGER NOT NULL, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createBookContentProcessesIndex1: string =
    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_bookUrl_chapterIndex_enabled_sortOrder` ' +
    'ON `book_content_processes` (`bookUrl`, `chapterIndex`, `enabled`, `sortOrder`)';

  static readonly createBookContentProcessesIndex2: string =
    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_bookUrl_kind` ' +
    'ON `book_content_processes` (`bookUrl`, `kind`)';

  static readonly createBookContentProcessesIndex3: string =
    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_aiArtifactId` ' +
    'ON `book_content_processes` (`aiArtifactId`)';

  /**
   * books：上游 Book.kt，35 列，主键 bookUrl。
   * 本地书 bookUrl 就是正文文件路径（上游 LocalBook.kt 同样如此）。
   * order 与 group 是 SQL 关键字，整表列名都带反引号（与上游 Room 生成的语句一致）。
   */
  static readonly createBooks: string =
    'CREATE TABLE IF NOT EXISTS `books` (' +
    "`bookUrl` TEXT NOT NULL DEFAULT '', " +
    "`tocUrl` TEXT NOT NULL DEFAULT '', " +
    "`origin` TEXT NOT NULL DEFAULT 'loc_book', " +
    "`originName` TEXT NOT NULL DEFAULT '', " +
    "`name` TEXT NOT NULL DEFAULT '', " +
    "`author` TEXT NOT NULL DEFAULT '', " +
    '`kind` TEXT, ' +
    '`customTag` TEXT, ' +
    '`coverUrl` TEXT, ' +
    '`customCoverUrl` TEXT, ' +
    '`intro` TEXT, ' +
    '`customIntro` TEXT, ' +
    '`remark` TEXT, ' +
    '`charset` TEXT, ' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`group` INTEGER NOT NULL DEFAULT 0, ' +
    '`isPrivate` INTEGER NOT NULL DEFAULT 0, ' +
    '`latestChapterTitle` TEXT, ' +
    '`latestChapterTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`lastCheckTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`lastCheckCount` INTEGER NOT NULL DEFAULT 0, ' +
    '`totalChapterNum` INTEGER NOT NULL DEFAULT 0, ' +
    '`durChapterTitle` TEXT, ' +
    '`durChapterIndex` INTEGER NOT NULL DEFAULT 0, ' +
    '`durChapterPos` INTEGER NOT NULL DEFAULT 0, ' +
    '`durChapterTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`wordCount` TEXT, ' +
    '`canUpdate` INTEGER NOT NULL DEFAULT 1, ' +
    '`disableReadRecord` INTEGER NOT NULL DEFAULT 0, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    '`originOrder` INTEGER NOT NULL DEFAULT 0, ' +
    '`variable` TEXT, ' +
    '`readConfig` TEXT, ' +
    '`syncTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`listIntro` TEXT, ' +
    "`format` TEXT NOT NULL DEFAULT '', " +
    'PRIMARY KEY(`bookUrl`)' +
    ')';

  static readonly createBooksIndexNameAuthor: string =
    'CREATE INDEX IF NOT EXISTS `index_books_name_author` ON `books` (`name`, `author`)';

  static readonly createBooksIndexDurChapterTime: string =
    'CREATE INDEX IF NOT EXISTS `index_books_durChapterTime` ON `books` (`durChapterTime`)';

  /**
   * chapters：上游 BookChapter.kt，18 列，主键 (url, bookUrl)。
   * index / start / end 都是 SQL 关键字，必须带反引号。
   * start / end 是正文里的**字节**偏移（上游 TextFile.kt 用 toByteArray().size 累加）。
   * 外键声明照抄上游，但实测 relationalStore 默认不开 PRAGMA foreign_keys，
   * CASCADE 不会真的执行 —— 删书必须手动删章节行，不能依赖这里。
   */
  static readonly createChapters: string =
    'CREATE TABLE IF NOT EXISTS `chapters` (' +
    '`url` TEXT NOT NULL, ' +
    '`title` TEXT NOT NULL, ' +
    '`isVolume` INTEGER NOT NULL, ' +
    '`tocLevel` INTEGER NOT NULL DEFAULT 0, ' +
    '`baseUrl` TEXT NOT NULL, ' +
    '`bookUrl` TEXT NOT NULL, ' +
    '`index` INTEGER NOT NULL, ' +
    '`isVip` INTEGER NOT NULL, ' +
    '`isPay` INTEGER NOT NULL, ' +
    '`resourceUrl` TEXT, ' +
    '`tag` TEXT, ' +
    '`wordCount` TEXT, ' +
    '`start` INTEGER, ' +
    '`end` INTEGER, ' +
    '`startFragmentId` TEXT, ' +
    '`endFragmentId` TEXT, ' +
    '`variable` TEXT, ' +
    '`reviewImg` TEXT, ' +
    'PRIMARY KEY(`url`, `bookUrl`), ' +
    'FOREIGN KEY(`bookUrl`) REFERENCES `books`(`bookUrl`) ON UPDATE NO ACTION ON DELETE CASCADE' +
    ')';

  static readonly createChaptersIndexBookUrl: string =
    'CREATE INDEX IF NOT EXISTS `index_chapters_bookUrl` ON `chapters` (`bookUrl`)';

  static readonly createChaptersIndexBookUrlIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS `index_chapters_bookUrl_index` ON `chapters` (`bookUrl`, `index`)';

  /**
   * readRecord：上游 ReadRecord.kt，主键 (deviceId, bookName, bookAuthor)。
   * deviceId 本地恒为空串（上游 Restore.kt 的 LOCAL_READ_RECORD_DEVICE_ID = ""）。
   */
  static readonly createReadRecord: string =
    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
    '`deviceId` TEXT NOT NULL, ' +
    '`bookName` TEXT NOT NULL, ' +
    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`lastRead` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)' +
    ')';

  /** readRecordDetail：上游 ReadRecordDetail.kt，主键 (deviceId, bookName, bookAuthor, date)。 */
  static readonly createReadRecordDetail: string =
    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
    '`deviceId` TEXT NOT NULL, ' +
    '`bookName` TEXT NOT NULL, ' +
    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
    '`date` TEXT NOT NULL, ' +
    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`readWords` INTEGER NOT NULL DEFAULT 0, ' +
    '`firstReadTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`lastReadTime` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)' +
    ')';

  /**
   * readRecordSession：上游 ReadRecordSession.kt，主键 id 自增。
   * words 列名是上游原样：它存的是本次阅读所在的章节序号，不是字数。
   */
  static readonly createReadRecordSession: string =
    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
    '`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, ' +
    '`deviceId` TEXT NOT NULL, ' +
    '`bookName` TEXT NOT NULL, ' +
    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
    "`bookUrl` TEXT NOT NULL DEFAULT '', " +
    '`startTime` INTEGER NOT NULL, ' +
    '`endTime` INTEGER NOT NULL, ' +
    '`words` INTEGER NOT NULL' +
    ')';

  // 第四批（ZIP 兼容总账批 3）：G2 五类新表。列名逐字对齐上游 Room 实体，
  // 让 Gson 写出的 JSON 能直接互认；不带 COLLATE LOCALES，因为这些表按整数
  // sortOrder/order 列排序、不需要中文拼音序，避开「未设 locale 时 ORDER BY
  // COLLATE LOCALES 静默返回空结果集」的坑。order 是 SQL 关键字，列名一律加反引号。
  static readonly createDictRules: string =
    'CREATE TABLE IF NOT EXISTS `dictRules` (' +
    '`name` TEXT NOT NULL, ' +
    '`urlRule` TEXT NOT NULL, ' +
    '`showRule` TEXT NOT NULL, ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`sortNumber` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`name`)' +
    ')';

  static readonly createHomepageModules: string =
    'CREATE TABLE IF NOT EXISTS `homepage_modules` (' +
    '`id` TEXT NOT NULL, ' +
    '`sourceUrl` TEXT NOT NULL, ' +
    '`moduleKey` TEXT NOT NULL, ' +
    '`type` TEXT NOT NULL, ' +
    '`title` TEXT NOT NULL, ' +
    '`args` TEXT, ' +
    '`layoutConfig` TEXT, ' +
    '`url` TEXT, ' +
    '`isEnabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`sortOrder` INTEGER NOT NULL DEFAULT 0, ' +
    '`customSetId` TEXT, ' +
    '`isUserCreated` INTEGER NOT NULL DEFAULT 0, ' +
    '`customTitle` TEXT, ' +
    '`customSetTitle` TEXT, ' +
    '`sourceJsonHash` TEXT, ' +
    '`syncedAt` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createHomepageCustomSets: string =
    'CREATE TABLE IF NOT EXISTS `homepage_custom_sets` (' +
    '`id` TEXT NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`sortOrder` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createHighlightTagRules: string =
    'CREATE TABLE IF NOT EXISTS `highlight_tag_rules` (' +
    '`id` INTEGER NOT NULL, ' +
    '`title` TEXT NOT NULL, ' +
    '`pattern` TEXT NOT NULL, ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createTagGroupRules: string =
    'CREATE TABLE IF NOT EXISTS `tag_group_rules` (' +
    '`id` INTEGER NOT NULL, ' +
    '`pattern` TEXT NOT NULL, ' +
    '`groupName` TEXT NOT NULL, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  // 第五批（httpTTS 数据层）：两张表 + 一个唯一索引。列名逐字对齐上游 Room 实体，
  // 让 Gson 写出的 httpTTS.json / httpTtsVoices.json 能直接互认。httpTTS.id 上游
  // 是 Long，用 INTEGER；read_aloud_voices.id 上游是 String，用 TEXT——两处不同，
  // 别抄成一样。唯一索引对齐上游 Index(["engineType","engineId","speakerId"], unique = true)。
  static readonly createHttpTts: string =
    'CREATE TABLE IF NOT EXISTS `httpTTS` (' +
    '`id` INTEGER NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`url` TEXT NOT NULL, ' +
    '`contentType` TEXT, ' +
    '`concurrentRate` TEXT, ' +
    '`loginUrl` TEXT, ' +
    '`loginUi` TEXT, ' +
    '`header` TEXT, ' +
    '`jsLib` TEXT, ' +
    '`enabledCookieJar` INTEGER NOT NULL DEFAULT 0, ' +
    '`loginCheckJs` TEXT, ' +
    '`speed` INTEGER, ' +
    '`synthesisThreadCount` INTEGER NOT NULL DEFAULT 1, ' +
    '`lastUpdateTime` INTEGER NOT NULL DEFAULT 0, ' +
    // 朗读批 8：三个本地扩展列（参数名映射），上游实体无此三列，不进 JSON 导出。
    '`textParam` TEXT NOT NULL DEFAULT \'text\', ' +
    '`speedParam` TEXT NOT NULL DEFAULT \'speed\', ' +
    '`toneParam` TEXT NOT NULL DEFAULT \'tone\', ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createReadAloudVoices: string =
    'CREATE TABLE IF NOT EXISTS `read_aloud_voices` (' +
    '`id` TEXT NOT NULL, ' +
    '`engineType` TEXT NOT NULL, ' +
    '`engineId` TEXT NOT NULL DEFAULT \'\', ' +
    '`speakerId` TEXT NOT NULL DEFAULT \'\', ' +
    '`displayName` TEXT NOT NULL, ' +
    '`traitsJson` TEXT NOT NULL DEFAULT \'[]\', ' +
    '`emotionCatalogJson` TEXT NOT NULL DEFAULT \'[]\', ' +
    '`managedBy` TEXT NOT NULL DEFAULT \'user\', ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`available` INTEGER NOT NULL DEFAULT 1, ' +
    '`excluded` INTEGER NOT NULL DEFAULT 0, ' +
    '`revision` INTEGER NOT NULL DEFAULT 0, ' +
    '`createdAt` INTEGER NOT NULL DEFAULT 0, ' +
    '`updatedAt` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createReadAloudVoicesUniqueIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS `index_read_aloud_voices_engine` ' +
    'ON `read_aloud_voices` (`engineType`, `engineId`, `speakerId`)';

  // v14（云 TTS 批）：一行云引擎配置，逐列对齐上游
  // data/entities/CloudTtsEngineEntity.kt 的 13 列（id/name/provider 无默认值，
  // baseUrl/apiKey/secretKey/region/appId/model 默认空串，optionsJson 默认 "{}"，
  // enabled 默认 1，createdAt/updatedAt 无默认值由写入方给）。
  static readonly createCloudTtsEngines: string =
    'CREATE TABLE IF NOT EXISTS `cloud_tts_engines` (' +
    '`id` TEXT NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`provider` TEXT NOT NULL, ' +
    '`baseUrl` TEXT NOT NULL DEFAULT \'\', ' +
    '`apiKey` TEXT NOT NULL DEFAULT \'\', ' +
    '`secretKey` TEXT NOT NULL DEFAULT \'\', ' +
    '`region` TEXT NOT NULL DEFAULT \'\', ' +
    '`appId` TEXT NOT NULL DEFAULT \'\', ' +
    '`model` TEXT NOT NULL DEFAULT \'\', ' +
    '`optionsJson` TEXT NOT NULL DEFAULT \'{}\', ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`createdAt` INTEGER NOT NULL DEFAULT 0, ' +
    '`updatedAt` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createCloudTtsEnginesProviderIndex: string =
    'CREATE INDEX IF NOT EXISTS `index_cloud_tts_engines_provider` ' +
    'ON `cloud_tts_engines` (`provider`, `enabled`)';

  // v15（音色绑定批）：逐列对齐上游 data/entities/ReadAloudSpeech.kt:48-70 的
  // BookVoiceBindingEntity —— 复合主键 (bookUrl, subjectType, subjectId)，
  // 两个索引 (bookUrl, subjectType) 与 voiceId。这是发音链路读音色的权威来源，
  // 与 cast_characters.voiceId 的关系是「角色行给界面用、绑定行给发音用」，
  // 上游 CastVoicePicker.kt:60-118 把前者镜像到后者。
  static readonly createBookVoiceBindings: string =
    'CREATE TABLE IF NOT EXISTS book_voice_bindings (' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "subjectType TEXT NOT NULL DEFAULT '', " +
    "subjectId TEXT NOT NULL DEFAULT '', " +
    "voiceId TEXT NOT NULL DEFAULT '', " +
    'locked INTEGER NOT NULL DEFAULT 0, ' +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookUrl, subjectType, subjectId))';
  static readonly createBookVoiceBindingsSubjectIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_voice_bindings_bookUrl_subjectType ' +
    'ON book_voice_bindings (bookUrl, subjectType)';
  static readonly createBookVoiceBindingsVoiceIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_voice_bindings_voiceId ' +
    'ON book_voice_bindings (voiceId)';

  // v16（角色声音池批）：三张表逐列对齐上游 data/entities/VoicePoolEntities.kt。
  // 分组是独立实体、可嵌套（parentId 指回本表，空串 = 根层），行为等同文件夹；
  // 池的 groupName 是旧版兼容显示路径（写操作由 VoicePoolStore 同步刷新成 groupId 的路径）；
  // 成员单独一张表而不给 read_aloud_voices 加列，因为音色行会被引擎同步 REPLACE 重建，
  // 成员关系必须与音色行生命周期解耦。
  static readonly createVoicePoolGroups: string =
    'CREATE TABLE IF NOT EXISTS voice_pool_groups (' +
    'id TEXT NOT NULL, ' +
    'name TEXT NOT NULL, ' +
    "parentId TEXT NOT NULL DEFAULT '', " +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createVoicePoolGroupsParentIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_pool_groups_parentId ' +
    'ON voice_pool_groups (parentId)';
  static readonly createVoicePoolGroupsParentNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_voice_pool_groups_parentId_name ' +
    'ON voice_pool_groups (parentId, name)';

  static readonly createVoicePools: string =
    'CREATE TABLE IF NOT EXISTS voice_pools (' +
    'id TEXT NOT NULL, ' +
    'name TEXT NOT NULL, ' +
    "groupId TEXT NOT NULL DEFAULT '', " +
    "groupName TEXT NOT NULL DEFAULT '', " +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'isDefault INTEGER NOT NULL DEFAULT 0, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createVoicePoolsNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_voice_pools_name ON voice_pools (name)';
  static readonly createVoicePoolsGroupOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_pools_groupId_order ON voice_pools (groupId, `order`)';
  static readonly createVoicePoolsGroupNameIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_pools_groupName_name ON voice_pools (groupName, name)';

  static readonly createVoicePoolMembers: string =
    'CREATE TABLE IF NOT EXISTS voice_pool_members (' +
    'poolId TEXT NOT NULL, ' +
    'voiceId TEXT NOT NULL, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'PRIMARY KEY(poolId, voiceId))';
  static readonly createVoicePoolMembersVoiceIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_pool_members_voiceId ' +
    'ON voice_pool_members (voiceId)';
  static readonly createVoicePoolMembersPoolIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_pool_members_poolId ' +
    'ON voice_pool_members (poolId)';

  // v17（背景音乐池批）：四张表逐列对齐上游 data/entities/BgmPoolEntities.kt。
  // 与角色声音池同构（分组可嵌套、池成员多对多独立表），但配乐库本身是扁平一张表：
  // 用户导入的音频复制进应用私有目录，只记副本绝对路径，不记 content uri——
  // uri 权限在部分厂商 ROM 上不可持久化，原文件被删/移动也会让播放直接失败。
  static readonly createBgmPoolGroups: string =
    'CREATE TABLE IF NOT EXISTS bgm_pool_groups (' +
    'id TEXT NOT NULL, ' +
    'name TEXT NOT NULL, ' +
    "parentId TEXT NOT NULL DEFAULT '', " +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createBgmPoolGroupsParentIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_pool_groups_parentId ' +
    'ON bgm_pool_groups (parentId)';
  static readonly createBgmPoolGroupsParentNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_bgm_pool_groups_parentId_name ' +
    'ON bgm_pool_groups (parentId, name)';

  // 注意：bgm_pools 没有 groupName 列（与 voice_pools 不同），分组显示路径由 Store 现查分组树填。
  static readonly createBgmPools: string =
    'CREATE TABLE IF NOT EXISTS bgm_pools (' +
    'id TEXT NOT NULL, ' +
    'name TEXT NOT NULL, ' +
    "groupId TEXT NOT NULL DEFAULT '', " +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createBgmPoolsNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_bgm_pools_name ON bgm_pools (name)';
  static readonly createBgmPoolsGroupOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_pools_groupId_order ON bgm_pools (groupId, `order`)';

  static readonly createBgmPoolMembers: string =
    'CREATE TABLE IF NOT EXISTS bgm_pool_members (' +
    'poolId TEXT NOT NULL, ' +
    'trackId TEXT NOT NULL, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'PRIMARY KEY(poolId, trackId))';
  static readonly createBgmPoolMembersTrackIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_pool_members_trackId ' +
    'ON bgm_pool_members (trackId)';
  static readonly createBgmPoolMembersPoolIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_pool_members_poolId ' +
    'ON bgm_pool_members (poolId)';

  // 配乐库：导入时把音频复制进 externalFiles/bgm，这里只记副本绝对路径与元数据。
  // volume 是「这条曲子自己偏响/偏闷」那一层，实际播放还要乘总音量与段内音量。
  static readonly createBgmTracks: string =
    'CREATE TABLE IF NOT EXISTS bgm_tracks (' +
    'id TEXT NOT NULL, ' +
    'name TEXT NOT NULL, ' +
    'path TEXT NOT NULL, ' +
    'durationMs INTEGER NOT NULL DEFAULT 0, ' +
    'sizeBytes INTEGER NOT NULL DEFAULT 0, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'volume REAL NOT NULL DEFAULT 1.0, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createBgmTracksNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_bgm_tracks_name ON bgm_tracks (name)';

  // 变声器预设（v18）：上游 VoiceEffectPreset.kt。
  // 主键是 name 不是 id —— 角色表里存的就是预设名，导库换设备后仍认得出来；
  // 找不到预设时按「不变声」处理，不会因为一条过期记录让朗读失败。
  static readonly createVoiceEffectPresets: string =
    'CREATE TABLE IF NOT EXISTS voice_effect_presets (' +
    'name TEXT NOT NULL, ' +
    'pitch REAL NOT NULL DEFAULT 1, ' +
    'speed REAL NOT NULL DEFAULT 1, ' +
    'reverbPreset INTEGER NOT NULL DEFAULT 0, ' +
    'metal INTEGER NOT NULL DEFAULT 0, ' +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    'builtin INTEGER NOT NULL DEFAULT 0, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(name))';
  static readonly createVoiceEffectPresetsEnabledOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_voice_effect_presets_enabled_order ' +
    'ON voice_effect_presets (enabled, `order`)';
  // v19：正则角色规则表（上游 RegexCastRule.kt）。id 自增；poolKind 只有 role / bgm 两值；
  // scope / excludeScope 是可空的书名/书源名筛选串（空 = 不限）。
  static readonly createRegexCastRules: string =
    'CREATE TABLE IF NOT EXISTS regex_cast_rules (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
      'name TEXT NOT NULL DEFAULT \'\', ' +
      'pattern TEXT NOT NULL DEFAULT \'\', ' +
      'useRegex INTEGER NOT NULL DEFAULT 1, ' +
      'poolKind TEXT NOT NULL DEFAULT \'role\', ' +
      'poolId TEXT NOT NULL DEFAULT \'\', ' +
      'itemId TEXT NOT NULL DEFAULT \'\', ' +
      'voiceEffect TEXT NOT NULL DEFAULT \'\', ' +
      'groupId TEXT NOT NULL DEFAULT \'\', ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      '\'order\' INTEGER NOT NULL DEFAULT 0, ' +
      'scope TEXT, ' +
      'excludeScope TEXT, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createRegexCastRulesEnabledOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_regex_cast_rules_enabled_order ' +
      'ON regex_cast_rules (enabled, \'order\')';

  static readonly createRegexCastRulesGroupOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_regex_cast_rules_group_order ' +
      'ON regex_cast_rules (groupId, \'order\')';

  // v19：正则角色分组表（上游 RegexCastGroup.kt）。parentId 空串 = 根层；
  // (parentId, name) 唯一——同父同名必须复用本机节点，另起 UUID 会撞唯一索引。
  static readonly createRegexCastGroups: string =
    'CREATE TABLE IF NOT EXISTS regex_cast_groups (' +
      'id TEXT PRIMARY KEY, ' +
      'name TEXT NOT NULL, ' +
      'parentId TEXT NOT NULL DEFAULT \'\', ' +
      '\'order\' INTEGER NOT NULL DEFAULT 0, ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createRegexCastGroupsParentIndex: string =
    'CREATE INDEX IF NOT EXISTS index_regex_cast_groups_parent ON regex_cast_groups (parentId)';

  static readonly createRegexCastGroupsParentNameIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_regex_cast_groups_parent_name ' +
      'ON regex_cast_groups (parentId, name)';

  static readonly createRegexCastGroupsParentOrderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_regex_cast_groups_parent_order ' +
      'ON regex_cast_groups (parentId, \'order\')';

  /** ai_provider_profiles：上游 AiProviderProfile.kt。 */
  static readonly createAiProviderProfiles: string =
    'CREATE TABLE IF NOT EXISTS ai_provider_profiles (' +
      'id TEXT PRIMARY KEY, ' +
      'name TEXT NOT NULL, ' +
      'protocol TEXT NOT NULL, ' +
      'baseUrl TEXT NOT NULL, ' +
      'modelsUrl TEXT, ' +
      'apiKey TEXT NOT NULL DEFAULT \'\', ' +
      'authType TEXT NOT NULL DEFAULT \'bearer\', ' +
      'secretRef TEXT, ' +
      'headersJson TEXT, ' +
      'chatPath TEXT, ' +
      'responsesPath TEXT, ' +
      'messagesPath TEXT, ' +
      'modelsPath TEXT, ' +
      'customHeadersJson TEXT, ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  /** ai_model_profiles：上游 AiModelProfile.kt，索引 providerId。 */
  static readonly createAiModelProfiles: string =
    'CREATE TABLE IF NOT EXISTS ai_model_profiles (' +
      'id TEXT PRIMARY KEY, ' +
      'providerId TEXT NOT NULL, ' +
      'displayName TEXT NOT NULL, ' +
      'modelId TEXT NOT NULL, ' +
      'contextWindow INTEGER NOT NULL DEFAULT 0, ' +
      'maxOutputTokens INTEGER NOT NULL DEFAULT 0, ' +
      'capabilities TEXT NOT NULL DEFAULT \'\', ' +
      'defaultParamsJson TEXT, ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      'sortNumber INTEGER NOT NULL DEFAULT 0, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createAiModelProfilesProviderIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_model_profiles_provider ON ai_model_profiles (providerId)';

  /** ai_chat_conversations：上游 AiChatConversation.kt。 */
  static readonly createAiChatConversations: string =
    'CREATE TABLE IF NOT EXISTS ai_chat_conversations (' +
      'id TEXT PRIMARY KEY, ' +
      'title TEXT NOT NULL, ' +
      'reasoningLevel TEXT NOT NULL DEFAULT \'auto\', ' +
      'modelProfileId TEXT, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  /** ai_chat_messages：上游 AiChatMessage.kt，索引 conversationId + createdAt。 */
  static readonly createAiChatMessages: string =
    'CREATE TABLE IF NOT EXISTS ai_chat_messages (' +
      'id TEXT PRIMARY KEY, ' +
      'conversationId TEXT NOT NULL, ' +
      'role TEXT NOT NULL, ' +
      'partsJson TEXT NOT NULL, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'branchIndex INTEGER NOT NULL DEFAULT 0, ' +
      'isSelected INTEGER NOT NULL DEFAULT 1, ' +
      'parentMessageId TEXT, ' +
      'thinkingDuration INTEGER NOT NULL DEFAULT 0)';

  static readonly createAiChatMessagesConversationIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_chat_messages_conversation ' +
      'ON ai_chat_messages (conversationId, createdAt)';

  /** ai_memory：上游 AiMemory.kt，复合主键 conversationId + key（空串表示全局记忆）。 */
  static readonly createAiMemory: string =
    'CREATE TABLE IF NOT EXISTS ai_memory (' +
      'conversationId TEXT NOT NULL, ' +
      'key TEXT NOT NULL, ' +
      'value TEXT NOT NULL, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
      'PRIMARY KEY (conversationId, key))';

  static readonly createAiMemoryConversationIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_memory_conversation ON ai_memory (conversationId)';

  /** ai_artifacts：上游 AiArtifact.kt，两个索引分别是书内定位与去重键。 */
  static readonly createAiArtifacts: string =
    'CREATE TABLE IF NOT EXISTS ai_artifacts (' +
      'id TEXT PRIMARY KEY, ' +
      'taskType TEXT NOT NULL, ' +
      'bookUrl TEXT NOT NULL, ' +
      'chapterIndex INTEGER, ' +
      'contentHash TEXT NOT NULL, ' +
      'promptHash TEXT NOT NULL, ' +
      'modelProfileId TEXT NOT NULL, ' +
      'status INTEGER NOT NULL DEFAULT 0, ' +
      'output TEXT, ' +
      'errorMessage TEXT, ' +
      'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createAiArtifactsBookIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_artifacts_book ' +
      'ON ai_artifacts (bookUrl, chapterIndex, taskType)';

  static readonly createAiArtifactsHashIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_artifacts_hash ' +
      'ON ai_artifacts (contentHash, promptHash, modelProfileId)';

  /** ai_prompt_presets：上游 AiPromptPreset.kt。 */
  static readonly createAiPromptPresets: string =
    'CREATE TABLE IF NOT EXISTS ai_prompt_presets (' +
      'id TEXT PRIMARY KEY, ' +
      'taskType TEXT NOT NULL, ' +
      'name TEXT NOT NULL, ' +
      'instruction TEXT NOT NULL, ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      'builtIn INTEGER NOT NULL DEFAULT 0, ' +
      'sortNumber INTEGER NOT NULL DEFAULT 0, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createAiPromptPresetsTaskIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_prompt_presets_task ' +
      'ON ai_prompt_presets (taskType, enabled, sortNumber)';

  /** ai_task_presets：上游 AiTaskPreset.kt，两个索引。 */
  static readonly createAiTaskPresets: string =
    'CREATE TABLE IF NOT EXISTS ai_task_presets (' +
      'id TEXT PRIMARY KEY, ' +
      'taskType TEXT NOT NULL, ' +
      'name TEXT NOT NULL, ' +
      'modelProfileId TEXT NOT NULL, ' +
      'promptTemplate TEXT NOT NULL, ' +
      'paramsJson TEXT, ' +
      'chunkPolicyJson TEXT, ' +
      'enabled INTEGER NOT NULL DEFAULT 1, ' +
      'isDefault INTEGER NOT NULL DEFAULT 0, ' +
      'sortNumber INTEGER NOT NULL DEFAULT 0, ' +
      'createdAt INTEGER NOT NULL DEFAULT 0, ' +
      'updatedAt INTEGER NOT NULL DEFAULT 0)';

  static readonly createAiTaskPresetsTaskIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_task_presets_task ON ai_task_presets (taskType)';

  static readonly createAiTaskPresetsModelIndex: string =
    'CREATE INDEX IF NOT EXISTS index_ai_task_presets_model ON ai_task_presets (modelProfileId)';


  // 第六批（ZIP 总账 A 组四类）：无外键依赖，追加在末尾即可。
  //
  // 批1 结构对齐：book_sources 由「7 列 + sourceJson 折叠」改为上游 BookSource.kt 的 33 列。
  // 上游六个 rule 字段（ruleExplore/ruleSearch/ruleBookInfo/ruleToc/ruleContent/ruleReview）
  // 本身就是 @TypeConverter 把 GSON 转成 TEXT 存列的（BookSource.kt:285-330），
  // 所以展开成列正是上游原生结构，不是近似实现。
  // 删掉 sourceJson 列的理由：它与这 33 列构成双份真值，上游 DAO 的
  // `update book_sources set enabled = 0` 只改列、不会同步 JSON，JSON 立刻变脏。
  static readonly createBookSources: string =
    'CREATE TABLE IF NOT EXISTS `book_sources` (' +
    '`bookSourceUrl` TEXT NOT NULL, ' +
    '`bookSourceName` TEXT NOT NULL DEFAULT \'\', ' +
    '`bookSourceGroup` TEXT, ' +
    '`bookSourceType` INTEGER NOT NULL DEFAULT 0, ' +
    '`bookUrlPattern` TEXT, ' +
    '`customOrder` INTEGER NOT NULL DEFAULT 0, ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`enabledExplore` INTEGER NOT NULL DEFAULT 1, ' +
    '`jsLib` TEXT, ' +
    '`enabledCookieJar` INTEGER, ' +
    '`concurrentRate` TEXT, ' +
    '`header` TEXT, ' +
    '`loginUrl` TEXT, ' +
    '`loginUi` TEXT, ' +
    '`loginCheckJs` TEXT, ' +
    '`coverDecodeJs` TEXT, ' +
    '`bookSourceComment` TEXT, ' +
    '`variableComment` TEXT, ' +
    '`lastUpdateTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`respondTime` INTEGER NOT NULL DEFAULT 180000, ' +
    '`weight` INTEGER NOT NULL DEFAULT 0, ' +
    '`exploreUrl` TEXT, ' +
    '`exploreScreen` TEXT, ' +
    '`ruleExplore` TEXT, ' +
    '`searchUrl` TEXT, ' +
    '`ruleSearch` TEXT, ' +
    '`ruleBookInfo` TEXT, ' +
    '`ruleToc` TEXT, ' +
    '`ruleContent` TEXT, ' +
    '`ruleReview` TEXT, ' +
    '`eventListener` INTEGER NOT NULL DEFAULT 0, ' +
    '`customButton` INTEGER NOT NULL DEFAULT 0, ' +
    '`homepageModules` TEXT, ' +
    'PRIMARY KEY(`bookSourceUrl`)' +
    ')';

  static readonly createBookSourcesUrlIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_sources_bookSourceUrl ON `book_sources` (`bookSourceUrl`)';

  // 上游 `data/entities/BookSourcePart.kt` 是 `@DatabaseView("book_sources_part")`，
  // BookSourceDao 有 19 个方法直接查这个视图（列表页只取 11 列，不把六个 rule 大字段捞出来）。
  // 视图列与上游一字不差：hasLoginUrl / hasExploreUrl 是把「非空且非空白」折成布尔。
  // 注意视图在 ensure() 里最后重建（见下方 createViews），不能放进 allStatements：
  // v24 迁移会 RENAME/DROP book_sources，视图引用会跟着漂走或悬空。
  static readonly createBookSourcesPartView: string =
    'CREATE VIEW IF NOT EXISTS `book_sources_part` AS select ' +
    'bookSourceUrl, bookSourceName, bookSourceGroup, customOrder, enabled, enabledExplore, ' +
    '(loginUrl is not null and trim(loginUrl) <> \'\') hasLoginUrl, ' +
    'lastUpdateTime, respondTime, weight, ' +
    '(exploreUrl is not null and trim(exploreUrl) <> \'\') hasExploreUrl ' +
    'from book_sources';

  static readonly dropBookSourcesPartView: string =
    'DROP VIEW IF EXISTS `book_sources_part`';

  // 批1 结构对齐：rssSources 由「6 列 + sourceJson 折叠」改为上游 RssSource.kt 的 45 列。
  // 上游这 45 列全是标量或 String?，没有 @TypeConverter，逐列建即可。
  // 删 sourceJson 的理由同 book_sources：与列构成双份真值。
  static readonly createRssSources: string =
    'CREATE TABLE IF NOT EXISTS `rssSources` (' +
    '`sourceUrl` TEXT NOT NULL, ' +
    '`sourceName` TEXT NOT NULL DEFAULT \'\', ' +
    '`sourceIcon` TEXT NOT NULL DEFAULT \'\', ' +
    '`sourceGroup` TEXT, ' +
    '`sourceComment` TEXT, ' +
    '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
    '`variableComment` TEXT, ' +
    '`jsLib` TEXT, ' +
    '`enabledCookieJar` INTEGER, ' +
    '`concurrentRate` TEXT, ' +
    '`header` TEXT, ' +
    '`loginUrl` TEXT, ' +
    '`loginUi` TEXT, ' +
    '`loginCheckJs` TEXT, ' +
    '`coverDecodeJs` TEXT, ' +
    '`sortUrl` TEXT, ' +
    '`singleUrl` INTEGER NOT NULL DEFAULT 0, ' +
    '`articleStyle` INTEGER NOT NULL DEFAULT 0, ' +
    '`ruleArticles` TEXT, ' +
    '`ruleNextPage` TEXT, ' +
    '`ruleTitle` TEXT, ' +
    '`rulePubDate` TEXT, ' +
    '`ruleDescription` TEXT, ' +
    '`ruleImage` TEXT, ' +
    '`ruleLink` TEXT, ' +
    '`ruleContent` TEXT, ' +
    '`contentWhitelist` TEXT, ' +
    '`contentBlacklist` TEXT, ' +
    '`shouldOverrideUrlLoading` TEXT, ' +
    '`style` TEXT, ' +
    '`enableJs` INTEGER NOT NULL DEFAULT 1, ' +
    '`loadWithBaseUrl` INTEGER NOT NULL DEFAULT 1, ' +
    '`injectJs` TEXT, ' +
    '`preloadJs` TEXT, ' +
    '`startHtml` TEXT, ' +
    '`startStyle` TEXT, ' +
    '`startJs` TEXT, ' +
    '`showWebLog` INTEGER NOT NULL DEFAULT 0, ' +
    '`lastUpdateTime` INTEGER NOT NULL DEFAULT 0, ' +
    '`customOrder` INTEGER NOT NULL DEFAULT 0, ' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`preload` INTEGER NOT NULL DEFAULT 0, ' +
    '`cacheFirst` INTEGER NOT NULL DEFAULT 0, ' +
    '`searchUrl` TEXT, ' +
    "`redirectPolicy` TEXT NOT NULL DEFAULT 'ASK_CROSS_ORIGIN', " +
    'PRIMARY KEY(`sourceUrl`)' +
    ')';

  static readonly createRssSourcesUrlIndex: string =
    'CREATE INDEX IF NOT EXISTS index_rssSources_sourceUrl ON `rssSources` (`sourceUrl`)';

  // 批1 结构对齐：照抄上游 Room 导出的权威 schema（schemas/.../133.json 的 createSql）。
  // 三处此前与上游不一致，已按 schema 纠正：
  // ①列名 `group` 而非 groupName（上游用反引号包裹关键字，可以直接用）；
  // ②title/sort 上游是 NOT NULL 无默认值，本地多写了 DEFAULT ''，去掉；
  // ③删掉 sourceJson 列（与列构成双份真值）。
  static readonly createRssStars: string =
    'CREATE TABLE IF NOT EXISTS `rssStars` (' +
    '`origin` TEXT NOT NULL, ' +
    '`sort` TEXT NOT NULL, ' +
    '`title` TEXT NOT NULL, ' +
    '`starTime` INTEGER NOT NULL, ' +
    '`link` TEXT NOT NULL, ' +
    '`pubDate` TEXT, ' +
    '`description` TEXT, ' +
    '`content` TEXT, ' +
    '`image` TEXT, ' +
    "`group` TEXT NOT NULL DEFAULT '默认分组', " +
    '`variable` TEXT, ' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`durPos` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`origin`, `link`)' +
    ')';

  /**
   * 批8 D 组（RSS 阅读链路）：对齐上游 RssArticle.kt。
   * 批1 按 Room 权威 schema（133.json）纠正三处：①列名 `group` 而非 groupName；
   * ②`order` 是 INTEGER NOT NULL 无默认值；③删掉多余的默认值写法。
   * `read` 列上游标了 @ColumnInfo(defaultValue = "0")，但真值来自左连接 rssReadRecords，
   * 本地同样只建列不用列。
   */
  static readonly createRssArticles: string =
    'CREATE TABLE IF NOT EXISTS `rssArticles` (' +
    '`origin` TEXT NOT NULL, ' +
    '`sort` TEXT NOT NULL, ' +
    '`title` TEXT NOT NULL, ' +
    '`order` INTEGER NOT NULL, ' +
    '`link` TEXT NOT NULL, ' +
    '`pubDate` TEXT, ' +
    '`description` TEXT, ' +
    '`content` TEXT, ' +
    '`image` TEXT, ' +
    "`group` TEXT NOT NULL DEFAULT '默认分组', " +
    '`read` INTEGER NOT NULL, ' +
    '`variable` TEXT, ' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`durPos` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`origin`, `link`, `sort`)' +
    ')';

  /**
   * 批8 D 组：对齐上游 RssReadRecord.kt
   * `@Entity(tableName = "rssReadRecords", indices = [Index(value = ["origin"])])`，主键 record。
   * 索引必须建：`RssArticleDao.flowByOriginSort` 的左连接与按 origin 的记录列表都靠它。
   */
  static readonly createRssReadRecords: string =
    'CREATE TABLE IF NOT EXISTS `rssReadRecords` (' +
    '`record` TEXT NOT NULL, ' +
    '`title` TEXT, ' +
    '`readTime` INTEGER, ' +
    '`read` INTEGER NOT NULL DEFAULT 1, ' +
    '`origin` TEXT NOT NULL DEFAULT \'\', ' +
    '`sort` TEXT NOT NULL DEFAULT \'\', ' +
    '`image` TEXT, ' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`durPos` INTEGER NOT NULL DEFAULT 0, ' +
    '`pubDate` TEXT, ' +
    'PRIMARY KEY(`record`)' +
    ')';
  static readonly createRssReadRecordsIndex: string =
    'CREATE INDEX IF NOT EXISTS index_rssReadRecords_origin ON `rssReadRecords` (`origin`)';

  // 批1 结构对齐：照抄上游 Room 权威 schema（133.json）。
  // 末列上游叫 `update`（不是 sourceJson），且七列全部 NOT NULL 无默认值。
  static readonly createRuleSubs: string =
    'CREATE TABLE IF NOT EXISTS `ruleSubs` (' +
    '`id` INTEGER NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`url` TEXT NOT NULL, ' +
    '`type` INTEGER NOT NULL, ' +
    '`customOrder` INTEGER NOT NULL, ' +
    '`autoUpdate` INTEGER NOT NULL, ' +
    '`update` INTEGER NOT NULL, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  // 第七批（server 类）：servers.json 的 AES 往返需要落库；无外键依赖，追加在末尾即可。
  // id 不加 AUTOINCREMENT：上游由客户端 System.currentTimeMillis() 生成，恢复备份要保留原值，
  // 重新分配会让同一台设备的多条记录互相覆盖。config 不带 NOT NULL：上游是 String?，null 表示尚未配置。
  // 批1 结构对齐：照抄上游 Room 权威 schema（133.json）——`type` 是 TEXT（存枚举名如 WEBDAV），
  // 不是 INTEGER；name/sortNumber 无默认值；没有 sourceJson 列。
  static readonly createServers: string =
    'CREATE TABLE IF NOT EXISTS `servers` (' +
    '`id` INTEGER NOT NULL, ' +
    '`name` TEXT NOT NULL, ' +
    '`type` TEXT NOT NULL, ' +
    '`config` TEXT, ' +
    '`sortNumber` INTEGER NOT NULL, ' +
    'PRIMARY KEY(`id`)' +
    ')';

  static readonly createServersSortIndex: string =
    'CREATE INDEX IF NOT EXISTS `index_servers_sortNumber` ' +
    'ON `servers` (`sortNumber`)';

  // ===== 批8 B 组：知识库五表，逐列照抄上游 BookKnowledge.kt 的 Room 实体 =====
  // 主键 id 是 String（上游 @PrimaryKey val id: String），映射为 TEXT PRIMARY KEY。
  // 可空列（avatarUri / chapterIndex / sourceTextHash / parentId / scope* / start* / end*）不带 NOT NULL。
  // confidence 是 Float → REAL；status / schemaVersion / createdAt / updatedAt 是 Int/Long → INTEGER。
  static readonly createBookCharacterProfiles: string =
    'CREATE TABLE IF NOT EXISTS book_character_profiles (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "name TEXT NOT NULL DEFAULT '', " +
    "aliasesJson TEXT NOT NULL DEFAULT '[]', " +
    'avatarUri TEXT, ' +
    "tagsJson TEXT NOT NULL DEFAULT '[]', " +
    "role TEXT NOT NULL DEFAULT '', " +
    "voiceGender TEXT NOT NULL DEFAULT 'unknown', " +
    "voiceAgeBand TEXT NOT NULL DEFAULT 'unknown', " +
    "personality TEXT NOT NULL DEFAULT '', " +
    "summary TEXT NOT NULL DEFAULT '', " +
    'status INTEGER NOT NULL DEFAULT 1, ' +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createBookCharacterProfilesIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_book_character_profiles_bookUrl_name ' +
    'ON book_character_profiles (bookUrl, name)';
  static readonly createBookCharacterProfilesUpdatedIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_character_profiles_bookUrl_updatedAt ' +
    'ON book_character_profiles (bookUrl, updatedAt)';

  static readonly createBookCharacterEvents: string =
    'CREATE TABLE IF NOT EXISTS book_character_events (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "characterId TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER, ' +
    "chapterTitle TEXT NOT NULL DEFAULT '', " +
    "eventTimeText TEXT NOT NULL DEFAULT '', " +
    "content TEXT NOT NULL DEFAULT '', " +
    'importance INTEGER NOT NULL DEFAULT 0, ' +
    'sourceTextHash TEXT, ' +
    "evidenceJson TEXT NOT NULL DEFAULT '[]', " +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createBookCharacterEventsIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_character_events_bookUrl_characterId_chapterIndex ' +
    'ON book_character_events (bookUrl, characterId, chapterIndex)';
  static readonly createBookCharacterEventsChapterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_character_events_bookUrl_chapterIndex ' +
    'ON book_character_events (bookUrl, chapterIndex)';

  static readonly createBookCharacterRelations: string =
    'CREATE TABLE IF NOT EXISTS book_character_relations (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "fromCharacterId TEXT NOT NULL DEFAULT '', " +
    "toCharacterId TEXT NOT NULL DEFAULT '', " +
    "relationType TEXT NOT NULL DEFAULT '', " +
    "summary TEXT NOT NULL DEFAULT '', " +
    "attitude TEXT NOT NULL DEFAULT '', " +
    "evidenceJson TEXT NOT NULL DEFAULT '[]', " +
    'chapterIndex INTEGER, ' +
    'status INTEGER NOT NULL DEFAULT 1, ' +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createBookCharacterRelationsIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_book_character_relations_bookUrl_from_to ' +
    'ON book_character_relations (bookUrl, fromCharacterId, toCharacterId)';
  static readonly createBookCharacterRelationsFromIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_character_relations_bookUrl_fromCharacterId ' +
    'ON book_character_relations (bookUrl, fromCharacterId)';
  static readonly createBookCharacterRelationsToIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_character_relations_bookUrl_toCharacterId ' +
    'ON book_character_relations (bookUrl, toCharacterId)';

  static readonly createBookKnowledgeEntries: string =
    'CREATE TABLE IF NOT EXISTS book_knowledge_entries (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "type TEXT NOT NULL DEFAULT '', " +
    "title TEXT NOT NULL DEFAULT '', " +
    "keywordsJson TEXT NOT NULL DEFAULT '[]', " +
    "content TEXT NOT NULL DEFAULT '', " +
    'scopeStartChapter INTEGER, ' +
    'scopeEndChapter INTEGER, ' +
    'priority INTEGER NOT NULL DEFAULT 0, ' +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    "evidenceJson TEXT NOT NULL DEFAULT '[]', " +
    'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createBookKnowledgeEntriesIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_knowledge_entries_bookUrl_type_priority ' +
    'ON book_knowledge_entries (bookUrl, type, priority)';
  static readonly createBookKnowledgeEntriesTitleIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_knowledge_entries_bookUrl_title ' +
    'ON book_knowledge_entries (bookUrl, title)';

  static readonly createBookOutlineNodes: string =
    'CREATE TABLE IF NOT EXISTS book_outline_nodes (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'parentId TEXT, ' +
    "nodeType TEXT NOT NULL DEFAULT '', " +
    "title TEXT NOT NULL DEFAULT '', " +
    "summary TEXT NOT NULL DEFAULT '', " +
    'startChapterIndex INTEGER, ' +
    'endChapterIndex INTEGER, ' +
    '`order` INTEGER NOT NULL DEFAULT 0, ' +
    "source TEXT NOT NULL DEFAULT 'user', " +
    'confidence REAL NOT NULL DEFAULT 1, ' +
    'schemaVersion INTEGER NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createBookOutlineNodesIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_outline_nodes_bookUrl_nodeType_scope ' +
    'ON book_outline_nodes (bookUrl, nodeType, startChapterIndex, endChapterIndex)';
  static readonly createBookOutlineNodesParentIndex: string =
    'CREATE INDEX IF NOT EXISTS index_book_outline_nodes_bookUrl_parent_order ' +
    'ON book_outline_nodes (bookUrl, parentId, `order`)';

  /**
   * 批8 C 组（:922）：书源/文本规则编辑页键盘上方的快捷符号配置。
   * 与上游 KeyboardAssist.kt 一致，主键是复合的 (type, key)——这是全库唯一不用 id 的表，
   * 漏掉复合主键会建出重键表，恢复时同键多行会被 REPLACE 静默覆盖。
   * type：0 = txt 规则，1 = 书源规则；本地默认 32 条 type 均为 0（上游 JSON 无 type 字段，取默认值）。
   */
  static readonly createKeyboardAssists: string =
    'CREATE TABLE IF NOT EXISTS `keyboardAssists` (' +
    '`type` INTEGER NOT NULL DEFAULT 0, ' +
    '`key` TEXT NOT NULL DEFAULT \'\', ' +
    '`value` TEXT NOT NULL DEFAULT \'\', ' +
    '`serialNo` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`type`, `key`))';

  /**
   * cast 三表：角色演出（配音分配、配音角色、配乐场景）。
   * 逐列对齐上游 ChapterRoleAssignment.kt / CastCharacter.kt / BgmSceneMark.kt，
   * 主键与索引也照抄 @Entity 的 primaryKeys / indices 声明。
   * chapter_role_assignments 的 quoteOrdinal 是「章内开引号序号」，
   * 与 BgmSceneMark.paragraphOrdinal（正文段落序号）一样都是注入后的语义坐标。
   */
  static readonly createChapterRoleAssignments: string =
    'CREATE TABLE IF NOT EXISTS chapter_role_assignments (' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    'quoteOrdinal INTEGER NOT NULL DEFAULT 0, ' +
    "characterId TEXT NOT NULL DEFAULT '', " +
    "characterName TEXT NOT NULL DEFAULT '', " +
    "voicePoolLabel TEXT NOT NULL DEFAULT '', " +
    "voiceEffect TEXT NOT NULL DEFAULT '', " +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookUrl, chapterIndex, quoteOrdinal))';
  static readonly createChapterRoleAssignmentsChapterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_chapter_role_assignments_bookUrl_chapterIndex ' +
    'ON chapter_role_assignments (bookUrl, chapterIndex)';
  static readonly createChapterRoleAssignmentsCharacterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_chapter_role_assignments_characterId ' +
    'ON chapter_role_assignments (characterId)';

  static readonly createCastCharacters: string =
    'CREATE TABLE IF NOT EXISTS cast_characters (' +
    'id TEXT PRIMARY KEY, ' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    "name TEXT NOT NULL DEFAULT '', " +
    "poolLabel TEXT NOT NULL DEFAULT '', " +
    "voiceId TEXT NOT NULL DEFAULT '', " +
    "voiceEffect TEXT NOT NULL DEFAULT '', " +
    'sortOrder INTEGER NOT NULL DEFAULT 0, ' +
    "bubbleRuleJson TEXT NOT NULL DEFAULT '', " +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0' +
    ')';
  static readonly createCastCharactersIdentityIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_cast_characters_bookUrl_name_poolLabel ' +
    'ON cast_characters (bookUrl, name, poolLabel)';
  static readonly createCastCharactersBookIndex: string =
    'CREATE INDEX IF NOT EXISTS index_cast_characters_bookUrl ' +
    'ON cast_characters (bookUrl)';

  static readonly createBgmSceneMarks: string =
    'CREATE TABLE IF NOT EXISTS bgm_scene_marks (' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    'paragraphOrdinal INTEGER NOT NULL DEFAULT 0, ' +
    "poolName TEXT NOT NULL DEFAULT '', " +
    "trackName TEXT NOT NULL DEFAULT '', " +
    'enabled INTEGER NOT NULL DEFAULT 1, ' +
    'volume REAL NOT NULL DEFAULT 1, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookUrl, chapterIndex, paragraphOrdinal))';
  static readonly createBgmSceneMarksChapterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_scene_marks_bookUrl_chapterIndex ' +
    'ON bgm_scene_marks (bookUrl, chapterIndex)';
  static readonly createBgmSceneMarksBookIndex: string =
    'CREATE INDEX IF NOT EXISTS index_bgm_scene_marks_bookUrl ' +
    'ON bgm_scene_marks (bookUrl)';

  /**
   * 听书音频下载记录，对齐上游 `data/entities/ReadAloudAudioDownload.kt` 的 Room 实体：
   * 音频文件本身落在 `filesDir/readAloudAudio/<书的 md5>/` 下，文件名的算法与朗读缓存
   * 完全一致（引擎 + 语速 + 句子文本的 md5），所以朗读时只要在这两个目录里找到同名
   * 文件就直接播，不再联网合成。
   *
   * `files` 是这一章用到的文件名清单（逗号分隔）。文件名是内容哈希，反推不出「哪一章
   * 产出了哪些文件」，不记下来就没法把一章干净地删掉；顺带它就是「这一章下载了几句」。
   */
  static readonly createReadAloudAudioDownloads: string =
    'CREATE TABLE IF NOT EXISTS read_aloud_audio_downloads (' +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    "title TEXT NOT NULL DEFAULT '', " +
    "files TEXT NOT NULL DEFAULT '', " +
    'createTime INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookUrl, chapterIndex))';
  static readonly createReadAloudAudioDownloadsBookIndex: string =
    'CREATE INDEX IF NOT EXISTS index_read_aloud_audio_downloads_bookUrl ' +
    'ON read_aloud_audio_downloads (bookUrl)';

  /**
   * 章节朗读分析结果（v22）。上游 data/entities/ReadAloudSpeech.kt:70-92 的
   * ChapterSpeechAnalysisEntity：一次分析 = 一条记录，键是「书 + 章 + 正文指纹 + 分片器版本」，
   * 换分片方式或正文变动都会换 resolverVersion / contentHash 从而自然失效。
   */
  static readonly createChapterSpeechAnalysis: string =
    'CREATE TABLE IF NOT EXISTS chapter_speech_analysis (' +
    "id TEXT NOT NULL DEFAULT '', " +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    "contentHash TEXT NOT NULL DEFAULT '', " +
    "resolverVersion TEXT NOT NULL DEFAULT '', " +
    "characterRevision TEXT NOT NULL DEFAULT '', " +
    "status TEXT NOT NULL DEFAULT 'pending', " +
    "error TEXT NOT NULL DEFAULT '', " +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createChapterSpeechAnalysisIdentityIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_chapter_speech_analysis_identity ' +
    'ON chapter_speech_analysis (bookUrl, chapterIndex, contentHash, resolverVersion)';
  static readonly createChapterSpeechAnalysisChapterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_chapter_speech_analysis_chapter ' +
    'ON chapter_speech_analysis (bookUrl, chapterIndex, updatedAt)';

  /**
   * 章节朗读分析产出的片段（v22），一个分析对应多条。上游
   * data/entities/ReadAloudSpeech.kt:94-130 的 ChapterSpeechSegmentEntity。
   * 一行的 id 由 analysisId + 段落号 + 起止偏移拼成，重算同一次分析时覆盖写。
   */
  static readonly createChapterSpeechSegments: string =
    'CREATE TABLE IF NOT EXISTS chapter_speech_segments (' +
    "id TEXT NOT NULL DEFAULT '', " +
    "analysisId TEXT NOT NULL DEFAULT '', " +
    "bookUrl TEXT NOT NULL DEFAULT '', " +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    'paragraphIndex INTEGER NOT NULL DEFAULT 0, ' +
    "start INTEGER NOT NULL DEFAULT 0, " +
    // end 是 SQLite 关键字（CASE ... END），列名必须加双引号；start 不受影响。
    '"end" INTEGER NOT NULL DEFAULT 0, ' +
    'chapterPosition INTEGER NOT NULL DEFAULT 0, ' +
    "text TEXT NOT NULL DEFAULT '', " +
    "roleType TEXT NOT NULL DEFAULT 'narrator', " +
    'characterId TEXT, ' +
    "characterName TEXT NOT NULL DEFAULT '', " +
    "emotion TEXT NOT NULL DEFAULT '', " +
    'confidence REAL NOT NULL DEFAULT 0, ' +
    "source TEXT NOT NULL DEFAULT 'rule', " +
    'userLocked INTEGER NOT NULL DEFAULT 0, ' +
    'createdAt INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(id))';
  static readonly createChapterSpeechSegmentsIdentityIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_chapter_speech_segments_identity ' +
    'ON chapter_speech_segments (analysisId, paragraphIndex, start, "end")';
  static readonly createChapterSpeechSegmentsChapterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_chapter_speech_segments_chapter ' +
    'ON chapter_speech_segments (bookUrl, chapterIndex, paragraphIndex)';
  static readonly createChapterSpeechSegmentsCharacterIndex: string =
    'CREATE INDEX IF NOT EXISTS index_chapter_speech_segments_characterId ' +
    'ON chapter_speech_segments (characterId)';

  /** 全部建表语句，按依赖顺序排列。 */
  // ===== v23：补齐上游有、本地缺失的四张表（架构对齐批 1） =====
  // 这四张表上游 AppDatabase.kt 里都有，本地此前一直没建，导致四处功能被迫降级：
  //   1) book_cast_memory 缺表 → 朗读角色演出档案恒为空（ReadAloudCueRouter.ets:147 明写「本地没有该表」）
  //   2) caches 缺表        → 书源变量缓存与登录态只能另起 preferences 文件（CoverRuleRepository.ets:16）
  //   3) cookies 缺表       → WebDAV / 书源 Cookie 无处持久化
  //   4) exact_chapter_page_counts 缺表 → 精确翻页缓存无法落盘，每次重排都要重算

  /**
   * book_cast_memory：上游 BookCastMemory.kt（`@Entity(tableName = "book_cast_memory")`）。
   * 主键 bookUrl（一本书一条），memory 是 AI 维护的人物档案文本，updatedAt 为回写时间。
   */
  static readonly createBookCastMemory: string =
    'CREATE TABLE IF NOT EXISTS book_cast_memory (' +
    'bookUrl TEXT NOT NULL, ' +
    "memory TEXT NOT NULL DEFAULT '', " +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookUrl))';

  /**
   * caches：上游 Cache.kt（`@Entity(tableName = "caches", indices = [(Index(value = ["key"], unique = true))])`）。
   * `key` 是 SQLite 保留字，必须反引号。value 可空（上游 String? = null），deadline 0 表示永不过期。
   */
  static readonly createCaches: string =
    'CREATE TABLE IF NOT EXISTS caches (' +
    '`key` TEXT NOT NULL, ' +
    '`value` TEXT, ' +
    '`deadline` INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(`key`))';

  static readonly createCachesKeyIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_caches_key ON caches (`key`)';

  /**
   * cookies：上游 Cookie.kt（`@Entity(tableName = "cookies", indices = [(Index(value = ["url"], unique = true))])`）。
   * url 作主键；含 `|` 的行是 OkHttp 的 CookieJar 记录，与书源自定义 Cookie 共表。
   */
  static readonly createCookies: string =
    'CREATE TABLE IF NOT EXISTS cookies (' +
    'url TEXT NOT NULL, ' +
    "cookie TEXT NOT NULL DEFAULT '', " +
    'PRIMARY KEY(url))';

  static readonly createCookiesUrlIndex: string =
    'CREATE UNIQUE INDEX IF NOT EXISTS index_cookies_url ON cookies (url)';

  /**
   * exact_chapter_page_counts：上游 ExactChapterPageCountEntity.kt。
   * 复合主键 (bookId, chapterId, layoutSignature)，索引 (bookId, layoutSignature)，
   * 外键 bookId → books.bookUrl 且 CASCADE。relationalStore 默认不开 PRAGMA foreign_keys，
   * 所以外键只作声明（同 chapters / searchBooks 的处理），级联删除由调用方保证。
   */
  static readonly createExactChapterPageCounts: string =
    'CREATE TABLE IF NOT EXISTS exact_chapter_page_counts (' +
    'bookId TEXT NOT NULL, ' +
    'chapterId TEXT NOT NULL, ' +
    'chapterIndex INTEGER NOT NULL DEFAULT 0, ' +
    'contentHash INTEGER NOT NULL DEFAULT 0, ' +
    'layoutSignature INTEGER NOT NULL DEFAULT 0, ' +
    'engineVersion INTEGER NOT NULL DEFAULT 0, ' +
    'pageCount INTEGER NOT NULL DEFAULT 0, ' +
    'updatedAt INTEGER NOT NULL DEFAULT 0, ' +
    'PRIMARY KEY(bookId, chapterId, layoutSignature))';

  static readonly createExactChapterPageCountsLayoutIndex: string =
    'CREATE INDEX IF NOT EXISTS index_exact_chapter_page_counts_bookId_layoutSignature ' +
    'ON exact_chapter_page_counts (bookId, layoutSignature)';

  private static readonly allStatements: string[] = [
    RdbSchema.createBookmarks,
    RdbSchema.createBookmarksIndex,
    RdbSchema.createBookMarks,
    RdbSchema.createBookMarksIndex,
    RdbSchema.createSearchContentHistory,
    RdbSchema.createSearchContentHistoryIndex,
    RdbSchema.createBookGroups,
    RdbSchema.createReplaceRules,
    RdbSchema.createReplaceRulesIndex,
    RdbSchema.createTxtTocRules,
    RdbSchema.createHighlightRules,
    RdbSchema.createBookContentProcesses,
    RdbSchema.createBookContentProcessesIndex1,
    RdbSchema.createBookContentProcessesIndex2,
    RdbSchema.createBookContentProcessesIndex3,
    // 第三批：books 必须在 chapters 之前，chapters 的外键指向 books
    RdbSchema.createBooks,
    RdbSchema.createBooksIndexNameAuthor,
    RdbSchema.createBooksIndexDurChapterTime,
    RdbSchema.createChapters,
    RdbSchema.createChaptersIndexBookUrl,
    RdbSchema.createChaptersIndexBookUrlIndex,
    RdbSchema.createReadRecord,
    RdbSchema.createReadRecordDetail,
    RdbSchema.createReadRecordSession,
    // 第四批（ZIP 兼容总账批 3）：G2 五类新表，无外键依赖，追加在末尾即可
    RdbSchema.createDictRules,
    RdbSchema.createHomepageModules,
    RdbSchema.createHomepageCustomSets,
    RdbSchema.createHighlightTagRules,
    RdbSchema.createTagGroupRules,
    // 第五批（httpTTS 数据层）：索引必须排在表之后，其余无外键依赖，追加在末尾即可
    RdbSchema.createHttpTts,
    RdbSchema.createReadAloudVoices,
    RdbSchema.createReadAloudVoicesUniqueIndex,
    // 第六批（A 组四类数据层）：无外键依赖，追加在末尾即可
    RdbSchema.createBookSources,
    RdbSchema.createBookSourcesUrlIndex,
    RdbSchema.createRssSources,
    RdbSchema.createRssSourcesUrlIndex,
    RdbSchema.createRssStars,
    // 批8 D 组：RSS 阅读链路两表；索引排在表之后
    RdbSchema.createRssArticles,
    RdbSchema.createRssReadRecords,
    RdbSchema.createRssReadRecordsIndex,
    RdbSchema.createRuleSubs,
    // 第七批（server 类）：无外键依赖，追加在末尾即可
    RdbSchema.createServers,
    RdbSchema.createServersSortIndex,
    // 批8 B 组：知识库五表与其索引；无外键依赖，索引排在表之后
    RdbSchema.createBookCharacterProfiles,
    RdbSchema.createBookCharacterProfilesIndex,
    RdbSchema.createBookCharacterProfilesUpdatedIndex,
    RdbSchema.createBookCharacterEvents,
    RdbSchema.createBookCharacterEventsIndex,
    RdbSchema.createBookCharacterEventsChapterIndex,
    RdbSchema.createBookCharacterRelations,
    RdbSchema.createBookCharacterRelationsIndex,
    RdbSchema.createBookCharacterRelationsFromIndex,
    RdbSchema.createBookCharacterRelationsToIndex,
    RdbSchema.createBookKnowledgeEntries,
    RdbSchema.createBookKnowledgeEntriesIndex,
    RdbSchema.createBookKnowledgeEntriesTitleIndex,
    RdbSchema.createBookOutlineNodes,
    RdbSchema.createBookOutlineNodesIndex,
    RdbSchema.createBookOutlineNodesParentIndex,
    // 批8 C 组：keyboardAssists 复合主键表；与知识库五表同批在 v10 里建出
    RdbSchema.createKeyboardAssists,
    // 备份功能盘查批：search_keywords 表与其唯一索引（v11）；无外键依赖，索引排在表之后
    RdbSchema.createSearchKeywords,
    RdbSchema.createSearchKeywordsIndex,
    // 探索页批：searchBooks 表与两个索引（v12）；外键指向 book_sources，表必须先于索引建出
    RdbSchema.createSearchBooks,
    RdbSchema.createSearchBooksIndexBookUrl,
    RdbSchema.createSearchBooksIndexOrigin,
    // cast 批：三表与其索引（v13）；无外键依赖，索引排在表之后
    RdbSchema.createChapterRoleAssignments,
    RdbSchema.createChapterRoleAssignmentsChapterIndex,
    RdbSchema.createChapterRoleAssignmentsCharacterIndex,
    RdbSchema.createCastCharacters,
    RdbSchema.createCastCharactersIdentityIndex,
    RdbSchema.createCastCharactersBookIndex,
    RdbSchema.createBgmSceneMarks,
    RdbSchema.createBgmSceneMarksChapterIndex,
    RdbSchema.createBgmSceneMarksBookIndex,
    // 听书音频下载批：read_aloud_audio_downloads 表与其 bookUrl 索引（v21）；无外键依赖，索引排在表之后
    RdbSchema.createReadAloudAudioDownloads,
    RdbSchema.createReadAloudAudioDownloadsBookIndex,
    // AI 声道分析批：两张表与四个索引（v22）；无外键依赖，索引排在表之后
    RdbSchema.createChapterSpeechAnalysis,
    RdbSchema.createChapterSpeechAnalysisIdentityIndex,
    RdbSchema.createChapterSpeechAnalysisChapterIndex,
    RdbSchema.createChapterSpeechSegments,
    RdbSchema.createChapterSpeechSegmentsIdentityIndex,
    RdbSchema.createChapterSpeechSegmentsChapterIndex,
    RdbSchema.createChapterSpeechSegmentsCharacterIndex,
    // 云 TTS 批：cloud_tts_engines 表与其 (provider, enabled) 索引（v14）；无外键依赖，索引排在表之后
    RdbSchema.createCloudTtsEngines,
    RdbSchema.createCloudTtsEnginesProviderIndex,
    // 音色绑定批：book_voice_bindings 表与其两个索引（v15）；无外键依赖，索引排在表之后
    RdbSchema.createBookVoiceBindings,
    RdbSchema.createBookVoiceBindingsSubjectIndex,
    RdbSchema.createBookVoiceBindingsVoiceIndex,
    // 角色声音池批：三张表与其索引（v16）；无外键依赖，索引排在表之后
    RdbSchema.createVoicePoolGroups,
    RdbSchema.createVoicePoolGroupsParentIndex,
    RdbSchema.createVoicePoolGroupsParentNameIndex,
    RdbSchema.createVoicePools,
    RdbSchema.createVoicePoolsNameIndex,
    RdbSchema.createVoicePoolsGroupOrderIndex,
    RdbSchema.createVoicePoolsGroupNameIndex,
    RdbSchema.createVoicePoolMembers,
    RdbSchema.createVoicePoolMembersVoiceIndex,
    RdbSchema.createVoicePoolMembersPoolIndex,
    // 背景音乐池批：四张表与其索引（v17）；无外键依赖，索引排在表之后
    RdbSchema.createBgmPoolGroups,
    RdbSchema.createBgmPoolGroupsParentIndex,
    RdbSchema.createBgmPoolGroupsParentNameIndex,
    RdbSchema.createBgmPools,
    RdbSchema.createBgmPoolsNameIndex,
    RdbSchema.createBgmPoolsGroupOrderIndex,
    RdbSchema.createBgmPoolMembers,
    RdbSchema.createBgmPoolMembersTrackIndex,
    RdbSchema.createBgmPoolMembersPoolIndex,
    RdbSchema.createBgmTracks,
    RdbSchema.createBgmTracksNameIndex,
    // 变声器批：预设表与其索引（v18）
    RdbSchema.createVoiceEffectPresets,
    RdbSchema.createVoiceEffectPresetsEnabledOrderIndex,
    RdbSchema.createRegexCastRules,
    RdbSchema.createRegexCastRulesEnabledOrderIndex,
    RdbSchema.createRegexCastRulesGroupOrderIndex,
    RdbSchema.createRegexCastGroups,
    RdbSchema.createRegexCastGroupsParentIndex,
    RdbSchema.createRegexCastGroupsParentNameIndex,
    RdbSchema.createRegexCastGroupsParentOrderIndex,
    RdbSchema.createAiProviderProfiles,
    RdbSchema.createAiModelProfiles,
    RdbSchema.createAiModelProfilesProviderIndex,
    RdbSchema.createAiChatConversations,
    RdbSchema.createAiChatMessages,
    RdbSchema.createAiChatMessagesConversationIndex,
    RdbSchema.createAiMemory,
    RdbSchema.createAiMemoryConversationIndex,
    RdbSchema.createAiArtifacts,
    RdbSchema.createAiArtifactsBookIndex,
    RdbSchema.createAiArtifactsHashIndex,
    RdbSchema.createAiPromptPresets,
    RdbSchema.createAiPromptPresetsTaskIndex,
    RdbSchema.createAiTaskPresets,
    RdbSchema.createAiTaskPresetsTaskIndex,
    RdbSchema.createAiTaskPresetsModelIndex,
    // v23（架构对齐批 1）：补齐上游有、本地缺失的四张表
    RdbSchema.createBookCastMemory,
    RdbSchema.createCaches,
    RdbSchema.createCachesKeyIndex,
    RdbSchema.createCookies,
    RdbSchema.createCookiesUrlIndex,
    RdbSchema.createExactChapterPageCounts,
    RdbSchema.createExactChapterPageCountsLayoutIndex
  ];

  /**
   * 建表并更新版本号。
   * 全部语句都是 IF NOT EXISTS，重复执行无副作用，
   * 所以不需要按版本号分支——新增表时往 allStatements 追加即可。
   */
  static async ensure(store: relationalStore.RdbStore): Promise<void> {
    for (let index = 0; index < RdbSchema.allStatements.length; index++) {
      const statement = RdbSchema.allStatements[index];
      if (statement === undefined) { continue; }
      await store.executeSql(statement);
    }
    // 视图必须在迁移前拆掉：v24 对 book_sources 做 RENAME → 建新表 → DROP 旧表，
    // 视图还挂在旧表上会被 SQLite 一起改写或留下悬空引用。迁移跑完再重建。
    await store.executeSql(RdbSchema.dropBookSourcesPartView);
    // 补列与改数据归 data/migrations/：建表语句是 IF NOT EXISTS，对老库里既有的表不生效，
    // 后加的列只能靠 ALTER 补，而 ALTER 重复执行会抛 duplicate column。
    // 这段原本是七条吞异常的 ALTER 挤在 ensure() 里，看不出某一列是哪一版加的，
    // 也没法回答「用户的库停在哪一版」。现在按版本收进 migrations，先建表后补列。
    await RdbMigrations.upgrade(store, RdbSchema.version);
    await store.executeSql(RdbSchema.createBookSourcesPartView);
    if (store.version !== RdbSchema.version) {
      store.version = RdbSchema.version;
    }
  }
}
