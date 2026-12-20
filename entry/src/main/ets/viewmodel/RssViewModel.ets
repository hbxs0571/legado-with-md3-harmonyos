/**
 * RSS 首页（订阅页）状态容器。
 *
 * 逐项对齐上游 `ui/main/rss/RssViewModel.kt`（260 行全文）：
 *   - 上游用 `combine(searchKeyFlow, groupFlow).flatMapLatest { getEnabledSources(...) }`
 *     派生 items，用 `getEnabledGroups()` 派生 groups；本地没有 Flow，改成
 *     「初始化取一次 + 每次写操作/意图后 `reload()` 重取」——语义等价（取到的都是
 *     同一份启用源），只是少了上游的增量推送。
 *   - `search(key)`：写 searchKey 并把 isSearch 置为 `key.isNotEmpty()`。
 *   - `setGroup(group)`：同时清空 searchKey 与 isSearch。
 *   - `toggleSearchVisible(visible)`：关闭时清空 searchKey；打开时保留原 searchKey。
 *   - `openSource`：非单篇源直接发 OpenSort / OpenRead；单篇源走 `resolveSingleUrl`
 *     并以 10 秒超时（上游 `timeout(10000)`）兜底。
 *   - `resolveSingleUrl`：`sortUrl` 以 `<js>` 或 `@js:` 开头时取脚本串求值，
 *     非空则替换；含 `::` 取 `split("::")[1]`，否则原样；sortUrl 为空返回 sourceUrl。
 */
