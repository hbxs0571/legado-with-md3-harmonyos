/**
 * 阅读高亮规则容器。
 *
 * 逐项对齐上游 `ui/book/read/ReadHighlightRuleDelegate.kt`（386 行）：
 *   - 22 支 Intent 与 `ReadBookContract.kt:807-833` 同名同参，本地集中在 `onIntent` 一支 switch；
 *   - `load()` / `onSheetDismissed()` 清中间态、保留规则列表，两者语义分开；
 *   - `moveRule(from, to)` 只改内存、越界整支丢弃，落库留给 `saveRuleOrder`；
 *   - 预设与导入共用同一套 `importState`（`ImportStatus` 三态 + `isSelected`），
 *     预设默认只勾「新增」，导入默认勾「新增 + 更新」；
 *   - `saveImported()` 按 id 合并：导入内容覆盖同 id 旧规则，本地独有规则保留。
 *
 * 与上游的两处结构差异（都不是降级）：
 *   1. **落库走注入的 `commit`**。上游 Delegate 直接持 `HighlightRuleRepository`；
 *      本地阅读页的写入还要顺带重算命中区间与分页（`ReaderPage.saveReaderHighlightRules`），
 *      那是宿主的职责。所以容器只维护状态与流程，整表写入统一交给页面传进来的 `commit`
 *      —— 一个写入出口，不会出现「容器存一次、宿主再存一次」的重复落库。
 *   2. **`ExportHighlightRulesAsUrl` 本地不可用**。上游走 `uploadRepository.upload()` 传到
 *      直链网盘再把链接塞进剪贴板；本工程没有任何上传服务实现（全仓检索
 *      `UploadRepository` 只命中注释），所以这一支如实回报「当前版本不提供」，
 *      不伪造一个假链接，也不静默吞掉点击。
 */

import { Context } from '@kit.AbilityKit';
import {
  HighlightRuleConfigUiState,
  ReadHighlightRuleEffect,
  ReadHighlightRuleIntent,
  emptyHighlightRuleConfigUiState,
  readHighlightRuleEffectOpenExportPicker,
  readHighlightRuleEffectOpenImportPicker,
  readHighlightRuleEffectShowToast
} from '../domain/contract/ReadHighlightRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  ImportStatus,
  importStateError,
  importStateIdle,
  importStateLoading,
  importStateSuccess,
  importItemWrapperOf
} from '../domain/contract/UiStateBasics';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRulePresets } from '../data/model/ReaderHighlightRulePresets';
import { readTextFromUri, writeTextToUri } from '../reader/cast/RegexCastTransfer';
import { HttpClient, HttpTextResponse, longHttpTimeout } from '../net/HttpClient';

/** 上游 `R.string.wrong_format`。 */
const WRONG_FORMAT: string = '格式不对';
/** 上游 `R.string.export_success`。 */
const EXPORT_SUCCESS: string = '导出成功';
/** 上游 `R.string.copy_url` 的前半句；本地无上传服务，只借用同一处提示位置。 */
const COPY_URL_UNAVAILABLE: string = '当前版本不提供上传服务，无法生成链接';
/** 上游 `R.string.error`。 */
const ERROR_TEXT: string = '出错';

/**
 * 规则深拷贝。上游是 Kotlin data class 的 `copy()`，本地逐字段抄一遍。
 *
 * 必须逐字段列出：`{ ...rule }` 在 ArkTS 里对可选字段（`textColor?: number | null`）
 * 会带上 `undefined` 键，落库时被判成「字段存在但值为 undefined」。
 */
