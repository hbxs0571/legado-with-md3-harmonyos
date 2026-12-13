/**
 * RSS 订阅源编辑页状态容器。
 *
 * 逐项对齐上游 `ui/rss/source/edit/RssSourceEditViewModel.kt`（151 行，全文）：
 *   - 编辑对象是整条订阅源：`draftJson` 持有「JSON 对象」形态的草稿，`baseline` 是进入页面
 *     （或上次保存）时的序列化快照。
 *   - 六个开关（enabled / singleUrl / cookieJar / preload / type / articleStyle）只存在 UiState
 *     里，`currentSource()` 时覆盖到草稿之上。
 *   - `autoComplete` 是纯界面状态，不写进草稿；但 `currentSource()` 在它为 true 时会补全七条
 *     列表/正文规则（上游 `RuleComplete.autoComplete`），所以它间接影响保存结果。
 *   - 所有 `Save`/`SaveDebug`/`SaveLogin`/`SetVariable` 都是「先保存、成功后执行动作」：
 *     `save(buildEffect)` 返回 sourceUrl，再交给 effect 工厂；`Variable` 被容器拦下转成
 *     「打开变量面板」。
 *
 * 与书源编辑容器（`BookSourceEditViewModel.ets`）的三处刻意不同，均照抄上游：
 *   1. `apply()` 是**整体替换** UiState（上游 `_uiState.value = RssSourceEditUiState(...)`），
 *      所以 `selectedTab` 回到默认 `Base`、`autoComplete` 回到 `false`、sheet/dialog 一并清空；
 *      书源版是「保留当前 tab 与自动补全」。
 *   2. `dirty` 不做「改回去就变干净」的重算：`apply` 置 false，此后 `update`/`flag` 一律置 true，
 *      只有保存成功才回到 false（上游 `flag()` 直接 `copy(dirty = true)`）。
 *   3. `DiscardChanges` 只发 `Finish("")`，不先清 `activeDialog`（上游同款，页面随即退出）。
 *
 * 本地差异（逐条写明原因，不伪造等价物）：
 *   - 上游 `repository.save(original, source)` 内部是 `delete(旧) + insert(新)`，并用返回值
 *     `originChanged` 决定是否迁移收藏/文章的 `origin` 与清源变量缓存。本地
 *     `RssSourceRepository` 没有单条 delete/insert，只有整表写回 `save(context, rules)` 与
 *     `deleteByIds`/`insertSources`，所以容器在内存里算出下一份全表（URL 改名的旧条被丢弃）
 *     后一次写回，再按「是否改名」显式调 `RssStarDao.updateOrigin` / `RssArticleDao.updateOrigin`
 *     / `CacheManager.clearSourceVariables` —— 与上游 `originChanged` 分支等价。
 *   - 上游 `old.removeSortCache()`：本地对应 `RssSourceSortUrls.removeCache(context, rules)`，
 *     键与上游同为 `md5(sourceUrl + sortUrl)`，且只在 `sortUrl` 是脚本时才有缓存键。
 *   - 上游 `SharedJsScope.remove(old.jsLib)`：本地没有按 jsLib 建立的缓存作用域（引擎
 *     `JsRuntime` 由 `@legado/sourceengine` 每次调用现建），故不做动作。
 *   - 上游 `app.assets.open("web/help/md/ruleHelp.md")`：本地走
 *     `context.resourceManager.getRawFileContentSync` 读同一路径的随包资源。
 *   - 上游 `GSON.fromJson(json, RssSource::class.java)` 对空 URL 也返回实体；本地
 *     `RssSourceCodec.parse` 在 `sourceUrl` 为空时返回 null（那是给导入用的判据），所以这里
 *     改用 `draftToSource()` 逐字段覆盖 `emptyRssSource('')`，新建源时不会被判成非法。
 */
