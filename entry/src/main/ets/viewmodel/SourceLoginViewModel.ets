// 书源登录页状态容器。
//
// 逐项对齐上游 `ui/login/SourceLoginViewModel.kt`（363 行）：
//   - `initialize` 幂等（`if (source != null || !loading) return`），拉源 → 取三载体 → 取请求头 →
//     算入口 URL → 决定 Form/Web 模式；失败发 `ShowMessage` + `Finish`；
//   - 表单模式 `buildForm()` 把 `loginUi`（`@js:` / `<js>` / 原样 JSON）解析成行，
//     `select` / `toggle` 行在值为空时自动填默认值并置 `hasChanges = true`；
//   - `resolveTitle` 三种写法（裸名 / 带引号的字面量 / JS 求值）与上游一致；
//   - `runRowAction` 绝对 URL 走外跳，其余在登录脚本上下文里求值；
//   - `confirm` Web 模式只置 `checkingCookie = true`（真正的判定在 `WebPageFinished` 里做），
//     Form 模式写 loginInfo → 跑 `login()` → 成功 `ShowMessage('成功')` + `Finish`，
//     失败 `ShowMessage('登录出错\n…')` **不发 Finish**；
//   - `Back` 走 `finish(saveDraft = true)`：有改动且没提交过就落库，然后 `Finish`。
//
// 五类源（书源 / RSS / HTTP 朗读 / 正在读的书 / 有声书）由 `SourceLoginSourceResolver` 统一投影成
// 引擎 `BookSource`，登录逻辑只有一套——与上游 `BaseSource` 多态分工等价。
//
// 三处平台适配，都在文件内注明：
//   1. 上游 `evalJS` 绑定的 `java` / `result` / `book` / `chapter` / `isLongClick` 五个变量，
//      本地引擎的脚本作用域里 `book` / `chapter` 由 `StageWebRuntimeRequest` 承载，
//      `result` 用 `java.getLoginInfoMap()` 表达，`isLongClick` 本地引擎没有对应绑定，
//      以 `java` 侧读不到为准（登录脚本里极少用）。
//   2. 上游 `SourceLoginJsExtensions` 的 `upUiData` / `reUiView` 回调（登录脚本调 `java.upUiData(...)`
//      反推表单）本地引擎没有宿主回调通道，改为「提交后重建表单」——用户在网页里登录完成后
//      点确认，`WebPageFinished` 判定成功即结束。
//   3. 上游 `CookieManager.getCookie(url)` 换成引擎 `CookieStore.forSource(key).getCookie(url)`。
import { Context } from '@kit.AbilityKit';
import { url } from '@kit.ArkTS';
import {
  BookSource as EngineBookSource,
  BookSourceHeaderRuntime,
  BookSourceScriptRunner,
  BookSourceStageWebRuntime,
  CookieStore,
  SourceRuntimeStage,
  StageWebRuntimeRequest
} from '@legado/sourceengine';
import { Book, BookChapter } from '../model/Book';
import { AudioPlay } from '../model/AudioPlay';
import {
  LoginRowLayoutUi,
  LoginRowUi,
  SourceLoginEffect,
  SourceLoginIntent,
  SourceLoginMode,
  SourceLoginSheet,
  SourceLoginType,
  SourceLoginUiState,
  emptySourceLoginUiState,
  loginRowLayoutUiDefault,
  loginRowUiButton,
  loginRowUiSelect,
  loginRowUiText,
  loginRowUiToggle,
  sourceLoginEffectCopyText,
  sourceLoginEffectFinish,
  sourceLoginEffectOpenExternalUrl,
  sourceLoginEffectShowMessage,
  sourceLoginSheetForm,
  sourceLoginSheetLog,
  sourceLoginSheetLoginHeader
} from '../domain/contract/SourceLoginContract';
import { ResolvedLoginSource, SourceLoginSourceResolver } from '../bookSource/SourceLoginSourceResolver';
import { CacheManager } from '../data/repository/CacheManager';
import { HttpTtsLoginStore } from '../readaloud/HttpTtsLoginStore';
import { AppLog } from '../lib/AppLog';
import { appContainer } from '../di/AppContainer';
import { postBookSourceRefreshEvents } from '../bookSource/BookSourceRefreshEvents';
import { Strings } from '../lib/Strings';

/** `loginUi` 解析出来的原始行（上游 `RowUi`）。 */
interface RawLoginRow {
  name: string;
  type: string;
  action: string;
  viewName: string;
  default: string;
  chars: string[];
  style: Record<string, Object> | undefined;
}

