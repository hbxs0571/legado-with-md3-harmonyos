/**
 * 应用级依赖容器（对齐上游 `app/src/main/java/io/legado/app/di/appModule.kt`）。
 *
 * 上游用 Koin 注册 `single { XxxRepository(get(), get()) }`：首次取用时构造一次、全局复用，
 * 依赖通过 `get()` 从同一容器解析。本地没有 Koin，这里用「惰性 getter + 实例缓存」等价实现：
 *
 * - 每个仓储一个 getter，首次访问时 `new` 出实例并缓存，之后返回同一份；
 * - 构造参数由本容器按拓扑序装配，仓储自己不 `new` 别的仓储；
 * - `reset()` 清空缓存，测试可注入假仓储替换实现。
 *
 * 为什么不做成「静态单例」：静态单例无法替换实现，用例只能连真库跑；
 * 上游把仓储当构造参数传进 UseCase，本地保持同样的可替换性。
 */

import { AiChatRepository } from '../data/AiChatRepository';
import { AiProfileRepository } from '../ai/AiProfileRepository';
import { AiRepository } from '../data/AiRepository';
import { AiToolRepository } from '../data/AiToolRepository';
import { AppLocaleRepository } from '../lib/AppLocaleRepository';
import { AppShellSettingsRepository } from '../data/AppShellSettingsRepository';
import { BackupRepository } from '../data/BackupRepository';
import { BackupSettingsRepository } from '../data/BackupSettingsRepository';
import { BgmPoolRepository } from '../data/BgmPoolRepository';
import { BgmSceneRepository } from '../data/CastRepository';
import { BookContentProcessRepository } from '../data/BookContentProcessRepository';
import { BookGroupRepository } from '../data/BookGroupRepository';
import { BookInfoSettingsRepository } from '../data/BookInfoSettings';
import { BookKnowledgeRepository } from '../data/BookKnowledgeRepository';
import { BookRepository } from '../data/BookRepository';
import { BookScoreRepository } from '../data/BookScoreRepository';
import { BookSourceRepository } from '../data/BookSourceRepository';
import { BookVoiceBindingRepository } from '../data/CastRepository';
import { BookmarkListSettingsRepository } from '../data/BookmarkListSettings';
import { BookshelfLayoutRepository } from '../data/BookshelfLayoutRepository';
import { CacheSettingsRepository } from '../data/CacheSettingsRepository';
import { CacheStatsRepository } from '../data/CacheStatsRepository';
import { CastCharacterRepository } from '../data/CastRepository';
import { ChangeSourceSettingsRepository } from '../data/ChangeSourceSettingsRepository';
import { CheckSourceSettingsRepository } from '../data/CheckSourceSettingsRepository';
import { ChapterRoleAssignmentRepository } from '../data/CastRepository';
import { ChapterSpeechRepository } from '../data/ChapterSpeechRepository';
import { CloudTtsEngineRepository } from '../data/CloudTtsEngineRepository';
import { CoverAlbumRepository } from '../data/CoverAlbumRepository';
import { CoverRuleRepository } from '../data/CoverRuleRepository';
import { CoverSettingsRepository } from '../data/CoverSettingsRepository';
import { CrashLogRepository } from '../data/CrashLogRepository';
import { DownloadCacheSettingsRepository } from '../data/DownloadCacheSettingsRepository';
import { DictRuleRepository } from '../data/DictRuleRepository';
import { EpubRepository } from '../data/EpubRepository';
import { ExploreLayoutSettingsRepository } from '../data/ExploreLayoutSettings';
import { HighlightTagRuleRepository } from '../data/HighlightTagRuleRepository';
import { HomeDashboardSettingsRepository } from '../data/HomeDashboardSettingsRepository';
import { HomepageSettingsRepository } from '../data/HomepageSettingsRepository';
import { HomepageCustomSetRepository } from '../data/HomepageCustomSetRepository';
import { HomepageModuleRepository } from '../data/HomepageModuleRepository';
import { HttpTtsRepository } from '../data/HttpTtsRepository';
import { ImportBookSettingsRepository } from '../data/ImportBookSettingsRepository';
import { HttpTtsSelectionRepository } from '../data/HttpTtsSelectionRepository';
import { KeyboardAssistRepository } from '../data/KeyboardAssistRepository';
import { LabSettingsRepository } from '../data/LabSettingsRepository';
import { LocalPreferencesRepository } from '../data/LocalPreferencesRepository';
import { MangaSettingsRepository } from '../data/MangaSettingsRepository';
import { MobiRepository } from '../data/mobi/MobiRepository';
import { OnboardingRepository } from '../data/OnboardingRepository';
import { OtherSettingsRepository } from '../data/OtherSettingsRepository';
import { PdfRepository } from '../data/PdfRepository';
import { PrivateAccessRepository } from '../data/PrivateAccessRepository';
import { ReadAloudAudioRepository } from '../data/ReadAloudAudioRepository';
import { ReadAloudEngineSelectionRepository } from '../data/ReadAloudEngineSelectionRepository';
import { ReadAloudSettingsRepository } from '../data/ReadAloudSettingsRepository';
import { ReadAloudVoiceRepository } from '../data/ReadAloudVoiceRepository';
import { ReadRecordRepository } from '../data/ReadRecordRepository';
import { TranslationSettingsRepository } from '../data/TranslationSettingsRepository';
import { ReaderBackgroundImageRepository } from '../data/ReaderBackgroundImageRepository';
import { ReaderBookmarkBadgeRepository } from '../data/ReaderBookmarkBadgeRepository';
import { ReaderBookmarkRepository } from '../data/ReaderBookmarkRepository';
import { ReaderFontRepository } from '../data/ReaderFontRepository';
import { ReaderHighlightRuleRepository } from '../data/ReaderHighlightRuleRepository';
import { ReaderMarkingRepository } from '../data/ReaderMarkingRepository';
import { ReaderMoreActionsRepository } from '../data/ReaderMoreActionsRepository';
import { ReaderSearchHistoryRepository } from '../data/ReaderSearchHistoryRepository';
import { ReaderSettingsRepository } from '../data/ReaderSettingsRepository';
import { RegexCastRepository } from '../data/RegexCastRepository';
import { RemoteBookRepository } from '../data/RemoteBookRepository';
import { ReplaceRuleRepository } from '../data/ReplaceRuleRepository';
import { RssArticleRepository } from '../data/RssArticleRepository';
import { RssReadRecordRepository } from '../data/RssReadRecordRepository';
import { RssSourceRepository } from '../data/RssSourceRepository';
import { RssStarRepository } from '../data/RssStarRepository';
import { RuleSubRepository } from '../data/RuleSubRepository';
import { SearchBookRepository } from '../data/SearchBookRepository';
import { SearchKeywordRepository } from '../data/SearchKeywordRepository';
import { ServerRepository } from '../data/ServerRepository';
import { TagGroupRuleRepository } from '../data/TagGroupRuleRepository';
import { ThemePackageRepository } from '../data/ThemePackageRepository';
import { ThemeSettingsRepository } from '../data/ThemeSettingsRepository';
import { TxtTocRuleRepository } from '../data/TxtTocRuleRepository';
import { UmdRepository } from '../data/UmdRepository';
import { VoiceEffectRepository } from '../data/VoiceEffectRepository';
import { VoicePoolRepository } from '../data/VoicePoolRepository';

