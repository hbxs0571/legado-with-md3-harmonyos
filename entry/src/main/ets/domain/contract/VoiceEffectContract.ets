/**
 * 变声器管理页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/readaloud/cast/VoiceEffectContract.kt`（55 行，全文）。
 *
 * `VoiceEffectPreset` 直接复用 `data/VoiceEffectRepository.ets` 的同名实体 ——
 * 它是数据库行，契约层不另起一套同形接口（ArkTS 名义类型，两套不能互赋）。
 */
import { VoiceEffectPreset } from '../../data/repository/VoiceEffectRepository';

/**
 * 上游 `:15-22 VoiceEffectUiState`（5 字段）。
 *
 * 三处需要留意：
 * - `editTarget` 非空即弹编辑框；新建时是一条**未落库**的空预设（`isNew` 为 true）；
 * - `deleteTarget` 与 `editTarget` 互斥，二者不会同时非空；
 * - `showIoSheet` 是导入导出面板的显隐。
 */
export interface VoiceEffectUiState {
  rows: VoiceEffectRow[];
  editTarget: VoiceEffectPreset | undefined;
  isNew: boolean;
  deleteTarget: VoiceEffectPreset | undefined;
  showIoSheet: boolean;
}

/** 上游 `VoiceEffectUiState()` 的默认值。 */
export function emptyVoiceEffectUiState(): VoiceEffectUiState {
  return {
    rows: [],
    editTarget: undefined,
    isNew: false,
    deleteTarget: undefined,
    showIoSheet: false
  };
}

/**
 * 上游 `:24-30 VoiceEffectRow`（3 字段）。
 *
 * `summary` 是「音高 / 语速 / 混响 / 金属感」的中文摘要，在上游 ViewModel 里用
 * 资源串拼好，界面只管显示 —— 本地同样在 impl 里拼，契约层只承载结果。
 *
 * `sessionLayerDropped`：混响 / 金属感在当前朗读引擎下挂不上
 * （系统 TTS 直读时没有我们持有的播放器），界面据此显示提示。
 */
export interface VoiceEffectRow {
  preset: VoiceEffectPreset;
  summary: string;
  sessionLayerDropped: boolean;
}

/** 上游 `:32-49 VoiceEffectIntent` 16 类的判别值。 */
export type VoiceEffectIntentKind =
  | 'Refresh' | 'ShowCreate' | 'ShowEdit' | 'DismissEdit' | 'Save' | 'Toggle'
  | 'ShowDelete' | 'DismissDelete' | 'Delete' | 'RestoreBuiltins' | 'ShowIoSheet'
  | 'DismissIoSheet' | 'OpenImporter' | 'RequestExporter' | 'ImportFrom' | 'ExportTo';

/**
 * 上游 `VoiceEffectIntent`。
 *
 * 参数承载：
 * - `ShowEdit(preset)` / `Save(preset)` / `ShowDelete(preset)` → `preset`；
 * - `Toggle(name, enabled)` → `textValue` + `boolValue`；
 * - `Delete(name)` → `textValue`；
 * - `ImportFrom(text)` → `textValue`；
 * - `ExportTo(uri)` → `textValue`（上游是 `android.net.Uri`，本地用 uri 字符串）。
 */
export interface VoiceEffectIntent {
  kind: VoiceEffectIntentKind;
  textValue: string;
  boolValue: boolean;
  preset: VoiceEffectPreset | undefined;
}

/** 上游 `Refresh`。 */
export function voiceEffectIntentRefresh(): VoiceEffectIntent {
  return { kind: 'Refresh', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `ShowCreate`。 */
export function voiceEffectIntentShowCreate(): VoiceEffectIntent {
  return { kind: 'ShowCreate', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `ShowEdit(preset)`。 */
export function voiceEffectIntentShowEdit(preset: VoiceEffectPreset): VoiceEffectIntent {
  return { kind: 'ShowEdit', textValue: '', boolValue: false, preset: preset };
}

/** 上游 `DismissEdit`。 */
export function voiceEffectIntentDismissEdit(): VoiceEffectIntent {
  return { kind: 'DismissEdit', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `Save(preset)`。 */
export function voiceEffectIntentSave(preset: VoiceEffectPreset): VoiceEffectIntent {
  return { kind: 'Save', textValue: '', boolValue: false, preset: preset };
}

/** 上游 `Toggle(name, enabled)`。 */
export function voiceEffectIntentToggle(name: string, enabled: boolean): VoiceEffectIntent {
  return { kind: 'Toggle', textValue: name, boolValue: enabled, preset: undefined };
}

/** 上游 `ShowDelete(preset)`。 */
export function voiceEffectIntentShowDelete(preset: VoiceEffectPreset): VoiceEffectIntent {
  return { kind: 'ShowDelete', textValue: '', boolValue: false, preset: preset };
}

/** 上游 `DismissDelete`。 */
export function voiceEffectIntentDismissDelete(): VoiceEffectIntent {
  return { kind: 'DismissDelete', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `Delete(name)`。 */
export function voiceEffectIntentDelete(name: string): VoiceEffectIntent {
  return { kind: 'Delete', textValue: name, boolValue: false, preset: undefined };
}

/** 上游 `RestoreBuiltins`。 */
export function voiceEffectIntentRestoreBuiltins(): VoiceEffectIntent {
  return { kind: 'RestoreBuiltins', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `ShowIoSheet`。 */
export function voiceEffectIntentShowIoSheet(): VoiceEffectIntent {
  return { kind: 'ShowIoSheet', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `DismissIoSheet`。 */
export function voiceEffectIntentDismissIoSheet(): VoiceEffectIntent {
  return { kind: 'DismissIoSheet', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `OpenImporter`。 */
export function voiceEffectIntentOpenImporter(): VoiceEffectIntent {
  return { kind: 'OpenImporter', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `RequestExporter`。 */
export function voiceEffectIntentRequestExporter(): VoiceEffectIntent {
  return { kind: 'RequestExporter', textValue: '', boolValue: false, preset: undefined };
}

/** 上游 `ImportFrom(text)`。 */
export function voiceEffectIntentImportFrom(text: string): VoiceEffectIntent {
  return { kind: 'ImportFrom', textValue: text, boolValue: false, preset: undefined };
}

/** 上游 `ExportTo(uri)`；本地传 uri 字符串。 */
export function voiceEffectIntentExportTo(uri: string): VoiceEffectIntent {
  return { kind: 'ExportTo', textValue: uri, boolValue: false, preset: undefined };
}

/** 上游 `:51-55 VoiceEffectEffect`：三支。 */
export interface VoiceEffectEffect {
  kind: string;
  message: string;
  fileName: string;
}

/** 上游 `ShowToast(message)`。 */
export function voiceEffectEffectShowToast(message: string): VoiceEffectEffect {
  return { kind: 'ShowToast', message: message, fileName: '' };
}

/** 上游 `OpenImporter`。 */
export function voiceEffectEffectOpenImporter(): VoiceEffectEffect {
  return { kind: 'OpenImporter', message: '', fileName: '' };
}

/** 上游 `SaveExporter(fileName)`。 */
export function voiceEffectEffectSaveExporter(fileName: string): VoiceEffectEffect {
  return { kind: 'SaveExporter', message: '', fileName: fileName };
}
