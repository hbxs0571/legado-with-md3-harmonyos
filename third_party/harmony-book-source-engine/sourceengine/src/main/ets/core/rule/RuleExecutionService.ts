import { BookSource } from '../../model/data/Book';
import { BookSourceStageWebRuntime, StageWebRuntimeRequest } from '../book/BookSourceStageWebRuntime';
import { BookSourceRuntimeRouter, SourceRuntimeDecision } from '../book/BookSourceRuntimeRouter';
import { BookUrlResolver } from '../book/BookUrlResolver';
import { CooperativeCancellationToken, CooperativeScheduler, CooperativeTimeSlice } from '../concurrency/CooperativeScheduler';
import { AnalyzeRule } from './AnalyzeRule';
import { RuleContext } from './RuleContext';
import { RuleBatchExecutionRequest, RuleBatchExecutionResult, RuleFieldRequest } from './RuleExecutionModels';
import { RuleValue } from './RuleValue';
import { SourceRuleMode, SourceRuleSegment, SourceRuleSegments } from './SourceRuleSegments';
import { BookSourceDebugRuleTrace } from '../book/BookSourceDebugModels';

/**
 * The single public execution gateway for rule parsing.
 *
 * Phase one centralizes cancellation, timing, cooperative yielding and full-JS routing. The
 * synchronous lightweight branch is intentionally kept behind this boundary so it can be moved
 * to a Worker without changing search/explore/detail call sites again.
 */
export class RuleExecutionService {
  private static instance: RuleExecutionService | null = null;
  private cancelledOwners: Set<string> = new Set<string>();
  private activeTokens: Record<string, CooperativeCancellationToken[]> = {};
  private static readonly FRAME_YIELD_INTERVAL_MS: number = 50;
  private loginRuntimeStateRaw: string | null = null;
  private loginRuntimeState: Record<string, string> = {};

  static get(): RuleExecutionService {
    if (!RuleExecutionService.instance) RuleExecutionService.instance = new RuleExecutionService();
    return RuleExecutionService.instance;
  }

  cancelOwner(ownerId: string): void {
    if (!ownerId) return;
    this.cancelledOwners.add(ownerId);
    const tokens = this.activeTokens[ownerId] || [];
    for (const token of tokens) token.cancel('规则解析任务已取消');
    BookSourceStageWebRuntime.get().cancelOwner(ownerId);
  }

  clearOwner(ownerId: string): void {
    if (!ownerId) return;
    this.cancelledOwners.delete(ownerId);
    delete this.activeTokens[ownerId];
    BookSourceStageWebRuntime.get().clearOwner(ownerId);
  }

