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
 * 订阅源管理页（`SubscriptionSourceManagePage`）是容器驱动的真实现，逐项对齐上游
 * `ui/rss/source/manage/RssSourceScreen.kt`（418 行）与 `RssSourceViewModel.kt`（422 行）：
 *   - 列表 / 搜索 / 分组筛选 / 多选 / 全选 / 反选 / 拖拽排序（拖完自动落库）/ 单条删除 / 批量删除；
 *   - 行尾开关直接改 `enabled`（上游 `Update(item.source.copy(enabled = ...))`）、编辑、删除；
 *   - 选择底栏：全选 / 反选 / 更多（启用、禁用、添加分组、移除分组、导出、检查所选区间）/ 删除；
 *   - 溢出菜单：分组管理、导入订阅源（网络 / 本地 / 默认规则）、分组筛选（全部 / 已启用 /
 *     已禁用 / 需登录 / 未分组 / 各真实分组）；
 *   - 弹层：分组管理、分组名输入（加 / 移出分组）、文件选择、导入面板、删除确认。
 *
 * 编辑与新建走独立路由 `AppRoute.RSS_SOURCE_EDIT`（页面 `pages/RssSourceEditPage.ets`，
 * 对齐上游 `RssSourceEditScreen` 四 Tab 共 104 行 + 容器 151 行）：
 * 行尾编辑钮传当前 `sourceUrl`，FAB 传空串表示新建，两者都经 `onOpenSourceEdit` 请宿主切页
 * （上游 `RssSourceScreen.kt:291` 的 `onAddClick` 与 `:392` 的 `onClickEdit`）。
 */
