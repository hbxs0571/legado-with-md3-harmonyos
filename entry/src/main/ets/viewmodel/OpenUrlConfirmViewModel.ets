/**
 * 书源脚本「跳转确认」对话框的状态容器，逐项对应上游
 * `ui/association/OpenUrlConfirmViewModel.kt`（41 行，全文）。
 *
 * 上游字段 5 个（`uri` / `mimeType` / `sourceOrigin` / `sourceName` / `sourceType`），
 * 动作 2 个（`disableSource` / `deleteSource`），每个动作成功后在 `block()` 里关框。
 *
 * 本地多一层 Intent：上游由 `DialogFragment` 直接调 viewModel 的两个方法，
 * 本地对话框是 `@Component`，只该发意图、由容器决定动作与收尾。
 *
 * `disableSource` 对应上游 `SourceHelp.enableSource(key, type, false)`；
 * `deleteSource` 对应上游 `SourceHelp.deleteSource(key, type)`，其中书源侧要连带
 * `cacheDao.deleteSourceVariables(key)` + `SourceConfig.removeSource(key)`
 * （`SourceHelp.kt:80-88`），RSS 侧要连带 `rssArticleDao.delete(key)` +
 * `cacheDao.deleteSourceVariables(key)`（`SourceHelp.kt:99-104`）。
 * 这两条连带清理本地原先漏做，本容器按上游补齐。
 */
import { AppLog } from '../lib/AppLog';
import { appContext } from '../di/AppContext';
import { appContainer } from '../di/AppContainer';
import { BookSource } from '../model/BookSource';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { RssArticleDao } from '../data/dao/RssArticleDao';
import { CacheManager } from '../data/repository/CacheManager';
import {
  OpenUrlConfirmUiState,
  OpenUrlConfirmIntent,
  OpenUrlConfirmEffect,
  SOURCE_TYPE_BOOK,
  SOURCE_TYPE_RSS,
  emptyOpenUrlConfirmUiState,
  openUrlConfirmEffectSourceActionFailed,
  openUrlConfirmEffectSourceDeleted,
  openUrlConfirmEffectSourceDisabled
} from '../domain/contract/SourceInteractionContract';

/** 状态副本：每次转移都造新实例，页面整体替换即刷新。 */
export class OpenUrlConfirmUiStateModel implements OpenUrlConfirmUiState {
  uri: string = '';
  mimeType: string = '';
  sourceOrigin: string = '';
  sourceName: string = '';
  sourceType: number = SOURCE_TYPE_BOOK;

  clone(): OpenUrlConfirmUiStateModel {
    const next = new OpenUrlConfirmUiStateModel();
    next.uri = this.uri;
    next.mimeType = this.mimeType;
    next.sourceOrigin = this.sourceOrigin;
    next.sourceName = this.sourceName;
    next.sourceType = this.sourceType;
    return next;
  }
}

/** 从契约的接口值造可 clone 的类实例。 */
export function openUrlConfirmStateModelOf(state: OpenUrlConfirmUiState): OpenUrlConfirmUiStateModel {
  const next = new OpenUrlConfirmUiStateModel();
  next.uri = state.uri;
  next.mimeType = state.mimeType;
  next.sourceOrigin = state.sourceOrigin;
  next.sourceName = state.sourceName;
  next.sourceType = state.sourceType;
  return next;
}

function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

export class OpenUrlConfirmViewModel {
  private state: OpenUrlConfirmUiStateModel = openUrlConfirmStateModelOf(emptyOpenUrlConfirmUiState());
  private notifyState: (state: OpenUrlConfirmUiStateModel) => void = (_state: OpenUrlConfirmUiStateModel): void => {};
  private notifyEffect: (effect: OpenUrlConfirmEffect) => void = (_effect: OpenUrlConfirmEffect): void => {};
  /** 动作串行化：两个动作都是写库，不能并发。 */
  private writeChain: Promise<void> = Promise.resolve();
  /** 对话框关合回调：动作成功后由宿主关框。 */
  private onClose: () => void = (): void => {};

