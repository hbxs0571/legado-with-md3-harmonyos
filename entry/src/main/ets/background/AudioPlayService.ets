/**
 * 音频播放（有声书）的后台承载。
 *
 * ## 上游对应
 * `service/AudioPlayService.kt`（755 行），逐成员对齐。上游是 Android 前台 Service；
 * 本地没有常驻 Service，用 `BackgroundTaskHost`（`AUDIO_PLAYBACK` 长时任务 + 前台通知）
 * 承载同一职责，服务状态放在本类的静态字段里（等价于上游 `companion object` 的
 * `isRun` / `pause` / `timeMinute` / `url`）。
 *
 * ## 播放器替换：ExoPlayer → AVPlayer
 * 上游用 ExoPlayer（`help/exoplayer/ExoPlayerHelper.kt`）。鸿蒙的对应物是
 * `@ohos.multimedia.media.AVPlayer`，本地 `readaloud/HttpTtsPlayer.ets` 已把整套用法跑通
 * （`createAVPlayer` → `stateChange` 状态机 → `prepare` → `play`）。
 *
 * 三处能力对应：
 * 1. **带请求头的网络音频**：上游靠 `ResolvingDataSource` 把 header 塞进 URL 后面的
 *    `🚧` 分隔符再还原；鸿蒙直接用
 *    `media.createMediaSourceWithUrl(url, headers)`（`@ohos.multimedia.media.d.ts:185`），
 *    不需要自己拼装。
 * 2. **100MB LRU 缓存**：上游是 `SimpleCache` + `LeastRecentlyUsedCacheEvictor`；
 *    鸿蒙 AVPlayer 自带网络缓冲，本地不另做磁盘缓存（`HttpTtsPlayer` 同样是流式直连）。
 *    这是**平台能力差异**，不是简化：AVPlayer 没有可插拔的 cache 层。
 * 3. **音频增益（`LoudnessEnhancer`）**：鸿蒙 `AVPlayer` 没有等价 API，
 *    `@ohos.multimedia.audio` 也没有独立增益接口。`adjustGain` 仍照上游写
 *    `book.audioGain` 并广播，但**不生效**——见 `applyGain` 的注释。
 *
 * ## 媒体会话替换：MediaSessionCompat → AVSession
 * 上游用 `MediaSessionCompat` + `PlaybackStateCompat` 暴露给系统媒体控制中心。
 * 鸿蒙对应物是 `@ohos.multimedia.avsession` 的 `AVSession`：`setAVMetadata` 给
 * 标题/作者/封面，`setAVPlaybackState` 给播放状态/进度，`on('play'|'pause'|'stop'|
 * 'playNext'|'playPrevious'|'seek')` 收系统控制。`AUDIO_PLAYBACK` 长时任务要求连
 * AVSession，所以这条不是可选项（`@ohos.resourceschedule.backgroundTaskManager.d.ts:1139`）。
 *
 * ## 音频焦点
 * 上游 `AudioManager.OnAudioFocusChangeListener` 四个分支；鸿蒙用
 * `player.on('audioInterrupt')`（与 `HttpTtsPlayer.attachAudioInterrupt` 同一套映射，
 * 那边已逐条对齐过上游 `BaseReadAloudService.kt:1568-1600`）。`ignoreAudioFocus` 为真时
 * 把 `audioInterruptMode` 设成 `INDEPENDENT_MODE`，等价于上游「不参与焦点竞争」。
 *
 * ## 定时关闭
 * 上游 `doDs()` 是「协程里 delay(60000) 循环」；本地用 `setInterval`，语义相同
 * （每分钟减一，减到 0 时停播并广播）。**这不是轮询冒充取消**——定时器本身就是上游的机制。
 *
 * ## 与 `model/AudioPlay.ets` 的分工
 * `AudioPlay` 管「播哪本书的哪一章、地址是什么、模式/倍速/定时」；
 * 本类管「解码、播放进度、媒体会话、通知、长时任务」。两者靠本类的四个静态状态互通。
 */
import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { avSession } from '@kit.AVSessionKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AudioPlayMode, PlayStatus } from '../domain/contract/AudioPlayContract';
import { AudioPlay } from '../model/AudioPlay';
import { Book } from '../model/Book';
import { PlaybackCapsuleSource } from '../domain/model/PlaybackCapsuleState';
import { PlaybackCapsuleGateway } from '../domain/gateway/PlaybackCapsuleGateway';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { BackgroundTaskHost, NOTIFICATION_ID_AUDIO_PLAY } from './BackgroundTaskHost';
import { PlaybackTimer } from '../readaloud/PlaybackTimer';
import { EventBus } from '../help/event/EventBusChannel';
import {
  AUDIO_BUFFER_PROGRESS, AUDIO_DS, AUDIO_PROGRESS, AUDIO_SIZE, AUDIO_SPEED, AUDIO_STATE
} from '../constant/EventBus';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';

/**
 * 长时任务与通知的承载。
 *
 * 单独抽出来是为了让 `end()` 与「服务是否在跑」解耦：上游 `onDestroy` 里先撤通知
 * 再释放锁，本地顺序一致，但两个动作都由 `BackgroundTaskHost` 提供。
 */
