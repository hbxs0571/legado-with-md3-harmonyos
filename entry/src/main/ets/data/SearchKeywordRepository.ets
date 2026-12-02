import { SearchKeyword } from '../model/SearchKeyword';
import { SearchKeywordDao } from './dao/SearchKeywordDao';
import { RdbQuery } from './RdbQuery';

/**
 * 书源搜索关键词仓储，逐条对齐上游 `data/dao/SearchKeywordDao.kt` 与 `data/entities/SearchKeyword.kt`。
 *
 * 与 `ReaderSearchHistoryRepository` 不是同一张表：那边是「本书内搜索」的记录（search_content_history，
 * 带 bookName/bookAuthor），这里是搜索框的全局关键词（search_keywords，主键就是 word 本身）。
 * 备份 zip 里的 searchHistory.json 收的是这张表，上游 Backup.kt:180-181 写的也是 searchKeywordDao.all。
 *
 * 写操作串行化；SQL 全部在 `SearchKeywordDao` 里，本仓储只做串行化与备份 JSON 的编解码。
 */
export class SearchKeywordRepository {
  private static saveQueue: Promise<void> = Promise.resolve();

  /** 全表读取，按最近使用时间倒序（对齐上游 flowByTime）。 */
  static async loadAll(context: Context): Promise<SearchKeyword[]> {
    try {
      return await SearchKeywordDao.flowByTime(context);
    } catch (error) {
      console.error(`搜索关键词读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /** 按使用次数倒序读取（对齐上游 flowByUsage）。 */
  static async loadByUsage(context: Context): Promise<SearchKeyword[]> {
    try {
      return await SearchKeywordDao.flowByUsage(context);
    } catch (error) {
      console.error(`搜索关键词读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /** 按关键字模糊查（对齐上游 flowSearch 的 `word like '%'||:key||'%'`，同样按 usage 倒序）。 */
  static async search(context: Context, key: string): Promise<SearchKeyword[]> {
    const needle = key.trim();
    if (needle.length === 0) {
      return SearchKeywordRepository.loadAll(context);
    }
    try {
      return await SearchKeywordDao.flowSearch(context, needle);
    } catch (error) {
      console.error(`搜索关键词查询失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /**
   * 记录一次搜索：已存在则 usage+1 并刷新 lastUseTime，否则插入 usage=1。
   * 逐字对齐上游 `data/repository/SearchRepository.kt:76-93` 的 saveSearchKeyword。
   */
  static async saveKeyword(context: Context, keyword: string): Promise<void> {
    const word = keyword.trim();
    if (word.length === 0) {
      return;
    }
    const operation = SearchKeywordRepository.saveQueue.then(async (): Promise<void> => {
      const existing = await SearchKeywordDao.get(context, word);
      const next: SearchKeyword = existing === undefined
        ? { word: word, usage: 1, lastUseTime: Date.now() }
        : { word: word, usage: existing.usage + 1, lastUseTime: Date.now() };
      await SearchKeywordDao.insert(context, [next]);
    });
    SearchKeywordRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 删除单个关键词（对齐上游 deleteSearchKeyword）。 */
  static async deleteKeyword(context: Context, keyword: string): Promise<void> {
    const operation = SearchKeywordRepository.saveQueue.then(async (): Promise<void> => {
      await SearchKeywordDao.delete(context, [{ word: keyword, usage: 0, lastUseTime: 0 }]);
    });
    SearchKeywordRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 清空全部关键词（对齐上游 clearSearchKeywords 的 deleteAll）。 */
  static async clearAll(context: Context): Promise<void> {
    const operation = SearchKeywordRepository.saveQueue.then(async (): Promise<void> => {
      await SearchKeywordDao.deleteAll(context);
    });
    SearchKeywordRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 恢复备份时批量写入。上游 Restore.kt:213-220 用 `insert(onConflict = REPLACE)`
   * 并逐条吞掉 `SQLiteConstraintException`，这里等价处理：整批包一个外层事务，
   * 单条走 DAO 的嵌套写（内层 SAVEPOINT），失败只回滚该条，不影响其余关键词。
   */
  static async importKeywords(context: Context, incoming: SearchKeyword[]): Promise<number> {
    const valid = incoming.filter((item: SearchKeyword) => item.word.trim().length > 0);
    if (valid.length === 0) {
      return 0;
    }
    const operation = SearchKeywordRepository.saveQueue.then(async (): Promise<number> => {
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        for (let index = 0; index < valid.length; index++) {
          const item = valid[index];
          if (item === undefined) { continue; }
          try {
            await SearchKeywordDao.insert(context, [item]);
          } catch (error) {
            console.error(`搜索关键词写入跳过 ${item.word}：${error instanceof Error ? error.message : String(error)}`);
          }
        }
      });
      return valid.length;
    });
    SearchKeywordRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 导出为上游同形的 JSON 数组，供备份写 searchHistory.json。 */
  static exportKeywords(keywords: SearchKeyword[]): string {
    if (keywords.length === 0) {
      return '[]';
    }
    const parts: string[] = keywords.map((item: SearchKeyword) => JSON.stringify(item));
    return `[\n${parts.join(',\n')}\n]`;
  }

  /** 解析备份里的 searchHistory.json；字段缺失按上游默认值补。 */
  static parseKeywords(text: string): SearchKeyword[] {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return [];
    }
    let parsed: Object;
    try {
      parsed = JSON.parse(trimmed) as Object;
    } catch (error) {
      console.error(`搜索关键词解析失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
    if (!Array.isArray(parsed)) {
      return [];
    }
    const records: Object[] = parsed as Object[];
    const keywords: SearchKeyword[] = [];
    for (let index = 0; index < records.length; index++) {
      const record = records[index];
      if (record === null || record === undefined || typeof record !== 'object') {
        continue;
      }
      const row = record as Record<string, Object>;
      const wordValue = row['word'];
      const word = typeof wordValue === 'string' ? wordValue : '';
      if (word.trim().length === 0) {
        continue;
      }
      const usageValue = row['usage'];
      const usage = typeof usageValue === 'number' && Number.isFinite(usageValue) ? usageValue : 1;
      const timeValue = row['lastUseTime'];
      const lastUseTime = typeof timeValue === 'number' && Number.isFinite(timeValue) ? timeValue : Date.now();
      keywords.push({ word: word, usage: usage, lastUseTime: lastUseTime });
    }
    return keywords;
  }
}
