/**
 * 划词菜单视图（从 ReaderPage 抽出的全局 @Builder 族，批12 判据③）。
 *
 * 搬出理由：`@Builder` 原本只能写在 struct 内，导致页面无法压到 3000 行以内。
 * ArkUI 的全局 `@Builder`（顶格 `@Builder export function`）可以跨文件 export/import
 * 后直接调用（已用探针实测通过），因此把「只依赖若干状态 + 若干回调」的视图整族搬走，
 * 不必改成子组件、也不引入新的 @Prop/@Link，视图结构与参数值一字未改。
 *
 * 上游对应物：`ui/book/read/TextActionSelectionMenu.kt`（展开态 MultiLineMenuView
 * :311-352 / 折叠态 QuickMenuView :354-418 / 更多弹层 MoreMenuView :469-547）。
 */

import { AppGlyph } from '../../components/AppGlyph';
import { LengthMetrics } from '@kit.ArkUI';
import { Strings } from '../../lib/Strings';
import { LABEL_MEDIUM, LABEL_SMALL_EMPHASIZED } from '../../components/typography/TypographyTokens';
import { ReaderSelectionMenuItem } from '../../data/model/ReaderSelectionMenu';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController.ets';
import { ReaderSelectionMenuController } from '../core/selection/ReaderSelectionMenuController.ets';
import { ReaderCanvasRenderController } from '../core/canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasSelectionController } from '../core/canvas/ReaderCanvasSelectionController.ets';

/** 划词菜单族所需的全部外部输入。页面每次 build 现算一份传入。 */
export interface ReaderSelectionMenuViewDeps {
  /** 展开态（多行平铺卡片）还是折叠态（一行快捷条）。 */
  expandTextMenu: boolean;
  /** 条目是否显示图标（菜单设置项）。 */
  showSelectMenuIcon: boolean;
  /** 折叠态的「更多」二级弹层是否打开。 */
  moreVisible: boolean;
  /** 正文内容宽（卡片最大宽度按它算）。 */
  contentWidth: number;
  menuStyle: ReaderMenuStyleController;
  selectionMenu: ReaderSelectionMenuController;
  canvasRender: ReaderCanvasRenderController;
  canvasSelection: ReaderCanvasSelectionController;
  /** 进菜单管理。 */
  onOpenSettings: () => void;
  /** 二级弹层开合（页面持有该状态）。 */
  onMoreVisibleChange: (next: boolean) => void;
}

/**
 * 划词菜单条目的图标，逐项对齐上游 `TextActionSelectionMenu.kt:583-601` 的
 * `ActionMenuItem.builtInIcon()` 十四支 when 分支：
 * 复制→ContentCopy、分享→Share、浏览器→Language、朗读→VolumeUp、书签→Bookmark、
 * 划线/笔记→BorderColor、字典→MenuBook、替换→FindReplace、编辑→Edit、
 * AI 净化与 AI 改写共用 SmartToy、全文搜索→Search、
 * 插入(前)→QueueMusic、插入(后)→PlaylistAdd。
 * 颜色取 onSurface（本地 readerMenuForeground），尺寸由调用方给：
 * 展开/折叠态条目 16（上游 `:437-462` SelectionMenuIconColumn），更多弹层 20（上游 `:556-573` MoreMenuItem）。
 */
