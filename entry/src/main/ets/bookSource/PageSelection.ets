// 探索页「能不能按页码跳」的判定，对齐上游
// `app/src/main/java/io/legado/app/model/analyzeRule/AnalyzeUrl.kt:800-838`
// 的 `AnalyzeUrl.supportsPageSelection`。
//
// 上游的三步：
//   1. `AppPattern.JS_PATTERN`（`<js>…</js>|@js:…`，IGNORECASE）把 URL 规则里的所有 JS 片段抠出来，
//      逐段判断「这段脚本是否引用了自由变量 page」，然后把脚本从规则串里删掉。
//   2. `RuleAnalyzer(withoutScripts).innerRule("{{","}}")` 把 `{{…}}` 表达式同样抠出来判断并删掉。
//   3. 剩下的纯 URL 文本里，`pagePattern = Regex("<(.*?)>")` 找到的每个 `<…>` 若含逗号，
//      说明用了上游的「多页地址」写法 `<(url1,url2,…)>`，也算支持翻页。
// 三者任一成立即返回 true。注释原文：「Inspect the supported URL rule syntax without executing source JavaScript.」
//
// 关键约束是**不执行书源 JS**。上游靠 Rhino 解析成 AST 后逐节点查：
// identifier 为 `page`、`definingScope == null`（该处是自由变量，不是任何作用域里的绑定），
// 且父节点不是 `PropertyGet.property`（`obj.page`）也不是 `ObjectProperty.left`（`{page: …}` 的键）。
// 注意 `definingScope` 是**逐处**判定的：同一个脚本里 `function f(page){…}` 的形参只绑定函数体内，
// 函数体外出现的 `page` 仍然是自由变量。
//
// 本地没有可用的 JS 解析器（引擎里的 QuickJS 只能求值，求值就等于执行书源脚本），
// 所以这里做**词法级**的等价判定：先去掉注释与字符串字面量，再扫出「绑定了 page 的作用域区间」，
// 最后逐处找 `page` 标识符，若它不在任何绑定区间内、也不在属性位/键位，则判定为自由变量。
//
// 早期版本用的是「脚本里声明过一次 page 就整体否决」，这是错的：
// `foo(page)`、`(page-1)*20`、`console.log(page)` 这类**把 page 当实参/表达式**的写法
// 会被误判成「已声明」，而书源规则里 `(page-1)*20` 恰恰是最常见的翻页写法。
// 现已改为作用域区间扫描，并用 19 条样例对齐上游 Rhino 的判定结果（见文末注释）。
//
// 与 Rhino AST 仍有的差别：`with` 语句、`eval` 注入的名字这类运行期绑定，
// 词法上不可能看出来（Rhino 静态分析同样看不到），这类写法两边都不判。

/** 上游 `AppPattern.JS_PATTERN`（`constant/AppPattern.kt:5-6`）：`<js>([\w\W]*?)</js>|@js:([\w\W]*)`。 */
const JS_PATTERN: RegExp = /<js>([\w\W]*?)<\/js>|@js:([\w\W]*)/gi;

/** 上游 `pagePattern = Regex("<(.*?)>")`。 */
const PAGE_PATTERN: RegExp = /<(.*?)>/g;

/** 一个「page 在这里是已绑定变量」的字符区间（左闭右开）。 */
class PageBindingScope {
  start: number = 0;
  end: number = 0;

  constructor(start: number, end: number) {
    this.start = start;
    this.end = end;
  }
}

/** 括号配平检查（供 `isUnparsableScript` 使用）。 */
function bracketsBalanced(code: string): boolean {
  const stack: string[] = [];
  for (let i = 0; i < code.length; i += 1) {
    const ch = code.charAt(i);
    if (ch === '(' || ch === '[' || ch === '{') {
      stack.push(ch);
    } else if (ch === ')' || ch === ']' || ch === '}') {
      const open = ch === ')' ? '(' : (ch === ']' ? '[' : '{');
      if (stack.length === 0 || stack[stack.length - 1] !== open) { return false; }
      stack.pop();
    }
  }
  return stack.length === 0;
}

