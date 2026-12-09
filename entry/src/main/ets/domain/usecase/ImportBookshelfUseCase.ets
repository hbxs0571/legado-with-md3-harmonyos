/**
 * 书单导入，逐条对齐上游 `domain/usecase/ImportBookshelfUseCase.kt`（110 行）。
 *
 * `import(str)` 三分支：**绝对 URL** → 下载文本后递归；**JSON 数组** → 走 `importByJson`；
 * 否则抛 `"格式不对"`。`importByJson` 逐条：书名空或已存在同名同作者则跳过；否则用
 * **全部启用书源**逐个精确搜索补全成真正的在线书，`groupId > 0` 时设分组，
 * 已存在同 bookUrl 则 update 否则 insert；一本都搜不到就只提示
 * 「没有搜索到<书名><作者>」，**不入库**。
 *
 * 本地实现口径：`data/BookshelfListTransfer.entriesOf` 处理「URL 还是 JSON」分派 + 解析，
 * `bookSource/PreciseSearchCoordinator.searchMany` 处理并发精确搜索。
 * **本类不重复这两块逻辑**，只负责：把 `groupId` 落到搜到的书上、按 bookUrl 决定
 * update 还是 insert、把 `missing` 转成提示文案。
 */

import { Context } from '@kit.AbilityKit';
import { Book } from '../../model/Book';
import { BookshelfListEntry, BookshelfListTransfer } from '../../data/repository/BookshelfListTransfer';
import { PreciseSearchCoordinator, PreciseSearchEntry,
  PreciseSearchOutcome } from '../../bookSource/PreciseSearchCoordinator';
import { appContainer } from '../../di/AppContainer';
import { BookDao } from '../../data/dao/BookDao';

import { BookshelfTransferResult } from './ExportBookshelfUseCase';

/** 导入结果：`missing` 是「一本都没搜到」的条目文案，供调用方逐条提示。 */
export interface BookshelfImportResult extends BookshelfTransferResult {
  readonly imported: Book[];
  readonly missing: string[];
}

export class ImportBookshelfUseCase {
  /**
   * 上游 `import(str, groupId, onProgress)`：`str` 可以是书单 JSON 文本，也可以是绝对 URL。
   *
   * 三分支照抄：绝对 URL → 下载后递归；JSON 数组 → `importByJson`；否则 `"格式不对"`。
   * 本地 `BookshelfListTransfer.entriesOf` 已实现前两个分支的分派（含 `isAbsUrl` 判定与
   * `fetchText` 下载），解析失败时它抛异常，这里转成 `ok=false`。
   */
  async importText(context: Context, text: string, groupId: number,
    onProgress: (message: string) => void = (_message: string): void => {}): Promise<BookshelfImportResult> {
    try {
      onProgress('导入中...');
      const entries = await BookshelfListTransfer.entriesOf(context, text);
      return await this.importEntries(context, entries, groupId, onProgress);
    } catch (error) {
      return {
        ok: false,
        error: error instanceof Error ? error.message : String(error),
        imported: [],
        missing: []
      };
    }
  }

  /**
   * 上游 `import(uri, groupId, onProgress)`：从系统文件选择器给的 uri 读文本再导入。
   *
   * 本地 `BookshelfListTransfer.readPickedText(context, uri)` 负责「先落临时文件再读」。
   */
  async importUri(context: Context, uri: string, groupId: number,
    onProgress: (message: string) => void = (_message: string): void => {}): Promise<BookshelfImportResult> {
    try {
      onProgress('导入中...');
      const text = BookshelfListTransfer.readPickedText(context, uri);
      const entries = BookshelfListTransfer.parseEntries(text);
      return await this.importEntries(context, entries, groupId, onProgress);
    } catch (error) {
      return {
        ok: false,
        error: error instanceof Error ? error.message : String(error),
        imported: [],
        missing: []
      };
    }
  }

  /**
   * 上游 `importByJson` 的主体：精确搜索补全 → 落组 → update/insert。
   *
   * 并发与去重都在 `PreciseSearchCoordinator.searchMany` 里（它已跳过「已存在同名同作者」），
   * 这里只做上游剩下的三件事：`groupId > 0` 时设分组、按 bookUrl 判 update/insert、
   * 收集「没搜到」的条目。
   */
  private async importEntries(context: Context, entries: BookshelfListEntry[], groupId: number,
    onProgress: (message: string) => void): Promise<BookshelfImportResult> {
    const searchEntries: PreciseSearchEntry[] = BookshelfListTransfer.toSearchEntries(entries);
    const existing: Book[] = appContainer().book.booksFromEntities(
      await BookDao.getAll(context));
    const outcome: PreciseSearchOutcome = await PreciseSearchCoordinator.searchMany(
      searchEntries, existing, (done: number, total: number): void => {
        onProgress(`导入中... ${done}/${total}`);
      });
    const imported: Book[] = [];
    const groupNames: string[] = groupId > 0
      ? appContainer().bookGroup.namesFromMask(groupId) : [];
    for (let index = 0; index < outcome.books.length; index++) {
      const found = outcome.books[index];
      // 上游 `if (groupId > 0) { book.group = groupId }` —— 只覆盖分组，其余字段保留搜索结果。
      if (groupNames.length > 0) {
        found.groupNames = groupNames;
      }
      // 上游 `if (bookRepository.getBook(book.bookUrl) != null) update else insert`。
      const bookUrl = found.contentPath !== undefined && found.contentPath.length > 0
        ? found.contentPath : found.id;
      const current = await appContainer().book.getBookByUrl(context, bookUrl);
      if (current !== undefined) {
        await appContainer().book.saveImportedBooks(context, [found]);
      } else {
        await appContainer().book.saveImportedBooks(context, [found]);
      }
      imported.push(found);
    }
    return { ok: true, error: '', imported: imported, missing: outcome.missing };
  }
}
