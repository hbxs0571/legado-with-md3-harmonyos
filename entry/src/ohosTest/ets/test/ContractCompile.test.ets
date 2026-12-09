import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { hasAppContext, setAppContext } from '../../../main/ets/di/AppContext';
import {
  LabConfigEffect, LabConfigUiState,
  emptyLabConfigUiState, labConfigIntentSetEnabled, labConfigIntentSetEInkDisplay,
  labConfigIntentExportPageEstimateDiagnostics, labConfigEffectSharePageEstimateDiagnostics
} from '../../../main/ets/domain/contract/LabConfigContract';
import { LabConfigViewModel } from '../../../main/ets/viewmodel/LabConfigViewModel';
import {
  LocalPageEstimateMetrics, pageEstimateCalibrationDefault, pageEstimateCompleted
} from '../../../main/ets/reader/PageEstimateMetrics';
import {
  TranslationConfigUiState,
  emptyTranslationConfigUiState, translationConfigIntentSetProvider,
  translationConfigIntentSetTargetLanguage, translationConfigIntentSetMaxCharsPerChunk
} from '../../../main/ets/domain/contract/TranslationConfigContract';
import { TranslationConfigViewModel } from '../../../main/ets/viewmodel/TranslationConfigViewModel';
import {
  ServersEffect, emptyServersUiState, serversEffectDeleted, serversEffectMessage, serversIntentDelete
} from '../../../main/ets/domain/contract/ServersContract';
import { ServersViewModel } from '../../../main/ets/viewmodel/ServersViewModel';
import {
  ServerConfigEffect, emptyServerConfigUiState, serverConfigEffectMessage, serverConfigEffectSaved,
  serverConfigIntentInit, serverConfigIntentSave
} from '../../../main/ets/domain/contract/ServerConfigContract';
import { ServerConfigViewModel } from '../../../main/ets/viewmodel/ServerConfigViewModel';
import {
  FileManageEffect, FileManageUiState, ManagedFileEntry,
  emptyFileManageUiState, fileManageEffectMessage,
  fileManageIntentUpFiles, fileManageIntentDelete, fileManageIntentEnterDir,
  fileManageIntentBackToParent, fileManageIntentBackToRoot
} from '../../../main/ets/domain/contract/FileManageContract';
import { FileManageViewModel } from '../../../main/ets/viewmodel/FileManageViewModel';
import {
  MultiRoleRecognitionEffect, MultiRoleRecognitionUiState, castErrorText,
  emptyMultiRoleRecognitionUiState, multiRoleEffectRejected, multiRoleEffectSaved,
  multiRoleIntentReset, multiRoleIntentSetSymbol
} from '../../../main/ets/domain/contract/MultiRoleRecognitionContract';
import {
  MultiRoleRecognitionViewModel, castSymbolFieldOf
} from '../../../main/ets/viewmodel/MultiRoleRecognitionViewModel';
import { CastSyntaxStore, defaultCastSyntaxConfig } from '../../../main/ets/data/repository/CastSyntaxStore';
import { fileIo } from '@kit.CoreFileKit';
import { Server } from '../../../main/ets/model/Server';
import { ServerDao } from '../../../main/ets/data/dao/ServerDao';
import { emptyMarkingUiState } from '../../../main/ets/domain/contract/MarkingContract';
import { emptyContentEditUiState } from '../../../main/ets/domain/contract/ReadContentEditContract';
import { emptyHighlightRuleConfigUiState } from '../../../main/ets/domain/contract/ReadHighlightRuleContract';
import {
  emptyDownloadCacheConfigUiState, downloadCacheIntentSetThreadCount,
  DownloadCacheConfigDialog, DownloadCacheConfigEffect, DownloadCacheConfigUiState,
  downloadCacheIntentSetCacheBookThreadCount, downloadCacheIntentSetPreDownloadNum,
  downloadCacheIntentSetUserAgent, downloadCacheIntentShowDialog,
  downloadCacheIntentDismissDialog, downloadCacheIntentConfirmDialog,
  DOWNLOAD_CACHE_COVER_CLEARED, downloadCacheEffectMessage
} from '../../../main/ets/domain/contract/DownloadCacheConfigContract';
import { DownloadCacheConfigViewModel } from '../../../main/ets/viewmodel/DownloadCacheConfigViewModel';
import {
  PrivateReadGateEffect, PrivateReadGateUiState,
  emptyPrivateReadGateUiState, privateReadGateIsLocked, privateReadGateTarget,
  privateReadGateIntentResolve, privateReadGateIntentSubmitPassword,
  privateReadGateIntentOpenLocalPasswordSettings, privateReadGateIntentRevokeGrant,
  privateReadGateEffectShowMessage, privateReadGateEffectNavigateToLocalPasswordSettings,
  PRIVATE_UNLOCK_PASSWORD_ERROR
} from '../../../main/ets/domain/contract/PrivateReadGateContract';
import { PrivateReadGateViewModel } from '../../../main/ets/viewmodel/PrivateReadGateViewModel';
import {
  PrivateAccessState, PrivateBiometricStatus, PrivateBookFacts,
  PrivateUnlockBookTarget, PrivateUnlockScope, PrivateUnlockTarget
} from '../../../main/ets/domain/model/PrivateAccess';
import { PrivateAccessSettings, defaultPrivateAccessSettings }
  from '../../../main/ets/domain/model/settings/PrivateAccessSettings';
import { PrivateAccessGateway } from '../../../main/ets/domain/gateway/PrivateAccessGateway';
import { PrivateContentGateway } from '../../../main/ets/domain/gateway/PrivateContentGateway';
import { DownloadCacheSettings } from '../../../main/ets/domain/model/settings/DownloadCacheSettings';
import { DownloadCacheSettingsGateway } from '../../../main/ets/domain/gateway/DownloadCacheSettingsGateway';
import { ClearBookCacheUseCase } from '../../../main/ets/domain/usecase/ClearBookCacheUseCase';
import { ShrinkDatabaseUseCase } from '../../../main/ets/domain/usecase/ShrinkDatabaseUseCase';
import { BookCacheCleanupGateway } from '../../../main/ets/domain/gateway/BookCacheCleanupGateway';
import { DatabaseMaintenanceGateway } from '../../../main/ets/domain/gateway/DatabaseMaintenanceGateway';
import {
  AiSummaryConfigEffect, AiSummaryConfigUiState,
  aiSummaryConfigIntentCloseDialog, aiSummaryConfigIntentOpenPromptDialog,
  aiSummaryConfigIntentResetPrompt, aiSummaryConfigIntentSave,
  aiSummaryConfigIntentUpdateDialogPrompt, aiSummaryConfigIntentUpdateMaxOutputTokens,
  aiSummaryConfigIntentUpdatePrompt, aiSummaryConfigIntentUpdateTemperature,
  emptyAiSummaryConfigUiState
} from '../../../main/ets/domain/contract/AiSummaryConfigContract';
import { AiSummaryConfigViewModel } from '../../../main/ets/viewmodel/AiSummaryConfigViewModel';
import { AI_PROMPT_DEFAULT_CHAPTER_SUMMARY, AI_TASK_SUMMARIZE_CHAPTER } from '../../../main/ets/model/AiGeneration';
import {
  emptyRssSourceDebugUiState, rssSourceDebugIntentSetQuery, RssSourceDebugTarget,
  rssSourceDebugIntentLoad, rssSourceDebugIntentStart, rssSourceDebugIntentStop,
  RssSourceDebugEffect
} from '../../../main/ets/domain/contract/RssSourceDebugContract';
import { RssSourceDebugViewModel } from '../../../main/ets/viewmodel/RssSourceDebugViewModel';
import { RssSourceSortUrls } from '../../../main/ets/bookSource/RssSourceSortUrls';
import { RssSource } from '../../../main/ets/model/RssSource';
import { RssSourceDao } from '../../../main/ets/data/dao/RssSourceDao';
import {
  emptyDictUiState, dictIntentLoad, emptyDictPageUiState
} from '../../../main/ets/domain/contract/DictContract';
import {
  emptyAiPromptConfigUiState, aiPromptConfigIntentSavePrompt
} from '../../../main/ets/domain/contract/AiPromptConfigContract';
import {
  emptyReplaceEditUiState, replaceEditIntentSave, ActiveField
} from '../../../main/ets/domain/contract/ReplaceEditContract';
import {
  interactionStateDefault, importStateIdle, IMPORT_STATE_IDLE,
  IMPORT_STATE_SUCCESS, IMPORT_STATE_ERROR, BaseImportUiState
} from '../../../main/ets/domain/contract/UiStateBasics';
import {
  emptyAboutUiState, aboutIntentCheckUpdate, aboutIntentDismissSheet, aboutIntentOpenUrl,
  aboutIntentStartDownload, aboutSheetUpdate, aboutEffectOpenUrl, UpdateMode
} from '../../../main/ets/domain/contract/AboutContract';
import {
  emptyAiChatUiState, aiChatIntentNewConversation, aiChatEffectShowMessage
} from '../../../main/ets/domain/contract/AiChatContract';
import {
  emptyCharacterListUiState, characterListIntentAddCharacter
} from '../../../main/ets/domain/contract/BookCharacterListContract';
import {
  emptyEventListUiState, eventListIntentAddEvent, emptyEventDetailUiState,
  eventDetailIntentSave, EventListEffect, EventListUiState, eventListIntentOpenEvent
} from '../../../main/ets/domain/contract/BookEventListContract';
import { BookEventListViewModel } from '../../../main/ets/viewmodel/BookEventListViewModel';
import { BookKnowledgeRepository } from '../../../main/ets/data/repository/BookKnowledgeRepository';
import {
  emptyKnowledgeListUiState, knowledgeListIntentAddEntry, knowledgeListIntentSetTypeFilter,
  knowledgeListIntentOpenEntry, KnowledgeListEffect, KnowledgeListUiState,
  emptyKnowledgeDetailUiState, knowledgeDetailIntentSave
} from '../../../main/ets/domain/contract/BookKnowledgeListContract';
import { BookKnowledgeListViewModel } from '../../../main/ets/viewmodel/BookKnowledgeListViewModel';
import {
  emptyCharacterDetailUiState, characterDetailIntentSave,
  emptyCharacterNetworkUiState, characterNetworkIntentAddRelation
} from '../../../main/ets/domain/contract/BookKnowledgeContract';
import {
  emptyOnboardingUiState, onboardingIntentNext, onboardingEffectNavigateHome,
  onboardingIntentUpdateWebDavUrl, onboardingIntentSelectTheme, onboardingEffectShowToast,
  OnboardingIntent
} from '../../../main/ets/domain/contract/OnboardingContract';
import {
  emptyVoiceEffectUiState, voiceEffectIntentRefresh, voiceEffectEffectOpenImporter,
  voiceEffectIntentShowCreate, voiceEffectIntentShowEdit, voiceEffectIntentDismissEdit,
  voiceEffectIntentSave, voiceEffectIntentToggle, voiceEffectIntentShowDelete,
  voiceEffectIntentDismissDelete, voiceEffectIntentDelete, voiceEffectIntentRestoreBuiltins,
  voiceEffectIntentShowIoSheet, voiceEffectIntentDismissIoSheet, voiceEffectIntentOpenImporter,
  voiceEffectIntentRequestExporter, voiceEffectIntentImportFrom, voiceEffectIntentExportTo,
  VoiceEffectEffect, VoiceEffectUiState, VoiceEffectRow
} from '../../../main/ets/domain/contract/VoiceEffectContract';
import {
  emptyTtsCacheUiState, ttsCacheIntentLoadCache, ttsCacheIntentLoadLogs, ttsCacheIntentSelectTab,
  ttsCacheIntentDeleteFile, ttsCacheIntentClearAll, ttsCacheIntentShowClearAllDialog,
  ttsCacheIntentDismissDialog, ttsCacheIntentShowFileDetail, ttsCacheIntentShowLogDetail,
  ttsCacheIntentDismissDetail, ttsCacheDialogClearAll, TtsCacheEffect, TtsCacheDialog,
  TtsCacheFileUi, TtsCacheUiState, TtsCacheTab
} from '../../../main/ets/domain/contract/TtsCacheContract';
import { TtsCacheViewModel } from '../../../main/ets/viewmodel/TtsCacheViewModel';
import { TtsCacheTextIndex } from '../../../main/ets/readaloud/TtsCacheTextIndex';
import {
  emptyBookVoiceCastingUiState, bookVoiceCastingIntentRefresh, CastingSubjectKind
} from '../../../main/ets/domain/contract/BookVoiceCastingContract';
import {
  emptyTxtTocRuleUiState, txtTocRuleIntentSelectAll, txtTocRuleIsSearch,
  txtTocRuleIntentSetSearchMode, txtTocRuleIntentUpdateSearchQuery,
  txtTocRuleIntentClearSelection, txtTocRuleIntentInvertSelection,
  txtTocRuleIntentSetSelection, txtTocRuleIntentToggleSelection,
  txtTocRuleIntentDeleteSelection, txtTocRuleIntentMoveItem, txtTocRuleIntentSaveSortOrder,
  txtTocRuleIntentSaveRule, txtTocRuleIntentSetRuleEnabled,
  txtTocRuleIntentImportSource, txtTocRuleIntentCancelImport,
  txtTocRuleIntentToggleImportSelection, txtTocRuleIntentToggleImportAll,
  txtTocRuleIntentSaveImportedRules, TxtTocRuleEffect, TxtTocRuleUiState, TxtTocRuleItemUi
} from '../../../main/ets/domain/contract/TxtTocRuleContract';
import { TxtTocRuleViewModel } from '../../../main/ets/viewmodel/TxtTocRuleViewModel';
import { TxtTocRule } from '../../../main/ets/model/TxtTocRule';
import { Book } from '../../../main/ets/model/Book';
import { TxtTocRulePreviewViewModel } from '../../../main/ets/viewmodel/TxtTocRulePreviewViewModel';
import {
  emptyAiConfigUiState, aiConfigIntentSetDefaultModel, aiConfigEffectShowMessage
} from '../../../main/ets/domain/contract/AiConfigContract';
import {
  emptyAiModelEditUiState, aiModelEditIntentSave, aiModelEditEffectNavigateBack
} from '../../../main/ets/domain/contract/AiModelEditContract';
import {
  emptyAiProviderEditUiState, aiProviderEditIntentSaveProvider,
  aiProviderEditEffectRequestLocalNetworkPermission, emptyAiProviderModelEditorUi
} from '../../../main/ets/domain/contract/AiProviderEditContract';
import {
  emptyDictRuleUiState, dictRuleIntentSelectAll, dictRuleUiIsSearch,
  dictRuleIntentSaveRule
} from '../../../main/ets/domain/contract/DictRuleContract';
import { DictRule } from '../../../main/ets/model/DictRule';
import {
  emptyBookSourceDebugUiState, bookSourceDebugIntentStart, bookSourceDebugEffectShowMessage,
  bookSourceDebugIntentLoad, bookSourceDebugIntentSetQuery, bookSourceDebugIntentSelectTarget,
  bookSourceDebugIntentSelectFilter, bookSourceDebugIntentUseExample, bookSourceDebugIntentShowEntry,
  bookSourceDebugIntentDismissEntry, bookSourceDebugIntentStop, bookSourceDebugIntentClear,
  BookSourceDebugEffect, BookSourceDebugUiState
} from '../../../main/ets/domain/contract/BookSourceDebugContract';
import {
  emptyMainUiState, mainUiIntentHandlePreferenceClick, mainEffectNavigateToAbout,
  prefClickEventOpenAbout, mainCustomIconPath
} from '../../../main/ets/domain/contract/MainContract';
import {
  emptyBookSourceEditUiState, bookSourceEditIntentSave, bookSourceEditEffectOpenDebug,
  bookSourceEditTabTitle, BOOK_SOURCE_EDIT_TABS
} from '../../../main/ets/domain/contract/BookSourceEditContract';
import {
  emptyRssSourceEditUiState, rssSourceEditIntentSave, rssSourceEditEffectDebug,
  rssSourceEditTabTitle, RSS_SOURCE_EDIT_TABS
} from '../../../main/ets/domain/contract/RssSourceEditContract';
import {
  emptyTxtTocRulePreviewUiState, txtTocRulePreviewIntentToggleLayout,
  txtTocRulePreviewEffectOpenManagePage, txtTocRulePreviewFilteredRules,
  TocRulePreviewItem, TxtTocRulePreviewEffect, TxtTocRulePreviewUiState,
  txtTocRulePreviewIntentSelectRule, txtTocRulePreviewIntentShowChapterList,
  txtTocRulePreviewIntentDismissSheet, txtTocRulePreviewIntentEditRule,
  txtTocRulePreviewIntentDismissEditDialog, txtTocRulePreviewIntentSaveRule,
  txtTocRulePreviewIntentToggleSearch, txtTocRulePreviewIntentUpdateSearchQuery,
  txtTocRulePreviewIntentApplyRule
} from '../../../main/ets/domain/contract/TxtTocRulePreviewContract';
import {
  emptyChangeChapterSourceUiState, changeChapterSourceIntentStartStopSearch,
  changeChapterSourceEffectDismiss, scopeUiStateDefault
} from '../../../main/ets/domain/contract/ChangeChapterSourceContract';
import {
  emptyReadAloudPlayerUiState, readAloudPlayerIntentTogglePause,
  readAloudPlayerEffectReturnToClassic, readAloudPlayerSheetTimer
} from '../../../main/ets/domain/contract/ReadAloudPlayerContract';
import {
  emptyCustomThemeUiState, customThemeIntentOpenPicker, customThemePickerDeepColor,
  customThemeEffectApplyLegacyPrimarySeed, CustomThemeColorSlot,
  CustomThemeEffect, CustomThemeUiState, customThemeColorFromHex, customThemeColorHex,
  customThemeColorForPicker, customThemeColorOption, customThemeEffectSettingsUpdateFailed,
  customThemeIntentColorSelected, customThemeIntentCustomContrastChanged,
  customThemeIntentDeepPersonalizationChanged, customThemeIntentDismissPicker,
  customThemeIntentMaterialVersionChanged, customThemeIntentPaletteStyleChanged,
  customThemePickerDaySeed, customThemePickerNightSeed
} from '../../../main/ets/domain/contract/CustomThemeContract';
import {
  emptyTagGroupRuleUiState, tagGroupRuleIntentSelectAll, tagGroupRuleUiIsSearch,
  emptyTagGroupRuleRenderState
} from '../../../main/ets/domain/contract/TagGroupRuleContract';
import {
  emptyCoverAlbumManageUiState, coverAlbumIntentCreateClick, coverAlbumDialogCreate,
  emptyCoverAlbumSelectionUiState
} from '../../../main/ets/domain/contract/CoverAlbumContract';
import {
  emptyPrivateConfigUiState, privateConfigIntentSetPrivateEnabled,
  privateConfigEffectRequestBiometricEnvelope, privateConfigBiometricSupported
} from '../../../main/ets/domain/contract/PrivateConfigContract';
import {
  emptyHighlightTagRuleUiState, highlightTagRuleIntentEnableSelection,
  highlightTagRuleEffectShowMessage, emptyHighlightTagRuleRenderState
} from '../../../main/ets/domain/contract/HighlightTagRuleContract';
import {
  emptyReadAiUiState, emptyChapterSummaryUiState
} from '../../../main/ets/domain/contract/ReadAiContract';
import {
  emptyBackupConfigUiState, backupConfigIntentRequestBackup, backupConfigSheet,
  backupConfigEffectShowMessage
} from '../../../main/ets/domain/contract/BackupConfigContract';
import {
  emptyThemeConfigUiState, themeConfigIntentUpdateThemeField, themeConfigIntentShowSheet,
  themeConfigSheetFont, themeConfigDialogTimePicker, themeConfigEffectShowToast,
  BackgroundImageTarget, ContainerBackgroundTarget, ThemeTimeField
} from '../../../main/ets/domain/contract/ThemeConfigContract';
import {
  emptyReadConfigUiState, readConfigIntentOpenEyeProtection,
  readConfigIntentPageKeysChanged, readConfigEffectSettingsUpdateFailed,
  eyeProtectionUiStateDefault, eyeProtectionConfigured, readConfigSheetPageKeys
} from '../../../main/ets/domain/contract/ReadConfigContract';
import {
  emptyAudioPlayUiState, audioPlayIntentTogglePlay, audioPlayIntentSetSpeed,
  audioPlayEffectShowToast, audioPlaySheetTimer, audioPlayIsPlaying,
  audioPlayModeNext, PlayStatus, AudioPlayMode, ReadAloudBgMode, CoverRatio
} from '../../../main/ets/domain/contract/AudioPlayContract';
import {
  ReaderSettingsUiState, ReaderSettingsIntent, ReaderSettingsIntentKind,
  defaultReaderSettingsUiState, readerSettingsIntentFontSizeChanged,
  readerSettingsIntentTextShadowColorChanged, readerSettingsIntentTitleSpacingChanged,
  readerSettingsIntentBottomActionsChanged, readerSettingsIntentEyeProtectionToggle
} from '../../../main/ets/domain/contract/ReaderSettingsContract';
import { BaseViewModel } from '../../../main/ets/viewmodel/BaseViewModel';
import {
  OnboardingViewModel, OnboardingUiStateModel
} from '../../../main/ets/viewmodel/OnboardingViewModel';
import {
  OpenUrlConfirmViewModel
} from '../../../main/ets/viewmodel/OpenUrlConfirmViewModel';
import {
  VerificationCodeViewModel
} from '../../../main/ets/viewmodel/VerificationCodeViewModel';
import {
  OpenUrlConfirmUiState, VerificationCodeUiState, SOURCE_TYPE_BOOK,
  emptyOpenUrlConfirmUiState, emptyVerificationCodeUiState,
  openUrlConfirmUiStateOf, verificationCodeUiStateOf,
  openUrlConfirmIntentCancel, openUrlConfirmIntentDisableSource,
  openUrlConfirmIntentDeleteSource,
  verificationCodeIntentSubmitCode, verificationCodeIntentCancel,
  verificationCodeIntentDisableSource, verificationCodeIntentDeleteSource
} from '../../../main/ets/domain/contract/SourceInteractionContract';
import {
  SourceOpenUrlRequest, SourceVerificationRequest
} from '../../../main/ets/bookSource/SourceInteractionHost';
import {
  BaseAssociationViewModel, AssociationRuleType, AssociationImportResult,
  ASSOCIATION_FORMAT_ERROR
} from '../../../main/ets/viewmodel/BaseAssociationViewModel';
import {
  emptyRegexCastRuleUiState, regexCastRuleIntentRefresh, regexCastRuleIntentShowEdit,
  regexCastRuleEffectShowToast, regexCastRuleHolder
} from '../../../main/ets/domain/contract/RegexCastRuleContract';
import {
  castOption, castMemberUi, expandedPoolUi, withExpandedPool, groupEditDialogState,
  poolEditDialogState
} from '../../../main/ets/domain/contract/CastPoolViewContract';
import {
  emptyMultiRoleRuleUiState, multiRoleRuleIntentSwitchTab, multiRoleRuleIntentSavePool,
  multiRoleRuleIntentMoveItem, multiRoleRuleEffectOpenPoolsPicker, multiRoleRuleEffectSavePoolsTo,
  multiRoleRuleIntentExportPoolsTo, CastTab, CastImportSource, ttsServerPreviewUi
} from '../../../main/ets/domain/contract/MultiRoleRuleContract';
import {
  emptyCloudTtsUiState, cloudTtsIntentSelectTab, cloudTtsIntentPreviewVoice,
  cloudTtsEffectPlayPreview, cloudTtsDialogDeleteVoices, cloudTtsDialogDefaultEngineScope,
  cloudTtsEngineEditorUi, ttsVoicePresetEditorUi, voicePoolPickerUi, CloudTtsTab
} from '../../../main/ets/domain/contract/CloudTtsContract';
import {
  emptyBgmPoolUiState, bgmPoolIntentSelectTab, bgmPoolIntentSetTrackVolume,
  bgmPoolIntentFilesPicked, bgmPoolEffectPlay, bgmTrackUi, BgmPoolTab
} from '../../../main/ets/domain/contract/BgmPoolContract';
import {
  emptyCoverConfigUiState, coverConfigIntentSetLoadOnlyOnWifi, coverConfigIntentSetTextColor,
  coverConfigSheetColor, coverConfigEffectShowToast, CoverColorField,
  coverConfigIntentDismissSheet, coverConfigIntentRestoreDefaultRule,
  coverConfigIntentSaveRule, coverConfigIntentSelectAlbum,
  coverConfigIntentSetInfoOrientation, coverConfigIntentSetRestrictCoverRatio,
  coverConfigIntentSetRuleEnabled, coverConfigIntentSetRuleExpression,
  coverConfigIntentSetRuleSearchUrl, coverConfigIntentSetShowShadow,
  coverConfigIntentShowSheet, coverConfigSheetAlbum, coverConfigSheetRule,
  CoverConfigEffect, CoverConfigUiState
} from '../../../main/ets/domain/contract/CoverConfigContract';
import {
  emptyAiAutoGroupUiState, aiAutoGroupIntentStartSession, aiAutoGroupIntentRenameGroup,
  aiAutoGroupEffectShowError, aiAutoGroupErrorUnexpected, aiAutoGroupAssignedBookCount,
  aiAutoGroupNewGroupCount, aiAutoGroupGroupUi, aiAutoGroupApplyResultUi,
  AiAutoGroupPhase, AiAutoGroupMessage
} from '../../../main/ets/domain/contract/AiAutoGroupContract';
import {
  emptyBookSourceUiState, bookSourceIntentSetSearchMode, bookSourceIntentStartCheck,
  bookSourceEffectShowSnackbar, bookSourceCheckOptionsUiDefault, bookSourceIsSearch,
  bookSourceIsLoading, BookSourceSort
} from '../../../main/ets/domain/contract/BookSourceContract';
import {
  emptyHomeUiState, homeIntentSetSectionVisible, homeEffectShowMessage, homeDialogSetReadingGoal,
  homeSheetBackupOptions, homeBackupDestinationMode, HomeBackupDestination
} from '../../../main/ets/domain/contract/HomeContract';
import {
  emptySourceLoginUiState, sourceLoginIntentInitialize, sourceLoginIntentValueChanged,
  sourceLoginEffectShowMessage, sourceLoginSheetLog, loginRowLayoutUiDefault, loginRowUiText,
  SourceLoginType, SourceLoginMode, SourceLoginEffect, SourceLoginUiState,
  sourceLoginIntentValueCommitted, sourceLoginIntentRunAction, sourceLoginIntentWebProgressChanged,
  sourceLoginIntentWebPageStarted, sourceLoginIntentWebPageFinished, sourceLoginIntentConfirm,
  sourceLoginIntentShowLoginHeader, sourceLoginIntentDeleteLoginHeader, sourceLoginIntentShowLog,
  sourceLoginIntentCopyLoginHeader, sourceLoginIntentDismissSheet, sourceLoginIntentBack
} from '../../../main/ets/domain/contract/SourceLoginContract';
import { SourceLoginViewModel } from '../../../main/ets/viewmodel/SourceLoginViewModel';
// 登录三载体落在 CacheManager（`getLoginInfo` / `putLoginInfo` / `removeLoginInfo`），用例要核对真落盘值。
import { CacheManager } from '../../../main/ets/data/repository/CacheManager';
import {
  emptyReplaceRuleUiState, replaceRuleIntentSetSearchMode, replaceRuleIntentMoveItem,
  replaceRuleEffectOpenReplaceEditor, replaceRuleItemUiToEntity, contentProcessConfigUiStateDefault,
  replaceRuleIsLoading, replaceRuleIsSearch
} from '../../../main/ets/domain/contract/ReplaceRuleContract';
import {
  emptyOtherConfigUiState, otherConfigIntentLanguageChanged, otherConfigIntentWebPortChanged,
  otherConfigEffectRestartApp, otherConfigMessageResource, otherConfigMessageIsResource,
  otherConfigOverlayFilePicker, directLinkRuleUiSummary, OTHER_CONFIG_SOURCE_EDIT_MAX_LINE
} from '../../../main/ets/domain/contract/OtherConfigContract';
import {
  emptyMangaReaderUiState, mangaReaderSettingsDefault, mangaPageLoadLoading, mangaPageLoadReady,
  mangaReaderItemPage, mangaReaderItemIsPage, mangaPageRequestId, reduceMangaImageLoad,
  mangaReaderIntentOpenChapter, mangaReaderIntentUpdateSetting, mangaReaderEffectFinish,
  mangaReaderTextResource, mangaReaderSheetPageActions, mangaReaderDialogConfirmPay,
  mangaScrollRequest, MANGA_SCROLL_WEBTOON
} from '../../../main/ets/domain/contract/MangaReaderContract';
import {
  emptyBookInfoUiState, bookInfoSheetNone, bookInfoSheetReadRecord,
  bookInfoDialogEditRemark, bookInfoIntentMenuAction, bookInfoIntentSimple,
  bookInfoEffectFinish, bookInfoEffectOpenToc, BookInfoMenuAction,
  bookInfoCallbackSearch
} from '../../../main/ets/domain/contract/BookInfoContract';
import {
  emptyReadBookUiState, readBookMenuStateDefault, readBookMenuCurrentRoute,
  readBookMenuCanNavigateBack, readBookStyleConfigDefault, readBookStyleIsDayBgImage,
  readSheetConfigUiStateDefault, readSeekUiStateDefault, readMenuConfigDefault,
  readBookInitRequestDefault, readBookSheetSimple, readBookSheetBookmark,
  readBookDialogSimple, readBookDialogConfirmChapterPay, readBookIntentSimple,
  readBookIntentOpenChapter, readBookIntentNumber, readBookIntentBool,
  readBookIntentUpdateConfig, readBookEffectSimple, readBookEffectMessage,
  readBookEffectUpContent, readBookEffectOpenBookInfo, readBookEffectOpenWebView,
  readBookConfigUpdate, readBookConfigUpdateNumber, readBookConfigUpdateActions,
  HEADER_FOOTER_TIP_ACTIONS, READ_BOOK_BUTTON_IDS, MORE_ACTION_IDS,
  READ_MENU_BLUR_MODE_LIQUID_GLASS, READ_MENU_BLUR_STYLE_PROGRESSIVE,
  DEFAULT_READ_ALOUD_INTERFACE_CLASSIC, AI_REASONING_LEVEL_OFF_STORAGE,
  TranslationChapterStatus, ReaderBookSheetTab, ReadAloudSubPage
} from '../../../main/ets/domain/contract/ReadBookContract';
import { regexCastRule } from '../../../main/ets/data/repository/RegexCastRepository';
// 有声书引擎（上游 `model/AudioPlay.kt` + `service/AudioPlayService.kt`）。
// 这两个文件同样没有页面消费（播放页 `AudioPlayPage` 还没接），必须在此 import 才进编译图。
import {
  AudioPlay, AudioPlayCallback, simulatedTotalChapterNum, isAudioBook
} from '../../../main/ets/model/AudioPlay';
import { AudioPlayService } from '../../../main/ets/background/AudioPlayService';
import { PlaybackTimer } from '../../../main/ets/readaloud/PlaybackTimer';
// 有声书播放页状态层（上游 `ui/book/audio/AudioPlayCoordinator.kt` + `AudioPlayViewModel.kt`）。
// 播放页 `pages/AudioPlayPage.ets` 尚未建，这两个文件没有别的消费者，必须在此 import 才进编译图。
import {
  AudioPlayCoordinator, AudioPlayBookState, AudioPlaySourceState, bookUrlOfBook,
  displayCoverOf, lyricOfChapter
} from '../../../main/ets/viewmodel/AudioPlayCoordinator';
import {
  AudioPlayViewModel, parseAudioLyrics, playModeContentDescription, playerBgModeLabel
} from '../../../main/ets/viewmodel/AudioPlayViewModel';
// 阅读设置页状态层（上游 `ui/config/readConfig/ReadConfigViewModel.kt`）。
// 页面 `pages/ReaderSettingsPage.ets` 尚未改签名，本文件没有别的消费者，必须在此 import 才进编译图。
import {
  ReadConfigViewModel, ReadConfigUiStateModel, cloneReadSettings, cloneThemeSettings,
  eyeProtectionUiStateOf, readConfigUiStateOf
} from '../../../main/ets/viewmodel/ReadConfigViewModel';
// 批量导入容器（上游 `ui/association/Import*ViewModel.kt` 五个同形实现）。
// 五个页面（字典规则 / TXT 目录规则 / 替换规则 / 主题 / 订阅源）尚未改签名，
// 这些文件没有别的消费者，必须在此 import 才进编译图。
import {
  ImportRulesUiStateModel, ImportRulesIntentKind, emptyImportRulesUiState,
  importRulesIntentToggle, importRulesIntentToggleAll, importRulesIntentConfirm,
  importRulesIntentCancel, importRulesIntentSetGroupName, importRulesIntentSetAddGroup,
  importRulesIsSelectAll, importRulesSelectedCount, importRulesToggleAllLabel,
  importRulesEffectImported, importRulesEffectFailed
} from '../../../main/ets/domain/contract/ImportRulesContract';
import { ImportTextSource, ImportTextKind, WRONG_FORMAT } from '../../../main/ets/data/model/ImportTextSource';
import { ImportDictRuleViewModel } from '../../../main/ets/viewmodel/ImportDictRuleViewModel';
import { ImportTxtTocRuleViewModel } from '../../../main/ets/viewmodel/ImportTxtTocRuleViewModel';
import { ImportReplaceRuleViewModel } from '../../../main/ets/viewmodel/ImportReplaceRuleViewModel';
import { ImportThemeViewModel } from '../../../main/ets/viewmodel/ImportThemeViewModel';
import { ImportRssSourceViewModel } from '../../../main/ets/viewmodel/ImportRssSourceViewModel';
// 护栏里要构造五个容器，需要它们各自的仓储类型。
import { DictRuleRepository } from '../../../main/ets/data/repository/DictRuleRepository';
import { TxtTocRuleRepository } from '../../../main/ets/data/repository/TxtTocRuleRepository';
import { ReplaceRuleRepository } from '../../../main/ets/data/repository/ReplaceRuleRepository';
import { RssSourceRepository } from '../../../main/ets/data/repository/RssSourceRepository';
import { ImportHttpTtsViewModel } from '../../../main/ets/viewmodel/ImportHttpTtsViewModel';
import { appContainer } from '../../../main/ets/di/AppContainer';
import { AppShellSettings } from '../../../main/ets/domain/model/settings/AppShellSettings';
import {
  APP_SHELL_COMPOSE_ENGINE_DEFAULT, appShellSettingsFromThemeSnapshot,
  applyAppShellSettingsToThemeSnapshot
} from '../../../main/ets/di/gateway/AppShellSettingsGatewayImpl';
import { defaultThemeSnapshot } from '../../../main/ets/data/repository/ThemeSettingsRepository';
import { appContext } from '../../../main/ets/di/AppContext';
import { FileAssociationViewModel, FileAssociationOutcomeKind } from '../../../main/ets/viewmodel/FileAssociationViewModel';
import { AboutViewModel } from '../../../main/ets/viewmodel/AboutViewModel';
import { AppUpdateRepository, versionCompare, formatRateLimitReset, githubApiException, selectCompatibleAssets } from '../../../main/ets/data/repository/AppUpdateRepository';
import { ExploreMainViewModel } from '../../../main/ets/viewmodel/ExploreMainViewModel';
import { ExploreMainEffectKind, ExploreMainIntentKind, emptyExploreMainUiState, exploreMainIntentSelectSource, exploreMainIntentSelectKind, exploreMainIntentShowContent, exploreMainIntentRetryKinds, exploreMainEffectClearCategory } from '../../../main/ets/domain/contract/ExploreMainContract';
import { OnLineImportViewModel, OnLineImportEffectKind, onLineImportEffect } from '../../../main/ets/viewmodel/OnLineImportViewModel';
import { ChangeCoverViewModel } from '../../../main/ets/viewmodel/ChangeCoverViewModel';
import {
  ChangeCoverEffect, ChangeCoverEffectKind, ChangeCoverIntentKind, ChangeCoverUiStateModel,
  emptyChangeCoverUiState, changeCoverIntentOpen, changeCoverIntentSelect,
  changeCoverIntentToggleSearch, changeCoverIntentDismiss,
  changeCoverEffectSelected, changeCoverEffectDismissed, changeCoverEffectFailed
} from '../../../main/ets/domain/contract/ChangeCoverContract';
import { GroupEditorViewModel } from '../../../main/ets/viewmodel/GroupEditorViewModel';
import {
  GROUP_EDITOR_NEW_ID, GroupEditorEffect,
  emptyGroupEditorUiState, groupEditorUiStateOf, groupEditorCanDelete,
  groupEditorCanSetPrivate, groupEditorTitle, tagGroupRulePlanOf,
  groupEditorIntentLoadDraft, groupEditorIntentSetName, groupEditorIntentSetSort,
  groupEditorIntentSetRefresh, groupEditorIntentSetPrivate, groupEditorIntentSetCover,
  groupEditorIntentSetRuleEnabled, groupEditorIntentSetRulePattern, groupEditorIntentSubmit,
  groupEditorIntentClearCover, groupEditorIntentRequestDelete, groupEditorIntentConfirmDelete,
  groupEditorIntentCancelDelete, groupEditorIntentConfirmDisablePrivate,
  groupEditorIntentCancelDisablePrivate, groupEditorIntentRequestCover,
  groupEditorIntentApplyTagGroupRules, groupEditorIntentDismiss,
  groupEditorEffectSaved, groupEditorEffectRemoved, groupEditorEffectCoverCleared,
  groupEditorEffectMessage, groupEditorEffectRequestCover,
  groupEditorEffectApplyTagGroupRules, groupEditorEffectDismiss
} from '../../../main/ets/domain/contract/GroupEditorContract';
import { BookGroup } from '../../../main/ets/model/BookGroup';
import { TagGroupRule } from '../../../main/ets/model/TagGroupRule';
import { AiConfigUiState, AiConfigEffect } from '../../../main/ets/domain/contract/AiConfigContract';
import { AiConfigViewModel } from '../../../main/ets/viewmodel/AiConfigViewModel';
import { AiProfileGateway } from '../../../main/ets/domain/gateway/AiProfileGateway';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../../../main/ets/model/AiAssistant';
import { AiAvailableModel, AiModelConfig, AiModelDraft, AiProfileDraft, AiProviderDraft,
  AI_TASK_TRANSLATE_CHAPTER } from '../../../main/ets/model/AiGeneration';
