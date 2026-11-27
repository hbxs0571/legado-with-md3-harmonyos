/**
 * 云 TTS 音频合成器，逐条对齐上游
 * app/src/main/java/io/legado/app/help/readaloud/playback/CloudTtsAudioSynthesizer.kt（98 行）。
 *
 * 职责：把「一行音色 + 一段文本」翻成一次 provider 合成请求，并把返回的字节写到文件。
 * 演出参数（情绪 / 角色表演 / 心声）在进入 provider 前就被拼进 style 与 instructions，
 * provider 只管发请求，不再关心演出语义。
 */
import { fileIo } from '@kit.CoreFileKit';
import {
  CloudTtsAudio,
  CloudTtsEngine,
  CloudTtsEmotionControl,
  CloudTtsSynthesisRequest,
  CloudTtsVoiceConfig,
  CloudTtsVoiceDescriptor,
  copyCloudTtsEngine,
  defaultCloudTtsSynthesisRequest,
  defaultCloudTtsVoiceConfig
} from '../model/CloudTtsModels';
import { mapCloudTtsEmotion } from './CloudTtsEmotionMapper';
import { mapCloudTtsRoleInstruction, SpeechRoleType } from './CloudTtsRoleInstructionMapper';
import {
  buildCharacterPerformanceInstruction,
  CharacterPerformanceProfile
} from './CharacterPerformanceInstructionBuilder';
import { CloudTtsProviderRegistry } from './CloudTtsProviders';
import { ReadAloudVoice } from '../model/ReadAloudVoice';

/** 上游 `CloudTtsAudioSynthesizer`：持有一个注册表。 */
export class CloudTtsAudioSynthesizer {
  private registry: CloudTtsProviderRegistry = new CloudTtsProviderRegistry();

  /** 上游 `fetchVoices(engine)`：直接按引擎的 provider 拉目录。 */
  async fetchVoicesForEngine(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]> {
    return this.registry.get(engine.provider).fetchVoices(engine);
  }

  /**
   * 上游 `fetchVoices(engineId)`：先查引擎存在且启用，再拉目录。
   * 本地引擎表查询由调用方注入，保持合成器不直接依赖仓储。
   */
  async fetchVoices(engine: CloudTtsEngine | undefined): Promise<CloudTtsVoiceDescriptor[]> {
    if (engine === undefined) {
      throw new Error('云 TTS 引擎不存在');
    }
    if (!engine.enabled) {
      throw new Error('云 TTS 引擎已停用');
    }
    return this.registry.get(engine.provider).fetchVoices(engine);
  }

  /** 上游 `synthesize(engine, request, output)`：合成并写文件，返回文件是否非空。 */
  async synthesizeToFile(engine: CloudTtsEngine, request: CloudTtsSynthesisRequest,
    output: string): Promise<boolean> {
    const audio: CloudTtsAudio = await this.registry.get(engine.provider).synthesize(engine, request);
    return writeBytesToFile(output, audio.bytes);
  }

  /**
   * 上游 `synthesize(voice, text, output, styleOverride, characterPerformance, roleType)`：
   * 从音色的 traitsJson / emotionCatalogJson 还原演出配置，拼出 style 与 instructions 后合成。
   * 引擎缺失或停用时返回 false（上游 `return@withContext false`），不抛错。
   */
  async synthesizeVoice(engine: CloudTtsEngine | undefined, voice: ReadAloudVoice, text: string,
    output: string, styleOverride: string = '',
    characterPerformance: CharacterPerformanceProfile | null = null,
    roleType: SpeechRoleType = SpeechRoleType.Unknown): Promise<boolean> {
    if (engine === undefined || !engine.enabled) {
      return false;
    }
    const config: CloudTtsVoiceConfig = parseVoiceConfig(voice.traitsJson);
    const supportedStyles: string[] = parseEmotionCatalog(voice.emotionCatalogJson);
    // 上游 `config.automaticEmotion != false`：null 与 true 都算开。
    const emotionControl: CloudTtsEmotionControl = config.automaticEmotion !== false
      ? mapCloudTtsEmotion(engine.provider, styleOverride)
      : { style: '', instruction: '' };
    const mappedStyle: string = supportedStyles.includes(emotionControl.style) ? emotionControl.style : '';
    const characterInstruction: string = config.characterPersonality !== false
      ? buildCharacterPerformanceInstruction(engine.provider, characterPerformance) : '';
    const roleInstruction: string = config.thoughtPerformance !== false
      ? mapCloudTtsRoleInstruction(engine.provider, roleType) : '';
    const instructionParts: string[] = [];
    if (config.instructions.trim().length > 0) {
      instructionParts.push(config.instructions);
    }
    if (characterInstruction.trim().length > 0) {
      instructionParts.push(characterInstruction);
    }
    if (roleInstruction.trim().length > 0) {
      instructionParts.push(roleInstruction);
    }
    if (emotionControl.instruction.trim().length > 0) {
      instructionParts.push(emotionControl.instruction);
    }
    const instructions: string = instructionParts.join(' ');

    const request: CloudTtsSynthesisRequest = defaultCloudTtsSynthesisRequest(text, voice.speakerId);
    request.locale = config.locale;
    request.style = mappedStyle.length > 0 ? mappedStyle : config.style;
    request.role = config.role;
    request.instructions = instructions;
    request.speed = config.speed;
    request.pitch = config.pitch;
    request.volume = config.volume;
    request.format = config.format;
    request.sampleRate = config.sampleRate;
    request.hasSampleRate = config.hasSampleRate;

    const audio: CloudTtsAudio = await this.registry.get(engine.provider).synthesize(engine, request);
    return writeBytesToFile(output, audio.bytes);
  }
}

