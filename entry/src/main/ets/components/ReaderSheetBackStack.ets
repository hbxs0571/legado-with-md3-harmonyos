/**
 * 阅读域底部弹层的「返回键关闭」栈。
 *
 * 上游 `ModalBottomSheet.kt:162` 把 `backHandlerEnabled = properties.shouldDismissOnBackPress`
 * 交给 M3 的 `ModalBottomSheetDialog`，`ModalBottomSheetProperties.shouldDismissOnBackPress`
 * 默认 true —— 也就是每个弹层弹出时自己接管返回键，按一次关最上面那层。
 *
 * ArkUI 的 `onBackPress` 只挂在 `@Entry` 页面上，自定义组件收不到返回键，所以本地
 * 由 `ReaderSheetShell` 在 `aboutToAppear`/`aboutToDisappear` 里把自己登记进这个栈，
 * 宿主页面（`Index.ets` 的 `handleSystemBack`）在链路最前面问一次「有没有弹层要关」。
 *
 * 栈而不是计数器：多层弹层叠开时返回键必须关最上面那层（后进先出），
 * 计数器只能回答「有没有」，回答不了「关哪个」。
 */

/** 关掉一层弹层的回调，由 `ReaderSheetShell` 传入自己的 `onDismiss`。 */
export type ReaderSheetDismiss = () => void;

const dismissStack: ReaderSheetDismiss[] = [];

/** 弹层出现时登记。 */
export function pushReaderSheetDismiss(dismiss: ReaderSheetDismiss): void {
  dismissStack.push(dismiss);
}

/** 弹层消失时注销（按引用移除，重复登记不会留下野回调）。 */
export function popReaderSheetDismiss(dismiss: ReaderSheetDismiss): void {
  const index = dismissStack.lastIndexOf(dismiss);
  if (index >= 0) {
    dismissStack.splice(index, 1);
  }
}

/**
 * 关掉最上面那层弹层。
 *
 * @returns 有弹层被关掉返回 true（宿主据此吃掉这次返回键），没有弹层返回 false。
 */
export function dismissTopReaderSheet(): boolean {
  const top = dismissStack[dismissStack.length - 1];
  if (top === undefined) {
    return false;
  }
  top();
  return true;
}

/** 当前叠着的弹层数，仅用于调试与断言。 */
export function readerSheetDepth(): number {
  return dismissStack.length;
}
