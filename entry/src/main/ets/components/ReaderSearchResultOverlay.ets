// 搜索结果浮层：左右翻结果键 + 底部结果条（N/M、百分比、章名、三枚按钮）。
// 抽自 ReaderPage.ets 的 build 内联块（原 :13097-13207，111 行）。
//
// 抽出的理由：这块只依赖搜索结果导航的四个值（序号、总数、章名）与菜单配色的
// 已解析结果，不碰分页、绘制与翻页；配色仍由页面算好后传入，避免把菜单色算法
// 在页面与组件里各写一份。
//
// 上游：`ui/book/read/ReadBookSearchBar.kt`（92 行）给的是结果条与左右翻结果键。
import { AppGlyph } from './AppGlyph';
import { Strings } from '../lib/Strings';
import { LABEL_MEDIUM, LABEL_SMALL } from './typography/TypographyTokens';

/**
 * 搜索结果浮层。
 *
 * 页面侧用法：`if (this.searchResultOverlayVisible()) { ReaderSearchResultOverlay({...}) }`。
 * 配色由页面把 `readerMenu*` 系列方法的结果算好传入。
 */
@Component
export struct ReaderSearchResultOverlay {
  /** 当前结果序号（0 基）。 */
  @Prop navIndex: number = 0;
  /** 结果总数。 */
  @Prop navCount: number = 0;
  /** 当前结果所在章名；页面越界时给空串。 */
  @Prop navTitle: string = '';
  /** 菜单前景色（文字与图标）。 */
  @Prop menuForeground: string = '#3E3D3B';
  /** 菜单容器底色（`surfaceContainerLow` 的本地对应物）。 */
  @Prop menuContainerColor: string = '#EEEFE3';
  /** 前景色 8% 透明度版本，用于翻结果键的淡描边。 */
  @Prop menuOutlineColor: string = '#143E3D3B';
  /** 菜单强调色（百分比徽标与按钮图标）。 */
  @Prop menuAccentColor: string = '#EEEFE3';
  /** 菜单底色（百分比徽标底）。 */
  @Prop menuBaseColor: string = '#EEEFE3';
  /** 菜单描边宽度，0 表示不描边。 */
  @Prop menuBorderWidth: number = 1;
  /** 菜单描边色，`menuBorderWidth` 为 0 时忽略。 */
  @Prop menuBorderColor: string = '#733E3D3B';

  /** 上一结果。 */
  onPrevious: () => void = () => {};
  /** 下一结果。 */
  onNext: () => void = () => {};
  /** 「所有结果」。 */
  onOpenAllResults: () => void = () => {};
  /** 「主菜单」：打开阅读主菜单（浮层随即让出）。 */
  onOpenMainMenu: () => void = () => {};
  /** 关闭结果浮层。 */
  onClose: () => void = () => {};

  /** 描边配置；宽度为 0 时不画。 */
  private borderOptions(): BorderOptions {
    if (this.menuBorderWidth <= 0) {
      return { width: 0 };
    }
    return { width: this.menuBorderWidth, color: this.menuBorderColor };
  }

