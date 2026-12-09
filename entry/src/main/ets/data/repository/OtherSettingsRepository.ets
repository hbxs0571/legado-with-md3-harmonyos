import { preferences } from '@kit.ArkData';
import { Context } from '@kit.AbilityKit';
import { normalizeAppFontSort } from '../model/AppFontLibrary';
import { DEFAULT_WEBDAV_ID } from '../../lib/WebDavConfig';

/**
 * 「其它设置」，逐字段对齐上游
 * `domain/model/settings/OtherSettings.kt`（26 字段），
 * 默认值与键名对齐 `data/repository/FeatureSettingsRepositories.kt:512-571`
 * （`Preferences.toOtherSettings()` 与 `OtherSettings.toPrefMap()`）。
 *
 * 键名照抄上游 `constant/PreferKey.kt`，注意其中三个不是驼峰：
 * `autoRefresh` 的键是 `auto_refresh`（`PreferKey.kt:146`）、
 * `processText` 的键是 `process_text`（`:71`）、
 * `audioPlayUseWakeLock` 的键是 `audioPlayWakeLock`（`:178`，字段名比键名多个 Use）。
 *
 * 两个本地扩展字段（上游不在这份模型里，写清来源避免被当成上游字段）：
 * - `deleteBookOriginal`：上游在 `help/config/LocalConfig.kt:150-154`，默认 false；
 * - `remoteServerId`：上游在 `help/config/ImportBookSettings.kt:16`，默认 `0L`，
 *   本地取 `DEFAULT_WEBDAV_ID = -1` 表示「用应用备份那套 WebDAV 配置」。
 *
 * 与备份白名单的关系：`defaultBookTreeUri` 已在 `BackupRepository` 的 alwaysIgnored 集合里，
 * 备份时不写回，避免把本机目录带进 restore。
 */
export interface OtherSettings {
  /** 更新通道。上游默认 "official_version"。 */
  updateToVariant: string;
  /** 启动时自动检查更新。上游默认 false。 */
  autoCheckUpdateOnStart: boolean;
  /** Web 服务随应用启动。上游默认 false。 */
  webServiceAutoStart: boolean;
  /** 自动刷新书架。上游键 `auto_refresh`，默认 false。 */
  autoRefresh: boolean;
  /** 打开书籍默认进入阅读。上游默认 false。 */
  defaultToRead: boolean;
  /** 通知栏常驻进度。上游默认 true。 */
  notificationsPost: boolean;
  /** 忽略电池优化。上游默认 true。 */
  ignoreBatteryPermission: boolean;
  /** 崩溃上报。上游默认 true。 */
  firebaseEnable: boolean;
  /** 书籍保存位置（目录 URI）。上游为 nullable，本地空串表示未设置。 */
  defaultBookTreeUri: string;
  /** 文字抗锯齿。上游默认 false。 */
  antiAlias: boolean;
  /** 替换规则默认启用。上游默认 true。 */
  replaceEnableDefault: boolean;
  /** 自动清理过期缓存。上游默认 true。 */
  autoClearExpired: boolean;
  /** 加入书架时提示。上游默认 true。 */
  showAddToShelfAlert: boolean;
  /** 显示漫画界面。上游默认 true。 */
  showMangaUi: boolean;
  /** Web 服务保持唤醒锁。上游默认 false。 */
  webServiceWakeLock: boolean;
  /** 源编辑框最大行数，上游默认 Int.MAX_VALUE，且读入时小于 10 一律回落该值。 */
  sourceEditMaxLine: number;
  /** Web 服务端口，上游默认 1122。 */
  webPort: number;
  /** 正文净化开关。上游键 `process_text`，默认 true。 */
  processText: boolean;
  /** 记录调试日志。上游默认 false；`AppLog.putDebug` 用它门控。 */
  recordLog: boolean;
  /** 记录堆转储。上游默认 false；OOM 时按它决定是否抓堆转储。 */
  recordHeapDump: boolean;
  /** 朗读时保持唤醒锁。上游键 `audioPlayWakeLock`，默认 false。 */
  audioPlayUseWakeLock: boolean;
  /** 导入时保留原书名。上游默认 false。 */
  importKeepName: boolean;
  /** 导入时保留原分组。上游默认 false。 */
  importKeepGroup: boolean;
  /** 导入时保留原启用状态。上游默认 false。 */
  importKeepEnable: boolean;
  /** 字体列表排序档位 0..5，上游默认 0。 */
  fontSort: number;
  /** 屏蔽书源浏览器。上游默认 false。 */
  blockSourceBrowser: boolean;
  /** 本地扩展：删除书籍时是否一并删除源文件（上游 `LocalConfig.kt:150-154`，默认 false）。 */
  deleteBookOriginal: boolean;
  /** 本地扩展：远程书籍导入页选中的 WebDAV 服务器（上游 `ImportBookSettings.kt:16`）。 */
  remoteServerId: number;
}

