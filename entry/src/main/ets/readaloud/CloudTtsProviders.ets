/**
 * 云 TTS 七家 provider 的 ArkTS 复刻，逐条对齐上游
 * app/src/main/java/io/legado/app/help/readaloud/playback/ 下的
 * CloudTtsProvider.kt（通用层）+ 七个 *CloudTtsProvider.kt。
 *
 * 与上游的差异只有两处，都是平台能力导致、行为等价：
 * 1. OkHttp 的流式响应（`response.body.source()` 逐行读 SSE）在 rcp 里没有对等能力，
 *    rcp 一次返回完整 body。SSE 是「逐行 `data:` 累积音频分片」，全部读完再按行切分
 *    与边读边切的结果逐字节相同，因此本地整包读入后按行解析。
 * 2. `java.net.URI.rawPath/rawQuery` 在 ArkTS 无对等类，改为对 URL 字符串做等价的
 *    结构切分（scheme / authority / path / query），切分结果与 URI 的 raw 形态一致。
 */
import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import {
  CloudTtsAudio,
  CloudTtsEngine,
  CloudTtsProviderType,
  CloudTtsSynthesisRequest,
  CloudTtsVoiceDescriptor,
  cloudTtsVoiceDescriptor
} from '../model/CloudTtsModels';
import { HttpClient } from '../net/HttpClient';

/** 上游 `cloudTtsHttpClient` 的 `readTimeout(120, TimeUnit.SECONDS)`。 */
const CLOUD_TTS_CONNECT_TIMEOUT_MS: number = 15000;
const CLOUD_TTS_TRANSFER_TIMEOUT_MS: number = 120000;

/** 上游 `WAV_HEADER_SIZE = 44`。 */
const WAV_HEADER_SIZE: number = 44;

/** 上游 `Response.requireCloudTtsSuccessful` 的 `take(2_000)`。 */
const ERROR_DETAIL_LIMIT: number = 2000;

/** 上游 Gemini 与 Mimo / 阿里云的 PCM 采样率常量。 */
const PCM_SAMPLE_RATE: number = 24000;

/**
 * 上游 `cloudTtsHttpClient`：全局共享一个客户端。
 * 走 `net/HttpClient` 的派生会话（批10 Q-1）：连接池与拦截器链继承全局，
 * 只把超时改成云 TTS 的「连接 15 s / 传输 120 s」。
 */
let sharedSession: rcp.Session | undefined = undefined;

function cloudTtsSession(): rcp.Session {
  if (sharedSession === undefined) {
    sharedSession = HttpClient.createSession({
      timeout: { connectMs: CLOUD_TTS_CONNECT_TIMEOUT_MS, transferMs: CLOUD_TTS_TRANSFER_TIMEOUT_MS },
      name: 'cloudTts'
    });
  }
  return sharedSession;
}

/** 关闭共享会话（页面销毁或需要强制重连时调用）。 */
export function closeCloudTtsSession(): void {
  if (sharedSession !== undefined) {
    HttpClient.close(sharedSession);
    sharedSession = undefined;
  }
}

/** 一次 HTTP 调用的结果：状态码 + 文本形态 + 二进制形态。 */
export interface CloudTtsHttpResult {
  statusCode: number;
  text: string;
  bytes: Uint8Array;
}

/**
 * 发一次请求并同时保留文本与二进制形态。
 * 上游按需取 `.body.string()` 或 `.body.bytes()`；rcp 的 body 只能读一次，
 * 这里统一取 ArrayBuffer 再按需派生文本，两种消费方式都可用。
 */
async function cloudTtsRequest(method: string, requestUrl: string, headers: rcp.RequestHeaders,
  content?: rcp.RequestContent): Promise<CloudTtsHttpResult> {
  const response = await HttpClient.fetchRawWithHeaders(cloudTtsSession(), requestUrl, method,
    headers, content,
    { connectMs: CLOUD_TTS_CONNECT_TIMEOUT_MS, transferMs: CLOUD_TTS_TRANSFER_TIMEOUT_MS });
  let bytes: Uint8Array = new Uint8Array(0);
  if (response.body !== undefined) {
    bytes = new Uint8Array(response.body);
  }
  let text: string = '';
  if (bytes.length > 0) {
    // 上游 body.string() 按响应头字符集解码；云 TTS 各家的 JSON/SSE 全是 UTF-8。
    text = util.TextDecoder.create('utf-8').decodeToString(bytes);
  }
  return { statusCode: response.statusCode, text: text, bytes: bytes };
}

/**
 * 上游 `Response.requireCloudTtsSuccessful(providerName)`：
 * 非 2xx 时抛 `"$providerName 请求失败：HTTP $code：$detail"`，detail 去掉首尾空白后截 2000 字符，
 * 空 detail 时省略后缀。
 */
function requireCloudTtsSuccessful(result: CloudTtsHttpResult, providerName: string): CloudTtsHttpResult {
  if (result.statusCode >= 200 && result.statusCode < 300) {
    return result;
  }
  const trimmed: string = result.text.trim();
  const detail: string = trimmed.length > ERROR_DETAIL_LIMIT ? trimmed.substring(0, ERROR_DETAIL_LIMIT) : trimmed;
  const suffix: string = detail.length > 0 ? `：${detail}` : '';
  throw new Error(`${providerName} 请求失败：HTTP ${result.statusCode}${suffix}`);
}

/** 上游 `String.escapeXml()`：只转 `& < > " '` 五个字符。 */
export function escapeXml(value: string): string {
  let output: string = '';
  for (let index = 0; index < value.length; index++) {
    const char: string = value.charAt(index);
    if (char === '&') {
      output += '&amp;';
    } else if (char === '<') {
      output += '&lt;';
    } else if (char === '>') {
      output += '&gt;';
    } else if (char === '"') {
      output += '&quot;';
    } else if (char === '\'') {
      output += '&apos;';
    } else {
      output += char;
    }
  }
  return output;
}

/** 小端写入一个 16 位无符号整数。 */
function writeUint16LE(target: Uint8Array, offset: number, value: number): void {
  target[offset] = value & 0xFF;
  target[offset + 1] = (value >>> 8) & 0xFF;
}

/** 小端写入一个 32 位无符号整数。 */
function writeUint32LE(target: Uint8Array, offset: number, value: number): void {
  target[offset] = value & 0xFF;
  target[offset + 1] = (value >>> 8) & 0xFF;
  target[offset + 2] = (value >>> 16) & 0xFF;
  target[offset + 3] = (value >>> 24) & 0xFF;
}

