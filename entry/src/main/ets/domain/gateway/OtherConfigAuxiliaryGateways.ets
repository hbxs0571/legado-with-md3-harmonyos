/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/OtherConfigAuxiliaryGateways.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

export interface DirectLinkRule {
  uploadUrl: string;
  downloadUrlRule: string;
  summary: string;
  compress?: boolean;
}

export interface DirectLinkSettingsGateway {
  loadRule(): Promise<DirectLinkRule>;
  loadDefaultRules(): Promise<DirectLinkRule[]>;
  saveRule(rule: DirectLinkRule): Promise<void>;
  testRule(rule: DirectLinkRule): Promise<string>;
}

export interface LocalPasswordGateway {
  setPassword(password: string | undefined): Promise<void>;
}

export interface OtherConfigSystemGateway {
  isProcessTextEnabled(): boolean;
  setProcessTextEnabled(enabled: boolean): Promise<void>;
  clearWebViewData(): Promise<void>;
}
