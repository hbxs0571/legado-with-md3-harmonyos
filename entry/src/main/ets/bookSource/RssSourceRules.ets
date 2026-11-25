// RSS 订阅源规则模型：把 `rssSources.sourceJson` 的 45 个字段解析成强类型对象。
//
// 为什么不能复用 `LegadoSourceMapper`：那个文件映射的是**书源**（`bookSourceUrl` / `ruleSearch` …），
// 引擎 `BookSource`（`model/data/Book.ts:317`）也只有书源字段，RSS 的 45 个字段一个都没有。
// 而 `RssSource`（`entry/src/main/ets/model/RssSource.ets`）为了排序筛选只把 5 个标量独立成列，
// 规则本体全在 `sourceJson` 里。所以 RSS 侧必须自己解析。
//
// 字段清单与默认值逐条照抄上游 `data/entities/RssSource.kt`（214 行）。
import { BookSource as EngineBookSource } from '@legado/sourceengine';

/** RSS 源的全部规则字段；可空字段统一用 undefined（ArkTS 无 Kotlin 的 `String?`）。 */
export interface RssSourceRules {
  sourceUrl: string;
  sourceName: string;
  sourceIcon?: string;
  sourceGroup?: string;
  sourceComment?: string;
  enabled: boolean;
  variableComment?: string;
  jsLib?: string;
  enabledCookieJar: boolean;
  concurrentRate?: string;
  header?: string;
  loginUrl?: string;
  loginUi?: string;
  loginCheckJs?: string;
  coverDecodeJs?: string;
  sortUrl?: string;
  singleUrl: boolean;
  articleStyle: number;
  ruleArticles?: string;
  ruleNextPage?: string;
  ruleTitle?: string;
  rulePubDate?: string;
  ruleDescription?: string;
  ruleImage?: string;
  ruleLink?: string;
  ruleContent?: string;
  contentWhitelist?: string;
  contentBlacklist?: string;
  shouldOverrideUrlLoading?: string;
  style?: string;
  enableJs: boolean;
  loadWithBaseUrl: boolean;
  injectJs?: string;
  preloadJs?: string;
  startHtml?: string;
  startStyle?: string;
  startJs?: string;
  showWebLog: boolean;
  lastUpdateTime: number;
  customOrder: number;
  type: number;
  preload: boolean;
  cacheFirst: boolean;
  searchUrl?: string;
  redirectPolicy: string;
}

/** 上游 RssSource 的默认值；解析时逐字段回退到这里。 */
export function emptyRssSourceRules(): RssSourceRules {
  const rules: RssSourceRules = {
    sourceUrl: '',
    sourceName: '',
    enabled: true,
    enabledCookieJar: true,
    singleUrl: false,
    articleStyle: 0,
    enableJs: true,
    loadWithBaseUrl: true,
    showWebLog: false,
    lastUpdateTime: 0,
    customOrder: 0,
    type: 0,
    preload: false,
    cacheFirst: false,
    redirectPolicy: 'ASK_CROSS_ORIGIN'
  };
  return rules;
}

