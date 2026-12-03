/**
 * 云端 TTS（在线朗读引擎与音色）页的界面契约。
 *
 * 逐项对齐上游 ui/book/readaloud/cloudtts/CloudTtsContract.kt（224 行）：
 * 两个页签（音色 / 引擎）、引擎编辑器、音色预设编辑器、HTTP 朗读源编辑与导入导出、
 * 音色批量选择、添加到声音池、试听。
 *
 * 平台差异（均在此注明理由）：
 * - 上游 `ImportHttpTtsFileSelected(uri: Uri)` / `ExportHttpTtsFileSelected(uri: Uri)` 的
 *   Android Uri 换成路径字符串（本地文件选择返回沙箱路径，没有 `content://` 形态）。
 * - 上游 `OpenHttpTtsLogin(engineId: Long)` 的 Effect 保留为 number（本地 httpTts.id 就是 number）。
 * - 上游 `ImmutableList` / `ImmutableSet` 用普通数组 / `Set`。
 */

import { BaseImportUiState, importStateIdle } from './UiStateBasics';
import { HttpTts } from '../../model/HttpTts';

/** 两个页签。对齐上游 `enum CloudTtsTab { Voices, Engines }`：具名枚举，Voices 在前。 */
export enum CloudTtsTab {
  Voices = 0,
  Engines = 1
}

/** 把音色加进角色声音池的弹层内容：待加的音色 + 可选的池列表。 */
export interface VoicePoolPickerUi {
  voiceIds: string[];
  voiceLabel: string;
  pools: VoicePoolOptionUi[];
}

/** 声音池选项。 */
export interface VoicePoolOptionUi {
  id: string;
  name: string;
  groupName: string;
  memberCount: number;
}

/** 池选项。 */
export function voicePoolOptionUi(id: string, name: string, groupName: string,
  memberCount: number): VoicePoolOptionUi {
  return { id: id, name: name, groupName: groupName, memberCount: memberCount };
}

/** 「添加到声音池」弹层。 */
export function voicePoolPickerUi(voiceIds: string[], voiceLabel: string,
  pools: VoicePoolOptionUi[]): VoicePoolPickerUi {
  return { voiceIds: voiceIds, voiceLabel: voiceLabel, pools: pools };
}

/** 引擎列表里的一行。 */
export interface CloudTtsEngineItemUi {
  id: string;
  title: string;
  summary: string;
  selected: boolean;
}

/** 引擎行。 */
export function cloudTtsEngineItemUi(id: string, title: string, summary: string,
  selected: boolean = false): CloudTtsEngineItemUi {
  return { id: id, title: title, summary: summary, selected: selected };
}

/**
 * 受管的系统 / HTTP 引擎行。
 *
 * `engineType` 区分系统 TTS 与 HTTP 朗读源；`loginUrl` 非空时该行带「登录」入口。
 */
export interface TtsManagedEngineItemUi {
  engineType: string;
  engineId: string;
  title: string;
  summary: string;
  selected: boolean;
  loginUrl: string;
}

/** 受管引擎行。 */
export function ttsManagedEngineItemUi(engineType: string, engineId: string, title: string,
  summary: string = '', selected: boolean = false, loginUrl: string = ''): TtsManagedEngineItemUi {
  return {
    engineType: engineType, engineId: engineId, title: title,
    summary: summary, selected: selected, loginUrl: loginUrl
  };
}

/** 音色列表里的一行。`deletable` / `editable` 决定行尾按钮。 */
export interface CloudTtsVoiceItemUi {
  id: string;
  title: string;
  summary: string;
  deletable: boolean;
  editable: boolean;
}

/** 音色行。 */
export function cloudTtsVoiceItemUi(id: string, title: string, summary: string,
  deletable: boolean, editable: boolean): CloudTtsVoiceItemUi {
  return { id: id, title: title, summary: summary, deletable: deletable, editable: editable };
}

/** 引擎选择器里的一行。`remoteCatalog` = 该引擎的音色目录需要联网拉取。 */
export interface TtsEngineOptionUi {
  engineType: string;
  engineId: string;
  title: string;
  summary: string;
  catalogHint: string;
  remoteCatalog: boolean;
}

/** 引擎选项。 */
export function ttsEngineOptionUi(engineType: string, engineId: string, title: string,
  summary: string, catalogHint: string, remoteCatalog: boolean = false): TtsEngineOptionUi {
  return {
    engineType: engineType, engineId: engineId, title: title,
    summary: summary, catalogHint: catalogHint, remoteCatalog: remoteCatalog
  };
}

