/**
 * RSS 阅读页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/rss/read/ReadRssViewModel.kt`（392 行，全文）：
 * - `ReadRssArgs`（上游 :37-43）：标题 / 源地址 / 文章链接 / 直开地址 / 是否起始页；
 * - `ReadRssSettings`（上游 :50-53）：showStatusBar / userAgent；
 * - 四条 StateFlow（上游 :79-89）：contentState / urlState / isSpeakingState / rssStarState，
 *   对应本地 `content` / `directUrl`(+`loadedDirectly`) / `isSpeaking` / `starred`；
 * - 上游公开动作（initData/refresh/addFavorite/updateFavorite/delFavorite/saveImage/
 *   readAloud/stopReadAloud/updateRssSourceRedirectPolicy）→ 本地 Intent 九支。
 *
 * ## 分工（对齐上游 VM / Screen 的边界）
 * `webProgress` / 菜单开关 / 重定向对话框 / 日志文本等是 Screen 的 `remember` 瞬态，
 * 上游本就不在 VM；本地同样留在页面，不进 UiState，避免 state 整体替换时把 WebView
 * 进度与弹层开关重置。VM 只管业务状态。
 *
 * ## 本地适配
 * 1. **sealed → `kind` 判别**：ArkTS 无密封类，Intent 用单接口 + 判别字段表达
 *    （同 `ReadRecordContract.ets` 范式）。
 * 2. **Effect 带已格式化文案 / Finish 回调**：上游 `toastOnUi(...)` 与 `refresh(finish)`，
 *    本地 `Toast` 文案直接放 `message`，`finish()` 用 `Finish` effect 让页面关页。
 * 3. **`AnalyzeUrl` → `directUrl` 字符串**：上游 `_urlState: StateFlow<AnalyzeUrl?>`，
 *    本地直载只需 URL，`directUrl` 非空 + `loadedDirectly` 表达同一状态。
 * 4. **`rssSource`/`rules`/`pageTitle` 进 state**：上游是 VM 的普通 var（Screen 直接读），
 *    本地为让页面「只渲染 state」随快照推送（架构差异导致的必要新增）。
 */

import { RssArticle } from '../../model/RssArticle';
import { RssSourceRules, emptyRssSourceRules } from '../../bookSource/RssSourceRules';
import { RssRedirectPolicy } from '../../bookSource/RssRedirectPolicy';

/** 上游 `ReadRssArgs`（ReadRssViewModel.kt:37-43）。 */
export interface ReadRssArgs {
  title: string;
  origin: string;
  link: string;
  openUrl: string;
  startPage: boolean;
}

/** 上游 `ReadRssSettings`（ReadRssViewModel.kt:50-53）。 */
export interface ReadRssSettings {
  showStatusBar: boolean;
  userAgent: string;
}

/** 上游 `shouldPreserveRssArticleOnRefresh`（ReadRssViewModel.kt:45-48），逐字照搬。 */
export function shouldPreserveRssArticleOnRefresh(ruleDescription: string, ruleContent: string): boolean {
  return ruleContent.length === 0 || ruleDescription.length > 0;
}

/**
 * VM 拥有的业务状态。上游四条 StateFlow + VM 的 var 字段合并。
 * 整体替换、不就地改，保证 ArkUI 渲染边界感知。
 */
export interface ReadRssUiState {
  /** 上游 `contentState`（:79-80），内联 HTML 正文。 */
  content: string;
  /** 上游 `urlState`（:82-83）非空即直载，本地用 loadedDirectly + directUrl 表达。 */
  loadedDirectly: boolean;
  directUrl: string;
  /** 上游 `isSpeakingState`（:85-86）。 */
  isSpeaking: boolean;
  /** 上游 `rssStarState`（:88-89）非空即已收藏。 */
  starred: boolean;
  article: RssArticle | undefined;
  rules: RssSourceRules;
  pageTitle: string;
  redirectPolicy: RssRedirectPolicy;
  loadError: string;
  settings: ReadRssSettings;
}

/** 初始状态。 */
export function emptyReadRssUiState(): ReadRssUiState {
  return {
    content: '',
    loadedDirectly: false,
    directUrl: '',
    isSpeaking: false,
    starred: false,
    article: undefined,
    rules: emptyRssSourceRules(),
    pageTitle: '',
    redirectPolicy: 'ALLOW_ALL',
    loadError: '',
    settings: { showStatusBar: true, userAgent: '' }
  };
}

/** 上游公开动作映射的九支 Intent。 */
export type ReadRssIntentKind =
  'Init' | 'Refresh' | 'AddFavorite' | 'UpdateFavorite' | 'DelFavorite' |
  'ReadAloud' | 'StopReadAloud' | 'UpdateRedirectPolicy' | 'SaveImage' | 'OpenUrl';

/**
 * 单一 intent 结构 + `kind` 判别。
 * 槽位分工：textValue（标题或朗读文本）、groupValue、webPicValue、policyValue、argsValue。
 */
export interface ReadRssIntent {
  kind: ReadRssIntentKind;
  textValue: string;
  groupValue: string;
  webPicValue: string;
  policyValue: RssRedirectPolicy;
  argsValue: ReadRssArgs | undefined;
}

function readRssIntent(kind: ReadRssIntentKind): ReadRssIntent {
  return {
    kind: kind,
    textValue: '',
    groupValue: '',
    webPicValue: '',
    policyValue: 'ALLOW_ALL',
    argsValue: undefined
  };
}

export function readRssIntentInit(args: ReadRssArgs): ReadRssIntent {
  const intent = readRssIntent('Init');
  intent.argsValue = args;
  return intent;
}
export function readRssIntentRefresh(): ReadRssIntent { return readRssIntent('Refresh'); }
export function readRssIntentAddFavorite(): ReadRssIntent { return readRssIntent('AddFavorite'); }
export function readRssIntentUpdateFavorite(title: string, group: string): ReadRssIntent {
  const intent = readRssIntent('UpdateFavorite');
  intent.textValue = title;
  intent.groupValue = group;
  return intent;
}
export function readRssIntentDelFavorite(): ReadRssIntent { return readRssIntent('DelFavorite'); }
export function readRssIntentReadAloud(text: string): ReadRssIntent {
  const intent = readRssIntent('ReadAloud');
  intent.textValue = text;
  return intent;
}
export function readRssIntentStopReadAloud(): ReadRssIntent { return readRssIntent('StopReadAloud'); }
export function readRssIntentUpdateRedirectPolicy(policy: RssRedirectPolicy): ReadRssIntent {
  const intent = readRssIntent('UpdateRedirectPolicy');
  intent.policyValue = policy;
  return intent;
}
export function readRssIntentSaveImage(webPic: string): ReadRssIntent {
  const intent = readRssIntent('SaveImage');
  intent.webPicValue = webPic;
  return intent;
}
/** JS 桥 rss/login 分支的直载导航（对齐上游 `_urlState` 赋值）。 */
export function readRssIntentOpenUrl(url: string): ReadRssIntent {
  const intent = readRssIntent('OpenUrl');
  intent.textValue = url;
  return intent;
}

/** Effect：上游 `toastOnUi` / `finish()` / `saveImage` 结果，统一为带文案的副作用。 */
export type ReadRssEffectKind = 'Toast' | 'Finish';

export interface ReadRssEffect {
  kind: ReadRssEffectKind;
  message: string;
}

export function readRssEffectToast(message: string): ReadRssEffect {
  return { kind: 'Toast', message: message };
}

export function readRssEffectFinish(): ReadRssEffect {
  return { kind: 'Finish', message: '' };
}
