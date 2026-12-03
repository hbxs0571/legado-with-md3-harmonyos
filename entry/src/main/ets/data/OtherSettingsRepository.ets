import { preferences } from '@kit.ArkData';
import { normalizeAppFontSort } from './AppFontLibrary';
import { DEFAULT_WEBDAV_ID } from '../lib/WebDavConfig';

/**
 * 「其它设置」页三个真落盘的偏好（批 9）。
 *
 * 键名照抄上游 PreferKey.kt：defaultBookTreeUri / sourceEditMaxLine / webPort，
 * 与 BackupConfig.kt 的备份白名单口径一致（defaultBookTreeUri 已在
 * BackupRepository 的 alwaysIgnored 集合里，备份时不写回，避免把本机目录带restore）。
 */
export interface OtherSettings {
  /** 书籍保存位置（目录 URI）。上游 OtherSettings.defaultBookTreeUri 为 nullable，空串表示未设置。 */
  defaultBookTreeUri: string;
  /** 源编辑框最大行数，上游默认 Int.MAX_VALUE。 */
  sourceEditMaxLine: number;
  /** Web 服务端口，上游默认 1122。 */
  webPort: number;
  /**
   * 记录调试日志开关。上游 OtherSettings.kt:22 `val recordLog: Boolean = false`，
   * 落盘键 PreferKey.kt:70 `recordLog`；AppLog.putDebug 用它门控（AppLog.kt:66-70）。
   */
  recordLog: boolean;
  /**
   * 记录堆转储开关。上游 `OtherSettings.kt:23 val recordHeapDump: Boolean = false`，
   * 落盘键 `PreferKey.kt:210 recordHeapDump`；崩溃处理里遇到 OOM 时按它决定是否
   * 顺手抓一份堆转储（`CrashHandler.kt:105-107`），关于页「创建堆转储」也按它门控。
   */
  recordHeapDump: boolean;
  /**
   * 字体列表排序档位。上游 `OtherSettings.kt:28 val fontSort: Int = 0`，
   * 落盘键 `PreferKey.kt:78 fontSort`，0..5 依次对应
   * `FontSelectGrid.kt:72-83 FontSort` 的名称升序/名称降序/大小升序/大小降序/时间升序/时间降序。
   */
  fontSort: number;
  /**
   * 删除书籍时是否一并删除源文件。上游 `help/config/LocalConfig.kt:150-154`
   * `var deleteBookOriginal: Boolean get() = getBoolean("deleteBookOriginal")`，
   * 默认 false；书架管理页删除框的勾选框初值取它（`BookshelfManageScreen.kt:201`）。
   */
  deleteBookOriginal: boolean;
  /**
   * 远程书籍导入页选中的 WebDAV 服务器。
   *
   * 上游 `help/config/ImportBookSettings.kt:16` 的 `remoteServerId: Long = 0L`，
   * 落盘键 `PreferKey.kt` 的 `remoteServerId`；`RemoteBookViewModel.initData`
   * （`ui/book/import/remote/RemoteBookViewModel.kt:126-152`）读它来决定用
   * `createWebDav(id)` 还是回落到 `AppWebDav.defaultBookWebDav`。
   *
   * 本地没有独立的 ImportBookSettings 仓储，这条偏好与其它书籍相关项一样落在
   * 「其它设置」里；默认值取 `DEFAULT_WEBDAV_ID = -1`（上游 `constant/AppConst.kt:29`），
   * 表示「用应用备份那套 WebDAV 配置」，与上游 Servers 面板首项「默认」同义。
   */
  remoteServerId: number;
}

export const DEFAULT_OTHER_SETTINGS: OtherSettings = {
  defaultBookTreeUri: '',
  sourceEditMaxLine: 2147483647,
  webPort: 1122,
  recordLog: false,
  recordHeapDump: false,
  fontSort: 0,
  deleteBookOriginal: false,
  remoteServerId: DEFAULT_WEBDAV_ID
};

export class OtherSettingsRepository {
  private readonly preferenceName: string = 'legado_other_settings';
  private readonly keyDefaultBookTreeUri: string = 'defaultBookTreeUri';
  private readonly keySourceEditMaxLine: string = 'sourceEditMaxLine';
  private readonly keyWebPort: string = 'webPort';
  private readonly keyRecordLog: string = 'recordLog';
  private readonly keyRecordHeapDump: string = 'recordHeapDump';
  private readonly keyFontSort: string = 'fontSort';
  private readonly keyDeleteBookOriginal: string = 'deleteBookOriginal';
  private readonly keyRemoteServerId: string = 'remoteServerId';
  private cached: OtherSettings = {
    defaultBookTreeUri: '',
    sourceEditMaxLine: 2147483647,
    webPort: 1122,
    recordLog: false,
    recordHeapDump: false,
    fontSort: 0,
    deleteBookOriginal: false,
    remoteServerId: DEFAULT_WEBDAV_ID
  };