import { Context } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { picker } from '@kit.CoreFileKit';
import { DURATION_FADE } from '../components/UiTokens';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppTopBar, TopBarButton, TopBarBackButton } from '../components/TopBar';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogCheckRow, DialogTextInput } from '../components/DialogInputs';
import { ImportRulesPanel } from '../components/ImportRulesPanel';
import { RssSourceImportPanel } from '../components/RssSourceImportPanel';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { HEADLINE_MEDIUM, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { RuleSub } from '../model/RuleSub';
import { RssSource } from '../model/RssSource';
import {
  RSS_SOURCE_FILTER_DISABLED, RSS_SOURCE_FILTER_ENABLED, RSS_SOURCE_FILTER_LOGIN,
  RSS_SOURCE_FILTER_NO_GROUP, RSS_SOURCE_PREFIX_GROUP, RssSourceEffect, RssSourceIntent,
  RssSourceItemUi, RssSourceUiState, emptyRssSourceUiState, rssSourceIntentAddSelectionToGroup,
  rssSourceIntentCancelImport, rssSourceIntentCheckSelectedInterval, rssSourceIntentDelete,
  rssSourceIntentDeleteGroup, rssSourceIntentDeleteGroups, rssSourceIntentDeleteSelection,
  rssSourceIntentDisableSelection, rssSourceIntentEnableSelection, rssSourceIntentExport,
  rssSourceIntentImport, rssSourceIntentImportDefault, rssSourceIntentMoveItem,
  rssSourceIntentRemoveSelectionFromGroup, rssSourceIntentSaveImportedRules,
  rssSourceIntentSaveSortOrder, rssSourceIntentSetGroupFilter, rssSourceIntentSetSearchMode,
  rssSourceIntentSetSearchQuery, rssSourceIntentSetSelection, rssSourceIntentToggleImportAll,
  rssSourceIntentToggleImportItem, rssSourceIntentToggleSelection, rssSourceIntentUpdate,
  rssSourceIntentUpdateGroup, rssSourceIntentUpload
} from '../domain/contract/RssSourceContract';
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
import { RssSourceViewModel } from '../viewmodel/RssSourceViewModel';
import { ImportRssSourceViewModel } from '../viewmodel/ImportRssSourceViewModel';
import { ImportReplaceRuleViewModel } from '../viewmodel/ImportReplaceRuleViewModel';
import { ImportThemeViewModel } from '../viewmodel/ImportThemeViewModel';
import { ImportDictRuleViewModel } from '../viewmodel/ImportDictRuleViewModel';
import { ImportTxtTocRuleViewModel } from '../viewmodel/ImportTxtTocRuleViewModel';
import { ImportHttpTtsViewModel } from '../viewmodel/ImportHttpTtsViewModel';
import { OnLineImportViewModel, OnLineImportEffect, OnLineImportEffectKind } from '../viewmodel/OnLineImportViewModel';
import { AssociationDetectViewModel } from '../viewmodel/AssociationDetectViewModel';
import { AssociationRuleType } from '../viewmodel/BaseAssociationViewModel';
import { ImportTextSource } from '../data/model/ImportTextSource';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const SUB_PAGES_MENU_WIDTH: number = 260;

/**
 * 共用 `ImportRulesPanel` 的六个导入容器。
 * 上游 `OnLineImportActivity.importJson` 把这六类都弹成 `ImportXxxDialog`，
 * 本地统一收进本页的 import 弹层，按 `importKind` 回投到对应容器。
 */
type BoundImportModel = ImportRssSourceViewModel | ImportReplaceRuleViewModel
  | ImportThemeViewModel | ImportDictRuleViewModel | ImportTxtTocRuleViewModel | ImportHttpTtsViewModel;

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
  private themeImportModel: ImportThemeViewModel | undefined = undefined;
  private dictImportModel: ImportDictRuleViewModel | undefined = undefined;
  private txtTocImportModel: ImportTxtTocRuleViewModel | undefined = undefined;
  private httpTtsImportModel: ImportHttpTtsViewModel | undefined = undefined;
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
    if (this.themeImportModel !== undefined) {
      this.themeImportModel.dispose();
      this.themeImportModel = undefined;
    }
    if (this.dictImportModel !== undefined) {
      this.dictImportModel.dispose();
      this.dictImportModel = undefined;
    }
    if (this.txtTocImportModel !== undefined) {
      this.txtTocImportModel.dispose();
      this.txtTocImportModel = undefined;
    }
    if (this.httpTtsImportModel !== undefined) {
      this.httpTtsImportModel.dispose();
      this.httpTtsImportModel = undefined;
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

  private bindImportState(model: BoundImportModel): void {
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
    this.importTitle = Strings.get('import_rss_source');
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
    this.importTitle = Strings.get('import_replace_rule');
    this.sheetMode = 'import';
    this.replaceImportModel.import(context, url);
  }

  /**
   * 上游 `showDialogFragment(ImportThemeDialog(url))`。
   * 用长期存活的容器实例（而非 new 临时对象），保证 `importSource` 的异步回读能回到面板。
   */
  private startThemeImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.themeImportModel === undefined) {
      const model = new ImportThemeViewModel();
      this.bindImportState(model);
      this.themeImportModel = model;
    }
    this.importKind = 'theme';
    this.importTitle = Strings.get('import_theme');
    this.sheetMode = 'import';
    this.themeImportModel.importSource(context, url);
  }

  /** 上游 `showDialogFragment(ImportDictRuleDialog(url))`。 */
  private startDictImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.dictImportModel === undefined) {
      const model = new ImportDictRuleViewModel(appContainer().dictRule);
      this.bindImportState(model);
      this.dictImportModel = model;
    }
    this.importKind = 'dict';
    this.importTitle = Strings.get('import_dict_rule');
    this.sheetMode = 'import';
    this.dictImportModel.importSource(context, url);
  }

  /** 上游 `showDialogFragment(ImportTxtTocRuleDialog(url))`。 */
  private startTxtTocImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.txtTocImportModel === undefined) {
      const model = new ImportTxtTocRuleViewModel(appContainer().txtTocRule);
      this.bindImportState(model);
      this.txtTocImportModel = model;
    }
    this.importKind = 'txtToc';
    this.importTitle = Strings.get('import_txt_toc_rule');
    this.sheetMode = 'import';
    this.txtTocImportModel.importSource(context, url);
  }

  /** 上游 `showDialogFragment(ImportHttpTtsDialog(url))`。 */
  private startHttpTtsImport(url: string): void {
    const context = this.importContext();
    if (context === undefined) {
      return;
    }
    if (this.httpTtsImportModel === undefined) {
      const model = new ImportHttpTtsViewModel(appContainer().httpTts);
      this.bindImportState(model);
      this.httpTtsImportModel = model;
    }
    this.importKind = 'httpTts';
    this.importTitle = Strings.get('import_tts');
    this.sheetMode = 'import';
    this.httpTtsImportModel.importSource(context, url);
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
      this.onMessage(Strings.get('wrong_format'));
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
    // 上游 `OnLineImportActivity.importJson` 的七类分派：书源/订阅源/替换规则已在上面，
    // 这里补齐主题/词典/TXT 目录/HTTP TTS 四类（对应四个 ImportXxxDialog）。
    if (result.type === AssociationRuleType.THEME) {
      this.startThemeImport(uri);
      return;
    }
    if (result.type === AssociationRuleType.DICT_RULE) {
      this.startDictImport(uri);
      return;
    }
    if (result.type === AssociationRuleType.TXT_RULE) {
      this.startTxtTocImport(uri);
      return;
    }
    if (result.type === AssociationRuleType.HTTP_TTS) {
      this.startHttpTtsImport(uri);
      return;
    }
    this.onMessage(Strings.get('wrong_format'));
  }

  private onImportPanelIntent(intent: ImportRulesIntent): void {
    let model: BoundImportModel | undefined = undefined;
    if (this.importKind === 'rss') {
      model = this.rssImportModel;
    } else if (this.importKind === 'replace') {
      model = this.replaceImportModel;
    } else if (this.importKind === 'theme') {
      model = this.themeImportModel;
    } else if (this.importKind === 'dict') {
      model = this.dictImportModel;
    } else if (this.importKind === 'txtToc') {
      model = this.txtTocImportModel;
    } else if (this.importKind === 'httpTts') {
      model = this.httpTtsImportModel;
    }
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  // ---- 顶栏 ----

  @Builder
  private navSlot() {
    if (this.inSelectionMode()) {
      TopBarButton({
        icon: 'profileClose',
        showDivider: false,
        accessibilityLabel: Strings.get('cancel_select'),
        onSelect: () => { this.dispatch(ruleSubIntentClearSelection()); }
      })
    } else {
      TopBarBackButton({ onSelect: () => this.onBack() })
    }
  }

  @Builder
  private moreMenu() {
    UiMenuPanel({
      items: [{ key: 'sort', title: Strings.get('sort') } as UiMenuItem],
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
      TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: Strings.get('more_menu') })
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
      TextInput({ placeholder: Strings.get('search_placeholder'), text: this.uiState.searchKey })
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
      Text(Strings.get('rule_sub_empty_msg')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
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
        label: Strings.get('edit'),
        onSelect: () => { this.dispatch(ruleSubIntentEdit(rule)); }
      })
      Stack() {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextTertiary })
      }
      .width(32).height(32).borderRadius(16)
      .accessibilityText(Strings.get('more'))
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
        .accessibilityText(Strings.get('select_all'))
        .onClick(() => { this.dispatch(ruleSubIntentSelectAll()); })
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileRefresh', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('revert_selection'))
        .onClick(() => { this.dispatch(ruleSubIntentInvertSelection()); })
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSecondaryContainer })
      }.width(64).height(48).justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorSecondaryContainer).borderRadius(24)
        .accessibilityText(Strings.get('delete'))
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
            .accessibilityText(Strings.get('add'))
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
        text: Strings.get('sure_del'),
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
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#EDEEF2';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#DCE7C8';
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('appBottomInset') appBottomInset: number = 0;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /**
   * 打开订阅源编辑页（上游 `RssSourceScreen.kt:59-63` 的 `onEditSource` / `onAddSource`）。
   * 空串表示新建（`onAddSource`），非空表示编辑那一条（`onEditSource`）。
   */
  onOpenSourceEdit: (sourceUrl: string) => void = (_sourceUrl: string) => {};

  // ---- 容器与状态 ----

  @State uiState: RssSourceUiState = emptyRssSourceUiState();
  @State collapsedHeader: boolean = false;
  @State moreMenuVisible: boolean = false;
  /** 「导入订阅源」的二级菜单（上游 `RssSourceScreen.kt:298-318` 的嵌套 `RoundDropdownMenu`）。 */
  @State importMenuVisible: boolean = false;
  /** 弹层模式：`''` 关闭 / `'groupManage'` / `'addGroup'` / `'removeGroup'` / `'filePicker'` / `'urlInput'` / `'import'`。 */
  @State sheetMode: string = '';
  /** 删除确认模式：`''` 关闭 / `'rule'` 单条（行尾删除）/ `'selection'` 批量（底栏删除）。 */
  @State deleteMode: string = '';
  @State draftGroup: string = '';
  @State draftUrl: string = '';
  /** 分组管理弹层的选择态（上游 `GroupManageBottomSheet` 的 `inSelectionMode`）。 */
  @State groupManageSelectionMode: boolean = false;
  @State groupManageSelected: Set<string> = new Set<string>();
  @State groupManageEditing: string = '';
  @State groupManageEditText: string = '';

  /** 待删除的那一条（上游 `showDeleteRuleDialog: RssSource?`）。 */
  private pendingDelete: RssSource | undefined = undefined;
  /** 拖拽中的行 id（对齐 `TxtTocRulesPage` 的 `dragRowKey`）。 */
  private dragRowKey: string = '';
  private model: RssSourceViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private bindModel(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model = new RssSourceViewModel();
    this.model = model;
    model.bindStateSink((state: RssSourceUiState): void => { this.uiState = state; });
    model.bindEffectSink((effect: RssSourceEffect): void => this.onEffect(effect));
    model.initialize(context);
  }

  private dispatch(intent: RssSourceIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  private inSelectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  private isSelected(item: RssSourceItemUi): boolean {
    return this.uiState.selectedIds.includes(item.id);
  }

  private selectedIdSet(): Set<string> {
    return new Set<string>(this.uiState.selectedIds);
  }

  private allIds(): string[] {
    return this.uiState.items.map((item: RssSourceItemUi): string => item.id);
  }

  /**
   * 上游 `RssSourceScreen.kt:169-178` 的 `ShowSnackbar` 效果。
   *
   * 上游带 `actionLabel` 时 Snackbar 右侧出动作钮，`ActionPerformed && url != null` 才写剪贴板；
   * 本地没有 snackbar 组件（提示统一走 toast），所以带动作的那一档改用对话框承载，
   * 动作钮文案沿用上游 `actionLabel`，点击后把 `url` 写剪贴板。
   */
  private onEffect(effect: RssSourceEffect): void {
    if (effect.kind !== 'ShowSnackbar') {
      return;
    }
    if (effect.actionLabel.length > 0 && effect.url.length > 0) {
      const url: string = effect.url;
      const actionLabel: string = effect.actionLabel;
      this.getUIContext().showAlertDialog({
        title: effect.message,
        message: url,
        autoCancel: true,
        primaryButton: { value: '关闭', action: () => {} },
        secondaryButton: { value: actionLabel, action: () => { void this.copyToClipboard(url); } }
      });
      return;
    }
    this.onUnavailableAction(effect.message);
  }

  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('链接已复制');
    } catch (error) {
      this.onUnavailableAction('复制失败');
    }
  }

  // ---- 溢出菜单 ----

  /**
   * 上游 `RssSourceScreen.kt:290-364` 的 `dropDownMenuContent`。
   *
   * 顺序固定：分组管理 → 导入订阅源（二级菜单）→ 分隔线 → 五个筛选 → 分隔线 → 各真实分组。
   * 本地 `UiMenuPanel` 没有子菜单能力，所以「导入订阅源」点开的是第二个 popup（见 `topActions`）。
   */
  private moreMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'group_manage', title: '分组管理' },
      { key: 'import_source', title: Strings.get('import_rss_source') },
      { key: 'divider_filter', title: '', divider: true },
      { key: 'filter_all', title: '全部' },
      { key: 'filter_enabled', title: '已启用' },
      { key: 'filter_disabled', title: Strings.get('disabled') },
      { key: 'filter_login', title: '需登录' },
      { key: 'filter_no_group', title: '未分组' }
    ];
    const groups: string[] = this.uiState.groups;
    if (groups.length > 0) {
      items.push({ key: 'divider_groups', title: '', divider: true });
      for (let index = 0; index < groups.length; index++) {
        items.push({ key: `${RSS_SOURCE_PREFIX_GROUP}${groups[index]}`, title: groups[index] });
      }
    }
    return items;
  }

  private importMenuItems(): UiMenuItem[] {
    return [
      { key: 'import_on_line', title: '网络导入' },
      { key: 'import_local', title: Strings.get('import_local') },
      { key: 'import_default_rule', title: Strings.get('import_default_rule') }
    ];
  }

  @Builder
  private moreMenu() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: SUB_PAGES_MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        this.onMoreSelect(key);
      }
    })
  }

  private onMoreSelect(key: string): void {
    if (key === 'divider_filter' || key === 'divider_groups') {
      return;
    }
    if (key === 'group_manage') {
      this.groupManageSelectionMode = false;
      this.groupManageSelected = new Set<string>();
      this.groupManageEditing = '';
      this.groupManageEditText = '';
      this.sheetMode = 'groupManage';
      return;
    }
    if (key === 'import_source') {
      this.importMenuVisible = true;
      return;
    }
    if (key === 'filter_all') {
      this.dispatch(rssSourceIntentSetGroupFilter(''));
      return;
    }
    if (key === 'filter_enabled') {
      this.dispatch(rssSourceIntentSetGroupFilter(RSS_SOURCE_FILTER_ENABLED));
      return;
    }
    if (key === 'filter_disabled') {
      this.dispatch(rssSourceIntentSetGroupFilter(RSS_SOURCE_FILTER_DISABLED));
      return;
    }
    if (key === 'filter_login') {
      this.dispatch(rssSourceIntentSetGroupFilter(RSS_SOURCE_FILTER_LOGIN));
      return;
    }
    if (key === 'filter_no_group') {
      this.dispatch(rssSourceIntentSetGroupFilter(RSS_SOURCE_FILTER_NO_GROUP));
      return;
    }
    if (key.startsWith(RSS_SOURCE_PREFIX_GROUP)) {
      this.dispatch(rssSourceIntentSetGroupFilter(key));
    }
  }

  @Builder
  private importMenu() {
    UiMenuPanel({
      items: this.importMenuItems(),
      panelWidth: SUB_PAGES_MENU_WIDTH,
      onSelect: (key: string) => {
        this.importMenuVisible = false;
        if (key === 'import_on_line') {
          this.draftUrl = '';
          this.sheetMode = 'urlInput';
        } else if (key === 'import_local') {
          void this.importLocalFile();
        } else if (key === 'import_default_rule') {
          this.dispatch(rssSourceIntentImportDefault());
        }
      }
    })
  }

  // ---- 导入 / 导出 ----

  /**
   * 上游 `BaseRuleViewModel.kt:268-283 resolveSource(text)` 在 `importSource` 内部完成，
   * 本地容器只接收已解析文本，所以页面这一层先解析（URL / URI / 原样 JSON）。
   */
  private async importFromText(raw: string): Promise<void> {
    try {
      const resolved: string = await ImportTextSource.resolveText(raw);
      this.dispatch(rssSourceIntentImport(resolved));
      this.sheetMode = 'import';
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : String(error));
    }
  }

  /** 上游 `RssSourceScreen.kt:133-143` 的 `OpenDocument` 分支：读全文后 `Import(text)`。 */
  private async importLocalFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['规则文件|.json', '文本文件|.txt'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) {
        return;
      }
      await this.importFromText(ImportTextSource.readUriText(uris[0]));
    } catch (error) {
      this.onUnavailableAction('读取规则文件失败');
    }
  }

  /** 上游 `RssSourceScreen.kt:145-150` 的 `CreateDocument("application/json")` 分支。 */
  private async exportSources(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = ['exportRssSource.json'];
      options.fileSuffixChoices = ['JSON 规则|.json'];
      const uris = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) {
        return;
      }
      this.dispatch(rssSourceIntentExport(uris[0], this.uiState.items, this.selectedIdSet()));
    } catch (error) {
      this.onUnavailableAction('选择保存位置失败');
    }
  }

  // ---- 顶栏 ----

  @Builder
  private navSlot() {
    if (this.inSelectionMode()) {
      TopBarButton({
        icon: 'profileClose',
        showDivider: false,
        accessibilityLabel: Strings.get('cancel_select'),
        onSelect: () => { this.dispatch(rssSourceIntentSetSelection(new Set<string>())); }
      })
    } else {
      TopBarBackButton({ onSelect: () => this.onBack() })
    }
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
          this.dispatch(rssSourceIntentSetSearchMode(!this.uiState.interaction.isSearchMode));
        }
      })
      // 外层 `Stack` 承载「导入订阅源」的二级菜单：`bindPopup` 绑在同一节点上会互相顶掉，
      // 所以主菜单绑按钮、子菜单绑包裹层，两者都从同一个位置弹出。
      Stack() {
        TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: Strings.get('more_menu') })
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
      .bindPopup(this.importMenuVisible, {
        builder: this.importMenu,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: SUB_PAGES_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.importMenuVisible = event.isVisible; }
      })
    }
  }

  // ---- 列表 ----

  @Builder
  private searchBar() {
    Row() {
      AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
      TextInput({ placeholder: '搜索订阅源…', text: this.uiState.searchKey })
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent).layoutWeight(1)
        .onChange((value: string) => { this.dispatch(rssSourceIntentSetSearchQuery(value)); })
    }.width('100%').padding({ left: 14, right: 14, top: 9, bottom: 9 })
      .margin({ left: 16, right: 16, bottom: 8 })
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
        (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
      .borderRadius(22)
      .backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` :
        $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
  }

  /**
   * 行尾三件套：开关 → 编辑 → 删除。
   *
   * 上游 `SelectionItemCard(onEnabledChange, onClickEdit, trailingAction)` 的右侧顺序是
   * 开关 → 编辑 → trailingAction（`SelectionItemCard.kt:236-262`）。本地 `SelectionItemCard`
   * 只有 `trailingAction` 一个插槽，所以三件都塞这里，顺序照上游。
   */
  @Builder
  private rowTrailing(item: RssSourceItemUi) {
    Row({ space: 4 }) {
      UiSwitchControl({ checked: item.isEnabled, interactive: false, scaleValue: 0.8 })
        .onClick(() => { this.toggleEnabled(item); })
      SmallPlainIconButton({
        icon: 'edit',
        label: Strings.get('edit'),
        // 上游 `onClickEdit = { onEditSource(item.source) }`（RssSourceScreen.kt:392）。
        onSelect: () => { this.onOpenSourceEdit(item.source.sourceUrl); }
      })
      SmallPlainIconButton({
        icon: 'delete',
        label: '删除',
        onSelect: () => {
          this.pendingDelete = item.source;
          this.deleteMode = 'rule';
          this.confirmDelete();
        }
      })
    }
  }

  /** 上游 `onEnabledChange = { enabled -> Update(item.source.copy(enabled = enabled)) }`。 */
  private toggleEnabled(item: RssSourceItemUi): void {
    const next: RssSource = appContainer().rssSource.copyRule(item.source);
    next.enabled = !item.isEnabled;
    this.dispatch(rssSourceIntentUpdate(next));
  }

  @Builder
  private sourceRow(item: RssSourceItemUi) {
    SelectionItemCard({
      title: item.name,
      subtitle: item.group !== undefined ? item.group : '',
      isSelected: this.isSelected(item),
      inSelectionMode: this.inSelectionMode(),
      hasTrailingAction: true,
      contentDescription: item.name,
      trailingAction: () => { this.rowTrailing(item) },
      // 上游 `RssSourceScreen.kt:404` 的 `onToggleSelection = { ToggleSelection(item.id) }` 是恒执行的：
      // 非选择态点一下行就进入选择态（`selectedIds` 非空即选择态），编辑走行尾的编辑钮。
      onToggleSelection: () => { this.dispatch(rssSourceIntentToggleSelection(item.id)); }
    })
  }

  /** 上游 `SelectionBottomBar`：全选 / 反选 / 更多（次要动作）/ 删除。 */
  @Builder
  private selectionBar() {
    Row({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('select_all'))
        .onClick(() => {
          this.dispatch(rssSourceIntentSetSelection(new Set<string>(this.allIds())));
        })
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileRefresh', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('revert_selection'))
        .onClick(() => {
          const selected: string[] = this.uiState.selectedIds;
          const inverted: Set<string> = new Set<string>();
          const ids: string[] = this.allIds();
          for (let index = 0; index < ids.length; index++) {
            if (!selected.includes(ids[index])) {
              inverted.add(ids[index]);
            }
          }
          this.dispatch(rssSourceIntentSetSelection(inverted));
        })
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('more_menu'))
        .onClick(() => { this.selectionMenuVisible = !this.selectionMenuVisible; })
        .bindPopup(this.selectionMenuVisible, {
          builder: this.selectionMenu,
          placement: Placement.Top,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: SUB_PAGES_MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => { this.selectionMenuVisible = event.isVisible; }
        })
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSecondaryContainer })
      }.width(64).height(48).justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorSecondaryContainer).borderRadius(24)
        .accessibilityText(Strings.get('delete'))
        .onClick(() => {
          this.deleteMode = 'selection';
          this.confirmDelete();
        })
    }.padding({ left: 8, right: 8, top: 8, bottom: 8 })
      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(28)
      .margin({ bottom: 16 + this.appBottomInset })
  }

  @State selectionMenuVisible: boolean = false;

  /** 上游 `RssSourceScreen.kt:281-317` 的六项次要动作（顺序即显示顺序）。 */
  private selectionMenuItems(): UiMenuItem[] {
    return [
      { key: 'enable', title: '启用' },
      { key: 'disable', title: Strings.get('disable_selection') },
      { key: 'add_group', title: Strings.get('add_group') },
      { key: 'remove_group', title: Strings.get('remove_group') },
      { key: 'export', title: '导出' },
      { key: 'check_interval', title: Strings.get('check_selected_interval') }
    ];
  }

  @Builder
  private selectionMenu() {
    UiMenuPanel({
      items: this.selectionMenuItems(),
      panelWidth: SUB_PAGES_MENU_WIDTH,
      onSelect: (key: string) => {
        this.selectionMenuVisible = false;
        this.onSelectionAction(key);
      }
    })
  }

  private onSelectionAction(key: string): void {
    const ids: Set<string> = this.selectedIdSet();
    if (key === 'enable') {
      this.dispatch(rssSourceIntentEnableSelection(ids));
      this.dispatch(rssSourceIntentSetSelection(new Set<string>()));
      return;
    }
    if (key === 'disable') {
      this.dispatch(rssSourceIntentDisableSelection(ids));
      this.dispatch(rssSourceIntentSetSelection(new Set<string>()));
      return;
    }
    if (key === 'add_group') {
      this.draftGroup = '';
      this.sheetMode = 'addGroup';
      return;
    }
    if (key === 'remove_group') {
      this.draftGroup = '';
      this.sheetMode = 'removeGroup';
      return;
    }
    if (key === 'export') {
      this.sheetMode = 'filePicker';
      return;
    }
    if (key === 'check_interval') {
      this.dispatch(rssSourceIntentCheckSelectedInterval(ids, this.uiState.items));
    }
  }

  // ---- 拖拽排序（上游 `rememberReorderableLazyListState` + `SaveSortOrder`） ----

  @Builder
  private dragFollowPreview(item: RssSourceItemUi) {
    Text(item.name).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  private indexOfId(id: string): number {
    const ids: string[] = this.allIds();
    for (let index = 0; index < ids.length; index++) {
      if (ids[index] === id) {
        return index;
      }
    }
    return -1;
  }

  /** 拖拽落点：搬完立刻落库（上游 `LaunchedEffect(isAnyItemDragging) { SaveSortOrder }`）。 */
  private commitRowDrop(insertIndex: number): void {
    const from: number = this.indexOfId(this.dragRowKey);
    this.dragRowKey = '';
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to > from) {
      to -= 1;
    }
    if (to < 0) {
      to = 0;
    }
    if (to >= this.uiState.items.length) {
      to = this.uiState.items.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(rssSourceIntentMoveItem(from, to));
    this.dispatch(rssSourceIntentSaveSortOrder());
  }

  // ---- 弹层 ----

  @Builder
  private sheetContent() {
    if (this.sheetMode === 'import') {
      this.importPanel()
    } else if (this.sheetMode === 'groupManage') {
      this.groupManageSheet()
    } else if (this.sheetMode === 'addGroup') {
      this.groupNameDialog(Strings.get('add_group'))
    } else if (this.sheetMode === 'removeGroup') {
      this.groupNameDialog(Strings.get('remove_group'))
    } else if (this.sheetMode === 'filePicker') {
      this.filePickerSheet()
    } else {
      this.urlInputDialog()
    }
  }

  @Builder
  private importPanel() {
    RssSourceImportPanel({
      title: Strings.get('import_rss_source'),
      state: this.uiState.importState,
      onToggleItem: (index: number) => { this.dispatch(rssSourceIntentToggleImportItem(index)); },
      onToggleAll: (selected: boolean) => { this.dispatch(rssSourceIntentToggleImportAll(selected)); },
      onConfirm: () => { this.dispatch(rssSourceIntentSaveImportedRules()); },
      onDismiss: () => {
        this.sheetMode = '';
        this.dispatch(rssSourceIntentCancelImport());
      }
    })
  }

  /**
   * 分组管理面板，对齐上游 `GroupManageBottomSheet.kt`：
   * 非选择态每行是「分组名 + 编辑 + 删除」，点编辑展开行内输入框 + 确认；
   * 选择态行首是勾选框、行尾不再出编辑/删除，底部出「全选/全不选 + 删除所选 (n)」。
   */
  @Builder
  private groupManageSheet() {
    Column() {
      Row() {
        if (this.groupManageSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(56).height(40)
            .accessibilityText(Strings.get('cancel'))
            .onClick(() => {
              this.groupManageSelectionMode = false;
              this.groupManageSelected = new Set<string>();
            })
        } else {
          Blank().width(56)
        }
        Text(this.groupManageSelectionMode ? `已选 ${this.groupManageSelected.size} 个` : '分组管理')
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center).layoutWeight(1).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.groupManageSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .accessibilityText(this.allGroupsSelected() ? Strings.get('deselect_all') : Strings.get('select_all'))
            .onClick(() => {
              const groups: string[] = this.uiState.groups;
              this.groupManageSelected = this.allGroupsSelected()
                ? new Set<string>() : new Set<string>(groups);
            })
        } else if (this.uiState.groups.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'list', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .accessibilityText(Strings.get('selection_mode'))
            .onClick(() => { this.groupManageSelectionMode = true; })
        } else {
          Blank().width(56)
        }
      }.width('100%').padding({ top: 20, bottom: 16 })

      Scroll() {
        Column() {
          ForEach(this.uiState.groups, (group: string) => {
            Column() {
              Row() {
                if (this.groupManageSelectionMode) {
                  Row().width(20).height(20).borderRadius(2)
                    .border({
                      width: this.groupManageSelected.has(group) ? 0 : 2,
                      color: this.themeColorTextSecondary
                    })
                    .backgroundColor(this.groupManageSelected.has(group)
                      ? this.themeColorAccent : Color.Transparent)
                    .margin({ right: 12 })
                  if (this.groupManageSelected.has(group)) {
                    AppGlyph({ name: 'profileCheck', glyphSize: 14, tint: this.themeColorOnPrimary })
                      .margin({ right: -26, left: 3 })
                  }
                }
                Text(group).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
                if (!this.groupManageSelectionMode) {
                  AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorTextSecondary })
                    .margin({ left: 8 })
                    .accessibilityText(Strings.get('edit'))
                    .onClick(() => {
                      if (this.groupManageEditing === group) {
                        this.groupManageEditing = '';
                        this.groupManageEditText = '';
                      } else {
                        this.groupManageEditing = group;
                        this.groupManageEditText = group;
                      }
                    })
                  AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextSecondary })
                    .margin({ left: 12 })
                    .accessibilityText(Strings.get('delete'))
                    .onClick(() => { this.confirmDeleteGroup(group); })
                }
              }.width('100%').alignItems(VerticalAlign.Center)
              if (!this.groupManageSelectionMode && this.groupManageEditing === group) {
                TextInput({ text: this.groupManageEditText, placeholder: Strings.get('edit') })
                  .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .placeholderColor(this.themeColorTextTertiary)
                  .height(48).width('100%').margin({ top: 8 })
                  .backgroundColor(this.themeColorSurfacePrimary).borderRadius(4)
                  .padding({ left: 12, right: 12 })
                  .onChange((value: string) => { this.groupManageEditText = value; })
                Row() {
                  Blank().layoutWeight(1)
                  Row() {
                    AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
                    Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 4 })
                  }.padding({ left: 8, right: 8, top: 6, bottom: 6 })
                    .onClick(() => { this.renameGroup(group, this.groupManageEditText); })
                }.width('100%').margin({ top: 4 })
              }
            }.width('100%').alignItems(HorizontalAlign.Start)
              .padding({ left: 16, right: 16, top: 13, bottom: 13 })
              .backgroundColor(this.groupManageSelectionMode && this.groupManageSelected.has(group)
                ? this.themeColorSecondaryContainer : this.themeColorSurfacePrimary)
              .borderRadius(12).margin({ bottom: 8 })
              .accessibilityText(this.groupManageSelectionMode
                ? group + (this.groupManageSelected.has(group) ? '，已选择' : '，未选择') : group)
              .onClick(() => {
                if (!this.groupManageSelectionMode) {
                  return;
                }
                const next: Set<string> = new Set<string>(this.groupManageSelected);
                if (next.has(group)) {
                  next.delete(group);
                } else {
                  next.add(group);
                }
                this.groupManageSelected = next;
              })
              .gesture(LongPressGesture().onAction(() => {
                if (!this.groupManageSelectionMode) {
                  this.groupManageSelectionMode = true;
                  this.groupManageSelected = new Set<string>([group]);
                }
              }))
          }, (group: string) => group)

          if (this.groupManageSelectionMode) {
            Row({ space: 8 }) {
              Row() {
                AppGlyph({ name: 'selectAll', glyphSize: 18, tint: this.themeColorAccent })
                Text(this.allGroupsSelected() ? '全不选' : Strings.get('select_all'))
                  .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .border({ width: 1, color: this.themeColorOutlineVariant }).borderRadius(20)
                .onClick(() => {
                  const groups: string[] = this.uiState.groups;
                  this.groupManageSelected = this.allGroupsSelected()
                    ? new Set<string>() : new Set<string>(groups);
                })
              Row() {
                AppGlyph({
                  name: 'delete', glyphSize: 18,
                  tint: this.groupManageSelected.size > 0
                    ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary
                })
                Text(this.groupManageSelected.size > 0
                  ? `删除所选 (${this.groupManageSelected.size})` : Strings.get('del_select'))
                  .fontSize(LABEL_LARGE)
                  .fontColor(this.groupManageSelected.size > 0
                    ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary)
                  .margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .backgroundColor(this.groupManageSelected.size > 0
                  ? this.themeColorSecondaryContainer : Color.Transparent)
                .borderRadius(20)
                .onClick(() => {
                  if (this.groupManageSelected.size === 0) {
                    return;
                  }
                  this.confirmDeleteGroups();
                })
            }.width('100%').margin({ top: 8 })
          }
        }.width('100%').padding({ bottom: 8 })
      }.constraintSize({ maxHeight: 640 }).scrollBar(BarState.Auto)
    }.width('100%').padding({ left: 16, right: 16 })
  }

  private allGroupsSelected(): boolean {
    const groups: string[] = this.uiState.groups;
    return groups.length > 0 && this.groupManageSelected.size === groups.length;
  }

  /** 上游 `GroupManageBottomSheet.kt:88-100` 的单删确认。 */
  private confirmDeleteGroup(group: string): void {
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: () => {
          this.dispatch(rssSourceIntentDeleteGroup(group));
          this.groupManageEditing = '';
          this.groupManageEditText = '';
        }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  /** 上游 `GroupManageBottomSheet.kt:200-249` 的批量删除确认。 */
  private confirmDeleteGroups(): void {
    const groups: string[] = Array.from(this.groupManageSelected);
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: () => {
          this.groupManageSelected = new Set<string>();
          this.groupManageSelectionMode = false;
          this.dispatch(rssSourceIntentDeleteGroups(groups));
        }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  private renameGroup(oldGroup: string, newGroup: string): void {
    this.groupManageEditing = '';
    this.groupManageEditText = '';
    if (newGroup.trim().length === 0) {
      this.onUnavailableAction('分组名称不能为空');
      return;
    }
    this.dispatch(rssSourceIntentUpdateGroup(oldGroup, newGroup.trim()));
  }

  /**
   * 分组名输入框，对齐上游 `TextListInputDialog(title, hint = group_name, suggestions = groups)`。
   *
   * 建议项用横向 chip 行呈现，点一下填进输入框（上游 `AssistChip(onClick = { text = it })`）。
   */
  @Builder
  private groupNameDialog(title: string) {
    Column() {
      Text(title).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary).margin({ bottom: 16 })
      TextInput({ text: this.draftGroup, placeholder: '分组名称' })
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .height(48).width('100%')
        .backgroundColor(this.themeColorSurfacePrimary).borderRadius(4)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => { this.draftGroup = value; })
      if (this.uiState.groups.length > 0) {
        Text(Strings.get('suggestion_label')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').margin({ top: 8, bottom: 4 })
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.uiState.groups, (group: string) => {
              Text(group).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(this.themeColorSurfacePrimary).borderRadius(8)
                .onClick(() => { this.draftGroup = group; })
            }, (group: string) => group)
          }
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
      }
      Row({ space: 8 }) {
        Blank().layoutWeight(1)
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => { this.sheetMode = ''; })
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => { this.confirmGroupName(); })
      }.width('100%').margin({ top: 16 })
    }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
  }

  private confirmGroupName(): void {
    const name: string = this.draftGroup.trim();
    if (name.length === 0) {
      this.onUnavailableAction('分组名称不能为空');
      return;
    }
    const ids: Set<string> = this.selectedIdSet();
    if (this.sheetMode === 'addGroup') {
      this.dispatch(rssSourceIntentAddSelectionToGroup(ids, name));
    } else {
      this.dispatch(rssSourceIntentRemoveSelectionFromGroup(ids, name));
    }
    this.sheetMode = '';
    this.draftGroup = '';
    this.dispatch(rssSourceIntentSetSelection(new Set<string>()));
  }

  /** 上游 `FilePickerSheet(onSelectSysDir, onUpload)` 在本页只有这两项（`RssSourceScreen.kt:199-211`）。 */
  @Builder
  private filePickerSheet() {
    Column() {
      Row() {
        Text('选择操作').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.filePickerOption('folderOpen', Strings.get('sys_folder_picker'), (): void => {
          this.sheetMode = '';
          void this.exportSources();
        })
        this.filePickerOption('cloudUpload', Strings.get('upload_url'), (): void => {
          this.sheetMode = '';
          this.dispatch(rssSourceIntentUpload(this.selectedIdSet(), this.uiState.items));
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  @Builder
  private filePickerOption(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
      .onClick(action)
  }

  /** 上游 `SourceInputDialog(title = import_on_line)`：一个 URL 输入框 + 确认。 */
  @Builder
  private urlInputDialog() {
    Column() {
      Text('网络导入').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary).margin({ bottom: 16 })
      DialogTextInput({
        initialText: this.draftUrl,
        placeholder: '请输入订阅源 URL',
        maxLines: 1,
        onValueChange: (value: string) => { this.draftUrl = value; }
      })
      Row({ space: 8 }) {
        Blank().layoutWeight(1)
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => { this.sheetMode = ''; })
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => {
            const url: string = this.draftUrl.trim();
            if (url.length === 0) {
              return;
            }
            this.sheetMode = '';
            void this.importFromText(url);
          })
      }.width('100%').margin({ top: 16 })
    }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
  }

  // ---- 删除确认 ----

  /**
   * 删除确认（上游 `RuleListScaffold.kt` 的 `AppAlertDialog(text = sure_del)`）。
   *
   * 用系统 `showAlertDialog` 承载，与本仓书源管理页 `confirmDeleteGroup` / `confirmDeleteGroups`
   * 同一写法（`pages/ProfileSubPages.ets:1249`、`:1270`）。**不用 `bindContentCover`**：实测
   * 本页 `Column` 上已挂 `bindSheet`，再叠一个 `bindContentCover` 时弹层不出现（点行尾删除图标
   * 后界面无任何变化，回调里的 `showDeleteConfirm = true` 已确认真实执行）。
   */
  private confirmDelete(): void {
    const mode: string = this.deleteMode;
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: () => {
          this.deleteMode = '';
          if (mode === 'rule' && this.pendingDelete !== undefined) {
            const target: RssSource = this.pendingDelete;
            this.pendingDelete = undefined;
            this.dispatch(rssSourceIntentDelete(target));
          } else if (mode === 'selection') {
            this.dispatch(rssSourceIntentDeleteSelection(this.selectedIdSet()));
            this.dispatch(rssSourceIntentSetSelection(new Set<string>()));
          }
        }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {
          this.deleteMode = '';
          this.pendingDelete = undefined;
        }
      }
    });
  }

  build() {
    Column() {
      AppTopBar({
        title: this.inSelectionMode() ?
          `已选择 ${this.uiState.selectedIds.length}/${this.uiState.items.length}` : Strings.get('rss_source'),
        subtitle: this.uiState.groupFilterName !== undefined ? this.uiState.groupFilterName : '全部',
        collapsed: this.collapsedHeader,
        hasNavigation: true,
        navigationIcon: () => { this.navSlot() },
        actions: () => { this.topActions() }
      })

      if (this.uiState.interaction.isSearchMode) {
        this.searchBar()
      }

      Stack({ alignContent: Alignment.Bottom }) {
        List({ space: 8, scroller: this.listScroller }) {
          ForEach(this.uiState.items, (item: RssSourceItemUi) => {
            ListItem() {
              this.sourceRow(item)
            }
            .onDragStart(() => {
              if (this.uiState.interaction.isSearchMode || this.inSelectionMode()) {
                return;
              }
              this.dragRowKey = item.id;
            })
          },
            // ArkUI 的 `ForEach` 按 key 做 diff：key 不变就复用旧组件，行内文本不会重渲染。
            // 所以把「影响这一行渲染的字段」全编进 key —— 只放 id 会让改名/改分组/改开关后停在旧值。
            (item: RssSourceItemUi) =>
            `${item.id}|${item.name}|${item.group !== undefined ? item.group : ''}|` +
              `${item.isEnabled ? 1 : 0}|${this.isSelected(item) ? 1 : 0}`)
        }
        .width('100%').height('100%')
        .padding({ left: 16, right: 16, bottom: RULES_LIST_BOTTOM + this.appBottomInset })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        // 上游 `rememberReorderableLazyListState` + 长按整行拖动；选择态与搜索态禁用拖拽。
        .editMode(true)
        .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
          const items: RssSourceItemUi[] = this.uiState.items;
          if (itemIndex < 0 || itemIndex >= items.length) {
            return undefined;
          }
          if (this.uiState.interaction.isSearchMode || this.inSelectionMode()) {
            return undefined;
          }
          this.dragRowKey = items[itemIndex].id;
          return this.dragFollowPreview(items[itemIndex]);
        })
        .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
          if (isSuccess) {
            this.commitRowDrop(insertIndex);
          } else {
            this.dragRowKey = '';
          }
        })

        if (this.inSelectionMode()) {
          this.selectionBar()
        }
      }.layoutWeight(1)

      // 上游 `RuleListScaffold` 的默认 FAB（`AppFloatingActionButton(Add)`），选择态隐藏。
      if (!this.inSelectionMode()) {
        Row() {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'add', glyphSize: 24, tint: '#DDE3FF' })
          }.width(56).height(56).backgroundColor('#4D5C8D').borderRadius(18)
            // 上游 `onAddClick = { onAddSource() }`（RssSourceScreen.kt:291）：空串表示新建。
            .onClick(() => { this.onOpenSourceEdit(''); })
            .accessibilityText(Strings.get('add'))
        }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, top: 8, bottom: 8 + this.appBottomInset })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
      (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    // 同一节点上叠多个 `bindSheet` 只有最后一个生效，所以六个弹层合成一个变量、只挂一个 `bindSheet`
    // （`pages/rss/RssFavoritesPage.ets` 的 `groupSheet` 已记过这个坑）。
    .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
      height: this.sheetMode === 'import' ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        if (this.sheetMode === 'import') {
          this.dispatch(rssSourceIntentCancelImport());
        }
        this.sheetMode = '';
      }
    })
    // 删除确认走系统 `showAlertDialog`（见 `confirmDelete()`），不在这里挂 `bindContentCover`：
    // 同一节点上已有 `bindSheet`，两者叠在一起时 `bindContentCover` 不生效（实测点了不弹）。
  }
}
