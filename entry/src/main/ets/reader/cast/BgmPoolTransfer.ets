import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import zlib from '@ohos.zlib';
import {
  BgmPoolMember,
  BgmPoolRepository,
  BgmTrack
} from '../../data/repository/BgmPoolRepository';
import {
  BgmPoolStore,
  BGM_POOL_GROUP_SEPARATOR,
  BGM_POOL_MAX_GROUP_NAME,
  BGM_POOL_MAX_NAME
} from './BgmPoolStore';
import { appContainer } from '../../di/AppContainer';

/**
 * 背景音乐池的导入导出包，对齐上游 `help/readaloud/cast/BgmPoolTransfer.kt`（406 行）。
 *
 * 包格式（zip）：
 * - `manifest.json`：分组树 + 池 + 曲目 + 曲目归属；
 * - `audio/<entryName>`：一条曲目一个文件，原始字节不转码。
 *
 * 三条硬约束（与上游逐条一致）：
 * ① 清单里**绝不出现本机绝对路径**——路径跨设备无意义，落地时按 `entryName` 重新定位音频；
 * ② 导入**全程只增不删**：分组/池同名复用本机节点，曲目同名复用本机那行，
 *    归属用增量插行（`ON CONFLICT IGNORE`），不能走全量替换，否则会顶掉用户已有成员；
 * ③ 清单**最后写**，保证写清单那一刻前面每条音频都已落进包里。
 */
export const BGM_TRANSFER_KIND: string = 'legado-bgm-pools';
export const BGM_TRANSFER_VERSION: number = 1;
export const BGM_TRANSFER_MANIFEST: string = 'manifest.json';
export const BGM_TRANSFER_AUDIO_DIR: string = 'audio';
export const BGM_TRANSFER_MAX_ENTRY: number = 4096;
export const BGM_TRANSFER_MAX_BYTES: number = 512 * 1024 * 1024;
export const BGM_TRANSFER_FILE_NAME: string = 'bgm_pools.zip';

/** 上游 `BgmPoolTransfer.Summary`。 */
export interface BgmTransferSummary {
  groups: number;
  pools: number;
  tracks: number;
  skippedMissing: number;
}

/** 包内分组：`parentId` 是**包内 id**，落库时经旧 id → 新 id 映射。 */
interface ManifestGroup {
  id: string;
  name: string;
  parentId: string;
  order: number;
  enabled: boolean;
}

/** 包内池：**没有 id**，重名时复用本机已有池。 */
interface ManifestPool {
  name: string;
  groupId: string;
  order: number;
  enabled: boolean;
}

/** 包内曲目：**没有 id 也没有 path**；`pools` 是池名列表。 */
interface ManifestTrack {
  name: string;
  entryName: string;
  durationMs: number;
  sizeBytes: number;
  volume: number;
  enabled: boolean;
  order: number;
  pools: string[];
}

interface Manifest {
  kind: string;
  version: number;
  exportedAt: number;
  groups: ManifestGroup[];
  pools: ManifestPool[];
  tracks: ManifestTrack[];
}

/** 主键生成：与 `BgmPoolStore.newBgmId()` 同式（上游用 UUID）。 */
function newTransferId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

function emptySummary(): BgmTransferSummary {
  return { groups: 0, pools: 0, tracks: 0, skippedMissing: 0 };
}

