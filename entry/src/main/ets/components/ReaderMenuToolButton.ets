/*
 * 阅读菜单工具按钮。
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage）：这两个 struct 自包含、
 * 只依赖 @Prop 入参与两个主题色 @StorageProp，不碰 ReaderPage 的任何内部状态，
 * 抽出来不改变渲染结果。
 *
 * 上游对应物：`ui/book/read/ReadBookMenuBarTool.kt`
 *   - `:326 ToolButtonItem`     —— 整块按钮（容器 + 角标 + 标签 + 点击/长按）
 *   - `:391 ToolButtonContent`  —— 图标本体（按 action id 选图标）
 * 上游 `:337` 传 badge 计数、`:410-431` 画右上角红色角标、`:427` 角标配色取
 * `colorScheme.error` / `onError`。
 */

import { LABEL_SMALL } from './typography/TypographyTokens';
import { ReaderControlKind } from '../data/repository/ReaderSettingsRepository';

@Component
export struct ReaderBottomAction {
  // 角标配色上游 `ReadBookMenuBarTool.kt:427`：底色 colorScheme.error、文字 onError。
  @StorageProp('themeColorError') themeColorError: string = '#FFB4AB';
  @StorageProp('themeColorOnError') themeColorOnError: string = '#690005';
  @Prop kind: ReaderControlKind = 'catalog';
  @Prop label: string = '';
  @Prop showLabel: boolean = true;
  @Prop active: boolean = false;
  @Prop iconStyle: number = 1;
  /** 右上角红色数字角标；0 不显示。上游 `ReadBookMenuBarTool.kt:337`/`:410-431`。 */
  @Prop badgeCount: number = 0;
  /** 菜单前景色（文字与图标），由 ReaderPage 按菜单配色折算后传入。 */
  @Prop menuForeground: string = '#D5C2C6';
  /** 菜单强调色（选中态），由 ReaderPage 按菜单配色折算后传入。上游 `ReadBookConfig.kt:542` 日间默认 `#EEEFE3`。 */
  @Prop menuAccent: string = '#EEEFE3';
  /** 项容器底色（未选中），见 readerMenuItemFill。 */
  @Prop itemFill: string = '#00000000';
  /** 项容器底色（选中），见 readerMenuSelectedFill。 */
  @Prop itemFillSelected: string = '#00000000';
  /** 描边色（iconStyle === 2 时用），由 ReaderPage 传 menuForegroundAlpha('73')。 */
  @Prop menuForegroundAlpha: string = '#73D5C2C6';
  /** 按钮内层尺寸；上游 `ReadBookMenuBarBottom.kt:245`（玻璃 48 / 普通 40）。 */
  @Prop outerSize: number = 40;
  onSelect: () => void = () => {};
  onLongSelect: () => void = () => {};

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        ReaderControlGlyph({ kind: this.kind, glyphSize: 20, active: this.active, menuForeground: this.menuForeground, menuAccent: this.menuAccent })
        // 角标贴图标右上角，红色圆角底、白字；上游 `ReadBookMenuBarTool.kt:410-431`
        // 用 `Alignment.TopEnd` + `RoundedCornerShape(8.dp)` + `padding(horizontal 4, vertical 1)`。
        if (this.badgeCount > 0) {
          Text(`${this.badgeCount}`)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorOnError)
            .backgroundColor(this.themeColorError).borderRadius(8)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .align(Alignment.TopEnd)
        }
      }.width(this.outerSize).height(this.outerSize)
        .backgroundColor(this.active ? this.itemFillSelected : this.itemFill)
        .border({ width: this.iconStyle === 2 ? 1 : 0, color: this.menuForegroundAlpha })
        .borderRadius(this.outerSize / 2)
      if (this.showLabel) {
        // 上游 `ReadBookMenuBarTool.kt:355-364`：`labelSmall` = 11sp，单行、居中。
        // 上游那层还带 `unbounded = true`（文字可横向溢出父宽），ArkUI 没有等价物；
        // 本地按钮是 40/48 定宽 + SpaceBetween，真放开会让相邻文字互相压，本批不做。
        // 实测 11 号在 40vp 按钮里「自动翻页」只能显示三个字（被裁），退到 10 号。
        Text(this.label)
          .fontSize(LABEL_SMALL)
          .fontColor(this.menuForeground)
          .maxLines(1)
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ top: 2 })
      }
    }.layoutWeight(1).padding({ top: 3, bottom: 3 })
      .parallelGesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => { this.onLongSelect(); }))
      .onClick(() => this.onSelect())
      // 无障碍文字：上游 `ReadBookMenuBarTool.kt:326-395` 给每个工具按钮传
      // `contentDescription = button.description`（与显示标签同源）。
      // 本地浮动图标按钮早就有同一行（`readerFloatingIconButton`），底栏漏了。
      .accessibilityText(this.label.length > 0 ? this.label : this.kind)
      // 稳定 id：`uitest dumpLayout` 不导出 accessibilityText（实测 text 与 description
      // 两个字段都拿不到），纯图标按钮因此没法按标识定位，自动化只能手点坐标。
      // id 会落到 dump 的 id / key 字段，`scripts/emu-nav.py` 的 LABEL_KEYS 含 key，
      // 于是 `emu.sh route` 能按 `reader_action_<kind>` 精确回放。
      .id(`reader_action_${this.kind}`)
  }
}

