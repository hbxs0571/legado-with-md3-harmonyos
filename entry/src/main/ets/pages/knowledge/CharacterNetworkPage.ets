/**
 * 关系网页，对齐上游 `ui/book/knowledge/BookCharacterNetworkScreen.kt`（423 行）
 * 与 `BookCharacterNetworkViewModel.kt`（288 行）。
 *
 * 结构（上游 `LazyColumn(spacedBy 12, bottom 120dp)` 四段）：
 * 1. `CharacterNodeStrip`：标题「人物」+ 空态提示 / 横向人物 chip 列表（点击进详情）；
 * 2. `AddRelationCard`：关系方 / 对象 / 关系类型 / 态度 / 关系摘要 五个输入 + 新增按钮；
 * 3. 标题「人物关系」；
 * 4. 空态提示 / 每个关系一张 `RelationEditorCard`（顶栏 保存 + 删除，三个输入）。
 *
 * 与上游一致的细节：
 * - 进入页面与回到前台都重载（上游 `ON_RESUME -> onRefresh()`）；
 * - `addRelation` 先 trim 两个名字，任一为空报「请填写关系双方」；成功清空五个输入并重载；
 * - `saveRelation` 取库里那条原始记录改写三个字段后 upsert；
 * - `toEditorUi` 里找不到名字时显示「已删除人物」。
 */
import { AppTopBar, TopBarBackButton } from '../../components/TopBar';
import { AppGlyph, AppGlyphName } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import {
  BODY_MEDIUM, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL
} from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_PADDING, KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_LIST_BOTTOM
} from '../../components/knowledge/KnowledgeShared';
import {
  CharacterNetworkUiState, CharacterNodeUi, CharacterRelationEditorUi,
  emptyCharacterNetworkUiState
} from '../../data/model/KnowledgeContract';
import {
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BookKnowledgeRepository, BookCharacterProfile, BookCharacterRelation
} from '../../data/repository/BookKnowledgeRepository';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 人物 chip 上的头像边长（上游 `Modifier.size(32.dp)`）。 */
const NODE_AVATAR_SIZE: number = 32;
/** 关系卡右上角两个小按钮的边长。 */
const SMALL_BUTTON_SIZE: number = 36;

