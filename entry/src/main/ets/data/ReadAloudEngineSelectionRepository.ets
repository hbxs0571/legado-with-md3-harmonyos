import { preferences } from '@kit.ArkData';
import {
  READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP, READ_ALOUD_VOICE_ENGINE_SYSTEM
} from '../model/ReadAloudVoice';

/**
 * 当前默认朗读引擎的选中态，对应上游 `ReadAloudSettings.ttsEngine` 这一列。
 *
 * 上游用一个字符串承载三套语义（`CloudTtsViewModel.kt:847-861 isDefaultEngine`）：
 * - 系统引擎：空串 = 「系统 TTS」；非空是 `{"name":..,"value":包名}` 的 JSON；
 * - HTTP 引擎：直接就是源 id 字符串；
 * - 云引擎：`{"engineType":..,"engineId":..,"speakerId":..,"displayName":..}` 的 JSON。
 *
 * 本地不用「一列三义」的写法——那是上游为兼容历史数据才保留的编码。这里拆成四个
 * 显式字段，语义等价、判定更直接；落盘仍是一个独立偏好文件，不进
 * `legado_read_aloud_settings` 的 17 键（那 17 键逐字对齐上游、参与备份互通，
 * 加键会破坏互通目标）。
 */
export interface ReadAloudEngineSelection {
  /** 引擎类型：'' 表示未选（等价上游空串 → 系统 TTS 默认）；否则三常量之一。 */
  engineType: string;
  /** 引擎 id：云引擎是 cloud_tts_engines.id，HTTP 是 httpTTS.id 的字符串，系统是包名。 */
  engineId: string;
  /** 音色标识：云引擎是 provider 音色 id，HTTP 是 tone，系统是音色名。 */
  speakerId: string;
  /** 显示名，用于「当前默认」摘要；空时由调用方按引擎名兜底。 */
  displayName: string;
}

export const EMPTY_READ_ALOUD_ENGINE_SELECTION: ReadAloudEngineSelection = {
  engineType: '', engineId: '', speakerId: '', displayName: ''
};

export class ReadAloudEngineSelectionRepository {
  private static readonly preferenceName: string = 'legado_read_aloud_engine_selection';

  static async load(context: Context): Promise<ReadAloudEngineSelection> {
    const selection: ReadAloudEngineSelection = {
      engineType: '', engineId: '', speakerId: '', displayName: ''
    };
    try {
      const store = await preferences.getPreferences(context, ReadAloudEngineSelectionRepository.preferenceName);
      selection.engineType = await store.get('engineType', '') as string;
      selection.engineId = await store.get('engineId', '') as string;
      selection.speakerId = await store.get('speakerId', '') as string;
      selection.displayName = await store.get('displayName', '') as string;
    } catch (error) {
      console.error(`朗读引擎选中态读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    return selection;
  }

  static async save(context: Context, selection: ReadAloudEngineSelection): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, ReadAloudEngineSelectionRepository.preferenceName);
      await store.put('engineType', selection.engineType);
      await store.put('engineId', selection.engineId);
      await store.put('speakerId', selection.speakerId);
      await store.put('displayName', selection.displayName);
      await store.flush();
    } catch (error) {
      console.error(`朗读引擎选中态写入失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 判定某引擎是否为当前默认，逐分支对齐上游 `isDefaultEngine`：
   * - 系统引擎：engineId 为空时看 engineType 是否也为空；非空时比 engineId；
   * - HTTP / 云引擎：比 engineType 与 engineId 两个字段。
   */
  static matches(selection: ReadAloudEngineSelection, engineType: string, engineId: string): boolean {
    if (engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      if (engineId.length === 0) {
        return selection.engineType.length === 0;
      }
      return selection.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM && selection.engineId === engineId;
    }
    if (engineType === READ_ALOUD_VOICE_ENGINE_HTTP || engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      return selection.engineType === engineType && selection.engineId === engineId;
    }
    return false;
  }
}
