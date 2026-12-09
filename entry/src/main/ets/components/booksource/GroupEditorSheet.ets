import { Book } from '../../model/Book';
import { BookGroup, BOOK_SORT_OPTIONS, BookSortOption, bookSortLabel } from '../../model/BookGroup';
import { AppAlertDialog } from '../AppAlertDialog';
import { AppGlyph } from '../AppGlyph';
import { UiSwitchControl } from '../UiSwitchControl';
import { UiMenuItem, UiMenuPanel } from '../UiMenu';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../typography/TypographyTokens';
import {
  GroupEditorIntent,
  GroupEditorUiState,
  emptyGroupEditorUiState,
  groupEditorCanDelete,
  groupEditorCanSetPrivate,
  groupEditorIntentCancelDelete,
  groupEditorIntentCancelDisablePrivate,
  groupEditorIntentClearCover,
  groupEditorIntentConfirmDelete,
  groupEditorIntentConfirmDisablePrivate,
  groupEditorIntentDismiss,
  groupEditorIntentRequestCover,
  groupEditorIntentRequestDelete,
  groupEditorIntentSetName,
  groupEditorIntentSetPrivate,
  groupEditorIntentSetRefresh,
  groupEditorIntentSetRuleEnabled,
  groupEditorIntentSetRulePattern,
  groupEditorIntentSetSort,
  groupEditorIntentSubmit,
  groupEditorTitle
} from '../../domain/contract/GroupEditorContract';
import { Strings } from '../../lib/Strings';

const EDITOR_MENU_WIDTH: number = 220;
/** 标题栏两侧动作按钮的容器边长：让标题真正居中（上游给的是 `padding(horizontal = 56.dp)`）。 */
const HEADER_ACTION_SIZE: number = 40;

/**
 * 分组编辑面板：新建与编辑共用一套表单。
 *
 * 上游 `ui/book/group/GroupEditSheet.kt:56-92` 的 `GroupEditSheet` 是一个
 * `AppModalBottomSheet`：标题栏左侧 `startAction = GroupDeleteAction`（只有编辑已有分组时才有），
 * 右侧 `endAction = GroupResetCoverAction`（恒有），标题居中；
 * 表单底部是 `ConfirmDismissButtonsRow`（取消 / 确认）。
 *
 * 本地原先把删除做成行内两段式、把保存/取消放在标题栏，与上游形态不一致；
 * 批5 收敛时按上游改回来：删除进标题栏左侧、重置进右侧、取消确认回到底部。
 *
 * 草稿态（名称/排序/刷新/隐私/封面/标签规则/二次确认）全部在
 * `GroupEditorViewModel`，本组件只画 + 发 Intent，不自管业务状态。
 *
 * 需要系统能力的两个动作（选封面要开文件选择器、按标签规则重算分组要扫全书）
 * 由容器发 Effect、宿主执行后再用 Intent 回填，组件本身不碰系统 API。
 */
@Component
export struct GroupEditorSheet {
  /** 面板状态，由宿主从 `GroupEditorViewModel` 取来。 */
  @Prop state: GroupEditorUiState = emptyGroupEditorUiState();
  /** 面板动作。 */
  onIntent: (intent: GroupEditorIntent) => void = () => {};
  /** 书架全部书籍；本面板已不再用它统计书数（上游删除提示不显示书数），保留给宿主兼容。 */
  @Prop books: Book[] = [];

  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#ECEEF2';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#C5C7D0';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#8B8D98';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#B9C8FF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#23242B';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#1E1F26';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#ECEEF2';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#C5C7D0';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#17181E';

  /** 排序下拉是否展开。纯界面态，不属于业务状态，留在组件里。 */
  @State private sortMenuVisible: boolean = false;

  /** 删除确认框是否打开：上游 `GroupDeleteAction` 的 `showDeleteDialog`。 */
  private isDeleteConfirmOpen(): boolean {
    return this.state.pendingDeleteGroupId === this.state.editingGroupId
      && this.state.editingGroupId > 0;
  }

