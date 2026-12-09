import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { ReadAloudBgMode, CoverRatio } from '../../domain/contract/AudioPlayContract';

/**
 * 有声书播放页的两个外观设置（对应上游 `constant/PreferKey.kt:185-186`）。
 *
 * 上游没有为这两个键建 Repository——`AudioPlayViewModel` 直接
 * `AppConfigStore.observeInt(PreferKey.audioPlayBgMode)` 读、`AppConfigStore.putInt(...)` 写。
 * 本地 `AppSettingsStore` 没有单键写入入口（只有 `update(transform)`），
 * 所以按 `HomepageSettingsRepository` 的形状补一层薄封装，让调用点保持
 * 「读一个值 / 写一个值」的简单语义，而不是每处都拼 Map。
 *
 * 键名照抄上游：`audioPlayBgMode`、`audioPlayCoverRatio`。
 * 默认值也照抄上游：`readBgMode()` 未设置时回退 `ReadAloudBgMode.Blur`；
 * `toUiState` 未设置时回退 `CoverRatio.Unrestricted`。
 */

export const KEY_AUDIO_PLAY_BG_MODE: string = 'audioPlayBgMode';
export const KEY_AUDIO_PLAY_COVER_RATIO: string = 'audioPlayCoverRatio';

export class AudioPlaySettingsRepository {
  /** 上游 `AudioPlayViewModel.kt:290 readBgMode()`：`compatDsInt(audioPlayBgMode) ?: ReadAloudBgMode.Blur`。 */
  currentBgMode(): ReadAloudBgMode {
    const value = AppSettingsStore.readInt(AppSettingsStore.current(), KEY_AUDIO_PLAY_BG_MODE, -1);
    if (value < 0 || value > 3) {
      return ReadAloudBgMode.Blur;
    }
    return value as ReadAloudBgMode;
  }

  /** 上游 `AudioPlayViewModel.kt:317 toUiState` 的 `compatDsInt(audioPlayCoverRatio) ?: CoverRatio.Unrestricted`。 */
  currentCoverRatio(): CoverRatio {
    const value = AppSettingsStore.readInt(AppSettingsStore.current(), KEY_AUDIO_PLAY_COVER_RATIO, -1);
    if (value < 0 || value > 3) {
      return CoverRatio.Unrestricted;
    }
    return value as CoverRatio;
  }

  async load(context: Context): Promise<void> {
    await AppSettingsStore.load(context);
  }

  /** 上游 `cycleBgMode()` 里的 `AppConfigStore.putInt(PreferKey.audioPlayBgMode, next.ordinal)`。 */
  async setBgMode(context: Context, mode: ReadAloudBgMode): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      values.set(KEY_AUDIO_PLAY_BG_MODE, mode as number);
      return values;
    });
  }

  /** 上游 `SetCoverRatio` 里的 `AppConfigStore.putInt(PreferKey.audioPlayCoverRatio, value)`。 */
  async setCoverRatio(context: Context, ratio: CoverRatio): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      values.set(KEY_AUDIO_PLAY_COVER_RATIO, ratio as number);
      return values;
    });
  }
}
