import { preferences } from '@kit.ArkData';
import { VoiceEffectPreset, VoiceEffectRepository, copyVoiceEffectPreset, voiceEffectPreset } from '../../data/repository/VoiceEffectRepository';
import { CastCharacterRepository } from '../../data/repository/CastRepository';
import { appContainer } from '../../di/AppContainer';

/**
 * 变声器的读写出口，逐条对齐上游 `help/readaloud/effect/VoiceEffectStore.kt`（233 行）。
 *
 * 管理页与朗读侧都只经这里，不直连仓储。除了 CRUD 还管两件事：
 * 1. 首次进入时灌入内置的四个免费预设（魔王/哥布林/机器人/心声混响），
 *    用户删干净后下次读取会再补回来；
 * 2. 给朗读侧一份**同步可读**的快照（预设表 + 角色→预设名的映射），
 *    因为套用预设的时机在音频回调里，不能为了查一行而阻塞。
 *    快照在每章准备时刷新，[version] 供调用方判断是否白刷。
 *
 * 平台边界（与上游的差别，逐条记在这里而不是散在调用点）：
 * - 上游 `pitch`/`speed` 走 Media3 的 Sonic 做「变调不变速」，鸿蒙 AVPlayer 只有
 *   `setPlaybackRate`（变速），没有音高 API；`@ohos.multimedia.audio` 的
 *   `AudioLoopback.setReverbPreset`/`setEqualizerPreset` 是**耳返**（麦克风回环）用的，
 *   挂在播放侧没有对等物。因此本地的 `speed` 生效、`pitch`/`reverbPreset`/`metal`
 *   三层落不了地，`needsSessionEffect` 与页面上的「当前引擎下这一层不生效」提示
 *   按同一口径如实告知，不做假实现。
 */
export class VoiceEffectStore {
  /** 平台混响预设号（上游 AudioEffect.PRESET_*），0 = 不加混响。 */
  static readonly REVERB_NONE: number = 0;
  static readonly REVERB_SMALL_ROOM: number = 1;
  static readonly REVERB_MEDIUM_ROOM: number = 2;
  static readonly REVERB_LARGE_ROOM: number = 3;
  static readonly REVERB_MEDIUM_HALL: number = 4;
  static readonly REVERB_LARGE_HALL: number = 5;
  static readonly REVERB_PLATE: number = 6;

  /** 「无变声」选项的取值（角色表里存空串）。 */
  static readonly NONE: string = '';

  /**
   * 「心声混响」：正文里用**单引号**包起来的那句台词（心声）默认套的内置预设名。
   * 唯一消费方是新建分配行那一次（写进 `chapter_role_assignments.voiceEffect`），
   * 之后不再补写——用户在胶囊里清空或改过就以他的为准。
   */
  static readonly THOUGHT_EFFECT: string = '心声混响';

  /** 每次写库 +1，朗读侧据此决定要不要重取快照。 */
  static version: number = 0;

  /** 音高与语速倍率的上限：预设写错时也不至把声音推成噪音（上游 VoiceEffectAudio 常量）。 */
  static readonly MIN_PITCH: number = 0.4;
  static readonly MAX_PITCH: number = 2.5;
  static readonly MIN_SPEED: number = 0.5;
  static readonly MAX_SPEED: number = 2;

  // 快照：预设表 + 角色→预设名，供同步读取。
  private static presets: Map<string, VoiceEffectPreset> = new Map<string, VoiceEffectPreset>();
  private static effectsOfCharacter: Map<string, string> = new Map<string, string>();
  private static loadedVersion: number = -1;

  /** 内置预设：全部用平台音高/混响/带通组合出来的免费方案，不引第三方库。 */
  static builtins(): VoiceEffectPreset[] {
    const devil = voiceEffectPreset('魔王');
    devil.pitch = 0.62;
    devil.speed = 0.92;
    devil.reverbPreset = VoiceEffectStore.REVERB_LARGE_HALL;
    devil.builtin = true;

    const goblin = voiceEffectPreset('哥布林');
    goblin.pitch = 1.9;
    goblin.speed = 1.25;
    goblin.builtin = true;

    const robot = voiceEffectPreset('机器人');
    robot.pitch = 1.08;
    robot.metal = true;
    robot.builtin = true;

    const thought = voiceEffectPreset('心声混响');
    thought.pitch = 0.97;
    thought.speed = 0.95;
    thought.reverbPreset = VoiceEffectStore.REVERB_MEDIUM_ROOM;
    thought.builtin = true;

    return [devil, goblin, robot, thought];
  }

