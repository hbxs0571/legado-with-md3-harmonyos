import { describe, expect, it } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import type { Context } from '@kit.AbilityKit';
import fs from '@ohos.file.fs';
import { ArchiveImporter } from '../../../main/ets/data/repository/ArchiveImporter';
import { ARCHIVE_SAMPLES } from './ArchiveTestSamples';

/**
 * 归档格式能力验证（B-05）。
 *
 * 上游 `constant/AppPattern.kt:48 archiveFileRegex` 认 zip/cbz/rar/7z 四种后缀，
 * 解压走 `utils/compress/LibArchiveUtils.kt`（libarchive 完整绑定，读取端自动探测格式）。
 *
 * 本地落码：`entry/src/main/cpp/archive_bridge.cpp` 静态链接自编译的 libarchive 3.7.7
 * （`scripts/build-libarchive.sh` 生成到 `entry/libs/<abi>/libarchive.a`），
 * `data/ArchiveImporter.ets` 通过 `liblegadoarchive.so` 调用。
 *
 * 这里走业务入口而不是 native 接口：`isArchiveUri` 认不认后缀、
 * `listBookEntries` 能不能从真实容器里读出书文件名。
 */
const SAMPLE_NAMES: string[] = ['probe.zip', 'probe.tar', 'probe.tar.gz', 'probe.7z',
  'probe-rar4.rar', 'probe-rar5.rar'];

export default function archiveImportTest(): void {
  describe('归档导入业务链路', () => {
    it('isArchiveUri 认全上游四类压缩包后缀', 0, () => {
      const accepted: string[] = ['/a/b.zip', '/a/b.cbz', '/a/b.rar', '/a/b.7z',
        '/a/b.ZIP', '/a/b.Rar', '/a/b.7Z', '/a/b.CBZ'];
      for (const uri of accepted) {
        expect(ArchiveImporter.isArchiveUri(uri)).assertTrue();
      }
      const rejected: string[] = ['/a/b.txt', '/a/b.epub', '/a/b.zipx', '/a/b.rar.txt'];
      for (const uri of rejected) {
        expect(ArchiveImporter.isArchiveUri(uri)).assertFalse();
      }
    });

    it('listBookEntries 能从六种容器读出书文件名', 0, async () => {
      const context = await resolveContext();
      const failures: string[] = [];
      for (const name of SAMPLE_NAMES) {
        const archivePath = stageSample(context, name);
        try {
          const entries = await ArchiveImporter.listBookEntries(context, archivePath);
          console.info(`[ARCHIVE-IMPORT] ${name} entries=${entries.join(',')}`);
          if (entries.length !== 2 || !entries.includes('a.txt') && !entries.includes('stest1.txt')) {
            failures.push(`${name}=${entries.join(',')}`);
          }
        } catch (error) {
          const message = error instanceof Error ? error.message : String(error);
          console.info(`[ARCHIVE-IMPORT] ${name} error=${message}`);
          failures.push(`${name}=throw:${message}`);
        }
      }
      expect(failures.join(' / ')).assertEqual('');
    });

    it('损坏的容器给出明确错误而不是静默空结果', 0, async () => {
      const context = await resolveContext();
      const brokenPath = stageBroken(context);
      let message = '';
      try {
        await ArchiveImporter.listBookEntries(context, brokenPath);
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info(`[ARCHIVE-IMPORT] broken message=${message}`);
      expect(message.length > 0).assertTrue();
    });
  });
}

/** 把内嵌样本落到 cacheDir。fileIo 直接吃绝对路径，不需要 file:// 前缀。 */
function stageSample(context: Context, name: string): string {
  const workDir = `${context.cacheDir}/archive-import-test`;
  if (!fs.accessSync(workDir)) {
    fs.mkdirSync(workDir, true);
  }
  const archivePath = `${workDir}/${name}`;
  if (!fs.accessSync(archivePath)) {
    const base64 = ARCHIVE_SAMPLES[name];
    const bytes = base64ToBytes(base64);
    const file = fs.openSync(archivePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
    fs.writeSync(file.fd, bytes.buffer as ArrayBuffer);
    fs.closeSync(file);
  }
  return archivePath;
}

/** 造一个后缀是 .rar、内容却是乱码的文件，验证错误路径。 */
function stageBroken(context: Context): string {
  const workDir = `${context.cacheDir}/archive-import-test`;
  if (!fs.accessSync(workDir)) {
    fs.mkdirSync(workDir, true);
  }
  const brokenPath = `${workDir}/broken.rar`;
  const file = fs.openSync(brokenPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
  const payload = new ArrayBuffer(64);
  const view = new Uint8Array(payload);
  for (let index = 0; index < view.length; index += 1) {
    view[index] = 0x5A;
  }
  fs.writeSync(file.fd, payload);
  fs.closeSync(file);
  return brokenPath;
}

/** 标准 base64 解码（ArkTS 无内置 atob，用例只处理 ASCII 表）。 */
function base64ToBytes(source: string): Uint8Array {
  const table = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  const clean = source.replace(/[\r\n\s]/g, '');
  const padding = clean.endsWith('==') ? 2 : (clean.endsWith('=') ? 1 : 0);
  const length = Math.floor(clean.length * 3 / 4) - padding;
  const out = new Uint8Array(length);
  let outIndex = 0;
  for (let index = 0; index < clean.length; index += 4) {
    const c0 = table.indexOf(clean.charAt(index));
    const c1 = table.indexOf(clean.charAt(index + 1));
    const c2 = index + 2 < clean.length ? table.indexOf(clean.charAt(index + 2)) : -1;
    const c3 = index + 3 < clean.length ? table.indexOf(clean.charAt(index + 3)) : -1;
    if (outIndex < length) {
      out[outIndex] = ((c0 << 2) | (c1 >> 4)) & 0xFF;
      outIndex += 1;
    }
    if (c2 >= 0 && outIndex < length) {
      out[outIndex] = (((c1 & 0x0F) << 4) | (c2 >> 2)) & 0xFF;
      outIndex += 1;
    }
    if (c3 >= 0 && outIndex < length) {
      out[outIndex] = (((c2 & 0x03) << 6) | c3) & 0xFF;
      outIndex += 1;
    }
  }
  return out;
}

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context;
}