/**
 * 上游 `pcm16MonoToWav(pcm, sampleRate)`：给裸 PCM 补 44 字节 RIFF/WAVE 头。
 * 逐字段：`RIFF` + (36 + pcm.size) + `WAVE` + `fmt ` + 16 + 1( PCM ) + 1( 单声道 )
 * + sampleRate + sampleRate*2( 字节率 ) + 2( 块对齐 ) + 16( 位深 ) + `data` + pcm.size + pcm。
 */
export function pcm16MonoToWav(pcm: Uint8Array, sampleRate: number): Uint8Array {
  const output = new Uint8Array(WAV_HEADER_SIZE + pcm.length);
  output[0] = 0x52;
  output[1] = 0x49;
  output[2] = 0x46;
  output[3] = 0x46;
  writeUint32LE(output, 4, 36 + pcm.length);
  output[8] = 0x57;
  output[9] = 0x41;
  output[10] = 0x56;
  output[11] = 0x45;
  output[12] = 0x66;
  output[13] = 0x6D;
  output[14] = 0x74;
  output[15] = 0x20;
  writeUint32LE(output, 16, 16);
  writeUint16LE(output, 20, 1);
  writeUint16LE(output, 22, 1);
  writeUint32LE(output, 24, sampleRate);
  writeUint32LE(output, 28, sampleRate * 2);
  writeUint16LE(output, 32, 2);
  writeUint16LE(output, 34, 16);
  output[36] = 0x64;
  output[37] = 0x61;
  output[38] = 0x74;
  output[39] = 0x61;
  writeUint32LE(output, 40, pcm.length);
  output.set(pcm, WAV_HEADER_SIZE);
  return output;
}

/** 字节数组转小写十六进制串（上游 `ByteArray.toHex()`）。 */
function bytesToHex(bytes: Uint8Array): string {
  let hex: string = '';
  for (let index = 0; index < bytes.length; index++) {
    hex += (bytes[index] as number).toString(16).padStart(2, '0');
  }
  return hex;
}

/** 上游 `ByteArray.sha256Hex()`。 */
function sha256Hex(bytes: Uint8Array): string {
  const md = cryptoFramework.createMd('SHA256');
  md.updateSync({ data: bytes });
  return bytesToHex(md.digestSync().data);
}

/**
 * 上游 `hmac(key, value)`：`Mac.getInstance("HmacSHA256")`。
 * SDK 的 Mac.initSync 只收 SymKey，故先把字节转成 HMAC 对称密钥。
 */
function hmacSha256(key: Uint8Array, value: string): Uint8Array {
  const generator = cryptoFramework.createSymKeyGenerator('HMAC');
  const symKey = generator.convertKeySync({ data: key });
  const mac = cryptoFramework.createMac('SHA256');
  mac.initSync(symKey);
  mac.updateSync({ data: new util.TextEncoder().encodeInto(value) });
  return mac.doFinalSync().data;
}

/**
 * 上游 `URLEncoder.encode(value, "UTF-8")`。
 * Java 的 URLEncoder 只放过 `A-Za-z0-9.-*_`，空格写成 `+`，其余按 UTF-8 逐字节 `%XX`。
 * `encodeURIComponent` 放过 `!~*'()` 且把空格写成 `%20`，与上游不逐字节一致，
 * 因此这里手写同一套规则（AWS 的 NextToken 里可能出现这些字符）。
 */
function javaUrlEncode(value: string): string {
  const bytes: Uint8Array = new util.TextEncoder().encodeInto(value);
  let output: string = '';
  for (let index = 0; index < bytes.length; index++) {
    const byte: number = bytes[index] as number;
    const isDigit: boolean = byte >= 0x30 && byte <= 0x39;
    const isUpper: boolean = byte >= 0x41 && byte <= 0x5A;
    const isLower: boolean = byte >= 0x61 && byte <= 0x7A;
    if (isDigit || isUpper || isLower) {
      output += String.fromCharCode(byte);
    } else if (byte === 0x2E || byte === 0x2D || byte === 0x2A || byte === 0x5F) {
      // . - * _
      output += String.fromCharCode(byte);
    } else if (byte === 0x20) {
      output += '+';
    } else {
      output += `%${byte.toString(16).toUpperCase().padStart(2, '0')}`;
    }
  }
  return output;
}

/** URL 结构切分结果，对应上游 `java.net.URI` 的 rawPath / rawQuery / host。 */
interface ParsedHttpUrl {
  host: string;
  path: string;
  query: string;
}

/** 对 URL 字符串做与 `java.net.URI` 等价的切分（host 去掉端口，path/query 保留原始编码）。 */
function parseHttpUrl(raw: string): ParsedHttpUrl {
  const schemeEnd: number = raw.indexOf('://');
  const rest: string = schemeEnd >= 0 ? raw.substring(schemeEnd + 3) : raw;
  const pathStart: number = rest.indexOf('/');
  const authority: string = pathStart >= 0 ? rest.substring(0, pathStart) : rest;
  const pathAndQuery: string = pathStart >= 0 ? rest.substring(pathStart) : '/';
  const queryStart: number = pathAndQuery.indexOf('?');
  const rawPath: string = queryStart >= 0 ? pathAndQuery.substring(0, queryStart) : pathAndQuery;
  const rawQuery: string = queryStart >= 0 ? pathAndQuery.substring(queryStart + 1) : '';
  const portStart: number = authority.lastIndexOf(':');
  const host: string = portStart >= 0 ? authority.substring(0, portStart) : authority;
  return { host: host, path: rawPath.length > 0 ? rawPath : '/', query: rawQuery };
}

/** 首字符大写（上游 `it.replaceFirstChar(Char::uppercase)`）。 */
function upperFirst(value: string): string {
  if (value.length === 0) {
    return value;
  }
  return value.charAt(0).toUpperCase() + value.substring(1);
}

/** 取 SSE 响应里所有 `data:` 行去掉前缀后的内容（上游逐行 `readUtf8Line` 的等价形态）。 */
function sseDataPayloads(text: string): string[] {
  const payloads: string[] = [];
  const lines: string[] = text.split('\n');
  for (let index = 0; index < lines.length; index++) {
    const line: string = lines[index].trim();
    if (!line.startsWith('data:')) {
      continue;
    }
    payloads.push(line.substring(5).trim());
  }
  return payloads;
}

