import { Context } from '@kit.AbilityKit';
import { BookSource } from '../model/BookSource';
import { RdbQuery } from './RdbQuery';
import { BookSourceCodec } from './codec/BookSourceCodec';
import { BookSourceDao } from './dao/BookSourceDao';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface BookSourceImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * 导入保留项（P6，对齐上游导入对话框的三个开关）。
 * 为真时同 URL 的已有条目保留本地对应值，否则用导入文件里的值覆盖。
 */
export interface BookSourceImportKeep {
  keepName?: boolean;
  keepGroup?: boolean;
  keepEnabled?: boolean;
}

/**
 * 书源仓储，对齐上游 `book_sources` 表（Room 实体 BookSource.kt，33 列）。
 *
 * 批1 结构对齐：本地此前把整条书源折成一列 `sourceJson`，其余是派生列。上游是 33 列逐列存储，
 * 六个 rule 字段由 TypeConverter 各存一段 JSON 文本。现在列结构与上游一致，
 * `sourceJson` 不再存在——JSON 只在「导入/导出/备份」的边界上出现，由 BookSourceCodec 负责转换。
 *
 * 读写范式沿用本工程既有约定：全静态类、整表缓存（load 一次、getAll 同步读）、
 * saveQueue 串行化写、事务包住整表重写。
 */
