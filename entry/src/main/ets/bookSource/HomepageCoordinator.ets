/**
 * 首页 Feed 的数据协调层，对齐上游 `ui/main/homepage/HomepageViewModel.kt`（1197 行）里
 * 与「取数」相关的三块逻辑：
 * 1. `syncModulesFromSource(source)` —— 把书源 JSON 里的 `homepageModules` 解析成模块行落库
 * 2. `loadModule(module)` —— 按模块类型取首屏内容
 * 3. `loadMoreModule(globalId)` —— 无限模块触底翻页
 *
 * 上游这三个方法都在 ViewModel 里，靠 `StateFlow` 把结果推回界面；ArkTS 没有 Flow，
 * 所以这里把「取数 + 组装 ModuleLoadState」做成纯静态方法，界面自己持有状态并在回调里替换。
 */
import { BookSource as EngineBookSource } from '@legado/sourceengine';
import { Book } from '../model/Book';
import { HomepageModule } from '../model/HomepageModule';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { LegadoSourceMapper } from './LegadoSourceMapper';
import { HomepageModuleRepository } from '../data/repository/HomepageModuleRepository';
import { ExploreCoordinator, ExploreOutcome } from './ExploreCoordinator';
import { ExploreKind, ExploreKindParser } from './ExploreKind';
import { SearchBookItem } from './SourceModels';
import {
  CUSTOM_SET_URL_PREFIX,
  HOMEPAGE_MAX_BUTTON_GROUP_KINDS,
  HomepageBookItemUi,
  HomepageModuleType,
  HomepageModuleUi,
  HomepageRankingSourceUi,
  ModuleLoadState,
  homepageLayoutConfigOf,
  homepageModuleTypeOfKey,
  isInfiniteModule,
  moduleGlobalIdOf
} from '../data/model/HomepageContract';
import { BookShelfState } from '../components/booksource/SearchBookItems';
import { appContainer } from '../di/AppContainer';

/** 上游 `ExploreBooksUseCase.MAX_RANKING_BOOKS`。 */
const MAX_RANKING_BOOKS: number = 20;
/** 上游 `ExploreBooksUseCase.MAX_RANKING_PAGES`。 */
const MAX_RANKING_PAGES: number = 3;

/**
 * 书源 JSON 里的一个模块定义，对齐上游 `ModuleDef`（`domain/model/HomepageModels.kt:32-48`）。
 * 上游用 GSON 直接反序列化，本地手工取值，字段名与上游逐字一致。
 */
interface ModuleDef {
  key: string;
  type: string;
  title: string;
  args: string;
  layoutConfig: string;
  url: string;
  sourceUrl: string;
}

/** 上游 `ModuleItem.displayTitle get() = customTitle ?: title` 在 ArkTS 里的写法。 */
function displayTitleOf(module: HomepageModule): string {
  const custom = module.customTitle;
  if (custom !== undefined && custom.length > 0) {
    return custom;
  }
  return module.title;
}

/**
 * 把源 JSON 的 `homepageModules` 解析成模块定义列表，对齐上游
 * `HomepageViewModel.parseModuleDefs(source, json)`：
 * `GSON.fromJsonArray<ModuleDef>(json).getOrDefault(emptyList()).map { it.copy(sourceUrl = source.bookSourceUrl) }`。
 *
 * 解析失败或字段缺失一律跳过，不让一个坏模块拖垮整个首页。
 */
function parseModuleDefs(sourceUrl: string, raw: string): ModuleDef[] {
  const defs: ModuleDef[] = [];
  if (raw === undefined || raw === null || raw.length === 0) {
    return defs;
  }
  let parsed: Object;
  try {
    parsed = JSON.parse(raw) as Object;
  } catch (_) {
    return defs;
  }
  if (!Array.isArray(parsed)) {
    return defs;
  }
  for (const item of parsed as Object[]) {
    if (item === null || item === undefined || typeof item !== 'object') {
      continue;
    }
    const record = item as Record<string, Object>;
    const key = textOf(record, 'key');
    if (key.length === 0) {
      continue;
    }
    defs.push({
      key: key,
      type: textOf(record, 'type'),
      title: textOf(record, 'title'),
      args: textOf(record, 'args'),
      layoutConfig: textOf(record, 'layoutConfig'),
      url: textOf(record, 'url'),
      sourceUrl: sourceUrl
    });
  }
  return defs;
}

