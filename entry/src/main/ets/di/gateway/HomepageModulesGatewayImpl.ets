/**
 * `HomepageModulesGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/HomepageModulesRepository.kt`（105 行）。
 *
 * 20 个方法全是 DAO 直转，只有三处需要自己动手：
 * - `createCustomSet(name)`：上游 `HomepageCustomSet(id = "cs_${System.currentTimeMillis()}", name = name)`
 *   再 `upsert`，`sortOrder` 走实体默认值 0；
 * - `deleteCustomSet(id)`：**先 `moduleDao.deleteByCustomSetId(id)` 再 `customSetDao.delete(id)`**，
 *   顺序不能反，否则模块行会变成孤儿；
 * - `batchSetSortOrders` / `batchSetCustomSetSortOrders`：上游参数是 `Map<String, Int>`，
 *   本地 DAO 收 `Map<string, number>`，直接透传。
 *
 * 本地不走 `HomepageModuleRepository`（那是整表读写的导入导出缓存），网关直连 DAO，
 * 与上游网关只依赖 dao 的结构一致。
 */
import {
  CustomSetItem,
  ModuleItem
} from '../../domain/model/HomepageModels';
import { HomepageCustomSet } from '../../model/HomepageCustomSet';
import { HomepageModule } from '../../model/HomepageModule';
import { HomepageCustomSetDao } from '../../data/dao/HomepageCustomSetDao';
import { HomepageModuleDao } from '../../data/dao/HomepageModuleDao';
import { HomepageModulesGateway } from '../../domain/gateway/HomepageModulesGateway';
import { appContext } from '../AppContext';

export class HomepageModulesGatewayImpl implements HomepageModulesGateway {
  async flowEnabled(): Promise<ModuleItem[]> {
    const rows: HomepageModule[] = await HomepageModuleDao.flowEnabled(appContext());
    return rows.map((row: HomepageModule): ModuleItem => toModuleItem(row));
  }

  async flowAll(): Promise<ModuleItem[]> {
    const rows: HomepageModule[] = await HomepageModuleDao.flowAll(appContext());
    return rows.map((row: HomepageModule): ModuleItem => toModuleItem(row));
  }

  async flowBySource(sourceUrl: string): Promise<ModuleItem[]> {
    const rows: HomepageModule[] = await HomepageModuleDao.flowBySource(appContext(), sourceUrl);
    return rows.map((row: HomepageModule): ModuleItem => toModuleItem(row));
  }

  async getById(id: string): Promise<ModuleItem | undefined> {
    const row: HomepageModule | undefined = await HomepageModuleDao.getById(appContext(), id);
    return row === undefined ? undefined : toModuleItem(row);
  }

  async upsertAll(modules: ModuleItem[]): Promise<void> {
    const rows: HomepageModule[] = modules.map((item: ModuleItem): HomepageModule => toModuleEntity(item));
    await HomepageModuleDao.upsertAll(appContext(), rows);
  }

  async setEnabled(id: string, enabled: boolean): Promise<void> {
    await HomepageModuleDao.setEnabled(appContext(), id, enabled);
  }

  async setSortOrder(id: string, order: number): Promise<void> {
    await HomepageModuleDao.setSortOrder(appContext(), id, order);
  }

  async batchSetSortOrders(orders: Record<string, number>): Promise<void> {
    await HomepageModuleDao.batchSetSortOrders(appContext(), toOrderMap(orders));
  }

  async setCustomSetId(id: string, setId: string | undefined): Promise<void> {
    await HomepageModuleDao.setCustomSetId(appContext(), id, setId);
  }

  async setCustomSetTitle(id: string, title: string | undefined): Promise<void> {
    await HomepageModuleDao.setCustomSetTitle(appContext(), id, title);
  }

  async delete(id: string): Promise<void> {
    await HomepageModuleDao.delete(appContext(), id);
  }

  async deleteStale(sourceUrl: string, currentIds: string[]): Promise<void> {
    await HomepageModuleDao.deleteStale(appContext(), sourceUrl, currentIds);
  }

