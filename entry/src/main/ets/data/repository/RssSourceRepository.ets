import { RssSource } from '../../model/RssSource';
import { RssSourceDao } from '../dao/RssSourceDao';
import { RssArticleDao } from '../dao/RssArticleDao';
import { CacheDao } from '../dao/CacheDao';
import { RssSourceCodec } from '../codec/RssSourceCodec';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface RssSourceImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * RSS 订阅源仓储，对齐上游 `rssSources` 表（Room 实体 RssSource.kt，45 列）。
 *
 * 批1 结构对齐：本地此前把整条订阅源折成一列 `sourceJson`，只把 5 个标量派生出来。上游是 45 列
 * 逐列存储（RSS 规则字段本身就是 String，没有 TypeConverter）。现在列结构与上游一致，
 * `sourceJson` 不再存在——JSON 只在「导入/导出/备份」的边界上出现，由 RssSourceCodec 负责转换。
 *
 * SQL 全部在 `RssSourceDao` 里；本仓储只留缓存、合并导入语义与 JSON 编解码。
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，getAll() 同步读缓存，
 * 写操作落库后更新缓存。采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class RssSourceRepository {
  private saveQueue: Promise<void> = Promise.resolve();
  private cachedRules: RssSource[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  async load(context: Context): Promise<RssSource[]> {
    let rules: RssSource[] = [];
    try {
      rules = await RssSourceDao.all(context);
    } catch (error) {
      console.error(`RSS 订阅源读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(this.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  getAll(): RssSource[] {
    return this.copyRules(this.cachedRules);
  }

  /**
   * 导出为与上游同形的 JSON 数组。
   *
   * 上游备份/导出走 GSON 序列化整个实体，45 个字段逐键输出、null 不输出；
   * 因此这里用 RssSourceCodec.stringify 逐条还原，再拼成数组（2 空格缩进对齐 GSON prettyPrinting）。
   */
  exportRules(rules: RssSource[]): string {
    if (rules.length === 0) { return '[]'; }
    const parts: string[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) { continue; }
      if (rule.sourceUrl.length === 0) { continue; }
      parts.push(RssSourceCodec.stringify(rule));
    }
    if (parts.length === 0) { return '[]'; }
    return `[\n${parts.join(',\n')}\n]`;
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  async importRules(context: Context, incoming: RssSource[]): Promise<RssSourceImportOutcome> {
    const next: RssSource[] = this.copyRules(this.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: RssSource) => {
      if (!this.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: RssSource) => item.sourceUrl === rule.sourceUrl);
      if (existingIndex >= 0) {
        next[existingIndex] = rule;
        updated += 1;
      } else {
        next.push(rule);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await this.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，事务由 DAO 内部统一开。 */
  save(context: Context, rules: RssSource[]): Promise<RssSource[]> {
    const operation = this.saveQueue.then(async (): Promise<RssSource[]> => {
      try {
        await RssSourceDao.deleteAll(context);
        await RssSourceDao.insert(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`RSS 订阅源写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.cachedRules = this.copyRules(rules);
      return this.copyRules(rules);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 按主键取单条；对齐上游 `RssRepository.getByKey(sourceUrl)`。
   *
   * 走 DAO 而不是缓存：上游这里也是直接打库（`dao.getByKey`），因为缓存只在 `load()` 之后
   * 非空，而文章列表页可能在 `load()` 之前就进来看源。
   */
  async getByKey(context: Context, sourceUrl: string): Promise<RssSource | undefined> {
    const rule = await RssSourceDao.getByKey(context, sourceUrl);
    return rule === undefined ? undefined : this.copyRule(rule);
  }

  /**
   * 覆盖写若干条；对齐上游 `RssRepository.updateSources(vararg sources)`。
   *
   * 与 `save()` 的区别：`save` 是整表重写（先 DELETE 再 INSERT），用于导入/备份；
   * 这里只 UPDATE 传入行，不增不删——上游 `@Update` 的语义就是这样。
   */
  async updateSources(context: Context, sources: RssSource[]): Promise<void> {
    if (sources.length === 0) {
      return;
    }
    const rows = this.copyRules(sources);
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        await RssSourceDao.update(context, rows);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`RSS 订阅源更新失败：${error instanceof Error ? error.message : String(error)}`);
      }
      const next = this.copyRules(this.cachedRules);
      rows.forEach((row: RssSource) => {
        const index = next.findIndex((item: RssSource) => item.sourceUrl === row.sourceUrl);
        if (index >= 0) {
          next[index] = row;
        } else {
          next.push(row);
        }
      });
      this.cachedRules = next;
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
  }

  /** 只改重定向策略一列；对齐上游 `RssRepository.updateRedirectPolicy(sourceUrl, policy)`。 */
  async updateRedirectPolicy(context: Context, sourceUrl: string, redirectPolicy: string): Promise<void> {
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        await RssSourceDao.updateRedirectPolicy(context, sourceUrl, redirectPolicy);
      } catch (error) {
        throw new Error(`RSS 订阅源重定向策略更新失败：${error instanceof Error ? error.message : String(error)}`);
      }
      const next = this.copyRules(this.cachedRules);
      next.forEach((item: RssSource) => {
        if (item.sourceUrl === sourceUrl) {
          item.redirectPolicy = redirectPolicy;
        }
      });
      this.cachedRules = next;
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
  }

  /**
   * 置顶若干条；对齐上游 `RssRepository.topSources(vararg sources)`：
   * 取当前最小 order 再减一，按 `customOrder` 升序依次赋值 `minOrder - index`。
   */
  async topSources(context: Context, sources: RssSource[]): Promise<void> {
    if (sources.length === 0) {
      return;
    }
    const minOrder = await RssSourceDao.minOrder(context);
    const sorted = sources.slice().sort((left: RssSource, right: RssSource) =>
      left.customOrder - right.customOrder);
    const updates: RssSource[] = [];
    for (let index = 0; index < sorted.length; index++) {
      const row = this.copyRule(sorted[index]);
      row.customOrder = minOrder - 1 - index;
      updates.push(row);
    }
    await this.updateSources(context, updates);
  }

  /**
   * 新增若干条；对齐上游 `RssRepository.insertSources(vararg sources)`。
   *
   * 与 `save()` 的区别：`save` 是整表重写，这里只 INSERT OR REPLACE 传入行。
   */
  async insertSources(context: Context, sources: RssSource[]): Promise<void> {
    if (sources.length === 0) {
      return;
    }
    const rows = this.copyRules(sources);
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        await RssSourceDao.insert(context, rows);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`RSS 订阅源新增失败：${error instanceof Error ? error.message : String(error)}`);
      }
      const next = this.copyRules(this.cachedRules);
      rows.forEach((row: RssSource) => {
        const index = next.findIndex((item: RssSource) => item.sourceUrl === row.sourceUrl);
        if (index >= 0) {
          next[index] = row;
        } else {
          next.push(row);
        }
      });
      this.cachedRules = next;
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
  }

  /**
   * 置底若干条；对齐上游 `RssRepository.bottomSources(vararg sources)`：
   * 取当前最大 order 再加一，按 `customOrder` 升序依次赋值 `maxOrder + index`。
   */
  async bottomSources(context: Context, sources: RssSource[]): Promise<void> {
    if (sources.length === 0) {
      return;
    }
    const maxOrder = await RssSourceDao.maxOrder(context);
    const sorted = sources.slice().sort((left: RssSource, right: RssSource) =>
      left.customOrder - right.customOrder);
    const updates: RssSource[] = [];
    for (let index = 0; index < sorted.length; index++) {
      const row = this.copyRule(sorted[index]);
      row.customOrder = maxOrder + 1 + index;
      updates.push(row);
    }
    await this.updateSources(context, updates);
  }

  /**
   * 删除若干条并清掉它们的文章与缓存变量；
   * 对齐上游 `RssRepository.deleteSources` → `SourceHelp.deleteRssSources`：
   * 事务里逐条 `rssSourceDao.delete` + `rssArticleDao.delete` + `cacheDao.deleteSourceVariables`。
   */
  async deleteSources(context: Context, sources: RssSource[]): Promise<void> {
    if (sources.length === 0) {
      return;
    }
    const urls: string[] = sources.map((source: RssSource) => source.sourceUrl);
    await this.deleteByUrls(context, urls);
  }

  /** 上游 `RssRepository.deleteByIds(ids)`：ids 就是 sourceUrl 集合。 */
  async deleteByIds(context: Context, ids: Set<string>): Promise<void> {
    if (ids.size === 0) {
      return;
    }
    const urls: string[] = [];
    ids.forEach((id: string) => { urls.push(id); });
    await this.deleteByUrls(context, urls);
  }

  /** 按主键批量删除（含文章与缓存变量的级联）。 */
  private async deleteByUrls(context: Context, urls: string[]): Promise<void> {
    const operation = this.saveQueue.then(async (): Promise<void> => {
      try {
        for (let index = 0; index < urls.length; index++) {
          const url = urls[index];
          await RssSourceDao.deleteByUrl(context, url);
          await RssArticleDao.delete(context, url);
          await CacheDao.deleteSourceVariables(context, url);
        }
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`RSS 订阅源删除失败：${error instanceof Error ? error.message : String(error)}`);
      }
      const remaining = this.cachedRules.filter((item: RssSource) => !urls.includes(item.sourceUrl));
      this.cachedRules = this.copyRules(remaining);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    await operation;
  }

  /**
   * 按传入顺序重排；对齐上游 `RssRepository.saveOrder(sources)`：
   * `mapIndexed { index, source -> source.copy(customOrder = index + 1) }`。
   */
  async saveOrder(context: Context, sources: RssSource[]): Promise<void> {
    const updates: RssSource[] = [];
    for (let index = 0; index < sources.length; index++) {
      const row = this.copyRule(sources[index]);
      row.customOrder = index + 1;
      updates.push(row);
    }
    await this.updateSources(context, updates);
  }

  /** 整表按当前库内顺序重排；对齐上游 `RssRepository.normalizeOrder()`。 */
  async normalizeOrder(context: Context): Promise<void> {
    const all = await RssSourceDao.all(context);
    await this.saveOrder(context, all);
  }

  /**
   * 启用源列表；对齐上游 `RssRepository.getEnabledSources(searchKey, group)`：
   * searchKey 非空优先走关键词检索，其次 group 非空走分组，否则全量启用源。
   */
  async getEnabledSources(context: Context, searchKey: string = '', group: string = ''): Promise<RssSource[]> {
    if (searchKey.length > 0) {
      return await RssSourceDao.flowEnabledByKey(context, searchKey);
    }
    if (group.length > 0) {
      return await RssSourceDao.flowEnabledByGroup(context, group);
    }
    return await RssSourceDao.flowEnabled(context);
  }

  /** 启用源的分组名；对齐上游 `RssRepository.getEnabledGroups()` → `dao.flowEnabledGroups()`。 */
  async getEnabledGroups(context: Context): Promise<string[]> {
    return await RssSourceDao.flowEnabledGroups(context);
  }

  /** 停用单个源；对齐上游 `RssRepository.disableSource(source)` → `dao.update(source.copy(enabled = false))`。 */
  async disableSource(context: Context, source: RssSource): Promise<void> {
    const row = this.copyRule(source);
    row.enabled = false;
    await this.updateSources(context, [row]);
  }

  /** 批量启停；对齐上游 `RssRepository.setEnabled(ids, enabled)`。 */
  async setEnabled(context: Context, ids: Set<string>, enabled: boolean): Promise<void> {
    if (ids.size === 0) {
      return;
    }
    const urls: string[] = [];
    ids.forEach((id: string) => { urls.push(id); });
    const sources = await RssSourceDao.getRssSources(context, ...urls);
    const updates: RssSource[] = [];
    sources.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      row.enabled = enabled;
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /** 批量加分组；对齐上游 `RssRepository.addGroup(ids, group)` → `RssSource.addGroup`。 */
  async addGroup(context: Context, ids: Set<string>, group: string): Promise<void> {
    if (ids.size === 0) {
      return;
    }
    const urls: string[] = [];
    ids.forEach((id: string) => { urls.push(id); });
    const sources = await RssSourceDao.getRssSources(context, ...urls);
    const updates: RssSource[] = [];
    sources.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      row.sourceGroup = RssSourceRepository.addGroupTo(row.sourceGroup, group);
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /** 批量移出分组；对齐上游 `RssRepository.removeGroup(ids, group)`。 */
  async removeGroup(context: Context, ids: Set<string>, group: string): Promise<void> {
    if (ids.size === 0) {
      return;
    }
    const urls: string[] = [];
    ids.forEach((id: string) => { urls.push(id); });
    const sources = await RssSourceDao.getRssSources(context, ...urls);
    const updates: RssSource[] = [];
    sources.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      row.sourceGroup = RssSourceRepository.removeGroupFrom(row.sourceGroup, group);
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /**
   * 重命名分组；对齐上游 `RssRepository.renameGroup(oldGroup, newGroup)`：
   * 逐条把 `oldGroup` 从分组集合里换成 `newGroup`，`newGroup` 为空时等于只移除。
   */
  async renameGroup(context: Context, oldGroup: string, newGroup: string): Promise<void> {
    const sources = await RssSourceDao.getByGroup(context, oldGroup);
    const updates: RssSource[] = [];
    sources.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      let removed = RssSourceRepository.removeGroupFrom(row.sourceGroup, oldGroup);
      if (newGroup.length > 0) {
        removed = RssSourceRepository.addGroupTo(removed, newGroup);
      }
      row.sourceGroup = removed;
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /** 删除分组（只把该分组从各源的分组串里移除）；对齐上游 `RssRepository.deleteGroup(group)`。 */
  async deleteGroup(context: Context, group: string): Promise<void> {
    const sources = await RssSourceDao.getByGroup(context, group);
    const updates: RssSource[] = [];
    sources.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      row.sourceGroup = RssSourceRepository.removeGroupFrom(row.sourceGroup, group);
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /**
   * 批量删除分组；对齐上游 `RssRepository.deleteGroups(groups)`：
   * 先把涉及的源按 sourceUrl 去重收集（同一条可能命中多个分组），再一次性把各分组从分组串里去掉。
   */
  async deleteGroups(context: Context, groups: string[]): Promise<void> {
    if (groups.length === 0) {
      return;
    }
    const collected: RssSource[] = [];
    const seen: Set<string> = new Set<string>();
    for (let index = 0; index < groups.length; index++) {
      const hits = await RssSourceDao.getByGroup(context, groups[index]);
      hits.forEach((source: RssSource) => {
        if (!seen.has(source.sourceUrl)) {
          seen.add(source.sourceUrl);
          collected.push(source);
        }
      });
    }
    const updates: RssSource[] = [];
    collected.forEach((source: RssSource) => {
      const row = this.copyRule(source);
      let next = row.sourceGroup;
      groups.forEach((group: string) => {
        next = RssSourceRepository.removeGroupFrom(next, group);
      });
      row.sourceGroup = next;
      updates.push(row);
    });
    await this.updateSources(context, updates);
  }

  /** 全部分组名；对齐上游 `RssRepository.flowGroups()` → `dao.flowGroups()`。 */
  async groups(context: Context): Promise<string[]> {
    return await RssSourceDao.flowGroups(context);
  }

  /**
   * 上游 `RssSource.addGroup(groups)`：按 `[,;，；]` 拆分后并入，原为空则直接赋该串。
   */
  private static addGroupTo(current: string | null | undefined, groups: string): string {
    const split = /[,;，；]/;
    const merged: Set<string> = new Set<string>();
    if (current !== undefined && current !== null && current.length > 0) {
      current.split(split).forEach((item: string) => {
        const trimmed = item.trim();
        if (trimmed.length > 0) {
          merged.add(trimmed);
        }
      });
    }
    groups.split(split).forEach((item: string) => {
      const trimmed = item.trim();
      if (trimmed.length > 0) {
        merged.add(trimmed);
      }
    });
    const result: string[] = [];
    merged.forEach((item: string) => { result.push(item); });
    return result.join(',');
  }

  /**
   * 上游 `RssSource.removeGroup(groups)`：按 `[,;，；]` 拆分后从集合里去掉。
   * 与上游一致——`sourceGroup` 为空时原样返回（上游 `?.let` 短路）。
   */
  private static removeGroupFrom(current: string | null | undefined, groups: string): string {
    if (current === undefined || current === null || current.length === 0) {
      return current === null ? '' : (current === undefined ? '' : current);
    }
    const split = /[,;，；]/;
    const removing: Set<string> = new Set<string>();
    groups.split(split).forEach((item: string) => {
      const trimmed = item.trim();
      if (trimmed.length > 0) {
        removing.add(trimmed);
      }
    });
    const kept: string[] = [];
    current.split(split).forEach((item: string) => {
      const trimmed = item.trim();
      if (trimmed.length > 0 && !removing.has(trimmed)) {
        kept.push(trimmed);
      }
    });
    return kept.join(',');
  }

  /**
   * 逐字段复制；接口是纯数据结构，展开复制可避免缓存与调用方共享引用。
   * 批1 结构对齐后是上游 45 列，逐字段复制必须写全，漏一个会在写回时被写成列默认值。
   */
  copyRule(rule: RssSource): RssSource {
    return {
      sourceUrl: rule.sourceUrl,
      sourceName: rule.sourceName,
      sourceIcon: rule.sourceIcon,
      sourceGroup: rule.sourceGroup,
      sourceComment: rule.sourceComment,
      enabled: rule.enabled,
      variableComment: rule.variableComment,
      jsLib: rule.jsLib,
      enabledCookieJar: rule.enabledCookieJar,
      concurrentRate: rule.concurrentRate,
      header: rule.header,
      loginUrl: rule.loginUrl,
      loginUi: rule.loginUi,
      loginCheckJs: rule.loginCheckJs,
      coverDecodeJs: rule.coverDecodeJs,
      sortUrl: rule.sortUrl,
      singleUrl: rule.singleUrl,
      articleStyle: rule.articleStyle,
      ruleArticles: rule.ruleArticles,
      ruleNextPage: rule.ruleNextPage,
      ruleTitle: rule.ruleTitle,
      rulePubDate: rule.rulePubDate,
      ruleDescription: rule.ruleDescription,
      ruleImage: rule.ruleImage,
      ruleLink: rule.ruleLink,
      ruleContent: rule.ruleContent,
      contentWhitelist: rule.contentWhitelist,
      contentBlacklist: rule.contentBlacklist,
      shouldOverrideUrlLoading: rule.shouldOverrideUrlLoading,
      style: rule.style,
      enableJs: rule.enableJs,
      loadWithBaseUrl: rule.loadWithBaseUrl,
      injectJs: rule.injectJs,
      preloadJs: rule.preloadJs,
      startHtml: rule.startHtml,
      startStyle: rule.startStyle,
      startJs: rule.startJs,
      showWebLog: rule.showWebLog,
      lastUpdateTime: rule.lastUpdateTime,
      customOrder: rule.customOrder,
      type: rule.type,
      preload: rule.preload,
      cacheFirst: rule.cacheFirst,
      searchUrl: rule.searchUrl,
      redirectPolicy: rule.redirectPolicy
    };
  }

  private copyRules(rules: RssSource[]): RssSource[] {
    return rules.map((rule: RssSource) => this.copyRule(rule));
  }

  private isRule(value: RssSource): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.sourceUrl === 'string' && value.sourceUrl.length > 0;
  }
}
