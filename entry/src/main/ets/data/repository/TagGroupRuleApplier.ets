import { Context } from '@kit.AbilityKit';
import { BookEntity } from '../entities/BookEntity';
import { BookDao } from '../dao/BookDao';
import { BookGroupDao } from '../dao/BookGroupDao';
import { TagGroupRuleDao } from '../dao/TagGroupRuleDao';
import { BookGroup } from '../../model/BookGroup';
import { TagGroupRule } from '../../model/TagGroupRule';

interface CompiledTagRule {
  groupName: string;
  regex: RegExp;
}

/**
 * 在**已开启的事务内**按标签分组规则重算全部书的分组掩码。
 *
 * 对应上游 `TagGroupRuleApplier.applyInCurrentTransaction()` →
 * `help/book/BookExtensions.kt:444-501 applyTagGroupRules(books, rules, groupDao, bookDao)`。
 *
 * 与 `TagGroupRuleSync.apply` 的分工：那个是「导入书时对给定的一批书算增量、不落库」，
 * 只认已存在的分组；这个是「规则变更后整表重算、直接落库」，并且**按上游语义对规则里
 * 尚未存在的分组自动建组**（上游 `groupDao.getByName(...) ?: run { getUnusedId() + insert }`）。
 *
 * 掩码合成方式与上游不同：上游 `finalGroup = book.group or newGroupMask`，本地因为
 * groupId 逐位左移分配、几十个分组后就超出 ArkTS 位运算的 32 位，一律用加法合成
 * （`finalGroup += groupId`），并先用 `Math.floor(mask / groupId) % 2 === 1` 判该组是否
 * 已在掩码里，保证同一条规则重复命中不会把同一位加两次。语义上仍是「只加不减」。
 *
 * 调用方负责事务边界与事务后的 `BookGroupRepository.reload`：本方法只用 DAO 直读直写，
 * 不碰仓储缓存。
 */
export class TagGroupRuleApplier {
  static async applyInCurrentTransaction(context: Context): Promise<void> {
    const rules: TagGroupRule[] = await TagGroupRuleDao.getAll(context);
    if (rules.length === 0) { return; }
    // 空表达式会匹配一切，等价上游不会产生的脏规则，直接跳过（上游 mapNotNull 也会丢弃编译失败项）。
    const compiled: CompiledTagRule[] = [];
    for (const rule of rules) {
      if (rule.pattern.length === 0) { continue; }
      try {
        compiled.push({ groupName: rule.groupName, regex: new RegExp(rule.pattern) });
      } catch (_) {
        // 正则不合法的规则整条跳过，与上游 mapNotNull 丢弃编译失败项一致。
      }
    }
    if (compiled.length === 0) { return; }

    // groupName -> groupId：查不到就按上游语义建一个只有 groupId 与 groupName 的分组
    // （其余列走 BookGroup.kt 的默认值：order = 0、enableRefresh = true、show = true、
    //  bookSort = -1、isPrivate = false）。
    const groupIds: Map<string, number> = new Map<string, number>();
    for (const item of compiled) {
      if (groupIds.has(item.groupName)) { continue; }
      const existing: BookGroup | undefined = await BookGroupDao.getByName(context, item.groupName);
      if (existing !== undefined) {
        groupIds.set(item.groupName, existing.groupId);
        continue;
      }
      const newId: number = await BookGroupDao.getUnusedId(context);
      const created: BookGroup = {
        groupId: newId,
        groupName: item.groupName,
        cover: undefined,
        order: 0,
        enableRefresh: true,
        show: true,
        bookSort: -1,
        isPrivate: false
      };
      await BookGroupDao.insert(context, [created]);
      groupIds.set(item.groupName, newId);
    }

    const books: BookEntity[] = await BookDao.getAll(context);
    const updated: BookEntity[] = [];
    for (const book of books) {
      const tags: string[] = TagGroupRuleApplier.displayTags(book);
      let finalGroup: number = book.group;
      for (const item of compiled) {
        if (!tags.some((tag: string) => item.regex.test(tag))) { continue; }
        const groupId: number | undefined = groupIds.get(item.groupName);
        if (groupId === undefined || groupId <= 0) { continue; }
        // 该分组已在掩码里就不再累加；内置分组（负 groupId）不在 compiled 的 groupName 上，
        // 所以原掩码里的内置位原样保留，等价上游 `book.group or newGroupMask`。
        if (Math.floor(finalGroup / groupId) % 2 === 1) { continue; }
        finalGroup += groupId;
      }
      // 只加不减：手动指定的分组不会被规则抹掉。上游同款注释：
      // "Tag rules only add matching groups; manually assigned groups are preserved."
      if (finalGroup !== book.group) {
        book.group = finalGroup;
        updated.push(book);
      }
    }
    if (updated.length > 0) {
      await BookDao.update(context, updated);
    }
  }

  /**
   * 上游 `Book.getDisplayTagList()`（`help/book/BookExtensions.kt:149-150`）：
   * `getCustomTagList() + getSourceTagList()` 去重，两个列表都按 `,` 与换行切分、去空。
   */
  private static displayTags(book: BookEntity): string[] {
    const result: string[] = [];
    const sources: string[] = [book.customTag ?? '', book.kind ?? ''];
    for (const raw of sources) {
      for (const part of raw.split(/[,\n]/)) {
        const tag: string = part.trim();
        if (tag.length > 0 && !result.includes(tag)) { result.push(tag); }
      }
    }
    return result;
  }
}
