/**
 * AI 提示词设置页状态容器。
 *
 * 逐项对齐上游 `ui/config/ai/prompt/AiPromptConfigViewModel.kt`（249 行，全文）：
 *   - `init` 里按固定顺序遍历 8 条任务元数据，逐条读该任务的预设，`currentPrompt`
 *     取预设里的提示词、取不到才回落到默认提示词；单条读失败只影响该条，不发提示；
 *   - 七个 Intent 里四个只改内存状态，`SavePrompt` / `ResetPrompt` / `RestoreAllDefaults`
 *     三个走网关写盘；
 *   - `RestoreAllDefaults` 是**串行 for 循环**，单条失败不中断，全部跑完再统一重建整表。
 *
 * 本地与上游的形态差异（都是平台差异，不是简化）：
 *   1. 上游 `state.activeDialog` 是密封接口，本地用 `kind` 判别字段承载（契约已定）；
 *   2. 上游 `nameResId`/`descResId` 由 `stringResource()` 在 Composable 里解析，本地没有
 *      资源 id 概念，8 条任务名与描述在元数据里直接写中文（与本仓其余 AI 页一致）；
 *   3. 上游 `appCtx.getString(defaultPromptResId)`，本地走
 *      `appContext().resourceManager.getStringByNameSync(资源名)`——默认提示词是长段
 *      英文原文，只有放进 `resources/base/element/string.json` 才与
 *      `BookshelfAutoGroupPromptGatewayImpl` 取 `ai_prompt_default_bookshelf_auto_group`
 *      的方式一致，不在这里再内联一份；
 *   4. 上游 `savePrompt` 成功走 `toastOnUi`、失败走 `ShowMessage` Effect，本地两个出口
 *      都是页面的 `onToast`，所以统一走 Effect（对用户可见结果相同）。
 */

