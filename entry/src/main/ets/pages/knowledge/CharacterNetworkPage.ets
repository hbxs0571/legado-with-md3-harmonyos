/**
 * 关系网页，逐项对齐上游 `ui/book/knowledge/BookCharacterNetworkScreen.kt`（423 行）。
 *
 * 页面本身只做「画」和「转发」：状态与全部动作在
 * `viewmodel/BookCharacterNetworkViewModel.ets`（对齐上游 `BookCharacterNetworkViewModel.kt`，288 行）。
 *
 * 结构（上游 `LazyColumn(contentPadding = adaptiveContentPadding(bottom = 120.dp),
 * verticalArrangement = spacedBy(12.dp))` 四段）：
 * 1. `CharacterNodeStrip`：标题「人物」+ 空态提示 / 横向人物 chip（点击进详情）；
 * 2. `AddRelationCard`：关系方 / 对象 / 关系类型 / 态度 / 关系摘要 五个输入 + 新增按钮；
 * 3. 标题「人物关系」；
 * 4. 空态提示 / 每个关系一张 `RelationEditorCard`（标题行 保存 + 删除，三个输入）。
 *
 * 与上游的对应关系：
 * - 顶栏 `GlassMediumFlexibleTopAppBar` → 本地 `AppTopBar`（折叠进度由 `updateHeader` 算，
 *   这是本地顶栏机制，上游由 `scrollBehavior` 内部处理，无对应参数）；
 * - 空态判定 `isLoading && characters.isEmpty() && relations.isEmpty()` → 居中加载圈；
 * - `AppCircularProgressIndicator` 无尺寸参数（M3 默认 40dp）→ 本地 `LoadingProgress` 按
 *   既有知识页口径统一 48（`CharacterListPage.ets` 同形），不改；
 * - 上游 `AnimatedTextLine` 本地无等价组件，两处空态用静态 `Text` 画，参数照抄
 *   （`bodyMedium` + `onSurfaceVariant`）；
 * - 上游 `AppTextField` 本地无等价组件（标签在框内、最小高 56dp），全仓口径是直用
 *   ArkUI `TextInput` / `TextArea`，这里沿用并在 `fieldInput` 里注明；
 * - 上游 `SmallTonalButton`（图标态 32×32 全圆、`surfaceContainerLow` 底、`onSurfaceVariant`
 *   图标 18dp、禁用态 `outlineVariant` 底 + 内容色 38%）→ 本地 `smallTonalButton`；
 *   没有直接复用 `components/booksource/SmallTonalIconButton`，因为它没有 `enabled` 形参，
 *   而改它会波及已有的 6 个挂载点；
 * - 上游 `MediumTonalButton(icon = Add, text = add_character_relation)` → 本地
 *   `mediumTonalTextButton`（有文字形态：按内容撑开、padding h16/v10、spacing 8、图标 24dp、
 *   `labelMedium`、`surfaceContainerLow` 底、`onSurfaceVariant` 内容色、全圆）。
 */
import { AppTopBar, TopBarBackButton } from '../../components/TopBar';
import { AppGlyph, AppGlyphName } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import { KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_LIST_BOTTOM } from '../../components/knowledge/KnowledgeShared';
import {
  CharacterNetworkEffect, CharacterNetworkIntent, CharacterNetworkUiState, CharacterNodeUi,
  CharacterRelationEditorUi, characterNetworkIntentAddRelation,
  characterNetworkIntentDeleteRelation, characterNetworkIntentOpenCharacter,
  characterNetworkIntentSaveRelation, characterNetworkIntentSetNewAttitude,
  characterNetworkIntentSetNewFromName, characterNetworkIntentSetNewRelationType,
  characterNetworkIntentSetNewSummary, characterNetworkIntentSetNewToName,
  characterNetworkIntentSetRelationAttitude, characterNetworkIntentSetRelationSummary,
  characterNetworkIntentSetRelationType, emptyCharacterNetworkUiState
} from '../../domain/contract/BookKnowledgeContract';
import { BookCharacterNetworkViewModel } from '../../viewmodel/BookCharacterNetworkViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 人物 chip 上的头像边长（上游 `CharacterAvatar(…, Modifier.size(32.dp))`）。 */
const NODE_AVATAR_SIZE: number = 32;
/** 人物 chip 内边距（上游 `padding(horizontal = 10.dp, vertical = 8.dp)`）。 */
const NODE_CHIP_PADDING_H: number = 10;
const NODE_CHIP_PADDING_V: number = 8;
/** 卡片内边距（上游 `AddRelationCard` / `RelationEditorCard` 都是 `padding(12.dp)`）。 */
const CARD_PADDING: number = 12;
/** 小图标按钮边长与图标尺寸（上游 `smallContainerSize()` = 32dp、`smallIconSize` = 18dp）。 */
const SMALL_BUTTON_SIZE: number = 32;
const SMALL_BUTTON_GLYPH: number = 18;
/** 中号 tonal 文字按钮的图标尺寸与内边距（上游 `MediumSeriesIconSize` = 24dp、h16/v10）。 */
const MEDIUM_BUTTON_GLYPH: number = 24;
const MEDIUM_BUTTON_PADDING_H: number = 16;
const MEDIUM_BUTTON_PADDING_V: number = 10;
/** 单行输入框高度（本地 ArkUI `TextInput` 口径，见 `fieldInput` 注释）。 */
const FIELD_HEIGHT: number = 48;
/** 多行输入框高度区间（上游 `minLines = 2, maxLines = 5`）。 */
const FIELD_MIN_HEIGHT: number = 64;
const FIELD_MAX_HEIGHT: number = 132;
/** 禁用态内容色透明度（上游 `disabledContentColor = contentColor.copy(alpha = 0.38f)`）。 */
const DISABLED_CONTENT_ALPHA: number = 0.38;

