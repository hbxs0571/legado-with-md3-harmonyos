/**
 * 文件下载的后台承载。
 *
 * ## 上游对应
 * `service/DownloadService.kt`（279 行）。上游用 Android 系统的 `DownloadManager`：
 * `startDownload(url, fileName)` → `DownloadManager.Request(Uri.parse(url))` +
 * `setDestinationInExternalPublicDir(DIRECTORY_DOWNLOADS, fileName)` + `enqueue()`；
 * 每秒 `queryState()` 轮询一次进度，`STATUS_SUCCESSFUL` 时 `openDownload()`
 * 用 `getUriForDownloadedFile` 取 uri 再按扩展名选 Intent 打开；
 * `IntentAction.stop` 调 `downloadManager.remove(downloadId)`。
 *
 * ## 鸿蒙上怎么落
 * 对应能力是 `@ohos.request.downloadFile(context, config)`
 * （`@ohos.request.d.ts:373` 的 Promise 版），返回 `DownloadTask`
 * （`:680`），支持 `on('progress')`/`on('complete')`/`on('fail')`/`on('pause')`/
 * `on('remove')` 事件 —— **不需要像上游那样每秒轮询**，事件驱动即可。
 *
 * ## 平台差异（如实标注）
 * 1. **保存位置**：上游直接写公共 `Download/` 目录；鸿蒙应用只能写自己的沙箱
 *    （`context.filesDir/download/`）。要落到用户可见位置需要 `FilePicker`
 *    让用户选目录，而下载是后台动作、无法中途弹选择器。**所以文件落在沙箱，
 *    由调用方用 `getSandboxPath()` 取路径后走系统分享/另存为。**
 * 2. **打开文件**：上游 `openFileUri(uri, type)` 直接调系统打开；鸿蒙对应
 *    `WantLauncher`（本地 `lib/WantLauncher.ets` 已有）。
 * 3. **通知**：上游每个下载一条独立通知（`NotificationId.Download + index`）；
 *    本地用一条汇总通知（`NOTIFICATION_ID_DOWNLOAD`）显示当前进度，
 *    理由是多条通知的 id 需要跨会话稳定分配，而 `request` 的 `downloadId`
 *    重启后会变。
 */
import { request } from '@kit.BasicServicesKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { PlatformBackgroundTask } from '../platform/BackgroundTask';
import { fileIo } from '@kit.CoreFileKit';
import { BackgroundTaskHost, NOTIFICATION_ID_DOWNLOAD } from './BackgroundTaskHost';
import { Strings } from '../lib/Strings';

/** 单个下载任务的状态，对齐上游 `DownloadInfo` 与 `DownloadManager` 的 STATUS_*。 */
export interface DownloadInfo {
  url: string;
  fileName: string;
  /** 已下载字节。 */
  downloaded: number;
  /** 总字节；`-1` 表示服务端未给 Content-Length。 */
  total: number;
  /** 沙箱内落盘路径。 */
  path: string;
  /** 是否完成。 */
  complete: boolean;
  /** 失败原因；空串表示未失败。 */
  error: string;
}

export class DownloadService {
  private static readonly host: BackgroundTaskHost = new BackgroundTaskHost(
    'DownloadService', PlatformBackgroundTask.MODE_DATA_TRANSFER, NOTIFICATION_ID_DOWNLOAD);
  /** 键是 `url`（上游用 downloadId，但本地 `request` 的 id 重启会变，url 更稳）。 */
  private static downloads: Map<string, DownloadInfo> = new Map<string, DownloadInfo>();
  /** 存活的任务句柄，用于取消。 */
  private static tasks: Map<string, request.DownloadTask> = new Map<string, request.DownloadTask>();

  /** 上游 `DownloadService` 是否有活任务。 */
  static isRunning(): boolean {
    return DownloadService.downloads.size > 0;
  }

  /** 当前全部任务快照（上游 `downloads` 哈希表）。 */
  static list(): DownloadInfo[] {
    return Array.from(DownloadService.downloads.values());
  }

  /** 查一个任务的快照。 */
  static info(url: string): DownloadInfo | undefined {
    return DownloadService.downloads.get(url);
  }