/** 从 Record 里安全读字符串，缺失或非字符串回退空串。 */
function readString(record: Record<string, Object>, key: string): string {
  const value: Object | undefined = record[key];
  if (typeof value === 'string') {
    return value;
  }
  return '';
}

/** 从 Record 里安全读数字，缺失回退 0。 */
function readNumber(record: Record<string, Object>, key: string): number {
  const value: Object | undefined = record[key];
  if (typeof value === 'number') {
    return value;
  }
  return 0;
}

/** 把 JSON 数组形态的值转成字符串数组（上游 `JSONArray?.toStringList()`）。 */
function toStringList(value: Object | undefined): string[] {
  if (value === undefined) {
    return [];
  }
  const items = value as Object[];
  if (!Array.isArray(items)) {
    return [];
  }
  const result: string[] = [];
  for (let index = 0; index < items.length; index++) {
    const item: Object = items[index];
    if (typeof item === 'string') {
      result.push(item);
    }
  }
  return result;
}

/** 深取 Record 字段（上游 `optJSONObject("a")?.optJSONObject("b")`）。 */
function optRecord(record: Record<string, Object> | undefined, key: string): Record<string, Object> | undefined {
  if (record === undefined) {
    return undefined;
  }
  const value: Object | undefined = record[key];
  if (value === undefined || value === null) {
    return undefined;
  }
  return value as Record<string, Object>;
}

/** 取数组字段（上游 `optJSONArray(key)`）。 */
function optArray(record: Record<string, Object> | undefined, key: string): Object[] | undefined {
  if (record === undefined) {
    return undefined;
  }
  const value: Object | undefined = record[key];
  if (value === undefined || value === null) {
    return undefined;
  }
  const items = value as Object[];
  return Array.isArray(items) ? items : undefined;
}

/** 把字符串解析成 Record，失败返回 undefined（上游 `runCatching { JSONObject(x) }.getOrNull()`）。 */
function tryParseObject(text: string): Record<string, Object> | undefined {
  try {
    return JSON.parse(text) as Record<string, Object>;
  } catch (error) {
    return undefined;
  }
}

/** 上游 `interface CloudTtsProvider`。 */
export interface CloudTtsProvider {
  type: CloudTtsProviderType;
  fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]>;
  synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio>;
}

const JSON_HEADERS: rcp.RequestHeaders = { 'Content-Type': 'application/json' };

/** 造一个带样本率的 descriptor（ArkTS 无命名参数，用工厂函数）。 */
function descriptor(id: string, displayName: string, locale: string, gender: string,
  styles: string[], roles: string[], supportedModels: string[], sampleRate: number,
  hasSampleRate: boolean): CloudTtsVoiceDescriptor {
  return {
    id: id, displayName: displayName, locale: locale, gender: gender,
    styles: styles, roles: roles, supportedModels: supportedModels,
    sampleRate: sampleRate, hasSampleRate: hasSampleRate
  };
}

// ---------------------------------------------------------------------------
// OpenAI Speech（上游 OpenAiCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const OPENAI_DEFAULT_BASE_URL: string = 'https://api.openai.com/v1';
const OPENAI_FORMATS: string[] = ['mp3', 'opus', 'aac', 'flac', 'wav', 'pcm'];
const OPENAI_VOICES: string[] = [
  'alloy', 'ash', 'ballad', 'coral', 'echo', 'fable', 'nova', 'onyx',
  'sage', 'shimmer', 'verse', 'marin', 'cedar'
];

export class OpenAiCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.OpenAiSpeech;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return OPENAI_VOICES.map((id: string): CloudTtsVoiceDescriptor => {
      return cloudTtsVoiceDescriptor(id, upperFirst(id));
    });
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('OpenAI API Key 不能为空');
    }
    if (engine.model.trim().length === 0) {
      throw new Error('OpenAI TTS 模型不能为空');
    }
    if (request.voiceId.trim().length === 0) {
      throw new Error('OpenAI 音色不能为空');
    }
    if (!Number.isFinite(request.speed) || request.speed < 0.25 || request.speed > 4) {
      throw new Error('OpenAI TTS 速度必须在 0.25 到 4.0 之间');
    }
    const format: string = request.format.toLowerCase();
    if (!OPENAI_FORMATS.includes(format)) {
      throw new Error(`OpenAI TTS 不支持音频格式：${format}`);
    }
    const parts: string[] = [];
    if (request.style.trim().length > 0) {
      parts.push(request.style);
    }
    if (request.instructions.trim().length > 0) {
      parts.push(request.instructions);
    }
    const instructions: string = parts.join(' ');
    const body: Record<string, Object> = {};
    body['model'] = engine.model;
    body['input'] = request.text;
    if (request.voiceId.startsWith('voice_')) {
      const voice: Record<string, Object> = {};
      voice['id'] = request.voiceId;
      body['voice'] = voice;
    } else {
      body['voice'] = request.voiceId;
    }
    body['response_format'] = format;
    body['speed'] = request.speed;
    if (instructions.length > 0 && !engine.model.startsWith('tts-1')) {
      body['instructions'] = instructions;
    }
    const rawBase: string = engine.baseUrl.trim().length > 0 ? engine.baseUrl : OPENAI_DEFAULT_BASE_URL;
    const baseUrl: string = trimTrailingSlashes(rawBase);
    const endpoint: string = baseUrl.endsWith('/audio/speech') ? baseUrl : `${baseUrl}/audio/speech`;
    const headers: rcp.RequestHeaders = {
      'Authorization': `Bearer ${engine.apiKey}`,
      'Content-Type': 'application/json'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', endpoint, headers, JSON.stringify(body)), 'OpenAI TTS');
    if (result.bytes.length === 0) {
      throw new Error('OpenAI TTS 没有返回音频数据');
    }
    return { bytes: result.bytes, format: format, sampleRate: 0, hasSampleRate: false };
  }
}

/** 去掉尾部的所有 `/`（上游 `trimEnd('/')`）。 */
function trimTrailingSlashes(value: string): string {
  let end: number = value.length;
  while (end > 0 && value.charAt(end - 1) === '/') {
    end--;
  }
  return value.substring(0, end);
}

