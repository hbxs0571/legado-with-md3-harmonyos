// 分组选择面板（BOOKSHELF.md L340 / 上游 `ui/book/info/BookInfoSheets.kt:108-178 GroupSelectSheet`）。
//
// 上游要点（逐项对齐）：
//   1. `AppModalBottomSheet(title = group_select「分组选择」,
//      startAction = MediumTonalButton(Add, group_add「新建分组」),
//      endAction = MediumTonalButton(Check, confirm「确认」))`。
//      标题居中、两侧按钮在 `Alignment.CenterStart` / `CenterEnd`（`AppModalBottomSheet.kt:176-215`）。
//   2. `var selectedGroupId by remember(currentGroupId, show)`：每次打开都重置成书的当前分组。
//      本地没有 `show` 参数（bindSheet 只在可见时挂载），等价语义在 `aboutToAppear` 里做。
//   3. 多选是**位掩码加减**：`if (isSelected) selectedGroupId - group.groupId else selectedGroupId + group.groupId`
//      —— 因为 groupId 本身就是 2 的幂，不是按位或。本地分组表同口径，用 `BookGroupRepository`
//      的 `namesFromMask` / `maskFromNames` 换算，避免自己再写一遍。
//   4. `LazyColumn(heightIn(max = 560.dp), spacedBy(8.dp))`，每行 `SelectionItemCard(
//      containerColor = surfaceContainerLow, leadingContent = AppCheckbox, trailingAction = SmallPlainButton(Edit))`。
//   5. 底部 `Spacer(12.dp)`。
//   6. 「新建分组」与行尾「编辑」都指向**同一个** `GroupEditSheet`
//      （`GroupEditSheet(show = showAddGroup || editingGroup != null, group = editingGroup, ...)`）。
//      本地 `GroupEditorSheet` 是同一份表单，但 ArkUI 的 bindSheet 不能叠两层，
//      所以按本仓既有约定（`BookshelfPage.GroupManagerSheet`）在面板内切换内容。
import { Book } from '../../model/Book';
import { BookGroup } from '../../model/BookGroup';
import { BookGroupRepository } from '../../data/repository/BookGroupRepository';
import { AppGlyph } from '../AppGlyph';
import { SelectionItemCard, SmallPlainIconButton } from './SelectionItemCard';
import { GroupEditorSheet } from './GroupEditorSheet';
import { GroupEditorViewModel, GroupEditorUiStateModel } from '../../viewmodel/GroupEditorViewModel';
import {
  GroupEditorEffect,
  GroupEditorIntent,
  GroupEditorUiState,
  emptyGroupEditorUiState,
  groupEditorIntentSetCover
} from '../../domain/contract/GroupEditorContract';
import { appContainer } from '../../di/AppContainer';
import { LABEL_LARGE, LABEL_MEDIUM, TITLE_LARGE } from '../typography/TypographyTokens';
import { Strings } from '../../lib/Strings';

/** 上游 `MediumSeriesIconButtonSize = DpSize(40.dp, 40.dp)`。 */
const ACTION_SIZE: number = 40;
/** 上游 `AppModalBottomSheet` 标题行 `padding(bottom = 16.dp)`。 */
const HEADER_BOTTOM: number = 16;
/** 上游 `LazyColumn(Modifier.heightIn(max = 560.dp))`。 */
const LIST_MAX_HEIGHT: number = 560;
/** 上游 `verticalArrangement = Arrangement.spacedBy(8.dp)`。 */
const LIST_GAP: number = 8;
/** 上游底部 `Spacer(Modifier.height(12.dp))`。 */
const BOTTOM_GAP: number = 12;
/**
 * 分组编辑表单的高度（vp）。
 *
 * 上游 `GroupEditSheet` 是独立的一层 `AppModalBottomSheet`，高度按内容撑开；
 * 本地一层壳里切换内容，`GroupEditorSheet` 自身是 `height('100%')`，
 * 所以父容器必须给确定高度。取 520 与本地书架页该表单的观感一致。
 */
const EDITOR_HEIGHT: number = 520;

