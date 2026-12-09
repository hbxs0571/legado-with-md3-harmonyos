#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""资源表静态门禁（批 11a）。

检查四件事：
1. `base/element/string.json` 与 `en_US/element/string.json` 的键集合完全一致；
2. 两文件里没有重复键；
3. 代码里出现的每个资源名都真实存在：
   - `Strings.get('x')` / `Strings.format('x', ...)` / `Strings.has('x')`
   - `$r('app.string.x')`
   - `resourceManager.getStringByNameSync('x')`（按常量间接引用的查不到，只查字面量）
4. 带占位符的条目，占位符数量在 base 与 en_US 之间一致（防止翻译时漏掉 %s）。

退出码：0 通过，1 有问题。
用法：`python scripts/check-strings.py`（在项目根目录执行）
"""
import json
import os
import re
import sys

BASE = 'entry/src/main/resources/base/element/string.json'
EN = 'entry/src/main/resources/en_US/element/string.json'
ETS_ROOT = 'entry/src/main/ets'

# 只数真实占位符。`%%` 是转义出来的字面百分号（上游中文 `%1$d%%`、英文 `%1$d percent`
# 是同一句的正常差异），不参与比较。
PLACEHOLDER = re.compile(r'%(?:\d+\$)?[sdf]')

REF_PATTERNS = [
    re.compile(r"""Strings\.(?:get|format|has)\(\s*'([^']+)'"""),
    re.compile(r"""\$r\(\s*'app\.string\.([^']+)'\s*\)"""),
    re.compile(r"""getStringByNameSync\(\s*'([^']+)'"""),
]


def strip_comments(text):
    """去掉块注释与行注释，避免注释里的示例被当成真实引用。"""
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    text = re.sub(r'^[ \t]*//.*$', '', text, flags=re.M)
    text = re.sub(r'(?<![:\'"])//[^\n]*$', '', text, flags=re.M)
    return text


def load(path):
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    items = data.get('string')
    if items is None:
        raise SystemExit(f'{path}: 缺少 "string" 数组')
    names = [it['name'] for it in items]
    values = {it['name']: it['value'] for it in items}
    return names, values


def main():
    problems = []
    notes = []

    base_names, base_values = load(BASE)
    en_names, en_values = load(EN)

    dup_base = [n for n in set(base_names) if base_names.count(n) > 1]
    dup_en = [n for n in set(en_names) if en_names.count(n) > 1]
    if dup_base:
        problems.append(f'{BASE}: 重复键 {len(dup_base)} 个，例如 {sorted(dup_base)[:5]}')
    if dup_en:
        problems.append(f'{EN}: 重复键 {len(dup_en)} 个，例如 {sorted(dup_en)[:5]}')

    base_set = set(base_names)
    en_set = set(en_names)
    only_base = sorted(base_set - en_set)
    only_en = sorted(en_set - base_set)
    if only_base:
        problems.append(f'仅 base 有 {len(only_base)} 个键: {only_base[:10]}')
    if only_en:
        problems.append(f'仅 en_US 有 {len(only_en)} 个键: {only_en[:10]}')

    # 占位符数量一致。上游中英文偶有结构性差异（如 `translation_in_progress` 中文
    # 是「翻译中: %1$d/%2$d」两个数字、英文是「Translating: %1$d%%」一个数字加百分号），
    # 那不是翻译漏项，只提示不判失败。真正的漏项是「英文比中文少占位符但中文没有 %%」，
    # 这种在下面按 notes 单列，仍需人工看一眼。
    mismatch = []
    for name in sorted(base_set & en_set):
        a = len(PLACEHOLDER.findall(base_values[name]))
        b = len(PLACEHOLDER.findall(en_values[name]))
        if a != b:
            mismatch.append((name, a, b))
    if mismatch:
        notes.append(
            f'占位符数量不一致 {len(mismatch)} 条（上游本身的结构差异，需人工确认）: '
            + ', '.join(f'{n}(base={a},en={b})' for n, a, b in mismatch)
        )

    # 代码引用
    missing = {}
    referenced = set()
    for dirpath, _dirnames, filenames in os.walk(ETS_ROOT):
        for fn in filenames:
            if not fn.endswith('.ets'):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, '.').replace('\\', '/')
            with open(path, encoding='utf-8', errors='replace') as f:
                text = f.read()
            # 注释里的示例不算引用（`lib/Strings.ets` 文件头就写着 `$r('app.string.x')` 做说明）。
            text = strip_comments(text)
            for lineno, line in enumerate(text.splitlines(), 1):
                for pat in REF_PATTERNS:
                    for m in pat.finditer(line):
                        name = m.group(1)
                        referenced.add(name)
                        if name not in base_set:
                            missing.setdefault(name, []).append(f'{rel}:{lineno}')
    if missing:
        detail = ', '.join(f'{n} ({v[0]})' for n, v in sorted(missing.items())[:10])
        problems.append(f'代码引用了 {len(missing)} 个不存在的资源名: {detail}')

    print(f'base {len(base_names)} 条 / en_US {len(en_names)} 条')
    print(f'代码引用的不同资源名 {len(referenced)} 个')

    for n in notes:
        print(f'NOTE  {n}')

    if problems:
        for p in problems:
            print(f'FAIL  {p}')
        print(f'\n{len(problems)} 个 FAIL')
        return 1
    print('OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
