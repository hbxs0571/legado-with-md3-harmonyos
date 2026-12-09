/**
 * AI 改写预设配置弹层，对齐上游
 * `ui/book/read/sheet/AiRewritePresetConfigSheet.kt`（208 行）。
 *
 * 上游结构（`AppModalBottomSheet(title = ai_rewrite_presets)` 里一个 Column）：
 * ① 顶部一行：说明文字（weight 1）+ 「新增」MediumTonalButton；
 * ② 编辑中时接一个 PresetEditor 卡片（surfaceContainerHigh 底、12 内边距、10 行距，
 *    两个输入框 + 取消/保存）；
 * ③ 错误文字（error 色）；
 * ④ 空态文字，否则一个限高 420 的列表，每项是 onSheetContent 底卡片：
 *    左侧名称（labelLargeEmphasized 单行）+ 要求（bodySmall 两行），右侧编辑/删除两枚按钮；
 * ⑤ 删除确认用 AppAlertDialog。
 *
 * 本地外壳换成阅读域统一的 ReaderSheetShell（自带 scrim 与 28 上圆角），
 * 其余尺寸与层级逐条照抄。
 */

import { LABEL_LARGE_EMPHASIZED, LABEL_SMALL, BODY_SMALL, BODY_MEDIUM, TITLE_MEDIUM } from './typography/TypographyTokens';
import { ReaderSheetShell } from './ReaderSheetShell';
import { AppAlertDialog } from './AppAlertDialog';
import { AppGlyph } from './AppGlyph';
import { AiRewritePresetConfigUiState, AiRewritePresetUi } from '../model/AiReadTextModels';
import { Strings } from '../lib/Strings';

/** 上游 `heightIn(max = 420.dp)`：预设列表的最大高度。 */
const PRESET_LIST_MAX_HEIGHT: number = 420;
/** 上游 `NormalCard` 的圆角（`SettingCard`/`NormalCard` 默认 12dp）。 */
const CARD_CORNER: number = 12;