export const DEFAULT_OTHER_SETTINGS: OtherSettings = {
  updateToVariant: 'official_version',
  autoCheckUpdateOnStart: false,
  webServiceAutoStart: false,
  autoRefresh: false,
  defaultToRead: false,
  notificationsPost: true,
  ignoreBatteryPermission: true,
  firebaseEnable: true,
  defaultBookTreeUri: '',
  antiAlias: false,
  replaceEnableDefault: true,
  autoClearExpired: true,
  showAddToShelfAlert: true,
  showMangaUi: true,
  webServiceWakeLock: false,
  sourceEditMaxLine: 2147483647,
  webPort: 1122,
  processText: true,
  recordLog: false,
  recordHeapDump: false,
  audioPlayUseWakeLock: false,
  importKeepName: false,
  importKeepGroup: false,
  importKeepEnable: false,
  fontSort: 0,
  blockSourceBrowser: false,
  deleteBookOriginal: false,
  remoteServerId: DEFAULT_WEBDAV_ID
};

/** 键名表，逐条照抄上游 `constant/PreferKey.kt`（注释里标了行号）。 */
export class OtherSettingsKeys {
  static readonly updateToVariant: string = 'updateToVariant';                 // PreferKey.kt:212
  static readonly autoCheckUpdateOnStart: string = 'autoCheckUpdateOnStart';   // :213
  static readonly webServiceAutoStart: string = 'webServiceAutoStart';         // :91
  static readonly autoRefresh: string = 'auto_refresh';                        // :146
  static readonly defaultToRead: string = 'defaultToRead';                     // :147
  static readonly notificationsPost: string = 'notificationsPost';             // :335
  static readonly ignoreBatteryPermission: string = 'ignoreBatteryPermission'; // :336
  static readonly firebaseEnable: string = 'firebaseEnable';                   // :219
  static readonly defaultBookTreeUri: string = 'defaultBookTreeUri';
  static readonly antiAlias: string = 'antiAlias';                             // :129
  static readonly replaceEnableDefault: string = 'replaceEnableDefault';       // :110
  static readonly autoClearExpired: string = 'autoClearExpired';               // :118
  static readonly showAddToShelfAlert: string = 'showAddToShelfAlert';         // :167
  static readonly showMangaUi: string = 'showMangaUi';                         // :217
  static readonly webServiceWakeLock: string = 'webServiceWakeLock';           // :177
  static readonly sourceEditMaxLine: string = 'sourceEditMaxLine';
  static readonly webPort: string = 'webPort';
  static readonly processText: string = 'process_text';                        // :71
  static readonly recordLog: string = 'recordLog';
  static readonly recordHeapDump: string = 'recordHeapDump';
  static readonly audioPlayWakeLock: string = 'audioPlayWakeLock';             // :178
  static readonly importKeepName: string = 'importKeepName';                   // :123
  static readonly importKeepGroup: string = 'importKeepGroup';                 // :124
  static readonly importKeepEnable: string = 'importKeepEnable';               // :200
  static readonly fontSort: string = 'fontSort';
  static readonly blockSourceBrowser: string = 'blockSourceBrowser';           // :190
  static readonly deleteBookOriginal: string = 'deleteBookOriginal';
  static readonly remoteServerId: string = 'remoteServerId';
}

export class OtherSettingsRepository {
  private readonly preferenceName: string = 'legado_other_settings';
  private cached: OtherSettings = copyOtherSettings(DEFAULT_OTHER_SETTINGS);

  private publish(settings: OtherSettings): void {
    this.cached = copyOtherSettings(settings);
  }

