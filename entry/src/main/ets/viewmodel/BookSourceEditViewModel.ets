/**
 * 书源编辑页状态容器。
 *
 * 逐项对齐上游 `ui/book/source/edit/BookSourceEditViewModel.kt`（430 行，全文）：
 *   - 编辑对象是整条书源：`draftJson` 持有「JSON 对象」形态的草稿，`baselineJson` 是进入
 *     页面（或上次保存）时的序列化快照，`dirty = 当前序列化 != baselineJson`。
 *   - 六个开关（enabled / enabledExplore / enabledCookieJar / eventListener / customButton
 *     / bookSourceType）只存在 UiState 里，`currentSource()` 时覆盖到草稿之上。
 *   - `autoComplete` 是纯界面状态，不写进草稿；但 `currentSource()` 在它为 true 时会调
 *     `completeRules()` 补全搜索/发现规则，所以它间接影响 dirty 与保存结果（上游同样如此）。
 *   - 所有 `SaveAndXxx` 都是「先保存、成功后执行动作」：`save(buildEffect)` 返回 sourceUrl，
 *     再交给 effect 工厂；`OpenVariable` 被容器拦下转成「打开变量面板」。
 *
 * 本地差异（逐条写明原因，不伪造等价物）：
 *   - 上游 `repository.insert(source)` / `repository.delete(source)` 是 DAO 直通；本地
 *     `BookSourceRepository` 只有整表写回 `save(context, rules)`，所以容器在内存里算出
 *     下一份全表（URL 改名的旧条被丢弃）后一次写回，效果与「delete 旧 + insert 新」一致。
 *   - 上游 `old.clearExploreKindsCache()`：本地发现分类不缓存（`bookSource/ExploreKind.ets`
 *     无任何缓存字段），没有可清的对象，故不做动作。
 *   - 上游 `SharedJsScope.remove(old.jsLib)`：本地没有按 jsLib 建立的缓存作用域（引擎
 *     `JsRuntime` 由 `@legado/sourceengine` 每次调用现建），故不做动作。
 *   - 上游 `concurrentRecordMap.remove(url)`：本地并发限流由引擎读 `concurrentRate` 现算，
 *     没有记录表，故不做动作。
 *   - 上游 `SourceConfig.removeSource(url)` 清的是源评分存储；本地只有书评分
 *     （`data/BookScoreRepository.ets`，键 `bookScore_${origin}_...`），没有源级评分键，
 *     故不做动作。
 */
import { BookSource } from '../model/BookSource';
import { BookSourceCodec } from '../data/codec/BookSourceCodec';
import { BookSourceImporter } from '../data/repository/BookSourceImporter';
import { ImportTextSource, WRONG_FORMAT } from '../data/model/ImportTextSource';
import { OldDataImporter } from '../data/repository/OldDataImporter';
import { CacheManager } from '../data/repository/CacheManager';
import { autoCompleteRule } from '../bookSource/RuleComplete';
import { CookieStore } from '@legado/sourceengine';
import { appContainer } from '../di/AppContainer';
import { util } from '@kit.ArkTS';
import {
  BOOK_SOURCE_EDIT_TABS, BookSourceEditDialog, BookSourceEditEffect, BookSourceEditFieldUi,
  BookSourceEditIntent, BookSourceEditSheet, BookSourceEditUiState,
  bookSourceEditDialogConfirmDiscard, bookSourceEditEffectCopyText, bookSourceEditEffectFinish,
  bookSourceEditEffectOpenDebug, bookSourceEditEffectOpenLogin, bookSourceEditEffectOpenSearch,
  bookSourceEditEffectOpenVariable, bookSourceEditEffectReadClipboard,
  bookSourceEditEffectShareText, bookSourceEditEffectShowMessage, bookSourceEditFieldUi,
  bookSourceEditSheetHelp, bookSourceEditSheetLog, bookSourceEditSheetVariable,
  bookSourceEditTabTitle, emptyBookSourceEditUiState, variableEditorUiState
} from '../domain/contract/BookSourceEditContract';
import { Strings } from '../lib/Strings';

/** 一个字段槽：`path` 是草稿 JSON 里的点分路径，`label` 是界面标题。 */
interface BookSourceEditFieldSpec {
  path: string;
  label: string;
}

/** 规则补全的一项：`key` 是规则对象里的字段名，`type` 1=文本 / 2=链接 / 3=图片。 */
interface RuleCompleteSpec {
  key: string;
  type: number;
}

/**
 * 六个选项卡的字段表，合计 68 项。
 * `path` 与上游 `FIELD_SPECS`（`BookSourceEditViewModel.kt:325-406`）逐项一致；
 * `label` 照本地既有文案（与上游 `values-zh-rCN/strings.xml` 对应条目同义）。
 */
const FIELD_SPECS: Map<string, BookSourceEditFieldSpec[]> = new Map<string, BookSourceEditFieldSpec[]>();