  private publish(settings: OtherSettings): void {
    this.cached = {
      defaultBookTreeUri: settings.defaultBookTreeUri,
      sourceEditMaxLine: settings.sourceEditMaxLine,
      webPort: settings.webPort,
      recordLog: settings.recordLog,
      recordHeapDump: settings.recordHeapDump,
      fontSort: settings.fontSort,
      deleteBookOriginal: settings.deleteBookOriginal,
      remoteServerId: settings.remoteServerId
    };
  }

  /** 同步取当前缓存；未 load 过时给默认值。 */
  get(): OtherSettings {
    return {
      defaultBookTreeUri: this.cached.defaultBookTreeUri,
      sourceEditMaxLine: this.cached.sourceEditMaxLine,
      webPort: this.cached.webPort,
      recordLog: this.cached.recordLog,
      recordHeapDump: this.cached.recordHeapDump,
      fontSort: this.cached.fontSort,
      deleteBookOriginal: this.cached.deleteBookOriginal,
      remoteServerId: this.cached.remoteServerId
    };
  }

  /** 从偏好读一次并进缓存。 */
  async load(context: Context): Promise<OtherSettings> {
    let defaultBookTreeUri = DEFAULT_OTHER_SETTINGS.defaultBookTreeUri;
    let sourceEditMaxLine = DEFAULT_OTHER_SETTINGS.sourceEditMaxLine;
    let webPort = DEFAULT_OTHER_SETTINGS.webPort;
    let recordLog = DEFAULT_OTHER_SETTINGS.recordLog;
    let recordHeapDump = DEFAULT_OTHER_SETTINGS.recordHeapDump;
    let fontSort = DEFAULT_OTHER_SETTINGS.fontSort;
    let deleteBookOriginal = DEFAULT_OTHER_SETTINGS.deleteBookOriginal;
    let remoteServerId = DEFAULT_OTHER_SETTINGS.remoteServerId;
    try {
      const store = await preferences.getPreferences(context, this.preferenceName);
      defaultBookTreeUri = store.getSync(this.keyDefaultBookTreeUri, defaultBookTreeUri) as string;
      sourceEditMaxLine = store.getSync(this.keySourceEditMaxLine, sourceEditMaxLine) as number;
      webPort = store.getSync(this.keyWebPort, webPort) as number;
      recordLog = store.getSync(this.keyRecordLog, recordLog) as boolean;
      recordHeapDump = store.getSync(this.keyRecordHeapDump, recordHeapDump) as boolean;
      fontSort = store.getSync(this.keyFontSort, fontSort) as number;
      deleteBookOriginal =
        store.getSync(this.keyDeleteBookOriginal, deleteBookOriginal) as boolean;
      remoteServerId = store.getSync(this.keyRemoteServerId, remoteServerId) as number;
    } catch (error) {
      console.error(`其它设置读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const settings: OtherSettings = {
      defaultBookTreeUri: defaultBookTreeUri,
      sourceEditMaxLine: sourceEditMaxLine,
      webPort: webPort,
      recordLog: recordLog,
      recordHeapDump: recordHeapDump,
      fontSort: normalizeAppFontSort(fontSort),
      deleteBookOriginal: deleteBookOriginal,
      remoteServerId: remoteServerId
    };
    this.publish(settings);
    return settings;
  }

  /** 写回并刷新缓存。 */
  async save(context: Context, settings: OtherSettings): Promise<void> {
    const store = await preferences.getPreferences(context, this.preferenceName);
    await store.put(this.keyDefaultBookTreeUri, settings.defaultBookTreeUri);
    await store.put(this.keySourceEditMaxLine, settings.sourceEditMaxLine);
    await store.put(this.keyWebPort, settings.webPort);
    await store.put(this.keyRecordLog, settings.recordLog);
    await store.put(this.keyRecordHeapDump, settings.recordHeapDump);
    await store.put(this.keyFontSort, normalizeAppFontSort(settings.fontSort));
    await store.put(this.keyDeleteBookOriginal, settings.deleteBookOriginal);
    await store.put(this.keyRemoteServerId, settings.remoteServerId);
    await store.flush();
    this.publish(settings);
  }
}
