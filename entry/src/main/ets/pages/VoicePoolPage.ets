import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow, CastMemberRow, CastPoolRow, poolUsable } from '../reader/cast/CastPoolModels';
import {
  GROUP_KEY, POOL_KEY, PoolTreeRow, UNGROUPED_ID, UNGROUPED_KEY, buildPoolTreeRows, savePlan
} from '../reader/cast/CastPoolTree';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { VoicePoolRepository } from '../data/VoicePoolRepository';
import { appContainer } from '../di/AppContainer';

/**
 * 角色声音池页（多角色规则 → 声音池），对齐上游
 * `ui/book/readaloud/cast/VoicePoolScreen.kt`（460 行）+ `CastPoolWidgets.kt`（1034 行）
 * + `CastPoolTree.kt`（146 行）。
 *
 * 页面结构与上游逐段对应：
 * ① 顶栏「角色声音池」+ 三颗动作（导入导出 / 搜索 / 新建分组）+ 右下 FAB（新建声音池）；
 * ② 搜索框（显隐走高度 + 淡入淡出）+ 排序提示（搜索态隐藏）；
 * ③ 拉平列表：未分组表头 → 未分组的池 → 各分组（DFS、缩进）→ 组内池；
 * ④ 拖动排序（ArkUI `List.editMode` + `onItemDragStart`/`onItemDrop`，松手才落库）；
 * ⑤ 拖动中的落点说明条（列表底部常驻，说明这一把松手会去哪儿）；
 * ⑥ 六个弹层：新建/编辑池、新建/重命名分组、移动分组、删除确认、添加成员、导入导出。
 *
 * 与上游的容器差异：上游 `PoolTreeList` 用 `rememberReorderableLazyListState` 的
 * `longPressDraggableHandle`；ArkUI 的 `List.editMode(true)` 是同一类「长按拖起、拖到
 * 目标位置松手」的列表内拖拽，本地全仓的规则页排序（书源、书架、导航）都走它。
 */
