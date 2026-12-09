/**
 * 背景音乐池页，对齐上游 `ui/book/readaloud/cast/BgmPoolScreen.kt`（689 行）
 * + `CastPoolWidgets.kt` 的 `BgmPoolWording` + `BgmPoolViewModel.kt`（606 行）。
 *
 * 两个页签：
 * - 「背景音乐池」：分组树 + 池 + 池内配乐（可勾选、可试听、可移出），拖动排序；
 * - 「配乐库」：导入的音频清单，行尾有开关 / 试听 / 音量 / 改名 / 删除。
 *
 * 本页只留纯界面态：编辑池草稿（名字 + 分组）、分组草稿名、配乐改名草稿、音量草稿、
 * 导入导出浮层、淡入淡出浮层、拖动跟随、列表 scroller。
 * 池 / 分组 / 成员 / 配乐库 / 弹层目标 / 拖动两端全部来自 `BgmPoolViewModel`，
 * 用户动作一律折算成 `BgmPoolIntent` 发过去（上游 UDF 同构）。
 *
 * 与上游的容器差异：上游 `PoolTreeList` 用 `rememberReorderableLazyListState` 的长按拖动；
 * 本地沿用全仓规则页的 `List.editMode(true)` + `onItemDragStart`/`onItemDrop`，
 * 同为「长按拖起、拖到目标位置松手」，且**松手才落库**。
 * 另一个差异是选择器：上游用 SAF launcher，本地 `picker` 由页面调、容器只拿路径干活，
 * 分工与上游一致（VM 不碰选择器）。
 */
import { picker } from '@kit.CoreFileKit';
import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { AppTabRow } from '../components/AppTabRow';
import { DialogTextInput } from '../components/DialogInputs';
import { UiSwitch } from '../components/settings/UiSwitch';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow, CastPoolRow } from '../reader/cast/CastPoolModels';
import { PoolTreeRow, UNGROUPED_ID } from '../reader/cast/CastPoolTree';
import { BgmPoolTransfer } from '../reader/cast/BgmPoolTransfer';
import { BgmPreviewPlayer } from '../reader/cast/BgmPreviewPlayer';
import { CastMemberUi, ExpandedPoolUi } from '../domain/contract/CastPoolViewContract';
import {
  BgmPoolEffect, BgmPoolIntent, BgmPoolTab, BgmPoolUiState, BgmTrackUi, emptyBgmPoolUiState,
  bgmPoolIntentAskDeleteGroup, bgmPoolIntentAskDeletePool, bgmPoolIntentAskDeleteTrack,
  bgmPoolIntentAskExportPackage, bgmPoolIntentAskImport, bgmPoolIntentAskImportPackage,
  bgmPoolIntentAskMoveGroup, bgmPoolIntentAskRenameGroup, bgmPoolIntentAskRenameTrack,
  bgmPoolIntentAskTrackVolume, bgmPoolIntentConfirmDeleteGroup, bgmPoolIntentConfirmDeletePool,
  bgmPoolIntentConfirmDeleteTrack, bgmPoolIntentConfirmGroupDialog, bgmPoolIntentConfirmMoveGroup,
  bgmPoolIntentConfirmRenameTrack, bgmPoolIntentDismissDelete, bgmPoolIntentDismissDeleteGroup,
  bgmPoolIntentDismissDialog, bgmPoolIntentDismissGroupDialog, bgmPoolIntentDismissMemberPicker,
  bgmPoolIntentDismissMoveGroup, bgmPoolIntentDismissTrackDelete, bgmPoolIntentDismissTrackRename,
  bgmPoolIntentDismissTrackVolume, bgmPoolIntentExportPackageTo, bgmPoolIntentFilesPicked,
  bgmPoolIntentImportPackagePicked, bgmPoolIntentMoveItem, bgmPoolIntentPlayFinished,
  bgmPoolIntentPlayToggle, bgmPoolIntentRemoveMember, bgmPoolIntentSaveMemberPicker,
  bgmPoolIntentSavePool, bgmPoolIntentSaveSortOrder, bgmPoolIntentSelectTab,
  bgmPoolIntentSetFadeIn, bgmPoolIntentSetFadeOut, bgmPoolIntentSetGroupEnabled,
  bgmPoolIntentSetPoolEnabled, bgmPoolIntentSetSearch, bgmPoolIntentSetTrackEnabled,
  bgmPoolIntentSetTrackVolume, bgmPoolIntentShowCreateDialog, bgmPoolIntentShowCreateGroup,
  bgmPoolIntentShowEditDialog, bgmPoolIntentShowMemberPicker, bgmPoolIntentToggleGroup,
  bgmPoolIntentToggleMemberEnabled, bgmPoolIntentTogglePickerSelection,
  bgmPoolIntentTogglePoolExpand, bgmPoolIntentUpdateMemberQuery, bgmPoolIntentUpdatePickerQuery,
  bgmPoolIntentUpdateSearch
} from '../domain/contract/BgmPoolContract';
import { BgmPoolViewModel } from '../viewmodel/BgmPoolViewModel';
import { Strings } from '../lib/Strings';

