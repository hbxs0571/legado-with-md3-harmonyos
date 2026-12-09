/**
 * 小尺寸设置项与数值步进器。
 *
 * 逐项对齐上游两份文件：
 *   ① `ui/widget/components/settingItem/TinySettingItems.kt` 的 `TinySettingItem`（:98-200）与
 *      `TinyClickableSettingItem`（:409-436）；
 *   ② `ui/widget/components/ValueStepper.kt` 的 `ValueStepper`（:20-73）。
 *
 * 本仓没有 `NormalCard` / `TextCard` / `SmallOutlinedButton` 三个通用组件，这里用
 * `Column + backgroundColor + borderRadius` 复刻 `NormalCard` 的容器语义，
 * 用 `Stack + border` 复刻 `SmallOutlinedButton` 的描边圆钮，
 * 用 `Row + padding` 复刻 `TextCard` 的取值牌。
 *
 * 配色按上游槽位取本地同名令牌（`data/ThemePalette.ets:15-25` 的映射表）：
 *   surfaceContainerLow → themeColorSurfaceSecondary
 *   surfaceContainerHigh → themeColorSurfaceElevated
 *   onSurfaceVariant → themeColorTextSecondary
 *   onSurface → themeColorTextPrimary
 */
import { AppGlyph, AppGlyphName } from './AppGlyph';
import {
  LABEL_SMALL,
  LABEL_SMALL_EMPHASIZED,
  TITLE_SMALL_EMPHASIZED
} from './typography/TypographyTokens';
import { withAlphaHex } from '../data/model/ColorLerp';
import { Strings } from '../lib/Strings';

/** 上游 `TinySettingItem` 的 `Modifier.heightIn(min = 56.dp)`。 */
const TINY_ITEM_MIN_HEIGHT: number = 56;
/** 上游 `Modifier.padding(bottom = 4.dp)`。 */
const TINY_ITEM_BOTTOM_GAP: number = 4;
/** 上游 `NormalCard(cornerRadius = 12.dp)`。 */
const TINY_ITEM_RADIUS: number = 12;
/** 上游 `Row(...).padding(horizontal = 12.dp)`。 */
const TINY_ITEM_PADDING_H: number = 12;
/** 上游 `Arrangement.spacedBy(8.dp)`。 */
const TINY_ITEM_SPACING: number = 8;
/** 上游 `AppIcon(...).size(18.dp)`。 */
const TINY_ITEM_ICON_SIZE: number = 18;
/** 上游 `TinyClickableSettingItem` 尾部 `ChevronRight` 的 `Modifier.size(20.dp)`。 */
const TINY_CHEVRON_SIZE: number = 20;
/** 上游 `Row(spacedBy(4.dp))`：尾部槽位可能塞多颗。 */
const TINY_TRAILING_SPACING: number = 4;

/** 上游 `smallContainerSize()` = `SmallButtonSize` = 32.dp。 */
const SMALL_BUTTON_SIZE: number = 32;
/** 上游 `smallIconSize` = 18.dp。 */
const SMALL_BUTTON_ICON_SIZE: number = 18;
/** 上游 `SmallButtonShape = RoundedCornerShape(50)`。 */
const SMALL_BUTTON_RADIUS: number = 50;
/** 上游 `borderStroke(Outlined)` = `BorderStroke(1.dp, outlineVariant)`。 */
const SMALL_BUTTON_BORDER_WIDTH: number = 1;
/** 上游 `Row(spacedBy(6.dp))`。 */
const STEPPER_SPACING: number = 6;
/** 上游 `TextCard(cornerRadius = 8.dp, horizontalPadding = 8.dp, verticalPadding = 4.dp)`。 */
const STEPPER_VALUE_RADIUS: number = 8;
const STEPPER_VALUE_PADDING_H: number = 8;
const STEPPER_VALUE_PADDING_V: number = 4;

/**
 * 上游 `TinyClickableSettingItem`（:409-436）。
 *
 * 结构：`NormalCard(圆角 12, 底色 surfaceContainerLow, 下外边距 4, 最小高 56)`
 *   → `Row(高 56, 水平内距 12, 间距 8)`
 *     = 可选前置图标（18dp，onSurfaceVariant）
 *     + `Column(weight 1)`：标题 `titleSmallEmphasized` / 描述 `labelSmall` 单行省略
 *     + 尾部：自定义槽位，或默认 `ChevronRight`（20dp，onSurfaceVariant）。
 *
 * 上游的 `enabled = false` 走 `alpha = 0.5f`（底色与字色同乘）；本地保留该语义。
 */