@Component
export struct CharacterNetworkPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 书籍标识。 */
  @Prop bookUrl: string = '';
  /** 返回上一页。 */
  onBack: () => void = () => {};
  /** 打开某个人物的详情页。 */
  onOpenCharacterDetail: (characterId: string) => void = (_characterId: string) => {};

  @State private uiState: CharacterNetworkUiState = emptyCharacterNetworkUiState('');
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  /** 待删除的关系 id；空串表示没开删除框。 */
  @State private pendingDeleteRelationId: string = '';

  private scroller: Scroller = new Scroller();
  /** 库里原始关系（上游 `relationMap`），保存时按 id 取原记录改写。 */
  private relationMap: Map<string, BookCharacterRelation> = new Map<string, BookCharacterRelation>();
  /** 库里人物（上游 `profileMap`），用于建名字映射与「找不到就新建」。 */
  private profileMap: Map<string, BookCharacterProfile> = new Map<string, BookCharacterProfile>();

  aboutToAppear(): void {
    const state: CharacterNetworkUiState = emptyCharacterNetworkUiState(this.bookUrl);
    this.uiState = state;
    this.load();
  }

  onPageShow(): void {
    // 上游 `DisposableEffect(lifecycleOwner, onRefresh)`：回前台重刷。
    this.load();
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private copyState(): CharacterNetworkUiState {
    const source: CharacterNetworkUiState = this.uiState;
    const next: CharacterNetworkUiState = emptyCharacterNetworkUiState(source.bookUrl);
    next.isLoading = source.isLoading;
    next.isSaving = source.isSaving;
    next.characters = source.characters.slice();
    next.relations = source.relations.slice();
    next.newFromName = source.newFromName;
    next.newToName = source.newToName;
    next.newRelationType = source.newRelationType;
    next.newSummary = source.newSummary;
    next.newAttitude = source.newAttitude;
    return next;
  }

  /** 上游 `load()`：profiles(120) + relations(200)，建两张 map 再映射成 UI 结构。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.getCharacterProfiles(context, this.bookUrl, 120)
      .then((profiles: BookCharacterProfile[]) => {
        return appContainer().bookKnowledge.getBookCharacterRelations(context, this.bookUrl, 200)
          .then((relations: BookCharacterRelation[]) => {
            this.profileMap = new Map<string, BookCharacterProfile>();
            for (const profile of profiles) { this.profileMap.set(profile.id, profile); }
            this.relationMap = new Map<string, BookCharacterRelation>();
            for (const relation of relations) { this.relationMap.set(relation.id, relation); }
            const next: CharacterNetworkUiState = this.copyState();
            next.isLoading = false;
            next.characters = profiles.map((profile: BookCharacterProfile): CharacterNodeUi => {
              return {
                id: profile.id,
                name: profile.name,
                avatarUri: profile.avatarUri ?? '',
                summary: profile.summary
              };
            });
            next.relations = relations.map((relation: BookCharacterRelation): CharacterRelationEditorUi => {
              return this.toEditorUi(relation);
            });
            this.uiState = next;
          });
      })
      .catch(() => {
        const failed: CharacterNetworkUiState = this.copyState();
        failed.isLoading = false;
        this.uiState = failed;
        this.toast(Strings.get('relation_network_load_failed'));
      });
  }

  /** 上游 `BookCharacterRelation.toEditorUi()`：名字查不到时显示「已删除人物」。 */
  private toEditorUi(relation: BookCharacterRelation): CharacterRelationEditorUi {
    const from: BookCharacterProfile | undefined = this.profileMap.get(relation.fromCharacterId);
    const to: BookCharacterProfile | undefined = this.profileMap.get(relation.toCharacterId);
    return {
      id: relation.id,
      fromCharacterId: relation.fromCharacterId,
      toCharacterId: relation.toCharacterId,
      fromName: from !== undefined ? from.name : '已删除人物',
      toName: to !== undefined ? to.name : '已删除人物',
      relationType: relation.relationType,
      summary: relation.summary,
      attitude: relation.attitude
    };
  }

  private setNewField(field: string, value: string): void {
    const next: CharacterNetworkUiState = this.copyState();
    if (field === 'from') { next.newFromName = value; }
    else if (field === 'to') { next.newToName = value; }
    else if (field === 'type') { next.newRelationType = value; }
    else if (field === 'attitude') { next.newAttitude = value; }
    else if (field === 'summary') { next.newSummary = value; }
    this.uiState = next;
  }

  /** 上游 `updateRelation(relationId, transform)`：就地改一条。 */
  private setRelationField(relationId: string, field: string, value: string): void {
    const next: CharacterNetworkUiState = this.copyState();
    next.relations = next.relations.map((relation: CharacterRelationEditorUi): CharacterRelationEditorUi => {
      if (relation.id !== relationId) { return relation; }
      const changed: CharacterRelationEditorUi = {
        id: relation.id,
        fromCharacterId: relation.fromCharacterId,
        toCharacterId: relation.toCharacterId,
        fromName: relation.fromName,
        toName: relation.toName,
        relationType: relation.relationType,
        summary: relation.summary,
        attitude: relation.attitude
      };
      if (field === 'type') { changed.relationType = value; }
      else if (field === 'attitude') { changed.attitude = value; }
      else if (field === 'summary') { changed.summary = value; }
      return changed;
    });
    this.uiState = next;
  }

  /** 上游 `findOrCreateProfile(name)`：先查内存、再查库、都没有就新建一条。 */
  private async findOrCreateProfile(name: string): Promise<BookCharacterProfile | undefined> {
    const context = this.ctx();
    if (context === undefined) { return undefined; }
    for (const profile of this.profileMap.values()) {
      if (profile.name === name) { return profile; }
    }
    const existing: BookCharacterProfile | undefined =
      await appContainer().bookKnowledge.getCharacterProfile(context, this.bookUrl, name);
    if (existing !== undefined) {
      this.profileMap.set(existing.id, existing);
      return existing;
    }
    const now: number = Date.now();
    const created: BookCharacterProfile = {
      id: CharacterNetworkPage.newId(),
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
    await appContainer().bookKnowledge.upsertCharacterProfile(context, created);
    this.profileMap.set(created.id, created);
    return created;
  }

  /** 上游 `addRelation()`。 */
  private addRelation(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const state: CharacterNetworkUiState = this.uiState;
    const fromName: string = state.newFromName.trim();
    const toName: string = state.newToName.trim();
    if (fromName.length === 0 || toName.length === 0) {
      this.toast(Strings.get('relation_fill_both'));
      return;
    }
    const saving: CharacterNetworkUiState = this.copyState();
    saving.isSaving = true;
    this.uiState = saving;
    this.findOrCreateProfile(fromName)
      .then((fromProfile: BookCharacterProfile | undefined) => {
        if (fromProfile === undefined) { return Promise.reject(new Error('missing from')); }
        return this.findOrCreateProfile(toName)
          .then((toProfile: BookCharacterProfile | undefined) => {
            if (toProfile === undefined) { return Promise.reject(new Error('missing to')); }
            const now: number = Date.now();
            const relation: BookCharacterRelation = {
              id: CharacterNetworkPage.newId(),
              bookUrl: this.bookUrl,
              fromCharacterId: fromProfile.id,
              toCharacterId: toProfile.id,
              relationType: state.newRelationType.trim(),
              summary: state.newSummary.trim(),
              attitude: state.newAttitude.trim(),
              evidenceJson: '[]',
              chapterIndex: undefined,
              status: BK_STATUS_ACTIVE,
              source: BK_SOURCE_USER,
              confidence: 1,
              schemaVersion: 1,
              createdAt: now,
              updatedAt: now
            };
            return appContainer().bookKnowledge.upsertCharacterRelation(context, relation);
          });
      })
      .then(() => {
        const done: CharacterNetworkUiState = this.copyState();
        done.isSaving = false;
        done.newFromName = '';
        done.newToName = '';
        done.newRelationType = '';
        done.newSummary = '';
        done.newAttitude = '';
        this.uiState = done;
        this.toast(Strings.get('relation_added'));
        this.load();
      })
      .catch(() => {
        const failed: CharacterNetworkUiState = this.copyState();
        failed.isSaving = false;
        this.uiState = failed;
        this.toast(Strings.get('relation_add_failed'));
      });
  }

  /** 上游 `saveRelation(relationId)`：取库里那条原始记录改写三字段。 */
  private saveRelation(relationId: string): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const editor: CharacterRelationEditorUi | undefined =
      this.uiState.relations.find((item: CharacterRelationEditorUi): boolean => item.id === relationId);
    const existing: BookCharacterRelation | undefined = this.relationMap.get(relationId);
    if (editor === undefined || existing === undefined) { return; }
    const saving: CharacterNetworkUiState = this.copyState();
    saving.isSaving = true;
    this.uiState = saving;
    const relation: BookCharacterRelation = {
      id: existing.id,
      bookUrl: existing.bookUrl,
      fromCharacterId: existing.fromCharacterId,
      toCharacterId: existing.toCharacterId,
      relationType: editor.relationType.trim(),
      summary: editor.summary.trim(),
      attitude: editor.attitude.trim(),
      evidenceJson: existing.evidenceJson,
      chapterIndex: existing.chapterIndex,
      status: existing.status,
      source: BK_SOURCE_USER,
      confidence: existing.confidence,
      schemaVersion: existing.schemaVersion,
      createdAt: existing.createdAt,
      updatedAt: Date.now()
    };
    appContainer().bookKnowledge.upsertCharacterRelation(context, relation)
      .then(() => {
        this.relationMap.set(relation.id, relation);
        const done: CharacterNetworkUiState = this.copyState();
        done.isSaving = false;
        this.uiState = done;
        this.toast(Strings.get('relation_saved'));
      })
      .catch(() => {
        const failed: CharacterNetworkUiState = this.copyState();
        failed.isSaving = false;
        this.uiState = failed;
        this.toast(Strings.get('relation_save_failed'));
      });
  }

  /** 上游 `deleteRelation(relationId)`。 */
  private deleteRelation(relationId: string): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    if (!this.relationMap.has(relationId)) { return; }
    appContainer().bookKnowledge.deleteCharacterRelation(context, relationId)
      .then(() => {
        this.load();
      })
      .catch(() => { this.toast(Strings.get('delete_failed')); });
  }

  /** 上游 `Uuid.random().toString()`；本地沿用仓储的短 id 口径。 */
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

  /** 常驻输入框（上游 `AppTextField(label=…, singleLine=true)` 的等价物）。 */
  @Builder
  fieldInput(label: string, value: string, field: string, multiline: boolean) {
    Column({ space: SPACE_4 }) {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      if (multiline) {
        TextArea({ text: value, placeholder: label })
          .constraintSize({ minHeight: 64, maxHeight: 132 })
          .borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.setNewField(field, text))
      } else {
        TextInput({ text: value, placeholder: label })
          .height(48).borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.setNewField(field, text))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 关系卡里的输入框（改的是已存在那条）。 */
  @Builder
  relationFieldInput(relationId: string, label: string, value: string, field: string, multiline: boolean) {
    Column({ space: SPACE_4 }) {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      if (multiline) {
        TextArea({ text: value, placeholder: label })
          .constraintSize({ minHeight: 64, maxHeight: 132 })
          .borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.setRelationField(relationId, field, text))
      } else {
        TextInput({ text: value, placeholder: label })
          .height(48).borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.setRelationField(relationId, field, text))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 人物 chip 的圆头像（上游 `CharacterAvatar`）。 */
  @Builder
  nodeAvatar(avatarUri: string, size: number) {
    Stack({ alignContent: Alignment.Center }) {
      if (avatarUri.length > 0) {
        Image(avatarUri).width(size).height(size)
          .borderRadius(size / 2).objectFit(ImageFit.Cover)
      } else {
        AppGlyph({ name: 'profile', glyphSize: size * 0.6, tint: this.themeColorOnSurfaceVariant })
      }
    }
    .width(size).height(size)
    .borderRadius(size / 2)
    .backgroundColor(this.themeColorSurfaceContainerHighest)
  }

  /** 上游 `CharacterNodeStrip`：标题 + 空态 / 横向 chip 列表。 */
  @Builder
  nodeStrip() {
    Column({ space: SPACE_8 }) {
      Text(Strings.get('book_characters')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      if (this.uiState.characters.length === 0) {
        Text(Strings.get('character_empty_hint')).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start)
      } else {
        Scroll() {
          Row({ space: SPACE_8 }) {
            ForEach(this.uiState.characters, (node: CharacterNodeUi) => {
              Row({ space: SPACE_8 }) {
                this.nodeAvatar(node.avatarUri, NODE_AVATAR_SIZE)
                Text(node.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .borderRadius(KNOWLEDGE_CARD_RADIUS)
              .backgroundColor(this.themeColorSurfaceContainerLow)
              .alignItems(VerticalAlign.Center)
              .onClick(() => this.onOpenCharacterDetail(node.id))
            }, (node: CharacterNodeUi) => node.id)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `AddRelationCard`。 */
  @Builder
  addRelationCard() {
    Column({ space: SPACE_8 }) {
      Text(Strings.get('add_character_relation')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      Row({ space: SPACE_8 }) {
        Column() { this.fieldInput(Strings.get('relation_from'), this.uiState.newFromName, 'from', false) }
          .layoutWeight(1)
        Column() { this.fieldInput(Strings.get('relation_to'), this.uiState.newToName, 'to', false) }
          .layoutWeight(1)
      }
      .width('100%')
      this.fieldInput(Strings.get('relation_type'), this.uiState.newRelationType, 'type', false)
      this.fieldInput(Strings.get('relation_attitude'), this.uiState.newAttitude, 'attitude', false)
      this.fieldInput(Strings.get('relation_summary'), this.uiState.newSummary, 'summary', true)

      Row({ space: SPACE_8 }) {
        AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorAccent })
        Text(Strings.get('add_character_relation')).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
      }
      .height(44)
      .padding({ left: SPACE_16, right: SPACE_16 })
      .borderRadius(22)
      .backgroundColor(this.themeColorSecondaryContainer)
      .alignItems(VerticalAlign.Center)
      .opacity(this.uiState.isSaving ? 0.38 : 1)
      .enabled(!this.uiState.isSaving)
      .onClick(() => this.addRelation())
    }
    .width('100%')
    .padding(KNOWLEDGE_CARD_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `RelationEditorCard`：标题行（名字 + 保存 + 删除）+ 三个输入。 */
  @Builder
  relationEditorCard(relation: CharacterRelationEditorUi) {
    Column({ space: SPACE_8 }) {
      Row({ space: SPACE_8 }) {
        Text(`${relation.fromName} - ${relation.toName}`)
          .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)
        this.smallButton('profileSave', '保存', () => this.saveRelation(relation.id))
        this.smallButton('delete', '删除', () => { this.pendingDeleteRelationId = relation.id; })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      this.relationFieldInput(relation.id, Strings.get('relation_type'), relation.relationType, 'type', false)
      this.relationFieldInput(relation.id, Strings.get('relation_attitude'), relation.attitude, 'attitude', false)
      this.relationFieldInput(relation.id, Strings.get('relation_summary'), relation.summary, 'summary', true)
    }
    .width('100%')
    .padding(KNOWLEDGE_CARD_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `SmallTonalButton`：圆形小按钮 + 无障碍文案。 */
  @Builder
  smallButton(icon: AppGlyphName, label: string, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: icon, glyphSize: 20, tint: this.themeColorAccent })
    }
    .width(SMALL_BUTTON_SIZE).height(SMALL_BUTTON_SIZE)
    .borderRadius(SMALL_BUTTON_SIZE / 2)
    .backgroundColor(this.themeColorSecondaryContainer)
    .opacity(this.uiState.isSaving ? 0.38 : 1)
    .enabled(!this.uiState.isSaving)
    .accessibilityText(label)
    .onClick(action)
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: Strings.get('character_network'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() }
        })

        if (this.uiState.isLoading && this.uiState.characters.length === 0
          && this.uiState.relations.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          List({ space: SPACE_12, scroller: this.scroller }) {
            ListItem() { this.nodeStrip() }
            ListItem() { this.addRelationCard() }
            ListItem() {
              Text(Strings.get('character_relations')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                .width('100%').textAlign(TextAlign.Start)
            }
            if (this.uiState.relations.length === 0) {
              ListItem() {
                Text(Strings.get('character_relations_empty')).fontSize(BODY_MEDIUM)
                  .fontColor(this.themeColorOnSurfaceVariant)
                  .width('100%').textAlign(TextAlign.Start)
              }
            } else {
              ForEach(this.uiState.relations, (relation: CharacterRelationEditorUi) => {
                ListItem() { this.relationEditorCard(relation) }
              }, (relation: CharacterRelationEditorUi) => relation.id)
            }
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16 })
          .contentEndOffset(KNOWLEDGE_LIST_BOTTOM)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      if (this.pendingDeleteRelationId.length > 0) {
        Column() {
          AppAlertDialog({
            title: '删除',
            text: Strings.get('sure_delete'),
            confirmText: '删除',
            dismissText: '取消',
            onConfirm: () => {
              const relationId: string = this.pendingDeleteRelationId;
              this.pendingDeleteRelationId = '';
              this.deleteRelation(relationId);
            },
            onDismiss: () => { this.pendingDeleteRelationId = ''; }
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
