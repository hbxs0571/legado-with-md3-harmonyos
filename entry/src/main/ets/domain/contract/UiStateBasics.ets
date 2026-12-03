/**
 * 契约层通用状态基类。
 *
 * 对应上游三个「被各页面契约复用」的类型，集中放一份，避免 60 个契约各写一遍：
 * - `ui/widget/components/list/ListUiState.kt:3-19` —— `ListUiState<T>` / `InteractionState` / `SelectableItem<T>`
 * - `ui/widget/components/importComponents/ImportState.kt:4-35` —— `ImportItemWrapper` / `ImportStatus` /
 *   `BaseImportUiState`
 *
 * **两处 ArkTS 平台适配**（都写在这里，各契约不再重复）：
 * 1. **泛型接口 + 判别字段代替 sealed**。上游 `sealed interface BaseImportUiState<out T>` 有四个实现；
 *    ArkTS 无密封类，用 `kind` 判别字段 + 工厂函数表达，与 `bookSource/SearchContract.ets:10`
 *    的既有写法一致。
 * 2. **`ImmutableList`/`ImmutableSet` → 普通数组**。本地不引 `kotlinx.collections.immutable`，
 *    约定「状态对象整体替换、数组不就地改」，等价语义靠使用侧保证。
 */

/**
 * 上游 `ListUiState.kt:11-15 InteractionState`：列表页的三态开关。
 *
 * 三个字段互不排斥 —— 搜索态与上传态可以同时为真（边搜边导入）。
 */
export interface InteractionState {
  isSearchMode: boolean;
  isUploading: boolean;
  isLoading: boolean;
}

/** 上游 `InteractionState()` 的默认值：三个都关。 */
export function interactionStateDefault(): InteractionState {
  return { isSearchMode: false, isUploading: false, isLoading: false };
}

/** 上游 `InteractionState.copy(...)`：只给要改的字段，其余沿用。 */
export function copyInteractionState(state: InteractionState,
  isSearchMode: boolean | undefined = undefined,
  isUploading: boolean | undefined = undefined,
  isLoading: boolean | undefined = undefined): InteractionState {
  return {
    isSearchMode: isSearchMode === undefined ? state.isSearchMode : isSearchMode,
    isUploading: isUploading === undefined ? state.isUploading : isUploading,
    isLoading: isLoading === undefined ? state.isLoading : isLoading
  };
}

/**
 * 上游 `ListUiState.kt:3-9 ListUiState<T>`：可搜索 + 可多选的列表页状态。
 *
 * 上游是 interface，各页 `data class XxxUiState(...) : ListUiState<XxxItemUi>` 实现它；
 * 本地用 interface 继承表达同一关系（`export interface XxxUiState extends ListUiState<XxxItemUi>`）。
 * `isSearch`/`isLoading` 在上游是 `get()` 派生属性，本地写成方法 —— 接口里不能有 getter，
 * 而字段会与 `interaction` 产生两份真相。
 */
export interface ListUiState<T> {
  items: T[];
  /** 选中项主键集合；上游 `Set<Any>`，本地按各页 id 类型取 `string`（长整数一律转字符串）。 */
  selectedIds: string[];
  searchKey: string;
  interaction: InteractionState;
}

/** 上游 `ListUiState.isSearch` 派生属性：搜索框是否处于激活态。 */
export function listUiIsSearch(state: ListUiState<Object>): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `ListUiState.isLoading` 派生属性：注意上游取的是 `interaction.isUploading` 而非 `isLoading`。 */
export function listUiIsLoading(state: ListUiState<Object>): boolean {
  return state.interaction.isUploading;
}

/** 上游 `SelectableItem.kt:17-19 SelectableItem<T>`：带主键的列表项。 */
export interface SelectableItem<T> {
  id: T;
}

/**
 * 上游 `ImportState.kt:12-17 ImportStatus`：导入项相对库里现有数据的状态。
 *
 * 四态决定列表项颜色：新增绿 / 更新黄 / 已有灰 / 错误红。
 */
