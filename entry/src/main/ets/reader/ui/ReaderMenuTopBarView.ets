/**
 * 阅读页菜单顶栏视图族（批12 从 pages/ReaderPage.ets 的 build() 抽出）。
 *
 * 上游对应 `ReadBookMenuBarTitle.kt`（顶栏 + 标题胶囊）与
 * `ReadBookMenuBar.kt:172/310-330`（浮动图标行的上下两个贴靠位置）。
 *
 * 抽出手法沿用 `ReaderTopBarView.ets` 的既定做法：这些 @Builder 只读页面状态、
 * 不持有页面字段，搬成全局 @Builder 后由调用方组一个 deps 对象传入即可——
 * 不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。
 *
 * 为什么只抽顶栏 Stack 而不抽整个菜单段：菜单段最外层是
 * `Stack() { Column() { 顶栏 ... Blank ... 浮动图标行 ... 底栏 ... 亮度条 } }`，
 * 底栏 `ReaderMenuBottomBarView` 带 3 个 `$` 双向绑定（sliderProgressIndex /
 * readerBottomBarHeightVp / currentBottomActionPage），只能留在页面侧；
 * 全局 @Builder 不能输出「未闭合的结构」，所以只搬 Column 里第一个完整闭合的子节点。
 *
 * 两处读状态用 getter 而非值快照：
 * - `getTopBarHeightVp()`：`onAreaChange` 里「先读后写」，传快照会让差值判断永远用旧值，
 *   实测会导致高度反复回写。
 * - `getSourceMenuVisible()`：`bindPopup` 的显隐与 `onStateChange` 里的读回都要求实时值。
 */
import { ProgressiveBackdrop } from '../../components/ProgressiveBackdrop';
import { LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, BODY_MEDIUM, BODY_SMALL } from '../../components/typography/TypographyTokens';
import { Strings } from '../../lib/Strings';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController.ets';
import { ReaderTopActionController } from '../core/menu/ReaderTopActionController.ets';
import { ReaderSelectionActionController } from '../core/selection/ReaderSelectionActionController.ets';
import { readerTopActionGroup, ReaderTopBarViewDeps } from './ReaderTopBarView.ets';

export interface ReaderMenuTopBarViewDeps {
  // 控制器
  menuStyle: ReaderMenuStyleController;
  topActions: ReaderTopActionController;
  selectionActions: ReaderSelectionActionController;
  // 顶栏右侧动作组（ReaderTopBarView.ets 的 deps，原样透传）
  topBarDeps: ReaderTopBarViewDeps;
  // 安全区让位
  appTopInset: number;
  appLeftInset: number;
  appRightInset: number;
  // 文本
  bookTitle: string;
  displayChapterTitle: string;
  bookSourceName: string;
  isLocalBook: boolean;
  // 样式
  readMenuTopBarBlurStyle: number;
  // 实时状态（走 getter，理由见文件头）
  getTopBarHeightVp: () => number;
  setTopBarHeightVp: (value: number) => void;
  getSourceMenuVisible: () => boolean;
  setSourceMenuVisible: (value: boolean) => void;
  // 书源下拉面板（页面 @Builder，作为 bindPopup 的 builder 传入）
  sourceMenuPanel: () => void;
  // 页面回调字段
  onBack: () => void;
  onOpenBookInfo: () => void;
  onOpenBookInfoDirect: () => void;
}

/**
 * 顶栏 Stack：模糊层 + 返回按钮 + 标题区（胶囊 / 内联书名 / 章名行 + 书源下拉）+ 右侧动作组。
 * 调用点仍是菜单 Column 的第一个子节点，几何与 z 序不变。
 */