import {
  AiPromptConfigDialog,
  AiPromptConfigEffect,
  AiPromptConfigIntent,
  AiPromptConfigUiState,
  AiPromptTaskItem,
  aiPromptConfigDialogEditPrompt,
  aiPromptConfigDialogRestoreAllConfirm,
  aiPromptConfigEffectShowMessage,
  emptyAiPromptConfigUiState
} from '../domain/contract/AiPromptConfigContract';
import { AiProfileGateway } from '../domain/gateway/AiProfileGateway';
import { AiTaskPresetConfig } from '../ai/AiProfileRepository';
import {
  AI_TASK_ANALYZE_SPEECH,
  AI_TASK_BOOKSHELF_AUTO_GROUP,
  AI_TASK_CHAT,
  AI_TASK_CLEAN_SELECTION,
  AI_TASK_IDENTIFY_CHARACTERS,
  AI_TASK_SUMMARIZE_CHAPTER,
  AI_TASK_TEXT_FACTORY,
  AI_TASK_TRANSLATE_CHAPTER
} from '../model/AiGeneration';
import { DEFAULT_TEMPERATURE } from '../domain/model/TranslationConstants';
import { appContext, hasAppContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';

/** 上游 `R.string.ai_config_saved_success`（`values-zh-rCN`：配置已保存）。 */
const SAVED_TEXT: string = '配置已保存';
/** 上游 `R.string.ai_config_save_failed`（保存配置失败）。 */
const SAVE_FAILED_TEXT: string = '保存配置失败';
/** 上游 `R.string.ai_prompt_reset_success`（提示词已重置为默认）。 */
const RESET_SUCCESS_TEXT: string = '提示词已重置为默认';
/** 上游 `R.string.ai_prompt_restored_all`（所有提示词已恢复为默认值）。 */
const RESTORED_ALL_TEXT: string = '所有提示词已恢复为默认值';

/**
 * 上游 `private data class TaskPromptMeta`。
 *
 * `defaultPromptResName` 是本地资源名（`string.json` 的 `name`），
 * 对应上游的 `defaultPromptResId`。
 */
interface PromptTaskMeta {
  taskType: string;
  name: string;
  description: string;
  defaultPromptResName: string;
}

/**
 * 上游 `taskPromptMetas`：**8 条，顺序即页面顺序**。
 *
 * 任务名与描述逐字取 `values-zh-rCN/strings.xml` 的 `ai_prompt_task_*` 与
 * `ai_prompt_task_*_desc`；默认提示词取 `values/strings.xml` 的 `ai_prompt_default_*`，
 * 本地放在 `resources/base/element/string.json`。
 */
const TASK_PROMPT_METAS: PromptTaskMeta[] = [
  {
    taskType: AI_TASK_CHAT,
    name: '对话',
    description: 'AI 对话的系统提示词',
    defaultPromptResName: 'ai_prompt_default_chat'
  },
  {
    taskType: AI_TASK_TRANSLATE_CHAPTER,
    name: '翻译',
    description: '章节翻译的系统提示词',
    defaultPromptResName: 'ai_prompt_default_translate'
  },
  {
    taskType: AI_TASK_SUMMARIZE_CHAPTER,
    name: '章节梗概',
    description: '章节摘要的系统提示词',
    defaultPromptResName: 'ai_prompt_default_summary'
  },
  {
    taskType: AI_TASK_CLEAN_SELECTION,
    name: '文本净化',
    description: '清除文本中意外噪声的系统提示词',
    defaultPromptResName: 'ai_prompt_default_clean'
  },
  {
    taskType: AI_TASK_TEXT_FACTORY,
    name: '文本工厂',
    description: '小说文本处理的系统提示词',
    defaultPromptResName: 'ai_prompt_default_text_factory'
  },
  {
    taskType: AI_TASK_ANALYZE_SPEECH,
    name: '朗读分片分析',
    description: '识别发言人、旁白、情感和稳定的朗读片段',
    defaultPromptResName: 'ai_prompt_default_analyze_speech'
  },
  {
    taskType: AI_TASK_IDENTIFY_CHARACTERS,
    name: '人物识别',
    description: '读取已下载章节并建议稳定的人物档案',
    defaultPromptResName: 'ai_prompt_default_identify_characters'
  },
  {
    taskType: AI_TASK_BOOKSHELF_AUTO_GROUP,
    name: '书架自动分组',
    description: '根据公开书架信息生成一致的分组方案',
    defaultPromptResName: 'ai_prompt_default_bookshelf_auto_group'
  }
];

/** 状态的本地可变实现（字段全部可写，供容器内部更新）。 */
export class AiPromptConfigUiStateModel implements AiPromptConfigUiState {
  loading: boolean = true;
  items: AiPromptTaskItem[] = [];
  activeDialog: AiPromptConfigDialog | undefined = undefined;

  constructor(source?: AiPromptConfigUiState) {
    if (source !== undefined) {
      this.loading = source.loading;
      this.items = copyItems(source.items);
      this.activeDialog = source.activeDialog === undefined ? undefined : copyDialog(source.activeDialog);
    }
  }
}

export type AiPromptConfigStateSink = (state: AiPromptConfigUiState) => void;
export type AiPromptConfigEffectSink = (effect: AiPromptConfigEffect) => void;

export class AiPromptConfigViewModel {
  private gateway: AiProfileGateway;
  private state: AiPromptConfigUiStateModel = new AiPromptConfigUiStateModel(emptyAiPromptConfigUiState());
  private stateSink: AiPromptConfigStateSink | undefined = undefined;
  private effectSink: AiPromptConfigEffectSink | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  constructor(gateway: AiProfileGateway) {
    this.gateway = gateway;
  }

  /** 绑状态出口；立刻回灌一次当前快照，对齐上游 `StateFlow` 的「订阅即得当前值」。 */
  bindStateSink(sink: AiPromptConfigStateSink): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: AiPromptConfigEffectSink): void {
    this.effectSink = sink;
  }

  currentState(): AiPromptConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 上游 `init { viewModelScope.launch { ... } }`。 */
  initialize(): void {
    if (this.initialized || this.disposed) {
      return;
    }
    this.initialized = true;
    this.enqueue(async () => {
      await this.load();
    });
  }

  onIntent(intent: AiPromptConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async () => {
      await this.applyIntent(intent);
    });
  }

  private async applyIntent(intent: AiPromptConfigIntent): Promise<void> {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'OpenPromptDialog') {
      this.state.activeDialog = aiPromptConfigDialogEditPrompt(intent.taskType, intent.prompt);
      this.notifyState();
      return;
    }
    if (intent.kind === 'UpdateDialogPrompt') {
      const current = this.state.activeDialog;
      // 上游 `activeDialog as? EditPrompt ?: return`：不是编辑态就什么也不做。
      if (current !== undefined && current.kind === 'EditPrompt') {
        this.state.activeDialog = aiPromptConfigDialogEditPrompt(current.taskType, intent.prompt);
        this.notifyState();
      }
      return;
    }
    if (intent.kind === 'CloseDialog') {
      this.state.activeDialog = undefined;
      this.notifyState();
      return;
    }
    if (intent.kind === 'OpenRestoreAllDialog') {
      this.state.activeDialog = aiPromptConfigDialogRestoreAllConfirm();
      this.notifyState();
      return;
    }
    if (intent.kind === 'SavePrompt') {
      await this.savePrompt(intent.taskType, intent.prompt);
      return;
    }
    if (intent.kind === 'ResetPrompt') {
      await this.resetPrompt(intent.taskType);
      return;
    }
    if (intent.kind === 'RestoreAllDefaults') {
      await this.restoreAllDefaults();
    }
  }

  /** 上游 `init` 的 `map`：逐条读预设，读失败只影响该条。 */
  private async load(): Promise<void> {
    const items: AiPromptTaskItem[] = [];
    for (const meta of TASK_PROMPT_METAS) {
      const defaultPrompt = this.resolveDefaultPrompt(meta);
      const config = await this.readPreset(meta.taskType);
      items.push({
        taskType: meta.taskType,
        name: meta.name,
        description: meta.description,
        defaultPrompt: defaultPrompt,
        currentPrompt: config === undefined ? defaultPrompt : config.promptTemplate
      });
    }
    if (this.disposed) {
      return;
    }
    this.state.loading = false;
    this.state.items = items;
    this.notifyState();
  }

  /**
   * 上游 `resolveDefaultPrompt(meta) = appCtx.getString(meta.defaultPromptResId)`。
   *
   * 取不到资源时返回空串并把原因记进日志，不让异常把整页卡在 loading
   * （上游此处不会失败：resId 是编译期常量；本地资源名是字符串，写错了只有运行时才知道）。
   */
  private resolveDefaultPrompt(meta: PromptTaskMeta): string {
    if (!hasAppContext()) {
      AppLog.put(`AI 提示词设置：应用上下文未就绪，读不到 ${meta.defaultPromptResName}`);
      return '';
    }
    try {
      return appContext().resourceManager.getStringByNameSync(meta.defaultPromptResName);
    } catch (error) {
      AppLog.put(`AI 提示词设置：读取资源 ${meta.defaultPromptResName} 失败`, error);
      return '';
    }
  }

  /** 上游 `runCatching { getTaskPreset(taskType) }.getOrNull()`。 */
  private async readPreset(taskType: string): Promise<AiTaskPresetConfig | undefined> {
    try {
      return await this.gateway.getTaskPreset(taskType);
    } catch (error) {
      AppLog.put(`AI 提示词设置：读取 ${taskType} 预设失败`, error);
      return undefined;
    }
  }

  /** 上游 `savePrompt(taskType, prompt)`。 */
  private async savePrompt(taskType: string, prompt: string): Promise<void> {
    try {
      const existing: AiTaskPresetConfig | undefined = await this.gateway.getTaskPreset(taskType);
      await this.gateway.saveTaskPreset(taskType, prompt, readTemperature(existing),
        readMaxOutputTokens(existing));
      if (this.disposed) {
        return;
      }
      this.state.items = replaceItemPrompt(this.state.items, taskType, prompt);
      this.state.activeDialog = undefined;
      this.notifyState();
      this.emit(aiPromptConfigEffectShowMessage(SAVED_TEXT));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = errorMessageOf(error);
      AppLog.put(`AI 提示词设置：保存 ${taskType} 提示词失败：${message}`, error);
      this.emit(aiPromptConfigEffectShowMessage(
        message.length > 0 ? message : SAVE_FAILED_TEXT
      ));
    }
  }

  /** 上游 `resetPrompt(taskType)`：单条恢复默认，**不关对话框**（本支没有对话框）。 */
  private async resetPrompt(taskType: string): Promise<void> {
    const meta = findMeta(taskType);
    if (meta === undefined) {
      return;
    }
    const defaultPrompt = this.resolveDefaultPrompt(meta);
    try {
      const existing: AiTaskPresetConfig | undefined = await this.gateway.getTaskPreset(taskType);
      await this.gateway.saveTaskPreset(taskType, defaultPrompt, readTemperature(existing),
        readMaxOutputTokens(existing));
      if (this.disposed) {
        return;
      }
      this.state.items = replaceItemPrompt(this.state.items, taskType, defaultPrompt);
      this.notifyState();
      this.emit(aiPromptConfigEffectShowMessage(RESET_SUCCESS_TEXT));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = errorMessageOf(error);
      AppLog.put(`AI 提示词设置：重置 ${taskType} 提示词失败：${message}`, error);
      this.emit(aiPromptConfigEffectShowMessage(
        message.length > 0 ? message : SAVE_FAILED_TEXT
      ));
    }
  }

  /** 上游 `restoreAllDefaults()`：串行逐条写盘，单条失败不中断。 */
  private async restoreAllDefaults(): Promise<void> {
    let allSuccess: boolean = true;
    for (const meta of TASK_PROMPT_METAS) {
      const defaultPrompt = this.resolveDefaultPrompt(meta);
      try {
        const existing: AiTaskPresetConfig | undefined = await this.gateway.getTaskPreset(meta.taskType);
        await this.gateway.saveTaskPreset(meta.taskType, defaultPrompt, readTemperature(existing),
          readMaxOutputTokens(existing));
      } catch (error) {
        allSuccess = false;
        AppLog.put(`AI 提示词设置：恢复 ${meta.taskType} 默认提示词失败`, error);
      }
    }
    if (this.disposed) {
      return;
    }
    // 上游循环后无条件整表重建（不管成功失败），把每条 currentPrompt 换成默认值。
    this.state.items = rebuildItemsWithDefaults((meta: PromptTaskMeta): string => {
      return this.resolveDefaultPrompt(meta);
    });
    this.state.activeDialog = undefined;
    this.notifyState();
    this.emit(aiPromptConfigEffectShowMessage(
      allSuccess ? RESTORED_ALL_TEXT : SAVE_FAILED_TEXT
    ));
  }

  /** 逐字段重建快照（ArkTS 不能对 interface 做对象展开）。 */
  private snapshot(): AiPromptConfigUiState {
    const source = this.state;
    return {
      loading: source.loading,
      items: copyItems(source.items),
      activeDialog: source.activeDialog === undefined ? undefined : copyDialog(source.activeDialog)
    };
  }

  private notifyState(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: AiPromptConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 串行化，避免两个 Intent 并发改同一份状态。 */
  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put(`AI 提示词设置容器任务失败：${error.message}`, error);
    });
  }
}

