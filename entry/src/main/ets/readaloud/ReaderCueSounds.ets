/**
 * 朗读单元身上挂的音效串：解析、预读与按位置起播。
 *
 * 上游对应物是 `help/readaloud/playback/ReadAloudEffectPlayer.kt`（第三条音轨）+ 两个消费端：
 * - 系统 TTS 直读：`TTSReadAloudService.kt:261 playCueSounds(nowSpeak)` —— 引擎 speak 前立刻响；
 * - HTTP/云路由：`HttpReadAloudService.kt:189-219 scheduleCueSounds(index)` —— `prime` 预读，
 *   `permille > 0` 时按「当前播放位置 + 剩余时长 × permille / 1000」排到媒体时钟上，到点 `play`。
 *
 * 串的格式契约在 `reader/cast/RegexCastSplitter` 底部（SOUND_SEPARATOR / OFFSET_SEPARATOR），
 * 生产方是 `RegexCastSplitter.split`，本文件是本地唯一解析端，两边分隔符必须一致。
 *
 * 三条与上游同源的语义：
 * - 音效**不另起朗读单元**：一个单元就是一次串行的 TTS 合成请求，多一个单元多一次等待。
 *   因此千分位只能按命中字符在单元内的占比估算，不是精确时长。
 * - 同一个单元只响一次（上游 `soundedCue` 判据）：系统 TTS 的 onDone 与翻页重入都可能
 *   重进同一个单元，重响会叠音。
 * - 一次触发响一次；同一单元挂几条就同时响几条，响完自释放，不循环、不渐变。
 *
 * 平台差异（已核 SDK，不是近似实现）：Android 侧用 ExoPlayer 的 `createMessage().setPosition()`
 * 把起播钉在媒体时钟的某个位置；鸿蒙 AVPlayer 没有「在播放位置 X 回调」的 API
 * （`@ohos.multimedia.media.d.ts` 的 AVPlayer 只有 timeUpdate 周期回调，粒度 100ms 且不给
 * 任意定位触发点）。本地用 `prepared` 时读到的总时长 × permille 折成 setTimeout 延迟，
 * 与上游 `durationMs * permille / 1000L` 是同一个算式；`prime` 预读仍是必需的，
 * 否则到点现建播放器会晚几百毫秒。
 */
import { media } from '@kit.MediaKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { OFFSET_SEPARATOR, SOUND_SEPARATOR } from '../reader/cast/RegexCastSplitter';

/** 一条待播音效：文件路径 + 延迟千分位（0..1000）。 */
export interface CueSound {
  path: string;
  permille: number;
}

export class ReaderCueSounds {
  private static instance: ReaderCueSounds | null = null;

  /** 已经取过音效串的单元起点，避免同一单元重入时叠音（上游 `soundedCue`）。 */
  private soundedUnitStart: number = -1;
  private soundedUnitTaken: boolean = false;
  /** 正在响的播放器（停止时要释放）。 */
  private active: media.AVPlayer[] = [];
  /** 已 prime 备好、还没响的播放器，键是路径（上游 `ready: HashMap<String, MediaPlayer>`）。 */
  private ready: Map<string, media.AVPlayer> = new Map<string, media.AVPlayer>();
  /** 定时起播的计时器，停止时全部清掉。 */
  private timers: number[] = [];
  private released: boolean = false;

  static getInstance(): ReaderCueSounds {
    if (ReaderCueSounds.instance === null) {
      ReaderCueSounds.instance = new ReaderCueSounds();
    }
    return ReaderCueSounds.instance;
  }

