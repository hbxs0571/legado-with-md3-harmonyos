import { AppTopBar, TopBarButton } from '../components/TopBar';
import { AppTabRow } from '../components/AppTabRow';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP, READ_ALOUD_VOICE_ENGINE_SYSTEM,
  READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG } from '../model/ReadAloudVoice';
import { ReadAloudEngineSelection, EMPTY_READ_ALOUD_ENGINE_SELECTION,
  ReadAloudEngineSelectionRepository } from '../data/repository/ReadAloudEngineSelectionRepository';
import { CloudTtsEngine, CloudTtsProviderType, CloudTtsProviderProfile, CloudTtsVoiceDescriptor,
  CloudTtsVoiceConfig, CLOUD_TTS_PROVIDER_ORDER, cloudTtsProviderProfile, cloudTtsProviderFromStorage,
  defaultCloudTtsVoiceConfig } from '../model/CloudTtsModels';
import { parseVoiceConfig, parseEmotionCatalog } from '../readaloud/CloudTtsAudioSynthesizer';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { CastPoolRow } from '../reader/cast/CastPoolModels';
import { BODY_MEDIUM, BODY_SMALL, BODY_SMALL_EMPHASIZED, LABEL_LARGE, LABEL_MEDIUM,
  LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { Context } from '@kit.AbilityKit';
import { PlatformFilePicker } from '../platform/FilePicker';
import { ImportHttpTtsViewModel } from '../viewmodel/ImportHttpTtsViewModel';
import { ImportRulesPanel } from '../components/ImportRulesPanel';
import { ImportRulesEffect, ImportRulesEffectKind, ImportRulesIntent, ImportRulesUiStateModel,
  ImportRulesIntentKind, importRulesIntentCancel } from '../domain/contract/ImportRulesContract';

/**
 * 朗读引擎与音色页，逐段对齐上游 `ui/book/readaloud/cloudtts/CloudTtsScreen.kt`：
 * - 顶栏：返回 + 标题「朗读引擎与音色」+ 动作（音色页＝批量选择开关；引擎页＝更多菜单四项）；
 * - 页签：`AppTabRow(['音色','引擎'])`，默认「音色」（上游 `CloudTtsTab.Voices` 在枚举首位）；
 * - 音色页：一行一音色，行尾试听（长按弹试听文本对话框）/ 删除，批量模式下改为勾选；
 * - 引擎页：三段「云 TTS / HTTP 协议 TTS / 系统 TTS」，云与 HTTP 段行尾带编辑/删除；
 * - FAB：引擎页开「添加」选择弹层（云引擎 / HTTP 引擎），音色页开引擎选择器加音色预设；
 * - 弹层：引擎编辑、音色预设编辑、引擎选择器、试听文本对话框、删除确认。
 *
 * 平台边界（不做近似实现，按上游语义如实退化）：
 * ① 上游系统引擎列表来自 `SystemTtsCatalog.getEngines()`，鸿蒙 `@kit.CoreSpeechKit` 只暴露
 *    `createEngine/listVoices`，没有引擎枚举能力，因此系统段固定一行「系统 TTS」（engineId 空）；
 * ② 上游「添加到声音池」走 `VoicePoolStore`（`CloudTtsViewModel.kt:1237-1285`），本地已由
 *    `reader/cast/VoicePoolStore.ets` 提供同一套能力，批量菜单里接的是真弹层（池选择 → addMembers）；
 * ③ 上游「仅本书」默认引擎写 `Book.config.ttsEngine`，本地书籍没有 config JSON，
 *    默认引擎只写全局选择（`ReadAloudEngineSelectionRepository`）。
 *
 * 源脚本（对齐上游 `CloudTtsScreen.kt:790-838` 的编辑面板与 `HttpTtsAudioSynthesizer.openStream`）：
 * `header`/`loginUrl`/`loginUi`/`loginCheckJs`/`jsLib` 五项都在本页可编辑并落库；
 * 求值由 `HttpTtsPlayer` 走 `AnalyzeUrl.fetchBinary` 与 `BookSourceStageWebRuntime`，
 * 不再受「鸿蒙无 JS 引擎」限制（详见 `readaloud/HttpTtsPlayer.ets` 文件头）。
 */
interface EngineRowUi {
  key: string;
  engineType: string;
  engineId: string;
  title: string;
  summary: string;
  selected: boolean;
  deletable: boolean;
  editable: boolean;
  loginUrl: string;
}

interface VoiceRowUi {
  id: string;
  title: string;
  summary: string;
  deletable: boolean;
  editable: boolean;
}

/** 与上游 `CloudTtsDiscoveredVoiceUi` 对齐：label 是「名称 · 语言 · 性别」拼串。 */
interface DiscoveredVoiceUi {
  id: string;
  label: string;
  locale: string;
  styles: string[];
  roles: string[];
}

/** 引擎选择器里的一行，对齐上游 `TtsEngineOptionUi`。 */
interface EngineOptionUi {
  key: string;
  engineType: string;
  engineId: string;
  title: string;
  summary: string;
  remoteCatalog: boolean;
}

/** 上游 `CloudTtsViewModel.DEFAULT_ENGINE_VOICE_ID`：HTTP/系统引擎的「默认音色」哨兵。 */
const DEFAULT_ENGINE_VOICE_ID: string = '__engine_default__';
/** 两个页签。对齐上游 `CloudTtsContract.kt:64 enum CloudTtsTab { Voices, Engines }`：具名枚举，Voices 在前。 */
enum CloudTtsTab {
  Voices = 0,
  Engines = 1
}
const ROW_MIN_HEIGHT: number = 56;
const ROW_CORNER: number = 12;
const ROW_PADDING_H: number = 12;
const ROW_PADDING_V: number = 8;
const ROW_GAP: number = 4;
const ROW_ICON_BUTTON: number = 40;
const ROW_ICON_SIZE: number = 18;
const SHEET_CORNER: number = 28;
const MENU_WIDTH: number = 260;

@Component
export struct ReadAloudEnginePage {
  @StorageProp('themeColorSurfacePrimary') surfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') surfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') surfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') textSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') textTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') accent: string = '#3F5BD9';
  @StorageProp('themeColorOutlineVariant') outlineVariant: string = '#C5C7D0';
  @StorageProp('themeAppBackground') appBackground: string = '';
  @StorageProp('themePureBlack') pureBlack: boolean = false;
  @StorageProp('themeCardRadius') cardRadius: number = 16;
  @StorageProp('appTopInset') topInset: number = 0;

  /** HTTP TTS 源（本地既有能力，对齐上游 httpEngines 段）。 */
  @Prop sources: HttpTts[] = [];
  /** 全量音色行（http / 系统 / 云三类都在里面）。 */
  @Prop voices: ReadAloudVoice[] = [];
  /** 云 TTS 引擎行。 */
  @Prop cloudEngines: CloudTtsEngine[] = [];
  /** 当前默认引擎选择。 */
  @Prop engineSelection: ReadAloudEngineSelection = EMPTY_READ_ALOUD_ENGINE_SELECTION;

  onBack: () => void = () => {};
  /** 保存一个 HTTP TTS 源（新增或覆盖）。 */
  onSaveSource: (source: HttpTts) => void = (_source: HttpTts) => {};
  onDeleteSource: (id: number) => void = (_id: number) => {};
  /** 保存云引擎（新增或覆盖）。 */
  onSaveEngine: (engine: CloudTtsEngine) => void = (_engine: CloudTtsEngine) => {};
  onDeleteEngine: (id: string) => void = (_id: string) => {};
  /** 把某引擎设为默认（写全局选择）。 */
  onSelectEngine: (engineType: string, engineId: string) => void = (_t: string, _i: string) => {};
  /** 保存一个音色预设（新增或覆盖）。 */
  onSaveVoice: (voice: ReadAloudVoice) => void = (_voice: ReadAloudVoice) => {};
  onDeleteVoice: (id: string) => void = (_id: string) => {};
  onDeleteVoices: (ids: string[]) => void = (_ids: string[]) => {};
  /** 把一批音色加进某个声音池；返回真正新增的条数（上游 `VoicePoolStore.addMembers`）。 */
  onAddVoicesToPool: (poolId: string, voiceIds: string[]) => Promise<number> =
    (_p: string, _v: string[]) => Promise.resolve(0);
  /** 恢复已排除音色（excluded 置 false）。 */
  onRestoreExcludedVoices: () => void = () => {};
  /** 拉取某引擎的在线音色目录；返回空数组表示该引擎没有远程目录。 */
  onFetchVoices: (engineType: string, engineId: string) => Promise<CloudTtsVoiceDescriptor[]> =
    (_t: string, _i: string) => Promise.resolve([] as CloudTtsVoiceDescriptor[]);
  /** 引擎连接测试。 */
  onTestEngine: (engine: CloudTtsEngine) => void = (_engine: CloudTtsEngine) => {};
  /** 试听一个音色（页面把文本与音色一起交给上层合成播放）。 */
  onPreviewVoice: (voice: ReadAloudVoice, text: string) => void = (_v: ReadAloudVoice, _t: string) => {};
  /**
   * 导入 TTS 完成后通知宿主刷新数据源（上游 `CloudTtsViewModel` 导入成功后
   * `httpEngines` 状态重算）。本页自己持有导入 VM 与三个弹层，导入成功后回调这里。
   */
  onImportTts: () => void = () => {};
  onExportTts: () => void = () => {};
  onCopyTtsUrl: () => void = () => {};
  onClearTtsCache: () => void = () => {};
  /** HTTP 源登录（行尾长按）。 */
  onOpenSourceLogin: (engineId: string) => void = (_id: string) => {};
  onMessage: (message: string) => void = (_message: string) => {};

  @State private selectedTab: CloudTtsTab = CloudTtsTab.Voices;
  /** 引擎页顶栏「更多」菜单是否展开。 */
  @State private moreMenuVisible: boolean = false;
  /** 音色页批量模式。 */
  @State private voiceBatchMode: boolean = false;
  @State private selectedVoiceIds: string[] = [];
  /** FAB 菜单（批量模式下四项）。 */
  @State private batchMenuVisible: boolean = false;
  /** 添加引擎选择弹层。 */
  @State private addEngineSheetVisible: boolean = false;
  /** 引擎编辑弹层。 */
  @State private engineEditorVisible: boolean = false;
  @State private editingEngineId: string = '';
  @State private formName: string = '';
  @State private formProvider: CloudTtsProviderType = CloudTtsProviderType.Mimo;
  @State private formBaseUrl: string = '';
  @State private formApiKey: string = '';
  @State private formSecretKey: string = '';
  @State private formRegion: string = '';
  @State private formCustomRegion: boolean = false;
  @State private formAppId: string = '';
  @State private formModel: string = '';
  @State private formOptionsJson: string = '{}';
  @State private testing: boolean = false;
  /** 音色预设编辑弹层。 */
  @State private voiceEditorVisible: boolean = false;
  @State private editingVoiceId: string = '';
  @State private voiceEngineType: string = '';
  @State private voiceEngineId: string = '';
  @State private voiceEngineName: string = '';
  @State private voiceIdInput: string = '';
  @State private voiceNameInput: string = '';
  @State private voiceLocale: string = '';
  @State private voiceStyle: string = '';
  @State private voiceRole: string = '';
  @State private voiceInstructions: string = '';
  @State private voiceAutomaticEmotion: boolean = true;
  @State private voiceCharacterPersonality: boolean = true;
  @State private voiceThoughtPerformance: boolean = true;
  @State private voiceSpeed: string = '1.0';
  @State private voicePitch: string = '1.0';
  @State private voiceVolume: string = '1.0';
  @State private voiceFormat: string = 'mp3';
  @State private voiceSearch: string = '';
  @State private manualVoiceVisible: boolean = false;
  @State private discovering: boolean = false;
  @State private discoveredVoices: DiscoveredVoiceUi[] = [];
  /** 引擎选择器。 */
  @State private enginePickerVisible: boolean = false;
  /** 试听文本对话框。 */
  @State private previewTextVisible: boolean = false;
  @State private previewText: string = '';
  @State private previewVoiceId: string = '';
  /** 删除确认。 */
  /** 上游 `CloudTtsUiState.poolPicker`：待加池的音色 + 可选池列表。 */
  @State private poolPickerVisible: boolean = false;
  @State private poolPickerVoiceIds: string[] = [];
  @State private poolPickerVoiceLabel: string = '';
  @State private poolPickerPools: CastPoolRow[] = [];
  @State private deleteVoiceDialogVisible: boolean = false;
  @State private deleteVoiceDialogIds: string[] = [];
  @State private deleteEngineDialogVisible: boolean = false;
  @State private deleteEngineDialogId: string = '';
  /** HTTP 源编辑弹层（沿用批 8 的字段）。 */
  @State private showSourceEditor: boolean = false;
  @State private editingSourceId: number = 0;
  @State private sourceFormName: string = '';
  @State private sourceFormUrl: string = '';
  @State private sourceFormContentType: string = '';
  @State private sourceFormSpeed: number = 5;
  @State private sourceFormTextParam: string = 'text';
  @State private sourceFormSpeedParam: string = 'speed';
  @State private sourceFormToneParam: string = 'tone';
  // 上游 CloudTtsScreen.kt:794-838 的五个脚本/请求字段（本地 HttpTts 模型早有这几列，只是面板没暴露）
  @State private sourceFormHeader: string = '';
  @State private sourceFormLoginUrl: string = '';
  @State private sourceFormLoginUi: string = '';
  @State private sourceFormLoginCheckJs: string = '';
  @State private sourceFormJsLib: string = '';
  /**
   * 弹层内的下拉菜单路由：'provider' / 'region' / 'model' / 'style' / 'role' / 'format'，空串＝无。
   * 上游每个 `MenuButton` 各自带 `RoundDropdownMenu`，本地用一个 popup 宿主按名字分派，
   * 避免在一个 sheet 里挂六份 bindPopup 导致定位错乱。
   */
  @State private activeMenu: string = '';
  private voiceListScroller: Scroller = new Scroller();
  private engineListScroller: Scroller = new Scroller();

  // ───────────────── TTS 导入链路（对齐上游 CloudTtsScreen.kt:485-520） ─────────────────
  /** 导入容器：解析 / 查重 / 落库都在这里，页面只负责三个弹层与状态回显。 */
  private importVM: ImportHttpTtsViewModel =
    new ImportHttpTtsViewModel(appContainer().httpTts);
  /** 第一步 FilePickerSheet（系统文件 / 手动输入）。 */
  @State private importPickerVisible: boolean = false;
  /** 第二步 SourceInputDialog（网络导入，输入 URL 或 JSON）。 */
  @State private importUrlInputVisible: boolean = false;
  @State private importUrlInput: string = '';
  /** 第三步 BatchImportDialog 的勾选状态。 */
  @State private importState: ImportRulesUiStateModel = new ImportRulesUiStateModel();
  @State private importPanelVisible: boolean = false;

  aboutToAppear(): void {
    this.importVM.bindStateSink((state: ImportRulesUiStateModel): void => {
      this.importState = state.clone();
    });
    this.importVM.bindEffectSink((effect: ImportRulesEffect): void => {
      this.onImportEffect(effect);
    });
  }

  aboutToDisappear(): void {
    this.importVM.dispose();
  }

  /** 上游 `CloudTtsIntent.ImportHttpTtsFile` / `ImportHttpTtsSource` 的统一入口。 */
  private startImport(text: string): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.importPanelVisible = true;
    this.importVM.importSource(context as Context, text);
  }

  /** 上游 `FilePickerSheet.onSelectSysFile`：选 json/txt 文件，把 URI 交给导入容器。 */
  private async importFromSysFile(): Promise<void> {
    this.importPickerVisible = false;
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      // 用平台封装选 json/txt，后缀过滤与构造重载由 FilePicker 统一处理（对齐上游 allowExtensions）。
      const uris: string[] = await PlatformFilePicker.selectDocuments(context as Context,
        { suffixes: ['.json', '.txt'], multiple: false });
      const uri = uris[0];
      if (uri === undefined) {
        return;
      }
      this.startImport(uri);
    } catch (error) {
      this.onMessage(error instanceof Error ? `选择文件失败：${error.message}` : '选择文件失败');
    }
  }

  private onImportEffect(effect: ImportRulesEffect): void {
    if (effect.kind === ImportRulesEffectKind.Failed) {
      this.onMessage(effect.message);
      return;
    }
    this.importPanelVisible = false;
    // 上游 `saveImportedHttpTts` 落库后 `toast(getString(R.string.success))`，不带条数。
    this.onMessage(Strings.get('success'));
    // 导入落库后数据来源变了，通知宿主刷新（宿主实现见 Index 的 onImportTts）。
    this.onImportTts();
  }

  // ───────────────────────── 数据派生 ─────────────────────────

  /** 上游 `engineName(engineType, engineId)`：三类引擎各自的显示名。 */
  private engineName(engineType: string, engineId: string): string {
    if (engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const engine = this.cloudEngines.find((item: CloudTtsEngine): boolean => item.id === engineId);
      return engine === undefined ? engineId : engine.name;
    }
    if (engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      const source = this.sources.find((item: HttpTts): boolean => String(item.id) === engineId);
      return source === undefined ? engineId : source.name;
    }
    if (engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      return '系统 TTS';
    }
    return engineId;
  }

  /** 上游 `isRemovable`：用户自建或源目录同步来的音色才可删。 */
  private isRemovable(voice: ReadAloudVoice): boolean {
    return voice.managedBy === 'user' || voice.managedBy === READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG;
  }

  /** 上游音色行 description：引擎名 + 自动同步后缀 + 不可用后缀。 */
  private voiceSummary(voice: ReadAloudVoice): string {
    let summary = this.engineName(voice.engineType, voice.engineId);
    if (voice.managedBy !== 'user') {
      summary = `${summary} · 自动同步`;
    }
    if (!voice.available) {
      summary = `${summary} · 当前不可用`;
    }
    if (voice.excluded) {
      summary = `${summary} · 已排除`;
    }
    return summary;
  }

  /** 音色行（三类引擎全列，对齐上游 voices 列表）。 */
  private voiceRows(): VoiceRowUi[] {
    const rows: VoiceRowUi[] = [];
    this.voices.forEach((voice: ReadAloudVoice): void => {
      const title = voice.displayName.length > 0 ? voice.displayName : voice.speakerId;
      rows.push({
        id: voice.id,
        title: title,
        summary: this.voiceSummary(voice),
        deletable: this.isRemovable(voice),
        editable: voice.managedBy === 'user'
      });
    });
    return rows;
  }

  /** 已排除音色数量（上游 `excludedVoiceCount`）。 */
  private excludedVoiceCount(): number {
    return this.voices.filter((voice: ReadAloudVoice): boolean => voice.excluded).length;
  }

  /** 云引擎行（对齐上游 engines 段）。 */
  private cloudEngineRows(): EngineRowUi[] {
    const rows: EngineRowUi[] = [];
    this.cloudEngines.forEach((engine: CloudTtsEngine): void => {
      const profile = cloudTtsProviderProfile(engine.provider);
      const selected = appContainer().readAloudEngineSelection.matches(
        this.engineSelection, READ_ALOUD_VOICE_ENGINE_CLOUD, engine.id);
      let summary = `${profile.displayName} · ${engine.model.length > 0 ? engine.model : profile.defaultModel}`;
      if (selected) {
        summary = `${summary} | 当前默认 · 未开启多角色朗读时使用`;
      }
      rows.push({
        key: `engine:${engine.id}`,
        engineType: READ_ALOUD_VOICE_ENGINE_CLOUD,
        engineId: engine.id,
        title: engine.name,
        summary: summary,
        selected: selected,
        deletable: true,
        editable: true,
        loginUrl: ''
      });
    });
    return rows;
  }

  /** HTTP 源行（对齐上游 httpEngines 段）。 */
  private httpEngineRows(): EngineRowUi[] {
    const rows: EngineRowUi[] = [];
    this.sources.forEach((source: HttpTts): void => {
      const engineId = String(source.id);
      const selected = appContainer().readAloudEngineSelection.matches(
        this.engineSelection, READ_ALOUD_VOICE_ENGINE_HTTP, engineId);
      let summary = source.url;
      if (selected) {
        summary = `${summary} | 当前默认 · 未开启多角色朗读时使用`;
      }
      rows.push({
        key: `http:${engineId}`,
        engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
        engineId: engineId,
        title: source.name,
        summary: summary,
        selected: selected,
        deletable: true,
        editable: true,
        loginUrl: source.loginUrl === undefined ? '' : source.loginUrl
      });
    });
    return rows;
  }

  /** 系统引擎行：平台无枚举能力，固定一行（engineId 空＝系统默认 TTS）。 */
  private systemEngineRows(): EngineRowUi[] {
    const selected = appContainer().readAloudEngineSelection.matches(
      this.engineSelection, READ_ALOUD_VOICE_ENGINE_SYSTEM, '');
    return [{
      key: 'system:',
      engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
      engineId: '',
      title: '系统 TTS',
      summary: selected ? '当前默认 · 未开启多角色朗读时使用' : '使用设备内置语音合成',
      selected: selected,
      deletable: false,
      editable: false,
      loginUrl: ''
    }];
  }

  /** 引擎选择器数据源：云引擎 + HTTP 源 + 系统 TTS（对齐上游 `engineOptions()`）。 */
  private engineOptions(): EngineOptionUi[] {
    const options: EngineOptionUi[] = [];
    this.cloudEngines.forEach((engine: CloudTtsEngine): void => {
      const profile = cloudTtsProviderProfile(engine.provider);
      options.push({
        key: `picker:${READ_ALOUD_VOICE_ENGINE_CLOUD}:${engine.id}`,
        engineType: READ_ALOUD_VOICE_ENGINE_CLOUD,
        engineId: engine.id,
        title: engine.name,
        summary: profile.displayName,
        remoteCatalog: profile.voiceCatalogType !== 'built_in'
      });
    });
    this.sources.forEach((source: HttpTts): void => {
      options.push({
        key: `picker:${READ_ALOUD_VOICE_ENGINE_HTTP}:${source.id}`,
        engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
        engineId: String(source.id),
        title: source.name,
        summary: '声音由规则服务决定',
        remoteCatalog: false
      });
    });
    options.push({
      key: `picker:${READ_ALOUD_VOICE_ENGINE_SYSTEM}:`,
      engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
      engineId: '',
      title: '系统 TTS',
      summary: '使用设备内置语音合成',
      remoteCatalog: false
    });
    return options;
  }

  /** 当前选中的 provider profile。 */
  private currentProfile(): CloudTtsProviderProfile {
    return cloudTtsProviderProfile(this.formProvider);
  }

  /** 当前音色编辑器对应的 provider profile（非云引擎时返回 null）。 */
  private voiceProfile(): CloudTtsProviderProfile | null {
    if (this.voiceEngineType !== READ_ALOUD_VOICE_ENGINE_CLOUD) {
      return null;
    }
    const engine = this.cloudEngines.find((item: CloudTtsEngine): boolean => item.id === this.voiceEngineId);
    return engine === undefined ? null : cloudTtsProviderProfile(engine.provider);
  }

  /** 音频格式候选（上游 `formatOptions`）：仅云引擎有，取 provider profile 的 audioFormats。 */
  private formatOptions(): string[] {
    const profile = this.voiceProfile();
    if (profile === null) {
      return [];
    }
    return profile.audioFormats;
  }

  /** 当前选中音色在目录里的描述（决定 style/role 下拉是否出现）。 */
  private selectedDiscovered(): DiscoveredVoiceUi | undefined {
    return this.discoveredVoices.find((item: DiscoveredVoiceUi): boolean => item.id === this.voiceIdInput);
  }

  /** 当前选中音色是否带风格候选（决定 style 下拉是否出现）。 */
  private hasDiscoveredStyles(): boolean {
    const selected = this.selectedDiscovered();
    return selected !== undefined && selected.styles.length > 0;
  }

  /** 当前选中音色是否带角色风格候选。 */
  private hasDiscoveredRoles(): boolean {
    const selected = this.selectedDiscovered();
    return selected !== undefined && selected.roles.length > 0;
  }

  /** 过滤后的目录行（上游用 SearchBar 过滤 label/id）。 */
  private filteredDiscovered(): DiscoveredVoiceUi[] {
    const keyword = this.voiceSearch.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.discoveredVoices;
    }
    return this.discoveredVoices.filter((item: DiscoveredVoiceUi): boolean =>
      item.label.toLowerCase().indexOf(keyword) >= 0 || item.id.toLowerCase().indexOf(keyword) >= 0);
  }

  // ───────────────────────── 顶栏 ─────────────────────────

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.textPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  /** 音色页动作：批量选择开关（上游 Check / SelectAll 两态）。 */
  @Builder
  batchActionSlot() {
    Stack() {
      AppGlyph({
        name: this.voiceBatchMode ? 'profileCheck' : 'selectAll',
        glyphSize: 22,
        tint: this.voiceBatchMode ? this.accent : this.textPrimary
      })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(this.voiceBatchMode ? Strings.get('cloud_tts_exit_batch') : Strings.get('cloud_tts_batch_mode'))
    .onClick(() => {
      this.voiceBatchMode = !this.voiceBatchMode;
      if (!this.voiceBatchMode) {
        this.selectedVoiceIds = [];
      }
    });
  }

  /** 引擎页动作：更多菜单（导入 / 导出 / 拷贝 URL / 清理缓存）。 */
  @Builder
  moreActionSlot() {
    // 对齐 BookshelfPage.ets:4547 的已验证范式：menuMode 下 TopBarButton 内部不注册
    // onClick，必须由外层 .onClick 切换 moreMenuVisible，再 .bindPopup 挂到同一节点。
    TopBarButton({
      icon: 'more',
      tint: this.textPrimary,
      showDivider: false,
      menuMode: true,
      accessibilityLabel: Strings.get('more_menu')
    })
      .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
      .bindPopup(this.moreMenuVisible, {
        builder: this.moreMenuPanel,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => {
          this.moreMenuVisible = event.isVisible;
        }
      });
  }

  /**
   * 顶栏动作区：按页签切换批量开关 / 更多菜单。
   * 必须封装成单一 @Builder 由 `actions: () => { this.topActionsSlot() }` 调用——
   * 直接把 if 分支内联进 @BuilderParam 时，selectedTab 变化不会触发分支重建，
   * 引擎页会一直显示音色页的对勾按钮（实测）。
   */
  @Builder
  topActionsSlot() {
    if (this.selectedTab === CloudTtsTab.Voices) {
      this.batchActionSlot()
    } else {
      this.moreActionSlot()
    }
  }

  @Builder
  moreMenuPanel() {
    UiMenuPanel({
      items: [
        { key: 'import', title: Strings.get('import_tts') },
        { key: 'export', title: '导出' },
        { key: 'copyUrl', title: Strings.get('copy_url') },
        { key: 'clearCache', title: Strings.get('clear_cache') }
      ] as UiMenuItem[],
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        // 上游 `CloudTtsIntent.ImportHttpTtsFile` 先弹 FilePickerSheet 选「系统文件 / 手动输入」。
        if (key === 'import') { this.importPickerVisible = true; return; }
        if (key === 'export') { this.onExportTts(); return; }
        if (key === 'copyUrl') { this.onCopyTtsUrl(); return; }
        if (key === 'clearCache') { this.onClearTtsCache(); }
      }
    });
  }

  // ───────────────────────── 行与按钮 ─────────────────────────

  /** 行尾图标按钮（上游 MediumTonalButton 的 40dp 圆形 tonal 形态）。 */
  @Builder
  rowIconButton(name: AppGlyphName, label: string, onTap: () => void) {
    Stack() {
      AppGlyph({ name: name, glyphSize: ROW_ICON_SIZE, tint: this.textSecondary })
    }
    .width(ROW_ICON_BUTTON).height(ROW_ICON_BUTTON).borderRadius(ROW_ICON_BUTTON / 2)
    .backgroundColor(this.surfaceTertiary)
    .accessibilityText(label)
    .onClick(onTap);
  }

  /** 批量模式下的勾选按钮（选中用 accent 底）。 */
  @Builder
  selectButton(selected: boolean, onTap: () => void) {
    Stack() {
      if (selected) {
        AppGlyph({ name: 'profileCheck', glyphSize: ROW_ICON_SIZE, tint: '#FFFFFF' })
      }
    }
    .width(ROW_ICON_BUTTON).height(ROW_ICON_BUTTON).borderRadius(ROW_ICON_BUTTON / 2)
    .backgroundColor(selected ? this.accent : this.surfaceTertiary)
    .accessibilityText(selected ? Strings.get('cancel_select') : Strings.get('cloud_tts_select'))
    .onClick(onTap);
  }

  @Builder
  sectionTitle(title: string) {
    Text(title).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
      .fontColor(this.textSecondary).width('100%')
      .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: 12, bottom: 12 });
  }

  // ───────────────────────── 音色页 ─────────────────────────

  private toggleVoiceSelection(id: string): void {
    const index = this.selectedVoiceIds.indexOf(id);
    if (index >= 0) {
      const next = this.selectedVoiceIds.filter((item: string): boolean => item !== id);
      this.selectedVoiceIds = next;
    } else {
      const next = this.selectedVoiceIds.concat([id]);
      this.selectedVoiceIds = next;
    }
  }

  /** 上游 `toggleAllRemovableVoices`：可删项已全选则清空，否则全选。 */
  private toggleAllRemovable(): void {
    const candidates = this.voices
      .filter((voice: ReadAloudVoice): boolean => this.isRemovable(voice))
      .map((voice: ReadAloudVoice): string => voice.id);
    const allSelected = candidates.length > 0 &&
      candidates.every((id: string): boolean => this.selectedVoiceIds.indexOf(id) >= 0);
    this.selectedVoiceIds = allSelected ? [] : candidates;
  }

  private voiceById(id: string): ReadAloudVoice | undefined {
    return this.voices.find((voice: ReadAloudVoice): boolean => voice.id === id);
  }

  @Builder
  voiceRow(row: VoiceRowUi) {
    Row() {
      Column() {
        Text(row.title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(row.summary).fontSize(LABEL_SMALL).fontColor(this.textTertiary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 });
      }.layoutWeight(1).alignItems(HorizontalAlign.Start);
      Row({ space: 2 }) {
        if (this.voiceBatchMode) {
          if (row.deletable) {
            this.selectButton(this.selectedVoiceIds.indexOf(row.id) >= 0, () => {
              this.toggleVoiceSelection(row.id);
            })
          }
        } else {
          this.rowIconButton('playArrow', Strings.get('cloud_tts_preview'), () => {
            const voice = this.voiceById(row.id);
            if (voice !== undefined) {
              this.previewVoiceId = row.id;
              this.onPreviewVoice(voice, this.effectivePreviewText());
            }
          })
          if (row.deletable) {
            this.rowIconButton('playlistAdd', Strings.get('cloud_tts_add_to_pool'), () => {
              void this.openPoolPicker([row.id]);
            })
            this.rowIconButton('delete', '删除', () => {
              this.deleteVoiceDialogIds = [row.id];
              this.deleteVoiceDialogVisible = true;
            })
          }
        }
      }.alignItems(VerticalAlign.Center);
    }
    .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
    .backgroundColor(this.surfaceSecondary).borderRadius(ROW_CORNER).margin({ bottom: ROW_GAP })
    .accessibilityGroup(true)
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
      if (!this.voiceBatchMode && row.deletable) {
        this.previewVoiceId = row.id;
        this.previewTextVisible = true;
      }
    }))
    .onClick(() => {
      if (this.voiceBatchMode) {
        if (row.deletable) { this.toggleVoiceSelection(row.id); }
        return;
      }
      if (row.editable) {
        const voice = this.voiceById(row.id);
        if (voice !== undefined) { this.openVoiceEditor(voice); }
      }
    });
  }

  @Builder
  voicesPage() {
    List({ scroller: this.voiceListScroller }) {
      if (this.voiceRows().length === 0) {
        ListItem() {
          Text(Strings.get('cloud_tts_no_saved_voices')).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
            .width('100%').padding(24);
        }
      }
      ForEach(this.voiceRows(), (row: VoiceRowUi): void => {
        ListItem() {
          this.voiceRow(row)
        }
      }, (row: VoiceRowUi): string => row.id);
      if (this.excludedVoiceCount() > 0) {
        ListItem() {
          Row() {
            Text(`恢复已排除的音色（${this.excludedVoiceCount()}）`).fontSize(TITLE_SMALL_EMPHASIZED)
              .fontColor(this.accent).layoutWeight(1);
          }
          .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
          .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
          .backgroundColor(this.surfaceSecondary).borderRadius(ROW_CORNER)
          .onClick(() => this.onRestoreExcludedVoices());
        }
      }
    }
    .width('100%').layoutWeight(1).scrollBar(BarState.Off)
    .padding({ left: 16, right: 16, top: 8, bottom: 96 });
  }

  // ───────────────────────── 引擎页 ─────────────────────────

  @Builder
  engineRow(row: EngineRowUi) {
    Row() {
      Column() {
        Text(row.title).fontSize(TITLE_SMALL_EMPHASIZED)
          .fontColor(row.selected ? this.accent : this.textPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(row.summary).fontSize(LABEL_SMALL).fontColor(this.textTertiary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 });
      }.layoutWeight(1).alignItems(HorizontalAlign.Start);
      Row({ space: 2 }) {
        if (row.editable) {
          this.rowIconButton('edit', Strings.get('edit'), () => {
            if (row.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
              this.openEngineEditorById(row.engineId);
            } else {
              const source = this.sources.find((item: HttpTts): boolean => String(item.id) === row.engineId);
              if (source !== undefined) { this.openSourceEditor(source); }
            }
          })
        }
        if (row.deletable) {
          this.rowIconButton('delete', '删除', () => {
            if (row.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
              this.deleteEngineDialogId = row.engineId;
              this.deleteEngineDialogVisible = true;
            } else {
              this.onDeleteSource(Number(row.engineId));
            }
          })
        }
      }.alignItems(VerticalAlign.Center);
    }
    .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
    .backgroundColor(this.surfaceSecondary).borderRadius(ROW_CORNER).margin({ bottom: ROW_GAP })
    .accessibilityGroup(true)
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
      if (row.loginUrl.length > 0) { this.onOpenSourceLogin(row.engineId); }
    }))
    .onClick(() => this.onSelectEngine(row.engineType, row.engineId));
  }

  @Builder
  enginesPage() {
    List({ scroller: this.engineListScroller }) {
      ListItem() {
        this.sectionTitle(Strings.get('cloud_tts_cloud_engines'))
      }
      if (this.cloudEngineRows().length === 0) {
        ListItem() {
          Text(Strings.get('cloud_tts_no_engines')).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
            .width('100%').padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, bottom: 12 });
        }
      }
      ForEach(this.cloudEngineRows(), (row: EngineRowUi): void => {
        ListItem() {
          this.engineRow(row)
        }
      }, (row: EngineRowUi): string => row.key);
      ListItem() {
        this.sectionTitle(Strings.get('cloud_tts_http_engines'))
      }
      if (this.httpEngineRows().length === 0) {
        ListItem() {
          Text('尚未添加 HTTP 协议 TTS 引擎').fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
            .width('100%').padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, bottom: 12 });
        }
      }
      ForEach(this.httpEngineRows(), (row: EngineRowUi): void => {
        ListItem() {
          this.engineRow(row)
        }
      }, (row: EngineRowUi): string => row.key);
      ListItem() {
        this.sectionTitle('系统 TTS')
      }
      ForEach(this.systemEngineRows(), (row: EngineRowUi): void => {
        ListItem() {
          this.engineRow(row)
        }
      }, (row: EngineRowUi): string => row.key);
    }
    .width('100%').layoutWeight(1).scrollBar(BarState.Off)
    .padding({ left: 16, right: 16, top: 8, bottom: 96 });
  }

  // ───────────────────────── FAB ─────────────────────────

  @Builder
  fabButton() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: this.selectedTab === CloudTtsTab.Engines ? 'add' : 'recordVoiceOver',
        glyphSize: 24,
        tint: '#FFFFFF'
      })
    }
    .width(56).height(56).borderRadius(16)
    .backgroundColor(this.accent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .accessibilityText(this.selectedTab === CloudTtsTab.Engines ? Strings.get('cloud_tts_add_engine') : Strings.get('cloud_tts_add_voice'))
    .onClick(() => {
      if (this.selectedTab === CloudTtsTab.Engines) {
        this.addEngineSheetVisible = true;
        return;
      }
      this.openVoicePicker();
    });
  }

  @Builder
  batchFab() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'selectAll', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(56).height(56).borderRadius(16)
    .backgroundColor(this.accent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .accessibilityText('批量操作')
    .bindPopup(this.batchMenuVisible, {
      builder: this.batchMenuPanel,
      placement: Placement.Top,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: MENU_WIDTH,
      onStateChange: (event: PopupStateChangeParam) => {
        this.batchMenuVisible = event.isVisible;
      }
    })
    .onClick(() => { this.batchMenuVisible = !this.batchMenuVisible; });
  }

  @Builder
  batchMenuPanel() {
    UiMenuPanel({
      items: [
        { key: 'all', title: Strings.get('select_all') },
        { key: 'pool', title: `添加到声音池（${this.selectedVoiceIds.length}）` },
        { key: 'delete', title: `删除选中（${this.selectedVoiceIds.length}）` },
        { key: 'cancel', title: '取消' }
      ] as UiMenuItem[],
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.batchMenuVisible = false;
        if (key === 'all') { this.toggleAllRemovable(); return; }
        if (key === 'cancel') {
          this.voiceBatchMode = false;
          this.selectedVoiceIds = [];
          return;
        }
        if (key === 'pool') {
          void this.openPoolPicker(this.selectedVoiceIds);
          return;
        }
        if (key === 'delete') {
          if (this.selectedVoiceIds.length === 0) {
            this.onMessage(Strings.get('cloud_tts_select_voice_first'));
            return;
          }
          this.deleteVoiceDialogIds = this.selectedVoiceIds;
          this.deleteVoiceDialogVisible = true;
        }
      }
    });
  }

  // ───────────────────────── 添加引擎选择弹层 ─────────────────────────

  @Builder
  addEngineSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.addEngineSheetVisible = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Text(Strings.get('speak_engine')).fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).width('100%')
          .textAlign(TextAlign.Center).padding({ bottom: 16 });
        Column() {
          this.optionCard('cloud', Strings.get('cloud_tts_add_engine'), () => {
            this.addEngineSheetVisible = false;
            this.openEngineEditorNew();
          })
          this.optionCard('recordVoiceOver', Strings.get('cloud_tts_add_http_engine'), () => {
            this.addEngineSheetVisible = false;
            this.openSourceEditor(null);
          })
        }.width('100%').padding({ left: 16, right: 16, bottom: 24 });
      }
      .width('100%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }

  @Builder
  optionCard(icon: AppGlyphName, title: string, onTap: () => void) {
    Row() {
      Stack() {
        AppGlyph({ name: icon, glyphSize: 22, tint: this.accent })
      }
      .width(40).height(40).borderRadius(20).backgroundColor(this.surfaceTertiary);
      Text(title).fontSize(BODY_MEDIUM).fontColor(this.textPrimary).margin({ left: 12 }).layoutWeight(1);
    }
    .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
    .backgroundColor(this.surfaceSecondary).borderRadius(ROW_CORNER).margin({ bottom: ROW_GAP })
    .accessibilityGroup(true)
    .onClick(onTap);
  }

  // ───────────────────────── 引擎编辑弹层 ─────────────────────────

  private openEngineEditorNew(): void {
    this.editingEngineId = '';
    this.formName = 'MiMo';
    this.formProvider = CloudTtsProviderType.Mimo;
    this.formBaseUrl = '';
    this.formApiKey = '';
    this.formSecretKey = '';
    this.formRegion = '';
    this.formCustomRegion = false;
    this.formAppId = '';
    this.formModel = cloudTtsProviderProfile(CloudTtsProviderType.Mimo).defaultModel;
    this.formOptionsJson = '{}';
    this.testing = false;
    this.engineEditorVisible = true;
  }

  private openEngineEditorById(id: string): void {
    const engine = this.cloudEngines.find((item: CloudTtsEngine): boolean => item.id === id);
    if (engine === undefined) {
      this.onMessage(Strings.get('cloud_tts_engine_missing'));
      return;
    }
    this.editingEngineId = engine.id;
    this.formName = engine.name;
    this.formProvider = engine.provider;
    this.formBaseUrl = engine.baseUrl;
    this.formApiKey = engine.apiKey;
    this.formSecretKey = engine.secretKey;
    this.formRegion = engine.region;
    const profile = cloudTtsProviderProfile(engine.provider);
    this.formCustomRegion = engine.region.length > 0 && profile.regionOptions.indexOf(engine.region) < 0;
    this.formAppId = engine.appId;
    this.formModel = engine.model;
    this.formOptionsJson = engine.optionsJson.length > 0 ? engine.optionsJson : '{}';
    this.testing = false;
    this.engineEditorVisible = true;
  }

  /** 切换 provider：名称/模型/区域按上游 `copy(provider = ..., name = ..., model = ..., region = ...)` 重置。 */
  private switchProvider(provider: CloudTtsProviderType): void {
    const oldProfile = cloudTtsProviderProfile(this.formProvider);
    const nextProfile = cloudTtsProviderProfile(provider);
    const nameEmpty = this.formName.trim().length === 0 || this.formName === oldProfile.displayName;
    this.formProvider = provider;
    if (nameEmpty) {
      this.formName = nextProfile.displayName;
    }
    this.formModel = nextProfile.defaultModel;
    this.formRegion = nextProfile.regionOptions.length > 0 ? nextProfile.regionOptions[0] ?? '' : '';
    this.formCustomRegion = false;
  }

  /** 上游 `buildEngine()` 的校验顺序，逐条照抄。 */
  private buildEngine(): CloudTtsEngine | null {
    if (this.formName.trim().length === 0) {
      this.onMessage('请填写引擎名称');
      return null;
    }
    if (this.formApiKey.trim().length === 0) {
      this.onMessage('请填写 API Key');
      return null;
    }
    if (this.formProvider === CloudTtsProviderType.AwsPolly && this.formSecretKey.trim().length === 0) {
      this.onMessage('请填写 Secret Access Key');
      return null;
    }
    const needsRegion = this.formProvider === CloudTtsProviderType.AzureSpeech ||
      this.formProvider === CloudTtsProviderType.AwsPolly;
    if (needsRegion && this.formRegion.trim().length === 0 && this.formBaseUrl.trim().length === 0) {
      this.onMessage('请填写区域或自定义 Base URL');
      return null;
    }
    if (this.formProvider === CloudTtsProviderType.Volcengine && this.formAppId.trim().length === 0) {
      this.onMessage('请填写 App ID');
      return null;
    }
    const now = Date.now();
    const existing = this.cloudEngines.find((item: CloudTtsEngine): boolean =>
      item.id === this.editingEngineId);
    const optionsJson = this.formOptionsJson.trim().length > 0 ? this.formOptionsJson.trim() : '{}';
    return {
      id: this.editingEngineId.length > 0 ? this.editingEngineId : `cloud-tts-${now}`,
      name: this.formName.trim(),
      provider: this.formProvider,
      baseUrl: this.formBaseUrl.trim(),
      apiKey: this.formApiKey.trim(),
      secretKey: this.formSecretKey.trim(),
      region: this.formRegion.trim(),
      appId: this.formAppId.trim(),
      model: this.formModel.trim(),
      optionsJson: optionsJson,
      enabled: existing === undefined ? true : existing.enabled,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
  }

  private saveEngine(): void {
    const engine = this.buildEngine();
    if (engine === null) {
      return;
    }
    this.onSaveEngine(engine);
    this.engineEditorVisible = false;
  }

  private testEngine(): void {
    const engine = this.buildEngine();
    if (engine === null) {
      return;
    }
    this.testing = true;
    this.onTestEngine(engine);
  }

  @Builder
  providerMenuPanel() {
    UiMenuPanel({
      items: CLOUD_TTS_PROVIDER_ORDER.map((provider: CloudTtsProviderType): UiMenuItem => {
        return {
          key: provider,
          title: cloudTtsProviderProfile(provider).displayName,
          selected: provider === this.formProvider
        } as UiMenuItem;
      }),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        this.switchProvider(cloudTtsProviderFromStorage(key));
      }
    });
  }

  @Builder
  regionMenuPanel() {
    UiMenuPanel({
      items: this.currentProfile().regionOptions.map((region: string): UiMenuItem => {
        return { key: region, title: region, selected: region === this.formRegion } as UiMenuItem;
      }).concat([{ key: '__custom__', title: Strings.get('cloud_tts_custom_region_action') } as UiMenuItem]),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        if (key === '__custom__') {
          this.formCustomRegion = true;
          this.formRegion = '';
          return;
        }
        this.formCustomRegion = false;
        this.formRegion = key;
      }
    });
  }

  @Builder
  modelMenuPanel() {
    UiMenuPanel({
      items: this.currentProfile().modelOptions.map((model: string): UiMenuItem => {
        return { key: model, title: model, selected: model === this.formModel } as UiMenuItem;
      }),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        this.formModel = key;
      }
    });
  }

  @Builder
  sheetField(label: string, value: string, placeholder: string, onInput: (text: string) => void) {
    Column() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary).width('100%');
      TextInput({ text: value, placeholder: placeholder })
        .fontSize(BODY_MEDIUM).fontColor(this.textPrimary).width('100%').height(48)
        .backgroundColor(this.surfaceTertiary).borderRadius(12).margin({ top: 6 })
        .onChange((text: string) => onInput(text));
    }.width('100%').alignItems(HorizontalAlign.Start).margin({ bottom: 12 });
  }

  @Builder
  sheetMenuButton(label: string, onTap: () => void) {
    Row() {
      Text(label).fontSize(BODY_MEDIUM).fontColor(this.textPrimary).layoutWeight(1)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
      AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.textTertiary });
    }
    .width('100%').constraintSize({ minHeight: 48 })
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.surfaceTertiary).borderRadius(12).margin({ bottom: 12 })
    .accessibilityGroup(true)
    .onClick(onTap);
  }

  @Builder
  engineEditorSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.engineEditorVisible = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Row() {
          Text('关闭').fontSize(LABEL_LARGE).fontColor(this.textSecondary)
            .onClick(() => { this.engineEditorVisible = false; });
          Text(this.editingEngineId.length > 0 ? '编辑云 TTS 引擎' : '新增云 TTS 引擎')
            .fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).layoutWeight(1).textAlign(TextAlign.Center);
          Text('保存').fontSize(LABEL_LARGE).fontColor(this.accent)
            .onClick(() => this.saveEngine());
        }.width('100%').padding({ left: 16, right: 16, bottom: 16 });
        Scroll() {
          Column() {
            this.sheetMenuButton(this.currentProfile().displayName, () => {
              this.activeMenu = 'provider';
            })
            this.sheetField(Strings.get('cloud_tts_engine_name'), this.formName, '例如 MiMo', (text: string) => { this.formName = text; })
            this.sheetField(Strings.get('cloud_tts_custom_base_url'), this.formBaseUrl, '留空使用默认地址',
              (text: string) => { this.formBaseUrl = text; })
            this.sheetField(this.currentProfile().apiKeyLabel, this.formApiKey, '必填',
              (text: string) => { this.formApiKey = text; })
            if (this.formProvider === CloudTtsProviderType.AwsPolly) {
              this.sheetField('Secret Access Key', this.formSecretKey, '必填',
                (text: string) => { this.formSecretKey = text; })
            }
            if (this.currentProfile().regionOptions.length > 0) {
              this.sheetMenuButton(
                this.formRegion.length > 0 ? `区域：${this.formRegion}` : '区域：请选择',
                () => { this.activeMenu = 'region'; })
            }
            if (this.formCustomRegion) {
              this.sheetField(Strings.get('cloud_tts_custom_region'), this.formRegion, '例如 eastasia',
                (text: string) => { this.formRegion = text; })
            }
            if (this.formProvider === CloudTtsProviderType.Volcengine) {
              this.sheetField('App ID', this.formAppId, '必填', (text: string) => { this.formAppId = text; })
            }
            if (this.currentProfile().modelOptions.length > 0) {
              this.sheetMenuButton(
                `合成引擎：${this.formModel.length > 0 ? this.formModel : 'neural'}`,
                () => { this.activeMenu = 'model'; })
            } else {
              this.sheetField(this.currentProfile().modelLabel, this.formModel, '可留空',
                (text: string) => { this.formModel = text; })
            }
            if (this.formProvider === CloudTtsProviderType.Volcengine) {
              this.sheetField(Strings.get('cloud_tts_options_json'), this.formOptionsJson, '{}',
                (text: string) => { this.formOptionsJson = text; })
            }
            Row() {
              Text(this.testing ? '测试中…' : Strings.get('cloud_tts_connection_test')).fontSize(LABEL_LARGE)
                .fontColor(this.testing ? this.textTertiary : this.accent)
                .width('100%').textAlign(TextAlign.Center).constraintSize({ minHeight: 48 })
                .backgroundColor(this.surfaceTertiary).borderRadius(12)
                .onClick(() => { if (!this.testing) { this.testEngine(); } });
            }.width('100%').margin({ bottom: 24 });
          }.width('100%').padding({ left: 16, right: 16 });
        }.layoutWeight(1).scrollBar(BarState.Off);
      }
      .width('100%').height('86%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }

  // ───────────────────────── 音色预设编辑弹层 ─────────────────────────

  private effectivePreviewText(): string {
    return this.previewText.length > 0 ? this.previewText : Strings.get('cloud_tts_voice_preview_text');
  }

  /** 打开引擎选择器（音色页 FAB / 添加音色预设）。 */
  private openVoicePicker(): void {
    this.enginePickerVisible = true;
  }

  /** 上游 `addVoice(engineType, engineId)`：新建音色预设。 */
  private openVoiceEditorNew(engineType: string, engineId: string): void {
    this.editingVoiceId = '';
    this.voiceEngineType = engineType;
    this.voiceEngineId = engineId;
    this.voiceEngineName = this.engineName(engineType, engineId);
    this.voiceIdInput = '';
    this.voiceNameInput = '';
    this.voiceLocale = '';
    this.voiceStyle = '';
    this.voiceRole = '';
    this.voiceInstructions = '';
    this.voiceAutomaticEmotion = true;
    this.voiceCharacterPersonality = true;
    this.voiceThoughtPerformance = true;
    this.voiceSpeed = '1.0';
    this.voicePitch = '1.0';
    this.voiceVolume = '1.0';
    const formats = engineType === READ_ALOUD_VOICE_ENGINE_CLOUD
      ? this.formatOptionsFor(engineId)
      : [] as string[];
    this.voiceFormat = formats.length > 0 ? formats[0] ?? 'mp3' : 'mp3';
    this.voiceSearch = '';
    this.manualVoiceVisible = false;
    this.discoveredVoices = [];
    this.discovering = false;
    this.voiceEditorVisible = true;
    this.discoverVoices();
  }

  private formatOptionsFor(engineId: string): string[] {
    const engine = this.cloudEngines.find((item: CloudTtsEngine): boolean => item.id === engineId);
    if (engine === undefined) {
      return [];
    }
    return cloudTtsProviderProfile(engine.provider).audioFormats;
  }

  /** 上游 `editVoice(id)`：编辑既有音色预设。 */
  private openVoiceEditor(voice: ReadAloudVoice): void {
    this.editingVoiceId = voice.id;
    this.voiceEngineType = voice.engineType;
    this.voiceEngineId = voice.engineId;
    this.voiceEngineName = this.engineName(voice.engineType, voice.engineId);
    this.voiceIdInput = voice.speakerId;
    this.voiceNameInput = voice.displayName;
    this.voiceSearch = '';
    this.manualVoiceVisible = false;
    this.discovering = false;
    const config = parseVoiceConfig(voice.traitsJson);
    this.voiceLocale = config.locale;
    this.voiceStyle = config.style;
    this.voiceRole = config.role;
    this.voiceInstructions = config.instructions;
    this.voiceAutomaticEmotion = config.automaticEmotion !== false;
    this.voiceCharacterPersonality = config.characterPersonality !== false;
    this.voiceThoughtPerformance = config.thoughtPerformance !== false;
    this.voiceSpeed = `${config.speed}`;
    this.voicePitch = `${config.pitch}`;
    this.voiceVolume = `${config.volume}`;
    this.voiceFormat = config.format.length > 0 ? config.format : 'mp3';
    const catalog = parseEmotionCatalog(voice.emotionCatalogJson);
    this.discoveredVoices = [{
      id: voice.speakerId,
      label: voice.displayName,
      locale: config.locale,
      styles: catalog,
      roles: [] as string[]
    }];
    this.voiceEditorVisible = true;
  }

  /** 上游 `discoverVoices()`：拉在线目录；HTTP/系统引擎退化为单条默认音色。 */
  private async discoverVoices(): Promise<void> {
    const engineType = this.voiceEngineType;
    const engineId = this.voiceEngineId;
    if (engineType === READ_ALOUD_VOICE_ENGINE_HTTP || engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      this.discoveredVoices = [{
        id: DEFAULT_ENGINE_VOICE_ID,
        label: Strings.get('cloud_tts_default_voice'),
        locale: '',
        styles: [] as string[],
        roles: [] as string[]
      }];
      if (this.editingVoiceId.length === 0) {
        this.voiceIdInput = DEFAULT_ENGINE_VOICE_ID;
        this.voiceNameInput = this.voiceEngineName;
      }
      return;
    }
    this.discovering = true;
    try {
      const voices = await this.onFetchVoices(engineType, engineId);
      const mapped: DiscoveredVoiceUi[] = voices.map((voice: CloudTtsVoiceDescriptor): DiscoveredVoiceUi => {
        const parts = [voice.displayName, voice.locale, voice.gender]
          .filter((part: string): boolean => part.length > 0);
        return {
          id: voice.id,
          label: parts.join(' · '),
          locale: voice.locale,
          styles: voice.styles,
          roles: voice.roles
        };
      });
      this.discoveredVoices = mapped;
      if (mapped.length === 0) {
        this.onMessage('该引擎没有返回音色目录');
      }
    } catch (error) {
      this.onMessage(`获取音色失败：${error instanceof Error ? error.message : String(error)}`);
      this.discoveredVoices = [];
    } finally {
      this.discovering = false;
    }
  }

  /** 上游 `selectVoice(id)`：选中目录音色，重置 style/role。 */
  private selectDiscoveredVoice(id: string): void {
    if (this.editingVoiceId.length > 0) {
      this.onMessage('编辑既有音色时不能更换原生音色');
      return;
    }
    const voice = this.discoveredVoices.find((item: DiscoveredVoiceUi): boolean => item.id === id);
    if (voice === undefined) {
      return;
    }
    this.voiceIdInput = voice.id;
    const head = voice.label.indexOf(' · ');
    this.voiceNameInput = head >= 0 ? voice.label.substring(0, head) : voice.label;
    this.voiceLocale = voice.locale;
    this.voiceStyle = '';
    this.voiceRole = '';
  }

  private parseNumeric(text: string): number | null {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return null;
    }
    const value = Number(trimmed);
    if (Number.isNaN(value)) {
      return null;
    }
    return value;
  }

  /** 上游 `buildVoice()`：校验后构造一行音色（含 traitsJson 与情绪目录）。 */
  private buildVoice(): ReadAloudVoice | null {
    if (this.voiceIdInput.trim().length === 0) {
      this.onMessage(Strings.get('cloud_tts_select_voice_first'));
      return null;
    }
    const speakerId = this.voiceIdInput === DEFAULT_ENGINE_VOICE_ID ? '' : this.voiceIdInput.trim();
    const now = Date.now();
    const existing = this.voices.find((voice: ReadAloudVoice): boolean => voice.id === this.editingVoiceId);
    let traitsJson = '{}';
    if (this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const speed = this.parseNumeric(this.voiceSpeed);
      const pitch = this.parseNumeric(this.voicePitch);
      const volume = this.parseNumeric(this.voiceVolume);
      if (speed === null || pitch === null || volume === null) {
        this.onMessage(Strings.get('cloud_tts_numeric_voice_parameters'));
        return null;
      }
      const config: CloudTtsVoiceConfig = defaultCloudTtsVoiceConfig();
      config.locale = this.voiceLocale;
      config.style = this.voiceStyle;
      config.role = this.voiceRole;
      config.instructions = this.voiceInstructions.trim();
      config.automaticEmotion = this.voiceAutomaticEmotion;
      config.characterPersonality = this.voiceCharacterPersonality;
      config.thoughtPerformance = this.voiceThoughtPerformance;
      config.speed = speed;
      config.pitch = pitch;
      config.volume = volume;
      config.format = this.voiceFormat;
      traitsJson = JSON.stringify(config);
    } else if (this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      const speed = this.parseNumeric(this.voiceSpeed);
      const pitch = this.parseNumeric(this.voicePitch);
      if (speed === null || pitch === null) {
        this.onMessage(Strings.get('cloud_tts_numeric_voice_parameters'));
        return null;
      }
      if (speed < 0.1 || speed > 4 || pitch < 0.1 || pitch > 4) {
        this.onMessage('语速与音调需在 0.1 到 4 之间');
        return null;
      }
      const config: CloudTtsVoiceConfig = defaultCloudTtsVoiceConfig();
      config.speed = speed;
      config.pitch = pitch;
      traitsJson = JSON.stringify(config);
    }
    const styles = this.selectedDiscovered() === undefined
      ? [] as string[]
      : this.selectedDiscovered()?.styles ?? [];
    const displayName = this.voiceNameInput.trim().length > 0
      ? this.voiceNameInput.trim()
      : this.voiceEngineName;
    return {
      id: existing === undefined
        ? `voice:${now.toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`
        : existing.id,
      engineType: this.voiceEngineType,
      engineId: this.voiceEngineId,
      speakerId: speakerId,
      displayName: displayName,
      traitsJson: traitsJson,
      emotionCatalogJson: JSON.stringify(styles),
      managedBy: existing === undefined ? 'user' : existing.managedBy,
      enabled: existing === undefined ? true : existing.enabled,
      available: true,
      excluded: existing === undefined ? false : existing.excluded,
      revision: existing === undefined ? 1 : existing.revision + 1,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
  }

  private saveVoice(): void {
    const voice = this.buildVoice();
    if (voice === null) {
      return;
    }
    this.onSaveVoice(voice);
    this.voiceEditorVisible = false;
  }

  private previewVoice(): void {
    if (this.voiceIdInput.trim().length === 0) {
      this.onMessage(Strings.get('cloud_tts_select_voice_first'));
      return;
    }
    const voice = this.buildVoice();
    if (voice === null) {
      return;
    }
    this.onPreviewVoice(voice, this.effectivePreviewText());
  }

  /** 风格候选（上游 `cloud_tts_style_value` 下拉：默认 + 该音色的 styles）。 */
  private styleMenuItems(): UiMenuItem[] {
    const selected = this.selectedDiscovered();
    const styles = selected === undefined ? [] as string[] : selected.styles;
    const head: UiMenuItem[] = [{ key: '', title: '默认', selected: this.voiceStyle.length === 0 }];
    return head.concat(styles.map((style: string): UiMenuItem => {
      return { key: style, title: style, selected: style === this.voiceStyle };
    }));
  }

  @Builder
  styleMenuPanel() {
    UiMenuPanel({
      items: this.styleMenuItems(),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        this.voiceStyle = key;
      }
    });
  }

  /** 角色风格候选（上游 `cloud_tts_role_value` 下拉：默认 + 该音色的 roles）。 */
  private roleMenuItems(): UiMenuItem[] {
    const selected = this.selectedDiscovered();
    const roles = selected === undefined ? [] as string[] : selected.roles;
    const head: UiMenuItem[] = [{ key: '', title: '默认', selected: this.voiceRole.length === 0 }];
    return head.concat(roles.map((role: string): UiMenuItem => {
      return { key: role, title: role, selected: role === this.voiceRole };
    }));
  }

  @Builder
  roleMenuPanel() {
    UiMenuPanel({
      items: this.roleMenuItems(),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        this.voiceRole = key;
      }
    });
  }

  @Builder
  formatMenuPanel() {
    UiMenuPanel({
      items: this.formatOptions().map((format: string): UiMenuItem => {
        return { key: format, title: format, selected: format === this.voiceFormat } as UiMenuItem;
      }),
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.activeMenu = '';
        this.voiceFormat = key;
      }
    });
  }

  @Builder
  switchRow(title: string, detail: string, checked: boolean, onToggle: (next: boolean) => void) {
    Row() {
      Column() {
        Text(title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary);
        Text(detail).fontSize(LABEL_SMALL).fontColor(this.textTertiary).margin({ top: 2 });
      }.layoutWeight(1).alignItems(HorizontalAlign.Start);
      Toggle({ type: ToggleType.Switch, isOn: checked })
        .selectedColor(this.accent)
        .onChange((isOn: boolean) => onToggle(isOn));
    }
    .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
    .backgroundColor(this.surfaceTertiary).borderRadius(ROW_CORNER).margin({ bottom: 12 });
  }

  @Builder
  voiceEditorSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.voiceEditorVisible = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Row() {
          Text('关闭').fontSize(LABEL_LARGE).fontColor(this.textSecondary)
            .onClick(() => { this.voiceEditorVisible = false; });
          Text(this.editingVoiceId.length > 0 ? '编辑音色预设' : '新增音色预设')
            .fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).layoutWeight(1).textAlign(TextAlign.Center);
          Text('保存').fontSize(LABEL_LARGE)
            .fontColor(this.voiceIdInput.trim().length > 0 ? this.accent : this.textTertiary)
            .onClick(() => {
              if (this.voiceIdInput.trim().length > 0) { this.saveVoice(); }
            });
        }.width('100%').padding({ left: 16, right: 16, bottom: 16 });
        Scroll() {
          Column() {
            if (this.voiceEngineId.length > 0 || this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
              this.sectionTitle('音色');
            }
            if (this.editingVoiceId.length === 0 && this.discoveredVoices.length > 0) {
              TextInput({ text: this.voiceSearch, placeholder: Strings.get('cloud_tts_search_voice') })
                .fontSize(BODY_MEDIUM).fontColor(this.textPrimary).width('100%').height(48)
                .backgroundColor(this.surfaceTertiary).borderRadius(12).margin({ bottom: 12 })
                .onChange((text: string) => { this.voiceSearch = text; });
            }
            if (this.discovering) {
              Text(Strings.get('cloud_tts_loading_voices')).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
                .width('100%').padding({ top: 12, bottom: 12 });
            }
            if (this.editingVoiceId.length === 0 && this.discoveredVoices.length > 0 &&
              this.filteredDiscovered().length === 0) {
              Text(Strings.get('cloud_tts_no_matching_voice')).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
                .width('100%').padding({ top: 12, bottom: 12 });
            }
            if (this.editingVoiceId.length > 0) {
              Row() {
                Column() {
                  Text(this.voiceNameInput.length > 0 ? this.voiceNameInput : this.voiceIdInput)
                    .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary).maxLines(1);
                  Text(`${this.voiceIdInput} | 当前音色`).fontSize(LABEL_SMALL)
                    .fontColor(this.textTertiary).margin({ top: 2 });
                }.layoutWeight(1).alignItems(HorizontalAlign.Start);
              }
              .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
              .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
              .backgroundColor(this.surfaceTertiary).borderRadius(ROW_CORNER).margin({ bottom: 12 });
            } else {
              ForEach(this.filteredDiscovered(), (voice: DiscoveredVoiceUi): void => {
                Row() {
                  Column() {
                    Text(voice.label.length > 0 ? voice.label : voice.id)
                      .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary).maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis });
                    Text(`${voice.id}${voice.id === this.voiceIdInput ? ' | 已选择' : ''}`)
                      .fontSize(LABEL_SMALL).fontColor(this.textTertiary).margin({ top: 2 })
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start);
                  if (voice.id === this.voiceIdInput) {
                    AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.accent });
                  }
                }
                .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
                .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
                .backgroundColor(this.surfaceTertiary).borderRadius(ROW_CORNER).margin({ bottom: ROW_GAP })
                .onClick(() => this.selectDiscoveredVoice(voice.id));
              }, (voice: DiscoveredVoiceUi): string => `${voice.id}|${voice.locale}`);
            }
            if (this.voiceProfile() !== null && this.voiceProfile()?.voiceCatalogType !== 'built_in') {
              Row() {
                Text(Strings.get('cloud_tts_refresh_catalog')).fontSize(LABEL_LARGE).fontColor(this.accent)
                  .width('100%').textAlign(TextAlign.Center).constraintSize({ minHeight: 48 })
                  .backgroundColor(this.surfaceTertiary).borderRadius(12)
                  .onClick(() => { this.discoverVoices(); });
              }.width('100%').margin({ bottom: 12 });
            }
            if (this.editingVoiceId.length === 0 && this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
              Row() {
                Text(this.manualVoiceVisible ? '隐藏手动输入' : Strings.get('cloud_tts_manual_voice_action'))
                  .fontSize(LABEL_LARGE).fontColor(this.accent).width('100%')
                  .textAlign(TextAlign.Center).constraintSize({ minHeight: 48 })
                  .backgroundColor(this.surfaceTertiary).borderRadius(12)
                  .onClick(() => { this.manualVoiceVisible = !this.manualVoiceVisible; });
              }.width('100%').margin({ bottom: 12 });
              if (this.manualVoiceVisible) {
                this.sheetField(Strings.get('cloud_tts_native_voice_id'), this.voiceIdInput, '例如 zh_female_xxx',
                  (text: string) => { this.voiceIdInput = text; })
                Text(Strings.get('cloud_tts_manual_voice_hint'))
                  .fontSize(LABEL_SMALL).fontColor(this.textTertiary).width('100%')
                  .margin({ bottom: 12 });
              }
            }
            this.sectionTitle(Strings.get('cloud_tts_step_preset'));
            this.sheetField('预设名称', this.voiceNameInput, '留空用引擎名',
              (text: string) => { this.voiceNameInput = text; });
            if (this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
              if (this.hasDiscoveredStyles()) {
                this.sheetMenuButton(
                  this.voiceStyle.length > 0 ? `风格/情感：${this.voiceStyle}` : '风格/情感：默认',
                  () => { this.activeMenu = 'style'; })
              }
              if (this.hasDiscoveredRoles()) {
                this.sheetMenuButton(
                  this.voiceRole.length > 0 ? `角色风格：${this.voiceRole}` : '角色风格：默认',
                  () => { this.activeMenu = 'role'; })
              }
              this.sheetField(Strings.get('cloud_tts_instructions'), this.voiceInstructions, '可留空',
                (text: string) => { this.voiceInstructions = text; })
              this.switchRow(Strings.get('cloud_tts_automatic_emotion'), Strings.get('cloud_tts_automatic_emotion_summary'),
                this.voiceAutomaticEmotion, (next: boolean) => { this.voiceAutomaticEmotion = next; })
              this.switchRow(Strings.get('cloud_tts_character_personality'), Strings.get('cloud_tts_character_personality_summary'),
                this.voiceCharacterPersonality, (next: boolean) => { this.voiceCharacterPersonality = next; })
              this.switchRow(Strings.get('cloud_tts_thought_performance'), Strings.get('cloud_tts_thought_performance_summary'),
                this.voiceThoughtPerformance, (next: boolean) => { this.voiceThoughtPerformance = next; })
              this.sheetField('语速', this.voiceSpeed, '1.0', (text: string) => { this.voiceSpeed = text; })
              this.sheetField(Strings.get('cloud_tts_pitch'), this.voicePitch, '1.0', (text: string) => { this.voicePitch = text; })
              this.sheetField('音量', this.voiceVolume, '1.0', (text: string) => { this.voiceVolume = text; })
              if (this.formatOptions().length > 0) {
                this.sheetMenuButton(`音频格式：${this.voiceFormat}`, () => { this.activeMenu = 'format'; })
              }
            } else if (this.voiceEngineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
              Text(Strings.get('cloud_tts_system_defaults_hint')).fontSize(LABEL_SMALL).fontColor(this.textTertiary)
                .width('100%').margin({ bottom: 12 });
              this.sheetField('语速倍数', this.voiceSpeed, '1.0',
                (text: string) => { this.voiceSpeed = text; })
              this.sheetField('音调倍数', this.voicePitch, '1.0',
                (text: string) => { this.voicePitch = text; })
            } else {
              Text(Strings.get('cloud_tts_http_voice_hint'))
                .fontSize(LABEL_SMALL).fontColor(this.textTertiary).width('100%')
                .margin({ bottom: 12 });
            }
            if (this.voiceEngineType !== READ_ALOUD_VOICE_ENGINE_HTTP) {
              Row() {
                Text(Strings.get('cloud_tts_preview')).fontSize(LABEL_LARGE)
                  .fontColor(this.voiceIdInput.trim().length > 0 ? this.accent : this.textTertiary)
                  .width('100%').textAlign(TextAlign.Center).constraintSize({ minHeight: 48 })
                  .backgroundColor(this.surfaceTertiary).borderRadius(12)
                  .onClick(() => {
                    if (this.voiceIdInput.trim().length > 0) { this.previewVoice(); }
                  });
              }.width('100%').margin({ bottom: 24 });
            }
          }.width('100%').padding({ left: 16, right: 16 });
        }.layoutWeight(1).scrollBar(BarState.Off);
      }
      .width('100%').height('90%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }

  // ───────────────────────── 引擎选择器 ─────────────────────────

  @Builder
  enginePickerSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.enginePickerVisible = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Row() {
          Text('关闭').fontSize(LABEL_LARGE).fontColor(this.textSecondary)
            .onClick(() => { this.enginePickerVisible = false; });
          Text(Strings.get('cloud_tts_select_engine')).fontSize(TITLE_MEDIUM).fontColor(this.textPrimary)
            .layoutWeight(1).textAlign(TextAlign.Center);
          Text('').width(32);
        }.width('100%').padding({ left: 16, right: 16, bottom: 16 });
        Scroll() {
          Column() {
            ForEach(this.engineOptions(), (option: EngineOptionUi): void => {
              Row() {
                Column() {
                  Text(option.title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary)
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
                  Text(option.summary).fontSize(LABEL_SMALL).fontColor(this.textTertiary)
                    .margin({ top: 2 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
                }.layoutWeight(1).alignItems(HorizontalAlign.Start);
              }
              .width('100%').constraintSize({ minHeight: ROW_MIN_HEIGHT })
              .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
              .backgroundColor(this.surfaceTertiary).borderRadius(ROW_CORNER).margin({ bottom: ROW_GAP })
              .accessibilityGroup(true)
              .onClick(() => {
                this.enginePickerVisible = false;
                this.openVoiceEditorNew(option.engineType, option.engineId);
              });
            }, (option: EngineOptionUi): string => option.key);
          }.width('100%').padding({ left: 16, right: 16, bottom: 24 });
        }.layoutWeight(1).scrollBar(BarState.Off);
      }
      .width('100%').height('70%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }

  // ───────────────────────── 试听文本对话框 ─────────────────────────

  @Builder
  previewTextDialog() {
    AppAlertDialog({
      title: Strings.get('cloud_tts_preview_text_title'),
      text: Strings.get('cloud_tts_preview_text_summary'),
      confirmText: Strings.get('dialog_confirm'),
      dismissText: '取消',
      onConfirm: () => {
        this.previewTextVisible = false;
      },
      content: this.previewTextContent
    });
  }

  @Builder
  previewTextContent() {
    Column() {
      TextInput({ text: this.previewText, placeholder: this.effectivePreviewText() })
        .fontSize(BODY_MEDIUM).fontColor(this.textPrimary).width('100%').height(96)
        .backgroundColor(this.surfaceTertiary).borderRadius(12).margin({ top: 8, bottom: 12 })
        .onChange((text: string) => { this.previewText = text; });
      Row() {
        Text(Strings.get('cloud_tts_preview')).fontSize(LABEL_LARGE).fontColor(this.accent).width('100%')
          .textAlign(TextAlign.Center).constraintSize({ minHeight: 44 })
          .backgroundColor(this.surfaceTertiary).borderRadius(12)
          .onClick(() => {
            const voice = this.voiceById(this.previewVoiceId);
            if (voice !== undefined) {
              this.onPreviewVoice(voice, this.effectivePreviewText());
            }
          });
      }.width('100%');
    }.width('100%');
  }

  // ───────────────── TTS 导入三弹层（对齐上游 CloudTtsScreen.kt:485-520） ─────────────────

  /** 第一步：上游 `FilePickerSheet`——系统文件 / 手动输入，allowExtensions=[json,txt]。 */
  @Builder
  importPickerSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.importPickerVisible = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Text(Strings.get('import_tts')).fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).width('100%')
          .textAlign(TextAlign.Center).padding({ bottom: 16 });
        Column() {
          this.optionCard('uploadFile', Strings.get('sys_file_picker'), () => {
            this.importFromSysFile();
          })
          this.optionCard('edit', Strings.get('manual_input'), () => {
            this.importPickerVisible = false;
            this.importUrlInputVisible = true;
          })
        }.width('100%').padding({ left: 16, right: 16, bottom: 24 });
      }
      .width('100%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }

  /** 第二步：上游 `SourceInputDialog`（网络导入），带 TextField，确认时只在非空时回调。 */
  @Builder
  sourceInputDialog() {
    // AppAlertDialog 自带全屏遮罩，与 previewTextDialog/deleteEngineDialog 一致，无需自包 Stack。
    AppAlertDialog({
      title: Strings.get('import_on_line'),
      confirmText: Strings.get('dialog_confirm'),
      dismissText: '取消',
      confirmEnabled: this.importUrlInput.trim().length > 0,
      onConfirm: () => {
        const text = this.importUrlInput.trim();
        this.importUrlInputVisible = false;
        this.importUrlInput = '';
        if (text.length > 0) {
          this.startImport(text);
        }
      },
      onDismiss: () => {
        this.importUrlInputVisible = false;
        this.importUrlInput = '';
      },
      content: this.sourceInputContent
    });
  }

  @Builder
  sourceInputContent() {
    TextInput({ text: this.importUrlInput, placeholder: '请输入 URL 或 JSON' })
      .fontSize(BODY_MEDIUM).fontColor(this.textPrimary).width('100%').height(96)
      .backgroundColor(this.surfaceTertiary).borderRadius(12).margin({ top: 4 })
      .onChange((text: string) => { this.importUrlInput = text; });
  }

  /** 第三步：上游 `BatchImportDialog` 勾选面板，复用五导入容器共享的 `ImportRulesPanel`。 */
  @Builder
  importPanelSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.onImportPanelIntent(importRulesIntentCancel()); });
      Column() {
        ImportRulesPanel({
          title: Strings.get('import_tts'),
          state: this.importState,
          onIntent: (intent: ImportRulesIntent): void => { this.onImportPanelIntent(intent); }
        })
      }
      .width('100%').height('70%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .clip(true);
    }
    .width('100%').height('100%');
  }

  /** 勾选面板意图：取消 / 勾选 / 全选 / 确认都交给导入容器，效果由 onImportEffect 处理。 */
  private onImportPanelIntent(intent: ImportRulesIntent): void {
    if (intent.kind === ImportRulesIntentKind.Cancel) {
      this.importPanelVisible = false;
    }
    this.importVM.onIntent(intent);
  }

  // ───────────────────────── HTTP 源编辑（沿用批 8 字段） ─────────────────────────

  private openSourceEditor(source: HttpTts | null): void {
    if (source === null) {
      this.editingSourceId = 0;
      this.sourceFormName = '';
      this.sourceFormUrl = '';
      this.sourceFormContentType = '';
      this.sourceFormSpeed = 5;
      this.sourceFormTextParam = 'text';
      this.sourceFormSpeedParam = 'speed';
      this.sourceFormToneParam = 'tone';
      this.sourceFormHeader = '';
      this.sourceFormLoginUrl = '';
      this.sourceFormLoginUi = '';
      this.sourceFormLoginCheckJs = '';
      this.sourceFormJsLib = '';
    } else {
      this.editingSourceId = source.id;
      this.sourceFormName = source.name;
      this.sourceFormUrl = source.url;
      this.sourceFormContentType = source.contentType ?? '';
      this.sourceFormSpeed = source.speed === undefined ? 5 : source.speed;
      this.sourceFormTextParam = source.textParam === undefined ? 'text' : source.textParam;
      this.sourceFormSpeedParam = source.speedParam === undefined ? 'speed' : source.speedParam;
      this.sourceFormToneParam = source.toneParam === undefined ? 'tone' : source.toneParam;
      this.sourceFormHeader = source.header ?? '';
      this.sourceFormLoginUrl = source.loginUrl ?? '';
      this.sourceFormLoginUi = source.loginUi ?? '';
      this.sourceFormLoginCheckJs = source.loginCheckJs ?? '';
      this.sourceFormJsLib = source.jsLib ?? '';
    }
    this.showSourceEditor = true;
  }

  private saveSource(): void {
    if (this.sourceFormName.trim().length === 0 || this.sourceFormUrl.trim().length === 0) {
      this.onMessage('名称与 URL 不能为空');
      return;
    }
    const source: HttpTts = {
      id: this.editingSourceId === 0 ? Date.now() : this.editingSourceId,
      name: this.sourceFormName.trim(),
      url: this.sourceFormUrl.trim(),
      contentType: this.sourceFormContentType.trim().length > 0 ? this.sourceFormContentType.trim() : undefined,
      speed: this.sourceFormSpeed,
      synthesisThreadCount: 1,
      lastUpdateTime: Date.now(),
      textParam: this.sourceFormTextParam,
      speedParam: this.sourceFormSpeedParam,
      toneParam: this.sourceFormToneParam,
      // 空串写 undefined，对齐上游 CloudTtsScreen.kt:675-679 的 ifBlank { null }
      header: this.sourceFormHeader.trim().length > 0 ? this.sourceFormHeader.trim() : undefined,
      loginUrl: this.sourceFormLoginUrl.trim().length > 0 ? this.sourceFormLoginUrl.trim() : undefined,
      loginUi: this.sourceFormLoginUi.trim().length > 0 ? this.sourceFormLoginUi.trim() : undefined,
      loginCheckJs: this.sourceFormLoginCheckJs.trim().length > 0 ? this.sourceFormLoginCheckJs : undefined,
      jsLib: this.sourceFormJsLib.trim().length > 0 ? this.sourceFormJsLib : undefined
    };
    this.onSaveSource(source);
    this.showSourceEditor = false;
  }

  @Builder
  sourceEditorSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => { this.showSourceEditor = false; });
      Column() {
        Row().width(32).height(4).backgroundColor(this.outlineVariant).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 });
        Row() {
          Text('关闭').fontSize(LABEL_LARGE).fontColor(this.textSecondary)
            .onClick(() => { this.showSourceEditor = false; });
          Text(this.editingSourceId === 0 ? '新增 HTTP TTS 引擎' : '编辑 HTTP TTS 引擎')
            .fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).layoutWeight(1).textAlign(TextAlign.Center);
          Text('保存').fontSize(LABEL_LARGE).fontColor(this.accent)
            .onClick(() => this.saveSource());
        }.width('100%').padding({ left: 16, right: 16, bottom: 16 });
        Scroll() {
          Column() {
            this.sheetField('名称', this.sourceFormName, '必填', (text: string) => { this.sourceFormName = text; })
            this.sheetField('URL 模板', this.sourceFormUrl, '必填', (text: string) => { this.sourceFormUrl = text; })
            this.sheetField('Content-Type（可选）', this.sourceFormContentType, '可留空',
              (text: string) => { this.sourceFormContentType = text; })
            this.sheetField(Strings.get('source_http_header'), this.sourceFormHeader, '可留空',
              (text: string) => { this.sourceFormHeader = text; })
            this.sheetField('登录地址（loginUrl）', this.sourceFormLoginUrl, '可留空',
              (text: string) => { this.sourceFormLoginUrl = text; })
            this.sheetField('登录界面（loginUi）', this.sourceFormLoginUi, '可留空',
              (text: string) => { this.sourceFormLoginUi = text; })
            this.sheetField('文本参数名', this.sourceFormTextParam, 'text',
              (text: string) => { this.sourceFormTextParam = text; })
            this.sheetField('语速参数名', this.sourceFormSpeedParam, 'speed',
              (text: string) => { this.sourceFormSpeedParam = text; })
            this.sheetField('音调参数名', this.sourceFormToneParam, 'tone',
              (text: string) => { this.sourceFormToneParam = text; })
            this.sheetField(Strings.get('login_check_js'), this.sourceFormLoginCheckJs, '可留空',
              (text: string) => { this.sourceFormLoginCheckJs = text; })
            this.sheetField('jsLib', this.sourceFormJsLib, '可留空',
              (text: string) => { this.sourceFormJsLib = text; })
            Column() {
              Text(`源语速：${this.sourceFormSpeed}`).fontSize(LABEL_MEDIUM).fontColor(this.textTertiary)
                .width('100%');
              Slider({ value: this.sourceFormSpeed, min: 0, max: 80, step: 1 })
                .width('100%').selectedColor(this.accent)
                .onChange((value: number) => { this.sourceFormSpeed = Math.round(value); });
            }.width('100%').alignItems(HorizontalAlign.Start).margin({ bottom: 12 });
            Text('URL 模板里的 {{...}} 用六变量求值（speakText/speakSpeed/currentToneID/currentSpeakerName/' +
              'currentEmotionName/currentEmotionTag），也可写 @js: 或 <js> 整段脚本，与上游 analyzeUrl 同口径。' +
              'loginCheckJs 在拿到响应后执行、可调 source.login() 与 java.getResponse() 重发并改写 Response；' +
              'jsLib 拼在脚本头部。登录态（loginHeader/loginInfo/variable）落在本地偏好 http_tts_login。' +
              'HTTP 源的音色只从导入的 speakersJson 同步，新增音色时选「引擎默认音色」（与上游一致，不运行时拉目录）。')
              .fontSize(LABEL_SMALL).fontColor(this.textTertiary).width('100%').margin({ bottom: 24 });
          }.width('100%').padding({ left: 16, right: 16 });
        }.layoutWeight(1).scrollBar(BarState.Off);
      }
      .width('100%').height('86%').backgroundColor(this.surfaceSecondary)
      .borderRadius({ topLeft: SHEET_CORNER, topRight: SHEET_CORNER })
      .alignItems(HorizontalAlign.Start);
    }
    .width('100%').height('100%');
  }


  // ───────────────────────── 添加到声音池（上游 CloudTtsIntent.RequestAddToPool） ─────────────────────────

  /**
   * 上游 `CloudTtsViewModel.openPoolPicker(ids)`：
   * 候选只取可移除的音色（`isRemovable`），`ids` 为空时用批量勾选那批；
   * 池列表先 `ensureSeeded()` 再 `listPools()`，映射成 (id, name, groupName, total)。
   */
  private async openPoolPicker(ids: string[]): Promise<void> {
    const candidates: Set<string> = new Set<string>();
    for (let index = 0; index < this.voices.length; index++) {
      const voice = this.voices[index];
      if (voice !== undefined && this.isRemovable(voice)) {
        candidates.add(voice.id);
      }
    }
    const raw = ids.length > 0 ? ids : this.selectedVoiceIds;
    const picked: string[] = raw.filter((id: string): boolean => candidates.has(id));
    if (picked.length === 0) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoicePoolStore.ensureSeeded(context);
    const pools = await VoicePoolStore.listPools(context);
    this.poolPickerVoiceIds = picked;
    // 上游只在单选时填 voiceLabel（`picked.singleOrNull()` 的 displayName）。
    const only = picked.length === 1 ? this.voiceById(picked[0] ?? '') : undefined;
    this.poolPickerVoiceLabel = only === undefined
      ? '' : (only.displayName.length > 0 ? only.displayName : only.speakerId);
    this.poolPickerPools = pools;
    this.batchMenuVisible = false;
    this.poolPickerVisible = true;
  }

  /** 上游 `CloudTtsViewModel.addVoicesToPool(poolId)`。 */
  private async confirmAddToPool(pool: CastPoolRow): Promise<void> {
    const added = await this.onAddVoicesToPool(pool.id, this.poolPickerVoiceIds);
    this.poolPickerVisible = false;
    this.poolPickerVoiceIds = [];
    this.poolPickerVoiceLabel = '';
    this.poolPickerPools = [];
    this.voiceBatchMode = false;
    this.selectedVoiceIds = [];
    if (added === 0) {
      this.onMessage(Strings.get('cloud_tts_add_to_pool_none'));
    } else {
      this.onMessage(`已把 ${added} 个音色加入「${pool.name}」`);
    }
  }

  @Builder
  poolPickerSheet() {
    Column() {
      Row() {
        Text(`添加到声音池（${this.poolPickerVoiceIds.length}）`)
          .fontSize(TITLE_MEDIUM).fontColor(this.textPrimary).layoutWeight(1);
        Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.accent)
          .padding(8).onClick(() => {
            this.poolPickerVisible = false;
            this.poolPickerVoiceIds = [];
            this.poolPickerVoiceLabel = '';
            this.poolPickerPools = [];
          });
      }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 8 });

      Column({ space: 8 }) {
        if (this.poolPickerVoiceLabel.length > 0) {
          Text(this.poolPickerVoiceLabel).fontSize(BODY_MEDIUM).fontColor(this.textTertiary)
            .width('100%');
        }
        if (this.poolPickerPools.length === 0) {
          Text(Strings.get('cloud_tts_no_pools'))
            .fontSize(BODY_MEDIUM).fontColor(this.textTertiary)
            .width('100%').padding({ top: 24, bottom: 24 });
        } else {
          Scroll() {
            Column({ space: 6 }) {
              ForEach(this.poolPickerPools, (pool: CastPoolRow) => {
                Row() {
                  Column() {
                    Text(pool.name).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary)
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
                    Text(this.poolDescription(pool)).fontSize(LABEL_SMALL).fontColor(this.textTertiary)
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis });
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1);
                }
                .width('100%')
                .padding({ left: 12, right: 12, top: 10, bottom: 10 })
                .borderRadius(12)
                .backgroundColor(this.surfaceSecondary)
                .onClick(() => { void this.confirmAddToPool(pool); });
              }, (pool: CastPoolRow) => `pool-${pool.id}`);
            }.width('100%');
          }
          .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
          .align(Alignment.Top)
          .constraintSize({ maxHeight: 480 });
        }
      }.width('100%').padding({ left: 16, right: 16, bottom: 16 });
    }
    .width('100%')
    .backgroundColor(this.surfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 });
  }

  /** 上游池项 description：`groupName · N 个音色`（空段跳过）。 */
  private poolDescription(pool: CastPoolRow): string {
    const parts: string[] = [];
    if (pool.groupName.length > 0) {
      parts.push(pool.groupName);
    }
    parts.push(`${pool.total} 个音色`);
    return parts.join(' · ');
  }

  // ───────────────────────── 删除确认 ─────────────────────────

  @Builder
  deleteVoiceDialog() {
    AppAlertDialog({
      title: '删除',
      text: this.deleteVoiceDialogIds.length > 1
        ? `确定删除选中的 ${this.deleteVoiceDialogIds.length} 个音色？`
        : `确定删除音色「${this.deleteVoiceTitle()}」？`,
      confirmText: '删除',
      dismissText: '取消',
      onConfirm: () => {
        const ids = this.deleteVoiceDialogIds;
        this.deleteVoiceDialogVisible = false;
        this.deleteVoiceDialogIds = [];
        if (ids.length === 1) {
          const first = ids[0];
          if (first !== undefined) { this.onDeleteVoice(first); }
        } else if (ids.length > 1) {
          this.onDeleteVoices(ids);
        }
        if (this.voiceBatchMode) {
          this.voiceBatchMode = false;
          this.selectedVoiceIds = [];
        }
      }
    });
  }

  private deleteVoiceTitle(): string {
    const first = this.deleteVoiceDialogIds[0];
    if (first === undefined) {
      return '';
    }
    const voice = this.voiceById(first);
    if (voice === undefined) {
      return '';
    }
    return voice.displayName.length > 0 ? voice.displayName : voice.speakerId;
  }

  @Builder
  deleteEngineDialog() {
    AppAlertDialog({
      title: '删除',
      text: '确定删除该云 TTS 引擎？其下音色会一并失效。',
      confirmText: '删除',
      dismissText: '取消',
      onConfirm: () => {
        const id = this.deleteEngineDialogId;
        this.deleteEngineDialogVisible = false;
        this.deleteEngineDialogId = '';
        if (id.length > 0) { this.onDeleteEngine(id); }
      }
    });
  }

  // ───────────────────────── 组装 ─────────────────────────

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('read_aloud_engines_and_voices'),
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot() },
          actions: () => { this.topActionsSlot() }
        })
        AppTabRow({
          titles: ['音色', Strings.get('cloud_tts_engines_tab')],
          selectedIndex: this.selectedTab,
          onSelect: (index: number) => {
            this.selectedTab = index;
            this.voiceBatchMode = false;
            this.selectedVoiceIds = [];
          }
        })
        if (this.selectedTab === CloudTtsTab.Voices) {
          this.voicesPage()
        } else {
          this.enginesPage()
        }
      }
      .width('100%').height('100%').backgroundColor(this.surfacePrimary);

      Column() {
        if (this.selectedTab === CloudTtsTab.Voices && this.voiceBatchMode) {
          this.batchFab()
        } else {
          this.fabButton()
        }
      }.margin({ right: 16, bottom: 24 });

      if (this.addEngineSheetVisible) { this.addEngineSheet() }
      if (this.engineEditorVisible) { this.engineEditorSheet() }
      if (this.voiceEditorVisible) { this.voiceEditorSheet() }
      if (this.enginePickerVisible) { this.enginePickerSheet() }
      if (this.showSourceEditor) { this.sourceEditorSheet() }
      if (this.previewTextVisible) { this.previewTextDialog() }
      if (this.deleteVoiceDialogVisible) { this.deleteVoiceDialog() }
      if (this.poolPickerVisible) { this.poolPickerSheet() }
      if (this.deleteEngineDialogVisible) { this.deleteEngineDialog() }
      // TTS 导入三步：系统文件/手动输入 → 网络输入 → 勾选落库（上游 CloudTtsScreen.kt:485-520）。
      if (this.importPickerVisible) { this.importPickerSheet() }
      if (this.importUrlInputVisible) { this.sourceInputDialog() }
      if (this.importPanelVisible) { this.importPanelSheet() }
      // 三个菜单共用一个 popup 宿主：挂在最外层，避免 sheet 内 bindPopup 定位错乱。
      Stack()
        .width(1).height(1).position({ x: 0, y: 0 })
        .bindPopup(this.activeMenu.length > 0, {
          builder: this.activeMenuPanel,
          placement: Placement.Bottom,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => {
            if (!event.isVisible) { this.activeMenu = ''; }
          }
        });
    }
    .width('100%').height('100%');
  }

  /** 菜单宿主：按 activeMenu 渲染对应的一张菜单（上游每个 MenuButton 各自挂一个 RoundDropdownMenu）。 */
  @Builder
  activeMenuPanel() {
    if (this.activeMenu === 'region') {
      this.regionMenuPanel()
    } else if (this.activeMenu === 'model') {
      this.modelMenuPanel()
    } else if (this.activeMenu === 'style') {
      this.styleMenuPanel()
    } else if (this.activeMenu === 'role') {
      this.roleMenuPanel()
    } else if (this.activeMenu === 'format') {
      this.formatMenuPanel()
    } else {
      this.providerMenuPanel()
    }
  }
}
