/**
 * 批量导入确认面板。
 *
 * 逐项对齐上游 `ui/widget/components/importComponents/ImportComponents.kt`（431 行）的
 * `BatchImportDialog` Success 分支（`:118-210`）：
 *   - 半模态，高度上限 屏高 * 0.8；
 *   - 标题：有勾选时 `stringResource(R.string.select_count, selected, total)`（「已选 n / m」），
 *     否则用调用方给的 `title`；
 *   - 起始动作：`MediumTonalButton(onToggleAll(!allSelected), Icons.Default.SelectAll,
 *     R.string.select_all / deselect_all)`；
 *   - 结束动作：`selectedCount > 0` 时 `MediumTonalButton(onConfirm(选中数据),
 *     Icons.Default.FileDownload, R.string.import_action)`；
 *   - 列表项：勾选图标 + 主标题 + 副标题 + 「新增 / 已有」状态字（`ImportItemRow`）。
 *
 * 本地把「五个容器各自的意图分发」留在调用方：面板只发 `ImportRulesIntent`，
 * 与 `ImportRulesContract` 的共享契约一致，五个容器共用同一份面板。
 *
 * 为什么不做成 `openCustomDialog`：上游 Success 分支是 `AppModalBottomSheet`（半模态），
 * 列表可能很长；本地 `bindSheet` 直接承载，`SheetSize.LARGE` 与上游 0.8 屏高同量级。
 */
import { AppGlyph } from './AppGlyph';
import { ImportCandidate, ImportRulesIntent, ImportRulesUiState, importRulesIntentCancel,
  importRulesIntentConfirm, importRulesIntentToggle, importRulesIntentToggleAll,
  importRulesSelectedCount, importRulesIsSelectAll } from '../domain/contract/ImportRulesContract';
import { ImportStatus } from '../domain/contract/UiStateBasics';
import { BODY_MEDIUM, LABEL_MEDIUM, TITLE_LARGE, TITLE_SMALL } from './typography/TypographyTokens';
import { Strings } from '../lib/Strings';

@Component
export struct ImportRulesPanel {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#5F74B8';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';

  /** 上游 `BatchImportDialog.title`。 */
  @Prop title: string = '';
  /** 上游 `importState`（Success 分支才画面板，由调用方判断）。 */
  @Prop state: ImportRulesUiState = {
    candidates: [], selected: [], loading: false, errorMessage: '', successCount: 0, finished: false
  };

  onIntent: (intent: ImportRulesIntent) => void = (_intent: ImportRulesIntent) => {};

  private selectedCount(): number {
    return importRulesSelectedCount(this.state.selected);
  }

  private allSelected(): boolean {
    return importRulesIsSelectAll(this.state.selected);
  }

  private sheetTitle(): string {
    const count: number = this.selectedCount();
    if (count > 0) {
      // 上游 `stringResource(R.string.select_count, selectedCount, allSources.size)`。
      return `已选 ${count} / ${this.state.candidates.length}`;
    }
    return this.title;
  }

  /**
   * 上游 `ImportComponents.kt:361-367` 的四态文案；未传 status 的二态容器回退到「新增 / 已有」。
   */
  private statusLabel(item: ImportCandidate): string {
    if (item.status === undefined) {
      // 五个二态容器沿用原「新增 / 已有」文案，保持既有显示不变。
      return item.exists ? '已有' : Strings.get('import_status_new');
    }
    if (item.status === ImportStatus.New) {
      return Strings.get('import_status_new');
    }
    if (item.status === ImportStatus.Update) {
      return Strings.get('import_status_update');
    }
    if (item.status === ImportStatus.Existing) {
      return Strings.get('import_status_existing');
    }
    return Strings.get('import_status_error');
  }

  /** 上游 `ImportComponents.kt:368-373`：新增 primary / 更新 secondary / 错误 error / 其余 outline。 */
  private statusColor(item: ImportCandidate): string {
    if (item.status === undefined) {
      // 五个二态容器沿用原色：已有 tertiary / 新增 accent。
      return item.exists ? this.themeColorTextTertiary : this.themeColorAccent;
    }
    if (item.status === ImportStatus.New) {
      return this.themeColorAccent;
    }
    if (item.status === ImportStatus.Update) {
      return this.themeColorSecondary;
    }
    if (item.status === ImportStatus.Error) {
      return this.themeColorError;
    }
    return this.themeColorOutline;
  }

  build() {
    // 上游 `BatchImportDialog` 三态：Loading / Error / Success。原实现只画了 Success，
    // 导入失败时面板会停在「全不选 + 空列表」上，用户看不出发生了什么。
    if (this.state.loading) {
      // 上游 `AppAlertDialog(data = Loading, title = R.string.loading, content = AppCircularProgressIndicator)`。
      Column() {
        Text('加载中…').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
        LoadingProgress().width(48).height(48).color(this.themeColorAccent).margin({ top: 16 })
      }
      .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
    } else if (this.state.errorMessage.length > 0) {
      // 上游 `AppAlertDialog(data = Error, title = R.string.error, content = AppText(error.msg))`，
      // 确认按钮直接把弹层关掉（`onConfirm = onDismissRequest`）。
      Column() {
        Text('错误').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
        Text(this.state.errorMessage)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
          .margin({ top: 12 }).maxLines(6).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Strings.get('dialog_confirm'))
          .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).margin({ top: 20 })
          .padding({ left: 20, right: 20, top: 8, bottom: 8 })
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
          .onClick(() => { this.onIntent(importRulesIntentCancel()); })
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
      // 标题行 + 结束动作（上游 `endAction`）。
      Row() {
        Text(this.sheetTitle())
          .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.selectedCount() > 0) {
          // 上游 `MediumTonalButton(..., Icons.Default.FileDownload, R.string.import_action)`。
          Row({ space: 6 }) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
            Text('导入').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
          }
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
          .accessibilityText(Strings.get('import_str'))
          .onClick(() => { this.onIntent(importRulesIntentConfirm()); })
        }
      }
      .width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })

      // 起始动作：全选 / 取消全选（上游 `startAction`）。
      Row() {
        Text(this.allSelected() ? '全不选' : Strings.get('select_all'))
          .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
          .onClick(() => { this.onIntent(importRulesIntentToggleAll()); })
      }
      .width('100%').padding({ left: 18, right: 18, bottom: 8 })

      List({ space: 8 }) {
        ForEach(this.state.candidates, (item: ImportCandidate, index: number) => {
          ListItem() {
            Row() {
              AppGlyph({
                name: this.state.selected[index] ? 'profileCheck' : 'profileClose',
                glyphSize: 20,
                tint: this.state.selected[index] ? this.themeColorAccent : this.themeColorTextTertiary
              }).margin({ right: 12 })
              Column() {
                Text(item.title)
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (item.subtitle.length > 0) {
                  Text(item.subtitle)
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              // 上游 `ImportItemRow` 的状态字：四态「新增 / 更新 / 已有 / 错误」。
              Text(this.statusLabel(item))
                .fontSize(LABEL_MEDIUM)
                .fontColor(this.statusColor(item))
            }
            .width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
            .onClick(() => { this.onIntent(importRulesIntentToggle(index)); })
          }
        }, (item: ImportCandidate, index: number) =>
          `import_rule_${index}_${item.key}_${this.state.selected[index] ? 1 : 0}`)
      }
      .width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, bottom: 16 })
    }
    .width('100%').height('100%')
  }
}
