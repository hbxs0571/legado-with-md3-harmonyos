import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { TxtTocRule } from '../../../main/ets/model/TxtTocRule';
import { TxtTocRuleDao } from '../../../main/ets/data/dao/TxtTocRuleDao';
import { RdbQuery, RdbValue } from '../../../main/ets/data/repository/RdbQuery';

/**
 * 钉住 relationalStore 的参数绑定能力边界。
 *
 * 起因：设备上导入备份时在 `TxtTocRuleDao.insert` 抛
 * `事务执行失败：Capability not support.`（见 错误.txt E-042）。
 * 候选原因是布尔值直接绑进 SQL —— 旧实现写的是 `enable ? 1 : 0`，
 * 改成 DAO 后按实体原样传了 boolean。这里逐种类型试一遍，
 * 用实测结果判定，不靠推断。
 */

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 造一条合法规则，id 用大数避开真实数据。 */
function ruleOf(id: number, enable: boolean): TxtTocRule {
  const value: TxtTocRule = {
    id: id,
    name: '绑定能力测试规则',
    chapterRule: '^第[0-9]+章',
    volumeRule: '',
    example: '第一章 测试',
    serialNumber: 9999,
    enable: enable
  };
  return value;
}

export default function rdbBindingTest(): void {
  describe('RdbBinding', (): void => {
    it('布尔值直接作为绑定参数', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const sql = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
      const args: RdbValue[] = [990001, '布尔绑定测试', '^第[0-9]+章', '', null, 9999, true];
      let message = '';
      try {
        await RdbQuery.execute(context, sql, args);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBinding: 布尔绑定结果 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` = ?', [990001]);
      // 本条用例只负责取证，不预设成败；把实测结果打出来供判定。
      expect(message.length >= 0).assertTrue();
    });

    it('数字 0/1 作为绑定参数', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const sql = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
      const args: RdbValue[] = [990002, '数字绑定测试', '^第[0-9]+章', '', null, 9999, 1];
      let message = '';
      try {
        await RdbQuery.execute(context, sql, args);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBinding: 数字绑定结果 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` = ?', [990002]);
      expect(message.length).assertEqual(0);
    });

    it('超过 32 位范围的整数作为绑定参数', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const sql = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
      // 真实导入时新增规则的 id 由 Date.now() 生成，量级 1.79e12，远超 int32。
      const args: RdbValue[] = [Date.now(), '大数绑定测试', '^第[0-9]+章', '', null, 9999, true];
      let message = '';
      try {
        await RdbQuery.execute(context, sql, args);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBinding: 大数绑定结果 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `name` = ?', ['大数绑定测试']);
      expect(message.length).assertEqual(0);
    });

    it('TxtTocRuleDao.insert 能写入一条规则', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const rules: TxtTocRule[] = [ruleOf(990003, true)];
      let message = '';
      try {
        await TxtTocRuleDao.insert(context, rules);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('RdbBinding: TxtTocRuleDao.insert 结果 -> ' + (message.length === 0 ? '成功' : message));
      await RdbQuery.execute(context, 'delete from `txtTocRules` where `id` = ?', [990003]);
      expect(message.length).assertEqual(0);
    });
  });
}
