import { describe, expect, it } from '@ohos/hypium';
import { BookVoiceBinding } from '../../../main/ets/data/repository/CastRepository';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../../../main/ets/model/ReadAloudVoice';
import { CharacterPerformanceProfile } from '../../../main/ets/model/readaloud/ReadAloudSpeechModels';
import { SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';
import { SpeechVoiceSelection, bindingVoice, buildSpeechPlanFromUnits, indexBindings,
  indexVoicesById, narrationVoice, narratorSelection, resolvedGender, roleSubject,
  segmentsFromUnits } from '../../../main/ets/domain/usecase/BuildSpeechPlanUseCase';

function voice(id: string, engineType: string, engineId: string, speakerId: string,
  enabled: boolean = true): ReadAloudVoice {
  return {
    id: id, engineType: engineType, engineId: engineId, speakerId: speakerId,
    displayName: id, traitsJson: '[]', emotionCatalogJson: '[]', managedBy: 'user',
    enabled: enabled, available: true, excluded: false,
    revision: 0, createdAt: 0, updatedAt: 0
  };
}

function binding(subjectType: string, subjectId: string, voiceId: string): BookVoiceBinding {
  return {
    bookUrl: 'book-1', subjectType: subjectType, subjectId: subjectId, voiceId: voiceId,
    locked: false, source: 'user', confidence: 1, createdAt: 0, updatedAt: 0
  };
}

function profile(characterId: string, role: string, gender: string): CharacterPerformanceProfile {
  return {
    characterId: characterId, role: role, voiceGender: gender, voiceAgeBand: 'adult',
    personality: '', updatedAt: 0
  };
}

function unit(start: number, text: string, characterId?: string): SpeechUnit {
  const out: SpeechUnit = { start: start, end: start + text.length, text: text };
  if (characterId !== undefined) {
    out.characterId = characterId;
  }
  return out;
}

export default function speechPlanBuilderTest(): void {
  describe('SpeechPlanBuilder', (): void => {
    // 上游 `BuildSpeechPlanUseCase.kt` 的旁白回落：多角色开时 narrator 优先，关时只认 defaultVoice。
    it('narration_voice_multi_speaker_on', 0, (): void => {
      const narrator = voice('narrator', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a');
      const def = voice('default', READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1', 's1');
      const sel: SpeechVoiceSelection = narrationVoice(narrator, def, true);
      expect(sel.primary?.id).assertEqual('narrator');
      // fallback 只保留「不是主选」的那个。
      expect(sel.fallback.length).assertEqual(1);
      expect(sel.fallback[0].id).assertEqual('default');
    });

    it('narration_voice_multi_speaker_off', 0, (): void => {
      const narrator = voice('narrator', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a');
      const def = voice('default', READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1', 's1');
      const sel: SpeechVoiceSelection = narrationVoice(narrator, def, false);
      // 关多角色时旁白绑定绝不能顶替 defaultVoice（上游注释：否则关掉多角色旁白还是配音页那个人）。
      expect(sel.primary?.id).assertEqual('default');
      expect(sel.fallback.length).assertEqual(0);
    });

    it('narration_voice_empty', 0, (): void => {
      const sel: SpeechVoiceSelection = narrationVoice(null, null, true);
      expect(sel.primary).assertNull();
      expect(sel.fallback.length).assertEqual(0);
    });

    // 双键绑定：同名 subjectId 在不同 subjectType 下互不覆盖。
    it('binding_key_is_typed_pair', 0, (): void => {
      const voices: ReadAloudVoice[] = [
        voice('v-char', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('v-narr', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'b')
      ];
      const byId: Map<string, ReadAloudVoice> = indexVoicesById(voices);
      const byKey: Map<string, string> = indexBindings([
        binding('character', 'same', 'v-char'),
        binding('narrator', 'same', 'v-narr')
      ]);
      expect(bindingVoice(byKey, 'character', 'same', byId)?.id).assertEqual('v-char');
      expect(bindingVoice(byKey, 'narrator', 'same', byId)?.id).assertEqual('v-narr');
      expect(bindingVoice(byKey, 'unknown', 'same', byId)).assertNull();
    });

    // 上游 `roleSubject()`：只有四个主演/配角标识算角色，其它返回 null。
    it('role_subject_only_known_roles', 0, (): void => {
      expect(roleSubject(profile('c1', 'male_lead', 'male'))).assertEqual('male_lead');
      expect(roleSubject(profile('c1', 'female_supporting', 'female'))).assertEqual('female_supporting');
      expect(roleSubject(profile('c1', 'passerby', 'male'))).assertNull();
      expect(roleSubject(null)).assertNull();
    });

    // 上游 `resolvedGender()`：voiceGender 明写优先，否则按角色标识反推。
    it('resolved_gender_prefers_explicit', 0, (): void => {
      expect(resolvedGender(profile('c1', 'male_lead', 'female'))).assertEqual('female');
      expect(resolvedGender(profile('c1', 'female_lead', 'unknown'))).assertEqual('female');
      expect(resolvedGender(profile('c1', 'male_supporting', 'unknown'))).assertEqual('male');
      expect(resolvedGender(profile('c1', 'passerby', 'unknown'))).assertNull();
    });

    it('segments_infer_role_from_character_id', 0, (): void => {
      const segs = segmentsFromUnits([unit(0, '旁白'), unit(2, '台词', 'c1')]);
      expect(segs.length).assertEqual(2);
      expect(segs[0].roleType).assertEqual('narrator');
      expect(segs[1].roleType).assertEqual('character');
      expect(segs[1].characterId).assertEqual('c1');
      expect(segs[1].paragraphIndex).assertEqual(1);
    });

    // 关多角色：整章都用 defaultVoice，不接管角色音色（上游注释原文）。
    it('plan_single_speaker_uses_default_for_all', 0, (): void => {
      const voices: ReadAloudVoice[] = [
        voice('def', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('charv', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'b')
      ];
      const rows: BookVoiceBinding[] = [
        binding('character', 'c1', 'charv'),
        binding('narrator', 'narrator', 'charv')
      ];
      const cues = buildSpeechPlanFromUnits([unit(0, '旁白'), unit(2, '台词', 'c1')],
        rows, voices, 'def', new Map<string, CharacterPerformanceProfile>(), false);
      expect(cues.length).assertEqual(2);
      // 全部指向 defaultVoice。
      expect(cues[0].voice?.id).assertEqual('def');
      expect(cues[1].voice?.id).assertEqual('def');
      expect(cues[1].characterId).assertEqual('c1');
    });

    // 开多角色：角色绑定优先于旁白，且 fallback 含旁白与默认音色。
    it('plan_multi_speaker_role_binding_wins', 0, (): void => {
      const voices: ReadAloudVoice[] = [
        voice('def', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('narr', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'b'),
        voice('charv', READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1', 's1')
      ];
      const rows: BookVoiceBinding[] = [
        binding('character', 'c1', 'charv'),
        binding('narrator', 'narrator', 'narr')
      ];
      const cues = buildSpeechPlanFromUnits([unit(0, '台词', 'c1')],
        rows, voices, 'def', new Map<string, CharacterPerformanceProfile>(), true);
      expect(cues[0].voice?.id).assertEqual('charv');
      // fallback 去掉主选后剩旁白与默认音色。
      const ids: string[] = cues[0].fallbackVoices.map((item: ReadAloudVoice): string => item.id);
      expect(ids.indexOf('charv')).assertEqual(-1);
      expect(ids.indexOf('narr') >= 0).assertTrue();
      expect(ids.indexOf('def') >= 0).assertTrue();
    });

    // 主选不可用（enabled=false）时不能出现在 fallback 里：上游没有可用性过滤，
    // 过滤发生在 SpeechVoiceRouter.route，所以这里仍应原样带出，由路由层判。
    it('plan_keeps_disabled_voice_for_router_to_filter', 0, (): void => {
      const voices: ReadAloudVoice[] = [
        voice('def', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('charv', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'b', false)
      ];
      const rows: BookVoiceBinding[] = [binding('character', 'c1', 'charv')];
      const cues = buildSpeechPlanFromUnits([unit(0, '台词', 'c1')],
        rows, voices, 'def', new Map<string, CharacterPerformanceProfile>(), true);
      expect(cues[0].voice?.id).assertEqual('charv');
    });

    it('narrator_selection_reads_narrator_binding', 0, (): void => {
      const voices: ReadAloudVoice[] = [
        voice('def', READ_ALOUD_VOICE_ENGINE_SYSTEM, '', '1'),
        voice('narr', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'b')
      ];
      const byKey: Map<string, string> = indexBindings([binding('narrator', 'narrator', 'narr')]);
      const sel: SpeechVoiceSelection =
        narratorSelection(byKey, indexVoicesById(voices), 'def', true);
      expect(sel.primary?.id).assertEqual('narr');
      const off: SpeechVoiceSelection =
        narratorSelection(byKey, indexVoicesById(voices), 'def', false);
      expect(off.primary?.id).assertEqual('def');
    });

    it('segments_keep_voice_effect', 0, (): void => {
      const withEffect: SpeechUnit = { start: 0, end: 2, text: '台词', voiceEffect: 'loli' };
      const segs = segmentsFromUnits([withEffect]);
      expect(segs[0].voiceEffect).assertEqual('loli');
      expect(segs[0].emotion).assertEqual('');
    });
  });
}
