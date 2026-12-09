/**
 * 人物列表页，对齐上游 `ui/book/knowledge/BookCharacterListScreen.kt`（422 行）。
 *
 * 结构（`AppScaffold` 三段）：
 * - 顶栏：`GlassMediumFlexibleTopAppBar(title = book_characters, navigationIcon = 返回,
 *   actions = AI识别人物)` → 本地 `AppTopBar` + `TopBarBackButton` + `TopBarButton`；
 * - `bottomContent = AppTabRow(五个角色筛选 tab)` → 本地 `AppTopBar.subtitle` 下方自绘
 *   一行等宽 tab（本地没有 AppTabRow，用 Row + 下划线指示器拼）；
 * - `floatingActionButton = AppFloatingActionButton(Add, add_character)` → 本地 `AppFab`。
 *
 * 内容：`LazyColumn(spacedBy 8.dp, bottom 120.dp)`，空态 `padding(top 64.dp)` 居中提示，
 * 每项 `CharacterListItem` = `GlassCard(surfaceContainerLow){ Row(padding 12, spacedBy 12){
 * 48dp 圆头像 + Column(name + role TextCard + summary 两行) } }`。
 *
 * 上游 `AI识别人物` 按钮走 `IdentifyBookCharactersUseCase` + `AiArtifact` 流式推理，
 * 本地 AI 面 0 命中（`AiTool` 只在两处注释里出现），按任务书红线不能画假控件，
 * 因此这个 action 保留入口但落到「暂不可用」提示，与其余页面同一口径。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { AppGlyph } from '../../components/AppGlyph';
import { SPACE_12, SPACE_16, SPACE_8 } from '../../components/UiTokens';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL
} from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_RADIUS, KNOWLEDGE_EMPTY_TOP, KNOWLEDGE_LIST_BOTTOM, KnowledgeEmptyHint, KnowledgeTextCard
} from '../../components/knowledge/KnowledgeShared';
import {
  CharacterListItemUi, CharacterListUiState, characterRoleOrder, emptyCharacterListUiState, jsonArrayToList
} from '../../data/model/KnowledgeContract';
import { BookKnowledgeRepository, BookCharacterProfile } from '../../data/repository/BookKnowledgeRepository';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 角色筛选 tab 的取值与文案，顺序照上游 `roleFilterLabels`（:64-70）：全部 / 男主 / 女主 / 男配 / 女配。 */
const ROLE_FILTER_VALUES: string[] = ['', 'male_lead', 'female_lead', 'male_supporting', 'female_supporting'];
const ROLE_FILTER_LABELS: string[] = ['全部', '男主', '女主', '男配', '女配'];

/** 头像直径（上游 `Box(size = 48.dp)`）。 */
const AVATAR_SIZE: number = 48;
/** 列表项内边距（上游 `Row(padding = 12.dp)`）。 */
const ITEM_PADDING: number = 12;
/** 角色筛选 tab 行高度（上游 `AppTabRow` 固定行高，不随内容伸缩）。 */
const ROLE_TAB_HEIGHT: number = 48;

