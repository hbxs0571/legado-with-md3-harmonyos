/**
 * 欢迎引导页，逐项对齐上游 `feature/onboarding/OnboardingScreen.kt`（400 行）。
 *
 * 状态与动作边界（本仓已确立的形态，见 `pages/ReaderSettingsPage.ets`）：
 * - 业务状态全部来自 `@Prop state`（`OnboardingUiState`），本页只读不改；
 * - 业务动作一律发 `onIntent(...)`，由 `viewmodel/OnboardingViewModel.ets` 处理；
 * - 形态参数（`localBooksPath`/`readerNightMode`）与环境（主题色、状态栏高度）仍是独立 `@Prop`。
 *
 * 与上游一致的三处结构：
 * - `BackHandler { onIntent(Prev) }` —— 返回键是「上一页」，不是「下一步」；
 * - 三个弹窗（忙碌 / 远端备份选择 / 恢复失败）都是真正的 dialog，不是页内遮罩；
 * - 第 0 页正文是随包 Markdown 原文渲染（`privacyPolicy.md` / `disclaimer.md`），不是手写文案。
 */
import { AppGlyph } from '../components/AppGlyph';
import { MarkdownIntro } from '../components/MarkdownIntro';
import { ThemeColorSelector, ThemeModeSelector } from '../components/ThemeSelectors';
import {
  BODY_MEDIUM, BODY_MEDIUM_LINE_HEIGHT, BODY_SMALL, BODY_SMALL_LINE_HEIGHT, HEADLINE_LARGE,
  HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_LINE_HEIGHT, LABEL_SMALL,
  LABEL_SMALL_LINE_HEIGHT, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_LINE_HEIGHT
} from '../components/typography/TypographyTokens';
import {
  OnboardingIntent,
  OnboardingUiState,
  emptyOnboardingUiState,
  onboardingIntentDismissBackupSelector,
  onboardingIntentDismissRestoreError,
  onboardingIntentFetchBackups,
  onboardingIntentNext,
  onboardingIntentRestoreBackup,
  onboardingIntentRestoreLocalFile,
  onboardingIntentSaveAndTestWebDav,
  onboardingIntentSelectFolder,
  onboardingIntentSelectTheme,
  onboardingIntentSetThemeMode,
  onboardingIntentStartLocalRestore,
  onboardingIntentUpdateAppAccessPassword,
  onboardingIntentUpdateWebDavAccount,
  onboardingIntentUpdateWebDavPassword,
  onboardingIntentUpdateWebDavUrl
} from '../domain/contract/OnboardingContract';
import { Strings } from '../lib/Strings';

/** 上游 `ThemeColorSelector` 的调色板取值区间（`data/ThemePalette.ets:95-96`）。 */
const PALETTE_MIN: number = 0;
const PALETTE_MAX: number = 13;

