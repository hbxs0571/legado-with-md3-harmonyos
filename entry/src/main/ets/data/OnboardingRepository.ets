import { preferences } from '@kit.ArkData';

export interface OnboardingSnapshot {
  completed: boolean;
  themeMode: number;
  paletteIndex: number;
}

export class OnboardingRepository {
  private readonly preferenceName: string = 'legado_first_run';

  async load(context: Context): Promise<OnboardingSnapshot> {
    const defaults: OnboardingSnapshot = { completed: false, themeMode: 0, paletteIndex: 0 };
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const completed = await store.get('completed', false);
      const themeMode = await store.get('themeMode', defaults.themeMode);
      const paletteIndex = await store.get('paletteIndex', defaults.paletteIndex);
      return {
        completed: typeof completed === 'boolean' ? completed : false,
        themeMode: typeof themeMode === 'number' ? Math.max(0, Math.min(2, themeMode)) : defaults.themeMode,
        paletteIndex: typeof paletteIndex === 'number' ? Math.max(0, Math.min(4, paletteIndex)) : defaults.paletteIndex
      };
    } catch (_) {
      return defaults;
    }
  }

  /**
   * 记录「已同意隐私政策」，对齐上游 `LocalConfig.privacyPolicyOk`
   * （`data/local/preferences/LocalConfig.kt:54-65`，键 `privacy_policy_ok`）。
   *
   * 上游只在 `OnboardingViewModel.kt:138` 的 `nextPage()` 里写、**没有任何读方**；
   * 本地照写同一个语义标记，但不伪造消费点。
   */
  async markPrivacyPolicyAccepted(context: Context): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put('privacy_policy_ok', true);
    await store.flush();
  }

  /** 读「已同意隐私政策」标记；没写过返回 false（与上游 `LocalConfig.privacyPolicyOk` 默认值同）。 */
  async isPrivacyPolicyAccepted(context: Context): Promise<boolean> {
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      const value = await store.get('privacy_policy_ok', false);
      return typeof value === 'boolean' ? value : false;
    } catch (_) {
      return false;
    }
  }

  async complete(context: Context, themeMode: number, paletteIndex: number): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put('themeMode', Math.max(0, Math.min(2, themeMode)));
    await store.put('paletteIndex', Math.max(0, Math.min(4, paletteIndex)));
    await store.put('completed', true);
    await store.flush();
  }
}