@Builder
export function readerMenuTopBar(deps: ReaderMenuTopBarViewDeps) {
  Stack() {
    // 模糊层独立成一层、放在内容之下：ArkUI 的 backdropBlur 采样的是「组件背后」的已绘制内容，
    // 只有作为正常子节点时才采得到正文。放进 `background(CustomBuilder)` 时该层位于组件内容之下、
    // 采样源之上，采到的是空层（设备实测渐变档反而比整块档更清晰，见报告批 6 验收记录）。
    // 渐变档底色是 Transparent，所以这里采到的仍是页面正文。
    // `.position()` 不脱离布局流（ArkUI 的 position 只改绘制位置，仍占位），所以高度
    // 改用实测值：内容 Column 通过 `onAreaChange` 回报高度，模糊层按同一高度铺。
    // 若直接写 `height('100%')`，百分比相对 Stack 的父（整屏内容层）求值，会把 Stack
    // 撑成整屏高、底栏被挤出可视区（设备实测）。
    if (deps.menuStyle.readerTopBarProgressive() && deps.getTopBarHeightVp() > 0) {
      ProgressiveBackdrop({ blurRadius: deps.menuStyle.readerTopBarBlurRadiusVp(), reversed: false })
        .width('100%')
        .height(deps.getTopBarHeightVp())
    }
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(deps.menuStyle.readerMenuForeground())
        }.width(deps.menuStyle.readerTopBarButtonOuterSize()).height(deps.menuStyle.readerTopBarButtonOuterSize()).onClick(() => deps.onBack())
        // 上游取 ReadBookMenuBarTitle.kt 顶栏返回
        .accessibilityText(Strings.get('back'))
        // 胶囊模式：书名 + 章节名压成一行两段，独占中间剩余宽度（上游 ReadBookMenuBarTitle.kt:198/492）。
        if (deps.topActions.readerTitleCapsuleVisible()) {
          readerTitleCapsuleView(deps)
        } else {
          // 非胶囊模式：仅 titleBarMode 为 "0"/"2" 时书名留在应用栏行内（:207）。
          if (deps.topActions.readerTitleInlineVisible()) {
            // 上游 `ReadBookMenuBarTitle.kt:207-221`：非胶囊模式的书名同样 combinedClickable
            // 进书籍详情，不是纯展示文本。
            // 上游 `ReadBookMenuBarTitle.kt:213` 的书名是 `maxLines = 2`
            // （`maxLines(2)` + `Ellipsis` 正是上游的组合，不要删 textOverflow）。
            Text(deps.bookTitle).fontSize(BODY_MEDIUM).fontColor(deps.menuStyle.readerMenuForeground()).maxLines(2)
              .layoutWeight(1).padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .textShadow(deps.menuStyle.readerMenuTextShadow())
              .onClick(() => deps.onOpenBookInfo())
              .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
                deps.onOpenBookInfoDirect();
              }))
          }
          Blank().layoutWeight(1)
        }
        readerTopActionGroup(deps.topBarDeps)
      // 上游 `ReadBookMenuBarTitle.kt:174-180` 这一行是 `padding(horizontal = 16.dp,
      // vertical = 4.dp)`；安全区让位在更外层单独一层 `windowInsetsPadding(safeDrawing
      // .only(Top + Horizontal))`（:167-171）。本地面板只有这一行，把两者叠在一起：
      // 左右 16 取上游值，top 取上游的 4 再叠 appTopInset（等价 safeDrawing top），
      // bottom 取上游的 4。
      }.width('100%').padding({ left: 16 + deps.appLeftInset, right: 16 + deps.appRightInset, top: 4 + deps.appTopInset, bottom: 4 })
      // 模式 "1"：书名单独占一行（上游 :239）。
      if (deps.topActions.readerTitleOwnLineVisible()) {
        // 上游 `ReadBookMenuBarTitle.kt:241`：独占一行的书名 `maxLines = 2`，同样可点进详情。
        Text(deps.bookTitle).fontSize(BODY_MEDIUM).fontColor(deps.menuStyle.readerMenuForeground()).maxLines(2)
          .width('100%').padding({ left: 16 + deps.appLeftInset, right: 16 + deps.appRightInset, top: 4, bottom: 4 })
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textShadow(deps.menuStyle.readerMenuTextShadow())
          .onClick(() => deps.onOpenBookInfo())
          .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
            deps.onOpenBookInfoDirect();
          }))
      }
      // 模式 "0"/"1"：章节名独占一行（上游 :259）。
      if (deps.topActions.readerChapterLineVisible()) {
        Row() {
          Text(deps.displayChapterTitle).fontSize(BODY_SMALL).fontColor(deps.menuStyle.readerMenuForeground()).maxLines(1)
            .textShadow(deps.menuStyle.readerMenuTextShadow())
            .layoutWeight(1).padding({ left: 16, top: 4, bottom: 8 })
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            // 上游 `ReadBookMenuBarTitle.kt:270-288`：非胶囊顶栏章名
            // combinedClickable（单击开章网页、长按切浏览器），仅非本地书。
            .onClick(() => {
              if (!deps.isLocalBook) {
                deps.selectionActions.openChapterUrl();
              }
            })
            .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
              if (!deps.isLocalBook) {
                deps.selectionActions.toggleReadUrlInBrowser();
              }
            }))
          // 上游 `ReadBookMenuBarTitle.kt:288-311`：章名行右侧还有一个书源名，点开书源下拉。
          // 批10（:569）之前这里留空（注释写「书源引擎未接入」已过时，批8 起在线书能进阅读页）。
          // 有书源时显示源名文本 + 书源下拉入口；没有源（本地书 / 源已删）整段不画。
          if (deps.bookSourceName.length > 0) {
            Row() {
              Text(deps.bookSourceName).fontSize(BODY_SMALL).fontColor(deps.menuStyle.readerMenuForegroundAlpha('B3'))
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .textShadow(deps.menuStyle.readerMenuTextShadow())
            }.padding({ left: 8, right: 16, top: 4, bottom: 8 })
              // 上游 `ReadBookMenuBarTitle.kt:288-311` 的源名与胶囊圆点打开的是
              // 同一份 `ReadMenuSourceDropdown`，这里共用 `sourceMenuVisible`。
              .onClick(() => { deps.setSourceMenuVisible(true); })
              .bindPopup(deps.getSourceMenuVisible(), {
                builder: deps.sourceMenuPanel,
                placement: Placement.Bottom,
                popupColor: '#00000000',
                enableArrow: false,
                autoCancel: true,
                width: 200,
                onStateChange: (event: PopupStateChangeParam) => {
                  if (!event.isVisible && deps.getSourceMenuVisible()) {
                    deps.setSourceMenuVisible(false);
                  }
                }
              })
          }
        }.width('100%')
      }
    }
    .width('100%')
    // 高度实测挂在内层内容 Column 上：它自己就是内容的自然高度，不受 Stack 影响；
    // 挂在 Stack 上会量到上一帧模糊层参与布局后的值（实测偏小约一半，模糊层盖不住书名行）。
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      // Area.height 的单位是 px，不是 vp：直接当 vp 用会按屏幕密度放大（实测 3.5 倍）。
      const height = px2vp(Number(newValue.height));
      if (height > 0 && Math.abs(height - deps.getTopBarHeightVp()) > 0.5) {
        deps.setTopBarHeightVp(height);
      }
    })
  }
  .width('100%')
  // 渐变档下透明端会露出 backgroundColor 的实色，方向一改就露馅，
  // 所以渐变档把底色让给渐变（上游 `ReaderMenuVisuals.kt:12-25` 只用 Brush，不再叠实色）。
  .backgroundColor(deps.readMenuTopBarBlurStyle === 1 ? Color.Transparent : deps.menuStyle.readerTopBarFillColor())
  .linearGradient(deps.menuStyle.readerTopBarGradient())
  // KI-E2：菜单栏边框（宽度同时是开关）与背景模糊半径，对齐上游
  // `ReadBookMenuBarTitle.kt:504-521`（描边）与 `:131`（`blurRadius = readMenuBlurRadius`）。
  .border(deps.menuStyle.readerMenuBorderSettings())
  .backdropBlur(deps.menuStyle.readerTopBarProgressive() ? 0 : deps.menuStyle.readerTopBarBlurRadiusVp())
}

