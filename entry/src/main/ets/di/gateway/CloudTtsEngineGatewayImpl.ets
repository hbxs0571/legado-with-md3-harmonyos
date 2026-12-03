/**
 * `CloudTtsEngineGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/CloudTtsEngineRepository.kt`。
 *
 * 五个方法全是仓储直转，唯一的口径差在 `delete`：
 * 上游 `delete(engine: CloudTtsEngine)` 收整个实体，本地仓储 `delete(context, id: string)`
 * 只收主键 —— 这里取 `engine.id` 转一次。
 *
 * `observeAll` 与 `getAll` 在上游是同一个查询的两种消费方式（Flow 与一次性读），
 * 本地没有 Flow，两者都转发 `getAll`。
 */
import { CloudTtsEngine } from '../../model/CloudTtsModels';
import { CloudTtsEngineGateway } from '../../domain/gateway/CloudTtsEngineGateway';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

export class CloudTtsEngineGatewayImpl implements CloudTtsEngineGateway {
  async observeAll(): Promise<CloudTtsEngine[]> {
    return appContainer().cloudTtsEngine.getAll(appContext());
  }

  async getAll(): Promise<CloudTtsEngine[]> {
    return appContainer().cloudTtsEngine.getAll(appContext());
  }

  async get(id: string): Promise<CloudTtsEngine | undefined> {
    return appContainer().cloudTtsEngine.get(appContext(), id);
  }

  async upsert(engine: CloudTtsEngine): Promise<void> {
    await appContainer().cloudTtsEngine.upsert(appContext(), engine);
  }

  /** 上游收整个实体，本地仓储只收主键。 */
  async delete(engine: CloudTtsEngine): Promise<void> {
    await appContainer().cloudTtsEngine.delete(appContext(), engine.id);
  }
}
