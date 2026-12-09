import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import {
  REGEX_CAST_POOL_BGM,
  REGEX_CAST_POOL_ROLE,
  RegexCastGroup,
  RegexCastRepository,
  RegexCastRule
} from '../../data/repository/RegexCastRepository';
import { BgmPoolRepository, BgmTrack } from '../../data/repository/BgmPoolRepository';
import { VoicePoolRepository, VoicePool } from '../../data/repository/VoicePoolRepository';
import { ReadAloudVoiceRepository } from '../../data/repository/ReadAloudVoiceRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { RegexCastStore } from './RegexCastStore';
import { appContainer } from '../../di/AppContainer';

/**
 * 正则角色的 JSON 导入导出，逐条对应上游
 * `help/readaloud/cast/RegexCastTransfer.kt`（315 行）。
 *
 * 两条关键口径（上游注释里写明了原因，这里照抄）：
 * - **声音目标只写名字不写 id**。`poolId` / `itemId` 都是本机 UUID，换设备就指不到；
 *   而池名在本机唯一（`voice_pools.name`、`bgm_pools.name`、`bgm_tracks.name` 都有唯一索引），
 *   所以文件里存 `poolName` / `itemName`，导入时按名字回查本机 id。
 * - **音色名不唯一**。`ReadAloudVoice.displayName` 允许重名，所以导入时优先取
 *   「本机能在这个池里找到的同名音色」，找不到才退回全局同名第一个。
 *
 * 分组用文件内 id 串树（`groups[].id` ↔ `rules[].groupId`），落库时一律换新 UUID；
 * 规则以 `name` + `pattern` 判重，已存在的跳过（不覆盖用户改过的行）。
 */

/** 包标识，与上游 `KIND` 逐字一致；不是这个串就不认。 */
const REGEX_CAST_KIND: string = 'legado-regex-cast';
/** 格式版本，与上游 `VERSION` 一致。 */
const REGEX_CAST_VERSION: number = 1;
/** 导出文件名，与上游 `exporter.launch("regex_cast_rules.json")` 一致。 */
const REGEX_CAST_FILE_NAME: string = 'regex_cast_rules.json';

/** 导入/导出的结果摘要（上游 `Summary`）。 */
export interface RegexCastTransferSummary {
  rules: number;
  groups: number;
  unresolvedTargets: number;
  existingRules: number;
}

/** 文件里的分组条目（上游 `GroupDto`）：`id` 只在文件内部有效。 */
interface TransferGroup {
  id: string;
  name: string;
  parentId: string;
  order: number;
  enabled: boolean;
}

/** 文件里的规则条目（上游 `RuleDto`）：声音目标只写名字。 */
interface TransferRule {
  name: string;
  pattern: string;
  useRegex: boolean;
  poolKind: string;
  voiceEffect: string;
  groupId: string;
  order: number;
  enabled: boolean;
  scope: string | undefined;
  excludeScope: string | undefined;
  poolName: string | undefined;
  itemName: string | undefined;
}

/** 文件根结构（上游 `Payload`）。 */
interface TransferPayload {
  kind: string;
  version: number;
  exportedAt: number;
  groups: TransferGroup[];
  rules: TransferRule[];
}

/** 本机可解析的声音目标索引（上游 `readLocalTargets()`）。 */
interface LocalTargets {
  voiceIdsByName: Map<string, string[]>;
  rolePoolIds: Map<string, string>;
  bgmPoolIds: Map<string, string>;
  trackIds: Map<string, string>;
}

/**
 * 选一个正则角色 JSON 文件，只返回 uri；读内容交给 [readTextFromUri]。
 *
 * 拆成两步是为了对齐上游的分工：上游页面拿到 uri 后发 `ImportFrom(uri)`，
 * 由 ViewModel 去读文件、解析、合并。本地保持同一分工——页面只管弹选择器，
 * 读盘与合并都在容器侧。
 */
export async function pickRegexCastUri(context: Context): Promise<string | undefined> {
  const options = new picker.DocumentSelectOptions();
  options.fileSuffixFilters = ['正则角色|.json', 'JSON 文件|.json'];
  options.maxSelectNumber = 1;
  try {
    const uris = await new picker.DocumentViewPicker(context).select(options);
    return uris[0];
  } catch (error) {
    console.error(`[RegexCastTransfer] 选择文件失败: ${error}`);
    return undefined;
  }
}

