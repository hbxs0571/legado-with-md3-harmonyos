import { preferences } from '@kit.ArkData';

/**
 * 实验室页的三个开关（对应上游 domain/model/settings/LabSettings.kt:3-7 的
 * enabled / eInkDisplay / eyeProtection）。本地单独用一个偏好文件承载，
 * 退出页面与重启后都要保留，不再只活在页面内存里。
 */
export interface LabSettings {
  /** 启用实验室；上游默认 false。 */
  enabled: boolean;
  /** 墨水屏显示；上游默认 false。 */
  eInkDisplay: boolean;
  /** 护眼；上游默认 false。本批只落库，界面行留到后续补。 */
  eyeProtection: boolean;
}

export const DEFAULT_LAB_SETTINGS: LabSettings = {
  enabled: false,
  eInkDisplay: false,
  eyeProtection: false
};

export class LabSettingsRepository {
  private readonly preferenceName: string = 'legado_lab';
  private readonly keyEnabled: string = 'enabled';
  private readonly keyEInkDisplay: string = 'eInkDisplay';
  private readonly keyEyeProtection: string = 'eyeProtection';
  private cached: LabSettings = {
    enabled: DEFAULT_LAB_SETTINGS.enabled,
    eInkDisplay: DEFAULT_LAB_SETTINGS.eInkDisplay,
    eyeProtection: DEFAULT_LAB_SETTINGS.eyeProtection
  };

  private publish(settings: LabSettings): void {
    this.cached = {
      enabled: settings.enabled,
      eInkDisplay: settings.eInkDisplay,
      eyeProtection: settings.eyeProtection
    };
  }

  /** 同步取当前缓存；未 load 过时给默认值。 */
  get(): LabSettings {
    return {
      enabled: this.cached.enabled,
      eInkDisplay: this.cached.eInkDisplay,
      eyeProtection: this.cached.eyeProtection
    };
  }

  /** 从偏好读一次并进缓存。 */
  async load(context: Context): Promise<LabSettings> {
    let enabled = DEFAULT_LAB_SETTINGS.enabled;
    let eInkDisplay = DEFAULT_LAB_SETTINGS.eInkDisplay;
    let eyeProtection = DEFAULT_LAB_SETTINGS.eyeProtection;
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      enabled = store.getSync(this.keyEnabled, enabled) as boolean;
      eInkDisplay = store.getSync(this.keyEInkDisplay, eInkDisplay) as boolean;
      eyeProtection = store.getSync(this.keyEyeProtection, eyeProtection) as boolean;
    } catch (error) {
      console.error(`实验室设置读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const settings: LabSettings = { enabled: enabled, eInkDisplay: eInkDisplay, eyeProtection: eyeProtection };
    this.publish(settings);
    return settings;
  }

  /** 写回并刷新缓存。 */
  async save(context: Context, settings: LabSettings): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.keyEnabled, settings.enabled);
    await store.put(this.keyEInkDisplay, settings.eInkDisplay);
    await store.put(this.keyEyeProtection, settings.eyeProtection);
    await store.flush();
    this.publish(settings);
  }
}
