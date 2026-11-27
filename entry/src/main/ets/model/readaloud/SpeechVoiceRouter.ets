/**
 * 朗读音色路由，逐条对齐上游 `domain/model/readaloud/SpeechVoiceRouter.kt`。
 *
 * 上游解决的问题：一个 cue 上可能挂着「指定音色 + 若干回退音色」，而当前后端
 * （系统 TTS / HTTP 源 / 云引擎）只能执行其中一部分。路由就按「后端能执行哪些
 * engineType」过滤候选，挑第一个能跑的；一个都不剩时合成一个默认音色兜底，
 * 并把 `usedFallback` 置真让上层知道「这不是书里指定的那个声音」。
 */

import { ReadAloudVoice } from '../ReadAloudVoice';
import { ReadAloudPlaybackCue } from './ReadAloudPlaybackQueue';

/** 上游 `SpeechEngineRoute`：默认引擎路由（engineType + engineId + speakerId）。 */
export interface SpeechEngineRoute {
  engineType: string;
  engineId: string;
  speakerId: string;
}

/** 上游 `SpeechEngineRoute(engineType, engineId)`：speakerId 默认空串。 */
export function speechEngineRoute(engineType: string, engineId: string): SpeechEngineRoute {
  return { engineType: engineType, engineId: engineId, speakerId: '' };
}

/** 上游 `RoutedSpeechVoice`：路由结果。 */
export interface RoutedSpeechVoice {
  voice: ReadAloudVoice | null;
  /** 选中的不是 cue 原本指定的那个音色时为真（含「完全没选中、用默认兜底」）。 */
  usedFallback: boolean;
}

/**
 * 上游 `SpeechVoiceRouter.route`。
 *
 * 候选集 = `[cue.voice] + cue.fallbackVoices` 去空 → 过滤 `enabled && available && !excluded
 * && engineType 在后端支持集里` → 按 id 去重；取第一个 `isExecutable` 为真的。
 * 全不中时造一个 `id = "runtime-default:type:id:speaker"` 的临时音色，
 * `displayName` 空、`managedBy = 'user'`、`usedFallback = true`。
 *
 * `isExecutable` 缺省视为「都能跑」，与上游 `{ true }` 一致。
 */
export function routeSpeechVoice(cue: ReadAloudPlaybackCue, supportedEngineTypes: string[],
  defaultRoute: SpeechEngineRoute,
  isExecutable?: (voice: ReadAloudVoice) => boolean): RoutedSpeechVoice {
  const candidates: ReadAloudVoice[] = [];
  const seen: Set<string> = new Set<string>();
  const collect = (voice: ReadAloudVoice | null): void => {
    if (voice === null) {
      return;
    }
    if (!voice.enabled || !voice.available || voice.excluded) {
      return;
    }
    if (supportedEngineTypes.indexOf(voice.engineType) < 0) {
      return;
    }
    if (seen.has(voice.id)) {
      return;
    }
    seen.add(voice.id);
    candidates.push(voice);
  };
  collect(cue.voice);
  for (let index = 0; index < cue.fallbackVoices.length; index++) {
    const voice = cue.fallbackVoices[index];
    if (voice !== undefined) {
      collect(voice);
    }
  }
  for (let index = 0; index < candidates.length; index++) {
    const voice = candidates[index];
    if (voice === undefined) {
      continue;
    }
    if (isExecutable === undefined || isExecutable(voice)) {
      const original = cue.voice;
      return {
        voice: voice,
        usedFallback: original === null || original.id !== voice.id
      };
    }
  }
  return {
    voice: runtimeDefaultVoice(defaultRoute),
    usedFallback: true
  };
}

/**
 * 上游兜底音色：`id = "runtime-default:${engineType}:${engineId}:${speakerId}"`。
 * 它不是数据库里的行，只在内存里活一次播放，因此 `createdAt`/`updatedAt` 取 0。
 */
function runtimeDefaultVoice(route: SpeechEngineRoute): ReadAloudVoice {
  return {
    id: `runtime-default:${route.engineType}:${route.engineId}:${route.speakerId}`,
    engineType: route.engineType,
    engineId: route.engineId,
    speakerId: route.speakerId,
    displayName: '',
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