@Component
export struct BgmPoolPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  /** 容器发布的全量状态（池、分组、行、成员、配乐库、弹层目标、拖动两端）。 */
  @State uiState: BgmPoolUiState = emptyBgmPoolUiState();
  private model: BgmPoolViewModel | undefined = undefined;

  // ===== 弹层草稿（上游在弹层组件里 `remember(current)`，属界面态） =====
  /** 编辑池的名称草稿。 */
  @State poolNameDraft: string = '';
  /** 编辑池选中的分组草稿。 */
  @State poolGroupDraft: string = UNGROUPED_ID;
  /** 分组候选是否展开（上游 `CastFieldStack` 的 `expanded`）。 */
  @State groupMenuVisible: boolean = false;
  /** 分组对话框的名称草稿。 */
  @State groupEditName: string = '';
  /** 配乐改名的名称草稿。 */
  @State trackRenameName: string = '';
  /** 配乐音量的草稿值（0–1）。 */
  @State trackVolumeValue: number = 1;

  // ===== 浮层（上游页面级 `remember`） =====
  @State fadeDialogVisible: boolean = false;
  @State ioSheetVisible: boolean = false;

  // ===== 拖动与列表 =====
  private dragRowKey: string = '';
  private listScroller: Scroller = new Scroller();
  // 弹层「刚打开」的边沿追踪：只在从关到开那一次重置草稿。
  private poolDialogKey: string = '';
  private groupDialogKey: string = '';
  private trackRenameKey: string = '';
  private trackVolumeKey: string = '';

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: BgmPoolViewModel = new BgmPoolViewModel();
    this.model = model;
    model.bindStateSink((state: BgmPoolUiState): void => { this.applyState(state); });
    model.bindEffectSink((effect: BgmPoolEffect): void => { this.handleEffect(effect); });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
    BgmPreviewPlayer.getInstance().release().catch((error: Error): void => {
      console.warn(`配乐试听播放器释放失败：${error.message}`);
    });
  }

  private dispatch(intent: BgmPoolIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 容器每发布一次状态都走这里：顺便处理「弹层刚打开时重置草稿」的边沿。 */
  private applyState(state: BgmPoolUiState): void {
    const poolKey: string = BgmPoolPage.poolDialogKeyOf(state);
    const groupKey: string = BgmPoolPage.groupDialogKeyOf(state);
    const renameKey: string = state.trackRenameTarget !== undefined ? state.trackRenameTarget.id : '';
    const volumeKey: string = state.trackVolumeTarget !== undefined ? state.trackVolumeTarget.id : '';
    this.uiState = state;
    if (state.editDialog !== undefined && poolKey !== this.poolDialogKey) {
      this.poolNameDraft = state.editDialog.name;
      this.poolGroupDraft = state.editDialog.groupId;
      this.groupMenuVisible = false;
    }
    this.poolDialogKey = poolKey;
    if (state.groupDialog !== undefined && groupKey !== this.groupDialogKey) {
      this.groupEditName = state.groupDialog.name;
    }
    this.groupDialogKey = groupKey;
    if (state.trackRenameTarget !== undefined && renameKey !== this.trackRenameKey) {
      this.trackRenameName = state.trackRenameTarget.name;
    }
    this.trackRenameKey = renameKey;
    if (state.trackVolumeTarget !== undefined && volumeKey !== this.trackVolumeKey) {
      this.trackVolumeValue = state.trackVolumeTarget.volume;
    }
    this.trackVolumeKey = volumeKey;
  }

  private static poolDialogKeyOf(state: BgmPoolUiState): string {
    const dialog = state.editDialog;
    if (dialog === undefined) {
      return '';
    }
    return dialog.editingId === undefined ? 'new' : `edit:${dialog.editingId}`;
  }

  private static groupDialogKeyOf(state: BgmPoolUiState): string {
    const dialog = state.groupDialog;
    if (dialog === undefined) {
      return '';
    }
    const editing: string = dialog.editingId === undefined ? 'new' : `edit:${dialog.editingId}`;
    return `${editing}@${dialog.parentId}`;
  }

  /** 容器发来的副作用：选择器与播放器都由页面落地（上游 `LaunchedEffect(effects)`）。 */
  private handleEffect(effect: BgmPoolEffect): void {
    switch (effect.kind) {
      case 'ShowToast':
        this.onToast(effect.message);
        break;
      case 'OpenFilePicker':
        this.pickAudioFiles();
        break;
      case 'OpenPackagePicker':
        this.pickImportPackage();
        break;
      case 'SavePackageTo':
        // 建议文件名由 `BgmPoolTransfer.BGM_TRANSFER_FILE_NAME` 提供，与 effect.fileName 同源。
        this.pickExportPackage();
        break;
      case 'Play':
        this.playTrack(effect.path, effect.volume);
        break;
      case 'Stop':
        this.stopTrack();
        break;
      default:
        break;
    }
  }

  // ===== 选择器（页面选路径，容器干活） =====

  private async pickAudioFiles(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const paths: string[] = await pickAudioUris(context);
    this.dispatch(bgmPoolIntentFilesPicked(paths));
  }

  private async pickImportPackage(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await BgmPoolTransfer.pickImportPath(context);
    if (path === undefined) {
      return;
    }
    this.dispatch(bgmPoolIntentImportPackagePicked(path));
  }

  private async pickExportPackage(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await BgmPoolTransfer.pickExportPath(context);
    if (path === undefined) {
      return;
    }
    this.dispatch(bgmPoolIntentExportPackageTo(path));
  }

  // ===== 试听播放器 =====

  /** 上游 `Play`：先停后放，音量用这条配乐自己的；失败时清 playingId 并提示。 */
  private playTrack(path: string, volume: number): void {
    const player = BgmPreviewPlayer.getInstance();
    player.play(path, volume, (): void => {
      this.dispatch(bgmPoolIntentPlayFinished());
    }, (message: string): void => {
      this.dispatch(bgmPoolIntentPlayFinished());
      this.onToast(message);
    }).catch((error: Error): void => {
      this.dispatch(bgmPoolIntentPlayFinished());
      this.onToast(`播放失败：${error.message}`);
    });
  }

  private stopTrack(): void {
    BgmPreviewPlayer.getInstance().release().catch((error: Error): void => {
      console.warn(`配乐试听播放器释放失败：${error.message}`);
    });
  }

  // ===== 派生视图（都从容器状态现算，避免与容器各存一份） =====

  private expandedPoolOf(poolId: string): ExpandedPoolUi | undefined {
    const expanded: ExpandedPoolUi[] = this.uiState.expandedPools;
    for (let index = 0; index < expanded.length; index++) {
      const item = expanded[index];
      if (item !== undefined && item.poolId === poolId) {
        return item;
      }
    }
    return undefined;
  }

  /** 成员筛选词只管显示：状态里留的是池的全量成员，删空关键词就能看回来。 */
  private visibleMembers(poolId: string): CastMemberUi[] {
    const opened: ExpandedPoolUi | undefined = this.expandedPoolOf(poolId);
    if (opened === undefined) {
      return [];
    }
    const query: string = opened.memberQuery.trim();
    if (query.length === 0) {
      return opened.members;
    }
    const lower: string = query.toLowerCase();
    const result: CastMemberUi[] = [];
    for (let index = 0; index < opened.members.length; index++) {
      const member = opened.members[index];
      if (member !== undefined && member.displayName.toLowerCase().indexOf(lower) >= 0) {
        result.push(member);
      }
    }
    return result;
  }

  private memberQueryOf(poolId: string): string {
    const opened: ExpandedPoolUi | undefined = this.expandedPoolOf(poolId);
    return opened === undefined ? '' : opened.memberQuery;
  }

  private groupNameOf(groupId: string): string {
    const groups: CastGroupRow[] = this.uiState.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === groupId) {
        return group.name;
      }
    }
    return '未分组';
  }

  /** 分组头计数：直属子项（池 + 子组）里开着的 / 总数（上游 `childCount`）。 */
  private childCount(groupId: string, withSubgroups: boolean): string {
    let on = 0;
    let total = 0;
    const pools: CastPoolRow[] = this.uiState.pools;
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.groupId === groupId) {
        total++;
        if (pool.enabled) {
          on++;
        }
      }
    }
    if (withSubgroups) {
      const groups: CastGroupRow[] = this.uiState.groups;
      for (let index = 0; index < groups.length; index++) {
        const group = groups[index];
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

  private currentGroupLabel(): string {
    if (this.poolGroupDraft === UNGROUPED_ID) {
      return '未分组';
    }
    return this.groupNameOf(this.poolGroupDraft);
  }

  private indentLabel(name: string, depth: number): string {
    let indent = '';
    for (let level = 0; level < depth; level++) {
      indent += '　';
    }
    return `${indent}${name}`;
  }

  private moveCandidates(): CastGroupRow[] {
    const groups: CastGroupRow[] = this.uiState.groups;
    const targetId: string = this.uiState.moveGroupTarget !== undefined
      ? this.uiState.moveGroupTarget : '';
    let selfPath = '';
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === targetId) {
        selfPath = group.path;
        break;
      }
    }
    const prefix = `${selfPath}/`;
    const result: CastGroupRow[] = [];
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined || group.id === targetId) {
        continue;
      }
      // 不能挂到自己或自己的子孙下面：整棵子树从候选里剔掉。
      if (selfPath.length > 0 && group.path.indexOf(prefix) === 0) {
        continue;
      }
      result.push(group);
    }
    return result;
  }

  private currentMoveParentIsRoot(): boolean {
    const targetId: string = this.uiState.moveGroupTarget !== undefined
      ? this.uiState.moveGroupTarget : '';
    const groups: CastGroupRow[] = this.uiState.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === targetId) {
        return group.parentId.length === 0;
      }
    }
    return false;
  }

  private poolDialogErrorText(): string {
    const dialog = this.uiState.editDialog;
    if (dialog === undefined || dialog.errorResKey === undefined) {
      return '';
    }
    if (dialog.errorResKey === 'cast_pool_name_invalid') {
      // 照上游 strings.xml 的 cast_pool_name_invalid
      return Strings.get('cast_pool_name_invalid');
    }
    return '';
  }

  private groupDialogErrorText(): string {
    const dialog = this.uiState.groupDialog;
    if (dialog === undefined || dialog.errorResKey === undefined) {
      return '';
    }
    if (dialog.errorResKey === 'cast_group_name_invalid') {
      // 照上游 strings.xml 的 cast_group_name_invalid
      return Strings.get('cast_group_name_invalid');
    }
    return '';
  }

  /** 上游 `confirmEnabled = trimmed.isNotBlank() && trimmed != current.name`。 */
  private renameConfirmEnabled(): boolean {
    const target: BgmTrackUi | undefined = this.uiState.trackRenameTarget;
    if (target === undefined) {
      return false;
    }
    const trimmed: string = this.trackRenameName.trim();
    return trimmed.length > 0 && trimmed !== target.name;
  }

  private deleteTargetName(): string {
    const target: BgmTrackUi | undefined = this.uiState.trackDeleteTarget;
    return target === undefined ? '' : target.name;
  }

  private deletePoolTargetName(): string {
    const target: CastPoolRow | undefined = this.uiState.deleteTarget;
    return target === undefined ? '' : target.name;
  }

  private volumeTargetName(): string {
    const target: BgmTrackUi | undefined = this.uiState.trackVolumeTarget;
    return target === undefined ? '' : target.name;
  }

  private playingId(): string {
    const playing: string | undefined = this.uiState.playingId;
    return playing === undefined ? '' : playing;
  }

  private dragOutcomeText(): string {
    const sourceId: string | undefined = this.uiState.dragSourceGroupId;
    if (sourceId === undefined) {
      return '';
    }
    if (this.uiState.searchQuery.trim().length > 0) {
      return '';
    }
    const targetId: string | undefined = this.uiState.dragTargetGroupId;
    // 落点 undefined = 非法（拖进自己或自己的子树）
    if (targetId === undefined) {
      // 照上游 strings.xml 的 cast_pool_drag_invalid
      return Strings.get('cast_pool_drag_invalid');
    }
    const source: string = this.groupNameOf(sourceId);
    if (targetId === sourceId) {
      return targetId.length === 0 ? '松手：留在未分组 / 根层，只调整顺序'
        : `松手：留在「${source}」内，只调整顺序`;
    }
    if (targetId.length === 0) {
      return `松手：拖出「${source}」，归入未分组 / 根层`;
    }
    if (sourceId.length === 0) {
      return `松手：放入「${this.groupNameOf(targetId)}」`;
    }
    return `松手：从「${source}」移到「${this.groupNameOf(targetId)}」`;
  }

  // ===== 拖动排序 =====

  private rowIndexOf(key: string): number {
    const rows: PoolTreeRow[] = this.uiState.rows;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined && row.key === key) {
        return index;
      }
    }
    return -1;
  }

  /** 拖动过程中的一次挪动：按被拖行的当前下标发绝对下标（上游 `MoveItem(from, to)`）。 */
  private applyDragMove(insertIndex: number): void {
    const rows: PoolTreeRow[] = this.uiState.rows;
    if (rows.length === 0) {
      return;
    }
    const from: number = this.rowIndexOf(this.dragRowKey);
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to < 0) {
      to = 0;
    }
    if (to >= rows.length) {
      to = rows.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(bgmPoolIntentMoveItem(from, to));
  }

  // ===== 视图 =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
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
      .accessibilityText(Strings.get('cast_bgm_io'))
      .onClick(() => { this.ioSheetVisible = true; });

      Stack() {
        AppGlyph({ name: 'settings', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('淡入淡出')
      .onClick(() => { this.fadeDialogVisible = true; });

      if (this.uiState.selectedTab === BgmPoolTab.Pools) {
        Stack() {
          AppGlyph({
            name: this.uiState.searchActive ? 'searchPrecisionOn' : 'search',
            glyphSize: 22,
            tint: this.themeColorTextPrimary
          })
        }
        .width(40).height(40).borderRadius(20)
        .accessibilityText(Strings.get('search'))
        .onClick(() => { this.dispatch(bgmPoolIntentSetSearch(!this.uiState.searchActive)); });

        Stack() {
          AppGlyph({ name: 'folder', glyphSize: 22, tint: this.themeColorTextPrimary })
        }
        .width(40).height(40).borderRadius(20)
        .accessibilityText(Strings.get('group_add'))
        .onClick(() => { this.dispatch(bgmPoolIntentShowCreateGroup(UNGROUPED_ID)); });
      }
    }
  }

  /** 分组头（上游 `GroupHeader`）：文件夹图标 + 名字 + 开关 + 计数 + 更多菜单 + 折叠箭头。 */
  @Builder
  groupHeaderRow(row: PoolTreeRow) {
    Row() {
      AppGlyph({ name: 'folder', glyphSize: 20, tint: this.themeColorAccent })
        .margin({ right: 8 })
      Text(row.isUngroupedHeader ? '未分组' : row.title)
        .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.uiState.dragTargetGroupId === row.groupId) {
        Text(Strings.get('cast_group_drop_here'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .margin({ right: 8 })
      }
      if (!row.isUngroupedHeader) {
        Toggle({ type: ToggleType.Switch, isOn: row.group !== undefined ? row.group.enabled : true })
          .selectedColor(this.themeColorAccent)
          .onChange((isOn: boolean) => {
            this.dispatch(bgmPoolIntentSetGroupEnabled(row.groupId, isOn));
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
        .accessibilityText(Strings.get('more'))
        .bindMenu([
          { value: Strings.get('cast_group_rename'), action: () => { this.dispatch(bgmPoolIntentAskRenameGroup(row.groupId)); } },
          { value: Strings.get('cast_subgroup_create'), action: () => { this.dispatch(bgmPoolIntentShowCreateGroup(row.groupId)); } },
          { value: Strings.get('cast_group_move'), action: () => { this.dispatch(bgmPoolIntentAskMoveGroup(row.groupId)); } },
          { value: '删除分组', action: () => { this.dispatch(bgmPoolIntentAskDeleteGroup(row.groupId)); } }
        ])
      }
      AppGlyph({
        name: this.uiState.collapsedGroups.has(row.groupId) ? 'profileExpandMore' : 'unfoldMore',
        glyphSize: 20,
        tint: this.themeColorOnSurfaceVariant
      })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .margin({ left: row.depth * 16, top: 6, bottom: 6 })
    .backgroundColor(this.uiState.dragTargetGroupId === row.groupId
      ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary)
    .borderRadius(14)
    .border({
      width: this.uiState.dragTargetGroupId === row.groupId ? 2 : 0,
      color: this.themeColorAccent
    })
    .onClick(() => { this.dispatch(bgmPoolIntentToggleGroup(row.groupId)); });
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
          if (this.uiState.searchQuery.trim().length > 0 && row.pool !== undefined
            && row.pool.groupName.length > 0) {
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
                this.dispatch(bgmPoolIntentSetPoolEnabled(pool.id, isOn));
              }
            })
          Stack() {
            AppGlyph({ name: 'edit', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
          }
          .width(36).height(36).borderRadius(18)
          .accessibilityText(Strings.get('edit'))
          .onClick(() => {
            const pool = row.pool;
            if (pool !== undefined) {
              this.dispatch(bgmPoolIntentShowEditDialog(pool));
            }
          })
          Stack() {
            AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
          }
          .width(36).height(36).borderRadius(18)
          .accessibilityText(Strings.get('delete'))
          .onClick(() => {
            const pool = row.pool;
            if (pool !== undefined) {
              this.dispatch(bgmPoolIntentAskDeletePool(pool));
            }
          })
        }
        AppGlyph({
          name: row.pool !== undefined && this.expandedPoolOf(row.pool.id) !== undefined
            ? 'unfoldMore' : 'profileExpandMore',
          glyphSize: 20,
          tint: this.themeColorOnSurfaceVariant
        })
      }
      .width('100%')
      .padding({ left: 12, right: 12 })
      .onClick(() => {
        const pool = row.pool;
        if (pool !== undefined) {
          this.dispatch(bgmPoolIntentTogglePoolExpand(pool.id));
        }
      })

      if (row.pool !== undefined && this.expandedPoolOf(row.pool.id) !== undefined) {
        Column() {
          Row() {
            Row() {
              SearchBar({
                query: this.memberQueryOf(row.pool.id),
                placeholder: Strings.get('cast_search_track_hint'),
                autoFocus: false,
                onQueryChange: (value: string) => {
                  const pool = row.pool;
                  if (pool !== undefined) {
                    this.dispatch(bgmPoolIntentUpdateMemberQuery(pool.id, value));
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
            .accessibilityText(Strings.get('cast_add_track_to_pool'))
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.dispatch(bgmPoolIntentShowMemberPicker(pool.id));
              }
            })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 4, bottom: 4 })

          if (this.visibleMembers(row.pool.id).length === 0) {
            Text(Strings.get('cast_bgm_pool_no_members'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%').textAlign(TextAlign.Center)
              .padding({ top: 8, bottom: 8 })
          }
          ForEach(this.visibleMembers(row.pool.id), (member: CastMemberUi) => {
            Row() {
              Checkbox()
                .select(member.checked)
                .selectedColor(this.themeColorAccent)
                .onChange((checked: boolean) => {
                  const pool = row.pool;
                  if (pool !== undefined) {
                    this.dispatch(bgmPoolIntentToggleMemberEnabled(pool.id, member.voiceId, checked));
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
                  name: this.playingId() === member.voiceId ? 'pause' : 'playArrow',
                  glyphSize: 20,
                  tint: this.themeColorAccent
                })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText(this.playingId() === member.voiceId ? Strings.get('cast_bgm_stop') : Strings.get('audio_play'))
              .onClick(() => { this.dispatch(bgmPoolIntentPlayToggle(member.voiceId)); })

              Stack() {
                AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText(Strings.get('cast_remove_from_bgm_pool'))
              .onClick(() => {
                const pool = row.pool;
                if (pool !== undefined) {
                  this.dispatch(bgmPoolIntentRemoveMember(pool.id, member.voiceId));
                }
              })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.dispatch(bgmPoolIntentToggleMemberEnabled(pool.id, member.voiceId, !member.checked));
              }
            })
          }, (member: CastMemberUi) => `${member.voiceId}-${member.checked}`)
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
      ForEach(this.uiState.rows, (row: PoolTreeRow) => {
        ListItem() {
          if (row.isGroup) {
            this.groupHeaderRow(row)
          } else {
            this.poolCard(row)
          }
        }
        // key 后缀带上行内展示字段：池改名、计数变化、开关状态变化时 key 才会变，
        // 否则 ArkUI 复用旧组件，界面停在改名前的名字上（配乐库同一处问题已修）。
      }, (row: PoolTreeRow) => `${row.key}-${row.title}-${row.pool?.name ?? ''}-${row.pool?.enabled ?? ''}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8, bottom: 96 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      const rows: PoolTreeRow[] = this.uiState.rows;
      const row = rows[itemIndex];
      if (row !== undefined && !row.isUngroupedHeader
        && this.uiState.searchQuery.trim().length === 0) {
        this.dragRowKey = row.key;
        return this.dragFollowPreview(row);
      }
      return undefined;
    })
    .onItemDragMove((_event: ItemDragInfo, _itemIndex: number, insertIndex: number) => {
      this.applyDragMove(insertIndex);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      this.dragRowKey = '';
      if (isSuccess) {
        this.applyDragMove(insertIndex);
        this.dispatch(bgmPoolIntentSaveSortOrder());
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
  trackRow(track: BgmTrackUi) {
    Row() {
      Column() {
        Text(track.name)
          .fontSize(LABEL_LARGE)
          .fontColor(track.missing ? this.themeColorTextTertiary : this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(track.subtitle)
          .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding({ top: 8, bottom: 8 })

      Toggle({ type: ToggleType.Switch, isOn: track.enabled })
        .selectedColor(this.themeColorAccent)
        .enabled(!track.missing)
        .onChange((isOn: boolean) => { this.dispatch(bgmPoolIntentSetTrackEnabled(track.id, isOn)); })

      Stack() {
        AppGlyph({
          name: this.playingId() === track.id ? 'pause' : 'playArrow',
          glyphSize: 20,
          tint: this.themeColorAccent
        })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText(this.playingId() === track.id ? Strings.get('cast_bgm_stop') : Strings.get('audio_play'))
      .onClick(() => { this.dispatch(bgmPoolIntentPlayToggle(track.id)); })

      Stack() {
        AppGlyph({
          name: 'tune',
          glyphSize: 20,
          tint: track.volume < 0.999 ? this.themeColorAccent : this.themeColorOnSurfaceVariant
        })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText(Strings.get('cast_bgm_track_volume'))
      .onClick(() => { this.dispatch(bgmPoolIntentAskTrackVolume(track.id)); })

      Stack() {
        AppGlyph({ name: 'edit', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText(Strings.get('cast_bgm_rename_track'))
      .onClick(() => { this.dispatch(bgmPoolIntentAskRenameTrack(track.id)); })

      Stack() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width(36).height(36).borderRadius(18)
      .accessibilityText(Strings.get('delete'))
      .onClick(() => { this.dispatch(bgmPoolIntentAskDeleteTrack(track.id)); })
    }
    .width('100%')
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .margin({ bottom: 4 })
  }

  @Builder
  trackLibrary() {
    if (this.uiState.tracks.length === 0) {
      Column() {
        AppGlyph({ name: 'cloudDownload', glyphSize: 48, tint: this.themeColorTextTertiary })
          .margin({ bottom: 12 })
        Text(Strings.get('cast_bgm_empty'))
          .fontSize(BODY_LARGE).fontColor(this.themeColorOnSurfaceVariant)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 16 })
        Text(Strings.get('cast_bgm_import'))
          .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          .borderRadius(20)
          .border({ width: 1.5, color: this.themeColorAccent })
          .onClick(() => { this.dispatch(bgmPoolIntentAskImport()); })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding({ left: 32, right: 32 })
    } else {
      List({ space: 0 }) {
        ListItem() {
          Text(Strings.get('cast_bgm_library_summary'))
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .padding({ left: 4, right: 4, top: 8, bottom: 8 })
        }
        ForEach(this.uiState.tracks, (track: BgmTrackUi) => {
          ListItem() {
            this.trackRow(track)
          }
          // key 必须覆盖行内全部展示字段：ArkUI 的 ForEach 在 key 不变时不重建子组件，
          // 只把 id 放进去会让改名、改体积文案（subtitle）这类变化不刷新界面。
        }, (track: BgmTrackUi) => `${track.id}-${track.name}-${track.subtitle}-${track.enabled}-${track.volume}-${track.missing}`)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 12, right: 12, top: 0, bottom: 96 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    }
  }

  /**
   * 编辑池弹层内容（上游 `PoolEditDialog` 的 `CastFieldStack` 两个字段）。
   *
   * 分组候选走**行内展开**而不是 `bindPopup`：弹层里再挂浮层在实机上不弹
   * （规则页同位置实测过），而上游 `CastFieldStack` 本来就是行内展开的候选列表。
   */
  @Builder
  editPoolDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.poolNameDraft,
        // 上游字段 label 是 cast_bgm_pool =「背景音乐池」
        placeholder: '背景音乐池',
        maxLines: 1,
        onValueChange: (value: string) => { this.poolNameDraft = value; }
      })
      Row() {
        Text('分组')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text(this.currentGroupLabel())
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
          .margin({ left: 4 })
          .rotate({ angle: this.groupMenuVisible ? 180 : 0 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)
      .onClick(() => { this.groupMenuVisible = !this.groupMenuVisible; })

      if (this.groupMenuVisible) {
        this.groupOptionList()
      }
      if (this.poolDialogErrorText().length > 0) {
        Text(this.poolDialogErrorText())
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  groupOptionList() {
    Scroll() {
      Column() {
        this.groupOptionRow(UNGROUPED_ID, '未分组', 0)
        ForEach(this.uiState.groups, (group: CastGroupRow) => {
          this.groupOptionRow(group.id, group.name, group.depth)
        }, (group: CastGroupRow) => group.id)
      }
      .width('100%')
    }
    .width('100%')
    .constraintSize({ maxHeight: 200 })
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(12)
    .border({ width: 1, color: this.themeColorOutlineVariant })
  }

  @Builder
  groupOptionRow(groupId: string, name: string, depth: number) {
    Text(this.indentLabel(name, depth))
      .fontSize(BODY_LARGE)
      .fontColor(this.poolGroupDraft === groupId ? this.themeColorAccent : this.themeColorTextPrimary)
      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .onClick(() => {
        this.poolGroupDraft = groupId;
        this.groupMenuVisible = false;
      })
  }

  @Builder
  groupDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.groupEditName,
        // 上游 GroupEditDialog 的 AppTextField label 是 cast_group =「分组」
        placeholder: '分组',
        maxLines: 1,
        onValueChange: (value: string) => { this.groupEditName = value; }
      })
      if (this.groupDialogErrorText().length > 0) {
        Text(this.groupDialogErrorText())
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  moveGroupContent() {
    Column() {
      Text(Strings.get('cast_group_root'))
        .fontSize(BODY_LARGE)
        .fontColor(this.currentMoveParentIsRoot() ? this.themeColorAccent : this.themeColorTextPrimary)
        .width('100%')
        .padding({ left: 8, right: 8, top: 10, bottom: 10 })
        .onClick(() => {
          const target: string = this.uiState.moveGroupTarget !== undefined
            ? this.uiState.moveGroupTarget : '';
          this.dispatch(bgmPoolIntentConfirmMoveGroup(target, UNGROUPED_ID));
        })
      ForEach(this.moveCandidates(), (group: CastGroupRow) => {
        Text(this.indentLabel(group.name, group.depth))
          .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => {
            const target: string = this.uiState.moveGroupTarget !== undefined
              ? this.uiState.moveGroupTarget : '';
            this.dispatch(bgmPoolIntentConfirmMoveGroup(target, group.id));
          })
      }, (group: CastGroupRow) => group.id)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  pickerContent() {
    Column() {
      SearchBar({
        query: this.uiState.pickerQuery,
        placeholder: Strings.get('cast_search_track_hint'),
        autoFocus: false,
        onQueryChange: (value: string) => { this.dispatch(bgmPoolIntentUpdatePickerQuery(value)); }
      })
      Column() {
        if (this.uiState.pickerCandidates.length === 0) {
          Text(Strings.get('cast_no_match'))
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%').textAlign(TextAlign.Center)
            .padding({ top: 8, bottom: 8 })
        }
        ForEach(this.uiState.pickerCandidates, (candidate: CastMemberUi) => {
          Row() {
            Checkbox()
              .select(candidate.checked)
              .selectedColor(this.themeColorAccent)
              .onChange((checked: boolean) => {
                this.dispatch(bgmPoolIntentTogglePickerSelection(candidate.voiceId, checked));
              })
            Text(candidate.displayName)
              .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
              .margin({ left: 4 })
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            this.dispatch(bgmPoolIntentTogglePickerSelection(candidate.voiceId, !candidate.checked));
          })
        }, (candidate: CastMemberUi) => `${candidate.voiceId}-${candidate.checked}`)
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
      Text(this.volumeTargetName())
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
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
      Text(Strings.get('cast_bgm_track_volume_hint'))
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
        placeholder: Strings.get('cast_bgm_track_name'),
        maxLines: 1,
        onValueChange: (value: string) => { this.trackRenameName = value; }
      })
      Text(Strings.get('cast_bgm_rename_hint'))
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
        title: Strings.get('cast_bgm_fade_in'),
        detail: Strings.get('cast_bgm_fade_in_summary'),
        value: this.uiState.fadeIn,
        showDivider: true,
        onChange: (value: boolean) => { this.dispatch(bgmPoolIntentSetFadeIn(value)); }
      })
      UiSwitch({
        title: Strings.get('cast_bgm_fade_out'),
        detail: Strings.get('cast_bgm_fade_out_summary'),
        value: this.uiState.fadeOut,
        showDivider: false,
        onChange: (value: boolean) => { this.dispatch(bgmPoolIntentSetFadeOut(value)); }
      })
    }
    .width('100%')
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: Strings.get('cast_bgm_io') }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('folderOpen', Strings.get('cast_bgm_import_package'), true)
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', Strings.get('cast_bgm_export_package'), false)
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
        this.dispatch(bgmPoolIntentAskImportPackage());
      } else {
        this.dispatch(bgmPoolIntentAskExportPackage());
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
          titles: ['背景音乐池', Strings.get('cast_bgm_library')],
          selectedIndex: this.uiState.selectedTab,
          onSelect: (index: number) => {
            this.dispatch(bgmPoolIntentSelectTab(index === 1 ? BgmPoolTab.Library : BgmPoolTab.Pools));
          }
        })

        if (this.uiState.selectedTab === BgmPoolTab.Pools) {
          if (this.uiState.searchActive) {
            SearchBar({
              query: this.uiState.searchQuery,
              placeholder: Strings.get('cast_search_bgm_pool_hint'),
              autoFocus: false,
              onQueryChange: (value: string) => { this.dispatch(bgmPoolIntentUpdateSearch(value)); }
            })
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          }

          if (this.uiState.searchQuery.trim().length === 0) {
            Text(Strings.get('cast_pool_sort_hint'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%')
              .padding({ left: 20, right: 20, top: 4, bottom: 4 })
          }

          this.poolList()

          if (this.uiState.dragSourceGroupId !== undefined) {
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
            icon: this.uiState.selectedTab === BgmPoolTab.Pools ? 'add' : 'cloudDownload',
            fabAccessibilityText: this.uiState.selectedTab === BgmPoolTab.Pools ? '新建背景音乐池' : '导入音频',
            onFabClick: () => {
              if (this.uiState.selectedTab === BgmPoolTab.Pools) {
                this.dispatch(bgmPoolIntentShowCreateDialog());
              } else {
                this.dispatch(bgmPoolIntentAskImport());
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
        title: this.uiState.editDialog !== undefined
          && this.uiState.editDialog.editingId !== undefined ? '编辑背景音乐池' : '新建背景音乐池',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          const dialog = this.uiState.editDialog;
          if (dialog !== undefined) {
            this.dispatch(bgmPoolIntentSavePool(dialog.editingId, this.poolNameDraft, this.poolGroupDraft));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissDialog()); },
        content: () => { this.editPoolDialogContent(); }
      })
        .visibility(this.uiState.editDialog !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: this.uiState.groupDialog !== undefined
          && this.uiState.groupDialog.editingId !== undefined ? '重命名分组' : '新建分组',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          const dialog = this.uiState.groupDialog;
          if (dialog !== undefined) {
            this.dispatch(bgmPoolIntentConfirmGroupDialog(dialog.editingId, dialog.parentId,
              this.groupEditName));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissGroupDialog()); },
        content: () => { this.groupDialogContent(); }
      })
        .visibility(this.uiState.groupDialog !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: `把「${this.groupNameOf(this.uiState.moveGroupTarget !== undefined
          ? this.uiState.moveGroupTarget : '')}」移动到`,
        confirmText: '取消',
        showDismiss: false,
        onConfirm: () => { this.dispatch(bgmPoolIntentDismissMoveGroup()); },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissMoveGroup()); },
        content: () => { this.moveGroupContent(); }
      })
        .visibility(this.uiState.moveGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_delete_bgm_pool'),
        // 上游 cast_delete_bgm_pool_confirm：「删除「%1$s」？其配乐成员关系会一并移除（音频文件本身保留在配乐库里）。」
        text: this.uiState.deleteTarget !== undefined
          ? `删除「${this.deletePoolTargetName()}」？其配乐成员关系会一并移除（音频文件本身保留在配乐库里）。` : '',
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target = this.uiState.deleteTarget;
          if (target !== undefined) {
            this.dispatch(bgmPoolIntentConfirmDeletePool(target.id));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissDelete()); }
      })
        .visibility(this.uiState.deleteTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除分组',
        // 上游 cast_delete_group_confirm：「删除分组「%1$s」？其子分组与池会整体上提一级。」
        text: `删除分组「${this.groupNameOf(this.uiState.deleteGroupTarget !== undefined
          ? this.uiState.deleteGroupTarget : '')}」？其子分组与池会整体上提一级。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target: string = this.uiState.deleteGroupTarget !== undefined
            ? this.uiState.deleteGroupTarget : '';
          this.dispatch(bgmPoolIntentConfirmDeleteGroup(target));
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissDeleteGroup()); }
      })
        .visibility(this.uiState.deleteGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_add_track_to_pool'),
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.dispatch(bgmPoolIntentSaveMemberPicker()); },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissMemberPicker()); },
        content: () => { this.pickerContent(); }
      })
        .visibility(this.uiState.pickerPoolId !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_bgm_delete'),
        text: this.uiState.trackDeleteTarget !== undefined
          ? `确定删除「${this.deleteTargetName()}」？应用内复制的音频文件会一并删除。` : '',
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target = this.uiState.trackDeleteTarget;
          if (target !== undefined) {
            this.dispatch(bgmPoolIntentConfirmDeleteTrack(target.id));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissTrackDelete()); }
      })
        .visibility(this.uiState.trackDeleteTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '音量',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          const target = this.uiState.trackVolumeTarget;
          if (target !== undefined) {
            this.dispatch(bgmPoolIntentSetTrackVolume(target.id, this.trackVolumeValue));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissTrackVolume()); },
        content: () => { this.trackVolumeContent(); }
      })
        .visibility(this.uiState.trackVolumeTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        // 上游 cast_bgm_rename_track =「改名」
        title: Strings.get('cast_bgm_rename_track'),
        confirmText: '确认',
        dismissText: '取消',
        confirmEnabled: this.renameConfirmEnabled(),
        onConfirm: () => {
          const target = this.uiState.trackRenameTarget;
          if (target !== undefined) {
            this.dispatch(bgmPoolIntentConfirmRenameTrack(target.id, this.trackRenameName));
          }
        },
        onDismiss: () => { this.dispatch(bgmPoolIntentDismissTrackRename()); },
        content: () => { this.trackRenameContent(); }
      })
        .visibility(this.uiState.trackRenameTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_bgm_fade'),
        // 上游 confirmText = ok =「确认」；改动即时落库，这颗只是收尾
        confirmText: '确认',
        showDismiss: false,
        onConfirm: () => { this.fadeDialogVisible = false; },
        onDismiss: () => { this.fadeDialogVisible = false; },
        content: () => { this.fadeContent(); }
      })
        .visibility(this.fadeDialogVisible ? Visibility.Visible : Visibility.None)

      if (this.ioSheetVisible) {
        // 遮罩层用 Stack 分两层：底层占满做「点空白关闭」，内容贴底。
        // 不能用 `Blank().layoutWeight(1)` 撑：内层 Column 没有确定高度时
        // layoutWeight 分配不到空间，内容会被顶到屏幕最上方（实测过）。
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%')
            .height('100%')
            .onClick(() => { this.ioSheetVisible = false; })
            .accessibilityLevel('no')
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
