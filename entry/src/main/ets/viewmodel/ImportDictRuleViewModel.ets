/**
 * 字典规则批量导入容器。
 *
 * 上游：`ui/association/ImportDictRuleViewModel.kt`（129 行）。
 *
 * 逐条对齐：
 *   - `importSource(text)`：`execute { importSourceAwait(text.trim()) }`，失败写
 *     `errorLiveData = "ImportError:${localizedMessage}"` 并 `AppLog.put`，成功走
 *     `comparisonSource()`。
 *   - `importSourceAwait(text)` 五分支：JSON 对象 / JSON 数组 / 绝对地址 / URI / 格式不对。
 *   - `importSourceUrl(url)`：`#requestWithoutUA` 后缀截掉 + UA 写 "null"。
 *   - `comparisonSource()`：逐条 `repository.findById(it.name)`，`checkSources` 记已有条目，
 *     `selectStatus.add(source == null)` —— **已存在的不勾选**。
 *   - `importSelect(finally)`：把勾选条目按序收集后落库，`onFinally` 回调关面板。
 *
 * 本地落库走 `DictRuleRepository.importRules`（同主键覆盖、其余新增，与上游
 * `repository.insert(*selectSource.toTypedArray())` 的 `@Insert(onConflict = REPLACE)`
 * 语义一致；差异是本地一次调用完成，不用逐条）。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { DictRule } from '../model/DictRule';
import { DictRuleRepository } from '../data/repository/DictRuleRepository';
import { ImportTextSource, ImportTextKind, WRONG_FORMAT } from '../data/model/ImportTextSource';
import {
  ImportCandidate,
  ImportRulesEffect,
  ImportRulesIntent,
  ImportRulesIntentKind,
  ImportRulesUiStateModel,
  importRulesEffectFailed,
  importRulesEffectImported,
  importRulesIsSelectAll
} from '../domain/contract/ImportRulesContract';

/** 上游 DictRule 的原始形状；字段全部可选，兼容缺省。 */
interface RawDictRule {
  name?: string;
  urlRule?: string;
  showRule?: string;
  enabled?: boolean;
  sortNumber?: number;
}

