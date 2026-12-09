// RSS 源调试页（批6 第 11 个容器）。
// 逐项对齐上游 `ui/rss/source/debug/RssSourceDebugScreen.kt`（193 行，全文）：
// 顶栏「调试」+ 返回 + 「清空日志」；FAB 二态（开始调试 / 停止）；
// 列表 = controls 卡片（源名 / 目标 chip / 输入框 / 示例 chip）+ filters chip 行 + 空态 + 条目；
// 条目点击开「日志详情」浮层。
// 与书源调试页的差别只在三段目标（搜索 / 分类 / 内容）与示例来源（RSS 分类），其余形态完全一致。
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import {
  DebugEntry, DebugEventKind, DebugFilter, DEBUG_FILTERS,
  filterTitle, kindTitle, matchesFilter
} from '../../bookSource/BookSourceDebugModels';
import {
  RssSourceDebugEffect, RssSourceDebugExampleUi, RssSourceDebugIntent, RssSourceDebugTarget,
  RssSourceDebugUiState, emptyRssSourceDebugUiState,
  rssSourceDebugIntentClear, rssSourceDebugIntentDismissEntry, rssSourceDebugIntentSelectFilter,
  rssSourceDebugIntentSelectTarget, rssSourceDebugIntentSetQuery, rssSourceDebugIntentShowEntry,
  rssSourceDebugIntentStart, rssSourceDebugIntentStop, rssSourceDebugIntentUseExample
} from '../../domain/contract/RssSourceDebugContract';
import { RssSourceDebugViewModel } from '../../viewmodel/RssSourceDebugViewModel';
import {
  BODY_LARGE, BODY_LARGE_LINE_HEIGHT, BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM
} from '../../components/typography/TypographyTokens';
import { AppFab } from '../../components/booksource/AppFab';
import { AppGlyph } from '../../components/AppGlyph';
import { MarkdownIntro } from '../../components/MarkdownIntro';
import { LengthMetrics } from '@kit.ArkUI';
import { Strings } from '../../lib/Strings';

/** 空态笑脸候选：上游 EmptyMessage.kt:38-41 的七张脸。 */
const DEBUG_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)',
  '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];

/** 上游 `RssSourceDebugTarget.entries`（三段，顺序固定）。 */
const RSS_DEBUG_TARGETS: RssSourceDebugTarget[] = [
  RssSourceDebugTarget.Search, RssSourceDebugTarget.Sort, RssSourceDebugTarget.Content
];

/** 上游 `RssSourceDebugTarget.label`（:186-189）。 */
function targetLabel(target: RssSourceDebugTarget): string {
  if (target === RssSourceDebugTarget.Sort) return '分类';
  if (target === RssSourceDebugTarget.Content) return '内容';
  return '搜索';
}

/** 上游 `RssSourceDebugTarget.hint`（:190-194）。 */
function targetHint(target: RssSourceDebugTarget): string {
  if (target === RssSourceDebugTarget.Sort) return '分类 URL';
  if (target === RssSourceDebugTarget.Content) return '内容页 URL 或 @js 链接';
  return '搜索关键字';
}

/**
 * 单个 ToggleChip（对齐上游 ToggleChip.kt:26-108）。
 * 与书源调试页同一个理由做成独立 @Component：@Builder 按值传参时父状态变化不会重建内部 UI。
 */
@Component
struct DebugChip {
  @Prop label: string = '';
  @Prop selected: boolean = false;
  onSelect: () => void = () => {};
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#354E16';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#D5EFAD';

  build() {
    Row() {
      if (this.selected) {
        AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
          .margin({ right: 8 })
      }
      Text(this.label)
        .fontSize(LABEL_MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.selected ? this.themeColorOnPrimaryContainer : this.themeColorTextPrimary)
        .maxLines(1)
    }
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.selected ? this.themeColorPrimaryContainer : this.themeColorSurfaceTertiary)
    .borderRadius(12)
    .margin({ right: 8, top: 2, bottom: 2 })
    .accessibilityChecked(this.selected)
    .accessibilityStateDescription(this.selected ? Strings.get('cloud_tts_selected') : '未选择')
    .accessibilityText(this.label)
    .onClick(() => { this.onSelect(); })
  }
}

