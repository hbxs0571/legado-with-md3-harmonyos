/**
 * 欢迎引导流程的状态层，逐项对应上游 `feature/onboarding/OnboardingViewModel.kt`（272 行）。
 *
 * 上游结构：`MutableStateFlow<OnboardingUiState>` + `onIntent(intent)` 单一入口 +
 * `MutableSharedFlow<OnboardingEffect>` 出队副作用 + 一个可取消的 `busyJob`。
 * ArkTS 没有 Flow 也没有协程作用域，沿用本仓已确立的等价物（见 `ReadConfigViewModel.ets`）：
 * - 状态：`OnboardingUiStateModel` 实现契约 interface，每次转移 `clone()` 出新实例；
 * - intent：`OnboardingIntent` 接口 + `OnboardingIntentKind` 字符串联合，`onIntent` switch 派发；
 * - effect：`bindEffectSink` 交给页面执行；
 * - 取消：`busyToken` 递增计数。上游 `busyJob?.cancel()` 的语义是「旧任务的后续 await 不再写状态」，
 *   本地在每个 await 之后比对 token，不等就直接返回 —— 效果相同，且不需要 AbortController
 *   （ArkTS 也没有，见 `lib/TaskHandle.ets` 的头注释）。
 *
 * ## 与上游的两处平台差异（都写在方法注释里，不是静默偏离）
 * 1. **WebDAV 配置双写**。上游只有一份 `AppConfigStore`，`backupSettingsGateway.update` 写的就是
 *    `AppWebDav` 读的那份。本地有两套：`data/BackupSettingsRepository`（`AppSettingsStore`，网关写这里）
 *    与 `lib/WebDavConfig.ets`（`WebDavConfigStore`，`WebDavSync` 读这里）。只写网关会导致
 *    「保存成功但测试连的还是旧地址」，所以 `saveWebDavConfig()` 两处都写。
 * 2. **改主题后要主动重算配色**。上游 `LegadoTheme` 收集 `themeSettings` Flow，`appTheme` 一变自动换肤；
 *    本地没有 Flow，容器写完网关必须发 `ApplyDayNight` 让宿主走 `applyThemeMode` 重算并广播色值，
 *    否则选中态变了、界面颜色不变。
 */
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { LocalPasswordStore } from '../lib/LocalPasswordStore';
import { WebDavConfigStore, WebDavSettings, cloneWebDavSettings } from '../lib/WebDavConfig';
import { ThemeSettings } from '../domain/model/settings/ThemeSettings';
import { AppShellSettings } from '../domain/model/settings/AppShellSettings';
import { OtherSettings } from '../domain/model/settings/OtherSettings';
import { BackupSettings } from '../domain/model/settings/BackupSettings';
import { WebDavBackupUseCase } from '../domain/usecase/WebDavBackupUseCase';
import { cloneThemeSettings } from './ReadConfigViewModel';
import {
  OnboardingEffect,
  OnboardingIntent,
  OnboardingUiState,
  onboardingEffectApplyDayNight,
  onboardingEffectFinish,
  onboardingEffectNavigateHome,
  onboardingEffectOpenBookFolderPicker,
  onboardingEffectOpenRestoreFilePicker,
  onboardingEffectShowToast
} from '../domain/contract/OnboardingContract';

/** 上游 `R.string.loading`（`values-zh-rCN/strings.xml:357`）。 */
const TEXT_LOADING: string = '加载中…';
/** 上游 `R.string.onboarding_restoring`（`:1827`）。 */
const TEXT_RESTORING: string = '恢复中…';
/** 上游 `OnboardingViewModel.kt:182` 的 `isJianGuoYun && names.size > 700` 上限。 */
const JIANGUOYUN_LIST_LIMIT: number = 700;
/** 上游透明主题的 `appTheme` 值（`OnboardingViewModel.kt:256`）。 */
const TRANSPARENT_APP_THEME: string = '13';

/**
 * `OnboardingUiState` 的可变副本。
 *
 * 契约里的 interface 是纯数据（与上游 `data class` 同形），ArkTS 的 interface 不能 new，
 * 所以用一个 class 实现它并补 `clone()`。字段逐项与契约一致，不多不少。
 */
