/**
 * 「章节梗概」弹层，对齐上游 `ui/book/read/sheet/ChapterSummarySheet.kt`（137 行）。
 *
 * 结构逐条照抄：
 * - 外壳：上游 `AppModalBottomSheet(show, onDismissRequest, title = chapterTitle.ifBlank{ai_chapter_summary},
 *   endAction = AiReasoningModeButton(level, enabled = !isLoading, onLevelChange))`；
 *   本地用 `ReaderSheetShell` 承载（外壳口径见该文件头注释），标题行与推理档按钮在面板内自绘。
 * - 四分支判据逐字照抄 `when`：
 *   ① `errorMessage != null` → 居中错误文字（error 色）+ 16dp + SmallTonalButton(retry)；
 *   ② `summary.isNotBlank() || reasoningText.isNotBlank()` → NormalCard(fillMaxWidth，
 *      heightIn(max = 520.dp)，verticalScroll，padding bottom 24，surfaceContainerHigh) 内
 *      AiGeneratedMessageContent(isStreaming = isLoading，showHeader = false，
 *      reasoningAutoExpandWhileStreaming = false，padding 16)；
 *   ③ `isLoading` → Box(fillMaxWidth，height 240.dp，Center){ 进度圈 + 16dp + 文案(onSurfaceVariant) }；
 *   ④ else 空。
 * - 上游 `toAiChatMessage()` 的 parts 顺序是 Reasoning → Text，本地结果卡同样先思考段后正文段。
 *
 * 平台差异：上游 `AiReasoningModeButton` 是灯泡图标 + 七档滑杆 bottom sheet，本地图标用
 * AppGlyph 的 `light_mode`（同 `knowledge/CharacterIdentifySheet.ets:488-518` 的既有等价物），
 * 七档滑杆与该文件的 `ReasoningSheet()` 同一形态；`AppCircularProgressIndicator` 用
 * ArkUI `LoadingProgress` 顶替；`NormalCard` 用纯色 Column 顶替（面板底色为纯色，视觉一致）。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { AppGlyph } from './AppGlyph';
import { MarkdownIntro } from './MarkdownIntro';
import { ChapterSummaryUiState } from '../domain/contract/ReadAiContract';
import {
  AI_REASONING_AUTO, AI_REASONING_HIGH, AI_REASONING_LOW, AI_REASONING_MAX, AI_REASONING_MEDIUM,
  AI_REASONING_OFF, AI_REASONING_XHIGH
} from '../model/AiGeneration';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, TITLE_LARGE_EMPHASIZED, TITLE_MEDIUM
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 上游 `heightIn(max = 520.dp)`（结果卡）。 */
const SUMMARY_CONTENT_MAX_HEIGHT: number = 520;
/** 上游 `height(240.dp)`（加载区）。 */
const SUMMARY_PROGRESS_HEIGHT: number = 240;
/** 上游 `MediumSeriesIconButtonSize` = 40×40（`SeriesIconButton.kt:52`）。 */
const ICON_BUTTON_SIZE: number = 40;
/** 上游 `MediumSeriesIconSize` = 24（`SeriesIconButton.kt:53`）。 */
const ICON_BUTTON_GLYPH: number = 24;
/** 上游 `TextCard` 默认圆角 8.dp。 */
const TEXT_CARD_RADIUS: number = 8;

/**
 * 上游 `AiReasoningLevel` 七档，文案键与 `knowledge/CharacterIdentifySheet.ets:83-118` 同一份；
 * 顺序即 ordinal，滑杆下标一一对应。该文件辅助函数无 export，这里逐字复制一份。
 */
const REASONING_LEVELS: string[] = [
  AI_REASONING_OFF, AI_REASONING_AUTO, AI_REASONING_LOW, AI_REASONING_MEDIUM,
  AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];
