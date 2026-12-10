/*
 * 阅读页「更多操作」面板。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：原本是 build 内联的
 * 104 行视图 + 长按二级菜单的三个方法（`longPressMenuItems` / `selectLongPressMenu` /
 * `readerLongPressMenuPanel`）。视图与页面其余部分只有「选中某一格」「长按某一格」
 * 「翻页」「关闭」四个交互点，所以整块搬成独立组件，逻辑一字未改。
 *
 * 上游对应物：
 * - `ui/book/read/sheet/ReaderMoreActionsSheet.kt:314-416`：4 列正方形格子，
 *   每页 chunked(8) 分页。
 * - `ui/book/read/ReaderMenuActionSquare.kt:72-84`：格子底部 16dp 点击带 + 12dp 展开箭头，
 *   只有需要二次选择的条目才有（换源 / 刷新 / 自定义按钮）。
 * - `ReadBookMenuBarTitle.kt:790-815`：长按二级菜单用 `RoundDropdownMenu` 锚在按钮上。
 */

import { Book } from '../model/Book';
import { AppGlyph, AppGlyphName } from './AppGlyph';
import { BookCover } from './BookCover';
import { ReaderSheetShell } from './ReaderSheetShell';
import { UiMenuPanel, UiMenuItem } from './UiMenu';
import { Strings } from '../lib/Strings';
import { LABEL_LARGE, LABEL_SMALL } from './typography/TypographyTokens';

/** 「更多操作」的一格。上游 `MoreActionIds`（`ReadBookContract.kt:548-556`）逐项对应。 */
export interface ReaderMoreAction {
  id: string;
  label: string;
  glyph: AppGlyphName;
  scopeLabel: string;
  migrated: boolean;
}

@Component
export struct ReaderMoreActionsSheet {
  /** 当前书（面板顶部封面与书名）。 */
  @Prop book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  /** 已解析的章节标题（顶部第二行）。 */
  @Prop displayChapterTitle: string = '';
  /** 是否显示每格前置图标，上游 `showMenuIcon`（ReadSettings.kt:119，默认 false）。 */
  @Prop showMenuIcon: boolean = false;
  /** 分页后的格子（页面侧 `getMoreActionPages()` 算好传入，每页 8 格）。 */
  @Prop moreActionPages: ReaderMoreAction[][] = [];
  /** 当前展开三角的格子 id（页面侧状态，选中动作时由页面清空）。 */
  @Prop moreActionMenuId: string = '';
  /** 当前页索引。 */
  @Prop moreActionPage: number = 0;
  /** 顶部进度「第 N 章 / 共 M 章」的当前章序号（1 起）。 */
  @Prop chapterIndex: number = 0;
  /** 总章数。 */
  @Prop chapterCount: number = 0;
  /** 菜单前景色（页面侧 `readerMenuForeground()`）。 */
  @Prop menuForeground: string = '#3E3D3B';
  /** 菜单强调色（页面侧 `readerMenuAccentTint()`）。 */
  @Prop menuAccent: string = '#EEEFE3';
  /** 选中格底色（页面侧 `readerMenuSelectedFill()`）。 */
  @Prop menuSelectedFill: string = '#EEEFE3';
  /** 分隔线色（页面侧 `readerMenuForegroundAlpha('26')`）。 */
  @Prop menuDivider: string = '#263E3D3B';

  /** 三角展开态变化（页面侧要同步 `moreActionMenuId`）。 */
  onMoreActionMenuIdChange: (id: string) => void = (_id: string) => {};
  /** 翻页回调（页面侧同时清 `moreActionMenuId`）。 */
  onMoreActionPageChange: (page: number) => void = (_page: number) => {};
  /** 点中某一格。 */
  onSelectAction: (action: ReaderMoreAction) => void = (_action: ReaderMoreAction) => {};
  /** 关闭面板（页面侧关 `overflowVisible` 与 `imageStyleMenuVisible`）。 */
  onDismiss: () => void = () => {};

