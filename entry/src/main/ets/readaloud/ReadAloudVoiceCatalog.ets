/**
 * 朗读音色目录的界面模型，逐条对齐上游：
 * - `ui/book/readaloud/player/ReadAloudPlayerContract.kt:56 ReadAloudVoiceItemUi`
 * - `ui/book/readaloud/player/ReadAloudPlayerCoordinator.kt:471-476 engineTypeLabel`
 * - `ui/book/readaloud/player/ReadAloudPlayerCoordinator.kt:565-600 isReadAloudVoiceSelected`
 * - `ui/book/readaloud/ReadAloudVoiceSheet.kt:240-258 VoiceEngineKey / VoiceEngineGroup`
 *
 * 上游把「引擎 → 音色」两级下钻的判定放在 Coordinator 里算好 `isSelected` 再交给
 * sheet 渲染；本地沿用同一分工：本文件只放纯函数与类型，Index 负责取数并计算，
 * 播放页只负责渲染。
 */

import {
  ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP, READ_ALOUD_VOICE_ENGINE_SYSTEM
} from '../model/ReadAloudVoice';
import { ReadAloudEngineSelection } from '../data/repository/ReadAloudEngineSelectionRepository';

/** 上游 `ReadAloudVoiceItemUi`（`ReadAloudPlayerContract.kt:56-66`）。 */
export interface ReadAloudVoiceItemUi {
  id: string;
  name: string;
  engineType: string;
  /** 引擎分组键的一部分：只有 system 会为空。 */
  engineId: string;
  engineName: string;
  isSelected: boolean;
  /** 引擎级条目（没有具体 speaker），在音色列表里作为该引擎的默认音色。 */
  isEngineDefault: boolean;
  /** 选中系统音色时要回传给播放器的 person 值（0 表示不是系统音色）。 */
  systemPerson: number;
}

/** 上游 `VoiceEngineKey`：`listKey` 用 `\0` 拼，避免依赖对象相等。 */
export interface ReadAloudVoiceEngineKey {
  engineType: string;
  engineId: string;
  listKey: string;
}

/** 上游 `VoiceEngineGroup`。 */
export interface ReadAloudVoiceGroupUi {
  key: ReadAloudVoiceEngineKey;
  name: string;
  voices: ReadAloudVoiceItemUi[];
}

/** 拼一个引擎分组键。 */
export function readAloudVoiceEngineKey(engineType: string, engineId: string): ReadAloudVoiceEngineKey {
  return { engineType: engineType, engineId: engineId, listKey: `${engineType}\u0000${engineId}` };
}

/**
 * 上游 `engineTypeLabel`（`ReadAloudPlayerCoordinator.kt:471-476`）：
 * system → 「系统 TTS」、http → 「HTTP TTS」、cloud → 「云端 TTS」，其余原样返回。
 */
export function readAloudEngineTypeLabel(engineType: string): string {
  if (engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
    return '系统 TTS';
  }
  if (engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
    return 'HTTP TTS';
  }
  if (engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
    return '云端 TTS';
  }
  return engineType;
}

/**
 * 一条音色是否代表当前选择，逐分支对齐上游 `isReadAloudVoiceSelected`
 * （`ReadAloudPlayerCoordinator.kt:565-600`）：
 * - 有旁白绑定（narratorVoiceId）时以绑定为准；
 * - HTTP 的 ttsEngine 只保存引擎 id，无法区分引擎内的具体 speaker，没有绑定时
 *   只让引擎级条目命中；
 * - 云端按 speaker 精确匹配；
 * - 系统按引擎判定；本地系统 TTS 没有引擎枚举能力，只有一个「系统 TTS」引擎组，
 *   组内音色用 speakerId 承载 person，因此该组内再按 person 精确匹配。
 */
