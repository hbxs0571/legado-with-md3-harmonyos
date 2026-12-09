/**
 * 上游 `data/dao/BookSourceDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookSourcePart } from '../entities/BookSourcePart';
import { BookSource } from '../../model/BookSource';

export class BookSourceDao {
  /**
   * 上游 `@Query("select * from book_sources_part order by customOrder asc")`
   * `fun flowAll(): Flow<List<BookSourcePart>>`
   */
  static async flowAll(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select bp.*         from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl          where b.bookSourceName like '%' || :searchKey || '%'         or b.bookSourceGroup like '%' || :searchKey || '%'         or b.bookSourceUrl like '%' || :searchKey || '%'         or b.bookSourceComment like '%' || :searchKey || '%'          order by b.customOrder asc")`
   * `fun flowSearch(searchKey: String): Flow<List<BookSourcePart>>`
   */
  static async flowSearch(context: Context, searchKey: string): Promise<BookSourcePart[]> {
    const sql: string = 'select bp.*\n        from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl \n        where b.bookSourceName like \'%\' || ? || \'%\'\n        or b.bookSourceGroup like \'%\' || ? || \'%\'\n        or b.bookSourceUrl like \'%\' || ? || \'%\'\n        or b.bookSourceComment like \'%\' || ? || \'%\' \n        order by b.customOrder asc';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources          where bookSourceName like '%' || :searchKey || '%'         or bookSourceGroup like '%' || :searchKey || '%'         or bookSourceUrl like '%' || :searchKey || '%'         or bookSourceComment like '%' || :searchKey || '%'          order by customOrder asc")`
   * `fun search(searchKey: String): List<BookSource>`
   */
  static async search(context: Context, searchKey: string): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where bookSourceName like \'%\' || ? || \'%\'\n        or bookSourceGroup like \'%\' || ? || \'%\'\n        or bookSourceUrl like \'%\' || ? || \'%\'\n        or bookSourceComment like \'%\' || ? || \'%\' \n        order by customOrder asc';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select bp.*         from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl          where b.enabled = 1          and (b.bookSourceName like '%' || :searchKey || '%'          or b.bookSourceGroup like '%' || :searchKey || '%'          or b.bookSourceUrl like '%' || :searchKey || '%'           or b.bookSourceComment like '%' || :searchKey || '%')         order by b.customOrder asc")`
   * `fun flowSearchEnabled(searchKey: String): Flow<List<BookSourcePart>>`
   */
  static async flowSearchEnabled(context: Context, searchKey: string): Promise<BookSourcePart[]> {
    const sql: string = 'select bp.*\n        from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl \n        where b.enabled = 1 \n        and (b.bookSourceName like \'%\' || ? || \'%\' \n        or b.bookSourceGroup like \'%\' || ? || \'%\' \n        or b.bookSourceUrl like \'%\' || ? || \'%\'  \n        or b.bookSourceComment like \'%\' || ? || \'%\')\n        order by b.customOrder asc';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where bookSourceGroup = :searchKey         or bookSourceGroup like :searchKey || ',%'          or bookSourceGroup like  '%,' || :searchKey         or bookSourceGroup like  '%,' || :searchKey || ',%'          order by customOrder asc")`
   * `fun flowGroupSearch(searchKey: String): Flow<List<BookSourcePart>>`
   */
  static async flowGroupSearch(context: Context, searchKey: string): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where bookSourceGroup = ?\n        or bookSourceGroup like ? || \',%\' \n        or bookSourceGroup like  \'%,\' || ?\n        or bookSourceGroup like  \'%,\' || ? || \',%\' \n        order by customOrder asc';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources          where bookSourceGroup = :searchKey         or bookSourceGroup like :searchKey || ',%'          or bookSourceGroup like  '%,' || :searchKey         or bookSourceGroup like  '%,' || :searchKey || ',%'          order by customOrder asc")`
   * `fun groupSearch(searchKey: String): List<BookSource>`
   */
  static async groupSearch(context: Context, searchKey: string): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where bookSourceGroup = ?\n        or bookSourceGroup like ? || \',%\' \n        or bookSourceGroup like  \'%,\' || ?\n        or bookSourceGroup like  \'%,\' || ? || \',%\' \n        order by customOrder asc';
    const args: RdbValue[] = [searchKey, searchKey, searchKey, searchKey];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where enabled = 1 order by customOrder asc")`
   * `fun flowEnabled(): Flow<List<BookSourcePart>>`
   */
  static async flowEnabled(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where enabled = 1 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where enabled = 0 order by customOrder asc")`
   * `fun flowDisabled(): Flow<List<BookSourcePart>>`
   */
  static async flowDisabled(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where enabled = 0 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources         where enabled = 1 and enabledExplore = 1 and homepageModules is not null         order by customOrder asc")`
   * `fun flowHomepageModules(): Flow<List<BookSource>>`
   */
  static async flowHomepageModules(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources\n        where enabled = 1 and enabledExplore = 1 and homepageModules is not null\n        order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources         where enabled = 1 and enabledExplore = 1         order by customOrder asc")`
   * `fun flowExploreSources(): Flow<List<BookSource>>`
   */
  static async flowExploreSources(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources\n        where enabled = 1 and enabledExplore = 1\n        order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part         where enabled = 1 and enabledExplore = 1         order by customOrder asc")`
   * `fun flowExploreSourceParts(): Flow<List<BookSourcePart>>`
   */
  static async flowExploreSourceParts(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part\n        where enabled = 1 and enabledExplore = 1\n        order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part         where enabledExplore = 1 and hasExploreUrl = 1 order by customOrder asc")`
   * `fun flowExplore(): Flow<List<BookSourcePart>>`
   */
  static async flowExplore(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part\n        where enabledExplore = 1 and hasExploreUrl = 1 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where hasLoginUrl = 1 order by customOrder asc")`
   * `fun flowLogin(): Flow<List<BookSourcePart>>`
   */
  static async flowLogin(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where hasLoginUrl = 1 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where bookSourceGroup is null or bookSourceGroup = '' or bookSourceGroup like '%未分组%'         order by customOrder asc")`
   * `fun flowNoGroup(): Flow<List<BookSourcePart>>`
   */
  static async flowNoGroup(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where bookSourceGroup is null or bookSourceGroup = \'\' or bookSourceGroup like \'%未分组%\'\n        order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where enabledExplore = 1 order by customOrder asc")`
   * `fun flowEnabledExplore(): Flow<List<BookSourcePart>>`
   */
  static async flowEnabledExplore(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where enabledExplore = 1 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where enabledExplore = 0 order by customOrder asc")`
   * `fun flowDisabledExplore(): Flow<List<BookSourcePart>>`
   */
  static async flowDisabledExplore(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where enabledExplore = 0 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where enabledExplore = 1          and hasExploreUrl = 1          and (bookSourceGroup like '%' || :key || '%'              or bookSourceName like '%' || :key || '%')          order by customOrder asc")`
   * `fun flowExplore(key: String): Flow<List<BookSourcePart>>`
   */
  static async flowExploreByKey(context: Context, key: string): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where enabledExplore = 1 \n        and hasExploreUrl = 1 \n        and (bookSourceGroup like \'%\' || ? || \'%\' \n            or bookSourceName like \'%\' || ? || \'%\') \n        order by customOrder asc';
    const args: RdbValue[] = [key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where enabledExplore = 1          and hasExploreUrl = 1          and (bookSourceGroup = :key             or bookSourceGroup like :key || ',%'              or bookSourceGroup like  '%,' || :key             or bookSourceGroup like  '%,' || :key || ',%')          order by customOrder asc")`
   * `fun flowGroupExplore(key: String): Flow<List<BookSourcePart>>`
   */
  static async flowGroupExplore(context: Context, key: string): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where enabledExplore = 1 \n        and hasExploreUrl = 1 \n        and (bookSourceGroup = ?\n            or bookSourceGroup like ? || \',%\' \n            or bookSourceGroup like  \'%,\' || ?\n            or bookSourceGroup like  \'%,\' || ? || \',%\') \n        order by customOrder asc';
    const args: RdbValue[] = [key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select distinct bookSourceGroup from book_sources where trim(bookSourceGroup) <> ''")`
   * `fun flowGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct bookSourceGroup from book_sources where trim(bookSourceGroup) <> \'\'';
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
   * 上游 `@Query("select distinct bookSourceGroup from book_sources          where enabled = 1 and trim(bookSourceGroup) <> ''")`
   * `fun flowEnabledGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowEnabledGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct bookSourceGroup from book_sources \n        where enabled = 1 and trim(bookSourceGroup) <> \'\'';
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
   * 上游 `@Query("select distinct bookSourceGroup from book_sources          where enabledExplore = 1          and trim(exploreUrl) <> ''          and trim(bookSourceGroup) <> ''         order by customOrder")`
   * `fun flowExploreGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowExploreGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct bookSourceGroup from book_sources \n        where enabledExplore = 1 \n        and trim(exploreUrl) <> \'\' \n        and trim(bookSourceGroup) <> \'\'\n        order by customOrder';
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
   * 上游 `@Query("select * from book_sources          where bookSourceGroup like '%' || :group || '%' order by customOrder asc")`
   * `fun getByGroup(group: String): List<BookSource>`
   */
  static async getByGroup(context: Context, group: string): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where bookSourceGroup like \'%\' || ? || \'%\' order by customOrder asc';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources          where enabled = 1          and (bookSourceGroup = :group             or bookSourceGroup like :group || ',%'              or bookSourceGroup like  '%,' || :group             or bookSourceGroup like  '%,' || :group || ',%')         order by customOrder asc")`
   * `fun getEnabledByGroup(group: String): List<BookSource>`
   */
  static async getEnabledByGroup(context: Context, group: string): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where enabled = 1 \n        and (bookSourceGroup = ?\n            or bookSourceGroup like ? || \',%\' \n            or bookSourceGroup like  \'%,\' || ?\n            or bookSourceGroup like  \'%,\' || ? || \',%\')\n        order by customOrder asc';
    const args: RdbValue[] = [group, group, group, group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where enabled = 1          and (bookSourceGroup = :group             or bookSourceGroup like :group || ',%'              or bookSourceGroup like  '%,' || :group             or bookSourceGroup like  '%,' || :group || ',%')         order by customOrder asc")`
   * `fun getEnabledPartByGroup(group: String): List<BookSourcePart>`
   */
  static async getEnabledPartByGroup(context: Context, group: string): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where enabled = 1 \n        and (bookSourceGroup = ?\n            or bookSourceGroup like ? || \',%\' \n            or bookSourceGroup like  \'%,\' || ?\n            or bookSourceGroup like  \'%,\' || ? || \',%\')\n        order by customOrder asc';
    const args: RdbValue[] = [group, group, group, group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part          where bookSourceGroup = :group         or bookSourceGroup like :group || ',%'          or bookSourceGroup like  '%,' || :group         or bookSourceGroup like  '%,' || :group || ',%'         order by customOrder asc")`
   * `fun getPartByGroup(group: String): List<BookSourcePart>`
   */
  static async getPartByGroup(context: Context, group: string): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part \n        where bookSourceGroup = ?\n        or bookSourceGroup like ? || \',%\' \n        or bookSourceGroup like  \'%,\' || ?\n        or bookSourceGroup like  \'%,\' || ? || \',%\'\n        order by customOrder asc';
    const args: RdbValue[] = [group, group, group, group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources          where bookUrlPattern != 'NONE' and bookSourceType = :type order by customOrder asc")`
   * `fun getEnabledByType(type: Int): List<BookSource>`
   */
  static async getEnabledByType(context: Context, type: number): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where bookUrlPattern != \'NONE\' and bookSourceType = ? order by customOrder asc';
    const args: RdbValue[] = [type];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where enabled = 1 and bookSourceUrl = :baseUrl")`
   * `fun getBookSourceAddBook(baseUrl: String): BookSource?`
   */
  static async getBookSourceAddBook(context: Context, baseUrl: string): Promise<BookSource | undefined> {
    const sql: string = 'select * from book_sources where enabled = 1 and bookSourceUrl = ?';
    const args: RdbValue[] = [baseUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookSourceDao.readBookSource(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select bp.*          from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl         where b.enabled = 1          and trim(b.bookUrlPattern) <> ''          and trim(b.bookUrlPattern) <> 'NONE'          order by b.customOrder")`
   * `val hasBookUrlPattern: List<BookSourcePart>`
   */
  static async hasBookUrlPattern(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select bp.* \n        from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl\n        where b.enabled = 1 \n        and trim(b.bookUrlPattern) <> \'\' \n        and trim(b.bookUrlPattern) <> \'NONE\' \n        order by b.customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where bookSourceGroup is null or bookSourceGroup = ''")`
   * `val noGroup: List<BookSource>`
   */
  static async noGroup(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where bookSourceGroup is null or bookSourceGroup = \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources order by customOrder asc")`
   * `val all: List<BookSource>`
   */
  static async all(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part order by customOrder asc")`
   * `val allPart: List<BookSourcePart>`
   */
  static async allPart(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where enabled = 1 order by customOrder")`
   * `val allEnabled: List<BookSource>`
   */
  static async allEnabled(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where enabled = 1 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources_part where enabled = 1 order by customOrder asc")`
   * `val allEnabledPart: List<BookSourcePart>`
   */
  static async allEnabledPart(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select * from book_sources_part where enabled = 1 order by customOrder asc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where enabled = 0 order by customOrder")`
   * `val allDisabled: List<BookSource>`
   */
  static async allDisabled(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where enabled = 0 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources          where bookSourceGroup is null or bookSourceGroup = '' or bookSourceGroup like '%未分组%'")`
   * `val allNoGroup: List<BookSource>`
   */
  static async allNoGroup(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources \n        where bookSourceGroup is null or bookSourceGroup = \'\' or bookSourceGroup like \'%未分组%\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where enabledExplore = 1 order by customOrder")`
   * `val allEnabledExplore: List<BookSource>`
   */
  static async allEnabledExplore(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where enabledExplore = 1 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where enabledExplore = 0 order by customOrder")`
   * `val allDisabledExplore: List<BookSource>`
   */
  static async allDisabledExplore(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where enabledExplore = 0 order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_sources where loginUrl is not null and loginUrl != ''")`
   * `val allLogin: List<BookSource>`
   */
  static async allLogin(context: Context): Promise<BookSource[]> {
    const sql: string = 'select * from book_sources where loginUrl is not null and loginUrl != \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select bp.*         from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl          where b.enabled = 1 and b.bookSourceType = 0 order by b.customOrder")`
   * `val allTextEnabledPart: List<BookSourcePart>`
   */
  static async allTextEnabledPart(context: Context): Promise<BookSourcePart[]> {
    const sql: string = 'select bp.*\n        from book_sources b join book_sources_part bp on b.bookSourceUrl = bp.bookSourceUrl \n        where b.enabled = 1 and b.bookSourceType = 0 order by b.customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSourcePart[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookSourceDao.readBookSourcePart(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select distinct bookSourceGroup from book_sources          where trim(bookSourceGroup) <> ''")`
   * `val allGroupsUnProcessed: List<String>`
   */
  static async allGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct bookSourceGroup from book_sources \n        where trim(bookSourceGroup) <> \'\'';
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
   * 上游 `@Query("select distinct bookSourceGroup from book_sources          where enabled = 1 and trim(bookSourceGroup) <> ''")`
   * `val allEnabledGroupsUnProcessed: List<String>`
   */
  static async allEnabledGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct bookSourceGroup from book_sources \n        where enabled = 1 and trim(bookSourceGroup) <> \'\'';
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
   * 上游 `@Query("select * from book_sources where bookSourceUrl = :key")`
   * `fun getBookSource(key: String): BookSource?`
   */
  static async getBookSource(context: Context, key: string): Promise<BookSource | undefined> {
    const sql: string = 'select * from book_sources where bookSourceUrl = ?';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookSourceDao.readBookSource(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from book_sources_part where bookSourceUrl = :key")`
   * `fun getBookSourcePart(key: String): BookSourcePart?`
   */
  static async getBookSourcePart(context: Context, key: string): Promise<BookSourcePart | undefined> {
    const sql: string = 'select * from book_sources_part where bookSourceUrl = ?';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookSourceDao.readBookSourcePart(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select count(*) from book_sources")`
   * `fun allCount(): Int`
   */
  static async allCount(context: Context): Promise<number> {
    const sql: string = 'select count(*) from book_sources';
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
   * 上游 `@Query("SELECT EXISTS(select 1 from book_sources where bookSourceUrl = :key)")`
   * `fun has(key: String): Boolean`
   */
  static async has(context: Context, key: string): Promise<boolean> {
    const sql: string = 'SELECT EXISTS(select 1 from book_sources where bookSourceUrl = ?)';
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
   * 上游 `@Query("delete from book_sources where bookSourceUrl = :key")`
   * `fun delete(key: String)`
   */
  static async deleteByKey(context: Context, key: string): Promise<void> {
    const sql: string = 'delete from book_sources where bookSourceUrl = ?';
    const args: RdbValue[] = [key];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("select min(customOrder) from book_sources")`
   * `val minOrder: Int`
   */
  static async minOrder(context: Context): Promise<number> {
    const sql: string = 'select min(customOrder) from book_sources';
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
   * 上游 `@Query("select max(customOrder) from book_sources")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'select max(customOrder) from book_sources';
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
   * 上游 `@Query("select exists (select 1          from book_sources group by customOrder having count(customOrder) > 1)")`
   * `val hasDuplicateOrder: Boolean`
   */
  static async hasDuplicateOrder(context: Context): Promise<boolean> {
    const sql: string = 'select exists (select 1 \n        from book_sources group by customOrder having count(customOrder) > 1)';
    const resultSet = await RdbQuery.query(context, sql);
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
   * 上游 `@Query("update book_sources set enabled = :enable where bookSourceUrl = :bookSourceUrl")`
   * `fun enable(bookSourceUrl: String, enable: Boolean)`
   */
  static async enable(context: Context, bookSourceUrl: string, enable: boolean): Promise<void> {
    const sql: string = 'update book_sources set enabled = ? where bookSourceUrl = ?';
    const args: RdbValue[] = [enable, bookSourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update book_sources set enabledExplore = :enable where bookSourceUrl = :bookSourceUrl")`
   * `fun enableExplore(bookSourceUrl: String, enable: Boolean)`
   */
  static async enableExplore(context: Context, bookSourceUrl: string, enable: boolean): Promise<void> {
    const sql: string = 'update book_sources set enabledExplore = ? where bookSourceUrl = ?';
    const args: RdbValue[] = [enable, bookSourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update book_sources          set customOrder = :customOrder where bookSourceUrl = :bookSourceUrl")`
   * `fun upOrder(bookSourceUrl: String, customOrder: Int)`
   */
  static async upOrder(context: Context, bookSourceUrl: string, customOrder: number): Promise<void> {
    const sql: string = 'update book_sources \n        set customOrder = ? where bookSourceUrl = ?';
    const args: RdbValue[] = [customOrder, bookSourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update book_sources          set bookSourceGroup = :bookSourceGroup where bookSourceUrl = :bookSourceUrl")`
   * `fun upGroup(bookSourceUrl: String, bookSourceGroup: String)`
   */
  static async upGroup(context: Context, bookSourceUrl: string, bookSourceGroup: string): Promise<void> {
    const sql: string = 'update book_sources \n        set bookSourceGroup = ? where bookSourceUrl = ?';
    const args: RdbValue[] = [bookSourceGroup, bookSourceUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg bookSource: BookSource)`
   */
  static async insert(context: Context, bookSource: BookSource[]): Promise<void> {
    const sql: string = 'insert or replace into `book_sources` (`bookSourceUrl`, `bookSourceName`, `bookSourceGroup`, `bookSourceType`, `bookUrlPattern`, `customOrder`, `enabled`, `enabledExplore`, `jsLib`, `enabledCookieJar`, `concurrentRate`, `header`, `loginUrl`, `loginUi`, `loginCheckJs`, `coverDecodeJs`, `bookSourceComment`, `variableComment`, `lastUpdateTime`, `respondTime`, `weight`, `exploreUrl`, `exploreScreen`, `ruleExplore`, `searchUrl`, `ruleSearch`, `ruleBookInfo`, `ruleToc`, `ruleContent`, `ruleReview`, `eventListener`, `customButton`, `homepageModules`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookSource) {
        const args: RdbValue[] = [
          row.bookSourceUrl,
          row.bookSourceName,
          row.bookSourceGroup ?? null,
          row.bookSourceType,
          row.bookUrlPattern ?? null,
          row.customOrder,
          row.enabled,
          row.enabledExplore,
          row.jsLib ?? null,
          row.enabledCookieJar ?? null,
          row.concurrentRate ?? null,
          row.header ?? null,
          row.loginUrl ?? null,
          row.loginUi ?? null,
          row.loginCheckJs ?? null,
          row.coverDecodeJs ?? null,
          row.bookSourceComment ?? null,
          row.variableComment ?? null,
          row.lastUpdateTime,
          row.respondTime,
          row.weight,
          row.exploreUrl ?? null,
          row.exploreScreen ?? null,
          row.ruleExplore ?? null,
          row.searchUrl ?? null,
          row.ruleSearch ?? null,
          row.ruleBookInfo ?? null,
          row.ruleToc ?? null,
          row.ruleContent ?? null,
          row.ruleReview ?? null,
          row.eventListener,
          row.customButton,
          row.homepageModules ?? null,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg bookSource: BookSource)`
   */
  static async update(context: Context, bookSource: BookSource[]): Promise<void> {
    const sql: string = 'update `book_sources` set `bookSourceName` = ?, `bookSourceGroup` = ?, `bookSourceType` = ?, `bookUrlPattern` = ?, `customOrder` = ?, `enabled` = ?, `enabledExplore` = ?, `jsLib` = ?, `enabledCookieJar` = ?, `concurrentRate` = ?, `header` = ?, `loginUrl` = ?, `loginUi` = ?, `loginCheckJs` = ?, `coverDecodeJs` = ?, `bookSourceComment` = ?, `variableComment` = ?, `lastUpdateTime` = ?, `respondTime` = ?, `weight` = ?, `exploreUrl` = ?, `exploreScreen` = ?, `ruleExplore` = ?, `searchUrl` = ?, `ruleSearch` = ?, `ruleBookInfo` = ?, `ruleToc` = ?, `ruleContent` = ?, `ruleReview` = ?, `eventListener` = ?, `customButton` = ?, `homepageModules` = ? where `bookSourceUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookSource) {
        const args: RdbValue[] = [
          row.bookSourceName,
          row.bookSourceGroup ?? null,
          row.bookSourceType,
          row.bookUrlPattern ?? null,
          row.customOrder,
          row.enabled,
          row.enabledExplore,
          row.jsLib ?? null,
          row.enabledCookieJar ?? null,
          row.concurrentRate ?? null,
          row.header ?? null,
          row.loginUrl ?? null,
          row.loginUi ?? null,
          row.loginCheckJs ?? null,
          row.coverDecodeJs ?? null,
          row.bookSourceComment ?? null,
          row.variableComment ?? null,
          row.lastUpdateTime,
          row.respondTime,
          row.weight,
          row.exploreUrl ?? null,
          row.exploreScreen ?? null,
          row.ruleExplore ?? null,
          row.searchUrl ?? null,
          row.ruleSearch ?? null,
          row.ruleBookInfo ?? null,
          row.ruleToc ?? null,
          row.ruleContent ?? null,
          row.ruleReview ?? null,
          row.eventListener,
          row.customButton,
          row.homepageModules ?? null,
          row.bookSourceUrl,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg bookSource: BookSource)`
   */
  static async delete(context: Context, bookSource: BookSource[]): Promise<void> {
    const sql: string = 'delete from `book_sources` where `bookSourceUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookSource) {
        const args: RdbValue[] = [row.bookSourceUrl];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `BookSourceDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `book_sources`';
    await RdbQuery.execute(context, sql);
  }


  /**
   * 上游 `BookSourceDao.kt:386-396` `private fun dealGroups(list: List<String>): List<String>`：
   * 每项按 `[,;，；]` 拆开、trim、丢空，去重后按中文排序。
   */
  private static dealGroups(list: (string | undefined)[]): string[] {
    const groups: Set<string> = new Set<string>();
    for (const raw of list) {
      if (raw === undefined) {
        continue;
      }
      for (const piece of raw.split(BookSourceDao.SPLIT_GROUP_PATTERN)) {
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

  /** 上游 `BookSourceDao.kt:398` `fun allGroups(): List<String> = dealGroups(allGroupsUnProcessed)`。 */
  static async allGroups(context: Context): Promise<string[]> {
    return BookSourceDao.dealGroups(await BookSourceDao.allGroupsUnProcessed(context));
  }

  /** 上游 `BookSourceDao.kt:400` `fun allEnabledGroups(): List<String> = dealGroups(allEnabledGroupsUnProcessed)`。 */
  static async allEnabledGroups(context: Context): Promise<string[]> {
    return BookSourceDao.dealGroups(await BookSourceDao.allEnabledGroupsUnProcessed(context));
  }

  /** 上游 `BookSourceDao.kt:402-406` `fun flowGroups(): Flow<List<String>>`（`map { dealGroups(it) }`）。 */
  static async flowGroups(context: Context): Promise<string[]> {
    return BookSourceDao.dealGroups(await BookSourceDao.flowGroupsUnProcessed(context));
  }

  /** 上游 `BookSourceDao.kt:408-412` `fun flowExploreGroups(): Flow<List<String>>`。 */
  static async flowExploreGroups(context: Context): Promise<string[]> {
    return BookSourceDao.dealGroups(await BookSourceDao.flowExploreGroupsUnProcessed(context));
  }

  /** 上游 `BookSourceDao.kt:414-418` `fun flowEnabledGroups(): Flow<List<String>>`。 */
  static async flowEnabledGroups(context: Context): Promise<string[]> {
    return BookSourceDao.dealGroups(await BookSourceDao.flowEnabledGroupsUnProcessed(context));
  }

  /**
   * 上游 `BookSourceDao.kt:313-320` `@Transaction fun moveToTop(sourceUrl: String): Int?`：
   * 取当前最小 customOrder 减一，写回后返回新值；书源不存在返回 undefined。
   */
  static async moveToTop(context: Context, sourceUrl: string): Promise<number | undefined> {
    const source: BookSource | undefined = await BookSourceDao.getBookSource(context, sourceUrl);
    if (source === undefined) {
      return undefined;
    }
    source.customOrder = (await BookSourceDao.minOrder(context)) - 1;
    await BookSourceDao.update(context, [source]);
    return source.customOrder;
  }

  /**
   * 上游 `BookSourceDao.kt:322-328` `@Transaction fun moveToBottom(sourceUrl: String): Int?`：
   * 取当前最大 customOrder 加一，写回后返回新值；书源不存在返回 undefined。
   */
  static async moveToBottom(context: Context, sourceUrl: string): Promise<number | undefined> {
    const source: BookSource | undefined = await BookSourceDao.getBookSource(context, sourceUrl);
    if (source === undefined) {
      return undefined;
    }
    source.customOrder = (await BookSourceDao.maxOrder(context)) + 1;
    await BookSourceDao.update(context, [source]);
    return source.customOrder;
  }

  private static readBookSource(resultSet: relationalStore.ResultSet): BookSource {
    return {
      bookSourceUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceUrl')),
      bookSourceName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceName')),
      bookSourceGroup: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookSourceGroup')),
      bookSourceType: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'bookSourceType')),
      bookUrlPattern: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookUrlPattern')),
      customOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'customOrder')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      enabledExplore: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabledExplore')),
      jsLib: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'jsLib')),
      enabledCookieJar: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) === undefined ? null : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) !== 0,
      concurrentRate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'concurrentRate')),
      header: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'header')),
      loginUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUrl')),
      loginUi: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUi')),
      loginCheckJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginCheckJs')),
      coverDecodeJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverDecodeJs')),
      bookSourceComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookSourceComment')),
      variableComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variableComment')),
      lastUpdateTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUpdateTime')),
      respondTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'respondTime')),
      weight: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'weight')),
      exploreUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'exploreUrl')),
      exploreScreen: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'exploreScreen')),
      ruleExplore: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleExplore')),
      searchUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'searchUrl')),
      ruleSearch: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleSearch')),
      ruleBookInfo: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleBookInfo')),
      ruleToc: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleToc')),
      ruleContent: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleContent')),
      ruleReview: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleReview')),
      eventListener: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'eventListener')),
      customButton: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'customButton')),
      homepageModules: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'homepageModules')),
    };
  }
  private static readBookSourcePart(resultSet: relationalStore.ResultSet): BookSourcePart {
    return {
      bookSourceUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceUrl')),
      bookSourceName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceName')),
      bookSourceGroup: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookSourceGroup')) ?? null,
      customOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'customOrder')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      enabledExplore: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabledExplore')),
      hasLoginUrl: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'hasLoginUrl')),
      lastUpdateTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUpdateTime')),
      respondTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'respondTime')),
      weight: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'weight')),
      hasExploreUrl: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'hasExploreUrl')),
    };
  }
}
