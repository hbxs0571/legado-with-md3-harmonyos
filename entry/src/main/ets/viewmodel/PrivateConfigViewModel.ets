/**
 * 隐私设置页状态容器。
 *
 * 逐项对齐上游 `ui/config/privateConfig/PrivateConfigViewModel.kt`（192 行）：
 *   - 上游构造注入三个网关（`privateAccessGateway` / `localPasswordGateway` / `otherSettingsGateway`），
 *     本地在 `initialize()` 里从 `appContainer()` 取（与 `ReadConfigViewModel.ets:467` 同一写法，
 *     页面不必把三个网关一路传进来）；
 *   - 上游 `init` 里三路 `collect`（state / settings / otherSettings）把值灌进 UiState，
 *     本地没有 Flow，改为 `initialize()` 时各取一次 + `refresh()` 供宿主回到前台时重取；
 *   - 上游 `viewModelScope.launch { runCatching { ... } }` 是「后台执行 + 吞异常」，
 *     本地用 `enqueue()` 串行链表达：所有读写按调用顺序执行，异常只记日志不外抛；
 *   - 上游 `_effects.tryEmit(...)` 是给宿主的单向通知，本地 `emit()` 一一对应。
 *
 * 与上游的两处平台差异（不是简化）：
 * 1. **`isBatteryIgnored` 恒 false**：鸿蒙没有 Android `isIgnoringBatteryOptimizations` 的等价物。
 *    SDK 全检索 `batteryOptim|isIgnoringBattery` 只命中
 *    `@ohos.resourceschedule.backgroundProcessManager.d.ts:132 setPowerSaveMode` / `:147 isPowerSaveMode`
 *    / `:161 getPowerSaveMode`——三者都要求权限 `ohos.permission.BACKGROUND_MANAGER_POWER_SAVE_MODE`，
 *    语义是「应用自报省电模式」，不是「把应用加入电池优化白名单」。所以这一格如实恒为未开启，
 *    点击由页面按 `docs/CODE-CONVENTIONS.md` 第十节弹「当前平台无法适配」。
 * 2. **`StoreBiometricEnvelope` 的信封由宿主产出**：上游 `BiometricEnvelopeWriter.launch(activity, ...)`
 *    必须在 `BiometricPrompt` 回调里拿 cipher，所以在 RouteScreen。本地认证与封装都在
 *    `help/security/BiometricUnlockLauncher.sealPasswordEnvelope` 里完成，不需要 activity，
 *    由页面在收到 `RequestBiometricEnvelope` 时调用，成功后回发本意图。
 */

import { Context } from '@kit.AbilityKit';
import {
  PrivateConfigEffect,
  PrivateConfigIntent,
  PrivateConfigUiState,
  privateConfigEffectRequestBatteryPermission,
  privateConfigEffectRequestBiometricEnvelope,
  privateConfigEffectRequestNotificationPermission,
  privateConfigEffectShowMessage,
  emptyPrivateConfigUiState
} from '../domain/contract/PrivateConfigContract';
import { PrivateAccessGateway } from '../domain/gateway/PrivateAccessGateway';
import { OtherSettingsGateway } from '../domain/gateway/OtherSettingsGateway';
import { LocalPasswordGateway } from '../domain/gateway/OtherConfigAuxiliaryGateways';
import { PrivateBiometricStatus, PrivateUnlockScope } from '../domain/model/PrivateAccess';
import {
  PrivateAccessSettings,
  defaultPrivateAccessSettings
} from '../domain/model/settings/PrivateAccessSettings';
import { OtherSettings } from '../domain/model/settings/OtherSettings';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `R.string.private_unlock_password_error`（zh-rCN「密码错误」）。 */
const PRIVATE_UNLOCK_PASSWORD_ERROR: string = '密码错误';
/** 上游 `R.string.save_failed`（zh-rCN「保存失败」）。 */
const SAVE_FAILED: string = '保存失败';
/** 上游 `R.string.private_biometric_unavailable`（zh-rCN「生物识别暂时不可用。」）。 */
const PRIVATE_BIOMETRIC_UNAVAILABLE: string = '生物识别暂时不可用。';

/** UiState 的可变实现：`snapshot()` 逐字段重建，ArkTS 不能 spread。 */
export class PrivateConfigUiStateModel implements PrivateConfigUiState {
  hasLocalPassword: boolean = false;
  biometricEnabled: boolean = false;
  biometricStatus: PrivateBiometricStatus = PrivateBiometricStatus.Unavailable;
  settings: PrivateAccessSettings;
  firebaseEnable: boolean = true;
  showPasswordDialog: boolean = false;
  isBatteryIgnored: boolean = false;

