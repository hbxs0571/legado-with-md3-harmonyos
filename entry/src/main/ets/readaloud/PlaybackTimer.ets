/**
 * 播放定时模型，对应上游 `domain/model/PlaybackTimer.kt`（全文 27 行）。
 *
 * 上游是一个纯函数的 object，只做三件事：把分钟数收敛到 0..180、按 10 分钟步进
 * 循环、把剩余章数收敛到 0..50 并在换章时递减。两处调用方（朗读服务的
 * `applyPersistedTimer` 与定时 Sheet 的滑杆）都依赖同一套边界，所以这里照抄常量，
 * 不在调用点各写一遍。
 */
export class PlaybackTimer {
  /** 分钟定时下限；0 表示未开启。 */
  static readonly MIN_MINUTES: number = 0;
  /** 分钟定时上限。 */
  static readonly MAX_MINUTES: number = 180;
  /** 「加一次定时」的步进值。 */
  private static readonly INCREMENT_MINUTES: number = 10;
  /** 章节定时上限；0 表示未开启。 */
  static readonly MAX_CHAPTERS: number = 50;

  /** 把分钟数收敛到 [MIN_MINUTES, MAX_MINUTES]。 */
  static normalize(minutes: number): number {
    return Math.max(PlaybackTimer.MIN_MINUTES, Math.min(PlaybackTimer.MAX_MINUTES, Math.trunc(minutes)));
  }

  /** 加一次步进；已到上限时回到 0（上游同口径的循环）。 */
  static addIncrement(minutes: number): number {
    const normalized: number = PlaybackTimer.normalize(minutes);
    if (normalized === PlaybackTimer.MAX_MINUTES) {
      return PlaybackTimer.MIN_MINUTES;
    }
    return Math.min(PlaybackTimer.MAX_MINUTES, normalized + PlaybackTimer.INCREMENT_MINUTES);
  }

  /** 剩余章数收敛到 0..MAX_CHAPTERS；0 表示未开启。 */
  static normalizeChapters(chapters: number): number {
    return Math.max(0, Math.min(PlaybackTimer.MAX_CHAPTERS, Math.trunc(chapters)));
  }

  /** 递减剩余章数；已为 0 时保持 0，不会变成负数。 */
  static consumeChapter(chapters: number): number {
    return Math.max(0, chapters - 1);
  }
}

/** 语速档位下限，对应上游 `ReadAloudPlayerCoordinator.kt:551`。 */
export const READ_ALOUD_SPEED_MIN: number = 0;
/** 语速档位上限，对应上游 `ReadAloudPlayerCoordinator.kt:552`。 */
export const READ_ALOUD_SPEED_MAX: number = 80;
/** 未显式设置时的默认档位，对应上游 `ReadAloudSettings.ttsSpeechRate = 5`。 */
export const READ_ALOUD_SPEED_DEFAULT: number = 5;

/** 语速档位收敛，对应上游 `ReadAloudPlayerCoordinator.kt:554 coerceReadAloudSpeed`。 */
export function coerceReadAloudSpeed(value: number): number {
  return Math.max(READ_ALOUD_SPEED_MIN, Math.min(READ_ALOUD_SPEED_MAX, Math.trunc(value)));
}

/**
 * 语速档位 → 显示倍率，对应上游 `ReadAloudPlayerCoordinator.kt:558-566
 * formatReadAloudSpeedLabel`：`display = (speed + 5) / 10`，整数补 `.0`，否则一位小数。
 * 5 → "1.0"、10 → "1.5"、15 → "2.0"。
 */
export function formatReadAloudSpeedLabel(speed: number): string {
  const display: number = (speed + 5) / 10;
  if (display === Math.round(display)) {
    return `${Math.round(display)}.0`;
  }
  return display.toFixed(1);
}

/**
 * 语速档位 → AVPlayer 实际播放倍率。
 *
 * 上游 `service/HttpReadAloudService.kt:137-145` 把档位换算成 `(speechRatePlay + 5) / 10f`
 * 交给合成链路；本地 HTTP 源播的是合成好的音频文件，倍率要作用在 AVPlayer 上，
 * 所以同一个换算结果喂给 `setPlaybackRate`。
 */
export function readAloudPlaybackRate(speed: number): number {
  const rate: number = (coerceReadAloudSpeed(speed) + 5) / 10;
  // AVPlayer.setPlaybackRate 的取值范围是 [0.125, 8.0]，越界会抛 5400108。
  return Math.max(0.125, Math.min(8, rate));
}
