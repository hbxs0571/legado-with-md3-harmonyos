import { Context } from '@kit.AbilityKit';
import { BookGroupMutationGateway } from '../../domain/gateway/BookGroupMutationGateway';
import { BookGroupUpdate, NewBookGroup, TagGroupRuleUpdate } from '../../domain/model/BookGroupMutation';
import { BookGroup } from '../../model/BookGroup';
import { TagGroupRule } from '../../model/TagGroupRule';
import { BookDao } from '../../data/dao/BookDao';
import { BookGroupDao } from '../../data/dao/BookGroupDao';
import { TagGroupRuleDao } from '../../data/dao/TagGroupRuleDao';
import { TagGroupRuleApplier } from '../../data/repository/TagGroupRuleApplier';
import { RdbQuery } from '../../data/repository/RdbQuery';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

/**
 * 分组增删改与标签分组规则变更，逐条对齐上游
 * `data/repository/BookGroupMutationRepository.kt`。
 *
 * 五个写方法都在一个事务里完成「改分组 / 改规则 / 按规则重算书的分组掩码」，
 * 对应上游的 `database.withTransaction { }`。事务提交后强制重读分组缓存：
 * `applyInCurrentTransaction` 可能自动建了新分组，缓存不刷新的话页面上的分组
 * 列表与 `maskFromNames` 都会用旧数据算。
 */
export class BookGroupMutationGatewayImpl implements BookGroupMutationGateway {
  async addGroup(group: NewBookGroup): Promise<void> {
    // 正则合法性在开事务前预检，非法直接抛给界面，与上游 `group.pattern?.let(::Regex)` 一致。
    if (group.pattern !== undefined && group.pattern.trim().length > 0) {
      new RegExp(group.pattern);
    }
    const context: Context = appContext();
    await RdbQuery.inTransaction(context, async () => {
      const groupId: number = await BookGroupDao.getUnusedId(context);
      const order: number = (await BookGroupDao.maxOrder(context)) + 1;
      const bookGroup: BookGroup = {
        groupId: groupId,
        groupName: group.groupName,
        cover: group.cover,
        order: order,
        enableRefresh: group.enableRefresh,
        // 上游构造 BookGroup 时不传 show，取实体默认值 true。
        show: true,
        bookSort: group.bookSort,
        isPrivate: group.isPrivate
      };
      // 上游原文：`if (groupDao.getByID(groupId) == null) database.bookDao.removeGroup(groupId)`。
      // getUnusedId 返回的位一定没被占用，这条分支在正常数据上不会命中；照抄是为了
      // 在库里有异常行（例如手工写入了该位）时先把这个位的残留归属清干净。
      const occupied: BookGroup | undefined = await BookGroupDao.getByID(context, groupId);
      if (occupied === undefined) {
        await BookDao.removeGroup(context, groupId);
      }
      await BookGroupDao.insert(context, [bookGroup]);
      if (group.pattern !== undefined && group.pattern.trim().length > 0) {
        const rule: TagGroupRule = {
          // 上游 TagGroupRule.id 默认 System.currentTimeMillis()。
          id: Date.now(),
          pattern: group.pattern,
          groupName: group.groupName,
          order: await TagGroupRuleDao.maxOrder(context)
        };
        await TagGroupRuleDao.insert(context, [rule]);
        await TagGroupRuleApplier.applyInCurrentTransaction(context);
      }
    });
    await appContainer().bookGroup.reload(context);
  }

  async saveGroup(bookGroup: BookGroupUpdate, ruleToSave: TagGroupRuleUpdate | undefined,
    ruleIdToDelete: number | undefined): Promise<void> {
    if (ruleToSave !== undefined && ruleToSave.pattern.trim().length > 0) {
      new RegExp(ruleToSave.pattern);
    }
    const context: Context = appContext();
    await RdbQuery.inTransaction(context, async () => {
      await BookGroupDao.update(context, [this.toGroupEntity(bookGroup)]);
      if (ruleToSave !== undefined) {
        await this.upsertTagGroupRule(context, ruleToSave);
      }
      if (ruleIdToDelete !== undefined) {
        const existing: TagGroupRule | undefined = await TagGroupRuleDao.getById(context, ruleIdToDelete);
        if (existing !== undefined) {
          await TagGroupRuleDao.delete(context, [existing]);
        }
      }
      if (ruleToSave !== undefined || ruleIdToDelete !== undefined) {
        await TagGroupRuleApplier.applyInCurrentTransaction(context);
      }
    });
    await appContainer().bookGroup.reload(context);
  }

  async saveTagGroupRule(rule: TagGroupRuleUpdate): Promise<void> {
    new RegExp(rule.pattern);
    const context: Context = appContext();
    await RdbQuery.inTransaction(context, async () => {
      await this.upsertTagGroupRule(context, rule);
      await TagGroupRuleApplier.applyInCurrentTransaction(context);
    });
    await appContainer().bookGroup.reload(context);
  }

  async deleteTagGroupRule(ruleId: number): Promise<void> {
    const context: Context = appContext();
    await RdbQuery.inTransaction(context, async () => {
      const existing: TagGroupRule | undefined = await TagGroupRuleDao.getById(context, ruleId);
      if (existing !== undefined) {
        await TagGroupRuleDao.delete(context, [existing]);
      }
      await TagGroupRuleApplier.applyInCurrentTransaction(context);
    });
    await appContainer().bookGroup.reload(context);
  }

  async deleteGroup(groupId: number): Promise<void> {
    const context: Context = appContext();
    await RdbQuery.inTransaction(context, async () => {
      const group: BookGroup | undefined = await BookGroupDao.getByID(context, groupId);
      if (group === undefined) { return; }
      const rule: TagGroupRule | undefined = await TagGroupRuleDao.getByGroupName(context, group.groupName);
      if (rule !== undefined) {
        await TagGroupRuleDao.delete(context, [rule]);
      }
      await BookDao.removeGroup(context, groupId);
      await BookGroupDao.delete(context, [group]);
    });
    await appContainer().bookGroup.reload(context);
  }

  /**
   * 上游 `private suspend fun upsertTagGroupRule(rule: TagGroupRuleUpdate)`：
   * 按 groupName 查已有规则，命中则按原 id 更新，否则插入新行。
   */
  private async upsertTagGroupRule(context: Context, rule: TagGroupRuleUpdate): Promise<void> {
    const existing: TagGroupRule | undefined = await TagGroupRuleDao.getByGroupName(context, rule.groupName);
    if (existing !== undefined) {
      const updated: TagGroupRule = {
        id: existing.id,
        pattern: rule.pattern,
        groupName: rule.groupName,
        order: rule.order
      };
      await TagGroupRuleDao.update(context, [updated]);
      return;
    }
    const created: TagGroupRule = {
      id: rule.id,
      pattern: rule.pattern,
      groupName: rule.groupName,
      order: rule.order
    };
    await TagGroupRuleDao.insert(context, [created]);
  }

  /** 上游 `BookGroupUpdate.toEntity()`：8 字段一一对应。 */
  private toGroupEntity(update: BookGroupUpdate): BookGroup {
    return {
      groupId: update.groupId,
      groupName: update.groupName,
      cover: update.cover,
      order: update.order,
      enableRefresh: update.enableRefresh,
      show: update.show,
      bookSort: update.bookSort,
      isPrivate: update.isPrivate
    };
  }
}
