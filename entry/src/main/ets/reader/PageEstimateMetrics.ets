/**
 * 全书页码估算诊断：进程内环形缓冲 + 文本导出。
 *
 * 逐项对齐上游 `ui/book/read/pageestimate/PageEstimateMetrics.kt`（110 行，全文）：
 * - `sealed interface PageEstimateMetric`（`EstimateCompleted` / `ChapterCorrected` 两支）
 * - `fun interface PageEstimateMetrics { fun record(metric) }` + `PageEstimateMetrics.None`
 * - `object LocalPageEstimateMetrics : PageEstimateMetrics`：`MAX_ENTRIES = 200`，
 *   `ArrayDeque<TimedPageEstimateMetric>`，`record` 满了先 `removeFirst`，
 *   `size()` / `export()` / `clear()` 全部 `@Synchronized`
 * - `private data class TimedPageEstimateMetric(recordedAt, metric)`
 * - `private fun PageEstimateMetric.details(): String` 两分支字段拼装
 *
 * 上游注释原文：「仅在当前进程内保留最近的诊断记录，供用户主动导出；不落盘、不上传。」
 * 本地照做：只在内存里，进程结束即丢，不写 preferences、不写文件。
 *
 * 平台差异（两处，都有实证）：
 *   ① 上游 `@Synchronized` 是 JVM 监视器；ArkTS 单线程事件循环下同一对象的方法不会并行进入，
 *      且这里只在主线程读写，故不加锁（加了也无对应物：ArkTS 没有 `synchronized` 关键字）。
 *   ② 上游 `metric.layoutSignature.toULong().toString(16)` 是 64 位无符号十六进制；
 *      ArkTS 的 number 是 double，超过 2^53 会失真。本地 `layoutSignature` 由排版键哈希得到，
 *      实际量级在 2^53 以内（见 `pages/ReaderPage.ets` 的 `getFullBookPaginationLayoutKey`），
 *      用 `toHex` 逐段转，超出安全整数时仍给近似值并在注释里标明。
 */

/** 上游 `PageEstimateCalibration`（`PageEstimateCalibrationStore.kt:9-30`）的只读快照。 */
export interface PageEstimateCalibration {
  /** 段落断行的实际损耗系数；未拟合时恒 1。 */
  slope: number;
  /** 标题、章末留白与取整偏置；未拟合时恒 0。 */
  intercept: number;
  /** 已累积的校正样本数。 */
  sampleCount: number;
  /** 是否已完成拟合。上游用显式标记而不是由 sampleCount 推导。 */
  fitted: boolean;
}

/** 未拟合的冷启动值：`slope=1, intercept=0, sampleCount=0, fitted=false`。 */
export function pageEstimateCalibrationDefault(): PageEstimateCalibration {
  return { slope: 1, intercept: 0, sampleCount: 0, fitted: false };
}

/** 上游 `PageEstimateMetric` 两分支的判别值。 */
export type PageEstimateMetricKind = 'EstimateCompleted' | 'ChapterCorrected';

/**
 * 上游 `PageEstimateMetric.EstimateCompleted`：一次全书估算完成的汇总。
 */
export interface PageEstimateCompleted {
  kind: 'EstimateCompleted';
  generation: number;
  layoutSignature: number;
  calibration: PageEstimateCalibration;
  chapterCount: number;
  knownLengthCount: number;
  totalPages: number;
  durationMillis: number;
}

/**
 * 上游 `PageEstimateMetric.ChapterCorrected`：某章被真实页数校正。
 */
export interface PageEstimateChapterCorrected {
  kind: 'ChapterCorrected';
  generation: number;
  layoutSignature: number;
  chapterId: string;
  chapterIndex: number;
  contentLength: number;
  /** 未校准的连续估算值，也就是最小二乘的 x。 */
  rawEstimate: number;
  estimatedPages: number;
  realPages: number;
  absoluteError: number;
  relativeError: number;
  calibrationBefore: PageEstimateCalibration;
  calibrationAfter: PageEstimateCalibration;
}