FIELD_SPECS.set('Base', [
  { path: 'bookSourceUrl', label: '源 URL' },
  { path: 'bookSourceName', label: '源名称' },
  { path: 'bookSourceGroup', label: '源分组' },
  { path: 'bookSourceComment', label: '源注释' },
  { path: 'loginUrl', label: '登录 URL' },
  { path: 'loginUi', label: '登录 UI' },
  { path: 'loginCheckJs', label: '登录检查 JS' },
  { path: 'coverDecodeJs', label: '封面解密' },
  { path: 'bookUrlPattern', label: '书籍 URL 正则' },
  { path: 'header', label: '请求头' },
  { path: 'variableComment', label: '变量说明' },
  { path: 'concurrentRate', label: '并发率' },
  { path: 'jsLib', label: 'jsLib' }
]);

FIELD_SPECS.set('Search', [
  { path: 'searchUrl', label: '搜索地址' },
  { path: 'ruleSearch.checkKeyWord', label: '校验关键字' },
  { path: 'ruleSearch.bookList', label: '书籍列表规则' },
  { path: 'ruleSearch.name', label: '书名规则' },
  { path: 'ruleSearch.author', label: '作者规则' },
  { path: 'ruleSearch.kind', label: '分类规则' },
  { path: 'ruleSearch.wordCount', label: '字数规则' },
  { path: 'ruleSearch.lastChapter', label: '最新章节规则' },
  { path: 'ruleSearch.intro', label: '简介规则' },
  { path: 'ruleSearch.coverUrl', label: '封面规则' },
  { path: 'ruleSearch.bookUrl', label: '详情页 URL 规则' }
]);

FIELD_SPECS.set('Explore', [
  { path: 'exploreUrl', label: '发现地址规则' },
  { path: 'ruleExplore.bookList', label: '书籍列表规则' },
  { path: 'ruleExplore.name', label: '书名规则' },
  { path: 'ruleExplore.author', label: '作者规则' },
  { path: 'ruleExplore.kind', label: '分类规则' },
  { path: 'ruleExplore.wordCount', label: '字数规则' },
  { path: 'ruleExplore.lastChapter', label: '最新章节规则' },
  { path: 'ruleExplore.intro', label: '简介规则' },
  { path: 'ruleExplore.coverUrl', label: '封面规则' },
  { path: 'ruleExplore.bookUrl', label: '详情页 URL 规则' },
  { path: 'homepageModules', label: '首页模块 (JSON)' }
]);

FIELD_SPECS.set('Info', [
  { path: 'ruleBookInfo.init', label: '预处理规则' },
  { path: 'ruleBookInfo.name', label: '书名规则' },
  { path: 'ruleBookInfo.author', label: '作者规则' },
  { path: 'ruleBookInfo.kind', label: '分类规则' },
  { path: 'ruleBookInfo.wordCount', label: '字数规则' },
  { path: 'ruleBookInfo.lastChapter', label: '最新章节规则' },
  { path: 'ruleBookInfo.intro', label: '简介规则' },
  { path: 'ruleBookInfo.coverUrl', label: '封面规则' },
  { path: 'ruleBookInfo.tocUrl', label: '目录 URL 规则' },
  { path: 'ruleBookInfo.canReName', label: '允许修改书名作者' },
  { path: 'ruleBookInfo.downloadUrls', label: '下载 URL 规则' },
  { path: 'ruleBookInfo.relatedBooks', label: '关联书籍' }
]);

FIELD_SPECS.set('Toc', [
  { path: 'ruleToc.preUpdateJs', label: '更新之前 JS' },
  { path: 'ruleToc.chapterList', label: '目录列表规则' },
  { path: 'ruleToc.chapterName', label: '章节名称规则' },
  { path: 'ruleToc.chapterUrl', label: '章节 URL 规则' },
  { path: 'ruleToc.formatJs', label: '格式化规则' },
  { path: 'ruleToc.isVolume', label: 'Volume 标识' },
  { path: 'ruleToc.updateTime', label: '更新时间' },
  { path: 'ruleToc.isVip', label: 'VIP 标识' },
  { path: 'ruleToc.isPay', label: '购买标识' },
  { path: 'ruleToc.nextTocUrl', label: '目录下一页规则' }
]);

FIELD_SPECS.set('Content', [
  { path: 'ruleContent.content', label: '正文规则' },
  { path: 'ruleContent.subContent', label: '副文规则' },
  { path: 'ruleContent.title', label: '章节名称规则' },
  { path: 'ruleContent.nextContentUrl', label: '正文下一页 URL 规则' },
  { path: 'ruleContent.webJs', label: 'WebView JS' },
  { path: 'ruleContent.sourceRegex', label: '资源正则' },
  { path: 'ruleContent.replaceRegex', label: '替换规则' },
  { path: 'ruleContent.imageStyle', label: '图片样式' },
  { path: 'ruleContent.imageDecode', label: '图片解密' },
  { path: 'ruleContent.payAction', label: '购买操作' },
  { path: 'ruleContent.callBackJs', label: 'callBackJs' }
]);

/**
 * `completeRules` 补全的字段（上游 `BookSourceEditViewModel.kt:214-238`）：
 * 搜索与发现各 8 项，`preRule` 一律取该组的 `bookList`。
 */
