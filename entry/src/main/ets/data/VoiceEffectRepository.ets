import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';

/**
 * 变声器预设表的仓储，逐条对应上游 `data/dao/VoiceEffectDao.kt` 的七个方法：
 *   getAll / getOne / count / insertIgnore / insert / update / deleteByName
 *
 * 表由 `RdbSchema.ets` 的 v18 批建出，逐列对齐上游 `VoiceEffectPreset.kt`。
 * 查询 SQL 逐字照抄上游 @Query（含 order by 与 COLLATE NOCASE），
 * 与 `VoicePoolRepository` / `BgmPoolRepository` 保持同一套写法。
 *
 * 注意上游 `insert` 是 `OnConflictStrategy.REPLACE`、`insertIgnore` 是 IGNORE，
 * 两者语义不同（前者覆盖同名行，后者已存在就跳过），本地分别用
 * `INSERT OR REPLACE` 与 `INSERT OR IGNORE` 表达。
 */

// ===== 实体接口，逐字段对齐上游 Room 实体 =====

/**
 * 上游 `VoiceEffectPreset`：变声器预设，给某个角色的声音再加一层
 * 「音高 / 语速 / 混响 / 金属感」。
 *
 * 主键用 `name` 而不是 id：角色表里存的就是预设名，导库换设备后仍认得出来；
 * 找不到预设时按「不变声」处理，不会因为一条过期记录让朗读失败。
 */
export interface VoiceEffectPreset {
  /** 预设名 = 身份，角色表按名字引用。 */
  name: string;
  /** 音高倍率，与音色自带音高相乘（0.25–4）。 */
  pitch: number;
  /** 语速倍率，与朗读语速相乘（0.5–2）。 */
  speed: number;
  /** 平台混响预设号，0 = 不加混响（见 REVERB_* 常量）。 */
  reverbPreset: number;
  /** 中频带通：机器人/电话音那种金属感。 */
  metal: boolean;
  enabled: boolean;
  order: number;
  /** 内置预设：删除时连带回收，导入同名记录会覆盖参数。 */
  builtin: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 造一条默认预设（上游 `VoiceEffectPreset(name = "")` 的空构造）。 */
export function voiceEffectPreset(name: string): VoiceEffectPreset {
  return {
    name: name,
    pitch: 1,
    speed: 1,
    reverbPreset: 0,
    metal: false,
    enabled: true,
    order: 0,
    builtin: false,
    createdAt: 0,
    updatedAt: 0
  };
}

/** 复制一条预设并覆盖若干字段（ArkTS 没有 data class copy，用函数表达）。 */
export function copyVoiceEffectPreset(source: VoiceEffectPreset): VoiceEffectPreset {
  return {
    name: source.name,
    pitch: source.pitch,
    speed: source.speed,
    reverbPreset: source.reverbPreset,
    metal: source.metal,
    enabled: source.enabled,
    order: source.order,
    builtin: source.builtin,
    createdAt: source.createdAt,
    updatedAt: source.updatedAt
  };
}

export class VoiceEffectRepository {
  /** 上游 `getAll()`：按 order、名字排序。 */
  static async getAll(context: Context): Promise<VoiceEffectPreset[]> {
    const sql = 'SELECT * FROM voice_effect_presets ORDER BY `order`, name COLLATE NOCASE';
    return VoiceEffectRepository.query(context, sql, []);
  }

  /** 上游 `getOne(name)`：主键查询，最多一条。 */
  static async getOne(context: Context, name: string): Promise<VoiceEffectPreset | undefined> {
    const rows = await VoiceEffectRepository.query(
      context, 'SELECT * FROM voice_effect_presets WHERE name = ?', [name]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    const store = await VoiceEffectRepository.store(context);
    const resultSet = await store.querySql(
      'SELECT COUNT(*) AS total FROM voice_effect_presets', []);
    try {
      if (resultSet.goToNextRow()) {
        return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'total'), 0);
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  /** 上游 `insertIgnore`（OnConflictStrategy.IGNORE）：同名已存在就跳过。 */
  static async insertIgnore(context: Context, preset: VoiceEffectPreset): Promise<void> {
    await VoiceEffectRepository.write(context, 'INSERT OR IGNORE', preset);
  }

  /** 上游 `insert`（OnConflictStrategy.REPLACE）：同名覆盖。 */
  static async insert(context: Context, preset: VoiceEffectPreset): Promise<void> {
    await VoiceEffectRepository.write(context, 'INSERT OR REPLACE', preset);
  }

  /** 上游 `update`。 */
  static async update(context: Context, preset: VoiceEffectPreset): Promise<void> {
    const store = await VoiceEffectRepository.store(context);
    const sql = 'UPDATE voice_effect_presets SET pitch = ?, speed = ?, reverbPreset = ?, ' +
      'metal = ?, enabled = ?, `order` = ?, builtin = ?, createdAt = ?, updatedAt = ? WHERE name = ?';
    const args: relationalStore.ValueType[] = [
      preset.pitch, preset.speed, preset.reverbPreset, preset.metal ? 1 : 0,
      preset.enabled ? 1 : 0, preset.order, preset.builtin ? 1 : 0,
      preset.createdAt, preset.updatedAt, preset.name
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `deleteByName(name)`。 */
  static async deleteByName(context: Context, name: string): Promise<void> {
    const store = await VoiceEffectRepository.store(context);
    await store.executeSql('DELETE FROM voice_effect_presets WHERE name = ?', [name]);
  }

  // ===== 内部 =====

  private static async write(context: Context, verb: string,
    preset: VoiceEffectPreset): Promise<void> {
    const store = await VoiceEffectRepository.store(context);
    const sql = verb + ' INTO voice_effect_presets ' +
      '(name, pitch, speed, reverbPreset, metal, enabled, `order`, builtin, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      preset.name, preset.pitch, preset.speed, preset.reverbPreset, preset.metal ? 1 : 0,
      preset.enabled ? 1 : 0, preset.order, preset.builtin ? 1 : 0,
      preset.createdAt, preset.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  private static async query(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<VoiceEffectPreset[]> {
    const result: VoiceEffectPreset[] = [];
    const store = await VoiceEffectRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          pitch: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'pitch'), 1),
          speed: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'speed'), 1),
          reverbPreset: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'reverbPreset'), 0),
          metal: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'metal'), false),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          builtin: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'builtin'), false),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }
}
