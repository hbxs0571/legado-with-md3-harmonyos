/**
 * 应用级共享状态的键表（`AppStorage` / `@StorageProp` / `@StorageLink` 的键名）。
 *
 * ## 上游对应的是什么
 * 上游没有 `AppStorage` 这一层。它靠三种机制传递跨组件状态：
 * 1. `AppConfigStore` / `SharedPreferences` —— 持久化偏好（本地对应 `data/*Repository`）；
 * 2. `FlowEventBus` / `LiveEventBus` —— 一次性事件（本地对应 `help/event/EventBusChannel`）；
 * 3. Activity 内直接持有 `ViewModel`，状态经 `StateFlow` 下发给 Composable。
 *
 * 鸿蒙的 ArkUI 页面之间没有共同的 ViewModel 宿主，`AppStorage` 是平台提供的跨组件共享容器，
 * 属于 `docs/CODE-CONVENTIONS.md` 第十节「平台适配层」一类新增。
 *
 * ## 为什么要键表
 * 键名是字符串，散落在装饰器与调用点里时，改名只能靠全局搜索，漏一处就静默失效
 * （`@StorageProp` 读不到就永远拿默认值，不报错）。集中成常量后，改名是编译期错误。
 *
 * ## 主题键为什么不在本文件
 * `theme*` / `rset*` / `themeColor*` 共 79 个键是主题通道（上游 `lib/theme/` 的
 * `ThemeConfig` 体系），归批 8 统一处理；本文件只收非主题键，避免两个批次同时改同一批常量。
 *
 * ## `@StorageProp` 的字面量限制（如实记录）
 * ArkUI 的 `@StorageProp` / `@StorageLink` 装饰器参数必须是**编译期字符串字面量**，
 * 不接受 `import` 进来的常量（装饰器在编译期展开，此时模块常量尚未求值）。
 * 因此本文件的常量用于 `AppStorage.setOrCreate` / `AppStorage.get` 等**函数调用**处，
 * 装饰器处仍写字面量，并在同一行用注释标出对应的常量名——这样改名时搜常量名即可找到装饰器。
 */

/** 顶部安全区高度（vp）。上游 `BaseActivity` 用 `WindowInsets` 直接读，本地经 `AppStorage` 广播。 */
export const APP_TOP_INSET: string = 'appTopInset';

/** 左侧安全区宽度（vp，横屏刘海屏时为非 0）。 */
export const APP_LEFT_INSET: string = 'appLeftInset';

/** 右侧安全区宽度（vp）。 */
export const APP_RIGHT_INSET: string = 'appRightInset';

/** 底部安全区高度（vp）。 */
export const APP_BOTTOM_INSET: string = 'appBottomInset';

/**
 * 阅读菜单的滑杆是否正在拖动。
 * 上游 `ReadBookViewModel` 用 `MutableStateFlow` 在设置页与阅读页之间同步这个瞬时状态，
 * 目的是拖动期间抑制阅读页的重排；本地没有共享 ViewModel，用 `AppStorage` 承担。
 */
export const READER_MENU_SLIDER_DRAGGING: string = 'readerMenuSliderDragging';

/**
 * 本次启动是否已经做过「目录自动刷新」。
 * 上游 `MainViewModel` 用进程内布尔量控制，只在本次进程内有效——`AppStorage` 的生存期
 * 正好也是进程级，语义一致。
 */
export const TOC_AUTO_REFRESHED_THIS_LAUNCH: string = 'tocAutoRefreshedForThisLaunch';

/** 目录刷新队列的待处理数量，供书架页显示角标。上游 `CacheBook` 用 `LiveEventBus` 广播。 */
export const TOC_PENDING_COUNT: string = 'tocPendingCount';

/** 封面缓存版本号；每次批量改封面后自增，触发所有封面组件重新取图。 */
export const COVER_CACHE_VERSION: string = 'coverCacheVersion';

/**
 * 非主题键的全部键名，供测试断言「没有遗漏的散落字面量」。
 * 主题键（`theme*` / `rset*` / `themeColor*`）不在此列，归批 8。
 */
export const APP_STATE_KEYS: string[] = [
  APP_TOP_INSET,
  APP_LEFT_INSET,
  APP_RIGHT_INSET,
  APP_BOTTOM_INSET,
  READER_MENU_SLIDER_DRAGGING,
  TOC_AUTO_REFRESHED_THIS_LAUNCH,
  TOC_PENDING_COUNT,
  COVER_CACHE_VERSION,
];