/**
 * 分组多选面板。
 *
 * 只负责「画 + 多选 + 回调」，面板外壳由宿主提供（与 `ChangeCoverSheet` 同约定）。
 * 落库由宿主的 `onConfirm(names)` 完成：上游是 `BookInfoIntent.SelectGroup(selectedGroupId)`，
 * 本地对应 `BookInfoPage.onSetBooksGroups([book.id], names)`。
 */
@Component
export struct GroupSelectSheet {
  /** 全部分组，上游 `groups: List<BookGroup>`。 */
  @Prop groups: BookGroup[] = [];
  /** 书当前所属分组名集合，上游 `currentGroupId`（掩码）。 */
  @Prop currentGroupNames: string[] = [];
  /** 书架全部书籍，仅透传给 `GroupEditorSheet` 做删除前的书数统计。 */
  @Prop books: Book[] = [];

  /** 确认：回传选中的分组名集合（空数组 = 未分组），上游 `onConfirm(selectedGroupId)`。 */
  onConfirm: (groupNames: string[]) => void = (_groupNames: string[]) => {};
  /** 关闭面板，上游 `onDismissRequest`。 */
  onCancel: () => void = () => {};
  /** 统一提示（新建/编辑失败的文案出口）。 */
  onMessage: (message: string) => void = () => {};

  /** 分组增删改：上游 `GroupEditSheet` 内部走自己的 ViewModel；本地同口径，走 `GroupEditorViewModel`。 */
  onChooseGroupCover: (groupId: number) => Promise<string> = async (_groupId: number) => '';
  onChooseGroupCoverDraft: () => Promise<string> = async () => '';
  onApplyTagGroupRules: () => Promise<void> = async () => {};
  /** 批5：分组编辑容器落库后，宿主的 `groups` 要重读才会推下来。 */
  onReloadGroups: () => void = () => {};

  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#ECEEF2';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#C5C7D0';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#1B1C24';

  /** 选中分组名集合（上游 `selectedGroupId` 掩码的名称版，换算见 `maskFromNames`）。 */
  @State private selectedNames: string[] = [];
  /** 正在编辑的分组；`undefined` 表示新建（上游 `editingGroup`）。 */
  @State private editingGroup: BookGroup | undefined = undefined;
  /** 是否在显示分组编辑表单（上游 `showAddGroup || editingGroup != null`）。 */
  @State private editorVisible: boolean = false;
  /** 批5：分组编辑容器的状态（上游 `GroupEditSheet` 里那些 remember 的等价物）。 */
  @State private groupEditorState: GroupEditorUiState = emptyGroupEditorUiState();
  private groupEditorModel: GroupEditorViewModel | undefined = undefined;

  aboutToAppear(): void {
    // 上游 `remember(currentGroupId, show) { mutableLongStateOf(currentGroupId) }`：
    // 每次打开都以书的当前分组为起点。
    this.selectedNames = (this.currentGroupNames ?? []).slice();
    this.bindGroupEditorModel();
  }

  aboutToDisappear(): void {
    if (this.groupEditorModel !== undefined) {
      this.groupEditorModel.dispose();
      this.groupEditorModel = undefined;
    }
  }

  /**
   * 批5：建分组编辑容器并绑两个 sink。
   *
   * 上游 `GroupEditSheet` 用 `koinViewModel()` 取 `GroupViewModel`；本组件是常驻面板，
   * 一个容器即可，编辑目标在 `openAddGroup()` / `openEditGroup()` 时用 `LoadDraft` 灌。
   */
  private bindGroupEditorModel(): void {
    if (this.groupEditorModel !== undefined) { return; }
    const model = new GroupEditorViewModel(
      appContainer().bookGroupMutationGateway, appContainer().bookGroup, appContainer().tagGroupRule);
    model.bindStateSink((state: GroupEditorUiStateModel): void => {
      this.groupEditorState = state;
    });
    model.bindEffectSink((effect: GroupEditorEffect): void => {
      this.onGroupEditorEffect(effect);
    });
    this.groupEditorModel = model;
  }

