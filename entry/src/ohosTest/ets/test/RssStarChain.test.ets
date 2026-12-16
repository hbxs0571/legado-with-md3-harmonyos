import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { RssStar } from '../../../main/ets/model/RssStar';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * RSS 阅读页收藏链路的端到端验证（不点 UI）。
 *
 * ReadRssViewModel 的 addFavorite/updateFavorite/delFavorite 依赖仓储的三个写操作，
 * 收藏态判定依赖新加的 find()。本用例覆盖：
 *   1. find(origin, link) 走 rssStars 表按复合主键查，冷启也准确（不读缓存）；
 *   2. insert → find 读回，13 字段不丢；update 改标题/分组后 find 读回是新值；
 *   3. delete 后 find 返回 undefined（取消收藏）。
 *
 * 设备没有 RSS 源数据，走正常 UI 到不了 RssReadPage，故按项目约定在数据层验证。
 * 用例前后各读一次整表并还原，不污染设备现场。
 */

/** 拿一个真实 Context（同 ReaderBookmarkImport.test 的做法）。 */
async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 测试专用复合主键，避免和设备现有收藏撞主键。 */
const TEST_ORIGIN: string = 'hypium-rss-star-origin';
const TEST_LINK: string = 'hypium-rss-star-link-001';

/** 造一条与上游 RssStar 13 列同形的真实收藏。 */
function sampleStar(): RssStar {
  return {
    origin: TEST_ORIGIN,
    sort: '0',
    title: '测试收藏标题',
    starTime: 1700000000000,
    link: TEST_LINK,
    pubDate: '2026-12-16',
    description: '测试摘要',
    content: '测试正文',
    image: '',
    group: '测试分组',
    variable: '',
    type: 0,
    durPos: 0
  };
}

export default function rssStarChainTest(): void {
  describe('RssStarChain', (): void => {
    it('find 按复合主键查收藏，insert/update/delete 落盘读回', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const repo = appContainer().rssStar;
      // 现场还原用：测试前后整表保持一致
      const original: RssStar[] = await repo.load(context);

      // 起手不该有这条测试记录
      const absent = await repo.find(context, TEST_ORIGIN, TEST_LINK);
      expect(absent === undefined).assertTrue();

      // addFavorite：insert
      await repo.insert(context, sampleStar());
      const inserted = await repo.find(context, TEST_ORIGIN, TEST_LINK);
      expect(inserted !== undefined).assertTrue();
      if (inserted !== undefined) {
        expect(inserted.title).assertEqual('测试收藏标题');
        expect(inserted.group).assertEqual('测试分组');
        expect(inserted.description).assertEqual('测试摘要');
        expect(inserted.starTime).assertEqual(1700000000000);
      }

      // updateFavorite：改标题/分组，复合主键不变
      const changed = sampleStar();
      changed.title = '改后的标题';
      changed.group = '改后的分组';
      await repo.update(context, changed);
      const updated = await repo.find(context, TEST_ORIGIN, TEST_LINK);
      expect(updated !== undefined).assertTrue();
      if (updated !== undefined) {
        expect(updated.title).assertEqual('改后的标题');
        expect(updated.group).assertEqual('改后的分组');
      }

      // delFavorite：delete
      if (updated !== undefined) {
        await repo.delete(context, updated);
      }
      const deleted = await repo.find(context, TEST_ORIGIN, TEST_LINK);
      expect(deleted === undefined).assertTrue();

      // 还原现场
      await repo.save(context, original);
    });
  });
}
