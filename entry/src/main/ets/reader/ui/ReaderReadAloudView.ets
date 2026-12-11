// 批12：从 pages/ReaderPage.ets 抽出的阅读页视图族（全局 @Builder）。
//
// 这些 @Builder 只读页面状态、不持有页面字段，搬成全局 @Builder 后由调用方组一个
// deps 对象传入即可——不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。

import { AppGlyph } from '../../components/AppGlyph';
import { LABEL_MEDIUM } from '../../components/typography/TypographyTokens';
import { Strings } from '../../lib/Strings';

/** 视图族需要的页面状态与回调。 */
export interface ReaderReadAloudViewDeps {
  backToSpeakingPosition: () => void;
  readAloudFromVisiblePosition: () => void;
  readingAnchorBarVisible: () => boolean;
}

@Builder export function readAloudDetachedCapsule(deps: ReaderReadAloudViewDeps) {
  Stack({ alignContent: Alignment.Bottom }) {
    Row({ space: 8 }) {
      Row() {
        Image($r('app.media.reader_menu_volume_up')).width(18).height(18).margin({ right: 6 })
        Text(Strings.get('back_to_speaking_position')).fontSize(LABEL_MEDIUM).fontColor('#ECEEF4')
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .padding({ top: 10, bottom: 10 })
      .backgroundColor('#26FFFFFF')
      .borderRadius(18)
      .onClick(() => deps.backToSpeakingPosition())
      Row() {
        AppGlyph({ name: 'playArrow', glyphSize: 18, tint: '#ECEEF4' }).margin({ right: 6 })
        Text(Strings.get('read_aloud_from_here')).fontSize(LABEL_MEDIUM).fontColor('#ECEEF4')
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .padding({ top: 10, bottom: 10 })
      .backgroundColor('#26FFFFFF')
      .borderRadius(18)
      .onClick(() => deps.readAloudFromVisiblePosition())
    }
    .width('88%')
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .backgroundColor('#D92B2D35')
    .borderRadius(24)
    .margin({ bottom: deps.readingAnchorBarVisible() ? 152 : 96 })
    .alignSelf(ItemAlign.Center)
  }
  .width('100%')
  .height('100%')
  .hitTestBehavior(HitTestMode.Transparent)
}
