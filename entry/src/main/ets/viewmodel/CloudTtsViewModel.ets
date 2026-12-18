/**
 * 朗读引擎与音色页状态容器（阶段 B「补状态容器到 103 个」）。
 *
 * 对齐上游 `ui/book/readaloud/cloudtts/CloudTtsViewModel.kt`（1324 行）：
 * 音色/引擎三类数据源的派生行、音色批量选择、音色发现、声音池候选、
 * 引擎/音色实体的构造与校验，全部收敛到本容器；页面只保留 ArkUI 组件树、
 * 表单即时草稿态与 sheet 编排态，写操作经 `CloudTtsHost` 回调委托宿主。
 *
 * ## 与页面的边界（本地架构差异，见 docs/CODE-CONVENTIONS.md）
 * - 上游 VM 由 Compose 持有；本地 ReadAloudEnginePage 是宿主，本身持有本容器。
 * - 由父级 Index 传入的 @Prop（sources / voices / cloudEngines / engineSelection）
 *   与写盘行为（20 个 onXxx 回调）保留在页面，经 `attachData` / `CloudTtsHost` 注入；
 *   本容器只接管页面**内部**业务状态与派生逻辑。
 * - 表单即时草稿（form* / voice* 系列 @State）是密集双向绑定的 UI 输入态，
 *   上游 Screen 同样用 remember 持有部分；保留在页面，通过 `EngineEditorDraft` /
 *   `VoiceEditorDraft` 传给本容器的 `buildEngine` / `buildVoice` 做构造与校验。
 * - 一次性效果（错误提示 / 试听 / 导出）走 effectSink，不直接碰页面。
 */
import { Context } from '@kit.AbilityKit';
import { HttpTts } from '../model/HttpTts';
import {
  ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP, READ_ALOUD_VOICE_ENGINE_SYSTEM,
  READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG
} from '../model/ReadAloudVoice';
import {
  CloudTtsEngine, CloudTtsProviderType, CloudTtsVoiceDescriptor, CloudTtsVoiceConfig,
  cloudTtsProviderProfile, defaultCloudTtsVoiceConfig
} from '../model/CloudTtsModels';
import { ReadAloudEngineSelection, EMPTY_READ_ALOUD_ENGINE_SELECTION } from '../data/repository/ReadAloudEngineSelectionRepository';
import { parseVoiceConfig, parseEmotionCatalog } from '../readaloud/CloudTtsAudioSynthesizer';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { CastPoolRow } from '../reader/cast/CastPoolModels';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import {
  CloudTtsTab, VoicePoolPickerUi, VoicePoolOptionUi, cloudTtsEffectShowToast, CloudTtsEffect,
  voicePoolOptionUi, voicePoolPickerUi
} from '../domain/contract/CloudTtsContract';

export const CT_DEFAULT_ENGINE_VOICE_ID: string = '__engine_default__';

