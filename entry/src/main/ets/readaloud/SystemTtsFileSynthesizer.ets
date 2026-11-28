/**
 * 系统 TTS 引擎「合成到文件」，对应上游
 * `app/src/main/java/io/legado/app/help/readaloud/playback/SystemTtsFileSynthesizer.kt`。
 *
 * 上游走 Android 的 `TextToSpeech.synthesizeToFile(text, null, output, utteranceId)`；
 * HarmonyOS 的 `@hms.ai.textToSpeech` **没有** synthesizeToFile（模块级只导出
 * createEngine / listVoices / downloadVoice 四个），但 `SpeakListener.onData` 能拿到 PCM：
 *
 *   speak 的 extraParams['playType']：
 *     0 = 仅合成不播报，返回音频流；
 *     1 = 合成与播报不返回音频流（**不传时默认 1**）。
 *
 * 这一点是官方 FAQ 明写的
 * （https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/faqs-core-speech-8/）。
 * 此前把 CTTS-64 判成「平台无能力」是因为没传 playType，实测 data=0；
 * 传 playType=0 后实测 data=21 片 / 247546 字节 / 16000Hz / 16bit。
 *
 * 所以本地等价实现是「playType=0 拿 PCM → 自己包 44 字节 WAV 头 → 写文件」。
 * PCM 的实际声道数是单声道（`StartResponse.audioChannel` 报 3 是枚举值不是声道数，
 * 实测自相关 r(1)=0.930 单调下降、差分能量占比 0.139、时长 7.7s 与 40 字中文吻合）。
 */
import { textToSpeech } from '@kit.CoreSpeechKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** 单次整句合成的等待上限，对齐上游 `SYNTHESIZE_TIMEOUT_MS = 45_000L`。 */
const SYNTHESIZE_TIMEOUT_MS: number = 45000;

/** 引擎初始化的等待上限，对齐上游 `ENGINE_INIT_TIMEOUT_MS = 10_000L`。 */
const ENGINE_INIT_TIMEOUT_MS: number = 10000;

/** WAV 头固定 44 字节（PCM 格式）。 */
const WAV_HEADER_BYTES: number = 44;

/** 拿到的 PCM 采样参数，用来构造 WAV 头。 */
class PcmFormat {
  sampleRate: number = 16000;
  bitsPerSample: number = 16;
  /** 实际声道数。SDK 的 `audioChannel` 是枚举值，不能直接用，固定按单声道写。 */
  channels: number = 1;
}

/** 一次合成的结果。 */
class SynthesisOutcome {
  success: boolean = false;
  reason: string = '';
  byteLength: number = 0;
}

/** 等 ms 毫秒。 */
function sleep(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, ms);
  });
}

/**
 * 系统引擎的文件合成器。
 *
 * 上游用 `Mutex` 串行化整个类（一句一句合成），本地对应物是 `activeTask` 串行链：
 * 同一个实例上的合成请求排队执行，避免多句并发抢同一个引擎实例。
 */
export class SystemTtsFileSynthesizer {
  private engine: textToSpeech.TextToSpeechEngine | null = null;
  /** 当前引擎对应的 person（音色）。上游是 engineId，本地系统引擎只有 person。 */
  private activePerson: number = -1;
  private activeOnline: number = -1;
  /** 串行链尾，等价上游的 `mutex.withLock`。 */
  private tail: Promise<void> = Promise.resolve();

  /**
   * 合成一句到文件，成功返回 true（且文件非空）。
   *
   * 对齐上游签名 `synthesize(engine, voiceName, text, output, speechRate, pitch)`：
   * 本地系统引擎没有 engineId/voiceName 两个维度，用 `person` 表达音色，
   * `speechRate`/`pitch` 在 HarmonyOS 的系统 TTS 上不可调（`speak` 无对应参数），
   * 因此这两个入参保留只为与上游调用点同形，不参与合成。
   */
  synthesize(person: number, online: number, text: string, outputPath: string,
    speechRate: number = 1, pitch: number = 1): Promise<boolean> {
    const task = this.tail.then((): Promise<boolean> => {
      return this.runSynthesis(person, online, text, outputPath, speechRate, pitch);
    });
    // 链尾只关心「上一个跑完了」，不传播结果，避免一次失败卡死后续。
    this.tail = task.then((): void => {
    }, (): void => {
    });
    return task;
  }