// ---------------------------------------------------------------------------
// Google Gemini TTS（上游 GeminiCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const GEMINI_DEFAULT_BASE_URL: string = 'https://generativelanguage.googleapis.com/v1beta';
const GEMINI_ENCODED_AUDIO_TYPES: string[] = [
  'audio/wav', 'audio/wave', 'audio/x-wav', 'audio/mpeg', 'audio/mp3',
  'audio/ogg', 'audio/opus', 'audio/flac'
];
const GEMINI_VOICES: string[] = [
  'Kore', 'Puck', 'Charon', 'Fenrir', 'Leda', 'Orus', 'Aoede', 'Callirrhoe',
  'Autonoe', 'Enceladus', 'Iapetus', 'Umbriel', 'Algieba', 'Despina', 'Erinome',
  'Algenib', 'Rasalgethi', 'Laomedeia', 'Achernar', 'Alnilam', 'Schedar', 'Gacrux',
  'Pulcherrima', 'Achird', 'Zubenelgenubi', 'Vindemiatrix', 'Sadachbia',
  'Sadaltager', 'Sulafat'
];

export class GeminiCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.GeminiTts;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return GEMINI_VOICES.map((id: string): CloudTtsVoiceDescriptor => {
      return cloudTtsVoiceDescriptor(id, id);
    });
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('Gemini API Key 不能为空');
    }
    if (engine.model.trim().length === 0) {
      throw new Error('Gemini TTS 模型不能为空');
    }
    const directions: string[] = [];
    if (request.style.trim().length > 0) {
      directions.push(request.style);
    }
    if (request.instructions.trim().length > 0) {
      directions.push(request.instructions);
    }
    const directionText: string = directions.join('\n');
    // 上游 buildString + appendLine：每行都以 \n 结尾。
    let prompt: string = 'Synthesize the following transcript as speech.\n';
    if (directionText.length > 0) {
      prompt += '### DIRECTOR\'S NOTES\n';
      prompt += `${directionText}\n`;
    }
    prompt += '### TRANSCRIPT\n';
    prompt += request.text;

    const prebuilt: Record<string, Object> = {};
    prebuilt['voiceName'] = request.voiceId;
    const voiceConfig: Record<string, Object> = {};
    voiceConfig['prebuiltVoiceConfig'] = prebuilt;
    const speechConfig: Record<string, Object> = {};
    speechConfig['voiceConfig'] = voiceConfig;
    const responseModalities: Object[] = ['AUDIO'];
    const generationConfig: Record<string, Object> = {};
    generationConfig['responseModalities'] = responseModalities;
    generationConfig['speechConfig'] = speechConfig;
    const part: Record<string, Object> = {};
    part['text'] = prompt;
    const parts: Object[] = [part];
    const content: Record<string, Object> = {};
    content['parts'] = parts;
    const contents: Object[] = [content];
    const body: Record<string, Object> = {};
    body['contents'] = contents;
    body['generationConfig'] = generationConfig;

    const rawBase: string = engine.baseUrl.trim().length > 0 ? engine.baseUrl : GEMINI_DEFAULT_BASE_URL;
    let baseUrl: string = trimTrailingSlashes(rawBase);
    if (baseUrl.endsWith('/openai')) {
      baseUrl = baseUrl.substring(0, baseUrl.length - '/openai'.length);
    }
    let model: string = engine.model;
    if (model.startsWith('models/')) {
      model = model.substring('models/'.length);
    }
    const endpoint: string = `${baseUrl}/models/${model}:generateContent`;
    const headers: rcp.RequestHeaders = {
      'x-goog-api-key': engine.apiKey,
      'Content-Type': 'application/json'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', endpoint, headers, JSON.stringify(body)), 'Gemini TTS');
    const json = tryParseObject(result.text);
    if (json === undefined) {
      throw new Error('Gemini TTS 没有返回音频数据');
    }
    const candidates: Object[] | undefined = optArray(json, 'candidates');
    const firstCandidate: Record<string, Object> | undefined =
      candidates !== undefined && candidates.length > 0 ? candidates[0] as Record<string, Object> : undefined;
    const contentRecord: Record<string, Object> | undefined = optRecord(firstCandidate, 'content');
    const partsArray: Object[] | undefined = optArray(contentRecord, 'parts');
    const firstPart: Record<string, Object> | undefined =
      partsArray !== undefined && partsArray.length > 0 ? partsArray[0] as Record<string, Object> : undefined;
    const inlineData: Record<string, Object> | undefined = optRecord(firstPart, 'inlineData');
    if (inlineData === undefined) {
      throw new Error('Gemini TTS 没有返回音频数据');
    }
    const dataText: string = readString(inlineData, 'data');
    const bytes: Uint8Array = new util.Base64Helper().decodeSync(dataText);
    const mimeType: string = readString(inlineData, 'mimeType').toLowerCase();
    if (GEMINI_ENCODED_AUDIO_TYPES.includes(mimeType)) {
      const slash: number = mimeType.indexOf('/');
      const format: string = slash >= 0 ? mimeType.substring(slash + 1) : mimeType;
      return { bytes: bytes, format: format, sampleRate: 0, hasSampleRate: false };
    }
    return {
      bytes: pcm16MonoToWav(bytes, PCM_SAMPLE_RATE), format: 'wav',
      sampleRate: PCM_SAMPLE_RATE, hasSampleRate: true
    };
  }
}

// ---------------------------------------------------------------------------
// Xiaomi MiMo（上游 MimoCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const MIMO_DEFAULT_BASE_URL: string = 'https://api.xiaomimimo.com/v1';
const MIMO_STYLES: string[] = ['开心', '悲伤', '愤怒', '惊讶', '恐惧', '厌恶', '小声', '平静'];

