/**
 * 「AI 改写」弹层，对齐上游 `ui/book/read/sheet/AiTextRewriteSheet.kt`（461 行）。
 *
 * 结构逐条照抄：
 * - 外壳：上游 `AppModalBottomSheet(show, onDismissRequest = { if (!isApplying) onDismissRequest() },
 *   title = ai_text_rewrite「AI 改写」, startAction = 生成钮（图标按 hasRewriteForCurrentText 在
 *   AutoAwesome / Autorenew 之间切）, endAction = 保存钮)`；本地用 `ReaderSheetShell` 承载，
 *   标题行 + 两枚动作钮在面板内自绘。
 * - 三个页签「更改前 / 更改后 / 历史」用 `PlayerCardTabRow`（同一上游 `CardTabRow` 的第二份落地）。
 * - 页签 0：可折叠原文预览 + 16dp + 「改写要求」行（标题 + 思考档钮 + 「管理」钮）+ 预设单选列表
 *   + 12dp + 「临时要求（仅本次）」多行输入。
 * - 页签 1：四分支 —— 错误 + 重试 / 结果卡（`referenceCount > 0` 时先显示「已参考 N 段…」）/
 *   加载圈 / 空态提示。
 * - 页签 2：历史列表（每项时间 + 「使用」钮 + 五行正文预览）。
 * - 底部：作用域提示 + 20dp。
 *
 * 平台差异：上游 `AppTextField` 用 ArkUI `TextArea`；`SmallOutlinedButton` / `SmallTonalButton` /
 * `AppRadioButton` 用本地 `Text` + 圆形指示点组合；`EmptyMessage` 用居中 `Text`。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { PlayerCardTabRow } from './PlayerCardTabRow';
import { MarkdownIntro } from './MarkdownIntro';
import { AiTextRewriteUiState, AiRewritePresetUi, AiRewriteHistoryUi } from '../model/AiReadTextModels';
import {
  BODY_LARGE, BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED,
  LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 内容区滚动上限，对齐上游 `heightIn(max = 560.dp)`。 */
const REWRITE_CONTENT_MAX_HEIGHT: number = 560;
/** 加载圈与空态区高度，对齐上游 `height(160.dp)`。 */
const REWRITE_BLOCK_HEIGHT: number = 160;
/** 原文折叠态行数，对齐上游 `maxLines = 5`。 */
const REWRITE_PREVIEW_COLLAPSED_LINES: number = 5;
/** 历史项正文预览行数，对齐上游 `maxLines = 5`。 */
const REWRITE_HISTORY_PREVIEW_LINES: number = 5;