/** 上游 `PageEstimateMetric`（两支判别联合）。 */
export type PageEstimateMetric = PageEstimateCompleted | PageEstimateChapterCorrected;

/** 上游 `EstimateCompleted(...)`。 */
export function pageEstimateCompleted(
  generation: number,
  layoutSignature: number,
  calibration: PageEstimateCalibration,
  chapterCount: number,
  knownLengthCount: number,
  totalPages: number,
  durationMillis: number
): PageEstimateCompleted {
  return {
    kind: 'EstimateCompleted',
    generation: generation,
    layoutSignature: layoutSignature,
    calibration: calibration,
    chapterCount: chapterCount,
    knownLengthCount: knownLengthCount,
    totalPages: totalPages,
    durationMillis: durationMillis
  };
}

/** 上游 `ChapterCorrected(...)`。 */
export function pageEstimateChapterCorrected(
  generation: number,
  layoutSignature: number,
  chapterId: string,
  chapterIndex: number,
  contentLength: number,
  rawEstimate: number,
  estimatedPages: number,
  realPages: number,
  absoluteError: number,
  relativeError: number,
  calibrationBefore: PageEstimateCalibration,
  calibrationAfter: PageEstimateCalibration
): PageEstimateChapterCorrected {
  return {
    kind: 'ChapterCorrected',
    generation: generation,
    layoutSignature: layoutSignature,
    chapterId: chapterId,
    chapterIndex: chapterIndex,
    contentLength: contentLength,
    rawEstimate: rawEstimate,
    estimatedPages: estimatedPages,
    realPages: realPages,
    absoluteError: absoluteError,
    relativeError: relativeError,
    calibrationBefore: calibrationBefore,
    calibrationAfter: calibrationAfter
  };
}

/** 上游 `TimedPageEstimateMetric`。 */
interface TimedPageEstimateMetric {
  recordedAt: number;
  metric: PageEstimateMetric;
}

/** 上游 `MAX_ENTRIES = 200`。 */
const MAX_ENTRIES: number = 200;

/**
 * 64 位无符号十六进制。
 *
 * 上游 `toULong().toString(16)`。ArkTS 没有 64 位整数类型，number 在 2^53 内精确；
 * 本仓 `layoutSignature` 是排版键的 32 位哈希组合（见 `getFullBookPaginationLayoutKey`），
 * 落在安全整数内，所以逐位转即可。超出安全整数时按 double 近似转换，不抛错——
 * 诊断导出不该因为一个极端签名而失败。
 */
function toHexUnsigned(value: number): string {
  if (!Number.isFinite(value)) {
    return '0';
  }
  const truncated = Math.trunc(value);
  if (truncated === 0) {
    return '0';
  }
  if (truncated < 0) {
    // 上游 toULong() 把负数按补码解释成极大正数；本地没有 64 位整数，
    // 用 `2^64 + value` 的近似表达（double 精度内）。诊断用途足够。
    const asUnsigned = 18446744073709551616 + truncated;
    return Math.trunc(asUnsigned).toString(16);
  }
  return truncated.toString(16);
}

/** 上游 `PageEstimateMetric.details()` 的 `EstimateCompleted` 分支。 */
function estimateCompletedDetails(metric: PageEstimateCompleted): string {
  const parts: string[] = [];
  parts.push(`chapters=${metric.chapterCount}`);
  parts.push(`knownLengths=${metric.knownLengthCount}`);
  parts.push(`totalPages=${metric.totalPages}`);
  parts.push(`durationMs=${metric.durationMillis}`);
  parts.push(`slope=${metric.calibration.slope}`);
  parts.push(`intercept=${metric.calibration.intercept}`);
  parts.push(`samples=${metric.calibration.sampleCount}`);
  parts.push(`fitted=${metric.calibration.fitted}`);
  return parts.join(',');
}