/**
 * 上游 `CharacterAvatar`（`BookCharacterNetworkScreen.kt:399-423`）：
 * `Box(clip Circle, background surfaceContainerHighest)` 内「有 uri 且没加载失败就画图，
 * 否则画 Person 图标」。
 *
 * 上游 `remember(avatarUri) { mutableStateOf(false) }`：uri 一变就重置失败标记，
 * 本地用 `@Watch` 达到同样效果 —— 否则换了头像还会一直显示占位图标。
 */
@Component
struct NetworkCharacterAvatar {
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';

  @Prop @Watch('onUriChange') avatarUri: string = '';
  /** 头像边长（不能叫 size：与 CustomComponent 基类的同名属性冲突）。 */
  @Prop avatarSize: number = NODE_AVATAR_SIZE;

  @State private loadFailed: boolean = false;

  onUriChange(): void {
    this.loadFailed = false;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.avatarUri.length > 0 && !this.loadFailed) {
        Image(this.avatarUri)
          .width(this.avatarSize)
          .height(this.avatarSize)
          .borderRadius(this.avatarSize / 2)
          .objectFit(ImageFit.Cover)
          .onError(() => {
            this.loadFailed = true;
          })
      } else {
        // 上游 `AppIcon(Icons.Default.Person, null)` 不传尺寸，走 `defaultIconSize(painter)` = 24dp。
        AppGlyph({ name: 'profile', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
      }
    }
    .width(this.avatarSize)
    .height(this.avatarSize)
    .borderRadius(this.avatarSize / 2)
    .backgroundColor(this.themeColorSurfaceContainerHighest)
    .clip(true)
  }
}

