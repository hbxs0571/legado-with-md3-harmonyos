/**
 * 主题配置批量导入容器。
 *
 * 上游：`ui/association/ImportThemeViewModel.kt`（126 行）。
 *
 * 与 `ImportDictRuleViewModel` 的差异：
 *   1. 查重键是 `themeName`，且查的是 `ThemeConfigStore.configList`（文件清单，不是数据库）；
 *   2. 默认勾选条件是 `source == null || source != config` —— **同名但内容不同也默认勾选**
 *      （上游 :113）；
 *   3. 落库走 `ThemeConfigStore.addConfig(...)`，同名替换、不同名追加（上游 :52-58）。
 *
 * 本地 `ThemeConfigStore` 没有内存清单（每次按需读文件），所以
 * `addThemeConfig(context, entry)` 就是上游 `addConfig` 的等价物。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import {
  ThemeConfigEntry,
  addThemeConfig,
  loadThemeConfigs,
  validateThemeConfig
} from '../data/repository/ThemeConfigStore';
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
import { Strings } from '../lib/Strings';

export class ImportThemeViewModel {
  private context: Context | undefined;
  private configs: ThemeConfigEntry[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();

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
        this.configs = [];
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
      const config = ImportThemeViewModel.toConfig(JSON.parse(text) as Object);
      if (config === undefined) {
        throw new Error(WRONG_FORMAT);
      }
      this.configs.push(config);
      return;
    }
    if (kind === ImportTextKind.JsonArray) {
      const items: Object[] = JSON.parse(text) as Object[];
      if (!Array.isArray(items)) {
        throw new Error(WRONG_FORMAT);
      }
      items.forEach((item: Object) => {
        const config = ImportThemeViewModel.toConfig(item);
        if (config === undefined) {
          throw new Error(WRONG_FORMAT);
        }
        this.configs.push(config);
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
   *   `val source = ThemeConfigStore.configList.find { it.themeName == config.themeName }`
   *   `selectStatus.add(source == null || source != config)`
   */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    const local = loadThemeConfigs(this.context);
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    this.configs.forEach((config: ThemeConfigEntry) => {
      const existing = local.find((item: ThemeConfigEntry) => item.themeName === config.themeName);
      const same = existing !== undefined && ImportThemeViewModel.sameConfig(existing, config);
      candidates.push({
        key: config.themeName,
        title: config.themeName,
        subtitle: config.isNightTheme ? '夜间' : Strings.get('theme_manage_preview_day'),
        exists: existing !== undefined
      });
      selected.push(!same);
    });
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.candidates = candidates;
      state.selected = selected;
      state.successCount = candidates.length;
      state.loading = false;
    });
  }

  /** 上游 `importSelect`：逐条 `ThemeConfigStore.addConfig(allSources[index])`。 */
  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      let imported = 0;
      try {
        this.state.selected.forEach((value: boolean, index: number) => {
          if (value && index < this.configs.length) {
            addThemeConfig(this.context as Context, this.configs[index]);
            imported += 1;
          }
        });
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.finished = true;
        });
        this.notifyEffect(importRulesEffectImported(imported));
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`导入主题失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入主题失败\n${message}`));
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

  /** 上游 data class 的 equals：逐字段比较。 */
  private static sameConfig(left: ThemeConfigEntry, right: ThemeConfigEntry): boolean {
    return left.themeName === right.themeName &&
      left.isNightTheme === right.isNightTheme &&
      left.primaryColor === right.primaryColor &&
      left.accentColor === right.accentColor &&
      left.backgroundColor === right.backgroundColor &&
      left.bottomBackground === right.bottomBackground &&
      (left.backgroundImgPath ?? '') === (right.backgroundImgPath ?? '') &&
      (left.backgroundImgBlur ?? -1) === (right.backgroundImgBlur ?? -1);
  }

  /** 把一条原始 JSON 转成主题配置；上游是 `GSON.fromJsonObject<Config>`，字段缺失时用默认值。 */
  private static toConfig(raw: Object): ThemeConfigEntry | undefined {
    if (raw === undefined || raw === null) {
      return undefined;
    }
    const record = raw as Record<string, Object>;
    const themeName = ImportThemeViewModel.pickString(record, 'themeName');
    if (themeName.length === 0) {
      return undefined;
    }
    const entry: ThemeConfigEntry = {
      themeName: themeName,
      isNightTheme: ImportThemeViewModel.pickBoolean(record, 'isNightTheme'),
      primaryColor: ImportThemeViewModel.pickString(record, 'primaryColor'),
      accentColor: ImportThemeViewModel.pickString(record, 'accentColor'),
      backgroundColor: ImportThemeViewModel.pickString(record, 'backgroundColor'),
      bottomBackground: ImportThemeViewModel.pickString(record, 'bottomBackground')
    };
    const imgPath = ImportThemeViewModel.pickString(record, 'backgroundImgPath');
    if (imgPath.length > 0) {
      entry.backgroundImgPath = imgPath;
    }
    const blur = record['backgroundImgBlur'];
    if (typeof blur === 'number') {
      entry.backgroundImgBlur = blur;
    }
    if (!validateThemeConfig(entry)) {
      return undefined;
    }
    return entry;
  }

  private static pickString(record: Record<string, Object>, key: string): string {
    const value = record[key];
    return typeof value === 'string' ? value : '';
  }

  private static pickBoolean(record: Record<string, Object>, key: string): boolean {
    const value = record[key];
    return typeof value === 'boolean' ? value : false;
  }

  private enqueue(task: () => Promise<void>): Promise<void> {
    const next = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`主题导入串行队列出错\n${error.message}`, error);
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