  constructor() {
    const empty = emptyPrivateConfigUiState();
    this.settings = empty.settings;
    this.hasLocalPassword = empty.hasLocalPassword;
    this.biometricEnabled = empty.biometricEnabled;
    this.biometricStatus = empty.biometricStatus;
    this.firebaseEnable = empty.firebaseEnable;
    this.showPasswordDialog = empty.showPasswordDialog;
    this.isBatteryIgnored = empty.isBatteryIgnored;
  }

  clone(): PrivateConfigUiStateModel {
    const next = new PrivateConfigUiStateModel();
    next.hasLocalPassword = this.hasLocalPassword;
    next.biometricEnabled = this.biometricEnabled;
    next.biometricStatus = this.biometricStatus;
    next.settings = {
      verifyOnEnterGroup: this.settings.verifyOnEnterGroup,
      verifyOnOpenBook: this.settings.verifyOnOpenBook,
      verifyOnAppStart: this.settings.verifyOnAppStart,
      unlockScope: this.settings.unlockScope,
      enabled: this.settings.enabled,
      backgroundGraceSeconds: this.settings.backgroundGraceSeconds
    };
    next.firebaseEnable = this.firebaseEnable;
    next.showPasswordDialog = this.showPasswordDialog;
    next.isBatteryIgnored = this.isBatteryIgnored;
    return next;
  }
}

export class PrivateConfigViewModel {
  private state: PrivateConfigUiStateModel = new PrivateConfigUiStateModel();
  private stateSink: ((state: PrivateConfigUiState) => void) | undefined = undefined;
  private effectSink: ((effect: PrivateConfigEffect) => void) | undefined = undefined;

