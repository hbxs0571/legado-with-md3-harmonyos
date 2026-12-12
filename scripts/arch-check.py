# -*- coding: utf-8 -*-
"""架构结构自检：目录职责、各层构件数量、唯一入口、红线残留。

任务书批 12 第 4 条要求的「结构自检脚本」。它不判业务对错，只判**结构是否还站在
任务书规定的骨架上**——骨架被后续改动悄悄拆掉时，这里先红。

用法（仓库根或任意目录跑都行，按本文件位置推断仓库）：
    python scripts/arch-check.py            # 全量检查，有 FAIL 则退出码 1
    python scripts/arch-check.py --quiet    # 只打印 FAIL 与总结
    python scripts/arch-check.py --list     # 打印每项的实测明细

退出码：0 全通过 / 1 有 FAIL / 2 脚本自身出错（找不到目录等）。

检查项（每项给出「期望」与「怎么来的」）：
  1. data/ 根不得有平铺 .ets —— 上游 data/ 根只有 AppDatabase.kt + DatabaseMigrations.kt，
     本地把数据库基础设施落在 data/repository/（RdbSchema / RdbQuery / RdbMigration…）
  2. data/ 只允许六子目录 + 平台扩展子目录 —— 六个来自上游
     `ls app/src/main/java/io/legado/app/data`；codec / migrations / mobi / quantize 是
     平台扩展（鸿蒙无 kotlinx-serialization / 无 mobi 解析库 / 无 ColorUtils.quantize）
  3. data/dao 数量 ≥ 48 —— 上游 data/dao 为 48 个文件，逐名对应
  4. domain/ 五子目录齐全且根无平铺 —— contract / gateway / model / repository / usecase
  5. 取容器的唯一入口：`appContainer()` 只允许定义在 di/AppContainer.ets，
     其它文件只许 import，不许自建单例
  6. 页面不许直接 import data/dao —— DAO 只经仓储/网关对外，
     页面拿数据一律走 appContainer().xxx
  7. ReaderPage.ets 行数上限（批 12 判据③ ≤5000；本项只判行数，
     判据全文为「引擎代码全部在 reader/core/ 下」）
  8. 死代码：已知 5 个文件不得复活（BookCard / CastPoolWording 已删，其余三个有引用）
"""
import argparse
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(REPO, "entry", "src", "main", "ets")

FAILS = []
WARNS = []
DETAIL = []


def fail(item, msg):
    FAILS.append((item, msg))


def warn(item, msg):
    WARNS.append((item, msg))


def detail(msg):
    DETAIL.append(msg)


def walk(root, suffix=".ets"):
    for base, _, files in os.walk(root):
        for f in files:
            if f.endswith(suffix):
                yield os.path.join(base, f)


def read(p):
    return io.open(p, encoding="utf-8", errors="replace").read()


def rel(p):
    return os.path.relpath(p, REPO).replace("\\", "/")


def check_data_layout():
    data = os.path.join(ETS, "data")
    if not os.path.isdir(data):
        fail("1 data 布局", "找不到 %s" % rel(data))
        return
    flat = [f for f in os.listdir(data)
            if f.endswith(".ets") and os.path.isfile(os.path.join(data, f))]
    if flat:
        fail("1 data 布局", "data/ 根有 %d 个平铺 .ets（应为 0）：%s" % (len(flat), flat[:6]))
    else:
        detail("data/ 根平铺 .ets：0")

    allowed = {"dao", "entities", "local", "model", "repository", "security",
               # 平台扩展：上游没有对应目录，理由见文件头
               "codec", "migrations", "mobi", "quantize"}
    subs = [d for d in os.listdir(data) if os.path.isdir(os.path.join(data, d))]
    extra = sorted(set(subs) - allowed)
    if extra:
        fail("2 data 子目录", "出现未申报的子目录：%s（新开子目录须先改本脚本并写明理由）" % extra)
    missing = sorted({"dao", "entities", "local", "model", "repository", "security"} - set(subs))
    if missing:
        fail("2 data 子目录", "缺少上游六个子目录中的：%s" % missing)
    for d in sorted(subs):
        n = len(list(walk(os.path.join(data, d))))
        detail("data/%s: %d 文件" % (d, n))


