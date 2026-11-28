import { describe, expect, it } from '@ohos/hypium';
import { HttpTts } from '../../../main/ets/model/HttpTts';
import { CloudTtsEngine, CloudTtsProviderType } from '../../../main/ets/model/CloudTtsModels';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../../../main/ets/model/ReadAloudVoice';
import { speechEngineRoute, SpeechEngineRoute } from '../../../main/ets/model/readaloud/SpeechVoiceRouter';
import { ReadAloudPlaybackQueue, ReadAloudPlaybackCue, readAloudPlaybackCue } from '../../../main/ets/model/readaloud/ReadAloudPlaybackQueue';
import { CUE_SUPPORTED_ALL_ENGINES, CUE_SUPPORTED_STREAM_ENGINES, CueEngineCatalog,
  defaultRouteOf, hasFileSynthesisCue, indexCloudEngines, indexHttpSources, isExecutable,
  routeCueVoice } from '../../../main/ets/readaloud/ReadAloudCueRouter';

function voice(id: string, engineType: string, engineId: string, speakerId: string,
  enabled: boolean = true): ReadAloudVoice {
  return {
    id: id, engineType: engineType, engineId: engineId, speakerId: speakerId,
    displayName: id, traitsJson: '[]', emotionCatalogJson: '[]', managedBy: 'user',
    enabled: enabled, available: true, excluded: false,
    revision: 0, createdAt: 0, updatedAt: 0
  };
}

function httpSource(id: number): HttpTts {
  return {
    id: id, name: `src${id}`, url: `http://127.0.0.1/${id}`, contentType: 'audio/',
    concurrentRate: '', loginUrl: '', loginUi: '', header: '', jsLib: '',
    enabledCookieJar: true, loginCheckJs: '', speed: 1, synthesisThreadCount: 1,
    lastUpdateTime: 0, textParam: 'text', speedParam: 'speed', toneParam: 'tone'
  };
}

function cloudEngine(id: string): CloudTtsEngine {
  return {
    id: id, name: `云${id}`, provider: CloudTtsProviderType.OpenAiSpeech,
    baseUrl: 'https://example.invalid', apiKey: 'k', secretKey: '', region: '',
    appId: '', model: '', optionsJson: '{}', enabled: true, createdAt: 0, updatedAt: 0
  };
}

function catalog(engineType: string, engineId: string,
  engines: CloudTtsEngine[] = []): CueEngineCatalog {
  return {
    httpSources: indexHttpSources([httpSource(1), httpSource(2)]),
    cloudEngines: indexCloudEngines(engines),
    supportedEngineTypes: CUE_SUPPORTED_ALL_ENGINES,
    defaultRoute: defaultRouteOf(engineType, engineId, '')
  };
}

function queueOf(cues: ReadAloudVoice[]): ReadAloudPlaybackQueue {
  const list: ReadAloudPlaybackCue[] = [];
  for (let i = 0; i < cues.length; i++) {
    const cue = readAloudPlaybackCue(`第${i}句`, i * 10, i * 10 + 9, i, 'narrator');
    cue.voice = cues[i];
    list.push(cue);
  }
  return ReadAloudPlaybackQueue.from(list);
}

