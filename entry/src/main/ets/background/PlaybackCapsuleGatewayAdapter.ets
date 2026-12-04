/**
 * 播放胶囊的网关适配器（上游 `service/playback/PlaybackCapsuleGatewayAdapter.kt`）。
 *
 * ## 上游对应
 * `service/playback/PlaybackCapsuleGatewayAdapter.kt`（约 250 行）。它实现
 * `PlaybackCapsuleGateway` 接口，把「朗读/有声书正在播什么」翻译成
 * `PlaybackCapsuleState` 给桌面/锁屏胶囊用。数据源是
 * `ReadAloud.bookSession` 与 `AudioPlay` 两个运行时单例。
 *
 * ## 本地怎么落
 * 本地已有一个完整实现：`di/gateway/PlaybackCapsuleGatewayImpl.ets`，
 * 它从 `readaloud/ReadAloudSessionStore.ets` 读朗读态、有声书侧如实返回不可用。
 * **本类不是第二个实现**——它是把 `PlaybackCapsuleGatewayImpl` 的对外方法
 * 按上游适配器的形态再包一层，让 `background/` 目录里能按上游文件清单一一对应，
 * 同时避免两处各写一份读取逻辑。
 *
 * 之所以不做成「直接删掉、只留 gateway impl」：上游 `service/playback/` 目录下
 * 确实有这个文件，任务书要求 13 个 Service 承载逐项对应；但本地架构里
 * gateway impl 已经承担了它的全部职责，所以这里**委托而不是重写**。
 */
import { PlaybackCapsuleGatewayImpl } from '../di/gateway/PlaybackCapsuleGatewayImpl';
import { PlaybackCapsuleState } from '../domain/model/PlaybackCapsuleState';

export class PlaybackCapsuleGatewayAdapter {
  private readonly delegate: PlaybackCapsuleGatewayImpl;

  constructor(delegate: PlaybackCapsuleGatewayImpl) {
    this.delegate = delegate;
  }

  /** 上游 `readAloudSnapshot()`：当前朗读态。 */
  async readAloudSnapshot(): Promise<PlaybackCapsuleState> {
    return await this.delegate.state;
  }

  /** 上游 `setSessionAvailable(source, available)`。 */
  setSessionAvailable(source: string, available: boolean): void {
    this.delegate.setSessionAvailable(source, available);
  }

  /** 上游 `togglePause(source)`。 */
  togglePause(source: string): void {
    this.delegate.togglePause(source);
  }

  /** 上游 `stop(source)`。 */
  stop(source: string): void {
    this.delegate.stop(source);
  }

  /** 上游 `prepareAudioBook(bookUrl)`。 */
  prepareAudioBook(bookUrl: string): void {
    this.delegate.prepareAudioBook(bookUrl);
  }

  /** 上游 `clearPreparedAudioBook(bookUrl)`。 */
  clearPreparedAudioBook(bookUrl: string): void {
    this.delegate.clearPreparedAudioBook(bookUrl);
  }
}