/** 可变界面状态实现，字段与契约接口逐项对应。 */
export class SourceLoginUiStateModel implements SourceLoginUiState {
  loading: boolean = true;
  title: string = '';
  mode: SourceLoginMode = SourceLoginMode.Form;
  rows: LoginRowUi[] = [];
  values: Map<string, string> = new Map<string, string>();
  // 契约里这两项是「类型含 undefined 的必需字段」，不是可选属性。
  webUrl: string | undefined = undefined;
  headers: Map<string, string> = new Map<string, string>();
  webProgress: number = 0;
  checkingCookie: boolean = false;
  activeSheet: SourceLoginSheet | undefined = undefined;

  constructor(state?: SourceLoginUiState) {
    if (state !== undefined) {
      this.loading = state.loading;
      this.title = state.title;
      this.mode = state.mode;
      this.rows = SourceLoginUiStateModel.copyRows(state.rows);
      this.values = new Map<string, string>(state.values);
      this.webUrl = state.webUrl;
      this.headers = new Map<string, string>(state.headers);
      this.webProgress = state.webProgress;
      this.checkingCookie = state.checkingCookie;
      this.activeSheet = state.activeSheet === undefined ? undefined : {
        kind: state.activeSheet.kind, content: state.activeSheet.content
      };
    }
  }

  clone(): SourceLoginUiStateModel {
    return new SourceLoginUiStateModel(this);
  }

  static copyRows(rows: LoginRowUi[]): LoginRowUi[] {
    return rows.map((row: LoginRowUi): LoginRowUi => {
      return {
        kind: row.kind, key: row.key, title: row.title, action: row.action,
        layout: {
          flexGrow: row.layout.flexGrow, basisPercent: row.layout.basisPercent,
          wrapBefore: row.layout.wrapBefore, justify: row.layout.justify
        },
        password: row.password, options: row.options.slice(), valueOnStart: row.valueOnStart
      };
    });
  }
}

