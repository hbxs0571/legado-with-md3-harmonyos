/**
 * 「我的」二级页路由枚举。
 *
 * 对齐上游 `app/src/main/java/io/legado/app/ui/main/ProfileRoute.kt`。
 */

export enum ProfileRoute {
  BOOK_SOURCE_MANAGE = 'bookSourceManage',
  /** P5 书源编辑页（新建与编辑共用）。 */
  BOOK_SOURCE_EDIT = 'bookSourceEdit',
  REPLACE_RULES = 'replaceRules',
  REPLACE_RULE_EDIT = 'replaceRuleEdit',
  TXT_TOC_RULES = 'txtTocRules',
  /** 目录规则预览页：挑一条规则看它能切出多少章，选中后直接应用到当前书。 */
  TXT_TOC_RULE_PREVIEW = 'txtTocRulePreview',
  DICTIONARY_RULES = 'dictionaryRules',
  HIGHLIGHT_TAG_RULES = 'highlightTagRules',
  AI_CHAT = 'aiChat',
  APP_SETTINGS = 'appSettings',
  APP_THEME_SETTINGS = 'appThemeSettings',
  APP_CUSTOM_THEME = 'appCustomTheme',
  APP_THEME_MANAGE = 'appThemeManage',
  APP_OTHER_SETTINGS = 'appOtherSettings',
  APP_READ_SETTINGS = 'appReadSettings',
  APP_ALOUD_SETTINGS = 'appAloudSettings',
  /** 批8：朗读引擎与音色页（HTTP TTS 源与音色目录管理）。 */
  ALOUD_ENGINE = 'aloudEngine',
  /** 朗读缓存管理页（上游 MainRouteTtsCache -> TtsCacheRouteScreen）。 */
  TTS_CACHE = 'ttsCache',
  /** 多角色识别页（上游 MultiRouteMultiRoleRecognition -> MultiRoleRecognitionRouteScreen）。 */
  MULTI_ROLE_RECOGNITION = 'multiRoleRecognition',
  /** 朗读胶囊设置页（上游 CastCapsuleStyleRouteScreen）。 */
  CAST_CAPSULE_STYLE = 'castCapsuleStyle',
  /** 角色声音池页（上游 MainRouteVoicePool -> VoicePoolRouteScreen）。 */
  VOICE_POOL = 'voicePool',
  /** 背景音乐池页（上游 MainRouteBgmPool -> BgmPoolRouteScreen）。 */
  BGM_POOL = 'bgmPool',
  /** 变声器页（上游 MainRouteVoiceEffect -> VoiceEffectRouteScreen）。 */
  VOICE_EFFECT = 'voiceEffect',
  /** 正则角色管理页（上游 MainRouteRegexCast -> RegexCastRuleRouteScreen）。 */
  REGEX_CAST = 'regexCast',
  /** 人物配音页（上游 MainRouteBookVoiceCasting -> BookVoiceCastingScreen）。 */
  BOOK_VOICE_CASTING = 'bookVoiceCasting',
  APP_COVER_SETTINGS = 'appCoverSettings',
  /** 封面相册管理页（上游 `MainRouteSettingsCoverAlbums` -> `CoverAlbumManageRouteScreen`）。 */
  COVER_ALBUMS = 'coverAlbums',
  APP_DOWNLOAD_CACHE_SETTINGS = 'appDownloadCacheSettings',
  APP_BACKUP_SETTINGS = 'appBackupSettings',
  APP_AI_SETTINGS = 'appAiSettings',
  /** AI 服务商配置页（上游 AiProviderEditRouteScreen）。 */
  AI_PROVIDER_EDIT = 'aiProviderEdit',
  /** AI 模型配置页（上游 `MainRouteSettingsAiModelEdit` -> `AiModelEditRouteScreen`）。 */
  AI_MODEL_EDIT = 'aiModelEdit',
  /** 章节摘要配置页（上游 MainRouteAiSummaryConfig -> AiSummaryConfigRouteScreen）。 */
  APP_AI_SUMMARY_CONFIG = 'appAiSummaryConfig',
  /** AI 提示词设置页（上游 MainRouteSettingsAiPrompt -> AiPromptConfigRouteScreen）。 */
  APP_AI_PROMPT_CONFIG = 'appAiPromptConfig',
  APP_TRANSLATION_SETTINGS = 'appTranslationSettings',
  APP_PRIVACY_SETTINGS = 'appPrivacySettings',
  APP_LAB_SETTINGS = 'appLabSettings',
  ALL_BOOKMARKS = 'allBookmarks',
  READ_RECORDS = 'readRecords',
  /** 阅读记录总览页：跨书统计、排行、热力图、读书日历。 */
  READ_RECORD_OVERVIEW = 'readRecordOverview',
  CACHE_MANAGEMENT = 'cacheManagement',
  BOOKSHELF_MANAGE = 'bookshelfManage',
  FILE_MANAGER = 'fileManager',
  PRIVACY_NOTICE = 'privacyNotice',
  OPEN_SOURCE_LICENSE = 'openSourceLicense',
  ABOUT = 'about'
}
