import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery } from '../../../main/ets/data/repository/RdbQuery';
import { RegexCastEffect } from '../../../main/ets/reader/cast/RegexCastStore';
import { CastOverlayResult, CastSpeechOverlay } from '../../../main/ets/reader/cast/CastSpeechOverlay';
import { OFFSET_SEPARATOR } from '../../../main/ets/reader/cast/RegexCastSplitter';
import { SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';

/**
 * 正则角色覆盖层的仓储级集成校验。
 *
 * 纯函数用例（`RegexCastSplitter.test`）只能证明切块算法对，证明不了
 * 「库里真有一条规则时，朗读链路会把它读出来并按它切」。这里按真实链路走：
 * 写 `books` + `read_aloud_voices` + `regex_cast_rules` 三表 → 走
 * `CastSpeechOverlay.effectsForBook`（书 → 规则 → 可执行效果）→ `apply` 切块，
 * 断言命中段真的换了音色 / 真的挂了音效。
 *
 * 数据用固定的测试 bookUrl、音色 id、规则 id，用例前后各清一次，不留残留。
 */
const TEST_BOOK: string = 'regex-cast-test://book';
const TEST_BOOK_NAME: string = '正则角色测试书';
const TEST_VOICE_ID: string = 'regex-cast-test-voice';
const TEST_RULE_ID: number = 9861;

async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

async function cleanup(context: common.UIAbilityContext): Promise<void> {
  const store: relationalStore.RdbStore = await RdbQuery.store(context);
  await store.executeSql('DELETE FROM regex_cast_rules WHERE id = ?', [TEST_RULE_ID]);
  await store.executeSql('DELETE FROM read_aloud_voices WHERE id = ?', [TEST_VOICE_ID]);
  await store.executeSql('DELETE FROM `books` WHERE bookUrl = ?', [TEST_BOOK]);
}

/**
 * 造数：一本书 + 一个音色 + 一条「命中『世界』换这个音色」的规则。
 * `scope` 留空表示不限书，这样只要不别的规则干扰就能命中。
 */
async function seed(context: common.UIAbilityContext, pattern: string,
  voiceEffect: boolean): Promise<void> {
  await cleanup(context);
  const store: relationalStore.RdbStore = await RdbQuery.store(context);
  await store.executeSql(
    'INSERT OR REPLACE INTO `books` (bookUrl, tocUrl, origin, originName, name) VALUES (?, ?, ?, ?, ?)',
    [TEST_BOOK, TEST_BOOK, 'https://regex-cast.test', '正则测试源', TEST_BOOK_NAME]);
  await store.executeSql(
    'INSERT OR REPLACE INTO read_aloud_voices (id, engineType, engineId, speakerId, displayName, ' +
    'traitsJson, emotionCatalogJson, managedBy, enabled, available, excluded, revision, ' +
    'createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [TEST_VOICE_ID, 'http', '9861', 'sp-regex', '正则测试音色', '[]', '[]', 'user', 1, 1, 0, 1, 0, 0]);
  // poolKind = role（换音色），itemId 直接指到刚建的音色；配乐那条用 bgm 池，本用例不造。
  await store.executeSql(
    'INSERT OR REPLACE INTO regex_cast_rules (id, name, pattern, useRegex, poolKind, poolId, ' +
    'itemId, voiceEffect, groupId, enabled, `order`, scope, excludeScope, createdAt, updatedAt) ' +
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [TEST_RULE_ID, '世界换人', pattern, 1, 'role', '', voiceEffect ? TEST_VOICE_ID : '',
      '', '', 1, 0, null, null, 0, 0]);
}

function unitsOf(): SpeechUnit[] {
  return [{ start: 0, end: 6, text: '前面世界后面' }];
}

export default function regexCastOverlayTest(): void {
  describe('正则角色覆盖（仓储链路）', (): void => {
    it('rule_from_db_splits_and_sets_voice', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context, '世界', true);
        const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, TEST_BOOK);
        // 规则真的被读出来了：effect 带着刚写的音色 id。
        expect(effects.length).assertEqual(1);
        expect(effects[0].voiceId).assertEqual(TEST_VOICE_ID);
        const result: CastOverlayResult = CastSpeechOverlay.apply(unitsOf(), effects);
        // 命中段单独成块，并且只有它带 regexVoiceId。
        expect(result.units.length).assertEqual(3);
        expect(result.regexVoiced).assertEqual(1);
        expect(result.units[1].text).assertEqual('世界');
        expect(result.units[1].regexVoiceId).assertEqual(TEST_VOICE_ID);
        expect(result.units[0].regexVoiceId).assertEqual(undefined);
      } finally {
        await cleanup(context);
      }
    });

    // 音色解不出来（itemId 空、池也空）时规则被跳过，不能静默改行为。
    it('rule_with_unresolvable_voice_skipped', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context, '世界', false);
        const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, TEST_BOOK);
        expect(effects.length).assertEqual(0);
        // 没有效果时单元原样返回（不切块）。
        const result: CastOverlayResult = CastSpeechOverlay.apply(unitsOf(), effects);
        expect(result.units.length).assertEqual(1);
        expect(result.units[0].text).assertEqual('前面世界后面');
      } finally {
        await cleanup(context);
      }
    });

    // 规则清掉后同一段不再切块，证明上一条用例的切块确实来自库里的规则。
    it('rule_cleared_no_split', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context, '世界', true);
        await cleanup(context);
        const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, TEST_BOOK);
        expect(effects.length).assertEqual(0);
      } finally {
        await cleanup(context);
      }
    });

    // 正则的角色不跟「多角色朗读」开关：这里不传任何开关，规则照样生效。
    it('regex_independent_of_multi_speaker_switch', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context, '世界', true);
        const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, TEST_BOOK);
        const result: CastOverlayResult = CastSpeechOverlay.apply(unitsOf(), effects);
        expect(result.regexVoiced).assertEqual(1);
      } finally {
        await cleanup(context);
      }
    });

    // 空白单元在没有规则时也要丢（上游两条提前返回都调 dropSilentUnits）。
    it('blank_units_dropped_without_rules', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await cleanup(context);
        const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, TEST_BOOK);
        expect(effects.length).assertEqual(0);
        const units: SpeechUnit[] = [
          { start: 0, end: 2, text: '  ' },
          { start: 2, end: 6, text: '正文一' }
        ];
        const result: CastOverlayResult = CastSpeechOverlay.apply(units, effects);
        expect(result.units.length).assertEqual(1);
        expect(result.blankDropped).assertEqual(1);
      } finally {
        await cleanup(context);
      }
    });
  });
}