  /** 批5：分组编辑容器结果七支。 */
  private onGroupEditorEffect(effect: GroupEditorEffect): void {
    switch (effect.kind) {
      case 'RequestCover':
        void this.chooseGroupCoverForEditor();
        return;
      case 'ApplyTagGroupRules':
        void this.onApplyTagGroupRules();
        return;
      case 'Dismiss':
        this.closeEditor();
        return;
      case 'Saved':
        this.onGroupEditorSaved();
        return;
      case 'Removed':
        this.onGroupEditorRemoved();
        return;
      case 'CoverCleared':
        this.onMessage(effect.message);
        return;
      case 'Message':
        this.onMessage(effect.message);
        return;
      default:
        return;
    }
  }

  /** 批5：把面板动作转给容器。 */
  private onGroupEditorIntent(intent: GroupEditorIntent): void {
    const model = this.groupEditorModel;
    const context = this.getUIContext().getHostContext();
    if (model === undefined || context === undefined) { return; }
    model.onIntent(context, intent);
  }

  /** 批5：选封面。已保存的分组直接落库，未保存的只取草稿路径（同上游两分支）。 */
  private async chooseGroupCoverForEditor(): Promise<void> {
    if (this.groupEditorState.editingGroupId > 0) {
      const path: string = await this.onChooseGroupCover(this.groupEditorState.editingGroupId);
      if (path.length > 0) { this.onGroupEditorIntent(groupEditorIntentSetCover(path)); }
      return;
    }
    const draft: string = await this.onChooseGroupCoverDraft();
    if (draft.length > 0) { this.onGroupEditorIntent(groupEditorIntentSetCover(draft)); }
  }

  /** 批5：保存成功后关面板；改名要同步已选中的分组名。 */
  private onGroupEditorSaved(): void {
    const editing = this.editingGroup;
    const nextName: string = this.groupEditorState.groupName.trim();
    if (editing !== undefined && editing.groupName !== nextName && nextName.length > 0) {
      const index = this.selectedNames.indexOf(editing.groupName);
      if (index >= 0) {
        const next = this.selectedNames.slice();
        next.splice(index, 1, nextName);
        this.selectedNames = next;
      }
    }
    this.closeEditor();
    this.onReloadGroups();
  }

  /** 批5：删除成功后从选中集合里摘掉，再关面板。 */
  private onGroupEditorRemoved(): void {
    const editing = this.editingGroup;
    if (editing !== undefined) {
      const index = this.selectedNames.indexOf(editing.groupName);
      if (index >= 0) {
        const next = this.selectedNames.slice();
        next.splice(index, 1);
        this.selectedNames = next;
      }
    }
    this.closeEditor();
    this.onReloadGroups();
  }

  /** 可见分组（上游调用方传的就是过滤好的 `groups`，本地按 `show` 再筛一次）。 */
  private visibleGroups(): BookGroup[] {
    return this.groups.filter((group: BookGroup) => group.show);
  }

  private isSelected(group: BookGroup): boolean {
    return this.selectedNames.indexOf(group.groupName) >= 0;
  }

  /** 上游 `selectedGroupId ± group.groupId` 的名称版：加减一个分组名。 */
  private toggleGroup(group: BookGroup): void {
    const index = this.selectedNames.indexOf(group.groupName);
    if (index >= 0) {
      const next = this.selectedNames.slice();
      next.splice(index, 1);
      this.selectedNames = next;
      return;
    }
    this.selectedNames = this.selectedNames.concat([group.groupName]);
  }

  /** 新建：清空编辑目标（上游 `showAddGroup = true`，此时 `editingGroup` 为 null）。 */
  private openAddGroup(): void {
    this.editingGroup = undefined;
    this.editorVisible = true;
    this.loadGroupEditorDraft(undefined);
  }

  /** 行尾铅笔：编辑该分组（上游 `editingGroup = group`）。 */
  private openEditGroup(group: BookGroup): void {
    this.editingGroup = group;
    this.editorVisible = true;
    this.loadGroupEditorDraft(group);
  }

  /** 批5：把编辑目标灌进容器（上游 `remember(group)` 每次换目标就重灌草稿）。 */
  private loadGroupEditorDraft(group: BookGroup | undefined): void {
    this.bindGroupEditorModel();
    const model = this.groupEditorModel;
    const context = this.getUIContext().getHostContext();
    if (model !== undefined && context !== undefined) {
      model.loadDraft(context, group);
    }
  }

