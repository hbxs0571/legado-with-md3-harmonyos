import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../../../main/ets/di/AppContainer';
import {
  emptyThemeManageUiState,
  themeManageFilteredThemes,
  ThemeManageEffect,
  themeManageIntentLoadSavedThemes,
  themeManageIntentRenameTheme,
  ThemeManageUiState
} from '../../../main/ets/domain/contract/ThemeManageContract';
import {
  ThemeManageUiStateModel,
  ThemeManageViewModel
} from '../../../main/ets/viewmodel/ThemeManageViewModel';
import {
  SavedThemeEntry,
  ThemePackageSource,
  toPortableConfig
} from '../../../main/ets/data/repository/ThemePackageRepository';

/**
 * 批6 `ThemeManageViewModel` 的落盘护栏。
 *
 * 为什么要这组用例：主题管理是「点了保存、重进没了」的高发区，而它同时踩三类风险
 * （`docs/CHANGE-RELIABILITY.md` 的同步漂移 / 静默失灵 / 口径漂移）：保存与改名都走
 * 文件系统，失败只体现在一个 boolean 上，界面上看不出；改名还要同时改目录名与清单
 * `name`，漏一边就出现「列表里两个同名项」或「点开应用的是旧配置」。这里绕过 UI
 * 直接验「容器 → ThemePackageRepository → saved_themes 目录」整条链路。
 *
 * 用例只碰自己造的 `__批6_测试主题__` 前缀目录，跑完即删，不污染用户已存主题。
 */
const TEST_PREFIX: string = '__批6_测试主题__';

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
async function waitFor(check: () => boolean): Promise<boolean> {
  for (let i = 0; i < 30; i++) {
    if (check()) {
      return true;
    }
    await new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, 100);
    });
  }
  return false;
}

/** 造一份可保存的主题快照：直接用当前主题设置，不依赖文件选择器。 */
async function currentSource(context: Context): Promise<ThemePackageSource> {
  await appContainer().themeSettings.load(context);
  return {
    snapshot: appContainer().themeSettings.currentSettings(),
    themeMode: appContainer().themeSettings.currentSettings().themeMode
  };
}

/** 清掉本次测试造的目录，保证重复跑也干净。 */
function cleanup(context: Context): void {
  const repository = appContainer().themePackage;
  const existing = repository.loadSavedThemes(context);
  for (let index = 0; index < existing.length; index++) {
    const entry = existing[index];
    if (entry.name.startsWith(TEST_PREFIX)) {
      repository.deleteSavedTheme(context, entry.directoryName);
    }
  }
}

function findByName(context: Context, name: string): SavedThemeEntry | undefined {
  const listed = appContainer().themePackage.loadSavedThemes(context);
  for (let index = 0; index < listed.length; index++) {
    if (listed[index].name === name) {
      return listed[index];
    }
  }
  return undefined;
}

export default function themeManageViewModelTest() {
  describe('ThemeManageViewModel', () => {
    let context: Context | undefined = undefined;

    beforeAll(async () => {
      context = await resolveContext();
      cleanup(context);
    });

    it('保存主题后列表里能读到，删除后消失', 0, async () => {
      const ctx = context as Context;
      const repository = appContainer().themePackage;
      const source = await currentSource(ctx);
      const savedName = TEST_PREFIX + '_保存';

      // 上游 `saveTheme` 是同步落盘（写临时目录 → 改名为正式目录）。
      repository.saveTheme(ctx, savedName, source);
      const hit = findByName(ctx, savedName);
      expect(hit !== undefined).assertTrue();

      // 容器侧的「刷新列表」必须读到同一条。
      const model = new ThemeManageViewModel();
      let state: ThemeManageUiState = emptyThemeManageUiState();
      model.bindStateSink((next: ThemeManageUiState): void => {
        state = next;
      });
      model.bindEffectSink((effect: ThemeManageEffect): void => {
      });
      await model.initialize(ctx);
      model.onIntent(themeManageIntentLoadSavedThemes());
      const appeared = await waitFor((): boolean => {
        return state.savedThemes.some((entry: SavedThemeEntry): boolean => entry.name === savedName);
      });
      expect(appeared).assertTrue();

      // 删除后列表必须消失，且磁盘上真的没了。
      const target = findByName(ctx, savedName) as SavedThemeEntry;
      repository.deleteSavedTheme(ctx, target.directoryName);
      expect(findByName(ctx, savedName) === undefined).assertTrue();
      model.dispose();
    });

    it('改名同时改目录名与清单 name，不会留下同名两条', 0, async () => {
      const ctx = context as Context;
      const repository = appContainer().themePackage;
      const source = await currentSource(ctx);
      const oldName = TEST_PREFIX + '_旧名';
      const newName = TEST_PREFIX + '_新名';
      repository.saveTheme(ctx, oldName, source);
      const entry = findByName(ctx, oldName) as SavedThemeEntry;
      expect(entry !== undefined).assertTrue();

      // 走容器的改名分支（有 replacedTheme、无 source → renameSavedTheme）。
      const model = new ThemeManageViewModel();
      let state: ThemeManageUiState = emptyThemeManageUiState();
      model.bindStateSink((next: ThemeManageUiState): void => {
        state = next;
      });
      model.bindEffectSink((effect: ThemeManageEffect): void => {
      });
      await model.initialize(ctx);
      model.bindHostActions((): ThemePackageSource => source,
        (): void => {
        });
      model.onIntent(themeManageIntentRenameTheme(newName, entry));
      const renamed = await waitFor((): boolean => {
        return findByName(ctx, newName) !== undefined && findByName(ctx, oldName) === undefined;
      });
      expect(renamed).assertTrue();
      model.dispose();
    });

    it('搜索过滤是纯函数，空串不过滤，大小写不敏感', 0, async () => {
      const ctx = context as Context;
      const config = toPortableConfig(await currentSource(ctx));
      const state: ThemeManageUiState = emptyThemeManageUiState();
      const source: SavedThemeEntry = {
        directoryName: 'theme_a',
        name: 'Dark Blue',
        config: config,
        assets: {},
        rootPath: ''
      };
      const other: SavedThemeEntry = {
        directoryName: 'theme_b',
        name: '浅色绿',
        config: config,
        assets: {},
        rootPath: ''
      };
      state.savedThemes = [source, other];
      expect(themeManageFilteredThemes(state).length).assertEqual(2);
      state.searchQuery = 'blue';
      expect(themeManageFilteredThemes(state).length).assertEqual(1);
      state.searchQuery = 'BLUE';
      expect(themeManageFilteredThemes(state).length).assertEqual(1);
      state.searchQuery = '绿';
      expect(themeManageFilteredThemes(state).length).assertEqual(1);
      state.searchQuery = '不存在';
      expect(themeManageFilteredThemes(state).length).assertEqual(0);
    });

    it('收尾清理测试目录', 0, async () => {
      const ctx = context as Context;
      cleanup(ctx);
      const left = appContainer().themePackage.loadSavedThemes(ctx);
      expect(left.some((entry: SavedThemeEntry): boolean => entry.name.startsWith(TEST_PREFIX)))
        .assertFalse();
    });
  });
}