/** 取字符串字段；数字也转成字符串（上游 GSON 对 `layoutConfig` 这类字段宽容）。 */
function textOf(record: Record<string, Object>, key: string): string {
  const value = record[key];
  if (value === undefined || value === null) {
    return '';
  }
  if (typeof value === 'string') {
    return value as string;
  }
  if (typeof value === 'number' || typeof value === 'boolean') {
    return String(value);
  }
  // 对象/数组型字段（如 `layoutConfig` 直接写成对象）按 JSON 回写，等价上游 GSON 的 toString。
  try {
    return JSON.stringify(value);
  } catch (_) {
    return '';
  }
}

/**
 * 上游 `HomepageViewModel.jsonHash(json) = MD5Utils.md5Encode(json)`，用来判断源模块定义是否变化。
 * 本地不需要真 MD5（只做「是否变化」比较），用长度 + 简单滚动哈希即可，
 * 但为了避免两份不同 JSON 撞车导致模块不同步，这里取 FNV-1a 32 位的十六进制串。
 */
function jsonHashOf(json: string): string {
  let hash = 0x811c9dc5;
  for (let index = 0; index < json.length; index++) {
    hash = hash ^ json.charCodeAt(index);
    // FNV 素数 16777619，用 Math.imul 保持 32 位。
    hash = Math.imul(hash, 0x01000193);
  }
  return (hash >>> 0).toString(16);
}

/** 取某个书源在 `sourceJson` 里的 `homepageModules` 原文。 */
function homepageModulesJsonOf(sourceJson: string): string {
  try {
    const root = JSON.parse(sourceJson) as Record<string, Object>;
    const value = root['homepageModules'];
    return typeof value === 'string' ? value as string : '';
  } catch (_) {
    return '';
  }
}

/**
 * 按 `bookSourceUrl` 找书源，返回**引擎**书源（`ExploreCoordinator` 要的就是它）。
 *
 * 本地 `BookSourceRepository` 存的是 7 字段的轻量行，`LegadoSourceMapper.fromLocal`
 * 把 `sourceJson` 投影成引擎类；`homepageModules` 引擎没有对应字段，仍从
 * `rawSourceJson` 里现取（见 `homepageModulesJsonOf`）。
 */
function findSource(sourceUrl: string): EngineBookSource | undefined {
  for (const local of appContainer().bookSource.getAll()) {
    if (local.bookSourceUrl === sourceUrl) {
      return LegadoSourceMapper.fromLocal(local);
    }
  }
  return undefined;
}

/** 上游 `List<ModuleItem>.groupBySourceOrdered()` 里的 `setName` 口径：`customSetTitle ?: sourceName`。 */
function setNameOf(module: HomepageModule, sourceName: string): string {
  const customSetTitle = module.customSetTitle;
  if (customSetTitle !== undefined && customSetTitle.length > 0) {
    return customSetTitle;
  }
  return sourceName;
}

