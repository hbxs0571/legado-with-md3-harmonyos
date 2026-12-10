/*
 * 阅读页「翻页动画」弹层。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：原本是 build 内联的
 * 33 行视图 + `READER_PAGE_ANIMATION_LABELS` / `READER_PAGE_ANIM_DEFAULT` 两个常量，
 * 与页面其余部分只有「选择」与「关闭」两个交互点。
 *
 * 上游对应物：`ui/book/read/sheet/PageAnimConfigSheet.kt`——档位顺序与
 * 「默认」档（`R.string.btn_default_s` → -1，选中即回落全局设置）照上游。
 */

import { AppGlyph } from './AppGlyph';
import { BODY_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM } from './typography/TypographyTokens';

/** 翻页动画「默认」档（上游 R.string.btn_default_s → -1），选中即回落全局设置。 */
export const READER_PAGE_ANIM_DEFAULT: number = -1;

/** 六个显式档位的名字，下标即档位号。
 *  顺序与上游 `ui/theme/GlobalThemePage.kt:353-360` 的 cover/slide/simulation/scroll/fade/none 一致。 */
export const READER_PAGE_ANIMATION_LABELS: string[] = ['覆盖', '滑动', '仿真', '滚动', '淡入淡出', '无动画'];

@Component
export struct ReaderPageAnimMenu {
  /** 当前选中档位：-1 = 默认（跟随全局），0..5 = 本书显式选择。 */
  @Prop selectedIndex: number = READER_PAGE_ANIM_DEFAULT;
  /** 选中某档（页面负责落库与重排）。 */
  onChoose: (anim: number) => void = (_anim: number) => {};
  /** 关闭弹层。 */
  onDismiss: () => void = () => {};

  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#242424';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#88000000')
        .onClick(() => this.onDismiss())
      Column() {
        Row() {
          Text('翻页动画').fontSize(BODY_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
          Blank()
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1')
            .onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 12 })
        // 「默认」档（上游 R.string.btn_default_s → -1）：回落全局设置；未设置同义。
        Row() {
          Text('默认').fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#E5E6EB').layoutWeight(1)
          if (this.selectedIndex === READER_PAGE_ANIM_DEFAULT) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: '#B9C6FF' })
          }
        }.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
          .onClick(() => this.onChoose(READER_PAGE_ANIM_DEFAULT))
        ForEach(READER_PAGE_ANIMATION_LABELS, (label: string, index: number) => {
          Row() {
            Text(label).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#E5E6EB').layoutWeight(1)
            if (this.selectedIndex === index) {
              AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: '#B9C6FF' })
            }
          }.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
            .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
            .onClick(() => this.onChoose(index))
        }, (label: string) => label)
      }.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
    }.width('100%').height('100%')
  }
}
