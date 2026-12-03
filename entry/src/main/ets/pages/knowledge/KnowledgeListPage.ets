/**
 * 世界知识列表页，对齐上游 `ui/book/knowledge/BookKnowledgeListScreen.kt`（170 行）
 * 与 `BookKnowledgeListViewModel.kt`（100 行）。
 *
 * 上游形态：顶栏 `knowledge_list` + 返回（**无 actions、无 tab**）、右下角 FAB 新增、
 * `LazyColumn(spacedBy 8, bottom 120dp)`、空态在 `padding(top 64)` 居中、卡片是
 * `GlassCard(surfaceContainerLow)` + 标题（空则「标题」）+ 摘要（空则「内容」，maxLines 2）。
 *
 * 与上游一致的细节：`load()` 用 `searchKnowledgeEntries(bookUrl, "", typeFilter, null, 50)`，
 * 摘要取 `content.take(100)`；点卡片与 FAB 都跳详情（FAB 传空 entryId 表示新建）。
 */
import { AppTopBar, TopBarBackButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { SPACE_12, SPACE_16, SPACE_8 } from '../../components/UiTokens';
import { BODY_SMALL, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_EMPTY_TOP, KNOWLEDGE_LIST_BOTTOM
} from '../../components/knowledge/KnowledgeShared';
import { KnowledgeEntryUi, KnowledgeListUiState, emptyKnowledgeListUiState } from '../../data/KnowledgeContract';
import { BookKnowledgeRepository, BookKnowledgeEntry } from '../../data/BookKnowledgeRepository';
import { appContainer } from '../../di/AppContainer';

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

  @State private uiState: KnowledgeListUiState = emptyKnowledgeListUiState('');
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.uiState = emptyKnowledgeListUiState(this.bookUrl);
    this.load();
  }

  onPageShow(): void {
    this.load();
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private copyState(): KnowledgeListUiState {
    const source: KnowledgeListUiState = this.uiState;
    const next: KnowledgeListUiState = emptyKnowledgeListUiState(source.bookUrl);
    next.isLoading = source.isLoading;
    next.typeFilter = source.typeFilter;
    next.entries = source.entries.slice();
    return next;
  }

  /** 上游 `load()`：`searchKnowledgeEntries(bookUrl, "", typeFilter, null, 50)` + 摘要 `content.take(100)`。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.searchKnowledgeEntries(context, this.bookUrl, '', undefined, undefined, 50)
      .then((entries: BookKnowledgeEntry[]) => {
        const next: KnowledgeListUiState = this.copyState();
        next.isLoading = false;
        next.entries = entries.map((entry: BookKnowledgeEntry): KnowledgeEntryUi => {
          return {
            id: entry.id,
            type: entry.type,
            title: entry.title,
            summary: entry.content.slice(0, 100),
            source: entry.source
          };
        });
        this.uiState = next;
      })
      .catch(() => {
        const failed: KnowledgeListUiState = this.copyState();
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
    .onClick(() => this.onOpenEntry(entry.id))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: '知识列表',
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
                  Text('还没有知识条目').fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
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
        fabAccessibilityText: '新增知识',
        onFabClick: () => this.onOpenEntry('')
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
