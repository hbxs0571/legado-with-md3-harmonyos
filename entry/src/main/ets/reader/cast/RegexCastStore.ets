import { fileIo } from '@kit.CoreFileKit';
import {
  RegexCastGroup,
  RegexCastRule,
  RegexCastRepository,
  REGEX_CAST_POOL_BGM,
  REGEX_CAST_POOL_ROLE,
  copyRegexCastRule
} from '../../data/repository/RegexCastRepository';
import { BgmPoolRepository, BgmTrack } from '../../data/repository/BgmPoolRepository';
import { GroupSlot, PoolSlot, VoicePoolRepository } from '../../data/repository/VoicePoolRepository';
import { ReadAloudVoiceRepository } from '../../data/repository/ReadAloudVoiceRepository';
import { CastGroupRow, CastPoolRow, castGroupRow, castPoolRow } from './CastPoolModels';
import { VoiceEffectStore } from './VoiceEffectStore';
import { appContainer } from '../../di/AppContainer';

/**
 * 正则角色（规则 + 分组树）的业务层，逐条对应上游
 * `help/readaloud/cast/RegexCastRuleStore.kt`（317 行）与
 * `help/readaloud/cast/RegexCastSplitter.kt`（152 行）。
 *
 * 与声音池/背景音乐池的差别（上游也是如此）：
 * - 规则没有「成员」，一条规则就是一行，`hasMembers = false`；
 * - 规则的 `id` 是自增整数，界面里转成字符串当树节点的 key；
 * - 规则行的副标题是「命中什么 → 换成谁念 / 放什么配乐」，由 `summaryOf` 拼；
 * - 分组解散时规则与子分组都上提一级，**规则本身不删**。
 *
 * 朗读侧消费入口是 `effectsFor`，它把启用的规则编成 `RegexCastEffect`，
 * 供 `RegexCastSplitter.split` 在分片时切段。
 */

/** 分组路径分隔符（与上游 `GROUP_SEPARATOR` 一致）。 */
export const REGEX_CAST_GROUP_SEPARATOR: string = '/';

/**
 * 一条可参与匹配的规则（上游 `RegexCastEffect`）。
 *
 * `pattern` 已编译成 `RegExp`：`useRegex` 为真时按正则解释，
 * 编译失败或 `useRegex` 为假时按字面量（上游 `compile()` 的 `getOrElse` 兜底）。
 */
export interface RegexCastEffect {
  /** 规则显示名，只用于日志与调试。 */
  label: string;
  /** 编译好的匹配器。 */
  pattern: RegExp;
  /** 命中的字换成这个音色念；`undefined` 表示这条规则不换音色。 */
  voiceId: string | undefined;
  /** 命中的字不念，改放这个配乐文件；`undefined` 表示这条规则不放配乐。 */
  soundPath: string | undefined;
  /** 变声器预设名，空串 = 不变声。 */
  voiceEffect: string;
}

/** `effectsFor` 解不出声音目标时的记录（上游用 AppLog 记一行并跳过）。 */
export interface RegexCastSkip {
  ruleName: string;
  pattern: string;
  reason: string;
}

export class RegexCastStore {
  // ===== 列表与分组树 =====