// ---- 网关实现（对齐上游 Koin 的 single<XxxGateway>） ----
import { AiArtifactGatewayImpl } from './gateway/AiArtifactGatewayImpl';
import { AiArtifactGateway } from '../domain/gateway/AiArtifactGateway';
import { AiChatGatewayImpl } from './gateway/AiChatGatewayImpl';
import { AiChatGateway } from '../domain/gateway/AiChatGateway';
import { AiMemoryGatewayImpl } from './gateway/AiMemoryGatewayImpl';
import { AiMemoryGateway } from '../domain/gateway/AiMemoryGateway';
import { AiPromptPresetGatewayImpl } from './gateway/AiPromptPresetGatewayImpl';
import { AiPromptPresetGateway } from '../domain/gateway/AiPromptPresetGateway';
import { AiToolGatewayImpl } from './gateway/AiToolGatewayImpl';
import { AiToolGateway } from '../domain/gateway/AiToolGateway';
import { AppLocaleGatewayImpl } from './gateway/AppLocaleGatewayImpl';
import { AppLocaleGateway } from '../domain/gateway/AppLocaleGateway';
import { AppShellSettingsGatewayImpl } from './gateway/AppShellSettingsGatewayImpl';
import { AppShellSettingsGateway } from '../domain/gateway/AppShellSettingsGateway';
import { AppStartupGatewayImpl } from './gateway/AppStartupGatewayImpl';
import { AppStartupGateway } from '../domain/gateway/AppStartupGateway';
import { BackupSettingsGatewayImpl } from './gateway/BackupSettingsGatewayImpl';
import { BackupSettingsGateway } from '../domain/gateway/BackupSettingsGateway';
import { BookCacheCleanupGatewayImpl } from './gateway/BookCacheCleanupGatewayImpl';
import { BookCacheCleanupGateway } from '../domain/gateway/BookCacheCleanupGateway';
import { BookContentProcessGatewayImpl } from './gateway/BookContentProcessGatewayImpl';
import { BookContentProcessGateway } from '../domain/gateway/BookContentProcessGateway';
import { BookExportSettingsGatewayImpl } from './gateway/BookExportSettingsGatewayImpl';
import { BookExportSettingsGateway } from '../domain/gateway/BookExportSettingsGateway';
import { BookGroupMutationGatewayImpl } from './gateway/BookGroupMutationGatewayImpl';
import { BookGroupMutationGateway } from '../domain/gateway/BookGroupMutationGateway';
import { BookKnowledgeGatewayImpl } from './gateway/BookKnowledgeGatewayImpl';
import { BookKnowledgeGateway } from '../domain/gateway/BookKnowledgeGateway';
import { BookMarkingGatewayImpl } from './gateway/BookMarkingGatewayImpl';
import { BookMarkingGateway } from '../domain/gateway/BookMarkingGateway';
import { BookSourceCallbackGatewayImpl } from './gateway/BookSourceCallbackGatewayImpl';
import { BookSourceCallbackGateway } from '../domain/gateway/BookSourceCallbackGateway';
import { BookSourceCheckGatewayImpl } from './gateway/BookSourceCheckGatewayImpl';
import { BookSourceCheckGateway } from '../domain/gateway/BookSourceCheckGateway';
import { ChangeSourceSettingsGatewayImpl } from './gateway/ChangeSourceSettingsGatewayImpl';
import { ChangeSourceSettingsGateway } from '../domain/gateway/ChangeSourceSettingsGateway';
import { ChapterSpeechGatewayImpl } from './gateway/ChapterSpeechGatewayImpl';
import { ChapterSpeechGateway } from '../domain/gateway/ChapterSpeechGateway';
import { CheckSourceSettingsGatewayImpl } from './gateway/CheckSourceSettingsGatewayImpl';
import { CheckSourceSettingsGateway } from '../domain/gateway/CheckSourceSettingsGateway';
import { CloudTtsEngineGatewayImpl } from './gateway/CloudTtsEngineGatewayImpl';
import { CloudTtsEngineGateway } from '../domain/gateway/CloudTtsEngineGateway';
import { CoverSettingsGatewayImpl } from './gateway/CoverSettingsGatewayImpl';
import { CoverSettingsGateway } from '../domain/gateway/CoverSettingsGateway';
import { DatabaseMaintenanceGatewayImpl } from './gateway/DatabaseMaintenanceGatewayImpl';
import { DatabaseMaintenanceGateway } from '../domain/gateway/DatabaseMaintenanceGateway';
import { DownloadCacheSettingsGatewayImpl } from './gateway/DownloadCacheSettingsGatewayImpl';
import { DownloadCacheSettingsGateway } from '../domain/gateway/DownloadCacheSettingsGateway';
import { HomeDashboardGatewayImpl } from './gateway/HomeDashboardGatewayImpl';
import { HomeDashboardGateway } from '../domain/gateway/HomeDashboardGateway';
import { HomepageModulesGatewayImpl } from './gateway/HomepageModulesGatewayImpl';
import { HomepageModulesGateway } from '../domain/gateway/HomepageModulesGateway';
import { HomepageSettingsGatewayImpl } from './gateway/HomepageSettingsGatewayImpl';
import { HomepageSettingsGateway } from '../domain/gateway/HomepageSettingsGateway';
import { HttpTtsEngineGatewayImpl } from './gateway/HttpTtsEngineGatewayImpl';
import { HttpTtsEngineGateway } from '../domain/gateway/HttpTtsEngineGateway';
import { ImportBookSettingsGatewayImpl } from './gateway/ImportBookSettingsGatewayImpl';
import { ImportBookSettingsGateway } from '../domain/gateway/ImportBookSettingsGateway';
import { LabSettingsGatewayImpl } from './gateway/LabSettingsGatewayImpl';
import { LabSettingsGateway } from '../domain/gateway/LabSettingsGateway';
import { LocalBookGatewayImpl } from './gateway/LocalBookGatewayImpl';
import { LocalBookGateway } from '../domain/gateway/LocalBookGateway';
import { MangaSettingsGatewayImpl } from './gateway/MangaSettingsGatewayImpl';
import { MangaSettingsGateway } from '../domain/gateway/MangaSettingsGateway';
import { OtherSettingsGatewayImpl } from './gateway/OtherSettingsGatewayImpl';
import { OtherSettingsGateway } from '../domain/gateway/OtherSettingsGateway';
import { PrivateAccessGatewayImpl } from './gateway/PrivateAccessGatewayImpl';
import { PrivateAccessGateway } from '../domain/gateway/PrivateAccessGateway';
import { ReadingProgressGatewayImpl } from './gateway/ReadingProgressGatewayImpl';
import { ReadingProgressGateway } from '../domain/gateway/ReadingProgressGateway';
import { TranslationSettingsGatewayImpl } from './gateway/TranslationSettingsGatewayImpl';
import { TranslationSettingsGateway } from '../domain/gateway/TranslationSettingsGateway';


export class AppContainer {
  private static instance: AppContainer | undefined = undefined;

  /** 取全局唯一容器。 */
  static shared(): AppContainer {
    if (AppContainer.instance === undefined) {
      AppContainer.instance = new AppContainer();
    }
    return AppContainer.instance;
  }

  /** 清空缓存，供测试注入替身。 */
  static reset(): void {
    AppContainer.instance = undefined;
  }

  private aiRepo: AiRepository | undefined = undefined;

  get ai(): AiRepository {
    if (this.aiRepo === undefined) {
      this.aiRepo = new AiRepository();
    }
    return this.aiRepo;
  }

  private aiProfileRepo: AiProfileRepository | undefined = undefined;

  get aiProfile(): AiProfileRepository {
    if (this.aiProfileRepo === undefined) {
      this.aiProfileRepo = new AiProfileRepository(this.ai);
    }
    return this.aiProfileRepo;
  }

  private aiChatRepo: AiChatRepository | undefined = undefined;

  get aiChat(): AiChatRepository {
    if (this.aiChatRepo === undefined) {
      this.aiChatRepo = new AiChatRepository(this.ai);
    }
    return this.aiChatRepo;
  }

  private privateAccessRepo: PrivateAccessRepository | undefined = undefined;

