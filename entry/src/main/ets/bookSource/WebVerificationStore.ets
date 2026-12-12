/**
 * 书源验证结果的内存回传，逐项对应上游 `help/SourceVerificationHelp.kt`（145 行，全文）。
 *
 * 上游形态：`getVerificationResult(...)` 在**后台线程**里 `LockSupport.parkNanos` 死等，
 * 界面线程抓完网页后 `setResult` 再 `LockSupport.unpark` 唤醒它，结果放在
 * `CacheManager` 的内存层（`CacheManager.kt:72/77/81` 的 `putMemory`/`getFromMemory`/`deleteMemory`）。
 *
 * 本地差异（平台适配层，必须在交付说明里挂号）：
 * - ArkTS 没有「阻塞一个后台线程等另一处放行」的可用手段（主线程阻塞会 ANR，TaskPool 的
 *   线程也没法从 UI 侧 unpark），所以 `awaitResult` 用 Promise 表达同一件事：
 *   调用方 `await` 它，`setResult`/`checkResult` 解析这个 Promise 即等价于上游的 unpark。
 * - 上游把 `Pair<String,String>`（url to html）直接塞进内存层；本地 `CacheManager` 的
 *   内存层是 `Map<string, string>`（`data/repository/CacheManager.ets:23`），一个键装不下
 *   两个字段，所以按 `${key}_verificationUrl` / `${key}_verificationResult` 拆成两个键
 *   （`_verificationResult` 这个键名照抄上游 `getVerificationResultKey` 的拼法）。
 *
 * **当前未接通的部分（挂号，不在此假装已通）**：上游的消费端是 `AnalyzeRule` 里
 * `startBrowserAwait` / `getVerificationCode` 的阻塞求值，本地引擎
 * `third_party/harmony-book-source-engine` 里没有 `verificationResult` 这套回路
 * （全仓 `verificationResult` / `setVerificationResult` 0 命中），只有
 * `VerificationSupport.requestVerification` 往 `AppStorage` 写 `pendingVerification*` 六键、
 * 且本地 `entry/src/main/ets` 侧 0 消费。本文件补齐了「结果怎么存、怎么唤醒、怎么清」这一半，
 * 引擎侧的 `AnalyzeRule` 消费点仍是缺口。
 */
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';
import { CacheManager } from '../data/repository/CacheManager';
import { appContainer } from '../di/AppContainer';

/** 上游 `Pair<String, String>`（url to html）的本地形态。 */
export class WebVerificationResult {
  /** 产生这份结果的页面地址（上游 `setResult(sourceKey, result, url = "")` 的第三参）。 */
  url: string = '';
  /** 网页 HTML（上游 `WebViewModel.saveVerificationResult` 取到的 `document` outerHTML 或重取的 body）。 */
  html: string = '';

  constructor(url: string = '', html: string = '') {
    this.url = url;
    this.html = html;
  }
}

/** 一个源上等待中的调用方。 */
class VerificationWaiter {
  resolve: (result: WebVerificationResult) => void = (_result: WebVerificationResult): void => {};

  constructor(resolve: (result: WebVerificationResult) => void) {
    this.resolve = resolve;
  }
}

export class WebVerificationStore {
  /** 等待中的调用方，按源 key 分组（上游靠线程对象 + IntentData，本地用 Promise）。 */
  private static waiters: Map<string, VerificationWaiter[]> = new Map<string, VerificationWaiter[]>();

  /**
   * 上游 `getVerificationResultKey(sourceKey) = "${sourceKey}_verificationResult"`（`:42`）。
   * 本地沿用同一拼法，便于与上游日志/缓存键对照。
   */
  static resultKey(sourceKey: string): string {
    return `${sourceKey}_verificationResult`;
  }

  /** 结果里的 url 字段单开一个键（上游是 `Pair` 的第一元素）。 */
  private static urlKey(sourceKey: string): string {
    return `${sourceKey}_verificationUrl`;
  }

  /**
   * 上游 `setResult(sourceKey, result, url = "")`（`:128-130`）：
   * `CacheManager.putMemory(getVerificationResultKey(sourceKey), (url to result))`。
   *
   * 本地额外做一件事：把等待中的调用方唤醒（等价上游 `checkResult` 里的 `unpark`），
   * 因为上游的唤醒在 `checkResult` 里、而 `checkResult` 本身会调 `setResult`；
   * 本地把「放结果」与「唤醒」合到一处，`checkResult` 直接复用它。
   */
  static setResult(sourceKey: string, result: string, url: string = ''): void {
    CacheManager.putMemory(WebVerificationStore.resultKey(sourceKey), result);
    CacheManager.putMemory(WebVerificationStore.urlKey(sourceKey), url);
    WebVerificationStore.wake(sourceKey);
  }

