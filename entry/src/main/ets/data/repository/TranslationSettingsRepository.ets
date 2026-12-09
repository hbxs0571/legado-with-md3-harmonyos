import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { TranslationSettings } from '../../domain/model/settings/TranslationSettings';
import { PROVIDER_APP_AI, PROVIDER_GOOGLE, PROVIDER_OPENAI } from '../../domain/model/TranslationConstants';

/**
 * 翻译设置（对应上游 `FeatureSettingsRepositories.kt:117-132` 的
 * `TranslationSettingsRepository` 与同文件 `toTranslationSettings` / `toPrefMap`）。
 *
 * 一处上游特有语义：`llmProvider` 存的是 `openai` 时归一成 `app_ai`
 * （`toTranslationSettings` 里的 `when (compatDsString(PreferKey.llmProvider))`），
 * 因为旧的「OpenAI 直连」已经并入「应用 AI 接口」。
 */

const KEY_PROVIDER: string = 'llmProvider';
const KEY_TARGET_LANGUAGE: string = 'llmTargetLanguage';
const KEY_MAX_CHARS_PER_CHUNK: string = 'llmMaxCharsPerChunk';
const KEY_CONCURRENT_CHUNKS: string = 'llmConcurrentChunks';
const KEY_RETRY_COUNT: string = 'llmRetryCount';

export function defaultTranslationSettings(): TranslationSettings {
  return {
    provider: PROVIDER_GOOGLE,
    targetLanguage: 'zh',
    maxCharsPerChunk: 10000,
    concurrentChunks: 1,
    retryCount: 2
  };
}

/** 上游 `Preferences.toTranslationSettings()` 的等价物。 */
export function translationSettingsFromValues(values: Map<string, SettingsValue>): TranslationSettings {
  const defaults = defaultTranslationSettings();
  const rawProvider = AppSettingsStore.readNullableString(values, KEY_PROVIDER);
  const provider = rawProvider === PROVIDER_OPENAI
    ? PROVIDER_APP_AI
    : (rawProvider !== undefined ? rawProvider : (defaults.provider as string));
  return {
    provider: provider,
    targetLanguage: AppSettingsStore.readString(values, KEY_TARGET_LANGUAGE, defaults.targetLanguage as string),
    maxCharsPerChunk: AppSettingsStore.readInt(values, KEY_MAX_CHARS_PER_CHUNK, defaults.maxCharsPerChunk as number),
    concurrentChunks: AppSettingsStore.readInt(values, KEY_CONCURRENT_CHUNKS, defaults.concurrentChunks as number),
    retryCount: AppSettingsStore.readInt(values, KEY_RETRY_COUNT, defaults.retryCount as number)
  };
}

/** 上游 `TranslationSettings.toPrefMap()` 的等价物。 */
export function translationSettingsToValues(settings: TranslationSettings): Map<string, SettingsValue> {
  const defaults = defaultTranslationSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  values.set(KEY_PROVIDER, settings.provider ?? (defaults.provider as string));
  values.set(KEY_TARGET_LANGUAGE, settings.targetLanguage ?? (defaults.targetLanguage as string));
  values.set(KEY_MAX_CHARS_PER_CHUNK, settings.maxCharsPerChunk ?? (defaults.maxCharsPerChunk as number));
  values.set(KEY_CONCURRENT_CHUNKS, settings.concurrentChunks ?? (defaults.concurrentChunks as number));
  values.set(KEY_RETRY_COUNT, settings.retryCount ?? (defaults.retryCount as number));
  return values;
}

export class TranslationSettingsRepository {
  current(): TranslationSettings {
    return translationSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<TranslationSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  async update(
    context: Context,
    transform: (value: TranslationSettings) => TranslationSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = translationSettingsFromValues(values);
      return translationSettingsToValues(transform(current));
    });
  }
}
