/**
 * CTTS-57 音高（变调不变速）的端到端用例。
 *
 * 上游靠 Media3 内置的 Sonic（`VoiceEffectAudio.kt:15`），本地 AVPlayer 与 OHAudio 都只有变速、
 * 没有变调，所以用自编 Sonic（`entry/src/main/cpp/sonic_bridge.cpp`）离线把音频变调成 WAV。
 *
 * 这里生成一段已知频率的正弦波，变调后按过零点数反推主频，验证「频率真的变了」——
 * 不是只验证接口返回 0（那只能证明没崩）。
 */
import { describe, expect, it } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { transformToWav } from 'liblegadosonic.so';
import { common } from '@kit.AbilityKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'SONIC-TEST';
const SAMPLE_RATE = 16000;
const DURATION_SEC = 1.0;
const SOURCE_FREQ = 440;

async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

/** 写一个 16bit 单声道 PCM 的 WAV。 */
function writeSineWav(path: string, freq: number): number {
  const totalSamples = Math.floor(SAMPLE_RATE * DURATION_SEC);
  const dataBytes = totalSamples * 2;
  const buffer = new ArrayBuffer(44 + dataBytes);
  const view = new DataView(buffer);
  const writeAscii = (offset: number, text: string): void => {
    for (let i = 0; i < text.length; i++) {
      view.setUint8(offset + i, text.charCodeAt(i));
    }
  };
  writeAscii(0, 'RIFF');
  view.setUint32(4, 36 + dataBytes, true);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, 1, true);
  view.setUint32(24, SAMPLE_RATE, true);
  view.setUint32(28, SAMPLE_RATE * 2, true);
  view.setUint16(32, 2, true);
  view.setUint16(34, 16, true);
  writeAscii(36, 'data');
  view.setUint32(40, dataBytes, true);
  for (let i = 0; i < totalSamples; i++) {
    const value = Math.round(20000 * Math.sin(2 * Math.PI * freq * i / SAMPLE_RATE));
    view.setInt16(44 + i * 2, value, true);
  }
  const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
  fs.writeSync(file.fd, buffer);
  fs.closeSync(file);
  return buffer.byteLength;
}

/** 读过零点数反推主频（对纯正弦足够精确）。 */
function dominantFrequency(path: string): number {
  const stat = fs.statSync(path);
  const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
  const buffer = new ArrayBuffer(stat.size);
  fs.readSync(file.fd, buffer);
  fs.closeSync(file);
  const view = new DataView(buffer);
  // 跳过 44 字节头
  const samples = Math.floor((stat.size - 44) / 2);
  let crossings = 0;
  let previous = 0;
  for (let i = 0; i < samples; i++) {
    const value = view.getInt16(44 + i * 2, true);
    if (i > 0 && ((previous < 0 && value >= 0) || (previous >= 0 && value < 0))) {
      crossings++;
    }
    previous = value;
  }
  // 一个完整周期有两次过零
  return crossings / 2 / DURATION_SEC;
}

export default function sonicPitchTest() {
  describe('SonicPitch', () => {
    it('变调把 440Hz 抬到约 660Hz，且时长基本不变', 0, async () => {
      const context = await resolveContext();
      const dir = `${context.cacheDir}/sonic-test`;
      try {
        fs.mkdirSync(dir, true);
      } catch (_) {
        // 已存在
      }
      const source = `${dir}/sine440.wav`;
      const pitched = `${dir}/sine440-x1.5.wav`;
      writeSineWav(source, SOURCE_FREQ);

      const code = transformToWav(source, pitched, 1.5);
      console.info(`[${TAG}] transformToWav code=${code}`);
      expect(code).assertEqual(0);

      const before = dominantFrequency(source);
      const after = dominantFrequency(pitched);
      console.info(`[${TAG}] freq ${before}Hz -> ${after}Hz`);
      // 允许 5% 误差：Sonic 的重采样与过零估计都有误差
      expect(Math.abs(before - SOURCE_FREQ) < SOURCE_FREQ * 0.05).assertTrue();
      expect(Math.abs(after - SOURCE_FREQ * 1.5) < SOURCE_FREQ * 1.5 * 0.05).assertTrue();

      // 变调不变速：时长应当基本一致（Sonic 会补/削少量边界样本）
      const sourceSeconds = (fs.statSync(source).size - 44) / 2 / SAMPLE_RATE;
      const pitchedSeconds = (fs.statSync(pitched).size - 44) / 2 / SAMPLE_RATE;
      console.info(`[${TAG}] duration ${sourceSeconds}s -> ${pitchedSeconds}s`);
      expect(Math.abs(pitchedSeconds - sourceSeconds) < 0.1).assertTrue();
    });

    it('音高等于 1 时直接复制，不做转码', 0, async () => {
      const context = await resolveContext();
      const dir = `${context.cacheDir}/sonic-test`;
      try {
        fs.mkdirSync(dir, true);
      } catch (_) {
        // 已存在
      }
      const source = `${dir}/sine440b.wav`;
      const copied = `${dir}/sine440b-copy.wav`;
      writeSineWav(source, SOURCE_FREQ);
      const code = transformToWav(source, copied, 1.0);
      console.info(`[${TAG}] pitch=1 code=${code}`);
      expect(code).assertEqual(0);
      expect(fs.statSync(copied).size).assertEqual(fs.statSync(source).size);
    });

    it('音高降到 0.5 时频率减半', 0, async () => {
      const context = await resolveContext();
      const dir = `${context.cacheDir}/sonic-test`;
      try {
        fs.mkdirSync(dir, true);
      } catch (_) {
        // 已存在
      }
      const source = `${dir}/sine440c.wav`;
      const pitched = `${dir}/sine440c-x0.5.wav`;
      writeSineWav(source, SOURCE_FREQ);
      const code = transformToWav(source, pitched, 0.5);
      console.info(`[${TAG}] pitch=0.5 code=${code}`);
      expect(code).assertEqual(0);
      const after = dominantFrequency(pitched);
      console.info(`[${TAG}] freq ${SOURCE_FREQ}Hz -> ${after}Hz`);
      expect(Math.abs(after - SOURCE_FREQ * 0.5) < SOURCE_FREQ * 0.5 * 0.05).assertTrue();
    });

    it('输入文件不存在时返回打不开的错误码', 0, async () => {
      const context = await resolveContext();
      const dir = `${context.cacheDir}/sonic-test`;
      let code = 0;
      try {
        code = transformToWav(`${dir}/not-exist.wav`, `${dir}/out.wav`, 1.5);
      } catch (error) {
        const failure = error as BusinessError;
        console.info(`[${TAG}] 抛异常 code=${failure.code}`);
        code = -1;
      }
      console.info(`[${TAG}] missing input code=${code}`);
      expect(code).assertEqual(-1);
    });
  });
}