function isEmptySummary(summary: BgmTransferSummary): boolean {
  return summary.groups === 0 && summary.pools === 0 && summary.tracks === 0 && summary.skippedMissing === 0;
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
  const bytes = new Uint8Array(buffer);
  return new util.TextDecoder('utf-8').decodeToString(bytes);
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

/** 递归收集目录下的相对路径与总字节数（升序，保证打包顺序稳定）。 */
function collectEntries(root: string, prefix: string, names: string[]): number {
  let total = 0;
  const children = fileIo.listFileSync(root).sort();
  for (let index = 0; index < children.length; index++) {
    const name = children[index];
    const child = `${root}/${name}`;
    const relative = prefix.length === 0 ? name : `${prefix}/${name}`;
    const stat = fileIo.statSync(child);
    if (stat.isDirectory()) {
      total += collectEntries(child, relative, names);
    } else {
      names.push(relative);
      total += stat.size;
    }
  }
  return total;
}

/** 上游 `safeFilePart`：控制字符与文件系统保留字符换成下划线，去掉首尾的点与下划线，截 64。 */
function safeFilePart(name: string): string {
  let out = '';
  for (let index = 0; index < name.length; index++) {
    const ch = name.charAt(index);
    const code = name.charCodeAt(index);
    if (code < 0x20 || '\\/:*?"<>|'.indexOf(ch) >= 0) {
      out += '_';
    } else {
      out += ch;
    }
  }
  let start = 0;
  let end = out.length;
  while (start < end && (out.charAt(start) === '.' || out.charAt(start) === '_')) {
    start++;
  }
  while (end > start && (out.charAt(end - 1) === '.' || out.charAt(end - 1) === '_')) {
    end--;
  }
  const trimmed = out.substring(start, end);
  if (trimmed.length === 0) {
    return 'bgm';
  }
  return trimmed.length > 64 ? trimmed.substring(0, 64) : trimmed;
}

/** 上游 `extensionOf`：只认 1..8 位的字母数字扩展名，其余退 `mp3`。 */
function extensionOf(fileName: string): string {
  const dot = fileName.lastIndexOf('.');
  if (dot < 0) {
    return 'mp3';
  }
  const suffix = fileName.substring(dot + 1).toLowerCase();
  if (suffix.length < 1 || suffix.length > 8) {
    return 'mp3';
  }
  for (let index = 0; index < suffix.length; index++) {
    const code = suffix.charCodeAt(index);
    const isDigit = code >= 0x30 && code <= 0x39;
    const isLower = code >= 0x61 && code <= 0x7a;
    if (!isDigit && !isLower) {
      return 'mp3';
    }
  }
  return suffix;
}

/** 上游 `sanitizeName`：去空白 + 把分隔符换下划线。 */
function sanitizeName(name: string): string {
  return name.trim().split(BGM_POOL_GROUP_SEPARATOR).join('_');
}

function sanitizePoolName(name: string): string {
  const clean = sanitizeName(name);
  return clean.length > BGM_POOL_MAX_NAME ? clean.substring(0, BGM_POOL_MAX_NAME) : clean;
}

function sanitizeGroupName(name: string): string {
  const clean = sanitizeName(name);
  return clean.length > BGM_POOL_MAX_GROUP_NAME ? clean.substring(0, BGM_POOL_MAX_GROUP_NAME) : clean;
}

/** 目标目录里不撞车的文件名：撞了就 `_1`、`_2` 往后加。 */
function collisionFreeName(directory: string, baseName: string, extension: string): string {
  const first = `${directory}/${baseName}.${extension}`;
  if (!fileIo.accessSync(first)) {
    return first;
  }
  for (let index = 1; index < 1000; index++) {
    const candidate = `${directory}/${baseName}_${index}.${extension}`;
    if (!fileIo.accessSync(candidate)) {
      return candidate;
    }
  }
  return `${directory}/${baseName}_${Date.now()}.${extension}`;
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
  if (value === undefined || value === null) {
    return [];
  }
  if (!Array.isArray(value)) {
    return [];
  }
  return value as Object[];
}

function recordStrings(record: Record<string, Object> | undefined, key: string): string[] {
  const raw = recordArray(record, key);
  const out: string[] = [];
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (typeof item === 'string' && item.length > 0) {
      out.push(item);
    }
  }
  return out;
}

/**
 * 音乐包导入导出。
 *
 * 分工对齐上游 `BgmPoolViewModel`：**选择器由页面调**（本地 `pickExportPath` /
 * `pickImportPath` 只负责让用户挑路径），容器拿到路径后调 `exportToPath` /
 * `importFromPath` 做真正的打包、解包与落库。上游 `ExportPackageTo(uri)` /
 * `ImportPackagePicked(uri)` 就是这个形状。
 */
