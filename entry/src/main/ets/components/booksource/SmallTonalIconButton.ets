// 小号 Tonal 图标按钮，对齐上游 `ui/widget/components/button/series/SmallTonalButton.kt`。
//
// 上游口径（`SeriesIconButton.kt` + `SmallTonalButton.kt`）：
// - 只有图标时 `size = smallContainerSize()` = 32dp × 32dp 的正方形，`shape = SmallButtonShape`（= 50% 圆角）；
// - `style = Tonal` → `containerColor = surfaceContainerLow`，`contentColor = onSurfaceVariant`；
// - `iconSize = smallIconSize` = 18dp；
// - `enforceMinimumInteractiveSize = false`（小按钮不强制 48dp 热区）。
//
// 本地此前只有 `SmallPlainIconButton`（Plain 样式、无底色）。缓存页的书籍卡与章节行都要
// 用 Tonal 样式（底色让按钮在卡片上看得出来），故单独抽一个组件，避免两处各画一遍。

import { AppGlyph, AppGlyphName } from '../AppGlyph';

@Component
export struct SmallTonalIconButton {
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @Prop icon: AppGlyphName = 'profileClose';
  @Prop iconSize: number = 18;
  @Prop buttonSize: number = 32;
  @Prop label: string = '';
  /** 危险操作（删除）用 onSurface 语义色，其余走 onSurfaceVariant，与上游 contentColor 默认值一致。 */
  @Prop emphasized: boolean = false;
  onSelect: () => void = () => {};

  build() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: this.icon,
        glyphSize: this.iconSize,
        tint: this.emphasized ? this.themeColorOnSurface : this.themeColorOnSurfaceVariant
      })
    }
    .width(this.buttonSize)
    .height(this.buttonSize)
    .borderRadius(this.buttonSize / 2)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .accessibilityText(this.label)
    .onClick(() => this.onSelect())
  }
}