export class BookSourceRepository {
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedRules: BookSource[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<BookSource[]> {
    let rules: BookSource[] = [];
    try {
      rules = await BookSourceDao.all(context);
    } catch (error) {
      console.error(`书源读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    BookSourceRepository.cachedRules = BookSourceRepository.copyRules(rules);
    return BookSourceRepository.copyRules(BookSourceRepository.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): BookSource[] {
    return BookSourceRepository.copyRules(BookSourceRepository.cachedRules);
  }

  /**
   * 只更新一条书源的 `customOrder`，对应上游 `BookSourceDao.upOrder(bookSource)`：
   * 上游 SQL 是 `update book_sources set customOrder = :customOrder where bookSourceUrl = :bookSourceUrl`，
   * 只动目标这一行，其余源的顺序原封不动。发现页「置顶」用它，不能整表重排。
   */
  static async updateOrder(context: Context, bookSourceUrl: string, customOrder: number): Promise<void> {
    const operation = BookSourceRepository.saveQueue.then(async (): Promise<void> => {
      await BookSourceDao.upOrder(context, bookSourceUrl, customOrder);
      for (let index = 0; index < BookSourceRepository.cachedRules.length; index++) {
        const rule = BookSourceRepository.cachedRules[index];
        if (rule !== undefined && rule.bookSourceUrl === bookSourceUrl) {
          rule.customOrder = customOrder;
        }
      }
    });
    BookSourceRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 禁用一条书源，对应上游 `ChangeSourceSearchUseCase.kt:368-373 disableSource`：
   * `source.enabled = false` 后 `bookSourceDao.update(source)`。换源面板的「禁用」用它，
   * 与「删除」不同 —— 源还在，只是不再参与搜索。
   */
  static async disableOne(context: Context, bookSourceUrl: string): Promise<void> {
    const operation = BookSourceRepository.saveQueue.then(async (): Promise<void> => {
      await BookSourceDao.enable(context, bookSourceUrl, false);
      for (let index = 0; index < BookSourceRepository.cachedRules.length; index++) {
        const rule = BookSourceRepository.cachedRules[index];
        if (rule !== undefined && rule.bookSourceUrl === bookSourceUrl) {
          rule.enabled = false;
        }
      }
    });
    BookSourceRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 删除一条书源，对应上游 `SourceHelp.deleteBookSource(key)` 的第一步
   * （`bookSourceDao.delete(key)`）；源级变量的清理由调用方一并处理。
   */
  static async deleteOne(context: Context, bookSourceUrl: string): Promise<void> {
    const operation = BookSourceRepository.saveQueue.then(async (): Promise<void> => {
      await BookSourceDao.deleteByKey(context, bookSourceUrl);
      BookSourceRepository.cachedRules = BookSourceRepository.cachedRules.filter(
        (rule: BookSource) => rule.bookSourceUrl !== bookSourceUrl);
    });
    BookSourceRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 当前最小 `customOrder`，对应上游 `BookSourceDao.minOrder`
   * （`select min(customOrder) from book_sources`）。
   *
   * 必须查库而不是读缓存：置顶要拿「此刻」的最小值，缓存可能落后于别处写入，
   * 落后一步就会算出与现有行相同的顺序值。
   */
  static async minOrder(context: Context): Promise<number> {
    return await BookSourceDao.minOrder(context);
  }

  /**
   * 导出为与上游同形的 JSON 数组。
   *
   * 上游备份/导出走 GSON 序列化整个实体，rule 字段是**嵌套对象**而不是字符串；
   * 因此这里用 BookSourceCodec.stringify 逐条还原成上游形状，再拼成数组。
   * 输出用 2 空格缩进、逗号后换行，与 GSON 的 prettyPrinting 一致。
   */
  static exportRules(rules: BookSource[]): string {
    if (rules.length === 0) { return '[]'; }
    const parts: string[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) { continue; }
      if (rule.bookSourceUrl.length === 0) { continue; }
      parts.push(BookSourceCodec.stringify(rule));
    }
    if (parts.length === 0) { return '[]'; }
    return `[\n${parts.join(',\n')}\n]`;
  }

  /**
   * 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。
   * keep 为真时保留本地已有条目的对应字段（P6 导入对话框三开关），默认全部覆盖。
   */
  static async importRules(context: Context, incoming: BookSource[], keep?: BookSourceImportKeep): Promise<BookSourceImportOutcome> {
    const next: BookSource[] = BookSourceRepository.copyRules(BookSourceRepository.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: BookSource) => {
      if (!BookSourceRepository.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: BookSource) => item.bookSourceUrl === rule.bookSourceUrl);
      if (existingIndex >= 0) {
        const existing = next[existingIndex];
        const merged = BookSourceRepository.applyKeep(rule, existing, keep);
        next[existingIndex] = merged;
        updated += 1;
      } else {
        next.push(rule);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await BookSourceRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /**
   * 把本地已有值写回导入条目（对齐上游导入对话框保留项）。
   * 现在每个字段都是真列，保留就是逐字段覆盖，不需要再回写 JSON。
   */
  private static applyKeep(incoming: BookSource, existing: BookSource, keep?: BookSourceImportKeep): BookSource {
    if (keep === undefined) { return incoming; }
    const result: BookSource = BookSourceRepository.copyRule(incoming);
    if (keep.keepName === true) {
      result.bookSourceName = existing.bookSourceName;
    }
    if (keep.keepGroup === true) {
      result.bookSourceGroup = existing.bookSourceGroup;
    }
    if (keep.keepEnabled === true) {
      // 上游「保留启用状态」同时含 enabledExplore（`ImportBookSourceDialog` 的 keepEnabled 分支）。
      result.enabled = existing.enabled;
      result.enabledExplore = existing.enabledExplore;
    }
    return result;
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, rules: BookSource[]): Promise<BookSource[]> {
    const operation = BookSourceRepository.saveQueue.then(async (): Promise<BookSource[]> => {
      try {
        await RdbQuery.inTransaction(context, async () => {
          await BookSourceDao.deleteAll(context);
          await BookSourceDao.insert(context, rules);
        });
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`书源写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      BookSourceRepository.cachedRules = BookSourceRepository.copyRules(rules);
      return BookSourceRepository.copyRules(rules);
    });
    BookSourceRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 逐字段复制；接口是纯数据结构，展开复制可避免缓存与调用方共享引用。 */
  private static copyRule(rule: BookSource): BookSource {
    return {
      bookSourceUrl: rule.bookSourceUrl,
      bookSourceName: rule.bookSourceName,
      bookSourceGroup: rule.bookSourceGroup,
      bookSourceType: rule.bookSourceType,
      bookUrlPattern: rule.bookUrlPattern,
      customOrder: rule.customOrder,
      enabled: rule.enabled,
      enabledExplore: rule.enabledExplore,
      jsLib: rule.jsLib,
      enabledCookieJar: rule.enabledCookieJar,
      concurrentRate: rule.concurrentRate,
      header: rule.header,
      loginUrl: rule.loginUrl,
      loginUi: rule.loginUi,
      loginCheckJs: rule.loginCheckJs,
      coverDecodeJs: rule.coverDecodeJs,
      bookSourceComment: rule.bookSourceComment,
      variableComment: rule.variableComment,
      lastUpdateTime: rule.lastUpdateTime,
      respondTime: rule.respondTime,
      weight: rule.weight,
      exploreUrl: rule.exploreUrl,
      exploreScreen: rule.exploreScreen,
      ruleExplore: rule.ruleExplore,
      searchUrl: rule.searchUrl,
      ruleSearch: rule.ruleSearch,
      ruleBookInfo: rule.ruleBookInfo,
      ruleToc: rule.ruleToc,
      ruleContent: rule.ruleContent,
      ruleReview: rule.ruleReview,
      eventListener: rule.eventListener,
      customButton: rule.customButton,
      homepageModules: rule.homepageModules
    };
  }

  private static copyRules(rules: BookSource[]): BookSource[] {
    return rules.map((rule: BookSource) => BookSourceRepository.copyRule(rule));
  }

  private static isRule(value: BookSource): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.bookSourceUrl === 'string' && value.bookSourceUrl.length > 0;
  }
}