import { RssSource, emptyRssSource } from '../model/RssSource';
import { RssSourceCodec } from '../data/codec/RssSourceCodec';
import { RssSourceRules, RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { RssSourceSortUrls } from '../bookSource/RssSourceSortUrls';
import { CacheManager } from '../data/repository/CacheManager';
import { RssStarDao } from '../data/dao/RssStarDao';
import { RssArticleDao } from '../data/dao/RssArticleDao';
import { autoCompleteRule } from '../bookSource/RuleComplete';
import { CookieStore } from '@legado/sourceengine';
import { appContainer } from '../di/AppContainer';
import { util } from '@kit.ArkTS';
import {
  RSS_SOURCE_EDIT_TABS, RssSourceEditDialog, RssSourceEditEffect, RssSourceEditIntent,
  RssSourceEditSheet, RssSourceEditUiState, emptyRssSourceEditUiState,
  rssSourceEditDialogConfirmDiscard, rssSourceEditEffectCopy, rssSourceEditEffectDebug,
  rssSourceEditEffectFinish, rssSourceEditEffectLogin, rssSourceEditEffectMessage,
  rssSourceEditEffectReadClipboard, rssSourceEditEffectShare, rssSourceEditEffectVariable,
  rssSourceEditSheetHelp, rssSourceEditSheetLog, rssSourceEditSheetVariable
} from '../domain/contract/RssSourceEditContract';
import { BookSourceEditFieldUi, bookSourceEditFieldUi, variableEditorUiState } from '../domain/contract/BookSourceEditContract';
import { Strings } from '../lib/Strings';

/** 一个字段槽：`key` 是草稿 JSON 的顶层键，`label` 是界面标题（上游是 `@StringRes`）。 */
interface RssFieldSpec {
  key: string;
  label: string;
}

/** 取字符串键的中文原文；键缺失时回退到键名，避免界面出现空白标签。 */
function labelOf(resKey: string): string {
  const text: string = Strings.get(resKey);
  return text.length > 0 ? text : resKey;
}

/**
 * 四个选项卡的字段表，合计 32 项。
 *
 * `key` 与上游 `SPECS`（`RssSourceEditViewModel.kt:146-150`）逐项一致，顺序也一致；
 * 两处上游用字面量而不是 `@StringRes` 的（`jsLib` / `shouldOverrideUrlLoading`）照抄字面量。
 */
const SPECS: Map<string, RssFieldSpec[]> = new Map<string, RssFieldSpec[]>();

SPECS.set('Base', [
  { key: 'sourceName', label: labelOf('source_name') },
  { key: 'sourceUrl', label: labelOf('source_url') },
  { key: 'sourceIcon', label: labelOf('source_icon') },
  { key: 'sourceGroup', label: labelOf('source_group') },
  { key: 'sourceComment', label: labelOf('comment') },
  { key: 'searchUrl', label: labelOf('r_search_url') },
  { key: 'sortUrl', label: labelOf('sort_url') },
  { key: 'loginUrl', label: labelOf('login_url') },
  { key: 'loginUi', label: labelOf('login_ui') },
  { key: 'loginCheckJs', label: labelOf('login_check_js') },
  { key: 'coverDecodeJs', label: labelOf('cover_decode_js') },
  { key: 'header', label: labelOf('source_http_header') },
  { key: 'variableComment', label: labelOf('variable_comment') },
  { key: 'concurrentRate', label: labelOf('concurrent_rate') },
  { key: 'jsLib', label: 'jsLib' }
]);

SPECS.set('Start', [
  { key: 'startHtml', label: labelOf('r_startHtml') },
  { key: 'startStyle', label: labelOf('r_startStyle') },
  { key: 'startJs', label: labelOf('r_startJs') },
  { key: 'preloadJs', label: labelOf('r_preloadJs') }
]);

SPECS.set('List', [
  { key: 'ruleArticles', label: labelOf('r_articles') },
  { key: 'ruleNextPage', label: labelOf('r_next') },
  { key: 'ruleTitle', label: labelOf('r_title') },
  { key: 'rulePubDate', label: labelOf('r_date') },
  { key: 'ruleDescription', label: labelOf('r_description') },
  { key: 'ruleImage', label: labelOf('r_image') },
  { key: 'ruleLink', label: labelOf('r_link') }
]);

SPECS.set('WebView', [
  { key: 'ruleContent', label: labelOf('r_content') },
  { key: 'style', label: labelOf('r_style') },
  { key: 'injectJs', label: labelOf('r_inject_js') },
  { key: 'contentWhitelist', label: labelOf('c_whitelist') },
  { key: 'contentBlacklist', label: labelOf('c_blacklist') },
  { key: 'shouldOverrideUrlLoading', label: 'URL 跳转拦截 JS' }
]);

/** 保存失败时的兜底提示（上游 `it.localizedMessage ?: "Error"`）。 */
const FALLBACK_ERROR = 'Error';

/** 导入文本格式不对时的提示（上游 `it.localizedMessage ?: "格式不对"`）。 */
const WRONG_FORMAT = '格式不对';

/** 变量面板的默认说明（上游 `getDisplayVariableComment("源变量可在js中通过source.getVariable()获取")`）。 */
const VARIABLE_FALLBACK = '源变量可在js中通过source.getVariable()获取';

/** 读草稿里的字符串键；缺失、null 或非字符串一律给空串（上游 `asString` 对 null 会抛，这里防御）。 */
function readText(draft: Record<string, Object>, key: string): string {
  const value: Object | undefined = draft[key];
  if (value === undefined || value === null || typeof value !== 'string') {
    return '';
  }
  return value as string;
}

/** 读草稿里的布尔键；缺失或类型不对时用调用方给的默认值。 */
function readBool(draft: Record<string, Object>, key: string, fallback: boolean): boolean {
  const value: Object | undefined = draft[key];
  if (value === undefined || value === null || typeof value !== 'boolean') {
    return fallback;
  }
  return value as boolean;
}

/** 读草稿里的数字键；缺失或类型不对时用调用方给的默认值。 */
function readNum(draft: Record<string, Object>, key: string, fallback: number): number {
  const value: Object | undefined = draft[key];
  if (value === undefined || value === null || typeof value !== 'number') {
    return fallback;
  }
  return value as number;
}

/** 可空字符串键：草稿里没有就留 undefined（上游 GSON 对缺失键不写字段）。 */
function readOptionalText(draft: Record<string, Object>, key: string): string | undefined {
  const value: Object | undefined = draft[key];
  if (value === undefined || value === null || typeof value !== 'string') {
    return undefined;
  }
  const text: string = value as string;
  return text.length === 0 ? undefined : text;
}

/**
 * 上游 `json.remove(k)` / `json.addProperty(k, v)` 的本地等价物。
 *
 * 关键行为：**空白值等于删除该键**，不是写空串 —— 上游 `update(k, v)` 用 `json.remove(k)`。
 * 这一条决定了「把字段清空后保存」会把该键从订阅源里去掉。
 *
 * ArkTS 禁用 `delete` 与 `Reflect.deleteProperty`（`arkts-no-delete` / `arkts-limited-stdlib`），
 * 所以「删键」用重建对象表达：新建一个对象，跳过目标键后拷贝其余键。
 */
function writeDraftText(draft: Record<string, Object>, key: string, value: string): Record<string, Object> {
  const next: Record<string, Object> = {};
  const keys: string[] = Object.keys(draft);
  for (let i = 0; i < keys.length; i++) {
    const name: string = keys[i];
    if (name === key) {
      continue;
    }
    next[name] = draft[name];
  }
  if (value.trim().length > 0) {
    next[key] = value;
  }
  return next;
}

/** 上游 `equal(a: String?, b: String?)`：空串与 null 视为相等。 */
function sameText(a: string | null | undefined, b: string | null | undefined): boolean {
  const left: string = a === undefined || a === null ? '' : a;
  const right: string = b === undefined || b === null ? '' : b;
  return left === right;
}

/**
 * 上游 `RssSource.equal(other)`（`RssSource.kt:137-177`）的逐字段等价物。
 *
 * 不比较 `lastUpdateTime` / `customOrder` / `redirectPolicy` / `showWebLog` 之外的可变项时，
 * 上游是怎么写的就怎么抄 —— 保存时据此决定是否刷新 `lastUpdateTime` 与清缓存。
 */
function rssSourceEqual(a: RssSource, b: RssSource): boolean {
  if (!sameText(a.sourceUrl, b.sourceUrl)) return false;
  if (!sameText(a.sourceName, b.sourceName)) return false;
  if (!sameText(a.sourceIcon, b.sourceIcon)) return false;
  if (a.enabled !== b.enabled) return false;
  if (!sameText(a.sourceGroup, b.sourceGroup)) return false;
  const aCookie: boolean | null | undefined = a.enabledCookieJar;
  const bCookie: boolean | null | undefined = b.enabledCookieJar;
  if (aCookie !== bCookie) return false;
  if (!sameText(a.sourceComment, b.sourceComment)) return false;
  if (!sameText(a.concurrentRate, b.concurrentRate)) return false;
  if (!sameText(a.header, b.header)) return false;
  if (!sameText(a.loginUrl, b.loginUrl)) return false;
  if (!sameText(a.loginUi, b.loginUi)) return false;
  if (!sameText(a.loginCheckJs, b.loginCheckJs)) return false;
  if (!sameText(a.coverDecodeJs, b.coverDecodeJs)) return false;
  if (!sameText(a.sortUrl, b.sortUrl)) return false;
  if (a.singleUrl !== b.singleUrl) return false;
  if (a.articleStyle !== b.articleStyle) return false;
  if (!sameText(a.ruleArticles, b.ruleArticles)) return false;
  if (!sameText(a.ruleNextPage, b.ruleNextPage)) return false;
  if (!sameText(a.ruleTitle, b.ruleTitle)) return false;
  if (!sameText(a.rulePubDate, b.rulePubDate)) return false;
  if (!sameText(a.ruleDescription, b.ruleDescription)) return false;
  if (!sameText(a.ruleLink, b.ruleLink)) return false;
  if (!sameText(a.ruleContent, b.ruleContent)) return false;
  if (a.enableJs !== b.enableJs) return false;
  if (a.loadWithBaseUrl !== b.loadWithBaseUrl) return false;
  if (!sameText(a.variableComment, b.variableComment)) return false;
  if (!sameText(a.style, b.style)) return false;
  if (!sameText(a.injectJs, b.injectJs)) return false;
  if (!sameText(a.preloadJs, b.preloadJs)) return false;
  if (!sameText(a.startHtml, b.startHtml)) return false;
  if (!sameText(a.startStyle, b.startStyle)) return false;
  if (!sameText(a.startJs, b.startJs)) return false;
  if (a.showWebLog !== b.showWebLog) return false;
  if (a.type !== b.type) return false;
  if (a.preload !== b.preload) return false;
  if (a.cacheFirst !== b.cacheFirst) return false;
  if (!sameText(a.searchUrl, b.searchUrl)) return false;
  return true;
}

/**
 * 上游 `GSON.fromJson(json, RssSource::class.java)` 的本地等价物。
 *
 * 与 `RssSourceCodec.parse` 的区别：**不要求 `sourceUrl` 非空**。`parse` 把「URL 为空」当非法
 * 输入（给导入用），但编辑页新建源时 URL 就是空的，那时仍要保留用户已填的其他字段。
 */
function draftToSource(draft: Record<string, Object>): RssSource {
  const source: RssSource = emptyRssSource('');
  source.sourceUrl = readText(draft, 'sourceUrl');
  source.sourceName = readText(draft, 'sourceName');
  source.sourceIcon = readText(draft, 'sourceIcon');
  source.sourceGroup = readOptionalText(draft, 'sourceGroup');
  source.sourceComment = readOptionalText(draft, 'sourceComment');
  source.enabled = readBool(draft, 'enabled', true);
  source.variableComment = readOptionalText(draft, 'variableComment');
  source.jsLib = readOptionalText(draft, 'jsLib');
  const cookie: Object | undefined = draft['enabledCookieJar'];
  source.enabledCookieJar = cookie === undefined || cookie === null || typeof cookie !== 'boolean'
    ? true : cookie as boolean;
  source.concurrentRate = readOptionalText(draft, 'concurrentRate');
  source.header = readOptionalText(draft, 'header');
  source.loginUrl = readOptionalText(draft, 'loginUrl');
  source.loginUi = readOptionalText(draft, 'loginUi');
  source.loginCheckJs = readOptionalText(draft, 'loginCheckJs');
  source.coverDecodeJs = readOptionalText(draft, 'coverDecodeJs');
  source.sortUrl = readOptionalText(draft, 'sortUrl');
  source.singleUrl = readBool(draft, 'singleUrl', false);
  source.articleStyle = readNum(draft, 'articleStyle', 0);
  source.ruleArticles = readOptionalText(draft, 'ruleArticles');
  source.ruleNextPage = readOptionalText(draft, 'ruleNextPage');
  source.ruleTitle = readOptionalText(draft, 'ruleTitle');
  source.rulePubDate = readOptionalText(draft, 'rulePubDate');
  source.ruleDescription = readOptionalText(draft, 'ruleDescription');
  source.ruleImage = readOptionalText(draft, 'ruleImage');
  source.ruleLink = readOptionalText(draft, 'ruleLink');
  source.ruleContent = readOptionalText(draft, 'ruleContent');
  source.contentWhitelist = readOptionalText(draft, 'contentWhitelist');
  source.contentBlacklist = readOptionalText(draft, 'contentBlacklist');
  source.shouldOverrideUrlLoading = readOptionalText(draft, 'shouldOverrideUrlLoading');
  source.style = readOptionalText(draft, 'style');
  source.enableJs = readBool(draft, 'enableJs', true);
  source.loadWithBaseUrl = readBool(draft, 'loadWithBaseUrl', true);
  source.injectJs = readOptionalText(draft, 'injectJs');
  source.preloadJs = readOptionalText(draft, 'preloadJs');
  source.startHtml = readOptionalText(draft, 'startHtml');
  source.startStyle = readOptionalText(draft, 'startStyle');
  source.startJs = readOptionalText(draft, 'startJs');
  source.showWebLog = readBool(draft, 'showWebLog', false);
  source.lastUpdateTime = readNum(draft, 'lastUpdateTime', 0);
  source.customOrder = readNum(draft, 'customOrder', 0);
  source.type = readNum(draft, 'type', 0);
  source.preload = readBool(draft, 'preload', false);
  source.cacheFirst = readBool(draft, 'cacheFirst', false);
  source.searchUrl = readOptionalText(draft, 'searchUrl');
  const redirect: string = readText(draft, 'redirectPolicy');
  source.redirectPolicy = redirect.length === 0 ? 'ASK_CROSS_ORIGIN' : redirect;
  return source;
}

/** UiState 的可变实现：`clone()` 保证状态快照不与调用方共享引用。 */
export class RssSourceEditUiStateModel implements RssSourceEditUiState {
  loading: boolean = true;
  selectedTab: string = 'Base';
  fields: Map<string, BookSourceEditFieldUi[]> = new Map<string, BookSourceEditFieldUi[]>();
  enabled: boolean = true;
  singleUrl: boolean = false;
  cookieJar: boolean = true;
  preload: boolean = false;
  type: number = 0;
  articleStyle: number = 0;
  autoComplete: boolean = false;
  dirty: boolean = false;
  selectedField: string | undefined = undefined;
  activeSheet: RssSourceEditSheet | undefined = undefined;
  activeDialog: RssSourceEditDialog | undefined = undefined;

  constructor(state?: RssSourceEditUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.selectedTab = state.selectedTab;
      this.fields = RssSourceEditUiStateModel.copyFields(state.fields);
      this.enabled = state.enabled;
      this.singleUrl = state.singleUrl;
      this.cookieJar = state.cookieJar;
      this.preload = state.preload;
      this.type = state.type;
      this.articleStyle = state.articleStyle;
      this.autoComplete = state.autoComplete;
      this.dirty = state.dirty;
      this.selectedField = state.selectedField;
      this.activeSheet = RssSourceEditUiStateModel.copySheet(state.activeSheet);
      this.activeDialog = RssSourceEditUiStateModel.copyDialog(state.activeDialog);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): RssSourceEditUiStateModel {
    return new RssSourceEditUiStateModel(this);
  }

  static copyFields(source: Map<string, BookSourceEditFieldUi[]>): Map<string, BookSourceEditFieldUi[]> {
    const copy: Map<string, BookSourceEditFieldUi[]> = new Map<string, BookSourceEditFieldUi[]>();
    source.forEach((fields: BookSourceEditFieldUi[], tab: string) => {
      const list: BookSourceEditFieldUi[] = [];
      for (const field of fields) {
        list.push(bookSourceEditFieldUi(field.path, field.label, field.value));
      }
      copy.set(tab, list);
    });
    return copy;
  }

  static copySheet(sheet: RssSourceEditSheet | undefined): RssSourceEditSheet | undefined {
    if (sheet === undefined) {
      return undefined;
    }
    if (sheet.editor === undefined) {
      return { kind: sheet.kind, content: sheet.content, editor: undefined };
    }
    const editor = sheet.editor;
    return {
      kind: sheet.kind,
      content: sheet.content,
      editor: variableEditorUiState(editor.title, editor.key, editor.value, editor.comment)
    };
  }

  static copyDialog(dialog: RssSourceEditDialog | undefined): RssSourceEditDialog | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    return { kind: dialog.kind };
  }
}

