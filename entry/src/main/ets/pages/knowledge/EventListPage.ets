/**
 * 事件列表页，对齐上游 `ui/book/knowledge/BookEventListScreen.kt`（175 行）
 * 与 `BookEventListViewModel.kt`（98 行）。
 *
 * 上游形态：顶栏 `event_list` + 返回（**无 actions、无 tab**）、右下角 FAB 新增、
 * `LazyColumn(spacedBy 8, bottom 120dp)`、空态 `padding(top 64)` 居中、
 * 卡片 `EventEntryCard`：首行 `角色名 · 章节标题 · 事件时间`（全空则「事件详情」），
 * 次行 `content`（空则「事件内容」，bodySmall/onSurfaceVariant，maxLines 2）。
 */
import { AppTopBar, TopBarBackButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { SPACE_12, SPACE_16, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, BODY_SMALL, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_EMPTY_TOP, KNOWLEDGE_LIST_BOTTOM
} from '../../components/knowledge/KnowledgeShared';
import {
  EventListEffect, EventListItemUi, EventListUiState,
  emptyEventListUiState, eventListIntentAddEvent, eventListIntentOpenEvent
} from '../../domain/contract/BookEventListContract';
import { BookEventListViewModel } from '../../viewmodel/BookEventListViewModel';
import { eventHeaderText } from '../../data/model/KnowledgeContract';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

@Component
export struct EventListPage {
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
  onOpenEvent: (eventId: string) => void = (_eventId: string) => {};
  /** Toast（上游 `context.toastOnUi(effect.message)`）。 */
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: EventListUiState = emptyEventListUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();
  private model: BookEventListViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    const model = new BookEventListViewModel();
    model.bindStateSink((state: EventListUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: EventListEffect): void => {
      if (effect.kind === 'OpenEventDetail') {
        this.onOpenEvent(effect.eventId);
        return;
      }
      if (effect.kind === 'ShowToast') {
        this.onToast(effect.message);
      }
    });
    this.model = model;
    model.initialize(context, this.bookUrl, appContainer().bookKnowledge);
  }

  /** 上游 `DisposableEffect` 里的 `ON_RESUME → onRefresh()`。 */
  onPageShow(): void {
    const model = this.model;
    if (model !== undefined) {
      model.refresh();
    }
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

  /** 上游 `EventEntryCard`。 */
  @Builder
  eventCard(entry: EventListItemUi) {
    Column({ space: 4 }) {
      Text(eventHeaderText(entry.characterName, entry.chapterTitle, entry.eventTimeText))
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
      Text(entry.content.length > 0 ? entry.content : Strings.get('event_content'))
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
      if (model !== undefined) {
        model.onIntent(eventListIntentOpenEvent(entry.id));
      }
    })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('event_list'),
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
                  Text(Strings.get('event_empty_hint')).fontSize(BODY_MEDIUM)
                    .fontColor(this.themeColorOnSurfaceVariant)
                }
                .width('100%')
                .padding({ top: KNOWLEDGE_EMPTY_TOP })
                .alignItems(HorizontalAlign.Center)
              }
            } else {
              ForEach(this.uiState.entries, (entry: EventListItemUi) => {
                ListItem() { this.eventCard(entry) }
              }, (entry: EventListItemUi) => entry.id)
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
        fabAccessibilityText: Strings.get('add_event'),
        onFabClick: () => {
          const model = this.model;
          if (model !== undefined) {
            model.onIntent(eventListIntentAddEvent());
          }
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
