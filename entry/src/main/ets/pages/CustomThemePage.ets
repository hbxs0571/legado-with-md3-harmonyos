import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { ThemeItemDivider } from '../components/ThemeItemDivider';
import {
  CUSTOM_COLOR_SLOT_LABELS,
  CUSTOM_CONTRASTS,
  CUSTOM_CONTRAST_LABELS,
  CUSTOM_MATERIAL_VERSIONS,
  CUSTOM_MATERIAL_VERSION_LABELS,
  CUSTOM_PALETTE_STYLES,
  CUSTOM_PALETTE_STYLE_LABELS
} from '../data/model/CustomThemeColors';
import {
  CustomThemeColorSlot,
  CustomThemeEffect,
  CustomThemeIntent,
  CustomThemePicker,
  CustomThemeUiState,
  customThemeColorHex,
  customThemeColorFromHex,
  customThemeIntentColorSelected,
  customThemeIntentCustomContrastChanged,
  customThemeIntentDeepPersonalizationChanged,
  customThemeIntentDismissPicker,
  customThemeIntentMaterialVersionChanged,
  customThemeIntentOpenPicker,
  customThemeIntentPaletteStyleChanged,
  customThemePickerDaySeed,
  customThemePickerDeepColor,
  customThemePickerNightSeed,
  emptyCustomThemeUiState
} from '../domain/contract/CustomThemeContract';
import { CustomThemeViewModel } from '../viewmodel/CustomThemeViewModel';
import { appContainer } from '../di/AppContainer';
import { BODY_SMALL, LABEL_LARGE, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const CUSTOM_THEME_MENU_WIDTH: number = 260;

/**
 * 自定义主题配色页，对应上游 `ui/config/customTheme/CustomThemeScreen.kt`（269 行）。
 *
 * 结构逐块对齐：
 * ① 顶部「使用色板生成颜色」开关（上游是取反的 `enableDeepPersonalization`）；
 * ② 开关打开（= 深度个性化开）→ 「白天」「夜间」两组，各 6 个色位；
 * ③ 开关关闭 → 「种子色（日间）」「种子色（夜间）」+ 色板风格 / 对比度 / Material 版本三个下拉。
 *
 * 批6 改造后：页面只管画，状态与写盘全归 `CustomThemeViewModel`（上游 `CustomThemeViewModel.kt`）。
 * 色位编辑面板的显隐由 `uiState.activePicker` 决定，与上游 `state.activePicker` 同一份真相。
 *
 * 与上游的一处差异：上游点色位弹 `ColorPickerSheet`（Miuix 的 `ColorPalette` 色环 + hex 输入），
 * 本地 ArkUI 没有 ColorPicker 组件（`ets/component` 下零命中），所以色位点开是
 * 「hex 输入框 + 预览方块 + 重置/保存」的底部面板，能力边界（可输入、可重置、可预览）
 * 与上游一致，只是少了色环取色。
 */
@Component
export struct CustomThemePage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 容器状态，由本页在 `aboutToAppear` 绑 sink 后刷新。 */
  @State uiState: CustomThemeUiState = emptyCustomThemeUiState();
  /**
   * 配色写进网关后通知宿主重算整套主题色。
   *
   * 上游由 `ThemeEngine` 收集 `themeSettingsGateway.settings` 这条 Flow 自动重算，
   * 本地没有 Flow，按本项目其余设置页的既有做法（写网关 → 回调宿主 `applyThemeMode`）
   * 用回调补上这一步，否则改完颜色要等下次换日夜才看得到。
   */
  onThemeSettingsChanged: () => void = () => {};
  /** 上游 `ApplyLegacyPrimarySeed` 的宿主侧消费（`ThemeStore.editTheme(...).primaryColor(...)`）。 */
  onApplyPrimarySeed: (color: number) => void = (_color: number) => {};
  private model: CustomThemeViewModel | undefined = undefined;
  @State collapsedHeader: boolean = false;
  // 下拉行共用一个卡片式菜单：点开前记住本行的选项与回调。
  // 三行下拉共用一份待选数据，但显隐必须按行区分：
  // 共用一个布尔会让三个 bindPopup 同时弹开（实测会叠出三份一样的菜单）。
  @State dropdownOpenRow: number = -1;
  // 当前点开的那一行有哪些选项（每行不同）。
  @State pendingOptions: string[] = [];
  // 当前点开的那一行的回调，只在渲染用不到，不需要观察。
  private pendingPick: (value: string) => void = (_value: string) => {};
  /** 编辑面板里的 hex 文本（含 `#`）。面板显隐看 `uiState.activePicker`。 */
  @State editingHex: string = '';
  /** 上一次通知宿主时的设置签名，用来判断「设置真变了」而不是「只是开了取色面板」。 */
  private lastThemeSignature: string | undefined = undefined;
  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const model = new CustomThemeViewModel(appContainer().themeSettingsGateway);
    model.bindStateSink((state: CustomThemeUiState) => {
      this.uiState = state;
      this.notifyThemeChangedOnce(state);
    });
    model.bindEffectSink((effect: CustomThemeEffect) => this.onEffect(effect));
    this.model = model;
    model.initialize();
  }

  /**
   * 设置真变了才通知宿主重算配色。
   *
   * 上游 `ThemeEngine` 收的是 `settings` 这条 Flow，`activePicker` 不在里面，所以开/关取色面板
   * 不会触发重算；本地没有 Flow，用「除 `activePicker` 外 18 项拼签名比对」还原这个语义。
   * 首次 sink 与 `initialize()` 重读拿到的是同一份值，签名不变，因此不会在进页面时白跑一次。
   */
  private notifyThemeChangedOnce(state: CustomThemeUiState): void {
    const signature = [
      state.enableDeepPersonalization ? '1' : '0', state.themeColor, state.secondaryThemeColor,
      state.primaryTextColor, state.secondaryTextColor, state.themeBackgroundColor, state.labelContainerColor,
      state.themeColorNight, state.secondaryThemeColorNight, state.primaryTextColorNight,
      state.secondaryTextColorNight, state.themeBackgroundColorNight, state.labelContainerColorNight,
      state.primarySeedColor, state.nightPrimarySeedColor,
      state.paletteStyle, state.customContrast, state.materialVersion
    ].join('|');
    if (this.lastThemeSignature === undefined) {
      this.lastThemeSignature = signature;
      return;
    }
    if (this.lastThemeSignature === signature) {
      return;
    }
    this.lastThemeSignature = signature;
    this.onThemeSettingsChanged();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  private onEffect(effect: CustomThemeEffect): void {
    if (effect.kind === 'ApplyLegacyPrimarySeed') {
      this.onApplyPrimarySeed(effect.color);
    } else {
      this.onUnavailableAction(effect.message);
    }
  }

  private send(intent: CustomThemeIntent): void {
    this.model?.onIntent(intent);
  }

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

  /**
   * 取第 slot 个色位的当前值（`#RRGGBB`，空串 = 未设置）。
   *
   * 0..5 是日间六项、6..11 是夜间六项；12/13 是种子色模式下的日间/夜间种子色
   * （上游 `customPrimary` / `customNightPrimary`，与六项颜色是两组不同的键）。
   * 12 项颜色统一从 `uiState` 的 Int 取，经 `customThemeColorHex` 转成本地 hex 口径。
   */
  private slotValue(slot: number): string {
    if (slot === 12) { return customThemeColorHex(this.uiState.primarySeedColor); }
    if (slot === 13) { return customThemeColorHex(this.uiState.nightPrimarySeedColor); }
    const day = slot < 6;
    switch (slot % 6) {
      case 0: return customThemeColorHex(day ? this.uiState.themeColor : this.uiState.themeColorNight);
      case 1: return customThemeColorHex(day ? this.uiState.secondaryThemeColor : this.uiState.secondaryThemeColorNight);
      case 2: return customThemeColorHex(day ? this.uiState.primaryTextColor : this.uiState.primaryTextColorNight);
      case 3: return customThemeColorHex(day ? this.uiState.secondaryTextColor : this.uiState.secondaryTextColorNight);
      case 4: return customThemeColorHex(day ? this.uiState.themeBackgroundColor : this.uiState.themeBackgroundColorNight);
      default: return customThemeColorHex(day ? this.uiState.labelContainerColor : this.uiState.labelContainerColorNight);
    }
  }

  private slotLabel(slot: number): string {
    if (slot === 12) { return '种子色（日间）'; }
    if (slot === 13) { return '种子色（夜间）'; }
    return `${slot < 6 ? '白天' : '夜间'} · ${CUSTOM_COLOR_SLOT_LABELS[slot % 6]}`;
  }

  /** 本地槽位号 → 上游 `CustomThemePicker`（12/13 是种子色，其余按日/夜映射到 12 个色槽）。 */
  private pickerOf(slot: number): CustomThemePicker {
    if (slot === 12) { return customThemePickerDaySeed(); }
    if (slot === 13) { return customThemePickerNightSeed(); }
    const day = slot < 6;
    switch (slot % 6) {
      case 0: return customThemePickerDeepColor(day ? CustomThemeColorSlot.Primary : CustomThemeColorSlot.PrimaryNight);
      case 1:
        return customThemePickerDeepColor(day ? CustomThemeColorSlot.Secondary : CustomThemeColorSlot.SecondaryNight);
      case 2:
        return customThemePickerDeepColor(day ? CustomThemeColorSlot.PrimaryText : CustomThemeColorSlot.PrimaryTextNight);
      case 3:
        return customThemePickerDeepColor(
          day ? CustomThemeColorSlot.SecondaryText : CustomThemeColorSlot.SecondaryTextNight);
      case 4:
        return customThemePickerDeepColor(day ? CustomThemeColorSlot.Background : CustomThemeColorSlot.BackgroundNight);
      default:
        return customThemePickerDeepColor(
          day ? CustomThemeColorSlot.LabelContainer : CustomThemeColorSlot.LabelContainerNight);
    }
  }

  /** 打开某个色位的编辑面板：上游 `onIntent(OpenPicker(DeepColor(slot)))`。 */
  private openSlot(slot: number): void {
    this.editingHex = this.slotValue(slot);
    this.send(customThemeIntentOpenPicker(this.pickerOf(slot)));
  }

  /** 关掉编辑面板：上游 `onIntent(DismissPicker)`。 */
  private closeSlot(): void {
    this.editingHex = '';
    this.send(customThemeIntentDismissPicker());
  }

  /** 保存当前编辑的色位：上游 `onIntent(ColorSelected(color))`。空串等价「未设置」（Int 0）。 */
  private commitSlot(value: string): void {
    this.send(customThemeIntentColorSelected(customThemeColorFromHex(value)));
    this.editingHex = '';
  }

  private styleLabel(value: string): string {
    const index = CUSTOM_PALETTE_STYLES.indexOf(value);
    return index >= 0 ? CUSTOM_PALETTE_STYLE_LABELS[index] : CUSTOM_PALETTE_STYLE_LABELS[0];
  }

  private contrastLabel(value: string): string {
    const index = CUSTOM_CONTRASTS.indexOf(value);
    return index >= 0 ? CUSTOM_CONTRAST_LABELS[index] : CUSTOM_CONTRAST_LABELS[0];
  }

  private materialLabel(value: string): string {
    const index = CUSTOM_MATERIAL_VERSIONS.indexOf(value);
    return index >= 0 ? CUSTOM_MATERIAL_VERSION_LABELS[index] : CUSTOM_MATERIAL_VERSION_LABELS[0];
  }

  /** 色位行的右侧：有值显示色块 + hex，无值显示「点击选择」。 */
  @Builder
  private SlotRow(slot: number) {
    Row() {
      Text(this.slotLabel(slot)).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      if (this.slotValue(slot).length > 0) {
        Row() {
          Text(this.slotValue(slot)).fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary).margin({ right: 8 })
          Row().width(28).height(28).borderRadius(14).backgroundColor(this.slotValue(slot))
            .border({ width: 1, color: this.themeColorTextTertiary })
        }
      } else {
        Text(Strings.get('click_to_select')).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
      }
      Image($r('app.media.reader_next')).width(16).height(16).fillColor(this.themeColorTextTertiary)
        .margin({ left: 4 })
    }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
      .onClick(() => this.openSlot(slot))
  }

  @Builder
  private ColorEditor() {
    Column() {
      Row() {
        Text(Strings.get('select_color')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text('重置').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .onClick(() => { this.editingHex = ''; this.commitSlot(''); })
        Text('保存').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 18 })
          .onClick(() => this.commitSlot(this.editingHex))
      }.width('100%').padding({ bottom: 12 })
      Row() {
        // 预览方块：对齐上游 `ColorPickerSheet` 的 40dp 预览块，未设置时显示棋盘底。
        Row().width(48).height(48).borderRadius(8)
          .backgroundColor(this.editingHex.length > 0 ? this.editingHex : this.themeColorSurfacePrimary)
          .border({ width: 1, color: this.themeColorTextTertiary })
        TextInput({ text: this.editingHex, placeholder: '#RRGGBB' })
          .layoutWeight(1).margin({ left: 12 })
          .onChange((value: string) => this.editingHex = value)
      }.width('100%')
      Text('留空表示沿用日间颜色（夜间）或未设置（日间）。')
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 10 })
    }.width('100%').padding(16)
      .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceElevated)
      .borderRadius(this.themeCardRadius)
      .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
      .margin({ left: 16, right: 16, bottom: 12 })
  }

  /**
   * 下拉行：点开卡片式菜单选一项。
   *
   * 选项是逐行不同的入参，所以行自己保存 pending 的选项与回调，
   * 菜单面板由行内 `bindPopup` 挂载（`UiMenuPanel` 只负责画与回传 key）。
   */
  private dropdownItems(): UiMenuItem[] {
    return this.pendingOptions.map((option: string): UiMenuItem => {
      return { key: option, title: option };
    });
  }

  @Builder
  private DropdownMenuPanel() {
    UiMenuPanel({
      items: this.dropdownItems(),
      panelWidth: CUSTOM_THEME_MENU_WIDTH,
      onSelect: (key: string) => {
        this.dropdownOpenRow = -1;
        this.pendingPick(key);
      }
    })
  }

  @Builder
  private DropdownRow(row: number, title: string, value: string, options: string[], onPick: (value: string) => void) {
    Row() {
      Text(title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      Text(value).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent)
      Image($r('app.media.reader_next')).width(16).height(16).fillColor(this.themeColorTextTertiary)
        .margin({ left: 4 })
    }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
      .onClick(() => {
        // 每行点开前把本行的选项与回调记下来，面板只读这份。
        this.pendingOptions = options;
        this.pendingPick = onPick;
        this.dropdownOpenRow = this.dropdownOpenRow === row ? -1 : row;
      })
      .bindPopup(this.dropdownOpenRow === row, {
        builder: this.DropdownMenuPanel,
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: CUSTOM_THEME_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => {
          // 只有本行自己关闭时才把行号清掉，别的行关不掉本行。
          if (!event.isVisible && this.dropdownOpenRow === row) {
            this.dropdownOpenRow = -1;
          }
        }
      })
  }

  build() {
    Column() {
      CollapsingSettingsHeader({
        title: '自定义颜色', collapsed: this.collapsedHeader, onBack: () => this.onBack()
      })

      Scroll(this.settingsScroller) {
        Column() {
          // ① 「使用色板生成颜色」：上游 checked = !enableDeepPersonalization，取反关系必须保留。
          Column() {
            Row() {
              Column() {
                Text(Strings.get('theme_manage_use_palette_colors')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
                Text('关闭后由种子色自动生成整套配色').fontSize(BODY_SMALL)
                  .fontColor(this.themeColorTextTertiary).margin({ top: 3 })
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              UiSwitchControl({
                checked: !this.uiState.enableDeepPersonalization,
                interactive: false,
                onChange: (enabled: boolean) => {
                  this.send(customThemeIntentDeepPersonalizationChanged(!enabled));
                }
              })
            }.padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .onClick(() => {
                // 上游 checked = !enableDeepPersonalization，取反关系必须保留。
                this.send(customThemeIntentDeepPersonalizationChanged(!this.uiState.enableDeepPersonalization));
              })
          }.width('calc(100% - 32vp)').margin({ left: 16, right: 16, top: 12 })
            .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
            .borderRadius(this.themeCardRadius)
            .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
            .backgroundImage(this.themeContainerBackground.length > 0
              ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)

          if (this.uiState.enableDeepPersonalization) {
            // ② 深度个性化开：日/夜各 6 个色位，顺序对齐 `strings.xml:1729-1734`。
            Text(Strings.get('day')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorAccent)
              .alignSelf(ItemAlign.Start).padding({ left: 18, top: 20, bottom: 8 })
            Column() {
              ForEach([0, 1, 2, 3, 4, 5], (slot: number) => {
                if (slot > 0) { ThemeItemDivider() }
                this.SlotRow(slot)
              }, (slot: number) => `day-${slot}`)
            }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 })
              .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
              .borderRadius(this.themeCardRadius)
              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
              .backgroundImage(this.themeContainerBackground.length > 0
                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)

            Text('夜间').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorAccent)
              .alignSelf(ItemAlign.Start).padding({ left: 18, top: 20, bottom: 8 })
            Column() {
              ForEach([6, 7, 8, 9, 10, 11], (slot: number) => {
                if (slot > 6) { ThemeItemDivider() }
                this.SlotRow(slot)
              }, (slot: number) => `night-${slot}`)
            }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 })
              .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
              .borderRadius(this.themeCardRadius)
              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
              .backgroundImage(this.themeContainerBackground.length > 0
                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          } else {
            // ③ 种子色模式：两个种子色 + 三个下拉。上游这三个下拉的消费者是 HCT 生成器，
            // 本地只落盘（ArkUI 无等价算法），差异写在 ZIP-THEME A6 行备注。
            Text('自定义颜色').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorAccent)
              .alignSelf(ItemAlign.Start).padding({ left: 18, top: 20, bottom: 8 })
            Column() {
              this.SlotRow(12)
              ThemeItemDivider()
              this.SlotRow(13)
              ThemeItemDivider()
              this.DropdownRow(0, '色板风格', this.styleLabel(this.uiState.paletteStyle),
                CUSTOM_PALETTE_STYLE_LABELS, (value: string) => {
                  const index = CUSTOM_PALETTE_STYLE_LABELS.indexOf(value);
                  this.send(customThemeIntentPaletteStyleChanged(index >= 0 ? CUSTOM_PALETTE_STYLES[index] : 'tonalSpot'));
                })
              ThemeItemDivider()
              this.DropdownRow(1, '对比度', this.contrastLabel(this.uiState.customContrast),
                CUSTOM_CONTRAST_LABELS, (value: string) => {
                  const index = CUSTOM_CONTRAST_LABELS.indexOf(value);
                  this.send(customThemeIntentCustomContrastChanged(index >= 0 ? CUSTOM_CONTRASTS[index] : 'Default'));
                })
              ThemeItemDivider()
              this.DropdownRow(2, 'Material 版本', this.materialLabel(this.uiState.materialVersion),
                CUSTOM_MATERIAL_VERSION_LABELS, (value: string) => {
                  const index = CUSTOM_MATERIAL_VERSION_LABELS.indexOf(value);
                  this.send(customThemeIntentMaterialVersionChanged(index >= 0 ? CUSTOM_MATERIAL_VERSIONS[index] : 'material3'));
                })
            }.width('calc(100% - 32vp)').margin({ left: 16, right: 16 })
              .backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary)
              .borderRadius(this.themeCardRadius)
              .border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor })
              .backgroundImage(this.themeContainerBackground.length > 0
                ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          }

          Column().height(32)
        }.width('100%')
      }.layoutWeight(1).scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .onDidScroll(() => this.updateHeader())

      // 色位编辑面板：上游是 `ColorPickerSheet`（底部弹层），这里用底部固定面板对齐。
      if (this.uiState.activePicker !== undefined) {
        this.ColorEditor()
      }
    }.width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .backgroundImage(this.themeAppBackground.length > 0
        ? `file://${this.themeAppBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
  }
}