@Component
export struct OnboardingPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  /**
   * 状态栏高度（vp），由 `pages/Index.ets` 的 `publishAppTopInset()` 广播。
   *
   * 全屏布局下页面画到状态栏底下，欢迎页外层必须自己让开这段，
   * 否则第一屏的图标会与状态栏图标重叠。上游 `OnboardingScreen.kt:51-52`
   * 在外层 `Column` 上挂 `windowInsetsPadding(WindowInsets.safeDrawing)`，
   * 本地等价做法就是读这个既有广播键（仓库口径，见 `BookInfoPage.ets`）。
   */
  @StorageProp('appTopInset') appTopInset: number = 0;

  /**
   * 唯一业务状态。
   *
   * `@Watch('onStateChanged')` 是因为三个弹窗的开合由 `busyText` / `backupNames` /
   * `restoreErrorMessage` 三个字段驱动（上游是 `BusyDialog(state.busyText)` 等三个
   * 「有值就渲染」的 Composable）。ArkTS 里 `@Watch` 只能挂在被观察的变量上，
   * 所以观察整个 `state`，在回调里统一 `syncDialogs()`。
   */
  @Prop @Watch('onStateChanged') state: OnboardingUiState = emptyOnboardingUiState();
  /** 唯一业务入口。 */
  onIntent: (intent: OnboardingIntent) => void = (_intent: OnboardingIntent): void => {};
  /** 本地书籍目录（宿主注入的路径字符串，不是业务状态）。 */
  @Prop localBooksPath: string = '';
  /** 当前是否深色，由 Index 传入（`ThemeModeResolver.isDarkTheme` 派生），调色板预览据此取日/夜色值。 */
  @Prop readerNightMode: boolean = false;

  /** 备份选择框的 dialog id（-1 表示未打开），与 `syncDialogs()` 配对。 */
  private selectorDialogId: number = -1;
  /** 恢复失败框的 dialog id（-1 表示未打开）。 */
  private errorDialogId: number = -1;
  private selectorDialogBuilder: () => void = () => {};
  private errorDialogBuilder: () => void = () => {};

  // ---- 状态读取器（body 里沿用原 `this.xxx` 写法，不需要改引用） ----

  page(): number {
    return this.state.page;
  }

  pageCount(): number {
    return this.state.pageCount;
  }

  webDavUrl(): string {
    return this.state.webDavUrl;
  }

  webDavAccount(): string {
    return this.state.webDavAccount;
  }

  webDavPassword(): string {
    return this.state.webDavPassword;
  }

  appAccessPassword(): string {
    return this.state.appAccessPassword;
  }

  bookFolderUri(): string | undefined {
    return this.state.bookFolderUri;
  }

  /** 文件夹一栏的显示文本：未选时用上游 `welcome_book_folder_not_selected`。 */
  private bookFolderText(): string {
    const uri: string | undefined = this.state.bookFolderUri;
    if (uri === undefined || uri.length === 0) {
      return Strings.get('welcome_book_folder_not_selected');
    }
    return uri;
  }

  privacyPolicy(): string {
    return this.state.privacyPolicy;
  }

  disclaimer(): string {
    return this.state.disclaimer;
  }

  /** 忙碌提示（`undefined` 表示不显示），对齐上游 `BusyDialog(state.busyText)`。 */
  busyText(): string | undefined {
    return this.state.busyText;
  }

  /** 远端备份文件名列表（`undefined` 表示不显示），对齐上游 `BackupSelectorDialog(state.backupNames)`。 */
  backupNames(): string[] | undefined {
    return this.state.backupNames;
  }

  /** 恢复失败文案（`undefined` 表示不显示），对齐上游 `RestoreErrorDialog(state.restoreErrorMessage)`。 */
  restoreErrorMessage(): string | undefined {
    return this.state.restoreErrorMessage;
  }

  /**
   * 日夜模式三档，从 `state.themeMode`（字符串 `"0"/"1"/"2"`）转成本地
   * `ThemeModeSelector` 要的数字。非法值回落 0（跟随系统）。
   */
  themeModeIndex(): number {
    const parsed: number = Number.parseInt(this.state.themeMode, 10);
    if (!Number.isFinite(parsed)) {
      return 0;
    }
    return Math.max(0, Math.min(2, parsed));
  }

  /**
   * 调色板序号，从 `state.theme.appTheme`（字符串 `"0".."13"`）转成本地
   * `ThemeColorSelector` 要的数字。非法值回落 0。
   */
  paletteIndex(): number {
    const raw: string | undefined = this.state.theme.appTheme;
    if (raw === undefined || raw.length === 0) {
      return PALETTE_MIN;
    }
    const parsed: number = Number.parseInt(raw, 10);
    if (!Number.isFinite(parsed)) {
      return PALETTE_MIN;
    }
    return Math.max(PALETTE_MIN, Math.min(PALETTE_MAX, parsed));
  }

  /** 上游 `pageTitle(page)` 的四条文案（`values-zh-rCN/strings.xml:1816-1819`）。 */
  private pageTitle(): string {
    if (this.page() === 0) { return '欢迎'; }
    if (this.page() === 1) { return '备份与恢复'; }
    if (this.page() === 2) { return '书籍文件夹'; }
    return Strings.get('onboarding_title_theme');
  }

  /** 上游 `pageSummary(page)` 的四条文案（`values-zh-rCN/strings.xml:1820-1823`）。 */
  private pageSummary(): string {
    if (this.page() === 0) { return '请先阅读应用的服务条款与用户协议。'; }
    if (this.page() === 1) { return '此处可设置云同步与恢复应用备份。'; }
    if (this.page() === 2) { return '请选择保存本地书籍的文件夹。'; }
    return Strings.get('onboarding_summary_theme');
  }

  /** 上游 `nextButtonText(page, pageCount)`（`:1824-1826`）。 */
  private nextButtonText(): string {
    if (this.page() === 0) { return '阅读并同意'; }
    if (this.page() >= this.pageCount() - 1) { return '完成'; }
    return Strings.get('onboarding_next_step');
  }

  /**
   * 三个对话框（忙碌 / 远端备份选择 / 恢复失败）用 `openCustomDialog` 独立开合，
   * 不用 bindContentCover 或页内遮罩：上游 `OnboardingScreen.kt:220-269` 的
   * `BusyDialog` / `BackupSelectorDialog` / `RestoreErrorDialog` 都是 `AppAlertDialog`，
   * 是真正的弹窗而不是页面的一部分。本仓 `pages/AppBackupSettingsPage.ets:404-433`
   * 已验证这个 SDK 版本下 `openCustomDialog` 的 builder 能挂载。
   */
  private syncDialogs(): void {
    const names: string[] | undefined = this.backupNames();
    const errorText: string | undefined = this.restoreErrorMessage();
    const wantSelector: boolean = names !== undefined && names.length > 0
      && (errorText === undefined || errorText.length === 0);
    if (!wantSelector && this.selectorDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.selectorDialogId);
      this.selectorDialogId = -1;
    }
    if (wantSelector && this.selectorDialogId < 0) {
      this.selectorDialogBuilder = (): void => { this.BackupSelectorContent(); };
      this.getUIContext().getPromptAction().openCustomDialog({
        builder: this.selectorDialogBuilder,
        autoCancel: false,
        alignment: DialogAlignment.Center,
        onWillDismiss: () => {
          this.selectorDialogId = -1;
          this.onIntent(onboardingIntentDismissBackupSelector());
        }
      }).then((id: number) => {
        this.selectorDialogId = id;
      }).catch((error: Error) => {
        console.warn('打开备份选择对话框失败:', error);
      });
    }
    const wantError: boolean = errorText !== undefined && errorText.length > 0;
    if (!wantError && this.errorDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.errorDialogId);
      this.errorDialogId = -1;
    }
    if (wantError && this.errorDialogId < 0) {
      this.errorDialogBuilder = (): void => { this.RestoreErrorContent(); };
      this.getUIContext().getPromptAction().openCustomDialog({
        builder: this.errorDialogBuilder,
        autoCancel: false,
        alignment: DialogAlignment.Center,
        onWillDismiss: () => {
          this.errorDialogId = -1;
          this.onIntent(onboardingIntentDismissRestoreError());
        }
      }).then((id: number) => {
        this.errorDialogId = id;
      }).catch((error: Error) => {
        console.warn('打开恢复失败对话框失败:', error);
      });
    }
  }

  private closeDialogs(): void {
    if (this.selectorDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.selectorDialogId);
      this.selectorDialogId = -1;
    }
    if (this.errorDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.errorDialogId);
      this.errorDialogId = -1;
    }
  }

  onStateChanged(): void {
    this.syncDialogs();
  }

  aboutToAppear(): void {
    // 首帧就要把已存在的对话框状态对齐（例如页面重建时 busyText 仍有值）。
    this.syncDialogs();
  }

  aboutToDisappear(): void {
    this.closeDialogs();
  }

  /**
   * 忙碌弹窗，对齐上游 `OnboardingScreen.kt:220-230 BusyDialog`：
   * 转圈 + 一行文案，`onDismissRequest = CancelBusy`（可取消）。
   */
  @Builder
  private BusyContent() {
    Row({ space: 16 }) {
      LoadingProgress().width(28).height(28).color(this.themeColorAccent)
      Text(this.busyText() ?? '').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .lineHeight(BODY_MEDIUM_LINE_HEIGHT).layoutWeight(1)
    }.width(280).padding(24).borderRadius(28)
      .backgroundColor(this.themeColorSurfaceElevated)
      .alignItems(VerticalAlign.Center)
  }

  /**
   * 远端备份选择框，对齐上游 `OnboardingScreen.kt:232-252 BackupSelectorDialog`：
   * 标题「选择恢复文件」，列表逐条可点，点中即 `RestoreBackup(name)`。
   */
  @Builder
  private BackupSelectorContent() {
    Column() {
      Text(Strings.get('select_restore_file')).fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .alignSelf(ItemAlign.Start)
      Scroll() {
        Column() {
          ForEach(this.backupNames() ?? [], (name: string) => {
            Text(name).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').padding({ left: 4, right: 4, top: 10, bottom: 10 })
              .borderRadius(8).onClick(() => this.onIntent(onboardingIntentRestoreBackup(name)))
          }, (name: string) => name)
        }.width('100%').alignItems(HorizontalAlign.Start)
      }.width('100%').constraintSize({ maxHeight: 360 }).scrollBar(BarState.Off)
        .margin({ top: 12 })
      Row() {
        Blank()
        Button('取消').type(ButtonType.Normal).height(40).borderRadius(20)
          .backgroundColor(this.themeColorSurfaceTertiary).fontColor(this.themeColorAccent)
          .onClick(() => this.onIntent(onboardingIntentDismissBackupSelector()))
      }.width('100%').margin({ top: 12 })
    }
    .width(312).padding(24).borderRadius(28)
    .backgroundColor(this.themeColorSurfaceElevated)
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 恢复失败框，对齐上游 `OnboardingScreen.kt:254-269 RestoreErrorDialog`：
   * 标题「恢复」、正文是错误文案、「确定」执行 `StartLocalRestore`（改从本地文件恢复）。
   */
  @Builder
  private RestoreErrorContent() {
    Column() {
      Text('恢复').fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .alignSelf(ItemAlign.Start)
      Text(this.restoreErrorMessage() ?? '').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
        .lineHeight(BODY_MEDIUM_LINE_HEIGHT).width('100%').margin({ top: 12 })
      Row() {
        Button('取消').type(ButtonType.Normal).layoutWeight(1).height(40).borderRadius(20)
          .backgroundColor(this.themeColorSurfaceTertiary).fontColor(this.themeColorAccent)
          .onClick(() => this.onIntent(onboardingIntentDismissRestoreError()))
        Button(Strings.get('dialog_confirm')).type(ButtonType.Normal).layoutWeight(1).height(40).borderRadius(20)
          .backgroundColor(this.themeColorAccent).fontColor(this.themeColorSurfacePrimary)
          .margin({ left: 12 }).onClick(() => this.onIntent(onboardingIntentStartLocalRestore()))
      }.width('100%').margin({ top: 20 })
    }
    .width(312).padding(24).borderRadius(28)
    .backgroundColor(this.themeColorSurfaceElevated)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private pageContent() {
    if (this.page() === 0) {
      // 上游 `OnboardingScreen.kt:150-160 PrivacyPage`：
      // `Column(verticalScroll, padding 16)` → 标题「用户隐私与协议」(titleMedium, secondary 色) →
      // `MarkdownBlock(state.privacyPolicy)` → 标题「免责声明」→ `MarkdownBlock(state.disclaimer)`。
      // 两份正文是随包资源原文（`resources/rawfile/privacyPolicy.md` / `disclaimer.md`），
      // 与上游 `assets/` 下同名文件逐字节一致，不在页面里手写。
      Scroll() {
        Column() {
          Text(Strings.get('privacy_policy')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorAccent)
            .alignSelf(ItemAlign.Start).margin({ bottom: 8 })
          MarkdownIntro({
            source: this.privacyPolicy(),
            textColor: this.themeColorTextSecondary,
            bodySize: TITLE_SMALL,
            bodyLineHeight: TITLE_SMALL_LINE_HEIGHT
          })
          Text('免责声明').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorAccent)
            .alignSelf(ItemAlign.Start).margin({ top: 16, bottom: 8 })
          MarkdownIntro({
            source: this.disclaimer(),
            textColor: this.themeColorTextSecondary,
            bodySize: TITLE_SMALL,
            bodyLineHeight: TITLE_SMALL_LINE_HEIGHT
          })
        }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).scrollBar(BarState.Off)
        .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
    } else if (this.page() === 1) {
      // 上游 `OnboardingScreen.kt:161-217 WebDavPage`：`Column(verticalScroll, padding 16, spacedBy 8)`
      // 内依次是三个可编辑的 `AppTextField`（服务器 / 账号 / 密码）、
      // `Row(spacedBy 12, padding top 4)` 里两个 `MediumTonalButton`（「恢复」= FetchBackups、
      // 「保存」= SaveAndTestWebDav）、`AppText(set_local_password_summary, labelSmall)`、
      // 最后一个 `AppTextField(appAccessPassword, label = set_local_password)`。
      Scroll() {
        Column({ space: 8 }) {
          TextInput({ text: this.webDavUrl(), placeholder: Strings.get('web_dav_url') })
            .width('100%').height(52).borderRadius(6)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
            .onChange((value: string) => this.onIntent(onboardingIntentUpdateWebDavUrl(value)))
          TextInput({ text: this.webDavAccount(), placeholder: Strings.get('web_dav_account') })
            .width('100%').height(52).borderRadius(6)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
            .onChange((value: string) => this.onIntent(onboardingIntentUpdateWebDavAccount(value)))
          TextInput({ text: this.webDavPassword(), placeholder: Strings.get('web_dav_pw') })
            .type(InputType.Password).width('100%').height(52).borderRadius(6)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
            .onChange((value: string) => this.onIntent(onboardingIntentUpdateWebDavPassword(value)))
          // 上游两个按钮同排、等宽（`Modifier.weight(1f)`），文案分别是「恢复」与「保存」。
          Row({ space: 12 }) {
            Button('恢复').type(ButtonType.Normal).layoutWeight(1).height(40).borderRadius(20)
              .backgroundColor(this.themeColorSurfaceTertiary).fontColor(this.themeColorAccent)
              .onClick(() => this.onIntent(onboardingIntentFetchBackups()))
            Button('保存').type(ButtonType.Normal).layoutWeight(1).height(40).borderRadius(20)
              .backgroundColor(this.themeColorAccent).fontColor(this.themeColorSurfacePrimary)
              .onClick(() => this.onIntent(onboardingIntentSaveAndTestWebDav()))
          }.width('100%').margin({ top: 4 })
          // 上游 `set_local_password_summary`（`values-zh-rCN/strings.xml:1546`），一字不改。
          Text(Strings.get('set_local_password_summary'))
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).lineHeight(LABEL_SMALL_LINE_HEIGHT)
            .width('100%').margin({ top: 8 })
          TextInput({ text: this.appAccessPassword(), placeholder: Strings.get('set_local_password') })
            .type(InputType.Password).width('100%').height(52).borderRadius(6)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
            .onChange((value: string) => this.onIntent(onboardingIntentUpdateAppAccessPassword(value)))
        }.width('100%').alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16 })
      .scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
    } else if (this.page() === 2) {
      // 上游 `OnboardingScreen.kt:290-324 BookFolderPage`：
      // `Column(verticalScroll, padding 16)` →
      // `AppText(welcome_book_folder_tip, bodySmall, onSurfaceVariant)` →
      // `AppText(select_book_folder, titleMedium, padding top 12)` →
      // `AppText(state.bookFolderUri ?: welcome_book_folder_not_selected, bodySmall, onSurfaceVariant,
      //   maxLines 3, Ellipsis, padding top 8)` →
      // `MediumTonalButton(SelectFolder, text = select_folder, padding top 12)`。
      // 本地原来这一页是「暂不支持选择外部书籍目录」的说明，与上游不符，这里按上游补上真正的选择入口。
      Scroll() {
        Column() {
          Text(Strings.get('welcome_book_folder_tip'))
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).lineHeight(BODY_SMALL_LINE_HEIGHT)
            .width('100%')
          Text(Strings.get('select_book_folder')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .alignSelf(ItemAlign.Start).margin({ top: 12 })
          Text(this.bookFolderText())
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).lineHeight(BODY_SMALL_LINE_HEIGHT)
            .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%').margin({ top: 8 })
          Button(Strings.get('select_folder')).type(ButtonType.Normal).height(40).borderRadius(20)
            .backgroundColor(this.themeColorSurfaceTertiary).fontColor(this.themeColorAccent)
            .padding({ left: 20, right: 20 }).margin({ top: 12 })
            .onClick(() => this.onIntent(onboardingIntentSelectFolder()))
        }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
      }.scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
    } else {
      // 上游 `OnboardingScreen.kt:326-359 ThemePage` 只有两个节点：
      // `ThemeModeSelector`（:339-344）与 `padding(top = 16.dp)` 包裹的 `ThemeColorSelector`（:345-357）。
      // 没有预览卡、没有分组标题、没有说明文字，本地照此只留这两个组件。
      Column() {
        ThemeModeSelector({
          selectedMode: this.themeModeIndex(),
          onModeSelected: (mode: number) => {
            // 上游 `SetThemeMode(value)` 的 value 是字符串三档，本地组件给的是数字，这里转回字符串。
            this.onIntent(onboardingIntentSetThemeMode(`${mode}`));
          }
        })
        // 上游 `Box(Modifier.padding(top = 16.dp))`。用独立 Blank 而不是 margin，
        // 否则会与父 Column 的默认排布叠加。
        Blank().height(16)
        ThemeColorSelector({
          selectedIndex: this.paletteIndex(),
          isDark: this.readerNightMode,
          onPaletteSelected: (index: number) => {
            // 上游 `SelectTheme(value)` 的 value 是 `appTheme` 字符串（"0".."13"）。
            this.onIntent(onboardingIntentSelectTheme(`${index}`));
          }
        })
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
        .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
    }
  }

  build() {
    Column() {
      // 上游 `OnboardingScreen.kt:55-56` 用的是 `ic_launcher_foreground`（只有图形、没有底色），
      // 尺寸 128×96 + ContentScale.Crop。本地对应的就是分层图标里那张前景图。
      // ArkUI 的 ImageFit 没有 Crop，`Cover` 即「等比填满并裁掉溢出」，语义相同。
      Image($r('app.media.app_icon_foreground')).width(128).height(96).objectFit(ImageFit.Cover)
        .margin({ top: 16, bottom: 8 })
      Text(this.pageTitle()).fontSize(HEADLINE_LARGE).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
      Text(this.pageSummary()).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4, bottom: 12 })
      Progress({ value: this.page(), total: this.pageCount(), type: ProgressType.Linear })
        .width('calc(100% - 32vp)').height(4).color(this.themeColorAccent)
        .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
        .margin({ left: 16, right: 16, bottom: 10 })
        .animation({ duration: 300, curve: Curve.EaseInOut })
      // 卡片拆成两层：外层只占位（layoutWeight），内层才是卡片、高度随内容。
      // 上游 `OnboardingScreen.kt:109-114` 是 `Box(fillMaxSize())` 里放 `GlassCard(fillMaxWidth())`——
      // 卡片高度随内容、贴顶，短页下方留白。
      Column() {
        Column() {
          this.pageContent()
        }
        .width('100%')
        .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfaceTertiary))
        .borderRadius(18)
        .clip(true)
      }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      Row() {
        Blank()
        // 上游 `OnboardingScreen.kt:138-141` 是 `MediumTonalButton { Text(...); Icon(ArrowForward) }`，
        // 文案与箭头是两个节点。
        Button() {
          Row() {
            Text(this.nextButtonText()).fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary)
            AppGlyph({ name: 'arrowForward', glyphSize: 18, tint: this.themeColorSurfacePrimary })
              .margin({ left: 8 })
          }.alignItems(VerticalAlign.Center)
        }
        .backgroundColor(this.themeColorAccent).borderRadius(28)
        .padding({ left: 22, right: 18, top: 12, bottom: 12 })
        .onClick(() => this.onIntent(onboardingIntentNext()))
      }.width('100%').padding({ left: 20, right: 20, top: 14, bottom: 18 })
    }.width('100%').height('100%').padding({ top: this.appTopInset }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).justifyContent(FlexAlign.Start)
    // 上游 `OnboardingScreen.kt:74-77 BackHandler { onIntent(Prev) }`：返回键是「上一页」，
    // 第 0 页再返回就退出向导（`PreviousPage` 里发 `Finish`）。
    // ArkUI 的 `onBackPress` 只挂在 `@Entry` 页面上、自定义 struct 收不到返回键
    // （见 `components/ReaderSheetShell.ets:21` 的同一说明），所以这个动作由
    // `pages/Index.ets` 的 `onBackPress` 在 `!onboardingComplete` 分支里转发。
  }
}