/** 上游 BUILT_IN_VOICES：第一个只有 id/displayName + styles + sampleRate。 */
function mimoBuiltInVoices(): CloudTtsVoiceDescriptor[] {
  return [
    descriptor('mimo_default', 'MiMo 默认', '', '', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('冰糖', '冰糖', 'zh-CN', 'Female', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('茉莉', '茉莉', 'zh-CN', 'Female', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('苏打', '苏打', 'zh-CN', 'Male', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('白桦', '白桦', 'zh-CN', 'Male', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('Mia', 'Mia', 'en', 'Female', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('Chloe', 'Chloe', 'en', 'Female', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('Milo', 'Milo', 'en', 'Male', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true),
    descriptor('Dean', 'Dean', 'en', 'Male', MIMO_STYLES, [], [], PCM_SAMPLE_RATE, true)
  ];
}

export class MimoCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.Mimo;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return mimoBuiltInVoices();
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('MiMo API Key 不能为空');
    }
    if (engine.model.trim().length === 0) {
      throw new Error('MiMo 模型不能为空');
    }
    if (request.text.trim().length === 0) {
      throw new Error('朗读文本不能为空');
    }
    const expression: string = request.style.trim().length > 0 ? `(${request.style})` : '';
    const messages: Object[] = [];
    if (request.instructions.trim().length > 0) {
      const systemMessage: Record<string, Object> = {};
      systemMessage['role'] = 'user';
      systemMessage['content'] = request.instructions;
      messages.push(systemMessage);
    }
    const assistantMessage: Record<string, Object> = {};
    assistantMessage['role'] = 'assistant';
    assistantMessage['content'] = `${expression}${request.text}`;
    messages.push(assistantMessage);
    const audio: Record<string, Object> = {};
    audio['format'] = 'pcm16';
    audio['voice'] = request.voiceId;
    const body: Record<string, Object> = {};
    body['model'] = engine.model;
    body['messages'] = messages;
    body['audio'] = audio;
    body['stream'] = true;

    const rawBase: string = engine.baseUrl.trim().length > 0 ? engine.baseUrl : MIMO_DEFAULT_BASE_URL;
    const endpoint: string = `${trimTrailingSlashes(rawBase)}/chat/completions`;
    const headers: rcp.RequestHeaders = {
      'api-key': engine.apiKey,
      'Content-Type': 'application/json'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', endpoint, headers, JSON.stringify(body)), 'MiMo TTS');
    const chunks: Uint8Array[] = [];
    let total: number = 0;
    const payloads: string[] = sseDataPayloads(result.text);
    for (let index = 0; index < payloads.length; index++) {
      const payload: string = payloads[index];
      if (payload === '[DONE]') {
        break;
      }
      const json = tryParseObject(payload);
      const choices: Object[] | undefined = optArray(json, 'choices');
      const firstChoice: Record<string, Object> | undefined =
        choices !== undefined && choices.length > 0 ? choices[0] as Record<string, Object> : undefined;
      const delta: Record<string, Object> | undefined = optRecord(firstChoice, 'delta');
      const audioRecord: Record<string, Object> | undefined = optRecord(delta, 'audio');
      const audioData: string = audioRecord !== undefined ? readString(audioRecord, 'data') : '';
      if (audioData.trim().length === 0) {
        continue;
      }
      const decoded: Uint8Array = new util.Base64Helper().decodeSync(audioData);
      chunks.push(decoded);
      total += decoded.length;
    }
    if (total === 0) {
      throw new Error('MiMo TTS 没有返回音频数据');
    }
    const pcm = new Uint8Array(total);
    let offset: number = 0;
    for (let index = 0; index < chunks.length; index++) {
      pcm.set(chunks[index], offset);
      offset += chunks[index].length;
    }
    return {
      bytes: pcm16MonoToWav(pcm, PCM_SAMPLE_RATE), format: 'wav',
      sampleRate: PCM_SAMPLE_RATE, hasSampleRate: true
    };
  }
}

// ---------------------------------------------------------------------------
// Microsoft Azure Speech（上游 AzureSpeechCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

/** 上游 `Float.toAzurePitch()` / `toAzureVolume()`：`((v - 1) * 100).toInt().coerceIn(-100, 100)` 加百分号。 */
function toAzurePercent(value: number): string {
  let scaled: number = Math.trunc((value - 1) * 100);
  if (scaled < -100) {
    scaled = -100;
  }
  if (scaled > 100) {
    scaled = 100;
  }
  return `${scaled}%`;
}

/** 上游 `private fun endpoint(engine)`：baseUrl 优先，空则按 region 拼。 */
function azureEndpoint(engine: CloudTtsEngine): string {
  const baseUrl: string = trimTrailingSlashes(engine.baseUrl.trim());
  if (baseUrl.length > 0) {
    return baseUrl;
  }
  if (engine.region.trim().length === 0) {
    throw new Error('Azure 区域不能为空');
  }
  return `https://${engine.region}.tts.speech.microsoft.com`;
}

export class AzureSpeechCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.AzureSpeech;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('Azure Speech Key 不能为空');
    }
    const headers: rcp.RequestHeaders = { 'Ocp-Apim-Subscription-Key': engine.apiKey };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('GET', `${azureEndpoint(engine)}/cognitiveservices/voices/list`, headers),
      'Azure Speech');
    const parsed = JSON.parse(result.text) as Object[];
    const voices: CloudTtsVoiceDescriptor[] = [];
    for (let index = 0; index < parsed.length; index++) {
      const voice = parsed[index] as Record<string, Object>;
      const shortName: string = readString(voice, 'ShortName');
      let displayName: string = readString(voice, 'LocalName');
      if (displayName.trim().length === 0) {
        displayName = readString(voice, 'DisplayName');
        if (displayName.trim().length === 0) {
          displayName = shortName;
        }
      }
      const sampleRateText: string = readString(voice, 'SampleRateHertz');
      const sampleRate: number = Number.parseInt(sampleRateText, 10);
      const hasSampleRate: boolean = !Number.isNaN(sampleRate);
      voices.push(descriptor(
        shortName, displayName, readString(voice, 'Locale'), readString(voice, 'Gender'),
        toStringList(voice['StyleList']), toStringList(voice['RolePlayList']), [],
        hasSampleRate ? sampleRate : 0, hasSampleRate));
    }
    return voices;
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('Azure Speech Key 不能为空');
    }
    if (request.voiceId.trim().length === 0) {
      throw new Error('Azure 音色不能为空');
    }
    let locale: string = request.locale;
    if (locale.trim().length === 0) {
      const segments: string[] = request.voiceId.split('-');
      locale = segments.slice(0, 2).join('-');
      if (locale.trim().length === 0) {
        locale = 'zh-CN';
      }
    }
    const prosody: string = `<prosody rate="${request.speed}" pitch="${toAzurePercent(request.pitch)}" `
      + `volume="${toAzurePercent(request.volume)}">${escapeXml(request.text)}</prosody>`;
    let expressed: string = prosody;
    if (request.style.trim().length > 0 || request.role.trim().length > 0) {
      const style: string = escapeXml(request.style.trim().length > 0 ? request.style : 'general');
      const role: string = request.role.trim().length > 0
        ? ` role="${escapeXml(request.role)}"` : '';
      expressed = `<mstts:express-as style="${style}"${role}>${prosody}</mstts:express-as>`;
    }
    const ssml: string = '<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
      + 'xmlns:mstts="https://www.w3.org/2001/mstts" xml:lang="' + escapeXml(locale) + '">'
      + `<voice name="${escapeXml(request.voiceId)}">${expressed}</voice></speak>`;
    const format: string = request.format.toLowerCase();
    let outputFormat: string = 'audio-24khz-48kbitrate-mono-mp3';
    if (format === 'wav') {
      outputFormat = 'riff-24khz-16bit-mono-pcm';
    } else if (format === 'ogg' || format === 'opus') {
      outputFormat = 'ogg-24khz-16bit-mono-opus';
    }
    const headers: rcp.RequestHeaders = {
      'Ocp-Apim-Subscription-Key': engine.apiKey,
      'X-Microsoft-OutputFormat': outputFormat,
      'User-Agent': 'Legado',
      'Content-Type': 'application/ssml+xml'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', `${azureEndpoint(engine)}/cognitiveservices/v1`, headers, ssml),
      'Azure Speech');
    if (result.bytes.length === 0) {
      throw new Error('Azure Speech 没有返回音频数据');
    }
    return { bytes: result.bytes, format: format, sampleRate: 0, hasSampleRate: false };
  }
}