  get privateAccess(): PrivateAccessRepository {
    if (this.privateAccessRepo === undefined) {
      this.privateAccessRepo = new PrivateAccessRepository();
    }
    return this.privateAccessRepo;
  }

  private epubRepo: EpubRepository | undefined = undefined;

  get epub(): EpubRepository {
    if (this.epubRepo === undefined) {
      this.epubRepo = new EpubRepository();
    }
    return this.epubRepo;
  }

  private pdfRepo: PdfRepository | undefined = undefined;

  get pdf(): PdfRepository {
    if (this.pdfRepo === undefined) {
      this.pdfRepo = new PdfRepository();
    }
    return this.pdfRepo;
  }

  private mobiRepo: MobiRepository | undefined = undefined;

  get mobi(): MobiRepository {
    if (this.mobiRepo === undefined) {
      this.mobiRepo = new MobiRepository();
    }
    return this.mobiRepo;
  }

  private umdRepo: UmdRepository | undefined = undefined;

  get umd(): UmdRepository {
    if (this.umdRepo === undefined) {
      this.umdRepo = new UmdRepository();
    }
    return this.umdRepo;
  }

  private txtTocRuleRepo: TxtTocRuleRepository | undefined = undefined;

  get txtTocRule(): TxtTocRuleRepository {
    if (this.txtTocRuleRepo === undefined) {
      this.txtTocRuleRepo = new TxtTocRuleRepository();
    }
    return this.txtTocRuleRepo;
  }

  private bookGroupRepo: BookGroupRepository | undefined = undefined;

  get bookGroup(): BookGroupRepository {
    if (this.bookGroupRepo === undefined) {
      this.bookGroupRepo = new BookGroupRepository();
    }
    return this.bookGroupRepo;
  }

  private cacheSettingsRepo: CacheSettingsRepository | undefined = undefined;

  get cacheSettings(): CacheSettingsRepository {
    if (this.cacheSettingsRepo === undefined) {
      this.cacheSettingsRepo = new CacheSettingsRepository();
    }
    return this.cacheSettingsRepo;
  }

  private replaceRuleRepo: ReplaceRuleRepository | undefined = undefined;

  get replaceRule(): ReplaceRuleRepository {
    if (this.replaceRuleRepo === undefined) {
      this.replaceRuleRepo = new ReplaceRuleRepository();
    }
    return this.replaceRuleRepo;
  }

  private bookContentProcessRepo: BookContentProcessRepository | undefined = undefined;

  get bookContentProcess(): BookContentProcessRepository {
    if (this.bookContentProcessRepo === undefined) {
      this.bookContentProcessRepo = new BookContentProcessRepository();
    }
    return this.bookContentProcessRepo;
  }

  private bookRepo: BookRepository | undefined = undefined;

  get book(): BookRepository {
    if (this.bookRepo === undefined) {
      this.bookRepo = new BookRepository(this.epub, this.pdf, this.mobi, this.umd, this.txtTocRule, this.bookGroup, this.cacheSettings, this.replaceRule, this.bookContentProcess);
    }
    return this.bookRepo;
  }

  private readerBookmarkRepo: ReaderBookmarkRepository | undefined = undefined;

  get readerBookmark(): ReaderBookmarkRepository {
    if (this.readerBookmarkRepo === undefined) {
      this.readerBookmarkRepo = new ReaderBookmarkRepository(this.book);
    }
    return this.readerBookmarkRepo;
  }

  private localPreferencesRepo: LocalPreferencesRepository | undefined = undefined;

  get localPreferences(): LocalPreferencesRepository {
    if (this.localPreferencesRepo === undefined) {
      this.localPreferencesRepo = new LocalPreferencesRepository();
    }
    return this.localPreferencesRepo;
  }

  private mangaSettingsRepo: MangaSettingsRepository | undefined = undefined;

  get mangaSettings(): MangaSettingsRepository {
    if (this.mangaSettingsRepo === undefined) {
      this.mangaSettingsRepo = new MangaSettingsRepository();
    }
    return this.mangaSettingsRepo;
  }

  private readRecordRepo: ReadRecordRepository | undefined = undefined;

  get readRecord(): ReadRecordRepository {
    if (this.readRecordRepo === undefined) {
      this.readRecordRepo = new ReadRecordRepository(this.localPreferences);
    }
    return this.readRecordRepo;
  }

  private translationSettingsRepo: TranslationSettingsRepository | undefined = undefined;

  get translationSettings(): TranslationSettingsRepository {
    if (this.translationSettingsRepo === undefined) {
      this.translationSettingsRepo = new TranslationSettingsRepository();
    }
    return this.translationSettingsRepo;
  }

  private bookKnowledgeRepo: BookKnowledgeRepository | undefined = undefined;

  get bookKnowledge(): BookKnowledgeRepository {
    if (this.bookKnowledgeRepo === undefined) {
      this.bookKnowledgeRepo = new BookKnowledgeRepository();
    }
    return this.bookKnowledgeRepo;
  }

  private aiToolRepo: AiToolRepository | undefined = undefined;

  get aiTool(): AiToolRepository {
    if (this.aiToolRepo === undefined) {
      this.aiToolRepo = new AiToolRepository(this.privateAccess, this.book, this.bookGroup, this.readerBookmark, this.readRecord, this.ai, this.bookKnowledge);
    }
    return this.aiToolRepo;
  }

  private themeSettingsRepo: ThemeSettingsRepository | undefined = undefined;

  get themeSettings(): ThemeSettingsRepository {
    if (this.themeSettingsRepo === undefined) {
      this.themeSettingsRepo = new ThemeSettingsRepository();
    }
    return this.themeSettingsRepo;
  }

  private bookSourceRepo: BookSourceRepository | undefined = undefined;

  get bookSource(): BookSourceRepository {
    if (this.bookSourceRepo === undefined) {
      this.bookSourceRepo = new BookSourceRepository();
    }
    return this.bookSourceRepo;
  }

  private rssSourceRepo: RssSourceRepository | undefined = undefined;

  get rssSource(): RssSourceRepository {
    if (this.rssSourceRepo === undefined) {
      this.rssSourceRepo = new RssSourceRepository();
    }
    return this.rssSourceRepo;
  }

  private rssStarRepo: RssStarRepository | undefined = undefined;

  get rssStar(): RssStarRepository {
    if (this.rssStarRepo === undefined) {
      this.rssStarRepo = new RssStarRepository();
    }
    return this.rssStarRepo;
  }

  private ruleSubRepo: RuleSubRepository | undefined = undefined;

  get ruleSub(): RuleSubRepository {
    if (this.ruleSubRepo === undefined) {
      this.ruleSubRepo = new RuleSubRepository();
    }
    return this.ruleSubRepo;
  }

  private serverRepo: ServerRepository | undefined = undefined;

  get server(): ServerRepository {
    if (this.serverRepo === undefined) {
      this.serverRepo = new ServerRepository();
    }
    return this.serverRepo;
  }

  private keyboardAssistRepo: KeyboardAssistRepository | undefined = undefined;

  get keyboardAssist(): KeyboardAssistRepository {
    if (this.keyboardAssistRepo === undefined) {
      this.keyboardAssistRepo = new KeyboardAssistRepository();
    }
    return this.keyboardAssistRepo;
  }

  private coverSettingsRepo: CoverSettingsRepository | undefined = undefined;

  get coverSettings(): CoverSettingsRepository {
    if (this.coverSettingsRepo === undefined) {
      this.coverSettingsRepo = new CoverSettingsRepository();
    }
    return this.coverSettingsRepo;
  }

  private readerHighlightRuleRepo: ReaderHighlightRuleRepository | undefined = undefined;