const REASONING_LABEL_KEYS: string[] = [
  'ai_thinking_off', 'ai_thinking_auto', 'ai_reasoning_level_low', 'ai_reasoning_level_medium',
  'ai_reasoning_level_high', 'ai_reasoning_level_xhigh', 'ai_reasoning_level_max'
];
const REASONING_LABEL_FALLBACKS: string[] = ['关闭', '自动', '轻度', '中', '高', '极高', '最高'];

/** 上游 `AiReasoningLevel.label()` 的本地等价物。 */
function reasoningLabelOf(level: string): string {
  for (let index = 0; index < REASONING_LEVELS.length; index++) {
    if (REASONING_LEVELS[index] === level) {
      return Strings.get(REASONING_LABEL_KEYS[index], REASONING_LABEL_FALLBACKS[index]);
    }
  }
  return Strings.get('ai_thinking_auto', '自动');
}

/** 滑杆下标：找不到时回「自动」（上游 `entries.indexOf` 的语义）。 */
function reasoningIndexOf(level: string): number {
  for (let index = 0; index < REASONING_LEVELS.length; index++) {
    if (REASONING_LEVELS[index] === level) {
      return index;
    }
  }
  return 1;
}

/** 滑杆值 → 档位，夹到合法区间（上游 `entries[value.toInt().coerceIn(0, lastIndex)]`）。 */
function reasoningLevelAt(index: number): string {
  const clamped: number = Math.max(0, Math.min(REASONING_LEVELS.length - 1, Math.round(index)));
  return REASONING_LEVELS[clamped];
}

