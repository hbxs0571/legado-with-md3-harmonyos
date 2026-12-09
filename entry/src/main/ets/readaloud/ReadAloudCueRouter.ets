/**
 * 朗读 cue 级引擎路由：每一句可以走不同的引擎（HTTP 源 / 系统 TTS / 云引擎）。
 *
 * 上游有两层，这里逐条对应：
 * - 装配层 `app/src/main/java/io/legado/app/domain/usecase/BuildSpeechPlanUseCase.kt`
 *   → 本地 `readaloud/SpeechPlanBuilder.ets`（纯函数，已逐条照抄回落链）；
 * - 路由层 `app/src/main/java/io/legado/app/service/HttpReadAloudService.kt:1700-1756` 的
 *   `voiceForCue` / `httpVoiceForCue` → 本文件。
 *
 * 上游 `voiceForCue` 的三个参数在本地这样落地：
 * - `supportedEngineTypes`：文件路径传三引擎全集，流式路径只传 `['http']`（上游同理，
 *   因为流式播放由 HTTP 源直接吐音频流，系统 / 云引擎根本没有流式通道）；
 * - `isExecutable`：本地引擎目录就是两张 Map（HTTP 源表 + 云引擎表），查得到即可执行；
 *   上游是 `appDb.httpTTSDao.get(...) != null`，语义一致；
 * - `defaultRoute`：上游取 `ReadAloud.coordinatorDefaultEngineType/Id/SpeakerId`，
 *   本地取「朗读引擎与音色」页的选中态（`ReadAloudEngineSelectionRepository`）。
 *
 * 与上游的两处已知差异（不是漏搬）：
 * 1. 上游 `characterPerformances` 来自 `book_cast_memory` 表，本地没有这张表，
 *    也没有 `role` / `voiceGender` 的落点（本地 `CastCharacter` 只有 id/name/poolLabel/voiceId/voiceEffect），
 *    所以 `buildCueQueue` 传空的 Map —— 带来的效果是 `roleSubject` 与 `resolvedGender` 恒为 null，
 *    回落链少走「角色定位绑定」与「性别兜底」两级，其余三级（角色专属 → unknown → 旁白 → 默认）照常生效。
 * 2. 上游 cue 缺失时造 `runtime-http:${default.id}` 兜底音色；本地同样造，见 `runtimeVoice`。
 */
import { BookVoiceBinding, BookVoiceBindingRepository } from '../data/repository/CastRepository';
import { CloudTtsEngine } from '../model/CloudTtsModels';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../model/ReadAloudVoice';
import { CharacterPerformanceProfile } from '../model/readaloud/ReadAloudSpeechModels';
import { ReadAloudPlaybackCue, ReadAloudPlaybackQueue } from '../model/readaloud/ReadAloudPlaybackQueue';
import { routeSpeechVoice, SpeechEngineRoute, speechEngineRoute } from '../model/readaloud/SpeechVoiceRouter';
import { ReadAloudVoiceRepository } from '../data/repository/ReadAloudVoiceRepository';
import { buildSpeechPlanFromUnits } from '../domain/usecase/BuildSpeechPlanUseCase';
import { SpeechUnit } from './SpeechSegmenter';
import { appContainer } from '../di/AppContainer';

/** 文件路径（非流式）支持的引擎全集，顺序对齐上游 `voiceForCue` 的 `setOf(...)`。 */
export const CUE_SUPPORTED_ALL_ENGINES: string[] = [
  READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM,
  READ_ALOUD_VOICE_ENGINE_CLOUD
];

/** 流式路径只认 HTTP 引擎（上游 `httpVoiceForCue` 的 `setOf(ENGINE_HTTP)`）。 */
export const CUE_SUPPORTED_STREAM_ENGINES: string[] = [READ_ALOUD_VOICE_ENGINE_HTTP];

/**
 * 路由时可用的引擎目录。两张 Map 就是「引擎存在性」的判据，
 * 对齐上游 `isVoiceExecutable` 的 `appDb.httpTTSDao.get(...) != null`。
 */
export interface CueEngineCatalog {
  httpSources: Map<string, HttpTts>;
  cloudEngines: Map<string, CloudTtsEngine>;
  supportedEngineTypes: string[];
  defaultRoute: SpeechEngineRoute;
}

/** 把引擎列表摊成 id → 引擎的 Map。 */
export function indexHttpSources(sources: HttpTts[]): Map<string, HttpTts> {
  const map: Map<string, HttpTts> = new Map<string, HttpTts>();
  for (let index = 0; index < sources.length; index++) {
    const item = sources[index];
    map.set(String(item.id), item);
  }
  return map;
}

/** 把云引擎列表摊成 id → 引擎的 Map。 */
export function indexCloudEngines(engines: CloudTtsEngine[]): Map<string, CloudTtsEngine> {
  const map: Map<string, CloudTtsEngine> = new Map<string, CloudTtsEngine>();
  for (let index = 0; index < engines.length; index++) {
    const item = engines[index];
    map.set(item.id, item);
  }
  return map;
}

/**
 * 由「朗读引擎与音色」的选中态造默认路由，对齐上游
 * `SpeechEngineRoute(ReadAloud.coordinatorDefaultEngineType, coordinatorDefaultEngineId, coordinatorDefaultSpeakerId)`。
 * 选中态为空（等价上游空串 → 系统 TTS）时回落系统引擎。
 */
