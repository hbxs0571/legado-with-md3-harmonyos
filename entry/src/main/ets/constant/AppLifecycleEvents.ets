/**
 * 本地平台适配层：应用级生命周期事件的通道名。
 *
 * ## 为什么单独成文件、不放进 `constant/EventBus.ets`
 * `constant/EventBus.ets` 是上游 `app/src/main/java/io/legado/app/constant/EventBus.kt` 的
 * 逐条 1:1 转换，37 个 tag 与上游逐字相同。本文件的 4 个 tag 上游**没有对应常量**，
 * 属于平台适配层新增（`docs/CODE-CONVENTIONS.md` 第十节「平台适配层」一类），
 * 混进那份文件会破坏它「与上游一一对应」的可用性。
 *
 * ## 上游对应的能力是什么
 * 上游靠 Android 的宿主回调直接调代码，不需要事件：
 * - 阅读会话暂停/恢复：`ReadBookController.kt:1855 onPause()` 直接调
 *   `Backup.autoBack(activity)`，`ReadRecord` 的 start/commit 由 `ReadBookActivity`
 *   的生命周期直接驱动；
 * - 每日自动备份：`MainActivity.kt:1214 onDestroy()` 与 `ReadBookController.kt:1855`
 *   两处直接调 `Backup.autoBack(this)`；
 * - 退出应用：`utils/ContextExtensions.kt:266` 直接 `exitProcess(0)`。
 *
 * ## 鸿蒙为什么必须走事件
 * 鸿蒙的 `UIAbility` 只有应用级 `onBackground` / `onForeground`，**没有页面级生命周期回调**；
 * 阅读会话的暂停/恢复与自动备份却发生在页面里（`pages/Index.ets`）。UIAbility 拿不到页面实例，
 * 页面也不该反向持有 UIAbility，所以只能由 UIAbility 发事件、页面订阅——这是平台差异导致
 * 的必要新增，不是「我觉得这里该有个事件」。
 *
 * ## 取值
 * 字符串值与迁移前的 `eventHub` 通道名保持一致，避免迁移本身引入行为差异。
 */

/** 应用退到后台：页面应停掉阅读会话计时并落盘。上游对应 `ReadBookController.onPause`。 */
export const APP_PAUSE_READ_SESSION: string = 'pauseReadSession';

/** 应用回到前台：若当前仍在阅读相关页面，恢复阅读会话计时。上游对应 `ReadBookActivity.onResume`。 */
export const APP_RESUME_READ_SESSION: string = 'resumeReadSession';

/** 该做一次每日自动备份判断了。上游对应 `Backup.autoBack(context)` 的两个调用点。 */
export const APP_AUTO_BACKUP: string = 'autoBackup';

/** 请求退出应用。上游对应 `utils/ContextExtensions.kt:266` 的 `exitProcess(0)`。 */
export const APP_EXIT_REQUEST: string = 'exitApplication';

/**
 * 外部 `legado://` / `yuedu://` scheme 打开应用时携带的导入 URI。
 *
 * 上游靠 `AndroidManifest.xml:282-295` 给 `OnLineImportActivity` 注册 scheme intent-filter，
 * 系统直接把 URI 交给那个透明 Activity；鸿蒙侧同一应用只有一个 `EntryAbility`，URI 从
 * `onCreate`/`onNewWant` 的 `want.uri` 进来，而此时页面可能还没 `loadContent` 完。用粘性事件
 * 把 URI 暂存到页面订阅-ready 之后再消费，对应上游「Activity 起来时 intent.data 已就位」。
 * 属于平台适配层新增（上游不需要事件），不是「我觉得该加个事件」。
 */
export const APP_SCHEME_IMPORT: string = 'appSchemeImport';

/** 全部本地生命周期 tag，供测试与调试面板枚举。 */
export const APP_LIFECYCLE_EVENTS: string[] = [
  APP_PAUSE_READ_SESSION,
  APP_RESUME_READ_SESSION,
  APP_AUTO_BACKUP,
  APP_EXIT_REQUEST,
  APP_SCHEME_IMPORT,
];
