/**
 * 正则角色管理页，对应上游
 * `ui/book/readaloud/cast/RegexCastRuleScreen.kt`（534 行）+ `RegexCastRuleViewModel.kt`（403 行）。
 *
 * 与角色声音池页（`VoicePoolPage.ets`）的差别只有三处，其余结构逐块对齐：
 * - `CastPoolWording.hasMembers = false`：规则没有成员，所以行上不画展开三角、不画计数，
 *   整行点开就是编辑弹层（`RegexCastWording.hasMembers = false`）。
 * - 顶栏四颗动作而不是三颗：导入 / 导出 / 新建分组 / 新建规则
 *   （上游 `:ImportExport` 拆成 `Download` 与 `Upload` 两颗）。
 * - 编辑弹层九个字段 + 两个开关，且「音色/变声器」只在角色池时出现
 *   （切到背景音乐池时上游把 `poolId` 与 `voiceEffect` 一起清掉，这里同样清）。
 *
 * 拖动排序与上游一致：松手才落库（`SaveSortOrder` 只重算被拖那一行父级），搜索态禁用拖动。
 *
 * 本页只留纯界面态：下拉展开、编辑草稿、拖动跟随、列表 scroller、导入导出浮层。
 * 规则 / 分组 / 候选 / 拖动落点等业务状态全部来自 `RegexCastRuleViewModel`，
 * 用户动作一律折算成 `RegexCastRuleIntent` 发过去（上游 UDF 同构）。
 */