/** 引擎列表统一行（云 / HTTP / 系统三行同构，对齐页面原 EngineRowUi）。 */
export interface CtEngineRow {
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

/** 音色行（对齐页面原 VoiceRowUi / 契约 CloudTtsVoiceItemUi）。 */
export interface CtVoiceRow {
  id: string;
  title: string;
  summary: string;
  deletable: boolean;
  editable: boolean;
}

/** 引擎选择器行（对齐页面原 EngineOptionUi）。 */
export interface CtEngineOption {
  key: string;
  engineType: string;
  engineId: string;
  title: string;
  summary: string;
  remoteCatalog: boolean;
}

/** 发现的音色行（对齐页面原 DiscoveredVoiceUi / 契约 CloudTtsDiscoveredVoiceUi）。 */
export interface CtDiscoveredVoice {
  id: string;
  label: string;
  locale: string;
  styles: string[];
  roles: string[];
}

/** 引擎编辑器草稿（页面 form* 字段，传给容器构造实体）。 */
export interface EngineEditorDraft {
  editingEngineId: string;
  name: string;
  provider: CloudTtsProviderType;
  baseUrl: string;
  apiKey: string;
  secretKey: string;
  region: string;
  appId: string;
  model: string;
  optionsJson: string;
}

/** 音色编辑器草稿（页面 voice* 字段，传给容器构造实体）。 */
export interface VoiceEditorDraft {
  editingVoiceId: string;
  engineType: string;
  engineId: string;
  engineName: string;
  voiceId: string;
  voiceName: string;
  locale: string;
  style: string;
  role: string;
  instructions: string;
  automaticEmotion: boolean;
  characterPersonality: boolean;
  thoughtPerformance: boolean;
  speed: string;
  pitch: string;
  volume: string;
  format: string;
}

/** 容器整份回推的业务快照（页面同名镜像 @State）。 */
export interface CloudTtsSnapshot {
  engineRows: CtEngineRow[];
  httpRows: CtEngineRow[];
  systemRows: CtEngineRow[];
  voiceRows: CtVoiceRow[];
  engineOptions: CtEngineOption[];
  excludedVoiceCount: number;
  selectedTab: CloudTtsTab;
  voiceBatchMode: boolean;
  selectedVoiceIds: string[];
  discoveredVoices: CtDiscoveredVoice[];
  discovering: boolean;
  poolPicker?: VoicePoolPickerUi;
}

function emptyCloudTtsSnapshot(): CloudTtsSnapshot {
  return {
    engineRows: [], httpRows: [], systemRows: [], voiceRows: [], engineOptions: [],
    excludedVoiceCount: 0, selectedTab: CloudTtsTab.Voices, voiceBatchMode: false,
    selectedVoiceIds: [], discoveredVoices: [], discovering: false
  };
}

/** 宿主注入：写盘 / 异步能力回调，对齐页面原有 20 个 onXxx。 */
export interface CloudTtsHost {
  onSaveSource: (source: HttpTts) => void;
  onDeleteSource: (id: number) => void;
  onSaveEngine: (engine: CloudTtsEngine) => void;
  onDeleteEngine: (id: string) => void;
  onSelectEngine: (engineType: string, engineId: string) => void;
  onSaveVoice: (voice: ReadAloudVoice) => void;
  onDeleteVoice: (id: string) => void;
  onDeleteVoices: (ids: string[]) => void;
  onAddVoicesToPool: (poolId: string, voiceIds: string[]) => Promise<number>;
  onRestoreExcludedVoices: () => void;
  onFetchVoices: (engineType: string, engineId: string) => Promise<CloudTtsVoiceDescriptor[]>;
  onTestEngine: (engine: CloudTtsEngine) => void;
  onPreviewVoice: (voice: ReadAloudVoice, text: string) => void;
  onOpenSourceLogin: (engineId: string) => void;
  onMessage: (message: string) => void;
}

export class CloudTtsViewModel {
  private snapshot: CloudTtsSnapshot = emptyCloudTtsSnapshot();

  /** 父级 @Prop 注入的只读数据源。 */
  private sources: HttpTts[] = [];
  private voices: ReadAloudVoice[] = [];
  private cloudEngines: CloudTtsEngine[] = [];
  private engineSelection: ReadAloudEngineSelection = EMPTY_READ_ALOUD_ENGINE_SELECTION;

  private stateSink: ((state: CloudTtsSnapshot) => void) | undefined = undefined;
  private effectSink: ((effect: CloudTtsEffect) => void) | undefined = undefined;
  private host: CloudTtsHost | undefined = undefined;
  private disposed: boolean = false;

