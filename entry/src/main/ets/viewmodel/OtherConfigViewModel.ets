/**
 * 其他设置页状态容器。
 *
 * 逐项对齐上游 `ui/config/otherConfig/OtherConfigViewModel.kt`（366 行）：
 *   - 上游构造注入六个网关（`appLocaleGateway` / `readAloudSettingsGateway` /
 *     `otherSettingsGateway` / `downloadCacheSettingsGateway` / `directLinkSettingsGateway` /
 *     `systemGateway`），本地在 `initialize()` 里从 `appContainer()` 取（与
 *     `PrivateConfigViewModel.ets:135` 同一写法，页面不必把网关一路传进来）；
 *   - 上游 `init` 里五步（collect language / 用系统开关回填 processText / collect otherSettings /
 *     collect readAloud / loadDirectLinkConfiguration），本地没有 Flow，改为 `initialize()` 时
 *     各取一次 + `refresh()` 供宿主回到前台时重取（对应 RouteScreen 的 `ON_RESUME`）；
 *   - 上游 `viewModelScope.launch { runCatching { ... } }` 是「后台执行 + 吞异常」，
 *     本地用 `enqueue()` 串行链表达：所有读写按调用顺序执行，异常只记日志不外抛；
 *   - 上游 `_effects.tryEmit(...)` 是给宿主的单向通知，本地 `emit()` 一一对应；
 *   - 上游 `pendingMessages` 是 Toast 队列（RouteScreen 取 firstOrNull 弹出后回发 `MessageShown`），
 *     本地原样保留这套队列，由页面按 `messageResKey` 映射文案后调 `onUnavailableAction` 显示。
 *
 * 与上游的三处平台差异（不是简化）：
 * 1. **`isBatteryIgnored` 恒 false**：鸿蒙没有 Android `isIgnoringBatteryOptimizations` 的等价物。
 *    SDK 全检索 `batteryOptim|isIgnoringBattery` 只命中
 *    `@ohos.resourceschedule.backgroundProcessManager.d.ts:132 setPowerSaveMode` / `:147 isPowerSaveMode`
 *    / `:161 getPowerSaveMode`——三者都要求权限 `ohos.permission.BACKGROUND_MANAGER_POWER_SAVE_MODE`，
 *    语义是「应用自报省电模式」，不是「把应用加入电池优化白名单」。所以这一格如实恒为未开启，
 *    点击由页面按 `docs/CODE-CONVENTIONS.md` 第十节弹「当前平台无法适配」。
 * 2. **`RestartApp` 的进程重启由页面执行**：上游 `context.restart()` 是 Android 的
 *    `AlarmManager + PendingIntent` 重启；本地没有等价物，唯一可用通道是应用自行退出
 *    （用户下次点图标即重新冷启动）。容器只发 effect，执行留给页面——页面用本仓现成的退出通道
 *    `EventBus.post(APP_EXIT_REQUEST, true)`，由 `entryability/EntryAbility.ets:163-164` 收事件调
 *    `this.context.terminateSelf()`，不必自己强转 UIAbilityContext。
 * 3. **`replaceEnableDefault` 写两份存储**：上游只有 `OtherSettings.replaceEnableDefault` 一份
 *    （`FeatureSettingsRepositories.kt:525`），本地拆成 `data/OtherSettingsRepository.ets` 的
 *    `replaceEnableDefault` 与 `data/ReplaceRuleRepository.ets` 的 `default_enabled_v1` 两份，
 *    运行时真正生效的是后者（`ReplaceRuleRepository.isBookEnabled` 读它）。为了让「设置页开关」
 *    与「实际生效」不分叉，这里两份一起写；读的时候以 `replaceRule.getDefaultEnabled()` 为准
 *    （那是运行时真相，等价于上游唯一那份存储）。
 */