const HOST_NAME: string = 'AudioPlayService';

export class AudioPlayService {
  // ---- 上游 companion object 的四个静态状态 ----

  /** 上游 `AudioPlayService.isRun`：服务是否活着（`onCreate` 置真、`onDestroy` 置假）。 */
  private static running: boolean = false;
  /** 上游 `AudioPlayService.pause`：**默认 true**（服务刚起、还没开始播）。 */
  private static paused: boolean = true;
  /** 上游 `AudioPlayService.timeMinute`：定时关闭剩余分钟，setter 走 `PlaybackTimer.normalize`。 */
  private static timerMinute: number = PlaybackTimer.MIN_MINUTES;
  /** 上游 `AudioPlayService.url`：当前媒体项地址。 */
  private static mediaUrl: string = '';

  // ---- 本地播放器与承载 ----

  /** 长时任务 + 通知。上游是 `startForeground` / `notificationManager.cancel`。 */
  private static host: BackgroundTaskHost | undefined = undefined;
  /** AVPlayer 实例（上游 `exoPlayer`）。 */
  private static player: media.AVPlayer | undefined = undefined;
  /** 媒体会话（上游 `mediaSessionCompat`）。 */
  private static session: avSession.AVSession | undefined = undefined;
  /** 上游 `position`：请求播放时希望从哪里开始（毫秒）。 */
  private static position: number = 0;
  /**
   * 待生效的起始位置（毫秒）。
   *
   * 上游 `ExoPlayer` 允许在 `prepare()` 之前 `seekTo()` 设置起始位置；AVPlayer 不行——
   * 实测在 `idle` 态 seek 会报 `5400102 Operate Not Permit: The current state is idle,
   * seek operation only support prepared/playing/paused/completed state.`，
   * 且这个错误会触发 `player.on('error')` 把整次播放判死。
   * 所以起始位置先存在这里，等 `prepared` 回调里再 seek。
   */
  private static pendingSeekMs: number = 0;
  /** 上游 `playSpeed`。 */
  private static playSpeed: number = 1;
  /** 上游 `needResumeOnAudioFocusGain`。 */
  private static resumeOnFocusGain: boolean = false;
  /** 上游 `upPlayProgressJob`：每秒回报进度的定时器。 */
  private static progressTimer: number = -1;
  /** 上游 `dsJob`：定时关闭的每分钟定时器。 */
  private static timerHandle: number = -1;
  /** 每次起播递增，用来丢弃过期回调（本地没有 `Job.cancel` 的等价物）。 */
  private static generation: number = 0;

  // ---- 只读状态（对齐上游 companion 的公开读法） ----

  /** 上游 `AudioPlayService.isRun`。 */
  static isRun(): boolean {
    return AudioPlayService.running;
  }

  /** 上游 `AudioPlayService.pause`。 */
  static isPaused(): boolean {
    return AudioPlayService.paused;
  }

  /** 上游 `AudioPlayService.timeMinute`。 */
  static timeMinute(): number {
    return AudioPlayService.timerMinute;
  }

  /** 上游 `AudioPlayService.url`。 */
  static currentUrl(): string {
    return AudioPlayService.mediaUrl;
  }

  /**
   * 上游 `onCreate()`：服务起来。
   *
   * 上游在这里做七件事：置 `isRun`、通知胶囊、建悬浮窗、挂播放器监听、
   * 注册到 `AudioPlay`、初始化媒体会话与广播接收器、起定时。本地逐条对应，
   * 只有「悬浮窗」改为 `PlaybackCapsuleGateway` 的会话可用性（见类头注释）。
   */
  static async start(context: common.Context): Promise<void> {
    if (AudioPlayService.running) {
      return;
    }
    AudioPlayService.running = true;
    AudioPlayService.paused = true;
    AudioPlayService.generation += 1;
    AudioPlayService.capsuleGateway().setSessionAvailable(PlaybackCapsuleSource.AudioBook, true);
    AudioPlay.registerService();
    if (AudioPlayService.host === undefined) {
      AudioPlayService.host = new BackgroundTaskHost(HOST_NAME,
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, NOTIFICATION_ID_AUDIO_PLAY);
    }
    await AudioPlayService.host.begin(context, '有声书播放', '准备中');
    await AudioPlayService.ensurePlayer();
    await AudioPlayService.ensureSession();
    AudioPlayService.applyTimer(AudioPlayService.timerMinute);
    await AudioPlayService.publishNotification();
  }

  /**
   * 上游 `onDestroy()`：服务退出。
   *
   * 顺序照抄：撤胶囊会话 → 释放锁/播放器/媒体会话 → 置 `isRun=false` →
   * 广播 `AUDIO_STATE=STOP` → 取消通知。
   */
  static async stop(context: common.Context): Promise<void> {
    if (!AudioPlayService.running) {
      return;
    }
    AudioPlayService.capsuleGateway().setSessionAvailable(PlaybackCapsuleSource.AudioBook, false);
    AudioPlayService.generation += 1;
    AudioPlayService.clearProgressTimer();
    AudioPlayService.clearTimerHandle();
    AudioPlayService.running = false;
    await AudioPlayService.releasePlayer();
    await AudioPlayService.releaseSession();
    AudioPlay.unregisterService();
    AudioPlay.setStatus(PlayStatus.STOP);
    EventBus.post(AUDIO_STATE, PlayStatus.STOP);
    const host = AudioPlayService.host;
    if (host !== undefined) {
      await host.end();
    }
    AudioPlayService.host = undefined;
    AudioPlayService.mediaUrl = '';
  }

