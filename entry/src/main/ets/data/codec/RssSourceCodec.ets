import { RssSource } from '../../model/RssSource';

/**
 * `RssSource` 与上游 Legado JSON 之间的转换。
 *
 * 上游 `rssSources` 是 45 列，全部是标量或 `String?`（RSS 规则字段本身就是字符串，没有 TypeConverter）。
 * 备份导出时上游把整个实体交给 GSON 序列化，键序即字段声明序，null 值不输出。
 *
 * 因此本文件只做两件事：`parse` 把一条订阅源 JSON 拆成 45 个字段，`stringify` 把实体还原成上游形状。
 * 默认值全部照抄上游 `RssSource.kt`，不要按「更合理」改写。
 */
interface RssSourceJson {
  sourceUrl?: string;
  sourceName?: string;
  sourceIcon?: string;
  sourceGroup?: string;
  sourceComment?: string;
  enabled?: boolean;
  variableComment?: string;
  jsLib?: string;
  enabledCookieJar?: boolean;
  concurrentRate?: string;
  header?: string;
  loginUrl?: string;
  loginUi?: string;
  loginCheckJs?: string;
  coverDecodeJs?: string;
  sortUrl?: string;
  singleUrl?: boolean;
  articleStyle?: number;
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
  enableJs?: boolean;
  loadWithBaseUrl?: boolean;
  injectJs?: string;
  preloadJs?: string;
  startHtml?: string;
  startStyle?: string;
  startJs?: string;
  showWebLog?: boolean;
  lastUpdateTime?: number;
  customOrder?: number;
  type?: number;
  preload?: boolean;
  cacheFirst?: boolean;
  searchUrl?: string;
  redirectPolicy?: string;
}

export class RssSourceCodec {
  /**
   * 把一条订阅源 JSON 拆成实体字段。
   *
   * 解析失败或 `sourceUrl` 为空返回 null，由调用方计入 skipped —— 与上游 `Restore.kt`
   * 用 `runCatching` 包住 `fileToListT` 的语义一致。
   */
  static parse(json: string): RssSource | null {
    let raw: RssSourceJson;
    try {
      raw = JSON.parse(json) as RssSourceJson;
    } catch (_) {
      return null;
    }
    if (raw === null || typeof raw !== 'object') {
      return null;
    }
    const url = RssSourceCodec.text(raw.sourceUrl);
    if (url.length === 0) {
      return null;
    }
    return {
      sourceUrl: url,
      sourceName: RssSourceCodec.text(raw.sourceName),
      sourceIcon: RssSourceCodec.text(raw.sourceIcon),
      sourceGroup: RssSourceCodec.optionalText(raw.sourceGroup),
      sourceComment: RssSourceCodec.optionalText(raw.sourceComment),
      enabled: RssSourceCodec.bool(raw.enabled, true),
      variableComment: RssSourceCodec.optionalText(raw.variableComment),
      jsLib: RssSourceCodec.optionalText(raw.jsLib),
      enabledCookieJar: RssSourceCodec.optionalBool(raw.enabledCookieJar, true),
      concurrentRate: RssSourceCodec.optionalText(raw.concurrentRate),
      header: RssSourceCodec.optionalText(raw.header),
      loginUrl: RssSourceCodec.optionalText(raw.loginUrl),
      loginUi: RssSourceCodec.optionalText(raw.loginUi),
      loginCheckJs: RssSourceCodec.optionalText(raw.loginCheckJs),
      coverDecodeJs: RssSourceCodec.optionalText(raw.coverDecodeJs),
      sortUrl: RssSourceCodec.optionalText(raw.sortUrl),
      singleUrl: RssSourceCodec.bool(raw.singleUrl, false),
      articleStyle: RssSourceCodec.num(raw.articleStyle, 0),
      ruleArticles: RssSourceCodec.optionalText(raw.ruleArticles),
      ruleNextPage: RssSourceCodec.optionalText(raw.ruleNextPage),
      ruleTitle: RssSourceCodec.optionalText(raw.ruleTitle),
      rulePubDate: RssSourceCodec.optionalText(raw.rulePubDate),
      ruleDescription: RssSourceCodec.optionalText(raw.ruleDescription),
      ruleImage: RssSourceCodec.optionalText(raw.ruleImage),
      ruleLink: RssSourceCodec.optionalText(raw.ruleLink),
      ruleContent: RssSourceCodec.optionalText(raw.ruleContent),
      contentWhitelist: RssSourceCodec.optionalText(raw.contentWhitelist),
      contentBlacklist: RssSourceCodec.optionalText(raw.contentBlacklist),
      shouldOverrideUrlLoading: RssSourceCodec.optionalText(raw.shouldOverrideUrlLoading),
      style: RssSourceCodec.optionalText(raw.style),
      enableJs: RssSourceCodec.bool(raw.enableJs, true),
      loadWithBaseUrl: RssSourceCodec.bool(raw.loadWithBaseUrl, true),
      injectJs: RssSourceCodec.optionalText(raw.injectJs),
      preloadJs: RssSourceCodec.optionalText(raw.preloadJs),
      startHtml: RssSourceCodec.optionalText(raw.startHtml),
      startStyle: RssSourceCodec.optionalText(raw.startStyle),
      startJs: RssSourceCodec.optionalText(raw.startJs),
      showWebLog: RssSourceCodec.bool(raw.showWebLog, false),
      lastUpdateTime: RssSourceCodec.num(raw.lastUpdateTime, 0),
      customOrder: RssSourceCodec.num(raw.customOrder, 0),
      type: RssSourceCodec.num(raw.type, 0),
      preload: RssSourceCodec.bool(raw.preload, false),
      cacheFirst: RssSourceCodec.bool(raw.cacheFirst, false),
      searchUrl: RssSourceCodec.optionalText(raw.searchUrl),
      redirectPolicy: RssSourceCodec.text(raw.redirectPolicy).length === 0
        ? 'ASK_CROSS_ORIGIN'
        : RssSourceCodec.text(raw.redirectPolicy)
    };
  }

