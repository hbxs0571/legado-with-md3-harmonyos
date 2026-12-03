/**
 * 生成书库自动分组计划（上游 `domain/usecase/GenerateBookshelfAutoGroupPlanUseCase.kt`，487 行）。
 *
 * 职责：把书架上的书分批喂给模型，让模型按语义分组，再把各批结果合并成一份计划。
 *
 * **与上游的四处结构差异**（都不是简化）：
 * 1. **`Flow` → 回调**。上游 `onProgress: (BookshelfAutoGroupProgress) -> Unit` 本来就是回调，
 *    这里保持同形；`suspend` 在 ArkTS 里就是 `async`。
 * 2. **`preset.runtimeOptions.maxInputChars` 不存在**。本地 `AiTaskPresetConfig`
 *    （`ai/AiProfileRepository.ets:42`）只有 `id`/`taskType`/`name`/`model`/`promptTemplate`/`params`，
 *    没有上游的 `runtimeOptions`；所以输入预算的字符上限直接取 `AI_DEFAULT_MAX_INPUT_CHARS`（10000，
 *    与上游 `DEFAULT_MAX_INPUT_CHARS` 同值）。字节上限仍按「上下文窗口 − 输出预留」算，口径不变。
 * 3. **`gson.toJson` 换成 `JSON.stringify`**：本地的提示词拼装只需要「对象数组 → JSON 字符串」，
 *    键顺序由对象字面量保证（与 Gson 的字段声明顺序同效）。
 * 4. **`utf8Length` 手算**。上游用 `toByteArray(UTF_8).size`；本地没有同步的「只求长度」API，
 *    用 `util.TextEncoder` 编码后取 `byteLength`，与上游同口径（编码一次，不做二次转换）。
 */
