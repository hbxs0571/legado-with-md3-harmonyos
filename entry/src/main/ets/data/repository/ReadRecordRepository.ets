import { preferences } from '@kit.ArkData';
import { Book } from '../../model/Book';
import { ReadRecordDetail, ReadRecordRepairReport, ReadRecordSession, ReadRecordSummary, ReadTimeRecord } from '../../model/ReadRecord';
import { RdbQuery } from './RdbQuery';
import { ReadRecordDao } from '../dao/ReadRecordDao';
import { LocalPreferencesKeys, LocalPreferencesRepository } from '../local/LocalPreferencesRepository';
import { normalizeBookIdentity } from '../../domain/model/BookMatchKey';

/** 由会话派生的两层数据：按日明细与书籍汇总。 */
interface ReadRecordDerived {
  details: ReadRecordDetail[];
  summaries: ReadRecordSummary[];
}

/** 备份写出/恢复用的三张表快照，字段名与上游 Room 实体一致。 */
export interface ReadRecordBackupSnapshot {
  summaries: ReadRecordSummary[];
  details: ReadRecordDetail[];
  sessions: ReadRecordSession[];
}

/**
 * 阅读记录仓储，对应上游 io.legado.app.data.repository.ReadRecordRepository。
 *
 * 三层结构（会话 / 按日明细 / 书籍汇总）分别落在三张表里：
 * - `readRecordSession`：一次连续阅读一行，是唯一的权威数据源；
 * - `readRecordDetail`：按「书名 + 作者 + 日期」聚合，跨午夜的会话会被切到两个日期；
 * - `readRecord`：按「书名 + 作者」聚合的累计时长。
 *
 * 明细与汇总都能从会话重算出来，这样做是为了和上游的读写路径一致，
 * 备份文件（readRecord.json / readRecordDetail.json / readRecordSession.json）可以直接映射。
 *
 * 列名陷阱：上游把「本次阅读时所在的章节序号」存进 `readRecordSession.words` 列，
 * 列名写着 words 但语义是章节序号，读取时要映射回模型的 chapterIndex。
 */
export class ReadRecordRepository {
  private readonly localPreferences: LocalPreferencesRepository;

  /** 构造注入：依赖由 `di/AppContainer` 装配（对齐上游 Koin `single { XxxRepository(get()) }`）。 */
  constructor(localPreferences: LocalPreferencesRepository) {
    this.localPreferences = localPreferences;
  }

  /**
   * 本库只承载上游放在 `local_ui_status` 之外、且确实属于阅读记录私有的键（老版本会话文本）。
   * 总开关与显示模式等四个键已迁到 `LocalPreferencesRepository`，与上游同库同键名。
   */
  private readonly preferenceName: string = 'legado_read_records';
  /** 旧版本的总开关键名（本库、值 '1'/'0'）。仅用于一次性迁移到 `enableReadRecord`。 */
  private readonly legacyEnabledKey: string = 'enabled';
  /** 老版本的会话文本键，只在搬迁时读一次。 */
  private readonly legacySessionsKey: string = 'sessions_v1';
  /** 删除确认「不再提醒」长期档，键名与上游 READ_RECORD_SKIP_DELETE_CONFIRM 一致。 */
  private readonly skipDeleteConfirmKey: string = 'readRecordSkipDeleteConfirm';
  /** 显示模式键。值与上游一致：存枚举名字符串（AGGREGATE/TIMELINE/LATEST），不存数字，便于备份互通。 */
  private readonly displayModeKey: string = 'readRecordDisplayMode';
  /** 作者为空的旧记录归属决定，键名与上游 READ_RECORD_ALIAS_DECISIONS 一致。 */
  private readonly aliasDecisionsKey: string = 'readRecordAliasDecisions';
  /** 归属决定里 key 与 MERGE/KEEP 的分隔符，与上游 ReadRecordAliasDecision.SEPARATOR 一致。 */
  private readonly aliasDecisionSeparator: string = '\u0001';

  /** 一次阅读不足这个时长就不记账，对应上游 ReadBook.MIN_READ_DURATION。 */
  readonly minimumReadDurationMs: number = 10 * 1000;
  /** 自动提交间隔，对应上游 ReadBook.AUTO_SAVE_INTERVAL。 */
  readonly autoSaveIntervalMs: number = 120 * 1000;
  /** 连续会话合并阈值，对应上游 CONTINUOUS_READ_SESSION_GAP_MILLIS。 */
  readonly continuousSessionGapMs: number = 20 * 60 * 1000;

  private saveQueue: Promise<void> = Promise.resolve();

  // ---- 当前进行中的会话（内存态，对应上游 ReadBook.currentActiveSession） ----
  private activeBookId: string = '';
  private activeBookName: string = '';
  private activeBookAuthor: string = '';
  private activeStartTime: number = 0;
  private activeEndTime: number = 0;
  private activeChapterIndex: number = 0;

  /**
   * 阅读记录总开关，对应上游 localPreferences 里的 readRecordEnabled。
   *
   * 写入是异步的，读取走内存缓存：saveSession 在热路径上需要同步判断。
   * 应用启动时调 loadEnabled 把持久化值读进缓存。
   */
  private enabledCache: boolean = true;

  isEnabled(): boolean {
    return this.enabledCache;
  }

  async loadEnabled(context: Context): Promise<boolean> {
    try {
      await this.localPreferences.load(context);
      await this.migrateLegacyEnabled(context);
      this.enabledCache =
        this.localPreferences.getBoolean(LocalPreferencesKeys.ENABLE_READ_RECORD, true);
    } catch (_) {
      this.enabledCache = true;
    }
    return this.enabledCache;
  }

  /**
   * 一次性搬迁：旧版本把总开关存成 `legado_read_records` 库的 `enabled`（字符串 '1'/'0'）。
   * 上游的键是 `local_ui_status` 库的 `enableReadRecord`（布尔）。这里按「新键已有值就不覆盖」
   * 的迁移语义搬一次，搬完把旧键写成新值，避免下次重复搬。
   */
  private async migrateLegacyEnabled(context: Context): Promise<void> {
    try {
      const legacy = await preferences.getPreferences(context, this.preferenceName);
      const legacyValue = await legacy.get(this.legacyEnabledKey, '');
      const text = legacyValue as string;
      if (text !== '1' && text !== '0') { return; }
      const current = this.localPreferences.getBoolean(LocalPreferencesKeys.ENABLE_READ_RECORD, true);
      const migrated = text === '1';
      if (current === migrated) { return; }
      await this.localPreferences.putBoolean(context, LocalPreferencesKeys.ENABLE_READ_RECORD, migrated);
    } catch (_) {
      // 迁移失败不阻断：读侧按默认 true 走，用户下次改开关会直接写新键。
    }
  }

  async setEnabled(context: Context, enabled: boolean): Promise<void> {
    if (!enabled) {
      await this.saveQueue;
      this.discardActive();
    }
    this.enabledCache = enabled;
    await this.putEnabled(context, enabled ? '1' : '0');
  }

  // ---------------------------------------------------------------- 读

  async loadSessions(context: Context): Promise<ReadRecordSession[]> {
    try {
      return this.readSessions(await ReadRecordDao.allSession(context));
    } catch (_) {
      return [];
    }
  }

  async loadDetails(context: Context): Promise<ReadRecordDetail[]> {
    try {
      return this.readDetails(await ReadRecordDao.allDetail(context));
    } catch (_) {
      return [];
    }
  }

  /**
   * 今日阅读时长（毫秒）。与阅读记录页同口径：读权威明细表按 date 聚合，
   * 日期用本地时区的 toDateKey（YYYY-MM-DD），绝不与会话时长走两套算法。
   */
  async todayReadMillis(context: Context): Promise<number> {
    const today = this.toDateKey(Date.now());
    const details = await this.loadDetails(context);
    return details.reduce((total: number, detail: ReadRecordDetail) =>
      detail.date === today ? total + detail.readTime : total, 0);
  }

  async loadSummaries(context: Context): Promise<ReadRecordSummary[]> {
    try {
      return this.readSummaries(await ReadRecordDao.all(context));
    } catch (_) {
      return [];
    }
  }