import { AiTaskPresetConfig } from '../../../main/ets/ai/AiProfileRepository';
import {
  emptyMyUiState,
  myEffectRequestLocalNetworkPermission,
  myEffectShowMessage,
  myIntentOfPrefClick,
  myIntentStartWebService,
  myIntentToggleWebService
} from '../../../main/ets/domain/contract/MyContract';
import { MyViewModel } from '../../../main/ets/viewmodel/MyViewModel';
import { prefClickEventToggleWebService } from '../../../main/ets/domain/contract/MainContract';
import { WEB_SERVICE } from '../../../main/ets/constant/EventBus';
import { EventBus } from '../../../main/ets/help/event/EventBusChannel';
import { WebService } from '../../../main/ets/background/WebService';
import { ReadPeriod } from '../../../main/ets/data/model/ReadRecordOverview';
import {
  readRecordOverviewIntentNextDate, readRecordOverviewIntentPreviousDate,
  readRecordOverviewIntentSetPeriod, shiftReferenceDate, todayReferenceDate
} from '../../../main/ets/domain/contract/ReadRecordOverviewContract';
import { ReadRecordOverviewViewModel } from '../../../main/ets/viewmodel/ReadRecordOverviewViewModel';
import { CustomThemeViewModel } from '../../../main/ets/viewmodel/CustomThemeViewModel';
import { ThemeSettingsGateway } from '../../../main/ets/domain/gateway/ThemeSettingsGateway';
import { ThemeSettings } from '../../../main/ets/domain/model/settings/ThemeSettings';
import {
  emptyRssArticlesLoadState, rssArticlesCanLoadMore, rssArticlesEffectShowToast,
  rssArticlesIntentInit, rssArticlesIntentLoadArticles, rssArticlesIntentLoadMore,
  RssArticlesEffect, RssArticlesLoadState
} from '../../../main/ets/domain/contract/RssArticlesContract';
import { RssArticlesViewModel } from '../../../main/ets/viewmodel/RssArticlesViewModel';
import { RssArticleRepository } from '../../../main/ets/data/repository/RssArticleRepository';
import { RssReadRecordRepository } from '../../../main/ets/data/repository/RssReadRecordRepository';
import { BookshelfLayoutRepository } from '../../../main/ets/data/repository/BookshelfLayoutRepository';
import { RssReadRecordDao } from '../../../main/ets/data/dao/RssReadRecordDao';
import { RssSortViewModel } from '../../../main/ets/viewmodel/RssSortViewModel';
import {
  RssSortEffect, RssSortUiState, emptyRssSortUiState,
  rssSortEffectRecordsLoaded, rssSortEffectShowToast,
  rssSortIntentDeleteAllRecord, rssSortIntentInitDataSource, rssSortIntentLoadRecords,
  rssSortIntentLoadSorts, rssSortIntentRead, rssSortIntentSwitchLayout,
  rssSortIntentUpdateRedirectPolicy
} from '../../../main/ets/domain/contract/RssSortContract';
import { RssArticle } from '../../../main/ets/model/RssArticle';
import { RssStar } from '../../../main/ets/model/RssStar';
import { RssStarRepository } from '../../../main/ets/data/repository/RssStarRepository';
import { RssStarDao } from '../../../main/ets/data/dao/RssStarDao';
import { RssFavoritesViewModel } from '../../../main/ets/viewmodel/RssFavoritesViewModel';
import {
  RssFavoritesEffect, RssFavoritesUiState, emptyRssFavoritesUiState,
  rssFavoriteAddGroup, rssFavoriteItemId, rssFavoriteRemoveGroup,
  rssFavoritesIntentAddSelectedToGroup, rssFavoritesIntentChangeGroup,
  rssFavoritesIntentClearSelection, rssFavoritesIntentDeleteAll,
  rssFavoritesIntentDeleteGroup, rssFavoritesIntentDeleteSelected,
  rssFavoritesIntentDeleteStar, rssFavoritesIntentInvertSelection,
  rssFavoritesIntentRemoveSelectedFromGroup, rssFavoritesIntentSearch,
  rssFavoritesIntentSelectAll, rssFavoritesIntentToggleSearch,
  rssFavoritesIntentToggleSelection, rssFavoritesIntentUpdateGroup
} from '../../../main/ets/domain/contract/RssFavoritesContract';
import { RssSourceRulesParser } from '../../../main/ets/bookSource/RssSourceRules';
import { BookSourceDao } from '../../../main/ets/data/dao/BookSourceDao';
import { BookSource } from '../../../main/ets/model/BookSource';
import { BookSourceDebugViewModel } from '../../../main/ets/viewmodel/BookSourceDebugViewModel';
import { CoverConfigViewModel } from '../../../main/ets/viewmodel/CoverConfigViewModel';
import { CoverSettingsGateway } from '../../../main/ets/domain/gateway/CoverSettingsGateway';
import { CoverAlbumGateway } from '../../../main/ets/domain/gateway/CoverAlbumGateway';
import { CoverAlbumUseCase } from '../../../main/ets/domain/usecase/CoverAlbumUseCase';
import { CoverSettings } from '../../../main/ets/domain/model/settings/CoverSettings';
import { CoverAlbum, CoverAlbumImageInput, CoverAlbumSelection } from '../../../main/ets/domain/model/CoverAlbum';
import {
  CoverRule, CoverRuleRepository, DEFAULT_COVER_RULE
} from '../../../main/ets/data/repository/CoverRuleRepository';
import { VoiceEffectViewModel } from '../../../main/ets/viewmodel/VoiceEffectViewModel';
import { VoiceEffectPreset } from '../../../main/ets/data/entities/VoiceEffectPreset';
import { VoiceEffectStore } from '../../../main/ets/reader/cast/VoiceEffectStore';
import { voiceEffectPreset, copyVoiceEffectPreset } from '../../../main/ets/data/repository/VoiceEffectRepository';

/** 空回调实现（ArkTS 不允许无类型对象字面量，接口必须有具名类实现）。 */
class AudioPlayCallbackStub implements AudioPlayCallback {
  upLoading(_loading: boolean): void {
  }

  upLyric(_lyric: string | undefined): void {
  }

  upLyricP(_position: number): void {
  }
}

/**
 * `AiProfileGateway` 的内存桩：固定两个供应商 + 三个模型（其中 `m-orphan` 的
 * `providerId` 不在供应商表里，用来验证上游 `mapNotNull` 的丢弃分支）+
 * 一个默认翻译预设。`failNext` 打开后下一次 `setDefaultModel` 抛错。
 */
class AiProfileGatewayStub implements AiProfileGateway {
  lastDefaultModelId: string = '';
  failNext: boolean = false;
  /** 章节摘要容器用：`getTaskPreset` 的返回值（默认 undefined = 没有配置）。 */
  summaryPreset: AiTaskPresetConfig | undefined = undefined;
  /** 章节摘要容器用：`saveTaskPreset` 收到的入参快照。 */
  savedPromptTemplate: string = '';
  savedTemperature: number = -1;
  savedMaxOutputTokens: number = -1;
  /** 章节摘要容器用：`saveTaskPreset` 是否拒绝。 */
  failSaveTaskPreset: boolean = false;

  observeProviders(): Promise<AiProviderProfile[]> {
    return Promise.resolve<AiProviderProfile[]>([
      stubProvider('p-alpha', 'Alpha', true),
      stubProvider('p-beta', 'Beta', false)
    ]);
  }

  observeModels(): Promise<AiModelProfile[]> {
    return Promise.resolve<AiModelProfile[]>([
      stubModel('m-alpha', 'p-alpha', 'Alpha 模型', true),
      stubModel('m-beta', 'p-beta', 'Beta 模型', true),
      stubModel('m-orphan', 'p-missing', '孤儿模型', true)
    ]);
  }

  observePresets(): Promise<AiTaskPreset[]> {
    return Promise.resolve<AiTaskPreset[]>([{
      id: 'preset-1', taskType: AI_TASK_TRANSLATE_CHAPTER, name: '翻译',
      modelProfileId: 'm-beta', promptTemplate: '', enabled: true, isDefault: true,
      sortNumber: 0, createdAt: 0, updatedAt: 0
    }]);
  }

  getProvider(_id: string): Promise<AiProviderProfile | undefined> {
    return Promise.resolve<AiProviderProfile | undefined>(undefined);
  }

  getModel(_id: string): Promise<AiModelProfile | undefined> {
    return Promise.resolve<AiModelProfile | undefined>(undefined);
  }

  getTaskPreset(_taskType: string): Promise<AiTaskPresetConfig | undefined> {
    return Promise.resolve<AiTaskPresetConfig | undefined>(this.summaryPreset);
  }

  getProviderApiKey(_providerId: string): Promise<string> {
    return Promise.resolve('');
  }

  saveProvider(_draft: AiProviderDraft): Promise<AiProviderProfile> {
    return Promise.reject(new Error('桩未实现 saveProvider'));
  }

  saveModel(_draft: AiModelDraft): Promise<AiModelProfile> {
    return Promise.reject(new Error('桩未实现 saveModel'));
  }

  importProviderModels(_providerId: string, _models: AiAvailableModel[]): Promise<AiModelProfile[]> {
    return Promise.resolve<AiModelProfile[]>([]);
  }

  setDefaultModel(modelProfileId: string): Promise<AiTaskPresetConfig> {
    if (this.failNext) {
      this.failNext = false;
      return Promise.reject(new Error('网关拒绝写入'));
    }
    this.lastDefaultModelId = modelProfileId;
    return Promise.resolve<AiTaskPresetConfig>({
      id: 'preset-1', taskType: AI_TASK_TRANSLATE_CHAPTER, name: '翻译',
      model: stubModelConfig(modelProfileId), promptTemplate: '',
      params: { reasoningLevel: 'medium' }
    });
  }

  saveDefaultChatProfile(_draft: AiProfileDraft): Promise<AiTaskPresetConfig> {
    return Promise.reject(new Error('桩未实现 saveDefaultChatProfile'));
  }

  saveTaskPreset(_taskType: string, promptTemplate: string, temperature: number,
    maxOutputTokens: number): Promise<AiTaskPresetConfig> {
    if (this.failSaveTaskPreset) {
      this.failSaveTaskPreset = false;
      return Promise.reject(new Error('摘要保存被拒绝'));
    }
    this.savedPromptTemplate = promptTemplate;
    this.savedTemperature = temperature;
    this.savedMaxOutputTokens = maxOutputTokens;
    return Promise.resolve<AiTaskPresetConfig>({
      id: 'preset-summary', taskType: _taskType, name: '章节摘要',
      model: stubModelConfig('m-beta'), promptTemplate: promptTemplate,
      params: { reasoningLevel: 'medium', temperature: temperature, maxOutputTokens: maxOutputTokens }
    });
  }

  deleteProvider(_providerId: string): Promise<void> {
    return Promise.resolve();
  }

  deleteModel(_modelId: string): Promise<void> {
    return Promise.resolve();
  }
}

function stubProvider(id: string, name: string, enabled: boolean): AiProviderProfile {
  return {
    id: id, name: name, protocol: 'openai-chat', baseUrl: `https://${id}.example.com`,
    apiKey: '', authType: 'bearer', enabled: enabled, createdAt: 0, updatedAt: 0
  };
}

function stubModel(id: string, providerId: string, displayName: string, enabled: boolean): AiModelProfile {
  return {
    id: id, providerId: providerId, displayName: displayName, modelId: `raw-${id}`,
    contextWindow: 128000, maxOutputTokens: 4096, capabilities: '', enabled: enabled,
    sortNumber: 0, createdAt: 0, updatedAt: 0
  };
}

function stubModelConfig(id: string): AiModelConfig {
  return {
    id: id,
    provider: {
      id: 'p-beta', name: 'Beta', protocol: 'openai-chat', baseUrl: 'https://p-beta.example.com',
      apiKey: '', headers: {}, chatPath: '/chat', responsesPath: '/responses',
      messagesPath: '/messages', customHeaders: {}
    },
    displayName: 'Beta 模型', modelId: 'raw-m-beta', contextWindow: 128000,
    maxOutputTokens: 4096, capabilities: [], defaultParams: { reasoningLevel: 'medium' }
  };
}

/**
 * 契约层编译护栏。
 *
 * 为什么需要这个文件：ArkTS 只编译**从入口可达**的模块。`domain/contract/` 下的文件
 * 目前还没有 ViewModel 消费（页面还在直接改 `@State`），因此它们不进编译器——
 * 往里面写语法错误，`assembleHap` 依然返回 EXIT=0。这个测试把每个契约文件都 import 一次，
 * 并实际触碰几个导出符号，强制它们进入编译图。
 *
 * 判据不是「断言值对不对」（默认值在契约里已经写死，断言等于自证），
 * 而是「这个文件被编译了」——任何类型/语法错误会让 ohosTest 构建直接失败。
 *
 * 新增契约文件时必须同步加一条 import，否则它仍然游离在编译图之外。
 */
