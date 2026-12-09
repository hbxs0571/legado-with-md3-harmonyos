/**
 * RSS 订阅源批量导入确认面板。
 *
 * 上游 `ui/widget/components/importComponents/ImportComponents.kt`（431 行）的
 * `BatchImportDialog<T>` 是泛型组件；ArkTS 的 struct 不支持泛型参数，所以本地按数据类型
 * 各出一份：`ImportRulesPanel` 服务六个 `Import*ViewModel`（`ImportRulesUiState`），
 * 本文件服务订阅源管理页（`BaseImportUiState<RssSource>`）。两者的视觉、文案、三态判定
 * 与上游同一份 `BatchImportDialog`，不各写一套样式。
 *
 * 三态对齐上游：
 *   - `Loading` → `AppAlertDialog(title = R.string.loading, content = 进度圈)`；
 *   - `Error`   → `AppAlertDialog(title = R.string.error, content = 错误文案)`，确定即关闭；
 *   - `Success` → 半模态列表：标题「已选 n / m」、导入按钮、全选/全不选、逐条状态字。
 */
import { AppGlyph } from './AppGlyph';
import { BODY_MEDIUM, LABEL_MEDIUM, TITLE_LARGE, TITLE_SMALL } from './typography/TypographyTokens';
import { BaseImportUiState, ImportItemWrapper, ImportStatus } from '../domain/contract/UiStateBasics';
import { RssSource } from '../model/RssSource';
import { Strings } from '../lib/Strings';

/** 上游 `ImportStatus` 的三态文案（`ImportRssSourceDialog.SourcesAdapter`）。 */
function importStatusLabel(status: ImportStatus): string {
  if (status === ImportStatus.New) {
    return Strings.get('import_status_new');
  }
  if (status === ImportStatus.Update) {
    return '更新';
  }
  if (status === ImportStatus.Existing) {
    return Strings.get('import_status_existing');
  }
  return '错误';
}

@Component
export struct RssSourceImportPanel {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';

  /** 上游 `BatchImportDialog.title`。 */
  @Prop title: string = '';
  /** 上游 `importState`。 */
  @Prop state: BaseImportUiState<RssSource> = {
    kind: 'Idle',
    msg: '',
    source: '',
    items: [],
    version: 0,
    keepOriginalName: false,
    keepOriginalGroup: false,
    keepOriginalEnable: false,
    customGroup: undefined,
    isAddGroup: false
  };

  /** 逐条勾选/取消（上游 `onToggleItem`）。 */
  onToggleItem: (index: number) => void = (_index: number) => {};
  /** 全选/全不选（上游 `onToggleAll`）。 */
  onToggleAll: (selected: boolean) => void = (_selected: boolean) => {};
  /** 确认导入（上游 `onConfirm`）。 */
  onConfirm: () => void = () => {};
  /** 关闭面板（上游 `onDismissRequest`）。 */
  onDismiss: () => void = () => {};

  private selectedCount(): number {
    let count: number = 0;
    for (let index = 0; index < this.state.items.length; index++) {
      if (this.state.items[index].isSelected) {
        count++;
      }
    }
    return count;
  }

  private allSelected(): boolean {
    if (this.state.items.length === 0) {
      return false;
    }
    for (let index = 0; index < this.state.items.length; index++) {
      if (!this.state.items[index].isSelected) {
        return false;
      }
    }
    return true;
  }

  private sheetTitle(): string {
    const count: number = this.selectedCount();
    if (count > 0) {
      return `已选 ${count} / ${this.state.items.length}`;
    }
    return this.title;
  }

  build() {
    if (this.state.kind === 'Loading') {
      Column() {
        Text('加载中…').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
        LoadingProgress().width(48).height(48).color(this.themeColorAccent).margin({ top: 16 })
      }
      .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
    } else if (this.state.kind === 'Error') {
      Column() {
        Text('错误').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
        Text(this.state.msg)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
          .margin({ top: 12 }).maxLines(6).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Strings.get('dialog_confirm'))
          .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).margin({ top: 20 })
          .padding({ left: 20, right: 20, top: 8, bottom: 8 })
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
          .onClick(() => { this.onDismiss(); })
      }
      .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      .padding({ left: 24, right: 24 })
    } else {
      this.successContent()
    }
  }

  @Builder
  private successContent() {
    Column() {
      Row() {
        Text(this.sheetTitle())
          .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.selectedCount() > 0) {
          Row({ space: 6 }) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
            Text('导入').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
          }
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
          .accessibilityText(Strings.get('import_str'))
          .onClick(() => { this.onConfirm(); })
        }
      }
      .width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })

      Row() {
        Text(this.allSelected() ? '全不选' : Strings.get('select_all'))
          .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
          .onClick(() => { this.onToggleAll(!this.allSelected()); })
      }
      .width('100%').padding({ left: 18, right: 18, bottom: 8 })

      List({ space: 8 }) {
        ForEach(this.state.items, (item: ImportItemWrapper<RssSource>, index: number) => {
          ListItem() {
            Row() {
              AppGlyph({
                name: item.isSelected ? 'profileCheck' : 'profileClose',
                glyphSize: 20,
                tint: item.isSelected ? this.themeColorAccent : this.themeColorTextTertiary
              }).margin({ right: 12 })
              Column() {
                Text(item.data.sourceName)
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (item.data.sourceUrl.length > 0) {
                  Text(item.data.sourceUrl)
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              // 上游 `tvSourceState`：「新增 / 更新 / 已有」。
              Text(importStatusLabel(item.status))
                .fontSize(LABEL_MEDIUM)
                .fontColor(item.status === ImportStatus.Existing ? this.themeColorTextTertiary : this.themeColorAccent)
            }
            .width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
            .onClick(() => { this.onToggleItem(index); })
          }
        }, (item: ImportItemWrapper<RssSource>, index: number) =>
          `rss_import_${index}_${item.data.sourceUrl}_${item.isSelected ? 1 : 0}_${item.status}`)
      }
      .width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, bottom: 16 })
    }
    .width('100%').height('100%')
  }
}
