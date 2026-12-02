/**
 * 上游 `data/dao/AiPromptPresetDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../RdbQuery';
import { RdbCodec } from '../RdbCodec';
import { AiPromptPreset } from '../../model/AiAssistant';

export class AiPromptPresetDao {
  /**
   * 上游 `@Query("select * from ai_prompt_presets         where taskType = :taskType and enabled = 1         order by sortNumber, createdAt")`
   * `fun getEnabledByTaskType(taskType: String): List<AiPromptPreset>`
   */
  static async getEnabledByTaskType(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    const sql: string = 'select * from ai_prompt_presets\n        where taskType = ? and enabled = 1\n        order by sortNumber, createdAt';
    const args: RdbValue[] = [taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiPromptPreset[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiPromptPresetDao.readAiPromptPreset(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_prompt_presets where id = :id limit 1")`
   * `fun getSync(id: String): AiPromptPreset?`
   */
  static async getSync(context: Context, id: string): Promise<AiPromptPreset | undefined> {
    const sql: string = 'select * from ai_prompt_presets where id = ? limit 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiPromptPresetDao.readAiPromptPreset(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from ai_prompt_presets where taskType = :taskType")`
   * `fun getAllByTaskType(taskType: String): List<AiPromptPreset>`
   */
  static async getAllByTaskType(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    const sql: string = 'select * from ai_prompt_presets where taskType = ?';
    const args: RdbValue[] = [taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiPromptPreset[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiPromptPresetDao.readAiPromptPreset(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(*) from ai_prompt_presets where taskType = :taskType")`
   * `suspend fun countByTaskType(taskType: String): Int`
   */
  static async countByTaskType(context: Context, taskType: string): Promise<number> {
    const sql: string = 'select count(*) from ai_prompt_presets where taskType = ?';
    const args: RdbValue[] = [taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("select count(*) from ai_prompt_presets where taskType = :taskType")`
   * `fun countByTaskTypeSync(taskType: String): Int`
   */
  static async countByTaskTypeSync(context: Context, taskType: string): Promise<number> {
    const sql: string = 'select count(*) from ai_prompt_presets where taskType = ?';
    const args: RdbValue[] = [taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("delete from ai_prompt_presets where id = :id")`
   * `suspend fun delete(id: String)`
   */
  static async delete(context: Context, id: string): Promise<void> {
    const sql: string = 'delete from ai_prompt_presets where id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from ai_prompt_presets where id = :id")`
   * `fun deleteSync(id: String)`
   */
  static async deleteSync(context: Context, id: string): Promise<void> {
    const sql: string = 'delete from ai_prompt_presets where id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(preset: AiPromptPreset)`
   */
  static async upsert(context: Context, preset: AiPromptPreset): Promise<void> {
    const sql: string = 'insert or replace into `ai_prompt_presets` (`id`, `taskType`, `name`, `instruction`, `enabled`, `builtIn`, `sortNumber`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      preset.id,
      preset.taskType,
      preset.name,
      preset.instruction,
      preset.enabled,
      preset.builtIn,
      preset.sortNumber,
      preset.createdAt,
      preset.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertAll(presets: List<AiPromptPreset>)`
   */
  static async upsertAll(context: Context, presets: AiPromptPreset[]): Promise<void> {
    const sql: string = 'insert or replace into `ai_prompt_presets` (`id`, `taskType`, `name`, `instruction`, `enabled`, `builtIn`, `sortNumber`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of presets) {
        const args: RdbValue[] = [
          item.id,
          item.taskType,
          item.name,
          item.instruction,
          item.enabled,
          item.builtIn,
          item.sortNumber,
          item.createdAt,
          item.updatedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertAllSync(presets: List<AiPromptPreset>)`
   */
  static async upsertAllSync(context: Context, presets: AiPromptPreset[]): Promise<void> {
    const sql: string = 'insert or replace into `ai_prompt_presets` (`id`, `taskType`, `name`, `instruction`, `enabled`, `builtIn`, `sortNumber`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of presets) {
        const args: RdbValue[] = [
          item.id,
          item.taskType,
          item.name,
          item.instruction,
          item.enabled,
          item.builtIn,
          item.sortNumber,
          item.createdAt,
          item.updatedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `AiPromptPresetDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `ai_prompt_presets`';
    await RdbQuery.execute(context, sql);
  }

  private static readAiPromptPreset(resultSet: relationalStore.ResultSet): AiPromptPreset {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      taskType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'taskType')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      instruction: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'instruction')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      builtIn: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'builtIn')),
      sortNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortNumber')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