@Component
export struct TinyClickableSettingItem {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';

  @Prop title: string = '';
  /** 描述行；空串表示不画（上游 `description: String? = null`）。 */
  @Prop description: string = '';
  /** 前置图标；不传时 `iconName` 为空串，不画图标。 */
  @Prop iconName: AppGlyphName | '' = '';
  /** 上游 `color = surfaceContainerLow`，调用方可覆盖（书源面板传 `onSheetContent`）。 */
  @Prop cardColor: string = '';
  @Prop itemEnabled: boolean = true;
  /** 是否用自定义尾部槽位（`@BuilderParam` 无法判空，用显式开关代替）。 */
  @Prop hasTrailingContent: boolean = false;

  @BuilderParam trailingContent: () => void = this.emptySlot;

  /** 上游 `onClick`；ArkTS 基类占用该名字（`CommonAttribute`），这里改名。 */
  onItemClick: () => void = () => {};

  @Builder
  emptySlot() {
  }

  /** 上游 `alpha = if (enabled) 1f else 0.5f`，底色与字色同乘。 */
  private alpha(): number {
    return this.itemEnabled ? 1 : 0.5;
  }

  private containerColor(): string {
    const base: string = this.cardColor.length > 0 ? this.cardColor : this.themeColorSurfaceSecondary;
    if (this.itemEnabled) {
      return base;
    }
    // 上游 `color.copy(alpha = alpha)`：只换 alpha，RGB 保留。
    return withAlphaHex(base, this.alpha());
  }

  build() {
    Row({ space: TINY_ITEM_SPACING }) {
      if (this.iconName !== '') {
        // 上游 `AppIcon(imageVector, tint = onSurfaceVariant.copy(alpha), size(18.dp))`。
        AppGlyph({
          name: this.iconName as AppGlyphName,
          glyphSize: TINY_ITEM_ICON_SIZE,
          tint: withAlphaHex(this.themeColorTextSecondary, this.alpha())
        });
      }

      Column({ space: 0 }) {
        Text(this.title)
          .fontSize(TITLE_SMALL_EMPHASIZED)
          .fontWeight(FontWeight.Medium)
          .fontColor(withAlphaHex(this.themeColorTextPrimary, this.alpha()))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        if (this.description.length > 0) {
          // 上游 `labelSmall` + `maxLines = 1` + `TextOverflow.Ellipsis`。
          Text(this.description)
            .fontSize(LABEL_SMALL)
            .fontColor(withAlphaHex(this.themeColorTextSecondary, this.alpha()))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1);

      // 上游 `Row(spacedBy(4.dp))`：尾部槽位可能塞多颗（开关 + 若干小按钮）。
      Row({ space: TINY_TRAILING_SPACING }) {
        if (this.hasTrailingContent) {
          this.trailingContent();
        } else {
          // 上游默认尾部：`AppIcon(ChevronRight, tint = onSurfaceVariant, size(20.dp))`。
          AppGlyph({
            name: 'keyboardArrowRight',
            glyphSize: TINY_CHEVRON_SIZE,
            tint: withAlphaHex(this.themeColorTextSecondary, this.alpha())
          });
        }
      }
      .alignItems(VerticalAlign.Center);
    }
    .width('100%')
    .height(TINY_ITEM_MIN_HEIGHT)
    .padding({ left: TINY_ITEM_PADDING_H, right: TINY_ITEM_PADDING_H })
    .alignItems(VerticalAlign.Center)
    .borderRadius(TINY_ITEM_RADIUS)
    .backgroundColor(this.containerColor())
    .margin({ bottom: TINY_ITEM_BOTTOM_GAP })
    .onClick(() => {
      if (this.itemEnabled) {
        this.onItemClick();
      }
    });
  }
}

/**
 * 上游 `ValueStepper`（ValueStepper.kt:20-73）。
 *
 * `Row(spacedBy 6.dp)` = `SmallOutlinedButton(Remove)` + `TextCard(值)` + `SmallOutlinedButton(Add)`。
 *
 * 加减号用 `AppGlyph('remove')` / `AppGlyph('add')`：上游是
 * `Icons.Default.Remove` / `Icons.Default.Add` 两个 Material 图标，不是文字字符。
 */
@Component
export struct ValueStepper {
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';