  /** 解析一个音效串。空串返回空数组。 */
  static parse(soundEffect: string): CueSound[] {
    const result: CueSound[] = [];
    if (soundEffect.length === 0) {
      return result;
    }
    const lines: string[] = soundEffect.split(SOUND_SEPARATOR);
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (line === undefined || line.trim().length === 0) {
        continue;
      }
      const at: number = line.indexOf(OFFSET_SEPARATOR);
      if (at > 0) {
        const path: string = line.substring(0, at);
        const raw: string = line.substring(at + 1);
        const value: number = Number.parseInt(raw, 10);
        const permille: number = Number.isNaN(value) ? 0 : Math.max(0, Math.min(1000, value));
        result.push({ path: path, permille: permille });
      } else {
        result.push({ path: line, permille: 0 });
      }
    }
    return result;
  }

  /**
   * 这一单元的音效；同一单元第二次问返回空数组。
   * `unitStart` 是单元在整章 body 里的起点，就是「同一个单元」的判据。
   */
  take(unitStart: number, soundEffect: string): CueSound[] {
    if (this.released || soundEffect.length === 0) {
      return [];
    }
    if (this.soundedUnitTaken && this.soundedUnitStart === unitStart) {
      return [];
    }
    this.soundedUnitStart = unitStart;
    this.soundedUnitTaken = true;
    return ReaderCueSounds.parse(soundEffect);
  }

  /**
   * 系统 TTS 直读路径：引擎 speak 前立刻响（上游 `playCueSounds` 不看千分位）。
   * 自己 take，调用方不用先调 take。
   */
  playNow(unitStart: number, soundEffect: string, onError: (message: string) => void): void {
    const sounds: CueSound[] = this.take(unitStart, soundEffect);
    if (sounds.length === 0) {
      return;
    }
    for (let i = 0; i < sounds.length; i++) {
      const sound = sounds[i];
      if (sound === undefined) {
        continue;
      }
      this.fire(sound.path, onError);
    }
  }

  /**
   * HTTP/云路由：按千分位排期，`durationMs` 是这一句音频的总时长。
   *
   * 与上游 `scheduleCueSounds` 同序：`permille <= 0` 立刻响；否则延迟
   * `durationMs * permille / 1000`（上游用 `coerceAtMost(durationMs)` 兜顶）。
   * `durationMs <= 0`（拿不到时长）同样立刻响，对齐上游 `C.TIME_UNSET || durationMs <= 0L`。
   */
  schedule(sounds: CueSound[], durationMs: number, onError: (message: string) => void): void {
    for (let i = 0; i < sounds.length; i++) {
      const sound = sounds[i];
      if (sound === undefined) {
        continue;
      }
      if (sound.permille <= 0 || durationMs <= 0) {
        this.fire(sound.path, onError);
        continue;
      }
      const delay: number = Math.min(durationMs, durationMs * sound.permille / 1000);
      const timer: number = setTimeout((): void => {
        ReaderCueSounds.removeTimer(timer);
        this.fire(sound.path, onError);
      }, Math.round(delay));
      this.timers.push(timer);
    }
  }

  /** 提前把音频读好（上游 `prime`）：句子起播时调用，到点 `fire` 直接 start。 */
  prime(paths: string[]): void {
    for (let i = 0; i < paths.length; i++) {
      const path = paths[i];
      if (path === undefined || path.length === 0 || this.released) {
        continue;
      }
      if (this.ready.has(path)) {
        continue;
      }
      this.start(path, true, (message: string): void => {
        console.warn(`[CueSounds] 预读音效失败：${message}`);
      });
    }
  }

  /** 停止朗读、切章、换书时调用：清计时器、释放所有播放器、重置「同单元只响一次」。 */
  reset(): void {
    this.soundedUnitStart = -1;
    this.soundedUnitTaken = false;
    for (let i = 0; i < this.timers.length; i++) {
      const timer = this.timers[i];
      if (timer !== undefined) {
        clearTimeout(timer);
      }
    }
    this.timers = [];
    this.ready.forEach((player: media.AVPlayer): void => {
      ReaderCueSounds.releaseQuietly(player);
    });
    this.ready.clear();
    for (let i = 0; i < this.active.length; i++) {
      const player = this.active[i];
      if (player !== undefined) {
        ReaderCueSounds.releaseQuietly(player);
      }
    }
    this.active = [];
  }

  private static removeTimer(timer: number): void {
    const instance = ReaderCueSounds.instance;
    if (instance === null) {
      return;
    }
    const at: number = instance.timers.indexOf(timer);
    if (at >= 0) {
      instance.timers.splice(at, 1);
    }
  }

  private static releaseQuietly(player: media.AVPlayer): void {
    try {
      player.off('stateChange');
      player.off('error');
    } catch (_) {
      // 已释放时 off 会抛，忽略
    }
    player.release().catch((error: Error): void => {
      console.warn(`[CueSounds] 释放音效播放器失败：${error.message}`);
    });
  }

  /** 到点起播：有备好的就直接 start，没有就现读（会慢几百毫秒，上游同样）。 */
  private fire(path: string, onError: (message: string) => void): void {
    if (this.released) {
      return;
    }
    const parked = this.ready.get(path);
    if (parked !== undefined) {
      this.ready.delete(path);
      this.active.push(parked);
      parked.play().catch((error: Error): void => {
        onError(`音效播放失败：${error.message}`);
        ReaderCueSounds.releaseQuietly(parked);
      });
      return;
    }
    this.start(path, false, onError);
  }

  /**
   * 建播放器并准备。
   * @param parked true 时只 prepared 不 play（等 fire）；false 时 prepared 后立刻 play。
   */
  private start(path: string, parked: boolean, onError: (message: string) => void): void {
    media.createAVPlayer().then((player: media.AVPlayer): void => {
      if (this.released) {
        ReaderCueSounds.releaseQuietly(player);
        return;
      }
      let handle: fs.File | null = null;
      try {
        handle = fs.openSync(path, fs.OpenMode.READ_ONLY);
      } catch (error) {
        onError(`音效文件打不开：${(error as Error).message}`);
        ReaderCueSounds.releaseQuietly(player);
        return;
      }
      if (handle === null) {
        return;
      }
      const opened: fs.File = handle;
      player.on('error', (error: Error): void => {
        onError(`音效播放失败：${error.message}`);
        this.retire(player);
      });
      player.on('stateChange', (state: string): void => {
        if (state === 'initialized') {
          player.prepare().catch((error: Error): void => {
            onError(`音效加载失败：${error.message}`);
            this.retire(player);
          });
        } else if (state === 'prepared') {
          if (parked) {
            // 预读完成：挂起等 fire（上游同为 parked 分支）。
            if (this.released) {
              this.retire(player);
            } else {
              this.ready.set(path, player);
            }
            return;
          }
          this.active.push(player);
          player.play().catch((error: Error): void => {
            onError(`音效播放失败：${error.message}`);
            this.retire(player);
          });
        } else if (state === 'completed') {
          // 播完就放掉：音效是一次性的，留着占解码器。
          this.retire(player);
        } else if (state === 'error') {
          onError('音效播放失败');
          this.retire(player);
        }
      });
      player.fdSrc = { fd: opened.fd, offset: 0, length: fs.statSync(path).size };
    }).catch((error: Error): void => {
      onError(`音效播放器创建失败：${error.message}`);
    });
  }

  private retire(player: media.AVPlayer): void {
    const at: number = this.active.indexOf(player);
    if (at >= 0) {
      this.active.splice(at, 1);
    }
    ReaderCueSounds.releaseQuietly(player);
  }
}