  /**
   * 把实体还原成上游形状的 JSON。
   *
   * 键序照上游 `RssSource.kt` 的字段声明顺序（也是 Room 的列序）；
   * 无值的键不输出 —— GSON 默认不序列化 null，补 null 占位会让导出文件与上游不一致。
   * 缩进 2 空格，对齐 `GsonExtensions.kt:40` 的 `setPrettyPrinting()`。
   */
  static stringify(source: RssSource): string {
    const out: RssSourceJson = {};
    out.sourceUrl = source.sourceUrl;
    out.sourceName = source.sourceName;
    out.sourceIcon = source.sourceIcon;
    if (source.sourceGroup !== undefined && source.sourceGroup !== null) { out.sourceGroup = source.sourceGroup; }
    if (source.sourceComment !== undefined && source.sourceComment !== null) { out.sourceComment = source.sourceComment; }
    out.enabled = source.enabled;
    if (source.variableComment !== undefined && source.variableComment !== null) { out.variableComment = source.variableComment; }
    if (source.jsLib !== undefined && source.jsLib !== null) { out.jsLib = source.jsLib; }
    if (source.enabledCookieJar !== undefined && source.enabledCookieJar !== null) {
      out.enabledCookieJar = source.enabledCookieJar;
    }
    if (source.concurrentRate !== undefined && source.concurrentRate !== null) { out.concurrentRate = source.concurrentRate; }
    if (source.header !== undefined && source.header !== null) { out.header = source.header; }
    if (source.loginUrl !== undefined && source.loginUrl !== null) { out.loginUrl = source.loginUrl; }
    if (source.loginUi !== undefined && source.loginUi !== null) { out.loginUi = source.loginUi; }
    if (source.loginCheckJs !== undefined && source.loginCheckJs !== null) { out.loginCheckJs = source.loginCheckJs; }
    if (source.coverDecodeJs !== undefined && source.coverDecodeJs !== null) { out.coverDecodeJs = source.coverDecodeJs; }
    if (source.sortUrl !== undefined && source.sortUrl !== null) { out.sortUrl = source.sortUrl; }
    out.singleUrl = source.singleUrl;
    out.articleStyle = source.articleStyle;
    if (source.ruleArticles !== undefined && source.ruleArticles !== null) { out.ruleArticles = source.ruleArticles; }
    if (source.ruleNextPage !== undefined && source.ruleNextPage !== null) { out.ruleNextPage = source.ruleNextPage; }
    if (source.ruleTitle !== undefined && source.ruleTitle !== null) { out.ruleTitle = source.ruleTitle; }
    if (source.rulePubDate !== undefined && source.rulePubDate !== null) { out.rulePubDate = source.rulePubDate; }
    if (source.ruleDescription !== undefined && source.ruleDescription !== null) { out.ruleDescription = source.ruleDescription; }
    if (source.ruleImage !== undefined && source.ruleImage !== null) { out.ruleImage = source.ruleImage; }
    if (source.ruleLink !== undefined && source.ruleLink !== null) { out.ruleLink = source.ruleLink; }
    if (source.ruleContent !== undefined && source.ruleContent !== null) { out.ruleContent = source.ruleContent; }
    if (source.contentWhitelist !== undefined && source.contentWhitelist !== null) { out.contentWhitelist = source.contentWhitelist; }
    if (source.contentBlacklist !== undefined && source.contentBlacklist !== null) { out.contentBlacklist = source.contentBlacklist; }
    if (source.shouldOverrideUrlLoading !== undefined && source.shouldOverrideUrlLoading !== null) {
      out.shouldOverrideUrlLoading = source.shouldOverrideUrlLoading;
    }
    if (source.style !== undefined && source.style !== null) { out.style = source.style; }
    out.enableJs = source.enableJs;
    out.loadWithBaseUrl = source.loadWithBaseUrl;
    if (source.injectJs !== undefined && source.injectJs !== null) { out.injectJs = source.injectJs; }
    if (source.preloadJs !== undefined && source.preloadJs !== null) { out.preloadJs = source.preloadJs; }
    if (source.startHtml !== undefined && source.startHtml !== null) { out.startHtml = source.startHtml; }
    if (source.startStyle !== undefined && source.startStyle !== null) { out.startStyle = source.startStyle; }
    if (source.startJs !== undefined && source.startJs !== null) { out.startJs = source.startJs; }
    out.showWebLog = source.showWebLog;
    out.lastUpdateTime = source.lastUpdateTime;
    out.customOrder = source.customOrder;
    out.type = source.type;
    out.preload = source.preload;
    out.cacheFirst = source.cacheFirst;
    if (source.searchUrl !== undefined && source.searchUrl !== null) { out.searchUrl = source.searchUrl; }
    out.redirectPolicy = source.redirectPolicy;
    return JSON.stringify(out, null, 2);
  }

  private static text(value: string | undefined): string {
    return value === undefined || value === null ? '' : value;
  }

  private static optionalText(value: string | undefined): string | undefined {
    if (value === undefined || value === null) { return undefined; }
    return value;
  }

  private static num(value: number | undefined, fallback: number): number {
    return value === undefined || value === null || !Number.isFinite(value) ? fallback : value;
  }

  private static bool(value: boolean | undefined, fallback: boolean): boolean {
    return value === undefined || value === null ? fallback : value;
  }

  private static optionalBool(value: boolean | undefined, fallback: boolean): boolean {
    return value === undefined || value === null ? fallback : value;
  }
}
