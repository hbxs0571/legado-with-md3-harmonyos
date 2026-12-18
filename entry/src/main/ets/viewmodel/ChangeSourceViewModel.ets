/**
 * 换源面板状态容器（P8）。
 *
 * 上游：`ui/book/changesource/ChangeBookSourceComposeViewModel.kt`（637 行）+
 * `ui/widget/components/changeSource/ChangeSourceSheet.kt`（603 行）。
 * 对应 `pages/ChangeSourceSheet.ets`——此前 17 个业务 @State 与全部搜索/校验/设置/范围逻辑
 * 内联在页面，并直连 BookSourceRepository / BookScoreRepository / ChangeSourceSettingsRepository；
 * 本容器按 r453–r457 已验证的范式收口：权威状态整份回推（snapshot）、写操作走 dispatch、
 * 一次性外部效果走 host 回调。
 *
 * 1:1 对齐上游的要点（不可丢）：
 * - 三条无 key 的 rememberSaveable（searchQuery / showOptionsMenu / showFilterSheet，
 *   ChangeSourceSheet.kt:120/130/131）跨重建存活，本地经 UiStateStore 落盘等价；
 * - 四个开关 setter 各自早退 + 改完 refresh()（VM.kt:411-435）；
 * - 候选项四个动作（top/bottom/disable/del）之后都 refresh()（VM.kt:489-511）；
 * - 搜索中再点暂停即 stopSearch()（VM.kt:328-334），用 SearchToken 作废在途回调；
 * - 迁移选项初值取 settings.migrationOptions()，确认后 setMigrationOptions 落盘
 *   （Sheet.kt:575-583）；
 * - 筛选范围写回 searchScope 后重搜（VM.kt:589-609 applyScopeSelection）。
 *
 * 本地既有行为（迁移时原样保留）：
 * - 8 路并发 Promise + 边搜边长回调（ChangeSourceSearchUseCase.searchCandidates）；
 * - 默认选中第一个校验通过的候选（覆盖层需要显式确认，上游点卡即执行）；
 * - 搜索进度条 `"${completed} / ${total} · ${candidates.size}"`。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import { BookSource } from '../model/BookSource';
import {
  ChangeSourceSearchUseCase, ChangeSourceCandidate, ChangeSourceMigrationOptions,
  defaultMigrationOptions, SearchToken
} from '../domain/usecase/ChangeSourceSearchUseCase';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookScoreRepository } from '../data/repository/BookScoreRepository';
import {
  ChangeSourceSettings, ChangeSourceSettingsRepository, copyChangeSourceSettings,
  DEFAULT_CHANGE_SOURCE_SETTINGS, migrationOptionsOf
} from '../data/repository/ChangeSourceSettingsRepository';
import { ScopeSelection, ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import {
  ScopeSourceItem, encodeSources, scopeGroupNames, scopeIsAll, scopeIsSource, scopeSourceUrls
} from '../bookSource/SearchScopeCodec';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 三条 rememberSaveable 的持久化命名空间（与页面原 CHANGE_SOURCE_UI_NAMESPACE 同值）。 */
const CHANGE_SOURCE_UI_NAMESPACE: string = 'changeSource';

/**
 * 容器整份回推的业务快照（页面同名镜像 @State，UI 只读字段、不写 getter，避开 E-060）。
 *
 * 前 15 个字段与页面原 15 个 @State 一一对应；visibleCandidates / scopeLabel 是派生字段，
 * 每次 patch 重算，让页面直接渲染，避免在 struct 内写读 @State 的自定义方法。
 */
export interface ChangeSourceSnapshot {
  candidates: ChangeSourceCandidate[];
  visibleCandidates: ChangeSourceCandidate[];
  selectedUrl: string;
  searching: boolean;
  options: ChangeSourceMigrationOptions;
  resultMessage: string;
  showMigrationOptions: boolean;
  showFilterSheet: boolean;
  searchKey: string;
  progressCompleted: number;
  progressTotal: number;
  settings: ChangeSourceSettings;
  showOptionsMenu: boolean;
  openItemMenuUrl: string;
  enabledGroups: string[];
  enabledSources: ScopeSourceChoice[];
  scopeLabel: string;
}