/** 让用户选保存位置，只返回 uri；写内容交给 [writeTextToUri]。 */
export async function pickRegexCastSaveUri(context: Context): Promise<string | undefined> {
  const options = new picker.DocumentSaveOptions();
  options.newFileNames = [REGEX_CAST_FILE_NAME];
  options.fileSuffixChoices = ['正则角色|.json'];
  try {
    const uris = await new picker.DocumentViewPicker(context).save(options);
    return uris[0];
  } catch (error) {
    console.error(`[RegexCastTransfer] 选择保存位置失败: ${error}`);
    return undefined;
  }
}

/** 读出已选 uri 的文本。读失败或空文件返回 undefined（上游 `openInputStream(uri)` 的对应物）。 */
export async function readTextFromUri(uri: string): Promise<string | undefined> {
  try {
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(file.fd).size;
      if (size <= 0) {
        return undefined;
      }
      const buffer = new ArrayBuffer(size);
      const read = fileIo.readSync(file.fd, buffer);
      const bytes = new Uint8Array(buffer.slice(0, read));
      return new util.TextDecoder('utf-8').decodeToString(bytes);
    } finally {
      fileIo.closeSync(file);
    }
  } catch (error) {
    console.error(`[RegexCastTransfer] 读取文件失败: ${error}`);
    return undefined;
  }
}

/** 把文本覆盖写进已选好的 uri（上游 `openOutputStream(uri)`）。成功返回 true。 */
export async function writeTextToUri(uri: string, text: string): Promise<boolean> {
  try {
    // 上游是 `openOutputStream(uri)`，语义为「截断或新建」，
    // 所以这里必须带 CREATE：选择器给回来的 uri 在个别机型上并不预先建文件。
    const file = fileIo.openSync(uri,
      fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, text);
    } finally {
      fileIo.closeSync(file);
    }
    return true;
  } catch (error) {
    console.error(`[RegexCastTransfer] 写文件失败: ${error}`);
    return false;
  }
}

/** 把本机全部规则与分组序列化成 JSON（上游 `exportJson()`）。 */
export async function exportRegexCastJson(context: Context): Promise<string> {
  const groups = await appContainer().regexCast.getGroups(context);
  const rules = await appContainer().regexCast.all(context);
  const names = await RegexCastStore.names(context);
  const groupDtos: TransferGroup[] = [];
  for (let index = 0; index < groups.length; index++) {
    const group = groups[index];
    if (group === undefined) {
      continue;
    }
    groupDtos.push({
      id: group.id,
      name: group.name,
      parentId: group.parentId,
      order: group.order,
      enabled: group.enabled
    });
  }
  const ruleDtos: TransferRule[] = [];
  for (let index = 0; index < rules.length; index++) {
    const rule = rules[index];
    if (rule === undefined) {
      continue;
    }
    // 空串一律写 null：文件里「没设置」与「设成空」应当可区分，与上游 ifBlank { null } 一致。
    const voiceEffect = rule.voiceEffect.trim().length > 0 ? rule.voiceEffect.trim() : undefined;
    const poolName = rule.poolId.length > 0 ? names.poolNames.get(rule.poolId) : undefined;
    const itemName = rule.itemId.length > 0 ? names.itemNames.get(rule.itemId) : undefined;
    ruleDtos.push({
      name: rule.name,
      pattern: rule.pattern,
      useRegex: rule.useRegex,
      poolKind: rule.poolKind,
      voiceEffect: voiceEffect === undefined ? '' : voiceEffect,
      groupId: rule.groupId,
      order: rule.order,
      enabled: rule.enabled,
      scope: rule.scope,
      excludeScope: rule.excludeScope,
      poolName: poolName,
      itemName: itemName
    });
  }
  const payload: TransferPayload = {
    kind: REGEX_CAST_KIND,
    version: REGEX_CAST_VERSION,
    exportedAt: Date.now(),
    groups: groupDtos,
    rules: ruleDtos
  };
  return JSON.stringify(payload);
}

