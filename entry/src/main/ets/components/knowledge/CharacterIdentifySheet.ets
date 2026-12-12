/**
 * 人物 AI 识别弹层，逐项对齐上游
 * `ui/book/knowledge/BookCharacterListScreen.kt:173-299` 的三个 composable
 * （`CharacterIdentifySheet` / `CharacterIdentifyCandidateRow`）与它们依赖的
 * 四个 AI 组件（`AiTaskResultSheet` / `AiReasoningModeButton` / `ReasoningCard` /
 * `CheckboxItem`，本地都没有独立文件，故一并落在本文件里）。
 *
 * ## 为什么组件名不叫 `CharacterIdentifySheet`
 * 上游同名的是**两层东西**：`ui/book/knowledge/BookCharacterListContract.kt` 里的
 * `data class CharacterIdentifySheet`（状态）与 `BookCharacterListScreen.kt` 里的
 * `@Composable fun CharacterIdentifySheet`（界面）。本地契约
 * `domain/contract/BookCharacterListContract.ets:26` 已经占用了 `CharacterIdentifySheet`
 * 这个名字表示状态，所以界面组件取名 `CharacterIdentifyPanel`，文件名仍对齐上游。
 *
 * ## 结构（上游 `AiTaskResultSheet` = `AppModalBottomSheet` + 限高滚动区）
 * - 外壳：`ReaderSheetShell`（本地弹层统一外壳，自带 scrim / 28 上圆角 / 抓手 / 返回键）；
 * - 标题行：左 `startAction`（重试）、中标题（居中）、右 `endAction`（思考档 + 保存）。
 *   上游用 `Box(center)` 让标题真正居中、左右动作各自贴边，本地用三层满宽 `Row`
 *   叠在 `Stack` 里达到同样效果（左右动作宽度不等也不影响标题居中）；
 * - 内容区：`Scroll` + `constraintSize({ maxHeight: 560 })`，对应上游
 *   `Column(fillMaxWidth.heightIn(max = 560.dp).verticalScroll)`；
 * - 四分支：加载中（进度圈 + 工具名卡 + 推理卡）/ 有错误 / 无候选（提示）/ 有候选（勾选列表）。
 *
 * ## 与上游的三处本地化处理（都不是简化，逐条给理由）
 * 1. **推理卡的下缘渐变**：上游 `ReasoningCard` 用
 *    `drawWithCache + Brush.verticalGradient + BlendMode.DstIn` 在绘制层把内容上下
 *    64px 渐隐。ArkUI 没有等价的离屏合成入口（`.mask` 只接 `ProgressMask`），
 *    本地改为在纯色面板上叠「面板色 → 透明」的渐变覆盖条 —— 面板底色是纯色，
 *    视觉结果与 DstIn 一致。
 * 2. **`AnimatedTextLine`**：上游对每行文案做纵向滑动切换。本地全仓没有这个组件
 *    （`KnowledgeEmptyHint` 等同类提示也都是静态 `Text`），这里同样用静态 `Text`，
 *    不引入单页专属动画。
 * 3. **`Icons.Default.Lightbulb` / `KeyboardArrowDown`**：本地 `AppGlyphName`
 *    没有这两个名字，取语义最接近的 `light_mode`（太阳图标，`AppGlyph.ets:191`，
 *    同一份图标也用于「浅色档」）与 `profileExpandMore`（向下展开箭头）。
 */
import { ReaderSheetShell } from '../ReaderSheetShell';
import { AppGlyph } from '../AppGlyph';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE_EMPHASIZED,
  TITLE_MEDIUM_EMPHASIZED
} from '../typography/TypographyTokens';
import { SPACE_12, SPACE_4, SPACE_8 } from '../UiTokens';
import {
  CharacterIdentifyCandidateUi, CharacterIdentifySheet, CharacterListIntent, CharacterListIntentKind
} from '../../domain/contract/BookCharacterListContract';
import {
  AI_REASONING_AUTO, AI_REASONING_HIGH, AI_REASONING_LOW, AI_REASONING_MAX, AI_REASONING_MEDIUM,
  AI_REASONING_OFF, AI_REASONING_XHIGH
} from '../../model/AiGeneration';
import { Strings } from '../../lib/Strings';