@Builder
export function readerSelectionMenuIcon(deps: ReaderSelectionMenuViewDeps, id: string, glyphSize: number) {
  if (id === 'menu_copy') {
    Image($r('app.media.reader_menu_copy')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_share_str') {
    Image($r('app.media.reader_menu_share')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_browser') {
    Image($r('app.media.reader_menu_language')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_aloud') {
    Image($r('app.media.reader_menu_volume_up')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_bookmark') {
    Image($r('app.media.reader_menu_bookmark')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_mark') {
    Image($r('app.media.reader_menu_border_color')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_dict') {
    Image($r('app.media.reader_menu_book')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_replace') {
    Image($r('app.media.reader_menu_find_replace')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_edit') {
    Image($r('app.media.reader_menu_edit')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_ai_clean' || id === 'menu_ai_rewrite') {
    // 上游两项共用 Icons.Outlined.SmartToy。
    Image($r('app.media.reader_menu_smart_toy')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_search_content') {
    Image($r('app.media.reader_menu_search')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_insert_bgm_before') {
    // 上游注释：两个都是音乐图标，前/后靠文案区分。
    Image($r('app.media.reader_menu_queue_music')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else if (id === 'menu_insert_bgm_after') {
    Image($r('app.media.reader_menu_playlist_add')).width(glyphSize).height(glyphSize).fillColor(deps.menuStyle.readerMenuForeground())
  } else {
    Blank().width(glyphSize).height(glyphSize)
  }
}

/**
 * 划词菜单条目（展开态与折叠态共用一套形状）。
 * 对齐上游 `TextActionSelectionMenu.kt:311-352`：`Column` 竖排居中，图标在上、
 * `Spacer(4.dp)` 之后是 `labelMedium` = 13sp 的文字；展开态条目内边距 `verticalPadding = 12.dp`。
 * 折叠态首项左距 16dp、其余 10dp，右端统一 8dp（`QuickMenuView` 的 itemsIndexed），由 `firstIndex` 传入。
 */
@Builder
export function selectionMenuColumnItem(deps: ReaderSelectionMenuViewDeps, item: ReaderSelectionMenuItem, verticalPadding: number, endPadding: number,
  firstIndex: number = -1) {
  Column() {
    if (deps.showSelectMenuIcon) {
      readerSelectionMenuIcon(deps, item.id, 16)
      // 上游 Spacer(4.dp)：图标在上、文字在下。
      Blank().height(4)
    }
    Text(item.title)
      .fontSize(LABEL_MEDIUM)
      .fontColor(deps.menuStyle.readerMenuForeground())
      .maxLines(1)
  }
  .padding({
    left: firstIndex < 0 ? 0 : (firstIndex === 0 ? 16 : 10),
    right: endPadding,
    top: verticalPadding,
    bottom: verticalPadding
  })
  .alignItems(HorizontalAlign.Center)
  .onClick(() => deps.selectionMenu.runSelectionMenuAction(item.id))
}

/**
 * 「更多」二级弹层（上游 `TextActionSelectionMenu.kt:469-547 MoreMenuView`）。
 *
 * 结构：顶部返回箭头行 → 0.8 宽分隔线 → 折叠项列表（最高 240dp，可竖滚）→
 * 0.8 宽分隔线 → 「编辑菜单项」行（进菜单管理）。
 */
@Builder
export function readerSelectionMoreMenu(deps: ReaderSelectionMenuViewDeps) {
  // 外层只负责给投影留边（menuShadowPadding = 12dp），底色与圆角在内层卡片上。
  Column() {
    Column() {
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(deps.menuStyle.readerMenuForeground())
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })
      .onClick(() => { deps.onMoreVisibleChange(false); })
      .accessibilityText(Strings.get('back'))
      Row().width('80%').height(1).backgroundColor(deps.menuStyle.readerMenuForegroundAlpha('66'))
      Scroll() {
        Column() {
          ForEach(deps.selectionMenu.collapsedSelectionMenuItems(), (item: ReaderSelectionMenuItem) => {
            // 这一层上游是横排（MoreMenuView :500-520），不要跟着主卡改成竖排。
            Row() {
              if (deps.showSelectMenuIcon) { readerSelectionMenuIcon(deps, item.id, 20) }
              Text(item.title).fontSize(LABEL_MEDIUM).fontColor(deps.menuStyle.readerMenuForeground())
                .margin({ left: deps.showSelectMenuIcon ? 12 : 0 })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => deps.selectionMenu.runSelectionMenuAction(item.id))
          }, (item: ReaderSelectionMenuItem) => `more-${item.id}-${deps.showSelectMenuIcon}`)
        }
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .constraintSize({ maxHeight: 240 })
      .align(Alignment.Top)
      Row().width('80%').height(1).backgroundColor(deps.menuStyle.readerMenuForegroundAlpha('66'))
      Row() {
        AppGlyph({ name: 'settings', glyphSize: 20, tint: deps.menuStyle.readerMenuForeground() })
        Text(Strings.get('edit_menu_items')).fontSize(LABEL_MEDIUM).fontColor(deps.menuStyle.readerMenuForeground()).margin({ left: 12 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 12 })
      .onClick(() => {
        deps.onMoreVisibleChange(false);
        deps.onOpenSettings();
      })
    }
    .backgroundColor(deps.menuStyle.readerSelectionCardColor())
    .borderRadius(12)
    // 上游 `.width(IntrinsicSize.Max)`（宽度贴合最宽子项）。
    //
    // ArkUI 的 `LayoutPolicy.wrapContent`（common.d.ts:8517）看着等价，但这里不能用：
    // common.d.ts:8474-8480 明写「容器设 wrapContent 且子项全为相对宽度（matchParent）时，
    // 先由有确定尺寸的子项撑开容器；若没有确定尺寸的子项，容器与子项双双为 0」。
    // 本卡片内层子项（返回箭头行、折叠项 Row、编辑菜单项行）全是 `width('100%')`，
    // 两条分隔线是 `width('80%')`，没有一个确定尺寸 → 改 wrapContent 会直接塌成 0 宽。
    //
    // 所以按 IntrinsicSize.Max 的真实语义自己算：量出最宽子项的自然宽度。
    // 每行 = 左右各 16 padding + 可选 20 图标 + 可选 12 间距 + 文字宽度；
    // 返回箭头行只有 20 图标（16+20+16），编辑菜单项行是 20 图标 + 12 + 文字。
    .width(deps.selectionMenu.readerSelectionMoreMenuWidth())
    // 上游 NormalCard(elevation = 6.dp)，无描边。
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 2 })
  }
  // 进出场：上游 `TextActionSelectionMenu.kt:270-283` 的 AnimatedVisibility 给了两条不对称的动画——
  // 进场 fadeIn(tween 360) + scaleIn(0.94f, tween 400)、退场 fadeOut(tween 240) + scaleOut(0.96f, tween 280)，
  // 两边锚点都是 `TransformOrigin(1f, 0.5f)`（右中）。ArkUI 的 `.animation()` 进出同参、表达不了这种不对称，
  // 必须换成 `TransitionEffect.asymmetric(appear, disappear)`（`common.d.ts:5476`）配合外层条件渲染。
  .transition(TransitionEffect.asymmetric(
    TransitionEffect.OPACITY
      .combine(TransitionEffect.scale({ x: 0.94, y: 0.94, centerX: '100%', centerY: '50%' })
        .animation({ duration: 400, curve: Curve.EaseOut }))
      .animation({ duration: 360, curve: Curve.EaseOut }),
    TransitionEffect.OPACITY
      .combine(TransitionEffect.scale({ x: 0.96, y: 0.96, centerX: '100%', centerY: '50%' })
        .animation({ duration: 280, curve: Curve.EaseOut }))
      .animation({ duration: 240, curve: Curve.EaseOut })
  ))
  .constraintSize({ maxWidth: '92%' })
  // 上游 MoreMenuPositionProvider（TextActionSelectionMenu.kt:604-647）把弹层右缘对齐锚点右缘：
  // `x = (anchor.right - popupContentSize.width + shadowPadding)`，锚点就是折叠卡右端的「更多」钮。
  // 本地两张卡同在一个 Column 内，Column 默认 HorizontalAlign.Center，窄弹层会居中而非贴右，
  // 所以这里显式 alignSelf(ItemAlign.End) 让弹层右缘与折叠卡右缘齐平。
  .alignSelf(ItemAlign.End)
  .margin({ top: 6 })
}

@Builder
export function readerMarkingSelectionMenu(deps: ReaderSelectionMenuViewDeps) {
  Column() {
    if (deps.expandTextMenu) {
      // 展开态：多行平铺卡片（上游 TextActionSelectionMenu.kt:166-190 + MultiLineMenuView :311-352）。
      // 条目竖排（图标在上、文字在下）、横向 8dp 排开，整卡最高 300dp 超出内部竖滚。
      Column() {
        Scroll() {
          // 上游 MultiLineMenuView（TextActionSelectionMenu.kt:317-322）用
          // `horizontalArrangement = Arrangement.spacedBy(8.dp)`、
          // `verticalArrangement = Arrangement.spacedBy(0.dp)`，横向 8、纵向 0。
          Flex({
            wrap: FlexWrap.Wrap,
            justifyContent: FlexAlign.Center,
            space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(0) }
          }) {
            ForEach(deps.selectionMenu.resolveSelectionMenuItems(), (item: ReaderSelectionMenuItem) => {
              selectionMenuColumnItem(deps, item, 12, 8)
            }, (item: ReaderSelectionMenuItem) =>
              `${item.id}-${deps.showSelectMenuIcon}-${deps.expandTextMenu}-${deps.moreVisible}`)

            // 上游 MultiLineMenuView 末尾追加的「编辑菜单项」行（:330-350）。
            Row() {
              AppGlyph({ name: 'settings', glyphSize: 16, tint: deps.menuStyle.readerMenuForeground() })
              // 上游 MultiLineMenuView :348 用 labelSmallEmphasized（11sp Medium）。
              Text(Strings.get('edit_menu_items')).fontSize(LABEL_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
                .fontColor(deps.menuStyle.readerMenuForeground()).margin({ left: 6 })
            }
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onClick(() => {
              deps.canvasSelection.setCanvasSelectionMenuVisible(false);
              deps.canvasSelection.animateCanvasSelectionMenu(false);
              deps.canvasRender.paintReaderCanvas();
              deps.onOpenSettings();
            })
          }
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        // 卡片本体宽度口径照上游 `menuCardWidth = 屏幕宽 - 32`（TextActionSelectionMenu.kt:107）。
        .constraintSize({ maxHeight: 300, maxWidth: Math.max(160, deps.contentWidth - 32) })
        .backgroundColor(deps.menuStyle.readerSelectionCardColor())
        .borderRadius(12)
        // 上游 NormalCard(elevation = 12.dp, cornerRadius = 12.dp)，没有描边；
        // ArkUI 的 shadow 是单层，取半径 12、向下偏移 4 的投影近似 Compose 的 elevation。
        .shadow({ radius: 12, color: '#40000000', offsetX: 0, offsetY: 4 })
      }
      // 注：上游在这一层还有 `menuShadowPadding = 12dp` 给投影留边。本地改走描边后不需要，
      // 加了反而会把卡片再缩一圈、并让它在选区上方多顶 12vp。
    } else {
      // 折叠态：一行可横向滚动的快捷条 + 右端分隔线 + 三点钮
      // （上游 TextActionSelectionMenu.kt:354-418 QuickMenuView）。
      // 外面这层 Column 不能省：挂载点是 position 定位、宽度撑满整屏，
      // 只有 Column{ Row } 这种嵌套才让卡片收缩到内容宽（实测省掉它卡片会拉满 1280px）。
      Column() {
        Row() {
          Scroll() {
            Row() {
              ForEach(deps.selectionMenu.resolveSelectionMenuItems(), (item: ReaderSelectionMenuItem, index: number) => {
                selectionMenuColumnItem(deps, item, 12, 8, index)
              }, (item: ReaderSelectionMenuItem) =>
                `${item.id}-${deps.showSelectMenuIcon}-${deps.expandTextMenu}-${deps.moreVisible}`)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .align(Alignment.Start)
          // 折叠态一行：条目区吃掉剩余宽度，条目多了在内部横向滚动。
          //
          // 上游是 `LazyRow(Modifier.weight(1f, fill = false))`（TextActionSelectionMenu.kt:368）：
          // 占满剩余宽度但不强制撑开，放不下就在内部滚。
          // ArkUI 这里不能直接用 layoutWeight(1)——父 Row 是 wrapContent 宽度，layoutWeight
          // 会让整行拉到满屏；也不能只靠 flexShrink(1)——Scroll 的内容宽是内在宽度，
          // 收缩不生效（实测条目区吃满 1224px，右端分隔线与三点钮被挤到 1266 之外）。
          // 所以按「卡片上限 − 右端控件宽」给出确定上限，与 weight(1f, fill = false) 同语义。
          .constraintSize({ maxWidth: deps.selectionMenu.readerSelectionQuickItemsMaxWidth() })
        if (deps.selectionMenu.resolveSelectionMenuItems().length > 0) {
          // 右端分隔线：高 20dp、宽 1dp、40% 透明（上游 `outlineVariant.copy(alpha = 0.4f)`）。
          Row().width(1).height(20).backgroundColor(deps.menuStyle.readerMenuForegroundAlpha('66'))
        }
        Row() {
          AppGlyph({
            name: deps.selectionMenu.hasCollapsedSelectionMenuItem() ? 'more' : 'settings',
            glyphSize: 16,
            tint: deps.menuStyle.readerMenuForeground()
          })
        }
        // 有折叠项时点开更多，否则去菜单管理（上游 onMoreClick / onSettingsClick）
        .padding({ left: 12, right: 16, top: 12, bottom: 12 })
        .onClick(() => {
          if (deps.selectionMenu.hasCollapsedSelectionMenuItem()) {
            deps.onMoreVisibleChange(true);
          } else {
            deps.onOpenSettings();
          }
        })
        // 上游取 TextActionSelectionMenu.kt:412 if (hasMore) more_menu else setting
        .accessibilityText(deps.selectionMenu.hasCollapsedSelectionMenuItem() ? Strings.get('more_menu') : Strings.get('setting'))
      }
      .backgroundColor(deps.menuStyle.readerSelectionCardColor())
      .borderRadius(12)
      // 卡片按内容自适应宽度，只夹在屏幕内。
      // 上游 `QuickMenuView` 是 `Row(wrapContentWidth)` + `LazyRow(weight(1f, fill = false))`
      // （TextActionSelectionMenu.kt:366-371）：卡片自然宽度等于条目总宽，条目放不下时
      // 由 LazyRow 内部横向滚动，卡片本身不被压缩。
      // 这里原先按 `readerContentWidth * 0.92` 夹，凭空少了 8%，实测 7 项时第 7 项
      // 「字典」只露出 18px（dumpLayout bounds [1216,1139][1234,1192]），与上游不符。
      // 改为只留左右各 8vp 余量，超出才交给 Scroll 滚动。
      .constraintSize({ maxWidth: Math.max(200, deps.contentWidth - 16) })
      // 上游 elevation 6.dp（折叠态比展开态低一档），无描边。
      .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 2 })
      // 二级弹层打开时主卡缩到 0.96、透明度 0.82。上游 quickMenuScale tween(400)、
      // quickMenuAlpha tween(360)，锚点 TransformOrigin(1f, 0.5f) 即右端中点。
      // ArkUI 的 .animation() 只作用于它前面那段属性，所以缩放与透明度各挂一条，
      // 分别取 400 与 360，与上游两个时长一一对应。
      .scale({
        x: deps.moreVisible ? 0.96 : 1,
        y: deps.moreVisible ? 0.96 : 1,
        centerX: '100%',
        centerY: '50%'
      })
      .animation({ duration: 400, curve: Curve.EaseOut })
      .opacity(deps.moreVisible ? 0.82 : 1)
      .animation({ duration: 360, curve: Curve.EaseOut })
      }
    }
    if (!deps.expandTextMenu && deps.moreVisible) {
      readerSelectionMoreMenu(deps)
    }
  }
}
