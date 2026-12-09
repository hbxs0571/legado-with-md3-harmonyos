/**
 * 世界知识详情页，对齐上游 `ui/book/knowledge/BookKnowledgeDetailScreen.kt`（230 行）
 * 与 `BookKnowledgeDetailViewModel.kt`（208 行）。
 *
 * 上游形态：顶栏 `knowledge_detail` + `actions = { if (entryId != null) 删除; 保存 }`；
 * 内容 `Column(padding h16/v12, spacedBy 12)`：
 * 类型选择器（下拉八项）→ 标题 → 关键词标签 → 内容（多行）→ 起始章节 / 结束章节（并排）。
 *
 * 与上游一致：`priority` 字段在 UI 里**没有控件**（契约保留，界面不画）；
 * `save()` 标题为空报「标题不能为空」，章节号用 `toIntOrNull()`，空串即 null；
 * `load()` 用 `searchKnowledgeEntries(bookUrl, "", null, null, 200)` 再按 id 找（上游就是这么写的）。
 */
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppGlyph } from '../../components/AppGlyph';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { UiMenuPanel, UiMenuItem } from '../../components/UiMenu';
import { SPACE_12, SPACE_16, SPACE_24, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, LABEL_MEDIUM, TITLE_MEDIUM } from '../../components/typography/TypographyTokens';
import {
  KNOWLEDGE_CARD_RADIUS, KnowledgeEditFieldCard, KnowledgeFlowTagEditor
} from '../../components/knowledge/KnowledgeShared';
import {
  KnowledgeDetailUiState, emptyKnowledgeDetailUiState, jsonArrayToList, listToJsonArray
} from '../../data/model/KnowledgeContract';
import {
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BK_TYPE_FACTION, BK_TYPE_LOCATION, BK_TYPE_OBJECT,
  BK_TYPE_TERMINOLOGY, BK_TYPE_THEME, BK_TYPE_TIMELINE, BK_TYPE_WORLD_RULE, BK_TYPE_STYLE,
  BookKnowledgeRepository, BookKnowledgeEntry
} from '../../data/repository/BookKnowledgeRepository';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 类型下拉的取值与文案，顺序照上游 `KNOWLEDGE_TYPE_LABELS`（8 项）。 */
const TYPE_VALUES: string[] = [
  BK_TYPE_WORLD_RULE, BK_TYPE_LOCATION, BK_TYPE_FACTION, BK_TYPE_OBJECT,
  BK_TYPE_TERMINOLOGY, BK_TYPE_TIMELINE, BK_TYPE_STYLE, BK_TYPE_THEME
];
const TYPE_LABELS: string[] = ['世界规则', '地点', '势力', '物品', '术语', '时间线', '风格', '主题'];
/** 类型下拉面板宽度（本地 `UiMenuPanel` 默认 260）。 */
const TYPE_MENU_WIDTH: number = 260;

