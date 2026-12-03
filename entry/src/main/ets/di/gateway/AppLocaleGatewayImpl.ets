/**
 * `AppLocaleGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AppLocaleRepository.kt`。
 *
 * 上游语义（逐条对照）：
 * - `currentLanguage` = 内存里那份 `StateFlow` 的当前值；初始化时优先取平台 locale，
 *   平台为空才用持久化值（`AppLocaleRepository.kt:37-44`）；
 * - `language` = 同一条流的可观察版本，本地无 Flow，改为一次性读；
 * - `setLanguage(language)` = 归一化 → `publish`（值变化才持久化）→ 平台 locale 与目标不同才下发；
 * - `synchronizeFromPlatform()` = 用平台当前 locale 反推档位后 `publish`；
 * - `migrateLegacyLanguage(language)` = 平台 locale 为空且旧值不是 `auto` 才 `setLanguage`，
 *   否则只做一次 `synchronizeFromPlatform`。
 *
 * 本地落点 `lib/AppLocaleRepository.ets`：`get()` / `load(context)` / `setLanguage(context, language)`
 * / `applyPersisted(context)`；平台 API 是 `i18n.System.setAppPreferredLanguage`
 * （`@ohos.i18n.d.ts:314`，冷启动生效），对应上游 `AppCompatDelegate.setApplicationLocales`。
 *
 * 两处平台差异（不是语义放松）：
 * 1. 上游 `language` 是 `StateFlow`，本地无 Flow，改成 `Promise<string>` 一次性取；
 * 2. 上游 `synchronizeFromPlatform` 会真的去读平台 locale，本地平台接口没有「读当前偏好语言」的
 *    同步方法（`i18n.System.getAppPreferredLanguage` 存在但返回的是本次进程已生效的语言，
 *    与上游「读系统 locale 列表」不是一回事），所以本地实现退回「读已持久化的档位」——
 *    持久化值正是上一次 `setLanguage`/`migrateLegacyLanguage` 写进去的那份，两者在正常流程下等价。
 *    差异只在「用户在系统设置里改了应用语言」这一种情形，本地没有可用的读取通道。
 */
import { AppLocaleGateway } from '../../domain/gateway/AppLocaleGateway';
import { APP_LANGUAGE_AUTO } from '../../lib/AppLocaleRepository';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AppLocaleGatewayImpl implements AppLocaleGateway {
  get currentLanguage(): string {
    return appContainer().appLocale.get();
  }

  get language(): Promise<string> {
    return appContainer().appLocale.load(appContext());
  }

  setLanguage(language: string): void {
    // 上游 `setLanguage` 是同步的（内部 `platform.setApplicationLocales` 也是同步调用），
    // 本地写偏好是异步的，这里按上游「发起即返回」的口径起一个不等待的任务，
    // 失败只记日志（`lib/AppLocaleRepository.ets` 内部已 try/catch）。
    appContainer().appLocale.setLanguage(appContext(), language).catch((error: Error) => {
      console.error(`[AppLocaleGateway] 设置语言失败：${error.message}`);
    });
  }

  synchronizeFromPlatform(): void {
    const context = appContext();
    appContainer().appLocale.load(context).catch((error: Error) => {
      console.error(`[AppLocaleGateway] 同步语言失败：${error.message}`);
    });
  }

  migrateLegacyLanguage(language: string): void {
    const context = appContext();
    const current = appContainer().appLocale.get();
    // 对齐上游：平台（本地即持久化档位）为空且旧值不是 auto 才真的切；
    // 本地「为空」表现为仍是缺省的 auto。
    if (current === APP_LANGUAGE_AUTO && language !== APP_LANGUAGE_AUTO) {
      appContainer().appLocale.setLanguage(context, language).catch((error: Error) => {
        console.error(`[AppLocaleGateway] 迁移旧语言失败：${error.message}`);
      });
      return;
    }
    appContainer().appLocale.load(context).catch((error: Error) => {
      console.error(`[AppLocaleGateway] 迁移旧语言时同步失败：${error.message}`);
    });
  }
}
