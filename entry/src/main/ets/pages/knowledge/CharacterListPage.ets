/**
 * 人物列表页，逐项对齐上游 `ui/book/knowledge/BookCharacterListScreen.kt`（422 行）。
 *
 * 页面本身只做「画」和「转发」：状态与全部动作在
 * `viewmodel/BookCharacterListViewModel.ets`（对齐上游 `BookCharacterListViewModel.kt`）。
 *
 * 结构（上游 `AppScaffold`）：
 * - 顶栏 `GlassMediumFlexibleTopAppBar`：标题 `book_characters`、左返回、
 *   右 `AI识别人物`、`bottomContent = AppTabRow(五个角色筛选页签)` → 本地 `AppTopBar`
 *   的 `bottomContent`（附加区随顶栏一起折叠，与上游同一个容器）；
 * - 浮动按钮 `AppFloatingActionButton(Add, add_character)` → 本地 `AppFab`；
 * - 内容 `LazyColumn(spacedBy 8.dp, contentPadding bottom 120.dp)`：空态
 *   `padding(top 64.dp)` 居中提示，每项 `CharacterListItem`。
 *
 * 页面级状态只剩两个「视图自身」的量（顶栏折叠进度与折叠布尔），其余全部来自容器。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { AppGlyph } from '../../components/AppGlyph';
import { AppTabRow } from '../../components/AppTabRow';
import { SPACE_12, SPACE_16, SPACE_8 } from '../../components/UiTokens';
import { BODY_SMALL, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_LIST_BOTTOM, KnowledgeEmptyHint, KnowledgeTextCard
} from '../../components/knowledge/KnowledgeShared';
import { CharacterIdentifyPanel } from '../../components/knowledge/CharacterIdentifySheet';
import {
  CharacterListEffect, CharacterListIntent, CharacterListIntentKind, CharacterListItemUi,
  CharacterListUiState, emptyCharacterListUiState
} from '../../domain/contract/BookCharacterListContract';
import { BookCharacterListViewModel } from '../../viewmodel/BookCharacterListViewModel';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/**
 * 角色筛选页签的取值，顺序照上游 `roleFilterLabels`（`BookCharacterListScreen.kt:110-119`）：
 * 全部 / 男主 / 女主 / 男配 / 女配。
 */
const ROLE_FILTER_VALUES: string[] = ['', 'male_lead', 'female_lead', 'male_supporting', 'female_supporting'];
/**
 * 页签文案。上游走 `R.string.knowledge_type_all` / `role_male_lead` / `role_female_lead` /
 * `role_male_supporting` / `role_female_supporting` 五个键，本地同名键已存在，不再自写中文字面量。
 */
const ROLE_FILTER_LABEL_KEYS: string[] = [
  'knowledge_type_all', 'role_male_lead', 'role_female_lead', 'role_male_supporting', 'role_female_supporting'
];
const ROLE_FILTER_LABEL_FALLBACKS: string[] = ['全部', '男主', '女主', '男配', '女配'];

/** 头像直径（上游 `Box(size = 48.dp)`）。 */
const AVATAR_SIZE: number = 48;
/** 列表项内边距（上游 `Row(padding = 12.dp)`）。 */
const ITEM_PADDING: number = 12;
/** 角色页签行高度（上游 `AppTabRow` 固定行高 48）。 */
const ROLE_TAB_HEIGHT: number = 48;

/** 页签文案，模块级取一次（`Strings` 需要上下文就绪，故放在调用处而非模块常量里）。 */
function roleFilterTitles(): string[] {
  return ROLE_FILTER_LABEL_KEYS.map((key: string, index: number): string =>
    Strings.get(key, ROLE_FILTER_LABEL_FALLBACKS[index]));
}

/**
 * 上游 `CharacterListItem` 里的头像：`Box(size 48, clip Circle, background surfaceContainerHighest)`
 * 内「有 uri 且没加载失败就画图，否则画 Person 图标」。
 *
 * 上游 `remember(character.avatarUri) { mutableStateOf(false) }`：uri 一变就重置失败标记，
 * 本地用 `@Watch` 达到同样效果 —— 否则换了头像还会一直显示占位图标。
 */
@Component
struct CharacterAvatar {
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';

  @Prop @Watch('onUriChange') avatarUri: string = '';

