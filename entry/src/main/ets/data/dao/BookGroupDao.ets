/**
 * 上游 `data/dao/BookGroupDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookGroup } from '../../model/BookGroup';

export class BookGroupDao {
  /**
   * 上游 `@Query("select * from book_groups where groupId = :id")`
   * `fun getByID(id: Long): BookGroup?`
   */
  static async getByID(context: Context, id: number): Promise<BookGroup | undefined> {
    const sql: string = 'select * from book_groups where groupId = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookGroupDao.readBookGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from book_groups where groupName = :groupName")`
   * `fun getByName(groupName: String): BookGroup?`
   */
  static async getByName(context: Context, groupName: string): Promise<BookGroup | undefined> {
    const sql: string = 'select * from book_groups where groupName = ?';
    const args: RdbValue[] = [groupName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookGroupDao.readBookGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM book_groups ORDER BY `order`")`
   * `fun flowAll(): Flow<List<BookGroup>>`
   */
  static async flowAll(context: Context): Promise<BookGroup[]> {
    const sql: string = 'SELECT * FROM book_groups ORDER BY `order`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookGroupDao.readBookGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM book_groups WHERE show > 0 ORDER BY `order`")`
   * `fun flowShow(): Flow<List<BookGroup>>`
   */
  static async flowShow(context: Context): Promise<BookGroup[]> {
    const sql: string = 'SELECT * FROM book_groups WHERE show > 0 ORDER BY `order`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookGroupDao.readBookGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM book_groups where groupId >= 0 ORDER BY `order`")`
   * `fun flowSelect(): Flow<List<BookGroup>>`
   */
  static async flowSelect(context: Context): Promise<BookGroup[]> {
    const sql: string = 'SELECT * FROM book_groups where groupId >= 0 ORDER BY `order`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookGroupDao.readBookGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT sum(groupId) FROM book_groups where groupId >= 0")`
   * `val idsSum: Long`
   */
  static async idsSum(context: Context): Promise<number> {
    const sql: string = 'SELECT sum(groupId) FROM book_groups where groupId >= 0';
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
   * 上游 `@Query("SELECT MAX(`order`) FROM book_groups where groupId >= 0")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'SELECT MAX(`order`) FROM book_groups where groupId >= 0';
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
   * 上游 `@Query("SELECT * FROM book_groups ORDER BY `order`")`
   * `val all: List<BookGroup>`
   */
  static async all(context: Context): Promise<BookGroup[]> {
    const sql: string = 'SELECT * FROM book_groups ORDER BY `order`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookGroupDao.readBookGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(*) < 64 from book_groups where groupId >= 0 or groupId == ${Long.MIN_VALUE}")`
   * `val canAddGroup: Boolean`
   */
  static async canAddGroup(context: Context): Promise<boolean> {
    const sql: string = 'select count(*) < 64 from book_groups where groupId >= 0 or groupId == -9223372036854775808';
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
   * 上游 `@Query("update book_groups set show = 1 where groupId = :groupId")`
   * `fun enableGroup(groupId: Long)`
   */
  static async enableGroup(context: Context, groupId: number): Promise<void> {
    const sql: string = 'update book_groups set show = 1 where groupId = ?';
    const args: RdbValue[] = [groupId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("select groupName from book_groups where groupId > 0 and (groupId & :id) > 0")`
   * `fun getGroupNames(id: Long): List<String>`
   */
  static async getGroupNames(context: Context, id: number): Promise<(string | undefined)[]> {
    const sql: string = 'select groupName from book_groups where groupId > 0 and (groupId & ?) > 0';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("DELETE FROM book_groups")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM book_groups';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("UPDATE book_groups SET cover = NULL WHERE groupId = :groupId")`
   * `fun clearCover(groupId: Long)`
   */
  static async clearCover(context: Context, groupId: number): Promise<void> {
    const sql: string = 'UPDATE book_groups SET cover = NULL WHERE groupId = ?';
    const args: RdbValue[] = [groupId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg bookGroup: BookGroup)`
   */
  static async insert(context: Context, bookGroup: BookGroup[]): Promise<void> {
    const sql: string = 'insert or replace into `book_groups` (`groupId`, `groupName`, `cover`, `order`, `enableRefresh`, `show`, `bookSort`, `isPrivate`) values (?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookGroup) {
        const args: RdbValue[] = [
          row.groupId,
          row.groupName,
          row.cover ?? null,
          row.order,
          row.enableRefresh,
          row.show,
          row.bookSort,
          row.isPrivate,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg bookGroup: BookGroup)`
   */
  static async update(context: Context, bookGroup: BookGroup[]): Promise<void> {
    const sql: string = 'update `book_groups` set `groupName` = ?, `cover` = ?, `order` = ?, `enableRefresh` = ?, `show` = ?, `bookSort` = ?, `isPrivate` = ? where `groupId` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookGroup) {
        const args: RdbValue[] = [
          row.groupName,
          row.cover ?? null,
          row.order,
          row.enableRefresh,
          row.show,
          row.bookSort,
          row.isPrivate,
          row.groupId,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg bookGroup: BookGroup)`
   */
  static async delete(context: Context, bookGroup: BookGroup[]): Promise<void> {
    const sql: string = 'delete from `book_groups` where `groupId` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of bookGroup) {
        const args: RdbValue[] = [row.groupId];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `BookGroupDao.kt:71-76` `fun isInRules(id: Long): Boolean`：
   * 负 id 是内置分组，永远可用；正 id 必须是 2 的幂（位掩码分组）。
   */
  static isInRules(id: number): boolean {
    if (id < 0) {
      return true;
    }
    return (id & (id - 1)) === 0;
  }

  /**
   * 上游 `BookGroupDao.kt:78-85` `fun getUnusedId(): Long`：
   * 从 1 开始左移，找到第一个没被现有分组占用的位。
   */
  static async getUnusedId(context: Context): Promise<number> {
    let id: number = 1;
    const used: number = await BookGroupDao.idsSum(context);
    while ((id & used) !== 0) {
      id = id << 1;
    }
    return id;
  }

  /**
   * 上游 `BookGroupDao.kt:51-57` `@Transaction fun replaceAll(bookGroups: List<BookGroup>)`：
   * 清表后整批写回，空列表时只清表。
   */
  static async replaceAll(context: Context, bookGroups: BookGroup[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await BookGroupDao.deleteAll(context);
      if (bookGroups.length > 0) {
        await BookGroupDao.insert(context, bookGroups);
      }
    });
  }

  private static readBookGroup(resultSet: relationalStore.ResultSet): BookGroup {
    return {
      groupId: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'groupId')),
      groupName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupName')),
      cover: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'cover')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enableRefresh: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enableRefresh')),
      show: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'show')),
      bookSort: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'bookSort')),
      isPrivate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isPrivate')),
    };
  }
}
