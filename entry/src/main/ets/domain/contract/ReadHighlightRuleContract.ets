/**
 * 高亮规则域的状态契约。
 *
 * 逐项对齐上游 `ui/book/read/ReadHighlightRuleContract.kt`（22 行，全文）。
 * 上游注释：该域由 `ReadHighlightRuleDelegate` 独立持有，不再挂在 `ReadBookUiState` 上；
 * sheet 的开合仍由 `ReadBookUiState.sheetStack` 统一持有。故只有 UiState。
 */
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { BaseImportUiState, importStateIdle } from './UiStateBasics';

/**
 * 上游 `:13-22 HighlightRuleConfigUiState`（6 字段）。
 *
 * 字段语义照抄上游：
 * - `rules`：全部规则；
 * - `editingRule`：正在编辑的那条（新建时为空）；
 * - `showNewRule`：新建表单是否展开；
 * - `deleteRule`：待确认删除的那条（非空即弹确认框）；
 * - `importState`：批量导入流程状态；
 * - `presetImport`：当前批量弹层来自「预设规则」而非文件/URL 导入，**只影响标题与默认勾选**。
 */
export interface HighlightRuleConfigUiState {
  rules: ReaderHighlightRule[];
  editingRule: ReaderHighlightRule | undefined;
  showNewRule: boolean;
  deleteRule: ReaderHighlightRule | undefined;
  importState: BaseImportUiState<ReaderHighlightRule>;
  presetImport: boolean;
}

/** 上游 `HighlightRuleConfigUiState()` 的默认值。 */
export function emptyHighlightRuleConfigUiState(): HighlightRuleConfigUiState {
  return {
    rules: [],
    editingRule: undefined,
    showNewRule: false,
    deleteRule: undefined,
    importState: importStateIdle<ReaderHighlightRule>(),
    presetImport: false
  };
}