export class SourceLoginViewModel {
  private state: SourceLoginUiStateModel = new SourceLoginUiStateModel(emptySourceLoginUiState());
  private stateSink: ((state: SourceLoginUiState) => void) | undefined = undefined;
  private effectSink: ((effect: SourceLoginEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  /** 当前解析出的登录源；`undefined` = 还没解析成功（对齐上游 `source: BaseSource?`）。 */
  private source: ResolvedLoginSource | undefined = undefined;
  /** 上游 `loginInfo`：表单值 + 脚本写回。 */
  private loginInfo: Map<string, string> = new Map<string, string>();
  /** 上游 `hasChanges`：用户是否改过表单（决定 Back 时要不要落库）。 */
  private hasChanges: boolean = false;
  /** 上游 `submitted`：是否已经提交成功过（成功过就不再拿草稿覆盖库里的值）。 */
  private submitted: boolean = false;
  /** 上游 `rows`：解析出来的原始行（保留 action / style / chars 供动作与重建用）。 */
  private rawRows: RawLoginRow[] = [];
  /** `Initialize` 的入参，`refreshFromSource` 重建时要用。 */
  private requestType: SourceLoginType = SourceLoginType.BookSource;
  private requestSourceKey: string = '';
  private requestBookUrl: string = '';
  /** 「正在读的书与章」，由调用方经 `setReadingBook` 注入（见该方法注释）。 */
  private readingBookValue: Book | undefined = undefined;
  private readingChapterValue: BookChapter | undefined = undefined;

  bindStateSink(sink: (state: SourceLoginUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: SourceLoginEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): SourceLoginUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  onIntent(intent: SourceLoginIntent): void {
    if (this.disposed) { return; }
    switch (intent.kind) {
      case 'Initialize':
        this.requestType = intent.type;
        this.requestSourceKey = intent.sourceKey ?? '';
        this.requestBookUrl = intent.bookUrl ?? '';
        this.initialize(this.requestType, this.requestSourceKey, this.requestBookUrl);
        return;
      case 'ValueChanged':
        this.hasChanges = true;
        this.loginInfo.set(intent.textValue, intent.secondText);
        this.mutate((state: SourceLoginUiStateModel): void => {
          state.values.set(intent.textValue, intent.secondText);
        });
        return;
      case 'ValueCommitted':
        this.runRowAction(intent.textValue, false);
        return;
      case 'RunAction':
        this.runRowAction(intent.textValue, intent.boolValue);
        return;
      case 'WebProgressChanged':
        this.mutate((state: SourceLoginUiStateModel): void => {
          state.webProgress = intent.numberValue;
        });
        return;
      case 'WebPageStarted':
        this.saveCookie(intent.textValue);
        return;
      case 'WebPageFinished':
        this.saveCookie(intent.textValue);
        if (this.state.checkingCookie) {
          // 上游 `if (checkingCookie) _effects.tryEmit(Finish)`：网页模式下点过确认、
          // 且这一页加载完成，才算登录流程结束。
          this.emit(sourceLoginEffectFinish());
        }
        return;
      case 'Confirm':
        this.confirm();
        return;
      case 'ShowLoginHeader':
        this.showLoginHeader();
        return;
      case 'DeleteLoginHeader':
        this.deleteLoginHeader();
        return;
      case 'ShowLog':
        this.mutate((state: SourceLoginUiStateModel): void => {
          state.activeSheet = sourceLoginSheetLog();
        });
        return;
      case 'CopyLoginHeader':
        this.emit(sourceLoginEffectCopyText(intent.textValue));
        return;
      case 'DismissSheet':
        this.mutate((state: SourceLoginUiStateModel): void => {
          // 上游 `activeSheet = if (mode == Form) SourceLoginSheet.Form else null`
          state.activeSheet = state.mode === SourceLoginMode.Form ? sourceLoginSheetForm() : undefined;
        });
        return;
      case 'Back':
        this.finish(true);
        return;
      default:
        return;
    }
  }

  /**
   * 上游 `initialize(intent)`：幂等；解析源 → 三载体 → 请求头 → 入口 URL → 模式。
   */
  private initialize(type: SourceLoginType, sourceKey: string, bookUrl: string): void {
    if (this.source !== undefined || !this.state.loading) { return; }
    this.enqueue(async (): Promise<void> => {
      await this.loadSource(type, sourceKey, bookUrl);
    });
  }

  private async loadSource(type: SourceLoginType, sourceKey: string, bookUrl: string): Promise<void> {
    const context = this.context();
    if (context === undefined) { return; }
    let resolved: ResolvedLoginSource | undefined = undefined;
    try {
      const variableOf = (key: string): string => {
        // 同步签名：三载体在解析阶段只用于引擎外壳的 `variable` 初值，
        // 真正的持久化值由 `execute()` 开头用 `BookSourceRuntimePersistenceImpl` 覆盖，
        // 所以这里给空串不会影响登录结果（书源侧）。
        void key;
        return '';
      };
      resolved = SourceLoginSourceResolver.resolve(
        type, sourceKey, bookUrl,
        appContainer().bookSource.getAll(),
        appContainer().rssSource.getAll(),
        appContainer().httpTts.getAll(),
        this.currentReadingBook(), this.currentAudioBook(),
        this.currentReadingChapter(), this.currentAudioChapter(),
        variableOf);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`登录 UI 初始化失败\n${message}`, error instanceof Error ? error : undefined);
      this.failInit(message);
      return;
    }
    if (resolved === undefined) {
      AppLog.put('登录 UI 初始化失败\n源不存在');
      this.failInit('登录源不存在');
      return;
    }
    this.source = resolved;
    // 三载体：登录信息从缓存读（上游 `getLoginInfoMap()`）。
    const storedInfo = await CacheManager.getLoginInfo(context, resolved.key);
    this.loginInfo = SourceLoginViewModel.parseLoginInfo(storedInfo);
    // 请求头：上游 `getHeaderMap(userAgent, true)`。引擎侧 `BookSourceHeaderRuntime.resolve`
    // 会跑 header 规则并叠登录头，这里直接调它，避免另写一份规则求值。
    let headers: Map<string, string> = new Map<string, string>();
    try {
      const userAgent = appContainer().downloadCacheSettings.current().userAgent ?? '';
      const engine = resolved.engine;
      if ((engine.header || '').trim().length > 0) {
        // 引擎 `resolve` 内部已按 TTL 缓存；UA 由调用方在解析后补，避免与上游「无 UA 才补」冲突。
        const resolvedHeaders = await SourceLoginViewModel.resolveHeaders(engine);
        headers = new Map<string, string>(Object.entries(resolvedHeaders));
      }
      if (!headers.has('User-Agent') && !headers.has('user-agent')) {
        headers.set('User-Agent', userAgent);
      }
    } catch (error) {
      AppLog.put(`登录头解析失败\n${error instanceof Error ? error.message : String(error)}`);
      headers = new Map<string, string>();
    }
    // 入口 URL：上游 `NetworkUtils.getAbsoluteURL(getKey(), loginUrl)`。
    const webUrl = SourceLoginViewModel.absoluteUrl(resolved.key, resolved.loginUrl);
    const isWeb = resolved.loginUi.trim().length === 0;
    const title = `登录 ${resolved.tag}`;
    this.mutate((state: SourceLoginUiStateModel): void => {
      state.loading = false;
      state.title = title;
      state.mode = isWeb ? SourceLoginMode.Web : SourceLoginMode.Form;
      state.webUrl = isWeb ? webUrl : undefined;
      state.headers = new Map<string, string>(headers);
      state.values = new Map<string, string>(this.loginInfo);
      state.activeSheet = isWeb ? undefined : sourceLoginSheetForm();
    });
    if (!isWeb) {
      await this.buildForm();
    }
  }

  /**
   * 上游 `buildForm()`：解析 `loginUi`（`@js:` / `<js>` / 原样 JSON），逐行解析标题与默认值。
   */
  private async buildForm(): Promise<void> {
    const source = this.source;
    if (source === undefined) { return; }
    const json = await this.loginUiJson(source);
    let raw: RawLoginRow[] = [];
    try {
      raw = SourceLoginViewModel.parseRows(json);
    } catch (error) {
      AppLog.put(`${source.tag} loginUi parse error`,
        error instanceof Error ? error : undefined);
      raw = [];
    }
    this.rawRows = raw;
    const rows: LoginRowUi[] = [];
    for (const row of raw) {
      const title = await this.resolveTitle(row);
      const options = row.chars.slice();
      const current = this.loginInfo.get(row.name);
      if ((row.type === 'select' || row.type === 'toggle') &&
        (current === undefined || current.length === 0)) {
        // 上游：`loginInfo[row.name] = row.default ?: options.firstOrNull().orEmpty(); hasChanges = true`
        const fallback = row.default.length > 0 ? row.default : (options.length > 0 ? options[0] : '');
        this.loginInfo.set(row.name, fallback);
        this.hasChanges = true;
      }
      rows.push(SourceLoginViewModel.toRowUi(row, title));
    }
    this.mutate((state: SourceLoginUiStateModel): void => {
      state.rows = rows;
      state.values = new Map<string, string>(this.loginInfo);
    });
  }

  /**
   * 取 `loginUi` 的 JSON 文本：`@js:` / `<js>` 先求值，其余原样。
   * 上游在 `buildForm()` 里同步调 `evaluate()`；本地脚本求值必须走引擎运行时，所以是异步的。
   */
  private async loginUiJson(source: ResolvedLoginSource): Promise<string> {
    const raw = source.loginUi.trim();
    if (raw.length === 0) { return ''; }
    if (/^\s*@?js:/i.test(raw)) {
      return await this.evaluate(source, raw.replace(/^\s*@?js:\s*/i, ''));
    }
    if (/^\s*<js>/i.test(raw)) {
      const end = raw.lastIndexOf('<');
      const body = end > 4 ? raw.substring(4, end) : raw.substring(4);
      return await this.evaluate(source, body);
    }
    return raw;
  }

  /**
   * 上游 `evaluate(script)`：在登录脚本上下文里求值，失败记日志返回空串。
   *
   * 注入变量对照上游 `evalJS("$loginJs\n$script") { put("result", loginInfo); put("book", book);
   * put("chapter", chapter) }`：`result` 由 `java.getLoginInfoMap()` 提供，`book` / `chapter`
   * 由 `StageWebRuntimeRequest` 承载。
   */
  private async evaluate(source: ResolvedLoginSource, script: string): Promise<string> {
    const req = new StageWebRuntimeRequest();
    req.source = source.engine;
    req.code = `${source.loginJs}\nvar result=java.getLoginInfoMap();\n${script}`;
    req.stage = SourceRuntimeStage.LOGIN;
    req.baseUrl = BookSourceScriptRunner.selectedBaseUrl(source.engine);
    req.ownerId = `login-viewname:${source.key}`;
    if (source.book !== undefined) {
      req.book = SourceLoginSourceResolver.engineBookOf(source.book);
    }
    if (source.chapter !== undefined) {
      req.chapter = SourceLoginSourceResolver.engineChapterOf(source.chapter);
    }
    try {
      const result = await BookSourceStageWebRuntime.get().execute(req);
      if ((result.errorMessage || '').length > 0) {
        AppLog.put(`${source.tag} loginUi err:${result.errorMessage}`);
        return '';
      }
      return result.value || '';
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`${source.tag} loginUi err:${message}`, error instanceof Error ? error : undefined);
      return '';
    }
  }

  /**
   * 上游 `resolveTitle(row)`：`viewName` 空 → `name`；长度 3..19 且首尾单引号 → 去引号；
   * 否则求值，空则回落 `name`。
   */
  private async resolveTitle(row: RawLoginRow): Promise<string> {
    const source = this.source;
    const viewName = row.viewName;
    if (viewName.length === 0 || source === undefined) { return row.name; }
    if (viewName.length >= 3 && viewName.length <= 19 &&
      viewName.startsWith("'") && viewName.endsWith("'")) {
      return viewName.substring(1, viewName.length - 1);
    }
    const evaluated = await this.evaluate(source, viewName);
    return evaluated.length > 0 ? evaluated : row.name;
  }

  /**
   * 上游 `runRowAction(key, longClick)`：绝对 URL 外跳，其余在登录上下文里执行 action。
   */
  private runRowAction(key: string, longClick: boolean): void {
    const row = this.rawRows.find((r: RawLoginRow): boolean => r.name === key);
    if (row === undefined) { return; }
    const action = row.action;
    if (action.trim().length === 0) { return; }
    if (/^https?:\/\//i.test(action.trim())) {
      this.emit(sourceLoginEffectOpenExternalUrl(action.trim()));
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const source = this.source;
      if (source === undefined) { return; }
      const req = new StageWebRuntimeRequest();
      req.source = source.engine;
      // 上游：`evalJS("$loginJs\n$action") { put("java", jsExtensions); put("result", loginInfo);
      // put("book", book); put("chapter", chapter); put("isLongClick", longClick) }`。
      // `isLongClick` 本地引擎没有该绑定，脚本里读不到（登录脚本几乎不用），按上游语义退化为不注入。
      req.code = `${source.loginJs}\n${action}`;
      req.stage = SourceRuntimeStage.LOGIN;
      req.baseUrl = BookSourceScriptRunner.selectedBaseUrl(source.engine);
      req.ownerId = `login-action:${source.key}`;
      if (source.book !== undefined) {
        req.book = SourceLoginSourceResolver.engineBookOf(source.book);
      }
      if (source.chapter !== undefined) {
        req.chapter = SourceLoginSourceResolver.engineChapterOf(source.chapter);
      }
      try {
        const result = await BookSourceStageWebRuntime.get().execute(req);
        postBookSourceRefreshEvents(result);
        const message = result.errorMessage || result.value || result.toastMessage || '';
        if (result.errorMessage.length > 0) {
          AppLog.put(`LoginUI Button ${key} JavaScript error`, undefined);
          this.emit(sourceLoginEffectShowMessage(result.errorMessage));
        } else if (message.length > 0) {
          this.emit(sourceLoginEffectShowMessage(message));
        }
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`LoginUI Button ${key} JavaScript error`, error instanceof Error ? error : undefined);
        this.emit(sourceLoginEffectShowMessage(message));
      }
    });
  }

  /**
   * 上游 `confirm()`：
   *   Web → 只置 `checkingCookie = true`（真正判定在 `WebPageFinished`）；
   *   Form → 写 loginInfo → 跑 `login()` → 成功 `ShowMessage('成功')` + `Finish`，
   *          失败 `ShowMessage('登录出错\n…')` **不发 Finish**。
   */
  private confirm(): void {
    if (this.state.mode === SourceLoginMode.Web) {
      this.mutate((state: SourceLoginUiStateModel): void => {
        state.checkingCookie = true;
      });
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const source = this.source;
      const context = this.context();
      if (source === undefined || context === undefined) { return; }
      try {
        if (this.loginInfo.size === 0) {
          await CacheManager.removeLoginInfo(context, source.key);
        } else {
          const infoJson = SourceLoginViewModel.stringifyLoginInfo(this.loginInfo);
          await CacheManager.putLoginInfo(context, source.key, infoJson);
          source.engine.loginInfo = infoJson;
        }
        // 上游：`val loginJs = getLoginJs() ?: return@launch`——没有登录脚本就直接算成功。
        if (source.loginJs.length === 0) {
          this.submitted = true;
          this.emit(sourceLoginEffectShowMessage(Strings.get('success')));
          this.emit(sourceLoginEffectFinish());
          return;
        }
        const req = new StageWebRuntimeRequest();
        req.source = source.engine;
        // 上游 `if (typeof login=='function'){ login.apply(this); } else { throw('Function login not implements!!!') }`
        req.code = `${source.loginJs}\nif(typeof login=='function'){login.apply(this)}` +
          `else{throw new Error('Function login not implements!!!')}`;
        req.stage = SourceRuntimeStage.LOGIN;
        req.baseUrl = BookSourceScriptRunner.selectedBaseUrl(source.engine);
        req.ownerId = `login:${source.key}`;
        if (source.book !== undefined) {
          req.book = SourceLoginSourceResolver.engineBookOf(source.book);
        }
        if (source.chapter !== undefined) {
          req.chapter = SourceLoginSourceResolver.engineChapterOf(source.chapter);
        }
        const result = await BookSourceStageWebRuntime.get().execute(req);
        postBookSourceRefreshEvents(result);
        // 三载体回写：书源走 CacheManager（引擎 execute 内部已回写），TTS 走 HttpTtsLoginStore。
        await this.persistRuntime(source, req);
        if (result.errorMessage.length > 0) {
          AppLog.put(`登录出错\n${result.errorMessage}`);
          this.emit(sourceLoginEffectShowMessage(`登录出错\n${result.errorMessage}`));
          return;
        }
        this.submitted = true;
        this.emit(sourceLoginEffectShowMessage(Strings.get('success')));
        this.emit(sourceLoginEffectFinish());
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        AppLog.put(`登录出错\n${message}`, error instanceof Error ? error : undefined);
        this.emit(sourceLoginEffectShowMessage(`登录出错\n${message}`));
      }
    });
  }

  /**
   * 上游 `finish(saveDraft)`：有改动、没提交过 → 落 loginInfo；然后 `Finish`。
   */
  private finish(saveDraft: boolean): void {
    this.enqueue(async (): Promise<void> => {
      const source = this.source;
      const context = this.context();
      if (saveDraft && this.hasChanges && !this.submitted && source !== undefined && context !== undefined) {
        try {
          if (this.loginInfo.size === 0) {
            await CacheManager.removeLoginInfo(context, source.key);
          } else {
            await CacheManager.putLoginInfo(context, source.key,
              SourceLoginViewModel.stringifyLoginInfo(this.loginInfo));
          }
        } catch (error) {
          AppLog.put(`登录草稿保存失败\n${error instanceof Error ? error.message : String(error)}`,
            error instanceof Error ? error : undefined);
        }
      }
      this.emit(sourceLoginEffectFinish());
    });
  }

  /** 上游 `saveCookie(url)`：`CookieStore.setCookie(getKey(), CookieManager.getCookie(url))`。 */
  private saveCookie(url: string): void {
    const source = this.source;
    if (source === undefined || url.trim().length === 0) { return; }
    try {
      const cookie = CookieStore.forSource(source.key).getCookie(url);
      if (cookie.trim().length > 0) {
        CookieStore.forSource(source.key).setCookies(url, cookie);
      }
    } catch (error) {
      AppLog.put(`保存 Cookie 失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private showLoginHeader(): void {
    this.enqueue(async (): Promise<void> => {
      const source = this.source;
      const context = this.context();
      if (source === undefined || context === undefined) { return; }
      const header = await CacheManager.getLoginHeader(context, source.key);
      this.mutate((state: SourceLoginUiStateModel): void => {
        state.activeSheet = sourceLoginSheetLoginHeader(header);
      });
    });
  }

  private deleteLoginHeader(): void {
    this.enqueue(async (): Promise<void> => {
      const source = this.source;
      const context = this.context();
      if (source === undefined || context === undefined) { return; }
      await CacheManager.removeLoginHeader(context, source.key);
      // 上游 `removeLoginHeader()` 同时清 Cookie：登录头与 Cookie 是同一套登录态的两半。
      try {
        CookieStore.forSource(source.key).removeCookie('');
      } catch (error) {
        AppLog.put(`清除 Cookie 失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.mutate((state: SourceLoginUiStateModel): void => {
        state.activeSheet = sourceLoginSheetForm();
      });
    });
  }

  /** 三载体回写：书源由引擎 `execute` 内部落库，HTTP 朗读源要自己写 `HttpTtsLoginStore`。 */
  private async persistRuntime(source: ResolvedLoginSource, req: StageWebRuntimeRequest): Promise<void> {
    const context = this.context();
    if (context === undefined || source.httpTtsId === undefined) { return; }
    await HttpTtsLoginStore.save(context, source.httpTtsId, {
      loginHeader: req.source.loginHeader || '',
      loginInfo: req.source.loginInfo || '',
      variable: req.source.variable || ''
    });
  }

  private failInit(message: string): void {
    this.mutate((state: SourceLoginUiStateModel): void => {
      state.loading = false;
    });
    this.emit(sourceLoginEffectShowMessage(message.length > 0 ? message : '登录初始化失败'));
    this.emit(sourceLoginEffectFinish());
  }

  // ---- 运行态取值（ReadingBook / AudioBook 分支） ----

  /**
   * 注入「正在读的书与章」。
   *
   * 上游读 `ReadBook.book` / `ReadBook.durChapterIndex` 两个单例；本地没有 `ReadBook`
   * （阅读页的状态由 `Index.ets` 的 `selectedBook` / `selectedChapter` 持有，阅读页本身是
   * `@Prop` 接收）。所以由调用方（阅读页 / 详情页）在打开登录面板时把这两项交给容器——
   * 与上游「ViewModel 直接读单例」等价，只是把取值从全局改成显式注入。
   */
  setReadingBook(book: Book | undefined, chapter: BookChapter | undefined): void {
    this.readingBookValue = book;
    this.readingChapterValue = chapter;
  }

  private currentReadingBook(): Book | undefined {
    return this.readingBookValue;
  }

  private currentReadingChapter(): BookChapter | undefined {
    return this.readingChapterValue;
  }

  /**
   * 有声书当前书与章。
   *
   * 上游 `AudioPlay.book` / `AudioPlay.durChapter`；本地 `model/AudioPlay.ets` 是同名静态类，
   * 直接取（`background/AudioPlayService.ets` 也是这么用的）。
   */
  private currentAudioBook(): Book | undefined {
    return AudioPlay.book();
  }

  private currentAudioChapter(): BookChapter | undefined {
    return AudioPlay.durChapter();
  }

  // ---- 纯函数辅助 ----

  /** 上游 `LoginRowUi` 的四分支构造。 */
  private static toRowUi(row: RawLoginRow, title: string): LoginRowUi {
    const layout = SourceLoginViewModel.layoutOf(row);
    const action = row.action.length > 0 ? row.action : undefined;
    if (row.type === 'password') {
      return loginRowUiText(row.name, title, action, layout, true);
    }
    if (row.type === 'select') {
      return loginRowUiSelect(row.name, title, action, layout, row.chars.slice());
    }
    if (row.type === 'button') {
      return loginRowUiButton(row.name, title, action, layout);
    }
    if (row.type === 'toggle') {
      // 上游 `Toggle(options, valueOnStart = style().layout_justifySelf != "right")`
      const justify = SourceLoginViewModel.styleString(row.style, 'layout_justifySelf');
      return loginRowUiToggle(row.name, title, action, layout, row.chars.slice(), justify !== 'right');
    }
    return loginRowUiText(row.name, title, action, layout, false);
  }

  private static layoutOf(row: RawLoginRow): LoginRowLayoutUi {
    const layout = loginRowLayoutUiDefault();
    layout.flexGrow = SourceLoginViewModel.styleNumber(row.style, 'layout_flexGrow');
    layout.basisPercent = SourceLoginViewModel.styleNumber(row.style, 'layout_flexBasisPercent');
    layout.wrapBefore = SourceLoginViewModel.styleBool(row.style, 'layout_wrapBefore');
    const justify = SourceLoginViewModel.styleString(row.style, 'layout_justifySelf');
    layout.justify = justify.length > 0 ? justify : 'auto';
    return layout;
  }

  private static styleNumber(style: Record<string, Object> | undefined, key: string): number {
    if (style === undefined) { return 0; }
    const value = style[key];
    return typeof value === 'number' && Number.isFinite(value) ? value : 0;
  }

  private static styleBool(style: Record<string, Object> | undefined, key: string): boolean {
    if (style === undefined) { return false; }
    return style[key] === true;
  }

  private static styleString(style: Record<string, Object> | undefined, key: string): string {
    if (style === undefined) { return ''; }
    const value = style[key];
    return typeof value === 'string' ? value : '';
  }

  /**
   * 上游 `GSON.fromJsonArray<RowUi>(json)`：JSON 数组 → 行。
   * `chars` 可能是 null（上游 `filterNotNull()`），`style` 是嵌套对象。
   */
  private static parseRows(json: string): RawLoginRow[] {
    const text = json.trim();
    if (text.length === 0) { return []; }
    const parsed: Object = JSON.parse(text);
    if (!Array.isArray(parsed)) { return []; }
    const rows: RawLoginRow[] = [];
    for (const item of parsed as Object[]) {
      if (item === null || typeof item !== 'object') { continue; }
      const record = item as Record<string, Object>;
      const name = typeof record['name'] === 'string' ? record['name'] as string : '';
      if (name.length === 0) { continue; }
      const chars: string[] = [];
      const rawChars = record['chars'];
      if (Array.isArray(rawChars)) {
        for (const value of rawChars as Object[]) {
          if (typeof value === 'string') { chars.push(value as string); }
        }
      }
      const rawStyle = record['style'];
      const style = rawStyle !== null && typeof rawStyle === 'object' && !Array.isArray(rawStyle)
        ? rawStyle as Record<string, Object> : undefined;
      rows.push({
        name: name,
        type: typeof record['type'] === 'string' ? record['type'] as string : '',
        action: typeof record['action'] === 'string' ? record['action'] as string : '',
        viewName: typeof record['viewName'] === 'string' ? record['viewName'] as string : '',
        default: typeof record['default'] === 'string' ? record['default'] as string : '',
        chars: chars,
        style: style
      });
    }
    return rows;
  }

  /** 上游 `GSON.fromJson(loginInfo)`：JSON 对象 → Map；坏 JSON 当空。 */
  private static parseLoginInfo(json: string): Map<string, string> {
    const map = new Map<string, string>();
    const text = json.trim();
    if (text.length === 0) { return map; }
    try {
      const parsed: Object = JSON.parse(text);
      if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) { return map; }
      const record = parsed as Record<string, Object>;
      for (const key of Object.keys(record)) {
        const value = record[key];
        if (value === null || value === undefined) { map.set(key, ''); continue; }
        map.set(key, typeof value === 'string' ? value as string : String(value));
      }
    } catch (_error) {
      return new Map<string, string>();
    }
    return map;
  }

  private static stringifyLoginInfo(info: Map<string, string>): string {
    const obj: Record<string, string> = {};
    info.forEach((value: string, key: string) => {
      obj[key] = value;
    });
    return JSON.stringify(obj);
  }

  /**
   * 上游 `NetworkUtils.getAbsoluteURL(baseUrl, relativeUrl)`：相对地址补成绝对地址；
   * 已经是绝对地址（或非 URL 的登录脚本）原样返回。
   */
  private static absoluteUrl(base: string, relativeUrl: string): string {
    const target = (relativeUrl || '').trim();
    if (target.length === 0) { return ''; }
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(target)) { return target; }
    if (/^\s*@?js:/i.test(target) || /^\s*<js>/i.test(target)) { return target; }
    if (base.length === 0) { return target; }
    try {
      return new url.URL(target, base).toString();
    } catch (_error) {
      return target;
    }
  }

  /** 引擎 `BookSourceHeaderRuntime.resolve` 的薄封装（避免顶层 import 大对象）。 */
  private static async resolveHeaders(engine: EngineBookSource): Promise<Record<string, string>> {
    const runtime = await import('@legado/sourceengine');
    return await runtime.BookSourceHeaderRuntime.resolve(engine);
  }

  // ---- 基础设施 ----

  private context(): Context | undefined {
    return this.contextValue;
  }

  /** 设置运行上下文（`initialize` 前必须先调用，等价上游注入 `application`）。 */
  setContext(context: Context): void {
    this.contextValue = context;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Object) => {
      AppLog.put(`登录任务失败：${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    });
  }

  private snapshot(): SourceLoginUiState {
    return this.state.clone();
  }

  private mutate(change: (state: SourceLoginUiStateModel) => void): void {
    if (this.disposed) { return; }
    change(this.state);
    const sink = this.stateSink;
    if (sink !== undefined) { sink(this.snapshot()); }
  }

  private emit(effect: SourceLoginEffect): void {
    if (this.disposed) { return; }
    const sink = this.effectSink;
    if (sink !== undefined) { sink(effect); }
  }
}