export enum ImportStatus {
  New = 0,
  Update = 1,
  Existing = 2,
  Error = 3
}

/**
 * 上游 `ImportState.kt:4-9 ImportItemWrapper<T>`：一条待导入项。
 *
 * `oldData` 是「同主键的库里现有数据」，用于展示差异与决定 `status`；
 * `isSelected` 默认 true（导入弹层默认全选）。
 */
export interface ImportItemWrapper<T> {
  data: T;
  oldData?: T | undefined;
  isSelected: boolean;
  status: ImportStatus;
}

/** 上游 `ImportItemWrapper(data)` 的默认值：未选中旧数据、默认勾选、状态「新增」。 */
export function importItemWrapperOf<T>(data: T): ImportItemWrapper<T> {
  return { data: data, oldData: undefined, isSelected: true, status: ImportStatus.New };
}

/** 上游 `BaseImportUiState` 四分支的判别值。 */
export const IMPORT_STATE_IDLE: string = 'Idle';
export const IMPORT_STATE_LOADING: string = 'Loading';
export const IMPORT_STATE_ERROR: string = 'Error';
export const IMPORT_STATE_SUCCESS: string = 'Success';

/**
 * 上游 `ImportState.kt:20-35 BaseImportUiState<out T>`：整个导入流程的状态。
 *
 * 本地用单一接口承载四分支（`kind` 判别），`items` 只在 `Success` 分支有意义。
 * 工厂函数见下，各契约直接调，不再自己拼对象。
 */
export interface BaseImportUiState<T> {
  kind: string;
  /** 仅 `Error` 分支。 */
  msg: string;
  /** 仅 `Success` 分支。 */
  source: string;
  items: ImportItemWrapper<T>[];
  /** 仅 `Success` 分支；每次成功导入自增，供界面判断「换了一批」。 */
  version: number;
  keepOriginalName: boolean;
  keepOriginalGroup: boolean;
  keepOriginalEnable: boolean;
  /** `null` = 不指定自定义分组（对应上游 `String?`）。 */
  customGroup: string | undefined;
  isAddGroup: boolean;
}

/** 上游 `BaseImportUiState.Idle`。 */
export function importStateIdle<T>(): BaseImportUiState<T> {
  return {
    kind: IMPORT_STATE_IDLE, msg: '', source: '', items: [], version: 0,
    keepOriginalName: false, keepOriginalGroup: false, keepOriginalEnable: false,
    customGroup: undefined, isAddGroup: false
  };
}

/** 上游 `BaseImportUiState.Loading`。 */
export function importStateLoading<T>(): BaseImportUiState<T> {
  const state = importStateIdle<T>();
  state.kind = IMPORT_STATE_LOADING;
  return state;
}

/** 上游 `BaseImportUiState.Error(msg)`。 */
export function importStateError<T>(msg: string): BaseImportUiState<T> {
  const state = importStateIdle<T>();
  state.kind = IMPORT_STATE_ERROR;
  state.msg = msg;
  return state;
}

/**
 * 上游 `BaseImportUiState.Success(source, items, version, keepOriginalName, keepOriginalGroup,
 * keepOriginalEnable, customGroup, isAddGroup)`。
 *
 * 参数顺序与上游一致；后五个是导入配置项，默认值与上游相同（全 false / null）。
 */
export function importStateSuccess<T>(source: string, items: ImportItemWrapper<T>[],
  version: number = 0, keepOriginalName: boolean = false, keepOriginalGroup: boolean = false,
  keepOriginalEnable: boolean = false, customGroup: string | undefined = undefined,
  isAddGroup: boolean = false): BaseImportUiState<T> {
  return {
    kind: IMPORT_STATE_SUCCESS, msg: '', source: source, items: items, version: version,
    keepOriginalName: keepOriginalName, keepOriginalGroup: keepOriginalGroup,
    keepOriginalEnable: keepOriginalEnable, customGroup: customGroup, isAddGroup: isAddGroup
  };
}
