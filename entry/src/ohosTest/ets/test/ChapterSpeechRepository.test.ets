import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { ChapterSpeechRepository } from '../../../main/ets/data/repository/ChapterSpeechRepository';
import {
  ChapterSpeechAnalysis,
  ChapterSpeechSegment,
  SPEECH_ANALYSIS_STATUS_PARTIAL,
  SPEECH_ANALYSIS_STATUS_SUCCESS,
  SPEECH_ROLE_CHARACTER,
  SPEECH_ROLE_NARRATOR,
  SPEECH_SOURCE_AI,
  SPEECH_SOURCE_RULE
} from '../../../main/ets/model/readaloud/ReadAloudSpeechModels';
import { appContainer } from '../../../main/ets/di/AppContainer';

const TEST_BOOK: string = 'chapter-speech-test://book';
const TEST_CHAPTER: number = 3;
const TEST_HASH: string = 'hash-abc';

/** 拿到一个真实 Context（同 ReadAloudCueRouting.test 的做法）。 */
async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

function analysisOf(id: string, resolverVersion: string, status: string): ChapterSpeechAnalysis {
  const value: ChapterSpeechAnalysis = {
    id: id,
    bookUrl: TEST_BOOK,
    chapterIndex: TEST_CHAPTER,
    contentHash: TEST_HASH,
    resolverVersion: resolverVersion,
    characterRevision: 'rev-1',
    status: status as 'pending' | 'running' | 'success' | 'partial' | 'failed',
    error: '',
    createdAt: 1000,
    updatedAt: 2000
  };
  return value;
}

function segmentOf(
  id: string,
  analysisId: string,
  paragraphIndex: number,
  start: number,
  end: number,
  text: string,
  roleType: string
): ChapterSpeechSegment {
  const value: ChapterSpeechSegment = {
    id: id,
    analysisId: analysisId,
    bookUrl: TEST_BOOK,
    chapterIndex: TEST_CHAPTER,
    paragraphIndex: paragraphIndex,
    start: start,
    end: end,
    chapterPosition: paragraphIndex * 100 + start,
    text: text,
    roleType: roleType as 'narrator' | 'character' | 'thought' | 'unknown',
    characterId: null,
    characterName: '',
    emotion: '',
    voiceEffect: '',
    confidence: 0.72,
    source: SPEECH_SOURCE_RULE,
    userLocked: false,
    createdAt: 1000,
    updatedAt: 2000
  };
  return value;
}

