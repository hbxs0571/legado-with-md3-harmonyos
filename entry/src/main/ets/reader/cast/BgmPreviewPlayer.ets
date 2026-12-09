import { media } from '@kit.MediaKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { Strings } from '../../lib/Strings';

/**
 * 配乐试听播放器，对齐上游 `BgmPoolScreen.kt` 里那个临时 `MediaPlayer`：
 * 上游 `Play(id, path, volume)` 时 `setVolume(effect.volume, effect.volume)` —— 用的是
 * **曲目自身音量**（不含总音量与段内音量，因为试听只关心「这首本身多响」）。
 *
 * 与 `CloudTtsPreviewPlayer` 的差别：那条链路是给 TTS 合成结果试听的，带倍速换算；
 * 这里只需要按给定音量响一次，且音量必须可控，所以单独一个小类。
 */
export class BgmPreviewPlayer {
  private static instance: BgmPreviewPlayer | null = null;
  private player: media.AVPlayer | null = null;
  private generation: number = 0;

  static getInstance(): BgmPreviewPlayer {
    if (BgmPreviewPlayer.instance === null) {
      BgmPreviewPlayer.instance = new BgmPreviewPlayer();
    }
    return BgmPreviewPlayer.instance;
  }

  /**
   * 播放一个本地音频文件。
   * @param file 绝对路径（导入时复制进应用私有目录的副本）
   * @param volume 0..1，曲目自身音量
   * @param onComplete 播完回调
   * @param onError 失败回调，参数是给用户看的文案
   */
  async play(file: string, volume: number, onComplete: () => void,
    onError: (message: string) => void): Promise<void> {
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
        if (myGeneration !== this.generation) {
          return;
        }
        if (state === 'initialized') {
          player.prepare().catch((error: Error) => {
            onError(`播放失败：${error.message}`);
          });
          return;
        }
        if (state === 'prepared') {
          player.setVolume(Math.min(1, Math.max(0, volume)));
          player.play().catch((error: Error) => {
            onError(`播放失败：${error.message}`);
          });
          return;
        }
        if (state === 'completed') {
          onComplete();
          this.release();
          return;
        }
        if (state === 'error') {
          onError(Strings.get('cast_bgm_play_failed'));
          this.release();
        }
      });
      player.on('error', (error: Error) => {
        if (myGeneration !== this.generation) {
          return;
        }
        onError(`播放失败：${error.message}`);
        this.release();
      });
      player.fdSrc = { fd: handle.fd, offset: 0, length: fs.statSync(file).size };
    } catch (error) {
      onError(`播放失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 停止并释放；可重复调用。 */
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
      console.warn(`配乐试听播放器释放失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }
}