/** RSS 订阅源编辑页容器。页面通过 `bindStateSink` / `bindEffectSink` 接状态与一次性动作。 */
export class RssSourceEditViewModel {
  private state: RssSourceEditUiStateModel = new RssSourceEditUiStateModel(emptyRssSourceEditUiState());
  private stateSink: ((state: RssSourceEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RssSourceEditEffect) => void) | undefined = undefined;
  /** 上游 `original`：进入页面时的源，undefined 表示新建。 */
  private originalSource: RssSource | undefined = undefined;
  /** 上游 `json`：草稿的 JSON 对象形态（只有顶层键，RSS 规则本身就是 String）。 */
  private draftJson: Record<string, Object> = {};
  /** 上游 `baseline`：最近一次「进入页面 / 保存成功」的序列化快照。 */
  private baselineJson: string = '';
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：保存、导入、读文件都不允许并发改写草稿。 */
  private chain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: RssSourceEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssSourceEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssSourceEditUiState {
    return this.snapshot();
  }

  /** 页面 `aboutToDisappear` 调；上游对应 `onCleared()`，本容器没有需要取消的协程。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  initialize(context: Context | undefined): void {
    this.context = context;
  }

  onIntent(intent: RssSourceEditIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'Load') {
      this.enqueue((): Promise<void> => this.load(intent.textValue.length === 0 ? undefined : intent.textValue));
      return;
    }
    if (kind === 'SelectTab') {
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.selectedTab = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateField') {
      this.updateField(intent.textValue, intent.secondText);
      return;
    }
    if (kind === 'EditField') {
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.selectedField = intent.textValue.length === 0 ? undefined : intent.textValue;
      });
      return;
    }
    if (kind === 'SetEnabled') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.enabled = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetSingleUrl') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.singleUrl = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetCookieJar') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.cookieJar = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetPreload') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.preload = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetType') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.type = intent.numberValue;
      });
      return;
    }
    if (kind === 'SetArticleStyle') {
      this.updateFlags((state: RssSourceEditUiStateModel): void => {
        state.articleStyle = intent.numberValue;
      });
      return;
    }
    if (kind === 'ToggleAutoComplete') {
      // 上游只翻布尔，不重算 dirty（`RssSourceEditViewModel.kt:43`）。
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.autoComplete = !state.autoComplete;
      });
      return;
    }
    if (kind === 'Save') {
      this.enqueue((): Promise<void> => this.save((url: string): RssSourceEditEffect =>
        rssSourceEditEffectFinish(url)));
      return;
    }
    if (kind === 'SaveDebug') {
      this.enqueue((): Promise<void> => this.save((url: string): RssSourceEditEffect =>
        rssSourceEditEffectDebug(url)));
      return;
    }
    if (kind === 'SaveLogin') {
      this.enqueue((): Promise<void> => this.save((url: string): RssSourceEditEffect =>
        rssSourceEditEffectLogin(url)));
      return;
    }
    if (kind === 'Copy') {
      this.emit(rssSourceEditEffectCopy(RssSourceCodec.stringify(this.currentSource(this.state))));
      return;
    }
    if (kind === 'Share') {
      this.emit(rssSourceEditEffectShare(RssSourceCodec.stringify(this.currentSource(this.state))));
      return;
    }
    if (kind === 'Paste') {
      this.emit(rssSourceEditEffectReadClipboard());
      return;
    }
    if (kind === 'Import') {
      this.importText(intent.textValue);
      return;
    }
    if (kind === 'ClearCookie') {
      this.enqueue((): Promise<void> => this.clearCookie());
      return;
    }
    if (kind === 'SetVariable') {
      this.enqueue((): Promise<void> => this.save((url: string): RssSourceEditEffect =>
        rssSourceEditEffectVariable(url)));
      return;
    }
    if (kind === 'UpdateVariable') {
      this.updateVariable(intent.textValue);
      return;
    }
    if (kind === 'SaveVariable') {
      this.enqueue((): Promise<void> => this.saveVariable());
      return;
    }
    if (kind === 'ShowLog') {
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.activeSheet = rssSourceEditSheetLog();
      });
      return;
    }
    if (kind === 'Help') {
      this.enqueue((): Promise<void> => this.showHelp());
      return;
    }
    if (kind === 'DismissSheet') {
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.activeSheet = undefined;
      });
      return;
    }
    if (kind === 'Back') {
      // 上游 `:62-64`：有未保存改动先确认，否则直接 Finish。
      if (this.state.dirty) {
        this.mutate((state: RssSourceEditUiStateModel): void => {
          state.activeDialog = rssSourceEditDialogConfirmDiscard();
        });
      } else {
        this.emit(rssSourceEditEffectFinish(''));
      }
      return;
    }
    if (kind === 'DismissDialog') {
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.activeDialog = undefined;
      });
      return;
    }
    if (kind === 'DiscardChanges') {
      // 上游 `:67` 只发 Finish，不清 activeDialog（页面随即退出）。
      this.emit(rssSourceEditEffectFinish(''));
    }
  }

  /**
   * 对齐上游 `load(url)`（`:69`）：给了 URL 就取那条，取不到给空源；没给就是新建。
   * 随后 `apply(source, true)`。
   */
  private async load(sourceUrl: string | undefined): Promise<void> {
    let source: RssSource = emptyRssSource('');
    const context: Context | undefined = this.context;
    if (sourceUrl !== undefined && sourceUrl.length > 0 && context !== undefined) {
      const found: RssSource | undefined = await appContainer().rssSource.getByKey(context, sourceUrl);
      if (found !== undefined) {
        source = found;
      }
    }
    this.applySource(source, true);
    if (sourceUrl === undefined || sourceUrl.length === 0) {
      this.originalSource = undefined;
    }
  }