  /** 长按二级菜单的回调：上游 `ReadMenuLongPressMenu` 各分支。 */
  onOpenChangeSource: () => void = () => {};
  onOpenChapterChangeSource: () => void = () => {};
  onRefreshCurrentChapter: () => void = () => {};
  onRefreshAfterChapter: () => void = () => {};
  onRunSourceCustomButton: (longPress: boolean) => void = (_longPress: boolean) => {};

  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 当前展开三角的格子 id。原在页面侧，只被本面板与长按菜单使用，故随视图一起搬入。 */
  @State private longPressMenuId: string = '';

  private longPressMenuItems(): UiMenuItem[] {
    // 上游 `ReadBookMenuBarTitle.kt:758-789`：两个子菜单各两项，无「取消」项
    // （浮层由 RoundDropdownMenu 的 autoCancel 负责关闭）。
    if (this.longPressMenuId === 'change_source') {
      return [
        { key: 'change_origin', title: Strings.get('change_origin') },
        { key: 'chapter_change_source', title: '更换本章源' }
      ];
    }
    if (this.longPressMenuId === 'refresh') {
      return [
        { key: 'refresh_dur', title: '刷新本章' },
        { key: 'refresh_after', title: '刷新后续' }
      ];
    }
    // 上游 `ReaderMoreActionsSheet.kt:214-226`：自定义按钮的展开箭头只挂一项「长按操作」，
    // 点了就派 `ReadBookIntent.SourceCustomButton(true)`（事件 longClickCustomButton）。
    if (this.longPressMenuId === 'source_custom_button') {
      return [{ key: 'custom_button_long', title: Strings.get('source_custom_button_long_action') }];
    }
    return [];
  }

  private selectLongPressMenu(key: string): void {
    const menu = this.longPressMenuId;
    this.longPressMenuId = '';
    if (menu === 'change_source') {
      if (key === 'change_origin') { this.onOpenChangeSource(); return; }
      if (key === 'chapter_change_source') { this.onOpenChapterChangeSource(); return; }
    }
    if (menu === 'refresh') {
      if (key === 'refresh_dur') { this.onRefreshCurrentChapter(); return; }
      if (key === 'refresh_after') { this.onRefreshAfterChapter(); return; }
    }
    if (menu === 'source_custom_button') {
      if (key === 'custom_button_long') { this.onRunSourceCustomButton(true); }
    }
  }

