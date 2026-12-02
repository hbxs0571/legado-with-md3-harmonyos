import { BookSource } from '../../model/BookSource';

/**
 * `BookSource` 与上游 Legado JSON 之间的转换。
 *
 * 上游 `book_sources` 是 33 列，六个 rule 字段由 `BookSource.Converters` 各自 `GSON.toJson` 存成 TEXT
 * （`BookSource.kt:284-334`）。备份导出时上游把整个实体交给 GSON 序列化，所以导出文件里
 * `ruleSearch` 这类键的值是**对象**而不是字符串。
 *
 * 因此本文件承担两件事：
 * ① `parse`：把备份/导入文件里的一条书源 JSON 拆成实体的 33 个字段（rule 字段转成 JSON 文本存列）；
 * ② `stringify`：把实体还原成上游形状的 JSON（rule 字段文本解析回对象再嵌入），供导出与备份写盘。
 *
 * 三处照抄上游的细节，不要「修正」：
 * ① GSON 默认不序列化 null，所以 `stringify` 只输出有值的键——不要补 null 占位。
 * ② `ruleReview` 的转换器是空实现（恒写字符串 `"null"`、读恒 null），解析时按 null 处理。
 * ③ GSON 用 2 空格缩进（`GsonExtensions.kt:40` `setPrettyPrinting()`），`stringify` 同样用 2 空格。
 */

/** 上游 JSON 的形状：33 个键全部可选，取值类型按上游字段类型。 */
interface BookSourceJson {
  bookSourceUrl?: string;
  bookSourceName?: string;
  bookSourceGroup?: string;
  bookSourceType?: number;
  bookUrlPattern?: string;
  customOrder?: number;
  enabled?: boolean;
  enabledExplore?: boolean;
  jsLib?: string;
  enabledCookieJar?: boolean;
  concurrentRate?: string;
  header?: string;
  loginUrl?: string;
  loginUi?: string;
  loginCheckJs?: string;
  coverDecodeJs?: string;
  bookSourceComment?: string;
  variableComment?: string;
  lastUpdateTime?: number;
  respondTime?: number;
  weight?: number;
  exploreUrl?: string;
  exploreScreen?: string;
  ruleExplore?: object;
  searchUrl?: string;
  ruleSearch?: object;
  ruleBookInfo?: object;
  ruleToc?: object;
  ruleContent?: object;
  ruleReview?: object;
  eventListener?: boolean;
  customButton?: boolean;
  homepageModules?: string;
}

export class BookSourceCodec {
  /**
   * 把一条书源 JSON 拆成实体字段。
   *
   * 解析失败不抛异常：返回 null，由调用方计入 skipped。上游 `fromJsonObject` 同样是
   * `runCatching` 包住、失败返回 Result.failure。
   */
  static parse(json: string): BookSource | null {
    let raw: BookSourceJson;
    try {
      raw = JSON.parse(json) as BookSourceJson;
    } catch (_) {
      return null;
    }
    if (raw === null || typeof raw !== 'object') {
      return null;
    }
    const url = BookSourceCodec.text(raw.bookSourceUrl);
    if (url.length === 0) {
      return null;
    }
    return {
      bookSourceUrl: url,
      bookSourceName: BookSourceCodec.text(raw.bookSourceName),
      bookSourceGroup: BookSourceCodec.optionalText(raw.bookSourceGroup),
      bookSourceType: BookSourceCodec.num(raw.bookSourceType, 0),
      bookUrlPattern: BookSourceCodec.optionalText(raw.bookUrlPattern),
      customOrder: BookSourceCodec.num(raw.customOrder, 0),
      enabled: BookSourceCodec.bool(raw.enabled, true),
      enabledExplore: BookSourceCodec.bool(raw.enabledExplore, true),
      jsLib: BookSourceCodec.optionalText(raw.jsLib),
      enabledCookieJar: BookSourceCodec.optionalBool(raw.enabledCookieJar, true),
      concurrentRate: BookSourceCodec.optionalText(raw.concurrentRate),
      header: BookSourceCodec.optionalText(raw.header),
      loginUrl: BookSourceCodec.optionalText(raw.loginUrl),
      loginUi: BookSourceCodec.optionalText(raw.loginUi),
      loginCheckJs: BookSourceCodec.optionalText(raw.loginCheckJs),
      coverDecodeJs: BookSourceCodec.optionalText(raw.coverDecodeJs),
      bookSourceComment: BookSourceCodec.optionalText(raw.bookSourceComment),
      variableComment: BookSourceCodec.optionalText(raw.variableComment),
      lastUpdateTime: BookSourceCodec.num(raw.lastUpdateTime, 0),
      respondTime: BookSourceCodec.num(raw.respondTime, 180000),
      weight: BookSourceCodec.num(raw.weight, 0),
      exploreUrl: BookSourceCodec.optionalText(raw.exploreUrl),
      exploreScreen: BookSourceCodec.optionalText(raw.exploreScreen),
      ruleExplore: BookSourceCodec.ruleText(raw.ruleExplore),
      searchUrl: BookSourceCodec.optionalText(raw.searchUrl),
      ruleSearch: BookSourceCodec.ruleText(raw.ruleSearch),
      ruleBookInfo: BookSourceCodec.ruleText(raw.ruleBookInfo),
      ruleToc: BookSourceCodec.ruleText(raw.ruleToc),
      ruleContent: BookSourceCodec.ruleText(raw.ruleContent),
      // 上游 ruleReview 的转换器恒写 "null"，这里按 null 处理（不存列）。
      ruleReview: BookSourceCodec.ruleText(raw.ruleReview),
      eventListener: BookSourceCodec.bool(raw.eventListener, false),
      customButton: BookSourceCodec.bool(raw.customButton, false),
      homepageModules: BookSourceCodec.optionalText(raw.homepageModules)
    };
  }

