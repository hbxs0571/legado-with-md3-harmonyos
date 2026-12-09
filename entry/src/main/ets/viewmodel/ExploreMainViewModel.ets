import { BookSource } from '../model/BookSource';
import { ExploreKind } from '../bookSource/ExploreKind';
import { ExploreCoordinator } from '../bookSource/ExploreCoordinator';
import { ExploreMainSettings, ExploreKindLoadResult, ExploreMainSourceItem } from '../data/model/ExploreMainSettings';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import {
  ExploreMainEffect,
  ExploreMainIntent,
  ExploreMainIntentKind,
  ExploreMainUiStateModel,
  exploreMainEffectClearCategory
} from '../domain/contract/ExploreMainContract';

/**
 * 发现主页状态容器。对齐上游 `feature/explore/ExploreMainViewModel.kt`（238 行）。
 *
 * 上游用 `combine(四源)` 持续回读偏好与书源；本地偏好是「读一次 + 写盘」的
 * preferences，没有 Flow，所以改成 `initialize(context)` 一次性铺状态，
 * 之后由 Intent 驱动。三处上游语义必须保留：
 *   ① **用户选择优先于偏好回读**（`selectedSourceUrlOverride`）——写偏好是异步的，
 *      回读在写完成前仍是旧值，跟随回读会把刚选的源退回去；
 *   ② **本地已记录的分类选择优先**（`kindSelections = parse(saved) + 本地`）；
 *   ③ **换源即清分类状态**（上游 `viewModelStore.clear()`），本地用 Effect 通知宿主。
 */
export class ExploreMainViewModel {
  private state: ExploreMainUiStateModel = new ExploreMainUiStateModel();
  private notifyState: ((state: ExploreMainUiStateModel) => void) | undefined = undefined;
  private notifyEffect: ((effect: ExploreMainEffect) => void) | undefined = undefined;

  /** 本次会话内手动选中的源（上游 `selectedSourceUrlOverride`）。 */
  private selectedSourceUrlOverride: string = '';
  /** 源 URL → 分类键（上游 `kindSelections`）。 */
  private kindSelections: Map<string, string> = new Map<string, string>();
  /** 上次加载过分类的源（上游 `loadedSourceUrl`）。 */
  private loadedSourceUrl: string = '';
  /** 分类状态所属的源（上游 `categorySourceUrl`），用于判断要不要清。 */
  private categorySourceUrl: string = '';
  /** 分类加载代次（上游 `kindsGeneration`）。 */
  private kindsGeneration: number = 0;
  /** 串行化写盘（上游每次 `viewModelScope.launch { putXxx }` 都是独立协程）。 */
  private writeChain: Promise<void> = Promise.resolve();
  private disposed: boolean = false;

