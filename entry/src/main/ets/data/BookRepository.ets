import { fileIo, picker } from '@kit.CoreFileKit';
import { preferences, relationalStore } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { Book, BookChapter, BookMediaType, LocalBookFormat, bookCoverColor, bookCoverMark,
  BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_LOCAL,
  BOOK_TYPE_NOT_SHELF, BOOK_TYPE_TEXT, BOOK_TYPE_UPDATE_ERROR, BOOK_TYPE_WEB_FILE,
  BOOK_TYPE_LOCAL_TAG, BOOK_TYPE_WEBDAV_TAG } from '../model/Book';
import { AppLog } from '../lib/AppLog';
import { BookSourceCallback, CALLBACK_EVENT_DEL_BOOK_SHELF } from '../bookSource/BookSourceCallback';
import { EpubRepository, EpubChapterMeta } from './EpubRepository';
import { UmdRepository } from './UmdRepository';
import { PdfRepository } from './PdfRepository';
import { MobiRepository } from './mobi/MobiRepository';
import { LocalTextSemantics } from './LocalTextSemantics';
import { LocalTextReSegmenter } from './LocalTextReSegmenter';
import { ReplaceRuleRepository } from './ReplaceRuleRepository';
import { BookContentProcessRepository } from './BookContentProcessRepository';
import { BookContentProcessEngine } from './BookContentProcessEngine';
import { ChineseTextConverter } from './ChineseTextConverter';
import { RdbCodec } from './RdbCodec';
import { RdbSchema } from './RdbSchema';
import { RdbStore } from './RdbStore';
import { CacheSettingsRepository } from './CacheSettingsRepository';
import { BookGroupRepository } from './BookGroupRepository';
import { TxtTocRuleRepository } from './TxtTocRuleRepository';
import { TxtChapterScanner, TxtScanRequest } from './TxtChapterScanner';
import { OnlineBookProvider } from './OnlineBookProvider';

/**
 * books 表的读取列清单。selectBooksSql 与 selectBookByUrlSql 共用同一份字符串，
 * 避免「两处列清单各改一半」——列顺序一旦和 readBookRow 的索引对不上，
 * 就是封面变作者名那类静默数据错乱。前 30 列顺序固定，新列只能往末尾追加。
 */
const BOOK_COLUMNS: string =
  '`bookUrl`, `name`, `author`, `kind`, `group`, `durChapterIndex`, `durChapterPos`, ' +
  '`durChapterTitle`, `totalChapterNum`, `tocUrl`, `originName`, `intro`, `remark`, `customTag`, ' +
  '`charset`, `coverUrl`, `customCoverUrl`, `type`, `readConfig`, `latestChapterTime`, ' +
  '`durChapterTime`, `order`, `disableReadRecord`, `format`, `latestChapterTitle`, `lastCheckCount`, ' +
  '`wordCount`, `isPrivate`, `variable`, `origin`, `lastCheckTime`, `canUpdate`, `syncTime`, ' +
  // customIntro 追加在末尾（索引 33）：前 30 列顺序固定，新列只能往后加。
  // 上游 Book.customIntro 是用户改写后的简介，与书源给的 intro 分列存放（Book.kt:70-72）。
  '`customIntro`';

/** books.readConfig 里本地用得上的几项，其余上游字段不解析。 */
interface StoredReadConfig {
  imageStyle?: string;
  reSegment?: boolean;
  fixedType?: boolean;
  /** 对应上游 Book.config.useReplaceRule；缺省表示跟随全局默认。 */
  useReplaceRule?: boolean;
  /**
   * 章内百分比（0-100），对应 Book.chapterProgress。
   *
   * durChapterPos 只有一列，现在存的是**章内字符位置**（androidCharacterPosition），
   * 百分比没有列可放，所以随阅读配置一起塞进 readConfig。
   * 两者语义不同，不能共用一个数：百分比要乘章长才是字符位置，反过来除章长才是百分比，
   * 而 readBookRow 是同步函数，拿不到章长，只能靠存两份。
   */
  chapterProgress?: number;
  /**
   * 每本书的翻页动画（上游 Book.config.pageAnim）。
   * undefined = 跟随全局；-1 = 显式「默认」档，同样回落全局。
   * 上游 getPageAnim() 把 null 与 <0 都当跟随全局（Book.kt:274-285）。
   */
  pageAnim?: number;
  /**
   * 模拟追读（上游 Book.config.readSimulating / startDate / startChapter / dailyChapters）。
   * 设了开始日与日更数后，可读章数随天数增长，追到真实章节数为止。
   * 见 app/src/main/java/io/legado/app/help/book/BookExtensions.kt:709-735。
   */
  readSimulating?: boolean;
  /** ISO 日期串（yyyy-MM-dd），不是时间戳。解析失败按「未设置」处理。 */
  startDate?: string;
  /** 起始章号，0 起算。缺省 0。 */
  startChapter?: number;
  /** 每日解锁章数。上游默认 3（Book.kt:489），不是 0。 */
  dailyChapters?: number;
  /**
   * 超长章节是否自动再拆（上游 Book.config.splitLongChapter，Book.kt:485，默认 true）。
   * 上游默认 true，所以缺省按 true 处理：undefined 不是 false。
   * 这一项会改变整本书的目录，翻开关后必须重算目录，见 appendChapterRange。
   */
  splitLongChapter?: boolean;
  /**
   * 目录是否倒序（上游 `Book.config.reverseToc`，`Book.kt:478`，默认 false）。
   * 与上游一致按书存：目录页的「反转目录」与工具栏按钮写的是同一个值，
   * 换设备/重装后仍保留。
   */
  reverseToc?: boolean;
}

interface ChapterTextRange {
  start: number;
  end: number;
}

interface NoTocChapterLayout {
  titles: string[];
  offsets: number[];
}

/** 按目录规则切出的章节标题、偏移与卷标记。 */
interface ChapterSplit {
  titles: string[];
  offsets: number[];
  volumes: boolean[];
  /** 第一个标题前的正文（上游「前言」章的正文），没有则 undefined。 */
  intro?: string;
  /**
   * 流式扫描顺带算出的字节偏移与总长，只有走 `splitChaptersStreaming` 时才有。
   *
   * 有它就能跳过 `buildChapterRows` 里那次整本 `charOffsetsToByteOffsets`：
   * 51MB / 1800 万字符的书在设备上要扫几百毫秒到数秒，是导入卡死的主因（E-028）。
   */
  byteOffsets?: number[];
  charCount?: number;
  byteCount?: number;
  /** 去掉全书首尾空白后的字符数，等价 content.trim().length。 */
  trimmedCharCount?: number;
}

/** 新导入一本书的结果：书目与它的章节行必须一起落库。 */
export interface CreatedLocalBook {
  book: Book;
  chapters: BookChapter[];
  /**
   * 这次导入的文件名（含扩展名）。
   *
   * 接回判据要比对「同名」——上游用 originName，本地 originName 落的是
   * local-<md5>.txt，只有把源文件名一路带出来才能做等价判断（批 10 的 :552）。
   * 存量搬迁与 withCharset 两条构造路径不带它，所以是可选字段。
   */
  fileName?: string;
}

/** 从文件名解析出的书名与作者（批 10 的 :556）。 */
export interface ParsedBookName {
  title: string;
  author: string;
}

/** 改写某一章正文的结果：正文变了，全书章节的字节偏移都要重算。 */
export interface ChapterReplaceResult {
  book: Book;
  chapters: BookChapter[];
}

/** preferences 老数据里一本书的章节三元组，只在存量搬迁时使用。 */
interface LegacyBookChapters {
  bookUrl: string;
  titles: string[];
  offsets: number[];
  volumes: boolean[];
}

/** 存量搬迁的读取结果：书目 + 各自从 preferences 里解析出的章节数据。 */
interface LegacyBooksResult {
  books: Book[];
  chapters: LegacyBookChapters[];
}

export interface NoTocBookRefreshResult {
  book: Book;
  chapters: BookChapter[];
  content: string;
  changed: boolean;
  oldBodyOffsets: number[];
  newBodyOffsets: number[];
}

/** 目录重算结果，偏移用于把书签映射到新的章节列表。 */
export interface TocRefreshResult {
  book: Book;
  chapters: BookChapter[];
  content: string;
  changed: boolean;
  oldBodyOffsets: number[];
  newBodyOffsets: number[];
}

/**
 * 单条目录规则的预览结果。
 * `chapterTitles` 只是前 500 条样本（够用户在预览页看出这条规则切出的章名长什么样），
 * `totalCount` 是全书命中总数，预览卡片上的「N 章」徽章用它。
 */
export interface TocRulePreviewResult {
  chapterTitles: string[];
  totalCount: number;
}

/** 目录规则预览的分片扫描结果：本次扫到哪一行、命中几条；`aborted` 表示规则坏了不用再扫。 */
export interface TocRulePreviewChunk {
  matched: number;
  nextIndex: number;
  aborted: boolean;
}

export class BookRepository {
  /**
   * 简繁转换档位，由 Index 在装载/变更阅读设置时注入（对齐上游 ReadSettings.chineseConverterType）。
   * 正文处理管线是静态方法，拿不到 Context，因此用注入而不是每次读偏好。
   */
  private static chineseConverterType: number = 0;

  /** 由页面注入当前的简繁转换档位；0 = 不转换。 */
  static setChineseConverterType(type: number): void {
    BookRepository.chineseConverterType = ChineseTextConverter.normalizeType(type);
  }

  /** 当前注入的简繁转换档位。 */
  static getChineseConverterType(): number {
    return BookRepository.chineseConverterType;
  }

  private static readonly preferenceName: string = 'legado_local_books';
  private static effectiveRuleIdsByChapter: Map<string, number[]> = new Map<string, number[]>();
  private static effectiveRuleCacheOrder: string[] = [];
  /**
   * 「移除重复标题」按章节的非持久化开关，对齐上游 setRemoveSameTitle 靠 nr 缓存文件存在性判断。
   * key = `${bookId}|${chapterIndex}`；缺省返回 true（默认剥掉重复标题，与当前行为一致）。
   */
  private static removeRepeatedTitleByChapter: Map<string, boolean> = new Map<string, boolean>();
  private static saveQueue: Promise<void> = Promise.resolve();
  /** 章节行缓存：bookUrl → 章节行，供页面上的同步访问器读取。 */
  private static chapterCache: Map<string, BookChapter[]> = new Map<string, BookChapter[]>();
  /**
   * 在线书内容提供器（P3-E）。对应上游 BookHelp/CacheBook 的抽象：
   * 缓存优先 + 网络兜底。由 EntryAbility install，未安装时在线书读取给出明确错误。
   */
  private static onlineProvider: OnlineBookProvider | undefined = undefined;
  /**
   * 最近一次在线目录加载的失败信息（:314）。loadChapters 的在线分支失败时原本静默
   * return []，调用方无法区分「这本书真没目录」和「网络抓取失败」。这里记一笔，
   * 让目录页能提示「目录加载失败」而不是误导成「没有目录」。每次加载前清空。
   */
  static lastTocError: string = '';

  /**
   * 在途的目录加载（bookUrl → Promise）。
   *
   * 上游没有同名符号（`grep chapterListJobs` 在 `app/src/main/java/io/legado/app/` 下 0 命中），
   * 上游靠 `ReadBook.upToc()` 的十分钟门控频、每次真抓一次。本地这层是给「书架页与阅读页同时
   * 打开同一本书」兜底：没有它就会同时发两个整本目录请求、各写一遍库（两次删除+插入互相踩）。
   */
  private static chapterLoads: Map<string, Promise<BookChapter[]>> = new Map<string, Promise<BookChapter[]>>();

  /** 安装在线书内容提供器（EntryAbility.onCreate 调用，避免 data ↔ bookSource 循环依赖）。 */
  static installOnlineProvider(provider: OnlineBookProvider): void {
    BookRepository.onlineProvider = provider;
  }

  /** 当前书是否为在线书：沿用上游 BookExtensions.isLocal 口径，仓储已按 origin 回填。 */
  static isOnlineBook(book: Book): boolean {
    return book.isLocal !== true;
  }

  /**
   * 批2（:459）：这一章在磁盘上是否已经有缓存。
   * 提供器没装（理论上不会）时按「没缓存」处理，让队列去抓一次，宁可多抓不漏抓。
   */
  static isChapterCached(book: Book, chapter: BookChapter): boolean {
    const provider = BookRepository.onlineProvider;
    if (provider === undefined) {
      return false;
    }
    try {
      return provider.isChapterCached(book, chapter);
    } catch (error) {
      return false;
    }
  }

  /** 批2（:469）：清掉一本书在 online_book_cache 下的所有 .nb（不碰本地书正文）。 */
  static clearOnlineBookCache(book: Book): void {
    const provider = BookRepository.onlineProvider;
    if (provider === undefined) {
      return;
    }
    try {
      provider.clearBookCache(book);
    } catch (error) {
      AppLog.put(`清理在线书缓存失败：${(error as Error).message}`);
    }
  }
  /** 批2（:443）：删掉某一章的磁盘缓存，只对在线书有意义。 */
  static deleteOnlineChapterCache(book: Book, chapter: BookChapter): boolean {
    const provider = BookRepository.onlineProvider;
    if (provider === undefined) {
      return false;
    }
    try {
      provider.deleteChapterCache(book, chapter);
      return true;
    } catch (error) {
      AppLog.put(`删除章节缓存失败：${(error as Error).message}`);
      return false;
    }
  }

  /** 当前书正文缓存：换章整本重读解码太慢，只留当前这一本，key = contentPath|编码。 */
  private static cachedBookContentKey: string = '';
  private static cachedBookContent: string = '';
  /**
   * 正文窗口缓存（对应上游 TextFile.kt:30 `txtBufferSize = 8MB` 的单窗口）。
   *
   * 与 cachedBookContent 的分工：整本缓存只在「整本能放进设置上限」时用（readBookContent），
   * 大文件走这三个字段。两者互斥，同一时刻只会命中一个。
   *
   * 单窗口不是多窗口：跳到别的窗口就丢，照上游 getContent（TextFile.kt:118-135）的语义。
   * 窗口按 8MB 对齐切（windowStart = WINDOW * floor(startByte / WINDOW)），
   * 这样同一窗口内的相邻章共用一次读盘。
   */
  private static cachedWindowBookKey: string = '';
  private static cachedWindowStartByte: number = 0;
  private static cachedWindowBytes: Uint8Array | undefined = undefined;
  /** 8MB，与上游 TextFile.kt:30 的 txtBufferSize 同值。 */
  private static readonly TXT_WINDOW_BYTES: number = 8 * 1024 * 1024;
  /**
   * 每本书的章节字节区间缓存（chapterIndex -> [startByte, endByte)）。
   * chapter.start/end 落库时由 charOffsetsToByteOffsets 按完整字符宽度累加得出，
   * 天然落在字符边界，可直接用于 fileIo 定位读，不会切在多字节字符中间。
   * key = `${contentPath}|${encoding ?? ''}`；上限 8 本（超过丢最早的）。
   */
  private static chapterCharRanges: Map<string, number[][]> = new Map<string, number[][]>();
  private static readonly CHAPTER_RANGE_CACHE_LIMIT: number = 8;
  // 正文缓存体积上限改由「下载与缓存」设置页落盘（:484），见 readBookContent 里的 CacheSettingsRepository.get()。
  /** 规则匹配只扫描文件开头，与 Android 只读首个缓冲区识别目录的行为一致。 */
  private static readonly tocSampleSize: number = 65536;
  /** 单章允许的最大字节数，超过就二次拆分；与上游 TextFile.kt:66 的 maxLengthWithToc 同值。 */
  private static readonly maxLengthWithToc: number = 102400;
  /** 目录规则预览最多列出这么多章标题，超出只计数不再收集；与上游 preview 同值。 */
  static readonly previewChapterLimit: number = 500;
  /** 编码识别只看文件头这么多字节：16K 足够判断 GBK/UTF-8/Big5，又不至于让打开大书时卡首帧。 */
  private static readonly encodingSampleSize: number = 16384;

  /** 按 index 升序读一本书的全部章节；start/end 是字节偏移。 */
  private static readonly selectChaptersByBookUrl: string =
    'SELECT `url`, `title`, `isVolume`, `tocLevel`, `bookUrl`, `index`, `wordCount`, `start`, `end`, ' +
    '`resourceUrl`, `startFragmentId`, `endFragmentId`, `variable`, `isVip`, `isPay` ' +
    'FROM `chapters` WHERE `bookUrl` = ? ORDER BY `index` ASC';

  /** 查某本书的章节行数，用于判断目录是否需要重建。 */
  private static readonly countChaptersByBookUrl: string =
    'SELECT COUNT(*) FROM `chapters` WHERE `bookUrl` = ?';

  /** 章节整表按书重建：先删该书的全部行，再逐行插入。 */
  private static readonly deleteChaptersByBookUrl: string =
    'DELETE FROM `chapters` WHERE `bookUrl` = ?';

  /** 删除一本书的书目行，删书时与章节行一起在一个事务里做。 */
  private static readonly deleteBookSql: string =
    'DELETE FROM `books` WHERE `bookUrl` = ?';

  /** 章节插入语句，18 列全部给值。 */
  /** chapters 表的 18 个列（顺序即绑定值顺序）；列名必须带反引号——index 是 SQLite 关键字。 */
  private static readonly chapterColumns: string =
    '`url`, `title`, `isVolume`, `tocLevel`, `baseUrl`, `bookUrl`, ' +
    '`index`, `isVip`, `isPay`, `resourceUrl`, `tag`, `wordCount`, `start`, `end`, ' +
    '`startFragmentId`, `endFragmentId`, `variable`, `reviewImg`';
  private static readonly insertChapterSql: string =
    'INSERT OR REPLACE INTO `chapters` (' + BookRepository.chapterColumns + ') ' +
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';

  /**
   * 读全部书目。前 30 列的顺序必须与 readBookRow 的索引一一对应，改动这里就要同步改那边。
   * 批3（r359）：lastCheckTime、canUpdate 追加在末尾（索引 30/31）：append 而不插中间，
   * 前面 0-29 的索引一个都不动，避免中间插列导致 readBookRow 后面全部错位
   * （封面变作者名那类静默数据错乱）。lastCheckTime 是自动刷新目录的 10 分钟节流依据
   * （上游 Book.lastCheckTime，BookshelfViewModel.kt 用它判「刚查过」），
   * canUpdate 是每本书「允许更新」开关。
   */
  private static readonly selectBooksSql: string =
    `SELECT ${BOOK_COLUMNS} FROM \`books\` ORDER BY \`durChapterTime\` DESC`;

  /** 批3（r359）：按主键读单本（上游 BookDao.getBook）。列清单与 selectBooksSql 同源。 */
  private static readonly selectBookByUrlSql: string =
    `SELECT ${BOOK_COLUMNS} FROM \`books\` WHERE \`bookUrl\` = ?`;

