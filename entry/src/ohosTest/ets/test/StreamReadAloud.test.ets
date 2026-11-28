import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { HttpTts } from '../../../main/ets/model/HttpTts';
import { HttpTtsPlayer } from '../../../main/ets/readaloud/HttpTtsPlayer';

/**
 * 流式播放（`streamReadAloudAudio`）真机校验。
 *
 * 判据不是「有日志」，而是「AVPlayer 真的把这一句播完了」——`onComplete` 只有在
 * `player.on('stateChange')` 收到 `'completed'` 时才回调（`HttpTtsPlayer.finishOne`）。
 * 所以用例能过，就证明 createMediaSourceWithUrl 这条路把音频完整送进了播放器。
 *
 * 服务器：`tmp/tts-test-server.py` 的 `/ok` 恒返 1 秒 440Hz audio/wav；
 * 测试进程访问宿主机需 `hdc rport tcp:18080 tcp:18080`。
 */
const SERVER: string = 'http://127.0.0.1:18080/ok';

function testSource(): HttpTts {
  return {
    id: 9901,
    name: '流式播放测试源',
    url: SERVER,
    contentType: 'audio/',
    synthesisThreadCount: 1,
    lastUpdateTime: 0,
    textParam: 'text',
    speedParam: 'speed',
    toneParam: 'tone'
  };
}

async function resolveContext(): Promise<common.UIAbilityContext> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as common.UIAbilityContext;
}

function speakOnce(source: HttpTts, context: common.UIAbilityContext,
  stream: boolean): Promise<string> {
  return new Promise<string>((resolve: (message: string) => void): void => {
    const timer = setTimeout((): void => { resolve('TIMEOUT'); }, 40000);
    const player = HttpTtsPlayer.getInstance();
    player.setStreamReadAloud(stream);
    player.speak(context, source, null, '流式播放验证', 5, {
      onComplete: (): void => {
        clearTimeout(timer);
        resolve('COMPLETE');
      },
      onError: (message: string): void => {
        clearTimeout(timer);
        resolve(`ERROR:${message}`);
      }
    }).catch((error: Error): void => {
      clearTimeout(timer);
      resolve(`THROW:${error.message}`);
    });
  });
}

export default function streamReadAloudTest(): void {
  describe('StreamReadAloud', () => {
    it('stream_mode_plays_to_completion', 0, async () => {
      const context = await resolveContext();
      const source = testSource();
      const result = await speakOnce(source, context, true);
      console.info(`[STREAMPLAY] stream=${result}`);
      expect(result).assertEqual('COMPLETE');
    });

    it('file_mode_still_plays_to_completion', 0, async () => {
      // 回归：关掉流式后必须仍走「下载到临时文件再播」的老路径。
      const context = await resolveContext();
      const source = testSource();
      const result = await speakOnce(source, context, false);
      console.info(`[STREAMPLAY] file=${result}`);
      expect(result).assertEqual('COMPLETE');
    });

    it('stream_mode_leaves_no_cache_file', 0, async () => {
      // 上游 `deleteCurrentSpeakFile()` 在 streamReadAloudAudio 为真时直接 return，
      // 流式不产生缓存文件。本地判据：缓存目录里没有以 legado_tts_ 开头的新文件。
      const context = await resolveContext();
      const source = testSource();
      const before = HttpTtsPlayer.listCacheFiles(context).length;
      const result = await speakOnce(source, context, true);
      const after = HttpTtsPlayer.listCacheFiles(context).length;
      console.info(`[STREAMPLAY] cache before=${before} after=${after} result=${result}`);
      expect(result).assertEqual('COMPLETE');
      expect(after).assertEqual(before);
    });
  });
}
