/**
 * `BookshelfAutoGroupGateway` 的实现，逐行对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookshelfAutoGroupRepository.kt`（176 行）。
 *
 * 两个方法：
 * - `loadSource()`：取书架书（排除未上架、排除落在私密分组的书），按书名+作者排序，
 *   连同公开分组名一起交给调用方拼提示词。**私密分组的书一律不外发**。
 * - `applyPlan(plan, options)`：一个事务内建组 + 改归属，返回四项计数。
 *
 * 上游用 `Long` 位掩码做分组归属，本地 `groupId` 也是「逐位左移」分配，
 * 但 ArkTS 的 `&`/`|` 只保留低 32 位，而本地 id 会到 2^52 量级，
 * 所以本地一律用 `BookGroupRepository` 的「掩码加法 / 按位整除」口径：
 * - 掩码合成：`mask += groupId`（各 id 互不相同，加法等价于位或）
 * - 掩码判定：`Math.floor(mask / groupId) % 2 === 1`（等价于 `(mask & groupId) != 0`）
 * 这两条与 `data/BookGroupRepository.ets:333-353` 的实现完全一致。
 *
 * 改归属用 `BookDao.setBookGroup`（单列 UPDATE）而不是上游的整实体 update：
 * 上游 `bookDao.update(*updates)` 写全 36 列，本地若照抄就要手工复制整个 `BookEntity`，
 * 一旦漏列（本地还有 `format` 这样的扩展列）就会把别的列重置成默认值。
 * 单列 UPDATE 语义等价（只改 group），且不会碰其他列。
 */
import { common } from '@kit.AbilityKit';
import {
  BookshelfAutoGroupApplyResult, BookshelfAutoGroupBook, BookshelfAutoGroupErrorReason,
  BookshelfAutoGroupException, BookshelfAutoGroupIgnoredBook, BookshelfAutoGroupOptions,
  BookshelfAutoGroupPlan, BookshelfAutoGroupPlanGroup, BookshelfAutoGroupSource
} from '../../domain/model/BookshelfAutoGroup';
import { BookshelfAutoGroupGateway } from '../../domain/gateway/BookshelfAutoGroupGateway';
import { BookGroup } from '../../model/BookGroup';
import { BookEntity } from '../../data/entities/BookEntity';
import { BookDao } from '../../data/dao/BookDao';
import { BookGroupDao } from '../../data/dao/BookGroupDao';
import { RdbQuery } from '../../data/repository/RdbQuery';
import { appContext } from '../AppContext';

/** 上游 `MAX_INTRO_CHARS = 320`：简介截断长度。 */
const MAX_INTRO_CHARS: number = 320;

/** 上游 `MAX_USER_GROUPS = Long.SIZE_BITS`，即 64 位。本地 groupId 用双精度浮点，位宽按 53 计。 */
const MAX_USER_GROUPS: number = 53;

/** 上游 `Long.MIN_VALUE`：保留给私密分组的位，不能分配给公开分组。 */
const RESERVED_PRIVATE_BIT: number = -9223372036854775808;

/**
 * 上游 `BookGroup.isUserGroup()`：`groupId > 0 || groupId == Long.MIN_VALUE`。
 * 本地私密分组同样占 `RESERVED_PRIVATE_BIT`（`data/BookGroupRepository.ets` 的内置行）。
 */
function isUserGroup(group: BookGroup): boolean {
  return group.groupId > 0 || group.groupId === RESERVED_PRIVATE_BIT;
}

/** 上游 `Book.groupingIntro()`：customIntro 优先，其次 intro，再其次 listIntro；空白折叠后截 320 字。 */
function groupingIntro(entity: BookEntity): string {
  const source: string = entity.customIntro !== null && entity.customIntro.length > 0 ? entity.customIntro
    : (entity.intro !== null && entity.intro.length > 0 ? entity.intro
      : (entity.listIntro !== null ? entity.listIntro : ''));
  const collapsed: string = source.replace(/\s+/g, ' ');
  return collapsed.length > MAX_INTRO_CHARS ? collapsed.substring(0, MAX_INTRO_CHARS) : collapsed;
}

/** 上游 `Book.isNotShelf`：`type & BookType.notShelf != 0`，即位 1024。 */
function isNotShelf(entity: BookEntity): boolean {
  return (entity.type & 1024) !== 0;
}

/**
 * 把一组分组的 id 折成掩码。上游 `fold(0L) { mask, group -> mask or group.groupId }`；
 * 本地用加法（各 id 是 2 的幂，互不重叠，加法与位或等价且不受 32 位限制）。
 */
function maskOf(groups: BookGroup[]): number {
  let mask: number = 0;
  for (const group of groups) {
    mask += group.groupId;
  }
  return mask;
}

/** 掩码里是否含该位。上游 `book.group and mask != 0L`；本地用整除取余等价判定。 */
function maskHas(mask: number, groupId: number): boolean {
  if (groupId === 0) {
    return false;
  }
  return Math.floor(mask / groupId) % 2 === 1;
}

