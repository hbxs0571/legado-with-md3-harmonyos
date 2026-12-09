import { preferences } from '@kit.ArkData';
import {
  GroupSlot,
  PoolSlot,
  VoicePool,
  VoicePoolGroup,
  VoicePoolMember,
  VoicePoolRepository
} from '../../data/repository/VoicePoolRepository';
import {
  CastGroupRow,
  CastMemberRow,
  CastPoolDetail,
  CastPoolRow,
  castGroupRow,
  castMemberRow,
  castPoolRow,
  poolUsable
} from './CastPoolModels';
import { ReadAloudVoiceRepository } from '../../data/repository/ReadAloudVoiceRepository';
import {
  READ_ALOUD_VOICE_ENGINE_CLOUD,
  READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM,
  ReadAloudVoice
} from '../../model/ReadAloudVoice';
import { CloudTtsEngineRepository } from '../../data/repository/CloudTtsEngineRepository';
import { HttpTtsRepository } from '../../data/repository/HttpTtsRepository';
import { BookRepository } from '../../data/repository/BookRepository';
import { Book } from '../../model/Book';
import { CastCharacterRepository, ChapterRoleAssignmentRepository } from '../../data/repository/CastRepository';
import { appContainer } from '../../di/AppContainer';

/**
 * 角色声音池：种子、分组树、增删改与查询。
 *
 * 对齐上游 `help/readaloud/cast/VoicePoolStore.kt`（525 行）：
 * - 偏好名与两个幂等标记 `cast_prefs` / `voicePoolsSeeded` / `voicePoolGroupsSeeded` 逐字照抄，
 *   这样 Android 备份里的池配置能直接读回来；
 * - 分组是**可嵌套实体**（`voice_pool_groups.parentId` 指回本表，空串 = 根层），行为等同文件夹；
 *   池只靠 `groupId` 归属，`groupName` 是给备份/兼容读取保留的显示路径快照，写操作后由
 *   `syncGroupPaths()` 刷新；
 * - 成员计数**只按还在的音色算**（`!excluded`），否则会出现 (4/4) 却列不出成员的情况；
 * - 拖拽排序松手才落库，落库走 `saveSlots()` 的事务。
 */
export const VOICE_POOL_PREFS_NAME: string = 'cast_prefs';
export const VOICE_POOL_KEY_SEEDED: string = 'voicePoolsSeeded';
export const VOICE_POOL_KEY_GROUPS_SEEDED: string = 'voicePoolGroupsSeeded';
export const VOICE_POOL_MAX_NAME: number = 12;
export const VOICE_POOL_MAX_GROUP_NAME: number = 12;
export const VOICE_POOL_GROUP_SEPARATOR: string = '/';
export const VOICE_POOL_SYSTEM_ENGINE_PREFIX: string = 'system:';

/** 上游 `ReadAloudVoice.MANAGED_BY_CONFIGURED_TTS`：本地模型文件没有导出这个常量，按字面量对齐。 */
const MANAGED_BY_CONFIGURED_TTS: string = 'configured_tts';

/** 上游 `BookCharacterProfile.ALL_VOICE_AGE_BANDS`：老数据把年龄段枚举存进了池字段。 */
const VOICE_AGE_BANDS: string[] = ['child', 'teen', 'young_adult', 'adult', 'elderly', 'unknown'];

/** 上游 `DEFAULT_POOLS`：十三项默认池与它们的旧分组名。 */
export interface VoicePoolDefault {
  name: string;
  group: string;
}

export const VOICE_POOL_DEFAULTS: VoicePoolDefault[] = [
  { name: '男童', group: '男' },
  { name: '男少年', group: '男' },
  { name: '男青年', group: '男' },
  { name: '男中年', group: '男' },
  { name: '男性老年', group: '男' },
  { name: '失配男', group: '男' },
  { name: '女童', group: '女' },
  { name: '女少女', group: '女' },
  { name: '女青年', group: '女' },
  { name: '女中年', group: '女' },
  { name: '女性老年', group: '女' },
  { name: '失配女', group: '女' },
  { name: '卡通人物', group: '特殊' }
];

/** 上游 `AssignmentRowData`：配音分配页的行。 */
export interface AssignmentRowData {
  characterId: string;
  name: string;
  poolLabel: string;
  voiceName: string;
  bookName: string;
  lineCount: number;
}

/** 主键生成：与 `CastRepository.newCastId()` / `VoicePoolRepository.newPoolId()` 同式。 */
function newPoolStoreId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

