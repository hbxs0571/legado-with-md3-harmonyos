import { Book, BookChapter, BookSource } from '../../model/data/Book';
import { RuleValue } from './RuleValue';
import { BookSourceDebugContext } from '../book/BookSourceDebugModels';

export class RuleExecutionPriority {
  static readonly BACKGROUND: number = 0;
  static readonly PRELOAD: number = 1;
  static readonly VISIBLE: number = 2;
  static readonly INTERACTIVE: number = 3;
}

export class RuleFieldRequest {
  name: string = '';
  rule: string = '';
  resolveUrl: boolean = false;
  listResult: boolean = false;
  joinMatches: boolean = false;

  constructor(name: string = '', rule: string = '', resolveUrl: boolean = false,
    listResult: boolean = false, joinMatches: boolean = false) {
    this.name = name;
    this.rule = rule;
    this.resolveUrl = resolveUrl;
    this.listResult = listResult;
    this.joinMatches = joinMatches;
  }
}

export class RuleBatchExecutionRequest {
  source: BookSource = new BookSource();
  book: Book | null = null;
  chapter: BookChapter | null = null;
  /**
   * 逐 item 的章节对象，下标与 contents 对齐。上游 `BookChapterList.kt:232-271` 在同一个
   * AnalyzeRule 实例上逐条 `setChapter(bookChapter)`，章级 java.put 落在各自章节上；
   * 目录批要一次跑完整个目录，就必须按 item 切换章节，不能一条一条往返。
   * 为空时所有 item 共用 `chapter`。
   */
  chapters: BookChapter[] = [];
  stage: string = '';
  ownerId: string = '';
  /** Preferred typed input. contents remains available for legacy call sites and display fallbacks. */
  typedContents: RuleValue[] = [];
  contents: string[] = [];
  baseUrl: string = '';
  /**
   * 上游 `AnalyzeRule.setRedirectUrl(...)` 的批量形态：`isUrl` 字段按最终跳转地址绝对化
   * （AnalyzeRule.kt:366-371）。空串表示未设置，此时与上游 `redirectUrl = null` 等价。
   */
  redirectUrl: string = '';
  /**
   * 上游 `AnalyzeRule.evalJS` 绑定里的 `rssArticle`（AnalyzeRule.kt:843）。RSS 规则脚本可以直接
   * 读当前文章字段，例如「洛娅橙的订阅」的 ruleContent 用 `rssArticle.title` 分支。JSON 串，
   * 空串表示不是 RSS 场景。
   */
  rssArticle: string = '';
  fields: RuleFieldRequest[] = [];
  contextValues: Record<string, string> = {};
  priority: number = RuleExecutionPriority.VISIBLE;
  timeoutMs: number = 15000;
  uiSliceMs: number = 6;
  itemChunkSize: number = 16;
  readerActionMode: boolean = false;
  debugContext: BookSourceDebugContext | null = null;

  /** 取第 index 个 item 对应的章节：有逐条 chapters 用逐条，否则退回共用 chapter。 */
  chapterOf(index: number): BookChapter | null {
    if (index >= 0 && index < this.chapters.length) return this.chapters[index];
    return this.chapter;
  }
}

export class RuleBatchExecutionResult {
  values: Record<string, string>[] = [];
  contextValues: string[] = [];
  errors: string[] = [];
  elapsedMs: number = 0;
  yieldedCount: number = 0;
  cancelled: boolean = false;
}