/** 上游 `MediumSeriesIconButtonSize`（`SeriesIconButton.kt:52`）= 40×40。 */
const ICON_BUTTON_SIZE: number = 40;
/** 上游 `MediumSeriesIconSize`（`SeriesIconButton.kt:53`，即 `IconButtonDefaults.mediumIconSize`）= 24。 */
const ICON_BUTTON_GLYPH: number = 24;
/** 上游 `AiTaskResultSheet` 的内容区限高 `heightIn(max = 560.dp)`。 */
const SHEET_CONTENT_MAX_HEIGHT: number = 560;
/** 上游 `ReasoningCard` 的 `fadeHeight = 64f` 折算出的覆盖条高度（见文件头第 1 条）。 */
const REASONING_FADE_HEIGHT: number = 64;
/** 上游 `ReasoningCard` 的 Preview 态限高 `heightIn(max = 100.dp)`。 */
const REASONING_PREVIEW_MAX_HEIGHT: number = 100;
/** 上游 `TextCard` 的默认圆角 `cornerRadius = 8.dp`。 */
const TEXT_CARD_RADIUS: number = 8;

/**
 * 上游 `enum class ReasoningCardState(val expanded: Boolean)`
 * （`ui/ai/chat/AiReasoningCard.kt:55-62`）。
 */
enum ReasoningCardState {
  /** 只留标题行。 */
  Collapsed = 0,
  /** 流式中：限高 100 + 渐隐 + 自动滚到底。 */
  Preview = 1,
  /** 全文可选。 */
  Expanded = 2
}

/**
 * 上游 `AiReasoningModeButton.kt` 的七档：文案键与 `AiChatPage.ets:107-138` 同一份。
 * 顺序即 `AiReasoningLevel` 的 ordinal，滑杆下标与它一一对应。
 */
const REASONING_LEVELS: string[] = [
  AI_REASONING_OFF, AI_REASONING_AUTO, AI_REASONING_LOW, AI_REASONING_MEDIUM,
  AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];
const REASONING_LABEL_KEYS: string[] = [
  'ai_thinking_off', 'ai_thinking_auto', 'ai_reasoning_level_low', 'ai_reasoning_level_medium',
  'ai_reasoning_level_high', 'ai_reasoning_level_xhigh', 'ai_reasoning_level_max'
];
/** 兜底文案（资源缺失时用），与 `AiChatPage.ets:108` 同一份。 */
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

/** 滑杆下标：找不到时回「自动」（上游 `entries.indexOf` 的语义，`AUTO` 是默认档）。 */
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

/**
 * 上游 `CheckboxItem.kt`（77 行）的本地等价物：
 * `GlassCard(cornerRadius = 12, containerColor = if (checked && enabled) secondaryContainer else color)`
 * 内 `Row(toggleable, padding vertical 12 horizontal 12)` + 复选框 + 单行标题。
 *
 * 上游 `AppCheckbox(onCheckedChange = null)` 自身不处理事件，选中态完全由外部驱动。
 * ArkUI 的 `Checkbox` 默认会自己吃掉点击并翻转内部视觉（本地 `AppBackupSettingsPage.ets:997-1000`
 * 记了这条上机实测结论），所以这里同样关掉它的命中测试，点击统一交给整行。
 *
 * 上游这里没传 `description`，`enabled` 恒为默认 true，故不保留这两个分支。
 */
@Component
struct CharacterCandidateCheckItem {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  /** `color` 的默认值 `LegadoTheme.colorScheme.onSheetContent`（= `colors.surface`）。 */
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#F5F6F8';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE7C8';

