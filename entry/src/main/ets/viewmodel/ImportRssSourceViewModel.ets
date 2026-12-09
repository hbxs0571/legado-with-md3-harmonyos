/**
 * RSS 订阅源批量导入容器。
 *
 * 上游：`ui/association/ImportRssSourceViewModel.kt`（201 行）。
 *
 * 五个 Import 容器里它最特殊，差异逐条对齐：
 *   1. **解析分支多一层**：JSON 对象先试 `JsonPath.read<List<String>>("$.sourceUrls")`，
 *      读到非空数组就逐个 `importSourceUrl(it)`（这是「订阅源列表」格式：一个 JSON 里
 *      装着若干订阅源地址）；读不到才回落 `GSON.fromJsonArray<RssSource>`（上游 :127-141）。
 *   2. **数组/对象都要校验 `sourceUrl` 非空**，空则 `throw NoStackTraceException("不是订阅源")`
 *      （上游 :136-139、:146-149）。
 *   3. **`importSourceUrl` 的响应按 JSONPath `$` 解析成 `List<Map<String,Any>>`**，
 *      逐条检查 `containsKey("sourceUrl")`，缺则 `throw NoStackTraceException("不是订阅源")`
 *      （上游 :166-179）。这是唯一一个不把响应体直接当文本递归的容器。
 *   4. **`importSelect` 有合并逻辑**：读 `otherSettingsGateway.importKeepName/importKeepGroup/
 *      importKeepEnable` 三个开关，为真时保留本地已有的 `sourceName`/`sourceGroup`/`enabled`；
 *      `customOrder` 无条件保留本地值（上游 :71-82）。
 *   5. **分组改写与 ReplaceRule 同形**：`groupName` 非空时 `isAddGroup` 决定并进还是覆盖
 *      （上游 :84-93）。
 *   6. **查重 `repository.getByKey(it.sourceUrl)`**，默认勾选条件
 *      `has == null || has.lastUpdateTime < it.lastUpdateTime`（**本地版本更旧才勾**，
 *      与其余四个容器都不同，上游 :190）。
 */
import { Context } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { RssSource } from '../model/RssSource';
import { RssSourceRepository } from '../data/repository/RssSourceRepository';
import { RssSourceImporter, RssSourceImportParse } from '../data/repository/RssSourceImporter';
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
/** 上游 `R.string.not_rss_source`（本地无资源表，直接写原文）。 */
const NOT_RSS_SOURCE = '不是订阅源';

export class ImportRssSourceViewModel {
  private repository: RssSourceRepository;
  private context: Context | undefined;
  private sources: RssSource[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();
  private addGroup: boolean = false;
  private groupName: string = '';
  /** 上游三个合并开关，由宿主从 `otherSettingsGateway.currentSettings` 注入。 */
  private keepName: boolean = false;
  private keepGroup: boolean = false;
  private keepEnable: boolean = false;

  constructor(repository: RssSourceRepository) {
    this.repository = repository;
  }

  bindStateSink(sink: (state: ImportRulesUiStateModel) => void): void {
    this.notifyState = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: ImportRulesEffect) => void): void {
    this.notifyEffect = sink;
  }

  /**
   * 注入合并开关。上游是在 `importSelect` 里现读
   * `otherSettingsGateway.currentSettings.importKeepName` 等三项；
   * 本地没有可注入网关的构造依赖（容器只依赖仓储），改由宿主在打开面板时传入，
   * 语义等价：上游读的是打开面板那一刻的当前设置，本地也是。
   */
  setMergeSwitches(keepName: boolean, keepGroup: boolean, keepEnable: boolean): void {
    this.keepName = keepName;
    this.keepGroup = keepGroup;
    this.keepEnable = keepEnable;
  }

  currentState(): ImportRulesUiStateModel {
    return this.state.clone();
  }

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
        this.sources = [];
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
   * 上游 `importSourceAwait`：对象 → 数组 → URL → URI。
   * 对象的处理特殊：先试 `$.sourceUrls`，读不到才当订阅源数组解析。
   */
  private async importSourceAwait(text: string): Promise<void> {
    const mText = text.trim();
    const kind = ImportTextSource.classify(mText);
    if (kind === ImportTextKind.JsonObject) {
      // 上游 `runCatching { JsonPath.parse(mText).read<List<String>>("$.sourceUrls") }`：
      // 读到非空数组就逐个按地址导入；否则进 onFailure 回落解析成 RssSource。
      const urls = ImportRssSourceViewModel.readSourceUrls(mText);
      if (urls.length > 0) {
        for (const url of urls) {
          await this.importSourceUrl(url);
        }
        return;
      }
      const parsed: RssSourceImportParse = RssSourceImporter.parse(mText);
      if (parsed.rules.length === 0) {
        throw new Error(NOT_RSS_SOURCE);
      }
      if (parsed.rules[0].sourceUrl.length === 0) {
        throw new Error(NOT_RSS_SOURCE);
      }
      parsed.rules.forEach((source: RssSource) => {
        this.sources.push(source);
      });
      return;
    }
    if (kind === ImportTextKind.JsonArray) {
      const parsed: RssSourceImportParse = RssSourceImporter.parse(mText);
      if (parsed.rules.length === 0) {
        throw new Error(NOT_RSS_SOURCE);
      }
      if (parsed.rules[0].sourceUrl.length === 0) {
        throw new Error(NOT_RSS_SOURCE);
      }
      parsed.rules.forEach((source: RssSource) => {
        this.sources.push(source);
      });
      return;
    }
    if (kind === ImportTextKind.Url) {
      await this.importSourceUrl(mText);
      return;
    }
    if (kind === ImportTextKind.Uri) {
      const body = ImportTextSource.readUriText(mText);
      await this.importSourceAwait(body.trim());
      return;
    }
    throw new Error(WRONG_FORMAT);
  }

