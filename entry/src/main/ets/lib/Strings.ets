/**
 * 资源表取用入口，对应上游 `context.getString(R.string.x)` / `stringResource(R.string.x)`。
 *
 * 上游把全部用户可见文案放在 `app/src/main/res/values/strings.xml`（3827 条）与
 * `values-zh-rCN/strings.xml`（3828 条），本地同名同值迁到
 * `entry/src/main/resources/base/element/string.json`（中文，应用默认语言）与
 * `en_US/element/string.json`（英文）。两处键序与内容一一对应，改一处必须同步改另一处。
 *
 * 为什么提供「按名字取」而不是让调用方写 `$r('app.string.x')`：
 * - `$r` 只能出现在 ArkUI 组件的属性位置，纯逻辑代码（ViewModel / 仓储 / Service）
 *   里拿不到；上游 `context.getString()` 在任何地方都能调，本地要保持同样的可用面。
 * - 按名字取可以让资源名成为普通字符串常量，便于集中核对与批量迁移。
 *
 * 占位符：鸿蒙 `resourceManager` 支持 `%s` / `%d` / `%f` / `%%` 与 `%number$s` 系列，
 * 与 Android `strings.xml` 的占位符语法一致，因此上游 315 条带占位符的文案可以原样搬。
 */
import { common } from '@kit.AbilityKit';
import { appContext } from '../di/AppContext';

export class Strings {
  /**
   * 取一条文案。资源名不存在时返回 `fallback`（给了）或空串，**不抛异常**。
   *
   * 上游 `context.getString()` 找不到资源会抛 `Resources.NotFoundException`，
   * 但那属于编译期就该发现的问题（资源名写错）；运行期抛出去只会把一次文案缺失
   * 放大成一次崩溃。这里退回 `fallback`，由静态检查脚本 `scripts/check-strings.py`
   * 保证「代码里引用的每个资源名都真的存在」，把问题拦在构建前。
   *
   * **上下文未就绪时抛错，不返回空串**：那是调用时机错误（多半是写在模块级
   * `const` 里，模块 import 早于 `EntryAbility.onCreate`），静默返回空串会让界面
   * 一片空白且无从定位。抛出去能立刻在日志里看到是哪一行。
   */
  static get(name: string, fallback?: string): string {
    const ctx: common.Context = appContext();
    try {
      return ctx.resourceManager.getStringByNameSync(name);
    } catch (error) {
      return fallback !== undefined ? fallback : '';
    }
  }

  /**
   * 取一条带占位符的文案并格式化，对应上游 `context.getString(R.string.x, arg1, arg2)`。
   *
   * `args` 顺序即 `%1$s` / `%2$s` 的序号（从 1 起），裸 `%s` 按出现顺序消费。
   * 取不到资源时返回空串，不抛；上下文未就绪同样抛（理由见 `get`）。
   *
   * 注意 SDK 签名是可变参数 `getStringByNameSync(resName, ...args: Array<string|number>)`
   * （`@ohos.resourceManager.d.ts:1398`），不是收一个数组，所以这里必须用展开。
   */
  static format(name: string, args: Array<string | number>): string {
    const ctx: common.Context = appContext();
    try {
      return ctx.resourceManager.getStringByNameSync(name, ...args);
    } catch (error) {
      return '';
    }
  }

  /** 资源是否存在。用于迁移期核对，以及「有则用之、无则回落」的分支。 */
  static has(name: string): boolean {
    const ctx: common.Context = appContext();
    try {
      ctx.resourceManager.getStringByNameSync(name);
      return true;
    } catch (error) {
      return false;
    }
  }
}