  /**
   * 长按二级菜单面板。上游 `ReadBookMenuBarTitle.kt:790-815` 用 `RoundDropdownMenu`
   * 锚在按钮上弹出，容器圆角 shapes.medium、项间 8dp、阴影 4dp；本地 `UiMenuPanel`
   * 就是这份口径的实现，所以这里直接复用，不再自绘全屏遮罩。
   */
  @Builder
  private readerLongPressMenuPanel() {
    UiMenuPanel({
      items: this.longPressMenuItems(),
      panelWidth: 200,
      onSelect: (key: string) => {
        this.selectLongPressMenu(key);
      }
    })
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: '52%',
      onDismiss: () => {
        this.onDismiss();
      }
    }) {
      Row() {
        BookCover({ book: this.book, mini: true }).margin({ right: 12 })
        Column() {
          Text(this.book.title).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.displayChapterTitle).fontSize(LABEL_SMALL).fontColor('#B7B8C1').maxLines(1)
            .margin({ top: 4 })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text(`${this.chapterIndex + 1} / ${this.chapterCount}`)
          .fontSize(LABEL_SMALL).fontColor('#E5E6EB').padding({ left: 10, right: 10, top: 7, bottom: 7 })
          .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(16)
      }.width('100%').padding({ left: 16, right: 16, bottom: 14 })
      // 上游 ReaderMoreActionsSheet.kt:314-416：4 列正方形格子，每页 chunked(8) 分页。
      Swiper() {
        ForEach(this.moreActionPages, (page: ReaderMoreAction[], pageIndex: number) => {
          Grid() {
            ForEach(page, (action: ReaderMoreAction) => {
              GridItem() {
                Column() {
                  if (this.showMenuIcon) {
                    AppGlyph({ name: action.glyph,
                      tint: action.id === 're_segment' && this.book.reSegment === true ? this.menuAccent : this.menuForeground,
                      glyphSize: 22 }).margin({ bottom: 8 })
                  }
                  Text(action.id === 're_segment' && this.book.reSegment === true
                    ? '重新分段（已启用）' : action.label)
                    .fontSize(LABEL_SMALL).fontColor('#E1DADD').textAlign(TextAlign.Center)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  if (!action.migrated) {
                    Text('未迁移').fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
                  }
                  // 上游 ReaderMenuActionSquare.kt:72-84：格子底部 16dp 点击带 + 12dp 展开箭头，
                  // 只有需要二次选择的条目才有（换源 / 刷新 / 自定义按钮）。
                  if (this.moreActionHasSubmenu(action.id)) {
                    Divider().color(this.menuDivider).strokeWidth(1).width('100%')
                    // 这条 16 高的点击带是独立点击区：点它只展开二级菜单，不触发格子本身的主操作。
                    Row() {
                      AppGlyph({ name: 'profileExpandMore', tint: this.menuForeground, glyphSize: 12 })
                    }.width('100%').height(16).justifyContent(FlexAlign.Center)
                      .onClick(() => {
                        const next = this.moreActionMenuId === action.id ? '' : action.id;
                        this.onMoreActionMenuIdChange(next);
                        // 上游 `ReaderMoreActionsSheet.kt:212` 的 `onMoreClick = { expanded = true }`
                        // 就是这颗箭头，菜单锚在格子上；本地菜单浮层绑的是 `longPressMenuId`，
                        // 所以这里必须一起设，否则箭头点了没反应（只剩长按能开）。
                        this.longPressMenuId = next === action.id ? action.id : '';
                      })
                  }
                }.width('100%').aspectRatio(1).justifyContent(FlexAlign.Center)
                  .backgroundColor(this.moreActionMenuId === action.id
                    ? this.menuSelectedFill
                    : this.themeColorSurfaceSecondary).borderRadius(16)
                  .onClick(() => this.onSelectAction(action))
                  // 批10（:570）「换源 / 刷新章节」两格长按弹二级菜单，对齐上游
                  // `ReadMenuLongPressDropdown`（`ReadBookMenuBarTitle.kt:796-821`）。
                  // 其余格子没有二级菜单，长按不挂手势，行为与改前一致。
                  .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
                    if (action.id === 'change_source' || action.id === 'refresh') {
                      this.longPressMenuId = action.id;
                    }
                  }))
                  // 上游把 `RoundDropdownMenu` 挂在按钮的 `Box` 里，浮层锚在按钮上；
                  // 本地用 bindPopup 承担同样的锚定与 autoCancel。
                  .bindPopup(this.longPressMenuId === action.id, {
                    builder: this.readerLongPressMenuPanel,
                    placement: Placement.Bottom,
                    popupColor: '#00000000',
                    enableArrow: false,
                    autoCancel: true,
                    width: 200,
                    onStateChange: (event: PopupStateChangeParam) => {
                      if (!event.isVisible && this.longPressMenuId === action.id) {
                        this.longPressMenuId = '';
                      }
                    }
                  })
              }
            }, (action: ReaderMoreAction) => action.id)
          }.edgeEffect(EdgeEffect.None).columnsTemplate('1fr 1fr 1fr 1fr').rowsGap(8).columnsGap(8).width('100%')
        }, (page: ReaderMoreAction[], pageIndex: number) => `page-${pageIndex}`)
      }.loop(false).indicator(false)
        .onChange((index: number) => {
          this.onMoreActionPageChange(index);
        })
        .width('100%').layoutWeight(1)
      Row() {
        ForEach(this.moreActionPages, (page: ReaderMoreAction[], pageIndex: number) => {
          Row().width(6).height(6).borderRadius(3).margin({ right: 5 })
            .backgroundColor(pageIndex === this.moreActionPage ? '#E5E6EB' : '#5A5C66')
        }, (page: ReaderMoreAction[], pageIndex: number) => `dot-${pageIndex}`)
      }.width('100%').justifyContent(FlexAlign.Center).padding({ bottom: 12 })
    }
  }

  /** 格子底部是否画展开箭头：上游只有换源 / 刷新 / 自定义按钮三项有二级菜单。 */
  private moreActionHasSubmenu(id: string): boolean {
    return id === 'change_source' || id === 'refresh' || id === 'source_custom_button';
  }
}
