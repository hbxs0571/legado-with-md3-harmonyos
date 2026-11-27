# -*- coding: utf-8 -*-
"""改造式测试的残留检查：本次改动新增的探针 / 调试打点 / 临时标记。

为什么有这个脚本：docs/CODE-CONVENTIONS.md 第十三节第 5 小节要求「为验证临时做的改造，
测完必须复原」。人会忘，命令不会 —— 这个脚本是那条约束的可执行版本。

判据只看**本次改动新增的行**，不看全仓存量。存量里本来就有正常代码命中这些词
（2026-11-27 实测 PROBE 4 处、DEBUG_ 8 处、XXX 2 处、测试用 3 处、临时 82 处），
拿零命中当判据会永远红。要看全仓就用 --all，它只做基线对比，不判 FAIL。

用法：
    python scripts/debug-leftover-check.py                  # 对比 HEAD：工作区 + 暂存 + 未跟踪
    python scripts/debug-leftover-check.py --staged         # 只看暂存区（提交前用这个）
    python scripts/debug-leftover-check.py --base cddee55   # 从某个提交算起的全部改动
    python scripts/debug-leftover-check.py --all            # 全仓计数，不给基线就只打印
    python scripts/debug-leftover-check.py --all --save-baseline
    python scripts/debug-leftover-check.py --all --baseline tmp/debug-leftover-baseline.json
    python scripts/debug-leftover-check.py --path entry/src/main/ets/pages

退出码：0 = 无 FAIL（可能有 WARN）；1 = 有 FAIL；2 = 参数或 git 调用失败。

两级标记：
  FAIL 专供脚手架：__debug / TEMP_ / TEMPORARY / REMOVE_ME / debugger / console.debug /
       hilog.debug / PROBE（按词边界，PROBE_TIMEOUT_MS 这种正常常量不算）。
  WARN 有合法用途但值得注意的是：DEBUG_ 前缀 / PROBE_ 前缀 / XXX 前缀 / 测试用 / 临时。

单行豁免：该行含 debug-leftover-ok 即跳过，输出里记一行「豁免」。用它写清
「这一处有意保留、用途是什么」，不要用它批量糊过去。
"""
import argparse
import io
import json
import os
import re
import subprocess
import sys

DEFAULT_PATHS = [
    "entry/src/main/ets",
    "scripts",
]
SELF = os.path.normpath("scripts/debug-leftover-check.py")
EXTENSIONS = (".ets", ".ts", ".py", ".sh", ".json5")

STRICT = [
    (r"\bPROBE\b", "PROBE"),
    (r"__debug", "__debug"),
    (r"TEMP_", "TEMP_"),
    (r"\bTEMPORARY\b", "TEMPORARY"),
    (r"REMOVE_ME", "REMOVE_ME"),
    (r"\bdebugger\b", "debugger"),
    (r"console\.debug", "console.debug"),
    (r"hilog\.debug", "hilog.debug"),
]
LOOSE = [
    (r"DEBUG_", "DEBUG_"),
    (r"PROBE_", "PROBE_"),
    (r"\bXXX", "XXX"),
]
WORDY = [
    (r"测试用", "测试用"),
    (r"临时", "临时"),
]
WORDY_ENABLED = False
EXEMPT = "debug-leftover-ok"


def git(args, cwd):
    # 不用 PIPE：本机沙箱会拦 CreatePipe（PermissionError WinError 5），改用临时文件句柄接输出。
    import tempfile
    fo = tempfile.NamedTemporaryFile(delete=False)
    fo.close()
    fe = tempfile.NamedTemporaryFile(delete=False)
    fe.close()
    try:
        with open(fo.name, "wb") as out_handle, open(fe.name, "wb") as err_handle:
            proc = subprocess.run(["git"] + args, cwd=cwd, stdout=out_handle, stderr=err_handle)
        with io.open(fo.name, "rb") as fh:
            out = fh.read().decode("utf-8", "replace")
        with io.open(fe.name, "rb") as fh:
            err = fh.read().decode("utf-8", "replace")
    finally:
        for tmp in (fo.name, fe.name):
            try:
                os.unlink(tmp)
            except OSError:
                pass
    if proc.returncode != 0:
        raise RuntimeError("git " + " ".join(args) + " 失败：" + err.strip())
    return out


