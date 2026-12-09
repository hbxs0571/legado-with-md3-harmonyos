/**
 * `OtherConfigSystemGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/OtherConfigAuxiliaryRepositories.kt:97-131`
 * 的 `OtherConfigSystemRepository`。
 *
 * 上游三个方法的真实语义：
 *
 * ```
 * override fun isProcessTextEnabled(): Boolean =
 *     packageManager.getComponentEnabledSetting(ComponentName(context, SharedReceiverActivity::class.java.name))
 *         != PackageManager.COMPONENT_ENABLED_STATE_DISABLED
 * override suspend fun setProcessTextEnabled(enabled: Boolean) =
 *     packageManager.setComponentEnabledSetting(componentName, ENABLED/DISABLED, DONT_KILL_APP)
 * override suspend fun clearWebViewData() = WebViewDataCleaner.clear(context)
 * ```
 *
 * **`processText` 这一项是平台适配层，不是等价实现**，逐条写清差异：
 * - Android 的开关是「`SharedReceiverActivity` 这个组件在系统里启不启用」——它承载
 *   `ACTION_SEND` / `ACTION_PROCESS_TEXT`，关掉之后系统划词菜单里就不出现本应用。
 * - 鸿蒙（API 26.0.0）没有 `ACTION_PROCESS_TEXT` 这个跨应用划词入口，SDK 里也查不到
 *   对应常量（`@ohos.app.ability.wantConstant.d.ts` 只有 `ACTION_SEND_TO_DATA`），
 *   因此**没有可启停的系统组件**。本地把这个开关落到 `OtherSettings.processText`
 *   （键 `process_text`，与上游 `PreferKey.processText` 同名），语义是「本应用内的
 *   文字操作菜单是否显示搜索项」。
 * - 上游 `OtherConfigViewModel.kt:203-215` 是「先写组件启用态、再写偏好」，
 *   本地只有偏好这一层，所以 `setProcessTextEnabled` 写偏好、`isProcessTextEnabled` 读偏好。
 *
 * `clearWebViewData` 用 ArkWeb 的三组官方接口，对应上游 `WebViewDataCleaner` 的三块：
 * - `WebCookieManager.clearAllCookiesSync()` ↔ `CookieManager.removeAllCookies` + `flush`
 * - `WebStorage.deleteAllData()` ↔ `WebStorage.deleteAllData()`
 * - `WebviewController.removeAllCache(true)` ↔ 清 ROM+RAM 资源缓存
 * 上游还会删 `app_webview` / `app_hws_webview` 两个数据目录——鸿蒙内核的数据目录由系统
 * 管理、不向应用暴露，这里不伪造删除动作，只调官方接口。
 */
import { webview } from '@kit.ArkWeb';
import { OtherConfigSystemGateway } from '../../domain/gateway/OtherConfigAuxiliaryGateways';
import { copyOtherSettings, OtherSettings } from '../../data/repository/OtherSettingsRepository';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

export class OtherConfigSystemGatewayImpl implements OtherConfigSystemGateway {
  /**
   * 上游读组件启用态（同步）。本地读 `OtherSettings.processText` 偏好缓存——
   * `OtherSettingsRepository.get()` 是同步的，满足接口的同步签名。
   */
  isProcessTextEnabled(): boolean {
    return appContainer().otherSettings.get().processText === true;
  }

  /**
   * 上游写组件启用态。本地改 `OtherSettings.processText` 后整份落盘
   * （`OtherSettingsRepository` 只提供整份读写，没有单键接口）。
   */
  async setProcessTextEnabled(enabled: boolean): Promise<void> {
    const repository = appContainer().otherSettings;
    const next: OtherSettings = copyOtherSettings(repository.get());
    next.processText = enabled;
    await repository.save(appContext(), next);
  }

  /**
   * 上游 `WebViewDataCleaner.clear(context)`：清 cookie、WebStorage、资源缓存。
   *
   * 三处都可能因「引擎还没初始化」抛错，上游的做法是直接抛（`IOException`），
   * 让界面显示「清除失败」；本地同样不吞——用户点了清除却什么都没清，
   * 比报错更糟。调用顺序照上游：先 cookie，再存储，最后缓存。
   */
  async clearWebViewData(): Promise<void> {
    webview.WebCookieManager.clearAllCookiesSync();
    webview.WebCookieManager.saveCookieSync();
    webview.WebStorage.deleteAllData();
    webview.WebviewController.removeAllCache(true);
  }
}
