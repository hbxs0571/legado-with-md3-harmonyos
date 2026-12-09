/**
 * 备份 / 恢复的执行编排，对齐上游
 * `app/src/main/java/io/legado/app/help/storage/Backup.kt` 的 `backupLocked` 与
 * `Restore.kt` 的 `restore`。
 *
 * 为什么要有这一层：上游 `BackupRestoreRepository` 与 `WebDavBackupRepository` 都只是
 * `withContext(IO) { Backup.backupLocked(...) }` 的一行转发，真正的编排在 `Backup` 对象里。
 * 本地原先这套编排写在 `pages/Index.ets` 的页面私有方法（`runLocalBackup` /
 * `runBackupToWebDav` / `runRestoreFromWebDav` / `restoreWithSelection`）里，
 * 网关拿不到；这里把它原样搬到应用层，两个网关共用，页面后续可以改调网关。
 *
 * 与上游逐条对齐的语义：
 * - `backupLocked` 一进来就写 `lastBackupTime`（失败也算「本次已尝试」）；
 * - `path` 三档：空 → 落应用内固定目录；`file://`/绝对路径 → 当目录写文件；
 *   其它（`content://`）→ 当 URI 写；
 * - `mode` 三值 `both` / `local` / `webdav`：`webdav` 档不落本地，`both` 与 `local` 落本地；
 * - WebDAV 上传失败只记日志、不外抛（上游 `Backup.kt:322` 同款）；
 * - 恢复时 `themeMode` 与 `showRss` 由本层回写（本地 `BackupRepository.restore` 刻意不回写这两项，
 *   因为它们是「页面态 + 落盘」两处，见 `data/BackupRepository.ets:818-845` 的注释）。
 */
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { appContainer } from '../../di/AppContainer';
import { appContext } from '../../di/AppContext';
import {
  BackupIgnoreLists,
  BackupIgnoreScope,
  BackupSelection,
  RestoreResult
} from '../../data/repository/BackupRepository';
import { WebDavSync, WebDavBackupInfo } from '../../lib/WebDavSync';
import {
  WebDavConfigStore,
  WebDavSettings,
  cloneWebDavSettings,
  isWebDavConfigured
} from '../../lib/WebDavConfig';
import { BackupRestoreLock } from '../../lib/BackupRestoreLock';
import { Book } from '../../model/Book';
import { ReaderSettingsSnapshot } from '../../data/repository/ReaderSettingsRepository';
import { BookshelfLayoutSettings } from '../../model/BookshelfLayout';
import { CustomThemeSnapshot } from '../../data/model/CustomThemeColors';
import { ThemeModeResolver } from '../../data/model/ThemeModeResolver';

/** 上游 `Backup.backupLocked` 的 `mode` 三值。 */
export const BACKUP_MODE_BOTH: string = 'both';
export const BACKUP_MODE_LOCAL: string = 'local';
export const BACKUP_MODE_WEBDAV: string = 'webdav';

