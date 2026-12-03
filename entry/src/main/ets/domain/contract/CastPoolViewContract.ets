/**
 * 声音池 / 背景音乐池 / 正则角色三页共用的列表视图类型。
 *
 * 上游这三套类型分散在三个文件里，但被三个契约同时引用：
 *  - `ui/widget/components/CastFieldStack.kt:77` 的 `CastOption`
 *  - `ui/book/readaloud/cast/CastPoolWidgets.kt:142` 的 `CastPoolView`
 *  - `ui/book/readaloud/cast/CastPoolWidgets.kt:162` 的 `ExpandedPoolUi`
 *  - `ui/book/readaloud/cast/MultiRoleRuleContract.kt:66` 的 `CastMemberUi`
 *  - `ui/book/readaloud/cast/MultiRoleRuleContract.kt:27` 的 `GroupEditDialogState`
 *
 * 本地把它们收在一个文件里，是因为 ArkTS 是名义类型：同一个形态写两遍不能互赋，
 * 三个契约各自定义一份会在「把一页的状态传给另一页的组件」时直接编译不过。
 * 上游能分散写是因为 Kotlin 有结构等价。
 *
 * `CastPoolRow` / `CastGroupRow` / `CastMemberRow` 已在 `reader/cast/CastPoolModels.ets`，
 * `PoolTreeRow` 已在 `reader/cast/CastPoolTree.ets`，这里只 import 不重复定义。
 */
import { CastGroupRow, CastPoolRow } from '../../reader/cast/CastPoolModels';
import { PoolTreeRow } from '../../reader/cast/CastPoolTree';

/**
 * 下拉候选项（上游 `CastFieldStack.kt:77`）：`key` 是稳定 id（角色 id / 音色 id / 池名），
 * `label` 是显示文本。
 *
 * 注意：本地 `pages/BookVoiceCastingPage.ets:72` 另有一份 `CastOption { key, title }`
 * （字段名是 `title` 而非 `label`）。两份形态不同，ArkTS 不能互赋；那份是页面内私有类型，
 * 等该页迁到契约驱动时统一改用这一份，此处不擅自改它。
 */
export interface CastOption {
  key: string;
  label: string;
}

/** 造一个候选项。 */
export function castOption(key: string, label: string): CastOption {
  return { key: key, label: label };
}

/** 池展开后的成员行（上游 `MultiRoleRuleContract.kt:66 CastMemberUi`）。 */
export interface CastMemberUi {
  voiceId: string;
  displayName: string;
  /** 音色来自哪个引擎；空 = 不显示第二行。 */
  engineName: string;
  /** true = 该音色在本池已启用，会出现在分配角色音色菜单。 */
  checked: boolean;
}

export function castMemberUi(voiceId: string, displayName: string, engineName: string,
  checked: boolean): CastMemberUi {
  return { voiceId: voiceId, displayName: displayName, engineName: engineName, checked: checked };
}

/**
 * 一个展开中的池（上游 `CastPoolWidgets.kt:162 ExpandedPoolUi`）。
 *
 * `members` 是筛选前的全量，`memberQuery` 只影响显示——若把筛完的结果写回状态，
 * 删空关键词后列表就回不到全量了。
 */
export interface ExpandedPoolUi {
  poolId: string;
  members: CastMemberUi[];
  memberQuery: string;
}

export function expandedPoolUi(poolId: string): ExpandedPoolUi {
  return { poolId: poolId, members: [], memberQuery: '' };
}

/**
 * 改掉 `poolId` 那一份展开状态；该池没展开就原样返回
 * （后台刷新回来时池可能已经被收起了）。
 */
export function withExpandedPool(pools: ExpandedPoolUi[], poolId: string,
  transform: (value: ExpandedPoolUi) => ExpandedPoolUi): ExpandedPoolUi[] {
  let hit = false;
  for (let index = 0; index < pools.length; index++) {
    const item = pools[index];
    if (item !== undefined && item.poolId === poolId) {
      hit = true;
      break;
    }
  }
  if (!hit) {
    return pools;
  }
  const next: ExpandedPoolUi[] = [];
  for (let index = 0; index < pools.length; index++) {
    const item = pools[index];
    if (item === undefined) {
      continue;
    }
    next.push(item.poolId === poolId ? transform(item) : item);
  }
  return next;
}

/**
 * 页面交给公共部件的状态（上游 `CastPoolWidgets.kt:142 CastPoolView`）。
 *
 * 上游是 Kotlin 接口、由三个页面的 UiState 实现；ArkTS 接口不能继承到另一个接口上再
 * 当作「部分视图」传参，所以这里保留为独立接口，三个契约的 UiState 各自含同样字段，
 * 需要时由使用方按字段读取。
 */
export interface CastPoolView {
  pools: CastPoolRow[];
  groups: CastGroupRow[];
  /** 拉平后实际渲染的行。 */
  rows: PoolTreeRow[];
  collapsedGroups: Set<string>;
  searchActive: boolean;
  searchQuery: string;
  dragTargetGroupId: string | undefined;
  dragSourceGroupId: string | undefined;
  /** 展开中的池（行内显示成员列表），每个池自带成员与筛选词，所以能同时展开多个。 */
  expandedPools: ExpandedPoolUi[];
}

/**
 * 新建/编辑声音池对话框（上游 `MultiRoleRuleContract.kt:17 PoolEditDialogState`）。
 * `editingId` 为 undefined 表示新建；`groupId` 空串表示未分组。
 *
 * 上游 `errorRes: Int?` 是 Android 字符串资源 id，本地换成资源语义键字符串。
 */
export interface PoolEditDialogState {
  editingId: string | undefined;
  name: string;
  groupId: string;
  errorResKey: string | undefined;
}

export function poolEditDialogState(editingId: string | undefined, name: string,
  groupId: string): PoolEditDialogState {
  return { editingId: editingId, name: name, groupId: groupId, errorResKey: undefined };
}

/**
 * 分组新建/重命名对话框（上游 `MultiRoleRuleContract.kt:27 GroupEditDialogState`）。
 * `editingId` 为 undefined 表示在 `parentId` 下新建。
 *
 * 上游 `errorRes: Int?` 是 Android 字符串资源 id，本地换成资源语义键字符串。
 */
export interface GroupEditDialogState {
  editingId: string | undefined;
  parentId: string;
  name: string;
  errorResKey: string | undefined;
}

export function groupEditDialogState(editingId: string | undefined, parentId: string,
  name: string): GroupEditDialogState {
  return { editingId: editingId, parentId: parentId, name: name, errorResKey: undefined };
}
