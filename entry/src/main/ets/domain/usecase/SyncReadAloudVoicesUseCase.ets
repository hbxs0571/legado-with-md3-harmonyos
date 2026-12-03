/**
 * 音色目录同步的通用主体，逐条对齐上游 `domain/usecase/SyncReadAloudVoicesUseCase.kt`（103 行）。
 *
 * 职责边界（上游如此，本地照抄）：
 * - 本类只做「给一批目录条目，算出增/改/下架/删」，存储读写全部走
 *   [ReadAloudVoiceGateway]，不直连 DAO —— 这样引擎导入与备份恢复才能共用同一个事务边界。
 * - httpTTS 源专有的「从 draft 造条目」「限定回收到单个引擎」在
 *   `SyncHttpTtsCatalogUseCase` 里，本类不掺和。
 *
 * 上游的三条硬语义（照抄，不能省）：
 * 1. **回收范围由 [managedScope] 决定**。默认不限，即凡 [managedSources] 里缺失的行都参与回收；
 *    按单个引擎同步目录时调用方必须传 `voice => voice.engineId === engineId`，
 *    否则同步 A 引擎会把 B 引擎的目录行判成「本次没出现」而误删。
 * 2. **`excluded` 不复活**。用户排除过的音色，源重新导入时保留 `excluded`，
 *    否则下次导入同一个源会把它当成新音色重新插回来。
 * 3. **`engineType` 在 [removeMissingEngineTypes] 里的走硬删**，否则只软下架
 *    （`available = false`），行必须留着。
 */

import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { VoiceCatalogEntry } from '../../model/readaloud/ReadAloudSpeechModels';
import { speechVoiceId } from '../../model/readaloud/SpeechIdentity';
import { ReadAloudVoiceGateway } from '../gateway/ReadAloudVoiceGateway';

/** 同步结果计数，对应上游 `SyncReadAloudVoicesResult`。 */
export interface SyncReadAloudVoicesResult {
  /** 本次新插入的行数。 */
  inserted: number;
  /** 本次内容有变化而重写的行数。 */
  updated: number;
  /** 本次下架（软）或删除（硬）的行数。 */
  unavailable: number;
}

/** 回收阶段的额外范围限定，对应上游 `managedScope: (ReadAloudVoice) -> Boolean`。 */
export type ManagedVoiceScope = (voice: ReadAloudVoice) => boolean;

/** 默认不限范围（上游 `{ true }`）。 */
export const managedVoiceScopeAll: ManagedVoiceScope = (): boolean => true;

/**
 * 逐字段比较，等价 Kotlin data class 的 `voice != old`。
 * ArkTS 没有结构相等，必须自己比；字段顺序与 [ReadAloudVoice] 声明一致。
 */
function sameVoice(left: ReadAloudVoice, right: ReadAloudVoice): boolean {
  return left.id === right.id &&
    left.engineType === right.engineType &&
    left.engineId === right.engineId &&
    left.speakerId === right.speakerId &&
    left.displayName === right.displayName &&
    left.traitsJson === right.traitsJson &&
    left.emotionCatalogJson === right.emotionCatalogJson &&
    left.managedBy === right.managedBy &&
    left.enabled === right.enabled &&
    left.available === right.available &&
    left.excluded === right.excluded &&
    left.revision === right.revision &&
    left.createdAt === right.createdAt &&
    left.updatedAt === right.updatedAt;
}

export class SyncReadAloudVoicesUseCase {
  private readonly voiceGateway: ReadAloudVoiceGateway;

  constructor(voiceGateway: ReadAloudVoiceGateway) {
    this.voiceGateway = voiceGateway;
  }