  /** 当前值。上游同时收 `value` 与 `displayValue`，本地两者一致，只留一个。 */
  @Prop value: number = 0;
  @Prop valueMin: number = 0;
  @Prop valueMax: number = 10;
  @Prop stepSize: number = 1;
  /** 上游 `enabled`；ArkTS 基类占用该名字，这里改名。 */
  @Prop stepperEnabled: boolean = true;

  onValueChange: (value: number) => void = (_value: number) => {};

  /** 上游 `coerceIn(valueRange)`。 */
  private clamp(raw: number): number {
    return Math.min(this.valueMax, Math.max(this.valueMin, raw));
  }

  /** 上游 `disabledContentColor(c) = c.copy(alpha = 0.38f)`。 */
  private contentAlpha(): number {
    return this.stepperEnabled ? 1 : 0.38;
  }

  /** 上游 `borderStroke(Outlined, enabled)`：禁用时 alpha 0.2。ArkTS 基类占用 `borderColor`，这里改名。 */
  private strokeColor(): string {
    return withAlphaHex(this.themeColorOutlineVariant, this.stepperEnabled ? 1 : 0.2);
  }

  @Builder
  decreaseButton(enabled: boolean, onTap: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: 'remove',
        glyphSize: SMALL_BUTTON_ICON_SIZE,
        tint: withAlphaHex(this.themeColorTextSecondary, enabled ? 1 : 0.38)
      });
    }
    .width(SMALL_BUTTON_SIZE)
    .height(SMALL_BUTTON_SIZE)
    // 上游 `SmallButtonShape = RoundedCornerShape(50)`。
    .borderRadius(SMALL_BUTTON_RADIUS)
    .border({ width: SMALL_BUTTON_BORDER_WIDTH, color: this.strokeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    // 上游 `SmallOutlinedButton(icon = Remove, contentDescription = stringResource(R.string.a11y_decrease))`，
    // 见 `ui/widget/components/ValueStepper.kt:44`。
    .accessibilityText(Strings.get('a11y_decrease'))
    .onClick(() => {
      if (enabled) {
        onTap();
      }
    });
  }

  @Builder
  increaseButton(enabled: boolean, onTap: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({
        name: 'add',
        glyphSize: SMALL_BUTTON_ICON_SIZE,
        tint: withAlphaHex(this.themeColorTextSecondary, enabled ? 1 : 0.38)
      });
    }
    .width(SMALL_BUTTON_SIZE)
    .height(SMALL_BUTTON_SIZE)
    .borderRadius(SMALL_BUTTON_RADIUS)
    .border({ width: SMALL_BUTTON_BORDER_WIDTH, color: this.strokeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    // 上游 `SmallOutlinedButton(icon = Add, contentDescription = stringResource(R.string.a11y_increase))`，
    // 见 `ui/widget/components/ValueStepper.kt:70`。
    .accessibilityText(Strings.get('a11y_increase'))
    .onClick(() => {
      if (enabled) {
        onTap();
      }
    });
  }

  build() {
    Row({ space: STEPPER_SPACING }) {
      // 上游 `SmallOutlinedButton(icon = Remove, enabled = enabled, contentDescription = a11y_decrease)`。
      // 注意上游不按边界禁用按钮：到界时 `coerceIn` 让值不变，按钮外观仍可用。
      this.decreaseButton(this.stepperEnabled, () => {
        this.onValueChange(this.clamp(this.value - this.stepSize));
      });

      // 上游 `TextCard(圆角 8, 水平 8 / 垂直 4, 底色 surfaceContainerHigh, 字色 onSurface,
      //   字型 labelSmallEmphasized)`。
      Text(this.value.toString())
        .fontSize(LABEL_SMALL_EMPHASIZED)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .padding({
          left: STEPPER_VALUE_PADDING_H,
          right: STEPPER_VALUE_PADDING_H,
          top: STEPPER_VALUE_PADDING_V,
          bottom: STEPPER_VALUE_PADDING_V
        })
        .borderRadius(STEPPER_VALUE_RADIUS)
        .backgroundColor(this.themeColorSurfaceElevated);

      // 上游 `SmallOutlinedButton(icon = Add, enabled = enabled, contentDescription = a11y_increase)`。
      this.increaseButton(this.stepperEnabled, () => {
        this.onValueChange(this.clamp(this.value + this.stepSize));
      });
    }
    .alignItems(VerticalAlign.Center);
  }
}