export function copyReaderHighlightRule(rule: ReaderHighlightRule): ReaderHighlightRule {
  return {
    id: rule.id,
    name: rule.name,
    pattern: rule.pattern,
    sampleText: rule.sampleText,
    targetScope: rule.targetScope,
    enabled: rule.enabled,
    position: rule.position,
    textColor: rule.textColor,
    bgColor: rule.bgColor,
    underlineMode: rule.underlineMode,
    underlineColor: rule.underlineColor,
    underlineWidth: rule.underlineWidth,
    underlineOffset: rule.underlineOffset,
    underlineSvgPath: rule.underlineSvgPath,
    bgImage: rule.bgImage,
    bgImageFit: rule.bgImageFit,
    bgImageScale: rule.bgImageScale,
    configName: rule.configName,
    fontPath: rule.fontPath,
    fontWeight: rule.fontWeight,
    isItalic: rule.isItalic,
    fontSizeOffset: rule.fontSizeOffset,
    npLeft: rule.npLeft,
    npRight: rule.npRight,
    npTop: rule.npTop,
    npBottom: rule.npBottom,
    manualNineSlice: rule.manualNineSlice,
    letterSpacingBefore: rule.letterSpacingBefore,
    letterSpacingAfter: rule.letterSpacingAfter,
    lineSpacingTop: rule.lineSpacingTop,
    lineSpacingBottom: rule.lineSpacingBottom,
    bgLengthOffsetLeft: rule.bgLengthOffsetLeft,
    bgLengthOffsetRight: rule.bgLengthOffsetRight,
    borderColor: rule.borderColor,
    borderWidth: rule.borderWidth,
    borderRadius: rule.borderRadius
  };
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class HighlightRuleConfigUiStateModel implements HighlightRuleConfigUiState {
  rules: ReaderHighlightRule[] = [];
  // 契约里这两项是「类型含 undefined 的必需字段」，不是可选属性，
  // 所以这里不能用 `?`，否则 ArkTS 判实现类没满足接口。
  editingRule: ReaderHighlightRule | undefined = undefined;
  showNewRule: boolean = false;
  deleteRule: ReaderHighlightRule | undefined = undefined;
  importState: BaseImportUiState<ReaderHighlightRule> = importStateIdle<ReaderHighlightRule>();
  presetImport: boolean = false;

  constructor(state?: HighlightRuleConfigUiState) {
    if (state === undefined) {
      return;
    }
    this.rules = HighlightRuleConfigUiStateModel.copyRules(state.rules);
    this.editingRule = HighlightRuleConfigUiStateModel.copyOptional(state.editingRule);
    this.showNewRule = state.showNewRule;
    this.deleteRule = HighlightRuleConfigUiStateModel.copyOptional(state.deleteRule);
    this.importState = HighlightRuleConfigUiStateModel.copyImportState(state.importState);
    this.presetImport = state.presetImport;
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): HighlightRuleConfigUiStateModel {
    return new HighlightRuleConfigUiStateModel(this);
  }

  static copyRules(rules: ReaderHighlightRule[]): ReaderHighlightRule[] {
    const copied: ReaderHighlightRule[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule !== undefined) {
        copied.push(copyReaderHighlightRule(rule));
      }
    }
    return copied;
  }

  static copyOptional(rule: ReaderHighlightRule | undefined): ReaderHighlightRule | undefined {
    if (rule === undefined) {
      return undefined;
    }
    return copyReaderHighlightRule(rule);
  }

  static copyImportState(state: BaseImportUiState<ReaderHighlightRule>):
    BaseImportUiState<ReaderHighlightRule> {
    const items: ImportItemWrapper<ReaderHighlightRule>[] = [];
    for (let index = 0; index < state.items.length; index++) {
      const item = state.items[index];
      if (item === undefined) {
        continue;
      }
      const copied: ImportItemWrapper<ReaderHighlightRule> = {
        data: copyReaderHighlightRule(item.data),
        oldData: HighlightRuleConfigUiStateModel.copyOptional(item.oldData),
        isSelected: item.isSelected,
        status: item.status
      };
      items.push(copied);
    }
    return {
      kind: state.kind,
      msg: state.msg,
      source: state.source,
      items: items,
      version: state.version,
      keepOriginalName: state.keepOriginalName,
      keepOriginalGroup: state.keepOriginalGroup,
      keepOriginalEnable: state.keepOriginalEnable,
      customGroup: state.customGroup,
      isAddGroup: state.isAddGroup
    };
  }
}

/** 整表写入出口：页面把宿主的保存实现注进来（见文件头差异 1）。 */
export type HighlightRuleCommit = (rules: ReaderHighlightRule[]) => Promise<ReaderHighlightRule[]>;