export class HomepageCoordinator {
  /**
   * 同步某个书源的模块定义到库，对齐上游 `HomepageViewModel.syncModulesFromSource(source)`：
   * - 源里没有 `homepageModules` 直接返回
   * - 已存在且 `isUserCreated` 的跳过（用户自己加的模块不被源覆盖）
   * - 已存在且 `sourceJsonHash` 与本次一致跳过（没变化不写库）
   * - 其余按 `id = globalIdOf(sourceUrl, key, "src_${sourceUrl}")` 覆盖或新建
   *
   * 返回是否发生了写入（调用方据此决定要不要重新读库）。
   */
  static async syncModulesFromSource(context: Context, sourceUrl: string): Promise<boolean> {
    const source = findSource(sourceUrl);
    if (source === undefined) {
      return false;
    }
    const json = homepageModulesJsonOf(source.rawSourceJson);
    if (json.length === 0) {
      return false;
    }
    const defs = parseModuleDefs(sourceUrl, json);
    if (defs.length === 0) {
      return false;
    }
    const newHash = jsonHashOf(json);
    const existing = appContainer().homepageModule.getAll();
    const existingById: Map<string, HomepageModule> = new Map<string, HomepageModule>();
    for (const module of existing) {
      existingById.set(module.id, module);
    }
    const next: HomepageModule[] = existing.slice(0);
    const parsedIds: string[] = [];
    let changed = false;
    defs.forEach((def: ModuleDef, index: number) => {
      const setId = `src_${sourceUrl}`;
      const id = moduleGlobalIdOf(sourceUrl, def.key, setId);
      parsedIds.push(id);
      const previous = existingById.get(id);
      if (previous !== undefined) {
        if (previous.isUserCreated) {
          return;
        }
        if (previous.sourceJsonHash !== undefined && previous.sourceJsonHash === newHash) {
          return;
        }
        const updated: HomepageModule = {
          id: previous.id,
          sourceUrl: previous.sourceUrl,
          moduleKey: previous.moduleKey,
          type: def.type,
          title: def.title,
          args: def.args.length > 0 ? def.args : undefined,
          layoutConfig: def.layoutConfig.length > 0 ? def.layoutConfig : undefined,
          url: def.url.length > 0 ? def.url : undefined,
          isEnabled: previous.isEnabled,
          sortOrder: previous.sortOrder,
          customSetId: previous.customSetId,
          isUserCreated: previous.isUserCreated,
          customTitle: previous.customTitle,
          customSetTitle: previous.customSetTitle,
          sourceJsonHash: newHash,
          syncedAt: Date.now()
        };
        const position = next.findIndex((item: HomepageModule) => item.id === id);
        if (position >= 0) {
          next[position] = updated;
          changed = true;
        }
        return;
      }
      next.push({
        id: id,
        sourceUrl: sourceUrl,
        moduleKey: def.key,
        type: def.type,
        title: def.title,
        args: def.args.length > 0 ? def.args : undefined,
        layoutConfig: def.layoutConfig.length > 0 ? def.layoutConfig : undefined,
        url: def.url.length > 0 ? def.url : undefined,
        isEnabled: true,
        sortOrder: index,
        customSetId: setId,
        isUserCreated: false,
        customTitle: undefined,
        customSetTitle: undefined,
        sourceJsonHash: newHash,
        syncedAt: Date.now()
      });
      changed = true;
    });
    // 上游 `gateway.deleteStale(sourceUrl, parsedIds)`：源里已删掉的模块要从库里清掉（用户自建的不动）。
    const kept: HomepageModule[] = [];
    for (const module of next) {
      if (module.sourceUrl !== sourceUrl) {
        kept.push(module);
        continue;
      }
      if (module.isUserCreated) {
        kept.push(module);
        continue;
      }
      if (parsedIds.indexOf(module.id) >= 0) {
        kept.push(module);
        continue;
      }
      changed = true;
    }
    if (!changed) {
      return false;
    }
    await appContainer().homepageModule.save(context, kept);
    return true;
  }

  /**
   * 把所有已启用书源的模块定义同步一遍；返回是否有任何写入。
   * 首页进入时调用一次，之后源变化时再调。
   */
  static async syncAllSources(context: Context): Promise<boolean> {
    let changed = false;
    for (const source of appContainer().bookSource.getAll()) {
      if (!source.enabled) {
        continue;
      }
      const wrote = await HomepageCoordinator.syncModulesFromSource(context, source.bookSourceUrl);
      if (wrote) {
        changed = true;
      }
    }
    return changed;
  }

