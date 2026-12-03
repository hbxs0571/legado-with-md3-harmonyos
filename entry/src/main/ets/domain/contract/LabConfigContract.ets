/**
 * 实验性设置页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/labConfig/LabConfigContract.kt`（20 行，全文）：
 * `LabConfigUiState`（2 字段）/ `LabConfigIntent`（3 类）/ `LabConfigEffect`（1 类）。
 *
 * 写法沿用 `bookSource/SearchContract.ets:10` 的自注：ArkTS 没有密封类，
 * 用「带 kind 判别字段的接口 + 构造工厂」表达 sealed interface。
 */
import { LabSettings } from '../model/settings/LabSettings';

/**
 * 上游 `:6-10 LabConfigUiState`。
 *
 * `pageEstimateDiagnosticCount` 是「当前累计的分页估算诊断条数」，>0 时导出按钮才可用。
 */
export interface LabConfigUiState {
  settings: LabSettings;
  pageEstimateDiagnosticCount: number;
}

/** 上游 `LabConfigUiState()` 的默认值：设置全空、诊断 0 条。 */
export function emptyLabConfigUiState(): LabConfigUiState {
  return { settings: {}, pageEstimateDiagnosticCount: 0 };
}

/** 上游 `:12-16 LabConfigIntent` 三类的判别值。 */
export type LabConfigIntentKind = 'SetEnabled' | 'SetEInkDisplay' | 'ExportPageEstimateDiagnostics';

/** 上游 `LabConfigIntent`：三个动作，只有前两个带参。 */
export interface LabConfigIntent {
  kind: LabConfigIntentKind;
  /** 仅 `SetEnabled` / `SetEInkDisplay` 使用。 */
  value: boolean;
}

/** 上游 `SetEnabled(value)`。 */
export function labConfigIntentSetEnabled(value: boolean): LabConfigIntent {
  return { kind: 'SetEnabled', value: value };
}

/** 上游 `SetEInkDisplay(value)`。 */
export function labConfigIntentSetEInkDisplay(value: boolean): LabConfigIntent {
  return { kind: 'SetEInkDisplay', value: value };
}

/** 上游 `ExportPageEstimateDiagnostics`（无参）。 */
export function labConfigIntentExportPageEstimateDiagnostics(): LabConfigIntent {
  return { kind: 'ExportPageEstimateDiagnostics', value: false };
}

/** 上游 `:18-20 LabConfigEffect`：只有「把诊断文本交给分享面板」一支。 */
export interface LabConfigEffect {
  kind: string;
  text: string;
}

/** 上游 `SharePageEstimateDiagnostics(text)`。 */
export function labConfigEffectSharePageEstimateDiagnostics(text: string): LabConfigEffect {
  return { kind: 'SharePageEstimateDiagnostics', text: text };
}
