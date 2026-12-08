/**
 * 规则自动补全，逐行对齐上游 `help/RuleComplete.kt`（88 行，全文）。
 *
 * 用途：书源编辑页「自动补全」开启时（`BookSourceEditViewModel.kt:214-238 completeRules`），
 * 把搜索规则与发现规则里那些「只写了属性名」的片段补成完整规则。例如书源里写
 * `ruleSearch.name = "title"`，补全后变成 `title@text##...`。
 *
 * 三条正则逐字照抄上游，只做语言层改写：
 * - Kotlin `Regex.replace(input, replacement)` 的分组引用是 `${name}`，
 *   JS `String.replace` 的命名组引用是 `$<name>` —— 替换串里必须换，否则字面输出。
 * - Kotlin `String.contains(Regex)` → JS `RegExp.test(...)`。
 * - Kotlin `split(regex, 2)` → JS `split(regex, 2)` 同义；`regex.find(x)?.value` → `match()[0]`。
 *
 * 三处「不补全」的短路（上游 `:44-45`）：
 * ① 规则为空；② 规则本身含 `notComplete` 里任一标记（已写过完整写法）；
 * ③ 前置规则（bookList）含这些标记 —— 上游认为父规则是 JS/xpath 时子规则写法不可推断。
 */

/** 需要补全的位置：`attr` / `text` / `href` / `src` 等裸属性名后面紧跟分隔符或结尾。 */
const NEED_COMPLETE: RegExp =
  /(?<!(@|\/|^|[|%&]{2})(attr|text|ownText|textNodes|href|content|html|alt|all|value|src)(\(\))?)(?<seq>\&{2}|%%|\|{2}|$)/;

/** 出现这些标记说明规则已经是完整写法（或本身是 JS / xpath / JsonPath），不再补。 */
const NOT_COMPLETE: RegExp = /^:|^##|\{\{|@js:|<js>|@Json:|\$\./;

/** 图片规则的特例：`img@text` 要补成 `img@alt`，不是 `img@text`。 */
const FIX_IMG_INFO: RegExp =
  /(?<=(^|tag\.|[+/@>~| &]))img(?<at>(\[@?.+\]|\.[-\w]+)?)[@/]+text(\(\))?(?<seq>\&{2}|%%|\|{2}|$)/;

/** xpath 规则的判别（上游 `^//|^@Xpath:`）。 */
const IS_XPATH: RegExp = /^\/\/|^@Xpath:/;

/** 规则尾部（`##` 或 `,{` 之后）原样保留，只补前半段。 */
const TAIL_SPLIT: RegExp = /##|,\{/;

/**
 * 补全一条规则。
 *
 * @param rules 待补全的规则（可空）
 * @param preRule 父规则（书源的 `bookList`），用于判断父级是否为 JS/xpath
 * @param type 1 = 取文本、2 = 取链接（href）、3 = 取图片（src）；其余值原样返回
 */
export function autoCompleteRule(rules: string | undefined | null,
  preRule?: string | undefined | null, type: number = 1): string | undefined {
  if (rules === undefined || rules === null || rules.length === 0) {
    return rules === null ? undefined : rules;
  }
  if (NOT_COMPLETE.test(rules)) {
    return rules;
  }
  if (preRule !== undefined && preRule !== null && NOT_COMPLETE.test(preRule)) {
    return rules;
  }
  // 上游 `rules.split("""##|,\{""".toRegex(), 2)`：只切一刀，保留尾部。
  const parts: string[] = rules.split(TAIL_SPLIT, 2);
  const cleanedRule: string = parts[0];
  let tailStr: string = '';
  if (parts.length > 1) {
    const matched: RegExpMatchArray | null = rules.match(TAIL_SPLIT);
    const splitStr: string = matched === null || matched.length === 0 ? '' : matched[0];
    tailStr = splitStr + parts[1];
  }
  const xpath: boolean = IS_XPATH.test(cleanedRule);
  // 上游 `${seq}` / `${at}` 是 Kotlin 的分组引用语法，JS 要写成 `$<seq>` / `$<at>`。
  const textRule: string = xpath ? '//text()$<seq>' : '@text$<seq>';
  const linkRule: string = xpath ? '//@href$<seq>' : '@href$<seq>';
  const imgRule: string = xpath ? '//@src$<seq>' : '@src$<seq>';
  const imgText: string = xpath ? 'img$<at>/@alt$<seq>' : 'img$<at>@alt$<seq>';
  if (type === 1) {
    return cleanedRule.replace(NEED_COMPLETE, textRule).replace(FIX_IMG_INFO, imgText) + tailStr;
  }
  if (type === 2) {
    return cleanedRule.replace(NEED_COMPLETE, linkRule) + tailStr;
  }
  if (type === 3) {
    return cleanedRule.replace(NEED_COMPLETE, imgRule) + tailStr;
  }
  return rules;
}