export class BgmPoolTransfer {
  /**
   * 让用户挑保存位置（上游 `ActivityResultContracts.CreateDocument("application/zip")`）。
   *
   * 返回 `undefined` 表示用户取消了。
   */
  static async pickExportPath(context: Context): Promise<string | undefined> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [BGM_TRANSFER_FILE_NAME];
    options.fileSuffixChoices = ['音乐包|.zip'];
    const uris = await new picker.DocumentViewPicker(context).save(options);
    const uri = uris[0];
    if (uri === undefined || uri.length === 0) {
      return undefined;
    }
    return uri;
  }

  /**
   * 让用户挑一个音乐包（上游 `ActivityResultContracts.OpenDocument(["application/zip"])`）。
   *
   * 返回 `undefined` 表示用户取消了。
   */
  static async pickImportPath(context: Context): Promise<string | undefined> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['音乐包|.zip'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined || uri.length === 0) {
      return undefined;
    }
    return uri;
  }

  /**
   * 导出音乐包到指定路径：先在暂存目录里摆好 `audio/` 与清单，整目录压成 zip，再写到 `uri`。
   *
   * 抛错表示打包或写盘失败。
   */
  static async exportToPath(context: Context, uri: string): Promise<BgmTransferSummary> {
    const summary = emptySummary();
    const groups = await BgmPoolStore.listGroups(context);
    const pools = await BgmPoolStore.listPools(context);
    const tracks = await appContainer().bgmPool.getAll(context);
    const members = await appContainer().bgmPool.getAllMembers(context);

    const poolNameById: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined) {
        poolNameById.set(pool.id, pool.name);
      }
    }
    const poolsByTrack: Map<string, string[]> = new Map<string, string[]>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined) {
        continue;
      }
      const poolName = poolNameById.get(member.poolId);
      if (poolName === undefined) {
        continue;
      }
      const list = poolsByTrack.get(member.trackId);
      if (list === undefined) {
        poolsByTrack.set(member.trackId, [poolName]);
      } else {
        list.push(poolName);
      }
    }

    const work = `${context.cacheDir}/bgm_export`;
    removeDirectory(work);
    const staging = `${work}/${Date.now()}`;
    const audioDir = `${staging}/${BGM_TRANSFER_AUDIO_DIR}`;
    fileIo.mkdirSync(audioDir, true);
    const zipPath = `${work}/package.zip`;
    try {
      const manifestGroups: ManifestGroup[] = [];
      for (let index = 0; index < groups.length; index++) {
        const group = groups[index];
        if (group === undefined) {
          continue;
        }
        manifestGroups.push({
          id: group.id,
          name: group.name,
          parentId: group.parentId,
          order: group.order,
          enabled: group.enabled
        });
      }
      const manifestPools: ManifestPool[] = [];
      for (let index = 0; index < pools.length; index++) {
        const pool = pools[index];
        if (pool === undefined) {
          continue;
        }
        manifestPools.push({
          name: pool.name,
          groupId: pool.groupId,
          order: pool.order,
          enabled: pool.enabled
        });
      }

      const manifestTracks: ManifestTrack[] = [];
      for (let index = 0; index < tracks.length; index++) {
        const track = tracks[index];
        if (track === undefined) {
          continue;
        }
        if (track.path.length === 0 || !fileIo.accessSync(track.path)) {
          // 上游 `missing++`：文件已丢的曲目整条跳过，不让包带着一条指向空处的记录。
          summary.skippedMissing++;
          continue;
        }
        const entryName = `${safeFilePart(track.name)}_${index}.${extensionOf(track.path)}`;
        const target = `${audioDir}/${entryName}`;
        fileIo.copyFileSync(track.path, target);
        const poolNames = poolsByTrack.get(track.id);
        manifestTracks.push({
          name: track.name,
          entryName: entryName,
          durationMs: track.durationMs,
          sizeBytes: track.sizeBytes,
          volume: track.volume,
          enabled: track.enabled,
          order: track.order,
          pools: poolNames === undefined ? [] : poolNames
        });
      }

      // 清单最后写：写到这一刻，前面每条音频都已落进暂存目录。
      const manifest: Manifest = {
        kind: BGM_TRANSFER_KIND,
        version: BGM_TRANSFER_VERSION,
        exportedAt: Date.now(),
        groups: manifestGroups,
        pools: manifestPools,
        tracks: manifestTracks
      };
      writeTextFile(`${staging}/${BGM_TRANSFER_MANIFEST}`, JSON.stringify(manifest));

      summary.groups = manifestGroups.length;
      summary.pools = manifestPools.length;
      summary.tracks = manifestTracks.length;

      // 压整个目录（保留 audio/ 的相对层级）；compressFiles 会把每个文件平铺到 zip 根。
      await zlib.compressFile(staging, zipPath, {});
      await BgmPoolTransfer.writeZipToUri(zipPath, uri);
      return summary;
    } finally {
      removeDirectory(work);
    }
  }

  /** 把打包好的 zip 写进用户选的路径。 */
  private static async writeZipToUri(zipPath: string, uri: string): Promise<void> {
    const input = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
    try {
      // 上游 `openOutputStream(uri)` 是「截断或新建」，所以这里必须带 CREATE。
      const output = fileIo.openSync(uri,
        fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.copyFileSync(input.fd, output.fd);
      } finally {
        fileIo.closeSync(output);
      }
    } finally {
      fileIo.closeSync(input);
    }
  }

  /**
   * 从指定路径导入音乐包：先整包解到缓存目录（校验条目数与总字节上限），再按清单落库。
   *
   * 坏包抛错（调用方转成提示）。
   */
  static async importFromPath(context: Context, uri: string): Promise<BgmTransferSummary> {
    const work = `${context.cacheDir}/bgm_import`;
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
      // zlib.decompressFile 要求目标目录已存在，否则报 900002 destination path is not an existing directory
      fileIo.mkdirSync(staging, true);
      await zlib.decompressFile(zipPath, staging);
      BgmPoolTransfer.validateExtracted(staging);
      const manifest = BgmPoolTransfer.readManifest(staging);
      return await BgmPoolTransfer.applyManifest(context, staging, manifest);
    } finally {
      removeDirectory(work);
    }
  }

  /** 解包后的限额检查：条目数与总字节，对齐上游 `MAX_ENTRY_COUNT` / `MAX_TOTAL_BYTES`。 */
  private static validateExtracted(root: string): void {
    const names: string[] = [];
    const total = collectEntries(root, '', names);
    if (names.length > BGM_TRANSFER_MAX_ENTRY) {
      throw new Error('音乐包条目数超过上限');
    }
    if (total > BGM_TRANSFER_MAX_BYTES) {
      throw new Error('音乐包体积超过上限');
    }
  }

  /** 读清单：只认 `manifest.json`，`kind` 必须对上，`tracks` 必须存在。 */
  private static readManifest(root: string): Manifest {
    const path = `${root}/${BGM_TRANSFER_MANIFEST}`;
    if (!fileIo.accessSync(path)) {
      throw new Error('音乐包缺少清单文件');
    }
    let parsed: Record<string, Object> | undefined = undefined;
    try {
      parsed = asRecord(JSON.parse(readTextFile(path)) as Object);
    } catch (error) {
      throw new Error('音乐包清单不是合法 JSON');
    }
    if (parsed === undefined) {
      throw new Error('音乐包清单不是合法 JSON');
    }
    if (recordString(parsed, 'kind', '') !== BGM_TRANSFER_KIND) {
      throw new Error('这个文件不是本软件导出的音乐包');
    }
    const rawTracks = recordArray(parsed, 'tracks');
    if (rawTracks.length === 0 && parsed['tracks'] === undefined) {
      throw new Error('音乐包清单缺少 tracks');
    }

    const groups: ManifestGroup[] = [];
    const rawGroups = recordArray(parsed, 'groups');
    for (let index = 0; index < rawGroups.length; index++) {
      const item = asRecord(rawGroups[index]);
      if (item === undefined) {
        continue;
      }
      const name = sanitizeGroupName(recordString(item, 'name', ''));
      if (name.length === 0) {
        continue;
      }
      groups.push({
        id: recordString(item, 'id', ''),
        name: name,
        parentId: recordString(item, 'parentId', ''),
        order: recordNumber(item, 'order', index),
        enabled: recordBoolean(item, 'enabled', true)
      });
    }

    const pools: ManifestPool[] = [];
    const rawPools = recordArray(parsed, 'pools');
    for (let index = 0; index < rawPools.length; index++) {
      const item = asRecord(rawPools[index]);
      if (item === undefined) {
        continue;
      }
      const name = sanitizePoolName(recordString(item, 'name', ''));
      if (name.length === 0) {
        continue;
      }
      pools.push({
        name: name,
        groupId: recordString(item, 'groupId', ''),
        order: recordNumber(item, 'order', index),
        enabled: recordBoolean(item, 'enabled', true)
      });
    }

    const tracks: ManifestTrack[] = [];
    for (let index = 0; index < rawTracks.length; index++) {
      const item = asRecord(rawTracks[index]);
      if (item === undefined) {
        continue;
      }
      const name = recordString(item, 'name', '');
      const entryName = recordString(item, 'entryName', '');
      if (name.length === 0 || entryName.length === 0) {
        continue;
      }
      tracks.push({
        name: name,
        entryName: entryName,
        durationMs: recordNumber(item, 'durationMs', 0),
        sizeBytes: recordNumber(item, 'sizeBytes', 0),
        volume: recordNumber(item, 'volume', 1),
        enabled: recordBoolean(item, 'enabled', true),
        order: recordNumber(item, 'order', index),
        pools: recordStrings(item, 'pools')
      });
    }

    return {
      kind: BGM_TRANSFER_KIND,
      version: recordNumber(parsed, 'version', BGM_TRANSFER_VERSION),
      exportedAt: recordNumber(parsed, 'exportedAt', 0),
      groups: groups,
      pools: pools,
      tracks: tracks
    };
  }

  /**
   * 把清单落库：分组 → 池 → 曲目 → 归属，四步都只增不删。
   */
  private static async applyManifest(context: Context, root: string, manifest: Manifest): Promise<BgmTransferSummary> {
    const summary = emptySummary();

    // ① 分组：旧 id → 新 id。父级可能排在后面，所以反复扫到一轮加不进任何行为止，
    //    父级落不了的挂根层（对齐上游 `importGroups`）。
    const groupIdMap: Map<string, string> = new Map<string, string>();
    const existingGroups = await BgmPoolStore.listGroups(context);
    const byParentName: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < existingGroups.length; index++) {
      const group = existingGroups[index];
      if (group !== undefined) {
        byParentName.set(`${group.parentId}\u0001${group.name}`, group.id);
      }
    }
    let pending = manifest.groups.slice();
    let progress = true;
    while (pending.length > 0 && progress) {
      progress = false;
      const next: ManifestGroup[] = [];
      for (let index = 0; index < pending.length; index++) {
        const group = pending[index];
        if (group === undefined) {
          continue;
        }
        let parentId = '';
        if (group.parentId.length > 0) {
          const mapped = groupIdMap.get(group.parentId);
          if (mapped === undefined) {
            next.push(group);
            continue;
          }
          parentId = mapped;
        }
        const key = `${parentId}\u0001${group.name}`;
        const known = byParentName.get(key);
        if (known !== undefined) {
          groupIdMap.set(group.id, known);
        } else {
          await BgmPoolStore.createGroup(context, group.name, parentId);
          const created = await appContainer().bgmPool.getGroups(context);
          let newId = '';
          for (let scan = 0; scan < created.length; scan++) {
            const candidate = created[scan];
            if (candidate !== undefined && candidate.parentId === parentId && candidate.name === group.name) {
              newId = candidate.id;
              break;
            }
          }
          if (newId.length === 0) {
            next.push(group);
            continue;
          }
          groupIdMap.set(group.id, newId);
          byParentName.set(key, newId);
          summary.groups++;
        }
        progress = true;
      }
      pending = next;
    }
    // 父级落不了的挂根层，别把整棵子树丢了。
    for (let index = 0; index < pending.length; index++) {
      const group = pending[index];
      if (group === undefined) {
        continue;
      }
      const key = `\u0001${group.name}`;
      const known = byParentName.get(key);
      if (known !== undefined) {
        groupIdMap.set(group.id, known);
        continue;
      }
      await BgmPoolStore.createGroup(context, group.name, '');
      const created = await appContainer().bgmPool.getGroups(context);
      for (let scan = 0; scan < created.length; scan++) {
        const candidate = created[scan];
        if (candidate !== undefined && candidate.parentId.length === 0 && candidate.name === group.name) {
          groupIdMap.set(group.id, candidate.id);
          byParentName.set(key, candidate.id);
          summary.groups++;
          break;
        }
      }
    }

    // ② 池：重名复用本机已有池，否则按包内分组新建。
    const poolIdByName: Map<string, string> = new Map<string, string>();
    const existingPools = await BgmPoolStore.listPools(context);
    for (let index = 0; index < existingPools.length; index++) {
      const pool = existingPools[index];
      if (pool !== undefined) {
        poolIdByName.set(pool.name, pool.id);
      }
    }
    for (let index = 0; index < manifest.pools.length; index++) {
      const pool = manifest.pools[index];
      if (pool === undefined) {
        continue;
      }
      const known = poolIdByName.get(pool.name);
      if (known !== undefined) {
        continue;
      }
      const groupId = pool.groupId.length > 0 ? (groupIdMap.get(pool.groupId) ?? '') : '';
      await BgmPoolStore.createPool(context, pool.name, groupId);
      const created = await appContainer().bgmPool.getPools(context);
      for (let scan = 0; scan < created.length; scan++) {
        const candidate = created[scan];
        if (candidate !== undefined && candidate.name === pool.name) {
          poolIdByName.set(pool.name, candidate.id);
          summary.pools++;
          break;
        }
      }
    }

    // ③ 曲目：同名复用本机那行（再导同一包不会多份副本），新行才复制音频。
    const targetDir = BgmPoolStore.directory(context);
    const members: BgmPoolMember[] = [];
    for (let index = 0; index < manifest.tracks.length; index++) {
      const track = manifest.tracks[index];
      if (track === undefined) {
        continue;
      }
      const audioPath = BgmPoolTransfer.resolveAudioEntry(root, track.entryName);
      let trackId = '';
      const existing = await appContainer().bgmPool.getByName(context, track.name);
      if (existing !== undefined) {
        trackId = existing.id;
      } else {
        if (audioPath.length === 0) {
          // 缺音频的曲目整条跳过，它声明的池归属一起不写。
          summary.skippedMissing++;
          continue;
        }
        const baseName = safeFilePart(track.name);
        const extension = extensionOf(audioPath);
        const target = collisionFreeName(targetDir, baseName, extension);
        try {
          fileIo.copyFileSync(audioPath, target);
        } catch (error) {
          summary.skippedMissing++;
          continue;
        }
        const stat = fileIo.statSync(target);
        if (stat.size <= 0) {
          if (fileIo.accessSync(target)) {
            fileIo.unlinkSync(target);
          }
          summary.skippedMissing++;
          continue;
        }
        const now = Date.now();
        const row: BgmTrack = {
          id: newTransferId(),
          name: track.name,
          path: target,
          durationMs: track.durationMs,
          sizeBytes: stat.size,
          order: track.order,
          enabled: track.enabled,
          volume: track.volume,
          createdAt: now,
          updatedAt: now
        };
        await appContainer().bgmPool.insert(context, row);
        trackId = row.id;
        summary.tracks++;
      }
      for (let poolIndex = 0; poolIndex < track.pools.length; poolIndex++) {
        const poolName = track.pools[poolIndex];
        if (poolName === undefined) {
          continue;
        }
        const poolId = poolIdByName.get(poolName);
        if (poolId === undefined) {
          continue;
        }
        members.push({ poolId: poolId, trackId: trackId, enabled: true });
      }
    }

    // ④ 归属：增量插行（ON CONFLICT IGNORE），不能走全量替换。
    if (members.length > 0) {
      await appContainer().bgmPool.insertMembers(context, members);
    }
    return summary;
  }

  /**
   * 定位包内音频：`entryName` 不许以 `/` 开头、不许含 `\`、不许有空段/`.`/`..`，
   * 拼出来的路径必须仍在 `audio/` 之下且是文件（对齐上游 `resolveAudioEntry`）。
   */
  private static resolveAudioEntry(root: string, entryName: string): string {
    if (entryName.length === 0 || entryName.charAt(0) === '/') {
      return '';
    }
    if (entryName.indexOf('\\') >= 0) {
      return '';
    }
    const segments = entryName.split('/');
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index];
      if (segment === undefined || segment.length === 0 || segment === '.' || segment === '..') {
        return '';
      }
    }
    const path = `${root}/${BGM_TRANSFER_AUDIO_DIR}/${entryName}`;
    if (!fileIo.accessSync(path)) {
      return '';
    }
    const stat = fileIo.statSync(path);
    if (stat.isDirectory()) {
      return '';
    }
    return path;
  }
}
