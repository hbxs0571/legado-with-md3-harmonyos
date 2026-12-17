import { textToSpeech } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** 空闲多久释放引擎；对齐上游 `help/TTS.kt` 的 `handler.postDelayed(clearTtsRunnable, 60000L)`。 */
const IDLE_SHUTDOWN_DELAY_MS: number = 60000;
/** 系统 TTS 单次合成字数上限，超了会抛 1002300001。 */
const TTS_MAX_CHARS: number = 10000;
/** 与 SystemTtsPlayer 一致的默认人声。 */
const PERSON_DEFAULT: number = 13;

/**
 * 划词「朗读」的独立播报器。
 *
 * 对齐上游 `help/TTS.kt`（144 行）：上游 `ReadBookController.kt:471-476 speak(text)` 用的是
 * 一个**独立的 `TTS()` 实例**，与朗读服务（`TTSReadAloudService` / ExoPlayer）不是同一套；
 * 它只做「把一段文字念出来」，不点亮朗读胶囊、不上报朗读区间、不进入朗读状态机。
 *
 * 上游关键行为（逐条照搬）：
 * - `speak(text)`：先 `handler.removeCallbacks(clearTtsRunnable)` 取消释放任务，再记下文本；
 *   引擎未初始化则创建，已就绪则直接 `addTextToSpeakList()`。
 * - `addTextToSpeakList()`：先 `tts.speak("", QUEUE_FLUSH, ...)` 清掉队列，再
 *   `text?.splitNotBlank("\n")?.forEachIndexed { i, s -> tts.speak(s, QUEUE_ADD, ...) }`，
 *   即**按换行切段、trim、丢空段后连续念**（`StringExtensions.kt:88-91`）。
 * - `TTSUtteranceListener.onDone`：`handler.postDelayed(clearTtsRunnable, 60000L)`，一分钟没再念就
 *   `stop()` + `shutdown()` 释放；`onStart` 里取消该任务。
 *
 * 鸿蒙侧差异：SDK 的 `TextToSpeechEngine` 只有单句 `speak(text, params)`，没有
 * QUEUE_ADD 队列，所以这里自己维护 `queue` + `index`，靠 `onComplete` 串行推进，
 * 语义与上游的连续播报一致。
 */
export class SelectionSpeaker {
  private static instance: SelectionSpeaker | null = null;

  private engine: textToSpeech.TextToSpeechEngine | null = null;
  private engineCreating: Promise<textToSpeech.TextToSpeechEngine> | null = null;
  /** 待念的段落队列（已按换行切分并 trim、丢空）。 */
  private queue: string[] = [];
  private index: number = 0;
  /** 当前等 onComplete 的 requestId；乱序回调靠它挡住。 */
  private activeRequestId: string = '';
  /** 当前段被硬切成的片，与游标一起等 onComplete。 */
  private pendingChunks: string[] = [];
  private pendingChunkIndex: number = 0;
  private requestSeq: number = 0;
  /** 每次 speak/stop 递增，旧的异步回调凭它早退。 */
  private generation: number = 0;
  private shutdownTimerId: number = -1;
  private speaking: boolean = false;

  /** 播报开始/结束通知（用于「正在朗读选中内容」这类可感知反馈）。 */
  onStateChange: (speaking: boolean) => void = (_speaking: boolean): void => {};
  onError: (message: string) => void = (_message: string): void => {};

  static getInstance(): SelectionSpeaker {
    if (SelectionSpeaker.instance === null) {
      SelectionSpeaker.instance = new SelectionSpeaker();
    }
    return SelectionSpeaker.instance;
  }

  /**
   * 创建一个独立播报器实例。
   *
   * 上游 `ReadRssViewModel.kt:358-369` 的 `tts = TTS()` 是**专属实例**，与划词朗读的
   * `ReadBookController.kt:471 TTS()` 各自独立——两处同时朗读互不打断。RSS 朗读若复用
   * 单例会与划词朗读互相 `QUEUE_FLUSH`，故这里开独立实例（对齐上游，不做共享）。
   */
  static create(): SelectionSpeaker {
    return new SelectionSpeaker();
  }

  /** 是否正在播报选中内容。 */
  isSpeaking(): boolean {
    return this.speaking;
  }

