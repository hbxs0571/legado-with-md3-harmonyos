/**
 * 逐图排版参数（`[[EPUB_IMAGE:uri;{json}]]` 的分号段）解析与排版决策的用例。
 *
 * 被测算的三段逻辑，逐条对齐上游：
 * - `resolveReaderImageOptions` ← `LegacyReaderImageOptionsResolver.resolve`
 *   （`legado-with-MD3/app/src/main/java/io/legado/app/feature/reader/legacy/LegacyReaderImageOptionsResolver.kt:24-71`）；
 * - `resolveReaderImageLayout` ← `ReaderChapterBlockMeasurer.kt:694-724 resolveImageLayout`；
 * - `isReaderStandaloneImage` / `readerImageRequestedWidthPx`
 *   ← `ReaderChapterBlockMeasurer.kt:461-472`。
 *
 * 另断言本地标记格式的关键不变量：`LocalSemanticPart.value` 只存 URI（尺寸查询、落盘、
 * 取图都按它做），参数段单独挂在 `imageSource` 上——两者混在一起会让图片查不到尺寸。
 */
import { describe, expect, it } from '@ohos/hypium';
import {
  isReaderParagraphRuleAction,
  readerImageLegacyScript,
  readerImageSourceParams,
  resolveReaderImageOptions
} from '../../../main/ets/reader/legacy/ReaderImageOptionsResolver';
import {
  isReaderStandaloneImage,
  readerImageBookAlignmentOf,
  readerImageLayoutModeOfBookStyle,
  readerImageRequestedWidthPx,
  resolveReaderImageLayout
} from '../../../main/ets/reader/core/layout/ReaderImageLayout';
import {
  READER_ALIGNMENT_CENTER,
  READER_ALIGNMENT_END,
  READER_ALIGNMENT_START,
  ReaderImageLayoutMode,
  ReaderImageOptions,
  ReaderInlineImagePlaceholder
} from '../../../main/ets/reader/core/layout/ReaderImageOptions';
import {
  LocalSemanticDocument, LocalSemanticParagraph, LocalSemanticPart, LocalTextSemantics
} from '../../../main/ets/data/model/LocalTextSemantics';

/** 取文档里第一个图片部件；没有则返回 `undefined`（避免非空断言，ArkTS 不支持 `!`）。 */
function firstImagePart(document: LocalSemanticDocument): LocalSemanticPart | undefined {
  for (let index = 0; index < document.paragraphs.length; index++) {
    const paragraph: LocalSemanticParagraph | undefined = document.paragraphs[index];
    if (paragraph === undefined) {
      continue;
    }
    for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
      const part: LocalSemanticPart | undefined = paragraph.parts[partIndex];
      if (part !== undefined && part.kind === 'image') {
        return part;
      }
    }
  }
  return undefined;
}

