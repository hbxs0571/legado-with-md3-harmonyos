import { preferences } from '@kit.ArkData';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { taskpool } from '@kit.ArkTS';
import { Book, bookHasType, BOOK_TYPE_IMAGE } from '../../model/Book';
import { ReplaceRule } from '../../model/ReplaceRule';

import { RdbQuery } from './RdbQuery';
import { ReplaceRuleDao } from '../dao/ReplaceRuleDao';
import { ChineseTextConverter } from '../model/ChineseTextConverter';
import {
  applyReplaceRulesInWorker,
  ReplaceRuleWorkerInput,
  ReplaceRuleWorkerResult
} from '../model/ReplaceRuleEngine';
import { TaskHandle, TaskCancelledError } from '../../lib/TaskHandle';

interface ReplaceRuleApplyResult {
  text: string;
  effectiveRuleIds: number[];
}
/** 批量导入结果，供界面如实反馈新增与覆盖的数量。 */
export interface ReplaceRuleImportOutcome {
  added: number;
  updated: number;
}
/** 规则试跑结果：单条规则是否改变了样例文本。 */
export interface ReplaceRulePreviewLine {
  ruleId: number;
  name: string;
  changed: boolean;
}
/** 规则试跑的完整结果：最终文本 + 每条规则的生效情况。 */
export interface ReplaceRulePreviewResult {
  text: string;
  lines: ReplaceRulePreviewLine[];
}

/** 持久化替换规则并提供与本地章节读取共用的有序执行入口。 */
export class ReplaceRuleRepository {
  /**
   * 当前在跑的替换净化任务。
   *
   * 上游 `ContentProcessor.getContent()` 跑在 `BaseViewModel.execute {}`（`Dispatchers.IO`）里，
   * 换书 / 离开阅读页时随 `viewModelScope` 一起取消；`ContentProcessor.kt:209` 专门
   * `catch (_: CancellationException) {}`——被取消时**不**当成规则出错，静默跳过。
   * 本地留住句柄，供 `cancelActive()` 与调用方判断用。
   */
  private static activeHandle: TaskHandle<ReplaceRuleWorkerResult> | undefined = undefined;

  /** 取消正在跑的替换净化。没有任务时是空操作（对齐上游 `job?.cancel()`）。 */
  static cancelActive(): void {
    const running = ReplaceRuleRepository.activeHandle;
    if (running === undefined) {
      return;
    }
    ReplaceRuleRepository.activeHandle = undefined;
    running.cancel();
  }

  /**
   * 简繁转换档位，与 BookRepository 同源注入（对齐上游 BookChapter.getDisplayTitle 的
   * chineseConverterType 参数）。0 = 不转换、1 = 繁转简、2 = 简转繁。
   */
  private chineseConverterType: number = 0;

  /** 由页面注入当前简繁转换档位。 */
  setChineseConverterType(type: number): void {
    this.chineseConverterType = ChineseTextConverter.normalizeType(type);
  }

  private readonly preferenceName: string = 'legado_replace_rules';
  /** 老版本的规则 JSON 键，仅搬迁时读取。 */
  private readonly preferenceKey: string = 'rules_v1';
  private readonly defaultEnabledKey: string = 'default_enabled_v1';
  private readonly sortModeKey: string = 'sort_mode_v1';
  /** 默认分组名，与 Android 的「默认」保持一致。 */
  readonly defaultGroup: string = '默认';
  /** 导入文件大小上限，防止误选大文件占满内存。 */
  private readonly maximumImportBytes: number = 8 * 1024 * 1024;
  /** 分组分隔符，与上游 AppPattern.splitGroupRegex 一致。 */
  private readonly splitGroupPattern: RegExp = /[,;，；]/;
  /** 重命名/删除分组时上游只用逗号拆分（ReplaceRuleRepository.kt:117/132），照抄这处不一致。 */
  private readonly commaPattern: RegExp = /,/;
  private cachedRules: ReplaceRule[] = [];
  private defaultEnabled: boolean = true;
  private sortMode: string = 'desc';
  /** 最近一次 load 拿到的 Context；超时规则要落库停用，正文管线是静态方法拿不到它。 */
  private injectedContext: Context | undefined = undefined;

  getAll(): ReplaceRule[] {
    return this.cachedRules.map((rule: ReplaceRule) => this.copyRule(rule));
  }

  async load(context: Context): Promise<ReplaceRule[]> {
    this.injectedContext = context;
    let needsMigrate = false;
    try {
      // 只有两个纯设置项留在 preferences：它们不是表数据，上游也放在 PreferKey 里。
      // 按书覆盖开关已搬进 books.readConfig.useReplaceRule（上游存 Book.config），不在这里。
      const store = await preferences.getPreferences(context, this.preferenceName);
      const savedDefault = await store.get(this.defaultEnabledKey, true);
      this.defaultEnabled = typeof savedDefault === 'boolean' ? savedDefault : true;
      const savedSortMode = await store.get(this.sortModeKey, 'desc');
      this.sortMode = typeof savedSortMode === 'string' &&
        this.isValidSortMode(savedSortMode) ? savedSortMode : 'desc';
      const rules = await this.loadFromDb(context);
      this.cachedRules = rules.map((rule: ReplaceRule) => {
        if (this.needsScopeMigration(rule)) {
          needsMigrate = true;
          return this.withScopeContent(rule, true);
        }
        return rule;
      });
    } catch (_) {
      this.cachedRules = [];
      needsMigrate = false;
    }
    // 迁移结果写回存储，避免每次启动重复判断，也让其他读取路径看到一致的数据。
    if (needsMigrate) {
      try {
        await this.writeAll(context, this.cachedRules);
      } catch (_) {
        // 写回失败不影响本次已加载的规则，下次启动会再次尝试。
      }
    }
    return this.getAll();
  }

