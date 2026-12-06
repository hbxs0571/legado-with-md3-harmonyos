#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""挂载点键集体检：找「同一个 struct 多处挂载、各挂载点传的键不一致」的静默漂移。

为什么要有它
------------
ArkUI 的 `@Prop` 都有默认值，某个挂载点漏传一个键不会编译报错、也不会运行时报错，
只会在那个入口安静地显示默认值。`docs/BUGS.md` 的 B-01 就是这么来的：`ReaderSettingsPage`
四个挂载点手写 322 / 312 / 306 / 322 行，并集 324，只有 304 个键四处一致，实测已漂出
18 个不一致键。这类漂移每次加 `@Prop` 都会复现一次，靠人眼看四段几百行的传参看不出来。

判据
----
对每个 `.ets` 里被 **2 处以上**挂载的 `struct`：

1. `MISSING`（warning）—— 某挂载点缺了「其他挂载点传过、且组件声明了」的键。
   这是 B-01 型漂移。注意：形态分工造成的差异也算进来（例如应用级本来不渲染底栏键），
   所以本项只作提示，需要人判「这是形态分工还是真漏」。
2. `SAME_DEF`（suggestion）—— 显式传了与 `@Prop` 默认值字面相同的值，
   等于没写（`docs/BUGS.md` 里 `asSheet: false` ×3 就是这类）。
3. `UNKNOWN_KEY`（error）—— 传了组件里根本没有的键。编译期通常也会报，但脚本能直接
   指出是哪个调用点。

用法
----
    python scripts/settings-mount-check.py                      # 扫 entry/src/main/ets
    python scripts/settings-mount-check.py --root entry/src/main/ets
    python scripts/settings-mount-check.py --struct ReaderSettingsPage
    python scripts/settings-mount-check.py --quiet               # 只打印汇总

退出码：0 = 无 error（warning/suggestion 不拦）；1 = 有 UNKNOWN_KEY；2 = 参数或读写错误。

已知边界（写在这里，避免被当成「全覆盖」）
------------------------------------------
- 只解析顶层 `key:` 形态的传参。`...spread` 与 `{...obj}` 会跳过并计入 SKIPPED。
- `@Prop` 的默认值用字面比较，`new Xxx()` / 函数调用 / 常量引用一律不比较（避免误报）。
- 成员表收 `@Prop`、`@StorageProp`、`@BuilderParam`、`@Link`、`@ObjectLink`、`@State`
  等一切「`@Decorator` 后跟 `name:`」的声明，外加无装饰器的回调成员。只比键名集合，
  不判断装饰器语义（`@Link` 与 `@Prop` 在键集上等价处理）。
- 装饰器成员只认**单行**声明（以 `;` 结尾）。跨行写法（`@BuilderParam x: () => void =`
  换行接 lambda 体）目前会漏收，实测仓库里没有这种写法。
- 报的「N 个成员」把 `@Prop`、`@StorageProp` 与无装饰器的回调成员（`onBack: () => void = ...`）
  一起算，所以对 `ReaderSettingsPage` 得 340，与 `docs/BUGS.md` 里「203 个 `@Prop` 值型」
  不是同一口径（后者只数 `@Prop`）。
- 挂载点定位靠「`StructName({` 之后按括号配平」，嵌套对象里的 `key:` 会被当成本组件
  的键 —— 因为组件传参里几乎不会嵌套对象字面量，这条在实测中未误报，但仍是启发式。