/** 上游 `PageEstimateMetric.details()` 的 `ChapterCorrected` 分支。 */
function chapterCorrectedDetails(metric: PageEstimateChapterCorrected): string {
  const parts: string[] = [];
  parts.push(`chapterIndex=${metric.chapterIndex}`);
  parts.push(`contentLength=${metric.contentLength}`);
  parts.push(`rawEstimate=${metric.rawEstimate}`);
  parts.push(`estimatedPages=${metric.estimatedPages}`);
  parts.push(`realPages=${metric.realPages}`);
  parts.push(`absoluteError=${metric.absoluteError}`);
  parts.push(`relativeError=${metric.relativeError}`);
  parts.push(`slopeBefore=${metric.calibrationBefore.slope}`);
  parts.push(`slopeAfter=${metric.calibrationAfter.slope}`);
  parts.push(`samplesAfter=${metric.calibrationAfter.sampleCount}`);
  return parts.join(',');
}

/** 上游 `PageEstimateMetric.details()`。 */
function metricDetails(metric: PageEstimateMetric): string {
  return metric.kind === 'EstimateCompleted'
    ? estimateCompletedDetails(metric)
    : chapterCorrectedDetails(metric);
}

/**
 * 上游 `object LocalPageEstimateMetrics`。
 *
 * 静态类而不是实例：上游是 Kotlin `object`（进程级单例），本地用静态成员等价表达，
 * 调用方 `LocalPageEstimateMetrics.record(...)` / `.size()` / `.export()` 与上游同名。
 */
export class LocalPageEstimateMetrics {
  /** 上游 `ArrayDeque<TimedPageEstimateMetric>`。用数组表达，满了 `shift()` 丢最旧。 */
  private static entries: TimedPageEstimateMetric[] = [];

  /** 上游 `record(metric)`：满了先丢最旧，再追加。 */
  static record(metric: PageEstimateMetric): void {
    if (LocalPageEstimateMetrics.entries.length >= MAX_ENTRIES) {
      LocalPageEstimateMetrics.entries.shift();
    }
    LocalPageEstimateMetrics.entries.push({
      recordedAt: Date.now(),
      metric: metric
    });
  }

  /** 上游 `size()`：当前累计条数。 */
  static size(): number {
    return LocalPageEstimateMetrics.entries.length;
  }

  /**
   * 上游 `export()`：制表符分隔的诊断文本。
   *
   * 表头列数与数据行列数不一致是**上游原样**：表头
   * `time / type / generation / estimator / layoutSignature / details` 六列，
   * 数据行只写 `recordedAt / type / generation / layoutSignature / details` 五列
   * （`PageEstimateMetrics.kt:80-90` 没有写 estimator）。这里 1:1 复制，不擅自补齐——
   * 补齐会让导出的文本与上游逐字节不同，失去对照价值。
   */
  static export(): string {
    const lines: string[] = [];
    lines.push('Legado whole-book page diagnostics');
    lines.push(`localOnly=true\tentryCount=${LocalPageEstimateMetrics.entries.length}`);
    lines.push('time\ttype\tgeneration\testimator\tlayoutSignature\tdetails');
    for (let index = 0; index < LocalPageEstimateMetrics.entries.length; index++) {
      const entry = LocalPageEstimateMetrics.entries[index];
      if (entry === undefined) {
        continue;
      }
      const metric = entry.metric;
      const type = metric.kind === 'EstimateCompleted' ? 'estimate' : 'correction';
      lines.push(`${entry.recordedAt}\t${type}\t${metric.generation}\t` +
        `${toHexUnsigned(metric.layoutSignature)}\t${metricDetails(metric)}`);
    }
    // 上游 `buildString` 末尾每个 appendLine 都带换行，最后一行也有；本地 join 后补一个。
    return lines.join('\n') + '\n';
  }

  /** 上游 `internal fun clear()`：清空（目前只给测试与「重置诊断」用）。 */
  static clear(): void {
    LocalPageEstimateMetrics.entries = [];
  }
}