  /** 整表覆盖写：只在设置项迁移这种一次性场景使用，常规写入走单行 DAO 方法。 */
  private async writeAll(context: Context, rules: ReplaceRule[]): Promise<void> {
    try {
      await ReplaceRuleDao.insert(context, rules);
    } catch (error) {
      throw new Error(`替换规则写入失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 按数组下标重写 sortOrder。
   * 与上游 updateAllOrders 一致，只更新序号真变了的行，避免无谓写入。
   */
  private async writeOrders(context: Context, rules: ReplaceRule[]): Promise<void> {
    const ordered = rules.map((rule: ReplaceRule, index: number) => {
      const copy = this.copyRule(rule);
      copy.order = index;
      return copy;
    });
    try {
      await RdbQuery.inTransaction(context, async () => {
        for (const item of ordered) {
          const previous = this.cachedRules.find((rule: ReplaceRule) => rule.id === item.id);
          if (previous !== undefined && previous.order === item.order) {
            continue;
          }
          await ReplaceRuleDao.updateOrder(context, item.id, item.order);
        }
      });
    } catch (error) {
      throw new Error(`替换规则排序失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.cachedRules = ordered;
  }

  /** 从 DB 读整张 replace_rules 表。 */
  private async loadFromDb(context: Context): Promise<ReplaceRule[]> {
    return ReplaceRuleDao.all(context);
  }

  /** 从老 preferences 读规则，仅供搬迁使用。 */
  private async loadFromPreferences(context: Context): Promise<ReplaceRule[]> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    const raw = await store.get(this.preferenceKey, '[]');
    if (typeof raw !== 'string') {
      return [];
    }
    const parsed: ReplaceRule[] = JSON.parse(raw);
    return parsed
      .filter((item: ReplaceRule) => this.isRule(item))
      .sort((left: ReplaceRule, right: ReplaceRule) => left.order - right.order || left.id - right.id)
      .map((rule: ReplaceRule) => this.copyRule(rule));
  }

  /**
   * 把 preferences 里的老规则搬进 DB；由 RdbMigration 在事务内调用，这里不开事务、不写标记。
   * 只读不写：老数据在搬迁完成后仍原样保留（计划要求至少留一个大版本）。
   */
  async migrateFromPreferences(context: Context): Promise<void> {
    const legacy = await this.loadFromPreferences(context);
    if (legacy.length === 0) {
      return;
    }
    const ordered = legacy.map((rule: ReplaceRule, index: number) => {
      const copy = this.copyRule(rule);
      copy.order = index;
      return copy;
    });
    await ReplaceRuleDao.deleteAll(context);
    await ReplaceRuleDao.insert(context, ordered);
    this.cachedRules = ordered;
  }

  /**
   * 旧版本新建规则时 scopeContent 初始值为 false，且不会随保存纠正，
   * 导致这些规则既不作用于正文也不出现在试跑结果里，实际等于无效规则。
   * 上游 ReplaceRule 的 scopeContent 默认为 true，因此标题与正文都不生效的规则
   * 视为上述历史缺陷遗留，加载时补成正文规则。
   */
  private needsScopeMigration(rule: ReplaceRule): boolean {
    return rule.scopeTitle === false && rule.scopeContent === false;
  }

  /**
   * 返回规则里出现过的全部分组（不含「全部」「默认」这类界面占位项）。
   *
   * 与上游 ReplaceRuleDao.dealGroups 一致：分组不单独存储，
   * 每条规则的 group 可以是多值串（"仙侠,都市"），按 [,;，；] 拆分后去重，
   * 再按中文拼音序排列。因此「空分组」这个概念不存在——规则删光，分组就消失。
   *
   * 这里不前置「默认」：上游 allGroups 也不前置，由各界面自己拼
   * （列表页拼「全部」+ 本结果，编辑页拼「默认」+ 本结果）。
   */
  getGroups(): string[] {
    const collected: string[] = [];
    this.cachedRules.forEach((rule: ReplaceRule) => {
      this.splitGroups(rule.group).forEach((group: string) => {
        if (group.length > 0 && !collected.includes(group)) {
          collected.push(group);
        }
      });
    });
    collected.sort((left: string, right: string) => left.localeCompare(right, 'zh-Hans-CN'));
    return collected;
  }

  /** 按上游 splitNotBlank 语义拆分多值分组串：拆分后逐项 trim 并丢掉空项。 */
  splitGroups(group: string): string[] {
    if (typeof group !== 'string' || group.length === 0) {
      return [];
    }
    const parts = group.split(this.splitGroupPattern);
    const result: string[] = [];
    parts.forEach((part: string) => {
      const trimmed = part.trim();
      if (trimmed.length > 0) {
        result.push(trimmed);
      }
    });
    return result;
  }

  /**
   * 判断一条规则的 group 是否包含指定分组。
   * 界面按分组筛选时必须用这个，不能直接比较整串——group 是多值字段。
   */
  groupContains(group: string, target: string): boolean {
    return this.splitGroups(group).includes(target);
  }

  getSortMode(): string {
    return this.sortMode;
  }

  async setSortMode(context: Context, mode: string): Promise<void> {
    if (!this.isValidSortMode(mode)) { return; }
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.sortModeKey, mode);
    await store.flush();
    this.sortMode = mode;
  }

