// 引擎运行时持久化实现（P1）。
//
// 引擎通过 BookSourceRuntimeStore 拿到宿主的书源与回写登录态，它自己不开数据库。
// 这里把两个方法接到本地仓储：
//   getBookSource                → 仓储缓存找条 → LegadoSourceMapper 投影成引擎 BookSource → 补三载体
//   updateBookSourceLoginRuntime → 三载体写进 caches 表 → 引擎下次取书源时带上
//
// 三载体的存放位置对齐上游 `BaseSource.kt:137-276`：不在书源实体里，而在 `caches` 表，
// 键为 `sourceVariable_<key>` / `loginHeader_<key>` / `userInfo_<key>`（key 即 bookSourceUrl），
// 其中 userInfo 加密存储。上游 `CacheManager` 的注释也说明它们是短期令牌、不进备份，
// 本地 `BackupRepository` 同样不导出 caches。
import {
  BookSource as EngineBookSource,
  BookSourceRuntimePersistence
} from '@legado/sourceengine';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { CacheManager } from '../data/repository/CacheManager';
import { LegadoSourceMapper } from './LegadoSourceMapper';
import { appContainer } from '../di/AppContainer';

export class BookSourceRuntimePersistenceImpl implements BookSourceRuntimePersistence {
  private readonly context: Context;

  constructor(context: Context) {
    this.context = context;
  }

  async getBookSource(bookSourceUrl: string): Promise<EngineBookSource | null> {
    const all = appContainer().bookSource.getAll();
    for (const local of all) {
      if (local.bookSourceUrl === bookSourceUrl) {
        const engine = LegadoSourceMapper.fromLocal(local);
        // 引擎执行脚本前会用这里的返回值覆盖 snapshot 的三载体，所以必须带上持久化值，
        // 否则「已登录」状态在每次冷启动后丢失。
        engine.variable = await CacheManager.getVariable(this.context, bookSourceUrl);
        engine.loginHeader = await CacheManager.getLoginHeader(this.context, bookSourceUrl);
        engine.loginInfo = await CacheManager.getLoginInfo(this.context, bookSourceUrl);
        return engine;
      }
    }
    return null;
  }

  async updateBookSourceLoginRuntime(bookSourceUrl: string, variable: string, loginHeader: string,
    loginInfo: string): Promise<void> {
    const all = appContainer().bookSource.getAll();
    const exists = all.some((r): boolean => r.bookSourceUrl === bookSourceUrl);
    if (!exists) {
      return;
    }
    // 与上游 putVariable / putLoginHeader / putLoginInfo 的语义一致：
    // 空串不是「清空」，只有显式删除才清（引擎传的是 string，空串表示「本次未改动」）。
    if (variable.length > 0) {
      await CacheManager.putVariable(this.context, bookSourceUrl, variable);
    }
    if (loginHeader.length > 0) {
      await CacheManager.putLoginHeader(this.context, bookSourceUrl, loginHeader);
    }
    if (loginInfo.length > 0) {
      await CacheManager.putLoginInfo(this.context, bookSourceUrl, loginInfo);
    }
  }
}
