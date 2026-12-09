import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import zlib from '@ohos.zlib';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../../model/ReadAloudVoice';
import { speechVoiceId } from '../../model/readaloud/SpeechIdentity';
import { ReadAloudVoiceDao } from '../../data/dao/ReadAloudVoiceDao';
import { VoicePool, VoicePoolGroup, VoicePoolMember } from '../../data/repository/VoicePoolRepository';
import { VoicePoolStore } from './VoicePoolStore';
import { appContainer } from '../../di/AppContainer';

/**
 * 角色声音池的导入导出，逐段对齐上游 `help/readaloud/cast/VoicePoolTransfer.kt`（564 行）。
 *
 * 三种文件格式，落库路径只有两条：
 * - **自有格式**（`voice_pools.json`）：`{kind,version,exportedAt,groups,pools,voices,members}`，
 *   字段名与上游 Room 实体逐字一致，`importJson` 走「同父同名复用分组、池重名并入不动归属、
 *   音色按固定 id 判重」三条只增不删的规矩，同一个文件导两次不会翻倍。
 * - **TTS Server 导出**（JSON 数组）：`parseTtsServer` 解析成池 + 音色预览，
 *   音效与停用条目在解析阶段就剔掉；落库由 `applyTtsServer` 完成（根分组 → 可选子分组 → 池 → 音色）。
 * - **multitts 导出**（zip 里一个 `voice_pool.yaml`，或直接给 .yaml）：`readMultiTtsYaml` 按
 *   PK 魔数分流取文本，`parseMultiTts` 逐行读 `- !!...VoiceItem` 的 activate/group/name/value。
 *
 * 三条硬约束（与上游逐条一致）：
 * ① **只增不删**：导入不删用户已有的分组、池、音色、成员关系；
 * ② **重名不覆盖归属**：池重名只把它的 id 当成本次成员关系的落点，不动用户给已有池选的分组；
 * ③ **音色 id 是算出来的**：`speechVoiceId(ENGINE_SYSTEM, 引擎包名, 音色键)`，
 *    与播放侧取音色同一个函数，所以重复导入必然命中同一行。
 */
export const VOICE_TRANSFER_KIND: string = 'legado-voice-pools';
export const VOICE_TRANSFER_VERSION: number = 1;
export const VOICE_TRANSFER_FILE_NAME: string = 'voice_pools.json';
export const VOICE_TRANSFER_MAX_BYTES: number = 64 * 1024 * 1024;

/** 上游 `EFFECT_HINTS`：名字里带这些字样的条目算音效，不是角色音色。 */
export const VOICE_EFFECT_HINTS: string[] = ['yinxiao', '音效'];

/** 上游 `DEFAULT_TTS_SERVER_PACKAGE` / `DEFAULT_MULTITTS_PACKAGE`：猜不到已装引擎时的兜底包名。 */
export const DEFAULT_TTS_SERVER_PACKAGE: string = 'com.github.jing332.tts_server_android.i';
export const DEFAULT_MULTITTS_PACKAGE: string = 'org.nobody.multitts';

/** 上游 `TTS_SERVER_ROOT_GROUP_NAME` / `MULTITTS_ROOT_GROUP_NAME`：两种外部格式各归一个根分组。 */
export const TTS_SERVER_ROOT_GROUP_NAME: string = 'TTS Server';
export const MULTITTS_ROOT_GROUP_NAME: string = 'MultiTTS';

/** 上游 `VOICE_POOL_NAME_MAX` / `MAX_GROUP_NAME`：与 `VoicePoolStore` 的上限保持一致。 */
export const VOICE_POOL_NAME_MAX: number = 12;
export const VOICE_GROUP_NAME_MAX: number = 12;

/** 上游 `VoicePoolTransfer.Summary`：本次导入真正新增了多少、跳过多少。 */
export interface VoicePoolTransferSummary {
  pools: number;
  voices: number;
  skippedPools: number;
  skippedVoices: number;
}

/** 上游 `TtsServerVoice`：`voiceName` 要写进 speakerId，`displayName` 只是界面上那一行。 */
export interface TtsServerVoice {
  displayName: string;
  voiceName: string;
}

/**
 * 上游 `TtsServerPool`。
 *
 * `groupName` 非空 = 这个池要挂到源文件里那一层分组下面（TTS Server 的第二种层级）；
 * 空 = 池直接挂在本次导入的根分组下，与 multitts 的「一个分组一个池」同形。
 */
export interface TtsServerPool {
  name: string;
  voices: TtsServerVoice[];
  groupName: string;
}

/** 上游 `TtsServerPreview`：只含角色池，音效已在解析阶段剔除。 */
export interface TtsServerPreview {
  pools: TtsServerPool[];
  skippedEffects: number;
  skippedDisabled: number;
}

/** 上游 `ExportPayload`：自有格式的落盘结构，字段名与上游实体逐字一致。 */
interface ExportPayload {
  kind: string;
  version: number;
  exportedAt: number;
  groups: VoicePoolGroup[];
  pools: VoicePool[];
  voices: ReadAloudVoice[];
  members: VoicePoolMember[];
}

