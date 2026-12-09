import { describe, expect, it } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import type { Context } from '@kit.AbilityKit';
import fs from '@ohos.file.fs';
import { HttpTts } from '../../../main/ets/model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP } from '../../../main/ets/model/ReadAloudVoice';
import { ReadAloudAudioRepository } from '../../../main/ets/data/repository/ReadAloudAudioRepository';
import { HttpTtsPlayer } from '../../../main/ets/readaloud/HttpTtsPlayer';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 跨章音频预合成（`audioPreDownloadNum`）的缓存链校验。
 *
 * 这条链路最容易坏在两处，两处都只能在设备上验：
 * ① 预合成写盘的文件名与播放侧查的文件名不是同一个串 —— 那样预合成白做，
 *    每次播放还得重新合成，用户感知就是「预加载数量调大了没用」；
 * ② 失败留下的静音占位被当成真音频命中 —— 那句永远只有空白，且不会重试。
 *
 * 纯函数测试证不了这两点（都落在 `cacheDir` 的真实文件上），所以这里直接
 * 用真实 `Context` 在设备上写盘、读回，走 `HttpTtsPlayer.preloadPath` /
 * `preloadedAudio` 这一对真实出入口。不联网、不造样本，只验文件名与命中判据。
 */
const TEST_TEXT: string = '这是一句用来验证预合成缓存命中的测试文本。';
const TEST_RATE: number = 5;

async function resolveModuleContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

function testSource(): HttpTts {
  return {
    id: 9951,
    name: '预合成测试源',
    url: 'http://127.0.0.1:18080/ok',
    contentType: 'audio/',
    synthesisThreadCount: 1,
    lastUpdateTime: 0,
    textParam: 'text',
    speedParam: 'speed',
    toneParam: 'tone'
  };
}

function testVoice(): ReadAloudVoice {
  return {
    id: 'pre-synthesis-test-voice',
    engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
    engineId: '9951',
    speakerId: 'sp-pre',
    displayName: '预合成测试音色',
    traitsJson: '[]',
    emotionCatalogJson: '[]',
    managedBy: 'user',
    enabled: true,
    available: true,
    excluded: false,
    revision: 1,
    createdAt: 0,
    updatedAt: 0
  };
}

export default function readAloudPreSynthesisTest(): void {
  describe('跨章音频预合成缓存链', () => {
    it('预合成路径与播放侧查询是同一个串', 0, async () => {
      const context = await resolveModuleContext();
      const source = testSource();
      const voice = testVoice();
      // 播放侧按 (源, 音色, 语速, 文本) 算键；预合成按同一个键落盘。
      // 两处都调 `HttpTtsPlayer.preloadPath`，这里断言它是纯函数、可重复求值，
      // 否则预合成写一个名字、播放查另一个名字，缓存永远不命中。
      const first: string = HttpTtsPlayer.preloadPath(context, source, voice, TEST_RATE, TEST_TEXT);
      const second: string = HttpTtsPlayer.preloadPath(context, source, voice, TEST_RATE, TEST_TEXT);
      expect(first).assertEqual(second);
      expect(first.startsWith(context.cacheDir)).assertTrue();
      expect(first.endsWith('.audio')).assertTrue();
      console.info(`[PreSynthTest] path=${first}`);
    });

    it('写盘后能被播放侧查到', 0, async () => {
      const context = await resolveModuleContext();
      const source = testSource();
      const voice = testVoice();
      const path: string = HttpTtsPlayer.preloadPath(context, source, voice, TEST_RATE, TEST_TEXT);
      try {
        // 先确认没写过时是空串——否则下面的断言没有判别力。
        expect(HttpTtsPlayer.preloadedAudio(context, source, voice, TEST_RATE, TEST_TEXT)).assertEqual('');
        const bytes: ArrayBuffer = new ArrayBuffer(4096);
        const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
        try {
          fs.writeSync(file.fd, bytes);
        } finally {
          fs.closeSync(file);
        }
        const hit: string = HttpTtsPlayer.preloadedAudio(context, source, voice, TEST_RATE, TEST_TEXT);
        expect(hit).assertEqual(path);
        console.info(`[PreSynthTest] 命中 ${hit}`);
      } finally {
        try {
          fs.unlinkSync(path);
        } catch (error) {
          console.info('[PreSynthTest] 清理时文件已不在');
        }
      }
    });

    it('真实 HTTP 合成落到预合成路径后播放侧能命中', 0, async () => {
      const context = await resolveModuleContext();
      const source = testSource();
      const voice = testVoice();
      const path: string = HttpTtsPlayer.preloadPath(context, source, voice, TEST_RATE, TEST_TEXT);
      try {
        // 这一条把「预合成 → 播放」串成一条真链路：合成走真 HTTP 请求
        // （18080 恒返音频），产物写到播放侧要查的那条路径上，再用播放侧的
        // 真实出入口读回来。前三条只验文件名与判据，证不了「真合成出来的
        // 字节确实落到那个文件」—— 而后者才是用户感知的那一半。
        expect(HttpTtsPlayer.preloadedAudio(context, source, voice, TEST_RATE, TEST_TEXT)).assertEqual('');
        await HttpTtsPlayer.synthesizeToFile(context, source, voice, TEST_TEXT, '', path);
        expect(fs.statSync(path).size > 0).assertTrue();
        const hit: string = HttpTtsPlayer.preloadedAudio(context, source, voice, TEST_RATE, TEST_TEXT);
        expect(hit).assertEqual(path);
        console.info(`[PreSynthTest] 真实合成落盘 ${fs.statSync(path).size} 字节 → 命中 ${hit}`);
      } finally {
        try {
          fs.unlinkSync(path);
        } catch (error) {
          console.info('[PreSynthTest] 清理时文件已不在');
        }
      }
    });

    it('静音占位不算命中', 0, async () => {
      const context = await resolveModuleContext();
      const source = testSource();
      const voice = testVoice();
      const path: string = HttpTtsPlayer.preloadPath(context, source, voice, TEST_RATE, TEST_TEXT);
      try {
        // 上游 `hasSpeakFile` 有意把 2160 字节的占位排除在外：合成失败留下的空壳
        // 一旦被当成命中，那一句就永远只有空白，而且不会重试。
        appContainer().readAloudAudio.writeSilentPlaceholder(path);
        expect(fs.statSync(path).size).assertEqual(2160);
        expect(HttpTtsPlayer.preloadedAudio(context, source, voice, TEST_RATE, TEST_TEXT)).assertEqual('');
        console.info('[PreSynthTest] 占位被正确拒绝');
      } finally {
        try {
          fs.unlinkSync(path);
        } catch (error) {
          console.info('[PreSynthTest] 清理时文件已不在');
        }
      }
    });
  });
}
