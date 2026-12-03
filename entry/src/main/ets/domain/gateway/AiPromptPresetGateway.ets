/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiPromptPresetGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { AiPromptPreset } from '../../model/AiAssistant';

export interface AiPromptPresetGateway {
  getEnabledByTaskType(taskType: string): AiPromptPreset[];
  countByTaskTypeSync(taskType: string): number;
  savePresetsSync(presets: AiPromptPreset[]): void;
  deletePresetSync(id: string): void;
  countByTaskType(taskType: string): Promise<number>;
  savePreset(preset: AiPromptPreset): Promise<void>;
  savePresets(presets: AiPromptPreset[]): Promise<void>;
  deletePreset(id: string): Promise<void>;
}