  private isValidSortMode(mode: string): boolean {
    return mode === 'asc' || mode === 'desc' || mode === 'name_asc' || mode === 'name_desc';
  }

  getDefaultEnabled(): boolean {
    return this.defaultEnabled;
  }

  /**
   * 按书判断正文是否走净化替换。
   *
   * 照抄上游 `Book.getUseReplaceRule(defaultReplaceEnabled)`（Book.kt:250-262）：
   * 1. 书上有显式值就用它；
   * 2. 没有显式值时，图片类与 epub 本地书默认关闭净化（上游注释原文
   *    「图片类书源 epub本地 默认关闭净化」）；
   * 3. 其余跟随全局默认。
   *
   * 值是纯函数算的，不缓存：书对象改了立刻生效，不会出现「开关点了没反应」。
   */
  isBookEnabled(book: Book): boolean {
    if (book.useReplaceRule !== undefined) {
      return book.useReplaceRule;
    }
    if (bookHasType(book.type ?? 0, BOOK_TYPE_IMAGE) || book.format === 'epub') {
      return false;
    }
    return this.defaultEnabled;
  }

  /** 该书是否跟随全局默认（没有显式覆盖）。 */
  isBookUsingDefault(book: Book): boolean {
    return book.useReplaceRule === undefined;
  }

  isRuleApplicableToBook(rule: ReplaceRule, book: Book): boolean {
    return this.matchesBook(rule, book);
  }

