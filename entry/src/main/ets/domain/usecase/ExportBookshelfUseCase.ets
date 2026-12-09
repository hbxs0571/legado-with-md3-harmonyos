/**
 * 书单导出，逐条对齐上游 `domain/usecase/ExportBookshelfUseCase.kt`（79 行）。
 *
 * 三个方法，产物都是「书名 / 作者 / 简介」三字段的 JSON 数组（字段名逐字一致才能互通）：
 * `exportToUri` / `exportToFile` / `exportToJson`。
 * `intro` 取的是**完整书目**的 `getDisplayIntro()`（自定义简介优先，否则用 `intro`），
 * 所以三个方法都要按 bookUrl 回查一次整行 —— 不能直接拿列表项里那份可能被裁过的简介。
 *
 * 本地实现口径：`data/BookshelfListTransfer` 已按上游三字段格式实现，
 * 本类只做编排，不重复格式逻辑。
 */

import { Context } from '@kit.AbilityKit';
import { Book } from '../../model/Book';
import { BookshelfListTransfer } from '../../data/repository/BookshelfListTransfer';

/** 上游 `Result<Unit>` 的本地形状：`ok` 为 false 时 `error` 非空。 */
export interface BookshelfTransferResult {
  readonly ok: boolean;
  readonly error: string;
}

function okResult(): BookshelfTransferResult {
  return { ok: true, error: '' };
}

function failResult(error: string): BookshelfTransferResult {
  return { ok: false, error: error };
}

export class ExportBookshelfUseCase {
  /** 上游 `exportToUri(uri, items)` 的本地等价物：弹系统保存框。用户取消返回 ok=false。 */
  async exportToUri(context: Context, books: Book[]): Promise<BookshelfTransferResult> {
    try {
      const saved = await BookshelfListTransfer.exportList(context, books);
      return saved ? okResult() : failResult('用户取消保存');
    } catch (error) {
      return failResult(error instanceof Error ? error.message : String(error));
    }
  }

  /** 上游 `exportToFile(items)`：写到 `${filesDir}/books.json`，返回路径。 */
  async exportToFile(context: Context, books: Book[]): Promise<string | undefined> {
    return await BookshelfListTransfer.exportToFile(context, books);
  }

  /** 上游 `exportToJson(items)`：直接返回 JSON 字符串。 */
  exportToJson(books: Book[]): string {
    return BookshelfListTransfer.exportToJson(books);
  }
}
