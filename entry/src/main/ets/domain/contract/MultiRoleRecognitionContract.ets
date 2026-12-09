/**
 * 多角色识别页契约（状态 / Intent / Effect）。逐项对齐上游
 * `ui/book/readaloud/cast/MultiRoleRecognitionViewModel.kt`（96 行，全文）。
 *
 * 上游三个成员：
 * - `MultiRoleRecognitionUiState(config, preview, errorRes)`：`config` 是四个符号位，
 *   `preview` 是按当前符号生成的示例标记，`errorRes` 是最近一次保存失败的原因
 *   （`0` = 无错误）。本地把 `errorRes: Int` 换成 `errorText: string`——鸿蒙侧没有
 *   `R.string` 资源号，容器在写状态前就用 `CastSyntaxStore.errorText` 转成文案，
 *   页面只管显示（语义等价，且避免把资源 id 带进契约层）。
 * - `MultiRoleRecognitionIntent`：`SetSymbol(field, value)` / `Reset`。
 * - `save(config)`：整组校验通过才落库并刷新预览；非法只回填 `errorRes`，**配置不动**。
 *
 * 上游 `CastSymbolField` 是四个枚举值；本地用字符串字面量联合，与
 * `data/CastSyntaxStore.ets` 的 `withCastSymbol(config, field, value)` 同一套取值。
 */
import { CastSyntaxConfig, CastSyntaxValidationError, defaultCastSyntaxConfig } from '../../data/repository/CastSyntaxStore';

/** 四个可配置的标记符号位（上游 `enum class CastSymbolField`）。 */
export type CastSymbolField = 'markStart' | 'markEnd' | 'poolStart' | 'poolEnd';

/** 上游 `MultiRoleRecognitionUiState`。 */
export interface MultiRoleRecognitionUiState {
  config: CastSyntaxConfig;
  preview: string;
  /** 最近一次保存失败的原因；空串 = 无错误（上游 `errorRes == 0`）。 */
  errorText: string;
}

export function emptyMultiRoleRecognitionUiState(): MultiRoleRecognitionUiState {
  return { config: defaultCastSyntaxConfig(), preview: '', errorText: '' };
}

/** 上游 `sealed interface MultiRoleRecognitionIntent` 的两支。 */
export type MultiRoleRecognitionIntentKind = 'SetSymbol' | 'Reset';

export interface MultiRoleRecognitionIntent {
  kind: MultiRoleRecognitionIntentKind;
  /** `SetSymbol` 用。 */
  field: CastSymbolField;
  /** `SetSymbol` 用（未 trim，容器照上游 `copy(... = value.trim())` 处理）。 */
  value: string;
}

export function multiRoleIntentSetSymbol(field: CastSymbolField, value: string): MultiRoleRecognitionIntent {
  return { kind: 'SetSymbol', field: field, value: value };
}

export function multiRoleIntentReset(): MultiRoleRecognitionIntent {
  return { kind: 'Reset', field: 'markStart', value: '' };
}

/**
 * 保存结果（上游 `save()` 的两条分支）。
 * - `Saved`：校验通过，`config`/`preview` 已按落库后的值刷新；
 * - `Rejected`：校验失败，`config` 保持原值，`errorText` 是原因文案。
 */
export type MultiRoleRecognitionEffectKind = 'Saved' | 'Rejected';

export interface MultiRoleRecognitionEffect {
  kind: MultiRoleRecognitionEffectKind;
  message: string;
}

export function multiRoleEffectSaved(): MultiRoleRecognitionEffect {
  return { kind: 'Saved', message: '' };
}

export function multiRoleEffectRejected(message: string): MultiRoleRecognitionEffect {
  return { kind: 'Rejected', message: message };
}

/** 把校验结果映射成提示文案；`none` 返回空串（上游 `stringRes()` 的 0 分支）。 */
export function castErrorText(error: CastSyntaxValidationError): string {
  if (error === 'none') {
    return '';
  }
  return error === 'empty' ? '符号不能为空'
    : error === 'too_long' ? '单个符号最多 4 个字符'
      : '符号之间不能重复，池分隔也不能与包裹符号相同';
}
