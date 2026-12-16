import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { DictRuleRepository, DictRuleImportOutcome } from '../../../main/ets/data/repository/DictRuleRepository';
import { DictRule } from '../../../main/ets/model/DictRule';
import { ImportDictRuleViewModel } from '../../../main/ets/viewmodel/ImportDictRuleViewModel';
import {
  ImportRulesEffect,
  ImportRulesEffectKind,
  ImportRulesUiStateModel,
  importRulesIntentConfirm
} from '../../../main/ets/domain/contract/ImportRulesContract';

/**
 * 批2 完成判据④：用假仓储的用例能不改源码注入。
 *
 * 判据原文（tmp/architecture-batch-plan.md:74）：「用假仓储的用例能不改源码注入」，
 * 风险栏进一步写「单例 getInstance() 不算注入」。
 *
 * 本用例证明：ImportDictRuleViewModel 的构造签名 `constructor(repository: DictRuleRepository)`
 * 就是一条不改产品源码的注入缝——测试定义一个 extends 真仓储、只覆盖查重与落库两个方法的
 * 内存替身，传入后 VM 的查重结果与落库内容全部由替身决定，全程不碰关系库。
 * 这正是判据要求的「注入不同实现」，无需给 AppContainer 增加 register/setter。
 */

/** 内存假仓储：只覆盖 VM 真正调用的两个方法，其余继承真仓储（不会被触发）。 */
class FakeDictRuleRepository extends DictRuleRepository {
  private existingNames: Set<string> = new Set<string>();
  findByIdCalls: string[] = [];
  importedRules: DictRule[] = [];

  constructor(existingNames: string[]) {
    super();
    existingNames.forEach((name: string): void => {
      this.existingNames.add(name);
    });
  }

  override async findById(context: Context, name: string): Promise<DictRule | undefined> {
    this.findByIdCalls.push(name);
    if (this.existingNames.has(name)) {
      return { name: name, urlRule: 'fake-from-stub', showRule: '', enabled: true, sortNumber: 0 };
    }
    return undefined;
  }

  override async importRules(context: Context, incoming: DictRule[]): Promise<DictRuleImportOutcome> {
    this.importedRules = incoming.slice(0);
    return { added: incoming.length, updated: 0, skipped: 0 };
  }
}

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 轮询等待效果，confirm 走串行队列，无法直接 await。 */
async function waitFor(predicate: () => boolean): Promise<boolean> {
  for (let i = 0; i < 30; i++) {
    if (predicate()) {
      return true;
    }
    await new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, 100);
    });
  }
  return false;
}

export default function fakeRepositoryInjectionTest() {
  describe('批2判据④：假仓储不改源码注入', () => {
    let context: Context | undefined = undefined;

    beforeAll(async () => {
      context = await resolveContext();
    });

    it('VM 查重走注入的假仓储：已存在的条目不勾选，新条目勾选', 0, async () => {
      // 只把 "A" 设为已存在；真库里没有这两条，查重结论只能来自假仓储。
      const fake = new FakeDictRuleRepository(['A']);
      const vm = new ImportDictRuleViewModel(fake);
      const text = '[{"name":"A","urlRule":"ua"},{"name":"B","urlRule":"ub"}]';
      await vm.importSource(context as Context, text);

      const state: ImportRulesUiStateModel = vm.currentState();
      expect(state.candidates.length).assertEqual(2);
      expect(state.candidates[0].exists).assertTrue();
      expect(state.selected[0]).assertFalse();
      expect(state.candidates[1].exists).assertFalse();
      expect(state.selected[1]).assertTrue();

      // 两个名字都问过假仓储，证明 findById 的调用落在替身上而非真库。
      expect(fake.findByIdCalls.length).assertEqual(2);
      expect(fake.findByIdCalls[0]).assertEqual('A');
      expect(fake.findByIdCalls[1]).assertEqual('B');
      vm.dispose();
    });

    it('VM 落库走注入的假仓储：只把勾选的新条目交给 importRules', 0, async () => {
      const fake = new FakeDictRuleRepository(['A']);
      const vm = new ImportDictRuleViewModel(fake);
      const effects: ImportRulesEffect[] = [];
      vm.bindEffectSink((effect: ImportRulesEffect): void => {
        effects.push(effect);
      });
      const text = '[{"name":"A","urlRule":"ua"},{"name":"B","urlRule":"ub"}]';
      await vm.importSource(context as Context, text);

      vm.onIntent(importRulesIntentConfirm());
      const done = await waitFor((): boolean => vm.currentState().finished);
      expect(done).assertTrue();

      // 已存在的 A 默认不勾选，落库只收到 B——说明落库调用的是假仓储的 importRules。
      expect(fake.importedRules.length).assertEqual(1);
      expect(fake.importedRules[0].name).assertEqual('B');
      expect(effects.length > 0).assertTrue();
      expect(effects[effects.length - 1].kind).assertEqual(ImportRulesEffectKind.Imported);
      expect(effects[effects.length - 1].message).assertEqual('1');
      vm.dispose();
    });
  });
}
