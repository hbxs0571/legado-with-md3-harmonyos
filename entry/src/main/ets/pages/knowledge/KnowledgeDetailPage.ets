/**
 * 世界知识详情页，对齐上游 `ui/book/knowledge/BookKnowledgeDetailScreen.kt`（230 行）
 * 与 `BookKnowledgeDetailViewModel.kt`（208 行）。
 *
 * 上游形态：顶栏 `knowledge_detail` + `actions = { if (entryId != null) 删除; 保存 }`；
 * 内容 `Column(padding h16/v12, spacedBy 12)`：
 * 类型选择器（下拉八项）→ 标题 → 关键词标签 → 内容（多行）→ 起始章节 / 结束章节（并排）。
 *
 * 与上游一致：`priority` 字段在 UI 里**没有控件**（契约保留，界面不画）；
 * `keywordInput` 由 `KnowledgeFlowTagEditor` 自己维护输入态，本页只在提交时发 `AddKeyword`。
 *
 * 本页是纯 UI：业务状态与保存/删除逻辑全在 `BookKnowledgeDetailViewModel`，
 * 页面只持容器引用、把用户动作折成 `KnowledgeDetailIntent`、把 effect 交给宿主。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppGlyph } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { UiMenuPanel, UiMenuItem } from '../../components/UiMenu';
import { SPACE_12, SPACE_16, SPACE_24, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, TITLE_MEDIUM } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KnowledgeEditFieldCard, KnowledgeFlowTagEditor
} from '../../components/knowledge/KnowledgeShared';
import {
  BK_TYPE_FACTION, BK_TYPE_LOCATION, BK_TYPE_OBJECT, BK_TYPE_STYLE, BK_TYPE_TERMINOLOGY,
  BK_TYPE_THEME, BK_TYPE_TIMELINE, BK_TYPE_WORLD_RULE
} from '../../data/repository/BookKnowledgeRepository';
import {
  KnowledgeDetailEffect, KnowledgeDetailIntent, KnowledgeDetailUiState,
  emptyKnowledgeDetailUiState, knowledgeDetailIntentAddKeyword, knowledgeDetailIntentDelete,
  knowledgeDetailIntentRemoveKeyword, knowledgeDetailIntentSave, knowledgeDetailIntentSetContent,
  knowledgeDetailIntentSetScopeEnd, knowledgeDetailIntentSetScopeStart, knowledgeDetailIntentSetTitle,
  knowledgeDetailIntentSetType
} from '../../domain/contract/BookKnowledgeListContract';
import { BookKnowledgeDetailViewModel } from '../../viewmodel/BookKnowledgeDetailViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 类型下拉的取值，顺序照上游 `KNOWLEDGE_TYPE_LABELS`（`BookKnowledgeDetailScreen.kt:48-57`）。 */
const TYPE_VALUES: string[] = [
  BK_TYPE_WORLD_RULE, BK_TYPE_LOCATION, BK_TYPE_FACTION, BK_TYPE_OBJECT,
  BK_TYPE_TERMINOLOGY, BK_TYPE_TIMELINE, BK_TYPE_STYLE, BK_TYPE_THEME
];
/** 上游八项对应 `R.string.knowledge_type_*`。 */
const TYPE_LABEL_KEYS: string[] = [
  'knowledge_type_world_rule', 'knowledge_type_location', 'knowledge_type_faction',
  'knowledge_type_object', 'knowledge_type_terminology', 'knowledge_type_timeline',
  'knowledge_type_style', 'knowledge_type_theme'
];
/** 类型下拉面板宽度（本地 `UiMenuPanel` 默认 260）。 */
const TYPE_MENU_WIDTH: number = 260;

