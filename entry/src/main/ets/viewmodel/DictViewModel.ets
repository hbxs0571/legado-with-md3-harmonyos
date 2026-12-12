/**
 * 字典查词状态容器。
 *
 * 逐项对齐上游 `ui/dict/DictViewModel.kt`（169 行）+ `ui/dict/DictContract.kt`（43 行）：
 *   - `Load(word)`：先 trim；空词置 `BlankWord` 直接返回；否则读**启用中的**字典规则，
 *     没有规则置 `NoRules`，有规则把 `rules`/`pages` 铺成等长数组后从第 0 条开始查；
 *   - `SelectRule(index)`：越界返回；该页正在加载、已有内容、或已判定无结果时只切下标不重查；
 *   - `SearchRule`：置加载中并清空该页 → 跑 `DictRule.search` → 回来先确认「还是同一个词、
 *     还是同一条规则」再落结果（上游 `it.word != word || dictRules.getOrNull(index) !== rule`
 *     就丢弃）；结果空串置 `NoResult`，否则填 `htmlContent`；
 *   - `OpenSelectedRuleInWebView`：用当前规则的 `urlRule` 求值出网址交给外部打开；
 *     求值失败发 `ShowToast`（上游 `error.localizedMessage ?: "ERROR"`）。
 *
 * 三处本地适配，都在代码处注明：
 *   1. **取消语义**。上游用 `dictJob?.cancel()` + `CancellationException` 分支把旧页的
 *      `isLoading` 落回 false。本平台的 Promise 没有取消能力，改成**请求序号守卫**
 *      （`requestSeq`）：每次 load / searchRule 自增，回来的结果序号对不上就整包丢弃。
 *      效果等价——被丢弃的那次请求不会写状态，新请求会自己把该页置成加载中。
 *   2. **`{{...}}` 预求值**。上游 `AnalyzeUrl.kt:204-228 replaceKeyPageJs()` 会在解析 URL
 *      之前把 `{{...}}` 里的内嵌脚本求值成真实串（字典规则的 `{{key}}` 就是这么变成关键词的）。
 *      引擎的 `setUrlContext` 只给 `@js:` / `<js>` 脚本注入变量，不做 `{{}}` 文本替换，
 *      所以这里必须先用 `SourceHttp.evalTemplate` 预求值，否则 `{{key}}` 会原样发出去。
 *   3. **规则实体不外泄**。上游 `dictRules` 是容器私有字段、界面只拿 `DictRuleUi(name)`；
 *      本地同样只把名字放进 `DictRuleUi[]`，点击按下标回查私有数组。
 */
import { AnalyzeRule, AnalyzeUrl } from '@legado/sourceengine';
import {
  DictEffect,
  DictEmptyReason,
  DictIntent,
  DictPageUiState,
  DictRuleUi,
  DictUiState,
  dictEffectOpenWebPage,
  dictEffectShowToast,
  emptyDictPageUiState,
  emptyDictUiState
} from '../domain/contract/DictContract';
import { DictRule } from '../model/DictRule';
import { SourceHttp } from '../bookSource/SourceHttp';
import { appContainer } from '../di/AppContainer';
import { appContext, hasAppContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';

/** 字典请求超时，与 SourceHttp 的全局单例一致（上游无显式超时，沿用 okHttp 默认）。 */
const DICT_REQUEST_TIMEOUT_MS: number = 15000;

/** 可变状态实现，字段与契约接口逐项对应。 */
export class DictUiStateModel implements DictUiState {
  word: string = '';
  rules: DictRuleUi[] = [];
  selectedIndex: number = 0;
  pages: DictPageUiState[] = [];
  emptyReason: DictEmptyReason | undefined = undefined;

  constructor(state?: DictUiState) {
    if (state !== undefined) {
      this.word = state.word;
      this.rules = DictUiStateModel.copyRules(state.rules);
      this.selectedIndex = state.selectedIndex;
      this.pages = DictUiStateModel.copyPages(state.pages);
      this.emptyReason = state.emptyReason;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): DictUiStateModel {
    return new DictUiStateModel(this);
  }

  static copyRules(rules: DictRuleUi[]): DictRuleUi[] {
    return rules.map((rule: DictRuleUi): DictRuleUi => {
      return { name: rule.name };
    });
  }

  static copyPages(pages: DictPageUiState[]): DictPageUiState[] {
    return pages.map((page: DictPageUiState): DictPageUiState => {
      return {
        isLoading: page.isLoading,
        htmlContent: page.htmlContent,
        emptyReason: page.emptyReason
      };
    });
  }
}

/** 契约里没有 Model 工厂，这里补一个（与 `webUiStateModelOf` 同形）。 */
export function dictUiStateModelOf(state: DictUiState): DictUiStateModel {
  return new DictUiStateModel(state);
}

/** 错误对象转可读文本，与其它容器一致。 */
function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message.length > 0 ? error.message : 'ERROR';
  }
  const text: string = String(error);
  return text.length > 0 ? text : 'ERROR';
}

