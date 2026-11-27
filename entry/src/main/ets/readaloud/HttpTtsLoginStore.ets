import { preferences } from '@kit.ArkData';

/**
 * HTTP 朗读源的登录态（对齐上游 `BaseSource.kt:137-141` 的 `CacheManager.get("loginHeader_${getKey()}")`
 * 与 `AnalyzeUrl.kt:379-405` 注入给脚本的 `source`/`java` 绑定）。
 *
 * 为什么单独存一份：上游把三份状态挂在书源实体上（`loginHeader` / `loginInfo` / `variable`），
 * 而本地 `model/HttpTts.ets` 的 `HttpTts` 没有这三个字段——HTTP 朗读源不是 `LocalBookSource`，
 * 走不到 `BookSourceRuntimePersistenceImpl`（那里只遍历 `BookSourceRepository.getAll()`）。
 * 所以 TTS 源的登录态只能自己落一份偏好，键按源 id 区分，这样同一个 loginCheckJs 触发的
 * `source.login()` 写进去的令牌下一段朗读还能用上。
 *
 * 偏好名与键形都是本地约定（上游用 CacheManager 的字符串键，没有偏好文件概念），
 * 因此不进备份：这三份值本质是短期令牌，重新登录即可恢复。
 */
export interface HttpTtsLoginState {
  /** 登录脚本写出的动态请求头（上游 `BaseSource.getLoginHeader()`，JSON 对象串）。 */
  loginHeader: string;
  /** 登录脚本写出的账号信息（上游 `BaseSource.getLoginInfo()`，JSON 对象串）。 */
  loginInfo: string;
  /** 书源自定义变量（上游 `BaseSource.getVariable()`）。 */
  variable: string;
}

/** 空登录态。 */
export function emptyHttpTtsLoginState(): HttpTtsLoginState {
  return { loginHeader: '', loginInfo: '', variable: '' };
}

export class HttpTtsLoginStore {
  private static readonly preferenceName: string = 'http_tts_login';

  private static keyOf(id: number): string {
    return `tts_${id}`;
  }

  /** 读一份登录态；缺失或损坏时返回空态（朗读照常进行，只是请求不带登录头）。 */
  static async load(context: Context, id: number): Promise<HttpTtsLoginState> {
    try {
      const store = await preferences.getPreferences(context, HttpTtsLoginStore.preferenceName);
      const raw = await store.get(HttpTtsLoginStore.keyOf(id), '') as string;
      if (raw.length === 0) {
        return emptyHttpTtsLoginState();
      }
      const parsed: Record<string, Object> = JSON.parse(raw) as Record<string, Object>;
      const header = parsed['loginHeader'];
      const info = parsed['loginInfo'];
      const variable = parsed['variable'];
      return {
        loginHeader: typeof header === 'string' ? header : '',
        loginInfo: typeof info === 'string' ? info : '',
        variable: typeof variable === 'string' ? variable : ''
      };
    } catch (error) {
      console.warn(`[HttpTts] 登录态读取失败: ${error instanceof Error ? error.message : String(error)}`);
      return emptyHttpTtsLoginState();
    }
  }

  /** 写一份登录态；三份全空时直接删键，避免留下空壳。 */
  static async save(context: Context, id: number, state: HttpTtsLoginState): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, HttpTtsLoginStore.preferenceName);
      if (state.loginHeader.length === 0 && state.loginInfo.length === 0 && state.variable.length === 0) {
        await store.delete(HttpTtsLoginStore.keyOf(id));
        await store.flush();
        return;
      }
      const payload: HttpTtsLoginState = {
        loginHeader: state.loginHeader,
        loginInfo: state.loginInfo,
        variable: state.variable
      };
      await store.put(HttpTtsLoginStore.keyOf(id), JSON.stringify(payload));
      await store.flush();
    } catch (error) {
      console.warn(`[HttpTts] 登录态写入失败: ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 清一份登录态（源被删除或重新登录时用）。 */
  static async clear(context: Context, id: number): Promise<void> {
    await HttpTtsLoginStore.save(context, id, emptyHttpTtsLoginState());
  }
}