export class OnboardingUiStateModel implements OnboardingUiState {
  page: number = 0;
  pageCount: number = 4;
  privacyPolicy: string = '';
  disclaimer: string = '';
  webDavUrl: string = '';
  webDavAccount: string = '';
  webDavPassword: string = '';
  appAccessPassword: string = '';
  bookFolderUri: string | undefined = undefined;
  theme: ThemeSettings = {};
  themeMode: string = '0';
  busyText: string | undefined = undefined;
  backupNames: string[] | undefined = undefined;
  restoreErrorMessage: string | undefined = undefined;

  clone(): OnboardingUiStateModel {
    const next: OnboardingUiStateModel = new OnboardingUiStateModel();
    next.page = this.page;
    next.pageCount = this.pageCount;
    next.privacyPolicy = this.privacyPolicy;
    next.disclaimer = this.disclaimer;
    next.webDavUrl = this.webDavUrl;
    next.webDavAccount = this.webDavAccount;
    next.webDavPassword = this.webDavPassword;
    next.appAccessPassword = this.appAccessPassword;
    next.bookFolderUri = this.bookFolderUri;
    next.theme = cloneThemeSettings(this.theme);
    next.themeMode = this.themeMode;
    next.busyText = this.busyText;
    // 数组必须复制：页面 ForEach 拿的是同一份引用，原地改会让 diff 认不出来。
    next.backupNames = this.backupNames === undefined ? undefined : this.backupNames.slice(0);
    next.restoreErrorMessage = this.restoreErrorMessage;
    return next;
  }
}

/** 把错误对象压成一行文案（上游 `it.localizedMessage ?: ""`）。 */
function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message.length > 0 ? error.message : error.name;
  }
  return `${error}`;
}

/**
 * 引导流程状态层。
 *
 * 构造时按上游 `OnboardingViewModel.kt:39-49` 取五份当前快照做初值：
 * WebDAV 三项取 `backupSettingsGateway`、本地密码取 `LocalPasswordStore`（异步，见 `initialize()`）、
 * 书籍目录取 `otherSettingsGateway.defaultBookTreeUri`、主题取 `themeSettingsGateway`、
 * 日夜取 `appShellSettingsGateway.themeMode`。
 *
 * 注意：`LocalPasswordStore.load` 与两份 rawfile 读取都是异步的，构造函数不能 await，
 * 所以初值里 `appAccessPassword` 先留空，由宿主在页面挂载时调一次 `initialize()` 补齐
 * （上游是 `init { }` 协程，语义相同）。
 */
export class OnboardingViewModel {
  private state: OnboardingUiStateModel = new OnboardingUiStateModel();
  private notifyState: (state: OnboardingUiStateModel) => void =
    (_state: OnboardingUiStateModel): void => {};
  private notifyEffect: (effect: OnboardingEffect) => void =
    (_effect: OnboardingEffect): void => {};
  /** 上游 `busyJob` 的取消令牌：每次取消自增，旧任务在每个 await 后比对。 */
  private busyToken: number = 0;
  /** 串行化设置写入，避免连续点「保存」时两次写盘交叉。 */
  private writeChain: Promise<void> = Promise.resolve();
  private initialized: boolean = false;

  constructor() {
    const backupSettings: BackupSettings = appContainer().backupSettingsGateway.currentSettings;
    const otherSettings: OtherSettings = appContainer().otherSettingsGateway.currentSettings;
    const themeSettings: ThemeSettings = appContainer().themeSettingsGateway.currentSettings;
    const shellSettings: AppShellSettings = appContainer().appShellSettingsGateway.currentSettings;
    this.state.webDavUrl = backupSettings.webDavUrl ?? '';
    this.state.webDavAccount = backupSettings.webDavAccount ?? '';
    this.state.webDavPassword = backupSettings.webDavPassword ?? '';
    this.state.bookFolderUri = otherSettings.defaultBookTreeUri;
    this.state.theme = cloneThemeSettings(themeSettings);
    this.state.themeMode = shellSettings.themeMode ?? '0';
  }

