/**
 * 书源脚本交互请求的宿主侧载体。
 *
 * 上游 `JsExtensions.openUrl` / `getVerificationCode` 在 IO 线程拉起 `DialogFragment`，
 * 脚本线程自旋等结果。本地没有 Activity 栈，改成「引擎回调 → 宿主存一份待处理请求并弹框 →
 * 用户操作后 resolve」。请求对象带 `resolve`，界面只需要调用它一次。
 *
 * 放在 `bookSource/` 而不是 `components/`，因为它是纯数据载体，不参与渲染。
 */
import { SourceEngineHost } from '@legado/sourceengine';

/** 上游 `OpenUrlConfirmActivity` 携带的一组参数（`OpenUrlConfirmDialog.kt:33-46`）。 */
export class SourceOpenUrlRequest {
  /** 上游 `sourceOrigin`（书源 key），对话框菜单里的禁用/删除源要用。 */
  sourceUrl: string = '';
  /** 上游 `sourceName`。 */
  sourceName: string = '';
  /** 上游 `uri`。 */
  url: string = '';
  /** 上游 `mimeType`，可为空。 */
  mimeType: string = '';
  /** 用户确认返回 true，取消返回 false。 */
  resolve: (opened: boolean) => void = (_opened: boolean) => {};
}

/** 上游 `VerificationCodeActivity` 携带的一组参数（`VerificationCodeDialog.kt:59-66`）。 */
export class SourceVerificationRequest {
  sourceUrl: string = '';
  sourceName: string = '';
  /** 上游 `imageUrl`：可能是 data URI，也可能是网络地址。 */
  imageUrl: string = '';
  /** 用户输入的验证码；取消时返回空串（上游按「验证结果为空」失败）。 */
  resolve: (code: string) => void = (_code: string) => {};
}

/** 界面拿到新请求时回调，宿主据此弹框。 */
export type SourceInteractionListener = (request: SourceOpenUrlRequest | SourceVerificationRequest) => void;

/**
 * 交互请求的中转站。
 *
 * 引擎（`BookSourceStageWebRuntime.runOpenUrl/runVerificationCode`）在无界面上下文里跑，
 * 只能通过 `SourceEngineHost.setUserInteraction` 装进来的端口把请求抛出来；
 * 这里再把请求交给界面注册的监听器，等界面 resolve。
 */
export class SourceInteractionHost {
  private static listener: SourceInteractionListener | null = null;

  /** 界面挂载时注册；传 null 取消。 */
  static setListener(listener: SourceInteractionListener | null): void {
    SourceInteractionHost.listener = listener;
  }

  /**
   * 把引擎端口装进 `SourceEngineHost`。
   *
   * 与 `EntryAbility` 里的 `SourceEngineHost.install(adapter)` 分开装（`setUserInteraction`），
   * 因为适配器在 Ability 启动时装一次，而交互需要界面。
   */
  static install(): void {
    SourceEngineHost.setUserInteraction({
      openUrl: (sourceUrl: string, sourceName: string, url: string, mimeType: string): Promise<boolean> => {
        return new Promise<boolean>((resolve: (opened: boolean) => void) => {
          const listener = SourceInteractionHost.listener;
          if (listener === null) {
            // 没有界面（如后台同步）时按「用户拒绝」处理，让脚本走失败分支，
            // 与上游 `noCall` 的语义一致：拿不到结果就当没做。
            resolve(false);
            return;
          }
          const request = new SourceOpenUrlRequest();
          request.sourceUrl = sourceUrl;
          request.sourceName = sourceName;
          request.url = url;
          request.mimeType = mimeType;
          request.resolve = resolve;
          listener(request);
        });
      },
      verificationCode: (sourceUrl: string, sourceName: string, imageUrl: string): Promise<string> => {
        return new Promise<string>((resolve: (code: string) => void) => {
          const listener = SourceInteractionHost.listener;
          if (listener === null) {
            resolve('');
            return;
          }
          const request = new SourceVerificationRequest();
          request.sourceUrl = sourceUrl;
          request.sourceName = sourceName;
          request.imageUrl = imageUrl;
          request.resolve = resolve;
          listener(request);
        });
      }
    });
  }
}

