/**
 * HTTP TTS 引擎批量导入容器。
 *
 * 上游：`ui/association/ImportHttpTtsViewModel.kt`（148 行）。
 *
 * 它是五个 Import 容器里唯一带「随源目录」的：解析时除了实体本身，还要把
 * 源里内嵌的发言人 / 情绪目录一并解析出来，落库时两者成对写入。
 *
 * 与 `ImportDictRuleViewModel` 的差异，逐条对齐：
 *   1. **多一支 data URI 分支**（上游 :114-118）：
 *      `text.isDataUrl()` → `AppPattern.dataUriRegex.find(text)?.groupValues?.getOrNull(1)`
 *      取 Base64 段，`Base64.decode(data, Base64.DEFAULT).toString(Charsets.UTF_8)` 后递归。
 *      分支顺序：对象 → 数组 → data URI → URL → URI。
 *   2. `catalogDrafts` 与 `allSources` 同下标：对象解析用 `HttpTtsCatalogParser.parse(text)`，
 *      数组解析用 `HttpTtsCatalogParser.parseList(text)`，缺省补空草稿（上游 :100-112）。
 *   3. 落库 `repository.importWithCatalogs(selectSource.zip(selectDrafts))`（上游 :76）。
 *   4. 查重 `repository.findById(it.id)`，默认勾选条件
 *      `source == null || source.lastUpdateTime < it.lastUpdateTime`（**本地版本更旧才勾**）。
 */
import { Context } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { AppLog } from '../lib/AppLog';
import { HttpTts } from '../model/HttpTts';
import { HttpTtsRepository, HttpTtsCatalogEntry } from '../data/repository/HttpTtsRepository';
import {
  HttpTtsImporter,
  HttpTtsImportParse,
  HttpTtsCatalogDraft
} from '../data/repository/HttpTtsImporter';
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
import { ImportStatus } from '../domain/contract/UiStateBasics';

/**
 * 上游 `AppPattern.dataUriRegex`：
 *   `^data:[a-zA-Z0-9/+.-]+;base64,(.*)$`
 * 只取第一捕获组（Base64 正文）。
 */
const DATA_URI_REGEX = /^data:[a-zA-Z0-9/+.-]+;base64,(.*)$/;

/**
 * 上游 `String.isHttpTtsImportUri()`（`CloudTtsViewModel.kt:1308-1313`）：
 * scheme 是 legado / yuedu、host 是 import、path 忽略大小写等于 `/httpTTS`。
 * 命中后取 `src` 查询参数递归解析（`legado://import/httpTTS?src=...`）。
 */