  async setDefaultEnabled(context: Context, enabled: boolean): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.defaultEnabledKey, enabled);
    await store.flush();
    this.defaultEnabled = enabled;
  }

  /**
   * 设置按书净化开关。
   *
   * 只改内存里的书对象，落库由调用方负责（`BookRepository.saveImportedBooks`）——
   * 本仓储不能 import BookRepository，那会形成循环依赖
   * （BookRepository 已经 import 了本仓储，用于读分组与目录规则）。
   */
  setBookEnabled(book: Book, enabled: boolean): void {
    book.useReplaceRule = enabled;
  }

  /** 清除按书覆盖，回到跟随全局默认。落库同样由调用方负责。 */
  clearBookEnabledOverride(book: Book): void {
    book.useReplaceRule = undefined;
  }

  async save(context: Context, rule: ReplaceRule): Promise<void> {
    if (!this.isRule(rule) || rule.pattern.trim().length === 0) {
      throw new Error('替换规则无效');
    }
    if (rule.isRegex) {
      try {
        new RegExp(rule.pattern);
      } catch (_) {
        throw new Error('正则表达式无效');
      }
      if (rule.pattern.endsWith('|') && !rule.pattern.endsWith('\\|')) {
        throw new Error('正则表达式无效');
      }
    }
    const existingIndex = this.cachedRules.findIndex((item: ReplaceRule) => item.id === rule.id);
    const next = [...this.cachedRules];
    const target = this.copyRule(rule);
    if (existingIndex >= 0) {
      // 编辑已有规则时保留原顺序，避免改一次名字就跳到列表末尾。
      target.order = next[existingIndex].order;
      next[existingIndex] = target;
    } else {
      // 新规则追加到末尾：上游取 maxOrder + 1，这里用当前最大序号 + 1，语义一致。
      let maxOrder = -1;
      next.forEach((item: ReplaceRule) => {
        if (item.order > maxOrder) {
          maxOrder = item.order;
        }
      });
      target.order = maxOrder + 1;
      next.push(target);
    }
    await ReplaceRuleDao.insert(context, [target]);
    this.cachedRules = next;
  }

  async setEnabled(context: Context, id: number, enabled: boolean): Promise<void> {
    await ReplaceRuleDao.updateEnabledByIds(context, id, enabled);
    this.cachedRules = this.cachedRules.map((rule: ReplaceRule) =>
      rule.id === id ? this.withEnabled(rule, enabled) : rule);
  }

  /**
   * 批量启用/停用。
   * 只统计状态真正发生变化的条目，界面据此如实反馈，
   * 避免把「本来就已经启用」的规则算作本次操作的结果。
   * @returns 实际改变的条数。
   */
  async setEnabledBatch(context: Context, ids: number[], enabled: boolean): Promise<number> {
    if (ids.length === 0) {
      return 0;
    }
    const changedIds: number[] = [];
    const next = this.cachedRules.map((rule: ReplaceRule) => {
      if (ids.includes(rule.id) && rule.isEnabled !== enabled) {
        changedIds.push(rule.id);
        return this.withEnabled(rule, enabled);
      }
      return rule;
    });
    if (changedIds.length === 0) {
      return 0;
    }
    await ReplaceRuleDao.updateEnabledByIds_127(context, changedIds, enabled);
    this.cachedRules = next;
    return changedIds.length;
  }

  /**
   * 批量删除。
   * @returns 实际删除的条数，用于区分「没选中」与「选中项已不存在」。
   */
  async removeBatch(context: Context, ids: number[]): Promise<number> {
    if (ids.length === 0) {
      return 0;
    }
    const next = this.cachedRules.filter((rule: ReplaceRule) => !ids.includes(rule.id));
    const removed = this.cachedRules.length - next.length;
    if (removed === 0) {
      return 0;
    }
    await ReplaceRuleDao.deleteByIds(context, ids);
    this.cachedRules = next;
    return removed;
  }

  /** 批量移到当前排序下的最前或最后，方向规则同 moveToTop。 */
  async moveBatchToTop(context: Context, ids: number[]): Promise<number> {
    return this.moveBatchToEdge(context, ids, true);
  }

  /** 批量移到当前排序下的最后，方向规则同 moveToTop。 */
  async moveBatchToBottom(context: Context, ids: number[]): Promise<number> {
    return this.moveBatchToEdge(context, ids, false);
  }

  /**
   * 把选中规则整体移到数组一端，选中项之间的相对顺序保持不变。
   * 与单条 moveToEdge 一致：desc 模式下数组尾部对应视觉顶部，故取反。
   */
  async moveBatchToEdge(context: Context, ids: number[], toTop: boolean): Promise<number> {
    if (ids.length === 0) {
      return 0;
    }
    const selected = this.cachedRules.filter((rule: ReplaceRule) => ids.includes(rule.id));
    if (selected.length === 0) {
      return 0;
    }
    const rest = this.cachedRules.filter((rule: ReplaceRule) => !ids.includes(rule.id));
    const toArrayHead = this.sortMode === 'desc' ? !toTop : toTop;
    const next = toArrayHead ? selected.concat(rest) : rest.concat(selected);
    await this.writeOrders(context, next);
    return selected.length;
  }

  async remove(context: Context, id: number): Promise<void> {
    const next = this.cachedRules.filter((rule: ReplaceRule) => rule.id !== id);
    if (next.length === this.cachedRules.length) {
      return;
    }
    await ReplaceRuleDao.deleteByIds(context, [id]);
    this.cachedRules = next;
  }

  /**
   * 新建分组。
   *
   * 与上游 ReplaceRuleRepository.addGroup 一致：分组不单独存储，
   * 所以「新建分组」实际是把当前所有无分组的规则批量归入该组。
   * 组里没有规则时分组自然不存在，这正是上游的行为。
   */
  async addGroup(context: Context, group: string): Promise<void> {
    const name = group.trim();
    if (name.length === 0 || name === this.defaultGroup) {
      return;
    }
    const targets = await ReplaceRuleDao.noGroup(context);
    if (targets.length === 0) {
      return;
    }
    const updated: ReplaceRule[] = targets.map((item: ReplaceRule) => {
      const copy = this.copyRule(item);
      copy.group = name;
      return copy;
    });
    try {
      await ReplaceRuleDao.update(context, updated);
    } catch (error) {
      throw new Error(`分组创建失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const changed = new Map<number, string>();
    targets.forEach((item: ReplaceRule) => changed.set(item.id, name));
    this.cachedRules = this.cachedRules.map((rule: ReplaceRule) => {
      const nextGroup = changed.get(rule.id);
      return nextGroup === undefined ? rule : this.withGroup(rule, nextGroup);
    });
  }

  /**
   * 重命名分组，同时改写该分组下所有规则的 group 字段。
   * 目标是默认分组时不处理，避免与内置分组语义冲突。
   *
   * 与上游 upGroup 一致：先按 `group LIKE '%名字%'` 捞候选，再逐条拆分多值串，
   * 删旧名加新名后拼回。上游这里只用逗号拆分（`splitNotBlank(",")`），
   * 与 getGroups 用 [,;，；] 拆分并不一致，此处照抄。
   */
  async renameGroup(context: Context, oldName: string, newName: string): Promise<void> {
    const from = oldName.trim();
    const to = newName.trim();
    if (from.length === 0 || to.length === 0 || from === to ||
      from === this.defaultGroup || to === this.defaultGroup) {
      return;
    }
    if (this.getGroups().includes(to)) {
      throw new Error('分组名称已存在');
    }
    await this.rewriteGroups(context, from, to);
  }

  /**
   * 删除分组：把该分组从规则的 group 字段里摘掉，其余分组保留。
   * 与上游 delGroup 一致，同样只按逗号拆分。
   */
  async removeGroup(context: Context, group: string): Promise<void> {
    const name = group.trim();
    if (name.length === 0 || name === this.defaultGroup) {
      return;
    }
    await this.rewriteGroups(context, name, '');
  }

  /**
   * 把候选规则 group 里的 oldName 换成 newName（newName 为空表示删除该分组）。
   * 上游用 HashSet 去重后 TextUtils.join(",") 拼回，这里用数组去重再 join。
   */
  private async rewriteGroups(context: Context, oldName: string, newName: string): Promise<void> {
    const candidates = await ReplaceRuleDao.getByGroup(context, oldName);
    if (candidates.length === 0) {
      return;
    }
    const rewritten = new Map<number, string>();
    candidates.forEach((item: ReplaceRule) => {
      const parts = item.group.split(this.commaPattern);
      const kept: string[] = [];
      parts.forEach((part: string) => {
        const trimmed = part.trim();
        if (trimmed.length === 0 || trimmed === oldName) {
          return;
        }
        if (!kept.includes(trimmed)) {
          kept.push(trimmed);
        }
      });
      if (newName.length > 0 && !kept.includes(newName)) {
        kept.push(newName);
      }
      rewritten.set(item.id, kept.join(','));
    });
    const updated: ReplaceRule[] = [];
    candidates.forEach((item: ReplaceRule) => {
      const next = rewritten.get(item.id);
      if (next === undefined) {
        return;
      }
      const copy = this.copyRule(item);
      copy.group = next;
      updated.push(copy);
    });
    try {
      await ReplaceRuleDao.update(context, updated);
    } catch (error) {
      throw new Error(`分组改写失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.cachedRules = this.cachedRules.map((rule: ReplaceRule) => {
      const nextGroup = rewritten.get(rule.id);
      return nextGroup === undefined ? rule : this.withGroup(rule, nextGroup);
    });
  }

  /**
   * 把规则移到当前排序下的最前。
   * order 恒等于数组下标，因此「新的在前」（desc）模式下移到数组末尾才是视觉最前。
   */
  async moveToTop(context: Context, id: number): Promise<void> {
    await this.moveToEdge(context, id, true);
  }

  /** 把规则移到当前排序下的最后，方向规则同 moveToTop。 */
  async moveToBottom(context: Context, id: number): Promise<void> {
    await this.moveToEdge(context, id, false);
  }

  /**
   * 拖拽排序：把 from 位置的规则挪到 to 位置。
   *
   * 参数用「视觉下标」而不是数组下标：列表可能被搜索或分组筛选过，
   * 界面拿到的是筛选结果里的位置，这里先按 id 换算回存储数组的真实位置，
   * 避免筛选态下拖拽改错规则。
   *
   * 与上游 BaseRuleViewModel.moveItemInList() 语义一致：移除后插入，
   * 返回 false 表示下标越界或规则已不存在，界面不必刷新。
   */
  async moveRule(context: Context, fromId: number, toId: number): Promise<boolean> {
    const rules = this.cachedRules;
    const fromIndex = rules.findIndex((rule: ReplaceRule) => rule.id === fromId);
    const toIndex = rules.findIndex((rule: ReplaceRule) => rule.id === toId);
    if (fromIndex < 0 || toIndex < 0 || fromIndex === toIndex) {
      return false;
    }
    const next = [...rules];
    const moved = next.splice(fromIndex, 1)[0];
    next.splice(toIndex, 0, moved);
    await this.writeOrders(context, next);
    return true;
  }

  /**
   * 拖拽排序（上游语义）：把 draggedId 挪到 anchorId 的前一位或后一位。
   *
   * 与 ReplaceRuleRepository.kt:212-226 moveReplaceRule 逐行对应：先摘掉被拖项，
   * 再在剩余列表里找 anchor 的下标，afterAnchor 为真插到 anchor 之后、否则插到之前，
   * 最后按下标重写 order。anchor 找不到时返回 false，界面不必刷新。
   */
  async moveByAnchor(context: Context, draggedId: number, anchorId: number,
    afterAnchor: boolean): Promise<boolean> {
    const rules = this.cachedRules;
    const draggedIndex = rules.findIndex((rule: ReplaceRule) => rule.id === draggedId);
    if (draggedIndex < 0) {
      return false;
    }
    const remaining: ReplaceRule[] = [...rules];
    const dragged = remaining.splice(draggedIndex, 1)[0];
    const anchorIndex = remaining.findIndex((rule: ReplaceRule) => rule.id === anchorId);
    if (anchorIndex < 0) {
      return false;
    }
    const insertIndex = Math.min(Math.max(anchorIndex + (afterAnchor ? 1 : 0), 0), remaining.length);
    remaining.splice(insertIndex, 0, dragged);
    await this.writeOrders(context, remaining);
    return true;
  }

  /**
   * 按给定的 id 顺序重排。
   * 与上游 MoveReplaceRule 一致：先按 id 序列重排内存副本，再按数组下标重写 order。
   * 传入的 id 只覆盖部分规则时，未列出的规则保持原相对顺序追加在后面。
   * 返回 false 表示最终顺序与原顺序一致，界面不必刷新。
   */
  async reorder(context: Context, orderedIds: number[]): Promise<boolean> {
    if (orderedIds.length === 0) {
      return false;
    }
    const rules = this.cachedRules;
    const next: ReplaceRule[] = [];
    orderedIds.forEach((id: number) => {
      const found = rules.find((rule: ReplaceRule) => rule.id === id);
      if (found !== undefined && !next.includes(found)) {
        next.push(found);
      }
    });
    rules.forEach((rule: ReplaceRule) => {
      if (!next.includes(rule)) {
        next.push(rule);
      }
    });
    const changed = next.some((rule: ReplaceRule, index: number) => rules[index]?.id !== rule.id);
    if (!changed) {
      return false;
    }
    await this.writeOrders(context, next);
    return true;
  }

  /**
   * 单条移到一端。
   * 与上游 toTop/toBottom 一致：不改动其他规则，只把本条的 order 设成
   * 全表最小 - 1（移到数组头部）或全表最大 + 1（移到数组尾部），
   * 其余规则的 order 保持不变，下次整表重排时再收敛。
   */
  private async moveToEdge(context: Context, id: number, toTop: boolean): Promise<void> {
    const rules = this.cachedRules;
    const index = rules.findIndex((rule: ReplaceRule) => rule.id === id);
    if (index < 0) {
      return;
    }
    // desc 模式下数组尾部对应视觉顶部，故取反。
    const toArrayHead = this.sortMode === 'desc' ? !toTop : toTop;
    let minOrder = Number.MAX_SAFE_INTEGER;
    let maxOrder = Number.MIN_SAFE_INTEGER;
    rules.forEach((rule: ReplaceRule) => {
      if (rule.order < minOrder) {
        minOrder = rule.order;
      }
      if (rule.order > maxOrder) {
        maxOrder = rule.order;
      }
    });
    const targetOrder = toArrayHead ? minOrder - 1 : maxOrder + 1;
    const moved = this.withOrder(rules[index], targetOrder);
    const next = rules.map((rule: ReplaceRule) => rule.id === id ? moved : rule);
    await ReplaceRuleDao.updateOrder(context, id, targetOrder);
    this.cachedRules = next;
  }

  /**
   * 批量导入规则。
   *
   * 去重口径：同 id 或同 pattern 视为同一条规则，命中时保留已有规则的 id 与 order，
   * 用导入内容覆盖其余字段。这样重复导入同一份文件不会产生副本，
   * 也符合 Android 以 pattern 判断「是否同一条规则」的 hasChanged 语义。
   *
   * @returns 新增条数与更新条数，供界面如实反馈。
   */
  async importRules(context: Context, incoming: ReplaceRule[]): Promise<ReplaceRuleImportOutcome> {
    if (incoming.length === 0) {
      return { added: 0, updated: 0 };
    }
    const next = [...this.cachedRules];
    let added: number = 0;
    let updated: number = 0;
    incoming.forEach((rule: ReplaceRule) => {
      const index = next.findIndex((item: ReplaceRule) => item.id === rule.id || item.pattern === rule.pattern);
      if (index >= 0) {
        const existing = next[index];
        const merged = this.copyRule(rule);
        merged.id = existing.id;
        merged.order = existing.order;
        next[index] = merged;
        updated += 1;
      } else {
        const created = this.copyRule(rule);
        created.order = next.length;
        next.push(created);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: 0, updated: 0 };
    }
    try {
      await ReplaceRuleDao.insert(context, next);
    } catch (error) {
      throw new Error(`替换规则导入失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.cachedRules = next;
    return { added: added, updated: updated };
  }

  /** 导出为与本项目导入格式一致的 JSON 文本；只导出给定规则。 */
  exportRules(rules: ReplaceRule[]): string {
    const ordered = rules.map((rule: ReplaceRule, index: number) => {
      const copy = this.copyRule(rule);
      copy.order = index;
      return copy;
    });
    return JSON.stringify(ordered, null, 2);
  }

  /**
   * 弹出文件选择器读取规则文件文本。
   * 用户取消时返回空字符串，由调用方区分「取消」与「读取失败」。
   * 文件上限 8 MB：规则文本通常只有几十 KB，超限说明选错了文件。
   * 注意：选择器返回的是 docs:// 授权 URI，必须先 openSync 拿到 fd 再读，
   * 直接对 URI 调 readTextSync 在部分设备上会失败。
   */
  async pickImportFile(context: Context): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['替换规则|.json', '文本规则|.txt'];
    options.maxSelectNumber = 1;
    const uris = await new picker.DocumentViewPicker(context).select(options);
    const uri = uris[0];
    if (uri === undefined) {
      return '';
    }
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const size = fileIo.statSync(source.fd).size;
      if (size <= 0) {
        throw new Error('规则文件为空');
      }
      if (size > this.maximumImportBytes) {
        throw new Error('规则文件超过 8 MB');
      }
      const buffer = new ArrayBuffer(size);
      const read = fileIo.readSync(source.fd, buffer);
      const decoder = util.TextDecoder.create('utf-8');
      return decoder.decodeToString(new Uint8Array(buffer.slice(0, read)));
    } finally {
      fileIo.closeSync(source);
    }
  }

  /**
   * 弹出保存对话框写入导出文本。
   * @returns 是否真的写入了文件；用户取消返回 false。
   */
  async saveExportFile(context: Context, content: string): Promise<boolean> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`replaceRules-${Date.now()}.json`];
    options.fileSuffixChoices = ['JSON 规则|.json'];
    const uris = await new picker.DocumentViewPicker(context).save(options);
    const uri = uris[0];
    if (uri === undefined) {
      return false;
    }
    // 内容直接传字符串，由底层按 UTF-8 编码，避免 Uint8Array 导出触发 13900020（EINVAL）。
    const target = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(target.fd, content);
    } finally {
      fileIo.closeSync(target);
    }
    return true;
  }

  applyContent(book: Book, chapterTitle: string, content: string): string {
    // 同步入口只跑非正则规则：正则要进 worker 计时，走 applyContentWithResultAsync。
    if (!this.isBookEnabled(book)) {
      return content;
    }
    return this.applyContentForLength(book, content);
  }

  /**
   * 对样例文本试跑当前启用的规则，用于编辑页的「测试」按钮。
   * 与 applyContentWithResult 保持同一执行口径：先按行 trim 归一化，再按 order 顺序逐条应用。
   * 这里刻意不传 Book：测试时用户关心的是规则本身的效果，
   * 用书籍作用域过滤会让「为什么这条没生效」变得难以解释。
   * @returns 每条规则是否真的改变了文本，以及最终的文本。
   */
  previewContent(source: string): ReplaceRulePreviewResult {
    let result = this.normalizeLines(source);
    const lines: ReplaceRulePreviewLine[] = [];
    this.cachedRules
      .filter((rule: ReplaceRule) => rule.isEnabled && rule.scopeContent && rule.pattern.length > 0)
      .forEach((rule: ReplaceRule) => {
        const before = result;
        try {
          const replaced = rule.isRegex
            ? result.replace(new RegExp(rule.pattern, 'g'), rule.replacement)
            : result.split(rule.pattern).join(rule.replacement);
          result = replaced;
        } catch (_) {
          // 无效正则不改变文本，在结果里标为未生效，让用户看到是规则本身有问题。
        }
        lines.push({
          ruleId: rule.id,
          name: rule.name.length > 0 ? rule.name : rule.pattern,
          changed: result !== before
        });
      });
    return { text: result, lines: lines };
  }

  /** 与 applyContent 相同的行归一化：逐行 trim 后用 \n 连接。 */
  normalizeLines(source: string): string {
    return source.split(/\r?\n/).map((line: string) => line.trim()).join('\n');
  }

  applyContentWithResult(book: Book, chapterTitle: string, content: string): ReplaceRuleApplyResult {
    if (!this.isBookEnabled(book)) {
      return { text: content, effectiveRuleIds: [] };
    }
    const rules = this.cachedRules.filter((rule: ReplaceRule) =>
      rule.isEnabled && rule.scopeContent && this.matchesBook(rule, book));
    let result = content.split(/\r?\n/).map((line: string) => line.trim()).join('\n');
    const effectiveRuleIds: number[] = [];
    for (const rule of rules) {
      if (rule.pattern.length === 0) {
        continue;
      }
      try {
        const replaced = rule.isRegex
          ? result.replace(new RegExp(rule.pattern, 'g'), rule.replacement)
          : result.split(rule.pattern).join(rule.replacement);
        if (replaced !== result) {
          result = replaced;
          effectiveRuleIds.push(rule.id);
        }
      } catch (_) {
        // 无效或当前运行时不支持的正则不改变正文，避免阅读中断。
      }
    }
    return { text: result, effectiveRuleIds: effectiveRuleIds };
  }
  async applyContentWithResultAsync(book: Book, chapterTitle: string, content: string):
    Promise<ReplaceRuleApplyResult> {
    if (!this.isBookEnabled(book)) {
      return { text: content, effectiveRuleIds: [] };
    }
    const rules = this.cachedRules.filter((rule: ReplaceRule) =>
      rule.isEnabled && rule.scopeContent && this.matchesBook(rule, book));
    if (rules.length === 0) {
      return { text: this.normalizeLines(content), effectiveRuleIds: [] };
    }
    const payload: ReplaceRuleWorkerInput[] = rules.map((rule: ReplaceRule) => {
      const input: ReplaceRuleWorkerInput = {
        id: rule.id,
        name: rule.name,
        pattern: rule.pattern,
        replacement: rule.replacement,
        isRegex: rule.isRegex,
        timeoutMillisecond: rule.timeoutMillisecond
      };
      return input;
    });
    let outcome: ReplaceRuleWorkerResult;
    const task = new taskpool.Task(applyReplaceRulesInWorker, content, payload);
    const handle = TaskHandle.start<ReplaceRuleWorkerResult>(task);
    ReplaceRuleRepository.activeHandle = handle;
    try {
      outcome = await handle.await();
    } catch (error) {
      if (error instanceof TaskCancelledError) {
        // 上游 `ContentProcessor.kt:209 catch (_: CancellationException) {}`：
        // 被取消不是规则出错，静默返回原文，不写日志、不停用规则、不弹提示。
        return { text: content, effectiveRuleIds: [] };
      }
      // worker 起不来（极旧设备或线程池打满）：退回同步口径，保证正文能显示。
      console.error(`[ReplaceRuleRepository] 替换净化 worker 执行失败: ${error}`);
      return this.applyContentWithResult(book, chapterTitle, content);
    } finally {
      if (ReplaceRuleRepository.activeHandle === handle) {
        ReplaceRuleRepository.activeHandle = undefined;
      }
    }    if (outcome.timedOutRuleIds.length > 0) {
      // 超时的规则自动停用并落库，对齐上游 ContentProcessor.kt:206-210。
      await this.disableTimedOutRules(outcome.timedOutRuleIds);
    }
    return { text: outcome.text, effectiveRuleIds: outcome.effectiveRuleIds };
  }

  /** 把超时规则停用并写库；没有注入 Context（如后台任务）时只改内存，下次启动按库里的旧值。 */
  private async disableTimedOutRules(ids: number[]): Promise<void> {
    const context = this.injectedContext;
    for (const id of ids) {
      if (context !== undefined) {
        try {
          await this.setEnabled(context, id, false);
          continue;
        } catch (error) {
          console.error(`[ReplaceRuleRepository] 停用超时规则失败: ${error}`);
        }
      }
      this.cachedRules = this.cachedRules.map((rule: ReplaceRule) =>
        rule.id === id ? this.withEnabled(rule, false) : rule);
    }
  }

  applyContentForLength(book: Book, content: string): string {
    if (!this.isBookEnabled(book)) {
      return content;
    }
    let result = content.split(/\r?\n/).map((line: string) => line.trim()).join('\n');
    const rules = this.cachedRules.filter((rule: ReplaceRule) =>
      rule.isEnabled && rule.scopeContent && !rule.isRegex && this.matchesBook(rule, book));
    for (const rule of rules) {
      if (rule.pattern.length > 0) {
        result = result.split(rule.pattern).join(rule.replacement);
      }
    }
    return result;
  }
  applyTitle(book: Book, title: string): string {
    let result = title.replace(/[\r\n]/g, '');
    // 章节标题的简繁转换放在净化之前：上游 BookChapter.getDisplayTitle 也是先
    // ChineseUtils.t2s/s2t 再逐条套替换规则（BookChapter.kt:110-116）。
    result = ChineseTextConverter.convert(result, this.chineseConverterType);
    if (!this.isBookEnabled(book)) {
      return result;
    }
    for (const rule of this.cachedRules) {
      if (!rule.isEnabled || !rule.scopeTitle || !this.matchesBook(rule, book) ||
        rule.pattern.length === 0) {
        continue;
      }
      try {
        const replaced = rule.isRegex
          ? result.replace(new RegExp(rule.pattern, 'g'), rule.replacement)
          : result.split(rule.pattern).join(rule.replacement);
        if (replaced.trim().length > 0) {
          result = replaced;
        }
      } catch (_) {
        // 标题规则失败时沿用上一步结果。
      }
    }
    return result;
  }
  private matchesBook(rule: ReplaceRule, book: Book): boolean {
    const scope = typeof rule.scope === 'string' ? rule.scope : '';
    const excludeScope = typeof rule.excludeScope === 'string' ? rule.excludeScope : '';
    const candidates: string[] = [book.title, book.isLocal ? 'loc_book' : ''];
    const inScope = scope.length === 0 || candidates.some((candidate: string) =>
      candidate.length > 0 && this.sqliteLike(scope, `%${candidate}%`));
    const excluded = excludeScope.length > 0 && candidates.some((candidate: string) =>
      candidate.length > 0 && this.sqliteLike(excludeScope, `%${candidate}%`));
    return inScope && !excluded;
  }

  /** 模拟 Android SQLite LIKE：%/_ 保留通配语义，默认仅 ASCII 大小写不敏感。 */
  private sqliteLike(value: string, pattern: string): boolean {
    let expression = '^';
    const normalizedPattern = this.asciiLower(pattern);
    for (let index = 0; index < normalizedPattern.length; index++) {
      const character = normalizedPattern.charAt(index);
      if (character === '%') {
        expression += '[\\s\\S]*';
      } else if (character === '_') {
        expression += '[\\s\\S]';
      } else {
        if ('\\\\^$.*+?()[]{}|'.includes(character)) {
          expression += '\\';
        }
        expression += character;
      }
    }
    expression += '$';
    try {
      return new RegExp(expression).test(this.asciiLower(value));
    } catch (_) {
      return false;
    }
  }

  private asciiLower(value: string): string {
    let result = '';
    for (let index = 0; index < value.length; index++) {
      const code = value.charCodeAt(index);
      result += code >= 65 && code <= 90 ? String.fromCharCode(code + 32) : value.charAt(index);
    }
    return result;
  }

  private isRule(value: ReplaceRule): boolean {
    return typeof value.id === 'number' && typeof value.name === 'string' &&
      typeof value.pattern === 'string' && typeof value.replacement === 'string' &&
      typeof value.scopeTitle === 'boolean' && typeof value.scopeContent === 'boolean' &&
      typeof value.isEnabled === 'boolean' && typeof value.isRegex === 'boolean';
  }

  private copyRule(rule: ReplaceRule): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: rule.group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: rule.scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: rule.isEnabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: rule.order
    };
  }

  private withEnabled(rule: ReplaceRule, enabled: boolean): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: rule.group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: rule.scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: enabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: rule.order
    };
  }

  private withGroup(rule: ReplaceRule, group: string): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: rule.scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: rule.isEnabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: rule.order
    };
  }

  /** 复制规则并改写作用范围标志，供历史数据迁移使用。 */
  private withScopeContent(rule: ReplaceRule, scopeContent: boolean): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: rule.group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: rule.isEnabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: rule.order
    };
  }

  /** 复制一条规则并把 order 换成给定值；用于排序类操作构造新对象。 */
  private withOrder(rule: ReplaceRule, order: number): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: rule.group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: rule.scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: rule.isEnabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: order
    };
  }
}
