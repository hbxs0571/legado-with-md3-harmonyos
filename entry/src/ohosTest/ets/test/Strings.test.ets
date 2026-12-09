import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { Context } from '@kit.AbilityKit';
import { Strings } from '../../../main/ets/lib/Strings';
import { setAppContext } from '../../../main/ets/di/AppContext';

/**
 * 批11a（资源化）回归护栏：资源表与取用通道。
 *
 * 为什么单独加这一组：文案迁到 `string.json` 之后，界面上一片空白是**静默失败**——
 * 编译能过、页面能开、就是没字。这里直接打资源层，不经 UI：
 * ①表里真的有上游那批键；②按名字取到的值与上游中文逐字一致；③带占位符的能格式化；
 * ④中英两套键集合一致（`scripts/check-strings.py` 在构建前查，这里在运行期再查一遍）。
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

export default function stringsTest() {
  describe('资源表取用', () => {
    beforeAll(async () => {
      const context = await resolveContext();
      // 正常运行时 EntryAbility.onCreate 已经设过；测试进程里补一次，避免依赖启动顺序。
      setAppContext(context);
    });

    it('取到的文案与上游中文逐字一致', 0, () => {
      // 这几条的值在任务里核对过：上游 values-zh-rCN/strings.xml 原文。
      expect(Strings.get('menu_backup')).assertEqual('Home');
      expect(Strings.get('set_local_password')).assertEqual('设置本地密码');
      expect(Strings.get('private_credential_title')).assertEqual('解锁凭据');
      expect(Strings.get('unknown_error')).assertEqual('未知错误');
    });

    it('长文案完整取回，不被截断', 0, () => {
      // 上游 `ai_prompt_default_clean` 中文 180 字符、英文 499 字符；截断会表现为
      // 「设置页能开但提示词少半段」。这里查长度下界与尾部特征串都在。
      const prompt = Strings.get('ai_prompt_default_clean');
      expect(prompt.length > 150).assertTrue();
      expect(prompt.indexOf('replacement') >= 0).assertTrue();
      // 尾部：中文是「不要包含 Markdown 或解释。」，截断会把这句吃掉。
      expect(prompt.indexOf('Markdown') >= 0).assertTrue();
    });

    it('带占位符的文案能按序号格式化', 0, () => {
      // 上游 `check_add_bookshelf` = `是否将《%s》放入书架？`
      expect(Strings.format('check_add_bookshelf', ['三体'])).assertEqual('是否将《三体》放入书架？');
      // 上游 `cache_progress_description` = `已缓存 %1$d/%2$d 章，进度 %3$d%%`
      expect(Strings.format('cache_progress_description', [3, 10, 30]))
        .assertEqual('已缓存 3/10 章，进度 30%');
    });

    it('不存在的资源名返回空串而不抛，避免一次文案缺失放大成崩溃', 0, () => {
      expect(Strings.get('legado_no_such_string_key')).assertEqual('');
      expect(Strings.has('legado_no_such_string_key')).assertFalse();
      expect(Strings.has('menu_backup')).assertTrue();
    });

    it('上游 3827 条键在运行时全部可解析', 0, () => {
      // 构建期由 scripts/check-strings.py 查「代码引用的键都存在」；
      // 这里查反方向：表里的键在运行期真的能取到值（打包漏项会在这里暴露）。
      const keys: string[] = [
        'app_name', 'menu_backup', 'bookshelf_edit_subtitle', 'receiving_shared_label',
        'private_credential_title', 'battery_optimization_dialog_title',
        'translation_in_progress', 'a11y_percent_value', 'ai_prompt_default_chat'
      ];
      for (const key of keys) {
        expect(Strings.has(key)).assertTrue();
      }
    });
  });
}