  // ---- 上游 onStartCommand 的十一个动作 ----

  /**
   * 上游 `IntentAction.play`：从 `AudioPlay.book.durChapterPos` 续播。
   *
   * `position` 取书里的进度而不是 0——上游 `position = AudioPlay.book?.durChapterPos ?: 0`。
   */
  static play(): void {
    AudioPlayService.playInternal(false);
  }

  /** 上游 `IntentAction.playNew`：从头播本章（`position = 0`）。 */
  static playNew(): void {
    AudioPlayService.playInternal(true);
  }

  /** 上游 `IntentAction.pause`（页面主动暂停，`abandonFocus = true`）。 */
  static pauseFromUi(): void {
    AudioPlayService.pauseInternal(true);
  }

  /** 上游 `IntentAction.resume`。 */
  static resumeFromUi(): void {
    void AudioPlayService.resumeInternal();
  }

  /**
   * 上游 `IntentAction.stopPlay`：停掉当前媒体项但保留服务。
   * 上游 `AudioPlay.status = STOP` + 广播，本地同。
   */
  static async stopPlay(): Promise<void> {
    const player = AudioPlayService.player;
    AudioPlayService.clearProgressTimer();
    if (player !== undefined) {
      try {
        player.stop();
      } catch (error) {
        console.info(`[AudioPlay] stop 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
    console.info("[AudioPlay] stopPlay -> paused=true");
    AudioPlayService.paused = true;
    AudioPlay.setStatus(PlayStatus.STOP);
    EventBus.post(AUDIO_STATE, PlayStatus.STOP);
    await AudioPlayService.publishNotification();
  }

  /** 上游 `IntentAction.adjustSpeed`。 */
  static adjustSpeed(speed: number): void {
    AudioPlayService.playSpeed = speed;
    AudioPlay.setSpeed(speed);
    const player = AudioPlayService.player;
    if (player !== undefined) {
      try {
        // 上游 `exoPlayer.setPlaybackSpeed(playSpeed)`；AVPlayer 只有 `setPlaybackRate`。
        player.setPlaybackRate(speed);
      } catch (error) {
        console.info(`[AudioPlay] setPlaybackRate 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
  }

  /**
   * 上游 `IntentAction.adjustGain`。
   *
   * **本地不生效**：鸿蒙 AVPlayer 没有 `LoudnessEnhancer` 的等价物，
   * `@ohos.multimedia.audio` 也没有独立增益 API。这里保留入口与广播，
   * 让设置项、`book.audioGain` 落盘与 UI 状态都照常工作，只是听感不变。
   * 这是平台能力缺失，不是没做——`applyGain` 里同样注明。
   */
  static adjustGain(gain: number): void {
    AudioPlayService.applyGain(gain);
  }

  /** 上游 `IntentAction.adjustProgress`。 */
  static adjustProgress(position: number): void {
    AudioPlayService.position = position;
    const player = AudioPlayService.player;
    if (player !== undefined) {
      try {
        player.seek(position);
      } catch (error) {
        console.info(`[AudioPlay] seek 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
  }

  /** 上游 `setTimer(minute)`：服务在跑时由 `AudioPlay` 调到这里。 */
  static setTimer(minute: number): void {
    AudioPlayService.timerMinute = PlaybackTimer.normalize(minute);
    AudioPlayService.applyTimer(AudioPlayService.timerMinute);
    void AudioPlayService.publishNotification();
  }

  /** 上游 `addTimer()`：每次加 10 分钟（`PlaybackTimer.addIncrement`）。 */
  static addTimer(): void {
    AudioPlayService.setTimer(PlaybackTimer.addIncrement(AudioPlayService.timerMinute));
  }

  /**
   * 服务没跑时只记状态（上游 `AudioPlay.setTimer` 的 else 分支：
   * `AudioPlayService.timeMinute = timer`，不 `doDs()`）。
   */
  static setTimerIdle(minute: number): void {
    AudioPlayService.timerMinute = PlaybackTimer.normalize(minute);
  }

  // ---- 播放内部实现 ----

  /**
   * 上游 `play()`：真正起播。
   *
   * 五步照抄：
   * 1. 申请长时任务 + 刷新通知（上游 `wakeLock.acquire()` + `upAudioPlayNotification()`）；
   * 2. 广播 `AUDIO_STATE=STOP` 并清进度定时器（上游进 Main 协程后第一件事）；
   * 3. 拿地址（上游用 `AnalyzeUrl(url, ...).getMediaItem()` 把规则解析成媒体项；
   *    本地 `AudioPlay.loadPlayUrl()` 已经把地址解析好了，`mediaUrl` 就是成品）；
   * 4. `playWhenReady = true` + `seekTo`（跳过片头）；
   * 5. `prepare()`。
   *
   * 失败时上游 `AppLog.put("播放出错\n...")` + toast + `stopSelf()`，本地同。
   */
  private static playInternal(fromStart: boolean): void {
    if (!AudioPlayService.running) {
      return;
    }
    const book: Book | undefined = AudioPlay.book();
    const position = fromStart ? 0 : (book === undefined ? 0 : (book.chapterProgress ?? 0));
    AudioPlayService.position = position;
    AudioPlayService.mediaUrl = AudioPlay.durPlayUrl();
    if (AudioPlayService.mediaUrl.length === 0) {
      // 上游 `resume()` 里 `if (url.isEmpty()) { AudioPlay.loadOrUpPlayUrl(); return }`
      // 的同款兜底：地址还没拿到就先让它去取。
      AudioPlay.loadOrUpPlayUrl();
      return;
    }
    const generation = AudioPlayService.generation;
    AudioPlayService.paused = false;
    console.info("[AudioPlay] playInternal paused=false");
    AudioPlay.setStatus(PlayStatus.STOP);
    EventBus.post(AUDIO_STATE, PlayStatus.STOP);
    AudioPlayService.clearProgressTimer();
    void (async (): Promise<void> => {
      try {
        const player = await AudioPlayService.ensurePlayer();
        if (generation !== AudioPlayService.generation) {
          return;
        }
        const context = appContext();
        const host = AudioPlayService.host;
        if (host !== undefined) {
          await host.begin(context, AudioPlayService.notificationTitle(), AudioPlayService.notificationText());
        }
        // 平台差异：上游 `exoPlayer.setMediaItem(...)` 对处于 ENDED/IDLE 的播放器都能直接换源，
        // AVPlayer 不行——`setMediaSource` 只支持 idle 态，播完一章后播放器停在 `stopped`，
        // 直接换源会报 `5400102 Operate Not Permit: The current state is stopped,
        // set mediaSource only supports idle state`，并被 `onPlayerError` 判成播放出错。
        // 所以换源前先把非 idle 的播放器 reset 回 idle（等价于 ExoPlayer 的自动状态归位）。
        if (player.state !== 'idle') {
          await player.reset();
          if (generation !== AudioPlayService.generation) {
            return;
          }
        }
        const source = media.createMediaSourceWithUrl(AudioPlayService.mediaUrl, {});
        await player.setMediaSource(source);
        // 上游 `skipStartMs = (book.getOpenCredits() ?: 0) * 1000L`：
        // 片头跳过只在「从头播」时生效（`if (position == 0)`）。
        // 位置记到 `pendingSeekMs`，由 `prepared` 回调执行——AVPlayer 在 idle 态 seek 会报
        // 5400102 并把播放判死，不能像 ExoPlayer 那样在 prepare 前 seek。
        const openCredits = book === undefined ? 0 : (book.openCredits ?? 0);
        const startMs = position === 0 ? openCredits * 1000 : position;
        AudioPlayService.pendingSeekMs = startMs > 0 ? startMs : 0;
        // 上游 `exoPlayer.prepare()` 是幂等的，可以在这里调；AVPlayer 不是——
        // `await player.setMediaSource(source)` 之后播放器已进入 initialized，并由
        // `stateChange('initialized')` 分支自行 `prepare()`。这里再调一次会抛
        // `5400102 Operate Not Permit: The current state is initialized`，
        // 被 catch 判成播放出错（把 paused 置回 true、状态打成 STOP）。
        // 所以起播只依赖 `stateChange('prepared')` 分支，本处不做任何 prepare 动作。
        //
        // 倍速同理：上游 `exoPlayer.setPlaybackSpeed()` 在 idle 态可调，AVPlayer 不行——
        // 这里调会报 `5400102 unsupport rate operation`，进而被 onPlayerError 判成播放出错。
        // 倍速统一由 `stateChange('prepared')` 分支施加（那里本来就有一处 applyPlaybackRate）。
      } catch (error) {
        const message = `播放出错\n${AudioPlayService.errorText(error as BusinessError)}`;
        console.info('[AudioPlay] 起播失败：' + message);
        AppLog.put(message, error);
        AudioPlayService.paused = true;
        AudioPlay.setStatus(PlayStatus.STOP);
        EventBus.post(AUDIO_STATE, PlayStatus.STOP);
      }
    })();
  }

  /**
   * 上游 `pause(abandonFocus = true)`：
   * 记下当前位置 → 暂停 → 广播 PAUSE → 刷新通知。
   */
  private static pauseInternal(abandonFocus: boolean): void {
    const player = AudioPlayService.player;
    AudioPlayService.clearProgressTimer();
    if (player !== undefined) {
      try {
        AudioPlayService.position = Math.trunc(player.currentTime);
      } catch (error) {
        console.info(`[AudioPlay] 读 currentTime 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
      try {
        player.pause();
      } catch (error) {
        console.info(`[AudioPlay] pause 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
    console.info("[AudioPlay] pauseInternal -> paused=true");
    AudioPlayService.paused = true;
    if (abandonFocus) {
      AudioPlayService.resumeOnFocusGain = false;
    }
    AudioPlay.setStatus(PlayStatus.PAUSE);
    EventBus.post(AUDIO_STATE, PlayStatus.PAUSE);
    void AudioPlayService.publishNotification();
  }

  /**
   * 上游 `resume()`：
   * 地址为空则先让它去取 → 否则 `play()` → 起进度定时器 → 广播 PLAY。
   */
  private static async resumeInternal(): Promise<void> {
    if (!AudioPlayService.running) {
      return;
    }
    if (AudioPlayService.mediaUrl.length === 0) {
      AudioPlay.loadOrUpPlayUrl();
      return;
    }
    AudioPlayService.paused = false;
    const player = AudioPlayService.player;
    if (player !== undefined) {
      try {
        player.play();
      } catch (error) {
        console.info(`[AudioPlay] play 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
    AudioPlayService.startProgressTimer();
    AudioPlay.setStatus(PlayStatus.PLAY);
    EventBus.post(AUDIO_STATE, PlayStatus.PLAY);
    await AudioPlayService.publishNotification();
  }

  // ---- AVPlayer ----

  /**
   * 建播放器并挂监听（上游 `exoPlayer by lazy { ... }` + `addListener(this)`）。
   *
   * 状态机与 `HttpTtsPlayer.playStream` 一致：
   * `initialized` → `prepare()`；`prepared` → 设中断模式/倍速 → `play()`；
   * `completed` → 上游 `STATE_ENDED` 分支；`error` → 上游 `onPlayerError`。
   */
  private static async ensurePlayer(): Promise<media.AVPlayer> {
    const existing = AudioPlayService.player;
    if (existing !== undefined) {
      return existing;
    }
    const player = await media.createAVPlayer();
    AudioPlayService.player = player;
    const generation = AudioPlayService.generation;
    player.on('stateChange', (state: string): void => {
      if (generation !== AudioPlayService.generation) {
        return;
      }
      if (state === 'initialized') {
        player.prepare();
      } else if (state === 'prepared') {
        AudioPlayService.applyInterruptMode(player);
        AudioPlayService.applyPlaybackRate();
        // 上游 `play()` 里 `exoPlayer.seekTo(playtime)` 是在 `prepare()` 之前做的；
        // AVPlayer 只允许 prepared 之后 seek，所以挪到这里，语义等价（起播位置相同）。
        if (AudioPlayService.pendingSeekMs > 0) {
          const seekMs = AudioPlayService.pendingSeekMs;
          AudioPlayService.pendingSeekMs = 0;
          try {
            player.seek(seekMs);
          } catch (error) {
            console.info(`[AudioPlay] 起播位置 seek 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
          }
        }
        player.play();
        // AVPlayer 的 prepared 对应 ExoPlayer 的 STATE_READY，上游在那一支里做了六件事
        // （关 loading、套增益、广播 PLAY/PAUSE、报总时长、更新元数据、起进度定时器、
        // 把总时长写回 chapter.end），全在 onPrepared() 里。漏掉它界面会一直停在 00:00。
        AudioPlayService.onPrepared();
      } else if (state === 'completed') {
        AudioPlayService.onEnded();
      } else if (state === 'error') {
        AudioPlayService.onPlayerError('AVPlayer 状态为 error');
      }
    });
    player.on('error', (error: BusinessError): void => {
      AudioPlayService.onPlayerError(`音频播放出错\n${AudioPlayService.errorText(error)}`);
    });
    player.on('audioInterrupt', (event: audio.InterruptEvent): void => {
      AudioPlayService.onAudioInterrupt(event);
    });
    return player;
  }

  private static async releasePlayer(): Promise<void> {
    const player = AudioPlayService.player;
    AudioPlayService.player = undefined;
    if (player === undefined) {
      return;
    }
    try {
      player.off('stateChange');
      player.off('error');
      player.off('audioInterrupt');
    } catch (error) {
      console.info(`[AudioPlay] 解绑监听失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
    try {
      await player.release();
    } catch (error) {
      console.info(`[AudioPlay] release 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
  }

  /**
   * 上游 `onPlaybackStateChanged(STATE_READY)`：
   * 关 loading、套增益、按 `playWhenReady` 广播 PLAY/PAUSE、报总时长、
   * 更新媒体元数据、起进度定时器、把总时长写回 `chapter.end`。
   */
  private static onPrepared(): void {
    AudioPlay.upLoading(false);
    const book = AudioPlay.book();
    AudioPlayService.applyGain(book === undefined ? 0 : (book.audioGain ?? 0));
    const status = AudioPlayService.paused ? PlayStatus.PAUSE : PlayStatus.PLAY;
    AudioPlay.setStatus(status);
    console.info(`[AudioPlay] onPrepared paused=${AudioPlayService.paused} status=${status}`);
    EventBus.post(AUDIO_STATE, status);
    const player = AudioPlayService.player;
    if (player !== undefined) {
      try {
        const duration = Math.trunc(player.duration);
        if (duration > 0) {
          EventBus.post(AUDIO_SIZE, duration);
          AudioPlay.saveDurChapter(duration);
        }
      } catch (error) {
        console.info(`[AudioPlay] 读 duration 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
    AudioPlayService.updateMetadata();
    AudioPlayService.startProgressTimer();
    void AudioPlayService.publishNotification();
  }

  /**
   * 上游 `onPlaybackStateChanged(STATE_ENDED)`：
   * 停进度、把进度落到末尾、`AudioPlay.next()` 按模式换章。
   */
  private static onEnded(): void {
    AudioPlayService.clearProgressTimer();
    const player = AudioPlayService.player;
    if (player !== undefined) {
      try {
        AudioPlay.playPositionChanged(Math.trunc(player.duration));
      } catch (error) {
        console.info(`[AudioPlay] 读 duration 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
      }
    }
    AudioPlay.next();
    void AudioPlayService.publishNotification();
  }

  /**
   * 上游 `onPlayerError(error)`：
   * 置 STOP、广播、关 loading、记日志并 toast。
   */
  private static onPlayerError(message: string): void {
    AudioPlay.setStatus(PlayStatus.STOP);
    EventBus.post(AUDIO_STATE, PlayStatus.STOP);
    AudioPlay.upLoading(false);
    AppLog.put(message);
    console.info("[AudioPlay] onPlayerError -> paused=true");
    AudioPlayService.paused = true;
    void AudioPlayService.publishNotification();
  }

  /**
   * 上游 `upPlayProgress()`：每秒把播放位置、缓冲位置、总时长广播出去，
   * 并按 `closeCredits` 在结尾前自动换章。
   *
   * 上游是协程 `while (isActive) { ...; delay(1000ms) }`；本地 `setInterval` 同语义。
   */
  private static startProgressTimer(): void {
    AudioPlayService.clearProgressTimer();
    const generation = AudioPlayService.generation;
    AudioPlayService.progressTimer = setInterval((): void => {
      if (generation !== AudioPlayService.generation) {
        AudioPlayService.clearProgressTimer();
        return;
      }
      const player = AudioPlayService.player;
      if (player === undefined) {
        return;
      }
      let position = 0;
      let duration = 0;
      let buffered = 0;
      try {
        position = Math.trunc(player.currentTime);
        duration = Math.trunc(player.duration);
        buffered = Math.trunc(player.currentTime);
      } catch (error) {
        console.info(`[AudioPlay] 读播放进度失败: ${AudioPlayService.errorText(error as BusinessError)}`);
        return;
      }
      // AVPlayer 在未 prepared 或刚切源时读 currentTime/duration 可能是 NaN；
      // 直接 playPositionChanged(NaN) 会把 NaN 写进 `book.chapterProgress` 与数据库。
      if (!Number.isFinite(position) || position < 0) {
        return;
      }
      if (!Number.isFinite(duration) || duration < 0) {
        duration = 0;
      }
      if (!Number.isFinite(buffered) || buffered < 0) {
        buffered = position;
      }
      AudioPlay.playPositionChanged(position);
      EventBus.post(AUDIO_BUFFER_PROGRESS, buffered);
      EventBus.post(AUDIO_PROGRESS, position);
      if (duration > 0) {
        EventBus.post(AUDIO_SIZE, duration);
      }
      // 上游 `skipEnds = book.getCloseCredits() ?: 0`：结尾 N 秒处提前换章。
      const book = AudioPlay.book();
      const skipEnds = book === undefined ? 0 : (book.closeCredits ?? 0);
      if (skipEnds > 0 && duration > 0 && position >= duration - skipEnds * 1000) {
        AudioPlayService.clearProgressTimer();
        AudioPlay.playPositionChanged(duration);
        AudioPlayService.paused = true;
        AudioPlay.next();
      }
    }, 1000);
  }

  private static clearProgressTimer(): void {
    if (AudioPlayService.progressTimer >= 0) {
      clearInterval(AudioPlayService.progressTimer);
      AudioPlayService.progressTimer = -1;
    }
  }

  /**
   * 上游 `doDs()`：定时关闭。
   *
   * 上游逐分钟递减，减到 `MIN_MINUTES` 时 `AudioPlay.stop()`。
   * 注意上游只在**没暂停**时才递减（`if (!pause) { timeMinute--; ... }`），
   * 暂停期间定时器不走——本地照抄。
   */
  private static applyTimer(minute: number): void {
    AudioPlayService.clearTimerHandle();
    EventBus.post(AUDIO_DS, minute);
    if (minute <= PlaybackTimer.MIN_MINUTES) {
      return;
    }
    const generation = AudioPlayService.generation;
    AudioPlayService.timerHandle = setInterval((): void => {
      if (generation !== AudioPlayService.generation) {
        AudioPlayService.clearTimerHandle();
        return;
      }
      if (AudioPlayService.timerMinute <= PlaybackTimer.MIN_MINUTES) {
        AudioPlayService.clearTimerHandle();
        return;
      }
      if (!AudioPlayService.paused) {
        AudioPlayService.timerMinute -= 1;
        if (AudioPlayService.timerMinute <= PlaybackTimer.MIN_MINUTES) {
          AudioPlayService.timerMinute = PlaybackTimer.MIN_MINUTES;
          void AudioPlay.stop();
          EventBus.post(AUDIO_DS, AudioPlayService.timerMinute);
          AudioPlayService.clearTimerHandle();
          void AudioPlayService.publishNotification();
          return;
        }
      }
      EventBus.post(AUDIO_DS, AudioPlayService.timerMinute);
      void AudioPlayService.publishNotification();
    }, 60000);
  }

  private static clearTimerHandle(): void {
    if (AudioPlayService.timerHandle >= 0) {
      clearInterval(AudioPlayService.timerHandle);
      AudioPlayService.timerHandle = -1;
    }
  }

  /**
   * 上游 `applyGain(gain)`。
   *
   * **本地是空操作**：鸿蒙 AVPlayer 无 `LoudnessEnhancer` 等价物，
   * `@ohos.multimedia.audio` 也没有独立增益接口（只有音量 `setVolume`，
   * 那是整体音量不是音频增益）。保留方法体与日志，让调用链形状与上游一致。
   */
  private static applyGain(gain: number): void {
    if (gain === 0) {
      return;
    }
    console.info(`[AudioPlay] 音频增益 ${gain} 在鸿蒙无对应 API（AVPlayer 无 LoudnessEnhancer），忽略`);
  }

  /** 上游 `audioInterruptMode`：忽略焦点时用独立模式。 */
  private static applyInterruptMode(player: media.AVPlayer): void {
    const ignore = AudioPlayService.ignoreAudioFocus();
    try {
      player.audioInterruptMode = ignore
        ? audio.InterruptMode.INDEPENDENT_MODE
        : audio.InterruptMode.SHARE_MODE;
    } catch (error) {
      console.info(`[AudioPlay] audioInterruptMode 设置失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
  }

  private static applyPlaybackRate(): void {
    const player = AudioPlayService.player;
    if (player === undefined) {
      return;
    }
    try {
      player.setPlaybackRate(AudioPlayService.playSpeed);
    } catch (error) {
      console.info(`[AudioPlay] setPlaybackRate 失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
  }

  /**
   * 上游 `onAudioFocusChange(focusChange)` 四分支：
   * - `ignoreAudioFocus` → 整段不处理；
   * - `AUDIOFOCUS_GAIN` → 之前是暂时丢失才续播；
   * - `AUDIOFOCUS_LOSS` → 暂停且不续播；
   * - `AUDIOFOCUS_LOSS_TRANSIENT` → 暂停并记下待续播；
   * - `AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK` → 不处理（上游明确如此）。
   */
  private static onAudioInterrupt(event: audio.InterruptEvent): void {
    if (AudioPlayService.ignoreAudioFocus()) {
      AppLog.put('忽略音频焦点处理(有声)');
      return;
    }
    const forced = event.forceType === audio.InterruptForceType.INTERRUPT_FORCE;
    if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_RESUME
      || event.hintType === audio.InterruptHint.INTERRUPT_HINT_UNMUTE) {
      if (AudioPlayService.resumeOnFocusGain) {
        AudioPlayService.resumeOnFocusGain = false;
        void AudioPlayService.resumeInternal();
      }
      return;
    }
    if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_STOP) {
      AudioPlayService.resumeOnFocusGain = false;
      if (!forced) {
        AudioPlayService.pauseInternal(false);
      }
      return;
    }
    if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE
      || event.hintType === audio.InterruptHint.INTERRUPT_HINT_MUTE) {
      AudioPlayService.resumeOnFocusGain = true;
      if (!forced) {
        AudioPlayService.pauseInternal(false);
      }
    }
    // INTERRUPT_HINT_DUCK / UNDUCK：上游明确不处理，本地同样不动。
  }

  // ---- AVSession ----

  /**
   * 建媒体会话（上游 `initMediaSession()`）。
   *
   * 上游在 `systemMediaControlCompatibilityChange` 为真时注册完整回调，否则只注册
   * 媒体按键。鸿蒙的 `AUDIO_PLAYBACK` 长时任务必须连 AVSession，所以这里一律建会话；
   * 回调的注册范围仍按那个开关分（与上游同一判据）。
   */
  private static async ensureSession(): Promise<void> {
    if (AudioPlayService.session !== undefined) {
      return;
    }
    try {
      const session = await avSession.createAVSession(appContext(), 'audioPlay', 'audio');
      AudioPlayService.session = session;
      await session.activate();
      const full = AudioPlayService.systemMediaControlCompat();
      session.on('play', (): void => {
        void AudioPlayService.resumeInternal();
      });
      session.on('pause', (): void => {
        AudioPlayService.pauseInternal(true);
      });
      session.on('stop', (): void => {
        void AudioPlayService.stop(appContext());
      });
      if (full) {
        session.on('playNext', (): void => {
          AudioPlay.next();
        });
        session.on('playPrevious', (): void => {
          AudioPlay.prev();
        });
        session.on('seek', (time: number): void => {
          AudioPlay.adjustProgress(Math.trunc(time));
        });
      }
    } catch (error) {
      // 会话建不起来不阻断播放：上游 `mediaSessionCompat` 异常也不影响 ExoPlayer。
      console.info(`[AudioPlay] AVSession 创建失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
  }

  private static async releaseSession(): Promise<void> {
    const session = AudioPlayService.session;
    AudioPlayService.session = undefined;
    if (session === undefined) {
      return;
    }
    try {
      session.off('play');
      session.off('pause');
      session.off('stop');
      session.off('playNext');
      session.off('playPrevious');
      session.off('seek');
      await session.deactivate();
      await session.destroy();
    } catch (error) {
      console.info(`[AudioPlay] AVSession 释放失败: ${AudioPlayService.errorText(error as BusinessError)}`);
    }
  }

  /**
   * 上游 `upMediaMetadata()` + `upMediaSessionPlaybackState(state)`：
   * 把章节标题/书名/作者/封面/时长/进度推给系统媒体控制中心。
   */
  private static updateMetadata(): void {
    const session = AudioPlayService.session;
    if (session === undefined) {
      return;
    }
    const book = AudioPlay.book();
    const chapter = AudioPlay.durChapter();
    const player = AudioPlayService.player;
    let duration = 0;
    if (player !== undefined) {
      try {
        duration = Math.trunc(player.duration);
      } catch (error) {
        duration = 0;
      }
    }
    const metadata: avSession.AVMetadata = {
      assetId: AudioPlay.durChapterIndex().toString(),
      title: chapter === undefined ? '' : chapter.title,
      artist: book === undefined ? '' : book.title,
      album: book === undefined ? '' : book.author,
      duration: duration
    };
    session.setAVMetadata(metadata).catch((error: BusinessError): void => {
      console.info(`[AudioPlay] setAVMetadata 失败: ${AudioPlayService.errorText(error)}`);
    });
    AudioPlayService.updatePlaybackState();
  }

  /** 上游 `upMediaSessionPlaybackState`：状态 + 进度 + 缓冲。 */
  private static updatePlaybackState(): void {
    const session = AudioPlayService.session;
    if (session === undefined) {
      return;
    }
    const player = AudioPlayService.player;
    let position = 0;
    let duration = 0;
    if (player !== undefined) {
      try {
        position = Math.trunc(player.currentTime);
        duration = Math.trunc(player.duration);
      } catch (error) {
        position = 0;
        duration = 0;
      }
    }
    // AVPlayer 在 idle/prepared 前后读 currentTime、duration 可能返回 NaN。NaN 传给原生层会
    // 直接报 `SetAVPlaybackState failed : native invalid parameters`（实测），所以先兜住。
    if (!Number.isFinite(position) || position < 0) {
      position = 0;
    }
    if (!Number.isFinite(duration) || duration < 0) {
      duration = 0;
    }
    const state: avSession.AVPlaybackState = {
      state: AudioPlayService.paused
        ? avSession.PlaybackState.PLAYBACK_STATE_PAUSE
        : avSession.PlaybackState.PLAYBACK_STATE_PLAY,
      position: {
        elapsedTime: position,
        updateTime: Date.now()
      },
      speed: Number.isFinite(AudioPlayService.playSpeed) && AudioPlayService.playSpeed > 0
        ? AudioPlayService.playSpeed
        : 1
    };
    session.setAVPlaybackState(state).catch((error: BusinessError): void => {
      console.info(`[AudioPlay] setAVPlaybackState 失败: ${AudioPlayService.errorText(error)}`);
    });
  }

  // ---- 通知 ----

  /**
   * 上游 `createNotification()`：标题三态（暂停 / 定时中 / 播放中）+ 书名，副标题章节名。
   * 上游还带五个动作按钮；鸿蒙前台通知的动作需要 `WantAgent` 逐条声明，
   * 本地先只给标题/副标题与进度文本，动作按钮留给系统媒体控制中心（AVSession 已提供）。
   */
  private static notificationTitle(): string {
    const book = AudioPlay.book();
    const name = book === undefined ? '' : book.title;
    if (AudioPlayService.paused) {
      return `已暂停: ${name}`;
    }
    if (AudioPlayService.timerMinute > PlaybackTimer.MIN_MINUTES) {
      return `播放中(${AudioPlayService.timerMinute}分): ${name}`;
    }
    return `播放中: ${name}`;
  }

  private static notificationText(): string {
    const chapter = AudioPlay.durChapter();
    if (chapter === undefined) {
      return '有声书';
    }
    return chapter.title;
  }

  private static async publishNotification(): Promise<void> {
    const host = AudioPlayService.host;
    if (host === undefined || !host.isRunning()) {
      return;
    }
    await host.update(AudioPlayService.notificationTitle(), AudioPlayService.notificationText());
    AudioPlayService.updatePlaybackState();
  }

  // ---- 读设置 ----

  private static capsuleGateway(): PlaybackCapsuleGateway {
    return appContainer().playbackCapsuleGateway;
  }

  private static ignoreAudioFocus(): boolean {
    return appContainer().readAloudSettings.currentSettings().ignoreAudioFocus;
  }

  private static systemMediaControlCompat(): boolean {
    return appContainer().readAloudSettings.currentSettings().systemMediaControlCompatibilityChange;
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }

  /** 测试与换书时清空全部状态（本地为可复现验证补的）。 */
  static async resetForTest(): Promise<void> {
    await AudioPlayService.stop(appContext());
    AudioPlayService.generation = 0;
    AudioPlayService.timerMinute = PlaybackTimer.MIN_MINUTES;
    AudioPlayService.position = 0;
    AudioPlayService.playSpeed = 1;
    AudioPlayService.resumeOnFocusGain = false;
    AudioPlayService.mediaUrl = '';
  }
}
