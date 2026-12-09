import curves from '@ohos.curves';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppTopBar } from '../components/TopBar';
import {
  PROFILE_ROW_DETAIL_SIZE,
  PROFILE_ROW_TITLE_SIZE,
  PROFILE_SECTION_TITLE_SIZE,
  PROFILE_ROW_VERTICAL_PADDING
} from '../components/ProfileUiMetrics';
import { ProfileRoute } from '../model/ProfileRoute';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { BODY_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { MyUiStateModel, MyViewModel } from '../viewmodel/MyViewModel';
import {
  MyEffect,
  MyIntent,
  MyUiState,
  emptyMyUiState,
  myIntentToggleWebService
} from '../domain/contract/MyContract';
import { WantLauncher } from '../lib/WantLauncher';
import { pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { Strings } from '../lib/Strings';

@Component
export struct ProfilePage {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  onOpenDetail: (destination: ProfileRoute) => void = () => {};
  onExit: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @State collapsedHeader: boolean = false;
  @State myState: MyUiStateModel = new MyUiStateModel(emptyMyUiState());
  private model: MyViewModel | undefined = undefined;
  private profileScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const model = new MyViewModel();
    model.bindStateSink((state: MyUiState): void => {
      this.myState = new MyUiStateModel(state);
    });
    model.bindEffectSink((effect: MyEffect): void => {
      if (effect.kind === 'ShowMessage') {
        this.onUnavailableAction(effect.message);
      }
      // RequestLocalNetworkPermission 在鸿蒙没有发送点（见 MyContract 文件头）。
    });
    model.initialize(appContainer().otherSettingsGateway);
    this.model = model;
  }

  aboutToDisappear(): void {
    const model = this.model;
    this.model = undefined;
    if (model !== undefined) {
      model.dispose();
    }
  }

  /** 上游 `onIntent(MyIntent.ToggleWebService)`：开关被点。 */
  private toggleWebService(): void {
    const model = this.model;
    if (model !== undefined) {
      model.onIntent(myIntentToggleWebService());
    }
  }

  /** 上游 `PrefClickEvent.CopyUrl(webServiceAddress)`。 */
  private copyAddress(): void {
    const address = this.myState.webServiceAddress;
    if (address.length === 0) {
      return;
    }
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, address);
    pasteboard.getSystemPasteboard().setData(data).then((): void => {
      this.onUnavailableAction('已拷贝 Web 服务地址');
    }).catch((): void => {
      this.onUnavailableAction('拷贝失败');
    });
  }

  /** 上游 `PrefClickEvent.OpenUrl(webServiceAddress)`。 */
  private openAddress(): void {
    const address = this.myState.webServiceAddress;
    if (address.length === 0) {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    WantLauncher.openUrl(context, address).then((opened: boolean): void => {
      if (!opened) {
        this.onUnavailableAction('没有可打开该地址的应用');
      }
    });
  }

  build() {
    Column() {
      AppTopBar({
        title: '我的',
        collapsed: this.collapsedHeader
      })
      Scroll(this.profileScroller) {
        Column() {
          Column() {
            Row() {
              Stack({ alignContent: Alignment.Center }) { AppGlyph({ name: 'profileWeb', tint: '#C5C7D0', glyphSize: 20 }) }.width(26).height(26)
              Column() {
                Text('Web 服务').fontSize(PROFILE_ROW_TITLE_SIZE).fontColor(this.themeColorTextSecondary)
                Text(this.myState.isWebServiceRun ? this.myState.webServiceAddress : Strings.get('web_service_desc'))
                  .fontSize(PROFILE_ROW_DETAIL_SIZE)
                  .fontColor('#AEB0BA')
                  .margin({ top: 4 })
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              UiSwitchControl({
                checked: this.myState.isWebServiceRun,
                onChange: (_enabled: boolean) => this.toggleWebService()
              })
            }.width('100%').padding(10)
            if (this.myState.isWebServiceRun) {
              Column() {
                Row() {
                  Row() {
                    AppGlyph({ name: 'profileContentPaste', glyphSize: 16, tint: '#C5C7D0' })
                    Text(Strings.get('copy_url')).fontSize(BODY_SMALL).fontColor('#C5C7D0').margin({ left: 6 })
                  }.padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .onClick(() => this.copyAddress())
                  Row() {
                    AppGlyph({ name: 'web', glyphSize: 16, tint: '#C5C7D0' })
                    Text(Strings.get('open_in_browser')).fontSize(BODY_SMALL).fontColor('#C5C7D0').margin({ left: 6 })
                  }.padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .onClick(() => this.openAddress())
                }.width('100%').justifyContent(FlexAlign.End)
              }.width('100%').padding({ left: 10, right: 10, bottom: 8 })
            }
          }.width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).margin({ bottom: 13 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          Text('规则').fontSize(PROFILE_SECTION_TITLE_SIZE).fontColor(this.themeColorAccent).alignSelf(ItemAlign.Start).margin({ left: 12, bottom: 8 })
          Column() {
            ProfileRow({ title: Strings.get('book_source_manage'), detail: '新建 · 导入 · 编辑或管理书源', onSelect: () => this.onOpenDetail(ProfileRoute.BOOK_SOURCE_MANAGE) })
            ProfileRow({ title: '替换净化', detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.REPLACE_RULES) })
            ProfileRow({ title: 'TXT 目录规则', detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.TXT_TOC_RULES) })
            ProfileRow({ title: Strings.get('dict_rule'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.DICTIONARY_RULES) })
            ProfileRow({ title: Strings.get('highlight_tag_config'), detail: '', last: true, onSelect: () => this.onOpenDetail(ProfileRoute.HIGHLIGHT_TAG_RULES) })
          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
          Text(Strings.get('other')).fontSize(PROFILE_SECTION_TITLE_SIZE).fontColor(this.themeColorAccent).alignSelf(ItemAlign.Start).margin({ left: 12, top: 16, bottom: 8 })
          Column() {
            ProfileRow({ title: Strings.get('ai_chat'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.AI_CHAT) })
            ProfileRow({ title: Strings.get('setting'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.APP_SETTINGS) })
            ProfileRow({ title: Strings.get('bookmark'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.ALL_BOOKMARKS) })
            ProfileRow({ title: Strings.get('read_record'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.READ_RECORDS) })
            ProfileRow({ title: Strings.get('cache_management'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.CACHE_MANAGEMENT) })
            ProfileRow({ title: Strings.get('file_manage'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.FILE_MANAGER) })
            ProfileRow({ title: Strings.get('about'), detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.ABOUT) })
            ProfileRow({ title: Strings.get('exit'), detail: '', last: true, onSelect: () => this.onExit() })
          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
        }.padding({ left: 16, right: 16, bottom: 120 }).constraintSize({ minHeight: '100%' })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => {
        const shouldCollapse = Math.abs(this.profileScroller.currentOffset().yOffset) > 70;
        if (this.collapsedHeader !== shouldCollapse) {
          // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
          this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
            this.collapsedHeader = shouldCollapse;
          });
        }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
struct ProfileRow {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop icon: string = '';
  @Prop title: string = '';
  @Prop detail: string = '';
  @Prop last: boolean = false;
  onSelect: () => void = () => {};
  private getGlyphName(): AppGlyphName {
    if (this.title === '书源管理') { return 'profileSource'; }
    if (this.title === '文件管理') { return 'profileFolder'; }
    if (this.title === '替换净化') { return 'profileFindReplace'; }
    if (this.title === 'TXT 目录规则') { return 'profileRule'; }
    if (this.title === '字典规则') { return 'navBookshelfFilled'; }
    if (this.title === '标签规则') { return 'profileSell'; }
    if (this.title === '设置') { return 'profileSettings'; }
    if (this.title === '书签') { return 'profileBookmark'; }
    if (this.title === '阅读记录') { return 'profileHistory'; }
    if (this.title === '缓存管理') { return 'profileDownload'; }
    if (this.title === '关于') { return 'profileInfo'; }
    if (this.title === 'AI 对话') { return 'profileAutoAwesome'; }
    if (this.title === '退出') { return 'profileExitToApp'; }
    return 'book';
  }
  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) { AppGlyph({ name: this.getGlyphName(), tint: '#C5C7D0', glyphSize: 20 }) }.width(34).height(34)
        Column() {
          Text(this.title).fontSize(PROFILE_ROW_TITLE_SIZE).fontColor(this.themeColorTextSecondary)
          if (this.detail.length > 0) { Text(this.detail).fontSize(PROFILE_ROW_DETAIL_SIZE).fontColor(this.themeColorTextTertiary).margin({ top: 4 }) }
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Image($r('app.media.reader_next')).width(16).height(16).fillColor('#AEB0BA')
      }.width('100%').padding({ left: 14, right: 14, top: PROFILE_ROW_VERTICAL_PADDING, bottom: PROFILE_ROW_VERTICAL_PADDING })
      if (!this.last) { Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).margin({ left: 48, right: 14 }) }
    }.width('100%').onClick(() => this.onSelect())
  }
}



