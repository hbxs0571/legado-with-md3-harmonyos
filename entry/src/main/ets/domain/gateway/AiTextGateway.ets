/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiTextGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 *
 * 与 `ai/AiTextGateway.ets` 的关系：那份是「本地已有实现」的接口，这里是从上游 domain 层
 * 逐条转出来的契约层接口，两者暂时并存，实现侧由 `di/gateway/AiTextGatewayImpl.ets` 桥接。
 *
 * 两处形态差异（上游 `Result<T>` 与 `Flow<T>` 本地都没有对应物）：
 * - `generate` / `fetchModels` 上游返回 `Result<T>`，本地改成「成功即返回、失败抛异常」，
 *   调用方 try/catch 与上游 `isSuccess` 判断等价；
 * - `generateStream` 上游是 `Flow<AiStreamEvent>`，本地改成传入事件回调 `emit`。
 */

import { AiAvailableModel, AiGenerateRequest, AiGenerateResponse, AiProviderConfig,
  AiStreamEvent } from '../../model/AiGeneration';

/** 流式事件回调（对齐上游 `Flow<AiStreamEvent>` 的收集端）。 */
export type AiStreamEmit = (event: AiStreamEvent) => void;

export interface AiTextGateway {
  generate(request: AiGenerateRequest): Promise<AiGenerateResponse>;
  generateStream(request: AiGenerateRequest, emit: AiStreamEmit): Promise<void>;
  fetchModels(provider: AiProviderConfig): Promise<AiAvailableModel[]>;
}