@Component
export struct KnowledgeDetailPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorScrim') themeColorScrim: string = '#66000000';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  @Prop bookUrl: string = '';
  /** 知识条目 id；空串表示新建。 */
  @Prop entryId: string = '';
  onBack: () => void = () => {};

  @State private uiState: KnowledgeDetailUiState = emptyKnowledgeDetailUiState('', '');
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  @State private showDeleteDialog: boolean = false;
  @State private typeMenuVisible: boolean = false;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const state: KnowledgeDetailUiState = emptyKnowledgeDetailUiState(this.bookUrl, this.entryId);
    state.isLoading = this.entryId.length > 0;
    this.uiState = state;
    if (this.entryId.length > 0) { this.load(); }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private copyState(): KnowledgeDetailUiState {
    const source: KnowledgeDetailUiState = this.uiState;
    const next: KnowledgeDetailUiState = emptyKnowledgeDetailUiState(source.bookUrl, source.entryId);
    next.isLoading = source.isLoading;
    next.isSaving = source.isSaving;
    next.type = source.type;
    next.title = source.title;
    next.content = source.content;
    next.keywords = source.keywords.slice();
    next.keywordInput = source.keywordInput;
    next.scopeStartChapter = source.scopeStartChapter;
    next.scopeEndChapter = source.scopeEndChapter;
    next.priority = source.priority;
    return next;
  }

  /** 上游 `load()`：`searchKnowledgeEntries(bookUrl, "", null, null, 200)` 再按 id 找。 */
  private load(): void {
    const context = this.ctx();
    if (context === undefined || this.bookUrl.length === 0) { return; }
    appContainer().bookKnowledge.searchKnowledgeEntries(context, this.bookUrl, '', undefined, undefined, 200)
      .then((entries: BookKnowledgeEntry[]) => {
        const found: BookKnowledgeEntry | undefined =
          entries.find((entry: BookKnowledgeEntry): boolean => entry.id === this.entryId);
        if (found === undefined) {
          this.toast(Strings.get('knowledge_not_found'));
          const missing: KnowledgeDetailUiState = this.copyState();
          missing.isLoading = false;
          this.uiState = missing;
          return;
        }
        const next: KnowledgeDetailUiState = emptyKnowledgeDetailUiState(this.bookUrl, found.id);
        next.type = found.type;
        next.title = found.title;
        next.content = found.content;
        next.keywords = jsonArrayToList(found.keywordsJson);
        next.scopeStartChapter = found.scopeStartChapter === undefined
          ? '' : `${found.scopeStartChapter}`;
        next.scopeEndChapter = found.scopeEndChapter === undefined ? '' : `${found.scopeEndChapter}`;
        next.priority = found.priority;
        this.uiState = next;
      })
      .catch(() => {
        const failed: KnowledgeDetailUiState = this.copyState();
        failed.isLoading = false;
        this.uiState = failed;
        this.toast('加载失败');
      });
  }

  private setField(field: string, value: string): void {
    const next: KnowledgeDetailUiState = this.copyState();
    if (field === 'title') { next.title = value; }
    else if (field === 'content') { next.content = value; }
    else if (field === 'scopeStart') { next.scopeStartChapter = value; }
    else if (field === 'scopeEnd') { next.scopeEndChapter = value; }
    this.uiState = next;
  }

  private addKeyword(tag: string): void {
    const trimmed: string = tag.trim();
    if (trimmed.length === 0) { return; }
    const next: KnowledgeDetailUiState = this.copyState();
    if (!next.keywords.includes(trimmed)) { next.keywords.push(trimmed); }
    next.keywordInput = '';
    this.uiState = next;
  }

  private removeKeyword(index: number): void {
    const next: KnowledgeDetailUiState = this.copyState();
    if (index >= 0 && index < next.keywords.length) { next.keywords.splice(index, 1); }
    this.uiState = next;
  }

  /** 上游 `save()`：标题空报错；章节号 `toIntOrNull()`；成功回填 entryId。 */
  private save(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const state: KnowledgeDetailUiState = this.uiState;
    const title: string = state.title.trim();
    if (title.length === 0) {
      this.toast(Strings.get('knowledge_title_empty'));
      return;
    }
    const now: number = Date.now();
    const entry: BookKnowledgeEntry = {
      id: state.entryId.length > 0 ? state.entryId : KnowledgeDetailPage.newId(),
      bookUrl: this.bookUrl,
      type: state.type,
      title: title,
      keywordsJson: listToJsonArray(state.keywords),
      content: state.content,
      scopeStartChapter: KnowledgeDetailPage.parseIntOrUndefined(state.scopeStartChapter),
      scopeEndChapter: KnowledgeDetailPage.parseIntOrUndefined(state.scopeEndChapter),
      priority: state.priority,
      source: BK_SOURCE_USER,
      confidence: 1,
      evidenceJson: '[]',
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    const saving: KnowledgeDetailUiState = this.copyState();
    saving.isSaving = true;
    this.uiState = saving;
    appContainer().bookKnowledge.upsertKnowledgeEntry(context, entry)
      .then(() => {
        const done: KnowledgeDetailUiState = this.copyState();
        done.isSaving = false;
        done.entryId = entry.id;
        this.uiState = done;
        this.toast('已保存');
      })
      .catch(() => {
        const failed: KnowledgeDetailUiState = this.copyState();
        failed.isSaving = false;
        this.uiState = failed;
        this.toast('保存失败');
      });
  }

  private deleteEntry(): void {
    const context = this.ctx();
    if (context === undefined) { return; }
    const entryId: string = this.uiState.entryId;
    if (entryId.length === 0) { return; }
    appContainer().bookKnowledge.deleteKnowledgeEntry(context, entryId)
      .then(() => { this.onBack(); })
      .catch(() => { this.toast(Strings.get('delete_failed')); });
  }

  /** 上游 `toIntOrNull()`：解析失败即 null（本地用 undefined 表达）。 */
  private static parseIntOrUndefined(raw: string): number | undefined {
    const trimmed: string = raw.trim();
    if (trimmed.length === 0) { return undefined; }
    const value: number = Number.parseInt(trimmed, 10);
    return Number.isNaN(value) ? undefined : value;
  }

  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  private typeLabel(): string {
    const index: number = TYPE_VALUES.indexOf(this.uiState.type);
    return index >= 0 ? TYPE_LABELS[index] : '—';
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

  /** 上游 `actions = { if (entryId != null) Delete; Save }`。 */
  @Builder
  topActions() {
    Row() {
      if (this.uiState.entryId.length > 0) {
        TopBarButton({
          icon: 'delete',
          showDivider: false,
          accessibilityLabel: '删除',
          onSelect: () => { this.showDeleteDialog = true; }
        })
      }
      TopBarButton({
        icon: 'profileSave',
        showDivider: false,
        accessibilityLabel: '保存',
        onSelect: () => this.save()
      })
    }
  }

  /** 上游 `KnowledgeTypeSelector`：标题「类型」+ 下拉卡（值 + 八项菜单）。 */
  @Builder
  typeSelector() {
    Column({ space: SPACE_8 }) {
      Text('类型').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      Row() {
        Text(this.typeLabel()).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurface)
          .layoutWeight(1).textAlign(TextAlign.Start)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }
      .width('100%')
      .padding(KNOWLEDGE_CARD_RADIUS)
      .borderRadius(KNOWLEDGE_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.typeMenuVisible = true; })
      .bindPopup(this.typeMenuVisible, {
        builder: () => { this.typeMenu() },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: TYPE_MENU_WIDTH,
        onStateChange: (event) => {
          if (!event.isVisible) { this.typeMenuVisible = false; }
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  typeMenu() {
    UiMenuPanel({
      items: KnowledgeDetailPage.typeMenuItems(this.uiState.type),
      panelWidth: TYPE_MENU_WIDTH,
      onSelect: (key: string) => {
        const next: KnowledgeDetailUiState = this.copyState();
        next.type = key;
        this.uiState = next;
        this.typeMenuVisible = false;
      }
    })
  }

  private static typeMenuItems(selected: string): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let index = 0; index < TYPE_VALUES.length; index++) {
      items.push({
        key: TYPE_VALUES[index],
        title: TYPE_LABELS[index],
        selected: TYPE_VALUES[index] === selected
      });
    }
    return items;
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: Strings.get('knowledge_detail'),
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
              this.typeSelector()

              KnowledgeEditFieldCard({
                label: '标题',
                value: this.uiState.title,
                multiline: false,
                onValueChange: (value: string) => this.setField('title', value)
              })

              KnowledgeFlowTagEditor({
                title: Strings.get('knowledge_keywords'),
                tags: this.uiState.keywords,
                showCloseIcon: false,
                onAddTag: (tag: string) => this.addKeyword(tag),
                onRemoveTag: (index: number) => this.removeKeyword(index)
              })

              KnowledgeEditFieldCard({
                label: '内容',
                value: this.uiState.content,
                multiline: true,
                onValueChange: (value: string) => this.setField('content', value)
              })

              Row({ space: SPACE_12 }) {
                Column() {
                  KnowledgeEditFieldCard({
                    label: Strings.get('knowledge_scope_start'),
                    value: this.uiState.scopeStartChapter,
                    multiline: false,
                    onValueChange: (value: string) => this.setField('scopeStart', value)
                  })
                }.layoutWeight(1)
                Column() {
                  KnowledgeEditFieldCard({
                    label: Strings.get('knowledge_scope_end'),
                    value: this.uiState.scopeEndChapter,
                    multiline: false,
                    onValueChange: (value: string) => this.setField('scopeEnd', value)
                  })
                }.layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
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

      if (this.showDeleteDialog) {
        Column() {
          AppAlertDialog({
            title: '删除',
            text: Strings.get('sure_delete'),
            confirmText: '删除',
            dismissText: '取消',
            onConfirm: () => {
              this.showDeleteDialog = false;
              this.deleteEntry();
            },
            onDismiss: () => { this.showDeleteDialog = false; }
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
