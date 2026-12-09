import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { HttpTts } from '../../../main/ets/model/HttpTts';
import { CloudTtsEngine } from '../../../main/ets/model/CloudTtsModels';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP } from '../../../main/ets/model/ReadAloudVoice';
import { BookVoiceBinding } from '../../../main/ets/data/repository/CastRepository';
import { BINDING_SUBJECT_CHARACTER } from '../../../main/ets/data/repository/CastRepository';
import { RdbQuery } from '../../../main/ets/data/repository/RdbQuery';
import { buildCueQueue, CueEngineCatalog, indexHttpSources, indexCloudEngines,
  defaultRouteOf, routeCueVoice, CUE_SUPPORTED_ALL_ENGINES } from '../../../main/ets/readaloud/ReadAloudCueRouter';
import { ReadAloudPlaybackQueue } from '../../../main/ets/model/readaloud/ReadAloudPlaybackQueue';
import { SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';

/**
 * cue 级引擎路由的仓储级集成校验。
 *
 * 纯函数用例（`SpeechPlanBuilder.test` / `ReadAloudCueRouter.test`）只能证明算法对，
 * 证明不了「库里真有一条绑定后，装配出来的 cue 会带着那条绑定音色」。这里按真实链路走：
 * 写 `read_aloud_voices` + `book_voice_bindings` → `buildCueQueue` → 逐句路由 → 断言
 * 该句命中的是绑定音色的引擎（HTTP 源），而不是默认路由的系统引擎。
 *
 * 数据用固定的测试 bookUrl/音色 id，用例前后各清一次，不留残留。
 */
const TEST_BOOK: string = 'cue-route-test://book';
const TEST_SOURCE_ID: string = '9901';
const TEST_VOICE_ID: string = 'cue-route-test-voice';

async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

function testSource(): HttpTts {
  return {
    id: Number(TEST_SOURCE_ID),
    name: 'cue 路由测试源',
    url: 'http://127.0.0.1:18080/ok',
    contentType: 'audio/',
    synthesisThreadCount: 1,
    lastUpdateTime: 0,
    textParam: 'text',
    speedParam: 'speed',
    toneParam: 'tone'
  };
}

function testVoice(): ReadAloudVoice {
  return {
    id: TEST_VOICE_ID,
    engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
    engineId: TEST_SOURCE_ID,
    speakerId: 'sp-test',
    displayName: 'cue 路由测试音色',
    traitsJson: '[]',
    emotionCatalogJson: '[]',
    managedBy: 'user',
    enabled: true,
    available: true,
    excluded: false,
    revision: 1,
    createdAt: 0,
    updatedAt: 0
  };
}

function testBinding(): BookVoiceBinding {
  return {
    bookUrl: TEST_BOOK,
    subjectType: BINDING_SUBJECT_CHARACTER,
    subjectId: 'role-test',
    voiceId: TEST_VOICE_ID,
    locked: true,
    source: 'user',
    confidence: 1,
    createdAt: 0,
    updatedAt: 0
  };
}

function unitsOf(): SpeechUnit[] {
  // 第 0 句带 characterId，装配时会去查角色绑定；第 1 句是旁白，应该走默认路由。
  return [
    { start: 0, end: 9, text: '第一句台词', characterId: 'role-test' },
    { start: 10, end: 19, text: '第二句旁白' }
  ];
}

async function cleanup(context: common.UIAbilityContext): Promise<void> {
  const store: relationalStore.RdbStore = await RdbQuery.store(context);
  await store.executeSql('DELETE FROM book_voice_bindings WHERE bookUrl = ?', [TEST_BOOK]);
  await store.executeSql('DELETE FROM read_aloud_voices WHERE id = ?', [TEST_VOICE_ID]);
}

async function seed(context: common.UIAbilityContext): Promise<void> {
  await cleanup(context);
  const store: relationalStore.RdbStore = await RdbQuery.store(context);
  await store.executeSql(
    'INSERT OR REPLACE INTO read_aloud_voices (id, engineType, engineId, speakerId, displayName, ' +
    'traitsJson, emotionCatalogJson, managedBy, enabled, available, excluded, revision, ' +
    'createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [TEST_VOICE_ID, READ_ALOUD_VOICE_ENGINE_HTTP, TEST_SOURCE_ID, 'sp-test',
      'cue 路由测试音色', '[]', '[]', 'user', 1, 1, 0, 1, 0, 0]);
  const binding = testBinding();
  await store.executeSql(
    'INSERT OR REPLACE INTO book_voice_bindings (bookUrl, subjectType, subjectId, voiceId, ' +
    'locked, source, confidence, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [binding.bookUrl, binding.subjectType, binding.subjectId, binding.voiceId,
      binding.locked ? 1 : 0, binding.source, binding.confidence, 0, 0]);
}

function catalogOf(): CueEngineCatalog {
  const engines: CloudTtsEngine[] = [];
  return {
    httpSources: indexHttpSources([testSource()]),
    cloudEngines: indexCloudEngines(engines),
    supportedEngineTypes: CUE_SUPPORTED_ALL_ENGINES,
    // 默认路由故意给系统 TTS：只有绑定真被读到，第 0 句才可能落到 HTTP。
    defaultRoute: defaultRouteOf('system', '', '')
  };
}

export default function readAloudCueRoutingTest(): void {
  describe('cue 级引擎路由（仓储链路）', (): void => {
    it('bound_voice_routes_to_its_engine', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context);
        const queue: ReadAloudPlaybackQueue =
          await buildCueQueue(context, TEST_BOOK, unitsOf(), '', true);
        expect(queue.cues.length).assertEqual(2);
        const cat: CueEngineCatalog = catalogOf();
        const first = routeCueVoice(queue, 0, cat);
        // 第 0 句有角色绑定 → 命中绑定音色的 HTTP 引擎。
        expect(first.id).assertEqual(TEST_VOICE_ID);
        expect(first.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_HTTP);
      } finally {
        await cleanup(context);
      }
    });

    it('narrator_unit_keeps_default_engine', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context);
        const queue: ReadAloudPlaybackQueue =
          await buildCueQueue(context, TEST_BOOK, unitsOf(), '', true);
        const cat: CueEngineCatalog = catalogOf();
        const second = routeCueVoice(queue, 1, cat);
        // 第 1 句没有角色绑定、也没有 preferredDefaultVoiceId → 落到默认路由的系统引擎。
        expect(second.engineType).assertEqual('system');
      } finally {
        await cleanup(context);
      }
    });

    it('binding_cleared_falls_back', 0, async (): Promise<void> => {
      const context = await resolveContext();
      try {
        await seed(context);
        await cleanup(context);
        const queue: ReadAloudPlaybackQueue =
          await buildCueQueue(context, TEST_BOOK, unitsOf(), '', true);
        const cat: CueEngineCatalog = catalogOf();
        const first = routeCueVoice(queue, 0, cat);
        // 绑定删掉后同一句应回落默认引擎，证明上一条用例的命中确实来自绑定而非偶然。
        expect(first.engineType).assertEqual('system');
      } finally {
        await cleanup(context);
      }
    });
  });
}