  @Prop title: string = '';
  @Prop checked: boolean = false;
  onCheckedChange: (checked: boolean) => void = (_checked: boolean) => {};

  build() {
    Row() {
      Checkbox({ name: this.title })
        .shape(CheckBoxShape.ROUNDED_SQUARE)
        .select(this.checked)
        .selectedColor(this.themeColorAccent)
        .hitTestBehavior(HitTestMode.None)
      Text(this.title)
        .fontSize(BODY_MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ left: SPACE_12 })
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_12, bottom: SPACE_12 })
    .borderRadius(12)
    .backgroundColor(this.checked ? this.themeColorSecondaryContainer : this.themeColorOnSheetContent)
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.onCheckedChange(!this.checked))
  }
}

/**
 * 上游 `CharacterIdentifyCandidateRow`（`BookCharacterListScreen.kt:254-299`）：
 * 一行勾选卡 + 可点开的摘要（点开后展开全文）。
 *
 * 上游 `rememberSaveable(candidate.id)` 让展开态跟着候选 id 走；本地 `ForEach` 以
 * `item.id` 作键，换键即重建组件，`@State` 的生命周期与之等价。
 */
@Component
struct CharacterCandidateRow {
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';

  @Prop candidate: CharacterIdentifyCandidateUi = { id: '', name: '', summary: '', selected: false };
  onToggle: (id: string) => void = (_id: string) => {};

  @State private expanded: boolean = false;

  /** 上游 `summary.lineSequence().firstOrNull().orEmpty()`：只取第一行做标题。 */
  private firstLine(): string {
    const summary: string = this.candidate.summary;
    const index: number = summary.indexOf('\n');
    return index < 0 ? summary : summary.substring(0, index);
  }

