/**
 * 听书音频下载面板，对齐上游 `ui/book/read/sheet/ReaderAudioDownloadSheet.kt`（344 行）。
 *
 * 上游结构逐条照搬：
 * - 外壳 `AppModalBottomSheet(title = 听书下载, startAction = 关闭)`；内容纵向滚动、间距 8。
 * - 顶部一句说明「下载过的章节点朗读就直接播本地音频，不联网、不重新合成」。
 * - 书标识为空 → 一行「找不到这本书」。
 * - `CardTabRow` 两页签「只下本章 / 按章范围」，切页签只改范围口径，不动已下载列表。
 * - 按章范围时两行步进器（起始章 / 结束章，范围 1..章节数）+ 一行提示：
 *   范围不合法用错误色「章范围填得不对」，否则「共 N 章」。
 * - 只下本章时一行卡片显示当前章标题与已下载句数（没下载过 →「本章还没有下载」）。
 * - 按钮行：主按钮「开始下载」（范围合法且未在跑才可点）+ 下载中出现的「取消下载」。
 * - 下载过或正在下载时出「下载进度」区：章名 + 两条进度条（章节 / 句子），
 *   失败句数 > 0 时补一行错误色「N 句合成失败，未下载」。
 * - 已下载章节列表：空 →「还没有下载过章节」；非空 → 标题「已下载 N 章 · M 句」+
 *   每行章名、章号、句数，尾部一枚「删除听书」按钮。
 *
 * 进度条的不确定态（上游 `progress = if (running && fraction <= 0f) null else fraction`）
 * 在 ArkUI 里对应「不写 value」，这里用 `running && fraction <= 0` 时画一条走马灯式占位。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { PlayerCardTabRow } from './PlayerCardTabRow';
import { AloudStepper } from './ReadAloudGlassWidgets';
import { AppGlyph } from './AppGlyph';
// 进度快照直接用仓储的类型：ArkTS 不支持结构类型，另立一份同形 interface 无法互赋。
import { ReadAloudAudioProgress } from '../data/repository/ReadAloudAudioRepository';
import {
  BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL_EMPHASIZED
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 进度条高度，对齐上游 `height(6.dp)`。 */
const PROGRESS_HEIGHT: number = 6;
/** 进度条圆角，对齐上游 `clip(RoundedCornerShape(3.dp))`。 */
const PROGRESS_RADIUS: number = 3;

/** 面板要的一行「已下载章节」，由宿主从仓储查好传进来。 */
export interface AudioDownloadRow {
  chapterIndex: number;
  title: string;
  sentenceCount: number;
}

/** 空进度，宿主在没开始下载时用。 */
export const EMPTY_AUDIO_DOWNLOAD_PROGRESS: ReadAloudAudioProgress = {
  running: false, bookUrl: '', chapterTotal: 0, chapterDone: 0, currentChapter: '',
  sentenceTotal: 0, sentenceDone: 0, failed: 0
};