/** 上游 `output.parentFile?.mkdirs(); output.writeBytes(...); output.length() > 0`。 */
function writeBytesToFile(output: string, bytes: Uint8Array): boolean {
  const separatorIndex: number = output.lastIndexOf('/');
  if (separatorIndex > 0) {
    const dir: string = output.substring(0, separatorIndex);
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
    } catch (error) {
      // 目录已存在或并发创建，交给后面的写入失败去暴露真实问题。
    }
  }
  const file = fileIo.openSync(output, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE
    | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, bytes.buffer as ArrayBuffer);
  } finally {
    fileIo.closeSync(file);
  }
  return fileIo.statSync(output).size > 0;
}

/**
 * 上游 `runCatching { GSON.fromJson(traitsJson, CloudTtsVoiceConfig) }.getOrNull() ?: CloudTtsVoiceConfig()`：
 * 解析失败或字段缺失一律回默认值。
 */
export function parseVoiceConfig(traitsJson: string): CloudTtsVoiceConfig {
  const config: CloudTtsVoiceConfig = defaultCloudTtsVoiceConfig();
  if (traitsJson.trim().length === 0) {
    return config;
  }
  let parsed: Record<string, Object> | undefined = undefined;
  try {
    parsed = JSON.parse(traitsJson) as Record<string, Object>;
  } catch (error) {
    return config;
  }
  if (parsed === undefined) {
    return config;
  }
  const locale: Object | undefined = parsed['locale'];
  if (typeof locale === 'string') {
    config.locale = locale;
  }
  const style: Object | undefined = parsed['style'];
  if (typeof style === 'string') {
    config.style = style;
  }
  const role: Object | undefined = parsed['role'];
  if (typeof role === 'string') {
    config.role = role;
  }
  const instructions: Object | undefined = parsed['instructions'];
  if (typeof instructions === 'string') {
    config.instructions = instructions;
  }
  config.automaticEmotion = readTriState(parsed['automaticEmotion']);
  config.characterPersonality = readTriState(parsed['characterPersonality']);
  config.thoughtPerformance = readTriState(parsed['thoughtPerformance']);
  const speed: Object | undefined = parsed['speed'];
  if (typeof speed === 'number') {
    config.speed = speed;
  }
  const pitch: Object | undefined = parsed['pitch'];
  if (typeof pitch === 'number') {
    config.pitch = pitch;
  }
  const volume: Object | undefined = parsed['volume'];
  if (typeof volume === 'number') {
    config.volume = volume;
  }
  const format: Object | undefined = parsed['format'];
  if (typeof format === 'string' && format.length > 0) {
    config.format = format;
  }
  const sampleRate: Object | undefined = parsed['sampleRate'];
  if (typeof sampleRate === 'number') {
    config.sampleRate = sampleRate;
    config.hasSampleRate = true;
  }
  return config;
}

/** 上游 `Boolean?`：JSON 里 null / 缺失 → null；true/false 原样。 */
function readTriState(value: Object | undefined): boolean | null {
  if (typeof value === 'boolean') {
    return value;
  }
  return null;
}

/** 上游 `runCatching { GSON.fromJson(emotionCatalogJson, Array<String>) }.getOrDefault(emptySet())`。 */
export function parseEmotionCatalog(emotionCatalogJson: string): string[] {
  if (emotionCatalogJson.trim().length === 0) {
    return [];
  }
  try {
    const parsed = JSON.parse(emotionCatalogJson) as Object[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    const styles: string[] = [];
    for (let index = 0; index < parsed.length; index++) {
      const item: Object = parsed[index];
      if (typeof item === 'string') {
        styles.push(item);
      }
    }
    return styles;
  } catch (error) {
    return [];
  }
}

/** 上游 `copyCloudTtsEngine` 的再导出，方便调用方做不可变更新。 */
export { copyCloudTtsEngine };
