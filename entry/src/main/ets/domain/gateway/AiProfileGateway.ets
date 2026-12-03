/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiProfileGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

/* 三个 Draft 类型上游定义在 domain/model/AiModels.kt，本地落在 model/AiGeneration.ets：
 * 该文件已是上游 AiModels.kt 的本地落位（其余模型都在那里），不另立第二套。 */
import { AiModelDraft, AiProfileDraft, AiProviderDraft } from '../../model/AiGeneration';

import { AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../../model/AiAssistant';
import { AiAvailableModel } from '../../model/AiGeneration';

export interface AiProfileGateway {
  observeProviders(): Promise<AiProviderProfile[]>;
  observeModels(): Promise<AiModelProfile[]>;
  observePresets(): Promise<AiTaskPreset[]>;
  getProvider(id: string): Promise<AiProviderProfile | undefined>;
  getModel(id: string): Promise<AiModelProfile | undefined>;
  getTaskPreset(taskType: string): Promise<AiTaskPresetConfig | undefined>;
  getProviderApiKey(providerId: string): Promise<string>;
  saveProvider(draft: AiProviderDraft): Promise<AiProviderProfile>;
  saveModel(draft: AiModelDraft): Promise<AiModelProfile>;
  importProviderModels(providerId: string, models: AiAvailableModel[]): Promise<AiModelProfile[]>;
  setDefaultModel(modelProfileId: string): Promise<AiTaskPresetConfig>;
  saveDefaultChatProfile(draft: AiProfileDraft): Promise<AiTaskPresetConfig>;
  saveTaskPreset(taskType: string, promptTemplate: string, temperature: number, maxOutputTokens: number): Promise<AiTaskPresetConfig>;
  deleteProvider(providerId: string): Promise<void>;
  deleteModel(modelId: string): Promise<void>;
}
