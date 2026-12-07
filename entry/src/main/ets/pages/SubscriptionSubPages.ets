/**
 * 订阅页的三个子页：规则订阅、订阅源管理。
 *
 * 规则订阅页（`SubscriptionRulesPage`）是容器驱动的真实现，逐项对齐上游
 * `ui/rss/subscription/RuleSubScreen.kt`（304 行）与 `RuleSubViewModel.kt`（148 行）：
 *   - 列表 / 搜索 / 多选 / 全选 / 反选 / 清空 / 批量删除 / 单条删除 / 排序重置 / 新增 /
 *     编辑 / 保存 / 打开（按订阅类型四分支）；
 *   - 顶栏在选择态换成关闭图标，动作区隐藏搜索与溢出菜单（上游 `DynamicTopAppBar.kt`）；
 *   - 选择底栏四钮：全选、反选、删除（`secondaryContainer` 底）、更多（上游 `SelectionBottomBar`）；
 *   - 空态颜文字可点击换脸（上游 `EmptyMessage` 的 `faces` + `onFaceClick`）；
 *   - 编辑对话框：名称 / URL / 订阅类型两列网格 CheckboxItem（上游 `RuleSubEditDialog`）。
 *
 * 「打开」的四分支对齐上游 `RuleSubRouteScreen` 的 `when (ruleSub.type)`：
 *   - `BOOK_SOURCE` → 交给宿主跳书源管理页并带 URL 直接导入（`onImportBookSource`）；
 *   - `RSS_SOURCE` → 本页内用 `ImportRssSourceViewModel.importSource` 拉取并弹导入面板；
 *   - `REPLACE_RULE` → 本页内用 `ImportReplaceRuleViewModel.import`；
 *   - `AUTO` → `OnLineImportViewModel.determineType` 取内容，再按 `AssociationDetectViewModel`
 *     识别的类型分派到对应容器（上游 `OnLineImportActivity` 的 importJson 段）。
 *
 * 订阅源管理页（`SubscriptionSourceManagePage`）本批仍是壳，上游对应模块
 * `ui/rss/source/manage/RssSourceScreen.kt`（418 行）+ `RssSourceViewModel.kt`（422 行）
 * + 编辑页（104+151+60+62 行）+ 调试页（193+100+40+30 行）共 1580 行，是独立模块，未开工。
 */
import { Context } from '@kit.AbilityKit';
import { DURATION_FADE } from '../components/UiTokens';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppGlyph } from '../components/AppGlyph';
import { AppTopBar, TopBarButton, TopBarBackButton } from '../components/TopBar';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogCheckRow, DialogTextInput } from '../components/DialogInputs';
import { ImportRulesPanel } from '../components/ImportRulesPanel';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { HEADLINE_MEDIUM, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { RuleSub } from '../model/RuleSub';
import {
  RULE_SUB_TYPE_BOOK_SOURCE, RULE_SUB_TYPE_LABELS, RULE_SUB_TYPE_RSS_SOURCE,
  RULE_SUB_TYPE_REPLACE_RULE, RuleSubEffect, RuleSubIntent, RuleSubUiState,
  emptyRuleSubUiState, ruleSubIntentAdd, ruleSubIntentClearSelection, ruleSubIntentDelete,
  ruleSubIntentDeleteSelected, ruleSubIntentDismissEditor, ruleSubIntentEdit,
  ruleSubIntentInvertSelection, ruleSubIntentOpen, ruleSubIntentResetOrder,
  ruleSubIntentSave, ruleSubIntentSearch, ruleSubIntentSelectAll,
  ruleSubIntentToggleSearch, ruleSubIntentToggleSelection
} from '../domain/contract/RuleSubContract';
import {
  ImportRulesEffect, ImportRulesEffectKind, ImportRulesIntent, ImportRulesUiStateModel,
  emptyImportRulesUiState
} from '../domain/contract/ImportRulesContract';
import { RuleSubViewModel } from '../viewmodel/RuleSubViewModel';
import { ImportRssSourceViewModel } from '../viewmodel/ImportRssSourceViewModel';
import { ImportReplaceRuleViewModel } from '../viewmodel/ImportReplaceRuleViewModel';
import { OnLineImportViewModel, OnLineImportEffect, OnLineImportEffectKind } from '../viewmodel/OnLineImportViewModel';
import { AssociationDetectViewModel } from '../viewmodel/AssociationDetectViewModel';
import { AssociationRuleType } from '../viewmodel/BaseAssociationViewModel';
import { ImportTextSource } from '../data/ImportTextSource';
import { appContainer } from '../di/AppContainer';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const SUB_PAGES_MENU_WIDTH: number = 260;

/** 上游 `EmptyMessage.kt` 的 `faces` 默认值（七个颜文字，一字不改）。 */
const SUBSCRIPTION_EMPTY_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)', '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];

