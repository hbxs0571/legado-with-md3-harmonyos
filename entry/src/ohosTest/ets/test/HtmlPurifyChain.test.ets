import { describe, it, expect } from '@ohos/hypium';
import { WebBookService } from '../../../main/ets/bookSource/WebBookService';
import { BookSource, ContentRule } from '@legado/sourceengine';

/**
 * HTML 净化链的真实链路用例（`WebBookService.getContent` 全链路）。
 *
 * `HtmlPurify.test.ets` 验的是纯函数；这里验的是**接上网之后**：
 * `SourceHttp` → 引擎 `AnalyzeUrl.fetch` → `getStringList` → `purifyContent`。
 * 起因是真机截图里 `从龙筋虎骨开始破限成圣` 的正文把 `<div id="content">&nbsp;` 原样渲染。
 *
 * 站点 `tmp/purify-test-server.py`（127.0.0.1:18090）的章节页故意放四类标记：
 * ① `<div id="content">` + `&nbsp;` ② 内联样式 `<span style>`
 * ③ 相对路径 `<img src>` 与 `data-src` 懒加载 ④ `<usehtml>` 富文本块。
 *
 * 服务器没起时这几条会失败而不是跳过 —— 静默跳过会让「净化没生效」看起来像「用例没跑」。
 */

/** 本地验证站点地址（`tmp/purify-test-server.py`）。 */
const BASE: string = 'http://127.0.0.1:18090';
const CHAPTER_URL: string = BASE + '/book/ch1.html';

/** 构造一个只够跑 getContent 的最小书源。 */
function buildSource(): BookSource {
  const source: BookSource = new BookSource();
  source.bookSourceUrl = BASE;
  source.bookSourceName = '净化验证源';
  source.bookSourceType = 0;
  source.enabled = true;
  source.enabledCookieJar = false;
  // ContentRule 是 class（有 10 个字段的默认值），必须 new 出来再赋值，
  // 直接写字面量会触发 arkts-no-untyped-obj-literals。
  const contentRule: ContentRule = new ContentRule();
  contentRule.content = 'id.content@html';
  source.contentRule = contentRule;
  return source;
}

export default function htmlPurifyChainTest(): void {
  describe('HtmlPurifyChain', () => {
    /**
     * 真机那条缺陷的完整复现：章节页返回 `<div id="content">&nbsp;` + 带样式的段落，
     * 走完 getContent 之后正文里不能再有任何 HTML 标签。
     */
    it('getContent_stripsAllTags', 0, async () => {
      const raw: string = await WebBookService.getContent(buildSource(), CHAPTER_URL);
      expect(raw.length > 0).assertTrue();
      // 正文里合法的 `<` 只有两类来源：① `&lt;...&gt;` 反转义出来的文字
      // ② `<usehtml>` 富文本块里的样式标签。把它们剥掉之后，不该再有任何尖括号。
      const stripped: string = raw
        .replace(/<usehtml>[\s\S]*?<\/usehtml>/g, '')
        .replace(/<img src="[^"]*">/g, '')
        .replace('<不是标签>', '');
      expect(stripped.indexOf('<')).assertEqual(-1);
      expect(stripped.indexOf('>')).assertEqual(-1);
      // 文字内容必须都在。
      expect(raw.indexOf('第一段正文') >= 0).assertTrue();
      expect(raw.indexOf('红色内联样式') >= 0).assertTrue();
      expect(raw.indexOf('最后一段收尾') >= 0).assertTrue();
      // 实体必须被解掉。
      expect(raw.indexOf('&nbsp;')).assertEqual(-1);
      expect(raw.indexOf('&lt;') < 0).assertTrue();
      expect(raw.indexOf('<不是标签>') >= 0).assertTrue();
    });

    /** 图片必须保留并绝对化成站点地址（相对路径 `img/a.png` → `/book/img/a.png`）。 */
    it('getContent_absolutizesImages', 0, async () => {
      const raw: string = await WebBookService.getContent(buildSource(), CHAPTER_URL);
      expect(raw.indexOf('<img src="' + BASE + '/book/img/a.png">') >= 0).assertTrue();
      // data-src 懒加载那张也要取到。
      expect(raw.indexOf('<img src="' + BASE + '/book/img/b.png">') >= 0).assertTrue();
      // 原标签上的 onclick / width 不能残留。
      expect(raw.indexOf('onclick')).assertEqual(-1);
      expect(raw.indexOf('width=')).assertEqual(-1);
    });

    /** `<usehtml>` 富文本块默认（adaptSpecialStyle 开）必须原样穿过净化。 */
    it('getContent_preservesUseHtml', 0, async () => {
      const raw: string = await WebBookService.getContent(buildSource(), CHAPTER_URL);
      expect(raw.indexOf('<usehtml>') >= 0).assertTrue();
      // 块内样式标签必须原样穿过（formatKeepImg 会删掉除 img 外的所有标签，
      // 靠 usehtml 占位保护绕开）。
      expect(raw.indexOf('<b>加粗</b>') >= 0).assertTrue();
      expect(raw.indexOf('<h2>二级标题</h2>') >= 0).assertTrue();
      // 占位符（上游原文 `{usehtml_<n>}`）不能漏进最终正文。
      expect(raw.indexOf('{usehtml_')).assertEqual(-1);
    });
  });
}