  /**
   * 同步一批目录条目。
   *
   * @param entries 待写入的目录行；同一 `(engineType, engineId, speakerId)` 只保留第一条
   * @param managedSources 参与回收的 `managedBy` 集合
   * @param removeMissingEngineTypes 缺失时硬删的引擎类型集合（其余软下架）
   * @param managedScope 回收阶段的额外范围限定；按单引擎同步时必须传
   * @param now 本次同步的基准时间，缺省取当前时刻
   */
  async execute(entries: VoiceCatalogEntry[], managedSources: Set<string>,
    removeMissingEngineTypes: Set<string> = new Set<string>(),
    managedScope: ManagedVoiceScope = managedVoiceScopeAll,
    now: number = Date.now()): Promise<SyncReadAloudVoicesResult> {
    return await this.voiceGateway.withTransaction<SyncReadAloudVoicesResult>(
      async (): Promise<SyncReadAloudVoicesResult> => {
        const existing: ReadAloudVoice[] = await this.voiceGateway.getVoices();
        const existingById: Map<string, ReadAloudVoice> = new Map<string, ReadAloudVoice>();
        for (let index = 0; index < existing.length; index++) {
          const voice = existing[index];
          if (voice === undefined) {
            continue;
          }
          existingById.set(voice.id, voice);
        }

        // 上游 distinctBy { Triple(engineType, engineId, speakerId) }：同键只保留第一条
        const seen: Set<string> = new Set<string>();
        const incomingEntries: VoiceCatalogEntry[] = [];
        const incomingIds: string[] = [];
        for (let index = 0; index < entries.length; index++) {
          const entry = entries[index];
          if (entry === undefined) {
            continue;
          }
          const dedupeKey: string = `${entry.engineType}\u0000${entry.engineId}\u0000${entry.speakerId}`;
          if (seen.has(dedupeKey)) {
            continue;
          }
          seen.add(dedupeKey);
          incomingEntries.push(entry);
          incomingIds.push(speechVoiceId(entry.engineType, entry.engineId, entry.speakerId));
        }

        let inserted: number = 0;
        let updated: number = 0;
        for (let index = 0; index < incomingEntries.length; index++) {
          const entry = incomingEntries[index];
          const id: string = incomingIds[index];
          const old: ReadAloudVoice | undefined = existingById.get(id);
          const metadataChanged: boolean = old === undefined ||
            old.engineType !== entry.engineType ||
            old.engineId !== entry.engineId ||
            old.speakerId !== entry.speakerId ||
            old.displayName !== entry.displayName ||
            old.traitsJson !== entry.traitsJson ||
            old.emotionCatalogJson !== entry.emotionCatalogJson ||
            old.managedBy !== entry.managedBy;
          let revision: number;
          if (old === undefined) {
            revision = entry.sourceRevision;
          } else if (metadataChanged) {
            revision = Math.max(entry.sourceRevision, old.revision + 1);
          } else {
            revision = Math.max(entry.sourceRevision, old.revision);
          }
          const voice: ReadAloudVoice = {
            id: id,
            engineType: entry.engineType,
            engineId: entry.engineId,
            speakerId: entry.speakerId,
            displayName: entry.displayName,
            traitsJson: entry.traitsJson,
            emotionCatalogJson: entry.emotionCatalogJson,
            managedBy: entry.managedBy,
            enabled: old === undefined ? true : old.enabled,
            available: true,
            // 用户排除过的音色不能因为源重新导入而复活
            excluded: old === undefined ? false : old.excluded,
            revision: revision,
            createdAt: old === undefined ? now : old.createdAt,
            updatedAt: (old === undefined || metadataChanged || !old.available || revision !== old.revision)
              ? now : old.updatedAt
          };
          if (old === undefined) {
            inserted += 1;
            await this.voiceGateway.upsertVoice(voice);
          } else if (!sameVoice(voice, old)) {
            updated += 1;
            await this.voiceGateway.upsertVoice(voice);
          }
        }

        let unavailable: number = 0;
        for (let index = 0; index < existing.length; index++) {
          const voice = existing[index];
          if (voice === undefined) {
            continue;
          }
          if (!managedSources.has(voice.managedBy)) {
            continue;
          }
          if (!managedScope(voice)) {
            continue;
          }
          if (incomingIds.indexOf(voice.id) >= 0) {
            continue;
          }
          if (removeMissingEngineTypes.has(voice.engineType)) {
            unavailable += 1;
            await this.voiceGateway.deleteVoice(voice);
          } else if (voice.available) {
            unavailable += 1;
            const stale: ReadAloudVoice = {
              id: voice.id,
              engineType: voice.engineType,
              engineId: voice.engineId,
              speakerId: voice.speakerId,
              displayName: voice.displayName,
              traitsJson: voice.traitsJson,
              emotionCatalogJson: voice.emotionCatalogJson,
              managedBy: voice.managedBy,
              enabled: voice.enabled,
              available: false,
              excluded: voice.excluded,
              revision: voice.revision,
              createdAt: voice.createdAt,
              updatedAt: now
            };
            await this.voiceGateway.upsertVoice(stale);
          }
        }
        return { inserted: inserted, updated: updated, unavailable: unavailable };
      });
  }
}