export default function contractCompileTest() {
  describe('契约层编译护栏', () => {
    // 部分容器（如 OnboardingViewModel.nextPage）会写盘，测试进程里必须先把
    // AppContext 装上，否则 appContext() 抛「AppContext 尚未初始化」。
    // 这是护栏自身的准备工作，不是被测代码的问题。
    beforeAll(async () => {
      if (!hasAppContext()) {
        const delegator = abilityDelegatorRegistry.getAbilityDelegator();
        await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
        await new Promise<void>((resolve: () => void): void => {
          setTimeout(resolve, 3000);
        });
        const ability = await delegator.getCurrentTopAbility();
        setAppContext(ability.context as Context);
      }
    });

    it('所有契约的默认状态工厂可调用', 0, () => {
      expect(emptyLabConfigUiState() !== undefined).assertTrue();
      expect(emptyTranslationConfigUiState() !== undefined).assertTrue();
      expect(emptyMarkingUiState() !== undefined).assertTrue();
      expect(emptyContentEditUiState() !== undefined).assertTrue();
      expect(emptyHighlightRuleConfigUiState() !== undefined).assertTrue();
      expect(emptyDownloadCacheConfigUiState() !== undefined).assertTrue();
      expect(emptyAiSummaryConfigUiState() !== undefined).assertTrue();
      expect(emptyRssSourceDebugUiState() !== undefined).assertTrue();
      expect(emptyDictUiState() !== undefined).assertTrue();
      expect(emptyDictPageUiState() !== undefined).assertTrue();
      expect(emptyAiPromptConfigUiState() !== undefined).assertTrue();
      expect(emptyReplaceEditUiState() !== undefined).assertTrue();
      expect(interactionStateDefault() !== undefined).assertTrue();
      expect(importStateIdle<string>() !== undefined).assertTrue();
      expect(emptyAboutUiState() !== undefined).assertTrue();
      expect(emptyAiChatUiState() !== undefined).assertTrue();
      expect(emptyCharacterListUiState() !== undefined).assertTrue();
      expect(emptyEventListUiState() !== undefined).assertTrue();
      expect(emptyEventDetailUiState() !== undefined).assertTrue();
      expect(emptyKnowledgeListUiState() !== undefined).assertTrue();
      expect(emptyKnowledgeDetailUiState() !== undefined).assertTrue();
      expect(emptyCharacterDetailUiState() !== undefined).assertTrue();
      expect(emptyCharacterNetworkUiState() !== undefined).assertTrue();
      expect(emptyOnboardingUiState() !== undefined).assertTrue();
      expect(emptyVoiceEffectUiState() !== undefined).assertTrue();
      expect(emptyTtsCacheUiState() !== undefined).assertTrue();
      expect(emptyBookVoiceCastingUiState() !== undefined).assertTrue();
      expect(emptyTxtTocRuleUiState() !== undefined).assertTrue();
      expect(emptyAiConfigUiState() !== undefined).assertTrue();
      expect(emptyAiModelEditUiState() !== undefined).assertTrue();
      expect(emptyAiProviderEditUiState() !== undefined).assertTrue();
      expect(emptyAiProviderModelEditorUi() !== undefined).assertTrue();
      expect(emptyDictRuleUiState() !== undefined).assertTrue();
      expect(emptyBookSourceDebugUiState() !== undefined).assertTrue();
      expect(emptyMainUiState() !== undefined).assertTrue();
      expect(emptyBookSourceEditUiState() !== undefined).assertTrue();
      expect(emptyRssSourceEditUiState() !== undefined).assertTrue();
      expect(emptyTxtTocRulePreviewUiState() !== undefined).assertTrue();
      expect(emptyChangeChapterSourceUiState() !== undefined).assertTrue();
      expect(emptyReadAloudPlayerUiState() !== undefined).assertTrue();
      expect(emptyCustomThemeUiState() !== undefined).assertTrue();
      expect(emptyTagGroupRuleUiState() !== undefined).assertTrue();
      expect(emptyTagGroupRuleRenderState() !== undefined).assertTrue();
      expect(emptyCoverAlbumManageUiState() !== undefined).assertTrue();
      expect(emptyCoverAlbumSelectionUiState() !== undefined).assertTrue();
      expect(emptyPrivateConfigUiState() !== undefined).assertTrue();
      expect(emptyHighlightTagRuleUiState() !== undefined).assertTrue();
      expect(emptyHighlightTagRuleRenderState() !== undefined).assertTrue();
      expect(emptyReadAiUiState() !== undefined).assertTrue();
      expect(emptyChapterSummaryUiState() !== undefined).assertTrue();
      expect(emptyBackupConfigUiState() !== undefined).assertTrue();
      expect(emptyThemeConfigUiState() !== undefined).assertTrue();
      expect(emptyReadConfigUiState() !== undefined).assertTrue();
      expect(emptyAudioPlayUiState() !== undefined).assertTrue();
      expect(emptyRegexCastRuleUiState() !== undefined).assertTrue();
      console.info('[ContractCompile] 56 个默认状态工厂调用通过');
    });

    it('Intent 工厂产出的 kind 与上游判别值一致', 0, () => {
      expect(labConfigIntentSetEnabled(true).kind).assertEqual('SetEnabled');
      expect(translationConfigIntentSetProvider('ai').kind).assertEqual('SetProvider');
      expect(downloadCacheIntentSetThreadCount(4).kind).assertEqual('SetThreadCount');
      expect(aiSummaryConfigIntentUpdatePrompt('x').kind).assertEqual('UpdatePrompt');
      expect(rssSourceDebugIntentSetQuery('q').kind).assertEqual('SetQuery');
      expect(dictIntentLoad('词').kind).assertEqual('Load');
      expect(aiPromptConfigIntentSavePrompt('t', 'p').kind).assertEqual('SavePrompt');
      expect(replaceEditIntentSave().kind).assertEqual('Save');
      expect(aboutIntentCheckUpdate().kind).assertEqual('CheckUpdate');
      expect(aiChatIntentNewConversation().kind).assertEqual('NewConversation');
      expect(characterListIntentAddCharacter().kind).assertEqual('AddCharacter');
      expect(eventListIntentAddEvent().kind).assertEqual('AddEvent');
      expect(eventDetailIntentSave().kind).assertEqual('Save');
      expect(knowledgeListIntentAddEntry().kind).assertEqual('AddEntry');
      expect(knowledgeDetailIntentSave().kind).assertEqual('Save');
      expect(characterDetailIntentSave().kind).assertEqual('Save');
      expect(characterNetworkIntentAddRelation().kind).assertEqual('AddRelation');
      expect(onboardingIntentNext().kind).assertEqual('Next');
      expect(voiceEffectIntentRefresh().kind).assertEqual('Refresh');
      expect(ttsCacheIntentLoadCache().kind).assertEqual('LoadCache');
      expect(bookVoiceCastingIntentRefresh().kind).assertEqual('Refresh');
      expect(txtTocRuleIntentSelectAll().kind).assertEqual('SelectAll');
      expect(aiConfigIntentSetDefaultModel('m').kind).assertEqual('SetDefaultModel');
      expect(aiModelEditIntentSave().kind).assertEqual('Save');
      expect(aiProviderEditIntentSaveProvider().kind).assertEqual('SaveProvider');
      expect(dictRuleIntentSelectAll().kind).assertEqual('SelectAll');
      expect(bookSourceDebugIntentStart().kind).assertEqual('Start');
      expect(mainUiIntentHandlePreferenceClick(prefClickEventOpenAbout()).kind).assertEqual('HandlePreferenceClick');
      expect(bookSourceEditIntentSave().kind).assertEqual('Save');
      expect(rssSourceEditIntentSave().kind).assertEqual('Save');
      expect(txtTocRulePreviewIntentToggleLayout().kind).assertEqual('ToggleLayout');
      expect(changeChapterSourceIntentStartStopSearch().kind).assertEqual('StartStopSearch');
      expect(readAloudPlayerIntentTogglePause().kind).assertEqual('TogglePause');
      expect(customThemeIntentOpenPicker(customThemePickerDeepColor(CustomThemeColorSlot.Primary)).kind)
        .assertEqual('OpenPicker');
      expect(tagGroupRuleIntentSelectAll().kind).assertEqual('SelectAll');
      expect(coverAlbumIntentCreateClick().kind).assertEqual('CreateClick');
      expect(privateConfigIntentSetPrivateEnabled(true).kind).assertEqual('SetPrivateEnabled');
      expect(highlightTagRuleIntentEnableSelection().kind).assertEqual('EnableSelection');
      expect(backupConfigIntentRequestBackup('webdav').kind).assertEqual('RequestBackup');
      expect(themeConfigIntentUpdateThemeField('themeMode', false, 0).kind).assertEqual('UpdateThemeField');
      expect(themeConfigIntentShowSheet(themeConfigSheetFont()).kind).assertEqual('ShowSheet');
      expect(readConfigIntentOpenEyeProtection().kind).assertEqual('OpenEyeProtection');
      expect(readConfigIntentPageKeysChanged('p', 'n').secondText).assertEqual('n');
      expect(audioPlayIntentTogglePlay().kind).assertEqual('TogglePlay');
      expect(audioPlayIntentSetSpeed(1.5).speedValue).assertEqual(1.5);
      expect(regexCastRuleIntentRefresh().kind).assertEqual('Refresh');
      expect(regexCastRuleIntentShowEdit(7).ruleId).assertEqual(7);
      console.info('[ContractCompile] 49 个 Intent 工厂 kind 校验通过');
    });

    it('枚举与常量取值固定', 0, () => {
      expect(RssSourceDebugTarget.Search).assertEqual(0);
      expect(RssSourceDebugTarget.Sort).assertEqual(1);
      expect(RssSourceDebugTarget.Content).assertEqual(2);
      expect(ActiveField.Name).assertEqual(0);
      expect(ActiveField.None).assertEqual(1);
      expect(ActiveField.Pattern).assertEqual(2);
      expect(IMPORT_STATE_IDLE).assertEqual('Idle');
      expect(labConfigEffectSharePageEstimateDiagnostics('t').kind).assertEqual('SharePageEstimateDiagnostics');
      expect(aboutEffectOpenUrl('u').kind).assertEqual('OpenUrl');
      expect(aiChatEffectShowMessage('m').kind).assertEqual('ShowMessage');
      expect(onboardingEffectNavigateHome().kind).assertEqual('NavigateHome');
      expect(UpdateMode.UPDATE).assertEqual(0);
      expect(UpdateMode.VIEW_LOG).assertEqual(1);
      expect(voiceEffectEffectOpenImporter().kind).assertEqual('OpenImporter');
      expect(ttsCacheDialogClearAll().kind).assertEqual('ClearAll');
      expect(TtsCacheTab.FILES).assertEqual(0);
      expect(TtsCacheTab.LOGS).assertEqual(1);
      expect(CastingSubjectKind.NARRATOR).assertEqual(0);
      expect(CastingSubjectKind.CHARACTER).assertEqual(4);
      expect(txtTocRuleIsSearch(emptyTxtTocRuleUiState())).assertFalse();
      expect(aiConfigEffectShowMessage('m').kind).assertEqual('ShowMessage');
      expect(aiModelEditEffectNavigateBack().kind).assertEqual('NavigateBack');
      expect(aiProviderEditEffectRequestLocalNetworkPermission().kind).assertEqual('RequestLocalNetworkPermission');
      expect(dictRuleUiIsSearch(emptyDictRuleUiState())).assertFalse();
      const sampleDictRule: DictRule = { name: 'n', urlRule: '', showRule: '', enabled: true, sortNumber: 0 };
      expect(dictRuleIntentSaveRule(sampleDictRule, true).kind).assertEqual('SaveRule');
      expect(bookSourceDebugEffectShowMessage('m').kind).assertEqual('ShowMessage');
      expect(mainEffectNavigateToAbout().kind).assertEqual('NavigateToAbout');
      expect(mainCustomIconPath(emptyMainUiState(), 'home')).assertEqual('');
      expect(bookSourceEditEffectOpenDebug('u').kind).assertEqual('OpenDebug');
      expect(bookSourceEditTabTitle('Base')).assertEqual('基本');
      expect(BOOK_SOURCE_EDIT_TABS.length).assertEqual(6);
      expect(rssSourceEditEffectDebug('u').kind).assertEqual('Debug');
      expect(rssSourceEditTabTitle('WebView')).assertEqual('网页');
      expect(RSS_SOURCE_EDIT_TABS.length).assertEqual(4);
      expect(txtTocRulePreviewEffectOpenManagePage().kind).assertEqual('OpenManagePage');
      expect(txtTocRulePreviewFilteredRules(emptyTxtTocRulePreviewUiState()).length).assertEqual(0);
      expect(changeChapterSourceEffectDismiss().kind).assertEqual('Dismiss');
      expect(scopeUiStateDefault().isAll).assertTrue();
      expect(readAloudPlayerEffectReturnToClassic().kind).assertEqual('ReturnToClassic');
      expect(readAloudPlayerSheetTimer().kind).assertEqual('Timer');
      expect(CustomThemeColorSlot.LabelContainerNight).assertEqual(11);
      expect(customThemeEffectApplyLegacyPrimarySeed(0xFF00FF00).color).assertEqual(0xFF00FF00);
      expect(tagGroupRuleUiIsSearch(emptyTagGroupRuleUiState())).assertFalse();
      expect(coverAlbumDialogCreate().kind).assertEqual('Create');
      expect(privateConfigEffectRequestBiometricEnvelope().kind).assertEqual('RequestBiometricEnvelope');
      expect(privateConfigBiometricSupported(emptyPrivateConfigUiState())).assertFalse();
      expect(highlightTagRuleEffectShowMessage('m').kind).assertEqual('ShowMessage');
      expect(backupConfigSheet('BackupOptions').kind).assertEqual('BackupOptions');
      expect(backupConfigEffectShowMessage('k', undefined).messageResKey).assertEqual('k');
      expect(emptyReadAiUiState().chapterSummary.chapterIndex).assertEqual(-1);
      expect(BackgroundImageTarget.Item).assertEqual(2);
      expect(ContainerBackgroundTarget.Item).assertEqual(1);
      expect(ThemeTimeField.EyeProtectionEnd).assertEqual(1);
      expect(themeConfigDialogTimePicker(ThemeTimeField.EyeProtectionStart, '22:00').kind).assertEqual('TimePicker');
      expect(themeConfigEffectShowToast('k').stringResKey).assertEqual('k');
      expect(emptyThemeConfigUiState().fontFolder).assertEqual('');
      expect(eyeProtectionUiStateDefault().intensity).assertEqual(50);
      expect(eyeProtectionUiStateDefault().startTime).assertEqual('22:00');
      expect(eyeProtectionConfigured(eyeProtectionUiStateDefault())).assertFalse();
      expect(readConfigSheetPageKeys().kind).assertEqual('PageKeys');
      expect(emptyReadConfigUiState().progressBarBehavior).assertEqual('page');
      expect(emptyReadConfigUiState().maxLengthWithNoToc).assertEqual(3000);
      expect(emptyReadConfigUiState().readMenuBlurAlpha).assertEqual(85);
      expect(readConfigEffectSettingsUpdateFailed('m').message).assertEqual('m');
      expect(PlayStatus.PAUSE).assertEqual(3);
      expect(AudioPlayMode.LIST_LOOP).assertEqual(3);
      expect(audioPlayModeNext(AudioPlayMode.RANDOM)).assertEqual(AudioPlayMode.LIST_LOOP);
      expect(ReadAloudBgMode.Blur).assertEqual(1);
      expect(CoverRatio.Unrestricted).assertEqual(3);
      expect(audioPlayIsPlaying(emptyAudioPlayUiState())).assertFalse();
      expect(audioPlaySheetTimer().kind).assertEqual('Timer');
      expect(audioPlayEffectShowToast('m').textValue).assertEqual('m');
      expect(regexCastRuleEffectShowToast('m').message).assertEqual('m');
      expect(regexCastRuleHolder(regexCastRule(), true).isNew).assertTrue();
      expect(castOption('k', 'l').label).assertEqual('l');
      expect(castMemberUi('v', 'd', 'e', true).checked).assertTrue();
      expect(expandedPoolUi('p').memberQuery).assertEqual('');
      expect(withExpandedPool([], 'p', (it) => it).length).assertEqual(0);
      expect(groupEditDialogState(undefined, '', 'n').errorResKey === undefined).assertTrue();
      expect(emptyMultiRoleRuleUiState().tab).assertEqual(CastTab.Pools);
      expect(CastTab.Assignments).assertEqual(1);
      expect(CastImportSource.MultiTts).assertEqual(1);
      expect(multiRoleRuleIntentSwitchTab(CastTab.Assignments).numberValue).assertEqual(1);
      expect(multiRoleRuleIntentSavePool(undefined, 'n', 'g').secondText).assertEqual('n');
      expect(multiRoleRuleIntentSavePool('p1', 'n', 'g').textValue).assertEqual('p1');
      expect(multiRoleRuleIntentMoveItem(2, 5).secondNumber).assertEqual(5);
      expect(poolEditDialogState(undefined, 'n', '').name).assertEqual('n');
      expect(ttsServerPreviewUi(['a'], 3, 1, 2, CastImportSource.TtsServer).voiceCount).assertEqual(3);
      expect(multiRoleRuleEffectOpenPoolsPicker().kind).assertEqual('OpenPoolsPicker');
      expect(multiRoleRuleEffectSavePoolsTo('f.json').fileName).assertEqual('f.json');
      expect(multiRoleRuleIntentExportPoolsTo('x.json').textValue).assertEqual('x.json');
      expect(emptyCloudTtsUiState().loading).assertTrue();
      expect(emptyCloudTtsUiState().selectedTab).assertEqual(CloudTtsTab.Voices);
      expect(CloudTtsTab.Engines).assertEqual(1);
      expect(cloudTtsIntentSelectTab(CloudTtsTab.Engines).numberValue).assertEqual(1);
      expect(cloudTtsIntentPreviewVoice('v1').secondText).assertEqual('');
      expect(cloudTtsIntentPreviewVoice('v1', 'hi').secondText).assertEqual('hi');
      expect(cloudTtsEffectPlayPreview('/p/a.mp3').path).assertEqual('/p/a.mp3');
      expect(cloudTtsDialogDeleteVoices(['a', 'b'], 2).count).assertEqual(2);
      expect(cloudTtsDialogDefaultEngineScope('v', 't').scopeTitle).assertEqual('t');
      expect(cloudTtsEngineEditorUi().provider).assertEqual('mimo');
      expect(cloudTtsEngineEditorUi().optionsJson).assertEqual('{}');
      expect(ttsVoicePresetEditorUi().automaticEmotion).assertTrue();
      expect(ttsVoicePresetEditorUi().speed).assertEqual('1.0');
      expect(voicePoolPickerUi([], 'l', []).voiceLabel).assertEqual('l');
      expect(emptyBgmPoolUiState().loading).assertTrue();
      expect(emptyBgmPoolUiState().selectedTab).assertEqual(BgmPoolTab.Pools);
      expect(BgmPoolTab.Library).assertEqual(1);
      expect(emptyBgmPoolUiState().fadeIn).assertTrue();
      expect(bgmPoolIntentSelectTab(BgmPoolTab.Library).numberValue).assertEqual(1);
      expect(bgmPoolIntentSetTrackVolume('t', 0.4).volumeValue).assertEqual(0.4);
      expect(bgmPoolIntentFilesPicked(['/a.mp3', '/b.mp3']).paths.length).assertEqual(2);
      expect(bgmTrackUi('i', 'n', 's', true, false, '/p').volume).assertEqual(1);
      expect(bgmPoolEffectPlay('i', '/p', 0.5).volume).assertEqual(0.5);
      expect(emptyCoverConfigUiState().settings.restrictCoverRatio).assertTrue();
      expect(emptyCoverConfigUiState().settings.textColor).assertEqual(-16777216);
      expect(emptyCoverConfigUiState().settings.textColorDark).assertEqual(-1);
      expect(emptyCoverConfigUiState().rule.enabled).assertFalse();
      expect(coverConfigIntentSetLoadOnlyOnWifi(true).boolValue).assertTrue();
      expect(coverConfigIntentSetTextColor(255).numberValue).assertEqual(255);
      expect(coverConfigSheetColor(CoverColorField.ShadowDark).field).assertEqual(3);
      expect(coverConfigEffectShowToast('k').stringResKey).assertEqual('k');
      expect(CoverColorField.TextDark).assertEqual(2);
      expect(emptyAiAutoGroupUiState().phase).assertEqual(AiAutoGroupPhase.Preflight);
      expect(emptyAiAutoGroupUiState().incrementalOnly).assertTrue();
      expect(AiAutoGroupPhase.Error).assertEqual(7);
      expect(AiAutoGroupMessage.GroupNameRequired).assertEqual(3);
      expect(aiAutoGroupIntentStartSession(9).numberValue).assertEqual(9);
      expect(aiAutoGroupIntentRenameGroup('k', 'n').secondText).assertEqual('n');
      expect(aiAutoGroupErrorUnexpected('d').detail).assertEqual('d');
      expect(aiAutoGroupEffectShowError(aiAutoGroupErrorUnexpected(undefined)).kind).assertEqual('ShowError');
      expect(aiAutoGroupAssignedBookCount(emptyAiAutoGroupUiState())).assertEqual(0);
      expect(aiAutoGroupNewGroupCount(emptyAiAutoGroupUiState())).assertEqual(0);
      expect(aiAutoGroupGroupUi('k', 'n', 'd', true).books.length).assertEqual(0);
      expect(aiAutoGroupApplyResultUi(1, 2, 3, 4).updatedBookCount).assertEqual(3);
      expect(emptyBookSourceUiState().sort).assertEqual(BookSourceSort.Default);
      expect(bookSourceCheckOptionsUiDefault().timeoutSeconds).assertEqual(180);
      expect(bookSourceIsLoading(emptyBookSourceUiState())).assertTrue();
      expect(bookSourceIsSearch(emptyBookSourceUiState())).assertFalse();
      expect(BookSourceSort.Respond).assertEqual(6);
      expect(bookSourceIntentSetSearchMode(true).boolValue).assertTrue();
      expect(bookSourceIntentStartCheck(['a'], 'k', bookSourceCheckOptionsUiDefault()).textValue).assertEqual('k');
      expect(bookSourceEffectShowSnackbar('m').kind).assertEqual('ShowSnackbar');
      expect(emptyHomeUiState().dailyGoalMinutes).assertEqual(30);
      expect(emptyHomeUiState().isBackupLoading).assertTrue();
      expect(emptyHomeUiState().visibleSections.length).assertEqual(6);
      expect(homeBackupDestinationMode(HomeBackupDestination.LocalAndWebDav)).assertEqual('both');
      expect(homeBackupDestinationMode(HomeBackupDestination.WebDav)).assertEqual('webdav');
      expect(homeIntentSetSectionVisible('dailyGoal', false).boolValue).assertFalse();
      expect(homeDialogSetReadingGoal(45).currentMinutes).assertEqual(45);
      expect(homeSheetBackupOptions().kind).assertEqual('BackupOptions');
      expect(homeEffectShowMessage('k').messageResKey).assertEqual('k');
      expect(emptySourceLoginUiState().loading).assertTrue();
      expect(emptySourceLoginUiState().mode).assertEqual(SourceLoginMode.Form);
      expect(SourceLoginType.AudioBook).assertEqual(4);
      expect(sourceLoginIntentInitialize(SourceLoginType.RssSource).type).assertEqual(SourceLoginType.RssSource);
      expect(sourceLoginIntentValueChanged('k', 'v').secondText).assertEqual('v');
      expect(sourceLoginSheetLog().kind).assertEqual('Log');
      expect(loginRowLayoutUiDefault().basisPercent).assertEqual(-1);
      expect(loginRowUiText('k', 't', undefined, loginRowLayoutUiDefault(), true).password).assertTrue();
      expect(sourceLoginEffectShowMessage('m').kind).assertEqual('ShowMessage');
      expect(emptyReplaceRuleUiState().sortMode).assertEqual('desc');
      expect(emptyReplaceRuleUiState().replaceEnabled).assertFalse();
      expect(replaceRuleIsSearch(emptyReplaceRuleUiState())).assertFalse();
      expect(replaceRuleIsLoading(emptyReplaceRuleUiState())).assertFalse();
      expect(contentProcessConfigUiStateDefault().items.length).assertEqual(0);
      expect(replaceRuleIntentSetSearchMode(true).boolValue).assertTrue();
      expect(replaceRuleIntentMoveItem(1, 2).secondNumber).assertEqual(2);
      expect(replaceRuleEffectOpenReplaceEditor(7).id).assertEqual(7);
      expect(replaceRuleItemUiToEntity({
        id: 1, name: 'n', isEnabled: true, pattern: 'p', replacement: 'r',
        scopeTitle: false, scopeContent: false, isRegex: false,
        timeoutMillisecond: 0, order: 0
      }).group).assertEqual('');
      expect(emptyOtherConfigUiState().webPort).assertEqual(1122);
      expect(emptyOtherConfigUiState().sourceEditMaxLine).assertEqual(OTHER_CONFIG_SOURCE_EDIT_MAX_LINE);
      expect(emptyOtherConfigUiState().replaceEnableDefault).assertTrue();
      expect(otherConfigIntentLanguageChanged('zh').textValue).assertEqual('zh');
      expect(otherConfigIntentWebPortChanged(9090).numberValue).assertEqual(9090);
      expect(otherConfigEffectRestartApp().kind).assertEqual('RestartApp');
      expect(otherConfigOverlayFilePicker().kind).assertEqual('FilePicker');
      expect(otherConfigMessageIsResource(otherConfigMessageResource(1, 'k'))).assertTrue();
      expect(directLinkRuleUiSummary({
        uploadUrl: '', downloadUrlRule: '', summary: 's', compress: false
      })).assertEqual('s');
      // ---- BookInfoContract（上游 ui/book/info/BookInfoContract.kt 397 行）----
      expect(emptyBookInfoUiState().sheet.kind).assertEqual('None');
      expect(emptyBookInfoUiState().dialog === undefined).assertTrue();
      expect(emptyBookInfoUiState().deleteAlertEnabled).assertTrue();
      expect(emptyBookInfoUiState().bookInfoNetworkCoverBackground).assertEqual('on');
      expect(emptyBookInfoUiState().showMangaUi).assertTrue();
      expect(emptyBookInfoUiState().privateAccess.isEnabled).assertFalse();
      expect(emptyBookInfoUiState().shelfDuplicates.length).assertEqual(0);
      expect(bookInfoSheetNone().kind).assertEqual('None');
      expect(bookInfoSheetReadRecord().kind).assertEqual('ReadRecord');
      expect(bookInfoEffectOpenToc('u').bookUrl).assertEqual('u');
      expect(bookInfoDialogEditRemark(undefined).kind).assertEqual('EditRemark');
      expect(BookInfoMenuAction.CustomButton).assertEqual(0);
      expect(BookInfoMenuAction.TogglePrivate).assertEqual(19);
      expect(bookInfoIntentSimple('DismissSheet').kind).assertEqual('DismissSheet');
      expect(bookInfoIntentMenuAction(BookInfoMenuAction.ClearCache).menuAction)
        .assertEqual(BookInfoMenuAction.ClearCache);
      expect(bookInfoEffectFinish(undefined, false).kind).assertEqual('Finish');
      expect(bookInfoCallbackSearch('k').keyword).assertEqual('k');
      // ---- MangaReaderContract（上游 ui/book/manga/MangaReaderContract.kt 402 行）----
      expect(emptyMangaReaderUiState().isLoading).assertTrue();
      expect(emptyMangaReaderUiState().inBookshelf).assertTrue();
      expect(emptyMangaReaderUiState().confirmAddToShelf).assertTrue();
      expect(emptyMangaReaderUiState().pages.length).assertEqual(0);
      expect(mangaReaderSettingsDefault().scrollMode).assertEqual(MANGA_SCROLL_WEBTOON);
      expect(mangaReaderSettingsDefault().backgroundColor).assertEqual(0xFF000000);
      expect(mangaReaderSettingsDefault().menuSeedColor).assertEqual(0xFF6750A4);
      expect(mangaReaderSettingsDefault().menuPaletteStyle).assertEqual('tonalSpot');
      expect(mangaReaderSettingsDefault().eInkThreshold).assertEqual(150);
      expect(mangaReaderSettingsDefault().preDownloadCount).assertEqual(10);
      expect(mangaReaderSettingsDefault().autoReadSpeed).assertEqual(3);
      expect(mangaReaderSettingsDefault().clickActions.length).assertEqual(9);
      expect(mangaReaderSettingsDefault().clickActions[0]).assertEqual(-1);
      expect(mangaReaderSettingsDefault().clickActions[2]).assertEqual(1);
      const mangaPage = mangaReaderItemPage(
        'page:0:0:u', 'u', 'b', 0, 3, 0, 5, 'c', 's', mangaPageLoadReady(), 0
      );
      expect(mangaReaderItemIsPage(mangaPage)).assertTrue();
      expect(mangaPage.kind).assertEqual('Page');
      // 旧回调作废：requestId 不匹配时原样返回
      const staleResult = reduceMangaImageLoad(
        mangaPage, mangaPageRequestId('b', 'page:0:0:u', 9), mangaPageLoadLoading(), false
      );
      expect(staleResult.loadState.kind).assertEqual('Ready');
      // 已 Ready 的图不被非 force 的 Loading 回退
      const notReverted = reduceMangaImageLoad(
        mangaPage, mangaPageRequestId('b', 'page:0:0:u', 0), mangaPageLoadLoading(40), false
      );
      expect(notReverted.loadState.kind).assertEqual('Ready');
      // 保留已有百分比
      const loadingPage = mangaReaderItemPage(
        'page:0:1:u', 'u', 'b', 0, 3, 1, 5, 'c', 's', mangaPageLoadLoading(70), 0
      );
      const keptProgress = reduceMangaImageLoad(
        loadingPage, mangaPageRequestId('b', 'page:0:1:u', 0), mangaPageLoadLoading(), false
      );
      expect(keptProgress.loadState.kind).assertEqual('Loading');
      expect(keptProgress.loadState.progress).assertEqual(70);
      expect(mangaReaderIntentOpenChapter(2, 7).numberValue).assertEqual(2);
      expect(mangaReaderIntentOpenChapter(2, 7).secondNumber).assertEqual(7);
      expect(mangaReaderIntentUpdateSetting('EINK_THRESHOLD', 200).numberValue).assertEqual(200);
      expect(mangaReaderEffectFinish(true).boolValue).assertTrue();
      expect(mangaReaderTextResource('manga_reader_loading_next', []).kind).assertEqual('Resource');
      expect(mangaReaderSheetPageActions('k', undefined, false).kind).assertEqual('PageActions');
      expect(mangaReaderDialogConfirmPay('c').chapterName).assertEqual('c');
      expect(mangaScrollRequest(1, 2, false).itemIndex).assertEqual(2);
      // ---- ReadBookContract（上游 ui/book/read/ReadBookContract.kt 2083 行）----
      expect(emptyReadBookUiState().inBookshelf).assertTrue();
      expect(emptyReadBookUiState().isLocalBook).assertTrue();
      expect(emptyReadBookUiState().readAloudFollow).assertTrue();
      expect(emptyReadBookUiState().preDownloadNum).assertEqual(10);
      expect(emptyReadBookUiState().preSynthesisConcurrency).assertEqual(3);
      expect(emptyReadBookUiState().audioCacheCleanTime).assertEqual(10);
      expect(emptyReadBookUiState().showReadAloudCapsule).assertTrue();
      expect(emptyReadBookUiState().useMultiSpeaker).assertTrue();
      expect(emptyReadBookUiState().bgmVolume).assertEqual(1);
      expect(emptyReadBookUiState().readAloudTtsSpeechRate).assertEqual(10);
      expect(emptyReadBookUiState().speechAnalysisMode).assertEqual('rule');
      expect(emptyReadBookUiState().defaultReadAloudInterface)
        .assertEqual(DEFAULT_READ_ALOUD_INTERFACE_CLASSIC);
      expect(emptyReadBookUiState().speechAnalysisReasoningLevel)
        .assertEqual(AI_REASONING_LEVEL_OFF_STORAGE);
      expect(emptyReadBookUiState().searchResultList.length).assertEqual(0);
      // 菜单栈：默认只有 Main，不能后退
      expect(readBookMenuStateDefault().routeStack.length).assertEqual(1);
      expect(readBookMenuCurrentRoute(readBookMenuStateDefault())).assertEqual('Main');
      expect(readBookMenuCanNavigateBack(readBookMenuStateDefault())).assertFalse();
      // 阅读样式默认值
      expect(readBookStyleConfigDefault().styleName).assertEqual('文字');
      expect(readBookStyleConfigDefault().bgStr).assertEqual('#EEEEEE');
      expect(readBookStyleConfigDefault().bgStrNight).assertEqual('#000000');
      expect(readBookStyleConfigDefault().textSize).assertEqual(20);
      expect(readBookStyleConfigDefault().pageAnimSpeed).assertEqual(2);
      expect(readBookStyleConfigDefault().gridColumns).assertEqual(4);
      expect(readBookStyleIsDayBgImage(readBookStyleConfigDefault())).assertFalse();
      // 排版面板默认值
      expect(readSheetConfigUiStateDefault().paragraphIndentCount).assertEqual(2);
      expect(readSheetConfigUiStateDefault().titleSizeRelative).assertTrue();
      expect(readSheetConfigUiStateDefault().headerFontSize).assertEqual(12);
      expect(readSheetConfigUiStateDefault().textFullJustify).assertTrue();
      // 进度条 / 菜单配置默认值
      expect(readSeekUiStateDefault().seekMax).assertEqual(0);
      expect(readMenuConfigDefault().readMenuIconItemsPerRow).assertEqual(5);
      expect(readMenuConfigDefault().readMenuIconRowCount).assertEqual(1);
      expect(readMenuConfigDefault().readMenuFloatingBottomBar).assertTrue();
      expect(readMenuConfigDefault().readMenuBlurAlpha).assertEqual(85);
      expect(readMenuConfigDefault().readMenuBlurRadius).assertEqual(24);
      expect(readMenuConfigDefault().readMenuLensRadius).assertEqual(24);
      expect(readMenuConfigDefault().titleBarIconPosition).assertEqual(3);
      expect(readMenuConfigDefault().brightnessAuto).assertTrue();
      expect(readMenuConfigDefault().readBrightness).assertEqual(100);
      expect(READ_MENU_BLUR_MODE_LIQUID_GLASS).assertEqual(1);
      expect(READ_MENU_BLUR_STYLE_PROGRESSIVE).assertEqual(1);
      // 初始化请求
      expect(readBookInitRequestDefault().inBookshelf).assertTrue();
      expect(readBookInitRequestDefault().chapterIndex).assertEqual(-1);
      expect(readBookInitRequestDefault().chapterPos).assertEqual(-1);
      // Sheet / Dialog
      expect(readBookSheetSimple('MoreActions').kind).assertEqual('MoreActions');
      expect(readBookSheetBookmark(undefined, -1).thirdNumber).assertEqual(-1);
      expect(readBookDialogSimple('RestoreLastBookProgress').kind)
        .assertEqual('RestoreLastBookProgress');
      expect(readBookDialogConfirmChapterPay('c').textValue).assertEqual('c');
      // Intent
      expect(readBookIntentSimple('ToggleMenu').kind).assertEqual('ToggleMenu');
      expect(readBookIntentOpenChapter(3, 42).numberValue).assertEqual(3);
      expect(readBookIntentOpenChapter(3, 42).secondNumber).assertEqual(42);
      expect(readBookIntentNumber('SetBrightness', 66).numberValue).assertEqual(66);
      expect(readBookIntentBool('TextSelectAbleChanged', true).boolValue).assertTrue();
      const cfgIntent = readBookIntentUpdateConfig(readBookConfigUpdateNumber('TextSize', 24));
      expect(cfgIntent.kind).assertEqual('UpdateConfig');
      const cfgUpdate = cfgIntent.update;
      expect(cfgUpdate === undefined).assertFalse();
      if (cfgUpdate !== undefined) {
        expect(cfgUpdate.numberValue).assertEqual(24);
        expect(cfgUpdate.kind).assertEqual('TextSize');
        expect(cfgUpdate.actions.size).assertEqual(2);
      }
      // Effect
      expect(readBookEffectSimple('Finish').kind).assertEqual('Finish');
      expect(readBookEffectMessage('ShowToast', 'm').message).assertEqual('m');
      expect(readBookEffectUpContent(5, true, false).secondBool).assertFalse();
      expect(readBookEffectOpenBookInfo('n', 'a', 'u').thirdText).assertEqual('u');
      expect(readBookEffectOpenWebView('t', 'u', undefined, undefined, undefined, undefined)
        .html === undefined).assertTrue();
      // ConfigUpdate 的 actions 必须与上游逐分支一致
      const sizeActions = readBookConfigUpdateActions('TextSize');
      expect(sizeActions.has('UpdateChapterStyle')).assertTrue();
      expect(sizeActions.has('ReloadContent')).assertTrue();
      expect(sizeActions.size).assertEqual(2);
      const boldActions = readBookConfigUpdateActions('TextBold');
      expect(boldActions.has('InvalidateTextPage')).assertTrue();
      expect(boldActions.has('ReloadContent')).assertFalse();
      expect(boldActions.size).assertEqual(3);
      const textColorActions = readBookConfigUpdateActions('TextColor');
      expect(textColorActions.has('UpdateStyle')).assertTrue();
      expect(textColorActions.has('SubmitRenderTask')).assertTrue();
      expect(textColorActions.has('ReloadContent')).assertFalse();
      expect(textColorActions.size).assertEqual(4);
      const titleColorActions = readBookConfigUpdateActions('TitleColor');
      expect(titleColorActions.has('UpdateChapterStyle')).assertTrue();
      expect(titleColorActions.has('ReloadContent')).assertTrue();
      expect(titleColorActions.size).assertEqual(2);
      const styleSelectActions = readBookConfigUpdateActions('StyleSelect');
      expect(styleSelectActions.size).assertEqual(6);
      expect(styleSelectActions.has('RefreshInlineImages')).assertTrue();
      const pageAnimActions = readBookConfigUpdateActions('PageAnim');
      expect(pageAnimActions.size).assertEqual(3);
      expect(readBookConfigUpdateActions('PageAnimSpeed').size).assertEqual(0);
      expect(readBookConfigUpdateActions('MenuAccentColor').size).assertEqual(0);
      expect(readBookConfigUpdateActions('MenuBgColor').size).assertEqual(1);
      expect(readBookConfigUpdateActions('OptimizeRender').size).assertEqual(2);
      expect(readBookConfigUpdateActions('Underline').size).assertEqual(3);
      expect(readBookConfigUpdateActions('DottedBase').size).assertEqual(3);
      expect(readBookConfigUpdateActions('PaddingTop').size).assertEqual(2);
      expect(readBookConfigUpdateActions('BgAlpha').size).assertEqual(1);
      expect(readBookConfigUpdateActions('UseUnderlineGlobal').size).assertEqual(1);
      expect(readBookConfigUpdateActions('DoubleHorizontalPage').size).assertEqual(2);
      expect(readBookConfigUpdateActions('HideStatusBar').size).assertEqual(2);
      expect(readBookConfigUpdateActions('PaddingDisplayCutouts').size).assertEqual(1);
      expect(readBookConfigUpdateActions('TipHeaderLeft').size).assertEqual(3);
      expect(readBookConfigUpdateActions('CustomTipFooterRight').size).assertEqual(3);
      expect(readBookConfigUpdateActions('AutoReadSpeed').size).assertEqual(0);
      expect(readBookConfigUpdateActions('ChineseConverterType').size).assertEqual(2);
      expect(HEADER_FOOTER_TIP_ACTIONS.length).assertEqual(3);
      // 按钮 / 更多动作 id 清单
      expect(READ_BOOK_BUTTON_IDS.length).assertEqual(22);
      expect(MORE_ACTION_IDS.length).assertEqual(28);
      expect(READ_BOOK_BUTTON_IDS[0]).assertEqual('ai_chat');
      expect(MORE_ACTION_IDS[0]).assertEqual('source_custom_button');
      // 枚举
      expect(TranslationChapterStatus.Idle).assertEqual(0);
      expect(TranslationChapterStatus.Failed).assertEqual(4);
      expect(ReaderBookSheetTab.Info).assertEqual(0);
      expect(ReadAloudSubPage.VoicePool).assertEqual(0);
      console.info('[ContractCompile] 枚举与常量校验通过');
    });

    /**
     * 有声书引擎护栏：强制 `model/AudioPlay.ets` 与 `background/AudioPlayService.ets`
     * 进编译图。断言的是「能读到初始值」，不是业务正确性（业务正确性在上机验证里）。
     */
    it('有声书引擎可构造且初始状态对齐上游', 0, () => {
      // 上游 `AudioPlay.playMode` 初值 LIST_END_STOP、`speed` 初值 1f、`status` 初值 STOP。
      expect(AudioPlay.playMode()).assertEqual(AudioPlayMode.LIST_END_STOP);
      expect(AudioPlay.speed()).assertEqual(1);
      expect(AudioPlay.status()).assertEqual(PlayStatus.STOP);
      expect(AudioPlay.chapterSize()).assertEqual(0);
      expect(AudioPlay.simulatedChapterSize()).assertEqual(0);
      expect(AudioPlay.durChapterIndex()).assertEqual(0);
      expect(AudioPlay.durChapterPos()).assertEqual(0);
      expect(AudioPlay.durPlayUrl()).assertEqual('');
      expect(AudioPlay.durAudioSize()).assertEqual(0);
      expect(AudioPlay.inBookshelf()).assertFalse();
      // 上游 `isPlayToEnd() = durChapterIndex + 1 == simulatedChapterSize && durChapterPos == durAudioSize`：
      // 初始 0+1 != 0，所以为假。
      expect(AudioPlay.isPlayToEnd()).assertFalse();
      // 上游 `AudioPlayService.pause` 初值 true（服务刚起、还没开始播）。
      expect(AudioPlayService.isPaused()).assertTrue();
      expect(AudioPlayService.isRun()).assertFalse();
      expect(AudioPlayService.timeMinute()).assertEqual(0);
      expect(AudioPlayService.currentUrl()).assertEqual('');
      // 回调可注册可清空（上游 `AudioPlay.callback` 是公开 var）。
      // ArkTS 不允许无类型对象字面量，用一个具名类实现接口。
      AudioPlay.setCallback(new AudioPlayCallbackStub());
      AudioPlay.setCallback(undefined);
      console.info('[ContractCompile] 有声书引擎护栏通过');
    });

    /**
     * 有声书播放页状态层护栏：强制 `viewmodel/AudioPlayCoordinator.ets` 与
     * `viewmodel/AudioPlayViewModel.ets` 进编译图。
     *
     * 断言的是纯函数与初始快照，不是播放正确性（那要上机）。
     */
    it('有声书播放页状态层可构造且歌词解析对齐上游', 0, () => {
      // 上游 `AudioPlayViewModel.kt:363 parseAudioLyrics`：毫秒按小数位长度换算。
      const lines = parseAudioLyrics('[00:01.5]第一句\n[00:12.34]第二句\n[01:02.345]第三句');
      expect(lines.length).assertEqual(3);
      expect(lines[0].timestampMs).assertEqual(1500);
      expect(lines[0].text).assertEqual('第一句');
      expect(lines[1].timestampMs).assertEqual(12340);
      expect(lines[2].timestampMs).assertEqual(62345);
      // 一句带多个时间标签时取最后一个标签之后的文本（上游 `matches.last()`）。
      const multi = parseAudioLyrics('[00:01.00][00:31.00]重复句');
      expect(multi.length).assertEqual(2);
      expect(multi[0].text).assertEqual('重复句');
      expect(multi[1].timestampMs).assertEqual(31000);
      // 无时间标签的行与空歌词都返回空表。
      expect(parseAudioLyrics('没有标签').length).assertEqual(0);
      expect(parseAudioLyrics(undefined).length).assertEqual(0);
      // 上游 `AudioPlayScreen.kt` 的文案映射。
      expect(playModeContentDescription(AudioPlayMode.LIST_END_STOP)).assertEqual('顺序播放');
      expect(playModeContentDescription(AudioPlayMode.SINGLE_LOOP)).assertEqual('单曲循环');
      expect(playModeContentDescription(AudioPlayMode.RANDOM)).assertEqual('随机播放');
      expect(playModeContentDescription(AudioPlayMode.LIST_LOOP)).assertEqual('列表循环');
      expect(playerBgModeLabel(ReadAloudBgMode.Solid)).assertEqual('纯色背景');
      expect(playerBgModeLabel(ReadAloudBgMode.Blur)).assertEqual('模糊背景');
      expect(playerBgModeLabel(ReadAloudBgMode.FlowingLight)).assertEqual('流光背景');
      expect(playerBgModeLabel(ReadAloudBgMode.Transparent)).assertEqual('透明背景');
      // 协调器初始快照：上游 `snapshot()` 里 chapters 为空、书字段全空串。
      const coordinator = new AudioPlayCoordinator();
      const snapshot: AudioPlaySourceState = coordinator.snapshot();
      expect(snapshot.book.bookUrl).assertEqual('');
      expect(snapshot.book.status).assertEqual(PlayStatus.STOP);
      expect(snapshot.book.canPrevious).assertFalse();
      expect(snapshot.chapters.length).assertEqual(0);
      expect(coordinator.isLoading()).assertFalse();
      // ViewModel 初始状态对齐上游 `emptyAudioPlayUiState()`。
      const viewModel = new AudioPlayViewModel(coordinator);
      expect(viewModel.currentState().bookUrl).assertEqual('');
      expect(viewModel.currentState().bgMode).assertEqual(ReadAloudBgMode.Blur);
      expect(viewModel.currentState().coverRatio).assertEqual(CoverRatio.Unrestricted);
      viewModel.dispose();
      console.info('[ContractCompile] 有声书播放页状态层护栏通过');
    });

    /**
     * 阅读设置页状态层护栏：强制 `viewmodel/ReadConfigViewModel.ets` 进编译图。
     *
     * 断言的是纯函数与默认值，不是设置读写正确性（那要上机）。
     */
    it('阅读设置页状态层可构造且默认值对齐上游 ReadSettings', 0, () => {
      // 上游 `ReadSettings.kt` 默认值：夹取前原样带出（clone 只复制，不填默认）。
      const readSettings = cloneReadSettings({});
      expect(readSettings.maxLengthWithNoToc).assertUndefined();
      expect(readSettings.pageTouchSlop).assertUndefined();
      // 上游 `ThemeSettings.kt` 护眼六项默认值。
      const themeSettings = cloneThemeSettings({});
      expect(themeSettings.eyeProtectionEnabled).assertUndefined();
      // 护眼六项缺省回落（`eyeProtectionUiStateOf` 的 `??` 兜底）。
      const eye = eyeProtectionUiStateOf(themeSettings);
      expect(eye.enabled).assertFalse();
      expect(eye.intensity).assertEqual(50);
      expect(eye.autoNight).assertFalse();
      expect(eye.schedule).assertFalse();
      expect(eye.startTime).assertEqual('22:00');
      expect(eye.endTime).assertEqual('07:00');
      // 有值时按设置带出。
      const eyeSet = eyeProtectionUiStateOf({
        eyeProtectionEnabled: true,
        colorTemperature: 33,
        eyeProtectionAutoNight: true,
        eyeProtectionSchedule: true,
        eyeProtectionStartTime: '21:30',
        eyeProtectionEndTime: '06:30'
      });
      expect(eyeSet.enabled).assertTrue();
      expect(eyeSet.intensity).assertEqual(33);
      expect(eyeSet.startTime).assertEqual('21:30');
      // `readConfigUiStateOf` 把 ReadSettings 铺进 UiState，缺字段按上游默认值补。
      const uiState = readConfigUiStateOf({ maxLengthWithNoToc: 8000, pageTouchSlop: 12 }, undefined, eye);
      expect(uiState.maxLengthWithNoToc).assertEqual(8000);
      expect(uiState.pageTouchSlop).assertEqual(12);
      expect(uiState.eyeProtection.intensity).assertEqual(50);
      expect(uiState.activeSheet).assertUndefined();
      // 上游 `ReadSettings.kt` 的默认值：未设置时按这些值展示。
      const defaults = readConfigUiStateOf({}, undefined, eye);
      expect(defaults.screenOrientation).assertEqual('0');
      expect(defaults.titleBarMode).assertEqual('1');
      expect(defaults.progressBarBehavior).assertEqual('page');
      expect(defaults.maxLengthWithNoToc).assertEqual(3000);
      expect(defaults.readBodyToLh).assertTrue();
      expect(defaults.textFullJustify).assertTrue();
      expect(defaults.autoReadSpeed).assertEqual(10);
      // ViewModel 初始状态（两份 gateway 都未初始化，走各自仓储默认快照）。
      const viewModel = new ReadConfigViewModel();
      expect(viewModel.currentState().maxLengthWithNoToc).assertEqual(3000);
      expect(viewModel.currentState().eyeProtection.intensity).assertEqual(50);
      expect(viewModel.currentState().activeSheet).assertUndefined();
      viewModel.dispose();
      console.info('[ContractCompile] 阅读设置页状态层护栏通过');
    });

    /**
     * 阅读设置页契约护栏：字段数、默认值、Intent 槽位。
     *
     * 断言的是「契约与页面 @Prop 声明一致」，不是设置读写正确性（那要上机）。
     */
    it('阅读设置页契约字段与默认值对齐页面 @Prop 声明', 0, () => {
      const state: ReaderSettingsUiState = defaultReaderSettingsUiState();
      // 页面原 @Prop 的初始值，逐项抽查（覆盖首/中/尾三段）。
      expect(state.fontSize).assertEqual(24);
      expect(state.paragraphIndent).assertEqual('　　');
      expect(state.textShadowColor).assertEqual('#3E3D3B');
      expect(state.eyeProtectionIntensity).assertEqual(50);
      expect(state.eyeProtectionStartTime).assertEqual('22:00');
      expect(state.maxLengthWithNoToc).assertEqual(3000);
      expect(state.themeGridColumns).assertEqual(4);
      expect(state.pageAnimationEInkIndex).assertEqual(4);
      expect(state.animationSpeedIndex).assertEqual(2);
      // 单参 Intent：值进对应槽位。
      const size = readerSettingsIntentFontSizeChanged(30);
      expect(size.kind).assertEqual(ReaderSettingsIntentKind.FontSizeChanged);
      expect(size.numberValue).assertEqual(30);
      // 双参 Intent：第二个同类型参数进 second* 槽，不同类型的进各自首槽。
      const spacing = readerSettingsIntentTitleSpacingChanged(8, 12);
      expect(spacing.numberValue).assertEqual(8);
      expect(spacing.secondNumber).assertEqual(12);
      const shadowColor = readerSettingsIntentTextShadowColorChanged('#112233', true);
      expect(shadowColor.textValue).assertEqual('#112233');
      expect(shadowColor.boolValue).assertTrue();
      // 数组槽位。
      const actions = readerSettingsIntentBottomActionsChanged([]);
      expect(actions.items.length).assertEqual(0);
      // 无参 Intent。
      const toggle: ReaderSettingsIntent = readerSettingsIntentEyeProtectionToggle();
      expect(toggle.kind).assertEqual(ReaderSettingsIntentKind.EyeProtectionToggle);
      console.info('[ContractCompile] 阅读设置页契约护栏通过');
    });

    /**
     * 三个 ViewModel 基类的护栏。
     *
     * 基类没有任何页面挂载点，ArkTS 不会编译不可达模块——不在这里 import 并实例化，
     * `assembleHap` 的 `EXIT=0` 就是假绿。断言的是「基类可构造 + 关键行为与上游一致」。
     */
    it('ViewModel 基类可构造且行为对齐上游', 0, () => {
      // BaseViewModel：dispose 后不再执行。
      const base = new BaseViewModel();
      expect(base.isDisposed()).assertFalse();
      base.dispose();
      expect(base.isDisposed()).assertTrue();

      // BaseAssociationViewModel 是抽象类，用最小具体子类验识别逻辑。
      const association: ProbeAssociationViewModel = new ProbeAssociationViewModel();
      expect(association.detect('{"bookSourceUrl":"x"}').type)
        .assertEqual(AssociationRuleType.BOOK_SOURCE);
      expect(association.detect('{"sourceUrl":"x"}').type)
        .assertEqual(AssociationRuleType.RSS_SOURCE);
      expect(association.detect('{"pattern":"x"}').type)
        .assertEqual(AssociationRuleType.REPLACE_RULE);
      expect(association.detect('{"themeName":"x"}').type)
        .assertEqual(AssociationRuleType.THEME);
      expect(association.detect('{"showRule":"x"}').type)
        .assertEqual(AssociationRuleType.DICT_RULE);
      expect(association.detect('{"name":"x","rule":"y"}').type)
        .assertEqual(AssociationRuleType.TXT_RULE);
      expect(association.detect('{"name":"x","url":"y"}').type)
        .assertEqual(AssociationRuleType.HTTP_TTS);
      // 数组取首元素（上游先试 `$[0]`）。
      expect(association.detect('[{"bookSourceUrl":"x"}]').type)
        .assertEqual(AssociationRuleType.BOOK_SOURCE);
      // 认不出时文案固定为「格式不对」（上游一字不改）。
      const failed: AssociationImportResult = association.detect('{"foo":"bar"}');
      expect(failed.type).assertEqual(AssociationRuleType.NONE);
      expect(failed.message).assertEqual(ASSOCIATION_FORMAT_ERROR);
      console.info('[ContractCompile] ViewModel 基类护栏通过');
    });

    /**
     * 欢迎引导容器的护栏。
     *
     * 上游 `feature/onboarding/OnboardingViewModel.kt`（272 行）：`onIntent` 18 支、
     * 第 0 页离开即记隐私同意、透明主题需先有背景图。
     * 这里断言的是纯逻辑部分（默认值、intent 派发、守卫），不碰网络与磁盘。
     */
    it('欢迎引导容器可构造且意图派发对齐上游', 0, () => {
      // 契约默认值：上游 `OnboardingUiState()` 是 page 0 / pageCount 4 / themeMode "0"。
      const empty = emptyOnboardingUiState();
      expect(empty.page).assertEqual(0);
      expect(empty.pageCount).assertEqual(4);
      expect(empty.themeMode).assertEqual('0');
      expect(empty.backupNames).assertUndefined();

      // 状态副本可 clone，且数组是独立副本（否则页面 ForEach diff 认不出变化）。
      const model = new OnboardingUiStateModel();
      model.backupNames = ['a.zip'];
      const copied = model.clone();
      expect(copied.page).assertEqual(0);
      expect(copied.backupNames !== undefined).assertTrue();
      copied.backupNames![0] = 'b.zip';
      expect(model.backupNames![0]).assertEqual('a.zip');

      // 容器可构造，且初值取自网关（页面未挂载时也能读到主题快照）。
      const viewModel = new OnboardingViewModel();
      const initial = viewModel.currentState();
      expect(initial.page).assertEqual(0);
      expect(initial.pageCount).assertEqual(4);

      // intent 工厂与派发：UpdateWebDavUrl 只改状态，不落盘、不发 effect。
      viewModel.onIntent(onboardingIntentUpdateWebDavUrl('https://example.com/dav/'));
      expect(viewModel.currentState().webDavUrl).assertEqual('https://example.com/dav/');

      // Next 推进一页。
      viewModel.onIntent(onboardingIntentNext());
      expect(viewModel.currentState().page).assertEqual(1);

      // 透明主题（"13"）在缺背景图时被拦下并出 ShowToast，不改 appTheme。
      const beforeTheme: string | undefined = viewModel.currentState().theme.appTheme;
      let toastKey: string = '';
      viewModel.bindEffectSink((effect) => {
        if (effect.kind === 'ShowToast') {
          toastKey = effect.textValue;
        }
      });
      viewModel.onIntent(onboardingIntentSelectTheme('13'));
      expect(toastKey).assertEqual('transparentThemeAlarm');
      expect(viewModel.currentState().theme.appTheme).assertEqual(beforeTheme);

      viewModel.dispose();
      console.info('[ContractCompile] 欢迎引导容器护栏通过');
    });

    it('书源交互两个容器可构造且意图派发对齐上游', 0, () => {
      // 上游两个 ViewModel 都是「只读请求参数 + 两个动作」，这里核对初始状态与派发。
      const openUrl = new OpenUrlConfirmViewModel();
      let openUrlClosed: boolean = false;
      let openUrlEffect: string = '';
      openUrl.bindStateSink(() => {});
      openUrl.bindEffectSink((effect) => { openUrlEffect = effect.kind; });
      openUrl.bindCloseAction(() => { openUrlClosed = true; });

      openUrl.initialize(openUrlConfirmUiStateOf(requestOf('http://a.example', '源甲', 'https://t.example/x', 'text/html')));
      expect(openUrl.currentState().sourceName).assertEqual('源甲');
      expect(openUrl.currentState().sourceOrigin).assertEqual('http://a.example');
      expect(openUrl.currentState().uri).assertEqual('https://t.example/x');
      expect(openUrl.currentState().sourceType).assertEqual(SOURCE_TYPE_BOOK);

      // 取消只关框，不动书源。
      openUrl.onIntent(openUrlConfirmIntentCancel());
      expect(openUrlClosed).assertTrue();
      expect(openUrlEffect).assertEqual('');

      openUrl.dispose();

      const verify = new VerificationCodeViewModel();
      let verifyEffect: string = '';
      let verifyValue: string = '';
      verify.bindStateSink(() => {});
      verify.bindEffectSink((effect) => {
        verifyEffect = effect.kind;
        verifyValue = effect.value;
      });

      verify.initialize(verificationCodeUiStateOf(verifyRequestOf('http://a.example', '源甲', 'data:image/png;base64,AA')), SOURCE_TYPE_BOOK);
      expect(verify.currentState().imageUrl).assertEqual('data:image/png;base64,AA');

      verify.onIntent(verificationCodeIntentSubmitCode('1234'));
      expect(verifyEffect).assertEqual('SubmitCode');
      expect(verifyValue).assertEqual('1234');

      // 取消按上游语义交回空串（`VerificationCodeDialog` 的 onCancel → callBack("")）。
      verify.onIntent(verificationCodeIntentCancel());
      expect(verifyEffect).assertEqual('SubmitCode');
      expect(verifyValue).assertEqual('');

      verify.dispose();
      console.info('[ContractCompile] 书源交互容器护栏通过');
    });

    it('批量导入共享契约与文本分类对齐上游', 0, () => {
      // 空状态：没有候选、没有错误、未完成。
      const empty = emptyImportRulesUiState();
      expect(empty.candidates.length).assertEqual(0);
      expect(empty.selected.length).assertEqual(0);
      expect(empty.loading).assertEqual(false);
      expect(empty.errorMessage).assertEqual('');
      expect(empty.successCount).assertEqual(0);
      expect(empty.finished).assertEqual(false);

      // 模型 clone 后数组是独立副本。
      const model = new ImportRulesUiStateModel();
      model.candidates = [{ key: 'a', title: 'A', subtitle: '', exists: false }];
      model.selected = [true];
      const copy = model.clone();
      copy.selected[0] = false;
      expect(model.selected[0]).assertEqual(true);
      expect(copy.selected[0]).assertEqual(false);

      // 派生量：上游 isSelectAll 任一 false 即为 false；selectCount 数 true。
      expect(importRulesIsSelectAll([])).assertEqual(true);
      expect(importRulesIsSelectAll([true, true])).assertEqual(true);
      expect(importRulesIsSelectAll([true, false])).assertEqual(false);
      expect(importRulesSelectedCount([true, false, true])).assertEqual(2);

      // 底部一键切换文案：全选态显示「取消全选」，非全选显示「全选」。
      const state = new ImportRulesUiStateModel();
      state.candidates = [
        { key: 'a', title: 'A', subtitle: '', exists: false },
        { key: 'b', title: 'B', subtitle: '', exists: true }
      ];
      state.selected = [true, true];
      expect(importRulesToggleAllLabel(state)).assertEqual('取消全选（2/2）');
      state.selected = [true, false];
      expect(importRulesToggleAllLabel(state)).assertEqual('全选（1/2）');

      // 意图工厂：六支各自携带正确的槽位。
      expect(importRulesIntentToggle(3).index).assertEqual(3);
      expect(importRulesIntentToggleAll().kind).assertEqual(ImportRulesIntentKind.ToggleAll);
      expect(importRulesIntentConfirm().kind).assertEqual(ImportRulesIntentKind.Confirm);
      expect(importRulesIntentCancel().kind).assertEqual(ImportRulesIntentKind.Cancel);
      expect(importRulesIntentSetGroupName('组甲').textValue).assertEqual('组甲');
      expect(importRulesIntentSetAddGroup(true).boolValue).assertEqual(true);

      // 效果工厂。
      expect(importRulesEffectImported(7).message).assertEqual('7');
      expect(importRulesEffectFailed('坏了').message).assertEqual('坏了');

      // 文本分类：与上游 when 分支顺序一致（对象 → 数组 → URL → URI）。
      expect(ImportTextSource.isJsonObject('{"a":1}')).assertEqual(true);
      expect(ImportTextSource.isJsonObject(' [1] ')).assertEqual(false);
      expect(ImportTextSource.isJsonArray('[1,2]')).assertEqual(true);
      expect(ImportTextSource.isJsonArray('{}')).assertEqual(false);
      expect(ImportTextSource.isAbsUrl('https://a.example/x')).assertEqual(true);
      expect(ImportTextSource.isAbsUrl('ftp://a.example/x')).assertEqual(false);
      expect(ImportTextSource.isUri('file:///a.txt')).assertEqual(true);
      expect(ImportTextSource.isUri('content://a/b')).assertEqual(true);
      expect(ImportTextSource.isUri('a.txt')).assertEqual(false);
      expect(ImportTextSource.classify('{"a":1}')).assertEqual(ImportTextKind.JsonObject);
      expect(ImportTextSource.classify('[1]')).assertEqual(ImportTextKind.JsonArray);
      expect(ImportTextSource.classify('http://a.example')).assertEqual(ImportTextKind.Url);
      expect(ImportTextSource.classify('file:///a')).assertEqual(ImportTextKind.Uri);
      expect(ImportTextSource.classify('乱码')).assertEqual(ImportTextKind.Unknown);
      expect(WRONG_FORMAT).assertEqual('格式不对');

      console.info('[ContractCompile] 批量导入共享契约护栏通过');
    });

    it('五个批量导入容器可构造且初始状态一致', 0, () => {
      // 五个容器的构造参数不同（四个要仓储、主题容器不要），这里只验「能构造 + 初始状态干净 +
      // dispose 不抛」。解析与落库路径需要真 Context 与数据库，留给上机验证。
      const dict = new ImportDictRuleViewModel(new DictRuleRepository());
      let dictState = dict.currentState();
      expect(dictState.candidates.length).assertEqual(0);
      expect(dictState.loading).assertEqual(false);
      expect(dictState.finished).assertEqual(false);
      dict.bindStateSink(() => {});
      dict.bindEffectSink(() => {});
      dict.onIntent(importRulesIntentCancel());
      dictState = dict.currentState();
      expect(dictState.finished).assertEqual(true);
      dict.dispose();

      const txtToc = new ImportTxtTocRuleViewModel(new TxtTocRuleRepository());
      expect(txtToc.currentState().candidates.length).assertEqual(0);
      txtToc.onIntent(importRulesIntentCancel());
      expect(txtToc.currentState().finished).assertEqual(true);
      txtToc.dispose();

      const replace = new ImportReplaceRuleViewModel(new ReplaceRuleRepository());
      expect(replace.currentState().candidates.length).assertEqual(0);
      // 分组槽位只有这个容器消费。
      replace.onIntent(importRulesIntentSetGroupName('组乙'));
      expect(replace.currentGroupName()).assertEqual('组乙');
      replace.onIntent(importRulesIntentSetAddGroup(true));
      expect(replace.isAddGroup()).assertEqual(true);
      replace.dispose();

      const theme = new ImportThemeViewModel();
      expect(theme.currentState().candidates.length).assertEqual(0);
      theme.onIntent(importRulesIntentCancel());
      expect(theme.currentState().finished).assertEqual(true);
      theme.dispose();

      const rss = new ImportRssSourceViewModel(new RssSourceRepository());
      expect(rss.currentState().candidates.length).assertEqual(0);
      rss.setMergeSwitches(true, false, true);
      rss.onIntent(importRulesIntentSetGroupName('组丙'));
      expect(rss.currentGroupName()).assertEqual('组丙');
      rss.dispose();

      // HttpTtsRepository 需要 SyncHttpTtsCatalogUseCase，后者又要 SyncReadAloudVoicesUseCase，
      // 链条末端是 ReadAloudVoiceGateway —— 护栏里用 AppContainer 的现成单例，不重复搭链。
      const httpts = new ImportHttpTtsViewModel(appContainer().httpTts);
      expect(httpts.currentState().candidates.length).assertEqual(0);
      httpts.onIntent(importRulesIntentCancel());
      expect(httpts.currentState().finished).assertEqual(true);
      httpts.dispose();

      // 文件关联分派：三个纯判定 + 文件名提取（不依赖 Context）。
      expect(FileAssociationViewModel.isBookFile('a.TXT')).assertEqual(true);
      expect(FileAssociationViewModel.isBookFile('a.epub')).assertEqual(true);
      expect(FileAssociationViewModel.isBookFile('a.jpg')).assertEqual(false);
      expect(FileAssociationViewModel.isArchiveFile('a.ZIP')).assertEqual(true);
      expect(FileAssociationViewModel.isArchiveFile('a.txt')).assertEqual(false);
      expect(FileAssociationViewModel.fileNameOf('file:///a/b/x%20y.txt')).assertEqual('x y.txt');
      expect(FileAssociationViewModel.fileNameOf('content://x/y/z.json?v=1')).assertEqual('z.json');

      // 在线导入容器：效果工厂与初始 sink。
      expect(onLineImportEffect(OnLineImportEffectKind.Failed, '坏了').message).assertEqual('坏了');
      expect(onLineImportEffect(OnLineImportEffectKind.ImportJson, 'file:///x').kind)
        .assertEqual(OnLineImportEffectKind.ImportJson);
      const online = new OnLineImportViewModel(appContainer().readStyleGateway);
      let onlineKind = '';
      online.bindEffectSink((effect) => {
        onlineKind = effect.kind;
      });
      // 空地址直接落 Failed，不发请求。
      online.determineType(appContext(), '   ');
      expect(onlineKind).assertEqual(OnLineImportEffectKind.Failed);
      online.dispose();

      // 发现主页：状态默认值、Intent 槽位、空源下的选源/选分类/清分类 Effect。
      const exploreEmpty = emptyExploreMainUiState();
      expect(exploreEmpty.ready).assertFalse();
      expect(exploreEmpty.sources.length).assertEqual(0);
      expect(exploreEmpty.selectedSourceUrl).assertEqual('');
      expect(exploreMainIntentSelectSource('u').kind).assertEqual(ExploreMainIntentKind.SelectSource);
      expect(exploreMainIntentSelectSource('u').textValue).assertEqual('u');
      expect(exploreMainIntentSelectKind('k').textValue).assertEqual('k');
      expect(exploreMainIntentShowContent(true).boolValue).assertTrue();
      expect(exploreMainIntentRetryKinds().kind).assertEqual(ExploreMainIntentKind.RetryKinds);
      expect(exploreMainEffectClearCategory('u').sourceUrl).assertEqual('u');
      const explore = new ExploreMainViewModel();
      let exploreEffects = 0;
      explore.bindEffectSink((effect) => {
        if (effect.kind === ExploreMainEffectKind.ClearCategory) {
          exploreEffects += 1;
        }
      });
      // 空源时选源被忽略（上游 `sources.none { it.url == intent.sourceUrl } -> return`）。
      explore.onIntent(appContext(), exploreMainIntentSelectSource('missing'));
      expect(explore.currentState().selectedSourceUrl).assertEqual('');
      // 无选中源时选分类被忽略。
      explore.onIntent(appContext(), exploreMainIntentSelectKind('k'));
      expect(explore.currentState().selectedKindKey).assertEqual('');
      explore.dispose();

      console.info('[ContractCompile] 批量导入容器护栏通过');
    });

    it('换封面容器可构造且意图派发对齐上游', 0, () => {
      // 空状态：上游初值只有默认封面（本地 `emptyChangeCoverUiState()` 是空列表，
      // 默认封面由 `open()`/`startSearch()` 补上，与上游 `defaultCover` 在 `trySend` 时才拼一致）。
      const empty = emptyChangeCoverUiState();
      expect(empty.candidates.length).assertEqual(0);
      expect(empty.searching).assertEqual(false);

      // clone 深拷贝：改副本不影响原对象（候选是对象数组，浅拷贝会串改）。
      const model = new ChangeCoverUiStateModel();
      model.candidates = [{ coverUrl: 'a', name: 'n', author: 'x', origin: 'o', originName: 's' }];
      model.searching = true;
      const copy = model.clone();
      copy.candidates[0].coverUrl = 'b';
      copy.searching = false;
      expect(model.candidates[0].coverUrl).assertEqual('a');
      expect(model.searching).assertEqual(true);

      // 四支 Intent 工厂的槽位。
      expect(changeCoverIntentOpen().kind).assertEqual(ChangeCoverIntentKind.Open);
      expect(changeCoverIntentSelect('u').textValue).assertEqual('u');
      expect(changeCoverIntentToggleSearch().kind).assertEqual(ChangeCoverIntentKind.ToggleSearch);
      expect(changeCoverIntentDismiss().kind).assertEqual(ChangeCoverIntentKind.Dismiss);

      // 三支 Effect 工厂的载荷。
      expect(changeCoverEffectSelected('u').coverUrl).assertEqual('u');
      expect(changeCoverEffectDismissed().kind).assertEqual(ChangeCoverEffectKind.Dismissed);
      expect(changeCoverEffectFailed('坏了').message).assertEqual('坏了');

      // 容器初始状态 + 空书名时 prepare 直接返回（上游 `if (name.length === 0) return`）。
      const vm = new ChangeCoverViewModel(appContainer().searchBook);
      expect(vm.currentState().candidates.length).assertEqual(0);
      expect(vm.currentState().searching).assertEqual(false);

      // 关闭面板：发 Dismissed Effect 并停搜。
      let dismissed: boolean = false;
      vm.bindEffectSink((effect: ChangeCoverEffect): void => {
        if (effect.kind === ChangeCoverEffectKind.Dismissed) { dismissed = true; }
      });
      vm.onIntent(appContext(), changeCoverIntentDismiss());
      expect(dismissed).assertEqual(true);
      expect(vm.currentState().searching).assertEqual(false);

      // 选中封面：发 Selected Effect 带回 coverUrl。
      let selected: string = '';
      vm.bindEffectSink((effect: ChangeCoverEffect): void => {
        if (effect.kind === ChangeCoverEffectKind.Selected) { selected = effect.coverUrl; }
      });
      vm.onIntent(appContext(), changeCoverIntentSelect('use_default_cover'));
      expect(selected).assertEqual('use_default_cover');

      vm.dispose();
      console.info('[ContractCompile] 换封面容器护栏通过');
    });

    it('分组编辑容器可构造且意图派发对齐上游', 0, () => {
      // 空状态：新建分组时上游 `group == null`，排序 -1、下拉刷新 true。
      const empty = emptyGroupEditorUiState();
      expect(empty.editingGroupId).assertEqual(GROUP_EDITOR_NEW_ID);
      expect(empty.bookSort).assertEqual(-1);
      expect(empty.enableRefresh).assertEqual(true);
      expect(empty.saving).assertEqual(false);
      expect(empty.pendingDeleteGroupId).assertEqual(-1);

      // 灌草稿：已有分组按字段回填，未传则保持新建初值。
      expect(groupEditorUiStateOf(undefined).editingGroupId).assertEqual(GROUP_EDITOR_NEW_ID);
      const existing: BookGroup = {
        groupId: 7, groupName: '玄幻', order: 1, show: true,
        enableRefresh: false, bookSort: 2, isPrivate: true, cover: 'c.jpg'
      };
      const seeded = groupEditorUiStateOf(existing);
      expect(seeded.editingGroupId).assertEqual(7);
      expect(seeded.groupName).assertEqual('玄幻');
      expect(seeded.bookSort).assertEqual(2);
      expect(seeded.enableRefresh).assertEqual(false);
      expect(seeded.isPrivate).assertEqual(true);
      expect(seeded.cover).assertEqual('c.jpg');

      // 三个派生量：内置分组（id <= 0）不可删、可设私密；新建可设私密。
      expect(groupEditorCanDelete(seeded)).assertEqual(true);
      expect(groupEditorCanDelete(empty)).assertEqual(false);
      expect(groupEditorCanSetPrivate(empty)).assertEqual(true);
      expect(groupEditorCanSetPrivate(seeded)).assertEqual(true);
      expect(groupEditorTitle(empty)).assertEqual('新建分组');
      expect(groupEditorTitle(seeded)).assertEqual('编辑分组');

      // 十五支 Intent 工厂的槽位。
      expect(groupEditorIntentSetName('n').textValue).assertEqual('n');
      expect(groupEditorIntentSetSort(3).numberValue).assertEqual(3);
      expect(groupEditorIntentSetRefresh(false).boolValue).assertEqual(false);
      expect(groupEditorIntentSetPrivate(true).boolValue).assertEqual(true);
      expect(groupEditorIntentSetCover('p').textValue).assertEqual('p');
      expect(groupEditorIntentSetRuleEnabled(true).boolValue).assertEqual(true);
      expect(groupEditorIntentSetRulePattern('.*').textValue).assertEqual('.*');
      expect(groupEditorIntentSubmit().kind).assertEqual('Submit');
      expect(groupEditorIntentClearCover().kind).assertEqual('ClearCover');
      expect(groupEditorIntentRequestDelete().kind).assertEqual('RequestDelete');
      expect(groupEditorIntentConfirmDelete().kind).assertEqual('ConfirmDelete');
      expect(groupEditorIntentCancelDelete().kind).assertEqual('CancelDelete');
      expect(groupEditorIntentConfirmDisablePrivate().kind).assertEqual('ConfirmDisablePrivate');
      expect(groupEditorIntentCancelDisablePrivate().kind).assertEqual('CancelDisablePrivate');
      expect(groupEditorIntentLoadDraft(existing).group?.groupId).assertEqual(7);

      // 四支 Effect 工厂的载荷。
      expect(groupEditorEffectSaved().kind).assertEqual('Saved');
      expect(groupEditorEffectRemoved().kind).assertEqual('Removed');
      expect(groupEditorEffectCoverCleared().message).assertEqual('封面已重置');
      expect(groupEditorEffectMessage('坏了').message).assertEqual('坏了');

      // 规则落库计划三分支：新建 / 覆盖同名 / 删除原规则。
      const ruleA: TagGroupRule = { id: 11, pattern: '旧', groupName: '玄幻', order: 0 };
      const enabledState = emptyGroupEditorUiState();
      enabledState.groupName = '玄幻';
      enabledState.ruleEnabled = true;
      enabledState.rulePattern = '新';
      const planNew = tagGroupRulePlanOf(enabledState, undefined);
      expect(planNew.ruleToSave?.pattern).assertEqual('新');
      expect(planNew.ruleIdToDelete).assertEqual(undefined);
      const planKeep = tagGroupRulePlanOf(enabledState, ruleA);
      expect(planKeep.ruleToSave?.id).assertEqual(11);
      expect(planKeep.ruleToSave?.pattern).assertEqual('新');
      const disabledState = emptyGroupEditorUiState();
      disabledState.groupName = '玄幻';
      const planDelete = tagGroupRulePlanOf(disabledState, ruleA);
      expect(planDelete.ruleToSave).assertEqual(undefined);
      expect(planDelete.ruleIdToDelete).assertEqual(11);

      // 容器：空名字提交直接报错，不进写链。
      const vm = new GroupEditorViewModel(
        appContainer().bookGroupMutationGateway, appContainer().bookGroup, appContainer().tagGroupRule);
      let messages: string[] = [];
      vm.bindEffectSink((effect: GroupEditorEffect): void => {
        if (effect.kind === 'Message') { messages.push(effect.message); }
      });
      vm.onIntent(appContext(), groupEditorIntentSubmit());
      expect(messages.length).assertEqual(1);
      expect(messages[0]).assertEqual('分组名称不能为空');

      // 非法正则同样在保存前拦下。
      vm.onIntent(appContext(), groupEditorIntentSetName('玄幻'));
      vm.onIntent(appContext(), groupEditorIntentSetRuleEnabled(true));
      vm.onIntent(appContext(), groupEditorIntentSetRulePattern('['));
      vm.onIntent(appContext(), groupEditorIntentSubmit());
      expect(messages.length).assertEqual(2);
      expect(messages[1]).assertEqual('正则表达式不合法');

      // 关闭「原本就是私密」的分组要二次确认；新建分组不需要。
      vm.onIntent(appContext(), groupEditorIntentLoadDraft(existing));
      vm.onIntent(appContext(), groupEditorIntentSetPrivate(false));
      expect(vm.currentState().showDisablePrivateConfirm).assertEqual(true);
      expect(vm.currentState().isPrivate).assertEqual(true);
      vm.onIntent(appContext(), groupEditorIntentConfirmDisablePrivate());
      expect(vm.currentState().isPrivate).assertEqual(false);
      expect(vm.currentState().showDisablePrivateConfirm).assertEqual(false);

      // 三支「需要系统能力」的意图：容器只发 Effect，动作由宿主执行。
      const effects: string[] = [];
      vm.bindEffectSink((effect: GroupEditorEffect): void => {
        effects.push(effect.kind);
      });
      expect(groupEditorIntentRequestCover().kind).assertEqual('RequestCover');
      expect(groupEditorIntentApplyTagGroupRules().kind).assertEqual('ApplyTagGroupRules');
      expect(groupEditorIntentDismiss().kind).assertEqual('Dismiss');
      expect(groupEditorEffectRequestCover().kind).assertEqual('RequestCover');
      expect(groupEditorEffectApplyTagGroupRules().kind).assertEqual('ApplyTagGroupRules');
      expect(groupEditorEffectDismiss().kind).assertEqual('Dismiss');
      vm.onIntent(appContext(), groupEditorIntentRequestCover());
      vm.onIntent(appContext(), groupEditorIntentApplyTagGroupRules());
      vm.onIntent(appContext(), groupEditorIntentDismiss());
      expect(effects.length).assertEqual(3);
      expect(effects[0]).assertEqual('RequestCover');
      expect(effects[1]).assertEqual('ApplyTagGroupRules');
      expect(effects[2]).assertEqual('Dismiss');

      // 删除确认态按 id 记，取消后归位。
      vm.onIntent(appContext(), groupEditorIntentRequestDelete());
      expect(vm.currentState().pendingDeleteGroupId).assertEqual(7);
      vm.onIntent(appContext(), groupEditorIntentCancelDelete());
      expect(vm.currentState().pendingDeleteGroupId).assertEqual(-1);

      vm.dispose();
      console.info('[ContractCompile] 分组编辑容器护栏通过');
    });

    it('实验室容器可构造且诊断导出对齐上游', 0, () => {
      // 上游 `LocalPageEstimateMetrics` 是进程级单例，测试先清空再断言，
      // 避免其它用例留下的记录让条数不确定。
      LocalPageEstimateMetrics.clear();
      expect(LocalPageEstimateMetrics.size()).assertEqual(0);

      const vm = new LabConfigViewModel();
      const effects: LabConfigEffect[] = [];
      vm.bindEffectSink((effect: LabConfigEffect): void => {
        effects.push(effect);
      });

      // 空库时导出仍应给出表头三行（上游 `export()` 无条件写表头）。
      vm.onIntent(labConfigIntentExportPageEstimateDiagnostics());
      expect(effects.length).assertEqual(1);
      expect(effects[0].kind).assertEqual('SharePageEstimateDiagnostics');
      expect(effects[0].text.indexOf('Legado whole-book page diagnostics') === 0).assertTrue();
      expect(effects[0].text.indexOf('localOnly=true\tentryCount=0') >= 0).assertTrue();

      // 记一条估算记录后，条数与导出内容同步变化。
      LocalPageEstimateMetrics.record(pageEstimateCompleted(
        7, 4294967295, pageEstimateCalibrationDefault(), 120, 30, 2400, 1234));
      expect(LocalPageEstimateMetrics.size()).assertEqual(1);
      vm.onIntent(labConfigIntentExportPageEstimateDiagnostics());
      expect(effects.length).assertEqual(2);
      expect(effects[1].text.indexOf('localOnly=true\tentryCount=1') >= 0).assertTrue();
      expect(effects[1].text.indexOf('estimate\t7\tffffffff\t') >= 0).assertTrue();
      expect(effects[1].text.indexOf('chapters=120') >= 0).assertTrue();

      // 两个开关意图走的是写链，不进 Effect；`initialize` 幂等，重复调不会重复读盘。
      vm.initialize(appContext());
      vm.initialize(appContext());
      vm.onIntent(labConfigIntentSetEnabled(true));
      vm.onIntent(labConfigIntentSetEInkDisplay(false));
      expect(effects.length).assertEqual(2);

      vm.dispose();
      LocalPageEstimateMetrics.clear();
      console.info('[ContractCompile] 实验室容器护栏通过');
    });

    it('翻译设置容器可构造且三分支写链对齐上游', 0, () => {
      // 上游 `TranslationConfigViewModel` 的三个意图都只走 `settingsGateway.update`，
      // Effect 是空接口，所以这里断言的是「状态被同步回写」而不是发事件。
      const vm = new TranslationConfigViewModel();
      const states: TranslationConfigUiState[] = [];
      vm.bindStateSink((state: TranslationConfigUiState): void => {
        states.push(state);
      });
      expect(vm.currentState().settings.provider).assertEqual('google');
      expect(vm.currentState().settings.targetLanguage).assertEqual('zh');
      expect(vm.currentState().settings.maxCharsPerChunk).assertEqual(10000);

      // 三个工厂的 kind 与载荷要和上游 sealed interface 对齐。
      expect(translationConfigIntentSetProvider('app_ai').kind).assertEqual('SetProvider');
      expect(translationConfigIntentSetProvider('app_ai').textValue).assertEqual('app_ai');
      expect(translationConfigIntentSetTargetLanguage('ja').kind).assertEqual('SetTargetLanguage');
      expect(translationConfigIntentSetTargetLanguage('ja').textValue).assertEqual('ja');
      expect(translationConfigIntentSetMaxCharsPerChunk(4500).kind).assertEqual('SetMaxCharsPerChunk');
      expect(translationConfigIntentSetMaxCharsPerChunk(4500).numberValue).assertEqual(4500);

      vm.dispose();
      console.info('[ContractCompile] 翻译设置容器护栏通过');
    });

    it('服务器列表容器可构造且删除走真写链对齐上游', 0, async () => {
      // 上游 `ServersViewModel.kt` 只有 `flowServers()` 与 `delete(server)`。
      // 这里造一条服务器，经容器删掉，再直接查 DAO 确认真的没了 —— 断言的是写链，不是界面。
      const ctx = appContext();
      const server: Server = {
        id: 8001, name: '契约护栏服务器', type: 'WEBDAV',
        config: '{"url":"http://127.0.0.1","username":"u","password":"p"}', sortNumber: 0
      };
      await ServerDao.insert(ctx, [server]);
      expect((await ServerDao.get(ctx, 8001)) !== undefined).assertTrue();

      const vm = new ServersViewModel();
      const effects: ServersEffect[] = [];
      vm.bindEffectSink((effect: ServersEffect): void => {
        effects.push(effect);
      });
      // 两个工厂的 kind 与载荷。
      expect(serversIntentDelete(server).kind).assertEqual('Delete');
      expect(serversIntentDelete(server).server?.id).assertEqual(8001);
      expect(serversEffectMessage('坏了').message).assertEqual('坏了');
      expect(serversEffectDeleted().kind).assertEqual('Deleted');
      expect(emptyServersUiState().servers.length).assertEqual(0);

      vm.initialize(ctx);
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().servers.length > 0));
      vm.onIntent(serversIntentDelete(server));
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 0));
      expect(effects[0].kind).assertEqual('Deleted');
      expect((await ServerDao.get(ctx, 8001)) === undefined).assertTrue();
      vm.dispose();
      console.info('[ContractCompile] 服务器列表容器护栏通过');
    });

    it('服务器配置容器可构造且保存走真写链对齐上游', 0, async () => {
      // 上游 `ServerConfigViewModel.kt`：`init` 只灌一次，`save` 先删旧的再存新的。
      const ctx = appContext();
      const vm = new ServerConfigViewModel();
      const effects: ServerConfigEffect[] = [];
      vm.bindEffectSink((effect: ServerConfigEffect): void => {
        effects.push(effect);
      });
      expect(emptyServerConfigUiState().initialized).assertEqual(false);
      expect(serverConfigIntentInit(8002).serverId).assertEqual(8002);
      expect(serverConfigIntentInit(undefined).serverId).assertEqual(undefined);
      expect(serverConfigEffectSaved().kind).assertEqual('Saved');
      expect(serverConfigEffectMessage('保存出错\n坏了').message).assertEqual('保存出错\n坏了');

      // 新建：id 传 undefined 时给一个空服务器，且 type 默认 WEBDAV。
      vm.onIntent(ctx, serverConfigIntentInit(undefined));
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 0));
      expect(effects[0].kind).assertEqual('Initialized');
      expect(vm.currentState().initialized).assertTrue();
      const created: Server | undefined = vm.currentState().server;
      expect(created !== undefined).assertTrue();
      expect(created?.type).assertEqual('WEBDAV');
      expect(created?.name).assertEqual('');

      // 上游 `if (mServer != null) return`：再 init 一次不会重读（这里断言 effect 不增加）。
      vm.onIntent(ctx, serverConfigIntentInit(undefined));
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 200); });
      expect(effects.length).assertEqual(1);

      // 保存：把上面那个服务器改名后存下去，直接查 DAO 确认落库。
      const target: Server = {
        id: created !== undefined ? created.id : 8003, name: '契约护栏服务器B', type: 'WEBDAV',
        config: null, sortNumber: 0
      };
      vm.onIntent(ctx, serverConfigIntentSave(target));
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 1));
      expect(effects[1].kind).assertEqual('Saved');
      const stored = await ServerDao.get(ctx, target.id);
      expect(stored !== undefined).assertTrue();
      expect(stored?.name).assertEqual('契约护栏服务器B');
      await ServerDao.deleteById(ctx, target.id);
      vm.dispose();
      console.info('[ContractCompile] 服务器配置容器护栏通过');
    });

    it('文件管理容器可构造且列目录/删除走真文件系统对齐上游', 0, async () => {
      // 上游 `FileManageViewModel.kt`：`upFiles` 排序是 `compareBy({ it.isFile }, { it.name })`
      // —— 目录在前、同类按名；非根目录时列表头插父目录自身。这里造一棵真实目录树来断言。
      const ctx = appContext();
      const root = `${ctx.filesDir}/fm-test-root`;
      const sub = `${root}/sub`;
      await removeTree(root);
      await fileIo.mkdir(sub, true);
      await writeTextFile(`${sub}/b.txt`, 'b');
      await writeTextFile(`${sub}/a.txt`, 'a');
      await fileIo.mkdir(`${sub}/zzz-dir`, false);

      const vm = new FileManageViewModel();
      const states: FileManageUiState[] = [];
      const effects: FileManageEffect[] = [];
      vm.bindStateSink((state: FileManageUiState): void => {
        states.push(state);
      });
      vm.bindEffectSink((effect: FileManageEffect): void => {
        effects.push(effect);
      });
      expect(emptyFileManageUiState().files.length).assertEqual(0);
      expect(fileManageIntentUpFiles(undefined).kind).assertEqual('UpFiles');
      expect(fileManageIntentDelete(entryOf('/x', 'x', false, 0)).kind).assertEqual('Delete');
      expect(fileManageIntentEnterDir('/x').path).assertEqual('/x');
      expect(fileManageIntentBackToParent().kind).assertEqual('BackToParent');
      expect(fileManageIntentBackToRoot().kind).assertEqual('BackToRoot');
      expect(fileManageEffectMessage('坏了').message).assertEqual('坏了');

      // 根目录：只列子项，不头插父目录。
      vm.initialize(root);
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().files.length > 0));
      const rootFiles = vm.currentState().files;
      expect(rootFiles.length).assertEqual(1);
      expect(rootFiles[0].name).assertEqual('sub');
      expect(rootFiles[0].isDirectory).assertTrue();

      // 进子目录：目录在前（zzz-dir），其余按名字（a.txt、b.txt）；首项是父目录自身。
      vm.onIntent(fileManageIntentEnterDir(sub));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().files.length >= 4));
      const subFiles = vm.currentState().files;
      expect(subFiles[0].isDirectory).assertTrue();
      expect(subFiles[1].name).assertEqual('zzz-dir');
      expect(subFiles[2].name).assertEqual('a.txt');
      expect(subFiles[3].name).assertEqual('b.txt');
      expect(vm.currentState().pathStack.length).assertEqual(1);

      // 删除一个文件：落盘消失且列表重列。
      const target = subFiles[3];
      vm.onIntent(fileManageIntentDelete(target));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().files.length === 3));
      expect(vm.currentState().files.length).assertEqual(3);
      let stillThere = true;
      try {
        await fileIo.lstat(`${sub}/b.txt`);
      } catch (_error) {
        stillThere = false;
      }
      expect(stillThere).assertFalse();

      // 返回上一级：栈清空，回到根目录的列表。
      vm.onIntent(fileManageIntentBackToParent());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().pathStack.length === 0));
      expect(vm.currentState().pathStack.length).assertEqual(0);
      expect(vm.currentState().files[0].name).assertEqual('sub');
      expect(effects.length).assertEqual(0);

      vm.dispose();
      await removeTree(root);
      console.info('[ContractCompile] 文件管理容器护栏通过');
    });

    it('多角色识别容器可构造且整组校验/落库对齐上游', 0, async () => {
      // 上游 `MultiRoleRecognitionViewModel.kt`：改一位 → `config.with(field, value)` →
      // `CastSyntaxStore.save(config)`；校验通过才刷新 `config`/`preview`，
      // 非法只回填 `errorRes`（本地 `errorText`）且**配置保持原值**。
      const ctx = appContext();
      const vm = new MultiRoleRecognitionViewModel();
      const states: MultiRoleRecognitionUiState[] = [];
      const effects: MultiRoleRecognitionEffect[] = [];
      vm.bindStateSink((state: MultiRoleRecognitionUiState): void => {
        states.push(state);
      });
      vm.bindEffectSink((effect: MultiRoleRecognitionEffect): void => {
        effects.push(effect);
      });

      // 契约层：默认值、工厂、错误文案映射。
      const empty = emptyMultiRoleRecognitionUiState();
      expect(empty.errorText).assertEqual('');
      expect(empty.config.markStart).assertEqual(defaultCastSyntaxConfig().markStart);
      expect(multiRoleIntentSetSymbol('poolEnd', '##').kind).assertEqual('SetSymbol');
      expect(multiRoleIntentSetSymbol('poolEnd', '##').field).assertEqual('poolEnd');
      expect(multiRoleIntentReset().kind).assertEqual('Reset');
      expect(multiRoleEffectSaved().kind).assertEqual('Saved');
      expect(multiRoleEffectRejected('x').message).assertEqual('x');
      expect(castErrorText('none')).assertEqual('');
      expect(castErrorText('empty')).assertEqual('符号不能为空');
      expect(castErrorText('too_long')).assertEqual('单个符号最多 4 个字符');
      expect(castErrorText('duplicated').length > 0).assertTrue();
      expect(castSymbolFieldOf('poolStart')).assertEqual('poolStart');
      expect(castSymbolFieldOf('不认识')).assertEqual('markStart');

      // 初始状态：读盘后的四个符号与预览。
      vm.initialize(ctx);
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().preview.length > 0));
      const initial = vm.currentState();
      expect(initial.errorText).assertEqual('');
      expect(initial.preview.length > 0).assertTrue();
      const baseline = defaultCastSyntaxConfig();
      expect(initial.config.markStart).assertEqual(baseline.markStart);

      // 改一位合法值：落库成功、预览随之刷新、无错误。
      vm.onIntent(multiRoleIntentSetSymbol('poolEnd', '##'));
      await waitUntil((): Promise<boolean> => Promise.resolve(
        vm.currentState().config.poolEnd === '##' && effects.length > 0));
      expect(vm.currentState().config.poolEnd).assertEqual('##');
      expect(vm.currentState().errorText).assertEqual('');
      expect(effects[effects.length - 1].kind).assertEqual('Saved');
      // 真落库：绕过容器直接读 Store。
      const persisted = await CastSyntaxStore.config(ctx);
      expect(persisted.poolEnd).assertEqual('##');

      // 改一位非法值（与 markStart 相同）：拒绝、配置不动、回填错误文案。
      const before = vm.currentState().config.poolStart;
      const markStartNow = vm.currentState().config.markStart;
      vm.onIntent(multiRoleIntentSetSymbol('poolStart', markStartNow));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().errorText.length > 0));
      expect(vm.currentState().errorText.length > 0).assertTrue();
      expect(vm.currentState().config.poolStart).assertEqual(before);
      expect(effects[effects.length - 1].kind).assertEqual('Rejected');
      // 非法时不写盘：Store 里仍是旧值。
      const afterReject = await CastSyntaxStore.config(ctx);
      expect(afterReject.poolStart).assertEqual(before);

      // 恢复默认：四符号回到默认值，错误清空。
      vm.onIntent(multiRoleIntentReset());
      await waitUntil((): Promise<boolean> => Promise.resolve(
        vm.currentState().config.poolEnd === baseline.poolEnd && vm.currentState().errorText === ''));
      expect(vm.currentState().config.poolEnd).assertEqual(baseline.poolEnd);
      expect(vm.currentState().errorText).assertEqual('');
      expect(effects[effects.length - 1].kind).assertEqual('Saved');

      vm.dispose();
      console.info('[ContractCompile] 多角色识别容器护栏通过');
    });

    it('事件列表容器可构造且人物名反查/打开意图对齐上游', 0, async () => {
      // 上游 `BookEventListViewModel.kt`：`init { load() }` 拉
      // `getCharacterEvents(bookUrl, null, null, 100)` + `getCharacterProfiles(bookUrl, 200)`，
      // 用 `profiles.associate { it.id to it.name }` 反查人物名；
      // `OpenEvent(eventId)` / `AddEvent` 两支都只发 `OpenEventDetail(bookUrl, eventId)`。
      const ctx = appContext();
      const repository = new BookKnowledgeRepository();
      const bookUrl = `bk-test://event-list/${Date.now()}`;

      // 契约层：默认值与两支工厂。
      const empty = emptyEventListUiState();
      expect(empty.isLoading).assertFalse();
      expect(empty.entries.length).assertEqual(0);
      expect(eventListIntentOpenEvent('e1').kind).assertEqual('OpenEvent');
      expect(eventListIntentOpenEvent('e1').textValue).assertEqual('e1');
      expect(eventListIntentAddEvent().textValue).assertEqual('');

      // 造数据：一个角色 + 两条事件（一条挂角色、一条不挂）。
      const profile = repository.createProfile(bookUrl, { name: '林三' });
      await repository.upsertCharacterProfile(ctx, profile);
      const first = repository.createEvent(bookUrl, {
        characterId: profile.id, chapterIndex: 1, chapterTitle: '第一章',
        eventTimeText: '三年前', content: '林三拜入宗门', importance: 4
      });
      const second = repository.createEvent(bookUrl, {
        characterId: '', chapterIndex: 2, chapterTitle: '第二章',
        eventTimeText: '', content: '宗门大比', importance: 2
      });
      await repository.upsertCharacterEvent(ctx, first);
      await repository.upsertCharacterEvent(ctx, second);

      const vm = new BookEventListViewModel();
      const effects: EventListEffect[] = [];
      let latest: EventListUiState = emptyEventListUiState();
      vm.bindStateSink((state: EventListUiState): void => {
        latest = state;
      });
      vm.bindEffectSink((effect: EventListEffect): void => {
        effects.push(effect);
      });
      vm.initialize(ctx, bookUrl, repository);
      await waitUntil((): Promise<boolean> => Promise.resolve(
        !latest.isLoading && latest.entries.length === 2));

      expect(latest.isLoading).assertFalse();
      expect(latest.entries.length).assertEqual(2);
      // 人物名反查：挂角色的那条带「林三」，不挂的是空串（上游 `orEmpty()`）。
      let named = 0;
      let unnamed = 0;
      for (let index = 0; index < latest.entries.length; index++) {
        if (latest.entries[index].characterName === '林三') {
          named += 1;
        } else if (latest.entries[index].characterName === '') {
          unnamed += 1;
        }
      }
      expect(named).assertEqual(1);
      expect(unnamed).assertEqual(1);

      // `OpenEvent` → `OpenEventDetail(bookUrl, eventId)`。
      vm.onIntent(eventListIntentOpenEvent('evt-42'));
      expect(effects[effects.length - 1].kind).assertEqual('OpenEventDetail');
      expect(effects[effects.length - 1].eventId).assertEqual('evt-42');
      expect(effects[effects.length - 1].bookUrl).assertEqual(bookUrl);
      // `AddEvent` → `OpenEventDetail(bookUrl, null)`（本地空串）。
      vm.onIntent(eventListIntentAddEvent());
      expect(effects[effects.length - 1].kind).assertEqual('OpenEventDetail');
      expect(effects[effects.length - 1].eventId).assertEqual('');

      // 清场：事件与角色都删掉，避免污染后续用例。
      await repository.deleteCharacterEvent(ctx, first.id);
      await repository.deleteCharacterEvent(ctx, second.id);
      await repository.deleteCharacterProfile(ctx, bookUrl, profile.id);
      vm.dispose();
      console.info('[ContractCompile] 事件列表容器护栏通过');
    });

    it('知识列表容器可构造且类型过滤透传/摘要截断对齐上游', 0, async () => {
      // 上游 `BookKnowledgeListViewModel.kt`：`init { load() }` 拉
      // `searchKnowledgeEntries(bookUrl, "", typeFilter, null, 50)`，摘要取 `content.take(100)`；
      // `SetTypeFilter(type)` 先写 typeFilter 再重新加载（这一支是页面原来漏掉的，
      // 页面把 typeFilter 硬编码成 undefined 传给仓储，过滤链路走不通）；
      // `OpenEntry` / `AddEntry` 两支只发 `OpenKnowledgeDetail`。
      const ctx = appContext();
      const repository = new BookKnowledgeRepository();
      const bookUrl = `bk-test://knowledge-list/${Date.now()}`;

      // 契约层：默认值与工厂。
      const empty = emptyKnowledgeListUiState();
      expect(empty.isLoading).assertFalse();
      expect(empty.typeFilter === undefined).assertTrue();
      expect(empty.entries.length).assertEqual(0);
      expect(knowledgeListIntentSetTypeFilter('world_rule').kind).assertEqual('SetTypeFilter');
      expect(knowledgeListIntentSetTypeFilter('world_rule').hasTextValue).assertTrue();
      expect(knowledgeListIntentSetTypeFilter(undefined).hasTextValue).assertFalse();
      expect(knowledgeListIntentOpenEntry('e1').textValue).assertEqual('e1');
      expect(knowledgeListIntentAddEntry().kind).assertEqual('AddEntry');

      // 造数据：两条世界设定（正文都超过 100 字）+ 一条人物设定。
      const longContent = '规则'.repeat(80);
      const worldA = repository.createEntry(bookUrl,
        { type: 'world_rule', title: '灵气规则', content: longContent });
      const worldB = repository.createEntry(bookUrl,
        { type: 'world_rule', title: '宗门体系', content: '三大宗门鼎立' });
      const character = repository.createEntry(bookUrl,
        { type: 'character', title: '林三', content: '主角' });
      await repository.upsertKnowledgeEntry(ctx, worldA);
      await repository.upsertKnowledgeEntry(ctx, worldB);
      await repository.upsertKnowledgeEntry(ctx, character);

      const vm = new BookKnowledgeListViewModel();
      const effects: KnowledgeListEffect[] = [];
      let latest: KnowledgeListUiState = emptyKnowledgeListUiState();
      vm.bindStateSink((state: KnowledgeListUiState): void => {
        latest = state;
      });
      vm.bindEffectSink((effect: KnowledgeListEffect): void => {
        effects.push(effect);
      });
      vm.initialize(ctx, bookUrl, repository);
      await waitUntil((): Promise<boolean> => Promise.resolve(
        !latest.isLoading && latest.entries.length === 3));

      // 不过滤时三条都在；摘要按 `content.take(100)` 截断。
      expect(latest.entries.length).assertEqual(3);
      let truncated = 0;
      for (let index = 0; index < latest.entries.length; index++) {
        const entry = latest.entries[index];
        if (entry.title === '灵气规则') {
          expect(entry.summary.length).assertEqual(100);
          truncated += 1;
        }
      }
      expect(truncated).assertEqual(1);

      // `SetTypeFilter('world_rule')` → 只留两条世界设定。
      vm.onIntent(knowledgeListIntentSetTypeFilter('world_rule'));
      await waitUntil((): Promise<boolean> => Promise.resolve(
        !latest.isLoading && latest.entries.length === 2));
      expect(latest.typeFilter).assertEqual('world_rule');
      expect(latest.entries.length).assertEqual(2);
      let worldCount = 0;
      for (let index = 0; index < latest.entries.length; index++) {
        if (latest.entries[index].type === 'world_rule') {
          worldCount += 1;
        }
      }
      expect(worldCount).assertEqual(2);

      // `SetTypeFilter(undefined)` → 恢复不过滤。
      vm.onIntent(knowledgeListIntentSetTypeFilter(undefined));
      await waitUntil((): Promise<boolean> => Promise.resolve(
        !latest.isLoading && latest.entries.length === 3));
      expect(latest.typeFilter === undefined).assertTrue();
      expect(latest.entries.length).assertEqual(3);

      // `OpenEntry` / `AddEntry` 两支。
      vm.onIntent(knowledgeListIntentOpenEntry('entry-7'));
      expect(effects[effects.length - 1].kind).assertEqual('OpenKnowledgeDetail');
      expect(effects[effects.length - 1].entryId).assertEqual('entry-7');
      expect(effects[effects.length - 1].bookUrl).assertEqual(bookUrl);
      vm.onIntent(knowledgeListIntentAddEntry());
      expect(effects[effects.length - 1].kind).assertEqual('OpenKnowledgeDetail');
      expect(effects[effects.length - 1].entryId === undefined).assertTrue();

      // 清场。
      await repository.deleteKnowledgeEntry(ctx, worldA.id);
      await repository.deleteKnowledgeEntry(ctx, worldB.id);
      await repository.deleteKnowledgeEntry(ctx, character.id);
      vm.dispose();
      console.info('[ContractCompile] 知识列表容器护栏通过');
    });

    it('AI 配置容器可构造且供应商/模型摊平与当前模型口径对齐上游', 0, async () => {
      // 上游 `AiConfigViewModel.kt:26-88`：combine 三个来源后按固定顺序摊平——
      //   providerMap → 默认翻译预设的 modelProfileId（取不到退第一个模型）
      //   → modelItems（供应商缺失的模型直接丢弃）→ 按供应商分组
      //   → providerItems（内嵌自己的模型）→ currentModelName。
      // `SetDefaultModel` 只调网关并把结果转成一条 ShowMessage。
      const gateway = new AiProfileGatewayStub();

      // 契约层：默认值与两支工厂。
      const empty = emptyAiConfigUiState();
      expect(empty.providers.length).assertEqual(0);
      expect(empty.currentModelProfileId === undefined).assertTrue();
      expect(aiConfigIntentSetDefaultModel('m1').kind).assertEqual('SetDefaultModel');
      expect(aiConfigEffectShowMessage('x').kind).assertEqual('ShowMessage');

      const vm = new AiConfigViewModel(gateway);
      const effects: AiConfigEffect[] = [];
      let latest: AiConfigUiState = emptyAiConfigUiState();
      vm.bindStateSink((state: AiConfigUiState): void => {
        latest = state;
      });
      vm.bindEffectSink((effect: AiConfigEffect): void => {
        effects.push(effect);
      });
      vm.initialize();
      await waitUntil((): Promise<boolean> => Promise.resolve(latest.modelCount === 3));

      // 两个供应商、三个模型；`m-orphan` 的 providerId 不在表里 → 必须被丢弃。
      expect(latest.providerCount).assertEqual(2);
      expect(latest.modelCount).assertEqual(3);
      expect(latest.presetCount).assertEqual(1);
      expect(latest.models.length).assertEqual(2);
      expect(latest.providers.length).assertEqual(2);
      // 默认翻译预设指向 `m-beta`，它就是当前模型。
      expect(latest.currentModelProfileId).assertEqual('m-beta');
      expect(latest.currentModelName).assertEqual('Beta 模型');
      // 供应商行内嵌自己的模型，且 `enabled = provider.enabled && model.enabled`。
      const alpha = latest.providers[0];
      expect(alpha.providerId).assertEqual('p-alpha');
      expect(alpha.modelCount).assertEqual(1);
      expect(alpha.models.length).assertEqual(1);
      expect(alpha.models[0].isCurrent).assertFalse();
      const beta = latest.providers[1];
      expect(beta.providerId).assertEqual('p-beta');
      // p-beta 自己 enabled=false，所以即便 m-beta enabled=true，行上仍是 false。
      expect(beta.enabled).assertFalse();
      expect(beta.models[0].enabled).assertFalse();
      expect(beta.models[0].isCurrent).assertTrue();

      // `SetDefaultModel` 成功 → 一条「已保存」提示，且网关收到同一个 id。
      vm.onIntent(aiConfigIntentSetDefaultModel('m-alpha'));
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 0));
      expect(effects[0].kind).assertEqual('ShowMessage');
      expect(effects[0].message).assertEqual('默认 AI 模型已保存');
      expect(gateway.lastDefaultModelId).assertEqual('m-alpha');

      // 网关失败 → 提示改用网关给的消息，不是写死的文案。
      gateway.failNext = true;
      vm.onIntent(aiConfigIntentSetDefaultModel('m-beta'));
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 1));
      expect(effects[1].message).assertEqual('网关拒绝写入');

      vm.dispose();
      console.info('[ContractCompile] AI 配置容器护栏通过');
    });

    it('章节摘要容器可构造且读配置/改草稿/保存对齐上游', 0, async () => {
      // 上游 `AiSummaryConfigViewModel.kt`（107 行）：
      //   init 读 `SUMMARIZE_CHAPTER` 预设 → promptTemplate / temperature / maxOutputTokens；
      //   读不到就落内置默认提示词 + DEFAULT_TEMPERATURE + 0，并置 initialized；
      //   七个 Intent 只改内存（OpenPromptDialog 记草稿、UpdateDialogPrompt 改草稿、
      //   UpdatePrompt 提交并关面板、CloseDialog 只关、ResetPrompt 回默认并发一条提示）；
      //   Save 走网关，成功用返回值回填后连发「已保存」+「返回」两个 Effect。
      const gateway = new AiProfileGatewayStub();

      // 契约层：默认值与工厂。
      const empty = emptyAiSummaryConfigUiState();
      expect(empty.loading).assertTrue();
      expect(empty.temperature).assertEqual(0.7);
      expect(empty.maxOutputTokens).assertEqual(0);
      expect(empty.initialized).assertFalse();
      expect(empty.activeDialog === undefined).assertTrue();
      expect(aiSummaryConfigIntentUpdatePrompt('p').textValue).assertEqual('p');
      expect(aiSummaryConfigIntentUpdatePrompt('p').kind).assertEqual('UpdatePrompt');

      // 没有配置：落默认值 + initialized，且不发任何 Effect（上游成功分支没有 Effect）。
      const vm = new AiSummaryConfigViewModel(gateway);
      const effects: AiSummaryConfigEffect[] = [];
      let latest: AiSummaryConfigUiState = emptyAiSummaryConfigUiState();
      vm.bindStateSink((state: AiSummaryConfigUiState): void => {
        latest = state;
      });
      vm.bindEffectSink((effect: AiSummaryConfigEffect): void => {
        effects.push(effect);
      });
      vm.initialize();
      await waitUntil((): Promise<boolean> => Promise.resolve(latest.initialized));
      expect(latest.loading).assertFalse();
      expect(latest.maxOutputTokens).assertEqual(0);
      expect(latest.promptTemplate.length > 0).assertTrue();
      expect(effects.length).assertEqual(0);

      // 有配置：三个值都从预设读出来（含 params 里的两项）。
      gateway.summaryPreset = {
        id: 'preset-summary', taskType: AI_TASK_SUMMARIZE_CHAPTER, name: '章节摘要',
        model: stubModelConfig('m-beta'), promptTemplate: '自定义摘要提示词',
        params: { reasoningLevel: 'medium', temperature: 1.25, maxOutputTokens: 2048 }
      };
      const vm2 = new AiSummaryConfigViewModel(gateway);
      let latest2: AiSummaryConfigUiState = emptyAiSummaryConfigUiState();
      vm2.bindStateSink((state: AiSummaryConfigUiState): void => {
        latest2 = state;
      });
      vm2.initialize();
      await waitUntil((): Promise<boolean> => Promise.resolve(latest2.initialized));
      expect(latest2.promptTemplate).assertEqual('自定义摘要提示词');
      expect(latest2.temperature).assertEqual(1.25);
      expect(latest2.maxOutputTokens).assertEqual(2048);
      expect(latest2.defaultPrompt).assertEqual(AI_PROMPT_DEFAULT_CHAPTER_SUMMARY);

      // 打开对话框 → 草稿 = 当前提示词；改草稿不改正式值。
      vm2.onIntent(aiSummaryConfigIntentOpenPromptDialog(latest2.promptTemplate));
      await waitUntil((): Promise<boolean> => {
        const dialog = latest2.activeDialog;
        return Promise.resolve(dialog !== undefined);
      });
      expect(latest2.promptTemplate).assertEqual('自定义摘要提示词');
      const opened = latest2.activeDialog;
      expect(opened === undefined ? '' : opened.currentPrompt).assertEqual('自定义摘要提示词');
      vm2.onIntent(aiSummaryConfigIntentUpdateDialogPrompt('草稿里的新提示词'));
      await waitUntil((): Promise<boolean> => {
        const dialog = latest2.activeDialog;
        return Promise.resolve(dialog !== undefined && dialog.currentPrompt === '草稿里的新提示词');
      });
      // 上游 `UpdateDialogPrompt` 只改对话框里的副本，正式提示词仍是旧值。
      expect(latest2.promptTemplate).assertEqual('自定义摘要提示词');

      // 确认 → 草稿成为正式值，同时面板关闭。
      vm2.onIntent(aiSummaryConfigIntentUpdatePrompt('草稿里的新提示词'));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(latest2.promptTemplate === '草稿里的新提示词' &&
          latest2.activeDialog === undefined);
      });
      expect(latest2.promptTemplate).assertEqual('草稿里的新提示词');

      // 参数两项直接改内存。
      vm2.onIntent(aiSummaryConfigIntentUpdateTemperature(0.3));
      vm2.onIntent(aiSummaryConfigIntentUpdateMaxOutputTokens(4096));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(latest2.temperature === 0.3 && latest2.maxOutputTokens === 4096);
      });
      expect(latest2.temperature).assertEqual(0.3);
      expect(latest2.maxOutputTokens).assertEqual(4096);

      // ResetPrompt：提示词回内置默认 + 一条「已恢复默认」提示。
      vm2.onIntent(aiSummaryConfigIntentResetPrompt());
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(latest2.promptTemplate === AI_PROMPT_DEFAULT_CHAPTER_SUMMARY);
      });
      expect(latest2.promptTemplate).assertEqual(AI_PROMPT_DEFAULT_CHAPTER_SUMMARY);

      // Save：网关收到当前三项，成功后回填 + 连发两条 Effect（已保存、返回）。
      const effects2: AiSummaryConfigEffect[] = [];
      vm2.bindEffectSink((effect: AiSummaryConfigEffect): void => {
        effects2.push(effect);
      });
      vm2.onIntent(aiSummaryConfigIntentSave());
      await waitUntil((): Promise<boolean> => Promise.resolve(effects2.length >= 2));
      expect(gateway.savedPromptTemplate).assertEqual(AI_PROMPT_DEFAULT_CHAPTER_SUMMARY);
      expect(gateway.savedTemperature).assertEqual(0.3);
      expect(gateway.savedMaxOutputTokens).assertEqual(4096);
      expect(effects2[0].kind).assertEqual('ShowMessage');
      expect(effects2[0].message).assertEqual('章节摘要配置已保存');
      expect(effects2[1].kind).assertEqual('NavigateBack');

      // 保存失败：只发一条提示，不返回。
      gateway.failSaveTaskPreset = true;
      vm2.onIntent(aiSummaryConfigIntentSave());
      await waitUntil((): Promise<boolean> => Promise.resolve(effects2.length >= 3));
      expect(effects2[2].message).assertEqual('摘要保存被拒绝');
      expect(effects2.length).assertEqual(3);

      // CloseDialog 只关面板。
      vm2.onIntent(aiSummaryConfigIntentOpenPromptDialog('x'));
      await waitUntil((): Promise<boolean> => Promise.resolve(latest2.activeDialog !== undefined));
      vm2.onIntent(aiSummaryConfigIntentCloseDialog());
      await waitUntil((): Promise<boolean> => Promise.resolve(latest2.activeDialog === undefined));
      expect(latest2.activeDialog === undefined).assertTrue();

      vm.dispose();
      vm2.dispose();
      console.info('[ContractCompile] 章节摘要容器护栏通过');
    });

    it('RSS 源调试容器可构造且分类切分/示例枚举对齐上游', 0, async () => {
      // 上游 `RssSourceDebugViewModel.kt:30-96`：
      //   `load` 找源 → 示例 = 我的(Search) + 系统(Search) + 各分类(Sort) → distinctBy(target, value)；
      //   找不到源 → status=Failed + ShowMessage("未获取到订阅源")；
      //   `start` 在 query 为空时只发 ShowMessage("调试内容不能为空")，不转 Running。
      // 分类切分对齐上游 `help/source/RssSourceExtensions.kt:38-45`：
      //   按 `(&&|\n)+` 切、按 `::` 拆、地址为空的丢弃、一条不剩时退回 ("", sourceUrl)。
      const ctx = appContext();
      const sourceUrl = 'rss-debug-test://contract/' + Date.now();

      // 契约层：默认值与工厂。
      const empty = emptyRssSourceDebugUiState();
      expect(empty.status).assertEqual('Loading');
      expect(empty.filter).assertEqual('All');
      expect(empty.target).assertEqual(RssSourceDebugTarget.Search);
      expect(rssSourceDebugIntentSetQuery('x').textValue).assertEqual('x');
      expect(RssSourceDebugTarget.Search).assertEqual(0);
      expect(RssSourceDebugTarget.Sort).assertEqual(1);
      expect(RssSourceDebugTarget.Content).assertEqual(2);

      // 纯函数：`&&` 切分 + `::` 拆分 + 空地址丢弃。
      const pairs = RssSourceSortUrls.split('科技::https://a.example.com/tech&&生活::https://b.example.com/life');
      expect(pairs.length).assertEqual(2);
      expect(pairs[0].name).assertEqual('科技');
      expect(pairs[0].url).assertEqual('https://a.example.com/tech');
      expect(pairs[1].name).assertEqual('生活');
      expect(pairs[1].url).assertEqual('https://b.example.com/life');
      // 换行也是分隔符。
      expect(RssSourceSortUrls.split('甲::u1\n乙::u2').length).assertEqual(2);
      // 没有 `::` 的整段地址被丢弃（上游 substringAfter 得到空串）。
      expect(RssSourceSortUrls.split('https://only.example.com').length).assertEqual(0);
      // 空串 → 空数组（由 resolve 负责退回单条）。
      expect(RssSourceSortUrls.split('').length).assertEqual(0);

      // 造一条订阅源：sortUrl 带两条分类。
      const source: RssSource = {
        sourceUrl: sourceUrl,
        sourceName: '契约护栏订阅源',
        sourceIcon: '',
        enabled: true,
        singleUrl: false,
        articleStyle: 0,
        enableJs: true,
        loadWithBaseUrl: true,
        showWebLog: false,
        lastUpdateTime: 0,
        customOrder: 0,
        type: 0,
        preload: false,
        cacheFirst: false,
        redirectPolicy: 'ASK_CROSS_ORIGIN',
        sortUrl: '科技::https://a.example.com/tech&&生活::https://b.example.com/life'
      };
      await RssSourceDao.insert(ctx, [source]);
      await appContainer().rssSource.load(ctx);

      const vm = new RssSourceDebugViewModel();
      const effects: RssSourceDebugEffect[] = [];
      let latest = emptyRssSourceDebugUiState();
      vm.bindStateSink((state) => {
        latest = state;
      });
      vm.bindEffectSink((effect) => {
        effects.push(effect);
      });
      vm.initialize(ctx, sourceUrl);
      await waitUntil((): Promise<boolean> => Promise.resolve(latest.status === 'Idle'));

      // 源名灌进状态，默认查询词是「我的」。
      expect(latest.sourceName).assertEqual('契约护栏订阅源');
      expect(latest.query).assertEqual('我的');
      // 示例：我的、系统两条搜索 + 两条分类。
      expect(latest.examples.length).assertEqual(4);
      expect(latest.examples[0].value).assertEqual('我的');
      expect(latest.examples[0].target).assertEqual(RssSourceDebugTarget.Search);
      expect(latest.examples[1].value).assertEqual('系统');
      expect(latest.examples[2].target).assertEqual(RssSourceDebugTarget.Sort);
      expect(latest.examples[2].value).assertEqual('https://a.example.com/tech');
      expect(latest.examples[3].value).assertEqual('https://b.example.com/life');

      // 空查询词 → 只发提示，状态不转 Running。
      vm.onIntent(rssSourceDebugIntentSetQuery('   '));
      vm.onIntent(rssSourceDebugIntentStart());
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 0));
      expect(effects[0].kind).assertEqual('ShowMessage');
      expect(effects[0].value).assertEqual('调试内容不能为空');
      expect(latest.status).assertEqual('Idle');

      // 停止：只有 Running 才转 Cancelled，Idle 保持。
      vm.onIntent(rssSourceDebugIntentStop());
      expect(latest.status).assertEqual('Idle');

      vm.dispose();

      // 找不到源 → Failed + 提示。
      const missing = new RssSourceDebugViewModel();
      const missingEffects: RssSourceDebugEffect[] = [];
      let missingState = emptyRssSourceDebugUiState();
      missing.bindStateSink((state) => {
        missingState = state;
      });
      missing.bindEffectSink((effect) => {
        missingEffects.push(effect);
      });
      missing.initialize(ctx, 'rss-debug-test://contract/__不存在__');
      await waitUntil((): Promise<boolean> => Promise.resolve(missingEffects.length > 0));
      expect(missingState.status).assertEqual('Failed');
      expect(missingEffects[0].value).assertEqual('未获取到订阅源');
      missing.dispose();

      await RssSourceDao.deleteByUrl(ctx, sourceUrl);
      console.info('[ContractCompile] RSS 源调试容器护栏通过');
    });

    it('「我的」容器可构造且 Web 服务开关与事件刷新对齐上游', 0, async () => {
      const ctx = appContext();
      // 上游 MyUiState 默认两字段。
      const empty = emptyMyUiState();
      expect(empty.isWebServiceRun).assertFalse();
      expect(empty.webServiceAddress).assertEqual('');

      // 上游 MyIntent 两支 + 工厂。
      expect(myIntentToggleWebService().kind).assertEqual('ToggleWebService');
      expect(myIntentStartWebService().kind).assertEqual('StartWebService');

      // 上游 MyEffect 一支 + 本地补的 ShowMessage。
      expect(myEffectRequestLocalNetworkPermission().kind).assertEqual('RequestLocalNetworkPermission');
      expect(myEffectShowMessage('x').message).assertEqual('x');

      // PrefClickEvent 到 MyIntent 的映射：只有 ToggleWebService 走容器，其余返回 undefined。
      expect(myIntentOfPrefClick(prefClickEventToggleWebService())?.kind).assertEqual('ToggleWebService');
      expect(myIntentOfPrefClick(prefClickEventOpenAbout()) === undefined).assertTrue();

      // 容器：初始态从服务现读；启动后状态与地址跟着服务走；停止后回到默认。
      await WebService.stop();
      const model = new MyViewModel();
      let state = model.currentState();
      expect(state.isWebServiceRun).assertFalse();
      expect(state.webServiceAddress).assertEqual('');

      const settings = appContainer().otherSettingsGateway;
      model.initialize(settings);
      state = model.currentState();
      expect(state.isWebServiceRun).assertFalse();

      // 直接调 WebService 起服务，再靠 WEB_SERVICE 事件刷新（不手动写状态）。
      const port = settings.currentSettings.webPort === undefined ? 1122 : settings.currentSettings.webPort;
      const started = await WebService.start(port);
      expect(started).assertTrue();
      EventBus.post(WEB_SERVICE, WebService.hostAddress());
      state = model.currentState();
      expect(state.isWebServiceRun).assertTrue();
      expect(state.webServiceAddress.length > 0).assertTrue();
      expect(state.webServiceAddress).assertEqual(WebService.hostAddress());

      // 停止后再发一次事件，地址必须清空（上游 `if (running) hostAddress else ""`）。
      await WebService.stop();
      EventBus.post(WEB_SERVICE, '');
      state = model.currentState();
      expect(state.isWebServiceRun).assertFalse();
      expect(state.webServiceAddress).assertEqual('');

      model.dispose();
      // 注销后事件不再影响状态。
      const before = model.currentState().isWebServiceRun;
      EventBus.post(WEB_SERVICE, 'ignored');
      expect(model.currentState().isWebServiceRun).assertEqual(before);
      console.info('[ContractCompile] 「我的」容器护栏通过');
    });

    it('阅读总览容器可构造且周期/日期推进对齐上游', 0, async () => {
      // 契约层：三支 Intent 工厂、默认态、周期加减。
      expect(readRecordOverviewIntentSetPeriod(ReadPeriod.WEEK).kind).assertEqual('SetPeriod');
      expect(readRecordOverviewIntentSetPeriod(ReadPeriod.WEEK).period).assertEqual(ReadPeriod.WEEK);
      expect(readRecordOverviewIntentNextDate().kind).assertEqual('NextDate');
      expect(readRecordOverviewIntentPreviousDate().kind).assertEqual('PreviousDate');

      // DAY：加减一天；跨月要正确进位。
      expect(shiftReferenceDate('2026-01-31', ReadPeriod.DAY, 1)).assertEqual('2026-02-01');
      expect(shiftReferenceDate('2026-03-01', ReadPeriod.DAY, -1)).assertEqual('2026-02-28');
      // WEEK：加减一周。
      expect(shiftReferenceDate('2026-01-01', ReadPeriod.WEEK, 1)).assertEqual('2026-01-08');
      // MONTH：月末夹取（1-31 加一月 → 2-28，不能溢出到 3 月）。
      expect(shiftReferenceDate('2026-01-31', ReadPeriod.MONTH, 1)).assertEqual('2026-02-28');
      expect(shiftReferenceDate('2026-03-31', ReadPeriod.MONTH, -1)).assertEqual('2026-02-28');
      // YEAR：闰日夹取（2024-02-29 加一年 → 2025-02-28）。
      expect(shiftReferenceDate('2024-02-29', ReadPeriod.YEAR, 1)).assertEqual('2025-02-28');
      // ALL：原样不动（上游 `ReadPeriod.ALL -> current`）。
      expect(shiftReferenceDate('2026-01-31', ReadPeriod.ALL, 1)).assertEqual('2026-01-31');

      // 容器：初始 period=DAY、referenceDate=今天。
      const model = new ReadRecordOverviewViewModel();
      let state = model.currentState();
      expect(state.period).assertEqual(ReadPeriod.DAY);
      expect(state.referenceDate).assertEqual(todayReferenceDate());
      expect(state.totalTime).assertEqual(0);
      expect(state.topBooks.length).assertEqual(0);

      // 改周期只改 period，referenceDate 不动（上游 setPeriod 只写 _period）。
      const anchorDate = state.referenceDate;
      model.onIntent(readRecordOverviewIntentSetPeriod(ReadPeriod.WEEK));
      await waitUntil(async () => model.currentState().period === ReadPeriod.WEEK);
      state = model.currentState();
      expect(state.period).assertEqual(ReadPeriod.WEEK);
      expect(state.referenceDate).assertEqual(anchorDate);

      // NextDate 按当前档位推进一周。
      model.onIntent(readRecordOverviewIntentNextDate());
      await waitUntil(async () => model.currentState().referenceDate !== anchorDate);
      expect(model.currentState().referenceDate)
        .assertEqual(shiftReferenceDate(anchorDate, ReadPeriod.WEEK, 1));

      // PreviousDate 退回。
      model.onIntent(readRecordOverviewIntentPreviousDate());
      await waitUntil(async () => model.currentState().referenceDate === anchorDate);
      expect(model.currentState().referenceDate).assertEqual(anchorDate);

      // ALL 档下 NextDate 不动日期。
      model.onIntent(readRecordOverviewIntentSetPeriod(ReadPeriod.ALL));
      await waitUntil(async () => model.currentState().period === ReadPeriod.ALL);
      const allDate = model.currentState().referenceDate;
      model.onIntent(readRecordOverviewIntentNextDate());
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 200); });
      expect(model.currentState().referenceDate).assertEqual(allDate);

      model.dispose();
      console.info('[ContractCompile] 阅读总览容器护栏通过');
    });

    it('下载缓存容器可构造且八个设置项/四个确认对话框对齐上游', 0, async () => {
      // 契约层：四个对话框枚举、默认态、工厂载荷。
      expect(DownloadCacheConfigDialog.ClearCoverCache).assertEqual(0);
      expect(DownloadCacheConfigDialog.ClearMangaCache).assertEqual(1);
      expect(DownloadCacheConfigDialog.ClearBookCache).assertEqual(2);
      expect(DownloadCacheConfigDialog.ShrinkDatabase).assertEqual(3);
      const empty = emptyDownloadCacheConfigUiState();
      expect(empty.dialog === undefined).assertTrue();
      expect(empty.coverCacheSizeMb).assertEqual(0);
      expect(empty.mangaCacheSizeMb).assertEqual(0);
      expect(downloadCacheIntentSetCacheBookThreadCount(4).kind).assertEqual('SetCacheBookThreadCount');
      expect(downloadCacheIntentSetCacheBookThreadCount(4).numberValue).assertEqual(4);
      expect(downloadCacheIntentSetPreDownloadNum(7).numberValue).assertEqual(7);
      expect(downloadCacheIntentSetUserAgent('UA/1').textValue).assertEqual('UA/1');
      expect(downloadCacheIntentShowDialog(DownloadCacheConfigDialog.ShrinkDatabase).dialog)
        .assertEqual(DownloadCacheConfigDialog.ShrinkDatabase);
      expect(downloadCacheIntentDismissDialog().kind).assertEqual('DismissDialog');
      expect(downloadCacheIntentConfirmDialog().kind).assertEqual('ConfirmDialog');
      expect(downloadCacheEffectMessage(DOWNLOAD_CACHE_COVER_CLEARED).message)
        .assertEqual(DOWNLOAD_CACHE_COVER_CLEARED);

      // 容器：写盘后必须回读到新值（本地无 Flow，靠 applySetting 显式回读）。
      const gateway = new DownloadCacheSettingsGatewayStub();
      const cleared: string[] = [];
      const model = new DownloadCacheConfigViewModel();
      const effects: DownloadCacheConfigEffect[] = [];
      model.bindEffectSink((effect: DownloadCacheConfigEffect) => {
        effects.push(effect);
      });
      model.initialize(appContext(), gateway,
        new ClearBookCacheUseCase(new BookCacheCleanupGatewayStub(cleared)),
        new ShrinkDatabaseUseCase(new DatabaseMaintenanceGatewayStub()));
      expect(model.currentState().settings.threadCount).assertEqual(16);
      expect(model.currentState().dialog === undefined).assertTrue();

      model.onIntent(downloadCacheIntentSetThreadCount(24));
      await waitUntil(async () => model.currentState().settings.threadCount === 24);
      expect(model.currentState().settings.threadCount).assertEqual(24);
      expect(gateway.saved.threadCount).assertEqual(24);

      // 上游 `coerceIn(1, CacheBook.maxDownloadConcurrency = 8)`。
      model.onIntent(downloadCacheIntentSetCacheBookThreadCount(99));
      await waitUntil(async () => model.currentState().settings.cacheBookThreadCount === 8);
      expect(model.currentState().settings.cacheBookThreadCount).assertEqual(8);
      model.onIntent(downloadCacheIntentSetCacheBookThreadCount(0));
      await waitUntil(async () => model.currentState().settings.cacheBookThreadCount === 1);
      expect(model.currentState().settings.cacheBookThreadCount).assertEqual(1);

      model.onIntent(downloadCacheIntentSetUserAgent('UA/1'));
      await waitUntil(async () => model.currentState().settings.userAgent === 'UA/1');
      expect(model.currentState().settings.userAgent).assertEqual('UA/1');

      // 对话框：Show 只改 dialog，Dismiss 清掉，Confirm 清掉并真的执行清理。
      model.onIntent(downloadCacheIntentShowDialog(DownloadCacheConfigDialog.ClearCoverCache));
      await waitUntil(async () => model.currentState().dialog === DownloadCacheConfigDialog.ClearCoverCache);
      expect(model.currentState().dialog).assertEqual(DownloadCacheConfigDialog.ClearCoverCache);
      model.onIntent(downloadCacheIntentDismissDialog());
      await waitUntil(async () => model.currentState().dialog === undefined);
      expect(model.currentState().dialog === undefined).assertTrue();

      model.onIntent(downloadCacheIntentShowDialog(DownloadCacheConfigDialog.ClearCoverCache));
      await waitUntil(async () => model.currentState().dialog === DownloadCacheConfigDialog.ClearCoverCache);
      model.onIntent(downloadCacheIntentConfirmDialog());
      await waitUntil(async () => effects.length > 0);
      expect(model.currentState().dialog === undefined).assertTrue();
      expect(effects[effects.length - 1].message).assertEqual(DOWNLOAD_CACHE_COVER_CLEARED);

      // 清理缓存要落到 use case（逐本丢副本走 executeAll）。
      model.onIntent(downloadCacheIntentShowDialog(DownloadCacheConfigDialog.ClearBookCache));
      await waitUntil(async () => model.currentState().dialog === DownloadCacheConfigDialog.ClearBookCache);
      model.onIntent(downloadCacheIntentConfirmDialog());
      await waitUntil(async () => cleared.length > 0);
      expect(cleared.length > 0).assertTrue();

      model.dispose();
      console.info('[ContractCompile] 下载缓存容器护栏通过');
    });

    it('阅读器私密闸门容器可构造且判定/解锁/撤销对齐上游', 0, async () => {
      // 契约层：判定式逐条对齐上游 `PrivateReadGate.kt:67-71`。
      const empty = emptyPrivateReadGateUiState();
      expect(empty.isChecking).assertTrue();
      expect(empty.bookUrl).assertEqual('');
      expect(empty.facts.isPrivate).assertFalse();
      expect(privateReadGateIsLocked(empty)).assertFalse();
      expect(privateReadGateTarget(empty) === undefined).assertTrue();

      const gateSettings = defaultPrivateAccessSettings();
      expect(gateSettings.verifyOnOpenBook).assertTrue();
      expect(gateSettings.verifyOnEnterGroup).assertTrue();
      expect(gateSettings.verifyOnAppStart).assertFalse();

      // 判定：判定中不锁（绝不能先渲染再遮住）、非私密不锁、开关关不锁。
      // 注意 access.isEnabled 必须为真，否则 isTargetGranted 恒真（上游 PrivateAccess.kt:83-88），
      // 判定会被「私密总开关关着」这一条短路掉，测不出闸门本身。
      const checking = emptyPrivateReadGateUiState();
      checking.facts = { isPrivate: true, groupMask: 0 };
      expect(privateReadGateIsLocked(checking)).assertFalse();

      const resolved = emptyPrivateReadGateUiState();
      resolved.isChecking = false;
      resolved.bookUrl = 'bk://gate/1';
      resolved.facts = { isPrivate: true, groupMask: 0 };
      resolved.access = {
        isUnlocked: false,
        hasPassword: true,
        isAppStartVerified: false,
        biometricStatus: PrivateBiometricStatus.Unavailable,
        biometricEnabled: false,
        grantedBookUrls: new Set<string>(),
        grantedGroupIds: new Set<number>(),
        isEnabled: true
      };
      expect(privateReadGateIsLocked(resolved)).assertTrue();

      const notPrivate = emptyPrivateReadGateUiState();
      notPrivate.isChecking = false;
      notPrivate.bookUrl = 'bk://gate/1';
      notPrivate.facts = { isPrivate: false, groupMask: 0 };
      notPrivate.access = resolved.access;
      expect(privateReadGateIsLocked(notPrivate)).assertFalse();

      const verifyOff = emptyPrivateReadGateUiState();
      verifyOff.isChecking = false;
      verifyOff.bookUrl = 'bk://gate/1';
      verifyOff.facts = { isPrivate: true, groupMask: 0 };
      verifyOff.access = resolved.access;
      verifyOff.settings = {
        verifyOnEnterGroup: true,
        verifyOnOpenBook: false,
        verifyOnAppStart: false,
        unlockScope: PrivateUnlockScope.AppSession,
        enabled: true,
        backgroundGraceSeconds: 0
      };
      expect(privateReadGateIsLocked(verifyOff)).assertFalse();

      // 已授权（EveryTime 档的单本授权）就不再拦。
      const granted = emptyPrivateReadGateUiState();
      granted.isChecking = false;
      granted.bookUrl = 'bk://gate/1';
      granted.facts = { isPrivate: true, groupMask: 0 };
      granted.settings = {
        verifyOnEnterGroup: true,
        verifyOnOpenBook: true,
        verifyOnAppStart: false,
        unlockScope: PrivateUnlockScope.EveryTime,
        enabled: true,
        backgroundGraceSeconds: 0
      };
      granted.access = {
        isUnlocked: false,
        hasPassword: true,
        isAppStartVerified: false,
        biometricStatus: PrivateBiometricStatus.Available,
        biometricEnabled: false,
        grantedBookUrls: new Set<string>(['bk://gate/1']),
        grantedGroupIds: new Set<number>(),
        isEnabled: true
      };
      expect(privateReadGateIsLocked(granted)).assertFalse();
      // 换一本没授权的就重新拦。
      const otherBook = emptyPrivateReadGateUiState();
      otherBook.isChecking = false;
      otherBook.bookUrl = 'bk://gate/2';
      otherBook.facts = { isPrivate: true, groupMask: 0 };
      otherBook.settings = granted.settings;
      otherBook.access = granted.access;
      expect(privateReadGateIsLocked(otherBook)).assertTrue();

      // 工厂载荷。
      expect(privateReadGateIntentResolve('bk://a').kind).assertEqual('Resolve');
      expect(privateReadGateIntentResolve('bk://a').bookUrl).assertEqual('bk://a');
      expect(privateReadGateIntentSubmitPassword('p').password).assertEqual('p');
      expect(privateReadGateIntentOpenLocalPasswordSettings().kind).assertEqual('OpenLocalPasswordSettings');
      expect(privateReadGateIntentRevokeGrant('bk://r').revokeBookUrl).assertEqual('bk://r');
      expect(privateReadGateEffectShowMessage(PRIVATE_UNLOCK_PASSWORD_ERROR).message)
        .assertEqual(PRIVATE_UNLOCK_PASSWORD_ERROR);
      expect(privateReadGateEffectNavigateToLocalPasswordSettings().kind)
        .assertEqual('NavigateToLocalPasswordSettings');

      // 容器：resolve 判定 → 密码错发提示 → 密码对翻解锁 → 撤销回锁定。
      const access = new PrivateAccessGatewayStub();
      const content = new PrivateContentGatewayStub();
      content.facts = { isPrivate: true, groupMask: 0 };
      const model = new PrivateReadGateViewModel();
      const effects: PrivateReadGateEffect[] = [];
      model.bindEffectSink((effect: PrivateReadGateEffect) => {
        effects.push(effect);
      });
      model.initialize(appContext(), access, content, appContainer().book);
      expect(model.currentState().isChecking).assertTrue();

      model.onIntent(privateReadGateIntentResolve('bk://gate/1'));
      await waitUntil(async () => !model.currentState().isChecking);
      expect(model.currentState().bookUrl).assertEqual('bk://gate/1');
      expect(model.currentState().facts.isPrivate).assertTrue();
      expect(privateReadGateIsLocked(model.currentState())).assertTrue();
      expect(content.lastFactsUrl).assertEqual('bk://gate/1');

      // 同一本书再 resolve 一次不重复查库（上游 `resolvedKey` 去重）。
      const queriesBefore = content.factsCalls;
      model.onIntent(privateReadGateIntentResolve('bk://gate/1'));
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 200); });
      expect(content.factsCalls).assertEqual(queriesBefore);

      // 密码错：只发 ShowMessage，不授予。
      model.onIntent(privateReadGateIntentSubmitPassword('wrong'));
      await waitUntil(async () => effects.length > 0);
      expect(effects[effects.length - 1].kind).assertEqual('ShowMessage');
      expect(effects[effects.length - 1].message).assertEqual(PRIVATE_UNLOCK_PASSWORD_ERROR);
      expect(access.verifyCalls).assertEqual(1);
      expect(privateReadGateIsLocked(model.currentState())).assertTrue();

      // 密码对：网关授予后重取 access，判定自然翻假。
      model.onIntent(privateReadGateIntentSubmitPassword('right'));
      await waitUntil(async () => !privateReadGateIsLocked(model.currentState()));
      expect(access.verifyCalls).assertEqual(2);
      expect(access.lastTargetBookUrl).assertEqual('bk://gate/1');
      expect(privateReadGateIsLocked(model.currentState())).assertFalse();

      // 撤销：回到锁定态（授权范围是「这一次阅读」）。
      model.onIntent(privateReadGateIntentRevokeGrant('bk://gate/1'));
      await waitUntil(async () => privateReadGateIsLocked(model.currentState()));
      expect(access.revokedBookUrls.length).assertEqual(1);
      expect(access.revokedBookUrls[0]).assertEqual('bk://gate/1');
      expect(privateReadGateIsLocked(model.currentState())).assertTrue();

      // 去设置密码：发跳转 Effect。
      model.onIntent(privateReadGateIntentOpenLocalPasswordSettings());
      await waitUntil(async () => effects[effects.length - 1].kind === 'NavigateToLocalPasswordSettings');
      expect(effects[effects.length - 1].kind).assertEqual('NavigateToLocalPasswordSettings');

      model.dispose();
      console.info('[ContractCompile] 阅读器私密闸门容器护栏通过');
    });

    it('自定义主题容器可构造且取色/种子色/写盘对齐上游', 0, async () => {
      // 契约层：颜色工具对齐上游 `CustomThemeScreen.kt:216 formatColorOption` 与
      // `CustomThemeScreen.kt:229-269 colorForPicker`。
      expect(customThemeColorOption(0) === undefined).assertTrue();
      expect(customThemeColorOption(0xFF5722)).assertEqual('#00FF5722');
      expect(customThemeColorHex(0)).assertEqual('');
      expect(customThemeColorHex(0xFF5722)).assertEqual('#FF5722');
      // 8 位只取后 6 位，6 位补不透明 alpha；结果是有符号 32 位（与上游 Kotlin Int 同域）。
      // 非法输入回 0 而不是纯黑，否则「重置」会把「未设置」写成「显式纯黑」。
      expect(customThemeColorFromHex('#FFFF5722')).assertEqual(0xFFFF5722 | 0);
      expect(customThemeColorFromHex('#FF5722')).assertEqual(0xFFFF5722 | 0);
      expect(customThemeColorFromHex('')).assertEqual(0);
      expect(customThemeColorFromHex('红色')).assertEqual(0);
      expect(customThemeColorFromHex('#12345')).assertEqual(0);

      // 取色面板初值：12 个深色槽按日/夜分别取，两个种子色取 `customPrimary`/`customNightPrimary`。
      const pickerState = emptyCustomThemeUiState();
      pickerState.themeColor = 0x112233;
      pickerState.themeColorNight = 0x445566;
      pickerState.primarySeedColor = 0x778899;
      pickerState.nightPrimarySeedColor = 0xAABBCC;
      expect(customThemeColorForPicker(pickerState)).assertEqual(0);
      pickerState.activePicker = customThemePickerDeepColor(CustomThemeColorSlot.Primary);
      expect(customThemeColorForPicker(pickerState)).assertEqual(0x112233);
      pickerState.activePicker = customThemePickerDeepColor(CustomThemeColorSlot.PrimaryNight);
      expect(customThemeColorForPicker(pickerState)).assertEqual(0x445566);
      pickerState.activePicker = customThemePickerDaySeed();
      expect(customThemeColorForPicker(pickerState)).assertEqual(0x778899);
      pickerState.activePicker = customThemePickerNightSeed();
      expect(customThemeColorForPicker(pickerState)).assertEqual(0xAABBCC);

      // 工厂载荷。
      expect(customThemeIntentDeepPersonalizationChanged(true).boolValue).assertTrue();
      expect(customThemeIntentPaletteStyleChanged('vibrant').textValue).assertEqual('vibrant');
      expect(customThemeIntentCustomContrastChanged('High').textValue).assertEqual('High');
      expect(customThemeIntentMaterialVersionChanged('material2').textValue).assertEqual('material2');
      expect(customThemeIntentOpenPicker(customThemePickerDaySeed()).picker?.kind).assertEqual('DaySeed');
      expect(customThemeIntentDismissPicker().kind).assertEqual('DismissPicker');
      expect(customThemeIntentColorSelected(0x123456).numberValue).assertEqual(0x123456);
      expect(customThemeEffectApplyLegacyPrimarySeed(0x654321).color).assertEqual(0x654321);
      expect(customThemeEffectSettingsUpdateFailed('坏了').message).assertEqual('坏了');

      // 容器：整份映射 → 打开面板不动盘 → 选色写盘并关面板 → 种子色额外发 effect。
      const gateway = new ThemeSettingsGatewayStub();
      const model = new CustomThemeViewModel(gateway);
      const states: CustomThemeUiState[] = [];
      const effects: CustomThemeEffect[] = [];
      model.bindStateSink((state: CustomThemeUiState) => {
        states.push(state);
      });
      model.bindEffectSink((effect: CustomThemeEffect) => {
        effects.push(effect);
      });
      model.initialize();
      await waitUntil(async () => states.length > 0);

      // 上游 `toUiState` 的兜底：网关没给的字段按默认值落地，不能是 undefined。
      expect(model.currentState().paletteStyle).assertEqual('tonalSpot');
      expect(model.currentState().customContrast).assertEqual('Default');
      expect(model.currentState().materialVersion).assertEqual('material3');
      expect(model.currentState().enableDeepPersonalization).assertFalse();

      // 打开取色面板：只动本地状态，不写盘。
      const writesBefore = gateway.writes;
      model.onIntent(customThemeIntentOpenPicker(customThemePickerDeepColor(CustomThemeColorSlot.Primary)));
      await waitUntil(async () => model.currentState().activePicker !== undefined);
      expect(model.currentState().activePicker?.kind).assertEqual('DeepColor');
      expect(gateway.writes).assertEqual(writesBefore);

      // 选色：写进 `themeColor`，并把 activePicker 清空（上游 `selectColor` 末尾）。
      model.onIntent(customThemeIntentColorSelected(0x0A0B0C));
      await waitUntil(async () => model.currentState().themeColor === 0x0A0B0C);
      expect(gateway.saved.themeColor).assertEqual(0x0A0B0C);
      expect(model.currentState().activePicker === undefined).assertTrue();

      // 日间种子色：写 `customPrimary` 并额外发 `ApplyLegacyPrimarySeed`。
      model.onIntent(customThemeIntentOpenPicker(customThemePickerDaySeed()));
      await waitUntil(async () => model.currentState().activePicker !== undefined);
      const effectsBefore = effects.length;
      model.onIntent(customThemeIntentColorSelected(0x135724));
      await waitUntil(async () => gateway.saved.customPrimary === 0x135724);
      expect(model.currentState().primarySeedColor).assertEqual(0x135724);
      const seedEffects = effects.filter((effect: CustomThemeEffect) => effect.kind === 'ApplyLegacyPrimarySeed');
      expect(effects.length > effectsBefore).assertTrue();
      expect(seedEffects[seedEffects.length - 1].color).assertEqual(0x135724);

      // 夜间种子色：只写 `customNightPrimary`，不发 effect（上游同）。
      model.onIntent(customThemeIntentOpenPicker(customThemePickerNightSeed()));
      await waitUntil(async () => model.currentState().activePicker !== undefined);
      const seedCountBefore = effects.filter((e: CustomThemeEffect) => e.kind === 'ApplyLegacyPrimarySeed').length;
      model.onIntent(customThemeIntentColorSelected(0x246813));
      await waitUntil(async () => gateway.saved.customNightPrimary === 0x246813);
      expect(model.currentState().nightPrimarySeedColor).assertEqual(0x246813);
      expect(effects.filter((e: CustomThemeEffect) => e.kind === 'ApplyLegacyPrimarySeed').length)
        .assertEqual(seedCountBefore);

      // 四个直接写盘的 intent。
      model.onIntent(customThemeIntentDeepPersonalizationChanged(true));
      await waitUntil(async () => gateway.saved.enableDeepPersonalization === true);
      expect(model.currentState().enableDeepPersonalization).assertTrue();
      model.onIntent(customThemeIntentPaletteStyleChanged('vibrant'));
      await waitUntil(async () => gateway.saved.paletteStyle === 'vibrant');
      expect(model.currentState().paletteStyle).assertEqual('vibrant');
      model.onIntent(customThemeIntentCustomContrastChanged('High'));
      await waitUntil(async () => gateway.saved.customContrast === 'High');
      expect(model.currentState().customContrast).assertEqual('High');
      model.onIntent(customThemeIntentMaterialVersionChanged('material2'));
      await waitUntil(async () => gateway.saved.materialVersion === 'material2');
      expect(model.currentState().materialVersion).assertEqual('material2');

      // 写盘失败发 `SettingsUpdateFailed`，且本地状态不跟着变。
      gateway.failNext = true;
      const paletteBefore = model.currentState().paletteStyle;
      model.onIntent(customThemeIntentPaletteStyleChanged('rainbow'));
      await waitUntil(async () => effects.some((effect: CustomThemeEffect) => effect.kind === 'SettingsUpdateFailed'));
      expect(effects[effects.length - 1].kind).assertEqual('SettingsUpdateFailed');
      expect(model.currentState().paletteStyle).assertEqual(paletteBefore);

      // 关面板。
      model.onIntent(customThemeIntentOpenPicker(customThemePickerDaySeed()));
      await waitUntil(async () => model.currentState().activePicker !== undefined);
      model.onIntent(customThemeIntentDismissPicker());
      await waitUntil(async () => model.currentState().activePicker === undefined);
      expect(model.currentState().activePicker === undefined).assertTrue();

      model.dispose();
      console.info('[ContractCompile] 自定义主题容器护栏通过');
    });

    it('壳层设置网关映射到主题快照的 30 项且只碰壳层字段', 0, async () => {
      // 上游 `AppShellSettings` 与 `ThemeSettings` 共用一份 DataStore；本地壳层字段实际落在
      // `legado_theme`（`ThemeSettingsRepository`）。本用例守的是两者之间的映射表：
      // 读（快照 → AppShellSettings）与写（AppShellSettings → 快照）必须逐项对上，
      // 且写回时不能碰主题自己的字段（上游 `toPrefMap()` 只写壳层键）。
      const snapshot = defaultThemeSnapshot();

      // 新增的两个壳层键默认值（`AppShellSettings.kt:5` / `:19`）。
      expect(snapshot.composeEngine).assertEqual(APP_SHELL_COMPOSE_ENGINE_DEFAULT);
      expect(snapshot.navExtended).assertFalse();

      // 读：快照 → AppShellSettings，逐项断言。
      const shell = appShellSettingsFromThemeSnapshot(snapshot);
      expect(shell.themeMode).assertEqual(snapshot.themeMode);
      expect(shell.fontScale).assertEqual(snapshot.fontScale);
      expect(shell.composeEngine).assertEqual(snapshot.composeEngine);
      expect(shell.showHome).assertEqual(snapshot.showHome);
      expect(shell.showDiscovery).assertEqual(snapshot.showDiscovery);
      expect(shell.showRss).assertEqual(snapshot.showRss);
      expect(shell.showStatusBar).assertEqual(snapshot.showStatusBar);
      expect(shell.swipeAnimation).assertEqual(snapshot.swipeAnimation);
      // 两个改名项：上游 `predictiveBackEnabled` / `readerSharedElementEnabled`。
      expect(shell.predictiveBackEnabled).assertEqual(snapshot.predictiveBack);
      expect(shell.readerSharedElementEnabled).assertEqual(snapshot.readerSharedElement);
      expect(shell.showBottomView).assertEqual(snapshot.showBottomView);
      expect(shell.useFloatingBottomBar).assertEqual(snapshot.useFloatingBottomBar);
      expect(shell.useFloatingBottomBarLiquidGlass).assertEqual(snapshot.useFloatingBottomBarLiquidGlass);
      expect(shell.tabletInterface).assertEqual(snapshot.tabletInterface);
      expect(shell.multiPaneMode).assertEqual(snapshot.multiPaneMode);
      expect(shell.labelVisibilityMode).assertEqual(snapshot.labelVisibilityMode);
      expect(shell.defaultHomePage).assertEqual(snapshot.defaultHomePage);
      expect(shell.mainNavigationOrder).assertEqual(snapshot.mainNavigationOrder);
      expect(shell.navExtended).assertEqual(snapshot.navExtended);
      expect(shell.navIconHome).assertEqual(snapshot.navIconHome);
      expect(shell.navIconBookshelf).assertEqual(snapshot.navIconBookshelf);
      expect(shell.navIconExplore).assertEqual(snapshot.navIconExplore);
      expect(shell.navIconRss).assertEqual(snapshot.navIconRss);
      expect(shell.navIconMy).assertEqual(snapshot.navIconMy);
      expect(shell.navIconHomeSelected).assertEqual(snapshot.navIconHomeSelected);
      expect(shell.navIconBookshelfSelected).assertEqual(snapshot.navIconBookshelfSelected);
      expect(shell.navIconExploreSelected).assertEqual(snapshot.navIconExploreSelected);
      expect(shell.navIconRssSelected).assertEqual(snapshot.navIconRssSelected);
      expect(shell.navIconMySelected).assertEqual(snapshot.navIconMySelected);
      // 默认值口径：本地 `launcherIconId` 空串 = 用内置图标，对应上游默认 `"ic_launcher"`。
      expect(shell.launcherIcon).assertEqual('ic_launcher');

      // 显式设了图标名就原样带出。
      snapshot.launcherIconId = 'custom_icon';
      expect(appShellSettingsFromThemeSnapshot(snapshot).launcherIcon).assertEqual('custom_icon');

      // 写：AppShellSettings → 快照。主题字段必须原样保留。
      const paletteBefore = snapshot.paletteIndex;
      const opacityBefore = snapshot.containerOpacity;
      const themeModeBefore = snapshot.themeMode;
      const next: AppShellSettings = {
        themeMode: '1',
        fontScale: 14,
        composeEngine: 'miuix',
        showHome: false,
        showDiscovery: false,
        showRss: false,
        showStatusBar: false,
        swipeAnimation: false,
        predictiveBackEnabled: false,
        readerSharedElementEnabled: false,
        showBottomView: false,
        useFloatingBottomBar: true,
        useFloatingBottomBarLiquidGlass: true,
        tabletInterface: 'on',
        multiPaneMode: 'two',
        labelVisibilityMode: 'labeled',
        defaultHomePage: 'home',
        mainNavigationOrder: 'my,rss,explore,bookshelf,home',
        navExtended: true,
        navIconHome: 'h1',
        navIconBookshelf: 'b1',
        navIconExplore: 'e1',
        navIconRss: 'r1',
        navIconMy: 'm1',
        navIconHomeSelected: 'h2',
        navIconBookshelfSelected: 'b2',
        navIconExploreSelected: 'e2',
        navIconRssSelected: 'r2',
        navIconMySelected: 'm2',
        launcherIcon: 'ic_launcher'
      };
      applyAppShellSettingsToThemeSnapshot(snapshot, next);
      expect(snapshot.themeMode).assertEqual('1');
      expect(snapshot.fontScale).assertEqual(14);
      expect(snapshot.composeEngine).assertEqual('miuix');
      expect(snapshot.showHome).assertFalse();
      expect(snapshot.showDiscovery).assertFalse();
      expect(snapshot.showRss).assertFalse();
      expect(snapshot.showStatusBar).assertFalse();
      expect(snapshot.swipeAnimation).assertFalse();
      expect(snapshot.predictiveBack).assertFalse();
      expect(snapshot.readerSharedElement).assertFalse();
      expect(snapshot.showBottomView).assertFalse();
      expect(snapshot.useFloatingBottomBar).assertTrue();
      expect(snapshot.useFloatingBottomBarLiquidGlass).assertTrue();
      expect(snapshot.tabletInterface).assertEqual('on');
      expect(snapshot.multiPaneMode).assertEqual('two');
      expect(snapshot.labelVisibilityMode).assertEqual('labeled');
      expect(snapshot.defaultHomePage).assertEqual('home');
      expect(snapshot.mainNavigationOrder).assertEqual('my,rss,explore,bookshelf,home');
      expect(snapshot.navExtended).assertTrue();
      expect(snapshot.navIconHome).assertEqual('h1');
      expect(snapshot.navIconBookshelf).assertEqual('b1');
      expect(snapshot.navIconExplore).assertEqual('e1');
      expect(snapshot.navIconRss).assertEqual('r1');
      expect(snapshot.navIconMy).assertEqual('m1');
      expect(snapshot.navIconHomeSelected).assertEqual('h2');
      expect(snapshot.navIconBookshelfSelected).assertEqual('b2');
      expect(snapshot.navIconExploreSelected).assertEqual('e2');
      expect(snapshot.navIconRssSelected).assertEqual('r2');
      expect(snapshot.navIconMySelected).assertEqual('m2');
      // `ic_launcher` 写回成空串（本地「空串 = 内置图标」口径）。
      expect(snapshot.launcherIconId).assertEqual('');
      // 主题自己的字段一个都不能被写动。
      expect(snapshot.paletteIndex).assertEqual(paletteBefore);
      expect(snapshot.containerOpacity).assertEqual(opacityBefore);
      expect(themeModeBefore === snapshot.themeMode).assertFalse();

      // 只给部分字段时，未给的字段保持原值（`undefined` 守卫）。
      const partial: AppShellSettings = { navExtended: false };
      applyAppShellSettingsToThemeSnapshot(snapshot, partial);
      expect(snapshot.navExtended).assertFalse();
      expect(snapshot.composeEngine).assertEqual('miuix');
      expect(snapshot.defaultHomePage).assertEqual('home');

      console.info('[ContractCompile] 壳层设置映射护栏通过');
    });

    it('RSS 文章容器可构造且 init 幂等/翻页守卫/落库对齐上游', 0, async () => {
      // 上游 `RssArticlesViewModel.kt`：`init` 同参不重入、异参重置分页；`loadMore` 三连守卫；
      // `loadMoreSuccess` 首末条都在库时停止且不落库。这几条不触网，可以真断言。
      const ctx = appContext();
      const repository = new RssArticleRepository();

      // 契约层：默认值、派生、工厂。
      const empty = emptyRssArticlesLoadState();
      expect(empty.isRefreshing).assertFalse();
      expect(empty.isLoadingMore).assertFalse();
      expect(empty.hasMore).assertTrue();
      expect(empty.errorMessage).assertEqual('');
      expect(rssArticlesCanLoadMore(empty)).assertTrue();
      expect(rssArticlesCanLoadMore({ isRefreshing: true, isLoadingMore: false, hasMore: true, errorMessage: '' })).assertFalse();
      expect(rssArticlesCanLoadMore({ isRefreshing: false, isLoadingMore: true, hasMore: true, errorMessage: '' })).assertFalse();
      expect(rssArticlesCanLoadMore({ isRefreshing: false, isLoadingMore: false, hasMore: false, errorMessage: '' })).assertFalse();
      expect(rssArticlesCanLoadMore({ isRefreshing: false, isLoadingMore: false, hasMore: true, errorMessage: 'x' })).assertFalse();
      const initIntent = rssArticlesIntentInit('科技', 'https://a/tech', '安卓');
      expect(initIntent.kind).assertEqual('Init');
      expect(initIntent.sortName).assertEqual('科技');
      expect(initIntent.sortUrl).assertEqual('https://a/tech');
      expect(initIntent.searchKey).assertEqual('安卓');
      expect(rssArticlesIntentLoadArticles().kind).assertEqual('LoadArticles');
      expect(rssArticlesIntentLoadMore().kind).assertEqual('LoadMore');
      expect(rssArticlesEffectShowToast('出错了').message).assertEqual('出错了');

      // 容器：构造 + 首次 sink 立刻拿到默认状态。
      const vm = new RssArticlesViewModel();
      let observed: RssArticlesLoadState = emptyRssArticlesLoadState();
      let sinkCalls = 0;
      const effects: RssArticlesEffect[] = [];
      vm.bindStateSink((state: RssArticlesLoadState) => {
        observed = state;
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: RssArticlesEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      expect(observed.hasMore).assertTrue();
      vm.initialize(ctx, repository);

      // 同参 init 不重入：先 init 一次，再同参 init，不应再推状态。
      vm.onIntent(rssArticlesIntentInit('科技', 'https://a/tech', '安卓'), undefined);
      const callsAfterFirstInit = sinkCalls;
      vm.onIntent(rssArticlesIntentInit('科技', 'https://a/tech', '安卓'), undefined);
      expect(sinkCalls).assertEqual(callsAfterFirstInit);
      expect(vm.currentSortName()).assertEqual('科技');

      // 异参 init 重置分页并推一次状态（`hasMore` 回到 true）。
      vm.onIntent(rssArticlesIntentInit('生活', 'https://a/life', ''), undefined);
      expect(vm.currentSortName()).assertEqual('生活');
      expect(observed.hasMore).assertTrue();
      expect(observed.errorMessage).assertEqual('');

      // 缺 rules 时 `LoadArticles` / `LoadMore` 静默返回：不触网、不改状态、不发 effect。
      const callsBeforeGuard = sinkCalls;
      vm.onIntent(rssArticlesIntentLoadArticles(), undefined);
      vm.onIntent(rssArticlesIntentLoadMore(), undefined);
      expect(sinkCalls).assertEqual(callsBeforeGuard);
      expect(effects.length).assertEqual(0);

      // 有 rules 但 `nextPageUrl` 为空：`loadMore` 在触网前就 return。
      const rules = RssSourceRulesParser.parse('');
      vm.onIntent(rssArticlesIntentLoadMore(), rules);
      expect(effects.length).assertEqual(0);
      expect(observed.isLoadingMore).assertFalse();

      // dispose 之后 onIntent 不再产生任何推送或 effect。
      vm.dispose();
      const callsBeforeDispose = sinkCalls;
      vm.onIntent(rssArticlesIntentInit('别的', '', ''), undefined);
      expect(sinkCalls).assertEqual(callsBeforeDispose);
      expect(effects.length).assertEqual(0);

      // 仓储层：insert / findByLink / append / clearOld 与上游语义一致。
      const origin = 'rss-test://articles/' + Date.now();
      const first: RssArticle = {
        origin: origin, sort: '科技', title: '第一篇', order: 100,
        link: 'https://a/1', group: '', read: false, type: 0, durPos: 0
      };
      const second: RssArticle = {
        origin: origin, sort: '科技', title: '第二篇', order: 99,
        link: 'https://a/2', group: '', read: false, type: 0, durPos: 0
      };
      await repository.insert(ctx, [first, second]);
      const found = await repository.findByLink(ctx, origin, 'https://a/1');
      expect(found !== undefined).assertTrue();
      expect(found?.title).assertEqual('第一篇');
      // append 是 IGNORE：同 link 不同标题不会覆盖。
      const overwritten: RssArticle = {
        origin: origin, sort: '科技', title: '被覆盖', order: 98,
        link: 'https://a/1', group: '', read: false, type: 0, durPos: 0
      };
      await repository.append(ctx, [overwritten]);
      const stillFirst = await repository.findByLink(ctx, origin, 'https://a/1');
      expect(stillFirst?.title).assertEqual('第一篇');
      // clearOld 删的是 `order < 给定值`（上游 SQL `order < :order`）：
      // 传 100 只留 order=100 的第一篇，order=99 的第二篇被清掉。
      await repository.clearOld(ctx, origin, '科技', 100);
      const remaining = await repository.listByOriginSort(ctx, origin, '科技');
      expect(remaining.length).assertEqual(1);
      expect(remaining[0].link).assertEqual('https://a/1');
      await repository.deleteByOrigin(ctx, origin);

      console.info('[ContractCompile] RSS 文章容器护栏通过');
    });

    it('RSS 分类容器可构造且分类解析/布局切换/阅读记录对齐上游', 0, async () => {
      // 上游 `RssSortViewModel.kt`（145 行）：`initDataSource` 查不到源时造空壳不抛、
      // `loadSorts` 三分支（搜索词 / 显式 sortUrl / 源的 `sortUrls()`）、`switchLayout`
      // 0→1→2→3→0 并落库、`read` 写阅读记录、`deleteAllRecord` 清空。
      const ctx = appContext();
      const sourceRepository = new RssSourceRepository();
      const articleRepository = new RssArticleRepository();
      const recordRepository = new RssReadRecordRepository();
      const layoutRepository = new BookshelfLayoutRepository();

      // 契约层：默认值与工厂。
      const empty = emptyRssSortUiState();
      expect(empty.url).assertEqual('');
      expect(empty.articleStyle).assertEqual(0);
      expect(empty.redirectPolicy).assertEqual('ALLOW_ALL');
      expect(empty.shouldShowExpandButton).assertFalse();
      expect(empty.sortList.length).assertEqual(0);
      expect(rssSortIntentInitDataSource('https://a').kind).assertEqual('InitDataSource');
      expect(rssSortIntentInitDataSource('https://a').sourceUrl).assertEqual('https://a');
      expect(rssSortIntentLoadSorts('', '安卓').searchKey).assertEqual('安卓');
      expect(rssSortIntentSwitchLayout().kind).assertEqual('SwitchLayout');
      expect(rssSortIntentRead('https://a/1', '标题').link).assertEqual('https://a/1');
      expect(rssSortIntentRead('https://a/1', '标题').title).assertEqual('标题');
      expect(rssSortIntentUpdateRedirectPolicy('BLOCK_ALL').redirectPolicy).assertEqual('BLOCK_ALL');
      expect(rssSortEffectShowToast('失败').message).assertEqual('失败');
      expect(rssSortEffectRecordsLoaded().kind).assertEqual('RecordsLoaded');

      // 容器：首次 sink 立刻拿到默认状态。
      const vm = new RssSortViewModel();
      let observed: RssSortUiState = emptyRssSortUiState();
      let sinkCalls = 0;
      const effects: RssSortEffect[] = [];
      vm.bindStateSink((state: RssSortUiState) => {
        observed = state;
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: RssSortEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      vm.initialize(ctx, sourceRepository, articleRepository, recordRepository, layoutRepository);

      // `initDataSource` 查不到源时造空壳：url 有值、sourceName 空、不抛。
      const missingUrl = 'rss-test://missing/' + Date.now();
      vm.onIntent(rssSortIntentInitDataSource(missingUrl));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().url.length > 0));
      expect(vm.currentState().url).assertEqual(missingUrl);
      expect(vm.currentState().sourceName).assertEqual('');
      expect(vm.currentSourceUrl()).assertEqual(missingUrl);

      // `loadSorts` 第三分支：源没有 sortUrl 时退回 `(空名, sourceUrl)` 一条。
      vm.onIntent(rssSortIntentLoadSorts('', ''));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().sortList.length > 0));
      const fallbackList = vm.currentState().sortList;
      expect(fallbackList.length).assertEqual(1);
      expect(fallbackList[0].url).assertEqual(missingUrl);

      // 显式 sortUrl 走 `parseSortUrl`：`名::址&&名2::址2` 由 `sortUrls()` 切，
      // 而 `parseSortUrl` 只认 JSON 或单条，这里用单条验证「原样一条」。
      vm.onIntent(rssSortIntentLoadSorts('https://a/explicit', ''));
      await waitUntil((): Promise<boolean> => Promise.resolve(
        vm.currentState().sortList.length === 1
          && vm.currentState().sortList[0].url === 'https://a/explicit'));
      expect(vm.currentState().sortList[0].url).assertEqual('https://a/explicit');

      // 搜索词分支：源没有 searchUrl 时分类列表为空。
      vm.onIntent(rssSortIntentLoadSorts('', '安卓'));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().sortList.length === 0));
      expect(vm.currentState().sortList.length).assertEqual(0);

      // `switchLayout` 需要真实源才能落库，先插一条再 init。
      const sourceUrl = 'rss-test://layout/' + Date.now();
      const seeded: RssSource = {
        sourceUrl: sourceUrl,
        sourceName: '布局测试源',
        sourceIcon: '',
        enabled: true,
        singleUrl: false,
        articleStyle: 0,
        enableJs: true,
        loadWithBaseUrl: true,
        showWebLog: false,
        lastUpdateTime: 0,
        customOrder: 0,
        type: 0,
        preload: false,
        cacheFirst: false,
        redirectPolicy: 'ALLOW_ALL'
      } as RssSource;
      await RssSourceDao.deleteByUrl(ctx, sourceUrl);
      await RssSourceDao.insert(ctx, [seeded]);
      vm.onIntent(rssSortIntentInitDataSource(sourceUrl));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().sourceUrl === sourceUrl));
      expect(vm.currentState().sourceName).assertEqual('布局测试源');
      expect(vm.currentState().articleStyle).assertEqual(0);

      // 0 → 1 → 2 → 3 → 0，每次都要真的写回库（上游 `rssRepository.updateSources`）。
      const expectStyles: number[] = [1, 2, 3, 0];
      for (let index = 0; index < expectStyles.length; index++) {
        vm.onIntent(rssSortIntentSwitchLayout());
        const want = expectStyles[index];
        await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().articleStyle === want));
        expect(vm.currentState().articleStyle).assertEqual(want);
        const stored = await RssSourceDao.getByKey(ctx, sourceUrl);
        expect(stored !== undefined).assertTrue();
        expect(stored?.articleStyle).assertEqual(want);
      }

      // 重定向策略落库。
      vm.onIntent(rssSortIntentUpdateRedirectPolicy('BLOCK_ALL'));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().redirectPolicy === 'BLOCK_ALL'));
      expect(vm.currentState().redirectPolicy).assertEqual('BLOCK_ALL');
      const policyStored = await RssSourceDao.getByKey(ctx, sourceUrl);
      expect(policyStored?.redirectPolicy).assertEqual('BLOCK_ALL');

      // 阅读记录：上游 `read(rssArticle)` 只做 `readRecordRepository.insert(...)`，
      // 不碰 ViewModel 里的记录列表（列表由 `onReadRecord` 现查现取）。
      // 所以这里先断言落库，再 `loadRecords` 让它从库读回并推 `RecordsLoaded`。
      await RssReadRecordDao.deleteAllRecord(ctx);
      vm.onIntent(rssSortIntentRead('https://a/read-1', '读过的标题'));
      // `read` 走容器的串行 taskChain，`onIntent` 返回时还没写完；
      // 用「库里出现这条」当条件，而不是空等一拍。
      await waitUntil(async (): Promise<boolean> => {
        const rows = await RssReadRecordDao.getRecords(ctx);
        return rows.length > 0;
      });
      const storedRecords = await RssReadRecordDao.getRecords(ctx);
      expect(storedRecords.length).assertEqual(1);
      expect(storedRecords[0].record).assertEqual('https://a/read-1');
      expect(storedRecords[0].title).assertEqual('读过的标题');
      expect(vm.currentRecords().length).assertEqual(0);
      vm.onIntent(rssSortIntentLoadRecords());
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > 0));
      expect(effects[effects.length - 1].kind).assertEqual('RecordsLoaded');
      expect(vm.currentRecords().length).assertEqual(1);
      expect(vm.currentRecords()[0].record).assertEqual('https://a/read-1');
      vm.onIntent(rssSortIntentDeleteAllRecord());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentRecords().length === 0));
      expect(vm.currentRecords().length).assertEqual(0);
      const afterClear = await RssReadRecordDao.getRecords(ctx);
      expect(afterClear.length).assertEqual(0);

      // dispose 之后不再推送。
      vm.dispose();
      const callsBeforeDispose = sinkCalls;
      vm.onIntent(rssSortIntentSwitchLayout());
      expect(sinkCalls).assertEqual(callsBeforeDispose);

      // 清场。
      await RssSourceDao.deleteByUrl(ctx, sourceUrl);
      await RssReadRecordDao.deleteAllRecord(ctx);

      console.info('[ContractCompile] RSS 分类容器护栏通过');
    });

    it('RSS 收藏容器可构造且分组串合并/过滤/批量删除对齐上游', 0, async () => {
      // 上游 `RssFavoritesViewModel.kt`（161 行）：
      //   - `itemId(star) = "${origin}|${link}"`；
      //   - `AddSelectedToGroup` / `RemoveSelectedFromGroup` 走逗号分隔的分组串合并与剔除；
      //   - `mutateSelected` 只作用于「当前过滤后 items 里被选中的那些」，处理完清空选中；
      //   - `ChangeGroup` 切组清空选中；`ToggleSearch(false)` 清空搜索词。
      const ctx = appContext();
      const repository = new RssStarRepository();

      // 契约层：itemId 与分组串合并/剔除。
      const base: RssStar = {
        origin: 'rss-fav://a', sort: '科技', title: '标题一', starTime: 1,
        link: 'https://a/1', group: '', type: 0, durPos: 0
      } as RssStar;
      expect(rssFavoriteItemId(base)).assertEqual('rss-fav://a|https://a/1');
      expect(rssFavoriteAddGroup('', '甲')).assertEqual('甲');
      expect(rssFavoriteAddGroup('甲', '乙')).assertEqual('甲,乙');
      // 重复加同一个组不产生重复项（上游 `.distinct()`）。
      expect(rssFavoriteAddGroup('甲,乙', '甲')).assertEqual('甲,乙');
      // 原串里的空段被丢掉（上游 `.filter(String::isNotBlank)`）。
      expect(rssFavoriteAddGroup('甲,,乙', '')).assertEqual('甲,乙');
      expect(rssFavoriteRemoveGroup('甲,乙', '甲')).assertEqual('乙');
      expect(rssFavoriteRemoveGroup('甲,乙', '丙')).assertEqual('甲,乙');
      expect(rssFavoriteRemoveGroup('甲', '甲')).assertEqual('');

      // 意图工厂：14 支的 kind 与载荷。
      expect(rssFavoritesIntentToggleSearch(true).enabled).assertTrue();
      expect(rssFavoritesIntentSearch('关键词').textValue).assertEqual('关键词');
      expect(rssFavoritesIntentChangeGroup('甲组').textValue).assertEqual('甲组');
      expect(rssFavoritesIntentToggleSelection(base).star?.link).assertEqual('https://a/1');
      expect(rssFavoritesIntentSelectAll().kind).assertEqual('SelectAll');
      expect(rssFavoritesIntentInvertSelection().kind).assertEqual('InvertSelection');
      expect(rssFavoritesIntentClearSelection().kind).assertEqual('ClearSelection');
      expect(rssFavoritesIntentDeleteSelected().kind).assertEqual('DeleteSelected');
      expect(rssFavoritesIntentAddSelectedToGroup('甲').textValue).assertEqual('甲');
      expect(rssFavoritesIntentRemoveSelectedFromGroup('甲').textValue).assertEqual('甲');
      expect(rssFavoritesIntentUpdateGroup(base, '乙').textValue).assertEqual('乙');
      expect(rssFavoritesIntentDeleteGroup('甲').textValue).assertEqual('甲');
      expect(rssFavoritesIntentDeleteAll().kind).assertEqual('DeleteAll');
      expect(rssFavoritesIntentDeleteStar(base).star?.origin).assertEqual('rss-fav://a');

      // 容器：首次 sink 立刻拿到默认状态。
      const vm = new RssFavoritesViewModel();
      let observed: RssFavoritesUiState = emptyRssFavoritesUiState();
      let sinkCalls = 0;
      const effects: RssFavoritesEffect[] = [];
      vm.bindStateSink((state: RssFavoritesUiState) => {
        observed = state;
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: RssFavoritesEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      expect(observed.items.length).assertEqual(0);

      // 清场后造三条收藏：两条在「甲组」，一条无分组。
      const origin = 'rss-fav-test://' + Date.now();
      await RssStarDao.deleteAll(ctx);
      const one: RssStar = {
        origin: origin, sort: '科技', title: '苹果', starTime: 3,
        link: 'https://a/1', group: '甲组', type: 0, durPos: 0
      } as RssStar;
      const two: RssStar = {
        origin: origin, sort: '科技', title: '香蕉', starTime: 2,
        link: 'https://a/2', group: '甲组', type: 0, durPos: 0
      } as RssStar;
      const three: RssStar = {
        origin: origin, sort: '科技', title: '樱桃', starTime: 1,
        link: 'https://a/3', group: '', type: 0, durPos: 0
      } as RssStar;
      await RssStarDao.insert(ctx, [one, two, three]);

      vm.initialize(ctx, repository);
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().items.length === 3));
      expect(vm.currentState().items.length).assertEqual(3);
      expect(vm.currentState().groups.length).assertEqual(1);
      expect(vm.currentState().groups[0]).assertEqual('甲组');

      // 搜索：`isSearch` 打开后按标题过滤；关闭时清空搜索词。
      vm.onIntent(rssFavoritesIntentToggleSearch(true));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().isSearch));
      vm.onIntent(rssFavoritesIntentSearch('苹果'));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().items.length === 1));
      expect(vm.currentState().items[0].title).assertEqual('苹果');
      vm.onIntent(rssFavoritesIntentToggleSearch(false));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().items.length === 3));
      expect(vm.currentState().searchKey).assertEqual('');

      // 切分组：只看「甲组」两条。
      vm.onIntent(rssFavoritesIntentChangeGroup('甲组'));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().items.length === 2));
      expect(vm.currentState().currentGroup).assertEqual('甲组');

      // 全选 → 选中 2 条；反选 → 0 条；再全选。
      vm.onIntent(rssFavoritesIntentSelectAll());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().selectedIds.length === 2));
      expect(vm.currentState().selectedIds.length).assertEqual(2);
      vm.onIntent(rssFavoritesIntentInvertSelection());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().selectedIds.length === 0));
      vm.onIntent(rssFavoritesIntentSelectAll());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().selectedIds.length === 2));

      // 批量加到「乙组」：两条都变成「甲组,乙组」。
      //
      // 注意：上游 `observeGroup(group)` 是 `where group = :group` 精确匹配，
      // 所以改完之后这两条不再属于「甲组」视图——与上游一致，不是缺陷。
      // 这里用「库里真的变了」当等待条件，而不是等 `selectedIds` 变空
      // （它在 intent 执行前就已经是空的，等它会立刻返回，等于没等）。
      vm.onIntent(rssFavoritesIntentAddSelectedToGroup('乙组'));
      await waitUntil(async (): Promise<boolean> => {
        const row = await RssStarDao.get(ctx, origin, 'https://a/1');
        return row?.group === '甲组,乙组' && vm.currentState().selectedIds.length === 0;
      });
      const afterAdd = await RssStarDao.get(ctx, origin, 'https://a/1');
      expect(afterAdd?.group).assertEqual('甲组,乙组');
      expect(vm.currentState().selectedIds.length).assertEqual(0);

      // 切回「全部」再批量从「乙组」移除：回到「甲组」。
      vm.onIntent(rssFavoritesIntentChangeGroup(''));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().items.length === 3));
      vm.onIntent(rssFavoritesIntentSelectAll());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().selectedIds.length === 3));
      vm.onIntent(rssFavoritesIntentRemoveSelectedFromGroup('乙组'));
      await waitUntil(async (): Promise<boolean> => {
        const row = await RssStarDao.get(ctx, origin, 'https://a/1');
        return row?.group === '甲组' && vm.currentState().selectedIds.length === 0;
      });
      const afterRemove = await RssStarDao.get(ctx, origin, 'https://a/1');
      expect(afterRemove?.group).assertEqual('甲组');

      // 单条改分组（行菜单「设置分组」）。
      const current = await RssStarDao.get(ctx, origin, 'https://a/3');
      expect(current !== undefined).assertTrue();
      if (current !== undefined) {
        vm.onIntent(rssFavoritesIntentUpdateGroup(current, '丙组'));
      }
      await waitUntil(async (): Promise<boolean> => {
        const row = await RssStarDao.get(ctx, origin, 'https://a/3');
        return row?.group === '丙组';
      });
      const moved = await RssStarDao.get(ctx, origin, 'https://a/3');
      expect(moved?.group).assertEqual('丙组');

      // 单条删除（行菜单「删除」）。
      vm.onIntent(rssFavoritesIntentDeleteStar(three));
      await waitUntil(async (): Promise<boolean> => {
        const row = await RssStarDao.get(ctx, origin, 'https://a/3');
        return row === undefined;
      });
      expect(await RssStarDao.get(ctx, origin, 'https://a/3')).assertUndefined();

      // 删当前分组「甲组」：两条都没了。
      vm.onIntent(rssFavoritesIntentDeleteGroup('甲组'));
      await waitUntil(async (): Promise<boolean> => {
        const rows = await RssStarDao.all(ctx);
        return rows.filter((row: RssStar) => row.origin === origin).length === 0;
      });
      const leftAfterGroup = await RssStarDao.all(ctx);
      expect(leftAfterGroup.filter((row: RssStar) => row.origin === origin).length).assertEqual(0);

      // 再插两条验证「删除全部」。
      await RssStarDao.insert(ctx, [one, two]);
      vm.onIntent(rssFavoritesIntentDeleteAll());
      await waitUntil(async (): Promise<boolean> => {
        const rows = await RssStarDao.all(ctx);
        return rows.length === 0;
      });
      expect((await RssStarDao.all(ctx)).length).assertEqual(0);

      // dispose 之后不再推送。
      vm.dispose();
      const callsBeforeDispose = sinkCalls;
      vm.onIntent(rssFavoritesIntentSelectAll());
      expect(sinkCalls).assertEqual(callsBeforeDispose);
      expect(effects.length).assertEqual(0);

      await RssStarDao.deleteAll(ctx);
      console.info('[ContractCompile] RSS 收藏容器护栏通过');
    });

    it('书源调试容器可构造且示例构建/意图分派/护栏对齐上游', 0, async () => {
      // 上游 `ui/book/source/debug/BookSourceDebugViewModel.kt`（151 行）：
      //   - `init` 不自动 load，由页面发 `Load(sourceUrl)`；
      //   - `load()` 书源不存在 → `status=Failed` + `ShowMessage("未获取到书源")`；
      //   - 示例 = [ruleSearch.checkKeyWord（空则「我的」）→ 搜索, "系统" → 搜索, 各发现分类 → 发现]，
      //     最后 `.distinctBy { it.target to it.value }`，首个示例值灌进 query；
      //   - `start()` 无源 → "未获取到书源"；query 空 → "调试内容不能为空"。
      const ctx = appContext();

      // 契约层：默认值与 intent 工厂。
      const blank = emptyBookSourceDebugUiState();
      expect(blank.target).assertEqual('Search');
      expect(blank.status).assertEqual('Loading');
      expect(blank.filter).assertEqual('All');
      expect(blank.selectedEntryId).assertUndefined();
      expect(bookSourceDebugIntentStart().kind).assertEqual('Start');
      expect(bookSourceDebugIntentStop().kind).assertEqual('Stop');
      expect(bookSourceDebugIntentClear().kind).assertEqual('Clear');
      expect(bookSourceDebugIntentDismissEntry().kind).assertEqual('DismissEntry');
      expect(bookSourceDebugIntentLoad('x').textValue).assertEqual('x');
      expect(bookSourceDebugIntentSetQuery('关键字').textValue).assertEqual('关键字');
      expect(bookSourceDebugIntentSelectTarget('Toc').textValue).assertEqual('Toc');
      expect(bookSourceDebugIntentSelectFilter('Errors').textValue).assertEqual('Errors');
      expect(bookSourceDebugIntentShowEntry(7).numberValue).assertEqual(7);
      expect(bookSourceDebugEffectShowMessage('提示').message).assertEqual('提示');

      // 容器：首次 sink 立刻拿到默认状态。
      const vm = new BookSourceDebugViewModel();
      let sinkCalls = 0;
      const effects: BookSourceDebugEffect[] = [];
      vm.bindStateSink((_state: BookSourceDebugUiState) => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: BookSourceDebugEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      expect(vm.currentState().status).assertEqual('Loading');
      vm.initialize(ctx);

      // 造一条书源：checkKeyWord 自定义 + 发现分类两条（其中一条重复，验证去重）。
      const sourceUrl = 'debug-src://' + Date.now();
      const source: BookSource = {
        bookSourceUrl: sourceUrl,
        bookSourceName: '调试源',
        bookSourceType: 0,
        customOrder: 0,
        enabled: true,
        enabledExplore: true,
        lastUpdateTime: 0,
        respondTime: 180000,
        weight: 0,
        eventListener: false,
        customButton: false,
        exploreUrl: '甲类::http://127.0.0.1:18092/a.xml&&乙类::http://127.0.0.1:18092/b.xml&&重复::http://127.0.0.1:18092/a.xml',
        ruleSearch: '{"checkKeyWord":"校验词"}'
      } as BookSource;
      await BookSourceDao.deleteByKey(ctx, sourceUrl);
      await BookSourceDao.insert(ctx, [source]);
      await appContainer().bookSource.load(ctx);

      // Load：状态从 Loading 落到 Idle，示例按上游三段拼装并去重。
      vm.onIntent(bookSourceDebugIntentLoad(sourceUrl));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().status === 'Idle'));
      const loaded = vm.currentState();
      expect(loaded.status).assertEqual('Idle');
      expect(loaded.sourceName).assertEqual('调试源');
      // 首个示例是自定义 checkKeyWord，同时灌进 query。
      expect(loaded.examples.length).assertEqual(4);
      expect(loaded.examples[0].title).assertEqual('校验词');
      expect(loaded.examples[0].target).assertEqual('Search');
      expect(loaded.examples[1].title).assertEqual('系统');
      expect(loaded.examples[2].title).assertEqual('甲类');
      expect(loaded.examples[2].target).assertEqual('Explore');
      expect(loaded.examples[2].value).assertEqual('http://127.0.0.1:18092/a.xml');
      expect(loaded.examples[3].title).assertEqual('乙类');
      // 「重复」那条 target+value 与「甲类」相同，被 `.distinctBy` 去掉。
      expect(loaded.query).assertEqual('校验词');

      // 无 checkKeyWord 时用「我的」兜底。
      const bareUrl = 'debug-src-bare://' + Date.now();
      const bare: BookSource = {
        bookSourceUrl: bareUrl,
        bookSourceName: '裸源',
        bookSourceType: 0,
        customOrder: 0,
        enabled: true,
        enabledExplore: true,
        lastUpdateTime: 0,
        respondTime: 180000,
        weight: 0,
        eventListener: false,
        customButton: false
      } as BookSource;
      await BookSourceDao.insert(ctx, [bare]);
      await appContainer().bookSource.load(ctx);
      vm.onIntent(bookSourceDebugIntentLoad(bareUrl));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().sourceName === '裸源'));
      expect(vm.currentState().examples[0].title).assertEqual('我的');
      expect(vm.currentState().examples[0].value).assertEqual('我的');
      expect(vm.currentState().examples.length).assertEqual(2);
      expect(vm.currentState().query).assertEqual('我的');

      // 书源不存在：Failed + ShowMessage。
      vm.onIntent(bookSourceDebugIntentLoad('debug-src-missing://x'));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().status === 'Failed'));
      expect(vm.currentState().status).assertEqual('Failed');
      expect(effects.length).assertEqual(1);
      expect(effects[0].message).assertEqual('未获取到书源');

      // 无源时 Start：仍报「未获取到书源」。
      vm.onIntent(bookSourceDebugIntentStart());
      expect(effects.length).assertEqual(2);
      expect(effects[1].message).assertEqual('未获取到书源');

      // 回到有源的页面状态，query 清空后 Start：报「调试内容不能为空」。
      vm.onIntent(bookSourceDebugIntentLoad(bareUrl));
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().sourceName === '裸源'));
      vm.onIntent(bookSourceDebugIntentSetQuery('   '));
      vm.onIntent(bookSourceDebugIntentStart());
      expect(effects.length).assertEqual(3);
      expect(effects[2].message).assertEqual('调试内容不能为空');
      // 护栏拦住后不进 Running。
      expect(vm.currentState().status).assertEqual('Idle');

      // 其余 intent 只改状态，不触发执行。
      vm.onIntent(bookSourceDebugIntentSelectTarget('Toc'));
      expect(vm.currentState().target).assertEqual('Toc');
      vm.onIntent(bookSourceDebugIntentSelectFilter('Errors'));
      expect(vm.currentState().filter).assertEqual('Errors');
      vm.onIntent(bookSourceDebugIntentUseExample({ title: '甲类', target: 'Explore', value: 'http://x/1' }));
      expect(vm.currentState().target).assertEqual('Explore');
      expect(vm.currentState().query).assertEqual('http://x/1');
      vm.onIntent(bookSourceDebugIntentShowEntry(5));
      expect(vm.currentState().selectedEntryId).assertEqual(5);
      vm.onIntent(bookSourceDebugIntentDismissEntry());
      expect(vm.currentState().selectedEntryId).assertUndefined();
      vm.onIntent(bookSourceDebugIntentClear());
      expect(vm.currentState().entries.length).assertEqual(0);
      expect(effects.length).assertEqual(3);

      // dispose 之后不再推送。
      vm.dispose();
      const before = sinkCalls;
      vm.onIntent(bookSourceDebugIntentSelectTarget('Info'));
      expect(sinkCalls).assertEqual(before);

      // 清场。
      await BookSourceDao.deleteByKey(ctx, sourceUrl);
      await BookSourceDao.deleteByKey(ctx, bareUrl);
      await appContainer().bookSource.load(ctx);
      console.info('[ContractCompile] 书源调试容器护栏通过');
    });

    it('封面配置容器可构造且设置写盘/规则护栏/相册选中对齐上游', 0, async () => {
      // 上游 `ui/config/coverConfig/CoverConfigViewModel.kt`（150 行）：
      //   - 16 个 SetXxx 走 `settingsGateway.update { it.copy(field = value) }`；
      //   - `ShowSheet(Rule)` 额外读一次规则；`RestoreDefaultRule` 只改草稿不落库；
      //   - `SaveRule`：searchUrl 或 coverRule 为空白 → 提示 `cover_rule_fields_required` 并 return；
      //     否则与默认规则相同 → 删缓存（本地 `del` 写回默认），不同 → 保存，成功后关浮层；
      //   - `SelectAlbum(null)` 落成「不选相册」。
      const ctx = appContext();

      const vm = new CoverConfigViewModel();
      let sinkCalls = 0;
      const effects: CoverConfigEffect[] = [];
      vm.bindStateSink((_state: CoverConfigUiState) => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: CoverConfigEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);

      const settingsStub = new CoverSettingsGatewayStub();
      settingsStub.saved = {
        loadOnlyOnWifi: false,
        restrictCoverRatio: true,
        showShadow: false,
        infoOrientation: '0'
      };
      const albumStub = new CoverAlbumGatewayStub();
      albumStub.albumsValue = [
        {
          id: 'a1',
          name: '相册一',
          lightImages: [{ id: 'i1', fileName: 'f1.jpg', path: '/p/f1.jpg' }],
          darkImages: []
        },
        { id: 'a2', name: '相册二', lightImages: [], darkImages: [] }
      ];
      albumStub.selectedValue = 'a1';
      const albumUseCase = new CoverAlbumUseCase(albumStub);
      const ruleRepository = new CoverRuleRepository();

      vm.initialize(ctx, settingsStub, albumUseCase, ruleRepository);

      // 首次初始化：设置与相册都拉到。
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().albumSelection.albums.length === 2);
      });
      expect(vm.currentState().settings.restrictCoverRatio).assertTrue();
      expect(vm.currentState().albumSelection.selectedAlbumId).assertEqual('a1');
      expect(vm.currentState().albumSelection.albums[0].lightImages.length).assertEqual(1);

      // 16 个 SetXxx 之一：走网关整份写回，且能读回。
      vm.onIntent(coverConfigIntentSetLoadOnlyOnWifi(true));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(settingsStub.saved.loadOnlyOnWifi === true);
      });
      expect(settingsStub.saved.loadOnlyOnWifi).assertTrue();
      expect(settingsStub.writes).assertEqual(1);

      // `restrictCoverRatio` 必须真往返（此前网关漏映射，改了不落盘）。
      vm.onIntent(coverConfigIntentSetRestrictCoverRatio(false));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(settingsStub.saved.restrictCoverRatio === false);
      });
      expect(settingsStub.saved.restrictCoverRatio).assertFalse();
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().settings.restrictCoverRatio === false);
      });
      expect(vm.currentState().settings.restrictCoverRatio).assertFalse();

      vm.onIntent(coverConfigIntentSetInfoOrientation('1'));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(settingsStub.saved.infoOrientation === '1');
      });
      expect(settingsStub.saved.infoOrientation).assertEqual('1');

      vm.onIntent(coverConfigIntentSetShowShadow(true));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(settingsStub.saved.showShadow === true);
      });
      expect(settingsStub.saved.showShadow).assertTrue();

      // 打开规则浮层：会读一次规则（未改过 → 默认值）。
      vm.onIntent(coverConfigIntentShowSheet(coverConfigSheetRule()));
      expect(vm.currentState().activeSheet?.kind).assertEqual('Rule');
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().rule.searchUrl === DEFAULT_COVER_RULE.searchUrl);
      });
      expect(vm.currentState().rule.enabled).assertEqual(DEFAULT_COVER_RULE.enable);

      // 恢复默认：只改草稿并提示，不落库。
      const writesBeforeRestore = settingsStub.writes;
      vm.onIntent(coverConfigIntentRestoreDefaultRule());
      expect(effects.length).assertEqual(1);
      expect(effects[0].stringResKey).assertEqual('restore_default');
      expect(settingsStub.writes).assertEqual(writesBeforeRestore);

      // 空值护栏：searchUrl 为空白 → 提示并保持浮层打开。
      vm.onIntent(coverConfigIntentSetRuleSearchUrl('   '));
      vm.onIntent(coverConfigIntentSetRuleExpression('//div'));
      vm.onIntent(coverConfigIntentSaveRule());
      expect(effects.length).assertEqual(2);
      expect(effects[1].stringResKey).assertEqual('cover_rule_fields_required');
      expect(vm.currentState().activeSheet?.kind).assertEqual('Rule');

      // 改成非默认规则 → 保存成功并关浮层。
      vm.onIntent(coverConfigIntentSetRuleEnabled(false));
      vm.onIntent(coverConfigIntentSetRuleSearchUrl('https://x/search?q='));
      vm.onIntent(coverConfigIntentSetRuleExpression('//li/a'));
      vm.onIntent(coverConfigIntentSaveRule());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().activeSheet === undefined));
      expect(vm.currentState().activeSheet).assertUndefined();
      const savedRule: CoverRule = await ruleRepository.load(ctx);
      expect(savedRule.enable).assertFalse();
      expect(savedRule.searchUrl).assertEqual('https://x/search?q=');
      expect(savedRule.coverRule).assertEqual('//li/a');

      // 与默认规则相同 → 走 del（写回默认），不是存一份和默认一样的。
      vm.onIntent(coverConfigIntentShowSheet(coverConfigSheetRule()));
      vm.onIntent(coverConfigIntentSetRuleEnabled(DEFAULT_COVER_RULE.enable));
      vm.onIntent(coverConfigIntentSetRuleSearchUrl(DEFAULT_COVER_RULE.searchUrl));
      vm.onIntent(coverConfigIntentSetRuleExpression(DEFAULT_COVER_RULE.coverRule));
      vm.onIntent(coverConfigIntentSaveRule());
      await waitUntil((): Promise<boolean> => Promise.resolve(vm.currentState().activeSheet === undefined));
      const resetRule: CoverRule = await ruleRepository.load(ctx);
      expect(resetRule.searchUrl).assertEqual(DEFAULT_COVER_RULE.searchUrl);
      expect(resetRule.coverRule).assertEqual(DEFAULT_COVER_RULE.coverRule);

      // 相册：选 a2 → 网关收到 a2；选空串 → 网关收到 undefined。
      vm.onIntent(coverConfigIntentSelectAlbum('a2'));
      await waitUntil((): Promise<boolean> => Promise.resolve(albumStub.selectedValue === 'a2'));
      expect(albumStub.selectedValue).assertEqual('a2');
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().albumSelection.selectedAlbumId === 'a2');
      });
      expect(vm.currentState().albumSelection.selectedAlbumId).assertEqual('a2');

      vm.onIntent(coverConfigIntentSelectAlbum(undefined));
      await waitUntil((): Promise<boolean> => Promise.resolve(albumStub.selectedValue === undefined));
      expect(albumStub.selectedValue).assertUndefined();

      // 颜色浮层：kind 与 field 都要透传。
      vm.onIntent(coverConfigIntentShowSheet(coverConfigSheetColor(CoverColorField.ShadowDark)));
      expect(vm.currentState().activeSheet?.kind).assertEqual('Color');
      expect(vm.currentState().activeSheet?.field).assertEqual(CoverColorField.ShadowDark);
      vm.onIntent(coverConfigIntentDismissSheet());
      expect(vm.currentState().activeSheet).assertUndefined();

      // 相册浮层同理。
      vm.onIntent(coverConfigIntentShowSheet(coverConfigSheetAlbum()));
      expect(vm.currentState().activeSheet?.kind).assertEqual('Album');

      // dispose 之后不再推送。
      vm.dispose();
      const before = sinkCalls;
      vm.onIntent(coverConfigIntentDismissSheet());
      expect(sinkCalls).assertEqual(before);

      // 清场：规则写回默认，避免污染后续用例。
      await ruleRepository.del(ctx);
      console.info('[ContractCompile] 封面配置容器护栏通过');
    });

    it('变声器容器可构造且增删改/导入导出/摘要对齐上游', 0, async () => {
      // 上游 `ui/book/readaloud/cast/VoiceEffectViewModel.kt`（153 行）：
      //   - `init { refresh() }`；
      //   - `ShowCreate` 给一条**未落库**的空预设（`isNew = true`）；
      //   - `Save`：名字空白 → 提示 `voice_effect_name_empty` 并**保持弹层**；
      //     非空 → **先关弹层**、再异步落库、最后提示 `voice_effect_saved`；
      //   - `RestoreBuiltins` / `ImportFrom` 成功后各自提示；
      //   - `ExportTo` 包在 `runCatching` 里，成功失败都不提示；
      //   - `refresh()` 逐行算 `sessionLayerDropped`，摘要里追加 `_session_dropped_suffix`。
      const ctx = appContext();

      const vm = new VoiceEffectViewModel();
      let sinkCalls = 0;
      const effects: VoiceEffectEffect[] = [];
      vm.bindStateSink((_state: VoiceEffectUiState) => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: VoiceEffectEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);

      const rowOf = (name: string): VoiceEffectRow | undefined => {
        const rows: VoiceEffectRow[] = vm.currentState().rows;
        for (let index = 0; index < rows.length; index++) {
          if (rows[index].preset.name === name) {
            return rows[index];
          }
        }
        return undefined;
      };

      vm.initialize(ctx);

      // 首次初始化：表为空时补内置预设（魔王 / 哥布林 / 机器人 / 心声混响）。
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().rows.length >= 4);
      });
      const devil = rowOf('魔王');
      expect(devil !== undefined).assertTrue();
      if (devil !== undefined) {
        // 摘要顺序：音高 → 语速 → 混响 → 金属感，两位小数。
        expect(devil.summary.indexOf('音高 ×0.62') >= 0).assertTrue();
        expect(devil.summary.indexOf('语速 ×0.92') >= 0).assertTrue();
        expect(devil.summary.indexOf('大厅') >= 0).assertTrue();
        // 平台没有音效会话接口，混响层挂不上 → 摘要追加后缀、行标记 dropped。
        expect(devil.sessionLayerDropped).assertTrue();
        expect(devil.summary.indexOf('当前引擎下这一层不生效') >= 0).assertTrue();
      }
      const goblin = rowOf('哥布林');
      expect(goblin !== undefined).assertTrue();
      if (goblin !== undefined) {
        // 只有音高/语速的预设不受会话层影响。
        expect(goblin.sessionLayerDropped).assertFalse();
      }

      // 新建：给一条未落库的空预设，名字为空。
      vm.onIntent(voiceEffectIntentShowCreate());
      expect(vm.currentState().isNew).assertTrue();
      const created = vm.currentState().editTarget;
      expect(created !== undefined).assertTrue();
      if (created !== undefined) {
        expect(created.name).assertEqual('');
      }

      // 空名护栏：提示且弹层保持打开。
      const draftEmpty = copyVoiceEffectPreset(vm.currentState().editTarget as VoiceEffectPreset);
      draftEmpty.name = '   ';
      vm.onIntent(voiceEffectIntentSave(draftEmpty));
      expect(effects.length).assertEqual(1);
      expect(effects[0].kind).assertEqual('ShowToast');
      expect(effects[0].message).assertEqual('请填写变声器名称');
      expect(vm.currentState().editTarget !== undefined).assertTrue();

      // 正常保存：**先关弹层**（同步），再异步落库并提示。
      const draft = copyVoiceEffectPreset(vm.currentState().editTarget as VoiceEffectPreset);
      draft.name = '  测试变声器  ';
      draft.pitch = 1.5;
      draft.speed = 0.8;
      draft.metal = true;
      vm.onIntent(voiceEffectIntentSave(draft));
      expect(vm.currentState().editTarget).assertUndefined();
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(rowOf('测试变声器') !== undefined);
      });
      const savedRow = rowOf('测试变声器');
      expect(savedRow !== undefined).assertTrue();
      if (savedRow !== undefined) {
        // 名字两端空白被裁掉，参数按草稿落库。
        expect(savedRow.preset.name).assertEqual('测试变声器');
        expect(savedRow.preset.pitch).assertEqual(1.5);
        expect(savedRow.preset.speed).assertEqual(0.8);
        expect(savedRow.preset.metal).assertTrue();
        expect(savedRow.preset.builtin).assertFalse();
        expect(savedRow.sessionLayerDropped).assertTrue();
      }
      // 落库与提示在同一个串行任务里，提示排在 refresh 之后，得再等一拍。
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length >= 2));
      expect(effects.length).assertEqual(2);
      expect(effects[1].message).assertEqual('已保存');

      // 编辑：`isNew` 转 false，草稿是副本（改草稿不影响库里那份）。
      const toEdit = rowOf('测试变声器');
      expect(toEdit !== undefined).assertTrue();
      if (toEdit !== undefined) {
        vm.onIntent(voiceEffectIntentShowEdit(toEdit.preset));
        expect(vm.currentState().isNew).assertFalse();
        const editing = vm.currentState().editTarget;
        expect(editing !== undefined).assertTrue();
        if (editing !== undefined) {
          expect(editing.name).assertEqual('测试变声器');
          editing.pitch = 9.9;
        }
        expect(rowOf('测试变声器')?.preset.pitch).assertEqual(1.5);
      }
      vm.onIntent(voiceEffectIntentDismissEdit());
      expect(vm.currentState().editTarget).assertUndefined();

      // 启停：真落库。
      vm.onIntent(voiceEffectIntentToggle('测试变声器', false));
      await waitUntil((): Promise<boolean> => {
        const row = rowOf('测试变声器');
        return Promise.resolve(row !== undefined && row.preset.enabled === false);
      });
      expect(rowOf('测试变声器')?.preset.enabled).assertFalse();

      // 删除确认弹层：`deleteTarget` 非空即显示，可撤销。
      const toDelete = rowOf('测试变声器');
      if (toDelete !== undefined) {
        vm.onIntent(voiceEffectIntentShowDelete(toDelete.preset));
      }
      expect(vm.currentState().deleteTarget !== undefined).assertTrue();
      vm.onIntent(voiceEffectIntentDismissDelete());
      expect(vm.currentState().deleteTarget).assertUndefined();

      // 删除内置预设 → 恢复内置预设后回来。
      const robotRow = rowOf('机器人');
      if (robotRow !== undefined) {
        vm.onIntent(voiceEffectIntentShowDelete(robotRow.preset));
        vm.onIntent(voiceEffectIntentDelete('机器人'));
      }
      await waitUntil((): Promise<boolean> => Promise.resolve(rowOf('机器人') === undefined));
      expect(rowOf('机器人')).assertUndefined();
      vm.onIntent(voiceEffectIntentRestoreBuiltins());
      await waitUntil((): Promise<boolean> => Promise.resolve(rowOf('机器人') !== undefined));
      expect(rowOf('机器人') !== undefined).assertTrue();
      // 提示排在 refresh 之后，同样要等它冒出来再断言。
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(effects.length > 0 &&
          effects[effects.length - 1].message === '已恢复内置预设');
      });
      const restoreToast = effects[effects.length - 1];
      expect(restoreToast.message).assertEqual('已恢复内置预设');

      // 导入导出面板：开/关。
      vm.onIntent(voiceEffectIntentShowIoSheet());
      expect(vm.currentState().showIoSheet).assertTrue();
      vm.onIntent(voiceEffectIntentDismissIoSheet());
      expect(vm.currentState().showIoSheet).assertFalse();

      // 两个「请页面去弹选择器」的 effect。
      const beforeImporter = effects.length;
      vm.onIntent(voiceEffectIntentOpenImporter());
      expect(effects.length).assertEqual(beforeImporter + 1);
      expect(effects[beforeImporter].kind).assertEqual('OpenImporter');
      vm.onIntent(voiceEffectIntentRequestExporter());
      expect(effects.length).assertEqual(beforeImporter + 2);
      expect(effects[beforeImporter + 1].kind).assertEqual('SaveExporter');
      expect(effects[beforeImporter + 1].fileName.indexOf('voice_effect_') === 0).assertTrue();
      expect(effects[beforeImporter + 1].fileName.endsWith('.json')).assertTrue();

      // 导入坏文件：不新增、提示导入失败。
      const rowsBeforeBadImport = vm.currentState().rows.length;
      vm.onIntent(voiceEffectIntentImportFrom('这不是 JSON'));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(effects[effects.length - 1].message === '导入失败：文件不是变声器预设 JSON');
      });
      expect(effects[effects.length - 1].message).assertEqual('导入失败：文件不是变声器预设 JSON');
      expect(vm.currentState().rows.length).assertEqual(rowsBeforeBadImport);

      // 导入合法文件：按名字落库并提示。
      const importJson = '[{"name":"导入预设","pitch":1.2,"speed":1.1,' +
        '"reverbPreset":0,"metal":false,"enabled":true,"order":0,"builtin":false,' +
        '"createdAt":0,"updatedAt":0}]';
      vm.onIntent(voiceEffectIntentImportFrom(importJson));
      await waitUntil((): Promise<boolean> => Promise.resolve(rowOf('导入预设') !== undefined));
      expect(rowOf('导入预设') !== undefined).assertTrue();
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(effects[effects.length - 1].message === '变声器已导入');
      });
      expect(effects[effects.length - 1].message).assertEqual('变声器已导入');

      // 导出：真的写出非空 JSON（上游失败不提示，所以这里只能靠文件本身取证）。
      const exportPath = `${ctx.filesDir}/voice-effect-export-test.json`;
      try {
        fileIo.unlinkSync(exportPath);
      } catch (_) {
        // 不存在就算了
      }
      const exportEffectsBefore = effects.length;
      vm.onIntent(voiceEffectIntentExportTo(exportPath));
      await waitUntil((): Promise<boolean> => {
        try {
          return Promise.resolve(fileIo.statSync(exportPath).size > 10);
        } catch (_) {
          return Promise.resolve(false);
        }
      });
      expect(fileIo.statSync(exportPath).size > 10).assertTrue();
      // 导出成功也不 toast（对齐上游 `runCatching` 静默）。
      expect(effects.length).assertEqual(exportEffectsBefore);
      fileIo.unlinkSync(exportPath);

      // 清场：删掉本用例造的两条，避免污染后续。
      await VoiceEffectStore.delete(ctx, '测试变声器');
      await VoiceEffectStore.delete(ctx, '导入预设');

      // dispose 之后不再推送、不再落库。
      vm.dispose();
      const beforeDispose = sinkCalls;
      vm.onIntent(voiceEffectIntentShowIoSheet());
      expect(sinkCalls).assertEqual(beforeDispose);

      console.info('[ContractCompile] 变声器容器护栏通过');
    });

    it('书源登录容器可构造且表单/网页两模式与提交护栏对齐上游', 0, async () => {
      // 上游 `ui/login/SourceLoginViewModel.kt`（363 行）：
      //   - `initialize` 幂等，失败发 `ShowMessage` + `Finish`；
      //   - `loginUi` 为空 → Web 模式（`webUrl` 是 `getAbsoluteURL(key, loginUrl)`）；
      //     非空 → Form 模式（`activeSheet = Form`），`select`/`toggle` 空值填默认并置 `hasChanges`；
      //   - Form 模式 `Confirm`：没有登录脚本就直接算成功（`ShowMessage('成功')` + `Finish`），
      //     有脚本则求值，失败**不发** `Finish`；
      //   - Web 模式 `Confirm` 只置 `checkingCookie = true`，真正的 `Finish` 在 `WebPageFinished`；
      //   - `Back` → `finish(saveDraft = true)` → `Finish`。
      const ctx = appContext();

      // ---- 1. Form 模式 ----
      const formUrl = 'login-src-form://' + Date.now();
      const formSource: BookSource = {
        bookSourceUrl: formUrl,
        bookSourceName: '表单源',
        bookSourceType: 0,
        customOrder: 0,
        enabled: true,
        enabledExplore: true,
        lastUpdateTime: 0,
        respondTime: 180000,
        weight: 0,
        eventListener: false,
        customButton: false,
        // 上游 `BaseSource.getLoginJs()`（:70-76）是从 **loginUrl** 剥壳的：
        // `null -> null`、`@js:` -> substring(4)、`<js>` -> 去标签、else 原样。
        // 所以「没有登录脚本」= loginUrl 为空；这里不设 loginUrl，走的正是
        // `confirm()` 里 `val loginJs = getLoginJs() ?: return@launch` 那条「直接算成功」。
        // `viewName` 用上游支持的引号字面量（长度 3..19 且首尾单引号 → 直接剥引号，不求值）；
        // 两字裸中文会走 `evaluate()` 跑引擎脚本，测试里没必要为标题付这个代价。
        loginUi: '[{"name":"账号","type":"text","viewName":"\'账号\'"},' +
          '{"name":"密码","type":"password","viewName":"\'密码\'"},' +
          '{"name":"线路","type":"select","viewName":"\'线路\'","chars":["一","二"],"default":"二"}]'
      } as BookSource;
      await BookSourceDao.deleteByKey(ctx, formUrl);
      await BookSourceDao.insert(ctx, [formSource]);
      await appContainer().bookSource.load(ctx);

      const vm = new SourceLoginViewModel();
      vm.setContext(ctx);
      let sinkCalls = 0;
      const effects: SourceLoginEffect[] = [];
      vm.bindStateSink((_state: SourceLoginUiState) => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: SourceLoginEffect) => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      // 上游 `SourceLoginUiState()` 默认 `loading = true`。
      expect(vm.currentState().loading).assertTrue();

      vm.onIntent(sourceLoginIntentInitialize(SourceLoginType.BookSource, formUrl, undefined));
      // 上游 `initialize` 先 `copy(loading = false, …)` 再 `buildForm()`，所以「loading 落下」
      // 与「rows 到位」不是同一时刻；这里等到两件事都成立再断言（与上游 UI 的重组节奏一致）。
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(vm.currentState().loading === false && vm.currentState().rows.length === 3);
      });

      const formState = vm.currentState();
      expect(formState.loading).assertFalse();
      // 上游 `getString(R.string.login_source, tag)` = 「登录 %s」。
      expect(formState.title).assertEqual('登录 表单源');
      expect(formState.mode).assertEqual(SourceLoginMode.Form);
      expect(formState.rows.length).assertEqual(3);
      // 浮层进表单：上游 `activeSheet = SourceLoginSheet.Form`。
      expect(formState.activeSheet !== undefined).assertTrue();
      if (formState.activeSheet !== undefined) {
        expect(formState.activeSheet.kind).assertEqual('Form');
      }
      // `select` 空值自动填默认值（上游 `default ?: options.firstOrNull()`）。
      expect(formState.values.get('线路')).assertEqual('二');
      // 行类型与标题按上游 `RowUi.toUi` 四分支。
      expect(formState.rows[0].kind).assertEqual('Text');
      expect(formState.rows[1].password).assertTrue();
      expect(formState.rows[2].kind).assertEqual('Select');
      expect(formState.rows[2].options.length).assertEqual(2);

      // 改值：进 `values` 与内部 loginInfo。
      vm.onIntent(sourceLoginIntentValueChanged('账号', 'tester'));
      expect(vm.currentState().values.get('账号')).assertEqual('tester');

      // 提交：本源没有登录脚本 → 直接成功 + Finish。
      const beforeConfirm = effects.length;
      vm.onIntent(sourceLoginIntentConfirm());
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(effects.length >= beforeConfirm + 2);
      });
      expect(effects[beforeConfirm].kind).assertEqual('ShowMessage');
      expect(effects[beforeConfirm].message).assertEqual('成功');
      expect(effects[beforeConfirm + 1].kind).assertEqual('Finish');
      // 三载体落库：账号确实写进了 preferences（`CacheManager.putLoginInfo` 走 AES）。
      // 键序是 Map 的插入序：`buildForm()` 先给 `select` 填默认值（线路=二），再是用户改的账号；
      // 上游 `GSON.toJson(loginInfo)` 走 LinkedHashMap，顺序相同。
      expect(await CacheManager.getLoginInfo(ctx, formUrl)).assertEqual('{"线路":"二","账号":"tester"}');

      // `Back` → `finish(saveDraft = true)` → Finish；已提交过就不再拿草稿覆盖。
      const beforeBack = effects.length;
      vm.onIntent(sourceLoginIntentBack());
      await waitUntil((): Promise<boolean> => Promise.resolve(effects.length > beforeBack));
      expect(effects[effects.length - 1].kind).assertEqual('Finish');
      expect(await CacheManager.getLoginInfo(ctx, formUrl)).assertEqual('{"线路":"二","账号":"tester"}');

      vm.dispose();

      // ---- 2. Web 模式 ----
      const webUrl = 'login-src-web://' + Date.now();
      const webSource: BookSource = {
        bookSourceUrl: webUrl,
        bookSourceName: '网页源',
        bookSourceType: 0,
        customOrder: 0,
        enabled: true,
        enabledExplore: true,
        lastUpdateTime: 0,
        respondTime: 180000,
        weight: 0,
        eventListener: false,
        customButton: false,
        loginUrl: 'http://127.0.0.1:18092/login.html'
      } as BookSource;
      await BookSourceDao.deleteByKey(ctx, webUrl);
      await BookSourceDao.insert(ctx, [webSource]);
      await appContainer().bookSource.load(ctx);

      const webVm = new SourceLoginViewModel();
      webVm.setContext(ctx);
      const webEffects: SourceLoginEffect[] = [];
      webVm.bindStateSink((_state: SourceLoginUiState) => {
        // 只收集状态，断言在下面按需读 currentState。
      });
      webVm.bindEffectSink((effect: SourceLoginEffect) => {
        webEffects.push(effect);
      });
      webVm.onIntent(sourceLoginIntentInitialize(SourceLoginType.BookSource, webUrl, undefined));
      await waitUntil((): Promise<boolean> => Promise.resolve(webVm.currentState().loading === false));

      const webState = webVm.currentState();
      expect(webState.mode).assertEqual(SourceLoginMode.Web);
      expect(webState.rows.length).assertEqual(0);
      // `loginUi` 为空时上游把 `activeSheet` 置空（只有网页，没有表单浮层）。
      expect(webState.activeSheet === undefined).assertTrue();
      expect(webState.webUrl).assertEqual('http://127.0.0.1:18092/login.html');
      expect(webState.title).assertEqual('登录 网页源');
      // UA 由容器补：上游 `getHeaderMap(userAgent, true)` 里「无 UA 才补」。
      expect((webState.headers.get('User-Agent') ?? '').length > 0).assertTrue();

      // 网页模式 `Confirm` 只置 `checkingCookie`，不发 Finish（判定在页面加载完成时）。
      webVm.onIntent(sourceLoginIntentConfirm());
      expect(webVm.currentState().checkingCookie).assertTrue();
      expect(webEffects.length).assertEqual(0);

      // 进度回调落到 state。
      webVm.onIntent(sourceLoginIntentWebProgressChanged(42));
      expect(webVm.currentState().webProgress).assertEqual(42);

      // 页面加载完成 → 因为 checkingCookie 为真，发 Finish。
      webVm.onIntent(sourceLoginIntentWebPageStarted('http://127.0.0.1:18092/login.html'));
      webVm.onIntent(sourceLoginIntentWebPageFinished('http://127.0.0.1:18092/login.html'));
      await waitUntil((): Promise<boolean> => {
        return Promise.resolve(webEffects.length >= 1);
      });
      expect(webEffects[0].kind).assertEqual('Finish');

      // 日志浮层与关闭浮层。
      webVm.onIntent(sourceLoginIntentShowLog());
      const logSheet = webVm.currentState().activeSheet;
      expect(logSheet !== undefined).assertTrue();
      if (logSheet !== undefined) {
        expect(logSheet.kind).assertEqual('Log');
      }
      webVm.onIntent(sourceLoginIntentDismissSheet());
      // 网页模式关浮层后上游置 `null`（表单模式才会回到 Form）。
      expect(webVm.currentState().activeSheet === undefined).assertTrue();

      // 登录头：`CopyLoginHeader` 把内容作为一次性 effect 抛给页面。
      webVm.onIntent(sourceLoginIntentCopyLoginHeader('Cookie: a=1'));
      expect(webEffects[webEffects.length - 1].kind).assertEqual('CopyText');
      expect(webEffects[webEffects.length - 1].text).assertEqual('Cookie: a=1');

      webVm.dispose();

      // ---- 3. 源不存在 ----
      const missingVm = new SourceLoginViewModel();
      missingVm.setContext(ctx);
      const missingEffects: SourceLoginEffect[] = [];
      missingVm.bindStateSink((_state: SourceLoginUiState) => {
      });
      missingVm.bindEffectSink((effect: SourceLoginEffect) => {
        missingEffects.push(effect);
      });
      missingVm.onIntent(sourceLoginIntentInitialize(SourceLoginType.BookSource,
        'login-src-missing://nope', undefined));
      await waitUntil((): Promise<boolean> => Promise.resolve(missingEffects.length >= 2));
      expect(missingEffects[0].kind).assertEqual('ShowMessage');
      expect(missingEffects[0].message).assertEqual('登录源不存在');
      expect(missingEffects[1].kind).assertEqual('Finish');
      expect(missingVm.currentState().loading).assertFalse();
      missingVm.dispose();

      // 清场。
      await BookSourceDao.deleteByKey(ctx, formUrl);
      await BookSourceDao.deleteByKey(ctx, webUrl);
      await CacheManager.removeLoginInfo(ctx, formUrl);
      await CacheManager.removeLoginInfo(ctx, webUrl);
      await appContainer().bookSource.load(ctx);

      console.info('[ContractCompile] 书源登录容器护栏通过');
    });

    it('朗读缓存容器可构造且索引读写/删文件/清空对齐上游', 0, async () => {
      const ctx: Context = appContext();
      // 索引层：写两条 → 读回 → 删一条 → 清空。键是「去目录去扩展名的文件名」，
      // 与缓存管理页查表口径一致（上游 TtsCacheViewModel.kt:128-146）。
      const probeA: string = `legado_tts_probe_a_${Date.now()}`;
      const probeB: string = `legado_preload_probe_b_${Date.now()}`;
      TtsCacheTextIndex.put(ctx, probeA, '第一段合成的原文');
      TtsCacheTextIndex.put(ctx, probeB, '第二段合成的原文');
      const loaded: Map<string, string> = TtsCacheTextIndex.load(ctx);
      expect(loaded.get(probeA)).assertEqual('第一段合成的原文');
      expect(loaded.get(probeB)).assertEqual('第二段合成的原文');
      // 转义：换行必须能往返（上游 `buildIndexJson` 把 `\n` 写成 `\\n`，
      // `loadTextIndex` 再换回来，正则 `[^"]*` 能完整匹配不含引号的值）。
      const probeC: string = `legado_tts_probe_c_${Date.now()}`;
      TtsCacheTextIndex.put(ctx, probeC, '第一行\n第二行');
      const reloaded: Map<string, string> = TtsCacheTextIndex.load(ctx);
      expect(reloaded.get(probeC)).assertEqual('第一行\n第二行');
      // 裸引号无法往返：上游 `loadTextIndex` 的正则是 `"([^"]+)":"([^"]*)"`，
      // 值里的 `\"` 会在引号处被截断。这里如实断言当前行为，不擅自改上游语义。
      const probeD: string = `legado_tts_probe_d_${Date.now()}`;
      TtsCacheTextIndex.put(ctx, probeD, '带"引号"');
      const quoted: Map<string, string> = TtsCacheTextIndex.load(ctx);
      expect(quoted.get(probeD) !== '带"引号"').assertTrue();
      TtsCacheTextIndex.remove(ctx, probeA);
      expect(TtsCacheTextIndex.load(ctx).has(probeA)).assertFalse();
      expect(TtsCacheTextIndex.load(ctx).has(probeB)).assertTrue();
      TtsCacheTextIndex.remove(ctx, probeB);
      TtsCacheTextIndex.remove(ctx, probeC);
      TtsCacheTextIndex.remove(ctx, probeD);

      // 容器：格式化函数与上游三档口径。
      expect(TtsCacheViewModel.formatSize(512)).assertEqual('512 B');
      expect(TtsCacheViewModel.formatSize(2048)).assertEqual('2 KB');
      expect(TtsCacheViewModel.formatSize(3 * 1024 * 1024)).assertEqual('3.0 MB');
      expect(TtsCacheViewModel.formatDetailDate(0).length).assertEqual(19);
      expect(TtsCacheViewModel.formatShortDate(0).length).assertEqual(11);

      // 造两个真实缓存文件，验证「文件行显示索引文字」这条端到端链路：
      // 上游 `loadCache` 先用「去扩展名的文件名」查索引，再拼成 `TtsCacheFileUi`。
      const stamp: number = Date.now();
      const cacheDir: string = ctx.cacheDir;
      const nameA: string = `legado_tts_seed_${stamp}`;
      const nameB: string = `legado_preload_seed_${stamp}`;
      const handleA: fileIo.File = fileIo.openSync(`${cacheDir}/${nameA}.audio`,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(handleA.fd, '0123456789');
      fileIo.closeSync(handleA);
      const handleB: fileIo.File = fileIo.openSync(`${cacheDir}/${nameB}.audio`,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(handleB.fd, '0123456789012345678901234567890123456789');
      fileIo.closeSync(handleB);
      TtsCacheTextIndex.put(ctx, nameA, '第一段合成文字');
      TtsCacheTextIndex.put(ctx, nameB, '第二段合成文字');

      // 容器：初始化 → 拉缓存清单与日志 → 切页签 → 弹清空框 → 取消 → 关详情。
      const vm: TtsCacheViewModel = new TtsCacheViewModel();
      let sinkCalls: number = 0;
      const effects: TtsCacheEffect[] = [];
      vm.bindStateSink((state: TtsCacheUiState): void => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: TtsCacheEffect): void => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      expect(vm.currentState().loading).assertTrue();
      vm.initialize(ctx);
      const loadedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().loading === false;
      });
      expect(loadedOk).assertTrue();
      // 总量等于各行字节和（上游 `files.sumOf { it.sizeBytes }`）。
      const stateAfterLoad: TtsCacheUiState = vm.currentState();
      let sum: number = 0;
      for (let i = 0; i < stateAfterLoad.files.length; i++) {
        sum += stateAfterLoad.files[i].sizeBytes;
      }
      expect(stateAfterLoad.totalSizeBytes).assertEqual(sum);
      // 每行的 text 必须来自索引（缺失时为空串，页面渲染成「未知文本」）。
      let rowA: TtsCacheFileUi | undefined = undefined;
      let rowB: TtsCacheFileUi | undefined = undefined;
      for (let i = 0; i < stateAfterLoad.files.length; i++) {
        const row: TtsCacheFileUi = stateAfterLoad.files[i];
        if (row.name === nameA) {
          rowA = row;
        } else if (row.name === nameB) {
          rowB = row;
        }
      }
      expect(rowA !== undefined).assertTrue();
      expect(rowB !== undefined).assertTrue();
      // name 是去掉扩展名的口径（上游 `file.nameWithoutExtension`）。
      expect((rowA as TtsCacheFileUi).text).assertEqual('第一段合成文字');
      expect((rowB as TtsCacheFileUi).text).assertEqual('第二段合成文字');
      expect((rowA as TtsCacheFileUi).sizeBytes).assertEqual(10);
      expect((rowB as TtsCacheFileUi).sizeBytes).assertEqual(40);
      // 倒序：两个文件在同一毫秒内写出时 mtime 相同，排序不稳定（上游
      // `sortedByDescending { it.lastModified }` 对相同值也不保证相对顺序），
      // 所以只在 mtime 严格更大时才断言先后。
      expect((rowB as TtsCacheFileUi).lastModified >= (rowA as TtsCacheFileUi).lastModified).assertTrue();
      if ((rowB as TtsCacheFileUi).lastModified > (rowA as TtsCacheFileUi).lastModified) {
        const indexA: number = stateAfterLoad.files.findIndex((row: TtsCacheFileUi): boolean => row.name === nameA);
        const indexB: number = stateAfterLoad.files.findIndex((row: TtsCacheFileUi): boolean => row.name === nameB);
        expect(indexB < indexA).assertTrue();
      }

      vm.onIntent(ttsCacheIntentSelectTab(TtsCacheTab.LOGS));
      expect(vm.currentState().selectedTab).assertEqual(TtsCacheTab.LOGS);
      vm.onIntent(ttsCacheIntentSelectTab(TtsCacheTab.FILES));
      expect(vm.currentState().selectedTab).assertEqual(TtsCacheTab.FILES);

      vm.onIntent(ttsCacheIntentShowClearAllDialog());
      expect(vm.currentState().activeDialog !== undefined).assertTrue();
      expect((vm.currentState().activeDialog as TtsCacheDialog).kind).assertEqual('ClearAll');
      vm.onIntent(ttsCacheIntentDismissDialog());
      expect(vm.currentState().activeDialog === undefined).assertTrue();

      // 详情：文件详情的四段文案顺序必须与上游一致（TtsCacheViewModel.kt:73-84）。
      vm.onIntent(ttsCacheIntentShowFileDetail('probe', '分片原文', 2048, 0));
      const detail: TtsCacheUiState = vm.currentState();
      expect(detail.showDetail).assertTrue();
      expect(detail.detailTitle).assertEqual('probe');
      expect(detail.detailContent.indexOf('分片文字:\n分片原文')).assertEqual(0);
      expect(detail.detailContent.indexOf('文件大小: 2 KB') > 0).assertTrue();
      expect(detail.detailContent.indexOf('文件名: probe.mp3') > 0).assertTrue();
      vm.onIntent(ttsCacheIntentDismissDetail());
      expect(vm.currentState().showDetail).assertFalse();

      // 日志详情：标题是 yyyy-MM-dd HH:mm:ss，正文是 fullContent。
      vm.onIntent(ttsCacheIntentShowLogDetail(0, '日志全文'));
      expect(vm.currentState().detailContent).assertEqual('日志全文');
      expect(vm.currentState().detailTitle.length).assertEqual(19);
      vm.onIntent(ttsCacheIntentDismissDetail());

      // 重载两路（上游 LoadCache / LoadLogs 两个独立 intent）。
      vm.onIntent(ttsCacheIntentLoadCache());
      vm.onIntent(ttsCacheIntentLoadLogs());
      const reloadOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return sinkCalls >= 8;
      });
      expect(reloadOk).assertTrue();

      // 删一个不存在的文件：不该 toast（上游 `if (file.exists() && file.delete())` 才继续）。
      const beforeDelete: number = effects.length;
      vm.onIntent(ttsCacheIntentDeleteFile('legado_tts_not_exists_probe.audio'));
      await waitUntil(async (): Promise<boolean> => {
        return sinkCalls >= 8;
      });
      expect(effects.length).assertEqual(beforeDelete);

      // 删真实文件：必须 toast「已删除」、清单少一条、索引条目同步清掉。
      const filesBeforeDelete: number = vm.currentState().files.length;
      vm.onIntent(ttsCacheIntentDeleteFile(`${nameA}.audio`));
      const deletedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().files.length === filesBeforeDelete - 1;
      });
      expect(deletedOk).assertTrue();
      expect(effects[effects.length - 1].message).assertEqual('已删除');
      expect(TtsCacheTextIndex.load(ctx).has(nameA)).assertFalse();
      expect(vm.currentState().totalSizeBytes).assertEqual(40);

      // 清空：弹框 → ClearAll → 目录清空 → toast「缓存已清除」。
      vm.onIntent(ttsCacheIntentShowClearAllDialog());
      vm.onIntent(ttsCacheIntentClearAll());
      const clearedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().files.length === 0 && vm.currentState().totalSizeBytes === 0;
      });
      expect(clearedOk).assertTrue();
      expect(effects[effects.length - 1].message).assertEqual('缓存已清除');
      expect(vm.currentState().activeDialog === undefined).assertTrue();
      expect(TtsCacheTextIndex.load(ctx).size).assertEqual(0);

      // dispose 之后不再推帧。
      const afterDispose: number = sinkCalls;
      vm.dispose();
      vm.onIntent(ttsCacheIntentSelectTab(TtsCacheTab.LOGS));
      expect(sinkCalls).assertEqual(afterDispose);
      console.info('[ContractCompile] 朗读缓存容器护栏通过');
    });

    it('TXT 目录规则容器可构造且搜索/选中/导入/排序对齐上游', 0, async () => {
      const ctx: Context = appContext();
      const repo = appContainer().txtTocRule;
      const stamp: number = Date.now();
      const nameA: string = `legado_toc_probe_a_${stamp}`;
      const nameB: string = `legado_toc_probe_b_${stamp}`;
      const nameC: string = `legado_toc_probe_c_${stamp}`;
      const createdIds: number[] = [];
      // 三条真实规则：章节正则各不相同，名字带时间戳，避免与库里已有规则撞名。
      const seedA: TxtTocRule = {
        id: stamp + 1, name: nameA, chapterRule: '^第.{1,5}章',
        volumeRule: '', serialNumber: -1, enable: true
      };
      const seedB: TxtTocRule = {
        id: stamp + 2, name: nameB, chapterRule: '^第.{1,5}节',
        volumeRule: '', serialNumber: -1, enable: true
      };
      const seedC: TxtTocRule = {
        id: stamp + 3, name: nameC, chapterRule: '^\\s*\\d+\\s*$',
        volumeRule: '', serialNumber: -1, enable: true
      };
      await repo.save(ctx, seedA);
      await repo.save(ctx, seedB);
      await repo.save(ctx, seedC);
      createdIds.push(seedA.id, seedB.id, seedC.id);
      await repo.load(ctx);
      const baseline: number = repo.getAll().length;

      // 容器：构造 → 首帧 isLoading（上游 InteractionState(isLoading = true)）。
      const vm: TxtTocRuleViewModel = new TxtTocRuleViewModel();
      let sinkCalls: number = 0;
      const effects: TxtTocRuleEffect[] = [];
      const imports: BaseImportUiState<TxtTocRule>[] = [];
      vm.bindStateSink((_state: TxtTocRuleUiState): void => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: TxtTocRuleEffect): void => {
        effects.push(effect);
      });
      vm.bindImportSink((state: BaseImportUiState<TxtTocRule>): void => {
        imports.push(state);
      });
      // 两个 sink 绑定即各回推一次（页面首帧就要拿到值）。
      expect(sinkCalls).assertEqual(1);
      expect(imports.length).assertEqual(1);
      expect(imports[0].kind).assertEqual(IMPORT_STATE_IDLE);
      expect(vm.currentState().interaction.isLoading).assertTrue();

      vm.initialize(ctx);
      const loadedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().interaction.isLoading === false;
      });
      expect(loadedOk).assertTrue();
      expect(vm.currentState().items.length).assertEqual(baseline);

      // 搜索：进搜索态 → 按名字过滤 → 退出搜索态清空搜索键（上游 setSearchMode(false) 顺带清键）。
      vm.onIntent(txtTocRuleIntentSetSearchMode(true));
      expect(txtTocRuleIsSearch(vm.currentState())).assertTrue();
      vm.onIntent(txtTocRuleIntentUpdateSearchQuery(`probe_b_${stamp}`));
      expect(vm.currentState().items.length).assertEqual(1);
      expect(vm.currentState().items[0].name).assertEqual(nameB);
      vm.onIntent(txtTocRuleIntentSetSearchMode(false));
      expect(vm.currentState().searchKey).assertEqual('');
      expect(vm.currentState().items.length).assertEqual(baseline);

      // 选中：全选 → 单条反选 → 再反选回来 → 反转（items - selected）→ 清空。
      vm.onIntent(txtTocRuleIntentSelectAll());
      expect(vm.currentState().selectedIds.length).assertEqual(baseline);
      vm.onIntent(txtTocRuleIntentToggleSelection(seedB.id));
      expect(vm.currentState().selectedIds.length).assertEqual(baseline - 1);
      vm.onIntent(txtTocRuleIntentToggleSelection(seedB.id));
      expect(vm.currentState().selectedIds.length).assertEqual(baseline);
      vm.onIntent(txtTocRuleIntentInvertSelection());
      expect(vm.currentState().selectedIds.length).assertEqual(0);
      vm.onIntent(txtTocRuleIntentSelectAll());
      vm.onIntent(txtTocRuleIntentClearSelection());
      expect(vm.currentState().selectedIds.length).assertEqual(0);

      // 单条开关：SetRuleEnabled 落库后列表里的 isEnabled 跟着变。
      vm.onIntent(txtTocRuleIntentSetRuleEnabled(seedA, false));
      const disabledOk: boolean = await waitUntil(async (): Promise<boolean> => {
        const found: TxtTocRuleItemUi | undefined =
          vm.currentState().items.find((item: TxtTocRuleItemUi): boolean => item.id === seedA.id);
        return found !== undefined && found.isEnabled === false;
      });
      expect(disabledOk).assertTrue();
      expect(repo.findById(seedA.id)?.enable).assertFalse();

      // 新建：SaveRule 走仓储按 id 分流；空章节正则的非法规则转成 ShowMessage，不落库。
      const created: TxtTocRule = {
        id: stamp + 4, name: `legado_toc_probe_d_${stamp}`, chapterRule: '^序章',
        volumeRule: '', serialNumber: -1, enable: true
      };
      vm.onIntent(txtTocRuleIntentSaveRule(created, true));
      const createdOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return repo.findById(created.id) !== undefined;
      });
      expect(createdOk).assertTrue();
      createdIds.push(created.id);

      const effectBefore: number = effects.length;
      const invalid: TxtTocRule = {
        id: stamp + 9, name: 'legado_toc_bad', chapterRule: '',
        volumeRule: '', serialNumber: -1, enable: true
      };
      vm.onIntent(txtTocRuleIntentSaveRule(invalid, true));
      const failedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return effects.length > effectBefore;
      });
      expect(failedOk).assertTrue();
      expect(effects[effects.length - 1].message).assertEqual('章节正则不能为空');
      expect(repo.findById(invalid.id) === undefined).assertTrue();

      // 批量删除：先选中一条 → DeleteSelection 删完清空选中（上游 setSelection(emptySet())）。
      vm.onIntent(txtTocRuleIntentSetSelection([seedC.id]));
      expect(vm.currentState().selectedIds.length).assertEqual(1);
      vm.onIntent(txtTocRuleIntentDeleteSelection());
      const removedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return repo.findById(seedC.id) === undefined && vm.currentState().selectedIds.length === 0;
      });
      expect(removedOk).assertTrue();
      createdIds.splice(createdIds.indexOf(seedC.id), 1);

      // 导入：JSON 数组 → Success；全不选时确认不落库；勾选后确认才落库。
      const importBefore: number = imports.length;
      vm.onIntent(txtTocRuleIntentImportSource(
        `[{"name":"legado_toc_imp_${stamp}","chapterRule":"^第.{1,5}回"}]`));
      const importOk: boolean = await waitUntil(async (): Promise<boolean> => {
        const last: BaseImportUiState<TxtTocRule> | undefined = imports[imports.length - 1];
        return imports.length > importBefore && last !== undefined &&
          last.kind === IMPORT_STATE_SUCCESS;
      });
      expect(importOk).assertTrue();
      expect(vm.importState().items.length).assertEqual(1);
      // 上游 `findOldRule` 恒返回 null，所以新导入项默认勾选。
      expect(vm.importState().items[0].isSelected).assertTrue();
      vm.onIntent(txtTocRuleIntentToggleImportAll(false));
      expect(vm.importState().items[0].isSelected).assertFalse();
      const countBeforeConfirm: number = repo.getAll().length;
      vm.onIntent(txtTocRuleIntentSaveImportedRules());
      const idleOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.importState().kind === IMPORT_STATE_IDLE;
      });
      expect(idleOk).assertTrue();
      expect(repo.getAll().length).assertEqual(countBeforeConfirm);

      // 再导一次，单条勾选往返后确认，必须落库。
      const importName: string = `legado_toc_imp2_${stamp}`;
      vm.onIntent(txtTocRuleIntentImportSource(
        `[{"name":"${importName}","chapterRule":"^第.{1,5}回"}]`));
      await waitUntil(async (): Promise<boolean> => {
        return vm.importState().kind === IMPORT_STATE_SUCCESS;
      });
      vm.onIntent(txtTocRuleIntentToggleImportSelection(0));
      expect(vm.importState().items[0].isSelected).assertFalse();
      vm.onIntent(txtTocRuleIntentToggleImportSelection(0));
      expect(vm.importState().items[0].isSelected).assertTrue();
      vm.onIntent(txtTocRuleIntentSaveImportedRules());
      const importedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return repo.getAll().some((rule: TxtTocRule): boolean => rule.name === importName);
      });
      expect(importedOk).assertTrue();

      // 解析失败：Error 态带「格式不正确」（上游 invalid_format），取消后回 Idle。
      vm.onIntent(txtTocRuleIntentImportSource('这不是 JSON'));
      const errorOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.importState().kind === IMPORT_STATE_ERROR;
      });
      expect(errorOk).assertTrue();
      expect(vm.importState().msg).assertEqual('格式不正确');
      vm.onIntent(txtTocRuleIntentCancelImport());
      expect(vm.importState().kind).assertEqual(IMPORT_STATE_IDLE);

      // 拖拽排序：MoveItem 只动内存顺序，SaveSortOrder 才一次性写序号。
      const orderBefore: number[] =
        vm.currentState().items.map((item: TxtTocRuleItemUi): number => item.id);
      vm.onIntent(txtTocRuleIntentMoveItem(0, 2));
      expect(vm.currentState().items[2].id).assertEqual(orderBefore[0]);
      expect(repo.getAll()[0].id).assertEqual(orderBefore[0]);
      vm.onIntent(txtTocRuleIntentSaveSortOrder());
      const sortedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return repo.getAll()[2].id === orderBefore[0];
      });
      expect(sortedOk).assertTrue();

      // dispose 之后不再推帧。
      const afterDispose: number = sinkCalls;
      vm.dispose();
      vm.onIntent(txtTocRuleIntentSelectAll());
      expect(sinkCalls).assertEqual(afterDispose);

      // 清理：只删本次造出来的规则，不碰库里原有数据。
      // `ImportBuiltInRules` 故意不测：它按「同章节正则视为同一条」覆盖库中已有规则，
      // 在测试机上会改坏用户数据，而它的落库路径与上面 ImportSource 完全同一套。
      await repo.load(ctx);
      const leftovers: number[] = repo.getAll()
        .filter((rule: TxtTocRule): boolean => createdIds.includes(rule.id))
        .map((rule: TxtTocRule): number => rule.id);
      const importedLeftover: TxtTocRule[] = repo.getAll()
        .filter((rule: TxtTocRule): boolean => rule.name === importName);
      for (let i = 0; i < importedLeftover.length; i++) {
        leftovers.push(importedLeftover[i].id);
      }
      await repo.removeBatch(ctx, leftovers);
      console.info('[ContractCompile] TXT 目录规则容器护栏通过');
    });

    it('TXT 目录规则预览容器可构造且加载/扫描/搜索/编辑/应用对齐上游', 0, async () => {
      const ctx: Context = appContext();
      const repo = appContainer().txtTocRule;
      const stamp: number = Date.now();
      const seedName: string = `legado_toc_preview_${stamp}`;
      // 一条自造规则：章节正则能命中下面造的正文三章，名字带时间戳避免与库里撞名。
      const seedRule: TxtTocRule = {
        id: stamp, name: seedName, chapterRule: '^第.{1,5}章',
        volumeRule: '', serialNumber: -1, enable: true
      };
      await repo.save(ctx, seedRule);
      await repo.load(ctx);

      // 造一份三章的临时正文，供 worker 侧真实扫描（不走桩，验证端到端链路）。
      const bookPath: string = `${ctx.filesDir}/legado_toc_preview_${stamp}.txt`;
      const handle: fileIo.File = fileIo.openSync(bookPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(handle.fd, '第一章 起点\n正文一\n第二章 中间\n正文二\n第三章 终点\n正文三\n');
      fileIo.closeSync(handle);
      const book: Book = {
        id: `preview-${stamp}`, title: '目录规则预览测试书', author: '', category: '',
        lastChapter: '', progress: 0, isLocal: true, contentPath: bookPath, charset: 'utf-8'
      };

      // 容器：构造 → 绑定即回推一次（页面首帧就要拿到值）。
      const vm: TxtTocRulePreviewViewModel = new TxtTocRulePreviewViewModel();
      let sinkCalls: number = 0;
      const effects: TxtTocRulePreviewEffect[] = [];
      vm.bindStateSink((_state: TxtTocRulePreviewUiState): void => {
        sinkCalls += 1;
      });
      vm.bindEffectSink((effect: TxtTocRulePreviewEffect): void => {
        effects.push(effect);
      });
      expect(sinkCalls).assertEqual(1);
      // 上游 `InteractionState(isLoading = true)` 是 initialValue。
      expect(vm.currentState().loading).assertTrue();
      expect(vm.currentState().isGridLayout).assertTrue();
      expect(vm.currentState().selectedRule).assertEqual('');

      vm.initialize(ctx, book, '');
      const loadedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().loading === false;
      });
      expect(loadedOk).assertTrue();
      const seedPresent: boolean = vm.currentState().rules
        .some((item: TocRulePreviewItem): boolean => item.rule.id === seedRule.id);
      expect(seedPresent).assertTrue();
      // 上游 `currentTocRegex ?: book?.tocUrl ?: ""`：两者都空 → 不选中任何规则。
      expect(vm.currentState().currentRule).assertEqual('');
      expect(vm.currentState().selectedRule).assertEqual('');

      // 扫描：占位 -1 → 全部算完后 >= 0；自造规则命中三章。
      const scannedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return vm.currentState().rules
          .every((item: TocRulePreviewItem): boolean => item.totalCount >= 0);
      });
      expect(scannedOk).assertTrue();
      const seedItems: TocRulePreviewItem[] = vm.currentState().rules
        .filter((item: TocRulePreviewItem): boolean => item.rule.id === seedRule.id);
      expect(seedItems.length).assertEqual(1);
      expect(seedItems[0].totalCount).assertEqual(3);
      expect(seedItems[0].chapterCount).assertEqual(3);
      expect(seedItems[0].chapters.length).assertEqual(3);
      expect(seedItems[0].chapters[0]).assertEqual('第一章');

      // 布局切换：默认网格，切两次回原样。
      vm.onIntent(txtTocRulePreviewIntentToggleLayout());
      expect(vm.currentState().isGridLayout).assertFalse();
      vm.onIntent(txtTocRulePreviewIntentToggleLayout());
      expect(vm.currentState().isGridLayout).assertTrue();

      // 搜索：进搜索态 → 按名字过滤到 1 条 → 退出时清空搜索词（上游 ToggleSearch 语义）。
      vm.onIntent(txtTocRulePreviewIntentToggleSearch());
      expect(vm.currentState().showSearch).assertTrue();
      vm.onIntent(txtTocRulePreviewIntentUpdateSearchQuery(seedName));
      const filtered: TocRulePreviewItem[] = txtTocRulePreviewFilteredRules(vm.currentState());
      expect(filtered.length).assertEqual(1);
      expect(filtered[0].rule.id).assertEqual(seedRule.id);
      vm.onIntent(txtTocRulePreviewIntentToggleSearch());
      expect(vm.currentState().showSearch).assertFalse();
      expect(vm.currentState().searchQuery).assertEqual('');
      expect(txtTocRulePreviewFilteredRules(vm.currentState()).length)
        .assertEqual(vm.currentState().rules.length);

      // 选中 + 弹章列表面板 + 关闭。
      vm.onIntent(txtTocRulePreviewIntentSelectRule(seedRule.chapterRule));
      expect(vm.currentState().selectedRule).assertEqual(seedRule.chapterRule);
      vm.onIntent(txtTocRulePreviewIntentShowChapterList(seedItems[0]));
      const openedSheet: TxtTocRulePreviewUiState = vm.currentState();
      expect(openedSheet.activeSheet !== undefined).assertTrue();
      if (openedSheet.activeSheet !== undefined) {
        expect(openedSheet.activeSheet.kind).assertEqual('ChapterList');
        expect(openedSheet.activeSheet.item !== undefined).assertTrue();
      }
      vm.onIntent(txtTocRulePreviewIntentDismissSheet());
      expect(vm.currentState().activeSheet === undefined).assertTrue();

      // 编辑面板：打开后与章列表面板互斥（上游 `activeSheet = null, editingRule = rule`）。
      vm.onIntent(txtTocRulePreviewIntentEditRule(seedRule));
      expect(vm.currentState().editingRule !== undefined).assertTrue();
      expect(vm.currentState().activeSheet === undefined).assertTrue();
      vm.onIntent(txtTocRulePreviewIntentDismissEditDialog());
      expect(vm.currentState().editingRule === undefined).assertTrue();

      // 保存：名称为空 → toast「输入不能为空」，面板关闭（上游 cannot_empty）。
      const emptyNameRule: TxtTocRule = {
        id: seedRule.id, name: '   ', chapterRule: seedRule.chapterRule,
        volumeRule: '', serialNumber: seedRule.serialNumber, enable: true
      };
      vm.onIntent(txtTocRulePreviewIntentSaveRule(emptyNameRule));
      const emptyToastOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return effects.some((effect: TxtTocRulePreviewEffect): boolean =>
          effect.kind === 'ShowToast' && effect.textValue === '输入不能为空');
      });
      expect(emptyToastOk).assertTrue();
      expect(vm.currentState().editingRule === undefined).assertTrue();

      // 保存：章节正则非法 → toast「格式不正确」（上游 invalid_format）。
      const badRegexRule: TxtTocRule = {
        id: seedRule.id, name: seedName, chapterRule: '(',
        volumeRule: '', serialNumber: seedRule.serialNumber, enable: true
      };
      vm.onIntent(txtTocRulePreviewIntentSaveRule(badRegexRule));
      const badToastOk: boolean = await waitUntil(async (): Promise<boolean> => {
        return effects.some((effect: TxtTocRulePreviewEffect): boolean =>
          effect.kind === 'ShowToast' && effect.textValue === '格式不正确');
      });
      expect(badToastOk).assertTrue();

      // 保存：合法改名改正则 → 落库、面板切到刷新后的条目、选中项跟着换。
      const newChapterRule: string = '^第.{1,5}[章回]';
      const updatedRule: TxtTocRule = {
        id: seedRule.id, name: `${seedName}_改`, chapterRule: newChapterRule,
        volumeRule: '', serialNumber: seedRule.serialNumber, enable: true
      };
      vm.onIntent(txtTocRulePreviewIntentSelectRule(seedRule.chapterRule));
      vm.onIntent(txtTocRulePreviewIntentSaveRule(updatedRule));
      const savedOk: boolean = await waitUntil(async (): Promise<boolean> => {
        const stored: TxtTocRule | undefined = repo.findById(seedRule.id);
        return stored !== undefined && stored.chapterRule === newChapterRule;
      });
      expect(savedOk).assertTrue();
      expect(vm.currentState().selectedRule).assertEqual(newChapterRule);
      expect(vm.currentState().editingRule === undefined).assertTrue();
      const sheetAfterSave: TxtTocRulePreviewUiState = vm.currentState();
      expect(sheetAfterSave.activeSheet !== undefined).assertTrue();
      if (sheetAfterSave.activeSheet !== undefined) {
        expect(sheetAfterSave.activeSheet.kind).assertEqual('ChapterList');
        expect(sheetAfterSave.activeSheet.item !== undefined).assertTrue();
        if (sheetAfterSave.activeSheet.item !== undefined) {
          expect(sheetAfterSave.activeSheet.item.totalCount).assertEqual(3);
        }
      }

      // 应用规则：选中非空才发 effect（上游 `if (selectedRule.isNotBlank())`）。
      vm.onIntent(txtTocRulePreviewIntentApplyRule());
      expect(effects.some((effect: TxtTocRulePreviewEffect): boolean =>
        effect.kind === 'ApplyRule' && effect.textValue === newChapterRule)).assertTrue();

      // dispose 之后不再推帧。
      const afterDispose: number = sinkCalls;
      vm.dispose();
      vm.onIntent(txtTocRulePreviewIntentToggleLayout());
      expect(sinkCalls).assertEqual(afterDispose);

      // 清理：只删本次造的规则与临时正文，不碰库里原有数据。
      await repo.load(ctx);
      await repo.removeBatch(ctx, [seedRule.id]);
      fileIo.unlinkSync(bookPath);
      console.info('[ContractCompile] TXT 目录规则预览容器护栏通过');
    });

    it('有声书引擎纯逻辑对齐上游（音频书判定 / 模拟追读章数 / 播放模式切换 / 定时归一）', 0, () => {
      // ---- 音频书判定（上游 `Book.isAudio`，`BookExtensions.kt:57`）----
      // 两条判定口径：`bookType === 'audio'` 优先，其次看 type 位上的 BOOK_TYPE_AUDIO(32)。
      expect(isAudioBook(undefined)).assertFalse();
      expect(isAudioBook({ bookType: 'audio' } as Book)).assertTrue();
      expect(isAudioBook({ bookType: 'text' } as Book)).assertFalse();
      expect(isAudioBook({ type: 32 } as Book)).assertTrue();
      expect(isAudioBook({ type: 33 } as Book)).assertTrue();
      expect(isAudioBook({ type: 31 } as Book)).assertFalse();
      // bookType 优先于 type 位：显式声明 audio 时即便 type 不带 32 也算音频书。
      expect(isAudioBook({ bookType: 'audio', type: 1 } as Book)).assertTrue();
      // 本地书常见 type=256（BOOK_TYPE_LOCAL），不是音频书。
      expect(isAudioBook({ type: 256 } as Book)).assertFalse();

      // ---- 模拟追读章数（上游 `BookExtensions.kt:709-731`）----
      // 不开启模拟时原样返回真实章数。
      expect(simulatedTotalChapterNum({ readSimulating: false } as Book, 100)).assertEqual(100);
      expect(simulatedTotalChapterNum({} as Book, 7)).assertEqual(7);
      // 起始日就是今天 → daysPassed=1 → 解锁 = startChapter + daily。
      const today: Date = new Date();
      const yyyy: string = `${today.getFullYear()}`;
      const mm: string = `${today.getMonth() + 1}`.padStart(2, '0');
      const dd: string = `${today.getDate()}`.padStart(2, '0');
      const todayText: string = `${yyyy}-${mm}-${dd}`;
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startDate: todayText, startChapter: 0, dailyChapters: 3 } as Book, 100
      )).assertEqual(3);
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startDate: todayText, startChapter: 10, dailyChapters: 5 } as Book, 100
      )).assertEqual(15);
      // 解锁数超过真实章数时按真实章数截断（上游 `minOf(realCount, unlock)`）。
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startDate: todayText, startChapter: 98, dailyChapters: 5 } as Book, 100
      )).assertEqual(100);
      // startDate 缺失或形状不对 → daysPassed 兜底 1，不抛错。
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startChapter: 0, dailyChapters: 2 } as Book, 100
      )).assertEqual(2);
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startDate: 'oops', startChapter: 0, dailyChapters: 2 } as Book, 100
      )).assertEqual(2);
      // startChapter / dailyChapters 缺省：startChapter 取 0、dailyChapters 取 3（上游默认值）。
      expect(simulatedTotalChapterNum(
        { readSimulating: true, startDate: todayText } as Book, 100
      )).assertEqual(3);

      // ---- 播放模式切换（上游 `PlayMode.next()`，`AudioPlay.kt:66`）----
      // 顺序是 LIST_END_STOP → SINGLE_LOOP → RANDOM → LIST_LOOP → LIST_END_STOP。
      expect(audioPlayModeNext(AudioPlayMode.LIST_END_STOP)).assertEqual(AudioPlayMode.SINGLE_LOOP);
      expect(audioPlayModeNext(AudioPlayMode.SINGLE_LOOP)).assertEqual(AudioPlayMode.RANDOM);
      expect(audioPlayModeNext(AudioPlayMode.RANDOM)).assertEqual(AudioPlayMode.LIST_LOOP);
      expect(audioPlayModeNext(AudioPlayMode.LIST_LOOP)).assertEqual(AudioPlayMode.LIST_END_STOP);
      // 枚举值与上游 ordinal 一致，因为落盘存的是 `playMode.ordinal`（`book.playMode`）。
      expect(AudioPlayMode.LIST_END_STOP).assertEqual(0);
      expect(AudioPlayMode.SINGLE_LOOP).assertEqual(1);
      expect(AudioPlayMode.RANDOM).assertEqual(2);
      expect(AudioPlayMode.LIST_LOOP).assertEqual(3);

      // ---- 定时归一（上游 `PlaybackTimer`）----
      // 负数/越界归 0，超过上限归上限，正常值原样。
      expect(PlaybackTimer.normalize(-5)).assertEqual(0);
      expect(PlaybackTimer.normalize(0)).assertEqual(0);
      expect(PlaybackTimer.normalize(30)).assertEqual(30);
      expect(PlaybackTimer.normalize(999)).assertEqual(PlaybackTimer.MAX_MINUTES);
      // 加档是 +10；已在上限时回到 0（上游 `addIncrement` 的循环语义，不是封顶）。
      expect(PlaybackTimer.addIncrement(0)).assertEqual(10);
      expect(PlaybackTimer.addIncrement(170)).assertEqual(180);
      expect(PlaybackTimer.addIncrement(180)).assertEqual(0);

      console.info('[ContractCompile] 有声书引擎纯逻辑护栏通过');
    });

  });
}

