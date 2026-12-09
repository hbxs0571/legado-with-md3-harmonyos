/**
 * 上游 `data/dao/VoiceEffectDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { VoiceEffectPreset } from '../repository/VoiceEffectRepository';

export class VoiceEffectDao {
  /**
   * 上游 `@Query("SELECT * FROM voice_effect_presets ORDER BY `order`, name COLLATE NOCASE")`
   * `suspend fun getAll(): List<VoiceEffectPreset>`
   */
  static async getAll(context: Context): Promise<VoiceEffectPreset[]> {
    const sql: string = 'SELECT * FROM voice_effect_presets ORDER BY `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: VoiceEffectPreset[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoiceEffectDao.readVoiceEffectPreset(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_effect_presets WHERE name = :name")`
   * `suspend fun getOne(name: String): VoiceEffectPreset?`
   */
  static async getOne(context: Context, name: string): Promise<VoiceEffectPreset | undefined> {
    const sql: string = 'SELECT * FROM voice_effect_presets WHERE name = ?';
    const args: RdbValue[] = [name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return VoiceEffectDao.readVoiceEffectPreset(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM voice_effect_presets")`
   * `suspend fun count(): Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM voice_effect_presets';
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
   * 上游 `@Query("DELETE FROM voice_effect_presets WHERE name = :name")`
   * `suspend fun deleteByName(name: String)`
   */
  static async deleteByName(context: Context, name: string): Promise<void> {
    const sql: string = 'DELETE FROM voice_effect_presets WHERE name = ?';
    const args: RdbValue[] = [name];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertIgnore(preset: VoiceEffectPreset)`
   */
  static async insertIgnore(context: Context, preset: VoiceEffectPreset): Promise<void> {
    const sql: string = 'insert or ignore into `voice_effect_presets` (`name`, `pitch`, `speed`, `reverbPreset`, `metal`, `enabled`, `order`, `builtin`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      preset.name,
      preset.pitch,
      preset.speed,
      preset.reverbPreset,
      preset.metal,
      preset.enabled,
      preset.order,
      preset.builtin,
      preset.createdAt,
      preset.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(preset: VoiceEffectPreset)`
   */
  static async insert(context: Context, preset: VoiceEffectPreset): Promise<void> {
    const sql: string = 'insert or replace into `voice_effect_presets` (`name`, `pitch`, `speed`, `reverbPreset`, `metal`, `enabled`, `order`, `builtin`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      preset.name,
      preset.pitch,
      preset.speed,
      preset.reverbPreset,
      preset.metal,
      preset.enabled,
      preset.order,
      preset.builtin,
      preset.createdAt,
      preset.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun update(preset: VoiceEffectPreset)`
   */
  static async update(context: Context, preset: VoiceEffectPreset): Promise<void> {
    const sql: string = 'update `voice_effect_presets` set `pitch` = ?, `speed` = ?, `reverbPreset` = ?, `metal` = ?, `enabled` = ?, `order` = ?, `builtin` = ?, `createdAt` = ?, `updatedAt` = ? where `name` = ?';
    const args: RdbValue[] = [
      preset.pitch,
      preset.speed,
      preset.reverbPreset,
      preset.metal,
      preset.enabled,
      preset.order,
      preset.builtin,
      preset.createdAt,
      preset.updatedAt,
      preset.name,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `VoiceEffectDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `voice_effect_presets`';
    await RdbQuery.execute(context, sql);
  }

  private static readVoiceEffectPreset(resultSet: relationalStore.ResultSet): VoiceEffectPreset {
    return {
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      pitch: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'pitch')),
      speed: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'speed')),
      reverbPreset: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'reverbPreset')),
      metal: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'metal')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      builtin: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'builtin')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
