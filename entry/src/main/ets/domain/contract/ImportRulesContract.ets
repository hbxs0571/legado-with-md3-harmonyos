import { ImportStatus } from './UiStateBasics';

/**
 * 批量导入确认面板的共享契约。
 *
 * 上游有五个同形的导入 ViewModel：
 *   ui/association/ImportDictRuleViewModel.kt      (129 行)  主键 name
 *   ui/association/ImportTxtTocRuleViewModel.kt    (130 行)  主键 id
 *   ui/association/ImportReplaceRuleViewModel.kt   (144 行)  主键 id + 分组
 *   ui/association/ImportThemeViewModel.kt         (126 行)  主键 themeName
 *   ui/association/ImportRssSourceViewModel.kt     (201 行)  主键 sourceUrl + 三个合并开关
 *
 * 五者的 UI 状态形状完全一致（`allSources` / `checkSources` / `selectStatus` 三个同长数组，
 * 加 `isSelectAll` / `selectCount` 两个派生量），对应的五个 Dialog
 * （ImportDictRuleDialog.kt 等）列表项布局也一样：一行勾选框 + 主标题 + 副标题 +
 * 「新增 / 已有」状态字。
 *
 * 所以这里共用一份界面状态契约，条目差异用 `ImportCandidate` 承载；
 * 五个容器各自保留自己的解析分支、查重语义与落库路径，不在这里抽象掉。
 *
 * 上游没有的字段一个都不加：
 *   - `errorMessage` 对应上游 `errorLiveData`（`ImportError:${localizedMessage}`）
 *   - `successCount` 对应上游 `successLiveData`（`allSources.size`，为 0 时界面显示 wrong_format）
 *   - `loading` 对应上游 Dialog 里 `WaitDialog` 的显隐（`importSource` 期间）
 */

/** 导入候选条目：上游各实体的公共展示面。 */
export interface ImportCandidate {
  /** 查重用的主键：DictRule 取 name、TxtTocRule/ReplaceRule 取 id 的字符串形式、Theme 取 themeName、RssSource 取 sourceUrl。 */
  key: string;
  /** 主标题：上游各 Dialog 的 `cbSourceName.text`。 */
  title: string;
  /** 副标题：DictRule 取 urlRule、TxtTocRule 取 chapterRule、RssSource 取 sourceUrl，其余为空串。 */
  subtitle: string;
  /** 本地是否已有同主键条目：上游 `checkSources[index] != null`，界面据此显示「已有 / 新增」。 */
  exists: boolean;
  /**
   * 上游 `ImportStatus` 四态（New/Update/Existing/Error，见 `ImportState.kt:12-17`）。
   * 其余五个二态导入容器不传此字段，面板回退到 `exists` 的「新增 / 已有」；
   * HTTP TTS 导入走四态，回填后「更新」不会被错显成「已有」。
   */
  status?: ImportStatus;
}

/** 批量导入面板状态。 */
export interface ImportRulesUiState {
  /** 全部待导入候选，与 `selected` 同长。 */
  candidates: ImportCandidate[];
  /** 勾选状态，与 `candidates` 同长；已存在的条目默认不勾选（上游 `selectStatus.add(source == null)` 及其变体）。 */
  selected: boolean[];
  /** 导入期间为 true，界面据此显示等待提示（上游 `WaitDialog`）。 */
  loading: boolean;
  /** 解析失败文案；空串表示没有错误。上游 `errorLiveData`。 */
  errorMessage: string;
  /** 解析成功的条目数；为 0 且无错误时界面显示「格式不对」。上游 `successLiveData`。 */
  successCount: number;
  /** 导入完成后为 true，界面据此关闭面板（上游 `finally` 回调里 `dismissAllowingStateLoss()`）。 */
  finished: boolean;
}

/** 空状态：初始没有候选、没有错误。 */
export function emptyImportRulesUiState(): ImportRulesUiState {
  return {
    candidates: [],
    selected: [],
    loading: false,
    errorMessage: '',
    successCount: 0,
    finished: false
  };
}

/**
 * 状态模型：五个容器共用。
 *
 * 之所以不用 `emptyImportRulesUiState()` 的对象字面量直接当状态，是因为容器要在
 * `bindStateSink` 时推一份**副本**出去（页面拿到后不会被容器的后续修改影响）。
 * ArkTS 不支持对象展开，只能逐字段显式复制。
 */
