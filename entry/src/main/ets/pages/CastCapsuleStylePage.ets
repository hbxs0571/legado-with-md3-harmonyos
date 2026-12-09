import { AppTopBar } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { AppTabRow } from '../components/AppTabRow';
import { ThemeGroupColumn, ThemeGroupItem } from '../components/settings/ThemeGroupColumn';
import { UiSlider } from '../components/settings/UiSlider';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiAction } from '../components/settings/UiAction';
import { UiColorSheet } from '../components/settings/UiColorSheet';
import { SmallTonalIconButton } from '../components/booksource/SmallTonalIconButton';
import { BODY_SMALL, LABEL_MEDIUM, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { CastCapsuleStyle } from '../reader/cast/CastCapsuleStyle';
import {
  CAST_STYLE_BGM, CAST_STYLE_PLACEHOLDER, CAST_STYLE_ROLE, CAST_STYLE_TYPES, CastCapsuleStyleStore
} from '../reader/cast/CastCapsuleStyleStore';
import { CastCapsuleGeometry } from '../reader/cast/CastCapsuleGeometry';
import { picker } from '@kit.CoreFileKit';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/**
 * 本页界面态的持久化命名空间（批11f）。
 *
 * 上游 `ui/book/readaloud/cast/CastCapsuleStyleScreen.kt` 的 `rememberSaveable`：
 * `:104 type`（当前页签）、`:114 showColorPicker`（取色面板显隐）、`:115 colorNightSlot`
 * （取的是深色位还是浅色位）。三处都无 key，跨重建存活。
 * `:116 imageNightSlot`（选图取的是深色位还是浅色位）本地没有对应状态——选图走
 * `pickImage(type, night)`，`night` 是点击时直接传的实参（`CastCapsuleStylePage.ets:146`），
 * 没有独立开关，故无落点。`:112 pickerType` 上游是普通 `remember`，但本地它决定取色面板
 * 改的是哪一类胶囊，面板恢复打开时必须一起恢复，否则会把颜色写回错的那一类，故一并存。
 */
const CAST_STYLE_UI_NAMESPACE: string = 'castCapsuleStyle';

/**
 * 朗读胶囊设置页（我的 → 朗读规则 → 朗读胶囊设置），逐条对齐上游
 * `ui/book/readaloud/cast/CastCapsuleStyleScreen.kt`（774 行）。
 *
 * 正文里的三类胶囊（角色 / 未分配占位 / 配乐）各存一套外观：圆角、底色、底图，
 * 带头像的两类还能改头像的圆角与位置。深浅模式各一份颜色和底图 —— 同一张图压在
 * 两种正文底色上的对比完全不同，所以底部预览同时画浅色与深色两颗。
 *
 * 三类各留一份草稿（上游 `drafts`）：Swiper 会把相邻页一起挂着，共用一份 style
 * 的话「滑到一半顺手拖个滑杆」就改到别的类型头上了。
 */

/** 预览条的几何常量，全部照抄上游同名常量。 */
const PREVIEW_SHADOW_BLUR: number = 10;
const PREVIEW_SHADOW_ALPHA: number = 0.06;
const PREVIEW_SHADOW_OFFSET_Y: number = 3;
const PREVIEW_SHADOW_LAYERS: number = 12;
const PREVIEW_SHADOW_ROOM: number = 10;
const PREVIEW_PILL_PADDING: number = 8;
/** 预览用的浅/深页面底色：与正文里那两种底色同一组值。 */
const PREVIEW_PAGE_DAY: string = '#FAFAFA';
const PREVIEW_PAGE_NIGHT: string = '#17181A';
/** 预览胶囊高度（上游 `height = 40.dp`）。 */
const PREVIEW_CAPSULE_HEIGHT: number = 40;

/** 三类胶囊的中文名（上游 `capsule_style_role/placeholder/bgm`）。 */
const CAST_TYPE_NAMES: string[] = ['角色', '未分配', '配乐'];

@Component
export struct CastCapsuleStylePage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 当前页签（0 = 角色 / 1 = 未分配 / 2 = 配乐），对齐上游 `type`。 */
  @State selectedTab: number = 0;
  /** 三类各一份草稿，键是类型名（上游 `drafts`）。 */
  @State drafts: Map<string, CastCapsuleStyle> = new Map<string, CastCapsuleStyle>();
  /** 取色面板可见性与目标（点的是哪一页就改哪一类，不是「当前选中」那一类）。 */
  @State colorSheetVisible: boolean = false;
  @State pickerType: string = CAST_STYLE_ROLE;
  @State colorNightSlot: boolean = false;
  @State colorSheetValue: string = '#000000';

  onBack: () => void = () => {};
  onToast: (message: string) => void = () => {};

  aboutToAppear(): void {
    // 批11f：恢复上游三条 `rememberSaveable`（`CastCapsuleStyleScreen.kt:104/114/115`）。
    // `pickerType` / `colorSheetValue` 随之恢复：取色面板若恢复成打开态，必须知道改的是哪一类、
    // 当前值是什么，否则确认时会把颜色写到别的胶囊上。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.selectedTab = UiStateStore.getInt(CAST_STYLE_UI_NAMESPACE, 'selectedTab', 0);
    if (this.selectedTab < 0 || this.selectedTab >= CAST_STYLE_TYPES.length) {
      this.selectedTab = 0;
    }
    this.colorSheetVisible = UiStateStore.getBoolean(CAST_STYLE_UI_NAMESPACE, 'colorSheetVisible', false);
    this.colorNightSlot = UiStateStore.getBoolean(CAST_STYLE_UI_NAMESPACE, 'colorNightSlot', false);
    const restoredPickerType = UiStateStore.getString(CAST_STYLE_UI_NAMESPACE, 'pickerType', CAST_STYLE_ROLE);
    this.pickerType = CAST_STYLE_TYPES.indexOf(restoredPickerType) >= 0 ? restoredPickerType : CAST_STYLE_ROLE;
    this.colorSheetValue = UiStateStore.getString(CAST_STYLE_UI_NAMESPACE, 'colorSheetValue', '#000000');
    this.reload();
  }

  aboutToDisappear(): void {
    // 批11f：与 `aboutToAppear` 的读取成对。
    const values = new Map<string, UiStateValue>();
    values.set('selectedTab', this.selectedTab);
    values.set('colorSheetVisible', this.colorSheetVisible);
    values.set('colorNightSlot', this.colorNightSlot);
    values.set('pickerType', this.pickerType);
    values.set('colorSheetValue', this.colorSheetValue);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, CAST_STYLE_UI_NAMESPACE, values);
  }

  private reload(): void {
    const next: Map<string, CastCapsuleStyle> = new Map<string, CastCapsuleStyle>();
    for (let index = 0; index < CAST_STYLE_TYPES.length; index++) {
      const type = CAST_STYLE_TYPES[index];
      const style = new CastCapsuleStyle();
      style.copyFrom(CastCapsuleStyleStore.raw(type));
      next.set(type, style);
    }
    this.drafts = next;
  }

  /** 当前页的类型名。 */
  private currentType(): string {
    return CAST_STYLE_TYPES[this.selectedTab] ?? CAST_STYLE_ROLE;
  }

  /** 当前页的草稿（无则回默认）。 */
  private currentStyle(): CastCapsuleStyle {
    return this.drafts.get(this.currentType()) ?? CastCapsuleStyle.defaultStyle();
  }

  private styleOf(type: string): CastCapsuleStyle {
    return this.drafts.get(type) ?? CastCapsuleStyle.defaultStyle();
  }

  /** 写一类样式：更新草稿 + 落库（上游 `applyStyle`）。 */
  private applyStyle(type: string, next: CastCapsuleStyle): void {
    const drafts: Map<string, CastCapsuleStyle> = new Map<string, CastCapsuleStyle>();
    this.drafts.forEach((value: CastCapsuleStyle, key: string) => {
      drafts.set(key, key === type ? next : value);
    });
    if (!drafts.has(type)) {
      drafts.set(type, next);
    }
    this.drafts = drafts;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    CastCapsuleStyleStore.set(context, type, next);
  }

  /** 色值转 `#RRGGBB`（0 = 未设置，由调用方判）。 */
  private colorText(argb: number): string {
    const rgb = argb & 0x00FFFFFF;
    const hex = rgb.toString(16).toUpperCase();
    return `#${'000000'.substring(0, 6 - hex.length)}${hex}`;
  }

  private parseColor(text: string): number {
    if (text.length !== 7 || text.charAt(0) !== '#') {
      return 0;
    }
    const value = Number.parseInt(text.substring(1), 16);
    if (Number.isNaN(value)) {
      return 0;
    }
    return (0xFF000000 | value) >>> 0;
  }

  /** 打开取色面板（上游 `onPickColor(night)`）。 */
  private openColorPicker(type: string, night: boolean): void {
    const style = this.styleOf(type);
    const current = night ? style.bgColorNight : style.bgColor;
    this.pickerType = type;
    this.colorNightSlot = night;
    this.colorSheetValue = current === 0 ? this.colorText(this.parseColor(this.themeColorSurfaceTertiary))
      : this.colorText(current);
    this.colorSheetVisible = true;
  }

  /** 选图并落盘（上游 `imagePicker` 回调）。 */
  private async pickImage(type: string, night: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.PhotoSelectOptions();
      options.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const result = await new picker.PhotoViewPicker(context).select(options);
      if (result.photoUris.length === 0) {
        return;
      }
      const saved = CastCapsuleStyleStore.saveImage(context, result.photoUris[0]);
      const current = this.styleOf(type);
      const replaced = night ? current.bgImageNight : current.bgImage;
      const next = new CastCapsuleStyle();
      next.copyFrom(current);
      if (night) {
        next.bgImageNight = saved;
      } else {
        next.bgImage = saved;
      }
      this.applyStyle(type, next);
      if (replaced.length > 0 && replaced !== next.bgImage && replaced !== next.bgImageNight) {
        CastCapsuleStyleStore.deleteImage(replaced);
      }
      this.onToast('已保存');
    } catch (error) {
      this.onToast(error instanceof Error && error.message.length > 0 ? error.message : Strings.get('capsule_style_image_failed'));
    }
  }

  /** 清底图（上游 `onClearImage`）。 */
  private clearImage(type: string, night: boolean): void {
    const current = this.styleOf(type);
    const old = night ? current.bgImageNight : current.bgImage;
    const next = new CastCapsuleStyle();
    next.copyFrom(current);
    if (night) {
      next.bgImageNight = '';
    } else {
      next.bgImage = '';
    }
    this.applyStyle(type, next);
    CastCapsuleStyleStore.deleteImage(old);
  }

  /** 恢复默认（上游 `onReset`）。 */
  private resetStyle(type: string): void {
    const current = this.styleOf(type);
    const next = CastCapsuleStyle.defaultStyle();
    this.applyStyle(type, next);
    CastCapsuleStyleStore.deleteImage(current.bgImage);
    CastCapsuleStyleStore.deleteImage(current.bgImageNight);
  }

  @Builder
  navigationSlot() {
    Stack() {
      AppGlyph({ name: 'arrowForward', glyphSize: 22, tint: this.themeColorTextPrimary }).rotate({ angle: 180 })
    }
    .width(40).height(40).borderRadius(20)
    .accessibilityText(Strings.get('back'))
    .onClick(() => this.onBack());
  }

  /** 一行底色设置：色块直接当说明看，未设置时描述写「跟随正文颜色」。 */
  @Builder
  colorRow(title: string, color: number, night: boolean) {
    Row() {
      Column() {
        Text(title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        Text(color === 0 ? '跟随正文颜色' : this.colorText(color))
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      Row() {
        // 26dp 色块（radius 6、1dp 描边，未设置时透明）
        Row()
          .width(26).height(26).borderRadius(6)
          .backgroundColor(color === 0 ? '#00000000' : this.colorText(color))
          .border({ width: 1, color: '#79747E' })
        if (color !== 0) {
          SmallTonalIconButton({
            icon: 'profileClose',
            iconSize: 18,
            buttonSize: 32,
            label: Strings.get('clear'),
            onSelect: () => {
              const current = this.styleOf(this.currentType());
              const next = new CastCapsuleStyle();
              next.copyFrom(current);
              if (night) {
                next.bgColorNight = 0;
              } else {
                next.bgColor = 0;
              }
              this.applyStyle(this.currentType(), next);
            }
          }).margin({ left: 8 })
        }
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => this.openColorPicker(this.currentType(), night));
  }

  /** 一行底图设置：点进去选图，选了就能清掉。 */
  @Builder
  imageRow(title: string, path: string, night: boolean) {
    Row() {
      Column() {
        Text(title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        Text(path.length === 0 ? '未设置' : '已设置')
          .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)

      if (path.length > 0) {
        SmallTonalIconButton({
          icon: 'profileClose',
          iconSize: 18,
          buttonSize: 32,
          label: Strings.get('clear'),
          onSelect: () => this.clearImage(this.currentType(), night)
        })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 14, top: 15, bottom: 15 })
    .onClick(() => this.pickImage(this.currentType(), night));
  }

  /** 一类胶囊的编辑表单（上游 `CapsuleStyleEditor`）。 */
  @Builder
  styleEditor() {
    Column() {
      Text(`下面的设置改的是「${CAST_TYPE_NAMES[this.selectedTab] ?? ''}」胶囊，正文当场跟着变。`)
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 16, right: 16, bottom: 12 })

      ThemeGroupColumn({ title: '' }) {
        ThemeGroupItem({ first: true }) {
          UiSlider({
            title: Strings.get('capsule_style_corner'),
            detail: Strings.get('capsule_style_corner_summary'),
            value: this.currentStyle().cornerRadius,
            minValue: 0,
            maxValue: CastCapsuleStyle.FULL,
            stepValue: 1,
            showDivider: true,
            onChange: (value: number) => {
              const next = new CastCapsuleStyle();
              next.copyFrom(this.currentStyle());
              next.cornerRadius = value;
              this.applyStyle(this.currentType(), next);
            }
          })
        }
        ThemeGroupItem({}) {
          this.colorRow(Strings.get('capsule_style_bg_color_day'), this.currentStyle().bgColor, false)
        }
        ThemeGroupItem({}) {
          this.colorRow(Strings.get('capsule_style_bg_color_night'), this.currentStyle().bgColorNight, true)
        }
        ThemeGroupItem({}) {
          this.imageRow(Strings.get('capsule_style_bg_image_day'), this.currentStyle().bgImage, false)
        }
        ThemeGroupItem({}) {
          this.imageRow(Strings.get('capsule_style_bg_image_night'), this.currentStyle().bgImageNight, true)
        }
        if (this.currentType() === CAST_STYLE_ROLE) {
          ThemeGroupItem({}) {
            UiSwitch({
              title: Strings.get('capsule_style_show_avatar'),
              detail: Strings.get('capsule_style_show_avatar_summary'),
              value: this.currentStyle().showAvatar,
              showDivider: true,
              onChange: (enabled: boolean) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.showAvatar = enabled;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
          ThemeGroupItem({}) {
            UiSwitch({
              title: Strings.get('capsule_style_show_name'),
              detail: Strings.get('capsule_style_show_name_summary'),
              value: this.currentStyle().showName,
              showDivider: true,
              onChange: (enabled: boolean) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.showName = enabled;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
          ThemeGroupItem({}) {
            UiSwitch({
              title: Strings.get('capsule_style_show_pool'),
              detail: Strings.get('capsule_style_show_pool_summary'),
              value: this.currentStyle().showPool,
              showDivider: true,
              onChange: (enabled: boolean) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.showPool = enabled;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
        }
        if (this.currentType() !== CAST_STYLE_BGM && this.currentStyle().showAvatar) {
          ThemeGroupItem({}) {
            UiSlider({
              title: Strings.get('capsule_style_avatar_size'),
              detail: Strings.get('capsule_style_avatar_size_summary'),
              value: this.currentStyle().avatarScale,
              minValue: CastCapsuleStyle.AVATAR_SCALE_MIN,
              maxValue: CastCapsuleStyle.AVATAR_SCALE_MAX,
              stepValue: 1,
              showDivider: true,
              onChange: (value: number) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.avatarScale = value;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
          ThemeGroupItem({}) {
            UiSlider({
              title: Strings.get('capsule_style_avatar_corner'),
              detail: Strings.get('capsule_style_avatar_corner_summary'),
              value: this.currentStyle().avatarRadius,
              minValue: 0,
              maxValue: CastCapsuleStyle.FULL,
              stepValue: 1,
              showDivider: true,
              onChange: (value: number) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.avatarRadius = value;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
          ThemeGroupItem({}) {
            UiSlider({
              title: Strings.get('capsule_style_avatar_left_right'),
              value: this.currentStyle().avatarDx,
              minValue: -CastCapsuleStyle.SHIFT_FULL,
              maxValue: CastCapsuleStyle.SHIFT_FULL,
              stepValue: 1,
              showDivider: true,
              onChange: (value: number) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.avatarDx = value;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
          ThemeGroupItem({}) {
            UiSlider({
              title: Strings.get('capsule_style_avatar_up_down'),
              value: this.currentStyle().avatarDy,
              minValue: -CastCapsuleStyle.SHIFT_FULL,
              maxValue: CastCapsuleStyle.SHIFT_FULL,
              stepValue: 1,
              showDivider: true,
              onChange: (value: number) => {
                const next = new CastCapsuleStyle();
                next.copyFrom(this.currentStyle());
                next.avatarDy = value;
                this.applyStyle(this.currentType(), next);
              }
            })
          }
        }
      }

      Column() {
        ThemeGroupColumn({ title: '' }) {
          ThemeGroupItem({ first: true }) {
            UiAction({
              title: '恢复默认',
              detail: Strings.get('capsule_style_reset_summary'),
              showDivider: false,
              onSelect: () => this.resetStyle(this.currentType())
            })
          }
        }
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
  }

  /**
   * 预览条：外面一颗大胶囊（左半浅色页面 / 右半深色页面），里面套两颗完整胶囊。
   * 对齐上游 `PreviewCard`：宽度由两颗胶囊撑出来，不铺屏宽。
   */
  @Builder
  previewCard() {
    Column() {
      Row() {
        this.previewCapsule(false)
        Blank().width(PREVIEW_PILL_PADDING)
        this.previewCapsule(true)
      }
      .padding(PREVIEW_PILL_PADDING)
      .borderRadius(100)
      .linearGradient({
        angle: 90,
        colors: [[PREVIEW_PAGE_DAY, 0], [PREVIEW_PAGE_DAY, 0.5], [PREVIEW_PAGE_NIGHT, 0.5], [PREVIEW_PAGE_NIGHT, 1]]
      })
      .shadow({ radius: PREVIEW_SHADOW_BLUR, color: '#0F000000', offsetX: 0, offsetY: PREVIEW_SHADOW_OFFSET_Y })
      .onClick(() => {})
      .accessibilityLevel('no')
    }
    .width('100%')
    .padding({ top: PREVIEW_SHADOW_ROOM, bottom: PREVIEW_SHADOW_ROOM })
    .justifyContent(FlexAlign.Center)
  }

  /** 里层那颗胶囊：只有胶囊本身（底色、头像、名字/池名），不带页面底色。 */
  @Builder
  previewCapsule(night: boolean) {
    Column() {
      // 底图：本地画布侧的解码缓存不在 UI 侧，预览直接用 Image 读同一份文件
      if (this.previewImage(night).length > 0) {
        Image(`file://${this.previewImage(night)}`)
          .width('100%').height('100%')
          .objectFit(ImageFit.Cover)
          .borderRadius(this.previewCorner())
          .position({ x: 0, y: 0 })
      }
      if (this.previewWithAvatar()) {
        // 头像：用名字首字代表（上游同样画 `nameText.take(1)`），垂直居中后再叠上下位移
        Text(this.previewName().length > 0 ? this.previewName().substring(0, 1) : '')
          .fontSize(11)
          .fontColor(this.previewOnColor(night))
          .textAlign(TextAlign.Center)
          .width(this.previewAvatarSize())
          .height(this.previewAvatarSize())
          .borderRadius(this.previewAvatarCorner())
          .backgroundColor(this.previewOnColor(night))
          .opacity(0.35)
          .position({
            x: this.previewAvatarLeft(),
            y: (PREVIEW_CAPSULE_HEIGHT - this.previewAvatarSize()) / 2
              + this.currentStyle().avatarCenterOffset(PREVIEW_CAPSULE_HEIGHT)
          })
      }
      Row() {
        if (this.previewName().length > 0) {
          Text(this.previewName())
            .fontSize(13)
            .fontColor(this.previewOnColor(night))
            .maxLines(1)
        }
        if (this.previewPool().length > 0) {
          Text(this.previewPool())
            .fontSize(10)
            .fontColor(this.previewOnColor(night))
            .opacity(0.72)
            .maxLines(1)
            .margin({ left: 4 })
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: this.previewTextLeft(), right: PREVIEW_CAPSULE_HEIGHT * CastCapsuleGeometry.PAD_RATIO })
      .alignItems(VerticalAlign.Center)
    }
    .height(PREVIEW_CAPSULE_HEIGHT)
    .constraintSize(this.previewSquare()
      ? { minWidth: PREVIEW_CAPSULE_HEIGHT, maxWidth: PREVIEW_CAPSULE_HEIGHT }
      : { minWidth: this.previewMinWidth() })
    .borderRadius(this.previewCorner())
    .backgroundColor(this.previewBackground(night))
    .clip(true)
  }

  // ---- 预览的几何换算：全部转发 CastCapsuleStyle 的同名函数，与正文共用同一份夹取规则 ----

  private previewWithAvatar(): boolean {
    return this.currentType() !== CAST_STYLE_BGM && this.currentStyle().showAvatar;
  }

  private previewName(): string {
    if (this.currentType() === CAST_STYLE_PLACEHOLDER) {
      return '';
    }
    if (this.currentType() === CAST_STYLE_BGM) {
      return Strings.get('capsule_style_preview_bgm');
    }
    return this.currentStyle().showName ? '苏晚' : '';
  }

  private previewPool(): string {
    return this.currentType() === CAST_STYLE_ROLE && this.currentStyle().showPool ? '雨夜' : '';
  }

  private previewImage(night: boolean): string {
    const style = this.currentStyle();
    return night
      ? (style.bgImageNight.length > 0 ? style.bgImageNight : style.bgImage)
      : (style.bgImage.length > 0 ? style.bgImage : style.bgImageNight);
  }

  private previewBackground(night: boolean): string {
    const style = this.currentStyle();
    const color = night ? style.bgColorNight : style.bgColor;
    if (color !== 0) {
      return this.colorText(color);
    }
    // 未设置底色时用正文色的 13% 铺底（上游 `textColor.copy(alpha = 0.13f)`，0.13*255≈33=0x21）
    return night ? '#21FFFFFF' : '#21000000';
  }

  private previewOnColor(night: boolean): string {
    const style = this.currentStyle();
    const color = night ? style.bgColorNight : style.bgColor;
    if (color === 0) {
      return night ? '#FFFFFF' : '#000000';
    }
    const r = ((color >> 16) & 0xFF) / 255;
    const g = ((color >> 8) & 0xFF) / 255;
    const b = (color & 0xFF) / 255;
    return 0.299 * r + 0.587 * g + 0.114 * b > 0.6 ? '#000000' : '#FFFFFF';
  }

  private previewCorner(): number {
    const radius = this.currentStyle().cornerRadius;
    return PREVIEW_CAPSULE_HEIGHT * (Math.min(100, Math.max(0, radius)) / 100) / 2;
  }

  private previewAvatarCorner(): number {
    const radius = Math.min(100, Math.max(0, this.currentStyle().avatarRadius));
    return this.previewAvatarSize() * (radius / 100) / 2;
  }

  private previewAvatarSize(): number {
    return this.currentStyle().avatarDiameter(PREVIEW_CAPSULE_HEIGHT);
  }

  private previewAvatarLeft(): number {
    return this.currentStyle().avatarLeft(PREVIEW_CAPSULE_HEIGHT);
  }

  private previewTextLeft(): number {
    const pad = PREVIEW_CAPSULE_HEIGHT * CastCapsuleGeometry.PAD_RATIO;
    if (!this.previewWithAvatar()) {
      return pad;
    }
    const avatarRight = this.previewAvatarLeft() + this.previewAvatarSize()
      + PREVIEW_CAPSULE_HEIGHT * CastCapsuleGeometry.GAP_RATIO;
    return Math.max(pad, avatarRight);
  }

  private previewMinWidth(): number {
    const pad = PREVIEW_CAPSULE_HEIGHT * CastCapsuleGeometry.PAD_RATIO;
    const withText = this.previewName().length > 0 || this.previewPool().length > 0;
    return withText ? 96 : this.previewAvatarSize() + pad * 2;
  }

  /**
   * 是否正方形：与正文同一口径（`CastCapsuleGeometry.widthOf` / `placeholderWidthPx`）——
   * 只显头像的角色那颗、以及未分配占位那颗都是正方形，圆角拉满就是正圆。
   */
  private previewSquare(): boolean {
    const withText = this.previewName().length > 0 || this.previewPool().length > 0;
    if (this.currentType() === CAST_STYLE_ROLE) {
      return this.previewWithAvatar() && !withText;
    }
    return true;
  }

  build() {
    Column() {
      AppTopBar({
        title: Strings.get('capsule_style_title'),
        hasNavigation: true,
        collapsed: true,
        navigationIcon: () => { this.navigationSlot() }
      })
      AppTabRow({
        titles: CAST_TYPE_NAMES,
        selectedIndex: this.selectedTab,
        onSelect: (index: number) => { this.selectedTab = index; }
      })

      Column() {
        Scroll() {
          this.styleEditor()
        }
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        .padding({ bottom: 24 })

        // 预览钉在底部：放进列表里往下调滑块就会滚出屏幕，改完看不到效果
        this.previewCard()
      }
      .layoutWeight(1)
      .width('100%')

      if (this.colorSheetVisible) {
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%').height('100%').backgroundColor('#52000000')
            .accessibilityLevel('no')
            .onClick(() => { this.colorSheetVisible = false; })
          Column() {
            UiColorSheet({
              title: Strings.get('select_color'),
              initialColor: this.colorSheetValue,
              resetColor: '#00000000',
              onCancel: () => { this.colorSheetVisible = false; },
              onConfirm: (color: string) => {
                this.colorSheetVisible = false;
                const current = this.styleOf(this.pickerType);
                const next = new CastCapsuleStyle();
                next.copyFrom(current);
                const parsed = this.parseColor(color);
                if (this.colorNightSlot) {
                  next.bgColorNight = parsed;
                } else {
                  next.bgColor = parsed;
                }
                this.applyStyle(this.pickerType, next);
              }
            })
          }
          .width('100%')
          .height('86%')
          .backgroundColor(this.themeColorSurfacePrimary)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%').height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