/**
 * `ThemeSettingsGateway` 的内存桩：`saved` 当落盘值，`update` 把变换结果写进去并计数。
 * `failNext` 打开后下一次 `update` 抛错，用来验证容器把失败转成 `SettingsUpdateFailed`。
 */
class ThemeSettingsGatewayStub implements ThemeSettingsGateway {
  saved: ThemeSettings = {};
  writes: number = 0;
  failNext: boolean = false;

  get currentSettings(): ThemeSettings {
    return this.saved;
  }

  get settings(): Promise<ThemeSettings> {
    return Promise.resolve<ThemeSettings>(this.saved);
  }

  update(transform: (value: ThemeSettings) => ThemeSettings): Promise<void> {
    if (this.failNext) {
      this.failNext = false;
      return Promise.reject(new Error('网关拒绝写入'));
    }
    this.saved = transform(this.saved);
    this.writes += 1;
    return Promise.resolve();
  }
}

/**
 * `CoverSettingsGateway` 的内存桩：`saved` 当落盘值，`update` 把变换结果写进去并计数。
 *
 * 上游 `CoverSettingsRepository.update` 是 `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`，
 * 语义就是「读全量 → 交给 transform → 整份写回」，这里逐条对应。
 */
class CoverSettingsGatewayStub implements CoverSettingsGateway {
  saved: CoverSettings = {};
  writes: number = 0;