@Component
export struct ChapterSummarySheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1A1B21';
  @StorageProp('themeColorSurfaceContainerHigh') themeColorSurfaceContainerHigh: string = '#E6E7EC';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#D4E3FF';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#214876';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C3C6CF';
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#F5F6F8';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  @Prop state: ChapterSummaryUiState = {
    bookUrl: '', chapterIndex: -1, chapterTitle: '', reasoningLevel: 'auto',
    isLoading: false, summary: '', reasoningText: '', thinkingDuration: 0, errorMessage: ''
  };

  /** 对应上游 `AiReasoningModeButton` 内部的 `showSheet`。 */
  @State showReasoningSheet: boolean = false;

  onDismiss: () => void = () => {};
  onRetry: () => void = () => {};
  onReasoningLevelChange: (level: string) => void = (_level: string) => {};

  /** 上游 `title = state.chapterTitle.ifBlank { ai_chapter_summary }`。 */
  private displayTitle(): string {
    return this.state.chapterTitle.length > 0 ? this.state.chapterTitle : Strings.get('ai_chapter_summary', '章节梗概');
  }

  /** 上游 `when` 的三个判据，逐字对齐。 */
  private showError(): boolean {
    return this.state.errorMessage.length > 0;
  }

  private hasContent(): boolean {
    return this.state.summary.length > 0 || this.state.reasoningText.length > 0;
  }

  private showProgress(): boolean {
    return this.state.isLoading;
  }

  /**
   * 上游 `AiReasoningModeButton`：灯泡图标，selected = level != OFF，enabled = !isLoading。
   * 颜色按 `SeriesButton` 优先级：禁用 → outlineVariant 底 + 38%；选中 → primaryContainer 底；
   * 否则 → surfaceContainerLow 底。
   */
  @Builder
  private ReasoningModeButton() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: 'light_mode',
        glyphSize: ICON_BUTTON_GLYPH,
        tint: this.state.reasoningLevel !== AI_REASONING_OFF
          ? this.themeColorOnPrimaryContainer : this.themeColorOnSurfaceVariant
      })
        .opacity(this.state.isLoading ? 0.38 : 1)
    }
    .width(ICON_BUTTON_SIZE)
    .height(ICON_BUTTON_SIZE)
    .borderRadius(ICON_BUTTON_SIZE / 2)
    .backgroundColor(this.state.isLoading
      ? this.themeColorOutlineVariant
      : (this.state.reasoningLevel !== AI_REASONING_OFF
        ? this.themeColorPrimaryContainer : this.themeColorSurfaceContainerLow))
    .onClick(() => {
      if (!this.state.isLoading) {
        this.showReasoningSheet = true;
      }
    })
    .accessibilityText(Strings.get('ai_thinking_mode', '思考模式'))
    .accessibilityLevel('yes')
  }

  /** 上游 `AiReasoningModeButton` 内嵌的七档滑杆 bottom sheet。 */
  @Builder
  private ReasoningSheet() {
    Column() {
      Row() {
        Text(Strings.get('ai_thinking_mode', '思考模式'))
          .fontSize(TITLE_MEDIUM)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ bottom: 16 })

      Column() {
        Row().height(32)
        Text(reasoningLabelOf(this.state.reasoningLevel))
          .fontSize(TITLE_LARGE_EMPHASIZED)
          .fontColor(this.themeColorOnSheetContent)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .borderRadius(TEXT_CARD_RADIUS)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        Row().height(32)
        Slider({
          value: reasoningIndexOf(this.state.reasoningLevel),
          min: 0,
          max: REASONING_LEVELS.length - 1,
          step: 1,
          style: SliderStyle.OutSet
        })
          .width('100%')
          .onChange((value: number, _mode: SliderChangeMode) => {
            this.onReasoningLevelChange(reasoningLevelAt(value));
          })
          .accessibilityText(Strings.get('ai_thinking_mode', '思考模式'))
          .accessibilityDescription(reasoningLabelOf(this.state.reasoningLevel))
        Row().height(32)
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  /** 上游 `AiGeneratedMessageContent(showHeader = false)`：先思考段后正文段。 */
  @Builder
  private ResultCard() {
    Column() {
      if (this.state.reasoningText.length > 0) {
        Text(Strings.get('ai_reasoning_trace', '思考'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).width('100%')
        Blank().height(4)
        Text(this.state.reasoningText).fontSize(BODY_SMALL).lineHeight(16)
          .fontColor(this.themeColorTextTertiary).width('100%').maxLines(8)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Blank().height(10)
      }
      if (this.state.summary.length > 0) {
        MarkdownIntro({
          source: this.state.summary,
          textColor: this.themeColorTextPrimary,
          bodySize: BODY_MEDIUM,
          bodyLineHeight: 20,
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
    .backgroundColor(this.themeColorSurfaceContainerHigh).borderRadius(12)
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => { this.onDismiss(); }
    }) {
      Column() {
        // 标题行：上游 AppModalBottomSheet 的 title + endAction（推理档按钮）。
        Row() {
          Text(this.displayTitle()).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          this.ReasoningModeButton()
        }
        .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 12 })
        .alignItems(VerticalAlign.Center)

        if (this.showError()) {
          Column() {
            Text(this.state.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError)
              .textAlign(TextAlign.Center).width('100%')
            Blank().height(16)
            Text(Strings.get('retry', '重试')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .backgroundColor(this.themeColorSurfacePrimary).borderRadius(18)
              .onClick(() => this.onRetry())
          }
          .width('100%').padding({ left: 16, right: 16, bottom: 24 }).alignItems(HorizontalAlign.Center)
        } else if (this.hasContent()) {
          Scroll() {
            this.ResultCard()
          }
          .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
          .align(Alignment.Top)
          .constraintSize({ maxHeight: SUMMARY_CONTENT_MAX_HEIGHT })
          .width('100%').padding({ left: 16, right: 16, bottom: 24 })
        } else if (this.showProgress()) {
          Column() {
            LoadingProgress().width(36).height(36).color(this.themeColorAccent)
            Blank().height(16)
            Text(Strings.get('ai_chapter_summary_loading', '正在提炼当前章节梗概…'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
          }
          .width('100%').height(SUMMARY_PROGRESS_HEIGHT).justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .bindSheet(this.showReasoningSheet, this.ReasoningSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.showReasoningSheet = false; }
      })
    }
  }
}