function findMeta(taskType: string): PromptTaskMeta | undefined {
  for (const meta of TASK_PROMPT_METAS) {
    if (meta.taskType === taskType) {
      return meta;
    }
  }
  return undefined;
}

/** 上游 `items.map { if (it.taskType == taskType) it.copy(currentPrompt = prompt) else it }`。 */
function replaceItemPrompt(items: AiPromptTaskItem[], taskType: string,
  prompt: string): AiPromptTaskItem[] {
  const next: AiPromptTaskItem[] = [];
  for (const item of items) {
    if (item.taskType === taskType) {
      next.push({
        taskType: item.taskType,
        name: item.name,
        description: item.description,
        defaultPrompt: item.defaultPrompt,
        currentPrompt: prompt
      });
    } else {
      next.push(copyItem(item));
    }
  }
  return next;
}

/** 上游 `restoreAllDefaults` 循环后的整表重建：8 条全部按元数据重新构造。 */
function rebuildItemsWithDefaults(resolve: (meta: PromptTaskMeta) => string): AiPromptTaskItem[] {
  const next: AiPromptTaskItem[] = [];
  for (const meta of TASK_PROMPT_METAS) {
    const defaultPrompt = resolve(meta);
    next.push({
      taskType: meta.taskType,
      name: meta.name,
      description: meta.description,
      defaultPrompt: defaultPrompt,
      currentPrompt: defaultPrompt
    });
  }
  return next;
}