  /**
   * 把实体还原成上游形状的 JSON。
   *
   * 键序照上游 `BookSource.kt` 的字段声明顺序（也是 Room 的列序），
   * 无值的键直接不输出——与 GSON 默认（不序列化 null）一致。
   */
  static stringify(source: BookSource): string {
    const out: BookSourceJson = {};
    out.bookSourceUrl = source.bookSourceUrl;
    out.bookSourceName = source.bookSourceName;
    if (source.bookSourceGroup !== undefined && source.bookSourceGroup !== null) {
      out.bookSourceGroup = source.bookSourceGroup;
    }
    out.bookSourceType = source.bookSourceType;
    if (source.bookUrlPattern !== undefined && source.bookUrlPattern !== null) {
      out.bookUrlPattern = source.bookUrlPattern;
    }
    out.customOrder = source.customOrder;
    out.enabled = source.enabled;
    out.enabledExplore = source.enabledExplore;
    if (source.jsLib !== undefined && source.jsLib !== null) { out.jsLib = source.jsLib; }
    if (source.enabledCookieJar !== undefined && source.enabledCookieJar !== null) {
      out.enabledCookieJar = source.enabledCookieJar;
    }
    if (source.concurrentRate !== undefined && source.concurrentRate !== null) {
      out.concurrentRate = source.concurrentRate;
    }
    if (source.header !== undefined && source.header !== null) { out.header = source.header; }
    if (source.loginUrl !== undefined && source.loginUrl !== null) { out.loginUrl = source.loginUrl; }
    if (source.loginUi !== undefined && source.loginUi !== null) { out.loginUi = source.loginUi; }
    if (source.loginCheckJs !== undefined && source.loginCheckJs !== null) {
      out.loginCheckJs = source.loginCheckJs;
    }
    if (source.coverDecodeJs !== undefined && source.coverDecodeJs !== null) {
      out.coverDecodeJs = source.coverDecodeJs;
    }
    if (source.bookSourceComment !== undefined && source.bookSourceComment !== null) {
      out.bookSourceComment = source.bookSourceComment;
    }
    if (source.variableComment !== undefined && source.variableComment !== null) {
      out.variableComment = source.variableComment;
    }
    out.lastUpdateTime = source.lastUpdateTime;
    out.respondTime = source.respondTime;
    out.weight = source.weight;
    if (source.exploreUrl !== undefined && source.exploreUrl !== null) {
      out.exploreUrl = source.exploreUrl;
    }
    if (source.exploreScreen !== undefined && source.exploreScreen !== null) {
      out.exploreScreen = source.exploreScreen;
    }
    const ruleExplore = BookSourceCodec.ruleObject(source.ruleExplore);
    if (ruleExplore !== null) { out.ruleExplore = ruleExplore; }
    if (source.searchUrl !== undefined && source.searchUrl !== null) { out.searchUrl = source.searchUrl; }
    const ruleSearch = BookSourceCodec.ruleObject(source.ruleSearch);
    if (ruleSearch !== null) { out.ruleSearch = ruleSearch; }
    const ruleBookInfo = BookSourceCodec.ruleObject(source.ruleBookInfo);
    if (ruleBookInfo !== null) { out.ruleBookInfo = ruleBookInfo; }
    const ruleToc = BookSourceCodec.ruleObject(source.ruleToc);
    if (ruleToc !== null) { out.ruleToc = ruleToc; }
    const ruleContent = BookSourceCodec.ruleObject(source.ruleContent);
    if (ruleContent !== null) { out.ruleContent = ruleContent; }
    out.eventListener = source.eventListener;
    out.customButton = source.customButton;
    if (source.homepageModules !== undefined && source.homepageModules !== null) {
      out.homepageModules = source.homepageModules;
    }
    return JSON.stringify(out, null, 2);
  }

  /**
   * 取某个标量字段的 JSON 文本表示（供「只改一个字段」的场景复用）。
   * 未命中的键返回 undefined。
   */
  static fieldText(source: BookSource, key: string): string | undefined {
    const json = BookSourceCodec.stringify(source);
    let raw: Record<string, Object>;
    try {
      raw = JSON.parse(json) as Record<string, Object>;
    } catch (_) {
      return undefined;
    }
    const value = raw[key];
    return typeof value === 'string' ? value : undefined;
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

  /** 上游 rule 字段落列：GSON.toJson 的等价物。对象转 JSON 文本，null 保持 undefined。 */
  private static ruleText(value: object | undefined): string | undefined {
    if (value === undefined || value === null) { return undefined; }
    try {
      return JSON.stringify(value);
    } catch (_) {
      return undefined;
    }
  }

  /** 列里的 JSON 文本还原成对象；空文本、非法 JSON、"null" 一律返回 null（不输出该键）。 */
  private static ruleObject(text: string | undefined | null): object | null {
    if (text === undefined || text === null) { return null; }
    const trimmed = text.trim();
    if (trimmed.length === 0 || trimmed === 'null') { return null; }
    try {
      const parsed: Object = JSON.parse(trimmed);
      if (parsed === null || typeof parsed !== 'object') { return null; }
      return parsed;
    } catch (_) {
      return null;
    }
  }
}