/** 从引擎目录里发现、尚未保存的音色。 */
export interface CloudTtsDiscoveredVoiceUi {
  id: string;
  label: string;
  locale: string;
  styles: string[];
  roles: string[];
}

/** 发现的音色。 */
export function cloudTtsDiscoveredVoiceUi(id: string, label: string, locale: string,
  styles: string[], roles: string[]): CloudTtsDiscoveredVoiceUi {
  return { id: id, label: label, locale: locale, styles: styles, roles: roles };
}

/** 引擎编辑器（editingEngineId 未定义 = 新建）。 */
export interface CloudTtsEngineEditorUi {
  editingEngineId?: string;
  name: string;
  provider: string;
  baseUrl: string;
  apiKey: string;
  secretKey: string;
  region: string;
  appId: string;
  model: string;
  optionsJson: string;
}

/** 引擎编辑器默认值：provider 默认 `mimo`、optionsJson 默认 `{}`（与上游一致）。 */
export function cloudTtsEngineEditorUi(editingEngineId: string | undefined = undefined): CloudTtsEngineEditorUi {
  return {
    editingEngineId: editingEngineId,
    name: '',
    provider: 'mimo',
    baseUrl: '',
    apiKey: '',
    secretKey: '',
    region: '',
    appId: '',
    model: '',
    optionsJson: '{}'
  };
}

/** 音色预设编辑器（editingVoiceId 未定义 = 新建）。 */
export interface TtsVoicePresetEditorUi {
  editingVoiceId?: string;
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
  formatOptions: string[];
}

/** 音色预设编辑器默认值：三个开关默认 true，三个数值默认 `1.0`，format 默认 `mp3`。 */
export function ttsVoicePresetEditorUi(editingVoiceId: string | undefined = undefined): TtsVoicePresetEditorUi {
  return {
    editingVoiceId: editingVoiceId,
    engineType: '',
    engineId: '',
    engineName: '',
    voiceId: '',
    voiceName: '',
    locale: '',
    style: '',
    role: '',
    instructions: '',
    automaticEmotion: true,
    characterPersonality: true,
    thoughtPerformance: true,
    speed: '1.0',
    pitch: '1.0',
    volume: '1.0',
    format: 'mp3',
    formatOptions: []
  };
}

/** 云端 TTS 页的界面状态。 */
export interface CloudTtsUiState {
  loading: boolean;
  engines: CloudTtsEngineItemUi[];
  systemEngines: TtsManagedEngineItemUi[];
  httpEngines: TtsManagedEngineItemUi[];
  voices: CloudTtsVoiceItemUi[];
  discoveredVoices: CloudTtsDiscoveredVoiceUi[];
  availableEngines: TtsEngineOptionUi[];
  engineEditor?: CloudTtsEngineEditorUi;
  voiceEditor?: TtsVoicePresetEditorUi;
  httpTtsEditor?: HttpTts;
  httpTtsImportState: BaseImportUiState<HttpTts>;
  showVoiceEnginePicker: boolean;
  activeDialog?: CloudTtsDialog;
  testing: boolean;
  discovering: boolean;
  selectedTab: CloudTtsTab;
  /** 试听文本（用户改过的或内置默认），试听悬浮窗打开时填它。 */
  previewText: string;
  /**
   * 音色批量选择模式：开了之后行尾的试听/删除按钮换成勾选，
   * 列表上方出现「全选 / 删除(n) / 退出」。
   */
  voiceBatchMode: boolean;
  selectedVoiceIds: Set<string>;
  /** 「添加到声音池」弹层：非空 = 打开，带着要加进去的音色 id。 */
  poolPicker?: VoicePoolPickerUi;
  /**
   * 被用户排除的音色数（源自带目录里不想用的那些）。
   *
   * 大于 0 时才给「恢复」入口——没有排除项时那个按钮按下去没有任何意义。
   */
  excludedVoiceCount: number;
}

/** 云端 TTS 页的默认状态。 */
export function emptyCloudTtsUiState(): CloudTtsUiState {
  return {
    loading: true,
    engines: [],
    systemEngines: [],
    httpEngines: [],
    voices: [],
    discoveredVoices: [],
    availableEngines: [],
    httpTtsImportState: importStateIdle<HttpTts>(),
    showVoiceEnginePicker: false,
    testing: false,
    discovering: false,
    selectedTab: CloudTtsTab.Voices,
    previewText: '',
    voiceBatchMode: false,
    selectedVoiceIds: new Set<string>(),
    excludedVoiceCount: 0
  };
}

