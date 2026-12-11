// 批12：从 pages/ReaderPage.ets 抽出的更多操作面板视图族（全局 @Builder）。
//
// 上游对应物：`ui/book/read/ReadBookMenuBarMore.kt` 的 MoreActionsConfigContent（列
// `ReorderableConfigList.kt:63-240` 的 ConfigListEntryRow）与「此操作尚未迁移」提示层。
// 这些 @Builder 只读页面状态、不持有字段，搬成全局 @Builder 后由调用方组 deps 传入，
// 渲染结构逐字不变——不改子组件、不引入 @Prop/@Link。

import { AppGlyph } from '../../components/AppGlyph';
import { ReaderSheetShell } from '../../components/ReaderSheetShell';
import { Strings } from '../../lib/Strings';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, TITLE_LARGE, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import { ReaderMoreActionConfig } from '../../data/repository/ReaderMoreActionsRepository';
import { ReaderMoreActionController } from '../core/menu/ReaderMoreActionController';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController';

/** 视图族需要的页面状态与回调。 */
export interface ReaderMoreActionViewDeps {
  moreActions: ReaderMoreActionController;
  menuStyle: ReaderMenuStyleController;
  draftMoreActions: ReaderMoreActionConfig[];
  moreActionShellTitle: string;
  themeColorOnSurfaceVariant: string;
  themeColorOutlineVariant: string;
  themeColorOnPrimary: string;
  themeColorSurfaceSecondary: string;
  themeColorAccent: string;
  onMoreActionsChange: (actions: ReaderMoreActionConfig[]) => void;
  onConfigVisibleChange: (next: boolean) => void;
  onShellVisibleChange: (next: boolean) => void;
}

/**
 * 配置面板的入参包。
 *
 * 必须只有一个参数、且调用点传**对象字面量**：ArkUI 规定 `@Builder` 按值传参时
 * 父组件状态变化不会引起 Builder 内部刷新（`deps` 是 `readerMoreActionViewDeps()`
 * 现算的快照，`@State draftMoreActions` 改了它也不会变）。单参数对象字面量走的是
 * 按引用传递，才能让可见性开关点下去就重绘。
 */
export interface ReaderMoreActionSheetParams {
  deps: ReaderMoreActionViewDeps;
  draftMoreActions: ReaderMoreActionConfig[];
}

/**
 * 配置行。逐项对齐上游 `ReorderableConfigList.kt:134-240 ConfigListEntryRow`：
 * - 整行透明度 `enabled ? 1 : 0.38`（上游 `alpha`），文字与图标都跟着淡；
 * - `Row(spacedBy 4, padding horizontal 12 vertical 8)`；
 * - 左侧 `Box(30dp)` 内图标 24dp，右端 `Box(32dp)` 内 24dp 拖拽把手；
 * - 右侧是 `SmallOutlinedButton`（32dp 圆形、18dp 图标、outlineVariant 描边），
 *   不是本地原来的 UiSwitchControl——上游这一列只表达「启用/停用」，不改顺序。
 */
@Builder
export function moreActionConfigRow(deps: ReaderMoreActionViewDeps, config: ReaderMoreActionConfig) {
  Row({ space: 4 }) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: deps.moreActions.getMoreAction(config.id)?.glyph ?? 'more', glyphSize: 24,
        tint: deps.menuStyle.readerMenuForeground() })
    }.width(30).height(30)
    Column() {
      Text(deps.moreActions.getMoreAction(config.id)?.label ?? config.id)
        .fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Bold)
        .fontColor(deps.menuStyle.readerMenuForeground())
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      if ((deps.moreActions.getMoreAction(config.id)?.scopeLabel ?? '').length > 0) {
        Text(deps.moreActions.getMoreAction(config.id)?.scopeLabel ?? '')
          .fontSize(BODY_SMALL).fontColor(deps.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      }
      if (deps.moreActions.getMoreAction(config.id)?.migrated === false) {
        Text('未迁移').fontSize(BODY_SMALL).fontColor(deps.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      }
    }.layoutWeight(1).alignItems(HorizontalAlign.Start).padding({ right: 12 })
    // 上游是 `SmallOutlinedButton(icon = Visibility / VisibilityOff)`：32dp 圆形、18dp 图标、
    // outlineVariant 描边，只改启用不改顺序。
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: config.enabled ? 'visibility' : 'visibilityOff',
        glyphSize: 18,
        tint: deps.themeColorOnSurfaceVariant
      })
    }
    .width(32).height(32).borderRadius(16)
    .border({ width: 1, color: deps.themeColorOutlineVariant })
    .accessibilityText(config.enabled ? Strings.get('disable_selection') : Strings.get('enable_selection'))
    .onClick(() => { deps.moreActions.setMoreActionEnabled(config.id, !config.enabled); })
    // 拖拽把手：顺序由 List.onMove 的拖拽手势决定，把手本身只是视觉提示，
    // 所以这里显式关掉命中测试，避免它吃掉半个拖拽手势。
    // 上游 `Box(dragHandleModifier.size(32.dp))` 内 `Icon(Menu, size 24.dp)`。
    Stack({ alignContent: Alignment.Center }) {
      Image($r('app.media.reader_drag_handle')).width(24).height(24)
        .fillColor(deps.themeColorOnSurfaceVariant)
    }.width(32).height(32).hitTestBehavior(HitTestMode.None)
  }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(deps.menuStyle.readerMenuItemFill(false, 1))
    .borderRadius(12)
    .opacity(config.enabled ? 1 : 0.38)
}

