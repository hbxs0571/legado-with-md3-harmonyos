// Legado → 引擎书源模型映射层（P1）。
//
// 引擎不提供这一层：`NativeSourceSpec.fromObject` 会抛「不是原生书源：缺少 sourceFormat: native」，
// 而 ruleSearch/ruleExplore/ruleBookInfo/ruleToc/ruleContent/ruleReview 六个 Legado 键名在引擎里 0 命中。
// 本文件按任务书 5.2/5.3 的对照表逐字段投影。
//
// 四条硬约束：
// 1. 批1 结构对齐后 `BookSource` 就是上游 33 列，映射直接读实体字段，不再经 sourceJson 中转；
//    六个 rule 列本身就是上游同款 JSON 文本（等价 `BookSource.Converters` 的 GSON 文本），
//    这里解析回对象再逐键投影。备份/导入边界上的 JSON 仍由 `BookSourceCodec` 负责，与本层无关。
// 2. 引擎没有的字段（checkKeyWord / canReName / subContent / ruleReview 等）静默跳过，不打警告：
//    904 条里带这些字段的很多，逐条报警会刷爆日志。
// 3. 不缓存：实体会被编辑页改，缓存会读到旧值。
// 4. Legado 可空、引擎非空默认：所有 string | null 统一 ?? ''。
import { BookSource as EngineBookSource } from '@legado/sourceengine';
import { BookSource as LocalBookSource } from '../model/BookSource';
import { BookSourceCodec } from '../data/codec/BookSourceCodec';

