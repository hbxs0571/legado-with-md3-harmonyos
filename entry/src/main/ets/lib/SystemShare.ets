/**
 * 系统分享面板：文本 / 文件共享。
 *
 * 上游对应物是两个：
 * - `utils/ContextExtensions.kt:298-308` 的 `Context.share(text, title)`：`Intent(ACTION_SEND)` +
 *   `EXTRA_SUBJECT(title)` + `EXTRA_TEXT(text)` + `type="text/plain"`，外面再包一层
 *   `Intent.createChooser(intent, title)`。**chooser 的作用就是让用户挑一个能接收该内容的第三方应用**，
 *   这正是分享按钮的用户可见语义。
 * - `ui/book/read/ReadBookController.kt:2183-2201` 的 `ACTION_PROCESS_TEXT` 枚举：把系统里所有声明了
 *   文本处理能力的应用列进划词菜单，选中后 `startActivity(intent.putExtra(EXTRA_PROCESS_TEXT, text))`。
 *   这一项的语义同样是「把选中的文字交给某个第三方应用处理」，接收方集合由系统枚举，不是应用内固定表。
 *
 * 鸿蒙的对等物是 Share Kit 的 `systemShare.ShareController`：`show()` 弹系统面板，面板内容就是
 * 「本机所有能接收该 utd 类型的应用」，由系统枚举与排序，与本应用无关。故两处都走它，
 * 不再用 `startAbility` 猜 action 字符串。
 *
 * 历史错误记录：本仓 `pages/ReaderPage.ets` 与 `pages/BookInfoPage.ets` 原用
 * `action: 'ohos.want.action.sendData'`。该字符串只存在于已废弃的 FA 模型
 * `@ohos.ability.wantConstant.d.ts:171`（`ACTION_SEND_DATA`）；stage 模型
 * `@ohos.app.ability.wantConstant.d.ts` 里对应的是 `ACTION_SEND_TO_DATA = 'ohos.want.action.sendToData'`
 * 与 `ACTION_SEND_MULTIPLE_DATA`。原实现还口径错误地在注释里断言「平台无 systemShare 面板
 * （SDK api+kits 零命中）」——那是因为只在 `sdk/default/openharmony/ets` 下搜过，
 * Share Kit 位于 `sdk/default/hms/ets`（`@kit.ShareKit` → `@hms.collaboration.systemShare`）。
 */
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 弹出系统分享面板分享一段纯文本。
 *
 * 上游 `Context.share(text, title)` 的 chooser 标题（`EXTRA_SUBJECT`）对应这里的 `title`：
 * `SharedRecord.title` 在面板顶部作为内容标题展示。
 *
 * @param context 宿主 UIAbilityContext（`systemShare.ShareController.show` 只接受它）
 * @param text 要分享的文本（上游 `EXTRA_TEXT`）
 * @param title 分享标题（上游 `EXTRA_SUBJECT`，默认「分享」）
 * @returns 面板是否成功弹出。`false` 时调用方应自行降级（上游 `runCatching` 吞掉异常后什么也不做，
 *          本地不静默——调用方会给出复制降级与提示）。
 */
export async function sharePlainText(
  context: common.UIAbilityContext,
  text: string,
  title: string = '分享'
): Promise<boolean> {
  if (text.length === 0) {
    return false;
  }
  try {
    const record: systemShare.SharedRecord = {
      utd: uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
      content: text,
      title: title
    };
    const data: systemShare.SharedData = new systemShare.SharedData(record);
    const controller: systemShare.ShareController = new systemShare.ShareController(data);
    const options: systemShare.ShareControllerOptions = {
      previewMode: systemShare.SharePreviewMode.DETAIL,
      selectionMode: systemShare.SelectionMode.SINGLE
    };
    await controller.show(context, options);
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.warn(`[SystemShare] 分享面板弹出失败 code=${err.code} message=${err.message}`);
    return false;
  }
}
