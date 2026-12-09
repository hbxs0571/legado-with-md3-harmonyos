import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiDropdown } from '../components/settings/UiDropdown';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiAction } from '../components/settings/UiAction';
import { UiInput } from '../components/settings/UiInput';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppGlyph } from '../components/AppGlyph';
import { fileShare, picker } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { EventBus } from '../help/event/EventBusChannel';
import { APP_EXIT_REQUEST } from '../constant/AppLifecycleEvents';
import { DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { APP_LANGUAGE_VALUES, appLanguageLabel } from '../lib/AppLocaleRepository';
import { HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import {
  DirectLinkRuleUi,
  OtherConfigEffect,
  OtherConfigIntent,
  OtherConfigUiState,
  emptyOtherConfigUiState,
  otherConfigIntentAntiAliasChanged,
  otherConfigIntentAutoCheckUpdateOnStartChanged,
  otherConfigIntentAutoClearExpiredChanged,
  otherConfigIntentAutoRefreshChanged,
  otherConfigIntentBlockSourceBrowserChanged,
  otherConfigIntentConfirmClearWebViewData,
  otherConfigIntentConfirmDirectLinkRule,
  otherConfigIntentDefaultBookTreeUriChanged,
  otherConfigIntentDefaultToReadChanged,
  otherConfigIntentDirectCompressChanged,
  otherConfigIntentDirectDownloadUrlRuleChanged,
  otherConfigIntentDirectRuleChanged,
  otherConfigIntentDirectSummaryChanged,
  otherConfigIntentDirectUploadUrlChanged,
  otherConfigIntentDismissDirectTestResult,
  otherConfigIntentDismissOverlay,
  otherConfigIntentIgnoreAudioFocusChanged,
  otherConfigIntentLanguageChanged,
  otherConfigIntentMediaButtonOnExitChanged,
  otherConfigIntentMessageShown,
  otherConfigIntentProcessTextChanged,
  otherConfigIntentReadAloudByMediaButtonChanged,
  otherConfigIntentRecordHeapDumpChanged,
  otherConfigIntentRecordLogChanged,
  otherConfigIntentRefreshBatteryStatus,
  otherConfigIntentReplaceEnableDefaultChanged,
  otherConfigIntentRequestSystemDirectory,
  otherConfigIntentShowAddToShelfAlertChanged,
  otherConfigIntentShowMangaUiChanged,
  otherConfigIntentShowOverlay,
  otherConfigIntentSourceEditMaxLineChanged,
  otherConfigIntentTestDirectLinkRule,
  otherConfigIntentUpdateToVariantChanged,
  otherConfigIntentWebPortChanged,
  otherConfigIntentWebServiceAutoStartChanged,
  otherConfigIntentWebServiceWakeLockChanged,
  otherConfigOverlayBatteryOptimizationGuide,
  otherConfigOverlayClearWebViewConfirmation,
  otherConfigOverlayDirectLinkUpload,
  otherConfigOverlayFilePicker
} from '../domain/contract/OtherConfigContract';
import { OtherConfigViewModel } from '../viewmodel/OtherConfigViewModel';
import { WebService } from '../background/WebService';
import { Strings } from '../lib/Strings';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const OTHER_SETTINGS_MENU_WIDTH: number = 260;

/**
 * 上游 `RESTART_DELAY_MILLIS = 3_000L`（`OtherConfigRouteScreen.kt:132`）：
 * 清完 WebView 数据后先让「清除成功，3秒后自动重启应用」这条提示读完，再退出进程。
 */
const RESTART_DELAY_MILLIS: number = 3000;

/** 上游 `battery_optimization_dialog_title`。 */
const BATTERY_GUIDE_TITLE: string = '后台保活与省电策略设置指引';
/**
 * 上游 `BatteryOptimizationUtils.getBatteryOptimizationGuideText()` 的华为/荣耀分支原文
 * （`BatteryOptimizationUtils.kt:59-61` 里 `isHuawei() || isHonor()` 那一支，鸿蒙设备只会命中它）。
 */
const BATTERY_GUIDE_TEXT: string =
  '华为 / 荣耀 (HarmonyOS / MagicOS) 设备指引：\n1. 进入【启动管理】，关闭【自动管理】\n2. 手动开启【允许自启动】、【允许关联启动】和【允许后台活动】。';

/**
 * 上游 `default_app_variant` / `default_app_variant_value` 四档：界面存 value 串、显示 label
 * （`values/arrays.xml:288-308`，文案取 `values-zh-rCN/strings.xml:1638-1640` 与
 * `values-zh-rCN/arrays.xml:261`）。
 */
const UPDATE_VARIANT_VALUES: string[] = ['official_version', 'beta_release_version', 'all_version', 'beta_releaseA_version'];

/** 更新通道 value → 显示文案（上游 `DropdownListSettingItem(displayEntries, entryValues)` 的映射）。 */
function updateVariantLabel(value: string): string {
  if (value === 'official_version') { return '正式版'; }
  if (value === 'beta_release_version') { return '测试版'; }
  if (value === 'all_version') { return '所有版本'; }
  if (value === 'beta_releaseA_version') { return '共存版'; }
  return value;
}

/**
 * 上游 `SourceEditMaxLineChanged(it.toIntOrNull() ?: 500)`：整串必须是可选符号 + 纯数字，
 * 否则回落 500（`toIntOrNull` 不接受 "12abc" 这种前缀合法串，`parseInt` 会接受，所以先校验形状）。
 * 500 同时是 `InputSettingItem(source_edit_text_max_line, defaultValue = 500.toString())` 的默认值。
 */
function parseSourceEditMaxLine(text: string): number {
  const trimmed: string = text.trim();
  if (!/^[+-]?\d+$/.test(trimmed)) {
    return 500;
  }
  const value = parseInt(trimmed, 10);
  return isNaN(value) ? 500 : value;
}

/**
 * 容器把资源语义键交给页面映射文案（ArkTS 无 Android 资源 id，见 `OtherConfigContract.ets` 头注释）。
 * 键与文案逐字取上游 `values-zh-rCN/strings.xml`。
 */
function messageTextOfResource(key: string): string {
  if (key === 'clear_webview_data_success') { return '清除成功，3秒后自动重启应用'; }
  if (key === 'clear_webview_data_failed') { return '清除 WebView 数据失败'; }
  if (key === 'complete_required_information') { return '请填写完整信息'; }
  return key;
}

@Component
export struct OtherSettingsPage {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  /** 容器发布的界面状态；页面不再直读存储，全部经 Intent 往返。 */
  @State uiState: OtherConfigUiState = emptyOtherConfigUiState();
  @State collapsedHeader: boolean = false;
  /** 直链面板右上「更多菜单」的 popup 开闭（上游 `showMenu`）。 */
  @State directLinkVisible: boolean = false;
  private settingsScroller: Scroller = new Scroller();
  private model: OtherConfigViewModel | undefined = undefined;
  /**
   * 「导入默认规则」的预设列表（上游 `context.selector(state.directRulePresets)`）与「测试结果」框
   * （上游 `DirectLinkUploadBottomSheet.kt:197-214`）都从直链面板内部触发，而面板本身是
   * `bindSheet` 系统半模态浮层——页面内自绘遮罩与常驻 `AppAlertDialog` 都渲染在它下面，
   * 会被压住看不见（实测点「导入默认规则」无任何反应）。所以这两个弹层改用系统对话框承载，
   * 与 `pages/AppBackupSettingsPage.ets:435-464` 同页既挂 `bindSheet` 又开 `openCustomDialog` 的写法一致。
   */
  private presetDialogBuilder: CustomBuilder | undefined = undefined;
  private presetDialogId: number = -1;
  private testResultDialogBuilder: CustomBuilder | undefined = undefined;
  private testResultDialogId: number = -1;
  /** 粘贴授权对话框（鸿蒙读剪贴板必须走 `PasteButton`，见 `pasteDirectLinkRule` 注释）。 */
  private pasteAuthDialogBuilder: CustomBuilder | undefined = undefined;
  private pasteAuthDialogId: number = -1;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: OtherConfigViewModel = new OtherConfigViewModel();
    this.model = model;
    model.bindStateSink((state: OtherConfigUiState): void => {
      this.uiState = state;
      this.syncTestResultDialog();
      this.flushPendingMessages();
    });
    model.bindEffectSink((effect: OtherConfigEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(context);
    // 上游 `OtherConfigRouteScreen.kt` 在 `ON_RESUME` 时发 `RefreshBatteryStatus`。
    // 本地本页是 `Index` 里的子页，每次进入都会重建，`aboutToAppear` 与那次 `ON_RESUME` 同义。
    this.dispatch(otherConfigIntentRefreshBatteryStatus());
  }

  aboutToDisappear(): void {
    this.closePresetDialog();
    this.closeTestResultDialog();
    this.closePasteAuthDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  /**
   * 打开预设选择对话框（上游 `context.selector(state.directRulePresets)`）。
   * 用系统对话框而不是页面内自绘遮罩：直链面板是 `bindSheet` 半模态，页面内节点都在它下面。
   */
  private openPresetDialog(): void {
    if (this.presetDialogId >= 0) {
      return;
    }
    this.presetDialogBuilder = (): void => { this.PresetPickerContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.presetDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.presetDialogId = -1; }
    }).then((id: number) => {
      this.presetDialogId = id;
    }).catch((error: Error) => {
      console.warn('打开预设选择对话框失败:', error);
    });
  }

  /** 关闭预设选择对话框；重复关闭是安全调用。 */
  private closePresetDialog(): void {
    if (this.presetDialogId >= 0) {
      // 同 ProfileSubPages 里其它 closeCustomDialog 调用点：对话框已被系统回收时会抛 100001。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.presetDialogId);
      } catch (error) {
        console.warn('关闭预设选择对话框失败:', error);
      }
      this.presetDialogId = -1;
    }
  }

  /** 打开直链规则测试结果对话框（上游 `DirectLinkUploadBottomSheet.kt:197-214`）。 */
  private openTestResultDialog(): void {
    if (this.testResultDialogId >= 0) {
      return;
    }
    this.testResultDialogBuilder = (): void => { this.TestResultContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.testResultDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.testResultDialogId = -1; }
    }).then((id: number) => {
      this.testResultDialogId = id;
    }).catch((error: Error) => {
      console.warn('打开测试结果对话框失败:', error);
    });
  }

  /** 关闭测试结果对话框；重复关闭是安全调用。 */
  private closeTestResultDialog(): void {
    if (this.testResultDialogId >= 0) {
      // 同 closePresetDialog：对话框已被系统回收时 closeCustomDialog 会抛 100001。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.testResultDialogId);
      } catch (error) {
        console.warn('关闭测试结果对话框失败:', error);
      }
      this.testResultDialogId = -1;
    }
  }

  /**
   * 打开粘贴授权对话框。
   *
   * 鸿蒙读剪贴板需要 `ohos.permission.READ_PASTEBOARD`，该权限在
   * `PermissionDefinitions.json:5577-5579` 里是 `grantMode: user_grant` +
   * `availableLevel: system_basic`，普通应用申请不到；唯一可用通道是 `PasteButton` 的
   * 一次性授权（本仓先例 `pages/ProfileSubPages.ets:3511` 的注释与 `:3163-3164` 的用法）。
   * 上游 `paste_rule` 是普通菜单项，这里只能多一次授权点击：先弹这个只有 PasteButton 的小框。
   */
  private openPasteAuthDialog(): void {
    if (this.pasteAuthDialogId >= 0) {
      return;
    }
    this.pasteAuthDialogBuilder = (): void => { this.PasteAuthContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.pasteAuthDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.pasteAuthDialogId = -1; }
    }).then((id: number) => {
      this.pasteAuthDialogId = id;
    }).catch((error: Error) => {
      console.warn('打开粘贴授权对话框失败:', error);
    });
  }

  /** 关闭粘贴授权对话框；重复关闭是安全调用。 */
  private closePasteAuthDialog(): void {
    if (this.pasteAuthDialogId >= 0) {
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.pasteAuthDialogId);
      } catch (error) {
        console.warn('关闭粘贴授权对话框失败:', error);
      }
      this.pasteAuthDialogId = -1;
    }
  }

  /** `directTestResult` 有值就开结果框、清空就关（上游 `AppAlertDialog(data = state.directTestResult)`）。 */
  private syncTestResultDialog(): void {
    if (this.uiState.directTestResult !== undefined) {
      this.openTestResultDialog();
    } else {
      this.closeTestResultDialog();
    }
  }

  private dispatch(intent: OtherConfigIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 上游 `OtherConfigRouteScreen.kt:73-82` 的 Toast 队列：取 `pendingMessages.firstOrNull()` 显示，
   * 显示完回发 `MessageShown(id)` 把它从队列里摘掉。页面没有 LaunchedEffect，
   * 所以在每次状态回调里顺手清一次队列。
   */
  private flushPendingMessages(): void {
    const messages = this.uiState.pendingMessages;
    if (messages.length === 0) {
      return;
    }
    const message = messages[0];
    const text: string = message.messageResKey.length > 0
      ? messageTextOfResource(message.messageResKey)
      : message.text;
    this.onUnavailableAction(text);
    this.dispatch(otherConfigIntentMessageShown(message.id));
  }

  /** 上游 `OtherConfigRouteScreen.kt:55-71` 的三支 effect。 */
  private handleEffect(effect: OtherConfigEffect): void {
    switch (effect.kind) {
      case 'OpenSystemDirectory':
        this.pickBookFolder();
        return;
      case 'RestartWebService':
        this.restartWebService();
        return;
      case 'RestartApp':
        this.restartApp();
        return;
      default:
        return;
    }
  }

  /**
   * 上游 `OtherConfigEffect.RestartWebService`：端口落盘成功且服务在跑时 stop 再 start，
   * 让监听端口跟着换（`OtherConfigRouteScreen.kt:59-64`）。
   */
  private restartWebService(): void {
    if (!WebService.isRun()) {
      return;
    }
    const port: number = this.uiState.webPort;
    WebService.stop()
      .then((): Promise<boolean> => WebService.start(port))
      .catch((error: Error) => {
        console.error(`[OtherSettingsPage] 重启 Web 服务失败：${error.message}`);
      });
  }

  /**
   * 上游 `OtherConfigEffect.RestartApp`：`delay(RESTART_DELAY_MILLIS)` 后 `context.restart()`。
   *
   * 鸿蒙没有 `AlarmManager + PendingIntent` 式的自杀重启，唯一可用通道是应用自行退出
   * （`UIAbilityContext.terminateSelf()`，用户下次点图标即冷启动）。本仓已有现成通道：
   * 页面发 `APP_EXIT_REQUEST` 事件、`entryability/EntryAbility.ets:163-165` 收事件调
   * `terminateSelf()`，这里复用它而不是自己取 `UIAbilityContext` 强转。
   * 证据与取舍见 `viewmodel/OtherConfigViewModel.ets` 文件头第 2 条。
   */
  private restartApp(): void {
    setTimeout(() => {
      EventBus.post(APP_EXIT_REQUEST, true);
    }, RESTART_DELAY_MILLIS);
  }

  /**
   * 上游 `OtherConfigRouteScreen.kt:46-53` 的 `OpenDocumentTree` + `takePersistablePermissionSafely`：
   * 选目录后先记住授权，再把 URI 交给容器落盘。
   */
  private async pickBookFolder(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.DocumentSelectOptions();
      options.selectMode = picker.DocumentSelectMode.FOLDER;
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) {
        return;
      }
      try {
        await fileShare.persistPermission([{
          uri: uri,
          operationMode: fileShare.OperationMode.READ_MODE | fileShare.OperationMode.WRITE_MODE
        }]);
      } catch (error) {
        // 授权失败仍可本次使用，只是重启后失效；不阻断用户（上游同一个语义）。
        console.error(`[OtherSettingsPage] 记住书籍目录授权失败：${error}`);
      }
      this.dispatch(otherConfigIntentDefaultBookTreeUriChanged(uri));
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? `选择文件夹失败：${error.message}` : '选择文件夹失败');
    }
  }

  /** 当前覆盖层的判别（`activeOverlay` 可空，ArkTS 里先取出再比）。 */
  private activeOverlayKind(): string {
    const overlay = this.uiState.activeOverlay;
    return overlay === undefined ? '' : overlay.kind;
  }

  private directLinkMenuItems(): UiMenuItem[] {
    return [
      { key: 'import_default', title: Strings.get('import_default_rule') },
      { key: 'copy_rule', title: Strings.get('copy_rule') },
      { key: 'paste_rule', title: Strings.get('paste_rule') }
    ];
  }

  /**
   * 上游 `copy_rule`：把四个字段序列化后放剪贴板，成功提示 `copy_complete`「已拷贝」。
   * 测试结果的「拷贝内容」也走这里（上游同一个 `sendToClip`）。
   */
  private copyToClipboard(text: string): void {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.onUnavailableAction(Strings.get('copy_complete'));
    }).catch((error: Error) => {
      this.onUnavailableAction(`复制失败：${error.message}`);
    });
  }

  private copyDirectLinkRule(): void {
    const rule: DirectLinkRuleUi = {
      uploadUrl: this.uiState.directUploadUrl,
      downloadUrlRule: this.uiState.directDownloadUrlRule,
      summary: this.uiState.directSummary,
      compress: this.uiState.directCompress
    };
    this.copyToClipboard(JSON.stringify(rule));
  }

  /**
   * 上游 `paste_rule`：读剪贴板反序列化成四个字段；剪贴板为空时上游 `?.let` 不执行（无动作），
   * 解析失败才提示 `clipboard_empty_or_invalid`「剪贴板为空或格式不正确」。
   *
   * `result` 是 `PasteButton` 的一次性授权结果：鸿蒙的 `ohos.permission.READ_PASTEBOARD` 在
   * `PermissionDefinitions.json:5577-5579` 里是 `user_grant` + `system_basic`，普通应用申请不到，
   * 直接 `getData()` 只会拿到 0 条记录（实测 `recordCount=0`），所以必须先过 `PasteButton`。
   */
  private async pasteDirectLinkRule(result: PasteButtonOnClickResult): Promise<void> {
    this.closePasteAuthDialog();
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onUnavailableAction('未获得读取剪贴板授权');
      return;
    }
    let text: string = '';
    try {
      const data = await pasteboard.getSystemPasteboard().getData();
      // 不能只用 getPrimaryText()：剪贴板里没有 text/plain 记录时它返回 undefined
      // （本页实测 `Cannot read property length of undefined`）。照 ProfileSubPages.ets:2941-2945
      // 先看记录数再取第 0 条的纯文本。
      const count: number = data.getRecordCount();
      if (count === 0) {
        return;
      }
      text = data.getRecord(0).toPlainText();
    } catch (error) {
      this.onUnavailableAction(Strings.get('clipboard_empty_or_invalid'));
      return;
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      return;
    }
    const rule = DirectLinkUploadStore.parse(text);
    if (rule === undefined) {
      this.onUnavailableAction(Strings.get('clipboard_empty_or_invalid'));
      return;
    }
    this.dispatch(otherConfigIntentDirectRuleChanged({
      uploadUrl: rule.uploadUrl,
      downloadUrlRule: rule.downloadUrlRule,
      summary: rule.summary,
      compress: rule.compress
    }));
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        CollapsingSettingsHeader({ title: '高级', collapsed: this.collapsedHeader, onBack: () => this.onBack() })

        Scroll(this.settingsScroller) {
          Column() {
            // 上游 `SplicedColumnGroup {}`（无标题）：语言 / 更新通道 / 启动检测更新 / Web 服务自启。
            UiSection() {
              UiDropdown({
                title: Strings.get('language'), option: this.uiState.language,
                options: APP_LANGUAGE_VALUES,
                labelOf: (value: string) => appLanguageLabel(value),
                onSelect: (value: string) => { this.dispatch(otherConfigIntentLanguageChanged(value)); }
              })
              UiDropdown({
                title: Strings.get('update_to_variant_title'), detail: Strings.get('update_to_variant_summary'),
                option: this.uiState.updateToVariant,
                options: UPDATE_VARIANT_VALUES,
                labelOf: (value: string) => updateVariantLabel(value),
                onSelect: (value: string) => { this.dispatch(otherConfigIntentUpdateToVariantChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('auto_check_update_on_start_title'), detail: Strings.get('auto_check_update_on_start_summary'),
                value: this.uiState.autoCheckUpdateOnStart,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentAutoCheckUpdateOnStartChanged(value)); }
              })
              UiSwitch({
                showDivider: false, title: Strings.get('web_service_auto_start'),
                value: this.uiState.webServiceAutoStart,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentWebServiceAutoStartChanged(value)); }
              })
            }

            // 上游 `SplicedColumnGroup(R.string.main_activity)`。
            UiSection({ title: Strings.get('main_activity') }) {
              UiSwitch({
                title: Strings.get('pt_auto_refresh'), detail: Strings.get('ps_auto_refresh'),
                value: this.uiState.autoRefresh,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentAutoRefreshChanged(value)); }
              })
              UiSwitch({
                showDivider: false, title: Strings.get('pt_default_read'), detail: Strings.get('ps_default_read'),
                value: this.uiState.defaultToRead,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentDefaultToReadChanged(value)); }
              })
            }

            // 上游 `SplicedColumnGroup(R.string.read)`。
            UiSection({ title: '阅读' }) {
              UiAction({
                title: Strings.get('book_tree_uri_t'),
                detail: this.uiState.defaultBookTreeUri ?? '',
                detailMaxLines: 1,
                onSelect: () => { this.dispatch(otherConfigIntentShowOverlay(otherConfigOverlayFilePicker())); }
              })
              UiSwitch({
                title: Strings.get('anti_alias'), detail: Strings.get('pref_anti_alias_summary'),
                value: this.uiState.antiAlias,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentAntiAliasChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('replace_enable_default_t'), detail: Strings.get('replace_enable_default_s'),
                value: this.uiState.replaceEnableDefault,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentReplaceEnableDefaultChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('media_button_on_exit_title'), detail: Strings.get('media_button_on_exit_summary'),
                value: this.uiState.mediaButtonOnExit,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentMediaButtonOnExitChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('read_aloud_by_media_button_title'), detail: Strings.get('read_aloud_by_media_button_summary'),
                value: this.uiState.readAloudByMediaButton,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentReadAloudByMediaButtonChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('ignore_audio_focus_title'), detail: Strings.get('ignore_audio_focus_summary'),
                value: this.uiState.ignoreAudioFocus,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentIgnoreAudioFocusChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('auto_clear_expired'), detail: Strings.get('auto_clear_expired_summary'),
                value: this.uiState.autoClearExpired,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentAutoClearExpiredChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('show_add_to_shelf_alert_title'), detail: Strings.get('show_add_to_shelf_alert_summary'),
                value: this.uiState.showAddToShelfAlert,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentShowAddToShelfAlertChanged(value)); }
              })
              UiSwitch({
                showDivider: false, title: Strings.get('show_manga_ui'),
                value: this.uiState.showMangaUi,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentShowMangaUiChanged(value)); }
              })
            }

            // 上游 `SplicedColumnGroup(R.string.other_setting)`。
            UiSection({ title: '高级' }) {
              UiAction({
                title: Strings.get('background_battery_optimization_title'),
                detail: this.uiState.isBatteryIgnored
                  ? Strings.get('battery_optimization_status_ignored')
                  : Strings.get('battery_optimization_status_not_ignored'),
                onSelect: () => { this.dispatch(otherConfigIntentShowOverlay(otherConfigOverlayBatteryOptimizationGuide())); }
              })
              UiSwitch({
                title: Strings.get('web_service_wake_lock'), detail: Strings.get('web_service_wake_lock_summary'),
                value: this.uiState.webServiceWakeLock,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentWebServiceWakeLockChanged(value)); }
              })
              UiInput({
                title: Strings.get('source_edit_text_max_line'), value: `${this.uiState.sourceEditMaxLine}`, defaultValue: '500',
                onConfirm: (text: string) => { this.dispatch(otherConfigIntentSourceEditMaxLineChanged(parseSourceEditMaxLine(text))); }
              })
              UiAction({
                title: Strings.get('direct_link_upload_rule'), detail: Strings.get('direct_link_upload_rule_summary'),
                onSelect: () => { this.dispatch(otherConfigIntentShowOverlay(otherConfigOverlayDirectLinkUpload())); }
              })
              // 上游 `InputSettingItem(web_port_title, value = state.webPort.toString(), onConfirm = { WebPortChanged(it.toInt()) })`
              // 没有传 defaultValue，「默认」按钮填回空串（与上游 `defaultValue: String? = ""` 一致）。
              UiInput({
                title: Strings.get('web_port_title'), value: `${this.uiState.webPort}`,
                onConfirm: (text: string) => {
                  const port: number = parseInt(text, 10);
                  if (isNaN(port)) {
                    return;
                  }
                  this.dispatch(otherConfigIntentWebPortChanged(port));
                }
              })
              UiAction({
                title: Strings.get('clear_webview_data'), detail: Strings.get('clear_webview_data_summary'),
                onSelect: () => { this.dispatch(otherConfigIntentShowOverlay(otherConfigOverlayClearWebViewConfirmation())); }
              })
              UiSwitch({
                title: Strings.get('block_source_browser'), detail: Strings.get('block_source_browser_summary'),
                value: this.uiState.blockSourceBrowser,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentBlockSourceBrowserChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('add_to_text_context_menu_t'), detail: Strings.get('add_to_text_context_menu_s'),
                value: this.uiState.processText,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentProcessTextChanged(value)); }
              })
              UiSwitch({
                title: Strings.get('record_log'), detail: Strings.get('record_debug_log'),
                value: this.uiState.recordLog,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentRecordLogChanged(value)); }
              })
              UiSwitch({
                showDivider: false, title: Strings.get('record_heap_dump_t'), detail: Strings.get('record_heap_dump_s'),
                value: this.uiState.recordHeapDump,
                onChange: (value: boolean) => { this.dispatch(otherConfigIntentRecordHeapDumpChanged(value)); }
              })
            }
          }.width('100%').padding({ top: 4, bottom: 120 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
      }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // 上游 `OtherConfigRouteScreen.kt:106-113`：清 WebView 数据的确认框。
      AppAlertDialog({
        title: Strings.get('clear_webview_data'),
        text: Strings.get('sure_del'),
        onConfirm: () => { this.dispatch(otherConfigIntentConfirmClearWebViewData()); },
        onDismiss: () => { this.dispatch(otherConfigIntentDismissOverlay()); }
      })
        .visibility(this.activeOverlayKind() === 'ClearWebViewConfirmation' ? Visibility.Visible : Visibility.None)

      // 上游 `OtherConfigRouteScreen.kt:115-128`：厂商后台保活指引。确认键上游跳系统电池设置，
      // 鸿蒙没有该 action（SDK 无对应声明，见容器文件头第 1 条），按 `docs/CODE-CONVENTIONS.md`
      // 第十节弹「当前平台无法适配」，控件保留原位。
      AppAlertDialog({
        title: BATTERY_GUIDE_TITLE,
        text: BATTERY_GUIDE_TEXT,
        confirmText: Strings.get('dialog_setting'),
        onConfirm: () => {
          this.dispatch(otherConfigIntentDismissOverlay());
          this.onUnavailableAction('跳转系统电池设置当前平台无法适配：鸿蒙未提供跳转电池优化设置的 action');
        },
        onDismiss: () => { this.dispatch(otherConfigIntentDismissOverlay()); }
      })
        .visibility(this.activeOverlayKind() === 'BatteryOptimizationGuide' ? Visibility.Visible : Visibility.None)

    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .bindSheet(this.activeOverlayKind() === 'FilePicker' || this.activeOverlayKind() === 'DirectLinkUpload', this.SettingsSheetContent(), {
        height: this.activeOverlayKind() === 'DirectLinkUpload' ? 620 : 300,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.dispatch(otherConfigIntentDismissOverlay()); }
      })
  }

  @Builder
  private DirectLinkMenu() {
    UiMenuPanel({
      items: this.directLinkMenuItems(),
      panelWidth: OTHER_SETTINGS_MENU_WIDTH,
      onSelect: (key: string) => {
        this.directLinkVisible = false;
        if (key === 'import_default') {
          this.openPresetDialog();
        } else if (key === 'copy_rule') {
          this.copyDirectLinkRule();
        } else if (key === 'paste_rule') {
          this.openPasteAuthDialog();
        }
      }
    })
  }

  /**
   * 粘贴授权框：只放一个 `PasteButton`（鸿蒙读剪贴板的唯一授权入口）。
   * 点「取消」关框，点 PasteButton 触发 `pasteDirectLinkRule`。
   */
  @Builder
  private PasteAuthContent() {
    Column({ space: 16 }) {
      Text('读取剪贴板需要一次授权')
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
      Row({ space: 12 }) {
        Button('取消')
          .type(ButtonType.Normal).width(120).height(40).borderRadius(20)
          .backgroundColor(Color.Transparent)
          .border({ width: 1.5, color: this.themeColorAccent })
          .fontColor(this.themeColorAccent).fontSize(LABEL_LARGE)
          .onClick(() => { this.closePasteAuthDialog(); })
        PasteButton({ text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
          .width(120).height(40)
          .onClick(async (_event: ClickEvent, result: PasteButtonOnClickResult) => {
            await this.pasteDirectLinkRule(result);
          })
      }
      .width('100%')
    }
    .width(312).padding(24)
    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(28)
  }

  /**
   * 上游 `import_default_rule` → `context.selector(state.directRulePresets)` 的条目列表。
   * 条目文本取 `DirectLinkRuleUi.toString()`（上游 `help/DirectLinkUpload.kt:110-111` 返回 summary）。
   * 两条预设 summary 可能相同，所以 ForEach 键带下标，避免重复键丢条目。
   */
  @Builder
  private PresetPickerContent() {
    Column() {
      ForEach(this.uiState.directRulePresets, (rule: DirectLinkRuleUi) => {
        Text(rule.summary)
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
          .width('100%').textAlign(TextAlign.Start)
          .padding({ left: 12, right: 12, top: 14, bottom: 14 })
          .onClick(() => {
            this.closePresetDialog();
            this.dispatch(otherConfigIntentDirectRuleChanged({
              uploadUrl: rule.uploadUrl,
              downloadUrlRule: rule.downloadUrlRule,
              summary: rule.summary,
              compress: rule.compress
            }));
          })
      }, (rule: DirectLinkRuleUi, index: number) => `${index}_${rule.summary}`)
    }
    .width(312).padding({ top: 8, bottom: 8 })
    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(24)
  }

  /**
   * 上游 `DirectLinkUploadBottomSheet.kt:197-214` 的测试结果框：标题固定 "Result"，
   * 确认键 `ok`「确认」关掉，「拷贝内容」把结果放进剪贴板（上游点完不关框）。
   */
  @Builder
  private TestResultContent() {
    AppAlertDialog({
      title: 'Result',
      text: this.uiState.directTestResult ?? '',
      confirmText: '确认',
      dismissText: Strings.get('copy_text'),
      onConfirm: () => { this.dispatch(otherConfigIntentDismissDirectTestResult()); },
      onDismiss: () => {
        const result = this.uiState.directTestResult;
        if (result !== undefined) {
          this.copyToClipboard(result);
        }
      }
    })
  }

  /**
   * 两个覆盖层共用一个 sheet：`FilePicker`（上游 `FilePickerSheet`，只有一个「系统文件夹选择器」项）
   * 与 `DirectLinkUpload`（上游 `DirectLinkUploadBottomSheet`）。
   */
  @Builder
  private SettingsSheetContent() {
    Column() {
      if (this.activeOverlayKind() === 'FilePicker') {
        // 上游 `OptionSheet`（`OptionSheet.kt:34-60`）：标题 `select_operation`「选择操作」居中，
        // 正文是 FlowRow（每行最多 2 个、间距 12dp）里的 `OptionCard`——100dp 高、圆角 12dp、
        // 图标 32dp + 8dp 间隔 + labelMedium 单行文字，竖排居中；底部再留 24dp。
        Text('选择操作').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .width('100%').textAlign(TextAlign.Center).padding({ top: 4, bottom: 16 })
        Column() {
          AppGlyph({ name: 'profileFolder', glyphSize: 32, tint: this.themeColorAccent })
          Text(Strings.get('sys_folder_picker')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
            .maxLines(1).margin({ top: 8 })
        }.width('100%').height(100).justifyContent(FlexAlign.Center)
          .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
          .onClick(() => {
            // 上游 `onSelectSysDir = { DismissOverlay; RequestSystemDirectory }`。
            this.dispatch(otherConfigIntentDismissOverlay());
            this.dispatch(otherConfigIntentRequestSystemDirectory());
          })
        // 上游 `OptionSheet.kt:52` 的 `Spacer(24.dp)`。
        Row().width('100%').height(24)
      } else {
        Row() {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.themeColorAccent })
          }.width(40).height(40).backgroundColor(this.themeColorSurfaceElevated).borderRadius(20)
            .onClick(() => { this.dispatch(otherConfigIntentTestDirectLinkRule()); })
            // 上游取 DirectLinkUploadBottomSheet.kt:67 test
            .accessibilityText(Strings.get('test'))
          Text(Strings.get('direct_link_upload_config')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
            .layoutWeight(1).textAlign(TextAlign.Center)
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextSecondary })
          }.width(40).height(40).backgroundColor(this.themeColorSurfaceElevated).borderRadius(20)
            .onClick(() => { this.directLinkVisible = !this.directLinkVisible; })
            // 上游取 DirectLinkUploadBottomSheet.kt:75 more_menu
            .accessibilityText(Strings.get('more_menu'))
            .bindPopup(this.directLinkVisible, {
              builder: this.DirectLinkMenu,
              placement: Placement.Bottom,
              popupColor: '#00000000',
              enableArrow: false,
              autoCancel: true,
              width: OTHER_SETTINGS_MENU_WIDTH,
              onStateChange: (event: PopupStateChangeParam) => { this.directLinkVisible = event.isVisible; }
            })
        }.width('100%').padding({ left: 18, right: 14, top: 8, bottom: 14 })
        Scroll() {
          Column() {
            OtherSettingsSheetField({
              title: Strings.get('upload_url'), value: this.uiState.directUploadUrl,
              onChange: (value: string) => { this.dispatch(otherConfigIntentDirectUploadUrlChanged(value)); }
            })
            OtherSettingsSheetField({
              title: Strings.get('download_url_rule'), value: this.uiState.directDownloadUrlRule,
              onChange: (value: string) => { this.dispatch(otherConfigIntentDirectDownloadUrlRuleChanged(value)); }
            })
            OtherSettingsSheetField({
              title: Strings.get('summary'), value: this.uiState.directSummary,
              onChange: (value: string) => { this.dispatch(otherConfigIntentDirectSummaryChanged(value)); }
            })
            Row() {
              Text(Strings.get('is_compress')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
              Checkbox({ name: 'direct_link_compress' }).shape(CheckBoxShape.ROUNDED_SQUARE)
                .select(this.uiState.directCompress)
                .onChange((value: boolean) => { this.dispatch(otherConfigIntentDirectCompressChanged(value)); })
            }.width('100%').padding({ left: 12, right: 12, top: 12, bottom: 12 })
          }.width('100%').padding({ left: 16, right: 16, top: 4 }).constraintSize({ minHeight: '100%' })
        }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 }).backgroundColor(this.themeColorSurfaceElevated).borderRadius(20)
            .onClick(() => { this.dispatch(otherConfigIntentDismissOverlay()); })
          Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary).layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 }).backgroundColor(this.themeColorAccent).borderRadius(20).margin({ left: 10 })
            .onClick(() => { this.dispatch(otherConfigIntentConfirmDirectLinkRule()); })
        }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 22 })
      }
    }.width('100%').height('100%').padding({ top: 8 })
  }
}

@Component
struct OtherSettingsSheetField {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop title: string = '';
  @Prop value: string = '';
  onChange: (value: string) => void = (_value: string) => {};

  build() {
    Column() {
      Text(this.title).fontSize(LABEL_MEDIUM).fontColor('#B6B8C2').alignSelf(ItemAlign.Start).margin({ bottom: 6 })
      TextInput({ text: this.value, placeholder: this.title })
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor('#858792')
        .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(8)
        .onChange((value: string) => this.onChange(value))
    }.width('100%').margin({ bottom: 14 })
  }
}
