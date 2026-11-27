/**
 * 文本分块器，逐条对齐上游 `domain/model/ContentChunker.kt`（200 行）。
 *
 * 上游是 object 单例 + 三个私有方法；本地用 class 的静态方法，语义一一对应：
 * - `chunk(text, maxCharsPerChunk)`：先按空行切段贪心装块，再对超限块二次切分，
 *   最后**重排 index**（上游 `mapIndexed { index, chunk -> chunk.copy(index = index) }`）。
 * - `splitOversizedChunk` / `splitOversizedParagraph` 的两级子块编号规则（`index * 100`、
 *   每次 `+= 100`）逐字照抄，因为 artifact 缓存键与段落回溯都依赖这个编号。
 * - `merge(chunks)`：按 index 升序用两个换行拼接。
 *
 * 与上游唯一的差别：上游用 Kotlin StringBuilder，本地用数组 + join（ArkTS 里字符串
 * 不可变，累加 `+=` 在大段正文上是平方复杂度）。
 */

import { TextChunk } from './AiReadTextModels';

/** 上游 `ContentChunker.sentenceDelimiters`：句末标点与换行都算断句点。 */
const SENTENCE_DELIMITERS: string[] = ['。', '！', '？', '.', '!', '?', '；', ';', '\n'];

export class ContentChunker {
  /**
   * 上游 `ContentChunker.chunk(text, maxCharsPerChunk = 3000)`。
   * 空文本返回空数组；纯空行文本也返回空数组。
   */
  static chunk(text: string, maxCharsPerChunk: number = 3000): TextChunk[] {
    if (text.length === 0) {
      return [];
    }
    const normalizedText = text.replace(/\r\n/g, '\n');
    const paragraphs = normalizedText.split('\n\n').filter((item: string) => item.trim().length > 0);
    if (paragraphs.length === 0) {
      return [];
    }
    const chunks: TextChunk[] = [];
    let currentParagraphs: string[] = [];
    let currentIndices: number[] = [];
    let currentLength = 0;
    for (let index = 0; index < paragraphs.length; index++) {
      const paragraph = paragraphs[index];
      if (currentParagraphs.length === 0) {
        currentParagraphs.push(paragraph);
        currentIndices.push(index);
        currentLength = paragraph.length;
        continue;
      }
      // 上游判据是 `currentChunk.length + paragraph.length + 2 <= max`：+2 是那对换行。
      if (currentLength + paragraph.length + 2 <= maxCharsPerChunk) {
        currentParagraphs.push(paragraph);
        currentIndices.push(index);
        currentLength += paragraph.length + 2;
      } else {
        chunks.push({ index: chunks.length, content: currentParagraphs.join('\n\n'), paragraphIndices: currentIndices });
        currentParagraphs = [paragraph];
        currentIndices = [index];
        currentLength = paragraph.length;
      }
    }
    if (currentParagraphs.length > 0) {
      chunks.push({ index: chunks.length, content: currentParagraphs.join('\n\n'), paragraphIndices: currentIndices });
    }

    const result: TextChunk[] = [];
    for (let index = 0; index < chunks.length; index++) {
      const chunk = chunks[index];
      if (chunk.content.length > maxCharsPerChunk) {
        const split = ContentChunker.splitOversizedChunk(chunk, maxCharsPerChunk);
        for (let inner = 0; inner < split.length; inner++) {
          result.push(split[inner]);
        }
      } else {
        result.push(chunk);
      }
    }
    // 上游最后重排 index：二次切分后的编号会被覆盖成连续序号。
    return result.map((item: TextChunk, index: number): TextChunk => {
      return { index: index, content: item.content, paragraphIndices: item.paragraphIndices };
    });
  }