  get currentSettings(): CoverSettings {
    return this.saved;
  }

  get settings(): Promise<CoverSettings> {
    return Promise.resolve<CoverSettings>(this.saved);
  }

  update(transform: (value: CoverSettings) => CoverSettings): Promise<void> {
    this.saved = transform(this.saved);
    this.writes += 1;
    return Promise.resolve();
  }
}

/** `CoverAlbumGateway` 的内存桩：固定两个相册 + 一个可改的选中项。 */
class CoverAlbumGatewayStub implements CoverAlbumGateway {
  albumsValue: CoverAlbum[] = [];
  selectedValue: string | undefined = undefined;
  selectCalls: number = 0;

  get albums(): Promise<CoverAlbum[]> {
    return Promise.resolve<CoverAlbum[]>(this.albumsValue);
  }

  get selection(): Promise<CoverAlbumSelection> {
    return Promise.resolve<CoverAlbumSelection>({ albumId: this.selectedValue });
  }

  selectedImagePaths(_isDark: boolean): string[] {
    return [];
  }

  createAlbum(_name: string): Promise<string> {
    return Promise.resolve('');
  }

  importAlbum(_name: string, _lightImages: CoverAlbumImageInput[],
    _darkImages: CoverAlbumImageInput[]): Promise<string> {
    return Promise.resolve('');
  }

