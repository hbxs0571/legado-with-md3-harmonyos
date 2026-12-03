/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookSourceCheckGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

export enum BookSourceCheckStatus {
  Pending = 'Pending',
  Running = 'Running',
  Succeeded = 'Succeeded',
  Failed = 'Failed',
  Cancelled = 'Cancelled',
}

export enum BookSourceCheckFailure {
  CheckFailed = 'CheckFailed',
  SourceMissing = 'SourceMissing',
  SaveFailed = 'SaveFailed',
  Incomplete = 'Incomplete',
}

export interface BookSourceCheckResult {
  status: BookSourceCheckStatus;
  failure?: BookSourceCheckFailure | undefined;
  detail?: string | undefined;
}

export interface BookSourceCheckState {
  isRunning?: boolean;
  total?: number;
  completed?: number;
  currentSourceName?: string;
  results?: Record<string, BookSourceCheckResult>;
}

export interface BookSourceCheckGateway {
  readonly state: Promise<BookSourceCheckState>;
  check(sourceIds: string[], keyword: string): Promise<void>;
}
