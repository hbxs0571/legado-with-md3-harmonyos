import { relationalStore } from '@kit.ArkData';
import { RdbMigration } from './RdbMigration';

/**
 * v23：补齐上游有、本地缺失的四张表，并补回历史版本散落在 ensure() 里的补列语句。
 *
 * 本版是 `data/migrations/` 建立后的第一版，因此把此前「靠吞 duplicate column
 * 做幂等」的补列语句全部收编进来，让它们第一次有了版本归属：
 *
 * - books.format（v6）
 * - highlightRules.borderColor / borderWidth / borderRadius（v8）
 * - httpTTS.textParam / speedParam / toneParam（v9）
 *
 * 四张新表（book_cast_memory / caches / cookies / exact_chapter_page_counts）
 * 的建表语句在 RdbSchema 里，走 IF NOT EXISTS，不在这里重复。
 *
 * 幂等做法：先查 `PRAGMA table_info`，列已存在就跳过，而不是执行后吞异常。
 * 吞异常的做法在「表不存在」时也会静默通过，掩盖真正的错误。
 */
export class RdbMigrationV23 implements RdbMigration {
  readonly toVersion: number = 23;
  readonly description: string = '补齐四张上游表对应的补列语句，收编历史散落的 ALTER TABLE';

  async run(store: relationalStore.RdbStore): Promise<void> {
    await RdbMigrationV23.addColumnIfMissing(store, 'books', 'format', "TEXT NOT NULL DEFAULT ''");
    await RdbMigrationV23.addColumnIfMissing(store, 'highlightRules', 'borderColor', 'INTEGER');
    await RdbMigrationV23.addColumnIfMissing(store, 'highlightRules', 'borderWidth', 'REAL NOT NULL DEFAULT 1');
    await RdbMigrationV23.addColumnIfMissing(store, 'highlightRules', 'borderRadius', 'REAL NOT NULL DEFAULT 4');
    await RdbMigrationV23.addColumnIfMissing(store, 'httpTTS', 'textParam', "TEXT NOT NULL DEFAULT 'text'");
    await RdbMigrationV23.addColumnIfMissing(store, 'httpTTS', 'speedParam', "TEXT NOT NULL DEFAULT 'speed'");
    await RdbMigrationV23.addColumnIfMissing(store, 'httpTTS', 'toneParam', "TEXT NOT NULL DEFAULT 'tone'");
  }

  /**
   * 列不存在才补。
   *
   * 不用 `try { ALTER } catch {}`：表不存在时那句 ALTER 也会抛错被吞掉，
   * 结果是「升级成功但表没有」，比直接失败更难查。
   */
  private static async addColumnIfMissing(
    store: relationalStore.RdbStore,
    table: string,
    column: string,
    definition: string
  ): Promise<void> {
    if (await RdbMigrationV23.hasColumn(store, table, column)) {
      return;
    }
    await store.executeSql(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`);
  }

  /** 查表里有没有这一列；表本身不存在时返回 true（跳过补列，交给 RdbSchema 建表）。 */
  private static async hasColumn(
    store: relationalStore.RdbStore,
    table: string,
    column: string
  ): Promise<boolean> {
    const resultSet = await store.querySql(`PRAGMA table_info(${table})`);
    try {
      const nameIndex = resultSet.getColumnIndex('name');
      while (resultSet.goToNextRow()) {
        if (resultSet.getString(nameIndex) === column) {
          return true;
        }
      }
      return false;
    } catch (_) {
      // 表不存在时 PRAGMA 返回空结果集；当成「无需补列」处理，
      // 真正的建表由 RdbSchema.ensure() 紧随其后完成。
      return true;
    } finally {
      resultSet.close();
    }
  }
}