export class BackupRunner {
  /**
   * 建包并按 `mode` 落本地 / 传 WebDAV。整个流程在 `BackupRestoreLock` 内串行。
   *
   * @param path 目标位置。`undefined`/空串 → 应用内 `filesDir/backups`；
   *             `file://` 或绝对路径 → 当作目录，写 `<dir>/<fileName>`；
   *             其它（`content://`）→ 当作 URI，直接写该 URI。
   * @param mode `both` / `local` / `webdav`。
   */
  static async backupLocked(context: common.Context, path: string | undefined, mode: string): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await BackupRunner.backup(context, path, mode);
    });
  }

  /**
   * 已在锁内时调用（`backupLocked` 内部用它，避免队列不可重入导致自己等自己）。
   */
  static async backup(context: common.Context, path: string | undefined, mode: string): Promise<void> {
    // 对齐上游 `Backup.kt:146-149`：进备份流程就写 lastBackup，失败也算「本次已尝试」，
    // 自动备份不会因为一次失败在同一天里反复重试。
    await BackupRunner.markBackupDone(context);
    const settings: WebDavSettings = await WebDavConfigStore.load(context);
    const fileName: string = appContainer().backup.backupFileName(settings.onlyLatestBackup, settings.deviceName);
    let zipPath: string = '';
    let savedLocally: boolean = false;
    try {
      const localBooks: Book[] = (await appContainer().book.loadImportedBooks(context))
        .filter((book: Book): boolean => appContainer().book.isPersistableBook(book));
      const readerSettings: ReaderSettingsSnapshot = await appContainer().readerSettings.load(context);
      const bookshelfLayout: BookshelfLayoutSettings = await appContainer().bookshelfLayout.load(context);
      const ignoreScope: BackupIgnoreScope = await BackupRunner.ignoreScope(context, true);
      const theme = appContainer().themeSettings.currentSettings();
      zipPath = await appContainer().backup.buildBackupArchive(context, localBooks, readerSettings,
        bookshelfLayout, ignoreScope, theme.themeMode, theme.paletteIndex, theme.customTheme);

      if (mode === BACKUP_MODE_BOTH || mode === BACKUP_MODE_LOCAL) {
        await BackupRunner.deliverLocal(context, zipPath, path, fileName);
        savedLocally = true;
        await BackupRunner.markBackupDone(context);
      }
    } finally {
      if (zipPath.length > 0) {
        // 本地成功后顺手上传同一份 zip；未配置凭据则静默跳过（上游只在 WebDAV 分支里判）。
        if (savedLocally && (mode === BACKUP_MODE_BOTH || mode === BACKUP_MODE_WEBDAV)
          && isWebDavConfigured(settings)) {
          try {
            await WebDavSync.uploadBackup(context, zipPath, fileName);
            await BackupRunner.markBackupDone(context);
            await BackupRunner.cleanupOldBackups(context, settings, fileName);
            await BackupRunner.uploadBackgrounds(context);
          } catch (error) {
            // 上游 `Backup.kt:322` 的 both 分支同样只记日志、不外抛：本地成功不该被 WebDAV 失败判为失败。
            console.error(`[BackupRunner] WebDAV 上传失败: ${error instanceof Error ? error.message : String(error)}`);
          }
        }
        try {
          fileIo.unlinkSync(zipPath);
        } catch (error) {
          console.error(`[BackupRunner] 清理临时 zip 失败: ${error}`);
        }
      }
    }
  }

  /**
   * 从 URI 恢复：拷到缓存 → 校验解压 → 导入 → 回写主题模式与订阅入口开关。
   * 对齐上游 `Restore.restore(context, uri)`（`Restore.kt:91-116`）。
   */
  static async restoreLocalLocked(context: common.Context, uri: string): Promise<RestoreResult> {
    let result: RestoreResult | undefined = undefined;
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      const zipPath: string = `${context.cacheDir}/legado-android-restore-${Date.now()}.zip`;
      let selection: BackupSelection | undefined = undefined;
      try {
        const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
        try {
          fileIo.copyFileSync(source.fd, zipPath);
        } finally {
          fileIo.closeSync(source);
        }
        selection = await appContainer().backup.prepareBackupArchive(context, zipPath);
        result = await BackupRunner.restoreSelection(context, selection);
      } finally {
        try {
          fileIo.unlinkSync(zipPath);
        } catch (error) {
          console.error(`[BackupRunner] 清理恢复临时包失败: ${error}`);
        }
        if (selection !== undefined) {
          await appContainer().backup.discardSelection(selection);
        }
      }
    });
    if (result === undefined) {
      throw new Error('恢复未执行');
    }
    return result;
  }

  /** 从已解压的 ZIP 工作目录恢复（WebDAV 下载后走这条）。 */
  static async restoreSelectionLocked(context: common.Context, selection: BackupSelection): Promise<RestoreResult> {
    let result: RestoreResult | undefined = undefined;
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      result = await BackupRunner.restoreSelection(context, selection);
    });
    if (result === undefined) {
      throw new Error('恢复未执行');
    }
    return result;
  }

  /**
   * 真正执行导入。**必须在 `BackupRestoreLock` 内调用**（队列不可重入）。
   */
  static async restoreSelection(context: common.Context, selection: BackupSelection): Promise<RestoreResult> {
    const localBooks: Book[] = (await appContainer().book.loadImportedBooks(context))
      .filter((book: Book): boolean => appContainer().book.isPersistableBook(book));
    const currentSettings: ReaderSettingsSnapshot = appContainer().readerSettings.currentSettings();
    const currentBookshelfLayout: BookshelfLayoutSettings = await appContainer().bookshelfLayout.load(context);
    const result: RestoreResult = await appContainer().backup.restore(context, selection, localBooks,
      currentSettings, currentBookshelfLayout, await BackupRunner.ignoreScope(context, false));
    await BackupRunner.applyRestoredTheme(context, result);
    return result;
  }

  /**
   * 回写 `themeMode` 与 `showRss`。
   *
   * 本地 `BackupRepository.restore` 只把这两个值放进 `RestoreResult` 不回写，注释写明
   * 「由调用方 Index.ets 走 applyThemeMode 应用，与上游 Restore.kt:326-335 同序」。
   * 网关没有页面态，所以在这里补齐：先落盘、再应用系统色模式。
   */
  private static async applyRestoredTheme(context: common.Context, result: RestoreResult): Promise<void> {
    if (result.themeMode !== undefined) {
      const themeMode: string = result.themeMode;
      // `ThemeSettingsRepository` 没有 `update(transform)`，只能 load → 改 → save。
      // `load()` 返回的是完整快照，改一个字段不会丢其余 70 多个。
      const snapshot = await appContainer().themeSettings.load(context);
      snapshot.themeMode = themeMode;
      await appContainer().themeSettings.save(context, snapshot);
      ThemeModeResolver.apply(context, themeMode);
    }
    if (result.showRss !== undefined) {
      const showRss: boolean = result.showRss;
      await appContainer().appShellSettings.update(context, (value) => {
        const next = value;
        next.showRss = showRss;
        return next;
      });
    }
  }

  /**
   * 把建好的 zip 交到目标位置。
   *
   * 三档与上游 `Backup.kt:262-296` 一一对应；`path` 为空时落应用内 `filesDir/backups`
   * （本地替代 `context.getExternalFilesDir(null)`——NEXT 上没有等价的外部私有目录，
   * 应用内目录不需要任何权限，见 `pages/Index.ets:8412-8424` 的注释）。
   */
  private static async deliverLocal(context: common.Context, zipPath: string,
    path: string | undefined, fileName: string): Promise<void> {
    const target: string = path === undefined ? '' : path.trim();
    let destination: string = '';
    let isUri: boolean = false;
    if (target.length === 0) {
      const dir: string = `${context.filesDir}/backups`;
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir);
      }
      destination = `${dir}/${fileName}`;
    } else if (target.startsWith('file://') || target.startsWith('/')) {
      const dir: string = target.startsWith('file://') ? target.substring('file://'.length) : target;
      destination = dir.endsWith('/') ? `${dir}${fileName}` : `${dir}/${fileName}`;
    } else {
      destination = target;
      isUri = true;
    }
    const input = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
    try {
      // 带 TRUNC：同名文件要整体覆盖，否则新包比旧包短会留下旧尾部。
      const flags: number = isUri
        ? (fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
        : (fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      const output = fileIo.openSync(destination, flags);
      try {
        fileIo.copyFileSync(input.fd, output.fd);
      } finally {
        fileIo.closeSync(output);
      }
    } finally {
      fileIo.closeSync(input);
    }
  }

  /**
   * 只保留最新备份：远端一定清；本地只在用户显式设过备份目录时清
   * （picker 保存的位置不属于我们，绝不删用户文件）。对齐 `pages/Index.ets:8296-8325`。
   */
  private static async cleanupOldBackups(context: common.Context, settings: WebDavSettings,
    keep: string): Promise<void> {
    if (!settings.onlyLatestBackup) {
      return;
    }
    if (isWebDavConfigured(settings)) {
      try {
        await WebDavSync.deleteOtherBackups(context, keep);
      } catch (error) {
        console.error(`[BackupRunner] 清理远端旧备份失败: ${error}`);
      }
    }
    const backupDir: string = settings.backupPath.trim();
    if (backupDir.length === 0) {
      return;
    }
    try {
      const names: string[] = fileIo.listFileSync(backupDir);
      for (const name of names) {
        // 只认我们自己生成的 backup*.zip，目录里别的文件一律不碰。
        if (name === keep || !name.startsWith('backup') || !name.endsWith('.zip')) {
          continue;
        }
        try {
          fileIo.unlinkSync(`${backupDir}/${name}`);
        } catch (error) {
          console.error(`[BackupRunner] 删除旧备份 ${name} 失败: ${error}`);
        }
      }
    } catch (error) {
      console.error(`[BackupRunner] 列出备份目录失败: ${error}`);
    }
  }

  /** 补传背景图（上游 `Backup.kt` 收尾的 `AppWebDav.upBgs`）。失败只记日志。 */
  private static async uploadBackgrounds(context: common.Context): Promise<void> {
    const settings: WebDavSettings = await WebDavConfigStore.load(context);
    if (!isWebDavConfigured(settings)) {
      return;
    }
    try {
      const uploaded: number = await WebDavSync.uploadBackgrounds(context, BackupRunner.backgroundImagePaths());
      if (uploaded > 0) {
        console.info(`[BackupRunner] 已补传 ${uploaded} 张背景图到 WebDAV。`);
      }
    } catch (error) {
      console.error(`[BackupRunner] 上传背景图失败: ${error}`);
    }
  }

  /**
   * 当前被引用的背景图路径集合。
   *
   * 上游 `Backup.kt:340-352` 从 `ReadBookConfig` 与 `ThemeConfig` 里取；本地这两份分别是
   * `readerSettings`（`bgStr`/`bgStrNight`，`bgType === 2` 表示自定义图）与
   * `themeSettings`（四张大容器/项目背景图）。半透明副本是派生产物，也算引用，
   * 否则启动清理会删掉、下一帧再重建。
   */
  private static backgroundImagePaths(): string[] {
    const paths: string[] = [];
    const push = (path: string): void => {
      if (path.length > 0 && !paths.includes(path)) {
        paths.push(path);
      }
    };
    const reader = appContainer().readerSettings.currentSettings();
    if (reader.bgType === 2) {
      push(reader.bgStr);
    }
    if (reader.bgTypeNight === 2) {
      push(reader.bgStrNight);
    }
    const theme = appContainer().themeSettings.currentSettings();
    push(theme.backgroundImage);
    push(theme.backgroundImageNight);
    push(theme.largeContainerBackgroundImageLight);
    push(theme.largeContainerBackgroundImageDark);
    push(theme.itemBackgroundImageLight);
    push(theme.itemBackgroundImageDark);
    return paths;
  }

  /**
   * 取某一侧生效的忽略名单（备份侧 / 恢复侧）。
   *
   * 上游 `BackupConfig` 的四个列表是 `Flow`，调用时直接可用；本地 `loadIgnoreLists`
   * 是异步读 preferences，所以这里也是 async，由 `backup` / `restoreSelection` await。
   */
  static async ignoreScope(context: common.Context, backupSide: boolean): Promise<BackupIgnoreScope> {
    const lists: BackupIgnoreLists = await appContainer().backup.loadIgnoreLists(context);
    return appContainer().backup.ignoreScopeOf(lists, backupSide);
  }

  /** 取最新一份 WebDAV 备份（对齐上游 `AppWebDav.lastBackUp()`）。 */
  static async latestBackup(context: common.Context): Promise<WebDavBackupInfo | undefined> {
    return await WebDavSync.latestBackup(context);
  }

  /** 记一次备份时间（写 `legado_webdav_settings` 的 `lastBackupTime`）。失败只记日志。 */
  private static async markBackupDone(context: common.Context): Promise<void> {
    const current: WebDavSettings = await WebDavConfigStore.load(context);
    const next: WebDavSettings = cloneWebDavSettings(current);
    next.lastBackupTime = Date.now();
    try {
      await WebDavConfigStore.save(context, next);
    } catch (error) {
      console.error(`[BackupRunner] 记录备份时间失败: ${error}`);
    }
  }
}

/** 取应用上下文（供网关转发用，避免各处重复 import）。 */
export function backupContext(): common.Context {
  return appContext();
}
