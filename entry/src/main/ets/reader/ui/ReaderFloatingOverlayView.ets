/**
 * 阅读页悬浮层视图族（批12 从 pages/ReaderPage.ets 的 build() 抽出）。
 *
 * 上游对应 `ReadBookFloatingActionBar.kt`（朗读脱离提示条、日夜提醒）与
 * `ReadBookSearchBar.kt:24-95` / `ReadBookMenuBarSearch.kt`（搜索结果浮层）、
 * `ReadBook.kt` 的 readingAnchor 恢复条。
 *
 * 抽出手法沿用 `ReaderTopBarView.ets` 的既定做法：这些 @Builder 只读页面状态、
 * 不持有页面字段，搬成全局 @Builder 后由调用方组一个 deps 对象传入即可——
 * 不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。
 * 唯一的写操作（搜索浮层点「主菜单」要置 controlsVisible）走 deps 回调转交页面。
 */
import { AppGlyph } from '../../components/AppGlyph';
import { ReaderSearchResultOverlay } from '../../components/ReaderSearchResultOverlay';
import { LABEL_LARGE, LABEL_MEDIUM } from '../../components/typography/TypographyTokens';
import { Strings } from '../../lib/Strings';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController.ets';
import { readAloudDetachedCapsule, ReaderReadAloudViewDeps } from './ReaderReadAloudView.ets';
import { readerDayNightReminderCapsule, ReaderReminderViewDeps } from './ReaderReminderView.ets';

export interface ReaderFloatingOverlayViewDeps {
  // 搜索结果浮层（上游 ReadBookSearchBar.kt:24-95 / ReadBookMenuBarSearch.kt）
  searchOverlayVisible: boolean;
  searchNavIndex: number;
  searchNavCount: number;
  searchNavTitle: string;
  menuStyle: ReaderMenuStyleController;
  onOpenSearchNavItem: (index: number) => void;
  onOpenSearchContent: () => void;
  onCloseSearchResult: () => void;
  // 搜索浮层里点「主菜单」要置 controlsVisible = true，页面状态不能由全局 @Builder 直接写
  onOpenMainMenu: () => void;
  // 回到阅读位置提示条
  readingAnchorVisible: boolean;
  onRestoreReadingAnchor: () => void;
  onKeepReadingAnchor: () => void;
  // 朗读脱离提示条（上游 ReadBookFloatingActionBar.kt:50-53 readAloudDetached）
  readAloudDetachedVisible: boolean;
  readAloudDeps: ReaderReadAloudViewDeps;
  // 环境光日夜提醒（上游 ReadBookFloatingActionBar）
  dayNightReminderVisible: boolean;
  reminderDeps: ReaderReminderViewDeps;
}

/**
 * 搜索结果浮层 + 回到阅读位置提示条 + 朗读脱离提示条。
 * 三块在 build() 里是连续的三个 if，这里保持同一顺序输出，z 序不变。
 */
@Builder
export function readerSearchAndAnchorLayer(deps: ReaderFloatingOverlayViewDeps) {
  // 搜索结果浮层：正文两侧的「上一个/下一个」+ 底部结果条。
  // 上游 `ReadBookSearchBar.kt:24-95`（箭头）与 `ReadBookMenuBarSearch.kt`
  // （底部 pill：当前/总数 + 百分比 + 竖分隔线 + 章名，下面一行三枚按钮 2:1:0.55）。
  if (deps.searchOverlayVisible) {
    // 浮层视图在 ReaderSearchResultOverlay 内，配色由页面算好传入（菜单色算法只有一份）。
    ReaderSearchResultOverlay({
      navIndex: deps.searchNavIndex,
      navCount: deps.searchNavCount,
      navTitle: deps.searchNavTitle,
      menuForeground: deps.menuStyle.readerMenuForeground(),
      menuContainerColor: deps.menuStyle.readerMenuContainerBaseColor(),
      menuOutlineColor: deps.menuStyle.readerMenuForegroundAlpha('14'),
      menuAccentColor: deps.menuStyle.readerMenuAccentTint(),
      menuBaseColor: deps.menuStyle.readerMenuBaseColor(),
      menuBorderWidth: deps.menuStyle.readerMenuBorderWidthPx(),
      menuBorderColor: deps.menuStyle.readerMenuBorderColorValue(),
      onPrevious: () => deps.onOpenSearchNavItem(deps.searchNavIndex - 1),
      onNext: () => deps.onOpenSearchNavItem(deps.searchNavIndex + 1),
      onOpenAllResults: () => deps.onOpenSearchContent(),
      onOpenMainMenu: () => deps.onOpenMainMenu(),
      onClose: () => deps.onCloseSearchResult()
    })
  }

  if (deps.readingAnchorVisible) {
    Stack({ alignContent: Alignment.Bottom }) {
      Row() {
        Row() {
          AppGlyph({ name: 'profileHistory', glyphSize: 18, tint: '#DDE1F0' }).margin({ right: 8 })
          Text(Strings.get('return_reading_position')).fontSize(LABEL_LARGE).fontColor('#ECEEF4')
        }.layoutWeight(1).onClick(() => deps.onRestoreReadingAnchor())
        Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#BFC2CD').padding({ left: 12, right: 6 })
          .onClick(() => deps.onKeepReadingAnchor())
      }
      .width('88%')
      .padding({ left: 16, right: 14, top: 12, bottom: 12 })
      .backgroundColor('#D92B2D35')
      .borderRadius(24)
      .margin({ bottom: 96 })
      .alignSelf(ItemAlign.Center)
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }
  // 朗读脱离提示悬浮条（上游 ReadBookFloatingActionBar.kt:50-53 readAloudDetached）。
  if (deps.readAloudDetachedVisible) {
    readAloudDetachedCapsule(deps.readAloudDeps)
  }
}

/**
 * 环境光日夜提醒：贴底居中、底距 88vp，与上游 ReadBookFloatingActionBar 一致；
 * 阅读菜单展开时不显示（上游 `takeIf { !state.menuVisible }`）。
 */
@Builder
export function readerDayNightReminderLayer(deps: ReaderFloatingOverlayViewDeps) {
  if (deps.dayNightReminderVisible) {
    Column() {
      Blank()
      Row() {
        readerDayNightReminderCapsule(deps.reminderDeps)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ bottom: 88 })
    }
    .width('100%')
    .height('100%')
    // None：这层全屏容器自身不响应，子节点（胶囊两个按钮）照常响应。
    // 之前用 Default 会把整屏都拦住——提醒弹出的 5 秒里用户连菜单都唤不出来。
    .hitTestBehavior(HitTestMode.None)
    .zIndex(900)
  }
}
