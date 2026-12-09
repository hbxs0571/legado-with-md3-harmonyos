/**
 * 识别书中人物（上游 `domain/usecase/IdentifyBookCharactersUseCase.kt`，236 行）。
 *
 * 职责：调 AI 用只读工具翻已下载章节，产出一份「人物候选」，落成 `AiArtifact` 缓存，
 * 再写进 `book_character_profiles`。
 *
 * **与上游的三处结构差异**（都不是简化）：
 * 1. **没有 `AiTaskManager`**。上游把「提交任务 → 后台跑 → 用 Flow 推进度 → 写产物」交给
 *    `AiTaskManager`，它依赖 Room 的变更订阅。本地 relationalStore 没有变更订阅，
 *    所以 `start(...)` 只负责「算好产物 id 并返回」，跑与写由调用方拿 `identifyStream(...)`
 *    自己驱动；`observeTask(...)` 也没有等价物（上游返回 Flow，本地无从订阅）。
 *    这跟本地 `ai/AiTextFactoryUseCase.ets`、`ai/CleanSelectedTextUseCase.ets` 的处理一致。
 * 2. **`Flow<Progress>` 改成回调**。本地没有 Flow，`identifyStream` 收一组回调
 *    （`onReasoning` / `onToolCall` / `onDone`），语义与上游三个 `Progress` 分支一一对应。
 * 3. **JSON 解析手写**。上游用 Gson 的 `JsonParser`，本地用 `JSON.parse` 再逐字段取。
 */
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { appContainer } from '../../di/AppContainer';
import {
  AiArtifact, AI_ARTIFACT_STATUS_SUCCESS
} from '../../model/AiAssistant';
import {
  AiGenerateRequest, AiGenerationParams, AiMessage, AiStreamEvent, AiToolContext,
  AI_REASONING_AUTO, AI_ROLE_SYSTEM, AI_ROLE_USER, AI_STREAM_CONTENT, AI_STREAM_REASONING,
  AI_STREAM_TOOL_CALL_DELTA, AI_TASK_CHAT, AI_TASK_IDENTIFY_CHARACTERS
} from '../../model/AiGeneration';
import { AiToolAwareGenerationUseCase, AiToolAwareHandlers, AI_TOOL_AWARE_CACHE_PROMPT_VERSION } from './AiToolAwareGenerationUseCase';
import { aiTextGateway } from '../../ai/AiTextGateway';
import { AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { BookCharacterProfile, BK_SOURCE_AI } from '../../data/entities/BookKnowledge';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { VoicePoolStore } from '../../reader/cast/VoicePoolStore';
import { AppLog } from '../../lib/AppLog';

/** 上游 `IdentifyBookCharactersUseCase.Candidate`。 */
export interface BookCharacterCandidate {
  name: string;
  aliases: string[];
  voiceGender: string;
  voiceAgeBand: string;
  role: string;
  personality: string;
  summary: string;
  evidence: string;
  confidence: number;
}

/** 上游 `MIN_CONFIDENCE = 0.65f`。低于这条线的候选直接丢掉。 */
export const IDENTIFY_MIN_CONFIDENCE: number = 0.65;

/** 上游 `Progress` 三个分支的本地等价物。 */
export interface IdentifyProgressHandlers {
  /** 上游 `Progress.Reasoning(text)`。 */
  onReasoning?: (text: string) => void;
  /** 上游 `Progress.ToolCall(name)`。 */
  onToolCall?: (name: string) => void;
  /** 上游 `Progress.Done(candidates)`。 */
  onDone?: (candidates: BookCharacterCandidate[]) => void;
}

/** 上游 `defaultPrompt(poolNames)`：内置提示词，`voiceAgeBand` 一栏列出用户的声音池名。 */
export function identifyDefaultPrompt(poolNames: string[]): string {
  const seen: string[] = [];
  for (let index = 0; index < poolNames.length; index++) {
    const name = poolNames[index].trim();
    if (name.length > 0 && !seen.includes(name)) {
      seen.push(name);
    }
  }
  const pools: string = seen.length > 0 ? seen.join('|') : 'unknown';
  return 'You identify stable fictional characters from downloaded local chapters. ' +
    'Use read-only tools to list and read cached chapters and inspect existing characters. ' +
    `Return JSON only: {"characters":[{"name":string,"aliases":[string],` +
    `"voiceGender":"male|female|unknown","voiceAgeBand":"${pools}",` +
    '"role":"male_lead|female_lead|male_supporting|female_supporting|",' +
    '"personality":string,"summary":string,"evidence":string,"confidence":number}]}. ' +
    `voiceAgeBand is the character's voice pool: copy one of the listed names exactly. ` +
    'Do not include pronouns, generic titles, or one-off passers-by. ' +
    'Use unknown instead of guessing gender. ' +
    'Do not create duplicates of existing names or aliases.';
}

/** 取一条 JSON 对象里的字符串字段，缺失或类型不对时给空串。 */
function readString(item: Record<string, Object>, key: string): string {
  const value = item[key];
  return typeof value === 'string' ? value : '';
}

/** 取一条 JSON 对象里的数字字段，缺失或类型不对时给 0。 */
function readNumber(item: Record<string, Object>, key: string): number {
  const value = item[key];
  return typeof value === 'number' && Number.isFinite(value) ? value : 0;
}

/** 取一条 JSON 对象里的字符串数组字段。 */
function readStringArray(item: Record<string, Object>, key: string): string[] {
  const value = item[key];
  if (!Array.isArray(value)) {
    return [];
  }
  // `Array.isArray` 之后 ArkTS 仍把元素当 unknown，必须显式断言成 Object[] 才能下标取值。
  const list = value as Object[];
  const out: string[] = [];
  for (let index = 0; index < list.length; index++) {
    const element = list[index];
    if (typeof element === 'string') {
      out.push(element.trim());
    }
  }
  return out;
}

export class IdentifyBookCharactersUseCase {
  /**
   * 一次性识别（上游 `identify(bookUrl)`）：跑完整流，只取最终候选。
   */
  async identify(context: common.Context, bookUrl: string): Promise<BookCharacterCandidate[]> {
    let candidates: BookCharacterCandidate[] = [];
    await this.identifyStream(context, bookUrl, {
      onDone: (value: BookCharacterCandidate[]) => {
        candidates = value;
      }
    });
    return candidates;
  }

  /**
   * 读最近一次成功的产物（上游 `loadLatest(bookUrl)`）。
   *
   * 上游按「产物按 updatedAt 倒序」取第一条 `status == SUCCESS && output 非空` 的；
   * 本地网关一次性返回全量数组，所以在这里做同样的过滤。
   */
  async loadLatest(context: common.Context, bookUrl: string): Promise<BookCharacterCandidate[]> {
    const artifacts: AiArtifact[] =
      await appContainer().aiArtifactGateway.observeBookArtifacts(bookUrl, AI_TASK_IDENTIFY_CHARACTERS);
    for (let index = 0; index < artifacts.length; index++) {
      const artifact = artifacts[index];
      if (artifact.status === AI_ARTIFACT_STATUS_SUCCESS &&
        artifact.output !== undefined && artifact.output.length > 0) {
        return this.decodeCandidates(artifact.output);
      }
    }
    return [];
  }

  /**
   * 预先算好这次识别的产物 id 与提示词（上游 `start(bookUrl, reasoningLevel)` 的前半段）。
   *
   * 返回 `artifactId` 让调用方在任务开始/结束时自己写 `AiArtifact`（本地没有 AiTaskManager）。
   * 模型没配时抛错，与上游 `error("No AI model configured for character identification")` 同义。
   */
  async prepare(context: common.Context, bookUrl: string): Promise<IdentifyArtifactPlan> {
    const plan = await this.resolvePlan(context);
    const contentHash: string = md5Hex32(bookUrl);
    const promptHash: string = md5Hex32(plan.prompt + AI_TOOL_AWARE_CACHE_PROMPT_VERSION);
    const artifactId: string =
      `${contentHash}_${AI_TASK_IDENTIFY_CHARACTERS}_${promptHash}_${plan.preset.model.id}`;
    return {
      artifactId: artifactId,
      contentHash: contentHash,
      promptHash: promptHash,
      prompt: plan.prompt,
      preset: plan.preset
    };
  }

  /**
   * 流式识别（上游 `identifyStream(bookUrl, reasoningLevel)`）。
   *
   * 结束时**无条件**把候选写进 `AiArtifact`（上游在 Flow 末尾 `upsertArtifact`），
   * 然后回调 `onDone`。中途任一环节抛错都原样上抛，由调用方决定提示方式。
   */
  async identifyStream(context: common.Context, bookUrl: string,
    handlers: IdentifyProgressHandlers, reasoningLevel: string = AI_REASONING_AUTO): Promise<void> {
    const plan = await this.resolvePlan(context);
    const chunks: string[] = [];
    const request: AiGenerateRequest = {
      model: plan.preset.model,
      messages: [
        { role: AI_ROLE_SYSTEM, content: plan.prompt, toolCalls: [] },
        {
          role: AI_ROLE_USER,
          content: '识别本书已下载章节中的人物。请先用工具读取已缓存章节，再只返回要求的 JSON。',
          toolCalls: []
        }
      ],
      params: IdentifyBookCharactersUseCase.planParams(plan.preset, reasoningLevel),
      tools: [],
      // 上游 `AiToolContext(bookUrl = bookUrl)`：只给 bookUrl，让只读工具能定位这本书。
      toolContext: { bookUrl: bookUrl } as AiToolContext
    };
    const streamHandlers: AiToolAwareHandlers = {
      onContent: (text: string) => {
        chunks.push(text);
      },
      onReasoning: (text: string) => {
        if (handlers.onReasoning !== undefined) {
          handlers.onReasoning(text);
        }
      },
      onToolCallDelta: (event: AiStreamEvent) => {
        // 上游只在 `ToolCallDelta.name` 非空时推一条 `Progress.ToolCall(name)`。
        const name = event.name ?? '';
        if (name.trim().length > 0 && handlers.onToolCall !== undefined) {
          handlers.onToolCall(name);
        }
      }
    };
    await AiToolAwareGenerationUseCase.generateStream(context, aiTextGateway(), request,
      streamHandlers);
    const response: string = chunks.join('');
    const candidates: BookCharacterCandidate[] = this.parseResponse(response);

    const contentHash: string = md5Hex32(bookUrl);
    const promptHash: string = md5Hex32(plan.prompt + AI_TOOL_AWARE_CACHE_PROMPT_VERSION);
    const now: number = Date.now();
    await appContainer().aiArtifactGateway.upsertArtifact({
      id: `${contentHash}_${AI_TASK_IDENTIFY_CHARACTERS}_${promptHash}_${plan.preset.model.id}`,
      taskType: AI_TASK_IDENTIFY_CHARACTERS,
      bookUrl: bookUrl,
      contentHash: contentHash,
      promptHash: promptHash,
      modelProfileId: plan.preset.model.id,
      status: AI_ARTIFACT_STATUS_SUCCESS,
      output: JSON.stringify(candidates),
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    });
    if (handlers.onDone !== undefined) {
      handlers.onDone(candidates);
    }
  }

  /**
   * 把候选写进人物档案（上游 `save(bookUrl, candidates)`）。
   *
   * 逐条：已存在则保留 `id`/`createdAt`，别名取「旧别名 + 新别名」去空去重；
   * `source` 一律写 `ai`（AI 识别的产物，用户手改过的那条会被覆盖 —— 与上游一致）。
   */
  async save(context: common.Context, bookUrl: string,
    candidates: BookCharacterCandidate[]): Promise<void> {
    const gateway = appContainer().bookKnowledgeGateway;
    for (let index = 0; index < candidates.length; index++) {
      const candidate = candidates[index];
      const existing: BookCharacterProfile | undefined =
        await gateway.getCharacterProfile(bookUrl, candidate.name);
      const mergedAliases: string[] = [];
      if (existing !== undefined) {
        const oldAliases: string[] = IdentifyBookCharactersUseCase.parseAliases(existing.aliasesJson);
        for (let aliasIndex = 0; aliasIndex < oldAliases.length; aliasIndex++) {
          IdentifyBookCharactersUseCase.pushUnique(mergedAliases, oldAliases[aliasIndex]);
        }
      }
      for (let aliasIndex = 0; aliasIndex < candidate.aliases.length; aliasIndex++) {
        IdentifyBookCharactersUseCase.pushUnique(mergedAliases, candidate.aliases[aliasIndex]);
      }
      const now: number = Date.now();
      await gateway.upsertCharacterProfile({
        id: existing !== undefined ? existing.id : IdentifyBookCharactersUseCase.newId(),
        bookUrl: bookUrl,
        name: candidate.name,
        aliasesJson: JSON.stringify(mergedAliases),
        tagsJson: existing !== undefined ? existing.tagsJson : '[]',
        role: candidate.role,
        voiceGender: candidate.voiceGender,
        voiceAgeBand: candidate.voiceAgeBand,
        personality: candidate.personality,
        summary: candidate.summary,
        status: existing !== undefined ? existing.status : 1,
        source: BK_SOURCE_AI,
        confidence: candidate.confidence,
        schemaVersion: existing !== undefined ? existing.schemaVersion : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      });
    }
  }

  /** 上游 `decodeCandidates(output)`：解析失败一律给空数组，不抛。 */
  decodeCandidates(output: string | undefined): BookCharacterCandidate[] {
    if (output === undefined || output.length === 0) {
      return [];
    }
    try {
      const parsed: Object = JSON.parse(output) as Object;
      if (!Array.isArray(parsed)) {
        return [];
      }
      return IdentifyBookCharactersUseCase.toCandidates(parsed as Object[]);
    } catch (error) {
      return [];
    }
  }

  /** 解析模型回复（上游 `identifyStream` 末尾那段）：取第一个 `{` 到最后一个 `}`。 */
  private parseResponse(response: string): BookCharacterCandidate[] {
    const start: number = response.indexOf('{');
    const end: number = response.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw new Error('Character identification did not return a JSON object');
    }
    const root: Record<string, Object> =
      JSON.parse(response.substring(start, end + 1)) as Record<string, Object>;
    const rawList = root['characters'];
    if (!Array.isArray(rawList)) {
      return [];
    }
    return IdentifyBookCharactersUseCase.toCandidates(rawList as Object[]);
  }

  /** 逐条转候选并按上游口径过滤：名字非空、置信度达线、按名字去重。 */
  private static toCandidates(rawList: Object[]): BookCharacterCandidate[] {
    const out: BookCharacterCandidate[] = [];
    const seenNames: string[] = [];
    for (let index = 0; index < rawList.length; index++) {
      const element = rawList[index];
      if (element === null || typeof element !== 'object') {
        continue;
      }
      const item = element as Record<string, Object>;
      const name: string = readString(item, 'name').trim();
      const confidence: number = Math.max(0, Math.min(1, readNumber(item, 'confidence')));
      if (name.length === 0 || confidence < IDENTIFY_MIN_CONFIDENCE || seenNames.includes(name)) {
        continue;
      }
      seenNames.push(name);
      const gender: string = readString(item, 'voiceGender');
      out.push({
        name: name,
        aliases: readStringArray(item, 'aliases'),
        voiceGender: gender.length > 0 ? gender : 'unknown',
        // 上游 `VoicePoolStore.poolNameOrEmpty(...)`：库里可能存的是年龄档，那些不算用户池名。
        voiceAgeBand: VoicePoolStore.poolNameOrEmpty(readString(item, 'voiceAgeBand')),
        role: readString(item, 'role'),
        personality: readString(item, 'personality'),
        summary: readString(item, 'summary'),
        evidence: readString(item, 'evidence'),
        confidence: confidence
      });
    }
    return out;
  }

  /**
   * 取预设与提示词（上游 `start` / `identifyStream` 开头那段，两处完全重复，这里合成一份）。
   *
   * 优先 `IDENTIFY_CHARACTERS` 的任务预设，没有就退回 `CHAT` 的；两个都没有就抛错。
   * 提示词优先用预设里的 `promptTemplate`（非空才算），否则用内置默认提示词。
   */
  private async resolvePlan(context: common.Context): Promise<IdentifyPlan> {
    const profile = appContainer().aiProfileGateway;
    const identifyPreset: AiTaskPresetConfig | undefined =
      await profile.getTaskPreset(AI_TASK_IDENTIFY_CHARACTERS);
    const fallback: AiTaskPresetConfig | undefined =
      identifyPreset === undefined ? await profile.getTaskPreset(AI_TASK_CHAT) : undefined;
    const preset: AiTaskPresetConfig | undefined =
      identifyPreset !== undefined ? identifyPreset : fallback;
    if (preset === undefined) {
      throw new Error('No AI model configured for character identification');
    }
    const template: string = identifyPreset !== undefined ? identifyPreset.promptTemplate : '';
    let prompt: string = template;
    if (prompt.trim().length === 0) {
      const poolNames: string[] = await VoicePoolStore.enabledPoolNames(context);
      prompt = identifyDefaultPrompt(poolNames);
    }
    return { preset: preset, prompt: prompt };
  }

  /**
   * 上游 `preset.params.copy(temperature = 0f, reasoningLevel = reasoningLevel.takeUnless { AUTO } ?: preset.params.reasoningLevel)`。
   * 识别是抽取任务，温度固定 0；调用方没指定推理档时沿用预设的档位。
   */
  private static planParams(preset: AiTaskPresetConfig, reasoningLevel: string): AiGenerationParams {
    const base: AiGenerationParams = preset.params;
    return {
      temperature: 0,
      maxOutputTokens: base.maxOutputTokens,
      topP: base.topP,
      reasoningLevel: reasoningLevel === AI_REASONING_AUTO ? base.reasoningLevel : reasoningLevel
    };
  }

  /** 解析已存的别名 JSON；坏数据给空数组。 */
  private static parseAliases(raw: string): string[] {
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed: Object = JSON.parse(raw) as Object;
      if (!Array.isArray(parsed)) {
        return [];
      }
      const list = parsed as Object[];
      const out: string[] = [];
      for (let index = 0; index < list.length; index++) {
        const element = list[index];
        if (typeof element === 'string') {
          out.push(element.trim());
        }
      }
      return out;
    } catch (error) {
      return [];
    }
  }

  /** 去空去重后追加（上游 `.map(String::trim).filter(String::isNotBlank).distinct()`）。 */
  private static pushUnique(target: string[], value: string): void {
    const trimmed = value.trim();
    if (trimmed.length > 0 && !target.includes(trimmed)) {
      target.push(trimmed);
    }
  }

  /** 本地没有 `Uuid.random()` 的现成封装，用 `util.generateRandomUUID` 的等价写法。 */
  private static newId(): string {
    return util.generateRandomUUID(false);
  }
}

/** 上游 `start(...)` 前半段算出的东西；调用方据此自己写 `AiArtifact`。 */
export interface IdentifyArtifactPlan {
  artifactId: string;
  contentHash: string;
  promptHash: string;
  prompt: string;
  preset: AiTaskPresetConfig;
}

/** `resolvePlan` 的中间结果。 */
interface IdentifyPlan {
  preset: AiTaskPresetConfig;
  prompt: string;
}