export class DictViewModel {

  private state: DictUiStateModel = new DictUiStateModel(emptyDictUiState());
  private stateSink: ((state: DictUiState) => void) | undefined = undefined;
  private effectSink: ((effect: DictEffect) => void) | undefined = undefined;
  /** 启用中的规则实体，界面只拿名字（对齐上游容器私有 `dictRules`）。 */
  private dictRules: DictRule[] = [];
  /**
   * 在途请求序号：每次 load / searchRule 自增，旧结果回来对不上就丢。
   * 替代上游 `dictJob?.cancel()`（本平台 Promise 不可取消）。
   */
  private requestSeq: number = 0;
  private disposed: boolean = false;

  bindStateSink(sink: (state: DictUiState) => void): void {
    this.stateSink = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: DictEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): DictUiState {
    return this.state.clone();
  }

  dispose(): void {
    this.disposed = true;
    this.requestSeq += 1;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  onIntent(intent: DictIntent): void {
    switch (intent.kind) {
      case 'Load':
        void this.load(intent.word);
        break;
      case 'SelectRule':
        this.selectRule(intent.index);
        break;
      case 'OpenSelectedRuleInWebView':
        void this.openSelectedRuleInWebView();
        break;
      default:
        break;
    }
  }

  /** 对齐上游 `DictViewModel.load`。 */
  private async load(word: string): Promise<void> {
    const query: string = (word ?? '').trim();
    this.requestSeq += 1;
    const seq: number = this.requestSeq;
    this.dictRules = [];
    // 上游整块重建 state：word 与空态一起落，旧页签与旧结果全丢。
    const next: DictUiStateModel = new DictUiStateModel(emptyDictUiState());
    next.word = query;
    if (query.length === 0) {
      next.emptyReason = 'BlankWord';
      this.state = next;
      this.publish();
      return;
    }
    this.state = next;
    this.publish();

    let loaded: DictRule[] = [];
    try {
      if (!hasAppContext()) {
        this.failWith(seq, 'NoRules');
        return;
      }
      loaded = await appContainer().dictRule.getEnabled(appContext());
    } catch (error) {
      AppLog.put(`字典规则读取失败\n${errorText(error)}`);
      loaded = [];
    }
    // 读取期间又换了词：这次结果作废（上游靠 job cancel 达成同样效果）。
    if (seq !== this.requestSeq || this.disposed) {
      return;
    }
    this.dictRules = loaded;
    const rules: DictRuleUi[] = [];
    const pages: DictPageUiState[] = [];
    for (let index = 0; index < loaded.length; index++) {
      rules.push({ name: loaded[index].name });
      pages.push(emptyDictPageUiState());
    }
    this.mutate((state: DictUiStateModel): void => {
      state.rules = rules;
      state.pages = pages;
      state.emptyReason = loaded.length === 0 ? 'NoRules' : undefined;
    });
    if (loaded.length === 0) {
      return;
    }
    await this.searchRule(0, query);
  }

  /** 对齐上游 `DictViewModel.selectRule`：已有结果或正在加载时只切下标。 */
  private selectRule(index: number): void {
    if (index < 0 || index >= this.dictRules.length) {
      return;
    }
    const page: DictPageUiState | undefined = this.state.pages[index];
    const hasResult: boolean = page !== undefined && (page.isLoading || page.htmlContent.length > 0 ||
      page.emptyReason === 'NoResult');
    if (hasResult) {
      this.mutate((state: DictUiStateModel): void => {
        state.selectedIndex = index;
      });
      return;
    }
    void this.searchRule(index, this.state.word);
  }

  /** 对齐上游 `DictViewModel.searchRule`。 */
  private async searchRule(index: number, word: string): Promise<void> {
    const rule: DictRule | undefined = this.dictRules[index];
    if (rule === undefined) {
      return;
    }
    this.requestSeq += 1;
    const seq: number = this.requestSeq;
    this.mutate((state: DictUiStateModel): void => {
      state.selectedIndex = index;
      state.emptyReason = undefined;
      DictViewModel.writePage(state, index, true, '', undefined);
    });
    let result: string = '';
    try {
      result = await DictViewModel.searchRuleOf(rule, word);
    } catch (error) {
      if (seq === this.requestSeq && !this.disposed) {
        this.mutate((state: DictUiStateModel): void => {
          DictViewModel.writePage(state, index, false, '', 'NoResult');
        });
      }
      return;
    }
    // 回来先确认还是同一次请求、同一条规则、同一个词（上游三个条件一起判）。
    if (seq !== this.requestSeq || this.disposed) {
      return;
    }
    if (this.dictRules[index] !== rule || this.state.word !== word) {
      return;
    }
    const blank: boolean = result.trim().length === 0;
    this.mutate((state: DictUiStateModel): void => {
      DictViewModel.writePage(state, index, false, blank ? '' : result,
        blank ? 'NoResult' : undefined);
    });
  }

  /** 对齐上游 `DictViewModel.openSelectedRuleInWebView`。 */
  private async openSelectedRuleInWebView(): Promise<void> {
    const rule: DictRule | undefined = this.dictRules[this.state.selectedIndex];
    const word: string = this.state.word;
    if (rule === undefined || word.length === 0) {
      return;
    }
    let url: string = '';
    try {
      const analyzer: AnalyzeUrl = new AnalyzeUrl(null, SourceHttp.getClient());
      analyzer.setRequestTimeout(DICT_REQUEST_TIMEOUT_MS);
      analyzer.setUrlContext(word, 1);
      // 与 searchRule 同理：先按上游 replaceKeyPageJs 求值 `{{...}}` 再解析。
      url = analyzer.parse(SourceHttp.evalTemplate(rule.urlRule, word, 1)).url ?? '';
    } catch (error) {
      this.emitEffect(dictEffectShowToast(errorText(error)));
      return;
    }
    if (url.length > 0) {
      this.emitEffect(dictEffectOpenWebPage(rule.name, url));
    }
  }

  /**
   * 上游 `DictRule.search(word)`：先按 `urlRule` 取正文，再按 `showRule` 抽取。
   *
   * `showRule` 为空时上游直接返回整段 body（`if (showRule.isBlank()) return body!!`），
   * 不跑解析器 —— 这一步不能省，否则会把整页 HTML 当规则喂给 AnalyzeRule。
   */
  private static async searchRuleOf(rule: DictRule, word: string): Promise<string> {
    const analyzer: AnalyzeUrl = new AnalyzeUrl(null, SourceHttp.getClient());
    analyzer.setRequestTimeout(DICT_REQUEST_TIMEOUT_MS);
    analyzer.setUrlContext(word, 1);
    const urlRule: string = SourceHttp.evalTemplate(rule.urlRule, word, 1);
    const response = await analyzer.fetch(urlRule);
    const body: string = response.body ?? '';
    const showRule: string = (rule.showRule ?? '').trim();
    if (showRule.length === 0) {
      return body;
    }
    const ruleAnalyzer = new AnalyzeRule(body, response.url ?? '');
    return ruleAnalyzer.getString(showRule);
  }

  /** 按下标就地改一页；越界返回（上游 `updatePage` 的 `index !in pages.indices`）。 */
  private static writePage(state: DictUiStateModel, index: number, isLoading: boolean,
    htmlContent: string, emptyReason: DictEmptyReason | undefined): void {
    if (index < 0 || index >= state.pages.length) {
      return;
    }
    const next: DictPageUiState[] = [];
    for (let i = 0; i < state.pages.length; i++) {
      const page: DictPageUiState = state.pages[i];
      if (i === index) {
        next.push({ isLoading: isLoading, htmlContent: htmlContent, emptyReason: emptyReason });
      } else {
        next.push(page);
      }
    }
    state.pages = next;
  }

  /** 读库失败等「没有规则」的终局：只落空态，不留半截数据。 */
  private failWith(seq: number, reason: DictEmptyReason): void {
    if (seq !== this.requestSeq || this.disposed) {
      return;
    }
    this.dictRules = [];
    this.mutate((state: DictUiStateModel): void => {
      state.rules = [];
      state.pages = [];
      state.selectedIndex = 0;
      state.emptyReason = reason;
    });
  }

  private mutate(change: (state: DictUiStateModel) => void): void {
    const next: DictUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.publish();
  }

  private publish(): void {
    if (this.disposed || this.stateSink === undefined) {
      return;
    }
    this.stateSink(this.state.clone());
  }

  private emitEffect(effect: DictEffect): void {
    if (this.disposed || this.effectSink === undefined) {
      return;
    }
    this.effectSink(effect);
  }
}