import { Context } from '@kit.AbilityKit';
import {
  DirectLinkRuleUi,
  OtherConfigEffect,
  OtherConfigIntent,
  OtherConfigMessage,
  OtherConfigOverlay,
  OtherConfigUiState,
  emptyOtherConfigUiState,
  otherConfigEffectOpenSystemDirectory,
  otherConfigEffectRestartApp,
  otherConfigEffectRestartWebService,
  otherConfigMessageResource,
  otherConfigMessageText
} from '../domain/contract/OtherConfigContract';
import { AppLocaleGateway } from '../domain/gateway/AppLocaleGateway';
import {
  DirectLinkRule,
  DirectLinkSettingsGateway,
  OtherConfigSystemGateway
} from '../domain/gateway/OtherConfigAuxiliaryGateways';
import { OtherSettingsGateway } from '../domain/gateway/OtherSettingsGateway';
import { ReadAloudSettingsGateway } from '../domain/gateway/ReadAloudSettingsGateway';
import { OtherSettings } from '../domain/model/settings/OtherSettings';
import { ReadAloudSettings } from '../domain/model/settings/ReadAloudSettings';
import { AppLog } from '../lib/AppLog';
import { AppFreezeMonitor } from '../lib/AppFreezeMonitor';
import { appContainer } from '../di/AppContainer';

/** 上游 `R.string.clear_webview_data_success` 的资源语义键（文案在页面侧映射）。 */
const RES_CLEAR_WEBVIEW_SUCCESS: string = 'clear_webview_data_success';
/** 上游 `R.string.clear_webview_data_failed`。 */
const RES_CLEAR_WEBVIEW_FAILED: string = 'clear_webview_data_failed';
/** 上游 `R.string.complete_required_information`。 */
const RES_COMPLETE_REQUIRED_INFORMATION: string = 'complete_required_information';
/** 上游 `updateReadAloudSetting` 失败时的兜底文案（`"设置失败"`）。 */
const READ_ALOUD_SAVE_FAILED: string = '设置失败';
/** 其余写操作失败时的通用兜底（上游是 `error.javaClass.simpleName`，本地无类名）。 */
const SETTINGS_FAILED: string = '设置失败';
/** 上游 `testRule()` 失败且无 message 时的兜底（`"ERROR"`）。 */
const DIRECT_TEST_ERROR: string = 'ERROR';

/** UiState 的可变实现：`snapshot()` 逐字段重建，ArkTS 不能 spread。 */
export class OtherConfigUiStateModel implements OtherConfigUiState {
  language: string = 'auto';
  updateToVariant: string = 'official_version';
  autoCheckUpdateOnStart: boolean = false;
  webServiceAutoStart: boolean = false;
  autoRefresh: boolean = false;
  defaultToRead: boolean = false;
  defaultBookTreeUri: string | undefined = undefined;
  antiAlias: boolean = false;
  replaceEnableDefault: boolean = true;
  mediaButtonOnExit: boolean = true;
  readAloudByMediaButton: boolean = false;
  ignoreAudioFocus: boolean = false;
  autoClearExpired: boolean = true;
  showAddToShelfAlert: boolean = true;
  showMangaUi: boolean = true;
  webServiceWakeLock: boolean = false;
  blockSourceBrowser: boolean = false;
  sourceEditMaxLine: number = 2147483647;
  webPort: number = 1122;
  processText: boolean = true;
  recordLog: boolean = false;
  recordHeapDump: boolean = false;
  directUploadUrl: string = '';
  directDownloadUrlRule: string = '';
  directSummary: string = '';
  directCompress: boolean = false;
  directRulePresets: DirectLinkRuleUi[] = [];
  directTestResult: string | undefined = undefined;
  isBatteryIgnored: boolean = false;
  activeOverlay: OtherConfigOverlay | undefined = undefined;
  pendingMessages: OtherConfigMessage[] = [];

