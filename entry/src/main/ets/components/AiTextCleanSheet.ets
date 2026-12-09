/**
 * 「AI 净化」弹层，对齐上游 `ui/book/read/sheet/AiTextCleanSheet.kt`（220 行）。
 *
 * 结构逐条照抄：
 * - 外壳：上游 `AppModalBottomSheet(show, onDismissRequest = { if (!isApplying) onDismissRequest() },
 *   title = ai_text_clean「AI 净化」, endAction = AiReasoningModeButton(...))`；本地用 `ReaderSheetShell`
 *   承载（外壳口径见该文件头注释），标题行与推理档按钮在面板内自绘。
 * - 内容：`Column(padding bottom 24)` → 可滚动 `Column(weight 1, heightIn(max = 520.dp))`：
 *   「更改前」文本预览 + 16dp + 「更改后」小标题 + 8dp + 四分支（错误 / 加载中 / 删除所选 / 结果卡）
 *   + 16dp + 作用域提示 + 20dp；底部「取消 / 确定」两钮。
 * - 四分支判据逐字照抄：`errorMessage != null` → 错误 + 重试；`isLoading && streamingText 与
 *   reasoningText 都空` → 160dp 居中进度圈；`!isLoading && replacementText 为空` → 「删除所选文字」
 *   （errorContainer 底 + onErrorContainer 字）；否则结果卡（surfaceContainerHigh）。
 * - 结果卡里的 `AiGeneratedMessageContent` 由父层复用 `AiChatPage` 的同一套渲染，这里只渲染
 *   思考卡与正文两段，`showHeader = false`、`reasoningAutoExpandWhileStreaming = false`。
 *
 * 平台差异：上游 `ConfirmDismissButtonsRow` 是 miuix 组件，本地用两个 `Text` 按钮按同一排布实现；
 * 上游 `AppCircularProgressIndicator` 用 ArkUI `LoadingProgress` 顶替。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { PlayerCardTabRow } from './PlayerCardTabRow';
import { MarkdownIntro } from './MarkdownIntro';
import { AiTextCleanUiState, AiTextRewriteUiState, AiRewritePresetUi, AiRewriteHistoryUi } from '../model/AiReadTextModels';
import {
  BODY_LARGE, BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED,
  LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 结果区滚动上限，对齐上游 `heightIn(max = 520.dp)`。 */
const CLEAN_CONTENT_MAX_HEIGHT: number = 520;
/** 加载圈区高度，对齐上游 `height(160.dp)`。 */
const CLEAN_PROGRESS_HEIGHT: number = 160;

@Component
export struct AiTextCleanSheet {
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

  @Prop state: AiTextCleanUiState = {
    bookUrl: '', chapterIndex: 0, chapterTitle: '', reasoningLevel: 'auto',
    isLoading: false, isApplying: false, originalText: '', replacementText: '',
    streamingText: '', reasoningText: '', thinkingDuration: 0, errorMessage: ''
  };

  onDismiss: () => void = () => {};
  onRetry: () => void = () => {};
  onConfirm: () => void = () => {};
  onReasoningLevelChange: (level: string) => void = (_level: string) => {};

  /** 上游 `toAiChatMessage()`：正文取 replacementText，空则退 streamingText。 */
  private displayText(): string {
    return this.state.replacementText.length > 0 ? this.state.replacementText : this.state.streamingText;
  }

  private confirmEnabled(): boolean {
    return !this.state.isLoading && !this.state.isApplying && this.state.errorMessage.length === 0;
  }

  /** 结果区的四分支判据，逐条对齐上游 `when`。 */
  private showError(): boolean {
    return this.state.errorMessage.length > 0;
  }

  private showProgress(): boolean {
    return this.state.isLoading && this.state.streamingText.length === 0 && this.state.reasoningText.length === 0;
  }

  private showDelete(): boolean {
    return !this.state.isLoading && this.state.replacementText.length === 0;
  }

  @Builder
  private TextPreview(title: string, text: string, showTitle: boolean, deleted: boolean) {
    Column() {
      if (showTitle) {
        Text(title).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).width('100%')
        Blank().height(8)
      }
      Column() {
        Text(text).fontSize(BODY_MEDIUM).lineHeight(22.86)
          .fontColor(deleted ? '#FFFFFF' : this.themeColorTextPrimary)
          .width('100%').padding(16)
      }
      .width('100%')
      .backgroundColor(deleted ? this.themeColorError : this.themeColorSurfaceElevated)
      .borderRadius(12)
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }

