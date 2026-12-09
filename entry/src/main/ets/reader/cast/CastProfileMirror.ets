/**
 * 配音角色并入官方人物档案：分配出去的人物在「人物」页要看得见，能配头像、别名、简介。
 *
 * 逐条对应上游 `help/readaloud/cast/CastProfileMirror.kt`（67 行）：
 * - 新建角色时档案 id 直接用角色 id，音色绑定（`book_voice_bindings` 以档案 id 为主体）、
 *   朗读覆盖层与人物页就指向同一条记录；
 * - 池名写进 `voiceAgeBand` 那一列——该列存的就是声音池名（见 `VoicePoolStore.poolNameOrEmpty`）。
 */

import {
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BookKnowledgeRepository, BookCharacterProfile
} from '../../data/repository/BookKnowledgeRepository';
import { CastCharacter, CastCharacterRepository } from '../../data/repository/CastRepository';
import { VoicePoolStore } from './VoicePoolStore';
import { appContainer } from '../../di/AppContainer';

/** 上游 `BookCharacterProfile.STATUS_ACTIVE`，直接用仓储导出的常量。 */
const PROFILE_STATUS_ACTIVE: number = BK_STATUS_ACTIVE;
/** 上游 `BookCharacterProfile.SOURCE_USER`。 */
const PROFILE_SOURCE_USER: string = BK_SOURCE_USER;

export class CastProfileMirror {
  /**
   * 本书所有配音角色补一遍档案。
   *
   * 只有 `cast_characters` 行、没有档案的旧角色，官方「人物」一节会显示「还没有人物档案」，
   * 两边 id 对不上。进配音页时补一次，之后 id 一致、双向都读得到。
   */
  static async backfillAll(context: Context, bookUrl: string): Promise<void> {
    if (bookUrl.length === 0) {
      return;
    }
    const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character !== undefined) {
        await CastProfileMirror.ensure(context, character);
      }
    }
  }

  /**
   * 单个角色的档案补齐/回写。
   *
   * 先按 id 找：配音角色建档用的就是角色 id，那条档案一定是这个人的。
   * 按名字兜底只认**名字完全相等**的那条：`getCharacterProfile` 连 `aliasesJson` 一起 LIKE，
   * 拿它按名找会把「记着这个别名的别人」捞出来改名，一次错误的 upsert 就同时破坏
   * 档案与角色行的对应、气泡和配音跟着错。
   */
  static async ensure(context: Context, character: CastCharacter): Promise<void> {
    if (character.name.length === 0) {
      return;
    }
    const bookUrl = character.bookUrl;
    let target = await appContainer().bookKnowledge.getCharacterProfile(context, bookUrl, character.id);
    if (target !== undefined && target.bookUrl !== bookUrl) {
      target = undefined;
    }
    if (target === undefined) {
      const profiles = await appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 500);
      for (let index = 0; index < profiles.length; index++) {
        const profile = profiles[index];
        if (profile !== undefined && profile.bookUrl === bookUrl &&
          profile.name === character.name && profile.id !== character.id) {
          target = profile;
          break;
        }
      }
    }
    const now = Date.now();
    if (target !== undefined) {
      const sameIdentity: boolean = target.name === character.name &&
        VoicePoolStore.poolNameOrEmpty(target.voiceAgeBand) === character.poolLabel;
      if (sameIdentity && target.status === PROFILE_STATUS_ACTIVE) {
        return;
      }
      const updated: BookCharacterProfile = {
        id: target.id,
        bookUrl: target.bookUrl,
        name: character.name,
        aliasesJson: target.aliasesJson,
        avatarUri: target.avatarUri,
        tagsJson: target.tagsJson,
        role: target.role,
        voiceGender: target.voiceGender,
        voiceAgeBand: character.poolLabel,
        personality: target.personality,
        summary: target.summary,
        // 重新建同名角色就是把这条档案放回配音链路（删除时置过 DISABLED）
        status: PROFILE_STATUS_ACTIVE,
        source: target.source,
        confidence: target.confidence,
        schemaVersion: target.schemaVersion,
        createdAt: target.createdAt,
        updatedAt: now
      };
      await appContainer().bookKnowledge.upsertCharacterProfile(context, updated);
      return;
    }
    const created: BookCharacterProfile = {
      id: character.id,
      bookUrl: bookUrl,
      name: character.name,
      aliasesJson: '',
      avatarUri: undefined,
      tagsJson: '',
      role: '',
      voiceGender: '',
      voiceAgeBand: character.poolLabel,
      personality: '',
      summary: '',
      status: PROFILE_STATUS_ACTIVE,
      source: PROFILE_SOURCE_USER,
      confidence: 1,
      schemaVersion: 1,
      createdAt: character.createdAt,
      updatedAt: now
    };
    await appContainer().bookKnowledge.upsertCharacterProfile(context, created);
  }
}
