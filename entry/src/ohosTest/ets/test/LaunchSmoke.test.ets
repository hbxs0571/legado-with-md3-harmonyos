import { describe, expect, it } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import { Driver, MatchPattern, ON } from '@ohos.UiTest';

export default function launchSmokeTest(): void {
  describe('Legado 首页启动检查', () => {
    it('启动后显示首页或首次启动向导', 0, async () => {
      const delegator = abilityDelegatorRegistry.getAbilityDelegator();
      await delegator.startAbility({
        bundleName: 'io.legado.harmony',
        abilityName: 'EntryAbility'
      });

      const driver = Driver.create();
      await driver.delayMs(2500);
      // 屏幕上的稳定锚点，任一命中即说明应用起来了：
      // - 「欢迎」：首次启动向导 OnboardingPage.ets:81
      // - 「书架」：默认首页是书架（data/MainNavigationSettings.ets 的
      //   DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'，对齐上游 AppShellSettings.defaultHomePage）
      // - 「当前分组」：书架页副标题，只在书架页出现
      // 注意：导航标签在 labelVisibilityMode = auto 时只显示选中项，所以「首页」二字
      // 平时并不在屏幕上，不能拿它当判据。
      // findComponents 在没匹配到时会返回 null（不是空数组），直接读 .length 会抛
      // 「Cannot read property length of null」，所以三处都兜底成空数组。
      const welcomeLabels = await driver.findComponents(ON.text('欢迎')) ?? [];
      const shelfLabels = await driver.findComponents(ON.text('书架')) ?? [];
      const groupLabels = await driver.findComponents(ON.text('当前分组', MatchPattern.CONTAINS)) ?? [];
      expect(welcomeLabels.length + shelfLabels.length + groupLabels.length > 0).assertTrue();
    });
  });
}