import { BookSourceScriptRunner } from '@legado/sourceengine';
import { RssSource } from '../model/RssSource';
import { RssSourceRepository } from '../data/repository/RssSourceRepository';
import { RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { AppLog } from '../lib/AppLog';
import {
  RssEffect,
  RssIntent,
  RssUiState,
  emptyRssEffect,
  emptyRssUiState,
  rssEffectLogin,
  rssEffectOpenExternalUrl,
  rssEffectOpenFavorites,
  rssEffectOpenRead,
  rssEffectOpenRuleSub,
  rssEffectOpenSort,
  rssEffectOpenSourceEdit,
  rssEffectOpenSourceManage,
  rssEffectShowMessage
} from '../domain/contract/RssContract';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class RssUiStateModel implements RssUiState {
  items: RssSource[] = [];
  selectedIds: string[] = [];
  searchKey: string = '';
  isSearch: boolean = false;
  isLoading: boolean = false;
  groups: string[] = [];
  group: string = '';

  constructor(state?: RssUiState) {
    if (state !== undefined) {
      this.items = state.items.map((source: RssSource) => RssUiStateModel.copySource(source));
      this.selectedIds = state.selectedIds.slice();
      this.searchKey = state.searchKey;
      this.isSearch = state.isSearch;
      this.isLoading = state.isLoading;
      this.groups = state.groups.slice();
      this.group = state.group;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用，否则界面看到的是同一份可变数组。 */
  clone(): RssUiStateModel {
    return new RssUiStateModel(this);
  }

  /**
   * 逐字段复制订阅源（45 列，与 RssSourceRepository.copyRule 同口径）。
   * ArkTS 不能用对象展开语法，必须写全，漏一个会在写回时被写成列默认值。
   */
  static copySource(rule: RssSource): RssSource {
    return {
      sourceUrl: rule.sourceUrl,
      sourceName: rule.sourceName,
      sourceIcon: rule.sourceIcon,
      sourceGroup: rule.sourceGroup,
      sourceComment: rule.sourceComment,
      enabled: rule.enabled,
      variableComment: rule.variableComment,
      jsLib: rule.jsLib,
      enabledCookieJar: rule.enabledCookieJar,
      concurrentRate: rule.concurrentRate,
      header: rule.header,
      loginUrl: rule.loginUrl,
      loginUi: rule.loginUi,
      loginCheckJs: rule.loginCheckJs,
      coverDecodeJs: rule.coverDecodeJs,
      sortUrl: rule.sortUrl,
      singleUrl: rule.singleUrl,
      articleStyle: rule.articleStyle,
      ruleArticles: rule.ruleArticles,
      ruleNextPage: rule.ruleNextPage,
      ruleTitle: rule.ruleTitle,
      rulePubDate: rule.rulePubDate,
      ruleDescription: rule.ruleDescription,
      ruleImage: rule.ruleImage,
      ruleLink: rule.ruleLink,
      ruleContent: rule.ruleContent,
      contentWhitelist: rule.contentWhitelist,
      contentBlacklist: rule.contentBlacklist,
      shouldOverrideUrlLoading: rule.shouldOverrideUrlLoading,
      style: rule.style,
      enableJs: rule.enableJs,
      loadWithBaseUrl: rule.loadWithBaseUrl,
      injectJs: rule.injectJs,
      preloadJs: rule.preloadJs,
      startHtml: rule.startHtml,
      startStyle: rule.startStyle,
      startJs: rule.startJs,
      showWebLog: rule.showWebLog,
      lastUpdateTime: rule.lastUpdateTime,
      customOrder: rule.customOrder,
      type: rule.type,
      preload: rule.preload,
      cacheFirst: rule.cacheFirst,
      searchUrl: rule.searchUrl,
      redirectPolicy: rule.redirectPolicy
    };
  }
}

export class RssViewModel {
  private state: RssUiStateModel = new RssUiStateModel(emptyRssUiState());
  private stateSink: ((state: RssUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RssEffect) => void) | undefined = undefined;
  private repository: RssSourceRepository | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免「连点两次删除」并发写。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: RssUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化；重复调用只补一次重取（对应上游页面重新订阅）。 */
  initialize(context: Context, repository: RssSourceRepository): void {
    this.contextValue = context;
    this.repository = repository;
    if (this.initialized) {
      this.enqueue(async (): Promise<void> => {
        await this.reload();
      });
      return;
    }
    this.initialized = true;
    // 上游 init 先置 isLoading = true，再发起取数。
    this.mutate((): void => {
      this.state.isLoading = true;
    });
    this.enqueue(async (): Promise<void> => {
      await this.reload();
    });
  }

  /** 供界面在重新进入页面时刷新（对应上游 `WhileSubscribed` 的重新订阅）。 */
  refresh(): void {
    this.enqueue(async (): Promise<void> => {
      await this.reload();
    });
  }

  onIntent(intent: RssIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.applyIntent(intent);
    });
  }

  private async applyIntent(intent: RssIntent): Promise<void> {
    switch (intent.kind) {
      case 'Search': {
        this.search(intent.textValue);
        await this.reload();
        break;
      }
      case 'ToggleSearch': {
        this.toggleSearchVisible(intent.enabled);
        await this.reload();
        break;
      }
      case 'SetGroup': {
        this.setGroup(intent.textValue);
        await this.reload();
        break;
      }
      case 'OpenSource': {
        if (intent.source !== undefined) {
          await this.openSource(intent.source);
        }
        break;
      }
      case 'TopSource': {
        if (intent.source !== undefined) {
          await this.requireRepository().topSources(this.context(), [intent.source]);
          await this.reload();
        }
        break;
      }
      case 'EditSource': {
        if (intent.source !== undefined) {
          this.emit(rssEffectOpenSourceEdit(intent.source.sourceUrl));
        }
        break;
      }
      case 'DeleteSource': {
        if (intent.source !== undefined) {
          await this.requireRepository().deleteSources(this.context(), [intent.source]);
          await this.reload();
        }
        break;
      }
      case 'DisableSource': {
        if (intent.source !== undefined) {
          await this.requireRepository().disableSource(this.context(), intent.source);
          await this.reload();
        }
        break;
      }
      case 'Login': {
        if (intent.source !== undefined) {
          this.emit(rssEffectLogin(intent.source.sourceUrl));
        }
        break;
      }
      case 'OpenRuleSub': {
        this.emit(rssEffectOpenRuleSub());
        break;
      }
      case 'OpenFavorites': {
        this.emit(rssEffectOpenFavorites());
        break;
      }
      case 'OpenSourceManage': {
        this.emit(rssEffectOpenSourceManage());
        break;
      }
      default: {
        break;
      }
    }
  }

  /** 上游 `search(key)`：写 searchKeyFlow，isSearch 随 key 是否非空变化。 */
  private search(key: string): void {
    this.mutate((): void => {
      this.state.searchKey = key;
      this.state.isSearch = key.length > 0;
    });
  }

  /** 上游 `setGroup(group)`：切分组同时清空搜索词与 isSearch。 */
  private setGroup(group: string): void {
    this.mutate((): void => {
      this.state.group = group;
      this.state.searchKey = '';
      this.state.isSearch = false;
    });
  }

  /** 上游 `toggleSearchVisible(visible)`：关闭清空搜索词，打开保留原搜索词。 */
  private toggleSearchVisible(visible: boolean): void {
    this.mutate((): void => {
      this.state.isSearch = visible;
      if (!visible) {
        this.state.searchKey = '';
      }
    });
  }

  /**
   * 上游 `openSource(rssSource)`：
   * 非单篇源：startHtml 为空发 OpenSort，否则发 OpenRead(startPage = true)；
   * 单篇源：解析单篇 URL，以 `http` 开头发 OpenRead（origin 取解析后的 url），否则 OpenExternalUrl。
   */
  private async openSource(source: RssSource): Promise<void> {
    if (!source.singleUrl) {
      if (source.startHtml === undefined || source.startHtml === null || source.startHtml.trim().length === 0) {
        this.emit(rssEffectOpenSort(source.sourceUrl, '', ''));
      } else {
        this.emit(rssEffectOpenRead(source.sourceName, source.sourceUrl, '', '', true));
      }
      return;
    }
    try {
      const url: string = await RssViewModel.withTimeout(
        Promise.resolve(this.resolveSingleUrl(source)), 10000);
      if (url.toLowerCase().startsWith('http')) {
        this.emit(rssEffectOpenRead(source.sourceName, url, '', '', false));
      } else {
        this.emit(rssEffectOpenExternalUrl(url));
      }
    } catch (error) {
      const message: string = error instanceof Error && error.message.length > 0
        ? error.message
        : '打开订阅源失败';
      this.emit(rssEffectShowMessage(message));
    }
  }

  /** 上游 `resolveSingleUrl(rssSource)`，同步求值（本地脚本引擎同步执行）。 */
  private resolveSingleUrl(source: RssSource): string {
    let sortUrl: string = source.sortUrl === undefined || source.sortUrl === null ? '' : source.sortUrl;
    if (sortUrl.trim().length > 0) {
      const lower: string = sortUrl.toLowerCase();
      if (lower.startsWith('<js>') || lower.startsWith('@js:')) {
        const jsStr: string = sortUrl.startsWith('@')
          ? sortUrl.substring(4)
          : sortUrl.substring(4, sortUrl.lastIndexOf('<'));
        const result: string = this.evalScript(source, jsStr);
        if (result.trim().length > 0) {
          sortUrl = result;
        }
      }
      if (sortUrl.includes('::')) {
        const parts: string[] = sortUrl.split('::');
        return parts.length > 1 ? parts[1] : sortUrl;
      }
      return sortUrl;
    }
    return source.sourceUrl;
  }

  /** 上游 `rssSource.evalJS(jsStr)?.toString()`；本地走引擎的裸脚本入口。 */
  private evalScript(source: RssSource, script: string): string {
    if (script.trim().length === 0) {
      return '';
    }
    try {
      const rules = RssSourceRulesParser.fromSource(source);
      const engineSource = RssSourceRulesParser.toEngineSource(rules, '');
      return BookSourceScriptRunner.runRawScript(engineSource, script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 单篇源地址脚本求值失败：${source.sourceName}\n${message}`);
      return '';
    }
  }

  /** 上游 `timeout(10000)`：超时按失败处理，走 ShowMessage 兜底。 */
  private static withTimeout<T>(task: Promise<T>, timeoutMs: number): Promise<T> {
    return new Promise<T>((resolve, reject) => {
      let settled: boolean = false;
      const timer: number = setTimeout((): void => {
        if (!settled) {
          settled = true;
          reject(new Error('打开订阅源失败'));
        }
      }, timeoutMs);
      task.then((value: T): void => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          resolve(value);
        }
      }, (error: Error): void => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          reject(error);
        }
      });
    });
  }

  /**
   * 重算状态：对应上游 `initGroupData` + `initRssData` 两条派生链。
   *
   * 顺序照上游：先按当前 searchKey / group 取启用源（searchKey 非空优先），再取启用分组。
   */
  private async reload(): Promise<void> {
    if (this.disposed) {
      return;
    }
    try {
      const repository = this.requireRepository();
      const context = this.context();
      const items: RssSource[] = await repository.getEnabledSources(
        context, this.state.searchKey, this.state.group);
      const groups: string[] = await repository.getEnabledGroups(context);
      this.mutate((): void => {
        this.state.items = items;
        this.state.groups = groups;
        this.state.isLoading = false;
      });
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 首页加载失败：${message}`);
      // 上游 `.catch { _uiState.update { it.copy(isLoading = false) } }`：只清 loading，不动 items。
      this.mutate((): void => {
        this.state.isLoading = false;
      });
    }
  }

  private requireRepository(): RssSourceRepository {
    if (this.repository === undefined) {
      throw new Error('RssViewModel 尚未 initialize');
    }
    return this.repository;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('RssViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`RSS 首页操作失败：${error.message}`);
      });
  }

  private snapshot(): RssUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: RssEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 保持与其它容器同形的空效果入口（本地未用到，留给后续扩展）。 */
  notifyEmpty(): void {
    this.emit(emptyRssEffect());
  }
}