  constructor() {
    const empty = emptyOtherConfigUiState();
    this.language = empty.language;
    this.updateToVariant = empty.updateToVariant;
    this.autoCheckUpdateOnStart = empty.autoCheckUpdateOnStart;
    this.webServiceAutoStart = empty.webServiceAutoStart;
    this.autoRefresh = empty.autoRefresh;
    this.defaultToRead = empty.defaultToRead;
    this.defaultBookTreeUri = empty.defaultBookTreeUri;
    this.antiAlias = empty.antiAlias;
    this.replaceEnableDefault = empty.replaceEnableDefault;
    this.mediaButtonOnExit = empty.mediaButtonOnExit;
    this.readAloudByMediaButton = empty.readAloudByMediaButton;
    this.ignoreAudioFocus = empty.ignoreAudioFocus;
    this.autoClearExpired = empty.autoClearExpired;
    this.showAddToShelfAlert = empty.showAddToShelfAlert;
    this.showMangaUi = empty.showMangaUi;
    this.webServiceWakeLock = empty.webServiceWakeLock;
    this.blockSourceBrowser = empty.blockSourceBrowser;
    this.sourceEditMaxLine = empty.sourceEditMaxLine;
    this.webPort = empty.webPort;
    this.processText = empty.processText;
    this.recordLog = empty.recordLog;
    this.recordHeapDump = empty.recordHeapDump;
    this.directUploadUrl = empty.directUploadUrl;
    this.directDownloadUrlRule = empty.directDownloadUrlRule;
    this.directSummary = empty.directSummary;
    this.directCompress = empty.directCompress;
    this.directRulePresets = [];
    this.directTestResult = empty.directTestResult;
    this.isBatteryIgnored = empty.isBatteryIgnored;
    this.activeOverlay = empty.activeOverlay;
    this.pendingMessages = [];
  }

  clone(): OtherConfigUiStateModel {
    const next = new OtherConfigUiStateModel();
    next.language = this.language;
    next.updateToVariant = this.updateToVariant;
    next.autoCheckUpdateOnStart = this.autoCheckUpdateOnStart;
    next.webServiceAutoStart = this.webServiceAutoStart;
    next.autoRefresh = this.autoRefresh;
    next.defaultToRead = this.defaultToRead;
    next.defaultBookTreeUri = this.defaultBookTreeUri;
    next.antiAlias = this.antiAlias;
    next.replaceEnableDefault = this.replaceEnableDefault;
    next.mediaButtonOnExit = this.mediaButtonOnExit;
    next.readAloudByMediaButton = this.readAloudByMediaButton;
    next.ignoreAudioFocus = this.ignoreAudioFocus;
    next.autoClearExpired = this.autoClearExpired;
    next.showAddToShelfAlert = this.showAddToShelfAlert;
    next.showMangaUi = this.showMangaUi;
    next.webServiceWakeLock = this.webServiceWakeLock;
    next.blockSourceBrowser = this.blockSourceBrowser;
    next.sourceEditMaxLine = this.sourceEditMaxLine;
    next.webPort = this.webPort;
    next.processText = this.processText;
    next.recordLog = this.recordLog;
    next.recordHeapDump = this.recordHeapDump;
    next.directUploadUrl = this.directUploadUrl;
    next.directDownloadUrlRule = this.directDownloadUrlRule;
    next.directSummary = this.directSummary;
    next.directCompress = this.directCompress;
    next.directRulePresets = this.directRulePresets.map((rule: DirectLinkRuleUi): DirectLinkRuleUi => {
      return {
        uploadUrl: rule.uploadUrl,
        downloadUrlRule: rule.downloadUrlRule,
        summary: rule.summary,
        compress: rule.compress
      };
    });
    next.directTestResult = this.directTestResult;
    next.isBatteryIgnored = this.isBatteryIgnored;
    next.activeOverlay = this.activeOverlay === undefined
      ? undefined
      : { kind: this.activeOverlay.kind };
    next.pendingMessages = this.pendingMessages.map((message: OtherConfigMessage): OtherConfigMessage => {
      return { id: message.id, messageResKey: message.messageResKey, text: message.text };
    });
    return next;
  }
}

export class OtherConfigViewModel {
  private state: OtherConfigUiStateModel = new OtherConfigUiStateModel();
  private stateSink: ((state: OtherConfigUiState) => void) | undefined = undefined;
  private effectSink: ((effect: OtherConfigEffect) => void) | undefined = undefined;

  private appLocaleGateway: AppLocaleGateway | undefined = undefined;
  private readAloudSettingsGateway: ReadAloudSettingsGateway | undefined = undefined;
  private otherSettingsGateway: OtherSettingsGateway | undefined = undefined;
  private directLinkSettingsGateway: DirectLinkSettingsGateway | undefined = undefined;
  private systemGateway: OtherConfigSystemGateway | undefined = undefined;