/**
 * 把 JSON 里的规则与分组并进本机（上游 `importJson(text)`）。
 *
 * 只增不删：分组同父同名复用、规则同 name + pattern 跳过，
 * 声音目标按名字回查本机 id，回查不到就记 `unresolvedTargets` 并把该字段留空
 * （规则本身仍然导入，用户可以在界面上手动补目标）。
 */
export async function importRegexCastJson(context: Context,
  text: string): Promise<RegexCastTransferSummary> {
  let parsed: Object | null = null;
  try {
    parsed = JSON.parse(text) as Object;
  } catch (error) {
    throw new Error('不是本软件导出的正则角色文件');
  }
  if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
    throw new Error('不是本软件导出的正则角色文件');
  }
  const root = parsed as Record<string, Object>;
  if (!Object.keys(root).includes('rules')) {
    throw new Error('不是本软件导出的正则角色文件');
  }
  const kindValue = root['kind'];
  if (typeof kindValue !== 'string' || kindValue !== REGEX_CAST_KIND) {
    throw new Error('不是本软件导出的正则角色文件');
  }
  const groupsRaw = root['groups'];
  const rulesRaw = root['rules'];
  const groupDtos: TransferGroup[] = [];
  if (Array.isArray(groupsRaw)) {
    const list = groupsRaw as Object[];
    for (let index = 0; index < list.length; index++) {
      const dto = readGroup(list[index]);
      if (dto !== undefined) {
        groupDtos.push(dto);
      }
    }
  }
  const ruleDtos: TransferRule[] = [];
  if (Array.isArray(rulesRaw)) {
    const list = rulesRaw as Object[];
    for (let index = 0; index < list.length; index++) {
      const dto = readRule(list[index]);
      if (dto !== undefined) {
        ruleDtos.push(dto);
      }
    }
  }
  const targets = await readLocalTargets(context);
  const groupMap = await importGroups(context, groupDtos);
  const localRules = await appContainer().regexCast.all(context);
  let nextOrder = 1;
  const taken: Set<string> = new Set<string>();
  for (let index = 0; index < localRules.length; index++) {
    const rule = localRules[index];
    if (rule === undefined) {
      continue;
    }
    taken.add(`${rule.name}\u0001${rule.pattern}`);
    if (rule.order >= nextOrder) {
      nextOrder = rule.order + 1;
    }
  }
  let rulesAdded = 0;
  let unresolved = 0;
  let existing = 0;
  const now = Date.now();
  for (let index = 0; index < ruleDtos.length; index++) {
    const dto = ruleDtos[index];
    if (dto === undefined) {
      continue;
    }
    const pattern = dto.pattern.trim();
    if (pattern.length === 0) {
      continue;
    }
    const key = `${dto.name}\u0001${dto.pattern}`;
    if (taken.has(key)) {
      existing++;
      continue;
    }
    taken.add(key);
    const isBgm = dto.poolKind === REGEX_CAST_POOL_BGM;
    const poolKind = isBgm ? REGEX_CAST_POOL_BGM : REGEX_CAST_POOL_ROLE;
    let poolId = '';
    if (dto.poolName !== undefined && dto.poolName.length > 0) {
      const found = isBgm ? targets.bgmPoolIds.get(dto.poolName) : targets.rolePoolIds.get(dto.poolName);
      if (found !== undefined) {
        poolId = found;
      } else {
        unresolved++;
      }
    }
    let itemId = '';
    if (dto.itemName !== undefined && dto.itemName.length > 0) {
      if (isBgm) {
        const found = targets.trackIds.get(dto.itemName);
        if (found !== undefined) {
          itemId = found;
        } else {
          unresolved++;
        }
      } else {
        const candidates = targets.voiceIdsByName.get(dto.itemName);
        if (candidates !== undefined && candidates.length > 0) {
          // 音色名不唯一：优先取「在这个池里」的那个，找不到才退回全局第一个。
          let picked = candidates[0];
          if (poolId.length > 0) {
            const members = await appContainer().voicePool.getMembers(context, poolId);
            for (let cursor = 0; cursor < candidates.length; cursor++) {
              const candidate = candidates[cursor];
              let hit = false;
              for (let m = 0; m < members.length; m++) {
                const member = members[m];
                if (member !== undefined && member.voiceId === candidate) {
                  hit = true;
                  break;
                }
              }
              if (hit) {
                picked = candidate;
                break;
              }
            }
          }
          itemId = picked;
        } else {
          unresolved++;
        }
      }
    }
    const voiceEffect = isBgm ? '' : dto.voiceEffect.trim().substring(0, 24);
    const rule: RegexCastRule = {
      id: 0,
      name: dto.name,
      pattern: dto.pattern,
      useRegex: dto.useRegex,
      poolKind: poolKind,
      poolId: poolId,
      itemId: itemId,
      voiceEffect: voiceEffect,
      groupId: groupMap.get(dto.groupId) === undefined ? '' : groupMap.get(dto.groupId) as string,
      enabled: dto.enabled,
      order: nextOrder,
      scope: nullableText(dto.scope),
      excludeScope: nullableText(dto.excludeScope),
      createdAt: now,
      updatedAt: now
    };
    nextOrder++;
    await appContainer().regexCast.insert(context, rule);
    rulesAdded++;
  }
  return {
    rules: rulesAdded,
    groups: groupMap.size,
    unresolvedTargets: unresolved,
    existingRules: existing
  };
}