export class VoicePoolStore {
  private static store: preferences.Preferences | undefined = undefined;

  private static async prefs(context: Context): Promise<preferences.Preferences> {
    const cached = VoicePoolStore.store;
    if (cached !== undefined) {
      return cached;
    }
    const store = await preferences.getPreferences(context, VOICE_POOL_PREFS_NAME);
    VoicePoolStore.store = store;
    return store;
  }

  /** 上游 `ensureSeeded()`：十三项默认池只种一次，已存在的同名池不覆盖用户改动。 */
  static async ensureSeeded(context: Context): Promise<void> {
    const store = await VoicePoolStore.prefs(context);
    const seeded = await store.get(VOICE_POOL_KEY_SEEDED, false) as boolean;
    if (seeded) {
      return;
    }
    const now = Date.now();
    for (let index = 0; index < VOICE_POOL_DEFAULTS.length; index++) {
      const entry = VOICE_POOL_DEFAULTS[index];
      if (entry === undefined) {
        continue;
      }
      const existing = await appContainer().voicePool.getByName(context, entry.name);
      if (existing !== undefined) {
        continue;
      }
      const pool: VoicePool = {
        id: newPoolStoreId(),
        name: entry.name,
        groupId: '',
        groupName: entry.group,
        order: index,
        enabled: true,
        isDefault: true,
        createdAt: now,
        updatedAt: now
      };
      await appContainer().voicePool.insertIgnore(context, pool);
    }
    await store.put(VOICE_POOL_KEY_SEEDED, true);
    await store.flush();
  }

  /**
   * 上游 `ensureGroups()`：把旧 `groupName` 字符串升级成可嵌套的分组实体，只做一次。
   *
   * 逐级按 `GROUP_SEPARATOR` 拆路径建组（父路径递归），同级 order 递增；池按
   * `compareBy({groupName},{name})` 排序后依次挂到对应分组下。
   */
  static async ensureGroups(context: Context): Promise<void> {
    const store = await VoicePoolStore.prefs(context);
    const done = await store.get(VOICE_POOL_KEY_GROUPS_SEEDED, false) as boolean;
    if (done) {
      return;
    }
    await VoicePoolStore.ensureSeeded(context);
    const groups = await appContainer().voicePool.getGroups(context);
    if (groups.length === 0) {
      const now = Date.now();
      const idByPath: Map<string, string> = new Map<string, string>();
      const pools = await appContainer().voicePool.getAll(context);
      // 先按旧分组名 + 名字排序，保证迁移后的 order 稳定。
      const ordered = pools.slice();
      ordered.sort((left: VoicePool, right: VoicePool): number => {
        if (left.groupName !== right.groupName) {
          return left.groupName < right.groupName ? -1 : 1;
        }
        return left.name < right.name ? -1 : (left.name > right.name ? 1 : 0);
      });
      const nextOrder: Map<string, number> = new Map<string, number>();
      const changed: VoicePool[] = [];
      for (let index = 0; index < ordered.length; index++) {
        const pool = ordered[index];
        if (pool === undefined) {
          continue;
        }
        const groupId = await VoicePoolStore.ensureGroupPath(context, idByPath, pool.groupName, now);
        let order = nextOrder.get(groupId);
        if (order === undefined) {
          order = 0;
        }
        const next = order + 1;
        nextOrder.set(groupId, next);
        if (pool.groupId !== groupId || pool.order !== next) {
          changed.push({
            id: pool.id,
            name: pool.name,
            groupId: groupId,
            groupName: pool.groupName,
            order: next,
            enabled: pool.enabled,
            isDefault: pool.isDefault,
            createdAt: pool.createdAt,
            updatedAt: now
          });
        }
      }
      if (changed.length > 0) {
        await appContainer().voicePool.updatePools(context, changed);
      }
    }
    await store.put(VOICE_POOL_KEY_GROUPS_SEEDED, true);
    await store.flush();
  }

