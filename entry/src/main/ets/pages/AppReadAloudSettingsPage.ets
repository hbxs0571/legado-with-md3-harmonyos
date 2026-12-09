import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { ThemeItemDivider } from '../components/ThemeItemDivider';
import { LABEL_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

@Component
export struct AppReadAloudSettingsPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 批8：打开「朗读引擎与音色」页（HTTP TTS 源与音色目录）。 */
  onOpenEngine: () => void = () => {};
  /** 打开「多角色识别」页（上游 MultiRoleRecognitionRouteScreen）。 */
  onOpenMultiRoleRecognition: () => void = () => {};
  /** 打开「朗读胶囊设置」页（上游 CastCapsuleStyleRouteScreen）。 */
  onOpenCastCapsuleStyle: () => void = () => {};
  /** 打开「角色声音池」页（上游 VoicePoolRouteScreen）。 */
  onOpenVoicePool: () => void = () => {};
  onOpenBgmPool: () => void = () => {};
  /** 打开「变声器」页（上游 VoiceEffectRouteScreen）。 */
  onOpenVoiceEffect: () => void = () => {};
  /** 打开「正则角色管理」页（上游 RegexCastRuleRouteScreen）。 */
  onOpenRegexCast: () => void = () => {};
  @State collapsedHeader: boolean = false;
  private settingsScroller: Scroller = new Scroller();

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
  build() {
    Column() {
      CollapsingSettingsHeader({ title: Strings.get('aloud_config'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          Column() {
            AppReadAloudLinkRow({ title: '角色声音池', detail: Strings.get('cast_voice_pool_summary'), onSelect: () => this.onOpenVoicePool() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: '背景音乐池', detail: Strings.get('cast_bgm_pool_summary'), onSelect: () => this.onOpenBgmPool() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: '变声器', detail: Strings.get('voice_effect_hub_summary'), onSelect: () => this.onOpenVoiceEffect() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: Strings.get('capsule_style_title'), detail: Strings.get('capsule_style_hub_summary'), onSelect: () => this.onOpenCastCapsuleStyle() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: Strings.get('read_aloud_engines_and_voices'), detail: '配置朗读引擎并导入音色', onSelect: () => this.onOpenEngine() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: Strings.get('multi_role_recognition'), detail: '配置角色标记与声音池分隔符', onSelect: () => this.onOpenMultiRoleRecognition() })
            ThemeItemDivider()
            Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
            ThemeItemDivider()
            AppReadAloudLinkRow({ title: Strings.get('regex_cast_rule'), detail: '按正文匹配更换音色或播放音效', onSelect: () => this.onOpenRegexCast() })
          }.margin({ left: 16, right: 16, top: 12 }).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
        }
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
struct AppReadAloudLinkRow {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @Prop title: string = '';
  @Prop detail: string = '';
  onSelect: () => void = () => {};
  build() {
    Row() {
      Column() {
        Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
        Text(this.detail).fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Image($r('app.media.reader_next')).width(16).height(16).fillColor(this.themeColorTextTertiary)
    }.padding({ left: 16, right: 14, top: 15, bottom: 15 }).onClick(() => this.onSelect())
  }
}