@Component
export struct AiTextRewriteSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1B1C22';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  @Prop state: AiTextRewriteUiState = {
    bookUrl: '', chapterIndex: 0, chapterTitle: '', reasoningLevel: 'off',
    isLoading: false, isApplying: false, originalText: '', rewrittenText: '', reasoningText: '',
    thinkingDuration: 0, selectedPresetId: '', presets: [], temporaryInstruction: '',
    history: [], referenceCount: 0, errorMessage: ''
  };

  onDismiss: () => void = () => {};
  onGenerate: () => void = () => {};
  onConfirm: () => void = () => {};
  onRetry: () => void = () => {};
  onReasoningLevelChange: (level: string) => void = (_level: string) => {};
  onSelectPreset: (presetId: string) => void = (_presetId: string) => {};
  onTemporaryInstructionChange: (instruction: string) => void = (_instruction: string) => {};
  onSelectHistory: (artifactId: string) => void = (_artifactId: string) => {};
  onOpenPresetConfig: () => void = () => {};

  @State private cardTabIndex: number = 0;
  @State private previewExpanded: boolean = false;

  private readonly tabTitles: string[] = [Strings.get('ai_text_clean_before'), Strings.get('ai_text_clean_after'), Strings.get('ai_rewrite_history')];

  /** 上游 `hasRewriteForCurrentText`：决定生成钮图标用 AutoAwesome 还是 Autorenew。 */
  private hasRewriteForCurrentText(): boolean {
    return this.state.rewrittenText.length > 0 || this.state.history.length > 0;
  }

  private generateEnabled(): boolean {
    return this.state.presets.length > 0 && !this.state.isLoading && !this.state.isApplying;
  }

  private confirmEnabled(): boolean {
    return !this.state.isLoading && !this.state.isApplying &&
      this.state.errorMessage.length === 0 && this.state.rewrittenText.length > 0;
  }

  @Builder
  private ActionButton(text: string, enabled: boolean, primary: boolean, action: () => void) {
    Text(text).fontSize(LABEL_LARGE)
      .fontColor(primary ? '#FFFFFF' : this.themeColorTextSecondary)
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .backgroundColor(primary ? this.themeColorAccent : this.themeColorSurfacePrimary)
      .borderRadius(18)
      .enabled(enabled).opacity(enabled ? 1 : 0.4)
      .onClick(() => { if (enabled) { action(); } })
  }

  /** 页签 0：原文预览 + 改写要求 + 预设列表 + 临时要求。 */
  @Builder
  private BeforeTab() {
    Column() {
      Column() {
        Text(this.state.originalText).fontSize(BODY_MEDIUM).lineHeight(22.86)
          .fontColor(this.themeColorTextPrimary).width('100%')
          .maxLines(this.previewExpanded ? 1000 : REWRITE_PREVIEW_COLLAPSED_LINES)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Blank().height(8)
        Text(this.previewExpanded ? '收起' : Strings.get('expand'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
          .onClick(() => { this.previewExpanded = !this.previewExpanded; })
      }
      .width('100%').padding(16).alignItems(HorizontalAlign.Start)
      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)

      Blank().height(16)

      Row({ space: 8 }) {
        Text('改写要求').fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Text(this.state.reasoningLevel === 'off' ? '思考：关闭' : '思考：开')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor(this.themeColorSurfacePrimary).borderRadius(14)
          .enabled(!this.state.isLoading && !this.state.isApplying)
          .opacity(!this.state.isLoading && !this.state.isApplying ? 1 : 0.4)
          .onClick(() => {
            this.onReasoningLevelChange(this.state.reasoningLevel === 'off' ? 'auto' : 'off');
          })
        Text('管理').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(this.themeColorSurfacePrimary).borderRadius(14)
          .onClick(() => this.onOpenPresetConfig())
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Blank().height(8)

      if (this.state.presets.length === 0) {
        Text(Strings.get('ai_rewrite_no_preset')).fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
      } else {
        Column({ space: 8 }) {
          ForEach(this.state.presets, (preset: AiRewritePresetUi) => {
            Row({ space: 8 }) {
              // 上游 AppRadioButton：选中实心圆 + 内白点。
              Stack() {
                Column().width(18).height(18).borderRadius(9)
                  .borderWidth(2).borderColor(preset.id === this.state.selectedPresetId
                    ? this.themeColorAccent : this.themeColorTextTertiary)
                if (preset.id === this.state.selectedPresetId) {
                  Column().width(8).height(8).borderRadius(4).backgroundColor(this.themeColorAccent)
                }
              }
              .width(18).height(18)

              Column() {
                Text(preset.name).fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                Blank().height(2)
                Text(preset.instruction).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Start)
            }
            .width('100%').padding(12).alignItems(VerticalAlign.Top)
            .backgroundColor(preset.id === this.state.selectedPresetId
              ? this.themeColorSecondaryContainer : this.themeColorSurfaceElevated)
            .borderRadius(12)
            .enabled(!this.state.isLoading && !this.state.isApplying)
            .opacity(!this.state.isLoading && !this.state.isApplying ? 1 : 0.4)
            .onClick(() => { this.onSelectPreset(preset.id); })
          }, (preset: AiRewritePresetUi) => `${preset.id}_${preset.id === this.state.selectedPresetId}`)
        }
        .width('100%')
      }

      Blank().height(12)

      TextArea({
        placeholder: Strings.get('ai_rewrite_temporary_instruction_hint'),
        text: this.state.temporaryInstruction
      })
        .placeholderFont({ size: BODY_SMALL })
        .placeholderColor(this.themeColorTextTertiary)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
        .constraintSize({ minHeight: 72, maxHeight: 160 })
        .enabled(!this.state.isLoading && !this.state.isApplying)
        .onChange((value: string) => { this.onTemporaryInstructionChange(value); })
      Text('临时要求（仅本次）').fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
        .width('100%').margin({ top: 4 })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  /** 页签 1：四分支结果区。 */
  @Builder
  private AfterTab() {
    Column() {
      if (this.state.errorMessage.length > 0) {
        Column() {
          Text(this.state.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError)
            .textAlign(TextAlign.Center).width('100%')
          Blank().height(12)
          Text(Strings.get('retry')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .backgroundColor(this.themeColorSurfacePrimary).borderRadius(18)
            .enabled(this.state.presets.length > 0)
            .opacity(this.state.presets.length > 0 ? 1 : 0.4)
            .onClick(() => { if (this.state.presets.length > 0) { this.onRetry(); } })
        }
        .width('100%').alignItems(HorizontalAlign.Center)
      } else if (this.state.rewrittenText.length > 0 || this.state.reasoningText.length > 0) {
        Column() {
          if (this.state.referenceCount > 0) {
            Text(`已参考 ${this.state.referenceCount} 段已缓存或本地章节摘录。`)
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
            Blank().height(8)
          }
          Column() {
            if (this.state.reasoningText.length > 0) {
              Text(Strings.get('ai_reasoning_trace')).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%')
              Blank().height(4)
              Text(this.state.reasoningText).fontSize(BODY_SMALL).lineHeight(16)
                .fontColor(this.themeColorTextTertiary).width('100%').maxLines(8)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Blank().height(10)
            }
            if (this.state.rewrittenText.length > 0) {
              MarkdownIntro({
                source: this.state.rewrittenText,
                textColor: this.themeColorTextPrimary,
                bodySize: BODY_MEDIUM,
                bodyLineHeight: 22.86,
                onLinkClick: () => {},
                onImageClick: () => {}
              })
            }
            if (this.state.isLoading) {
              Blank().height(6)
              Text('…').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
            }
          }
          .width('100%').padding(16).alignItems(HorizontalAlign.Start)
          .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
        }
        .width('100%').alignItems(HorizontalAlign.Start)
      } else if (this.state.isLoading) {
        Column() {
          LoadingProgress().width(36).height(36).color(this.themeColorAccent)
        }
        .width('100%').height(REWRITE_BLOCK_HEIGHT).justifyContent(FlexAlign.Center)
      } else {
        Column() {
          Text(Strings.get('ai_rewrite_generate_hint')).fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextTertiary).textAlign(TextAlign.Center)
        }
        .width('100%').height(REWRITE_BLOCK_HEIGHT).justifyContent(FlexAlign.Center)
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  /** 页签 2：历史列表。 */
  @Builder
  private HistoryTab() {
    Column() {
      if (this.state.history.length === 0) {
        Column() {
          Text(Strings.get('ai_rewrite_history_empty')).fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextTertiary).textAlign(TextAlign.Center)
        }
        .width('100%').height(REWRITE_BLOCK_HEIGHT).justifyContent(FlexAlign.Center)
      } else {
        Column({ space: 8 }) {
          ForEach(this.state.history, (item: AiRewriteHistoryUi) => {
            Column({ space: 8 }) {
              Row({ space: 8 }) {
                Text(item.timeText).fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
                  .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(Strings.get('ai_rewrite_use_history')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
                  .enabled(!this.state.isLoading && !this.state.isApplying)
                  .opacity(!this.state.isLoading && !this.state.isApplying ? 1 : 0.4)
                  .onClick(() => {
                    if (!this.state.isLoading && !this.state.isApplying) {
                      this.onSelectHistory(item.artifactId);
                      this.cardTabIndex = 1;
                    }
                  })
              }
              .width('100%').alignItems(VerticalAlign.Center)

              Text(item.text).fontSize(BODY_MEDIUM).lineHeight(22.86)
                .fontColor(this.themeColorTextPrimary).width('100%')
                .maxLines(REWRITE_HISTORY_PREVIEW_LINES)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%').padding(12).alignItems(HorizontalAlign.Start)
            .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
          }, (item: AiRewriteHistoryUi) => item.artifactId)
        }
        .width('100%')
      }
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => { if (!this.state.isApplying) { this.onDismiss(); } }
    }) {
      Column() {
        // 标题行：上游 AppModalBottomSheet 的 title + startAction（生成）+ endAction（保存）。
        Row({ space: 8 }) {
          Text('AI 改写').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          this.ActionButton(this.hasRewriteForCurrentText() ? '重新生成' : Strings.get('ai_generate'),
            this.generateEnabled(), false, () => this.onGenerate())
          this.ActionButton('保存', this.confirmEnabled(), true, () => this.onConfirm())
        }
        .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 12 }).alignItems(VerticalAlign.Center)

        Column() {
          PlayerCardTabRow({
            titles: this.tabTitles,
            selectedIndex: this.cardTabIndex,
            onSelect: (index: number) => { this.cardTabIndex = index; }
          })
          Blank().height(8)

          Scroll() {
            Column() {
              if (this.cardTabIndex === 0) {
                this.BeforeTab()
              } else if (this.cardTabIndex === 1) {
                this.AfterTab()
              } else {
                this.HistoryTab()
              }
              Blank().height(16)
              Text(Strings.get('ai_text_clean_scope_warning'))
                .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
              Blank().height(20)
            }
            .width('100%').alignItems(HorizontalAlign.Start)
          }
          .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
          .align(Alignment.Top)
          .constraintSize({ maxHeight: REWRITE_CONTENT_MAX_HEIGHT })
        }
        .width('100%').padding({ left: 16, right: 16, bottom: 24 }).alignItems(HorizontalAlign.Start)
      }
      .width('100%')
    }
  }
}