/** 生成主键：与 `VoicePoolStore` 同式（上游用 UUID）。 */
function newTransferId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

function emptySummary(): VoicePoolTransferSummary {
  return { pools: 0, voices: 0, skippedPools: 0, skippedVoices: 0 };
}

function isEmptySummary(summary: VoicePoolTransferSummary): boolean {
  return summary.pools === 0 && summary.voices === 0 && summary.skippedPools === 0 && summary.skippedVoices === 0;
}

/** 上游 `isEffectText`：分组名或音色名带音效字样就不算角色音色。 */
export function isEffectText(text: string): boolean {
  const lower = text.toLowerCase();
  for (let index = 0; index < VOICE_EFFECT_HINTS.length; index++) {
    const hint = VOICE_EFFECT_HINTS[index];
    if (hint !== undefined && lower.indexOf(hint.toLowerCase()) >= 0) {
      return true;
    }
  }
  return false;
}

/** 上游 `unquote`：去掉 YAML 里可能出现的成对引号。 */
function unquote(text: string): string {
  const trimmed = text.trim();
  if (trimmed.length < 2) {
    return trimmed;
  }
  const first = trimmed.charAt(0);
  const last = trimmed.charAt(trimmed.length - 1);
  if ((first === '"' && last === '"') || (first === '\'' && last === '\'')) {
    return trimmed.substring(1, trimmed.length - 1);
  }
  return trimmed;
}

/** 截断到上限（上游 `take(MAX)`）。 */
function take(text: string, max: number): string {
  return text.length > max ? text.substring(0, max) : text;
}

/** 写文本文件（覆盖），写完立刻关 fd。 */
function writeTextFile(path: string, content: string): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, content);
  } finally {
    fileIo.closeSync(file);
  }
}

function readTextFile(path: string): string {
  const stat = fileIo.statSync(path);
  if (stat.size <= 0) {
    return '';
  }
  const buffer = new ArrayBuffer(stat.size);
  const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
  try {
    fileIo.readSync(file.fd, buffer);
  } finally {
    fileIo.closeSync(file);
  }
  return new util.TextDecoder('utf-8').decodeToString(new Uint8Array(buffer));
}

/** 递归删除目录（不存在时静默）。 */
function removeDirectory(path: string): void {
  if (!fileIo.accessSync(path)) {
    return;
  }
  const names = fileIo.listFileSync(path);
  for (let index = 0; index < names.length; index++) {
    const child = `${path}/${names[index]}`;
    const stat = fileIo.statSync(child);
    if (stat.isDirectory()) {
      removeDirectory(child);
    } else {
      fileIo.unlinkSync(child);
    }
  }
  fileIo.rmdirSync(path);
}

/** 递归找第一个 `.yaml` 文件（上游取 zip 里第一个 yaml 条目）。 */
function findFirstYaml(root: string): string {
  const names = fileIo.listFileSync(root).sort();
  for (let index = 0; index < names.length; index++) {
    const name = names[index];
    if (name === undefined) {
      continue;
    }
    const child = `${root}/${name}`;
    const stat = fileIo.statSync(child);
    if (stat.isDirectory()) {
      const nested = findFirstYaml(child);
      if (nested.length > 0) {
        return nested;
      }
    } else if (name.toLowerCase().endsWith('.yaml')) {
      return child;
    }
  }
  return '';
}

/** JSON 解析辅助：把 `Object` 安全地当记录读（ArkTS 不允许无类型对象字面量）。 */
function asRecord(value: Object | undefined): Record<string, Object> | undefined {
  if (value === undefined || value === null) {
    return undefined;
  }
  if (typeof value !== 'object') {
    return undefined;
  }
  if (Array.isArray(value)) {
    return undefined;
  }
  return value as Record<string, Object>;
}

function recordString(record: Record<string, Object> | undefined, key: string, fallback: string): string {
  if (record === undefined) {
    return fallback;
  }
  const value = record[key];
  return typeof value === 'string' ? value : fallback;
}

function recordNumber(record: Record<string, Object> | undefined, key: string, fallback: number): number {
  if (record === undefined) {
    return fallback;
  }
  const value = record[key];
  return typeof value === 'number' && Number.isFinite(value) ? value : fallback;
}

function recordBoolean(record: Record<string, Object> | undefined, key: string, fallback: boolean): boolean {
  if (record === undefined) {
    return fallback;
  }
  const value = record[key];
  return typeof value === 'boolean' ? value : fallback;
}

function recordArray(record: Record<string, Object> | undefined, key: string): Object[] {
  if (record === undefined) {
    return [];
  }
  const value = record[key];
  if (value === undefined || value === null || !Array.isArray(value)) {
    return [];
  }
  return value as Object[];
}

/** Map 是否已含某个 value（ArkTS 不支持直接遍历 values，这里走 forEach 收集）。 */
function containsValue(map: Map<string, string>, value: string): boolean {
  let hit = false;
  map.forEach((existing: string): void => {
    if (existing === value) {
      hit = true;
    }
  });
  return hit;
}