function parseHttpTtsImportUri(text: string): string | undefined {
  const match = /^(legado|yuedu):\/\/import(\/[^?#]*)?(\?[^#]*)?/i.exec(text.trim());
  if (match === null) {
    return undefined;
  }
  const path = match[2] ?? '';
  if (path.toLowerCase() !== '/httptts') {
    return undefined;
  }
  const query = match[3] ?? '';
  if (query.length <= 1) {
    return undefined;
  }
  for (const pair of query.substring(1).split('&')) {
    const eq = pair.indexOf('=');
    if (eq <= 0) {
      continue;
    }
    if (pair.substring(0, eq) === 'src') {
      const value = pair.substring(eq + 1);
      return value.length > 0 ? decodeURIComponent(value) : undefined;
    }
  }
  return undefined;
}

export class ImportHttpTtsViewModel {
  private repository: HttpTtsRepository;
  private context: Context | undefined;
  private sources: HttpTts[] = [];
  /** 与 `sources` 同下标：源自带的发言人 / 情绪目录，没有就是空草稿。 */
  private catalogDrafts: HttpTtsCatalogDraft[] = [];
  private state: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  private notifyState: (state: ImportRulesUiStateModel) => void = (_state: ImportRulesUiStateModel): void => {};
  private notifyEffect: (effect: ImportRulesEffect) => void = (_effect: ImportRulesEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();

  constructor(repository: HttpTtsRepository) {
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
        this.sources = [];
        this.catalogDrafts = [];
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

  /**
   * 上游 `importSourceAwait`：**对象 → 数组 → data URI → URL → URI**。
   * data URI 这一支只有本容器有。
   */
  private async importSourceAwait(text: string): Promise<void> {
    // 上游 `parseHttpTtsSource` 首分支：`text.isHttpTtsImportUri()` 时取 src 递归。
    const importUriSrc = parseHttpTtsImportUri(text);
    if (importUriSrc !== undefined) {
      await this.importSourceAwait(importUriSrc.trim());
      return;
    }
    const kind = ImportTextSource.classify(text);
    if (kind === ImportTextKind.JsonObject) {
      const draft = HttpTtsImporter.parseCatalogs(text);
      const parsed: HttpTtsImportParse = HttpTtsImporter.parseSources(text);
      if (parsed.sources.length === 0) {
        throw new Error(WRONG_FORMAT);
      }
      this.sources.push(parsed.sources[0]);
      this.catalogDrafts.push(draft.length > 0 ? draft[0] : ImportHttpTtsViewModel.emptyDraft());
      return;
    }
    if (kind === ImportTextKind.JsonArray) {
      const drafts = HttpTtsImporter.parseCatalogs(text);
      const parsed: HttpTtsImportParse = HttpTtsImporter.parseSources(text);
      if (parsed.sources.length === 0) {
        throw new Error(WRONG_FORMAT);
      }
      parsed.sources.forEach((source: HttpTts, index: number) => {
        this.sources.push(source);
        this.catalogDrafts.push(index < drafts.length ? drafts[index] : ImportHttpTtsViewModel.emptyDraft());
      });
      return;
    }
    // 上游 `text.isDataUrl()`：整段是 `data:...;base64,XXX`，解出 Base64 正文再递归。
    const dataMatch = DATA_URI_REGEX.exec(text);
    if (dataMatch !== null) {
      const payload = dataMatch.length > 1 ? dataMatch[1] : '';
      if (payload.length === 0) {
        throw new Error(WRONG_FORMAT);
      }
      const decoded = ImportHttpTtsViewModel.decodeBase64(payload);
      await this.importSourceAwait(decoded.trim());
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

  /** 上游 `comparisonSource()`：`source == null || source.lastUpdateTime < it.lastUpdateTime`。 */
  private async comparisonSource(): Promise<void> {
    if (this.context === undefined) {
      return;
    }
    const local = this.repository.getAll();
    const candidates: ImportCandidate[] = [];
    const selected: boolean[] = [];
    this.sources.forEach((source: HttpTts) => {
      const existing = local.find((item: HttpTts) => item.id === source.id);
      // 上游 CloudTtsViewModel.kt:1018-1028 的三态判定。
      const status: ImportStatus = existing === undefined ? ImportStatus.New
        : (source.lastUpdateTime > existing.lastUpdateTime ? ImportStatus.Update : ImportStatus.Existing);
      candidates.push({
        key: `${source.id}`,
        title: source.name,
        subtitle: source.url,
        exists: existing !== undefined,
        status: status
      });
      selected.push(status !== ImportStatus.Existing);
    });
    this.mutate((state: ImportRulesUiStateModel): void => {
      state.candidates = candidates;
      state.selected = selected;
      state.successCount = candidates.length;
      state.loading = false;
    });
  }

  /** 上游 `importSelect(finally)`：`repository.importWithCatalogs(selectSource.zip(selectDrafts))`。 */
  private confirm(): void {
    this.enqueue(async (): Promise<void> => {
      if (this.context === undefined) {
        return;
      }
      const entries: HttpTtsCatalogEntry[] = [];
      this.state.selected.forEach((value: boolean, index: number) => {
        if (!value || index >= this.sources.length) {
          return;
        }
        entries.push({
          source: this.sources[index],
          draft: index < this.catalogDrafts.length ? this.catalogDrafts[index] : ImportHttpTtsViewModel.emptyDraft()
        });
      });
      try {
        if (entries.length > 0) {
          // 上游 `importWithCatalogs` 是「源 + 目录同一事务」；本地等价物是
          // `restoreWithCatalogs(context, entries, voices)`，`voices` 传 undefined
          // 表示不动音色表 —— 与上游导入路径完全一致（上游导入也不碰音色表，
          // 只有备份恢复那条路才覆盖音色）。
          await this.repository.restoreWithCatalogs(this.context, entries, undefined);
        }
        this.mutate((state: ImportRulesUiStateModel): void => {
          state.finished = true;
        });
        this.notifyEffect(importRulesEffectImported(entries.length));
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`导入朗读引擎失败\n${message}`, error instanceof Error ? error : undefined);
        this.notifyEffect(importRulesEffectFailed(`导入朗读引擎失败\n${message}`));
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

  /** 上游 `HttpTtsCatalogDraft()` 的空构造。 */
  private static emptyDraft(): HttpTtsCatalogDraft {
    return { speakers: [], emotions: [] };
  }

  /**
   * 上游 `Base64.decode(data, Base64.DEFAULT)`：DEFAULT 允许换行与缺省填充。
   * 本地用 `util.Base64Helper` 先去掉空白再解。
   */
  private static decodeBase64(payload: string): string {
    const cleaned = payload.replace(/\s+/g, '');
    const helper = new util.Base64Helper();
    const bytes = helper.decodeSync(cleaned, util.Type.BASIC);
    return new util.TextDecoder('utf-8').decodeToString(bytes);
  }

  private enqueue(task: () => Promise<void>): Promise<void> {
    const next = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`朗读引擎导入串行队列出错\n${error.message}`, error);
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