export class LegadoSourceMapper {
  /** 从本地实体映射到引擎 BookSource。核心入口。 */
  static fromLocal(local: LocalBookSource): EngineBookSource {
    const src = new EngineBookSource();

    // ---- 顶层字段（任务书 5.2 表，键名同名直接搬） ----
    src.bookSourceUrl = local.bookSourceUrl;
    src.bookSourceName = local.bookSourceName;
    src.bookSourceGroup = local.bookSourceGroup ?? '';
    src.bookSourceType = local.bookSourceType;
    src.bookUrlPattern = local.bookUrlPattern ?? '';
    src.customOrder = local.customOrder;
    src.enabled = local.enabled;
    src.enabledExplore = local.enabledExplore;
    // 上游 `Boolean? = true`：null 与缺省都按 true（与 Room 列默认 0 的读法不同，
    // 这里跟的是实体声明默认值，和旧实现 `bool(raw, 'enabledCookieJar', true)` 一致）。
    src.enabledCookieJar = local.enabledCookieJar ?? true;
    src.jsLib = local.jsLib ?? '';
    src.searchUrl = local.searchUrl ?? '';
    src.exploreUrl = local.exploreUrl ?? '';
    src.header = local.header ?? '';
    src.loginUrl = local.loginUrl ?? '';
    src.loginUi = local.loginUi ?? '';
    src.loginCheckJs = local.loginCheckJs ?? '';
    src.bookSourceComment = local.bookSourceComment ?? '';
    src.variableComment = local.variableComment ?? '';
    src.lastUpdateTime = local.lastUpdateTime;
    src.respondTime = local.respondTime;
    src.weight = local.weight;
    src.concurrentRate = local.concurrentRate ?? '';
    src.eventListener = local.eventListener;
    src.customButton = local.customButton;

    // 运行时三载体：Legado 实体里没有这三个列，但运行时会往引擎对象上写。
    // 留引擎默认空串（引擎字段是非空默认）。
    src.loginHeader = '';
    src.loginInfo = '';
    // 上游 `BaseSource.kt:265-271 getVariable()`：**临时变量优先**，非空时直接返回它，
    // 否则才读持久化的 `sourceVariable_<key>`。本地把持久化那份也放在同一个 `variable` 字段
    // （引擎 `BookSource.variable`，`BookSourceStageWebRuntime.ts:1443` 的 `getVariable()` 读的就是它）。
    // `temporaryVariable` 只在 `ExploreBooksUseCase.resolveRequest` 里由 `args` 灌入，
    // 属于一次性覆盖，不落库（`BookSourceDao` 的 INSERT 是显式列清单，不含它）。
    src.variable = local.temporaryVariable ?? '';

    // 原始 JSON 无损保留：未知/未来字段不丢。
    // `WebBookService.getBookInfo` 从 rawSourceJson 里读 `ruleBookInfo.downloadUrls` 再交给
    // AnalyzeRule.getStringList 取值，所以这里必须是完整上游形状的 JSON 文本。
    src.rawSourceJson = BookSourceCodec.stringify(local);
    // sourceFormat 强制留空：本工程只走兼容书源路径，原生书源（'native'）不碰。

    // ---- 六个 rule 对象逐字段投影（任务书 5.3；丢失字段静默跳过） ----
    const rs = LegadoSourceMapper.ruleObject(local.ruleSearch);
    LegadoSourceMapper.copyRule(src.searchRule, rs,
      ['bookList', 'name', 'author', 'intro', 'kind', 'lastChapter', 'updateTime', 'bookUrl', 'coverUrl', 'wordCount']);
    // checkKeyWord 引擎无，静默跳过。

    const re = LegadoSourceMapper.ruleObject(local.ruleExplore);
    LegadoSourceMapper.copyRule(src.exploreRule, re,
      ['bookList', 'name', 'author', 'intro', 'kind', 'lastChapter', 'updateTime', 'bookUrl', 'coverUrl', 'wordCount']);

    const ri = LegadoSourceMapper.ruleObject(local.ruleBookInfo);
    LegadoSourceMapper.copyRule(src.bookInfoRule, ri,
      ['init', 'name', 'author', 'intro', 'kind', 'lastChapter', 'updateTime', 'coverUrl', 'tocUrl', 'wordCount']);
    // canReName / relatedBooks 引擎无，静默跳过。
    // downloadUrls 引擎的 BookInfoRule 也没这个字段（`Book.ts:429-441`），
    // 但原始规则字符串必须留着（见上面 rawSourceJson 的说明）。

    const rt = LegadoSourceMapper.ruleObject(local.ruleToc);
    LegadoSourceMapper.copyRule(src.tocRule, rt,
      ['chapterList', 'chapterName', 'chapterUrl', 'nextTocUrl', 'isVip', 'isPay', 'updateTime',
        // 批3（r359）：引擎 TocRule 补齐这三个字段后，投影不再静默丢规则。
        'preUpdateJs', 'formatJs', 'isVolume']);

    const rc = LegadoSourceMapper.ruleObject(local.ruleContent);
    LegadoSourceMapper.copyRule(src.contentRule, rc,
      ['content', 'title', 'sourceRegex', 'replaceRegex', 'imageDecode', 'imageStyle', 'payAction', 'nextContentUrl',
        // 批4：引擎 ContentRule 补 subContent 后，音频书歌词规则不再静默丢。
        'subContent']);
    // webJs / callBackJs 引擎无，静默跳过。

    // ruleReview：引擎没有 ReviewRule 类，整块跳过。
    // coverDecodeJs / exploreScreen / homepageModules：引擎无对应字段，跳过。
    return src;
  }

  /** 通用 rule 字段拷贝：按给定键名逐字段搬（键名来自任务书对照表，目标类均已声明）。 */
  private static copyRule(target: Object, raw: Record<string, Object>, keys: string[]): void {
    const t = target as Record<string, Object>;
    for (const k of keys) {
      t[k] = LegadoSourceMapper.str(raw, k);
    }
  }

  /** rule 列（上游同款 JSON 文本）→ 对象；空文本、坏 JSON、字面 "null" 都当空规则。 */
  private static ruleObject(text: string | null | undefined): Record<string, Object> {
    if (text === undefined || text === null || text.length === 0 || text === 'null') {
      return {};
    }
    try {
      const parsed: Object = JSON.parse(text);
      if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
        return parsed as Record<string, Object>;
      }
    } catch (_) {
      // 坏 JSON 交给上层按空规则处理；映射层不抛异常，不让一条脏源拖垮整批。
    }
    return {};
  }

  private static str(obj: Record<string, Object>, key: string): string {
    const v = obj[key];
    return typeof v === 'string' ? v : '';
  }
}
