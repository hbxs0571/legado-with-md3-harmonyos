/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ReadSettings } from '../model/settings/ReadSettings';

export interface ReadSettingsGateway {
  readonly currentSettings: ReadSettings;
  readonly settings: Promise<ReadSettings>;
  /**
   * 持久化 ReadSettings 的任意字段：transform 里 copy 谁，谁就落盘。
   * R1.5 之前只覆盖 46/102 个键，copy 到未覆盖的字段会被静默丢弃；现在实现侧的映射
   * 与 ReadSettings 一一对应，由 `ReadSettingsGatewayCoverageTest` 把关。
   * 只有被 transform 改动的键会产生写入。
   */
  update(transform: (value: ReadSettings) => ReadSettings): Promise<void>;
}
