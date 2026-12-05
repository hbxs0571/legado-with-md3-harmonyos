import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 批2（仓储 DI 化）回归护栏：确认 `appContainer()` 装配出的仓储能真的读到库。
 *
 * 为什么单独加这一组：DI 化把 78 个仓储从静态方法改成实例 + 构造注入，
 * 一旦某个依赖没接上或构造参数错位，编译能过、界面却是空列表。
 * 这里直接打数据层，不经 UI。
 */
async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

export default function appContainerSmokeTest() {
  describe('AppContainer 装配冒烟', () => {
    let context: Context | undefined = undefined;

    beforeAll(async () => {
      context = await resolveContext();
    });

    it('容器能取到仓储实例且同一个 getter 返回同一份', 0, () => {
      const a = appContainer().book;
      const b = appContainer().book;
      expect(a === b).assertTrue();
      expect(a !== undefined).assertTrue();
    });

    it('容器按拓扑序装配，依赖仓储可访问', 0, () => {
      // readerBookmark 依赖 book；两者都要能取到
      expect(appContainer().readerBookmark !== undefined).assertTrue();
      expect(appContainer().book !== undefined).assertTrue();
      // 31 个依赖的 BackupRepository 也要能构造出来（最容易因漏接参数而炸）
      expect(appContainer().backup !== undefined).assertTrue();
    });

    it('书签仓储能读到库里的行（不经 UI）', 0, async () => {
      const ctx = context as Context;
      // 不依赖设备上恰好有数据：先经仓储写入一条，再读回。空库设备上也能跑。
      let bookmarks = await appContainer().readerBookmark.load(ctx);
      if (bookmarks.length === 0) {
        await appContainer().readerBookmark.save(ctx, [{
          id: 'smoke-bookmark',
          bookId: 'smoke-book',
          bookName: '装配冒烟书签',
          bookAuthor: '冒烟',
          bookUrl: 'smoke://book',
          chapterIndex: 0,
          chapterName: '第一章',
          chapterPosition: 0,
          bookText: '冒烟正文',
          content: '冒烟备注',
          createdAt: Date.now()
        }]);
        bookmarks = await appContainer().readerBookmark.load(ctx);
      }
      console.info(`[B2-SMOKE] 书签行数=${bookmarks.length}`);
      expect(bookmarks.length > 0).assertTrue();
      const first = bookmarks[0];
      expect(first.bookName.length > 0).assertTrue();
      expect(first.bookId.length > 0).assertTrue();
    });

    it('书目仓储能读到书架（不经 UI）', 0, async () => {
      const ctx = context as Context;
      // 同上：空库先经仓储写一本本地书（contentPath 指向占位路径，满足落库条件），再读回。
      let books = await appContainer().book.loadImportedBooks(ctx);
      if (books.length === 0) {
        await appContainer().book.saveImportedBooks(ctx, [{
          id: 'smoke-book',
          title: '装配冒烟书',
          author: '冒烟',
          category: '',
          lastChapter: '',
          progress: 0,
          contentPath: `${ctx.filesDir}/smoke.txt`,
          isLocal: true,
          bookType: 'text',
          type: 8
        }]);
        books = await appContainer().book.loadImportedBooks(ctx);
      }
      console.info(`[B2-SMOKE] 书架行数=${books.length}`);
      expect(books.length > 0).assertTrue();
    });

    it('重置容器后能重新装配', 0, () => {
      const before = appContainer();
      before.clearInstances();
      const after = appContainer();
      expect(after !== undefined).assertTrue();
      expect(after.book !== undefined).assertTrue();
    });
  });
}