  async executeBatch(request: RuleBatchExecutionRequest): Promise<RuleBatchExecutionResult> {
    const result = new RuleBatchExecutionResult();
    const startedAt = Date.now();
    const itemCount = this.itemCount(request);
    const token = new CooperativeCancellationToken();
    this.registerToken(request.ownerId, token);
    try {
      if (request.ownerId && this.cancelledOwners.has(request.ownerId)) token.cancel('规则解析任务已取消');
      token.throwIfCancelled();
      const deadlineAt = startedAt + Math.max(500, request.timeoutMs || 15000);
      const slice = CooperativeScheduler.createTimeSlice(request.uiSliceMs);
      const itemChunkSize = Math.max(4, Math.min(Math.round(request.itemChunkSize || 16), 64));
      const fullJsValues: Record<string, string[]> = {};
      const fieldStartedAt: Record<string, number> = {};
      const fieldMatchedCount: Record<string, number> = {};
      const fieldFirstValue: Record<string, string> = {};

      for (const field of request.fields) {
        fieldStartedAt[field.name] = Date.now();
        const code = this.extractStandaloneJsCode(field.rule);
        const embeddedCandidate = code === null ? this.extractEmbeddedJsProcessor(field.rule) : null;
        const embeddedDecision = embeddedCandidate === null ? null :
          BookSourceRuntimeRouter.decide(request.stage, embeddedCandidate.code);
        // Object-state calls (source.put/get, cookie.*, cache.*) have no lightweight emulations:
        // such processors silently degrade to no-ops on the legacy interpreter. Route them to
        // ArkWeb alongside processors that need complete JavaScript syntax.
        const embeddedNeedsBridge = embeddedDecision !== null && (
          embeddedDecision.runtime === 'arkweb' ||
          embeddedDecision.capabilities.requiredSourceMethods.length > 0 ||
          embeddedDecision.capabilities.requiredCookieMethods.length > 0 ||
          embeddedDecision.capabilities.requiredCacheMethods.length > 0);
        // Combined extraction + <js> rules were historically evaluated by AnalyzeRule per item.
        // Keep that compatible path unless the processor really needs complete JavaScript syntax.
        const embeddedProcessor = embeddedCandidate === null ? null :
          embeddedNeedsBridge ? embeddedCandidate : null;
        const postProcessor = code === null && embeddedProcessor === null ?
          this.extractPostProcessorJs(field.rule) : null;
        if (code === null && embeddedProcessor === null && postProcessor === null) continue;
        try {
          if (code !== null) {
            fullJsValues[field.name] = await this.executeFullJsFieldBatch(request, field, code, token);
          } else if (embeddedProcessor !== null) {
            fullJsValues[field.name] = await this.executePostProcessorJsFieldBatch(request, field,
              embeddedProcessor.baseRule, embeddedProcessor.code, token, slice, embeddedProcessor.trailingRule);
          } else if (postProcessor !== null) {
            fullJsValues[field.name] = await this.executePostProcessorJsFieldBatch(request, field,
              postProcessor.baseRule, postProcessor.code, token, slice);
          }
        } catch (error) {
          const message = error instanceof Error ? error.message : String(error || '完整脚本执行失败');
          const canFallbackEmbedded = embeddedProcessor !== null &&
            this.canFallbackEmbeddedProcessor(embeddedDecision);
          result.errors.push(`${field.name}: ${message}${canFallbackEmbedded ? '，已回退兼容解析' : ''}`);
          if (request.debugContext) {
            const trace = new BookSourceDebugRuleTrace();
            trace.field = field.name;
            trace.rule = field.rule;
            trace.ruleType = this.ruleType(field.rule);
            trace.inputCount = itemCount;
            trace.elapsedMs = Math.max(0, Date.now() - (fieldStartedAt[field.name] || startedAt));
            trace.error = message;
            request.debugContext.addRule(trace);
          }
          // Leaving this field unset makes the item loop use AnalyzeRule, matching the 3.7.825
          // behavior. Never retry scripts with observable side effects in a second runtime.
          if (!canFallbackEmbedded) fullJsValues[field.name] = [];
        }
        token.throwIfCancelled();
        this.throwIfDeadlineExceeded(deadlineAt, request.stage);
      }

      let lastFrameYieldAt = Date.now();
      // Every item is seeded with the same context, and most rules never write to it. Re-serializing it per item
      // multiplied one large variable (a stored page, a long book variable) by the item count: a several-thousand
      // chapter catalog with a ~900 KB variable ran the shared heap out of memory. An item whose context equals
      // the previous one's reuses that JSON string instead of allocating another copy.
      let previousRecord: Record<string, string> | null = null;
      let previousJson = '';
      for (let itemIndex = 0; itemIndex < itemCount; itemIndex++) {
        // Crossing a frame boundary after every chunk regardless of the work done made a cheap
        // 8,000-chapter catalog spend most of its time budget asleep (500+ frames). The time slice
        // below already yields every few milliseconds; only add a frame gap once real time passed.
        if (itemIndex > 0 && itemIndex % itemChunkSize === 0 &&
          Date.now() - lastFrameYieldAt >= RuleExecutionService.FRAME_YIELD_INTERVAL_MS) {
          await CooperativeScheduler.yieldToNextUiFrame();
          lastFrameYieldAt = Date.now();
          result.yieldedCount++;
          token.throwIfCancelled();
        }
        if (await slice.checkpoint(token)) result.yieldedCount++;
        this.throwIfDeadlineExceeded(deadlineAt, request.stage);
        const content = this.itemText(request, itemIndex);
        const analyzer = new AnalyzeRule(content, request.baseUrl).setNoticeScope(request.stage, request.source.bookSourceName);
        // 上游 AnalyzeRule 构造时就把 ruleData（Book/SearchBook）与 chapter 绑进去
        // （BookList.kt:55/174/216、BookChapterList.kt:196），java.put/java.get 与 @put:/@get:
        // 因此共享同一条 chapter→book→ruleData→source 变量链。本地必须在这里补上，
        // 否则 ruleBookInfo.name 的 @put:{"bid":…} 无法被 ruleContent.content 的 java.get('bid') 读到。
        analyzer.setRuleData(request.book);
        // 上游逐条章节求值（BookChapterList.kt:232-271 每条 setChapter），章节变量属于单条而不是整批。
        analyzer.setChapter(request.chapterOf(itemIndex));
        this.seedSourceVariables(analyzer.getContext(), request.source, request.contextValues);
        this.applySourceJsVars(analyzer, request.source, request.contextValues);
        const itemValues: Record<string, string> = {};
        for (const field of request.fields) {
          token.throwIfCancelled();
          const jsValues = fullJsValues[field.name];
          if (jsValues !== undefined) {
            const value = itemIndex < jsValues.length ? jsValues[itemIndex] : '';
            itemValues[field.name] = field.resolveUrl ? BookUrlResolver.resolve(value, request.baseUrl) : value;
          } else {
            const fieldStartedAt = Date.now();
            if (field.listResult) {
              itemValues[field.name] = JSON.stringify(analyzer.getStringList(field.rule));
            } else if (field.joinMatches) {
              itemValues[field.name] = analyzer.getString(field.rule);
            } else {
              itemValues[field.name] = field.resolveUrl ? analyzer.getString(field.rule, true) :
                analyzer.analyzeFirst(field.rule);
            }
            CooperativeScheduler.reportSynchronousOperation(`rule/${request.stage}/${field.name}`,
              Date.now() - fieldStartedAt, `input=${content.length}`);
          }
          const extractedValue = itemValues[field.name] || '';
          if (extractedValue && extractedValue !== '[]' && extractedValue !== '{}') {
            fieldMatchedCount[field.name] = (fieldMatchedCount[field.name] || 0) + 1;
            if (!fieldFirstValue[field.name]) fieldFirstValue[field.name] = extractedValue;
          }
          if (await slice.checkpoint(token)) result.yieldedCount++;
          this.throwIfDeadlineExceeded(deadlineAt, request.stage);
        }
        result.values.push(itemValues);
        // Static source fields (especially jsLib) are re-seeded for every stage and must not be
        // copied into every item's persistent context.
        const record = analyzer.getContext().toPersistentRecord();
        if (previousRecord === null || !RuleExecutionService.sameRecord(previousRecord, record)) {
          previousRecord = record;
          previousJson = JSON.stringify(record);
        }
        result.contextValues.push(previousJson);
      }
      if (request.debugContext) {
        for (const field of request.fields) {
          if (result.errors.some((error: string): boolean => error.startsWith(`${field.name}:`))) continue;
          const trace = new BookSourceDebugRuleTrace();
          trace.field = field.name;
          trace.rule = field.rule;
          trace.ruleType = this.ruleType(field.rule);
          trace.inputCount = itemCount;
          trace.matchedCount = fieldMatchedCount[field.name] || 0;
          trace.outputPreview = fieldFirstValue[field.name] || '';
          trace.elapsedMs = Math.max(0, Date.now() - (fieldStartedAt[field.name] || startedAt));
          request.debugContext.addRule(trace);
        }
      }
      return result;
    } catch (error) {
      if (token.isCancelled()) {
        result.cancelled = true;
        result.errors.push(token.reason());
        return result;
      }
      throw error;
    } finally {
      result.elapsedMs = Math.max(0, Date.now() - startedAt);
      this.unregisterToken(request.ownerId, token);
      if (result.elapsedMs >= CooperativeScheduler.DANGEROUS_OPERATION_MS) {
        console.info(`[RuleExecution] ${request.stage || 'unknown'} items=${itemCount} ` +
          `fields=${request.fields.length} elapsed=${result.elapsedMs}ms yields=${result.yieldedCount}`);
      }
    }
  }