  /** 挂接状态订阅：每次转移后推一份新实例给页面 `@State`。 */
  bindStateSink(sink: (state: OnboardingUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  /** 挂接副作用订阅。 */
  bindEffectSink(sink: (effect: OnboardingEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): OnboardingUiStateModel {
    return this.state;
  }

  /**
   * 页面卸载时解绑，并让在途的 busy 任务失效。
   *
   * 上游靠 `viewModelScope` 随 ViewModel 销毁；本地没有作用域，页面 `aboutToDisappear`
   * 必须显式调用，否则 sink 持有已卸载页面的闭包。
   */
  dispose(): void {
    this.busyToken += 1;
    this.notifyState = (_state: OnboardingUiStateModel): void => {};
    this.notifyEffect = (_effect: OnboardingEffect): void => {};
  }

  /**
   * 上游 `init { }` 的两个协程（`OnboardingViewModel.kt:57-74`）。
   *
   * 第一段读两份随包文档（`assets/privacyPolicy.md` / `disclaimer.md`，本地对应
   * `resources/rawfile/` 下同名文件）；第二段订阅主题 Flow —— 本地无 Flow，
   * 改为在 `refreshFromGateways()` 里按需重取。
   * 重复调用是安全的（幂等），宿主每次挂载调一次即可。
   */
  async initialize(): Promise<void> {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    const context: common.Context = appContext();
    // 上游 `runCatching { ... }.getOrDefault("")`：读不到就给空串，不阻塞向导。
    let policy: string = '';
    let disclaimer: string = '';
    try {
      const policyBytes: Uint8Array = context.resourceManager.getRawFileContentSync('privacyPolicy.md');
      policy = util.TextDecoder.create('utf-8').decodeToString(policyBytes);
    } catch (error) {
      AppLog.put(`[OnboardingViewModel] 读取隐私政策失败: ${errorText(error)}`);
    }
    try {
      const disclaimerBytes: Uint8Array = context.resourceManager.getRawFileContentSync('disclaimer.md');
      disclaimer = util.TextDecoder.create('utf-8').decodeToString(disclaimerBytes);
    } catch (error) {
      AppLog.put(`[OnboardingViewModel] 读取免责声明失败: ${errorText(error)}`);
    }
    const password: string = await LocalPasswordStore.load(context);
    this.mutate((state: OnboardingUiStateModel): void => {
      state.privacyPolicy = policy;
      state.disclaimer = disclaimer;
      state.appAccessPassword = password;
    });
  }

  /**
   * 重取两份会变的外部快照（主题、日夜）。
   *
   * 上游 `themeSettingsGateway.settings.collect { copy(theme = it) }` 的等价物：
   * 本地没有 Flow，宿主在主题设置页改完回来时调一次。
   */
  async refreshFromGateways(): Promise<void> {
    const themeSettings: ThemeSettings = await appContainer().themeSettingsGateway.settings;
    const shellSettings: AppShellSettings = await appContainer().appShellSettingsGateway.settings;
    this.mutate((state: OnboardingUiStateModel): void => {
      state.theme = cloneThemeSettings(themeSettings);
      state.themeMode = shellSettings.themeMode ?? state.themeMode;
    });
  }

  /**
   * 把已恢复的 WebDAV 三项灌进向导第 2 页的输入态。
   *
   * 平台差异：上游构造时从 `backupSettingsGateway.currentSettings` 一次性取值，本地有两套
   * WebDAV 存储（网关写 `AppSettingsStore`、`WebDavSync` 读 `WebDavConfigStore`），
   * 设置读盘完成后由宿主把 `WebDavConfigStore` 的值推过来，保证向导显示的就是真正连的那份。
   */
  applyStoredWebDav(url: string, account: string, password: string): void {
    this.mutate((state: OnboardingUiStateModel): void => {
      state.webDavUrl = url;
      state.webDavAccount = account;
      state.webDavPassword = password;
    });
  }

  /** 唯一入口：对应上游 `onIntent(intent)`（`OnboardingViewModel.kt:76-133`，18 支）。 */
  onIntent(intent: OnboardingIntent): void {
    switch (intent.kind) {
      case 'Next':
        this.nextPage();
        break;
      case 'Prev':
        this.previousPage();
        break;
      case 'UpdateWebDavUrl':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.webDavUrl = intent.textValue;
        });
        break;
      case 'UpdateWebDavAccount':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.webDavAccount = intent.textValue;
        });
        break;
      case 'UpdateWebDavPassword':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.webDavPassword = intent.textValue;
        });
        break;
      case 'UpdateAppAccessPassword':
        this.updateAppAccessPassword(intent.textValue);
        break;
      case 'SaveAndTestWebDav':
        this.saveAndTestWebDav();
        break;
      case 'FetchBackups':
        this.fetchBackups();
        break;
      case 'RestoreBackup':
        this.restoreWebDav(intent.textValue);
        break;
      case 'DismissBackupSelector':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.backupNames = undefined;
        });
        break;
      case 'StartLocalRestore':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.restoreErrorMessage = undefined;
        });
        this.notifyEffect(onboardingEffectOpenRestoreFilePicker());
        break;
      case 'RestoreLocalFile':
        this.restoreLocal(intent.textValue);
        break;
      case 'SelectFolder':
        this.notifyEffect(onboardingEffectOpenBookFolderPicker());
        break;
      case 'SelectBookFolder':
        this.selectBookFolder(intent.textValue);
        break;
      case 'SelectTheme':
        this.selectTheme(intent.textValue);
        break;
      case 'SetThemeMode':
        this.setThemeMode(intent.textValue);
        break;
      case 'DismissRestoreError':
        this.mutate((state: OnboardingUiStateModel): void => {
          state.restoreErrorMessage = undefined;
        });
        break;
      case 'CancelBusy':
        this.cancelBusy();
        break;
      default:
        AppLog.put(`[OnboardingViewModel] 未知意图: ${intent.kind}`);
        break;
    }
  }

  /** 上游 `:135-145 nextPage()`：第 0 页离开即记为已同意隐私政策。 */
  private nextPage(): void {
    if (this.state.page === 0) {
      // 上游 `LocalConfig.privacyPolicyOk = true`。本地无对应键，写进 onboarding 自己的
      // preferences（`data/OnboardingRepository.ets` 的 `markPrivacyPolicyAccepted`）。
      // 上游这个标记**没有任何读方**，本地照写但不伪造消费点。
      appContainer().onboarding.markPrivacyPolicyAccepted(appContext()).catch((error: Object) => {
        AppLog.put(`[OnboardingViewModel] 记录隐私政策同意失败: ${errorText(error)}`);
      });
    }
    if (this.state.page >= this.state.pageCount - 1) {
      this.notifyEffect(onboardingEffectNavigateHome());
      return;
    }
    this.mutate((state: OnboardingUiStateModel): void => {
      state.page = state.page + 1;
    });
  }

  /** 上游 `:147-154 previousPage()`：第 0 页再往回就是退出向导。 */
  private previousPage(): void {
    if (this.state.page > 0) {
      this.mutate((state: OnboardingUiStateModel): void => {
        state.page = state.page - 1;
      });
      return;
    }
    this.notifyEffect(onboardingEffectFinish());
  }

  /**
   * 上游 `:112-115 UpdateAppAccessPassword`：`LocalConfig.password = intent.value` —— **每次输入即落盘**。
   *
   * 本地等价物是 `lib/LocalPasswordStore`（明文存 preferences，与上游 `LocalPreferencesKeys.PASSWORD` 同口径），
   * 备份加解密与私密内容校验都读它。
   */
  private updateAppAccessPassword(value: string): void {
    this.mutate((state: OnboardingUiStateModel): void => {
      state.appAccessPassword = value;
    });
    LocalPasswordStore.save(appContext(), value).catch((error: Object) => {
      AppLog.put(`[OnboardingViewModel] 保存本地密码失败: ${errorText(error)}`);
    });
  }

  /**
   * 上游 `OnboardingViewModel.kt:105-111 SaveAndTestWebDav`：先存配置，再 `runCatching { test() }`。
   * 测试失败只提示，不回滚已保存的配置；**成功时上游不提示**，所以这里也不发 toast。
   */
  private saveAndTestWebDav(): void {
    const token: number = ++this.busyToken;
    this.enqueue(async (): Promise<void> => {
      await this.saveWebDavConfig();
      if (token !== this.busyToken) {
        return;
      }
      try {
        await appContainer().webDavBackup.test();
      } catch (error) {
        AppLog.put(`WebDav测试连接出错\n${errorText(error)}`, error instanceof Error ? error : undefined);
        this.notifyEffect(onboardingEffectShowToast('onboardingWebdavTestError', errorText(error)));
      }
    });
  }

  /**
   * 上游 `:156-165 saveWebDavConfig()`。
   *
   * 平台差异（见文件头）：本地两套 WebDAV 存储，网关写 `AppSettingsStore`、
   * `WebDavSync` 读 `WebDavConfigStore`，所以两处都要写，否则「保存了但连的还是旧配置」。
   */
  private async saveWebDavConfig(): Promise<void> {
    const url: string = this.state.webDavUrl;
    const account: string = this.state.webDavAccount;
    const password: string = this.state.webDavPassword;
    await appContainer().backupSettingsGateway.update((value: BackupSettings): BackupSettings => {
      const next: BackupSettings = {
        webDavUrl: url,
        webDavAccount: account,
        webDavPassword: password,
        webDavDir: value.webDavDir,
        webDavDeviceName: value.webDavDeviceName,
        syncBookProgress: value.syncBookProgress,
        syncBookProgressPlus: value.syncBookProgressPlus,
        autoCheckNewBackup: value.autoCheckNewBackup,
        onlyLatestBackup: value.onlyLatestBackup,
        backupSyncMode: value.backupSyncMode,
        backupPath: value.backupPath
      };
      return next;
    });
    const context: common.Context = appContext();
    const current: WebDavSettings = await WebDavConfigStore.load(context);
    const next: WebDavSettings = cloneWebDavSettings(current);
    next.url = url;
    next.account = account;
    next.password = password;
    await WebDavConfigStore.save(context, next);
  }

  /**
   * 上游 `:167-202 fetchBackups()`。
   *
   * 顺序照抄：存配置 → `refreshConfig()` → `getBackupNames()` → 坚果云超 700 条提示 →
   * 空列表抛错 → 否则把名字列表交给选择框。失败文案用上游
   * `onboarding_restore_error_dialog`（「WebDavError\n%1$s\n将从本地备份恢复。」）。
   */
  private fetchBackups(): void {
    const token: number = ++this.busyToken;
    this.mutate((state: OnboardingUiStateModel): void => {
      state.busyText = TEXT_LOADING;
      state.backupNames = undefined;
    });
    this.enqueue(async (): Promise<void> => {
      try {
        await this.saveWebDavConfig();
        if (token !== this.busyToken) {
          return;
        }
        const useCase: WebDavBackupUseCase = appContainer().webDavBackup;
        await useCase.refreshConfig();
        if (token !== this.busyToken) {
          return;
        }
        const names: string[] = await useCase.getBackupNames();
        if (token !== this.busyToken) {
          return;
        }
        if (useCase.isJianGuoYun && names.length > JIANGUOYUN_LIST_LIMIT) {
          this.notifyEffect(onboardingEffectShowToast('onboardingJianguoyunLimit'));
        }
        if (names.length === 0) {
          throw new Error('Web dav no back up file');
        }
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
          state.backupNames = names.slice(0);
        });
      } catch (error) {
        if (token !== this.busyToken) {
          return;
        }
        AppLog.put(`恢复备份出错WebDavError\n${errorText(error)}`, error instanceof Error ? error : undefined);
        const message: string = errorText(error);
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
          state.restoreErrorMessage = `WebDavError\n${message}\n将从本地备份恢复。`;
        });
      }
    });
  }

  /**
   * 上游 `:204-229 restoreWebDav(name)`。
   *
   * 本地 `WebDavBackupUseCase.restore` 已内含 `syncConfig()`，且下游 `WebDavBackupGatewayImpl.restore`
   * 走 `BackupRunner.restoreSelectionLocked`（与设置页同一个带锁入口），不需要再包一层锁。
   */
  private restoreWebDav(name: string): void {
    const token: number = ++this.busyToken;
    this.mutate((state: OnboardingUiStateModel): void => {
      state.backupNames = undefined;
      state.busyText = TEXT_RESTORING;
    });
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().webDavBackup.restore(name);
        if (token !== this.busyToken) {
          return;
        }
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
        });
      } catch (error) {
        AppLog.put(`WebDav恢复出错\n${errorText(error)}`, error instanceof Error ? error : undefined);
        this.notifyEffect(onboardingEffectShowToast('onboardingWebdavRestoreError', errorText(error)));
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
        });
      }
    });
  }

  /**
   * 上游 `:231-253 restoreLocal(uriString)`：`Restore.restore(appCtx, uriString.toUri())`。
   * 本地等价物是 `BackupRestoreGateway.restoreLocal`（→ `BackupRunner.restoreLocalLocked`）。
   */
  private restoreLocal(uriString: string): void {
    const token: number = ++this.busyToken;
    this.mutate((state: OnboardingUiStateModel): void => {
      state.busyText = TEXT_RESTORING;
    });
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().backupRestoreGateway.restoreLocal(uriString);
        if (token !== this.busyToken) {
          return;
        }
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
        });
      } catch (error) {
        AppLog.put(`本地恢复出错\n${errorText(error)}`, error instanceof Error ? error : undefined);
        this.notifyEffect(onboardingEffectShowToast('onboardingLocalRestoreError', errorText(error)));
        this.mutate((state: OnboardingUiStateModel): void => {
          state.busyText = undefined;
        });
      }
    });
  }

  /** 上游 `:118-119 SelectBookFolder(uri)`：写 `otherSettingsGateway.defaultBookTreeUri`。 */
  private selectBookFolder(uri: string): void {
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().otherSettingsGateway.update((value: OtherSettings): OtherSettings => {
          const next: OtherSettings = cloneOtherSettings(value);
          next.defaultBookTreeUri = uri;
          return next;
        });
        this.mutate((state: OnboardingUiStateModel): void => {
          state.bookFolderUri = uri;
        });
      } catch (error) {
        AppLog.put(`[OnboardingViewModel] 保存书籍目录失败: ${errorText(error)}`);
        this.notifyEffect(onboardingEffectShowToast('settingsSaveFailed'));
      }
    });
  }

  /**
   * 上游 `:255-271 selectTheme(value)`。
   *
   * 透明主题（`appTheme == "13"`）必须已经有日/夜背景图，否则提示
   * `transparent_theme_alarm` 并直接返回 —— 这是上游唯一的守卫。
   * 另外 `containerOpacity` 在选中透明主题时置 0（上游同一行 `copy` 里做的）。
   */
  private selectTheme(value: string): void {
    const light: string | undefined = this.state.theme.backgroundImageLight;
    const dark: string | undefined = this.state.theme.backgroundImageDark;
    const lightEmpty: boolean = light === undefined || light.length === 0;
    const darkEmpty: boolean = dark === undefined || dark.length === 0;
    if (value === TRANSPARENT_APP_THEME && (lightEmpty || darkEmpty)) {
      this.notifyEffect(onboardingEffectShowToast('transparentThemeAlarm'));
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().themeSettingsGateway.update((current: ThemeSettings): ThemeSettings => {
          const next: ThemeSettings = cloneThemeSettings(current);
          next.appTheme = value;
          if (value === TRANSPARENT_APP_THEME) {
            next.containerOpacity = 0;
          }
          return next;
        });
        const updated: ThemeSettings = appContainer().themeSettingsGateway.currentSettings;
        this.mutate((state: OnboardingUiStateModel): void => {
          state.theme = cloneThemeSettings(updated);
        });
        // 平台差异（见文件头第 2 条）：本地没有主题 Flow，改完必须让宿主重算配色。
        this.notifyEffect(onboardingEffectApplyDayNight());
      } catch (error) {
        AppLog.put(`[OnboardingViewModel] 保存主题失败: ${errorText(error)}`);
        this.notifyEffect(onboardingEffectShowToast('settingsSaveFailed'));
      }
    });
  }

  /**
   * 上游 `:120-123 SetThemeMode(value)`：写 `appShellSettingsGateway.themeMode` 后发 `ApplyDayNight`。
   *
   * 上游 `value` 是 `"0"`/`"1"`/`"2"` 三档字符串；本地 `ThemeModeResolver` 认同一套取值
   * （`ThemeSettingsRepository.fromModeNumber/toModeNumber`），所以直接存字符串。
   */
  private setThemeMode(value: string): void {
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().appShellSettingsGateway.update((current: AppShellSettings): AppShellSettings => {
          const next: AppShellSettings = cloneAppShellSettings(current);
          next.themeMode = value;
          return next;
        });
        this.mutate((state: OnboardingUiStateModel): void => {
          state.themeMode = value;
        });
        this.notifyEffect(onboardingEffectApplyDayNight());
      } catch (error) {
        AppLog.put(`[OnboardingViewModel] 保存日夜模式失败: ${errorText(error)}`);
        this.notifyEffect(onboardingEffectShowToast('settingsSaveFailed'));
      }
    });
  }

  /** 上游 `:130-132 CancelBusy`：`busyJob?.cancel(); busyJob = null; busyText = null`。 */
  private cancelBusy(): void {
    this.busyToken += 1;
    this.mutate((state: OnboardingUiStateModel): void => {
      state.busyText = undefined;
    });
  }

  /** 串行执行异步写入（上游靠 `viewModelScope.launch` 排队，本地显式链起来）。 */
  private enqueue(task: () => Promise<void>): void {
    this.writeChain = this.writeChain.then(task, task);
  }

  private mutate(change: (state: OnboardingUiStateModel) => void): void {
    const next: OnboardingUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(this.state.clone());
  }
}