  /**
   * 念一段文字。对齐上游 `TTS.speak(text)`：
   * 先取消释放任务，按换行切段后连续念；已有队列则整体替换（上游 QUEUE_FLUSH）。
   */
  speak(text: string): void {
    this.cancelShutdown();
    const parts = SelectionSpeaker.splitNotBlank(text);
    if (parts.length === 0) {
      // 上游 splitNotBlank 后没有可念段落时 forEachIndexed 不执行，等于什么都不做。
      console.info('[SelectionSpeaker] 没有可念的段落');
      return;
    }
    this.generation++;
    this.queue = parts;
    this.index = 0;
    this.speaking = true;
    this.onStateChange(true);
    console.info(`[SelectionSpeaker] speak segments=${parts.length}`);
    this.speakNext();
  }

  /** 停止播报并释放队列（上游 `TTS.stop()`）。 */
  stop(): void {
    this.generation++;
    this.queue = [];
    this.index = 0;
    this.activeRequestId = '';
    if (this.speaking) {
      this.speaking = false;
      this.onStateChange(false);
    }
    this.scheduleShutdown();
  }

  /**
   * 立即停止并释放引擎，对齐上游 `TTS.clearTts()`（`ReadRssViewModel.kt:388-391 onCleared`）。
   * 与 `stop()` 的区别：`stop()` 只停播并排 60s 延迟释放，`release()` 直接 shutdown、
   * 清掉所有回调与创建中的 Promise，用于页面销毁时彻底释放，避免回调打到已销毁的 VM。
   */
  release(): void {
    this.generation++;
    this.queue = [];
    this.index = 0;
    this.activeRequestId = '';
    this.pendingChunks = [];
    this.pendingChunkIndex = 0;
    this.cancelShutdown();
    this.onStateChange = (_speaking: boolean): void => {};
    this.onError = (_message: string): void => {};
    const engine = this.engine;
    if (engine !== null) {
      try {
        engine.shutdown();
      } catch (error) {
        const failure = error as BusinessError;
        console.warn(`[SelectionSpeaker] release shutdown 失败: ${failure.message}`);
      }
      this.engine = null;
    }
    this.engineCreating = null;
    if (this.speaking) {
      this.speaking = false;
    }
  }