export class RssSourceRulesParser {
  /** 解析整条 sourceJson；坏 JSON 返回空规则（不抛，避免一条脏源拖垮整批）。 */
  static parse(sourceJson: string): RssSourceRules {
    const rules = emptyRssSourceRules();
    let raw: Record<string, Object> = {};
    if (sourceJson.length > 0) {
      try {
        const parsed: Object = JSON.parse(sourceJson);
        if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
          raw = parsed as Record<string, Object>;
        }
      } catch (_) {
        return rules;
      }
    }
    rules.sourceUrl = RssSourceRulesParser.str(raw, 'sourceUrl');
    rules.sourceName = RssSourceRulesParser.str(raw, 'sourceName');
    rules.sourceIcon = RssSourceRulesParser.optStr(raw, 'sourceIcon');
    rules.sourceGroup = RssSourceRulesParser.optStr(raw, 'sourceGroup');
    rules.sourceComment = RssSourceRulesParser.optStr(raw, 'sourceComment');
    rules.enabled = RssSourceRulesParser.bool(raw, 'enabled', true);
    rules.variableComment = RssSourceRulesParser.optStr(raw, 'variableComment');
    rules.jsLib = RssSourceRulesParser.optStr(raw, 'jsLib');
    rules.enabledCookieJar = RssSourceRulesParser.bool(raw, 'enabledCookieJar', true);
    rules.concurrentRate = RssSourceRulesParser.optStr(raw, 'concurrentRate');
    rules.header = RssSourceRulesParser.optStr(raw, 'header');
    rules.loginUrl = RssSourceRulesParser.optStr(raw, 'loginUrl');
    rules.loginUi = RssSourceRulesParser.optStr(raw, 'loginUi');
    rules.loginCheckJs = RssSourceRulesParser.optStr(raw, 'loginCheckJs');
    rules.coverDecodeJs = RssSourceRulesParser.optStr(raw, 'coverDecodeJs');
    rules.sortUrl = RssSourceRulesParser.optStr(raw, 'sortUrl');
    rules.singleUrl = RssSourceRulesParser.bool(raw, 'singleUrl', false);
    rules.articleStyle = RssSourceRulesParser.num(raw, 'articleStyle', 0);
    rules.ruleArticles = RssSourceRulesParser.optStr(raw, 'ruleArticles');
    rules.ruleNextPage = RssSourceRulesParser.optStr(raw, 'ruleNextPage');
    rules.ruleTitle = RssSourceRulesParser.optStr(raw, 'ruleTitle');
    rules.rulePubDate = RssSourceRulesParser.optStr(raw, 'rulePubDate');
    rules.ruleDescription = RssSourceRulesParser.optStr(raw, 'ruleDescription');
    rules.ruleImage = RssSourceRulesParser.optStr(raw, 'ruleImage');
    rules.ruleLink = RssSourceRulesParser.optStr(raw, 'ruleLink');
    rules.ruleContent = RssSourceRulesParser.optStr(raw, 'ruleContent');
    rules.contentWhitelist = RssSourceRulesParser.optStr(raw, 'contentWhitelist');
    rules.contentBlacklist = RssSourceRulesParser.optStr(raw, 'contentBlacklist');
    rules.shouldOverrideUrlLoading = RssSourceRulesParser.optStr(raw, 'shouldOverrideUrlLoading');
    rules.style = RssSourceRulesParser.optStr(raw, 'style');
    rules.enableJs = RssSourceRulesParser.bool(raw, 'enableJs', true);
    rules.loadWithBaseUrl = RssSourceRulesParser.bool(raw, 'loadWithBaseUrl', true);
    rules.injectJs = RssSourceRulesParser.optStr(raw, 'injectJs');
    rules.preloadJs = RssSourceRulesParser.optStr(raw, 'preloadJs');
    rules.startHtml = RssSourceRulesParser.optStr(raw, 'startHtml');
    rules.startStyle = RssSourceRulesParser.optStr(raw, 'startStyle');
    rules.startJs = RssSourceRulesParser.optStr(raw, 'startJs');
    rules.showWebLog = RssSourceRulesParser.bool(raw, 'showWebLog', false);
    rules.lastUpdateTime = RssSourceRulesParser.num(raw, 'lastUpdateTime', 0);
    rules.customOrder = RssSourceRulesParser.num(raw, 'customOrder', 0);
    rules.type = RssSourceRulesParser.num(raw, 'type', 0);
    rules.preload = RssSourceRulesParser.bool(raw, 'preload', false);
    rules.cacheFirst = RssSourceRulesParser.bool(raw, 'cacheFirst', false);
    rules.searchUrl = RssSourceRulesParser.optStr(raw, 'searchUrl');
    rules.redirectPolicy = RssSourceRulesParser.strOrDefault(raw, 'redirectPolicy', 'ASK_CROSS_ORIGIN');
    return rules;
  }

  /**
   * 把 RSS 规则投影成引擎 `BookSource` 外壳，只为让 `AnalyzeUrl` / `AnalyzeRule` 拿到
   * 请求头、cookie 会话、jsLib 与登录检查脚本。规则字段本身仍由本文件的 RssSourceRules 承担。
   *
   * 键名对应关系（RSS → 书源）：sourceUrl → bookSourceUrl、sourceName → bookSourceName；
   * header / jsLib / loginUrl / loginUi / loginCheckJs / enabledCookieJar / concurrentRate / variable
   * 两侧同名，直接搬。
   */
  static toEngineSource(rules: RssSourceRules, variable: string): EngineBookSource {
    const src = new EngineBookSource();
    src.bookSourceUrl = rules.sourceUrl;
    src.bookSourceName = rules.sourceName;
    src.bookSourceGroup = rules.sourceGroup ?? '';
    src.bookSourceComment = rules.sourceComment ?? '';
    src.header = rules.header ?? '';
    src.jsLib = rules.jsLib ?? '';
    src.loginUrl = rules.loginUrl ?? '';
    src.loginUi = rules.loginUi ?? '';
    src.loginCheckJs = rules.loginCheckJs ?? '';
    src.enabledCookieJar = rules.enabledCookieJar;
    src.concurrentRate = rules.concurrentRate ?? '';
    src.enabled = rules.enabled;
    src.customOrder = rules.customOrder;
    src.lastUpdateTime = rules.lastUpdateTime;
    src.variable = variable;
    // sourceFormat 留空：RSS 源不走原生书源路径（与 LegadoSourceMapper 同口径）。
    return src;
  }

  private static str(raw: Record<string, Object>, key: string): string {
    const value = raw[key];
    return typeof value === 'string' ? value : '';
  }

  private static strOrDefault(raw: Record<string, Object>, key: string, def: string): string {
    const value = raw[key];
    return typeof value === 'string' && value.length > 0 ? value : def;
  }

  /** 可空串：空串也当 undefined，对齐上游 `String?` 的「没填」语义。 */
  private static optStr(raw: Record<string, Object>, key: string): string | undefined {
    const value = raw[key];
    if (typeof value !== 'string' || value.length === 0) {
      return undefined;
    }
    return value;
  }

  private static num(raw: Record<string, Object>, key: string, def: number): number {
    const value = raw[key];
    return typeof value === 'number' && Number.isFinite(value) ? value : def;
  }

  private static bool(raw: Record<string, Object>, key: string, def: boolean): boolean {
    const value = raw[key];
    return typeof value === 'boolean' ? value : def;
  }
}