  /**
   * 开始下载（上游 `IntentAction.start`）。
   *
   * 上游的去重判据是 `downloads.values.any { it.url == url }`，这里一致。
   * 失败**不抛**，返回 `false` 并把原因记进 `DownloadInfo.error`
   * （上游 `catch` 里 `toastOnUi(msg)` + `AppLog.put(msg, it)`）。
   */
  static async start(context: Context, url: string, fileName: string): Promise<boolean> {
    if (DownloadService.downloads.has(url)) {
      console.info('[DownloadService] 已在下载列表');
      return false;
    }
    const dir: string = `${context.filesDir}/download`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir);
      }
    } catch (error) {
      console.warn(`[DownloadService] 建下载目录失败: ${DownloadService.errorText(error as BusinessError)}`);
    }
    const path: string = `${dir}/${fileName}`;
    const info: DownloadInfo = {
      url: url,
      fileName: fileName,
      downloaded: 0,
      total: -1,
      path: path,
      complete: false,
      error: ''
    };
    DownloadService.downloads.set(url, info);
    await DownloadService.host.begin(context, '正在下载', fileName);
    try {
      const config: request.DownloadConfig = {
        url: url,
        filePath: path,
        enableMetered: true,
        enableRoaming: true,
        title: fileName,
        description: fileName,
        background: true
      };
      const task: request.DownloadTask = await request.downloadFile(context, config);
      DownloadService.tasks.set(url, task);
      task.on('progress', (receivedSize: number, totalSize: number) => {
        DownloadService.onProgress(url, receivedSize, totalSize);
      });
      task.on('complete', () => {
        DownloadService.onComplete(url);
      });
      task.on('fail', (err: number) => {
        DownloadService.onFail(url, err);
      });
      return true;
    } catch (error) {
      const message: string = DownloadService.errorText(error as BusinessError);
      info.error = message;
      console.warn(`[DownloadService] 下载启动失败: ${message}`);
      DownloadService.downloads.delete(url);
      await DownloadService.host.end();
      return false;
    }
  }

  /**
   * 取消下载（上游 `IntentAction.stop` → `downloadManager.remove`）。
   *
   * 已完成的文件保留（上游 `if (!completeDownloads.contains(id)) downloadManager.remove(id)`）。
   */
  static async stop(url: string): Promise<void> {
    const info: DownloadInfo | undefined = DownloadService.downloads.get(url);
    const task: request.DownloadTask | undefined = DownloadService.tasks.get(url);
    if (task !== undefined && (info === undefined || !info.complete)) {
      try {
        await task.delete();
      } catch (error) {
        console.info(`[DownloadService] 删除任务: ${DownloadService.errorText(error as BusinessError)}`);
      }
    }
    DownloadService.tasks.delete(url);
    DownloadService.downloads.delete(url);
    if (DownloadService.downloads.size === 0) {
      await DownloadService.host.end();
    }
  }

  /** 取消全部。 */
  static async stopAll(): Promise<void> {
    const urls: string[] = Array.from(DownloadService.downloads.keys());
    for (const url of urls) {
      await DownloadService.stop(url);
    }
  }

  /**
   * 沙箱内落盘路径（供调用方分享/另存为）。
   *
   * 平台差异说明见文件头：鸿蒙无法由后台直接写公共 Download 目录。
   */
  static sandboxPath(url: string): string {
    return DownloadService.downloads.get(url)?.path ?? '';
  }

  private static onProgress(url: string, receivedSize: number, totalSize: number): void {
    const info: DownloadInfo | undefined = DownloadService.downloads.get(url);
    if (info === undefined) {
      return;
    }
    info.downloaded = receivedSize;
    info.total = totalSize;
    const percent: number = totalSize > 0 ? Math.floor((receivedSize * 100) / totalSize) : -1;
    const text: string = percent >= 0 ? `${info.fileName} ${percent}%` : `${info.fileName} 下载中`;
    DownloadService.host.update('正在下载', text).catch(() => {});
  }

  private static onComplete(url: string): void {
    const info: DownloadInfo | undefined = DownloadService.downloads.get(url);
    if (info === undefined) {
      return;
    }
    info.complete = true;
    info.downloaded = info.total > 0 ? info.total : info.downloaded;
    DownloadService.host.update(Strings.get('download_success'), info.fileName).catch(() => {});
    DownloadService.tasks.delete(url);
    // 上游 `successDownload` 会立刻 `openDownload`；本地不自动打开（后台无 UI 上下文），
    // 由调用方用 `sandboxPath(url)` 取路径后决定。
  }

  private static onFail(url: string, err: number): void {
    const info: DownloadInfo | undefined = DownloadService.downloads.get(url);
    if (info !== undefined) {
      info.error = `错误码 ${err}`;
    }
    console.warn(`[DownloadService] 下载失败 ${url}: ${err}`);
    DownloadService.tasks.delete(url);
    if (DownloadService.downloads.size === 0) {
      DownloadService.host.end().catch(() => {});
    }
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}
