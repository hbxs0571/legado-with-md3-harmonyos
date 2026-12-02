// 书源校验标记（第六表 / 上游 `BookSourceCheckMarking.kt` 移植）。
//
// 上游把校验结果写回书源实体本身（bookSourceGroup / bookSourceComment / respondTime 三列），
// 本地此前把整条书源存成一列 sourceJson，所以这里持有一个 `raw` 解析副本。
// 批1 结构对齐后 `book_sources` 就是上游 33 列，标记直接落在实体字段上，不再经 JSON 中转。
//
// 批处理口径不变：`applyTo` 只改它负责的四样东西，其余 29 列原样带过去
// （ArkTS 禁对象展开，逐字段复制必须写全，漏一个会在写回时被写成列默认值）。
import { BookSource } from '../model/BookSource';

/** 上游 AppPattern.kt:39 `val splitGroupRegex = Regex("[,;，；]")`（含全角逗号/分号）。 */
const GROUP_SEPARATOR: RegExp = new RegExp('[,;，；]');

/** 上游 BookSource.kt:79 `var respondTime: Long = 180000L`。 */
export const DEFAULT_RESPOND_TIME: number = 180000;

export class BookSourceCheckMarking {
  readonly bookSourceUrl: string;
  /** 当前分组串（上游 bookSourceGroup，逗号分隔）。 */
  private group: string = '';
  /** 当前错误注释（上游 bookSourceComment）。 */
  private comment: string = '';
  /** 当前响应时间（上游 respondTime）。 */
  private respondTime: number = DEFAULT_RESPOND_TIME;
  /** 规则里自带的校验关键词（上游 ruleSearch.checkKeyWord）；没有就是空串。 */
  private checkKeyword: string = '';

  constructor(local: BookSource) {
    this.bookSourceUrl = local.bookSourceUrl;
    // 表列就是真值（批1 之后不再有「表列 vs sourceJson 谁优先」的问题）。
    const column: string = local.bookSourceGroup === undefined || local.bookSourceGroup === null
      ? '' : local.bookSourceGroup;
    this.group = column;
    this.comment = local.bookSourceComment ?? '';
    this.respondTime = local.respondTime;
    this.checkKeyword = BookSourceCheckMarking.ruleKeyword(local.ruleSearch);
  }

  /** 当前分组串（调试与断言用）。 */
  currentGroup(): string {
    return this.group;
  }

  /** 当前错误注释（调试与断言用）。 */
  currentComment(): string {
    return this.comment;
  }

  /** 上游 :186-193 addGroup：并进现有分组；原本为空时直接取传入串（不切分、不去重）。 */
  addGroup(groups: string): void {
    if (this.group.length > 0) {
      const merged: string[] = BookSourceCheckMarking.splitNotBlank(this.group);
      for (const item of BookSourceCheckMarking.splitNotBlank(groups)) {
        if (merged.indexOf(item) < 0) {
          merged.push(item);
        }
      }
      this.group = merged.join(',');
    }
    if (this.group.length === 0) {
      this.group = groups;
    }
  }

  /** 上游 :195-201 removeGroup：从现有分组里摘掉给定项；原本为空时什么都不做。 */
  removeGroup(groups: string): void {
    if (this.group.length === 0) {
      return;
    }
    const drop: string[] = BookSourceCheckMarking.splitNotBlank(groups);
    const kept: string[] = [];
    for (const item of BookSourceCheckMarking.splitNotBlank(this.group)) {
      if (drop.indexOf(item) < 0) {
        kept.push(item);
      }
    }
    this.group = kept.join(',');
  }

  /** 上游 :203-208 hasGroup。 */
  hasGroup(group: string): boolean {
    return BookSourceCheckMarking.splitNotBlank(this.group).indexOf(group) >= 0;
  }

  /** 上游 :210-212 removeInvalidGroups：清掉上一轮留下的失效分组。 */
  removeInvalidGroups(): void {
    this.removeGroup(this.getInvalidGroupNames());
  }

  /** 上游 :240-244 getInvalidGroupNames：名字里带「失效」或正好是「校验超时」的项。 */
  getInvalidGroupNames(): string {
    const invalid: string[] = [];
    for (const item of BookSourceCheckMarking.splitNotBlank(this.group)) {
      if (item.indexOf('失效') >= 0 || item === '校验超时') {
        invalid.push(item);
      }
    }
    return invalid.join(', ');
  }

