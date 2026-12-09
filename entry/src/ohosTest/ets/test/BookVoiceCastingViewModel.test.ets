import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../../../main/ets/di/AppContainer';
import {
  BookVoiceCastingEffect,
  BookVoiceCastingUiState,
  CastingSubjectKind,
  VoiceCastingItemUi,
  emptyBookVoiceCastingUiState,
  bookVoiceCastingIntentRefresh,
  bookVoiceCastingIntentSaveCharacterOrder,
  bookVoiceCastingIntentSetAvatar,
  bookVoiceCastingIntentSetNarratorVoice
} from '../../../main/ets/domain/contract/BookVoiceCastingContract';
import {
  BookVoiceCastingViewModel,
  ROLE_TIER_LEAD,
  ROLE_TIER_SUPPORTING,
  castRoleLabelOf,
  castRoleTierOf
} from '../../../main/ets/viewmodel/BookVoiceCastingViewModel';
import {
  BK_ROLE_FEMALE_SUPPORTING,
  BK_ROLE_MALE_LEAD,
  BookCharacterProfile
} from '../../../main/ets/data/entities/BookKnowledge';
import { ReadAloudVoice } from '../../../main/ets/model/ReadAloudVoice';
import { CastCharacter } from '../../../main/ets/data/repository/CastRepository';

/**
 * 批6 `BookVoiceCastingViewModel` 的落盘护栏。
 *
 * 为什么要这组用例：配音页的「有没有声音」全靠容器把三张表合成一份状态——
 * `cast_characters`（角色行）、`book_knowledge`（人物档案）、`book_voice_bindings`（音色绑定）。
 * 三者只要有一处对不上，界面就静默显示「尚未指定声音」，点什么都看不出错在哪：
 * - 档案与角色行按 id 对应（上一版页面按 name 匹配，同名不同池直接串行）；
 * - 绑定主体必须是 `narrator/narrator`，写错 subjectType 就永远读不回来；
 * - 排序先看 `sortOrder`（>0 才算排过），再按角色档位，写库与重进要一致。
 *
 * 这里绕过 UI 直接验「容器 → 数据层 → 重进仍在」整条链路，
 * 造的数据一律 `__批6_配音_` 前缀，跑完即删，不污染用户已有人物与角色。
 */
const PREFIX: string = '__批6_配音_';
const VOICE_ID: string = PREFIX + '音色';
const VOICE_NAME: string = PREFIX + '测试音色';
const LEAD_NAME: string = PREFIX + '男主';
const SUPPORT_NAME: string = PREFIX + '女配';
const AVATAR_URI: string =
  'file:///data/storage/el2/base/haps/entry/files/character_avatars/__bat6_avatar__.png';

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 轮询等待条件成立；容器内部是串行 Promise 链，没有可 await 的句柄。 */
async function waitFor(check: () => boolean): Promise<boolean> {
  for (let i = 0; i < 60; i++) {
    if (check()) {
      return true;
    }
    await new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, 100);
    });
  }
  return false;
}

function sleep(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, ms);
  });
}

function itemOf(state: BookVoiceCastingUiState, subjectId: string): VoiceCastingItemUi | undefined {
  for (let index = 0; index < state.items.length; index++) {
    const item = state.items[index];
    if (item !== undefined && item.subjectId === subjectId) {
      return item;
    }
  }
  return undefined;
}

function indexOfSubject(state: BookVoiceCastingUiState, subjectId: string): number {
  for (let index = 0; index < state.items.length; index++) {
    const item = state.items[index];
    if (item !== undefined && item.subjectId === subjectId) {
      return index;
    }
  }
  return -1;
}

function testVoice(): ReadAloudVoice {
  const now = Date.now();
  return {
    id: VOICE_ID,
    engineType: 'system',
    engineId: 'probe-engine',
    speakerId: '',
    displayName: VOICE_NAME,
    traitsJson: '[]',
    emotionCatalogJson: '[]',
    managedBy: 'user',
    enabled: true,
    available: true,
    excluded: false,
    revision: 0,
    createdAt: now,
    updatedAt: now
  };
}

