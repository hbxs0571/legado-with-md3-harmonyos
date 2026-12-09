import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { DialogTextInput } from '../components/DialogInputs';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow, CastPoolRow } from '../reader/cast/CastPoolModels';
import { PoolTreeRow, UNGROUPED_ID } from '../reader/cast/CastPoolTree';
import { VoicePoolTransfer } from '../reader/cast/VoicePoolTransfer';
import { ReadAloudVoice } from '../model/ReadAloudVoice';
import { CastMemberUi, ExpandedPoolUi } from '../domain/contract/CastPoolViewContract';
import {
  CastImportSource, MultiRoleRuleEffect, MultiRoleRuleIntent, MultiRoleRuleUiState, TtsServerPreviewUi,
  emptyMultiRoleRuleUiState, multiRoleRuleIntentAskDeleteGroup, multiRoleRuleIntentAskDeletePool,
  multiRoleRuleIntentAskExportPools, multiRoleRuleIntentAskImportMultiTts,
  multiRoleRuleIntentAskImportPools, multiRoleRuleIntentAskImportTtsServer,
  multiRoleRuleIntentAskMoveGroup, multiRoleRuleIntentAskRenameGroup,
  multiRoleRuleIntentConfirmDeleteGroup, multiRoleRuleIntentConfirmDeletePool,
  multiRoleRuleIntentConfirmGroupDialog, multiRoleRuleIntentConfirmMoveGroup,
  multiRoleRuleIntentConfirmTtsServerImport, multiRoleRuleIntentDismissDelete,
  multiRoleRuleIntentDismissDeleteGroup, multiRoleRuleIntentDismissDialog,
  multiRoleRuleIntentDismissGroupDialog, multiRoleRuleIntentDismissMemberPicker,
  multiRoleRuleIntentDismissMoveGroup, multiRoleRuleIntentDismissTtsServerImport,
  multiRoleRuleIntentExportPoolsTo, multiRoleRuleIntentImportPoolsText,
  multiRoleRuleIntentMoveItem, multiRoleRuleIntentMultiTtsFileRead,
  multiRoleRuleIntentRemoveMember, multiRoleRuleIntentSaveMemberPicker,
  multiRoleRuleIntentSavePool, multiRoleRuleIntentSaveSortOrder,
  multiRoleRuleIntentSetGroupEnabled, multiRoleRuleIntentSetPoolEnabled,
  multiRoleRuleIntentSetSearch, multiRoleRuleIntentShowCreateDialog,
  multiRoleRuleIntentShowCreateGroup, multiRoleRuleIntentShowEditDialog,
  multiRoleRuleIntentShowMemberPicker, multiRoleRuleIntentToggleGroup,
  multiRoleRuleIntentToggleMemberEnabled, multiRoleRuleIntentTogglePickerSelection,
  multiRoleRuleIntentTogglePoolExpand, multiRoleRuleIntentTtsServerFileRead,
  multiRoleRuleIntentUpdateMemberQuery, multiRoleRuleIntentUpdatePickerQuery,
  multiRoleRuleIntentUpdateSearch, multiRoleRuleIntentUpdateTtsServerEngine
} from '../domain/contract/MultiRoleRuleContract';
import { MultiRoleRuleViewModel } from '../viewmodel/MultiRoleRuleViewModel';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/**
 * 角色声音池页（多角色规则 → 声音池），对齐上游
 * `ui/book/readaloud/cast/VoicePoolScreen.kt`（约 460 行）+ `CastPoolWidgets.kt`（1034 行）
 * + `CastPoolTree.kt`（146 行）。
 *
 * 页面结构与上游逐段对应：
 * ① 顶栏「角色声音池」+ 三颗动作（导入导出 / 搜索 / 新建分组）+ 右下 FAB（新建声音池）；
 * ② 搜索框（显隐）+ 排序提示（搜索态隐藏）；
 * ③ 拉平列表：未分组表头 → 未分组的池 → 各分组（DFS、缩进）→ 组内池；
 * ④ 拖动排序（ArkUI `List.editMode` + `onItemDragStart`/`onItemDrop`，松手才落库）；
 * ⑤ 拖动中的落点说明条（列表底部常驻，说明这一把松手会去哪儿）；
 * ⑥ 六个弹层 + 外部格式导入确认对话框 + 导入导出浮层。
 *
 * 页面只留纯界面态（弹层草稿、浮层开关、拖动跟随 key、试听文本），
 * 其余全部来自 `MultiRoleRuleViewModel`——与上游「Screen 收 state + 发 intent」同构，
 * 也与已提交的 `BgmPoolPage` 同一套写法。
 *
 * 与上游的容器差异：上游 `PoolTreeList` 用 `rememberReorderableLazyListState` 的
 * `longPressDraggableHandle`；ArkUI 的 `List.editMode(true)` 是同一类「长按拖起、拖到
 * 目标位置松手」的列表内拖拽，本地全仓的规则页排序（书源、书架、导航、背景音乐池）都走它。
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
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};
  /** 试听：上游 `VoiceAuditionIconButton` 的宿主回调（合成与播放都在外层，本页只发起）。 */
  onPreviewVoice: (voice: ReadAloudVoice, text: string) => void =
    (_voice: ReadAloudVoice, _text: string) => {};

  /** 容器发布的全量状态（池、分组、行、成员、弹层目标、拖动两端、导入预览）。 */
  @State uiState: MultiRoleRuleUiState = emptyMultiRoleRuleUiState();
  private model: MultiRoleRuleViewModel | undefined = undefined;

  // ===== 弹层草稿（上游在弹层组件里 `remember(current)`，属界面态） =====
  /** 编辑池的名称草稿。 */
  @State poolNameDraft: string = '';
  /** 编辑池选中的分组草稿。 */
  @State poolGroupDraft: string = UNGROUPED_ID;
  /** 分组候选是否展开（上游 `CastFieldStack` 的 `expanded`）。 */
  @State groupMenuVisible: boolean = false;
  /** 分组对话框的名称草稿。 */
  @State groupEditName: string = '';
  /** 外部格式导入的引擎包名草稿。 */
  @State ttsEngineDraft: string = '';

  // ===== 浮层（上游页面级 `remember`） =====
  @State ioSheetVisible: boolean = false;

  // ===== 拖动与列表 =====
  private dragRowKey: string = '';
  private listScroller: Scroller = new Scroller();
  // 弹层「刚打开」的边沿追踪：只在从关到开那一次重置草稿。
  private poolDialogKey: string = '';
  private groupDialogKey: string = '';
  private ttsDialogKey: string = '';
  /** 试听文本（上游 `VoiceAudition.defaultPreviewText`：偏好非空就用偏好）。 */
  private previewTextValue: string = '';

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: MultiRoleRuleViewModel = new MultiRoleRuleViewModel();
    this.model = model;
    model.bindStateSink((state: MultiRoleRuleUiState): void => { this.applyState(state); });
    model.bindEffectSink((effect: MultiRoleRuleEffect): void => { this.handleEffect(effect); });
    model.initialize(context);
    this.loadPreviewText();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: MultiRoleRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 试听文本取偏好里的 `voicePreviewText`（上游 `VoiceAudition.defaultPreviewText`）。
   *
   * 空串不在这里兜底：外层 `previewCloudTtsVoice` 自己会把空串换成
   * `cloud_tts_voice_preview_text` 的默认句，兜底只留一处。
   */
  private async loadPreviewText(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await appContainer().readAloudSettings.load(context);
    this.previewTextValue = appContainer().readAloudSettings.currentSettings().voicePreviewText;
  }

  /** 容器每发布一次状态都走这里：顺便处理「弹层刚打开时重置草稿」的边沿。 */
  private applyState(state: MultiRoleRuleUiState): void {
    const poolKey: string = VoicePoolPage.poolDialogKeyOf(state);
    const groupKey: string = VoicePoolPage.groupDialogKeyOf(state);
    const ttsKey: string = VoicePoolPage.ttsDialogKeyOf(state);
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
    if (state.ttsServerPreview !== undefined && ttsKey !== this.ttsDialogKey) {
      this.ttsEngineDraft = state.ttsServerEngine;
    }
    this.ttsDialogKey = ttsKey;
  }

  private static poolDialogKeyOf(state: MultiRoleRuleUiState): string {
    const dialog = state.editDialog;
    if (dialog === undefined) {
      return '';
    }
    return dialog.editingId === undefined ? 'new' : `edit:${dialog.editingId}`;
  }

  private static groupDialogKeyOf(state: MultiRoleRuleUiState): string {
    const dialog = state.groupDialog;
    if (dialog === undefined) {
      return '';
    }
    const editing: string = dialog.editingId === undefined ? 'new' : `edit:${dialog.editingId}`;
    return `${editing}@${dialog.parentId}`;
  }

  private static ttsDialogKeyOf(state: MultiRoleRuleUiState): string {
    const preview = state.ttsServerPreview;
    if (preview === undefined) {
      return '';
    }
    return `${preview.source}-${preview.voiceCount}`;
  }

  /** 容器发来的副作用：系统选择器与写文件都由页面落地（上游 `LaunchedEffect(effects)`）。 */
  private handleEffect(effect: MultiRoleRuleEffect): void {
    switch (effect.kind) {
      case 'ShowToast':
        this.onToast(effect.message);
        break;
      case 'OpenTtsServerPicker':
        this.pickTtsServerFile();
        break;
      case 'OpenMultiTtsPicker':
        this.pickMultiTtsFile();
        break;
      case 'OpenPoolsPicker':
        this.pickPoolsFile();
        break;
      case 'SavePoolsTo':
        // 建议文件名由 `VoicePoolTransfer.VOICE_TRANSFER_FILE_NAME` 提供，与 effect.fileName 同源。
        this.savePoolsTo();
        break;
      default:
        break;
    }
  }

  // ===== 选择器与读写（页面选路径、读文本，容器解析与落库） =====

  private async pickTtsServerFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await VoicePoolTransfer.pickJsonPath(context);
    if (path === undefined) {
      return;
    }
    const text: string = await VoicePoolTransfer.readTextFromUri(context, path);
    this.dispatch(multiRoleRuleIntentTtsServerFileRead(text));
  }

  private async pickMultiTtsFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await VoicePoolTransfer.pickMultiTtsPath(context);
    if (path === undefined) {
      return;
    }
    const text: string = await VoicePoolTransfer.readMultiTtsYaml(context, path);
    this.dispatch(multiRoleRuleIntentMultiTtsFileRead(text));
  }

  private async pickPoolsFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await VoicePoolTransfer.pickJsonPath(context);
    if (path === undefined) {
      return;
    }
    const text: string = await VoicePoolTransfer.readTextFromUri(context, path);
    this.dispatch(multiRoleRuleIntentImportPoolsText(text));
  }

  private async savePoolsTo(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const path: string | undefined = await VoicePoolTransfer.pickExportPath(context);
    if (path === undefined) {
      return;
    }
    this.dispatch(multiRoleRuleIntentExportPoolsTo(path));
  }

  // ===== 试听 =====

  /**
   * 上游 `VoiceAuditionIconButton`：按 voiceId 现取音色再交给宿主合成播放。
   *
   * 取不到音色说明这条成员已经指向了不存在的音色（导入的占位音色被删过），
   * 照上游 `cast_audition_failed` 提示，不发合成。
   */
  private async previewMember(voiceId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    // 经仓储取音色（对齐上游 `ReadAloudVoiceRepository.kt:36` 的 `getVoice(id)`）；
    // 页面不许直连 DAO，见 scripts/arch-check.py 第 6 项。
    const voice: ReadAloudVoice | undefined =
      await appContainer().readAloudVoice.getVoice(context, voiceId);
    if (voice === undefined) {
      // 照上游 strings.xml 的 cast_audition_failed
      this.onToast(Strings.get('cast_audition_failed'));
      return;
    }
    this.onPreviewVoice(voice, this.previewTextValue);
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
    // 照上游 strings.xml 的 cast_group_none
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

  private deletePoolTargetName(): string {
    const target: CastPoolRow | undefined = this.uiState.deleteTarget;
    return target === undefined ? '' : target.name;
  }

  private moveGroupName(): string {
    return this.groupNameOf(this.uiState.moveGroupTarget !== undefined
      ? this.uiState.moveGroupTarget : '');
  }

  private deleteGroupName(): string {
    return this.groupNameOf(this.uiState.deleteGroupTarget !== undefined
      ? this.uiState.deleteGroupTarget : '');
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

  /**
   * 拖动过程中的一次挪动：按被拖行的当前下标发绝对下标（上游 `MoveItem(from, to)`）。
   *
   * 容器那边越界是直接丢弃、不夹紧（与上游一致），所以页面这层必须先把
   * `insertIndex` 夹到 `[0, rows.length-1]`——ArkUI 在拖到列表末尾时给的就是 `rows.length`。
   */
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
    this.dispatch(multiRoleRuleIntentMoveItem(from, to));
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

  /** 上游三颗动作：导入导出 / 搜索 / 新建分组。 */
  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('cast_pool_io'))
      .onClick(() => { this.ioSheetVisible = true; });

      Stack() {
        AppGlyph({
          name: this.uiState.searchActive ? 'searchPrecisionOn' : 'search',
          glyphSize: 22,
          tint: this.themeColorTextPrimary
        })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('search'))
      .onClick(() => { this.dispatch(multiRoleRuleIntentSetSearch(!this.uiState.searchActive)); });

      Stack() {
        AppGlyph({ name: 'folder', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('group_add'))
      .onClick(() => { this.dispatch(multiRoleRuleIntentShowCreateGroup(UNGROUPED_ID)); });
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
            this.dispatch(multiRoleRuleIntentSetGroupEnabled(row.groupId, isOn));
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
          { value: Strings.get('cast_group_rename'), action: () => { this.dispatch(multiRoleRuleIntentAskRenameGroup(row.groupId)); } },
          { value: Strings.get('cast_subgroup_create'), action: () => { this.dispatch(multiRoleRuleIntentShowCreateGroup(row.groupId)); } },
          { value: Strings.get('cast_group_move'), action: () => { this.dispatch(multiRoleRuleIntentAskMoveGroup(row.groupId)); } },
          { value: '删除分组', action: () => { this.dispatch(multiRoleRuleIntentAskDeleteGroup(row.groupId)); } }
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
    .onClick(() => { this.dispatch(multiRoleRuleIntentToggleGroup(row.groupId)); });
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
                this.dispatch(multiRoleRuleIntentSetPoolEnabled(pool.id, isOn));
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
              this.dispatch(multiRoleRuleIntentShowEditDialog(pool));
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
              this.dispatch(multiRoleRuleIntentAskDeletePool(pool));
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
          this.dispatch(multiRoleRuleIntentTogglePoolExpand(pool.id));
        }
      })

      if (row.pool !== undefined && this.expandedPoolOf(row.pool.id) !== undefined) {
        Column() {
          Row() {
            Row() {
              SearchBar({
                query: this.memberQueryOf(row.pool.id),
                placeholder: Strings.get('cast_search_voice_hint'),
                autoFocus: false,
                onQueryChange: (value: string) => {
                  const pool = row.pool;
                  if (pool !== undefined) {
                    this.dispatch(multiRoleRuleIntentUpdateMemberQuery(pool.id, value));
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
            .accessibilityText(Strings.get('cast_add_voice_to_pool'))
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.dispatch(multiRoleRuleIntentShowMemberPicker(pool.id));
              }
            })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 4, bottom: 4 })

          if (this.visibleMembers(row.pool.id).length === 0) {
            Text(Strings.get('cast_pool_no_members'))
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
                    this.dispatch(multiRoleRuleIntentToggleMemberEnabled(pool.id, member.voiceId, checked));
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

              // 上游 `memberTrailing`：音色成员行尾是试听按钮。
              Stack() {
                AppGlyph({ name: 'playArrow', glyphSize: 20, tint: this.themeColorAccent })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText(Strings.get('cloud_tts_preview'))
              .onClick(() => { this.previewMember(member.voiceId); })

              Stack() {
                AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
              }
              .width(36).height(36).borderRadius(18)
              .accessibilityText(Strings.get('cast_remove_from_pool'))
              .onClick(() => {
                const pool = row.pool;
                if (pool !== undefined) {
                  this.dispatch(multiRoleRuleIntentRemoveMember(pool.id, member.voiceId));
                }
              })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .onClick(() => {
              const pool = row.pool;
              if (pool !== undefined) {
                this.dispatch(multiRoleRuleIntentToggleMemberEnabled(pool.id, member.voiceId, !member.checked));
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
        // 否则 ArkUI 复用旧组件，界面停在改名前的名字和计数上（背景音乐池同一处问题已修）。
      }, (row: PoolTreeRow) =>
      `${row.key}-${row.title}-${row.pool?.name ?? ''}-${row.pool?.enabled ?? ''}` +
      `-${row.pool?.enabledCount ?? 0}-${row.pool?.total ?? 0}`)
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
      // 未分组表头不可拖动（它只是落点占位）；搜索态列表是拉平命中结果，拖动会打乱归属。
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
        this.dispatch(multiRoleRuleIntentSaveSortOrder());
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

  /**
   * 编辑池弹层（上游 `PoolEditDialog`）：池名 + 分组下拉 + 错误行。
   *
   * 分组候选走**行内展开**而不是 `bindPopup`：弹层里再挂浮层在实机上不弹
   * （规则页同位置实测过），而上游 `CastFieldStack` 本来就是行内展开的候选列表。
   */
  @Builder
  editPoolDialogContent() {
    Column({ space: 12 }) {
      DialogTextInput({
        initialText: this.poolNameDraft,
        // 上游字段 label 是 cast_voice_pool =「角色声音池」
        placeholder: '角色声音池',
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
          this.dispatch(multiRoleRuleIntentConfirmMoveGroup(target, UNGROUPED_ID));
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
            this.dispatch(multiRoleRuleIntentConfirmMoveGroup(target, group.id));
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
        placeholder: Strings.get('cast_search_voice_hint'),
        autoFocus: false,
        onQueryChange: (value: string) => { this.dispatch(multiRoleRuleIntentUpdatePickerQuery(value)); }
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
                this.dispatch(multiRoleRuleIntentTogglePickerSelection(candidate.voiceId, checked));
              })
            Column() {
              Text(candidate.displayName)
                .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              if (candidate.engineName.length > 0) {
                Text(candidate.engineName)
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 4 })
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            this.dispatch(multiRoleRuleIntentTogglePickerSelection(candidate.voiceId, !candidate.checked));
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

  /**
   * 外部格式导入确认（上游 `TtsServerImportDialog`）：
   * 数量摘要 → 池名列表 → 引擎包名输入 + 说明。
   *
   * 上游在 `engineChoices.isNotEmpty()` 时还会画一个「从已装引擎里选」的下拉；
   * 本地拿不到系统 TTS 引擎枚举（鸿蒙没有对应能力，见 ViewModel 里 `installed = []` 的注释），
   * 这个候选恒为空，所以按上游同一条件不画——不是删控件。
   */
  @Builder
  ttsServerImportContent() {
    Column({ space: 10 }) {
      Text(this.ttsImportCountsText())
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%')
      Text(this.ttsImportPoolNamesText())
        .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
      Text(Strings.get('cast_import_tts_server_engine'))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%')
      DialogTextInput({
        initialText: this.ttsEngineDraft,
        placeholder: Strings.get('cast_import_tts_server_engine'),
        maxLines: 1,
        onValueChange: (value: string) => {
          this.ttsEngineDraft = value;
          this.dispatch(multiRoleRuleIntentUpdateTtsServerEngine(value));
        }
      })
      Text(this.ttsImportEngineHint())
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private ttsPreviewOf(): TtsServerPreviewUi | undefined {
    return this.uiState.ttsServerPreview;
  }

  private ttsImportCountsText(): string {
    const preview = this.ttsPreviewOf();
    if (preview === undefined) {
      return '';
    }
    // 照上游 strings.xml 的 cast_import_tts_server_counts
    return `角色音色 ${preview.voiceCount} 个 · 排除音效 ${preview.skippedEffects} 个 · 跳过已停用 ${preview.skippedDisabled} 个`;
  }

  private ttsImportPoolNamesText(): string {
    const preview = this.ttsPreviewOf();
    if (preview === undefined) {
      return '';
    }
    // 上游 cast_list_separator =「、」
    return preview.poolNames.join('、');
  }

  private ttsImportEngineHint(): string {
    const preview = this.ttsPreviewOf();
    if (preview !== undefined && preview.source === CastImportSource.MultiTts) {
      // 照上游 strings.xml 的 cast_import_multitts_engine_hint
      return '音色按 multitts 角色表里的 value（它自己的音色键，如 xfpeiyin_wangdaye_1）去匹配；'
        + '没装这个引擎，导进来的音色不会发声，只能在列表里当占位。';
    }
    // 照上游 strings.xml 的 cast_import_tts_server_engine_hint
    return Strings.get('cast_import_tts_server_engine_hint');
  }

  private ttsImportTitle(): string {
    const preview = this.ttsPreviewOf();
    if (preview !== undefined && preview.source === CastImportSource.MultiTts) {
      return Strings.get('cast_import_multitts');
    }
    return Strings.get('cast_import_tts_server');
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: Strings.get('cast_pool_io') }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', Strings.get('cast_import_tts_server'), 'ttsServer')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileDownload', Strings.get('cast_import_multitts'), 'multiTts')
        }
        ThemeGroupItem({}) {
          this.ioRow('folder', Strings.get('cast_import_pools'), 'pools')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', Strings.get('cast_export_pools'), 'export')
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string, action: string) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => {
      // 上游 `send()` 先关浮层再发 intent，避免选择器回来时浮层还挂着。
      this.ioSheetVisible = false;
      if (action === 'ttsServer') {
        this.dispatch(multiRoleRuleIntentAskImportTtsServer());
      } else if (action === 'multiTts') {
        this.dispatch(multiRoleRuleIntentAskImportMultiTts());
      } else if (action === 'pools') {
        this.dispatch(multiRoleRuleIntentAskImportPools());
      } else {
        this.dispatch(multiRoleRuleIntentAskExportPools());
      }
    })
  }

  build() {
    // 单根：页面主体 + 七个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '角色声音池',
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        if (this.uiState.searchActive) {
          SearchBar({
            query: this.uiState.searchQuery,
            placeholder: Strings.get('cast_search_pool_hint'),
            autoFocus: false,
            onQueryChange: (value: string) => { this.dispatch(multiRoleRuleIntentUpdateSearch(value)); }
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

        Stack({ alignContent: Alignment.BottomEnd }) {
          AppFab({
            icon: 'add',
            fabAccessibilityText: Strings.get('cast_create_pool'),
            onFabClick: () => { this.dispatch(multiRoleRuleIntentShowCreateDialog()); }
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
          && this.uiState.editDialog.editingId !== undefined ? '编辑声音池' : '新建声音池',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          const dialog = this.uiState.editDialog;
          if (dialog !== undefined) {
            this.dispatch(multiRoleRuleIntentSavePool(dialog.editingId, this.poolNameDraft,
              this.poolGroupDraft));
          }
        },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissDialog()); },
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
            this.dispatch(multiRoleRuleIntentConfirmGroupDialog(dialog.editingId, dialog.parentId,
              this.groupEditName));
          }
        },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissGroupDialog()); },
        content: () => { this.groupDialogContent(); }
      })
        .visibility(this.uiState.groupDialog !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: `把「${this.moveGroupName()}」移动到`,
        confirmText: '取消',
        showDismiss: false,
        onConfirm: () => { this.dispatch(multiRoleRuleIntentDismissMoveGroup()); },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissMoveGroup()); },
        content: () => { this.moveGroupContent(); }
      })
        .visibility(this.uiState.moveGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_delete_pool'),
        // 上游 cast_delete_pool_confirm
        text: this.uiState.deleteTarget !== undefined
          ? `删除「${this.deletePoolTargetName()}」？其音色成员关系将一并移除（音色本身保留）。` : '',
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target = this.uiState.deleteTarget;
          if (target !== undefined) {
            this.dispatch(multiRoleRuleIntentConfirmDeletePool(target.id));
          }
        },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissDelete()); }
      })
        .visibility(this.uiState.deleteTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除分组',
        // 上游 cast_delete_group_confirm
        text: `删除分组「${this.deleteGroupName()}」？其子分组与池会整体上提一级。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target: string = this.uiState.deleteGroupTarget !== undefined
            ? this.uiState.deleteGroupTarget : '';
          this.dispatch(multiRoleRuleIntentConfirmDeleteGroup(target));
        },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissDeleteGroup()); }
      })
        .visibility(this.uiState.deleteGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('cast_add_voice_to_pool'),
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.dispatch(multiRoleRuleIntentSaveMemberPicker()); },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissMemberPicker()); },
        content: () => { this.pickerContent(); }
      })
        .visibility(this.uiState.pickerPoolId !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: this.ttsImportTitle(),
        confirmText: '导入',
        dismissText: '取消',
        onConfirm: () => { this.dispatch(multiRoleRuleIntentConfirmTtsServerImport()); },
        onDismiss: () => { this.dispatch(multiRoleRuleIntentDismissTtsServerImport()); },
        content: () => { this.ttsServerImportContent(); }
      })
        .visibility(this.uiState.ttsServerPreview !== undefined ? Visibility.Visible : Visibility.None)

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