function copyItem(source: AiPromptTaskItem): AiPromptTaskItem {
  return {
    taskType: source.taskType,
    name: source.name,
    description: source.description,
    defaultPrompt: source.defaultPrompt,
    currentPrompt: source.currentPrompt
  };
}

function copyItems(source: AiPromptTaskItem[]): AiPromptTaskItem[] {
  const next: AiPromptTaskItem[] = [];
  for (const item of source) {
    next.push(copyItem(item));
  }
  return next;
}

function copyDialog(source: AiPromptConfigDialog): AiPromptConfigDialog {
  if (source.kind === 'EditPrompt') {
    return aiPromptConfigDialogEditPrompt(source.taskType, source.currentPrompt);
  }
  return aiPromptConfigDialogRestoreAllConfirm();
}

/** 上游 `config?.params?.temperature ?: TranslationConstants.DEFAULT_TEMPERATURE`。 */
function readTemperature(config: AiTaskPresetConfig | undefined): number {
  if (config === undefined) {
    return DEFAULT_TEMPERATURE;
  }
  const value = config.params.temperature;
  return value === undefined ? DEFAULT_TEMPERATURE : value;
}

/** 上游 `config?.params?.maxOutputTokens ?: 0`。 */
function readMaxOutputTokens(config: AiTaskPresetConfig | undefined): number {
  if (config === undefined) {
    return 0;
  }
  const value = config.params.maxOutputTokens;
  return value === undefined ? 0 : value;
}

function errorMessageOf(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}