  /** 释放引擎，对齐上游 `close()`。 */
  async close(): Promise<void> {
    const engine = this.engine;
    this.engine = null;
    this.activePerson = -1;
    this.activeOnline = -1;
    if (engine !== null) {
      try {
        engine.stop();
      } catch (error) {
        console.info('[SystemTtsFile] stop 失败（可忽略）');
      }
      try {
        engine.shutdown();
      } catch (error) {
        console.info('[SystemTtsFile] shutdown 失败（可忽略）');
      }
    }
  }

  /** 真正的合成流程。 */
  private async runSynthesis(person: number, online: number, text: string, outputPath: string,
    speechRate: number, pitch: number): Promise<boolean> {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return false;
    }
    const engine = await this.ensureEngine(person, online);
    if (engine === null) {
      this.reportFailure(person, '引擎起不来（初始化失败或超时）');
      return false;
    }

    const chunks: Map<number, ArrayBuffer> = new Map();
    const format = new PcmFormat();
    let started = false;
    let completed = false;
    let failed = false;
    let failureReason = '';

    engine.setListener({
      onStart: (requestId: string, response: textToSpeech.StartResponse): void => {
        started = true;
        if (response.sampleRate > 0) {
          format.sampleRate = response.sampleRate;
        }
        if (response.sampleBit > 0) {
          format.bitsPerSample = response.sampleBit;
        }
      },
      onComplete: (requestId: string, response: textToSpeech.CompleteResponse): void => {
        completed = true;
      },
      onStop: (requestId: string, response: textToSpeech.StopResponse): void => {
      },
      onError: (requestId: string, errorCode: number, errorMessage: string): void => {
        failed = true;
        failureReason = `引擎报错 errorCode=${errorCode} ${errorMessage}`;
      },
      onData: (requestId: string, audio: ArrayBuffer, response: textToSpeech.SynthesisResponse): void => {
        // SDK 注释明确要求「caller is required to sort the audio stream by sequence
        // before playback」，所以按 sequence 存，最后再拼，不能按到达顺序拼。
        chunks.set(response.sequence, audio);
      }
    });

    // playType=0 是拿到 onData 的唯一途径，不传默认是 1（只播报、不返回音频流）。
    const extra: Record<string, Object> = {};
    extra['playType'] = 0;
    const params: textToSpeech.SpeakParams = {
      requestId: `legado-file-${Date.now()}`,
      extraParams: extra
    };
    engine.speak(trimmed, params);

    const deadline = Date.now() + SYNTHESIZE_TIMEOUT_MS;
    while (!completed && !failed && Date.now() < deadline) {
      await sleep(50);
    }
    // onData 是异步 IPC，可能略晚于 onComplete 到达；上游同样在 onDone 后才判文件非空，
    // 这里多等一小段，避免「说合成完了但音频块还在路上」。
    await sleep(300);

    if (failed) {
      this.reportFailure(person, failureReason);
      return false;
    }
    if (!completed) {
      this.reportFailure(person, `引擎 ${SYNTHESIZE_TIMEOUT_MS / 1000} 秒没有回调`);
      return false;
    }
    if (!started) {
      this.reportFailure(person, '引擎没有回调 onStart');
      return false;
    }
    if (chunks.size === 0) {
      this.reportFailure(person, '合成完成但没拿到任何音频流（playType 未生效？）');
      return false;
    }