function emptyChangeSourceSnapshot(): ChangeSourceSnapshot {
  return {
    candidates: [], visibleCandidates: [], selectedUrl: '', searching: true,
    options: defaultMigrationOptions(), resultMessage: '',
    showMigrationOptions: false, showFilterSheet: false, searchKey: '',
    progressCompleted: 0, progressTotal: 0,
    settings: copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS),
    showOptionsMenu: false, openItemMenuUrl: '', enabledGroups: [], enabledSources: [],
    scopeLabel: Strings.get('all_source')
  };
}

/** 对齐上游 `ChangeBookSourceIntent` 的分支 + 本地覆盖层需要的面板开合动作。 */
export enum ChangeSourceIntentKind {
  UpdateSearchKey = 'UpdateSearchKey',
  SetSelectedUrl = 'SetSelectedUrl',
  ToggleOptionsMenu = 'ToggleOptionsMenu',
  SetOptionsMenu = 'SetOptionsMenu',
  OpenFilterSheet = 'OpenFilterSheet',
  CloseFilterSheet = 'CloseFilterSheet',
  SetMigrationSheet = 'SetMigrationSheet',
  CloseAllSheet = 'CloseAllSheet',
  ToggleSetting = 'ToggleSetting',
  OptionSelect = 'OptionSelect',
  ToggleItemMenu = 'ToggleItemMenu',
  CloseItemMenu = 'CloseItemMenu',
  ItemMenuSelect = 'ItemMenuSelect',
  ToggleBookScore = 'ToggleBookScore',
  ApplyScope = 'ApplyScope',
  ConfirmMigrationOptions = 'ConfirmMigrationOptions',
  ToggleSearch = 'ToggleSearch',
  Confirm = 'Confirm'
}

export interface ChangeSourceIntent {
  kind: ChangeSourceIntentKind;
  value?: string;
  enabled?: boolean;
  item?: ChangeSourceCandidate;
  selection?: ScopeSelection;
  options?: ChangeSourceMigrationOptions;
}

export function makeChangeSourceIntent(
  kind: ChangeSourceIntentKind,
  value: string = '',
  enabled: boolean = false,
  item?: ChangeSourceCandidate,
  selection?: ScopeSelection,
  options?: ChangeSourceMigrationOptions
): ChangeSourceIntent {
  const intent: ChangeSourceIntent = {
    kind: kind, value: value, enabled: enabled, item: item, selection: selection, options: options
  };
  return intent;
}

/**
 * 宿主注入：页面提供 Context 与三个外部效果回调（函数类型属性语法，避开 arkts-no-untyped-obj-literals）。
 */
export interface ChangeSourceHost {
  getContext: () => Context | undefined;
  onConfirm: (candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions) => Promise<void>;
  onClose: () => void;
  onOpenSourceManage: () => void;
}

export class ChangeSourceViewModel {
  private snapshot: ChangeSourceSnapshot = emptyChangeSourceSnapshot();
  private book: Book | null = null;
  private searchToken: SearchToken = new SearchToken();

  private readonly bookSourceRepo: BookSourceRepository;
  private readonly bookScoreRepo: BookScoreRepository;
  private readonly settingsRepo: ChangeSourceSettingsRepository;

  private stateSink: ((state: ChangeSourceSnapshot) => void) | undefined = undefined;
  private host: ChangeSourceHost | undefined = undefined;
  private disposed: boolean = false;

  constructor(
    bookSourceRepo?: BookSourceRepository,
    bookScoreRepo?: BookScoreRepository,
    settingsRepo?: ChangeSourceSettingsRepository
  ) {
    this.bookSourceRepo = bookSourceRepo !== undefined ? bookSourceRepo : appContainer().bookSource;
    this.bookScoreRepo = bookScoreRepo !== undefined ? bookScoreRepo : appContainer().bookScore;
    this.settingsRepo = settingsRepo !== undefined ? settingsRepo : appContainer().changeSourceSettings;
  }

