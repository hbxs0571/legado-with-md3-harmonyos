/**
 * 朗读会话状态，逐条对齐上游 `domain/model/readaloud/ReadAloudSessionState.kt`。
 *
 * 上游这个状态是**进程内**的（`model/ReadAloudSessionStore.kt` 用 StateFlow 持有，
 * 不落盘），用来回答三个问题：现在播没播、播到哪、定时器还剩多少。
 * 「跟随朗读位置」那个标志也在里面——用户手动翻页后置假，回到朗读位置或开新会话时恢复。
 */

import { ReadAloudPlaybackInfo, defaultReadAloudPlaybackInfo } from './ReadAloudPlaybackQueue';

/** 上游 `ReadAloudSessionStatus`：会话三态。 */
export type ReadAloudSessionStatus = 'idle' | 'playing' | 'paused';

/** 上游 `ReadAloudSessionStatus.Idle`。 */
export const READ_ALOUD_SESSION_IDLE: ReadAloudSessionStatus = 'idle';
/** 上游 `ReadAloudSessionStatus.Playing`。 */
export const READ_ALOUD_SESSION_PLAYING: ReadAloudSessionStatus = 'playing';
/** 上游 `ReadAloudSessionStatus.Paused`。 */
export const READ_ALOUD_SESSION_PAUSED: ReadAloudSessionStatus = 'paused';

/** 上游 `ReadAloudSessionState`。 */
export interface ReadAloudSessionState {
  status: ReadAloudSessionStatus;
  playback: ReadAloudPlaybackInfo;
  /** 定时器剩余分钟数，0 表示未设。 */
  timerMinutes: number;
  /** 定时器剩余章数，0 表示未设。 */
  timerChapters: number;
  /** 朗读位置是否跟随当前显示页；手动翻页后脱离，回到朗读位置或新会话时恢复。 */
  followReadAloudPosition: boolean;
}

/** 上游 `ReadAloudSessionState()` 的默认值。 */
export function defaultReadAloudSessionState(): ReadAloudSessionState {
  return {
    status: READ_ALOUD_SESSION_IDLE,
    playback: defaultReadAloudPlaybackInfo(),
    timerMinutes: 0,
    timerChapters: 0,
    followReadAloudPosition: true
  };
}

/** 上游 `ReadAloudSessionState.copy`（ArkTS 无可空命名参数，逐字段显式覆盖）。 */
export function copyReadAloudSessionState(state: ReadAloudSessionState): ReadAloudSessionState {
  return {
    status: state.status,
    playback: state.playback,
    timerMinutes: state.timerMinutes,
    timerChapters: state.timerChapters,
    followReadAloudPosition: state.followReadAloudPosition
  };
}
