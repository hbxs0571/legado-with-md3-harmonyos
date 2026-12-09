import { AppTopBar } from '../components/TopBar';
import { AppTabRow } from '../components/AppTabRow';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import {
  TtsCacheEffect,
  TtsCacheFileUi,
  TtsCacheIntent,
  TtsCacheTab,
  TtsCacheUiState,
  TtsLogEntryUi,
  emptyTtsCacheUiState,
  ttsCacheIntentClearAll,
  ttsCacheIntentDeleteFile,
  ttsCacheIntentDismissDetail,
  ttsCacheIntentDismissDialog,
  ttsCacheIntentLoadCache,
  ttsCacheIntentLoadLogs,
  ttsCacheIntentSelectTab,
  ttsCacheIntentShowClearAllDialog,
  ttsCacheIntentShowFileDetail,
  ttsCacheIntentShowLogDetail
} from '../domain/contract/TtsCacheContract';
import { TtsCacheViewModel } from '../viewmodel/TtsCacheViewModel';
import { LABEL_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/**
 * 朗读缓存管理页，对应上游 `ui/book/readaloud/cache/TtsCacheScreen.kt`（200 行）。
 *
 * 页面只做两件事：把用户动作翻成 Intent、把 `uiState` 画出来。
 * 所有读盘、删文件、清索引、格式化都在 `viewmodel/TtsCacheViewModel.ets`。
 *
 * 与上游逐条对齐：
 * 1. 顶栏「朗读缓存」+ 底部两个页签（缓存文件 / 操作日志），`isScrollable = false`。
 * 2. FAB「清除所有」只在「缓存文件」页且清单非空时出现。
 * 3. 文件页首行「缓存总量」+ `<大小> · <N> 个文件>`；空态文案两条。
 * 4. 文件行标题取索引里的分片文字，缺失时「未知文本」；描述 `<大小> · <MM-dd HH:mm>`。
 * 5. 日志页空态两条；日志行标题 `<MM-dd HH:mm>`、描述是 message。
 * 6. 清空确认框标题「清除全部朗读缓存」、正文「是否确认删除?」。
 * 7. 详情浮层用 AppAlertDialog 承载（上游 `LogDetailSheet` 就是 `AppAlertDialog` + 可滚动正文）。
 */

const ROW_PADDING_H: number = 16;
const ROW_PADDING_V: number = 12;
const ROW_MIN_HEIGHT: number = 56;
const ROW_CORNER: number = 12;
const ROW_GAP: number = 4;
const FAB_SIZE: number = 56;

@Component
export struct TtsCachePage {
  @StorageProp('themeColorSurfacePrimary') surfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') surfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') textPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') textTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') accent: string = '#3F5BD9';

  @State uiState: TtsCacheUiState = emptyTtsCacheUiState();

  onBack: () => void = () => {};
  /** 吐司回调：宿主统一弹（与其它页面同一口径）。 */
  onToast: (message: string) => void = () => {};

  private model: TtsCacheViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: TtsCacheViewModel = new TtsCacheViewModel();
    this.model = model;
    model.bindStateSink((state: TtsCacheUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: TtsCacheEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: TtsCacheIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  private handleEffect(effect: TtsCacheEffect): void {
    if (effect.kind === 'ShowToast') {
      this.onToast(effect.message);
    }
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.textPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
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
        this.summaryRow(Strings.get('tts_cache_total'),
          `${TtsCacheViewModel.formatSize(this.uiState.totalSizeBytes)} · `
            + `${this.uiState.files.length} 个文件`)
      }
      if (this.uiState.files.length === 0 && !this.uiState.loading) {
        ListItem() {
          this.summaryRow(Strings.get('tts_cache_empty'), Strings.get('tts_cache_empty_summary'))
        }
      }
      ForEach(this.uiState.files, (file: TtsCacheFileUi) => {
        ListItem() {
          Row() {
            Column() {
              Text(file.text.length > 0 ? file.text : Strings.get('tts_cache_unknown_text'))
                .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`${TtsCacheViewModel.formatSize(file.sizeBytes)} · `
                + `${TtsCacheViewModel.formatShortDate(file.lastModified)}`)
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
          .onClick(() => {
            this.dispatch(ttsCacheIntentShowFileDetail(file.name, file.text, file.sizeBytes,
              file.lastModified));
          })
        }
      }, (file: TtsCacheFileUi) => file.name)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 12, right: 12, top: 8 })
    .scrollBar(BarState.Off);
  }

  @Builder
  logsPage() {
    List() {
      if (this.uiState.logs.length === 0) {
        ListItem() {
          this.summaryRow(Strings.get('tts_cache_logs_empty'), Strings.get('tts_cache_logs_empty_summary'))
        }
      }
      ForEach(this.uiState.logs, (entry: TtsLogEntryUi) => {
        ListItem() {
          Row() {
            Column() {
              Text(TtsCacheViewModel.formatShortDate(entry.timestamp))
                .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.textPrimary).maxLines(1)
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
          .onClick(() => {
            this.dispatch(ttsCacheIntentShowLogDetail(entry.timestamp, entry.fullContent));
          })
        }
      }, (entry: TtsLogEntryUi, index: number) => `${entry.timestamp}-${index}`)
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
    .accessibilityText(Strings.get('clear_all'))
    .onClick(() => {
      this.dispatch(ttsCacheIntentShowClearAllDialog());
    });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: Strings.get('tts_cache_manage'),
          hasNavigation: true,
          collapsed: true,
          navigationIcon: () => { this.navigationSlot() }
        })
        AppTabRow({
          titles: [Strings.get('tts_cache_tab_files'), Strings.get('tts_cache_tab_logs')],
          selectedIndex: this.uiState.selectedTab,
          onSelect: (index: number) => {
            this.dispatch(ttsCacheIntentSelectTab(index === 1 ? TtsCacheTab.LOGS : TtsCacheTab.FILES));
          }
        })
        if (this.uiState.selectedTab === TtsCacheTab.FILES) {
          this.filesPage()
        } else {
          this.logsPage()
        }
      }
      .width('100%').height('100%').backgroundColor(this.surfacePrimary);

      // 上游 `if (state.selectedTab == TtsCacheTab.Files && state.files.isNotEmpty())`。
      if (this.uiState.selectedTab === TtsCacheTab.FILES && this.uiState.files.length > 0) {
        Column() {
          this.fabButton()
        }.margin({ right: 16, bottom: 24 });
      }

      if (this.uiState.showDetail) {
        AppAlertDialog({
          title: this.uiState.detailTitle,
          text: this.uiState.detailContent,
          confirmText: Strings.get('dialog_confirm'),
          onConfirm: () => {
            this.dispatch(ttsCacheIntentDismissDetail());
          }
        });
      }

      if (this.uiState.activeDialog !== undefined
        && this.uiState.activeDialog.kind === 'ClearAll') {
        AppAlertDialog({
          title: Strings.get('clear_all_tts_cache'),
          text: Strings.get('sure_del'),
          confirmText: '删除',
          dismissText: '取消',
          onConfirm: () => {
            this.dispatch(ttsCacheIntentClearAll());
          },
          onDismiss: () => {
            this.dispatch(ttsCacheIntentDismissDialog());
          }
        });
      }
    }
    .width('100%').height('100%');
  }
}
