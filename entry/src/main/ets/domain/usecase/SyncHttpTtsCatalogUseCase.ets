/**
 * httpTTS 源自带目录（speakersJson / emotionsJson）同步进 `read_aloud_voices`。
 * 逐条对齐上游 `domain/usecase/SyncHttpTtsCatalogUseCase.kt`（62 行）。
 *
 * 本类只做 httpTTS 专有的三件事，主体算法在 [SyncReadAloudVoicesUseCase]：
 * 1. 把 `HttpTtsCatalogDraft` 的 speakers / emotions 转成 `VoiceCatalogEntry`（补 engineType / engineId）；
 * 2. 固定 `managedSources = {MANAGED_BY_HTTP_SOURCE_CATALOG}`、`removeMissingEngineTypes = {ENGINE_HTTP}`；
 * 3. 把回收范围限定在**单个 engineId** 上。
 *
 * 第 3 条是必须的（上游注释 `SyncHttpTtsCatalogUseCase.kt:12-16`）：
 * `SyncReadAloudVoicesUseCase` 默认按 `managedBy` 全局回收，直接用的话导入 B 引擎
 * 会把 A 引擎的目录行当成「本次没出现」删掉。
 *
 * 目录的权威副本是表里那些行，不是源 JSON：导入之后改引擎、删引擎都只动表，源 JSON 不回写。
 */

import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG } from '../../model/ReadAloudVoice';
import { HttpTtsCatalogDraft, HttpTtsEmotionDraft } from '../../data/repository/HttpTtsImporter';
import { VoiceCatalogEntry, voiceCatalogEntry } from '../../model/readaloud/ReadAloudSpeechModels';
import { SyncReadAloudVoicesResult, SyncReadAloudVoicesUseCase } from './SyncReadAloudVoicesUseCase';

/** 情绪目录整体序列化成 JSON，挂到该引擎每个音色上（上游 `GSON.toJson(draft.emotions)`）。 */
function emotionsJsonOf(emotions: HttpTtsEmotionDraft[]): string {
  const items: Object[] = [];
  for (let index = 0; index < emotions.length; index++) {
    const emotion = emotions[index];
    if (emotion === undefined) {
      continue;
    }
    const item: Record<string, string> = {};
    item['emotionName'] = emotion.emotionName;
    item['emotionTag'] = emotion.emotionTag;
    items.push(item);
  }
  return JSON.stringify(items);
}

/** tags 数组序列化，与上游 `GSON.toJson(speaker.tags)` 等价。 */
function tagsJsonOf(tags: string[]): string {
  return JSON.stringify(tags);
}

export class SyncHttpTtsCatalogUseCase {
  private readonly syncReadAloudVoices: SyncReadAloudVoicesUseCase;

  constructor(syncReadAloudVoices: SyncReadAloudVoicesUseCase) {
    this.syncReadAloudVoices = syncReadAloudVoices;
  }

  /**
   * 同步一条 httpTTS 源自带的目录。
   *
   * 源没带目录时什么都不做（返回全 0）。**不能顺势清空**：旧备份及不带目录的源更新
   * 没有 `speakersJson` 字段，恢复时会把每个源都当成「新版去掉了目录」，
   * 把用户已有的目录整批删掉（上游 `SyncHttpTtsCatalogUseCase.kt:22-28`）。
   *
   * @param engineId httpTTS 源的 id（字符串形式）
   * @param draft 源自带的目录草稿
   * @param sourceRevision 源版本号；同一条源重复导入时靠它决定 `revision` 是否递增
   */
  async execute(engineId: string, draft: HttpTtsCatalogDraft,
    sourceRevision: number = 0): Promise<SyncReadAloudVoicesResult> {
    if (draft.speakers.length === 0) {
      return { inserted: 0, updated: 0, unavailable: 0 };
    }
    // 情绪在源里是引擎级的，整份挂到每个音色上：播放时按音色取，不用再回落引擎行
    const emotionCatalogJson: string = emotionsJsonOf(draft.emotions);
    const entries: VoiceCatalogEntry[] = [];
    for (let index = 0; index < draft.speakers.length; index++) {
      const speaker = draft.speakers[index];
      if (speaker === undefined) {
        continue;
      }
      entries.push(voiceCatalogEntry(
        READ_ALOUD_VOICE_ENGINE_HTTP,
        engineId,
        speaker.toneID,
        speaker.speakerName,
        tagsJsonOf(speaker.tags),
        emotionCatalogJson,
        sourceRevision,
        READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG));
    }
    return await this.sync(engineId, entries);
  }

  /** 引擎被删除时清掉它上一次导入留下的行，否则这些目录行会变成孤儿（上游 `clear`）。 */
  async clear(engineId: string): Promise<SyncReadAloudVoicesResult> {
    return await this.sync(engineId, []);
  }

  /**
   * 固定 httpTTS 的回收口径，并把范围钉在单个引擎上。
   * 上游 `SyncHttpTtsCatalogUseCase.kt:52-58`。
   */
  private async sync(engineId: string, entries: VoiceCatalogEntry[]): Promise<SyncReadAloudVoicesResult> {
    const managedSources: Set<string> = new Set<string>();
    managedSources.add(READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG);
    const removeMissingEngineTypes: Set<string> = new Set<string>();
    removeMissingEngineTypes.add(READ_ALOUD_VOICE_ENGINE_HTTP);
    return await this.syncReadAloudVoices.execute(entries, managedSources, removeMissingEngineTypes,
      (voice: ReadAloudVoice): boolean => voice.engineId === engineId);
  }
}
