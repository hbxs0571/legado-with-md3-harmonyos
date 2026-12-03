/**
 * `LocalPasswordGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/OtherConfigAuxiliaryRepositories.kt:56-95`
 * 的 `LocalPasswordRepository`。
 *
 * 上游只有一个方法 `setPassword(password: String?)`，但它内部有三分支（见该文件注释：
 * 空密码 / 密码未变 / 密码变了）。本地那三分支落在
 * `data/PrivateAccessRepository.ets` 的 `setLocalPassword` 里，本类只做一次转发——
 * 之所以不把逻辑写在这里，是因为 `PrivateAccessRepository` 还持有 salt/verifier/信封的
 * 全部键名与写盘顺序，把分支拆到两个类里必然漂移。
 *
 * 为什么不在这一层重复「空密码抛错」的页面契约：上游 `setPassword(null)` 就是清空，
 * 页面自己负责拦空输入（`AppPrivacySettingsPage.savePassword` 里已有这道判断）。
 * 这一层照上游语义办事，接受 `undefined` 并清空。
 */
import { LocalPasswordGateway } from '../../domain/gateway/OtherConfigAuxiliaryGateways';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

export class LocalPasswordGatewayImpl implements LocalPasswordGateway {
  /** 上游 `setPassword(password: String?)`：三分支见 `PrivateAccessRepository.setLocalPassword`。 */
  async setPassword(password: string | undefined): Promise<void> {
    await appContainer().privateAccess.setLocalPassword(appContext(), password);
  }
}