@Builder
export function moreActionUnavailableSheet(deps: ReaderMoreActionViewDeps) {
  Stack({ alignContent: Alignment.Center }) {
    Column().width('100%').height('100%').backgroundColor('#66000000')
      .onClick(() => deps.onShellVisibleChange(false))
    Column() {
      Row() {
        Text(deps.moreActionShellTitle).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
          .layoutWeight(1)
        Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').onClick(() => deps.onShellVisibleChange(false))
      }.width('100%').padding({ bottom: 14 })
      Text('此操作尚未迁移，当前不会执行。')
        .fontSize(TITLE_SMALL).fontColor('#B7B8C1').width('100%')
      Row() {
        Text('知道了').fontSize(LABEL_LARGE).fontColor(deps.themeColorOnPrimary)
          .padding({ left: 22, right: 22, top: 10, bottom: 10 })
          .backgroundColor('#B9C6FF').borderRadius(18)
          .onClick(() => deps.onShellVisibleChange(false))
      }.width('100%').justifyContent(FlexAlign.End).margin({ top: 20 })
    }.width('86%').padding(18).backgroundColor(deps.themeColorSurfaceSecondary).borderRadius(20)
  }.width('100%').height('100%')
}

@Builder
export function moreActionConfigurationSheet(params: ReaderMoreActionSheetParams) {
  // 单参数对象字面量 = 按引用传递，`params.draftMoreActions` 变化会驱动本 Builder 重绘。
  // @Builder 体内不能写语句，所以一律写全 `params.deps.xxx`，不先解构到局部变量。
  ReaderSheetShell({
    scrimColor: '#52000000',
    panelColor: '#D91A1B21',
    panelHeight: '62%',
    onDismiss: () => params.deps.onConfigVisibleChange(false)
  }) {
      // 上游 `ReorderableConfigList.kt:63-133` 没有顶部标题行：取消/保存是底部的
      // `ConfirmDismissButtonsRow`，所以这里把原来那行「更多操作配置 / 取消 / 保存」去掉。
      // 上游 MoreActionsConfigContent 用 ReorderableConfigList：右侧可见性按钮 + 右侧拖拽把手，
      // 没有上下箭头。ArkUI 里改为 List + 长按拖拽排序。
      // 注意 onMove 挂在 ForEach 上（不是 List 上），List 只负责提供容器。
      // 也不能用 Scroll 再包 List：两层滚动容器会让 List 拿不到自己的滚动手势，onMove 一起失效。
      // 不调 `editMode(true)`：该 API 自 API 9 起已废弃且无替代物，长按拖拽由 onMove 自身驱动；
      // 批 4 上机实测（`uinput -M -g` 4 秒慢拖）在去掉它之后仍能换序。
      List() {
        ForEach(params.draftMoreActions, (config: ReaderMoreActionConfig) => {
          ListItem() {
            moreActionConfigRow(params.deps, config)
          }.width('100%').margin({ bottom: 8 })
        }, (config: ReaderMoreActionConfig) => `${config.id}#${config.enabled}`)
          .onMove((from: number, to: number) => params.deps.moreActions.moveMoreActionTo(from, to))
      }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, top: 8 })
      // 上游 `ConfirmDismissButtonsRow`：`Row(spacedBy 12, Alignment.End)` +
      // `SecondaryButton(widthIn(min = 88.dp))` + `PrimaryButton(widthIn(min = 88.dp))`，
      // 文字 labelLarge。Secondary 是 OutlinedButton（透明底 + outline 描边 + primary 文字），
      // Primary 是填充按钮（primary 底 + onPrimary 文字）。
      Row({ space: 12 }) {
        Text('取消').fontSize(LABEL_LARGE).fontColor(params.deps.themeColorAccent)
          .constraintSize({ minWidth: 88 }).textAlign(TextAlign.Center)
          .padding({ top: 10, bottom: 10, left: 16, right: 16 })
          .borderRadius(20).border({ width: 1, color: params.deps.themeColorOutlineVariant })
          .onClick(() => params.deps.onConfigVisibleChange(false))
        Text('保存').fontSize(LABEL_LARGE).fontColor(params.deps.themeColorOnPrimary)
          .constraintSize({ minWidth: 88 }).textAlign(TextAlign.Center)
          .padding({ top: 10, bottom: 10, left: 16, right: 16 })
          .borderRadius(20).backgroundColor(params.deps.themeColorAccent)
          .onClick(() => {
            // 保存的是**当前**的草稿（`params.draftMoreActions`），不是打开面板时的快照。
            params.deps.onMoreActionsChange(params.draftMoreActions.map(
              (item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({ id: item.id, enabled: item.enabled })
            ));
            params.deps.onConfigVisibleChange(false);
          })
      }.width('100%').justifyContent(FlexAlign.End)
      .padding({ left: 16, right: 16, top: 8, bottom: 16 })
  }
}