/** 云端 TTS 页的用户动作。 */
export interface CloudTtsIntent {
  kind: string;
  /** 第一个字符串槽：引擎 id / 音色 id / 池 id / 文本 / 引擎类型。 */
  textValue: string;
  /** 第二个字符串槽：engineId、SetDefaultEngine 的 engineId、CopyText 等。 */
  secondText: string;
  /** 第三个字符串槽：RequestDeleteVoice 的 title 等。 */
  thirdText: string;
  /** 数值槽：ToggleHttpTtsImportSelection 的 index、SelectTab 的页签序号、OpenHttpTtsLogin 的 id。 */
  numberValue: number;
  /** 第二数值槽：UpdateHttpTtsImportItem 的 index。 */
  secondNumber: number;
  /** 布尔槽：ToggleHttpTtsImportAll 的 selected。 */
  boolValue: boolean;
  /** 待保存的 HTTP 朗读源（SaveHttpTts / UpdateHttpTtsImportItem）。 */
  httpTts?: HttpTts;
  /** 待更新的引擎编辑器（UpdateEngineEditor）。 */
  engineEditor?: CloudTtsEngineEditorUi;
  /** 待更新的音色编辑器（UpdateVoiceEditor）。 */
  voiceEditor?: TtsVoicePresetEditorUi;
  /** RequestAddToPool 的音色 id 列表。 */
  voiceIds: string[];
}

function intent(kind: string, textValue: string = '', secondText: string = '', thirdText: string = '',
  numberValue: number = 0, secondNumber: number = 0, boolValue: boolean = false): CloudTtsIntent {
  return {
    kind: kind,
    textValue: textValue,
    secondText: secondText,
    thirdText: thirdText,
    numberValue: numberValue,
    secondNumber: secondNumber,
    boolValue: boolValue,
    voiceIds: []
  };
}

export function cloudTtsIntentSelectTab(tab: CloudTtsTab): CloudTtsIntent {
  return intent('SelectTab', '', '', '', tab);
}

/** `bookUrl` 为空表示「不绑定到某本书」，用全局默认。 */
export function cloudTtsIntentSetBookContext(bookUrl: string | undefined): CloudTtsIntent {
  return intent('SetBookContext', bookUrl === undefined ? '' : bookUrl);
}

export function cloudTtsIntentAddEngine(): CloudTtsIntent {
  return intent('AddEngine');
}

export function cloudTtsIntentAddVoice(): CloudTtsIntent {
  return intent('AddVoice');
}

export function cloudTtsIntentAddVoiceForEngine(engineType: string, engineId: string): CloudTtsIntent {
  return intent('AddVoiceForEngine', engineType, engineId);
}

export function cloudTtsIntentEditEngine(id: string): CloudTtsIntent {
  return intent('EditEngine', id);
}

export function cloudTtsIntentDeleteEngine(id: string): CloudTtsIntent {
  return intent('DeleteEngine', id);
}

export function cloudTtsIntentSetDefaultEngine(engineType: string, engineId: string): CloudTtsIntent {
  return intent('SetDefaultEngine', engineType, engineId);
}

export function cloudTtsIntentApplyDefaultEngineGlobally(): CloudTtsIntent {
  return intent('ApplyDefaultEngineGlobally');
}

export function cloudTtsIntentApplyDefaultEngineForBook(): CloudTtsIntent {
  return intent('ApplyDefaultEngineForBook');
}

export function cloudTtsIntentEditHttpTts(engineId: string | undefined = undefined): CloudTtsIntent {
  return intent('EditHttpTts', engineId === undefined ? '' : engineId);
}

export function cloudTtsIntentSaveHttpTts(value: HttpTts): CloudTtsIntent {
  const it = intent('SaveHttpTts', value.name);
  it.httpTts = value;
  return it;
}

export function cloudTtsIntentDeleteHttpTts(engineId: string): CloudTtsIntent {
  return intent('DeleteHttpTts', engineId);
}

export function cloudTtsIntentOpenHttpTtsLogin(engineId: string): CloudTtsIntent {
  return intent('OpenHttpTtsLogin', engineId);
}

export function cloudTtsIntentDismissHttpTtsEditor(): CloudTtsIntent {
  return intent('DismissHttpTtsEditor');
}

export function cloudTtsIntentImportHttpTtsSource(text: string): CloudTtsIntent {
  return intent('ImportHttpTtsSource', text);
}

export function cloudTtsIntentImportHttpTtsFile(): CloudTtsIntent {
  return intent('ImportHttpTtsFile');
}

/** 上游 `uri: Uri` → 本地沙箱路径字符串。 */
export function cloudTtsIntentImportHttpTtsFileSelected(path: string): CloudTtsIntent {
  return intent('ImportHttpTtsFileSelected', path);
}