@Component
export struct KnowledgeDetailPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  @Prop bookUrl: string = '';
  /** 知识条目 id；空串表示新建。 */
  @Prop entryId: string = '';
  onBack: () => void = () => {};
  /** Toast（上游 `context.toastOnUi(effect.message)`）。 */
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: KnowledgeDetailUiState = emptyKnowledgeDetailUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  @State private showDeleteDialog: boolean = false;
  @State private typeMenuVisible: boolean = false;

  private scroller: Scroller = new Scroller();
  private model: BookKnowledgeDetailViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const model = new BookKnowledgeDetailViewModel();
    model.bindStateSink((state: KnowledgeDetailUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: KnowledgeDetailEffect): void => {
      if (effect.kind === 'NavigateBack') {
        this.onBack();
        return;
      }
      if (effect.message.length > 0) {
        this.onToast(effect.message);
      }
    });
    // 上游 `NavigateBack` 是 effect，页面收到就返回；容器也留了 finish 通道，
    // 这里挂同一动作，保证两条路都落到 onBack（幂等，重复调用无副作用）。
    model.bindFinishAction(() => this.onBack());
    this.model = model;
    const id: string | undefined = this.entryId.length > 0 ? this.entryId : undefined;
    model.initialize(context, this.bookUrl, id, appContainer().bookKnowledge);
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private dispatch(intent: KnowledgeDetailIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  private typeLabel(): string {
    const index: number = TYPE_VALUES.indexOf(this.uiState.type);
    if (index < 0) { return '—'; }
    return Strings.get(TYPE_LABEL_KEYS[index]);
  }

  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const next: number = Math.min(1, Math.max(0, offset / limit));
    if (Math.abs(next - this.headerFraction) > 0.001) { this.headerFraction = next; }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) { this.collapsedHeader = shouldCollapse; }
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  /** 上游 `actions = { if (entryId != null) Delete; Save }`。 */
  @Builder
  topActions() {
    Row() {
      if (this.uiState.entryId !== undefined && this.uiState.entryId.length > 0) {
        TopBarButton({
          icon: 'delete',
          showDivider: false,
          accessibilityLabel: Strings.get('delete'),
          onSelect: () => { this.showDeleteDialog = true; }
        })
      }
      TopBarButton({
        icon: 'profileSave',
        showDivider: false,
        accessibilityLabel: Strings.get('save'),
        onSelect: () => this.dispatch(knowledgeDetailIntentSave())
      })
    }
  }

  /** 上游 `KnowledgeTypeSelector`：标题「类型」+ 下拉卡（值 + 八项菜单）。 */
  @Builder
  typeSelector() {
    Column({ space: SPACE_8 }) {
      Text(Strings.get('knowledge_type')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.typeLabel()).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width('100%')
      .padding(KNOWLEDGE_CARD_PADDING)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.typeMenuVisible = true; })
      .bindPopup(this.typeMenuVisible, {
        builder: () => { this.typeMenu() },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: TYPE_MENU_WIDTH,
        onStateChange: (event) => {
          if (!event.isVisible) { this.typeMenuVisible = false; }
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  typeMenu() {
    UiMenuPanel({
      items: this.typeMenuItems(),
      panelWidth: TYPE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.dispatch(knowledgeDetailIntentSetType(key));
        this.typeMenuVisible = false;
      }
    })
  }

  private typeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const selected: string = this.uiState.type;
    for (let index = 0; index < TYPE_VALUES.length; index++) {
      items.push({
        key: TYPE_VALUES[index],
        title: Strings.get(TYPE_LABEL_KEYS[index]),
        selected: TYPE_VALUES[index] === selected
      });
    }
    return items;
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: Strings.get('knowledge_detail'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.uiState.isLoading) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          Scroll(this.scroller) {
            Column({ space: SPACE_12 }) {
              this.typeSelector()

              KnowledgeEditFieldCard({
                label: Strings.get('knowledge_title'),
                value: this.uiState.title,
                multiline: false,
                onValueChange: (value: string) => this.dispatch(knowledgeDetailIntentSetTitle(value))
              })

              KnowledgeFlowTagEditor({
                title: Strings.get('knowledge_keywords'),
                tags: this.uiState.keywords,
                showCloseIcon: false,
                onAddTag: (tag: string) => this.dispatch(knowledgeDetailIntentAddKeyword(tag)),
                onRemoveTag: (index: number) => this.dispatch(knowledgeDetailIntentRemoveKeyword(index))
              })

              KnowledgeEditFieldCard({
                label: Strings.get('knowledge_content'),
                value: this.uiState.content,
                multiline: true,
                onValueChange: (value: string) => this.dispatch(knowledgeDetailIntentSetContent(value))
              })

              Row({ space: SPACE_12 }) {
                Column() {
                  KnowledgeEditFieldCard({
                    label: Strings.get('knowledge_scope_start'),
                    value: this.uiState.scopeStartChapter,
                    multiline: false,
                    onValueChange: (value: string) =>
                      this.dispatch(knowledgeDetailIntentSetScopeStart(value))
                  })
                }.layoutWeight(1)
                Column() {
                  KnowledgeEditFieldCard({
                    label: Strings.get('knowledge_scope_end'),
                    value: this.uiState.scopeEndChapter,
                    multiline: false,
                    onValueChange: (value: string) =>
                      this.dispatch(knowledgeDetailIntentSetScopeEnd(value))
                  })
                }.layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
            }
            .width('100%')
            .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12, bottom: SPACE_24 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      if (this.showDeleteDialog) {
        Column() {
          AppAlertDialog({
            title: Strings.get('delete'),
            text: Strings.get('sure_delete'),
            confirmText: Strings.get('delete'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => {
              this.showDeleteDialog = false;
              this.dispatch(knowledgeDetailIntentDelete());
            },
            onDismiss: () => { this.showDeleteDialog = false; }
          })
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorScrim)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
