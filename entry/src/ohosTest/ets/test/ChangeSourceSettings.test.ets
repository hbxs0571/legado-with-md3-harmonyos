import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import {
  ChangeSourceSettings, ChangeSourceSettingsRepository, DEFAULT_CHANGE_SOURCE_SETTINGS,
  copyChangeSourceSettings
} from '../../../main/ets/data/repository/ChangeSourceSettingsRepository';
import { LocalPreferencesKeys } from '../../../main/ets/data/local/LocalPreferencesRepository';
import { BookSourceRepository } from '../../../main/ets/data/repository/BookSourceRepository';
import { ChangeSourceSearchUseCase, ChangeSourceCandidate } from '../../../main/ets/domain/usecase/ChangeSourceSearchUseCase';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * K-20 换源设置（五项键）真实链路验证。
 *
 * 按 AGENTS.md 第十三节：从触发点（`ChangeSourceSheet` 的 MoreVert 菜单 → `toggleSetting`
 * → `ChangeSourceSettingsRepository.update`）穿过中间层，落到 preference 键名
 * （库 `local_ui_status`，键 `changeSourceCheckAuthor` / `changeSourceLoadInfo` /
 * `changeSourceLoadToc` / `changeSourceLoadWordCount` / `changeSourceSearchScope`），
 * 再读回来确认消费方（`ChangeSourceSearchUseCase.searchCandidates`）拿到的是新值。
 *
 * 覆盖四段：默认值 / 落盘后重新 load 值还在 / 空范围失败路径 / 两条作者判据的差异。
 * 注意 ArkTS 不允许嵌套函数（arkts-no-nested-funcs），辅助函数全部放模块级。
 */

/** 取 entry 模块的 stageMode Context（同 ReaderAudioDownload.test.ets 的拿法）。 */
async function resolveModuleContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context;
}

/** 直接读偏好库里的原始值，绕过内存缓存——这样才证明真的落盘了。 */
async function readRaw(
  context: Context, key: string
): Promise<boolean | string | number | undefined> {
  const store = await preferences.getPreferences(context, 'local_ui_status');
  const value = store.getSync(key, '');
  return value as boolean | string | number | undefined;
}

/** 只改一个字段的变换（替代内联箭头函数，ArkTS 对闭包捕获的限制更少）。 */
function withFlag(current: ChangeSourceSettings, key: string, value: boolean): ChangeSourceSettings {
  const next = copyChangeSourceSettings(current);
  if (key === 'checkAuthor') { next.checkAuthor = value; }
  else if (key === 'loadInfo') { next.loadInfo = value; }
  else if (key === 'loadToc') { next.loadToc = value; }
  else if (key === 'loadWordCount') { next.loadWordCount = value; }
  return next;
}