@Component
export struct ReaderControlGlyph {
  @Prop kind: ReaderControlKind = 'catalog';
  @Prop glyphSize: number = 20;
  @Prop active: boolean = false;
  /** 菜单前景色（文字与图标），由 ReaderPage 按菜单配色折算后传入。 */
  @Prop menuForeground: string = '#D5C2C6';
  /** 菜单强调色（选中态），由 ReaderPage 按菜单配色折算后传入。上游 `ReadBookConfig.kt:542` 日间默认 `#EEEFE3`。 */
  @Prop menuAccent: string = '#EEEFE3';

  build() {
    if (this.kind === 'search') {
      Image($r('app.media.reader_search')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'catalog') {
      Image($r('app.media.reader_toc')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'settings') {
      Image($r('app.media.reader_settings')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'autoPage') {
      Image(this.active ? $r('app.media.reader_pause') : $r('app.media.reader_play'))
        .width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'addBookmark') {
      Image($r('app.media.app_bookmark')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'theme') {
      Image($r('app.media.app_daynight')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'prev_chapter') {
      Image($r('app.media.app_previous')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'next_chapter') {
      Image($r('app.media.reader_arrow_forward')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'replace' || this.kind === 'replace_badge') {
      Image($r('app.media.profile_find_replace')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'charset' || this.kind === 'translate') {
      Image($r('app.media.reader_translate')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'more_actions' || this.kind === 'source_custom_button') {
      Image($r('app.media.reader_more')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'download' || this.kind === 'audio_download') {
      Image($r('app.media.app_download')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'refresh' || this.kind === 'refresh_current') {
      Image($r('app.media.app_refresh')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'change_source') {
      Image($r('app.media.app_swap')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'toc_rule') {
      // 上游 `ReadMenuActionDefs.kt:156-159` 用 `Icons.AutoMirrored.Filled.Toc`（目录列表形）。
      // `profile_rule` 是「规则/订阅」图标，语义不符，改用与目录按钮共用的 `reader_toc`。
      Image($r('app.media.reader_toc')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'ai_summary' || this.kind === 'ai_cast') {
      Image($r('app.media.profile_auto_awesome')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'ai_rewrite') {
      Image($r('app.media.app_edit')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'multi_role_read' || this.kind === 'multi_role_cast') {
      Image($r('app.media.app_group')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'cast_table') {
      Image($r('app.media.app_list')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else if (this.kind === 'eye_protection') {
      Image($r('app.media.app_visibility')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    } else {
      Image($r('app.media.reader_voice')).width(this.glyphSize).height(this.glyphSize).fillColor(this.active ? this.menuAccent : this.menuForeground)
    }
  }
}
