import { fileIo, picker } from '@kit.CoreFileKit';
import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { AppTabRow } from '../components/AppTabRow';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { UiSwitch } from '../components/settings/UiSwitch';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow, CastMemberRow, CastPoolRow } from '../reader/cast/CastPoolModels';
import {
  POOL_KEY, PoolTreeRow, UNGROUPED_ID, UNGROUPED_KEY, buildPoolTreeRows, savePlan
} from '../reader/cast/CastPoolTree';
import { BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { BgmPoolTransfer, BgmTransferSummary } from '../reader/cast/BgmPoolTransfer';
import { BgmPreviewPlayer } from '../reader/cast/BgmPreviewPlayer';
import { BgmPoolRepository, BgmTrack } from '../data/BgmPoolRepository';
import { appContainer } from '../di/AppContainer';

/**
 * 背景音乐池页，对齐上游 `ui/book/readaloud/cast/BgmPoolScreen.kt`（689 行）
 * + `CastPoolWidgets.kt` 的 `BgmPoolWording` + `BgmPoolViewModel.kt`（606 行）。
 *
 * 两个页签：
 * - 「背景音乐池」：分组树 + 池 + 池内配乐（可勾选、可试听、可移出），拖动排序；
 * - 「配乐库」：导入的音频清单，行尾有开关 / 试听 / 音量 / 改名 / 删除。
 *
 * 与上游的容器差异：上游 `PoolTreeList` 用 `rememberReorderableLazyListState` 的长按拖动；
 * 本地沿用全仓规则页的 `List.editMode(true)` + `onItemDragStart`/`onItemDrop`，
 * 同为「长按拖起、拖到目标位置松手」，且**松手才落库**。
 */
@Component
export struct BgmPoolPage {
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

  // ===== 页签 =====
  /** 0 = 背景音乐池，1 = 配乐库（上游 `BgmPoolTab`）。 */
  @State selectedTab: number = 0;

  // ===== 池数据 =====
  @State pools: CastPoolRow[] = [];
  @State groups: CastGroupRow[] = [];
  @State rows: PoolTreeRow[] = [];
  @State collapsedGroups: Set<string> = new Set<string>();
  @State searchActive: boolean = false;
  @State searchQuery: string = '';
  @State expandedPools: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
  @State memberQueries: Map<string, string> = new Map<string, string>();

  @State dragSourceGroupId: string = '';
  @State dragTargetGroupId: string = '';
  @State dragging: boolean = false;
  private dragRowKey: string = '';

  // ===== 配乐库 =====
  @State tracks: BgmTrack[] = [];
  @State playingId: string = '';

  // ===== 淡入淡出 =====
  @State fadeIn: boolean = true;
  @State fadeOut: boolean = true;
  @State fadeDialogVisible: boolean = false;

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

  @State trackDeleteVisible: boolean = false;
  @State trackDeleteTarget: BgmTrack | undefined = undefined;

  @State trackVolumeVisible: boolean = false;
  @State trackVolumeTarget: BgmTrack | undefined = undefined;
  @State trackVolumeValue: number = 1;

  @State trackRenameVisible: boolean = false;
  @State trackRenameTarget: BgmTrack | undefined = undefined;
  @State trackRenameName: string = '';

  @State ioSheetVisible: boolean = false;
  @State groupMenuVisible: boolean = false;

  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.reload();
  }

  /** 上游 `refresh()`：配乐库 + 池 + 分组 + 拉平行 + 淡入淡出偏好一起重算。 */
  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.tracks = await BgmPoolStore.list(context);
    this.fadeIn = await BgmPoolStore.fadeIn(context);
    this.fadeOut = await BgmPoolStore.fadeOut(context);
    const groups = await BgmPoolStore.listGroups(context);
    const pools = await BgmPoolStore.listPools(context);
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
      const detail = await BgmPoolStore.poolDetail(context, poolId);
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
    let removed = false;
    this.collapsedGroups.forEach((id: string): void => {
      if (id === groupId) {
        removed = true;
      } else {
        next.add(id);
      }
    });
    if (!removed) {
      next.add(groupId);
    }
    this.collapsedGroups = next;
    this.rebuildRows();
  }

  // ===== 池的增删改 =====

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
    const name = this.editPoolName.trim();
    if (name.length === 0) {
      this.editDialogError = '池名不能为空';
      return;
    }
    let ok = false;
    if (this.editPoolId.length === 0) {
      ok = await BgmPoolStore.createPool(context, name, this.editPoolGroupId);
    } else {
      ok = await BgmPoolStore.updatePool(context, this.editPoolId, name, this.editPoolGroupId);
    }
    if (!ok) {
      this.editDialogError = '池名不能为空、不超过 12 字、且不能与已有池重名';
      return;
    }
    this.editDialogVisible = false;
    await this.reload();
  }

  private async togglePoolEnabled(pool: CastPoolRow, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await BgmPoolStore.setPoolEnabled(context, pool.id, enabled);
    await this.reload();
  }

  private async confirmDeletePool(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const target = this.deletePoolTarget;
    if (target === undefined) {
      return;
    }
    await BgmPoolStore.deletePool(context, target.id);
    this.deletePoolVisible = false;
    this.deletePoolTarget = undefined;
    await this.reload();
  }

  private async togglePoolExpand(poolId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.expandedPools.has(poolId)) {
      const next: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
      this.expandedPools.forEach((value: CastMemberRow[], key: string): void => {
        if (key !== poolId) {
          next.set(key, value);
        }
      });
      this.expandedPools = next;
      return;
    }
    const detail = await BgmPoolStore.poolDetail(context, poolId);
    if (detail === undefined) {
      return;
    }
    const next: Map<string, CastMemberRow[]> = new Map<string, CastMemberRow[]>();
    this.expandedPools.forEach((value: CastMemberRow[], key: string): void => {
      next.set(key, value);
    });
    next.set(poolId, detail.members);
    this.expandedPools = next;
  }

  // ===== 成员 =====

  private async toggleMember(poolId: string, trackId: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().bgmPool.setMemberEnabled(context, poolId, trackId, enabled);
    await this.reload();
  }

  private async removeMember(poolId: string, trackId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().bgmPool.removeMembers(context, poolId, [trackId]);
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

  private async openMemberPicker(poolId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.pickerPoolId = poolId;
    this.pickerQuery = '';
    const members = await appContainer().bgmPool.getMembers(context, poolId);
    const selected: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        selected.add(member.trackId);
      }
    }
    this.pickerSelected = selected;
    await this.refreshPickerCandidates(context, poolId);
    this.pickerVisible = true;
  }

  private async refreshPickerCandidates(context: Context, poolId: string): Promise<void> {
    const members = await appContainer().bgmPool.getMembers(context, poolId);
    const existing: Set<string> = new Set<string>();
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        existing.add(member.trackId);
      }
    }
    const query = this.pickerQuery.trim().toLowerCase();
    const candidates: CastMemberRow[] = [];
    for (let index = 0; index < this.tracks.length; index++) {
      const track = this.tracks[index];
      if (track === undefined) {
        continue;
      }
      if (query.length > 0 && track.name.toLowerCase().indexOf(query) < 0) {
        continue;
      }
      candidates.push({
        id: track.id,
        displayName: track.name,
        engineName: '',
        enabled: existing.has(track.id) || this.pickerSelected.has(track.id)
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

  private togglePickerSelection(trackId: string, checked: boolean): void {
    const next: Set<string> = new Set<string>();
    this.pickerSelected.forEach((id: string): void => {
      if (id !== trackId) {
        next.add(id);
      }
    });
    if (checked) {
      next.add(trackId);
    }
    this.pickerSelected = next;
    // 勾选态就地更新候选行，免得整表重算丢掉搜索词。
    const updated: CastMemberRow[] = [];
    for (let index = 0; index < this.pickerCandidates.length; index++) {
      const candidate = this.pickerCandidates[index];
      if (candidate === undefined) {
        continue;
      }
      updated.push({
        id: candidate.id,
        displayName: candidate.displayName,
        engineName: candidate.engineName,
        enabled: next.has(candidate.id)
      });
    }
    this.pickerCandidates = updated;
  }

  private async saveMemberPicker(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().bgmPool.setMembers(context, this.pickerPoolId, this.pickerSelected);
    this.pickerVisible = false;
    await this.reload();
  }

  // ===== 分组 =====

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
    let ok = false;
    if (this.groupEditId.length === 0) {
      ok = await BgmPoolStore.createGroup(context, this.groupEditName, this.groupEditParentId);
    } else {
      ok = await BgmPoolStore.renameGroup(context, this.groupEditId, this.groupEditName);
    }
    if (!ok) {
      this.groupDialogError = '分组名不能为空、不超过 12 字、不含 / 且同级不能重名';
      return;
    }
    this.groupDialogVisible = false;
    await this.reload();
  }

  private async toggleGroupEnabled(groupId: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await BgmPoolStore.setGroupEnabled(context, groupId, enabled);
    await this.reload();
  }

  private async confirmDeleteGroup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.deleteGroupTargetId.length === 0) {
      return;
    }
    await BgmPoolStore.dissolveGroup(context, this.deleteGroupTargetId);
    this.deleteGroupVisible = false;
    this.deleteGroupTargetId = '';
    await this.reload();
  }

  private async confirmMoveGroup(parentId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const moved = await BgmPoolStore.moveGroupToParent(context, this.moveGroupId, parentId);
    if (!moved) {
      this.onToast('不能把分组移动到它自己或自己的子分组下面');
      return;
    }
    this.moveGroupVisible = false;
    await this.reload();
  }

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
    if (this.searchQuery.trim().length > 0 || rowKey.length === 0) {
      return;
    }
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
    if (at === 0) {
      at = 1;
    }
    reordered.splice(at, 0, moved);
    const plan = savePlan(reordered, this.pools, this.groups, rowKey);
    if (plan === undefined) {
      return;
    }
    await BgmPoolStore.saveSlots(context, plan.poolSlots, plan.groupSlots);
    await this.reload();
  }

  private dragOutcomeText(): string {
    if (!this.dragging) {
      return '';
    }
    const source = this.dragSourceGroupId;
    const target = this.dragTargetGroupId;
    if (target === source) {
      return target.length === 0 ? '松手：留在未分组 / 根层，只调整顺序'
        : `松手：留在「${this.groupNameOf(target)}」内，只调整顺序`;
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

  private indentName(group: CastGroupRow): string {
    let indent = '';
    for (let depth = 0; depth < group.depth; depth++) {
      indent += '　';
    }
    return `${indent}${group.name}`;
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

  // ===== 配乐库 =====

  /** 上游 `formatSize`：三档（MB / KB / B）。 */
  private formatSize(bytes: number): string {
    if (bytes >= 1048576) {
      return `${(bytes / 1048576).toFixed(1)} MB`;
    }
    if (bytes >= 1024) {
      return `${Math.floor(bytes / 1024)} KB`;
    }
    return `${bytes} B`;
  }

  /** 上游 `formatDuration`：`m:ss`。 */
  private formatDuration(millis: number): string {
    const totalSeconds = Math.floor(millis / 1000);
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    return `${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
  }

  private trackSubtitle(track: BgmTrack): string {
    let missing = false;
    try {
      missing = track.path.length === 0;
    } catch (_) {
      missing = true;
    }
    if (missing) {
      return '音频文件已丢失';
    }
    const size = this.formatSize(track.sizeBytes);
    if (track.durationMs > 0) {
      return `${size} · ${this.formatDuration(track.durationMs)}`;
    }
    return size;
  }

  private isTrackMissing(track: BgmTrack): boolean {
    if (track.path.length === 0) {
      return true;
    }
    try {
      return !fileIoAccessible(track.path);
    } catch (_) {
      return true;
    }
  }

  private async toggleTrackEnabled(track: BgmTrack, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await BgmPoolStore.setEnabled(context, track.id, enabled);
    await this.reload();
  }

  /** 试听：用曲目自身音量（不含总音量与段内音量，对齐上游 `Play(id, path, volume)`）。 */
  private async toggleTrackPlay(track: BgmTrack): Promise<void> {
    if (this.playingId === track.id) {
      await BgmPreviewPlayer.getInstance().release();
      this.playingId = '';
      return;
    }
    this.playingId = track.id;
    const player = BgmPreviewPlayer.getInstance();
    await player.play(track.path, track.volume, (): void => {
      this.playingId = '';
    }, (message: string): void => {
      this.playingId = '';
      this.onToast(message);
    });
  }

  private async saveTrackVolume(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const target = this.trackVolumeTarget;
    if (target === undefined) {
      return;
    }
    await BgmPoolStore.setTrackVolume(context, target.id, this.trackVolumeValue);
    this.trackVolumeVisible = false;
    await this.reload();
  }

  private async saveTrackRename(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const target = this.trackRenameTarget;
    if (target === undefined) {
      return;
    }
    const ok = await BgmPoolStore.renameTrack(context, target.id, this.trackRenameName);
    if (!ok) {
      this.onToast('名字为空，或已经有同名的配乐。');
      return;
    }
    this.trackRenameVisible = false;
    await this.reload();
  }

  private async confirmDeleteTrack(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const target = this.trackDeleteTarget;
    if (target === undefined) {
      return;
    }
    if (this.playingId === target.id) {
      await BgmPreviewPlayer.getInstance().release();
      this.playingId = '';
    }
    await BgmPoolStore.delete(context, target);
    this.trackDeleteVisible = false;
    this.trackDeleteTarget = undefined;
    await this.reload();
  }

  private async importAudio(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const result = await BgmPoolStore.importFiles(context, await pickAudioUris(context));
    if (result.added === 0 && result.skipped === 0) {
      return;
    }
    this.onToast(`导入 ${result.added} 个，跳过 ${result.skipped} 个`);
    await this.reload();
  }

  private async exportPackage(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const summary: BgmTransferSummary | undefined = await BgmPoolTransfer.exportPackage(context);
      if (summary === undefined) {
        return;
      }
      this.onToast('音乐包已导出');
    } catch (error) {
      this.onToast(`导出失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async importPackage(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const summary: BgmTransferSummary | undefined = await BgmPoolTransfer.importPackage(context);
      if (summary === undefined) {
        return;
      }
      this.onToast(`导入音乐池 ${summary.pools} 个、配乐 ${summary.tracks} 段，跳过 ${summary.skippedMissing} 段（包里没有音频）`);
      await this.reload();
    } catch (error) {
      this.onToast(error instanceof Error ? error.message : '这个文件不是本软件导出的音乐包');
    }
  }

  // ===== 视图 =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText('返回')
    .onClick(() => this.onBack());
  }

  /** 上游动作：导入导出 / 淡入淡出常驻；搜索 / 新建分组只在池页签出现。 */
  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('背景音乐导入/导出')
      .onClick(() => { this.ioSheetVisible = true; });

      Stack() {
        AppGlyph({ name: 'settings', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('淡入淡出')
      .onClick(() => { this.fadeDialogVisible = true; });

      if (this.selectedTab === 0) {
        Stack() {
          AppGlyph({
            name: this.searchActive ? 'searchPrecisionOn' : 'search',
            glyphSize: 22,
            tint: this.themeColorTextPrimary
          })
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
          { value: '重命名分组', action: () => { this.openRenameGroup(row.groupId); } },
          { value: '新建子分组', action: () => { this.openCreateGroup(row.groupId); } },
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
                placeholder: '搜索配乐',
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
            .accessibilityText('添加配乐')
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
            Text('池内还没有配乐，点 + 添加。')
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
              Text(member.displayName)
                .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
                .margin({ left: 4 })

              // 上游 `memberTrailing`：配乐成员行尾是试听按钮。
              Stack() {
                AppGlyph({
                  name: this.playingId === member.id ? 'pause' : 'playArrow',
                  glyphSize: 20,
                  tint: this.themeColorAccent
                })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText(this.playingId === member.id ? '停止播放' : '播放')
              .onClick(() => {
                this.playMember(member.id);
              })

              Stack() {
                AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText('移出音乐池')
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

  private async playMember(trackId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.playingId === trackId) {
      await BgmPreviewPlayer.getInstance().release();
      this.playingId = '';
      return;
    }
    const track = await appContainer().bgmPool.getTrack(context, trackId);
    if (track === undefined) {
      this.onToast('播放失败');
      return;
    }
    if (this.isTrackMissing(track)) {
      this.onToast('音频文件已丢失');
      return;
    }
    this.playingId = trackId;
    await BgmPreviewPlayer.getInstance().play(track.path, track.volume, (): void => {
      this.playingId = '';
    }, (message: string): void => {
      this.playingId = '';
      this.onToast(message);
    });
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

  @Builder
  dragFollowPreview(row: PoolTreeRow) {
    Text(row.isGroup ? row.title : (row.pool !== undefined ? row.pool.name : ''))
      .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(14)
  }

  /** 配乐库一行（上游 `BgmTrackRow`）：名字 + 副标题 + 开关 + 试听 + 音量 + 改名 + 删除。 */
  @Builder
  trackRow(track: BgmTrack) {
    Row() {
      Column() {
        Text(track.name)
          .fontSize(LABEL_LARGE)
          .fontColor(this.isTrackMissing(track) ? this.themeColorTextTertiary : this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.trackSubtitle(track))
          .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding({ top: 8, bottom: 8 })

      Toggle({ type: ToggleType.Switch, isOn: track.enabled })
        .selectedColor(this.themeColorAccent)
        .enabled(!this.isTrackMissing(track))
        .onChange((isOn: boolean) => { this.toggleTrackEnabled(track, isOn); })

      Stack() {
        AppGlyph({
          name: this.playingId === track.id ? 'pause' : 'playArrow',
          glyphSize: 20,
          tint: this.themeColorAccent
        })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText(this.playingId === track.id ? '停止播放' : '播放')
      .onClick(() => { this.toggleTrackPlay(track); })

      Stack() {
        AppGlyph({
          name: 'tune',
          glyphSize: 20,
          tint: track.volume < 0.999 ? this.themeColorAccent : this.themeColorOnSurfaceVariant
        })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText('音量')
      .onClick(() => {
        this.trackVolumeTarget = track;
        this.trackVolumeValue = track.volume;
        this.trackVolumeVisible = true;
      })

      Stack() {
        AppGlyph({ name: 'edit', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText('改名')
      .onClick(() => {
        this.trackRenameTarget = track;
        this.trackRenameName = track.name;
        this.trackRenameVisible = true;
      })

      Stack() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText('删除')
      .onClick(() => {
        this.trackDeleteTarget = track;
        this.trackDeleteVisible = true;
      })
    }
    .width('100%')
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .margin({ bottom: 4 })
  }

  @Builder
  trackLibrary() {
    if (this.tracks.length === 0) {
      Column() {
        AppGlyph({ name: 'cloudDownload', glyphSize: 48, tint: this.themeColorTextTertiary })
          .margin({ bottom: 12 })
        Text('还没有背景音乐，导入音频文件后会出现在这里')
          .fontSize(BODY_LARGE).fontColor(this.themeColorOnSurfaceVariant)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 16 })
        Text('导入音频')
          .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          .borderRadius(20)
          .border({ width: 1.5, color: this.themeColorAccent })
          .onClick(() => { this.importAudio(); })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding({ left: 32, right: 32 })
    } else {
      List({ space: 0 }) {
        ListItem() {
          Text('先把音频导进这里，再分配到背景音乐池')
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .padding({ left: 4, right: 4, top: 8, bottom: 8 })
        }
        ForEach(this.tracks, (track: BgmTrack) => {
          ListItem() {
            this.trackRow(track)
          }
        }, (track: BgmTrack) => `${track.id}-${track.enabled}-${track.volume}`)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 12, right: 12, top: 0, bottom: 96 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    }
  }

  @Builder
  editPoolDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.editPoolName,
        placeholder: '音乐池名称',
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
      Text('顶层')
        .fontSize(BODY_LARGE)
        .fontColor(this.currentMoveParentIsRoot() ? this.themeColorAccent : this.themeColorTextPrimary)
        .width('100%')
        .padding({ left: 8, right: 8, top: 10, bottom: 10 })
        .onClick(() => { this.confirmMoveGroup(UNGROUPED_ID); })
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

  @Builder
  pickerContent() {
    Column() {
      SearchBar({
        query: this.pickerQuery,
        placeholder: '搜索配乐',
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
            Text(candidate.displayName)
              .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
              .margin({ left: 4 })
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => { this.togglePickerSelection(candidate.id, !candidate.enabled); })
        }, (candidate: CastMemberRow) => `${candidate.id}-${candidate.enabled}`)
      }
      .width('100%')
      .constraintSize({ maxHeight: 320 })
      .margin({ top: 8 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  trackVolumeContent() {
    Column({ space: 8 }) {
      Row() {
        Text(`${Math.round(this.trackVolumeValue * 100)}%`)
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      Slider({
        value: this.trackVolumeValue,
        min: 0,
        max: 1,
        step: 0.05,
        style: SliderStyle.OutSet
      })
        .selectedColor(this.themeColorAccent)
        .width('100%')
        .onChange((value: number) => { this.trackVolumeValue = value; })
      Text('对这条导入的音乐全局生效，用在哪个池都一样')
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  trackRenameContent() {
    Column({ space: 8 }) {
      DialogTextInput({
        initialText: this.trackRenameName,
        placeholder: '配乐名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.trackRenameName = value; }
      })
      Text('只改显示名，音频文件不动；已经分配给这条配乐的场景会跟着用新名字。')
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  fadeContent() {
    Column({ space: 4 }) {
      UiSwitch({
        title: '缓入',
        detail: '切场景时新配乐从静音渐起到正常音量',
        value: this.fadeIn,
        showDivider: true,
        onChange: (value: boolean) => {
          this.fadeIn = value;
          this.saveFade(true);
        }
      })
      UiSwitch({
        title: '缓出',
        detail: '切场景时旧配乐渐弱到静音后再停',
        value: this.fadeOut,
        showDivider: false,
        onChange: (value: boolean) => {
          this.fadeOut = value;
          this.saveFade(false);
        }
      })
    }
    .width('100%')
  }

  /** 淡入淡出改动即时落库（上游 `SetFadeIn` / `SetFadeOut` 立刻写偏好），确定只是收尾。 */
  private async saveFade(isFadeIn: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await BgmPoolStore.setFade(context, isFadeIn ? this.fadeIn : this.fadeOut, isFadeIn);
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: '背景音乐导入/导出' }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('folderOpen', '导入音乐包（zip）', true)
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', '导出音乐包（zip）', false)
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string, isImport: boolean) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => {
      this.ioSheetVisible = false;
      if (isImport) {
        this.importPackage();
      } else {
        this.exportPackage();
      }
    })
  }

  build() {
    // 单根：页面主体 + 十个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '背景音乐池',
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        AppTabRow({
          titles: ['背景音乐池', '配乐库'],
          selectedIndex: this.selectedTab,
          onSelect: (index: number) => { this.selectedTab = index; }
        })

        if (this.selectedTab === 0) {
          if (this.searchActive) {
            SearchBar({
              query: this.searchQuery,
              placeholder: '搜索音乐池或分组',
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
        } else {
          this.trackLibrary()
        }

        Stack({ alignContent: Alignment.BottomEnd }) {
          AppFab({
            icon: this.selectedTab === 0 ? 'add' : 'cloudDownload',
            fabAccessibilityText: this.selectedTab === 0 ? '新建背景音乐池' : '导入音频',
            onFabClick: () => {
              if (this.selectedTab === 0) {
                this.openCreatePool();
              } else {
                this.importAudio();
              }
            }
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

      // ===== 弹层（常驻组合 + show/data：关闭那一刻才留得住退场动画与草稿） =====
      AppAlertDialog({
        title: this.editPoolId.length === 0 ? '新建背景音乐池' : '编辑背景音乐池',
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
        title: '删除背景音乐池',
        text: this.deletePoolTarget !== undefined
          ? `删除「${this.deletePoolTarget.name}」？池内配乐会留在配乐库里。` : '',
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
        title: '添加配乐',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.saveMemberPicker(); },
        onDismiss: () => { this.pickerVisible = false; },
        content: () => { this.pickerContent(); }
      })
        .visibility(this.pickerVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除背景音乐',
        text: this.trackDeleteTarget !== undefined
          ? `确定删除「${this.trackDeleteTarget.name}」？应用内复制的音频文件会一并删除。` : '',
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => { this.confirmDeleteTrack(); },
        onDismiss: () => {
          this.trackDeleteVisible = false;
          this.trackDeleteTarget = undefined;
        }
      })
        .visibility(this.trackDeleteVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '音量',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.saveTrackVolume(); },
        onDismiss: () => { this.trackVolumeVisible = false; },
        content: () => { this.trackVolumeContent(); }
      })
        .visibility(this.trackVolumeVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '配乐名称',
        confirmText: '确认',
        dismissText: '取消',
        confirmEnabled: this.trackRenameName.trim().length > 0,
        onConfirm: () => { this.saveTrackRename(); },
        onDismiss: () => { this.trackRenameVisible = false; },
        content: () => { this.trackRenameContent(); }
      })
        .visibility(this.trackRenameVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '背景音乐淡入淡出',
        confirmText: '确定',
        showDismiss: false,
        onConfirm: () => { this.fadeDialogVisible = false; },
        onDismiss: () => { this.fadeDialogVisible = false; },
        content: () => { this.fadeContent(); }
      })
        .visibility(this.fadeDialogVisible ? Visibility.Visible : Visibility.None)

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

/** 文件是否还在：单独抽出来，方便调用点统一 try/catch。 */
function fileIoAccessible(path: string): boolean {
  return fileIo.accessSync(path);
}

/** 选音频文件（上游 `ActivityResultContracts.OpenMultipleDocuments` 选音频，最多 50 个）。 */
async function pickAudioUris(context: Context): Promise<string[]> {
  const options = new picker.AudioSelectOptions();
  options.maxSelectNumber = 50;
  try {
    return await new picker.AudioViewPicker(context).select(options);
  } catch (error) {
    console.warn(`选择音频失败：${error instanceof Error ? error.message : String(error)}`);
    return [];
  }
}
