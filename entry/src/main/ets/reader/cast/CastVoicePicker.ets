/**
 * 角色音色的自动补齐与用户绑定，逐条对应上游 `help/readaloud/cast/CastVoicePicker.kt`（124 行）。
 *
 * 两件事：
 * 1. `ensureVoice` —— 角色填了声音池但没选过音色时，从池里挑一个**用得最少**的音色补上，
 *    这样多个角色落在同一个池里时不会全挤在同一个音色上；
 * 2. `bindUserVoice` / `syncBinding` —— 把角色音色镜像进 `book_voice_bindings`，
 *    让朗读覆盖层按 profileId 也能查到这一份。
 *
 * 关键取舍（照抄上游）：没选过音色的角色**只在** `useMultiSpeaker || multiRoleCast` 开启时才补。
 * 两个开关都关着时，用户根本没打算让角色各自发音，此时补音色只会让绑定表变脏。
 */

import { BookKnowledgeRepository } from '../../data/repository/BookKnowledgeRepository';
import {
  BINDING_SOURCE_USER, BINDING_SUBJECT_CHARACTER, BookVoiceBinding, BookVoiceBindingRepository,
  CastCharacter, CastCharacterRepository
} from '../../data/repository/CastRepository';
import {
  ReadAloudSettingsRepository, ReadAloudSettingsSnapshot
} from '../../data/repository/ReadAloudSettingsRepository';
import { ReadAloudVoiceRepository } from '../../data/repository/ReadAloudVoiceRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { VoicePoolStore } from './VoicePoolStore';
import { appContainer } from '../../di/AppContainer';

