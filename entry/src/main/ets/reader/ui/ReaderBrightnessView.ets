// 批12：从 pages/ReaderPage.ets 抽出的阅读页视图族（全局 @Builder）。
//
// 这些 @Builder 不持有页面字段，搬成全局 @Builder 后由调用方组一个 deps 对象传入即可——
// 不改子组件、不引入 @Prop/@Link，渲染结构逐字不变。

import { Strings } from '../../lib/Strings';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController';
import { ReaderWindowController } from '../core/window/ReaderWindowController';

/** 亮度条需要的页面状态与回调（不含会随点击变化的选中态，那些在参数包里）。 */
export interface ReaderBrightnessViewDeps {
  readerMenuStyleControllerLogic: ReaderMenuStyleController;
  themeColorOnSurfaceVariant: string;
  themeColorPrimary: string;
  themeColorSecondary: string;
  windowLogic: ReaderWindowController;
  onBrightnessAutoChange: (auto: boolean) => void;
  onBrightnessVwPosChange: (position: string) => void;
  onReadBrightnessChange: (value: number) => void;
  onBrightnessPreviewChange: (value: number) => void;
}

/**
 * 亮度条的入参包。
 *
 * 调用点必须传**对象字面量**、且字面量里直接写 `this.xxx`：ArkUI 规定 `@Builder`
 * 按值传参时父组件状态变化不会引起 Builder 内部刷新，而单参数对象字面量走按引用传递。
 * 「跟随系统」按钮的选中态、滑块的落盘值都靠这里面的项驱动重绘——漏一项就点不动。
 */
export interface ReaderBrightnessBarParams {
  deps: ReaderBrightnessViewDeps;
  vertical: boolean;
  brightnessAuto: boolean;
  brightnessVwPos: string;
  readBrightness: number;
  /** 拖动中的预览值，-1 表示没有预览（此时显示 `readBrightness`）。 */
  brightnessPreview: number;
}

/**
 * 阅读菜单里的亮度条。上游由 `showBrightnessView` 控制是否显示，"0" 关闭 / "1" 横排 / "2" 竖排；
 * 两处用法：底栏横排 `ReadBookMenuBarBottom.kt:139`、顶栏竖排 `ReadBookMenuBar.kt:250-268`。
 *
 * 上游 `ReadBookMenuBarBottom.kt:376-459` `BrightnessBar` 两个方向都有按钮：
 * - 横排（`vertical = false`）：左「跟随系统」圆形按钮 + 滑块 + 右侧同宽占位；
 * - 竖排（`vertical = true`）：上「跟随系统」+ 滑块（高 168dp）+ 下「左右位置」，整条宽 56dp。
 * 本地原先把按钮全省了，竖排连数值都看不到。
 */
@Builder export function readerBrightnessBar(params: ReaderBrightnessBarParams) {
  if (params.vertical) {
    Column({ space: 10 }) {
      readerBrightnessButton(params, 'auto')
      readerBrightnessSlider(params)
      readerBrightnessButton(params, 'position')
      // 上游 `ReadBookMenuBarBottom.kt:376-459` 竖排只有「按钮 + 滑块 + 按钮」，没有数值文字；
      // 本地原来那块 11 号数值是自造的，已删。删后底部空出约 11vp 属正常。
    }
    // 上游竖排整条宽 `buttonGlassEnabled ? 64.dp : 56.dp`。
    .width(params.deps.readerMenuStyleControllerLogic.readerBottomBarButtonGlassEnabled() ? 64 : 56)
    .padding({ top: 12, bottom: 12, left: 4, right: 4 })
  } else {
    Row({ space: 8 }) {
      readerBrightnessButton(params, 'auto')
      readerBrightnessSlider(params)
      // 上游横排右端是 `Spacer(Modifier.width(buttonSize))`——纯占位，不显示数值。
      Row().width(params.deps.readerMenuStyleControllerLogic.readerBottomBarButtonGlassEnabled() ? 48 : 40)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: 16, right: 16, top: 4, bottom: 4 })
  }
}

/**
 * 亮度条上的圆形按钮。`auto` 切「亮度跟随系统」，`position` 切竖排亮度条贴左/贴右。
 * 上游分别是 `ReadBookIntent.ToggleBrightnessAuto`（`ReadBookViewModel.kt:1007`）与
 * `ConfigUpdate.BrightnessVwPos`（`ReadBookMenuBar.kt:257-259`）。
 */