const RULE_COMPLETE_FIELDS: RuleCompleteSpec[] = [
  { key: 'name', type: 1 },
  { key: 'author', type: 1 },
  { key: 'kind', type: 1 },
  { key: 'wordCount', type: 1 },
  { key: 'lastChapter', type: 1 },
  { key: 'intro', type: 1 },
  { key: 'coverUrl', type: 3 },
  { key: 'bookUrl', type: 2 }
];

/** 上游 `BookSource()` 的字段默认值（`BookSource.kt:35-132`）。 */
function emptyBookSource(): BookSource {
  return {
    bookSourceUrl: '',
    bookSourceName: '',
    bookSourceGroup: null,
    bookSourceType: 0,
    bookUrlPattern: null,
    customOrder: 0,
    enabled: true,
    enabledExplore: true,
    jsLib: null,
    enabledCookieJar: true,
    concurrentRate: null,
    header: null,
    loginUrl: null,
    loginUi: null,
    loginCheckJs: null,
    coverDecodeJs: null,
    bookSourceComment: null,
    variableComment: null,
    lastUpdateTime: 0,
    respondTime: 180000,
    weight: 0,
    exploreUrl: null,
    exploreScreen: null,
    ruleExplore: null,
    searchUrl: null,
    ruleSearch: null,
    ruleBookInfo: null,
    ruleToc: null,
    ruleContent: null,
    ruleReview: null,
    eventListener: false,
    customButton: false,
    homepageModules: null,
    temporaryVariable: null
  };
}

/** 逐段下钻取字符串（上游 `JsonObject.stringAt`，`:410-419`）。 */
function readPathText(root: Record<string, Object>, path: string): string {
  const parts: string[] = path.split('.');
  let current: Record<string, Object> = root;
  for (let i = 0; i < parts.length - 1; i++) {
    const child: Object | undefined = current[parts[i]];
    if (child === undefined || child === null || typeof child !== 'object') {
      return '';
    }
    current = child as Record<string, Object>;
  }
  const value: Object | undefined = current[parts[parts.length - 1]];
  if (value === undefined || value === null || typeof value !== 'string') {
    // 上游末段非字符串时 `asString` 会抛；这里防御性返回空串，避免脏数据炸掉整页。
    return '';
  }
  return value as string;
}

/**
 * 逐段写入字符串（上游 `JsonObject.setPath`，`:421-430`）。
 *
 * 关键行为：**空白值等于删除该键**，不是写空串 —— 上游 `setPath` 用 `remove(parts.last())`。
 * 这一条决定了「把字段清空后保存」会把该规则键从书源里去掉。
 */
function writePathText(root: Record<string, Object>, path: string, value: string): Record<string, Object> {
  return writePathInto(root, path.split('.'), 0, value);
}

/**
 * `writePathText` 的逐层实现。
 *
 * ArkTS 禁用 `delete` 与 `Reflect.deleteProperty`（`arkts-no-delete` / `arkts-limited-stdlib`），
 * 所以「删键」用重建对象表达：每层都新建一个对象，跳过目标键后拷贝其余键。
 */
function writePathInto(node: Record<string, Object>, parts: string[], index: number, value: string): Record<string, Object> {
  const key: string = parts[index];
  const next: Record<string, Object> = {};
  const keys: string[] = Object.keys(node);
  for (let i = 0; i < keys.length; i++) {
    const name: string = keys[i];
    if (name === key) {
      continue;
    }
    next[name] = node[name];
  }
  if (index === parts.length - 1) {
    if (value.trim().length > 0) {
      next[key] = value;
    }
    return next;
  }
  const child: Object | undefined = node[key];
  const childRecord: Record<string, Object> =
    child !== undefined && child !== null && typeof child === 'object' ? child as Record<string, Object> : {};
  next[key] = writePathInto(childRecord, parts, index + 1, value);
  return next;
}

/** 上游 `JsonObject.setPath` 的布尔/数字等价写法：值来自 UiState，不走「空白删键」规则。 */
function writePathRaw(root: Record<string, Object>, path: string, value: Object): void {
  const parts: string[] = path.split('.');
  let current: Record<string, Object> = root;
  for (let i = 0; i < parts.length - 1; i++) {
    const key: string = parts[i];
    let child: Object | undefined = current[key];
    if (child === undefined || child === null || typeof child !== 'object') {
      const created: Record<string, Object> = {};
      current[key] = created;
      child = created;
    }
    current = child as Record<string, Object>;
  }
  current[parts[parts.length - 1]] = value;
}

/** 上游 `equal(a: String?, b: String?)`：空串与 null 视为相等。 */
function sameText(a: string | null | undefined, b: string | null | undefined): boolean {
  const left: string = a === undefined || a === null ? '' : a;
  const right: string = b === undefined || b === null ? '' : b;
  return left === right;
}

/** 键序无关的规范化 JSON，用于比较两个规则文本是否表达同一个对象。 */
function canonicalJson(value: Object | null): string {
  if (value === null) {
    return 'null';
  }
  if (typeof value === 'string') {
    return JSON.stringify(value);
  }
  if (typeof value === 'number' || typeof value === 'boolean') {
    return JSON.stringify(value);
  }
  if (Array.isArray(value)) {
    const items: string[] = [];
    for (const item of value as Object[]) {
      items.push(canonicalJson(item));
    }
    return '[' + items.join(',') + ']';
  }
  const record: Record<string, Object> = value as Record<string, Object>;
  const keys: string[] = Object.keys(record);
  keys.sort();
  const parts: string[] = [];
  for (const key of keys) {
    parts.push(JSON.stringify(key) + ':' + canonicalJson(record[key]));
  }
  return '{' + parts.join(',') + '}';
}