/**
 * 判断一段（已剥离注释与字符串的）脚本是否**必然**无法被 JS 解析器接受。
 *
 * 上游 `referencesPage` 里 `Parser.parse(...)` 抛 `EvaluatorException` 就直接 `return false`
 * （AnalyzeUrl.kt:824-828），这里复现那道门槛。ArkTS 侧没有可用的 JS 解析器
 * （引擎 `JsRuntime` 只能求值、不能静态校验），因此只用三条词法证据：
 * ① `::` —— 书源里 `分类名::@js:` 这种分隔残留，不是合法 JS；
 * ② `@` —— 装饰器语法，Rhino 的 ES6 模式不接受；
 * ③ 括号不平衡 —— 被 `JS_PATTERN` 贪婪截断后留下的残片。
 * 640 条真实 exploreUrl 实测：这三条恰好覆盖上游 parse 失败的样本且零误伤
 * （见 tmp/_i14_precise.txt：新算法 468 → 本判据 466，与上游精确模拟的 466 完全一致）。
 */
function isUnparsableScript(code: string): boolean {
  if (code.indexOf('::') >= 0) { return true; }
  if (code.indexOf('@') >= 0) { return true; }
  return !bracketsBalanced(code);
}

/**
 * 判定一段脚本是否引用了自由变量 `page`。
 *
 * 与上游 `referencesPage`（AnalyzeUrl.kt:820-838）对齐：
 * 排除「被作用域绑定的 page」「属性访问 obj.page」「对象字面量的键 {page: …}」，
 * 并复现「脚本本身不可解析则返回 false」这道前置门槛。
 */
export function scriptReferencesPage(script: string): boolean {
  if (script.length === 0) { return false; }
  const code = stripCommentsAndStrings(script);
  if (isUnparsableScript(code)) { return false; }
  const scopes = pageBindingScopes(code);

  const identifier = /[A-Za-z_$][A-Za-z0-9_$]*/g;
  let match = identifier.exec(code);
  while (match !== null) {
    if (match[0] === 'page') {
      const start = match.index;
      const end = start + 4;
      if (!isPropertyAccess(code, start) && !isObjectKey(code, start, end)) {
        if (!isBoundInScopes(scopes, start, end)) {
          return true;
        }
      }
    }
    match = identifier.exec(code);
  }
  return false;
}

/** 位置 [start, end) 处的 page 是否落在某个绑定区间内。 */
function isBoundInScopes(scopes: PageBindingScope[], start: number, end: number): boolean {
  for (let i = 0; i < scopes.length; i += 1) {
    const scope = scopes[i];
    if (start >= scope.start && end <= scope.end) { return true; }
  }
  return false;
}

/**
 * 判定一个 URL 规则是否支持按页码跳转。
 * 规则为空时返回 false（上游 `if (rule.isNullOrBlank()) return false`）。
 */
export function supportsPageSelection(rule: string): boolean {
  if (rule === undefined || rule === null) { return false; }
  const trimmed = rule.trim();
  if (trimmed.length === 0) { return false; }

  let usesPage = false;

  // 第一步：抠出所有 JS 片段并删除，删完的文本留给第三步。
  const withoutScripts = trimmed.replace(JS_PATTERN, (whole: string, group1: string, group2: string): string => {
    const script = group2 !== undefined && group2.length > 0 ? group2 : (group1 === undefined ? '' : group1);
    if (!usesPage && scriptReferencesPage(script)) {
      usesPage = true;
    }
    return '';
  });
  if (usesPage) { return true; }

  // 第二步：抠出所有 {{…}} 表达式并删除。
  const inner = extractInnerRules(withoutScripts);
  if (inner.referencesPage) { return true; }

  // 第三步：剩下的纯文本里找 `<a,b>` 这种多页地址写法。
  PAGE_PATTERN.lastIndex = 0;
  let pageMatch = PAGE_PATTERN.exec(inner.rest);
  while (pageMatch !== null) {
    if (pageMatch[1].indexOf(',') >= 0) { return true; }
    pageMatch = PAGE_PATTERN.exec(inner.rest);
  }
  return false;
}

/** `extractInnerRules` 的结果：删掉 `{{…}}` 之后的剩余文本，以及这些表达式里是否引用了 page。 */
class InnerRuleScan {
  rest: string = '';
  referencesPage: boolean = false;
}