  bindStateSink(sink: (state: ChangeSourceSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: ChangeSourceHost): void {
    this.host = host;
  }

  currentState(): ChangeSourceSnapshot {
    return this.snapshot;
  }

  /**
   * 页面 aboutToAppear 注入：书 + 恢复三条 rememberSaveable + 读设置 + 跑候选搜索。
   * 顺序与页面原 aboutToAppear 一致：先恢复界面态，再 loadSettings（影响 checkAuthor），
   * 最后 runSearch。
   */
  attach(book: Book): void {
    this.book = book;
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context !== undefined) {
      this.restoreUiState(context);
      this.loadSettingsAndSearch(context);
    }
  }

  /** 页面 aboutToDisappear：写回三条界面态 + 作废在途搜索 + 断开 sink/host。 */
  dispose(): void {
    this.disposed = true;
    this.searchToken.cancel();
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context !== undefined) {
      this.saveUiState(context);
    }
    this.stateSink = undefined;
    this.host = undefined;
    this.book = null;
  }

  dispatch(intent: ChangeSourceIntent): void {
    if (this.disposed) { return; }
    switch (intent.kind) {
      case ChangeSourceIntentKind.UpdateSearchKey:
        this.patch({ searchKey: intent.value !== undefined ? intent.value : '' });
        break;
      case ChangeSourceIntentKind.SetSelectedUrl:
        this.patch({ selectedUrl: intent.value !== undefined ? intent.value : '' });
        break;
      case ChangeSourceIntentKind.ToggleOptionsMenu:
        this.patch({ showOptionsMenu: !this.snapshot.showOptionsMenu });
        break;
      case ChangeSourceIntentKind.SetOptionsMenu:
        this.patch({ showOptionsMenu: intent.enabled === true });
        break;
      case ChangeSourceIntentKind.OpenFilterSheet:
        this.refreshScopeChoices();
        this.patch({ showFilterSheet: true, showMigrationOptions: false });
        break;
      case ChangeSourceIntentKind.CloseFilterSheet:
        this.patch({ showFilterSheet: false });
        break;
      case ChangeSourceIntentKind.SetMigrationSheet:
        if (intent.enabled === true) {
          this.patch({ showMigrationOptions: true, showFilterSheet: false });
        } else {
          this.patch({ showMigrationOptions: false });
        }
        break;
      // 两个面板共用一个 bindSheet，关闭时一次清干净（避免下次点开无 false→true 跳变）。
      case ChangeSourceIntentKind.CloseAllSheet:
        this.patch({ showMigrationOptions: false, showFilterSheet: false });
        break;
      case ChangeSourceIntentKind.ToggleSetting:
        this.toggleSetting(intent.value !== undefined ? intent.value : '');
        break;
      case ChangeSourceIntentKind.OptionSelect:
        this.optionSelect(intent.value !== undefined ? intent.value : '');
        break;
      case ChangeSourceIntentKind.ToggleItemMenu: {
        const url = intent.value !== undefined ? intent.value : '';
        this.patch({ openItemMenuUrl: this.snapshot.openItemMenuUrl === url ? '' : url });
        break;
      }
      case ChangeSourceIntentKind.CloseItemMenu:
        this.patch({ openItemMenuUrl: '' });
        break;
      case ChangeSourceIntentKind.ItemMenuSelect:
        if (intent.item !== undefined) {
          this.itemMenuSelect(intent.value !== undefined ? intent.value : '', intent.item);
        }
        break;
      case ChangeSourceIntentKind.ToggleBookScore:
        if (intent.item !== undefined) { this.toggleBookScore(intent.item); }
        break;
      case ChangeSourceIntentKind.ApplyScope:
        if (intent.selection !== undefined) { this.applyScope(intent.selection); }
        break;
      case ChangeSourceIntentKind.ConfirmMigrationOptions:
        if (intent.options !== undefined) { this.confirmMigrationOptions(intent.options); }
        break;
      case ChangeSourceIntentKind.ToggleSearch:
        this.toggleSearch();
        break;
      case ChangeSourceIntentKind.Confirm:
        this.confirm();
        break;
      default:
        break;
    }
  }

  // ───────────────────────── 状态回推 ─────────────────────────

  private publish(): void {
    if (this.disposed) { return; }
    const sink = this.stateSink;
    if (sink !== undefined) { sink(this.snapshot); }
  }

  /** 整份替换快照（对齐上游 `_uiState.update { it.copy(...) }`）。两个派生字段每次重算。 */
  private patch(p: Partial<ChangeSourceSnapshot>): void {
    const cur = this.snapshot;
    const next: ChangeSourceSnapshot = {
      candidates: p.candidates !== undefined ? p.candidates : cur.candidates,
      visibleCandidates: [],
      selectedUrl: p.selectedUrl !== undefined ? p.selectedUrl : cur.selectedUrl,
      searching: p.searching !== undefined ? p.searching : cur.searching,
      options: p.options !== undefined ? p.options : cur.options,
      resultMessage: p.resultMessage !== undefined ? p.resultMessage : cur.resultMessage,
      showMigrationOptions: p.showMigrationOptions !== undefined
        ? p.showMigrationOptions : cur.showMigrationOptions,
      showFilterSheet: p.showFilterSheet !== undefined ? p.showFilterSheet : cur.showFilterSheet,
      searchKey: p.searchKey !== undefined ? p.searchKey : cur.searchKey,
      progressCompleted: p.progressCompleted !== undefined ? p.progressCompleted : cur.progressCompleted,
      progressTotal: p.progressTotal !== undefined ? p.progressTotal : cur.progressTotal,
      settings: p.settings !== undefined ? p.settings : cur.settings,
      showOptionsMenu: p.showOptionsMenu !== undefined ? p.showOptionsMenu : cur.showOptionsMenu,
      openItemMenuUrl: p.openItemMenuUrl !== undefined ? p.openItemMenuUrl : cur.openItemMenuUrl,
      enabledGroups: p.enabledGroups !== undefined ? p.enabledGroups : cur.enabledGroups,
      enabledSources: p.enabledSources !== undefined ? p.enabledSources : cur.enabledSources,
      scopeLabel: ''
    };
    next.visibleCandidates = ChangeSourceSearchUseCase.screenCandidates(next.candidates, next.searchKey);
    next.scopeLabel = this.computeScopeLabel(next.settings.searchScope);
    this.snapshot = next;
    this.publish();
  }

  /** 筛选按钮上显示的当前范围文案（上游 `scopeDisplay`）。 */
  private computeScopeLabel(raw: string): string {
    if (scopeIsAll(raw)) { return Strings.get('all_source'); }
    if (scopeIsSource(raw)) { return `${scopeSourceUrls(raw).length} 个书源`; }
    return `${scopeGroupNames(raw).length} 个分组`;
  }

  // ───────────────────────── rememberSaveable 恢复/写回 ─────────────────────────

  /** 上游 `ChangeSourceSheet.kt:120/130/131` 三条无 key rememberSaveable。 */
  private restoreUiState(context: Context): void {
    UiStateStore.open(context);
    this.patch({
      searchKey: UiStateStore.getString(CHANGE_SOURCE_UI_NAMESPACE, 'searchKey', ''),
      showOptionsMenu: UiStateStore.getBoolean(CHANGE_SOURCE_UI_NAMESPACE, 'showOptionsMenu', false),
      showFilterSheet: UiStateStore.getBoolean(CHANGE_SOURCE_UI_NAMESPACE, 'showFilterSheet', false)
    });
  }

  private saveUiState(context: Context): void {
    const values = new Map<string, UiStateValue>();
    values.set('searchKey', this.snapshot.searchKey);
    values.set('showOptionsMenu', this.snapshot.showOptionsMenu);
    values.set('showFilterSheet', this.snapshot.showFilterSheet);
    void UiStateStore.commit(context, CHANGE_SOURCE_UI_NAMESPACE, values);
  }

  // ───────────────────────── 设置 / 搜索 ─────────────────────────

  /** 先把换源设置读进面板，再据此跑候选搜索（顺序影响 checkAuthor 是否生效）。 */
  private async loadSettingsAndSearch(context: Context): Promise<void> {
    await this.settingsRepo.load(context);
    if (this.disposed) { return; }
    const settings = copyChangeSourceSettings(this.settingsRepo.current());
    this.patch({
      settings: settings,
      // 上游 `initialOptions = settings.migrationOptions()`（Sheet.kt:578）。
      options: migrationOptionsOf(settings)
    });
    this.runSearch();
  }

  /**
   * 改一个开关后重新搜索，对齐上游 VM.kt:411-435：
   * 四个 setter 各自 `if (settings.value.xxx == enabled) return` 早退，改完再 `refresh()`。
   */
  private async toggleSetting(key: string): Promise<void> {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    const next = copyChangeSourceSettings(this.snapshot.settings);
    if (key === 'checkAuthor') {
      next.checkAuthor = !next.checkAuthor;
    } else if (key === 'loadInfo') {
      next.loadInfo = !next.loadInfo;
    } else if (key === 'loadToc') {
      next.loadToc = !next.loadToc;
    } else if (key === 'loadWordCount') {
      next.loadWordCount = !next.loadWordCount;
    } else {
      return;
    }
    const saved = await this.settingsRepo.update(context, (_current: ChangeSourceSettings) => next);
    if (this.disposed) { return; }
    this.patch({ settings: saved });
    this.runSearch();
  }

  /** 跑一次候选搜索；对齐上游 `ChangeSourceSearchUseCase.search(...)`。 */
  private async runSearch(): Promise<void> {
    if (this.book === null) { return; }
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    // 作废上一次在途搜索（上游 `stopSearch()` 取消协程）。
    this.searchToken.cancel();
    const token = new SearchToken();
    this.searchToken = token;
    this.patch({
      searching: true, candidates: [], resultMessage: '', progressCompleted: 0, progressTotal: 0
    });
    await this.bookSourceRepo.load(context);
    if (token.cancelled) { return; }
    const book = this.book;
    const settings = this.snapshot.settings;
    const list = await ChangeSourceSearchUseCase.searchCandidates(
      book.title, book.author, book.origin ?? '', settings, book, false, false,
      (completed: number, total: number, results: ChangeSourceCandidate[]): void => {
        // 边搜边长：上游每搜到一个源就 `searchResults.add` 并刷新 `_searchDataFlow`。
        if (token.cancelled) { return; }
        this.patch({ progressCompleted: completed, progressTotal: total, candidates: results });
      },
      token
    );
    if (token.cancelled) { return; }
    this.patch({ candidates: list });
    // 默认选第一个校验通过的候选（覆盖层需要显式确认，所以要有默认选中）。
    if (this.snapshot.selectedUrl.length === 0) {
      const first = list.find((c: ChangeSourceCandidate): boolean => c.verified);
      if (first !== undefined) { this.patch({ selectedUrl: first.sourceUrl }); }
    }
    this.patch({
      searching: false,
      resultMessage: list.length === 0 ? '没有可用的候选源' : ''
    });
  }

  /** 搜索中再点「暂停/刷新」：对齐上游 `startOrStopSearch()`（VM.kt:328-334）。 */
  private toggleSearch(): void {
    if (this.snapshot.searching) {
      this.searchToken.cancel();
      this.patch({ searching: false, resultMessage: '已停止搜索' });
      return;
    }
    this.runSearch();
  }

  // ───────────────────────── 菜单 / 候选项动作 ─────────────────────────

  /**
   * MoreVert 菜单回调：开关项切换并重搜，分隔线忽略，管理项打开书源管理页。
   * 对齐上游 `onOptionsSelect` + 四个 setter（VM.kt:411-435）。
   */
  private optionSelect(key: string): void {
    this.patch({ showOptionsMenu: false });
    if (key === 'divider') { return; }
    if (key === 'manage') {
      if (this.host !== undefined) { this.host.onOpenSourceManage(); }
      return;
    }
    this.toggleSetting(key);
  }

  /** 候选项菜单，逐项对齐上游 VM.kt:489-511（top/bottom/disable/del 后都 refresh）。 */
  private async itemMenuSelect(key: string, item: ChangeSourceCandidate): Promise<void> {
    this.patch({ openItemMenuUrl: '' });
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    const title = this.book !== null ? this.book.title : '';
    const author = this.book !== null ? this.book.author : '';
    if (key === 'top') {
      await this.bookScoreRepo.top(context, item.sourceUrl, title, author);
    } else if (key === 'bottom') {
      await this.bookScoreRepo.bottom(context, item.sourceUrl, title, author);
    } else if (key === 'disable') {
      await this.bookSourceRepo.disableOne(context, item.sourceUrl);
    } else if (key === 'delete') {
      await this.bookSourceRepo.deleteOne(context, item.sourceUrl);
    } else {
      return;
    }
    if (this.disposed) { return; }
    await this.runSearch();
  }

  /** 图钉：对齐上游 `onBookScoreClick`（VM.kt:541-545）。 */
  private async toggleBookScore(item: ChangeSourceCandidate): Promise<void> {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    const title = this.book !== null ? this.book.title : '';
    const author = this.book !== null ? this.book.author : '';
    await this.bookScoreRepo.toggle(context, item.sourceUrl, title, author);
    if (this.disposed) { return; }
    await this.runSearch();
  }

  /** 加载筛选面板需要的分组与书源清单（上游 `enabledGroups` / `enabledSources`）。 */
  private refreshScopeChoices(): void {
    const all: BookSource[] = this.bookSourceRepo.getAll();
    const groups: string[] = [];
    const sources: ScopeSourceChoice[] = [];
    for (const source of all) {
      if (!source.enabled || source.bookSourceType !== 0) { continue; }
      sources.push({ name: source.bookSourceName, url: source.bookSourceUrl });
      const groupText: string = source.bookSourceGroup ?? '';
      for (const groupName of groupText.split(/\s*[,，]\s*/)) {
        const trimmed = groupName.trim();
        if (trimmed.length > 0 && groups.indexOf(trimmed) < 0) { groups.push(trimmed); }
      }
    }
    this.patch({ enabledGroups: groups, enabledSources: sources });
  }

  /** 筛选确认：写回 `searchScope` 并重搜（上游 `setSearchScope` + `refresh()`）。 */
  private async applyScope(selection: ScopeSelection): Promise<void> {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    this.patch({ showFilterSheet: false });
    const scopeItems: ScopeSourceItem[] = [];
    for (const picked of selection.sources) {
      scopeItems.push({ name: picked.name, url: picked.url });
    }
    const raw: string = selection.isSourceScope
      ? encodeSources(scopeItems)
      : (selection.groupNames.length > 0 ? selection.groupNames.join(',') : '');
    const saved = await this.settingsRepo.update(context, (current: ChangeSourceSettings) => {
      const next = copyChangeSourceSettings(current);
      next.searchScope = raw;
      return next;
    });
    if (this.disposed) { return; }
    this.patch({ settings: saved });
    await this.runSearch();
  }

  /** 迁移选项确认：写回偏好库（上游 `setMigrationOptions`），面板关闭由 host 侧 bindSheet 处理。 */
  private async confirmMigrationOptions(options: ChangeSourceMigrationOptions): Promise<void> {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    this.patch({ options: options, showMigrationOptions: false });
    await this.settingsRepo.setMigrationOptions(context, options);
  }

  /** 确认换源：校验选中项后交给宿主落库，一次性效果走 host。 */
  private async confirm(): Promise<void> {
    const picked = this.snapshot.candidates.find(
      (c: ChangeSourceCandidate): boolean => c.sourceUrl === this.snapshot.selectedUrl);
    if (picked === undefined || !picked.verified) {
      this.patch({ resultMessage: '请选择一个校验通过的候选源' });
      return;
    }
    this.patch({ resultMessage: '正在换源…' });
    if (this.host !== undefined) {
      await this.host.onConfirm(picked, this.snapshot.options);
      this.host.onClose();
    }
  }
}
