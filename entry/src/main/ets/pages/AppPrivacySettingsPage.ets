import { DURATION_FADE, HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { PlatformNotification } from '../platform/Notification';
import { UiSection } from '../components/settings/UiSection';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiAction } from '../components/settings/UiAction';
import { UiChoice } from '../components/settings/UiChoice';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import {
  PrivateConfigEffect,
  PrivateConfigIntent,
  PrivateConfigUiState,
  emptyPrivateConfigUiState,
  privateConfigBiometricSupported,
  privateConfigIntentDismissPasswordDialog,
  privateConfigIntentRequestBatteryPermission,
  privateConfigIntentRequestNotificationPermission,
  privateConfigIntentSavePassword,
  privateConfigIntentSetBackgroundGraceSeconds,
  privateConfigIntentSetBiometricShortcutEnabled,
  privateConfigIntentSetPrivateEnabled,
  privateConfigIntentSetUnlockScope,
  privateConfigIntentSetVerifyOnAppStart,
  privateConfigIntentSetVerifyOnEnterGroup,
  privateConfigIntentSetVerifyOnOpenBook,
  privateConfigIntentShowPasswordDialog,
  privateConfigIntentStoreBiometricEnvelope
} from '../domain/contract/PrivateConfigContract';
import { PrivateBiometricStatus, PrivateUnlockScope } from '../domain/model/PrivateAccess';
import { PrivateConfigViewModel } from '../viewmodel/PrivateConfigViewModel';
import { LocalPasswordStore } from '../lib/LocalPasswordStore';
import { SealEnvelopeOutcome, sealPasswordEnvelope } from '../help/security/BiometricUnlockLauncher';
import { Strings } from '../lib/Strings';

/** 离开后重新验证五档的秒数，对齐上游 private_background_grace_* 格式串取值。 */
const GRACE_OPTION_SECONDS: number[] = [0, 30, 120, 180, 300];
/** 五档显示文案：立即 / %1$d 秒后 / %1$d 分钟后（上游原文逐字）。 */
const GRACE_OPTION_LABELS: string[] = ['立即', '30 秒后', '2 分钟后', '3 分钟后', '5 分钟后'];
/** 验证频率三档的显示文案（上游 `private_unlock_scope_*` 原文逐字）。 */
const UNLOCK_SCOPE_LABELS: string[] = ['每次验证', '进入应用时验证一次', '离开应用前有效'];
/** 上游 `battery_optimization_dialog_title`。 */
const BATTERY_GUIDE_TITLE: string = '后台保活与省电策略设置指引';
/**
 * 上游 `BatteryOptimizationUtils.getBatteryOptimizationGuideText()` 的华为/荣耀分支原文
 * （`BatteryOptimizationUtils.kt:31-90` 里 `isHuawei() || isHonor()` 那一支，鸿蒙设备只会命中它）。
 */
const BATTERY_GUIDE_TEXT: string =
  '1. 进入【启动管理】，关闭【自动管理】\n2. 手动开启【允许自启动】、【允许关联启动】和【允许后台活动】。';