export function cloudTtsIntentCancelHttpTtsImport(): CloudTtsIntent {
  return intent('CancelHttpTtsImport');
}

export function cloudTtsIntentToggleHttpTtsImportSelection(index: number): CloudTtsIntent {
  return intent('ToggleHttpTtsImportSelection', '', '', '', index);
}

export function cloudTtsIntentToggleHttpTtsImportAll(selected: boolean): CloudTtsIntent {
  return intent('ToggleHttpTtsImportAll', '', '', '', 0, 0, selected);
}

export function cloudTtsIntentUpdateHttpTtsImportItem(index: number, value: HttpTts): CloudTtsIntent {
  const it = intent('UpdateHttpTtsImportItem', value.name, '', '', index);
  it.httpTts = value;
  return it;
}

export function cloudTtsIntentSaveImportedHttpTts(): CloudTtsIntent {
  return intent('SaveImportedHttpTts');
}

export function cloudTtsIntentExportHttpTtsFile(): CloudTtsIntent {
  return intent('ExportHttpTtsFile');
}

/** 上游 `uri: Uri` → 本地沙箱路径字符串。 */
export function cloudTtsIntentExportHttpTtsFileSelected(path: string): CloudTtsIntent {
  return intent('ExportHttpTtsFileSelected', path);
}

export function cloudTtsIntentExportHttpTtsUrl(): CloudTtsIntent {
  return intent('ExportHttpTtsUrl');
}

export function cloudTtsIntentClearTtsCache(): CloudTtsIntent {
  return intent('ClearTtsCache');
}

export function cloudTtsIntentRequestDeleteVoice(id: string): CloudTtsIntent {
  return intent('RequestDeleteVoice', id);
}

export function cloudTtsIntentConfirmDeleteVoice(): CloudTtsIntent {
  return intent('ConfirmDeleteVoice');
}

/** 进入/退出音色批量选择模式（退出会清空已勾选的）。 */
export function cloudTtsIntentToggleVoiceBatchMode(): CloudTtsIntent {
  return intent('ToggleVoiceBatchMode');
}

export function cloudTtsIntentToggleVoiceSelection(id: string): CloudTtsIntent {
  return intent('ToggleVoiceSelection', id);
}

/** 全选/取消全选当前列表里可删的音色。 */
export function cloudTtsIntentToggleSelectAllVoices(): CloudTtsIntent {
  return intent('ToggleSelectAllVoices');
}

export function cloudTtsIntentRequestDeleteSelectedVoices(): CloudTtsIntent {
  return intent('RequestDeleteSelectedVoices');
}

export function cloudTtsIntentConfirmDeleteSelectedVoices(): CloudTtsIntent {
  return intent('ConfirmDeleteSelectedVoices');
}

/** 把排除掉的音色全部放回来（源自带目录的那些）。 */
export function cloudTtsIntentRestoreExcludedVoices(): CloudTtsIntent {
  return intent('RestoreExcludedVoices');
}

/** 打开「添加到声音池」弹层；ids 为空时按批量勾选的那一批处理。 */
export function cloudTtsIntentRequestAddToPool(ids: string[]): CloudTtsIntent {
  const it = intent('RequestAddToPool');
  it.voiceIds = ids;
  return it;
}

export function cloudTtsIntentDismissPoolPicker(): CloudTtsIntent {
  return intent('DismissPoolPicker');
}

export function cloudTtsIntentConfirmAddToPool(poolId: string): CloudTtsIntent {
  return intent('ConfirmAddToPool', poolId);
}

export function cloudTtsIntentEditVoice(id: string): CloudTtsIntent {
  return intent('EditVoice', id);
}

export function cloudTtsIntentUpdateEngineEditor(editor: CloudTtsEngineEditorUi): CloudTtsIntent {
  const it = intent('UpdateEngineEditor', editor.name);
  it.engineEditor = editor;
  return it;
}

export function cloudTtsIntentUpdateVoiceEditor(editor: TtsVoicePresetEditorUi): CloudTtsIntent {
  const it = intent('UpdateVoiceEditor', editor.voiceId);
  it.voiceEditor = editor;
  return it;
}

export function cloudTtsIntentDismissEngineEditor(): CloudTtsIntent {
  return intent('DismissEngineEditor');
}

export function cloudTtsIntentDismissVoiceEditor(): CloudTtsIntent {
  return intent('DismissVoiceEditor');
}

export function cloudTtsIntentDismissVoiceEnginePicker(): CloudTtsIntent {
  return intent('DismissVoiceEnginePicker');
}

export function cloudTtsIntentSelectEngine(engineType: string, engineId: string): CloudTtsIntent {
  return intent('SelectEngine', engineType, engineId);
}