import { Context } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { appContainer } from '../../di/AppContainer';
import {
  AiGenerateRequest, AiGenerationParams, AiMessage, AiModelConfig,
  AI_REASONING_HIGH, AI_REASONING_OFF, AI_ROLE_SYSTEM, AI_ROLE_USER,
  AI_TASK_BOOKSHELF_AUTO_GROUP, AI_TASK_CHAT, AI_TASK_SUMMARIZE_BOOK,
  AI_TASK_SUMMARIZE_CHAPTER, AI_TASK_TEXT_FACTORY
} from '../../model/AiGeneration';
import { AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { aiTextGateway } from '../../ai/AiTextGateway';
import {
  BookshelfAutoGroupBook, BookshelfAutoGroupErrorReason, BookshelfAutoGroupException,
  BookshelfAutoGroupIgnoredBook, BookshelfAutoGroupOptions, BookshelfAutoGroupPlan,
  BookshelfAutoGroupPlanBook, BookshelfAutoGroupPlanGroup, BookshelfAutoGroupPreflight,
  BookshelfAutoGroupProgress, BookshelfAutoGroupSource
} from '../model/BookshelfAutoGroup';
import { BookshelfAutoGroupPromptText } from '../model/BookshelfAutoGroupPromptText';
import { BookshelfAutoGroupPlanParser } from './BookshelfAutoGroupPlanParser';

/** 上游 `DEFAULT_MAX_INPUT_CHARS`。 */
export const AUTO_GROUP_DEFAULT_MAX_INPUT_CHARS: number = 10000;
/** 上游 `DEFAULT_OUTPUT_RESERVE`。 */
export const AUTO_GROUP_DEFAULT_OUTPUT_RESERVE: number = 4096;
/** 上游 `MIN_INPUT_CHARS`。 */
export const AUTO_GROUP_MIN_INPUT_CHARS: number = 512;
/** 上游 `MAX_BOOKS_PER_BATCH`。 */
export const AUTO_GROUP_MAX_BOOKS_PER_BATCH: number = 30;
/** 上游 `SHARED_GROUP_NAMES_RESERVE_CHARS`。 */
export const AUTO_GROUP_SHARED_NAMES_RESERVE_CHARS: number = 640;
/** 上游 `SHARED_GROUP_NAMES_RESERVE_UTF8_BYTES`。 */
export const AUTO_GROUP_SHARED_NAMES_RESERVE_UTF8_BYTES: number = 640;
/** 上游 `AUTO_GROUP_TEMPERATURE`。 */
export const AUTO_GROUP_TEMPERATURE: number = 0.3;

/** 上游 `toPromptJson` 里 `mapOf("id" to id, "reason" to reason)` 的本地落位。 */
interface PromptBookRef {
  id: string;
  reason: string;
}

/** 上游 `toPromptJson` 里 `mapOf("name" ... "description" ... "books" ...)` 的本地落位。 */
interface PromptGroupRef {
  name: string;
  description: string;
  books: PromptBookRef[];
}

/** 上游 `toPromptJson` 的整个根对象。 */
interface PromptPlanJson {
  groups: PromptGroupRef[];
  ignoredBooks: PromptBookRef[];
}

/** 上游私有 `PromptBook`：发给模型的短 id + 原书。 */
interface PromptBook {
  id: string;
  book: BookshelfAutoGroupBook;
}

/** 上游私有 `InputBudget`：字符数与 UTF-8 字节数两道闸。 */
interface InputBudget {
  maxChars: number;
  maxUtf8Bytes: number;
}

/** 上游 `InputBudget.effectiveCharLimit`。 */
function effectiveCharLimit(budget: InputBudget): number {
  return Math.min(budget.maxChars, budget.maxUtf8Bytes);
}

/** 上游 `String.toByteArray(UTF_8).size`。 */
function utf8Length(text: string): number {
  return new util.TextEncoder().encodeInto(text).byteLength;
}

/** 上游 `InputBudget.fits(systemPrompt, userPrompt)`：字符与字节两道都要过。 */
function budgetFits(budget: InputBudget, systemPrompt: string, userPrompt: string): boolean {
  const charCount: number = systemPrompt.length + userPrompt.length;
  if (charCount > budget.maxChars) {
    return false;
  }
  const bytes: number = utf8Length(systemPrompt) + utf8Length(userPrompt);
  return bytes <= budget.maxUtf8Bytes;
}

/** 上游 `PromptBook.toPromptMap(includeBookIntro)`：空字段整条不发，省 token。 */
function promptMapOf(promptBook: PromptBook, includeBookIntro: boolean): Record<string, Object> {
  const out: Record<string, Object> = {};
  out['id'] = promptBook.id;
  out['name'] = promptBook.book.name;
  if (promptBook.book.author.trim().length > 0) {
    out['author'] = promptBook.book.author;
  }
  if (promptBook.book.kind.trim().length > 0) {
    out['kind'] = promptBook.book.kind;
  }
  if (includeBookIntro && promptBook.book.intro.trim().length > 0) {
    out['intro'] = promptBook.book.intro;
  }
  if (promptBook.book.currentGroupNames.length > 0) {
    out['currentGroups'] = promptBook.book.currentGroupNames;
  }
  return out;
}

/** 上游 `BookshelfAutoGroupPlan.toPromptJson(books)`：改稿时把当前计划回灌给模型。 */
function planToPromptJson(plan: BookshelfAutoGroupPlan, books: PromptBook[]): string {
  const idsByUrl: Map<string, string> = new Map<string, string>();
  for (let index = 0; index < books.length; index++) {
    idsByUrl.set(books[index].book.bookUrl, books[index].id);
  }
  const groups: PromptGroupRef[] = [];
  for (let index = 0; index < plan.groups.length; index++) {
    const group = plan.groups[index];
    const promptBooks: PromptBookRef[] = [];
    for (let bookIndex = 0; bookIndex < group.books.length; bookIndex++) {
      const book = group.books[bookIndex];
      const id: string | undefined = idsByUrl.get(book.bookUrl);
      if (id !== undefined) {
        const ref: PromptBookRef = { id: id, reason: book.reason };
        promptBooks.push(ref);
      }
    }
    if (promptBooks.length > 0) {
      const ref: PromptGroupRef = {
        name: group.name, description: group.description, books: promptBooks
      };
      groups.push(ref);
    }
  }
  const ignored: PromptBookRef[] = [];
  const ignoredBooks: BookshelfAutoGroupIgnoredBook[] =
    plan.ignoredBooks === undefined ? [] : plan.ignoredBooks;
  for (let index = 0; index < ignoredBooks.length; index++) {
    const book = ignoredBooks[index];
    const id: string | undefined = idsByUrl.get(book.bookUrl);
    if (id !== undefined) {
      const ref: PromptBookRef = { id: id, reason: book.reason };
      ignored.push(ref);
    }
  }
  const root: PromptPlanJson = { groups: groups, ignoredBooks: ignored };
  return JSON.stringify(root);
}

export class GenerateBookshelfAutoGroupPlanUseCase {
  private readonly parser: BookshelfAutoGroupPlanParser = new BookshelfAutoGroupPlanParser();

  /** 上游 `loadSource()`：交给网关（它负责私密分组与在架过滤）。 */
  async loadSource(): Promise<BookshelfAutoGroupSource> {
    return await appContainer().bookshelfAutoGroupGateway.loadSource();
  }

  /**
   * 预估（上游 `preflight(...)`）：不调模型，只算「会分几批、每批多少字」。
   *
   * 与 `generate` 用**同一套**分批逻辑，所以预估批数就是实际请求数 —— 两者若各写一份，
   * 用户看到的「预计 N 次请求」迟早和实际不符。
   */
  async preflight(source: BookshelfAutoGroupSource, groupingInstruction: string = '',
    options: BookshelfAutoGroupOptions = {}): Promise<BookshelfAutoGroupPreflight> {
    GenerateBookshelfAutoGroupPlanUseCase.validateSource(source);
    const analysisSource: BookshelfAutoGroupSource =
      GenerateBookshelfAutoGroupPlanUseCase.forAnalysis(source, options);
    if (analysisSource.books.length === 0) {
      return { analyzedBookCount: 0, effectiveInputCharLimit: 0, estimatedRequestCount: 0 };
    }
    const promptText: BookshelfAutoGroupPromptText =
      appContainer().bookshelfAutoGroupPromptGateway.getPromptText();
    const preset: AiTaskPresetConfig = await this.resolvePreset();
    const systemPrompt: string = GenerateBookshelfAutoGroupPlanUseCase.resolveSystemPrompt(preset, promptText);
    const inputBudget: InputBudget = GenerateBookshelfAutoGroupPlanUseCase.effectiveInputBudget(preset);
    const batches: PromptBook[][] = this.createBatches(analysisSource,
      GenerateBookshelfAutoGroupPlanUseCase.batchInputBudget(inputBudget), systemPrompt,
      (books: PromptBook[]) => GenerateBookshelfAutoGroupPlanUseCase.buildGeneratePrompt(
        analysisSource, books, groupingInstruction, [], options, promptText));
    return {
      analyzedBookCount: analysisSource.books.length,
      effectiveInputCharLimit: effectiveCharLimit(inputBudget),
      estimatedRequestCount: batches.length
    };
  }

  /**
   * 生成（上游 `generate(...)`）。
   *
   * 每批之间把「已经提议过的组名」带给下一批（`fitSharedGroupNames` 按预算裁剪），
   * 让模型尽量复用已有组名，避免「奇幻」「奇幻小说」「玄幻」三组同义并存。
   */
  async generate(source: BookshelfAutoGroupSource, groupingInstruction: string,
    options: BookshelfAutoGroupOptions = {},
    onProgress: (progress: BookshelfAutoGroupProgress) => void = () => {}): Promise<BookshelfAutoGroupPlan> {
    GenerateBookshelfAutoGroupPlanUseCase.validateSource(source);
    const analysisSource: BookshelfAutoGroupSource =
      GenerateBookshelfAutoGroupPlanUseCase.forAnalysis(source, options);
    if (analysisSource.books.length === 0) {
      return { groups: [] };
    }
    const promptText: BookshelfAutoGroupPromptText =
      appContainer().bookshelfAutoGroupPromptGateway.getPromptText();
    const preset: AiTaskPresetConfig = await this.resolvePreset();
    const systemPrompt: string = GenerateBookshelfAutoGroupPlanUseCase.resolveSystemPrompt(preset, promptText);
    const inputBudget: InputBudget = GenerateBookshelfAutoGroupPlanUseCase.effectiveInputBudget(preset);
    const batches: PromptBook[][] = this.createBatches(analysisSource,
      GenerateBookshelfAutoGroupPlanUseCase.batchInputBudget(inputBudget), systemPrompt,
      (books: PromptBook[]) => GenerateBookshelfAutoGroupPlanUseCase.buildGeneratePrompt(
        analysisSource, books, groupingInstruction, [], options, promptText));

    const plans: BookshelfAutoGroupPlan[] = [];
    const proposedGroupNames: Set<string> = new Set<string>();
    for (let index = 0; index < batches.length; index++) {
      const batch: PromptBook[] = batches[index];
      onProgress({ currentBatch: index + 1, totalBatches: batches.length });
      const sharedGroupNames: string[] = GenerateBookshelfAutoGroupPlanUseCase.fitSharedGroupNames(
        proposedGroupNames, inputBudget, systemPrompt,
        (names: string[]) => GenerateBookshelfAutoGroupPlanUseCase.buildGeneratePrompt(
          analysisSource, batch, groupingInstruction, names, options, promptText));
      const plan: BookshelfAutoGroupPlan = await this.generateBatch(preset, systemPrompt,
        GenerateBookshelfAutoGroupPlanUseCase.buildGeneratePrompt(analysisSource, batch,
          groupingInstruction, sharedGroupNames, options, promptText),
        batch, analysisSource.existingGroupNames, options);
      plans.push(plan);
      for (let groupIndex = 0; groupIndex < plan.groups.length; groupIndex++) {
        proposedGroupNames.add(plan.groups[groupIndex].name);
      }
    }
    return GenerateBookshelfAutoGroupPlanUseCase.mergePlans(plans, analysisSource);
  }

  /**
   * 按用户指令改稿（上游 `revise(...)`）。
   *
   * 与 `generate` 的唯一结构差别：提示词换成「当前计划 + 修改要求」，且起始的组名集合
   * 取当前计划里的组名（不是空集）—— 否则改稿会让模型把已有的好组名也换掉。
   */
  async revise(source: BookshelfAutoGroupSource, currentPlan: BookshelfAutoGroupPlan,
    instruction: string, options: BookshelfAutoGroupOptions = {},
    onProgress: (progress: BookshelfAutoGroupProgress) => void = () => {}): Promise<BookshelfAutoGroupPlan> {
    if (instruction.trim().length === 0) {
      throw new Error('Revision instruction is required');
    }
    GenerateBookshelfAutoGroupPlanUseCase.validateSource(source);
    const analysisSource: BookshelfAutoGroupSource =
      GenerateBookshelfAutoGroupPlanUseCase.forAnalysis(source, options);
    if (analysisSource.books.length === 0) {
      return { groups: [] };
    }
    const promptText: BookshelfAutoGroupPromptText =
      appContainer().bookshelfAutoGroupPromptGateway.getPromptText();
    const preset: AiTaskPresetConfig = await this.resolvePreset();
    const systemPrompt: string = GenerateBookshelfAutoGroupPlanUseCase.resolveSystemPrompt(preset, promptText);
    const inputBudget: InputBudget = GenerateBookshelfAutoGroupPlanUseCase.effectiveInputBudget(preset);
    const batches: PromptBook[][] = this.createBatches(analysisSource,
      GenerateBookshelfAutoGroupPlanUseCase.batchInputBudget(inputBudget), systemPrompt,
      (books: PromptBook[]) => GenerateBookshelfAutoGroupPlanUseCase.buildRevisePrompt(
        analysisSource, currentPlan, books, instruction, [], options, promptText));

    const plans: BookshelfAutoGroupPlan[] = [];
    const proposedGroupNames: Set<string> = new Set<string>();
    for (let index = 0; index < currentPlan.groups.length; index++) {
      proposedGroupNames.add(currentPlan.groups[index].name);
    }
    for (let index = 0; index < batches.length; index++) {
      const batch: PromptBook[] = batches[index];
      onProgress({ currentBatch: index + 1, totalBatches: batches.length });
      const sharedGroupNames: string[] = GenerateBookshelfAutoGroupPlanUseCase.fitSharedGroupNames(
        proposedGroupNames, inputBudget, systemPrompt,
        (names: string[]) => GenerateBookshelfAutoGroupPlanUseCase.buildRevisePrompt(
          analysisSource, currentPlan, batch, instruction, names, options, promptText));
      const plan: BookshelfAutoGroupPlan = await this.generateBatch(preset, systemPrompt,
        GenerateBookshelfAutoGroupPlanUseCase.buildRevisePrompt(analysisSource, currentPlan, batch,
          instruction, sharedGroupNames, options, promptText),
        batch, analysisSource.existingGroupNames, options);
      plans.push(plan);
      for (let groupIndex = 0; groupIndex < plan.groups.length; groupIndex++) {
        proposedGroupNames.add(plan.groups[groupIndex].name);
      }
    }
    return GenerateBookshelfAutoGroupPlanUseCase.mergePlans(plans, analysisSource);
  }

  /** 上游 `generateBatch(...)`：一次非流式生成 + 解析。失败直接上抛（含 `InvalidResponse`）。 */
  private async generateBatch(preset: AiTaskPresetConfig, systemPrompt: string, prompt: string,
    books: PromptBook[], existingGroupNames: string[],
    options: BookshelfAutoGroupOptions): Promise<BookshelfAutoGroupPlan> {
    const messages: AiMessage[] = [
      { role: AI_ROLE_SYSTEM, content: systemPrompt, toolCalls: [] },
      { role: AI_ROLE_USER, content: prompt, toolCalls: [] }
    ];
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: messages,
      params: GenerateBookshelfAutoGroupPlanUseCase.autoGroupParams(preset, options),
      tools: []
    };
    const response = await aiTextGateway().generate(request);
    const booksByPromptId: Map<string, BookshelfAutoGroupBook> = new Map<string, BookshelfAutoGroupBook>();
    for (let index = 0; index < books.length; index++) {
      booksByPromptId.set(books[index].id, books[index].book);
    }
    return this.parser.parse(response.text, booksByPromptId, existingGroupNames);
  }

  /**
   * 上游 `resolvePreset()`：五级回退。
   *
   * 顺序照抄：专用任务 → 通用对话 → 文本工厂 → 整书摘要 → 单章摘要。
   * 一个都没有时抛 `MissingModel`（界面据此提示「先去配模型」），不要静默用空配置。
   */
  private async resolvePreset(): Promise<AiTaskPresetConfig> {
    const profile = appContainer().aiProfileGateway;
    const candidates: string[] = [
      AI_TASK_BOOKSHELF_AUTO_GROUP, AI_TASK_CHAT, AI_TASK_TEXT_FACTORY,
      AI_TASK_SUMMARIZE_BOOK, AI_TASK_SUMMARIZE_CHAPTER
    ];
    for (let index = 0; index < candidates.length; index++) {
      const preset: AiTaskPresetConfig | undefined = await profile.getTaskPreset(candidates[index]);
      if (preset !== undefined) {
        return preset;
      }
    }
    throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.MissingModel);
  }

  /** 上游 `resolveSystemPrompt(...)`：专用任务的自定义提示词优先，之后**必带**强制规则。 */
  private static resolveSystemPrompt(preset: AiTaskPresetConfig,
    promptText: BookshelfAutoGroupPromptText): string {
    const taskPrompt: string | undefined =
      preset.taskType === AI_TASK_BOOKSHELF_AUTO_GROUP && preset.promptTemplate.trim().length > 0
        ? preset.promptTemplate : undefined;
    const head: string = taskPrompt !== undefined ? taskPrompt : promptText.defaultSystemPrompt;
    return head + '\n\n' + promptText.mandatoryRules;
  }

  /** 上游 `validateSource(...)`。 */
  private static validateSource(source: BookshelfAutoGroupSource): void {
    if (source.books.length === 0) {
      throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.EmptyBookshelf);
    }
  }

  /** 上游 `forAnalysis(options)`：增量模式下只把「还没分组」的书交给 AI，已有组名仍保留供复用。 */
  private static forAnalysis(source: BookshelfAutoGroupSource,
    options: BookshelfAutoGroupOptions): BookshelfAutoGroupSource {
    if (options.incrementalOnly !== true) {
      return source;
    }
    const kept: BookshelfAutoGroupBook[] = [];
    for (let index = 0; index < source.books.length; index++) {
      const book = source.books[index];
      if (book.currentGroupNames.length === 0) {
        kept.push(book);
      }
    }
    return { books: kept, existingGroupNames: source.existingGroupNames };
  }

  /**
   * 上游 `effectiveInputBudget(preset)`：两道闸。
   *
   * 字符上限：本地预设没有 `runtimeOptions.maxInputChars`，用 `DEFAULT_MAX_INPUT_CHARS`。
   * 字节上限：`contextWindow - outputReserve`，输出预留优先取预设的 `maxOutputTokens`，
   * 否则取模型自身的（并夹到 `DEFAULT_OUTPUT_RESERVE`），都没有就用 `DEFAULT_OUTPUT_RESERVE`。
   * 上下文窗口不足 `MIN_INPUT_CHARS` 时抛 `CapacityTooSmall` —— 继续跑必然被服务端截断。
   */
  private static effectiveInputBudget(preset: AiTaskPresetConfig): InputBudget {
    const model: AiModelConfig = preset.model;
    const configuredLimit: number = AUTO_GROUP_DEFAULT_MAX_INPUT_CHARS;
    const presetTokens: number | undefined = preset.params.maxOutputTokens;
    let outputReserve: number = AUTO_GROUP_DEFAULT_OUTPUT_RESERVE;
    if (presetTokens !== undefined && presetTokens > 0) {
      outputReserve = presetTokens;
    } else if (model.maxOutputTokens > 0) {
      outputReserve = Math.min(model.maxOutputTokens, AUTO_GROUP_DEFAULT_OUTPUT_RESERVE);
    }
    let contextTokenLimit: number = Number.MAX_SAFE_INTEGER;
    if (model.contextWindow > 0) {
      contextTokenLimit = model.contextWindow - outputReserve;
    }
    if (contextTokenLimit < AUTO_GROUP_MIN_INPUT_CHARS) {
      throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.CapacityTooSmall);
    }
    return { maxChars: configuredLimit, maxUtf8Bytes: contextTokenLimit };
  }

  /**
   * 上游 `autoGroupParams(preset, options)`。
   *
   * 深度思考开启时温度交给模型默认（`temperature` 不传），推理档拉到 `HIGH`；
   * 否则固定 `0.3`、推理档 `OFF`。分组是结构抽取，不需要发散。
   */
  private static autoGroupParams(preset: AiTaskPresetConfig,
    options: BookshelfAutoGroupOptions): AiGenerationParams {
    const base: AiGenerationParams = preset.params;
    const deep: boolean = options.enableDeepThinking === true;
    return {
      temperature: deep ? undefined : AUTO_GROUP_TEMPERATURE,
      maxOutputTokens: base.maxOutputTokens,
      topP: base.topP,
      reasoningLevel: deep ? AI_REASONING_HIGH : AI_REASONING_OFF
    };
  }

  /**
   * 上游 `createBatches(...)`：贪心装箱。
   *
   * 逐本尝试加入当前批；加不下就先封批，再**单独试一本**——单本都放不下说明这本书
   * 光自己就超预算，抛 `CapacityTooSmall`（否则会在下一轮无限重试同一本）。
   */
  private createBatches(source: BookshelfAutoGroupSource, inputBudget: InputBudget,
    systemPrompt: string, promptBuilder: (books: PromptBook[]) => string): PromptBook[][] {
    const promptBooks: PromptBook[] = [];
    for (let index = 0; index < source.books.length; index++) {
      promptBooks.push({ id: `b${index + 1}`, book: source.books[index] });
    }
    const batches: PromptBook[][] = [];
    let current: PromptBook[] = [];
    for (let index = 0; index < promptBooks.length; index++) {
      const book: PromptBook = promptBooks[index];
      const candidate: PromptBook[] = current.slice();
      candidate.push(book);
      const fits: boolean = candidate.length <= AUTO_GROUP_MAX_BOOKS_PER_BATCH &&
        budgetFits(inputBudget, systemPrompt, promptBuilder(candidate));
      if (fits) {
        current = candidate;
      } else {
        if (current.length > 0) {
          batches.push(current);
        }
        const alone: PromptBook[] = [book];
        if (!budgetFits(inputBudget, systemPrompt, promptBuilder(alone))) {
          throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.CapacityTooSmall);
        }
        current = alone;
      }
    }
    if (current.length > 0) {
      batches.push(current);
    }
    return batches;
  }

  /** 上游 `batchInputBudget(...)`：先给「共享组名」留出 640 字的余量。 */
  private static batchInputBudget(inputBudget: InputBudget): InputBudget {
    return {
      maxChars: Math.max(inputBudget.maxChars - AUTO_GROUP_SHARED_NAMES_RESERVE_CHARS,
        Math.min(AUTO_GROUP_MIN_INPUT_CHARS, inputBudget.maxChars)),
      maxUtf8Bytes: Math.max(inputBudget.maxUtf8Bytes - AUTO_GROUP_SHARED_NAMES_RESERVE_UTF8_BYTES,
        Math.min(AUTO_GROUP_MIN_INPUT_CHARS, inputBudget.maxUtf8Bytes))
    };
  }

  /**
   * 上游 `fitSharedGroupNames(...)`：按顺序塞组名，塞不下就跳过这一个（不中断）。
   *
   * 跳过而不是 break：后面可能还有更短的名字塞得进，全丢反而更浪费。
   */
  private static fitSharedGroupNames(candidates: Set<string>, inputBudget: InputBudget,
    systemPrompt: string, promptBuilder: (names: string[]) => string): string[] {
    const included: string[] = [];
    candidates.forEach((name: string) => {
      const candidate: string[] = included.slice();
      candidate.push(name);
      if (budgetFits(inputBudget, systemPrompt, promptBuilder(candidate))) {
        included.push(name);
      }
    });
    return included;
  }

  /** 上游 `buildGeneratePrompt(...)`。 */
  private static buildGeneratePrompt(source: BookshelfAutoGroupSource, books: PromptBook[],
    groupingInstruction: string, proposedGroupNames: string[],
    options: BookshelfAutoGroupOptions, promptText: BookshelfAutoGroupPromptText): string {
    const parts: string[] = [];
    parts.push(promptText.generateTask);
    parts.push(promptText.existingGroups + ': ' +
      (source.existingGroupNames.length > 0 ? source.existingGroupNames.join(', ')
        : promptText.noExistingGroups));
    const instruction: string = groupingInstruction.trim();
    if (instruction.length > 0) {
      parts.push(promptText.userRequirements + ':\n' + instruction);
    }
    const shared: string = GenerateBookshelfAutoGroupPlanUseCase.sharedGroupNamesBlock(proposedGroupNames, promptText);
    if (shared.length > 0) {
      parts.push(shared);
    }
    parts.push(promptText.reasonRule);
    parts.push(promptText.outputSchemaLabel + ':\n' + promptText.outputSchema);
    const maps: Record<string, Object>[] = [];
    for (let index = 0; index < books.length; index++) {
      maps.push(promptMapOf(books[index], options.includeBookIntro === true));
    }
    parts.push(promptText.books + ':\n' + JSON.stringify(maps));
    return parts.join('\n');
  }

  /** 上游 `buildRevisePrompt(...)`。 */
  private static buildRevisePrompt(source: BookshelfAutoGroupSource,
    currentPlan: BookshelfAutoGroupPlan, books: PromptBook[], instruction: string,
    proposedGroupNames: string[], options: BookshelfAutoGroupOptions,
    promptText: BookshelfAutoGroupPromptText): string {
    const parts: string[] = [];
    parts.push(promptText.reviseTask);
    parts.push(promptText.userRequirements + ': ' + instruction.trim());
    parts.push(promptText.existingGroups + ': ' +
      (source.existingGroupNames.length > 0 ? source.existingGroupNames.join(', ')
        : promptText.noExistingGroups));
    const shared: string = GenerateBookshelfAutoGroupPlanUseCase.sharedGroupNamesBlock(proposedGroupNames, promptText);
    if (shared.length > 0) {
      parts.push(shared);
    }
    parts.push(promptText.reasonRule);
    parts.push(promptText.currentPlan + ':\n' + planToPromptJson(currentPlan, books));
    const maps: Record<string, Object>[] = [];
    for (let index = 0; index < books.length; index++) {
      maps.push(promptMapOf(books[index], options.includeBookIntro === true));
    }
    parts.push(promptText.books + ':\n' + JSON.stringify(maps));
    parts.push(promptText.outputSchemaLabel + ':\n' + promptText.outputSchema);
    return parts.join('\n');
  }

  /** 上游 `StringBuilder.appendSharedGroupNames(...)`：没有已提议组名时整段不发。 */
  private static sharedGroupNamesBlock(names: string[],
    promptText: BookshelfAutoGroupPromptText): string {
    if (names.length === 0) {
      return '';
    }
    return promptText.previouslyProposedGroups + ': ' + JSON.stringify(names) + '\n' +
      promptText.reuseGroupNamesRule;
  }

  /**
   * 上游 `mergePlans(plans, source)`：跨批合并。
   *
   * 两道去重：书按 `bookUrl` 只进第一个认领它的组；组按名字合并。
   * 最后把「既没进组也没进 ignored」的书补进 ignored（理由留空），保证计划覆盖全部输入书。
   */
  private static mergePlans(plans: BookshelfAutoGroupPlan[],
    source: BookshelfAutoGroupSource): BookshelfAutoGroupPlan {
    const existingNames: string[] = source.existingGroupNames;
    const assignedUrls: Set<string> = new Set<string>();
    const groupOrder: string[] = [];
    const groupsByName: Map<string, BookshelfAutoGroupPlanGroup> =
      new Map<string, BookshelfAutoGroupPlanGroup>();
    for (let planIndex = 0; planIndex < plans.length; planIndex++) {
      const groups: BookshelfAutoGroupPlanGroup[] = plans[planIndex].groups;
      for (let groupIndex = 0; groupIndex < groups.length; groupIndex++) {
        const group = groups[groupIndex];
        const books: BookshelfAutoGroupPlanBook[] = [];
        for (let bookIndex = 0; bookIndex < group.books.length; bookIndex++) {
          const book = group.books[bookIndex];
          if (!assignedUrls.has(book.bookUrl)) {
            assignedUrls.add(book.bookUrl);
            books.push(book);
          }
        }
        if (books.length === 0) {
          continue;
        }
        const existing: BookshelfAutoGroupPlanGroup | undefined = groupsByName.get(group.name);
        if (existing === undefined) {
          groupsByName.set(group.name, {
            key: group.key,
            name: group.name,
            description: group.description,
            reuseExisting: existingNames.includes(group.name),
            books: books
          });
          groupOrder.push(group.name);
        } else {
          const merged: BookshelfAutoGroupPlanBook[] = existing.books.slice();
          for (let bookIndex = 0; bookIndex < books.length; bookIndex++) {
            merged.push(books[bookIndex]);
          }
          groupsByName.set(group.name, {
            key: existing.key,
            name: existing.name,
            description: existing.description,
            reuseExisting: existing.reuseExisting,
            books: merged
          });
        }
      }
    }
    const ignoredUrls: Set<string> = new Set<string>();
    const ignored: BookshelfAutoGroupIgnoredBook[] = [];
    for (let planIndex = 0; planIndex < plans.length; planIndex++) {
      const list: BookshelfAutoGroupIgnoredBook[] =
        plans[planIndex].ignoredBooks === undefined ? [] : plans[planIndex].ignoredBooks as BookshelfAutoGroupIgnoredBook[];
      for (let index = 0; index < list.length; index++) {
        const book = list[index];
        if (assignedUrls.has(book.bookUrl) || ignoredUrls.has(book.bookUrl)) {
          continue;
        }
        ignoredUrls.add(book.bookUrl);
        ignored.push(book);
      }
    }
    for (let index = 0; index < source.books.length; index++) {
      const book = source.books[index];
      if (assignedUrls.has(book.bookUrl) || ignoredUrls.has(book.bookUrl)) {
        continue;
      }
      ignoredUrls.add(book.bookUrl);
      ignored.push({ bookUrl: book.bookUrl, name: book.name, author: book.author, reason: '' });
    }
    const groups: BookshelfAutoGroupPlanGroup[] = [];
    for (let index = 0; index < groupOrder.length; index++) {
      const group = groupsByName.get(groupOrder[index]);
      if (group !== undefined) {
        groups.push(group);
      }
    }
    return { groups: groups, ignoredBooks: ignored };
  }
}
