import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { TxtTocRule } from '../../../main/ets/model/TxtTocRule';
import { TxtTocRuleDao } from '../../../main/ets/data/dao/TxtTocRuleDao';
import { TxtTocRuleRepository } from '../../../main/ets/data/repository/TxtTocRuleRepository';
import { RdbQuery, RdbValue } from '../../../main/ets/data/repository/RdbQuery';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 复现设备上备份导入时 `Capability not support.` 的现场。
 *
 * 已知事实（错误.txt E-042）：
 *   - 单条 insert（含布尔 enable）成功，RdbBinding 用例已证；
 *   - 真实备份 txtTocRule.json 有 41 条，导入到第 11 个条目时抛错。
 * 因此怀疑点在「同一事务里批量 executeSql」而不是单条绑定。
 * 这里按 41 条规模逐级加压，把临界点测出来。
 */

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

function ruleOf(index: number): TxtTocRule {
  const value: TxtTocRule = {
    id: 980000 + index,
    name: '批量测试规则' + index,
    chapterRule: '^第' + index + '章',
    volumeRule: '',
    example: '第一章 测试',
    serialNumber: index,
    enable: index % 2 === 0
  };
  return value;
}

function rulesOf(count: number): TxtTocRule[] {
  const list: TxtTocRule[] = [];
  for (let index = 0; index < count; index++) {
    list.push(ruleOf(index));
  }
  return list;
}

export default function rdbBatchTest(): void {
  describe('RdbBatch', (): void => {
    it('同一事务内连续写 5 条', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const sql = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
      let message = '';
      try {
        await RdbQuery.inTransaction(context, async (): Promise<void> => {
          for (let index = 0; index < 5; index++) {
            const rule = ruleOf(index);
            const args: RdbValue[] = [rule.id, rule.name, rule.chapterRule, rule.volumeRule,
              rule.example ?? null, rule.serialNumber, rule.enable];
            await RdbQuery.execute(context, sql, args);
          }
        });
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBatch: 5 条 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` >= 980000 and `id` < 981000');
      expect(message.length).assertEqual(0);
    });

    it('同一事务内连续写 41 条', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const sql = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
      let message = '';
      try {
        await RdbQuery.inTransaction(context, async (): Promise<void> => {
          for (let index = 0; index < 41; index++) {
            const rule = ruleOf(index);
            const args: RdbValue[] = [rule.id, rule.name, rule.chapterRule, rule.volumeRule,
              rule.example ?? null, rule.serialNumber, rule.enable];
            await RdbQuery.execute(context, sql, args);
          }
        });
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBatch: 41 条 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` >= 980000 and `id` < 981000');
      expect(message.length).assertEqual(0);
    });

    it('TxtTocRuleDao.insert 批量 41 条', 0, async (): Promise<void> => {
      const context = await resolveContext();
      let message = '';
      try {
        await TxtTocRuleDao.insert(context, rulesOf(41));
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBatch: Dao.insert 41 条 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` >= 980000 and `id` < 981000');
      expect(message.length).assertEqual(0);
    });

    it('appContainer().txtTocRule.importRules 空数组不报错', 0, async (): Promise<void> => {
      const context = await resolveContext();
      let message = '';
      try {
        await appContainer().txtTocRule.load(context);
        await appContainer().txtTocRule.importRules(context, []);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBatch: importRules 空数组 -> ' + (message.length === 0 ? '成功' : message));
      expect(message.length).assertEqual(0);
    });
  });
}
