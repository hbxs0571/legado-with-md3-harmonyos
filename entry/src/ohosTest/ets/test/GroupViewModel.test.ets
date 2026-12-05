import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../../../main/ets/di/AppContainer';
import { BookGroup } from '../../../main/ets/model/BookGroup';
import { TagGroupRule } from '../../../main/ets/model/TagGroupRule';
import { BookGroupDao } from '../../../main/ets/data/dao/BookGroupDao';
import { TagGroupRuleDao } from '../../../main/ets/data/dao/TagGroupRuleDao';
import { GroupUiStateModel, GroupViewModel } from '../../../main/ets/viewmodel/GroupViewModel';
import {
  GroupEffect,
  groupIntentQueryTagRule,
  groupIntentUpGroup
} from '../../../main/ets/domain/contract/GroupContract';

/**
 * 批6 `GroupViewModel` 的落库护栏。
 *
 * 为什么要这组用例：分组显隐与拖拽排序是「界面点了有反应、退出重进就回滚」的高发区，
 * 模拟器上拖拽手势注入不稳（`uitest uiParam swipe/drag` 与 `uinput` 鼠标长按都触发不了
 * ArkUI Grid 的 onMove），所以这里绕过 UI 直接验「容器 → 仓储 → DAO → 库」整条链路，
 * 与 `AppContainerSmoke.test.ets` 的做法一致。
 *
 * 用例只碰自己插入的两行（一个分组、一条标签规则），跑完即删，不污染用户数据。
 */
const TEST_GROUP_ID: number = 1073741824;
const TEST_GROUP_NAME: string = '__批6_测试分组__';
const TEST_RULE_ID: number = 9007199254740991;

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 轮询等待条件成立，最多 3 秒；容器内部是串行 Promise 链，没有可 await 的句柄。 */
async function waitFor(check: () => Promise<boolean>): Promise<boolean> {
  for (let i = 0; i < 30; i++) {
    if (await check()) {
      return true;
    }
    await new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, 100);
    });
  }
  return false;
}

function testGroup(show: boolean, order: number): BookGroup {
  return {
    groupId: TEST_GROUP_ID,
    groupName: TEST_GROUP_NAME,
    order: order,
    show: show,
    enableRefresh: true,
    bookSort: -1,
    isPrivate: false,
    cover: undefined
  };
}

export default function groupViewModelTest() {
  describe('GroupViewModel 落库链路', () => {
    let context: Context | undefined = undefined;

    beforeAll(async () => {
      context = await resolveContext();
    });

    it('upGroup 改 show/order 真的落库（拖拽排序与切显隐走同一条链路）', 0, async () => {
      const ctx = context as Context;
      // 造一行：先按 show=true / order=3 写入
      await BookGroupDao.insert(ctx, [testGroup(true, 3)]);
      const before = await BookGroupDao.getByID(ctx, TEST_GROUP_ID);
      expect(before !== undefined).assertTrue();
      expect((before as BookGroup).show).assertTrue();
      expect((before as BookGroup).order).assertEqual(3);

      const model = new GroupViewModel(appContainer().bookGroupMutationGateway,
        appContainer().bookGroup, appContainer().tagGroupRule);
      let saved = 0;
      let failure = '';
      model.bindStateSink((_state: GroupUiStateModel): void => {});
      model.bindEffectSink((effect: GroupEffect): void => {
        if (effect.kind === 'Saved') {
          saved += 1;
        } else if (effect.kind === 'Message') {
          failure = effect.message;
        }
      });

      // 上游 GroupManageSheet.kt:248 `viewModel.upGroup(group.copy(show = it))`
      // 与 :242 `group.copy(order = index)` 都落在这一个方法上。
      model.onIntent(ctx, groupIntentUpGroup([testGroup(false, 7)]));

      const landed = await waitFor(async (): Promise<boolean> => {
        const row = await BookGroupDao.getByID(ctx, TEST_GROUP_ID);
        return row !== undefined && !(row as BookGroup).show && (row as BookGroup).order === 7;
      });
      expect(failure).assertEqual('');
      expect(saved > 0).assertTrue();
      expect(landed).assertTrue();

      model.dispose();
      await BookGroupDao.delete(ctx, [testGroup(false, 7)]);
    });

    it('queryTagRule 按分组名命中规则并回灌状态', 0, async () => {
      const ctx = context as Context;
      const rule: TagGroupRule = {
        id: TEST_RULE_ID,
        pattern: '^测试$',
        groupName: TEST_GROUP_NAME,
        order: 0
      };
      await TagGroupRuleDao.insert(ctx, [rule]);

      const model = new GroupViewModel(appContainer().bookGroupMutationGateway,
        appContainer().bookGroup, appContainer().tagGroupRule);
      let state: GroupUiStateModel = new GroupUiStateModel();
      // ArkTS 不对闭包内的赋值做类型追踪（读回来会被收窄成 never），
      // 所以回调里直接把要断言的值取成基本类型。
      let effectSeen = false;
      let effectPattern = '';
      let effectGroupName = '';
      let stateRuleId = -1;
      model.bindStateSink((next: GroupUiStateModel): void => {
        state = next;
        const rule = next.tagRule;
        stateRuleId = rule !== undefined ? rule.id : -1;
      });
      model.bindEffectSink((effect: GroupEffect): void => {
        if (effect.kind === 'TagRule') {
          effectSeen = true;
          const rule = effect.tagRule;
          effectPattern = rule !== undefined ? rule.pattern : '';
          effectGroupName = rule !== undefined ? rule.groupName : '';
        }
      });

      // 上游 GroupManageSheet.kt:100-105 `LaunchedEffect(editingGroup) { viewModel.getTagGroupRule(...) }`
      model.onIntent(ctx, groupIntentQueryTagRule(TEST_GROUP_NAME));

      const landed = await waitFor(async (): Promise<boolean> => effectSeen);
      expect(landed).assertTrue();
      expect(effectPattern).assertEqual('^测试$');
      expect(effectGroupName).assertEqual(TEST_GROUP_NAME);
      expect(stateRuleId).assertEqual(TEST_RULE_ID);

      model.dispose();
      await TagGroupRuleDao.delete(ctx, [rule]);
    });

    it('queryTagRule 对没有规则的分组返回空而不是报错', 0, async () => {
      const ctx = context as Context;
      const model = new GroupViewModel(appContainer().bookGroupMutationGateway,
        appContainer().bookGroup, appContainer().tagGroupRule);
      let effectSeen = false;
      // 初值用哨兵串，回调里若真收到规则就覆盖；结束时仍是哨兵说明「没给规则」。
      let effectRuleMarker = '__未回调__';
      let stateRuleMarker = '__未回调__';
      model.bindStateSink((next: GroupUiStateModel): void => {
        const rule = next.tagRule;
        stateRuleMarker = rule !== undefined ? `id=${rule.id}` : '__空__';
      });
      model.bindEffectSink((effect: GroupEffect): void => {
        if (effect.kind === 'TagRule') {
          effectSeen = true;
          const rule = effect.tagRule;
          effectRuleMarker = rule !== undefined ? `id=${rule.id}` : '__空__';
        }
      });

      model.onIntent(ctx, groupIntentQueryTagRule('__不存在的分组名__'));

      const landed = await waitFor(async (): Promise<boolean> => effectSeen);
      expect(landed).assertTrue();
      expect(effectRuleMarker).assertEqual('__空__');
      expect(stateRuleMarker).assertEqual('__空__');

      model.dispose();
    });
  });
}