  /** 对齐上游 `StringExtensions.kt:88-91 splitNotBlank("\n")`：按换行切、trim、丢空段。 */
  private static splitNotBlank(text: string): string[] {
    const result: string[] = [];
    const lines = text.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (line === undefined) {
        continue;
      }
      const trimmed = line.trim();
      if (trimmed.length > 0) {
        result.push(trimmed);
      }
    }
    return result;
  }

  /** 发下一段；超长段落按 10000 字硬切（与 SystemTtsPlayer 同一上限）。 */
  private speakNext(): void {
    const segment = this.queue[this.index];
    if (segment === undefined) {
      console.info('[SelectionSpeaker] 全部段落念完');
      this.finish();
      return;
    }
    const chunks = SelectionSpeaker.chunkText(segment);
    this.speakChunks(chunks, 0);
  }

  private speakChunks(chunks: string[], chunkIndex: number): void {
    if (chunkIndex >= chunks.length) {
      this.index++;
      this.speakNext();
      return;
    }
    const chunk = chunks[chunkIndex];
    if (chunk === undefined) {
      this.index++;
      this.speakNext();
      return;
    }
    const myGeneration = this.generation;
    const requestId = `sel-${Date.now()}-${this.requestSeq++}`;
    this.activeRequestId = requestId;
    this.ensureEngine().then((engine: textToSpeech.TextToSpeechEngine): void => {
      if (myGeneration !== this.generation) {
        return;
      }
      const params: textToSpeech.SpeakParams = { requestId: requestId };
      try {
        console.info(`[SelectionSpeaker] speak seg=${this.index} chunk=${chunkIndex} len=${chunk.length}`);
        engine.speak(chunk, params);
      } catch (error) {
        const failure = error as BusinessError;
        console.error(`[SelectionSpeaker] speak 抛出 code=${failure.code} msg=${failure.message}`);
        this.activeRequestId = '';
        this.onError('朗读选中内容失败');
        this.finish();
        return;
      }
      // onComplete 由 handleComplete 推进下一片。
      this.pendingChunks = chunks;
      this.pendingChunkIndex = chunkIndex;
    }).catch((error: BusinessError): void => {
      console.error(`[SelectionSpeaker] ensureEngine 失败 code=${error.code} msg=${error.message}`);
      if (myGeneration === this.generation) {
        this.activeRequestId = '';
        this.onError('朗读引擎不可用');
        this.finish();
      }
    });
  }

  private handleComplete(requestId: string): void {
    if (requestId !== this.activeRequestId) {
      return;
    }
    this.activeRequestId = '';
    // 还有切片就继续同一段的下一片，否则进下一段。
    const nextChunk = this.pendingChunkIndex + 1;
    if (nextChunk < this.pendingChunks.length) {
      this.speakChunks(this.pendingChunks, nextChunk);
      return;
    }
    this.pendingChunks = [];
    this.pendingChunkIndex = 0;
    this.index++;
    this.speakNext();
  }

  /** 全部念完：对齐上游 onDone 的 60s 延迟释放。 */
  private finish(): void {
    this.queue = [];
    this.index = 0;
    this.activeRequestId = '';
    if (this.speaking) {
      this.speaking = false;
      this.onStateChange(false);
    }
    this.scheduleShutdown();
  }

  /** 单例持有引擎；创建中的 Promise 共享，避免并发 createEngine 撞 3 实例上限。 */
  private ensureEngine(): Promise<textToSpeech.TextToSpeechEngine> {
    if (this.engine !== null) {
      return Promise.resolve(this.engine);
    }
    if (this.engineCreating !== null) {
      return this.engineCreating;
    }
    console.info('[SelectionSpeaker] createEngine begin');
    const creating = textToSpeech.createEngine({
      language: 'zh-CN',
      person: PERSON_DEFAULT,
      online: 1
    }).then((engine: textToSpeech.TextToSpeechEngine): textToSpeech.TextToSpeechEngine => {
      this.engine = engine;
      this.engineCreating = null;
      engine.setListener({
        onStart: (requestId: string): void => {
          console.info(`[SelectionSpeaker] onStart rid=${requestId}`);
        },
        onComplete: (requestId: string): void => this.handleComplete(requestId),
        onStop: (requestId: string): void => {
          console.info(`[SelectionSpeaker] onStop rid=${requestId}`);
        },
        onError: (requestId: string, errorCode: number, errorMessage: string): void => {
          console.error(`[SelectionSpeaker] onError rid=${requestId} code=${errorCode} msg=${errorMessage}`);
          if (requestId === this.activeRequestId) {
            this.activeRequestId = '';
            this.onError(`朗读出错（${errorCode}）`);
            this.finish();
          }
        }
      });
      console.info('[SelectionSpeaker] createEngine OK');
      return engine;
    }).catch((error: BusinessError): Promise<textToSpeech.TextToSpeechEngine> => {
      this.engineCreating = null;
      const wrapped = new Error(error.message ?? 'createEngine failed');
      throw wrapped;
    });
    this.engineCreating = creating;
    return creating;
  }

  private scheduleShutdown(): void {
    this.cancelShutdown();
    this.shutdownTimerId = setTimeout((): void => {
      this.shutdownTimerId = -1;
      const engine = this.engine;
      if (engine !== null && !this.speaking) {
        console.info('[SelectionSpeaker] shutdown after idle');
        try {
          engine.shutdown();
        } catch (error) {
          const failure = error as BusinessError;
          console.warn(`[SelectionSpeaker] shutdown 失败: ${failure.message}`);
        }
        this.engine = null;
      }
    }, IDLE_SHUTDOWN_DELAY_MS);
  }

  private cancelShutdown(): void {
    if (this.shutdownTimerId >= 0) {
      clearTimeout(this.shutdownTimerId);
      this.shutdownTimerId = -1;
    }
  }

  /** 一段超 10000 字硬切（引擎对超长文本抛 1002300001）。 */
  private static chunkText(text: string): string[] {
    if (text.length <= TTS_MAX_CHARS) {
      return [text];
    }
    const chunks: string[] = [];
    for (let start = 0; start < text.length; start += TTS_MAX_CHARS) {
      chunks.push(text.substring(start, Math.min(start + TTS_MAX_CHARS, text.length)));
    }
    console.warn(`[SelectionSpeaker] 超长段落切成 ${chunks.length} 片`);
    return chunks;
  }
}