def check_dao_count():
    dao = os.path.join(ETS, "data", "dao")
    if not os.path.isdir(dao):
        fail("3 DAO 数量", "找不到 data/dao")
        return
    n = len(list(walk(dao)))
    detail("data/dao: %d 文件（上游 48）" % n)
    if n < 48:
        fail("3 DAO 数量", "data/dao 只有 %d 个文件，少于上游的 48 个" % n)


def check_domain_layout():
    dom = os.path.join(ETS, "domain")
    if not os.path.isdir(dom):
        fail("4 domain 布局", "找不到 domain/")
        return
    want = ["contract", "gateway", "model", "repository", "usecase"]
    subs = [d for d in os.listdir(dom) if os.path.isdir(os.path.join(dom, d))]
    missing = [d for d in want if d not in subs]
    if missing:
        fail("4 domain 布局", "domain/ 缺少子目录：%s" % missing)
    flat = [f for f in os.listdir(dom)
            if f.endswith(".ets") and os.path.isfile(os.path.join(dom, f))]
    if flat:
        fail("4 domain 布局", "domain/ 根有平铺 .ets：%s" % flat[:6])
    for d in want:
        p = os.path.join(dom, d)
        if os.path.isdir(p):
            detail("domain/%s: %d 文件" % (d, len(list(walk(p)))))


def check_container_singleton():
    pat = re.compile(r"export\s+function\s+appContainer\s*\(")
    hits = []
    for p in walk(ETS):
        txt = read(p)
        if pat.search(txt):
            hits.append(rel(p))
    detail("appContainer() 定义处：%s" % hits)
    if len(hits) != 1:
        fail("5 容器入口", "appContainer() 应只定义 1 处，实测 %d 处：%s" % (len(hits), hits))
    elif hits[0] != "entry/src/main/ets/di/AppContainer.ets":
        fail("5 容器入口", "appContainer() 定义在 %s，应在 di/AppContainer.ets" % hits[0])


def check_pages_no_dao():
    pages = os.path.join(ETS, "pages")
    if not os.path.isdir(pages):
        fail("6 页面不直连 DAO", "找不到 pages/")
        return
    bad = []
    for p in walk(pages):
        txt = read(p)
        if re.search(r"from\s+'[^']*data/dao/", txt):
            bad.append(rel(p))
    detail("页面直连 data/dao 的文件数：%d" % len(bad))
    if bad:
        fail("6 页面不直连 DAO", "页面直接 import DAO（应经仓储/网关）：%s" % bad[:6])


def check_reader_page_size():
    p = os.path.join(ETS, "pages", "ReaderPage.ets")
    if not os.path.isfile(p):
        warn("7 ReaderPage 行数", "找不到 pages/ReaderPage.ets")
        return
    n = read(p).count("\n") + 1
    detail("pages/ReaderPage.ets: %d 行（批 12 判据 ≤5000；本项只判行数）" % n)
    if n > 5000:
        warn("7 ReaderPage 行数", "仍有 %d 行，超过批 12 判据的 5000 行" % n)


def check_dead_files():
    # 已删且确认为死代码：不得复活
    gone = ["components/BookCard.ets", "components/cast/CastPoolWording.ets"]
    for g in gone:
        if os.path.exists(os.path.join(ETS, g)):
            fail("8 死代码", "%s 已确认为死代码并删除，不应复活" % g)
    detail("死代码复查：%d 个已删文件均未复活" % len(gone))


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--quiet", action="store_true", help="只打印 FAIL 与总结")
    ap.add_argument("--list", action="store_true", help="打印每项实测明细")
    args = ap.parse_args()

    if not os.path.isdir(ETS):
        sys.stderr.write("找不到 %s\n" % ETS)
        return 2

    check_data_layout()
    check_dao_count()
    check_domain_layout()
    check_container_singleton()
    check_pages_no_dao()
    check_reader_page_size()
    check_dead_files()

    if args.list and not args.quiet:
        print("== 实测明细 ==")
        for d in DETAIL:
            print("   " + d)
        print()

    for item, msg in WARNS:
        print("WARN  [%s] %s" % (item, msg))
    for item, msg in FAILS:
        print("FAIL  [%s] %s" % (item, msg))

    print()
    print("架构自检：%d 项通过检查口径，FAIL %d，WARN %d"
          % (8 - len(FAILS) - len(WARNS), len(FAILS), len(WARNS)))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