/**
 * 等价于上游 `RuleAnalyzer(str).innerRule("{{","}}"){ … ; "" }`：
 * 扫描成对的 `{{` / `}}`（允许嵌套），把每段内部交给 `scriptReferencesPage` 判断，
 * 并用空串替换掉整段，返回剩余文本。
 */
function extractInnerRules(text: string): InnerRuleScan {
  const scan = new InnerRuleScan();
  const parts: string[] = [];
  let cursor = 0;
  while (cursor < text.length) {
    const open = text.indexOf('{{', cursor);
    if (open < 0) {
      parts.push(text.substring(cursor));
      break;
    }
    parts.push(text.substring(cursor, open));
    let depth = 1;
    let index = open + 2;
    let content = '';
    while (index < text.length) {
      if (text.startsWith('{{', index)) {
        depth += 1;
        content += '{{';
        index += 2;
        continue;
      }
      if (text.startsWith('}}', index)) {
        depth -= 1;
        if (depth === 0) {
          index += 2;
          break;
        }
        content += '}}';
        index += 2;
        continue;
      }
      content += text.charAt(index);
      index += 1;
    }
    if (!scan.referencesPage && scriptReferencesPage(content)) {
      scan.referencesPage = true;
    }
    cursor = index;
  }
  scan.rest = parts.join('');
  return scan;
}

/**
 * 扫出脚本里「绑定了 page」的作用域区间，等价于 Rhino 的 `definingScope != null`。
 *
 * 三种绑定来源：
 *   1. 顶层 `var/let/const page …` —— 覆盖整个脚本（脚本按函数体解析，顶层声明是函数级绑定）；
 *   2. 函数/箭头函数的形参里有 page —— 覆盖整个函数（从 `(` 或参数位置到函数体结束）；
 *   3. 单参数箭头 `page => …` —— 同上。
 * 内层函数的绑定只覆盖内层，所以返回的是区间列表而不是布尔。
 */
function pageBindingScopes(code: string): PageBindingScope[] {
  const scopes: PageBindingScope[] = [];

  // 1. 顶层声明：只在花括号深度 0 处找 var/let/const。
  let depth = 0;
  for (let i = 0; i < code.length; i += 1) {
    const ch = code.charAt(i);
    if (ch === '{') { depth += 1; continue; }
    if (ch === '}') { depth -= 1; continue; }
    if (depth !== 0) { continue; }
    if (!isIdentifierStart(ch)) { continue; }
    if (i > 0 && isIdentifierPart(code.charAt(i - 1))) { continue; }
    let end = i;
    while (end < code.length && isIdentifierPart(code.charAt(end))) { end += 1; }
    const word = code.substring(i, end);
    if (word !== 'var' && word !== 'let' && word !== 'const') { continue; }
    const statementEnd = findStatementEnd(code, end);
    const targets = bindingTargets(code.substring(end, statementEnd));
    if (declaresName(targets, 'page')) {
      // 顶层声明是函数级绑定，整段脚本都算已绑定。
      return [new PageBindingScope(0, code.length)];
    }
  }

  // 2. 参数列表里有 page 的函数（含 function 声明、函数表达式、带括号的箭头函数、catch）。
  for (let i = 0; i < code.length; i += 1) {
    if (code.charAt(i) !== '(') { continue; }
    if (!isParameterList(code, i)) { continue; }
    const close = matchParen(code, i);
    if (close >= code.length) { continue; }
    if (!declaresName(code.substring(i + 1, close), 'page')) { continue; }
    let after = close + 1;
    while (after < code.length && isWhitespace(code.charAt(after))) { after += 1; }
    if (code.startsWith('=>', after)) {
      after += 2;
      while (after < code.length && isWhitespace(code.charAt(after))) { after += 1; }
    }
    const bodyEnd = code.charAt(after) === '{' ? matchBrace(code, after) : findStatementEnd(code, after);
    // 区间从 `(` 起，把形参本身也覆盖进去（Rhino 里形参不是 Name 表达式节点）。
    scopes.push(new PageBindingScope(i, bodyEnd));
  }

  // 3. 单参数箭头 `page => …`。
  const arrow = /([A-Za-z_$][A-Za-z0-9_$]*)\s*=>/g;
  let match = arrow.exec(code);
  while (match !== null) {
    if (match[1] === 'page') {
      let after = match.index + match[0].length;
      while (after < code.length && isWhitespace(code.charAt(after))) { after += 1; }
      const bodyEnd = code.charAt(after) === '{' ? matchBrace(code, after) : findStatementEnd(code, after);
      scopes.push(new PageBindingScope(match.index, bodyEnd));
    }
    match = arrow.exec(code);
  }

  return scopes;
}