/**
 * 顶栏标题胶囊（上游 `ReadBookMenuBarTitle.kt:492-628` TitleCapsuleGlassLayout）。
 * 只被 `readerMenuTopBar` 调用，单独导出是为了让结构体量与原文件一致、便于逐段比对。
 */
@Builder
export function readerTitleCapsuleView(deps: ReaderMenuTopBarViewDeps) {
  // 上游 `ReadBookMenuBarTitle.kt:517-628` 的外层是 Row（weight 1 / height 40 /
  // padding horizontal 12）：左边 Column 装书名与章名，右边在有书源时接一个 24vp 宽的圆点热区。
  Row() {
    Column() {
      // 胶囊内书名恒 1 行：40vp 定高装不下两行，上游 `TitleCapsuleGlassLayout` 也是 `maxLines = 1`
      // （`ReadBookMenuBarTitle.kt:556`）。
      Text(deps.bookTitle).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Bold).fontColor(deps.menuStyle.readerMenuForeground()).maxLines(1)
        .width('100%').textOverflow({ overflow: TextOverflow.Ellipsis })
        .textShadow(deps.menuStyle.readerMenuTextShadow())
      if (deps.displayChapterTitle.length > 0) {
        Text(deps.displayChapterTitle).fontSize(LABEL_SMALL).fontColor(deps.menuStyle.readerMenuForegroundAlpha('B3')).maxLines(1)
          .width('100%').margin({ top: 2 }).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textShadow(deps.menuStyle.readerMenuTextShadow())
          // 上游 `ReadBookMenuBarTitle.kt:565-590`：胶囊里章名独占一层点击，与胶囊整体
          // （进书籍详情）区分开——单击开章网页、长按切浏览器。本地书上游不挂这层手势
          // （`if (!state.isLocalBook)`），点击穿透到外层胶囊：单击 OpenBookInfo、
          // 长按 OpenBookInfoDirect。本地照此分流，结果与穿透一致。
          .onClick(() => {
            if (!deps.isLocalBook) {
              deps.selectionActions.openChapterUrl();
            } else {
              deps.onOpenBookInfo();
            }
          })
          .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
            if (!deps.isLocalBook) {
              deps.selectionActions.toggleReadUrlInBrowser();
            } else {
              deps.onOpenBookInfoDirect();
            }
          }))
      }
    }
    .layoutWeight(1).alignItems(HorizontalAlign.Start)
    // 批10（:569）标题胶囊右端书源圆点：8vp 圆点 + 24vp 宽满高热区，对齐上游
    // `ReadBookMenuBarTitle.kt:596-628`（`Spacer(4.dp)` + `Box(width(24.dp).fillMaxHeight())`
    // 内套 `Box(size(8.dp), CircleShape)`）。没有书源（本地书、或源已被删）就不画，
    // 免得出现一个点了没反应的空圆点 —— 这是任务书验收第 13 条的硬要求。
    if (deps.bookSourceName.length > 0) {
      Row().width(4)
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(8).height(8).fill(deps.menuStyle.readerMenuForeground())
      }
      .width(24).height('100%')
      .accessibilityText(Strings.get('book_source'))
      .onClick(() => { deps.setSourceMenuVisible(true); })
      // 上游 `ReadBookMenuBarTitle.kt:596-628` 把 `ReadMenuSourceDropdown` 锚在这个圆点上，
      // 这里用同一套 bindPopup + UiMenuPanel 承担锚定与 autoCancel（与长按二级菜单同机制）。
      .bindPopup(deps.getSourceMenuVisible(), {
        builder: deps.sourceMenuPanel,
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: 200,
        onStateChange: (event: PopupStateChangeParam) => {
          if (!event.isVisible && deps.getSourceMenuVisible()) {
            deps.setSourceMenuVisible(false);
          }
        }
      })
    }
  }
  .layoutWeight(1).alignItems(VerticalAlign.Center)
  .padding({ left: 12, right: 12, top: 4, bottom: 4 })
  .borderRadius(20)
  .backgroundColor(deps.menuStyle.readerTopBarButtonFillColor())
  .border(deps.menuStyle.readerTitleCapsuleBorder())
  // 上游 `ReadBookMenuBarTitle.kt:492-600` `TitleCapsuleGlassLayout` 整块 combinedClickable：
  // 单击走 `OpenBookInfo`（受 useNewTocSheet 控制：开时开 `BookNavigation(Information)` 弹层，
  // 关时进详情页），长按走 `OpenBookInfoDirect`（恒进详情页）。
  .onClick(() => deps.onOpenBookInfo())
  .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
    deps.onOpenBookInfoDirect();
  }))
}
