/**
 * 变声器管理页状态容器。
 *
 * 逐项对齐上游 `ui/book/readaloud/cast/VoiceEffectViewModel.kt`（153 行）：
 *   - 上游 `init { refresh() }`，本地 `initialize()` 后立刻拉一次全量；
 *   - 上游 `launchIo { runCatching { ... } }` 是「后台执行 + 吞异常」，
 *     本地用 `enqueue()` 串行链表达：所有读写按调用顺序执行，异常只记日志不外抛，
 *     避免「连点两次开关」并发写；
 *   - `Save` 的护栏照抄上游：名字 `trim()` 为空 → toast「请填写变声器名称」并 return，
 *     **弹层保持打开**；非空则**先关弹层**（`editTarget = undefined`）再异步落库。
 *     上游注释写明「草稿全在弹层里，点保存才落库，关掉就是丢弃，没有需要反悔的中间态」。
 *
 * 与上游的两处结构差异，都因为本地没有对应能力，不做假实现：
 *   1. 上游 `ExportTo(uri)` 的 uri 来自 SAF 的 `CreateDocument`；本地是
 *      `picker.DocumentViewPicker.save`，所以 uri 由页面选好后再发 `ExportTo(uri)`，
 *      容器只负责序列化 + 写文件（分工与上游一致：VM 不碰选择器）。
 *   2. 上游 `ReadAloud.supportsSessionAudioEffect` 在本地恒为 false：鸿蒙 AVPlayer
 *      只有 `setPlaybackRate`，没有音高 / 混响 / 金属感的播放侧 API
 *      （`AudioLoopback.setReverbPreset` 是耳返用的）。因此凡是带混响或金属感的预设，
 *      `sessionLayerDropped` 恒为 true，页面按上游口径把这一层标出来。
 */