  /** 递归建组：`path` 为空时返回根层 id（空串）。 */
  private static async ensureGroupPath(context: Context, idByPath: Map<string, string>,
    path: string, now: number): Promise<string> {
    if (path.length === 0) {
      return '';
    }
    const cached = idByPath.get(path);
    if (cached !== undefined) {
      return cached;
    }
    const separator = path.lastIndexOf(VOICE_POOL_GROUP_SEPARATOR);
    const parentPath = separator < 0 ? '' : path.substring(0, separator);
    const name = separator < 0 ? path : path.substring(separator + 1);
    let parentId = '';
    if (parentPath.length > 0) {
      parentId = await VoicePoolStore.ensureGroupPath(context, idByPath, parentPath, now);
    }
    const groups = await appContainer().voicePool.getGroups(context);
    const siblings = groups.filter((group: VoicePoolGroup): boolean => group.parentId === parentId);
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling !== undefined && sibling.name === name) {
        idByPath.set(path, sibling.id);
        return sibling.id;
      }
    }
    let maxOrder = 0;
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling !== undefined && sibling.order > maxOrder) {
        maxOrder = sibling.order;
      }
    }
    const id = newPoolStoreId();
    const group: VoicePoolGroup = {
      id: id,
      name: name,
      parentId: parentId,
      order: maxOrder + 1,
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().voicePool.insertGroup(context, group);
    idByPath.set(path, id);
    return id;
  }

  /** 分组 id → 显示路径（根层是空串）。 */
  static async pathByGroupId(context: Context): Promise<Map<string, string>> {
    const groups = await appContainer().voicePool.getGroups(context);
    const idSet: Set<string> = new Set<string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        idSet.add(group.id);
      }
    }
    const byId: Map<string, VoicePoolGroup> = new Map<string, VoicePoolGroup>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        byId.set(group.id, group);
      }
    }
    const result: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      const segments: string[] = [];
      let cursor = group.id;
      let guard = 0;
      while (cursor.length > 0 && guard < 32) {
        const current = byId.get(cursor);
        if (current === undefined) {
          break;
        }
        segments.unshift(current.name);
        cursor = idSet.has(current.parentId) ? current.parentId : '';
        guard++;
      }
      result.set(group.id, segments.join(VOICE_POOL_GROUP_SEPARATOR));
    }
    return result;
  }

  /** 上游 `listGroups()`：孤儿（parentId 不在表里）按根层处理，DFS 产出 depth / path / usable。 */
  static async listGroups(context: Context): Promise<CastGroupRow[]> {
    await VoicePoolStore.ensureGroups(context);
    const groups = await appContainer().voicePool.getGroups(context);
    const idSet: Set<string> = new Set<string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        idSet.add(group.id);
      }
    }
    const byParent: Map<string, VoicePoolGroup[]> = new Map<string, VoicePoolGroup[]>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      const parentKey = idSet.has(group.parentId) ? group.parentId : '';
      const bucket = byParent.get(parentKey);
      if (bucket === undefined) {
        byParent.set(parentKey, [group]);
      } else {
        bucket.push(group);
      }
    }
    byParent.forEach((bucket: VoicePoolGroup[]): void => {
      bucket.sort((left: VoicePoolGroup, right: VoicePoolGroup): number => {
        if (left.order !== right.order) {
          return left.order - right.order;
        }
        return left.name < right.name ? -1 : (left.name > right.name ? 1 : 0);
      });
    });
    const rows: CastGroupRow[] = [];
    VoicePoolStore.walkGroups(byParent, '', 0, '', true, rows);
    return rows;
  }

  private static walkGroups(byParent: Map<string, VoicePoolGroup[]>, parentId: string, depth: number,
    parentPath: string, parentUsable: boolean, out: CastGroupRow[]): void {
    const bucket = byParent.get(parentId);
    if (bucket === undefined) {
      return;
    }
    for (let index = 0; index < bucket.length; index++) {
      const group = bucket[index];
      if (group === undefined) {
        continue;
      }
      const path = parentPath.length === 0 ? group.name : `${parentPath}${VOICE_POOL_GROUP_SEPARATOR}${group.name}`;
      const usable = parentUsable && group.enabled;
      out.push(castGroupRow(group.id, group.name, group.parentId, path, depth, group.order, group.enabled, usable));
      VoicePoolStore.walkGroups(byParent, group.id, depth + 1, path, usable, out);
    }
  }

  /** 上游 `listPools()`：成员计数只按还在的音色算。 */
  static async listPools(context: Context): Promise<CastPoolRow[]> {
    await VoicePoolStore.ensureGroups(context);
    const groups = await VoicePoolStore.listGroups(context);
    const pathByGroup: Map<string, string> = new Map<string, string>();
    const usableByGroup: Map<string, boolean> = new Map<string, boolean>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      pathByGroup.set(group.id, group.path);
      usableByGroup.set(group.id, group.usable);
    }
    const voices = await appContainer().readAloudVoice.getAll();
    const alive: Set<string> = new Set<string>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && !voice.excluded) {
        alive.add(voice.id);
      }
    }
    const members = await appContainer().voicePool.getAllMembers(context);
    const totalByPool: Map<string, number> = new Map<string, number>();
    const enabledByPool: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined || !alive.has(member.voiceId)) {
        continue;
      }
      const total = totalByPool.get(member.poolId);
      totalByPool.set(member.poolId, (total === undefined ? 0 : total) + 1);
      if (member.enabled) {
        const enabled = enabledByPool.get(member.poolId);
        enabledByPool.set(member.poolId, (enabled === undefined ? 0 : enabled) + 1);
      }
    }
    const pools = await appContainer().voicePool.getAll(context);
    const rows: CastPoolRow[] = [];
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool === undefined) {
        continue;
      }
      const total = totalByPool.get(pool.id);
      const enabledCount = enabledByPool.get(pool.id);
      const groupEnabled = usableByGroup.get(pool.groupId);
      rows.push(castPoolRow(
        pool.id,
        pool.name,
        pool.groupId,
        pathByGroup.get(pool.groupId) ?? '',
        pool.order,
        pool.enabled,
        groupEnabled === undefined ? true : groupEnabled,
        pool.isDefault,
        total === undefined ? 0 : total,
        enabledCount === undefined ? 0 : enabledCount,
        ''
      ));
    }
    return rows;
  }

  /** 上游 `poolDetail()`：池 + 成员（含音色名与引擎名）。 */
  static async poolDetail(context: Context, poolId: string): Promise<CastPoolDetail | undefined> {
    await VoicePoolStore.ensureSeeded(context);
    const voices = await appContainer().readAloudVoice.getAll();
    const aliveVoices: ReadAloudVoice[] = [];
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && !voice.excluded) {
        aliveVoices.push(voice);
      }
    }
    const engineNames = await VoicePoolStore.engineNames(context, aliveVoices);
    const members = await appContainer().voicePool.getMembers(context, poolId);
    const memberByVoice: Map<string, VoicePoolMember> = new Map<string, VoicePoolMember>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        memberByVoice.set(member.voiceId, member);
      }
    }
    const pools = await VoicePoolStore.listPools(context);
    let pool: CastPoolRow | undefined = undefined;
    for (let index = 0; index < pools.length; index++) {
      const row = pools[index];
      if (row !== undefined && row.id === poolId) {
        pool = row;
        break;
      }
    }
    if (pool === undefined) {
      return undefined;
    }
    const rows: CastMemberRow[] = [];
    for (let index = 0; index < aliveVoices.length; index++) {
      const voice = aliveVoices[index];
      if (voice === undefined) {
        continue;
      }
      const member = memberByVoice.get(voice.id);
      if (member === undefined) {
        continue;
      }
      rows.push(castMemberRow(voice.id, voice.displayName, engineNames.get(voice.id) ?? '', member.enabled));
    }
    return { pool: pool, members: rows };
  }

  /** 上游 `voiceEngineNames()`：音色 id → 引擎显示名。 */
  static async voiceEngineNames(context: Context): Promise<Map<string, string>> {
    const voices = await appContainer().readAloudVoice.getAll();
    return VoicePoolStore.engineNames(context, voices);
  }

  private static async engineNames(context: Context, voices: ReadAloudVoice[]): Promise<Map<string, string>> {
    const systemNames: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice === undefined) {
        continue;
      }
      if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM && voice.speakerId.length === 0 &&
        voice.managedBy === MANAGED_BY_CONFIGURED_TTS) {
        systemNames.set(voice.engineId, voice.displayName);
      }
    }
    const cloudNames: Map<string, string> = new Map<string, string>();
    const engines = await appContainer().cloudTtsEngine.getAll(context);
    for (let index = 0; index < engines.length; index++) {
      const engine = engines[index];
      if (engine !== undefined) {
        cloudNames.set(engine.id, engine.name);
      }
    }
    const httpNames: Map<string, string> = new Map<string, string>();
    const sources = await appContainer().httpTts.load(context);
    for (let index = 0; index < sources.length; index++) {
      const source = sources[index];
      if (source !== undefined) {
        httpNames.set(source.id.toString(), source.name);
      }
    }
    const result: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice === undefined) {
        continue;
      }
      let name: string | undefined = undefined;
      if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
        const key = voice.engineId.startsWith(VOICE_POOL_SYSTEM_ENGINE_PREFIX)
          ? voice.engineId.substring(VOICE_POOL_SYSTEM_ENGINE_PREFIX.length)
          : voice.engineId;
        name = systemNames.get(key);
      } else if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
        name = cloudNames.get(voice.engineId);
      } else if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
        name = httpNames.get(voice.engineId);
      }
      result.set(voice.id, name === undefined ? voice.engineId : name);
    }
    return result;
  }

  /** 上游 `enabledPoolNames()`：只取 usable 的池名。 */
  static async enabledPoolNames(context: Context): Promise<string[]> {
    const pools = await VoicePoolStore.listPools(context);
    const names: string[] = [];
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && poolUsable(pool)) {
        names.push(pool.name);
      }
    }
    return names;
  }

  /** 上游 `poolNameOrEmpty()`：老数据存的是年龄段枚举，不能替用户编池。 */
  static poolNameOrEmpty(raw: string | undefined): string {
    if (raw === undefined) {
      return '';
    }
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
      return '';
    }
    if (VOICE_AGE_BANDS.indexOf(trimmed) >= 0) {
      return '';
    }
    return trimmed;
  }

  /** 上游 `voicePoolMap()`：音色 id → 所属可用池名集合。 */
  static async voicePoolMap(context: Context): Promise<Map<string, Set<string>>> {
    const pools = await VoicePoolStore.listPools(context);
    const nameByPool: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && poolUsable(pool)) {
        nameByPool.set(pool.id, pool.name);
      }
    }
    const result: Map<string, Set<string>> = new Map<string, Set<string>>();
    if (nameByPool.size === 0) {
      return result;
    }
    const voices = await appContainer().readAloudVoice.getAll();
    const alive: Set<string> = new Set<string>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && !voice.excluded) {
        alive.add(voice.id);
      }
    }
    const members = await appContainer().voicePool.getAllMembers(context);
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined || !member.enabled || !alive.has(member.voiceId)) {
        continue;
      }
      const poolName = nameByPool.get(member.poolId);
      if (poolName === undefined) {
        continue;
      }
      const bucket = result.get(member.voiceId);
      if (bucket === undefined) {
        result.set(member.voiceId, new Set<string>([poolName]));
      } else {
        bucket.add(poolName);
      }
    }
    return result;
  }

  /** 上游 `enabledVoiceIdsOfPool()`：池不存在或停用时返回空。 */
  static async enabledVoiceIdsOfPool(context: Context, poolName: string): Promise<string[]> {
    const pool = await appContainer().voicePool.getByName(context, poolName);
    if (pool === undefined || !pool.enabled) {
      return [];
    }
    const members = await appContainer().voicePool.getMembers(context, pool.id);
    const memberIds: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined && member.enabled) {
        memberIds.add(member.voiceId);
      }
    }
    if (memberIds.size === 0) {
      return [];
    }
    const sources = await appContainer().httpTts.load(context);
    const sourceIds: string[] = [];
    for (let index = 0; index < sources.length; index++) {
      const source = sources[index];
      if (source !== undefined) {
        sourceIds.push(source.id.toString());
      }
    }
    const voices = appContainer().readAloudVoice.getEnabledVoices(sourceIds);
    const result: string[] = [];
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && memberIds.has(voice.id)) {
        result.push(voice.id);
      }
    }
    return result;
  }

  /** 上游 `createPool()`：名字 1..12 字、不能重名。 */
  static async createPool(context: Context, name: string, groupId: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0 || trimmed.length > VOICE_POOL_MAX_NAME) {
      return false;
    }
    await VoicePoolStore.ensureGroups(context);
    const existing = await appContainer().voicePool.getByName(context, trimmed);
    if (existing !== undefined) {
      return false;
    }
    const now = Date.now();
    const paths = await VoicePoolStore.pathByGroupId(context);
    const pool: VoicePool = {
      id: newPoolStoreId(),
      name: trimmed,
      groupId: groupId,
      groupName: paths.get(groupId) ?? '',
      order: await VoicePoolStore.nextPoolOrder(context, groupId),
      enabled: true,
      isDefault: false,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().voicePool.insert(context, pool);
    return true;
  }

  /** 上游 `updatePool()`：换组时重新取该组的末尾 order。 */
  static async updatePool(context: Context, id: string, name: string, groupId: string): Promise<boolean> {
    const pools = await appContainer().voicePool.getAll(context);
    let pool: VoicePool | undefined = undefined;
    for (let index = 0; index < pools.length; index++) {
      const row = pools[index];
      if (row !== undefined && row.id === id) {
        pool = row;
        break;
      }
    }
    if (pool === undefined) {
      return false;
    }
    const trimmed = name.trim();
    if (trimmed.length === 0 || trimmed.length > VOICE_POOL_MAX_NAME) {
      return false;
    }
    const other = await appContainer().voicePool.getByName(context, trimmed);
    if (other !== undefined && other.id !== id) {
      return false;
    }
    const now = Date.now();
    const paths = await VoicePoolStore.pathByGroupId(context);
    const moved = pool.groupId !== groupId;
    const next: VoicePool = {
      id: pool.id,
      name: trimmed,
      groupId: groupId,
      groupName: moved ? (paths.get(groupId) ?? '') : pool.groupName,
      order: moved ? await VoicePoolStore.nextPoolOrder(context, groupId) : pool.order,
      enabled: pool.enabled,
      isDefault: pool.isDefault,
      createdAt: pool.createdAt,
      updatedAt: now
    };
    await appContainer().voicePool.update(context, next);
    return true;
  }

  /** 上游 `nextPoolOrder()`：同组最大 order + 1。 */
  private static async nextPoolOrder(context: Context, groupId: string): Promise<number> {
    const pools = await appContainer().voicePool.getAll(context);
    let maxOrder = 0;
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.groupId === groupId && pool.order > maxOrder) {
        maxOrder = pool.order;
      }
    }
    return maxOrder + 1;
  }

  /** 上游 `deletePool()`：先清成员再删池。 */
  static async deletePool(context: Context, id: string): Promise<void> {
    await appContainer().voicePool.clearMembers(context, id);
    await appContainer().voicePool.deleteById(context, id);
  }

  /** 上游 `setEnabled()`。 */
  static async setEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    const pools = await appContainer().voicePool.getAll(context);
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool === undefined || pool.id !== id) {
        continue;
      }
      const next: VoicePool = {
        id: pool.id,
        name: pool.name,
        groupId: pool.groupId,
        groupName: pool.groupName,
        order: pool.order,
        enabled: enabled,
        isDefault: pool.isDefault,
        createdAt: pool.createdAt,
        updatedAt: Date.now()
      };
      await appContainer().voicePool.update(context, next);
      return;
    }
  }

  /** 上游 `setGroupEnabled()`。 */
  static async setGroupEnabled(context: Context, groupId: string, enabled: boolean): Promise<void> {
    const group = await appContainer().voicePool.getGroup(context, groupId);
    if (group === undefined) {
      return;
    }
    const next: VoicePoolGroup = {
      id: group.id,
      name: group.name,
      parentId: group.parentId,
      order: group.order,
      enabled: enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().voicePool.updateGroups(context, [next]);
  }

  /** 上游 `validGroupName()`：非空、不超 12 字、不含分隔符。 */
  static validGroupName(name: string): boolean {
    return name.length > 0 && name.length <= VOICE_POOL_MAX_GROUP_NAME &&
      name.indexOf(VOICE_POOL_GROUP_SEPARATOR) < 0;
  }

  /** 上游 `createGroup()`：同级不能重名。 */
  static async createGroup(context: Context, name: string, parentId: string): Promise<boolean> {
    const trimmed = name.trim();
    if (!VoicePoolStore.validGroupName(trimmed)) {
      return false;
    }
    await VoicePoolStore.ensureGroups(context);
    const groups = await appContainer().voicePool.getGroups(context);
    const siblings = groups.filter((group: VoicePoolGroup): boolean => group.parentId === parentId);
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling !== undefined && sibling.name === trimmed) {
        return false;
      }
    }
    let maxOrder = 0;
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling !== undefined && sibling.order > maxOrder) {
        maxOrder = sibling.order;
      }
    }
    const now = Date.now();
    const group: VoicePoolGroup = {
      id: newPoolStoreId(),
      name: trimmed,
      parentId: parentId,
      order: maxOrder + 1,
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().voicePool.insertGroup(context, group);
    return true;
  }

  /** 上游 `renameGroup()`：同级重名拒绝，成功后刷新所有池的 groupName 快照。 */
  static async renameGroup(context: Context, groupId: string, newName: string): Promise<boolean> {
    const trimmed = newName.trim();
    if (!VoicePoolStore.validGroupName(trimmed)) {
      return false;
    }
    const group = await appContainer().voicePool.getGroup(context, groupId);
    if (group === undefined) {
      return false;
    }
    const groups = await appContainer().voicePool.getGroups(context);
    for (let index = 0; index < groups.length; index++) {
      const sibling = groups[index];
      if (sibling !== undefined && sibling.parentId === group.parentId && sibling.name === trimmed &&
        sibling.id !== groupId) {
        return false;
      }
    }
    const next: VoicePoolGroup = {
      id: group.id,
      name: trimmed,
      parentId: group.parentId,
      order: group.order,
      enabled: group.enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().voicePool.updateGroups(context, [next]);
    return VoicePoolStore.syncGroupPaths(context);
  }

  /**
   * 上游 `dissolveGroup()`：解散分组时子组上提到父级，池按顺序接在父级已有池之后。
   */
  static async dissolveGroup(context: Context, groupId: string): Promise<boolean> {
    const group = await appContainer().voicePool.getGroup(context, groupId);
    if (group === undefined) {
      return false;
    }
    const now = Date.now();
    const parentId = group.parentId;
    const groups = await appContainer().voicePool.getGroups(context);
    for (let index = 0; index < groups.length; index++) {
      const child = groups[index];
      if (child !== undefined && child.parentId === groupId) {
        await appContainer().voicePool.setGroupParent(context, child.id, parentId, now);
      }
    }
    const pools = await appContainer().voicePool.getAll(context);
    const moved: VoicePool[] = [];
    let order = 0;
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.groupId === groupId && pool.order > order) {
        order = pool.order;
      }
    }
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool === undefined || pool.groupId !== groupId) {
        continue;
      }
      order++;
      moved.push({
        id: pool.id,
        name: pool.name,
        groupId: parentId,
        groupName: pool.groupName,
        order: order,
        enabled: pool.enabled,
        isDefault: pool.isDefault,
        createdAt: pool.createdAt,
        updatedAt: now
      });
    }
    if (moved.length > 0) {
      await appContainer().voicePool.updatePools(context, moved);
    }
    await appContainer().voicePool.deleteGroupById(context, groupId);
    return VoicePoolStore.syncGroupPaths(context);
  }

  /** 上游 `moveGroupToParent()`：禁止挂到自身或子孙（上溯守卫 32 层）。 */
  static async moveGroupToParent(context: Context, groupId: string, parentId: string): Promise<boolean> {
    if (groupId === parentId) {
      return false;
    }
    const group = await appContainer().voicePool.getGroup(context, groupId);
    if (group === undefined) {
      return false;
    }
    if (parentId.length > 0) {
      let cursor = parentId;
      let guard = 0;
      while (cursor.length > 0 && guard < 32) {
        if (cursor === groupId) {
          return false;
        }
        const parent = await appContainer().voicePool.getGroup(context, cursor);
        cursor = parent === undefined ? '' : parent.parentId;
        guard++;
      }
    }
    if (group.parentId === parentId) {
      return true;
    }
    await appContainer().voicePool.setGroupParent(context, groupId, parentId, Date.now());
    return VoicePoolStore.syncGroupPaths(context);
  }

  /** 上游 `movePoolToGroup()`。 */
  static async movePoolToGroup(context: Context, poolId: string, groupId: string): Promise<void> {
    const pools = await appContainer().voicePool.getAll(context);
    let pool: VoicePool | undefined = undefined;
    for (let index = 0; index < pools.length; index++) {
      const row = pools[index];
      if (row !== undefined && row.id === poolId) {
        pool = row;
        break;
      }
    }
    if (pool === undefined || pool.groupId === groupId) {
      return;
    }
    await appContainer().voicePool.setPoolSlot(context, poolId, groupId,
      await VoicePoolStore.nextPoolOrder(context, groupId), Date.now());
    await VoicePoolStore.syncGroupPaths(context);
  }

  /** 上游 `saveSlots()`：拖拽排序松手后一次落库。 */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[]): Promise<void> {
    await appContainer().voicePool.saveSlots(context, poolSlots, groupSlots, Date.now());
    await VoicePoolStore.syncGroupPaths(context);
  }

  /** 上游 `syncGroupPaths()`：把池的 groupName 快照刷成当前分组路径。 */
  static async syncGroupPaths(context: Context): Promise<boolean> {
    const paths = await VoicePoolStore.pathByGroupId(context);
    const pools = await appContainer().voicePool.getAll(context);
    const changed: VoicePool[] = [];
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool === undefined) {
        continue;
      }
      const path = paths.get(pool.groupId) ?? '';
      if (pool.groupName === path) {
        continue;
      }
      changed.push({
        id: pool.id,
        name: pool.name,
        groupId: pool.groupId,
        groupName: path,
        order: pool.order,
        enabled: pool.enabled,
        isDefault: pool.isDefault,
        createdAt: pool.createdAt,
        updatedAt: pool.updatedAt
      });
    }
    if (changed.length > 0) {
      await appContainer().voicePool.updatePools(context, changed);
    }
    return true;
  }

  /** 上游 `setMembers()`：整组覆盖（保留既有成员的启用位）。 */
  static async setMembers(context: Context, poolId: string, voiceIds: Set<string>): Promise<void> {
    await appContainer().voicePool.setMembers(context, poolId, voiceIds);
  }

  /** 上游 `memberVoiceIds()`。 */
  static async memberVoiceIds(context: Context, poolId: string): Promise<Set<string>> {
    const members = await appContainer().voicePool.getMembers(context, poolId);
    const result: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        result.add(member.voiceId);
      }
    }
    return result;
  }

  /** 上游 `setMemberEnabled()`：只改单个成员的启用位，不动其余成员。 */
  static async setMemberEnabled(context: Context, poolId: string, voiceId: string,
    enabled: boolean): Promise<void> {
    await appContainer().voicePool.setMemberEnabled(context, poolId, voiceId, enabled);
  }

  /** 上游 `addMembers()`：返回真正新增的条数。 */
  static async addMembers(context: Context, poolId: string, voiceIds: Set<string>): Promise<number> {
    if (voiceIds.size === 0) {
      return 0;
    }
    const existing = await VoicePoolStore.memberVoiceIds(context, poolId);
    let added = 0;
    const union: Set<string> = new Set<string>();
    existing.forEach((id: string): void => {
      union.add(id);
    });
    voiceIds.forEach((id: string): void => {
      if (!existing.has(id)) {
        added++;
      }
      union.add(id);
    });
    if (added === 0) {
      return 0;
    }
    await appContainer().voicePool.setMembers(context, poolId, union);
    return added;
  }

  /** 上游 `allVoicePairs()`：还在的音色的 (id, 显示名)。 */
  static async allVoicePairs(context: Context): Promise<string[][]> {
    const voices = await appContainer().readAloudVoice.getAll();
    const result: string[][] = [];
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && !voice.excluded) {
        result.push([voice.id, voice.displayName]);
      }
    }
    return result;
  }

  /** 上游 `legacyPoolLabel()`：旧池名迁移映射。 */
  static legacyPoolLabel(label: string): string {
    if (label === '男老年') {
      return '男性老年';
    }
    if (label === '女老年') {
      return '女性老年';
    }
    if (label === '男声') {
      return '失配男';
    }
    if (label === '女声') {
      return '失配女';
    }
    if (label === '中性声') {
      return '卡通人物';
    }
    return label;
  }

  /** 上游 `assignmentRows()`：配音分配页的行（角色 → 池 → 音色 → 本书行数）。 */
  static async assignmentRows(context: Context): Promise<AssignmentRowData[]> {
    const voices = await appContainer().readAloudVoice.getAll();
    const voiceNames: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined) {
        voiceNames.set(voice.id, voice.displayName);
      }
    }
    const characters = await appContainer().castCharacter.getAllGlobal(context);
    const books: Book[] = await appContainer().book.loadImportedBooks(context);
    const bookNames: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book !== undefined) {
        bookNames.set(book.id, book.title);
      }
    }
    // 上游 `VoicePoolStore.kt:499` 是一次取全表再按 characterId 查；
    // 角色 id 是全局唯一的随机串，所以这里同样只查一次，不必按书循环。
    const counts = await appContainer().chapterRoleAssignment.countByCharacter(context);
    const countByCharacter: Map<string, number> = new Map<string, number>();
    for (let cursor = 0; cursor < counts.length; cursor++) {
      const row = counts[cursor];
      if (row !== undefined) {
        countByCharacter.set(row.characterId, row.count);
      }
    }
    const rows: AssignmentRowData[] = [];
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character === undefined) {
        continue;
      }
      const lineCount = countByCharacter.get(character.id) ?? 0;
      rows.push({
        characterId: character.id,
        name: character.name,
        poolLabel: character.poolLabel,
        voiceName: voiceNames.get(character.voiceId) ?? '',
        bookName: bookNames.get(character.bookUrl) ?? '',
        lineCount: lineCount
      });
    }
    return rows;
  }

  /** 上游 `deleteCharacter()`：删角色连带清掉分配行与音色绑定。 */
  static async deleteCharacter(context: Context, characterId: string): Promise<void> {
    const character = await appContainer().castCharacter.getById(context, characterId);
    if (character === undefined) {
      return;
    }
    await appContainer().chapterRoleAssignment.deleteForCharacter(context, character.bookUrl, character.id);
    await appContainer().castCharacter.delete(context, character.id);
  }
}