  /**
   * 按 url 批量回查书目（上游 `BookDao.getBooksByUrls`，见
   * `BookshelfManageScreenViewModel.kt:395` 的 `bookRepository.getBooksByUrls(bookUrls)`）。
   *
   * 管理页跨分组选中时，选中的书不一定在当前分组列表里，靠「当前列表过滤」会漏；
   * 这里直接查库拿实体，与分组无关。
   */
  static async getBooksByUrls(context: Context, bookUrls: string[]): Promise<Book[]> {
    if (bookUrls.length === 0) { return []; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const placeholders = bookUrls.map(() => '?').join(', ');
    const sql = `SELECT ${BOOK_COLUMNS} FROM \`books\` WHERE \`bookUrl\` IN (${placeholders})`;
    const resultSet = await store.querySql(sql, bookUrls);
    const books: Book[] = [];
    try {
      while (resultSet.goToNextRow()) {
        books.push(BookRepository.readBookRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return books;
  }

  /** 写入或覆盖一行书目。36 列全部给值，主键冲突时整行覆盖。 */
  private static readonly upsertBookSql: string =
    'INSERT OR REPLACE INTO `books` (`bookUrl`, `tocUrl`, `origin`, `originName`, `name`, `author`, ' +
    '`kind`, `customTag`, `coverUrl`, `customCoverUrl`, `intro`, `customIntro`, `remark`, `charset`, ' +
    '`type`, `group`, `isPrivate`, `latestChapterTitle`, `latestChapterTime`, `lastCheckTime`, ' +
    '`lastCheckCount`, `totalChapterNum`, `durChapterTitle`, `durChapterIndex`, `durChapterPos`, ' +
    '`durChapterTime`, `wordCount`, `canUpdate`, `disableReadRecord`, `order`, `originOrder`, ' +
    '`variable`, `readConfig`, `syncTime`, `listIntro`, `format`) ' +
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';

  /** variable 列存的是上游 putVariable 的键值串（本批只写 nextUrl），这里把它读回来。 */
  private static nextUrlFromVariable(variable: string | undefined): string | undefined {
    if (variable === undefined || variable.length === 0) { return undefined; }
    try {
      const parsed = JSON.parse(variable) as Record<string, string>;
      return parsed['nextUrl'];
    } catch (error) {
      return undefined;
    }
  }

  /**
   * books.variable 里取一个字符串值。
   *
   * 本地 books 表没有源文件名与源文件大小的列，而这两个值上游是直接挂在 Book 上的
   * （`originName` / `FileDoc.fromFile(bookUrl).size`）。为了不动表结构，塞进 variable
   * 这个本来就存 putVariable 键值的 JSON 列。
   */
  private static variableString(variable: string | undefined, key: string): string | undefined {
    if (variable === undefined || variable.length === 0) { return undefined; }
    try {
      const parsed = JSON.parse(variable) as Record<string, string | number>;
      const value = parsed[key];
      return typeof value === 'string' && value.length > 0 ? value : undefined;
    } catch (error) {
      return undefined;
    }
  }

  /** books.variable 里取一个数字值（源文件字节大小）。 */
  private static variableNumber(variable: string | undefined, key: string): number | undefined {
    if (variable === undefined || variable.length === 0) { return undefined; }
    try {
      const parsed = JSON.parse(variable) as Record<string, string | number>;
      const value = parsed[key];
      return typeof value === 'number' && Number.isFinite(value) && value > 0 ? value : undefined;
    } catch (error) {
      return undefined;
    }
  }

  /** 写库前把 delTag / 源文件名 / 源文件大小合成一个 variable JSON；都没有则写 null。 */
  private static buildBookVariable(book: Book): string | null {
    const payload: Record<string, string | number> = {};
    // 先把 Book.variable 里的原始 JSON 整条搬过来，再覆盖下面三个本地已知字段，
    // 这样 `custom` 等未知键（书籍变量编辑面板写入）不会因为重建 JSON 被抹掉。
    if (book.variable !== undefined && book.variable.length > 0) {
      try {
        const parsed = JSON.parse(book.variable) as Record<string, string | number>;
        Object.keys(parsed).forEach((key: string) => { payload[key] = parsed[key]; });
      } catch (error) { /* 原 JSON 损坏时只写下面三个已知字段 */ }
    }
    if (book.delTag !== undefined) { payload['delTag'] = book.delTag; }
    if (book.originFileName !== undefined && book.originFileName.length > 0) {
      payload['originFileName'] = book.originFileName;
    }
    if (book.sourceSize !== undefined && book.sourceSize > 0) { payload['sourceSize'] = book.sourceSize; }
    return Object.keys(payload).length === 0 ? null : JSON.stringify(payload);
  }

  /** books.variable 存 {"delTag":6}；chapters.variable 存的是批 3 的 nextUrl，两表互不冲突。 */
  private static delTagFromVariable(variable: string | undefined): number {
    if (variable === undefined || variable.length === 0) { return 0; }
    try {
      const parsed = JSON.parse(variable) as Record<string, number>;
      return parsed['delTag'] ?? 0;
    } catch (error) {
      return 0;
    }
  }

  /**
   * 读一本书的章节列表。章节已从 Book 里拆出来，页面在 aboutToAppear 时调这里查表。
   */
  static async getChapterList(context: Context, bookUrl: string): Promise<BookChapter[]> {
    if (bookUrl.length === 0) { return []; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(BookRepository.selectChaptersByBookUrl, [bookUrl]);
    const chapters: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        const rawVariable = RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable'));
        const chapter: BookChapter = {
          url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
          title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
          isVolume: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isVolume'), false),
          tocLevel: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'tocLevel'), 0),
          bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
          index: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'index'), 0),
          wordCount: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'wordCount')),
          start: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'start')),
          end: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'end')),
          resourceUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'resourceUrl')),
          startFragmentId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'startFragmentId')),
          endFragmentId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'endFragmentId')),
          // 章级变量整条带回（目录阶段 java.put 写进来的键），正文阶段 java.get 要用。
          variable: rawVariable,
          nextUrl: BookRepository.nextUrlFromVariable(rawVariable),
          isVip: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isVip'), false),
          isPay: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isPay'), false)
        };
        chapters.push(chapter);
      }
    } finally {
      resultSet.close();
    }
    return chapters;
  }

  /** 读一本书的章节数；没导入过章节时返回 0。 */
  static async getChapterCount(context: Context, bookUrl: string): Promise<number> {
    if (bookUrl.length === 0) { return 0; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(BookRepository.countChaptersByBookUrl, [bookUrl]);
    try {
      if (!resultSet.goToNextRow()) { return 0; }
      return RdbCodec.integer(resultSet, 0, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 全书阅读进度，百分比 0–100。
   * 派生值不落库：上游 Book 表没有这一列，进度由章序与章内进度算出。
   */
  static readProgress(book: Book): number {
    const chapterCount = Math.max(1, Number(book.chapterCount ?? '0') || 1);
    const chapterIndex = Math.max(0, book.chapterIndex ?? 0);
    const chapterProgress = Math.max(0, Math.min(100, book.chapterProgress ?? 0));
    return (chapterIndex + chapterProgress / 100) / chapterCount * 100;
  }

  /**
   * 正文是否缺失。派生值不落库：上游没有这一列，本地按文件是否存在判定。
   */
  static isBodyMissing(book: Book): boolean {
    // 在线书的正文来自书源网络请求，contentPath 是详情页 URL、不是本地文件路径。
    // 上游根本没有「正文文件缺失」这个概念（BookInfoScreen 的阅读 FAB 恒为「阅读」），
    // 不能因为 accessSync 打不开一个 URL 就把在线书误判成「备份恢复的缺正文占位书」。
    if (book.isLocal === false) { return false; }
    if (book.contentPath === undefined || book.contentPath.length === 0) { return true; }
    try {
      return !fileIo.accessSync(book.contentPath);
    } catch (error) {
      AppLog.put(`[BookRepository] 检查正文文件是否存在失败: ${error}`);
      return true;
    }
  }

  /**
   * 字符按指定编码占几个字节，用于字符偏移与字节偏移互转。
   * 上游 TextFile.kt 用 toByteArray(charset).size 累加，这里按码点宽度等价计算，
   * 避免为了拿偏移把整本书重新编码一遍。
   */
  private static charByteWidth(content: string, charIndex: number, encoding: string): number {
    const code = content.charCodeAt(charIndex);
    const isSurrogatePair = code >= 0xD800 && code <= 0xDBFF && charIndex + 1 < content.length;
    if (encoding === 'utf-16le' || encoding === 'utf-16be') {
      return isSurrogatePair ? 4 : 2;
    }
    if (encoding === 'gb18030' || encoding === 'gbk' || encoding === 'big5') {
      if (code < 0x80) { return 1; }
      return isSurrogatePair ? 4 : 2;
    }
    // 默认按 UTF-8：1 / 2 / 3 / 4 字节
    if (code < 0x80) { return 1; }
    if (code < 0x800) { return 2; }
    return isSurrogatePair ? 4 : 3;
  }

  /** 编码名归一化：空值当 utf-8，其余转小写并统一 gbk 家族。 */
  private static normalizeEncoding(encoding: string | undefined): string {
    if (encoding === undefined || encoding.length === 0) { return 'utf-8'; }
    const lower = encoding.toLowerCase();
    if (lower === 'gbk' || lower === 'gb2312' || lower === 'gb18030') { return 'gb18030'; }
    if (lower === 'unicode' || lower === 'utf-16') { return 'utf-16le'; }
    return lower;
  }

  /**
   * 把字符偏移数组转成字节偏移数组，一次正向扫描完成。
   * offsets 必须升序（splitChapters 与 buildNoTocChapterLayout 产出的都是升序）。
   */
  private static charOffsetsToByteOffsets(content: string, offsets: number[],
    encoding: string | undefined): number[] {
    const result: number[] = [];
    if (offsets.length === 0) { return result; }
    const normalized = BookRepository.normalizeEncoding(encoding);
    let targetIndex = 0;
    let charIndex = 0;
    let byteCount = 0;
    while (targetIndex < offsets.length && offsets[targetIndex] <= 0) {
      result.push(0);
      targetIndex++;
    }
    while (charIndex < content.length && targetIndex < offsets.length) {
      const width = BookRepository.charByteWidth(content, charIndex, normalized);
      charIndex += width === 4 ? 2 : 1;
      byteCount += width;
      while (targetIndex < offsets.length && offsets[targetIndex] <= charIndex) {
        result.push(byteCount);
        targetIndex++;
      }
    }
    while (result.length < offsets.length) {
      result.push(byteCount);
    }
    return result;
  }

  /** 把字节偏移换算成字符下标；超出范围时夹到字符串末尾。 */
  private static byteOffsetToCharIndex(content: string, byteOffset: number,
    encoding: string | undefined): number {
    if (byteOffset <= 0) { return 0; }
    const normalized = BookRepository.normalizeEncoding(encoding);
    let charIndex = 0;
    let byteCount = 0;
    while (charIndex < content.length) {
      const width = BookRepository.charByteWidth(content, charIndex, normalized);
      if (byteCount + width > byteOffset) { return charIndex; }
      byteCount += width;
      charIndex += width === 4 ? 2 : 1;
    }
    return content.length;
  }

  /** 上游 MD5Utils.md5Encode16：取 MD5 十六进制串的第 8–24 个字符。导出插图命名也用这一支。 */
  static md5Encode16(text: string): string {
    try {
      const md = cryptoFramework.createMd('MD5');
      md.updateSync({ data: new Uint8Array(new util.TextEncoder().encodeInto(text)) });
      const digest = md.digestSync();
      let hex: string = '';
      for (let index = 0; index < digest.data.length; index++) {
        hex += (digest.data[index] as number).toString(16).padStart(2, '0');
      }
      if (hex.length < 24) { return hex; }
      return hex.substring(8, 24);
    } catch (error) {
      AppLog.put(`[BookRepository] 计算内容摘要失败: ${error}`);
      return '';
    }
  }

  /**
   * 上游 StringUtils.wordCountFormat：大于 10000 才用「万字」，
   * 等于 10000 仍显示「10000字」（上游用的是严格大于）。
   */
  private static wordCountFormat(words: number): string {
    if (words <= 0) { return ''; }
    if (words > 10000) {
      return `${(words / 10000).toFixed(1)}万字`;
    }
    return `${words}字`;
  }

  /** 全书字数：以正文字符数估算，复用 wordCountFormat 格式化成「12.3万字」这类字符串。 */
  private static totalWordCount(content: string): string {
    return BookRepository.wordCountFormat(content.trim().length);
  }

  /** 书架卡「未读章节数」：总章数 - 当前章序号 - 1，不小于 0（上游 BookShelfItem 同款算法）。 */
  static unreadOf(book: Book): number {
    const total = Number(book.chapterCount ?? '0');
    const index = book.chapterIndex ?? 0;
    return Math.max(total - index - 1, 0);
  }

  /**
   * 整份复制 Book，供调用方在副本上改字段。
   * ArkTS 不支持对象展开（...book），字段又只剩三十个，所以统一收在这里，
   * 各处「改一个字段」的逻辑复制后改，避免每个函数重复列一遍全部字段。
   */
  /**
   * 批量设/取消单本私密标记（批6 的 :294 / :147）。
   * 走窄 UPDATE 只动 isPrivate 一列，不用 saveImportedBooks 整行覆盖——
   * 那条路径会把没填的字段冲成默认值。
   */
  static async setBooksPrivate(context: Context, bookKeys: string[], isPrivate: boolean): Promise<void> {
    if (bookKeys.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const value = isPrivate ? 1 : 0;
    for (let index = 0; index < bookKeys.length; index += 1) {
      const key = bookKeys[index];
      if (key === undefined || key.length === 0) { continue; }
      await store.executeSql('UPDATE `books` SET `isPrivate` = ? WHERE `bookUrl` = ?', [value, key]);
    }
  }

  static copyBook(book: Book): Book {
    return {
      id: book.id,
      title: book.title,
      author: book.author,
      category: book.category,
      groupName: book.groupName,
      groupNames: book.groupNames,
      chapterIndex: book.chapterIndex,
      chapterProgress: book.chapterProgress,
      lastChapter: book.lastChapter,
      progress: book.progress,
      coverUri: book.coverUri,
      customCoverUri: book.customCoverUri,
      bookType: book.bookType,
      // 上游 `Book.type` 位掩码原值（`data/entities/Book.kt:78`）。bookType 是它的
      // 「单一媒体形态」视图，两者必须一起复制，否则 bookTypeMask 会按 bookType 重算，
      // 把 webFile/archive 这些 bookType 表达不了的位悄悄抹掉。
      type: book.type,
      fixedType: book.fixedType,
      contentPath: book.contentPath,
      format: book.format,
      chapterCount: book.chapterCount,
      imageStyle: book.imageStyle,
      pageAnim: book.pageAnim,
      readSimulating: book.readSimulating,
      startDate: book.startDate,
      startChapter: book.startChapter,
      dailyChapters: book.dailyChapters,
      reSegment: book.reSegment,
      charset: book.charset,
      description: book.description,
      customIntro: book.customIntro,
      remark: book.remark,
      customTag: book.customTag,
      androidOriginalPath: book.androidOriginalPath,
      androidCharacterPosition: book.androidCharacterPosition,
      tocRule: book.tocRule,
      latestChapterTime: book.latestChapterTime,
      durChapterTime: book.durChapterTime,
      order: book.order,
      disableReadRecord: book.disableReadRecord,
      latestChapterTitle: book.latestChapterTitle,
      lastCheckCount: book.lastCheckCount,
      wordCount: book.wordCount,
      isPrivate: book.isPrivate,
      isLocal: book.isLocal,
      delTag: book.delTag,
      originFileName: book.originFileName,
      sourceSize: book.sourceSize,
      // P3-E 在线字段：换源依赖 copyBook 保住来源与目录，遗漏会让在线书复制后退化成本地书。
      origin: book.origin,
      originName: book.originName,
      tocUrl: book.tocUrl,
      kind: book.kind,
      // 书源变量列（上游 Book.variable）：@put:/java.put 的落点，复制时漏掉会让
      // 目录/正文阶段读不到详情阶段写入的变量（七猫的 bid 就是这么丢的）。
      variable: book.variable,
      // 上游 `Book.kt:161/165` 标 @Ignore 不落库，但 `toBook()`/`toSearchBook()` 会复制它们；
      // 本地同样只在内存里传递（详情页 HTML 复用，`WebBook.kt:251-258`）。
      infoHtml: book.infoHtml,
      tocHtml: book.tocHtml
    };
  }

  /** 本章是否剥掉重复标题；未配置时默认 true，与上游默认行为一致。 */
  static getRemoveRepeatedTitle(bookId: string, chapterIndex: number): boolean {
    const value = BookRepository.removeRepeatedTitleByChapter.get(`${bookId}|${chapterIndex}`);
    return value === undefined ? true : value;
  }

  /** 记录本章的「移除重复标题」开关；非持久化，重启后回到默认。 */
  static setRemoveRepeatedTitle(bookId: string, chapterIndex: number, enabled: boolean): void {
    BookRepository.removeRepeatedTitleByChapter.set(`${bookId}|${chapterIndex}`, enabled);
  }

static getEffectiveReplaceRuleIds(bookId: string, chapterIndex: number): number[] {
    const key = `${bookId}|${chapterIndex}`;
    const ids = BookRepository.effectiveRuleIdsByChapter.get(key);
    return ids === undefined ? [] : ids.slice();
  }

private static rememberEffectiveReplaceRules(bookId: string, chapterIndex: number, ids: number[]): void {
    const key = `${bookId}|${chapterIndex}`;
    if (!BookRepository.effectiveRuleIdsByChapter.has(key)) {
      BookRepository.effectiveRuleCacheOrder.push(key);
    }
    BookRepository.effectiveRuleIdsByChapter.set(key, ids.slice());
    if (BookRepository.effectiveRuleCacheOrder.length > 4096) {
      const oldest = BookRepository.effectiveRuleCacheOrder.shift();
      if (oldest !== undefined) {
        BookRepository.effectiveRuleIdsByChapter.delete(oldest);
      }
    }
  }
  /**
   * 弹系统选择器选一个本地文件并导入。
   *
   * 保留这条单文件入口给「没有确认页」的调用方；导入页的多选链路走 importLocalBooks。
   * maxSelectNumber 由 1 改成 500（批 10 的 :554）：SDK 声明里 0 没有「不限」语义，
   * 写 500 在基线 12 上安全，在 API 21+ 等价于不限。
   * 后缀见 pickLocalBookUris：各本地书格式与压缩包都能选，在 importSingleUri 按后缀分流。
   * 各格式都由 importSingleUri 分流到对应仓储：TXT / EPUB / PDF / MOBI / AZW3 / UMD 各有解析器，
   * 压缩包（zip / cbz / rar / 7z）走 ArchiveImporter，解压靠自编 libarchive（r380）。
   */
  static async importLocalBook(context: Context,
    maxLengthWithNoToc: number = 3000): Promise<CreatedLocalBook | undefined> {
    const uris = await BookRepository.pickLocalBookUris(context);
    const uri = uris[0];
    if (uri === undefined) { return undefined; }
    return await BookRepository.importSingleUri(context, uri, maxLengthWithNoToc);
  }

  /** 弹系统选择器，返回用户选中的 uri 列表；取消时返回空数组。 */
  static async pickLocalBookUris(context: Context): Promise<string[]> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = [
      'TXT 文本|.txt',
      'EPUB 电子书|.epub',
      'PDF 文档|.pdf',
      // 批7（:1163）：.azw 与 .azw3 同属 MOBI 家族（formatFromFileName 认两者），
      // 并成一项，避免用户在系统选择器里选不到 .azw。
      'MOBI 电子书|.mobi,.azw,.azw3',
      'UMD 电子书|.umd',
      // 上游 OpenMultipleDocuments 不限后缀；本地是显式过滤器，必须把 rar / 7z 也列上，
      // 否则 ArchiveImporter 认得这两个后缀但用户在系统选择器里选不到。
      '压缩包|.zip,.cbz,.rar,.7z'
    ];
    options.maxSelectNumber = 500;
    const documentPicker = new picker.DocumentViewPicker(context);
    return await documentPicker.select(options);
  }

  /**
   * 导入一个已选定的 uri。EPUB 与 TXT 两条解析路径都在这里分流。
   *
   * 正文文件名由**源文件 uri** 派生，不取当前时间：上游 LocalBook.kt:252-259 里
   * `bookUrl = FileDoc.fromUri(uri).toString()`，即本地书的 bookUrl 就是源文件路径，
   * 同一文件重复导入得到同一个 bookUrl，判重才可能命中（见 LocalBook.kt:259）。
   * 旧实现用 `local-${Date.now()}`，每次导入都是一个新主键，任何按文件路径的判重都会失效。
   */
  static async importSingleUri(context: Context, uri: string,
    maxLengthWithNoToc: number = 3000): Promise<CreatedLocalBook> {
    const fileName = BookRepository.getFileName(uri);
    const bookId = `local-${BookRepository.md5Encode16(uri)}`;
    const format = BookRepository.formatFromFileName(fileName);
    // 批7（:1163，上游 BookInfoViewModel.kt:1501-1541 走 UnsupportedWebFile）：
    // formatFromFileName 的兜底是 return 'txt'，未知后缀会被当成 UTF-8 文本解码，
    // 静默产出一本乱码书。这里只拦「兜底成 txt 但后缀不认识」这一种，
    // 压缩包（archive）与 .epub/.pdf/.mobi/.umd 全都不受影响。
    if (format === 'txt' && !BookRepository.isSupportedBookFile(fileName)) {
      throw new Error(`不支持的文件格式：${fileName}`);
    }
    let created: CreatedLocalBook;
    if (format === 'epub') {
      const imported = await EpubRepository.importFromUri(context, uri, fileName, bookId);
      // EPUB 写出的正文是 UTF-8，章节偏移按字符给，这里统一转成字节偏移的章节行。
      // 目录树给出的卷标记与任意层级一并交给 buildChapterRows，写入 chapters.isVolume / tocLevel。
      const chapters = BookRepository.buildChapterRows(imported.book.contentPath ?? '',
        imported.titles, imported.offsets, imported.volumes, imported.content, undefined,
        imported.tocLevels, imported.chapterMeta);
      created = { book: imported.book, chapters: chapters };
    } else if (format === 'pdf') {
      // 书名用导入时拿到的原文件名去后缀（批 1 已扩 .pdf），不能照抄上游 originName.replace。
      const imported = await PdfRepository.importFromUri(context, uri, fileName, bookId,
        BookRepository.localTitleFromFileName(fileName));
      // PDF 正文是每章 10 个图片标记，落盘为 UTF-8，章节偏移按字符给，走同一条 buildChapterRows。
      const chapters = BookRepository.buildChapterRows(imported.book.contentPath ?? '',
        imported.titles, imported.offsets, imported.volumes, imported.content, undefined);
      // :279（批6）：PDF 章节 url 对齐上游 PdfFile.kt:187 的 `pdf_${it}`（0 起）。
      // 不能改 buildChapterRows 的公共行为——TXT/EPUB/MOBI/UMD 都还在用它生成 md5 url。
      // 章名仍是本地 PdfRepository 的 `分段_1` 起（有意差异：章名用户看得见，不出现「分段_0」；
      // url 用户看不见，对齐上游反而便于与上游数据对照）。
      // 已知差异：库里旧 PDF 书的章节 url 仍是 md5（chapters 主键 (url, bookUrl)，改生成规则不回头改旧行；
      // 本批不做数据迁移，读旧书不受影响——本地按 (bookUrl, index) 取章）。
      for (let index = 0; index < chapters.length; index++) {
        chapters[index].url = `pdf_${index}`;
      }
      created = { book: imported.book, chapters: chapters };
    } else if (format === 'mobi') {
      // KF6 正文/分章/图片（批 11）；KF8 内容在批 12 接入，Kf6Book 内部会抛可读错误。
      const imported = await MobiRepository.importFromUri(context, uri, fileName, bookId);
      // MOBI 正文落盘为 UTF-8，章节偏移按拼接后字符数给，与 UMD 走同一条 buildChapterRows。
      const chapters = BookRepository.buildChapterRows(imported.book.contentPath ?? '',
        imported.titles, imported.offsets, imported.volumes, imported.content, undefined);
      created = { book: imported.book, chapters: chapters };
    } else if (format === 'umd') {
      const imported = await UmdRepository.importFromUri(context, uri, fileName, bookId);
      // UMD 正文落盘为 UTF-8，章节偏移按拼接后字符数给，与 EPUB 走同一条 buildChapterRows。
      const chapters = BookRepository.buildChapterRows(imported.book.contentPath ?? '',
        imported.titles, imported.offsets, imported.volumes, imported.content, undefined);
      created = { book: imported.book, chapters: chapters };
    } else if (format === 'archive') {
      // 压缩包不走单本路径，由 Index.importSelectedLocalBooks 拦截后交给 ArchiveImporter 展开（批 9）。
      throw new Error('压缩包请用多选导入');
    } else {
      created = await BookRepository.importTxtFromUri(context, uri, fileName, bookId, maxLengthWithNoToc);
    }
    created.fileName = fileName;
    // 上游本地书的 originName 就是源文件名、upKind() 的文件大小取自源文件本身
    // （`LocalBook.kt:268-278` 的 `originName = fileName` 与 `BookExtensions.kt:361-365`
    // 的 `FileDoc.fromFile(bookUrl).size`）。本地 bookUrl 指向转出的正文副本，两者都得
    // 在导入这一刻从源 uri 记下来，否则详情页只能显示副本文件名与副本大小。
    created.book.originFileName = fileName;
    try {
      const sourceInfo = fileIo.statSync(uri);
      if (sourceInfo.size > 0) { created.book.sourceSize = sourceInfo.size; }
    } catch (error) {
      // 取不到源大小不影响导入，标签行少一格而已。
      AppLog.put(`[BookRepository] 读取源文件大小失败: ${error}`);
    }
    return created;
  }

  /** 批 10 临时调试入口：对一本 MOBI 产出底盘调试数据（任务书 §10.7）。
   * 由 importSingleUri 的 mobi 分支借导入链触发，设备侧拉回与 Python 参考逐字节比对。
   */
  static async debugMobi(context: Context, uri: string, stem: string): Promise<void> {
    await MobiRepository.debugMobi(context, uri, stem);
  }

  /**
   * 一次导入多个文件（批 10 的 :554）。
   *
   * 逐个导入，部分失败不打断，全部失败才抛——与上游 LocalBook.importFiles 同语义：
   * 选 5 个文件里有 1 个坏的不该让另外 4 个也进不了书架。
   */
  static async importLocalBooks(context: Context, uris: string[],
    maxLengthWithNoToc: number = 3000): Promise<CreatedLocalBook[]> {
    const results: CreatedLocalBook[] = [];
    let errorCount = 0;
    let lastError: string = '';
    for (let index = 0; index < uris.length; index += 1) {
      const uri = uris[index];
      if (uri === undefined) {
        errorCount += 1;
        continue;
      }
      try {
        const created = await BookRepository.importSingleUri(context, uri, maxLengthWithNoToc);
        results.push(created);
      } catch (error) {
        errorCount += 1;
        lastError = error instanceof Error ? error.message : String(error);
        AppLog.put(`[BookRepository] 导入 ${uri} 失败: ${lastError}`);
      }
    }
    if (uris.length > 0 && errorCount === uris.length) {
      throw new Error(`导入失败：${lastError.length > 0 ? lastError : '所有文件都无法读取'}`);
    }
    return results;
  }

  /** 压缩包整册成书时复用私有 buildChapterRows 生成章节行（窄入口，不放开全部私有方法）。 */
  static buildChaptersForImport(bookUrl: string, titles: string[], offsets: number[],
    volumes: boolean[], content: string, encoding: string | undefined,
    tocLevels?: number[], chapterMeta?: EpubChapterMeta[]): BookChapter[] {
    return BookRepository.buildChapterRows(bookUrl, titles, offsets, volumes, content, encoding,
      tocLevels, chapterMeta);
  }

  /** 压缩包缓存子目录按包名取 md5（上游 ArchiveUtils.getCacheFolderFileDoc 的 md5Encode16）。 */
  static archiveCacheKey(archiveName: string): string {
    return BookRepository.md5Encode16(archiveName);
  }

  static async importTxtFromUri(context: Context, uri: string, fileName: string, bookId: string,
    maxLengthWithNoToc: number = 3000): Promise<CreatedLocalBook> {
    // 书名与作者一起从文件名解析（批 10 的 :556），title 与 getTitle 的语义保持一致。
    const parsedName = BookRepository.parseNameAuthor(fileName);
    const title = parsedName.title;
    await TxtTocRuleRepository.load(context);
    const booksDirectory = `${context.filesDir}/books`;
    const contentPath = `${booksDirectory}/${bookId}.txt`;
    let content: string = '';
    try {
      BookRepository.ensureDirectory(booksDirectory);
      // 同一源文件重复导入会落到同一个 contentPath 上：先把上一份删掉再拷，
      // 否则 copyFileSync 在目标已存在时会失败。上游不存副本（直接读源 uri），没有这一步。
      if (fileIo.accessSync(contentPath)) { fileIo.unlinkSync(contentPath); }
      // 同名文件重新导入仍是同一个 contentPath，缓存 key 不变；不清掉会一直读旧正文。
      BookRepository.invalidateBookContent(contentPath);
      const sourceFile = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(sourceFile.fd, contentPath);
      } finally {
        fileIo.closeSync(sourceFile);
      }
      if (fileIo.statSync(contentPath).size === 0) {
        throw new Error('TXT 文件内容为空');
      }
      content = BookRepository.readTextFile(contentPath);
    } catch (error) {
      try {
        fileIo.unlinkSync(contentPath);
      } catch (error) {
        AppLog.put(`[BookRepository] 删除损坏的正文文件失败: ${error}`);
      }
      if (error instanceof Error) { throw error; }
      throw new Error('读取 TXT 文件失败');
    }
    return await BookRepository.createLocalBook(bookId, title, contentPath, 0, 0, content,
      undefined, maxLengthWithNoToc, parsedName.author);
  }

static discardImportedCopy(book: Book): void {
    if (book.contentPath !== undefined && fileIo.accessSync(book.contentPath)) {
      fileIo.unlinkSync(book.contentPath);
    }
  }

private static parseGroupNames(value: string): string[] {
    try {
      const parsed: string[] = JSON.parse(value);
      return parsed.filter((name: string) => typeof name === 'string' && name.trim().length > 0)
        .map((name: string) => name.trim());
    } catch (error) {
      AppLog.put(`[BookRepository] 解析分组名失败: ${error}`);
      return [];
    }
  }

private static isGroupNamesField(value: string | undefined): boolean {
    try {
      const parsed: string[] = JSON.parse(decodeURIComponent(value ?? ''));
      return Array.isArray(parsed) && parsed.every((name: string) => typeof name === 'string');
    } catch (error) {
      AppLog.put(`[BookRepository] 判断分组名字段失败: ${error}`);
      return false;
    }
  }

/** 把分卷标记按位写入书目字段，全部为 false 时不写冗余数据。 */
  private static encodeVolumeFlags(volumes: boolean[] | undefined, count: number): string {
    if (volumes === undefined || volumes.length !== count || count === 0 ||
      !volumes.some((value: boolean) => value === true)) {
      return '';
    }
    return volumes.map((value: boolean) => value ? '1' : '0').join('');
  }

/** 分卷标记数量错位时整体丢弃，避免目录缩进错章。 */
  private static decodeVolumeFlags(value: string | undefined, count: number): boolean[] | undefined {
    const text = value ?? '';
    if (text.length === 0 || text.length !== count || count === 0) {
      return undefined;
    }
    const result: boolean[] = [];
    for (let index = 0; index < text.length; index++) {
      const flag = text.charAt(index);
      if (flag !== '0' && flag !== '1') { return undefined; }
      result.push(flag === '1');
    }
    return result;
  }

private static parseBookType(value: string): BookMediaType {
    if (value === 'audio' || value === 'image' || value === 'webFile') { return value; }
    return 'text';
  }

  /** 解析书架排序用的时间戳字段；非正数或非整数一律视为未记录。 */
  private static parseTimestampField(value: string | undefined): number | undefined {
    const parsed = Number(value ?? '0');
    return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : undefined;
  }

  /** 解析手动排序序号；0 是合法值（排第一），所以只排除非整数。 */
  private static parseOrderField(value: string | undefined): number | undefined {
    const parsed = Number(value ?? '');
    return Number.isSafeInteger(parsed) ? parsed : undefined;
  }

private static resolveCoverUri(context: Context, bookId: string, customCoverPath: string): string | undefined {
    if (customCoverPath.length > 0 && fileIo.accessSync(customCoverPath)) {
      return `file://${customCoverPath}`;
    }
    const embeddedCoverPath = `${context.filesDir}/covers/${bookId}.img`;
    return fileIo.accessSync(embeddedCoverPath) ? `file://${embeddedCoverPath}` : undefined;
  }

static async chooseCustomCover(context: Context, book: Book): Promise<Book | undefined> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp', '图片|.bmp'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined) { return undefined; }

const coversDirectory = `${context.filesDir}/covers`;
    BookRepository.ensureDirectory(coversDirectory);
    const customPath = `${coversDirectory}/custom-${book.id}-${Date.now()}.img`;
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.copyFileSync(source.fd, customPath);
      if (fileIo.statSync(customPath).size <= 0) {
        throw new Error('所选封面文件为空');
      }
    } catch (error) {
      if (fileIo.accessSync(customPath)) { fileIo.unlinkSync(customPath); }
      if (error instanceof Error) { throw error; }
      throw new Error('保存封面副本失败');
    } finally {
      fileIo.closeSync(source);
    }
    return BookRepository.copyWithCover(book, `file://${customPath}`, customPath);
  }

static restoreEmbeddedCover(context: Context, book: Book): Book {
    const embeddedPath = `${context.filesDir}/covers/${book.id}.img`;
    const embeddedUri = fileIo.accessSync(embeddedPath) ? `file://${embeddedPath}` : undefined;
    return BookRepository.copyWithCover(book, embeddedUri, undefined);
  }

  /**
   * 按封面地址换封面（第五表 H2-1）：上游 `BookInfoViewModel.updateCover` 写的是
   * `book.customCoverUrl = coverUrl`，这里落到本地两个字段上——
   * `coverUri` 存地址（http 直链，或 `use_default_cover` 哨兵），`customCoverUri` 清空
   * （那是「用户本地选的图片路径」，网络封面不该占这个位）。
   * 传空串表示恢复成书里自带的封面。
   */
  static applyCoverUrl(book: Book, coverUrl: string): Book {
    return BookRepository.copyWithCover(book, coverUrl.length > 0 ? coverUrl : undefined, undefined);
  }

static removeCustomCover(path: string | undefined): void {
    if (path !== undefined && path.length > 0 && fileIo.accessSync(path)) {
      fileIo.unlinkSync(path);
    }
  }

private static copyWithCover(book: Book, coverUri: string | undefined, customCoverUri: string | undefined): Book {
    const next = BookRepository.copyBook(book);
    next.coverUri = coverUri;
    next.customCoverUri = customCoverUri;
    return next;
  }

/** 复制书目并更新分组/用户元数据，避免 UI 写回时丢失进度和封面字段。 */
  static withShelfMetadata(book: Book, groupNames: string[], groupName: string, customTag: string | undefined,
    title: string = book.title, author: string = book.author, category: string = book.category,
    description: string | undefined = book.description, remark: string | undefined = book.remark): Book {
    const next = BookRepository.copyBook(book);
    next.title = title;
    next.author = author;
    next.category = category;
    next.groupName = groupName;
    next.groupNames = groupNames;
    next.description = description;
    next.remark = remark;
    next.customTag = customTag;
    return next;
  }

  /**
   * 是否需要在书架上保留。
   * 上游以 bookUrl 为准（本地书就是文件路径），缺正文的 Android 备份书目靠
   * androidOriginalPath 记住原始路径，因此这两者有其一即保留。
   */
  static isPersistableBook(book: Book): boolean {
    // 在线书（P3-E）没有本地正文文件，但有书源标识即可落库；
    // 本地书沿用旧口径：contentPath 或 androidOriginalPath 有值。
    if (BookRepository.isOnlineBook(book)) {
      return (book.origin !== undefined && book.origin.length > 0) ||
        (book.contentPath !== undefined && book.contentPath.length > 0);
    }
    return book.contentPath !== undefined || book.androidOriginalPath !== undefined;
  }

  /**
   * 把 preferences 里的书架与老目录搬进 books / chapters 两张表。
   *
   * 书名、分组、进度这些字段由 loadFromPreferences 直接解析成 Book；
   * 章节标题与字符偏移由它放进 collected 带出来，这里换算成字节偏移再写 chapters 表。
   * 字节偏移必须重新读一遍正文才能算（中文一个字 3 字节，不能按字符数乘除），
   * 所以正文文件还在的书要读一次；文件已被删的书退化成「只有标题、偏移全 0」，
   * 与缺正文书的处理一致，不会让整次搬迁失败。
   *
   * 不开事务、不写标记：事务与标记都由 RdbMigration 统一管。
   */
  static async migrateFromPreferences(context: Context, store: relationalStore.RdbStore): Promise<void> {
    const collected: LegacyBookChapters[] = [];
    const books = await BookRepository.loadFromPreferences(context, collected);
    if (books.length === 0 && collected.length === 0) { return; }
    const persisted: Book[] = [];
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (!BookRepository.isPersistableBook(book)) { continue; }
      await store.executeSql(BookRepository.upsertBookSql, BookRepository.toBookArgs(book));
      persisted.push(book);
    }
    for (let index = 0; index < collected.length; index++) {
      const legacy = collected[index];
      if (legacy === undefined || legacy.bookUrl.length === 0) { continue; }
      const rows = await BookRepository.buildLegacyChapterRows(legacy, persisted);
      // 老格式里章节标题为空的书不写章节行，否则会插进一堆空标题。
      if (rows.length === 0) { continue; }
      await store.executeSql(BookRepository.deleteChaptersByBookUrl, [legacy.bookUrl]);
      for (const row of rows) {
        await store.executeSql(BookRepository.insertChapterSql,
          BookRepository.toChapterArgs(legacy.bookUrl, row));
      }
      BookRepository.chapterCache.set(legacy.bookUrl, rows);
    }
  }

  /**
   * 把老格式的章节三元组换算成 chapters 行。
   *
   * 偏移在老格式里是字符下标，而 chapters 表存的是字节偏移；
   * 只有读到正文才算得出字节数，读不到就当作整本书没有偏移。
   */
  private static async buildLegacyChapterRows(legacy: LegacyBookChapters, books: Book[]): Promise<BookChapter[]> {
    if (legacy.titles.length === 0) { return []; }
    let charset: string | undefined = undefined;
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book.contentPath === legacy.bookUrl) {
        charset = book.charset;
        break;
      }
    }
    let content = '';
    // 老格式里缺正文的书不带偏移；偏移与标题数量对不上也当作没偏移，
    // 否则每章都会退化成「起止都覆盖全文」，字数统计会失真。
    const hasOffsets = legacy.offsets.length === legacy.titles.length;
    try {
      content = await BookRepository.readTextFileAsync(legacy.bookUrl, charset);
    } catch (error) {
      console.error(`[BookRepository] 读取旧版正文文件失败: ${error}`);
      // 正文文件已不在：章节标题仍然保留，偏移按 0 处理。
      content = '';
    }
    const offsets = hasOffsets ? legacy.offsets : [];
    return BookRepository.buildChapterRows(legacy.bookUrl, legacy.titles, offsets,
      legacy.volumes, content, charset);
  }

  /**
   * 读取书架。上游用 Room，`bookDao.flowAll` 直接查 books 表；
   * 这里同样只以库为准——老 preferences 数据已由 RdbCleanup 清掉，
   * 回退只会读到空表，所以失败时记日志并返回空书架。
   * 章节不再随书返回，页面需要时调 getChapterList 查 chapters 表。
   */
  static async loadImportedBooks(context: Context): Promise<Book[]> {
    try {
      return await BookRepository.loadBooksFromDb(context);
    } catch (error) {
      console.error(`书架读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /** 从 books 表读出全部书籍，按 `order` 升序（与上游 BookDao.flowAll 一致）。 */
  private static async loadBooksFromDb(context: Context): Promise<Book[]> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(BookRepository.selectBooksSql);
    const books: Book[] = [];
    try {
      while (resultSet.goToNextRow()) {
        books.push(BookRepository.readBookRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return books;
  }

  /**
   * 批3（r359）：按 bookUrl 读单本（上游 BookDao.getBook）。
   * 刷新目录用例要用「库里最新一行」做进度与阅读配置的保护（Book.sync 五条），
   * 所以这里必须是单行查询而不是拿书架内存里的旧对象。
   */
  static async getBookByUrl(context: Context, bookUrl: string): Promise<Book | undefined> {
    if (bookUrl.length === 0) { return undefined; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(BookRepository.selectBookByUrlSql, [bookUrl]);
    try {
      if (!resultSet.goToNextRow()) { return undefined; }
      return BookRepository.readBookRow(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /** 解析一行 books 记录。列顺序必须与 selectBooksSql 保持一致。 */
  private static readBookRow(resultSet: relationalStore.ResultSet): Book {
    const bookUrl = RdbCodec.text(resultSet, 0);
    const config = BookRepository.parseReadConfig(RdbCodec.optionalText(resultSet, 18));
    const bookTypeValue = RdbCodec.integer(resultSet, 17, 0);
    // 上游 Book 没有 isLocal 数据字段，它是 BookExtensions.isLocal 计算属性：
    // origin == 'loc_book'（或 webDav:: 前缀）或 type & BookType.local(256)。
    // 本仓在仓储层按同一口径回填，本地书 true、在线书 false，不再无条件写死 true。
    const origin = RdbCodec.optionalText(resultSet, 29);
    const isLocal = (origin === undefined || origin.length === 0 || origin === 'loc_book' ||
      origin.startsWith('webDav::')) || (bookTypeValue & BOOK_TYPE_LOCAL) !== 0;
    const groupMask = RdbCodec.integer(resultSet, 4, 0);
    const groupNames = BookGroupRepository.namesFromMask(groupMask);
    const book: Book = {
      // 上游本地书的 bookUrl 就是文件路径，id 由文件名派生，不再单独存一列。
      id: BookRepository.bookIdFromUrl(bookUrl),
      title: RdbCodec.text(resultSet, 1),
      author: RdbCodec.text(resultSet, 2),
      // kind 列（col3）本地书借用为 category，在线书还原为上游 Book.kind。
      category: RdbCodec.text(resultSet, 3),
      kind: isLocal ? undefined : RdbCodec.text(resultSet, 3),
      groupNames: groupNames,
      groupName: groupNames.length > 0 ? groupNames[0] : '',
      chapterIndex: RdbCodec.integer(resultSet, 5, 0),
      // durChapterPos 现在存章内**字符位置**（与 Index.updateReadingProgress 的写入侧一致），
      // 上游 ReaderPage 也按字符位置定位，不是百分比。这里过去整段漏了回填，
      // 导致开书时 androidCharacterPosition 恒为 undefined、每次都停在第 1 页。
      //
      // 兼容存量：readConfig 里有 chapterProgress 才是新格式（两者同时写）；
      // 没有这个键的是旧行，durChapterPos 那时存的是百分比，不能当字符位置用，
      // 否则会把 2% 读成「第 2 个字符」。旧行留 undefined，渲染侧仍按百分比定位。
      androidCharacterPosition: config.chapterProgress === undefined
        ? undefined : RdbCodec.integer(resultSet, 6, 0),
      chapterProgress: config.chapterProgress ?? RdbCodec.integer(resultSet, 6, 0),
      lastChapter: RdbCodec.text(resultSet, 7),
      chapterCount: RdbCodec.integer(resultSet, 8, 0).toString(),
      progress: 0,
      coverUri: RdbCodec.optionalText(resultSet, 15),
      customCoverUri: RdbCodec.optionalText(resultSet, 16),
      // type 列是位掩码：本地书带 256 位（bookTypeMask 写入），必须按位与还原媒体类型，
      // 否则图片书 320 / 听书 288 会被误判成 text，图片书一图一页与书架「图片」标签都会失效。
      // webFile 位（128）只在 bookType 里没有对应档时兜底，上游 getBookTypeName 也先判 image/audio。
      bookType: (bookTypeValue & BOOK_TYPE_IMAGE) !== 0 ? 'image'
        : (bookTypeValue & BOOK_TYPE_AUDIO) !== 0 ? 'audio'
        : (bookTypeValue & BOOK_TYPE_WEB_FILE) !== 0 ? 'webFile' : 'text',
      // 上游 `Book.type` 原值（`data/entities/Book.kt:78`）。上面那个 bookType 是它的
      // 单值视图，丢掉的位（webFile 与 text 并存、archive、video）只在这个字段里还在。
      type: bookTypeValue,
      fixedType: config.fixedType === true,
      // 在线书的 bookUrl 是详情页 URL，并非本地文件路径；本仓下游普遍用 contentPath 作书的逻辑主键，
      // 这里仍回填为 bookUrl（仅作 key），真正读正文时按 isLocal 分流到在线内容提供器，不读本地文件。
      contentPath: bookUrl.length > 0 ? bookUrl : undefined,
      format: isLocal ? BookRepository.normalizeFormat(RdbCodec.optionalText(resultSet, 23), bookUrl) : undefined,
      imageStyle: config.imageStyle,
      pageAnim: config.pageAnim,
      readSimulating: config.readSimulating === true,
      startDate: config.startDate,
      startChapter: config.startChapter,
      dailyChapters: config.dailyChapters,
      reSegment: config.reSegment === true,
      // 上游默认 true，所以只有显式 false 才算关；undefined 按开处理（Book.kt:485）。
      splitLongChapter: config.splitLongChapter !== false,
      // 上游默认 false，只有显式 true 才算倒序（Book.kt:478）。
      reverseToc: config.reverseToc === true,
      useReplaceRule: config.useReplaceRule,
      charset: RdbCodec.optionalText(resultSet, 14),
      description: RdbCodec.optionalText(resultSet, 11),
      remark: RdbCodec.optionalText(resultSet, 12),
      customTag: RdbCodec.optionalText(resultSet, 13),
      // tocUrl 列（col9）本地书借用为 tocRule（章节正则），在线书还原为上游 Book.tocUrl。
      androidOriginalPath: isLocal ? RdbCodec.optionalText(resultSet, 10) : undefined,
      tocRule: isLocal ? RdbCodec.optionalText(resultSet, 9) : undefined,
      tocUrl: isLocal ? undefined : RdbCodec.optionalText(resultSet, 9),
      origin: origin,
      // originName 列（col10）本地书借用为 androidOriginalPath，在线书还原为书源名。
      originName: isLocal ? undefined : RdbCodec.optionalText(resultSet, 10),
      latestChapterTime: RdbCodec.optionalInteger(resultSet, 19),
      durChapterTime: RdbCodec.optionalInteger(resultSet, 20),
      order: RdbCodec.optionalInteger(resultSet, 21),
      disableReadRecord: RdbCodec.boolean(resultSet, 22, false),
      latestChapterTitle: RdbCodec.optionalText(resultSet, 24),
      lastCheckCount: RdbCodec.integer(resultSet, 25, 0),
      wordCount: RdbCodec.optionalText(resultSet, 26),
      // 单本私密标记（:294）。这列建表起就在，过去一直没进 SELECT，
      // 导致 toBookArgs 每次把它写回 0，手工改库也会被下次保存冲掉。
      isPrivate: RdbCodec.boolean(resultSet, 27, false),
      isLocal: isLocal,
      variable: RdbCodec.optionalText(resultSet, 28),
      delTag: BookRepository.delTagFromVariable(RdbCodec.optionalText(resultSet, 28)),
      originFileName: BookRepository.variableString(RdbCodec.optionalText(resultSet, 28), 'originFileName'),
      sourceSize: BookRepository.variableNumber(RdbCodec.optionalText(resultSet, 28), 'sourceSize'),
      // 批3（r359）：lastCheckTime 在 SELECT 末尾第一列（索引 30），canUpdate 紧随其后（索引 31）。
      // 上游 Book.lastCheckTime 是自动刷新目录的节流依据，缺省 0 表示「从没查过」。
      lastCheckTime: RdbCodec.optionalInteger(resultSet, 30),
      // 默认 true 对齐上游 canUpdate 列 DEFAULT 1。
      canUpdate: RdbCodec.boolean(resultSet, 31, true),
      // syncTime 追加在 SELECT 末尾（索引 32），对齐上游 Book.syncTime 列。
      syncTime: RdbCodec.optionalInteger(resultSet, 32),
      // customIntro 追加在 SELECT 末尾（索引 33），对齐上游 Book.customIntro（Book.kt:72）。
      // 展示走 Book.getDisplayIntro() 的本地等价：customIntro 非空优先，否则回落 description。
      customIntro: RdbCodec.optionalText(resultSet, 33),
      // 上游 Book.upError 存在 type 位掩码的 16 位上（BookType.upError），
      // 自动刷新失败时置位，书架/详情页据此显示「更新出错」。
      upError: (bookTypeValue & BOOK_TYPE_UPDATE_ERROR) !== 0,
      // 批8（r362）：notShelf 位（1024）读回，未上架的书不进书架列表。
      notShelf: (bookTypeValue & BOOK_TYPE_NOT_SHELF) !== 0
    };
    book.progress = BookRepository.readProgress(book);
    return book;
  }

  /**
   * 归一化书的格式。
   * 优先信库里的 format 列；老库该列为空串时退回按路径后缀判，
   * 与 format 列落地之前的行为保持一致，避免存量书目全变 txt。
   */
  private static normalizeFormat(stored: string | undefined, bookUrl: string): LocalBookFormat {
    if (stored === 'epub' || stored === 'txt' || stored === 'pdf' || stored === 'mobi' || stored === 'umd') {
      return stored;
    }
    // 老库 format 列可能是空串：按 bookUrl 后缀回推；压缩包不会直接成书，兜底成 txt。
    const byName = BookRepository.formatFromFileName(bookUrl);
    return byName === 'archive' ? 'txt' : byName;
  }

  /**
   * 批7（:1163）：是否是本地能解析的书文件。
   *
   * 后缀清单与 `data/ArchiveImporter.ets:14 BOOK_SUFFIXES` 逐字一致 ——
   * 压缩包内的书文件用同一份口径判，两处漂移就会出现「包里能导、单独选不能导」。
   * `.zip/.cbz` 不算书文件：它们走 isArchiveUri，由压缩包链路处理。
   */
  private static isSupportedBookFile(fileName: string): boolean {
    const lower = fileName.toLowerCase();
    return lower.endsWith('.txt') || lower.endsWith('.epub') || lower.endsWith('.umd')
      || lower.endsWith('.pdf') || lower.endsWith('.mobi') || lower.endsWith('.azw3')
      || lower.endsWith('.azw');
  }

  /** 按文件名后缀判本地书形态，与上游 AppPattern.kt:46/48 两条正则同口径。 */
  private static formatFromFileName(fileName: string): LocalBookFormat | 'archive' {
    const lower = fileName.toLowerCase();
    if (lower.endsWith('.epub')) { return 'epub'; }
    if (lower.endsWith('.pdf')) { return 'pdf'; }
    if (lower.endsWith('.umd')) { return 'umd'; }
    if (lower.endsWith('.mobi') || lower.endsWith('.azw3') || lower.endsWith('.azw')) { return 'mobi'; }
    if (lower.endsWith('.zip') || lower.endsWith('.cbz')) { return 'archive'; }
    return 'txt';
  }

  /** 解析 readConfig JSON，只关心本地有对应字段的三项。 */
  private static parseReadConfig(text: string | undefined): StoredReadConfig {
    if (text === undefined || text.length === 0) { return {}; }
    try {
      return JSON.parse(text) as StoredReadConfig;
    } catch (error) {
      console.error(`[BookRepository] 解析阅读配置失败: ${error}`);
      return {};
    }
  }

  /** 由 bookUrl（本地书就是文件路径）派生书籍 id：取文件名去掉扩展名。 */
  /** 由 bookUrl 派生书目 id。接回后主键变了，id 必须跟着重算（批 10 的 :551）。 */
  static bookIdFromUrl(bookUrl: string): string {
    const fileName = BookRepository.getFileName(bookUrl);
    const dotIndex = fileName.lastIndexOf('.');
    return dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
  }

  /**
   * 两本 Book 是否同一本。上游一律按 bookUrl 判（BookInfoViewModel.kt:358 的
   * `getBook(bookUrl)`），本地 contentPath 对在线书回填为 bookUrl、对本地书回填为文件路径，
   * 是唯一不会碰撞的身份键。绝不能用派生的 id 判在架：多数在线书 URL 以「/」结尾，
   * bookIdFromUrl 取末段得到空串，大量在线书 id 都是 ''，按 id 判会把它们全误判成同一本、
   * 进而误报「已在书架」（批8 :1153/:369 实测 bug）。
   */
  static isSameBook(a: Book, b: Book): boolean {
    const aUrl = a.contentPath ?? a.androidOriginalPath ?? '';
    const bUrl = b.contentPath ?? b.androidOriginalPath ?? '';
    if (aUrl.length > 0 && bUrl.length > 0) {
      return aUrl === bUrl;
    }
    return a.id === b.id && a.id.length > 0;
  }

  /**
   * 从老 preferences 解析书架（v1–v15 全部格式），仅供首次搬迁与读库失败兜底使用。
   * collected 用于带出老格式里的章节三元组，搬迁时写 chapters 表；日常加载传空数组即可。
   */
  private static async loadFromPreferences(context: Context, collected: LegacyBookChapters[]): Promise<Book[]> {
    try {
      const store = await preferences.getPreferences(context, BookRepository.preferenceName);
      await TxtTocRuleRepository.load(context);
      const value = await store.get('books', '');
      if (typeof value !== 'string' || (!value.startsWith('v1\n') && !value.startsWith('v2\n') && !value.startsWith('v3\n') && !value.startsWith('v4\n') && !value.startsWith('v5\n') && !value.startsWith('v6\n') && !value.startsWith('v7\n') && !value.startsWith('v8\n') && !value.startsWith('v9\n') && !value.startsWith('v10\n') && !value.startsWith('v11\n') && !value.startsWith('v12\n') && !value.startsWith('v13\n') && !value.startsWith('v14\n') && !value.startsWith('v15\n'))) {
        return [];
      }
      const isVersion15 = value.startsWith('v15\n');
      const isVersion14 = isVersion15 || value.startsWith('v14\n');
      const isVersion13 = isVersion14 || value.startsWith('v13\n');
      const isVersion12 = isVersion13 || value.startsWith('v12\n');
      const isVersion11 = isVersion12 || value.startsWith('v11\n');
      const isVersion10 = isVersion11 || value.startsWith('v10\n');
      const isVersion9 = isVersion10 || value.startsWith('v9\n');
      const isVersion8 = isVersion9 || value.startsWith('v8\n');
      const isVersion7 = isVersion8 || value.startsWith('v7\n');
      const isVersion6 = isVersion7 || value.startsWith('v6\n');
      const isVersion5 = isVersion6 || value.startsWith('v5\n');
      const isVersion4 = isVersion5 || value.startsWith('v4\n');
      const isVersion3 = isVersion4 || value.startsWith('v3\n');
      const isVersion2 = value.startsWith('v2\n');
      const books: Book[] = [];
      const records = value.substring(3).split('\n');
      for (let index = 0; index < records.length; index++) {
        const fields = records[index].split('|');
        const maximumFields = isVersion15 ? 33 : isVersion14 ? 30 : isVersion13 ? 28 : isVersion12 ? 27 : isVersion11 ? 25 : isVersion10 ? 24 : isVersion9 ? 22 : isVersion8 ? 21 : isVersion7 ? 20 : isVersion6 ? 19 : isVersion5 ? 18 : isVersion4 ? 9 : isVersion3 ? 8 : isVersion2 ? 4 : 3;
        if (fields.length < 2 || fields.length > maximumFields) {
          continue;
        }
        const field27IsGroupNames = isVersion13 && BookRepository.isGroupNamesField(fields[27]);
        const savedGroupNames = field27IsGroupNames
          ? BookRepository.parseGroupNames(decodeURIComponent(fields[27] ?? '[]')) : undefined;
        // 兼容 N 版旧 v13/v14（27 位为规则）与 E 版 v13/v14（27 位为分组）。
        const savedTocRule = fields.length >= 30 ? decodeURIComponent(fields[29] ?? '')
          : isVersion14 && !field27IsGroupNames ? decodeURIComponent(fields[27] ?? '')
          : isVersion13 && !field27IsGroupNames ? decodeURIComponent(fields[27] ?? '') : '';
        const id = decodeURIComponent(fields[0]);
        const title = decodeURIComponent(fields[1]);
        let chapterIndex: number = 0;
        let chapterProgress: number = 0;
        if ((isVersion2 || isVersion3) && fields.length >= 4) {
          const parsedIndex = Number(fields[2]);
          const parsedProgress = Number(fields[3]);
          if (Number.isInteger(parsedIndex) && parsedIndex >= 0) {
            chapterIndex = parsedIndex;
          }
          if (Number.isFinite(parsedProgress)) {
            chapterProgress = Math.max(0, Math.min(100, parsedProgress));
          }
        } else if (!isVersion2 && !isVersion3 && fields.length === 3) {
          const legacyProgress = Number(fields[2]);
          if (Number.isFinite(legacyProgress)) {
            chapterProgress = Math.max(0, Math.min(100, legacyProgress));
          }
        }
        const path = `${context.filesDir}/books/${id}.txt`;
        if (isVersion5 && fields[9] === '1') {
          const savedIndex = Number(fields[2] ?? '0');
          const savedPosition = Number(fields[11] ?? '0');
          const savedProgress = Number(fields[17] ?? '0');
          const originalPath = decodeURIComponent(fields[10] ?? '');
          const savedChapterCount = decodeURIComponent(fields[13] ?? '0');
          const savedCategory = decodeURIComponent(fields[14] ?? '本地');
          const savedGroupName = decodeURIComponent(fields[15] ?? '本地未分组');
          const savedLastChapter = decodeURIComponent(fields[16] ?? '');
          const savedTitles = (fields[6] ?? '').split(';').filter((item: string) => item.length > 0)
            .map((item: string) => decodeURIComponent(item));
          const savedOffsets = (fields[7] ?? '').split(',').map((item: string) => Number(item))
            .filter((item: number) => Number.isInteger(item) && item >= 0);
          books.push({
            id: id,
            title: title,
            author: decodeURIComponent(fields[5] ?? '未知作者'),
            category: savedCategory,
            groupName: savedGroupName,
            groupNames: savedGroupNames,
            tocRule: savedTocRule.length > 0 ? savedTocRule : undefined,
            chapterIndex: Number.isInteger(savedIndex) && savedIndex >= 0 ? savedIndex : 0,
            chapterProgress: chapterProgress,
            lastChapter: savedLastChapter,
            progress: Number.isFinite(savedProgress) ? Math.max(0, Math.min(100, savedProgress)) : 0,
            coverUri: BookRepository.resolveCoverUri(context, id, isVersion11 ? decodeURIComponent(fields[24] ?? '') : ''),
            customCoverUri: isVersion11 ? decodeURIComponent(fields[24] ?? '') || undefined : undefined,
            bookType: isVersion12 ? BookRepository.parseBookType(decodeURIComponent(fields[25] ?? 'text')) : 'text',
            fixedType: isVersion12 && fields[26] === '1',
            chapterCount: savedChapterCount,
            description: decodeURIComponent(fields[12] ?? ''),
            remark: isVersion10 ? decodeURIComponent(fields[22] ?? '') : undefined,
            customTag: isVersion10 ? decodeURIComponent(fields[23] ?? '') : undefined,
            androidOriginalPath: originalPath,
            androidCharacterPosition: Number.isInteger(savedPosition) && savedPosition >= 0 ? savedPosition : 0,
            format: fields[4] === 'epub' ? 'epub' : 'txt',
            imageStyle: isVersion6 ? decodeURIComponent(fields[18] ?? 'DEFAULT') : undefined,
            charset: isVersion7 ? decodeURIComponent(fields[19] ?? '') || undefined : undefined,
            reSegment: isVersion8 && fields[20] === '1',
            latestChapterTime: isVersion15 ? BookRepository.parseTimestampField(fields[30]) : undefined,
            durChapterTime: isVersion15 ? BookRepository.parseTimestampField(fields[31]) : undefined,
            order: isVersion15 ? BookRepository.parseOrderField(fields[32]) : undefined,
            isLocal: true
          });
          // 缺正文的书没有正文文件，章节只能带出标题；字节偏移算不出来，搬迁时留 NULL。
          if (savedTitles.length > 0) {
            collected.push({
              bookUrl: originalPath,
              titles: savedTitles,
              offsets: [],
              volumes: isVersion14
                ? (BookRepository.decodeVolumeFlags(fields[28], savedTitles.length) ?? []) : []
            });
          }
          continue;
        }
        if (fileIo.accessSync(path)) {
          if (isVersion3 && fields[4] === 'epub') {
            const chapterTitles = (fields[6] ?? '').split(';')
              .filter((item: string) => item.length > 0)
              .map((item: string) => decodeURIComponent(item));
            const chapterOffsets = (fields[7] ?? '').split(',')
              .map((item: string) => Number(item))
              .filter((item: number) => Number.isInteger(item) && item >= 0);
            const safeIndex = Math.max(0, Math.min(Math.max(0, chapterTitles.length - 1), chapterIndex));
            const safeProgress = Math.max(0, Math.min(100, chapterProgress));
            const savedSize = Number(fields[8] ?? '0');
            const savedPosition = Number(fields[11] ?? '0');
            const savedWholeProgress = Number(fields[17] ?? '0');
            const savedCategory = isVersion5 ? decodeURIComponent(fields[14] ?? '本地') : '本地';
            const savedGroupName = isVersion5 ? decodeURIComponent(fields[15] ?? '本地未分组') : '本地未分组';
              const savedLastChapter = isVersion5 ? decodeURIComponent(fields[16] ?? '') : '';
            books.push({
              id: id,
              title: title,
              author: decodeURIComponent(fields[5] ?? '本地 EPUB'),
              category: savedCategory,
              groupName: savedGroupName,
              groupNames: savedGroupNames,
              tocRule: savedTocRule.length > 0 ? savedTocRule : undefined,
              chapterIndex: safeIndex,
              chapterProgress: safeProgress,
              lastChapter: chapterTitles[safeIndex] ?? (savedLastChapter.length > 0 ? savedLastChapter : '全文'),
              progress: isVersion5 && Number.isFinite(savedWholeProgress)
                ? Math.max(0, Math.min(100, savedWholeProgress))
                : chapterTitles.length > 0 ? (safeIndex + safeProgress / 100) / chapterTitles.length * 100 : 0,
              coverUri: BookRepository.resolveCoverUri(context, id, isVersion11 ? decodeURIComponent(fields[24] ?? '') : ''),
              customCoverUri: isVersion11 ? decodeURIComponent(fields[24] ?? '') || undefined : undefined,
              bookType: isVersion12 ? BookRepository.parseBookType(decodeURIComponent(fields[25] ?? 'text')) : 'text',
              fixedType: isVersion12 && fields[26] === '1',
              description: decodeURIComponent(fields[12] ?? ''),
              remark: isVersion10 ? decodeURIComponent(fields[22] ?? '') : undefined,
              customTag: isVersion10 ? decodeURIComponent(fields[23] ?? '') : undefined,
              chapterCount: chapterTitles.length.toString(),
              contentPath: path,
              format: 'epub',
              imageStyle: isVersion6 ? decodeURIComponent(fields[18] ?? 'DEFAULT') : undefined,
              charset: isVersion7 ? decodeURIComponent(fields[19] ?? '') || undefined : undefined,
              reSegment: isVersion8 && fields[20] === '1',
              androidCharacterPosition: isVersion5 && Number.isInteger(savedPosition) && savedPosition >= 0
                ? savedPosition : 0,
              latestChapterTime: isVersion15 ? BookRepository.parseTimestampField(fields[30]) : undefined,
              durChapterTime: isVersion15 ? BookRepository.parseTimestampField(fields[31]) : undefined,
              order: isVersion15 ? BookRepository.parseOrderField(fields[32]) : undefined,
              isLocal: true
            });
            // 老格式里的章节标题与字符偏移带出去，搬迁时换算成字节偏移写 chapters 表。
            if (chapterTitles.length > 0) {
              collected.push({
                bookUrl: path,
                titles: chapterTitles,
                offsets: chapterOffsets.length === chapterTitles.length ? chapterOffsets : [],
                volumes: isVersion14
                  ? (BookRepository.decodeVolumeFlags(fields[28], chapterTitles.length) ?? []) : []
              });
            }
          } else {
            const savedCharset = isVersion7 ? decodeURIComponent(fields[19] ?? '') : '';
            const savedTitles = (fields[6] ?? '').split(';')
              .filter((item: string) => item.length > 0)
              .map((item: string) => decodeURIComponent(item));
            const savedOffsets = (fields[7] ?? '').split(',')
              .map((item: string) => Number(item))
              .filter((item: number) => Number.isInteger(item) && item >= 0);
            const created = await BookRepository.createLocalBook(id, title, path, chapterIndex,
              chapterProgress, undefined, savedCharset.length > 0 ? savedCharset : undefined);
            const localBook = created.book;
            // 从 v5 起恢复 TXT 书目的作者、分类、分组和简介，避免冷启动回到导入默认值。
            if (fields.length > 5) {
              localBook.author = decodeURIComponent(fields[5] ?? localBook.author);
            }
            if (isVersion5) {
              localBook.category = decodeURIComponent(fields[14] ?? '本地');
              localBook.groupName = decodeURIComponent(fields[15] ?? '本地未分组');
              localBook.description = decodeURIComponent(fields[12] ?? '');
            }
            localBook.customCoverUri = isVersion11 ? decodeURIComponent(fields[24] ?? '') || undefined : undefined;
            localBook.groupNames = savedGroupNames;
            localBook.tocRule = savedTocRule.length > 0 ? savedTocRule : undefined;
            localBook.bookType = isVersion12 ? BookRepository.parseBookType(decodeURIComponent(fields[25] ?? 'text')) : 'text';
            localBook.fixedType = isVersion12 && fields[26] === '1';
            localBook.coverUri = BookRepository.resolveCoverUri(context, id, localBook.customCoverUri ?? '');
            const savedPosition = Number(fields[11] ?? '0');
            localBook.androidCharacterPosition = isVersion5 && Number.isInteger(savedPosition) && savedPosition >= 0
              ? savedPosition : 0;
            const savedWholeProgress = Number(fields[17] ?? '0');
            if (isVersion5 && Number.isFinite(savedWholeProgress)) {
              localBook.progress = Math.max(0, Math.min(100, savedWholeProgress));
            }
            localBook.reSegment = isVersion8 && fields[20] === '1';
            localBook.remark = isVersion10 ? decodeURIComponent(fields[22] ?? '') : undefined;
            localBook.customTag = isVersion10 ? decodeURIComponent(fields[23] ?? '') : undefined;
            if (savedTitles.length > 0 && savedOffsets.length === savedTitles.length) {
              const safeIndex = Math.max(0, Math.min(savedTitles.length - 1, chapterIndex));
              // 章节标题与字符偏移交给 collected，搬迁时换算成字节偏移写 chapters 表。
              localBook.chapterIndex = safeIndex;
              localBook.lastChapter = savedTitles[safeIndex] ?? localBook.lastChapter;
              localBook.chapterCount = savedTitles.length.toString();
              collected.push({
                bookUrl: path,
                titles: savedTitles,
                offsets: savedOffsets,
                volumes: isVersion14
                  ? (BookRepository.decodeVolumeFlags(fields[28], savedTitles.length) ?? []) : []
              });
            }
            if (isVersion6) { localBook.imageStyle = decodeURIComponent(fields[18] ?? 'DEFAULT'); }
            if (isVersion15) {
              localBook.latestChapterTime = BookRepository.parseTimestampField(fields[30]);
              localBook.durChapterTime = BookRepository.parseTimestampField(fields[31]);
              localBook.order = BookRepository.parseOrderField(fields[32]);
            }
            books.push(localBook);
          }
        }
      }
      return books;
    } catch (error) {
      console.error(`[BookRepository] 扫描本地书目失败: ${error}`);
      return [];
    }
  }

static saveImportedBooks(context: Context, books: Book[]): Promise<void> {
    const operation = BookRepository.saveQueue.then(async (): Promise<void> => {
      try {
        const store = await RdbStore.getStore(context);
        await RdbSchema.ensure(store);
        // 整批书目一个事务：书架是一次整体覆盖，中途失败就一条都不落。
        await store.beginTransaction();
        try {
          for (let index = 0; index < books.length; index++) {
            const book = books[index];
            if (!BookRepository.isPersistableBook(book)) { continue; }
            await store.executeSql(BookRepository.upsertBookSql, BookRepository.toBookArgs(book));
          }
          await store.commit();
        } catch (error) {
          await store.rollBack();
          if (error instanceof Error) { throw error; }
          throw new Error('本地书架数据保存失败');
        }
      } catch (error) {
        if (error instanceof Error) {
          throw new Error(`本地书架数据保存失败：${error.message}`);
        }
        throw new Error('本地书架数据保存失败');
      }
    });
    BookRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 整本重建一本书的章节行：先删该书的全部行，再逐行插入。
   *
   * 与上游 BookChapterDao 的 delByBook + insert 一致，章节只要变了就整本重来，不做行级 diff。
   * 章节已从 Book 里拆出来，所以由产出章节的调用方（导入、换编码、改正文、重算目录）显式调这里。
   */
  static async saveChapters(context: Context, bookUrl: string, chapters: BookChapter[]): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.beginTransaction();
    try {
      await store.executeSql(BookRepository.deleteChaptersByBookUrl, [bookUrl]);
      // 多行 INSERT 批量写：一次 SQL 写 BATCH 章，1362 章从 1362 次往返降到 28 次。
      //
      // 不用 store.batchInsert：它按 ValuesBucket 的键拼 SQL 且不加反引号，
      // 而 chapters 有个列叫 index（SQLite 关键字），拼出来 ...,index,... 直接报语法错
      //（hilog: BatchInsert:statement is nullptr, table:chapters），插入无效且不抛异常。
      // 这里自己拼占位符，列名带反引号，走 executeSql。
      const BATCH = 50; // 50 × 18 = 900 个绑定值，低于 SQLite 999 参数上限
      for (let offset = 0; offset < chapters.length; offset += BATCH) {
        const end = Math.min(offset + BATCH, chapters.length);
        const placeholders: string[] = [];
        const args: relationalStore.ValueType[] = [];
        for (let index = offset; index < end; index++) {
          placeholders.push('(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
          const rowArgs = BookRepository.toChapterArgs(bookUrl, chapters[index]);
          for (let argIndex = 0; argIndex < rowArgs.length; argIndex++) {
            args.push(rowArgs[argIndex]);
          }
        }
        await store.executeSql(
          'INSERT OR REPLACE INTO `chapters` (' + BookRepository.chapterColumns + ') VALUES ' +
          placeholders.join(', '), args);
      }
      await store.commit();
    } catch (error) {
      await store.rollBack();
      if (error instanceof Error) {
        throw new Error(`章节数据保存失败：${error.message}`);
      }
      throw new Error('章节数据保存失败');
    }
    // 写完顺手刷新缓存，页面随后同步取章节就是新目录。
    BookRepository.chapterCache.set(bookUrl, chapters);
  }

  /**
   * 在线目录落库后回写书的三个计数：totalChapterNum / lastCheckTime / latestChapterTitle。
   *
   * 对应上游 BookChapterList.kt:171-174（lastCheckTime / totalChapterNum / latestChapterTitle
   * 三个值一起写）。lastCheckTime 必须写：它是刷新的 10 分钟节流依据（ReadBook.kt:1818），
   * 不写会让刚抓完的目录立刻又被刷一遍。
   * 同时改内存里的 book，同一个页面内的 TocRefreshUseCase.needsCheck 才会返回 false。
   */
  static async touchTocMeta(context: Context, book: Book, chapters: BookChapter[]): Promise<void> {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0 || chapters.length === 0) { return; }
    const latest = chapters[chapters.length - 1].title;
    const now = Date.now();
    book.lastCheckTime = now;
    book.chapterCount = String(chapters.length);
    book.latestChapterTitle = latest;
    try {
      const store = await RdbStore.getStore(context);
      await RdbSchema.ensure(store);
      await store.executeSql(
        'UPDATE `books` SET `totalChapterNum` = ?, `lastCheckTime` = ?, `latestChapterTitle` = ? ' +
        'WHERE `bookUrl` = ?',
        [chapters.length, now, latest, bookUrl]);
    } catch (error) {
      AppLog.put(`[BookRepository] 回写目录计数失败: ${error}`);
    }
  }

  /** 删一本书的全部章节行。外键 CASCADE 在 relationalStore 里实测不生效，删书必须手动调这里。 */
  static async deleteChapters(context: Context, bookUrl: string): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql(BookRepository.deleteChaptersByBookUrl, [bookUrl]);
    BookRepository.chapterCache.delete(bookUrl);
  }

  /**
   * 取当前最小 order，供置顶（批 7 的 `:284`）算新序号；空表返回 0。
   * 上游 BookDao.getMinOrder 同样是 min(order) ?: 0。
   */
  static async getMinOrder(context: Context): Promise<number> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql('SELECT MIN(`order`) AS `minOrder` FROM `books`');
    try {
      if (!resultSet.goToFirstRow()) { return 0; }
      return RdbCodec.optionalInteger(resultSet, 0) ?? 0;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 置顶：order 落到比现有最小值更小，并把 durChapterTime 刷成当前时间。
   *
   * 对齐上游 `BookRepository.topBook`。注意只有「手动排序」档读 order、
   * 「按最近阅读」档读 durChapterTime，其它排序档下点了置顶屏幕上看不出变化——
   * 那是上游行为（order 已落库，切回手动排序就能看到它在最前），不要为了
   * 「看起来有效」去改排序设置。
   */
  static async topBook(context: Context, book: Book): Promise<void> {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const minOrder = await BookRepository.getMinOrder(context);
    const args: relationalStore.ValueType[] = [minOrder - 1, Date.now(), bookUrl];
    await store.executeSql('UPDATE `books` SET `order` = ?, `durChapterTime` = ? WHERE `bookUrl` = ?', args);
  }

  /** 单独为某本书开/关阅读记录，对应上游 BookDao.setReadRecordDisabled。 */
  static async setDisableReadRecord(context: Context, bookUrl: string, disabled: boolean): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const args: relationalStore.ValueType[] = [disabled ? 1 : 0, bookUrl];
    await store.executeSql('UPDATE `books` SET `disableReadRecord` = ? WHERE `bookUrl` = ?', args);
  }

  /**
   * 单独切换「允许更新」开关（:289），对应上游 BookInfoViewModel.toggleCanUpdate。
   * 只更新 canUpdate 一列，不整行覆盖 —— 整行写回会顺带冲掉别人正在写的阅读进度。
   */
  static async setBookCanUpdate(context: Context, bookUrl: string, canUpdate: boolean): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const args: relationalStore.ValueType[] = [canUpdate ? 1 : 0, bookUrl];
    await store.executeSql('UPDATE `books` SET `canUpdate` = ? WHERE `bookUrl` = ?', args);
  }

  /**
   * 单独记一本书的进度同步时刻，对应上游 `BookDao.upSyncTime(bookUrl, syncTime)`。
   *
   * 只更新 syncTime 一列，不整行覆盖 —— 整行写回会顺带冲掉别人正在写的阅读进度。
   * 上游在 `ReadBook.onProgressUploaded` 里于进度上传成功后调它，本地由
   * `Index.pushBookProgress` 在 WebDAV 上传成功后调，两处语义一致。
   */
  static async updateBookSyncTime(context: Context, bookUrl: string, syncTime: number): Promise<void> {
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const args: relationalStore.ValueType[] = [syncTime, bookUrl];
    await store.executeSql('UPDATE `books` SET `syncTime` = ? WHERE `bookUrl` = ?', args);
  }

  /**
   * 批量把若干本书挪到指定分组（批 5 的 :146）。
   *
   * 走「替换」语义：书的 group 列被整体覆盖成目标分组，与批 4 的规则同步（只加不减）相反。
   * group 列是位掩码不是名字，必须走 maskFromNames；掩码在本地是加法累加
   * （BookGroupRepository.maskFromNames 里 `mask += group.groupId`），不能用位或——
   * ArkTS 的 `|` 只保留低 32 位，而本地 groupId 会到 2^52 量级。
   * 传空 groupName 表示移回「本地未分组」（掩码 0）。
   */
  static async setBooksGroup(context: Context, bookKeys: string[], groupName: string): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const groupMask = BookGroupRepository.maskFromNames(groupName.length > 0 ? [groupName] : []);
    for (let index = 0; index < bookKeys.length; index += 1) {
      const key = bookKeys[index];
      if (key === undefined || key.length === 0) { continue; }
      await store.executeSql('UPDATE `books` SET `group` = ? WHERE `bookUrl` = ?', [groupMask, key]);
    }
  }

  /**
   * 批量把若干本书设成**多个**分组（H-5：上游 GroupSelectSheet 是多选，
   * BookInfoSheets.kt:144-177 用 `selectedGroupId ± group.groupId` 加减掩码）。
   *
   * 与 setBooksGroup 的差别只在 groupNames 是数组：传空数组 = 移回「本地未分组」（掩码 0），
   * 传多个名字时 maskFromNames 会把各 groupId 相加得到组合掩码。
   */
  static async setBooksGroups(context: Context, bookKeys: string[], groupNames: string[]): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const groupMask = BookGroupRepository.maskFromNames(groupNames);
    for (let index = 0; index < bookKeys.length; index += 1) {
      const key = bookKeys[index];
      if (key === undefined || key.length === 0) { continue; }
      await store.executeSql('UPDATE `books` SET `group` = ? WHERE `bookUrl` = ?', [groupMask, key]);
    }
  }

  /**
   * 批量删书（批 5 的 :148 / :149）。逐本走 deleteBook，保证章节表一起清。
   * deleteSource 只决定删完后要不要清应用内导入副本（book.contentPath），
   * 用户的原始文件从来不由应用删除。
   */
  static async deleteBooks(context: Context, books: Book[], deleteSource: boolean): Promise<void> {
    for (let index = 0; index < books.length; index += 1) {
      const book = books[index];
      if (book === undefined) { continue; }
      // 上游 DeleteBooksUseCase.kt:16-23：非本地书先让书源跑一次 delBookShelf 回调，再删章节与书目。
      // 回调失败只记日志，不影响删书（与上游 callBackBook 的 onError 一致）。
      if (book.isLocal !== true) {
        BookSourceCallback.callBackBook(CALLBACK_EVENT_DEL_BOOK_SHELF, book.origin ?? '', book);
      }
      await BookRepository.deleteBook(context, book);
      if (deleteSource) {
        try {
          BookRepository.discardImportedCopy(book);
        } catch (error) {
          // 副本清理失败不影响书目删除，避免整批中断。
          AppLog.put(`清理导入副本失败: ${book.title}`);
        }
      }
    }
  }

  /**
   * 拖拽重排后重写 order（批 5 的 :138）。
   *
   * 公式与上游 BookshelfViewModel.saveBookOrder 一致：倒序时 maxOrder - index，否则 index + 1。
   * 注意：本地只有「手动」排序（bookSort === 3）会读 order 列，其它排序方式下
   * 拖完屏幕不会有变化，这是上游行为（BookshelfSort.compareBySort 六档里只手动那档读 order），
   * 不是没生效；order 仍然必须落库，切回手动排序时才看得出顺序。
   */
  static async saveBookOrder(context: Context, ordered: Book[], descending: boolean): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const maxOrder = ordered.length;
    for (let index = 0; index < ordered.length; index += 1) {
      const book = ordered[index];
      if (book === undefined) { continue; }
      const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
      if (bookUrl.length === 0) { continue; }
      const value = descending ? maxOrder - index : index + 1;
      await store.executeSql('UPDATE `books` SET `order` = ? WHERE `bookUrl` = ?', [value, bookUrl]);
    }
  }

  /**
   * 删除一本书：先删章节行，再删 books 行。
   *
   * 照上游 DeleteBooksUseCase：外键 CASCADE 在 relationalStore 里实测不生效，
   * 章节行必须手动删；顺序与上游一致（先章节、后 books），
   * 中途失败时事务回滚，不会留下没有书主的章节行。
   * 注意 saveImportedBooks 只做 upsert，不会清理缺席的书——删书一律走这里。
   */
  static async deleteBook(context: Context, book: Book): Promise<void> {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.beginTransaction();
    try {
      await store.executeSql(BookRepository.deleteChaptersByBookUrl, [bookUrl]);
      await store.executeSql(BookRepository.deleteBookSql, [bookUrl]);
      // 批8 B 组（:370-:374）：删书连带清知识库五表，与上游 DeleteBooksUseCase 一致。
      // 放在同一事务里，保证不会留下没有书主的角色/事件行（私密书角色名残留即数据泄漏）。
      const knowledgeTables: string[] = [
        'book_character_profiles', 'book_character_events', 'book_character_relations',
        'book_knowledge_entries', 'book_outline_nodes'
      ];
      for (let i = 0; i < knowledgeTables.length; i++) {
        await store.executeSql(`delete from ${knowledgeTables[i]} where bookUrl = ?`, [bookUrl]);
      }
      await store.commit();
    } catch (error) {
      await store.rollBack();
      if (error instanceof Error) {
        throw new Error(`删除书籍失败：${error.message}`);
      }
      throw new Error('删除书籍失败');
    }
    BookRepository.chapterCache.delete(bookUrl);
    // 删书时同步清掉这本书落盘的 EPUB 内嵌图与 PDF 页图（批 5 / 批 7）；非该格式没有对应目录，clearAssets 静默返回。
    EpubRepository.clearAssets(context, BookRepository.bookIdFromUrl(bookUrl));
    PdfRepository.clearAssets(context, BookRepository.bookIdFromUrl(bookUrl));
    // 批 11：删书时同步删除 EPUB 行内样式 sidecar（老书没有这个文件，忽略即可）。
    try {
      const stylesPath = `${context.filesDir}/books/${BookRepository.bookIdFromUrl(bookUrl)}.styles.json`;
      if (fileIo.accessSync(stylesPath)) {
        fileIo.unlinkSync(stylesPath);
      }
    } catch (_) {
      // sidecar 不存在或删除失败都不影响删书主流程。
    }
  }

  /**
   * 换源落库（P8）：单事务删旧书行+旧章节、插新书行，对齐上游 ChangeBookSourceUseCase.changeTo 的事务。
   * 换源会改变 contentPath（books 主键），必须删旧主键再插新主键，否则书架残留两本。
   * 新目录由在线 provider 按新 origin/tocUrl 异步重拉，不在此写章节行。
   * 任一 SQL 失败整体回滚，原书与进度保持不变。
   */
  static async changeSourceBook(context: Context, oldBookUrl: string, newBook: Book): Promise<void> {
    if (oldBookUrl.length === 0) { return; }
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.beginTransaction();
    try {
      await store.executeSql(BookRepository.deleteChaptersByBookUrl, [oldBookUrl]);
      await store.executeSql(BookRepository.deleteBookSql, [oldBookUrl]);
      await store.executeSql(BookRepository.upsertBookSql, BookRepository.toBookArgs(newBook));
      await store.commit();
    } catch (error) {
      await store.rollBack();
      throw error instanceof Error ? error : new Error('换源写库失败');
    }
    BookRepository.chapterCache.delete(oldBookUrl);
    BookRepository.clearChapterCache();
  }

  /** 启动清扫 epub-assets 与 pdf-pages 下不属于任何在架书 id 的孤儿目录（批 5 / 批 7）。异步，不阻塞启动。 */
  static async clearOrphanLocalAssets(context: Context): Promise<void> {
    const books = await BookRepository.loadImportedBooks(context);
    const ids: string[] = [];
    for (const item of books) {
      ids.push(item.id);
    }
    await EpubRepository.clearOrphanAssets(context, ids);
    await PdfRepository.clearOrphanAssets(context, ids);
  }

  /**
   * 把一本书的章节行读进内存缓存，供页面上的同步访问器使用。
   *
   * 上游页面读目录是同步的（Room DAO 直接返回 List<BookChapter>），
   * relationalStore 的查询必然异步，所以这里在页面 aboutToAppear 时先读一次，
   * 之后 cachedChapterTitles 之类的同步函数就能直接用，页面代码不必逐个改 await。
   * 数据来源始终是 chapters 表，缓存只是异步存储对同步 DAO 的等价物。
   */
  static async loadChapters(context: Context, book: Book): Promise<BookChapter[]> {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return []; }
    // 同一本书的目录加载合并成一次（本地自建，上游无同名符号，理由见 chapterLoads 的注释）。
    // 打开一本书时书架页与阅读页会各调一次，没有合并就会同时发两个整本目录请求、
    // 写两遍库（两次删除+插入互相踩）。
    const inFlight = BookRepository.chapterLoads.get(bookUrl);
    if (inFlight !== undefined) {
      return inFlight;
    }
    const job = BookRepository.loadChaptersInner(context, book, bookUrl);
    BookRepository.chapterLoads.set(bookUrl, job);
    try {
      return await job;
    } finally {
      BookRepository.chapterLoads.delete(bookUrl);
    }
  }

  private static async loadChaptersInner(
    context: Context, book: Book, bookUrl: string
  ): Promise<BookChapter[]> {
    // 每次加载前清空上次错误，避免上一本的失败提示串到这一本。
    BookRepository.lastTocError = '';
    // 在线书目录：先库后网（对应上游 ReadBookViewModel.loadChapterListAwait 的在线分支）。
    if (BookRepository.isOnlineBook(book)) {
      const provider = BookRepository.onlineProvider;
      if (provider === undefined) { return []; }
      // ① 目录以库为准。上游用 Room 同步 DAO 直读 chapters 表，页面一开就有目录；
      //    这里等价地先查 relationalStore。少了这一步，每次打开目录页/阅读器都要重抓整本目录
      //    （实测 992 章的源站单次要 1.3~2.1 秒，正文首屏也被这笔开销拖住）。
      try {
        const stored = await BookRepository.getChapterList(context, bookUrl);
        if (stored.length > 0) {
          BookRepository.chapterCache.set(bookUrl, stored);
          return stored;
        }
      } catch (error) {
        AppLog.put(`[BookRepository] 读本地目录失败，转网络: ${error}`);
      }
      // ② 库里确实没有（新书，或上次抓取就失败）才联网；抓到就落库，下次直接走 ①。
      //    上游 loadChapterListAwait 成功后同样 delByBook + insert（整本重建，不做行级 diff）。
      try {
        const remote = await provider.getChapterList(book);
        if (remote.length > 0) {
          await BookRepository.saveChapters(context, bookUrl, remote);
          await BookRepository.touchTocMeta(context, book, remote);
          // 上游写库后直接同步读 Room DAO，页面下一次读就能拿到目录；本地在仓储与界面之间
          // 多了一层 chapterCache，写库后不同步更新它，cachedChapterTitles() 读到的还是空数组，
          // 详情页「查看目录」会误报「这本书暂时没有可查看的本地目录」。
          BookRepository.chapterCache.set(bookUrl, remote);
        } else {
          BookRepository.chapterCache.set(bookUrl, remote);
        }
        return remote;
      } catch (error) {
        const message = error instanceof Error ? error.message : `${error}`;
        BookRepository.lastTocError = message;
        AppLog.put(`[BookRepository] 在线目录加载失败: ${error}`);
        return [];
      }
    }
    const chapters = await BookRepository.getChapterList(context, bookUrl);
    BookRepository.chapterCache.set(bookUrl, chapters);
    return chapters;
  }

  /** 同步取缓存里的章节行；没加载过就是空数组，与上游没有目录时的行为一致。 */
  static cachedChapters(book: Book): BookChapter[] {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return []; }
    return BookRepository.chapterCache.get(bookUrl) ?? [];
  }

  /** 同步取章节标题列表，等价于上游 BookChapter 列表的 title 投影。 */
  static cachedChapterTitles(book: Book): string[] {
    const rows = BookRepository.cachedChapters(book);
    const titles: string[] = [];
    rows.forEach((row: BookChapter) => {
      titles.push(row.title);
    });
    return titles;
  }

  /** 同步取章节结束偏移（字符外的字节偏移），等价于旧的 chapterOffsets。 */
  static cachedChapterOffsets(book: Book): number[] {
    const rows = BookRepository.cachedChapters(book);
    const offsets: number[] = [0];
    rows.forEach((row: BookChapter) => {
      offsets.push(row.end ?? 0);
    });
    return offsets;
  }

  /** 同步取分卷标记列表，等价于旧的 chapterVolumes。 */
  static cachedChapterVolumes(book: Book): boolean[] {
    const rows = BookRepository.cachedChapters(book);
    const volumes: boolean[] = [];
    rows.forEach((row: BookChapter) => {
      volumes.push(row.isVolume);
    });
    return volumes;
  }

  /** 把一本书摊成 books 表的 36 个绑定值，顺序必须与 upsertBookSql 一致。 */
  private static toBookArgs(book: Book): relationalStore.ValueType[] {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    // 上游 originName 列：本地书借用为 androidOriginalPath（导入源文件名），
    // 在线书还原为书源名（对齐上游 Book.originName）。
    const originName = book.isLocal
      ? (book.androidOriginalPath ?? BookRepository.getFileName(bookUrl))
      : (book.originName ?? BookRepository.getFileName(bookUrl));
    const groupNames = book.groupNames ?? ((book.groupName ?? '').length > 0 ? [book.groupName as string] : []);
    // useReplaceRule 为 undefined 时 JSON.stringify 会丢掉该键，
    // 正好对应上游「ReadConfig.useReplaceRule = null 表示跟随全局默认」的语义
    const readConfig: StoredReadConfig = {
      imageStyle: book.imageStyle,
      reSegment: book.reSegment === true,
      fixedType: book.fixedType === true,
      useReplaceRule: book.useReplaceRule,
      // 章内百分比没有独立列，与阅读配置一起存；读回时 readBookRow 从同一处取。
      chapterProgress: Math.max(0, Math.min(100, book.chapterProgress ?? 0)),
      // undefined 时 JSON.stringify 会丢掉该键，正好对应上游「跟随全局」的语义
      pageAnim: book.pageAnim,
      // undefined 时 JSON.stringify 丢掉该键，语义与「未设置」一致。
      readSimulating: book.readSimulating === true ? true : undefined,
      startDate: book.startDate,
      startChapter: book.startChapter,
      dailyChapters: book.dailyChapters,
      // false 才写键；true/undefined 都不写，JSON.stringify 丢掉 undefined 键正好表达「沿用默认 true」。
      splitLongChapter: book.splitLongChapter === false ? false : undefined,
      // false/undefined 都不写键，JSON.stringify 丢掉 undefined 正好表达「默认正序」。
      reverseToc: book.reverseToc === true ? true : undefined
    };
    const totalChapterNum = Number(book.chapterCount ?? '0');
    const lastChapter = book.lastChapter.length > 0 ? book.lastChapter : null;
    const latestChapterTitle = book.latestChapterTitle ?? lastChapter;
    return [
      bookUrl,
      // tocUrl 列：本地书存章节正则（tocRule），在线书存目录 URL（对齐上游 Book.tocUrl）。
      book.isLocal ? (book.tocRule ?? '') : (book.tocUrl ?? ''),
      // origin 列：本地书默认 'loc_book'，但已上传到 WebDAV 的本地书要保留
      // `webDav::<远端地址>` 前缀（对齐上游 BookType.webDavTag + CustomUrl）。
      // 上游 `RemoteBookWebDav.upload` 上传成功后写 `book.origin = webDavTag + putUrl`，
      // `BookExtensions.getRemoteUrl()` 靠这个前缀取出远端路径做「同步到远端」。
      // 原来这里无条件写 'loc_book'，把上传后的远端地址整条抹掉，导致本地书永远
      // 变不回远程书——这是「同步到远端」（BOOKSHELF.md:279）的前置阻塞。
      book.isLocal ? (book.origin ?? BOOK_TYPE_LOCAL_TAG) : (book.origin ?? ''),
      originName,
      book.title,
      book.author,
      book.category.length > 0 ? book.category : null,
      book.customTag === undefined ? null : book.customTag,
      book.coverUri === undefined ? null : book.coverUri,
      book.customCoverUri === undefined ? null : book.customCoverUri,
      book.description === undefined ? null : book.description,
      // customIntro 列（第 12 个绑定值）：对齐上游 Book.customIntro（Book.kt:72）。
      // 上游编辑页保存时若简介与书源简介相同写 null、不同才写自定义值（ViewModel.kt:148）；
      // 本仓的判定放在 Index.saveBookMetadata，这里只负责原样落列。
      book.customIntro === undefined ? null : book.customIntro,
      book.remark === undefined ? null : book.remark,
      book.charset === undefined ? null : book.charset,
      BookRepository.bookTypeMask(book),
      BookGroupRepository.maskFromNames(groupNames),
      book.isPrivate === true ? 1 : 0,
      latestChapterTitle,
      book.latestChapterTime ?? 0,
      // 批3（r359）：lastCheckTime 过去恒写 0，导致自动刷新目录的 10 分钟节流永远读不到「刚查过」。
      book.lastCheckTime ?? 0,
      book.lastCheckCount ?? 0,
      Number.isFinite(totalChapterNum) ? Math.max(0, Math.trunc(totalChapterNum)) : 0,
      lastChapter,
      Math.max(0, Math.trunc(book.chapterIndex ?? 0)),
      // durChapterPos 只有一列，存章内字符位置（上游 ReaderPage 按字符位置定位）；
      // 章内百分比在 readConfig 里，见上面的 StoredReadConfig.chapterProgress。
      Math.max(0, Math.trunc(book.androidCharacterPosition ?? 0)),
      book.durChapterTime ?? 0,
      book.wordCount ?? null,
      // canUpdate：过去恒写 1，导致详情页「允许更新」开关读不出也存不进；
      // 缺省（undefined/true）仍写 1，对齐上游默认允许更新。
      book.canUpdate === false ? 0 : 1,
      book.disableReadRecord === true ? 1 : 0,
      Math.trunc(book.order ?? 0),
      0,
      BookRepository.buildBookVariable(book),
      JSON.stringify(readConfig),
      // syncTime 列：与 WebDAV 对齐进度的时刻，对齐上游 Book.syncTime（books 表第 34 列）。
      book.syncTime ?? 0,
      null,
      book.format ?? ''
    ];
  }

  /**
   * 上游 `BookType` 位掩码，见 `constant/BookType.kt`。
   *
   * 上游 `Book.type` 是唯一真值（`data/entities/Book.kt:78`），`isAudio/isImage/isWebFile`
   * 全是 `type and 位 > 0`（`BookExtensions.kt:327`）。本仓历史上只存了 `bookType` 这个
   * 「单一媒体形态」视图，掩码每次按它重算，于是 `webFile(128)`、`archive(512)`、`video(4)`
   * 这些视图表达不了的位会被悄悄抹掉——图片书一图一页、书架「网页文件」标签都因此失效过。
   *
   * 现在的口径：`book.type` 有值就原样用（它已含全部位），没有才按 `bookType` 推。
   * `upError`/`notShelf` 在本仓是独立布尔，最后按它们同步对应位，保证两种表示一致。
   */
  static bookTypeMask(book: Book): number {
    // 上游只有一个 `Book.type` 位掩码，只有编辑页保存会改它的媒体位：
    // `removeType(local, image, audio, text)` 之后 `addType(selected or local)`
    // （`BookInfoEditViewModel.kt:138-145`）。webFile / archive / video 不在移除名单里，
    // 所以「文件源的书」（`text or webFile` = 136）改了类型后 webFile 位仍在。
    //
    // 本地多了一个 `bookType` 单值视图给编辑页用，所以要分清两种情况：
    //   - 视图与 type 的媒体位一致（或视图缺省）→ 没改过，type 原样保留。
    //     这是 136 能保住 text 位的关键：若按视图重算会退化成 128，
    //     text 位一丢，这本书下次读回就不再是「在线小说」
    //     （`isOnLineTxt = !isLocal && isType(text)`）。
    //   - 不一致 → 用户改了类型，只清上游 removeType 的那四位（local/image/audio/text），
    //     webFile 等其余位保留，再加选中位。
    const mediaBits: number = (book.type ?? 0) &
      (BOOK_TYPE_TEXT | BOOK_TYPE_IMAGE | BOOK_TYPE_AUDIO | BOOK_TYPE_WEB_FILE);
    const viewOfBits: BookMediaType = (mediaBits & BOOK_TYPE_IMAGE) !== 0 ? 'image'
      : (mediaBits & BOOK_TYPE_AUDIO) !== 0 ? 'audio'
      : (mediaBits & BOOK_TYPE_WEB_FILE) !== 0 ? 'webFile' : 'text';
    let mask: number;
    if (book.bookType === undefined || book.bookType === viewOfBits) {
      mask = book.type ?? 0;
      // local 位由 isLocal 决定（上游 isLocal 读的也是这个位）。
      mask = book.isLocal ? mask | BOOK_TYPE_LOCAL : mask & ~BOOK_TYPE_LOCAL;
    } else {
      const media = book.bookType === 'image' ? BOOK_TYPE_IMAGE
        : book.bookType === 'audio' ? BOOK_TYPE_AUDIO : BOOK_TYPE_TEXT;
      mask = ((book.type ?? 0) &
        ~(BOOK_TYPE_TEXT | BOOK_TYPE_IMAGE | BOOK_TYPE_AUDIO | BOOK_TYPE_LOCAL)) | media;
      if (book.isLocal) { mask = mask | BOOK_TYPE_LOCAL; }
    }
    // 批3（r359）：upError 位过去没有写入方，自动刷新目录失败后就无从标记。
    mask = book.upError === true
      ? mask | BOOK_TYPE_UPDATE_ERROR
      : mask & ~BOOK_TYPE_UPDATE_ERROR;
    // 批8（r362）：notShelf 位 = 上游 BookType.notShelf（0b100_0000_0000 = 1024）。
    // 从搜索结果进详情页看过的书带这一位落库，书架按位过滤，点「放入书架」时清掉。
    mask = book.notShelf === true
      ? mask | BOOK_TYPE_NOT_SHELF
      : mask & ~BOOK_TYPE_NOT_SHELF;
    return mask;
  }

  /** 章节行 18 个绑定值，顺序必须与 chapterColumns / insertChapterSql 一致。 */
  private static toChapterArgs(bookUrl: string, chapter: BookChapter): relationalStore.ValueType[] {
    return [
      chapter.url,
      chapter.title,
      chapter.isVolume ? 1 : 0,
      chapter.tocLevel,
      '',
      bookUrl,
      chapter.index,
      chapter.isVip === true ? 1 : 0,
      chapter.isPay === true ? 1 : 0,
      chapter.resourceUrl === undefined ? null : chapter.resourceUrl,
      null,
      chapter.wordCount === undefined ? null : chapter.wordCount,
      chapter.start === undefined ? null : chapter.start,
      chapter.end === undefined ? null : chapter.end,
      chapter.startFragmentId === undefined ? null : chapter.startFragmentId,
      chapter.endFragmentId === undefined ? null : chapter.endFragmentId,
      BookRepository.buildChapterVariable(chapter),
      null
    ];
  }

  /**
   * 合成 chapters.variable 列：整条搬运 `BookChapter.variable`，再覆盖本地已知的 `nextUrl`。
   *
   * 上游 `BookChapter.putVariable`（`BaseBook.kt:14-25`）把键值写进同一列，目录阶段的
   * `java.put`（`BookChapterList.kt:232-271`）与 `nextUrl` 共用它。本地以前只写 `nextUrl`，
   * 目录阶段的章级变量落库即丢，正文阶段 `java.get` 读不到。
   */
  private static buildChapterVariable(chapter: BookChapter): string | null {
    const payload: Record<string, string> = {};
    if (chapter.variable !== undefined && chapter.variable.length > 0) {
      try {
        const parsed = JSON.parse(chapter.variable) as Record<string, string>;
        Object.keys(parsed).forEach((key: string) => { payload[key] = parsed[key]; });
      } catch (error) { /* 原 JSON 损坏时只写 nextUrl */ }
    }
    if (chapter.nextUrl !== undefined) {
      payload['nextUrl'] = chapter.nextUrl;
    }
    const keys = Object.keys(payload);
    if (keys.length === 0) { return null; }
    return JSON.stringify(payload);
  }

  /**
   * 换一种编码重新切章。
   *
   * 换编码意味着整本书的字符边界和字节边界都可能变，所以章节行要一起重算，
   * 由调用方把返回的 chapters 落库。
   */
  static async withCharset(book: Book, charset: string,
    maxLengthWithNoToc: number = 3000): Promise<CreatedLocalBook> {
    const normalizedCharset = charset.trim();
    if (book.contentPath === undefined || book.format !== 'txt') {
      const unchanged = BookRepository.copyBook(book);
      unchanged.charset = normalizedCharset.length > 0 ? normalizedCharset : undefined;
      return { book: unchanged, chapters: [] };
    }
    const content = BookRepository.readTextFile(book.contentPath, normalizedCharset.length > 0 ? normalizedCharset : undefined);
    const chapterRule = BookRepository.resolveChapterRule(book.tocRule, content);
    let chapterTitles: string[] = [];
    let chapterOffsets: number[] = [];
    let chapterVolumes: boolean[] = [];
    if (chapterRule.length > 0) {
      // 切章改流式（1007）：整本 content 仍要读，是因为后面还要算 totalWordCount 与无目录回落，
      // 但切章本身不再依赖 content.split('\n') 生成的全书行数组。
      const split = await BookRepository.splitChaptersStreaming(book.contentPath,
        normalizedCharset.length > 0 ? normalizedCharset : undefined,
        chapterRule, book.splitLongChapter !== false);
      chapterTitles = split.titles;
      chapterOffsets = split.offsets;
      chapterVolumes = split.volumes;
    }
    if (chapterOffsets.length === 0 && content.length > 0) {
      const layout = BookRepository.buildNoTocChapterLayout(content, maxLengthWithNoToc, normalizedCharset.length > 0 ? normalizedCharset : undefined);
      chapterTitles = layout.titles;
      chapterOffsets = layout.offsets;
      chapterVolumes = [];
    }
    const chapterIndex = Math.max(0, Math.min(Math.max(0, chapterTitles.length - 1), book.chapterIndex ?? 0));
    const chapterProgress = Math.max(0, Math.min(100, book.chapterProgress ?? 0));
    const nextBook = BookRepository.copyBook(book);
    nextBook.chapterIndex = chapterIndex;
    nextBook.chapterProgress = chapterProgress;
    nextBook.lastChapter = chapterTitles[chapterIndex] ?? book.lastChapter;
    nextBook.progress = BookRepository.readProgress(nextBook);
    nextBook.chapterCount = chapterTitles.length.toString();
    nextBook.charset = normalizedCharset.length > 0 ? normalizedCharset : undefined;
    nextBook.androidCharacterPosition = 0;
    nextBook.tocRule = chapterRule.length > 0 ? chapterRule : undefined;
    const nextChapters = BookRepository.buildChapterRows(book.contentPath, chapterTitles, chapterOffsets,
      chapterVolumes, content, nextBook.charset);
    nextBook.wordCount = BookRepository.totalWordCount(content);
    nextBook.latestChapterTitle = chapterTitles.length > 0 ? chapterTitles[chapterTitles.length - 1] : undefined;
    return { book: nextBook, chapters: nextChapters };
  }

  static withReSegment(book: Book, enabled: boolean): Book {
    const next = BookRepository.copyBook(book);
    next.reSegment = enabled;
    return next;
  }

  /** 按位开关 delTag（hTag=2 / rubyTag=4）；tag 只有 2/4，位运算无 32 位截断风险。 */
  static withDelTag(book: Book, tag: number, enabled: boolean): Book {
    const next = BookRepository.copyBook(book);
    next.delTag = enabled ? (book.delTag ?? 0) | tag : (book.delTag ?? 0) & ~tag;
    return next;
  }

  /** 读整本正文，命中当前书缓存就复用；key 含编码，换书/换编码自然失效。 */
  /** 清缓存：逐本丢弃应用内正文副本后，把内存里的章节行与当前书正文缓存一并清掉（:484）。 */
  static clearChapterCache(): void {
    BookRepository.chapterCache = new Map<string, BookChapter[]>();
    BookRepository.cachedBookContentKey = '';
    BookRepository.cachedBookContent = '';
    BookRepository.cachedWindowBookKey = '';
    BookRepository.cachedWindowStartByte = 0;
    BookRepository.cachedWindowBytes = undefined;
    BookRepository.chapterCharRanges.clear();
  }

  private static readBookContent(path: string, encoding: string | undefined): string {
    const key = `${path}|${encoding ?? ''}`;
    if (BookRepository.cachedBookContentKey === key && BookRepository.cachedBookContent.length > 0) {
      return BookRepository.cachedBookContent;
    }
    const content = BookRepository.readTextFile(path, encoding);
    // 按解码后字符串的 UTF-16 占用估算（每单元 2 字节）：超过设置里的上限就不缓存，
    // 免得把几十 MB 的解码结果常驻在低内存设备上。大文件直接读、直接扔。
    // 上限来自「下载与缓存」设置页（:484），默认 32MB，改动即落盘。
    if (content.length * 2 <= CacheSettingsRepository.get().bookContentCacheBytes) {
      BookRepository.cachedBookContentKey = key;
      BookRepository.cachedBookContent = content;
    } else {
      BookRepository.cachedBookContentKey = '';
      BookRepository.cachedBookContent = '';
    }
    return content;
  }

  /** 文件被改写后让正文缓存失效：下次 readChapter 必须重新读盘。 */
  private static invalidateBookContent(path: string | undefined): void {
    if (path !== undefined && BookRepository.cachedBookContentKey.startsWith(`${path}|`)) {
      BookRepository.cachedBookContentKey = '';
      BookRepository.cachedBookContent = '';
    }
    if (path !== undefined && BookRepository.cachedWindowBookKey.startsWith(`${path}|`)) {
      BookRepository.cachedWindowBookKey = '';
      BookRepository.cachedWindowStartByte = 0;
      BookRepository.cachedWindowBytes = undefined;
    }
    if (path !== undefined) {
      BookRepository.chapterCharRanges.forEach((_ranges: number[][], key: string): void => {
        if (key.startsWith(`${path}|`)) { BookRepository.chapterCharRanges.delete(key); }
      });
    }
  }

  /**
   * 取某本书的章节字节区间：命中缓存直接返回，没有则从落库章节行（已是字节偏移）建立并做 LRU 淘汰。
   */
  private static chapterByteRanges(key: string, rows: BookChapter[]): number[][] {
    const cached = BookRepository.chapterCharRanges.get(key);
    if (cached !== undefined) { return cached; }
    const ranges: number[][] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      ranges.push([row?.start ?? 0, row?.end ?? 0]);
    }
    if (BookRepository.chapterCharRanges.size >= BookRepository.CHAPTER_RANGE_CACHE_LIMIT) {
      const oldest: string | undefined = BookRepository.chapterCharRanges.keys().next().value as string | undefined;
      if (oldest !== undefined) { BookRepository.chapterCharRanges.delete(oldest); }
    }
    BookRepository.chapterCharRanges.set(key, ranges);
    return ranges;
  }

  /**
   * 按字节区间 seek 读一章正文片段。startByte/endByte 是「去掉 BOM 后的正文」里的字节偏移
   * （buildChapterRows 的口径），所以文件里的实际起点要加上 BOM 长度。
   * 编码用 book.charset 原样传入：当初算偏移用的就是它，解码必须用同一口径。
   */
  private static readChapterByByteRange(path: string, encoding: string,
    startByte: number, endByte: number): string {
    const sourceFile = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      const fileSize = fileIo.statSync(sourceFile.fd).size;
      let bom = 0;
      if (fileSize >= 3) {
        const head = new ArrayBuffer(3);
        fileIo.readSync(sourceFile.fd, head, { offset: 0, length: 3 });
        const h = new Uint8Array(head);
        if (h[0] === 0xEF && h[1] === 0xBB && h[2] === 0xBF) { bom = 3; }
        else if ((h[0] === 0xFF && h[1] === 0xFE) || (h[0] === 0xFE && h[1] === 0xFF)) { bom = 2; }
      }
      const start = Math.max(0, Math.min(startByte + bom, fileSize));
      const end = Math.max(start, Math.min(endByte + bom, fileSize));
      const length = end - start;
      if (length <= 0) { return ''; }
      const buffer = new ArrayBuffer(length);
      const bytesRead = fileIo.readSync(sourceFile.fd, buffer, { offset: start, length: length });
      if (bytesRead <= 0) { return ''; }
      const bytes = new Uint8Array(buffer, 0, bytesRead);
      return BookRepository.decodeTextBytes(bytes, encoding).replace(/^\uFEFF/, '');
    } finally {
      fileIo.closeSync(sourceFile);
    }
  }

  /**
   * 按字节区间读一章正文（#1008）。
   *
   * 上游只有一套窗口缓存（TextFile.kt:118-135 getContent），这里照做：所有本地正文都走
   * 8MB 窗口。窗口大小按「文件剩余长度」收口，所以小书的窗口就是整个文件，连读多章只读
   * 一次盘；大书同一窗口内的相邻章共用一次读盘，跳到别的窗口才重读。
   *
   * 早前这里是「小书逐章定位读、大书整本读」的全有或全无策略：小书每章一次读盘，
   * 大书每章重读几十 MB。改成窗口后两种情形都只按窗口读。
   */
  private static readChapterRange(path: string, encoding: string,
    startByte: number, endByte: number): string {
    return BookRepository.readChapterByWindow(path, encoding, startByte, endByte);
  }

  /**
   * 按 8MB 对齐窗口读一章正文（对应上游 TextFile.kt:118-135 getContent 的单窗口缓存）。
   *
   * 与 readChapterByByteRange 的差别只有一处：那个每次都开文件定位读本章区间，
   * 这个把「本章所在的 8MB 窗口」整块留在内存里，同一窗口内的相邻章共用一次读盘。
   * 单窗口不是多窗口，跳到别的窗口就把旧的丢掉——照上游语义，不自己发明多档缓存。
   *
   * startByte/endByte 与 readChapterByByteRange 同口径：都是「去掉 BOM 后的正文」里的字节偏移，
   * 所以实际文件偏移要加 BOM 长度，窗口对齐也按加完 BOM 的偏移算。
   */
  private static readChapterByWindow(path: string, encoding: string,
    startByte: number, endByte: number): string {
    const sourceFile = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      const fileSize = fileIo.statSync(sourceFile.fd).size;
      let bom = 0;
      if (fileSize >= 3) {
        const head = new ArrayBuffer(3);
        fileIo.readSync(sourceFile.fd, head, { offset: 0, length: 3 });
        const h = new Uint8Array(head);
        if (h[0] === 0xEF && h[1] === 0xBB && h[2] === 0xBF) { bom = 3; }
        else if ((h[0] === 0xFF && h[1] === 0xFE) || (h[0] === 0xFE && h[1] === 0xFF)) { bom = 2; }
      }
      const fileStart = Math.max(0, Math.min(startByte + bom, fileSize));
      const fileEnd = Math.max(fileStart, Math.min(endByte + bom, fileSize));
      if (fileEnd <= fileStart) { return ''; }
      const key = `${path}|${encoding}`;
      const windowStart = BookRepository.TXT_WINDOW_BYTES *
        Math.floor(fileStart / BookRepository.TXT_WINDOW_BYTES);
      const cached = BookRepository.cachedWindowBytes;
      const hit = cached !== undefined && BookRepository.cachedWindowBookKey === key &&
        BookRepository.cachedWindowStartByte === windowStart &&
        fileEnd <= windowStart + cached.length;
      let windowBytes: Uint8Array;
      if (hit) {
        windowBytes = cached as Uint8Array;
      } else {
        const length = Math.min(BookRepository.TXT_WINDOW_BYTES, fileSize - windowStart);
        if (length <= 0) { return ''; }
        const buffer = new ArrayBuffer(length);
        const bytesRead = fileIo.readSync(sourceFile.fd, buffer, { offset: windowStart, length: length });
        if (bytesRead <= 0) { return ''; }
        windowBytes = new Uint8Array(buffer, 0, bytesRead);
        BookRepository.cachedWindowBookKey = key;
        BookRepository.cachedWindowStartByte = windowStart;
        BookRepository.cachedWindowBytes = windowBytes;
      }
      // 窗口末尾可能切在多字节字符中间，但只解本章那一段（章末是完整字符），所以不受影响。
      // 万一 endByte 落在窗口外（判据算错），按未命中处理，退回单章定位读，绝不硬切。
      if (fileEnd > windowStart + windowBytes.length) {
        return BookRepository.readChapterByByteRange(path, encoding, startByte, endByte);
      }
      const slice = windowBytes.subarray(fileStart - windowStart, fileEnd - windowStart);
      return BookRepository.decodeTextBytes(slice, encoding).replace(/^\uFEFF/, '');
    } finally {
      fileIo.closeSync(sourceFile);
    }
  }

  /**
   * charset 为空的书，落库时 charOffsetsToByteOffsets 按 UTF-8 折算偏移；
   * 只有文件真实编码也是 UTF-8，落库偏移才等于文件真实字节偏移，seek 才安全。
   * 这里只读文件头做探测（与 decodeTextBytes 同款口径），不解码全文。
   */
  private static fileIsUtf8(path: string): boolean {
    const sourceFile = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      const fileSize = fileIo.statSync(sourceFile.fd).size;
      const length = Math.min(fileSize, BookRepository.encodingSampleSize);
      if (length <= 0) { return true; }
      const buffer = new ArrayBuffer(length);
      const bytesRead = fileIo.readSync(sourceFile.fd, buffer, { offset: 0, length: length });
      if (bytesRead <= 0) { return true; }
      let bytes = new Uint8Array(buffer, 0, bytesRead);
      if (bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF) {
        return true;
      }
      if (bytes.length >= 2 && ((bytes[0] === 0xFF && bytes[1] === 0xFE) ||
        (bytes[0] === 0xFE && bytes[1] === 0xFF))) {
        return false;
      }
      bytes = bytes.subarray(0, length);
      return BookRepository.detectTextEncoding(bytes) === 'utf-8';
    } finally {
      fileIo.closeSync(sourceFile);
    }
  }

  /**
   * 读在线书的一章正文（P3-E）。
   * 对应上游 ReadBook.loadContent → BookHelp.getContent：提供器内部缓存优先、网络兜底，
   * 返回纯文本；这里按章号定位 BookChapter，再复用本仓的正文后处理管线。
   */
  private static async readOnlineChapter(book: Book, chapterTitle: string,
    requestedChapterIndex?: number, chapters: BookChapter[] = []): Promise<string> {
    const provider = BookRepository.onlineProvider;
    if (provider === undefined) {
      throw new Error('在线书源尚未就绪，无法读取正文');
    }
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    const seedRows = chapters.length > 0 ? chapters : BookRepository.cachedChapters(book);
    const rows = seedRows.length > 0 ? seedRows : await provider.getChapterList(book);
    if (rows.length > 0) {
      BookRepository.chapterCache.set(bookUrl, rows);
    }
    const selectedIndex = requestedChapterIndex !== undefined && requestedChapterIndex >= 0 &&
      requestedChapterIndex < rows.length
      ? requestedChapterIndex
      : Math.max(0, rows.findIndex((row: BookChapter) => row.title === chapterTitle));
    const chapter = rows[selectedIndex];
    if (chapter === undefined) {
      throw new Error('在线目录为空，无法读取正文');
    }
    const raw = await provider.getContent(book, chapter);
    // 第十一表 F-5/F-6：正文里的 `<img src>` 要落成本地图片再改写成阅读器认识的
    // `[[EPUB_IMAGE:本地路径]]`，否则在线章节里的插图永远只是标签文本。
    // 对齐上游：上游正文保留 `<img>`，由 ImageProvider 在渲染时按需取图；
    // 本地阅读器只认 `[[EPUB_IMAGE:...]]`（ReaderPage.getReaderContentSegments），
    // 所以在读这一章时先把图备好。已落盘的图会跳过（BookImageService.saveImages 按 md5 判重），
    // 重复读同一章不会重复下载。取图失败不影响读正文，只是这一章的图不显示。
    let prepared = raw;
    if (raw.indexOf('<img') >= 0) {
      try {
        prepared = await provider.ensureChapterImages(book, chapter, raw);
      } catch (error) {
        AppLog.put(`在线章节取图失败：${error instanceof Error ? error.message : String(error)}`);
        prepared = raw;
      }
    }
    // 在线正文本身已是纯文本，applyChapterContentAsync 的 start/end 不参与（在线章无字节偏移），
    // 这里直接把整章正文交给后处理管线做替换规则/简繁/重分段。
    return BookRepository.applyChapterContentAsync(book, chapter.title, prepared, chapter.index);
  }

  /**
   * 读一章正文。
   *
   * 章节行优先用调用方传入的 chapters（页面在 aboutToAppear 里查表得到）；
   * 没传时按目录规则从正文现算一份，对应「目录规则刚改完、章节行还没落库」的瞬间。
   * 上游 TextFile.getChapterText 同样是拿着 chapter 对象按 start/end 读。
   */
  static async readChapter(book: Book, chapterTitle: string, requestedChapterIndex?: number,
    contentOverride?: string, chapters: BookChapter[] = []): Promise<string> {
    // 在线书正文走内容提供器（对应上游 BookHelp.getContent：缓存命中或网络兜底），
    // 不走本地文件 seek/fileIsUtf8。上游网络层已做书源级替换与 HTML 净化，
    // 这里再复用本仓 applyChapterContentAsync 做用户替换规则/简繁/重分段。
    if (BookRepository.isOnlineBook(book)) {
      return BookRepository.readOnlineChapter(book, chapterTitle, requestedChapterIndex, chapters);
    }
    if (book.contentPath === undefined) {
      throw new Error('本地书籍路径无效');
    }
    const encoding = book.format === 'txt' ? book.charset : undefined;
    // 换章会反复进来，正文缓存把整本读盘+解码从「每章一次」压成「每本一次」；
    // contentOverride 是调用方现算好的正文（重新分段/换字符集），不查也不写缓存。
    const contentStartedAt = Date.now();
    // 快路径：有落库章节行时，chapter.start/end 是字符边界的字节偏移，按区间 seek 只读本章，
    // 内存从整本降到一章。charset 明确时用该编码；charset 为空时落库偏移按 UTF-8 折算，
    // 只有确认文件真是 UTF-8 才 seek，否则（GBK/UTF-16 等）回退整本读，避免落在多字节字符中间。
    const seedRows = chapters.length > 0 ? chapters : BookRepository.cachedChapters(book);
    const explicitEncoding = encoding !== undefined ? encoding.trim() : '';
    let content: string = '';
    let seekRange: ChapterTextRange | undefined;
    let seeked = false;
    // 偏移口径：charset 显式时用它；为空时落库按 UTF-8 折算，须确认文件真是 UTF-8。
    const seekEncoding = explicitEncoding.length > 0 ? explicitEncoding : 'utf-8';
    const canSeek = explicitEncoding.length > 0 || BookRepository.fileIsUtf8(book.contentPath as string);
    if (contentOverride === undefined && canSeek &&
      seedRows.length > 0 && seedRows[0]?.start !== undefined) {
      const key = `${book.contentPath}|${encoding ?? ''}`;
      const ranges = BookRepository.chapterByteRanges(key, seedRows);
      const seekIndex = BookRepository.resolveChapterIndex(seedRows, chapterTitle, requestedChapterIndex, book);
      const range = ranges[seekIndex];
      if (range !== undefined) {
        content = BookRepository.readChapterRange(book.contentPath as string, seekEncoding,
          range[0], range[1]);
        seekRange = { start: 0, end: content.length };
        // seek 已按落库字节区间取到本章，哪怕这一章是空正文也算「读过了」：
        // 再落进下面的整本回落就会把大文件整本读进来，正是 #1008 要消掉的那次读盘。
        seeked = true;
      }
    }
    if (!seeked && content.length === 0) {
      content = contentOverride ?? BookRepository.readBookContent(book.contentPath, encoding);
    }
    // 性能观测打点：验收要对比同书连读里取正文那段耗时，seek 命中后应显著下降。
    if (contentOverride === undefined) {
      console.info(`[ReaderBench] readChapter contentMs=${Date.now() - contentStartedAt} seek=${seekRange !== undefined ? 1 : 0} title=${chapterTitle}`);
    }
    // 章节行已经是落库的权威数据，能用就用：deriveChapters 要把整本正文重切一遍
    // 并逐章折算字节长度，几 MB 的书在主线程上要两秒以上（会触发 THREAD_BLOCK_6S）。
    let rows = seedRows;
    if (rows.length === 0) {
      rows = BookRepository.deriveChapters(book, content);
    }
    if (rows.length === 0) {
      const applyStartedAt = Date.now();
      const fallbackContent = await BookRepository.applyChapterContentAsync(book, chapterTitle,
        content.substring(0, 50000), book.chapterIndex ?? 0);
      console.info(`[ReaderBench] readChapter applyMs=${Date.now() - applyStartedAt} fallback=true title=${chapterTitle}`);
      return fallbackContent;
    }
    const selectedIndex = BookRepository.resolveChapterIndex(rows, chapterTitle, requestedChapterIndex, book);
    const chapter = rows[selectedIndex];
    const body = BookRepository.chapterBody(book, content, chapter, encoding, seekRange);
    const applyStartedAt = Date.now();
    const applied = await BookRepository.applyChapterContentAsync(book, chapter.title, body, chapter.index);
    console.info(`[ReaderBench] readChapter applyMs=${Date.now() - applyStartedAt} fallback=false title=${chapter.title}`);
    return applied;
  }

  /**
   * 定位要读的章节下标。
   * 顺序照抄原实现：显式下标 → 当前进度章的标题恰好对得上 → 按标题找 → 当前进度章。
   */
  private static resolveChapterIndex(rows: BookChapter[], chapterTitle: string,
    requestedChapterIndex: number | undefined, book: Book): number {
    const storedIndex = book.chapterIndex;
    let selected = requestedChapterIndex ?? storedIndex ?? 0;
    if (requestedChapterIndex === undefined) {
      const storedTitle = storedIndex === undefined ? undefined : rows[storedIndex]?.title;
      if (storedIndex !== undefined && storedTitle === chapterTitle) {
        selected = storedIndex;
      } else {
        for (let index = 0; index < rows.length; index++) {
          if (rows[index].title === chapterTitle) {
            selected = index;
            break;
          }
        }
      }
    }
    return Math.max(0, Math.min(rows.length - 1, selected));
  }

  /**
   * 一次顺序扫描把一组「递增的」字节偏移换算成字符下标。
   *
   * 逐章调用 byteOffsetToCharIndex 时每章都要从全书开头重扫一遍，1378 章的书
   * 是 O(N²)（十几亿次字符迭代），目录页的字数统计会把界面线程卡到 ANR。
   * 章节行的 start/end 本身按正文顺序递增，扫一遍就能全部换算完。
   */
  private static byteOffsetsToCharIndices(content: string, byteOffsets: number[],
    encoding: string | undefined): number[] {
    const result: number[] = [];
    if (byteOffsets.length === 0) { return result; }
    const normalized = BookRepository.normalizeEncoding(encoding);
    let targetIndex = 0;
    let charIndex = 0;
    let byteCount = 0;
    while (targetIndex < byteOffsets.length && byteOffsets[targetIndex] <= 0) {
      result.push(0);
      targetIndex++;
    }
    while (charIndex < content.length && targetIndex < byteOffsets.length) {
      const width = BookRepository.charByteWidth(content, charIndex, normalized);
      charIndex += width === 4 ? 2 : 1;
      byteCount += width;
      while (targetIndex < byteOffsets.length && byteOffsets[targetIndex] <= byteCount) {
        result.push(charIndex);
        targetIndex++;
      }
    }
    while (result.length < byteOffsets.length) {
      result.push(content.length);
    }
    return result;
  }

  /**
   * 预先算出每一章的字符区间；只要有一行缺 start/end 就返回 undefined，
   * 调用方退回逐章换算（增量导入等少数路径）。
   */
  private static sequentialChapterRanges(content: string, rows: BookChapter[],
    encoding: string | undefined): ChapterTextRange[] | undefined {
    const starts: number[] = [];
    const ends: number[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined || row.start === undefined || row.end === undefined) { return undefined; }
      starts.push(row.start);
      ends.push(row.end);
    }
    const startChars = BookRepository.byteOffsetsToCharIndices(content, starts, encoding);
    const endChars = BookRepository.byteOffsetsToCharIndices(content, ends, encoding);
    const ranges: ChapterTextRange[] = [];
    for (let index = 0; index < rows.length; index++) {
      ranges.push({ start: startChars[index] ?? 0, end: endChars[index] ?? content.length });
    }
    return ranges;
  }

  /**
   * 取一章的正文（已去掉标题行）。
   * start/end 是字节偏移，先换算成字符下标再切字符串，与上游按字节 seek 等价。
   * charRange 是调用方已经算好的字符区间，批量路径传它以避免逐章重扫全书。
   */
  private static chapterBody(book: Book, content: string, chapter: BookChapter,
    encoding: string | undefined, charRange?: ChapterTextRange): string {
    const startChar = charRange !== undefined ? charRange.start
      : chapter.start === undefined ? 0 : BookRepository.byteOffsetToCharIndex(content, chapter.start, encoding);
    const endChar = charRange !== undefined ? charRange.end
      : chapter.end === undefined ? content.length : BookRepository.byteOffsetToCharIndex(content, chapter.end, encoding);
    const section = content.substring(startChar, Math.max(startChar, endChar));
    const bodyStart = BookRepository.chapterBodyStart(section, chapter.title);
    const body = section.substring(bodyStart).trim();
    return BookRepository.applyDelTags(body, book, chapter.title);
  }

  /**
   * 运行时正文净化开关（delTag 位掩码）：导入阶段正文已转纯文本，开关放这里才能反复切换。
   * hTag=2：放宽「删重复章名」的扫描行数（3→10，允许中间隔空行），复用 removeDuplicateHeading。
   * rubyTag=4：本地正文导入时已转纯文本、<rp>/<rt> 不存在，只能退化成「删连续假名字符」。
   * 这是字符级近似，对日语注音有效；中文注音书会留下汉字+拉丁字母残形，不是标签级精确删除。
   */
  private static applyDelTags(body: string, book: Book, chapterTitle: string): string {
    const tags = book.delTag ?? 0;
    if (book.format !== 'epub') { return body; }
    let text = EpubRepository.removeDuplicateHeading(body, chapterTitle, (tags & 2) !== 0 ? 10 : 3);
    // rubyTag=4：删掉连续假名（平假名 / 片假名 / 半角片假名）。
    if ((tags & 4) !== 0) {
      text = text.replace(/[\u3040-\u309F\u30A0-\u30FF\uFF66-\uFF9D]+/g, '');
    }
    return text;
  }

  /** 没拿到章节行时，按目录规则现算一份（不落库）。 */
  private static deriveChapters(book: Book, content: string): BookChapter[] {
    const bookUrl = book.contentPath ?? '';
    const encoding = book.format === 'txt' ? book.charset : undefined;
    const chapterRule = BookRepository.resolveChapterRule(book.tocRule, content);
    let titles: string[] = [];
    let offsets: number[] = [];
    let volumes: boolean[] = [];
    if (chapterRule.length > 0) {
      const split = BookRepository.splitChapters(content, chapterRule, book.splitLongChapter !== false);
      titles = split.titles;
      offsets = split.offsets;
      volumes = split.volumes;
    }
    if (offsets.length === 0 && content.length > 0) {
      const layout = BookRepository.buildNoTocChapterLayout(content, 3000, book.charset);
      titles = layout.titles;
      offsets = layout.offsets;
      volumes = [];
    }
    return BookRepository.buildChapterRows(bookUrl, titles, offsets, volumes, content, encoding);
  }

  /**
   * 把「标题 + 字符偏移 + 卷标记」三元组转成章节行。
   *
   * url 照抄上游 TextFile.kt：md5Encode16(originName + index + title)；
   * start/end 是字节偏移（上游 chapters.start/end 存的就是字节）；
   * tocLevel 照抄上游：卷标题自己为 0，卷内章节为 1。
   *
   * `precomputed` 是流式切章（1007）顺带算出的字节偏移：给了就直接用，
   * 跳过整本 `charOffsetsToByteOffsets`。51MB / 1800 万字符的书那次扫描
   * 在设备上要几秒，是导入卡死的主因（E-028）。字数仍按原口径逐章算，
   * 保证两条路径产出的 wordCount 逐项相等。
   */
  private static buildChapterRows(bookUrl: string, titles: string[], offsets: number[],
    volumes: boolean[], content: string, encoding: string | undefined,
    tocLevels?: number[], chapterMeta?: EpubChapterMeta[],
    precomputed?: ChapterSplit): BookChapter[] {
    const rows: BookChapter[] = [];
    if (titles.length === 0) { return rows; }
    const hasPrecomputed = precomputed !== undefined && precomputed.byteOffsets !== undefined
      && precomputed.byteOffsets.length === titles.length;
    const byteOffsets = hasPrecomputed
      ? (precomputed?.byteOffsets ?? [])
      : BookRepository.charOffsetsToByteOffsets(content, offsets, encoding);
    const totalBytes = hasPrecomputed && precomputed?.byteCount !== undefined
      ? precomputed.byteCount
      : (BookRepository.charOffsetsToByteOffsets(content, [content.length], encoding)[0] ?? 0);
    const totalChars = hasPrecomputed && precomputed?.charCount !== undefined
      ? precomputed.charCount : content.length;
    const originName = BookRepository.getFileName(bookUrl);
    let tocLevel = 0;
    for (let index = 0; index < titles.length; index++) {
      const title = titles[index] ?? '';
      const isVolume = volumes[index] === true;
      if (isVolume) { tocLevel = 0; }
      // 目录树给出任意层级时优先采用传入值；未给出则沿用「卷 0 / 卷内 1」的两级推导。
      let effectiveTocLevel = tocLevel;
      if (tocLevels !== undefined) {
        effectiveTocLevel = tocLevels[index] ?? tocLevel;
      }
      const charStart = offsets[index] ?? 0;
      const charEnd = offsets[index + 1] ?? content.length;
      const words = content.substring(charStart, charEnd).trim().length;
      const meta = chapterMeta !== undefined ? chapterMeta[index] : undefined;
      const row: BookChapter = {
        url: BookRepository.md5Encode16(`${originName}${index}${title}`),
        title: title,
        isVolume: isVolume,
        tocLevel: effectiveTocLevel,
        bookUrl: bookUrl,
        index: index,
        wordCount: BookRepository.wordCountFormat(words),
        start: byteOffsets[index] ?? 0,
        end: byteOffsets[index + 1] ?? totalBytes,
        resourceUrl: meta?.resourceUrl,
        startFragmentId: meta?.startFragmentId,
        endFragmentId: meta?.endFragmentId,
        nextUrl: meta?.nextUrl
      };
      rows.push(row);
      if (isVolume) { tocLevel = 1; }
    }
    return rows;
  }

  static async readAllChapters(book: Book, useReplaceRules: boolean = true,
    chapters: BookChapter[] = []): Promise<string[]> {
    const chapterContents: string[] = [];
    await BookRepository.forEachChapter(book, (chapterContent: string, _chapterIndex: number): Promise<boolean> => {
      chapterContents.push(chapterContent);
      return Promise.resolve(true);
    }, useReplaceRules, chapters);
    return chapterContents;
  }

  /** 逐章处理本地正文，交付一章后让出事件循环，避免整本书占住界面线程。 */
  static async forEachChapter(
    book: Book,
    onChapter: (chapterContent: string, chapterIndex: number) => Promise<boolean>,
    useReplaceRules: boolean = true,
    chapters: BookChapter[] = []
  ): Promise<void> {
    if (book.contentPath === undefined) {
      throw new Error('本地书籍路径无效');
    }
    const encoding = book.format === 'txt' ? book.charset : undefined;
    const content = await BookRepository.readTextFileAsync(book.contentPath, encoding);
    const rows = chapters.length > 0 ? chapters : BookRepository.deriveChapters(book, content);
    if (rows.length === 0) {
      const chapter = await BookRepository.applyChapterContentAsync(
        book, book.lastChapter, content.substring(0, 50000), book.chapterIndex ?? 0, useReplaceRules
      );
      await onChapter(chapter, book.chapterIndex ?? 0);
      return;
    }
    const yieldAfterChapter = async (): Promise<void> => {
      await new Promise<void>((resolve: () => void) => setTimeout(resolve, 0));
    };
    // 章节行的 start/end 按正文顺序递增，一次性换算完字符区间；
    // 逐章调用 byteOffsetToCharIndex 是 O(N²)，大目录（上千章）会卡死界面线程。
    const sequentialRanges = BookRepository.sequentialChapterRanges(content, rows, encoding);
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      const body = BookRepository.chapterBody(book, content, row, encoding,
        sequentialRanges !== undefined ? sequentialRanges[index] : undefined);
      const chapter = await BookRepository.applyChapterContentAsync(book, row.title, body, row.index, useReplaceRules);
      if (!(await onChapter(chapter, row.index))) { return; }
      await yieldAfterChapter();
    }
  }

  /**
   * 将章节编辑保存到应用导入副本，并同步重算章节行；不会写回用户选择的原文件。
   *
   * 正文重写后全书的字节偏移都会变，所以这里按新正文重算每一行的 start/end，
   * 与上游「改完章节再 update 章节表」等价。返回结果由调用方落库。
   */
  static async replaceLocalChapter(book: Book, chapterIndex: number, chapterTitle: string,
    chapterBody: string, chapters: BookChapter[]): Promise<ChapterReplaceResult> {
    if (book.contentPath === undefined || chapters.length === 0) {
      throw new Error('当前书籍没有可编辑的本地章节');
    }
    const encoding = book.format === 'txt' ? book.charset : undefined;
    const content = BookRepository.readTextFile(book.contentPath, encoding);
    const safeIndex = Math.max(0, Math.min(chapters.length - 1, Math.trunc(chapterIndex)));
    const title = chapterTitle.trim() || chapters[safeIndex].title || '';
    const body = chapterBody;
    const titles: string[] = [];
    const volumes: boolean[] = [];
    const offsets: number[] = [];
    const sections: string[] = [];
    let offset = 0;
    for (let index = 0; index < chapters.length; index++) {
      const row = chapters[index];
      const section = index === safeIndex
        ? `${title}\n\n${body}\n\n`
        : content.substring(
          BookRepository.byteOffsetToCharIndex(content, row.start ?? 0, encoding),
          BookRepository.byteOffsetToCharIndex(content, row.end ?? 0, encoding));
      titles.push(index === safeIndex ? title : row.title);
      volumes.push(row.isVolume);
      offsets.push(offset);
      sections.push(section);
      offset += section.length;
    }
    const updatedContent = sections.join('');

    const temporaryPath = `${book.contentPath}.edit-tmp`;
    const temporaryFile = fileIo.openSync(temporaryPath,
      fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(temporaryFile.fd, updatedContent);
    } finally {
      fileIo.closeSync(temporaryFile);
    }
    const backupPath = `${book.contentPath}.edit-bak`;
    try {
      if (fileIo.accessSync(backupPath)) { fileIo.unlinkSync(backupPath); }
      fileIo.renameSync(book.contentPath, backupPath);
      fileIo.renameSync(temporaryPath, book.contentPath);
      // 正文文件已被改写，紧接着 saveReaderChapterContent 会再 readChapter；清缓存才不会读回旧正文。
      BookRepository.invalidateBookContent(book.contentPath);
      try {
        fileIo.unlinkSync(backupPath);
      } catch (error) {
        console.error(`[BookRepository] 删除正文备份失败: ${error}`);
      }
    } catch (error) {
      try {
        if (!fileIo.accessSync(book.contentPath) && fileIo.accessSync(backupPath)) {
          fileIo.renameSync(backupPath, book.contentPath);
        }
      } catch (error) {
        console.error(`[BookRepository] 回滚正文备份失败: ${error}`);
      }
      try {
        if (fileIo.accessSync(temporaryPath)) { fileIo.unlinkSync(temporaryPath); }
      } catch (error) {
        console.error(`[BookRepository] 删除临时正文失败: ${error}`);
      }
      if (error instanceof Error) { throw error; }
      throw new Error('章节内容保存失败');
    }

    const nextCharset = book.format === 'txt' ? 'UTF-8' : book.charset;
    const nextBook = BookRepository.copyBook(book);
    nextBook.lastChapter = title;
    nextBook.chapterCount = titles.length.toString();
    nextBook.charset = nextCharset;
    nextBook.androidCharacterPosition = 0;
    // 正文长度变了，全书的字节偏移都得重算，所以整批章节行重新生成后交给调用方落库。
    const nextChapters = BookRepository.buildChapterRows(book.contentPath, titles, offsets, volumes,
      updatedContent, nextCharset);
    nextBook.wordCount = BookRepository.totalWordCount(updatedContent);
    nextBook.latestChapterTitle = titles.length > 0 ? titles[titles.length - 1] : undefined;
    return { book: nextBook, chapters: nextChapters };
  }

  /**
   * 把本地阅读进度转换成 Android 备份使用的章内字符位置。
   * 上游 Book.getReadProgress 没有对应实现，这里按「章内已读比例 × 该章正文长度」折算，
   * 章节行由调用方传入（页面已从 chapters 表查到），避免仓储内部再读一次库。
   */
  static async estimateAndroidChapterPosition(book: Book, chapters: BookChapter[] = []): Promise<number> {
    if (book.contentPath === undefined) { return 0; }
    try {
      const encoding = book.format === 'txt' ? book.charset : undefined;
      const content = BookRepository.readTextFile(book.contentPath, encoding);
      const rows = chapters.length > 0 ? chapters : BookRepository.deriveChapters(book, content);
      const chapterIndex = Math.max(0, Math.min(Math.max(0, rows.length - 1), book.chapterIndex ?? 0));
      const progress = Math.max(0, Math.min(100, book.chapterProgress ?? 0));
      const chapterLength = BookRepository.getChapterSemanticLength(book, content, rows, chapterIndex, encoding);
      // 有过 Android 章内位置的直接沿用（readerPositionVersion 已删除，有值即认为是字符位置）。
      if (book.androidCharacterPosition !== undefined) {
        return Math.max(0, Math.min(chapterLength, Math.trunc(book.androidCharacterPosition)));
      }
      return Math.round(chapterLength * progress / 100);
    } catch (error) {
      console.error(`[BookRepository] 计算章内字符位置失败: ${error}`);
      return 0;
    }
  }

  /** 把 Android 备份中的章内字符位置转换成本地阅读百分比。 */
  static async restoreAndroidProgress(book: Book, requestedIndex: number,
    characterPosition: number, chapters: BookChapter[] = []): Promise<Book> {
    let rows = chapters;
    if (rows.length === 0 && book.contentPath !== undefined) {
      try {
        const encoding = book.format === 'txt' ? book.charset : undefined;
        rows = BookRepository.deriveChapters(book, BookRepository.readTextFile(book.contentPath, encoding));
      } catch (error) {
        console.error(`[BookRepository] 推导章节目录失败: ${error}`);
        rows = [];
      }
    }
    const chapterIndex = Math.max(0,
      Math.min(Math.max(0, rows.length - 1), Math.trunc(requestedIndex)));
    let chapterProgress: number = 0;
    if (book.contentPath !== undefined) {
      try {
        const encoding = book.format === 'txt' ? book.charset : undefined;
        const content = BookRepository.readTextFile(book.contentPath, encoding);
        const chapterLength = BookRepository.getChapterSemanticLength(book, content, rows, chapterIndex, encoding);
        if (chapterLength > 0) {
          chapterProgress = Math.max(0, Math.min(100, characterPosition / chapterLength * 100));
        }
      } catch (error) {
        console.error(`[BookRepository] 计算章内进度失败: ${error}`);
      }
    }
    const next = BookRepository.copyBook(book);
    next.chapterIndex = chapterIndex;
    next.chapterProgress = chapterProgress;
    next.lastChapter = rows.length > 0 ? rows[chapterIndex].title : book.lastChapter;
    next.androidCharacterPosition = Math.max(0, Math.trunc(characterPosition));
    next.progress = BookRepository.readProgress(next);
    return next;
  }

private static chapterBodyStart(section: string, title: string): number {
    const titleEnd = section.indexOf('\n');
    if (titleEnd < 0 || title.trim().length === 0) { return 0; }
    const actualTitle = section.substring(0, titleEnd).replace(/\r$/, '').trim();
    return actualTitle.startsWith(title.trim()) ? titleEnd + 1 : 0;
  }
  /**
   * 取某一章正文在整本书字符串里的字符区间。
   *
   * 章节行存的是字节偏移（与上游 chapters.start/end 一致），这里按编码换算回字符下标；
   * 换算逐次线性扫描，只在需要章节语义长度的少数路径上调用，不在翻页热路径上。
   */
  private static getChapterTextRange(content: string, rows: BookChapter[], chapterIndex: number,
    encoding: string | undefined): ChapterTextRange {
    if (rows.length === 0) { return { start: 0, end: content.length }; }
    const index = Math.max(0, Math.min(rows.length - 1, chapterIndex));
    const row = rows[index];
    const chapterStart = BookRepository.byteOffsetToCharIndex(content, row.start ?? 0, encoding);
    const chapterEnd = BookRepository.byteOffsetToCharIndex(content, row.end ?? 0, encoding);
    const section = content.substring(chapterStart, chapterEnd);
    const bodyStart = BookRepository.chapterBodyStart(section, row.title);
    return { start: chapterStart + bodyStart, end: chapterEnd };
  }

  private static getChapterSemanticLength(book: Book, content: string, rows: BookChapter[],
    chapterIndex: number, encoding: string | undefined): number {
    const range = BookRepository.getChapterTextRange(content, rows, chapterIndex, encoding);
    const rawBody = content.substring(range.start, range.end).trim();
    const index = Math.max(0, Math.min(Math.max(0, rows.length - 1), chapterIndex));
    const title = rows.length > 0 ? rows[index].title : '';
    const body = book.format === 'epub'
      ? EpubRepository.removeDuplicateHeading(rawBody, title) : rawBody;
    const segmented = BookRepository.applyChapterReSegment(book, title, body);
    const replaced = ReplaceRuleRepository.applyContentForLength(book, segmented);
    const records = BookContentProcessRepository.getForChapter(book.id, index);
    const processed = BookContentProcessEngine.apply(replaced, records).text;
    return LocalTextSemantics.parse(processed).sourceLength;
  }

  private static applyChapterReSegment(book: Book, chapterTitle: string, body: string): string {
    return book.reSegment === true ? LocalTextReSegmenter.reSegment(body, chapterTitle) : body;
  }

private static async applyChapterContentAsync(
    book: Book,
    chapterTitle: string,
    body: string,
    requestedChapterIndex?: number,
    useReplaceRules: boolean = true
  ): Promise<string> {
    // ① 去重复标题：正文首行如果又抄了一遍章节名（常见于 TXT 转码工具），先剥掉，
    //    否则正文第一段会和页眉/标题重复出现。对齐上游 ContentProcessor.kt:126-155。
    //    「移除重复标题」开关按章节存储（非持久化），关闭时保留正文首行。
    const chapterIndexForDedup = requestedChapterIndex ?? book.chapterIndex ?? 0;
    const shouldRemoveRepeatedTitle = BookRepository.getRemoveRepeatedTitle(book.id, chapterIndexForDedup);
    const deduped = shouldRemoveRepeatedTitle
      ? BookRepository.removeDuplicateChapterTitle(book, chapterTitle, body)
      : body;
    // ② 重新分段（按书开关）。
    const segmented = BookRepository.applyChapterReSegment(book, chapterTitle, deduped);
    // ③ 简繁转换：上游 ContentProcessor.kt:161-171 把它放在 reSegment 之后、HTML 占位之前，
    //    所以替换规则匹配的是转换后的字形（用户写「后」的规则也能命中「後」）。
    const converted = ChineseTextConverter.convert(segmented, BookRepository.chineseConverterType);
    // ④ 特殊样式占位：`<usehtml>…</usehtml>` 在跑替换规则之前先换成占位符，
    //    避免用户写的 `。`→``、`<`→`` 这类规则把富文本标签拆坏；⑥ 之后再原样还原。
    //    对齐上游 ContentProcessor.kt:157-166（AppPattern.useHtmlRegex + useHtmlMap）。
    const htmlMap: Map<string, string> = new Map<string, string>();
    const protectedText = BookRepository.maskSpecialStyle(converted, htmlMap);
    // ⑤ 替换净化：正则规则进 worker 计时，单条超时自动停用（上游 RegexTimeoutException 口径）。
    const ruleResult = useReplaceRules
      ? await ReplaceRuleRepository.applyContentWithResultAsync(book, chapterTitle, protectedText)
      : undefined;
    // ⑥ 还原特殊样式。
    const restored = BookRepository.unmaskSpecialStyle(ruleResult?.text ?? protectedText, htmlMap);
    // 章节下标由调用方给出（它已经从 chapters 行拿到了 index），不再靠标题反查
    const chapterIndex = requestedChapterIndex ?? book.chapterIndex ?? 0;
    if (ruleResult !== undefined) {
      BookRepository.rememberEffectiveReplaceRules(book.id, chapterIndex, ruleResult.effectiveRuleIds);
    }
    await BookContentProcessRepository.waitUntilLoaded();
    const records = BookContentProcessRepository.getForChapter(book.id, chapterIndex);
    // ⑦ 书内净化与用户标记；⑩ 逐行 trim 去空行（对齐上游 ContentProcessor.kt:247-259）。
    const processed = BookContentProcessEngine.apply(restored, records).text;
    const trimmed = BookRepository.trimChapterParagraphs(processed);
    // ⑧ 拼回标题由渲染层负责（本地章节标题单独排版，不再塞回正文），
    //    这与上游 `includeTitle` 的口径差异已在 TXT-READER 表 A3 记录。
    // ⑨ `\u00A0` → 空格只在 Android 8 上做（上游 `isAndroid8`），HarmonyOS 无此步骤。
    return trimmed;
  }

  /**
   * 剥掉正文开头重复出现的章节标题。
   *
   * 上游 `ContentProcessor.kt:131-153` 的正则是
   * `^(\s|\p{P}|书名)*标题(\s)*`，即允许标题前有空白、标点、书名；标题内部的空格
   * 按 `\s*` 放宽。这里用等价写法：把标题按空白拆开逐段拼进正则，容忍任意空白。
   */
  private static removeDuplicateChapterTitle(book: Book, chapterTitle: string, body: string): string {
    const title = chapterTitle.trim();
    if (title.length === 0 || body.length === 0) { return body; }
    const titlePattern = title.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\s+/g, '\\s*');
    const bookPattern = book.title.trim().length > 0
      ? book.title.trim().replace(/[.*+?^${}()|[\]\\]/g, '\\$&') : '';
    const prefix = bookPattern.length > 0
      ? `^([\\s\\u3000\\p{P}]|${bookPattern})*${titlePattern}[\\s\\u3000]*`
      : `^[\\s\\u3000\\p{P}]*${titlePattern}[\\s\\u3000]*`;
    try {
      const match = new RegExp(prefix, 'u').exec(body);
      if (match !== null && match[0].length > 0) {
        return body.substring(match[0].length);
      }
    } catch (_) {
      // 书名/标题里有正则不接受的字符时放弃去重，正文原样返回。
    }
    return body;
  }

  /**
   * 把 `<usehtml>…</usehtml>` 换成不会撞上替换规则的字面占位符。
   *
   * 占位符刻意不含标点、字母和汉字，只由私用区字符和序号组成，
   * 用户的净化规则（大多是标点/字母类）几乎不可能命中它。
   */
  private static maskSpecialStyle(text: string, map: Map<string, string>): string {
    if (!text.includes('<usehtml>')) { return text; }
    let counter = 0;
    return text.replace(/<usehtml>[\s\S]*?<\/usehtml>/g, (matched: string) => {
      const placeholder = `\uE000${counter}\uE001`;
      map.set(placeholder, matched);
      counter++;
      return placeholder;
    });
  }

  /** 把占位符换回真正的富文本块；占位符在替换规则里被改坏时保持原样，不丢内容。 */
  private static unmaskSpecialStyle(text: string, map: Map<string, string>): string {
    if (map.size === 0) { return text; }
    let result = text;
    map.forEach((original: string, placeholder: string) => {
      result = result.split(placeholder).join(original);
    });
    return result;
  }

  /**
   * 逐行 trim 后丢弃空行，用 `\n` 重新拼段。
   *
   * 对齐上游 `ContentProcessor.kt:247-259`：`str.trim { it.code <= 0x20 || it == '　' }`，
   * 空行不进入正文。首行不加缩进的事由渲染层按「段首是否为首段」处理。
   */
  private static trimChapterParagraphs(text: string): string {
    const paragraphs: string[] = [];
    const lines = text.split('\n');
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index];
      let start = 0;
      let end = line.length;
      while (start < end && ((line.charCodeAt(start) <= 0x20) || line[start] === '　')) {
        start++;
      }
      while (end > start && ((line.charCodeAt(end - 1) <= 0x20) || line[end - 1] === '　')) {
        end--;
      }
      if (end > start) {
        paragraphs.push(line.substring(start, end));
      }
    }
    return paragraphs.join('\n');
  }

  private static buildNoTocChapterLayout(
    content: string, maxLengthWithNoToc: number, charset?: string
  ): NoTocChapterLayout {
    const titles: string[] = [];
    const offsets: number[] = [];
    if (content.length === 0) { return { titles: ['全文'], offsets: [] }; }
    const maxLength = Math.max(3000, Math.min(100000, Math.round(maxLengthWithNoToc)));
    const normalizedCharset = (charset ?? 'UTF-8').toUpperCase();
    const utf8 = normalizedCharset.includes('UTF-8');
    const gb = normalizedCharset.startsWith('GB');
    const utf16 = normalizedCharset.includes('UTF-16');
    const thresholdBytes = maxLength * (utf8 ? 3 : gb || utf16 ? 2 : 1);
    let start = 0;
    let part = 1;
    while (start < content.length) {
      offsets.push(start);
      titles.push('第' + part.toString() + '章(1)');
      let end = content.length;
      let cursor = start;
      let scannedBytes = 0;
      while (cursor < content.length) {
        const code = content.charCodeAt(cursor);
        const next = cursor + 1 < content.length ? content.charCodeAt(cursor + 1) : 0;
        const surrogatePair = code >= 0xD800 && code <= 0xDBFF && next >= 0xDC00 && next <= 0xDFFF;
        const width = utf8 ? (surrogatePair ? 4 : code < 0x80 ? 1 : code < 0x800 ? 2 : 3)
          : gb ? (surrogatePair ? 4 : code < 0x80 ? 1 : 2) : utf16 ? 2 : 1;
        if (scannedBytes + width > 512000) { end = cursor; break; }
        if (scannedBytes >= thresholdBytes && code === 10) { end = cursor; break; }
        scannedBytes += width;
        cursor += surrogatePair ? 2 : 1;
      }
      if (end <= start) { end = Math.min(content.length, start + 1); }
      if (end >= content.length) { break; }
      start = end;
      part += 1;
    }
    return { titles: titles, offsets: offsets };
  }

  /** 重新匹配当前启用的 TXT 目录规则，并把阅读位置映射到新章节。 */
  static async refreshToc(book: Book, maxLengthWithNoToc: number = 3000,
    chapters: BookChapter[] = [], forcedRule: string = ''): Promise<TocRefreshResult> {
    if (book.contentPath === undefined || book.format !== 'txt' || !book.isLocal) {
      return { book: book, chapters: [], content: '', changed: false, oldBodyOffsets: [], newBodyOffsets: [] };
    }
    const content = BookRepository.readTextFile(book.contentPath, book.charset);
    // forcedRule 来自「目录规则预览页」：用户已经挑定一条规则，这里不再自动选。
    // 传空串时退回旧行为（按规则库重新挑一次），也就是目录页「更新目录」的语义。
    const chapterRule = forcedRule.trim().length > 0
      ? forcedRule.trim() : BookRepository.resolveChapterRule(undefined, content);
    let chapterTitles: string[] = [];
    let chapterOffsets: number[] = [];
    let chapterVolumes: boolean[] = [];
    if (chapterRule.length > 0) {
      // 切章改流式（1007）；整本 content 仍要读，因为下面还要算位置映射与 totalWordCount。
      const split = await BookRepository.splitChaptersStreaming(book.contentPath, book.charset,
        chapterRule, book.splitLongChapter !== false);
      chapterTitles = split.titles;
      chapterOffsets = split.offsets;
      chapterVolumes = split.volumes;
    }
    if (chapterOffsets.length === 0 && content.length > 0) {
      const layout = BookRepository.buildNoTocChapterLayout(content, maxLengthWithNoToc, book.charset);
      chapterTitles = layout.titles;
      chapterOffsets = layout.offsets;
      chapterVolumes = [];
    }
    // 旧目录从 chapters 行来；没传就说明这本书当前没有目录行。
    const oldTitles: string[] = [];
    const oldOffsets: number[] = [0];
    chapters.forEach((row: BookChapter) => {
      oldTitles.push(row.title);
      oldOffsets.push(row.end ?? 0);
    });
    let changed = (chapterRule.length > 0 ? chapterRule : undefined) !== book.tocRule ||
      oldTitles.length !== chapterTitles.length;
    for (let index = 0; !changed && index < chapterTitles.length; index++) {
      if (oldTitles[index] !== chapterTitles[index] ||
        (oldOffsets[index] ?? -1) !== (chapterOffsets[index] ?? -2) ||
        (chapters[index]?.isVolume === true) !== (chapterVolumes[index] === true)) {
        changed = true;
      }
    }
    if (!changed) {
      return { book: book, chapters: [], content: content, changed: false,
        oldBodyOffsets: [], newBodyOffsets: [] };
    }
    const oldBodyOffsets = BookRepository.getNoTocBodyOffsets(content, oldOffsets, oldTitles.length);
    const newBodyOffsets = BookRepository.getNoTocBodyOffsets(content, chapterOffsets, chapterTitles.length);
    const oldIndex = oldTitles.length > 0
      ? Math.max(0, Math.min(oldTitles.length - 1, book.chapterIndex ?? 0)) : 0;
    const oldStart = oldBodyOffsets[oldIndex] ?? 0;
    const oldEnd = oldOffsets[oldIndex + 1] ?? content.length;
    const oldBodyLength = Math.max(0, oldEnd - oldStart);
    const savedPosition = Math.max(0, Math.trunc(book.androidCharacterPosition ?? 0));
    // readerPositionVersion 已删除：有 androidCharacterPosition 就认为它是章内字符位置。
    const localPosition = book.androidCharacterPosition !== undefined
      ? savedPosition
      : Math.round(oldBodyLength * Math.max(0, Math.min(100, book.chapterProgress ?? 0)) / 100);
    const absolutePosition = Math.max(0, Math.min(content.length, oldStart + localPosition));
    let chapterIndex = 0;
    for (let index = 0; index < newBodyOffsets.length; index++) {
      if ((newBodyOffsets[index] ?? 0) > absolutePosition) { break; }
      chapterIndex = index;
    }
    chapterIndex = Math.min(chapterIndex, Math.max(0, chapterTitles.length - 1));
    const chapterStart = newBodyOffsets[chapterIndex] ?? 0;
    const chapterEnd = chapterOffsets[chapterIndex + 1] ?? content.length;
    const chapterPosition = Math.max(0, Math.min(chapterEnd - chapterStart, absolutePosition - chapterStart));
    const chapterProgress = chapterEnd > chapterStart ? chapterPosition / (chapterEnd - chapterStart) * 100 : 0;
    const chapterCount = Math.max(1, chapterTitles.length);
    const refreshedBook = BookRepository.copyBook(book);
    refreshedBook.chapterIndex = chapterIndex;
    refreshedBook.chapterProgress = chapterProgress;
    refreshedBook.lastChapter = chapterTitles[chapterIndex] ?? book.lastChapter;
    refreshedBook.progress = chapterTitles.length > 0
      ? (chapterIndex + chapterProgress / 100) / chapterCount * 100 : book.progress;
    refreshedBook.chapterCount = chapterTitles.length.toString();
    refreshedBook.androidCharacterPosition = chapterPosition;
    refreshedBook.tocRule = chapterRule.length > 0 ? chapterRule : undefined;
    // 更新目录会刷新 latestChapterTime，但阅读时间与手动序号由 copyBook 原样带回。
    refreshedBook.latestChapterTime = Date.now();
    // 上游 BookShelfItem.isNew = lastCheckCount > 0，无 isLocal 门；本地书刷新目录有新增章节也要亮红点。
    refreshedBook.lastCheckCount = Math.max(chapterTitles.length - oldTitles.length, 0);
    refreshedBook.wordCount = BookRepository.totalWordCount(content);
    refreshedBook.latestChapterTitle = chapterTitles.length > 0 ? chapterTitles[chapterTitles.length - 1] : undefined;
    const refreshedChapters = BookRepository.buildChapterRows(book.contentPath, chapterTitles,
      chapterOffsets, chapterVolumes, content, book.charset);
    return { book: refreshedBook, chapters: refreshedChapters, content: content, changed: true,
      oldBodyOffsets: oldBodyOffsets, newBodyOffsets: newBodyOffsets };
  }

  static async refreshNoTocBook(book: Book, maxLengthWithNoToc: number,
    chapters: BookChapter[] = []): Promise<NoTocBookRefreshResult> {
    if (book.contentPath === undefined || book.format !== 'txt' || !book.isLocal) {
      return { book: book, chapters: [], content: '', changed: false, oldBodyOffsets: [], newBodyOffsets: [] };
    }
    // 当前目录来自 chapters 行，章节标题不再是 Book 的字段。
    const currentTitles: string[] = [];
    const currentOffsets: number[] = [0];
    chapters.forEach((row: BookChapter) => {
      currentTitles.push(row.title);
      currentOffsets.push(row.end ?? 0);
    });
    const isLegacyNoToc = currentTitles.length === 1 && currentTitles[0] === '全文';
    let isGeneratedNoToc = currentTitles.length > 0;
    for (let index = 0; index < currentTitles.length; index++) {
      if (!/^第\d+章\(1\)$/.test(currentTitles[index] ?? '')) {
        isGeneratedNoToc = false;
        break;
      }
    }
    if (!isLegacyNoToc && !isGeneratedNoToc) {
      return { book: book, chapters: [], content: '', changed: false, oldBodyOffsets: [], newBodyOffsets: [] };
    }
    const content = BookRepository.readTextFile(book.contentPath, book.charset);
    // 这里只要判「有没有目录标题」，命中第一个标题就该停（1007 的探测短路）：
    // 传 stopAfterFirstHit = true 后不再扫完整个文件，也不再生成全书行数组。
    const probeRule = BookRepository.resolveChapterRule(undefined, content);
    const probe = await BookRepository.splitChaptersStreaming(book.contentPath, book.charset,
      probeRule, false, true);
    if (probe.offsets.length > 0) {
      return { book: book, chapters: [], content: content, changed: false,
        oldBodyOffsets: [], newBodyOffsets: [] };
    }
    const layout = BookRepository.buildNoTocChapterLayout(content, maxLengthWithNoToc, book.charset);
    let layoutChanged = currentTitles.length !== layout.titles.length;
    for (let index = 0; !layoutChanged && index < layout.titles.length; index++) {
      if (currentTitles[index] !== layout.titles[index] ||
        (currentOffsets[index] ?? -1) !== (layout.offsets[index] ?? -2)) {
        layoutChanged = true;
      }
    }
    if (!layoutChanged) {
      return { book: book, chapters: [], content: content, changed: false,
        oldBodyOffsets: [], newBodyOffsets: [] };
    }
    const oldOffsets = currentOffsets;
    const oldBodyOffsets = BookRepository.getNoTocBodyOffsets(content, oldOffsets, currentTitles.length);
    const newBodyOffsets = BookRepository.getNoTocBodyOffsets(content, layout.offsets, layout.titles.length);
    const oldIndex = Math.max(0, Math.min(currentTitles.length - 1, book.chapterIndex ?? 0));
    const oldStart = oldBodyOffsets[oldIndex] ?? 0;
    const oldEnd = oldOffsets[oldIndex + 1] ?? content.length;
    const oldBodyLength = Math.max(0, oldEnd - oldStart);
    const savedPosition = Math.max(0, Math.trunc(book.androidCharacterPosition ?? 0));
    // readerPositionVersion 已删除：有 androidCharacterPosition 就认为它是章内字符位置。
    const localPosition = book.androidCharacterPosition !== undefined
      ? savedPosition
      : Math.round(oldBodyLength * Math.max(0, Math.min(100, book.chapterProgress ?? 0)) / 100);
    const absolutePosition = Math.max(0, Math.min(content.length, oldStart + localPosition));
    let chapterIndex = 0;
    for (let index = 0; index < newBodyOffsets.length; index++) {
      if ((newBodyOffsets[index] ?? 0) > absolutePosition) { break; }
      chapterIndex = index;
    }
    chapterIndex = Math.min(chapterIndex, Math.max(0, layout.titles.length - 1));
    const chapterStart = newBodyOffsets[chapterIndex] ?? 0;
    const chapterEnd = layout.offsets[chapterIndex + 1] ?? content.length;
    const chapterPosition = Math.max(0, Math.min(chapterEnd - chapterStart, absolutePosition - chapterStart));
    const chapterProgress = chapterEnd > chapterStart ? chapterPosition / (chapterEnd - chapterStart) * 100 : 0;
    const chapterCount = Math.max(1, layout.titles.length);
    const refreshedBook = BookRepository.copyBook(book);
    refreshedBook.chapterIndex = chapterIndex;
    refreshedBook.chapterProgress = chapterProgress;
    refreshedBook.lastChapter = layout.titles[chapterIndex] ?? book.lastChapter;
    refreshedBook.progress = (chapterIndex + chapterProgress / 100) / chapterCount * 100;
    refreshedBook.chapterCount = layout.titles.length.toString();
    refreshedBook.androidCharacterPosition = chapterPosition;
    const refreshedChapters = BookRepository.buildChapterRows(book.contentPath, layout.titles,
      layout.offsets, [], content, book.charset);
    refreshedBook.wordCount = BookRepository.totalWordCount(content);
    refreshedBook.latestChapterTitle = layout.titles.length > 0 ? layout.titles[layout.titles.length - 1] : undefined;
    return {
      book: refreshedBook,
      chapters: refreshedChapters,
      content: content,
      changed: true,
      oldBodyOffsets: oldBodyOffsets,
      newBodyOffsets: newBodyOffsets
    };
  }

private static getNoTocBodyOffsets(content: string, starts: number[], count: number): number[] {
    const offsets: number[] = [];
    for (let index = 0; index < count; index++) {
      const start = starts[index] ?? 0;
      const end = starts[index + 1] ?? content.length;
      const section = content.substring(start, end);
      let trimCount = 0;
      while (trimCount < section.length && /\s/.test(section.charAt(trimCount))) { trimCount++; }
      offsets.push(start + trimCount);
    }
    return offsets;
  }
  private static async createLocalBook(
    id: string,
    title: string,
    contentPath: string,
    chapterIndex: number,
    chapterProgress: number,
    importedContent?: string,
    charset?: string,
    maxLengthWithNoToc: number = 3000,
    parsedAuthor: string = '',
    splitLongChapter: boolean = true
  ): Promise<CreatedLocalBook> {
    let content: string = '';
    try {
      content = importedContent ?? BookRepository.readTextFile(contentPath, charset);
    } catch (error) {
      console.error(`[BookRepository] 读取导入正文失败: ${error}`);
    }
    const chapterRule = BookRepository.resolveChapterRule(undefined, content);
    let chapterTitles: string[] = [];
    let chapterOffsets: number[] = [];
    let chapterVolumes: boolean[] = [];
    // 流式切章的结果留着，建行时复用它的字节偏移，省掉整本扫描（E-028）。
    let streamedSplit: ChapterSplit | undefined = undefined;
    if (chapterRule.length > 0) {
      // 切章改流式（1007），并且整段扫描跑在 taskpool worker 里（E-028）。
      // 判据是「文件在不在磁盘上」而不是「有没有传 importedContent」：
      // importTxtFromUri 会先把源文件拷成 contentPath 再把正文读进内存一起传进来，
      // 文件其实已经在盘上。早前按 importedContent 判，51MB 的书就走整本切章，
      // 设备实测 4853ms，加上读文件与建行超过 6 秒 watchdog → THREAD_BLOCK_6S（E-028）。
      const fileReady = fileIo.accessSync(contentPath);
      const split = fileReady
        ? await BookRepository.splitChaptersStreaming(contentPath, charset, chapterRule,
          splitLongChapter)
        : BookRepository.splitChapters(content, chapterRule, splitLongChapter);
      chapterTitles = split.titles;
      chapterOffsets = split.offsets;
      chapterVolumes = split.volumes;
      if (fileReady) { streamedSplit = split; }
    }
    if (chapterOffsets.length === 0 && content.length > 0) {
      const layout = BookRepository.buildNoTocChapterLayout(content, maxLengthWithNoToc, charset);
      chapterTitles = layout.titles;
      chapterOffsets = layout.offsets;
      chapterVolumes = [];
    }
    const safeChapterIndex = Math.max(0, Math.min(chapterTitles.length - 1, chapterIndex));
    const safeChapterProgress = Math.max(0, Math.min(100, chapterProgress));
    const overallProgress = chapterTitles.length > 0
      ? (safeChapterIndex + safeChapterProgress / 100) / chapterTitles.length * 100
      : 0;
    const wordCount = BookRepository.totalWordCount(content);
    const book: Book = {
      id: id,
      title: title,
      // 作者从文件名解析（批 10 的 :556），解析不到才回落「未知作者」。
      // 原来写死的 '本地 TXT' 是分类不是作者，摆在书架卡作者位会让人以为书名写错了。
      author: parsedAuthor.length > 0 ? parsedAuthor : '未知作者',
      // 上游本地书导入时 kind 是空的，标签由 `upKind()` 现算（格式名 + 文件大小 + 字数）。
      // 本地原来把 kind 写死成「本地」，详情页标签行就多出一个上游没有的「本地」。
      category: '',
      groupName: '本地未分组',
      groupNames: [],
      tocRule: chapterRule.length > 0 ? chapterRule : undefined,
      // 新导入的书以导入时刻作为「最近更新」，未读过所以没有阅读时间。
      latestChapterTime: Date.now(),
      lastChapter: chapterTitles[safeChapterIndex],
      chapterIndex: safeChapterIndex,
      chapterProgress: safeChapterProgress,
      progress: overallProgress,
      chapterCount: chapterTitles.length.toString(),
      contentPath: contentPath,
      format: 'txt',
      charset: charset,
      reSegment: false,
      isLocal: true,
      wordCount: wordCount,
      latestChapterTitle: chapterTitles.length > 0 ? chapterTitles[chapterTitles.length - 1] : undefined,
      lastCheckCount: 0
    };
    // 章节行随书一起返回，调用方写库时两表一起落。
    const chapters = BookRepository.buildChapterRows(contentPath, chapterTitles, chapterOffsets,
      chapterVolumes, content, charset, undefined, undefined, streamedSplit);
    return { book: book, chapters: chapters };
  }

private static readTextFile(path: string, encoding?: string): string {
    const sourceFile = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      const fileSize = fileIo.statSync(sourceFile.fd).size;
      if (fileSize <= 0) { return ''; }
      const buffer = new ArrayBuffer(fileSize);
      const bytesRead = fileIo.readSync(sourceFile.fd, buffer, { length: fileSize });
      if (bytesRead <= 0 || bytesRead !== fileSize) { throw new Error('TXT 文件读取不完整'); }
      const bytes = new Uint8Array(buffer, 0, bytesRead);
      const decoded = BookRepository.decodeTextBytes(bytes, encoding);
      return decoded.replace(/^\uFEFF/, '');
    } finally {
      fileIo.closeSync(sourceFile);
    }
  }

private static async readTextFileAsync(path: string, encoding?: string): Promise<string> {
    const sourceFile = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
    try {
      const fileSize = (await fileIo.stat(path)).size;
      if (fileSize <= 0) { return ''; }
      const chunks: Uint8Array[] = [];
      let offset = 0;
      const chunkSize = 512 * 1024;
      while (offset < fileSize) {
        const length = Math.min(chunkSize, fileSize - offset);
        const chunkBuffer = new ArrayBuffer(length);
        const bytesRead = await fileIo.read(sourceFile.fd, chunkBuffer, { length: length });
        if (bytesRead <= 0) { break; }
        chunks.push(new Uint8Array(chunkBuffer, 0, bytesRead));
        offset += bytesRead;
      }
      if (offset !== fileSize) { throw new Error('本地书籍文件读取不完整'); }
      const bytes = new Uint8Array(offset);
      let cursor = 0;
      for (let index = 0; index < chunks.length; index++) {
        const chunk = chunks[index];
        if (chunk === undefined) { continue; }
        bytes.set(chunk, cursor);
        cursor += chunk.length;
      }
      return BookRepository.decodeTextBytes(bytes, encoding).replace(/^\uFEFF/, '');
    } finally {
      await fileIo.close(sourceFile);
    }
  }

private static decodeTextBytes(bytes: Uint8Array, encoding?: string): string {
    if (encoding !== undefined && encoding.trim().length > 0) {
      const normalizedEncoding = encoding.trim().toLowerCase();
      if (normalizedEncoding === 'unicode' || normalizedEncoding === 'utf-16') {
        if (bytes.length >= 2 && bytes[0] === 0xFE && bytes[1] === 0xFF) {
          return BookRepository.decodeWithEncoding(bytes.slice(2), 'utf-16be');
        }
        if (bytes.length >= 2 && bytes[0] === 0xFF && bytes[1] === 0xFE) {
          return BookRepository.decodeWithEncoding(bytes.slice(2), 'utf-16le');
        }
        return BookRepository.decodeWithEncoding(bytes, 'utf-16le');
      }
      const requestedEncoding = encoding.trim();
      return BookRepository.decodeWithEncoding(bytes, requestedEncoding);
    }
    if (bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF) {
      return BookRepository.decodeWithEncoding(bytes.slice(3), 'utf-8');
    }
    if (bytes.length >= 2 && bytes[0] === 0xFF && bytes[1] === 0xFE) {
      return BookRepository.decodeWithEncoding(bytes.slice(2), 'utf-16le');
    }
    if (bytes.length >= 2 && bytes[0] === 0xFE && bytes[1] === 0xFF) {
      return BookRepository.decodeWithEncoding(bytes.slice(2), 'utf-16be');
    }
    // 没有 BOM：按文件头统计打分选编码，而不是「第一个能解通的编码」。
    const detected = BookRepository.detectTextEncoding(bytes);
    const decoded = BookRepository.tryDecodeWithEncoding(bytes, detected);
    if (decoded !== undefined) { return decoded; }
    // 统计判定出来的编码仍然解不通（样本区恰好含坏字节），退回 UTF-8，
    // 对齐上游 EncodingDetect 失败兜底 "UTF-8" 的行为：书能打开，用户可手动改编码。
    return BookRepository.decodeWithEncoding(bytes, 'utf-8');
  }

  /**
   * 按文件头统计判定编码，对齐上游 `utils/EncodingDetect.kt:55-58` 的
   * `CharsetDetector().setText(bytes).detect()?.name ?: "UTF-8"`：
   * 只看文件头一小段（UTF-8 快路径 + 候选打分），按「像不像正文」取最高分，
   * 而不是「第一个能解通的编码」——GB18030 几乎是任意字节序列的超集，
   * 先试 GB 会让 Big5 的繁体书整本解成生僻字。
   *
   * 打分口径：CJK 汉字、CJK 标点、全角符号、ASCII 可打印字符算正分；
   * 私用区、替换符、控制字符、生僻扩展区算负分。全部候选都解不通时回落 UTF-8，
   * 与上游一样不抛错——书能打开，用户再手动指定编码。
   */
  private static detectTextEncoding(bytes: Uint8Array): string {
    const sampleLength = Math.min(bytes.length, BookRepository.encodingSampleSize);
    // UTF-8 快路径：严格解码能整段通过，且解出来没有替换符，就认定是 UTF-8。
    // 绝大多数 TXT 都是 UTF-8，走这条能省掉 GB18030 / Big5 两次全量解码，
    // 也避免探测阶段往日志里刷满「解码失败」（刷日志本身会拖住主线程）。
    const utf8Sample = BookRepository.tryDecodeSample(bytes, sampleLength, 'utf-8', true);
    if (utf8Sample !== undefined && utf8Sample.indexOf('\uFFFD') < 0 &&
      BookRepository.scoreDecodedText(utf8Sample) > 0) {
      return 'utf-8';
    }
    let bestEncoding = 'utf-8';
    let bestScore = Number.NEGATIVE_INFINITY;
    const candidates: string[] = ['utf-8', 'gb18030', 'big5'];
    for (let index = 0; index < candidates.length; index++) {
      const encoding = candidates[index];
      const decoded = BookRepository.tryDecodeSample(bytes, sampleLength, encoding, true);
      if (decoded === undefined) { continue; }
      const score = BookRepository.scoreDecodedText(decoded);
      // 同分时保留先试的编码（utf-8 优先），与上游按 ICU 置信度取首个最高的口径一致。
      if (score > bestScore) {
        bestScore = score;
        bestEncoding = encoding;
      }
    }
    return bestEncoding;
  }

  /**
   * 解码样本区；样本边界可能把一个多字节字符切开，导致 fatal 解码整段失败，
   * 所以按 0~3 字节回退重试，最多四次。
   */
  private static tryDecodeSample(bytes: Uint8Array, sampleLength: number,
    encoding: string, quiet: boolean = false): string | undefined {
    for (let trim = 0; trim <= 3; trim++) {
      const length = sampleLength - trim;
      if (length <= 0) { return undefined; }
      const decoded = BookRepository.tryDecodeWithEncoding(bytes.subarray(0, length), encoding, quiet);
      if (decoded !== undefined) { return decoded; }
    }
    return undefined;
  }

  /** 给一段解码结果打「像不像中文正文」的分，用于在多个候选编码之间择优。 */
  private static scoreDecodedText(text: string): number {
    if (text.length === 0) { return 0; }
    let positive = 0;
    let negative = 0;
    for (let index = 0; index < text.length; index++) {
      const code = text.charCodeAt(index);
      if (code === 0xFFFD) {
        negative += 4;
      } else if (code < 0x20 && code !== 0x0A && code !== 0x0D && code !== 0x09) {
        negative += 3;
      } else if (code >= 0xE000 && code <= 0xF8FF) {
        negative += 2;
      } else if (code >= 0x3400 && code <= 0x4DBF) {
        negative += 1;
      } else if ((code >= 0x4E00 && code <= 0x9FFF) ||
        (code >= 0x3000 && code <= 0x303F) ||
        (code >= 0xFF00 && code <= 0xFFEF) ||
        (code >= 0x0A && code <= 0x0D)) {
        positive += 2;
      } else if (code >= 0x20 && code <= 0x7E) {
        positive += 1;
      }
    }
    return (positive - negative) / text.length;
  }

private static decodeWithEncoding(bytes: Uint8Array, encoding: string): string {
    const text = BookRepository.tryDecodeWithEncoding(bytes, encoding);
    if (text === undefined) {
      throw new Error(`TXT 文件不是有效的 ${encoding} 文本`);
    }
    return text;
  }

private static tryDecodeWithEncoding(bytes: Uint8Array, encoding: string,
    quiet: boolean = false): string | undefined {
    try {
      const decoder = util.TextDecoder.create(encoding, { fatal: true, ignoreBOM: true });
      return decoder.decodeToString(bytes);
    } catch (error) {
      // 编码探测阶段会故意试错多种候选编码，这些失败是正常的，不能打日志：
      // 打印本身要写 hilog socket，书籍打开时可能一次刷出十几条，主线程会被拖住。
      if (!quiet) {
        console.error(`[BookRepository] 按编码解码失败: ${error}`);
      }
      return undefined;
    }
  }

/** 取路径末段并解码，与上游 FileDoc 的 fileName 语义一致（含扩展名）。 */
  static getFileName(uri: string): string {
    const separator = uri.lastIndexOf('/');
    const rawName = separator >= 0 ? uri.substring(separator + 1) : uri;
    try {
      return decodeURIComponent(rawName);
    } catch (error) {
      console.error(`[BookRepository] 解析文件名失败: ${error}`);
      return rawName;
    }
  }

private static ensureDirectory(path: string): void {
    try {
      fileIo.mkdirSync(path, true);
    } catch (error) {
      try {
        if (fileIo.lstatSync(path).isDirectory()) { return; }
      } catch (error) {
        console.error(`[BookRepository] 创建目录后读取属性失败: ${error}`);
      }
      if (error instanceof Error) { throw error; }
      throw new Error('无法创建本地书籍目录');
    }
  }

private static getTitle(fileName: string): string {
    const lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.txt')) {
      return fileName.substring(0, fileName.length - 4);
    }
    return fileName.length > 0 ? fileName : '本地书籍';
  }

  /**
   * 取书目的主键路径，与 deleteBook / saveBookOrder 同口径（contentPath 优先）。
   *
   * 从 LocalBookRestorePlanner.bookUrlOf 挪过来（批 10）：导入判重与接回也要用同一个键，
   * 两处各写一遍迟早会漂。
   */
  static bookUrlOf(book: Book): string {
    return book.contentPath ?? book.androidOriginalPath ?? '';
  }

  /** 去掉已知电子书后缀，得到默认书名；供导入判重与接回比对共用。 */
  static localTitleFromFileName(fileName: string): string {
    const lowerName = fileName.toLowerCase();
    const suffixes: string[] = ['.txt', '.epub', '.pdf', '.mobi', '.azw3', '.azw', '.umd'];
    for (let index = 0; index < suffixes.length; index += 1) {
      const suffix = suffixes[index];
      if (suffix !== undefined && lowerName.endsWith(suffix)) {
        return fileName.substring(0, fileName.length - suffix.length);
      }
    }
    return fileName.length > 0 ? fileName : '本地书籍';
  }

  /**
   * 从文件名解析书名与作者，对应上游 LocalBook.analyzeNameAuthor 的兜底分支。
   *
   * 四个内置正则与上游 LocalBook.kt 的 nameAuthorPatterns 一致；
   * 用户自定义脚本（bookImportFileName）不做——那是 JS 引擎能力，本地没有脚本运行时。
   */
  static parseNameAuthor(fileName: string): ParsedBookName {
    const stem = BookRepository.localTitleFromFileName(fileName);
    const patterns: RegExp[] = [
      /^(.*?)《([^《》]+)》.*?作者[：:](.*)$/,
      /^(.*?)《([^《》]+)》(.*)$/,
      // 后两条与上游一样用空捕获组占位，保证第 2 组始终是书名、第 3 组是作者；
      // 少了这个空组会把书名和作者解析反（实测「某某书 作者：某某人」曾颠倒）。
      /^()(.+?) 作者[：:](.+)$/,
      /^()(.+?) by (.+)$/
    ];
    for (let index = 0; index < patterns.length; index += 1) {
      const pattern = patterns[index];
      if (pattern === undefined) {
        continue;
      }
      const matched = pattern.exec(stem);
      if (matched === null) {
        continue;
      }
      const title = (matched[2] ?? '').trim();
      if (title.length === 0) {
        continue;
      }
      const author = BookRepository.formatBookAuthor(
        (matched[1] ?? '') + (matched[3] ?? ''));
      return { title: title, author: author };
    }
    const title = BookRepository.formatBookName(stem);
    // 兜底：书名去掉夹带的「作者：X」「X 著」，剩下那段当作作者。
    const rest = stem.replace(title, '');
    const author = BookRepository.formatBookAuthor(rest);
    return { title: title.length > 0 ? title : stem, author: author.length > 0 ? author : '' };
  }

  /** 去掉文件名里夹带的「作者：X」「X 著」等片段。 */
  private static formatBookName(name: string): string {
    return name.replace(/\s+作\s*者.*|\s+\S+\s+著/g, '').trim();
  }

  private static formatBookAuthor(author: string): string {
    return author.replace(/^\s*作\s*者[:：\s]+|\s+著/g, '').trim();
  }

  /**
   * 判断某个待导入文件是否已在书架（批 10 的 :555）。
   *
   * 上游用 originName = 文件名（BookDao.hasFile）；本地 originName 落的是
   * local-<md5>.txt，所以改用 title，与 planLocalBookImportReuse 是同一条等价关系。
   *
   * **比对用的书名必须走 parseNameAuthor**：导入时写库的 title 就是它解析出来的，
   * 用 localTitleFromFileName（只去后缀）会与「某某书 作者：某某人.txt」这类文件名对不上，
   * 确认页就会把已在书架的书显示成「未上架」。
   *
   * **故意要求正文不缺失**：正文缺失的同名记录应当显示为「可接回」而不是「已上架」，
   * 否则用户在确认页看到「已上架」就不会导入，接回功能永远触发不了。
   * 这一点与上游 hasFile（只看记录在不在）不同。
   */
  static isFileOnShelf(books: Book[], fileName: string): boolean {
    const targetTitle = BookRepository.parseNameAuthor(fileName).title;
    return books.some((book: Book) =>
      BookRepository.isPersistableBook(book)
      && !BookRepository.isBodyMissing(book)
      && book.title === targetTitle);
  }

  /**
   * 读整本正文，供目录规则预览页按规则扫标题。
   *
   * 预览是一次性动作（用户挑规则时才点开），不做窗口缓存；
   * 读不到或不是本地 TXT 时返回空串，由预览页展示 0 章。
   */
  static readBookContentForPreview(book: Book): string {
    if (book.contentPath === undefined || book.format !== 'txt' || !book.isLocal) {
      return '';
    }
    try {
      return BookRepository.readTextFile(book.contentPath, book.charset);
    } catch (_) {
      return '';
    }
  }

  /**
   * 用一条章节正则扫整本正文，返回命中行样本与命中总数。
   *
   * 供「目录规则预览页」使用：用户挑规则时先看到「这条规则能切出几章、前几百章长什么样」，
   * 不用先保存再回目录页试。口径对齐上游 `TxtTocRulePreviewViewModel.analyzeWithPattern`：
   * 只收前 `previewChapterLimit`（500）条标题，`totalCount` 全量计数。
   *
   * 与上游的差别只有一处：上游边读边扫 512KB 字节块，本地整本已在内存里，直接按行扫。
   */
  static previewTocMatches(content: string, chapterRule: string): TocRulePreviewResult {
    const lines = BookRepository.splitPreviewLines(content);
    const titles: string[] = [];
    let totalCount = 0;
    let index = 0;
    // 同步版给「只算一条」的场景用；预览页几十条规则要整体挪到 worker 里跑，
    // 走 `TocRulePreviewEngine.countAll`，不在主线程扫。
    while (index < lines.length) {
      const chunk = BookRepository.scanTocMatchesPreview(lines, chapterRule, index, titles);
      if (chunk.aborted) {
        return { chapterTitles: [], totalCount: 0 };
      }
      totalCount += chunk.matched;
      index = chunk.nextIndex;
    }
    return { chapterTitles: titles, totalCount: totalCount };
  }

  /** 预览扫描按行切片：一次扫这么多行就让出一帧，避免几十条规则把主线程占满。 */
  static readonly previewScanChunkLines: number = 4000;

  /** 把整本正文按行切开：预览页几十条规则共用一份行数组，不必每条规则都 split 一遍。 */
  static splitPreviewLines(content: string): string[] {
    return content.split('\n');
  }

  /**
   * 从 `fromIndex` 起最多扫 `previewScanChunkLines` 行，命中标题追加进 `chapterTitles`。
   *
   * 预览页有几十条规则、每条都要扫全书，一次性算完会让主线程被 watchdog 判成
   * THREAD_BLOCK_6S，所以调用方按帧推进：每次只扫一片，再 `setTimeout` 接着扫。
   */
  static scanTocMatchesPreview(lines: string[], chapterRule: string, fromIndex: number,
    chapterTitles: string[]): TocRulePreviewChunk {
    const pattern = chapterRule.trim();
    if (pattern.length === 0) {
      return { matched: 0, nextIndex: lines.length, aborted: true };
    }
    let regex: RegExp;
    try {
      regex = TxtTocRuleRepository.compileRegex(pattern, 'm');
    } catch (_) {
      // 正则写坏时不抛，预览页显示 0 章（上游 PatternSyntaxException 同样只给 totalCount = 0）。
      return { matched: 0, nextIndex: lines.length, aborted: true };
    }
    const end = Math.min(lines.length, fromIndex + BookRepository.previewScanChunkLines);
    let matched = 0;
    for (let index = fromIndex; index < end; index++) {
      const line = (lines[index] ?? '').replace(/\r$/, '');
      if (line.trim().length === 0) {
        continue;
      }
      regex.lastIndex = 0;
      if (!regex.test(line)) {
        continue;
      }
      matched += 1;
      if (chapterTitles.length < BookRepository.previewChapterLimit) {
        chapterTitles.push(line.trim());
      }
    }
    return { matched: matched, nextIndex: end, aborted: false };
  }

  /** 选择 TXT 章节规则；无用户规则命中时保留旧版默认识别，避免升级后旧书突然变成整本一章。 */
  private static resolveChapterRule(cachedRule: string | undefined, content: string): string {
    if (cachedRule !== undefined && cachedRule.length > 0) { return cachedRule; }
    const sample = content.length > BookRepository.tocSampleSize
      ? content.substring(0, BookRepository.tocSampleSize) : content;
    const selected = TxtTocRuleRepository.selectForSample(sample).rule;
    // 兜底正则对齐上游内置首位默认规则的章节部分：带 `节(?!课)`、`集(?![合和])`、`正文(?!完|结)`
    // 三处前瞻排除，避免「第1节课」「第3集合」「正文完」被当成章节标题。
    return selected?.chapterRule ?? BookRepository.fallbackChapterRule;
  }

  /**
   * 没有任何规则达到命中门槛时的兜底切章正则。
   * 形制取自内置规则「目录」（serialNumber 1）：允许行首 0~4 个空格或全角空格，
   * 标题以 `.{0,30}$` 收尾，逐行匹配时等价于「整行就是标题」。
   */
  private static readonly fallbackChapterRule: string =
    '^[ 　\\t]{0,4}(?:序章|楔子|正文(?!完|结)|终章|后记|尾声|番外|' +
      '第\\s{0,4}[\\d〇零一二两三四五六七八九十百千万壹贰叁肆伍陆柒捌玖拾佰仟]+?\\s{0,4}' +
      '(?:章|节(?!课)|卷|集(?![合和]))).{0,30}$';

  /** 标题、起点与卷标记来自同一次匹配，确保阅读偏移和目录显示对齐。 */
  private static splitChapters(content: string, chapterRule: string,
    splitLongChapter: boolean = true): ChapterSplit {
    const resolvedRule = chapterRule.trim().length > 0
      ? chapterRule : BookRepository.resolveChapterRule(undefined, content);
    const starts = TxtTocRuleRepository.splitChapterStarts(content, resolvedRule);
    const volumeRule = TxtTocRuleRepository.resolveVolumeRule(resolvedRule);
    const titles: string[] = [];
    const offsets: number[] = [];
    const volumes: boolean[] = [];
    // 第一个标题之前的正文单独成「前言」章，对齐上游 TextFile.kt:237-252：
    // 书名页、内容简介、作者的话都写在第 1 章之前，不单独成章就永远读不到。
    let intro: string | undefined = undefined;
    if (starts.length > 0 && starts[0] > 0) {
      const head = content.substring(0, starts[0]);
      if (head.trim().length > 0) {
        titles.push('前言');
        offsets.push(0);
        volumes.push(false);
        intro = head.length <= 500 ? head : head.substring(0, 500);
      }
    }
    for (let index = 0; index < starts.length; index++) {
      const start = starts[index];
      const end = index + 1 < starts.length ? starts[index + 1] : content.length;
      const lineEnd = content.indexOf('\n', start);
      const rawLine = lineEnd >= 0 ? content.substring(start, lineEnd) : content.substring(start);
      const title = rawLine.replace(/\r$/, '').trim().substring(0, 80);
      BookRepository.appendChapterRange(content, start, end, title,
        titles, offsets, volumes, splitLongChapter);
    }
    // 卷标记按最终标题重新判定：长章拆出的子章标题带 `(1)` 后缀，仍应沿用原章的卷归属。
    const flags = TxtTocRuleRepository.markVolumeTitles(titles, volumeRule);
    return { titles: titles, offsets: offsets, volumes: flags, intro: intro };
  }

  /**
   * 流式切章：按 512000 字节窗口扫标题行，不再把整本读成一个字符串再 `split`。
   *
   * 与 `splitChapters` 的输出逐项相等（章名、字符偏移、卷标记、intro），
   * 差别只在读法：`splitChapters` 要 `content.split('\n')` 生成全书行数组，
   * 200MB 的书光这一步就是几百万个字符串。这里按窗口读、按行判，内存占用与书大小无关。
   *
   * `offsets` 仍是**字符**偏移（`ChapterSplit` 的口径），建行时照旧走
   * `buildChapterRows`，所以 `start`/`end`/`wordCount` 的算法一个字没变。
   *
   * @param stopAfterFirstHit 只判「有没有标题」时传 true：命中第一个标题就停，不再读后面的块。
   */
  private static async splitChaptersStreaming(path: string, encoding: string | undefined,
    chapterRule: string, splitLongChapter: boolean,
    stopAfterFirstHit: boolean = false): Promise<ChapterSplit> {
    const resolvedRule = chapterRule.trim().length > 0
      ? chapterRule : BookRepository.fallbackChapterRule;
    // 卷规则在 worker 里不能用（它依赖 TxtTocRuleRepository 的静态缓存），
    // 所以这里先解析成正则源码随请求一起递进去，worker 内自己编译。
    const volumeRule = TxtTocRuleRepository.resolveVolumeRule(resolvedRule);
    const request: TxtScanRequest = {
      path: path,
      encoding: encoding ?? 'utf-8',
      chapterRule: resolvedRule,
      volumeRule: volumeRule,
      splitLongChapter: splitLongChapter,
      stopAfterFirstHit: stopAfterFirstHit,
      maxLengthWithToc: BookRepository.maxLengthWithToc
    };
    const scan = await TxtChapterScanner.scan(request);
    return {
      titles: scan.titles,
      offsets: scan.offsets,
      volumes: scan.volumes,
      intro: scan.intro,
      byteOffsets: scan.byteOffsets,
      charCount: scan.charCount,
      byteCount: scan.byteCount,
      trimmedCharCount: scan.trimmedCharCount
    };
  }

  /**
   * 追加一章；单章超过 maxLengthWithToc 时按上游 TextFile.kt:208-231 二次拆分。
   *
   * 拆出的子章标题是 `原章名(1)`、`原章名(2)`：上游把整段（含标题行）交给子章，
   * 并把原章从目录里去掉，避免留下读不出正文的零长度空壳章。
   *
   * 二次拆分走的是**无目录切分**（上游 `analyze(lastStart, curOffset + chapterLength)` 调的是
   * `TextFile.kt:358` 那个不带 pattern 的重载，按 maxLengthWithNoToc 阈值 + 换行处断开），
   * 不是再拿目录规则切一遍。这里早前多写了一次 `splitChapterStarts(slice, chapterRule)`，
   * 而 slice 的首行就是原章标题本身，`splitChapterStarts` 必然返回 [0]，
   * 于是任何超长章都只产出 1 个子章 `原章名(1)`、等于没拆——已按上游改掉。
   */
  private static appendChapterRange(content: string, start: number, end: number, title: string,
    titles: string[], offsets: number[], volumes: boolean[],
    splitLongChapter: boolean = true): void {
    const safeTitle = title.length > 0 ? title : '无标题章节';
    const byteLength = BookRepository.sliceByteLength(content, start, end, undefined);
    // 关掉长章拆分（上游 Book.config.splitLongChapter = false）时整段直接成一章，
    // 与上游 TextFile.kt:208 / :334 的 `if (book.getSplitLongChapter() && ...)` 同口径。
    if (!splitLongChapter || byteLength <= BookRepository.maxLengthWithToc || end <= start) {
      titles.push(safeTitle);
      offsets.push(start);
      volumes.push(false);
      return;
    }
    // 超过 maxLengthWithToc：按无目录阈值（上游 maxLengthWithNoToc，默认 3000）切成多段，
    // 每段标题是 `原章名(N)`。
    const slice = content.substring(start, end);
    const layout = BookRepository.buildNoTocChapterLayout(slice, 3000, undefined);
    if (layout.offsets.length === 0) {
      titles.push(safeTitle);
      offsets.push(start);
      volumes.push(false);
      return;
    }
    for (let index = 0; index < layout.offsets.length; index++) {
      titles.push(`${safeTitle}(${index + 1})`);
      offsets.push(start + (layout.offsets[index] ?? 0));
      volumes.push(false);
    }
  }

  /** 字符区间按指定编码折算成字节数；用于判断单章是否超过 maxLengthWithToc。 */
  private static sliceByteLength(content: string, start: number, end: number,
    encoding: string | undefined): number {
    const normalized = BookRepository.normalizeEncoding(encoding);
    const safeEnd = Math.min(content.length, Math.max(start, end));
    let bytes = 0;
    let index = start;
    while (index < safeEnd) {
      const width = BookRepository.charByteWidth(content, index, normalized);
      bytes += width;
      index += width === 4 ? 2 : 1;
    }
    return bytes;
  }

}