  /** 上游 :214-220 removeErrorComment：按空行分段，丢掉以 `// Error: ` 开头的段。 */
  removeErrorComment(): void {
    if (this.comment.length === 0) {
      return;
    }
    const kept: string[] = [];
    for (const block of this.comment.split('\n\n')) {
      if (!block.startsWith('// Error: ')) {
        kept.push(block);
      }
    }
    this.comment = kept.join('\n');
  }

  /** 上游 :222-226 addErrorComment：新错误注释插到最前，用空行与旧注释隔开。 */
  addErrorComment(message: string): void {
    const head: string = '// Error: ' + message;
    this.comment = this.comment.length === 0 ? head : head + '\n\n' + this.comment;
  }

  /** 上游 :79 + BookSourceCheckRepository.kt:120-121 / :131 的 respondTime 改写。 */
  setRespondTime(milliseconds: number): void {
    this.respondTime = milliseconds < 0 ? 0 : milliseconds;
  }

  /**
   * 上游 :228-238 getCheckKeyword：规则里自带 checkKeyWord 且不含 http / :: / ++ / -- 时优先用它。
   * 带这些标记说明那条 checkKeyWord 其实是 URL 或表达式，直接拿去搜会错。
   */
  getCheckKeyword(defaultWord: string): string {
    const word: string = this.checkKeyword;
    if (word.trim().length === 0) {
      return defaultWord;
    }
    if (word.indexOf('http') >= 0 || word.indexOf('::') >= 0 || word.indexOf('++') >= 0 || word.indexOf('--') >= 0) {
      return defaultWord;
    }
    return word;
  }

  /**
   * 把内存里的标记落回一条书源：只改 bookSourceGroup / bookSourceComment / respondTime 三列，
   * 其余 30 列原样带过去。
   */
  applyTo(local: BookSource): BookSource {
    return {
      bookSourceUrl: local.bookSourceUrl,
      bookSourceName: local.bookSourceName,
      // 分组清空时写 undefined（落库成 NULL），与上游 bookSourceGroup 为 null 等价。
      bookSourceGroup: this.group.length > 0 ? this.group : undefined,
      bookSourceType: local.bookSourceType,
      bookUrlPattern: local.bookUrlPattern,
      customOrder: local.customOrder,
      enabled: local.enabled,
      enabledExplore: local.enabledExplore,
      jsLib: local.jsLib,
      enabledCookieJar: local.enabledCookieJar,
      concurrentRate: local.concurrentRate,
      header: local.header,
      loginUrl: local.loginUrl,
      loginUi: local.loginUi,
      loginCheckJs: local.loginCheckJs,
      coverDecodeJs: local.coverDecodeJs,
      bookSourceComment: this.comment.length > 0 ? this.comment : undefined,
      variableComment: local.variableComment,
      lastUpdateTime: local.lastUpdateTime,
      respondTime: this.respondTime,
      weight: local.weight,
      exploreUrl: local.exploreUrl,
      exploreScreen: local.exploreScreen,
      ruleExplore: local.ruleExplore,
      searchUrl: local.searchUrl,
      ruleSearch: local.ruleSearch,
      ruleBookInfo: local.ruleBookInfo,
      ruleToc: local.ruleToc,
      ruleContent: local.ruleContent,
      ruleReview: local.ruleReview,
      eventListener: local.eventListener,
      customButton: local.customButton,
      homepageModules: local.homepageModules
    };
  }

  /** 上游 StringExtensions.kt:93-95 `splitNotBlank(regex)`：切分 → 去空白 → 丢空项。 */
  private static splitNotBlank(value: string): string[] {
    const out: string[] = [];
    for (const piece of value.split(GROUP_SEPARATOR)) {
      const trimmed: string = piece.trim();
      if (trimmed.length > 0) {
        out.push(trimmed);
      }
    }
    return out;
  }

  /** 从 ruleSearch 列（JSON 文本）里取 checkKeyWord；坏 JSON 当没填。 */
  private static ruleKeyword(ruleSearch: string | null | undefined): string {
    if (ruleSearch === undefined || ruleSearch === null || ruleSearch.length === 0 || ruleSearch === 'null') {
      return '';
    }
    try {
      const parsed: Object = JSON.parse(ruleSearch);
      if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
        return '';
      }
      const value: Object | undefined = (parsed as Record<string, Object>)['checkKeyWord'];
      return typeof value === 'string' ? value : '';
    } catch (_) {
      return '';
    }
  }
}