"""

import argparse
import io
import os
import re
import sys

try:
    sys.stdout.reconfigure(encoding='utf-8')
except (AttributeError, ValueError):
    pass

# ---------------------------------------------------------------- 解析

STRUCT_RE = re.compile(r'^\s*(?:export\s+)?struct\s+([A-Za-z_$][\w$]*)', re.M)
# @Prop / @Prop @Watch('x') name: type = default;
PROP_RE = re.compile(
    r'@Prop\b(?:[^\n]*?)\b([A-Za-z_$][\w$]*)\s*:\s*[^=\n;]+?=\s*([^\n;]+?)\s*;',
    re.M)
PROP_NODEF_RE = re.compile(r'@Prop\b(?:[^\n]*?)\b([A-Za-z_$][\w$]*)\s*:\s*[^=\n;]+?;', re.M)
KEY_RE = re.compile(r'(?:^|[\s,{])\s*@?([A-Za-z_$][\w$]*)\s*:\s*(?![:\[])')


def read_text(path):
    with io.open(path, 'r', encoding='utf-8', newline='') as f:
        return f.read()


def iter_ets(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in ('node_modules', 'oh_modules', '.git', 'build')]
        for name in filenames:
            if name.endswith('.ets'):
                yield os.path.join(dirpath, name)


def struct_bodies(text):
    """返回 [(name, start, end)]，body 覆盖 struct 名之后到配对右花括号。"""
    out = []
    for m in STRUCT_RE.finditer(text):
        name = m.group(1)
        i = text.find('{', m.end())
        if i < 0:
            continue
        depth, j = 0, i
        while j < len(text):
            ch = text[j]
            if ch == '{':
                depth += 1
            elif ch == '}':
                depth -= 1
                if depth == 0:
                    break
            j += 1
        out.append((name, i + 1, j))
    return out


# 无装饰器的裸成员声明，形如
#   onBack: () => void = () => {};
#   onBottomActionsChange: (actions: ReaderBottomActionConfig[]) => void = (_actions) => {};
# 这类回调是 B-01 的主体，必须算进「组件认哪些键」的集合，否则会被判成
# 传了不存在的键。只认「一行内 name: type = value;」形态。
PLAIN_HEAD_RE = re.compile(r'^\s*(?:(?:private|public|protected)\s+)?([A-Za-z_$][\w$]*)\s*:\s*(.+)$')
PLAIN_SKIP = ('let ', 'const ', 'var ', 'return ', 'if ', 'for ', 'while ',
              'switch ', 'this.', '@', '//', '/*', '*')


# 装饰器前缀，形如 `@Prop `、`@Prop @Watch('onX') `、`@BuilderParam `。
# 只剥前缀，剩下的交给 PLAIN_HEAD_RE 取名字，这样 `@Watch('onX')` 里的 onX
# 不会被误当成成员名。
DECOR_PREFIX_RE = re.compile(r'^(?:\s*@[A-Za-z_$][\w$]*(?:\s*\([^)]*\))?)+')


def decorated_member(line):
    """从带装饰器的一行里取 (成员名, 默认值字面或 None)。

    覆盖 `@BuilderParam content: () => void = this.emptySlot;`、
    `@Link book: Book;`、`@ObjectLink item: Xxx;` 等 —— 这些成员同样是
    「组件认的键」，父组件传它们完全合法，不收集就会报成 UNKNOWN_KEY。
    """
    stripped = line.strip()
    if not stripped.startswith('@'):
        return None
    # 不要求行尾是 `;`：`@Prop book: Book = {` 这类多行默认值也要收名字。
    # 默认值抓不到就返回 None（只影响 SAME_DEF 提示，不影响键集）。
    prefix = DECOR_PREFIX_RE.match(line)
    if prefix is None:
        return None
    head = PLAIN_HEAD_RE.match(line[prefix.end():])
    if head is None:
        return None
    body = head.group(2)
    if not stripped.endswith(';'):
        # 多行默认值：只收名字。
        return (head.group(1), None)
    # 类型里可能含 `=>`，所以赋值号要取「最后一个不跟在 > = ! < 后面的 =」。
    pos = -1
    for index, ch in enumerate(body):
        if ch != '=':
            continue
        prev_ch = body[index - 1] if index > 0 else ''
        next_ch = body[index + 1] if index + 1 < len(body) else ''
        if prev_ch in ('=', '!', '<', '>') or next_ch == '>':
            continue
        pos = index
    if pos < 0:
        return (head.group(1), None)
    value = body[pos + 1:].rstrip().rstrip(';').strip()
    return (head.group(1), value)


def plain_member(line):
    """从一行源码里取 (成员名, 默认值字面)；不是成员声明返回 None。

    类型里可能含 `=>`，所以赋值号要取「最后一个不跟在 `>` 后面的 `=`」。
    """
    stripped = line.strip()
    if not stripped or stripped.startswith(PLAIN_SKIP):
        return None
    if not stripped.endswith(';'):
        return None
    head = PLAIN_HEAD_RE.match(line)
    if head is None:
        return None
    body = head.group(2)
    pos = -1
    for index, ch in enumerate(body):
        if ch != '=':
            continue
        prev_ch = body[index - 1] if index > 0 else ''
        next_ch = body[index + 1] if index + 1 < len(body) else ''
        if prev_ch in ('=', '!', '<', '>') or next_ch == '>':
            continue
        pos = index
    if pos < 0:
        return None
    name = head.group(1)
    value = body[pos + 1:].rstrip().rstrip(';').strip()
    return (name, value)


def prop_defaults(body):
    """{成员名: 默认值字面}。无默认值的记 None（不参与 SAME_DEF 比较）。"""
    out = {}
    for m in PROP_RE.finditer(body):
        out[m.group(1)] = m.group(2).strip()
    for m in PROP_NODEF_RE.finditer(body):
        out.setdefault(m.group(1), None)
    for line in member_lines(body):
        parsed = decorated_member(line)
        if parsed is None:
            parsed = plain_member(line)
        if parsed is not None:
            out.setdefault(parsed[0], parsed[1])
    return out


def unbalanced_brackets(line):
    """括号是否未配平（开启数多于闭合数）。

    只用来判断一条声明是否跨行继续，不做语法分析。字符串里的括号也会被算进来，
    但成员声明里出现带括号的字符串极少，误判只会多合并一行，不影响键集。
    """
    opens = line.count(chr(40)) + line.count(chr(91)) + line.count(chr(123))
    closes = line.count(chr(41)) + line.count(chr(93)) + line.count(chr(125))
    return opens > closes

def member_lines(body):
    """把 struct 体按「语句」切行：未以 `;` 结尾的行与下一行合并。

    成员声明可能跨行（`onUpdateBackgroundStyle: (...) => void =` 换行接
    lambda 体），逐行解析会把第一行当成不完整声明丢掉。
    """
    pending = ''
    for raw in body.splitlines():
        line = raw
        if pending:
            line = pending + ' ' + raw.strip()
            pending = ''
        stripped = line.strip()
        if not stripped or stripped.endswith(';'):
            yield line
            continue
        # 只合并「看起来像成员声明开头」的行，避免把多行表达式拼成怪东西。
        # 括号未配平也要合并：多行参数表的第一行没有等号，但名字就在这一行。
        if PLAIN_HEAD_RE.match(line) is not None and ('=' in line or unbalanced_brackets(line)):
            pending = line
            continue
        yield line
    if pending:
        yield pending


def call_sites(text, struct_name):
    """找 `StructName({` 并返回 [(line, {key: valueText}, skipped:bool)]。

    valueText 取到「同一层下一个 key 之前」为止，用于和 `@Prop` 默认值做字面比较。
    """
    out = []
    pat = re.compile(r'\b' + re.escape(struct_name) + r'\s*\(\s*\{')
    for m in pat.finditer(text):
        brace = text.find('{', m.start())
        depth, j = 0, brace
        while j < len(text):
            ch = text[j]
            if ch == '{':
                depth += 1
            elif ch == '}':
                depth -= 1
                if depth == 0:
                    break
            j += 1
        block = text[brace + 1:j]
        line = text.count('\n', 0, m.start()) + 1
        skipped = ('...' in block)
        keys = {}
        depth2 = 0
        k = 0
        while k < len(block):
            ch = block[k]
            if ch in '{[(':
                depth2 += 1
                k += 1
                continue
            if ch in '}])':
                depth2 -= 1
                k += 1
                continue
            if depth2 == 0:
                km = KEY_RE.match(block, k)
                if km:
                    # 取值的结束位置：同一层下一个 `, key:` 或块尾
                    vstart = km.end()
                    vdepth, v = 0, vstart
                    while v < len(block):
                        c = block[v]
                        if c in '{[(':
                            vdepth += 1
                        elif c in '}])':
                            if vdepth == 0:
                                break
                            vdepth -= 1
                        elif c == ',' and vdepth == 0:
                            if KEY_RE.match(block, v + 1):
                                break
                        v += 1
                    keys[km.group(1)] = block[vstart:v].strip()
                    k = v
                    continue
            k += 1
        out.append((line, keys, skipped))
    return out


# ---------------------------------------------------------------- 主流程

def main():
    ap = argparse.ArgumentParser(description='挂载点键集体检（只读，不改仓库）')
    ap.add_argument('--root', default=os.path.join('entry', 'src', 'main', 'ets'))
    ap.add_argument('--struct', default='', help='只检查这个 struct')
    ap.add_argument('--quiet', action='store_true', help='只打印汇总')
    args = ap.parse_args()

    if not os.path.isdir(args.root):
        sys.stderr.write('ERROR: root 不存在: %s\n' % args.root)
        return 2

    # 1) 收集所有 struct 的成员名集 + 默认值
    props = {}
    for path in iter_ets(args.root):
        try:
            text = read_text(path)
        except (OSError, UnicodeDecodeError) as exc:
            sys.stderr.write('WARN: 读不动 %s (%s)\n' % (path, exc))
            continue
        if '@Prop' not in text:
            continue
        for name, s, e in struct_bodies(text):
            if args.struct and name != args.struct:
                continue
            d = prop_defaults(text[s:e])
            if d:
                props.setdefault(name, {}).update(d)

    # 2) 找每个 struct 的挂载点
    mounts = {}
    for path in iter_ets(args.root):
        try:
            text = read_text(path)
        except (OSError, UnicodeDecodeError):
            continue
        for name in props:
            if name not in text:
                continue
            sites = call_sites(text, name)
            for line, keys, skipped in sites:
                mounts.setdefault(name, []).append((path, line, keys, skipped))

    n_err = n_warn = n_sug = n_skip = 0
    for name in sorted(props):
        sites = mounts.get(name, [])
        if len(sites) < 2:
            continue
        decl = props[name]
        union = set()
        for _p, _l, keys, _s in sites:
            union |= set(keys.keys())
        relevant = union & set(decl.keys())
        if not args.quiet:
            print('')
            print('== %s  (%d 处挂载, %d 个成员, 传参并集 %d)'
                  % (name, len(sites), len(decl), len(union)))
        for path, line, keys, skipped in sites:
            rel = os.path.relpath(path)
            if skipped:
                n_skip += 1
                if not args.quiet:
                    print('  SKIPPED  %s:%d  （含展开运算符，跳过）' % (rel, line))
                continue
            passed = set(keys.keys())
            missing = sorted(relevant - passed)
            unknown = sorted(passed - set(decl.keys()))
            for k in unknown:
                n_err += 1
                print('  ERROR    %s:%d  传了不存在的键 `%s`' % (rel, line, k))
            # 显式传了与默认值字面相同的值 = 等于没写
            same = []
            for k in sorted(passed):
                default = decl.get(k)
                if default is None:
                    continue
                if keys[k] == default:
                    same.append(k)
            if same:
                n_sug += 1
                if not args.quiet:
                    print('  SAME_DEF %s:%d  %d 个键传了与默认值相同的值：%s'
                          % (rel, line, len(same), ', '.join(same[:10])
                             + (' …' if len(same) > 10 else '')))
            if missing:
                n_warn += 1
                if not args.quiet:
                    print('  MISSING  %s:%d  缺 %d 个：%s'
                          % (rel, line, len(missing), ', '.join(missing[:12])
                             + (' …' if len(missing) > 12 else '')))
            if not args.quiet:
                print('  PASS     %s:%d  %d 键' % (rel, line, len(passed)))

    print('')
    print('汇总: error=%d warning=%d suggestion=%d skipped=%d'
          % (n_err, n_warn, n_sug, n_skip))
    return 1 if n_err else 0


if __name__ == '__main__':
    sys.exit(main())