  get readerHighlightRule(): ReaderHighlightRuleRepository {
    if (this.readerHighlightRuleRepo === undefined) {
      this.readerHighlightRuleRepo = new ReaderHighlightRuleRepository();
    }
    return this.readerHighlightRuleRepo;
  }

  private dictRuleRepo: DictRuleRepository | undefined = undefined;

  get dictRule(): DictRuleRepository {
    if (this.dictRuleRepo === undefined) {
      this.dictRuleRepo = new DictRuleRepository();
    }
    return this.dictRuleRepo;
  }

  private homepageModuleRepo: HomepageModuleRepository | undefined = undefined;

  get homepageModule(): HomepageModuleRepository {
    if (this.homepageModuleRepo === undefined) {
      this.homepageModuleRepo = new HomepageModuleRepository();
    }
    return this.homepageModuleRepo;
  }

  private homepageCustomSetRepo: HomepageCustomSetRepository | undefined = undefined;

  get homepageCustomSet(): HomepageCustomSetRepository {
    if (this.homepageCustomSetRepo === undefined) {
      this.homepageCustomSetRepo = new HomepageCustomSetRepository();
    }
    return this.homepageCustomSetRepo;
  }

  private highlightTagRuleRepo: HighlightTagRuleRepository | undefined = undefined;

  get highlightTagRule(): HighlightTagRuleRepository {
    if (this.highlightTagRuleRepo === undefined) {
      this.highlightTagRuleRepo = new HighlightTagRuleRepository();
    }
    return this.highlightTagRuleRepo;
  }

  private tagGroupRuleRepo: TagGroupRuleRepository | undefined = undefined;

  get tagGroupRule(): TagGroupRuleRepository {
    if (this.tagGroupRuleRepo === undefined) {
      this.tagGroupRuleRepo = new TagGroupRuleRepository();
    }
    return this.tagGroupRuleRepo;
  }

  private readerMarkingRepo: ReaderMarkingRepository | undefined = undefined;

  get readerMarking(): ReaderMarkingRepository {
    if (this.readerMarkingRepo === undefined) {
      this.readerMarkingRepo = new ReaderMarkingRepository(this.book);
    }
    return this.readerMarkingRepo;
  }

  private searchKeywordRepo: SearchKeywordRepository | undefined = undefined;

  get searchKeyword(): SearchKeywordRepository {
    if (this.searchKeywordRepo === undefined) {
      this.searchKeywordRepo = new SearchKeywordRepository();
    }
    return this.searchKeywordRepo;
  }

  private coverRuleRepo: CoverRuleRepository | undefined = undefined;

  get coverRule(): CoverRuleRepository {
    if (this.coverRuleRepo === undefined) {
      this.coverRuleRepo = new CoverRuleRepository();
    }
    return this.coverRuleRepo;
  }

  private appLocaleRepo: AppLocaleRepository | undefined = undefined;

  get appLocale(): AppLocaleRepository {
    if (this.appLocaleRepo === undefined) {
      this.appLocaleRepo = new AppLocaleRepository();
    }
    return this.appLocaleRepo;
  }

  private appShellSettingsRepo: AppShellSettingsRepository | undefined = undefined;

  get appShellSettings(): AppShellSettingsRepository {
    if (this.appShellSettingsRepo === undefined) {
      this.appShellSettingsRepo = new AppShellSettingsRepository();
    }
    return this.appShellSettingsRepo;
  }

  private readAloudSettingsRepo: ReadAloudSettingsRepository | undefined = undefined;

  get readAloudSettings(): ReadAloudSettingsRepository {
    if (this.readAloudSettingsRepo === undefined) {
      this.readAloudSettingsRepo = new ReadAloudSettingsRepository();
    }
    return this.readAloudSettingsRepo;
  }

  private httpTtsRepo: HttpTtsRepository | undefined = undefined;

  get httpTts(): HttpTtsRepository {
    if (this.httpTtsRepo === undefined) {
      this.httpTtsRepo = new HttpTtsRepository();
    }
    return this.httpTtsRepo;
  }

  private importBookSettingsRepo: ImportBookSettingsRepository | undefined = undefined;

  get importBookSettings(): ImportBookSettingsRepository {
    if (this.importBookSettingsRepo === undefined) {
      this.importBookSettingsRepo = new ImportBookSettingsRepository();
    }
    return this.importBookSettingsRepo;
  }

  private readAloudVoiceRepo: ReadAloudVoiceRepository | undefined = undefined;

  get readAloudVoice(): ReadAloudVoiceRepository {
    if (this.readAloudVoiceRepo === undefined) {
      this.readAloudVoiceRepo = new ReadAloudVoiceRepository();
    }
    return this.readAloudVoiceRepo;
  }

  private readerSettingsRepo: ReaderSettingsRepository | undefined = undefined;

  get readerSettings(): ReaderSettingsRepository {
    if (this.readerSettingsRepo === undefined) {
      this.readerSettingsRepo = new ReaderSettingsRepository();
    }
    return this.readerSettingsRepo;
  }

  private bookshelfLayoutRepo: BookshelfLayoutRepository | undefined = undefined;

  get bookshelfLayout(): BookshelfLayoutRepository {
    if (this.bookshelfLayoutRepo === undefined) {
      this.bookshelfLayoutRepo = new BookshelfLayoutRepository();
    }
    return this.bookshelfLayoutRepo;
  }

  private backupRepo: BackupRepository | undefined = undefined;

  get backup(): BackupRepository {
    if (this.backupRepo === undefined) {
      this.backupRepo = new BackupRepository(this.themeSettings, this.bookGroup, this.book, this.bookSource, this.rssSource, this.rssStar, this.ruleSub, this.server, this.keyboardAssist, this.coverSettings, this.privateAccess, this.replaceRule, this.txtTocRule, this.readerHighlightRule, this.dictRule, this.homepageModule, this.homepageCustomSet, this.highlightTagRule, this.tagGroupRule, this.readerBookmark, this.readerMarking, this.searchKeyword, this.readRecord, this.coverRule, this.appLocale, this.readAloudSettings, this.httpTts, this.readAloudVoice, this.epub, this.readerSettings, this.bookshelfLayout);
    }
    return this.backupRepo;
  }

  private backupSettingsRepo: BackupSettingsRepository | undefined = undefined;

  get backupSettings(): BackupSettingsRepository {
    if (this.backupSettingsRepo === undefined) {
      this.backupSettingsRepo = new BackupSettingsRepository();
    }
    return this.backupSettingsRepo;
  }

  private bgmPoolRepo: BgmPoolRepository | undefined = undefined;

  get bgmPool(): BgmPoolRepository {
    if (this.bgmPoolRepo === undefined) {
      this.bgmPoolRepo = new BgmPoolRepository();
    }
    return this.bgmPoolRepo;
  }

  private bookInfoSettingsRepo: BookInfoSettingsRepository | undefined = undefined;

  get bookInfoSettings(): BookInfoSettingsRepository {
    if (this.bookInfoSettingsRepo === undefined) {
      this.bookInfoSettingsRepo = new BookInfoSettingsRepository();
    }
    return this.bookInfoSettingsRepo;
  }

  private bookScoreRepo: BookScoreRepository | undefined = undefined;

  get bookScore(): BookScoreRepository {
    if (this.bookScoreRepo === undefined) {
      this.bookScoreRepo = new BookScoreRepository(this.localPreferences);
    }
    return this.bookScoreRepo;
  }

  private bookmarkListSettingsRepo: BookmarkListSettingsRepository | undefined = undefined;

  get bookmarkListSettings(): BookmarkListSettingsRepository {
    if (this.bookmarkListSettingsRepo === undefined) {
      this.bookmarkListSettingsRepo = new BookmarkListSettingsRepository();
    }
    return this.bookmarkListSettingsRepo;
  }