/** 清掉本次测试造的档案、角色行与音色，保证重复跑也干净。 */
async function cleanup(ctx: Context, bookUrl: string): Promise<void> {
  if (bookUrl.length > 0) {
    const profiles = await appContainer().bookKnowledge.getCharacterProfiles(ctx, bookUrl, 500);
    for (let index = 0; index < profiles.length; index++) {
      const profile = profiles[index];
      if (profile !== undefined && profile.name.startsWith(PREFIX)) {
        await appContainer().castCharacter.delete(ctx, profile.id);
        await appContainer().bookKnowledge.deleteCharacterProfile(ctx, bookUrl, profile.id);
      }
    }
    const rows = await appContainer().castCharacter.getByBook(ctx, bookUrl);
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined && row.name.startsWith(PREFIX)) {
        await appContainer().castCharacter.delete(ctx, row.id);
      }
    }
  }
  const voices = appContainer().readAloudVoice.getAll();
  for (let index = 0; index < voices.length; index++) {
    const voice = voices[index];
    if (voice !== undefined && voice.id === VOICE_ID) {
      await appContainer().readAloudVoiceGateway.deleteVoice(voice);
    }
  }
  await appContainer().readAloudVoice.load(ctx);
}

export default function bookVoiceCastingViewModelTest() {
  describe('BookVoiceCastingViewModel', () => {
    let context: Context | undefined = undefined;
    let bookUrl: string = '';
    let model: BookVoiceCastingViewModel | undefined = undefined;
    let state: BookVoiceCastingUiState = emptyBookVoiceCastingUiState();
    let effects: string[] = [];
    let leadId: string = '';
    let supportId: string = '';

    beforeAll(async () => {
      const ctx = await resolveContext();
      context = ctx;
      const books = await appContainer().book.loadImportedBooks(ctx);
      // 配音页的 `bookId` 只是角色行/档案/绑定的分组键，数据层不校验它是不是真实书，
      // 所以这里用固定假 url，既不依赖设备上恰好有书，也不会碰到用户真实角色的数据。
      bookUrl = PREFIX + '书';
      if (books.length === 0) {
        console.info('[B6-CAST] 书架为空，仍用假 bookUrl 造数（数据层只按该键分组）');
      }
      await cleanup(ctx, bookUrl);

      // 造一个可用音色：旁白绑定的目标，也是 voices 列表里唯一 selectable 的候选。
      await appContainer().readAloudVoiceGateway.upsertVoice(testVoice());
      await appContainer().readAloudVoice.load(ctx);

      // 造两份人物档案（男主 / 女配）：进页面时 `migrateLegacyProfiles` 会把它们导成角色行。
      const lead: BookCharacterProfile =
        appContainer().bookKnowledge.createProfile(bookUrl, { name: LEAD_NAME, role: BK_ROLE_MALE_LEAD });
      const support: BookCharacterProfile = appContainer().bookKnowledge
        .createProfile(bookUrl, { name: SUPPORT_NAME, role: BK_ROLE_FEMALE_SUPPORTING });
      leadId = lead.id;
      supportId = support.id;
      await appContainer().bookKnowledge.upsertCharacterProfile(ctx, lead);
      await appContainer().bookKnowledge.upsertCharacterProfile(ctx, support);

      const instance = new BookVoiceCastingViewModel();
      model = instance;
      instance.bindStateSink((next: BookVoiceCastingUiState): void => {
        state = next;
      });
      instance.bindEffectSink((effect: BookVoiceCastingEffect): void => {
        effects.push(effect.message);
      });
      instance.initialize(ctx, bookUrl);
    });

    it('档案被导成角色行，旁白在首位，男主档位排在女配前', 0, async () => {
      expect(bookUrl.length > 0).assertTrue();
      const loaded = await waitFor((): boolean => {
        return state.isLoading === false && itemOf(state, leadId) !== undefined &&
          itemOf(state, supportId) !== undefined;
      });
      expect(loaded).assertTrue();
      expect(effects.length).assertEqual(0);

      // 旁白是合成出来的那条，不是库里读出来的：subjectId 固定 narrator。
      const narrator = itemOf(state, 'narrator');
      expect(narrator !== undefined).assertTrue();
      expect((narrator as VoiceCastingItemUi).kind).assertEqual(CastingSubjectKind.NARRATOR);
      expect(indexOfSubject(state, 'narrator')).assertEqual(0);

      // 档案 id 与角色行 id 必须同一条：按 name 匹配会让同名不同池串行。
      const lead = itemOf(state, leadId) as VoiceCastingItemUi;
      const support = itemOf(state, supportId) as VoiceCastingItemUi;
      expect(lead.name).assertEqual(LEAD_NAME);
      expect(lead.kind).assertEqual(CastingSubjectKind.CHARACTER);
      expect(lead.role).assertEqual(BK_ROLE_MALE_LEAD);
      expect(lead.description).assertEqual(castRoleLabelOf(BK_ROLE_MALE_LEAD));
      expect(lead.description).assertEqual('男主');
      expect(support.description).assertEqual('女配');

      // 档位排序：两人都没排过 sortOrder，男主（Lead）要排在女配（Supporting）之前。
      expect(castRoleTierOf(BK_ROLE_MALE_LEAD)).assertEqual(ROLE_TIER_LEAD);
      expect(castRoleTierOf(BK_ROLE_FEMALE_SUPPORTING)).assertEqual(ROLE_TIER_SUPPORTING);
      expect(indexOfSubject(state, leadId) < indexOfSubject(state, supportId)).assertTrue();
    });

    it('音色列表带上引擎名与可选择性', 0, async () => {
      expect(state.voices.length > 0).assertTrue();
      let hit: boolean = false;
      for (let index = 0; index < state.voices.length; index++) {
        const option = state.voices[index];
        if (option !== undefined && option.id === VOICE_ID) {
          hit = true;
          expect(option.name).assertEqual(VOICE_NAME);
          expect(option.selectable).assertTrue();
        }
      }
      expect(hit).assertTrue();
    });

    it('旁白绑定写入后重读仍在，空串清掉绑定', 0, async () => {
      const instance = model as BookVoiceCastingViewModel;
      instance.onIntent(bookVoiceCastingIntentSetNarratorVoice(VOICE_ID));
      const bound = await waitFor((): boolean => {
        const narrator = itemOf(state, 'narrator');
        return narrator !== undefined && narrator.hasBinding && narrator.voiceId === VOICE_ID;
      });
      expect(bound).assertTrue();

      // 直接读库确认：绑定主体是 narrator/narrator，不是 character。
      const binding = await appContainer().bookVoiceBinding
        .getBinding(context as Context, bookUrl, 'narrator', 'narrator');
      expect(binding !== undefined).assertTrue();
      expect((binding as object) !== undefined).assertTrue();
      const narratorItem = itemOf(state, 'narrator') as VoiceCastingItemUi;
      expect(narratorItem.voiceName).assertEqual(VOICE_NAME);
      expect(narratorItem.voiceAvailable).assertTrue();

      // 空串 = 跟随朗读引擎自己的默认发音人，绑定行必须被删掉而不是留一条空 voiceId。
      instance.onIntent(bookVoiceCastingIntentSetNarratorVoice(''));
      const cleared = await waitFor((): boolean => {
        const narrator = itemOf(state, 'narrator');
        return narrator !== undefined && !narrator.hasBinding;
      });
      expect(cleared).assertTrue();
      const gone = await appContainer().bookVoiceBinding
        .getBinding(context as Context, bookUrl, 'narrator', 'narrator');
      expect(gone === undefined).assertTrue();
    });

    it('拖拽顺序写进 sortOrder，重进后按新顺序排列', 0, async () => {
      const instance = model as BookVoiceCastingViewModel;
      // 反着存：女配第一、男主第二。
      instance.onIntent(bookVoiceCastingIntentSaveCharacterOrder([supportId, leadId]));
      // 上游 `saveCharacterOrder` 只写库、不重发状态，等写盘完成再读。
      await sleep(1200);
      const supportRow: CastCharacter | undefined =
        await appContainer().castCharacter.getById(context as Context, supportId);
      const leadRow: CastCharacter | undefined =
        await appContainer().castCharacter.getById(context as Context, leadId);
      expect(supportRow !== undefined).assertTrue();
      expect(leadRow !== undefined).assertTrue();
      expect((supportRow as CastCharacter).sortOrder).assertEqual(1);
      expect((leadRow as CastCharacter).sortOrder).assertEqual(2);

      // 重进（新容器）必须读到同一顺序，否则「拖完刷新就回去了」。
      const reopened = new BookVoiceCastingViewModel();
      let fresh: BookVoiceCastingUiState = emptyBookVoiceCastingUiState();
      reopened.bindStateSink((next: BookVoiceCastingUiState): void => {
        fresh = next;
      });
      reopened.bindEffectSink((effect: BookVoiceCastingEffect): void => {
      });
      reopened.initialize(context as Context, bookUrl);
      const ordered = await waitFor((): boolean => {
        return fresh.isLoading === false && itemOf(fresh, leadId) !== undefined &&
          itemOf(fresh, supportId) !== undefined;
      });
      expect(ordered).assertTrue();
      expect(indexOfSubject(fresh, supportId) < indexOfSubject(fresh, leadId)).assertTrue();
      reopened.dispose();
    });

    it('头像写到档案，空串清成 undefined', 0, async () => {
      const instance = model as BookVoiceCastingViewModel;
      instance.onIntent(bookVoiceCastingIntentSetAvatar(leadId, AVATAR_URI));
      const savedAvatar = await waitFor((): boolean => {
        const lead = itemOf(state, leadId);
        return lead !== undefined && lead.avatarUri === AVATAR_URI;
      });
      expect(savedAvatar).assertTrue();
      const profile: BookCharacterProfile | undefined = await appContainer().bookKnowledge
        .getCharacterProfile(context as Context, bookUrl, leadId);
      expect(profile !== undefined).assertTrue();
      expect((profile as BookCharacterProfile).avatarUri).assertEqual(AVATAR_URI);
      // 档案的 role 不能被 setAvatar 顺手改掉（copy 时逐字段复制的原因）。
      expect((profile as BookCharacterProfile).role).assertEqual(BK_ROLE_MALE_LEAD);

      instance.onIntent(bookVoiceCastingIntentSetAvatar(leadId, ''));
      const clearedAvatar = await waitFor((): boolean => {
        const lead = itemOf(state, leadId);
        return lead !== undefined && lead.avatarUri === undefined;
      });
      expect(clearedAvatar).assertTrue();
      const after: BookCharacterProfile | undefined = await appContainer().bookKnowledge
        .getCharacterProfile(context as Context, bookUrl, leadId);
      expect((after as BookCharacterProfile).avatarUri === undefined).assertTrue();
    });

    it('刷新意图重跑 load，状态不残留旧值', 0, async () => {
      const instance = model as BookVoiceCastingViewModel;
      instance.onIntent(bookVoiceCastingIntentRefresh());
      const reloaded = await waitFor((): boolean => {
        return state.isLoading === false && itemOf(state, leadId) !== undefined;
      });
      expect(reloaded).assertTrue();
      expect(effects.length).assertEqual(0);
    });

    it('收尾清理测试数据', 0, async () => {
      if (model !== undefined) {
        (model as BookVoiceCastingViewModel).dispose();
      }
      await cleanup(context as Context, bookUrl);
      const profiles = await appContainer().bookKnowledge
        .getCharacterProfiles(context as Context, bookUrl, 500);
      let left: number = 0;
      for (let index = 0; index < profiles.length; index++) {
        const profile = profiles[index];
        if (profile !== undefined && profile.name.startsWith(PREFIX)) {
          left++;
        }
      }
      expect(left).assertEqual(0);
      const rows = await appContainer().castCharacter.getByBook(context as Context, bookUrl);
      let leftRows: number = 0;
      for (let index = 0; index < rows.length; index++) {
        const row = rows[index];
        if (row !== undefined && row.name.startsWith(PREFIX)) {
          leftRows++;
        }
      }
      expect(leftRows).assertEqual(0);
    });
  });
}