  /**
   * 把库里的模块行投影成界面用的 `HomepageModuleUi`，对齐上游 `combineUiState()` 里的映射：
   * `sourceUrl / setName / globalId / type / title / exploreUrl / customSetId / layoutConfig / state / config`。
   *
   * `exploreUrl` 取书源的 exploreUrl（排行榜与普通 explore 模块都用它做兜底）；
   * `config` 是 `layoutConfig` 解析后加了 `layout_` 前缀的扁平表。
   */
  static modulesOf(rows: HomepageModule[], states: Map<string, ModuleLoadState>): HomepageModuleUi[] {
    const result: HomepageModuleUi[] = [];
    for (const row of rows) {
      if (!row.isEnabled) {
        continue;
      }
      const source = findSource(row.sourceUrl);
      const sourceName = source !== undefined ? source.bookSourceName : row.sourceUrl;
      // 上游 `HomepageViewModel.kt:244` 是 `val exploreUrl = module.url ?: source?.exploreUrl`：
      // 模块自己声明的 `url` 优先，没有才回落到书源的 exploreUrl。
      const moduleUrl = row.url;
      const exploreUrl = moduleUrl !== undefined && moduleUrl.length > 0
        ? moduleUrl
        : (source !== undefined ? source.exploreUrl : '');
      const ui = new HomepageModuleUi();
      ui.sourceUrl = row.sourceUrl;
      ui.setName = setNameOf(row, sourceName);
      ui.globalId = row.id;
      ui.type = homepageModuleTypeOfKey(row.type);
      ui.title = displayTitleOf(row);
      ui.exploreUrl = exploreUrl;
      ui.customSetId = row.customSetId !== undefined ? row.customSetId : '';
      ui.layoutConfig = row.layoutConfig !== undefined ? row.layoutConfig : '';
      ui.config = homepageLayoutConfigOf(ui.layoutConfig);
      const cached = states.get(row.id);
      ui.state = cached !== undefined ? cached : ModuleLoadState.loading();
      result.push(ui);
    }
    return result;
  }

  /** 书架快照 → 判定函数，供 `homepageBookItemsOf` 用（口径与探索结果页一致）。 */
  static shelfStateResolver(shelfBooks: Book[]): (book: SearchBookItem) => BookShelfState {
    return (book: SearchBookItem): BookShelfState => {
      if (book.bookUrl.length > 0) {
        for (const shelfBook of shelfBooks) {
          if ((shelfBook.contentPath ?? '') === book.bookUrl) {
            return BookShelfState.IN_SHELF;
          }
        }
      }
      for (const shelfBook of shelfBooks) {
        if (shelfBook.title === book.name && shelfBook.author === book.author) {
          return BookShelfState.SAME_NAME_AUTHOR;
        }
      }
      return BookShelfState.NOT_IN_SHELF;
    };
  }

  /**
   * 取某个模块的首屏内容，对齐上游 `HomepageViewModel.loadModule(module)` 的三条分支：
   * 1. `args` 里带排行榜分类 → 每个分类各取一页，组装 `Rankings`
   * 2. `buttonGroup` → 取源的分类列表（最多 5 个），组装 `Buttons`
   * 3. 其余 → 按 `ranking`/`gridRanking` 决定是否走 `executeForRanking`，组装 `Loaded`
   */
  static async loadModule(module: HomepageModuleUi, shelfBooks: Book[]): Promise<ModuleLoadState> {
    const source = findSource(module.sourceUrl);
    if (source === undefined) {
      return ModuleLoadState.error(`书源不存在：${module.sourceUrl}`);
    }
    const rankingTitles = HomepageCoordinator.rankingKindTitlesOf(module);
    if (rankingTitles.length > 0) {
      return HomepageCoordinator.loadRankings(module, source, rankingTitles, shelfBooks);
    }
    if (module.type === 'buttonGroup') {
      return HomepageCoordinator.loadButtons(module, source);
    }
    const url = module.exploreUrl.length > 0 ? module.exploreUrl : source.exploreUrl;
    if (url.length === 0) {
      return ModuleLoadState.error(`书源未配置发现地址：${source.bookSourceName}`);
    }
    const isRanking = module.type === 'ranking' || module.type === 'gridRanking';
    if (isRanking) {
      const books = await HomepageCoordinator.exploreForRanking(source, url, shelfBooks);
      return ModuleLoadState.loaded(books, isInfiniteModule(module.type) && books.length > 0, false, 1);
    }
    const outcome: ExploreOutcome = await ExploreCoordinator.explore(source, url, 1);
    if (outcome.error.length > 0) {
      return ModuleLoadState.error(outcome.error);
    }
    const books = HomepageCoordinator.wrap(outcome.books, shelfBooks);
    return ModuleLoadState.loaded(books, isInfiniteModule(module.type) && books.length > 0, false, 1);
  }

