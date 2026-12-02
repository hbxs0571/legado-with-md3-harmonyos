/**
 * 上游 `data/entities/VoiceEffectPreset.kt` 的本地等价物（表 `voice_effect_presets`）。
 *
 * 主键用 `name` 而不是 id：角色表里存的就是预设名，导库换设备后仍认得出来；
 * 找不到预设时按「不变声」处理，不会因为一条过期记录让朗读失败。
 *
 * 实体单独成文件是为了打断循环依赖：`VoiceEffectDao` 需要它，
 * 而 `VoiceEffectRepository` 又需要 `VoiceEffectDao`。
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
