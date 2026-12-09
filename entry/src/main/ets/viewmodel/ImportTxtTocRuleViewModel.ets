/**
 * TXT 目录规则批量导入容器。
 *
 * 上游：`ui/association/ImportTxtTocRuleViewModel.kt`（130 行）。
 *
 * 与 `ImportDictRuleViewModel` 的差异只有三处，其余逐条照抄：
 *   1. 查重键是 `id`（`repository.findById(it.id)`），不是 name；
 *   2. 默认勾选条件是 `source == null || it != source` —— **同 id 但内容不同也默认勾选**
 *      （上游 `ImportTxtTocRuleViewModel.kt:118`）；
 *   3. 落库走 `TxtTocRuleRepository.importRules`（同 id 覆盖）。
 *
 * 其余（五分支解析、`#requestWithoutUA`、`ImportError:` 前缀、`finally` 关面板）完全一致。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { TxtTocRule } from '../model/TxtTocRule';
import { TxtTocRuleRepository } from '../data/repository/TxtTocRuleRepository';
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

/** 上游 TxtTocRule 的原始形状；`chapterRule` 兼容旧版 `rule` 字段。 */
interface RawTxtTocRule {
  id?: number;
  name?: string;
  chapterRule?: string;
  rule?: string;
  volumeRule?: string;
  example?: string;
  serialNumber?: number;
  enable?: boolean;
  enabled?: boolean;
}

export class ImportTxtTocRuleViewModel {
  private repository: TxtTocRuleRepository;
  private context: Context | undefined;
  private rules: TxtTocRule[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();

  constructor(repository: TxtTocRuleRepository) {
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
        break;
      }
    }
  }

  private async importSourceAwait(text: string): Promise<void> {
    const kind = ImportTextSource.classify(text);
    if (kind === ImportTextKind.JsonObject) {
      const rule = ImportTxtTocRuleViewModel.toRule(JSON.parse(text) as RawTxtTocRule);
      if (rule === undefined) {
        throw new Error(WRONG_FORMAT);
      }
      this.rules.push(rule);
      return;
    }
    if (kind === ImportTextKind.JsonArray) {
      const items: RawTxtTocRule[] = JSON.parse(text) as RawTxtTocRule[];
      if (!Array.isArray(items)) {
        throw new Error(WRONG_FORMAT);
      }
      items.forEach((item: RawTxtTocRule) => {
        const rule = ImportTxtTocRuleViewModel.toRule(item);
        if (rule === undefined) {
          throw new Error(WRONG_FORMAT);
        }
        this.rules.push(rule);
      });
      return;
    }
    if (kind === ImportTextKind.Url) {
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

  /**
   * 上游 `comparisonSource()`：
   *   `val source = repository.findById(it.id)`
   *   `selectStatus.add(source == null || it != source)`
   * 即「同 id 且内容完全相同」才不勾选；内容有变化也默认勾上。
   */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    for (const rule of this.rules) {
      const existing = this.repository.findById(rule.id);
      const same = existing !== undefined && ImportTxtTocRuleViewModel.sameRule(existing, rule);
      candidates.push({
        key: `${rule.id}`,
        title: rule.name,
        subtitle: rule.chapterRule,
        exists: existing !== undefined
      });
      selected.push(!same);
    }
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.candidates = candidates;
      state.selected = selected;
      state.successCount = candidates.length;
      state.loading = false;
    });
  }

  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      const chosen: TxtTocRule[] = [];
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
        AppLog.put(`导入 TXT 目录规则失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入 TXT 目录规则失败\n${message}`));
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

  private toggleAll(): void {
    const target = !importRulesIsSelectAll(this.state.selected);
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.selected = state.selected.map((_value: boolean) => target);
    });
  }

  /** 内容相等判定：上游用 `it != source`（Kotlin data class 的 equals，逐字段比较）。 */
  private static sameRule(left: TxtTocRule, right: TxtTocRule): boolean {
    return left.id === right.id &&
      left.name === right.name &&
      left.chapterRule === right.chapterRule &&
      left.volumeRule === right.volumeRule &&
      (left.example ?? '') === (right.example ?? '') &&
      left.serialNumber === right.serialNumber &&
      left.enable === right.enable;
  }

  private static toRule(raw: RawTxtTocRule): TxtTocRule | undefined {
    if (raw === undefined || raw === null) {
      return undefined;
    }
    const name = typeof raw.name === 'string' ? raw.name : '';
    // 上游 `chapterRule` 有 alternate = "rule"，两种写法都接受。
    const chapterRule = typeof raw.chapterRule === 'string' ? raw.chapterRule
      : (typeof raw.rule === 'string' ? raw.rule : '');
    if (name.length === 0 || chapterRule.length === 0) {
      return undefined;
    }
    const id = typeof raw.id === 'number' && raw.id > 0 ? raw.id : Date.now();
    const enabledValue = typeof raw.enable === 'boolean' ? raw.enable
      : (typeof raw.enabled === 'boolean' ? raw.enabled : true);
    return {
      id: id,
      name: name,
      chapterRule: chapterRule,
      volumeRule: typeof raw.volumeRule === 'string' ? raw.volumeRule : '',
      example: typeof raw.example === 'string' ? raw.example : undefined,
      serialNumber: typeof raw.serialNumber === 'number' ? raw.serialNumber : -1,
      enable: enabledValue
    };
  }

  private enqueue(task: () => Promise<void>): Promise<void> {
    const next = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`TXT 目录规则导入串行队列出错\n${error.message}`, error);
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