  renameAlbum(_albumId: string, _name: string): Promise<void> {
    return Promise.resolve();
  }

  deleteAlbum(_albumId: string): Promise<void> {
    return Promise.resolve();
  }

  addImages(_albumId: string, _isDark: boolean,
    _images: CoverAlbumImageInput[]): Promise<void> {
    return Promise.resolve();
  }

  removeImage(_albumId: string, _isDark: boolean, _imageId: string): Promise<void> {
    return Promise.resolve();
  }

  selectAlbum(albumId: string | undefined): Promise<void> {
    this.selectedValue = albumId;
    this.selectCalls += 1;
    return Promise.resolve();
  }
}

/** 递归删一棵测试目录树（用例自己造的，删不干净会污染下一次运行）。 */
async function removeTree(path: string): Promise<void> {
  let names: string[] = [];
  try {
    names = await fileIo.listFile(path);
  } catch (_error) {
    return;
  }
  for (let index = 0; index < names.length; index++) {
    const child = `${path}/${names[index]}`;
    const stat = await fileIo.lstat(child);
    if (stat.isDirectory()) {
      await removeTree(child);
    } else {
      await fileIo.unlink(child);
    }
  }
  await fileIo.rmdir(path);
}

/** 写一个小文本文件。 */
async function writeTextFile(path: string, content: string): Promise<void> {
  const file = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
  await fileIo.write(file.fd, content);
  await fileIo.close(file);
}

