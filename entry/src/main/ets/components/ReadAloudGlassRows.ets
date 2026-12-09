import { BODY_SMALL, LABEL_SMALL, LABEL_SMALL_LINE_HEIGHT, TITLE_SMALL_EMPHASIZED } from './typography/TypographyTokens';
import { glassColor } from './ReadAloudGlassWidgets';
import { resolveGlassBlurRadius } from '../data/model/GlassColor';

/**
 * 朗读面板的两种玻璃设置行，单份定义，供经典面板（ReaderAloudSettingsPage）与
 * 浮层面板（ReadAloudConfigPanel）共用。
 *
 * 上游依据（只有一份实现，没有第二份）：
 *   - TinySettingItems.kt:376  TinySwitchSettingItem：玻璃卡片 + 标题（+ description）+ 尾部开关，整行可点；
 *   - TinySettingItems.kt:409  TinyClickableSettingItem：玻璃卡片 + 标题 + 尾部值 TextCard + chevron。
 * 两处面板此前各抄了一份，导致同一行在两页视觉不一致（值有无底色、有无 description 行）；
 * 这里合并成一份，行为与上游一致。
 */

/** TinySwitchSettingItem：玻璃卡片 + 开关（上游 TinySettingItems.kt:376）。 */
@Component
export struct ConfigGlassSwitch {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @Prop label: string = '';
  /** 上游 TinySwitchSettingItem 的 description：标题下一行的说明，空串则不占位。 */
  @Prop description: string = '';
  @Prop checked: boolean = false;
  /**
   * 是否可交互。上游 `TinySwitchSettingItem` 有 `enabled` 形参，「来电期间暂停朗读」这一项
   * 挂的是 `enabled = state.readAloudIgnoreAudioFocus`（`ReadAloudConfigContent.kt:184-192`）：
   * 必须先在上一项开启「忽略音频焦点」才允许打开。
   *
   * 字段名不能叫 enabled：`@Prop enabled` 会与 `CustomComponent` 基类的
   * `enabled(value)` 属性方法同名冲突，编译报 `Type 'boolean' is not assignable to type
   * '(value: boolean) => CommonAttribute'`。
   */
  @Prop switchEnabled: boolean = true;
  onChange: (value: boolean) => void = (_value: boolean): void => {};

  build() {
    Row() {
      Column() {
        Text(this.label).fontSize(TITLE_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).width('100%')
        if (this.description.length > 0) {
          Text(this.description).fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
            .lineHeight(LABEL_SMALL_LINE_HEIGHT).width('100%').margin({ top: 2 })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        .opacity(this.switchEnabled ? 1 : 0.38)
      Toggle({ type: ToggleType.Switch, isOn: this.checked })
        .selectedColor(this.themeColorAccent)
        .enabled(this.switchEnabled)
        .opacity(this.switchEnabled ? 1 : 0.38)
        .onChange((value: boolean): void => {
          if (!this.switchEnabled) { return; }
          this.onChange(value);
        })
    }
    .width('100%').constraintSize({ minHeight: 56 })
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(glassColor(this.themeColorSurfaceSecondary, 0.55))
    .backdropBlur(resolveGlassBlurRadius(16))
    .borderRadius(12)
    .margin({ left: 12, right: 12, bottom: 6 })
    .onClick(() => {
      if (!this.switchEnabled) { return; }
      this.onChange(!this.checked);
    })
  }
}

/** TinyClickableSettingItem：玻璃卡片 + 尾部值 TextCard + chevron（上游 TinySettingItems.kt:409）。 */
@Component
export struct ConfigGlassRow {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#494C59';
  @Prop label: string = '';
  @Prop value: string = '';
  onNext: () => void = () => {};

  build() {
    Row() {
      Text(this.label).fontSize(TITLE_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary).layoutWeight(1)
      if (this.value.length > 0) {
        Text(this.value).fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(glassColor(this.themeColorSurfaceElevated, 0.85)).borderRadius(8)
          .margin({ right: 6 })
      }
      Image($r('app.media.reader_next')).width(16).height(16)
        .fillColor(this.themeColorTextSecondary)
    }
    .width('100%').constraintSize({ minHeight: 56 })
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(glassColor(this.themeColorSurfaceSecondary, 0.55))
    .backdropBlur(resolveGlassBlurRadius(16))
    .borderRadius(12)
    .margin({ left: 12, right: 12, bottom: 6 })
    .onClick(() => this.onNext())
  }
}