  @State private loadFailed: boolean = false;

  onUriChange(): void {
    this.loadFailed = false;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.avatarUri.length > 0 && !this.loadFailed) {
        Image(this.avatarUri)
          .width(AVATAR_SIZE)
          .height(AVATAR_SIZE)
          .borderRadius(AVATAR_SIZE / 2)
          .objectFit(ImageFit.Cover)
          .onError(() => {
            this.loadFailed = true;
          })
      } else {
        // 上游 `AppIcon(Icons.Default.Person, size = 24.dp, tint = onSurfaceVariant)`。
        AppGlyph({ name: 'profile', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
      }
    }
    .width(AVATAR_SIZE)
    .height(AVATAR_SIZE)
    .borderRadius(AVATAR_SIZE / 2)
    .backgroundColor(this.themeColorSurfaceContainerHighest)
    .clip(true)
  }
}

@Component
export struct CharacterListPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 书籍标识（上游 `CharacterListUiState.bookUrl`）。 */
  @Prop bookUrl: string = '';
  /** 返回上一页。 */
  onBack: () => void = () => {};
  /** 打开人物详情；`characterId` 为空串表示新建（上游 `onOpenDetail(characterId: String?)`）。 */
  onOpenDetail: (characterId: string) => void = () => {};
  /** 展示一条提示（上游 `CharacterListEffect.ShowToast`）。 */
  onToast: (message: string) => void = () => {};

  /** 容器推过来的唯一状态。 */
  @State private uiState: CharacterListUiState = emptyCharacterListUiState();
  /** 顶栏折叠进度 0..1。 */
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();
  private model: BookCharacterListViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext() ?? undefined;
    if (context === undefined || this.bookUrl.length === 0) {
      return;
    }
    const model: BookCharacterListViewModel = new BookCharacterListViewModel();
    model.bindStateSink((state: CharacterListUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: CharacterListEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(context, this.bookUrl, appContainer().bookKnowledge,
      appContainer().identifyBookCharacters, appContainer().aiTaskManager);
    this.model = model;
  }

  /** 页面从后台回来时重刷（上游 `DisposableEffect` 的 `ON_RESUME -> onRefresh()`）。 */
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

  /** 上游 `LaunchedEffect(effects)` 的两支。 */
  private handleEffect(effect: CharacterListEffect): void {
    if (effect.kind === 'OpenCharacterDetail') {
      // 上游 `OpenCharacterDetail(bookUrl, characterId: String?)`：null 表示新建，本地约定用空串。
      const characterId: string = effect.characterId === undefined ? '' : effect.characterId;
      this.onOpenDetail(characterId);
      return;
    }
    if (effect.kind === 'ShowToast') {
      this.onToast(effect.message);
    }
  }

  private dispatch(kind: CharacterListIntentKind, textValue: string, level: string): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    const intent: CharacterListIntent = {
      kind: kind,
      textValue: textValue,
      level: level
    };
    model.onIntent(intent);
  }

  /**
   * 上游 `roleLabel`：四支映射到 `role_*` 文案，**其余回落到角色原值**（`else -> character.role`）。
   * 本地旧实现末尾回 `''`，会把非四种角色的标签整块藏掉，属偏差。
   */
  private roleLabel(role: string): string {
    if (role === 'male_lead') { return Strings.get('role_male_lead', '男主'); }
    if (role === 'female_lead') { return Strings.get('role_female_lead', '女主'); }
    if (role === 'male_supporting') { return Strings.get('role_male_supporting', '男配'); }
    if (role === 'female_supporting') { return Strings.get('role_female_supporting', '女配'); }
    return role;
  }

  /** 上游 `selectedTabIndex = roleFilterLabels.indexOfFirst { it.first == roleFilter }.coerceAtLeast(0)`。 */
  private selectedTabIndex(): number {
    const filter: string = this.uiState.roleFilter;
    const index: number = ROLE_FILTER_VALUES.indexOf(filter);
    return index < 0 ? 0 : index;
  }

  /** 顶栏折叠进度：与搜索页同一口径（`offset / (展开高 - 折叠高)`，展开体 48vp）。 */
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

  /** 上游 `TopBarActionButton(onClick = { OpenAiIdentify }, Icons.Default.Person, ai_identify_characters)`。 */
  @Builder
  topActions() {
    TopBarButton({
      icon: 'profile',
      showDivider: false,
      accessibilityLabel: Strings.get('ai_identify_characters', 'AI识别人物'),
      onSelect: () => this.dispatch('OpenAiIdentify', '', '')
    })
  }

  /** 上游 `bottomContent = AppTabRow(tabTitles, selectedTabIndex, onTabSelected)`（默认可滚动）。 */
  @Builder
  roleTabs() {
    AppTabRow({
      titles: roleFilterTitles(),
      selectedIndex: this.selectedTabIndex(),
      scrollable: true,
      onSelect: (index: number) => {
        const value: string = index >= 0 && index < ROLE_FILTER_VALUES.length ? ROLE_FILTER_VALUES[index] : '';
        this.dispatch('SetRoleFilter', value, '');
      }
    })
  }

  /**
   * 上游 `CharacterListItem`（`:345-422`）：
   * `GlassCard(surfaceContainerLow){ Row(padding 12, spacedBy 12, CenterVertically){
   * 48dp 圆头像 + Column(weight 1, spacedBy 2){ Row(name + role TextCard) + summary } } }`。
   */
  @Builder
  characterItem(item: CharacterListItemUi) {
    Row({ space: SPACE_12 }) {
      CharacterAvatar({ avatarUri: item.avatarUri === undefined ? '' : item.avatarUri })

      Column({ space: 2 }) {
        Row({ space: SPACE_8 }) {
          Text(item.name).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          // 上游 `if (role.isNotBlank()) TextCard(roleLabel)`。
          if (item.role.length > 0) {
            KnowledgeTextCard({ text: this.roleLabel(item.role) })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        // 上游 `if (summary.isNotBlank()) AnimatedTextLine(summary, bodySmall, onSurfaceVariant, maxLines = 2)`。
        if (item.summary.length > 0) {
          Text(item.summary).fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%').textAlign(TextAlign.Start)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(ITEM_PADDING)
    .borderRadius(KNOWLEDGE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.dispatch('OpenCharacter', item.id, ''))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('book_characters', '人物'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() },
          hasBottomContent: true,
          bottomContentHeight: ROLE_TAB_HEIGHT,
          bottomContent: () => { this.roleTabs() }
        })

        // 上游 `if (state.isLoading && state.characters.isEmpty())` → 居中进度圈。
        if (this.uiState.isLoading && this.uiState.characters.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: SPACE_8, scroller: this.scroller }) {
            if (this.uiState.characters.length === 0) {
              // 上游空态 `Box(fillMaxWidth, padding(top = 64.dp), Center){ AnimatedTextLine(character_empty_hint) }`。
              ListItem() {
                KnowledgeEmptyHint({ text: Strings.get('character_empty_hint', '还没有人物档案') })
              }
            } else {
              ForEach(this.uiState.characters, (item: CharacterListItemUi) => {
                ListItem() {
                  this.characterItem(item)
                }
              }, (item: CharacterListItemUi) => item.id)
            }
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16 })
          .contentEndOffset(KNOWLEDGE_LIST_BOTTOM)
          .edgeEffect(EdgeEffect.None)
          .scrollBar(BarState.Off)
          .onDidScroll(() => this.updateHeader())
        }
      }
      .width('100%')
      .height('100%')

      // 上游 `AppFloatingActionButton(onClick = { AddCharacter }, Icons.Default.Add, tooltipText = add_character)`。
      Stack() {
        AppFab({
          icon: 'add',
          fabAccessibilityText: Strings.get('add_character', '新增人物'),
          onFabClick: () => this.dispatch('AddCharacter', '', '')
        })
      }
      .padding({ right: SPACE_16, bottom: SPACE_16 })

      // 上游 `CharacterIdentifySheet(state.aiSheet, state.isAiSheetVisible, onIntent)`：
      // `show = visible && sheet != null`，sheet 为空时内容不画。
      if (this.uiState.isAiSheetVisible && this.uiState.aiSheet !== undefined) {
        CharacterIdentifyPanel({
          state: this.uiState.aiSheet,
          onIntent: (intent: CharacterListIntent) => {
            const model = this.model;
            if (model !== undefined) {
              model.onIntent(intent);
            }
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
