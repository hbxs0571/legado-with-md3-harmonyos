/**
 * 由上游 `app/src/main/java/io/legado/app/constant/EventBus.kt`（44 行）逐条转换。
 *
 * ## 上游是什么
 * 一个纯常量对象，把跨模块的通知通道名集中成 38 个 `const val`。分两类用法：
 * - 老通道 LiveEventBus（经 `utils/EventBusExtensions.kt` 的 `postEvent` / `observeEvent`），
 *   上游 76 处发布、约 30 处订阅，承载音频播放、朗读、导出、书源检测等高频事件；
 * - 新通道 FlowEventBus（`utils/eventBus/FlowEventBus.kt`），只有 5 处发布，承载
 *   「整个书架目录要重刷」「Web 服务地址变了」这类低频全局事件。
 *
 * ## 本地为什么这样落
 * 上游的 `const val` 在本文件里原样保留为 `const`，**字符串值与上游逐字相同**——
 * 这些值是通道标识，不是可自由改写的内部名字；改一个就会让发布方和订阅方对不上。
 * 通道机制见 `help/event/EventBus.ets`，事件载荷见 `help/event/EventMessage.ets`。
 *
 * ## 上游没有的东西，这里也不加
 * 上游 `EventBus` 里没有的 tag，本文件不补；确实需要新通道时先确认上游有对应常量。
 */

export const MEDIA_BUTTON: string = 'mediaButton';
export const UP_BOOKSHELF: string = 'upBookToc';
export const BOOKSHELF_REFRESH: string = 'bookshelfRefresh';
export const ALOUD_STATE: string = 'aloud_state';
export const TTS_PROGRESS: string = 'ttsStart';
export const AUDIO_DS: string = 'audioDs';
export const READ_ALOUD_DS: string = 'readAloudDs';
export const BATTERY_CHANGED: string = 'batteryChanged';
export const TIME_CHANGED: string = 'timeChanged';
export const AUDIO_SUB_TITLE: string = 'audioSubTitle';
export const AUDIO_STATE: string = 'audioState';
export const AUDIO_PROGRESS: string = 'audioProgress';
export const AUDIO_BUFFER_PROGRESS: string = 'audioBufferProgress';
export const AUDIO_SIZE: string = 'audioSize';
export const AUDIO_SPEED: string = 'audioSpeed';
export const NOTIFY_MAIN: string = 'notifyMain';
export const WEB_SERVICE: string = 'webService';
export const UP_DOWNLOAD: string = 'upDownload';
export const UP_DOWNLOAD_STATE: string = 'upDownloadState';
export const SAVE_CONTENT: string = 'saveContent';
export const CHECK_SOURCE: string = 'checkSource';
export const CHECK_SOURCE_DONE: string = 'checkSourceDone';
export const TIP_COLOR: string = 'tipColor';
export const SOURCE_CHANGED: string = 'sourceChanged';
export const SEARCH_RESULT: string = 'searchResult';
export const UPDATE_READ_ACTION_BAR: string = 'updateReadActionBar';
export const UP_SEEK_BAR: string = 'upSeekBar';
export const READ_ALOUD_PLAY: string = 'readAloudPlay';
export const EXPORT_BOOK: string = 'exportBook';
export const UP_MANGA_CONFIG: string = 'upMangaConfig';
export const PLAY_MODE_CHANGED: string = 'playModeChanged';
export const REFRESH_BOOK_INFO: string = 'refreshBookInfo';
export const REFRESH_BOOK_TOC: string = 'refreshBookToc';
export const REFRESH_BOOK_CONTENT: string = 'refreshBookContent';
export const UP_TOC: string = 'upToc';
export const UP_ALL_BOOK_TOC: string = 'upAllBookToc';
/**
 * 局域网请求被本地网络保护拦下，宿主应申请本地网络权限。
 *
 * ## 上游是什么
 * Android 17（API 37）起强制「本地网络保护」：未授权应用的局域网流量在系统网络栈层被阻断，
 * 表现只是超时/连接被拒。`help/http/LocalNetworkBlockedNotifier.kt` 在网络层兜底识别
 * （`help/http/OkHttpExceptionInterceptor.kt:17` 在 `catch (IOException)` 里调
 * `onRequestFailed(request.url.host, e)`），置标记 + 发本事件；宿主
 * `ui/main/MainActivity.kt:402` 收到后 `requestLocalNetworkPermissionIfBlocked()`
 * （`:455-463`：`consumePermissionRequest()` 为真且未授权才 `launch(ACCESS_LOCAL_NETWORK)`）。
 * 判定条件是 `shouldReport(host, error, permissionGranted)`：未授权 + host 属局域网
 * （`help/LocalNetworkAccess.kt:63 isLocalNetworkHost()`：`.local`、RFC1918、169.254/16、
 * 100.64/10、IPv6 ULA 与链路本地）+ 错误是 `SocketTimeoutException`/`ConnectException`。
 *
 * ## 本地为什么没有收发点
 * **平台没有这个能力，不是没实现**：
 * 1. 鸿蒙权限表里没有「本地网络」这一类权限——`PermissionDefinitions.json`（881 条）
 *    逐条查过，不存在 Android `ACCESS_LOCAL_NETWORK` 的对应物；
 * 2. 鸿蒙的 `ohos.permission.INTERNET` 是 `availableLevel = normal`、
 *    `grantMode = system_grant`，装包即授予，且不对目标地址做私网/公网区分，
 *    因此不存在「访问局域网需要额外授权」这条链路；
 * 3. 没有这条链路，就不会有「局域网请求被系统拦下」这个状态，
 *    `LOCAL_NETWORK_PERMISSION_REQUIRED` 的发送条件在本地恒为假。
 *
 * 常量保留（值不变）是为了与上游 tag 表逐条对齐、便于将来平台引入同类保护时直接接上；
 * 按 `docs/CODE-CONVENTIONS.md` 第十节口径，这属于「当前平台无法适配」一类，
 * 不伪造发送点与接收点。
 */
export const LOCAL_NETWORK_PERMISSION_REQUIRED: string = 'localNetworkPermissionRequired';

/** 全部 tag，供测试与调试面板枚举；顺序与上游声明顺序一致。 */
export const EVENT_BUS_TAGS: string[] = [
  MEDIA_BUTTON,
  UP_BOOKSHELF,
  BOOKSHELF_REFRESH,
  ALOUD_STATE,
  TTS_PROGRESS,
  AUDIO_DS,
  READ_ALOUD_DS,
  BATTERY_CHANGED,
  TIME_CHANGED,
  AUDIO_SUB_TITLE,
  AUDIO_STATE,
  AUDIO_PROGRESS,
  AUDIO_BUFFER_PROGRESS,
  AUDIO_SIZE,
  AUDIO_SPEED,
  NOTIFY_MAIN,
  WEB_SERVICE,
  UP_DOWNLOAD,
  UP_DOWNLOAD_STATE,
  SAVE_CONTENT,
  CHECK_SOURCE,
  CHECK_SOURCE_DONE,
  TIP_COLOR,
  SOURCE_CHANGED,
  SEARCH_RESULT,
  UPDATE_READ_ACTION_BAR,
  UP_SEEK_BAR,
  READ_ALOUD_PLAY,
  EXPORT_BOOK,
  UP_MANGA_CONFIG,
  PLAY_MODE_CHANGED,
  REFRESH_BOOK_INFO,
  REFRESH_BOOK_TOC,
  REFRESH_BOOK_CONTENT,
  UP_TOC,
  UP_ALL_BOOK_TOC,
  LOCAL_NETWORK_PERMISSION_REQUIRED,
];