@Component
export struct VoicePoolPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  // ===== 数据 =====
  @State pools: CastPoolRow[] = [];
  @State groups: CastGroupRow[] = [];
  @State rows: PoolTreeRow[] = [];
  @State collapsedGroups: Set<string> = new Set<string>();
  @State searchActive: boolean = false;
  @State searchQuery: string = '';

  /** 展开中的池：池 id → 成员行。上游同一时刻可展开多个池，成员筛选词各自独立。 */
  @State expandedPools: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
  @State memberQueries: Map<string, string> = new Map<string, string>();

  /** 拖动进行中的来源/落点分组 id，用于落点说明条与分组头高亮。 */
  @State dragSourceGroupId: string = '';
  @State dragTargetGroupId: string = '';
  @State dragging: boolean = false;
  private dragRowKey: string = '';

  // ===== 弹层状态 =====
  @State editDialogVisible: boolean = false;
  @State editPoolId: string = '';
  @State editPoolName: string = '';
  @State editPoolGroupId: string = UNGROUPED_ID;
  @State editDialogError: string = '';

  @State groupDialogVisible: boolean = false;
  @State groupEditId: string = '';
  @State groupEditParentId: string = UNGROUPED_ID;
  @State groupEditName: string = '';
  @State groupDialogError: string = '';

  @State moveGroupVisible: boolean = false;
  @State moveGroupId: string = '';

  @State deletePoolVisible: boolean = false;
  @State deletePoolTarget: CastPoolRow | undefined = undefined;

  @State deleteGroupVisible: boolean = false;
  @State deleteGroupTargetId: string = '';

  @State pickerVisible: boolean = false;
  @State pickerPoolId: string = '';
  @State pickerQuery: string = '';
  @State pickerCandidates: CastMemberRow[] = [];
  @State pickerSelected: Set<string> = new Set<string>();

  @State ioSheetVisible: boolean = false;
  /** 分组下拉（编辑池弹层里选所属分组）。 */
  @State groupMenuVisible: boolean = false;

  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.reload();
  }

  /** 上游 `refresh()`：池 + 分组 + 拉平行一起重算。 */
  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoicePoolStore.ensureSeeded(context);
    await VoicePoolStore.ensureGroups(context);
    const groups = await VoicePoolStore.listGroups(context);
    const pools = await VoicePoolStore.listPools(context);
    this.groups = groups;
    this.pools = pools;
    this.rows = buildPoolTreeRows(groups, pools, this.collapsedGroups, this.searchQuery);
    await this.refreshExpandedMembers(context);
  }

  /** 展开中的池重新取成员（改动成员后刷新，收起的不动）。 */
  private async refreshExpandedMembers(context: Context): Promise<void> {
    const next: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
    const keys: string[] = [];
    this.expandedPools.forEach((_value: CastMemberRow[], key: string): void => {
      keys.push(key);
    });
    for (let index = 0; index < keys.length; index++) {
      const poolId = keys[index];
      const detail = await VoicePoolStore.poolDetail(context, poolId);
      if (detail !== undefined) {
        next.set(poolId, detail.members);
      }
    }
    this.expandedPools = next;
  }

  private rebuildRows(): void {
    this.rows = buildPoolTreeRows(this.groups, this.pools, this.collapsedGroups, this.searchQuery);
  }

  // ===== 顶栏动作 =====

  private toggleSearch(): void {
    this.searchActive = !this.searchActive;
    if (!this.searchActive) {
      this.searchQuery = '';
      this.rebuildRows();
    }
  }

  private onSearchQuery(query: string): void {
    this.searchQuery = query;
    this.rebuildRows();
  }

  private toggleGroup(groupId: string): void {
    const next: Set<string> = new Set<string>();
    this.collapsedGroups.forEach((id: string): void => {
      if (id !== groupId) {
        next.add(id);
      }
    });
    if (!this.collapsedGroups.has(groupId)) {
      next.add(groupId);
    }
    this.collapsedGroups = next;
    this.rebuildRows();
  }

  // ===== 池操作 =====

  private openCreatePool(): void {
    this.editPoolId = '';
    this.editPoolName = '';
    this.editPoolGroupId = UNGROUPED_ID;
    this.editDialogError = '';
    this.editDialogVisible = true;
  }

  private openEditPool(pool: CastPoolRow): void {
    this.editPoolId = pool.id;
    this.editPoolName = pool.name;
    this.editPoolGroupId = pool.groupId;
    this.editDialogError = '';
    this.editDialogVisible = true;
  }

  private async savePool(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.editPoolId.length === 0) {
      const created = await VoicePoolStore.createPool(context, this.editPoolName, this.editPoolGroupId);
      if (!created) {
        this.editDialogError = '名字不能为空、不超过 12 字，且不能与已有声音池重名';
        return;
      }
    } else {
      const updated = await VoicePoolStore.updatePool(context, this.editPoolId, this.editPoolName,
        this.editPoolGroupId);
      if (!updated) {
        this.editDialogError = '名字不能为空、不超过 12 字，且不能与已有声音池重名';
        return;
      }
    }
    this.editDialogVisible = false;
    await this.reload();
  }

  private async togglePoolEnabled(pool: CastPoolRow, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoicePoolStore.setEnabled(context, pool.id, enabled);
    await this.reload();
  }

  private async confirmDeletePool(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const target = this.deletePoolTarget;
    if (context === undefined || target === undefined) {
      return;
    }
    await VoicePoolStore.deletePool(context, target.id);
    this.deletePoolVisible = false;
    this.deletePoolTarget = undefined;
    await this.reload();
  }

  /** 展开/收起池：展开时现取成员（上游 `TogglePoolExpand` 会重新拉一次详情）。 */
  private async togglePoolExpand(poolId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const next: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
    let opening = false;
    this.expandedPools.forEach((value: CastMemberRow[], key: string): void => {
      if (key !== poolId) {
        next.set(key, value);
      } else {
        opening = false;
      }
    });
    if (!this.expandedPools.has(poolId)) {
      const detail = await VoicePoolStore.poolDetail(context, poolId);
      next.set(poolId, detail === undefined ? [] : detail.members);
      opening = true;
    }
    this.expandedPools = next;
    if (!opening) {
      const queries: Map<string, string> = new Map<string, string>();
      this.memberQueries.forEach((value: string, key: string): void => {
        if (key !== poolId) {
          queries.set(key, value);
        }
      });
      this.memberQueries = queries;
    }
  }

  private async toggleMember(poolId: string, voiceId: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().voicePool.setMemberEnabled(context, poolId, voiceId, enabled);
    await this.reload();
  }

  private async removeMember(poolId: string, voiceId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().voicePool.removeMembers(context, poolId, [voiceId]);
    await this.reload();
  }

  private setMemberQuery(poolId: string, query: string): void {
    const next: Map<string, string> = new Map<string, string>();
    this.memberQueries.forEach((value: string, key: string): void => {
      next.set(key, value);
    });
    next.set(poolId, query);
    this.memberQueries = next;
  }

  /** 成员筛选词只管显示：状态里留的是池的全量成员，删空关键词就能看回来。 */
  private visibleMembers(poolId: string): CastMemberRow[] {
    const all = this.expandedPools.get(poolId);
    if (all === undefined) {
      return [];
    }
    const query = (this.memberQueries.get(poolId) ?? '').trim();
    if (query.length === 0) {
      return all;
    }
    const lower = query.toLowerCase();
    const result: CastMemberRow[] = [];
    for (let index = 0; index < all.length; index++) {
      const member = all[index];
      if (member !== undefined && member.displayName.toLowerCase().indexOf(lower) >= 0) {
        result.push(member);
      }
    }
    return result;
  }

  // ===== 成员选择器 =====

  private async openMemberPicker(poolId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.pickerPoolId = poolId;
    this.pickerQuery = '';
    this.pickerSelected = await VoicePoolStore.memberVoiceIds(context, poolId);
    await this.refreshPickerCandidates(context, poolId);
    this.pickerVisible = true;
  }

  private async refreshPickerCandidates(context: Context, poolId: string): Promise<void> {
    const detail = await VoicePoolStore.poolDetail(context, poolId);
    const engineNames = await VoicePoolStore.voiceEngineNames(context);
    const pairs = await VoicePoolStore.allVoicePairs(context);
    const existing: Set<string> = new Set<string>();
    if (detail !== undefined) {
      for (let index = 0; index < detail.members.length; index++) {
        const member = detail.members[index];
        if (member !== undefined) {
          existing.add(member.id);
        }
      }
    }
    const query = this.pickerQuery.trim().toLowerCase();
    const candidates: CastMemberRow[] = [];
    for (let index = 0; index < pairs.length; index++) {
      const pair = pairs[index];
      if (pair === undefined || pair.length < 2) {
        continue;
      }
      const voiceId = pair[0];
      const displayName = pair[1];
      const inPool = existing.has(voiceId) || this.pickerSelected.has(voiceId);
      if (query.length > 0 && displayName.toLowerCase().indexOf(query) < 0) {
        continue;
      }
      candidates.push({
        id: voiceId,
        displayName: displayName,
        engineName: engineNames.get(voiceId) ?? '',
        enabled: inPool
      });
    }
    this.pickerCandidates = candidates;
  }

  private async onPickerQuery(query: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.pickerQuery = query;
    await this.refreshPickerCandidates(context, this.pickerPoolId);
  }

  private togglePickerSelection(voiceId: string, checked: boolean): void {
    const next: Set<string> = new Set<string>();
    this.pickerSelected.forEach((id: string): void => {
      if (checked ? id !== voiceId : id !== voiceId) {
        next.add(id);
      }
    });
    if (checked) {
      next.add(voiceId);
    }
    this.pickerSelected = next;
  }

  private async saveMemberPicker(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoicePoolStore.setMembers(context, this.pickerPoolId, this.pickerSelected);
    this.pickerVisible = false;
    await this.reload();
  }

  // ===== 分组操作 =====

  private openCreateGroup(parentId: string): void {
    this.groupEditId = '';
    this.groupEditParentId = parentId;
    this.groupEditName = '';
    this.groupDialogError = '';
    this.groupDialogVisible = true;
  }

  private openRenameGroup(groupId: string): void {
    let name = '';
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === groupId) {
        name = group.name;
        break;
      }
    }
    this.groupEditId = groupId;
    this.groupEditParentId = UNGROUPED_ID;
    this.groupEditName = name;
    this.groupDialogError = '';
    this.groupDialogVisible = true;
  }

  private async saveGroup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.groupEditId.length === 0) {
      const created = await VoicePoolStore.createGroup(context, this.groupEditName, this.groupEditParentId);
      if (!created) {
        this.groupDialogError = '分组名不能为空、不超过 12 字、不含 / 且同级不能重名';
        return;
      }
    } else {
      const renamed = await VoicePoolStore.renameGroup(context, this.groupEditId, this.groupEditName);
      if (!renamed) {
        this.groupDialogError = '分组名不能为空、不超过 12 字、不含 / 且同级不能重名';
        return;
      }
    }
    this.groupDialogVisible = false;
    await this.reload();
  }

  private async toggleGroupEnabled(groupId: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoicePoolStore.setGroupEnabled(context, groupId, enabled);
    await this.reload();
  }

  private async confirmDeleteGroup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.deleteGroupTargetId.length === 0) {
      return;
    }
    await VoicePoolStore.dissolveGroup(context, this.deleteGroupTargetId);
    this.deleteGroupVisible = false;
    this.deleteGroupTargetId = '';
    await this.reload();
  }

  private async confirmMoveGroup(parentId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const moved = await VoicePoolStore.moveGroupToParent(context, this.moveGroupId, parentId);
    if (!moved) {
      this.onToast('不能把分组移动到它自己或自己的子分组下面');
      return;
    }
    this.moveGroupVisible = false;
    await this.reload();
  }

  /** 移动分组的候选：整棵子树从候选里剔掉（不能挂到自己或自己的子孙下面）。 */
  private moveCandidates(): CastGroupRow[] {
    const result: CastGroupRow[] = [];
    let selfPath = '';
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === this.moveGroupId) {
        selfPath = group.path;
        break;
      }
    }
    const prefix = `${selfPath}/`;
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group === undefined || group.id === this.moveGroupId) {
        continue;
      }
      if (selfPath.length > 0 && group.path.indexOf(prefix) === 0) {
        continue;
      }
      result.push(group);
    }
    return result;
  }

  // ===== 拖动排序 =====

  private beginRowDrag(rowKey: string): void {
    this.dragRowKey = rowKey;
    this.dragging = true;
    let groupId = UNGROUPED_ID;
    for (let index = 0; index < this.rows.length; index++) {
      const row = this.rows[index];
      if (row !== undefined && row.key === rowKey) {
        groupId = row.groupId;
        break;
      }
    }
    this.dragSourceGroupId = groupId;
    this.dragTargetGroupId = groupId;
  }

  private updateRowDropTarget(insertIndex: number): void {
    if (!this.dragging) {
      return;
    }
    // 落点归属只在松手时才算，这里只给分组头高亮用：取插入位置上最近的未收起分组头。
    let target = UNGROUPED_ID;
    for (let index = Math.min(insertIndex, this.rows.length - 1); index >= 0; index--) {
      const row = this.rows[index];
      if (row !== undefined && row.group !== undefined) {
        target = row.group.id;
        break;
      }
    }
    this.dragTargetGroupId = target;
  }

  /** 松手：按 `savePlan` 只重算被拖那一行的父级，其余行父级原样保留，顺序整体回写。 */
  private async commitRowDrop(insertIndex: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const rowKey = this.dragRowKey;
    this.dragging = false;
    this.dragSourceGroupId = '';
    this.dragTargetGroupId = '';
    this.dragRowKey = '';
    if (this.searchQuery.trim().length > 0) {
      // 搜索态列表是拉平的命中结果，回写会打乱归属。
      return;
    }
    if (rowKey.length === 0) {
      return;
    }
    // 先把被拖行按插入位置在本地顺序里挪一下，再算计划（与 reorderable 的 MoveItem 同义）。
    const reordered: PoolTreeRow[] = [];
    let moved: PoolTreeRow | undefined = undefined;
    for (let index = 0; index < this.rows.length; index++) {
      const row = this.rows[index];
      if (row === undefined) {
        continue;
      }
      if (row.key === rowKey) {
        moved = row;
      } else {
        reordered.push(row);
      }
    }
    if (moved === undefined) {
      return;
    }
    let at = Math.max(0, Math.min(insertIndex, reordered.length));
    // 未分组表头恒在最前，不能把别的行挪到它前面。
    if (at === 0) {
      at = 1;
    }
    reordered.splice(at, 0, moved);
    const plan = savePlan(reordered, this.pools, this.groups, rowKey);
    if (plan === undefined) {
      return;
    }
    await VoicePoolStore.saveSlots(context, plan.poolSlots, plan.groupSlots);
    await this.reload();
  }

  /** 拖动中的落点说明（列表底部常驻，上游 `DragOutcomeBar`）。 */
  private dragOutcomeText(): string {
    if (!this.dragging) {
      return '';
    }
    const source = this.dragSourceGroupId;
    const target = this.dragTargetGroupId;
    if (target === source) {
      return target.length === 0 ? '松手：留在未分组 / 根层，只调整顺序' : `松手：留在「${this.groupNameOf(target)}」内，只调整顺序`;
    }
    if (target.length === 0) {
      return `松手：拖出「${this.groupNameOf(source)}」，归入未分组 / 根层`;
    }
    if (source.length === 0) {
      return `松手：放入「${this.groupNameOf(target)}」`;
    }
    return `松手：从「${this.groupNameOf(source)}」移到「${this.groupNameOf(target)}」`;
  }

  private groupNameOf(groupId: string): string {
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === groupId) {
        return group.name;
      }
    }
    return '未分组';
  }

  /** 分组头计数：直属子项里开着的 / 总数（子组里的池算子组自己的，不冒泡）。 */
  private childCount(groupId: string, withSubgroups: boolean): string {
    let on = 0;
    let total = 0;
    for (let index = 0; index < this.pools.length; index++) {
      const pool = this.pools[index];
      if (pool !== undefined && pool.groupId === groupId) {
        total++;
        if (pool.enabled) {
          on++;
        }
      }
    }
    if (withSubgroups) {
      for (let index = 0; index < this.groups.length; index++) {
        const group = this.groups[index];
        if (group !== undefined && group.parentId === groupId) {
          total++;
          if (group.enabled) {
            on++;
          }
        }
      }
    }
    return `(${on}/${total})`;
  }

  /** 分组下拉项：分组树拉平 + 全角空格缩进，首项固定「未分组」。 */
  private groupMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [{ key: UNGROUPED_ID, title: '未分组', selected: this.editPoolGroupId === UNGROUPED_ID }];
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group === undefined) {
        continue;
      }
      let indent = '';
      for (let depth = 0; depth < group.depth; depth++) {
        indent += '　';
      }
      items.push({
        key: group.id,
        title: `${indent}${group.name}`,
        selected: this.editPoolGroupId === group.id
      });
    }
    return items;
  }

  private currentGroupLabel(): string {
    if (this.editPoolGroupId === UNGROUPED_ID) {
      return '未分组';
    }
    return this.groupNameOf(this.editPoolGroupId);
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText('返回')
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('声音池导入/导出')
      .onClick(() => { this.ioSheetVisible = true; });

      Stack() {
        AppGlyph({ name: this.searchActive ? 'searchPrecisionOn' : 'search', glyphSize: 22,
          tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('搜索')
      .onClick(() => this.toggleSearch());

      Stack() {
        AppGlyph({ name: 'folder', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('新建分组')
      .onClick(() => this.openCreateGroup(UNGROUPED_ID));
    }
  }

  @Builder
  groupMenuPanel() {
    UiMenuPanel({
      items: this.groupMenuItems(),
      panelWidth: 240,
      onSelect: (key: string): void => {
        this.editPoolGroupId = key;
        this.groupMenuVisible = false;
      }
    })
  }

  /** 分组头（上游 `GroupHeader`）：文件夹图标 + 名字 + 开关 + 计数 + 更多菜单 + 折叠箭头。 */
  @Builder
  groupHeaderRow(row: PoolTreeRow) {
    Row() {
      AppGlyph({ name: 'folder', glyphSize: 20, tint: this.themeColorAccent })
        .margin({ right: 8 })
      Text(row.title)
        .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.dragging && this.dragTargetGroupId === row.groupId) {
        Text('松手放入')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .margin({ right: 8 })
      }
      if (!row.isUngroupedHeader) {
        Toggle({ type: ToggleType.Switch, isOn: row.group !== undefined ? row.group.enabled : true })
          .selectedColor(this.themeColorAccent)
          .onChange((isOn: boolean) => {
            this.toggleGroupEnabled(row.groupId, isOn);
          })
      }
      Text(this.childCount(row.groupId, !row.isUngroupedHeader))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .margin({ left: 10, right: 10 })
      if (!row.isUngroupedHeader) {
        Stack() {
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
        }
        .width(36).height(36).borderRadius(18)
        .accessibilityText('更多')
        .bindMenu([
          {
            value: '重命名分组',
            action: () => { this.openRenameGroup(row.groupId); }
          },
          {
            value: '新建子分组',
            action: () => { this.openCreateGroup(row.groupId); }
          },
          {
            value: '移动到…',
            action: () => {
              this.moveGroupId = row.groupId;
              this.moveGroupVisible = true;
            }
          },
          {
            value: '删除分组',
            action: () => {
              this.deleteGroupTargetId = row.groupId;
              this.deleteGroupVisible = true;
            }
          }
        ])
      }
      AppGlyph({
        name: this.collapsedGroups.has(row.groupId) ? 'profileExpandMore' : 'unfoldMore',
        glyphSize: 20,
        tint: this.themeColorOnSurfaceVariant
      })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .margin({ left: row.depth * 16, top: 6, bottom: 6 })
    .backgroundColor(this.dragging && this.dragTargetGroupId === row.groupId
      ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary)
    .borderRadius(14)
    .border({
      width: this.dragging && this.dragTargetGroupId === row.groupId ? 2 : 0,
      color: this.themeColorAccent
    })
    .onClick(() => this.toggleGroup(row.groupId))
  }

  /** 池卡片（上游 `CastPoolCard`）：名字 + 成员计数 + 开关 + 编辑/删除 + 展开箭头 + 展开区。 */
  @Builder
  poolCard(row: PoolTreeRow) {
    Column() {
      Row() {
        Column() {
          Text(row.pool !== undefined ? row.pool.name : '')
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          if (row.pool !== undefined) {
            // 成员数另起一行：名称太长时不会被省略号连计数一起吃掉。
            Text(`${row.pool.enabledCount}/${row.pool.total}`)
              .fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
              .maxLines(1)
          }
          if (this.searchQuery.trim().length > 0 && row.pool !== undefined && row.pool.groupName.length > 0) {
            Text(row.pool.groupName)
              .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(1)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding({ top: 8, bottom: 8 })

        if (row.pool !== undefined) {
          Toggle({ type: ToggleType.Switch, isOn: row.pool.enabled })
            .selectedColor(this.themeColorAccent)
            .onChange((isOn: boolean) => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.togglePoolEnabled(pool, isOn);
              }
            })
          Stack() {
            AppGlyph({ name: 'edit', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
          }
          .width(36).height(36).borderRadius(18)
          .accessibilityText('编辑')
          .onClick(() => {
            const pool = row.pool;
            if (pool !== undefined) {
              this.openEditPool(pool);
            }
          })
          Stack() {
            AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
          }
          .width(36).height(36).borderRadius(18)
          .accessibilityText('删除')
          .onClick(() => {
            const pool = row.pool;
            if (pool !== undefined) {
              this.deletePoolTarget = pool;
              this.deletePoolVisible = true;
            }
          })
        }
        AppGlyph({
          name: row.pool !== undefined && this.expandedPools.has(row.pool.id) ? 'unfoldMore' : 'profileExpandMore',
          glyphSize: 20,
          tint: this.themeColorOnSurfaceVariant
        })
      }
      .width('100%')
      .padding({ left: 12, right: 12 })
      .onClick(() => {
        const pool = row.pool;
        if (pool !== undefined) {
          this.togglePoolExpand(pool.id);
        }
      })

      if (row.pool !== undefined && this.expandedPools.has(row.pool.id)) {
        Column() {
          Row() {
            Row() {
              SearchBar({
                query: this.memberQueries.get(row.pool.id) ?? '',
                placeholder: '搜索音色',
                autoFocus: false,
                onQueryChange: (value: string) => {
                  const pool = row.pool;
                  if (pool !== undefined) {
                    this.setMemberQuery(pool.id, value);
                  }
                }
              })
            }
            .layoutWeight(1)
            .margin({ right: 4 })

            Stack() {
              AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorAccent })
            }
            .width(40).height(40).borderRadius(20)
            .border({ width: 1.5, color: this.themeColorAccent })
            .accessibilityText('添加音色')
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.openMemberPicker(pool.id);
              }
            })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 4, bottom: 4 })

          if (this.visibleMembers(row.pool.id).length === 0) {
            Text('池内还没有音色，点 + 添加。')
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%').textAlign(TextAlign.Center)
              .padding({ top: 8, bottom: 8 })
          }
          ForEach(this.visibleMembers(row.pool.id), (member: CastMemberRow) => {
            Row() {
              Checkbox()
                .select(member.enabled)
                .selectedColor(this.themeColorAccent)
                .onChange((checked: boolean) => {
                  const pool = row.pool;
                  if (pool !== undefined) {
                    this.toggleMember(pool.id, member.id, checked);
                  }
                })
              Column() {
                Text(member.displayName)
                  .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                if (member.engineName.length > 0) {
                  // 池里能混着不同引擎的音色，得看清这一条是谁家的。
                  Text(member.engineName)
                    .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 4 })

              Stack() {
                AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText('移出声音池')
              .onClick(() => {
                const pool = row.pool;
                if (pool !== undefined) {
                  this.removeMember(pool.id, member.id);
                }
              })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.toggleMember(pool.id, member.id, !member.enabled);
              }
            })
          }, (member: CastMemberRow) => `${member.id}-${member.enabled}`)
          Blank().height(6)
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ left: row.depth * 16, top: 4, bottom: 4 })
    .padding({ left: 4, right: 4 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
  }

  @Builder
  poolList() {
    List({ space: 0, scroller: this.listScroller }) {
      ForEach(this.rows, (row: PoolTreeRow) => {
        ListItem() {
          if (row.isGroup) {
            this.groupHeaderRow(row)
          } else {
            this.poolCard(row)
          }
        }
        // 未分组表头不可拖动（它只是落点占位）；搜索态列表是拉平命中结果，拖动会打乱归属。
        .onDragStart(() => {
          if (!row.isUngroupedHeader && this.searchQuery.trim().length === 0) {
            this.beginRowDrag(row.key);
          }
        })
      }, (row: PoolTreeRow) => row.key)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8, bottom: 96 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      const row = this.rows[itemIndex];
      if (row !== undefined && !row.isUngroupedHeader && this.searchQuery.trim().length === 0) {
        this.beginRowDrag(row.key);
        return this.dragFollowPreview(row);
      }
      return undefined;
    })
    .onItemDragMove((_event: ItemDragInfo, _itemIndex: number, insertIndex: number) => {
      this.updateRowDropTarget(insertIndex);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitRowDrop(insertIndex);
      } else {
        this.dragging = false;
        this.dragSourceGroupId = '';
        this.dragTargetGroupId = '';
        this.dragRowKey = '';
      }
    })
  }

  /** 拖动跟随图：一行标题，与列表里的观感一致。 */
  @Builder
  dragFollowPreview(row: PoolTreeRow) {
    Text(row.isGroup ? row.title : (row.pool !== undefined ? row.pool.name : ''))
      .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(14)
  }

  @Builder
  editPoolDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.editPoolName,
        placeholder: '声音池名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.editPoolName = value; }
      })
      Row() {
        Text('分组')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text(this.currentGroupLabel())
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
          .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)
      .onClick(() => { this.groupMenuVisible = !this.groupMenuVisible; })
      .bindPopup(this.groupMenuVisible, {
        builder: () => { this.groupMenuPanel(); },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: 240,
        onStateChange: (event: PopupStateChangeParam) => { this.groupMenuVisible = event.isVisible; }
      })
      if (this.editDialogError.length > 0) {
        Text(this.editDialogError)
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  groupDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.groupEditName,
        placeholder: '分组名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.groupEditName = value; }
      })
      if (this.groupDialogError.length > 0) {
        Text(this.groupDialogError)
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  moveGroupContent() {
    Column() {
      Row() {
        Text('顶层')
          .fontSize(BODY_LARGE)
          .fontColor(this.currentMoveParentIsRoot() ? this.themeColorAccent : this.themeColorTextPrimary)
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => { this.confirmMoveGroup(UNGROUPED_ID); })
      }
      .width('100%')
      ForEach(this.moveCandidates(), (group: CastGroupRow) => {
        Text(this.indentName(group))
          .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => { this.confirmMoveGroup(group.id); })
      }, (group: CastGroupRow) => group.id)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private currentMoveParentIsRoot(): boolean {
    for (let index = 0; index < this.groups.length; index++) {
      const group = this.groups[index];
      if (group !== undefined && group.id === this.moveGroupId) {
        return group.parentId.length === 0;
      }
    }
    return false;
  }

  private indentName(group: CastGroupRow): string {
    let indent = '';
    for (let depth = 0; depth < group.depth; depth++) {
      indent += '　';
    }
    return `${indent}${group.name}`;
  }

  @Builder
  pickerContent() {
    Column() {
      SearchBar({
        query: this.pickerQuery,
        placeholder: '搜索音色',
        autoFocus: false,
        onQueryChange: (value: string) => { this.onPickerQuery(value); }
      })
      Column() {
        if (this.pickerCandidates.length === 0) {
          Text('无匹配项')
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%').textAlign(TextAlign.Center)
            .padding({ top: 8, bottom: 8 })
        }
        ForEach(this.pickerCandidates, (candidate: CastMemberRow) => {
          Row() {
            Checkbox()
              .select(candidate.enabled)
              .selectedColor(this.themeColorAccent)
              .onChange((checked: boolean) => {
                this.togglePickerSelection(candidate.id, checked);
              })
            Column() {
              Text(candidate.displayName)
                .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              if (candidate.engineName.length > 0) {
                Text(candidate.engineName)
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                  .maxLines(1)
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 4 })
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => { this.togglePickerSelection(candidate.id, !candidate.enabled); })
        }, (candidate: CastMemberRow) => candidate.id)
      }
      .width('100%')
      .constraintSize({ maxHeight: 320 })
      .margin({ top: 8 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: '声音池导入/导出' }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', '导入 TTS Server 声音池')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileDownload', '导入 multitts 声音池')
        }
        ThemeGroupItem({}) {
          this.ioRow('folder', '导入声音池')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', '导出声音池')
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => {
      this.ioSheetVisible = false;
      // 上游四路都要系统文件选择器；本地没有等价的可写文件选择器（见 §已知边界），
      // 这一条统一走提示，不放假按钮进来。
      this.onToast('声音池导入/导出尚未迁移：本地缺少系统文件选择器与 multitts 的 zip 解析');
    })
  }

  build() {
    // 单根：页面主体 + 六个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
      AppTopBar({
        title: '角色声音池',
        hasNavigation: true,
        collapsed: true,
        navigationIcon: () => { this.navigationSlot(); },
        actions: () => { this.topBarActions(); }
      })

      if (this.searchActive) {
        SearchBar({
          query: this.searchQuery,
          placeholder: '搜索声音池或分组',
          autoFocus: false,
          onQueryChange: (value: string) => { this.onSearchQuery(value); }
        })
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      }

      if (this.searchQuery.trim().length === 0) {
        Text('长按行拖动排序：落在哪个分组的范围里就归入该组；拖到两个分组中间的缝隙就是和下面那个同级（即拖出上面的组）。松手前底部会写明这一把的去向。')
          .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .padding({ left: 20, right: 20, top: 4, bottom: 4 })
      }

      this.poolList()

      if (this.dragging) {
        Text(this.dragOutcomeText())
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
          .width('100%')
          .padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .margin({ left: 12, right: 12, bottom: 6 })
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius(14)
          .shadow({ radius: 3, color: '#33000000', offsetX: 0, offsetY: 2 })
      }

      Stack({ alignContent: Alignment.BottomEnd }) {
        AppFab({
          icon: 'add',
          fabAccessibilityText: '新建声音池',
          onFabClick: () => { this.openCreatePool(); }
        })
      }
      .width('100%')
      .padding({ right: 20, bottom: 20 })
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    // ===== 六个弹层（常驻组合 + show/data：关闭那一刻才留得住退场动画与草稿） =====
    AppAlertDialog({
      title: this.editPoolId.length === 0 ? '新建声音池' : '编辑声音池',
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => { this.savePool(); },
      onDismiss: () => { this.editDialogVisible = false; },
      content: () => { this.editPoolDialogContent(); }
    })
      .visibility(this.editDialogVisible ? Visibility.Visible : Visibility.None)

    AppAlertDialog({
      title: this.groupEditId.length === 0 ? '新建分组' : '重命名分组',
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => { this.saveGroup(); },
      onDismiss: () => { this.groupDialogVisible = false; },
      content: () => { this.groupDialogContent(); }
    })
      .visibility(this.groupDialogVisible ? Visibility.Visible : Visibility.None)

    AppAlertDialog({
      title: `把「${this.groupNameOf(this.moveGroupId)}」移动到`,
      confirmText: '取消',
      showDismiss: false,
      onConfirm: () => { this.moveGroupVisible = false; },
      onDismiss: () => { this.moveGroupVisible = false; },
      content: () => { this.moveGroupContent(); }
    })
      .visibility(this.moveGroupVisible ? Visibility.Visible : Visibility.None)

    AppAlertDialog({
      title: '删除声音池',
      text: this.deletePoolTarget !== undefined
        ? `删除「${this.deletePoolTarget.name}」？其音色成员关系将一并移除（音色本身保留）。` : '',
      confirmText: '删除',
      dismissText: '取消',
      onConfirm: () => { this.confirmDeletePool(); },
      onDismiss: () => {
        this.deletePoolVisible = false;
        this.deletePoolTarget = undefined;
      }
    })
      .visibility(this.deletePoolVisible ? Visibility.Visible : Visibility.None)

    AppAlertDialog({
      title: '删除分组',
      text: `解散「${this.groupNameOf(this.deleteGroupTargetId)}」？子分组会上提到它的父级，池按顺序接在父级末尾。`,
      confirmText: '删除',
      dismissText: '取消',
      onConfirm: () => { this.confirmDeleteGroup(); },
      onDismiss: () => {
        this.deleteGroupVisible = false;
        this.deleteGroupTargetId = '';
      }
    })
      .visibility(this.deleteGroupVisible ? Visibility.Visible : Visibility.None)

    AppAlertDialog({
      title: '添加音色',
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => { this.saveMemberPicker(); },
      onDismiss: () => { this.pickerVisible = false; },
      content: () => { this.pickerContent(); }
    })
      .visibility(this.pickerVisible ? Visibility.Visible : Visibility.None)

    if (this.ioSheetVisible) {
      Column() {
        Column() {
          Blank().layoutWeight(1)
        }
        .width('100%')
        .onClick(() => { this.ioSheetVisible = false; })
        Column() {
          this.ioSheetContent()
        }
        .width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary)
        .borderRadius({ topLeft: 28, topRight: 28 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#52000000')
      .position({ x: 0, y: 0 })
    }
    }
    .width('100%')
    .height('100%')
  }
}
