// 翻译流式结果的「预览快照」解析器，对齐上游 `domain/model/TranslationResultPreviewParser.kt`。
//
// 上游是 class：边收流边从 `[result]` 标记之后按换行边界切快照，只有累计字符数达到
// `MIN_PREVIEW_BATCH_CHARS` 才吐一次，避免预览面板被逐字刷新拖垮。
// ArkTS 的 StringBuilder 对应 `String` 累加（V8 的 rope 拼接足够，翻译单章上限也就几万字）。
const RESULT_MARKER: string = '[result]';
const MIN_PREVIEW_BATCH_CHARS: number = 1024;

export class TranslationResultPreviewParser {
  private raw: string = '';
  private resultStart: number = -1;
  private scanIndex: number = 0;
  private lastPublishedBoundaryEnd: number = 0;
  private lastSnapshot: string = '';

  /** 上游 `feed(delta)`：追加增量并返回本次可发布的快照（可能为空）。 */
  feed(delta: string): string[] {
    if (delta.length === 0) {
      return [];
    }
    this.raw += delta;
    this.findResultMarker();
    if (this.resultStart < 0) {
      return [];
    }
    return this.consumeBoundaries(false);
  }

  /** 上游 `finish()`：收流结束时补齐剩余边界并强制发出最终快照。 */
  finish(): string[] {
    this.findResultMarker();
    if (this.resultStart < 0) {
      return [];
    }
    const snapshots: string[] = this.consumeBoundaries(true);
    const finalSnapshot: string = this.normalizeSnapshot(this.raw.substring(this.resultStart));
    if (finalSnapshot.length > 0 && finalSnapshot !== this.lastSnapshot) {
      this.lastSnapshot = finalSnapshot;
      snapshots.push(finalSnapshot);
    }
    return snapshots;
  }

  /** 上游 `findResultMarker()`：只在首次命中时定位，之后不再重复扫描。 */
  private findResultMarker(): void {
    if (this.resultStart >= 0) {
      return;
    }
    const markerIndex: number = this.raw.toLowerCase().indexOf(RESULT_MARKER);
    if (markerIndex >= 0) {
      this.resultStart = markerIndex + RESULT_MARKER.length;
      this.scanIndex = this.resultStart;
      this.lastPublishedBoundaryEnd = this.resultStart;
    }
  }

  /** 上游 `consumeBoundaries(final)`：逐个换行边界判断是否够长、是否与上次相同。 */
  private consumeBoundaries(isFinal: boolean): string[] {
    const snapshots: string[] = [];
    while (this.scanIndex < this.raw.length) {
      const current: string = this.raw.charAt(this.scanIndex);
      let boundaryEnd: number = -1;
      if (current === '\n') {
        boundaryEnd = this.scanIndex + 1;
      } else if (current === '\r') {
        if (this.scanIndex + 1 < this.raw.length && this.raw.charAt(this.scanIndex + 1) === '\n') {
          boundaryEnd = this.scanIndex + 2;
        } else if (this.scanIndex + 1 < this.raw.length || isFinal) {
          boundaryEnd = this.scanIndex + 1;
        } else {
          // 上游 `break`：\r 落在末尾且不是收流阶段，等下一段增量再判断。
          break;
        }
      } else {
        this.scanIndex++;
        continue;
      }
      const pendingCharCount: number = this.scanIndex - this.lastPublishedBoundaryEnd;
      let snapshot: string = '';
      if (pendingCharCount >= MIN_PREVIEW_BATCH_CHARS) {
        snapshot = this.normalizeSnapshot(this.raw.substring(this.resultStart, this.scanIndex));
      }
      this.scanIndex = boundaryEnd;
      if (snapshot.length > 0 && snapshot !== this.lastSnapshot) {
        this.lastSnapshot = snapshot;
        this.lastPublishedBoundaryEnd = boundaryEnd;
        snapshots.push(snapshot);
      }
    }
    return snapshots;
  }

  /** 上游 `normalizeSnapshot`：换行统一成 `\n` 后去首尾空白。 */
  private normalizeSnapshot(value: string): string {
    return value.replace(/\r\n/g, '\n').replace(/\r/g, '\n').trim();
  }
}