  private accessGateway: PrivateAccessGateway | undefined = undefined;
  private localPasswordGateway: LocalPasswordGateway | undefined = undefined;
  private otherSettingsGateway: OtherSettingsGateway | undefined = undefined;

  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: PrivateConfigUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: PrivateConfigEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): PrivateConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 上游 `init { collect(state) + collect(settings) + collect(otherSettings.firebaseEnable) }`
   * 与 RouteScreen 的 `LaunchedEffect(Unit) { RefreshBatteryStatus }`。
   *
   * 幂等：重复调用只重取一次状态，不会重复订阅。
   */
  initialize(context: Context): void {
    this.accessGateway = appContainer().privateAccessGateway;
    this.localPasswordGateway = appContainer().localPasswordGateway;
    this.otherSettingsGateway = appContainer().otherSettingsGateway;
    if (this.initialized) {
      this.enqueue((): Promise<void> => this.reload());
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  /** 宿主在回到前台（上游 `ON_RESUME`）时调用：重取一次状态并刷新电池状态。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: PrivateConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: PrivateConfigIntent): Promise<void> {
    switch (intent.kind) {
      case 'RefreshBatteryStatus':
        this.refreshBatteryStatus();
        return;
      case 'ShowPasswordDialog':
        this.mutate((next: PrivateConfigUiStateModel): void => {
          next.showPasswordDialog = true;
        });
        return;
      case 'DismissPasswordDialog':
        this.mutate((next: PrivateConfigUiStateModel): void => {
          next.showPasswordDialog = false;
        });
        return;
      case 'SavePassword':
        await this.savePassword(intent.textValue, intent.secondText);
        return;
      case 'SetBiometricShortcutEnabled':
        await this.setBiometricShortcutEnabled(intent.boolValue);
        return;
      case 'StoreBiometricEnvelope':
        await this.storeBiometricEnvelope(intent.textValue, intent.secondText);
        return;
      case 'SetPrivateEnabled':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          return {
            verifyOnEnterGroup: value.verifyOnEnterGroup,
            verifyOnOpenBook: value.verifyOnOpenBook,
            verifyOnAppStart: value.verifyOnAppStart,
            unlockScope: value.unlockScope,
            enabled: intent.boolValue,
            backgroundGraceSeconds: value.backgroundGraceSeconds
          };
        });
        return;
      case 'SetVerifyOnEnterGroup':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          return {
            verifyOnEnterGroup: intent.boolValue,
            verifyOnOpenBook: value.verifyOnOpenBook,
            verifyOnAppStart: value.verifyOnAppStart,
            unlockScope: value.unlockScope,
            enabled: value.enabled,
            backgroundGraceSeconds: value.backgroundGraceSeconds
          };
        });
        return;
      case 'SetVerifyOnOpenBook':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          return {
            verifyOnEnterGroup: value.verifyOnEnterGroup,
            verifyOnOpenBook: intent.boolValue,
            verifyOnAppStart: value.verifyOnAppStart,
            unlockScope: value.unlockScope,
            enabled: value.enabled,
            backgroundGraceSeconds: value.backgroundGraceSeconds
          };
        });
        return;
      case 'SetVerifyOnAppStart':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          return {
            verifyOnEnterGroup: value.verifyOnEnterGroup,
            verifyOnOpenBook: value.verifyOnOpenBook,
            verifyOnAppStart: intent.boolValue,
            unlockScope: value.unlockScope,
            enabled: value.enabled,
            backgroundGraceSeconds: value.backgroundGraceSeconds
          };
        });
        return;
      case 'SetUnlockScope':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          const scope: PrivateUnlockScope =
            intent.scope === undefined ? value.unlockScope : intent.scope;
          return {
            verifyOnEnterGroup: value.verifyOnEnterGroup,
            verifyOnOpenBook: value.verifyOnOpenBook,
            verifyOnAppStart: value.verifyOnAppStart,
            unlockScope: scope,
            enabled: value.enabled,
            backgroundGraceSeconds: value.backgroundGraceSeconds
          };
        });
        return;
      case 'SetBackgroundGraceSeconds':
        await this.updateSettings((value: PrivateAccessSettings): PrivateAccessSettings => {
          return {
            verifyOnEnterGroup: value.verifyOnEnterGroup,
            verifyOnOpenBook: value.verifyOnOpenBook,
            verifyOnAppStart: value.verifyOnAppStart,
            unlockScope: value.unlockScope,
            enabled: value.enabled,
            backgroundGraceSeconds: intent.numberValue
          };
        });
        return;
      case 'RequestNotificationPermission':
        this.emit(privateConfigEffectRequestNotificationPermission());
        return;
      case 'RequestBatteryPermission':
        this.emit(privateConfigEffectRequestBatteryPermission());
        return;
      case 'SetFirebaseEnabled':
        await this.updateOtherSettings((value: OtherSettings): OtherSettings => {
          const next: OtherSettings = value;
          next.firebaseEnable = intent.boolValue;
          return next;
        });
        return;
      default:
        return;
    }
  }

  /**
   * 上游 `RefreshBatteryStatus`。
   *
   * 鸿蒙没有「应用是否在电池优化白名单里」的查询位（证据见文件头第 1 条），
   * 这里如实写 false，不伪造 true 让界面显示成「已开启无限制」。
   */
  private refreshBatteryStatus(): void {
    this.mutate((next: PrivateConfigUiStateModel): void => {
      next.isBatteryIgnored = false;
    });
  }

  /**
   * 上游 `savePassword(password, currentPassword)`。
   *
   * 已有密码时先过一次现有凭据：本地密码是私密内容的唯一凭据，不验旧密码就等于
   * 「谁拿到这台手机，谁就能把锁换成自己的」。校验走网关的同一个入口，不另开旁路。
   */
  private async savePassword(password: string, currentPassword: string): Promise<void> {
    const access = this.accessGateway;
    const localPassword = this.localPasswordGateway;
    if (access === undefined || localPassword === undefined) {
      return;
    }
    if (this.state.hasLocalPassword) {
      let verified: boolean = false;
      try {
        verified = await access.verifyPassword(currentPassword);
      } catch (error) {
        verified = false;
      }
      if (!verified) {
        this.emit(privateConfigEffectShowMessage(PRIVATE_UNLOCK_PASSWORD_ERROR));
        return;
      }
    }
    try {
      await localPassword.setPassword(password);
      this.mutate((next: PrivateConfigUiStateModel): void => {
        next.showPasswordDialog = false;
      });
      access.refreshBiometricStatus();
      await this.reload();
    } catch (error) {
      this.emit(privateConfigEffectShowMessage(SAVE_FAILED));
    }
  }

  /**
   * 上游 `setBiometricShortcutEnabled(enabled)`。
   *
   * 生物快捷解锁只是免手输密码的入口，而且开启必须先过一次真实认证：
   * auth-per-use 密钥连加密都要认证，信封只能在认证回调里产出。所以这里只发一个
   * 「去认证」的 Effect，开关等认证结果回来才动，不做「看起来开了」的假开关。
   */
  private async setBiometricShortcutEnabled(enabled: boolean): Promise<void> {
    if (enabled) {
      if (this.state.biometricStatus !== PrivateBiometricStatus.Available) {
        this.emit(privateConfigEffectShowMessage(
          this.biometricUnavailableMessage(this.state.biometricStatus)));
        return;
      }
      this.emit(privateConfigEffectRequestBiometricEnvelope());
      return;
    }
    // 关闭是纯本地操作：清掉信封即可。
    const access = this.accessGateway;
    if (access === undefined) {
      return;
    }
    try {
      await access.disableBiometricShortcut();
      await this.reload();
    } catch (error) {
      this.emit(privateConfigEffectShowMessage(SAVE_FAILED));
    }
  }

  /** 认证产出的信封交给网关落盘；写失败就保持关闭并如实提示。 */
  private async storeBiometricEnvelope(ciphertext: string, iv: string): Promise<void> {
    const access = this.accessGateway;
    if (access === undefined) {
      return;
    }
    let stored: boolean = false;
    try {
      stored = await access.storeBiometricEnvelope(ciphertext, iv);
    } catch (error) {
      stored = false;
    }
    if (stored) {
      access.refreshBiometricStatus();
      await this.reload();
    } else {
      this.emit(privateConfigEffectShowMessage(PRIVATE_BIOMETRIC_UNAVAILABLE));
    }
  }

  private async updateSettings(
    transform: (value: PrivateAccessSettings) => PrivateAccessSettings): Promise<void> {
    const access = this.accessGateway;
    if (access === undefined) {
      return;
    }
    try {
      await access.updateSettings(transform);
      await this.reload();
    } catch (error) {
      this.emit(privateConfigEffectShowMessage(SAVE_FAILED));
    }
  }

  private async updateOtherSettings(
    transform: (value: OtherSettings) => OtherSettings): Promise<void> {
    const other = this.otherSettingsGateway;
    if (other === undefined) {
      return;
    }
    try {
      await other.update(transform);
      await this.reload();
    } catch (error) {
      this.emit(privateConfigEffectShowMessage(SAVE_FAILED));
    }
  }

  /** 上游 `biometricUnavailableMessage(status)` 四档。 */
  private biometricUnavailableMessage(status: PrivateBiometricStatus): string {
    if (status === PrivateBiometricStatus.NotEnrolled) {
      return Strings.get('private_biometric_not_enrolled');
    }
    if (status === PrivateBiometricStatus.NoHardware) {
      return Strings.get('private_biometric_no_hardware');
    }
    if (status === PrivateBiometricStatus.UnsupportedSystem) {
      // 上游原文是「生物识别快捷解锁需要 Android 11 及以上。」，鸿蒙基线 26.0.0 不可达这一档
      // （见 `data/PrivateAccessRepository.ets:446-450` 的说明），文案改成平台口径以防漏改。
      return '生物识别快捷解锁当前系统版本不支持。';
    }
    return PRIVATE_BIOMETRIC_UNAVAILABLE;
  }

  /** 上游三路 `collect` 的等价物：各取一次全量并整体替换 UiState。 */
  private async reload(): Promise<void> {
    const access = this.accessGateway;
    const other = this.otherSettingsGateway;
    if (access === undefined || other === undefined) {
      return;
    }
    let settings: PrivateAccessSettings = defaultPrivateAccessSettings();
    let hasLocalPassword: boolean = false;
    let biometricEnabled: boolean = false;
    let biometricStatus: PrivateBiometricStatus = PrivateBiometricStatus.Unavailable;
    try {
      const accessState = await access.state;
      hasLocalPassword = accessState.hasPassword;
      biometricEnabled = accessState.biometricEnabled;
      biometricStatus = accessState.biometricStatus;
      settings = await access.settings;
    } catch (error) {
      console.error(`[PrivateConfigViewModel] 读取私密状态失败：${
        error instanceof Error ? error.message : error}`);
    }
    let firebaseEnable: boolean = true;
    try {
      const otherSettings = await other.settings;
      firebaseEnable = otherSettings.firebaseEnable ?? true;
    } catch (error) {
      console.error(`[PrivateConfigViewModel] 读取其他设置失败：${
        error instanceof Error ? error.message : error}`);
    }
    this.mutate((next: PrivateConfigUiStateModel): void => {
      next.hasLocalPassword = hasLocalPassword;
      next.biometricEnabled = biometricEnabled;
      next.biometricStatus = biometricStatus;
      next.settings = settings;
      next.firebaseEnable = firebaseEnable;
    });
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[PrivateConfigViewModel] ${error.message}`);
    });
  }

  private snapshot(): PrivateConfigUiStateModel {
    return this.state.clone();
  }

  private mutate(change: (next: PrivateConfigUiStateModel) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    if (this.stateSink !== undefined) {
      this.stateSink(next);
    }
  }

  private emit(effect: PrivateConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