@Component
export struct CharacterNetworkPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 书籍标识。 */
  @Prop bookUrl: string = '';
  /** 返回上一页。 */
  onBack: () => void = () => {};
  /** 打开某个人物的详情页（上游 effect `OpenCharacterDetail`）。 */
  onOpenCharacterDetail: (characterId: string) => void = (_characterId: string) => {};
  /** 弹提示（上游 effect `ShowToast`）。 */
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: CharacterNetworkUiState = emptyCharacterNetworkUiState();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  /** 待删除的关系 id；空串表示没开删除框（上游 `showDeleteDialog` 的页面级承载）。 */
  @State private pendingDeleteRelationId: string = '';

  private scroller: Scroller = new Scroller();
  private model: BookCharacterNetworkViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const model: BookCharacterNetworkViewModel = new BookCharacterNetworkViewModel();
    model.bindStateSink((state: CharacterNetworkUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: CharacterNetworkEffect): void => {
      this.handleEffect(effect);
    });
    this.model = model;
    model.initialize(context, this.bookUrl, appContainer().bookKnowledgeGateway);
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  onPageShow(): void {
    // 上游 `DisposableEffect(lifecycleOwner, onRefresh)`：`ON_RESUME -> onRefresh()`。
    const model = this.model;
    if (model !== undefined) {
      model.refresh();
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  /** 上游 `LaunchedEffect(effects)` 的两支。 */
  private handleEffect(effect: CharacterNetworkEffect): void {
    if (effect.kind === 'OpenCharacterDetail') {
      this.onOpenCharacterDetail(effect.characterId);
      return;
    }
    if (effect.kind === 'ShowToast' && effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  private dispatch(intent: CharacterNetworkIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  /** 新增卡五个输入 → 五条 `SetNewXxx` intent。 */
  private onNewFieldChange(field: string, text: string): void {
    if (field === 'from') {
      this.dispatch(characterNetworkIntentSetNewFromName(text));
    } else if (field === 'to') {
      this.dispatch(characterNetworkIntentSetNewToName(text));
    } else if (field === 'type') {
      this.dispatch(characterNetworkIntentSetNewRelationType(text));
    } else if (field === 'attitude') {
      this.dispatch(characterNetworkIntentSetNewAttitude(text));
    } else if (field === 'summary') {
      this.dispatch(characterNetworkIntentSetNewSummary(text));
    }
  }

  /** 关系卡三个输入 → 三条 `SetRelationXxx` intent。 */
  private onRelationFieldChange(relationId: string, field: string, text: string): void {
    if (field === 'type') {
      this.dispatch(characterNetworkIntentSetRelationType(relationId, text));
    } else if (field === 'attitude') {
      this.dispatch(characterNetworkIntentSetRelationAttitude(relationId, text));
    } else if (field === 'summary') {
      this.dispatch(characterNetworkIntentSetRelationSummary(relationId, text));
    }
  }

  /** 顶栏折叠进度（本地 `AppTopBar` 机制，上游无对应参数）。 */
  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const fraction: number = offset <= 0 ? 0 : (offset >= limit ? 1 : offset / limit);
    if (Math.abs(fraction - this.headerFraction) > 0.001) {
      this.headerFraction = fraction;
    }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  /**
   * 常驻输入框。上游是 `AppTextField(label = …, singleLine = …)`（标签在框内、最小高 56dp），
   * 本地没有等价组件，全仓口径是直用 ArkUI `TextInput` / `TextArea`，这里沿用：
   * 标签放框外上方（`labelMedium` + `onSurfaceVariant`），框底 `surfaceContainerLow`、
   * 圆角同卡片、文字 `bodyMedium`。
   */
  @Builder
  fieldInput(label: string, value: string, field: string, multiline: boolean) {
    Column({ space: SPACE_4 }) {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%').textAlign(TextAlign.Start)
      if (multiline) {
        TextArea({ text: value, placeholder: label })
          .constraintSize({ minHeight: FIELD_MIN_HEIGHT, maxHeight: FIELD_MAX_HEIGHT })
          .borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.onNewFieldChange(field, text))
      } else {
        TextInput({ text: value, placeholder: label })
          .height(FIELD_HEIGHT).borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.onNewFieldChange(field, text))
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
          .constraintSize({ minHeight: FIELD_MIN_HEIGHT, maxHeight: FIELD_MAX_HEIGHT })
          .borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.onRelationFieldChange(relationId, field, text))
      } else {
        TextInput({ text: value, placeholder: label })
          .height(FIELD_HEIGHT).borderRadius(KNOWLEDGE_CARD_RADIUS)
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .fontColor(this.themeColorOnSurface)
          .fontSize(BODY_MEDIUM)
          .onChange((text: string) => this.onRelationFieldChange(relationId, field, text))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `CharacterNodeStrip`：标题「人物」+ 空态提示 / 横向人物 chip 列表。 */
  @Builder
  nodeStrip() {
    Column({ space: SPACE_8 }) {
      Text(Strings.get('book_characters')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      if (this.uiState.characters.length === 0) {
        // 上游 `AnimatedTextLine(character_empty_hint, bodyMedium, onSurfaceVariant)`。
        Text(Strings.get('character_empty_hint')).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').textAlign(TextAlign.Start)
      } else {
        Scroll() {
          Row({ space: SPACE_8 }) {
            ForEach(this.uiState.characters, (node: CharacterNodeUi) => {
              // 上游 `CharacterNodeChip`：`GlassCard(containerColor = surfaceContainerLow)` 内
              // `Row(padding h10/v8, spacedBy 8, CenterVertically)`：32dp 头像 + 名字（bodyMedium，1 行）。
              Row({ space: SPACE_8 }) {
                NetworkCharacterAvatar({
                  avatarUri: node.avatarUri === undefined ? '' : node.avatarUri,
                  avatarSize: NODE_AVATAR_SIZE
                })
                Text(node.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .padding({
                left: NODE_CHIP_PADDING_H,
                right: NODE_CHIP_PADDING_H,
                top: NODE_CHIP_PADDING_V,
                bottom: NODE_CHIP_PADDING_V
              })
              .borderRadius(KNOWLEDGE_CARD_RADIUS)
              .backgroundColor(this.themeColorSurfaceContainerLow)
              .alignItems(VerticalAlign.Center)
              .onClick(() => this.dispatch(characterNetworkIntentOpenCharacter(node.id)))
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

  /** 上游 `AddRelationCard`：标题 + 五个输入 + 新增按钮。 */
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

      // 上游 `MediumTonalButton(icon = Add, text = add_character_relation, enabled = !isSaving)`。
      Row({ space: SPACE_8 }) {
        AppGlyph({ name: 'add', glyphSize: MEDIUM_BUTTON_GLYPH, tint: this.themeColorOnSurfaceVariant })
          .opacity(this.uiState.isSaving ? DISABLED_CONTENT_ALPHA : 1)
        Text(Strings.get('add_character_relation')).fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorOnSurfaceVariant)
          .opacity(this.uiState.isSaving ? DISABLED_CONTENT_ALPHA : 1)
      }
      .padding({
        left: MEDIUM_BUTTON_PADDING_H,
        right: MEDIUM_BUTTON_PADDING_H,
        top: MEDIUM_BUTTON_PADDING_V,
        bottom: MEDIUM_BUTTON_PADDING_V
      })
      .borderRadius((MEDIUM_BUTTON_GLYPH + MEDIUM_BUTTON_PADDING_V * 2) / 2)
      .backgroundColor(this.uiState.isSaving ? this.themeColorOutlineVariant : this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .enabled(!this.uiState.isSaving)
      .onClick(() => this.dispatch(characterNetworkIntentAddRelation()))
    }
    .width('100%')
    .padding(CARD_PADDING)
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
        this.smallTonalButton('profileSave', Strings.get('save'),
          () => this.dispatch(characterNetworkIntentSaveRelation(relation.id)))
        this.smallTonalButton('delete', Strings.get('delete'),
          () => { this.pendingDeleteRelationId = relation.id; })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      this.relationFieldInput(relation.id, Strings.get('relation_type'), relation.relationType, 'type', false)
      this.relationFieldInput(relation.id, Strings.get('relation_attitude'), relation.attitude, 'attitude', false)
      this.relationFieldInput(relation.id, Strings.get('relation_summary'), relation.summary, 'summary', true)
    }
    .width('100%')
    .padding(CARD_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 上游 `SmallTonalButton`（图标态）：32×32 全圆（`SmallButtonShape = RoundedCornerShape(50)`）、
   * 底 `surfaceContainerLow`、图标 `onSurfaceVariant` 18dp；
   * 禁用态底 `outlineVariant`、内容色 38% 透明（`SeriesIconButton.kt:289 / :294-295`）。
   */
  @Builder
  smallTonalButton(icon: AppGlyphName, label: string, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: icon, glyphSize: SMALL_BUTTON_GLYPH, tint: this.themeColorOnSurfaceVariant })
        .opacity(this.uiState.isSaving ? DISABLED_CONTENT_ALPHA : 1)
    }
    .width(SMALL_BUTTON_SIZE).height(SMALL_BUTTON_SIZE)
    .borderRadius(SMALL_BUTTON_SIZE / 2)
    .backgroundColor(this.uiState.isSaving ? this.themeColorOutlineVariant : this.themeColorSurfaceContainerLow)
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
                // 上游 `AnimatedTextLine(character_relations_empty, bodyMedium, onSurfaceVariant)`。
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
          // 上游 `adaptiveContentPadding(top = 顶栏高, bottom = 120.dp)`：横向 16、顶部在顶栏之下再 +16。
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16 })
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
          // 上游 `AppAlertDialog(title = delete, text = sure_delete, confirmText = delete, dismissText = cancel)`。
          AppAlertDialog({
            title: Strings.get('delete'),
            text: Strings.get('sure_delete'),
            confirmText: Strings.get('delete'),
            dismissText: Strings.get('cancel'),
            onConfirm: () => {
              const relationId: string = this.pendingDeleteRelationId;
              this.pendingDeleteRelationId = '';
              this.dispatch(characterNetworkIntentDeleteRelation(relationId));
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
