/**
 * 本章背景音乐总览，对齐上游 `ui/book/read/sheet/BgmSceneTableSheet.kt`（355 行）。
 *
 * 上游注释里写明两件事，本地同样成立：
 * - 「一行 = 一个区间（这条标记起，到下一条标记之前），因为朗读时整段区间播同一首，
 *    只报起点看不出「这段音乐铺了多远」。」
 * - 「这里改完**不关窗、不弹 toast**（总览的意义就是连着改好几段），所以走
 *    UpdateBgmScene / DeleteBgmScene 而不是胶囊那两条。音量滑杆常驻行内，松手才提交
 *    （拖动中每像素写库会把配乐轨的音量跟着抖动）。」
 *
 * 刷新键：上游 `key3 = "$refreshKey#${BgmSceneStore.version}"` —— 只看本屏自己的
 * refreshKey 会让这一屏在别处（AI 重新分配、段首悬浮窗、删除分配）改完后还是旧表，
 * 表现为「删除分配对场景没作用」。本地同样把 `BgmSceneStore.version` 拼进 key。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { AppGlyph } from './AppGlyph';
import { BgmOverviewRow, BgmSceneStore, BgmSheetData } from '../reader/cast/BgmSceneStore';
import { Book } from '../model/Book';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED
} from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 空表占位区高度，对齐上游 `height(180.dp)`。 */
const TABLE_EMPTY_HEIGHT: number = 180;
/** 行间间距，对齐上游 `Spacer(Modifier.height(6.dp))`。 */
const TABLE_ROW_GAP: number = 6;