  /**
   * 上游 `importSourceUrl`：响应体按 JSONPath `$` 解析成数组，逐条校验 `sourceUrl`。
   * 本地没有 JsonPath，直接 `JSON.parse` 后按数组处理。
   */
  private async importSourceUrl(url: string): Promise<void> {
    const body = await ImportTextSource.fetchText(url);
    let items: Object[] = [];
    try {
      const parsed: Object = JSON.parse(body.trim());
      if (Array.isArray(parsed)) {
        items = parsed as Object[];
      } else {
        items = [parsed];
      }
    } catch (_) {
      throw new Error(NOT_RSS_SOURCE);
    }
    for (const item of items) {
      const record = item as Record<string, Object>;
      if (record['sourceUrl'] === undefined) {
        throw new Error(NOT_RSS_SOURCE);
      }
      const parsedOne: RssSourceImportParse = RssSourceImporter.parse(JSON.stringify(item));
      if (parsedOne.rules.length === 0) {
        throw new Error(NOT_RSS_SOURCE);
      }
      this.sources.push(parsedOne.rules[0]);
    }
  }

  /** 上游 `comparisonSource()`：`has == null || has.lastUpdateTime < it.lastUpdateTime`。 */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    const local = this.repository.getAll();
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    this.sources.forEach((source: RssSource) => {
      const existing = local.find((item: RssSource) => item.sourceUrl === source.sourceUrl);
      candidates.push({
        key: source.sourceUrl,
        title: source.sourceName,
        subtitle: source.sourceUrl,
        exists: existing !== undefined
      });
      selected.push(existing === undefined || existing.lastUpdateTime < source.lastUpdateTime);
    });
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.candidates = candidates;
      state.selected = selected;
      state.successCount = candidates.length;
      state.loading = false;
    });
  }

  /** 上游 `importSelect(finally)`：合并开关 + 分组改写 + 落库。 */
  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      const group = this.groupName.trim();
      const local = this.repository.getAll();
      const chosen: RssSource[] = [];
      this.state.selected.forEach((value: boolean, index: number) => {
        if (!value || index >= this.sources.length) {
          return;
        }
        const source = this.sources[index];
        const existing = local.find((item: RssSource) => item.sourceUrl === source.sourceUrl);
        if (existing !== undefined) {
          if (this.keepName) {
            source.sourceName = existing.sourceName;
          }
          if (this.keepGroup) {
            source.sourceGroup = existing.sourceGroup;
          }
          if (this.keepEnable) {
            source.enabled = existing.enabled;
          }
          // `customOrder` 无条件保留本地值（上游 :82 在三个 if 之外）。
          source.customOrder = existing.customOrder;
        }
        if (group.length > 0) {
          if (this.addGroup) {
            const groups: string[] = [];
            ImportRssSourceViewModel.splitNotBlank(source.sourceGroup ?? '').forEach((item: string) => {
              if (!groups.includes(item)) {
                groups.push(item);
              }
            });
            if (!groups.includes(group)) {
              groups.push(group);
            }
            source.sourceGroup = groups.join(',');
          } else {
            source.sourceGroup = group;
          }
        }
        chosen.push(source);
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
        AppLog.put(`导入订阅源失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入订阅源失败\n${message}`));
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

  /** 上游 `JsonPath.parse(mText).read<List<String>>("$.sourceUrls")`；读不到或不是字符串数组都返回空。 */
  private static readSourceUrls(text: string): string[] {
    try {
      const parsed: Object = JSON.parse(text);
      const record = parsed as Record<string, Object>;
      const value = record['sourceUrls'];
      if (value === undefined || !Array.isArray(value)) {
        return [];
      }
      const items = value as Object[];
      const urls: string[] = [];
      items.forEach((item: Object) => {
        if (typeof item === 'string' && item.length > 0) {
          urls.push(item);
        }
      });
      return urls;
    } catch (_) {
      return [];
    }
  }

  /** 上游 `String.splitNotBlank(AppPattern.splitGroupRegex)`。 */
  private static splitNotBlank(source: string): string[] {
    if (source.length === 0) {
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
      AppLog.put(`订阅源导入串行队列出错\n${error.message}`, error);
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