  bindStateSink(sink: (state: ExploreMainUiStateModel) => void): void {
    this.notifyState = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: ExploreMainEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ExploreMainUiStateModel {
    return this.state.clone();
  }

  dispose(): void {
    this.disposed = true;
    this.kindsGeneration += 1;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /**
   * 首屏：上游 `init` 的 `combine(四源)` 首帧 + `if (showContent) loadKinds(...)`。
   * 偏好读失败按默认值走（上游 DataStore 读失败同样回落默认）。
   */
  async initialize(context: Context): Promise<void> {
    const sources: BookSource[] = ExploreCoordinator.getLocalExploreSources();
    const items: ExploreMainSourceItem[] = sources.map((source: BookSource): ExploreMainSourceItem => {
      return { url: source.bookSourceUrl, name: source.bookSourceName };
    });
    let showContent: boolean = false;
    let savedSourceUrl: string = '';
    let savedSelections: Map<string, string> = new Map<string, string>();
    try {
      await appContainer().localPreferences.load(context);
      const preferences = ExploreMainSettings.load();
      showContent = preferences.showContent;
      savedSourceUrl = preferences.savedSourceUrl;
      savedSelections = preferences.kindSelections;
    } catch (error) {
      AppLog.put(`发现主页偏好读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    // 上游 `kindSelections = parseExploreKindSelections(savedKinds) + kindSelections`：
    // 本地已记录的项覆盖回读值（Map 后写覆盖先写）。
    savedSelections.forEach((kindKey: string, sourceUrl: string): void => {
      this.kindSelections.set(sourceUrl, kindKey);
    });
    const selected = ExploreMainSettings.resolveExploreMainSource(
      items, savedSourceUrl, this.selectedSourceUrlOverride);
    this.updateCategorySource(selected);
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.ready = true;
      next.showContent = showContent;
      next.sources = items;
      next.selectedSourceUrl = selected;
      next.selectedKindKey = this.kindSelections.get(selected) ?? '';
    });
    if (showContent) {
      await this.loadKinds(context, selected, false);
    }
  }

  onIntent(context: Context, intent: ExploreMainIntent): void {
    if (this.disposed) { return; }
    switch (intent.kind) {
      case ExploreMainIntentKind.SelectSource:
        this.selectSource(context, intent.textValue);
        break;
      case ExploreMainIntentKind.SelectKind:
        this.selectKind(context, intent.textValue);
        break;
      case ExploreMainIntentKind.ShowContent:
        this.setShowContent(context, intent.boolValue);
        break;
      case ExploreMainIntentKind.RetryKinds:
        void this.loadKinds(context, this.state.selectedSourceUrl, true);
        break;
      default:
        break;
    }
  }

  /** 上游 `SelectSource`（:114-123）：源不在列表里直接忽略。 */
  private selectSource(context: Context, sourceUrl: string): void {
    const exists = this.state.sources.some((item: ExploreMainSourceItem): boolean => {
      return item.url === sourceUrl;
    });
    if (!exists) { return; }
    this.selectedSourceUrlOverride = sourceUrl;
    this.updateCategorySource(sourceUrl);
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.selectedSourceUrl = sourceUrl;
    });
    void this.loadKinds(context, sourceUrl, true);
    this.enqueue(async (): Promise<void> => {
      await ExploreMainSettings.saveSourceUrl(context, sourceUrl);
    });
  }

  /** 上游 `SelectKind`（:125-136）：同键不重复落盘。 */
  private selectKind(context: Context, kindKey: string): void {
    const sourceUrl = this.state.selectedSourceUrl;
    if (sourceUrl.length === 0) { return; }
    if (this.kindSelections.get(sourceUrl) === kindKey) { return; }
    this.kindSelections.set(sourceUrl, kindKey);
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.selectedKindKey = kindKey;
    });
    this.enqueue(async (): Promise<void> => {
      await ExploreMainSettings.saveKindSelections(context, this.kindSelections);
    });
  }

  /** 上游 `ShowContent`（:138-144）。 */
  private setShowContent(context: Context, enabled: boolean): void {
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.showContent = enabled;
    });
    if (enabled) {
      void this.loadKinds(context, this.state.selectedSourceUrl, false);
    }
    this.enqueue(async (): Promise<void> => {
      await ExploreMainSettings.saveShowContent(context, enabled);
    });
  }

  /**
   * 上游 `updateCategorySource`（:153-157）：换源就清掉该源下的分类页状态。
   * 上游是 `viewModelStore.clear()`；本地没有嵌套 ViewModelStore，改成发 Effect 由宿主清。
   */
  private updateCategorySource(sourceUrl: string): void {
    if (this.categorySourceUrl === sourceUrl) { return; }
    this.categorySourceUrl = sourceUrl;
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(exploreMainEffectClearCategory(sourceUrl));
    }
  }

  /**
   * 上游 `loadKinds`（:164-197）：代次自增 + 清空 + 异步拉取 + 回来校验代次。
   * 失败写 `kindsError`，不抛。
   */
  private async loadKinds(context: Context, sourceUrl: string, force: boolean): Promise<void> {
    if (!force && this.loadedSourceUrl === sourceUrl) { return; }
    this.loadedSourceUrl = sourceUrl;
    this.kindsGeneration += 1;
    const generation = this.kindsGeneration;
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.kinds = [];
      next.kindsLoading = sourceUrl.length > 0;
      next.kindsError = '';
    });
    if (sourceUrl.length === 0) {
      this.mutate((next: ExploreMainUiStateModel): void => {
        next.kindsLoading = false;
      });
      return;
    }
    const result: ExploreKindLoadResult = await ExploreMainSettings.loadKinds(sourceUrl);
    if (this.disposed || generation !== this.kindsGeneration) { return; }
    if (result.error.length > 0) {
      this.mutate((next: ExploreMainUiStateModel): void => {
        next.kindsLoading = false;
        next.kindsError = result.error;
        next.kinds = [];
      });
      return;
    }
    const kinds: ExploreKind[] = result.kinds;
    this.mutate((next: ExploreMainUiStateModel): void => {
      next.kindsLoading = false;
      next.kinds = kinds;
    });
  }

  private enqueue(task: () => Promise<void>): void {
    this.writeChain = this.writeChain.then(task).catch((error: Error): void => {
      AppLog.put(`发现主页写盘失败：${error.message}`);
    });
  }

  private mutate(change: (state: ExploreMainUiStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(next.clone());
    }
  }
}