  private cacheStatsRepo: CacheStatsRepository | undefined = undefined;

  get cacheStats(): CacheStatsRepository {
    if (this.cacheStatsRepo === undefined) {
      this.cacheStatsRepo = new CacheStatsRepository();
    }
    return this.cacheStatsRepo;
  }

  private chapterRoleAssignmentRepo: ChapterRoleAssignmentRepository | undefined = undefined;

  get chapterRoleAssignment(): ChapterRoleAssignmentRepository {
    if (this.chapterRoleAssignmentRepo === undefined) {
      this.chapterRoleAssignmentRepo = new ChapterRoleAssignmentRepository();
    }
    return this.chapterRoleAssignmentRepo;
  }

  private castCharacterRepo: CastCharacterRepository | undefined = undefined;

  get castCharacter(): CastCharacterRepository {
    if (this.castCharacterRepo === undefined) {
      this.castCharacterRepo = new CastCharacterRepository();
    }
    return this.castCharacterRepo;
  }

  private bgmSceneRepo: BgmSceneRepository | undefined = undefined;

  get bgmScene(): BgmSceneRepository {
    if (this.bgmSceneRepo === undefined) {
      this.bgmSceneRepo = new BgmSceneRepository();
    }
    return this.bgmSceneRepo;
  }

  private bookVoiceBindingRepo: BookVoiceBindingRepository | undefined = undefined;

  get bookVoiceBinding(): BookVoiceBindingRepository {
    if (this.bookVoiceBindingRepo === undefined) {
      this.bookVoiceBindingRepo = new BookVoiceBindingRepository(this.bookKnowledge);
    }
    return this.bookVoiceBindingRepo;
  }

  private changeSourceSettingsRepo: ChangeSourceSettingsRepository | undefined = undefined;

  get changeSourceSettings(): ChangeSourceSettingsRepository {
    if (this.changeSourceSettingsRepo === undefined) {
      this.changeSourceSettingsRepo = new ChangeSourceSettingsRepository(this.localPreferences);
    }
    return this.changeSourceSettingsRepo;
  }

  private checkSourceSettingsRepo: CheckSourceSettingsRepository | undefined = undefined;

  get checkSourceSettings(): CheckSourceSettingsRepository {
    if (this.checkSourceSettingsRepo === undefined) {
      this.checkSourceSettingsRepo = new CheckSourceSettingsRepository();
    }
    return this.checkSourceSettingsRepo;
  }

  private chapterSpeechRepo: ChapterSpeechRepository | undefined = undefined;

  get chapterSpeech(): ChapterSpeechRepository {
    if (this.chapterSpeechRepo === undefined) {
      this.chapterSpeechRepo = new ChapterSpeechRepository();
    }
    return this.chapterSpeechRepo;
  }

  private cloudTtsEngineRepo: CloudTtsEngineRepository | undefined = undefined;

  get cloudTtsEngine(): CloudTtsEngineRepository {
    if (this.cloudTtsEngineRepo === undefined) {
      this.cloudTtsEngineRepo = new CloudTtsEngineRepository();
    }
    return this.cloudTtsEngineRepo;
  }

  private coverAlbumRepo: CoverAlbumRepository | undefined = undefined;

  get coverAlbum(): CoverAlbumRepository {
    if (this.coverAlbumRepo === undefined) {
      this.coverAlbumRepo = new CoverAlbumRepository();
    }
    return this.coverAlbumRepo;
  }

  private crashLogRepo: CrashLogRepository | undefined = undefined;

  get crashLog(): CrashLogRepository {
    if (this.crashLogRepo === undefined) {
      this.crashLogRepo = new CrashLogRepository();
    }
    return this.crashLogRepo;
  }

  private downloadCacheSettingsRepo: DownloadCacheSettingsRepository | undefined = undefined;

  get downloadCacheSettings(): DownloadCacheSettingsRepository {
    if (this.downloadCacheSettingsRepo === undefined) {
      this.downloadCacheSettingsRepo = new DownloadCacheSettingsRepository();
    }
    return this.downloadCacheSettingsRepo;
  }

  private exploreLayoutSettingsRepo: ExploreLayoutSettingsRepository | undefined = undefined;

  get exploreLayoutSettings(): ExploreLayoutSettingsRepository {
    if (this.exploreLayoutSettingsRepo === undefined) {
      this.exploreLayoutSettingsRepo = new ExploreLayoutSettingsRepository(this.localPreferences);
    }
    return this.exploreLayoutSettingsRepo;
  }

  private homeDashboardSettingsRepo: HomeDashboardSettingsRepository | undefined = undefined;

  get homeDashboardSettings(): HomeDashboardSettingsRepository {
    if (this.homeDashboardSettingsRepo === undefined) {
      this.homeDashboardSettingsRepo = new HomeDashboardSettingsRepository(this.localPreferences);
    }
    return this.homeDashboardSettingsRepo;
  }

  private homepageSettingsRepo: HomepageSettingsRepository | undefined = undefined;

  get homepageSettings(): HomepageSettingsRepository {
    if (this.homepageSettingsRepo === undefined) {
      this.homepageSettingsRepo = new HomepageSettingsRepository();
    }
    return this.homepageSettingsRepo;
  }

  private httpTtsSelectionRepo: HttpTtsSelectionRepository | undefined = undefined;

  get httpTtsSelection(): HttpTtsSelectionRepository {
    if (this.httpTtsSelectionRepo === undefined) {
      this.httpTtsSelectionRepo = new HttpTtsSelectionRepository();
    }
    return this.httpTtsSelectionRepo;
  }

  private labSettingsRepo: LabSettingsRepository | undefined = undefined;

  get labSettings(): LabSettingsRepository {
    if (this.labSettingsRepo === undefined) {
      this.labSettingsRepo = new LabSettingsRepository();
    }
    return this.labSettingsRepo;
  }

  private onboardingRepo: OnboardingRepository | undefined = undefined;

  get onboarding(): OnboardingRepository {
    if (this.onboardingRepo === undefined) {
      this.onboardingRepo = new OnboardingRepository();
    }
    return this.onboardingRepo;
  }

  private otherSettingsRepo: OtherSettingsRepository | undefined = undefined;

  get otherSettings(): OtherSettingsRepository {
    if (this.otherSettingsRepo === undefined) {
      this.otherSettingsRepo = new OtherSettingsRepository();
    }
    return this.otherSettingsRepo;
  }

  private readAloudAudioRepo: ReadAloudAudioRepository | undefined = undefined;

  get readAloudAudio(): ReadAloudAudioRepository {
    if (this.readAloudAudioRepo === undefined) {
      this.readAloudAudioRepo = new ReadAloudAudioRepository(this.book);
    }
    return this.readAloudAudioRepo;
  }

  private readAloudEngineSelectionRepo: ReadAloudEngineSelectionRepository | undefined = undefined;

  get readAloudEngineSelection(): ReadAloudEngineSelectionRepository {
    if (this.readAloudEngineSelectionRepo === undefined) {
      this.readAloudEngineSelectionRepo = new ReadAloudEngineSelectionRepository();
    }
    return this.readAloudEngineSelectionRepo;
  }

  private readerBackgroundImageRepo: ReaderBackgroundImageRepository | undefined = undefined;

  get readerBackgroundImage(): ReaderBackgroundImageRepository {
    if (this.readerBackgroundImageRepo === undefined) {
      this.readerBackgroundImageRepo = new ReaderBackgroundImageRepository();
    }
    return this.readerBackgroundImageRepo;
  }

  private readerBookmarkBadgeRepo: ReaderBookmarkBadgeRepository | undefined = undefined;

  get readerBookmarkBadge(): ReaderBookmarkBadgeRepository {
    if (this.readerBookmarkBadgeRepo === undefined) {
      this.readerBookmarkBadgeRepo = new ReaderBookmarkBadgeRepository();
    }
    return this.readerBookmarkBadgeRepo;
  }