export function defaultRouteOf(engineType: string, engineId: string, speakerId: string): SpeechEngineRoute {
  if (engineType.length === 0) {
    return speechEngineRoute(READ_ALOUD_VOICE_ENGINE_SYSTEM, engineId);
  }
  // speakerId 必须带过来：上游 SpeechEngineRoute 三字段齐传，丢了会让兜底音色换人。
  const route = speechEngineRoute(engineType, engineId);
  return { engineType: route.engineType, engineId: route.engineId, speakerId: speakerId };
}

/**
 * 造兜底音色，对齐上游 `ReadAloudVoice(id = "runtime-http:${default.id}", ...)`。
 * 只在 cue 缺失时用，正常路径不会走到。
 */
function runtimeVoice(route: SpeechEngineRoute, displayName: string): ReadAloudVoice {
  return {
    id: `runtime-${route.engineType}:${route.engineId}`,
    engineType: route.engineType,
    engineId: route.engineId,
    speakerId: route.speakerId,
    displayName: displayName,
    traitsJson: '[]',
    emotionCatalogJson: '[]',
    managedBy: 'user',
    enabled: true,
    available: true,
    excluded: false,
    revision: 0,
    createdAt: 0,
    updatedAt: 0
  };
}

/**
 * 装配本章的 cue 队列。
 *
 * 上游 `HttpReadAloudService` 在起播前用 `BuildSpeechPlanUseCase` 产出 `SpeechPlanItem[]`
 * 再 `ReadAloudPlaybackQueue.from(...)`；本地两步合一。
 *
 * `preferredDefaultVoiceId` 只认「朗读引擎与音色」页选的那一个音色 id
 * （上游注释原话：「默认音色只认『朗读引擎与音色』里选的那一个，配音页的旁白绑定
 * 绝不能在这种时候顶替它」）。
 */
export async function buildCueQueue(
  context: Context,
  bookUrl: string,
  units: SpeechUnit[],
  preferredDefaultVoiceId: string,
  useMultiSpeaker: boolean
): Promise<ReadAloudPlaybackQueue> {
  if (units.length === 0) {
    return ReadAloudPlaybackQueue.empty();
  }
  let bindings: BookVoiceBinding[] = [];
  if (bookUrl.length > 0) {
    try {
      bindings = await appContainer().bookVoiceBinding.getBindings(context, bookUrl);
    } catch (error) {
      console.warn(`[CueRouter] 读取角色音色绑定失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }
  // 自己查库而不是读缓存：上游 `voiceGateway.getEnabledVoices()` 每次现取，
  // 缓存由谁在什么时机填是调用方的实现细节，靠它就是隐式依赖（真机上曾因缓存未填
  // 导致 cues 装配出来全是默认引擎）。
  const voices: ReadAloudVoice[] = await appContainer().readAloudVoice.load(context);
  // 本地没有 book_cast_memory 表，角色演出档案恒为空，见文件头「已知差异 1」。
  const performances: Map<string, CharacterPerformanceProfile> = new Map<string, CharacterPerformanceProfile>();
  const cues: ReadAloudPlaybackCue[] = buildSpeechPlanFromUnits(
    units, bindings, voices, preferredDefaultVoiceId, performances, useMultiSpeaker);
  console.info(`[CueRouter] cues=${cues.length} bindings=${bindings.length} voices=${voices.length} multi=${useMultiSpeaker}`);
  return ReadAloudPlaybackQueue.from(cues);
}

/**
 * 取第 index 句该用的音色，逐条对齐上游 `voiceForCue`。
 *
 * `index` 是「朗读单元数组下标」，与 `queue.cues` 一一对应（本地不插标题 cue）。
 * cue 缺失时走上游的 `runtime-http:${default.id}` 兜底。
 */
export function routeCueVoice(queue: ReadAloudPlaybackQueue, index: number,
  catalog: CueEngineCatalog): ReadAloudVoice {
  const cue: ReadAloudPlaybackCue | undefined = queue.cues[index];
  if (cue === undefined) {
    const fallbackSource = catalog.httpSources.get(catalog.defaultRoute.engineId);
    const name = fallbackSource === undefined ? '' : fallbackSource.name;
    return runtimeVoice(catalog.defaultRoute, name);
  }
  const routed = routeSpeechVoice(cue, catalog.supportedEngineTypes, catalog.defaultRoute,
    (voice: ReadAloudVoice): boolean => isExecutable(voice, catalog));
  const voice = routed.voice;
  if (voice === null) {
    return runtimeVoice(catalog.defaultRoute, '');
  }
  if (routed.usedFallback) {
    // 上游不打印，但回落是「配了音色却没生效」的唯一线索，留一条便于排查。
    console.info(`[CueRouter] idx=${index} 音色回落 → ${voice.engineType}/${voice.id}`);
  }
  return voice;
}

/**
 * 上游 `HttpReadAloudService.kt:1576-1586 hasFileSynthesisCue`：整章只要有一句路由到
 * 系统 TTS 或云引擎，就不能走流式播放——流式只认 HTTP 源的直连音频，另两类必须先合成成文件。
 */
export function hasFileSynthesisCue(queue: ReadAloudPlaybackQueue, catalog: CueEngineCatalog): boolean {
  for (let i = 0; i < queue.cues.length; i++) {
    const voice = routeCueVoice(queue, i, catalog);
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM || voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      return true;
    }
  }
  return false;
}

/** 上游 `isVoiceExecutable`：HTTP 源要在源表里，云引擎要在引擎表里，系统引擎恒可执行。 */
export function isExecutable(voice: ReadAloudVoice, catalog: CueEngineCatalog): boolean {
  if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
    return catalog.httpSources.has(voice.engineId);
  }
  if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
    return catalog.cloudEngines.has(voice.engineId);
  }
  return true;
}
