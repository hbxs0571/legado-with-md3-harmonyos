/**
 * 由上游 `ImportBookSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface ImportBookSettings {
  importBookPath?: string | undefined;
  bookImportFileName?: string | undefined;
  localBookImportSort?: number;
  remoteServerId?: number;
}
