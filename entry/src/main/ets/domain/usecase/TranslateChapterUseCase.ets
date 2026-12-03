/**
 * 翻译整章（上游 `domain/usecase/TranslateChapterUseCase.kt`，612 行）。
 *
 * 职责：把一章正文按字数切块，逐块翻成目标语言，边翻边把「已译块 + 未译块原文」的
 * 混合内容推给界面，最后合并成整章译文并落盘。
 *
 * **与上游的五处结构差异**（都不是简化）：
 * 1. **`Result<T>` → 异常**。ArkTS 没有 `Result`，这里「成功返回字符串 / 失败 `throw`」，
 *    与上游 `Result.failure(e).getOrThrow()` 的语义一一对应。
 * 2. **`Flow<AiStreamEvent>` → 回调**。`ai/AiTextGateway.ets` 的 `generateStream(request, emit)`
 *    就是回调形态，`ai/AiToolAwareGenerationUseCase` 也这么用。
 * 3. **`okHttpClient.newCallStrResponse` → `rcp`**。Google 翻译走 `@kit.RemoteCommunicationKit`，
 *    与 `data/BookshelfListTransfer.fetchText` 同口径（本地唯一的通用 HTTP 通道）。
 * 4. **`Dispatchers.IO` → 无**。ArkTS 的 `async` 本身不阻塞 UI 线程，`rcp` 与文件 IO 都是异步 API。
 * 5. **`@Keep` 的 Google 响应体 → 显式 interface**。ArkTS 没有反射，`GSON.fromJson` 那种
 *    按字段名反序列化的写法不成立，改为 `JSON.parse` 后逐字段取。
 */
import { util } from '@kit.ArkTS';
import { rcp } from '@kit.RemoteCommunicationKit';
import { appContainer } from '../../di/AppContainer';
import { Book, BookChapter } from '../../model/Book';
import { ContentChunker } from '../../model/ContentChunker';
import { AiGenerateRequest, AiMessage, AiStreamEvent,
  AI_ROLE_SYSTEM, AI_ROLE_USER, AI_STREAM_CONTENT, AI_STREAM_REASONING,
  AI_TASK_TRANSLATE_CHAPTER, AiHttpException } from '../../model/AiGeneration';
import { AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { aiTextGateway } from '../../ai/AiTextGateway';
import {
  BookDictionary, DictPair, RetryReason, TextChunk
} from '../model/TranslationModels';
import {
  DEFAULT_TEMPERATURE, OUTPUT_FORMAT, PROVIDER_APP_AI, PROVIDER_GOOGLE,
  TARGET_LANGUAGES
} from '../model/TranslationConstants';
import { TranslationResultPreviewParser } from '../model/TranslationResultPreviewParser';
import { assemblePartialTranslation, PartialChunkTranslation } from '../model/PartialTranslationAssembler';
import { isValidNewOriginal, mergeDiscoveredPairs, normalizeOriginal, selectRelevantPairs } from '../model/TranslationDictionaryPolicy';

/** 上游 `TranslationCache.STATUS_SUCCESS`。 */
export const TRANSLATION_STATUS_SUCCESS: number = 2;

/** 上游 `TranslationProgress`：`mixedContent` 是「已译 + 原文」的混合正文。 */
export interface TranslationProgress {
  currentChunk: number;
  totalChunks: number;
  mixedContent?: string | undefined;
  translatedChunkIndices: number[];
}

/** 上游私有 `ChunkTranslation`。 */
interface ChunkTranslation {
  text: string;
  discoveredPairs: DictPair[];
}

/** 上游私有 `ParseOutputResult`。 */
interface ParseOutputResult {
  translatedText: string;
  extractedPairs: DictPair[];
}

/** 上游 `GoogleTranslateResponse`。 */
interface GoogleSentence {
  trans?: string | undefined;
}

/** 上游 `GoogleTranslateResponse`。 */
interface GoogleTranslateResponse {
  sentences?: GoogleSentence[] | undefined;
}

/** 上游 `TranslationProgress` 的构造辅助（`translatedChunkIndices` 用数组承载 `Set`）。 */
function translationProgress(currentChunk: number, totalChunks: number,
  mixedContent: string | undefined, indices: number[]): TranslationProgress {
  return {
    currentChunk: currentChunk,
    totalChunks: totalChunks,
    mixedContent: mixedContent,
    translatedChunkIndices: indices
  };
}

/** 已译块表的键集合（`Map<number, string>` 的键）。 */
function keysOf(translated: Map<number, string>): number[] {
  const keys: number[] = [];
  translated.forEach((_value: string, key: number) => {
    keys.push(key);
  });
  return keys;
}

/** 已译块表 → `PartialTranslationAssembler` 要的 `Record<number, string>`。 */
function toRecord(translated: Map<number, string>): Record<number, string> {
  const out: Record<number, string> = {};
  translated.forEach((value: string, key: number) => {
    out[key] = value;
  });
  return out;
}

export class TranslateChapterUseCase {
  /**
   * 上游 `execute(book, bookChapter, onProgress, onTranslateStarted, onThinkingChanged)`。
   *
   * 流程骨架照抄：取设置 → 取正文 → 整章缓存命中就直接返回 → 分块 → 挑出「已缓存成功」
   * 的块 → 先推一次混合内容（让界面立刻有东西看）→ 逐块翻。任何一块失败就整体失败，
   * 但**已成功的块已经落盘**，重试时能续上。
   */
  async execute(book: Book, bookChapter: BookChapter,
    onProgress: (progress: TranslationProgress) => void,
    onTranslateStarted: () => void,
    onThinkingChanged: (thinking: boolean) => void = () => {}): Promise<string> {
    const settingsGateway = appContainer().translationSettingsGateway;
    const settings = settingsGateway.currentSettings;
    const provider: string = settings.provider === undefined ? PROVIDER_GOOGLE : settings.provider;
    let preset: AiTaskPresetConfig | undefined = undefined;
    if (provider === PROVIDER_APP_AI) {
      preset = await this.resolveTranslationPreset();
      if (preset === undefined) {
        throw new Error('No AI translation preset configured');
      }
    }
    const targetLanguage: string =
      settings.targetLanguage === undefined ? 'zh' : settings.targetLanguage;

    const originalContent: string = await appContainer().book.readChapter(book, bookChapter.title,
      bookChapter.index, undefined, [bookChapter]);
    if (originalContent.length === 0) {
      throw new Error('Failed to read original content');
    }

    const cacheGateway = appContainer().translationCacheGateway;
    const cachedTranslation: string | undefined =
      await cacheGateway.readTranslation(book, bookChapter, targetLanguage);
    if (cachedTranslation !== undefined) {
      onProgress(translationProgress(1, 1, cachedTranslation, []));
      return cachedTranslation;
    }

    const contentHash: string = cacheGateway.computeContentHash(originalContent);
    const maxCharsPerChunk: number = Math.max(1000,
      settings.maxCharsPerChunk === undefined ? 3000 : settings.maxCharsPerChunk);
    const chunks: TextChunk[] = ContentChunker.chunk(originalContent, maxCharsPerChunk);
    if (chunks.length === 0) {
      throw new Error('Failed to chunk content');
    }

    const cachedChunks = await cacheGateway.getCachedChunks(book, bookChapter, targetLanguage, contentHash);
    const cachedChunkMap: Map<number, string> = new Map<number, string>();
    for (let index = 0; index < cachedChunks.length; index++) {
      const item = cachedChunks[index];
      // 上游 `cachedChunks.filter { it.isSuccess }`：只有成功态的块能复用。
      if (item.status === TRANSLATION_STATUS_SUCCESS && item.translatedChunkContent !== undefined) {
        cachedChunkMap.set(item.chunkIndex, item.translatedChunkContent);
      }
    }

    const translated: Map<number, string> = new Map<number, string>();
    const pending: TextChunk[] = [];
    for (let index = 0; index < chunks.length; index++) {
      const chunk = chunks[index];
      const cached: string | undefined = cachedChunkMap.get(chunk.index);
      if (cached !== undefined) {
        translated.set(chunk.index, cached);
      } else {
        pending.push(chunk);
      }
    }

    if (translated.size > 0) {
      const mixed: string = assemblePartialTranslation(chunks, toRecord(translated));
      onProgress(translationProgress(translated.size, chunks.length, mixed, keysOf(translated)));
    }

    if (pending.length === 0) {
      const merged: string = ContentChunker.merge(
        TranslateChapterUseCase.sortedTranslated(chunks, translated));
      await cacheGateway.writeTranslation(book, bookChapter, targetLanguage, merged);
      const allIndices: number[] = [];
      for (let index = 0; index < chunks.length; index++) {
        allIndices.push(chunks[index].index);
      }
      onProgress(translationProgress(chunks.length, chunks.length, merged, allIndices));
      return merged;
    }

    onTranslateStarted();
    const orderedPending: TextChunk[] = pending.slice()
      .sort((left: TextChunk, right: TextChunk) => left.index - right.index);
    for (let index = 0; index < orderedPending.length; index++) {
      const chunk = orderedPending[index];
      // 上游 `publishWithoutPartial`：丢掉正在翻的那块的预览，只按已完成的块拼。
      const publishWithoutPartial = () => {
        const mixed: string = assemblePartialTranslation(chunks, toRecord(translated));
        onProgress(translationProgress(translated.size, chunks.length, mixed, keysOf(translated)));
      };
      let text: string = '';
      try {
        text = await this.translateAndCacheChunk(chunk, book, bookChapter, targetLanguage,
          contentHash, provider, preset,
          settings.retryCount === undefined ? 2 : settings.retryCount,
          (preview: string) => {
            const partial: PartialChunkTranslation = {
              chunkIndex: chunk.index, accumulatedText: preview
            };
            const mixed: string = assemblePartialTranslation(chunks, toRecord(translated), partial);
            onProgress(translationProgress(translated.size, chunks.length, mixed, keysOf(translated)));
          },
          publishWithoutPartial, onThinkingChanged);
      } catch (error) {
        // 上游 `catch (e: Exception) { Result.failure(e) }` 后统一走「推一次无预览 + 上抛」。
        publishWithoutPartial();
        throw error instanceof Error ? error : new Error(String(error));
      }
      translated.set(chunk.index, text);
      publishWithoutPartial();
    }

    if (translated.size !== chunks.length) {
      throw new Error('Translation incomplete');
    }
    const merged: string = ContentChunker.merge(
      TranslateChapterUseCase.sortedTranslated(chunks, translated));
    await cacheGateway.writeTranslation(book, bookChapter, targetLanguage, merged);
    const allIndices: number[] = [];
    for (let index = 0; index < chunks.length; index++) {
      allIndices.push(chunks[index].index);
    }
    onProgress(translationProgress(chunks.length, chunks.length, merged, allIndices));
    return merged;
  }

  /** 上游 `chunks.sortedBy { it.index }.mapNotNull { ... }`：按块号重排并填回译文。 */
  private static sortedTranslated(chunks: TextChunk[], translated: Map<number, string>): TextChunk[] {
    const ordered: TextChunk[] = chunks.slice()
      .sort((left: TextChunk, right: TextChunk) => left.index - right.index);
    const out: TextChunk[] = [];
    for (let index = 0; index < ordered.length; index++) {
      const chunk = ordered[index];
      const content: string | undefined = translated.get(chunk.index);
      if (content !== undefined) {
        out.push({ index: chunk.index, content: content, paragraphIndices: chunk.paragraphIndices });
      }
    }
    return out;
  }

  /**
   * 上游 `translateAndCacheChunk(...)`：先查块级缓存，翻完把新词条并进词典再落盘。
   *
   * 顺序不能换：**先并词典再写缓存**。反过来的话，缓存写成功而词典写失败时，
   * 重试会命中缓存直接返回，那批新词条就永久丢了。
   */
  private async translateAndCacheChunk(chunk: TextChunk, book: Book, bookChapter: BookChapter,
    targetLanguage: string, contentHash: string, provider: string,
    preset: AiTaskPresetConfig | undefined, retryCount: number,
    onPreviewSnapshot: (preview: string) => void, onPreviewReset: () => void,
    onThinkingChanged: (thinking: boolean) => void): Promise<string> {
    const cacheGateway = appContainer().translationCacheGateway;
    const existing = await cacheGateway.getCachedChunk(book, bookChapter, targetLanguage, chunk.index);
    if (existing !== undefined && existing.status === TRANSLATION_STATUS_SUCCESS &&
      existing.translatedChunkContent !== undefined) {
      return existing.translatedChunkContent;
    }
    const result: ChunkTranslation = await this.translateChunkWithRetry(chunk, book, targetLanguage,
      provider, preset, retryCount, onPreviewSnapshot, onPreviewReset, onThinkingChanged);
    if (result.discoveredPairs.length > 0) {
      appContainer().dictionaryGateway.mergeDiscoveredPairs(book, result.discoveredPairs);
    }
    await cacheGateway.saveChunk(book, bookChapter, targetLanguage, chunk.index, chunk.content,
      contentHash, provider, TRANSLATION_STATUS_SUCCESS, result.text, undefined);
    return result.text;
  }

  /**
   * 上游 `translateChunkWithRetry(...)`：`retryCount` 夹到 `[0, 5]`，每轮失败记下原因供下一轮改提示词。
   *
   * `onPreviewReset()` 在每次失败后必须调：上一轮的半截译文不能留在界面上，
   * 否则用户会以为这轮成功了一半。
   */
  private async translateChunkWithRetry(chunk: TextChunk, book: Book, targetLanguage: string,
    provider: string, preset: AiTaskPresetConfig | undefined, retryCount: number,
    onPreviewSnapshot: (preview: string) => void, onPreviewReset: () => void,
    onThinkingChanged: (thinking: boolean) => void): Promise<ChunkTranslation> {
    let lastError: Error | undefined = undefined;
    let lastRetryReason: RetryReason | undefined = undefined;
    const attempts: number = Math.min(Math.max(retryCount, 0), 5);
    for (let attempt = 0; attempt <= attempts; attempt++) {
      try {
        if (provider === PROVIDER_GOOGLE) {
          const text: string = await this.translateWithGoogle(chunk.content, targetLanguage);
          return { text: text, discoveredPairs: [] };
        }
        if (provider === PROVIDER_APP_AI) {
          if (preset === undefined) {
            throw new Error('No AI translation preset configured');
          }
          const allPairs: DictPair[] = TranslateChapterUseCase.pairsOf(
            appContainer().dictionaryGateway.getBookDictionaries(book));
          const result: ChunkTranslation = await this.translateWithAiGateway(chunk.content,
            targetLanguage, preset, allPairs, selectRelevantPairs(allPairs, chunk.content),
            lastRetryReason, onPreviewSnapshot, onThinkingChanged);
          return result;
        }
        throw new Error('Unknown translation provider: ' + provider);
      } catch (error) {
        onPreviewReset();
        lastError = error instanceof Error ? error : new Error(String(error));
        lastRetryReason = TranslateChapterUseCase.parseRetryReason(lastError);
      }
    }
    throw lastError === undefined ? new Error('Translation failed after retries') : lastError;
  }

  /** 上游 `dictionaryGateway.getBookDictionaries(book).pairs`，本地 `pairs` 可选。 */
  private static pairsOf(dictionary: BookDictionary): DictPair[] {
    return dictionary.pairs === undefined ? [] : dictionary.pairs;
  }

  /** 上游 `resolveTranslationPreset()`。 */
  private async resolveTranslationPreset(): Promise<AiTaskPresetConfig | undefined> {
    return await appContainer().aiProfileGateway.getTaskPreset(AI_TASK_TRANSLATE_CHAPTER);
  }

  /**
   * 上游 `translateWithGoogle(text, targetLanguage)`。
   *
   * 用 `dj=1` 让服务端返回结构化 JSON（`sentences[].trans`），再拼起来。
   * `URLEncoder.encode` 在 ArkTS 里是 `encodeURIComponent`，两者对空格的处理不同
   * （`+` vs `%20`），Google 两个都收，这里用 `encodeURIComponent` 更稳。
   */
  private async translateWithGoogle(text: string, targetLanguage: string): Promise<string> {
    const encodedText: string = encodeURIComponent(text);
    const url: string = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=' +
      targetLanguage + '&dj=1&dt=t&ie=UTF-8&q=' + encodedText;
    const session = rcp.createSession({ headers: { 'accept': '*/*' } });
    try {
      const response = await session.fetch(new rcp.Request(url, 'GET', undefined, undefined,
        undefined, undefined, {
          transfer: { timeout: { connectMs: 15000, transferMs: 120000 } }
        }));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw new Error('HTTP ' + response.statusCode);
      }
      const body = response.body;
      const raw: string = body === undefined ? ''
        : new util.TextDecoder('utf-8').decodeToString(new Uint8Array(body));
      const parsed: GoogleTranslateResponse = JSON.parse(raw) as GoogleTranslateResponse;
      const sentences: GoogleSentence[] = parsed.sentences === undefined ? [] : parsed.sentences;
      const parts: string[] = [];
      for (let index = 0; index < sentences.length; index++) {
        const trans: string | undefined = sentences[index].trans;
        if (trans !== undefined) {
          parts.push(trans);
        }
      }
      const translatedText: string = parts.join('');
      if (translatedText.length === 0) {
        throw new Error('Empty translation result');
      }
      return translatedText;
    } finally {
      session.close();
    }
  }

  /**
   * 上游 `translateWithAiGateway(...)`。
   *
   * 三处提前返回照抄：目标英文且原文已基本是英文、目标中文且原文已基本是中文、
   * 模型配置不完整 —— 前两者是「不必翻」，后者是「翻了也必失败」，都不该消耗一次请求。
   */
  private async translateWithAiGateway(text: string, targetLanguage: string,
    preset: AiTaskPresetConfig, allDictionaries: DictPair[], relevantDictionaries: DictPair[],
    retryReason: RetryReason | undefined,
    onPreviewSnapshot: (preview: string) => void,
    onThinkingChanged: (thinking: boolean) => void): Promise<ChunkTranslation> {
    if (targetLanguage === 'en' && TranslateChapterUseCase.isMostlyEnglish(text)) {
      return { text: text, discoveredPairs: [] };
    }
    if (targetLanguage === 'zh' && TranslateChapterUseCase.isMostlyChinese(text)) {
      return { text: text, discoveredPairs: [] };
    }
    const providerConfig = preset.model.provider;
    if (providerConfig.baseUrl.trim().length === 0 || providerConfig.apiKey.trim().length === 0 ||
      preset.model.modelId.trim().length === 0) {
      throw new Error('AI model configuration is incomplete');
    }

    const dictionaryInstruction: string =
      TranslateChapterUseCase.buildDictionaryInstruction(relevantDictionaries);
    const retryInstruction: string = TranslateChapterUseCase.buildRetryInstruction(retryReason);
    const systemPrompt: string = TranslateChapterUseCase.buildSystemPrompt(preset.promptTemplate,
      targetLanguage, dictionaryInstruction, retryInstruction, OUTPUT_FORMAT);
    // 上游 `params.copy(temperature = preset.params.temperature ?: model.defaultParams.temperature ?: 0.7f)`。
    let temperature: number = DEFAULT_TEMPERATURE;
    if (preset.params.temperature !== undefined) {
      temperature = preset.params.temperature;
    } else if (preset.model.defaultParams.temperature !== undefined) {
      temperature = preset.model.defaultParams.temperature;
    }
    const messages: AiMessage[] = [
      { role: AI_ROLE_SYSTEM, content: systemPrompt, toolCalls: [] },
      { role: AI_ROLE_USER, content: 'Translate the following text:\n\n' + text, toolCalls: [] }
    ];
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: messages,
      params: {
        temperature: temperature,
        maxOutputTokens: preset.params.maxOutputTokens,
        topP: preset.params.topP,
        reasoningLevel: preset.params.reasoningLevel
      },
      tools: []
    };
    const rawParts: string[] = [];
    const previewParser: TranslationResultPreviewParser = new TranslationResultPreviewParser();
    try {
      await aiTextGateway().generateStream(request, (event: AiStreamEvent) => {
        if (event.kind === AI_STREAM_REASONING) {
          onThinkingChanged(true);
          return;
        }
        if (event.kind === AI_STREAM_CONTENT) {
          onThinkingChanged(false);
          const delta: string = event.text === undefined ? '' : event.text;
          rawParts.push(delta);
          const snapshots: string[] = previewParser.feed(delta);
          for (let index = 0; index < snapshots.length; index++) {
            onPreviewSnapshot(snapshots[index]);
          }
        }
        // `AI_STREAM_TOOL_CALL_DELTA` 上游也是 `Unit`（翻译任务不给工具）。
      });
      const tail: string[] = previewParser.finish();
      for (let index = 0; index < tail.length; index++) {
        onPreviewSnapshot(tail[index]);
      }
    } finally {
      onThinkingChanged(false);
    }
    const rawContent: string = rawParts.join('');
    if (rawContent.trim().length === 0) {
      throw new Error('Empty translation result');
    }
    const parsed: ParseOutputResult =
      TranslateChapterUseCase.parseLlmOutput(rawContent, allDictionaries);
    // 目标中文时把「仍是英文的段落」丢掉 —— 模型偶尔会把没翻的原文抄回来。
    const finalText: string = targetLanguage === 'zh'
      ? TranslateChapterUseCase.filterHighEnglishParagraphs(parsed.translatedText)
      : parsed.translatedText;
    if (finalText.trim().length === 0) {
      throw new Error('Empty translation result');
    }
    return { text: finalText, discoveredPairs: parsed.extractedPairs.slice(0, 10) };
  }

  /**
   * 上游 `parseLlmOutput(rawOutput, existingDictionaries)`。
   *
   * 模型输出被要求分两段：`[dictionary]` 段记新词条，`[result]` 段是正文。
   * 两段都可能缺席 —— 都缺席时整段原文当译文（上游 `resultSection?.trim() ?: rawOutput.trim()`）。
   */
  private static parseLlmOutput(rawOutput: string,
    existingDictionaries: DictPair[]): ParseOutputResult {
    const existingOriginals: Set<string> = new Set<string>();
    for (let index = 0; index < existingDictionaries.length; index++) {
      existingOriginals.add(normalizeOriginal(existingDictionaries[index].original));
    }
    let dictionarySection: string | undefined = undefined;
    let resultSection: string | undefined = undefined;
    let currentSection: string = '';
    const lines: string[] = rawOutput.split('\n');
    for (let index = 0; index < lines.length; index++) {
      const line: string = lines[index];
      const trimmed: string = line.trim();
      const lower: string = trimmed.toLowerCase();
      if (lower.startsWith('[dictionary]')) {
        currentSection = 'dictionary';
        const rest: string = trimmed.substring('[dictionary]'.length).trim();
        if (rest.length > 0) {
          dictionarySection = rest + '\n';
        }
        continue;
      }
      if (lower.startsWith('[result]')) {
        currentSection = 'result';
        const rest: string = trimmed.substring('[result]'.length).trimStart();
        if (rest.length > 0) {
          resultSection = rest + '\n';
        }
        continue;
      }
      if (currentSection === 'dictionary') {
        dictionarySection = (dictionarySection === undefined ? '' : dictionarySection) + line + '\n';
      } else if (currentSection === 'result') {
        resultSection = (resultSection === undefined ? '' : resultSection) + line + '\n';
      }
    }
    const extractedPairs: DictPair[] = dictionarySection === undefined ? []
      : TranslateChapterUseCase.parseDictionarySection(dictionarySection, existingOriginals);
    const translatedText: string = resultSection === undefined
      ? rawOutput.trim() : resultSection.trim();
    return { translatedText: translatedText, extractedPairs: extractedPairs };
  }

  /**
   * 上游 `parseDictionarySection(section, existingOriginals)`。
   *
   * 分隔符按「越具体越优先」的顺序试（`" -> "` 先于 `"->"`），否则 `a -> b` 会被切成
   * `a ` 和 ` b`（多带空格），原文与译文里都留着空格。最多收 10 条。
   */
  private static parseDictionarySection(section: string,
    existingOriginals: Set<string>): DictPair[] {
    const pairs: DictPair[] = [];
    const lines: string[] = section.split('\n');
    const separators: string[] = [' -> ', ' ->', '-> ', '->', ' : ', ': ', ' :', ':'];
    for (let index = 0; index < lines.length; index++) {
      const trimmed: string = lines[index].trim();
      if (trimmed.length === 0) {
        continue;
      }
      if (trimmed.startsWith('[') || trimmed.toLowerCase().startsWith('dictionary')) {
        continue;
      }
      let separator: string | undefined = undefined;
      for (let sepIndex = 0; sepIndex < separators.length; sepIndex++) {
        if (trimmed.includes(separators[sepIndex])) {
          separator = separators[sepIndex];
          break;
        }
      }
      if (separator === undefined) {
        continue;
      }
      const parts: string[] = trimmed.split(separator);
      if (parts.length < 2) {
        continue;
      }
      const original: string = parts[0].trim();
      const translation: string = parts.slice(1).join(separator).trim();
      if (original.length === 0 || translation.length === 0) {
        continue;
      }
      if (existingOriginals.has(normalizeOriginal(original))) {
        continue;
      }
      if (!isValidNewOriginal(original)) {
        continue;
      }
      pairs.push({ original: original, translation: translation });
      if (pairs.length >= 10) {
        break;
      }
    }
    return pairs;
  }

  /** 上游 `buildDictionaryInstruction(dictionaries)`。 */
  private static buildDictionaryInstruction(dictionaries: DictPair[]): string {
    if (dictionaries.length === 0) {
      return '';
    }
    const terms: string[] = [];
    for (let index = 0; index < dictionaries.length; index++) {
      terms.push(dictionaries[index].original + ' -> ' + dictionaries[index].translation);
    }
    return '\n\nTerminology Dictionary (use these exact translations):\n' + terms.join('\n') + '\n';
  }

  /**
   * 上游 `buildRetryInstruction(retryReason)`：只有两种失败值得改提示词。
   *
   * 空响应与格式错是模型行为问题，加一句约束有用；限流/鉴权/超时等是链路问题，
   * 改提示词没用，上游也是返回空串。
   */
  private static buildRetryInstruction(retryReason: RetryReason | undefined): string {
    if (retryReason === RetryReason.EmptyResponse) {
      return '\nPrevious attempt returned empty content. Return only the required formatted translation.';
    }
    if (retryReason === RetryReason.ParseError) {
      return '\nPrevious attempt used an invalid format. Follow the [dictionary] and [result] format exactly.';
    }
    return '';
  }

  /** 上游 `buildSystemPrompt(...)`。 */
  private static buildSystemPrompt(prompt: string, targetLanguage: string,
    dictionaryInstruction: string, retryInstruction: string, outputFormat: string): string {
    const parts: string[] = [];
    parts.push(prompt);
    parts.push('\nTarget language: ' + TranslateChapterUseCase.languageDisplayName(targetLanguage));
    if (dictionaryInstruction.length > 0) {
      parts.push(dictionaryInstruction);
    }
    if (retryInstruction.length > 0) {
      parts.push(retryInstruction);
    }
    parts.push('\n' + outputFormat);
    return parts.join('');
  }

  /** 上游 `getLanguageDisplayName(code)`：查不到就原样返回代码。 */
  private static languageDisplayName(code: string): string {
    for (let index = 0; index < TARGET_LANGUAGES.length; index++) {
      if (TARGET_LANGUAGES[index].code === code) {
        return TARGET_LANGUAGES[index].label;
      }
    }
    return code;
  }

  /**
   * 上游 `isMostlyEnglish(text)`：字母 + 英文标点占比 > 0.8。
   *
   * 注意上游的字符集里写了 `".,!?;:'\"-()[]{}-"`（`-` 出现两次），逐字照抄，
   * 少一个都会让「带破折号的英文段落」判成非英文，从而多花一次翻译请求。
   */
  private static isMostlyEnglish(text: string): boolean {
    if (text.length === 0) {
      return false;
    }
    const extra: string = '.,!?;:\'"-()[]{}';
    let count: number = 0;
    for (let index = 0; index < text.length; index++) {
      const char: string = text.charAt(index);
      const code: number = text.charCodeAt(index);
      const isLetter: boolean = (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
      if (isLetter || extra.includes(char)) {
        count++;
      }
    }
    return count / text.length > 0.8;
  }

  /** 上游 `isMostlyChinese(text)`：CJK 统一表意区 + 中文标点占比 > 0.8。 */
  private static isMostlyChinese(text: string): boolean {
    if (text.length === 0) {
      return false;
    }
    const punctuation: string = '。，！？；：“”‘’（）【】《》';
    let count: number = 0;
    for (let index = 0; index < text.length; index++) {
      const char: string = text.charAt(index);
      const code: number = text.charCodeAt(index);
      // 上游 `'一'..'鿿'` 即 U+4E00..U+9FFF。
      if ((code >= 0x4E00 && code <= 0x9FFF) || punctuation.includes(char)) {
        count++;
      }
    }
    return count / text.length > 0.8;
  }

  /** 上游 `filterHighEnglishParagraphs(text)`：逐段过滤，段落之间仍用单个换行连。 */
  private static filterHighEnglishParagraphs(text: string): string {
    const paragraphs: string[] = text.split('\n');
    const kept: string[] = [];
    for (let index = 0; index < paragraphs.length; index++) {
      if (!TranslateChapterUseCase.isMostlyEnglish(paragraphs[index])) {
        kept.push(paragraphs[index]);
      }
    }
    return kept.join('\n');
  }

  /**
   * 上游 `parseRetryReason(error)`。
   *
   * 结构化异常只看状态码，**绝不扫 message** —— 上游注释写明了原因：HTTP 失败时
   * message 里嵌着原始响应体，正文里出现「500」这种数字会被误判成服务端错误。
   */
  private static parseRetryReason(error: Error | undefined): RetryReason | undefined {
    if (error === undefined) {
      return undefined;
    }
    if (error instanceof AiHttpException) {
      const status: number = (error as AiHttpException).statusCode;
      if (status === 429) {
        return RetryReason.RateLimit;
      }
      if (status === 500 || status === 502 || status === 503 || status === 504) {
        return RetryReason.ServerError;
      }
      if (status === 401 || status === 403) {
        return RetryReason.AuthError;
      }
      return RetryReason.Unknown;
    }
    const message: string = error.message;
    if (message.includes('429')) {
      return RetryReason.RateLimit;
    }
    if (message.includes('500') || message.includes('502') ||
      message.includes('503') || message.includes('504')) {
      return RetryReason.ServerError;
    }
    if (message.includes('401') || message.includes('403')) {
      return RetryReason.AuthError;
    }
    if (message.toLowerCase().includes('timeout')) {
      return RetryReason.Timeout;
    }
    if (message.includes('HTTP')) {
      return RetryReason.Unknown;
    }
    return undefined;
  }
}