  /** 删除确认正文：上游 `if (group.isPrivate) sure_del_private_group else sure_del`。 */
  private deleteConfirmText(): string {
    return this.state.isPrivate
      ? Strings.get('sure_del_private_group')
      : Strings.get('sure_del');
  }

  private sortMenuItems(): UiMenuItem[] {
    return BOOK_SORT_OPTIONS.map((option: BookSortOption): UiMenuItem => {
      return { key: `${option.value}`, title: option.label, selected: option.value === this.state.bookSort };
    });
  }

  @Builder
  private SortMenu() {
    UiMenuPanel({
      items: this.sortMenuItems(),
      panelWidth: EDITOR_MENU_WIDTH,
      onSelect: (key: string) => {
        this.sortMenuVisible = false;
        this.onIntent(groupEditorIntentSetSort(Number(key)));
      }
    })
  }

  /**
   * 标题栏：左删除、中标题、右重置（上游 `AppModalBottomSheet` 的
   * startAction / title / endAction）。
   *
   * 两侧动作各占等宽容器，标题才真正居中；上游用 `padding(horizontal = 56.dp)` 达到同样效果。
   */
  @Builder
  private Header() {
    Row() {
      Row() {
        // 上游 `startAction = editingGroup?.takeIf { isEditing && (groupId > 0 || groupId == Long.MIN_VALUE) }`
        // 的 `GroupDeleteAction`：一个 MediumTonalButton，图标 Icons.Default.Delete。
        if (groupEditorCanDelete(this.state)) {
          AppGlyph({ name: 'delete', glyphSize: 22, tint: this.themeColorOnSurfaceVariant })
            .width(HEADER_ACTION_SIZE).height(HEADER_ACTION_SIZE)
            // 上游 `GroupEditSheet.kt:344` 的 `GroupDeleteAction`：`contentDescription = stringResource(R.string.delete)`。
            .accessibilityText(Strings.get('delete'))
            .onClick(() => this.onIntent(groupEditorIntentRequestDelete()))
        }
      }.width(HEADER_ACTION_SIZE).height(HEADER_ACTION_SIZE)

      Text(groupEditorTitle(this.state))
        .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorOnSurface)
        .layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      // 上游 `endAction = GroupResetCoverAction`：恒在，图标 Icons.Default.Restore。
      // 编辑已有分组时清库并 toast「封面已重置」；新建时只清草稿（容器里区分）。
      Row() {
        AppGlyph({ name: 'replay', glyphSize: 22, tint: this.themeColorOnSurfaceVariant })
          .width(HEADER_ACTION_SIZE).height(HEADER_ACTION_SIZE)
          // 上游 `GroupEditSheet.kt:388` 的 `GroupResetCoverAction`：`contentDescription = stringResource(R.string.reset)`。
          .accessibilityText(Strings.get('reset'))
          .onClick(() => this.onIntent(groupEditorIntentClearCover()))
      }.width(HEADER_ACTION_SIZE).height(HEADER_ACTION_SIZE)
    }
    .width('100%').padding({ left: 8, right: 8, top: 8, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  /** 底部「取消 / 确认」（上游 `ConfirmDismissButtonsRow`：End 对齐、间距 12dp、各 min 88dp）。 */
  @Builder
  private ConfirmDismissRow() {
    Row({ space: 12 }) {
      Blank()
      Text('取消')
        .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
        .constraintSize({ minWidth: 88 }).textAlign(TextAlign.Center)
        .padding({ left: 18, right: 18, top: 10, bottom: 10 })
        .border({ width: 1.5, color: this.themeColorAccent }).borderRadius(20)
        .enabled(!this.state.saving).opacity(this.state.saving ? 0.4 : 1)
        .onClick(() => { if (!this.state.saving) { this.onIntent(groupEditorIntentDismiss()); } })
      Text('确认')
        .fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary)
        .constraintSize({ minWidth: 88 }).textAlign(TextAlign.Center)
        .padding({ left: 18, right: 18, top: 10, bottom: 10 })
        .backgroundColor(this.themeColorAccent).borderRadius(20)
        .enabled(!this.state.saving).opacity(this.state.saving ? 0.4 : 1)
        .onClick(() => { if (!this.state.saving) { this.onIntent(groupEditorIntentSubmit()); } })
    }
    .width('100%').margin({ top: 16 })
  }

  @Builder
  private DisablePrivateConfirm() {
    Column() {
      Text(Strings.get('disable_private_group')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).width('100%')
      Text(Strings.get('sure_disable_private_group'))
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%').margin({ top: 8 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).padding(8)
          .onClick(() => this.onIntent(groupEditorIntentCancelDisablePrivate()))
        Blank()
        Text('确认关闭').fontSize(LABEL_LARGE).fontColor('#D99AA5').padding(8)
          .onClick(() => this.onIntent(groupEditorIntentConfirmDisablePrivate()))
      }.width('100%').margin({ top: 12 })
    }
    .constraintSize({ maxWidth: 320 })
    .padding(18)
    .backgroundColor(this.themeColorSurfaceElevated)
    .borderRadius(12)
  }