  private readerFontRepo: ReaderFontRepository | undefined = undefined;

  get readerFont(): ReaderFontRepository {
    if (this.readerFontRepo === undefined) {
      this.readerFontRepo = new ReaderFontRepository();
    }
    return this.readerFontRepo;
  }

  private readerMoreActionsRepo: ReaderMoreActionsRepository | undefined = undefined;

  get readerMoreActions(): ReaderMoreActionsRepository {
    if (this.readerMoreActionsRepo === undefined) {
      this.readerMoreActionsRepo = new ReaderMoreActionsRepository();
    }
    return this.readerMoreActionsRepo;
  }

  private readerSearchHistoryRepo: ReaderSearchHistoryRepository | undefined = undefined;

  get readerSearchHistory(): ReaderSearchHistoryRepository {
    if (this.readerSearchHistoryRepo === undefined) {
      this.readerSearchHistoryRepo = new ReaderSearchHistoryRepository();
    }
    return this.readerSearchHistoryRepo;
  }

  private regexCastRepo: RegexCastRepository | undefined = undefined;

  get regexCast(): RegexCastRepository {
    if (this.regexCastRepo === undefined) {
      this.regexCastRepo = new RegexCastRepository();
    }
    return this.regexCastRepo;
  }

  private remoteBookRepo: RemoteBookRepository | undefined = undefined;

  get remoteBook(): RemoteBookRepository {
    if (this.remoteBookRepo === undefined) {
      this.remoteBookRepo = new RemoteBookRepository(this.server, this.book);
    }
    return this.remoteBookRepo;
  }

  private rssArticleRepo: RssArticleRepository | undefined = undefined;

  get rssArticle(): RssArticleRepository {
    if (this.rssArticleRepo === undefined) {
      this.rssArticleRepo = new RssArticleRepository();
    }
    return this.rssArticleRepo;
  }

  private rssReadRecordRepo: RssReadRecordRepository | undefined = undefined;

  get rssReadRecord(): RssReadRecordRepository {
    if (this.rssReadRecordRepo === undefined) {
      this.rssReadRecordRepo = new RssReadRecordRepository();
    }
    return this.rssReadRecordRepo;
  }

  private searchBookRepo: SearchBookRepository | undefined = undefined;

  get searchBook(): SearchBookRepository {
    if (this.searchBookRepo === undefined) {
      this.searchBookRepo = new SearchBookRepository();
    }
    return this.searchBookRepo;
  }

  private themePackageRepo: ThemePackageRepository | undefined = undefined;

  get themePackage(): ThemePackageRepository {
    if (this.themePackageRepo === undefined) {
      this.themePackageRepo = new ThemePackageRepository();
    }
    return this.themePackageRepo;
  }

  private voiceEffectRepo: VoiceEffectRepository | undefined = undefined;

  get voiceEffect(): VoiceEffectRepository {
    if (this.voiceEffectRepo === undefined) {
      this.voiceEffectRepo = new VoiceEffectRepository();
    }
    return this.voiceEffectRepo;
  }

  private voicePoolRepo: VoicePoolRepository | undefined = undefined;

  get voicePool(): VoicePoolRepository {
    if (this.voicePoolRepo === undefined) {
      this.voicePoolRepo = new VoicePoolRepository();
    }
    return this.voicePoolRepo;
  }

  /** 清空全部实例缓存（`shared()` 保留）。 */

  // ---- 网关 getter（对齐上游 Koin 的 single<XxxGateway>） ----
  private aiArtifactGatewayInstance: AiArtifactGateway | undefined = undefined;

  get aiArtifactGateway(): AiArtifactGateway {
    if (this.aiArtifactGatewayInstance === undefined) {
      this.aiArtifactGatewayInstance = new AiArtifactGatewayImpl();
    }
    return this.aiArtifactGatewayInstance;
  }

  private aiChatGatewayInstance: AiChatGateway | undefined = undefined;

  get aiChatGateway(): AiChatGateway {
    if (this.aiChatGatewayInstance === undefined) {
      this.aiChatGatewayInstance = new AiChatGatewayImpl();
    }
    return this.aiChatGatewayInstance;
  }

  private aiMemoryGatewayInstance: AiMemoryGateway | undefined = undefined;

  get aiMemoryGateway(): AiMemoryGateway {
    if (this.aiMemoryGatewayInstance === undefined) {
      this.aiMemoryGatewayInstance = new AiMemoryGatewayImpl();
    }
    return this.aiMemoryGatewayInstance;
  }

  private aiPromptPresetGatewayInstance: AiPromptPresetGateway | undefined = undefined;

  get aiPromptPresetGateway(): AiPromptPresetGateway {
    if (this.aiPromptPresetGatewayInstance === undefined) {
      this.aiPromptPresetGatewayInstance = new AiPromptPresetGatewayImpl();
    }
    return this.aiPromptPresetGatewayInstance;
  }

  private aiToolGatewayInstance: AiToolGateway | undefined = undefined;

  get aiToolGateway(): AiToolGateway {
    if (this.aiToolGatewayInstance === undefined) {
      this.aiToolGatewayInstance = new AiToolGatewayImpl();
    }
    return this.aiToolGatewayInstance;
  }

  private appLocaleGatewayInstance: AppLocaleGateway | undefined = undefined;

  get appLocaleGateway(): AppLocaleGateway {
    if (this.appLocaleGatewayInstance === undefined) {
      this.appLocaleGatewayInstance = new AppLocaleGatewayImpl();
    }
    return this.appLocaleGatewayInstance;
  }

  private appShellSettingsGatewayInstance: AppShellSettingsGateway | undefined = undefined;

  get appShellSettingsGateway(): AppShellSettingsGateway {
    if (this.appShellSettingsGatewayInstance === undefined) {
      this.appShellSettingsGatewayInstance = new AppShellSettingsGatewayImpl();
    }
    return this.appShellSettingsGatewayInstance;
  }

  private appStartupGatewayInstance: AppStartupGateway | undefined = undefined;

  get appStartupGateway(): AppStartupGateway {
    if (this.appStartupGatewayInstance === undefined) {
      this.appStartupGatewayInstance = new AppStartupGatewayImpl();
    }
    return this.appStartupGatewayInstance;
  }

  private backupSettingsGatewayInstance: BackupSettingsGateway | undefined = undefined;

  get backupSettingsGateway(): BackupSettingsGateway {
    if (this.backupSettingsGatewayInstance === undefined) {
      this.backupSettingsGatewayInstance = new BackupSettingsGatewayImpl();
    }
    return this.backupSettingsGatewayInstance;
  }

  private bookCacheCleanupGatewayInstance: BookCacheCleanupGateway | undefined = undefined;

  get bookCacheCleanupGateway(): BookCacheCleanupGateway {
    if (this.bookCacheCleanupGatewayInstance === undefined) {
      this.bookCacheCleanupGatewayInstance = new BookCacheCleanupGatewayImpl();
    }
    return this.bookCacheCleanupGatewayInstance;
  }

  private bookContentProcessGatewayInstance: BookContentProcessGateway | undefined = undefined;

  get bookContentProcessGateway(): BookContentProcessGateway {
    if (this.bookContentProcessGatewayInstance === undefined) {
      this.bookContentProcessGatewayInstance = new BookContentProcessGatewayImpl();
    }
    return this.bookContentProcessGatewayInstance;
  }

  private bookExportSettingsGatewayInstance: BookExportSettingsGateway | undefined = undefined;

  get bookExportSettingsGateway(): BookExportSettingsGateway {
    if (this.bookExportSettingsGatewayInstance === undefined) {
      this.bookExportSettingsGatewayInstance = new BookExportSettingsGatewayImpl();
    }
    return this.bookExportSettingsGatewayInstance;
  }

