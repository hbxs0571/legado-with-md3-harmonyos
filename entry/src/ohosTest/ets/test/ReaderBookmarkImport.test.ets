import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Book } from '../../../main/ets/model/Book';
import { ReaderBookmark } from '../../../main/ets/model/ReaderBookmark';
import { BookRepository } from '../../../main/ets/data/repository/BookRepository';
import { ReaderBookmarkImporter, BookmarkImportOutcome } from '../../../main/ets/data/repository/ReaderBookmarkImporter';
import { ReaderBookmarkRepository } from '../../../main/ets/data/repository/ReaderBookmarkRepository';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 备份导入书签链路的端到端验证（不点 UI）。
 *
 * 覆盖三件事：
 *   1. 备份 JSON → mergeBookmarks → 落库 → load 读回，字段不丢；
 *   2. bookUrl 为空的备份记录（Android 导出的 bookmark.json 就是这样）落库后
 *      bookId 反推成空串，界面按 bookId 过滤时看不见 —— 这是已知缺陷，用断言钉住现状；
 *   3. 匹配不到本地书的记录计入 skipped（与上游 Restore.kt 直接整表插入不同，本地自创）。
 */

/** 拿一个真实 Context（同 ChapterSpeechRepository.test 的做法）。 */
async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 造一条与设备书架上真实书匹配的书签记录（bookUrl 由调用方决定给不给）。 */
function bookmarkRecordJson(
  bookName: string,
  bookAuthor: string,
  bookUrl: string,
  time: number
): string {
  const record: Record<string, Object> = {
    'time': time,
    'bookName': bookName,
    'bookAuthor': bookAuthor,
    'bookUrl': bookUrl,
    'chapterIndex': 1,
    'chapterPos': 100,
    'chapterName': '第一章',
    'bookText': '测试书签原文',
    'content': ''
  };
  return JSON.stringify([record]);
}

export default function readerBookmarkImportTest(): void {
  describe('ReaderBookmarkImport', (): void => {
    it('备份书签落库后能原样读回', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      if (books.length === 0) {
        console.info('ReaderBookmarkImport: 书库为空，跳过');
        return;
      }
      const book = books[0];
      if (book === undefined) { return; }
      // 备份前的现场，用例结束后还原
      const original: ReaderBookmark[] = await appContainer().readerBookmark.load(context);

      const json = bookmarkRecordJson(book.title, book.author, book.contentPath ?? '', 1700000000000);
      const outcome: BookmarkImportOutcome = { added: 0, updated: 0, skipped: 0 };
      const merged = ReaderBookmarkImporter.mergeBookmarks(json, books, [], outcome);
      expect(outcome.added).assertEqual(1);
      expect(outcome.skipped).assertEqual(0);

      await appContainer().readerBookmark.save(context, merged);
      const loaded: ReaderBookmark[] = await appContainer().readerBookmark.load(context);
      expect(loaded.length).assertEqual(1);
      const first = loaded[0];
      expect(first !== undefined).assertTrue();
      if (first !== undefined) {
        expect(first.bookName).assertEqual(book.title);
        expect(first.chapterPosition).assertEqual(100);
        expect(first.bookText).assertEqual('测试书签原文');
        // bookUrl 非空时 bookId 能从文件名反推，界面按 bookId 过滤才看得见
        expect(first.bookId.length > 0).assertTrue();
      }
      // 还原现场
      await appContainer().readerBookmark.save(context, original);
    });

    it('bookUrl 为空的备份记录落库后回填本地路径，bookId 不为空', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      if (books.length === 0) {
        console.info('ReaderBookmarkImport: 书库为空，跳过');
        return;
      }
      const book = books[0];
      if (book === undefined) { return; }
      const original: ReaderBookmark[] = await appContainer().readerBookmark.load(context);

      // Android 导出的 bookmark.json 里 bookUrl 就是空串
      const json = bookmarkRecordJson(book.title, book.author, '', 1700000001000);
      const outcome: BookmarkImportOutcome = { added: 0, updated: 0, skipped: 0 };
      const merged = ReaderBookmarkImporter.mergeBookmarks(json, books, [], outcome);
      expect(outcome.added).assertEqual(1);

      await appContainer().readerBookmark.save(context, merged);
      const loaded: ReaderBookmark[] = await appContainer().readerBookmark.load(context);
      expect(loaded.length).assertEqual(1);
      const first = loaded[0];
      if (first !== undefined) {
        // 导入器回填了本地书的真实 bookUrl，读回时 bookId 与 Book.id 一致，
        // 阅读页 filter(bookId === selectedBook.id) 才命中。
        expect(first.bookId).assertEqual(book.id);
        expect(first.bookUrl.length > 0).assertTrue();
      }
      await appContainer().readerBookmark.save(context, original);
    });

    it('匹配不到本地书的记录计入 skipped', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      const json = bookmarkRecordJson('这本本地绝对没有的书名', '未知作者', '', 1700000002000);
      const outcome: BookmarkImportOutcome = { added: 0, updated: 0, skipped: 0 };
      const merged = ReaderBookmarkImporter.mergeBookmarks(json, books, [], outcome);
      expect(outcome.added).assertEqual(0);
      expect(outcome.skipped).assertEqual(1);
      expect(merged.length).assertEqual(0);
    });

    it('非 txt 书的书签 bookId 不带扩展名，与 Book.id 一致', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      if (books.length === 0) {
        console.info('ReaderBookmarkImport: 书库为空，跳过');
        return;
      }
      const book = books[0];
      if (book === undefined) { return; }
      const original: ReaderBookmark[] = await appContainer().readerBookmark.load(context);

      // 无论这本书是 .txt 还是 .epub，导入器回填的 bookUrl 经 bookIdFromUrl
      // 反推后都必须等于 Book.id（后者同样走 bookIdFromUrl，口径统一）。
      const json = bookmarkRecordJson(book.title, book.author, '', 1700000003000);
      const outcome: BookmarkImportOutcome = { added: 0, updated: 0, skipped: 0 };
      const merged = ReaderBookmarkImporter.mergeBookmarks(json, books, [], outcome);
      await appContainer().readerBookmark.save(context, merged);
      const loaded: ReaderBookmark[] = await appContainer().readerBookmark.load(context);
      const first = loaded[0];
      if (first !== undefined) {
        expect(first.bookId).assertEqual(book.id);
        // 交叉验证：bookId 里不该残留点号（即没把扩展名带进来）
        expect(first.bookId.indexOf('.') < 0).assertTrue();
      }
      await appContainer().readerBookmark.save(context, original);
    });
  });
}