/**
 * `OtherSettings` 的显式逐字段复制。
 *
 * ArkTS 禁对象展开（`arkts-no-spread`）也禁 `Object.assign`，上游 `copy(defaultBookTreeUri = ...)`
 * 的等价写法只能是把每个字段抄一遍。字段清单以 `domain/model/settings/OtherSettings.ets` 为准（26 项），
 * 漏一个，`update` 的差量写回就会把那一项按默认值写回磁盘
 * （与 `ThemeSettingsGatewayImpl` 头注释记的同一个坑）。
 */
function cloneOtherSettings(source: OtherSettings): OtherSettings {
  const next: OtherSettings = {
    updateToVariant: source.updateToVariant,
    autoCheckUpdateOnStart: source.autoCheckUpdateOnStart,
    webServiceAutoStart: source.webServiceAutoStart,
    autoRefresh: source.autoRefresh,
    defaultToRead: source.defaultToRead,
    notificationsPost: source.notificationsPost,
    ignoreBatteryPermission: source.ignoreBatteryPermission,
    firebaseEnable: source.firebaseEnable,
    defaultBookTreeUri: source.defaultBookTreeUri,
    antiAlias: source.antiAlias,
    replaceEnableDefault: source.replaceEnableDefault,
    autoClearExpired: source.autoClearExpired,
    showAddToShelfAlert: source.showAddToShelfAlert,
    showMangaUi: source.showMangaUi,
    webServiceWakeLock: source.webServiceWakeLock,
    sourceEditMaxLine: source.sourceEditMaxLine,
    webPort: source.webPort,
    processText: source.processText,
    recordLog: source.recordLog,
    recordHeapDump: source.recordHeapDump,
    audioPlayUseWakeLock: source.audioPlayUseWakeLock,
    importKeepName: source.importKeepName,
    importKeepGroup: source.importKeepGroup,
    importKeepEnable: source.importKeepEnable,
    fontSort: source.fontSort,
    blockSourceBrowser: source.blockSourceBrowser
  };
  return next;
}

