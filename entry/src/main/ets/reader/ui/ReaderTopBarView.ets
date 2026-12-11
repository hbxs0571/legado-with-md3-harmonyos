// 批12：从 pages/ReaderPage.ets 抽出的阅读页视图族（全局 @Builder）。
//
// 这些 @Builder 只读页面状态、不持有页面字段，搬成全局 @Builder 后由调用方组一个
// deps 对象传入即可——不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。

import { ReaderControlGlyph } from '../../components/ReaderMenuToolButton';
import { ReaderBottomActionConfig } from '../../data/repository/ReaderSettingsRepository';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController';
import { ReaderTopActionController } from '../core/menu/ReaderTopActionController';

/** 视图族需要的页面状态与回调。 */
export interface ReaderTopBarViewDeps {
  readerMenuStyleControllerLogic: ReaderMenuStyleController;
  readerTopActionControllerLogic: ReaderTopActionController;
  themeColorSecondary: string;
}

/**
 * 合并胶囊里的按钮分隔线，对齐上游 `ReadBookMenuBarTitle.kt:747-756` `MergedGlassDivider`：
 * 宽 1vp、高 20vp、前景色 15% 透明度，且不参与无障碍朗读。
 */
@Builder
export function readerMergedGlassDivider(deps: ReaderTopBarViewDeps) {
  Column()
    .width(1).height(20)
    .backgroundColor(deps.readerMenuStyleControllerLogic.readerMenuForegroundAlpha('26'))
    .accessibilityLevel('no')
}

/**
 * 顶栏动作按钮。图标配色对齐上游 `titleBarIconStyle`：
 * 0 纯色（透明底）、1 色调（surfaceContainerLow 底）、2 描边（1vp 半透明边）。
 */
@Builder
export function topActionButton(deps: ReaderTopBarViewDeps, action: ReaderBottomActionConfig) {
  Stack({ alignContent: Alignment.Center }) {
    ReaderControlGlyph({ kind: deps.readerTopActionControllerLogic.getTopActionKind(action.id), glyphSize: 20, active: deps.readerTopActionControllerLogic.isReaderActionActive(action.id), menuForeground: deps.readerMenuStyleControllerLogic.readerMenuForeground(), menuAccent: deps.readerMenuStyleControllerLogic.readerMenuAccentTint() })
  }
  .width(deps.readerMenuStyleControllerLogic.readerTopBarButtonOuterSize()).height(deps.readerMenuStyleControllerLogic.readerTopBarButtonOuterSize())
  .borderRadius(deps.readerMenuStyleControllerLogic.readerTopBarButtonOuterSize() / 2)
  .backgroundColor(deps.readerMenuStyleControllerLogic.readerTopBarMergeEnabled() ? Color.Transparent : deps.readerMenuStyleControllerLogic.readerTopBarButtonFillColor(deps.readerTopActionControllerLogic.isReaderActionActive(action.id)))
  .border({
    width: deps.readerMenuStyleControllerLogic.readerTopBarMergeEnabled() ? 0 : deps.readerMenuStyleControllerLogic.readerTopBarButtonBorderWidth(deps.readerTopActionControllerLogic.isReaderActionActive(action.id)),
    color: deps.readerTopActionControllerLogic.isReaderActionActive(action.id) ? deps.themeColorSecondary : deps.readerMenuStyleControllerLogic.readerMenuForegroundAlpha('73')
  })
  // 上游 `ReadBookMenuBarTitle.kt:945`/`:959` 的 `contentDescription = def.label`，
  // 即按钮的动作名（目录、搜索、朗读……），本地同一份 label 已由 getBottomActionLabel 提供。
  .accessibilityText(deps.readerTopActionControllerLogic.getBottomActionLabel(deps.readerTopActionControllerLogic.getTopActionKind(action.id)))
  .onClick(() => {
    deps.readerTopActionControllerLogic.selectBottomAction(deps.readerTopActionControllerLogic.getTopActionKind(action.id));
  })
}

/**
 * 顶栏右侧动作区。合并模式下按上游 `ReadBookMenuBarTitle.kt:973-996` 收进一个胶囊容器；
 * 非合并模式逐个按钮独立排列。
 */
@Builder
export function readerTopActionGroup(deps: ReaderTopBarViewDeps) {
  if (deps.readerMenuStyleControllerLogic.readerTopBarMergeEnabled()) {
    // 上游 `ReadBookMenuBarTitle.kt:823-900` `MenuTitleBarMergedGlassButton`：
    // 40dp 高胶囊内 `actions.forEachIndexed` 逐个排，**相邻按钮之间插一条 1×20dp 分隔线**
    // （`:747-756` `MergedGlassDivider`，alpha 0.15）。这里同口径：按钮之间插分隔线。
    Row() {
      ForEach(deps.readerTopActionControllerLogic.getVisibleTopActions(), (action: ReaderBottomActionConfig, index: number) => {
        if (index > 0) {
          readerMergedGlassDivider(deps)
        }
        topActionButton(deps, action)
      }, (action: ReaderBottomActionConfig) => action.id)
    }
    .height(40).borderRadius(20).margin({ left: 6 })
    .backgroundColor(deps.readerMenuStyleControllerLogic.readerTopBarButtonFillColor())
    .border({ width: deps.readerMenuStyleControllerLogic.readerTopBarButtonBorderWidth(), color: deps.readerMenuStyleControllerLogic.readerMenuForegroundAlpha('73') })
  } else {
    // 非合并模式：上游 `ReadBookMenuBarTitle.kt:975-985` 是 `spacedBy(6.dp)` 逐个独立排列，
    // 间距由 Row 的 spacedBy 提供，按钮自身不带外边距。
    Row({ space: 6 }) {
      ForEach(deps.readerTopActionControllerLogic.getVisibleTopActions(), (action: ReaderBottomActionConfig) => {
        topActionButton(deps, action)
      }, (action: ReaderBottomActionConfig) => action.id)
    }
  }
}
