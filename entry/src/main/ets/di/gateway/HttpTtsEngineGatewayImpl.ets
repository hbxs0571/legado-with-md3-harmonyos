/**
 * `HttpTtsEngineGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/HttpTtsEngineRepository.kt`。
 *
 * 上游把 `httpTTS` 表的每一行映射成一个 `TtsEngineDescriptor`：
 * ```
 * id = "http:${source.id}", kind = Http, sourceId = source.id.toString(),
 * displayName = source.name, providerName = "HTTP TTS",
 * supportsVoiceDiscovery = false, loginUrl = source.loginUrl.orEmpty()
 * ```
 *
 * 本地 `HttpTtsRepository` 的读取是「`load(context)` 读全表进缓存、`getAll()` 同步取缓存」，
 * 所以这里先 `load` 再 `getAll`，保证拿到的是库里的当前值而不是上一次的缓存。
 * `supportsVoiceDiscovery = false` 是上游写死的：HTTP 源的音色目录靠导入的
 * `HttpTtsCatalogDraft`，不做在线发现。
 */
import { HttpTts } from '../../model/HttpTts';
import { TtsEngineDescriptor, TTS_ENGINE_KIND_HTTP } from '../../model/readaloud/TtsCatalogModels';
import { HttpTtsEngineGateway } from '../../domain/gateway/HttpTtsEngineGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 上游 `providerName = "HTTP TTS"`。 */
const HTTP_TTS_PROVIDER_NAME = 'HTTP TTS';

export class HttpTtsEngineGatewayImpl implements HttpTtsEngineGateway {
  async observeAll(): Promise<TtsEngineDescriptor[]> {
    await appContainer().httpTts.load(appContext());
    const sources: HttpTts[] = appContainer().httpTts.getAll();
    const descriptors: TtsEngineDescriptor[] = [];
    for (const source of sources) {
      descriptors.push({
        id: `http:${source.id}`,
        kind: TTS_ENGINE_KIND_HTTP,
        sourceId: source.id.toString(),
        displayName: source.name,
        providerName: HTTP_TTS_PROVIDER_NAME,
        supportsVoiceDiscovery: false,
        loginUrl: source.loginUrl ?? ''
      });
    }
    return descriptors;
  }
}
