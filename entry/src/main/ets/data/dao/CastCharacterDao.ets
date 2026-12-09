/**
 * 上游 `data/dao/CastCharacterDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { CastCharacter } from '../repository/CastRepository';

export class CastCharacterDao {
  /**
   * 上游 `@Query("SELECT * FROM cast_characters         WHERE bookUrl = :bookUrl         ORDER BY name COLLATE NOCASE, updatedAt")`
   * `suspend fun getByBook(bookUrl: String): List<CastCharacter>`
   */
  static async getByBook(context: Context, bookUrl: string): Promise<CastCharacter[]> {
    const sql: string = 'SELECT * FROM cast_characters\n        WHERE bookUrl = ?\n        ORDER BY name COLLATE NOCASE, updatedAt';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: CastCharacter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CastCharacterDao.readCastCharacter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM cast_characters WHERE id = :id")`
   * `suspend fun getById(id: String): CastCharacter?`
   */
  static async getById(context: Context, id: string): Promise<CastCharacter | undefined> {
    const sql: string = 'SELECT * FROM cast_characters WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return CastCharacterDao.readCastCharacter(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM cast_characters WHERE bookUrl = :bookUrl AND name = :name")`
   * `suspend fun getByName(bookUrl: String, name: String): List<CastCharacter>`
   */
  static async getByName(context: Context, bookUrl: string, name: string): Promise<CastCharacter[]> {
    const sql: string = 'SELECT * FROM cast_characters WHERE bookUrl = ? AND name = ?';
    const args: RdbValue[] = [bookUrl, name];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: CastCharacter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CastCharacterDao.readCastCharacter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM cast_characters ORDER BY name COLLATE NOCASE")`
   * `suspend fun getAllGlobal(): List<CastCharacter>`
   */
  static async getAllGlobal(context: Context): Promise<CastCharacter[]> {
    const sql: string = 'SELECT * FROM cast_characters ORDER BY name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: CastCharacter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CastCharacterDao.readCastCharacter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bubbleRuleJson FROM cast_characters WHERE bubbleRuleJson <> ''")`
   * `fun getBubbleRefs(): List<String>`
   */
  static async getBubbleRefs(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'SELECT bubbleRuleJson FROM cast_characters WHERE bubbleRuleJson <> \'\'';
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
   * 上游 `@Query("SELECT * FROM cast_characters         WHERE bookUrl = :bookUrl AND name = :name AND poolLabel = :poolLabel")`
   * `suspend fun getByNameAndPool( bookUrl: String, name: String, poolLabel: String, ): CastCharacter?`
   */
  static async getByNameAndPool(context: Context, bookUrl: string, name: string, poolLabel: string): Promise<CastCharacter | undefined> {
    const sql: string = 'SELECT * FROM cast_characters\n        WHERE bookUrl = ? AND name = ? AND poolLabel = ?';
    const args: RdbValue[] = [bookUrl, name, poolLabel];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return CastCharacterDao.readCastCharacter(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE cast_characters SET sortOrder = :sortOrder WHERE id = :id")`
   * `suspend fun setSortOrder(id: String, sortOrder: Int)`
   */
  static async setSortOrder(context: Context, id: string, sortOrder: number): Promise<void> {
    const sql: string = 'UPDATE cast_characters SET sortOrder = ? WHERE id = ?';
    const args: RdbValue[] = [sortOrder, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM cast_characters WHERE id = :id")`
   * `suspend fun delete(id: String)`
   */
  static async delete(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM cast_characters WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertIgnore(character: CastCharacter)`
   */
  static async insertIgnore(context: Context, character: CastCharacter): Promise<void> {
    const sql: string = 'insert or ignore into `cast_characters` (`id`, `bookUrl`, `name`, `poolLabel`, `voiceId`, `voiceEffect`, `sortOrder`, `bubbleRuleJson`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      character.id,
      character.bookUrl,
      character.name,
      character.poolLabel,
      character.voiceId,
      character.voiceEffect,
      character.sortOrder,
      character.bubbleRuleJson,
      character.createdAt,
      character.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun update(character: CastCharacter)`
   */
  static async update(context: Context, character: CastCharacter): Promise<void> {
    const sql: string = 'update `cast_characters` set `bookUrl` = ?, `name` = ?, `poolLabel` = ?, `voiceId` = ?, `voiceEffect` = ?, `sortOrder` = ?, `bubbleRuleJson` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      character.bookUrl,
      character.name,
      character.poolLabel,
      character.voiceId,
      character.voiceEffect,
      character.sortOrder,
      character.bubbleRuleJson,
      character.createdAt,
      character.updatedAt,
      character.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `CastCharacterDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `cast_characters`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 本地扩展（上游 `CastCharacterDao` 没有）：删书时清掉本书全部角色。
   *
   * 上游走 `BookCastStore.deleteCharacter` 逐角色删；本地仓储按书清理需要一条语句。
   */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM cast_characters WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  private static readCastCharacter(resultSet: relationalStore.ResultSet): CastCharacter {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      poolLabel: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolLabel')),
      voiceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceId')),
      voiceEffect: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceEffect')),
      sortOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortOrder')),
      bubbleRuleJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bubbleRuleJson')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