@Component
export struct AppPrivacySettingsPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @State collapsedHeader: boolean = false;
  /** 容器发布的界面状态；页面不再直读 AppStorage，全部经 Intent 往返。 */
  @State uiState: PrivateConfigUiState = emptyPrivateConfigUiState();
  /**
   * 密码对话框两个输入框的草稿。
   *
   * 上游是 `remember { mutableStateOf("") }`，生命周期跟着对话框走；本地对话框是常驻组合 +
   * `visibility` 控制（关掉那一刻才留得住退场动画），所以草稿要在打开/关闭时手工清空。
   */
  @State currentPasswordDraft: string = '';
  @State passwordDraft: string = '';
  /** 上游 RouteScreen 的 `showBatteryGuideDialog`。 */
  @State batteryGuideVisible: boolean = false;
  private settingsScroller: Scroller = new Scroller();
  private model: PrivateConfigViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: PrivateConfigViewModel = new PrivateConfigViewModel();
    this.model = model;
    model.bindStateSink((state: PrivateConfigUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: PrivateConfigEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: PrivateConfigIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 上游 `PrivateConfigRouteScreen.kt:60-114` 的四支 effect。 */
  private handleEffect(effect: PrivateConfigEffect): void {
    switch (effect.kind) {
      case 'ShowMessage':
        this.onUnavailableAction(effect.message);
        return;
      case 'RequestNotificationPermission':
        this.requestNotification();
        return;
      case 'RequestBatteryPermission':
        // 上游 `showBatteryGuideDialog = true`：先给厂商指引，再让用户自己去系统设置。
        this.batteryGuideVisible = true;
        return;
      case 'RequestBiometricEnvelope':
        this.sealEnvelope();
        return;
      default:
        return;
    }
  }

  /** 请求通知授权：必须由用户点按触发，这里正是 effect 里那次点按的后续。 */
  private async requestNotification(): Promise<void> {
    const message = await PlatformNotification.requestEnableInPage();
    if (message.length > 0) {
      this.onUnavailableAction(message);
    }
  }

  /**
   * 上游 `BiometricEnvelopeWriter.launch(activity, ...)` 的等价物。
   *
   * 本地认证与封装都在 `sealPasswordEnvelope` 里完成（它内部自己起 userAuth 实例），
   * 所以不需要 Activity；成功后才把信封回发给容器落盘，开关等落盘成功才动。
   */
  private async sealEnvelope(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const password: string = await LocalPasswordStore.load(context);
    const outcome: SealEnvelopeOutcome = await sealPasswordEnvelope(password,
      Strings.get('private_biometric_enable_title'), Strings.get('private_biometric_enable_subtitle'));
    if (outcome.kind === 'Sealed') {
      this.dispatch(privateConfigIntentStoreBiometricEnvelope(outcome.envelope.ciphertext,
        outcome.envelope.iv));
      return;
    }
    if (outcome.kind === 'Error') {
      this.onUnavailableAction(outcome.message);
    }
    // Canceled：用户主动取消，不提示也不动开关（上游 `onCancel = {}`）。
  }

  /** 上游 `state.settings.unlockScope` → 三档下拉的显示索引。 */
  private unlockScopeIndex(): number {
    const scope: PrivateUnlockScope = this.uiState.settings.unlockScope;
    if (scope === PrivateUnlockScope.EveryTime) {
      return 0;
    }
    if (scope === PrivateUnlockScope.UntilBackground) {
      return 2;
    }
    return 1;
  }

  /** 下拉给的「下一个索引」→ 领域枚举。 */
  private unlockScopeOf(index: number): PrivateUnlockScope {
    if (index === 0) {
      return PrivateUnlockScope.EveryTime;
    }
    if (index === 2) {
      return PrivateUnlockScope.UntilBackground;
    }
    return PrivateUnlockScope.AppSession;
  }

  /** 把落库的秒数映射成五档中的索引，未命中任何档位时回到「立即」。 */
  private graceIndex(): number {
    const index = GRACE_OPTION_SECONDS.indexOf(this.uiState.settings.backgroundGraceSeconds);
    return index < 0 ? 0 : index;
  }

  /** 上游 `biometricStatusHint(status)` 四档（`:259-264`）。 */
  private biometricStatusHint(): string {
    switch (this.uiState.biometricStatus) {
      case PrivateBiometricStatus.NotEnrolled:
        return Strings.get('private_biometric_not_enrolled');
      case PrivateBiometricStatus.NoHardware:
        return Strings.get('private_biometric_no_hardware');
      case PrivateBiometricStatus.UnsupportedSystem:
        // 上游原文是「生物识别快捷解锁需要 Android 11 及以上。」；鸿蒙基线 26.0.0 不可达这一档
        // （`data/PrivateAccessRepository.ets:446-450` 已注明），文案按平台口径写。
        return '生物识别快捷解锁当前系统版本不支持。';
      default:
        return Strings.get('private_biometric_unavailable');
    }
  }

  /**
   * 上游 `SwitchSettingItem(private_content_biometric, description = ...)` 的说明分支：
   * 没密码 → 先提示去设密码；有能力问题 → 能力原因；否则才是正常说明。
   */
  private biometricDetail(): string {
    if (!this.uiState.hasLocalPassword) {
      return Strings.get('private_content_no_password');
    }
    if (!privateConfigBiometricSupported(this.uiState)) {
      return this.biometricStatusHint();
    }
    return Strings.get('private_content_biometric_summary');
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

  build() {
    Stack() {
      Column() {
      CollapsingSettingsHeader({ title: '隐私设置', collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          // 上游 `SplicedColumnGroup(R.string.private_credential_title)`。
          UiSection({ title: Strings.get('private_credential_title') }) {
            UiSwitch({
              title: Strings.get('private_feature_enabled'),
              detail: Strings.get('private_feature_enabled_summary'),
              value: this.uiState.settings.enabled,
              onChange: (value: boolean) => { this.dispatch(privateConfigIntentSetPrivateEnabled(value)); }
            })
            UiAction({
              title: Strings.get('set_local_password'),
              detail: this.uiState.hasLocalPassword
                ? Strings.get('private_content_summary')
                : Strings.get('private_content_no_password'),
              onSelect: () => {
                this.currentPasswordDraft = '';
                this.passwordDraft = '';
                this.dispatch(privateConfigIntentShowPasswordDialog());
              }
            })
            UiSwitch({
              showDivider: false,
              title: Strings.get('private_content_biometric'),
              detail: this.biometricDetail(),
              value: this.uiState.biometricEnabled,
              // 上游 `enabled = hasLocalPassword && biometricSupported`。
              disabled: !this.uiState.hasLocalPassword || !privateConfigBiometricSupported(this.uiState),
              onChange: (value: boolean) => { this.dispatch(privateConfigIntentSetBiometricShortcutEnabled(value)); }
            })
          }

          // 上游 `SplicedColumnGroup(R.string.private_verify_timing_title)`：
          // 三个开关都带 `enabled = state.hasLocalPassword`——没设密码时验证时机无从谈起。
          UiSection({ title: Strings.get('private_verify_timing_title') }) {
            UiSwitch({
              title: Strings.get('private_verify_on_enter_group'),
              detail: Strings.get('private_verify_on_enter_group_summary'),
              value: this.uiState.settings.verifyOnEnterGroup,
              disabled: !this.uiState.hasLocalPassword,
              onChange: (value: boolean) => { this.dispatch(privateConfigIntentSetVerifyOnEnterGroup(value)); }
            })
            UiSwitch({
              title: Strings.get('private_verify_on_open_book'),
              detail: Strings.get('private_verify_on_open_book_summary'),
              value: this.uiState.settings.verifyOnOpenBook,
              disabled: !this.uiState.hasLocalPassword,
              onChange: (value: boolean) => { this.dispatch(privateConfigIntentSetVerifyOnOpenBook(value)); }
            })
            UiSwitch({
              title: '应用启动时验证',
              detail: Strings.get('private_verify_on_app_start_summary'),
              value: this.uiState.settings.verifyOnAppStart,
              disabled: !this.uiState.hasLocalPassword,
              onChange: (value: boolean) => { this.dispatch(privateConfigIntentSetVerifyOnAppStart(value)); }
            })
            UiChoice({
              title: Strings.get('private_unlock_scope_title'),
              detail: Strings.get('private_unlock_scope_summary'),
              options: UNLOCK_SCOPE_LABELS,
              selectedIndex: this.unlockScopeIndex(),
              onSelect: (index: number) => {
                this.dispatch(privateConfigIntentSetUnlockScope(this.unlockScopeOf(index)));
              }
            })
            // 上游 `if (settings.unlockScope == UntilBackground)` 才出这一行。
            if (this.uiState.settings.unlockScope === PrivateUnlockScope.UntilBackground) {
              UiChoice({
                showDivider: false,
                title: Strings.get('private_background_grace_title'),
                detail: Strings.get('private_background_grace_summary'),
                options: GRACE_OPTION_LABELS,
                selectedIndex: this.graceIndex(),
                onSelect: (index: number) => {
                  const seconds: number | undefined = GRACE_OPTION_SECONDS[index];
                  if (seconds !== undefined) {
                    this.dispatch(privateConfigIntentSetBackgroundGraceSeconds(seconds));
                  }
                }
              })
                .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
            }
          }

          // 上游 `SplicedColumnGroup(R.string.private_permission_title)`：通知权限 / 后台权限 / 匿名统计。
          UiSection({ title: Strings.get('private_permission_title') }) {
            UiAction({
              title: Strings.get('notification_permission'),
              detail: Strings.get('notification_permission_rationale'),
              onSelect: () => { this.dispatch(privateConfigIntentRequestNotificationPermission()); }
            })
            UiAction({
              title: Strings.get('background_permission'),
              // 上游 `isBatteryIgnored ? battery_optimization_status_ignored : ignore_battery_permission_rationale`。
              // 本地 `isBatteryIgnored` 恒 false（鸿蒙无电池优化白名单查询位，证据见容器文件头），
              // 所以恒显示申请理由那一句。
              detail: this.uiState.isBatteryIgnored
                ? Strings.get('battery_optimization_status_ignored')
                : Strings.get('ignore_battery_permission_rationale'),
              onSelect: () => { this.dispatch(privateConfigIntentRequestBatteryPermission()); }
            })
            // 上游 `SwitchSettingItem(firebase_enable_title, firebase_enable_summary)`。
            // Firebase 是 Android 侧崩溃与性能统计服务，鸿蒙平台无对应能力（证据见下条注释）：
            // 控件保留原位置、原文案，点击弹「当前平台无法适配」，不伪造开关态。
            // SDK 检索：`ls $SDK/ets/kits | grep -i 'analytic|statistic|firebase'` 零命中；
            // `ls $SDK/ets/api | grep -i 'analytic|statistic|firebase'` 只命中
            // `@ohos.file.storageStatistics.d.ts` / `@ohos.net.statistics.d.ts` /
            // `@ohos.resourceschedule.usageStatistics.d.ts`（分别是文件、网络、设备使用统计，
            // 都不是崩溃/性能上报）。`@ohos.hiviewdfx.hiAppEvent.d.ts` 是**本机**事件订阅
            // （`:957 addWatcher` / `:1267 addProcessor`），数据留在设备上，不向第三方上报。
            UiSwitch({
              showDivider: false,
              title: Strings.get('firebase_enable_title'),
              detail: Strings.get('firebase_enable_summary'),
              value: this.uiState.firebaseEnable,
              onChange: (_enabled: boolean) => {
                this.onUnavailableAction('「匿名统计」当前平台无法适配：鸿蒙平台无 Firebase 崩溃与性能统计服务');
              }
            })
          }
        }.width('100%').padding({ top: 6 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
      }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // 上游 `PrivateConfigScreen.kt:209-258`：标题随「是否已有密码」变，有密码时多一个旧密码框。
      AppAlertDialog({
        title: this.uiState.hasLocalPassword ? '修改本地密码' : Strings.get('set_local_password'),
        confirmText: '确认',
        dismissText: '取消',
        onConfirm: () => {
          this.dispatch(privateConfigIntentSavePassword(this.passwordDraft.trim(),
            this.currentPasswordDraft.trim()));
        },
        onDismiss: () => { this.dispatch(privateConfigIntentDismissPasswordDialog()); },
        content: () => { this.passwordDialogContent(); }
      })
        .visibility(this.uiState.showPasswordDialog ? Visibility.Visible : Visibility.None)

      // 上游 RouteScreen 的电池指引对话框（`AppAlertDialog(title = battery_optimization_dialog_title, ...)`）。
      AppAlertDialog({
        title: BATTERY_GUIDE_TITLE,
        text: BATTERY_GUIDE_TEXT,
        confirmText: Strings.get('dialog_setting'),
        dismissText: '取消',
        onConfirm: () => {
          this.batteryGuideVisible = false;
          // 鸿蒙没有「跳转到本应用的电池优化设置页」的 action（SDK 无对应声明，
          // 见容器文件头第 1 条），如实告知而不是静默无反应。
          this.onUnavailableAction('跳转系统电池设置尚未接入');
        },
        onDismiss: () => { this.batteryGuideVisible = false; }
      })
        .visibility(this.batteryGuideVisible ? Visibility.Visible : Visibility.None)
    }.width('100%').height('100%')
  }

  /** 上游 `content = { Column(spacedBy 12.dp) { if (hasLocalPassword) AppTextField(旧密码); AppTextField(新密码) } }`。 */
  @Builder
  private passwordDialogContent() {
    Column({ space: 12 }) {
      if (this.uiState.hasLocalPassword) {
        DialogTextInput({
          initialText: this.currentPasswordDraft,
          placeholder: Strings.get('private_current_password_title'),
          maxLines: 1,
          isPassword: true,
          onValueChange: (value: string) => { this.currentPasswordDraft = value; }
        })
      }
      DialogTextInput({
        initialText: this.passwordDraft,
        placeholder: Strings.get('private_unlock_password_title'),
        maxLines: 1,
        isPassword: true,
        onValueChange: (value: string) => { this.passwordDraft = value; }
      })
    }.width('100%')
  }
}