export default function readAloudCueRouterTest(): void {
  describe('ReadAloudCueRouter', (): void => {
    // 上游 `isVoiceExecutable`：HTTP 源要在源表里，云引擎要在引擎表里，系统恒可执行。
    it('executable_checks_engine_existence', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '1');
      expect(isExecutable(voice('a', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'), cat)).assertTrue();
      expect(isExecutable(voice('b', READ_ALOUD_VOICE_ENGINE_HTTP, '9', 'a'), cat)).assertFalse();
      expect(isExecutable(voice('c', READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1', 'a'), cat)).assertFalse();
      expect(isExecutable(voice('d', READ_ALOUD_VOICE_ENGINE_SYSTEM, '', '1'), cat)).assertTrue();
    });

    // 主选音色的引擎已删 → 回落到 fallback 里第一个可执行的。
    it('route_falls_back_when_engine_missing', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '1');
      const primary: ReadAloudVoice = voice('primary', READ_ALOUD_VOICE_ENGINE_HTTP, '9', 'x');
      const backup: ReadAloudVoice = voice('backup', READ_ALOUD_VOICE_ENGINE_HTTP, '2', 'y');
      const q: ReadAloudPlaybackQueue = queueOf([primary]);
      q.cues[0].fallbackVoices = [backup];
      const routed = routeCueVoice(q, 0, cat);
      expect(routed.id).assertEqual('backup');
    });

    // 全部不可执行 → 造 runtime- 兜底音色，engineType 取默认路由。
    it('route_defaults_when_nothing_executable', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '1');
      const primary: ReadAloudVoice = voice('primary', READ_ALOUD_VOICE_ENGINE_HTTP, '9', 'x');
      const q: ReadAloudPlaybackQueue = queueOf([primary]);
      const routed = routeCueVoice(q, 0, cat);
      expect(routed.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_HTTP);
      expect(routed.engineId).assertEqual('1');
      expect(routed.id.indexOf('runtime-')).assertEqual(0);
    });

    // 流式只认 HTTP：系统音色在流式候选集里被过滤掉。
    it('stream_supported_set_is_http_only', 0, (): void => {
      expect(CUE_SUPPORTED_STREAM_ENGINES.length).assertEqual(1);
      expect(CUE_SUPPORTED_STREAM_ENGINES[0]).assertEqual(READ_ALOUD_VOICE_ENGINE_HTTP);
      const cat: CueEngineCatalog = {
        httpSources: indexHttpSources([httpSource(1)]),
        cloudEngines: indexCloudEngines([]),
        supportedEngineTypes: CUE_SUPPORTED_STREAM_ENGINES,
        defaultRoute: defaultRouteOf(READ_ALOUD_VOICE_ENGINE_HTTP, '1', '')
      };
      const sys: ReadAloudVoice = voice('sys', READ_ALOUD_VOICE_ENGINE_SYSTEM, '', '1');
      const http: ReadAloudVoice = voice('http', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a');
      const q: ReadAloudPlaybackQueue = queueOf([sys]);
      q.cues[0].fallbackVoices = [http];
      expect(routeCueVoice(q, 0, cat).id).assertEqual('http');
    });

    // 上游 `hasFileSynthesisCue`：任一句落到系统/云引擎，整章就不能流式。
    it('has_file_synthesis_cue_detects_system', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '1');
      const allHttp: ReadAloudPlaybackQueue = queueOf([
        voice('a', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('b', READ_ALOUD_VOICE_ENGINE_HTTP, '2', 'b')
      ]);
      expect(hasFileSynthesisCue(allHttp, cat)).assertFalse();
      const mixed: ReadAloudPlaybackQueue = queueOf([
        voice('a', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a'),
        voice('b', READ_ALOUD_VOICE_ENGINE_SYSTEM, '', '1')
      ]);
      expect(hasFileSynthesisCue(mixed, cat)).assertTrue();
    });

    it('has_file_synthesis_cue_detects_cloud', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '1', [cloudEngine('c1')]);
      const mixed: ReadAloudPlaybackQueue = queueOf([
        voice('a', READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1', 's1')
      ]);
      expect(hasFileSynthesisCue(mixed, cat)).assertTrue();
    });

    // 默认路由：空 engineType 视作系统 TTS（本地两种写法并存）。
    it('default_route_empty_type_is_system', 0, (): void => {
      const route: SpeechEngineRoute = defaultRouteOf('', '1', '');
      expect(route.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_SYSTEM);
    });

    it('default_route_keeps_explicit_type', 0, (): void => {
      const route: SpeechEngineRoute = defaultRouteOf(READ_ALOUD_VOICE_ENGINE_HTTP, '2', 'sp');
      expect(route.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_HTTP);
      expect(route.engineId).assertEqual('2');
      expect(route.speakerId).assertEqual('sp');
    });

    // 队列越界：造兜底音色而不是抛错（上游 getOrNull + 兜底同义）。
    it('route_out_of_range_uses_default', 0, (): void => {
      const cat: CueEngineCatalog = catalog(READ_ALOUD_VOICE_ENGINE_HTTP, '2');
      const q: ReadAloudPlaybackQueue = queueOf([voice('a', READ_ALOUD_VOICE_ENGINE_HTTP, '1', 'a')]);
      const routed = routeCueVoice(q, 5, cat);
      expect(routed.engineId).assertEqual('2');
      expect(routed.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_HTTP);
    });

    it('speech_engine_route_helper', 0, (): void => {
      const route: SpeechEngineRoute = speechEngineRoute(READ_ALOUD_VOICE_ENGINE_CLOUD, 'c1');
      expect(route.speakerId).assertEqual('');
      expect(route.engineType).assertEqual(READ_ALOUD_VOICE_ENGINE_CLOUD);
    });
  });
}