/**
 * 分组落库（上游 `importGroups`），返回「文件内 id → 本机 id」映射。
 *
 * 父级可能排在子级后面，所以反复扫到一轮插不进任何行为止；
 * 父级最终落不了的挂未分组。同父同名复用本机节点——
 * `(parentId, name)` 是唯一索引，另起 UUID 会 REPLACE 掉用户那一行。
 */
async function importGroups(context: Context,
  dtos: TransferGroup[]): Promise<Map<string, string>> {
  const result: Map<string, string> = new Map<string, string>();
  if (dtos.length === 0) {
    return result;
  }
  const library = await appContainer().regexCast.getGroups(context);
  const byParentName: Map<string, string> = new Map<string, string>();
  for (let index = 0; index < library.length; index++) {
    const group = library[index];
    if (group !== undefined) {
      byParentName.set(`${group.parentId}\u0001${group.name}`, group.id);
    }
  }
  const pending: TransferGroup[] = [];
  for (let index = 0; index < dtos.length; index++) {
    const dto = dtos[index];
    if (dto !== undefined) {
      pending.push(dto);
    }
  }
  let progress = true;
  while (progress && pending.length > 0) {
    progress = false;
    for (let index = pending.length - 1; index >= 0; index--) {
      const dto = pending[index];
      if (dto === undefined) {
        continue;
      }
      let localParent = '';
      if (dto.parentId.length > 0) {
        const mapped = result.get(dto.parentId);
        if (mapped === undefined) {
          // 父级还没落地，下一轮再说。
          continue;
        }
        localParent = mapped;
      }
      const key = `${localParent}\u0001${dto.name}`;
      const existing = byParentName.get(key);
      if (existing !== undefined) {
        result.set(dto.id, existing);
      } else {
        const created = await RegexCastStore.createGroup(context, dto.name, localParent);
        if (created === undefined) {
          // 名字被 trim 成空串，直接丢弃这条。
          result.set(dto.id, '');
        } else {
          result.set(dto.id, created);
          byParentName.set(key, created);
        }
      }
      pending.splice(index, 1);
      progress = true;
    }
  }
  // 剩下的都是父级落不了地的，挂未分组。
  for (let index = 0; index < pending.length; index++) {
    const dto = pending[index];
    if (dto === undefined) {
      continue;
    }
    const created = await RegexCastStore.createGroup(context, dto.name, '');
    result.set(dto.id, created === undefined ? '' : created);
  }
  return result;
}