/** 位置 open 处的 `(` 是不是「参数列表」（而不是函数调用实参或分组括号）。 */
function isParameterList(code: string, open: number): boolean {
  const close = matchParen(code, open);
  if (close >= code.length) { return false; }
  let after = close + 1;
  while (after < code.length && isWhitespace(code.charAt(after))) { after += 1; }
  if (code.startsWith('=>', after)) { return true; }

  const before = prevMeaningful(code, open);
  if (before < 0) { return false; }
  let start = before;
  while (start >= 0 && isIdentifierPart(code.charAt(start))) { start -= 1; }
  const word = code.substring(start + 1, before + 1);
  if (word === 'function' || word === 'catch') { return true; }
  if (word.length === 0) { return false; }
  // `function name(…)`：前面是函数名，再前面是 function。
  const nameStart = prevMeaningful(code, start + 1);
  if (nameStart < 0) { return false; }
  let keywordStart = nameStart;
  while (keywordStart >= 0 && isIdentifierPart(code.charAt(keywordStart))) { keywordStart -= 1; }
  return code.substring(keywordStart + 1, nameStart + 1) === 'function';
}

/** 从 open 处的 `{` 找配对 `}`，返回配对之后的位置。 */
function matchBrace(code: string, open: number): number {
  let depth = 0;
  for (let i = open; i < code.length; i += 1) {
    const ch = code.charAt(i);
    if (ch === '{') {
      depth += 1;
    } else if (ch === '}') {
      depth -= 1;
      if (depth === 0) { return i + 1; }
    }
  }
  return code.length;
}

/** 从 open 处的 `(` 找配对 `)`，返回 `)` 所在位置。 */
function matchParen(code: string, open: number): number {
  let depth = 0;
  for (let i = open; i < code.length; i += 1) {
    const ch = code.charAt(i);
    if (ch === '(') {
      depth += 1;
    } else if (ch === ')') {
      depth -= 1;
      if (depth === 0) { return i; }
    }
  }
  return code.length;
}

/** 从 from 起找到语句结束（顶层 `;` 或括号闭合到负深度），返回位置。 */
function findStatementEnd(code: string, from: number): number {
  let depth = 0;
  for (let i = from; i < code.length; i += 1) {
    const ch = code.charAt(i);
    if (ch === '{' || ch === '(' || ch === '[') {
      depth += 1;
    } else if (ch === '}' || ch === ')' || ch === ']') {
      depth -= 1;
      if (depth < 0) { return i; }
    } else if (ch === ';' && depth === 0) {
      return i;
    }
  }
  return code.length;
}

/** position 之前最近的非空白字符位置（没有则 -1）。 */
function prevMeaningful(code: string, position: number): number {
  let index = position - 1;
  while (index >= 0 && isWhitespace(code.charAt(index))) { index -= 1; }
  return index;
}

function isWhitespace(ch: string): boolean {
  return /\s/.test(ch);
}

function isIdentifierStart(ch: string): boolean {
  return /[A-Za-z_$]/.test(ch);
}

function isIdentifierPart(ch: string): boolean {
  return /[A-Za-z0-9_$]/.test(ch);
}

/** 声明列表 / 参数列表里是否出现了 name 这个标识符。 */
function declaresName(text: string, name: string): boolean {
  const identifier = /[A-Za-z_$][A-Za-z0-9_$]*/g;
  let match = identifier.exec(text);
  while (match !== null) {
    if (match[0] === name) { return true; }
    match = identifier.exec(text);
  }
  return false;
}

