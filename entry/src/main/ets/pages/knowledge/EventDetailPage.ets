/**
 * 事件详情页，对齐上游 `ui/book/knowledge/BookEventDetailScreen.kt`（128 行）
 * 与 `BookEventDetailViewModel.kt`（175 行）。
 *
 * 上游形态：顶栏 `event_detail` + 返回 + 只有保存（**无删除**）；
 * 内容 `Column(padding h16/v12, spacedBy 12)`：角色名 → 章节标题 → 事件时间 → 事件内容（多行）。
 * `importance` 字段在 UI 里没有控件（契约保留，界面不画）。
 *
 * 与上游一致的关键逻辑（`save()`）：
 * 1. `content` 为空报「事件内容不能为空」；
 * 2. `characterName` 非空时先按名字查人物，查不到就**新建一条人物档案**再 upsert；
 * 3. `characterId` 取查到/新建的那条的 id（空串表示没有关联人物）。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { SPACE_12, SPACE_16, SPACE_24 } from '../../components/UiTokens';
import { KnowledgeEditFieldCard } from '../../components/knowledge/KnowledgeShared';
import {
  EventDetailUiState, emptyEventDetailUiState
} from '../../data/model/KnowledgeContract';
import {
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BookKnowledgeRepository, BookCharacterEvent, BookCharacterProfile
} from '../../data/repository/BookKnowledgeRepository';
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

  @State private uiState: EventDetailUiState = emptyEventDetailUiState('', '');
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const state: EventDetailUiState = emptyEventDetailUiState(this.bookUrl, this.eventId);
    state.isLoading = this.eventId.length > 0;
    this.uiState = state;
    if (this.eventId.length > 0) { this.load(); }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private copyState(): EventDetailUiState {
    const source: EventDetailUiState = this.uiState;
    const next: EventDetailUiState = emptyEventDetailUiState(source.bookUrl, source.eventId);
    next.isLoading = source.isLoading;
    next.isSaving = source.isSaving;
    next.characterName = source.characterName;
    next.chapterTitle = source.chapterTitle;
    next.eventTimeText = source.eventTimeText;
    next.content = source.content;
    next.importance = source.importance;
    return next;
  }

  /** 上游 `load()`：`getCharacterEvents(bookUrl, null, null, 200)` 找 id + 反查人物名。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.getCharacterEvents(context, this.bookUrl, undefined, undefined, 200)
      .then((events: BookCharacterEvent[]) => {
        const found: BookCharacterEvent | undefined =
          events.find((event: BookCharacterEvent): boolean => event.id === this.eventId);
        if (found === undefined) {
          this.toast(Strings.get('event_not_found'));
          const missing: EventDetailUiState = this.copyState();
          missing.isLoading = false;
          this.uiState = missing;
          return;
        }
        return appContainer().bookKnowledge.getCharacterProfiles(context, this.bookUrl, 200)
          .then((profiles: BookCharacterProfile[]) => {
            const owner: BookCharacterProfile | undefined =
              profiles.find((profile: BookCharacterProfile): boolean => profile.id === found.characterId);
            const next: EventDetailUiState = emptyEventDetailUiState(this.bookUrl, found.id);
            next.characterName = owner !== undefined ? owner.name : '';
            next.chapterTitle = found.chapterTitle;
            next.eventTimeText = found.eventTimeText;
            next.content = found.content;
            next.importance = found.importance;
            this.uiState = next;
          });
      })
      .catch(() => {
        const failed: EventDetailUiState = this.copyState();
        failed.isLoading = false;
        this.uiState = failed;
        this.toast('加载失败');
      });
  }

  private setField(field: string, value: string): void {
    const next: EventDetailUiState = this.copyState();
    if (field === 'characterName') { next.characterName = value; }
    else if (field === 'chapterTitle') { next.chapterTitle = value; }
    else if (field === 'eventTimeText') { next.eventTimeText = value; }
    else if (field === 'content') { next.content = value; }
    this.uiState = next;
  }

  /** 上游 `save()`：content 空报错；characterName 非空时按名字找/建人物再关联。 */
  private save(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const state: EventDetailUiState = this.uiState;
    const content: string = state.content.trim();
    if (content.length === 0) {
      this.toast(Strings.get('event_content_empty'));
      return;
    }
    const saving: EventDetailUiState = this.copyState();
    saving.isSaving = true;
    this.uiState = saving;
    const characterName: string = state.characterName.trim();
    const resolveOwner: Promise<string> = characterName.length === 0
      ? Promise.resolve('')
      : this.findOrCreateProfileId(characterName);
    resolveOwner
      .then((characterId: string) => {
        const now: number = Date.now();
        const event: BookCharacterEvent = {
          id: state.eventId.length > 0 ? state.eventId : EventDetailPage.newId(),
          bookUrl: this.bookUrl,
          characterId: characterId,
          chapterIndex: undefined,
          chapterTitle: state.chapterTitle.trim(),
          eventTimeText: state.eventTimeText.trim(),
          content: content,
          importance: state.importance,
          sourceTextHash: undefined,
          evidenceJson: '[]',
          source: BK_SOURCE_USER,
          confidence: 1,
          schemaVersion: 1,
          createdAt: now,
          updatedAt: now
        };
        return appContainer().bookKnowledge.upsertCharacterEvent(context, event)
          .then(() => event.id);
      })
      .then((eventId: string) => {
        const done: EventDetailUiState = this.copyState();
        done.isSaving = false;
        done.eventId = eventId;
        this.uiState = done;
        this.toast('已保存');
      })
      .catch(() => {
        const failed: EventDetailUiState = this.copyState();
        failed.isSaving = false;
        this.uiState = failed;
        this.toast('保存失败');
      });
  }

  /** 上游 `save()` 里那段「查不到就新建人物」：返回 characterId。 */
  private findOrCreateProfileId(name: string): Promise<string> {
    const context = this.ctx();
    if (context === undefined) { return Promise.resolve(''); }
    return appContainer().bookKnowledge.getCharacterProfile(context, this.bookUrl, name)
      .then((existing: BookCharacterProfile | undefined) => {
        if (existing !== undefined) { return existing.id; }
        const now: number = Date.now();
        const created: BookCharacterProfile = {
          id: EventDetailPage.newId(),
          bookUrl: this.bookUrl,
          name: name,
          aliasesJson: '[]',
          avatarUri: undefined,
          tagsJson: '[]',
          role: '',
          voiceGender: 'unknown',
          voiceAgeBand: 'unknown',
          personality: '',
          summary: '',
          status: BK_STATUS_ACTIVE,
          source: BK_SOURCE_USER,
          confidence: 1,
          schemaVersion: 1,
          createdAt: now,
          updatedAt: now
        };
        return appContainer().bookKnowledge.upsertCharacterProfile(context, created)
          .then(() => created.id);
      });
  }

  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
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
      accessibilityLabel: '保存',
      onSelect: () => this.save()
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
              label: '角色名',
              value: this.uiState.characterName,
              multiline: false,
              onValueChange: (value: string) => this.setField('characterName', value)
            })
            KnowledgeEditFieldCard({
              label: '章节标题',
              value: this.uiState.chapterTitle,
              multiline: false,
              onValueChange: (value: string) => this.setField('chapterTitle', value)
            })
            KnowledgeEditFieldCard({
              label: Strings.get('event_time_text'),
              value: this.uiState.eventTimeText,
              multiline: false,
              onValueChange: (value: string) => this.setField('eventTimeText', value)
            })
            KnowledgeEditFieldCard({
              label: Strings.get('event_content'),
              value: this.uiState.content,
              multiline: true,
              onValueChange: (value: string) => this.setField('content', value)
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
