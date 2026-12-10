/*
 * 阅读页「编辑内容」弹层。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：原本是 build 内联的
 * 63 行视图 + 5 个 @State（`contentEditVisible` / `contentEditTitle` /
 * `contentEditBody` / `contentEditBodyOnly` / `contentEditHiddenSpans`）
 * + 2 个方法（`openContentEditor` / `setContentEditBodyOnly`）。
 *
 * 上游对应物：`ui/book/read/sheet/ContentEditSheet.kt` 与
 * `ui/book/read/ReadContentEditDelegate`——打开时扫一次非正文片段
 * （`<img>`、`<usehtml>` 整段、`[newpage]`），折叠开关与保存时的插回复用
 * 同一份扫描结果（`ReadContentEditDelegate.adopt()` 也是打开时扫一次）。
 */

import { Strings } from '../lib/Strings';
import { HiddenSpan, scanHiddenSpans, toBodyOnly, toRawText } from '../reader/core/source/ReaderBodyOnlyFilter';
import { UiSwitchControl } from './UiSwitchControl';
import { LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_SMALL, TITLE_LARGE } from './typography/TypographyTokens';

@Component
export struct ReaderContentEditSheet {
  /** 打开时带入的章节标题。 */
  @Prop initialTitle: string = '';
  /** 打开时带入的章节正文原文。 */
  @Prop initialContent: string = '';
  /** 是否启用「特殊样式适配」；决定扫描哪些非正文片段。 */
  @Prop adaptSpecialStyle: boolean = true;
  /** 保存：把标题与正文交回页面落库。 */
  onSave: (title: string, body: string) => void = (_title: string, _body: string) => {};
  /** 关闭（取消/点遮罩）。 */
  onDismiss: () => void = () => {};

  /** 标题编辑值。 */
  @State editTitle: string = '';
  /** 正文编辑值（可能是折叠态）。 */
  @State editBody: string = '';
  /** 「仅正文」开关。 */
  @State bodyOnly: boolean = false;
  /** 打开时扫出的非正文片段，折叠与插回都靠它。 */
  private hiddenSpans: HiddenSpan[] = [];

  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#E6E6E6';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#B0B0B0';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#8A8A8A';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#1F1F1F';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#242424';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#2A2A2A';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#B9C6FF';

  /**
   * 打开时按当前 `adaptSpecialStyle` 扫一遍非正文片段。
   * 弹层由页面的 `if (this.contentEditVisible)` 条件挂载，每次打开都是新实例，
   * 所以这里同步一次即可（`@Watch` 首挂不触发，不能只靠它）。
   */
  aboutToAppear(): void {
    this.resetFromPage();
  }

  private resetFromPage(): void {
    this.editTitle = this.initialTitle;
    this.editBody = this.initialContent;
    this.hiddenSpans = scanHiddenSpans(this.initialContent, this.adaptSpecialStyle);
    this.bodyOnly = false;
  }

  /** 切换「仅正文」：只改编辑框显示的文字，不动保存时的还原依据。 */
  private setBodyOnly(enabled: boolean): void {
    if (enabled === this.bodyOnly) {
      return;
    }
    if (enabled) {
      this.editBody = toBodyOnly(this.editBody, this.hiddenSpans);
    } else {
      this.editBody = toRawText(this.editBody, this.hiddenSpans);
    }
    this.bodyOnly = enabled;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 遮罩用 M3 的 scrim 口径 Black α0.32（0x52），原来是 0x99 = 60%，比上游深一倍。
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => this.onDismiss())
      Column() {
        Row() {
          Text(Strings.get('edit_content')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          Blank()
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 14 })
        // 「仅正文」开关：把 <img>/<usehtml>/[newpage] 折叠成〔图片1〕这类占位，
        // 对齐上游 ReadContentEditDelegate 的 bodyOnly 开关（ReaderBodyOnlyFilter）。
        Row() {
          Column() {
            Text('仅正文').fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextPrimary)
            Text('折叠图片、富文本与分页标记，避免误删源码')
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          // 上游这处是 RoundDropdownMenuItem（ContentEditSheet.kt:125-132）里的开关项，
          // 本地保留「行内开关」的形态，只把 Toggle 换成与全仓一致的 UiSwitchControl。
          UiSwitchControl({
            checked: this.bodyOnly,
            onChange: (isOn: boolean) => this.setBodyOnly(isOn)
          })
        }
        .width('100%').padding({ top: 4, bottom: 10 })
        TextInput({ text: this.editTitle, placeholder: Strings.get('manga_check_chapter_name') })
          .width('100%').height(48).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(10).padding({ left: 12, right: 12 })
          .onChange((value: string) => this.editTitle = value)
        TextArea({ text: this.editBody, placeholder: '章节正文' })
          .width('100%').layoutWeight(1).margin({ top: 10 })
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).backgroundColor(this.themeColorSurfaceTertiary)
          .borderRadius(10).padding(12)
          .onChange((value: string) => this.editBody = value)
        Row() {
          Text(Strings.get('content_edit_reset')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextSecondary).layoutWeight(1).textAlign(TextAlign.Center)
            .onClick(() => {
              // 还原也回到「折叠态」：与刚打开弹层时看到的一致，
              // 用户点还原后再关掉「仅正文」仍能拿回完整正文。
              this.editTitle = this.initialTitle;
              this.editBody = this.bodyOnly
                ? toBodyOnly(this.initialContent, this.hiddenSpans) : this.initialContent;
            })
          // 保存按钮：底=primary、字=onPrimary；本地没有 OnPrimary 键，用 surfacePrimary 近似。
          Text('保存').fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary).textAlign(TextAlign.Center)
            .width(84).padding({ top: 10, bottom: 10 }).backgroundColor(this.themeColorAccent).borderRadius(18)
            .onClick(() => {
              // 折叠态保存：按占位标记把原始片段插回，图片/富文本/分页标记不会丢。
              const savedBody = this.bodyOnly
                ? toRawText(this.editBody, this.hiddenSpans) : this.editBody;
              this.onSave(this.editTitle, savedBody);
            })
        }.width('100%').padding({ top: 14 })
      }
      .width('92%').height('76%').padding(18).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(22)
      .onClick(() => {})
    }.width('100%').height('100%')
  }
}
