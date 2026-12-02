import { preferences } from '@kit.ArkData';
import { BookContentProcess, CONTENT_PROCESS_STATUS_DELETED, toContentProcessDisplayItem } from '../model/BookContentProcess';
import { BookContentProcessDao } from './dao/BookContentProcessDao';

/**
 * 正文处理记录本地存取；列名与 Android 数据实体保持同名。
 *
 * 存储：book_content_processes 表（对齐上游 BookContentProcess 实体）。
 * load() 把整表读进 cachedRecords，getForChapter() 保持同步（读缓存），
 * 写操作单行落库后同步更新缓存。preferences 只作为搬迁来源。
 */
export class BookContentProcessRepository {
  private static readonly preferenceName: string = 'legado_book_content_processes';
  private static readonly preferenceKey: string = 'records_v1';
  private static cachedRecords: BookContentProcess[] = [];
  private static loadTask: Promise<void> | undefined = undefined;

  static getAll(): BookContentProcess[] {
    return BookContentProcessRepository.cachedRecords.map((item: BookContentProcess): BookContentProcess =>
      BookContentProcessRepository.copyRecord(item));
  }

  /**
   * 从 DB 读全表进缓存；幂等，同一轮启动只读一次。
   * DB 读失败时缓存留空并记日志，不再回退 preferences 老键
   * （老数据已由 RdbCleanup 清掉，回退只会读到空）。
   */
  static async load(context: Context): Promise<void> {
    if (BookContentProcessRepository.loadTask !== undefined) {
      await BookContentProcessRepository.loadTask;
      return;
    }
    BookContentProcessRepository.loadTask = BookContentProcessRepository.loadFromDb(context);
    await BookContentProcessRepository.loadTask;
  }

  private static async loadFromDb(context: Context): Promise<void> {
    try {
      BookContentProcessRepository.cachedRecords = await BookContentProcessDao.all(context);
    } catch (error) {
      console.error(`正文处理记录读取失败：${error instanceof Error ? error.message : String(error)}`);
      BookContentProcessRepository.cachedRecords = [];
    }
  }

