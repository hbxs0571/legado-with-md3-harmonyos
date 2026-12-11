// 批12：从 pages/ReaderPage.ets 抽出的阅读页视图族（全局 @Builder）。
//
// 这些 @Builder 只读页面状态、不持有页面字段，搬成全局 @Builder 后由调用方组一个
// deps 对象传入即可——不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。

import { ReaderControlGlyph } from '../../components/ReaderMenuToolButton';
import { ReaderControlKind } from '../../data/repository/ReaderSettingsRepository';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController';
import { ReaderTopActionController } from '../core/menu/ReaderTopActionController';

/** 视图族需要的页面状态与回调。 */
export interface ReaderFloatingIconViewDeps {
  readerFloatingIconAlignment: (position: number) => FlexAlign;
  readerFloatingIconCustomUri: (kind: string) => string;
  readerFloatingIconKinds: () => ReaderControlKind[];
  readerFloatingIconOuterSize: () => number;
  readerMenuStyleControllerLogic: ReaderMenuStyleController;
  readerTopActionControllerLogic: ReaderTopActionController;
  themeColorSecondary: string;
}

/**
 * 单个浮动图标。自定义图片走圆形裁切（上游 `ReadBookMenuBarFloating.kt:63-150` 的
 * `AsyncImage(clip = CircleShape)`）；否则用内置字形。液态玻璃开关只影响底色：
 * 打开时用半透明容器，关闭时透明底（对齐上游 `ReadMenuGlassButtonSurface` 的 glassEnabled）。
 */
@Builder
export function readerFloatingIconButton(deps: ReaderFloatingIconViewDeps, kind: ReaderControlKind) {
  Stack({ alignContent: Alignment.Center }) {
    if (deps.readerFloatingIconCustomUri(kind).length > 0) {
      Image(deps.readerFloatingIconCustomUri(kind)).width(24).height(24)
        .objectFit(ImageFit.Cover).borderRadius(12)
    } else {
      ReaderControlGlyph({
        kind: kind,
        glyphSize: 20,
        active: deps.readerTopActionControllerLogic.isReaderActionActive(kind),
        menuForeground: deps.readerMenuStyleControllerLogic.readerMenuForeground(),
        menuAccent: deps.readerMenuStyleControllerLogic.readerMenuAccentTint()
      })
    }
  }
  // 上游 `ReadBookMenuBarFloating.kt:128-135`：`ReadMenuGlassButtonSurface(iconStyle = 1,
  // selected = iconDef.isActive)`，外径取 `outerSize = if (glassEnabled) 48.dp else 40.dp`。
  // 容器色走 `readMenuIconButtonContainerColor(selected, 1)`，即选中 secondaryContainer、
  // 未选中 surfaceContainerLow（本地 `readerMenuItemFill(selected, 1)` 同口径）。
  .width(deps.readerFloatingIconOuterSize()).height(deps.readerFloatingIconOuterSize())
  .borderRadius(deps.readerFloatingIconOuterSize() / 2)
  .backgroundColor(deps.readerMenuStyleControllerLogic.readerMenuItemFill(deps.readerTopActionControllerLogic.isReaderActionActive(kind), 1))
  .border({
    width: deps.readerTopActionControllerLogic.isReaderActionActive(kind) ? 1.5 : 0,
    color: deps.themeColorSecondary
  })
  .margin({ left: 4, right: 4 })
  .onClick(() => deps.readerTopActionControllerLogic.selectBottomAction(kind))
  // 上游取 ReadBookMenuBarTool.kt:326-395 contentDescription = button.description
  .accessibilityText(deps.readerTopActionControllerLogic.getBottomActionLabel(kind))
  .gesture(LongPressGesture({ duration: 500 }).onAction((_event: GestureEvent): void => {
    deps.readerTopActionControllerLogic.longSelectBottomAction(kind);
  }))
}

/** 浮动图标整行，对齐上游 `FloatingIconRow`（`ReadBookMenuBarFloating.kt:63-150`）。 */
@Builder
export function readerFloatingIconRow(deps: ReaderFloatingIconViewDeps, position: number) {
  Row() {
    ForEach(deps.readerFloatingIconKinds(), (kind: ReaderControlKind) => {
      readerFloatingIconButton(deps, kind)
    }, (kind: ReaderControlKind) => kind)
  }
  .width('100%')
  .justifyContent(deps.readerFloatingIconAlignment(position))
  // 上游 `ReadBookMenuBarFloating.kt:100`：`padding(all = 16.dp)`，四边都是 16。
  .padding(16)
}
