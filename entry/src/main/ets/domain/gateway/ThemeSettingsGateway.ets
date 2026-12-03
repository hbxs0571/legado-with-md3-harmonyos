/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ThemeSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ThemeSettings } from '../model/settings/ThemeSettings';

export interface ThemeSettingsGateway {
  readonly currentSettings: ThemeSettings;
  readonly settings: Promise<ThemeSettings>;
  /**
   * 仅持久化 gateway 映射声明的 59 个配置键。
   * ThemeSettings 是包含主题包专用字段的 61 字段读模型；ThemeSettings.customMode 与
   * ThemeSettings.bookInfoInputColor 仍须由主题包事务写入，不能在此处 copy 后期待自动落盘。
   */
  update(transform: (value: ThemeSettings) => ThemeSettings): Promise<void>;
}
