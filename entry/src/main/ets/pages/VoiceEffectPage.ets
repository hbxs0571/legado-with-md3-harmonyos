import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { AloudSliderSetting } from '../components/ReadAloudGlassWidgets';
import {
  BODY_LARGE, BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL,
  TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { VoiceEffectPreset, copyVoiceEffectPreset, voiceEffectPreset } from '../data/repository/VoiceEffectRepository';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { pickJsonText, pickSaveUri } from '../reader/cast/VoiceEffectTransfer';
import {
  VoiceEffectEffect,
  VoiceEffectIntent,
  VoiceEffectRow,
  VoiceEffectUiState,
  emptyVoiceEffectUiState,
  voiceEffectIntentDelete,
  voiceEffectIntentDismissDelete,
  voiceEffectIntentDismissEdit,
  voiceEffectIntentDismissIoSheet,
  voiceEffectIntentExportTo,
  voiceEffectIntentImportFrom,
  voiceEffectIntentOpenImporter,
  voiceEffectIntentRefresh,
  voiceEffectIntentRequestExporter,
  voiceEffectIntentRestoreBuiltins,
  voiceEffectIntentSave,
  voiceEffectIntentShowCreate,
  voiceEffectIntentShowDelete,
  voiceEffectIntentShowEdit,
  voiceEffectIntentShowIoSheet,
  voiceEffectIntentToggle
} from '../domain/contract/VoiceEffectContract';
import { VoiceEffectViewModel } from '../viewmodel/VoiceEffectViewModel';
import { Strings } from '../lib/Strings';

/**
 * 变声器管理页（朗读规则 → 变声器），对齐上游
 * `ui/book/readaloud/cast/VoiceEffectScreen.kt`（468 行）
 * + `VoiceEffectViewModel.kt`（153 行）+ `VoiceEffectContract.kt`（55 行）。
 *
 * 页面只做三件事：把 `uiState` 画出来、把用户动作翻成 intent、把 effect 变成系统动作。
 * 所有读写与摘要计算都在 `VoiceEffectViewModel` 里，页面不碰 `VoiceEffectStore`。
 *
 * 页面结构逐段对应上游：
 * ① 顶栏「变声器」+ 两颗动作（导入导出 / 新建）；
 * ② 列表首项是长说明（音高语速对所有引擎生效；混响金属感要挂播放器音频会话）；
 * ③ 有「会话级效果挂不上」的行时，追加一行 tertiary 色提示；
 * ④ 行 = 名称 + 摘要 + 启用开关 + 删除，整行点击打开编辑；
 * ⑤ 导入导出浮层三项：导入 / 导出 / 恢复内置预设；
 * ⑥ 编辑弹层：名称 + 音高滑杆 + 语速滑杆 + 混响下拉 + 金属感开关。
 *
 * **草稿留在页面里**（与上游一致：上游 `draft` 是弹层里的 `remember`），
 * 因为它是「还没保存的编辑中状态」，不属于任何持久状态。关掉弹层即丢弃。
 *
 * **与上游的两处差别，都在文件头写清原因，不做假实现**：
 * 1. 上游编辑弹层头部有「草稿试听」（`VoiceAuditionAction`），本地没有等价能力：
 *    试听要「按音色合成一段音频再套变声参数」，而鸿蒙 SDK 没有 TTS 合成到文件的 API
 *    （`@hms.ai.textToSpeech.d.ts` 的 `TextToSpeechEngine` 只有 setListener / speak /
 *    listVoices / stop / isBusy / shutdown），系统 TTS 也没有调速接口。因此不放试听按钮，
 *    避免做一个点了没反应的假控件。
 * 2. 上游的「池 / 音色」两行只服务试听、不写进预设，试听既然不可用，这两行一并省略，
 *    预设本身只描述「怎么变形」，与上游的语义一致。
 *
 * 平台边界（详见 `VoiceEffectStore` 文件头）：`pitch` / `reverbPreset` / `metal`
 * 三层在鸿蒙播放侧没有对等 API，只有 `speed` 能经 `AVPlayer.setPlaybackRate` 生效，
 * 页面按同一口径在说明与行摘要后缀里如实告知。
 */
@Component
export struct VoiceEffectPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  /** 上游 `colorScheme.tertiary`：会话级效果挂不上的提示用这个色位（`VoiceEffectScreen.kt`）。 */
  @StorageProp('themeColorTertiary') themeColorTertiary: string = '#5C5D6B';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  /** 容器推来的全量状态。 */
  @State uiState: VoiceEffectUiState = emptyVoiceEffectUiState();

  // ===== 编辑草稿（弹层内的临时状态，关掉即丢弃） =====
  @State draftName: string = '';
  @State draftPitch: number = 1;
  @State draftSpeed: number = 1;
  @State draftReverb: number = 0;
  @State draftMetal: boolean = false;
  @State reverbMenuVisible: boolean = false;

  private model: VoiceEffectViewModel = new VoiceEffectViewModel();
  /** 上一帧弹层是否打开：只在「刚打开」那一次把草稿重置成目标预设。 */
  private editWasOpen: boolean = false;
  /** 上一帧删除目标名：`uiState.deleteTarget` 换成另一行时同步提示文案。 */
  private lastDeleteName: string = '';

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.model.bindStateSink((state: VoiceEffectUiState) => {
      this.applyState(state);
    });
    this.model.bindEffectSink((effect: VoiceEffectEffect) => {
      this.handleEffect(effect);
    });
    this.model.initialize(context);
  }

  aboutToDisappear(): void {
    this.model.dispose();
  }

  // ===== 状态落地 =====

  private applyState(state: VoiceEffectUiState): void {
    this.uiState = state;
    const open: boolean = state.editTarget !== undefined;
    if (open && !this.editWasOpen) {
      const target: VoiceEffectPreset | undefined = state.editTarget;
      if (target !== undefined) {
        this.resetDraft(target, state.isNew);
      }
    }
    this.editWasOpen = open;
    const deleteName: string = state.deleteTarget === undefined ? '' : state.deleteTarget.name;
    this.lastDeleteName = deleteName;
  }

  private resetDraft(preset: VoiceEffectPreset, isNew: boolean): void {
    this.draftName = isNew ? '' : preset.name;
    this.draftPitch = preset.pitch;
    this.draftSpeed = preset.speed;
    this.draftReverb = preset.reverbPreset;
    this.draftMetal = preset.metal;
    this.reverbMenuVisible = false;
  }

  // ===== effect → 系统动作 =====

  private handleEffect(effect: VoiceEffectEffect): void {
    switch (effect.kind) {
      case 'ShowToast':
        this.onToast(effect.message);
        break;
      case 'OpenImporter':
        this.openImporter();
        break;
      case 'SaveExporter':
        this.saveExporter(effect.fileName);
        break;
      default:
        break;
    }
  }

  private async openImporter(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const text = await pickJsonText(context);
    if (text === undefined) {
      return;
    }
    this.dispatch(voiceEffectIntentImportFrom(text));
  }

  private async saveExporter(fileName: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const uri = await pickSaveUri(context, fileName);
    if (uri === undefined) {
      return;
    }
    this.dispatch(voiceEffectIntentExportTo(uri));
  }

  private dispatch(intent: VoiceEffectIntent): void {
    this.model.onIntent(intent);
  }

  // ===== 文案与格式化 =====

  /** 混响七档中文名（上游 voice_effect_reverb_*）。 */
  private reverbNames(): string[] {
    return ['无', Strings.get('voice_effect_reverb_small_room'), Strings.get('voice_effect_reverb_medium_room'), Strings.get('voice_effect_reverb_large_room'), Strings.get('voice_effect_reverb_medium_hall'), Strings.get('voice_effect_reverb_large_hall'), Strings.get('voice_effect_reverb_plate')];
  }

  private reverbLabel(value: number): string {
    const names = this.reverbNames();
    if (value < 0 || value >= names.length) {
      return names[0] ?? '无';
    }
    return names[value] ?? '无';
  }

  private formatRate(value: number): string {
    return value.toFixed(2);
  }

  private reverbMenuItems(): UiMenuItem[] {
    const names = this.reverbNames();
    const items: UiMenuItem[] = [];
    for (let index = 0; index < names.length; index++) {
      items.push({ key: `${index}`, title: names[index] ?? '', selected: index === this.draftReverb });
    }
    return items;
  }

  // ===== 视图 =====

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      // 上游 contentDescription = R.string.cast_pool_io（「声音池导入/导出」）
      .accessibilityText(Strings.get('cast_pool_io'))
      .onClick(() => this.dispatch(voiceEffectIntentShowIoSheet()));

      Stack() {
        AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText(Strings.get('voice_effect_create'))
      .onClick(() => this.dispatch(voiceEffectIntentShowCreate()));
    }
  }

  @Builder
  effectRow(row: VoiceEffectRow) {
    Row() {
      Column() {
        Text(row.preset.name)
          .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(row.summary)
          .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(2)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      // 不加这条时，左侧 Column 会被右侧的开关组件按「自身最小宽度」压到 0 宽，
      // 标题与摘要整段消失（只剩开关和删除钮）。minWidth: 0 允许它被压缩到 0 以下
      // 之前先让出空间给 layoutWeight 的分配逻辑，实际渲染出来是「开关定宽、文字占余量」。
      .constraintSize({ minWidth: 0 })
      .onClick(() => this.dispatch(voiceEffectIntentShowEdit(row.preset)));

      // 上游 `TinySettingItem(trailingContent = TinySwitch(...))`：尾部是一颗裸开关，
      // 不带标题与说明。这里必须用 UiSwitchControl 而不是 UiSwitch —— UiSwitch 是
      // 「整行」组件（自带 title/detail 与内层 layoutWeight(1)），塞进本行会和左侧
      // Column 抢宽度，把文字压没。
      UiSwitchControl({
        checked: row.preset.enabled,
        scaleValue: 0.72,
        onChange: (enabled: boolean) => {
          this.dispatch(voiceEffectIntentToggle(row.preset.name, enabled));
        }
      })
        .margin({ left: 8 })

      Stack() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextTertiary })
      }
      .width(36).height(36).borderRadius(18)
      .margin({ left: 4 })
      .accessibilityText(Strings.get('delete'))
      .onClick(() => this.dispatch(voiceEffectIntentShowDelete(row.preset)));
    }
    .width('100%')
    .padding({ left: 12, right: 8, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(12)
    .margin({ left: 12, right: 12, bottom: 4 })
  }

  @Builder
  editDialogContent() {
    Column({ space: 10 }) {
      DialogTextInput({
        initialText: this.draftName,
        placeholder: '名称',
        maxLines: 1,
        onValueChange: (value: string) => { this.draftName = value; }
      })

      AloudSliderSetting({
        label: Strings.get('voice_effect_pitch'),
        description: '',
        valueText: `×${this.formatRate(this.draftPitch)}`,
        value: this.draftPitch,
        min: VoiceEffectStore.MIN_PITCH,
        max: VoiceEffectStore.MAX_PITCH,
        step: 0.01,
        onChange: (value: number) => { this.draftPitch = value; }
      })

      AloudSliderSetting({
        label: '语速',
        description: '',
        valueText: `×${this.formatRate(this.draftSpeed)}`,
        value: this.draftSpeed,
        min: VoiceEffectStore.MIN_SPEED,
        max: VoiceEffectStore.MAX_SPEED,
        step: 0.01,
        onChange: (value: number) => { this.draftSpeed = value; }
      })

      // 混响是七个平台预设号，不是连续量：给下拉而不是滑杆，
      // 免得拖出一个「介于小房间和大房间之间」的无效值。
      Row() {
        Text(Strings.get('voice_effect_reverb'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text(this.reverbLabel(this.draftReverb))
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorAccent)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextTertiary })
          .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)
      .onClick(() => { this.reverbMenuVisible = !this.reverbMenuVisible; })
      .bindPopup(this.reverbMenuVisible, {
        builder: () => { this.reverbMenuPanel(); },
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: 240,
        onStateChange: (event: PopupStateChangeParam) => { this.reverbMenuVisible = event.isVisible; }
      })

      Row() {
        Text(Strings.get('voice_effect_metal'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        UiSwitchControl({
          checked: this.draftMetal,
          scaleValue: 0.72,
          onChange: (enabled: boolean) => { this.draftMetal = enabled; }
        })
      }
      .width('100%')
      .padding({ left: 12, right: 8, top: 6, bottom: 6 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(12)

      Text('混响与金属感要挂在播放器的音频会话上，鸿蒙播放侧没有对等的音效接口，本机只有语速真正生效。')
        .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  reverbMenuPanel() {
    UiMenuPanel({
      items: this.reverbMenuItems(),
      panelWidth: 240,
      onSelect: (key: string): void => {
        const index = Number(key);
        if (!Number.isNaN(index)) {
          this.draftReverb = index;
        }
        this.reverbMenuVisible = false;
      }
    })
  }

  @Builder
  ioSheetContent() {
    Column() {
      ThemeGroupColumn({ title: Strings.get('cast_pool_io') }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', Strings.get('voice_effect_import'), () => {
            this.dispatch(voiceEffectIntentDismissIoSheet());
            this.dispatch(voiceEffectIntentOpenImporter());
          })
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', Strings.get('voice_effect_export'), () => {
            this.dispatch(voiceEffectIntentDismissIoSheet());
            this.dispatch(voiceEffectIntentRequestExporter());
          })
        }
        ThemeGroupItem({}) {
          this.ioRow('profileRefresh', Strings.get('voice_effect_restore'), () => {
            this.dispatch(voiceEffectIntentDismissIoSheet());
            this.dispatch(voiceEffectIntentRestoreBuiltins());
          })
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string, action: () => void) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(action)
  }

  build() {
    // 单根：页面主体 + 两个常驻弹层 + 导入导出浮层都挂在这一个 Stack 下。
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '变声器',
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot(); },
          actions: () => { this.topBarActions(); }
        })

        List() {
          ListItem() {
            Text(Strings.get('voice_effect_summary'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          }

          if (this.hasDroppedRow()) {
            ListItem() {
              Text(Strings.get('voice_effect_session_dropped_hint'))
                .fontSize(BODY_SMALL).fontColor(this.themeColorTertiary)
                .width('100%')
                .padding({ left: 16, right: 16, bottom: 8 })
            }
          }

          // key 必须覆盖所有影响这一行显示的字段，不能只用预设名。
          // ArkUI 的 ForEach 在 key 相同时复用旧组件、不重新执行 itemGenerator，
          // 而 `@Builder effectRow(row)` 是「按值传递」的参数，拿不到新数据——
          // 只按名字做 key 时，开关切换后 checked 永远停在初始值，
          // 于是 `!this.checked` 每次都算出同一个结果，连点多次只会反复写同一个值；
          // 编辑保存后摘要也不会刷新。把 enabled 与 summary 一起编进 key 才能重建。
          ForEach(this.uiState.rows, (row: VoiceEffectRow) => {
            ListItem() {
              this.effectRow(row)
            }
          }, (row: VoiceEffectRow) => `${row.preset.name}|${row.preset.enabled}|${row.summary}`)

          if (this.uiState.rows.length === 0) {
            ListItem() {
              Text('还没有变声器预设，点右上角加号新建。')
                .fontSize(BODY_LARGE).fontColor(this.themeColorOnSurfaceVariant)
                .width('100%').textAlign(TextAlign.Center)
                .padding({ top: 40, bottom: 40 })
            }
          }
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .padding({ bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // ===== 删除确认（居中对话框，上游 AppAlertDialog） =====
      AppAlertDialog({
        title: Strings.get('voice_effect_delete'),
        text: Strings.get('voice_effect_delete_tip'),
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.dispatch(voiceEffectIntentDelete(this.lastDeleteName)); },
        onDismiss: () => { this.dispatch(voiceEffectIntentDismissDelete()); }
      })
        .visibility(this.uiState.deleteTarget !== undefined ? Visibility.Visible : Visibility.None)

      // 导入导出浮层：上游是 `OptionSheet`（底部弹出）。
      // 外层必须是 `Stack({ alignContent: Alignment.Bottom })`，不能是 `Column{ Blank().layoutWeight(1); 内容 }`——
      // 后者在没有高度约束的父容器里 Blank 会撑满整屏，把内容 Column 顶出屏幕外
      // （实测遮罩层在、三行入口全部不可见）。同 `ReaderSettingsPage.ets` 的取色面板写法。
      if (this.uiState.showIoSheet) {
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('#52000000')
            .onClick(() => { this.dispatch(voiceEffectIntentDismissIoSheet()); })
            .accessibilityLevel('no')
          Column() {
            this.ioSheetContent()
          }
          .width('100%')
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .height('100%')
        .position({ x: 0, y: 0 })
      }
    }
    .width('100%')
    .height('100%')
    // 编辑面板走 bindSheet：上游是 `AppModalBottomSheet`（底部弹出、拖拽关闭、标题栏
    // 左侧动作 + 右侧保存钮），不是居中 AlertDialog。居中对话框宽度只有 312vp，
    // 四行参数（音高/语速/混响/金属感）在里面会被挤到折行。
    .bindSheet(this.uiState.editTarget !== undefined, this.editSheetContent(), {
      height: 620,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => { this.dispatch(voiceEffectIntentDismissEdit()); }
    })
  }

  /** 编辑面板内容：标题栏（标题 + 保存钮）+ 四行参数。 */
  @Builder
  editSheetContent() {
    Column() {
      Row() {
        Text(this.uiState.isNew ? '新建变声器' : Strings.get('voice_effect_edit'))
          .fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Text('保存')
          .fontSize(LABEL_LARGE)
          .fontColor(this.draftName.trim().length > 0 ? this.themeColorAccent : this.themeColorTextTertiary)
          .onClick(() => {
            if (this.draftName.trim().length === 0) {
              return;
            }
            this.dispatch(voiceEffectIntentSave(this.buildDraft()));
          })
      }
      .width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

      Scroll() {
        Column({ space: 10 }) {
          this.editDialogContent()
        }
        .width('100%').padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
  }

  /** 列表里有没有「会话级效果挂不上」的行（上游 `state.rows.any { it.sessionLayerDropped }`）。 */
  private hasDroppedRow(): boolean {
    const rows: VoiceEffectRow[] = this.uiState.rows;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined && row.sessionLayerDropped) {
        return true;
      }
    }
    return false;
  }

  /** 把页面上的草稿拼成一条预设；新建时基于空预设，编辑时回填原行的 builtin / order / 时间戳。 */
  private buildDraft(): VoiceEffectPreset {
    const target: VoiceEffectPreset | undefined = this.uiState.editTarget;
    const draft: VoiceEffectPreset = target === undefined
      ? voiceEffectPreset('')
      : copyVoiceEffectPreset(target);
    draft.name = this.draftName;
    draft.pitch = this.draftPitch;
    draft.speed = this.draftSpeed;
    draft.reverbPreset = this.draftReverb;
    draft.metal = this.draftMetal;
    return draft;
  }
}
