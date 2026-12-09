import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import {
  BgmPool,
  BgmPoolGroup,
  BgmPoolMember,
  BgmPoolRepository,
  BgmTrack
} from '../../data/repository/BgmPoolRepository';
import { GroupSlot, PoolSlot } from '../../data/repository/VoicePoolRepository';
import {
  CastGroupRow,
  CastMemberRow,
  CastPoolDetail,
  CastPoolRow,
  castGroupRow,
  castMemberRow,
  castPoolRow
} from './CastPoolModels';
import { BgmSceneRepository } from '../../data/repository/CastRepository';
import { appContainer } from '../../di/AppContainer';

/**
 * 背景音乐池：配乐库、分组树、池与成员的增删改查。
 *
 * 对齐上游 `help/readaloud/cast/BgmPoolStore.kt`（425 行）：
 * - 偏好名 `cast_prefs` 与三个键 `bgmFadeIn` / `bgmFadeOut` / `bgmMasterVolume` 逐字照抄，
 *   这样 Android 备份里的配置能直接读回来；
 * - 分组是**可嵌套实体**（`bgm_pool_groups.parentId` 指回本表，空串 = 根层），行为等同文件夹；
 *   与角色声音池不同的是 `bgm_pools` **没有 groupName 列**，显示路径由 `listPools()` 现查分组树填；
 * - 成员计数**只按还在的配乐算**（`alive` 过滤），否则会出现 (4/4) 却列不出成员的情况；
 * - 实际播放音量 = 总音量 × 曲目自身音量 × 段内音量（三层乘积，本文件只负责前两层）；
 * - 拖拽排序松手才落库，落库走 `saveSlots()` 的事务。
 */
export const BGM_POOL_PREFS_NAME: string = 'cast_prefs';
export const BGM_POOL_KEY_FADE_IN: string = 'bgmFadeIn';
export const BGM_POOL_KEY_FADE_OUT: string = 'bgmFadeOut';
export const BGM_POOL_KEY_VOLUME: string = 'bgmMasterVolume';
export const BGM_POOL_MAX_NAME: number = 12;
export const BGM_POOL_MAX_GROUP_NAME: number = 12;
export const BGM_POOL_GROUP_SEPARATOR: string = '/';
/** 上游 `BgmPoolStore.DIR`：导入的音频副本目录（相对 `filesDir`）。 */
export const BGM_POOL_DIR: string = 'bgm';

/** 上游 `BgmPoolStore.ImportResult(added, skipped)`。 */
export interface BgmImportResult {
  added: number;
  skipped: number;
}

/** 主键生成：与 `CastRepository.newCastId()` / `VoicePoolRepository.newPoolId()` 同式。 */
function newBgmId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

export class BgmPoolStore {
  private static store: preferences.Preferences | undefined = undefined;

  /**
   * 上游 `@Volatile var volumeVersion`：总音量每改一次就 +1，
   * 朗读侧配乐轨靠它发现「用户刚拖了滑杆」，下一帧按新音量重设。
   */
  static volumeVersion: number = 0;

  private static async prefs(context: Context): Promise<preferences.Preferences> {
    const cached = BgmPoolStore.store;
    if (cached !== undefined) {
      return cached;
    }
    const store = await preferences.getPreferences(context, BGM_POOL_PREFS_NAME);
    BgmPoolStore.store = store;
    return store;
  }

  // ===== 偏好：淡入淡出与总音量 =====

  /** 上游 `fadeIn()`：默认开。 */
  static async fadeIn(context: Context): Promise<boolean> {
    const store = await BgmPoolStore.prefs(context);
    return await store.get(BGM_POOL_KEY_FADE_IN, true) as boolean;
  }

  /** 上游 `fadeOut()`：默认开。 */
  static async fadeOut(context: Context): Promise<boolean> {
    const store = await BgmPoolStore.prefs(context);
    return await store.get(BGM_POOL_KEY_FADE_OUT, true) as boolean;
  }

  /** 上游 `setFade(enabled, fadeIn)`：按方向写各自的键。 */
  static async setFade(context: Context, enabled: boolean, fadeIn: boolean): Promise<void> {
    const store = await BgmPoolStore.prefs(context);
    await store.put(fadeIn ? BGM_POOL_KEY_FADE_IN : BGM_POOL_KEY_FADE_OUT, enabled);
    await store.flush();
  }