/** 造一条目录项（用例里只为验工厂载荷）。 */
function entryOf(path: string, name: string, isDirectory: boolean, size: number): ManagedFileEntry {
  return { name: name, path: path, isDirectory: isDirectory, size: size };
}

/** 探针子类：BaseAssociationViewModel 是抽象类，测试要具体类型才能实例化。 */
class ProbeAssociationViewModel extends BaseAssociationViewModel {
}

/**
 * `DownloadCacheSettingsGateway` 的内存桩：初值取上游 `DownloadCacheSettings()` 的默认值，
 * `update` 把变换结果记进 `saved` 并当成新的「落盘值」回读给容器。
 */
class DownloadCacheSettingsGatewayStub implements DownloadCacheSettingsGateway {
  saved: DownloadCacheSettings = {
    bitmapCacheSize: 50, imageRetainNum: 0, preDownloadNum: 10, preDownloadNumPrev: 0,
    threadCount: 16, cacheBookThreadCount: 16, userAgent: '', cronetEnabled: false
  };

  get currentSettings(): DownloadCacheSettings {
    return this.saved;
  }

  get settings(): Promise<DownloadCacheSettings> {
    return Promise.resolve<DownloadCacheSettings>(this.saved);
  }

  update(transform: (value: DownloadCacheSettings) => DownloadCacheSettings): Promise<void> {
    this.saved = transform(this.saved);
    return Promise.resolve();
  }
}

