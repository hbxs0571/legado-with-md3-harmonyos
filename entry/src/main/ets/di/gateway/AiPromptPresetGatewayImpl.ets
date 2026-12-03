/**
 * `AiPromptPresetGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiPromptPresetRepository.kt`。
 *
 * 这个网关一半是同步方法，不是随手写成同步的——上游有真实的 UI 线程同步调用点：
 *
 * - `ui/book/read/ReadAiDelegate.kt:1128` `deletePresetSync(id)`
 * - `ui/book/read/ReadAiDelegate.kt:1160` `countByTaskTypeSync(...) == 0`
 * - `ui/book/read/ReadAiDelegate.kt:1161/1172` `savePresetsSync(...)`
 * - `ui/book/read/ReadAiDelegate.kt:1167` `getEnabledByTaskType(...)`
 * - `help/readaloud/cast/AiCastPresetStore.kt:435/545` 同上
 *
 * 返回值立刻参与「== 0 就写入内置预设」的分支判断，降级成 `Promise` 会把这段
 * 逻辑改成异步竞态。所以同步方法直连 `AiPromptPresetDao` 的 `*Sync` 实现
 * （`RdbQuery.querySync` / `executeSync`，SDK 原生同步接口，见
 * `@ohos.data.relationalStore.d.ts:4837/5322`），不经过 `AiRepository` 的异步包装。
 *
 * 四个异步方法则照上游走 `withContext(Dispatchers.IO)` 的等价路径，即本地仓储。
 */
import { AiPromptPreset } from '../../model/AiAssistant';
import { AiPromptPresetGateway } from '../../domain/gateway/AiPromptPresetGateway';
import { AiPromptPresetDao } from '../../data/dao/AiPromptPresetDao';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AiPromptPresetGatewayImpl implements AiPromptPresetGateway {
  getEnabledByTaskType(taskType: string): AiPromptPreset[] {
    return AiPromptPresetDao.getEnabledByTaskTypeSync(taskType);
  }

  countByTaskTypeSync(taskType: string): number {
    return AiPromptPresetDao.countByTaskTypeSync(taskType);
  }

  savePresetsSync(presets: AiPromptPreset[]): void {
    AiPromptPresetDao.upsertAllSync(presets);
  }

  deletePresetSync(id: string): void {
    AiPromptPresetDao.deleteSync(id);
  }

  async countByTaskType(taskType: string): Promise<number> {
    return appContainer().ai.countPromptPresets(appContext(), taskType);
  }

  async savePreset(preset: AiPromptPreset): Promise<void> {
    await appContainer().ai.savePromptPreset(appContext(), preset);
  }

  async savePresets(presets: AiPromptPreset[]): Promise<void> {
    await appContainer().ai.savePromptPresets(appContext(), presets);
  }

  async deletePreset(id: string): Promise<void> {
    await appContainer().ai.deletePromptPreset(appContext(), id);
  }
}
