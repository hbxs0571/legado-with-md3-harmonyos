import { AppTopBar } from '../components/TopBar';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import { UiSwitch } from '../components/settings/UiSwitch';
import { AloudSliderSetting } from '../components/ReadAloudGlassWidgets';
import {
  BODY_LARGE, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { VoiceEffectPreset, copyVoiceEffectPreset, voiceEffectPreset } from '../data/VoiceEffectRepository';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { pickJsonText, saveJsonText } from '../reader/cast/VoiceEffectTransfer';

/**
 * 变声器管理页（朗读规则 → 变声器），对齐上游
 * `ui/book/readaloud/cast/VoiceEffectScreen.kt`（468 行）
 * + `VoiceEffectViewModel.kt`（153 行）+ `VoiceEffectContract.kt`（55 行）。
 *
 * 页面结构逐段对应上游：
 * ① 顶栏「变声器」+ 两颗动作（导入导出 / 新建）；
 * ② 列表首项是长说明（音高语速对所有引擎生效；混响金属感要文件合成才生效）；
 * ③ 有「会话级效果挂不上」的行时，追加一行 tertiary 色提示；
 * ④ 行 = 名称 + 摘要（音高 ×1.00 · 语速 ×1.00 · 大厅 · 金属感）+ 启用开关 + 删除，
 *    整行点击打开编辑；
 * ⑤ 导入导出浮层三项：导入 / 导出 / 恢复内置预设；
 * ⑥ 编辑弹层：名称 + 音高滑杆 + 语速滑杆 + 混响下拉 + 金属感开关。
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
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  // ===== 数据 =====
  @State rows: VoiceEffectPreset[] = [];
  /** 有任一行带会话级效果（混响/金属感）时列表顶部要加提示，与上游同口径。 */
  @State sessionDropped: boolean = false;

  // ===== 编辑弹层 =====
  @State editVisible: boolean = false;
  @State editIsNew: boolean = true;
  @State draftName: string = '';
  @State draftPitch: number = 1;
  @State draftSpeed: number = 1;
  @State draftReverb: number = 0;
  @State draftMetal: boolean = false;
  @State editError: string = '';
  /** 编辑中的原始行：保存时用它回填 builtin / createdAt / order。 */
  @State editSource: VoiceEffectPreset | undefined = undefined;
  @State reverbMenuVisible: boolean = false;

  // ===== 删除确认 =====
  @State deleteVisible: boolean = false;
  @State deleteTargetName: string = '';

  // ===== 导入导出 =====
  @State ioSheetVisible: boolean = false;

  aboutToAppear(): void {
    this.reload();
  }

  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const rows = await VoiceEffectStore.list(context);
    let dropped = false;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined && VoiceEffectStore.needsSessionEffect(row)) {
        dropped = true;
        break;
      }
    }
    this.rows = rows;
    this.sessionDropped = dropped;
  }

  // ===== 文案与格式化 =====

  /** 混响七档中文名（上游 voice_effect_reverb_*）。 */
  private reverbNames(): string[] {
    return ['无', '小房间', '中房间', '大房间', '中厅', '大厅', '板式'];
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

  /** 行摘要（上游 `summaryOf`）：音高 ×1.00 · 语速 ×1.00 · 大厅 · 金属感。 */
  private summaryOf(preset: VoiceEffectPreset): string {
    let text = `音高 ×${this.formatRate(preset.pitch)} · 语速 ×${this.formatRate(preset.speed)}`;
    if (preset.reverbPreset !== VoiceEffectStore.REVERB_NONE) {
      text = `${text} · ${this.reverbLabel(preset.reverbPreset)}`;
    }
    if (preset.metal) {
      text = `${text} · 金属感`;
    }
    if (VoiceEffectStore.needsSessionEffect(preset)) {
      // 本地播放侧挂不上混响与金属感，行摘要里直接标出来，不让用户对着原声猜。
      text = `${text} · 当前引擎下这一层不生效`;
    }
    return text;
  }

  // ===== 交互 =====

  private openCreate(): void {
    this.editIsNew = true;
    this.editSource = undefined;
    this.draftName = '';
    this.draftPitch = 1;
    this.draftSpeed = 1;
    this.draftReverb = VoiceEffectStore.REVERB_NONE;
    this.draftMetal = false;
    this.editError = '';
    this.editVisible = true;
  }

  private openEdit(preset: VoiceEffectPreset): void {
    this.editIsNew = false;
    this.editSource = preset;
    this.draftName = preset.name;
    this.draftPitch = preset.pitch;
    this.draftSpeed = preset.speed;
    this.draftReverb = preset.reverbPreset;
    this.draftMetal = preset.metal;
    this.editError = '';
    this.editVisible = true;
  }

  private async saveDraft(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const name = this.draftName.trim();
    if (name.length === 0) {
      this.editError = '请填写变声器名称';
      return;
    }
    // 改名要按名字定位原行：上游主键就是名字，改名前先删旧行，否则会多出一条。
    const source = this.editSource;
    if (source !== undefined && source.name !== name) {
      const clash = await VoiceEffectStore.list(context);
      for (let index = 0; index < clash.length; index++) {
        const row = clash[index];
        if (row !== undefined && row.name === name) {
          this.editError = `已经有同名的变声器：${name}`;
          return;
        }
      }
      await VoiceEffectStore.delete(context, source.name);
    }
    const preset = source !== undefined ? copyVoiceEffectPreset(source) : voiceEffectPreset(name);
    preset.name = name;
    preset.pitch = this.draftPitch;
    preset.speed = this.draftSpeed;
    preset.reverbPreset = this.draftReverb;
    preset.metal = this.draftMetal;
    await VoiceEffectStore.save(context, preset);
    this.editVisible = false;
    await this.reload();
    this.onToast('已保存');
  }

  private async toggleEnabled(preset: VoiceEffectPreset, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoiceEffectStore.setEnabled(context, preset.name, enabled);
    await this.reload();
  }

  private async confirmDelete(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoiceEffectStore.delete(context, this.deleteTargetName);
    this.deleteVisible = false;
    await this.reload();
  }

  private async restoreBuiltins(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    await VoiceEffectStore.restoreBuiltins(context);
    await this.reload();
    this.onToast('已恢复内置预设');
  }

  private async importFromFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const text = await pickJsonText(context);
    if (text === undefined) {
      return;
    }
    const count = await VoiceEffectStore.importText(context, text);
    await this.reload();
    this.onToast(count > 0 ? '变声器已导入' : '导入失败：文件不是变声器预设 JSON');
  }

  private async exportToFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const text = await VoiceEffectStore.exportText(context);
    if (text.length === 0) {
      this.onToast('没有可导出的变声器预设');
      return;
    }
    const fileName = `voice_effect_${Date.now()}.json`;
    const saved = await saveJsonText(context, fileName, text);
    if (saved) {
      this.onToast('变声器已导出');
    }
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
    .accessibilityText('返回')
    .onClick(() => this.onBack());
  }

  @Builder
  topBarActions() {
    Row({ space: 4 }) {
      Stack() {
        AppGlyph({ name: 'uploadFile', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('变声器导入/导出')
      .onClick(() => { this.ioSheetVisible = true; });

      Stack() {
        AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorTextPrimary })
      }
      .width(40).height(40).borderRadius(20)
      .accessibilityText('新建变声器')
      .onClick(() => this.openCreate());
    }
  }

  @Builder
  effectRow(preset: VoiceEffectPreset) {
    Row() {
      Column() {
        Text(preset.name)
          .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.summaryOf(preset))
          .fontSize(LABEL_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(2)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => this.openEdit(preset))

      UiSwitch({
        title: '',
        detail: '',
        value: preset.enabled,
        showDivider: false,
        onChange: (enabled: boolean) => { this.toggleEnabled(preset, enabled); }
      })
        .margin({ left: 8 })

      Stack() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextTertiary })
      }
      .width(36).height(36).borderRadius(18)
      .margin({ left: 4 })
      .accessibilityText('删除')
      .onClick(() => {
        this.deleteTargetName = preset.name;
        this.deleteVisible = true;
      })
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
        label: '音高',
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
        Text('混响')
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
        Text('金属感')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        UiSwitch({
          title: '',
          detail: '',
          value: this.draftMetal,
          showDivider: false,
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

      if (this.editError.length > 0) {
        Text(this.editError)
          .fontSize(BODY_SMALL).fontColor('#E5484D').width('100%')
      }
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
      ThemeGroupColumn({ title: '变声器导入/导出' }) {
        ThemeGroupItem({ first: true }) {
          this.ioRow('cloudDownload', '导入变声器')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileSave', '导出变声器')
        }
        ThemeGroupItem({}) {
          this.ioRow('profileRefresh', '恢复内置预设')
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 24 })
  }

  @Builder
  ioRow(iconName: string, title: string) {
    Row() {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 22, tint: this.themeColorTextSecondary })
        .margin({ right: 14 })
      Text(title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => {
      this.ioSheetVisible = false;
      if (title === '导入变声器') {
        this.importFromFile();
      } else if (title === '导出变声器') {
        this.exportToFile();
      } else {
        this.restoreBuiltins();
      }
    })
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
            Text('角色配音可再叠一层变声效果。音高与语速对所有朗读引擎生效；混响与金属感要挂在朗读播放器的音频会话上，鸿蒙播放侧没有对等的音效接口，本机只有语速真正生效。')
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          }

          if (this.sessionDropped) {
            ListItem() {
              Text('列表里带混响或金属感的预设，在当前引擎下这一层不生效，只有音高/语速起作用。')
                .fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
                .width('100%')
                .padding({ left: 16, right: 16, bottom: 8 })
            }
          }

          ForEach(this.rows, (preset: VoiceEffectPreset) => {
            ListItem() {
              this.effectRow(preset)
            }
          }, (preset: VoiceEffectPreset) => preset.name)

          if (this.rows.length === 0) {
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

      // ===== 编辑弹层（常驻组合 + show/data：关闭那一刻才留得住草稿与退场动画） =====
      AppAlertDialog({
        title: this.editIsNew ? '新建变声器' : '编辑变声器',
        confirmText: '保存',
        dismissText: '取消',
        onConfirm: () => { this.saveDraft(); },
        onDismiss: () => { this.editVisible = false; },
        content: () => { this.editDialogContent(); }
      })
        .visibility(this.editVisible ? Visibility.Visible : Visibility.None)

      AppAlertDialog({
        title: '删除变声器',
        text: '删除后，绑定了这个预设的角色不再变声。',
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => { this.confirmDelete(); },
        onDismiss: () => { this.deleteVisible = false; }
      })
        .visibility(this.deleteVisible ? Visibility.Visible : Visibility.None)

      if (this.ioSheetVisible) {
        Column() {
          Column() {
            Blank().layoutWeight(1)
          }
          .width('100%')
          .onClick(() => { this.ioSheetVisible = false; })
          Column() {
            this.ioSheetContent()
          }
          .width('100%')
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#52000000')
        .position({ x: 0, y: 0 })
      }
    }
    .width('100%')
    .height('100%')
  }
}