/** 把解析出来的记录转成实体，字段缺省时按上游实体默认值补。 */
function toGroup(record: Record<string, Object>, now: number): VoicePoolGroup {
  return {
    id: recordString(record, 'id', ''),
    name: recordString(record, 'name', ''),
    parentId: recordString(record, 'parentId', ''),
    order: recordNumber(record, 'order', 0),
    enabled: recordBoolean(record, 'enabled', true),
    createdAt: recordNumber(record, 'createdAt', now),
    updatedAt: recordNumber(record, 'updatedAt', now)
  };
}

function toPool(record: Record<string, Object>, now: number): VoicePool {
  return {
    id: recordString(record, 'id', ''),
    name: recordString(record, 'name', ''),
    groupId: recordString(record, 'groupId', ''),
    groupName: recordString(record, 'groupName', ''),
    order: recordNumber(record, 'order', 0),
    enabled: recordBoolean(record, 'enabled', true),
    isDefault: recordBoolean(record, 'isDefault', false),
    createdAt: recordNumber(record, 'createdAt', now),
    updatedAt: recordNumber(record, 'updatedAt', now)
  };
}

function toVoice(record: Record<string, Object>, now: number): ReadAloudVoice {
  return {
    id: recordString(record, 'id', ''),
    engineType: recordString(record, 'engineType', ''),
    engineId: recordString(record, 'engineId', ''),
    speakerId: recordString(record, 'speakerId', ''),
    displayName: recordString(record, 'displayName', ''),
    traitsJson: recordString(record, 'traitsJson', '[]'),
    emotionCatalogJson: recordString(record, 'emotionCatalogJson', '[]'),
    managedBy: recordString(record, 'managedBy', 'user'),
    enabled: recordBoolean(record, 'enabled', true),
    available: recordBoolean(record, 'available', true),
    excluded: recordBoolean(record, 'excluded', false),
    revision: recordNumber(record, 'revision', 0),
    createdAt: recordNumber(record, 'createdAt', now),
    updatedAt: recordNumber(record, 'updatedAt', now)
  };
}

function toMember(record: Record<string, Object>): VoicePoolMember {
  return {
    poolId: recordString(record, 'poolId', ''),
    voiceId: recordString(record, 'voiceId', ''),
    enabled: recordBoolean(record, 'enabled', true)
  };
}

/**
 * 声音池导入导出。
 *
 * 分工对齐上游 `MultiRoleRuleViewModel`：**选择器由页面调**（本类的 `pickXxxPath` 只让用户挑路径），
 * 容器拿到路径后调 `importFromPath` / `exportToPath` / `readMultiTtsYaml` 做真正的读写与落库。
 */
export class VoicePoolTransfer {
  // ---- 选择器（页面调，等价上游四个 ActivityResultContracts） ----

