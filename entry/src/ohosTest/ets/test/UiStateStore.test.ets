import { describe, beforeAll, beforeEach, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { UiStateStore, UiStateValue, UI_STATE_PREFERENCES_NAME } from '../../../main/ets/lib/UiStateStore';

/**
 * 批11e：界面态小仓库（对齐上游 125 处 `rememberSaveable`）的落盘与读回。
 *
 * 这组用例要证明的不是「类能 new 出来」，而是三件会真的坏掉的事：
 *  ① **写进去的能读回来**，且类型不串（布尔被读成字符串就会让开关永远为真）；
 *  ② **命名空间隔离**：两个页面用同名键（`draft` / `searchKey` 这种极常见的名字）
 *     不会互相覆盖——这是 `composeKey` 的 `${namespace}.${key}` 要保证的；
 *  ③ **`clear(namespace)` 只清自己那一批**，不误伤别的页面。
 *
 * 为什么必须上机跑：`preferences` 的 `getPreferencesSync` / `flush` 都要真实的
 * ability context，纯逻辑单测拿不到。
 */
async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 本组用例专用的命名空间，避免和真页面写进同一个库的值打架。 */
const NS_A: string = 'testUiStateA';
const NS_B: string = 'testUiStateB';

export default function uiStateStoreTest() {
  // describe 名保持与类名一致：`aa test -s class <名字>` 就是按这个字符串过滤的，
  // 带空格或中文会让该参数被判 invalid（实测）。
  describe('UiStateStore', () => {
    let context: Context | undefined = undefined;

    beforeAll(async () => {
      context = await resolveContext();
      UiStateStore.open(context);
    });

    beforeEach(async () => {
      // 每个用例从干净的两块命名空间开始，避免用例之间互相影响。
      const ctx = context as Context;
      await UiStateStore.clear(ctx, NS_A);
      await UiStateStore.clear(ctx, NS_B);
    });

    it('写入后能读回字符串与布尔，且类型不串', 0, async () => {
      const ctx = context as Context;
      const values = new Map<string, UiStateValue>();
      values.set('draft', '还没发出去的一句话');
      values.set('pinned', true);
      values.set('count', 7);
      await UiStateStore.commit(ctx, NS_A, values);

      expect(UiStateStore.getString(NS_A, 'draft', '')).assertEqual('还没发出去的一句话');
      expect(UiStateStore.getBoolean(NS_A, 'pinned', false)).assertTrue();
      expect(UiStateStore.getInt(NS_A, 'count', 0)).assertEqual(7);
      // 类型必须对得上：布尔键按字符串读应回落到默认值，而不是把 true 转成 'true'。
      expect(UiStateStore.getString(NS_A, 'pinned', '')).assertEqual('');
      // 数字键按布尔读同理。
      expect(UiStateStore.getBoolean(NS_A, 'count', false)).assertFalse();
    });

    it('未写入的键返回各自的默认值', 0, () => {
      expect(UiStateStore.getString(NS_A, 'neverWritten', '回落')).assertEqual('回落');
      expect(UiStateStore.getBoolean(NS_A, 'neverWritten', true)).assertTrue();
      expect(UiStateStore.getInt(NS_A, 'neverWritten', 42)).assertEqual(42);
    });

    it('两个命名空间的同名键互不覆盖', 0, async () => {
      const ctx = context as Context;
      const a = new Map<string, UiStateValue>();
      a.set('draft', 'A 的草稿');
      await UiStateStore.commit(ctx, NS_A, a);
      const b = new Map<string, UiStateValue>();
      b.set('draft', 'B 的草稿');
      await UiStateStore.commit(ctx, NS_B, b);

      expect(UiStateStore.getString(NS_A, 'draft', '')).assertEqual('A 的草稿');
      expect(UiStateStore.getString(NS_B, 'draft', '')).assertEqual('B 的草稿');
    });

    it('clear 只清指定命名空间', 0, async () => {
      const ctx = context as Context;
      const a = new Map<string, UiStateValue>();
      a.set('draft', 'A 的草稿');
      a.set('other', 'A 的另一个键');
      await UiStateStore.commit(ctx, NS_A, a);
      const b = new Map<string, UiStateValue>();
      b.set('draft', 'B 的草稿');
      await UiStateStore.commit(ctx, NS_B, b);

      await UiStateStore.clear(ctx, NS_A);

      expect(UiStateStore.getString(NS_A, 'draft', '')).assertEqual('');
      expect(UiStateStore.getString(NS_A, 'other', '')).assertEqual('');
      // B 必须原封不动。
      expect(UiStateStore.getString(NS_B, 'draft', '')).assertEqual('B 的草稿');
    });

    it('后一次 commit 覆盖前一次的同名键', 0, async () => {
      const ctx = context as Context;
      const first = new Map<string, UiStateValue>();
      first.set('draft', '第一版');
      await UiStateStore.commit(ctx, NS_A, first);
      const second = new Map<string, UiStateValue>();
      second.set('draft', '第二版');
      await UiStateStore.commit(ctx, NS_A, second);

      expect(UiStateStore.getString(NS_A, 'draft', '')).assertEqual('第二版');
    });

    it('落盘到独立的 ui_state 库，不与用户偏好库混用', 0, () => {
      // 库名是本模块的口径声明：`local_ui_status` 装的是用户偏好（上游 LocalPreferences.kt），
      // 界面态必须另起一个库，否则「每一条都对应上游一个偏好键」的口径就失效了。
      expect(UI_STATE_PREFERENCES_NAME).assertEqual('ui_state');
    });
  });
}