@Component
export struct CharacterListPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E2E9';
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
  /** AI 识别人物暂不可用时的提示。 */
  onUnavailableAction: (message: string) => void = () => {};

  /** 唯一一份页面状态（上游 `CharacterListUiState` 6 字段，其中 aiSheet/isAiSheetVisible 本地无能力，不保留）。 */
  @State private uiState: CharacterListUiState = emptyCharacterListUiState('');
  /** 全量人物档案（未过滤），`applyFilter()` 的输入。 */
  @State private allProfiles: BookCharacterProfile[] = [];
  /** 顶栏折叠进度（本页无副标题，展开体 48vp）。 */
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const state: CharacterListUiState = emptyCharacterListUiState(this.bookUrl);
    state.isLoading = true;
    this.uiState = state;
    this.load();
  }

  /** 页面从后台回来时重刷（上游 `DisposableEffect` 的 `ON_RESUME -> onRefresh()`）。 */
  onPageShow(): void {
    this.load();
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  /** 上游 `BookCharacterListViewModel.load()`：取 200 条后按当前 roleFilter 过滤 + 按角色排序。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) {
      const empty: CharacterListUiState = emptyCharacterListUiState(this.bookUrl);
      empty.isLoading = false;
      this.uiState = empty;
      return;
    }
    appContainer().bookKnowledge.getCharacterProfiles(context, this.bookUrl, 200)
      .then((rows: BookCharacterProfile[]) => {
        this.allProfiles = rows;
        this.applyFilter();
      })
      .catch(() => {
        this.toast(Strings.get('character_load_failed'));
        const failed: CharacterListUiState = emptyCharacterListUiState(this.bookUrl);
        failed.isLoading = false;
        this.uiState = failed;
      });
  }

  /**
   * 上游 `BookCharacterListViewModel.applyFilter()`（:120-140）：
   * `filter { roleFilter.isEmpty() || it.role == roleFilter }.sortedBy { ROLE_ORDER[it.role] ?: 99 }`，
   * 再映射成 `CharacterListItemUi`（tags 用 `joinToString(", ")`）。
   */
  private applyFilter(): void {
    const filter: string = this.uiState.roleFilter;
    const matched: BookCharacterProfile[] = this.allProfiles
      .filter((profile: BookCharacterProfile): boolean => filter.length === 0 || profile.role === filter);
    matched.sort((left: BookCharacterProfile, right: BookCharacterProfile): number => {
      const leftOrder: number = characterRoleOrder(left.role);
      const rightOrder: number = characterRoleOrder(right.role);
      if (leftOrder !== rightOrder) { return leftOrder - rightOrder; }
      return left.name.localeCompare(right.name);
    });
    const items: CharacterListItemUi[] = matched.map((profile: BookCharacterProfile): CharacterListItemUi => {
      return {
        id: profile.id,
        name: profile.name,
        avatarUri: profile.avatarUri ?? '',
        role: profile.role,
        summary: profile.summary,
        tags: jsonArrayToList(profile.tagsJson).join(', ')
      };
    });
    const next: CharacterListUiState = {
      bookUrl: this.bookUrl,
      isLoading: false,
      roleFilter: filter,
      characters: items
    };
    this.uiState = next;
  }

  /** 上游 `SetRoleFilter`：改 state 后重跑 `applyFilter()`。 */
  private setRoleFilter(role: string): void {
    if (this.uiState.roleFilter === role) { return; }
    const next: CharacterListUiState = {
      bookUrl: this.uiState.bookUrl,
      isLoading: this.uiState.isLoading,
      roleFilter: role,
      characters: this.uiState.characters
    };
    this.uiState = next;
    this.applyFilter();
  }

  private roleLabel(role: string): string {
    if (role === 'male_lead') { return '男主'; }
    if (role === 'female_lead') { return '女主'; }
    if (role === 'male_supporting') { return '男配'; }
    if (role === 'female_supporting') { return '女配'; }
    return '';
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

  @Builder
  topActions() {
    TopBarButton({
      icon: 'profile',
      showDivider: false,
      accessibilityLabel: Strings.get('ai_identify_characters'),
      onSelect: () => this.onUnavailableAction('AI 识别人物需要接入 AI 能力后才能使用')
    })
  }

  /**
   * 五个角色筛选 tab（上游 `AppTabRow(tabTitles, selectedTabIndex, onTabSelected)`）。
   * 上游 AppTabRow 是固定高度的一行 tab，不是可伸缩容器 —— 这里必须给 Row 和每个 Column
   * 写死高度：只写 layoutWeight 会让 Column 在纵向也去抢父级高度（实测 tab 行被撑到整屏
   * 2832px，把下面的 List 挤成 0 高，空态提示因此不可见）。
   */
  @Builder
  roleTabs() {
    Row() {
      ForEach(ROLE_FILTER_LABELS, (label: string, index: number) => {
        Column() {
          Text(label).fontSize(LABEL_LARGE)
            .fontColor(this.uiState.roleFilter === ROLE_FILTER_VALUES[index]
              ? this.themeColorTextPrimary : this.themeColorOnSurfaceVariant)
            .fontWeight(this.uiState.roleFilter === ROLE_FILTER_VALUES[index] ? FontWeight.Medium : FontWeight.Normal)
            .width('100%').textAlign(TextAlign.Center)
          Row().width('100%').height(2)
            .backgroundColor(this.uiState.roleFilter === ROLE_FILTER_VALUES[index]
              ? this.themeColorTextPrimary : '#00000000')
        }
        .layoutWeight(1)
        .height(ROLE_TAB_HEIGHT)
        .justifyContent(FlexAlign.Center)
        .onClick(() => this.setRoleFilter(ROLE_FILTER_VALUES[index]))
      }, (label: string) => label)
    }
    .width('100%')
    .height(ROLE_TAB_HEIGHT)
  }

  /**
   * 上游 `CharacterListItem`（:250-330）：
   * `GlassCard(surfaceContainerLow){ Row(padding 12, spacedBy 12, CenterVertically){
   * 48dp 圆头像 + Column(weight 1f, spacedBy 2){ Row(name + role TextCard) + summary } } }`。
   */
  @Builder
  characterItem(item: CharacterListItemUi) {
    Row({ space: SPACE_12 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (item.avatarUri.length > 0) {
          Image(item.avatarUri).width(AVATAR_SIZE).height(AVATAR_SIZE)
            .borderRadius(AVATAR_SIZE / 2).objectFit(ImageFit.Cover)
        } else {
          AppGlyph({ name: 'profile', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
        }
      }
      .width(AVATAR_SIZE).height(AVATAR_SIZE).borderRadius(AVATAR_SIZE / 2)
      .backgroundColor(this.themeColorSurfaceContainerHighest)

      Column({ space: 2 }) {
        Row({ space: SPACE_8 }) {
          Text(item.name).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          if (this.roleLabel(item.role).length > 0) {
            KnowledgeTextCard({ text: this.roleLabel(item.role) })
          }
        }.width('100%').alignItems(VerticalAlign.Center)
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
    .onClick(() => this.onOpenDetail(item.id))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('book_characters'),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })
        this.roleTabs()

        if (this.uiState.isLoading && this.uiState.characters.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          List({ space: SPACE_8, scroller: this.scroller }) {
            if (this.uiState.characters.length === 0) {
              ListItem() {
                KnowledgeEmptyHint({ text: Strings.get('character_empty_hint') })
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

      // 上游 `AppFloatingActionButton(onClick = { AddCharacter }, icon = Add, tooltipText = add_character)`。
      Stack() {
        AppFab({
          icon: 'add',
          fabAccessibilityText: Strings.get('add_character'),
          onFabClick: () => this.onOpenDetail('')
        })
      }
      .padding({ right: SPACE_16, bottom: SPACE_16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