def repo_root(start):
    return git(["rev-parse", "--show-toplevel"], start).strip().replace("/", os.sep)


def want_file(path, paths):
    norm = path.replace(os.sep, "/")
    if norm == SELF.replace(os.sep, "/"):
        return False
    if "/ohosTest/" in norm or norm.startswith("entry/build/") or "/node_modules/" in norm:
        return False
    if "/__pycache__/" in norm:
        return False
    if not norm.endswith(EXTENSIONS):
        return False
    return any(norm == p or norm.startswith(p.rstrip("/") + "/") for p in paths)


def scan_line(text, strict, loose):
    hits = []
    for pat, name in strict:
        if re.search(pat, text):
            hits.append(("FAIL", name))
    for pat, name in loose:
        if re.search(pat, text):
            hits.append(("WARN", name))
    if WORDY_ENABLED:
        for pat, name in WORDY:
            if re.search(pat, text):
                hits.append(("INFO", name))
    return hits


def parse_diff(text, paths):
    rows = []
    path = None
    lineno = 0
    for raw in text.split(chr(10)):
        if raw.startswith("+++ b/"):
            path = raw[6:].strip()
            continue
        if raw.startswith("+++ /dev/null"):
            path = None
            continue
        if raw.startswith("@@"):
            m = re.match(r"@@ -[0-9]+(?:,[0-9]+)? \+([0-9]+)(?:,[0-9]+)? @@", raw)
            lineno = int(m.group(1)) if m else 0
            continue
        if path is None or not raw.startswith("+"):
            continue
        if not want_file(path, paths):
            lineno += 1
            continue
        rows.append((path, lineno, raw[1:]))
        lineno += 1
    return rows


def untracked_rows(root, paths):
    out = git(["ls-files", "--others", "--exclude-standard"], root)
    rows = []
    for rel in out.split(chr(10)):
        rel = rel.strip().replace(chr(92), "/")
        if not rel or not want_file(rel, paths):
            continue
        full = os.path.join(root, rel.replace("/", os.sep))
        try:
            with io.open(full, encoding="utf-8", errors="replace") as fh:
                for i, line in enumerate(fh.read().split(chr(10)), 1):
                    rows.append((rel, i, line))
        except OSError:
            continue
    return rows


def all_rows(root, paths):
    out = git(["ls-files"], root)
    rows = []
    for rel in out.split(chr(10)):
        rel = rel.strip()
        norm = rel.replace(os.sep, "/")
        if not norm or not want_file(norm, paths):
            continue
        full = os.path.join(root, rel.replace("/", os.sep))
        try:
            with io.open(full, encoding="utf-8", errors="replace") as fh:
                for i, line in enumerate(fh.read().split(chr(10)), 1):
                    rows.append((norm, i, line))
        except OSError:
            continue
    return rows


def report(rows, show_location):
    fails = warns = exempt = infos = 0
    for path, lineno, text in rows:
        hits = scan_line(text, STRICT, LOOSE)
        if not hits:
            continue
        if EXEMPT in text:
            exempt += 1
            if show_location:
                print("EXEMPT %s:%d  %s" % (path, lineno, text.strip()[:90]))
            continue
        for level, name in hits:
            if level == "FAIL":
                fails += 1
            elif level == "INFO":
                infos += 1
            else:
                warns += 1
            if show_location:
                print("%-6s %s:%d  %-13s %s" % (level, path, lineno, name, text.strip()[:90]))
    return fails, warns, exempt, infos