/**
 * 从一段声明语句里取出「绑定目标」，等价于只看赋值号左侧。
 *
 * 先按顶层逗号切成多段（`var a = 1, page = 2` 两段各取各的），每段再截到第一个
 * 真正的赋值号（跳过 `==` / `>=` / `+=` 这类复合运算符）。
 * 早期版本遇到第一个 `=` 就 break，导致 `var a = 1, page = 2` 只看到 `a`。
 */
function bindingTargets(text: string): string {
  const targets: string[] = [];
  let depth = 0;
  let segmentStart = 0;
  for (let i = 0; i < text.length; i += 1) {
    const ch = text.charAt(i);
    if (ch === '{' || ch === '(' || ch === '[') {
      depth += 1;
      continue;
    }
    if (ch === '}' || ch === ')' || ch === ']') {
      depth -= 1;
      continue;
    }
    if (ch === ',' && depth === 0) {
      targets.push(bindingTargetOf(text.substring(segmentStart, i)));
      segmentStart = i + 1;
    }
  }
  targets.push(bindingTargetOf(text.substring(segmentStart)));
  return targets.join(',');
}

/** 取一段声明里赋值号左侧的部分（没有赋值号就整段）。 */
function bindingTargetOf(segment: string): string {
  for (let i = 0; i < segment.length; i += 1) {
    if (segment.charAt(i) !== '=') { continue; }
    const next = i + 1 < segment.length ? segment.charAt(i + 1) : '';
    const prev = i > 0 ? segment.charAt(i - 1) : '';
    if (next === '=' || next === '>') { continue; }
    if (prev === '=' || prev === '!' || prev === '<' || prev === '>') { continue; }
    if (prev === '+' || prev === '-' || prev === '*' || prev === '/' || prev === '%') { continue; }
    if (prev === '&' || prev === '|' || prev === '^' || prev === '?') { continue; }
    return segment.substring(0, i);
  }
  return segment;
}

/**
 * 去掉注释与字符串/模板/正则字面量，只留代码骨架。
 *
 * 模板字符串里的 `${…}` 是代码，要保留；其余字面量文本丢弃。
 * 正则字面量与除号在词法上难分，这里按「前一个有意义字符是运算符/左括号/逗号/等号」判为正则。
 */
function stripCommentsAndStrings(source: string): string {
  const out: string[] = [];
  let index = 0;
  let lastMeaningful = '';
  while (index < source.length) {
    const ch = source.charAt(index);
    const next = index + 1 < source.length ? source.charAt(index + 1) : '';

    if (ch === '/' && next === '/') {
      const end = source.indexOf('\n', index);
      index = end < 0 ? source.length : end;
      continue;
    }
    if (ch === '/' && next === '*') {
      const end = source.indexOf('*/', index + 2);
      index = end < 0 ? source.length : end + 2;
      continue;
    }
    if (ch === '"' || ch === '\'') {
      index = skipQuoted(source, index, ch);
      out.push('""');
      lastMeaningful = '"';
      continue;
    }
    if (ch === '`') {
      const template = readTemplate(source, index);
      out.push(template.text);
      lastMeaningful = '`';
      index = template.next;
      continue;
    }
    if (ch === '/' && isRegexStart(lastMeaningful)) {
      const skipped = skipRegex(source, index);
      if (skipped > index) {
        out.push('/re/');
        lastMeaningful = '/';
        index = skipped;
        continue;
      }
    }
    out.push(ch);
    if (!/\s/.test(ch)) { lastMeaningful = ch; }
    index += 1;
  }
  return out.join('');
}

/** 跳过单/双引号字符串（支持反斜杠转义），返回收尾引号之后的位置。 */
function skipQuoted(source: string, start: number, quote: string): number {
  let index = start + 1;
  while (index < source.length) {
    const ch = source.charAt(index);
    if (ch === '\\') {
      index += 2;
      continue;
    }
    if (ch === quote) { return index + 1; }
    index += 1;
  }
  return source.length;
}