  /**
   * 上游 `apply(s, asOriginal)`（`:81`）：重建草稿与字段表，**整体替换** UiState。
   *
   * 与书源版的差异照抄上游：`selectedTab` 回默认 `Base`、`autoComplete` 回 `false`、
   * sheet / dialog / selectedField 一并清空（上游是 `_uiState.value = RssSourceEditUiState(...)`）。
   */
  private applySource(source: RssSource, asOriginal: boolean): void {
    const json: string = RssSourceCodec.stringify(source);
    this.draftJson = JSON.parse(json) as Record<string, Object>;
    if (asOriginal) {
      this.originalSource = source;
      this.baselineJson = json;
    }
    const next: RssSourceEditUiStateModel = new RssSourceEditUiStateModel();
    next.loading = false;
    next.fields = this.buildFieldGroups();
    next.enabled = source.enabled;
    next.singleUrl = source.singleUrl;
    next.cookieJar = source.enabledCookieJar === undefined || source.enabledCookieJar === null
      ? true : source.enabledCookieJar;
    next.preload = source.preload;
    next.type = source.type;
    next.articleStyle = source.articleStyle;
    next.dirty = false;
    this.replaceState(next);
  }

  /** 上游 `update(k, v)`（`:82`）：改草稿 + 同步所有 tab 里同键的显示值 + 置 dirty。 */
  private updateField(key: string, value: string): void {
    this.draftJson = writeDraftText(this.draftJson, key, value);
    this.mutate((state: RssSourceEditUiStateModel): void => {
      state.fields.forEach((fields: BookSourceEditFieldUi[], _tab: string) => {
        for (let i = 0; i < fields.length; i++) {
          if (fields[i].path === key) {
            fields[i] = bookSourceEditFieldUi(key, fields[i].label, value);
          }
        }
      });
      state.dirty = true;
    });
  }