import { Context } from '@kit.AbilityKit';
import {
  VoiceEffectEffect,
  VoiceEffectIntent,
  VoiceEffectRow,
  VoiceEffectUiState,
  emptyVoiceEffectUiState,
  voiceEffectEffectOpenImporter,
  voiceEffectEffectSaveExporter,
  voiceEffectEffectShowToast
} from '../domain/contract/VoiceEffectContract';
import { VoiceEffectPreset, copyVoiceEffectPreset, voiceEffectPreset } from '../data/repository/VoiceEffectRepository';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { writeTextToUri } from '../reader/cast/VoiceEffectTransfer';
import { Strings } from '../lib/Strings';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class VoiceEffectUiStateModel implements VoiceEffectUiState {
  rows: VoiceEffectRow[] = [];
  // 契约里这两项是「类型含 undefined 的必需字段」，不是可选属性，
  // 所以这里不能用 `?`，否则 ArkTS 判实现类没满足接口。
  editTarget: VoiceEffectPreset | undefined = undefined;
  isNew: boolean = false;
  deleteTarget: VoiceEffectPreset | undefined = undefined;
  showIoSheet: boolean = false;

  constructor(state?: VoiceEffectUiState) {
    if (state !== undefined) {
      this.rows = VoiceEffectUiStateModel.copyRows(state.rows);
      const edit: VoiceEffectPreset | undefined = state.editTarget;
      this.editTarget = edit === undefined ? undefined : copyVoiceEffectPreset(edit);
      this.isNew = state.isNew;
      const del: VoiceEffectPreset | undefined = state.deleteTarget;
      this.deleteTarget = del === undefined ? undefined : copyVoiceEffectPreset(del);
      this.showIoSheet = state.showIoSheet;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): VoiceEffectUiStateModel {
    return new VoiceEffectUiStateModel(this);
  }

  /** 逐行复制（ArkTS 不能用对象展开语法，也不能直接 map 出同引用）。 */
  static copyRows(rows: VoiceEffectRow[]): VoiceEffectRow[] {
    return rows.map((row: VoiceEffectRow): VoiceEffectRow => {
      return {
        preset: copyVoiceEffectPreset(row.preset),
        summary: row.summary,
        sessionLayerDropped: row.sessionLayerDropped
      };
    });
  }
}

export class VoiceEffectViewModel {
  /**
   * 当前朗读引擎能不能挂会话级音效（混响 / 金属感）。
   *
   * 上游读 `ReadAloud.supportsSessionAudioEffect`：系统 TTS 直读时为 false、
   * 走文件合成时为 true。鸿蒙侧 AVPlayer 没有音高与音效接口，
   * 两条路都挂不上，所以这里是常量 false —— 不是「还没接」，是平台没有这个能力。
   */
  private static readonly SESSION_AUDIO_EFFECT_SUPPORTED: boolean = false;

  private state: VoiceEffectUiStateModel = new VoiceEffectUiStateModel(emptyVoiceEffectUiState());
  private stateSink: ((state: VoiceEffectUiState) => void) | undefined = undefined;
  private effectSink: ((effect: VoiceEffectEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: VoiceEffectUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: VoiceEffectEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): VoiceEffectUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `init { refresh() }`）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.refresh();
      });
    }
  }

  onIntent(intent: VoiceEffectIntent): void {
    switch (intent.kind) {
      case 'Refresh':
        this.enqueue(async (): Promise<void> => {
          await this.refresh();
        });
        break;
      case 'ShowCreate':
        this.mutate((): void => {
          this.state.isNew = true;
          this.state.editTarget = voiceEffectPreset('');
        });
        break;
      case 'ShowEdit': {
        const preset: VoiceEffectPreset | undefined = intent.preset;
        if (preset === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.isNew = false;
          this.state.editTarget = copyVoiceEffectPreset(preset);
        });
        break;
      }
      case 'DismissEdit':
        this.mutate((): void => {
          this.state.editTarget = undefined;
        });
        break;
      case 'Save':
        this.save(intent.preset);
        break;
      case 'Toggle':
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          await VoiceEffectStore.setEnabled(context, intent.textValue, intent.boolValue);
          await this.refresh();
        });
        break;
      case 'ShowDelete': {
        const preset: VoiceEffectPreset | undefined = intent.preset;
        if (preset === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.deleteTarget = copyVoiceEffectPreset(preset);
        });
        break;
      }
      case 'DismissDelete':
        this.mutate((): void => {
          this.state.deleteTarget = undefined;
        });
        break;
      case 'Delete':
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          await VoiceEffectStore.delete(context, intent.textValue);
          await this.refresh();
        });
        break;
      case 'RestoreBuiltins':
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          await VoiceEffectStore.restoreBuiltins(context);
          await this.refresh();
          this.emit(voiceEffectEffectShowToast(Strings.get('voice_effect_restored')));
        });
        break;
      case 'ShowIoSheet':
        this.mutate((): void => {
          this.state.showIoSheet = true;
        });
        break;
      case 'DismissIoSheet':
        this.mutate((): void => {
          this.state.showIoSheet = false;
        });
        break;
      case 'OpenImporter':
        this.emit(voiceEffectEffectOpenImporter());
        break;
      case 'RequestExporter':
        // 上游这里发的是 `SaveExporter("voice_effect_${System.currentTimeMillis()}.json")`
        this.emit(voiceEffectEffectSaveExporter(`voice_effect_${Date.now()}.json`));
        break;
      case 'ImportFrom':
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const count: number = await VoiceEffectStore.importText(context, intent.textValue);
          await this.refresh();
          this.emit(voiceEffectEffectShowToast(
            count > 0 ? '变声器已导入' : Strings.get('voice_effect_import_failed')
          ));
        });
        break;
      case 'ExportTo':
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const text: string = await VoiceEffectStore.exportText(context);
          // 上游这里整段包在 runCatching 里、成功失败都不 toast，本地照办
          await writeTextToUri(intent.textValue, text);
        });
        break;
      default:
        break;
    }
  }

  /** 上游 `save(preset)`：名字护栏 → 先关弹层 → 异步落库 + 提示。 */
  private save(preset: VoiceEffectPreset | undefined): void {
    if (preset === undefined) {
      return;
    }
    const name: string = preset.name.trim();
    if (name.length === 0) {
      this.emit(voiceEffectEffectShowToast(Strings.get('voice_effect_name_empty')));
      return;
    }
    // 先关弹层：上游注释「点保存才落库，关掉就是丢弃，没有需要反悔的中间态」
    this.mutate((): void => {
      this.state.editTarget = undefined;
    });
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      const next: VoiceEffectPreset = copyVoiceEffectPreset(preset);
      next.name = name;
      await VoiceEffectStore.save(context, next);
      await this.refresh();
      this.emit(voiceEffectEffectShowToast('已保存'));
    });
  }

  /** 上游 `refresh()`：重取全量并重算每行摘要与会话层可挂性。 */
  private async refresh(): Promise<void> {
    const context: Context = this.context();
    const presets: VoiceEffectPreset[] = await VoiceEffectStore.list(context);
    const rows: VoiceEffectRow[] = presets.map((preset: VoiceEffectPreset): VoiceEffectRow => {
      const dropped: boolean = !VoiceEffectViewModel.SESSION_AUDIO_EFFECT_SUPPORTED &&
        VoiceEffectStore.needsSessionEffect(preset);
      return {
        preset: copyVoiceEffectPreset(preset),
        summary: this.summaryOf(preset, dropped),
        sessionLayerDropped: dropped
      };
    });
    this.mutate((): void => {
      this.state.rows = rows;
    });
  }

  /** 上游 `summaryOf(preset, dropped)`：音高 ×1.00 · 语速 ×1.00 · 大厅 · 金属感。 */
  private summaryOf(preset: VoiceEffectPreset, dropped: boolean): string {
    const parts: string[] = [
      `音高 ×${VoiceEffectViewModel.formatRate(preset.pitch)}`,
      `语速 ×${VoiceEffectViewModel.formatRate(preset.speed)}`
    ];
    if (preset.reverbPreset !== VoiceEffectStore.REVERB_NONE) {
      parts.push(VoiceEffectViewModel.reverbLabel(preset.reverbPreset));
    }
    if (preset.metal) {
      parts.push(Strings.get('voice_effect_metal'));
    }
    const text: string = parts.join(' · ');
    return dropped ? `${text} · 当前引擎下这一层不生效` : text;
  }

  /** 上游 `reverbRes` 的六档映射；越界或 `REVERB_NONE` 之外的未知值一律按「板式」（上游 `else -> plate`）。 */
  private static reverbLabel(preset: number): string {
    switch (preset) {
      case VoiceEffectStore.REVERB_SMALL_ROOM:
        return Strings.get('voice_effect_reverb_small_room');
      case VoiceEffectStore.REVERB_MEDIUM_ROOM:
        return Strings.get('voice_effect_reverb_medium_room');
      case VoiceEffectStore.REVERB_LARGE_ROOM:
        return Strings.get('voice_effect_reverb_large_room');
      case VoiceEffectStore.REVERB_MEDIUM_HALL:
        return Strings.get('voice_effect_reverb_medium_hall');
      case VoiceEffectStore.REVERB_LARGE_HALL:
        return Strings.get('voice_effect_reverb_large_hall');
      case VoiceEffectStore.REVERB_PLATE:
        return Strings.get('voice_effect_reverb_plate');
      default:
        return Strings.get('voice_effect_reverb_plate');
    }
  }

  /** 上游 `formatRate` = `String.format(Locale.getDefault(), "%.2f", value)`。 */
  private static formatRate(value: number): string {
    return value.toFixed(2);
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('VoiceEffectViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`变声器操作失败：${error.message}`);
      });
  }

  private snapshot(): VoiceEffectUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: VoiceEffectEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
