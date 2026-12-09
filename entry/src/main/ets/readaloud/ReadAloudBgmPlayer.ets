import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { BgmSceneMark } from '../data/repository/CastRepository';
import { BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { BgmSceneStore, BgmResolved } from '../reader/cast/BgmSceneStore';

/**
 * 朗读时的背景音乐轨：与 TTS 各自一条播放器并行跑，互不打断。
 *
 * 逐条对齐上游 `help/readaloud/playback/ReadAloudBgmPlayer.kt`（308 行）。
 *
 * 三条硬约束（都是被要求的）：
 * 1. **不抢音频焦点** —— 朗读已经占着音频通道，这里再要一次会把 TTS 挤掉。鸿蒙侧落到
 *    `audioInterruptMode = SHARE_MODE`（`@ohos.multimedia.media.d.ts:2971`），即与朗读同属
 *    一个中断单元，不额外申请；且必须在本段第一次 `play()` 之前设好。
 * 2. **章节标题不播** —— 只有朗读位置进入正文后才起乐（[syncTo] 的 onTitle 参数）。
 * 3. **只按场景换乐** —— 段序号来自正文段落，与正文 ♪ 胶囊、AI 分配场景同一套计数。
 *
 * 单曲循环：一个场景往往跨好几页，播完就停会让用户以为功能坏了。
 *
 * 与上游的机制差异（不是行为差异）：
 * - 上游用协程 `Job` 取消，本地用两个自增代号（`syncGeneration` / `fadeGeneration`）：
 *   每次新任务先递增，旧任务在每个 await 之后比对代号，不一致就自行退出。
 * - 上游 `MediaPlayer.prepare()` 是同步的，本地 `AVPlayer` 只能走状态机
 *   （`initialized` → `prepare()` → `prepared` 起播），所以换曲分两段：先淡出旧的那条，
 *   再建新的并挂状态回调。代号在回调里同样要校验，否则作废的播放器会被漏放。
 */
export class ReadAloudBgmPlayer {
  /** 渐变时长：场景切换处 0.9 秒，够听出「换了」又不会盖过人声。 */
  private static readonly FADE_MS: number = 900;

  private readonly context: Context;
  private player: media.AVPlayer | null = null;
  /**
   * 正在 prepare、还没交给 [player] 的那条：release 也要能把它放掉。
   * 上游同名同义（`ReadAloudBgmPlayer.kt:70`）。
   */
  private pendingMedia: media.AVPlayer | null = null;

  /**
   * 取场景标记的那次任务代号：必须单独记，[release] 才拦得住它。
   *
   * 换章后第一次进度回调会走到这里去库里读标记（几十毫秒）。这期间用户点了「取消朗读」，
   * 播放器已释放，但这个任务还活着——它回来后会照常起一条新配乐，而且再没人能停它
   * （朗读已经没了），听起来就是「朗读停了 BGM 还在播」。
   */
  private syncGeneration: number = 0;
  /** 换曲/停止任务的代号；[fadeActive] 兼任上游 `fadeJob?.isActive` 的判据。 */
  private fadeGeneration: number = 0;
  private fadeActive: boolean = false;

  private bookUrl: string = '';
  private chapterIndex: number = -1;
  /**
   * 正文段落起始位置（章节语义坐标）→ 段序号，随章节装载刷新。
   *
   * 上游是 `List<Pair<Int, Int>>`；本地 `BgmSceneStore.positionsToOrdinals` 返回的 Map
   * 保持插入序，装载时拆成两个平行数组，避免每帧进度回调都去分配临时对象。
   */
  private positionStarts: number[] = [];
  private positionOrdinals: number[] = [];

  private marks: BgmSceneMark[] = [];
  private marksVersion: number = -1;
  /** 当前在播的场景，null = 无音乐。 */
  private currentMark: BgmSceneMark | null = null;
  private currentPath: string | null = null;
  /** 在播这条配乐自己的音量，与本段音量相乘后才是播放器音量（拖滑杆时不必重新取库）。 */
  private trackVolume: number = 1;
  /** 播放器当前应有的音量（渐变的两端都以它为准），已含总音量。 */
  private targetVolume: number = 1;
  /**
   * 播放器此刻**真实**的音量（[ramp] 每一步、以及直接 setVolume 的那两处都会更新）。
   *
   * 每一次淡出都必须从这里起跳：拿 [targetVolume] 当起点会把一条已经淡到一半的曲子
   * 先顶响再淡，听起来就是「突然响一下」。
   */
  private appliedVolume: number = 1;
  /** 上次读到的背景音乐总音量版本，用来发现「用户刚拖了朗读设置里的滑杆」。 */
  private masterVersion: number = -1;
  /** 朗读是否暂停：暂停时配乐一起停，恢复时把在播的那条接着起，不重新取库。 */
  private paused: boolean = false;
  private lastPosition: number = -1;
  private lastOnTitle: boolean = false;
  private released: boolean = false;

  constructor(context: Context) {
    this.context = context;
  }

  /** 换章：记住坐标表并让场景缓存过期（下次 syncTo 重新取）。 */
  onChapter(bookUrl: string, chapterIndex: number, positions: Map<number, number>): void {
    this.bookUrl = bookUrl;
    this.chapterIndex = chapterIndex;
    const starts: number[] = [];
    const ordinals: number[] = [];
    positions.forEach((ordinal: number, start: number): void => {
      starts.push(start);
      ordinals.push(ordinal);
    });
    this.positionStarts = starts;
    this.positionOrdinals = ordinals;
    this.marksVersion = -1;
    this.lastPosition = -1;
  }

  /**
   * 朗读位置推进（章节语义坐标）。标题段传 [onTitle] = true → 静音。
   *
   * 每次进度回调都会进来，所以这里必须先按位置去重，否则每帧都会重算场景。
   */
  syncTo(chapterPosition: number, onTitle: boolean): void {
    if (this.released || this.positionStarts.length === 0) {
      return;
    }
    // 总音量刚被拖过：位置没动也要重算一次，朗读设置里的滑杆才有即时反馈
    const volumeChanged: boolean = this.masterVersion !== BgmPoolStore.volumeVersion;
    if (!volumeChanged && chapterPosition === this.lastPosition && onTitle === this.lastOnTitle) {
      return;
    }
    this.lastPosition = chapterPosition;
    this.lastOnTitle = onTitle;
    const ordinal: number = this.ordinalAt(chapterPosition);
    this.syncGeneration += 1;
    const generation: number = this.syncGeneration;
    this.runSync(generation, onTitle, ordinal).catch((error: Error): void => {
      console.warn(`[BgmPlayer] 场景同步失败：${error.message}`);
    });
  }

  /** 朗读暂停：配乐一起停，但保住在播的这条（恢复时不必重新取库、不必重走缓入）。 */
  pause(): void {
    this.paused = true;
    const player = this.player;
    if (player !== null && player.state === 'playing') {
      player.pause().catch((error: Error): void => {
        console.warn(`[BgmPlayer] 暂停失败：${error.message}`);
      });
    }
  }

  /** 朗读恢复：接着播暂停所在那条；已切出场景或已停止就没有音乐。 */
  resume(): void {
    this.paused = false;
    if (this.released || this.currentPath === null) {
      return;
    }
    const player = this.player;
    if (player !== null) {
      player.play().catch((error: Error): void => {
        console.warn(`[BgmPlayer] 恢复失败：${error.message}`);
      });
    }
  }

  release(): void {
    this.released = true;
    // 只停渐变不够：读库那次任务回来后会重新起一条配乐，而朗读已经销毁，
    // 再也没有人停它。两个代号一起作废。
    this.syncGeneration += 1;
    this.fadeGeneration += 1;
    this.fadeActive = false;
    const player = this.player;
    this.player = null;
    ReadAloudBgmPlayer.releaseQuietly(player);
    const pending = this.pendingMedia;
    this.pendingMedia = null;
    ReadAloudBgmPlayer.releaseQuietly(pending);
    this.currentPath = null;
  }

  /** 段序号：位置表按升序，取最后一个不晚于当前位置的段。 */
  private ordinalAt(chapterPosition: number): number {
    let index: number = this.positionStarts.length - 1;
    while (index >= 0) {
      const start = this.positionStarts[index];
      if (start !== undefined && start <= chapterPosition) {
        const ordinal = this.positionOrdinals[index];
        return ordinal === undefined ? -1 : ordinal;
      }
      index -= 1;
    }
    return -1;
  }

  /** 上游 `syncTo` 的协程体：取标记 → 按位置挑场景 → 应用。 */
  private async runSync(generation: number, onTitle: boolean, ordinal: number): Promise<void> {
    let marks: BgmSceneMark[] = this.marks;
    if (this.marksVersion !== BgmSceneStore.version) {
      marks = await BgmSceneStore.marks(this.context, this.bookUrl, this.chapterIndex);
      // 读库期间用户可能已经取消朗读：这里不拦，回来就会凭空起一条没人能停的配乐
      if (this.released || generation !== this.syncGeneration) {
        return;
      }
      this.marks = marks;
      this.marksVersion = BgmSceneStore.version;
    }
    if (this.released || generation !== this.syncGeneration) {
      return;
    }
    this.masterVersion = BgmPoolStore.volumeVersion;
    let mark: BgmSceneMark | null = null;
    if (!onTitle && ordinal >= 0) {
      for (let index = marks.length - 1; index >= 0; index--) {
        const candidate = marks[index];
        if (candidate !== undefined && candidate.paragraphOrdinal <= ordinal) {
          mark = candidate;
          break;
        }
      }
    }
    await this.applyMark(mark, generation);
  }

  private async applyMark(mark: BgmSceneMark | null, generation: number): Promise<void> {
    if (this.released || generation !== this.syncGeneration) {
      return;
    }
    if (mark === null) {
      this.stop();
      this.currentMark = null;
      return;
    }
    const current = this.currentMark;
    const sameScene: boolean = current !== null &&
      current.paragraphOrdinal === mark.paragraphOrdinal &&
      current.poolName === mark.poolName && current.trackName === mark.trackName;
    if (sameScene) {
      // 同一场景：只可能改了音量，就地改播放器音量，不重新起播。
      //
      // 这里不能再附加「播放器已经就位」的条件：换曲要 900ms 淡出 + 一次 prepare，
      // 这期间进度回调会带着同一个场景再进来好几次，一旦放行就会取消掉正在跑的
      // switchTo —— 淡出被硬切，上一条播放器也没人放掉。
      this.currentMark = mark;
      this.setTargetVolume(await this.levelOf(mark));
      return;
    }
    const resolved: BgmResolved | undefined = await BgmSceneStore.resolve(this.context, mark);
    if (this.released || generation !== this.syncGeneration) {
      return;
    }
    if (resolved === undefined) {
      this.stop();
      this.currentMark = mark;
      return;
    }
    this.currentMark = mark;
    this.trackVolume = resolved.trackVolume;
    const target: number = await this.levelOf(mark);
    if (this.released || generation !== this.syncGeneration) {
      return;
    }
    if (resolved.path === this.currentPath && this.player !== null) {
      this.setTargetVolume(target);
      if (!this.paused) {
        this.player.play().catch((error: Error): void => {
          console.warn(`[BgmPlayer] 续播失败：${error.message}`);
        });
      }
      return;
    }
    this.switchTo(resolved.path, target);
  }

  /**
   * 这一段的实际播放器音量 = 背景音乐总音量 × 在播曲目自身音量 × 本段音量。
   *
   * 三层各管一件事：总音量是「配乐相对人声整体多响」，曲目音量是「这首曲子偏响/偏闷」，
   * 段内音量是「这一场要压一点」。任何一层都能单独调，不用重跑另外两层。
   */
  private async levelOf(mark: BgmSceneMark): Promise<number> {
    const master: number = await BgmPoolStore.volume(this.context);
    const scene: number = Math.min(1, Math.max(0, mark.volume));
    return ReadAloudBgmPlayer.clamp01(master * this.trackVolume * scene);
  }

  /** 目标音量变了：正在渐变时交给渐变任务，否则立刻改，正在播的曲子音量跟着动。 */
  private setTargetVolume(volume: number): void {
    this.targetVolume = ReadAloudBgmPlayer.clamp01(volume);
    if (!this.fadeActive) {
      this.appliedVolume = this.targetVolume;
      const player = this.player;
      if (player !== null) {
        ReadAloudBgmPlayer.setVolumeQuietly(player, this.targetVolume);
      }
    }
  }

  /** 换曲：按「背景音乐池 → 设置」里的缓入/缓出独立开关做音量渐变，两个都不开就硬切。 */
  private switchTo(path: string, target: number): void {
    this.fadeGeneration += 1;
    const generation: number = this.fadeGeneration;
    // 上一首淡出的起点是它此刻的真实音量，用新目标当起点会让小声的曲子突然变大声
    const oldVolume: number = this.appliedVolume;
    this.targetVolume = ReadAloudBgmPlayer.clamp01(target);
    const old: media.AVPlayer | null = this.player;
    this.player = null;
    this.pendingMedia = old;
    this.fadeActive = true;
    this.runSwitch(generation, old, oldVolume, path).catch((error: Error): void => {
      console.warn(`[BgmPlayer] 换曲失败：${error.message}`);
    });
  }

  /**
   * 换曲的第一段：按缓出开关把上一条淡到 0 并放掉，再交给 [openAndStart] 建新播放器。
   *
   * 上游把这两段放在同一个协程里；本地 `AVPlayer.prepare()` 是异步状态机，
   * 只能在 `prepared` 回调里续，所以拆开——代号在两段之间照样传递。
   */
  private async runSwitch(generation: number, old: media.AVPlayer | null,
    oldVolume: number, path: string): Promise<void> {
    const fadeOut: boolean = await BgmPoolStore.fadeOut(this.context);
    if (old !== null) {
      // finally：淡出任务被作废（换场景、暂停、停止朗读）也必须把上一条停掉，
      // 否则它会带着 loop 一直放下去
      try {
        if (fadeOut && old.state === 'playing') {
          await this.ramp(old, ReadAloudBgmPlayer.FADE_MS, oldVolume, 0, generation);
        }
      } finally {
        ReadAloudBgmPlayer.releaseQuietly(old);
        if (this.pendingMedia === old) {
          this.pendingMedia = null;
        }
      }
    }
    if (this.released || generation !== this.fadeGeneration) {
      // 已被后来的换曲/停止任务接管：那条任务自己管 fadeActive，这里不要动
      return;
    }
    await this.openAndStart(generation, path);
  }

  /**
   * 换曲的第二段：建播放器 → 挂状态机 → 起播（缓入）。
   *
   * 状态机三站：`initialized`（设 audioRendererInfo 后 prepare）、`prepared`（设 loop /
   * 中断模式 / 音量后起播）、`error`（放掉，清 currentPath）。
   */
  private async openAndStart(generation: number, path: string): Promise<void> {
    let next: media.AVPlayer;
    try {
      next = await media.createAVPlayer();
    } catch (error) {
      if (generation === this.fadeGeneration) {
        this.fadeActive = false;
      }
      this.currentPath = null;
      console.warn(`[BgmPlayer] 创建播放器失败：${(error as Error).message}`);
      return;
    }
    if (this.released || generation !== this.fadeGeneration) {
      ReadAloudBgmPlayer.releaseQuietly(next);
      return;
    }
    this.pendingMedia = next;
    let opened: fs.File | null = null;
    let size: number = 0;
    try {
      opened = fs.openSync(path, fs.OpenMode.READ_ONLY);
      size = fs.statSync(path).size;
    } catch (error) {
      console.warn(`[BgmPlayer] 配乐文件打不开：${(error as Error).message}`);
      this.abandonPlayer(next, generation);
      this.currentPath = null;
      return;
    }
    if (opened === null) {
      this.abandonPlayer(next, generation);
      this.currentPath = null;
      return;
    }
    const handle: fs.File = opened;
    next.on('error', (error: Error): void => {
      console.warn(`[BgmPlayer] 播放出错：${error.message}`);
      this.abandonPlayer(next, generation);
    });
    next.on('stateChange', (state: string): void => {
      this.onPlayerState(next, generation, state, path);
    });
    try {
      next.fdSrc = { fd: handle.fd, offset: 0, length: size };
    } catch (error) {
      console.warn(`[BgmPlayer] 装载配乐失败：${(error as Error).message}`);
      this.abandonPlayer(next, generation);
    }
  }

  private onPlayerState(player: media.AVPlayer, generation: number, state: string,
    path: string): void {
    if (this.released || generation !== this.fadeGeneration) {
      // 已作废：这条播放器没人认领了，就地放掉，否则会留在音频轨上
      this.abandonPlayer(player, generation);
      return;
    }
    if (state === 'initialized') {
      try {
        // 音频流用途：上游 `AudioAttributes.USAGE_MEDIA` + `CONTENT_TYPE_MUSIC`
        // → 鸿蒙 `STREAM_USAGE_MUSIC`（`@ohos.multimedia.audio.d.ts:1291`）。
        // 只能 initialized 态设，且必须在第一次 prepare() 之前。
        player.audioRendererInfo = {
          usage: audio.StreamUsage.STREAM_USAGE_MUSIC,
          rendererFlags: 0
        };
      } catch (error) {
        console.warn(`[BgmPlayer] audioRendererInfo 设置失败：${(error as Error).message}`);
      }
      try {
        player.prepare().catch((error: Error): void => {
          console.warn(`[BgmPlayer] prepare 失败：${error.message}`);
          this.abandonPlayer(player, generation);
        });
      } catch (error) {
        console.warn(`[BgmPlayer] prepare 同步抛错：${(error as Error).message}`);
        this.abandonPlayer(player, generation);
      }
      return;
    }
    if (state === 'prepared') {
      try {
        // 单曲循环：一个场景往往跨好几页，播完就停会让用户以为功能坏了。
        player.loop = true;
      } catch (error) {
        console.warn(`[BgmPlayer] loop 设置失败：${(error as Error).message}`);
      }
      try {
        // 不抢音频焦点：与朗读同属一个中断单元，不额外申请独占。
        player.audioInterruptMode = audio.InterruptMode.SHARE_MODE;
      } catch (error) {
        console.warn(`[BgmPlayer] audioInterruptMode 设置失败：${(error as Error).message}`);
      }
      this.player = player;
      this.currentPath = path;
      if (this.pendingMedia === player) {
        this.pendingMedia = null;
      }
      this.finishStart(player, generation).catch((error: Error): void => {
        console.warn(`[BgmPlayer] 起播失败：${error.message}`);
      });
      return;
    }
    if (state === 'error') {
      this.abandonPlayer(player, generation);
    }
  }

  /** `prepared` 之后：按缓入开关定初始音量并起播；暂停态只挂好播放器等 resume。 */
  private async finishStart(player: media.AVPlayer, generation: number): Promise<void> {
    const fadeIn: boolean = await BgmPoolStore.fadeIn(this.context);
    if (this.released || generation !== this.fadeGeneration) {
      this.abandonPlayer(player, generation);
      return;
    }
    this.appliedVolume = fadeIn ? 0 : this.targetVolume;
    ReadAloudBgmPlayer.setVolumeQuietly(player, this.appliedVolume);
    if (this.paused) {
      // 朗读此时是暂停状态：只挂好播放器，起播交给 resume()
      if (generation === this.fadeGeneration) {
        this.fadeActive = false;
      }
      return;
    }
    try {
      await player.play();
    } catch (error) {
      console.warn(`[BgmPlayer] 起播失败：${(error as Error).message}`);
      this.abandonPlayer(player, generation);
      return;
    }
    if (fadeIn) {
      await this.ramp(player, ReadAloudBgmPlayer.FADE_MS, 0, this.targetVolume, generation);
    }
    if (generation === this.fadeGeneration) {
      this.fadeActive = false;
    }
  }

  /**
   * 停：把在播的这条按缓出走完再释放。
   *
   * 没有音乐在播就直接返回，**不要碰渐变**：朗读位置离开场景之后，每一次进度回调都会
   * 再调一次这里，而进度回调大约 200ms 一次、淡出要 900ms——先取消会让上一趟淡出
   * 走到一半就被硬切，用户听到的就是「突然停」而不是「慢慢变小」。
   */
  private stop(): void {
    const playing = this.player;
    if (playing === null) {
      return;
    }
    this.currentPath = null;
    this.player = null;
    this.fadeGeneration += 1;
    const generation: number = this.fadeGeneration;
    this.pendingMedia = playing;
    this.fadeActive = true;
    this.runStop(generation, playing).catch((error: Error): void => {
      console.warn(`[BgmPlayer] 停止失败：${error.message}`);
    });
  }

  private async runStop(generation: number, playing: media.AVPlayer): Promise<void> {
    try {
      const fadeOut: boolean = await BgmPoolStore.fadeOut(this.context);
      if (fadeOut && playing.state === 'playing') {
        await this.ramp(playing, ReadAloudBgmPlayer.FADE_MS, this.appliedVolume, 0, generation);
      }
    } finally {
      ReadAloudBgmPlayer.releaseQuietly(playing);
      if (this.pendingMedia === playing) {
        this.pendingMedia = null;
      }
      if (generation === this.fadeGeneration) {
        this.fadeActive = false;
      }
    }
  }

  private async ramp(playing: media.AVPlayer, durationMs: number, from: number,
    to: number, generation: number): Promise<void> {
    const steps: number = Math.max(1, Math.floor(durationMs / 50));
    for (let step = 0; step <= steps; step++) {
      if (generation !== this.fadeGeneration) {
        return;
      }
      const value: number = Math.min(1, Math.max(0, from + (to - from) * step / steps));
      this.appliedVolume = value;
      ReadAloudBgmPlayer.setVolumeQuietly(playing, value);
      if (step < steps) {
        await ReadAloudBgmPlayer.sleep(50);
      }
    }
  }

  /** 一条播放器作废：摘掉监听、释放，并清掉它占着的字段。 */
  private abandonPlayer(player: media.AVPlayer, generation: number): void {
    if (this.player === player) {
      this.player = null;
    }
    if (this.pendingMedia === player) {
      this.pendingMedia = null;
    }
    ReadAloudBgmPlayer.releaseQuietly(player);
    if (generation === this.fadeGeneration) {
      this.fadeActive = false;
    }
  }

  private static setVolumeQuietly(player: media.AVPlayer, volume: number): void {
    try {
      // 只能 prepared/playing/paused/completed 态调（`@ohos.multimedia.media.d.ts:2356`），
      // 其它状态会抛 5400102，所以一律包起来。
      player.setVolume(volume);
    } catch (_) {
      // 播放器还没到可设音量的状态，忽略
    }
  }

  /** 停 + 放：播放器不释放就一直在音频轨上挂着，loop 的曲子会永远放下去。 */
  private static releaseQuietly(player: media.AVPlayer | null): void {
    if (player === null) {
      return;
    }
    try {
      player.off('stateChange');
      player.off('error');
    } catch (_) {
      // 已释放时 off 会抛，忽略
    }
    player.release().catch((error: Error): void => {
      console.warn(`[BgmPlayer] 释放播放器失败：${error.message}`);
    });
  }

  private static clamp01(value: number): number {
    if (!Number.isFinite(value)) {
      return 1;
    }
    return Math.min(1, Math.max(0, value));
  }

  private static sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, ms);
    });
  }
}
