// 批12：从 pages/ReaderPage.ets 抽出的书签角标与日夜切换提醒（全局 @Builder）。
//
// 两者都只读页面状态、不写回任何 @State，所以能直接搬成全局 @Builder：
// 调用方组 deps 传入，渲染结构逐字不变——不改子组件、不引入 @Prop/@Link。

import { Strings } from '../../lib/Strings';
import { LABEL_MEDIUM } from '../../components/typography/TypographyTokens';
import { AppGlyph } from '../../components/AppGlyph';
import { ReaderBookmarkController } from '../core/mark/ReaderBookmarkController';

/** 视图族需要的页面状态与回调。 */
export interface ReaderReminderViewDeps {
  /** 自定义书签角标图片 uri，空串表示用默认丝带。 */
  bookmarkBadgeImage: string;
  /** 角标宽度（高度取其两倍）。 */
  bookmarkBadgeSize: number;
  bookmarks: ReaderBookmarkController;
  /** true 表示提醒切到深色模式。 */
  targetNight: boolean;
  themeColorOnSurfaceVariant: string;
  themeColorSurfaceContainerLow: string;
  onAcceptDayNightReminder: () => void;
  onDismissDayNightReminder: () => void;
}

/**
 * 右上角角标：有自定义图片时铺满整块区域，否则画默认黄色丝带。
 * 与上游 `ReaderBookmarkBadgeRenderer` 一致——自定义图片按 `ImageFit.Contain` 居中缩放，
 * 不用铺满，避免变形。
 */
@Builder
export function bookmarkBadgeRibbon(deps: ReaderReminderViewDeps) {
  if (deps.bookmarkBadgeImage.length > 0) {
    Image(deps.bookmarks.badgeImageSource())
      .width(deps.bookmarkBadgeSize)
      .height(deps.bookmarkBadgeSize * 2)
      .objectFit(ImageFit.Contain)
  } else {
    Image($r('app.media.app_bookmark_badge'))
      .width(deps.bookmarkBadgeSize)
      .height(deps.bookmarkBadgeSize * 2)
      .objectFit(ImageFit.Fill)
  }
}

/**
 * 环境光日夜提醒胶囊。逐项对齐上游 `ReadBookFloatingActionBar.kt:122-159 ThemeReminderCapsule`：
 * - 文案取 `switch_to_dark_mode_action` / `switch_to_light_mode_action`（「切换到深色模式」/「切换到浅色模式」），
 *   图标对应 `DarkMode` / `LightMode`；
 * - 两个 `MediumTonalButton`（图标 24dp + `labelMedium` 文字、内边距横向 16dp 纵向 10dp、
 *   底色 `surfaceContainerLow`、圆角 8dp、无描边），间距 8dp；
 * - 第二个按钮文案 `dismiss_reading_anchor`（「关闭」）、图标 `Close`；
 * - **没有外层胶囊底色**——上游就是一行两个 tonal 按钮，本地原来的 `#E6242127` 外壳是自造的。
 * 5 秒自动消失由 `pages/Index.ets` 的 `showReaderDayNightReminder()` 定时器负责，与上游
 * `LaunchedEffect(reminder.id) { delay(5.seconds); DismissReminder }` 同口径。
 */
@Builder
export function readerDayNightReminderCapsule(deps: ReaderReminderViewDeps) {
  Row({ space: 8 }) {
    // MediumTonalButton(icon = DarkMode/LightMode, text = actionText)
    Row({ space: 8 }) {
      AppGlyph({
        name: deps.targetNight ? 'dark_mode' : 'light_mode',
        glyphSize: 24,
        tint: deps.themeColorOnSurfaceVariant
      })
      Text(deps.targetNight ? '切换到深色模式' : Strings.get('switch_to_light_mode_action'))
        .fontSize(LABEL_MEDIUM).fontColor(deps.themeColorOnSurfaceVariant).maxLines(1)
    }
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(deps.themeColorSurfaceContainerLow)
    .borderRadius(8)
    .onClick(() => deps.onAcceptDayNightReminder())
    .accessibilityText(deps.targetNight ? Strings.get('switch_to_dark_mode_action') : Strings.get('switch_to_light_mode_action'))

    // MediumTonalButton(icon = Close, text = dismiss_reading_anchor)
    Row({ space: 8 }) {
      AppGlyph({ name: 'profileClose', glyphSize: 24, tint: deps.themeColorOnSurfaceVariant })
      Text('关闭').fontSize(LABEL_MEDIUM).fontColor(deps.themeColorOnSurfaceVariant).maxLines(1)
    }
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(deps.themeColorSurfaceContainerLow)
    .borderRadius(8)
    .onClick(() => deps.onDismissDayNightReminder())
    .accessibilityText(Strings.get('close'))
  }
}