  /**
   * 排行榜模块：`args` 是 `{"rankingKinds": ["分类名", ...]}` 或逗号分隔的分类名。
   * 每个分类取一页（`executeForRanking`），一个分类一个 `HomepageRankingSourceUi`。
   */
  private static async loadRankings(module: HomepageModuleUi, source: EngineBookSource,
    titles: string[], shelfBooks: Book[]): Promise<ModuleLoadState> {
    const allKinds = ExploreKindParser.parseForSource(module.sourceUrl);
    const url = module.exploreUrl.length > 0 ? module.exploreUrl : source.exploreUrl;
    const rankings: HomepageRankingSourceUi[] = [];
    for (const title of titles) {
      let kindUrl = url;
      for (const kind of allKinds) {
        if (kind.title === title && kind.url.length > 0) {
          kindUrl = kind.url;
          break;
        }
      }
      if (kindUrl.length === 0) {
        rankings.push(new HomepageRankingSourceUi(title, '', ModuleLoadState.error('没有可用的发现地址')));
        continue;
      }
      const books = await HomepageCoordinator.exploreForRanking(source, kindUrl, shelfBooks);
      rankings.push(new HomepageRankingSourceUi(title, kindUrl,
        books.length > 0 ? ModuleLoadState.loaded(books, false, false, 1) : ModuleLoadState.error('没有取到书籍')));
    }
    if (rankings.length === 0) {
      return ModuleLoadState.error('排行榜没有配置分类');
    }
    return ModuleLoadState.rankings(rankings);
  }

  /**
   * 按钮组：取源的全部分类；`args` 里指定了分类名就按名字筛，否则取前
   * `HOMEPAGE_MAX_BUTTON_GROUP_KINDS` 个（上游 `take(HOMEPAGE_MAX_BUTTON_GROUP_KINDS)`）。
   */
  private static loadButtons(module: HomepageModuleUi, source: EngineBookSource): ModuleLoadState {
    const allKinds = ExploreKindParser.parseForSource(module.sourceUrl);
    if (allKinds.length === 0) {
      return ModuleLoadState.error(`书源未配置发现分类：${source.bookSourceName}`);
    }
    const selected = HomepageCoordinator.buttonGroupTitlesOf(module);
    const picked: ExploreKind[] = [];
    if (selected.length > 0) {
      for (const title of selected) {
        for (const kind of allKinds) {
          if (kind.title === title) {
            picked.push(kind);
            break;
          }
        }
      }
    } else {
      for (let index = 0; index < allKinds.length && index < HOMEPAGE_MAX_BUTTON_GROUP_KINDS; index++) {
        picked.push(allKinds[index]);
      }
    }
    if (picked.length === 0) {
      return ModuleLoadState.error('按钮组的分类名在书源里都不存在');
    }
    return ModuleLoadState.buttons(picked);
  }

  /**
   * 无限模块翻页，对齐上游 `loadMoreModule(globalId)`：
   * 只对 `Loaded` 且 `hasMore` 的模块生效，按 `bookUrl` 去重追加。
   */
  static async loadMoreModule(module: HomepageModuleUi, shelfBooks: Book[]): Promise<ModuleLoadState> {
    const current = module.state;
    if (current.kind !== 'loaded') {
      return current;
    }
    if (current.isLoadingMore || !current.hasMore) {
      return current;
    }
    const source = findSource(module.sourceUrl);
    if (source === undefined) {
      return ModuleLoadState.error(`书源不存在：${module.sourceUrl}`);
    }
    const url = module.exploreUrl.length > 0 ? module.exploreUrl : source.exploreUrl;
    if (url.length === 0) {
      return current;
    }
    const nextPage = current.page + 1;
    const outcome = await ExploreCoordinator.explore(source, url, nextPage);
    if (outcome.error.length > 0) {
      // 上游 `loadMoreModule` 失败时保留已有内容，只把 isLoadingMore 落回 false。
      const kept = ModuleLoadState.loaded(current.books, current.hasMore, false, current.page);
      return kept;
    }
    const seen: Set<string> = new Set<string>();
    for (const item of current.books) {
      seen.add(item.book.bookUrl);
    }
    const appended: HomepageBookItemUi[] = current.books.slice(0);
    const shelfStateOf = HomepageCoordinator.shelfStateResolver(shelfBooks);
    for (const book of outcome.books) {
      if (seen.has(book.bookUrl)) {
        continue;
      }
      seen.add(book.bookUrl);
      appended.push(new HomepageBookItemUi(book, shelfStateOf(book)));
    }
    const grew = appended.length > current.books.length;
    return ModuleLoadState.loaded(appended, grew, false, nextPage);
  }