@Component
export struct AiRewritePresetConfigSheet {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FAF9FD';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#4A4C55';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#757780';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  @Prop state: AiRewritePresetConfigUiState = {
    presets: [], editing: false, editingPresetId: undefined,
    editingName: '', editingInstruction: '', deletePreset: undefined, errorMessage: ''
  };

  onDismiss: () => void = () => {};
  onStartAdd: () => void = () => {};
  onStartEdit: (preset: AiRewritePresetUi) => void = (_preset: AiRewritePresetUi) => {};
  onNameChange: (name: string) => void = (_name: string) => {};
  onInstructionChange: (instruction: string) => void = (_instruction: string) => {};
  onSavePreset: () => void = () => {};
  onCancelEdit: () => void = () => {};
  onRequestDelete: (preset: AiRewritePresetUi) => void = (_preset: AiRewritePresetUi) => {};
  onConfirmDelete: () => void = () => {};
  onDismissDelete: () => void = () => {};

  /** 上游 `ai_rewrite_presets` 标题。 */
  private sheetTitle(): string {
    return '改写要求';
  }

  /** 删除确认正文：上游 `ai_rewrite_preset_delete_confirm(name)`。 */
  private deleteConfirmText(): string {
    const preset = this.state.deletePreset;
    if (preset === undefined) {
      return '';
    }
    return '确定删除「' + preset.name + '」？';
  }

  /** 一枚 tonal 图标按钮，对齐上游 `MediumTonalButton(icon = ...)`。 */
  @Builder
  private TonalIconButton(glyph: 'add' | 'edit' | 'delete', label: string, action: () => void) {
    Row() {
      AppGlyph({ name: glyph === 'add' ? 'add' : (glyph === 'edit' ? 'edit' : 'delete'), glyphSize: 18, tint: this.themeColorTextPrimary })
    }
    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(16)
    .onClick(action)
    .accessibilityText(label)
  }

  /** 带文字的 tonal 按钮，对齐上游 `MediumTonalButton(icon = Add, text = add)`。 */
  @Builder
  private TonalTextButton(label: string, action: () => void) {
    Row({ space: 6 }) {
      AppGlyph({ name: 'add', glyphSize: 18, tint: this.themeColorTextPrimary })
      Text(label).fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
    }
    .padding({ left: 12, right: 14, top: 7, bottom: 7 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(16)
    .onClick(action)
  }

  /** 上游 `PresetEditor`：surfaceContainerHigh 底卡片，两个输入框 + 取消/保存。 */
  @Builder
  private PresetEditor() {
    Column({ space: 10 }) {
      TextInput({ placeholder: '名称', text: this.state.editingName })
        .placeholderFont({ size: BODY_SMALL }).placeholderColor(this.themeColorTextTertiary)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
        .maxLines(1)
        .onChange((value: string) => { this.onNameChange(value); })
      TextArea({ placeholder: '改写要求', text: this.state.editingInstruction })
        .placeholderFont({ size: BODY_SMALL }).placeholderColor(this.themeColorTextTertiary)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
        .constraintSize({ minHeight: 72, maxHeight: 160 })
        .onChange((value: string) => { this.onInstructionChange(value); })
      // 上游 `ConfirmDismissButtonsRow(cancel / save)`：取消在左、保存在右。
      Row({ space: 12 }) {
        Text('取消').fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
          .layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 9, bottom: 9 })
          .backgroundColor(this.themeColorSurfacePrimary).borderRadius(18)
          .onClick(() => this.onCancelEdit())
        Text('保存').fontSize(LABEL_SMALL).fontColor('#FFFFFF')
          .layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 9, bottom: 9 })
          .backgroundColor(this.themeColorAccent).borderRadius(18)
          .onClick(() => this.onSavePreset())
      }.width('100%')
    }
    .width('100%').padding(12)
    .backgroundColor(this.themeColorSurfaceElevated)
    .borderRadius(CARD_CORNER)
    .alignItems(HorizontalAlign.Start)
  }

  /** 上游 `PresetItem`：onSheetContent 底卡片，左文右两枚图标按钮。 */
  @Builder
  private PresetItem(preset: AiRewritePresetUi) {
    Row({ space: 8 }) {
      Column() {
        Text(preset.name).fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Text(preset.instruction).fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').margin({ top: 2 })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      this.TonalIconButton('edit', Strings.get('edit'), () => this.onStartEdit(preset))
      this.TonalIconButton('delete', '删除', () => this.onRequestDelete(preset))
    }
    .width('100%').padding(12)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(CARD_CORNER)
  }

  build() {
    // 两个根节点（弹层 + 删除确认框）必须包在一个容器里：@Component 的 build 只能有一个根。
    Stack({ alignContent: Alignment.Bottom }) {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => this.onDismiss()
    }) {
      Column() {
        Text(this.sheetTitle()).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
          .width('100%').padding({ left: 18, right: 18, top: 4, bottom: 12 })
        // ① 说明 + 新增
        Row({ space: 8 }) {
          Text('改写要求决定 AI 怎么改写所选文字。')
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
            .layoutWeight(1)
          this.TonalTextButton(Strings.get('import_status_new'), () => this.onStartAdd())
        }.width('100%').padding({ left: 18, right: 18 })
        // ② 编辑卡片
        if (this.state.editing) {
          Column() {
            this.PresetEditor()
          }.width('100%').padding({ left: 18, right: 18, top: 12 })
        }
        // ③ 错误
        if (this.state.errorMessage.length > 0) {
          Text(this.state.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError)
            .width('100%').padding({ left: 18, right: 18, top: 8 })
        }
        // ④ 列表 / 空态
        Column() {
          if (this.state.presets.length === 0) {
            Text('暂无改写要求').fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
              .width('100%')
          } else {
            Scroll() {
              Column({ space: 8 }) {
                ForEach(this.state.presets, (preset: AiRewritePresetUi) => {
                  this.PresetItem(preset)
                }, (preset: AiRewritePresetUi) => `${preset.id}-${preset.name}-${preset.instruction}`)
              }.width('100%')
            }
            .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
            .align(Alignment.Top)
            .constraintSize({ maxHeight: PRESET_LIST_MAX_HEIGHT })
            .width('100%')
          }
        }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 18 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    // ⑤ 删除确认
    if (this.state.deletePreset !== undefined) {
      Stack({ alignContent: Alignment.Center }) {
        Column().width('100%').height('100%').backgroundColor('#52000000')
          .onClick(() => this.onDismissDelete())
        AppAlertDialog({
          title: '删除',
          text: this.deleteConfirmText(),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => this.onConfirmDelete(),
          onDismiss: () => this.onDismissDelete()
        })
      }.width('100%').height('100%')
    }
    }
    .width('100%').height('100%')
  }
}
