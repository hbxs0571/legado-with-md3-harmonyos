import { VoiceEffectPreset } from './entities/VoiceEffectPreset';
import { VoiceEffectDao } from './dao/VoiceEffectDao';

/**
 * 变声器预设仓储，逐条对应上游 `data/dao/VoiceEffectDao.kt` 的七个方法：
 *   getAll / getOne / count / insertIgnore / insert / update / deleteByName
 *
 * 表由 `RdbSchema.ets` 的 v18 批建出，逐列对齐上游 `VoiceEffectPreset.kt`。
 * SQL 全部在 `VoiceEffectDao` 里（含 order by 与 COLLATE NOCASE），本仓储只留
 * 「造一条默认预设」与「复制一条预设」两个纯函数式的辅助方法。
 *
 * 实体从 `./entities/VoiceEffectPreset` 导出，本文件转出以保持既有 import 路径不变。
 *
 * 注意上游 `insert` 是 `OnConflictStrategy.REPLACE`、`insertIgnore` 是 IGNORE，
 * 两者语义不同（前者覆盖同名行，后者已存在就跳过），DAO 里分别用
 * `INSERT OR REPLACE` 与 `INSERT OR IGNORE` 表达。
 */
export { VoiceEffectPreset } from './entities/VoiceEffectPreset';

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
    return VoiceEffectDao.getAll(context);
  }

  /** 上游 `getOne(name)`：主键查询，最多一条。 */
  static async getOne(context: Context, name: string): Promise<VoiceEffectPreset | undefined> {
    return VoiceEffectDao.getOne(context, name);
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    return VoiceEffectDao.count(context);
  }

  /** 上游 `insertIgnore`（OnConflictStrategy.IGNORE）：同名已存在就跳过。 */
  static async insertIgnore(context: Context, preset: VoiceEffectPreset): Promise<void> {
    await VoiceEffectDao.insertIgnore(context, preset);
  }

  /** 上游 `insert`（OnConflictStrategy.REPLACE）：同名覆盖。 */
  static async insert(context: Context, preset: VoiceEffectPreset): Promise<void> {
    await VoiceEffectDao.insert(context, preset);
  }

  /** 上游 `update`。 */
  static async update(context: Context, preset: VoiceEffectPreset): Promise<void> {
    await VoiceEffectDao.update(context, preset);
  }

  /** 上游 `deleteByName(name)`。 */
  static async deleteByName(context: Context, name: string): Promise<void> {
    await VoiceEffectDao.deleteByName(context, name);
  }
}