  /** 全量读取；表为空时先补内置预设（对齐上游 `list()`）。 */
  static async list(context: Context): Promise<VoiceEffectPreset[]> {
    if (await appContainer().voiceEffect.count(context) === 0) {
      await VoiceEffectStore.seedBuiltins(context);
    }
    const rows = await appContainer().voiceEffect.getAll(context);
    const next: Map<string, VoiceEffectPreset> = new Map<string, VoiceEffectPreset>();
    for (let index = 0; index < rows.length; index++) {
      const preset = rows[index];
      if (preset !== undefined) {
        next.set(preset.name, preset);
      }
    }
    VoiceEffectStore.presets = next;
    return rows;
  }

  /** 分配悬浮窗的下拉项：启用的预设名。 */
  static async enabledNames(context: Context): Promise<string[]> {
    const rows = await VoiceEffectStore.list(context);
    const names: string[] = [];
    for (let index = 0; index < rows.length; index++) {
      const preset = rows[index];
      if (preset !== undefined && preset.enabled) {
        names.push(preset.name);
      }
    }
    return names;
  }

  /**
   * 这个名字的预设此刻能不能用（存在且启用）：能用返回它自己，否则返回 [NONE]。
   *
   * 走 [list] 而不是 [byName]：那份内存快照只在每章准备时刷新，写默认值的当下可能还没灌过；
   * [list] 顺带负责预设表为空时先补内置预设。
   */
  static async usableName(context: Context, name: string): Promise<string> {
    const names = await VoiceEffectStore.enabledNames(context);
    return names.indexOf(name) >= 0 ? name : VoiceEffectStore.NONE;
  }

  private static async seedBuiltins(context: Context): Promise<void> {
    const rows = VoiceEffectStore.builtins();
    for (let index = 0; index < rows.length; index++) {
      const preset = rows[index];
      if (preset === undefined) {
        continue;
      }
      const row = copyVoiceEffectPreset(preset);
      row.order = index;
      const now = Date.now();
      row.createdAt = now;
      row.updatedAt = now;
      await appContainer().voiceEffect.insertIgnore(context, row);
    }
  }

  /** 新建/改名保存：同名覆盖，重排顺序由管理页整体写回。 */
  static async save(context: Context, preset: VoiceEffectPreset): Promise<void> {
    const old = await appContainer().voiceEffect.getOne(context, preset.name);
    const now = Date.now();
    if (old === undefined) {
      const rows = await VoiceEffectStore.list(context);
      let maxOrder = 0;
      for (let index = 0; index < rows.length; index++) {
        const row = rows[index];
        if (row !== undefined && row.order > maxOrder) {
          maxOrder = row.order;
        }
      }
      const next = copyVoiceEffectPreset(preset);
      next.order = maxOrder + 1;
      next.createdAt = now;
      next.updatedAt = now;
      await appContainer().voiceEffect.insert(context, next);
    } else {
      // builtin 与 createdAt 由库里那份决定，不让编辑把内置标记洗掉。
      const next = copyVoiceEffectPreset(preset);
      next.builtin = old.builtin;
      next.createdAt = old.createdAt;
      next.updatedAt = now;
      await appContainer().voiceEffect.update(context, next);
    }
    VoiceEffectStore.bump();
  }

  static async setEnabled(context: Context, name: string, enabled: boolean): Promise<void> {
    const old = await appContainer().voiceEffect.getOne(context, name);
    if (old !== undefined) {
      old.enabled = enabled;
      old.updatedAt = Date.now();
      await appContainer().voiceEffect.update(context, old);
    }
    VoiceEffectStore.bump();
  }

