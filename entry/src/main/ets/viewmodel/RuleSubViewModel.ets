/**
 * 规则订阅管理页状态容器。
 *
 * 逐项对齐上游 `ui/rss/subscription/RuleSubViewModel.kt`（148 行，全文）：
 *   - 上游 `uiState` 由 `combine(searchKey, isSearch, selectedIds, editingRule,
 *     repository.observeAll())` 合成，过滤条件是「搜索态且关键词非空时，按
 *     `name` 或 `url` 忽略大小写包含」—— 本地 `rebuild()` 逐条照搬；
 *   - `ToggleSearch(false)` 顺带清搜索词（上游 `:68-71`）；
 *   - `SelectAll` 取**当前过滤后**列表的 id（上游 `:76` 用 `uiState.value.items`），
 *     `InvertSelection` 是「全量减当前选中」（上游 `:77-80`）；
 *   - `ResetOrder` 把 `all()` 读出来的每条 `customOrder` 改成 `index + 1` 再整批写回
 *     （上游 `:88-92`）；
 *   - `Add` 新建时 `customOrder = 当前列表条数 + 1`（上游 `:94`）；
 *   - `Save` 先 `findByUrl` 查重，命中且不是自己就发「此 URL 已订阅（旧名字）」并中止
 *     （上游 `:101-115`）；否则写入并关闭编辑器。
 *
 * **三处平台适配**：
 * 1. **`observeAll(): Flow` → `reload()`**。本地关系库没有可订阅的 Flow，改为「每次写操作
 *    完成后重读全表」，页面在 `aboutToAppear` / `onPageShow` 里调 `reload()`。
 * 2. **`viewModelScope.launch(IO)` → `async` 方法**。`BaseViewModel.execute` 已经提供了
 *    「异常进 AppLog、不吞掉调用方」的语义，容器内所有写操作都走它。
 * 3. **仓储是「整表写回」**。上游 `RuleSubscriptionRepository.insert/delete/update` 是
 *    Room 单条语句；本地 `RuleSubRepository.save(context, rules)` 是 DELETE + 逐行
 *    INSERT OR REPLACE，所以本容器把单条操作展开成「读全表 → 改 → 写回」。
 *    并发安全由仓储内部的 `saveQueue` 串行化保证，容器不再另加锁。
 */
import { Context } from '@kit.AbilityKit';
import { RuleSub } from '../model/RuleSub';
import { RuleSubDao } from '../data/dao/RuleSubDao';
import { RuleSubRepository } from '../data/repository/RuleSubRepository';
import { appContainer } from '../di/AppContainer';
import { BaseViewModel } from './BaseViewModel';
import {
  RULE_SUB_MESSAGE_URL_ALREADY, RuleSubEffect, RuleSubIntent, RuleSubUiState,
  emptyRuleSubUiState, ruleSubEffectOpenRule, ruleSubEffectShowMessage
} from '../domain/contract/RuleSubContract';

/** 逐字段复制；接口是纯数据结构，避免状态快照与调用方共享引用。 */
function copyRule(rule: RuleSub): RuleSub {
  return {
    id: rule.id,
    name: rule.name,
    url: rule.url,
    type: rule.type,
    customOrder: rule.customOrder,
    autoUpdate: rule.autoUpdate,
    update: rule.update
  };
}

function copyRules(rules: RuleSub[]): RuleSub[] {
  return rules.map((rule: RuleSub): RuleSub => copyRule(rule));
}

export class RuleSubViewModel extends BaseViewModel {

