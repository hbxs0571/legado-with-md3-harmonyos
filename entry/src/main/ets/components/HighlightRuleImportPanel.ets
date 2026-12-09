/**
 * 阅读高亮规则批量导入确认面板。
 *
 * 上游 `sheet/HighlightRuleConfigSheet.kt:120-178` 里的 `BatchImportDialog` 是泛型组件
 * （`ui/widget/components/importComponents/ImportComponents.kt`）；ArkTS 的 struct 不支持泛型
 * 参数，所以本地按数据类型各出一份：`ImportRulesPanel`（书源等六类）、`RssSourceImportPanel`
 * （订阅源）、本文件（阅读高亮规则）。三份的视觉、文案、三态判定与上游同一份
 * `BatchImportDialog`，不各写一套样式。
 *
 * 与 `RssSourceImportPanel` 的差异只有两条，都来自上游高亮规则那一侧的行内容：
 *   - 标题取 `name.ifBlank { displayPattern() }`（名字空时退化成正则本身）；
 *   - 副标题取 `pattern.takeIf { it.isNotBlank() }`（正则为空则不画第二行）。
 *
 * 预设面板与导入面板共用本组件：上游按 `state.presetImport` 切换标题
 * （`highlight_rule_presets` / `highlight_rule_config`），标题由调用方传入。
 */
import { AppGlyph } from './AppGlyph';
import { BODY_MEDIUM, LABEL_MEDIUM, TITLE_LARGE, TITLE_SMALL } from './typography/TypographyTokens';
import { BaseImportUiState, ImportItemWrapper, ImportStatus } from '../domain/contract/UiStateBasics';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { Strings } from '../lib/Strings';

/** 上游 `ImportStatus` 的四态文案（`ImportComponents.kt` 的 `BatchImportDialog`）。 */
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

/** 上游 `rule.name.ifBlank { rule.displayPattern() }`，而 `displayPattern()` 是 `pattern.ifBlank { ".*" }`。 */
function ruleTitle(rule: ReaderHighlightRule): string {
  const name = rule.name.trim();
  if (name.length > 0) {
    return name;
  }
  const pattern = rule.pattern.trim();
  return pattern.length > 0 ? pattern : '.*';
}

@Component
export struct HighlightRuleImportPanel {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';

  /** 上游 `BatchImportDialog.title`。 */
  @Prop title: string = '';
  /** 上游 `importState`。 */
  @Prop state: BaseImportUiState<ReaderHighlightRule> = {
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
        ForEach(this.state.items, (item: ImportItemWrapper<ReaderHighlightRule>, index: number) => {
          ListItem() {
            Row() {
              AppGlyph({
                name: item.isSelected ? 'profileCheck' : 'profileClose',
                glyphSize: 20,
                tint: item.isSelected ? this.themeColorAccent : this.themeColorTextTertiary
              }).margin({ right: 12 })
              Column() {
                Text(ruleTitle(item.data))
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (item.data.pattern.length > 0) {
                  Text(item.data.pattern)
                    .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              // 上游 `BatchImportDialog` 的右侧状态字：「新增 / 更新 / 已有」。
              Text(importStatusLabel(item.status))
                .fontSize(LABEL_MEDIUM)
                .fontColor(item.status === ImportStatus.Existing ? this.themeColorTextTertiary : this.themeColorAccent)
            }
            .width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
            .onClick(() => { this.onToggleItem(index); })
          }
        }, (item: ImportItemWrapper<ReaderHighlightRule>, index: number) =>
          `hr_import_${index}_${item.data.id}_${item.isSelected ? 1 : 0}_${item.status}_${this.state.version}`)
      }
      .width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, bottom: 16 })
    }
    .width('100%').height('100%')
  }
}