// ---------------------------------------------------------------------------
// Alibaba Cloud Model Studio（上游 AlibabaCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const ALIBABA_DEFAULT_ENDPOINT: string = 'https://dashscope.aliyuncs.com/api/v1';

function alibabaBuiltInVoices(): CloudTtsVoiceDescriptor[] {
  return [
    descriptor('Cherry', 'Cherry', 'Chinese', 'Female', [], [], [], PCM_SAMPLE_RATE, true),
    descriptor('Serena', 'Serena', 'Chinese', 'Female', [], [], [], PCM_SAMPLE_RATE, true),
    descriptor('Ethan', 'Ethan', 'Chinese', 'Male', [], [], [], PCM_SAMPLE_RATE, true),
    descriptor('Chelsie', 'Chelsie', 'English', 'Female', [], [], [], PCM_SAMPLE_RATE, true)
  ];
}

export class AlibabaCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.AlibabaCloud;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return alibabaBuiltInVoices();
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('阿里云百炼 API Key 不能为空');
    }
    if (engine.model.trim().length === 0) {
      throw new Error('阿里云 TTS 模型不能为空');
    }
    if (request.text.trim().length === 0) {
      throw new Error('朗读文本不能为空');
    }
    const input: Record<string, Object> = {};
    input['text'] = request.text;
    input['voice'] = request.voiceId;
    input['language_type'] = request.locale.trim().length > 0 ? request.locale : 'Auto';
    const instructionParts: string[] = [];
    if (request.style.trim().length > 0) {
      instructionParts.push(request.style);
    }
    if (request.instructions.trim().length > 0) {
      instructionParts.push(request.instructions);
    }
    const instructions: string = instructionParts.join('；');
    if (instructions.length > 0 && engine.model.toLowerCase().includes('instruct')) {
      input['instructions'] = instructions;
    }
    const body: Record<string, Object> = {};
    body['model'] = engine.model;
    body['input'] = input;

    const rawBase: string = engine.baseUrl.trim().length > 0 ? engine.baseUrl : ALIBABA_DEFAULT_ENDPOINT;
    const trimmed: string = trimTrailingSlashes(rawBase);
    const endpoint: string = trimmed.endsWith('/generation')
      ? trimmed : `${trimmed}/services/aigc/multimodal-generation/generation`;
    const headers: rcp.RequestHeaders = {
      'Authorization': `Bearer ${engine.apiKey}`,
      'X-DashScope-SSE': 'enable',
      'Content-Type': 'application/json'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', endpoint, headers, JSON.stringify(body)), '阿里云百炼 TTS');
    const chunks: Uint8Array[] = [];
    let total: number = 0;
    let audioUrl: string = '';
    const payloads: string[] = sseDataPayloads(result.text);
    for (let index = 0; index < payloads.length; index++) {
      const json = tryParseObject(payloads[index]);
      if (json === undefined) {
        continue;
      }
      const output: Record<string, Object> | undefined = optRecord(json, 'output');
      const audio: Record<string, Object> | undefined = optRecord(output, 'audio');
      if (audio === undefined) {
        continue;
      }
      const data: string = readString(audio, 'data');
      if (data.trim().length > 0) {
        const decoded: Uint8Array = new util.Base64Helper().decodeSync(data);
        chunks.push(decoded);
        total += decoded.length;
      }
      const url: string = readString(audio, 'url');
      if (url.trim().length > 0) {
        audioUrl = url;
      }
    }
    let pcmBytes: Uint8Array = new Uint8Array(total);
    let offset: number = 0;
    for (let index = 0; index < chunks.length; index++) {
      pcmBytes.set(chunks[index], offset);
      offset += chunks[index].length;
    }
    if (total === 0) {
      if (audioUrl.trim().length === 0) {
        throw new Error('阿里云百炼 TTS 没有返回音频数据');
      }
      const downloadHeaders: rcp.RequestHeaders = {};
      const downloaded = requireCloudTtsSuccessful(
        await cloudTtsRequest('GET', audioUrl, downloadHeaders), '阿里云百炼音频下载');
      pcmBytes = downloaded.bytes;
    }
    // 上游：有内联 PCM 时补 WAV 头并用 "wav"；走 URL 下载时原样返回并沿用请求格式。
    if (total > 0) {
      return {
        bytes: pcm16MonoToWav(pcmBytes, PCM_SAMPLE_RATE), format: 'wav',
        sampleRate: PCM_SAMPLE_RATE, hasSampleRate: true
      };
    }
    return {
      bytes: pcmBytes, format: request.format, sampleRate: PCM_SAMPLE_RATE, hasSampleRate: true
    };
  }
}

// ---------------------------------------------------------------------------
// Volcengine Speech（上游 VolcengineCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const VOLCENGINE_DEFAULT_ENDPOINT: string = 'https://openspeech.bytedance.com/api/v1/tts';
const VOLCENGINE_FORMATS: string[] = ['mp3', 'ogg_opus', 'wav', 'pcm'];

function volcengineBuiltInVoices(): CloudTtsVoiceDescriptor[] {
  return [
    descriptor('BV001_streaming', '通用女声', 'zh-CN', 'Female', [], [], [], 0, false),
    descriptor('BV002_streaming', '通用男声', 'zh-CN', 'Male', [], [], [], 0, false),
    descriptor('BV700_streaming', '灿灿', 'zh-CN', 'Female', [], [], [], 0, false),
    descriptor('BV701_streaming', '擎苍', 'zh-CN', 'Male', [], [], [], 0, false)
  ];
}

/** 上游 `Uuid.random().toString()`；本地沿用仓储的短 id 口径（时间基 36 进制 + 随机尾）。 */
function randomRequestId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

