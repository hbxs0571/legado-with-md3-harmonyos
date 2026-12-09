import { preferences } from '@kit.ArkData';
import { AppLog } from './AppLog';

/**
 * 界面态跨进程存活的小仓库（批11e，对齐上游 125 处 `rememberSaveable`）。
 *
 * ## 上游是什么语义
 * `rememberSaveable` 把值写进 Compose 的 `SaveableStateRegistry`，最终进 Activity 的
 * `onSaveInstanceState` Bundle。两个触发场景：
 *   ① **Activity 重建**（旋转、深浅色切换、分屏、字号变化）——最常见，值必须活下来；
 *   ② **进程被系统回收后用户返回**——Bundle 由系统暂存，重建时回填。
 * 两个场景的共同点：写入时机是 `onSaveInstanceState` 那一下，不是每次赋值都写盘。
 *
 * ## 平台为什么没有等价物（这是本文件存在的前提，别当装饰看）
 * 鸿蒙的 `UIAbility.onSaveState(reason, wantParam)`（`@ohos.app.ability.UIAbility.d.ts:616`，
 * `@since 9`）看着像，但它的注释写死了用途：「This API must be used with `appRecovery`.
 * When the application has enabled the fault recovery feature (with the `saveOccasion`
 * parameter in `enableAppRecovery` set to `SAVE_WHEN_ERROR`)」，且 `reason` 只支持
 * `APP_RECOVERY`——即**只在应用崩溃后被拉起时**回调，不是「进程被回收后恢复」的通用通道
 * （`@ohos.app.ability.appRecovery.d.ts:88-104` 的 `SaveOccasionFlag` 也只有
 * `SAVE_WHEN_ERROR` / `SAVE_WHEN_BACKGROUND` 两个取值，后者语义是「切后台时存一份供崩溃恢复」，
 * 不负责把界面态还给用户）。
 *
 * 所以本地只能走 `preferences` 落盘 + 页面进出时读写。这属于
 * `docs/CODE-CONVENTIONS.md` 第十节「平台适配层」一类新增：上游有 `rememberSaveable`
 * 这个能力，平台没有对应物。
 *
 * ## 存什么、不存什么（红线）
 * 只存上游 `rememberSaveable` 存的那几类：输入框草稿、展开/显示开关、当前选中项、
 * 「是否已经自动滚过一次」这类一次性标志、滚动位置。
 * **不许把所有 `@State` 都存一遍**——那会让每次进出页面都读写磁盘，且把本该随页面
 * 重建而重置的瞬时状态也留成陈旧值。判断标准：上游那一行是不是 `rememberSaveable`；
 * 是 `remember` 就不存。
 *
 * ## 库为什么独立于 `local_ui_status`
 * `data/LocalPreferencesRepository.ets` 的 `local_ui_status` 库对齐的是上游
 * `LocalPreferences.kt`（用户的**持久化偏好**：布局模式、搜索范围、匹配模式）。界面态是
 * 另一回事：它是「这次离开页面时的临时样子」，不该被当成用户偏好，也不该跟着备份走。
 * 混进同一个库会让「这个库里每一条都对应上游 `LocalPreferencesKeys` 一个键」的口径失效。
 *
 * ## 写入时机与它的局限（如实记录）
 * 页面 `aboutToDisappear`（以及需要覆盖「退到后台被回收」的页面用 `onPageHide`）写，
 * `aboutToAppear` 读。这条通道能覆盖场景 ①（Activity/页面重建，鸿蒙下旋转与配置变更
 * 会走 `aboutToDisappear` → `aboutToAppear`）与「用户正常返回再进来」。
 * **覆盖不了场景 ②的极端情形**：进程被系统直接杀掉时 `aboutToDisappear` 不会执行，
 * 最后一次改动之后的值会丢。这是平台差异，不是本实现的缺陷；补它的唯一办法是每次
 * 赋值都写盘，而那正是上面红线禁止的。
 *
 * ## 用法
 * ```ts
 * aboutToAppear(): void {
 *   UiStateStore.open(getContext(this));
 *   this.draft = UiStateStore.getString('aiChat', 'draft', '');
 * }
 * aboutToDisappear(): void {
 *   const values = new Map<string, UiStateValue>();
 *   values.set('draft', this.draft);
 *   void UiStateStore.commit(getContext(this), 'aiChat', values);
 * }
 * ```
 */

/** 界面态的值类型。`preferences` 只接受这三种标量。 */
export type UiStateValue = string | number | boolean;

/** 库名。与 `local_ui_status`（用户偏好）分开，理由见文件头。 */
export const UI_STATE_PREFERENCES_NAME: string = 'ui_state';