export default function readerImageLayoutTest(): void {
  describe('ReaderImageLayout', () => {
    /**
     * 源串没有参数段时必须返回 `undefined`，否则排版层会把「没配」当成「配成默认」，
     * 书级 `imageStyle` 永远被覆盖（上游 `sourceOptions(source) ?: return null`）。
     */
    it('noParamSegmentResolvesToUndefined', 0, () => {
      expect(resolveReaderImageOptions('a.jpg', false) === undefined).assertTrue();
      expect(resolveReaderImageOptions('a.jpg;', false) === undefined).assertTrue();
      expect(resolveReaderImageOptions('a.jpg;not-json', false) === undefined).assertTrue();
    });

    /** `style:"FULL"` → 整宽；`width:"80%"` → 比例 0.8；有 style 但非 LEFT/RIGHT → 居中。 */
    it('fullStyleWithPercentWidth', 0, () => {
      const options: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"FULL","width":"80%"}', false);
      expect(options !== undefined).assertTrue();
      if (options === undefined) {
        return;
      }
      expect(options.layoutMode).assertEqual(ReaderImageLayoutMode.FULL_WIDTH);
      expect(options.requestedWidthFraction).assertEqual(0.8);
      expect(options.requestedWidthPx).assertEqual(null);
      expect(options.horizontalAlignment).assertEqual(READER_ALIGNMENT_CENTER);
    });

    /** `width` 不以 `%` 结尾时按 px 解析（上游 `takeUnless { it.endsWith('%') }`）。 */
    it('widthWithoutPercentIsPx', 0, () => {
      const options: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"width":"120"}', false);
      expect(options !== undefined).assertTrue();
      if (options === undefined) {
        return;
      }
      expect(options.requestedWidthPx).assertEqual(120);
      expect(options.requestedWidthFraction).assertEqual(null);
      // 没有 style 键 → 布局模式为 null，交回书级。
      expect(options.layoutMode).assertEqual(null);
    });

    /**
     * 两条旧路径对「文字嵌入」的判据不同（`LegacyReaderImageOptionsResolver.kt:73-77`）：
     * 纯文本路径只认字面量 `"text"` / `"TEXT"`，`"Text"` 走整图；HTML 路径不区分大小写。
     */
    it('textStyleDiffersBetweenPlainAndHtml', 0, () => {
      const plainLower: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"text"}', false);
      const plainUpper: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"TEXT"}', false);
      const plainMixed: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"Text"}', false);
      const htmlMixed: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"Text"}', true);
      if (plainLower === undefined || plainUpper === undefined ||
        plainMixed === undefined || htmlMixed === undefined) {
        expect(false).assertTrue();
        return;
      }
      expect(plainLower.layoutMode).assertEqual(ReaderImageLayoutMode.INLINE);
      expect(plainUpper.layoutMode).assertEqual(ReaderImageLayoutMode.INLINE);
      // 纯文本路径的 `"Text"` 不是行内 → 落到 STANDALONE。
      expect(plainMixed.layoutMode).assertEqual(ReaderImageLayoutMode.STANDALONE);
      // HTML 路径用 uppercase 比较，`"Text"` 也是行内。
      expect(htmlMixed.layoutMode).assertEqual(ReaderImageLayoutMode.INLINE);
    });

    /**
     * 占位字：纯文本 + 字面量 `"TEXT"` 用 `꧁`（段评图标），其余行内图用 `袮`。
     * 上游 `inlinePlaceholder = if (!htmlParagraph && rawStyle == imgStyleText) REVIEW else SRC_REPLACE`。
     */
    it('inlinePlaceholderPicksReviewOnlyForPlainTextUpper', 0, () => {
      const plainUpper: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"TEXT"}', false);
      const plainLower: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"text"}', false);
      const htmlUpper: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"TEXT"}', true);
      if (plainUpper === undefined || plainLower === undefined || htmlUpper === undefined) {
        expect(false).assertTrue();
        return;
      }
      expect(plainUpper.inlinePlaceholder).assertEqual(ReaderInlineImagePlaceholder.REVIEW);
      expect(plainLower.inlinePlaceholder).assertEqual(ReaderInlineImagePlaceholder.SRC_REPLACE);
      expect(htmlUpper.inlinePlaceholder).assertEqual(ReaderInlineImagePlaceholder.SRC_REPLACE);
    });

    /** `LEFT` / `RIGHT` 直接给出起末对齐；键名大小写不敏感（`valueIgnoreCase`）。 */
    it('alignmentAndCaseInsensitiveKeys', 0, () => {
      const left: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"Style":"LEFT"}', false);
      const right: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"right"}', false);
      if (left === undefined || right === undefined) {
        expect(false).assertTrue();
        return;
      }
      expect(left.horizontalAlignment).assertEqual(READER_ALIGNMENT_START);
      expect(left.layoutMode).assertEqual(ReaderImageLayoutMode.STANDALONE);
      expect(right.horizontalAlignment).assertEqual(READER_ALIGNMENT_END);
    });

    /** 动作：`pclick` 优先于 `click`，空串当没配。 */
    it('pclickWinsOverClick', 0, () => {
      const both: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"pclick":"p","click":"c"}', false);
      const onlyClick: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"pclick":"  ","click":"c"}', false);
      if (both === undefined || onlyClick === undefined) {
        expect(false).assertTrue();
        return;
      }
      expect(both.action).assertEqual('p');
      expect(onlyClick.action).assertEqual('c');
    });

    /** `js` 段与段落规则协议判定。 */
    it('legacyScriptAndParagraphRuleAction', 0, () => {
      expect(readerImageLegacyScript('a.jpg;{"js":"toast(1)"}')).assertEqual('toast(1)');
      expect(readerImageLegacyScript('a.jpg;{"js":"  "}') === undefined).assertTrue();
      expect(readerImageLegacyScript('a.jpg') === undefined).assertTrue();
      expect(isReaderParagraphRuleAction('paragraphRule:x')).assertTrue();
      expect(isReaderParagraphRuleAction('  rule:y')).assertTrue();
      expect(isReaderParagraphRuleAction('clickAction')).assertFalse();
    });

    /** 参数表本身：非字符串值按 Gson 的宽松转换折成字符串。 */
    it('sourceParamsAcceptsNumbersAndBooleans', 0, () => {
      const params = readerImageSourceParams('a.jpg;{"width":120,"flag":true}');
      expect(params !== undefined).assertTrue();
      if (params === undefined) {
        return;
      }
      expect(params['width']).assertEqual('120');
      expect(params['flag']).assertEqual('true');
    });

    /**
     * 上游逗号形态也要能解析：本地分页器拿到的是 `[[EPUB_IMAGE:uri;…]]` 的分号段，
     * 但同一解析器被书源侧的 `<img src>` 复用时仍是 `a.jpg,{...}`。
     */
    it('upstreamCommaFormStillParses', 0, () => {
      const options: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg,{"style":"SINGLE"}', false);
      expect(options !== undefined).assertTrue();
      if (options === undefined) {
        return;
      }
      expect(options.layoutMode).assertEqual(ReaderImageLayoutMode.SINGLE_PAGE);
    });

    /** 书级 `imageStyle` → 模式 / 对齐的映射（`LegacyReaderChapterPaginator.kt:148-159`）。 */
    it('bookStyleMapsToModeAndAlignment', 0, () => {
      expect(readerImageLayoutModeOfBookStyle('TEXT')).assertEqual(ReaderImageLayoutMode.INLINE);
      expect(readerImageLayoutModeOfBookStyle('FULL')).assertEqual(ReaderImageLayoutMode.FULL_WIDTH);
      expect(readerImageLayoutModeOfBookStyle('SINGLE')).assertEqual(ReaderImageLayoutMode.SINGLE_PAGE);
      expect(readerImageLayoutModeOfBookStyle('DEFAULT')).assertEqual(ReaderImageLayoutMode.AUTO);
      expect(readerImageBookAlignmentOf('LEFT')).assertEqual(READER_ALIGNMENT_START);
      expect(readerImageBookAlignmentOf('RIGHT')).assertEqual(READER_ALIGNMENT_END);
      expect(readerImageBookAlignmentOf('TEXT') === undefined).assertTrue();
    });

    /**
     * 排版决策的三条分支：
     * ① 纯文本 + 书级 TEXT → 强制行内（逐图参数不覆盖布局，只保留点击动作）；
     * ② HTML 段落 + 无参数段 → 整图，对齐认书级；
     * ③ 其余 → 逐图参数优先，缺失回落书级。
     */
    it('layoutDecisionBranches', 0, () => {
      const plainTextBook = resolveReaderImageLayout(undefined, false, 'TEXT');
      expect(plainTextBook.mode).assertEqual(ReaderImageLayoutMode.INLINE);
      expect(plainTextBook.alignment).assertEqual(READER_ALIGNMENT_CENTER);

      const htmlNoParams = resolveReaderImageLayout(undefined, true, 'LEFT');
      expect(htmlNoParams.mode).assertEqual(ReaderImageLayoutMode.STANDALONE);
      expect(htmlNoParams.alignment).assertEqual(READER_ALIGNMENT_START);

      // 书级对齐由调用点显式传入时优先于从 imageStyle 反推。
      const explicitAlignment = resolveReaderImageLayout(undefined, true, 'TEXT', READER_ALIGNMENT_END);
      expect(explicitAlignment.alignment).assertEqual(READER_ALIGNMENT_END);

      const options: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"style":"SINGLE","width":"50%"}', false);
      const perImage = resolveReaderImageLayout(options, false, 'DEFAULT');
      expect(perImage.mode).assertEqual(ReaderImageLayoutMode.SINGLE_PAGE);
    });

    /** 整图判定：INLINE 一律不算；AUTO 下按阈值；显式整图模式直接算。 */
    it('standaloneDecision', 0, () => {
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.INLINE, 500, 500, 80)).assertFalse();
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.AUTO, 79, 40, 80)).assertFalse();
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.AUTO, 80, 40, 80)).assertTrue();
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.AUTO, 40, 81, 80)).assertTrue();
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.FULL_WIDTH, 10, 10, 80)).assertTrue();
      expect(isReaderStandaloneImage(ReaderImageLayoutMode.SINGLE_PAGE, 10, 10, 80)).assertTrue();
    });

    /** 请求宽：比例以可用宽为基准，px 直接用，都没有则 `undefined`。 */
    it('requestedWidthResolution', 0, () => {
      const percent: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"width":"50%"}', false);
      const px: ReaderImageOptions | undefined =
        resolveReaderImageOptions('a.jpg;{"width":"120"}', false);
      expect(readerImageRequestedWidthPx(percent, 400)).assertEqual(200);
      expect(readerImageRequestedWidthPx(px, 400)).assertEqual(120);
      expect(readerImageRequestedWidthPx(undefined, 400) === undefined).assertTrue();
    });

    /**
     * 本地标记格式的不变量：`value` 只存 URI，参数段挂在 `imageSource` 上。
     *
     * 两者混在一起会让 `imageSizes`（按 URI 建键）查不到尺寸，图片退化成占位块；
     * 参数段丢掉则逐图 `style`/`width` 全部失效。
     */
    it('localMarkerKeepsUriAndParamsSeparate', 0, () => {
      const document: LocalSemanticDocument = LocalTextSemantics.parse(
        '前文\n[[EPUB_IMAGE:/data/a.jpg;{"style":"FULL","width":"80%"}]]\n后文', '　　', true);
      const imagePart: LocalSemanticPart | undefined = firstImagePart(document);
      expect(imagePart !== undefined).assertTrue();
      if (imagePart === undefined) {
        return;
      }
      expect(imagePart.value).assertEqual('/data/a.jpg');
      expect(imagePart.imageSource).assertEqual('/data/a.jpg;{"style":"FULL","width":"80%"}');
      const options: ReaderImageOptions | undefined =
        resolveReaderImageOptions(imagePart.imageSource ?? '', false);
      expect(options !== undefined).assertTrue();
      if (options === undefined) {
        return;
      }
      expect(options.layoutMode).assertEqual(ReaderImageLayoutMode.FULL_WIDTH);
      expect(options.requestedWidthFraction).assertEqual(0.8);
    });

    /** 没有参数段的图片不写 `imageSource`，与旧行为逐字一致。 */
    it('localMarkerWithoutParamsHasNoImageSource', 0, () => {
      const document: LocalSemanticDocument = LocalTextSemantics.parse(
        '前文\n[[EPUB_IMAGE:/data/b.jpg]]\n后文', '　　', true);
      const imagePart: LocalSemanticPart | undefined = firstImagePart(document);
      expect(imagePart !== undefined).assertTrue();
      if (imagePart === undefined) {
        return;
      }
      expect(imagePart.value).assertEqual('/data/b.jpg');
      expect(imagePart.imageSource === undefined).assertTrue();
    });
  });
}