  /** 写 `ReplaceRuleRepository`（本地运行时真相那份存储）要用到 Context。 */
  private context: Context | undefined = undefined;

  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();
  /** 上游 `nextMessageId = 0L`：Toast 队列自增 id。 */
  private nextMessageId: number = 0;
  /** 上游 `restartRequested = false`：已请求重启后不再重复清 WebView。 */
  private restartRequested: boolean = false;
  /** 上游 `clearWebViewDataJob?.isActive == true` 的重入保护等价物。 */
  private clearWebViewRunning: boolean = false;

  bindStateSink(sink: (state: OtherConfigUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: OtherConfigEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): OtherConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 上游 `init { ... }` 五步 + RouteScreen 的 `ON_RESUME → RefreshBatteryStatus`。
   *
   * 幂等：重复调用只重取一次状态，不会重复订阅。
   */
  initialize(context: Context): void {
    this.context = context;
    this.appLocaleGateway = appContainer().appLocaleGateway;
    this.readAloudSettingsGateway = appContainer().readAloudSettingsGateway;
    this.otherSettingsGateway = appContainer().otherSettingsGateway;
    this.directLinkSettingsGateway = appContainer().directLinkSettingsGateway;
    this.systemGateway = appContainer().otherConfigSystemGateway;
    if (this.initialized) {
      this.enqueue((): Promise<void> => this.reload());
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.bootstrap());
  }

  /** 宿主在回到前台（上游 `ON_RESUME`）时调用：重取一次状态并刷新电池状态。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: OtherConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  /**
   * 上游 `init` 的完整顺序：先按 `systemGateway.isProcessTextEnabled()` 回填一次 `processText`，
   * 再整体重取，最后载入直链规则配置。
   */
  private async bootstrap(): Promise<void> {
    const system = this.systemGateway;
    if (system !== undefined) {
      // 上游 `init` 第二行：无条件用系统开关的值覆盖偏好里的 processText。
      // 本地 `OtherConfigSystemGatewayImpl.isProcessTextEnabled` 读的就是同一份偏好，
      // 这一写是幂等的，保留是为了与上游的执行顺序一致（系统能力是真相，偏好是投影）。
      await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
        value.processText = system.isProcessTextEnabled();
        return value;
      }, false);
    }
    await this.reload();
    await this.loadDirectLinkConfiguration();
  }

  private async applyIntent(intent: OtherConfigIntent): Promise<void> {
    switch (intent.kind) {
      case 'RefreshBatteryStatus':
        this.refreshBatteryStatus();
        return;
      case 'LanguageChanged':
        await this.changeLanguage(intent.textValue);
        return;
      case 'UpdateToVariantChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.updateToVariant = intent.textValue;
          return value;
        });
        return;
      case 'AutoCheckUpdateOnStartChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.autoCheckUpdateOnStart = intent.boolValue;
          return value;
        });
        return;
      case 'WebServiceAutoStartChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.webServiceAutoStart = intent.boolValue;
          return value;
        });
        return;
      case 'AutoRefreshChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.autoRefresh = intent.boolValue;
          return value;
        });
        return;
      case 'DefaultToReadChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.defaultToRead = intent.boolValue;
          return value;
        });
        return;
      case 'DefaultBookTreeUriChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.defaultBookTreeUri = intent.pathValue;
          return value;
        });
        return;
      case 'AntiAliasChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.antiAlias = intent.boolValue;
          return value;
        });
        return;
      case 'ReplaceEnableDefaultChanged':
        await this.replaceEnableDefault(intent.boolValue);
        return;
      case 'MediaButtonOnExitChanged':
        await this.updateReadAloudSetting((value: ReadAloudSettings): ReadAloudSettings => {
          value.mediaButtonOnExit = intent.boolValue;
          return value;
        });
        return;
      case 'ReadAloudByMediaButtonChanged':
        await this.updateReadAloudSetting((value: ReadAloudSettings): ReadAloudSettings => {
          value.readAloudByMediaButton = intent.boolValue;
          return value;
        });
        return;
      case 'IgnoreAudioFocusChanged':
        await this.updateReadAloudSetting((value: ReadAloudSettings): ReadAloudSettings => {
          value.ignoreAudioFocus = intent.boolValue;
          return value;
        });
        return;
      case 'AutoClearExpiredChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.autoClearExpired = intent.boolValue;
          return value;
        });
        return;
      case 'ShowAddToShelfAlertChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.showAddToShelfAlert = intent.boolValue;
          return value;
        });
        return;
      case 'ShowMangaUiChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.showMangaUi = intent.boolValue;
          return value;
        });
        return;
      case 'WebServiceWakeLockChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.webServiceWakeLock = intent.boolValue;
          return value;
        });
        return;
      case 'BlockSourceBrowserChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.blockSourceBrowser = intent.boolValue;
          return value;
        });
        return;
      case 'SourceEditMaxLineChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.sourceEditMaxLine = intent.numberValue;
          return value;
        });
        return;
      case 'WebPortChanged':
        // 上游 `WebPortChanged`：落盘成功后再发 `RestartWebService`（失败不重启）。
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.webPort = intent.numberValue;
          return value;
        }, true);
        return;
      case 'ProcessTextChanged':
        await this.setProcessTextEnable(intent.boolValue);
        return;
      case 'RecordLogChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.recordLog = intent.boolValue;
          return value;
        });
        // 上游靠 `recordLog` 的 Flow 订阅自动启停监控（`AppFreezeMonitor.kt:37-47`），
        // 本地没有 Flow，写入后显式通知一次，免得用户要重启应用才生效。
        AppFreezeMonitor.applySwitch(intent.boolValue);
        return;
      case 'RecordHeapDumpChanged':
        await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
          value.recordHeapDump = intent.boolValue;
          return value;
        });
        return;
      case 'DirectUploadUrlChanged':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.directUploadUrl = intent.textValue;
        });
        return;
      case 'DirectDownloadUrlRuleChanged':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.directDownloadUrlRule = intent.textValue;
        });
        return;
      case 'DirectSummaryChanged':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.directSummary = intent.textValue;
        });
        return;
      case 'DirectCompressChanged':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.directCompress = intent.boolValue;
        });
        return;
      case 'DirectRuleChanged':
        this.applyDirectRule(intent.directRule);
        return;
      case 'ConfirmDirectLinkRule':
        await this.saveDirectLinkRule();
        return;
      case 'TestDirectLinkRule':
        await this.testRule();
        return;
      case 'DismissDirectTestResult':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.directTestResult = undefined;
        });
        return;
      case 'ShowOverlay':
        this.showOverlay(intent.overlay);
        return;
      case 'DismissOverlay':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.activeOverlay = undefined;
        });
        return;
      case 'RequestSystemDirectory':
        this.emit(otherConfigEffectOpenSystemDirectory());
        return;
      case 'ConfirmClearWebViewData':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.activeOverlay = undefined;
        });
        await this.clearWebViewData();
        return;
      case 'MessageShown':
        this.mutate((next: OtherConfigUiStateModel): void => {
          next.pendingMessages = next.pendingMessages.filter(
            (message: OtherConfigMessage): boolean => message.id !== intent.numberValue);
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
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.isBatteryIgnored = false;
    });
  }

  /** 上游 `LanguageChanged` → `appLocaleGateway.setLanguage(value)`（不写 uiState，由 collect 回灌）。 */
  private async changeLanguage(value: string): Promise<void> {
    const locale = this.appLocaleGateway;
    if (locale === undefined) {
      return;
    }
    try {
      // 本地网关的 `setLanguage` 是同步发起、内部吞异常（对齐上游同步调用语义）。
      locale.setLanguage(value);
    } catch (error) {
      this.showMessage(this.errorText(error));
      return;
    }
    // 上游靠 `collect { copy(language = it) }` 回灌；本地读一次让界面立刻反映新档位。
    try {
      const language = await locale.language;
      this.mutate((next: OtherConfigUiStateModel): void => {
        next.language = language;
      });
    } catch (error) {
      console.error(`[OtherConfigViewModel] 读取语言失败：${this.errorText(error)}`);
    }
  }

  /**
   * 上游 `ReplaceEnableDefaultChanged`。
   *
   * 本地两份存储（见文件头第 3 条）：先写 `OtherSettings`（对齐上游），
   * 再写 `ReplaceRuleRepository`（本地运行时真相），两份保持同一个值。
   */
  private async replaceEnableDefault(enabled: boolean): Promise<void> {
    await this.updateOtherSetting((value: OtherSettings): OtherSettings => {
      value.replaceEnableDefault = enabled;
      return value;
    }, false);
    const context = this.context;
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().replaceRule.setDefaultEnabled(context, enabled);
    } catch (error) {
      this.showMessage(this.errorText(error));
      return;
    }
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.replaceEnableDefault = enabled;
    });
  }

  /**
   * 上游 `setProcessTextEnable(enable)`：先记旧值，写系统能力 + 偏好，失败回滚系统能力。
   *
   * 本地 `OtherConfigSystemGatewayImpl.setProcessTextEnabled` 与 `OtherSettings.processText`
   * 写的是同一份偏好（平台适配层，见该实现的头注释），所以这里的「两次写」是幂等的；
   * 保留两段是为了与上游的「能力 + 偏好」双写结构一致，回滚路径也照搬。
   */
  private async setProcessTextEnable(enable: boolean): Promise<void> {
    const system = this.systemGateway;
    const other = this.otherSettingsGateway;
    if (system === undefined || other === undefined) {
      return;
    }
    const previous: boolean = system.isProcessTextEnabled();
    try {
      await system.setProcessTextEnabled(enable);
      await other.update((value: OtherSettings): OtherSettings => {
        value.processText = enable;
        return value;
      });
    } catch (error) {
      if (previous !== enable) {
        try {
          await system.setProcessTextEnabled(previous);
        } catch (rollbackError) {
          console.error(`[OtherConfigViewModel] 回滚文字操作开关失败：${this.errorText(rollbackError)}`);
        }
      }
      this.showMessage(this.errorText(error));
      return;
    }
    await this.reload();
  }

  /**
   * 上游 `clearWebViewData()`。
   *
   * 重入保护照搬：正在清或已请求重启时直接返回，避免用户连点把 WebView 数据清两遍、
   * 或重启请求发出后又去清一次。
   */
  private async clearWebViewData(): Promise<void> {
    if (this.clearWebViewRunning || this.restartRequested) {
      return;
    }
    const system = this.systemGateway;
    if (system === undefined) {
      return;
    }
    this.clearWebViewRunning = true;
    try {
      await system.clearWebViewData();
    } catch (error) {
      this.clearWebViewRunning = false;
      AppLog.put('清除 WebView 数据失败', error);
      this.showMessageResource(RES_CLEAR_WEBVIEW_FAILED);
      return;
    }
    this.clearWebViewRunning = false;
    this.restartRequested = true;
    this.showMessageResource(RES_CLEAR_WEBVIEW_SUCCESS);
    this.emit(otherConfigEffectRestartApp());
  }

  /** 上游 `loadDirectLinkConfiguration()`：读当前规则 + 预设列表，失败只提示不抛。 */
  private async loadDirectLinkConfiguration(): Promise<void> {
    const gateway = this.directLinkSettingsGateway;
    if (gateway === undefined) {
      return;
    }
    let rule: DirectLinkRule;
    let presets: DirectLinkRule[];
    try {
      rule = await gateway.loadRule();
      presets = await gateway.loadDefaultRules();
    } catch (error) {
      this.showMessage(this.errorText(error));
      return;
    }
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.directUploadUrl = rule.uploadUrl;
      next.directDownloadUrlRule = rule.downloadUrlRule;
      next.directSummary = rule.summary;
      next.directCompress = rule.compress === true;
      next.directRulePresets = presets.map((preset: DirectLinkRule): DirectLinkRuleUi => {
        return {
          uploadUrl: preset.uploadUrl,
          downloadUrlRule: preset.downloadUrlRule,
          summary: preset.summary,
          compress: preset.compress === true
        };
      });
    });
  }

  /** 上游 `saveDirectLinkRule()`：三项必填校验后落盘，成功关面板。 */
  private async saveDirectLinkRule(): Promise<void> {
    const gateway = this.directLinkSettingsGateway;
    if (gateway === undefined) {
      return;
    }
    const state = this.state;
    if (state.directUploadUrl.trim().length === 0
      || state.directDownloadUrlRule.trim().length === 0
      || state.directSummary.trim().length === 0) {
      this.showMessageResource(RES_COMPLETE_REQUIRED_INFORMATION);
      return;
    }
    const rule: DirectLinkRule = {
      uploadUrl: state.directUploadUrl,
      downloadUrlRule: state.directDownloadUrlRule,
      summary: state.directSummary,
      compress: state.directCompress
    };
    try {
      await gateway.saveRule(rule);
    } catch (error) {
      this.showMessage(this.errorText(error));
      return;
    }
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.activeOverlay = undefined;
    });
  }

  /** 上游 `testRule()`：真跑一次上传，结果（直链或错误原因）写进 `directTestResult`。 */
  private async testRule(): Promise<void> {
    const gateway = this.directLinkSettingsGateway;
    if (gateway === undefined) {
      return;
    }
    const state = this.state;
    const rule: DirectLinkRule = {
      uploadUrl: state.directUploadUrl,
      downloadUrlRule: state.directDownloadUrlRule,
      summary: state.directSummary,
      compress: state.directCompress
    };
    let result: string;
    try {
      result = await gateway.testRule(rule);
    } catch (error) {
      result = this.errorText(error, DIRECT_TEST_ERROR);
    }
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.directTestResult = result;
    });
  }

  /** 上游 `ShowOverlay`：写覆盖层；若开的是直链上传面板，顺带重载一次规则配置。 */
  private showOverlay(overlay: OtherConfigOverlay | undefined): void {
    if (overlay === undefined) {
      return;
    }
    const kind: string = overlay.kind;
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.activeOverlay = { kind: kind };
    });
    if (kind === 'DirectLinkUpload') {
      this.enqueue((): Promise<void> => this.loadDirectLinkConfiguration());
    }
  }

  /** 上游 `DirectRuleChanged`：四个字段一次性替换（导入预设 / 粘贴规则）。 */
  private applyDirectRule(rule: DirectLinkRuleUi | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.directUploadUrl = rule.uploadUrl;
      next.directDownloadUrlRule = rule.downloadUrlRule;
      next.directSummary = rule.summary;
      next.directCompress = rule.compress;
    });
  }

  /**
   * 上游 `updateOtherSetting(onSuccess = {}, transform)`：
   * 成功回调（只有 `WebPortChanged` 用到，用来发 `RestartWebService`），失败弹消息。
   */
  private async updateOtherSetting(
    transform: (value: OtherSettings) => OtherSettings,
    notifyRestartWebService: boolean = false): Promise<void> {
    const other = this.otherSettingsGateway;
    if (other === undefined) {
      return;
    }
    try {
      await other.update(transform);
    } catch (error) {
      this.showMessage(this.errorText(error));
      return;
    }
    if (notifyRestartWebService) {
      this.emit(otherConfigEffectRestartWebService());
    }
    await this.reload();
  }

  /** 上游 `updateReadAloudSetting(transform)`：失败文案 `"设置失败"`。 */
  private async updateReadAloudSetting(
    transform: (value: ReadAloudSettings) => ReadAloudSettings): Promise<void> {
    const readAloud = this.readAloudSettingsGateway;
    if (readAloud === undefined) {
      return;
    }
    try {
      await readAloud.update(transform);
    } catch (error) {
      this.showMessage(this.errorText(error, READ_ALOUD_SAVE_FAILED));
      return;
    }
    await this.reload();
  }

  /**
   * 上游三路 `collect` 的等价物：各取一次全量后按 `toUiState` 的口径覆盖。
   *
   * 只覆盖上游 `OtherSettings.toUiState` 列出的 20 个字段 + `isBatteryIgnored`；
   * `language`、三个朗读字段、四个直链字段、`directRulePresets`、`directTestResult`、
   * `activeOverlay`、`pendingMessages` 一律保留（与上游 `current.copy(...)` 一致）。
   */
  private async reload(): Promise<void> {
    const other = this.otherSettingsGateway;
    const readAloud = this.readAloudSettingsGateway;
    const locale = this.appLocaleGateway;
    if (other === undefined || readAloud === undefined || locale === undefined) {
      return;
    }
    let settings: OtherSettings;
    let readSettings: ReadAloudSettings;
    let language: string;
    try {
      settings = await other.settings;
      readSettings = await readAloud.settings;
      language = await locale.language;
    } catch (error) {
      console.error(`[OtherConfigViewModel] 读取设置失败：${this.errorText(error)}`);
      return;
    }
    // 本地 `replaceEnableDefault` 有两份存储，以运行时真相（ReplaceRuleRepository）为准。
    const replaceDefault: boolean = appContainer().replaceRule.getDefaultEnabled();
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.language = language;
      next.updateToVariant = settings.updateToVariant ?? next.updateToVariant;
      next.autoCheckUpdateOnStart = settings.autoCheckUpdateOnStart ?? false;
      next.webServiceAutoStart = settings.webServiceAutoStart ?? false;
      next.autoRefresh = settings.autoRefresh ?? false;
      next.defaultToRead = settings.defaultToRead ?? false;
      next.defaultBookTreeUri = settings.defaultBookTreeUri;
      next.antiAlias = settings.antiAlias ?? false;
      next.replaceEnableDefault = replaceDefault;
      next.autoClearExpired = settings.autoClearExpired ?? false;
      next.showAddToShelfAlert = settings.showAddToShelfAlert ?? false;
      next.showMangaUi = settings.showMangaUi ?? false;
      next.webServiceWakeLock = settings.webServiceWakeLock ?? false;
      next.blockSourceBrowser = settings.blockSourceBrowser ?? false;
      next.sourceEditMaxLine = settings.sourceEditMaxLine ?? next.sourceEditMaxLine;
      next.webPort = settings.webPort ?? next.webPort;
      next.processText = settings.processText ?? false;
      next.recordLog = settings.recordLog ?? false;
      next.recordHeapDump = settings.recordHeapDump ?? false;
      next.mediaButtonOnExit = readSettings.mediaButtonOnExit ?? next.mediaButtonOnExit;
      next.readAloudByMediaButton = readSettings.readAloudByMediaButton ?? false;
      next.ignoreAudioFocus = readSettings.ignoreAudioFocus ?? false;
      next.isBatteryIgnored = false;
    });
  }

  private showMessageResource(messageResKey: string): void {
    this.nextMessageId = this.nextMessageId + 1;
    const id: number = this.nextMessageId;
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.pendingMessages = next.pendingMessages.concat([otherConfigMessageResource(id, messageResKey)]);
    });
  }

  private showMessage(message: string): void {
    this.nextMessageId = this.nextMessageId + 1;
    const id: number = this.nextMessageId;
    this.mutate((next: OtherConfigUiStateModel): void => {
      next.pendingMessages = next.pendingMessages.concat([otherConfigMessageText(id, message)]);
    });
  }

  /**
   * 上游失败提示是 `error.message ?: error.javaClass.simpleName`。
   * ArkTS 拿不到 Java 类名，退化为统一的「设置失败」兜底（仍是提示，不是静默）。
   */
  private errorText(error: Object, fallback: string = SETTINGS_FAILED): string {
    if (error instanceof Error) {
      return error.message.length > 0 ? error.message : fallback;
    }
    const text: string = String(error);
    return text.length > 0 ? text : fallback;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[OtherConfigViewModel] ${error.message}`);
    });
  }

  private snapshot(): OtherConfigUiStateModel {
    return this.state.clone();
  }

  private mutate(change: (next: OtherConfigUiStateModel) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    if (this.stateSink !== undefined) {
      this.stateSink(next);
    }
  }

  private emit(effect: OtherConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