@Component
export struct BgmSceneTableSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';

  @Prop show: boolean = false;
  /** 当前书；未开书时整层不画（上游 `show && book != null`）。 */
  @Prop book: Book | undefined = undefined;
  @Prop chapterIndex: number = 0;
  @Prop chapterTitle: string = '';

  onDismiss: () => void = () => {};
  /** 改某段的池/曲目/音量（上游 `UpdateBgmScene`）。 */
  onUpdate: (paragraphIndex: number, poolName: string, trackName: string, volume: number) => void =
    (_paragraphIndex: number, _poolName: string, _trackName: string, _volume: number) => {};
  /** 删某段的分配（上游 `DeleteBgmScene`）。 */
  onDelete: (paragraphIndex: number) => void = (_paragraphIndex: number) => {};

  @State private rows: BgmOverviewRow[] = [];
  /** 正在展开编辑器的段序号；-1 表示都没展开。 */
  @State private editingOrdinal: number = -1;
  /** 本屏自己的刷新计数，与 `BgmSceneStore.version` 一起进 key。 */
  @State private refreshKey: number = 0;
  private loadKey: string = '';

  aboutToAppear(): void {
    this.reload(true);
  }

  /**
   * 重读总览。
   * @param force 本屏主动触发（保存/删除后）时置 true，跳过 key 相同判断。
   */
  private reload(force: boolean): void {
    const key = `${this.book?.id ?? ''}#${this.chapterIndex}#${this.refreshKey}#${BgmSceneStore.version}`;
    if (!force && key === this.loadKey) {
      return;
    }
    this.loadKey = key;
    const context = this.getUIContext().getHostContext();
    const book = this.book;
    if (context === undefined || book === undefined) {
      this.rows = [];
      return;
    }
    BgmSceneStore.overview(context, book, this.chapterIndex, this.chapterTitle)
      .then((rows: BgmOverviewRow[]) => {
        this.rows = rows;
      })
      .catch((error: Error) => {
        console.error(`[BgmSceneTableSheet] 读取本章配乐总览失败: ${error.message}`);
      });
  }

  /** 区间文案：跨多段显示「第 a–b 段」，只覆盖一段显示「第 a 段」（上游 1 基）。 */
  private rangeLabel(row: BgmOverviewRow): string {
    if (row.endOrdinal > row.ordinal + 1) {
      return `第 ${row.ordinal + 1}–${row.endOrdinal} 段`;
    }
    return `第 ${row.ordinal + 1} 段`;
  }

  /** 曲目名留空时显示池名（上游 `musicLabel = trackName.ifBlank { poolName }`）。 */
  private musicLabel(row: BgmOverviewRow): string {
    const track = row.trackName.trim();
    if (track.length > 0) {
      return track;
    }
    const pool = row.poolName.trim();
    return pool.length > 0 ? pool : '未分配';
  }

  /** 音量滑杆常驻：松手才提交，拖动中不写库。 */
  private commitVolume(row: BgmOverviewRow, volume: number): void {
    this.onUpdate(row.ordinal, row.poolName, row.trackName, volume);
    this.refreshKey += 1;
    this.reload(true);
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: 'auto',
      onDismiss: () => { this.onDismiss(); }
    }) {
      Column() {
        Scroll() {
          Column({ space: TABLE_ROW_GAP }) {
            Text(Strings.get('cast_bgm_scene_table_summary'))
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
              .margin({ bottom: 4 })
            if (this.rows.length === 0) {
              Column() {
                Text(Strings.get('cast_bgm_scene_table_empty'))
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
              }
              .width('100%').height(TABLE_EMPTY_HEIGHT).justifyContent(FlexAlign.Center)
            }
            ForEach(this.rows, (row: BgmOverviewRow) => {
              this.Row(row)
            }, (row: BgmOverviewRow) => `${row.ordinal}-${row.poolName}-${row.trackName}-${row.volume}-${row.endOrdinal}`)
            Blank().height(4)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 16, right: 16, bottom: 16 })
        }
        .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top)
        .width('100%')
        .constraintSize({ maxHeight: '70%' })
      }
      .width('100%')
    }
  }

  @Builder
  private Row(row: BgmOverviewRow) {
    Column() {
      Row() {
        Text(this.rangeLabel(row)).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        AppGlyph({ name: 'profileExpandMore', glyphSize: 16, tint: this.themeColorTextTertiary })
          .margin({ left: 2 })
        Text(this.musicLabel(row))
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.End).margin({ left: 8 })
        Row() {
          AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextSecondary })
        }
        .width(36).height(36).borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onDelete(row.ordinal);
          if (this.editingOrdinal === row.ordinal) {
            this.editingOrdinal = -1;
          }
          this.refreshKey += 1;
          this.reload(true);
        })
        .accessibilityText(Strings.get('cast_bgm_scene_clear'))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.editingOrdinal = this.editingOrdinal === row.ordinal ? -1 : row.ordinal;
      })
      if (row.preview.length > 0) {
        Text(row.preview)
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').margin({ left: 8, top: 2 })
      }
      if (this.editingOrdinal !== row.ordinal) {
        this.VolumeRow(row)
      } else {
        this.Editor(row)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ right: 8 })
  }

  @Builder
  private VolumeRow(row: BgmOverviewRow) {
    Row() {
      Slider({ value: row.volume, min: 0, max: 1, step: 0.05, style: SliderStyle.OutSet })
        .selectedColor(this.themeColorAccent)
        .layoutWeight(1)
        .onChange((_value: number, mode: SliderChangeMode) => {
          // 只有松手（End）才提交，拖动中每像素写库会让配乐轨音量抖动。
          if (mode === SliderChangeMode.End) {
            this.commitVolume(row, _value);
          }
        })
      Text(`${Math.round(row.volume * 100)}%`)
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary)
        .margin({ left: 8 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /**
   * 展开后的池/曲目编辑 + 音量。
   * 候选列表与段首悬浮窗同源（`BgmSceneStore.sheetData`），所以这里另读一份。
   */
  @Builder
  private Editor(row: BgmOverviewRow) {
    BgmSceneRowEditor({
      bookUrl: this.book?.id ?? '',
      chapterIndex: this.chapterIndex,
      row: row,
      onSave: (poolName: string, trackName: string, volume: number) => {
        this.onUpdate(row.ordinal, poolName, trackName, volume);
        this.editingOrdinal = -1;
        this.refreshKey += 1;
        this.reload(true);
      },
      onCancel: () => { this.editingOrdinal = -1; }
    })
  }
}

/**
 * 一行的展开编辑器：池/曲目两个下拉 + 本段音量 + 确认/取消。
 * 上游是 `BgmSceneRowEditor`（`BgmSceneTableSheet.kt:268-355`），结构逐条照抄。
 */
@Component
struct BgmSceneRowEditor {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';

  @Prop bookUrl: string = '';
  @Prop chapterIndex: number = 0;
  @Prop row: BgmOverviewRow = {
    ordinal: 0, endOrdinal: 1, poolName: '', trackName: '', volume: 1, preview: ''
  };

  onSave: (poolName: string, trackName: string, volume: number) => void =
    (_poolName: string, _trackName: string, _volume: number) => {};
  onCancel: () => void = () => {};

  @State private pools: string[] = [];
  @State private tracks: string[] = [];
  @State private pool: string = '';
  @State private track: string = '';
  @State private volume: number = 1;
  /** 当前展开的字段：'' / 'pool' / 'track'。 */
  @State private expandedField: string = '';

  aboutToAppear(): void {
    this.pool = this.row.poolName;
    this.track = this.row.trackName;
    this.volume = this.row.volume;
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.bookUrl.length === 0) {
      return;
    }
    BgmSceneStore.sheetData(context, this.bookUrl, this.chapterIndex, this.row.ordinal)
      .then((data: BgmSheetData) => {
        this.pools = data.pools;
        this.tracks = data.tracks;
      })
      .catch((error: Error) => {
        console.error(`[BgmSceneRowEditor] 读取候选失败: ${error.message}`);
      });
  }

  private canCommit(): boolean {
    return this.pool.trim().length > 0 || this.track.trim().length > 0;
  }

  build() {
    Column({ space: 8 }) {
      this.FieldRow('pool', '背景音乐池', this.pool)
      if (this.expandedField === 'pool') {
        this.OptionList(this.pools, this.pool, true)
      }
      this.FieldRow('track', Strings.get('cast_bgm_track'), this.track)
      if (this.expandedField === 'track') {
        this.OptionList(this.tracks, this.track, false)
      }
      Row() {
        Text(Strings.get('cast_bgm_segment_volume')).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        Slider({ value: this.volume, min: 0, max: 1, step: 0.05, style: SliderStyle.OutSet })
          .selectedColor(this.themeColorAccent)
          .layoutWeight(1).margin({ left: 8 })
          .onChange((value: number) => { this.volume = value; })
        Text(`${Math.round(this.volume * 100)}%`)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).margin({ left: 8 })
      }
      .width('100%').alignItems(VerticalAlign.Center)
      Text(Strings.get('cast_bgm_segment_volume_hint'))
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).width('100%')
      Row() {
        Blank().layoutWeight(1)
        Text('取消')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .onClick(() => { this.onCancel(); })
        Blank().width(4)
        Text(Strings.get('dialog_confirm'))
          .fontSize(LABEL_MEDIUM_EMPHASIZED)
          .fontColor(this.canCommit() ? this.themeColorTextPrimary : this.themeColorTextTertiary)
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .backgroundColor(this.themeColorSurfacePrimary).borderRadius(18)
          .enabled(this.canCommit())
          .opacity(this.canCommit() ? 1 : 0.4)
          .onClick(() => {
            if (!this.canCommit()) {
              return;
            }
            this.onSave(this.pool.trim(), this.track.trim(), this.volume);
          })
      }
      .width('100%').alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 8, top: 4 })
  }

  @Builder
  private FieldRow(field: string, label: string, value: string) {
    Row() {
      Text(label).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      Text(value.length > 0 ? value : '未分配')
        .fontSize(LABEL_MEDIUM_EMPHASIZED)
        .fontColor(value.length > 0 ? this.themeColorAccent : this.themeColorTextTertiary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      AppGlyph({ name: 'profileExpandMore', glyphSize: 18, tint: this.themeColorTextTertiary })
        .margin({ left: 4 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(12)
    .onClick(() => {
      this.expandedField = this.expandedField === field ? '' : field;
    })
  }

  @Builder
  private OptionList(options: string[], selected: string, isPool: boolean) {
    Scroll() {
      Column() {
        if (options.length === 0) {
          Text('没有可选项')
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
            .width('100%').padding({ left: 12, right: 12, top: 8, bottom: 8 })
        }
        ForEach(options, (option: string) => {
          Row() {
            Text(option)
              .fontSize(LABEL_MEDIUM)
              .fontColor(option === selected ? this.themeColorAccent : this.themeColorTextPrimary)
              .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            if (option === selected) {
              AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
            }
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => {
            if (isPool) {
              // 换池后已指定的那首若不在新池里就清掉，避免「播不到」。
              if (this.track.length > 0 && option !== this.row.poolName) {
                this.track = '';
              }
              this.pool = option;
            } else {
              this.track = option;
            }
            this.expandedField = '';
          })
        }, (option: string) => `${isPool ? 'pool' : 'track'}-${option}`)
      }
      .width('100%').alignItems(HorizontalAlign.Start)
    }
    .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top)
    .width('100%')
    .constraintSize({ maxHeight: 180 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(12)
  }
}
