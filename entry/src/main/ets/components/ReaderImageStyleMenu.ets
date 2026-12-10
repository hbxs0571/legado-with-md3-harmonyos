/*
 * 阅读页「图片样式」弹层。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：原本是 build 内联的
 * 23 行视图 + `activeImageStyle` 判定，与页面其余部分只有「选择」与「关闭」两个交互点。
 *
 * 上游对应物：`ui/book/read/sheet/` 下的图片样式选择（`ReadBook.setImageStyle`），
 * 档位取 `Book.kt:470-473` 的 DEFAULT / FULL / TEXT / SINGLE。
 */

import { AppGlyph } from './AppGlyph';
import { Strings } from '../lib/Strings';
import { BODY_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM } from './typography/TypographyTokens';

/** 一个图片样式档位。 */
export interface ReaderImageStyleOption {
  id: string;
  label: string;
}

// 上游 `ReaderImageLayoutMode`（`core/layout/ReaderChapterBlockMeasurer.kt:44`）有五档：
// AUTO / INLINE / STANDALONE / FULL_WIDTH / SINGLE_PAGE。菜单侧上游只暴露四档
// （`ui/book/read/ReadBookMenuBarFloating.kt:307-310`），STANDALONE 是书级 imageStyle
// 可由书源写入的档位；本地书级 imageStyle 就是这份选项目录，所以补齐第五档，
// 分页分支与缩放口径按上游给。
export const READER_IMAGE_STYLE_OPTIONS: ReaderImageStyleOption[] = [
  { id: 'DEFAULT', label: '默认' },
  { id: 'FULL', label: '全屏' },
  { id: 'TEXT', label: '文字嵌入' },
  { id: 'SINGLE', label: '单页' },
  { id: 'STANDALONE', label: '独立' }
];

@Component
export struct ReaderImageStyleMenu {
  /** 当前生效档位。 */
  @Prop activeImageStyle: string = 'DEFAULT';
  /** 选中某档（页面负责重排与落库）。 */
  onChoose: (style: string) => void = (_style: string) => {};
  /** 关闭弹层。 */
  onDismiss: () => void = () => {};

  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#242424';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#88000000')
        .onClick(() => this.onDismiss())
      Column() {
        Row() {
          Text(Strings.get('image_style')).fontSize(BODY_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
          Blank()
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 12 })
        ForEach(READER_IMAGE_STYLE_OPTIONS, (style: ReaderImageStyleOption) => {
          Row() {
            Text(style.label).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#E5E6EB').layoutWeight(1)
            if (this.activeImageStyle === style.id) {
              AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: '#B9C6FF' })
            }
          }.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
            .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).margin({ bottom: 6 })
            .onClick(() => this.onChoose(style.id))
        }, (style: ReaderImageStyleOption) => style.id)
      }.width('86%').padding(16).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(20)
    }.width('100%').height('100%')
  }
}
