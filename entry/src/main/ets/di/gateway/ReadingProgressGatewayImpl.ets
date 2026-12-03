/**
 * `ReadingProgressGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/WebDavReadingProgressRepository.kt`。
 *
 * 上游语义：
 * - `isConfigured` 只看「本地是否配了 WebDAV 账号」（`AppWebDav.isConfigured`），
 *   不是「本次进程网络初始化成功」——两者混用会让「服务暂时连不上」被当成「没配置」，
 *   进度同步入口在初始化失败时永久消失。
 * - `ensureConfigured()` 补一次网络初始化（幂等）。
 * - `getProgress` / `uploadProgress` 读写前都先 `ensureConfigured()`；
 *   上传成功返回上传时间戳，失败返回 null。
 *
 * 本地对应物与两处平台差异（如实记录，不假装等价）：
 * 1. 本地没有「WebDAV 初始化状态机」这一层：`lib/WebDavSync.ets` 每次操作自己
 *    读配置、建连接、用完即关。所以 `ensureConfigured()` 落成一次配置读取校验
 *    （未配置就抛错），而不是空实现——空实现会让调用方以为「已经就绪」。
 * 2. `isConfiguredFlow` 上游是 `AppWebDav.configState` 的映射流。本地没有该状态源，
 *    这里返回当前值的 Promise（契约里它本来就是 `Promise<boolean>`）；配置变更后
 *    调用方需自行重查，这一点写在注释里，不冒充「会自动推送」。
 */
import { ReadingProgress } from '../../domain/model/ReadingProgress';
import { ReadingProgressGateway } from '../../domain/gateway/ReadingProgressGateway';
import { BookProgress, createBookProgress } from '../../model/BookProgress';
import { WebDavSync } from '../../lib/WebDavSync';
import { WebDavConfigStore, isWebDavConfigured, WebDavSettings } from '../../lib/WebDavConfig';
import { appContext } from '../AppContext';

export class ReadingProgressGatewayImpl implements ReadingProgressGateway {
  /** 上游 `AppWebDav.isConfigured`：只判「有没有配账号密码」。 */
  get isConfigured(): boolean {
    return this.cachedConfigured;
  }

  /**
   * 上游 `AppWebDav.configState.map { it == WebDavConfigState.Ready }`。
   *
   * 本地没有 configState 流，这里现读一次配置；`isConfigured` 同步属性用的是
   * 最近一次异步读取的结果，所以两者可能短暂不一致（首次访问时为 false）。
   */
  get isConfiguredFlow(): Promise<boolean> {
    return this.refreshConfigured();
  }

  private cachedConfigured: boolean = false;

  private async refreshConfigured(): Promise<boolean> {
    const settings: WebDavSettings = await WebDavConfigStore.load(appContext());
    this.cachedConfigured = isWebDavConfigured(settings);
    return this.cachedConfigured;
  }

  /** 上游 `AppWebDav.ensureConfigured()`：本地等价物是「确认账号密码已配置」，未配置直接抛。 */
  async ensureConfigured(): Promise<void> {
    const configured: boolean = await this.refreshConfigured();
    if (!configured) {
      throw new Error('未配置 WebDAV 账号，无法同步阅读进度');
    }
  }

  async getProgress(name: string, author: string): Promise<ReadingProgress | undefined> {
    await this.ensureConfigured();
    const progress: BookProgress | undefined =
      await WebDavSync.downloadBookProgress(appContext(), name, author);
    if (progress === undefined) {
      return undefined;
    }
    return {
      name: progress.name,
      author: progress.author,
      durChapterIndex: progress.durChapterIndex,
      durChapterPos: progress.durChapterPos,
      durChapterTime: progress.durChapterTime,
      durChapterTitle: progress.durChapterTitle
    };
  }

  /**
   * 上游返回 `System.currentTimeMillis()` 表示上传成功、null 表示失败。
   * 本地 `WebDavSync.uploadBookProgress` 失败时抛错，所以这里捕获后返回 undefined，
   * 让调用方看到与上游一致的「上传没成功」，而不是一个未处理的异常。
   */
  async uploadProgress(progress: ReadingProgress): Promise<number | undefined> {
    await this.ensureConfigured();
    const uploadTime: number = Date.now();
    const payload: BookProgress = createBookProgress(progress.name, progress.author,
      progress.durChapterIndex, progress.durChapterPos, progress.durChapterTime,
      progress.durChapterTitle ?? '');
    try {
      await WebDavSync.uploadBookProgress(appContext(), payload);
      return uploadTime;
    } catch (error) {
      return undefined;
    }
  }
}
