// 翻译进度里的「混合内容装配」，对齐上游 `domain/model/PartialTranslationAssembler.kt`。
//
// 上游是 object：翻译按块流式返回时，已译完的块用译文、未译完的块用原文，拼成一段可以
// 立即显示的内容。`partialChunk` 是「正在翻的那一块已经吐出的部分译文」，只有块号对得上
// 且非空才用它顶替原文。
import { TextChunk } from './TranslationModels';

/** 上游 `PartialTranslationAssembler.PartialChunkTranslation`。 */
export interface PartialChunkTranslation {
  chunkIndex: number;
  accumulatedText: string;
}

/**
 * 上游 `assemble(originalChunks, translatedMap, partialChunk)`：
 * 按原块顺序拼装，块间用空行分隔；译文缺失时回落到原文。
 */
export function assemblePartialTranslation(originalChunks: TextChunk[],
  translatedMap: Record<number, string>,
  partialChunk?: PartialChunkTranslation): string {
  if (originalChunks.length === 0) {
    return '';
  }
  const parts: string[] = [];
  for (let index = 0; index < originalChunks.length; index++) {
    const chunk: TextChunk | undefined = originalChunks[index];
    if (chunk === undefined) {
      continue;
    }
    let content: string | undefined = translatedMap[chunk.index];
    if (content === undefined && partialChunk !== undefined) {
      if (partialChunk.chunkIndex === chunk.index && partialChunk.accumulatedText.length > 0) {
        content = partialChunk.accumulatedText;
      }
    }
    if (content === undefined) {
      content = chunk.content;
    }
    parts.push(content);
  }
  return parts.join('\n\n');
}

/** 上游 `hasPartialTranslation(translatedMap)`：是否已经有任何译文。 */
export function hasPartialTranslation(translatedMap: Record<number, string>): boolean {
  return Object.keys(translatedMap).length > 0;
}

/** 上游 `progress(translatedMap, totalChunks)`：已译块数 / 总块数。 */
export function translationProgress(translatedMap: Record<number, string>, totalChunks: number): number[] {
  return [Object.keys(translatedMap).length, totalChunks];
}