  static async delete(context: Context, name: string): Promise<void> {
    await appContainer().voiceEffect.deleteByName(context, name);
    VoiceEffectStore.bump();
  }

  /** 恢复被删掉的内置预设（用户想找回默认四个时用）：order 排到最前。 */
  static async restoreBuiltins(context: Context): Promise<void> {
    const rows = VoiceEffectStore.builtins();
    for (let index = 0; index < rows.length; index++) {
      const preset = rows[index];
      if (preset === undefined) {
        continue;
      }
      const row = copyVoiceEffectPreset(preset);
      row.order = -100 + index;
      const now = Date.now();
      row.createdAt = now;
      row.updatedAt = now;
      await appContainer().voiceEffect.insertIgnore(context, row);
    }
    VoiceEffectStore.bump();
  }

  static async saveOrder(context: Context, names: string[]): Promise<void> {
    const rows = await VoiceEffectStore.list(context);
    const byName: Map<string, VoiceEffectPreset> = new Map<string, VoiceEffectPreset>();
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined) {
        byName.set(row.name, row);
      }
    }
    for (let index = 0; index < names.length; index++) {
      const row = byName.get(names[index]);
      if (row !== undefined) {
        row.order = index;
        row.updatedAt = Date.now();
        await appContainer().voiceEffect.update(context, row);
      }
    }
    VoiceEffectStore.bump();
  }

  /** 导出成上游能读的 JSON（字段名与 VoiceEffectPreset.kt 一致）。 */
  static async exportText(context: Context): Promise<string> {
    const rows = await VoiceEffectStore.list(context);
    try {
      return JSON.stringify(rows);
    } catch (_) {
      return '';
    }
  }

  /** 导入：同名覆盖参数，新名字追加；返回导入条数，格式不对返回 0。 */
  static async importText(context: Context, json: string): Promise<number> {
    let parsed: VoiceEffectPreset[] = [];
    try {
      const raw = JSON.parse(json) as VoiceEffectPreset[];
      if (!Array.isArray(raw)) {
        return 0;
      }
      parsed = raw;
    } catch (_) {
      return 0;
    }
    const rows: VoiceEffectPreset[] = [];
    for (let index = 0; index < parsed.length; index++) {
      const item = parsed[index];
      if (item === undefined || item === null) {
        continue;
      }
      const name = typeof item.name === 'string' ? item.name.trim() : '';
      if (name.length === 0) {
        continue;
      }
      const row = copyVoiceEffectPreset(item);
      row.name = name;
      rows.push(row);
    }
    if (rows.length === 0) {
      return 0;
    }
    const existing = await VoiceEffectStore.list(context);
    let nextOrder = 1;
    for (let index = 0; index < existing.length; index++) {
      const row = existing[index];
      if (row !== undefined && row.order + 1 > nextOrder) {
        nextOrder = row.order + 1;
      }
    }
    const now = Date.now();
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      const old = await appContainer().voiceEffect.getOne(context, row.name);
      const next = copyVoiceEffectPreset(row);
      next.order = old !== undefined ? old.order : nextOrder;
      if (old === undefined) {
        nextOrder++;
        next.createdAt = now;
      } else {
        next.createdAt = old.createdAt;
        next.builtin = old.builtin;
      }
      next.updatedAt = now;
      await appContainer().voiceEffect.insert(context, next);
    }
    VoiceEffectStore.bump();
    return rows.length;
  }

  // ===== 朗读侧（同步快照） =====

  /** 每章准备时刷一次；版本没变就是空操作。 */
  static async refresh(context: Context): Promise<void> {
    if (VoiceEffectStore.loadedVersion === VoiceEffectStore.version &&
      VoiceEffectStore.effectsOfCharacter.size > 0) {
      return;
    }
    const rows = await appContainer().voiceEffect.getAll(context);
    const presets: Map<string, VoiceEffectPreset> = new Map<string, VoiceEffectPreset>();
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined) {
        presets.set(row.name, row);
      }
    }
    VoiceEffectStore.presets = presets;

    const characters = await appContainer().castCharacter.getAllGlobal(context);
    const effects: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character !== undefined && character.voiceEffect.length > 0) {
        effects.set(character.id, character.voiceEffect);
      }
    }
    VoiceEffectStore.effectsOfCharacter = effects;
    VoiceEffectStore.loadedVersion = VoiceEffectStore.version;
  }

  /** 这个名字的预设（停用的算没有）。 */
  static byName(name: string): VoiceEffectPreset | undefined {
    const preset = VoiceEffectStore.presets.get(name);
    return preset !== undefined && preset.enabled ? preset : undefined;
  }

  /**
   * 这一层是不是**会话级**效果（混响 / 金属感）：上游只有持有播放器的路径挂得上，
   * 系统 TTS 直读时会被整个丢掉。本地这两层在鸿蒙播放侧没有对等 API，
   * 判定口径与上游一致（有混响或有金属感就算会话级），由页面据此给出提示。
   */
  static needsSessionEffect(preset: VoiceEffectPreset | undefined): boolean {
    if (preset === undefined) {
      return false;
    }
    return preset.reverbPreset !== VoiceEffectStore.REVERB_NONE || preset.metal;
  }

  /** 这个角色说话时该套哪个预设；没分配/预设已删都返回 undefined。 */
  static ofCharacter(characterId: string | undefined): VoiceEffectPreset | undefined {
    if (characterId === undefined || characterId.length === 0) {
      return undefined;
    }
    const name = VoiceEffectStore.effectsOfCharacter.get(characterId);
    if (name === undefined) {
      return undefined;
    }
    return VoiceEffectStore.byName(name);
  }

  /**
   * 朗读这一句该套哪个预设：**段级优先**，没设段级才跟随角色的全局预设。
   *
   * 段级那份来自正文胶囊悬浮窗（只改那一句，存在 `chapter_role_assignments.voiceEffect`）；
   * 全局那份来自「人物与角色配音」页（存在 `cast_characters.voiceEffect`）。
   */
  static ofSpeech(paragraphEffect: string | undefined,
    characterId: string | undefined): VoiceEffectPreset | undefined {
    if (paragraphEffect !== undefined && paragraphEffect.length > 0) {
      const byParagraph = VoiceEffectStore.byName(paragraphEffect);
      if (byParagraph !== undefined) {
        return byParagraph;
      }
    }
    return VoiceEffectStore.ofCharacter(characterId);
  }

  /** 语速倍率：与朗读语速相乘后夹到 [MIN_SPEED, MAX_SPEED]（上游 `speedOf`）。 */
  static speedOf(preset: VoiceEffectPreset | undefined, base: number = 1): number {
    const factor = preset !== undefined ? preset.speed : 1;
    const value = base * factor;
    return Math.max(VoiceEffectStore.MIN_SPEED, Math.min(VoiceEffectStore.MAX_SPEED, value));
  }

  /** 音高倍率：与音色自带音高相乘后夹到 [MIN_PITCH, MAX_PITCH]（上游 `pitchOf`）。 */
  static pitchOf(preset: VoiceEffectPreset | undefined, base: number = 1): number {
    const factor = preset !== undefined ? preset.pitch : 1;
    const value = base * factor;
    return Math.max(VoiceEffectStore.MIN_PITCH, Math.min(VoiceEffectStore.MAX_PITCH, value));
  }

  private static bump(): void {
    VoiceEffectStore.version++;
  }

  /** 角色被删掉时忘掉它的快照：版本号没变，[refresh] 不会自己重读。 */
  static forgetCharacter(characterId: string): void {
    if (!VoiceEffectStore.effectsOfCharacter.has(characterId)) {
      return;
    }
    VoiceEffectStore.effectsOfCharacter.delete(characterId);
    VoiceEffectStore.bump();
  }

  /**
   * 角色的变声器状态被改写（`cast_characters.voiceEffect`）后必须调一次。
   *
   * 快照只按**预设表**的版本号失效，改角色那一列不会让它重读：不调这里，
   * 刚设置的变声要等下次预设变动或重启才听得到，用户看到的就是「改了没反应」。
   */
  static invalidateCharacters(): void {
    VoiceEffectStore.effectsOfCharacter = new Map<string, string>();
    VoiceEffectStore.bump();
  }
}