  build() {
    Stack() {
      Column() {
        this.Header()

        Scroll() {
          Column() {
            // 上游 `GroupEditContent`：Row(fillMaxWidth, Alignment.Top, spacedBy(16.dp))
            //   { CoilBookCover(width = 96.dp).clickable { selectImage.launch() };
            //     Column(weight(1f), spacedBy(8.dp)) { 分组名称输入; 排序下拉 } }。
            Row() {
              Stack({ alignContent: Alignment.Center }) {
                if (this.state.cover.length > 0) {
                  Image(this.state.cover).width('100%').height('100%').borderRadius(4).objectFit(ImageFit.Cover)
                } else {
                  AppGlyph({ name: 'add', glyphSize: 24, tint: this.themeColorTextTertiary })
                }
              }
              .width(96).aspectRatio(5 / 7).backgroundColor('#22232A').borderRadius(4)
              // 上游 `GroupEditSheet.kt:154-162` 的 `CoilBookCover` 内部三处 `contentDescription = null`
              // （CoilBookCover.kt:203/213/238），封面本身不读屏。
              .accessibilityLevel('no')
              .onClick(() => this.onIntent(groupEditorIntentRequestCover()))

              Column() {
                TextInput({ text: this.state.groupName, placeholder: '分组名称' }).width('100%').height(40)
                  .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
                  .backgroundColor('#22232A').borderRadius(9)
                  .onChange((value: string) => this.onIntent(groupEditorIntentSetName(value)))

                Row() {
                  Text(Strings.get('sort')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).layoutWeight(1)
                  Text(bookSortLabel(this.state.bookSort)).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
                    .onClick(() => { this.sortMenuVisible = !this.sortMenuVisible; })
                    .bindPopup(this.sortMenuVisible, {
                      builder: this.SortMenu,
                      placement: Placement.Bottom,
                      popupColor: '#00000000',
                      enableArrow: false,
                      autoCancel: true,
                      width: EDITOR_MENU_WIDTH,
                      onStateChange: (event: PopupStateChangeParam) => { this.sortMenuVisible = event.isVisible; }
                    })
                }.width('100%').height(40).padding({ left: 12, right: 12 })
                  .backgroundColor('#22232A').borderRadius(9).margin({ top: 8 })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start).margin({ left: 16 })
            }.width('100%').alignItems(VerticalAlign.Top).padding({ left: 16, right: 16, top: 4, bottom: 8 })

            Row() {
              Column() {
                Text(Strings.get('allow_drop_down_refresh')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
                Text('关闭后该分组的下拉刷新不触发；仅对本地 TXT 生效')
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              UiSwitchControl({
                checked: this.state.enableRefresh,
                interactive: false,
                onChange: (enabled: boolean) => this.onIntent(groupEditorIntentSetRefresh(enabled))
              })
            }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onClick(() => this.onIntent(groupEditorIntentSetRefresh(!this.state.enableRefresh)))

            // 隐私分组（GroupEditSheet.kt:202-217）：标题与副标题照上游 private_group /
            // private_group_desc；关闭一个「原本就是隐私」的分组要先二次确认，
            // 因为关闭后本组书籍会重新出现在公开书架。
            // `canSetPrivate = group == null || group.groupId > 0`，内置分组不显示这一行。
            if (groupEditorCanSetPrivate(this.state)) {
              Row() {
                Column() {
                  Text(Strings.get('private_group')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
                  Text(Strings.get('private_group_desc'))
                    .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                UiSwitchControl({
                  checked: this.state.isPrivate,
                  interactive: false,
                  onChange: (enabled: boolean) => this.onIntent(groupEditorIntentSetPrivate(enabled))
                })
              }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
              .onClick(() => this.onIntent(groupEditorIntentSetPrivate(!this.state.isPrivate)))
            }

            // 标签匹配规则（上游 :221-247）：开关 + 多行输入框两件，没有复制/粘贴按钮。
            Row() {
              Column() {
                Text('标签匹配规则').fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
                Text(this.state.ruleEnabled ? '启用后分组将根据书籍标签自动匹配' : '关闭后分组为手动管理')
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              UiSwitchControl({
                checked: this.state.ruleEnabled,
                interactive: false,
                onChange: (enabled: boolean) => this.onIntent(groupEditorIntentSetRuleEnabled(enabled))
              })
            }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onClick(() => this.onIntent(groupEditorIntentSetRuleEnabled(!this.state.ruleEnabled)))

            if (this.state.ruleEnabled) {
              Column() {
                TextArea({ placeholder: Strings.get('tag_group_pattern'), text: this.state.rulePattern })
                  .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
                  .placeholderColor(this.themeColorTextTertiary)
                  .height(96).backgroundColor('#22232A').borderRadius(9).padding(10)
                  .width('100%')
                  .onChange((value: string) => this.onIntent(groupEditorIntentSetRulePattern(value)))
              }.width('100%').padding({ left: 16, right: 16, top: 4, bottom: 10 })
                .alignItems(HorizontalAlign.Start)
            }

            Column() {
              this.ConfirmDismissRow()
            }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
          }.width('100%')
        }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      }.width('100%').height('100%').backgroundColor('#17181E')

      // 删除确认（上游 `GroupDeleteAction` 里的 AppAlertDialog）：
      // title = 删除、text 随 isPrivate 二选一、确认/取消用 android.R.string.ok / cancel。
      if (this.isDeleteConfirmOpen()) {
        Stack({ alignContent: Alignment.Center }) {
          Column().width('100%').height('100%').backgroundColor('#52000000')
            .accessibilityLevel('no')
            .onClick(() => this.onIntent(groupEditorIntentCancelDelete()))
          AppAlertDialog({
            title: '删除',
            text: this.deleteConfirmText(),
            confirmText: '确认',
            dismissText: '取消',
            onConfirm: () => this.onIntent(groupEditorIntentConfirmDelete()),
            onDismiss: () => this.onIntent(groupEditorIntentCancelDelete())
          })
        }.width('100%').height('100%')
      }

      // 关闭隐私分组确认：浮在编辑面板之上（上游 GroupEditSheet.kt:301-311 是 AlertDialog）。
      if (this.state.showDisablePrivateConfirm) {
        Column() {
          this.DisablePrivateConfirm()
        }
        .width('100%').height('100%')
        .backgroundColor('#66000000')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }.width('100%').height('100%')
  }
}