  /** 上游 `CreateDocument("application/json")`。返回 `undefined` 表示用户取消了。 */
  static async pickExportPath(context: Context): Promise<string | undefined> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [VOICE_TRANSFER_FILE_NAME];
    options.fileSuffixChoices = ['声音池 JSON|.json'];
    const uris = await new picker.DocumentViewPicker(context).save(options);
    const uri = uris[0];
    if (uri === undefined || uri.length === 0) {
      return undefined;
    }
    return uri;
  }

  // 上游 OpenDocument 的 MIME 列表是 application/json 加通配（TTS Server 与自有格式共用）。
  // 这里写成行注释：MIME 通配里带 `*/`，写进块注释会提前闭合注释。
  static async pickJsonPath(context: Context): Promise<string | undefined> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['JSON 文件|.json', '所有文件|*'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined || uri.length === 0) {
      return undefined;
    }
    return uri;
  }

  // 上游 OpenDocument 的 MIME 列表是 application/zip、application/octet-stream、text/plain 加通配。
  // 同样用行注释：MIME 通配里带 `*/`，写进块注释会提前闭合注释。
  static async pickMultiTtsPath(context: Context): Promise<string | undefined> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['multitts 导出包|.zip', 'YAML 文件|.yaml', '所有文件|*'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined || uri.length === 0) {
      return undefined;
    }
    return uri;
  }

  // ---- 自有格式 ----

  /**
   * 上游 `exportJson()`：导出分组、池、**成员引用到的**音色、成员关系。
   *
   * 音色只导被引用的那些——把整张音色表塞进包里会让文件大到没边，也会把别的引擎的音色带出去。
   */
  static async exportJson(context: Context): Promise<string> {
    await VoicePoolStore.ensureGroups(context);
    const pools = await appContainer().voicePool.getAll(context);
    const poolIds: Set<string> = new Set<string>();
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined) {
        poolIds.add(pool.id);
      }
    }
    const allMembers = await appContainer().voicePool.getAllMembers(context);
    const memberVoiceIds: Set<string> = new Set<string>();
    const members: VoicePoolMember[] = [];
    for (let index = 0; index < allMembers.length; index++) {
      const member = allMembers[index];
      if (member === undefined || !poolIds.has(member.poolId)) {
        continue;
      }
      members.push(member);
      memberVoiceIds.add(member.voiceId);
    }
    const allVoices = await ReadAloudVoiceDao.getVoices(context);
    const voices: ReadAloudVoice[] = [];
    for (let index = 0; index < allVoices.length; index++) {
      const voice = allVoices[index];
      if (voice !== undefined && memberVoiceIds.has(voice.id)) {
        voices.push(voice);
      }
    }
    const payload: ExportPayload = {
      kind: VOICE_TRANSFER_KIND,
      version: VOICE_TRANSFER_VERSION,
      exportedAt: Date.now(),
      groups: await appContainer().voicePool.getGroups(context),
      pools: pools,
      voices: voices,
      members: members
    };
    return JSON.stringify(payload);
  }

  /**
   * 上游 `importJson(text)`：只补少的部分，不覆盖用户当前数据。
   *
   * 坏文件（不是本软件的导出、或一个池都没有）抛错，调用方转成提示。
   */
  static async importJson(context: Context, text: string): Promise<VoicePoolTransferSummary> {
    const payload = VoicePoolTransfer.parsePayload(text);
    if (payload === undefined || payload.kind !== VOICE_TRANSFER_KIND || payload.pools.length === 0) {
      throw new Error('bad payload');
    }
    await VoicePoolStore.ensureGroups(context);
    const groupIdMap = await VoicePoolTransfer.mapExportedGroupIds(context, payload.groups);
    let summary = emptySummary();

    const existingPools = await appContainer().voicePool.getAll(context);
    const poolIdByName: Map<string, string> = new Map<string, string>();
    const maxOrderByGroup: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < existingPools.length; index++) {
      const pool = existingPools[index];
      if (pool === undefined) {
        continue;
      }
      poolIdByName.set(pool.name, pool.id);
      const current = maxOrderByGroup.get(pool.groupId);
      if (current === undefined || pool.order > current) {
        maxOrderByGroup.set(pool.groupId, pool.order);
      }
    }

    // 上游 `payload.pools.sortedBy { it.name }`：名字顺序落库，同一份文件每次导入结果一致。
    const sorted = payload.pools.slice().sort((left: VoicePool, right: VoicePool): number =>
      left.name < right.name ? -1 : (left.name > right.name ? 1 : 0));
    for (let index = 0; index < sorted.length; index++) {
      const pool = sorted[index];
      if (pool === undefined || pool.name.length === 0) {
        continue;
      }
      if (containsValue(poolIdByName, pool.id)) {
        continue;
      }
      const name = take(pool.name, VOICE_POOL_NAME_MAX);
      const mapped = poolIdByName.get(name);
      if (mapped !== undefined) {
        // 重名不改用户给已有池选的分组，只把它的 id 当作本次成员关系的落点。
        poolIdByName.set(pool.name, mapped);
        summary.skippedPools++;
        continue;
      }
      const groupId = groupIdMap.get(pool.groupId) ?? '';
      const id = newTransferId();
      const order = (maxOrderByGroup.get(groupId) ?? 0) + 1;
      maxOrderByGroup.set(groupId, order);
      const now = Date.now();
      await appContainer().voicePool.insert(context, {
        id: id,
        name: name,
        groupId: groupId,
        groupName: '',
        order: order,
        enabled: pool.enabled,
        isDefault: pool.isDefault,
        createdAt: now,
        updatedAt: now
      });
      poolIdByName.set(pool.name, id);
      poolIdByName.set(name, id);
      summary.pools++;
    }

    const existingVoices = await ReadAloudVoiceDao.getVoices(context);
    const aliveVoices: Set<string> = new Set<string>();
    for (let index = 0; index < existingVoices.length; index++) {
      const voice = existingVoices[index];
      if (voice !== undefined) {
        aliveVoices.add(voice.id);
      }
    }
    for (let index = 0; index < payload.voices.length; index++) {
      const voice = payload.voices[index];
      if (voice === undefined || voice.id.length === 0 || aliveVoices.has(voice.id)) {
        continue;
      }
      await ReadAloudVoiceDao.upsertVoice(context, voice);
      aliveVoices.add(voice.id);
      summary.voices++;
    }

    let missing = 0;
    const members: VoicePoolMember[] = [];
    for (let index = 0; index < payload.members.length; index++) {
      const member = payload.members[index];
      if (member === undefined) {
        continue;
      }
      // 包内成员的 poolId 是**包内池 id**，先按池名反查落到本机池上。
      let exportedName = '';
      for (let scan = 0; scan < payload.pools.length; scan++) {
        const exported = payload.pools[scan];
        if (exported !== undefined && exported.id === member.poolId) {
          exportedName = exported.name;
          break;
        }
      }
      const poolId = poolIdByName.get(exportedName);
      if (poolId === undefined) {
        continue;
      }
      if (!aliveVoices.has(member.voiceId)) {
        missing++;
        continue;
      }
      members.push({ poolId: poolId, voiceId: member.voiceId, enabled: member.enabled });
    }
    if (members.length > 0) {
      await appContainer().voicePool.insertMembers(context, members);
    }
    await VoicePoolStore.syncGroupPaths(context);
    summary.skippedVoices = missing;
    return summary;
  }

  /** 解析自有格式；不是合法 JSON 或缺关键字段时返回 `undefined`。 */
  private static parsePayload(text: string): ExportPayload | undefined {
    let root: Object = '';
    try {
      root = JSON.parse(text) as Object;
    } catch (error) {
      return undefined;
    }
    const record = asRecord(root);
    if (record === undefined) {
      return undefined;
    }
    const now = Date.now();
    const groups: VoicePoolGroup[] = [];
    const rawGroups = recordArray(record, 'groups');
    for (let index = 0; index < rawGroups.length; index++) {
      const item = asRecord(rawGroups[index]);
      if (item === undefined) {
        continue;
      }
      const group = toGroup(item, now);
      if (group.id.length === 0 || group.name.length === 0) {
        continue;
      }
      groups.push(group);
    }
    const pools: VoicePool[] = [];
    const rawPools = recordArray(record, 'pools');
    for (let index = 0; index < rawPools.length; index++) {
      const item = asRecord(rawPools[index]);
      if (item === undefined) {
        continue;
      }
      const pool = toPool(item, now);
      if (pool.id.length === 0 || pool.name.length === 0) {
        continue;
      }
      pools.push(pool);
    }
    const voices: ReadAloudVoice[] = [];
    const rawVoices = recordArray(record, 'voices');
    for (let index = 0; index < rawVoices.length; index++) {
      const item = asRecord(rawVoices[index]);
      if (item === undefined) {
        continue;
      }
      const voice = toVoice(item, now);
      if (voice.id.length === 0) {
        continue;
      }
      voices.push(voice);
    }
    const members: VoicePoolMember[] = [];
    const rawMembers = recordArray(record, 'members');
    for (let index = 0; index < rawMembers.length; index++) {
      const item = asRecord(rawMembers[index]);
      if (item === undefined) {
        continue;
      }
      const member = toMember(item);
      if (member.poolId.length === 0 || member.voiceId.length === 0) {
        continue;
      }
      members.push(member);
    }
    return {
      kind: recordString(record, 'kind', ''),
      version: recordNumber(record, 'version', VOICE_TRANSFER_VERSION),
      exportedAt: recordNumber(record, 'exportedAt', 0),
      groups: groups,
      pools: pools,
      voices: voices,
      members: members
    };
  }

  /** 导出文件的分组 id → 库里的分组 id：同父同名复用，否则新建（父级没落地的行挂到未分组）。 */
  private static async mapExportedGroupIds(context: Context,
    groups: VoicePoolGroup[]): Promise<Map<string, string>> {
    const library = await appContainer().voicePool.getGroups(context);
    const byParentName: Map<string, string> = new Map<string, string>();
    const idSet: Set<string> = new Set<string>();
    for (let index = 0; index < library.length; index++) {
      const group = library[index];
      if (group === undefined) {
        continue;
      }
      byParentName.set(`${group.parentId}\u0001${group.name}`, group.id);
      idSet.add(group.id);
    }
    const idMap: Map<string, string> = new Map<string, string>();
    const pending: VoicePoolGroup[] = [];
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      if (idSet.has(group.id)) {
        idMap.set(group.id, group.id);
      } else {
        pending.push(group);
      }
    }
    const maxOrderByParent: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < library.length; index++) {
      const group = library[index];
      if (group === undefined) {
        continue;
      }
      const current = maxOrderByParent.get(group.parentId);
      if (current === undefined || group.order > current) {
        maxOrderByParent.set(group.parentId, group.order);
      }
    }
    let remaining = pending;
    let progressed = true;
    // 父级可能排在后面，所以反复扫，直到一轮插不进任何行。
    while (remaining.length > 0 && progressed) {
      progressed = false;
      const next: VoicePoolGroup[] = [];
      for (let index = 0; index < remaining.length; index++) {
        const group = remaining[index];
        if (group === undefined) {
          continue;
        }
        let parent = '';
        if (group.parentId.length > 0) {
          const mapped = idMap.get(group.parentId);
          if (mapped === undefined) {
            next.push(group);
            continue;
          }
          parent = mapped;
        }
        const name = take(group.name, VOICE_GROUP_NAME_MAX);
        const key = `${parent}\u0001${name}`;
        const existing = byParentName.get(key);
        if (existing !== undefined) {
          idMap.set(group.id, existing);
          progressed = true;
          continue;
        }
        const id = newTransferId();
        const order = (maxOrderByParent.get(parent) ?? 0) + 1;
        maxOrderByParent.set(parent, order);
        const now = Date.now();
        await appContainer().voicePool.insertGroup(context, {
          id: id,
          name: name,
          parentId: parent,
          order: order,
          enabled: group.enabled,
          createdAt: now,
          updatedAt: now
        });
        byParentName.set(key, id);
        idMap.set(group.id, id);
        progressed = true;
      }
      remaining = next;
    }
    return idMap;
  }

  // ---- TTS Server ----

  /**
   * 上游 `parseTtsServer(text)`：把 I·TTS Server 的音色列表导出解析成池 + 音色。
   *
   * 文件结构是 `[{group:{id,name}, list:[{id,displayName,isEnabled,categoryPath,config:{...}}]}]`，
   * 层级判定**按分组各自算**：
   * - 条目不带 `categoryPath`：`group` 本身就是声音池（「男童」「女童」那种）；
   * - 条目带 `categoryPath`：`group` 是来源软件/引擎，池在它下面，
   *   每个不同的 `categoryPath` 一个池；没带路径的条目落进以该 `group` 命名的池，不丢。
   */
  static parseTtsServer(text: string): TtsServerPreview {
    let root: Object = '';
    try {
      root = JSON.parse(text) as Object;
    } catch (error) {
      throw new Error('bad json');
    }
    const arrays: Object[] = [];
    if (Array.isArray(root)) {
      const list = root as Object[];
      for (let index = 0; index < list.length; index++) {
        arrays.push(list[index]);
      }
    } else {
      const record = asRecord(root);
      if (record === undefined || record['list'] === undefined) {
        throw new Error('bad payload');
      }
      const list = recordArray(record, 'list');
      for (let index = 0; index < list.length; index++) {
        arrays.push(list[index]);
      }
    }
    let effects = 0;
    let disabled = 0;
    const pools: TtsServerPool[] = [];
    for (let index = 0; index < arrays.length; index++) {
      const item = asRecord(arrays[index]);
      if (item === undefined) {
        continue;
      }
      const groupName = recordString(asRecord(item['group']), 'name', '').trim();
      if (groupName.length === 0) {
        continue;
      }
      const entries = recordArray(item, 'list');
      // Map 保持插入顺序：桶的顺序 = 池在文件里首次出现的顺序。
      const buckets: Map<string, TtsServerVoice[]> = new Map<string, TtsServerVoice[]>();
      let categorized = false;
      for (let scan = 0; scan < entries.length; scan++) {
        const entry = asRecord(entries[scan]);
        if (entry === undefined) {
          continue;
        }
        if (VoicePoolTransfer.isNotRoleEntry(entry)) {
          effects++;
          continue;
        }
        if (entry['isEnabled'] !== undefined && entry['isEnabled'] === false) {
          disabled++;
          continue;
        }
        const displayName = recordString(entry, 'displayName', '').trim();
        if (displayName.length === 0) {
          continue;
        }
        const id = recordString(entry, 'id', '');
        const category = recordString(entry, 'categoryPath', '').trim();
        if (category.length > 0) {
          categorized = true;
        }
        const poolKey = category.length > 0 ? category : groupName;
        const voice: TtsServerVoice = { displayName: displayName, voiceName: `${displayName}_${id}` };
        const bucket = buckets.get(poolKey);
        if (bucket === undefined) {
          buckets.set(poolKey, [voice]);
        } else {
          bucket.push(voice);
        }
      }
      buckets.forEach((voices: TtsServerVoice[], poolName: string): void => {
        pools.push({
          name: take(poolName, VOICE_POOL_NAME_MAX),
          voices: voices,
          groupName: categorized ? take(groupName, VOICE_GROUP_NAME_MAX) : ''
        });
      });
    }
    return { pools: pools, skippedEffects: effects, skippedDisabled: disabled };
  }

  /**
   * 上游 `isNotRoleEntry`：不是角色音色的条目。
   *
   * 背景音乐、占位音色，以及插件名/音色名带「音效」字样、或说话人标签是 `localSound<N>` 的音效。
   */
  private static isNotRoleEntry(entry: Record<string, Object>): boolean {
    const config = asRecord(entry['config']);
    if (config === undefined) {
      return true;
    }
    if (recordString(config, '#type', '') !== 'tts') {
      return true;
    }
    const source = asRecord(config['source']);
    const pluginId = recordString(source, 'pluginId', '');
    const voiceName = recordString(source, 'voice', '');
    const tag = recordString(asRecord(config['speechRule']), 'tag', '');
    if (pluginId.trim().length === 0 && voiceName.trim().length === 0) {
      return true;
    }
    if (tag.toLowerCase().startsWith('localsound')) {
      return true;
    }
    if (voiceName.toLowerCase().indexOf('placeholder') >= 0) {
      return true;
    }
    return isEffectText(pluginId) || isEffectText(voiceName);
  }

  /**
   * 上游 `applyTtsServer(preview, enginePackage, rootGroup)`：根分组 → 可选子分组 → 池 → 音色 → 成员。
   *
   * 池重名时并入已有池、不改它的分组归属；音色按固定 id 判重，重复导入不会翻倍。
   */
  static async applyTtsServer(context: Context, preview: TtsServerPreview, enginePackage: string,
    rootGroup: string): Promise<VoicePoolTransferSummary> {
    // 平台差异：上游这里还要求 `enginePackage.isNotBlank()`，因为 Android 上包名空了音色会挂到
    // 不存在的引擎上、整池不发声。鸿蒙的系统 TTS 没有引擎包名（`@kit.CoreSpeechKit` 只暴露
    // createEngine / listVoices，没有引擎枚举），系统音色的 engineId 本来就是空串，
    // 所以空包名在本地是合法值，不能据此拦截（见 `pages/ReadAloudEnginePage.ets` 文件头平台边界）。
    if (preview.pools.length === 0) {
      return emptySummary();
    }
    await VoicePoolStore.ensureGroups(context);
    const rootGroupId = await VoicePoolTransfer.importRootGroupId(context, rootGroup);
    let summary = emptySummary();
    for (let index = 0; index < preview.pools.length; index++) {
      const pool = preview.pools[index];
      if (pool === undefined) {
        continue;
      }
      const groupId = pool.groupName.length === 0
        ? rootGroupId
        : await VoicePoolTransfer.importChildGroupId(context, rootGroupId, pool.groupName);
      const existing = await appContainer().voicePool.getByName(context, pool.name);
      let targetId = '';
      if (existing !== undefined) {
        targetId = existing.id;
        summary.skippedPools++;
      } else {
        const allPools = await appContainer().voicePool.getAll(context);
        let maxOrder = 0;
        for (let scan = 0; scan < allPools.length; scan++) {
          const row = allPools[scan];
          if (row !== undefined && row.groupId === groupId && row.order > maxOrder) {
            maxOrder = row.order;
          }
        }
        const now = Date.now();
        targetId = newTransferId();
        await appContainer().voicePool.insert(context, {
          id: targetId,
          name: pool.name,
          groupId: groupId,
          groupName: '',
          order: maxOrder + 1,
          enabled: true,
          isDefault: false,
          createdAt: now,
          updatedAt: now
        });
        summary.pools++;
      }
      const members: VoicePoolMember[] = [];
      for (let scan = 0; scan < pool.voices.length; scan++) {
        const voice = pool.voices[scan];
        if (voice === undefined) {
          continue;
        }
        const id = speechVoiceId(READ_ALOUD_VOICE_ENGINE_SYSTEM, enginePackage, voice.voiceName);
        const known = await ReadAloudVoiceDao.getVoice(context, id);
        if (known === undefined) {
          const now = Date.now();
          await ReadAloudVoiceDao.upsertVoice(context, {
            id: id,
            engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
            engineId: enginePackage,
            speakerId: voice.voiceName,
            displayName: voice.displayName,
            traitsJson: '{}',
            emotionCatalogJson: '[]',
            managedBy: 'user',
            enabled: true,
            available: true,
            excluded: false,
            revision: 0,
            createdAt: now,
            updatedAt: now
          });
          summary.voices++;
        }
        members.push({ poolId: targetId, voiceId: id, enabled: true });
      }
      if (members.length > 0) {
        await appContainer().voicePool.insertMembers(context, members);
      }
    }
    await VoicePoolStore.syncGroupPaths(context);
    return summary;
  }

  /** 导入落点的根分组（「TTS Server」/「MultiTTS」）：已有同名根分组就复用。 */
  private static async importRootGroupId(context: Context, rootGroup: string): Promise<string> {
    const groups = await appContainer().voicePool.getGroups(context);
    let maxOrder = 0;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      if (group.parentId.length === 0 && group.name === rootGroup) {
        return group.id;
      }
      if (group.parentId.length === 0 && group.order > maxOrder) {
        maxOrder = group.order;
      }
    }
    const id = newTransferId();
    const now = Date.now();
    await appContainer().voicePool.insertGroup(context, {
      id: id,
      name: take(rootGroup, VOICE_GROUP_NAME_MAX),
      parentId: '',
      order: maxOrder + 1,
      enabled: true,
      createdAt: now,
      updatedAt: now
    });
    return id;
  }

  /** 源文件里那一层引擎分组：同一父级下同名就复用，所以同一份文件导两次不会多出第二个分组。 */
  private static async importChildGroupId(context: Context, parentId: string, name: string): Promise<string> {
    const trimmed = take(name, VOICE_GROUP_NAME_MAX);
    const groups = await appContainer().voicePool.getGroups(context);
    let maxOrder = 0;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      if (group.parentId === parentId && group.name === trimmed) {
        return group.id;
      }
      if (group.parentId === parentId && group.order > maxOrder) {
        maxOrder = group.order;
      }
    }
    const id = newTransferId();
    const now = Date.now();
    await appContainer().voicePool.insertGroup(context, {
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

  // ---- multitts ----

  /**
   * 上游 `readMultiTtsYaml(input)`：取出 multitts 导出包里的 `voice_pool.yaml` 文本。
   *
   * 它「导出角色」给的是一个 zip（里面就一个 yaml），但用户也可能直接给 .yaml，
   * 所以按 zip 魔数分流：是包就取包里第一个 .yaml 条目，不是就整份当文本读。
   */
  static async readMultiTtsYaml(context: Context, uri: string): Promise<string> {
    const work = `${context.cacheDir}/voice_pool_import`;
    removeDirectory(work);
    const staging = `${work}/${newTransferId()}`;
    const zipPath = `${work}/package.zip`;
    fileIo.mkdirSync(work, true);
    try {
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, zipPath);
      } finally {
        fileIo.closeSync(source);
      }
      const stat = fileIo.statSync(zipPath);
      if (stat.size > VOICE_TRANSFER_MAX_BYTES) {
        throw new Error('multitts 文件体积超过上限');
      }
      let isZip = false;
      if (stat.size >= 2) {
        const head = new ArrayBuffer(2);
        const file = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
        try {
          fileIo.readSync(file.fd, head);
        } finally {
          fileIo.closeSync(file);
        }
        const bytes = new Uint8Array(head);
        isZip = bytes[0] === 0x50 && bytes[1] === 0x4b;
      }
      if (!isZip) {
        return readTextFile(zipPath);
      }
      // zlib.decompressFile 要求目标目录已存在，否则报 900002 destination path is not an existing directory
      fileIo.mkdirSync(staging, true);
      await zlib.decompressFile(zipPath, staging);
      const yamlPath = findFirstYaml(staging);
      if (yamlPath.length === 0) {
        throw new Error('no yaml entry');
      }
      return readTextFile(yamlPath);
    } finally {
      removeDirectory(work);
    }
  }

  /**
   * 上游 `parseMultiTts(text)`：顶层是「分组名:」，下面每条是
   * `- !!org.nobody.multitts.tts.role.VoiceItem` 加 activate / group / name / value 四个字段。
   *
   * 没有用 YAML 库：文件带 `!!` 自定义标签，通用解析器会把它当未知类型直接抛错，
   * 而这份结构只有三层，逐行读反而稳。
   */
  static parseMultiTts(text: string): TtsServerPreview {
    const pools: Map<string, TtsServerVoice[]> = new Map<string, TtsServerVoice[]>();
    let effects = 0;
    let disabled = 0;
    let group = '';
    let itemGroup = '';
    let name: string | undefined = undefined;
    let value: string | undefined = undefined;
    let enabled = true;
    let inItem = false;

    const endItem = (): void => {
      if (!inItem) {
        return;
      }
      inItem = false;
      const label = name ?? '';
      const key = value ?? '';
      const poolName = group.length > 0 ? group : itemGroup;
      if (label.length === 0 || key.length === 0 || poolName.length === 0) {
        return;
      }
      if (!enabled) {
        disabled++;
        return;
      }
      if (isEffectText(poolName) || isEffectText(label) || key.toLowerCase().indexOf('placeholder') >= 0) {
        effects++;
        return;
      }
      const poolKey = take(poolName, VOICE_POOL_NAME_MAX);
      const voice: TtsServerVoice = { displayName: label, voiceName: key };
      const bucket = pools.get(poolKey);
      if (bucket === undefined) {
        pools.set(poolKey, [voice]);
      } else {
        bucket.push(voice);
      }
    };

    const lines = text.split('\n');
    for (let index = 0; index < lines.length; index++) {
      const raw = lines[index];
      if (raw === undefined) {
        continue;
      }
      const line = raw.trimEnd();
      const body = line.trim();
      if (body.length === 0 || body.startsWith('#')) {
        continue;
      }
      // 顶格且以冒号结尾的是分组；条目行以 - 开头，字段行有缩进。
      if (!line.startsWith(' ') && !line.startsWith('-') && body.endsWith(':')) {
        endItem();
        group = unquote(body.substring(0, body.length - 1));
      } else if (body.startsWith('-')) {
        endItem();
        inItem = true;
        itemGroup = '';
        name = undefined;
        value = undefined;
        enabled = true;
      } else if (inItem) {
        const separator = body.indexOf(':');
        if (separator < 0) {
          continue;
        }
        const field = body.substring(0, separator).trim();
        const content = unquote(body.substring(separator + 1));
        if (field === 'activate') {
          enabled = content.toLowerCase() !== 'false';
        } else if (field === 'group') {
          itemGroup = content;
        } else if (field === 'name') {
          name = content;
        } else if (field === 'value') {
          value = content;
        }
      }
    }
    endItem();

    const result: TtsServerPool[] = [];
    pools.forEach((voices: TtsServerVoice[], poolName: string): void => {
      if (voices.length === 0) {
        return;
      }
      result.push({ name: poolName, voices: voices, groupName: '' });
    });
    return { pools: result, skippedEffects: effects, skippedDisabled: disabled };
  }

  // ---- 文件读写（页面拿到 uri 后调） ----

  /** 导出自有格式到指定路径；抛错表示写盘失败。 */
  static async exportToPath(context: Context, uri: string): Promise<void> {
    const content = await VoicePoolTransfer.exportJson(context);
    const output = fileIo.openSync(uri,
      fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(output.fd, content);
    } finally {
      fileIo.closeSync(output);
    }
  }

  /** 从指定路径读文本（上游 `readDocument` 的 `contentResolver` 分支）。 */
  static async readTextFromUri(context: Context, uri: string): Promise<string> {
    const tempPath = `${context.cacheDir}/voice_pool_read_${newTransferId()}.txt`;
    try {
      const input = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(input.fd, tempPath);
      } finally {
        fileIo.closeSync(input);
      }
      const stat = fileIo.statSync(tempPath);
      if (stat.size <= 0) {
        return '';
      }
      if (stat.size > VOICE_TRANSFER_MAX_BYTES) {
        throw new Error('文件体积超过上限');
      }
      return readTextFile(tempPath);
    } finally {
      if (fileIo.accessSync(tempPath)) {
        fileIo.unlinkSync(tempPath);
      }
    }
  }

  /** 摘要是否一个数都没有（调用方据此判定「文件没问题但没新增」）。 */
  static isEmptySummary(summary: VoicePoolTransferSummary): boolean {
    return isEmptySummary(summary);
  }
}