  /** 把一批 `SearchBookItem` 包成界面项。 */
  static wrap(books: SearchBookItem[], shelfBooks: Book[]): HomepageBookItemUi[] {
    const shelfStateOf = HomepageCoordinator.shelfStateResolver(shelfBooks);
    const items: HomepageBookItemUi[] = [];
    for (const book of books) {
      items.push(new HomepageBookItemUi(book, shelfStateOf(book)));
    }
    return items;
  }

  /**
   * 上游 `ExploreBooksUseCase.executeForRanking`：翻页直到取够 20 本或翻满 3 页。
   * 每页失败即停（上游也是 `runCatching` 后 break）。
   */
  private static async exploreForRanking(source: EngineBookSource, url: string,
    shelfBooks: Book[]): Promise<HomepageBookItemUi[]> {
    const collected: SearchBookItem[] = [];
    for (let page = 1; page <= MAX_RANKING_PAGES; page++) {
      const outcome = await ExploreCoordinator.explore(source, url, page);
      if (outcome.error.length > 0) {
        break;
      }
      if (outcome.books.length === 0) {
        break;
      }
      for (const book of outcome.books) {
        collected.push(book);
      }
      if (collected.length >= MAX_RANKING_BOOKS) {
        break;
      }
    }
    return HomepageCoordinator.wrap(collected.slice(0, MAX_RANKING_BOOKS), shelfBooks);
  }

  /**
   * 从模块 `args` 里取排行榜分类名，对齐上游 `module.rankingKindTitles()`：
   * `args` 可以是 JSON 对象（`{"rankingKinds": [...]}`）或逗号分隔文本。
   */
  private static rankingKindTitlesOf(module: HomepageModuleUi): string[] {
    const args = HomepageCoordinator.argsOf(module);
    if (args.length === 0) {
      return [];
    }
    const titles: string[] = [];
    if (args.startsWith('{')) {
      try {
        const root = JSON.parse(args) as Record<string, Object>;
        const value = root['rankingKinds'];
        if (Array.isArray(value)) {
          for (const item of value as Object[]) {
            if (typeof item === 'string' && (item as string).trim().length > 0) {
              titles.push((item as string).trim());
            }
          }
        }
        return titles;
      } catch (_) {
        return titles;
      }
    }
    for (const part of args.split(',')) {
      const title = part.trim();
      if (title.length > 0) {
        titles.push(title);
      }
    }
    return titles;
  }

  /** 按钮组的分类名，口径同 `rankingKindTitlesOf` 但读 `kindTitles` 键。 */
  private static buttonGroupTitlesOf(module: HomepageModuleUi): string[] {
    const args = HomepageCoordinator.argsOf(module);
    if (args.length === 0) {
      return [];
    }
    const titles: string[] = [];
    if (args.startsWith('{')) {
      try {
        const root = JSON.parse(args) as Record<string, Object>;
        const value = root['kindTitles'];
        if (Array.isArray(value)) {
          for (const item of value as Object[]) {
            if (typeof item === 'string' && (item as string).trim().length > 0) {
              titles.push((item as string).trim());
            }
          }
        }
        return titles;
      } catch (_) {
        return titles;
      }
    }
    for (const part of args.split(',')) {
      const title = part.trim();
      if (title.length > 0) {
        titles.push(title);
      }
    }
    return titles;
  }

  /**
   * 模块的 `args` 原文。`HomepageModuleUi` 没带 `args` 字段（上游界面模型也没有，
   * 界面只在 `HomepageModuleManageUi` 里用），所以这里回头从库里的行取。
   */
  private static argsOf(module: HomepageModuleUi): string {
    for (const row of appContainer().homepageModule.getAll()) {
      if (row.id === module.globalId) {
        return row.args !== undefined ? row.args : '';
      }
    }
    return '';
  }

  /** 上游 `customSetUrl(id)`，供页面按自定义集合过滤模块用。 */
  static customSetUrlOf(setId: string): string {
    return `${CUSTOM_SET_URL_PREFIX}${setId}`;
  }
}