export class UiStateStore {
  /** 库句柄。`getPreferencesSync` 打开一次后复用；`reset()` 可清空（测试用）。 */
  private static store: preferences.Preferences | undefined = undefined;

  /**
   * 打开库（幂等，同步）。`EntryAbility.onCreate` 预热一次之后，页面在 `aboutToAppear`
   * 里就能同步取值——页面生命周期回调是同步的，异步打开会让首帧读到默认值再跳变。
   */
  static open(context: Context): void {
    if (UiStateStore.store !== undefined) { return; }
    try {
      const options: preferences.Options = { name: UI_STATE_PREFERENCES_NAME };
      UiStateStore.store = preferences.getPreferencesSync(context, options);
    } catch (error) {
      AppLog.put(`界面态库打开失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 读字符串。库未打开或键不存在时返回 `fallback`。 */
  static getString(namespace: string, key: string, fallback: string): string {
    const store = UiStateStore.store;
    if (store === undefined) { return fallback; }
    try {
      const value = store.getSync(UiStateStore.composeKey(namespace, key), fallback);
      return typeof value === 'string' ? value : fallback;
    } catch (error) {
      AppLog.put(`界面态读取失败（${namespace}.${key}）：` +
        `${error instanceof Error ? error.message : String(error)}`);
      return fallback;
    }
  }

  /** 读布尔。 */
  static getBoolean(namespace: string, key: string, fallback: boolean): boolean {
    const store = UiStateStore.store;
    if (store === undefined) { return fallback; }
    try {
      const value = store.getSync(UiStateStore.composeKey(namespace, key), fallback);
      return typeof value === 'boolean' ? value : fallback;
    } catch (error) {
      AppLog.put(`界面态读取失败（${namespace}.${key}）：` +
        `${error instanceof Error ? error.message : String(error)}`);
      return fallback;
    }
  }

  /** 读数字。 */
  static getInt(namespace: string, key: string, fallback: number): number {
    const store = UiStateStore.store;
    if (store === undefined) { return fallback; }
    try {
      const value = store.getSync(UiStateStore.composeKey(namespace, key), fallback);
      return typeof value === 'number' ? value : fallback;
    } catch (error) {
      AppLog.put(`界面态读取失败（${namespace}.${key}）：` +
        `${error instanceof Error ? error.message : String(error)}`);
      return fallback;
    }
  }

  /**
   * 批量写入并落盘，只 `flush` 一次。
   *
   * 页面离开时调用：把本页要留的界面态一次写完，避免每个键各来一次 `flush`。
   * 返回值可以不管（`void UiStateStore.commit(...)`）——落盘失败只记日志，不影响返回流程。
   */
  static async commit(context: Context, namespace: string, values: Map<string, UiStateValue>): Promise<void> {
    const store = UiStateStore.ensure(context);
    if (store === undefined) { return; }
    try {
      values.forEach((value: UiStateValue, key: string) => {
        store.putSync(UiStateStore.composeKey(namespace, key), value);
      });
      await store.flush();
    } catch (error) {
      AppLog.put(`界面态写入失败（${namespace}）：` +
        `${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 清掉某个页面命名空间下的全部界面态。
   *
   * 用途：上游在某些时机主动复位（例如「新建对话」把草稿清空后不该在下次进页复活旧草稿）。
   * 只在确有上游对应语义时调用，不要拿它做「离开就清空」——那样等于没存。
   */
  static async clear(context: Context, namespace: string): Promise<void> {
    const store = UiStateStore.ensure(context);
    if (store === undefined) { return; }
    try {
      const prefix = `${namespace}.`;
      const all = await store.getAll();
      const keys = Object.keys(all);
      let touched = false;
      for (const key of keys) {
        if (key.startsWith(prefix)) {
          store.deleteSync(key);
          touched = true;
        }
      }
      if (touched) {
        await store.flush();
      }
    } catch (error) {
      AppLog.put(`界面态清理失败（${namespace}）：` +
        `${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 清空句柄（测试用：`AppContainer.reset()` 之后重开库）。 */
  static reset(): void {
    UiStateStore.store = undefined;
  }

  /** 库未打开时按需打开（写侧调用可能早于 `EntryAbility.onCreate` 的预热）。 */
  private static ensure(context: Context): preferences.Preferences | undefined {
    if (UiStateStore.store === undefined) {
      UiStateStore.open(context);
    }
    return UiStateStore.store;
  }

  /** 键 = `命名空间.键名`，一个库装所有页面，靠前缀隔离。 */
  private static composeKey(namespace: string, key: string): string {
    return `${namespace}.${key}`;
  }
}
