/**
 * 书源脚本「图片验证码」对话框的状态容器，逐项对应上游
 * `ui/association/VerificationCodeViewModel.kt`（37 行，全文）。
 *
 * 上游字段 3 个（`sourceOrigin` / `sourceName` / 私有 `sourceType`），
 * 动作 2 个（`disableSource` / `deleteSource`）—— 与 `OpenUrlConfirmViewModel` 完全同形。
 * 额外多一个「提交验证码」：上游由 `VerificationCodeDialog` 在确定按钮里直接把输入值
 * 交给 `JsExtensions` 的回调，本地走 Effect 交回宿主 resolve 引擎那边的 Promise。
 */
import { AppLog } from '../lib/AppLog';
import { appContext } from '../di/AppContext';
import { appContainer } from '../di/AppContainer';
import { BookSource } from '../model/BookSource';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { RssArticleDao } from '../data/dao/RssArticleDao';
import { CacheManager } from '../data/repository/CacheManager';
import {
  VerificationCodeUiState,
  VerificationCodeIntent,
  VerificationCodeEffect,
  SOURCE_TYPE_BOOK,
  SOURCE_TYPE_RSS,
  emptyVerificationCodeUiState,
  verificationCodeEffectSourceActionFailed,
  verificationCodeEffectSourceDeleted,
  verificationCodeEffectSourceDisabled,
  verificationCodeEffectSubmitCode
} from '../domain/contract/SourceInteractionContract';

/** 状态副本：每次转移都造新实例，页面整体替换即刷新。 */
export class VerificationCodeUiStateModel implements VerificationCodeUiState {
  sourceOrigin: string = '';
  sourceName: string = '';
  imageUrl: string = '';

  clone(): VerificationCodeUiStateModel {
    const next = new VerificationCodeUiStateModel();
    next.sourceOrigin = this.sourceOrigin;
    next.sourceName = this.sourceName;
    next.imageUrl = this.imageUrl;
    return next;
  }
}

/** 从契约的接口值造可 clone 的类实例。 */
export function verificationCodeStateModelOf(state: VerificationCodeUiState): VerificationCodeUiStateModel {
  const next = new VerificationCodeUiStateModel();
  next.sourceOrigin = state.sourceOrigin;
  next.sourceName = state.sourceName;
  next.imageUrl = state.imageUrl;
  return next;
}

function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

export class VerificationCodeViewModel {
  private state: VerificationCodeUiStateModel = verificationCodeStateModelOf(emptyVerificationCodeUiState());
  /** 上游 `private var sourceType = SourceType.book`：界面用不到，只用于禁用/删除分支。 */
  private sourceType: number = SOURCE_TYPE_BOOK;
  private notifyState: (state: VerificationCodeUiStateModel) => void = (_state: VerificationCodeUiStateModel): void => {};
  private notifyEffect: (effect: VerificationCodeEffect) => void = (_effect: VerificationCodeEffect): void => {};
  private writeChain: Promise<void> = Promise.resolve();
  private onClose: () => void = (): void => {};

  bindStateSink(sink: (state: VerificationCodeUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  bindEffectSink(sink: (effect: VerificationCodeEffect) => void): void {
    this.notifyEffect = sink;
  }

  /** 宿主在弹出对话框时把「关框」动作交进来（对应上游 `block()`）。 */
  bindCloseAction(action: () => void): void {
    this.onClose = action;
  }

  currentState(): VerificationCodeUiStateModel {
    return this.state.clone();
  }

  /** 替代上游 `initData(arguments)`；`sourceType` 随请求一起进来（上游是 `getInt("sourceType")`）。 */
  initialize(state: VerificationCodeUiState, sourceType: number): void {
    this.state = verificationCodeStateModelOf(state);
    this.sourceType = sourceType;
    this.notifyState(this.state.clone());
  }

  dispose(): void {
    this.notifyState = (_state: VerificationCodeUiStateModel): void => {};
    this.notifyEffect = (_effect: VerificationCodeEffect): void => {};
    this.onClose = (): void => {};
  }

  onIntent(intent: VerificationCodeIntent): void {
    switch (intent.kind) {
      case 'SubmitCode':
        // 上游确定按钮直接把输入值交给引擎回调；这里同样只发 Effect，不改状态。
        this.notifyEffect(verificationCodeEffectSubmitCode(intent.code));
        this.onClose();
        break;
      case 'DisableSource':
        this.disableSource();
        break;
      case 'DeleteSource':
        this.deleteSource();
        break;
      case 'Cancel':
        // 上游取消时把空串交给回调（`VerificationCodeDialog` 的 `onCancel` → `callBack("")`）。
        this.notifyEffect(verificationCodeEffectSubmitCode(''));
        this.onClose();
        break;
      default:
        break;
    }
  }

  /** 上游 `disableSource(block)` → `SourceHelp.enableSource(sourceOrigin, sourceType, false)`。 */
  private disableSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.sourceType;
    this.enqueue(async (): Promise<void> => {
      const context = appContext();
      if (type === SOURCE_TYPE_RSS) {
        await RssSourceDao.enable(context, origin, false);
      } else {
        await appContainer().bookSource.disableOne(context, origin);
      }
      this.notifyEffect(verificationCodeEffectSourceDisabled());
      this.onClose();
    });
  }

  /** 上游 `deleteSource(block)` → `SourceHelp.deleteSource(sourceOrigin, sourceType)`。 */
  private deleteSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.sourceType;
    this.enqueue(async (): Promise<void> => {
      const context = appContext();
      if (type === SOURCE_TYPE_RSS) {
        await RssSourceDao.deleteByUrl(context, origin);
        await RssArticleDao.delete(context, origin);
        await CacheManager.clearSourceVariables(context, origin);
      } else {
        const all: BookSource[] = appContainer().bookSource.getAll();
        const exists = all.some((item: BookSource): boolean => item.bookSourceUrl === origin);
        if (!exists) {
          this.notifyEffect(verificationCodeEffectSourceActionFailed('该书源已不存在'));
          return;
        }
        await appContainer().bookSource.deleteOne(context, origin);
        await CacheManager.clearSourceVariables(context, origin);
      }
      this.notifyEffect(verificationCodeEffectSourceDeleted());
      this.onClose();
    });
  }

  /** 串行执行并统一兜错（上游 `execute{}.onSuccess{}` 的等价物）。 */
  private enqueue(task: () => Promise<void>): void {
    const running = this.writeChain.then(task).catch((error: Object): void => {
      AppLog.put(`书源交互动作失败\n${errorText(error)}`);
      this.notifyEffect(verificationCodeEffectSourceActionFailed(errorText(error)));
    });
    this.writeChain = running.then((): void => {}, (_error: Error): void => {});
  }
}