export default function chapterSpeechRepositoryTest(): void {
  describe('ChapterSpeechRepository', (): void => {
    it('save_then_get_analysis_and_segments', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-1', 'v-rule', SPEECH_ANALYSIS_STATUS_PARTIAL);
      const segments: ChapterSpeechSegment[] = [
        segmentOf('s-1', 'a-1', 0, 0, 5, '旁白一', SPEECH_ROLE_NARRATOR),
        segmentOf('s-2', 'a-1', 0, 5, 9, '角色一', SPEECH_ROLE_CHARACTER)
      ];
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, segments);

      const loaded = await appContainer().chapterSpeech.getAnalysis(context, TEST_BOOK, TEST_CHAPTER, TEST_HASH, 'v-rule');
      expect(loaded !== null).assertTrue();
      if (loaded !== null) {
        expect(loaded.id).assertEqual('a-1');
        expect(loaded.characterRevision).assertEqual('rev-1');
        expect(loaded.status).assertEqual(SPEECH_ANALYSIS_STATUS_PARTIAL);
        expect(loaded.createdAt).assertEqual(1000);
        expect(loaded.updatedAt).assertEqual(2000);
      }

      const loadedSegments = await appContainer().chapterSpeech.getSegments(context, 'a-1');
      expect(loadedSegments.length).assertEqual(2);
      expect(loadedSegments[0].id).assertEqual('s-1');
      expect(loadedSegments[1].id).assertEqual('s-2');
      expect(loadedSegments[1].roleType).assertEqual(SPEECH_ROLE_CHARACTER);
      expect(loadedSegments[1].start).assertEqual(5);
      expect(loadedSegments[1].end).assertEqual(9);
      expect(loadedSegments[1].chapterPosition).assertEqual(5);
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });

    it('different_resolver_version_is_a_miss', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-2', 'v-rule', SPEECH_ANALYSIS_STATUS_SUCCESS);
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, []);

      const hit = await appContainer().chapterSpeech.getAnalysis(context, TEST_BOOK, TEST_CHAPTER, TEST_HASH, 'v-rule');
      expect(hit !== null).assertTrue();
      // 换分片方式 → resolverVersion 变 → 必须 miss（上游缓存键就是这四元组）
      const miss = await appContainer().chapterSpeech.getAnalysis(context, TEST_BOOK, TEST_CHAPTER, TEST_HASH, 'v-ai');
      expect(miss === null).assertTrue();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });

    it('save_twice_replaces_segments', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-3', 'v-rule', SPEECH_ANALYSIS_STATUS_SUCCESS);
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, [
        segmentOf('s-1', 'a-3', 0, 0, 5, '第一版', SPEECH_ROLE_NARRATOR)
      ]);
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, [
        segmentOf('s-10', 'a-3', 1, 0, 3, '第二版甲', SPEECH_ROLE_NARRATOR),
        segmentOf('s-11', 'a-3', 1, 3, 6, '第二版乙', SPEECH_ROLE_CHARACTER)
      ]);
      const loaded = await appContainer().chapterSpeech.getSegments(context, 'a-3');
      expect(loaded.length).assertEqual(2);
      expect(loaded[0].id).assertEqual('s-10');
      expect(loaded[1].id).assertEqual('s-11');
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });

    it('segments_ordered_by_paragraph_start_end', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-4', 'v-rule', SPEECH_ANALYSIS_STATUS_SUCCESS);
      // 故意乱序写入，读回必须按 paragraphIndex / start / end 排好
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, [
        segmentOf('s-c', 'a-4', 1, 5, 9, '丙', SPEECH_ROLE_NARRATOR),
        segmentOf('s-a', 'a-4', 0, 5, 9, '甲', SPEECH_ROLE_NARRATOR),
        segmentOf('s-b', 'a-4', 0, 0, 5, '乙', SPEECH_ROLE_NARRATOR)
      ]);
      const loaded = await appContainer().chapterSpeech.getSegments(context, 'a-4');
      expect(loaded.length).assertEqual(3);
      expect(loaded[0].id).assertEqual('s-b');
      expect(loaded[1].id).assertEqual('s-a');
      expect(loaded[2].id).assertEqual('s-c');
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });

    it('character_id_null_round_trips', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-5', 'v-ai', SPEECH_ANALYSIS_STATUS_SUCCESS);
      const withCharacter = segmentOf('s-1', 'a-5', 0, 0, 5, '有人念', SPEECH_ROLE_CHARACTER);
      withCharacter.characterId = 'c-9';
      withCharacter.characterName = '张三';
      withCharacter.source = SPEECH_SOURCE_AI;
      withCharacter.confidence = 0.88;
      const withoutCharacter = segmentOf('s-2', 'a-5', 1, 0, 5, '没人念', SPEECH_ROLE_NARRATOR);
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, [withCharacter, withoutCharacter]);

      const loaded = await appContainer().chapterSpeech.getSegments(context, 'a-5');
      expect(loaded.length).assertEqual(2);
      expect(loaded[0].characterId).assertEqual('c-9');
      expect(loaded[0].characterName).assertEqual('张三');
      expect(loaded[0].source).assertEqual(SPEECH_SOURCE_AI);
      expect(loaded[0].confidence).assertEqual(0.88);
      expect(loaded[1].characterId === null).assertTrue();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });

    it('replace_segments_requires_same_analysis', 0, async (): Promise<void> => {
      const context: Context = await resolveContext();
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
      const analysis: ChapterSpeechAnalysis = analysisOf('a-6', 'v-rule', SPEECH_ANALYSIS_STATUS_SUCCESS);
      await appContainer().chapterSpeech.saveAnalysis(context, analysis, []);
      let threw: boolean = false;
      try {
        // 片段属于别的分析 → 必须拒绝（上游 require 的等价物）
        await appContainer().chapterSpeech.replaceSegments(context, 'a-6', [
          segmentOf('s-1', 'other-analysis', 0, 0, 5, '不该写进去', SPEECH_ROLE_NARRATOR)
        ]);
      } catch (error) {
        threw = true;
      }
      expect(threw).assertTrue();
      const loaded = await appContainer().chapterSpeech.getSegments(context, 'a-6');
      expect(loaded.length).assertEqual(0);
      await appContainer().chapterSpeech.deleteChapter(context, TEST_BOOK, TEST_CHAPTER);
    });
  });
}