  private async executeFullJsFieldBatch(request: RuleBatchExecutionRequest, field: RuleFieldRequest,
    code: string, token: CooperativeCancellationToken): Promise<string[]> {
    token.throwIfCancelled();
    const runtime = BookSourceStageWebRuntime.get();
    if (!runtime.isAvailable()) {
      const available = await runtime.waitUntilAvailable(8000);
      if (!available) throw new Error('完整脚本运行环境未就绪');
    }
    const runtimeRequest = new StageWebRuntimeRequest();
    runtimeRequest.applyStageBudget(request.stage);
    runtimeRequest.source = request.source;
    runtimeRequest.book = request.book;
    runtimeRequest.chapter = request.chapter;
    runtimeRequest.chapters = request.chapters;
    runtimeRequest.readerActionMode = request.readerActionMode;
    runtimeRequest.content = JSON.stringify(this.runtimeItems(request));
    // The runtime falls back to content when contextContent is empty. Keeping only one copy avoids
    // serializing every search item twice before it crosses into ArkWeb.
    runtimeRequest.contextContent = '';
    runtimeRequest.baseUrl = request.baseUrl || request.source.bookSourceUrl;
    runtimeRequest.variables = request.contextValues;
    runtimeRequest.ownerId = request.ownerId;
    runtimeRequest.debugContext = request.debugContext;
    // Android Legado accepts a common field-script idiom where the script builds `let info = ...`
    // and a final conditional statement has no completion value.  A plain WebView eval returns
    // undefined in that case.  Bind that well-known intro accumulator to the surrounding field
    // scope so it can be used only as a fallback; an explicit eval result (including <usehtml>)
    // still wins.  This is rule-language compatibility and is not tied to any source or site.
    // Prefer the top-level template accumulator. Some rules also have a nested helper containing
    // `let info = ""`; capturing that local variable would leave the actual intro accumulator
    // scoped inside eval and produce an empty result.
    const introInfoDeclaration = /\b(?:let|const|var)\s+info\s*=\s*(?=`)/;
    const capturesIntroInfo = field.name === 'intro' && introInfoDeclaration.test(code);
    const compatibleCode = capturesIntroInfo ?
      code.replace(/\b(?:let|const|var)\s+(?=info\s*=\s*`)/, '') : code;
    // The wrapper's own value is explicit; the field code runs in a nested eval it does not reach.
    runtimeRequest.rhinoCompletion = false;
    runtimeRequest.code = `const __fieldItems=JSON.parse(result||'[]');const __fieldCodeTemplate=${JSON.stringify(compatibleCode)};` +
      `const __fieldList=${field.listResult ? 'true' : 'false'};` +
      `JSON.stringify(__fieldItems.map(function(__fieldItem,__fieldIndex){` +
      // 第二个参数是 item 下标：目录批逐条切章节（上游 BookChapterList.kt:232-271 的 setChapter 语义）。
      `java.__setContextContent(__fieldItem,__fieldIndex);` +
      `try{const $=__fieldItem;let info;const __fieldCode=__fieldCodeTemplate.replace(/\\{\\{([\\s\\S]*?)\\}\\}/g,` +
      `function(_all,__expr){try{const __inner=eval(__expr);return __inner==null?'':String(__inner);}catch(__innerError){return '';}});` +
      `let __fieldValue=eval(__fieldCode);` +
      `${capturesIntroInfo ? `if(__fieldValue==null&&info!=null)__fieldValue=info;` : ''}` +
      `if(__fieldValue==null)return '';` +
      `return __fieldList?JSON.stringify(Array.isArray(__fieldValue)?__fieldValue:[__fieldValue]):String(__fieldValue);}` +
      `catch(__fieldError){return '__LEGADO_FIELD_ERROR__'+String((__fieldError&&__fieldError.name?` +
      `__fieldError.name+': ':'')+((__fieldError&&__fieldError.message)||__fieldError||'脚本执行失败'));}}));`;
    const runtimeResult = await runtime.execute(runtimeRequest);
    token.throwIfCancelled();
    const parsed = JSON.parse(runtimeResult.value || '[]') as Object;
    if (!Array.isArray(parsed)) throw new Error('完整脚本批量结果格式错误');
    const values = (parsed as Object[]).map((value: Object): string => String(value || ''));
    const fieldError = values.find((value: string): boolean => value.startsWith('__LEGADO_FIELD_ERROR__'));
    if (fieldError) throw new Error(fieldError.substring('__LEGADO_FIELD_ERROR__'.length));
    return values;
  }

  /**
   * Android-style combined rules first extract/template a value and then run an `@js:` suffix
   * with that value exposed as `result`. Keep the original item as the JSON/path context (`$`,
   * `src`, java.getString) while the full script runs in the bounded host runtime.
   *
   * The per-item loops re-use the caller's time slice: a large catalog otherwise keeps the main
   * thread inside one synchronous batch past the freeze watchdog.
   */
  private async executePostProcessorJsFieldBatch(request: RuleBatchExecutionRequest, field: RuleFieldRequest,
    baseRule: string, code: string, token: CooperativeCancellationToken, slice: CooperativeTimeSlice,
    trailingRule: string = ''): Promise<string[]> {
    const baseValues: string[] = [];
    const itemCount = this.itemCount(request);
    for (let index = 0; index < itemCount; index++) {
      token.throwIfCancelled();
      await slice.checkpoint(token);
      const analyzer = new AnalyzeRule(this.itemText(request, index), request.baseUrl).setNoticeScope(request.stage, request.source.bookSourceName);
      analyzer.setRuleData(request.book);
      analyzer.setChapter(request.chapterOf(index));
      this.seedSourceVariables(analyzer.getContext(), request.source, request.contextValues);
      this.applySourceJsVars(analyzer, request.source, request.contextValues);
      baseValues.push(field.listResult ? JSON.stringify(analyzer.getStringList(baseRule)) :
        (field.joinMatches ? analyzer.getString(baseRule) : analyzer.analyzeFirst(baseRule)));
    }

    const runtime = BookSourceStageWebRuntime.get();
    if (!runtime.isAvailable()) {
      const available = await runtime.waitUntilAvailable(8000);
      if (!available) throw new Error('完整脚本运行环境未就绪');
    }
    const runtimeRequest = new StageWebRuntimeRequest();
    runtimeRequest.applyStageBudget(request.stage);
    runtimeRequest.source = request.source;
    runtimeRequest.book = request.book;
    runtimeRequest.chapter = request.chapter;
    runtimeRequest.chapters = request.chapters;
    runtimeRequest.readerActionMode = request.readerActionMode;
    runtimeRequest.content = JSON.stringify(this.runtimeItems(request));
    runtimeRequest.contextContent = '';
    runtimeRequest.baseUrl = request.baseUrl || request.source.bookSourceUrl;
    runtimeRequest.variables = request.contextValues;
    runtimeRequest.ownerId = request.ownerId;
    runtimeRequest.rhinoCompletion = false;
    runtimeRequest.code = `const __postItems=JSON.parse(result||'[]');` +
      `const __postBases=${JSON.stringify(baseValues)};const __postTemplate=${JSON.stringify(code)};` +
      `JSON.stringify(__postItems.map(function(__postItem,__postIndex){` +
      // 第二个参数是 item 下标：目录批逐条切章节（上游 BookChapterList.kt:232-271 的 setChapter 语义）。
      `java.__setContextContent(__postItem,__postIndex);` +
      `try{const $=__postItem;const __postSource=typeof __postItem==='string'?__postItem:JSON.stringify(__postItem);` +
      // A leading <js> rule (empty base) must see the raw item as `result`, exactly like Android
      // Legado; only overwrite when the base rule actually produced a value.
      `globalThis.src=__postSource;if(__postBases[__postIndex]){globalThis.result=String(__postBases[__postIndex]).replace(` +
      `/\\{\\{([\\s\\S]*?)\\}\\}/g,function(_all,__expr){try{const __inner=eval(__expr);` +
      `return __inner==null?'':String(__inner);}catch(__baseInnerError){return '';}});}` +
      `const __postCode=__postTemplate.replace(/\\{\\{([\\s\\S]*?)\\}\\}/g,function(_all,__expr){` +
      `try{const __inner=eval(__expr);return __inner==null?'':String(__inner);}catch(__innerError){return '';}});` +
      `const __postValue=eval(__postCode);if(__postValue==null)return String(globalThis.result||'');` +
      `return ${field.listResult ? `JSON.stringify(Array.isArray(__postValue)?__postValue:[__postValue])` :
        `String(__postValue)`};}catch(__postError){return '__LEGADO_FIELD_ERROR__'+` +
      `String((__postError&&__postError.name?__postError.name+': ':'')+` +
      `((__postError&&__postError.message)||__postError||'脚本执行失败'));}}));`;
    const runtimeResult = await runtime.execute(runtimeRequest);
    token.throwIfCancelled();
    const parsed = JSON.parse(runtimeResult.value || '[]') as Object;
    if (!Array.isArray(parsed)) throw new Error('完整脚本批量结果格式错误');
    let values = (parsed as Object[]).map((value: Object): string => String(value || ''));
    const fieldError = values.find((value: string): boolean => value.startsWith('__LEGADO_FIELD_ERROR__'));
    if (fieldError) throw new Error(fieldError.substring('__LEGADO_FIELD_ERROR__'.length));
    if (trailingRule) {
      const transformed: string[] = [];
      for (const value of values) {
        token.throwIfCancelled();
        await slice.checkpoint(token);
        const analyzer = new AnalyzeRule(value, request.baseUrl).setNoticeScope(request.stage, request.source.bookSourceName);
        analyzer.setRuleData(request.book);
        analyzer.setChapter(request.chapterOf(transformed.length));
        this.seedSourceVariables(analyzer.getContext(), request.source, request.contextValues);
        this.applySourceJsVars(analyzer, request.source, request.contextValues);
        transformed.push(field.listResult ? JSON.stringify(analyzer.getStringList(trailingRule)) :
          (field.joinMatches ? analyzer.getString(trailingRule) : analyzer.analyzeFirst(trailingRule)));
      }
      values = transformed;
    }
    return values;
  }

  /**
   * 列表规则分段求值，对齐上游 `AnalyzeRule.kt:419-445 getElements`。
   *
   * 上游把一条列表规则按 `splitSourceRule(rule, allInOne = true)` 切成多段并逐段串联：上一段的
   * 输出就是下一段的输入；`Mode.Js` 走完整脚本运行时（`evalJS(rule, result)`），`Mode.Default`
   * 走 jsoup 选择器，`Mode.Regex` 走全正则，`Mode.Json`/`Mode.XPath` 走 JSONPath/XPath。
   * 本地原来只认「整条就是一个 `<js>` 块」，`<js>…</js>$.data.books`、`.book-card@js:…`
   * 这类真实规则（463 源里 96 条多段规则）会被当成单段而落空。
   *
   * 返回元素串列表；脚本段返回数组时逐项转字符串（对象按 JSON 序列化），与本地
   * `AnalyzeRule.getElements(): string[]` 的消费方式一致。
   */
  async resolveElementRule(request: RuleBatchExecutionRequest, rule: string,
    token: CooperativeCancellationToken | null = null): Promise<string[]> {
    const effectiveToken = token === null ? new CooperativeCancellationToken() : token;
    const segments = SourceRuleSegments.split(rule, true);
    if (segments.length === 0) return [];
    // 上游在整条列表规则求值期间 `src` 始终是页面原文（`AnalyzeRule.kt:846`），
    // 脚本段里 `JSON.parse(src)` 之类取到的必须还是页面，不能是上一段的中间结果。
    const pageContent: string = request.contents.length > 0 ? request.contents[0] : '';
    let currentItems: string[] = [pageContent];
    let currentContent: string = pageContent;
    for (const segment of segments) {
      effectiveToken.throwIfCancelled();
      const analyzer = this.segmentAnalyzer(request, currentContent);
      // 上游每段执行前先 `putRule(sourceRule.putMap)`，且 putMap 的值本身是一条规则。
      analyzer.applySegmentPut(segment.putMap, currentContent);
      if (segment.mode === SourceRuleMode.JS || segment.mode === SourceRuleMode.WEB_JS) {
        currentItems = await this.executeSegmentScript(request, segment.rule, currentItems, pageContent,
          effectiveToken);
      } else {
        currentItems = analyzer.segmentElements(segment.rule, currentContent, segment.mode);
      }
      currentContent = currentItems.length === 1 ? currentItems[0] : currentItems.join('\n');
    }
    return currentItems;
  }

  /** 为单个规则段新建求值器：内容、书/章上下文、源变量与列表批一致。 */
  private segmentAnalyzer(request: RuleBatchExecutionRequest, content: string): AnalyzeRule {
    const analyzer = new AnalyzeRule(content, request.baseUrl)
      .setNoticeScope(request.stage, request.source.bookSourceName);
    analyzer.setRuleData(request.book);
    analyzer.setChapter(request.chapterOf(0));
    this.seedSourceVariables(analyzer.getContext(), request.source, request.contextValues);
    this.applySourceJsVars(analyzer, request.source, request.contextValues);
    return analyzer;
  }

  /**
   * 求一个脚本段（`<js>` / `@js:` / `@webjs:`），把上一段结果绑成 `result` 后送完整运行时。
   *
   * 上游 `result` 是上一段的真对象（jsoup Elements 或字符串），脚本里会调 `result.size()`、
   * `result.replace()`、`result.length`。这里单个元素直接绑字符串，多个元素绑数组并补
   * `size`/`get`/`first` 三个方法，覆盖这三种真实用法。
   */
  private async executeSegmentScript(request: RuleBatchExecutionRequest, code: string, items: string[],
    pageContent: string, token: CooperativeCancellationToken): Promise<string[]> {
    token.throwIfCancelled();
    const runtime = BookSourceStageWebRuntime.get();
    if (!runtime.isAvailable()) {
      const available = await runtime.waitUntilAvailable(8000);
      if (!available) throw new Error('完整脚本运行环境未就绪');
    }
    const runtimeRequest = new StageWebRuntimeRequest();
    runtimeRequest.applyStageBudget(request.stage);
    runtimeRequest.source = request.source;
    runtimeRequest.book = request.book;
    runtimeRequest.chapter = request.chapterOf(0);
    runtimeRequest.chapters = request.chapters;
    runtimeRequest.readerActionMode = request.readerActionMode;
    runtimeRequest.content = JSON.stringify(items);
    runtimeRequest.contextContent = '';
    runtimeRequest.baseUrl = request.baseUrl || request.source.bookSourceUrl;
    runtimeRequest.variables = request.contextValues;
    runtimeRequest.ownerId = request.ownerId;
    runtimeRequest.debugContext = request.debugContext;
    // 包装脚本自身给出明确值，不让运行时去猜完成值。
    runtimeRequest.rhinoCompletion = false;
    runtimeRequest.code = `const __segItems=JSON.parse(result||'[]');let __segResult;` +
      `if(__segItems.length===1){__segResult=__segItems[0];}else{__segResult=__segItems.slice();` +
      `__segResult.size=function(){return this.length;};` +
      `__segResult.get=function(i){const n=Number(i);return this[n<0?n+this.length:n];};` +
      `__segResult.first=function(){return this.length>0?this[0]:null;};}` +
      `globalThis.result=__segResult;` +
      `globalThis.src=${JSON.stringify(pageContent)};` +
      `let __segOut;try{const __segCodeTemplate=${JSON.stringify(code)};` +
      `const __segCode=__segCodeTemplate.replace(/\\{\\{([\\s\\S]*?)\\}\\}/g,function(_all,__expr){` +
      `try{const __inner=eval(__expr);return __inner==null?'':String(__inner);}catch(__innerError){return '';}});` +
      `const __segValue=eval(__segCode);` +
      `const __segText=(__segValue===undefined||__segValue===null)?globalThis.result:__segValue;` +
      `__segOut=(__segText===undefined||__segText===null)?'[]':JSON.stringify(Array.isArray(__segText)?` +
      `__segText.map(function(__segOne){return typeof __segOne==='string'?__segOne:JSON.stringify(__segOne);}):[String(__segText)]);` +
      `}catch(__segError){__segOut='__LEGADO_FIELD_ERROR__'+String((__segError&&__segError.name?__segError.name+': ':'')+` +
      `((__segError&&__segError.message)||__segError||'脚本执行失败'));}` +
      `__segOut`;
    const runtimeResult = await runtime.execute(runtimeRequest);
    token.throwIfCancelled();
    const parsed = JSON.parse(runtimeResult.value || '[]') as Object;
    if (!Array.isArray(parsed)) throw new Error('列表规则脚本段结果格式错误');
    const values = (parsed as Object[]).map((value: Object): string => String(value || ''));
    const segmentError = values.find((value: string): boolean => value.startsWith('__LEGADO_FIELD_ERROR__'));
    if (segmentError) throw new Error(segmentError.substring('__LEGADO_FIELD_ERROR__'.length));
    return values;
  }

  private ruleType(rule: string): string {
    const value = String(rule || '').trim();
    if (!value) return 'empty';
    if (value.startsWith('@js:') || value.includes('<js>')) return 'js';
    if (value.startsWith('$.') || value.includes('$..')) return 'jsonpath';
    if (value.startsWith('//') || value.startsWith('/') || value.includes('xpath')) return 'xpath';
    if (value.startsWith(':') || value.includes('.') || value.includes('#')) return 'selector';
    return 'text';
  }

  private extractStandaloneJsCode(rule: string): string | null {
    const value = (rule || '').trim();
    const tagged = value.match(/^<js>([\s\S]*?)<\/js>$/i);
    if (tagged) return (tagged[1] || '').trim();
    if (/^@?js:/i.test(value)) return value.replace(/^@?js:\s*/i, '');
    return null;
  }

  private extractPostProcessorJs(rule: string): { baseRule: string, code: string } | null {
    const value = rule || '';
    let templateDepth = 0;
    for (let index = 0; index < value.length - 3; index++) {
      if (value.substring(index, index + 2) === '{{') {
        templateDepth++;
        index++;
        continue;
      }
      if (value.substring(index, index + 2) === '}}' && templateDepth > 0) {
        templateDepth--;
        index++;
        continue;
      }
      if (templateDepth === 0 && value.substring(index, index + 4).toLowerCase() === '@js:') {
        const baseRule = value.substring(0, index).trimEnd();
        const code = value.substring(index + 4).trim();
        // Replacement processors following JS need an additional ordered stage. Leave those on
        // the legacy path until that stage is represented explicitly rather than guessing where
        // JavaScript string literals end.
        if (!baseRule || !code || code.includes('##')) return null;
        return { baseRule: baseRule, code: code };
      }
    }
    return null;
  }

  private extractEmbeddedJsProcessor(rule: string): {
    baseRule: string, code: string, trailingRule: string
  } | null {
    const value = (rule || '').trim();
    const match = value.match(/^([\s\S]+?)<js>([\s\S]*?)<\/js>([\s\S]*)$/i);
    if (!match) return null;
    const baseRule = (match[1] || '').trim();
    const code = (match[2] || '').trim();
    const trailingRule = (match[3] || '').trim();
    if (!code) return null;
    // A leading `<js>` block followed by a template ( Legado's `type` dispatch pattern: the script
    // records source state, the template builds the URL ) is a valid processor even without a
    // base selector, as long as something follows the script.
    if (!baseRule && !trailingRule) return null;
    return { baseRule: baseRule, code: code, trailingRule: trailingRule };
  }

  private canFallbackEmbeddedProcessor(decision: SourceRuntimeDecision | null): boolean {
    return decision !== null && decision.fallbackAllowed;
  }

  private itemCount(request: RuleBatchExecutionRequest): number {
    return request.typedContents.length > 0 ? request.typedContents.length : request.contents.length;
  }

  private itemValue(request: RuleBatchExecutionRequest, index: number): RuleValue {
    if (request.typedContents.length > 0 && index < request.typedContents.length) {
      return request.typedContents[index];
    }
    return RuleValue.fromExternal(index < request.contents.length ? request.contents[index] || '' : '');
  }

  private itemText(request: RuleBatchExecutionRequest, index: number): string {
    return this.itemValue(request, index).asString();
  }

  private runtimeItems(request: RuleBatchExecutionRequest): Object[] {
    const values: Object[] = [];
    const count = this.itemCount(request);
    for (let index = 0; index < count; index++) values.push(this.itemValue(request, index).runtimeValue());
    return values;
  }

  private seedSourceVariables(ctx: RuleContext, source: BookSource,
    contextValues: Record<string, string>): void {
    ctx.put('source.bookSourceUrl', source.bookSourceUrl || '');
    ctx.put('bookSourceUrl', source.bookSourceUrl || '');
    ctx.put('source.bookSourceName', source.bookSourceName || '');
    ctx.put('bookSourceName', source.bookSourceName || '');
    ctx.put('source.bookSourceGroup', source.bookSourceGroup || '');
    ctx.put('bookSourceGroup', source.bookSourceGroup || '');
    ctx.put('source.bookSourceComment', source.bookSourceComment || '');
    ctx.put('bookSourceComment', source.bookSourceComment || '');
    ctx.put('source.jsLib', source.jsLib || '');
    ctx.put('jsLib', source.jsLib || '');
    ctx.put('source.variable', source.variable || '');
    for (const key of Object.keys(contextValues)) ctx.put(key, contextValues[key] || '');
  }

  /**
   * Mirror the source bindings into the analyzer's template evaluator. Template expressions such
   * as `{{source.key}}` or `{{source.get('tone')}}` are resolved from these variables; without
   * them the literal expression text leaks into the produced URL or intro text.
   */
  private applySourceJsVars(analyzer: AnalyzeRule, source: BookSource,
    contextValues: Record<string, string>): void {
    analyzer.setJsVar('source.key', source.bookSourceUrl || '');
    analyzer.setJsVar('source.bookSourceUrl', source.bookSourceUrl || '');
    analyzer.setJsVar('source.bookSourceName', source.bookSourceName || '');
    analyzer.setJsVar('source.bookSourceGroup', source.bookSourceGroup || '');
    analyzer.setJsVar('source.bookSourceComment', source.bookSourceComment || '');
    analyzer.setJsVar('source.variable', source.variable || '');
    const runtime = this.loginRuntimeSourceState(source.loginInfo || '');
    for (const key of Object.keys(runtime)) analyzer.setJsVar(`source.${key}`, runtime[key]);
    for (const key of Object.keys(contextValues)) analyzer.setJsVar(key, contextValues[key] || '');
  }

  // Called once per item; a catalog batch would otherwise re-parse the same loginInfo thousands of times.
  private loginRuntimeSourceState(raw: string): Record<string, string> {
    if (this.loginRuntimeStateRaw !== raw) {
      this.loginRuntimeState = this.parseLoginRuntimeSourceState(raw);
      this.loginRuntimeStateRaw = raw;
    }
    return this.loginRuntimeState;
  }

  private parseLoginRuntimeSourceState(raw: string): Record<string, string> {
    const result: Record<string, string> = {};
    try {
      const loginInfo = JSON.parse(raw || '{}') as Record<string, Object>;
      let runtime = loginInfo['__legadoHarmonyRuntime'];
      if (typeof runtime === 'string') runtime = JSON.parse(runtime) as Object;
      if (!runtime || typeof runtime !== 'object' || Array.isArray(runtime)) return result;
      const state = (runtime as Record<string, Object>)['source'];
      if (!state || typeof state !== 'object' || Array.isArray(state)) return result;
      for (const key of Object.keys(state as Record<string, Object>)) {
        result[key] = String((state as Record<string, Object>)[key] ?? '');
      }
    } catch (_) {
    }
    return result;
  }

  /** Same keys with the same values. Values seeded from one record are the same string instances, so equal is cheap. */
  private static sameRecord(a: Record<string, string>, b: Record<string, string>): boolean {
    const keys = Object.keys(a);
    if (keys.length !== Object.keys(b).length) return false;
    for (const key of keys) {
      if (!Object.prototype.hasOwnProperty.call(b, key) || a[key] !== b[key]) return false;
    }
    return true;
  }

  private throwIfDeadlineExceeded(deadlineAt: number, stage: string): void {
    if (Date.now() > deadlineAt) throw new Error(`${stage || '规则'}解析超过时间预算`);
  }

  private registerToken(ownerId: string, token: CooperativeCancellationToken): void {
    if (!ownerId) return;
    const tokens = this.activeTokens[ownerId] || [];
    tokens.push(token);
    this.activeTokens[ownerId] = tokens;
  }

  private unregisterToken(ownerId: string, token: CooperativeCancellationToken): void {
    if (!ownerId) return;
    const tokens = this.activeTokens[ownerId] || [];
    this.activeTokens[ownerId] = tokens.filter((item: CooperativeCancellationToken): boolean => item !== token);
    if (this.activeTokens[ownerId].length === 0) delete this.activeTokens[ownerId];
  }
}
