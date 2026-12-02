import { relationalStore } from '@kit.ArkData';
import { RdbMigration } from './RdbMigration';
import { RdbMigrationV23 } from './v23_AddMissingUpstreamTables';
import { RdbMigrationV24 } from './v24_ExpandSourceTables';

/**
 * 迁移总表：按 toVersion 升序排列，RdbSchema.ensure() 在建表后依次执行。
 *
 * 为什么是「列表」而不是「按 from→to 查找」：
 * 本地库没有上游 Room 那种严格版本链（Room 每一版都有 from/to 对），
 * 老库可能停在任意版本、也可能是第一次装（空库）。按 toVersion 顺序全跑一遍，
 * 每个迁移自己幂等，能同时覆盖「全新安装」「从任意旧版升级」两条路径，
 * 不必维护一张 O(n²) 的版本对表。
 *
 * 新增一版的做法：写 `vNN_xxx.ets` 实现 RdbMigration，追加到下面数组末尾，
 * 并把 RdbSchema.version 同步改成 NN。
 */
export class RdbMigrations {
  /** 全部迁移，升序。 */
  private static readonly all: RdbMigration[] = [
    new RdbMigrationV23(),
    new RdbMigrationV24()
  ];

  /**
   * 从当前库版本升到目标版本。
   *
   * 只跑 `toVersion > currentVersion` 的迁移：已经升过的版本不再重跑，
   * 避免每次冷启动都做一遍 PRAGMA + ALTER 检查。
   *
   * @param store 已打开的库
   * @param targetVersion 目标版本（= RdbSchema.version）
   */
  static async upgrade(store: relationalStore.RdbStore, targetVersion: number): Promise<void> {
    const currentVersion = store.version;
    for (let index = 0; index < RdbMigrations.all.length; index++) {
      const migration = RdbMigrations.all[index];
      if (migration === undefined) { continue; }
      if (migration.toVersion <= currentVersion) { continue; }
      if (migration.toVersion > targetVersion) { continue; }
      await migration.run(store);
    }
  }
}