/** 列表底部预留高度（上游 `adaptiveContentPadding(bottom = 120.dp)`）。 */
const RULES_LIST_BOTTOM: number = 120;

/**
 * 规则订阅页。
 *
 * 上游 `RuleSubRouteScreen(onBackClick, onImportBookSource)`：
 * 本页只把「书源类型」这一支交回宿主（`onImportBookSource`），其余三支在页内消化 ——
 * 因为上游那三支是 `showDialogFragment(ImportXxxDialog(...))`，对话框在本页之上弹出。
 */
@Component
export struct SubscriptionRulesPage {
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#EDEEF2';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#DCE7C8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('appBottomInset') appBottomInset: number = 0;

  onBack: () => void = () => {};
  /** 上游 `onImportBookSource(url)`：宿主跳到书源管理页并带 URL 直接导入。 */
  onImportBookSource: (url: string) => void = (_url: string) => {};
  /** 提示文案（原 `onUnavailableAction` 的用途收窄成「告知结果」）。 */
  onMessage: (message: string) => void = (_message: string) => {};

  @State uiState: RuleSubUiState = emptyRuleSubUiState();
  @State collapsedHeader: boolean = false;
  @State moreMenuVisible: boolean = false;
  @State faceIndex: number = Math.floor(Math.random() * SUBSCRIPTION_EMPTY_FACES.length);
  /**
   * 当前弹层模式。同一节点上叠多个 `bindSheet` 只有最后一个生效
   * （`pages/rss/RssFavoritesPage.ets` 的 `groupSheet` 已踩过这个坑），
   * 所以编辑框与导入面板合成一个变量、只挂一个 `bindSheet`：
   * `''` 关闭 / `'editor'` 编辑框 / `'import'` 导入面板。
   */
  @State sheetMode: string = '';
  @State draftName: string = '';
  @State draftUrl: string = '';
  @State draftType: number = 0;
  /** 待保存的那条（上游 `cachedRule`）。 */
  private cachedRule: RuleSub | undefined = undefined;
  @State importTitle: string = '';
  @State importState: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private importKind: string = '';

