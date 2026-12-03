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
  EventListItemUi, EventListUiState, emptyEventListUiState, eventHeaderText, eventListItemsOf
} from '../../data/KnowledgeContract';
import { BookKnowledgeRepository, BookCharacterEvent, BookCharacterProfile } from '../../data/BookKnowledgeRepository';
import { appContainer } from '../../di/AppContainer';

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

  @State private uiState: EventListUiState = emptyEventListUiState('');
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.uiState = emptyEventListUiState(this.bookUrl);
    this.load();
  }

  onPageShow(): void {
    this.load();
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private copyState(): EventListUiState {
    const source: EventListUiState = this.uiState;
    const next: EventListUiState = emptyEventListUiState(source.bookUrl);
    next.isLoading = source.isLoading;
    next.entries = source.entries.slice();
    return next;
  }

  /** 上游 `load()`：`getCharacterEvents(bookUrl, null, null, 200)` + 反查人物名。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.getCharacterEvents(context, this.bookUrl, undefined, undefined, 200)
      .then((events: BookCharacterEvent[]) => {
        return appContainer().bookKnowledge.getCharacterProfiles(context, this.bookUrl, 200)
          .then((profiles: BookCharacterProfile[]) => {
            const next: EventListUiState = this.copyState();
            next.isLoading = false;
            next.entries = eventListItemsOf(events, profiles);
            this.uiState = next;
          });
      })
      .catch(() => {
        const failed: EventListUiState = this.copyState();
        failed.isLoading = false;
        this.uiState = failed;
      });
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
      Text(entry.content.length > 0 ? entry.content : '事件内容')
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .padding(KNOWLEDGE_CARD_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.onOpenEvent(entry.id))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: '事件列表',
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
                  Text('还没有剧情事件').fontSize(BODY_MEDIUM)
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
        fabAccessibilityText: '新增事件',
        onFabClick: () => this.onOpenEvent('')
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
