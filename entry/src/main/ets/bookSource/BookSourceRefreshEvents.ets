// 书源脚本「让宿主重载」动作的翻译层。
//
// 上游 `ui/login/SourceLoginJsExtensions.kt:61/65/69` 有三个 JS 桥方法：
//   refreshBookInfo() -> postEvent(EventBus.REFRESH_BOOK_INFO, true)
//   refreshBookToc()  -> postEvent(EventBus.REFRESH_BOOK_TOC, true)
//   refreshContent()  -> postEvent(EventBus.REFRESH_BOOK_CONTENT, true)
// 接收方分别是书详情页（`BookInfoViewModel.kt:194/201`）与阅读页（`ReadBookViewModel.kt:1873`）。
//
// `SourceLoginJsExtensions` 在上游不只登录页用——`SourceCallBack.kt:60`、
// `BookInfoRouteScreen.kt:322`、`ReadBookController.kt:1992`、`ExploreKindUiUseCase.kt:71`
// 都把它当脚本的 `java` 对象注入，所以任何一段书源 JS 都能触发这三个动作。
//
// 本地脚本跑在 WebView 里发不了 EventBus，引擎把动作置成标志位随结果回传
// （`StageWebRuntimeResult.refreshBookInfoRequested` 等），宿主在读结果的地方调用本函数补发。
// 三个执行点都要调：登录协调器、书源自定义按钮回调、简介脚本。
import { StageWebRuntimeResult } from '@legado/sourceengine';
import { EventBus } from '../help/event/EventBusChannel';
import { REFRESH_BOOK_CONTENT, REFRESH_BOOK_INFO, REFRESH_BOOK_TOC } from '../constant/EventBus';

/** 把一次脚本执行结果里的三个「重载」标志翻成 EventBus 事件（没有标志就什么都不发）。 */
export function postBookSourceRefreshEvents(result: StageWebRuntimeResult): void {
  if ((result.refreshBookInfoRequested || '') === 'true') {
    EventBus.post(REFRESH_BOOK_INFO, true);
  }
  if ((result.refreshBookTocRequested || '') === 'true') {
    EventBus.post(REFRESH_BOOK_TOC, true);
  }
  if ((result.refreshContentRequested || '') === 'true') {
    EventBus.post(REFRESH_BOOK_CONTENT, true);
  }
}