  bindStateSink(sink: (state: CloudTtsSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindEffectSink(sink: (effect: CloudTtsEffect) => void): void {
    this.effectSink = sink;
  }

  bindHost(host: CloudTtsHost): void {
    this.host = host;
  }

  currentState(): CloudTtsSnapshot {
    return this.snapshot;
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.host = undefined;
  }

  /** 父级 @Prop 变化：重算全部派生行（对齐上游 combine 三源 → pruneAndPublish）。 */
  attachData(sources: HttpTts[], voices: ReadAloudVoice[], cloudEngines: CloudTtsEngine[],
    engineSelection: ReadAloudEngineSelection): void {
    this.sources = sources;
    this.voices = voices;
    this.cloudEngines = cloudEngines;
    this.engineSelection = engineSelection;
    this.recomputeDerived();
  }

  // ───────────────────────── 状态合成 / 回推 ─────────────────────────

  private publish(): void {
    if (this.disposed) { return; }
    const sink = this.stateSink;
    if (sink !== undefined) { sink(this.snapshot); }
  }

  private emitEffect(effect: CloudTtsEffect): void {
    if (this.disposed) { return; }
    const sink = this.effectSink;
    if (sink !== undefined) { sink(effect); }
  }

  private toast(message: string): void {
    this.emitEffect(cloudTtsEffectShowToast(message));
  }

  /** 整份替换快照（对齐上游 `_uiState.update { it.copy(...) }`）。 */
  private patch(p: Partial<CloudTtsSnapshot>): void {
    const cur = this.snapshot;
    this.snapshot = {
      engineRows: p.engineRows !== undefined ? p.engineRows : cur.engineRows,
      httpRows: p.httpRows !== undefined ? p.httpRows : cur.httpRows,
      systemRows: p.systemRows !== undefined ? p.systemRows : cur.systemRows,
      voiceRows: p.voiceRows !== undefined ? p.voiceRows : cur.voiceRows,
      engineOptions: p.engineOptions !== undefined ? p.engineOptions : cur.engineOptions,
      excludedVoiceCount: p.excludedVoiceCount !== undefined ? p.excludedVoiceCount : cur.excludedVoiceCount,
      selectedTab: p.selectedTab !== undefined ? p.selectedTab : cur.selectedTab,
      voiceBatchMode: p.voiceBatchMode !== undefined ? p.voiceBatchMode : cur.voiceBatchMode,
      selectedVoiceIds: p.selectedVoiceIds !== undefined ? p.selectedVoiceIds : cur.selectedVoiceIds,
      discoveredVoices: p.discoveredVoices !== undefined ? p.discoveredVoices : cur.discoveredVoices,
      discovering: p.discovering !== undefined ? p.discovering : cur.discovering,
      poolPicker: p.poolPicker !== undefined ? p.poolPicker : cur.poolPicker
    };
    this.publish();
  }

  /** 关闭声音池弹层（Partial 合并无法表达清空，单独处理）。 */
  private closePoolPicker(): void {
    this.snapshot.poolPicker = undefined;
    this.publish();
  }

  // ───────────────────────── 派生逻辑 ─────────────────────────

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

  /** 上游音色行 description。 */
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

  private isSelected(engineType: string, engineId: string): boolean {
    return appContainer().readAloudEngineSelection.matches(
      this.engineSelection, engineType, engineId);
  }

  /** 上游 pruneAndPublish 的三源派生行 + 音色行 + 引擎选项。 */
  private recomputeDerived(): void {
    const engineRows: CtEngineRow[] = [];
    this.cloudEngines.forEach((engine: CloudTtsEngine): void => {
      const profile = cloudTtsProviderProfile(engine.provider);
      const selected = this.isSelected(READ_ALOUD_VOICE_ENGINE_CLOUD, engine.id);
      let summary = `${profile.displayName} · ${engine.model.length > 0 ? engine.model : profile.defaultModel}`;
      if (selected) {
        summary = `${summary} | 当前默认 · 未开启多角色朗读时使用`;
      }
      engineRows.push({
        key: `engine:${engine.id}`, engineType: READ_ALOUD_VOICE_ENGINE_CLOUD,
        engineId: engine.id, title: engine.name, summary: summary, selected: selected,
        deletable: true, editable: true, loginUrl: ''
      });
    });

    const httpRows: CtEngineRow[] = [];
    this.sources.forEach((source: HttpTts): void => {
      const engineId = String(source.id);
      const selected = this.isSelected(READ_ALOUD_VOICE_ENGINE_HTTP, engineId);
      let summary = source.url;
      if (selected) {
        summary = `${summary} | 当前默认 · 未开启多角色朗读时使用`;
      }
      httpRows.push({
        key: `http:${engineId}`, engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
        engineId: engineId, title: source.name, summary: summary, selected: selected,
        deletable: true, editable: true,
        loginUrl: source.loginUrl === undefined ? '' : source.loginUrl
      });
    });

    const systemSelected = this.isSelected(READ_ALOUD_VOICE_ENGINE_SYSTEM, '');
    const systemRows: CtEngineRow[] = [{
      key: 'system:', engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM, engineId: '',
      title: '系统 TTS',
      summary: systemSelected ? '当前默认 · 未开启多角色朗读时使用' : '使用设备内置语音合成',
      selected: systemSelected, deletable: false, editable: false, loginUrl: ''
    }];

    const voiceRows: CtVoiceRow[] = [];
    this.voices.forEach((voice: ReadAloudVoice): void => {
      voiceRows.push({
        id: voice.id,
        title: voice.displayName.length > 0 ? voice.displayName : voice.speakerId,
        summary: this.voiceSummary(voice),
        deletable: this.isRemovable(voice),
        editable: voice.managedBy === 'user'
      });
    });

    const engineOptions: CtEngineOption[] = [];
    this.cloudEngines.forEach((engine: CloudTtsEngine): void => {
      const profile = cloudTtsProviderProfile(engine.provider);
      engineOptions.push({
        key: `picker:${READ_ALOUD_VOICE_ENGINE_CLOUD}:${engine.id}`,
        engineType: READ_ALOUD_VOICE_ENGINE_CLOUD, engineId: engine.id,
        title: engine.name, summary: profile.displayName,
        remoteCatalog: profile.voiceCatalogType !== 'built_in'
      });
    });
    this.sources.forEach((source: HttpTts): void => {
      engineOptions.push({
        key: `picker:${READ_ALOUD_VOICE_ENGINE_HTTP}:${source.id}`,
        engineType: READ_ALOUD_VOICE_ENGINE_HTTP, engineId: String(source.id),
        title: source.name, summary: '声音由规则服务决定', remoteCatalog: false
      });
    });
    engineOptions.push({
      key: `picker:${READ_ALOUD_VOICE_ENGINE_SYSTEM}:`,
      engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM, engineId: '',
      title: '系统 TTS', summary: '使用设备内置语音合成', remoteCatalog: false
    });

    const excluded = this.voices.filter((v: ReadAloudVoice): boolean => v.excluded).length;
    // 批量选择里已经不可删的音色要剔除（对齐上游 selectedVoiceIds.intersect）。
    const removableIds = new Set<string>();
    this.voices.forEach((v: ReadAloudVoice): void => {
      if (this.isRemovable(v)) { removableIds.add(v.id); }
    });
    const selectedVoiceIds = this.snapshot.selectedVoiceIds.filter((id: string): boolean => removableIds.has(id));

    this.patch({
      engineRows: engineRows, httpRows: httpRows, systemRows: systemRows,
      voiceRows: voiceRows, engineOptions: engineOptions,
      excludedVoiceCount: excluded, selectedVoiceIds: selectedVoiceIds
    });
  }

  // ───────────────────────── 构造与校验（上游 buildEngine / buildVoice） ─────────────────────────

  /** 上游 `buildEngine()`：逐条照抄校验顺序，失败走 effect 提示。 */
  buildEngine(draft: EngineEditorDraft): CloudTtsEngine | null {
    if (draft.name.trim().length === 0) {
      this.toast('请填写引擎名称');
      return null;
    }
    if (draft.apiKey.trim().length === 0) {
      this.toast('请填写 API Key');
      return null;
    }
    if (draft.provider === CloudTtsProviderType.AwsPolly && draft.secretKey.trim().length === 0) {
      this.toast('请填写 Secret Access Key');
      return null;
    }
    const needsRegion = draft.provider === CloudTtsProviderType.AzureSpeech ||
      draft.provider === CloudTtsProviderType.AwsPolly;
    if (needsRegion && draft.region.trim().length === 0 && draft.baseUrl.trim().length === 0) {
      this.toast('请填写区域或自定义 Base URL');
      return null;
    }
    if (draft.provider === CloudTtsProviderType.Volcengine && draft.appId.trim().length === 0) {
      this.toast('请填写 App ID');
      return null;
    }
    const now = Date.now();
    const existing = this.cloudEngines.find((item: CloudTtsEngine): boolean =>
      item.id === draft.editingEngineId);
    const optionsJson = draft.optionsJson.trim().length > 0 ? draft.optionsJson.trim() : '{}';
    return {
      id: draft.editingEngineId.length > 0 ? draft.editingEngineId : `cloud-tts-${now}`,
      name: draft.name.trim(),
      provider: draft.provider,
      baseUrl: draft.baseUrl.trim(),
      apiKey: draft.apiKey.trim(),
      secretKey: draft.secretKey.trim(),
      region: draft.region.trim(),
      appId: draft.appId.trim(),
      model: draft.model.trim(),
      optionsJson: optionsJson,
      enabled: existing === undefined ? true : existing.enabled,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
  }

  private parseNumeric(text: string): number | null {
    const trimmed = text.trim();
    if (trimmed.length === 0) { return null; }
    const value = Number(trimmed);
    if (Number.isNaN(value)) { return null; }
    return value;
  }

  /** 上游 `buildVoice()`：校验后构造一行音色（含 traitsJson 与情绪目录）。 */
  buildVoice(draft: VoiceEditorDraft): ReadAloudVoice | null {
    if (draft.voiceId.trim().length === 0) {
      this.toast(Strings.get('cloud_tts_select_voice_first'));
      return null;
    }
    const speakerId = draft.voiceId === CT_DEFAULT_ENGINE_VOICE_ID ? '' : draft.voiceId.trim();
    const now = Date.now();
    const existing = this.voices.find((v: ReadAloudVoice): boolean => v.id === draft.editingVoiceId);
    let traitsJson = '{}';
    if (draft.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const speed = this.parseNumeric(draft.speed);
      const pitch = this.parseNumeric(draft.pitch);
      const volume = this.parseNumeric(draft.volume);
      if (speed === null || pitch === null || volume === null) {
        this.toast(Strings.get('cloud_tts_numeric_voice_parameters'));
        return null;
      }
      const config: CloudTtsVoiceConfig = defaultCloudTtsVoiceConfig();
      config.locale = draft.locale;
      config.style = draft.style;
      config.role = draft.role;
      config.instructions = draft.instructions.trim();
      config.automaticEmotion = draft.automaticEmotion;
      config.characterPersonality = draft.characterPersonality;
      config.thoughtPerformance = draft.thoughtPerformance;
      config.speed = speed;
      config.pitch = pitch;
      config.volume = volume;
      config.format = draft.format;
      traitsJson = JSON.stringify(config);
    } else if (draft.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      const speed = this.parseNumeric(draft.speed);
      const pitch = this.parseNumeric(draft.pitch);
      if (speed === null || pitch === null) {
        this.toast(Strings.get('cloud_tts_numeric_voice_parameters'));
        return null;
      }
      if (speed < 0.1 || speed > 4 || pitch < 0.1 || pitch > 4) {
        this.toast('语速与音调需在 0.1 到 4 之间');
        return null;
      }
      const config: CloudTtsVoiceConfig = defaultCloudTtsVoiceConfig();
      config.speed = speed;
      config.pitch = pitch;
      traitsJson = JSON.stringify(config);
    }
    const styles: string[] = this.selectedDiscovered(draft.voiceId)?.styles ?? [];
    const displayName = draft.voiceName.trim().length > 0 ? draft.voiceName.trim() : draft.engineName;
    return {
      id: existing === undefined
        ? `voice:${now.toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`
        : existing.id,
      engineType: draft.engineType,
      engineId: draft.engineId,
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

  private selectedDiscovered(voiceId: string): CtDiscoveredVoice | undefined {
    return this.snapshot.discoveredVoices.find((item: CtDiscoveredVoice): boolean => item.id === voiceId);
  }

  /** 复制音色草稿（ArkTS 不支持对象展开，逐字段拷贝）。 */
  private cloneVoiceDraft(d: VoiceEditorDraft): VoiceEditorDraft {
    return {
      editingVoiceId: d.editingVoiceId, engineType: d.engineType, engineId: d.engineId,
      engineName: d.engineName, voiceId: d.voiceId, voiceName: d.voiceName, locale: d.locale,
      style: d.style, role: d.role, instructions: d.instructions,
      automaticEmotion: d.automaticEmotion, characterPersonality: d.characterPersonality,
      thoughtPerformance: d.thoughtPerformance, speed: d.speed, pitch: d.pitch,
      volume: d.volume, format: d.format
    };
  }

  /** 从既有音色的 traitsJson 回填编辑器草稿（上游 voiceEditorOf）。 */
  voiceEditorDraftOf(voice: ReadAloudVoice): VoiceEditorDraft {
    const engineTitle = this.engineName(voice.engineType, voice.engineId);
    const config = parseVoiceConfig(voice.traitsJson);
    return {
      editingVoiceId: voice.id,
      engineType: voice.engineType,
      engineId: voice.engineId,
      engineName: engineTitle,
      voiceId: voice.speakerId,
      voiceName: voice.displayName,
      locale: config.locale,
      style: config.style,
      role: config.role,
      instructions: config.instructions,
      automaticEmotion: config.automaticEmotion !== false,
      characterPersonality: config.characterPersonality !== false,
      thoughtPerformance: config.thoughtPerformance !== false,
      speed: `${config.speed}`,
      pitch: `${config.pitch}`,
      volume: `${config.volume}`,
      format: config.format.length > 0 ? config.format : 'mp3'
    };
  }

  /** 上游 `formatOptionsFor(engineId)`：仅云引擎有，取 provider profile 的 audioFormats。 */
  formatOptionsFor(engineId: string): string[] {
    const engine = this.cloudEngines.find((item: CloudTtsEngine): boolean => item.id === engineId);
    if (engine === undefined) { return []; }
    return cloudTtsProviderProfile(engine.provider).audioFormats;
  }

  /** 上游 `engineName(engineType, engineId)` 暴露给页面表单。 */
  displayEngineName(engineType: string, engineId: string): string {
    return this.engineName(engineType, engineId);
  }

  // ───────────────────────── 批量 / 发现 / 池逻辑 ─────────────────────────

  /** 切换页签时退出批量选择（对齐页面原 onSelect：无论目标页签都清批量与勾选）。 */
  selectTab(tab: CloudTtsTab): void {
    this.patch({ selectedTab: tab, voiceBatchMode: false, selectedVoiceIds: [] });
  }

  toggleVoiceBatchMode(): void {
    this.patch({
      voiceBatchMode: !this.snapshot.voiceBatchMode,
      selectedVoiceIds: []
    });
  }

  toggleVoiceSelection(id: string): void {
    const picked = this.snapshot.selectedVoiceIds.slice();
    const index = picked.indexOf(id);
    if (index >= 0) {
      picked.splice(index, 1);
    } else {
      const voice = this.voices.find((v: ReadAloudVoice): boolean => v.id === id);
      if (voice === undefined || !this.isRemovable(voice)) { return; }
      picked.push(id);
    }
    this.patch({ selectedVoiceIds: picked });
  }

  /** 上游 `toggleAllRemovableVoices`：可删项已全选则清空，否则全选。 */
  toggleAllRemovable(): void {
    const candidates: string[] = [];
    this.voices.forEach((v: ReadAloudVoice): void => {
      if (this.isRemovable(v)) { candidates.push(v.id); }
    });
    const allSelected = candidates.length > 0 &&
      candidates.every((id: string): boolean => this.snapshot.selectedVoiceIds.indexOf(id) >= 0);
    this.patch({ selectedVoiceIds: allSelected ? [] : candidates });
  }

  /** 上游 `discoverVoices()`：拉在线目录；HTTP / 系统引擎退化为单条默认音色。 */
  async discoverVoices(draft: VoiceEditorDraft): Promise<VoiceEditorDraft> {
    const engineType = draft.engineType;
    const engineId = draft.engineId;
    const host = this.host;
    if (engineType === READ_ALOUD_VOICE_ENGINE_HTTP || engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      this.patch({
        discoveredVoices: [{
          id: CT_DEFAULT_ENGINE_VOICE_ID, label: Strings.get('cloud_tts_default_voice'),
          locale: '', styles: [], roles: []
        }]
      });
      if (draft.editingVoiceId.length === 0) {
        const updated: VoiceEditorDraft = this.cloneVoiceDraft(draft);
        updated.voiceId = CT_DEFAULT_ENGINE_VOICE_ID;
        updated.voiceName = draft.engineName;
        return updated;
      }
      return draft;
    }
    if (host === undefined) { return draft; }
    this.patch({ discovering: true });
    try {
      const voices = await host.onFetchVoices(engineType, engineId);
      const mapped: CtDiscoveredVoice[] = voices.map((voice: CloudTtsVoiceDescriptor): CtDiscoveredVoice => {
        const parts = [voice.displayName, voice.locale, voice.gender]
          .filter((part: string): boolean => part.length > 0);
        return {
          id: voice.id, label: parts.join(' · '), locale: voice.locale,
          styles: voice.styles, roles: voice.roles
        };
      });
      // 忠实保持页面既有行为：云目录只列举，不自动回填音色（与上游仅 HTTP 单条回填一致）。
      this.patch({ discoveredVoices: mapped, discovering: false });
      if (mapped.length === 0) {
        this.toast('该引擎没有返回音色目录');
      }
      return draft;
    } catch (error) {
      this.toast(`获取音色失败：${error instanceof Error ? error.message : String(error)}`);
      this.patch({ discoveredVoices: [], discovering: false });
      return draft;
    }
  }

  /** 上游 `selectVoice(id)`：选中目录音色，重置 style / role；编辑既有音色禁换。 */
  selectDiscoveredVoice(id: string, draft: VoiceEditorDraft): VoiceEditorDraft | null {
    if (draft.editingVoiceId.length > 0) {
      this.toast('编辑既有音色时不能更换原生音色');
      return null;
    }
    const voice = this.selectedDiscovered(id);
    if (voice === undefined) { return null; }
    const updated: VoiceEditorDraft = this.cloneVoiceDraft(draft);
    updated.voiceId = voice.id;
    const head = voice.label.indexOf(' · ');
    updated.voiceName = head >= 0 ? voice.label.substring(0, head) : voice.label;
    updated.locale = voice.locale;
    updated.style = '';
    updated.role = '';
    return updated;
  }

  /** 编辑既有音色：把目录设为单条当前音色（对齐页面 openVoiceEditor）。 */
  setDiscoveredVoiceForEdit(id: string, label: string, locale: string, styles: string[]): void {
    this.patch({
      discoveredVoices: [{ id: id, label: label, locale: locale, styles: styles, roles: [] }],
      discovering: false
    });
  }

  /** 新建音色刚打开编辑器：清空目录（对齐页面 openVoiceEditorForEngine）。 */
  clearDiscoveredVoices(): void {
    this.patch({ discoveredVoices: [], discovering: false });
  }

  /** 上游 `openPoolPicker(ids)`：候选只取可移除音色，池列表先 ensureSeeded 再 listPools。 */
  async openPoolPicker(context: Context, ids: string[]): Promise<void> {
    const candidates = new Set<string>();
    this.voices.forEach((v: ReadAloudVoice): void => {
      if (this.isRemovable(v)) { candidates.add(v.id); }
    });
    const raw = ids.length > 0 ? ids : this.snapshot.selectedVoiceIds;
    const picked = raw.filter((id: string): boolean => candidates.has(id));
    if (picked.length === 0) { return; }
    await VoicePoolStore.ensureSeeded(context);
    const pools = await VoicePoolStore.listPools(context);
    const options: VoicePoolOptionUi[] = pools.map((p: CastPoolRow): VoicePoolOptionUi =>
      voicePoolOptionUi(p.id, p.name, p.groupName, p.total));
    const only = picked.length === 1
      ? this.voices.find((v: ReadAloudVoice): boolean => v.id === picked[0]) : undefined;
    const label = only === undefined
      ? '' : (only.displayName.length > 0 ? only.displayName : only.speakerId);
    this.patch({ poolPicker: voicePoolPickerUi(picked, label, options) });
  }

  dismissPoolPicker(): void {
    this.closePoolPicker();
  }

  /** 上游 `addVoicesToPool(poolId)`：写盘后清空选择并提示。 */
  async confirmAddToPool(poolId: string, poolName: string): Promise<void> {
    const host = this.host;
    const picker = this.snapshot.poolPicker;
    if (host === undefined || picker === undefined) { return; }
    const added = await host.onAddVoicesToPool(poolId, picker.voiceIds);
    this.closePoolPicker();
    this.patch({ voiceBatchMode: false, selectedVoiceIds: [] });
    if (added === 0) {
      this.toast(Strings.get('cloud_tts_add_to_pool_none'));
    } else {
      this.toast(`已把 ${added} 个音色加入「${poolName}」`);
    }
  }
}