  private bookGroupMutationGatewayInstance: BookGroupMutationGateway | undefined = undefined;

  get bookGroupMutationGateway(): BookGroupMutationGateway {
    if (this.bookGroupMutationGatewayInstance === undefined) {
      this.bookGroupMutationGatewayInstance = new BookGroupMutationGatewayImpl();
    }
    return this.bookGroupMutationGatewayInstance;
  }

  private bookKnowledgeGatewayInstance: BookKnowledgeGateway | undefined = undefined;

  get bookKnowledgeGateway(): BookKnowledgeGateway {
    if (this.bookKnowledgeGatewayInstance === undefined) {
      this.bookKnowledgeGatewayInstance = new BookKnowledgeGatewayImpl();
    }
    return this.bookKnowledgeGatewayInstance;
  }

  private bookMarkingGatewayInstance: BookMarkingGateway | undefined = undefined;

  get bookMarkingGateway(): BookMarkingGateway {
    if (this.bookMarkingGatewayInstance === undefined) {
      this.bookMarkingGatewayInstance = new BookMarkingGatewayImpl();
    }
    return this.bookMarkingGatewayInstance;
  }

  private bookSourceCallbackGatewayInstance: BookSourceCallbackGateway | undefined = undefined;

  get bookSourceCallbackGateway(): BookSourceCallbackGateway {
    if (this.bookSourceCallbackGatewayInstance === undefined) {
      this.bookSourceCallbackGatewayInstance = new BookSourceCallbackGatewayImpl();
    }
    return this.bookSourceCallbackGatewayInstance;
  }

  private bookSourceCheckGatewayInstance: BookSourceCheckGateway | undefined = undefined;

  get bookSourceCheckGateway(): BookSourceCheckGateway {
    if (this.bookSourceCheckGatewayInstance === undefined) {
      this.bookSourceCheckGatewayInstance = new BookSourceCheckGatewayImpl(this.checkSourceSettings);
    }
    return this.bookSourceCheckGatewayInstance;
  }

  private changeSourceSettingsGatewayInstance: ChangeSourceSettingsGateway | undefined = undefined;

  get changeSourceSettingsGateway(): ChangeSourceSettingsGateway {
    if (this.changeSourceSettingsGatewayInstance === undefined) {
      this.changeSourceSettingsGatewayInstance = new ChangeSourceSettingsGatewayImpl();
    }
    return this.changeSourceSettingsGatewayInstance;
  }

  private chapterSpeechGatewayInstance: ChapterSpeechGateway | undefined = undefined;

  get chapterSpeechGateway(): ChapterSpeechGateway {
    if (this.chapterSpeechGatewayInstance === undefined) {
      this.chapterSpeechGatewayInstance = new ChapterSpeechGatewayImpl();
    }
    return this.chapterSpeechGatewayInstance;
  }

  private checkSourceSettingsGatewayInstance: CheckSourceSettingsGateway | undefined = undefined;

  get checkSourceSettingsGateway(): CheckSourceSettingsGateway {
    if (this.checkSourceSettingsGatewayInstance === undefined) {
      this.checkSourceSettingsGatewayInstance = new CheckSourceSettingsGatewayImpl();
    }
    return this.checkSourceSettingsGatewayInstance;
  }

  private cloudTtsEngineGatewayInstance: CloudTtsEngineGateway | undefined = undefined;

  get cloudTtsEngineGateway(): CloudTtsEngineGateway {
    if (this.cloudTtsEngineGatewayInstance === undefined) {
      this.cloudTtsEngineGatewayInstance = new CloudTtsEngineGatewayImpl();
    }
    return this.cloudTtsEngineGatewayInstance;
  }

  private coverSettingsGatewayInstance: CoverSettingsGateway | undefined = undefined;

  get coverSettingsGateway(): CoverSettingsGateway {
    if (this.coverSettingsGatewayInstance === undefined) {
      this.coverSettingsGatewayInstance = new CoverSettingsGatewayImpl();
    }
    return this.coverSettingsGatewayInstance;
  }

  private databaseMaintenanceGatewayInstance: DatabaseMaintenanceGateway | undefined = undefined;

  get databaseMaintenanceGateway(): DatabaseMaintenanceGateway {
    if (this.databaseMaintenanceGatewayInstance === undefined) {
      this.databaseMaintenanceGatewayInstance = new DatabaseMaintenanceGatewayImpl();
    }
    return this.databaseMaintenanceGatewayInstance;
  }

  private downloadCacheSettingsGatewayInstance: DownloadCacheSettingsGateway | undefined = undefined;

  get downloadCacheSettingsGateway(): DownloadCacheSettingsGateway {
    if (this.downloadCacheSettingsGatewayInstance === undefined) {
      this.downloadCacheSettingsGatewayInstance = new DownloadCacheSettingsGatewayImpl();
    }
    return this.downloadCacheSettingsGatewayInstance;
  }

  private homeDashboardGatewayInstance: HomeDashboardGateway | undefined = undefined;

  get homeDashboardGateway(): HomeDashboardGateway {
    if (this.homeDashboardGatewayInstance === undefined) {
      this.homeDashboardGatewayInstance = new HomeDashboardGatewayImpl();
    }
    return this.homeDashboardGatewayInstance;
  }

  private homepageModulesGatewayInstance: HomepageModulesGateway | undefined = undefined;

  get homepageModulesGateway(): HomepageModulesGateway {
    if (this.homepageModulesGatewayInstance === undefined) {
      this.homepageModulesGatewayInstance = new HomepageModulesGatewayImpl();
    }
    return this.homepageModulesGatewayInstance;
  }

  private homepageSettingsGatewayInstance: HomepageSettingsGateway | undefined = undefined;

  get homepageSettingsGateway(): HomepageSettingsGateway {
    if (this.homepageSettingsGatewayInstance === undefined) {
      this.homepageSettingsGatewayInstance = new HomepageSettingsGatewayImpl();
    }
    return this.homepageSettingsGatewayInstance;
  }

  private httpTtsEngineGatewayInstance: HttpTtsEngineGateway | undefined = undefined;

  get httpTtsEngineGateway(): HttpTtsEngineGateway {
    if (this.httpTtsEngineGatewayInstance === undefined) {
      this.httpTtsEngineGatewayInstance = new HttpTtsEngineGatewayImpl();
    }
    return this.httpTtsEngineGatewayInstance;
  }

  private importBookSettingsGatewayInstance: ImportBookSettingsGateway | undefined = undefined;

  get importBookSettingsGateway(): ImportBookSettingsGateway {
    if (this.importBookSettingsGatewayInstance === undefined) {
      this.importBookSettingsGatewayInstance = new ImportBookSettingsGatewayImpl();
    }
    return this.importBookSettingsGatewayInstance;
  }

  private labSettingsGatewayInstance: LabSettingsGateway | undefined = undefined;

  get labSettingsGateway(): LabSettingsGateway {
    if (this.labSettingsGatewayInstance === undefined) {
      this.labSettingsGatewayInstance = new LabSettingsGatewayImpl();
    }
    return this.labSettingsGatewayInstance;
  }

  private localBookGatewayInstance: LocalBookGateway | undefined = undefined;

  get localBookGateway(): LocalBookGateway {
    if (this.localBookGatewayInstance === undefined) {
      this.localBookGatewayInstance = new LocalBookGatewayImpl();
    }
    return this.localBookGatewayInstance;
  }

  private mangaSettingsGatewayInstance: MangaSettingsGateway | undefined = undefined;

  get mangaSettingsGateway(): MangaSettingsGateway {
    if (this.mangaSettingsGatewayInstance === undefined) {
      this.mangaSettingsGatewayInstance = new MangaSettingsGatewayImpl();
    }
    return this.mangaSettingsGatewayInstance;
  }