  /** 会话行 → 会话列表。丢掉起止倒置的坏行，按结束时间倒序。 */
  private readSessions(rows: ReadRecordSession[]): ReadRecordSession[] {
    const sessions: ReadRecordSession[] = [];
    for (const row of rows) {
      // 起止时间倒置的行直接丢掉：它们是历史数据里的坏行，参与统计只会让时长变成负数
      if (row.endTime <= row.startTime) { continue; }
      sessions.push(row);
    }
    return sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => right.endTime - left.endTime);
  }

  /** 明细行 → 按日明细。丢掉零时长的坏行，按日期倒序。 */
  private readDetails(rows: ReadRecordDetail[]): ReadRecordDetail[] {
    const details: ReadRecordDetail[] = [];
    for (const row of rows) {
      if (row.readTime <= 0) { continue; }
      details.push(row);
    }
    return details.sort((left: ReadRecordDetail, right: ReadRecordDetail) => right.date.localeCompare(left.date));
  }

  /** 汇总行 → 书籍汇总。丢掉零时长的坏行，按最后阅读时间倒序。 */
  private readSummaries(rows: ReadRecordSummary[]): ReadRecordSummary[] {
    const summaries: ReadRecordSummary[] = [];
    for (const row of rows) {
      if (row.readTime <= 0) { continue; }
      summaries.push(row);
    }
    return summaries.sort((left: ReadRecordSummary, right: ReadRecordSummary) => right.lastRead - left.lastRead);
  }

  /**
   * 转成旧版扁平记录，供阅读记录页现有的三种视图直接渲染。
   *
   * 旧视图只认 id/bookId/bookName/bookAuthor/startTime/endTime/durationMs，
   * 这里按会话一一映射，等页面改成直接读会话与明细后再撤掉。
   */
  toTimelineRecords(sessions: ReadRecordSession[]): ReadTimeRecord[] {
    const records: ReadTimeRecord[] = [];
    for (const session of sessions) {
      records.push({
        id: `${session.bookUrl}-${session.startTime}-${session.endTime}`,
        bookId: session.bookUrl,
        bookName: session.bookName,
        bookAuthor: session.bookAuthor,
        startTime: session.startTime,
        endTime: session.endTime,
        durationMs: session.endTime - session.startTime,
        chapterIndex: session.chapterIndex
      });
    }
    return records;
  }

  // ---------------------------------------------------------------- 展示辅助

  /** 时长四段格式化：天/小时/分钟/秒任意非零都拼，全零返回「0秒」。 */
  formatDuration(millis: number): string {
    const days = Math.floor(millis / (1000 * 60 * 60 * 24));
    const hours = Math.floor((millis % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
    const minutes = Math.floor((millis % (1000 * 60 * 60)) / (1000 * 60));
    const seconds = Math.floor((millis % (1000 * 60)) / 1000);
    const d = days > 0 ? `${days}天` : '';
    const h = hours > 0 ? `${hours}小时` : '';
    const m = minutes > 0 ? `${minutes}分钟` : '';
    const s = seconds > 0 ? `${seconds}秒` : '';
    const text = `${d}${h}${m}${s}`;
    return text.length === 0 ? '0秒' : text;
  }

  /** 复制一条会话；ArkTS 不支持对象展开，逐字段构造。 */
  private cloneSession(session: ReadRecordSession, endTime: number): ReadRecordSession {
    return {
      deviceId: session.deviceId,
      bookName: session.bookName,
      bookAuthor: session.bookAuthor,
      bookUrl: session.bookUrl,
      startTime: session.startTime,
      endTime: endTime,
      chapterIndex: session.chapterIndex
    };
  }

  /**
   * 合并相邻的同书会话，对应上游 mergeContinuousSessions。
   * 只看相邻两条，间隔不超过 continuousSessionGapMs 就延长上一条的结束时间。
   */
  mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[] {
    const merged: ReadRecordSession[] = [];
    for (const current of sessions) {
      const last = merged.length > 0 ? merged[merged.length - 1] : undefined;
      if (last !== undefined && current.bookName === last.bookName &&
        current.bookAuthor === last.bookAuthor &&
        (current.startTime - last.endTime) <= this.continuousSessionGapMs) {
        merged[merged.length - 1] = this.cloneSession(last, current.endTime);
      } else {
        merged.push(this.cloneSession(current, current.endTime));
      }
    }
    return merged;
  }

  /** 日期友好化：今天/昨天/N天前（2~5 天），其余原样返回 yyyy-MM-dd。 */
  formatFriendlyDate(dateKey: string): string {
    const todayMidnight = this.midnightOf(this.toDateKey(Date.now()));
    const inputMidnight = this.midnightOf(dateKey);
    if (inputMidnight === 0) { return dateKey; }
    const daysBetween = Math.round((todayMidnight - inputMidnight) / (1000 * 60 * 60 * 24));
    if (daysBetween === 0) { return '今天'; }
    if (daysBetween === 1) { return '昨天'; }
    if (daysBetween >= 2 && daysBetween <= 5) { return `${daysBetween}天前`; }
    return dateKey;
  }

  // ---------------------------------------------------------------- 本书维度

  /** 按（书名, 作者）取一本书的累计汇总，对应上游 getBookReadTime。 */
  async loadBookSummaries(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSummary> {
    const summaries = await this.loadSummaries(context);
    const matched = summaries.find((item: ReadRecordSummary) =>
      item.bookName === bookName && item.bookAuthor === bookAuthor);
    if (matched !== undefined) { return matched; }
    return { deviceId: '', bookName: bookName, bookAuthor: bookAuthor, readTime: 0, lastRead: 0 };
  }

  /**
   * 按副本取本书会话并按自然日分组：日倒序、天内按开始时间倒序。
   * 对应上游 toTimelineDays；bookUrl 为空的历史记录退回按（书名, 作者）匹配。
   */
  async loadBookTimelineDays(
    context: Context, bookUrl: string, bookName: string, bookAuthor: string
  ): Promise<ReadRecordSession[][]> {
    const sessions = await this.loadSessions(context);
    const groups: Map<string, ReadRecordSession[]> = new Map<string, ReadRecordSession[]>();
    for (const session of sessions) {
      const matched = bookUrl.length > 0 ? session.bookUrl === bookUrl :
        (session.bookName === bookName && session.bookAuthor === bookAuthor);
      if (!matched) { continue; }
      const dateKey = this.toDateKey(session.startTime);
      const day = groups.get(dateKey);
      if (day === undefined) { groups.set(dateKey, [session]); }
      else { day.push(session); }
    }
    const dateKeys: string[] = Array.from(groups.keys()).sort(
      (left: string, right: string) => right.localeCompare(left));
    const days: ReadRecordSession[][] = [];
    for (const dateKey of dateKeys) {
      const day = groups.get(dateKey) ?? [];
      day.sort((left: ReadRecordSession, right: ReadRecordSession) => right.startTime - left.startTime);
      days.push(day);
    }
    return days;
  }

  // ---------------------------------------------------------------- 删除

  /** 删会话行并按剩余会话整体重算明细与汇总；会话是权威源，删派生行会被重算写回。 */
  private async deleteSessionsAndRebuild(
    context: Context, remove: () => Promise<void>
  ): Promise<void> {
    await this.saveQueue;
    const previous = await this.loadSessions(context);
    try {
      await RdbQuery.inTransaction(context, remove);
    } catch (error) {
      throw new Error(`删除阅读记录失败：${(error as Error).message}`);
    }
    const next = await this.loadSessions(context);
    await this.rebuildDetailsAndSummaries(context, previous, next);
  }

  /** 单条删除：时间线条目按会话复合键定位。 */
  async deleteSessionById(context: Context, session: ReadRecordSession): Promise<void> {
    await this.deleteSessionsAndRebuild(context, async (): Promise<void> => {
      await ReadRecordDao.deleteSessionsByExactKey(context, session.bookName, session.bookAuthor,
        session.bookUrl, session.startTime, session.endTime);
    });
  }

  /** 单条删除：汇总条目按（设备, 书名, 作者, 日期）删该日的底层会话。 */
  async deleteDetailByIdKey(
    context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string
  ): Promise<void> {
    await this.deleteSessionsAndRebuild(context, async (): Promise<void> => {
      await ReadRecordDao.deleteSessionsByBookAndDate(context, deviceId, bookName, bookAuthor, date);
    });
  }

  /** 单条删除：最后阅读条目按（书名, 作者）删这本书的全部会话。 */
  async deleteSummaryByKey(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    await this.deleteSessionsAndRebuild(context, async (): Promise<void> => {
      await ReadRecordDao.deleteSessionsByBook(context, this.localRecordDeviceId,
        bookName, bookAuthor);
    });
  }

  // ---------------------------------------------------------------- 单书禁用

  /**
   * 由 books.bookUrl 派生 Book.id，规则与 BookRepository.bookIdFromUrl 一致：
   * 按 / 取文件名、解百分号编码、去掉最后一个扩展名。
   */
  private idFromBookUrl(bookUrl: string): string {
    const separator = bookUrl.lastIndexOf('/');
    const rawName = separator >= 0 ? bookUrl.substring(separator + 1) : bookUrl;
    let fileName = rawName;
    try {
      fileName = decodeURIComponent(rawName);
    } catch (_) {
      // 不是合法百分号编码时按原样处理
    }
    const dotIndex = fileName.lastIndexOf('.');
    return dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
  }

  /**
   * 查某本书是否单独关闭了阅读记录。
   * 会话的 bookUrl 是 Book.id（文件名），books 表 bookUrl 列存完整路径，
   * 因此把精确命中行与全部禁用行一起取出，再按文件名派生规则比对。
   */
  async isBookReadRecordDisabled(context: Context, bookUrl: string): Promise<boolean> {
    if (bookUrl.length === 0) { return false; }
    try {
      const rows = await ReadRecordDao.selectDisableReadRecordRows(context, bookUrl);
      for (const row of rows) {
        if (!row.disableReadRecord) { continue; }
        // 会话的 bookUrl 是 Book.id（文件名去扩展名），books 列存完整路径，
        // 两边按同一套派生规则比对，避免前缀同名书误命中。
        if (row.bookUrl === bookUrl || this.idFromBookUrl(row.bookUrl) === bookUrl) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------- 会话

  /**
   * 开始（或继续）一本书的阅读会话。
   *
   * 与上游 ReadBook.initReadTime 一致：切换到另一本书时先把上一本提交掉；
   * 同一本书重复调用不会重置起点。
   */
  async start(context: Context, book: Book, chapterIndex: number): Promise<void> {
    if (this.activeBookId.length > 0 && this.activeBookId !== book.id) {
      await this.commit(context);
    }
    if (this.activeBookId === book.id && this.activeStartTime > 0) {
      this.activeChapterIndex = chapterIndex;
      return;
    }
    const now = Date.now();
    this.activeBookId = book.id;
    this.activeBookName = book.title;
    this.activeBookAuthor = book.author;
    this.activeStartTime = now;
    this.activeEndTime = now;
    this.activeChapterIndex = chapterIndex;
  }

  /** 续写当前会话的结束时间与所在章节。 */
  touch(chapterIndex: number): void {
    if (this.activeStartTime <= 0) { return; }
    this.activeEndTime = Date.now();
    this.activeChapterIndex = chapterIndex;
  }

  /**
   * 结束当前会话并落库。
   *
   * 不足 minimumReadDurationMs 的会话直接丢弃（上游 MIN_READ_DURATION 语义），
   * 避免快速翻页产生大量碎片记录。
   */
  async commit(context: Context): Promise<void> {
    const startTime = this.activeStartTime;
    const endTime = this.activeEndTime;
    const bookId = this.activeBookId;
    const bookName = this.activeBookName;
    const bookAuthor = this.activeBookAuthor;
    const chapterIndex = this.activeChapterIndex;
    if (startTime <= 0) { return; }
    this.activeBookId = '';
    this.activeBookName = '';
    this.activeBookAuthor = '';
    this.activeStartTime = 0;
    this.activeEndTime = 0;
    this.activeChapterIndex = 0;
    if (endTime - startTime < this.minimumReadDurationMs) { return; }
    await this.saveSession(context, {
      deviceId: '',
      bookName: bookName,
      bookAuthor: bookAuthor,
      bookUrl: bookId,
      startTime: startTime,
      endTime: endTime,
      chapterIndex: chapterIndex
    });
  }

  /** 丢弃当前会话，不落库（例如用户切走且时长不足）。 */
  discardActive(): void {
    this.activeBookId = '';
    this.activeBookName = '';
    this.activeBookAuthor = '';
    this.activeStartTime = 0;
    this.activeEndTime = 0;
    this.activeChapterIndex = 0;
  }

  /**
   * 写入一条会话，并同步更新按日明细与书籍汇总。
   *
   * 去重口径与上游 saveReadSession 一致：同一本书 + 同一副本 + 相同起止时间视为同一条。
   */
  async saveSession(context: Context, session: ReadRecordSession): Promise<boolean> {
    if (!this.isEnabled()) { return false; }
    // 单独为某本书关掉记录时只跳过这本书，其他书照常；对齐上游 saveReadSession 的判定。
    if (await this.isBookReadRecordDisabled(context, session.bookUrl)) { return false; }
    if (session.endTime <= session.startTime) { return false; }
    const normalized: ReadRecordSession = {
      deviceId: session.deviceId,
      bookName: this.normalizeIdentity(session.bookName),
      bookAuthor: this.normalizeIdentity(session.bookAuthor),
      bookUrl: session.bookUrl,
      startTime: session.startTime,
      endTime: session.endTime,
      chapterIndex: session.chapterIndex
    };
    const operation = this.saveQueue.then(async (): Promise<boolean> => {
      const sessions = await this.loadSessions(context);
      const exists = sessions.some((item: ReadRecordSession) =>
        item.bookUrl === normalized.bookUrl && item.bookName === normalized.bookName &&
        item.bookAuthor === normalized.bookAuthor && item.startTime === normalized.startTime &&
        item.endTime === normalized.endTime);
      if (exists) { return false; }
      const previous: ReadRecordSession[] = sessions;
      await ReadRecordDao.insertSession(context, normalized);
      const next: ReadRecordSession[] = previous.concat([normalized]);
      next.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
      await this.rebuildDetailsAndSummaries(context, previous, next);
      return true;
    });
    this.saveQueue = operation.then((): void => {}, (): void => {});
    return operation;
  }

  // ---------------------------------------------------------------- 重算

  /**
   * 按会话算出按日明细与书籍汇总。
   *
   * 会话是唯一权威数据源，明细与汇总都是派生结果，所以每次写入后整体重算，
   * 避免增量累加在跨午夜拆分、去重、删除等场景下产生偏差。
   * 把「算」和「写」拆开是为了让存量搬迁能直接复用同一份算法。
   */
  computeDerived(sessions: ReadRecordSession[]): ReadRecordDerived {
    const detailMap: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
    const summaryMap: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
    for (const session of sessions) {
      const segments = this.splitByDate(session);
      for (const date of segments.keys()) {
        const duration = segments.get(date) ?? 0;
        if (duration <= 0) { continue; }
        const detailKey = `${session.bookName}\u0000${session.bookAuthor}\u0000${date}`;
        const bounds = this.boundsOnDate(session, date);
        const existing = detailMap.get(detailKey);
        if (existing === undefined) {
          detailMap.set(detailKey, {
            deviceId: session.deviceId,
            bookName: session.bookName,
            bookAuthor: session.bookAuthor,
            date: date,
            readTime: duration,
            readWords: this.isStartDate(session, date) ? session.chapterIndex : 0,
            firstReadTime: bounds[0],
            lastReadTime: bounds[1]
          });
        } else {
          existing.readTime += duration;
          existing.readWords += this.isStartDate(session, date) ? session.chapterIndex : 0;
          existing.firstReadTime = this.minPositive(existing.firstReadTime, bounds[0]);
          existing.lastReadTime = Math.max(existing.lastReadTime, bounds[1]);
        }
      }
      const summaryKey = `${session.bookName}\u0000${session.bookAuthor}`;
      const summary = summaryMap.get(summaryKey);
      const duration = session.endTime - session.startTime;
      if (summary === undefined) {
        summaryMap.set(summaryKey, {
          deviceId: session.deviceId,
          bookName: session.bookName,
          bookAuthor: session.bookAuthor,
          readTime: duration,
          lastRead: session.endTime
        });
      } else {
        summary.readTime += duration;
        summary.lastRead = Math.max(summary.lastRead, session.endTime);
      }
    }
    const details: ReadRecordDetail[] = Array.from(detailMap.values());
    const summaries: ReadRecordSummary[] = Array.from(summaryMap.values());
    return { details: details, summaries: summaries };
  }

  /**
   * 按会话重算并写回明细与汇总两张派生表，同时保住「没有会话支撑的历史累计」。
   *
   * 上游不清空整表重算：`ReadRecordRepository.kt:643 updateReadRecordTotal` 与
   * `:589 rebuildDetailsAfterSessionMutation` 的口径都是
   * 「legacy = max(0, 库里旧值 - 旧会话贡献)，新值 = legacy + 新会话贡献」，
   * 所以旧版备份里只有汇总、没有会话的那些书，时长不会在重算时被抹掉。
   * previous 是变更前的会话快照，next 是变更后的快照。
   */
  private async rebuildDetailsAndSummaries(
    context: Context, previous: ReadRecordSession[], next: ReadRecordSession[]
  ): Promise<void> {
    // 一个事务内整体替换：中途失败回滚，不会留下「会话已写、派生层还是旧的」的中间态。
    try {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        await this.rewriteDerived(context, previous, next);
      });
    } catch (error) {
      throw new Error(`阅读记录重算失败：${(error as Error).message}`);
    }
  }

  /**
   * 用「变更前 / 变更后」两份会话快照重算派生层。
   *
   * 对每本书、每一天：
   *   legacy = max(0, 库里旧值 - 旧会话贡献)
   *   新值   = legacy + 新会话贡献
   * 新值归零（既无会话也无历史累计）时删行，否则写回；没有会话也没有变更的行原样保留。
   *
   * 不开事务：调用方负责（运行期路径自己开事务，搬迁路径由 RdbMigration 开）。
   */
  private async rewriteDerived(
    context: Context, previous: ReadRecordSession[], next: ReadRecordSession[]
  ): Promise<void> {
    const before = this.computeDerived(previous);
    const after = this.computeDerived(next);
    const existingSummaries: ReadRecordSummary[] = this.readSummaries(await ReadRecordDao.all(context));
    const existingDetails: ReadRecordDetail[] = this.readDetails(await ReadRecordDao.allDetail(context));

    const beforeSummary: Map<string, number> = new Map<string, number>();
    for (const item of before.summaries) {
      beforeSummary.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`, item.readTime);
    }
    const afterSummary: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
    for (const item of after.summaries) {
      afterSummary.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`, item);
    }
    const beforeDetail: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
    for (const item of before.details) {
      beforeDetail.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`, item);
    }
    const afterDetail: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
    for (const item of after.details) {
      afterDetail.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`, item);
    }

    // ---- 汇总：旧值减旧会话得 legacy，再加新会话
    const finalSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
    const summaryKeys: Set<string> = new Set<string>();
    for (const item of existingSummaries) {
      summaryKeys.add(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`);
    }
    for (const key of afterSummary.keys()) { summaryKeys.add(key); }
    for (const key of beforeSummary.keys()) { summaryKeys.add(key); }
    for (const item of existingSummaries) {
      const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`;
      const legacy = Math.max(0, item.readTime - (beforeSummary.get(key) ?? 0));
      const current = afterSummary.get(key);
      const readTime = legacy + (current === undefined ? 0 : current.readTime);
      const lastRead = Math.max(item.lastRead, current === undefined ? 0 : current.lastRead);
      if (readTime <= 0 && current === undefined) { continue; }
      finalSummaries.set(key, {
        deviceId: item.deviceId, bookName: item.bookName, bookAuthor: item.bookAuthor,
        readTime: readTime, lastRead: lastRead
      });
    }
    for (const key of afterSummary.keys()) {
      if (finalSummaries.has(key)) { continue; }
      const current = afterSummary.get(key);
      if (current === undefined) { continue; }
      // 库里还没有这本书的汇总行：legacy 为 0，直接用会话派生值。
      if (current.readTime <= 0) { continue; }
      finalSummaries.set(key, current);
    }

    // ---- 明细：同口径，按 (设备, 书名, 作者, 日期) 逐行
    const finalDetails: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
    const detailKeys: Set<string> = new Set<string>();
    for (const item of existingDetails) {
      detailKeys.add(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`);
    }
    for (const key of afterDetail.keys()) { detailKeys.add(key); }
    for (const key of beforeDetail.keys()) { detailKeys.add(key); }
    for (const item of existingDetails) {
      const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`;
      const old = beforeDetail.get(key);
      const current = afterDetail.get(key);
      const legacyTime = Math.max(0, item.readTime - (old === undefined ? 0 : old.readTime));
      const legacyWords = Math.max(0, item.readWords - (old === undefined ? 0 : old.readWords));
      const readTime = legacyTime + (current === undefined ? 0 : current.readTime);
      const readWords = legacyWords + (current === undefined ? 0 : current.readWords);
      if (readTime <= 0 && readWords <= 0) { continue; }
      finalDetails.set(key, {
        deviceId: item.deviceId, bookName: item.bookName, bookAuthor: item.bookAuthor, date: item.date,
        readTime: readTime, readWords: readWords,
        firstReadTime: current === undefined ? item.firstReadTime : this.minPositive(item.firstReadTime, current.firstReadTime),
        lastReadTime: Math.max(item.lastReadTime, current === undefined ? 0 : current.lastReadTime)
      });
    }
    for (const key of afterDetail.keys()) {
      if (finalDetails.has(key)) { continue; }
      const current = afterDetail.get(key);
      if (current === undefined) { continue; }
      if (current.readTime <= 0 && current.readWords <= 0) { continue; }
      finalDetails.set(key, current);
    }

    await ReadRecordDao.clearReadRecordDetails(context);
    for (const detail of finalDetails.values()) {
      await ReadRecordDao.insertDetail(context, detail);
    }
    await ReadRecordDao.clearReadRecords(context);
    await ReadRecordDao.insert(context, Array.from(finalSummaries.values()));
  }

  /**
   * 把一段会话按本地时区午夜切开，返回「日期 → 该日时长」。
   *
   * 对应上游 ReadRecordRepository.durationByDate（ReadRecordRepository.kt:45-58）：
   * 一条 23:50 读到次日 00:20 的会话，必须分别记到两天，否则日历热力图的当天时长会失真。
   */
  private splitByDate(session: ReadRecordSession): Map<string, number> {
    const result: Map<string, number> = new Map<string, number>();
    if (session.endTime <= session.startTime) { return result; }
    let cursor = session.startTime;
    while (cursor < session.endTime) {
      const date = this.toDateKey(cursor);
      const nextMidnight = this.nextMidnight(cursor);
      const segmentEnd = Math.min(session.endTime, nextMidnight);
      result.set(date, (result.get(date) ?? 0) + (segmentEnd - cursor));
      cursor = segmentEnd;
    }
    return result;
  }

  /** 会话落在指定日期的起止时间戳，对应上游 boundsOnDate。 */
  private boundsOnDate(session: ReadRecordSession, date: string): number[] {
    const midnight = this.midnightOf(date);
    const nextMidnight = this.nextMidnight(midnight);
    const segmentStart = Math.max(session.startTime, midnight);
    const segmentEnd = Math.min(session.endTime, nextMidnight);
    return [segmentStart, segmentEnd];
  }

  private isStartDate(session: ReadRecordSession, date: string): boolean {
    return this.toDateKey(session.startTime) === date;
  }

  /** 时间戳 → 本地时区 yyyy-MM-dd。 */
  toDateKey(timestamp: number): string {
    const date = new Date(timestamp);
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return `${date.getFullYear()}-${month}-${day}`;
  }

  /** 时间戳所在日期的次日零点（本地时区）。 */
  private nextMidnight(timestamp: number): number {
    const date = new Date(timestamp);
    return new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1).getTime();
  }

  /** yyyy-MM-dd → 该日本地零点时间戳。 */
  private midnightOf(dateKey: string): number {
    const parts = dateKey.split('-');
    const year = Number(parts[0]);
    const month = Number(parts[1]);
    const day = Number(parts[2]);
    if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day)) { return 0; }
    return new Date(year, month - 1, day).getTime();
  }

  private minPositive(left: number, right: number): number {
    if (left <= 0) { return right; }
    if (right <= 0) { return left; }
    return Math.min(left, right);
  }

  /**
   * 本地阅读记录分区的设备标识，对应上游 `Restore.kt:89 LOCAL_READ_RECORD_DEVICE_ID`。
   *
   * 上游注释：阅读器当前只使用本地记录分区。旧版备份可能保留设备 Android ID，
   * 恢复时须归一化，否则同一本书会因 deviceId 不同而显示为两条记录。
   */
  readonly localRecordDeviceId: string = '';

  /** 汇总行身份收敛：deviceId 归本地分区，书名/作者折叠空白。 */
  private canonicalSummaries(rows: ReadRecordSummary[]): ReadRecordSummary[] {
    const result: ReadRecordSummary[] = [];
    for (const item of rows) {
      result.push({
        deviceId: this.localRecordDeviceId,
        bookName: this.normalizeIdentity(item.bookName),
        bookAuthor: this.normalizeIdentity(item.bookAuthor),
        readTime: item.readTime,
        lastRead: item.lastRead
      });
    }
    return result;
  }

  /** 明细行身份收敛，口径同 canonicalSummaries。 */
  private canonicalDetails(rows: ReadRecordDetail[]): ReadRecordDetail[] {
    const result: ReadRecordDetail[] = [];
    for (const item of rows) {
      result.push({
        deviceId: this.localRecordDeviceId,
        bookName: this.normalizeIdentity(item.bookName),
        bookAuthor: this.normalizeIdentity(item.bookAuthor),
        date: item.date,
        readTime: item.readTime,
        readWords: item.readWords,
        firstReadTime: item.firstReadTime,
        lastReadTime: item.lastReadTime
      });
    }
    return result;
  }

  /** 会话行身份收敛，口径同 canonicalSummaries；bookUrl 等其余字段原样保留。 */
  private canonicalSessions(rows: ReadRecordSession[]): ReadRecordSession[] {
    const result: ReadRecordSession[] = [];
    for (const item of rows) {
      result.push({
        deviceId: this.localRecordDeviceId,
        bookName: this.normalizeIdentity(item.bookName),
        bookAuthor: this.normalizeIdentity(item.bookAuthor),
        bookUrl: item.bookUrl,
        startTime: item.startTime,
        endTime: item.endTime,
        chapterIndex: item.chapterIndex
      });
    }
    return result;
  }

  /**
   * 规范化书名/作者：折叠连续空白并去除首尾空白。
   *
   * 对应上游 ReadRecordIdentity.normalize。同一本书在不同来源下可能带非零宽空格、
   * 全半角或首尾空白差异，不收敛就会在汇总里分裂成多条记录。
   */
  normalizeIdentity(value: string): string {
    return normalizeBookIdentity(value);
  }

  // ---------------------------------------------------------------- 写

  /**
   * 整表替换会话：事务内先清空再逐行写入。
   *
   * 只有 repair / migrateLegacy 这类「重算全部会话」的维护路径用它，
   * 日常追加走 saveSession 的单行 INSERT。
   */
  private async replaceSessions(context: Context, sessions: ReadRecordSession[]): Promise<void> {
    try {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        await ReadRecordDao.clearReadRecordSessions(context);
        for (const item of sessions) {
          await ReadRecordDao.insertSession(context, item);
        }
      });
    } catch (error) {
      throw new Error(`阅读会话写入失败：${(error as Error).message}`);
    }
  }

  /**
   * 写总开关。上游 `ReadRecordRepository.kt:84-86 setReadRecordEnabled` 写的是
   * `local_ui_status` 库的 `enableReadRecord`，本地同样写那里。
   */
  private async putEnabled(context: Context, value: string): Promise<void> {
    await this.localPreferences.putBoolean(
      context, LocalPreferencesKeys.ENABLE_READ_RECORD, value === '1');
  }

  /** 读删除确认「不再提醒」长期档；读失败按未勾选处理。 */
  async loadSkipDeleteConfirm(context: Context): Promise<boolean> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const value = await store.get(this.skipDeleteConfirmKey, '0');
      return value !== '0';
    } catch (_) {
      return false;
    }
  }

  /** 写删除确认「不再提醒」长期档；动作单的「恢复删除确认」把它写回 false。 */
  async setSkipDeleteConfirm(context: Context, skip: boolean): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.skipDeleteConfirmKey, skip ? '1' : '0');
    await store.flush();
  }

  /** 读显示模式；非法值一律回落 AGGREGATE（对齐上游 valueOf().getOrDefault()）。 */
  async loadDisplayMode(context: Context): Promise<string> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const value = await store.get(this.displayModeKey, 'AGGREGATE');
      const text = value as string;
      if (text === 'AGGREGATE' || text === 'TIMELINE' || text === 'LATEST') { return text; }
      return 'AGGREGATE';
    } catch (_) {
      return 'AGGREGATE';
    }
  }

  /** 写显示模式，存枚举名字符串。 */
  async setDisplayMode(context: Context, mode: string): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      await store.put(this.displayModeKey, mode);
      await store.flush();
    } catch (_) {}
  }

  // ---------------------------------------------------------------- 合并与归属

  /**
   * 合并候选：同书名、不同作者的其他汇总行。
   * 对应上游 getMergeCandidates（ReadRecordRepository.kt:339-346）的同书名优先口径。
   */
  async loadMergeCandidates(context: Context, target: ReadRecordSummary): Promise<ReadRecordSummary[]> {
    const summaries = await this.loadSummaries(context);
    return summaries.filter((item: ReadRecordSummary) =>
      item.bookName === target.bookName && item.bookAuthor !== target.bookAuthor);
  }

  /**
   * 把 sources 的会话整体改判为 target 的（书名，作者），再按会话重算派生表。
   * 会话是唯一权威源，绝不把 readTime 直接相加（上游 mergeIndependentReadRecords 同口径）。
   */
  async mergeReadRecords(context: Context, target: ReadRecordSummary,
    sources: ReadRecordSummary[]): Promise<void> {
    if (sources.length === 0) { return; }
    await this.saveQueue;
    const sourceKeys: Set<string> = new Set<string>();
    for (const source of sources) {
      sourceKeys.add(`${source.bookName}\u0000${source.bookAuthor}`);
    }
    const sessions = await this.loadSessions(context);
    const merged: ReadRecordSession[] = sessions.map((item: ReadRecordSession) => {
      if (sourceKeys.has(`${item.bookName}\u0000${item.bookAuthor}`)) {
        return {
          deviceId: item.deviceId, bookName: target.bookName, bookAuthor: target.bookAuthor,
          bookUrl: item.bookUrl, startTime: item.startTime, endTime: item.endTime,
          chapterIndex: item.chapterIndex
        };
      }
      return item;
    });
    await this.replaceSessions(context, merged);
    await this.rebuildDetailsAndSummaries(context, sessions, merged);
  }

  /** 同书名且作者为空的旧汇总行，对应上游 getUnknownAuthorRecords。 */
  async loadUnknownAuthorRecords(context: Context, bookName: string): Promise<ReadRecordSummary[]> {
    const summaries = await this.loadSummaries(context);
    return summaries.filter((item: ReadRecordSummary) =>
      item.bookName === bookName && item.bookAuthor.length === 0);
  }

  /** 归属决定的稳定键：书名 + 空字符 + 作者，与施工图口径一致。 */
  aliasKey(bookName: string, author: string): string {
    return `${bookName}\u0000${author}`;
  }

  private async loadAliasDecisionText(context: Context): Promise<string> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const value = await store.get(this.aliasDecisionsKey, '');
      return value as string;
    } catch (_) {
      return '';
    }
  }

  /** 读某本书的归属决定：MERGE / KEEP / 空串（未决定）。 */
  async loadAliasDecision(context: Context, key: string): Promise<string> {
    const text = await this.loadAliasDecisionText(context);
    const prefix = `${key}${this.aliasDecisionSeparator}`;
    for (const line of text.split('\n')) {
      if (line.startsWith(prefix)) { return line.slice(prefix.length); }
    }
    return '';
  }

  /** 记住归属决定：先移除同 key 的旧行，再追加新行。 */
  async saveAliasDecision(context: Context, key: string, merge: boolean): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    const old = await this.loadAliasDecisionText(context);
    const prefix = `${key}${this.aliasDecisionSeparator}`;
    const kept: string[] = old.split('\n').filter((line: string) =>
      line.length > 0 && !line.startsWith(prefix));
    kept.push(`${prefix}${merge ? 'MERGE' : 'KEEP'}`);
    await store.put(this.aliasDecisionsKey, kept.join('\n'));
    await store.flush();
  }

  /** 清除全部归属决定，对应上游 ReadRecordAliasDelegate.clearDecisions。 */
  async clearAliasDecisions(context: Context): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.aliasDecisionsKey, '');
    await store.flush();
  }

  // ---------------------------------------------------------------- 维护

  /** 清空全部阅读记录（会话、明细、汇总一起清）。 */
  async clearAll(context: Context): Promise<void> {
    await this.saveQueue;
    this.discardActive();
    // 三张表一起清，放在一个事务里：上游 clearReadRecords 同样是事务内清三表
    try {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        await ReadRecordDao.clearReadRecordSessions(context);
        await ReadRecordDao.clearReadRecordDetails(context);
        await ReadRecordDao.clearReadRecords(context);
      });
    } catch (error) {
      throw new Error(`清空阅读记录失败：${(error as Error).message}`);
    }
  }

  /**
   * 删除指定书籍的全部阅读记录，对应上游 deleteReadRecord。
   *
   * 三张表按「书名 + 作者」一起删：会话是权威源，明细与汇总都从会话派生，
   * 删完不需要重算——其他书的行本来就没被碰。
   */
  async removeBook(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    await this.saveQueue;
    const name = this.normalizeIdentity(bookName);
    const author = this.normalizeIdentity(bookAuthor);
    try {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        await ReadRecordDao.deleteSessionByName(context, name, author);
        await ReadRecordDao.deleteDetailByName(context, name, author);
        await ReadRecordDao.deleteByName(context, name, author);
      });
    } catch (error) {
      throw new Error(`删除阅读记录失败：${(error as Error).message}`);
    }
  }

  /**
   * 只读扫描问题，不改数据，对应上游 scanReadRecordIssues。
   *
   * 检查三项：重复的阅读时段、书名/作者写法不规范、明细与会话不一致。
   */
  async scanIssues(context: Context): Promise<ReadRecordRepairReport> {
    const sessions = await this.loadSessions(context);
    const seen: Set<string> = new Set<string>();
    let duplicateSessionCount = 0;
    let normalizedRecordCount = 0;
    for (const session of sessions) {
      const key = `${session.bookName}\u0000${session.bookAuthor}\u0000${session.bookUrl}\u0000` +
        `${session.startTime}\u0000${session.endTime}`;
      if (seen.has(key)) {
        duplicateSessionCount += 1;
      } else {
        seen.add(key);
      }
      if (session.bookName !== this.normalizeIdentity(session.bookName) ||
        session.bookAuthor !== this.normalizeIdentity(session.bookAuthor)) {
        normalizedRecordCount += 1;
      }
    }
    const expectedSummaryTime: Map<string, number> = new Map<string, number>();
    const expectedSummaryLastRead: Map<string, number> = new Map<string, number>();
    const expectedDetailTime: Map<string, number> = new Map<string, number>();
    for (const session of sessions) {
      const summaryKey = `${session.bookName}\u0000${session.bookAuthor}`;
      expectedSummaryTime.set(summaryKey,
        (expectedSummaryTime.get(summaryKey) ?? 0) + (session.endTime - session.startTime));
      expectedSummaryLastRead.set(summaryKey,
        Math.max(expectedSummaryLastRead.get(summaryKey) ?? 0, session.endTime));
      const segments = this.splitByDate(session);
      for (const date of segments.keys()) {
        const detailKey = `${session.bookName}\u0000${session.bookAuthor}\u0000${date}`;
        expectedDetailTime.set(detailKey,
          (expectedDetailTime.get(detailKey) ?? 0) + (segments.get(date) ?? 0));
      }
    }
    const summaries = await this.loadSummaries(context);
    const actualSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
    for (const summary of summaries) {
      actualSummaries.set(`${summary.bookName}\u0000${summary.bookAuthor}`, summary);
    }
    const summaryKeys: Set<string> = new Set<string>();
    for (const key of expectedSummaryTime.keys()) { summaryKeys.add(key); }
    for (const key of actualSummaries.keys()) { summaryKeys.add(key); }
    let mergedCount = 0;
    for (const key of summaryKeys) {
      const summary = actualSummaries.get(key);
      if (summary === undefined || summary.readTime !== (expectedSummaryTime.get(key) ?? 0) ||
        summary.lastRead !== (expectedSummaryLastRead.get(key) ?? 0)) { mergedCount += 1; }
    }
    const details = await this.loadDetails(context);
    const actualDetailTime: Map<string, number> = new Map<string, number>();
    for (const detail of details) {
      actualDetailTime.set(`${detail.bookName}\u0000${detail.bookAuthor}\u0000${detail.date}`, detail.readTime);
    }
    const detailKeys: Set<string> = new Set<string>();
    for (const key of expectedDetailTime.keys()) { detailKeys.add(key); }
    for (const key of actualDetailTime.keys()) { detailKeys.add(key); }
    for (const key of detailKeys) {
      if ((actualDetailTime.get(key) ?? 0) !== (expectedDetailTime.get(key) ?? 0)) { mergedCount += 1; }
    }
    return {
      duplicateSessionCount: duplicateSessionCount,
      mergedCount: mergedCount,
      normalizedRecordCount: normalizedRecordCount,
      // 扫描阶段不合并，无异常可计
      exceptionCount: 0
    };
  }

  /**
   * 修复阅读记录，对应上游 repairReadRecordIdentities。
   *
   * 实际动作：规范化书名/作者、删除重复会话、按会话重算明细与汇总。
   * 因为明细与汇总都是派生数据，重算一步就能修掉大部分偏差。
   */
  async repair(context: Context): Promise<ReadRecordRepairReport> {
    const report = await this.scanIssues(context);
    const sessions = await this.loadSessions(context);
    const seen: Set<string> = new Set<string>();
    const normalized: ReadRecordSession[] = [];
    for (const session of sessions) {
      const item: ReadRecordSession = {
        deviceId: session.deviceId,
        bookName: this.normalizeIdentity(session.bookName),
        bookAuthor: this.normalizeIdentity(session.bookAuthor),
        bookUrl: session.bookUrl,
        startTime: session.startTime,
        endTime: session.endTime,
        chapterIndex: session.chapterIndex
      };
      const key = `${item.bookName}\u0000${item.bookAuthor}\u0000${item.bookUrl}\u0000` +
        `${item.startTime}\u0000${item.endTime}`;
      if (seen.has(key)) { continue; }
      seen.add(key);
      normalized.push(item);
    }
    normalized.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
    await this.replaceSessions(context, normalized);
    await this.rebuildDetailsAndSummaries(context, sessions, normalized);
    // 本地合并全程在单事务内整表重算，逐条失败会整体回滚，没有可计的异常条数；
    // report.exceptionCount 沿用 scanIssues 的 0（对齐上游默认 exceptionCount=0）。
    return report;
  }

  // ---------------------------------------------------------------- 备份与恢复

  /**
   * 恢复备份里的三张表：合并进现有库后按会话重算派生层。
   * 对应上游 Restore.kt:425-487 的导入口径 + ReadRecordRepository.kt:961 的重算口径。
   * 会话按完整身份跳过已有副本；汇总/明细取「现有值与导入值取较大」保证重复导入幂等；
   * 最后由会话整体重算明细与汇总，仅对没有会话支撑的历史行保留导入值。
   */
  async restoreFromBackup(
    context: Context,
    summaries: ReadRecordSummary[],
    details: ReadRecordDetail[],
    sessions: ReadRecordSession[]
  ): Promise<void> {
    // 身份先收敛到本地分区口径：上游 Restore.kt:426-478 三个导入函数逐条 copy(deviceId = LOCAL_READ_RECORD_DEVICE_ID, bookName = ..., bookAuthor = ...)。
    // 旧版备份会带 Android ID 作 deviceId，不收敛的话同一本书会因 deviceId 不同而显示成两条；书名/作者的空格写法差异同理。
    const canonicalSummaries: ReadRecordSummary[] = this.canonicalSummaries(summaries);
    const canonicalDetails: ReadRecordDetail[] = this.canonicalDetails(details);
    const canonicalSessions: ReadRecordSession[] = this.canonicalSessions(sessions);
    await this.saveQueue;
    try {
      // 读现有三张表 → 合并 → 整表写回，全程一个事务：
      // 中途失败回滚，库里不会留下「会话已换、派生层还是旧的」这种半成品。
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        // 汇总：与现有行合并，取较大时长/最后阅读时间。
        const summaryRows: ReadRecordSummary[] =
          this.readSummaries(await ReadRecordDao.all(context));
        const mergedSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
        for (const item of summaryRows) {
          mergedSummaries.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`, item);
        }
        for (const item of canonicalSummaries) {
          const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`;
          const found = mergedSummaries.get(key);
          if (found === undefined) {
            mergedSummaries.set(key, item);
          } else {
            mergedSummaries.set(key, this.mergeSummaryMax(found, item));
          }
        }

        // 明细：与现有行合并，四个统计值取较大/较小正数值。
        const detailRows: ReadRecordDetail[] =
          this.readDetails(await ReadRecordDao.allDetail(context));
        const mergedDetails: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
        for (const item of detailRows) {
          mergedDetails.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`, item);
        }
        for (const item of canonicalDetails) {
          const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`;
          const found = mergedDetails.get(key);
          if (found === undefined) {
            mergedDetails.set(key, item);
          } else {
            mergedDetails.set(key, this.mergeDetailMax(found, item));
          }
        }

        // 会话：按完整身份跳过已有副本。
        const sessionRows: ReadRecordSession[] =
          this.readSessions(await ReadRecordDao.allSession(context));
        const seen: Set<string> = new Set<string>();
        const mergedSessions: ReadRecordSession[] = [];
        for (const item of sessionRows) {
          seen.add(this.sessionIdentity(item));
          mergedSessions.push(item);
        }
        for (const item of canonicalSessions) {
          const key = this.sessionIdentity(item);
          if (seen.has(key)) { continue; }
          seen.add(key);
          mergedSessions.push(item);
        }

        // 派生层由会话重算；没有会话支撑的历史汇总/明细沿用导入值（对齐上游 reconcile）。
        // 合并口径是「取大值」而不是覆盖：会话算出来的时长可能小于库里已有的历史累计
        // （旧版备份只有汇总没有会话），覆盖会让时长缩水。上游 reconcileRestoredReadRecordTotals
        // 同样是 maxOf(record.readTime, sessions.sumOf { ... })。
        const derived = this.computeDerived(mergedSessions);
        const finalDetails: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>(mergedDetails);
        for (const item of derived.details) {
          const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`;
          const found = finalDetails.get(key);
          finalDetails.set(key, found === undefined ? item : this.mergeDetailMax(found, item));
        }
        const finalSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>(mergedSummaries);
        for (const item of derived.summaries) {
          const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`;
          const found = finalSummaries.get(key);
          finalSummaries.set(key, found === undefined ? item : this.mergeSummaryMax(found, item));
        }

        await ReadRecordDao.clearReadRecordSessions(context);
        for (const item of mergedSessions) {
          await ReadRecordDao.insertSession(context, item);
        }
        await ReadRecordDao.clearReadRecordDetails(context);
        for (const item of finalDetails.values()) {
          await ReadRecordDao.insertDetail(context, item);
        }
        await ReadRecordDao.clearReadRecords(context);
        await ReadRecordDao.insert(context, Array.from(finalSummaries.values()));
      });
    } catch (error) {
      throw new Error(`阅读记录恢复失败：${(error as Error).message}`);
    }
  }

  /** 汇总行合并：累计时长与最后阅读时间各取较大值（等价上游 maxOf(...)）。 */
  private mergeSummaryMax(existing: ReadRecordSummary, incoming: ReadRecordSummary): ReadRecordSummary {
    return {
      deviceId: existing.deviceId,
      bookName: existing.bookName,
      bookAuthor: existing.bookAuthor,
      readTime: Math.max(existing.readTime, incoming.readTime),
      lastRead: Math.max(existing.lastRead, incoming.lastRead)
    };
  }

  /** 明细行合并：时长/章节数/最后时间取较大值，首次阅读时间取较小正数值。 */
  private mergeDetailMax(existing: ReadRecordDetail, incoming: ReadRecordDetail): ReadRecordDetail {
    return {
      deviceId: existing.deviceId,
      bookName: existing.bookName,
      bookAuthor: existing.bookAuthor,
      date: existing.date,
      readTime: Math.max(existing.readTime, incoming.readTime),
      readWords: Math.max(existing.readWords, incoming.readWords),
      firstReadTime: this.minPositive(existing.firstReadTime, incoming.firstReadTime),
      lastReadTime: Math.max(existing.lastReadTime, incoming.lastReadTime)
    };
  }

  /**
   * 恢复完成后以会话为权威重建汇总与每日明细，并保留未被会话覆盖的历史时长。
   *
   * 对应上游 `Restore.kt:295-298` 在 `reconcileReadRecordAliases()` 之后调用的
   * `ReadRecordRepository.kt:961-987 reconcileRestoredReadRecordTotals`：
   * 逐本取该书全部会话，把会话时长之和与库里累计值取较大者写回汇总；
   * 逐条明细按「日期」取该日会话时长/章节数，与库里值取较大者写回，
   * 首次/最后阅读时间同样收敛。这样同一份备份重复导入不会让时长翻倍，
   * 也不会把旧版备份里只有汇总、没有会话支撑的历史时长抹掉。
   *
   * 返回被调整的行数（汇总 + 明细）。
   */
  async reconcileRestoredReadRecordTotals(context: Context): Promise<number> {
    await this.saveQueue;
    let touched: number = 0;
    try {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        const sessions: ReadRecordSession[] =
          this.readSessions(await ReadRecordDao.allSession(context));
        // 书名+作者 -> 该书的全部会话
        const sessionsByBook: Map<string, ReadRecordSession[]> = new Map<string, ReadRecordSession[]>();
        for (const session of sessions) {
          const key = `${session.bookName}\u0000${session.bookAuthor}`;
          const bucket = sessionsByBook.get(key);
          if (bucket === undefined) {
            sessionsByBook.set(key, [session]);
          } else {
            bucket.push(session);
          }
        }

        const summaries: ReadRecordSummary[] =
          this.readSummaries(await ReadRecordDao.all(context));
        for (const record of summaries) {
          const bookSessions = sessionsByBook.get(`${record.bookName}\u0000${record.bookAuthor}`);
          if (bookSessions === undefined || bookSessions.length === 0) { continue; }
          let sessionTime: number = 0;
          let sessionLast: number = 0;
          for (const session of bookSessions) {
            sessionTime += Math.max(0, session.endTime - session.startTime);
            sessionLast = Math.max(sessionLast, session.endTime);
          }
          const readTime = Math.max(record.readTime, sessionTime);
          const lastRead = Math.max(record.lastRead, sessionLast);
          if (readTime === record.readTime && lastRead === record.lastRead) { continue; }
          await ReadRecordDao.insert(context, [{
            deviceId: record.deviceId, bookName: record.bookName, bookAuthor: record.bookAuthor,
            readTime: readTime, lastRead: lastRead
          }]);
          touched += 1;
        }

        const details: ReadRecordDetail[] =
          this.readDetails(await ReadRecordDao.allDetail(context));
        for (const detail of details) {
          const bookSessions = sessionsByBook.get(`${detail.bookName}\u0000${detail.bookAuthor}`);
          if (bookSessions === undefined || bookSessions.length === 0) { continue; }
          let sessionTime: number = 0;
          let sessionWords: number = 0;
          let firstRead: number = 0;
          let lastRead: number = 0;
          for (const session of bookSessions) {
            const segments = this.splitByDate(session);
            const duration = segments.get(detail.date) ?? 0;
            if (duration <= 0) { continue; }
            sessionTime += duration;
            if (this.isStartDate(session, detail.date)) {
              sessionWords += session.chapterIndex;
            }
            const bounds = this.boundsOnDate(session, detail.date);
            firstRead = this.minPositive(firstRead, bounds[0]);
            lastRead = Math.max(lastRead, bounds[1]);
          }
          if (sessionTime <= 0 && sessionWords <= 0) { continue; }
          const readTime = Math.max(detail.readTime, sessionTime);
          const readWords = Math.max(detail.readWords, sessionWords);
          const firstReadTime = this.minPositive(detail.firstReadTime, firstRead);
          const lastReadTime = Math.max(detail.lastReadTime, lastRead);
          if (readTime === detail.readTime && readWords === detail.readWords &&
            firstReadTime === detail.firstReadTime && lastReadTime === detail.lastReadTime) {
            continue;
          }
          await ReadRecordDao.insertDetail(context, {
            deviceId: detail.deviceId, bookName: detail.bookName, bookAuthor: detail.bookAuthor,
            date: detail.date, readTime: readTime, readWords: readWords,
            firstReadTime: firstReadTime, lastReadTime: lastReadTime
          });
          touched += 1;
        }
      });
    } catch (error) {
      throw new Error(`阅读记录汇总重算失败：${(error as Error).message}`);
    }
    return touched;
  }

  /** 会话的完整身份，与上游 getSession 的七个字段一致（words = 本地 chapterIndex）。 */
  private sessionIdentity(item: ReadRecordSession): string {
    return `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000` +
      `${item.bookUrl}\u0000${item.startTime}\u0000${item.endTime}\u0000${item.chapterIndex}`;
  }

  /**
   * 恢复完成后按书名认领「作者为空」的阅读记录，对齐上游 `Restore.kt:295` + `:490-511 reconcileReadRecordAliases`。
   *
   * 上游口径：遍历作者为空的历史行，用书名去书库找同名的书，取它们的非空作者去重；
   * 恰好只有一个作者时才认领（多个作者说明无法确定归属，交回用户在记录页里手动合并）。
   * 认领动作是「把会话整体改判到 (书名, 作者)」，再按会话重算派生表 ——
   * 与 `mergeReadRecords` 同一条路径，绝不把时长直接相加。
   *
   * 返回被认领的记录条数。
   */
  async reconcileAliases(context: Context, books: Book[]): Promise<number> {
    const summaries = await this.loadSummaries(context);
    const unknown = summaries.filter((item: ReadRecordSummary) => item.bookAuthor.length === 0);
    if (unknown.length === 0) { return 0; }
    // 书名 -> 该书库里的非空作者集合。
    const authorsByName: Map<string, Set<string>> = new Map<string, Set<string>>();
    for (const book of books) {
      const author = book.author ?? '';
      if (author.length === 0) { continue; }
      const found = authorsByName.get(book.title);
      if (found === undefined) {
        authorsByName.set(book.title, new Set<string>([author]));
      } else {
        found.add(author);
      }
    }
    let claimed: number = 0;
    for (const record of unknown) {
      const authors = authorsByName.get(record.bookName);
      if (authors === undefined || authors.size !== 1) { continue; }
      const author = Array.from(authors)[0];
      if (author === undefined || author.length === 0) { continue; }
      const target: ReadRecordSummary = {
        deviceId: record.deviceId, bookName: record.bookName, bookAuthor: author,
        readTime: record.readTime, lastRead: record.lastRead
      };
      await this.mergeReadRecords(context, target, [record]);
      claimed += 1;
    }
    return claimed;
  }

  /** 备份写出用：三张表的当前内容，字段名与上游实体一致。 */
  async exportForBackup(context: Context): Promise<ReadRecordBackupSnapshot> {
    const summaries = await this.loadSummaries(context);
    const details = await this.loadDetails(context);
    const sessions = await this.loadSessions(context);
    return { summaries: summaries, details: details, sessions: sessions };
  }

  // ---------------------------------------------------------------- 迁移

  /**
   * 从旧版扁平记录（legado_read_time_records 的 v1 协议）迁移到会话层。
   *
   * 旧记录只有 id/bookId/bookName/bookAuthor/startTime/endTime/durationMs，
   * 正好能一一映射成会话（bookUrl 取 bookId，chapterIndex 未知记 0）。
   *
   * 只在搬迁阶段调用（由 RdbMigration.migrateThirdBatch 统一驱动），
   * 所以不开事务、不清老键：事务由调用方开，老键由 RdbCleanup 统一删。
   * 必须排在 migrateFromPreferences 之后执行：那条路径是整表覆盖，
   * 先跑会把这里追加进去的更老记录一起删掉。
   *
   * 返回本次新增的会话条数。
   */
  async migrateLegacyInto(context: Context): Promise<number> {
    // 当前库里已有的会话（含 migrateFromPreferences 刚写进去的），用于去重
    const sessions: ReadRecordSession[] =
      this.readSessions(await ReadRecordDao.allSession(context));
    const previous: ReadRecordSession[] = sessions.slice();
    const existing: Set<string> = new Set<string>();
    for (const item of sessions) {
      existing.add(`${item.bookUrl}\u0000${item.startTime}\u0000${item.endTime}`);
    }
    const legacy = await preferences.getPreferences(context, 'legado_read_time_records');
    const value = await legacy.get('records', 'v1\n');
    if (typeof value !== 'string' || !value.startsWith('v1\n')) { return 0; }
    const rows = value.substring(3).split('\n');
    let migrated = 0;
    for (const row of rows) {
      if (row === undefined || row.length === 0) { continue; }
      try {
        const fields = row.split('|');
        if (fields.length !== 7) { continue; }
        const startTime = Number(fields[4]);
        const endTime = Number(fields[5]);
        if (!Number.isFinite(startTime) || !Number.isFinite(endTime) || endTime <= startTime) { continue; }
        const bookId = decodeURIComponent(fields[1]);
        const key = `${bookId}\u0000${startTime}\u0000${endTime}`;
        if (existing.has(key)) { continue; }
        existing.add(key);
        const session: ReadRecordSession = {
          deviceId: '',
          bookName: this.normalizeIdentity(decodeURIComponent(fields[2])),
          bookAuthor: this.normalizeIdentity(decodeURIComponent(fields[3])),
          bookUrl: bookId,
          startTime: startTime,
          endTime: endTime,
          chapterIndex: 0
        };
        sessions.push(session);
        await ReadRecordDao.insertSession(context, session);
        migrated += 1;
      } catch (_) {
        continue;
      }
    }
    // 派生层只要会话有变化就整体重算一次，搬完三张表就是自洽的
    if (migrated > 0) {
      await this.rewriteDerived(context, previous, sessions);
    }
    return migrated;
  }

  /**
   * 把 preferences 里的会话搬进 readRecordSession 表，并重算两层派生数据。
   *
   * 只搬 `sessions_v1`：按日明细与书籍汇总都是从会话算出来的，
   * 运行期写入路径（saveSession / removeBook）也是先写会话再整体重算，
   * 搬完立即用同一份算法重算，派生层不会与老版本数据漂移。
   * `enabled` 开关按上游语义留在 preferences，不在这里处理。
   *
   * 不开事务、不写标记：事务与标记都由 RdbMigration 统一管。
   */
  async migrateFromPreferences(context: Context): Promise<void> {
    const legacy = await preferences.getPreferences(context, this.preferenceName);
    const value = await legacy.get(this.legacySessionsKey, 'v1\n');
    if (typeof value !== 'string' || !value.startsWith('v1\n')) { return; }
    const rows = value.substring(3).split('\n');
    const sessions: ReadRecordSession[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined || row.length === 0) { continue; }
      try {
        const fields = row.split('|');
        if (fields.length !== 7) { continue; }
        const startTime = Number(fields[4]);
        const endTime = Number(fields[5]);
        const chapterIndex = Number(fields[6]);
        if (!Number.isFinite(startTime) || !Number.isFinite(endTime) || endTime <= startTime) { continue; }
        sessions.push({
          deviceId: decodeURIComponent(fields[0]),
          bookName: decodeURIComponent(fields[1]),
          bookAuthor: decodeURIComponent(fields[2]),
          bookUrl: decodeURIComponent(fields[3]),
          startTime: startTime,
          endTime: endTime,
          chapterIndex: Number.isFinite(chapterIndex) ? chapterIndex : 0
        });
      } catch (_) {
        continue;
      }
    }
    // 老版本可能只是开过阅读记录、一条会话都没有，这种时候什么都不写。
    if (sessions.length === 0) { return; }
    sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => right.endTime - left.endTime);
    const previous = await this.loadSessions(context);
    await ReadRecordDao.clearReadRecordSessions(context);
    for (const session of sessions) {
      await ReadRecordDao.insertSession(context, session);
    }
    // 派生层跟着会话一起重建，搬完三张表就是自洽的；已有汇总行的历史累计仍然保住。
    await this.rewriteDerived(context, previous, sessions);
  }
}