  async flowCustomSets(): Promise<CustomSetItem[]> {
    const rows: HomepageCustomSet[] = await HomepageCustomSetDao.flowAll(appContext());
    return rows.map((row: HomepageCustomSet): CustomSetItem => toCustomSetItem(row));
  }

  async getCustomSetById(id: string): Promise<CustomSetItem | undefined> {
    const row: HomepageCustomSet | undefined = await HomepageCustomSetDao.getById(appContext(), id);
    return row === undefined ? undefined : toCustomSetItem(row);
  }

  async upsertCustomSet(set: CustomSetItem): Promise<void> {
    await HomepageCustomSetDao.upsert(appContext(), toCustomSetEntity(set));
  }

  async setCustomSetSortOrder(id: string, order: number): Promise<void> {
    await HomepageCustomSetDao.setSortOrder(appContext(), id, order);
  }

  async batchSetCustomSetSortOrders(orders: Record<string, number>): Promise<void> {
    await HomepageCustomSetDao.batchSetSortOrders(appContext(), toOrderMap(orders));
  }

  /** 上游：`id = "cs_${System.currentTimeMillis()}"`，`sortOrder` 走实体默认值 0。 */
  async createCustomSet(name: string): Promise<CustomSetItem> {
    const entity: HomepageCustomSet = {
      id: `cs_${Date.now()}`,
      name: name,
      sortOrder: 0
    };
    await HomepageCustomSetDao.upsert(appContext(), entity);
    return toCustomSetItem(entity);
  }

  async renameCustomSet(id: string, name: string): Promise<void> {
    await HomepageCustomSetDao.rename(appContext(), id, name);
  }

  /** 上游：先删该分组下的模块，再删分组本身（顺序不能反，否则模块变孤儿）。 */
  async deleteCustomSet(id: string): Promise<void> {
    await HomepageModuleDao.deleteByCustomSetId(appContext(), id);
    await HomepageCustomSetDao.delete(appContext(), id);
  }
}

/** 上游 `HomepageModule.toModuleItem()`，16 字段一一对应。 */
function toModuleItem(row: HomepageModule): ModuleItem {
  return {
    id: row.id,
    sourceUrl: row.sourceUrl,
    moduleKey: row.moduleKey,
    type: row.type,
    title: row.title,
    customTitle: row.customTitle,
    customSetTitle: row.customSetTitle,
    args: row.args,
    layoutConfig: row.layoutConfig,
    url: row.url,
    isEnabled: row.isEnabled,
    customSetId: row.customSetId,
    isUserCreated: row.isUserCreated,
    sortOrder: row.sortOrder,
    sourceJsonHash: row.sourceJsonHash,
    syncedAt: row.syncedAt
  };
}

/** 上游 `ModuleItem.toModuleEntity()`。 */
function toModuleEntity(item: ModuleItem): HomepageModule {
  return {
    id: item.id,
    sourceUrl: item.sourceUrl,
    moduleKey: item.moduleKey,
    type: item.type,
    title: item.title,
    customTitle: item.customTitle,
    customSetTitle: item.customSetTitle,
    args: item.args,
    layoutConfig: item.layoutConfig,
    url: item.url,
    isEnabled: item.isEnabled,
    customSetId: item.customSetId,
    isUserCreated: item.isUserCreated,
    sortOrder: item.sortOrder,
    sourceJsonHash: item.sourceJsonHash,
    syncedAt: item.syncedAt
  };
}

/** 上游 `HomepageCustomSet.toCustomSetItem()`。 */
function toCustomSetItem(row: HomepageCustomSet): CustomSetItem {
  return {
    id: row.id,
    name: row.name,
    sortOrder: row.sortOrder
  };
}

/** 上游 `CustomSetItem.toCustomSetEntity()`。 */
function toCustomSetEntity(item: CustomSetItem): HomepageCustomSet {
  return {
    id: item.id,
    name: item.name,
    sortOrder: item.sortOrder
  };
}

/** 上游 `Map<String, Int>` ↔ 本地 DAO 的 `Map<string, number>`。 */
function toOrderMap(orders: Record<string, number>): Map<string, number> {
  const result: Map<string, number> = new Map<string, number>();
  Object.keys(orders).forEach((key: string) => {
    result.set(key, orders[key]);
  });
  return result;
}