/** 规则列（JSON 文本）的规范化：空 / `"null"` / 非法文本按空对象参与比较。 */
function normalizeRuleText(text: string | null | undefined): string {
  if (text === undefined || text === null) {
    return '{}';
  }
  const trimmed: string = text.trim();
  if (trimmed.length === 0 || trimmed === 'null') {
    return '{}';
  }
  let parsed: Object;
  try {
    parsed = JSON.parse(trimmed) as Object;
  } catch (_) {
    return trimmed;
  }
  return canonicalJson(parsed);
}

/**
 * 上游 `BookSource.equal(other)`（`BookSource.kt:254-282`）的逐字段等价物。
 *
 * 不比较 `exploreScreen` / `lastUpdateTime` / `respondTime` / `weight` / `ruleReview`，
 * 与上游一致 —— 保存时据此决定是否刷新 `lastUpdateTime`。
 */
function bookSourceEqual(a: BookSource, b: BookSource): boolean {
  if (!sameText(a.bookSourceName, b.bookSourceName)) return false;
  if (!sameText(a.bookSourceUrl, b.bookSourceUrl)) return false;
  if (!sameText(a.bookSourceGroup, b.bookSourceGroup)) return false;
  if (a.bookSourceType !== b.bookSourceType) return false;
  if (!sameText(a.bookUrlPattern, b.bookUrlPattern)) return false;
  if (!sameText(a.bookSourceComment, b.bookSourceComment)) return false;
  if (a.customOrder !== b.customOrder) return false;
  if (a.enabled !== b.enabled) return false;
  if (a.enabledExplore !== b.enabledExplore) return false;
  const aCookie: boolean = a.enabledCookieJar === undefined || a.enabledCookieJar === null ? true : a.enabledCookieJar;
  const bCookie: boolean = b.enabledCookieJar === undefined || b.enabledCookieJar === null ? true : b.enabledCookieJar;
  if (aCookie !== bCookie) return false;
  if (!sameText(a.variableComment, b.variableComment)) return false;
  if (!sameText(a.concurrentRate, b.concurrentRate)) return false;
  if (!sameText(a.jsLib, b.jsLib)) return false;
  if (!sameText(a.header, b.header)) return false;
  if (!sameText(a.loginUrl, b.loginUrl)) return false;
  if (!sameText(a.loginUi, b.loginUi)) return false;
  if (!sameText(a.loginCheckJs, b.loginCheckJs)) return false;
  if (!sameText(a.coverDecodeJs, b.coverDecodeJs)) return false;
  if (!sameText(a.homepageModules, b.homepageModules)) return false;
  if (!sameText(a.exploreUrl, b.exploreUrl)) return false;
  if (!sameText(a.searchUrl, b.searchUrl)) return false;
  if (normalizeRuleText(a.ruleSearch) !== normalizeRuleText(b.ruleSearch)) return false;
  if (normalizeRuleText(a.ruleExplore) !== normalizeRuleText(b.ruleExplore)) return false;
  if (normalizeRuleText(a.ruleBookInfo) !== normalizeRuleText(b.ruleBookInfo)) return false;
  if (normalizeRuleText(a.ruleToc) !== normalizeRuleText(b.ruleToc)) return false;
  if (normalizeRuleText(a.ruleContent) !== normalizeRuleText(b.ruleContent)) return false;
  return true;
}

/**
 * 补全一组规则（上游 `completeRules` 的单个 `getXxxRule()` 分支）。
 *
 * `ruleText` 是书源列里的 JSON 文本；返回补全后的 JSON 文本（原文本非法时原样返回）。
 */