export class ImportRulesUiStateModel implements ImportRulesUiState {
  candidates: ImportCandidate[] = [];
  selected: boolean[] = [];
  loading: boolean = false;
  errorMessage: string = '';
  successCount: number = 0;
  finished: boolean = false;

  clone(): ImportRulesUiStateModel {
    const next = new ImportRulesUiStateModel();
    next.candidates = this.candidates.slice(0);
    next.selected = this.selected.slice(0);
    next.loading = this.loading;
    next.errorMessage = this.errorMessage;
    next.successCount = this.successCount;
    next.finished = this.finished;
    return next;
  }
}

/** 意图种类。 */
export enum ImportRulesIntentKind {
  /** 切换某一行勾选。 */
  Toggle = 'Toggle',
  /** 全选 / 取消全选（上游 `tvFooterLeft` 的一键切换）。 */
  ToggleAll = 'ToggleAll',
  /** 确认导入勾选条目（上游 `tvOk`）。 */
  Confirm = 'Confirm',
  /** 取消并关闭（上游 `tvCancel`）。 */
  Cancel = 'Cancel',
  /** 覆盖导入时的分组名（仅 ReplaceRule / RssSource 用）。 */
  SetGroupName = 'SetGroupName',
  /** 分组是否追加而非覆盖（仅 ReplaceRule / RssSource 用）。 */
  SetAddGroup = 'SetAddGroup'
}

/** 扁平槽位意图：ArkTS 联合类型不好做，沿用项目里其他契约的写法。 */
export interface ImportRulesIntent {
  kind: ImportRulesIntentKind;
  /** Toggle 的行号。 */
  index: number;
  /** SetGroupName 的分组名。 */
  textValue: string;
  /** SetAddGroup 的开关值。 */
  boolValue: boolean;
}

export function importRulesIntentToggle(index: number): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.Toggle, index: index, textValue: '', boolValue: false };
}

export function importRulesIntentToggleAll(): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.ToggleAll, index: -1, textValue: '', boolValue: false };
}

export function importRulesIntentConfirm(): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.Confirm, index: -1, textValue: '', boolValue: false };
}

export function importRulesIntentCancel(): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.Cancel, index: -1, textValue: '', boolValue: false };
}

export function importRulesIntentSetGroupName(groupName: string): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.SetGroupName, index: -1, textValue: groupName, boolValue: false };
}

export function importRulesIntentSetAddGroup(addGroup: boolean): ImportRulesIntent {
  return { kind: ImportRulesIntentKind.SetAddGroup, index: -1, textValue: '', boolValue: addGroup };
}

/** 效果种类。 */
export enum ImportRulesEffectKind {
  /** 导入完成，宿主据此刷新列表。 */
  Imported = 'Imported',
  /** 解析或落库失败，宿主弹提示。 */
  Failed = 'Failed'
}

/** 效果。 */
export interface ImportRulesEffect {
  kind: ImportRulesEffectKind;
  /** Failed 的文案；Imported 时为导入条数。 */
  message: string;
}

export function importRulesEffectImported(count: number): ImportRulesEffect {
  return { kind: ImportRulesEffectKind.Imported, message: `${count}` };
}

export function importRulesEffectFailed(message: string): ImportRulesEffect {
  return { kind: ImportRulesEffectKind.Failed, message: message };
}

/** 全选判定：上游 `isSelectAll` —— 任一未勾选即为 false。 */
export function importRulesIsSelectAll(selected: boolean[]): boolean {
  let all = true;
  selected.forEach((value: boolean) => {
    if (!value) {
      all = false;
    }
  });
  return all;
}

/** 已勾选数量：上游 `selectCount`。 */
export function importRulesSelectedCount(selected: boolean[]): number {
  let count = 0;
  selected.forEach((value: boolean) => {
    if (value) {
      count += 1;
    }
  });
  return count;
}

/**
 * 底部一键切换文案，对齐上游 `upSelectText()`：
 *   全选态 → `select_cancel_count`（取消全选（n/m））
 *   非全选 → `select_all_count`（全选（n/m））
 * 上游两条文案来自 values-zh-rCN/strings.xml：
 *   select_all_count    = 全选（%1$d/%2$d）
 *   select_cancel_count = 取消全选（%1$d/%2$d）
 */
export function importRulesToggleAllLabel(state: ImportRulesUiState): string {
  const count = importRulesSelectedCount(state.selected);
  const total = state.candidates.length;
  if (importRulesIsSelectAll(state.selected)) {
    return `取消全选（${count}/${total}）`;
  }
  return `全选（${count}/${total}）`;
}