  private state: RuleSubUiState = emptyRuleSubUiState();
  private stateSink: ((state: RuleSubUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RuleSubEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  /** 全量数据（上游 `repository.observeAll()` 的最新值）。 */
  private allRules: RuleSub[] = [];
  private initialized: boolean = false;

  private repository(): RuleSubRepository {
    return appContainer().ruleSub;
  }

  bindStateSink(sink: (state: RuleSubUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RuleSubEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RuleSubUiState {
    return this.snapshot();
  }

  /** 首次进来读一次全表；幂等。 */
  initialize(context: Context): void {
    this.contextValue = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.reload();
  }

  /** 上游 `observeAll()` 的等价物：重读全表并重算过滤结果。 */
  reload(): void {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    this.execute<void>(async (): Promise<void> => {
      this.allRules = await this.repository().load(context);
      this.rebuild();
    });
  }

  override dispose(): void {
    super.dispose();
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.contextValue = undefined;
    this.allRules = [];
  }

  /** 上游 `onIntent` 14 支。 */
  onIntent(intent: RuleSubIntent): void {
    if (this.isDisposed()) {
      return;
    }
    switch (intent.kind) {
      case 'ToggleSearch':
        this.state.interaction.isSearchMode = intent.boolValue;
        // 上游 `:70`：关掉搜索态时清空搜索词。
        if (!intent.boolValue) {
          this.state.searchKey = '';
        }
        this.rebuild();
        break;
      case 'Search':
        this.state.searchKey = intent.textValue;
        this.rebuild();
        break;
      case 'ToggleSelection':
        if (intent.rule !== undefined) {
          this.toggleSelection(intent.rule.id);
        }
        break;
      case 'SelectAll':
        this.selectAll();
        break;
      case 'InvertSelection':
        this.invertSelection();
        break;
      case 'ClearSelection':
        this.state.selectedIds = [];
        this.publish();
        break;
      case 'DeleteSelected':
        this.deleteSelected();
        break;
      case 'Delete':
        if (intent.rule !== undefined) {
          this.deleteRule(intent.rule);
        }
        break;
      case 'ResetOrder':
        this.resetOrder();
        break;
      case 'Add':
        this.addRule();
        break;
      case 'Edit':
        if (intent.rule !== undefined) {
          this.state.editingRule = copyRule(intent.rule);
          this.publish();
        }
        break;
      case 'DismissEditor':
        this.state.editingRule = undefined;
        this.publish();
        break;
      case 'Save':
        if (intent.rule !== undefined) {
          this.saveRule(intent.rule);
        }
        break;
      case 'Open':
        if (intent.rule !== undefined) {
          this.emit(ruleSubEffectOpenRule(copyRule(intent.rule)));
        }
        break;
      default:
        break;
    }
  }

  // ---- 选中集合 ----

  private toggleSelection(id: number): void {
    const key: string = `${id}`;
    const next: string[] = [];
    let removed: boolean = false;
    this.state.selectedIds.forEach((item: string): void => {
      if (item === key) {
        removed = true;
      } else {
        next.push(item);
      }
    });
    if (!removed) {
      next.push(key);
    }
    this.state.selectedIds = next;
    this.publish();
  }

  /** 上游 `:76`：全选的是**过滤后**列表的 id，不是全量。 */
  private selectAll(): void {
    this.state.selectedIds = this.state.items.map((rule: RuleSub): string => `${rule.id}`);
    this.publish();
  }

  /** 上游 `:77-80`：`all - selected`，其中 `all` 也是过滤后列表。 */
  private invertSelection(): void {
    const selected: Set<string> = new Set<string>(this.state.selectedIds);
    const next: string[] = [];
    this.state.items.forEach((rule: RuleSub): void => {
      const key: string = `${rule.id}`;
      if (!selected.has(key)) {
        next.push(key);
      }
    });
    this.state.selectedIds = next;
    this.publish();
  }

  // ---- 写操作 ----

  /** 上游 `:82-86`：删掉当前过滤列表里被选中的那些，然后清空选中。 */
  private deleteSelected(): void {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    const selected: Set<string> = new Set<string>(this.state.selectedIds);
    const targets: RuleSub[] = this.state.items
      .filter((rule: RuleSub): boolean => selected.has(`${rule.id}`));
    if (targets.length === 0) {
      this.state.selectedIds = [];
      this.publish();
      return;
    }
    this.execute<void>(async (): Promise<void> => {
      const remaining: RuleSub[] = await this.removeFromAll(targets);
      await this.repository().save(context, remaining);
      this.allRules = copyRules(remaining);
      this.state.selectedIds = [];
      this.rebuild();
    });
  }

  /** 上游 `:87`：单条删除。 */
  private deleteRule(rule: RuleSub): void {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    this.execute<void>(async (): Promise<void> => {
      const remaining: RuleSub[] = await this.removeFromAll([rule]);
      await this.repository().save(context, remaining);
      this.allRules = copyRules(remaining);
      this.rebuild();
    });
  }

  /** 从 `allRules` 里剔除指定主键；返回新数组，不改缓存引用。 */
  private async removeFromAll(targets: RuleSub[]): Promise<RuleSub[]> {
    const keys: Set<string> = new Set<string>();
    targets.forEach((rule: RuleSub): void => {
      keys.add(`${rule.id}`);
    });
    return this.allRules.filter((rule: RuleSub): boolean => !keys.has(`${rule.id}`));
  }

  /** 上游 `:88-92`：把 `customOrder` 重排成 1..n 后整批写回。 */
  private resetOrder(): void {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    this.execute<void>(async (): Promise<void> => {
      const rules: RuleSub[] = copyRules(await this.repository().load(context));
      rules.forEach((rule: RuleSub, index: number): void => {
        rule.customOrder = index + 1;
      });
      await this.repository().save(context, rules);
      this.allRules = copyRules(rules);
      this.rebuild();
    });
  }

  /** 上游 `:94`：新建一条空白规则，`customOrder` 接在当前列表末尾。 */
  private addRule(): void {
    const next: RuleSub = {
      id: Date.now(),
      name: '',
      url: '',
      type: 0,
      customOrder: this.state.items.length + 1,
      autoUpdate: false,
      update: Date.now()
    };
    this.state.editingRule = next;
    this.publish();
  }

  /**
   * 上游 `:101-115`：先按 URL 查重。
   *
   * 上游 `repository.findByUrl(rule.url)` 走 `RuleSubDao.findByUrl`；本地同一个 DAO 方法在
   * `data/dao/RuleSubDao.ets:72`，签名 `(context, url)`。命中且主键不同 → 提示并中止。
   */
  private saveRule(rule: RuleSub): void {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    this.execute<void>(async (): Promise<void> => {
      const existing: RuleSub | undefined = await RuleSubDao.findByUrl(context, rule.url);
      if (existing !== undefined && existing.id !== rule.id) {
        this.emit(ruleSubEffectShowMessage(`${RULE_SUB_MESSAGE_URL_ALREADY}(${existing.name})`));
        return;
      }
      const next: RuleSub[] = copyRules(this.allRules);
      const index: number = next.findIndex((item: RuleSub): boolean => item.id === rule.id);
      if (index >= 0) {
        next[index] = copyRule(rule);
      } else {
        next.push(copyRule(rule));
      }
      await this.repository().save(context, next);
      this.allRules = next;
      // 上游 `:113`：保存成功后关闭编辑器。
      this.state.editingRule = undefined;
      this.rebuild();
    });
  }

  // ---- 状态合成 ----

  /**
   * 上游 `combine(...)` 的过滤部分：搜索态且关键词非空时，按 `name` 或 `url`
   * 忽略大小写包含过滤；否则原样。
   */
  private rebuild(): void {
    const searching: boolean = this.state.interaction.isSearchMode;
    const query: string = this.state.searchKey;
    let filtered: RuleSub[] = copyRules(this.allRules);
    if (searching && query.length > 0) {
      const lowered: string = query.toLowerCase();
      filtered = filtered.filter((rule: RuleSub): boolean =>
        rule.name.toLowerCase().indexOf(lowered) >= 0 ||
        rule.url.toLowerCase().indexOf(lowered) >= 0);
    }
    this.state.items = filtered;
    this.publish();
  }

  private snapshot(): RuleSubUiState {
    return {
      items: copyRules(this.state.items),
      selectedIds: this.state.selectedIds.slice(),
      searchKey: this.state.searchKey,
      interaction: {
        isSearchMode: this.state.interaction.isSearchMode,
        isUploading: this.state.interaction.isUploading,
        isLoading: this.state.interaction.isLoading
      },
      editingRule: this.state.editingRule !== undefined ? copyRule(this.state.editingRule) : undefined
    };
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: RuleSubEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