  /** 结果卡：思考段（可折叠）+ 正文段，对应上游 `AiGeneratedMessageContent(showHeader = false)`。 */
  @Builder
  private ResultCard() {
    Column() {
      if (this.state.reasoningText.length > 0) {
        Text(Strings.get('ai_reasoning_trace')).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%')
        Blank().height(4)
        Text(this.state.reasoningText).fontSize(BODY_SMALL).lineHeight(16)
          .fontColor(this.themeColorTextTertiary).width('100%').maxLines(8)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Blank().height(10)
      }
      if (this.displayText().length > 0) {
        MarkdownIntro({
          source: this.displayText(),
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

  @Builder
  private ConfirmDismissRow() {
    Row({ space: 8 }) {
      Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
        .padding({ left: 18, right: 18, top: 10, bottom: 10 })
        .backgroundColor(this.themeColorSurfacePrimary).borderRadius(20)
        .enabled(!this.state.isApplying)
        .opacity(this.state.isApplying ? 0.4 : 1)
        .onClick(() => { if (!this.state.isApplying) { this.onDismiss(); } })
      Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor('#FFFFFF')
        .padding({ left: 18, right: 18, top: 10, bottom: 10 })
        .backgroundColor(this.themeColorAccent).borderRadius(20)
        .enabled(this.confirmEnabled())
        .opacity(this.confirmEnabled() ? 1 : 0.4)
        .onClick(() => { if (this.confirmEnabled()) { this.onConfirm(); } })
    }
    .width('100%').justifyContent(FlexAlign.End)
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => { if (!this.state.isApplying) { this.onDismiss(); } }
    }) {
      Column() {
        // 标题行：上游 AppModalBottomSheet 的 title + endAction（推理档按钮）。
        Row() {
          Text('AI 净化').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          Text(this.state.reasoningLevel === 'off' ? '思考：关闭' : '思考：开')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(this.themeColorSurfacePrimary).borderRadius(14)
            .enabled(!this.state.isLoading && !this.state.isApplying)
            .opacity(!this.state.isLoading && !this.state.isApplying ? 1 : 0.4)
            .onClick(() => {
              this.onReasoningLevelChange(this.state.reasoningLevel === 'off' ? 'auto' : 'off');
            })
        }
        .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 12 })

        Scroll() {
          Column() {
            this.TextPreview(Strings.get('ai_text_clean_before'), this.state.originalText, true, false)
            Blank().height(16)
            Text(Strings.get('ai_text_clean_after')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).width('100%')
            Blank().height(8)

            if (this.showError()) {
              Column() {
                Text(this.state.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError)
                  .textAlign(TextAlign.Center).width('100%')
                Blank().height(12)
                Text(Strings.get('retry')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                  .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                  .backgroundColor(this.themeColorSurfacePrimary).borderRadius(18)
                  .onClick(() => this.onRetry())
              }
              .width('100%').alignItems(HorizontalAlign.Center)
            } else if (this.showProgress()) {
              Column() {
                LoadingProgress().width(36).height(36).color(this.themeColorAccent)
              }
              .width('100%').height(CLEAN_PROGRESS_HEIGHT).justifyContent(FlexAlign.Center)
            } else if (this.showDelete()) {
              this.TextPreview(Strings.get('ai_text_clean_delete'), '', false, true)
            } else {
              this.ResultCard()
            }

            Blank().height(16)
            Text(Strings.get('ai_text_clean_scope_warning'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
            Blank().height(20)
          }
          .width('100%').padding({ left: 16, right: 16 }).alignItems(HorizontalAlign.Start)
        }
        .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
        .align(Alignment.Top)
        .constraintSize({ maxHeight: CLEAN_CONTENT_MAX_HEIGHT })

        Blank().height(12)
        Column() {
          this.ConfirmDismissRow()
        }
        .width('100%').padding({ left: 16, right: 16, bottom: 24 })
      }
      .width('100%')
    }
  }
}
