/*
 * 阅读页「设置字符集」对话框。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：原本是 ReaderPage 的
 * 3 个 @State（`charsetDialogVisible` / `charsetOptionsExpanded` / `charsetInput`）
 * + 55 行 build 内联视图，与页面其余部分只有「打开」与「确定」两个交互点。
 *
 * 上游对应物：`ui/book/read/sheet/CharsetConfigSheet.kt`
 * —— `AppAlertDialog` + `AppTextField`（trailingIcon 是 `SmallPlainButton` 切下拉）
 * + `RoundDropdownMenu`（`charsetEntries.forEach`，`isSelected = charset == entry`），
 * 确认时 `ReadBook.setCharset(charset)`，初值 `ReadBook.book?.charset ?: "UTF-8"`。
 */

import { Strings } from '../lib/Strings';
import { HEADLINE_MEDIUM, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, TITLE_LARGE, TITLE_SMALL } from './typography/TypographyTokens';

/** 上游 `CharsetConfigSheet.kt` 的候选字符集（与本地 READER_CHARSETS 同一份）。 */
const READER_CHARSETS: string[] = ['UTF-8', 'GB2312', 'GB18030', 'GBK', 'Unicode', 'UTF-16', 'UTF-16LE', 'UTF-16BE', 'ASCII'];

@Component
export struct ReaderCharsetDialog {
  /** 打开时带入的当前字符集（上游 `ReadBook.book?.charset ?: "UTF-8"`）。 */
  @Prop @Watch('onInitialChanged') initialCharset: string = 'UTF-8';
  /** 确定：把选中的字符集交回页面（上游 `ReadBook.setCharset(charset)`）。 */
  onConfirm: (charset: string) => void = (_charset: string) => {};
  /** 取消/点遮罩关闭。 */
  onDismiss: () => void = () => {};

  /** 输入框里的字符集，默认取当前值。 */
  @State input: string = 'UTF-8';
  /** 下拉候选是否展开。 */
  @State optionsExpanded: boolean = false;

  // 主题色（@StorageProp 全局注入，子组件直接取，不经 @Prop 传参）。
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#E6E6E6';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#8A8A8A';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#2A2A2A';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#242424';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#B9C6FF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /**
   * 挂载时取页面带入的当前值。`@Watch` 只在后续变化时触发、初始挂载不触发，
   * 所以首次打开必须在这里同步一次，否则输入框会停在默认的 'UTF-8'。
   */
  aboutToAppear(): void {
    this.input = this.initialCharset;
    this.optionsExpanded = false;
  }

  /** 已打开时再次进入：从页面当前值重新起步（上游每次组合都读 `ReadBook.book?.charset`）。 */
  onInitialChanged(): void {
    this.input = this.initialCharset;
    this.optionsExpanded = false;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 遮罩同「编辑内容」浮层：M3 scrim = Black α0.32（0x52）。
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => this.dismiss())
      Column() {
        Text(Strings.get('set_charset')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .width('100%').margin({ bottom: 16 })
        Row() {
          TextInput({ text: this.input, placeholder: '输入或选择字符集' })
            .layoutWeight(1).height(48).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(10).padding({ left: 12, right: 12 })
            .onChange((value: string) => this.input = value)
          Text(this.optionsExpanded ? '⌃' : '⌄').fontSize(HEADLINE_MEDIUM).fontColor(this.themeColorTextTertiary)
            .width(38).height(48).textAlign(TextAlign.Center)
            .onClick(() => this.optionsExpanded = !this.optionsExpanded)
        }.width('100%')
        if (this.optionsExpanded) {
          Scroll() {
            Column() {
              ForEach(READER_CHARSETS, (charset: string) => {
                Row() {
                  Text(charset).fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorTextPrimary).layoutWeight(1)
                  if (this.input.trim().toLowerCase() === charset.toLowerCase()) {
                    Text('✓').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
                  }
                }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
                  .onClick(() => {
                    this.input = charset;
                    this.optionsExpanded = false;
                  })
              }, (charset: string) => charset)
            }.width('100%')
          }.edgeEffect(EdgeEffect.None).width('100%').height(220).margin({ top: 8 })
            .scrollBar(BarState.Off)
        }
        Row() {
          Blank().layoutWeight(1)
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).padding({ left: 14, right: 14, top: 10, bottom: 10 })
            .onClick(() => this.dismiss())
          Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).padding({ left: 14, right: 14, top: 10, bottom: 10 })
            .onClick(() => {
              this.optionsExpanded = false;
              this.onConfirm(this.input);
            })
        }.width('100%').margin({ top: 12 })
      }
      // 纯黑是本地功能开关（上游没有这个概念），保留；其余走主题 surfaceContainerHigh。
      .width('86%').padding(18).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(20)
    }
    .width('100%').height('100%')
  }

  private dismiss(): void {
    this.optionsExpanded = false;
    this.onDismiss();
  }
}
