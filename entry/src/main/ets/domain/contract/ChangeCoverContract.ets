/**
 * 换封面面板状态契约。对齐上游 `ui/book/changecover/ChangeCoverViewModel.kt`（186 行）
 * 与 `ui/book/info/BookInfoSheets.kt:194-272` 的 `ChangeCoverSheet`。
 *
 * 上游这个 ViewModel 是旧式写法（`MutableLiveData` + `MutableStateFlow` + 一堆方法），
 * 没有 `sealed interface Intent`。本地按批5 的统一范式补出 Intent/Effect：
 * 状态进 `ChangeCoverUiState`，面板上的三个动作（选中封面 / 开始或停止搜索 / 关闭面板）
 * 各对应一支 Intent，结果经 Effect 交宿主。
 */

/** 一条换封面候选。字段对齐上游 `SearchBook` 里被 `ChangeCoverSheet` 用到的四项。 */
export interface ChangeCoverItem {
  /** 封面地址；默认封面项是 `use_default_cover`。 */
  coverUrl: string;
  /** 书名，渲染封面用（上游 `CoilBookCover(name = item.name)`）。 */
  name: string;
  /** 作者，渲染封面用（上游 `CoilBookCover(author = item.author)`）。 */
  author: string;
  /** 来源书源地址，渲染封面时解析相对路径用（上游 `sourceOrigin = item.origin`）。 */
  origin: string;
  /** 来源显示名（上游 `originName`）；默认封面项固定「默认封面」。 */
  originName: string;
}

/** 换封面面板 UI 状态。上游 `searchBooks` + `isSearching` 两块。 */
export interface ChangeCoverUiState {
  /** 候选列表，首项永远是默认封面（上游 `defaultCover + searchBooks`）。 */
  candidates: ChangeCoverItem[];
  /** 是否正在搜索（上游 `isSearching`）。 */
  searching: boolean;
}

/** 空状态。上游初值：只有默认封面、未在搜索。 */
export function emptyChangeCoverUiState(): ChangeCoverUiState {
  return { candidates: [], searching: false };
}

/** 状态容器用的可变模型，逐字段显式复制。 */
export class ChangeCoverUiStateModel implements ChangeCoverUiState {
  candidates: ChangeCoverItem[] = [];
  searching: boolean = false;

  clone(): ChangeCoverUiStateModel {
    const copy = new ChangeCoverUiStateModel();
    copy.candidates = this.candidates.map((item: ChangeCoverItem): ChangeCoverItem => {
      return {
        coverUrl: item.coverUrl,
        name: item.name,
        author: item.author,
        origin: item.origin,
        originName: item.originName
      };
    });
    copy.searching = this.searching;
    return copy;
  }
}

/** 面板上的四个动作。 */
export enum ChangeCoverIntentKind {
  /**
   * 面板出现（上游 `show = true` 时开始收集 `dataFlow`）。
   *
   * 上游 `ChangeCoverSheet` 里 `remember(show) { if (show) viewModel.dataFlow else flowOf(emptyList()) }`，
   * 收集动作本身就会跑 `callbackFlow` 的开头（读库 → 不足两条自动开搜）。
   * 本地组件只在可见时被挂载，故 `aboutToAppear` 发这一支，宿主转成容器的 `open(...)`。
   */
  Open = 'Open',
  /** 点某个候选封面（上游 `onSelect(item.coverUrl.orEmpty())`）。 */
  Select = 'Select',
  /** 右上按钮：空闲时开搜、搜索中则停（上游 `startOrStopSearch()`）。 */
  ToggleSearch = 'ToggleSearch',
  /** 关闭面板（上游 `onDismissRequest` + `DisposableEffect(show) { onDispose { stopSearch() } }`）。 */
  Dismiss = 'Dismiss'
}

export interface ChangeCoverIntent {
  kind: ChangeCoverIntentKind;
  textValue: string;
}

export function changeCoverIntentOpen(): ChangeCoverIntent {
  return { kind: ChangeCoverIntentKind.Open, textValue: '' };
}

export function changeCoverIntentSelect(coverUrl: string): ChangeCoverIntent {
  return { kind: ChangeCoverIntentKind.Select, textValue: coverUrl };
}

export function changeCoverIntentToggleSearch(): ChangeCoverIntent {
  return { kind: ChangeCoverIntentKind.ToggleSearch, textValue: '' };
}

export function changeCoverIntentDismiss(): ChangeCoverIntent {
  return { kind: ChangeCoverIntentKind.Dismiss, textValue: '' };
}

/** 结果交宿主。 */
export enum ChangeCoverEffectKind {
  /** 用户选定了封面，宿主写回书籍并关闭面板。 */
  Selected = 'Selected',
  /** 面板应关闭（关闭动作本身或选中后的收尾）。 */
  Dismissed = 'Dismissed',
  /** 搜索失败提示（上游 `AppLog.put("封面换源搜索出错\n...")`）。 */
  Failed = 'Failed'
}

export interface ChangeCoverEffect {
  kind: ChangeCoverEffectKind;
  coverUrl: string;
  message: string;
}

export function changeCoverEffectSelected(coverUrl: string): ChangeCoverEffect {
  return { kind: ChangeCoverEffectKind.Selected, coverUrl: coverUrl, message: '' };
}

export function changeCoverEffectDismissed(): ChangeCoverEffect {
  return { kind: ChangeCoverEffectKind.Dismissed, coverUrl: '', message: '' };
}

export function changeCoverEffectFailed(message: string): ChangeCoverEffect {
  return { kind: ChangeCoverEffectKind.Failed, coverUrl: '', message: message };
}
