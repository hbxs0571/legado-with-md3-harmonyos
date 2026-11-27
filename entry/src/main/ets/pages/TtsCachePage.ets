import { AppTopBar } from '../components/TopBar';
import { AppTabRow } from '../components/AppTabRow';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { HttpTtsCacheFile, HttpTtsPlayer } from '../readaloud/HttpTtsPlayer';
import { AppLog, AppLogEntry } from '../lib/AppLog';
import { BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';

/**
 * 朗读缓存管理页，对应上游 ui/book/readaloud/cache/：
 *   - TtsCacheScreen.kt：顶栏「朗读缓存」+ 两个页签（缓存文件 / 操作日志）+ 缓存文件页的清除全部 FAB；
 *   - TtsCacheContract.kt：TtsCacheTab{Files,Logs}、TtsCacheFileUi(name,text,sizeBytes,lastModified)、
 *     TtsCacheLogEntry(timestamp,message,hasError,fullContent)；
 *   - TtsCacheViewModel.kt：loadCache 按 lastModified 倒序、loadLogs 用关键词表过滤 AppLog、
 *     formatSize 三档（B / KB / 一位小数 MB）。
 *
 * 本地差异（平台边界，非实现取舍）：
 *   - 上游缓存落在 `httpTTS/<md5>.mp3` 并另存 `tts_cache_index.json` 记录每个分片的原文；
 *     本地 HttpTtsPlayer 直接把音频写到 `cacheDir/legado_*.audio`，没有文字索引，
 *     因此文件行的标题退化为文件名（上游为分片文字，缺失时同样退化为「未知文本」）。
 */

const ROW_PADDING_H: number = 16;
const ROW_PADDING_V: number = 12;
const ROW_MIN_HEIGHT: number = 56;
const ROW_CORNER: number = 12;
const ROW_GAP: number = 4;
const ROW_ICON_SIZE: number = 20;
const FAB_SIZE: number = 56;

/** 上游 TtsCacheViewModel.kt:loadLogs 的关键词表，逐项照抄。 */
const LOG_KEYWORDS: string[] = ['TTS', '预合成', '预下载', '朗读', '听书', 'httpTTS', '朗读下载'];

@Component
export struct TtsCachePage {
  @StorageProp('themeColorSurfacePrimary') surfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') surfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') surfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') textSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') textTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') accent: string = '#3F5BD9';

  @State selectedTab: number = 0;
  @State files: HttpTtsCacheFile[] = [];
  @State logs: AppLogEntry[] = [];
  @State totalSizeBytes: number = 0;
  @State detailTitle: string = '';
  @State detailContent: string = '';
  @State showDetail: boolean = false;
  @State showClearAll: boolean = false;

  onBack: () => void = () => {};

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.files = HttpTtsPlayer.listCacheFiles(context);
    let total = 0;
    for (let index = 0; index < this.files.length; index++) {
      const file = this.files[index];
      if (file !== undefined) {
        total += file.sizeBytes;
      }
    }
    this.totalSizeBytes = total;
    this.logs = this.filterLogs(AppLog.getAll());
  }

  /** 上游 loadLogs 的关键词过滤：任一关键词命中 message 即保留。 */
  private filterLogs(entries: AppLogEntry[]): AppLogEntry[] {
    const result: AppLogEntry[] = [];
    for (let index = 0; index < entries.length; index++) {
      const entry = entries[index];
      if (entry === undefined) {
        continue;
      }
      let hit = false;
      for (let k = 0; k < LOG_KEYWORDS.length; k++) {
        const keyword = LOG_KEYWORDS[k];
        if (keyword !== undefined && entry.message.indexOf(keyword) >= 0) {
          hit = true;
          break;
        }
      }
      if (hit) {
        result.push(entry);
      }
    }
    return result;
  }

  /** 上游 TtsCacheViewModel.formatSize：<1KB 用 B、<1MB 用整 KB、否则一位小数 MB。 */
  private formatSize(bytes: number): string {
    if (bytes < 1024) {
      return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
      return `${Math.trunc(bytes / 1024)} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  /** 上游 SimpleDateFormat("MM-dd HH:mm") 的等价实现。 */
  private formatShortDate(timestamp: number): string {
    const date = new Date(timestamp);
    const month = `${date.getMonth() + 1}`.padStart(2, '0');
    const day = `${date.getDate()}`.padStart(2, '0');
    const hour = `${date.getHours()}`.padStart(2, '0');
    const minute = `${date.getMinutes()}`.padStart(2, '0');
    return `${month}-${day} ${hour}:${minute}`;
  }

  /** 上游 yyyy-MM-dd HH:mm:ss（详情面板里的创建时间）。 */
  private formatFullDate(timestamp: number): string {
    const date = new Date(timestamp);
    const year = `${date.getFullYear()}`;
    return `${year}-${this.formatShortDate(timestamp)}:${`${date.getSeconds()}`.padStart(2, '0')}`;
  }

  /**
   * 文件显示名。上游取 tts_cache_index.json 里的分片文字，缺失时用「未知文本」；
   * 本地没有文字索引，用去掉前缀与扩展名的文件名代替，避免整列都是同一句话。
   */
  private fileNameTitle(file: HttpTtsCacheFile): string {
    let name = file.name;
    if (name.startsWith('legado_preload_')) {
      name = name.substring('legado_preload_'.length);
    } else if (name.startsWith('legado_tts_')) {
      name = name.substring('legado_tts_'.length);
    } else if (name.startsWith('legado_catalog_')) {
      name = name.substring('legado_catalog_'.length);
    }
    const dot = name.lastIndexOf('.');
    if (dot > 0) {
      name = name.substring(0, dot);
    }
    return name.length > 0 ? name : '未知文本';
  }

  private showFileDetail(file: HttpTtsCacheFile): void {
    // 上游 detailContent 的字段顺序：分片文字 / 文件大小 / 创建时间 / 文件名。
    this.detailTitle = '缓存详情';
    this.detailContent = `分片文字:\n本地未保存分片文字索引\n\n文件大小: ${this.formatSize(file.sizeBytes)}`
      + `\n创建时间: ${this.formatFullDate(file.mtime)}\n文件名: ${file.name}`;
    this.showDetail = true;
  }

  private showLogDetail(entry: AppLogEntry): void {
    this.detailTitle = AppLog.formatTime(entry.timestamp);
    this.detailContent = entry.content();
    this.showDetail = true;
  }

  private clearAll(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    HttpTtsPlayer.getInstance().clearCache(context);
    this.reload();
    this.getUIContext().getPromptAction().showToast({ message: '缓存已清除' });
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.textPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText('返回')
    .onClick(() => this.onBack());
  }

  @Builder
  summaryRow(title: string, description: string) {
    Row() {
      Column() {
        Text(title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary).maxLines(1)
        Text(description).fontSize(LABEL_SMALL).fontColor(this.textTertiary).maxLines(1).margin({ top: 2 })
      }
      .layoutWeight(1).alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .constraintSize({ minHeight: ROW_MIN_HEIGHT })
    .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
    .backgroundColor(this.surfaceSecondary)
    .borderRadius(ROW_CORNER)
    .margin({ bottom: ROW_GAP })
  }

  @Builder
  filesPage() {
    List() {
      ListItem() {
        this.summaryRow('缓存总量', `${this.formatSize(this.totalSizeBytes)} · ${this.files.length} 个文件`)
      }
      if (this.files.length === 0) {
        ListItem() {
          this.summaryRow('暂无缓存音频', '朗读过程中会自动缓存音频到这里')
        }
      }
      ForEach(this.files, (file: HttpTtsCacheFile) => {
        ListItem() {
          Row() {
            Column() {
              Text(this.fileNameTitle(file)).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`${this.formatSize(file.sizeBytes)} · ${this.formatShortDate(file.mtime)}`)
                .fontSize(LABEL_SMALL).fontColor(this.textTertiary).maxLines(1).margin({ top: 2 })
            }
            .layoutWeight(1).alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .constraintSize({ minHeight: ROW_MIN_HEIGHT })
          .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
          .backgroundColor(this.surfaceSecondary)
          .borderRadius(ROW_CORNER)
          .margin({ bottom: ROW_GAP })
          .onClick(() => this.showFileDetail(file))
        }
      }, (file: HttpTtsCacheFile) => file.name)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8 })
    .scrollBar(BarState.Off);
  }

  @Builder
  logsPage() {
    List() {
      if (this.logs.length === 0) {
        ListItem() {
          this.summaryRow('暂无朗读日志', '朗读合成和预下载的日志会显示在这里')
        }
      }
      ForEach(this.logs, (entry: AppLogEntry) => {
        ListItem() {
          Row() {
            Column() {
              Text(AppLog.formatTime(entry.timestamp)).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary).maxLines(1)
              Text(entry.message).fontSize(LABEL_SMALL).fontColor(this.textTertiary).maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 })
            }
            .layoutWeight(1).alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .constraintSize({ minHeight: ROW_MIN_HEIGHT })
          .padding({ left: ROW_PADDING_H, right: ROW_PADDING_H, top: ROW_PADDING_V, bottom: ROW_PADDING_V })
          .backgroundColor(this.surfaceSecondary)
          .borderRadius(ROW_CORNER)
          .margin({ bottom: ROW_GAP })
          .onClick(() => this.showLogDetail(entry))
        }
      }, (entry: AppLogEntry, index: number) => `${entry.timestamp}-${index}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8 })
    .scrollBar(BarState.Off);
  }

  @Builder
  fabButton() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'deleteSweep', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(FAB_SIZE).height(FAB_SIZE).borderRadius(16)
    .backgroundColor(this.accent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .accessibilityText('全部清除')
    .onClick(() => {
      this.showClearAll = true;
    });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: '朗读缓存',
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot() }
        })
        AppTabRow({
          titles: ['缓存文件', '操作日志'],
          selectedIndex: this.selectedTab,
          onSelect: (index: number) => {
            this.selectedTab = index;
          }
        })
        if (this.selectedTab === 0) {
          this.filesPage()
        } else {
          this.logsPage()
        }
      }
      .width('100%').height('100%').backgroundColor(this.surfacePrimary);

      // 上游 FAB 只在「缓存文件」页且非空时出现（TtsCacheScreen.kt 的 floatingActionButton）。
      if (this.selectedTab === 0 && this.files.length > 0) {
        Column() {
          this.fabButton()
        }.margin({ right: 16, bottom: 24 });
      }

      if (this.showDetail) {
        AppAlertDialog({
          title: this.detailTitle,
          text: this.detailContent,
          confirmText: '关闭',
          onConfirm: () => {
            this.showDetail = false;
          }
        });
      }

      if (this.showClearAll) {
        AppAlertDialog({
          title: '清除全部朗读缓存',
          text: '确定删除全部朗读缓存文件？',
          confirmText: '删除',
          dismissText: '取消',
          onConfirm: () => {
            this.showClearAll = false;
            this.clearAll();
          },
          onDismiss: () => {
            this.showClearAll = false;
          }
        });
      }
    }
    .width('100%').height('100%');
  }
}