/**
 * `AppShellSettings` 的显式逐字段复制（理由同 `cloneOtherSettings`）。
 * 字段清单以 `domain/model/settings/AppShellSettings.ets` 为准（30 项）。
 */
function cloneAppShellSettings(source: AppShellSettings): AppShellSettings {
  const next: AppShellSettings = {
    themeMode: source.themeMode,
    fontScale: source.fontScale,
    composeEngine: source.composeEngine,
    showHome: source.showHome,
    showDiscovery: source.showDiscovery,
    showRss: source.showRss,
    showStatusBar: source.showStatusBar,
    swipeAnimation: source.swipeAnimation,
    predictiveBackEnabled: source.predictiveBackEnabled,
    readerSharedElementEnabled: source.readerSharedElementEnabled,
    showBottomView: source.showBottomView,
    useFloatingBottomBar: source.useFloatingBottomBar,
    useFloatingBottomBarLiquidGlass: source.useFloatingBottomBarLiquidGlass,
    tabletInterface: source.tabletInterface,
    multiPaneMode: source.multiPaneMode,
    labelVisibilityMode: source.labelVisibilityMode,
    defaultHomePage: source.defaultHomePage,
    mainNavigationOrder: source.mainNavigationOrder,
    navExtended: source.navExtended,
    navIconHome: source.navIconHome,
    navIconBookshelf: source.navIconBookshelf,
    navIconExplore: source.navIconExplore,
    navIconRss: source.navIconRss,
    navIconMy: source.navIconMy,
    navIconHomeSelected: source.navIconHomeSelected,
    navIconBookshelfSelected: source.navIconBookshelfSelected,
    navIconExploreSelected: source.navIconExploreSelected,
    navIconRssSelected: source.navIconRssSelected,
    navIconMySelected: source.navIconMySelected,
    launcherIcon: source.launcherIcon
  };
  return next;
}