/**
 * 上游 `Book.group and privateGroupMask == 0L`：书不在任何私密分组里。
 * 本地 `maskHas` 只判单个位，这里遍历私密分组逐个判。
 */
function hasNoPrivateGroup(entity: BookEntity, privateGroups: BookGroup[]): boolean {
  for (const group of privateGroups) {
    if (maskHas(entity.group, group.groupId)) {
      return false;
    }
  }
  return true;
}

export class BookshelfAutoGroupGatewayImpl implements BookshelfAutoGroupGateway {
  /**
   * 上游 `loadSource()`。三处过滤顺序照抄：
   * 1. `isUserGroup()` 的分组才参与（内置虚拟分组如「本地未分组」不算）；
   * 2. `!isPrivate` 的分组名才作为「可复用分组」外发；
   * 3. 书先排 `isNotShelf`，再排「落在任一私密分组」，最后按书名+作者排序。
   */
  async loadSource(): Promise<BookshelfAutoGroupSource> {
    const context: common.Context = appContext();
    const allGroups: BookGroup[] = await BookGroupDao.all(context);
    const userGroups: BookGroup[] = allGroups.filter(isUserGroup);
    const publicGroups: BookGroup[] = userGroups.filter((group: BookGroup) => !group.isPrivate);
    const privateGroups: BookGroup[] = userGroups.filter((group: BookGroup) => group.isPrivate);
    const allBooks: BookEntity[] = await BookDao.getAll(context);

    const kept: BookEntity[] = [];
    for (const entity of allBooks) {
      if (isNotShelf(entity)) {
        continue;
      }
      if (!hasNoPrivateGroup(entity, privateGroups)) {
        continue;
      }
      kept.push(entity);
    }
    kept.sort((left: BookEntity, right: BookEntity) => {
      if (left.name !== right.name) {
        return left.name < right.name ? -1 : 1;
      }
      if (left.author !== right.author) {
        return left.author < right.author ? -1 : 1;
      }
      return 0;
    });

    const books: BookshelfAutoGroupBook[] = [];
    for (const entity of kept) {
      const names: string[] = await this.groupNamesOf(context, entity.group);
      books.push({
        bookUrl: entity.bookUrl,
        name: entity.name,
        author: entity.author,
        intro: groupingIntro(entity),
        kind: entity.customTag !== null && entity.customTag.length > 0 ? entity.customTag
          : (entity.kind !== null ? entity.kind : ''),
        currentGroupNames: names
      });
    }

    const existingGroupNames: string[] = [];
    for (const group of publicGroups) {
      if (group.groupName.length > 0) {
        existingGroupNames.push(group.groupName);
      }
    }
    return { books: books, existingGroupNames: existingGroupNames };
  }