@Builder export function readerBrightnessButton(params: ReaderBrightnessBarParams, kind: string) {
  // 逐项对齐上游 `ReadBookMenuBarBottom.kt:376-459` 的 `ReadMenuGlassIconButton`：
  // - 尺寸 40dp（液态玻璃 48dp）；
  // - 选中态底色 `secondaryContainer`、1.5dp `secondary` 描边、图标 `primary`；
  // - 未选中无底色无描边、图标 `onSurfaceVariant`。
  // 本地原来只染图标 + 1vp 强调色描边、没有底色，是偏差。
  //
  // 选中态必须从 `params` 现算，不能当参数传进来：`@Builder` 按值传参的标量不会随
  // 父状态刷新，`selected` 会一直停在首次 build 的值（设备上表现为点了不变色）。
  Stack({ alignContent: Alignment.Center }) {
    if (kind === 'auto') {
      Image($r('app.media.profile_auto_awesome')).width(18).height(18)
        .fillColor(params.brightnessAuto ? params.deps.themeColorPrimary : params.deps.themeColorOnSurfaceVariant)
    } else {
      Image($r('app.media.app_swap')).width(18).height(18).fillColor(params.deps.themeColorOnSurfaceVariant)
    }
  }
  .width(params.deps.readerMenuStyleControllerLogic.readerBottomBarButtonGlassEnabled() ? 48 : 40)
  .height(params.deps.readerMenuStyleControllerLogic.readerBottomBarButtonGlassEnabled() ? 48 : 40)
  .borderRadius((params.deps.readerMenuStyleControllerLogic.readerBottomBarButtonGlassEnabled() ? 48 : 40) / 2)
  .backgroundColor(kind === 'auto' && params.brightnessAuto ? params.deps.readerMenuStyleControllerLogic.readerMenuSelectedFill() : Color.Transparent)
  .border({
    width: kind === 'auto' && params.brightnessAuto ? 1.5 : 0,
    color: kind === 'auto' && params.brightnessAuto ? params.deps.themeColorSecondary : Color.Transparent
  })
  .onClick(() => {
    if (kind === 'auto') {
      params.deps.onBrightnessAutoChange(!params.brightnessAuto);
    } else {
      params.deps.onBrightnessVwPosChange(params.brightnessVwPos === '0' ? '1' : '0');
    }
  })
  // 上游取 ReadBookMenuBarBottom.kt:392/416 brightness_follow_system / brightness_bar_position
  .accessibilityText(kind === 'auto' ? Strings.get('flow_sys') : Strings.get('brightness_bar_position'))
}

@Builder export function readerBrightnessSlider(params: ReaderBrightnessBarParams) {
  Slider({
    // 拖动中显示预览值，否则显示已落盘值（上游 sliderValue / brightness 同口径）。
    value: params.brightnessPreview >= 0 ? params.brightnessPreview : params.readBrightness,
    // 上游 `valueRange = 0f..100f`；本地原来写 min:1，比上游少 1 格。
    min: 0,
    max: 100,
    step: 1,
    style: SliderStyle.InSet,
    direction: params.vertical ? Axis.Vertical : Axis.Horizontal
  })
    .layoutWeight(params.vertical ? 0 : 1)
    .width(params.vertical ? 40 : undefined)
    // 上游 `ReadBookMenuBarBottom.kt:376-459` 竖排滑块固定高 168dp，横排跟行高 40dp。
    .height(params.vertical ? 168 : 40)
    .selectedColor(params.deps.readerMenuStyleControllerLogic.readerMenuAccentTint()).trackColor('#5A3F47').blockColor(params.deps.readerMenuStyleControllerLogic.readerMenuAccentTint())
    .trackThickness(6)
    .blockSize({ width: 14, height: 14 })
    // 上游 `updateSliderValue` 里 `if (brightnessAuto) return`，且滑块 `enabled = !brightnessAuto`：
    // 跟随系统亮度时滑块拖不动。
    .enabled(!params.brightnessAuto)
    // 上游 `updateSliderValue` 拖动中只调 `onBrightnessPreview`（直接改窗口亮度，不落盘），
    // 注释原文「如果在这里 onBrightnessChange，会 ANR」；`commitSliderValue` 松手才落盘。
    .onChange((value: number, mode: SliderChangeMode) => {
      const target = Math.max(0, Math.min(100, Math.round(value)));
      if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click) {
        if (params.brightnessAuto) { return; }
        params.deps.onBrightnessPreviewChange(target);
        params.deps.windowLogic.previewReaderBrightness(target);
        return;
      }
      if (mode === SliderChangeMode.End) {
        // 预览值刚在 Moving 里写过，必须从页面读实时值，不能用入参快照。
        const committed = params.brightnessPreview >= 0 ? params.brightnessPreview : target;
        params.deps.onBrightnessPreviewChange(-1);
        if (params.brightnessAuto) { return; }
        params.deps.onReadBrightnessChange(committed);
      }
    })
}
