import { Server } from '../model/Server';
import { ServerDao } from './dao/ServerDao';

/** 批量导入结果，供界面如实反馈新增、覆盖与跳过的条数。 */
export interface ServerImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/** parseServers 的解析结果；skipped 记录无法解析成合法条目的数量。 */
export interface ServerParseOutcome {
  servers: Server[];
  skipped: number;
}

/**
 * 服务器配置仓储，对齐上游 `servers` 表（Room 实体 Server.kt，5 列）。
 *
 * 批1 结构对齐：本地此前多一列 `sourceJson` 存整条 JSON 原文，且 `type` 存 INTEGER。
 * 上游 `type` 是 `enum class TYPE { WEBDAV }`，Room 内置枚举转换器按名字存成 TEXT，
 * 所以列是 `type TEXT NOT NULL`、取值 "WEBDAV"；`config` 才是存 WebDavConfig JSON 的列。
 * 现在列结构与上游一致，`sourceJson` 不再存在。
 *
 * 采用合并导入语义：同主键（id）覆盖、其余新增，本地独有条目保留。
 * 注意：本仓储只服务备份包里 servers.json 的读写，WebDAV 客户端的账号密码
 * 存于 WebDavConfigStore（preferences），读路径不经过本仓储。
 */
export class ServerRepository {
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedServers: Server[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<Server[]> {
    let servers: Server[] = [];
    try {
      servers = await ServerDao.all(context);
    } catch (error) {
      console.error(`服务器配置读取失败：${error instanceof Error ? error.message : String(error)}`);
      servers = [];
    }
    ServerRepository.cachedServers = ServerRepository.copyServers(servers);
    return ServerRepository.copyServers(ServerRepository.cachedServers);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): Server[] {
    return ServerRepository.copyServers(ServerRepository.cachedServers);
  }

  /**
   * 按 id 取一条，对齐上游 `ServerDao.kt` 的 `get(id)`。
   *
   * 远程书籍页用它判断 `remoteServerId` 指向的服务器还在不在（上游
   * `RemoteBookViewModel.kt:126-152 initData` 拿不到就回落默认配置）。
   */
  static get(id: number): Server | undefined {
    const hit = ServerRepository.cachedServers.find((item: Server) => item.id === id);
    return hit === undefined ? undefined : ServerRepository.copyServer(hit);
  }

  /**
   * 新建一条服务器配置时用的主键，对齐上游 `Server.kt` 的 `id = System.currentTimeMillis()`。
   *
   * 上游主键是毫秒时间戳；本地同一毫秒内连续新建会撞主键，被 INSERT OR REPLACE 顶掉，
   * 所以在已有缓存上往后挪到第一个空位（与 `toServer` 处理批量导入撞号的思路一致）。
   */
  static nextId(): number {
    let candidate = Date.now();
    while (ServerRepository.cachedServers.some((item: Server) => item.id === candidate)) {
      candidate += 1;
    }
    return candidate;
  }

  /**
   * 新增或覆盖单条，对齐上游 `ServerDao.kt` 的 `insert` / `update`。
   *
   * 远程书籍页的「服务器配置」表单只改一条，不能借整表写回（`save`）：
   * 那条路径先 `DELETE FROM servers` 再全量插，任何一处并发读都会看到空表。
   * 这里排进同一条串行队列，保证与 `save` / `importServers` 不交错。
   */
  static saveOne(context: Context, server: Server): Promise<void> {
    const operation = ServerRepository.saveQueue.then(async (): Promise<void> => {
      try {
        await ServerDao.insert(context, [server]);
      } catch (error) {
        throw new Error(`服务器配置写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      const next: Server[] = ServerRepository.copyServers(ServerRepository.cachedServers);
      const index = next.findIndex((item: Server) => item.id === server.id);
      if (index >= 0) {
        next[index] = ServerRepository.copyServer(server);
      } else {
        next.push(ServerRepository.copyServer(server));
      }
      ServerRepository.cachedServers = next;
    });
    ServerRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 删除单条，对齐上游 `ServerDao.kt` 的 `delete(server)`。 */
  static deleteOne(context: Context, server: Server): Promise<void> {
    const operation = ServerRepository.saveQueue.then(async (): Promise<void> => {
      try {
        await ServerDao.deleteById(context, server.id);
      } catch (error) {
        throw new Error(`服务器配置删除失败：${error instanceof Error ? error.message : String(error)}`);
      }
      ServerRepository.cachedServers =
        ServerRepository.cachedServers.filter((item: Server) => item.id !== server.id);
    });
    ServerRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 导出为与上游同形的 JSON 数组。
   *
   * 上游备份走 GSON 序列化整个实体（5 个键，config 为 null 时不输出）；
   * 这里按上游 `Server.kt` 的字段声明序重建，再拼成数组（2 空格缩进对齐 GSON prettyPrinting）。
   */
  static exportServers(servers: Server[]): string {
    if (servers.length === 0) { return '[]'; }
    const parts: string[] = [];
    for (let index = 0; index < servers.length; index++) {
      const server = servers[index];
      if (server === undefined) { continue; }
      if (!Number.isFinite(server.id)) { continue; }
      parts.push(ServerRepository.stringify(server));
    }
    if (parts.length === 0) { return '[]'; }
    return `[\n${parts.join(',\n')}\n]`;
  }

  /**
   * 解析 servers.json 的明文（可能是 JSON 数组或单个对象）。
   * 与 RuleSubImporter 同构，但 id 缺失时不能只取 Date.now()：同一毫秒内多条
   * 会撞主键、被 INSERT OR REPLACE 顶掉，故用 assignedIds 保证同批不重。
   */
  static parseServers(text: string): ServerParseOutcome {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return { servers: [], skipped: 1 };
    }
    try {
      if (trimmed.startsWith('[')) {
        const servers: Server[] = [];
        const assignedIds: number[] = [];
        let skipped = 0;
        const rawItems: string[] = ServerRepository.splitArray(trimmed);
        rawItems.forEach((itemText: string) => {
          const server = ServerRepository.toServer(itemText, assignedIds);
          if (server === undefined) {
            skipped += 1;
          } else {
            servers.push(server);
          }
        });
        return { servers: servers, skipped: skipped };
      }
      if (trimmed.startsWith('{')) {
        const server = ServerRepository.toServer(trimmed, []);
        if (server === undefined) {
          return { servers: [], skipped: 1 };
        }
        return { servers: [server], skipped: 0 };
      }
    } catch (_) {
      // 落到下面统一按「格式不可识别」处理。
    }
    return { servers: [], skipped: 1 };
  }

  /** 把一条原始 JSON 原文转换成服务器配置；不可序列化或形态不符时返回 undefined。 */
  private static toServer(json: string, assignedIds: number[]): Server | undefined {
    let raw: Record<string, Object>;
    try {
      const parsed: Object = JSON.parse(json);
      if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
        return undefined;
      }
      raw = parsed as Record<string, Object>;
    } catch (_) {
      return undefined;
    }
    const rawId = raw['id'];
    const rawName = raw['name'];
    const rawType = raw['type'];
    const rawConfig = raw['config'];
    const rawSort = raw['sortNumber'];
    let id = typeof rawId === 'number' && Number.isFinite(rawId) && rawId > 0 ? rawId : Date.now();
    while (assignedIds.includes(id)) {
      id += 1;
    }
    assignedIds.push(id);
    // type 上游是枚举名 TEXT；旧备份里可能是数字，按上游唯一取值 WEBDAV 归位。
    let type: string = 'WEBDAV';
    if (typeof rawType === 'string' && rawType.length > 0) {
      type = rawType;
    }
    return {
      id: id,
      name: typeof rawName === 'string' ? rawName : '',
      type: type,
      // config 是上游 String?，缺省必须是 undefined（入库写 null），不能给 ''。
      config: typeof rawConfig === 'string' ? rawConfig : undefined,
      sortNumber: typeof rawSort === 'number' && Number.isFinite(rawSort) ? rawSort : 0
    };
  }

  /** 合并导入：同主键（id）覆盖、其余新增，非法主键计 skipped 后跳过。 */
  static async importServers(context: Context, incoming: Server[]): Promise<ServerImportOutcome> {
    const next: Server[] = ServerRepository.copyServers(ServerRepository.cachedServers);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((server: Server) => {
      if (!ServerRepository.isServer(server)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: Server) => item.id === server.id);
      if (existingIndex >= 0) {
        next[existingIndex] = server;
        updated += 1;
      } else {
        next.push(server);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await ServerRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, servers: Server[]): Promise<Server[]> {
    const operation = ServerRepository.saveQueue.then(async (): Promise<Server[]> => {
      try {
        await ServerRepository.replaceAll(context, servers);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`服务器配置写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      ServerRepository.cachedServers = ServerRepository.copyServers(servers);
      return ServerRepository.copyServers(servers);
    });
    ServerRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用走 SAVEPOINT。 */
  private static async replaceAll(context: Context, servers: Server[]): Promise<void> {
    await ServerDao.deleteAll(context);
    await ServerDao.insert(context, servers);
  }

  /** 单条还原成上游 JSON 形状；键序照 Server.kt 字段声明序，null 不输出。 */
  private static stringify(server: Server): string {
    const out: Record<string, Object> = {};
    out['id'] = server.id;
    out['name'] = server.name;
    out['type'] = server.type;
    if (server.config !== undefined && server.config !== null) { out['config'] = server.config; }
    out['sortNumber'] = server.sortNumber;
    return JSON.stringify(out, null, 2);
  }

  /** 把顶层数组拆成每个元素的原文，逐条解析；单条坏数据只影响它自己。 */
  private static splitArray(text: string): string[] {
    const result: string[] = [];
    let depth = 0;
    let inString = false;
    let escaped = false;
    let start = -1;
    for (let index = 0; index < text.length; index++) {
      const ch = text.charAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch === '\\') {
          escaped = true;
        } else if (ch === '"') {
          inString = false;
        }
        continue;
      }
      if (ch === '"') {
        inString = true;
        continue;
      }
      if (ch === '{' || ch === '[') {
        if (depth === 0) { start = index; }
        depth += 1;
        continue;
      }
      if (ch === '}' || ch === ']') {
        depth -= 1;
        if (depth === 0 && start >= 0) {
          result.push(text.substring(start, index + 1));
          start = -1;
        }
      }
    }
    return result;
  }

  private static copyServer(server: Server): Server {
    return {
      id: server.id,
      name: server.name,
      type: server.type,
      config: server.config,
      sortNumber: server.sortNumber
    };
  }

  private static copyServers(servers: Server[]): Server[] {
    return servers.map((server: Server) => ServerRepository.copyServer(server));
  }

  private static isServer(value: Server): boolean {
    return value !== null && value !== undefined && typeof value === 'object' &&
      typeof value.id === 'number' && Number.isFinite(value.id) && value.id > 0;
  }
}
