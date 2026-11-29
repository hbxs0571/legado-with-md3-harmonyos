#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""同语义重复实现体检：拦「旁边已经有正确函数，却在别处手写了一遍错版」。

为什么要有它
------------
`docs/BUGS.md` 的 B-07 是这类缺陷的典型：`reader/ReaderPageIdentity.ets` 里
早就有 `canTurnNext` / `canTurnPrevious`（对应上游 `ReaderPageNavigator.kt:121-126`
的「窗口有邻页 **或** 还有邻章」），但 `pages/ReaderPage.ets` 的纵向滚动路径又
手写了一遍 `this.currentPageIndex + 1 < pages.length` —— 只等价于「窗口有邻页」，
丢了「或还有邻章」那半。后果是邻章未预排时换章请求完全不发，用户卡在章末。

这种错**编译不报、运行不抛**，只在特定数据形态（邻章没预排）下表现为功能死端，
靠 review 几百行也看不出来。所以做成机械规则。

规则怎么定义
------------
每条规则 = 一个「错误写法」正则 + 一个「正确替代」+ 一份豁免名单。命中即为告警。
规则表在 `RULES` 里，加规则就在那里加一条，不用改主流程。

当前规则（每条都带出处）
------------------------
R1 相邻页存在性手写上界 —— 正确写法 `canTurnNext` / `canTurnPrevious`
   （`reader/ReaderPageIdentity.ets:150`/`:161`，对应上游 `ReaderPageNavigator.kt:121-126`）。
   出处：`docs/BUGS.md` B-07（已修，`64967d8`）。

用法
----
    python scripts/semantic-dup-check.py                    # 扫 entry/src/main/ets
    python scripts/semantic-dup-check.py --root entry/src/main/ets
    python scripts/semantic-dup-check.py --quiet            # 只打印汇总
    python scripts/semantic-dup-check.py --list-rules       # 列出规则与豁免

退出码：0 = 无命中；1 = 有命中；2 = 参数或读写错误。

已知边界（写在这里，避免被当成「全覆盖」）
------------------------------------------
- 只做**文本正则**匹配，不解析语法树。跨行写法（`currentPageIndex\n  + 1 <`）抓不到。
- 命中不等于错：豁免名单里的文件/行是人工确认过「此处这样写是对的」的地方。
  新增豁免必须在规则里写一行理由，否则下次没人知道为什么放行。
- 规则是「这一种具体语义」的，不是通用查重。想拦别的语义，加规则而不是加关键词。
"""

import argparse
import os
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')

# 规则表。每项：
#   id      规则编号（报告里用）
#   title   一句话说明
#   pattern 错误写法的正则（对单行匹配）
#   correct 正确替代
#   source  出处（文档 / 提交）
#   exempt  豁免名单，元素为 (相对路径后缀, 行号或 None, 理由)
RULES = [
    {
        'id': 'R1',
        'title': '相邻页存在性用手写页表上界判断',
        'pattern': re.compile(r'currentPageIndex\s*\+\s*1\s*<|currentPageIndex\s*>\s*0'),
        'correct': 'canTurnNext(...) / canTurnPrevious(...)',
        'source': 'docs/BUGS.md B-07；reader/ReaderPageIdentity.ets:150 / :161',
        'exempt': [
            # canTurnNext / canTurnPrevious 自己就是那两行的唯一合法实现处。
            ('reader/ReaderPageIdentity.ets', None,
             '这里是 canTurnNext / canTurnPrevious 的定义处，手写页表上界就是它的实现本体'),
        ],
    },
]


def iter_ets(root):
    """遍历 root 下所有 .ets 文件，返回 (绝对路径, 相对 root 的 posix 路径)。"""
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in ('node_modules', 'oh_modules', '.git')]
        for name in sorted(filenames):
            if not name.endswith('.ets'):
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, root).replace('\\', '/')
            yield full, rel


def is_exempt(rule, rel, line_no):
    """命中是否在豁免名单里。路径按后缀匹配，行号 None 表示整个文件豁免。"""
    for suffix, exempt_line, _reason in rule['exempt']:
        if not rel.endswith(suffix):
            continue
        if exempt_line is None or exempt_line == line_no:
            return True
    return False


def scan(root, quiet):
    total = 0
    for rule in RULES:
        hits = []
        for full, rel in iter_ets(root):
            try:
                with open(full, 'r', encoding='utf-8', errors='replace') as f:
                    for line_no, line in enumerate(f, 1):
                        if not rule['pattern'].search(line):
                            continue
                        if is_exempt(rule, rel, line_no):
                            continue
                        hits.append((rel, line_no, line.strip()))
            except OSError as e:
                print('[ERROR] 读取失败 %s: %s' % (rel, e), file=sys.stderr)
                return 2
        print('%s  %s' % (rule['id'], rule['title']))
        print('    正确写法：%s' % rule['correct'])
        print('    出处：    %s' % rule['source'])
        if hits:
            for rel, line_no, text in hits:
                total += 1
                print('    HIT  %s:%d  %s' % (rel, line_no, text[:110]))
        elif not quiet:
            print('    无命中')
        print('')
    print('汇总: 规则 %d 条, 命中 %d 处' % (len(RULES), total))
    return 1 if total else 0


def list_rules():
    for rule in RULES:
        print('%s  %s' % (rule['id'], rule['title']))
        print('  正则：  %s' % rule['pattern'].pattern)
        print('  正确：  %s' % rule['correct'])
        print('  出处：  %s' % rule['source'])
        if rule['exempt']:
            print('  豁免：')
            for suffix, line, reason in rule['exempt']:
                where = suffix if line is None else '%s:%d' % (suffix, line)
                print('    - %s  —— %s' % (where, reason))
        else:
            print('  豁免：无')
        print('')
    return 0


def main():
    parser = argparse.ArgumentParser(description='同语义重复实现体检')
    parser.add_argument('--root', default='entry/src/main/ets', help='扫描根目录（默认 entry/src/main/ets）')
    parser.add_argument('--quiet', action='store_true', help='只打印汇总')
    parser.add_argument('--list-rules', action='store_true', help='列出规则与豁免名单')
    args = parser.parse_args()

    if args.list_rules:
        return list_rules()

    if not os.path.isdir(args.root):
        print('[ERROR] 目录不存在：%s' % args.root, file=sys.stderr)
        return 2
    return scan(args.root, args.quiet)


if __name__ == '__main__':
    sys.exit(main())