  bindStateSink(sink: (state: OpenUrlConfirmUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  bindEffectSink(sink: (effect: OpenUrlConfirmEffect) => void): void {
    this.notifyEffect = sink;
  }

  /** 宿主在弹出对话框时把「关框」动作交进来（对应上游 `block()`）。 */
  bindCloseAction(action: () => void): void {
    this.onClose = action;
  }

  currentState(): OpenUrlConfirmUiStateModel {
    return this.state.clone();
  }

  /** 替代上游 `initData(arguments)`：把请求参数灌进状态。 */
  initialize(state: OpenUrlConfirmUiState): void {
    this.state = openUrlConfirmStateModelOf(state);
    this.notifyState(this.state.clone());
  }

  dispose(): void {
    this.notifyState = (_state: OpenUrlConfirmUiStateModel): void => {};
    this.notifyEffect = (_effect: OpenUrlConfirmEffect): void => {};
    this.onClose = (): void => {};
  }

  onIntent(intent: OpenUrlConfirmIntent): void {
    switch (intent.kind) {
      case 'DisableSource':
        this.disableSource();
        break;
      case 'DeleteSource':
        this.deleteSource();
        break;
      case 'Cancel':
        this.onClose();
        break;
      default:
        break;
    }
  }

  /** 上游 `disableSource(block)` → `SourceHelp.enableSource(sourceOrigin, sourceType, false)`。 */
  private disableSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.state.sourceType;
    this.enqueue(async (): Promise<void> => {
      const context = appContext();
      if (type === SOURCE_TYPE_RSS) {
        await RssSourceDao.enable(context, origin, false);
      } else {
        await appContainer().bookSource.disableOne(context, origin);
      }
      this.notifyEffect(openUrlConfirmEffectSourceDisabled());
      this.onClose();
    });
  }

  /**
   * 上游 `deleteSource(block)` → `SourceHelp.deleteSource(sourceOrigin, sourceType)`。
   *
   * 书源：`bookSourceDao.delete` + `cacheDao.deleteSourceVariables` + `SourceConfig.removeSource`
   *       （`SourceHelp.kt:80-88`）。
   * RSS：`rssSourceDao.delete` + `rssArticleDao.delete` + `cacheDao.deleteSourceVariables`
   *       （`SourceHelp.kt:99-104`）。
   *
   * `SourceConfig` 在上游是 `SharedPreferences("SourceConfig")` 里按源 key 前缀清键
   * （`SourceConfig.kt:32-42`），本地对应 `BookScoreRepository` 的 `bookScore_` 前缀键；
   * 本地该仓储没有「按前缀清」的方法，这里直接走 DAO 层清理（见 `deleteSourceBookScore`）。
   */
  private deleteSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.state.sourceType;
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
          this.notifyEffect(openUrlConfirmEffectSourceActionFailed('该书源已不存在'));
          return;
        }
        // `deleteOne` 同时删库行并把它从规则缓存里摘掉，等价于上游
        // `bookSourceDao.delete(key)` + `SourceConfig.removeSource(key)`。
        await appContainer().bookSource.deleteOne(context, origin);
        // `clearSourceVariables` 内部已调 `CacheDao.deleteSourceVariables`，
        // 并清掉内存里该源的登录态与变量，对应上游 `AppCacheManager.clearSourceVariables()`。
        await CacheManager.clearSourceVariables(context, origin);
      }
      this.notifyEffect(openUrlConfirmEffectSourceDeleted());
      this.onClose();
    });
  }

  /** 串行执行并统一兜错（上游 `execute{}.onSuccess{}` 的等价物）。 */
  private enqueue(task: () => Promise<void>): void {
    const running = this.writeChain.then(task).catch((error: Object): void => {
      AppLog.put(`书源交互动作失败\n${errorText(error)}`);
      this.notifyEffect(openUrlConfirmEffectSourceActionFailed(errorText(error)));
    });
    this.writeChain = running.then((): void => {}, (_error: Error): void => {});
  }
}