  /** 上游 `getResult(sourceKey)`（`:132-139`）：读内存层，没有返回 undefined。 */
  static getResult(sourceKey: string): WebVerificationResult | undefined {
    const html = CacheManager.getFromMemory(WebVerificationStore.resultKey(sourceKey));
    if (html === undefined) {
      return undefined;
    }
    const url = CacheManager.getFromMemory(WebVerificationStore.urlKey(sourceKey));
    return new WebVerificationResult(url ?? '', html);
  }

  /** 上游 `clearResult(sourceKey)`（`:141-143`）：`CacheManager.delete(...)`。 */
  static clearResult(sourceKey: string): void {
    CacheManager.deleteMemory(WebVerificationStore.resultKey(sourceKey));
    CacheManager.deleteMemory(WebVerificationStore.urlKey(sourceKey));
  }

  /**
   * 上游 `checkResult(sourceKey)`（`:122-126`）：
   * `getResult(sourceKey) ?: setResult(sourceKey, "")`，然后 `LockSupport.unpark(...)`。
   *
   * 语义是「收尾时告诉等待方：没有结果也放行，按空串处理」。本地同样先补一个空结果，
   * 再唤醒等待方。
   */
  static checkResult(sourceKey: string): void {
    if (WebVerificationStore.getResult(sourceKey) === undefined) {
      WebVerificationStore.setResult(sourceKey, '');
      return;
    }
    WebVerificationStore.wake(sourceKey);
  }

  /**
   * 上游 `getVerificationResult(...)` 的等待部分（`:48-92` 的
   * `while (getResult(source.getKey()) == null) LockSupport.parkNanos(this, waitTime)`）。
   *
   * 本地：已经有结果就立即返回；没有就登记一个等待者，由 `setResult` / `checkResult` 解析。
   * 上游的 `waitTime = 1.minutes` 是 `parkNanos` 的轮询间隔（不是总超时），这里对应
   * 「不主动超时」——超时由调用方自己用 `Promise.race` 表达。
   */
  static awaitResult(sourceKey: string): Promise<WebVerificationResult> {
    const existing = WebVerificationStore.getResult(sourceKey);
    if (existing !== undefined) {
      return Promise.resolve(existing);
    }
    return new Promise<WebVerificationResult>((resolve: (result: WebVerificationResult) => void) => {
      const list = WebVerificationStore.waiters.get(sourceKey);
      const waiter = new VerificationWaiter(resolve);
      if (list === undefined) {
        WebVerificationStore.waiters.set(sourceKey, [waiter]);
      } else {
        list.push(waiter);
      }
    });
  }

  /** 放弃等待（页面被用户关掉时调用，避免 Promise 永挂）。 */
  static cancelWaiters(sourceKey: string): void {
    WebVerificationStore.waiters.delete(sourceKey);
  }

  /**
   * 上游 `isBrowserBlocked get() = otherSettingsGateway.currentSettings.blockSourceBrowser`
   * （`SourceVerificationHelp.kt:31-32`）。
   */
  static isBrowserBlocked(): boolean {
    try {
      // 上游这个字段是 `Boolean`（非空）；本地领域模型允许 `undefined`（未写过设置），
      // 未设置时按上游默认值 false 处理，所以显式与 true 比较而不是直接返回。
      return appContainer().otherSettingsGateway.currentSettings.blockSourceBrowser === true;
    } catch (error) {
      // 容器尚未初始化（极早期调用）：按上游默认值 false 处理，不静默吞错。
      AppLog.put('读取「禁止书源打开内置浏览器」开关失败', error instanceof Error ? error : undefined);
      return false;
    }
  }

  /**
   * 上游 `notifyBrowserBlocked(source)`（`:34-37`）：
   * `AppLog.putDebug("已阻止书源「${source.getTag()}」打开内置浏览器")` +
   * `appCtx.toastOnUi(R.string.block_source_browser_error)`。
   *
   * 本地容器不弹 Toast（没有 UI 上下文），把文案交给调用方经 Effect 提示；
   * 这里只负责记日志，返回上游那句 toast 文案。
   */
  static notifyBrowserBlocked(sourceName: string): string {
    const tag = sourceName.length > 0 ? sourceName : '未知书源';
    AppLog.putDebug(`已阻止书源「${tag}」打开内置浏览器`);
    return Strings.get('block_source_browser_error', '已阻止书源打开内置浏览器');
  }

  /** 唤醒某个源上的全部等待方（上游 `LockSupport.unpark`）。 */
  private static wake(sourceKey: string): void {
    const waiters = WebVerificationStore.waiters.get(sourceKey);
    if (waiters === undefined) {
      return;
    }
    const existing = WebVerificationStore.getResult(sourceKey);
    if (existing === undefined) {
      return;
    }
    WebVerificationStore.waiters.delete(sourceKey);
    for (const waiter of waiters) {
      waiter.resolve(new WebVerificationResult(existing.url, existing.html));
    }
  }
}