  /** 表单关闭：两个开关一起复位（上游 `onDismissRequest = { showAddGroup = false; editingGroup = null }`）。 */
  private closeEditor(): void {
    this.editorVisible = false;
    this.editingGroup = undefined;
  }

  /** 行尾编辑按钮插槽（上游 `trailingAction = SmallPlainButton(Edit)`）。 */
  @Builder
  private EditAction(group: BookGroup) {
    SmallPlainIconButton({
      icon: 'edit',
      label: Strings.get('edit'),
      onSelect: () => this.openEditGroup(group)
    })
  }

  /**
   * 标题行：左「新建分组」加号、中标题、右「确认」打勾（上游 `AppModalBottomSheet` 的 header）。
   *
   * 上游是 `Box` 里三个绝对对齐的子项（CenterStart / Center / CenterEnd）。ArkUI 的 Stack
   * 两个满宽 Row 会互相遮挡，左端按钮点不到，所以这里改成一条满宽 Row：
   * 加号 —— 居中的标题（layoutWeight 撑开）—— 确认。
   */
  @Builder
  private Header() {
    Row() {
      Row() {
        AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorTextPrimary })
      }
      .width(ACTION_SIZE).height(ACTION_SIZE)
      .borderRadius(ACTION_SIZE / 2)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.themeColorSurfaceSecondary)
      .accessibilityText(Strings.get('group_add'))
      .onClick(() => this.openAddGroup())
      Text(Strings.get('group_select'))
        .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .layoutWeight(1)
      Row() {
        AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.themeColorTextPrimary })
      }
      .width(ACTION_SIZE).height(ACTION_SIZE)
      .borderRadius(ACTION_SIZE / 2)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.themeColorSurfaceSecondary)
      .accessibilityText(Strings.get('ok'))
      .onClick(() => this.onConfirm(this.selectedNames.slice()))
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ bottom: HEADER_BOTTOM })
  }

  build() {
    Column() {
      if (this.editorVisible) {
        // 上游把 `GroupEditSheet` 叠在 `GroupSelectSheet` 之上；ArkUI 一层 bindSheet 里
        // 按本仓既有约定切换内容（`BookshelfPage.GroupManagerSheet` 同款）。
        GroupEditorSheet({
          state: this.groupEditorState,
          books: this.books,
          onIntent: (intent: GroupEditorIntent) => this.onGroupEditorIntent(intent)
        })
          .width('100%')
          // 上游是两个独立的 `AppModalBottomSheet`（编辑表单自己一层），本地只有一层壳，
          // 表单内部是 `height('100%')`，父容器必须给出确定高度，否则会塌成 0。
          .height(EDITOR_HEIGHT)
      } else {
        this.Header()
        if (this.visibleGroups().length === 0) {
          Text('还没有分组，点左上角加号新建')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
            .width('100%').textAlign(TextAlign.Center)
            .padding({ top: 32, bottom: 32 })
        } else {
          List({ space: LIST_GAP }) {
            ForEach(this.visibleGroups(), (group: BookGroup) => {
              ListItem() {
                SelectionItemCard({
                  title: group.groupName.length > 0 ? group.groupName : '未命名分组',
                  isSelected: this.isSelected(group),
                  inSelectionMode: true,
                  contentDescription: group.groupName,
                  hasTrailingAction: true,
                  onToggleSelection: () => this.toggleGroup(group),
                  trailingAction: () => { this.EditAction(group); }
                })
              }
            }, (group: BookGroup) => String(group.groupId))
          }
          .width('100%')
          .constraintSize({ maxHeight: LIST_MAX_HEIGHT })
          .scrollBar(BarState.Off)
        }
        Blank().height(BOTTOM_GAP)
        Text('取消')
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 12, bottom: 12 })
          .borderRadius(14)
          .backgroundColor(this.themeColorSurfaceSecondary)
          .onClick(() => this.onCancel())
      }
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 24 })
  }
}