  /** 同步取当前缓存；未 load 过时给默认值。 */
  get(): OtherSettings {
    return copyOtherSettings(this.cached);
  }

  /** 从偏好读一次并进缓存；缺项按默认值补齐。 */
  async load(context: Context): Promise<OtherSettings> {
    let settings = copyOtherSettings(DEFAULT_OTHER_SETTINGS);
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      // `getSync` 的返回类型含 `bigint`（preferences.ValueType），这里归一成三基元类型：
      // bigint 只可能来自存进去的整数，转 number 不丢精度（本页最长的数也只有 2^31-1）。
      settings = readOtherSettings((key: string, fallback: string | number | boolean) => {
        const value: preferences.ValueType = store.getSync(key, fallback);
        if (typeof value === 'bigint') {
          return Number(value);
        }
        return value as string | number | boolean;
      });
    } catch (error) {
      console.error(`其它设置读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.publish(settings);
    return settings;
  }

  /** 整份写回并刷新缓存。 */
  async save(context: Context, settings: OtherSettings): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    const snapshot = copyOtherSettings(settings);
    const keys = OtherSettingsKeys;
    await store.put(keys.updateToVariant, snapshot.updateToVariant);
    await store.put(keys.autoCheckUpdateOnStart, snapshot.autoCheckUpdateOnStart);
    await store.put(keys.webServiceAutoStart, snapshot.webServiceAutoStart);
    await store.put(keys.autoRefresh, snapshot.autoRefresh);
    await store.put(keys.defaultToRead, snapshot.defaultToRead);
    await store.put(keys.notificationsPost, snapshot.notificationsPost);
    await store.put(keys.ignoreBatteryPermission, snapshot.ignoreBatteryPermission);
    await store.put(keys.firebaseEnable, snapshot.firebaseEnable);
    await store.put(keys.defaultBookTreeUri, snapshot.defaultBookTreeUri);
    await store.put(keys.antiAlias, snapshot.antiAlias);
    await store.put(keys.replaceEnableDefault, snapshot.replaceEnableDefault);
    await store.put(keys.autoClearExpired, snapshot.autoClearExpired);
    await store.put(keys.showAddToShelfAlert, snapshot.showAddToShelfAlert);
    await store.put(keys.showMangaUi, snapshot.showMangaUi);
    await store.put(keys.webServiceWakeLock, snapshot.webServiceWakeLock);
    await store.put(keys.sourceEditMaxLine, snapshot.sourceEditMaxLine);
    await store.put(keys.webPort, snapshot.webPort);
    await store.put(keys.processText, snapshot.processText);
    await store.put(keys.recordLog, snapshot.recordLog);
    await store.put(keys.recordHeapDump, snapshot.recordHeapDump);
    await store.put(keys.audioPlayWakeLock, snapshot.audioPlayUseWakeLock);
    await store.put(keys.importKeepName, snapshot.importKeepName);
    await store.put(keys.importKeepGroup, snapshot.importKeepGroup);
    await store.put(keys.importKeepEnable, snapshot.importKeepEnable);
    await store.put(keys.fontSort, snapshot.fontSort);
    await store.put(keys.blockSourceBrowser, snapshot.blockSourceBrowser);
    await store.put(keys.deleteBookOriginal, snapshot.deleteBookOriginal);
    await store.put(keys.remoteServerId, snapshot.remoteServerId);
    await store.flush();
    this.publish(snapshot);
  }
}

/** 返回独立副本，供页面改单字段后再存。 */
export function copyOtherSettings(source: OtherSettings): OtherSettings {
  return {
    updateToVariant: source.updateToVariant,
    autoCheckUpdateOnStart: source.autoCheckUpdateOnStart,
    webServiceAutoStart: source.webServiceAutoStart,
    autoRefresh: source.autoRefresh,
    defaultToRead: source.defaultToRead,
    notificationsPost: source.notificationsPost,
    ignoreBatteryPermission: source.ignoreBatteryPermission,
    firebaseEnable: source.firebaseEnable,
    defaultBookTreeUri: source.defaultBookTreeUri,
    antiAlias: source.antiAlias,
    replaceEnableDefault: source.replaceEnableDefault,
    autoClearExpired: source.autoClearExpired,
    showAddToShelfAlert: source.showAddToShelfAlert,
    showMangaUi: source.showMangaUi,
    webServiceWakeLock: source.webServiceWakeLock,
    sourceEditMaxLine: source.sourceEditMaxLine,
    webPort: source.webPort,
    processText: source.processText,
    recordLog: source.recordLog,
    recordHeapDump: source.recordHeapDump,
    audioPlayUseWakeLock: source.audioPlayUseWakeLock,
    importKeepName: source.importKeepName,
    importKeepGroup: source.importKeepGroup,
    importKeepEnable: source.importKeepEnable,
    fontSort: source.fontSort,
    blockSourceBrowser: source.blockSourceBrowser,
    deleteBookOriginal: source.deleteBookOriginal,
    remoteServerId: source.remoteServerId
  };
}

/** 逐字段读，缺项按上游默认值补齐。`sourceEditMaxLine` 保留上游的「小于 10 回落 MAX」归一。 */
function readOtherSettings(read: (key: string, fallback: string | number | boolean) =>
  string | number | boolean): OtherSettings {
  const d = DEFAULT_OTHER_SETTINGS;
  const keys = OtherSettingsKeys;
  const rawSourceEditMaxLine = read(keys.sourceEditMaxLine, d.sourceEditMaxLine) as number;
  const fontSort = read(keys.fontSort, d.fontSort) as number;
  return {
    updateToVariant: read(keys.updateToVariant, d.updateToVariant) as string,
    autoCheckUpdateOnStart: read(keys.autoCheckUpdateOnStart, d.autoCheckUpdateOnStart) as boolean,
    webServiceAutoStart: read(keys.webServiceAutoStart, d.webServiceAutoStart) as boolean,
    autoRefresh: read(keys.autoRefresh, d.autoRefresh) as boolean,
    defaultToRead: read(keys.defaultToRead, d.defaultToRead) as boolean,
    notificationsPost: read(keys.notificationsPost, d.notificationsPost) as boolean,
    ignoreBatteryPermission:
      read(keys.ignoreBatteryPermission, d.ignoreBatteryPermission) as boolean,
    firebaseEnable: read(keys.firebaseEnable, d.firebaseEnable) as boolean,
    defaultBookTreeUri: read(keys.defaultBookTreeUri, d.defaultBookTreeUri) as string,
    antiAlias: read(keys.antiAlias, d.antiAlias) as boolean,
    replaceEnableDefault: read(keys.replaceEnableDefault, d.replaceEnableDefault) as boolean,
    autoClearExpired: read(keys.autoClearExpired, d.autoClearExpired) as boolean,
    showAddToShelfAlert: read(keys.showAddToShelfAlert, d.showAddToShelfAlert) as boolean,
    showMangaUi: read(keys.showMangaUi, d.showMangaUi) as boolean,
    webServiceWakeLock: read(keys.webServiceWakeLock, d.webServiceWakeLock) as boolean,
    // 上游 `FeatureSettingsRepositories.kt:530`：小于 10 一律回落 Int.MAX_VALUE。
    sourceEditMaxLine: rawSourceEditMaxLine >= 10 ? rawSourceEditMaxLine : d.sourceEditMaxLine,
    webPort: read(keys.webPort, d.webPort) as number,
    processText: read(keys.processText, d.processText) as boolean,
    recordLog: read(keys.recordLog, d.recordLog) as boolean,
    recordHeapDump: read(keys.recordHeapDump, d.recordHeapDump) as boolean,
    audioPlayUseWakeLock: read(keys.audioPlayWakeLock, d.audioPlayUseWakeLock) as boolean,
    importKeepName: read(keys.importKeepName, d.importKeepName) as boolean,
    importKeepGroup: read(keys.importKeepGroup, d.importKeepGroup) as boolean,
    importKeepEnable: read(keys.importKeepEnable, d.importKeepEnable) as boolean,
    fontSort: normalizeAppFontSort(fontSort),
    blockSourceBrowser: read(keys.blockSourceBrowser, d.blockSourceBrowser) as boolean,
    deleteBookOriginal: read(keys.deleteBookOriginal, d.deleteBookOriginal) as boolean,
    remoteServerId: read(keys.remoteServerId, d.remoteServerId) as number
  };
}
