/**
 * 目录规则预览页状态容器。
 *
 * 逐项对齐上游 `ui/book/toc/rule/preview/TxtTocRulePreviewViewModel.kt`（273 行，全文）：
 *   - `loadRules`：先铺 `totalCount = -1` 占位（`book == null` 时全 0），推一次
 *     `loading = false + rules + currentRule + selectedRule = currentRule`，再起后台逐条算；
 *   - `computeChaptersLazy`：起算前先取消上一轮（上游 `lazyComputeJob?.cancel()`），
 *     算完一次性 replace；
 *   - `computePreview`：正则编译失败按 0 章（上游 `PatternSyntaxException` → `totalCount = 0`）；
 *   - `saveRuleAndRefresh`：空白 → toast `cannot_empty`、编译失败 → toast `invalid_format`，
 *     两条都**先关编辑面板**；落库后只重算被改这条并把面板切到它；其余未算出的重起算。
 *
 * 三处本地适配，都在代码处注明：
 *   1. **扫描放到 taskpool**。上游 `analyzeWithPattern` 在主线程协程里逐条扫全书；本地
 *      一本 3MB 的书 × 27 条规则会触发 THREAD_BLOCK_6S，所以整批交给
 *      `data/TocRulePreviewEngine`（worker 自己读文件解码，正文不进任务参数）。
 *      取消语义用 `scanSeq` 序号 + `TocRulePreviewEngine.cancelActive()` 表达，与上游
 *      `lazyComputeJob?.cancel()` + `ensureActive()` 等价。
 *   2. **收 Book 对象而不是 bookUrl**。上游只有 bookUrl，所以 `loadRules` 里再
 *      `bookRepository.getBook(bookUrl)` 查一次库；本地页面持有书架同一行的 `Book`
 *      对象，直接收进来省一次查询，语义相同。
 *   3. **分卷正则的校验**。上游 `saveRuleAndRefresh` 只校验 name / chapterRule；
 *      本地仓储 `TxtTocRuleRepository.save` 会额外拒绝非法分卷正则并抛错，这里 catch
 *      后原样提示，不静默吞掉。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { Book } from '../model/Book';
import { TxtTocRule } from '../model/TxtTocRule';
import { TocRulePreviewEngine, TocRulePreviewCount } from '../data/model/TocRulePreviewEngine';
import { appContainer } from '../di/AppContainer';
import {
  TocRulePreviewItem,
  TxtTocRulePreviewEffect,
  TxtTocRulePreviewIntent,
  TxtTocRulePreviewSheet,
  TxtTocRulePreviewUiState,
  emptyTxtTocRulePreviewUiState,
  tocRulePreviewItem,
  txtTocRulePreviewEffectApplyRule,
  txtTocRulePreviewEffectOpenManagePage,
  txtTocRulePreviewEffectShowToast,
  txtTocRulePreviewSheetChapterList
} from '../domain/contract/TxtTocRulePreviewContract';

/** 上游 `R.string.cannot_empty`（`values-zh-rCN/strings.xml:751`）。 */
const MESSAGE_CANNOT_EMPTY: string = '输入不能为空';
/** 上游 `R.string.invalid_format`（`values-zh-rCN/strings.xml:1223`）。 */
const MESSAGE_INVALID_FORMAT: string = '格式不正确';
/** 扫描结果条数与规则条数对不上时的提示（内部错误，不静默显示成 0 章）。 */
const MESSAGE_SCAN_FAILED: string = '目录规则预览扫描失败，章数未统计';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class TxtTocRulePreviewUiStateModel implements TxtTocRulePreviewUiState {
  loading: boolean = true;
  rules: TocRulePreviewItem[] = [];
  currentRule: string = '';
  selectedRule: string = '';
  activeSheet: TxtTocRulePreviewSheet | undefined = undefined;
  isGridLayout: boolean = true;
  editingRule: TxtTocRule | undefined = undefined;
  searchQuery: string = '';
  showSearch: boolean = false;

  constructor(state?: TxtTocRulePreviewUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.rules = TxtTocRulePreviewUiStateModel.copyItems(state.rules);
      this.currentRule = state.currentRule;
      this.selectedRule = state.selectedRule;
      this.activeSheet = TxtTocRulePreviewUiStateModel.copySheet(state.activeSheet);
      this.isGridLayout = state.isGridLayout;
      this.editingRule = state.editingRule !== undefined
        ? TxtTocRulePreviewUiStateModel.copyRule(state.editingRule) : undefined;
      this.searchQuery = state.searchQuery;
      this.showSearch = state.showSearch;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用（`chapters` 数组尤其不能同引用）。 */
  clone(): TxtTocRulePreviewUiStateModel {
    return new TxtTocRulePreviewUiStateModel(this);
  }

  static copyRule(rule: TxtTocRule): TxtTocRule {
    return {
      id: rule.id,
      name: rule.name,
      chapterRule: rule.chapterRule,
      volumeRule: rule.volumeRule,
      example: rule.example,
      serialNumber: rule.serialNumber,
      enable: rule.enable
    };
  }

  static copyItem(item: TocRulePreviewItem): TocRulePreviewItem {
    return {
      rule: TxtTocRulePreviewUiStateModel.copyRule(item.rule),
      chapterCount: item.chapterCount,
      totalCount: item.totalCount,
      chapters: item.chapters.slice()
    };
  }

  static copyItems(items: TocRulePreviewItem[]): TocRulePreviewItem[] {
    return items.map((item: TocRulePreviewItem): TocRulePreviewItem =>
      TxtTocRulePreviewUiStateModel.copyItem(item));
  }

  static copySheet(sheet: TxtTocRulePreviewSheet | undefined): TxtTocRulePreviewSheet | undefined {
    if (sheet === undefined) {
      return undefined;
    }
    return {
      kind: sheet.kind,
      item: sheet.item !== undefined ? TxtTocRulePreviewUiStateModel.copyItem(sheet.item) : undefined
    };
  }
}

export class TxtTocRulePreviewViewModel {

  private state: TxtTocRulePreviewUiStateModel =
    new TxtTocRulePreviewUiStateModel(emptyTxtTocRulePreviewUiState());
  private stateSink: ((state: TxtTocRulePreviewUiState) => void) | undefined = undefined;
  private effectSink: ((effect: TxtTocRulePreviewEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private book: Book | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：保存规则这类写库动作按调用顺序执行。 */
  private taskChain: Promise<void> = Promise.resolve();
  /**
   * 扫描轮次序号。上游 `computeChaptersLazy` 先 `lazyComputeJob?.cancel()` 再起新协程，
   * 被取消的旧协程即使算完也不写回（`ensureActive()` 抛）。本地是 taskpool 批量扫，
   * 用序号做同样的事：await 回来序号变了就丢弃结果。
   */
  private scanSeq: number = 0;

  bindStateSink(sink: (state: TxtTocRulePreviewUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: TxtTocRulePreviewEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): TxtTocRulePreviewUiState {
    return this.snapshot();
  }

  /**
   * 幂等初始化：首次进来按上游 `init(bookUrl, currentTocRegex)` 拉一次全量。
   *
   * `currentTocRegex` 为 `undefined` 时上游回退 `book?.tocUrl ?: ""`；本地页面把
   * 「书里已固定的正则」按 `tocRule ?? tocUrl ?? ''` 算好再传，两级回退已在调用方完成。
   */
  initialize(context: Context, book: Book, currentTocRegex: string): void {
    this.contextValue = context;
    this.book = book;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue(async (): Promise<void> => {
      await this.loadRules(book, currentTocRegex);
    });
  }

  dispose(): void {
    this.disposed = true;
    // 上游 `viewModelScope` 销毁会取消 `lazyComputeJob`；这里同样把 worker 任务停掉，
    // 否则页面已退出还在扫整本书。
    this.scanSeq += 1;
    TocRulePreviewEngine.cancelActive();
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.contextValue = undefined;
    this.book = undefined;
  }

  // ---- 上游 `onIntent` 11 支 ----

  onIntent(intent: TxtTocRulePreviewIntent): void {
    if (this.disposed) {
      return;
    }
    switch (intent.kind) {
      case 'SelectRule':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.selectedRule = intent.textValue;
        });
        break;
      case 'ShowChapterList':
        if (intent.item !== undefined) {
          const item: TocRulePreviewItem = intent.item;
          this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
            state.activeSheet = txtTocRulePreviewSheetChapterList(item);
          });
        }
        break;
      case 'DismissSheet':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.activeSheet = undefined;
        });
        break;
      case 'ToggleLayout':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.isGridLayout = !state.isGridLayout;
        });
        break;
      case 'OpenManagePage':
        this.emit(txtTocRulePreviewEffectOpenManagePage());
        break;
      case 'EditRule':
        if (intent.rule !== undefined) {
          const rule: TxtTocRule = intent.rule;
          // 上游 `it.copy(activeSheet = null, editingRule = intent.rule)`：两个面板不同时存在。
          this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
            state.activeSheet = undefined;
            state.editingRule = TxtTocRulePreviewUiStateModel.copyRule(rule);
          });
        }
        break;
      case 'DismissEditDialog':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.editingRule = undefined;
        });
        break;
      case 'SaveRule':
        if (intent.rule !== undefined) {
          const rule: TxtTocRule = intent.rule;
          this.enqueue(async (): Promise<void> => {
            await this.saveRuleAndRefresh(rule);
          });
        }
        break;
      case 'ToggleSearch':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          // 上游 `searchQuery = if (it.showSearch) "" else it.searchQuery`：关闭时清空搜索词。
          const wasOpen: boolean = state.showSearch;
          state.showSearch = !wasOpen;
          if (wasOpen) {
            state.searchQuery = '';
          }
        });
        break;
      case 'UpdateSearchQuery':
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.searchQuery = intent.textValue;
        });
        break;
      case 'ApplyRule':
        if (this.state.selectedRule.length > 0) {
          this.emit(txtTocRulePreviewEffectApplyRule(this.state.selectedRule));
        }
        break;
      default:
        break;
    }
  }

  // ---- 上游 `loadRules` ----

  private async loadRules(book: Book, currentTocRegex: string): Promise<void> {
    if (this.disposed) {
      return;
    }
    this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
      state.loading = true;
    });
    // 上游 `currentTocRegex ?: book?.tocUrl ?: ""`。
    const currentRule: string = currentTocRegex.length > 0 ? currentTocRegex : (book.tocUrl ?? '');
    const allRules: TxtTocRule[] = await this.getAllRules();
    // 上游 `totalCount = if (book != null) -1 else 0`：本地用「有没有可读正文」作等价条件
    // —— 书存在但没有 contentPath 时同样算不出章数。
    const contentPath: string = book.contentPath ?? '';
    const placeholderCount: number = contentPath.length > 0 ? -1 : 0;
    const items: TocRulePreviewItem[] = allRules.map((rule: TxtTocRule): TocRulePreviewItem => {
      const item: TocRulePreviewItem = tocRulePreviewItem(rule);
      item.totalCount = placeholderCount;
      return item;
    });
    if (this.disposed) {
      return;
    }
    this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
      state.loading = false;
      state.rules = items;
      state.currentRule = currentRule;
      state.selectedRule = currentRule;
    });
    if (contentPath.length > 0) {
      // 不 await：上游 `computeChaptersLazy` 也是起协程就返回，界面先画占位圈。
      this.computeChaptersLazy(book, allRules);
    }
  }

  // ---- 上游 `computeChaptersLazy` ----

  private computeChaptersLazy(book: Book, rules: TxtTocRule[]): void {
    const contentPath: string = book.contentPath ?? '';
    if (contentPath.length === 0 || rules.length === 0) {
      return;
    }
    // 上游 `lazyComputeJob?.cancel()`：取消上一轮再起新一轮。
    this.scanSeq += 1;
    const seq: number = this.scanSeq;
    TocRulePreviewEngine.cancelActive();
    const patterns: string[] = rules.map((rule: TxtTocRule): string => rule.chapterRule);
    const encoding: string = book.charset ?? 'utf-8';
    TocRulePreviewEngine.scan(contentPath, encoding, patterns).then(
      (counts: TocRulePreviewCount[]): void => {
        if (this.disposed || seq !== this.scanSeq) {
          return;
        }
        if (counts.length !== rules.length) {
          this.emit(txtTocRulePreviewEffectShowToast(MESSAGE_SCAN_FAILED));
          return;
        }
        this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
          state.rules = state.rules.map((existing: TocRulePreviewItem): TocRulePreviewItem => {
            const index: number = rules.findIndex((rule: TxtTocRule): boolean =>
              rule.id === existing.rule.id);
            if (index < 0) {
              return existing;
            }
            const count: TocRulePreviewCount | undefined = counts[index];
            const titles: string[] = count !== undefined ? count.chapterTitles : [];
            const next: TocRulePreviewItem = TxtTocRulePreviewUiStateModel.copyItem(existing);
            next.chapterCount = titles.length;
            next.totalCount = count !== undefined ? count.totalCount : 0;
            next.chapters = titles.slice();
            return next;
          });
        });
      }).catch((error: Error): void => {
        AppLog.put(`目录规则预览扫描失败\n${error.message}`, error);
        this.emit(txtTocRulePreviewEffectShowToast(MESSAGE_SCAN_FAILED));
      });
  }

  // ---- 上游 `computePreview`（单条，保存后重算用）----

  private async computePreview(book: Book, rule: TxtTocRule): Promise<TocRulePreviewItem> {
    const item: TocRulePreviewItem = tocRulePreviewItem(rule);
    const contentPath: string = book.contentPath ?? '';
    if (contentPath.length === 0) {
      return item;
    }
    // 上游 `Regex(chapterRule, MULTILINE)` 编译失败 → totalCount = 0。
    if (!appContainer().txtTocRule.isValidRegex(rule.chapterRule, 'm')) {
      item.totalCount = 0;
      return item;
    }
    const counts: TocRulePreviewCount[] = await TocRulePreviewEngine.scan(contentPath,
      book.charset ?? 'utf-8', [rule.chapterRule]);
    const count: TocRulePreviewCount | undefined = counts.length === 1 ? counts[0] : undefined;
    const titles: string[] = count !== undefined ? count.chapterTitles : [];
    item.chapterCount = titles.length;
    item.totalCount = count !== undefined ? count.totalCount : 0;
    item.chapters = titles.slice();
    return item;
  }

  // ---- 上游 `saveRuleAndRefresh` ----

  private async saveRuleAndRefresh(updatedRule: TxtTocRule): Promise<void> {
    if (this.disposed) {
      return;
    }
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      return;
    }
    // ① 名称与章节正则都不能为空。
    if (updatedRule.name.trim().length === 0 || updatedRule.chapterRule.trim().length === 0) {
      this.emit(txtTocRulePreviewEffectShowToast(MESSAGE_CANNOT_EMPTY));
      this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
        state.editingRule = undefined;
      });
      return;
    }
    // ② 章节正则要能编译。
    if (!appContainer().txtTocRule.isValidRegex(updatedRule.chapterRule, 'm')) {
      this.emit(txtTocRulePreviewEffectShowToast(MESSAGE_INVALID_FORMAT));
      this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
        state.editingRule = undefined;
      });
      return;
    }
    // ③ 落库。上游按 `findById` 是否存在决定 update / insert；本地 `save` 同 id 覆盖、
    //    否则追加，语义一致。仓储会额外拒绝非法分卷正则，这里把它的原话透出来。
    const previousRule: TxtTocRule | undefined =
      appContainer().txtTocRule.findById(updatedRule.id);
    try {
      await appContainer().txtTocRule.save(context, updatedRule);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`目录规则保存失败\n${message}`, error instanceof Error ? error : undefined);
      this.emit(txtTocRulePreviewEffectShowToast(message));
      this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
        state.editingRule = undefined;
      });
      return;
    }
    if (this.disposed) {
      return;
    }
    // ④ 取消挂起的扫描，避免和这里的重算抢同一批结果。
    this.scanSeq += 1;
    TocRulePreviewEngine.cancelActive();
    const book: Book | undefined = this.book;
    const currentRules: TocRulePreviewItem[] = this.state.rules.slice();
    const index: number = currentRules.findIndex((item: TocRulePreviewItem): boolean =>
      item.rule.id === updatedRule.id);
    if (index < 0 || book === undefined) {
      this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
        state.editingRule = undefined;
      });
      return;
    }
    const refreshed: TocRulePreviewItem = await this.computePreview(book, updatedRule);
    if (this.disposed) {
      return;
    }
    const nextRules: TocRulePreviewItem[] = currentRules.slice();
    nextRules[index] = refreshed;
    // 上游 `selectedRule = if (it.selectedRule == existing?.chapterRule) updatedRule.chapterRule else it.selectedRule`。
    const previousRegex: string = previousRule !== undefined ? previousRule.chapterRule : '';
    this.mutate((state: TxtTocRulePreviewUiStateModel): void => {
      state.rules = nextRules;
      if (state.selectedRule === previousRegex) {
        state.selectedRule = updatedRule.chapterRule;
      }
      state.activeSheet = txtTocRulePreviewSheetChapterList(
        TxtTocRulePreviewUiStateModel.copyItem(refreshed));
      state.editingRule = undefined;
    });
    // ⑤ 其余还没算出的规则重新起算。
    const remaining: TocRulePreviewItem[] = nextRules.filter(
      (item: TocRulePreviewItem): boolean => item.totalCount < 0);
    if (remaining.length > 0) {
      this.computeChaptersLazy(book, remaining.map((item: TocRulePreviewItem): TxtTocRule => item.rule));
    }
  }

  // ---- 上游 `getAllRules` ----

  private async getAllRules(): Promise<TxtTocRule[]> {
    const context: Context | undefined = this.contextValue;
    if (context === undefined) {
      return [];
    }
    let rules: TxtTocRule[] = appContainer().txtTocRule.getAll();
    // 上游 `if (repository.count() == 0) { insert(DefaultData.txtTocRules) }`；
    // 本地 `load` 在读到空表时会灌内置规则，所以直接调 load 即可。
    if (rules.length === 0) {
      await appContainer().txtTocRule.load(context);
      rules = appContainer().txtTocRule.getAll();
    }
    return rules
      .filter((rule: TxtTocRule): boolean => rule.chapterRule.trim().length > 0)
      .sort((left: TxtTocRule, right: TxtTocRule): number => left.serialNumber - right.serialNumber);
  }

  // ---- 基础设施 ----

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`目录规则预览页动作失败\n${error.message}`, error);
    });
  }

  private snapshot(): TxtTocRulePreviewUiState {
    return this.state.clone();
  }

  private mutate(change: (state: TxtTocRulePreviewUiStateModel) => void): void {
    const next: TxtTocRulePreviewUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: TxtTocRulePreviewEffect): void {
    if (this.disposed) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