def main():
    ap = argparse.ArgumentParser(description="改造式测试的残留检查（只看本次改动新增的行）")
    ap.add_argument("--staged", action="store_true", help="只看暂存区（提交前用）")
    ap.add_argument("--base", help="从某个提交算起的全部改动，默认 HEAD")
    ap.add_argument("--all", action="store_true", help="扫全仓，只做基线对比")
    ap.add_argument("--baseline", default="tmp/debug-leftover-baseline.json", help="全仓基线文件")
    ap.add_argument("--save-baseline", action="store_true", help="把当前全仓计数写进基线")
    ap.add_argument("--path", action="append", help="限定扫描路径，可重复")
    ap.add_argument("--repo", default=".", help="仓库根，默认当前目录")
    ap.add_argument("--quiet", action="store_true", help="只打印合计")
    ap.add_argument("--wordy", action="store_true", help="连中文业务词（临时 / 测试用）一起提示，噪音大")
    args = ap.parse_args()

    try:
        root = repo_root(args.repo)
    except RuntimeError as exc:
        print(str(exc))
        return 2
    global WORDY_ENABLED
    WORDY_ENABLED = args.wordy
    paths = [p.replace(os.sep, "/") for p in (args.path or DEFAULT_PATHS)]

    if args.all:
        rows = all_rows(root, paths)
        fails, warns, exempt, infos = report(rows, False)
        print("全仓：扫描 %d 行，FAIL %d / WARN %d / 豁免 %d / 其他 %d" % (len(rows), fails, warns, exempt, infos))
        baseline_path = os.path.join(root, args.baseline.replace("/", os.sep))
        if args.save_baseline:
            os.makedirs(os.path.dirname(baseline_path) or ".", exist_ok=True)
            with io.open(baseline_path, "w", encoding="utf-8", newline="") as fh:
                fh.write(json.dumps({"FAIL": fails, "WARN": warns}, ensure_ascii=False, indent=2))
            print("基线已写入 %s" % args.baseline)
            if fails:
                print("注意：基线本身含 %d 处 FAIL 级命中，等于把它们永久豁免了；先清掉再存基线。" % fails)
            return 0
        if not os.path.exists(baseline_path):
            print("没有基线 %s；只打印计数。要立基线用 --save-baseline。" % args.baseline)
            return 0
        with io.open(baseline_path, encoding="utf-8") as fh:
            base = json.load(fh)
        grew = fails - int(base.get("FAIL", 0))
        print("基线 FAIL %d / WARN %d，本次 FAIL %d / WARN %d" % (
            int(base.get("FAIL", 0)), int(base.get("WARN", 0)), fails, warns))
        if grew > 0:
            print("FAIL：严格命中比基线多 %d 处。" % grew)
            return 1
        return 0

    if args.staged:
        diff_args = ["diff", "--cached", "--unified=0", "--no-color"]
        label = "暂存区"
    else:
        base = args.base or "HEAD"
        diff_args = ["diff", base, "--unified=0", "--no-color"]
        label = "相对 " + base

    try:
        diff_text = git(diff_args, root)
    except RuntimeError as exc:
        print(str(exc))
        return 2
    rows = parse_diff(diff_text, paths)
    rows = rows + untracked_rows(root, paths) if not args.staged else rows
    fails, warns, exempt, infos = report(rows, not args.quiet)
    scope = "、".join(p.strip("/") for p in paths)
    print("%s 新增 %d 行（扫描 %s）：FAIL %d / WARN %d / 豁免 %d / 其他 %d" % (label, len(rows), scope, fails, warns, exempt, infos))
    if not rows and args.staged:
        print("暂存区在扫描范围内没有改动；若刚 add 的是文档，这是正常结果。")
    if fails:
        print("FAIL：新增行里有调试脚手架。删掉或改回原值；确属有意保留的，补 debug-leftover-ok 并写清用途。")
        return 1
    if warns:
        print("WARN：有值得看一眼的词，不阻断。")
    return 0


if __name__ == "__main__":
    sys.exit(main())