@Component
export struct RssSourceDebugPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorErrorContainer') themeColorErrorContainer: string = '#FFDAD6';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#354E16';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#D5EFAD';
  @StorageProp('themeColorTertiaryContainer') themeColorTertiaryContainer: string = '#BCECE7';
  @StorageProp('themeColorOnTertiaryContainer') themeColorOnTertiaryContainer: string = '#1F4E4B';
  @StorageProp('themeColorOnErrorContainer') themeColorOnErrorContainer: string = '#93000A';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  @Prop sourceUrl: string = '';
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  /** 容器镜像：页面只读它，所有动作经 `intent()` 发回容器。 */
  @State private state: RssSourceDebugUiState = emptyRssSourceDebugUiState();
  @State private detailSheetVisible: boolean = false;
  @State private autoScrollToEnd: boolean = true;
  @State private face: string = DEBUG_FACES[Math.floor(Math.random() * DEBUG_FACES.length)];
  private logScroller: Scroller = new Scroller();
  private model: RssSourceDebugViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('应用上下文尚未就绪');
      return;
    }
    const model = new RssSourceDebugViewModel();
    this.model = model;
    model.bindStateSink((next: RssSourceDebugUiState): void => {
      const before: number = this.state.entries.length;
      this.state = next;
      // 上游 `LaunchedEffect(shown.size)`：Running 且条目变多时滚到末条。
      if (next.status === 'Running' && next.entries.length > before &&
        this.autoScrollToEnd && next.entries.length > 0) {
        setTimeout(() => {
          this.logScroller.scrollToIndex(this.visibleEntries().length, true, ScrollAlign.END);
        }, 0);
      }
      if (next.selectedEntryId === undefined) {
        this.detailSheetVisible = false;
      }
    });
    model.bindEffectSink((effect: RssSourceDebugEffect): void => {
      if (effect.kind === 'ShowMessage') {
        this.onUnavailableAction(effect.value);
      }
    });
    model.initialize(context, this.sourceUrl);
  }

  aboutToDisappear(): void {
    const model = this.model;
    if (model !== undefined) {
      // 上游 `LifecycleEventEffect(ON_STOP) { Stop }` + `onCleared { session?.cancel() }`。
      model.onIntent(rssSourceDebugIntentStop());
      model.dispose();
    }
    this.model = undefined;
  }

  private intent(intent: RssSourceDebugIntent): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(intent);
    }
  }

  /** 上游 `shown`：按 filter 过滤后的条目。 */
  private visibleEntries(): DebugEntry[] {
    const result: DebugEntry[] = [];
    for (const entry of this.state.entries) {
      if (matchesFilter(entry, this.state.filter)) result.push(entry);
    }
    return result;
  }

  /** 上游 `visibleExamples = examples.filter { it.target == state.target }.take(8)`。 */
  private visibleExamples(): RssSourceDebugExampleUi[] {
    const result: RssSourceDebugExampleUi[] = [];
    for (const example of this.state.examples) {
      if (example.target === this.state.target && result.length < 8) result.push(example);
    }
    return result;
  }

  /** 上游 `state.entries.firstOrNull { it.id == state.selectedEntryId }`（在全部条目里找，不在过滤后的）。 */
  private selectedEntry(): DebugEntry | undefined {
    const id = this.state.selectedEntryId;
    if (id === undefined) return undefined;
    for (const entry of this.state.entries) {
      if (entry.id === id) return entry;
    }
    return undefined;
  }

  /** 上游 `MarkdownSheet(title = "日志详情")`。 */
  private detailTitle(): string {
    return '日志详情';
  }

  private detailContent(): string {
    const entry: DebugEntry | undefined = this.selectedEntry();
    return entry === undefined ? '' : entry.message;
  }

  private entryContainer(kind: DebugEventKind): string {
    if (kind === 'Message') return this.themeColorSurfaceElevated;
    if (kind === 'Error') return this.themeColorErrorContainer;
    if (kind === 'Completed') return this.themeColorTertiaryContainer;
    return this.themeColorPrimaryContainer;
  }

  private entryAccent(kind: DebugEventKind): string {
    if (kind === 'Message') return this.themeColorTextSecondary;
    if (kind === 'Error') return this.themeColorOnErrorContainer;
    if (kind === 'Completed') return this.themeColorOnTertiaryContainer;
    return this.themeColorOnPrimaryContainer;
  }

  /** 上游 LogUtils.kt:27-28 `TIME_PATTERN = "yy-MM-dd HH:mm:ss.SSS"`。 */
  private formatLogTime(timestamp: number): string {
    const d: Date = new Date(timestamp);
    const p2 = (v: number): string => v < 10 ? '0' + v : String(v);
    const p3 = (v: number): string => v < 10 ? '00' + v : (v < 100 ? '0' + v : String(v));
    return p2(d.getFullYear() % 100) + '-' + p2(d.getMonth() + 1) + '-' + p2(d.getDate())
      + ' ' + p2(d.getHours()) + ':' + p2(d.getMinutes()) + ':' + p2(d.getSeconds())
      + '.' + p3(d.getMilliseconds());
  }

  private fabTooltip(): string {
    return this.state.status === 'Running' ? '停止' : '开始调试';
  }

  @Builder EntryCard(entry: DebugEntry) {
    Column({ space: 4 }) {
      Row() {
        Text(kindTitle(entry.kind))
          .fontSize(LABEL_MEDIUM)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.entryAccent(entry.kind))
        Text('+' + (entry.elapsedMs / 1000).toFixed(3) + 's')
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).layoutWeight(1)
          .textAlign(TextAlign.End)
      }.width('100%')
      Text(entry.message)
        .fontSize(BODY_SMALL).fontColor(this.entryAccent(entry.kind))
        .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(this.formatLogTime(entry.timestamp))
        .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
        .width('100%')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.entryContainer(entry.kind))
    .borderRadius(12)
    .onClick(() => {
      this.detailSheetVisible = true;
      this.intent(rssSourceDebugIntentShowEntry(entry.id));
    })
  }

  @Builder debugNavSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder debugActionsSlot() {
    TopBarButton({
      icon: 'clearAll', showDivider: false, accessibilityLabel: '清空日志',
      onSelect: () => { this.intent(rssSourceDebugIntentClear()); }
    })
  }

  build() {
    Column() {
      AppTopBar({
        // 上游 `title = "调试"`，不带源名（源名在 controls 卡片里居中显示）。
        title: Strings.get('debug'),
        hasNavigation: true,
        navigationIcon: () => { this.debugNavSlot() },
        actions: () => { this.debugActionsSlot() }
      })

      Stack({ alignContent: Alignment.BottomEnd }) {
        List({ space: 10, scroller: this.logScroller }) {
          // 上游 `item("controls")`：源名 / 目标 chip / 输入框 / 示例 chip。
          ListItem() {
            Column({ space: 8 }) {
              Row() {
                Text(this.state.sourceName)
                  .fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
                  .fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }.width('100%').justifyContent(FlexAlign.Center)

              Scroll() {
                Row() {
                  ForEach(RSS_DEBUG_TARGETS, (t: RssSourceDebugTarget) => {
                    DebugChip({
                      label: targetLabel(t),
                      selected: this.state.target === t,
                      onSelect: () => { this.intent(rssSourceDebugIntentSelectTarget(t)); }
                    })
                  }, (t: RssSourceDebugTarget): string => String(t))
                }
              }.scrollBar(BarState.Off).width('100%')
              .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(16) })

              // 上游 `AppTextField(value = state.query, label = target.hint, maxLines = 4)`。
              // text 必须绑 state.query：否则点示例 chip 后输入框不跟着变。
              TextInput({ text: this.state.query, placeholder: targetHint(this.state.target) })
                .width('100%')
                .fontColor(this.themeColorTextPrimary)
                .backgroundColor(this.themeColorSurfaceElevated).borderRadius(8)
                .maxLines(4)
                .enabled(this.state.status !== 'Loading')
                .onChange((value: string) => { this.intent(rssSourceDebugIntentSetQuery(value)); })

              if (this.visibleExamples().length > 0) {
                Scroll() {
                  Row() {
                    ForEach(this.visibleExamples(), (ex: RssSourceDebugExampleUi) => {
                      DebugChip({
                        label: ex.title,
                        // 上游 `state.query == example.value`（只比 value，不比 target）。
                        selected: this.state.query === ex.value,
                        onSelect: () => { this.intent(rssSourceDebugIntentUseExample(ex)); }
                      })
                    }, (ex: RssSourceDebugExampleUi): string => ex.target + ':' + ex.value)
                  }
                }.scrollBar(BarState.Off).width('100%')
                .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(16) })
              }
            }
            .width('100%').padding(12)
            .backgroundColor(this.themeColorSurfaceTertiary)
            .borderRadius(16)
          }

          // 上游 `item("filters")`：四个过滤 chip。
          ListItem() {
            Scroll() {
              Row() {
                ForEach(DEBUG_FILTERS, (f: DebugFilter) => {
                  DebugChip({
                    label: filterTitle(f),
                    selected: this.state.filter === f,
                    onSelect: () => { this.intent(rssSourceDebugIntentSelectFilter(f)); }
                  })
                }, (f: DebugFilter): string => f)
              }
            }.scrollBar(BarState.Off).width('100%')
            .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(16) })
          }

          if (this.visibleEntries().length === 0) {
            ListItem() {
              // 上游 `EmptyMessage(message = "输入内容并开始调试", height = 240.dp)`。
              Column({ space: 8 }) {
                Text(this.face)
                  .fontSize(32).fontColor(this.themeColorTextTertiary)
                  .textAlign(TextAlign.Center)
                  .onClick(() => { this.face = DEBUG_FACES[Math.floor(Math.random() * DEBUG_FACES.length)]; })
                Text(this.state.status === 'Running' ? '等待调试日志…' : '输入内容并开始调试')
                  .fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
                  .fontColor(this.themeColorTextTertiary)
                  .textAlign(TextAlign.Center).maxLines(2)
                  .constraintSize({ maxWidth: 240 })
              }
              .width('100%').height(240)
              .justifyContent(FlexAlign.Center)
            }
          } else {
            ForEach(this.visibleEntries(), (entry: DebugEntry) => {
              ListItem() { this.EntryCard(entry) }
            }, (entry: DebugEntry): string => String(entry.id))
          }
        }
        .width('100%').height('100%').scrollBar(BarState.Off)
        .padding({ left: 16, right: 16, top: 12 })
        .contentEndOffset(96)
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .onScrollFrameBegin((offset: number) => {
          if (offset < 0) {
            this.autoScrollToEnd = false;
          }
          return { offsetRemain: offset };
        })

        // 上游 `AppFloatingActionButton`：Running → Stop/"停止"，否则 PlayArrow/"开始调试"。
        AppFab({
          icon: this.state.status === 'Running' ? 'stop' : 'playArrow',
          fabAccessibilityText: this.fabTooltip(),
          onFabClick: () => {
            if (this.state.status === 'Running') {
              this.intent(rssSourceDebugIntentStop());
            } else {
              this.autoScrollToEnd = true;
              this.intent(rssSourceDebugIntentStart());
            }
          }
        })
        .margin({ bottom: 24, right: 16 })
      }
      .width('100%').layoutWeight(1)
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    .bindSheet($$this.detailSheetVisible, this.DetailSheetBuilder(), {
      backgroundColor: this.themeColorSurfaceTertiary,
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      enableOutsideInteractive: true,
      onDisappear: () => { this.intent(rssSourceDebugIntentDismissEntry()); }
    })
  }

  /** 上游 `MarkdownSheet(show = selected != null, title = "日志详情", content = selected?.message)`。 */
  @Builder DetailSheetBuilder() {
    Column() {
      Text(this.detailTitle())
        .fontSize(TITLE_MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .width('100%')
        .padding({ left: 56, right: 56, bottom: 16 })
      Scroll() {
        Column() {
          MarkdownIntro({
            source: this.detailContent(),
            textColor: this.themeColorTextPrimary,
            bodySize: BODY_LARGE,
            bodyLineHeight: BODY_LARGE_LINE_HEIGHT
          })
          Row().height(16)
        }.width('100%')
      }
      .width('100%')
      .scrollBar(BarState.Auto)
      .constraintSize({ maxHeight: '80%' })
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
  }
}
