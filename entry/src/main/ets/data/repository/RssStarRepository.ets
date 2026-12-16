import { RssStar } from '../../model/RssStar';
import { RssStarDao } from '../dao/RssStarDao';
import { RssStarCodec } from '../codec/RssStarCodec';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface RssStarImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * RSS 收藏仓储，对齐上游 `rssStars` 表（Room 实体 RssStar.kt，13 列）。
 *
 * 批1 结构对齐：本地此前只落 8 列 + 一列 `sourceJson`，上游是 13 列逐列存储。
 * 列名 `group` 是 SQL 关键字，SQL 里按上游写法加反引号。
 *
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，getAll() 同步读缓存，
 * 写操作落库后更新缓存。采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class RssStarRepository {
  private saveQueue: Promise<void> = Promise.resolve();
  private cachedRules: RssStar[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  async load(context: Context): Promise<RssStar[]> {
    let rules: RssStar[] = [];
    try {
      rules = await RssStarDao.all(context);
    } catch (error) {
      console.error(`RSS 收藏读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(this.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  getAll(): RssStar[] {
    return this.copyRules(this.cachedRules);
  }

  /**
   * 按复合主键查收藏；对齐上游 `RssFavoriteRepository.find` → `RssStarDao.get`。
   * 收藏态判定走 rssStars 表，不读缓存（上游直接查库，冷启也准确）。
   */
  async find(context: Context, origin: string, link: string): Promise<RssStar | undefined> {
    const star = await RssStarDao.get(context, origin, link);
    return star === undefined ? undefined : this.copyRule(star);
  }

  /**
   * 导出为与上游同形的 JSON 数组。
   *
   * 上游备份走 GSON 序列化整个实体，13 个字段逐键输出、null 不输出；
   * 这里按上游 `RssStar.kt` 的字段声明序重建，再拼成数组（2 空格缩进对齐 GSON prettyPrinting）。
   */
  exportRules(rules: RssStar[]): string {
    if (rules.length === 0) { return '[]'; }
    const parts: string[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) { continue; }
      if (rule.origin.length === 0 || rule.link.length === 0) { continue; }
      parts.push(RssStarCodec.stringify(rule));
    }
    if (parts.length === 0) { return '[]'; }
    return `[\n${parts.join(',\n')}\n]`;
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  async importRules(context: Context, incoming: RssStar[]): Promise<RssStarImportOutcome> {
    const next: RssStar[] = this.copyRules(this.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: RssStar) => {
      if (!this.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: RssStar) => item.origin === rule.origin && item.link === rule.link);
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

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  save(context: Context, rules: RssStar[]): Promise<RssStar[]> {
    const operation = this.saveQueue.then(async (): Promise<RssStar[]> => {
      try {
        await this.replaceAll(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`RSS 收藏写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.cachedRules = this.copyRules(rules);
      return this.copyRules(rules);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用并入外层事务。 */
  private async replaceAll(context: Context, rules: RssStar[]): Promise<void> {
    await RssStarDao.deleteAll(context);
    await RssStarDao.insert(context, rules);
  }

  /**
   * 上游 `RssFavoriteRepository.observeAll()` → `RssStarDao.liveAll`
   * （`select * from rssStars order by starTime desc`）。
   *
   * 本地没有 Flow，方法直接查表；调用方负责在写操作后重取。
   */
  async observeAll(context: Context): Promise<RssStar[]> {
    return this.copyRules(await RssStarDao.liveAll(context));
  }

  /**
   * 上游 `RssFavoriteRepository.observeGroup(group)` → `RssStarDao.flowByGroup`
   * （`select * from rssStars where `group` = :group order by starTime desc`）。
   */
  async observeGroup(context: Context, group: string): Promise<RssStar[]> {
    return this.copyRules(await RssStarDao.flowByGroup(context, group));
  }

  /**
   * 上游 `RssFavoriteRepository.observeGroups()` → `RssStarDao.flowGroups`
   * （`select `group` from rssStars group by `group` order by `group``）。
   *
   * 上游返回 `Flow<List<String>>`，列值非空；本地 DAO 读的是可空文本，
   * 这里按上游口径把空值滤掉。
   */
  async observeGroups(context: Context): Promise<string[]> {
    const raw = await RssStarDao.flowGroups(context);
    const groups: string[] = [];
    raw.forEach((value: string | undefined) => {
      if (value !== undefined && value.length > 0) {
        groups.push(value);
      }
    });
    return groups;
  }

  /**
   * 上游 `RssFavoriteRepository.insert(star)` → `@Insert(REPLACE)`。
   *
   * 写库后同步刷新缓存，避免 `getAll()` 与库不一致（备份链路读的就是缓存）。
   */
  async insert(context: Context, star: RssStar): Promise<void> {
    await RssStarDao.insert(context, [star]);
    await this.refreshCache(context);
  }

  /** 上游 `RssFavoriteRepository.update(star)` → `@Update`（按复合主键改整行）。 */
  async update(context: Context, star: RssStar): Promise<void> {
    await RssStarDao.update(context, [star]);
    await this.refreshCache(context);
  }

  /** 上游 `RssFavoriteRepository.delete(star)` → `delete where origin = :origin and link = :link`。 */
  async delete(context: Context, star: RssStar): Promise<void> {
    await RssStarDao.delete(context, star.origin, star.link);
    await this.refreshCache(context);
  }

  /** 上游 `RssFavoriteRepository.deleteGroup(group)` → `delete where `group` = :group`。 */
  async deleteGroup(context: Context, group: string): Promise<void> {
    await RssStarDao.deleteByGroup(context, group);
    await this.refreshCache(context);
  }

  /** 上游 `RssFavoriteRepository.deleteAll()` → `delete from rssStars`。 */
  async deleteAll(context: Context): Promise<void> {
    await RssStarDao.deleteAll(context);
    await this.refreshCache(context);
  }

  /** 写后重读整表刷缓存；失败只记日志，不把写操作的成功变成异常。 */
  private async refreshCache(context: Context): Promise<void> {
    try {
      this.cachedRules = this.copyRules(await RssStarDao.all(context));
    } catch (error) {
      console.error(`RSS 收藏缓存刷新失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 逐字段复制；接口是纯数据结构，展开复制可避免缓存与调用方共享引用。 */
  private copyRule(rule: RssStar): RssStar {
    return {
      origin: rule.origin,
      sort: rule.sort,
      title: rule.title,
      starTime: rule.starTime,
      link: rule.link,
      pubDate: rule.pubDate,
      description: rule.description,
      content: rule.content,
      image: rule.image,
      group: rule.group,
      variable: rule.variable,
      type: rule.type,
      durPos: rule.durPos
    };
  }

  private copyRules(rules: RssStar[]): RssStar[] {
    return rules.map((rule: RssStar) => this.copyRule(rule));
  }

  private isRule(value: RssStar): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.origin === 'string' && value.origin.length > 0 && typeof value.link === 'string' && value.link.length > 0;
  }
}