  /**
   * 上游 `applyPlan(plan, options)`。整个流程在一个事务里：
   * 1. 先按 `plan` 解析出「真正要动的书」（书已不存在 / 增量模式下已有公开分组 → 跳过并计数）；
   * 2. 算出需要新建的分组数，超容量直接抛 `GroupCapacityExceeded`；
   * 3. 为每个分组分配 id（复用已有 → reusedGroupCount++；新建 → getUnusedId + removeGroup 清残位 + insert）；
   * 4. 逐书改归属：`(entity.group and privateGroupMask) or targetGroupId`，**只保留私密位、公开位整体替换**；
   * 5. 汇总四项计数。
   *
   * 顺序不能调：先解析书再建组，否则「计划里的组全是已删书」时会建出一堆空组。
   */
  async applyPlan(plan: BookshelfAutoGroupPlan,
    options: BookshelfAutoGroupOptions): Promise<BookshelfAutoGroupApplyResult> {
    const context: common.Context = appContext();
    let createdGroupCount: number = 0;
    let reusedGroupCount: number = 0;
    let skippedBookCount: number = 0;
    let updatedBookCount: number = 0;

    const ignoredFromPlan: BookshelfAutoGroupIgnoredBook[] =
      plan.ignoredBooks !== undefined ? plan.ignoredBooks : [];

    await RdbQuery.inTransaction(context, async () => {
      const allGroups: BookGroup[] = await BookGroupDao.all(context);
      const userGroups: BookGroup[] = allGroups.filter(isUserGroup);
      const privateGroups: BookGroup[] = userGroups.filter((group: BookGroup) => group.isPrivate);
      const publicGroups: BookGroup[] = userGroups.filter((group: BookGroup) => !group.isPrivate);
      const publicGroupMask: number = maskOf(publicGroups);

      // 按名字索引现有公开分组（上游 associateBy(BookGroup::groupName)）。
      const existingGroups: Map<string, BookGroup> = new Map<string, BookGroup>();
      for (const group of publicGroups) {
        existingGroups.set(group.groupName, group);
      }

      const incrementalOnly: boolean = options.incrementalOnly === true;

      // 步骤 1：解析出真正要动的书。先解析再建组，避免为「全是已删书」的计划建空组。
      const applicableGroups: BookshelfAutoGroupPlanGroup[] = [];
      const applicableBooks: BookEntity[][] = [];
      for (const group of plan.groups) {
        const entities: BookEntity[] = [];
        for (const plannedBook of group.books) {
          const entity: BookEntity | undefined = await BookDao.getBook(context, plannedBook.bookUrl);
          // 上游注释：用户可能在分析之后已经手工分组，所以这里要重新判一次归属。
          const shouldSkip: boolean = entity === undefined
            || (incrementalOnly && publicGroupMask !== 0 && maskHas(entity.group, publicGroupMask));
          if (shouldSkip) {
            skippedBookCount++;
            continue;
          }
          entities.push(entity as BookEntity);
        }
        if (entities.length > 0) {
          applicableGroups.push(group);
          applicableBooks.push(entities);
        }
      }

      // 步骤 2：容量预检。上游用 distinct() 后数「不在 existingGroups 里的名字」。
      const newNames: string[] = [];
      for (const group of applicableGroups) {
        if (!existingGroups.has(group.name) && newNames.indexOf(group.name) < 0) {
          newNames.push(group.name);
        }
      }
      const occupiedGroupBits: number = userGroups.length;
      const availableGroupBits: number = Math.max(0, MAX_USER_GROUPS - occupiedGroupBits);
      if (newNames.length > availableGroupBits) {
        throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.GroupCapacityExceeded);
      }

      // 步骤 3：按 group.key 分配目标 id（上游 `applicableGroups.associate { group.key to groupId }`）。
      const targetGroupIds: Map<string, number> = new Map<string, number>();
      const maxOrder: number = await BookGroupDao.maxOrder(context);
      let nextOrder: number = maxOrder + 1;
      for (const group of applicableGroups) {
        const existing: BookGroup | undefined = existingGroups.get(group.name);
        let groupId: number;
        if (existing !== undefined) {
          reusedGroupCount++;
          groupId = existing.groupId;
        } else {
          const newGroupId: number = await BookGroupDao.getUnusedId(context);
          // 上游注释：0 表示 64 位全占满；Long.MIN_VALUE 是私密分组的保留位，不能给公开分组。
          if (newGroupId === 0 || newGroupId === RESERVED_PRIVATE_BIT) {
            throw new BookshelfAutoGroupException(BookshelfAutoGroupErrorReason.GroupCapacityExceeded);
          }
          const newGroup: BookGroup = {
            groupId: newGroupId,
            groupName: group.name,
            order: nextOrder,
            show: true,
            enableRefresh: true,
            bookSort: -1,
            isPrivate: false
          };
          nextOrder++;
          // 上游注释：复用历史 id 之前先清掉旧归属，否则新组一建出来就带着上一轮的书。
          await BookDao.removeGroup(context, newGroupId);
          await BookGroupDao.insert(context, [newGroup]);
          existingGroups.set(group.name, newGroup);
          createdGroupCount++;
          groupId = newGroupId;
        }
        targetGroupIds.set(group.key, groupId);
      }

      // 步骤 4：逐书改归属。上游 `(entity.group and privateGroupMask) or targetGroupId`。
      for (let index = 0; index < applicableGroups.length; index++) {
        const group: BookshelfAutoGroupPlanGroup = applicableGroups[index];
        const targetGroupId: number | undefined = targetGroupIds.get(group.key);
        if (targetGroupId === undefined) {
          continue;
        }
        const entities: BookEntity[] = applicableBooks[index];
        for (const entity of entities) {
          // 只保留私密位（本地用逐位判定累加），公开位整体替换成目标分组。
          let updatedGroup: number = 0;
          for (const privateGroup of privateGroups) {
            if (maskHas(entity.group, privateGroup.groupId)) {
              updatedGroup += privateGroup.groupId;
            }
          }
          updatedGroup += targetGroupId;
          if (entity.group !== updatedGroup) {
            await BookDao.setBookGroup(context, entity.bookUrl, updatedGroup);
            updatedBookCount++;
          }
        }
      }
    });

    // 步骤 5：汇总。上游 `ignoredBookCount = plan.ignoredBooks.size + skippedBookCount`。
    return {
      createdGroupCount: createdGroupCount,
      reusedGroupCount: reusedGroupCount,
      updatedBookCount: updatedBookCount,
      ignoredBookCount: ignoredFromPlan.length + skippedBookCount
    };
  }

  /** 上游 `groupDao.getGroupNames(book.group)`，过滤掉空名。 */
  private async groupNamesOf(context: common.Context, mask: number): Promise<string[]> {
    const raw: (string | undefined)[] = await BookGroupDao.getGroupNames(context, mask);
    const names: string[] = [];
    for (const name of raw) {
      if (name !== undefined && name.length > 0) {
        names.push(name);
      }
    }
    return names;
  }
}
