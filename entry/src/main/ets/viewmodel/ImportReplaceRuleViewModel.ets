/**
 * 替换规则批量导入容器。
 *
 * 上游：`ui/association/ImportReplaceRuleViewModel.kt`（144 行）。
 *
 * 与 `ImportDictRuleViewModel` 的差异，逐条对齐：
 *   1. 字段是 `allRules`/`checkRules`（不是 `allSources`/`checkSources`）；
 *   2. 入口方法名是 `import(text)` 而不是 `importSource(text)`（上游 :89）；
 *   3. 分支顺序是 **URL → JSON 数组 → JSON 对象 → URI**（上游 :99-118），
 *      与其余四个容器（对象 → 数组 → URL → URI）不同，照抄不调换；
 *   4. 解析走 `ReplaceAnalyzer.jsonToReplaceRules/jsonToReplaceRule`，本地等价物是
 *      `ReplaceRuleImporter.parse`（兼容旧版 regex/replaceSummary/useTo 字段）；
 *   5. `importSelect` 支持分组：`groupName` 非空时，`isAddGroup` 为真则把分组名并进
 *      现有分组串（`splitNotBlank(AppPattern.splitGroupRegex)` 去重后 `joinToString(",")`），
 *      否则直接覆盖成 `groupName`（上游 :71-84）；
 *   6. 查重 `repository.findById(it.id)`，`selectStatus.add(rule == null)`（**只要已存在就不勾**，
 *      与 TxtTocRule 的 `source == null || it != source` 不同）。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { ReplaceRule } from '../model/ReplaceRule';
import { ReplaceRuleRepository } from '../data/repository/ReplaceRuleRepository';
import { ReplaceRuleImporter, ReplaceRuleImportResult } from '../data/repository/ReplaceRuleImporter';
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

/** 上游 `AppPattern.splitGroupRegex`。 */
const SPLIT_GROUP_REGEX = /[,;，；\n]+/;

export class ImportReplaceRuleViewModel {
  private repository: ReplaceRuleRepository;
  private context: Context | undefined;
  private rules: ReplaceRule[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();
  /** 上游 `isAddGroup`。 */
  private addGroup: boolean = false;
  /** 上游 `groupName`。 */
  private groupName: string = '';

  constructor(repository: ReplaceRuleRepository) {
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

  /** 上游 `isAddGroup` / `groupName` 的读法，供页面渲染分组选项。 */
  currentGroupName(): string {
    return this.groupName;
  }

  isAddGroup(): boolean {
    return this.addGroup;
  }

  dispose(): void {
    this.notifyState = (_state: ImportRulesUiStateModel): void => {};
    this.notifyEffect = (_effect: ImportRulesEffect): void => {};
  }

  /** 上游 `import(text)`。 */
  async import(context: Context, text: string): Promise<void> {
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
        await this.importAwait(text.trim());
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
      case ImportRulesIntentKind.SetGroupName: {
        this.groupName = intent.textValue;
        break;
      }
      case ImportRulesIntentKind.SetAddGroup: {
        this.addGroup = intent.boolValue;
        break;
      }
      default: {
        break;
      }
    }
  }

  /**
   * 上游 `importAwait`：**URL → JSON 数组 → JSON 对象 → URI**。
   * 注意顺序与其余四个容器相反，照抄不调换。
   */
  private async importAwait(text: string): Promise<void> {
    if (ImportTextSource.isAbsUrl(text)) {
      const body = await ImportTextSource.fetchText(text);
      await this.importAwait(body.trim());
      return;
    }
    const kind = ImportTextSource.classify(text);
    if (kind === ImportTextKind.JsonArray || kind === ImportTextKind.JsonObject) {
      const parsed: ReplaceRuleImportResult = ReplaceRuleImporter.parse(text);
      if (parsed.rules.length === 0) {
        throw new Error(WRONG_FORMAT);
      }
      parsed.rules.forEach((rule: ReplaceRule) => {
        this.rules.push(rule);
      });
      return;
    }
    if (kind === ImportTextKind.Uri) {
      const body = ImportTextSource.readUriText(text);
      await this.importAwait(body.trim());
      return;
    }
    throw new Error(WRONG_FORMAT);
  }

  /** 上游 `comparisonSource()`：`selectStatus.add(rule == null)`。 */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    // 上游 `repository.findById(it.id)`；本地 `ReplaceRuleRepository` 没有单条查询，
    // 用同一份 `getAll()` 快照按 id 找（上游 Dao 的 findById 也是一次查询，语义相同）。
    const local = this.repository.getAll();
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    for (const rule of this.rules) {
      const existing = local.find((item: ReplaceRule) => item.id === rule.id);
      candidates.push({
        key: `${rule.id}`,
        title: rule.name,
        subtitle: rule.group,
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

  /** 上游 `importSelect(finally)`：分组改写 + 落库。 */
  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      const group = this.groupName.trim();
      const chosen: ReplaceRule[] = [];
      this.state.selected.forEach((value: boolean, index: number) => {
        if (!value || index >= this.rules.length) {
          return;
        }
        const rule = this.rules[index];
        if (group.length > 0) {
          if (this.addGroup) {
            const groups: string[] = [];
            ImportReplaceRuleViewModel.splitNotBlank(rule.group).forEach((item: string) => {
              if (!groups.includes(item)) {
                groups.push(item);
              }
            });
            if (!groups.includes(group)) {
              groups.push(group);
            }
            rule.group = groups.join(',');
          } else {
            rule.group = group;
          }
        }
        chosen.push(rule);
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
        AppLog.put(`导入替换规则失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入替换规则失败\n${message}`));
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

  /** 上游 `String.splitNotBlank(AppPattern.splitGroupRegex)`：按分隔符切并丢空项。 */
  private static splitNotBlank(source: string | undefined): string[] {
    if (source === undefined || source.length === 0) {
      return [];
    }
    const parts: string[] = [];
    source.split(SPLIT_GROUP_REGEX).forEach((item: string) => {
      const trimmed = item.trim();
      if (trimmed.length > 0) {
        parts.push(trimmed);
      }
    });
    return parts;
  }

  private enqueue(task: () => Promise<void>): Promise<void> {
    const next = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`替换规则导入串行队列出错\n${error.message}`, error);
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
