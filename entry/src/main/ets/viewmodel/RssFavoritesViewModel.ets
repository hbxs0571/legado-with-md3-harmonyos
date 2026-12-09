/**
 * RSS 收藏页状态容器。
 *
 * 逐项对齐上游 `ui/rss/favorites/RssFavoritesViewModel.kt`（161 行）：
 *   - 上游用 `combine(currentGroup, searchKey, isSearch, selectedIds,
 *     currentGroup.flatMapLatest { observeAll/observeGroup }, observeGroups)` 派生状态；
 *     本地没有 Flow，改成「每次写操作后 `reload()` 重算」——语义等价（写完全量重取），
 *     只是少了上游的增量推送。
 *   - `items` 的过滤条件照抄上游：`isSearch && searchKey.isNotBlank()` 时按标题忽略大小写包含。
 *   - 选中项 id 是 `origin|link`（上游 `itemId(star)`）。
 *   - `mutateSelected` 只作用于「当前过滤后的 items 里被选中的那些」，处理完清空选中。
 */
import { RssStar } from '../model/RssStar';
import { RssStarRepository } from '../data/repository/RssStarRepository';
import {
  RssFavoritesEffect,
  RssFavoritesIntent,
  RssFavoritesUiState,
  emptyRssFavoritesEffect,
  emptyRssFavoritesUiState,
  rssFavoriteAddGroup,
  rssFavoriteItemId,
  rssFavoriteRemoveGroup
} from '../domain/contract/RssFavoritesContract';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class RssFavoritesUiStateModel implements RssFavoritesUiState {
  items: RssStar[] = [];
  selectedIds: string[] = [];
  searchKey: string = '';
  isSearch: boolean = false;
  isLoading: boolean = false;
  currentGroup: string = '';
  groups: string[] = [];

  constructor(state?: RssFavoritesUiState) {
    if (state !== undefined) {
      this.items = state.items.map((star: RssStar) => RssFavoritesUiStateModel.copyStar(star));
      this.selectedIds = state.selectedIds.slice();
      this.searchKey = state.searchKey;
      this.isSearch = state.isSearch;
      this.isLoading = state.isLoading;
      this.currentGroup = state.currentGroup;
      this.groups = state.groups.slice();
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用，否则界面看到的是同一份可变数组。 */
  clone(): RssFavoritesUiStateModel {
    return new RssFavoritesUiStateModel(this);
  }

  /** 逐字段复制收藏项（ArkTS 不能用对象展开语法）。 */
  static copyStar(star: RssStar): RssStar {
    return {
      origin: star.origin,
      sort: star.sort,
      title: star.title,
      starTime: star.starTime,
      link: star.link,
      pubDate: star.pubDate,
      description: star.description,
      content: star.content,
      image: star.image,
      group: star.group,
      variable: star.variable,
      type: star.type,
      durPos: star.durPos
    };
  }
}

export class RssFavoritesViewModel {
  private state: RssFavoritesUiStateModel = new RssFavoritesUiStateModel(emptyRssFavoritesUiState());
  private stateSink: ((state: RssFavoritesUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RssFavoritesEffect) => void) | undefined = undefined;
  private repository: RssStarRepository | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免「连点两次删除」并发写。 */
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: RssFavoritesUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssFavoritesEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssFavoritesUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化；重复调用只补一次重取。 */
  initialize(context: Context, repository: RssStarRepository): void {
    this.contextValue = context;
    this.repository = repository;
    if (this.initialized) {
      this.enqueue(async (): Promise<void> => {
        await this.reload();
      });
      return;
    }
    this.initialized = true;
    this.enqueue(async (): Promise<void> => {
      await this.reload();
    });
  }

  /** 供界面在重新进入页面时刷新（对应上游 `WhileSubscribed` 的重新订阅）。 */
  refresh(): void {
    this.enqueue(async (): Promise<void> => {
      await this.reload();
    });
  }

  onIntent(intent: RssFavoritesIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.applyIntent(intent);
    });
  }

  private async applyIntent(intent: RssFavoritesIntent): Promise<void> {
    switch (intent.kind) {
      case 'ToggleSearch': {
        this.state.isSearch = intent.enabled;
        // 上游：关闭搜索时清空搜索词。
        if (!intent.enabled) {
          this.state.searchKey = '';
        }
        await this.reload();
        break;
      }
      case 'Search': {
        this.state.searchKey = intent.textValue;
        await this.reload();
        break;
      }
      case 'ChangeGroup': {
        this.state.currentGroup = intent.textValue;
        // 上游：切分组清空选中。
        this.state.selectedIds = [];
        await this.reload();
        break;
      }
      case 'ToggleSelection': {
        if (intent.star !== undefined) {
          this.toggleSelection(intent.star);
          this.publish();
        }
        break;
      }
      case 'SelectAll': {
        this.state.selectedIds = this.state.items.map((star: RssStar) => rssFavoriteItemId(star));
        this.publish();
        break;
      }
      case 'InvertSelection': {
        const selected: string[] = this.state.selectedIds;
        this.state.selectedIds = this.state.items
          .map((star: RssStar) => rssFavoriteItemId(star))
          .filter((id: string) => !selected.includes(id));
        this.publish();
        break;
      }
      case 'ClearSelection': {
        this.state.selectedIds = [];
        this.publish();
        break;
      }
      case 'DeleteSelected': {
        await this.mutateSelected(async (star: RssStar): Promise<void> => {
          await this.requireRepository().delete(this.context(), star);
        });
        break;
      }
      case 'AddSelectedToGroup': {
        await this.mutateSelected(async (star: RssStar): Promise<void> => {
          const merged: RssStar = RssFavoritesUiStateModel.copyStar(star);
          merged.group = rssFavoriteAddGroup(star.group, intent.textValue);
          await this.requireRepository().update(this.context(), merged);
        });
        break;
      }
      case 'RemoveSelectedFromGroup': {
        await this.mutateSelected(async (star: RssStar): Promise<void> => {
          const merged: RssStar = RssFavoritesUiStateModel.copyStar(star);
          merged.group = rssFavoriteRemoveGroup(star.group, intent.textValue);
          await this.requireRepository().update(this.context(), merged);
        });
        break;
      }
      case 'UpdateGroup': {
        if (intent.star !== undefined) {
          const merged: RssStar = RssFavoritesUiStateModel.copyStar(intent.star);
          merged.group = intent.textValue;
          await this.requireRepository().update(this.context(), merged);
          await this.reload();
        }
        break;
      }
      case 'DeleteGroup': {
        await this.requireRepository().deleteGroup(this.context(), intent.textValue);
        await this.reload();
        break;
      }
      case 'DeleteAll': {
        await this.requireRepository().deleteAll(this.context());
        await this.reload();
        break;
      }
      case 'DeleteStar': {
        if (intent.star !== undefined) {
          await this.requireRepository().delete(this.context(), intent.star);
          await this.reload();
        }
        break;
      }
      default: {
        break;
      }
    }
  }

  /**
   * 上游 `mutateSelected`：只处理「当前 items 里被选中的那些」，处理完清空选中。
   *
   * 注意遍历用的是 `this.state.items`（即已按分组与搜索词过滤后的结果），
   * 与上游 `uiState.value.items.filter { itemId(it) in selected }` 一致。
   */
  private async mutateSelected(block: (star: RssStar) => Promise<void>): Promise<void> {
    const selected: string[] = this.state.selectedIds.slice();
    const targets: RssStar[] = this.state.items.filter(
      (star: RssStar) => selected.includes(rssFavoriteItemId(star))
    );
    for (let index = 0; index < targets.length; index++) {
      const star = targets[index];
      if (star !== undefined) {
        await block(star);
      }
    }
    this.state.selectedIds = [];
    await this.reload();
  }

  /** 上游 `toggleSelection(star)`。 */
  private toggleSelection(star: RssStar): void {
    const id: string = rssFavoriteItemId(star);
    const next: string[] = this.state.selectedIds.slice();
    const at: number = next.indexOf(id);
    if (at >= 0) {
      next.splice(at, 1);
    } else {
      next.push(id);
    }
    this.state.selectedIds = next;
  }

  /**
   * 重算状态：对应上游 `combine(...)` 的那条派生链。
   *
   * 顺序照上游：先按 `currentGroup` 取全量或分组，再按 `isSearch && searchKey` 过滤标题，
   * 最后取 `groups`。上游 `isLoading` 恒为默认 false（没有 loading 分支），本地同样。
   */
  private async reload(): Promise<void> {
    if (this.disposed) {
      return;
    }
    const repository = this.requireRepository();
    const context = this.context();
    const group: string = this.state.currentGroup;
    const all: RssStar[] = group.length === 0
      ? await repository.observeAll(context)
      : await repository.observeGroup(context, group);
    const query: string = this.state.searchKey;
    const searching: boolean = this.state.isSearch && query.trim().length > 0;
    const items: RssStar[] = searching
      ? all.filter((star: RssStar) => star.title.toLowerCase().includes(query.toLowerCase()))
      : all;
    const groups: string[] = await repository.observeGroups(context);
    // 选中项可能已随删除消失：上游 `selectedIds` 独立于 items，不会自动剔除；
    // 这里保持同样口径（不剔除），只是不参与 mutateSelected 的遍历。
    this.mutate((): void => {
      this.state.items = items;
      this.state.groups = groups;
      this.state.isLoading = false;
    });
  }

  private requireRepository(): RssStarRepository {
    if (this.repository === undefined) {
      throw new Error('RssFavoritesViewModel 尚未 initialize');
    }
    return this.repository;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('RssFavoritesViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`RSS 收藏操作失败：${error.message}`);
      });
  }

  private snapshot(): RssFavoritesUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  /** 上游 `RssFavoritesEffect` 是空接口，本地不发任何效果；保留通道供后续扩展。 */
  private emit(effect: RssFavoritesEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 供界面在需要时主动发一个空效果（保持与其它容器同形的 API）。 */
  notifyEmpty(): void {
    this.emit(emptyRssFavoritesEffect());
  }
}