  build() {
    // 原来这两块是页面根 Stack 的两个直接子节点、各自满屏叠加；抽成组件后
    // 用一个满屏 Stack 还原同样的叠加关系（`build()` 只允许一个根节点）。
    Stack() {
      Row() {
      // 上游 `ReadBookSearchBar.kt:41-91`：`AppFloatingActionButton` 没传 size，
      // 用 M3 默认 56dp；底色 `surfaceContainerLow`（= 菜单容器色），图标色 `onSurfaceVariant`；
      // 带 FAB 阴影、没有描边（`border` 默认 null）。
      // 「跟随阅读背景」档下 `surfaceContainerLow` 就是纸色（`ReadBookColorTheme.kt:270-284`），
      // 与正文同色，全靠 elevation 6dp 托起。实测 `.shadow` 在深色纸面上采样与背景同值
      // （#1A1A1A），看不出边界，所以按任务书 7.1 的退化条款改用淡描边，不同时上两样。
      if (this.navIndex > 0) {
        Stack({ alignContent: Alignment.Center }) {
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.menuForeground)
        }
        .width(56).height(56).borderRadius(28)
        .backgroundColor(this.menuContainerColor)
        .border({ width: 1, color: this.menuOutlineColor })
        .onClick(() => this.onPrevious())
        .accessibilityText(Strings.get('a11y_previous_result'))
      }
      Blank().layoutWeight(1)
      if (this.navIndex < this.navCount - 1) {
        Stack({ alignContent: Alignment.Center }) {
          Image($r('app.media.reader_arrow_forward')).width(20).height(20).fillColor(this.menuForeground)
        }
        .width(56).height(56).borderRadius(28)
        .backgroundColor(this.menuContainerColor)
        .border({ width: 1, color: this.menuOutlineColor })
        .onClick(() => this.onNext())
        .accessibilityText(Strings.get('a11y_next_result'))
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .hitTestBehavior(HitTestMode.Transparent)

    // 结果条贴屏幕底部（上游 SearchBottomMenuContent 在底栏位置），
    // 所以外面套一层满高 Column + Blank 把内容推到底，不能靠 alignSelf 居中。
    Column() {
      Blank().layoutWeight(1)
      // 上游 `ReadBookMenuBarSearch.kt`：父 Column 给 `padding(top = 12, horizontal = 16)`，
      // 即结果条占满屏宽减 32vp，不再是本地的 88% 居中。
      Column() {
        // 信息 pill：上游 `SearchPillSurface` 高 40、圆角 16、`surfaceContainerLow` 底
        // （= 菜单容器色）、横向内边距 12。N/M 用 `labelSmallEmphasized` = 11sp。
        Row() {
          Text((this.navIndex + 1).toString() + ' / ' + this.navCount.toString())
            .fontSize(LABEL_SMALL).fontColor(this.menuForeground)
          Blank().width(8)
          // 百分比徽标走上游 `TextCard` 默认值：11sp、圆角 8、内边距 H8 V4、底色 `surfaceContainer`
          // （本地取菜单背景色近似，容器色是 surfaceContainerLow，低一档）。
          Text(Math.round((this.navIndex + 1) * 100 / this.navCount).toString() + '%')
            .fontSize(LABEL_SMALL).fontColor(this.menuAccentColor)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(this.menuBaseColor).borderRadius(8)
          Blank().width(16)
          // 分隔线：上游 `outlineVariant` 实色，深色下约 40% 量级。
          Column().width(1).height(8).backgroundColor(this.menuOutlineColor)
          Blank().width(16)
          Text(this.navTitle)
            .fontSize(LABEL_SMALL).fontColor(this.menuForeground).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        }
        .width('100%').height(40).padding({ left: 12, right: 12 })
        .backgroundColor(this.menuContainerColor).borderRadius(16)
        .border(this.borderOptions())

        // 三枚按钮：权重 2 : 1 : 0.55（上游 SearchBottomMenuContent）。
        // 图标色走上游 `primary`（本地强调色），文字 `onSurfaceVariant`（本地前景色）、13sp。
        Row({ space: 8 }) {
          Row({ space: 8 }) {
            Image($r('app.media.app_search')).width(16).height(16).fillColor(this.menuAccentColor)
            Text('所有结果').fontSize(LABEL_MEDIUM).fontColor(this.menuForeground).maxLines(1)
          }
          .layoutWeight(2).height(40).justifyContent(FlexAlign.Center)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.menuContainerColor).borderRadius(16)
          .border(this.borderOptions())
          .onClick(() => this.onOpenAllResults())

          // 上游这枚按钮带「主菜单」文字，不只是纯图标。
          Row({ space: 8 }) {
            Image($r('app.media.app_more')).width(16).height(16).fillColor(this.menuAccentColor)
            Text(Strings.get('main_menu')).fontSize(LABEL_MEDIUM).fontColor(this.menuForeground).maxLines(1)
          }
          .layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.menuContainerColor).borderRadius(16)
          .border(this.borderOptions())
          .onClick(() => this.onOpenMainMenu())

          Row() {
            AppGlyph({ name: 'profileClose', glyphSize: 16, tint: this.menuAccentColor })
          }
          .layoutWeight(0.55).height(40).justifyContent(FlexAlign.Center)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.menuContainerColor).borderRadius(16)
          .border(this.borderOptions())
          .onClick(() => this.onClose())
          .accessibilityText(Strings.get('exit'))
        }
        .width('100%').margin({ top: 8 })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .margin({ top: 12, bottom: 24 })
    }
    .width('100%').height('100%')
    .alignItems(HorizontalAlign.Center)
    .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%').height('100%')
  }
}