@Component
export struct ReaderAudioDownloadSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimaryContainer') themeColorSurfacePrimaryContainer: string = '#DDE2F9';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  @Prop show: boolean = false;
  /** 书标识（= `book.contentPath`）；空表示这本书没有可下载的落点。 */
  @Prop bookUrl: string = '';
  @Prop chapterCount: number = 1;
  @Prop currentChapterIndex: number = 0;
  @Prop currentChapterTitle: string = '';
  @Prop @Watch('syncCurrentChapter') rows: AudioDownloadRow[] = [];
  /** 当前章已下载句数 / 章名：由 `syncCurrentChapter` 从 rows 派生，用 @State 才能推动界面更新。 */
  @State private currentChapterDownloaded: number = 0;
  @State private currentChapterRowTitle: string = '';
  @Prop progress: ReadAloudAudioProgress = EMPTY_AUDIO_DOWNLOAD_PROGRESS;

  onDismiss: () => void = () => {};
  /** 「开始下载」：带上闭区间章号。 */
  onStart: (start: number, end: number) => void = (_start: number, _end: number) => {};
  onCancel: () => void = () => {};
  onDelete: (chapterIndex: number) => void = (_chapterIndex: number) => {};

  /** 是否按章范围（上游 `byRange`）。 */
  @State private byRange: boolean = false;
  /** 起始章 / 结束章都是 1-based，对齐上游 `mutableIntStateOf(currentChapterIndex + 1)`。 */
  @State private startChapter: number = 1;
  @State private endChapter: number = 1;

  aboutToAppear(): void {
    this.syncCurrentChapter();
    this.syncRange();
  }

  /** 打开或换书时把范围重置到当前章，对齐上游 `remember(currentChapterIndex)`。 */
  private syncRange(): void {
    const current: number = Math.min(Math.max(1, this.currentChapterIndex + 1), this.chapterCount);
    this.startChapter = current;
    this.endChapter = current;
  }

  /** 有效范围（0-based 闭区间）；不合法返回 null，对齐上游 `range` 计算。 */
  private rangeOf(): number[] | null {
    if (!this.byRange) {
      const index: number = Math.min(Math.max(0, this.currentChapterIndex), this.chapterCount - 1);
      return [index, index];
    }
    const last: number = Math.max(0, this.chapterCount - 1);
    const from: number = Math.min(Math.max(0, this.startChapter - 1), last);
    const to: number = Math.min(Math.max(0, this.endChapter - 1), last);
    if (this.endChapter < this.startChapter) {
      return null;
    }
    return [from, to];
  }

  private rangeCount(): number {
    const range = this.rangeOf();
    if (range === null) {
      return 0;
    }
    return range[1] - range[0] + 1;
  }

  private chapterFraction(): number {
    if (this.progress.chapterTotal <= 0) {
      return 0;
    }
    return Math.min(1, Math.max(0, this.progress.chapterDone / this.progress.chapterTotal));
  }

  private sentenceFraction(): number {
    if (this.progress.sentenceTotal <= 0) {
      return 0;
    }
    return Math.min(1, Math.max(0, this.progress.sentenceDone / this.progress.sentenceTotal));
  }

  /**
   * 当前章那一行，对齐上游 `:98 val currentChapterRow = rows?.firstOrNull { it.chapterIndex == currentChapterIndex }`。
   *
   * 结果写进 @State 而不是每次 build 现算：`@Builder infoRow(...)` 的参数化子树会被 ArkUI
   * 按「参数没变就复用」处理，rows 从空变成有值时 infoRow 那一支不会重新执行，
   * 信息卡就会一直停在「本章还没有下载」。@State 变化才会真正驱动那一支重建。
   */
  private syncCurrentChapter(): void {
    let downloaded: number = 0;
    let title: string = '';
    for (let i = 0; i < this.rows.length; i++) {
      if (this.rows[i].chapterIndex === this.currentChapterIndex) {
        downloaded = this.rows[i].sentenceCount;
        title = this.rows[i].title;
        break;
      }
    }
    this.currentChapterDownloaded = downloaded;
    this.currentChapterRowTitle = title;
  }

  /** 已下载总句数，对齐上游 `downloaded.sumOf { it.sentenceCount }`。 */
  private downloadedSentences(): number {
    let total: number = 0;
    for (let i = 0; i < this.rows.length; i++) {
      total += this.rows[i].sentenceCount;
    }
    return total;
  }

  @Builder
  private titleRow() {
    Row() {
      Text(Strings.get('read_aloud_audio_download_entry'))
        .fontSize(TITLE_MEDIUM)
        .fontColor(this.themeColorTextPrimary)
        .layoutWeight(1);
      Text('关闭')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorAccent)
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .onClick(() => this.onDismiss());
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 });
  }

  /** 一行「标签 + 步进器」，对齐上游 `RangeRow`（TinySettingItem + ValueStepper）。 */
  @Builder
  private rangeRow(label: string, value: number, onStep: (delta: number) => void) {
    Row() {
      Text(label)
        .fontSize(LABEL_LARGE)
        .fontColor(this.themeColorTextPrimary)
        .layoutWeight(1);
      AloudStepper({
        valueText: `${value}`,
        stepperEnabled: true,
        onDec: () => onStep(-1),
        onInc: () => onStep(1)
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(12);
  }

  /** 一行信息卡（章标题 + 说明），对齐上游 `TinySettingItem`。 */
  @Builder
  private infoRow(title: string, description: string, highlighted: boolean) {
    Column() {
      Text(title)
        .fontSize(LABEL_LARGE)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      if (description.length > 0) {
        Text(description)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .margin({ top: 2 })
          .width('100%');
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(highlighted ? this.themeColorSurfacePrimaryContainer : this.themeColorSurfaceTertiary)
    .borderRadius(12);
  }

  /** 一条进度（标签 + 计数 + 进度条），对齐上游 `ProgressLine`。 */
  @Builder
  private progressLine(label: string, count: string, fraction: number) {
    Column() {
      Row() {
        Text(label)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .layoutWeight(1);
        Text(count)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextSecondary);
      }
      .width('100%');
      // 上游 `progress = if (running && fraction <= 0f) null else fraction`：
      // 刚开始还没进展时是不确定态，这里画一条空轨道代替。
      if (this.progress.running && fraction <= 0) {
        Row()
          .width('100%')
          .height(PROGRESS_HEIGHT)
          .borderRadius(PROGRESS_RADIUS)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .margin({ top: 6 });
      } else {
        Progress({ value: Math.round(fraction * 100), total: 100, type: ProgressType.Linear })
          .height(PROGRESS_HEIGHT)
          .color(this.themeColorAccent)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .borderRadius(PROGRESS_RADIUS)
          .margin({ top: 6 });
      }
    }
    .width('100%');
  }

  /** 下载进度卡片，对齐上游 `DownloadProgressCard`。 */
  @Builder
  private progressCard() {
    Column() {
      Text(this.progress.currentChapter.length > 0 ? this.progress.currentChapter : Strings.get('read_aloud_audio_download_section_progress'))
        .fontSize(TITLE_SMALL_EMPHASIZED)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      this.progressLine(Strings.get('read_aloud_audio_download_chapter_bar'), `${this.progress.chapterDone}/${this.progress.chapterTotal}`,
        this.chapterFraction());
      this.progressLine(Strings.get('read_aloud_audio_download_sentence_bar'), `${this.progress.sentenceDone}/${this.progress.sentenceTotal}`,
        this.sentenceFraction());
      if (this.progress.failed > 0) {
        Text(`${this.progress.failed} 句合成失败，未下载`)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorError)
          .width('100%');
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(12)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(12);
  }

  /** 一行已下载章节，对齐上游 `DownloadedRow`。 */
  @Builder
  private downloadedRow(row: AudioDownloadRow, isCurrent: boolean) {
    Row() {
      Column() {
        Text(row.title)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%');
        Text(`第 ${row.chapterIndex + 1} 章 · ${row.sentenceCount} 句`)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .margin({ top: 2 })
          .width('100%');
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1);
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorError })
        Text(Strings.get('read_aloud_audio_download_delete'))
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorError)
          .margin({ left: 4 });
      }
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .onClick(() => this.onDelete(row.chapterIndex));
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(isCurrent ? this.themeColorSurfacePrimaryContainer : this.themeColorSurfaceTertiary)
    .borderRadius(12);
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => this.onDismiss()
    }) {
      Column() {
        this.titleRow();
        Scroll() {
          Column({ space: 8 }) {
            Text(Strings.get('read_aloud_audio_download_summary'))
              .fontSize(BODY_SMALL)
              .fontColor(this.themeColorTextTertiary)
              .width('100%');
            if (this.bookUrl.length === 0) {
              Text('找不到这本书')
                .fontSize(BODY_SMALL)
                .fontColor(this.themeColorError)
                .width('100%');
            } else {
              PlayerCardTabRow({
                titles: [Strings.get('read_aloud_audio_download_this_chapter'), Strings.get('read_aloud_audio_download_by_range')],
                selectedIndex: this.byRange ? 1 : 0,
                onSelect: (index: number) => {
                  this.byRange = index === 1;
                  if (this.byRange) {
                    this.syncRange();
                  }
                }
              });
              if (this.byRange) {
                this.rangeRow('起始章', this.startChapter, (delta: number) => {
                  this.startChapter = Math.min(Math.max(1, this.startChapter + delta), this.chapterCount);
                });
                this.rangeRow('结束章', this.endChapter, (delta: number) => {
                  this.endChapter = Math.min(Math.max(1, this.endChapter + delta), this.chapterCount);
                });
                Text(this.rangeOf() === null ? '章范围填得不对' : `共 ${this.rangeCount()} 章`)
                  .fontSize(BODY_SMALL)
                  .fontColor(this.rangeOf() === null ? this.themeColorError : this.themeColorTextTertiary)
                  .width('100%');
              } else {
                this.infoRow(
                  this.currentChapterRowTitle.length > 0
                    ? this.currentChapterRowTitle
                    : (this.currentChapterTitle.length > 0 ? this.currentChapterTitle : '本章'),
                  this.currentChapterDownloaded > 0
                    ? `本章已下载 ${this.currentChapterDownloaded} 句，点朗读直接播本地音频`
                    : Strings.get('read_aloud_audio_download_chapter_none'),
                  this.currentChapterDownloaded > 0);
              }
              Row({ space: 8 }) {
                Row() {
                  AppGlyph({ name: 'download', glyphSize: 18, tint: this.themeColorTextPrimary })
                  Text('开始下载')
                    .fontSize(LABEL_MEDIUM)
                    .fontColor(this.themeColorTextPrimary)
                    .margin({ left: 6 });
                }
                .layoutWeight(1)
                .justifyContent(FlexAlign.Center)
                .padding({ top: 10, bottom: 10 })
                .backgroundColor(this.themeColorSurfaceTertiary)
                .borderRadius(12)
                .enabled(this.rangeOf() !== null && !this.progress.running)
                .opacity(this.rangeOf() !== null && !this.progress.running ? 1 : 0.5)
                .onClick(() => {
                  const range = this.rangeOf();
                  if (range !== null) {
                    this.onStart(range[0], range[1]);
                  }
                });
                if (this.progress.running) {
                  Row() {
                    Text('取消下载')
                      .fontSize(LABEL_MEDIUM)
                      .fontColor(this.themeColorTextPrimary);
                  }
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  .backgroundColor(this.themeColorSurfaceTertiary)
                  .borderRadius(12)
                  .onClick(() => this.onCancel());
                }
              }
              .width('100%');
              if (this.progress.running || this.progress.chapterTotal > 0) {
                Text(Strings.get('read_aloud_audio_download_section_progress'))
                  .fontSize(LABEL_MEDIUM)
                  .fontColor(this.themeColorTextSecondary)
                  .width('100%');
                this.progressCard();
              }
              Text(this.rows.length > 0
                ? `已下载 ${this.rows.length} 章 · ${this.downloadedSentences()} 句`
                : Strings.get('read_aloud_audio_download_downloaded'))
                .fontSize(LABEL_MEDIUM)
                .fontColor(this.themeColorTextSecondary)
                .width('100%');
              if (this.rows.length === 0) {
                Text(Strings.get('read_aloud_audio_download_empty'))
                  .fontSize(BODY_SMALL)
                  .fontColor(this.themeColorTextTertiary)
                  .width('100%')
                  .padding({ top: 24, bottom: 24 })
                  .textAlign(TextAlign.Center);
              } else {
                ForEach(this.rows, (row: AudioDownloadRow) => {
                  this.downloadedRow(row, row.chapterIndex === this.currentChapterIndex);
                }, (row: AudioDownloadRow): string => `${row.chapterIndex}-${row.sentenceCount}`);
              }
            }
            Blank().height(16);
          }
          .width('100%')
          .padding({ left: 16, right: 16 });
        }
        .scrollBar(BarState.Off)
        .constraintSize({ maxHeight: '60%' });
      }
      .width('100%');
    }
  }
}