  private model: RuleSubViewModel | undefined = undefined;
  private rssImportModel: ImportRssSourceViewModel | undefined = undefined;
  private replaceImportModel: ImportReplaceRuleViewModel | undefined = undefined;
  private onlineImportModel: OnLineImportViewModel | undefined = undefined;
  private detectModel: AssociationDetectViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
    if (this.rssImportModel !== undefined) {
      this.rssImportModel.dispose();
      this.rssImportModel = undefined;
    }
    if (this.replaceImportModel !== undefined) {
      this.replaceImportModel.dispose();
      this.replaceImportModel = undefined;
    }
    if (this.onlineImportModel !== undefined) {
      this.onlineImportModel.dispose();
      this.onlineImportModel = undefined;
    }
    if (this.detectModel !== undefined) {
      this.detectModel.dispose();
      this.detectModel = undefined;
    }
  }

  private bindModel(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model = new RuleSubViewModel();
    this.model = model;
    model.bindStateSink((state: RuleSubUiState): void => {
      this.uiState = state;
      this.syncEditor(state);
    });
    model.bindEffectSink((effect: RuleSubEffect): void => this.onRuleSubEffect(effect));
    model.initialize(context);
  }

  /** 上游 `RuleSubEditDialog` 的 `remember(cachedRule)`：换了一条就重置草稿。 */
  private syncEditor(state: RuleSubUiState): void {
    const editing = state.editingRule;
    if (editing === undefined) {
      // 只关编辑框；导入面板可能正开着，别一起关掉。
      if (this.sheetMode === 'editor') {
        this.sheetMode = '';
      }
      this.cachedRule = undefined;
      return;
    }
    if (this.cachedRule !== undefined && this.cachedRule.id === editing.id) {
      return;
    }
    this.cachedRule = editing;
    this.draftName = editing.name;
    this.draftUrl = editing.url;
    this.draftType = editing.type;
    this.sheetMode = 'editor';
  }

  private dispatch(intent: RuleSubIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  private inSelectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  private isSelected(rule: RuleSub): boolean {
    return this.uiState.selectedIds.includes(`${rule.id}`);
  }

  private changeFace(): void {
    this.faceIndex = (this.faceIndex + 1) % SUBSCRIPTION_EMPTY_FACES.length;
  }

  // ---- 效果 ----

  /**
   * 上游 `RuleSubRouteScreen` 的 `when (ruleSub.type)` 四分支。
   *
   * 书源那支交回宿主；其余三支本页内起导入容器。
   */
  private onRuleSubEffect(effect: RuleSubEffect): void {
    if (effect.kind === 'ShowMessage') {
      this.onMessage(effect.message);
      return;
    }
    if (effect.kind !== 'OpenRule' || effect.rule === undefined) {
      return;
    }
    const rule: RuleSub = effect.rule;
    switch (rule.type) {
      case RULE_SUB_TYPE_BOOK_SOURCE:
        this.onImportBookSource(rule.url);
        break;
      case RULE_SUB_TYPE_RSS_SOURCE:
        this.startRssImport(rule.url);
        break;
      case RULE_SUB_TYPE_REPLACE_RULE:
        this.startReplaceImport(rule.url);
        break;
      default:
        this.startAutoImport(rule.url);
        break;
    }
  }

  private importContext(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  private bindImportState(model: ImportRssSourceViewModel | ImportReplaceRuleViewModel): void {
    model.bindStateSink((state: ImportRulesUiStateModel): void => {
      this.importState = state.clone();
    });
    model.bindEffectSink((effect: ImportRulesEffect): void => this.onImportEffect(effect));
  }

  private onImportEffect(effect: ImportRulesEffect): void {
    if (effect.kind === ImportRulesEffectKind.Failed) {
      this.onMessage(effect.message);
      return;
    }
    this.onMessage(`导入完成：${effect.message} 条`);
    this.sheetMode = '';
    if (this.model !== undefined) {
      this.model.reload();
    }
  }

  /** 订阅源：上游 `showDialogFragment(ImportRssSourceDialog(url))`。 */
  private startRssImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.rssImportModel === undefined) {
      const model = new ImportRssSourceViewModel(appContainer().rssSource);
      this.bindImportState(model);
      this.rssImportModel = model;
    }
    this.importKind = 'rss';
    this.importTitle = '导入订阅源';
    this.sheetMode = 'import';
    this.rssImportModel.importSource(context, url);
  }

  /** 替换规则：上游 `showDialogFragment(ImportReplaceRuleDialog(url))`。 */
  private startReplaceImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.replaceImportModel === undefined) {
      const model = new ImportReplaceRuleViewModel(appContainer().replaceRule);
      this.bindImportState(model);
      this.replaceImportModel = model;
    }
    this.importKind = 'replace';
    this.importTitle = '导入替换规则';
    this.sheetMode = 'import';
    this.replaceImportModel.import(context, url);
  }

  /**
   * 自动识别：上游 `legado://import/importonline?src=...` → `OnLineImportActivity`。
   *
   * `determineType` 拿到 `ImportJson(uri)` 后，本页读文本、用
   * `AssociationDetectViewModel.detect` 判类型，再分派到对应容器（上游 `importJson` 段）。
   */
  private async startAutoImport(url: string): Promise<void> {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.onlineImportModel === undefined) {
      const model = new OnLineImportViewModel(appContainer().readStyleGateway);
      model.bindEffectSink((effect: OnLineImportEffect): void => this.onOnlineImportEffect(effect));
      this.onlineImportModel = model;
    }
    await this.onlineImportModel.determineType(context, url);
  }

  private onOnlineImportEffect(effect: OnLineImportEffect): void {
    if (effect.kind === OnLineImportEffectKind.Failed) {
      this.onMessage(effect.message);
      return;
    }
    if (effect.kind === OnLineImportEffectKind.ReadConfigImported) {
      this.onMessage(`导入排版成功：${effect.message}`);
      return;
    }
    // `ImportJson`：读回文本再识别类型。
    this.dispatchDetectedJson(effect.message);
  }

  /** 上游 `OnLineImportActivity` 的 `importJson(uri)` 段：识别类型后分派。 */
  private dispatchDetectedJson(uri: string): void {
    if (this.detectModel === undefined) {
      this.detectModel = new AssociationDetectViewModel();
    }
    let text = '';
    try {
      text = ImportTextSource.readUriText(uri);
    } catch (error) {
      this.onMessage(`读取导入内容失败：${error instanceof Error ? error.message : String(error)}`);
      return;
    }
    const result = this.detectModel.detect(text);
    if (result.type === AssociationRuleType.NONE) {
      this.onMessage('格式不对');
      return;
    }
    if (result.type === AssociationRuleType.BOOK_SOURCE) {
      this.onMessage('这是书源文件，请在书源管理页导入');
      return;
    }
    if (result.type === AssociationRuleType.RSS_SOURCE) {
      this.startRssImport(uri);
      return;
    }
    if (result.type === AssociationRuleType.REPLACE_RULE) {
      this.startReplaceImport(uri);
      return;
    }
    // 主题 / 词典 / TXT 目录 / HTTP TTS 不在这条入口的分派表里，如实告知。
    this.onMessage(`识别为 ${result.type}，请在对应的规则页导入`);
  }

  private onImportPanelIntent(intent: ImportRulesIntent): void {
    if (this.importKind === 'rss' && this.rssImportModel !== undefined) {
      this.rssImportModel.onIntent(intent);
      return;
    }
    if (this.importKind === 'replace' && this.replaceImportModel !== undefined) {
      this.replaceImportModel.onIntent(intent);
    }
  }

  // ---- 顶栏 ----

  @Builder
  private navSlot() {
    if (this.inSelectionMode()) {
      TopBarButton({
        icon: 'profileClose',
        showDivider: false,
        accessibilityLabel: '取消选择',
        onSelect: () => { this.dispatch(ruleSubIntentClearSelection()); }
      })
    } else {
      TopBarBackButton({ onSelect: () => this.onBack() })
    }
  }

  @Builder
  private moreMenu() {
    UiMenuPanel({
      items: [{ key: 'sort', title: '排序' } as UiMenuItem],
      panelWidth: SUB_PAGES_MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        if (key === 'sort') {
          this.dispatch(ruleSubIntentResetOrder());
        }
      }
    })
  }

  @Builder
  private topActions() {
    // 上游 `DynamicTopAppBar.kt`：选择态默认隐藏搜索与溢出菜单。
    if (!this.inSelectionMode()) {
      TopBarButton({
        icon: 'search',
        showDivider: false,
        accessibilityLabel: '搜索',
        onSelect: () => {
          const next: boolean = !this.uiState.interaction.isSearchMode;
          this.dispatch(ruleSubIntentToggleSearch(next));
        }
      })
      TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: '更多菜单' })
        .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
        .bindPopup(this.moreMenuVisible, {
          builder: this.moreMenu,
          placement: Placement.BottomRight,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: SUB_PAGES_MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => { this.moreMenuVisible = event.isVisible; }
        })
    }
  }

  // ---- 列表 ----

  @Builder
  private searchBar() {
    Row() {
      AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
      TextInput({ placeholder: '搜索…', text: this.uiState.searchKey })
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent).layoutWeight(1)
        .onChange((value: string) => { this.dispatch(ruleSubIntentSearch(value)); })
    }.width('100%').padding({ left: 14, right: 14, top: 9, bottom: 9 })
      .margin({ left: 16, right: 16, bottom: 8 })
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
        (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
      .borderRadius(22)
      .backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` :
        $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
  }

  @Builder
  private emptyState() {
    Column() {
      Text(SUBSCRIPTION_EMPTY_FACES[this.faceIndex])
        .fontSize(HEADLINE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .margin({ bottom: 8 }).onClick(() => this.changeFace())
      Text('还没有规则订阅！').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .textAlign(TextAlign.Center)
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
  }

  /** 副标题两行：`类型\nURL`（上游 `"${typeArray...}\n${ruleSub.url}"`）。 */
  @Builder
  private ruleSubtitle(rule: RuleSub) {
    Column() {
      Text(RULE_SUB_TYPE_LABELS[rule.type] !== undefined ? RULE_SUB_TYPE_LABELS[rule.type] : '')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).maxLines(1)
      Text(rule.url)
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }.alignItems(HorizontalAlign.Start)
  }

  /**
   * 行尾：编辑按钮 + 更多菜单。
   *
   * 上游 `SelectionItemCard(onClickEdit = { Edit(rule) }, dropdownContent = { Delete(rule) })`；
   * 本地 `SelectionItemCard` 没有 `onClickEdit`/`dropdownContent` 参数，两个都走
   * `trailingAction` 插槽。菜单必须用 `bindMenu`：整行 `.onClick` 会抢掉自绘浮层的手势
   * （结论同 `pages/rss/RssFavoritesPage.ets:255-258`）。
   */
  @Builder
  private rowTrailing(rule: RuleSub) {
    Row({ space: 4 }) {
      SmallPlainIconButton({
        icon: 'edit',
        label: '编辑',
        onSelect: () => { this.dispatch(ruleSubIntentEdit(rule)); }
      })
      Stack() {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextTertiary })
      }
      .width(32).height(32).borderRadius(16)
      .accessibilityText('更多')
      .bindMenu([
        {
          value: '删除',
          action: (): void => { this.dispatch(ruleSubIntentDelete(rule)); }
        }
      ])
    }
  }

  @Builder
  private ruleRow(rule: RuleSub) {
    SelectionItemCard({
      title: rule.name,
      subtitle: '',
      isSelected: this.isSelected(rule),
      inSelectionMode: this.inSelectionMode(),
      hasTrailingAction: true,
      hasSupportingContent: true,
      contentDescription: rule.name,
      supportingContent: () => { this.ruleSubtitle(rule) },
      trailingAction: () => { this.rowTrailing(rule) },
      onToggleSelection: () => {
        if (this.inSelectionMode()) {
          this.dispatch(ruleSubIntentToggleSelection(rule));
        } else {
          this.dispatch(ruleSubIntentOpen(rule));
        }
      }
    })
  }

  /** 上游 `SelectionBottomBar`：全选 / 反选 / 删除 / 更多（次要动作）。 */
  @Builder
  private selectionBar() {
    Row({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText('全选')
        .onClick(() => { this.dispatch(ruleSubIntentSelectAll()); })
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileRefresh', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText('反选')
        .onClick(() => { this.dispatch(ruleSubIntentInvertSelection()); })
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSecondaryContainer })
      }.width(64).height(48).justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorSecondaryContainer).borderRadius(24)
        .accessibilityText('删除')
        .onClick(() => { this.showDeleteConfirm = true; })
    }.padding({ left: 8, right: 8, top: 8, bottom: 8 })
      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(28)
      .margin({ bottom: 16 + this.appBottomInset })
  }

  @State showDeleteConfirm: boolean = false;

  build() {
    Column() {
      AppTopBar({
        title: this.inSelectionMode() ?
          `已选择 ${this.uiState.selectedIds.length}/${this.uiState.items.length}` : '规则',
        subtitle: '',
        collapsed: this.collapsedHeader,
        hasNavigation: true,
        navigationIcon: () => { this.navSlot() },
        actions: () => { this.topActions() }
      })

      if (this.uiState.interaction.isSearchMode) {
        this.searchBar()
      }

      Stack({ alignContent: Alignment.Bottom }) {
        if (this.uiState.items.length === 0) {
          this.emptyState()
        } else {
          List({ space: 8, scroller: this.listScroller }) {
            ForEach(this.uiState.items, (rule: RuleSub) => {
              ListItem() {
                this.ruleRow(rule)
              }
            },
              // ArkUI 的 `ForEach` 按 key 做 diff：key 不变就复用旧组件，行内文本不会重渲染。
              // 上游 Compose `items(state.items, key = { it.id })` 没这个问题（数据变了就重组），
              // 所以这里必须把「影响这一行渲染的字段」全编进 key —— 只放 id 会让改类型/改名后
              // 列表停在旧值上，要等整页重建才更新。
              (rule: RuleSub) => `${rule.id}|${rule.name}|${rule.url}|${rule.type}|${this.isSelected(rule) ? 1 : 0}`)
          }
          .width('100%').height('100%')
          .padding({ left: 16, right: 16, bottom: RULES_LIST_BOTTOM + this.appBottomInset })
          .scrollBar(BarState.Off)
        }
        if (this.inSelectionMode()) {
          this.selectionBar()
        }
      }.layoutWeight(1)

      // 上游 `RuleListScaffold` 的默认 FAB（`AppFloatingActionButton(Add)`）。
      if (!this.inSelectionMode()) {
        Row() {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'add', glyphSize: 24, tint: '#DDE3FF' })
          }.width(56).height(56).backgroundColor('#4D5C8D').borderRadius(18)
            .onClick(() => { this.dispatch(ruleSubIntentAdd()); })
            .accessibilityText('添加')
        }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, top: 8, bottom: 8 + this.appBottomInset })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
      (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    // 编辑框与导入面板共用一个 `bindSheet`：同一节点叠两个只有最后一个生效，
    // 那会让导入面板永远弹不出来（`RssFavoritesPage.ets` 的 `groupSheet` 已记过这个坑）。
    .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
      height: this.sheetMode === 'import' ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        if (this.sheetMode === 'editor') {
          this.dispatch(ruleSubIntentDismissEditor());
        }
        this.sheetMode = '';
      }
    })
    // 删除确认（上游 `RuleListScaffold` 的 `AppAlertDialog(sure_del)`）。
    .bindContentCover(this.showDeleteConfirm, this.deleteConfirm(), {
      modalTransition: ModalTransition.DEFAULT
    })
  }

  @Builder
  private deleteConfirm() {
    Column() {
      AppAlertDialog({
        title: '删除',
        text: '是否确认删除?',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          this.showDeleteConfirm = false;
          this.dispatch(ruleSubIntentDeleteSelected());
        },
        onDismiss: () => { this.showDeleteConfirm = false; }
      })
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Center)
    .backgroundColor('#66000000')
  }

  /** 唯一 `bindSheet` 的内容分发：`'import'` 走导入面板，其余走编辑框。 */
  @Builder
  private sheetContent() {
    if (this.sheetMode === 'import') {
      this.importPanel()
    } else {
      this.editDialog()
    }
  }

  @Builder
  private importPanel() {
    ImportRulesPanel({
      title: this.importTitle,
      state: this.importState,
      onIntent: (intent: ImportRulesIntent) => { this.onImportPanelIntent(intent); }
    })
  }

  /**
   * 编辑对话框，对齐上游 `RuleSubEditDialog`：
   * 名称 / URL / 订阅类型（两列网格 CheckboxItem，每行 2 个、不足补空位）。
   */
  @Builder
  private editDialog() {
    Column() {
      Row() {
        Text('规则订阅').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .onClick(() => { this.dispatch(ruleSubIntentDismissEditor()); })
      }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 16 })

      DialogTextInput({
        initialText: this.draftName,
        placeholder: '名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.draftName = value; }
      }).margin({ left: 18, right: 18, bottom: 12 })

      DialogTextInput({
        initialText: this.draftUrl,
        placeholder: 'URL',
        maxLines: 1,
        onValueChange: (value: string) => { this.draftUrl = value; }
      }).margin({ left: 18, right: 18, bottom: 12 })

      Text('订阅类型').fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold)
        .fontColor(this.themeColorTextTertiary).alignSelf(ItemAlign.Start)
        .margin({ left: 18, top: 6, bottom: 8 })

      // 上游 `CheckboxItem(title, checked = (index == type), onCheckedChange = { if (it) type = index })`
      // 是受控组件：勾选状态只由 `type` 单向决定，组件自身不存副本。
      // 这里同样用受控 `Checkbox().select(...)`，不复用 `DialogCheckRow`——后者把勾选状态放在
      // 自己的 `@State` 里（`aboutToAppear` 才读一次初值），点选后与页面状态会失步。
      Column({ space: 4 }) {
        ForEach([0, 2], (rowStart: number) => {
          Row({ space: 8 }) {
            ForEach([rowStart, rowStart + 1], (index: number) => {
              if (index < RULE_SUB_TYPE_LABELS.length) {
                Row() {
                  Checkbox()
                    .select(this.draftType === index)
                    .onChange((checked: boolean) => {
                      if (checked) {
                        this.draftType = index;
                      }
                    })
                  Text(RULE_SUB_TYPE_LABELS[index])
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
                    .margin({ left: 4 })
                }.layoutWeight(1)
              } else {
                Row().layoutWeight(1)
              }
            }, (index: number) => `rule_type_${index}`)
          }.width('100%')
        }, (rowStart: number) => `rule_type_row_${rowStart}`)
      }.width('100%').padding({ left: 18, right: 18 })

      Button('保存')
        .fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary)
        .backgroundColor(this.themeColorAccent).borderRadius(22)
        .margin({ top: 18, left: 18, right: 18, bottom: 24 })
        .onClick(() => {
          const base: RuleSub | undefined = this.cachedRule;
          if (base === undefined) {
            return;
          }
          const next: RuleSub = {
            id: base.id,
            name: this.draftName,
            url: this.draftUrl,
            type: this.draftType,
            customOrder: base.customOrder,
            autoUpdate: base.autoUpdate,
            update: base.update
          };
          this.dispatch(ruleSubIntentSave(next));
        })
    }.width('100%').padding({ bottom: 24 })
  }
}

@Component
export struct SubscriptionSourceManagePage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @State searchVisible: boolean = false;
  @State searchText: string = '';

  private moreMenuItems(): UiMenuItem[] {
    return [
      { key: 'group_manage', title: '分组管理' },
      { key: 'import_source', title: '导入订阅源' },
      { key: 'all', title: '全部' },
      { key: 'enabled', title: '已启用' },
      { key: 'disabled', title: '已禁用' },
      { key: 'need_login', title: '需登录' },
      { key: 'ungrouped', title: '未分组' }
    ];
  }

  @Builder
  private MoreMenu() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: SUB_PAGES_MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        if (key === 'group_manage') {
          this.onUnavailableAction('订阅源分组管理尚未迁移');
        } else if (key === 'import_source') {
          this.onUnavailableAction('订阅源导入尚未迁移');
        } else if (key === 'all') {
          this.onUnavailableAction('当前已显示全部订阅源');
        } else {
          this.onUnavailableAction('订阅源筛选尚未迁移');
        }
      }
    })
  }

  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  @State collapsedHeader: boolean = false;
  @State moreMenuVisible: boolean = false;

  @Builder subNavSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder subTopActions() {
    // 上游 RSS 页（`ui/main/rss/RssScreen.kt:166`）走 `ListScaffold` → `DynamicTopAppBar`，
    // 顶栏动作的文案在 `ui/widget/components/topbar/DynamicTopAppBar.kt`：搜索取
    // `R.string.search`（`:99-102`）、溢出菜单取 `R.string.more_menu`（`:110-113`）。
    TopBarButton({
      icon: 'search',
      showDivider: false,
      accessibilityLabel: '搜索',
      onSelect: () => { this.searchVisible = !this.searchVisible; }
    })
    TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: '更多菜单' })
      .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
      .bindPopup(this.moreMenuVisible, {
        builder: this.MoreMenu,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: SUB_PAGES_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.moreMenuVisible = event.isVisible; }
      })
  }

  build() {
    Column() {
      AppTopBar({
        title: '订阅源',
        subtitle: '全部',
        collapsed: this.collapsedHeader,
        hasNavigation: true,
        navigationIcon: () => { this.subNavSlot() },
        actions: () => { this.subTopActions() }
      })

      if (this.searchVisible) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: '搜索订阅源…', text: this.searchText })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .onChange((value: string) => this.searchText = value)
        }.width('100%').padding({ left: 14, right: 14, top: 9, bottom: 9 })
          .margin({ left: 16, right: 16, bottom: 8 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
      }

      Blank().layoutWeight(1)
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'add', glyphSize: 24, tint: '#DDE3FF' })
        }.width(50).height(50).backgroundColor('#4D5C8D').borderRadius(16)
          .onClick(() => this.onUnavailableAction('订阅源编辑页尚未迁移'))
          // 上游取 RssSourceScreen.kt:249 RuleListScaffold 默认 FAB add
          .accessibilityText('添加')
      }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, bottom: 16 })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
