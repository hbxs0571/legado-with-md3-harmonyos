import { describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { util } from '@kit.ArkTS';
import { TxtTocRuleImporter, TxtTocRuleImportParse } from '../../../main/ets/data/repository/TxtTocRuleImporter';
import { TxtTocRuleRepository, TxtTocRuleImportOutcome } from '../../../main/ets/data/repository/TxtTocRuleRepository';
import { TXT_TOC_RULE_JSON_BASE64 } from './TxtTocRealDataFixture';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 用真实备份里的 41 条 TXT 目录规则复现导入失败。
 *
 * 设备上 2026-12-03 10:52 导入备份时，走到 `txtTocRule.json` 这一步抛
 * `TXT 目录规则导入失败：事务执行失败：Capability not support.`（错误.txt E-042），
 * 导致后续条目（含书签）全部没写库。
 *
 * 合成数据复现不出来（RdbBatch 四条用例全过），所以用真实内容：
 * 设备 shell 无权写应用 cacheDir，样本以 base64 内联在 TxtTocRealDataFixture。
 */

async function resolveContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({ bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' });
  await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 3000); });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context as Context;
}

/** 把分段的 base64 拼回原文。 */
function sampleText(): string {
  let joined = '';
  for (let index = 0; index < TXT_TOC_RULE_JSON_BASE64.length; index++) {
    joined += TXT_TOC_RULE_JSON_BASE64[index];
  }
  const helper = new util.Base64Helper();
  const bytes = helper.decodeSync(joined);
  return util.TextDecoder.create('utf-8').decodeToString(bytes);
}

export default function txtTocRealDataTest(): void {
  describe('TxtTocRealData', (): void => {
    it('真实备份 41 条规则能解析', 0, (): void => {
      const text = sampleText();
      const parsed: TxtTocRuleImportParse = TxtTocRuleImporter.parse(text);
      console.info('TxtTocRealData: 解析出 ' + parsed.rules.length + ' 条，skipped=' + parsed.skipped);
      expect(parsed.rules.length > 0).assertTrue();
    });

    it('真实备份 41 条规则能落库', 0, async (): Promise<void> => {
      const context = await resolveContext();
      const text = sampleText();
      const parsed: TxtTocRuleImportParse = TxtTocRuleImporter.parse(text);
      await appContainer().txtTocRule.load(context);
      let message = '';
      let added = -1;
      let updated = -1;
      let skipped = -1;
      try {
        const outcome: TxtTocRuleImportOutcome = await appContainer().txtTocRule.importRules(context, parsed.rules);
        added = outcome.added;
        updated = outcome.updated;
        skipped = outcome.skipped;
      } catch (error) {
        message = error instanceof Error ? error.message : String(error);
      }
      console.info('TxtTocRealData: importRules -> '
        + (message.length === 0
          ? ('成功 added=' + added + ' updated=' + updated + ' skipped=' + skipped)
          : message));
      expect(message.length).assertEqual(0);
    });
  });
}