export class ReadHighlightRuleViewModel {
  private state: HighlightRuleConfigUiStateModel =
    new HighlightRuleConfigUiStateModel(emptyHighlightRuleConfigUiState());
  private stateSink: ((state: HighlightRuleConfigUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReadHighlightRuleEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private commitValue: HighlightRuleCommit | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: HighlightRuleConfigUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReadHighlightRuleEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): HighlightRuleConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 幂等初始化：把宿主已加载的规则灌进状态（对齐上游 `init { load() }`）。
   *
   * 上游 `load()` 自己去库里拉；本地宿主在拉起弹层前已经 `load()` 过一遍
   * （`ReaderSettingsPage.openHighlightRuleSheet` / 阅读页的 `readerHighlightRules`），
   * 再查一次库只会多一次全表读，所以由宿主把结果传进来。
   */
  initialize(context: Context, rules: ReaderHighlightRule[], commit: HighlightRuleCommit): void {
    this.contextValue = context;
    this.commitValue = commit;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.mutate((): void => {
        this.state.rules = HighlightRuleConfigUiStateModel.copyRules(rules);
      });
    }
  }

  onIntent(intent: ReadHighlightRuleIntent): void {
    switch (intent.kind) {
      case 'AddHighlightRule':
        this.mutate((): void => {
          this.state.showNewRule = true;
          this.state.editingRule = undefined;
        });
        break;
      case 'EditHighlightRule': {
        const rule: ReaderHighlightRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.editingRule = copyReaderHighlightRule(rule);
          this.state.showNewRule = false;
        });
        break;
      }
      case 'ToggleHighlightRule': {
        const rule: ReaderHighlightRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        const enabled: boolean = intent.boolValue;
        const next: ReaderHighlightRule[] = this.state.rules.map(
          (item: ReaderHighlightRule): ReaderHighlightRule => {
            if (item.id !== rule.id) {
              return item;
            }
            const copy: ReaderHighlightRule = copyReaderHighlightRule(item);
            copy.enabled = enabled;
            return copy;
          });
        this.saveRules(next);
        break;
      }
      case 'SaveHighlightRule': {
        const rule: ReaderHighlightRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        const current: ReaderHighlightRule[] = this.state.rules;
        let exists: boolean = false;
        for (let index = 0; index < current.length; index++) {
          const item = current[index];
          if (item !== undefined && item.id === rule.id) {
            exists = true;
            break;
          }
        }
        const next: ReaderHighlightRule[] = exists
          ? current.map((item: ReaderHighlightRule): ReaderHighlightRule =>
            item.id === rule.id ? copyReaderHighlightRule(rule) : item)
          : current.concat([copyReaderHighlightRule(rule)]);
        this.saveRules(next);
        break;
      }
      case 'DismissHighlightRuleEdit':
        this.mutate((): void => {
          this.state.editingRule = undefined;
          this.state.showNewRule = false;
        });
        break;
      case 'RequestDeleteHighlightRule': {
        const rule: ReaderHighlightRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.deleteRule = copyReaderHighlightRule(rule);
        });
        break;
      }
      case 'ConfirmDeleteHighlightRule': {
        const rule: ReaderHighlightRule | undefined = this.state.deleteRule;
        if (rule === undefined) {
          break;
        }
        const next: ReaderHighlightRule[] = this.state.rules.filter(
          (item: ReaderHighlightRule): boolean => item.id !== rule.id);
        this.saveRules(next);
        break;
      }
      case 'DismissDeleteHighlightRule':
        this.mutate((): void => {
          this.state.deleteRule = undefined;
        });
        break;
      case 'MoveHighlightRule':
        this.moveRule(intent.fromIndex, intent.toIndex);
        break;
      case 'SaveHighlightRuleOrder':
        this.saveRules(HighlightRuleConfigUiStateModel.copyRules(this.state.rules));
        break;
      case 'ImportHighlightRuleSource':
        this.importSource(intent.textValue);
        break;
      case 'OpenHighlightRuleImportPicker':
        this.emit(readHighlightRuleEffectOpenImportPicker());
        break;
      case 'HighlightRuleImportFileSelected':
        this.importFile(intent.textValue);
        break;
      case 'CancelHighlightRuleImport':
        this.mutate((): void => {
          this.state.importState = importStateIdle<ReaderHighlightRule>();
          this.state.presetImport = false;
        });
        break;
      case 'ToggleHighlightRuleImportSelection':
        this.toggleImportSelection(intent.index);
        break;
      case 'ToggleHighlightRuleImportAll':
        this.toggleImportAll(intent.boolValue);
        break;
      case 'UpdateHighlightRuleImportItem': {
        const rule: ReaderHighlightRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        this.updateImportItem(intent.index, rule);
        break;
      }
      case 'SaveImportedHighlightRules':
        this.saveImported();
        break;
      case 'ShowHighlightRulePresets':
        this.showPresets();
        break;
      case 'ExportHighlightRules':
        this.emit(readHighlightRuleEffectOpenExportPicker());
        break;
      case 'ExportHighlightRulesAsUrl':
        // 上游 `uploadRepository.upload(...)` → `context.sendToClip(url)`；本地无上传服务。
        this.emit(readHighlightRuleEffectShowToast(COPY_URL_UNAVAILABLE));
        break;
      case 'ExportHighlightRulesToFile':
        this.exportToFile(intent.textValue);
        break;
      default:
        break;
    }
  }

  /**
   * 拖动过程中的一次挪动（上游 `moveRule(from, to)`）。
   *
   * 严格照搬上游：`from` / `to` 任一越界就整支丢弃，**只改内存不落库**，
   * 落库由松手时的 `SaveHighlightRuleOrder` 负责。
   */
  private moveRule(from: number, to: number): void {
    const rules: ReaderHighlightRule[] = this.state.rules;
    if (from < 0 || from >= rules.length || to < 0 || to >= rules.length) {
      return;
    }
    const reordered: ReaderHighlightRule[] = HighlightRuleConfigUiStateModel.copyRules(rules);
    const picked: ReaderHighlightRule[] = reordered.splice(from, 1);
    if (picked.length === 0) {
      return;
    }
    const item: ReaderHighlightRule | undefined = picked[0];
    if (item === undefined) {
      return;
    }
    reordered.splice(to, 0, item);
    this.mutate((): void => {
      this.state.rules = reordered;
    });
  }

  /** 上游 `saveRules(rules)`：整表写入 → 用返回值刷新 → 清三个中间态。 */
  private saveRules(rules: ReaderHighlightRule[]): void {
    this.enqueue(async (): Promise<void> => {
      const saved: ReaderHighlightRule[] = await this.commit(rules);
      this.mutate((): void => {
        this.state.rules = HighlightRuleConfigUiStateModel.copyRules(saved);
        this.state.editingRule = undefined;
        this.state.showNewRule = false;
        this.state.deleteRule = undefined;
      });
    });
  }

  /** 上游 `showPresets()`：按 id 与库里比对出三态，只勾「新增」。 */
  private showPresets(): void {
    const presets: ReaderHighlightRule[] = ReaderHighlightRulePresets.rules();
    const oldById: Map<string, ReaderHighlightRule> = new Map<string, ReaderHighlightRule>();
    const current: ReaderHighlightRule[] = this.state.rules;
    for (let index = 0; index < current.length; index++) {
      const rule = current[index];
      if (rule !== undefined) {
        oldById.set(rule.id, rule);
      }
    }
    const items: ImportItemWrapper<ReaderHighlightRule>[] = [];
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset === undefined) {
        continue;
      }
      const oldRule: ReaderHighlightRule | undefined = oldById.get(preset.id);
      let status: ImportStatus = ImportStatus.New;
      if (oldRule !== undefined) {
        status = ReadHighlightRuleViewModel.sameRule(oldRule, preset)
          ? ImportStatus.Existing : ImportStatus.Update;
      }
      const item: ImportItemWrapper<ReaderHighlightRule> = importItemWrapperOf<ReaderHighlightRule>(
        copyReaderHighlightRule(preset));
      item.oldData = oldRule === undefined ? undefined : copyReaderHighlightRule(oldRule);
      item.status = status;
      item.isSelected = status === ImportStatus.New;
      items.push(item);
    }
    this.mutate((): void => {
      this.state.presetImport = true;
      this.state.importState = importStateSuccess<ReaderHighlightRule>('', items);
    });
  }

  /** 上游 `importSource(text)`：先 Loading，再异步解析；失败写 Error 并记日志。 */
  private importSource(text: string): void {
    this.mutate((): void => {
      this.state.importState = importStateLoading<ReaderHighlightRule>();
      this.state.presetImport = false;
    });
    this.enqueue(async (): Promise<void> => {
      let items: ImportItemWrapper<ReaderHighlightRule>[] = [];
      try {
        const parsed: ReaderHighlightRule[] = await this.importSourceAwait(text.trim());
        if (parsed.length === 0) {
          throw new Error(WRONG_FORMAT);
        }
        items = this.buildImportItems(parsed);
      } catch (error) {
        const message: string = error instanceof Error ? error.message : WRONG_FORMAT;
        console.error(`导入高亮规则失败\n${message}`);
        this.mutate((): void => {
          this.state.importState = importStateError<ReaderHighlightRule>(
            message.length > 0 ? message : WRONG_FORMAT);
        });
        return;
      }
      this.mutate((): void => {
        this.state.importState = importStateSuccess<ReaderHighlightRule>(text, items);
      });
    });
  }

  /** 上游 `importSourceAwait`：JSON 数组 / 单对象 / 绝对地址递归 / 其余格式不对。 */
  private async importSourceAwait(text: string): Promise<ReaderHighlightRule[]> {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      throw new Error(WRONG_FORMAT);
    }
    if (trimmed.startsWith('[')) {
      return ReadHighlightRuleViewModel.parseRuleArray(trimmed);
    }
    if (trimmed.startsWith('{')) {
      return [ReadHighlightRuleViewModel.parseRuleObject(trimmed)];
    }
    if (ReadHighlightRuleViewModel.isAbsUrl(trimmed)) {
      const body: string = await ReadHighlightRuleViewModel.fetchText(trimmed);
      return this.importSourceAwait(body);
    }
    throw new Error(WRONG_FORMAT);
  }

  /** 上游 `importFile(uri)`：读盘，空白判格式不对，其余交给 `importSource`。 */
  private importFile(path: string): void {
    this.enqueue(async (): Promise<void> => {
      const text: string | undefined = await readTextFromUri(path);
      if (text === undefined || text.trim().length === 0) {
        this.mutate((): void => {
          this.state.importState = importStateError<ReaderHighlightRule>(WRONG_FORMAT);
        });
        return;
      }
      this.importSource(text);
    });
  }

  private toggleImportSelection(index: number): void {
    const state: BaseImportUiState<ReaderHighlightRule> = this.state.importState;
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    if (index < 0 || index >= state.items.length) {
      return;
    }
    const items: ImportItemWrapper<ReaderHighlightRule>[] =
      HighlightRuleConfigUiStateModel.copyImportState(state).items;
    const item: ImportItemWrapper<ReaderHighlightRule> | undefined = items[index];
    if (item === undefined) {
      return;
    }
    item.isSelected = !item.isSelected;
    this.mutate((): void => {
      this.state.importState = importStateSuccess<ReaderHighlightRule>(state.source, items, state.version);
    });
  }

  private toggleImportAll(isSelected: boolean): void {
    const state: BaseImportUiState<ReaderHighlightRule> = this.state.importState;
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const items: ImportItemWrapper<ReaderHighlightRule>[] =
      HighlightRuleConfigUiStateModel.copyImportState(state).items;
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item !== undefined) {
        item.isSelected = isSelected;
      }
    }
    this.mutate((): void => {
      this.state.importState = importStateSuccess<ReaderHighlightRule>(state.source, items, state.version);
    });
  }

  /** 上游 `updateImportItem`：换掉 `data` 并把 `version` 自增（供界面判断「换了一条」）。 */
  private updateImportItem(index: number, rule: ReaderHighlightRule): void {
    const state: BaseImportUiState<ReaderHighlightRule> = this.state.importState;
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    if (index < 0 || index >= state.items.length) {
      return;
    }
    const items: ImportItemWrapper<ReaderHighlightRule>[] =
      HighlightRuleConfigUiStateModel.copyImportState(state).items;
    const item: ImportItemWrapper<ReaderHighlightRule> | undefined = items[index];
    if (item === undefined) {
      return;
    }
    item.data = copyReaderHighlightRule(rule);
    this.mutate((): void => {
      this.state.importState = importStateSuccess<ReaderHighlightRule>(
        state.source, items, state.version + 1);
    });
  }

  /** 上游 `saveImported()`：勾选内容按 id 覆盖旧规则，本地独有的保留。 */
  private saveImported(): void {
    const state: BaseImportUiState<ReaderHighlightRule> = this.state.importState;
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const importedRules: ReaderHighlightRule[] = [];
    for (let index = 0; index < state.items.length; index++) {
      const item = state.items[index];
      if (item !== undefined && item.isSelected) {
        importedRules.push(copyReaderHighlightRule(item.data));
      }
    }
    if (importedRules.length === 0) {
      return;
    }
    const importedById: Map<string, ReaderHighlightRule> = new Map<string, ReaderHighlightRule>();
    for (let index = 0; index < importedRules.length; index++) {
      const rule = importedRules[index];
      if (rule !== undefined) {
        importedById.set(rule.id, rule);
      }
    }
    const merged: ReaderHighlightRule[] = [];
    const current: ReaderHighlightRule[] = this.state.rules;
    for (let index = 0; index < current.length; index++) {
      const rule = current[index];
      if (rule === undefined) {
        continue;
      }
      const replacement: ReaderHighlightRule | undefined = importedById.get(rule.id);
      merged.push(replacement === undefined ? rule : copyReaderHighlightRule(replacement));
    }
    for (let index = 0; index < importedRules.length; index++) {
      const rule = importedRules[index];
      if (rule === undefined) {
        continue;
      }
      let exists: boolean = false;
      for (let scan = 0; scan < current.length; scan++) {
        const item = current[scan];
        if (item !== undefined && item.id === rule.id) {
          exists = true;
          break;
        }
      }
      if (!exists) {
        merged.push(copyReaderHighlightRule(rule));
      }
    }
    this.saveRules(merged);
    this.mutate((): void => {
      this.state.importState = importStateIdle<ReaderHighlightRule>();
      this.state.presetImport = false;
    });
  }

  /** 上游 `exportToFile(uri)`：写 JSON，成功与失败都只 toast。 */
  private exportToFile(path: string): void {
    this.enqueue(async (): Promise<void> => {
      const payload: string = JSON.stringify(
        HighlightRuleConfigUiStateModel.copyRules(this.state.rules), null, 2);
      const ok: boolean = await writeTextToUri(path, payload);
      this.emit(readHighlightRuleEffectShowToast(ok ? EXPORT_SUCCESS : ERROR_TEXT));
    });
  }

  /** 上游 `importSource` 里那一步：把解析结果与库里比对出三态，默认勾「新增 + 更新」。 */
  private buildImportItems(parsed: ReaderHighlightRule[]): ImportItemWrapper<ReaderHighlightRule>[] {
    const oldById: Map<string, ReaderHighlightRule> = new Map<string, ReaderHighlightRule>();
    const current: ReaderHighlightRule[] = this.state.rules;
    for (let index = 0; index < current.length; index++) {
      const rule = current[index];
      if (rule !== undefined) {
        oldById.set(rule.id, rule);
      }
    }
    const items: ImportItemWrapper<ReaderHighlightRule>[] = [];
    for (let index = 0; index < parsed.length; index++) {
      const rule = parsed[index];
      if (rule === undefined) {
        continue;
      }
      const oldRule: ReaderHighlightRule | undefined = oldById.get(rule.id);
      let status: ImportStatus = ImportStatus.New;
      if (oldRule !== undefined) {
        status = ReadHighlightRuleViewModel.sameRule(oldRule, rule)
          ? ImportStatus.Existing : ImportStatus.Update;
      }
      const item: ImportItemWrapper<ReaderHighlightRule> = importItemWrapperOf<ReaderHighlightRule>(
        copyReaderHighlightRule(rule));
      item.oldData = oldRule === undefined ? undefined : copyReaderHighlightRule(oldRule);
      item.status = status;
      item.isSelected = status !== ImportStatus.Existing;
      items.push(item);
    }
    return items;
  }

  private commit(rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> {
    const commitValue: HighlightRuleCommit | undefined = this.commitValue;
    if (commitValue === undefined) {
      throw new Error('ReadHighlightRuleViewModel 尚未 initialize');
    }
    return commitValue(rules);
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('ReadHighlightRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`高亮规则操作失败：${error.message}`);
      });
  }

  private snapshot(): HighlightRuleConfigUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: ReadHighlightRuleEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 上游 `oldRule != rule`：Kotlin data class 的等值比较，本地用序列化结果比。 */
  private static sameRule(left: ReaderHighlightRule, right: ReaderHighlightRule): boolean {
    return JSON.stringify(copyReaderHighlightRule(left)) === JSON.stringify(copyReaderHighlightRule(right));
  }

  /** 上游 `text.isAbsUrl()`：只认 http/https 两种前缀。 */
  private static isAbsUrl(text: string): boolean {
    return text.startsWith('http://') || text.startsWith('https://');
  }

  /** 上游 `okHttpClient.newCallResponseBody { url(text) }.decompressed().text()`。 */
  private static async fetchText(url: string): Promise<string> {
    // 上游 `#requestWithoutUA` 后缀表示「不要带默认 UA」；本地走全局客户端时用
    // `userAgent: false` 的派生会话表达同一语义，用完即关（批10 Q-1）。
    const withoutUa: boolean = url.endsWith('#requestWithoutUA');
    const target: string = withoutUa ? url.substring(0, url.length - '#requestWithoutUA'.length) : url;
    let response: HttpTextResponse;
    if (withoutUa) {
      const session = HttpClient.createSession({ userAgent: false, name: 'highlightRuleNoUa' });
      try {
        response = await HttpClient.fetchTextOn(session, target, 'GET', { 'accept': '*/*' },
          undefined, longHttpTimeout());
      } finally {
        HttpClient.close(session);
      }
    } else {
      response = await HttpClient.fetchText(target, 'GET', { 'accept': '*/*' },
        undefined, longHttpTimeout());
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw new Error(`HTTP ${response.statusCode}`);
    }
    if (response.text.length === 0) {
      throw new Error(WRONG_FORMAT);
    }
    return response.text;
  }

  private static parseRuleArray(text: string): ReaderHighlightRule[] {
    let parsed: Object;
    try {
      parsed = JSON.parse(text) as Object;
    } catch (error) {
      throw new Error(WRONG_FORMAT);
    }
    if (!Array.isArray(parsed)) {
      throw new Error(WRONG_FORMAT);
    }
    const list: ReaderHighlightRule[] = [];
    const source = parsed as ReaderHighlightRule[];
    for (let index = 0; index < source.length; index++) {
      const item = source[index];
      if (item === undefined || item === null) {
        continue;
      }
      list.push(ReadHighlightRuleViewModel.normalizeParsed(item));
    }
    return list;
  }

  private static parseRuleObject(text: string): ReaderHighlightRule {
    let parsed: Object;
    try {
      parsed = JSON.parse(text) as Object;
    } catch (error) {
      throw new Error(WRONG_FORMAT);
    }
    if (Array.isArray(parsed)) {
      throw new Error(WRONG_FORMAT);
    }
    return ReadHighlightRuleViewModel.normalizeParsed(parsed as ReaderHighlightRule);
  }

  /**
   * 把 JSON 里的裸对象补成完整规则。
   *
   * 上游走 GSON 反序列化 `HighlightRule`，实体字段有默认值，缺字段会被补上；
   * 本地 `JSON.parse` 得到的是缺字段的对象，直接交给仓储 `sanitizeRule` 也能收敛，
   * 但 `name` / `pattern` 缺失会变成空串、`id` 会按时间戳生成——这正是上游的行为
   * （`sanitizeRule` 里 name/pattern 兜空、id 兜时间戳），所以这里只补必填的类型壳。
   */
  private static normalizeParsed(rule: ReaderHighlightRule): ReaderHighlightRule {
    const copy: ReaderHighlightRule = copyReaderHighlightRule(rule);
    copy.id = typeof rule.id === 'string' ? rule.id : '';
    copy.name = typeof rule.name === 'string' ? rule.name : '';
    copy.pattern = typeof rule.pattern === 'string' ? rule.pattern : '';
    copy.targetScope = typeof rule.targetScope === 'number' ? rule.targetScope : 0;
    copy.enabled = typeof rule.enabled === 'boolean' ? rule.enabled : true;
    copy.position = typeof rule.position === 'number' ? rule.position : 0;
    copy.underlineMode = typeof rule.underlineMode === 'number' ? rule.underlineMode : 0;
    return copy;
  }
}