  /** 上游 `volume()`：总音量，默认 1，夹在 0..1。 */
  static async volume(context: Context): Promise<number> {
    const store = await BgmPoolStore.prefs(context);
    const raw = await store.get(BGM_POOL_KEY_VOLUME, 1) as number;
    if (!Number.isFinite(raw)) {
      return 1;
    }
    return Math.min(1, Math.max(0, raw));
  }

  /** 上游 `setVolume()`：写盘后自增 `volumeVersion`。 */
  static async setVolume(context: Context, volume: number): Promise<void> {
    const next = Math.min(1, Math.max(0, volume));
    const store = await BgmPoolStore.prefs(context);
    await store.put(BGM_POOL_KEY_VOLUME, next);
    await store.flush();
    BgmPoolStore.volumeVersion++;
  }

  // ===== 配乐库 =====

  /** 上游 `list()`。 */
  static async list(context: Context): Promise<BgmTrack[]> {
    return appContainer().bgmPool.getAll(context);
  }

  /** 上游 `setEnabled(id, enabled)`。 */
  static async setEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    await appContainer().bgmPool.setEnabled(context, id, enabled, Date.now());
  }

  /** 上游 `setTrackVolume(id, volume)`：曲目自身音量，夹在 0..1。 */
  static async setTrackVolume(context: Context, id: string, volume: number): Promise<void> {
    const next = Math.min(1, Math.max(0, volume));
    await appContainer().bgmPool.setVolume(context, id, next, Date.now());
  }

  /**
   * 上游 `renameTrack(id, name)`：空名或重名返回 false。
   *
   * 改名要连带改场景标记：`BgmSceneMark` 记的是 poolName + trackName 两个名字，
   * 只改库里的行会让已分配的场景指向一个不存在的曲目名（上游 `renameTrackInPools`）。
   */
  static async renameTrack(context: Context, id: string, name: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return false;
    }
    const track = await appContainer().bgmPool.getTrack(context, id);
    if (track === undefined) {
      return false;
    }
    if (track.name === trimmed) {
      return true;
    }
    const existing = await appContainer().bgmPool.getByName(context, trimmed);
    if (existing !== undefined && existing.id !== id) {
      return false;
    }
    const now = Date.now();
    await appContainer().bgmPool.setName(context, id, trimmed, now);
    const poolNames = await appContainer().bgmPool.getPoolNamesOfTrack(context, id);
    await appContainer().bgmScene.renameTrackInPools(context, track.name, trimmed, poolNames, now);
    return true;
  }

  /** 上游 `saveOrder(ids)`：按传入顺序逐个写 order（值是下标，不乘 10）。 */
  static async saveOrder(context: Context, ids: string[]): Promise<void> {
    for (let index = 0; index < ids.length; index++) {
      const id = ids[index];
      if (id === undefined) {
        continue;
      }
      await appContainer().bgmPool.setOrder(context, id, index);
    }
  }

  /** 上游 `delete(track)`：先清成员关系，再删行，最后删应用内副本文件。 */
  static async delete(context: Context, track: BgmTrack): Promise<void> {
    await appContainer().bgmPool.clearTrackMembership(context, track.id);
    await appContainer().bgmPool.delete(context, track.id);
    try {
      if (track.path.length > 0 && fileIo.accessSync(track.path)) {
        fileIo.unlinkSync(track.path);
      }
    } catch (error) {
      console.error(`[BgmPoolStore] 删除配乐副本失败: ${error}`);
    }
  }

  /** 上游 `DIR` 对应的绝对目录，不存在时建出来。 */
  static directory(context: Context): string {
    const dir = `${context.filesDir}/${BGM_POOL_DIR}`;
    if (!fileIo.accessSync(dir)) {
      fileIo.mkdirSync(dir, true);
    }
    return dir;
  }

  /**
   * 上游 `import(uris)`：把选中的音频复制进应用私有目录。
   *
   * 三条与上游一致的规矩：同名（按去掉扩展名的基名判）**不覆盖直接跳过**；
   * 目标文件名带时间戳避免磁盘上互踩；复制后长度为 0 视为失败并删掉残文件。
   */
  static async importFiles(context: Context, uris: string[]): Promise<BgmImportResult> {
    const directory = BgmPoolStore.directory(context);
    let added = 0;
    let skipped = 0;
    let order = await appContainer().bgmPool.count(context);
    for (let index = 0; index < uris.length; index++) {
      const uri = uris[index];
      if (uri === undefined || uri.length === 0) {
        skipped++;
        continue;
      }
      const displayName = BgmPoolStore.fileNameOf(uri);
      const dot = displayName.lastIndexOf('.');
      const baseName = dot <= 0 ? displayName : displayName.substring(0, dot);
      const extension = dot <= 0 ? 'mp3' : displayName.substring(dot + 1);
      if (baseName.length === 0) {
        skipped++;
        continue;
      }
      const existing = await appContainer().bgmPool.getByName(context, baseName);
      if (existing !== undefined) {
        skipped++;
        continue;
      }
      const target = `${directory}/${baseName}_${Date.now()}.${extension}`;
      let copied = false;
      try {
        const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
        try {
          fileIo.copyFileSync(source.fd, target);
        } finally {
          fileIo.closeSync(source);
        }
        copied = true;
      } catch (error) {
        console.error(`[BgmPoolStore] 复制配乐失败: ${error}`);
      }
      let size = 0;
      if (copied) {
        try {
          size = fileIo.statSync(target).size;
        } catch (_) {
          size = 0;
        }
      }
      if (!copied || size <= 0) {
        try {
          if (fileIo.accessSync(target)) {
            fileIo.unlinkSync(target);
          }
        } catch (_) {
        }
        skipped++;
        continue;
      }
      order++;
      const now = Date.now();
      const durationMs = await BgmPoolStore.readDuration(target);
      const track: BgmTrack = {
        id: newBgmId(),
        name: baseName,
        path: target,
        durationMs: durationMs,
        sizeBytes: size,
        order: order * 10,
        enabled: true,
        volume: 1,
        createdAt: now,
        updatedAt: now
      };
      await appContainer().bgmPool.insert(context, track);
      added++;
    }
    return { added: added, skipped: skipped };
  }

  /**
   * 上游 `readDuration(file)`：读容器时长（毫秒），读不出来返回 0。
   *
   * 上游用 `MediaMetadataRetriever`；本地对应 `AVMetadataExtractor.fetchMetadata()`，
   * 它的 `duration` 是**毫秒字符串**（`@ohos.multimedia.media.d.ts:979`）。
   */
  private static async readDuration(path: string): Promise<number> {
    let extractor: media.AVMetadataExtractor | undefined = undefined;
    try {
      extractor = await media.createAVMetadataExtractor();
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      try {
        extractor.fdSrc = { fd: file.fd };
        const metadata = await extractor.fetchMetadata();
        const raw = metadata.duration;
        if (raw === undefined) {
          return 0;
        }
        const parsed = Number.parseInt(raw, 10);
        return Number.isNaN(parsed) ? 0 : parsed;
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      console.error(`[BgmPoolStore] 读取音频时长失败: ${error}`);
      return 0;
    } finally {
      if (extractor !== undefined) {
        try {
          await extractor.release();
        } catch (_) {
        }
      }
    }
  }

  /** 从 uri 末段取文件名（含扩展名）。 */
  private static fileNameOf(uri: string): string {
    const cut = uri.lastIndexOf('/');
    return cut < 0 ? uri : uri.substring(cut + 1);
  }

  // ===== 分组树 =====

  /** 分组 id → 显示路径（根层是空串），上溯守卫 32 层防坏数据成环。 */
  static async pathByGroupId(context: Context): Promise<Map<string, string>> {
    const groups = await appContainer().bgmPool.getGroups(context);
    const idSet: Set<string> = new Set<string>();
    const byId: Map<string, BgmPoolGroup> = new Map<string, BgmPoolGroup>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      idSet.add(group.id);
      byId.set(group.id, group);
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
      result.set(group.id, segments.join(BGM_POOL_GROUP_SEPARATOR));
    }
    return result;
  }

  /** 上游 `listGroups()`：孤儿（parentId 不在表里）按根层处理，DFS 产出 depth / path / usable。 */
  static async listGroups(context: Context): Promise<CastGroupRow[]> {
    const groups = await appContainer().bgmPool.getGroups(context);
    const idSet: Set<string> = new Set<string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        idSet.add(group.id);
      }
    }
    const byParent: Map<string, BgmPoolGroup[]> = new Map<string, BgmPoolGroup[]>();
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
    byParent.forEach((bucket: BgmPoolGroup[]): void => {
      bucket.sort((left: BgmPoolGroup, right: BgmPoolGroup): number => {
        if (left.order !== right.order) {
          return left.order - right.order;
        }
        return left.name < right.name ? -1 : (left.name > right.name ? 1 : 0);
      });
    });
    const rows: CastGroupRow[] = [];
    BgmPoolStore.walkGroups(byParent, '', 0, '', true, rows);
    return rows;
  }

  private static walkGroups(byParent: Map<string, BgmPoolGroup[]>, parentId: string, depth: number,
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
      const path = parentPath.length === 0 ? group.name : `${parentPath}${BGM_POOL_GROUP_SEPARATOR}${group.name}`;
      const usable = parentUsable && group.enabled;
      out.push(castGroupRow(group.id, group.name, group.parentId, path, depth, group.order, group.enabled, usable));
      BgmPoolStore.walkGroups(byParent, group.id, depth + 1, path, usable, out);
    }
  }

  /** 上游 `listPools()`：成员计数只按还在的配乐算，groupName 现查分组树。 */
  static async listPools(context: Context): Promise<CastPoolRow[]> {
    const groups = await BgmPoolStore.listGroups(context);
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
    const tracks = await appContainer().bgmPool.getAll(context);
    const alive: Set<string> = new Set<string>();
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track !== undefined) {
        alive.add(track.id);
      }
    }
    const members = await appContainer().bgmPool.getAllMembers(context);
    const totalByPool: Map<string, number> = new Map<string, number>();
    const enabledByPool: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member === undefined || !alive.has(member.trackId)) {
        continue;
      }
      const total = totalByPool.get(member.poolId);
      totalByPool.set(member.poolId, (total === undefined ? 0 : total) + 1);
      if (member.enabled) {
        const enabled = enabledByPool.get(member.poolId);
        enabledByPool.set(member.poolId, (enabled === undefined ? 0 : enabled) + 1);
      }
    }
    const pools = await appContainer().bgmPool.getPools(context);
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
        false,
        total === undefined ? 0 : total,
        enabledCount === undefined ? 0 : enabledCount,
        ''
      ));
    }
    return rows;
  }

  /** 上游 `poolDetail()`：池 + 成员（配乐没有引擎，`engineName` 留空）。 */
  static async poolDetail(context: Context, poolId: string): Promise<CastPoolDetail | undefined> {
    const pools = await BgmPoolStore.listPools(context);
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
    const members = await appContainer().bgmPool.getMembers(context, poolId);
    const enabledById: Map<string, boolean> = new Map<string, boolean>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        enabledById.set(member.trackId, member.enabled);
      }
    }
    const tracks = await appContainer().bgmPool.getAll(context);
    const rows: CastMemberRow[] = [];
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track === undefined) {
        continue;
      }
      const enabled = enabledById.get(track.id);
      if (enabled === undefined) {
        continue;
      }
      rows.push(castMemberRow(track.id, track.name, '', enabled));
    }
    return { pool: pool, members: rows };
  }

  /** 上游 `enabledPoolNames()`：可用的池（自己开着且整条祖先链都开着）。 */
  static async enabledPoolNames(context: Context): Promise<string[]> {
    const pools = await BgmPoolStore.listPools(context);
    const result: string[] = [];
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.enabled && pool.groupEnabled) {
        result.push(pool.name);
      }
    }
    return result;
  }

  /**
   * 上游 `playableTracksOfPool(poolName)`：池启用 + 成员启用 + 文件还在。
   *
   * 三条缺一不可——池关掉整池静音，成员关掉单曲静音，文件丢了要静默跳过
   * （不能因为一条配乐被删就让整段朗读报错）。
   */
  static async playableTracksOfPool(context: Context, poolName: string): Promise<BgmTrack[]> {
    const pool = await appContainer().bgmPool.getPoolByName(context, poolName);
    if (pool === undefined || !pool.enabled) {
      return [];
    }
    const members = await appContainer().bgmPool.getMembers(context, pool.id);
    const enabledIds: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined && member.enabled) {
        enabledIds.add(member.trackId);
      }
    }
    if (enabledIds.size === 0) {
      return [];
    }
    const tracks = await appContainer().bgmPool.getEnabled(context);
    const result: BgmTrack[] = [];
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track === undefined || !enabledIds.has(track.id)) {
        continue;
      }
      let exists = false;
      try {
        exists = track.path.length > 0 && fileIo.accessSync(track.path);
      } catch (_) {
        exists = false;
      }
      if (exists) {
        result.push(track);
      }
    }
    return result;
  }

  // ===== 池的增删改 =====

  /** 上游 `createPool(name, groupId)`：名字 1..12 字、全局不能重名。 */
  static async createPool(context: Context, name: string, groupId: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0 || trimmed.length > BGM_POOL_MAX_NAME) {
      return false;
    }
    const existing = await appContainer().bgmPool.getPoolByName(context, trimmed);
    if (existing !== undefined) {
      return false;
    }
    const now = Date.now();
    const pool: BgmPool = {
      id: newBgmId(),
      name: trimmed,
      groupId: groupId,
      order: await BgmPoolStore.nextPoolOrder(context, groupId),
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().bgmPool.insertPool(context, pool);
    return true;
  }

  /** 上游 `updatePool(id, name, groupId)`：换组时重新取该组的末尾 order。 */
  static async updatePool(context: Context, id: string, name: string, groupId: string): Promise<boolean> {
    const pool = await appContainer().bgmPool.getPool(context, id);
    if (pool === undefined) {
      return false;
    }
    const trimmed = name.trim();
    if (trimmed.length === 0 || trimmed.length > BGM_POOL_MAX_NAME) {
      return false;
    }
    const other = await appContainer().bgmPool.getPoolByName(context, trimmed);
    if (other !== undefined && other.id !== id) {
      return false;
    }
    const moved = pool.groupId !== groupId;
    const next: BgmPool = {
      id: pool.id,
      name: trimmed,
      groupId: groupId,
      order: moved ? await BgmPoolStore.nextPoolOrder(context, groupId) : pool.order,
      enabled: pool.enabled,
      createdAt: pool.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().bgmPool.updatePool(context, next);
    return true;
  }

  /** 上游 `nextPoolOrder(groupId)`：同组最大 order + 1。 */
  private static async nextPoolOrder(context: Context, groupId: string): Promise<number> {
    const pools = await appContainer().bgmPool.getPools(context);
    let maxOrder = 0;
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.groupId === groupId && pool.order > maxOrder) {
        maxOrder = pool.order;
      }
    }
    return maxOrder + 1;
  }

  /** 上游 `deletePool(id)`：先清成员再删池，配乐本身留在库里。 */
  static async deletePool(context: Context, id: string): Promise<void> {
    await appContainer().bgmPool.clearMembers(context, id);
    await appContainer().bgmPool.deletePoolById(context, id);
  }

  /** 上游 `setPoolEnabled(id, enabled)`。 */
  static async setPoolEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    const pool = await appContainer().bgmPool.getPool(context, id);
    if (pool === undefined) {
      return;
    }
    const next: BgmPool = {
      id: pool.id,
      name: pool.name,
      groupId: pool.groupId,
      order: pool.order,
      enabled: enabled,
      createdAt: pool.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().bgmPool.updatePool(context, next);
  }

  // ===== 分组的增删改 =====

  /** 上游 `validGroupName(name)`：非空、不超 12 字、不含分隔符。 */
  static validGroupName(name: string): boolean {
    return name.length > 0 && name.length <= BGM_POOL_MAX_GROUP_NAME &&
      name.indexOf(BGM_POOL_GROUP_SEPARATOR) < 0;
  }

  /** 上游 `createGroup(name, parentId)`：同级不能重名。 */
  static async createGroup(context: Context, name: string, parentId: string): Promise<boolean> {
    const trimmed = name.trim();
    if (!BgmPoolStore.validGroupName(trimmed)) {
      return false;
    }
    const groups = await appContainer().bgmPool.getGroups(context);
    const siblings = groups.filter((group: BgmPoolGroup): boolean => group.parentId === parentId);
    let maxOrder = 0;
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling === undefined) {
        continue;
      }
      if (sibling.name === trimmed) {
        return false;
      }
      if (sibling.order > maxOrder) {
        maxOrder = sibling.order;
      }
    }
    const now = Date.now();
    const group: BgmPoolGroup = {
      id: newBgmId(),
      name: trimmed,
      parentId: parentId,
      order: maxOrder + 1,
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().bgmPool.insertGroup(context, group);
    return true;
  }

  /** 上游 `renameGroup(groupId, newName)`：同父下重名拒绝。 */
  static async renameGroup(context: Context, groupId: string, newName: string): Promise<boolean> {
    const trimmed = newName.trim();
    if (!BgmPoolStore.validGroupName(trimmed)) {
      return false;
    }
    const group = await appContainer().bgmPool.getGroup(context, groupId);
    if (group === undefined) {
      return false;
    }
    const groups = await appContainer().bgmPool.getGroups(context);
    for (let index = 0; index < groups.length; index++) {
      const sibling = groups[index];
      if (sibling !== undefined && sibling.parentId === group.parentId && sibling.name === trimmed &&
        sibling.id !== groupId) {
        return false;
      }
    }
    const next: BgmPoolGroup = {
      id: group.id,
      name: trimmed,
      parentId: group.parentId,
      order: group.order,
      enabled: group.enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().bgmPool.updateGroups(context, [next]);
    return true;
  }

  /** 上游 `dissolveGroup(groupId)`：子组上提到父级，池按顺序接在父级已有池之后。 */
  static async dissolveGroup(context: Context, groupId: string): Promise<boolean> {
    const group = await appContainer().bgmPool.getGroup(context, groupId);
    if (group === undefined) {
      return false;
    }
    const now = Date.now();
    const parentId = group.parentId;
    const groups = await appContainer().bgmPool.getGroups(context);
    for (let index = 0; index < groups.length; index++) {
      const child = groups[index];
      if (child !== undefined && child.parentId === groupId) {
        await appContainer().bgmPool.setGroupParent(context, child.id, parentId, now);
      }
    }
    const pools = await appContainer().bgmPool.getPools(context);
    const moved: BgmPool[] = [];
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
        order: order,
        enabled: pool.enabled,
        createdAt: pool.createdAt,
        updatedAt: now
      });
    }
    if (moved.length > 0) {
      await appContainer().bgmPool.updatePools(context, moved);
    }
    await appContainer().bgmPool.deleteGroupById(context, groupId);
    return true;
  }

  /** 上游 `setGroupEnabled(groupId, enabled)`。 */
  static async setGroupEnabled(context: Context, groupId: string, enabled: boolean): Promise<void> {
    const group = await appContainer().bgmPool.getGroup(context, groupId);
    if (group === undefined) {
      return;
    }
    const next: BgmPoolGroup = {
      id: group.id,
      name: group.name,
      parentId: group.parentId,
      order: group.order,
      enabled: enabled,
      createdAt: group.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().bgmPool.updateGroups(context, [next]);
  }

  /** 上游 `moveGroupToParent(groupId, parentId)`：禁止挂到自身或子孙（上溯守卫 32 层）。 */
  static async moveGroupToParent(context: Context, groupId: string, parentId: string): Promise<boolean> {
    if (groupId === parentId) {
      return false;
    }
    const group = await appContainer().bgmPool.getGroup(context, groupId);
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
        const parent = await appContainer().bgmPool.getGroup(context, cursor);
        cursor = parent === undefined ? '' : parent.parentId;
        guard++;
      }
    }
    if (group.parentId === parentId) {
      return true;
    }
    await appContainer().bgmPool.setGroupParent(context, groupId, parentId, Date.now());
    return true;
  }

  /** 上游 `movePoolToGroup(poolId, groupId)`：同组直接返回。 */
  static async movePoolToGroup(context: Context, poolId: string, groupId: string): Promise<void> {
    const pool = await appContainer().bgmPool.getPool(context, poolId);
    if (pool === undefined || pool.groupId === groupId) {
      return;
    }
    await appContainer().bgmPool.setPoolSlot(context, poolId, groupId,
      await BgmPoolStore.nextPoolOrder(context, groupId), Date.now());
  }

  /** 上游 `saveSlots()`：拖拽排序松手后一次落库。 */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[]): Promise<void> {
    await appContainer().bgmPool.saveSlots(context, poolSlots, groupSlots, Date.now());
  }

  // ===== 成员 =====

  /** 上游 `setMemberEnabled(poolId, trackId, enabled)`。 */
  static async setMemberEnabled(context: Context, poolId: string, trackId: string,
    enabled: boolean): Promise<void> {
    await appContainer().bgmPool.setMemberEnabled(context, poolId, trackId, enabled);
  }

  /** 上游 `setMembers(poolId, trackIds)`：整组覆盖。 */
  static async setMembers(context: Context, poolId: string, trackIds: Set<string>): Promise<void> {
    await appContainer().bgmPool.setMembers(context, poolId, trackIds);
  }

  /** 上游 `memberTrackIds(poolId)`。 */
  static async memberTrackIds(context: Context, poolId: string): Promise<Set<string>> {
    const members = await appContainer().bgmPool.getMembers(context, poolId);
    const result: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        result.add(member.trackId);
      }
    }
    return result;
  }

  /** 上游 `allTrackPairs()`：库里所有配乐的 (id, 名字)，供成员选择器用。 */
  static async allTrackPairs(context: Context): Promise<string[][]> {
    const tracks = await appContainer().bgmPool.getAll(context);
    const result: string[][] = [];
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track !== undefined) {
        result.push([track.id, track.name]);
      }
    }
    return result;
  }
}
