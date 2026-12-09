/**
 * 世界知识列表页，对齐上游 `ui/book/knowledge/BookKnowledgeListScreen.kt`（170 行）
 * 与 `BookKnowledgeListViewModel.kt`（100 行）。
 *
 * 上游形态：顶栏 `knowledge_list` + 返回（**无 actions、无 tab**）、右下角 FAB 新增、
 * `LazyColumn(spacedBy 8, bottom 120dp)`、空态在 `padding(top 64)` 居中、卡片是
 * `GlassCard(surfaceContainerLow)` + 标题（空则「标题」）+ 摘要（空则「内容」，maxLines 2）。
 *
 * 页面只管画：取数与状态归 `BookKnowledgeListViewModel`（上游 `load()` 的
 * `searchKnowledgeEntries(bookUrl, "", typeFilter, null, 50)` 与摘要 `content.take(100)`
 * 都在容器里）。Effect 两支：`OpenKnowledgeDetail` 跳详情、`ShowToast` 弹提示。
 */
import { AppTopBar, TopBarBackButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { SPACE_12, SPACE_16, SPACE_8 } from '../../components/UiTokens';
import { BODY_SMALL, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_EMPTY_TOP, KNOWLEDGE_LIST_BOTTOM
} from '../../components/knowledge/KnowledgeShared';
import {
  KnowledgeEntryUi, KnowledgeListEffect, KnowledgeListUiState,
  emptyKnowledgeListUiState, knowledgeListIntentAddEntry, knowledgeListIntentOpenEntry
} from '../../domain/contract/BookKnowledgeListContract';
import { BookKnowledgeListViewModel } from '../../viewmodel/BookKnowledgeListViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

@Component
export struct KnowledgeListPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  @Prop bookUrl: string = '';
  onBack: () => void = () => {};
  /** 打开详情；空串表示新建。 */
  onOpenEntry: (entryId: string) => void = (_entryId: string) => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: KnowledgeListUiState = emptyKnowledgeListUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();
  private model: BookKnowledgeListViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || context === null) { return; }
    const model = new BookKnowledgeListViewModel();
    model.bindStateSink((state: KnowledgeListUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: KnowledgeListEffect): void => {
      this.onEffect(effect);
    });
    this.model = model;
    model.initialize(context, this.bookUrl, appContainer().bookKnowledge);
  }

  onPageShow(): void {
    const model = this.model;
    if (model !== undefined) { model.refresh(); }
  }

  aboutToDisappear(): void {
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
      this.model = undefined;
    }
  }

  /** 上游 `LaunchedEffect(effects)` 的两支。 */
  private onEffect(effect: KnowledgeListEffect): void {
    if (effect.kind === 'OpenKnowledgeDetail') {
      const entryId: string | undefined = effect.entryId;
      this.onOpenEntry(entryId === undefined ? '' : entryId);
      return;
    }
    if (effect.kind === 'ShowToast') {
      this.onToast(effect.message);
    }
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

  /** 上游 `KnowledgeEntryCard`。 */
  @Builder
  entryCard(entry: KnowledgeEntryUi) {
    Column({ space: 4 }) {
      Text(entry.title.length > 0 ? entry.title : '标题')
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
      Text(entry.summary.length > 0 ? entry.summary : '内容')
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .padding(KNOWLEDGE_CARD_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      const model = this.model;
      if (model !== undefined) { model.onIntent(knowledgeListIntentOpenEntry(entry.id)); }
    })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('knowledge_list'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() }
        })

        if (this.uiState.isLoading && this.uiState.entries.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          List({ space: SPACE_8, scroller: this.scroller }) {
            if (this.uiState.entries.length === 0) {
              ListItem() {
                Column() {
                  Text(Strings.get('knowledge_empty_hint')).fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                }
                .width('100%')
                .padding({ top: KNOWLEDGE_EMPTY_TOP })
                .alignItems(HorizontalAlign.Center)
              }
            } else {
              ForEach(this.uiState.entries, (entry: KnowledgeEntryUi) => {
                ListItem() { this.entryCard(entry) }
              }, (entry: KnowledgeEntryUi) => entry.id)
            }
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12 })
          .contentEndOffset(KNOWLEDGE_LIST_BOTTOM)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      AppFab({
        icon: 'add',
        fabAccessibilityText: Strings.get('add_knowledge_entry'),
        onFabClick: () => {
          const model = this.model;
          if (model !== undefined) { model.onIntent(knowledgeListIntentAddEntry()); }
        }
      })
        .margin({ right: SPACE_16, bottom: SPACE_16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