/** 读本机声音目标索引（上游 `readLocalTargets()`）。 */
async function readLocalTargets(context: Context): Promise<LocalTargets> {
  const voiceIdsByName: Map<string, string[]> = new Map<string, string[]>();
  const voices: ReadAloudVoice[] = appContainer().readAloudVoice.getAll();
  for (let index = 0; index < voices.length; index++) {
    const voice = voices[index];
    if (voice === undefined) {
      continue;
    }
    const list = voiceIdsByName.get(voice.displayName);
    if (list === undefined) {
      voiceIdsByName.set(voice.displayName, [voice.id]);
    } else {
      list.push(voice.id);
    }
  }
  const rolePoolIds: Map<string, string> = new Map<string, string>();
  const voicePools: VoicePool[] = await appContainer().voicePool.getAll(context);
  for (let index = 0; index < voicePools.length; index++) {
    const pool = voicePools[index];
    if (pool !== undefined) {
      rolePoolIds.set(pool.name, pool.id);
    }
  }
  const bgmPoolIds: Map<string, string> = new Map<string, string>();
  const bgmPools = await appContainer().bgmPool.getPools(context);
  for (let index = 0; index < bgmPools.length; index++) {
    const pool = bgmPools[index];
    if (pool !== undefined) {
      bgmPoolIds.set(pool.name, pool.id);
    }
  }
  const trackIds: Map<string, string> = new Map<string, string>();
  const tracks: BgmTrack[] = await appContainer().bgmPool.getAll(context);
  for (let index = 0; index < tracks.length; index++) {
    const track = tracks[index];
    if (track !== undefined) {
      trackIds.set(track.name, track.id);
    }
  }
  return {
    voiceIdsByName: voiceIdsByName,
    rolePoolIds: rolePoolIds,
    bgmPoolIds: bgmPoolIds,
    trackIds: trackIds
  };
}

/** 读一条分组条目；字段缺失按上游默认值兜底（id/name 都空视为无效条目）。 */
function readGroup(value: Object | undefined): TransferGroup | undefined {
  if (value === undefined || value === null || typeof value !== 'object' || Array.isArray(value)) {
    return undefined;
  }
  const record = value as Record<string, Object>;
  const id = readString(record, 'id');
  const name = readString(record, 'name');
  if (id.length === 0 || name.length === 0) {
    return undefined;
  }
  return {
    id: id,
    name: name,
    parentId: readString(record, 'parentId'),
    order: readNumber(record, 'order'),
    enabled: readBoolean(record, 'enabled', true)
  };
}

/** 读一条规则条目；`pattern` 为空视为无效（空匹配会把全文切成碎片）。 */
function readRule(value: Object | undefined): TransferRule | undefined {
  if (value === undefined || value === null || typeof value !== 'object' || Array.isArray(value)) {
    return undefined;
  }
  const record = value as Record<string, Object>;
  const pattern = readString(record, 'pattern');
  if (pattern.length === 0) {
    return undefined;
  }
  const poolKind = readString(record, 'poolKind');
  return {
    name: readString(record, 'name'),
    pattern: pattern,
    useRegex: readBoolean(record, 'useRegex', true),
    poolKind: poolKind === REGEX_CAST_POOL_BGM ? REGEX_CAST_POOL_BGM : REGEX_CAST_POOL_ROLE,
    voiceEffect: readString(record, 'voiceEffect'),
    groupId: readString(record, 'groupId'),
    order: readNumber(record, 'order'),
    enabled: readBoolean(record, 'enabled', true),
    scope: readOptionalString(record, 'scope'),
    excludeScope: readOptionalString(record, 'excludeScope'),
    poolName: readOptionalString(record, 'poolName'),
    itemName: readOptionalString(record, 'itemName')
  };
}

/** 字符串字段；缺失或类型不对一律当空串（上游 `orEmpty()`）。 */
function readString(record: Record<string, Object>, key: string): string {
  const value = record[key];
  return typeof value === 'string' ? value : '';
}

/** 可空字符串字段；缺失、类型不对或 trim 后为空都返回 undefined。 */
function readOptionalString(record: Record<string, Object>, key: string): string | undefined {
  const value = record[key];
  if (typeof value !== 'string') {
    return undefined;
  }
  return nullableText(value);
}

/** 数字字段；缺失或非有限数返回 0。 */
function readNumber(record: Record<string, Object>, key: string): number {
  const value = record[key];
  return typeof value === 'number' && Number.isFinite(value) ? value : 0;
}

/** 布尔字段；缺失返回兜底值。 */
function readBoolean(record: Record<string, Object>, key: string, fallback: boolean): boolean {
  const value = record[key];
  return typeof value === 'boolean' ? value : fallback;
}

/** `trim` 后为空归 undefined（上游 `nullableText`）。 */
function nullableText(text: string | undefined): string | undefined {
  if (text === undefined) {
    return undefined;
  }
  const trimmed = text.trim();
  return trimmed.length > 0 ? trimmed : undefined;
}