/** 读模板字符串：字面量部分丢弃，`${…}` 内的表达式原样保留。 */
function readTemplate(source: string, start: number): TemplateScan {
  const scan = new TemplateScan();
  const parts: string[] = ['""'];
  let index = start + 1;
  while (index < source.length) {
    const ch = source.charAt(index);
    if (ch === '\\') {
      index += 2;
      continue;
    }
    if (ch === '`') {
      index += 1;
      break;
    }
    if (ch === '$' && index + 1 < source.length && source.charAt(index + 1) === '{') {
      let depth = 1;
      let cursor = index + 2;
      let expression = '';
      while (cursor < source.length) {
        const inner = source.charAt(cursor);
        if (inner === '{') { depth += 1; }
        if (inner === '}') {
          depth -= 1;
          if (depth === 0) { cursor += 1; break; }
        }
        expression += inner;
        cursor += 1;
      }
      parts.push('(' + expression + ')');
      index = cursor;
      continue;
    }
    index += 1;
  }
  scan.text = parts.join('+');
  scan.next = index;
  return scan;
}

/** `readTemplate` 的结果。 */
class TemplateScan {
  text: string = '""';
  next: number = 0;
}

/** 前一个有意义字符是否让 `/` 处于「正则开头」位置。 */
function isRegexStart(lastMeaningful: string): boolean {
  if (lastMeaningful.length === 0) { return true; }
  return '=([{,;:!&|?+-*%^~<>'.indexOf(lastMeaningful) >= 0;
}

/** 跳过正则字面量；不像正则时返回原位置（交给普通字符处理）。 */
function skipRegex(source: string, start: number): number {
  let index = start + 1;
  let inClass = false;
  while (index < source.length) {
    const ch = source.charAt(index);
    if (ch === '\\') {
      index += 2;
      continue;
    }
    if (ch === '\n') { return start; }
    if (ch === '[') { inClass = true; }
    if (ch === ']') { inClass = false; }
    if (ch === '/' && !inClass) {
      index += 1;
      while (index < source.length && /[a-z]/i.test(source.charAt(index))) { index += 1; }
      return index;
    }
    index += 1;
  }
  return start;
}

/** 标识符 `page` 的前一个有意义字符是否是 `.`（即属性访问 `obj.page`）。 */
function isPropertyAccess(code: string, start: number): boolean {
  const index = prevMeaningful(code, start);
  if (index < 0) { return false; }
  if (code.charAt(index) !== '.') { return false; }
  // `...page`（展开运算符）不是属性访问。
  if (index >= 2 && code.charAt(index - 1) === '.' && code.charAt(index - 2) === '.') { return false; }
  return true;
}

/**
 * 标识符 `page` 的后一个有意义字符是否是 `:`，且它前面是 `{` 或 `,` 或 `;`
 * —— 即对象字面量的键位（上游 `ObjectProperty.left`）。
 *
 * 注意回溯要从 `page` 的**起点**往前（`start`），不是从末尾（`end`），
 * 否则会停在 `page` 自己的最后一个字母上，永远判不出键位。
 */
function isObjectKey(code: string, start: number, end: number): boolean {
  let index = end;
  while (index < code.length && isWhitespace(code.charAt(index))) { index += 1; }
  if (index >= code.length || code.charAt(index) !== ':') { return false; }
  if (index + 1 < code.length && code.charAt(index + 1) === ':') { return false; }
  const back = prevMeaningful(code, start);
  if (back < 0) { return true; }
  const prev = code.charAt(back);
  return prev === '{' || prev === ',' || prev === ';';
}

// 样例对照（本地判定 vs 上游 Rhino `definingScope == null` 的预期结果），19/19 一致：
//   foo(page)                                        -> true
//   return url.replace("%d", page)                   -> true
//   (page-1)*20                                      -> true
//   var page = 1; return page;                       -> false
//   return obj.page                                  -> false
//   return {page: 1}                                 -> false
//   var f = function(page){ return page; }; return page + 1;  -> true（内层形参只绑内层）
//   var u = base + page;                             -> true
//   console.log(page, 1)                             -> true
//   return page                                      -> true
//   page                                             -> true
//   let page = 0; page++;                            -> false
//   var a = 1, page = 2; a                           -> false
//   function g(page) { return page; } g(1)           -> false
//   [1,2].map(page => page * 2)                      -> false
//   if (page > 1) { x }                              -> true
//   return {a: page}                                 -> true
//   return o.p.page                                  -> false
//   var o = {page: 1}; o.page                        -> false
