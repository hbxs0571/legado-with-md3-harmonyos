// 批12：正文分段（纯逻辑，从 pages/ReaderPage.ets 搬出）。
//
// 这些函数不碰任何页面状态：输入是正文字符串与段落缩进，输出是分段表。
// 搬出前它们是页面方法，`getReaderContentSegments` 会读 `this.content` /
// `this.localSemanticContent` / `this.paragraphIndent`，现在全部走参数。

/** 正文分段：`kind` 区分文字与图片，`startPosition` 是对齐到语义正文的下标（-1 表示未定位）。 */
export interface ReaderContentSegment {
  kind: 'text' | 'image';
  value: string;
  startPosition: number;
}

/** 段落缩进：正文每段前统一补的空白（上游 `ReadBookConfig.paragraphIndent`）。 */
export function readerDisplayContent(content: string, paragraphIndent: string): string {
  return content.split(/\r?\n/).map((line: string) => line.trim().length > 0
    ? paragraphIndent + line.trimStart() : line).join('\n');
}

/** 把一段文字按空行切成段落，逐段追加进分段表（图片标记前的散段）。 */
export function appendReaderParagraphSegments(segments: ReaderContentSegment[], text: string): void {
  const paragraphs = text.split(/\n\s*\n/);
  for (let index = 0; index < paragraphs.length; index++) {
    const paragraph = paragraphs[index];
    if (paragraph !== undefined && paragraph.trim().length > 0) {
      segments.push({ kind: 'text', value: paragraph, startPosition: -1 });
    }
  }
}

/**
 * 正文 → 分段表。
 *
 * 图片以 `[[EPUB_IMAGE:路径]]` 标记内嵌在正文里（见 BookRepository 与 BookImageService），
 * 先按标记切出图片段，再把文字段按空行切段落，最后把每段对齐到语义正文
 * （`localSemanticContent`）的位置——读屏与朗读都靠这个下标定位。
 *
 * @param content 带图片标记的正文
 * @param localSemanticContent 语义正文（图片位置是 U+FFFC 占位符）
 * @param paragraphIndent 段落缩进
 */
export function buildReaderContentSegments(content: string, localSemanticContent: string,
  paragraphIndent: string): ReaderContentSegment[] {
  const segments: ReaderContentSegment[] = [];
  const imagePattern: RegExp = /\[\[EPUB_IMAGE:([^;\]\r\n]+)(?:;[^\]\r\n]*)?\]\]/g;
  let match: RegExpExecArray | null = imagePattern.exec(content);
  let cursor = 0;
  while (match !== null) {
    if (match.index > cursor) {
      appendReaderParagraphSegments(segments, content.substring(cursor, match.index));
    }
    const imageUri = match[1] ?? '';
    if (imageUri.length > 0) {
      segments.push({ kind: 'image', value: imageUri, startPosition: -1 });
    }
    cursor = match.index + match[0].length;
    match = imagePattern.exec(content);
  }
  if (cursor < content.length) {
    appendReaderParagraphSegments(segments, content.substring(cursor));
  }
  if (segments.length === 0) {
    segments.push({ kind: 'text', value: content.length > 0 ? content : '选择一本书开始阅读。', startPosition: 0 });
  }
  const positioned: ReaderContentSegment[] = [];
  let searchFrom = 0;
  for (let index = 0; index < segments.length; index++) {
    const segment = segments[index];
    if (segment === undefined) { continue; }
    let startPosition = searchFrom;
    if (segment.kind === 'image') {
      const markerPosition = localSemanticContent.indexOf('\uFFFC', searchFrom);
      if (markerPosition >= 0) { startPosition = markerPosition; }
      searchFrom = startPosition + 1;
    } else {
      const displayText = readerDisplayContent(segment.value, paragraphIndent);
      const textPosition = localSemanticContent.indexOf(displayText, searchFrom);
      if (textPosition >= 0) { startPosition = textPosition; }
      searchFrom = startPosition + displayText.length;
    }
    positioned.push({ kind: segment.kind, value: segment.value, startPosition: startPosition });
  }
  return positioned;
}