  build() {
    Column({ space: SPACE_4 }) {
      CharacterCandidateCheckItem({
        title: this.candidate.name,
        checked: this.candidate.selected,
        onCheckedChange: (_checked: boolean) => this.onToggle(this.candidate.id)
      })

      if (this.candidate.summary.trim().length > 0) {
        Row() {
          Text(this.firstLine())
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          AppGlyph({ name: 'profileExpandMore', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
        }
        .width('100%')
        .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_4, bottom: SPACE_4 })
        .alignItems(VerticalAlign.Center)
        .onClick(() => {
          this.expanded = !this.expanded;
        })

        // 上游 `AnimatedVisibility(visible = expanded)`：展开全文。
        if (this.expanded) {
          Text(this.candidate.summary)
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .padding({ left: SPACE_12, right: SPACE_12 })
            .textAlign(TextAlign.Start)
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 上游 `ReasoningCard`（`ui/ai/chat/AiReasoningCard.kt:121-250`）：三态推理卡。
 *
 * - `Collapsed`：只留标题行（灯泡图标 + 文案 + 向下箭头）；
 * - `Preview`（流式中）：限高 100vp、上下渐隐、随文本增长自动滚到底；
 * - `Expanded`：全文。
 *
 * 自动切换照上游：流式开始时若还没展开就进 `Preview`；流式结束时若处于展开态就收回 `Collapsed`。
 * 标题文案在流式中显示「思考中 N.N秒」（每秒刷新），结束后固定为「已思考」。
 */
@Component
struct CharacterReasoningCard {
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#4E5C3A';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1A1B21';

  @Prop @Watch('onTextChange') text: string = '';
  @Prop @Watch('onStreamingChange') isStreaming: boolean = false;
  /** 上游 `messageCreatedAt`：流式开始时间，用于算已思考秒数。 */
  @Prop messageCreatedAt: number = 0;

  @State private cardState: number = ReasoningCardState.Collapsed;
  @State private elapsedSeconds: number = 0;

  private scroller: Scroller = new Scroller();
  private timerId: number = -1;

  aboutToAppear(): void {
    this.refreshElapsed();
    if (this.isStreaming) {
      this.cardState = ReasoningCardState.Preview;
      this.startTimer();
    }
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  /** 上游 `LaunchedEffect(text, isStreaming)`：文本一变就滚到底。 */
  onTextChange(): void {
    if (this.isStreaming && this.cardState !== ReasoningCardState.Collapsed) {
      this.scrollToBottom();
    }
  }

  /** 上游 `LaunchedEffect(text, isStreaming)` 的展开/收起分支 + `LaunchedEffect(isStreaming)` 的计时器。 */
  onStreamingChange(): void {
    if (this.isStreaming) {
      if (this.cardState === ReasoningCardState.Collapsed) {
        this.cardState = ReasoningCardState.Preview;
      }
      this.startTimer();
      this.scrollToBottom();
      return;
    }
    this.stopTimer();
    this.refreshElapsed();
    if (this.cardState !== ReasoningCardState.Collapsed) {
      this.cardState = ReasoningCardState.Collapsed;
    }
  }

  private startTimer(): void {
    if (this.timerId >= 0) {
      return;
    }
    this.timerId = setInterval(() => {
      this.refreshElapsed();
    }, 1000);
  }

  private stopTimer(): void {
    if (this.timerId < 0) {
      return;
    }
    clearInterval(this.timerId);
    this.timerId = -1;
  }

  /** 上游 `(System.currentTimeMillis() - messageCreatedAt) / 1000f`。 */
  private refreshElapsed(): void {
    if (this.messageCreatedAt <= 0) {
      this.elapsedSeconds = 0;
      return;
    }
    this.elapsedSeconds = (Date.now() - this.messageCreatedAt) / 1000;
  }

  private scrollToBottom(): void {
    // 等这一帧的布局落地再滚，否则 maxValue 还是旧值。
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 0);
  }

  /** 上游 `if (state.expandState.expanded) Icon(KeyboardArrowDown) else Icon(KeyboardArrowDown)`：
   *  两个分支用的是同一个图标，展开时只加了一个空 `Modifier`（上游自己也没做旋转）。 */
  private toggle(): void {
    if (this.cardState === ReasoningCardState.Collapsed) {
      this.cardState = ReasoningCardState.Expanded;
      return;
    }
    if (this.cardState === ReasoningCardState.Preview) {
      this.cardState = ReasoningCardState.Expanded;
      return;
    }
    this.cardState = this.isStreaming ? ReasoningCardState.Preview : ReasoningCardState.Collapsed;
  }

  /** 上游 `AnimatedContent(loading ? ai_thinking_seconds(elapsed) : ai_reasoning_done)`。 */
  private headerLabel(): string {
    if (!this.isStreaming) {
      return Strings.get('ai_reasoning_done', '已思考');
    }
    return Strings.format('ai_thinking_seconds', [this.elapsedSeconds]);
  }

  /** 上游 Preview 态上下各 64px 的 `Brush.verticalGradient` 淡出（实现差异见文件头第 1 条）。 */
  @Builder
  private FadeEdge(atTop: boolean) {
    Row()
      .width('100%')
      .height(REASONING_FADE_HEIGHT)
      .linearGradient({
        angle: atTop ? 180 : 0,
        colors: [[this.themeColorSurfaceTertiary, 0.0], ['#00000000', 1.0]]
      })
      .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Column() {
      Row() {
        AppGlyph({ name: 'light_mode', glyphSize: 16, tint: this.themeColorSecondary })
        Text(this.headerLabel())
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorSecondary)
          .margin({ left: 6 })
          .layoutWeight(1)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 18, tint: this.themeColorTextTertiary })
      }
      .width('100%')
      .padding({ top: 6, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      .onClick(() => this.toggle())

      if (this.cardState !== ReasoningCardState.Collapsed) {
        Stack({ alignContent: Alignment.TopStart }) {
          Scroll(this.scroller) {
            Text(this.text)
              .fontSize(BODY_SMALL)
              .fontColor(this.themeColorOnSurfaceVariant)
              .width('100%')
              .textAlign(TextAlign.Start)
              .margin({ bottom: 6 })
          }
          .width('100%')
          .scrollable(ScrollDirection.Vertical)
          .scrollBar(BarState.Off)
          .align(Alignment.TopStart)
          .constraintSize({
            maxHeight: this.cardState === ReasoningCardState.Preview
              ? REASONING_PREVIEW_MAX_HEIGHT : Number.POSITIVE_INFINITY
          })

          if (this.cardState === ReasoningCardState.Preview) {
            this.FadeEdge(true)
            Column().width('100%').height('100%').justifyContent(FlexAlign.End)
              .hitTestBehavior(HitTestMode.None) {
                this.FadeEdge(false)
              }
          }
        }
        .width('100%')
        .alignContent(Alignment.TopStart)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 人物 AI 识别弹层本体（上游 `BookCharacterListScreen.kt:173-252` 的 `CharacterIdentifySheet`）。
 *
 * 入参 `state` 由页面保证非 undefined（上游 `show = visible && sheet != null`，
 * 本地由页面在 `isAiSheetVisible && aiSheet !== undefined` 时才挂载本组件）。
 */
@Component
export struct CharacterIdentifyPanel {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  /** 上游 `AppSlider` 走 M3 默认配色：未选中轨道 `secondaryContainer`（`SliderTokens.kt` `InactiveTrackColor`）。 */
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E1EC';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1A1B21';
  /** 上游 `SeriesIconButtonStyle.Tonal` 的 `containerColor(style) = surfaceContainerLow`。 */
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  /** 上游 `TextCard` 的默认底色 `surfaceContainer`。 */
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#D4E3FF';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#214876';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C3C6CF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#F5F6F8';

  @Prop state: CharacterIdentifySheet = {
    reasoningLevel: AI_REASONING_AUTO, loading: false, error: undefined,
    candidates: [], reasoning: '', toolNames: [], startedAt: 0
  };
  onIntent: (intent: CharacterListIntent) => void = (_intent: CharacterListIntent) => {};

  /** 思考档弹层的显隐（上游 `var showSheet by rememberSaveable`）。 */
  @State private showReasoningSheet: boolean = false;

  private dispatch(kind: CharacterListIntentKind, textValue: string, level: string): void {
    this.onIntent({
      kind: kind,
      textValue: textValue,
      level: level
    });
  }

  /**
   * 一枚 `MediumTonalButton` 无文字的图标钮（上游 `SeriesIconButtonStyle.Tonal`）：
   * 40×40 圆、`surfaceContainerLow` 底、`onSurfaceVariant` 图标；禁用时底色换
   * `outlineVariant`、图标降到 38% 不透明（`SeriesIconButton.kt:180-215`）。
   */
  @Builder
  private TonalIconButton(glyph: 'profileRefresh' | 'profileSave', label: string, enabled: boolean,
    action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: glyph,
        glyphSize: ICON_BUTTON_GLYPH,
        tint: enabled ? this.themeColorOnSurfaceVariant : this.themeColorOnSurfaceVariant
      })
        .opacity(enabled ? 1 : 0.38)
    }
    .width(ICON_BUTTON_SIZE)
    .height(ICON_BUTTON_SIZE)
    .borderRadius(ICON_BUTTON_SIZE / 2)
    .backgroundColor(enabled ? this.themeColorSurfaceContainerLow : this.themeColorOutlineVariant)
    .onClick(() => {
      if (enabled) {
        action();
      }
    })
    .accessibilityText(label)
    .accessibilityLevel('yes')
  }

  /**
   * 上游 `AiReasoningModeButton`：一枚 `MediumTonalButton(icon = Lightbulb, selected = level != OFF)`，
   * 颜色按 `SeriesButton` 的优先级解析（`SeriesIconButton.kt:97-114`）：
   * 禁用 → `outlineVariant` 底 + 图标 38%；选中 → `primaryContainer` 底 + `onPrimaryContainer`；
   * 否则 → `surfaceContainerLow` 底 + `onSurfaceVariant`。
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
        .opacity(this.state.loading ? 0.38 : 1)
    }
    .width(ICON_BUTTON_SIZE)
    .height(ICON_BUTTON_SIZE)
    .borderRadius(ICON_BUTTON_SIZE / 2)
    .backgroundColor(this.state.loading
      ? this.themeColorOutlineVariant
      : (this.state.reasoningLevel !== AI_REASONING_OFF
        ? this.themeColorPrimaryContainer : this.themeColorSurfaceContainerLow))
    .onClick(() => {
      if (!this.state.loading) {
        this.showReasoningSheet = true;
      }
    })
    .accessibilityText(Strings.get('ai_thinking_mode', '思考模式'))
    .accessibilityLevel('yes')
  }

  /**
   * 上游 `AiReasoningModeButton` 内嵌的 `AppModalBottomSheet`：
   * 标题 `ai_thinking_mode`（`AppModalBottomSheet.kt` 的 header，`titleMediumEmphasized` 居中）
   * + `Column(padding horizontal 16, CenterHorizontally){ Spacer 32; TextCard(档位名); Spacer 32; AppSlider; Spacer 32 }`。
   */
  @Builder
  private ReasoningSheet() {
    Column() {
      // 上游 header：`Box(fillMaxWidth, padding bottom 16, Center){ Text(title, titleMediumEmphasized, Center) }`。
      Row() {
        Text(Strings.get('ai_thinking_mode', '思考模式'))
          .fontSize(TITLE_MEDIUM_EMPHASIZED)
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
        // 上游 `Spacer(32)`。
        Row().height(32)
        // 上游 `TextCard(level.label(), titleLargeEmphasized, backgroundColor = onSheetContent)`。
        Text(reasoningLabelOf(this.state.reasoningLevel))
          .fontSize(TITLE_LARGE_EMPHASIZED)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: SPACE_8, right: SPACE_8, top: 4, bottom: 4 })
          .borderRadius(TEXT_CARD_RADIUS)
          .backgroundColor(this.themeColorOnSheetContent)
        Row().height(32)
        Slider({
          value: reasoningIndexOf(this.state.reasoningLevel),
          min: 0,
          max: REASONING_LEVELS.length - 1,
          step: 1,
          style: SliderStyle.OutSet
        })
          .blockColor(this.themeColorAccent)
          .selectedColor(this.themeColorAccent)
          .trackColor(this.themeColorSecondaryContainer)
          .showSteps(true)
          .showTips(false)
          .width('100%')
          .accessibilityText(Strings.get('ai_thinking_mode', '思考模式'))
          .accessibilityDescription(reasoningLabelOf(this.state.reasoningLevel))
          .onChange((value: number) => {
            this.dispatch('SetAiIdentifyReasoningLevel', '', reasoningLevelAt(value));
          })
        Row().height(32)
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 上游标题行：`Box(fillMaxWidth, padding bottom 16, Center)` 里三个层——
   * `startAction` 贴左、标题居中（左右各 56dp 内边距）、`endAction` 贴右。
   */
  @Builder
  private Header() {
    Stack({ alignContent: Alignment.Center }) {
      Row() {
        this.TonalIconButton('profileRefresh', Strings.get('retry', '重试'), !this.state.loading,
          () => {
            this.dispatch('RunAiIdentify', '', '');
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)

      Row() {
        // 上游标题样式 `titleMediumEmphasized`（`AppModalBottomSheet.kt:203`），居中 + 单行省略。
        Text(Strings.get('ai_identify_characters', 'AI识别人物'))
          .fontSize(TITLE_MEDIUM_EMPHASIZED)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 56, right: 56 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        this.ReasoningModeButton()
        if (this.state.candidates.length > 0) {
          this.TonalIconButton('profileSave',
            Strings.get('ai_identify_characters_save', '保存选中的人物'), !this.state.loading, () => {
              this.dispatch('SaveAiCandidates', '', '');
            })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
    .width('100%')
    .padding({ bottom: 16 })
  }

  /** 上游 `TextCard(text = toolName)`：`surfaceContainer` 底、`labelSmallEmphasized` 字、圆角 8。 */
  @Builder
  private ToolNameCard(name: string) {
    Text(name)
      .fontSize(LABEL_SMALL)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.themeColorTextPrimary)
      .maxLines(2)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .padding({ left: SPACE_8, right: SPACE_8, top: SPACE_4, bottom: SPACE_4 })
      .borderRadius(TEXT_CARD_RADIUS)
      .backgroundColor(this.themeColorSurfaceContainer)
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceTertiary,
      panelHeight: 'auto',
      onDismiss: () => {
        this.dispatch('DismissAiIdentify', '', '');
      }
    }) {
      Column() {
        this.Header()

        // 上游 `AiTaskResultSheet`：`Column(fillMaxWidth, heightIn(max = 560.dp), verticalScroll)`。
        Scroll() {
          Column() {
            if (this.state.loading) {
              // 上游 `Column(spacedBy 12){ Box(padding 32, Center){ 进度圈 } + 工具名卡 + 推理卡 }`。
              Column({ space: SPACE_12 }) {
                Row() {
                  // 上游 `AppCircularProgressIndicator()` 没给尺寸，取 Material3 默认 48dp。
                  LoadingProgress().width(48).height(48).color(this.themeColorAccent)
                }
                .width('100%')
                .padding(32)
                .justifyContent(FlexAlign.Center)

                ForEach(this.state.toolNames, (name: string) => {
                  this.ToolNameCard(name)
                }, (name: string) => name)

                CharacterReasoningCard({
                  text: this.state.reasoning,
                  isStreaming: true,
                  messageCreatedAt: this.state.startedAt
                })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            } else if (this.state.error !== undefined) {
              // 上游 `Column(spacedBy 12.dp){ AnimatedTextLine(sheet.error, color = error) }`。
              Column({ space: SPACE_12 }) {
                Text(this.state.error)
                  .fontSize(BODY_MEDIUM)
                  .fontColor(this.themeColorError)
                  .width('100%')
                  .textAlign(TextAlign.Start)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            } else if (this.state.candidates.length === 0) {
              // 上游 `Column(spacedBy 12.dp){ AnimatedTextLine(ai_identify_characters_hint, color = onSurfaceVariant) }`。
              Column({ space: SPACE_12 }) {
                Text(Strings.get('ai_identify_characters_hint',
                  'AI 将读取已下载章节并给出人物候选，确认前不会保存。'))
                  .fontSize(BODY_MEDIUM)
                  .fontColor(this.themeColorOnSurfaceVariant)
                  .width('100%')
                  .textAlign(TextAlign.Start)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            } else {
              // 上游 `Column(spacedBy 8){ candidates.forEach { CharacterIdentifyCandidateRow } }`。
              Column({ space: SPACE_8 }) {
                ForEach(this.state.candidates, (candidate: CharacterIdentifyCandidateUi) => {
                  CharacterCandidateRow({
                    candidate: candidate,
                    onToggle: (id: string) => {
                      this.dispatch('ToggleAiCandidate', id, '');
                    }
                  })
                }, (candidate: CharacterIdentifyCandidateUi) => candidate.id)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .align(Alignment.TopStart)
        .constraintSize({ maxHeight: SHEET_CONTENT_MAX_HEIGHT })
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
      .alignItems(HorizontalAlign.Start)
      .bindSheet(this.showReasoningSheet, this.ReasoningSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.showReasoningSheet = false;
        }
      })
    }
  }
}