  /**
   * 分组树拉平成带层级的行（上游 `listGroups()`）。
   *
   * - 孤儿分组（`parentId` 指向一个不存在的节点）按根层处理，不能因为一条脏数据整棵树消失；
   * - 每组按 `order`、`name` 排序；
   * - `usable = 父级 usable && 自己 enabled`，父级关掉等于整棵子树停用。
   */
  static async listGroups(context: Context): Promise<CastGroupRow[]> {
    const groups = await appContainer().regexCast.getGroups(context);
    const byId: Map<string, RegexCastGroup> = new Map<string, RegexCastGroup>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        byId.set(group.id, group);
      }
    }
    const byParent: Map<string, RegexCastGroup[]> = new Map<string, RegexCastGroup[]>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      const parent = group.parentId.length > 0 && byId.has(group.parentId) ? group.parentId : '';
      const list = byParent.get(parent);
      if (list === undefined) {
        byParent.set(parent, [group]);
      } else {
        list.push(group);
      }
    }
    byParent.forEach((list: RegexCastGroup[]): void => {
      list.sort((left: RegexCastGroup, right: RegexCastGroup): number => {
        if (left.order !== right.order) {
          return left.order - right.order;
        }
        return left.name.localeCompare(right.name);
      });
    });
    const result: CastGroupRow[] = [];
    RegexCastStore.walkGroups(byParent, '', 0, '', true, result);
    return result;
  }

  private static walkGroups(byParent: Map<string, RegexCastGroup[]>, parentId: string, depth: number,
    parentPath: string, parentUsable: boolean, out: CastGroupRow[]): void {
    const list = byParent.get(parentId);
    if (list === undefined) {
      return;
    }
    for (let index = 0; index < list.length; index++) {
      const group = list[index];
      if (group === undefined) {
        continue;
      }
      const path = parentPath.length > 0 ? parentPath + REGEX_CAST_GROUP_SEPARATOR + group.name :
        group.name;
      const usable = parentUsable && group.enabled;
      out.push(castGroupRow(group.id, group.name, group.parentId, path, depth, group.order,
        group.enabled, usable));
      RegexCastStore.walkGroups(byParent, group.id, depth + 1, path, usable, out);
    }
  }

  /** 分组 id → 路径（`listGroups` 已经算好，这里摊平成 Map 供行工厂取 `groupName`）。 */
  static pathByGroupId(groups: CastGroupRow[]): Map<string, string> {
    const result: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        result.set(group.id, group.path);
      }
    }
    return result;
  }

  /** 分组 id → 是否可用（父级关掉也算不可用）。 */
  static usableByGroupId(groups: CastGroupRow[]): Map<string, boolean> {
    const result: Map<string, boolean> = new Map<string, boolean>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        result.set(group.id, group.usable);
      }
    }
    return result;
  }

  /**
   * 规则 → 池行（上游 `poolRows(summaryOf)`）。
   *
   * 规则没有成员，所以 `total` / `enabledCount` 恒 0、`isDefault` 恒 false；
   * 显示名取 `name`，空则退回 `pattern`（用户常常只填匹配串）。
   */
  static poolRows(rules: RegexCastRule[], groups: CastGroupRow[],
    summaryOf: (rule: RegexCastRule) => string): CastPoolRow[] {
    const pathById = RegexCastStore.pathByGroupId(groups);
    const usableById = RegexCastStore.usableByGroupId(groups);
    const result: CastPoolRow[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) {
        continue;
      }
      const groupName = pathById.get(rule.groupId);
      const groupEnabled = usableById.get(rule.groupId);
      result.push(castPoolRow(
        rule.id.toString(),
        rule.name.length > 0 ? rule.name : rule.pattern,
        rule.groupId,
        groupName === undefined ? '' : groupName,
        rule.order,
        rule.enabled,
        groupEnabled === undefined ? true : groupEnabled,
        false,
        0,
        0,
        summaryOf(rule)
      ));
    }
    return result;
  }

  /** 全部规则（按 order、id 排序）。 */
  static async all(context: Context): Promise<RegexCastRule[]> {
    return appContainer().regexCast.all(context);
  }

  // ===== 规则增删改 =====

  /**
   * 保存一条规则（上游 `save(rule)`）。
   *
   * 三处口径与上游一致：
   * - 变声器预设名 `trim().take(24)`（库列宽与上游一致，不截会写进超长串）；
   * - `id === 0` 走插入，否则更新并刷 `updatedAt`；
   * - 新建行的 `order` 由调用方给（列表末尾），本方法不改。
   *
   * 返回落库后的 id（新建时是自增出来的新 id）。
   */
  static async save(context: Context, rule: RegexCastRule): Promise<number> {
    const now = Date.now();
    const trimmed = copyRegexCastRule(rule);
    trimmed.voiceEffect = rule.voiceEffect.trim().substring(0, 24);
    if (trimmed.id === 0) {
      trimmed.createdAt = rule.createdAt > 0 ? rule.createdAt : now;
      trimmed.updatedAt = now;
      return appContainer().regexCast.insert(context, trimmed);
    }
    trimmed.createdAt = rule.createdAt;
    trimmed.updatedAt = now;
    await appContainer().regexCast.update(context, trimmed);
    return trimmed.id;
  }

  /** 删除一条规则（上游 `delete`）。 */
  static async delete(context: Context, id: number): Promise<void> {
    await appContainer().regexCast.delete(context, id);
  }

  /** 启用/停用一条规则（上游 `setEnabled`）。 */
  static async setEnabled(context: Context, id: number, enabled: boolean): Promise<void> {
    await appContainer().regexCast.setEnabled(context, id, enabled);
  }

  /**
   * 拖拽落点整批回写（上游 `saveSlots`）。
   *
   * `ruleSlots` 的 `id` 是规则 id 的字符串形式；解不出整数的条目跳过
   * （列表里可能混着分组行，调用方不该把它们塞进 ruleSlots，这里只是兜底）。
   */
  static async saveSlots(context: Context, ruleSlots: PoolSlot[],
    groupSlots: GroupSlot[]): Promise<void> {
    await appContainer().regexCast.saveSlots(context, ruleSlots, groupSlots);
  }

  // ===== 分组增删改 =====

  /**
   * 建分组（上游 `createGroup(name, parentId): String?`）。
   *
   * `trim` 后为空返回 `undefined`；同父同名直接复用已有 id（`(parentId, name)` 是唯一索引，
   * 另起 UUID 会撞它并 REPLACE 掉用户那一行）；否则新建 UUID 并排到同级末尾。
   */
  static async createGroup(context: Context, name: string,
    parentId: string): Promise<string | undefined> {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return undefined;
    }
    const existing = await appContainer().regexCast.getGroupByName(context, parentId, trimmed);
    if (existing !== undefined) {
      return existing.id;
    }
    const now = Date.now();
    const id = RegexCastStore.newGroupId();
    const groups = await appContainer().regexCast.getGroups(context);
    let maxOrder = 0;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.parentId === parentId && group.order > maxOrder) {
        maxOrder = group.order;
      }
    }
    await appContainer().regexCast.insertGroup(context, {
      id: id,
      name: trimmed,
      parentId: parentId,
      order: maxOrder + 1,
      enabled: true,
      createdAt: now,
      updatedAt: now
    });
    return id;
  }

  /**
   * 重命名分组（上游 `renameGroup(id, name): Boolean`）。
   *
   * 空名、与当前名相同都返回 false；同父下已有同名分组也返回 false（唯一索引会撞）。
   */
  static async renameGroup(context: Context, id: string, name: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return false;
    }
    const group = await appContainer().regexCast.getGroup(context, id);
    if (group === undefined) {
      return false;
    }
    if (group.name === trimmed) {
      return true;
    }
    const sameName = await appContainer().regexCast.getGroupByName(context, group.parentId, trimmed);
    if (sameName !== undefined && sameName.id !== id) {
      return false;
    }
    await appContainer().regexCast.insertGroup(context, {
      id: group.id,
      name: trimmed,
      parentId: group.parentId,
      order: group.order,
      enabled: group.enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    });
    return true;
  }

  /** 启用/停用分组（上游 `setGroupEnabled`，关掉等于整棵子树停用）。 */
  static async setGroupEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    await appContainer().regexCast.setGroupEnabled(context, id, enabled);
  }

  /**
   * 把分组挂到另一个父级下（上游 `moveGroupToParent(id, parentId): Boolean`）。
   *
   * 自己挂自己、挂到自己的子孙下都返回 false；上溯守卫 32 层，防脏数据成环。
   */
  static async moveGroupToParent(context: Context, id: string,
    parentId: string): Promise<boolean> {
    if (id === parentId) {
      return false;
    }
    const groups = await appContainer().regexCast.getGroups(context);
    const byId: Map<string, RegexCastGroup> = new Map<string, RegexCastGroup>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        byId.set(group.id, group);
      }
    }
    const group = byId.get(id);
    if (group === undefined) {
      return false;
    }
    if (group.parentId === parentId) {
      return true;
    }
    let cursor = parentId;
    let guard = 0;
    while (cursor.length > 0 && guard < 32) {
      if (cursor === id) {
        return false;
      }
      const parent = byId.get(cursor);
      if (parent === undefined) {
        break;
      }
      cursor = parent.parentId;
      guard++;
    }
    if (guard >= 32) {
      return false;
    }
    await appContainer().regexCast.insertGroup(context, {
      id: group.id,
      name: group.name,
      parentId: parentId,
      order: group.order,
      enabled: group.enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    });
    return true;
  }

  /**
   * 解散分组（上游 `deleteGroup(id)`）。
   *
   * 子分组上提一级、规则按 order 顺序接到父级末尾，然后删组；
   * **规则本身不删**（用户只是不想要这层组织了）。
   */
  static async deleteGroup(context: Context, id: string): Promise<void> {
    const group = await appContainer().regexCast.getGroup(context, id);
    if (group === undefined) {
      return;
    }
    await appContainer().regexCast.moveRulesOutOfGroup(context, id, group.parentId);
    await appContainer().regexCast.moveChildGroupsOutOfGroup(context, id, group.parentId);
    await appContainer().regexCast.deleteGroupById(context, id);
  }

  // ===== 名字索引（给列表副标题与导入导出用） =====

  /**
   * 本机的「id → 名字」两套索引（上游 `names()`）：
   * 池名 = 角色声音池 + 背景音乐池；条目名 = 音色 + 配乐。
   */
  static async names(context: Context): Promise<RegexCastNames> {
    const poolNames: Map<string, string> = new Map<string, string>();
    const itemNames: Map<string, string> = new Map<string, string>();
    const voicePools = await appContainer().voicePool.getAll(context);
    for (let index = 0; index < voicePools.length; index++) {
      const pool = voicePools[index];
      if (pool !== undefined) {
        poolNames.set(pool.id, pool.name);
      }
    }
    const bgmPools = await appContainer().bgmPool.getPools(context);
    for (let index = 0; index < bgmPools.length; index++) {
      const pool = bgmPools[index];
      if (pool !== undefined) {
        poolNames.set(pool.id, pool.name);
      }
    }
    const voices = appContainer().readAloudVoice.getAll();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined) {
        itemNames.set(voice.id, voice.displayName);
      }
    }
    const tracks = await appContainer().bgmPool.getAll(context);
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track !== undefined) {
        itemNames.set(track.id, track.name);
      }
    }
    return { poolNames: poolNames, itemNames: itemNames };
  }

  /** 这条规则行的副标题（上游 `RegexCastRuleViewModel.summaryOf`）。 */
  static summaryOf(rule: RegexCastRule, names: RegexCastNames): string {
    const isBgm = rule.poolKind === REGEX_CAST_POOL_BGM;
    const itemName = rule.itemId.length > 0 ? names.itemNames.get(rule.itemId) : undefined;
    const poolName = rule.poolId.length > 0 ? names.poolNames.get(rule.poolId) : undefined;
    const itemLabel = itemName === undefined || itemName.length === 0 ? '池内随机' : itemName;
    const poolLabel = poolName === undefined || poolName.length === 0 ? '' : poolName;
    const action = isBgm ? `播放「${itemLabel}」（${poolLabel}），这几个字不念，走第三条音轨` :
      `由「${itemLabel}」念（${poolLabel}）`;
    let summary = `命中「${rule.pattern}」→ ${action}`;
    if (!isBgm && rule.voiceEffect.trim().length > 0) {
      summary = summary + `·变声「${rule.voiceEffect}」`;
    }
    return summary;
  }

  // ===== 朗读侧：规则 → 可执行效果 =====

  /** 这本书是否有启用的规则（上游 `hasRulesFor`）。 */
  static async hasRulesFor(context: Context, bookName: string,
    bookOrigin: string): Promise<boolean> {
    const rules = await appContainer().regexCast.findEnabledForBook(context, bookName, bookOrigin);
    return rules.length > 0;
  }

  /**
   * 把这本书启用的规则编成可执行效果（上游 `effectsFor(book)`）。
   *
   * 跳过与记录：
   * - 所属分组停用（含父级停用）→ 整条跳过；
   * - `pattern` 为空 → 跳过（空匹配会把全文切成零碎片段）；
   * - 声音目标解不出来（池或条目已被删）→ 跳过并记一条 `RegexCastSkip`，
   *   与上游「解不出就 AppLog.put 记一行并跳过」一致，不静默改行为。
   */
  static async effectsFor(context: Context, bookName: string, bookOrigin: string): Promise<RegexCastEffects> {
    // 音色可用性判定读的是仓储缓存快照（`ReadAloudVoiceRepository.getAll`），
    // 缓存没填时所有「换音色」规则都会被判成「音色目标在本机找不到」而静默跳过。
    // 朗读链路里 `effectsFor` 可能早于 `buildCueQueue` 那次 load 被调用，所以这里显式刷一次，
    // 不把「谁先 load」这种调用顺序当成隐式前提。
    await appContainer().readAloudVoice.load(context);
    const groups = await RegexCastStore.listGroups(context);
    const usableById = RegexCastStore.usableByGroupId(groups);
    const rules = await appContainer().regexCast.findEnabledForBook(context, bookName, bookOrigin);
    const effects: RegexCastEffect[] = [];
    const skipped: RegexCastSkip[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) {
        continue;
      }
      if (rule.groupId.length > 0) {
        const usable = usableById.get(rule.groupId);
        if (usable !== undefined && !usable) {
          continue;
        }
      }
      const compiled = RegexCastStore.compile(rule.pattern, rule.useRegex);
      if (compiled === undefined) {
        continue;
      }
      if (rule.poolKind === REGEX_CAST_POOL_BGM) {
        const soundPath = await RegexCastStore.resolveTrack(context, rule);
        if (soundPath === undefined) {
          skipped.push({
            ruleName: rule.name.length > 0 ? rule.name : rule.pattern,
            pattern: rule.pattern,
            reason: '配乐目标在本机找不到'
          });
          continue;
        }
        effects.push({
          label: rule.name.length > 0 ? rule.name : rule.pattern,
          pattern: compiled,
          voiceId: undefined,
          soundPath: soundPath,
          voiceEffect: ''
        });
        continue;
      }
      const voiceId = await RegexCastStore.resolveVoice(context, rule);
      if (voiceId === undefined) {
        skipped.push({
          ruleName: rule.name.length > 0 ? rule.name : rule.pattern,
          pattern: rule.pattern,
          reason: '音色目标在本机找不到'
        });
        continue;
      }
      effects.push({
        label: rule.name.length > 0 ? rule.name : rule.pattern,
        pattern: compiled,
        voiceId: voiceId,
        soundPath: undefined,
        voiceEffect: rule.voiceEffect.trim()
      });
    }
    return { effects: effects, skipped: skipped };
  }

  /**
   * 编译匹配器（上游 `compile(pattern, useRegex): Regex?`）。
   *
   * 空串返回 `undefined`；正则编译不过就退回字面量匹配——
   * 用户把 `(` 这类字符当普通文字敲是很常见的事，直接丢规则反而更难排查。
   */
  static compile(pattern: string, useRegex: boolean): RegExp | undefined {
    if (pattern.length === 0) {
      return undefined;
    }
    if (useRegex) {
      try {
        return new RegExp(pattern, 'g');
      } catch (_) {
        return new RegExp(RegexCastStore.escapeRegExp(pattern), 'g');
      }
    }
    return new RegExp(RegexCastStore.escapeRegExp(pattern), 'g');
  }

  /** 字面量匹配的转义（对应上游 `Regex.escape`）。 */
  private static escapeRegExp(text: string): string {
    return text.replace(new RegExp('[.*+?^${}()|[\\]\\\\]', 'g'), '\\$&');
  }

  /** 解析配乐目标（上游 `resolveTrack`）：池内启用、文件还在的配乐里随机一条。 */
  private static async resolveTrack(context: Context,
    rule: RegexCastRule): Promise<string | undefined> {
    const tracks = await appContainer().bgmPool.getAll(context);
    const byId: Map<string, BgmTrack> = new Map<string, BgmTrack>();
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track !== undefined) {
        byId.set(track.id, track);
      }
    }
    const usable = (track: BgmTrack | undefined): boolean => {
      if (track === undefined || !track.enabled || track.path.length === 0) {
        return false;
      }
      try {
        return fileIoAccessible(track.path);
      } catch (_) {
        return false;
      }
    };
    if (rule.itemId.length > 0) {
      const direct = byId.get(rule.itemId);
      return usable(direct) ? direct?.path : undefined;
    }
    if (rule.poolId.length === 0) {
      return undefined;
    }
    const members = await appContainer().bgmPool.getMembers(context, rule.poolId);
    const candidates: string[] = [];
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined || !member.enabled) {
        continue;
      }
      const track = byId.get(member.trackId);
      if (usable(track) && track !== undefined) {
        candidates.push(track.path);
      }
    }
    if (candidates.length === 0) {
      return undefined;
    }
    return candidates[Math.floor(Math.random() * candidates.length)];
  }

  /** 解析音色目标（上游 `resolveVoice`）：`itemId` 非空直接用，否则池内启用成员里随机。 */
  private static async resolveVoice(context: Context,
    rule: RegexCastRule): Promise<string | undefined> {
    const voices = appContainer().readAloudVoice.getAll();
    const byId: Map<string, boolean> = new Map<string, boolean>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined) {
        byId.set(voice.id, !voice.excluded);
      }
    }
    if (rule.itemId.length > 0) {
      return byId.get(rule.itemId) === true ? rule.itemId : undefined;
    }
    if (rule.poolId.length === 0) {
      return undefined;
    }
    const members = await appContainer().voicePool.getMembers(context, rule.poolId);
    const candidates: string[] = [];
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined || !member.enabled) {
        continue;
      }
      if (byId.get(member.voiceId) === true) {
        candidates.push(member.voiceId);
      }
    }
    if (candidates.length === 0) {
      return undefined;
    }
    return candidates[Math.floor(Math.random() * candidates.length)];
  }

  /**
   * 变声器预设名是否可用（给界面下拉用）。
   *
   * 空串表示「不变声」，恒可用；非空必须能在启用预设里找到
   * （与上游 `VoiceEffectStore.usableName` 同口径）。
   */
  static async usableEffect(context: Context, name: string): Promise<boolean> {
    if (name.length === 0) {
      return true;
    }
    const usable = await VoiceEffectStore.usableName(context, name);
    return usable.length > 0;
  }

  private static newGroupId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }
}

/** 文件是否可访问（配乐可播判定用，与 `BgmPoolStore.playableTracksOfPool` 同口径）。 */
function fileIoAccessible(path: string): boolean {
  try {
    fileIo.accessSync(path);
    return true;
  } catch (_) {
    return false;
  }
}

/** `names()` 的返回结构：池名与条目名两套 id → 名字索引。 */
export interface RegexCastNames {
  poolNames: Map<string, string>;
  itemNames: Map<string, string>;
}

/** `effectsFor()` 的返回结构：可执行效果 + 被跳过的规则说明。 */
export interface RegexCastEffects {
  effects: RegexCastEffect[];
  skipped: RegexCastSkip[];
}