import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppFab } from '../components/booksource/AppFab';
import { SearchBar } from '../components/booksource/SearchBar';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { UiSwitch } from '../components/settings/UiSwitch';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import {
  BODY_LARGE, BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED,
  LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { CastGroupRow } from '../reader/cast/CastPoolModels';
import { PoolTreeRow, UNGROUPED_ID, isGroupDescendant } from '../reader/cast/CastPoolTree';
import { pickRegexCastSaveUri, pickRegexCastUri } from '../reader/cast/RegexCastTransfer';
import {
  REGEX_CAST_POOL_BGM, REGEX_CAST_POOL_ROLE, RegexCastRule, copyRegexCastRule, regexCastRule
} from '../data/repository/RegexCastRepository';
import { CastOption } from '../domain/contract/CastPoolViewContract';
import {
  RegexCastRuleEffect, RegexCastRuleIntent, RegexCastRuleUiState, emptyRegexCastRuleUiState,
  regexCastRuleIntentConfirmDeleteGroup, regexCastRuleIntentConfirmGroup,
  regexCastRuleIntentConfirmMoveGroup, regexCastRuleIntentCreateGroup,
  regexCastRuleIntentDelete, regexCastRuleIntentDeleteGroup, regexCastRuleIntentDismissDelete,
  regexCastRuleIntentDismissDeleteGroup, regexCastRuleIntentDismissEdit,
  regexCastRuleIntentDismissGroupDialog, regexCastRuleIntentDismissMoveGroup,
  regexCastRuleIntentExportTo, regexCastRuleIntentGroupEnabled, regexCastRuleIntentImportFrom,
  regexCastRuleIntentMoveGroup, regexCastRuleIntentMoveItem, regexCastRuleIntentPickPool,
  regexCastRuleIntentQuery, regexCastRuleIntentRefresh, regexCastRuleIntentRenameGroup,
  regexCastRuleIntentRuleEnabled, regexCastRuleIntentSave, regexCastRuleIntentSaveSortOrder,
  regexCastRuleIntentShowCreate, regexCastRuleIntentShowDelete, regexCastRuleIntentShowEdit,
  regexCastRuleIntentToggleGroup, regexCastRuleIntentToggleSearch
} from '../domain/contract/RegexCastRuleContract';
import { RegexCastRuleViewModel } from '../viewmodel/RegexCastRuleViewModel';
import { Strings } from '../lib/Strings';

/** 池子类别两项（上游 `regex_cast_pool_kind` 下拉，Screen 里硬编码，不走 state）。 */
const POOL_KIND_ROLE: string = REGEX_CAST_POOL_ROLE;
const POOL_KIND_BGM: string = REGEX_CAST_POOL_BGM;

@Component
export struct RegexCastRulePage {
  /** 返回上一页（上游 `onBackClick`）。 */
  onBack: () => void = () => {};
  /** 页面级提示（上游 `RegexCastRuleEffect.ShowToast`）。 */
  onToast: (message: string) => void = () => {};

  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 容器发布的全量状态（规则行、分组、四个候选、五个弹层目标、拖动两端）。 */
  @State uiState: RegexCastRuleUiState = emptyRegexCastRuleUiState();
  private model: RegexCastRuleViewModel | undefined = undefined;

  // ===== 编辑弹层的草稿（上游 `draft by remember(current)`，属界面态） =====
  @State draft: RegexCastRule = regexCastRule();
  @State poolMenuVisible: boolean = false;
  @State itemMenuVisible: boolean = false;
  @State kindMenuVisible: boolean = false;
  @State effectMenuVisible: boolean = false;
  @State groupMenuVisible: boolean = false;
  /** 分组对话框的输入框草稿（上游在弹层里 `remember`，容器只存 editingId/parentId/错误）。 */
  @State groupEditName: string = '';

  // ===== 拖动与浮层 =====
  private dragRowKey: string = '';
  private editWasOpen: boolean = false;
  private groupDialogKey: string = '';
  private listScroller: Scroller = new Scroller();
  @State ioSheetVisible: boolean = false;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: RegexCastRuleViewModel = new RegexCastRuleViewModel();
    this.model = model;
    model.bindStateSink((state: RegexCastRuleUiState): void => { this.applyState(state); });
    model.bindEffectSink((effect: RegexCastRuleEffect): void => { this.handleEffect(effect); });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: RegexCastRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 容器每发布一次状态都走这里：顺便处理「弹层刚打开时重置草稿」的边沿。 */
  private applyState(state: RegexCastRuleUiState): void {
    const editWasOpen: boolean = this.editWasOpen;
    const groupKey: string = RegexCastRulePage.groupDialogKeyOf(state);
    this.uiState = state;
    this.editWasOpen = state.editTarget !== undefined;
    if (state.editTarget !== undefined && !editWasOpen) {
      // 上游 `remember(current) { mutableStateOf(target) }`：每次打开都从 holder 里的规则重来
      this.draft = copyRegexCastRule(state.editTarget.rule);
      this.closeAllMenus();
    }
    if (state.groupDialog !== undefined && groupKey !== this.groupDialogKey) {
      this.groupEditName = state.groupDialog.name;
    }
    this.groupDialogKey = groupKey;
  }

  private static groupDialogKeyOf(state: RegexCastRuleUiState): string {
    const dialog = state.groupDialog;
    if (dialog === undefined) {
      return '';
    }
    const editing: string = dialog.editingId === undefined ? 'new' : `edit:${dialog.editingId}`;
    return `${editing}@${dialog.parentId}`;
  }

  private handleEffect(effect: RegexCastRuleEffect): void {
    switch (effect.kind) {
      case 'ShowToast':
        this.onToast(effect.message);
        break;
      default:
        break;
    }
  }

  private closeAllMenus(): void {
    this.poolMenuVisible = false;
    this.itemMenuVisible = false;
    this.kindMenuVisible = false;
    this.effectMenuVisible = false;
    this.groupMenuVisible = false;
  }

  // ===== 顶栏与搜索 =====

  private onSearchQuery(value: string): void {
    this.dispatch(regexCastRuleIntentQuery(value));
  }

  // ===== 编辑弹层的草稿改写（只动本地草稿，落库走 Save） =====

  private patchDraft(change: (draft: RegexCastRule) => void): void {
    const next: RegexCastRule = copyRegexCastRule(this.draft);
    change(next);
    this.draft = next;
  }

  /**
   * 换池子类别（上游 `kindSpec.onSelected`）。
   *
   * 换成配乐就没有「念」这件事了：`poolId` 与 `voiceEffect` 一起清掉，免得留一个界面上
   * 看不见、却还会影响朗读的旧值。**`itemId` 不动**（上游同口径：随后 `PickPool` 重新
   * 装载候选，把这一栏换成新池的条目）。
   */
  private pickKind(kind: string): void {
    this.kindMenuVisible = false;
    if (this.draft.poolKind === kind) {
      return;
    }
    this.patchDraft((draft: RegexCastRule): void => {
      draft.poolKind = kind;
      draft.poolId = '';
      draft.voiceEffect = '';
    });
    this.dispatch(regexCastRuleIntentPickPool(kind, '', ''));
  }

  private pickPool(poolId: string): void {
    this.poolMenuVisible = false;
    this.patchDraft((draft: RegexCastRule): void => {
      draft.poolId = poolId;
    });
    this.dispatch(regexCastRuleIntentPickPool(this.draft.poolKind, poolId, this.draft.itemId));
  }

  private pickItem(itemId: string): void {
    this.itemMenuVisible = false;
    this.patchDraft((draft: RegexCastRule): void => {
      draft.itemId = itemId;
    });
  }

  private pickEffect(effect: string): void {
    this.effectMenuVisible = false;
    this.patchDraft((draft: RegexCastRule): void => {
      draft.voiceEffect = effect;
    });
  }

  private pickGroup(groupId: string): void {
    this.groupMenuVisible = false;
    this.patchDraft((draft: RegexCastRule): void => {
      draft.groupId = groupId;
    });
  }

  /** 保存草稿（上游保存钮 `enabled = pattern 非空 && itemId 非空`，校验在钮上不在方法里）。 */
  private saveDraft(): void {
    this.dispatch(regexCastRuleIntentSave(copyRegexCastRule(this.draft)));
  }

  // ===== 从状态里读出来的显示值 =====

  private labelOf(options: CastOption[], key: string): string {
    for (let index = 0; index < options.length; index++) {
      const option = options[index];
      if (option !== undefined && option.key === key) {
        return option.label;
      }
    }
    return '';
  }

  private currentPoolLabel(): string {
    return this.labelOf(this.uiState.poolOptions, this.draft.poolId);
  }

  private currentItemLabel(): string {
    return this.labelOf(this.uiState.itemOptions, this.draft.itemId);
  }

  private currentEffectLabel(): string {
    return this.draft.voiceEffect.length > 0 ? this.draft.voiceEffect : Strings.get('regex_cast_effect_none');
  }

  private currentKindLabel(): string {
    return this.draft.poolKind === POOL_KIND_BGM ? '背景音乐池' : '角色声音池';
  }

  private currentGroupLabel(): string {
    return this.labelOf(this.uiState.groupOptions, this.draft.groupId);
  }

  private groupNameOf(groupId: string): string {
    const groups: CastGroupRow[] = this.uiState.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === groupId) {
        return group.name;
      }
    }
    return '';
  }

  /** 移动分组候选：剔掉自己与自己的子孙（上游同口径）。 */
  private moveCandidates(): CastGroupRow[] {
    const targetId: string = this.uiState.moveGroupTarget !== undefined ? this.uiState.moveGroupTarget : '';
    const groups: CastGroupRow[] = this.uiState.groups;
    const parentOf: Map<string, string> = new Map<string, string>();
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        parentOf.set(group.id, group.parentId);
      }
    }
    const result: CastGroupRow[] = [];
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined || group.id === targetId) {
        continue;
      }
      if (isGroupDescendant(group.id, targetId, parentOf)) {
        continue;
      }
      result.push(group);
    }
    return result;
  }

  private indentName(group: CastGroupRow): string {
    let indent = '';
    for (let depth = 0; depth < group.depth; depth++) {
      indent += '　';
    }
    return `${indent}${group.name}`;
  }

  /** 分组头计数：直属子项里开着的 / 总数（子组里的规则算子组自己的，不冒泡）。 */
  private childCount(groupId: string, withSubgroups: boolean): string {
    let on = 0;
    let total = 0;
    const pools = this.uiState.pools;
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
      const groups = this.uiState.groups;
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

  private moveGroupIsRoot(): boolean {
    const targetId: string = this.uiState.moveGroupTarget !== undefined ? this.uiState.moveGroupTarget : '';
    const groups: CastGroupRow[] = this.uiState.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === targetId) {
        return group.parentId.length === 0;
      }
    }
    return false;
  }

  private groupDialogErrorText(): string {
    const dialog = this.uiState.groupDialog;
    if (dialog === undefined || dialog.errorResKey === undefined) {
      return '';
    }
    if (dialog.errorResKey === 'regex_cast_group_duplicate') {
      return Strings.get('regex_cast_group_duplicate');
    }
    if (dialog.errorResKey === 'regex_cast_group_bad_name') {
      return Strings.get('regex_cast_group_bad_name');
    }
    return '';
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
    this.dispatch(regexCastRuleIntentMoveItem(from, to));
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
    const source: string = this.groupNameOf(sourceId).length > 0 ? this.groupNameOf(sourceId) : '未分组';
    // 落点 undefined = 非法（拖进自己或自己的子树）
    if (targetId === undefined) {
      return '松手无效：分组不能放进自己或自己的子分组';
    }
    if (targetId === sourceId) {
      if (targetId.length === 0) {
        return Strings.get('cast_pool_drag_stay_root');
      }
      return `松手：留在「${source}」内，只调整顺序`;
    }
    if (targetId.length === 0) {
      return `松手：拖出「${source}」，归入未分组 / 根层`;
    }
    const target: string = this.groupNameOf(targetId).length > 0 ? this.groupNameOf(targetId) : '未分组';
    if (sourceId.length === 0) {
      return `松手：放入「${target}」`;
    }
    return `松手：从「${source}」移到「${target}」`;
  }

  // ===== 导入导出（页面只负责选文件，读写与计数在容器里） =====

  private async importRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.ioSheetVisible = false;
    const uri: string | undefined = await pickRegexCastUri(context);
    if (uri === undefined) {
      return;
    }
    this.dispatch(regexCastRuleIntentImportFrom(uri));
  }

  private async exportRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.ioSheetVisible = false;
    const uri: string | undefined = await pickRegexCastSaveUri(context);
    if (uri === undefined) {
      return;
    }
    this.dispatch(regexCastRuleIntentExportTo(uri));
  }

  // ===== UI =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary })
        .rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'cloudDownload', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('regex_cast_import'))
      .onClick(() => { this.importRules(); });

      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('regex_cast_export'))
      .onClick(() => { this.exportRules(); });

      Stack() {
        AppGlyph({ name: 'folder', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('group_add'))
      .onClick(() => { this.dispatch(regexCastRuleIntentCreateGroup(UNGROUPED_ID)); });

      Stack() {
        AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('regex_cast_create'))
      .onClick(() => { this.dispatch(regexCastRuleIntentShowCreate()); });
    }
  }

  @Builder
  groupMenuPanel() {
    UiMenuPanel({
      items: this.groupMenuItems(),
      panelWidth: 240,
      onSelect: (key: string): void => { this.pickGroup(key); }
    })
  }

  private groupMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const options: CastOption[] = this.uiState.groupOptions;
    for (let index = 0; index < options.length; index++) {
      const option = options[index];
      if (option !== undefined) {
        items.push({ key: option.key, title: option.label, selected: option.key === this.draft.groupId });
      }
    }
    return items;
  }

  @Builder
  optionPanel(optionKey: string) {
    UiMenuPanel({
      items: this.optionItems(optionKey),
      panelWidth: 240,
      onSelect: (key: string): void => {
        if (optionKey === 'pool') {
          this.pickPool(key);
        } else if (optionKey === 'item') {
          this.pickItem(key);
        } else if (optionKey === 'kind') {
          this.pickKind(key);
        } else if (optionKey === 'effect') {
          this.pickEffect(key);
        }
      }
    })
  }

  /**
   * 行下方内联展开的候选列表（上游 `CastFieldStack` 的 `CastOptionList`：
   * `clip(16.dp).background(surfaceContainer).border(1.dp, outlineVariant)
   * .heightIn(max = 200.dp).verticalScroll.padding(vertical = 4)`，每项 bodyLarge 单行）。
   *
   * 不用 `bindPopup`：编辑弹层本身是 `bindSheet`，弹层里再挂浮层在实机上不弹（实测点了
   * 音色行毫无反应），而上游本来也是行内展开，不是浮层。
   */
  @Builder
  optionList(optionKey: string) {
    Scroll() {
      Column() {
        if (this.optionItems(optionKey).length === 0) {
          Text('没有匹配项')
            .fontSize(BODY_LARGE).fontColor(this.themeColorTextTertiary)
            .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
        }
        ForEach(this.optionItems(optionKey), (item: UiMenuItem) => {
          Text(item.title)
            .fontSize(BODY_LARGE)
            .fontColor(this.isOptionSelected(optionKey, item.key) ? this.themeColorAccent : this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onClick(() => { this.selectOption(optionKey, item.key); })
        }, (item: UiMenuItem) => `${optionKey}:${item.key}`)
      }
      .width('100%')
    }
    .width('100%')
    .constraintSize({ maxHeight: 200 })
    .scrollBar(BarState.Off)
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .border({ width: 1, color: this.themeColorOutlineVariant })
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  groupOptionList() {
    Scroll() {
      Column() {
        if (this.groupMenuItems().length === 0) {
          Text('还没有分组')
            .fontSize(BODY_LARGE).fontColor(this.themeColorTextTertiary)
            .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
        }
        ForEach(this.groupMenuItems(), (item: UiMenuItem) => {
          Text(item.title)
            .fontSize(BODY_LARGE)
            .fontColor(item.selected === true ? this.themeColorAccent : this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onClick(() => { this.pickGroup(item.key); })
        }, (item: UiMenuItem) => `group:${item.key}`)
      }
      .width('100%')
    }
    .width('100%')
    .constraintSize({ maxHeight: 200 })
    .scrollBar(BarState.Off)
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .border({ width: 1, color: this.themeColorOutlineVariant })
    .padding({ top: 4, bottom: 4 })
  }

  private isOptionSelected(optionKey: string, key: string): boolean {
    if (optionKey === 'pool') {
      return key === this.draft.poolId;
    }
    if (optionKey === 'item') {
      return key === this.draft.itemId;
    }
    if (optionKey === 'effect') {
      return key === this.draft.voiceEffect;
    }
    return key === this.draft.poolKind;
  }

  private selectOption(optionKey: string, key: string): void {
    if (optionKey === 'pool') {
      this.pickPool(key);
    } else if (optionKey === 'item') {
      this.pickItem(key);
    } else if (optionKey === 'kind') {
      this.pickKind(key);
    } else if (optionKey === 'effect') {
      this.pickEffect(key);
    }
  }

  private optionItems(optionKey: string): UiMenuItem[] {
    let source: CastOption[] = [];
    if (optionKey === 'pool') {
      source = this.uiState.poolOptions;
    } else if (optionKey === 'item') {
      source = this.uiState.itemOptions;
    } else if (optionKey === 'effect') {
      source = this.uiState.effectOptions;
    } else {
      source = [
        { key: POOL_KIND_ROLE, label: '角色声音池' },
        { key: POOL_KIND_BGM, label: '背景音乐池' }
      ];
    }
    const items: UiMenuItem[] = [];
    for (let index = 0; index < source.length; index++) {
      const option = source[index];
      if (option !== undefined) {
        items.push({ key: option.key, title: option.label });
      }
    }
    return items;
  }

  /**
   * 一行「标签 + 当前值 + 展开箭头」，点开在行下方内联展开候选（上游 `CastFieldStack` 的一行）。
   *
   * 参数只收 `popupKey`：@Builder 的参数是**按值**传入的，状态变化不会让它重新求值
   * （实测切到背景音乐池后「变声器」行消失了，但这一行的标签与值还停在「音色 / 角色声音池」）。
   * 标签与值都在 Builder 内部按 `this.draft` 现算，才能随状态刷新。
   */
  @Builder
  fieldRow(popupKey: string) {
    Column() {
      Row() {
        Text(this.fieldLabelOf(popupKey))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text(this.fieldValueOf(popupKey))
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
          .margin({ left: 4 })
          .rotate({ angle: this.fieldPopupVisible(popupKey) ? 180 : 0 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)
      .onClick(() => { this.toggleFieldPopup(popupKey); })

      if (this.fieldPopupVisible(popupKey)) {
        this.optionList(popupKey)
      }
    }
    .width('100%')
  }

  private fieldLabelOf(popupKey: string): string {
    if (popupKey === 'kind') {
      return Strings.get('regex_cast_pool_kind');
    }
    if (popupKey === 'pool') {
      return '声音池';
    }
    if (popupKey === 'effect') {
      return '变声器';
    }
    return this.draft.poolKind === POOL_KIND_BGM ? '配乐' : '音色';
  }

  private fieldValueOf(popupKey: string): string {
    if (popupKey === 'kind') {
      return this.currentKindLabel();
    }
    if (popupKey === 'pool') {
      return this.currentPoolLabel();
    }
    if (popupKey === 'effect') {
      return this.currentEffectLabel();
    }
    return this.currentItemLabel();
  }

  private toggleFieldPopup(popupKey: string): void {
    const open: boolean = !this.fieldPopupVisible(popupKey);
    this.closeAllMenus();
    if (!open) {
      return;
    }
    if (popupKey === 'pool') {
      this.poolMenuVisible = true;
    } else if (popupKey === 'item') {
      this.itemMenuVisible = true;
    } else if (popupKey === 'kind') {
      this.kindMenuVisible = true;
    } else if (popupKey === 'effect') {
      this.effectMenuVisible = true;
    }
  }

  private fieldPopupVisible(popupKey: string): boolean {
    if (popupKey === 'pool') {
      return this.poolMenuVisible;
    }
    if (popupKey === 'item') {
      return this.itemMenuVisible;
    }
    if (popupKey === 'kind') {
      return this.kindMenuVisible;
    }
    if (popupKey === 'effect') {
      return this.effectMenuVisible;
    }
    return false;
  }

  @Builder
  editDialogContent() {
    Column({ space: 10 }) {
      // 两个开关排在输入栏之前：弹层内容会滚，开关压在末尾等于没了（上游同口径）。
      UiSwitch({
        title: Strings.get('regex_cast_use_regex'),
        value: this.draft.useRegex,
        onChange: (value: boolean) => {
          this.patchDraft((draft: RegexCastRule): void => { draft.useRegex = value; });
        }
      })
      UiSwitch({
        title: Strings.get('regex_cast_enabled'),
        value: this.draft.enabled,
        onChange: (value: boolean) => {
          this.patchDraft((draft: RegexCastRule): void => { draft.enabled = value; });
        }
      })
      DialogTextInput({
        initialText: this.draft.name,
        placeholder: Strings.get('regex_cast_name'),
        maxLines: 1,
        onValueChange: (value: string) => {
          this.patchDraft((draft: RegexCastRule): void => { draft.name = value; });
        }
      })
      DialogTextInput({
        initialText: this.draft.pattern,
        placeholder: this.draft.useRegex ? '角色正则' : Strings.get('regex_cast_match_text'),
        maxLines: 1,
        onValueChange: (value: string) => {
          this.patchDraft((draft: RegexCastRule): void => { draft.pattern = value; });
        }
      })
      this.fieldRow('kind')
      this.fieldRow('pool')
      this.fieldRow('item')
      if (this.draft.poolKind !== POOL_KIND_BGM) {
        this.fieldRow('effect')
      }
      Column() {
        Row() {
          Text('分组')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
          Text(this.currentGroupLabel())
            .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
            .margin({ left: 4 })
            .rotate({ angle: this.groupMenuVisible ? 180 : 0 })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .backgroundColor(this.themeColorSurfaceTertiary)
        .borderRadius(12)
        .onClick(() => {
          const open: boolean = !this.groupMenuVisible;
          this.closeAllMenus();
          this.groupMenuVisible = open;
        })

        if (this.groupMenuVisible) {
          this.groupOptionList()
        }
      }
      .width('100%')
      DialogTextInput({
        initialText: this.draft.scope !== undefined ? this.draft.scope : '',
        placeholder: '只在匹配的书里生效（可空）',
        maxLines: 1,
        onValueChange: (value: string) => {
          this.patchDraft((draft: RegexCastRule): void => {
            draft.scope = value.trim().length > 0 ? value : undefined;
          });
        }
      })
      DialogTextInput({
        initialText: this.draft.excludeScope !== undefined ? this.draft.excludeScope : '',
        placeholder: '排除的书（可空）',
        maxLines: 1,
        onValueChange: (value: string) => {
          this.patchDraft((draft: RegexCastRule): void => {
            draft.excludeScope = value.trim().length > 0 ? value : undefined;
          });
        }
      })
      Text('声音池只是筛选：停用的池照样列出来，不选池也能直接挑音色。')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  editSheetContent() {
    Column() {
      // 标题栏：左标题、右保存钮（上游 `startAction`/`endAction`，本地 bindSheet 没有
      // 这两个槽，按 VoiceEffectPage 同一套自绘）。
      Row() {
        Text(this.editDialogTitle())
          .fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Text('保存')
          .fontSize(LABEL_LARGE)
          .fontColor(this.editSaveEnabled() ? this.themeColorAccent : this.themeColorTextTertiary)
          .onClick(() => {
            if (!this.editSaveEnabled()) {
              return;
            }
            this.saveDraft();
          })
      }
      .width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

      Scroll() {
        Column({ space: 10 }) {
          this.editDialogContent()
        }
        .width('100%').padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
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
      Row() {
        Text(Strings.get('cast_group_root'))
          .fontSize(BODY_LARGE)
          .fontColor(this.moveGroupIsRoot() ? this.themeColorAccent : this.themeColorTextPrimary)
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => {
            const target: string = this.uiState.moveGroupTarget !== undefined ? this.uiState.moveGroupTarget : '';
            this.dispatch(regexCastRuleIntentConfirmMoveGroup(target, UNGROUPED_ID));
          })
      }
      .width('100%')
      ForEach(this.moveCandidates(), (group: CastGroupRow) => {
        Text(this.indentName(group))
          .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: 8, right: 8, top: 10, bottom: 10 })
          .onClick(() => {
            const target: string = this.uiState.moveGroupTarget !== undefined ? this.uiState.moveGroupTarget : '';
            this.dispatch(regexCastRuleIntentConfirmMoveGroup(target, group.id));
          })
      }, (group: CastGroupRow) => group.id)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: '正则角色导入/导出' }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', Strings.get('regex_cast_import'), true)
        }
        ThemeGroupItem({}) {
          this.ioRow('uploadFile', Strings.get('regex_cast_export'), false)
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
      if (isImport) {
        this.importRules();
      } else {
        this.exportRules();
      }
    })
  }

  /** 规则行（上游 `PoolTreeList` 的 `hasMembers = false` 形态：无三角、无计数，整行点开编辑）。 */
  @Builder
  ruleCard(row: PoolTreeRow) {
    Row() {
      Column() {
        Text(row.pool !== undefined ? row.pool.name : '')
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (row.pool !== undefined && row.pool.subtitle.length > 0) {
          Text(row.pool.subtitle)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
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
              this.dispatch(regexCastRuleIntentRuleEnabled(pool.id, isOn));
            }
          })
        Stack() {
          AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
        }
        .width(36).height(36).borderRadius(18)
        .accessibilityText('删除正则角色')
        .onClick(() => {
          const pool = row.pool;
          if (pool !== undefined) {
            this.dispatch(regexCastRuleIntentShowDelete(Number.parseInt(pool.id, 10)));
          }
        })
      }
    }
    .width('100%')
    .margin({ left: row.depth * 16, top: 4, bottom: 4 })
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .onClick(() => {
      const pool = row.pool;
      if (pool !== undefined) {
        this.dispatch(regexCastRuleIntentShowEdit(Number.parseInt(pool.id, 10)));
      }
    })
  }

  @Builder
  groupHeaderRow(row: PoolTreeRow) {
    Row() {
      AppGlyph({ name: 'folder', glyphSize: 20, tint: this.themeColorAccent })
        .margin({ right: 8 })
      Text(row.isUngroupedHeader ? '未分组' : row.title)
        .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.uiState.dragSourceGroupId !== undefined && this.uiState.dragTargetGroupId === row.groupId) {
        Text(Strings.get('cast_group_drop_here'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .margin({ right: 8 })
      }
      if (!row.isUngroupedHeader) {
        Toggle({ type: ToggleType.Switch, isOn: row.group !== undefined ? row.group.enabled : true })
          .selectedColor(this.themeColorAccent)
          .onChange((isOn: boolean) => {
            this.dispatch(regexCastRuleIntentGroupEnabled(row.groupId, isOn));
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
          {
            value: Strings.get('cast_group_rename'),
            action: () => { this.dispatch(regexCastRuleIntentRenameGroup(row.groupId)); }
          },
          {
            value: Strings.get('cast_subgroup_create'),
            action: () => { this.dispatch(regexCastRuleIntentCreateGroup(row.groupId)); }
          },
          {
            value: Strings.get('cast_group_move'),
            action: () => { this.dispatch(regexCastRuleIntentMoveGroup(row.groupId)); }
          },
          {
            value: '删除分组',
            action: () => { this.dispatch(regexCastRuleIntentDeleteGroup(row.groupId)); }
          }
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
    .backgroundColor(this.uiState.dragSourceGroupId !== undefined
      && this.uiState.dragTargetGroupId === row.groupId
      ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary)
    .borderRadius(14)
    .border({
      width: this.uiState.dragSourceGroupId !== undefined
        && this.uiState.dragTargetGroupId === row.groupId ? 2 : 0,
      color: this.themeColorAccent
    })
    .onClick(() => { this.dispatch(regexCastRuleIntentToggleGroup(row.groupId)); })
  }

  @Builder
  ruleList() {
    List({ space: 0, scroller: this.listScroller }) {
      ForEach(this.uiState.rows, (row: PoolTreeRow) => {
        ListItem() {
          if (row.isGroup) {
            this.groupHeaderRow(row)
          } else {
            this.ruleCard(row)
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
        this.dispatch(regexCastRuleIntentSaveSortOrder());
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

  private deleteTargetName(): string {
    const target = this.uiState.deleteTarget;
    if (target === undefined) {
      return '';
    }
    return target.rule.name.length > 0 ? target.rule.name : target.rule.pattern;
  }

  private editDialogTitle(): string {
    const target = this.uiState.editTarget;
    return target !== undefined && target.isNew ? '新建正则角色' : '编辑正则角色';
  }

  private editSaveEnabled(): boolean {
    return this.draft.pattern.trim().length > 0 && this.draft.itemId.length > 0;
  }

  build() {
    // 单根：页面主体 + 五个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: Strings.get('regex_cast_rule'),
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        if (this.uiState.searchActive) {
          SearchBar({
            query: this.uiState.searchQuery,
            placeholder: Strings.get('regex_cast_search_hint'),
            autoFocus: false,
            onQueryChange: (value: string) => { this.onSearchQuery(value); }
          })
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        }

        Text(Strings.get('regex_cast_rule_summary'))
          .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 4 })

        // 上游 `cast_pool_sort_hint`：搜索态下列表是拉平命中结果，拖动会打乱归属，提示一起隐藏。
        if (this.uiState.searchQuery.trim().length === 0) {
          Text(Strings.get('cast_pool_sort_hint'))
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .padding({ left: 20, right: 20, top: 4, bottom: 4 })
        }

        this.ruleList()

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
            fabAccessibilityText: Strings.get('regex_cast_create'),
            onFabClick: () => { this.dispatch(regexCastRuleIntentShowCreate()); }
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

      // ===== 四个对话框（常驻组合 + show/data） =====
      AppAlertDialog({
        title: Strings.get('regex_cast_delete_title'),
        text: `「${this.deleteTargetName()}」朗读时不再生效。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target = this.uiState.deleteTarget;
          if (target !== undefined) {
            this.dispatch(regexCastRuleIntentDelete(target.rule.id));
          }
        },
        onDismiss: () => { this.dispatch(regexCastRuleIntentDismissDelete()); }
      })
        .visibility(this.uiState.deleteTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: this.uiState.groupDialog !== undefined && this.uiState.groupDialog.editingId !== undefined
          ? '重命名分组' : '新建分组',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          const dialog = this.uiState.groupDialog;
          if (dialog !== undefined) {
            this.dispatch(regexCastRuleIntentConfirmGroup(dialog.editingId, dialog.parentId,
              this.groupEditName));
          }
        },
        onDismiss: () => { this.dispatch(regexCastRuleIntentDismissGroupDialog()); },
        content: () => { this.groupDialogContent(); }
      })
        .visibility(this.uiState.groupDialog !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: `把「${this.groupNameOf(this.uiState.moveGroupTarget !== undefined
          ? this.uiState.moveGroupTarget : '')}」移动到`,
        confirmText: '取消',
        showDismiss: false,
        onConfirm: () => { this.dispatch(regexCastRuleIntentDismissMoveGroup()); },
        onDismiss: () => { this.dispatch(regexCastRuleIntentDismissMoveGroup()); },
        content: () => { this.moveGroupContent(); }
      })
        .visibility(this.uiState.moveGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: Strings.get('regex_cast_delete_group_title'),
        text: `「${this.groupNameOf(this.uiState.deleteGroupTarget !== undefined
          ? this.uiState.deleteGroupTarget : '')}」里的规则会回到上一层，规则本身不删。`,
        confirmText: '删除',
        dismissText: '取消',
        onConfirm: () => {
          const target: string = this.uiState.deleteGroupTarget !== undefined
            ? this.uiState.deleteGroupTarget : '';
          this.dispatch(regexCastRuleIntentConfirmDeleteGroup(target));
        },
        onDismiss: () => { this.dispatch(regexCastRuleIntentDismissDeleteGroup()); }
      })
        .visibility(this.uiState.deleteGroupTarget !== undefined ? Visibility.Visible : Visibility.None)

      if (this.ioSheetVisible) {
        Column() {
          Column() {
            Blank().layoutWeight(1)
          }
          .width('100%')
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
    // 编辑弹层走 bindSheet：上游是 `AppModalBottomSheet`（底部弹出、拖拽关闭、标题栏
    // 左侧试听 + 右侧保存钮），不是居中 AlertDialog —— 九个字段在 312vp 的居中框里
    // 会被限高 320 直接截断（实测「取消/保存」压在字段上）。
    .bindSheet(this.uiState.editTarget !== undefined, this.editSheetContent(), {
      height: 640,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => { this.dispatch(regexCastRuleIntentDismissEdit()); }
    })
  }
}
