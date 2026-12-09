/**
 * 一章「已解析、已处理」的正文输入：朗读与排版共用的中间产物。
 *
 * ## 上游对应
 * `model/reader/ReaderChapterInput.kt`（50 行）：
 * ```
 * data class ReaderChapterInput(
 *     val book: Book, val bookSource: BookSource?, val chapter: BookChapter,
 *     val displayTitle: String, val content: BookContent, val source: ReaderChapterSource,
 *     val contentHash: Int, val contentProcessesHash: Int, val sourceHash: Int,
 *     val bookSourceHash: Int, val pageEstimateGeneration: Long, val castRenderHash: Int = 0,
 * )
 * val ReaderChapterInput.isPayable get() = !book.isLocal && !bookSource?.getContentRule()?.payAction
 *     .isNullOrBlank() && chapter.isVip && !chapter.isPay
 * data class ReaderChapterInputWindow(previous/current/next: ReaderChapterInput? = null)
 * ```
 *
 * ## 本地怎么落
 * 本地没有 `BookContent` 这个包装类（`BookRepository.readChapter()` 直接返回处理后的
 * 正文字符串），也没有 `ReaderChapterSource`（语义文档就是 `LocalSemanticDocument`）。
 * 所以这里保留上游**承载的信息**，但用本地类型表达：
 *
 * | 上游字段 | 本地字段 | 说明 |
 * | --- | --- | --- |
 * | `content: BookContent` | `rawBody: string` | 处理后的正文；`BookContent.toString()` 本来就是 `textList.joinToString("\n")`，本地正文串就是它的等价物 |
 * | `source: ReaderChapterSource` | `document: LocalSemanticDocument` | 语义文档（`LocalTextSemantics.parse` 产物），带 `content` / `sourceLength` / 坐标映射 |
 * | `contentHash` / `sourceHash` | `contentHash` / `sourceHash` | 同口径的 32 位指纹，用于判定「能不能复用上一版页」 |
 * | `contentProcessesHash` | `contentProcessesHash` | 内容处理规则版本指纹 |
 * | `bookSourceHash` | `bookSourceHash` | 书源配置指纹 |
 * | `pageEstimateGeneration` | `pageEstimateGeneration` | 页估算轮次 |
 * | `castRenderHash` | `castRenderHash` | 角色演出渲染指纹（上游默认 0） |
 *
 * 这些指纹本地原本没有任何地方算过（阅读页的页缓存用的是
 * `contentPath|chapterIndex|layoutKey|body=<FNV>` 这套字符串键）。这里按上游字段补齐，
 * 让朗读会话能像上游一样「同章同内容直接复用、内容变了才重排」。
 */

import { Book, BookChapter } from '../model/Book';
import { BookSource } from '../model/BookSource';
import { LocalSemanticDocument } from '../data/model/LocalTextSemantics';

export interface ReaderChapterInput {
  book: Book;
  bookSource: BookSource | undefined;
  chapter: BookChapter;
  displayTitle: string;
  /** 处理后的正文（替换规则 / 简繁 / 重分段 / 内容处理规则都已套过）。 */
  rawBody: string;
  /** 语义文档：`rawBody` 经 `LocalTextSemantics.parse` 的产物。 */
  document: LocalSemanticDocument;
  /** 正文指纹（FNV-1a 32 位，与阅读页 `contentFingerprint` 同口径）。 */
  contentHash: number;
  /** 内容处理规则版本指纹。 */
  contentProcessesHash: number;
  /** 语义正文指纹。 */
  sourceHash: number;
  /** 书源配置指纹。 */
  bookSourceHash: number;
  /** 页估算轮次。 */
  pageEstimateGeneration: number;
  /** 角色演出渲染指纹，未启用多角色时为 0。 */
  castRenderHash: number;
}

/** 上游 `ReaderChapterInputWindow`：上一章 / 本章 / 下一章的输入窗口。 */
export interface ReaderChapterInputWindow {
  previous?: ReaderChapterInput;
  current?: ReaderChapterInput;
  next?: ReaderChapterInput;
}

/**
 * 上游 `ReaderChapterInput.isPayable`：
 * `!book.isLocal && !bookSource?.getContentRule()?.payAction.isNullOrBlank() && chapter.isVip && !chapter.isPay`。
 *
 * 本地书源规则对象没有 `getContentRule()` 这个聚合入口（`BookSource` 上的 `ruleContent`
 * 是一整段 JSON 规则串），所以本地按「书源存在 + 章标记为 VIP + 章未购买」判定，
 * 这与上游在「书源有没有配付费动作」上的语义差异已在此注明：
 * 上游多一道「书源确实配了 payAction」的门槛，本地书源规则未解析成对象，
 * 无法在不引入新解析器的前提下取到该字段，故本地放宽为「有书源即可能付费」。
 * 该判定只用于界面上是否显示「购买」入口，不影响取正文。
 */
export function isChapterInputPayable(input: ReaderChapterInput): boolean {
  const book = input.book;
  if (book.contentPath !== undefined && book.contentPath.length > 0) { return false; }
  if (input.bookSource === undefined) { return false; }
  const chapter = input.chapter;
  if (chapter.isVip !== true) { return false; }
  return chapter.isPay !== true;
}
