/**
 * 用户划线/高亮笔记落库（上游 `domain/usecase/SaveMarkingUseCase.kt`，147 行）。
 *
 * 上游语义逐条对齐：
 * - 划线**不建书签**，删书签不碰划线 —— 两张表完全独立。
 * - 认「书名+作者」跨源关联（换源后笔记仍可见可管理）；`bookUrl` 只作源指纹（跳转校验用），
 *   渲染按当前源查。
 * - **同锚点（章节 + 章节内位置 + 归一化文本）已存在时原地更新**，保留 `id` 与 `createdAt`，
 *   只更新 `style` / `note` / 锚点 / 源指纹。删了重建会让「按 id 编辑」的入口失效。
 * - `book_marks` **无 kind 列**，样式（`TextProcessStyle`）即类型。
 * - `save()` 整段「查旧 → 更新/新增」**串行化**（上游 `saveMutex`）：快速双击保存会并发执行，
 *   各自查到「无旧标记」就会重复划线。本地用 Promise 链尾串行（ArkTS 无 Mutex）。
 * - `chapterName.ifBlank { existing.chapterName }`：更新时空章节名不覆盖旧值。
 */
import { BookMarkingGateway } from '../gateway/BookMarkingGateway';
import { BookMarking } from '../../data/entities/BookMarking';
import { BookContentProcessEngine } from '../../data/model/BookContentProcessEngine';
import { TextProcessAnchor, TextProcessStyle } from '../model/BookContentProcessModels';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import util from '@ohos.util';

export class SaveMarkingUseCase {

  private readonly gateway: BookMarkingGateway;
  /** 串行化「查旧 → 更新/新增」整段（上游 `private val saveMutex = Mutex()`）。 */
  private saveTail: Promise<void> = Promise.resolve();

  constructor(bookMarkingGateway: BookMarkingGateway) {
    this.gateway = bookMarkingGateway;
  }

  /**
   * 保存一条标记：同锚点已有则更新，否则新增。
   *
   * @param bookName 跨源关联键（与书签一致）
   * @param bookAuthor 跨源关联键
   * @param bookUrl 当前源（源指纹）。编辑旧源笔记时由调用方传原值以保留源
   * @param chapterPosition 章节内字符位置（与普通书签 chapterPos 同语义，排版坐标）
   * @param selectedText 选中的原文（会做归一化）
   * @param chapterName 章节标题（目录 Sheet 笔记页展示用）
   * @param note 用户备注
   */
  async save(bookName: string, bookAuthor: string, bookUrl: string, chapterIndex: number,
    chapterPosition: number, selectedText: string, style: TextProcessStyle,
    chapterName: string = '', note: string = '', contextBefore: string = '',
    contextAfter: string = ''): Promise<BookMarking> {
    // 串行化：把本次操作接到队尾，等前一次完成再执行（上游 `saveMutex.withLock`）。
    const previous: Promise<void> = this.saveTail;
    let release: () => void = () => {};
    this.saveTail = new Promise<void>((resolve: () => void) => {
      release = resolve;
    });
    await previous;
    try {
      return await this.saveLocked(bookName, bookAuthor, bookUrl, chapterIndex, chapterPosition,
        selectedText, style, chapterName, note, contextBefore, contextAfter);
    } finally {
      release();
    }
  }

  private async saveLocked(bookName: string, bookAuthor: string, bookUrl: string,
    chapterIndex: number, chapterPosition: number, selectedText: string,
    style: TextProcessStyle, chapterName: string, note: string, contextBefore: string,
    contextAfter: string): Promise<BookMarking> {
    const normalized: string = BookContentProcessEngine.normalizeProcessText(selectedText);
    if (normalized.trim().length === 0) {
      throw new Error('Selected text is empty');
    }
    const existing: BookMarking | undefined = await this.find(bookName, bookAuthor, chapterIndex,
      chapterPosition, normalized);
    const anchor: TextProcessAnchor = {
      chapterIndex: chapterIndex,
      chapterPosition: chapterPosition,
      selectedText: normalized,
      contextBefore: contextBefore,
      contextAfter: contextAfter,
      normalizedTextHash: md5Hex32(normalized)
    };
    const now: number = Date.now();
    if (existing !== undefined) {
      const updated: BookMarking = {
        id: existing.id,
        bookUrl: bookUrl,
        bookName: existing.bookName,
        bookAuthor: existing.bookAuthor,
        chapterIndex: existing.chapterIndex,
        anchorJson: JSON.stringify(anchor),
        styleJson: JSON.stringify(style),
        note: note,
        // 上游 `chapterName.ifBlank { existing.chapterName }`：空串不覆盖旧章节名。
        chapterName: chapterName.trim().length > 0 ? chapterName : existing.chapterName,
        enabled: true,
        createdAt: existing.createdAt,
        updatedAt: now
      };
      await this.gateway.upsert(updated);
      return updated;
    }
    const mark: BookMarking = {
      id: util.generateRandomUUID(false),
      bookUrl: bookUrl,
      bookName: bookName,
      bookAuthor: bookAuthor,
      chapterIndex: chapterIndex,
      anchorJson: JSON.stringify(anchor),
      styleJson: JSON.stringify(style),
      note: note,
      chapterName: chapterName,
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    await this.gateway.upsert(mark);
    return mark;
  }

  /**
   * 按锚点查找已有标记（供划线 Sheet 打开时预填样式与备注）。
   *
   * 上游先 `getByBook(bookName, bookAuthor, chapterIndex)` 再在内存里比
   * `chapterPosition` 与归一化后的 `selectedText` —— 因为锚点是 JSON 列，SQL 查不了。
   */
  async find(bookName: string, bookAuthor: string, chapterIndex: number, chapterPosition: number,
    selectedText: string): Promise<BookMarking | undefined> {
    const normalized: string = BookContentProcessEngine.normalizeProcessText(selectedText);
    const marks: BookMarking[] = await this.gateway.getByBook(bookName, bookAuthor, chapterIndex);
    for (const mark of marks) {
      const anchor: TextProcessAnchor | undefined = parseAnchor(mark.anchorJson);
      if (anchor !== undefined && anchor.chapterPosition === chapterPosition &&
        anchor.selectedText === normalized) {
        return mark;
      }
    }
    return undefined;
  }

  /** 按 id 取一条标记（编辑模式：从目录 Sheet 进入时用）。 */
  async findById(id: string): Promise<BookMarking | undefined> {
    return this.gateway.getById(id);
  }

  async delete(id: string): Promise<void> {
    await this.gateway.delete(id);
  }
}

/** 上游 `BookMarking.anchor()` = `GSON.fromJsonObject<TextProcessAnchor>(anchorJson).getOrNull()`。 */
function parseAnchor(anchorJson: string): TextProcessAnchor | undefined {
  try {
    return JSON.parse(anchorJson) as TextProcessAnchor;
  } catch (error) {
    return undefined;
  }
}