  private static async loadFromPreferences(context: Context): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, BookContentProcessRepository.preferenceName);
      const value = await store.get(BookContentProcessRepository.preferenceKey, '[]');
      if (typeof value !== 'string') {
        BookContentProcessRepository.cachedRecords = [];
      } else {
        const parsed: BookContentProcess[] = JSON.parse(value);
        BookContentProcessRepository.cachedRecords = parsed
          .filter((item: BookContentProcess) => BookContentProcessRepository.isValid(item))
          .sort((left: BookContentProcess, right: BookContentProcess) =>
            left.sortOrder - right.sortOrder || left.createdAt - right.createdAt);
      }
    } catch (_) {
      BookContentProcessRepository.cachedRecords = [];
    }
  }

  /**
   * 把 preferences 老数据搬进 DB，由 RdbMigration 在事务里调用。
   * 不开事务、不写标记：事务与标记都由 RdbMigration 统一管。
   */
  static async migrateFromPreferences(context: Context): Promise<void> {
    await BookContentProcessRepository.loadFromPreferences(context);
    const legacy = BookContentProcessRepository.cachedRecords;
    if (legacy.length === 0) { return; }
    await BookContentProcessDao.deleteAll(context);
    for (let index = 0; index < legacy.length; index++) {
      const item = legacy[index];
      if (item === undefined) { continue; }
      await BookContentProcessDao.upsert(context, item);
    }
  }

  static async waitUntilLoaded(): Promise<void> {
    if (BookContentProcessRepository.loadTask !== undefined) {
      await BookContentProcessRepository.loadTask;
    }
  }

  /**
   * 取某本书某章可渲染的处理记录（同步，读缓存）。
   *
   * 过滤条件照抄上游 BookContentProcessDao：bookUrl 相等、
   * chapterIndex 为 null（全书生效）或等于目标章节、且未被软删除。
   * 缓存尚未 load() 时返回空数组（上游同样是空结果集，不额外告警）。
   */
  static getForChapter(bookUrl: string, chapterIndex: number): BookContentProcess[] {
    const matched: BookContentProcess[] = [];
    BookContentProcessRepository.cachedRecords.forEach((item: BookContentProcess) => {
      if (item.bookUrl !== bookUrl) { return; }
      const sameChapter = item.chapterIndex === null || item.chapterIndex === undefined ||
        item.chapterIndex === chapterIndex;
      if (!sameChapter) { return; }
      if (item.status === CONTENT_PROCESS_STATUS_DELETED) { return; }
      if (toContentProcessDisplayItem(item) === undefined) { return; }
      matched.push(BookContentProcessRepository.copyRecord(item));
    });
    return BookContentProcessRepository.sortRecords(matched);
  }

  /**
   * 写入一条记录（同 id 覆盖）。
   * 失败态：写库失败直接抛错，缓存不更新，调用方拿到的仍是旧数据。
   */
  static async upsert(context: Context, process: BookContentProcess): Promise<void> {
    if (!BookContentProcessRepository.isValid(process)) {
      throw new Error('正文处理记录无效');
    }
    await BookContentProcessDao.upsert(context, process);
    const next: BookContentProcess[] = BookContentProcessRepository.cachedRecords
      .filter((item: BookContentProcess) => item.id !== process.id)
      .map((item: BookContentProcess): BookContentProcess => BookContentProcessRepository.copyRecord(item));
    next.push(BookContentProcessRepository.copyRecord(process));
    BookContentProcessRepository.cachedRecords = BookContentProcessRepository.sortRecords(next);
  }

  /** 启用/停用单条记录，只改 enabled 与 updatedAt 两列。 */
  static async setEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    const updatedAt = Date.now();
    await BookContentProcessDao.setEnabled(context, id, enabled, updatedAt);
    BookContentProcessRepository.cachedRecords = BookContentProcessRepository.sortRecords(
      BookContentProcessRepository.cachedRecords.map((item: BookContentProcess): BookContentProcess => item.id === id
        ? BookContentProcessRepository.copyWithEnabled(item, enabled, updatedAt)
        : BookContentProcessRepository.copyRecord(item)));
  }

  /** 软删除单条记录（status 置 3），与上游 markDeleted 一致，不物理删行。 */
  static async markDeleted(context: Context, id: string): Promise<void> {
    const updatedAt = Date.now();
    await BookContentProcessDao.markDeleted(context, id, updatedAt);
    BookContentProcessRepository.cachedRecords = BookContentProcessRepository.sortRecords(
      BookContentProcessRepository.cachedRecords.map((item: BookContentProcess): BookContentProcess => item.id === id
        ? BookContentProcessRepository.copyWithStatus(item, CONTENT_PROCESS_STATUS_DELETED, updatedAt)
        : BookContentProcessRepository.copyRecord(item)));
  }

  private static sortRecords(records: BookContentProcess[]): BookContentProcess[] {
    return records.sort((left: BookContentProcess, right: BookContentProcess) =>
      left.sortOrder - right.sortOrder || left.createdAt - right.createdAt);
  }

  private static isValid(item: BookContentProcess): boolean {
    return typeof item.id === 'string' && item.id.length > 0 &&
      typeof item.bookUrl === 'string' && typeof item.kind === 'string' &&
      typeof item.stage === 'string' && typeof item.target === 'string' &&
      typeof item.anchorJson === 'string' && typeof item.actionJson === 'string' &&
      typeof item.enabled === 'boolean' && typeof item.sortOrder === 'number' &&
      typeof item.status === 'number' && typeof item.createdAt === 'number' &&
      typeof item.updatedAt === 'number';
  }

  private static copyRecord(item: BookContentProcess): BookContentProcess {
    return {
      id: item.id,
      bookUrl: item.bookUrl,
      chapterIndex: item.chapterIndex,
      kind: item.kind,
      stage: item.stage,
      target: item.target,
      anchorJson: item.anchorJson,
      actionJson: item.actionJson,
      styleJson: item.styleJson,
      source: item.source,
      aiArtifactId: item.aiArtifactId,
      sourceContentHash: item.sourceContentHash,
      enabled: item.enabled,
      sortOrder: item.sortOrder,
      status: item.status,
      schemaVersion: item.schemaVersion,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt
    };
  }

  private static copyWithEnabled(item: BookContentProcess, enabled: boolean, updatedAt: number): BookContentProcess {
    return {
      id: item.id, bookUrl: item.bookUrl, chapterIndex: item.chapterIndex, kind: item.kind, stage: item.stage,
      target: item.target, anchorJson: item.anchorJson, actionJson: item.actionJson, styleJson: item.styleJson,
      source: item.source, aiArtifactId: item.aiArtifactId, sourceContentHash: item.sourceContentHash,
      enabled: enabled, sortOrder: item.sortOrder, status: item.status, schemaVersion: item.schemaVersion,
      createdAt: item.createdAt, updatedAt: updatedAt
    };
  }

  private static copyWithStatus(item: BookContentProcess, status: number, updatedAt: number): BookContentProcess {
    return {
      id: item.id, bookUrl: item.bookUrl, chapterIndex: item.chapterIndex, kind: item.kind, stage: item.stage,
      target: item.target, anchorJson: item.anchorJson, actionJson: item.actionJson, styleJson: item.styleJson,
      source: item.source, aiArtifactId: item.aiArtifactId, sourceContentHash: item.sourceContentHash,
      enabled: item.enabled, sortOrder: item.sortOrder, status: status, schemaVersion: item.schemaVersion,
      createdAt: item.createdAt, updatedAt: updatedAt
    };
  }

}