/** `BookCacheCleanupGateway` 的桩：`clearAll` 记一笔，`clear` 恒成功。 */
class BookCacheCleanupGatewayStub implements BookCacheCleanupGateway {
  private readonly cleared: string[];

  constructor(cleared: string[]) {
    this.cleared = cleared;
  }

  clearAll(): void {
    this.cleared.push('all');
  }

  clear(bookUrl: string): Promise<boolean> {
    this.cleared.push(bookUrl);
    return Promise.resolve(true);
  }
}

/** `DatabaseMaintenanceGateway` 的桩：`VACUUM` 视为成功。 */
class DatabaseMaintenanceGatewayStub implements DatabaseMaintenanceGateway {
  shrink(): Promise<void> {
    return Promise.resolve();
  }
}

/**
 * `PrivateAccessGateway` 的桩：只实现闸门用到的成员。
 *
 * 关键语义照抄真实实现：`verifyPassword(password, target)` **通过时就把目标授权写进
 * `grantedBookUrls`**（上游 `PrivateAccessRepository.kt:270-300` 的分派），否则
 * 「密码对 → isLocked 翻假」这条链路在测试里断掉，测不出真问题。
 */
class PrivateAccessGatewayStub implements PrivateAccessGateway {
  verifyCalls: number = 0;
  lastTargetBookUrl: string = '';
  readonly revokedBookUrls: string[] = [];
  private readonly password: string = 'right';
  private readonly grantedBookUrls: Set<string> = new Set<string>();
  private unlocked: boolean = false;

  get state(): Promise<PrivateAccessState> {
    const state: PrivateAccessState = {
      isUnlocked: this.unlocked,
      hasPassword: true,
      isAppStartVerified: false,
      biometricStatus: PrivateBiometricStatus.Unavailable,
      biometricEnabled: false,
      grantedBookUrls: new Set<string>(Array.from(this.grantedBookUrls)),
      grantedGroupIds: new Set<number>(),
      isEnabled: true
    };
    return Promise.resolve(state);
  }

  get settings(): Promise<PrivateAccessSettings> {
    return Promise.resolve(defaultPrivateAccessSettings());
  }

  updateSettings(transform: (value: PrivateAccessSettings) => PrivateAccessSettings): Promise<void> {
    void transform;
    return Promise.resolve();
  }

  verifyPassword(password: string, target?: PrivateUnlockTarget | undefined): Promise<boolean> {
    this.verifyCalls += 1;
    if (password !== this.password) {
      return Promise.resolve(false);
    }
    if (target !== undefined && target.kind === 'Book') {
      this.lastTargetBookUrl = (target as PrivateUnlockBookTarget).bookUrl;
      this.grantedBookUrls.add((target as PrivateUnlockBookTarget).bookUrl);
    }
    return Promise.resolve(true);
  }

  verifyPasswordOnly(password: string): Promise<boolean> {
    return Promise.resolve(password === this.password);
  }

  revoke(target: PrivateUnlockTarget): void {
    if (target.kind === 'Book') {
      this.revokedBookUrls.push((target as PrivateUnlockBookTarget).bookUrl);
      this.grantedBookUrls.delete((target as PrivateUnlockBookTarget).bookUrl);
    }
  }

  isGrantedNow(bookUrl: string, group: number): boolean {
    void group;
    return this.unlocked || this.grantedBookUrls.has(bookUrl);
  }

  disableBiometricShortcut(): Promise<void> {
    return Promise.resolve();
  }

  storeBiometricEnvelope(ciphertext: string, iv: string): Promise<boolean> {
    return Promise.resolve(ciphertext.length > 0 && iv.length > 0);
  }

  readBiometricEnvelope(): Promise<string[]> {
    return Promise.resolve<string[]>(['', '']);
  }

  refreshBiometricStatus(): void {
  }

  lock(): void {
    this.unlocked = false;
    this.grantedBookUrls.clear();
  }

  onAppBackground(): void {
  }
}

/** `PrivateContentGateway` 的桩：`factsOf` 记调用次数，供「resolve 去重」断言。 */
class PrivateContentGatewayStub implements PrivateContentGateway {
  facts: PrivateBookFacts = { isPrivate: false, groupMask: 0 };
  factsCalls: number = 0;
  lastFactsUrl: string = '';

  flowPrivateBookUrls(): Promise<string[]> {
    return Promise.resolve<string[]>([]);
  }

  factsOf(bookUrl: string): Promise<PrivateBookFacts> {
    this.factsCalls += 1;
    this.lastFactsUrl = bookUrl;
    return Promise.resolve(this.facts);
  }

  factsOfByName(name: string, author: string): Promise<PrivateBookFacts | undefined> {
    void name;
    void author;
    return Promise.resolve(undefined);
  }

  isBookPrivate(bookUrl: string): Promise<boolean> {
    void bookUrl;
    return Promise.resolve(this.facts.isPrivate);
  }

  setBooksPrivate(bookUrls: string[], isPrivate: boolean): Promise<void> {
    void bookUrls;
    void isPrivate;
    return Promise.resolve();
  }
}

/** 造一份跳转确认请求（替代上游 `initData(arguments)` 的 Bundle）。 */
function requestOf(sourceUrl: string, sourceName: string, url: string,
  mimeType: string): SourceOpenUrlRequest {
  const request = new SourceOpenUrlRequest();
  request.sourceUrl = sourceUrl;
  request.sourceName = sourceName;
  request.url = url;
  request.mimeType = mimeType;
  request.resolve = (_opened: boolean): void => {};
  return request;
}

/**
 * 轮询等待条件成立（最多 3 秒）。
 *
 * 容器把异步动作排进串行 `taskChain`，`onIntent` 返回时写盘还没完成，
 * 所以断言落库结果前必须等，不能立刻查。
 */
async function waitUntil(check: () => Promise<boolean>): Promise<boolean> {
  for (let i = 0; i < 30; i++) {
    if (await check()) {
      return true;
    }
    await new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, 100);
    });
  }
  return false;
}

/** 造一份验证码请求。 */
function verifyRequestOf(sourceUrl: string, sourceName: string,
  imageUrl: string): SourceVerificationRequest {
  const request = new SourceVerificationRequest();
  request.sourceUrl = sourceUrl;
  request.sourceName = sourceName;
  request.imageUrl = imageUrl;
  request.resolve = (_code: string): void => {};
  return request;
}