export class CastVoicePicker {
  /**
   * 角色音色补齐（上游 `ensureVoice`）。
   *
   * 三种早退：池名为空（这个角色不分池）、已有可用音色、开关都没开。
   * 音色被删掉（stale）时走 `force` 的绑定同步——那条绑定指着不存在的音色，必须改。
   */
  static async ensureVoice(context: Context, character: CastCharacter): Promise<CastCharacter> {
    if (character.poolLabel.length === 0) {
      return character;
    }
    const picked: boolean = character.voiceId.length > 0;
    let stale: boolean = false;
    if (picked) {
      stale = CastVoicePicker.voiceOf(character.voiceId) === undefined;
      if (!stale) {
        return character;
      }
    }
    const settings: ReadAloudSettingsSnapshot = await appContainer().readAloudSettings.load(context);
    if (!settings.useMultiSpeaker && !settings.multiRoleCast) {
      return character;
    }
    const poolVoices: string[] = await VoicePoolStore.enabledVoiceIdsOfPool(context, character.poolLabel);
    if (poolVoices.length === 0) {
      return character;
    }
    // 同书其他角色已经占用了哪些音色：挑用得最少的那个，避免整池角色同一个声音。
    const usage: Map<string, number> = new Map<string, number>();
    const siblings = await appContainer().castCharacter.getByBook(context, character.bookUrl);
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling === undefined || sibling.id === character.id || sibling.voiceId.length === 0) {
        continue;
      }
      const count = usage.get(sibling.voiceId);
      usage.set(sibling.voiceId, count === undefined ? 1 : count + 1);
    }
    const candidates: string[] = CastVoicePicker.leastUsedVoices(poolVoices, usage);
    const pickedId = candidates[Math.floor(Math.random() * candidates.length)];
    const updated: CastCharacter = {
      id: character.id,
      bookUrl: character.bookUrl,
      name: character.name,
      poolLabel: character.poolLabel,
      voiceId: pickedId === undefined ? character.voiceId : pickedId,
      voiceEffect: character.voiceEffect,
      sortOrder: character.sortOrder,
      bubbleRuleJson: character.bubbleRuleJson,
      createdAt: character.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().castCharacter.update(context, updated);
    await CastVoicePicker.syncBinding(context, updated, stale);
    return updated;
  }

  /**
   * 上游 `leastUsedVoices`：返回用量最少的那一批（可能多个并列），调用方再随机取一个。
   */
  static leastUsedVoices(poolVoices: string[], usage: Map<string, number>): string[] {
    let least: number = -1;
    for (let index = 0; index < poolVoices.length; index++) {
      const voiceId = poolVoices[index];
      if (voiceId === undefined) {
        continue;
      }
      const count = usage.get(voiceId);
      const value: number = count === undefined ? 0 : count;
      if (least < 0 || value < least) {
        least = value;
      }
    }
    const result: string[] = [];
    for (let index = 0; index < poolVoices.length; index++) {
      const voiceId = poolVoices[index];
      if (voiceId === undefined) {
        continue;
      }
      const count = usage.get(voiceId);
      if ((count === undefined ? 0 : count) === least) {
        result.push(voiceId);
      }
    }
    return result;
  }

  /**
   * 用户手动指定音色后的绑定写入（上游 `bindUserVoice`）。
   *
   * `subjectIds` 取角色 id 加上该书同名档案的全部 id：朗读覆盖层按 profileId 查绑定，
   * 只写角色 id 那一份时按档案 id 查不到，改音色就像没生效。
   */
  static async bindUserVoice(context: Context, character: CastCharacter): Promise<void> {
    const subjectIds: string[] = [character.id];
    const profiles = await appContainer().bookKnowledge.getCharacterProfiles(
      context, character.bookUrl, 500);
    for (let index = 0; index < profiles.length; index++) {
      const profile = profiles[index];
      if (profile !== undefined && profile.bookUrl === character.bookUrl &&
        profile.name === character.name && subjectIds.indexOf(profile.id) < 0) {
        subjectIds.push(profile.id);
      }
    }
    await CastVoicePicker.writeBindings(context, character.bookUrl, subjectIds, character.voiceId,
      true, false);
  }

  /**
   * 角色音色镜像进绑定表（上游 `syncBinding`）。
   *
   * 只在该书角色档案里存在同名档案时才写——绑定主体必须是发音分析产出的 profileId，
   * 凭空插入的绑定永远读不到，只会污染配音页。用户手动锁定的绑定不被覆盖，`force` 例外
   * （那条音色已经被删掉了）。
   */
  static async syncBinding(context: Context, character: CastCharacter, force: boolean): Promise<void> {
    if (character.voiceId.length === 0) {
      return;
    }
    const profiles = await appContainer().bookKnowledge.getCharacterProfiles(
      context, character.bookUrl, 500);
    const subjectIds: string[] = [];
    for (let index = 0; index < profiles.length; index++) {
      const profile = profiles[index];
      if (profile !== undefined && profile.bookUrl === character.bookUrl &&
        profile.name === character.name) {
        subjectIds.push(profile.id);
      }
    }
    if (subjectIds.length === 0) {
      return;
    }
    await CastVoicePicker.writeBindings(context, character.bookUrl, subjectIds, character.voiceId,
      false, force);
  }

  /** 读一行音色（上游 `readAloudVoiceDao.getVoice(id)`；本地目录是内存快照，按 id 找即可）。 */
  private static voiceOf(voiceId: string): ReadAloudVoice | undefined {
    const voices: ReadAloudVoice[] = appContainer().readAloudVoice.getAll();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && voice.id === voiceId) {
        return voice;
      }
    }
    return undefined;
  }

  /**
   * 批量写绑定。
   *
   * `locked` = true 是「用户手动指定」，false 是「自动补齐的镜像」；`force` 只影响
   * 已锁定绑定的跳过判断——自动补齐不能顶掉用户的选择，但音色被删时非改不可。
   */
  private static async writeBindings(context: Context, bookUrl: string, subjectIds: string[],
    voiceId: string, locked: boolean, force: boolean): Promise<void> {
    const now = Date.now();
    for (let index = 0; index < subjectIds.length; index++) {
      const subjectId = subjectIds[index];
      if (subjectId === undefined) {
        continue;
      }
      const existing = await appContainer().bookVoiceBinding.getBinding(
        context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
      if (voiceId.length === 0) {
        if (existing !== undefined) {
          await appContainer().bookVoiceBinding.deleteBinding(
            context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
        }
        continue;
      }
      if (existing !== undefined && existing.locked && !force) {
        continue;
      }
      if (existing !== undefined && existing.voiceId === voiceId) {
        continue;
      }
      const binding: BookVoiceBinding = {
        bookUrl: bookUrl,
        subjectType: BINDING_SUBJECT_CHARACTER,
        subjectId: subjectId,
        voiceId: voiceId,
        locked: existing !== undefined ? (existing.locked || locked) : locked,
        source: existing !== undefined ? existing.source : BINDING_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      await appContainer().bookVoiceBinding.upsertBinding(context, binding);
    }
  }

  /**
   * 删掉某主体的角色音色绑定（上游 `BookCastStore.deleteCharacter` 里的
   * `forgetVoiceBinding`）：删除角色时把角色行 id 与档案 id 两套都清一遍。
   */
  static async forgetVoiceBinding(context: Context, bookUrl: string, subjectId: string): Promise<void> {
    await appContainer().bookVoiceBinding.deleteBinding(context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
  }

  /** 取某主体已绑定的音色 id，没有绑定返回空串（上游 `getBinding(...)?.voiceId.orEmpty()`）。 */
  static async boundVoiceId(context: Context, bookUrl: string, subjectId: string): Promise<string> {
    const binding = await appContainer().bookVoiceBinding.getBinding(
      context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
    return binding === undefined ? '' : binding.voiceId;
  }
}
