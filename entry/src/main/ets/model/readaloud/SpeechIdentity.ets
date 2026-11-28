/**
 * 朗读身份哈希，逐条对齐上游 `domain/model/readaloud/SpeechIdentity.kt`。
 *
 * 五个 id 都是「前缀 + SHA-256 前 32 位十六进制」，分隔符用 `\0`：
 * 发音分析结果、段落、段的落库主键都靠它稳定跨版本复用。
 * 本地 `data/HttpTtsCatalogSync.ets` 里已有一份 `voiceIdOf`（同一算法），
 * 这里补齐另外四个，并把 `voiceId` 也收进来，避免两处各写一份。
 */

import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { CanonicalSpeechParagraph, SpeakerCharacter } from './ReadAloudSpeechModels';

/** SHA-256 小写十六进制。上游用 `MessageDigest.getInstance("SHA-256")` 后逐字节 `%02x`。 */
function sha256Hex(text: string): string {
  const md = cryptoFramework.createMd('SHA256');
  md.updateSync({ data: new Uint8Array(new util.TextEncoder().encodeInto(text)) });
  const digest = md.digestSync();
  let hex: string = '';
  for (let index = 0; index < digest.data.length; index++) {
    hex += (digest.data[index] as number).toString(16).padStart(2, '0');
  }
  return hex;
}

/**
 * 上游 `SpeechIdentity.voiceId`：音色主键。
 * 与 `data/HttpTtsCatalogSync.ets:55` 的 `voiceIdOf` 完全等价（同算法同前缀），
 * 两处必须一起改，否则 HTTP 源同步出来的音色会读不到。
 */
export function speechVoiceId(engineType: string, engineId: string, speakerId: string): string {
  return `voice:${sha256Hex(`${engineType}\u0000${engineId}\u0000${speakerId}`).substring(0, 32)}`;
}

/**
 * 上游 `SpeechIdentity.chapterContentHash`：整章规范化段落的内容指纹。
 * 段落之间用 `\u0001` 分隔，段内三个字段用 `\0` 分隔。
 */
export function chapterContentHash(paragraphs: CanonicalSpeechParagraph[]): string {
  const parts: string[] = [];
  for (let index = 0; index < paragraphs.length; index++) {
    const paragraph = paragraphs[index];
    if (paragraph === undefined) {
      continue;
    }
    parts.push(`${paragraph.index}\u0000${paragraph.chapterPosition}\u0000${paragraph.text}`);
  }
  return sha256Hex(parts.join('\u0001'));
}

/** 上游 `SpeechIdentity.analysisId`：一份发音分析结果的主键。 */
export function speechAnalysisId(bookUrl: string, chapterIndex: number, contentHash: string,
  resolverVersion: string): string {
  const raw = `${bookUrl}\u0000${chapterIndex}\u0000${contentHash}\u0000${resolverVersion}`;
  return `speech-analysis:${sha256Hex(raw).substring(0, 32)}`;
}

/** 上游 `SpeechIdentity.segmentId`：一个段的落库主键。 */
export function speechSegmentId(analysisId: string, paragraphIndex: number, start: number,
  end: number): string {
  const raw = `${analysisId}\u0000${paragraphIndex}\u0000${start}\u0000${end}`;
  return `speech-segment:${sha256Hex(raw).substring(0, 32)}`;
}

/**
 * 上游 `SpeechIdentity.characterRevision`：角色档案集合的版本指纹。
 *
 * 上游按 id 排序后，把每个角色的七个字段用 `\0` 拼、别名内部用 `\u0002` 拼，
 * 角色之间用 `\u0001` 拼。别名要先排序——否则角色里别名的书写顺序变一下就会
 * 让整章发音分析缓存失效。
 */
export function characterRevision(characters: SpeakerCharacter[]): string {
  const sorted: SpeakerCharacter[] = [];
  for (let index = 0; index < characters.length; index++) {
    const character = characters[index];
    if (character !== undefined) {
      sorted.push(character);
    }
  }
  sorted.sort((left: SpeakerCharacter, right: SpeakerCharacter): number => {
    if (left.id < right.id) {
      return -1;
    }
    return left.id > right.id ? 1 : 0;
  });
  const parts: string[] = [];
  for (let index = 0; index < sorted.length; index++) {
    const character = sorted[index];
    if (character === undefined) {
      continue;
    }
    const aliases: string[] = [];
    for (let aliasIndex = 0; aliasIndex < character.aliases.length; aliasIndex++) {
      const alias = character.aliases[aliasIndex];
      if (alias !== undefined) {
        aliases.push(alias);
      }
    }
    aliases.sort();
    parts.push([
      character.id,
      character.name,
      aliases.join('\u0002'),
      character.role,
      character.voiceGender,
      character.voiceAgeBand,
      `${character.updatedAt}`
    ].join('\u0000'));
  }
  return sha256Hex(parts.join('\u0001'));
}
