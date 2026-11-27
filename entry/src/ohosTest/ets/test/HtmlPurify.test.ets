import { describe, it, expect } from '@ohos/hypium';
import { formatKeepImg } from '../../../main/ets/lib/HtmlFormatter';
import { WebBookService } from '../../../main/ets/bookSource/WebBookService';

/**
 * HTML 净化链（对齐上游 `BookContent.analyzeContent` 的四步 + `HtmlFormatter.formatKeepImg`）。
 *
 * 这一层是纯函数，不需要 Context / 网络，所以直接对字符串断言。
 * 起因是真机截图里 `从龙筋虎骨开始破限成圣` 的正文把 `<div id="content">&nbsp;` 原样渲染成文字
 * —— 抓取侧 `WebBookService.getContent` 之前完全没有净化步骤。
 *
 * 覆盖四段：① `formatKeepImg` 的标签剥离 ② 三种图片取值分支与地址绝对化
 * ③ `purifyContent` 的实体反转义 ④ `purifyContent` 的 `<usehtml>` 占位保护。
 *
 * 断言用 `indexOf` 而不是整串相等：`format` 会按上游规则给每段加两个全角空格缩进，
 * 整串比对会把「缩进对不对」混进「净化对不对」，定位失败原因时反而更费劲。
 * ArkTS 不允许嵌套函数（arkts-no-nested-funcs），辅助函数一律放模块级。
 */

/** 章节页地址，用来验证相对路径绝对化。 */
const CHAPTER_URL: string = 'https://www.example.com/book/1/2.html';

export default function htmlPurifyTest(): void {
  describe('HtmlPurify', () => {
  /**
   * ① 标签剥离：正文里的 `<div id="content">`、`<p>`、`<span style>` 全部清掉，
   * 只剩文字与段首缩进 —— 这正是真机那条缺陷的直接修法。
   */
  it('formatKeepImg_stripsTagsKeepsText', 0, () => {
    const html: string =
      '<div id="content"><p>第一段</p><p>第二段<span style="color:red">带样式</span></p></div>';
    const result: string = formatKeepImg(html, CHAPTER_URL);
    expect(result.indexOf('<div')).assertEqual(-1);
    expect(result.indexOf('<p>')).assertEqual(-1);
    expect(result.indexOf('<span')).assertEqual(-1);
    expect(result.indexOf('第一段') >= 0).assertTrue();
    expect(result.indexOf('第二段带样式') >= 0).assertTrue();
  });

  /** ② 普通 `src`：保留 `<img>` 且地址按章节页绝对化，原标签上的多余属性一律丢掉。 */
  it('formatKeepImg_absolutizesPlainSrc', 0, () => {
    const result: string = formatKeepImg('<div><img src="pic/a.jpg" width="300"></div>', CHAPTER_URL);
    expect(result.indexOf('<img src="https://www.example.com/book/1/pic/a.jpg">') >= 0).assertTrue();
    expect(result.indexOf('width') >= 0).assertFalse();
    expect(result.indexOf('<div') >= 0).assertFalse();
  });

  /** ② 懒加载 `data-src`：只写 `data-src` 时也能取到地址并绝对化。 */
  it('formatKeepImg_readsDataSrc', 0, () => {
    const result: string = formatKeepImg('<img data-src="/img/b.png">', CHAPTER_URL);
    expect(result.indexOf('<img src="https://www.example.com/img/b.png">') >= 0).assertTrue();
  });

  /**
   * ② `{...}` 模板分支：书源把地址与请求参数一起塞进 `src`，逗号之后是参数。
   * 上游把逗号前当地址、逗号后原样拼回去（`AnalyzeUrl.paramPattern`）。
   */
  it('formatKeepImg_splitsTemplateParam', 0, () => {
    const html: string = '<img src=\'/img/c.png,{"headers":{"Referer":"https://a.com"}}\'>';
    const result: string = formatKeepImg(html, CHAPTER_URL);
    expect(result.indexOf('<img src="https://www.example.com/img/c.png,') >= 0).assertTrue();
    expect(result.indexOf('{"headers"') >= 0).assertTrue();
  });

  /** ② 已是绝对地址 / `data:` URI 原样保留，不能被二次拼接。 */
  it('formatKeepImg_keepsAbsoluteAndDataUri', 0, () => {
    const absolute: string = formatKeepImg('<img src="https://cdn.x.com/d.jpg">', CHAPTER_URL);
    expect(absolute.indexOf('<img src="https://cdn.x.com/d.jpg">') >= 0).assertTrue();
    const dataUri: string = formatKeepImg('<img src="data:image/png;base64,AAA">', CHAPTER_URL);
    expect(dataUri.indexOf('<img src="data:image/png;base64,AAA">') >= 0).assertTrue();
  });

  /** ② 没有图片时返回纯文字，不残留任何尖括号。 */
  it('formatKeepImg_noImageLeavesPlainText', 0, () => {
    const result: string = formatKeepImg('<div>只有文字</div>', CHAPTER_URL);
    expect(result.indexOf('<')).assertEqual(-1);
    expect(result.indexOf('只有文字') >= 0).assertTrue();
  });

  /**
   * ③ 实体反转义：`&nbsp;` 要变成空格而不是留下字面量 ——
   * 真机截图里那行 `<div id="content">&nbsp;` 的另一半缺陷就在这一步。
   */
  it('purifyContent_decodesEntities', 0, () => {
    const raw: string = '<div id="content">&nbsp;&nbsp;正文开头&lt;tag&gt;</div>';
    const result: string = WebBookService.purifyContent(raw, CHAPTER_URL);
    expect(result.indexOf('&nbsp;')).assertEqual(-1);
    expect(result.indexOf('&lt;') < 0).assertTrue();
    expect(result.indexOf('<tag>') >= 0).assertTrue();
    expect(result.indexOf('正文开头') >= 0).assertTrue();
  });

  /** ③ 完整四步：真机那条原文（`<div id="content">&nbsp;` + 正文）走完不再残留标签。 */
  it('purifyContent_removesContentDivWrapper', 0, () => {
    const raw: string = '<div id="content">&nbsp;<p>百圣伐天</p></div>';
    const result: string = WebBookService.purifyContent(raw, CHAPTER_URL);
    expect(result.indexOf('<div')).assertEqual(-1);
    expect(result.indexOf('<p>')).assertEqual(-1);
    expect(result.indexOf('百圣伐天') >= 0).assertTrue();
  });

  /**
   * ④ `<usehtml>` 占位保护：开启「适配书籍自带特殊样式」时（默认开），
   * 富文本块必须原样穿过第 ② 步的标签剥离，否则正文里的字体/颜色样式就没了。
   */
  it('purifyContent_preservesUseHtmlBlock', 0, () => {
    const raw: string = '前文<usehtml><p style="color:red">红色</p></usehtml>后文';
    const result: string = WebBookService.purifyContent(raw, CHAPTER_URL);
    expect(result.indexOf('<usehtml>') >= 0).assertTrue();
    expect(result.indexOf('<p style="color:red">') >= 0).assertTrue();
    expect(result.indexOf('前文') >= 0).assertTrue();
    expect(result.indexOf('后文') >= 0).assertTrue();
    // 占位符（上游原文 `{usehtml_<n>}`）不能漏进最终正文。
    expect(result.indexOf('{usehtml_')).assertEqual(-1);
  });
});
}