export function cloudTtsIntentDiscoverVoices(): CloudTtsIntent {
  return intent('DiscoverVoices');
}

export function cloudTtsIntentSelectVoice(id: string): CloudTtsIntent {
  return intent('SelectVoice', id);
}

export function cloudTtsIntentTestEngine(): CloudTtsIntent {
  return intent('TestEngine');
}

export function cloudTtsIntentPreview(): CloudTtsIntent {
  return intent('Preview');
}

/**
 * 列表行上的试听按钮：不打开编辑弹窗，直接按该音色合成一句。
 * text 非空 = 用这句（试听悬浮窗里正在编辑的草稿），否则用已保存的默认文本。
 */
export function cloudTtsIntentPreviewVoice(id: string, text: string | undefined = undefined): CloudTtsIntent {
  return intent('PreviewVoice', id, text === undefined ? '' : text);
}

/** 保存默认试听文本（试听悬浮窗的「确定」）。 */
export function cloudTtsIntentSavePreviewText(text: string): CloudTtsIntent {
  return intent('SavePreviewText', text);
}

export function cloudTtsIntentSave(): CloudTtsIntent {
  return intent('Save');
}

export function cloudTtsIntentDismissError(): CloudTtsIntent {
  return intent('DismissError');
}

export function cloudTtsIntentCopyError(): CloudTtsIntent {
  return intent('CopyError');
}

export function cloudTtsIntentReportError(message: string): CloudTtsIntent {
  return intent('ReportError', message);
}

/** 云端 TTS 页的一次性副作用。 */
export interface CloudTtsEffect {
  kind: string;
  /** 提示文案 / 待复制文本 / 试听音频路径，按 kind 取用。 */
  message: string;
  /** PlayPreview 的音频路径；CopyText 时为第二条文案。 */
  path: string;
  /** OpenHttpTtsLogin 的引擎 id。 */
  engineId: number;
}

export function cloudTtsEffectShowToast(message: string): CloudTtsEffect {
  return { kind: 'ShowToast', message: message, path: '', engineId: 0 };
}

export function cloudTtsEffectPlayPreview(path: string): CloudTtsEffect {
  return { kind: 'PlayPreview', message: '', path: path, engineId: 0 };
}

export function cloudTtsEffectCopyText(text: string, message: string): CloudTtsEffect {
  return { kind: 'CopyText', message: text, path: message, engineId: 0 };
}

export function cloudTtsEffectOpenHttpTtsImportPicker(): CloudTtsEffect {
  return { kind: 'OpenHttpTtsImportPicker', message: '', path: '', engineId: 0 };
}

export function cloudTtsEffectOpenHttpTtsExportPicker(): CloudTtsEffect {
  return { kind: 'OpenHttpTtsExportPicker', message: '', path: '', engineId: 0 };
}

export function cloudTtsEffectOpenHttpTtsLogin(engineId: number): CloudTtsEffect {
  return { kind: 'OpenHttpTtsLogin', message: '', path: '', engineId: engineId };
}

/** 云端 TTS 页的对话框（非空 = 打开中）。 */
export interface CloudTtsDialog {
  kind: string;
  message: string;
  /** DeleteVoice / DeleteVoices 的目标音色 id 与标题。 */
  voiceId: string;
  voiceTitle: string;
  /** DeleteVoices 的待删 id 列表与数量（数量只用于文案）。 */
  voiceIds: string[];
  count: number;
  /** DefaultEngineScope 的当前值与标题。 */
  scopeValue: string;
  scopeTitle: string;
}

function dialog(kind: string): CloudTtsDialog {
  return {
    kind: kind, message: '', voiceId: '', voiceTitle: '',
    voiceIds: [], count: 0, scopeValue: '', scopeTitle: ''
  };
}

export function cloudTtsDialogError(message: string): CloudTtsDialog {
  const d = dialog('Error');
  d.message = message;
  return d;
}

export function cloudTtsDialogDeleteVoice(id: string, title: string): CloudTtsDialog {
  const d = dialog('DeleteVoice');
  d.voiceId = id;
  d.voiceTitle = title;
  return d;
}

/** 批量删除确认：count 只用于文案，真正删的是 ids。 */
export function cloudTtsDialogDeleteVoices(ids: string[], count: number): CloudTtsDialog {
  const d = dialog('DeleteVoices');
  d.voiceIds = ids;
  d.count = count;
  return d;
}

export function cloudTtsDialogDefaultEngineScope(value: string, title: string): CloudTtsDialog {
  const d = dialog('DefaultEngineScope');
  d.scopeValue = value;
  d.scopeTitle = title;
  return d;
}
