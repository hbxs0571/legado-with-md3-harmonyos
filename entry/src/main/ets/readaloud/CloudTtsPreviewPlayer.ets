import { media } from '@kit.MediaKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { readAloudPlaybackRate } from './PlaybackTimer';
import { Strings } from '../lib/Strings';

/**
 * 云 TTS 试听播放器，对齐上游 `CloudTtsScreen.kt:131-152` 的 `PlayPreview` 副作用：
 * 上游在页面里临时建一个 `MediaPlayer`，reset → setDataSource → prepare → start，
 * 失败时报 `preview_playback_failed`。本地用 AVPlayer 做同一件事：
 * 换文件先 stop+release 上一个实例，播放结束后自动释放。
 *
 * 与 `HttpTtsPlayer.playFile` 的差别：那条链路承担正式朗读（有预合成、代次校验、
 * 缓存 md5、串行队列），试听只要「响一次就完」，所以单独一个小类，不复用那条重逻辑。
 */
export class CloudTtsPreviewPlayer {
  private static instance: CloudTtsPreviewPlayer | null = null;
  private player: media.AVPlayer | null = null;
  private generation: number = 0;

  static getInstance(): CloudTtsPreviewPlayer {
    if (CloudTtsPreviewPlayer.instance === null) {
      CloudTtsPreviewPlayer.instance = new CloudTtsPreviewPlayer();
    }
    return CloudTtsPreviewPlayer.instance;
  }

  /**
   * 播放一个本地音频文件。
   * @param file 绝对路径（合成器已 mkdir 父目录并写盘）
   * @param rate 播放倍速（0..80 档位，经 readAloudPlaybackRate 换算）
   * @param onComplete 播完回调；试听传空实现，朗读链路用它推进到下一段
   * @param onError 播放失败回调，参数是给用户看的文案
   * @param onDuration 可选：prepared 后上报总时长（毫秒），供音效按千分位排期
   *   （上游 `HttpReadAloudService.kt:200` 的 `exoPlayer.duration` 同源）
   */
  async play(file: string, rate: number, onComplete: () => void,
    onError: (message: string) => void,
    onDuration?: (durationMs: number) => void): Promise<void> {
    this.generation += 1;
    const myGeneration = this.generation;
    await this.release();
    try {
      const player = await media.createAVPlayer();
      if (myGeneration !== this.generation) {
        await player.release();
        return;
      }
      this.player = player;
      const handle = fs.openSync(file, fs.OpenMode.READ_ONLY);
      player.on('stateChange', (state: string) => {
        if (myGeneration !== this.generation) { return; }
        if (state === 'initialized') {
          player.prepare().catch((error: Error) => {
            onError(`试听播放失败：${error.message}`);
          });
          return;
        }
        if (state === 'prepared') {
          player.setPlaybackRate(readAloudPlaybackRate(rate));
          if (onDuration !== undefined) {
            // 上游在 `onMediaItemTransition` 里读 `exoPlayer.duration`，拿不到就让调度端
            // 走「立刻响」的 fallback（`C.TIME_UNSET || durationMs <= 0L`）。
            try {
              const total: number = player.duration;
              onDuration(total > 0 ? total : 0);
            } catch (error) {
              console.warn(`试听播放器取时长失败：${(error as Error).message}`);
              onDuration(0);
            }
          }
          player.play().catch((error: Error) => {
            onError(`试听播放失败：${error.message}`);
          });
          return;
        }
        if (state === 'completed') {
          onComplete();
          this.release();
          return;
        }
        if (state === 'error') {
          onError(Strings.get('cloud_tts_preview_playback_failed'));
          this.release();
        }
      });
      player.on('error', (error: Error) => {
        if (myGeneration !== this.generation) { return; }
        onError(`试听播放失败：${error.message}`);
        this.release();
      });
      player.fdSrc = { fd: handle.fd, offset: 0, length: fs.statSync(file).size };
    } catch (error) {
      onError(`试听播放失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 释放当前播放器；可重复调用。 */
  async release(): Promise<void> {
    const player = this.player;
    this.player = null;
    if (player === null) {
      return;
    }
    try {
      player.off('stateChange');
      player.off('error');
      await player.release();
    } catch (error) {
      console.warn(`试听播放器释放失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }
}