export default function changeSourceSettingsTest(): void {
  describe('换源设置链路', () => {
    it('默认值与上游 ChangeSourceSettings 构造默认参数一致', 0, () => {
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.searchScope).assertEqual('');
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.checkAuthor).assertFalse();
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.loadInfo).assertFalse();
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.loadToc).assertFalse();
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.loadWordCount).assertFalse();
      // 值拷贝不能与常量共享引用（否则 @State 改动会污染默认值）。
      const copied = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
      copied.checkAuthor = true;
      expect(DEFAULT_CHANGE_SOURCE_SETTINGS.checkAuthor).assertFalse();
    });

    it('四个开关改完真落盘，重新 load 后值还在', 0, async () => {
      const context = await resolveModuleContext();
      await appContainer().changeSourceSettings.load(context);
      const previous = copyChangeSourceSettings(appContainer().changeSourceSettings.current());
      try {
        // 逐项打开，每次都走 update（与面板里点菜单项同一条路径）。
        await appContainer().changeSourceSettings.update(
          context, (current: ChangeSourceSettings) => withFlag(current, 'checkAuthor', true));
        await appContainer().changeSourceSettings.update(
          context, (current: ChangeSourceSettings) => withFlag(current, 'loadInfo', true));
        await appContainer().changeSourceSettings.update(
          context, (current: ChangeSourceSettings) => withFlag(current, 'loadToc', true));
        await appContainer().changeSourceSettings.update(
          context, (current: ChangeSourceSettings) => withFlag(current, 'loadWordCount', true));
        await appContainer().changeSourceSettings.update(
          context, (current: ChangeSourceSettings) => {
            const next = copyChangeSourceSettings(current);
            next.searchScope = '{"type":"group","groups":["测试组"]}';
            return next;
          });

        // 内存缓存立刻是新值。
        const cached = appContainer().changeSourceSettings.current();
        expect(cached.checkAuthor).assertTrue();
        expect(cached.loadInfo).assertTrue();
        expect(cached.loadToc).assertTrue();
        expect(cached.loadWordCount).assertTrue();
        expect(cached.searchScope).assertEqual('{"type":"group","groups":["测试组"]}');

        // 绕过缓存直接读偏好库：键名与上游逐字相同（LocalPreferences.kt:66-70）。
        const rawCheckAuthor = await readRaw(context, LocalPreferencesKeys.CHANGE_SOURCE_CHECK_AUTHOR);
        const rawLoadInfo = await readRaw(context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_INFO);
        const rawLoadToc = await readRaw(context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_TOC);
        const rawLoadWord = await readRaw(context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_WORD_COUNT);
        const rawScope = await readRaw(context, LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE);
        expect(rawCheckAuthor).assertTrue();
        expect(rawLoadInfo).assertTrue();
        expect(rawLoadToc).assertTrue();
        expect(rawLoadWord).assertTrue();
        expect(rawScope as string).assertEqual('{"type":"group","groups":["测试组"]}');

        // 「杀进程重进」等价物：先把缓存和磁盘都清成默认值，再写回新值并重新 load，
        // 证明 load 真的从磁盘读、不是拿内存里的旧缓存。
        await appContainer().changeSourceSettings.save(context, DEFAULT_CHANGE_SOURCE_SETTINGS);
        expect(appContainer().changeSourceSettings.current().checkAuthor).assertFalse();
        const custom: ChangeSourceSettings = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
        custom.searchScope = '{"type":"group","groups":["测试组"]}';
        custom.checkAuthor = true;
        custom.loadInfo = true;
        custom.loadToc = true;
        custom.loadWordCount = true;
        await appContainer().changeSourceSettings.save(context, custom);
        await appContainer().changeSourceSettings.load(context);
        const reloaded = appContainer().changeSourceSettings.current();
        expect(reloaded.checkAuthor).assertTrue();
        expect(reloaded.loadInfo).assertTrue();
        expect(reloaded.loadToc).assertTrue();
        expect(reloaded.loadWordCount).assertTrue();
        expect(reloaded.searchScope).assertEqual('{"type":"group","groups":["测试组"]}');
        console.info('[K20Test] 五项键落盘复核通过');
      } finally {
        await appContainer().changeSourceSettings.save(context, previous);
        console.info('[K20Test] 已复原换源设置');
      }
    });

    it('失败路径：候选源被范围筛空时返回空候选且不抛错', 0, async () => {
      const context = await resolveModuleContext();
      await appContainer().bookSource.load(context);
      // 用一个绝不会匹配的搜索范围把候选源筛空（等价上游「启用书源为空」的边界）。
      const emptyScope: ChangeSourceSettings = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
      emptyScope.searchScope =
        '{"type":"source","sources":[{"name":"不存在的源","url":"k20://none"}]}';
      const list: ChangeSourceCandidate[] = await ChangeSourceSearchUseCase.searchCandidates(
        '不存在的书名', '', '', emptyScope, null, false
      );
      expect(list.length).assertEqual(0);
      console.info('[K20Test] 空范围候选数=' + list.length);
    });

    it('checkAuthor 与 preciseAuthor 的作者判据不同', 0, async () => {
      const context = await resolveModuleContext();
      await appContainer().bookSource.load(context);
      const all = appContainer().bookSource.getAll();
      let enabledTextSources = 0;
      for (let index = 0; index < all.length; index++) {
        const source = all[index];
        if (source.enabled && source.bookSourceType === 0 && source.bookSourceUrl.length > 0) {
          enabledTextSources = enabledTextSources + 1;
        }
      }
      console.info('[K20Test] 启用的文本书源数=' + enabledTextSources);
      // 真实网络搜索不在此断言具体条数（书源可能离线），只验证两条路径都能跑完不抛错，
      // 且 preciseAuthor 的结果集合不大于 checkAuthor 的结果集合（作者完全相等 ⊂ contains）。
      const loose: ChangeSourceSettings = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
      loose.searchScope = '';
      loose.checkAuthor = true;
      const strict: ChangeSourceSettings = copyChangeSourceSettings(loose);
      const looseList = await ChangeSourceSearchUseCase.searchCandidates(
        '马可瓦尔多', '伊塔洛·卡尔维诺', '', loose, null, false
      );
      const strictList = await ChangeSourceSearchUseCase.searchCandidates(
        '马可瓦尔多', '伊塔洛·卡尔维诺', '', strict, null, false, true
      );
      console.info('[K20Test] contains 路径候选=' + looseList.length
        + ' 精确作者路径候选=' + strictList.length);
      expect(strictList.length <= looseList.length).assertTrue();
    });
  });
}
