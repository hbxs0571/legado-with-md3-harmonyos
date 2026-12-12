/**
 * 事件详情页，对齐上游 `ui/book/knowledge/BookEventDetailScreen.kt`（128 行）
 * 与 `BookEventDetailViewModel.kt`（175 行）。
 *
 * 上游形态：顶栏 `event_detail` + 返回 + 只有保存（**无删除**）；
 * 内容 `Column(padding h16/v12, spacedBy 12)`：角色名 → 章节标题 → 事件时间 → 事件内容（多行）。
 * `importance` 字段在 UI 里没有控件（契约保留，界面不画）。
 *
 * 本页是纯 UI：业务状态与保存逻辑全在 `BookEventDetailViewModel`，
 * 页面只持容器引用、把用户动作折成 `EventDetailIntent`、把 effect 交给宿主 toast。
 * 与同目录 `EventListPage` 的形态一致（容器在 `aboutToAppear` 建、`aboutToDisappear` 释放）。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { SPACE_12, SPACE_16, SPACE_24 } from '../../components/UiTokens';
import { KnowledgeEditFieldCard } from '../../components/knowledge/KnowledgeShared';
import {
  EventDetailEffect, EventDetailIntent, EventDetailUiState,
  emptyEventDetailUiState, eventDetailIntentSave,
  eventDetailIntentSetChapterTitle, eventDetailIntentSetCharacterName,
  eventDetailIntentSetContent, eventDetailIntentSetEventTimeText
} from '../../domain/contract/BookEventListContract';
import { BookEventDetailViewModel } from '../../viewmodel/BookEventDetailViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

@Component
export struct EventDetailPage {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  @Prop bookUrl: string = '';
  /** 事件 id；空串表示新建。 */
  @Prop eventId: string = '';
  onBack: () => void = () => {};
  /** Toast（上游 `context.toastOnUi(effect.message)`）。 */
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: EventDetailUiState = emptyEventDetailUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();
  private model: BookEventDetailViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const model = new BookEventDetailViewModel();
    model.bindStateSink((state: EventDetailUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: EventDetailEffect): void => {
      if (effect.message.length > 0) {
        this.onToast(effect.message);
      }
    });
    this.model = model;
    // 上游 `MainIntent` 传 `eventId: String?`，空串即新建。
    const id: string | undefined = this.eventId.length > 0 ? this.eventId : undefined;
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

  private dispatch(intent: EventDetailIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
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

  /** 上游只有保存一个 action（事件详情无删除）。 */
  @Builder
  topActions() {
    TopBarButton({
      icon: 'profileSave',
      showDivider: false,
      accessibilityLabel: Strings.get('save'),
      onSelect: () => this.dispatch(eventDetailIntentSave())
    })
  }

  build() {
    Column() {
      AppTopBar({
        title: Strings.get('event_detail'),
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
            KnowledgeEditFieldCard({
              label: Strings.get('event_character_name'),
              value: this.uiState.characterName,
              multiline: false,
              onValueChange: (value: string) => this.dispatch(eventDetailIntentSetCharacterName(value))
            })
            KnowledgeEditFieldCard({
              label: Strings.get('event_chapter_title'),
              value: this.uiState.chapterTitle,
              multiline: false,
              onValueChange: (value: string) => this.dispatch(eventDetailIntentSetChapterTitle(value))
            })
            KnowledgeEditFieldCard({
              label: Strings.get('event_time_text'),
              value: this.uiState.eventTimeText,
              multiline: false,
              onValueChange: (value: string) => this.dispatch(eventDetailIntentSetEventTimeText(value))
            })
            KnowledgeEditFieldCard({
              label: Strings.get('event_content'),
              value: this.uiState.content,
              multiline: true,
              onValueChange: (value: string) => this.dispatch(eventDetailIntentSetContent(value))
            })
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
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