  /** 上游 `ContentChunker.splitOversizedChunk`：子块编号从 `chunk.index * 100` 起，每段 +100。 */
  private static splitOversizedChunk(chunk: TextChunk, maxCharsPerChunk: number): TextChunk[] {
    const result: TextChunk[] = [];
    const paragraphs = chunk.content.split('\n\n');
    let currentParts: string[] = [];
    let currentIndices: number[] = [];
    let currentLength = 0;
    let subChunkIndex = chunk.index * 100;

    const flush = () => {
      if (currentParts.length > 0) {
        result.push({ index: subChunkIndex, content: currentParts.join('\n\n'), paragraphIndices: currentIndices });
        subChunkIndex++;
        currentParts = [];
        currentIndices = [];
        currentLength = 0;
      }
    };

    for (let index = 0; index < paragraphs.length; index++) {
      const paragraph = paragraphs[index];
      const paragraphIndex = index < chunk.paragraphIndices.length ? chunk.paragraphIndices[index] : index;
      if (paragraph.length > maxCharsPerChunk) {
        flush();
        const parts = ContentChunker.splitOversizedParagraph(paragraph, paragraphIndex, subChunkIndex, maxCharsPerChunk);
        for (let inner = 0; inner < parts.length; inner++) {
          result.push(parts[inner]);
        }
        subChunkIndex += 100;
      } else if (currentLength + paragraph.length + 2 <= maxCharsPerChunk) {
        currentIndices.push(paragraphIndex);
        if (currentParts.length > 0) {
          currentLength += 2;
        }
        currentParts.push(paragraph);
        currentLength += paragraph.length;
      } else {
        flush();
        currentParts = [paragraph];
        currentIndices = [paragraphIndex];
        currentLength = paragraph.length;
      }
    }
    if (currentParts.length > 0) {
      result.push({ index: subChunkIndex, content: currentParts.join('\n\n'), paragraphIndices: currentIndices });
    }
    return result;
  }

  /**
   * 上游 `ContentChunker.splitOversizedParagraph`：先按句末标点切句（分隔符留在句尾），
   * 再按句装块；单句仍超限时按字符硬切。
   */
  private static splitOversizedParagraph(paragraph: string, paragraphIndex: number,
    startIndex: number, maxCharsPerChunk: number): TextChunk[] {
    const result: TextChunk[] = [];
    const sentences: string[] = [];
    let currentSentence = '';
    for (let index = 0; index < paragraph.length; index++) {
      const char = paragraph.charAt(index);
      currentSentence += char;
      if (SENTENCE_DELIMITERS.indexOf(char) >= 0) {
        sentences.push(currentSentence);
        currentSentence = '';
      }
    }
    if (currentSentence.length > 0) {
      sentences.push(currentSentence);
    }

    let currentChunk = '';
    let subIndex = startIndex;
    for (let index = 0; index < sentences.length; index++) {
      const sentence = sentences[index];
      if (currentChunk.length + sentence.length <= maxCharsPerChunk) {
        currentChunk += sentence;
      } else {
        if (currentChunk.length > 0) {
          result.push({ index: subIndex, content: currentChunk, paragraphIndices: [paragraphIndex] });
          subIndex++;
        }
        if (sentence.length > maxCharsPerChunk) {
          let remaining = sentence;
          while (remaining.length > maxCharsPerChunk) {
            result.push({
              index: subIndex,
              content: remaining.substring(0, maxCharsPerChunk),
              paragraphIndices: [paragraphIndex]
            });
            subIndex++;
            remaining = remaining.substring(maxCharsPerChunk);
          }
          currentChunk = remaining;
        } else {
          currentChunk = sentence;
        }
      }
    }
    if (currentChunk.length > 0) {
      result.push({ index: subIndex, content: currentChunk, paragraphIndices: [paragraphIndex] });
    }
    return result;
  }

  /** 上游 `ContentChunker.merge(chunks)`：按 index 升序用两个换行拼接。 */
  static merge(chunks: TextChunk[]): string {
    const sorted = chunks.slice().sort((left: TextChunk, right: TextChunk) => left.index - right.index);
    return sorted.map((item: TextChunk) => item.content).join('\n\n');
  }
}