  private otherSettingsGatewayInstance: OtherSettingsGateway | undefined = undefined;

  get otherSettingsGateway(): OtherSettingsGateway {
    if (this.otherSettingsGatewayInstance === undefined) {
      this.otherSettingsGatewayInstance = new OtherSettingsGatewayImpl();
    }
    return this.otherSettingsGatewayInstance;
  }

  private privateAccessGatewayInstance: PrivateAccessGateway | undefined = undefined;

  get privateAccessGateway(): PrivateAccessGateway {
    if (this.privateAccessGatewayInstance === undefined) {
      this.privateAccessGatewayInstance = new PrivateAccessGatewayImpl();
    }
    return this.privateAccessGatewayInstance;
  }

  private readingProgressGatewayInstance: ReadingProgressGateway | undefined = undefined;

  get readingProgressGateway(): ReadingProgressGateway {
    if (this.readingProgressGatewayInstance === undefined) {
      this.readingProgressGatewayInstance = new ReadingProgressGatewayImpl();
    }
    return this.readingProgressGatewayInstance;
  }

  private translationSettingsGatewayInstance: TranslationSettingsGateway | undefined = undefined;

  get translationSettingsGateway(): TranslationSettingsGateway {
    if (this.translationSettingsGatewayInstance === undefined) {
      this.translationSettingsGatewayInstance = new TranslationSettingsGatewayImpl();
    }
    return this.translationSettingsGatewayInstance;
  }

  clearInstances(): void {
    this.aiRepo = undefined;
    this.aiProfileRepo = undefined;
    this.aiChatRepo = undefined;
    this.privateAccessRepo = undefined;
    this.epubRepo = undefined;
    this.pdfRepo = undefined;
    this.mobiRepo = undefined;
    this.umdRepo = undefined;
    this.txtTocRuleRepo = undefined;
    this.bookGroupRepo = undefined;
    this.cacheSettingsRepo = undefined;
    this.replaceRuleRepo = undefined;
    this.bookContentProcessRepo = undefined;
    this.bookRepo = undefined;
    this.readerBookmarkRepo = undefined;
    this.localPreferencesRepo = undefined;
    this.readRecordRepo = undefined;
    this.bookKnowledgeRepo = undefined;
    this.aiToolRepo = undefined;
    this.themeSettingsRepo = undefined;
    this.bookSourceRepo = undefined;
    this.rssSourceRepo = undefined;
    this.rssStarRepo = undefined;
    this.ruleSubRepo = undefined;
    this.serverRepo = undefined;
    this.keyboardAssistRepo = undefined;
    this.coverSettingsRepo = undefined;
    this.readerHighlightRuleRepo = undefined;
    this.dictRuleRepo = undefined;
    this.homepageModuleRepo = undefined;
    this.homepageCustomSetRepo = undefined;
    this.highlightTagRuleRepo = undefined;
    this.tagGroupRuleRepo = undefined;
    this.readerMarkingRepo = undefined;
    this.searchKeywordRepo = undefined;
    this.coverRuleRepo = undefined;
    this.appLocaleRepo = undefined;
    this.readAloudSettingsRepo = undefined;
    this.httpTtsRepo = undefined;
    this.readAloudVoiceRepo = undefined;
    this.readerSettingsRepo = undefined;
    this.bookshelfLayoutRepo = undefined;
    this.backupRepo = undefined;
    this.bgmPoolRepo = undefined;
    this.bookInfoSettingsRepo = undefined;
    this.bookScoreRepo = undefined;
    this.bookmarkListSettingsRepo = undefined;
    this.cacheStatsRepo = undefined;
    this.chapterRoleAssignmentRepo = undefined;
    this.castCharacterRepo = undefined;
    this.bgmSceneRepo = undefined;
    this.bookVoiceBindingRepo = undefined;
    this.changeSourceSettingsRepo = undefined;
    this.chapterSpeechRepo = undefined;
    this.cloudTtsEngineRepo = undefined;
    this.coverAlbumRepo = undefined;
    this.crashLogRepo = undefined;
    this.exploreLayoutSettingsRepo = undefined;
    this.homeDashboardSettingsRepo = undefined;
    this.httpTtsSelectionRepo = undefined;
    this.labSettingsRepo = undefined;
    this.onboardingRepo = undefined;
    this.otherSettingsRepo = undefined;
    this.readAloudAudioRepo = undefined;
    this.readAloudEngineSelectionRepo = undefined;
    this.readerBackgroundImageRepo = undefined;
    this.readerBookmarkBadgeRepo = undefined;
    this.readerFontRepo = undefined;
    this.readerMoreActionsRepo = undefined;
    this.readerSearchHistoryRepo = undefined;
    this.regexCastRepo = undefined;
    this.remoteBookRepo = undefined;
    this.rssArticleRepo = undefined;
    this.rssReadRecordRepo = undefined;
    this.searchBookRepo = undefined;
    this.themePackageRepo = undefined;
    this.voiceEffectRepo = undefined;
    this.voicePoolRepo = undefined;
    this.appShellSettingsRepo = undefined;
    this.backupSettingsRepo = undefined;
    this.checkSourceSettingsRepo = undefined;
    this.downloadCacheSettingsRepo = undefined;
    this.homepageSettingsRepo = undefined;
    this.importBookSettingsRepo = undefined;
    this.mangaSettingsRepo = undefined;
    this.translationSettingsRepo = undefined;
    // ---- 网关实例清空 ----
    this.aiArtifactGatewayInstance = undefined;
    this.aiChatGatewayInstance = undefined;
    this.aiMemoryGatewayInstance = undefined;
    this.aiPromptPresetGatewayInstance = undefined;
    this.aiToolGatewayInstance = undefined;
    this.appLocaleGatewayInstance = undefined;
    this.appShellSettingsGatewayInstance = undefined;
    this.appStartupGatewayInstance = undefined;
    this.backupSettingsGatewayInstance = undefined;
    this.bookCacheCleanupGatewayInstance = undefined;
    this.bookContentProcessGatewayInstance = undefined;
    this.bookExportSettingsGatewayInstance = undefined;
    this.bookGroupMutationGatewayInstance = undefined;
    this.bookKnowledgeGatewayInstance = undefined;
    this.bookMarkingGatewayInstance = undefined;
    this.bookSourceCallbackGatewayInstance = undefined;
    this.bookSourceCheckGatewayInstance = undefined;
    this.changeSourceSettingsGatewayInstance = undefined;
    this.chapterSpeechGatewayInstance = undefined;
    this.checkSourceSettingsGatewayInstance = undefined;
    this.cloudTtsEngineGatewayInstance = undefined;
    this.coverSettingsGatewayInstance = undefined;
    this.databaseMaintenanceGatewayInstance = undefined;
    this.downloadCacheSettingsGatewayInstance = undefined;
    this.homeDashboardGatewayInstance = undefined;
    this.homepageModulesGatewayInstance = undefined;
    this.homepageSettingsGatewayInstance = undefined;
    this.httpTtsEngineGatewayInstance = undefined;
    this.importBookSettingsGatewayInstance = undefined;
    this.labSettingsGatewayInstance = undefined;
    this.localBookGatewayInstance = undefined;
    this.mangaSettingsGatewayInstance = undefined;
    this.otherSettingsGatewayInstance = undefined;
    this.privateAccessGatewayInstance = undefined;
    this.readingProgressGatewayInstance = undefined;
    this.translationSettingsGatewayInstance = undefined;

  }
}

/** 全局容器入口：调用点一律写成 `appContainer().<仓储>.方法(...)`。 */
export function appContainer(): AppContainer {
  return AppContainer.shared();
}
