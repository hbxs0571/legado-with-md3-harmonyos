// 翻译相关的常量，对齐上游 `domain/model/TranslationConstants.kt`。
//
// 上游是 object 常量集合：服务商标识、温度边界、目标语言表，以及翻译提示词与输出格式两段
// 长文本。提示词是「要求模型分两段输出」的协议的一部分——`[dictionary]` 与 `[result]`
// 两个标记同时被 `TranslationResultPreviewParser` 识别，改动必须两处同步。
export const PROVIDER_OPENAI: string = 'openai';
export const PROVIDER_APP_AI: string = 'app_ai';
export const PROVIDER_GOOGLE: string = 'google';

export const MIN_TEMPERATURE: number = 0;
export const MAX_TEMPERATURE: number = 2;
export const DEFAULT_TEMPERATURE: number = 0.7;

/** 上游 `providerDisplayNames`，与 `providerValues` 一一对应（同下标）。 */
export const PROVIDER_DISPLAY_NAMES: string[] = ['Google Translate', '应用 AI 接口'];

/** 上游 `providerValues`。 */
export const PROVIDER_VALUES: string[] = [PROVIDER_GOOGLE, PROVIDER_APP_AI];

/** 目标语言一项：`code` 是存储值，`label` 是下拉里显示的名字（上游 `Pair`）。 */
export interface TranslationTargetLanguage {
  code: string;
  label: string;
}

/** 上游 `targetLanguages`，顺序与文案逐条照抄。 */
export const TARGET_LANGUAGES: TranslationTargetLanguage[] = [
  { code: 'zh', label: '简体中文' },
  { code: 'en', label: 'English' },
  { code: 'ja', label: '日本語' },
  { code: 'ko', label: '한국어' },
  { code: 'fr', label: 'Français' },
  { code: 'de', label: 'Deutsch' },
  { code: 'es', label: 'Español' },
  { code: 'ru', label: 'Русский' },
  { code: 'ar', label: 'العربية' }
];

/** 上游 `DEFAULT_PROMPT`：翻译任务的系统提示词（原文英文，逐字照抄）。 */
export const DEFAULT_PROMPT: string =
  'You are a professional literary translator, please translate according to the following requirements:\n' +
    '\n' +
    '1. Keep the original paragraph count and order unchanged\n' +
    '2. Maintain the literary style and tone of the original text\n' +
    '3. Do not summarize, condense, or omit any content\n' +
    '4. Only output the translation result, do not add comments or explanations\n' +
    '5. Keep name consistency across abbreviations/nicknames (e.g., Alexander → Alex → same name). ' +
    'Add nickname mapping to dictionary.\n' +
    '\n';

/**
 * 上游 `OUTPUT_FORMAT`：要求模型把输出拆成 `[dictionary]` 与 `[result]` 两段。
 *
 * 两个标记的大小写与方括号形式不能改——`TranslationResultPreviewParser` 用
 * `[result]` 定位正文起点，`data/TranslationRepository` 用 `[dictionary]` 切词典段。
 */
export const OUTPUT_FORMAT: string = 'Output is divided into two parts:\n' +
  '\n' +
  '**New** proper nouns, place names that need to be recorded for context, and the translation result.\n' +
  '\n' +
  'Only select the most common and important terms (max 10) to include in the dictionary.\n' +
  '\n' +
  'Output format as follows, IMPORTANT, **dictionary** part must begin with english word ' +
  '**[dictionary]**, MUST NOT start with any other words. **result** part must begin with english ' +
  'word **[result]**,  MUST NOT start with any other words:\n' +
  '<example>\n' +
  '[dictionary]\n' +
  'Jack -> 杰克\n' +
  'Harry Port -> 哈利波特\n' +
  '\n' +
  '[result]\n' +
  '...\n' +
  '</example>\n' +
  '    ';