    const pcm = this.mergeBySequence(chunks);
    if (pcm.byteLength === 0) {
      this.reportFailure(person, '音频流按 sequence 拼接后为空');
      return false;
    }
    const wrote = this.writeWav(outputPath, pcm, format);
    if (!wrote) {
      this.reportFailure(person, `写文件失败：${outputPath}`);
      return false;
    }
    console.info(`[SystemTtsFile] 合成完成 ${outputPath} pcm=${pcm.byteLength} ` +
      `sr=${format.sampleRate} bit=${format.bitsPerSample} ch=${format.channels} ` +
      `rate=${speechRate} pitch=${pitch}`);
    return true;
  }

  /** 按 sequence 升序拼接分片。 */
  private mergeBySequence(chunks: Map<number, ArrayBuffer>): Uint8Array {
    const keys: number[] = [];
    chunks.forEach((value: ArrayBuffer, key: number): void => {
      keys.push(key);
    });
    keys.sort((a: number, b: number): number => a - b);
    let total = 0;
    for (let i = 0; i < keys.length; i++) {
      const buffer = chunks.get(keys[i]);
      if (buffer !== undefined) {
        total += buffer.byteLength;
      }
    }
    const merged = new Uint8Array(total);
    let offset = 0;
    for (let i = 0; i < keys.length; i++) {
      const buffer = chunks.get(keys[i]);
      if (buffer === undefined) {
        continue;
      }
      merged.set(new Uint8Array(buffer), offset);
      offset += buffer.byteLength;
    }
    return merged;
  }

  /**
   * 把 PCM 包成 WAV 并写文件。
   *
   * 上游 `synthesizeToFile` 由系统直接写文件；本地没有这个 API，只能自己造 44 字节头：
   * RIFF / fmt（PCM=1）/ data 三段，字段宽度按 16bit 小端。
   */
  private writeWav(outputPath: string, pcm: Uint8Array, format: PcmFormat): boolean {
    const blockAlign = format.channels * format.bitsPerSample / 8;
    if (blockAlign <= 0) {
      return false;
    }
    const byteRate = format.sampleRate * blockAlign;
    const header = new ArrayBuffer(WAV_HEADER_BYTES);
    const view = new DataView(header);
    const writeAscii = (offset: number, text: string): void => {
      for (let i = 0; i < text.length; i++) {
        view.setUint8(offset + i, text.charCodeAt(i));
      }
    };
    writeAscii(0, 'RIFF');
    view.setUint32(4, 36 + pcm.byteLength, true);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    view.setUint32(16, 16, true);
    view.setUint16(20, 1, true);
    view.setUint16(22, format.channels, true);
    view.setUint32(24, format.sampleRate, true);
    view.setUint32(28, byteRate, true);
    view.setUint16(32, blockAlign, true);
    view.setUint16(34, format.bitsPerSample, true);
    writeAscii(36, 'data');
    view.setUint32(40, pcm.byteLength, true);

    try {
      const file = fs.openSync(outputPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, header);
      fs.writeSync(file.fd, pcm.buffer);
      fs.closeSync(file);
      return true;
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`[SystemTtsFile] 写 WAV 失败 code=${businessError.code} msg=${businessError.message}`);
      return false;
    }
  }

  /** 确保引擎就绪；person/online 变化时重建。 */
  private async ensureEngine(person: number, online: number): Promise<textToSpeech.TextToSpeechEngine | null> {
    if (this.engine !== null && this.activePerson === person && this.activeOnline === online) {
      return this.engine;
    }
    await this.close();
    const creating = this.createEngine(person, online);
    const timeout = sleep(ENGINE_INIT_TIMEOUT_MS).then((): null => null);
    const engine = await Promise.race([creating, timeout]);
    if (engine === null) {
      this.reportFailure(person, `引擎 ${ENGINE_INIT_TIMEOUT_MS / 1000} 秒没有初始化回调`);
      return null;
    }
    this.engine = engine;
    this.activePerson = person;
    this.activeOnline = online;
    return engine;
  }

  private createEngine(person: number, online: number): Promise<textToSpeech.TextToSpeechEngine | null> {
    const params: textToSpeech.CreateEngineParams = {
      language: 'zh-CN',
      person: person,
      online: online
    };
    return textToSpeech.createEngine(params).then(
      (engine: textToSpeech.TextToSpeechEngine): textToSpeech.TextToSpeechEngine | null => engine,
      (error: BusinessError): null => {
        this.reportFailure(person, `createEngine 失败 code=${error.code} msg=${error.message}`);
        return null;
      });
  }

  /** 失败要说得出为什么，对齐上游 `fail(engine, voiceName, reason)` 的 AppLog。 */
  private reportFailure(person: number, reason: string): void {
    console.error(`[SystemTtsFile] 系统引擎文件合成失败：${reason}（音色 person=${person}）`);
  }
}