export class VolcengineCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.Volcengine;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return volcengineBuiltInVoices();
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (engine.appId.trim().length === 0) {
      throw new Error('火山引擎 App ID 不能为空');
    }
    if (engine.apiKey.trim().length === 0) {
      throw new Error('火山引擎 Access Token 不能为空');
    }
    if (!Number.isFinite(request.speed) || request.speed < 0.2 || request.speed > 3) {
      throw new Error('火山引擎语速必须在 0.2 到 3.0 之间');
    }
    if (!Number.isFinite(request.pitch) || request.pitch < 0.1 || request.pitch > 3) {
      throw new Error('火山引擎音调必须在 0.1 到 3.0 之间');
    }
    if (!Number.isFinite(request.volume) || request.volume < 0.1 || request.volume > 3) {
      throw new Error('火山引擎音量必须在 0.1 到 3.0 之间');
    }
    const format: string = request.format.toLowerCase();
    if (!VOLCENGINE_FORMATS.includes(format)) {
      throw new Error(`火山引擎不支持音频格式：${format}`);
    }
    const options: Record<string, Object> = tryParseObject(engine.optionsJson) ?? {};
    const cluster: string = readString(options, 'cluster');
    const uid: string = readString(options, 'uid');

    const app: Record<string, Object> = {};
    app['appid'] = engine.appId;
    app['token'] = engine.apiKey;
    app['cluster'] = cluster.length > 0 ? cluster : 'volcano_tts';
    const user: Record<string, Object> = {};
    user['uid'] = uid.length > 0 ? uid : 'legado';
    const audio: Record<string, Object> = {};
    audio['voice_type'] = request.voiceId;
    audio['encoding'] = format;
    audio['speed_ratio'] = request.speed;
    audio['volume_ratio'] = request.volume;
    audio['pitch_ratio'] = request.pitch;
    if (request.style.trim().length > 0) {
      audio['emotion'] = request.style;
    }
    const requestNode: Record<string, Object> = {};
    requestNode['reqid'] = randomRequestId();
    requestNode['text'] = request.text;
    requestNode['text_type'] = 'plain';
    requestNode['operation'] = 'query';
    const body: Record<string, Object> = {};
    body['app'] = app;
    body['user'] = user;
    body['audio'] = audio;
    body['request'] = requestNode;

    const rawBase: string = engine.baseUrl.trim().length > 0 ? engine.baseUrl : VOLCENGINE_DEFAULT_ENDPOINT;
    const headers: rcp.RequestHeaders = {
      'Authorization': `Bearer;${engine.apiKey}`,
      'Content-Type': 'application/json'
    };
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', rawBase, headers, JSON.stringify(body)), '火山引擎 TTS');
    const json = tryParseObject(result.text);
    if (json === undefined) {
      throw new Error('火山引擎 TTS 没有返回音频数据');
    }
    const code: number = readNumber(json, 'code');
    if (code !== 0 && code !== 3000) {
      throw new Error(`火山引擎 TTS 请求失败（${code}）：${readString(json, 'message')}`);
    }
    const data: string = readString(json, 'data');
    if (data.trim().length === 0) {
      throw new Error('火山引擎 TTS 没有返回音频数据');
    }
    return {
      bytes: new util.Base64Helper().decodeSync(data), format: format,
      sampleRate: 0, hasSampleRate: false
    };
  }
}

// ---------------------------------------------------------------------------
// Amazon Polly（上游 AwsPollyCloudTtsProvider.kt）
// ---------------------------------------------------------------------------

const AWS_POLLY_FORMATS: string[] = ['mp3', 'ogg_vorbis', 'pcm'];
const AWS_POLLY_DEFAULT_SAMPLE_RATE: number = 24000;

/** 上游 `endpoint(engine)`：baseUrl 优先，空则按 region 拼。 */
function awsPollyEndpoint(engine: CloudTtsEngine): string {
  const baseUrl: string = trimTrailingSlashes(engine.baseUrl.trim());
  if (baseUrl.length > 0) {
    return baseUrl;
  }
  if (engine.region.trim().length === 0) {
    throw new Error('AWS 区域不能为空');
  }
  return `https://polly.${engine.region}.amazonaws.com`;
}