export class ImportDictRuleViewModel {
  private repository: DictRuleRepository;
  private context: Context | undefined;
  /** 已解析出的实体，与 `state.candidates` 同下标。 */
  private rules: DictRule[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();

  constructor(repository: DictRuleRepository) {
    this.repository = repository;
  }

  bindStateSink(sink: (state: ImportRulesUiStateModel) => void): void {
    this.notifyState = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: ImportRulesEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ImportRulesUiStateModel {
    return this.state.clone();
  }

  dispose(): void {
    this.notifyState = (_state: ImportRulesUiStateModel): void => {};
    this.notifyEffect = (_effect: ImportRulesEffect): void => {};
  }

  /**
   * 解析导入文本。对应上游 `onFragmentCreated` 里 `viewModel.importSource(source)`。
   * `context` 用于落库时打开数据库。
   */
  async importSource(context: Context, text: string): Promise<void> {
    this.context = context;
    await this.enqueue(async (): Promise<void> => {
      this.mutate((state: ImportRulesUiStateModel): void => {
        state.loading = true;
        state.errorMessage = '';
        state.successCount = 0;
        state.finished = false;
      });
      try {
        this.rules = [];
        await this.importSourceAwait(text.trim());
        await this.comparisonSource();
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`ImportError:${message}`, error instanceof Error ? error : undefined);
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.errorMessage = `ImportError:${message}`;
          state.loading = false;
          state.candidates = [];
          state.selected = [];
          state.successCount = 0;
        });
        this.notifyEffect(importRulesEffectFailed(`ImportError:${message}`));
      }
    });
  }

  onIntent(intent: ImportRulesIntent): void {
    switch (intent.kind) {
      case ImportRulesIntentKind.Toggle: {
        this.toggle(intent.index);
        break;
      }
      case ImportRulesIntentKind.ToggleAll: {
        this.toggleAll();
        break;
      }
      case ImportRulesIntentKind.Confirm: {
        this.confirm();
        break;
      }
      case ImportRulesIntentKind.Cancel: {
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.finished = true;
        });
        break;
      }
      default: {
        // SetGroupName / SetAddGroup 只有 ReplaceRule 与 RssSource 用，这里忽略。
        break;
      }
    }
  }

  /** 上游 `importSourceAwait`：五分支，顺序一致。 */
  private async importSourceAwait(text: string): Promise<void> {
    const kind = ImportTextSource.classify(text);
    if (kind === ImportTextKind.JsonObject) {
      const rule = ImportDictRuleViewModel.toRule(JSON.parse(text) as RawDictRule);
      if (rule === undefined) {
        throw new Error(WRONG_FORMAT);
      }
      this.rules.push(rule);
      return;
    }
    if (kind === ImportTextKind.JsonArray) {
      const items: RawDictRule[] = JSON.parse(text) as RawDictRule[];
      if (!Array.isArray(items)) {
        throw new Error(WRONG_FORMAT);
      }
      items.forEach((item: RawDictRule) => {
        const rule = ImportDictRuleViewModel.toRule(item);
        if (rule === undefined) {
          throw new Error(WRONG_FORMAT);
        }
        this.rules.push(rule);
      });
      return;
    }
    if (kind === ImportTextKind.Url) {
      // 上游递归调用 importSourceAwait；这里换成解析后的文本再走一遍同一入口。
      const body = await ImportTextSource.fetchText(text);
      await this.importSourceAwait(body.trim());
      return;
    }
    if (kind === ImportTextKind.Uri) {
      const body = ImportTextSource.readUriText(text);
      await this.importSourceAwait(body.trim());
      return;
    }
    throw new Error(WRONG_FORMAT);
  }

  /** 上游 `comparisonSource()`：已存在的不勾选。 */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    for (const rule of this.rules) {
      const existing = await this.repository.findById(this.context, rule.name);
      candidates.push({
        key: rule.name,
        title: rule.name,
        subtitle: rule.urlRule,
        exists: existing !== undefined
      });
      selected.push(existing === undefined);
    }
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.candidates = candidates;
      state.selected = selected;
      state.successCount = candidates.length;
      state.loading = false;
    });
  }

  /** 上游 `importSelect(finally)`：勾选条目按序落库。 */
  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      const chosen: DictRule[] = [];
      this.state.selected.forEach((value: boolean, index: number) => {
        if (value && index < this.rules.length) {
          chosen.push(this.rules[index]);
        }
      });
      try {
        if (chosen.length > 0) {
          await this.repository.importRules(this.context, chosen);
        }
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.finished = true;
        });
        this.notifyEffect(importRulesEffectImported(chosen.length));
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`导入字典规则失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入字典规则失败\n${message}`));
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.finished = true;
        });
      }
    });
  }

  private toggle(index: number): void {
    if (index < 0 || index >= this.state.selected.length) {
      return;
    }
    this.mutate((state: ImportRulesUiStateModel): void => {
      const next = state.selected.slice(0);
      next[index] = !next[index];
      state.selected = next;
    });
  }

  /** 上游 `tvFooterLeft`：`if (b != !selectAll) selectStatus[i] = !selectAll`。 */
  private toggleAll(): void {
    const target = !importRulesIsSelectAll(this.state.selected);
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.selected = state.selected.map((_value: boolean) => target);
    });
  }

  /** 把一条原始数据转成实体；主键为空按无效处理（上游 GSON 反序列化后 name 为空会落一条空主键，本地拒绝）。 */
  private static toRule(raw: RawDictRule): DictRule | undefined {
    if (raw === undefined || raw === null) {
      return undefined;
    }
    const name = typeof raw.name === 'string' ? raw.name : '';
    if (name.length === 0) {
      return undefined;
    }
    return {
      name: name,
      urlRule: typeof raw.urlRule === 'string' ? raw.urlRule : '',
      showRule: typeof raw.showRule === 'string' ? raw.showRule : '',
      enabled: typeof raw.enabled === 'boolean' ? raw.enabled : true,
      sortNumber: typeof raw.sortNumber === 'number' ? raw.sortNumber : 0
    };
  }

  private enqueue(task: () => Promise<void>): Promise<void> {
    const next = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`字典规则导入串行队列出错\n${error.message}`, error);
    });
    this.writeChain = next;
    return next;
  }

  private mutate(change: (state: ImportRulesUiStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(next.clone());
  }
}