  /** 上游 `flag(f)`（`:83`）：改一个状态值后无条件置 dirty。 */
  private updateFlags(transform: (state: RssSourceEditUiStateModel) => void): void {
    this.mutate((state: RssSourceEditUiStateModel): void => {
      transform(state);
      state.dirty = true;
    });
  }

  /**
   * 上游 `current()`（`:84`）：草稿解析成实体 → 用 UiState 的六个值覆盖 → 自动补全时补规则。
   *
   * 补全顺序与上游逐条一致：`ruleNextPage`（type 2，父规则 `ruleArticles`）→ `ruleTitle` →
   * `rulePubDate` → `ruleDescription` → `ruleImage`（type 3）→ `ruleLink` → `ruleContent`。
   */
  private currentSource(state: RssSourceEditUiState): RssSource {
    const source: RssSource = draftToSource(this.draftJson);
    source.enabled = state.enabled;
    source.singleUrl = state.singleUrl;
    source.enabledCookieJar = state.cookieJar;
    source.preload = state.preload;
    source.type = state.type;
    source.articleStyle = state.articleStyle;
    if (state.autoComplete) {
      const pre: string | null | undefined = source.ruleArticles;
      source.ruleNextPage = autoCompleteRule(source.ruleNextPage, pre, 2);
      source.ruleTitle = autoCompleteRule(source.ruleTitle, pre);
      source.rulePubDate = autoCompleteRule(source.rulePubDate, pre);
      source.ruleDescription = autoCompleteRule(source.ruleDescription, pre);
      source.ruleImage = autoCompleteRule(source.ruleImage, pre, 3);
      source.ruleLink = autoCompleteRule(source.ruleLink, pre);
      source.ruleContent = autoCompleteRule(source.ruleContent, pre);
    }
    return source;
  }