/** UTC 时间戳，两位补零。 */
function pad2(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** 上游 `SimpleDateFormat("yyyyMMdd'T'HHmmss'Z'", Locale.US)` + UTC 时区。 */
function utcAmzDate(now: Date): string {
  return `${now.getUTCFullYear()}${pad2(now.getUTCMonth() + 1)}${pad2(now.getUTCDate())}`
    + `T${pad2(now.getUTCHours())}${pad2(now.getUTCMinutes())}${pad2(now.getUTCSeconds())}Z`;
}

/** 上游 `SimpleDateFormat("yyyyMMdd", Locale.US)` + UTC 时区。 */
function utcDateStamp(now: Date): string {
  return `${now.getUTCFullYear()}${pad2(now.getUTCMonth() + 1)}${pad2(now.getUTCDate())}`;
}

export class AwsPollyCloudTtsProvider implements CloudTtsProvider {
  type: CloudTtsProviderType = CloudTtsProviderType.AwsPolly;

  async fetchVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    const engineName: string = engine.model.trim().length > 0 ? engine.model : 'neural';
    const collected: CloudTtsVoiceDescriptor[] = [];
    const seen: string[] = [];
    let nextToken: string = '';
    let guard: number = 0;
    do {
      const queryParts: string[] = [];
      queryParts.push(`Engine=${javaUrlEncode(engineName)}`);
      queryParts.push('IncludeAdditionalLanguageCodes=yes');
      if (nextToken.trim().length > 0) {
        queryParts.push(`NextToken=${javaUrlEncode(nextToken)}`);
      }
      const requestUrl: string = `${awsPollyEndpoint(engine)}/v1/voices?${queryParts.join('&')}`;
      const headers: rcp.RequestHeaders = this.signedHeaders(engine, 'GET', requestUrl, new Uint8Array(0));
      const result = requireCloudTtsSuccessful(
        await cloudTtsRequest('GET', requestUrl, headers), 'Amazon Polly');
      const json = tryParseObject(result.text);
      if (json === undefined) {
        throw new Error('Amazon Polly 没有返回音色列表');
      }
      const voices: Object[] | undefined = optArray(json, 'Voices');
      if (voices !== undefined) {
        for (let index = 0; index < voices.length; index++) {
          const voice = voices[index] as Record<string, Object>;
          const id: string = readString(voice, 'Id');
          let displayName: string = readString(voice, 'Name');
          if (displayName.trim().length === 0) {
            displayName = id;
          }
          const models: string[] = toStringList(voice['SupportedEngines']);
          if (!seen.includes(id)) {
            seen.push(id);
            collected.push(descriptor(id, displayName, readString(voice, 'LanguageCode'),
              readString(voice, 'Gender'), [], [], models, 0, false));
          }
        }
      }
      nextToken = readString(json, 'NextToken');
      guard++;
      // 上游是 while(nextToken != null)；分页异常时避免死循环。
    } while (nextToken.trim().length > 0 && guard < 100);
    return collected;
  }

  async synthesize(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest): Promise<CloudTtsAudio> {
    if (request.text.trim().length === 0) {
      throw new Error('朗读文本不能为空');
    }
    const requested: string = request.format.toLowerCase();
    const format: string = requested === 'wav' ? 'pcm' : requested;
    if (!AWS_POLLY_FORMATS.includes(format)) {
      throw new Error(`Amazon Polly 不支持音频格式：${request.format}`);
    }
    const body: Record<string, Object> = {};
    body['Engine'] = engine.model.trim().length > 0 ? engine.model : 'neural';
    body['OutputFormat'] = format;
    body['Text'] = request.text;
    body['TextType'] = 'text';
    body['VoiceId'] = request.voiceId;
    if (request.locale.trim().length > 0) {
      body['LanguageCode'] = request.locale;
    }
    if (request.hasSampleRate) {
      body['SampleRate'] = `${request.sampleRate}`;
    }
    const bodyText: string = JSON.stringify(body);
    const bodyBytes: Uint8Array = new util.TextEncoder().encodeInto(bodyText);
    const requestUrl: string = `${awsPollyEndpoint(engine)}/v1/speech`;
    const headers: rcp.RequestHeaders = this.signedHeaders(engine, 'POST', requestUrl, bodyBytes);
    headers['Content-Type'] = 'application/json';
    const result = requireCloudTtsSuccessful(
      await cloudTtsRequest('POST', requestUrl, headers, bodyText), 'Amazon Polly');
    if (result.bytes.length === 0) {
      throw new Error('Amazon Polly 没有返回音频数据');
    }
    if (format === 'pcm') {
      const sampleRate: number = request.hasSampleRate ? request.sampleRate : AWS_POLLY_DEFAULT_SAMPLE_RATE;
      return {
        bytes: pcm16MonoToWav(result.bytes, sampleRate), format: 'wav',
        sampleRate: sampleRate, hasSampleRate: true
      };
    }
    return {
      bytes: result.bytes, format: format,
      sampleRate: request.sampleRate, hasSampleRate: request.hasSampleRate
    };
  }

  /**
   * 上游 `signedRequest(...)`：AWS SigV4 签名头。
   * canonicalHeaders 恒为 host / x-amz-content-sha256 / x-amz-date 三段（各自换行结尾），
   * 故 canonicalRequest 用 `\n` 拼接六段时，头块后自然多出一个空行——这是 SigV4 的既定格式。
   */
  private signedHeaders(engine: CloudTtsEngine, method: string, requestUrl: string,
    body: Uint8Array): rcp.RequestHeaders {
    if (engine.apiKey.trim().length === 0) {
      throw new Error('AWS Access Key ID 不能为空');
    }
    if (engine.secretKey.trim().length === 0) {
      throw new Error('AWS Secret Access Key 不能为空');
    }
    if (engine.region.trim().length === 0) {
      throw new Error('AWS 区域不能为空');
    }
    const now = new Date();
    const amzDate: string = utcAmzDate(now);
    const date: string = utcDateStamp(now);
    const parsed = parseHttpUrl(requestUrl);
    const payloadHash: string = sha256Hex(body);
    const querySegments: string[] = parsed.query.split('&')
      .filter((segment: string): boolean => segment.trim().length > 0);
    querySegments.sort();
    const canonicalQuery: string = querySegments.join('&');
    const canonicalHeaders: string =
      `host:${parsed.host}\nx-amz-content-sha256:${payloadHash}\nx-amz-date:${amzDate}\n`;
    const signedHeadersText: string = 'host;x-amz-content-sha256;x-amz-date';
    const canonicalRequest: string = [
      method, parsed.path, canonicalQuery, canonicalHeaders, signedHeadersText, payloadHash
    ].join('\n');
    const scope: string = `${date}/${engine.region}/polly/aws4_request`;
    const stringToSign: string = `AWS4-HMAC-SHA256\n${amzDate}\n${scope}\n`
      + sha256Hex(new util.TextEncoder().encodeInto(canonicalRequest));
    const encoder = new util.TextEncoder();
    const signingKey: Uint8Array = hmacSha256(
      hmacSha256(
        hmacSha256(
          hmacSha256(encoder.encodeInto(`AWS4${engine.secretKey}`), date),
          engine.region),
        'polly'),
      'aws4_request');
    const signature: string = bytesToHex(hmacSha256(signingKey, stringToSign));
    const headers: rcp.RequestHeaders = {
      'Host': parsed.host,
      'X-Amz-Date': amzDate,
      'X-Amz-Content-Sha256': payloadHash,
      'Authorization': `AWS4-HMAC-SHA256 Credential=${engine.apiKey}/${scope}, `
        + `SignedHeaders=${signedHeadersText}, Signature=${signature}`
    };
    return headers;
  }
}

// ---------------------------------------------------------------------------
// 注册表（上游 CloudTtsProviderRegistry）
// ---------------------------------------------------------------------------

export class CloudTtsProviderRegistry {
  private providers: CloudTtsProvider[] = [
    new OpenAiCloudTtsProvider(),
    new GeminiCloudTtsProvider(),
    new MimoCloudTtsProvider(),
    new AzureSpeechCloudTtsProvider(),
    new AlibabaCloudTtsProvider(),
    new AwsPollyCloudTtsProvider(),
    new VolcengineCloudTtsProvider()
  ];

  /** 上游 `get(type)`：未注册时抛「不支持的云 TTS 引擎：${storageValue}」。 */
  get(type: CloudTtsProviderType): CloudTtsProvider {
    for (let index = 0; index < this.providers.length; index++) {
      const provider: CloudTtsProvider = this.providers[index];
      if (provider.type === type) {
        return provider;
      }
    }
    throw new Error(`不支持的云 TTS 引擎：${type}`);
  }
}
