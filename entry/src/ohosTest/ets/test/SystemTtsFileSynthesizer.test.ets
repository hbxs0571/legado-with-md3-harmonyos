/**
 * CTTS-64：系统 TTS 合成到文件（`SystemTtsFileSynthesizer`）。
 *
 * 判据分三层，全部要过：
 *   1. `synthesize()` 返回 true 且文件非空；
 *   2. 文件是真的 WAV（RIFF/WAVE/fmt/data 四段标记 + 头部字段与 PCM 长度自洽）；
 *   3. 系统播放器能解析它并报出正的时长（不是「写了个扩展名叫 .wav 的裸 PCM」）。
 */
import { describe, expect, it } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { SystemTtsFileSynthesizer } from '../../../main/ets/readaloud/SystemTtsFileSynthesizer';

const TAG = 'CTTS64FILE';
const SAMPLE_TEXT = '系统语音合成到文件的验证文本，这句话会被写成一段 WAV。';

function sleep(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, ms);
  });
}

async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  await sleep(3000);
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

/** 读 ASCII 标记。 */
function asciiAt(bytes: Uint8Array, offset: number, length: number): string {
  let text = '';
  for (let i = 0; i < length; i++) {
    text += String.fromCharCode(bytes[offset + i]);
  }
  return text;
}

/** 小端 uint32。 */
function uint32At(bytes: Uint8Array, offset: number): number {
  return bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16) | (bytes[offset + 3] << 24);
}

/** 小端 uint16。 */
function uint16At(bytes: Uint8Array, offset: number): number {
  return bytes[offset] | (bytes[offset + 1] << 8);
}

export default function systemTtsFileSynthesizerTest(): void {
  describe('CTTS-64 系统 TTS 合成到文件', (): void => {
    it('synthesize 写出非空 WAV 且头部自洽', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const output = `${context.cacheDir}/ctts64file_test.wav`;
      const synthesizer = new SystemTtsFileSynthesizer();
      const ok = await synthesizer.synthesize(13, 1, SAMPLE_TEXT, output, 1, 1);
      await synthesizer.close();
      expect(ok).assertTrue();

      const stat = fs.statSync(output);
      expect(stat.size > 44).assertTrue();

      const buffer = new ArrayBuffer(44);
      const file = fs.openSync(output, fs.OpenMode.READ_ONLY);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);
      const bytes = new Uint8Array(buffer);

      // 四段标记逐字核对，避免写出「扩展名叫 .wav 的裸 PCM」。
      expect(asciiAt(bytes, 0, 4)).assertEqual('RIFF');
      expect(asciiAt(bytes, 8, 4)).assertEqual('WAVE');
      expect(asciiAt(bytes, 12, 4)).assertEqual('fmt ');
      expect(asciiAt(bytes, 36, 4)).assertEqual('data');
      // PCM 编码 = 1。
      expect(uint16At(bytes, 20)).assertEqual(1);
      // 头部字段与真实长度自洽：data 段长度 = 文件长 - 44，RIFF 段长度 = 文件长 - 8。
      expect(uint32At(bytes, 40)).assertEqual(stat.size - 44);
      expect(uint32At(bytes, 4)).assertEqual(stat.size - 8);
      // 采样率/位深是正的，且 blockAlign = 声道 × 位深 / 8。
      const sampleRate = uint32At(bytes, 24);
      const bitsPerSample = uint16At(bytes, 34);
      const channels = uint16At(bytes, 22);
      expect(sampleRate > 0).assertTrue();
      expect(bitsPerSample > 0).assertTrue();
      expect(channels > 0).assertTrue();
      expect(uint16At(bytes, 32)).assertEqual(channels * bitsPerSample / 8);
      expect(uint32At(bytes, 28)).assertEqual(sampleRate * channels * bitsPerSample / 8);
      console.info(`${TAG} header ok size=${stat.size} sr=${sampleRate} bit=${bitsPerSample} ch=${channels}`);

      try {
        fs.unlinkSync(output);
      } catch (error) {
        console.info(`${TAG} 清理测试文件失败（可忽略）`);
      }
    });

    it('系统播放器能解析生成的 WAV 并报出正时长', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const output = `${context.cacheDir}/ctts64file_play.wav`;
      const synthesizer = new SystemTtsFileSynthesizer();
      const ok = await synthesizer.synthesize(13, 1, SAMPLE_TEXT, output, 1, 1);
      await synthesizer.close();
      expect(ok).assertTrue();

      const player = await media.createAVPlayer();
      const file = fs.openSync(output, fs.OpenMode.READ_ONLY);
      const fd = file.fd;
      let durationMs = 0;
      player.on('stateChange', (state: string) => {
        if (state === 'initialized') {
          player.prepare().catch((error: Error) => {
            console.error(`${TAG} prepare 失败 ${error.message}`);
          });
          return;
        }
        // AVPlayer 没有 'prepared' 事件，时长只在 stateChange 的 'prepared' 状态里可读。
        if (state === 'prepared') {
          durationMs = player.duration;
        }
      });
      player.on('error', (error: Error) => {
        console.error(`${TAG} 播放器报错 ${error.message}`);
      });
      player.fdSrc = { fd: fd };
      const deadline = Date.now() + 15000;
      while (durationMs <= 0 && Date.now() < deadline) {
        await sleep(100);
      }
      await player.release();
      fs.closeSync(file);

      console.info(`${TAG} duration=${durationMs}`);
      // 时长 > 0 才说明容器被真正解析出来（裸 PCM 拿不到时长）。
      expect(durationMs > 0).assertTrue();

      try {
        fs.unlinkSync(output);
      } catch (error) {
        console.info(`${TAG} 清理测试文件失败（可忽略）`);
      }
    });

    it('空文本不写文件', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const output = `${context.cacheDir}/ctts64file_empty.wav`;
      const synthesizer = new SystemTtsFileSynthesizer();
      const ok = await synthesizer.synthesize(13, 1, '   ', output, 1, 1);
      await synthesizer.close();
      expect(ok).assertFalse();
      expect(fs.accessSync(output)).assertFalse();
    });
  });
}
