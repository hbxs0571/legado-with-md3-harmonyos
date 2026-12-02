#!/usr/bin/env python3
"""对照表结构体检：五节齐全、前后端表格六列、行数与四汇总合计一致。
用法：
  python scripts/catalog-check.py <相对路径> [<相对路径> ...]
  python scripts/catalog-check.py --all   # 扫 docs/parity/pages 下所有 property-diff-*.md
退出码：0 全部通过；1 有 FAIL。
"""
import sys, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SECS = ["〇", "一", "二", "三", "四", "五"]

def cells(line):
    s = line.strip()
    if s.startswith("|"): s = s[1:]
    if s.endswith("|"): s = s[:-1]
    out, buf, i = [], "", 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s) and s[i+1] == "|":
            buf += "|"; i += 2; continue
        if s[i] == "|":
            out.append(buf); buf = ""; i += 1; continue
        buf += s[i]; i += 1
    out.append(buf)
    return out

def is_sep(line):
    return re.fullmatch(r"\|?[\s:|-]+\|?\s*", line.strip()) is not None and "-" in line

def tables_in(lines, start, end):
    """返回 [(header_cells, data_rows)]，行号为 0-based 区间 [start,end)。"""
    res, i = [], start
    while i < end:
        if lines[i].lstrip().startswith("|") and i + 1 < end and is_sep(lines[i+1]):
            header = cells(lines[i])
            rows = []
            j = i + 2
            while j < end and lines[j].lstrip().startswith("|") and not is_sep(lines[j]):
                rows.append(lines[j]); j += 1
            res.append((header, rows))
            i = j
        else:
            i += 1
    return res

def check(path):
    errs, warns = [], []
    raw = open(path, "rb").read()
    if raw.startswith(b"\xef\xbb\xbf"):
        errs.append("有 BOM")
    s = raw.decode("utf-8-sig")
    if "\r\n" in s:
        errs.append("含 CRLF")
    lines = s.split("\n")
    heads, h3 = {}, []
    for i, l in enumerate(lines):
        if l.startswith("## ") and len(l) > 3:
            key = l[3:4]
            if key in SECS and key not in heads:
                heads[key] = i
        elif l.startswith("### "):
            h3.append((i, l[4:].strip()))
    for k in SECS:
        if k not in heads:
            errs.append("缺## %s" % k)
    if not lines or not lines[0].startswith("# "):
        errs.append("缺 H1")
    if errs:
        return errs, warns, (0, 0, 0, None)
    order = [heads[k] for k in SECS]
    if order != sorted(order):
        errs.append("五节顺序不对")
    def span(k):
        idx = SECS.index(k)
        a = heads[k] + 1
        b = heads[SECS[idx+1]] if idx + 1 < len(SECS) else len(lines)
        return a, b
    front = back = 0
    for k, bucket in (("二", "front"), ("三", "back")):
        a, b = span(k)
        ts = tables_in(lines, a, b)
        for header, rows in ts:
            # 统计属性表、字段表、动作表；只对「属性表」强制六列（字段/动作表按原文保留）。
            label = " ".join(header)
            is_cmp = ("属性" in label) or ("字段" in label) or ("动作" in label)
            if not is_cmp:
                continue
            if "属性" in label and len(header) != 6:
                errs.append("%s节有一张表是 %d 列（应为 6）：%s" % (k, len(header), header[:2]))
            if bucket == "front": front += len(rows)
            else: back += len(rows)
    # 四、汇总 合计
    a, b = span("四")
    total_claim = None
    for header, rows in tables_in(lines, a, b):
        for r in rows:
            c = cells(r)
            if c and ("合计" in c[0] or "总计" in c[0]):
                for x in c[1:]:
                    m = re.search(r"\d+", x)
                    if m:
                        total_claim = int(m.group(0)); break
                break
        if total_claim is not None: break
    if total_claim is None:
        warns.append("四汇总未找到「合计」行")
    elif total_claim != front + back:
        errs.append("合计 %d ≠ 表内行数 %d（前 %d + 后 %d）" % (total_claim, front + back, front, back))
    # 二/三 必须有 H3
    fa, fb = span("二")
    if not [1 for i, t in h3 if fa < i < fb]:
        errs.append("二节无 H3 区域标题")
    return errs, warns, (front, back, front + back, total_claim)

def main():
    args = sys.argv[1:]
    if not args:
        print("用法：python scripts/catalog-check.py <文件...> | --all"); return 2
    if args == ["--all"]:
        base = os.path.join(ROOT, "docs", "parity", "pages")
        files = []
        for d, _, fs in os.walk(base):
            for f in fs:
                if f.startswith("property-diff-") and f.endswith(".md"):
                    files.append(os.path.join(d, f))
    else:
        files = [a if os.path.isabs(a) else os.path.join(ROOT, a) for a in args]
    bad = 0
    for p in files:
        rel = os.path.relpath(p, ROOT)
        if not os.path.exists(p):
            print("FAIL %s | 文件不存在" % rel); bad += 1; continue
        errs, warns, (f, b, t, claim) = check(p)
        head = "OK  " if not errs else "FAIL"
        print("%s %s | 前端 %d 后端 %d 合计 %d | 四汇总 %s%s" % (
            head, rel, f, b, t, claim if claim is not None else "未找到",
            (" | " + "; ".join(errs)) if errs else ""))
        for w in warns: print("     warn: " + w)
        if errs: bad += 1
    print("---- %d 个文件，%d 个 FAIL" % (len(files), bad))
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main())
