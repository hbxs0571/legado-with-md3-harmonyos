// 「模拟追读」面板：上游 `Book.config` 的四项（readSimulating / startDate / startChapter / dailyChapters）。
// 抽自 ReaderPage.ets 的 build 内联块（原 :13431-13487，57 行）与三个方法
// （openSimReadDatePicker / formatSimReadDate / confirmSimulatedReading）。
//
// 抽出的理由：这块是自成一体的模态面板，只依赖 5 个草稿字段与两个回调，
// 与阅读页的分页、绘制、翻页逻辑零耦合。
import { Strings } from '../lib/Strings';
import { UiSwitchControl } from './UiSwitchControl';
import {
  BODY_LARGE, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL, TITLE_SMALL_EMPHASIZED
} from './typography/TypographyTokens';

/**
 * 模拟追读面板。
 *
 * 页面侧用法：`if (this.simulatedReadingVisible) { ReaderSimulatedReadingSheet({...}) }`，
 * 打开前由页面把已落库的四项灌进 `initial*`。
 */
@Component
export struct ReaderSimulatedReadingSheet {
  /** 已落库的四项，面板打开时作为草稿初值。 */
  @Prop initialEnabled: boolean = false;
  @Prop initialStartDate: string = '';
  @Prop initialDailyChapters: string = '3';
  @Prop initialStartChapter: string = '0';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  /** 点「确定」：把四项一次性交给上层落库。 */
  onConfirm: (enabled: boolean, startDate: string, startChapter: number, dailyChapters: number) => void =
    (_enabled: boolean, _startDate: string, _startChapter: number, _dailyChapters: number) => {};
  /** 开始日格式不合法时的提示（走上层的「尚未接入」通道）。 */
  onInvalidDate: (message: string) => void = (_message: string) => {};
  /** 关闭面板。 */
  onDismiss: () => void = () => {};

  @State private draftEnabled: boolean = false;
  @State private draftStartDate: string = '';
  @State private draftDailyInput: string = '3';
  @State private draftStartChapterInput: string = '0';

  aboutToAppear(): void {
    this.resetFromPage();
  }

  /** 每次打开都从已落库值起步，取消不改任何值。 */
  private resetFromPage(): void {
    this.draftEnabled = this.initialEnabled;
    this.draftStartDate = this.initialStartDate;
    this.draftDailyInput = this.initialDailyChapters;
    this.draftStartChapterInput = this.initialStartChapter;
  }

  /** 打开系统日期选择器；开始日草稿为空时默认今天。 */
  private openDatePicker(): void {
    let selected = new Date();
    if (/^\d{4}-\d{2}-\d{2}$/.test(this.draftStartDate)) {
      const parts = this.draftStartDate.split('-');
      selected = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    }
    this.getUIContext().showDatePickerDialog({
      start: new Date(2020, 0, 1),
      end: new Date(2100, 11, 31),
      selected: selected,
      onDateAccept: (value: Date) => {
        this.draftStartDate = this.formatDate(value);
      }
    });
  }

  /** Date -> yyyy-MM-dd，全部用本地年月日，避开 toISOString 的 UTC 偏移。 */
  private formatDate(d: Date): string {
    const y = d.getFullYear();
    const m = `${d.getMonth() + 1}`.padStart(2, '0');
    const day = `${d.getDate()}`.padStart(2, '0');
    return `${y}-${m}-${day}`;
  }

  /** 校验草稿并一次性交给上层落地四项。 */
  private confirm(): void {
    const date = this.draftStartDate.trim();
    if (date.length > 0 && !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      this.onInvalidDate('开始日格式应为 yyyy-MM-dd，例如 2026-11-01');
      return;
    }
    const daily = Number(this.draftDailyInput);
    const startChapter = Number(this.draftStartChapterInput);
    const dailyValue = Number.isFinite(daily) ? Math.max(0, Math.round(daily)) : 3;
    const startValue = Number.isFinite(startChapter) ? Math.max(0, Math.round(startChapter)) : 0;
    this.onConfirm(this.draftEnabled, date, startValue, dailyValue);
    this.onDismiss();
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#88000000')
        .onClick(() => this.onDismiss())
      Column() {
        Row() {
          Text(Strings.get('simulated_reading')).fontSize(BODY_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
          Blank()
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1')
            .onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 12 })
        Row() {
          Column() {
            Text(Strings.get('simulated_reading')).fontSize(TITLE_SMALL_EMPHASIZED).fontColor('#E5E6EB')
            Text('按开始日与日更数逐日解锁章节，追到最新即停')
              .fontSize(LABEL_SMALL).fontColor('#9AA0AA').margin({ top: 2 })
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          UiSwitchControl({
            checked: this.draftEnabled,
            onChange: (isOn: boolean) => { this.draftEnabled = isOn; }
          })
        }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
        Row() {
          Text(Strings.get('start_from')).fontSize(TITLE_SMALL).fontColor('#E5E6EB').layoutWeight(1)
          Text(this.draftStartDate.length > 0 ? this.draftStartDate : '今天')
            .fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
        }.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
          .onClick(() => this.openDatePicker())
        Row() {
          Text(Strings.get('daily_chapters')).fontSize(TITLE_SMALL).fontColor('#E5E6EB').layoutWeight(1)
          TextInput({ text: this.draftDailyInput, placeholder: '3' })
            .width(100).fontSize(TITLE_SMALL).fontColor('#E5E6EB')
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.draftDailyInput = text; })
        }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
        Row() {
          Text('起始章').fontSize(TITLE_SMALL).fontColor('#E5E6EB').layoutWeight(1)
          TextInput({ text: this.draftStartChapterInput, placeholder: '0' })
            .width(100).fontSize(TITLE_SMALL).fontColor('#E5E6EB')
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.draftStartChapterInput = text; })
        }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 12 })
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor('#C7C9D1').layoutWeight(1)
            .textAlign(TextAlign.Center)
            .onClick(() => this.onDismiss())
          Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor('#B9C6FF').layoutWeight(1)
            .textAlign(TextAlign.Center)
            .onClick(() => this.confirm())
        }.width('100%')
      }.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
    }.width('100%').height('100%')
  }
}
