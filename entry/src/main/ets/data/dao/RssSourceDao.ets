/**
 * 上游 `data/dao/RssSourceDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RssSource } from '../../model/RssSource';

export class RssSourceDao {
  /**
   * 上游 `@Query("select * from rssSources where sourceUrl = :key")`
   * `fun getByKey(key: String): RssSource?`
   */
  static async getByKey(context: Context, key: string): Promise<RssSource | undefined> {
    const sql: string = 'select * from rssSources where sourceUrl = ?';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RssSourceDao.readRssSource(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from rssSources where sourceUrl in (:sourceUrls)")`
   * `fun getRssSources(vararg sourceUrls: String): List<RssSource>`
   */
  static async getRssSources(context: Context, ...sourceUrls: string[]): Promise<RssSource[]> {
    const sourceUrlsPlaceholders: string = sourceUrls.map(() => '?').join(', ');
    const sql: string = 'select * from rssSources where sourceUrl in ' + '(' + sourceUrlsPlaceholders + ')';
    const args: RdbValue[] = [...sourceUrls];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources order by customOrder")`
   * `val all: List<RssSource>`
   */
  static async all(context: Context): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(sourceUrl) from rssSources")`
   * `val size: Int`
   */
  static async size(context: Context): Promise<number> {
    const sql: string = 'select count(sourceUrl) from rssSources';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources order by customOrder")`
   * `fun flowAll(): Flow<List<RssSource>>`
   */
  static async flowAll(context: Context): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources         where sourceName like '%' || :key || '%'          or sourceUrl like '%' || :key || '%'          or sourceGroup like '%' || :key || '%'         or sourceComment like '%' || :key || '%'         order by customOrder")`
   * `fun flowSearch(key: String): Flow<List<RssSource>>`
   */
  static async flowSearch(context: Context, key: string): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources\n        where sourceName like \'%\' || ? || \'%\' \n        or sourceUrl like \'%\' || ? || \'%\' \n        or sourceGroup like \'%\' || ? || \'%\'\n        or sourceComment like \'%\' || ? || \'%\'\n        order by customOrder';
    const args: RdbValue[] = [key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources          where (sourceGroup = :key         or sourceGroup like :key || ',%'          or sourceGroup like  '%,' || :key         or sourceGroup like  '%,' || :key || ',%')         order by customOrder")`
   * `fun flowGroupSearch(key: String): Flow<List<RssSource>>`
   */
  static async flowGroupSearch(context: Context, key: string): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources \n        where (sourceGroup = ?\n        or sourceGroup like ? || \',%\' \n        or sourceGroup like  \'%,\' || ?\n        or sourceGroup like  \'%,\' || ? || \',%\')\n        order by customOrder';
    const args: RdbValue[] = [key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources where enabled = 1 order by customOrder")`
   * `fun flowEnabled(): Flow<List<RssSource>>`
   */
  static async flowEnabled(context: Context): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources where enabled = 1 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources where enabled = 0 order by customOrder")`
   * `fun flowDisabled(): Flow<List<RssSource>>`
   */
  static async flowDisabled(context: Context): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources where enabled = 0 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from rssSources where loginUrl is not null and loginUrl != ''")`
   * `fun flowLogin(): Flow<List<RssSource>>`
   */
  static async flowLogin(context: Context): Promise<RssSource[]> {
    const sql: string = 'select * from rssSources where loginUrl is not null and loginUrl != \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from rssSources where sourceGroup is null or sourceGroup = '' or sourceGroup like '%未分组%'")`
   * `fun flowNoGroup(): Flow<List<RssSource>>`
   */
  static async flowNoGroup(context: Context): Promise<RssSource[]> {
    const sql: string = 'select * from rssSources where sourceGroup is null or sourceGroup = \'\' or sourceGroup like \'%未分组%\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources          where enabled = 1          and (sourceName like '%' || :searchKey || '%'              or sourceGroup like '%' || :searchKey || '%'              or sourceUrl like '%' || :searchKey || '%'             or sourceComment like '%' || :searchKey || '%')          order by customOrder")`
   * `fun flowEnabled(searchKey: String): Flow<List<RssSource>>`
   */
  static async flowEnabledByKey(context: Context, searchKey: string): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources \n        where enabled = 1 \n        and (sourceName like \'%\' || ? || \'%\' \n            or sourceGroup like \'%\' || ? || \'%\' \n            or sourceUrl like \'%\' || ? || \'%\'\n            or sourceComment like \'%\' || ? || \'%\') \n        order by customOrder';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM rssSources          where enabled = 1 and (sourceGroup = :searchKey         or sourceGroup like :searchKey || ',%'          or sourceGroup like  '%,' || :searchKey         or sourceGroup like  '%,' || :searchKey || ',%')          order by customOrder")`
   * `fun flowEnabledByGroup(searchKey: String): Flow<List<RssSource>>`
   */
  static async flowEnabledByGroup(context: Context, searchKey: string): Promise<RssSource[]> {
    const sql: string = 'SELECT * FROM rssSources \n        where enabled = 1 and (sourceGroup = ?\n        or sourceGroup like ? || \',%\' \n        or sourceGroup like  \'%,\' || ?\n        or sourceGroup like  \'%,\' || ? || \',%\') \n        order by customOrder';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select distinct sourceGroup from rssSources where trim(sourceGroup) <> ''")`
   * `fun flowGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct sourceGroup from rssSources where trim(sourceGroup) <> \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select distinct sourceGroup from rssSources where trim(sourceGroup) <> '' and enabled = 1")`
   * `fun flowEnabledGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowEnabledGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct sourceGroup from rssSources where trim(sourceGroup) <> \'\' and enabled = 1';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select distinct sourceGroup from rssSources where trim(sourceGroup) <> ''")`
   * `val allGroupsUnProcessed: List<String>`
   */
  static async allGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct sourceGroup from rssSources where trim(sourceGroup) <> \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select min(customOrder) from rssSources")`
   * `val minOrder: Int`
   */
  static async minOrder(context: Context): Promise<number> {
    const sql: string = 'select min(customOrder) from rssSources';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select max(customOrder) from rssSources")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'select max(customOrder) from rssSources';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("delete from rssSources where sourceUrl = :sourceUrl")`
   * `fun delete(sourceUrl: String)`
   */
  static async deleteByUrl(context: Context, sourceUrl: string): Promise<void> {
    const sql: string = 'delete from rssSources where sourceUrl = ?';
    const args: RdbValue[] = [sourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from rssSources where sourceGroup like 'legado'")`
   * `fun deleteDefault()`
   */
  static async deleteDefault(context: Context): Promise<void> {
    const sql: string = 'delete from rssSources where sourceGroup like \'legado\'';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("select * from rssSources where sourceGroup is null or sourceGroup = ''")`
   * `val noGroup: List<RssSource>`
   */
  static async noGroup(context: Context): Promise<RssSource[]> {
    const sql: string = 'select * from rssSources where sourceGroup is null or sourceGroup = \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from rssSources where sourceGroup like '%' || :group || '%'")`
   * `fun getByGroup(group: String): List<RssSource>`
   */
  static async getByGroup(context: Context, group: string): Promise<RssSource[]> {
    const sql: string = 'select * from rssSources where sourceGroup like \'%\' || ? || \'%\'';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RssSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssSourceDao.readRssSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select exists(select 1 from rssSources where sourceUrl = :key)")`
   * `fun has(key: String): Boolean`
   */
  static async has(context: Context, key: string): Promise<boolean> {
    const sql: string = 'select exists(select 1 from rssSources where sourceUrl = ?)';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return false;
      }
      return RdbCodec.boolean(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("update rssSources set enabled = :enable where sourceUrl = :sourceUrl")`
   * `fun enable(sourceUrl: String, enable: Boolean)`
   */
  static async enable(context: Context, sourceUrl: string, enable: boolean): Promise<void> {
    const sql: string = 'update rssSources set enabled = ? where sourceUrl = ?';
    const args: RdbValue[] = [enable, sourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE rssSources SET redirectPolicy = :redirectPolicy WHERE sourceUrl = :sourceUrl")`
   * `suspend fun updateRedirectPolicy(sourceUrl: String, redirectPolicy: String)`
   */
  static async updateRedirectPolicy(context: Context, sourceUrl: string, redirectPolicy: string): Promise<void> {
    const sql: string = 'UPDATE rssSources SET redirectPolicy = ? WHERE sourceUrl = ?';
    const args: RdbValue[] = [redirectPolicy, sourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rssSource: RssSource)`
   */
  static async insert(context: Context, rssSource: RssSource[]): Promise<void> {
    const sql: string = 'insert or replace into `rssSources` (`sourceUrl`, `sourceName`, `sourceIcon`, `sourceGroup`, `sourceComment`, `enabled`, `variableComment`, `jsLib`, `enabledCookieJar`, `concurrentRate`, `header`, `loginUrl`, `loginUi`, `loginCheckJs`, `coverDecodeJs`, `sortUrl`, `singleUrl`, `articleStyle`, `ruleArticles`, `ruleNextPage`, `ruleTitle`, `rulePubDate`, `ruleDescription`, `ruleImage`, `ruleLink`, `ruleContent`, `contentWhitelist`, `contentBlacklist`, `shouldOverrideUrlLoading`, `style`, `enableJs`, `loadWithBaseUrl`, `injectJs`, `preloadJs`, `startHtml`, `startStyle`, `startJs`, `showWebLog`, `lastUpdateTime`, `customOrder`, `type`, `preload`, `cacheFirst`, `searchUrl`, `redirectPolicy`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rssSource) {
        const args: RdbValue[] = [
          row.sourceUrl,
          row.sourceName,
          row.sourceIcon,
          row.sourceGroup ?? null,
          row.sourceComment ?? null,
          row.enabled,
          row.variableComment ?? null,
          row.jsLib ?? null,
          row.enabledCookieJar ?? null,
          row.concurrentRate ?? null,
          row.header ?? null,
          row.loginUrl ?? null,
          row.loginUi ?? null,
          row.loginCheckJs ?? null,
          row.coverDecodeJs ?? null,
          row.sortUrl ?? null,
          row.singleUrl,
          row.articleStyle,
          row.ruleArticles ?? null,
          row.ruleNextPage ?? null,
          row.ruleTitle ?? null,
          row.rulePubDate ?? null,
          row.ruleDescription ?? null,
          row.ruleImage ?? null,
          row.ruleLink ?? null,
          row.ruleContent ?? null,
          row.contentWhitelist ?? null,
          row.contentBlacklist ?? null,
          row.shouldOverrideUrlLoading ?? null,
          row.style ?? null,
          row.enableJs,
          row.loadWithBaseUrl,
          row.injectJs ?? null,
          row.preloadJs ?? null,
          row.startHtml ?? null,
          row.startStyle ?? null,
          row.startJs ?? null,
          row.showWebLog,
          row.lastUpdateTime,
          row.customOrder,
          row.type,
          row.preload,
          row.cacheFirst,
          row.searchUrl ?? null,
          row.redirectPolicy,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg rssSource: RssSource)`
   */
  static async update(context: Context, rssSource: RssSource[]): Promise<void> {
    const sql: string = 'update `rssSources` set `sourceName` = ?, `sourceIcon` = ?, `sourceGroup` = ?, `sourceComment` = ?, `enabled` = ?, `variableComment` = ?, `jsLib` = ?, `enabledCookieJar` = ?, `concurrentRate` = ?, `header` = ?, `loginUrl` = ?, `loginUi` = ?, `loginCheckJs` = ?, `coverDecodeJs` = ?, `sortUrl` = ?, `singleUrl` = ?, `articleStyle` = ?, `ruleArticles` = ?, `ruleNextPage` = ?, `ruleTitle` = ?, `rulePubDate` = ?, `ruleDescription` = ?, `ruleImage` = ?, `ruleLink` = ?, `ruleContent` = ?, `contentWhitelist` = ?, `contentBlacklist` = ?, `shouldOverrideUrlLoading` = ?, `style` = ?, `enableJs` = ?, `loadWithBaseUrl` = ?, `injectJs` = ?, `preloadJs` = ?, `startHtml` = ?, `startStyle` = ?, `startJs` = ?, `showWebLog` = ?, `lastUpdateTime` = ?, `customOrder` = ?, `type` = ?, `preload` = ?, `cacheFirst` = ?, `searchUrl` = ?, `redirectPolicy` = ? where `sourceUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rssSource) {
        const args: RdbValue[] = [
          row.sourceName,
          row.sourceIcon,
          row.sourceGroup ?? null,
          row.sourceComment ?? null,
          row.enabled,
          row.variableComment ?? null,
          row.jsLib ?? null,
          row.enabledCookieJar ?? null,
          row.concurrentRate ?? null,
          row.header ?? null,
          row.loginUrl ?? null,
          row.loginUi ?? null,
          row.loginCheckJs ?? null,
          row.coverDecodeJs ?? null,
          row.sortUrl ?? null,
          row.singleUrl,
          row.articleStyle,
          row.ruleArticles ?? null,
          row.ruleNextPage ?? null,
          row.ruleTitle ?? null,
          row.rulePubDate ?? null,
          row.ruleDescription ?? null,
          row.ruleImage ?? null,
          row.ruleLink ?? null,
          row.ruleContent ?? null,
          row.contentWhitelist ?? null,
          row.contentBlacklist ?? null,
          row.shouldOverrideUrlLoading ?? null,
          row.style ?? null,
          row.enableJs,
          row.loadWithBaseUrl,
          row.injectJs ?? null,
          row.preloadJs ?? null,
          row.startHtml ?? null,
          row.startStyle ?? null,
          row.startJs ?? null,
          row.showWebLog,
          row.lastUpdateTime,
          row.customOrder,
          row.type,
          row.preload,
          row.cacheFirst,
          row.searchUrl ?? null,
          row.redirectPolicy,
          row.sourceUrl,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg rssSource: RssSource)`
   */
  static async delete(context: Context, rssSource: RssSource[]): Promise<void> {
    const sql: string = 'delete from `rssSources` where `sourceUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rssSource) {
        const args: RdbValue[] = [row.sourceUrl];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `RssSourceDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `rssSources`';
    await RdbQuery.execute(context, sql);
  }


  /**
   * 上游 `RssSourceDao.kt:134-144` `private fun dealGroups(list: List<String>): List<String>`：
   * 每项按 `[,;，；]` 拆开、trim、丢空，去重后按中文排序。
   */
  private static dealGroups(list: (string | undefined)[]): string[] {
    const groups: Set<string> = new Set<string>();
    for (const raw of list) {
      if (raw === undefined) {
        continue;
      }
      for (const piece of raw.split(RssSourceDao.SPLIT_GROUP_PATTERN)) {
        const trimmed: string = piece.trim();
        if (trimmed.length > 0) {
          groups.add(trimmed);
        }
      }
    }
    const out: string[] = Array.from(groups);
    out.sort((left: string, right: string) => left.localeCompare(right, 'zh-Hans-CN'));
    return out;
  }

  /** 上游 `AppPattern.kt:39` `val splitGroupRegex = Regex("[,;，；]")`（含全角逗号/分号）。 */
  private static readonly SPLIT_GROUP_PATTERN: RegExp = /[,;，；]/;

  /** 上游 `RssSourceDao.kt:146` `fun allGroups(): List<String> = dealGroups(allGroupsUnProcessed)`。 */
  static async allGroups(context: Context): Promise<string[]> {
    return RssSourceDao.dealGroups(await RssSourceDao.allGroupsUnProcessed(context));
  }

  /** 上游 `RssSourceDao.kt:148-152` `fun flowGroups(): Flow<List<String>>`（`map { dealGroups(it) }`）。 */
  static async flowGroups(context: Context): Promise<string[]> {
    return RssSourceDao.dealGroups(await RssSourceDao.flowGroupsUnProcessed(context));
  }

  /** 上游 `RssSourceDao.kt:154-158` `fun flowEnabledGroups(): Flow<List<String>>`。 */
  static async flowEnabledGroups(context: Context): Promise<string[]> {
    return RssSourceDao.dealGroups(await RssSourceDao.flowEnabledGroupsUnProcessed(context));
  }

  private static readRssSource(resultSet: relationalStore.ResultSet): RssSource {
    return {
      sourceUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sourceUrl')),
      sourceName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sourceName')),
      sourceIcon: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sourceIcon')),
      sourceGroup: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sourceGroup')),
      sourceComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sourceComment')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      variableComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variableComment')),
      jsLib: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'jsLib')),
      enabledCookieJar: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) === undefined ? null : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) !== 0,
      concurrentRate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'concurrentRate')),
      header: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'header')),
      loginUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUrl')),
      loginUi: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUi')),
      loginCheckJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginCheckJs')),
      coverDecodeJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverDecodeJs')),
      sortUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sortUrl')),
      singleUrl: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'singleUrl')),
      articleStyle: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'articleStyle')),
      ruleArticles: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleArticles')),
      ruleNextPage: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleNextPage')),
      ruleTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleTitle')),
      rulePubDate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'rulePubDate')),
      ruleDescription: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleDescription')),
      ruleImage: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleImage')),
      ruleLink: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleLink')),
      ruleContent: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleContent')),
      contentWhitelist: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'contentWhitelist')),
      contentBlacklist: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'contentBlacklist')),
      shouldOverrideUrlLoading: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'shouldOverrideUrlLoading')),
      style: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'style')),
      enableJs: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enableJs')),
      loadWithBaseUrl: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'loadWithBaseUrl')),
      injectJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'injectJs')),
      preloadJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'preloadJs')),
      startHtml: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'startHtml')),
      startStyle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'startStyle')),
      startJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'startJs')),
      showWebLog: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'showWebLog')),
      lastUpdateTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUpdateTime')),
      customOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'customOrder')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      preload: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'preload')),
      cacheFirst: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'cacheFirst')),
      searchUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'searchUrl')),
      redirectPolicy: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'redirectPolicy')),
    };
  }
}