function completeRuleGroup(ruleText: string | null | undefined): string | null {
  if (ruleText === undefined || ruleText === null) {
    return null;
  }
  const trimmed: string = ruleText.trim();
  if (trimmed.length === 0 || trimmed === 'null') {
    return ruleText;
  }
  let parsed: Object;
  try {
    parsed = JSON.parse(trimmed) as Object;
  } catch (_) {
    return ruleText;
  }
  if (parsed === null || typeof parsed !== 'object') {
    return ruleText;
  }
  const rule: Record<string, Object> = parsed as Record<string, Object>;
  const bookList: Object | undefined = rule['bookList'];
  const preRule: string = typeof bookList === 'string' ? bookList as string : '';
  // 逐键拷贝到新对象：需要删掉的键直接跳过，避免 ArkTS 禁用的 delete / Reflect.deleteProperty。
  const completed: Record<string, Object> = {};
  const keys: string[] = Object.keys(rule);
  for (let i = 0; i < keys.length; i++) {
    const name: string = keys[i];
    let replaced: boolean = false;
    for (const spec of RULE_COMPLETE_FIELDS) {
      if (spec.key !== name) {
        continue;
      }
      replaced = true;
      const current: Object | undefined = rule[name];
      const text: string = typeof current === 'string' ? current as string : '';
      const next: string | undefined = autoCompleteRule(text, preRule, spec.type);
      if (next !== undefined) {
        completed[name] = next;
      }
      break;
    }
    if (!replaced) {
      completed[name] = rule[name];
    }
  }
  return JSON.stringify(completed);
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class BookSourceEditUiStateModel implements BookSourceEditUiState {
  loading: boolean = true;
  saving: boolean = false;
  selectedTab: string = 'Base';
  fieldGroups: Map<string, BookSourceEditFieldUi[]> = new Map<string, BookSourceEditFieldUi[]>();
  enabled: boolean = true;
  enabledExplore: boolean = true;
  enabledCookieJar: boolean = true;
  eventListener: boolean = false;
  customButton: boolean = false;
  bookSourceType: number = 0;
  autoComplete: boolean = false;
  dirty: boolean = false;
  activeSheet: BookSourceEditSheet | undefined = undefined;
  activeDialog: BookSourceEditDialog | undefined = undefined;

  constructor(state?: BookSourceEditUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.saving = state.saving;
      this.selectedTab = state.selectedTab;
      this.fieldGroups = BookSourceEditUiStateModel.copyFieldGroups(state.fieldGroups);
      this.enabled = state.enabled;
      this.enabledExplore = state.enabledExplore;
      this.enabledCookieJar = state.enabledCookieJar;
      this.eventListener = state.eventListener;
      this.customButton = state.customButton;
      this.bookSourceType = state.bookSourceType;
      this.autoComplete = state.autoComplete;
      this.dirty = state.dirty;
      this.activeSheet = BookSourceEditUiStateModel.copySheet(state.activeSheet);
      this.activeDialog = BookSourceEditUiStateModel.copyDialog(state.activeDialog);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): BookSourceEditUiStateModel {
    return new BookSourceEditUiStateModel(this);
  }

  static copyFieldGroups(source: Map<string, BookSourceEditFieldUi[]>): Map<string, BookSourceEditFieldUi[]> {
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

  static copySheet(sheet: BookSourceEditSheet | undefined): BookSourceEditSheet | undefined {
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

  static copyDialog(dialog: BookSourceEditDialog | undefined): BookSourceEditDialog | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    return { kind: dialog.kind };
  }
}

export class BookSourceEditViewModel {
  private state: BookSourceEditUiStateModel = new BookSourceEditUiStateModel(emptyBookSourceEditUiState());
  private stateSink: ((state: BookSourceEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: BookSourceEditEffect) => void) | undefined = undefined;
  /** 上游 `originalSource`：进入页面时的源，null 表示新建。 */
  private originalSource: BookSource | undefined = undefined;
  /** 上游 `draftJson`：草稿的 JSON 对象形态。 */
  private draftJson: Record<string, Object> = {};
  /** 上游 `baselineJson`：最近一次「进入页面 / 保存成功」的序列化快照。 */
  private baselineJson: string = '';
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：保存、导入、读文件都不允许并发改写草稿。 */
  private chain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: BookSourceEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: BookSourceEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): BookSourceEditUiState {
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

  onIntent(intent: BookSourceEditIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'Load') {
      this.enqueue((): Promise<void> => this.load(intent.textValue.length === 0 ? undefined : intent.textValue));
      return;
    }
    if (kind === 'SelectTab') {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.selectedTab = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateField') {
      this.updateField(intent.textValue, intent.secondText);
      return;
    }
    if (kind === 'SetEnabled') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.enabled = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetExploreEnabled') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.enabledExplore = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetCookieJarEnabled') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.enabledCookieJar = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetEventListener') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.eventListener = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetCustomButton') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.customButton = intent.boolValue;
      });
      return;
    }
    if (kind === 'SetSourceType') {
      this.updateFlags((state: BookSourceEditUiStateModel): void => {
        state.bookSourceType = intent.numberValue;
      });
      return;
    }
    if (kind === 'ImportText') {
      this.enqueue((): Promise<void> => this.importText(intent.textValue));
      return;
    }
    if (kind === 'ToggleAutoComplete') {
      // 上游只翻布尔，不重算 dirty（`BookSourceEditViewModel.kt:99`）。
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.autoComplete = !state.autoComplete;
      });
      return;
    }
    if (kind === 'Save') {
      this.enqueue((): Promise<void> => this.save((url: string): BookSourceEditEffect =>
        bookSourceEditEffectFinish(url)));
      return;
    }
    if (kind === 'SaveAndDebug') {
      this.enqueue((): Promise<void> => this.save((url: string): BookSourceEditEffect =>
        bookSourceEditEffectOpenDebug(url)));
      return;
    }
    if (kind === 'SaveAndLogin') {
      this.enqueue((): Promise<void> => this.save((url: string): BookSourceEditEffect =>
        bookSourceEditEffectOpenLogin(url)));
      return;
    }
    if (kind === 'SaveAndSearch') {
      // 上游 `save { OpenSearch(GSON.toJson(currentSource())) }`：lambda 忽略 url，序列化当前草稿。
      this.enqueue((): Promise<void> => this.save((_url: string): BookSourceEditEffect =>
        bookSourceEditEffectOpenSearch(BookSourceCodec.stringify(this.currentSource(this.state)))));
      return;
    }
    if (kind === 'Copy') {
      this.emit(bookSourceEditEffectCopyText(BookSourceCodec.stringify(this.currentSource(this.state))));
      return;
    }
    if (kind === 'Share') {
      this.emit(bookSourceEditEffectShareText(BookSourceCodec.stringify(this.currentSource(this.state))));
      return;
    }
    if (kind === 'Paste') {
      this.emit(bookSourceEditEffectReadClipboard());
      return;
    }
    if (kind === 'ClearCookie') {
      this.enqueue((): Promise<void> => this.clearCookie());
      return;
    }
    if (kind === 'ShowLog') {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.activeSheet = bookSourceEditSheetLog();
      });
      return;
    }
    if (kind === 'ShowHelp') {
      this.enqueue((): Promise<void> => this.showHelp());
      return;
    }
    if (kind === 'DismissSheet') {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.activeSheet = undefined;
      });
      return;
    }
    if (kind === 'SaveAndSetVariable') {
      this.enqueue((): Promise<void> => this.save((url: string): BookSourceEditEffect =>
        bookSourceEditEffectOpenVariable(url)));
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
    if (kind === 'RequestBack') {
      // 上游 `:103-110`：有未保存改动先确认，否则直接 Finish。
      if (this.state.dirty) {
        this.mutate((state: BookSourceEditUiStateModel): void => {
          state.activeDialog = bookSourceEditDialogConfirmDiscard();
        });
      } else {
        this.emit(bookSourceEditEffectFinish(''));
      }
      return;
    }
    if (kind === 'DismissDialog') {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.activeDialog = undefined;
      });
      return;
    }
    if (kind === 'DiscardChanges') {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.activeDialog = undefined;
      });
      this.emit(bookSourceEditEffectFinish(''));
    }
  }

  /**
   * 对齐上游 `load(sourceUrl)`（`:115-125`）：
   * 给了 URL 就取那条（取不到给空源），没给就是新建；随后 `applySource(asOriginal = true)`。
   */
  private async load(sourceUrl: string | undefined): Promise<void> {
    let source: BookSource = emptyBookSource();
    if (sourceUrl !== undefined) {
      const all: BookSource[] = appContainer().bookSource.getAll();
      for (const item of all) {
        if (item.bookSourceUrl === sourceUrl) {
          source = item;
          break;
        }
      }
    }
    this.applySource(source, true);
    if (sourceUrl === undefined) {
      this.originalSource = undefined;
    }
  }

  /** 上游 `applySource(source, asOriginal)`（`:127-147`）：重建草稿与字段表，保留 tab 与自动补全。 */
  private applySource(source: BookSource, asOriginal: boolean): void {
    const json: string = BookSourceCodec.stringify(source);
    this.draftJson = JSON.parse(json) as Record<string, Object>;
    if (asOriginal) {
      this.originalSource = source;
      this.baselineJson = json;
    }
    const currentTab: string = this.state.selectedTab;
    const currentAuto: boolean = this.state.autoComplete;
    this.mutate((state: BookSourceEditUiStateModel): void => {
      state.loading = false;
      state.selectedTab = currentTab;
      state.autoComplete = currentAuto;
      state.fieldGroups = this.buildFieldGroups();
      state.enabled = source.enabled;
      state.enabledExplore = source.enabledExplore;
      state.enabledCookieJar = source.enabledCookieJar === undefined || source.enabledCookieJar === null
        ? true : source.enabledCookieJar;
      state.eventListener = source.eventListener;
      state.customButton = source.customButton;
      state.bookSourceType = source.bookSourceType;
      state.dirty = this.isDirty(state);
    });
  }

  /** 上游 `updateField(path, value)`（`:149-161`）：改草稿 + 同步所有 tab 里同 path 的显示值。 */
  private updateField(path: string, value: string): void {
    this.draftJson = writePathText(this.draftJson, path, value);
    this.mutate((state: BookSourceEditUiStateModel): void => {
      state.fieldGroups.forEach((fields: BookSourceEditFieldUi[], _tab: string) => {
        for (let i = 0; i < fields.length; i++) {
          if (fields[i].path === path) {
            fields[i] = bookSourceEditFieldUi(path, fields[i].label, value);
          }
        }
      });
      state.dirty = this.isDirty(state);
    });
  }

  /** 上游 `updateFlags(transform)`（`:163-171`）：改六个状态值后重算 dirty。 */
  private updateFlags(transform: (state: BookSourceEditUiStateModel) => void): void {
    this.mutate((state: BookSourceEditUiStateModel): void => {
      transform(state);
      state.dirty = this.isDirty(state);
    });
  }

  /** 上游 `isDirty(state)`：`GSON.toJson(currentSource()) != baselineJson`。 */
  private isDirty(state: BookSourceEditUiState): boolean {
    return BookSourceCodec.stringify(this.currentSource(state)) !== this.baselineJson;
  }

  /**
   * 上游 `currentSource(state)`（`:173-190`）：
   * 草稿解析成实体 → 用 UiState 的六个值覆盖 → 自动补全开启时补规则。
   */
  private currentSource(state: BookSourceEditUiState): BookSource {
    const parsed: BookSource | null = BookSourceCodec.parse(JSON.stringify(this.draftJson));
    const source: BookSource = parsed === null ? emptyBookSource() : parsed;
    source.enabled = state.enabled;
    source.enabledExplore = state.enabledExplore;
    source.enabledCookieJar = state.enabledCookieJar;
    source.eventListener = state.eventListener;
    source.customButton = state.customButton;
    source.bookSourceType = state.bookSourceType;
    if (state.autoComplete) {
      this.completeRules(source);
    }
    return source;
  }

  /** 上游 `completeRules(source)`（`:214-238`）：搜索与发现各补 8 项，`preRule` 取 `bookList`。 */
  private completeRules(source: BookSource): void {
    source.ruleSearch = completeRuleGroup(source.ruleSearch);
    source.ruleExplore = completeRuleGroup(source.ruleExplore);
  }

  /** 上游 `fieldsFor(tab)` + `fieldGroups()`：六个 tab 各建一份字段表。 */
  private buildFieldGroups(): Map<string, BookSourceEditFieldUi[]> {
    const groups: Map<string, BookSourceEditFieldUi[]> = new Map<string, BookSourceEditFieldUi[]>();
    for (const tab of BOOK_SOURCE_EDIT_TABS) {
      const specs: BookSourceEditFieldSpec[] | undefined = FIELD_SPECS.get(tab);
      const fields: BookSourceEditFieldUi[] = [];
      if (specs !== undefined) {
        for (const spec of specs) {
          fields.push(bookSourceEditFieldUi(spec.path, spec.label, readPathText(this.draftJson, spec.path)));
        }
      }
      groups.set(tab, fields);
    }
    return groups;
  }

  /**
   * 上游 `save(effect)`（`:209-244`）：校验 → 变更判定 → 整表写回 → 复位 → 执行动作。
   *
   * 本地写回方式：算出「下一份全表」（URL 改名的旧条被丢弃、同 URL 原位替换）后一次
   * `repository.save`，等价于上游的 `delete(旧) + insert(新)`。
   */
  private async save(buildEffect: (url: string) => BookSourceEditEffect): Promise<void> {
    this.mutate((state: BookSourceEditUiStateModel): void => {
      state.saving = true;
    });
    try {
      const source: BookSource = this.currentSource(this.state);
      if (source.bookSourceUrl.trim().length === 0 || source.bookSourceName.trim().length === 0) {
        throw new Error('名称和 URL 不能为空');
      }
      const old: BookSource = this.originalSource === undefined ? emptyBookSource() : this.originalSource;
      if (!bookSourceEqual(source, old)) {
        source.lastUpdateTime = Date.now();
        // 上游此处还清「发现分类缓存」与「jsLib 作用域」；本地两处都没有对应缓存（见文件头）。
      }
      const context: Context | undefined = this.context;
      if (context === undefined) {
        throw new Error('无法访问本地书源存储');
      }
      const all: BookSource[] = appContainer().bookSource.getAll();
      const next: BookSource[] = [];
      let replaced: boolean = false;
      for (const item of all) {
        if (item.bookSourceUrl === source.bookSourceUrl) {
          if (!replaced) {
            next.push(source);
            replaced = true;
          }
          continue;
        }
        // URL 改名：旧条不再保留（上游 `SourceHelp.deleteBookSource(旧 url)`）。
        if (this.originalSource !== undefined && item.bookSourceUrl === this.originalSource.bookSourceUrl) {
          continue;
        }
        next.push(item);
      }
      if (!replaced) {
        next.push(source);
      }
      await appContainer().bookSource.save(context, next);
      this.originalSource = source;
      this.baselineJson = BookSourceCodec.stringify(source);
      const url: string = source.bookSourceUrl;
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.saving = false;
        state.dirty = false;
      });
      const effect: BookSourceEditEffect = buildEffect(url);
      if (effect.kind === 'OpenVariable') {
        await this.showVariable(effect.textValue);
        return;
      }
      this.emit(effect);
    } catch (error) {
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.saving = false;
      });
      this.emit(bookSourceEditEffectShowMessage(
        error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 上游 `showVariable(sourceUrl)`（`:246-256`）：把「设置源变量」面板内容装进 UiState。
   * 变量值读 `CacheManager.getVariable`（caches 表），不是书源 JSON 的 `variable` 键。
   */
  private async showVariable(sourceUrl: string): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(bookSourceEditEffectShowMessage('无法访问本地书源存储'));
      return;
    }
    let source: BookSource | undefined = undefined;
    const all: BookSource[] = appContainer().bookSource.getAll();
    for (const item of all) {
      if (item.bookSourceUrl === sourceUrl) {
        source = item;
        break;
      }
    }
    if (source === undefined) {
      return;
    }
    const value: string = await CacheManager.getVariable(context, sourceUrl);
    // 上游 `getDisplayVariableComment("源变量可在js中通过source.getVariable()获取")`：
    // 有 `variableComment` 时前置一行，没有就直接用这句默认说明。
    const fallback: string = '源变量可在js中通过source.getVariable()获取';
    const comment: string = source.variableComment === undefined || source.variableComment === null
      || source.variableComment.length === 0 ? fallback : source.variableComment + '\n' + fallback;
    const editor = variableEditorUiState(Strings.get('set_source_variable'), sourceUrl, value, comment);
    this.mutate((state: BookSourceEditUiStateModel): void => {
      state.activeSheet = bookSourceEditSheetVariable(editor);
    });
  }

  /** 上游 `updateVariable(value)`（`:258-266`）：只改面板里的编辑值。 */
  private updateVariable(value: string): void {
    this.mutate((state: BookSourceEditUiStateModel): void => {
      const sheet: BookSourceEditSheet | undefined = state.activeSheet;
      if (sheet === undefined || sheet.editor === undefined) {
        return;
      }
      const editor = sheet.editor;
      state.activeSheet = bookSourceEditSheetVariable(
        variableEditorUiState(editor.title, editor.key, value, editor.comment));
    });
  }

  /** 上游 `saveVariable()`（`:268-273`）：写 `CacheManager.putVariable` 后关面板。 */
  private async saveVariable(): Promise<void> {
    const context: Context | undefined = this.context;
    const sheet: BookSourceEditSheet | undefined = this.state.activeSheet;
    if (context === undefined || sheet === undefined || sheet.editor === undefined) {
      return;
    }
    const editor = sheet.editor;
    try {
      await CacheManager.putVariable(context, editor.key, editor.value);
    } catch (error) {
      this.emit(bookSourceEditEffectShowMessage(
        error instanceof Error ? error.message : String(error)));
      return;
    }
    this.mutate((state: BookSourceEditUiStateModel): void => {
      state.activeSheet = undefined;
    });
  }

  /** 上游 `clearCookie()`（`:275-280`）：清该源 Cookie 后提示「成功」。 */
  private async clearCookie(): Promise<void> {
    const source: BookSource = this.currentSource(this.state);
    try {
      CookieStore.forSource(source.bookSourceUrl).removeCookie('');
    } catch (error) {
      this.emit(bookSourceEditEffectShowMessage(
        error instanceof Error ? error.message : String(error)));
      return;
    }
    this.emit(bookSourceEditEffectShowMessage(Strings.get('success')));
  }

  /** 上游 `showHelp()`（`:282-292`）：读随包 md 帮助后开 Markdown 面板。 */
  private async showHelp(): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(bookSourceEditEffectShowMessage('无法读取随应用提供的书源帮助'));
      return;
    }
    try {
      const data: Uint8Array = context.resourceManager.getRawFileContentSync('web/help/md/ruleHelp.md');
      const text: string = util.TextDecoder.create('utf-8').decodeToString(data);
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.activeSheet = bookSourceEditSheetHelp(text);
      });
    } catch (_) {
      this.emit(bookSourceEditEffectShowMessage('书源帮助读取失败'));
    }
  }

  /** 上游 `importText(text)`（`:294-306`）：解析成功替换草稿并置 dirty，失败提示原因。 */
  private async importText(text: string): Promise<void> {
    try {
      const source: BookSource = await this.parseSource(text);
      this.applySource(source, false);
      this.mutate((state: BookSourceEditUiStateModel): void => {
        state.dirty = true;
      });
    } catch (error) {
      this.emit(bookSourceEditEffectShowMessage(
        error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 上游 `parseSource(text)`（`:308-323`）四分支：
   * ① 绝对 URL → 下载后递归；② JSON 数组；③ JSON 对象；④ 其余「格式不对」。
   * ②③ 里含旧版字段（`ruleSearchUrl` / `ruleFindUrl`）走旧版解析器，否则按书源解析取第一条。
   */
  private async parseSource(text: string): Promise<BookSource> {
    if (ImportTextSource.isAbsUrl(text)) {
      const downloaded: string = await ImportTextSource.fetchText(text);
      return this.parseSource(downloaded);
    }
    const isArray: boolean = ImportTextSource.isJsonArray(text);
    const isObject: boolean = ImportTextSource.isJsonObject(text);
    if (!isArray && !isObject) {
      throw new Error(WRONG_FORMAT);
    }
    if (text.indexOf('ruleSearchUrl') >= 0 || text.indexOf('ruleFindUrl') >= 0) {
      const old = OldDataImporter.parseOldSources(text);
      if (old.sources.length === 0) {
        throw new Error(WRONG_FORMAT);
      }
      return old.sources[0];
    }
    const parsed = BookSourceImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error(WRONG_FORMAT);
    }
    return parsed.rules[0];
  }

  /** 串行执行异步动作；异常兜底成提示，避免 Promise 链断掉后再也不动。 */
  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Error): void => {
      this.emit(bookSourceEditEffectShowMessage(error.message));
    });
  }

  private mutate(change: (state: BookSourceEditUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: BookSourceEditUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): BookSourceEditUiState {
    return this.state.clone();
  }

  private emit(effect: BookSourceEditEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 导出字段表标题映射，供页面渲染 tab 名（与 `bookSourceEditTabTitle` 一致）。 */
export function bookSourceEditTabTitles(): string[] {
  const titles: string[] = [];
  for (const tab of BOOK_SOURCE_EDIT_TABS) {
    titles.push(bookSourceEditTabTitle(tab));
  }
  return titles;
}