export function isReadAloudVoiceSelected(
  voice: ReadAloudVoice, narratorVoiceId: string | undefined,
  selection: ReadAloudEngineSelection, currentSystemPerson: number
): boolean {
  if (narratorVoiceId !== undefined && narratorVoiceId.length > 0) {
    return narratorVoiceId === voice.id;
  }
  if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
    return voice.speakerId.length === 0 && selection.engineType === READ_ALOUD_VOICE_ENGINE_HTTP &&
      selection.engineId === voice.engineId;
  }
  if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
    return selection.engineType === voice.engineType && selection.engineId === voice.engineId &&
      selection.speakerId === voice.speakerId;
  }
  if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
    if (voice.engineId.length === 0) {
      // 引擎级条目：当前没有指定引擎时命中。
      // 本地与上游的表示法差异：上游用 `ttsEngine == null` 表示「系统 TTS 生效」，
      // 本地用空串或显式的 `engineType='system'` 两种写法（`selectReadAloudEngine` 写后者），
      // 两者都算系统生效。
      if (selection.engineType.length !== 0 && selection.engineType !== READ_ALOUD_VOICE_ENGINE_SYSTEM) {
        return false;
      }
      // 组内具体音色再按 person 精确匹配；引擎级行（speakerId 为空）本身不算选中某个音色。
      if (voice.speakerId.length === 0) {
        return true;
      }
      return Number(voice.speakerId) === currentSystemPerson;
    }
    return selection.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM && selection.engineId === voice.engineId;
  }
  return false;
}

/**
 * 把平铺音色行整理成「引擎分组 → 音色」两级结构，对齐上游
 * `ReadAloudVoiceSheet.kt:71-77` 的 `groupBy { VoiceEngineKey(engineType, engineId) }`
 * 与 `:461-472 mapVoiceItems` 的过滤与引擎显示名回填。
 *
 * `engineDisplayNames` 的来源与上游一致：引擎级条目（speakerId 为空）保存了引擎自己的
 * 显示名，用它才能在音色列表和引擎分组里显示源名称；没有就用 `engineTypeLabel`。
 */
export function groupReadAloudVoices(
  voices: ReadAloudVoice[], narratorVoiceId: string | undefined,
  selection: ReadAloudEngineSelection, currentSystemPerson: number
): ReadAloudVoiceGroupUi[] {
  const engineDisplayNames: Map<string, string> = new Map<string, string>();
  voices.forEach((voice: ReadAloudVoice): void => {
    if (voice.speakerId.length === 0 && voice.displayName.length > 0) {
      engineDisplayNames.set(`${voice.engineType}\u0000${voice.engineId}`, voice.displayName);
    }
  });
  const groups: ReadAloudVoiceGroupUi[] = [];
  const indexByKey: Map<string, number> = new Map<string, number>();
  voices.forEach((voice: ReadAloudVoice): void => {
    if (!voice.enabled || !voice.available || voice.excluded) {
      return;
    }
    const key = readAloudVoiceEngineKey(voice.engineType, voice.engineId);
    const isEngineDefault = voice.speakerId.length === 0;
    const person = voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM && voice.speakerId.length > 0
      ? Number(voice.speakerId) : 0;
    const item: ReadAloudVoiceItemUi = {
      id: voice.id,
      name: voice.displayName.length > 0 ? voice.displayName : voice.speakerId,
      engineType: voice.engineType,
      engineId: voice.engineId,
      engineName: engineDisplayNames.get(key.listKey) !== undefined
        ? engineDisplayNames.get(key.listKey) as string
        : readAloudEngineTypeLabel(voice.engineType),
      isSelected: isReadAloudVoiceSelected(voice, narratorVoiceId, selection, currentSystemPerson),
      isEngineDefault: isEngineDefault,
      systemPerson: person
    };
    const existing = indexByKey.get(key.listKey);
    if (existing === undefined) {
      indexByKey.set(key.listKey, groups.length);
      groups.push({ key: key, name: item.engineName, voices: [item] });
    } else {
      const group = groups[existing];
      if (group !== undefined) {
        group.voices.push(item);
      }
    }
  });
  return groups;
}

/** 组内第一个命中的音色；上游 `VoiceEngineGroup.selectedVoice`。 */
export function readAloudGroupSelectedVoice(group: ReadAloudVoiceGroupUi): ReadAloudVoiceItemUi | undefined {
  return group.voices.find((voice: ReadAloudVoiceItemUi): boolean => voice.isSelected);
}