  /** 上游 `groups()`（`:143`）：四个 tab 各建一份字段表，值从草稿顶层键读。 */
  private buildFieldGroups(): Map<string, BookSourceEditFieldUi[]> {
    const groups: Map<string, BookSourceEditFieldUi[]> = new Map<string, BookSourceEditFieldUi[]>();
    for (const tab of RSS_SOURCE_EDIT_TABS) {
      const specs: RssFieldSpec[] | undefined = SPECS.get(tab);
      const fields: BookSourceEditFieldUi[] = [];
      if (specs !== undefined) {
        for (const spec of specs) {
          fields.push(bookSourceEditFieldUi(spec.key, spec.label, readText(this.draftJson, spec.key)));
        }
      }
      groups.set(tab, fields);
    }
    return groups;
  }

  /**
   * 上游 `save(effect)`（`:85-112`）：校验 → 变更判定 → 清缓存 → 落库 → 复位 → 执行动作。
   *
   * 本地写回方式：算出「下一份全表」（URL 改名的旧条被丢弃、同 URL 原位替换）后一次
   * `repository.save`，等价于上游的 `delete(旧) + insert(新)`；改名时再按上游
   * `originChanged` 分支迁移收藏/文章的 origin 并清旧源的变量缓存。
   */
  private async save(buildEffect: (url: string) => RssSourceEditEffect): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(rssSourceEditEffectMessage('无法访问本地订阅源存储'));
      return;
    }
    let source: RssSource;
    try {
      source = this.currentSource(this.state);
      if (source.sourceName.trim().length === 0 || source.sourceUrl.trim().length === 0) {
        throw new Error(labelOf('non_null_name_url'));
      }
      const old: RssSource = this.originalSource === undefined ? emptyRssSource('') : this.originalSource;
      if (!rssSourceEqual(source, old)) {
        source.lastUpdateTime = Date.now();
        // 上游 `if (old.sortUrl != s.sortUrl) old.removeSortCache()`：只在脚本分类地址变了才清。
        if (!sameText(old.sortUrl, source.sortUrl)) {
          const oldRules: RssSourceRules = RssSourceRulesParser.fromSource(old);
          await RssSourceSortUrls.removeCache(context, oldRules);
        }
        // 上游 `if (old.jsLib != s.jsLib) SharedJsScope.remove(old.jsLib)`：本地无该缓存作用域。
      }
      const original: RssSource | undefined = this.originalSource;
      const oldUrl: string = original === undefined ? '' : original.sourceUrl;
      const originChanged: boolean = original !== undefined && oldUrl !== source.sourceUrl;
      let all: RssSource[] = appContainer().rssSource.getAll();
      if (all.length === 0) {
        all = await appContainer().rssSource.load(context);
      }
      const next: RssSource[] = [];
      let replaced: boolean = false;
      for (const item of all) {
        if (item.sourceUrl === source.sourceUrl) {
          if (!replaced) {
            next.push(source);
            replaced = true;
          }
          continue;
        }
        // URL 改名：旧条不再保留（上游 `sourceDao.delete(oldSource)`）。
        if (originChanged && item.sourceUrl === oldUrl) {
          continue;
        }
        next.push(item);
      }
      if (!replaced) {
        next.push(source);
      }
      await appContainer().rssSource.save(context, next);
      if (originChanged) {
        // 上游 `repository.save` 里 `originChanged` 为真时做的三件事。
        await RssStarDao.updateOrigin(context, source.sourceUrl, oldUrl);
        await RssArticleDao.updateOrigin(context, source.sourceUrl, oldUrl);
        await CacheManager.clearSourceVariables(context, oldUrl);
      }
      this.originalSource = source;
      this.baselineJson = RssSourceCodec.stringify(source);
    } catch (error) {
      this.emit(rssSourceEditEffectMessage(
        error instanceof Error && error.message.length > 0 ? error.message : FALLBACK_ERROR));
      return;
    }
    this.mutate((state: RssSourceEditUiStateModel): void => {
      state.dirty = false;
    });
    const effect: RssSourceEditEffect = buildEffect(source.sourceUrl);
    if (effect.kind === 'Variable') {
      await this.showVariable(effect.textValue);
      return;
    }
    this.emit(effect);
  }

  /**
   * 上游 `showVariable(url)`（`:114-127`）：把「设置源变量」面板内容装进 UiState。
   * 变量值读 `CacheManager.getVariable`（caches 表），不是订阅源 JSON 的 `variableComment` 键。
   */
  private async showVariable(sourceUrl: string): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(rssSourceEditEffectMessage('无法访问本地订阅源存储'));
      return;
    }
    const source: RssSource | undefined = await appContainer().rssSource.getByKey(context, sourceUrl);
    if (source === undefined) {
      return;
    }
    const value: string = await CacheManager.getVariable(context, sourceUrl);
    const comment: string = source.variableComment === undefined || source.variableComment === null
      || source.variableComment.length === 0
      ? VARIABLE_FALLBACK
      : source.variableComment + '\n' + VARIABLE_FALLBACK;
    const editor = variableEditorUiState(labelOf('set_source_variable'), sourceUrl, value, comment);
    this.mutate((state: RssSourceEditUiStateModel): void => {
      state.activeSheet = rssSourceEditSheetVariable(editor);
    });
  }

  /** 上游 `updateVariable(value)`（`:129-134`）：只在面板是 Variable 时改编辑值。 */
  private updateVariable(value: string): void {
    this.mutate((state: RssSourceEditUiStateModel): void => {
      const sheet: RssSourceEditSheet | undefined = state.activeSheet;
      if (sheet === undefined || sheet.kind !== 'Variable' || sheet.editor === undefined) {
        return;
      }
      const editor = sheet.editor;
      state.activeSheet = rssSourceEditSheetVariable(
        variableEditorUiState(editor.title, editor.key, value, editor.comment));
    });
  }

  /** 上游 `saveVariable()`（`:136-140`）：写 `CacheManager.putVariable` 后关面板。 */
  private async saveVariable(): Promise<void> {
    const context: Context | undefined = this.context;
    const sheet: RssSourceEditSheet | undefined = this.state.activeSheet;
    if (context === undefined || sheet === undefined || sheet.kind !== 'Variable'
      || sheet.editor === undefined) {
      return;
    }
    const editor = sheet.editor;
    try {
      await CacheManager.putVariable(context, editor.key, editor.value);
    } catch (error) {
      this.emit(rssSourceEditEffectMessage(
        error instanceof Error && error.message.length > 0 ? error.message : FALLBACK_ERROR));
      return;
    }
    this.mutate((state: RssSourceEditUiStateModel): void => {
      state.activeSheet = undefined;
    });
  }

  /** 上游 `ClearCookie`（`:47`）：清该源 Cookie。上游不提示，本地同样不提示。 */
  private async clearCookie(): Promise<void> {
    const source: RssSource = this.currentSource(this.state);
    try {
      CookieStore.forSource(source.sourceUrl).removeCookie('');
    } catch (error) {
      this.emit(rssSourceEditEffectMessage(
        error instanceof Error && error.message.length > 0 ? error.message : FALLBACK_ERROR));
    }
  }

  /** 上游 `showHelp()`（`:70-80`）：读随包 md 帮助后开 Markdown 面板。 */
  private async showHelp(): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(rssSourceEditEffectMessage('无法读取随应用提供的订阅源帮助'));
      return;
    }
    try {
      const data: Uint8Array = context.resourceManager.getRawFileContentSync('web/help/md/ruleHelp.md');
      const text: string = util.TextDecoder.create('utf-8').decodeToString(data);
      this.mutate((state: RssSourceEditUiStateModel): void => {
        state.activeSheet = rssSourceEditSheetHelp(text);
      });
    } catch (_) {
      this.emit(rssSourceEditEffectMessage('订阅源帮助读取失败'));
    }
  }

  /**
   * 上游 `import(text)`（`:141`）：解析成功替换草稿并置 dirty，失败提示「格式不对」。
   *
   * 注意上游这里 `apply(it)` 不带 asOriginal，所以 `original` 与 `baseline` 保持不变，
   * 导入后页面仍是「有未保存改动」状态。
   */
  private importText(text: string): void {
    const parsed: RssSource | null = RssSourceCodec.parse(text);
    if (parsed === null) {
      this.emit(rssSourceEditEffectMessage(WRONG_FORMAT));
      return;
    }
    this.applySource(parsed, false);
    this.mutate((state: RssSourceEditUiStateModel): void => {
      state.dirty = true;
    });
  }

  /** 串行执行异步动作；异常兜底成提示，避免 Promise 链断掉后再也不动。 */
  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Error): void => {
      this.emit(rssSourceEditEffectMessage(error.message.length > 0 ? error.message : FALLBACK_ERROR));
    });
  }

  /** 整体替换状态（上游 `_uiState.value = ...`），用于 `apply`。 */
  private replaceState(next: RssSourceEditUiStateModel): void {
    if (this.disposed) {
      return;
    }
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private mutate(change: (state: RssSourceEditUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: RssSourceEditUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): RssSourceEditUiState {
    return this.state.clone();
  }

  private emit(effect: RssSourceEditEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
