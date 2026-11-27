#!/usr/bin/env python3
# 解析 uitest dumpLayout 的 JSON：把「控件身份 + 精确坐标」从树里取出来，
# 供 scripts/emu.sh 的 tree / tap / tap-text 使用。
# 用法与坑见 docs/EMULATOR.md 的「控件树取坐标」一节。
#
# 为什么要有它：截图目测坐标点不准（点色块要落进 56x56 才算命中），
# 而 dumpLayout 的节点带 bounds，是设备像素，取中心就精确。
# 图标按钮在树里可能没有 text/description（已验证），所以另给了 keys 子命令
# 打印实际存在的属性名，字段对不上时先用它校准，不要靠猜。
import io
import json
import os
import sys

BOUNDS_KEYS = ('bounds', 'boundsRect', 'rect')
LABEL_KEYS = ('text', 'description', 'desc', 'content', 'hint', 'key', 'title')
CLICK_KEYS = ('clickable', 'enabled')


def die(msg, code=1):
    sys.stdout.flush()
    sys.stderr.write(msg + chr(10))
    raise SystemExit(code)


def load(path):
    if not os.path.isfile(path):
        die('找不到布局文件: %s' % path)
    try:
        with open(path, 'rb') as f:
            raw = f.read().decode('utf-8', 'replace')
    except OSError as e:
        die('读不了布局文件: %s' % e)
    start = raw.find('{')
    if start < 0:
        die('布局文件里没有 JSON 对象（hdc 输出可能为空或报错）')
    try:
        return json.loads(raw[start:])
    except ValueError as e:
        die('布局 JSON 解析失败: %s' % e)


def find_tree(root):
    """dumpLayout 的根可能是 {attributes, children}，也可能被包了一层。"""
    if isinstance(root, dict) and ('children' in root or 'attributes' in root):
        return root
    if isinstance(root, dict):
        for value in root.values():
            hit = find_tree(value) if isinstance(value, dict) else None
            if hit is not None:
                return hit
    return None


def parse_bounds(value):
    """支持 '[x1,y1][x2,y2]'、'x1,y1,x2,y2'、[x1,y1,x2,y2]、{left,top,right,bottom}。"""
    if value is None:
        return None
    if isinstance(value, dict):
        keys = ('left', 'top', 'right', 'bottom')
        if all(k in value for k in keys):
            try:
                return tuple(int(float(value[k])) for k in keys)
            except (TypeError, ValueError):
                return None
        return None
    if isinstance(value, (list, tuple)) and len(value) == 4:
        try:
            return tuple(int(float(v)) for v in value)
        except (TypeError, ValueError):
            return None
    if isinstance(value, str):
        digits = value
        for ch in '[](){}':
            digits = digits.replace(ch, ',')
        parts = [p.strip() for p in digits.split(',') if p.strip()]
        nums = []
        for p in parts:
            try:
                nums.append(int(float(p)))
            except ValueError:
                return None
        if len(nums) == 4:
            return tuple(nums)
    return None


def walk(root):
    """按前序展开，返回 [{depth, parent, attrs}]。"""
    out = []
    stack = [(root, -1, 0)]
    while stack:
        node, parent, depth = stack.pop()
        if not isinstance(node, dict):
            continue
        attrs = node.get('attributes')
        if not isinstance(attrs, dict):
            attrs = node if parent < 0 else {}
        idx = len(out)
        out.append({'depth': depth, 'parent': parent, 'attrs': attrs})
        kids = node.get('children')
        if isinstance(kids, list):
            for kid in reversed(kids):
                stack.append((kid, idx, depth + 1))
    return out


def first(attrs, keys):
    for k in keys:
        v = attrs.get(k)
        if isinstance(v, str) and v.strip():
            return v.strip()
        if isinstance(v, (int, float)):
            return str(v)
    return ''


def bounds_of(attrs):
    for k in BOUNDS_KEYS:
        box = parse_bounds(attrs.get(k))
        if box:
            return box
    return None


def is_clickable(attrs):
    v = attrs.get('clickable')
    if v is None:
        return False
    return str(v).strip().lower() == 'true'


def label_of(attrs):
    return first(attrs, LABEL_KEYS)


def type_of(attrs):
    return first(attrs, ('type', 'componentType', 'className', '@type'))


def nodes_with_boxes(root):
    nodes = walk(root)
    keep = []
    for i, n in enumerate(nodes):
        box = bounds_of(n['attrs'])
        if not box:
            continue
        n['idx'] = i
        n['box'] = box
        n['label'] = label_of(n['attrs'])
        n['type'] = type_of(n['attrs'])
        n['clickable'] = is_clickable(n['attrs'])
        keep.append(n)
    return keep


def center_of(box):
    l, t, r, b = box
    return ((l + r) // 2, (t + b) // 2)


def fmt_box(box):
    return '[%d,%d][%d,%d]' % box


def attr_keys(keep):
    seen = {}
    for n in keep:
        for k, v in n['attrs'].items():
            if k not in seen:
                seen[k] = str(v)[:40]
    return seen


def cmd_keys(path):
    root = find_tree(load(path))
    if root is None:
        die('没有找到控件树根节点')
    keep = nodes_with_boxes(root)
    print('节点 %d 个（带 bounds 的）' % len(keep))
    for k in sorted(attr_keys(keep)):
        print('  %-22s 示例: %s' % (k, attr_keys(keep)[k]))
    return 0


def cmd_list(path, show_all=False):
    root = find_tree(load(path))
    if root is None:
        die('没有找到控件树根节点')
    keep = nodes_with_boxes(root)
    rows = [n for n in keep if (show_all or n['clickable'] or n['label'])]
    if not rows:
        print('可点节点 0 个 —— 这个页面可能全用图片/自绘；先跑 emu.sh tree --keys 看实际字段')
        return 0
    print('可点/有字节点 %d 个（共 %d 个带 bounds 的节点）' % (len(rows), len(keep)))
    for i, n in enumerate(rows):
        print('%3d  %-14s %-24s %-26s %s' % (
            i,
            n['type'][:14] or '-',
            (n['label'] or '-')[:24],
            fmt_box(n['box']),
            'C' if n['clickable'] else '',
        ))
    return 0


def select(rows, text, contains, occurrence):
    if not text:
        return rows
    exact = [n for n in rows if n['label'] == text]
    pool = exact if exact else [n for n in rows if text in n['label']]
    if not pool and contains:
        pool = [n for n in rows if text.lower() in n['label'].lower()]
    return pool


def resolve_target(rows, all_nodes, index=None, text=None, contains=False, occurrence=None):
    """在已解析的 rows 里定位目标：序号/文字 -> 可点祖先 -> 中心点。
    返回 (node, 命中的原始 label, (cx, cy))。pick 与 pickseq 共用，避免两份实现走偏。"""
    if index is not None:
        if index < 0 or index >= len(rows):
            die('序号 %d 超出范围（0..%d），先跑 emu.sh tree 看清单' % (index, len(rows) - 1), 3)
        target = rows[index]
    else:
        pool = select(rows, text, contains, occurrence)
        if not pool:
            die('没找到文字「%s」；先跑 emu.sh tree --all 看这一屏有哪些字' % text, 3)
        if len(pool) > 1 and occurrence is None:
            print('命中 %d 个，未指定 --occurrence，拒绝猜：' % len(pool))
            for i, n in enumerate(pool):
                print('  [%d] %s %s %s' % (i, n['type'] or '-', n['label'][:30], fmt_box(n['box'])))
            die('请加 --occurrence N，或用 emu.sh tap <序号>', 4)
        # occurrence 为 None 表示没指定：此时 pool 只有一个，取它。
        # 显式传 0 表示「取第一个」，两者不能混为一谈 —— 曾经共用 0 当哨兵，
        # 结果第一项永远选不中（tap-text 传 --occurrence 0 仍报「未指定」）。
        if occurrence is None:
            target = pool[0]
        else:
            target = pool[occurrence if occurrence < len(pool) else len(pool) - 1]
    node = target
    box = node['box']
    if not node['clickable']:
        # 命中的多是内层 Text，可点的是外层容器：沿父链上溯找第一个可点且有 bounds 的祖先。
        cur = node['parent']
        seen = 0
        while cur is not None and cur >= 0 and seen < 20:
            cand = all_nodes[cur:cur + 1]
            if cand:
                attrs = cand[0]['attrs']
                cbox = bounds_of(attrs)
                if is_clickable(attrs) and cbox:
                    node = {'type': type_of(attrs), 'label': label_of(attrs), 'clickable': True, 'box': cbox}
                    box = cbox
                    break
                cur = cand[0]['parent']
            seen += 1
    return node, target['label'], center_of(box)

def cmd_pick(path, index=None, text=None, contains=False, occurrence=None, show_all=False):
    root = find_tree(load(path))
    if root is None:
        die('没有找到控件树根节点')
    all_nodes = walk(root)
    keep = nodes_with_boxes(root)
    rows = [n for n in keep if (show_all or n['clickable'] or n['label'])]
    node, matched_label, (cx, cy) = resolve_target(rows, all_nodes, index, text, contains, occurrence)
    box = node['box']
    print('目标: %s %s %s %s' % (node['type'] or '-', node['label'] or '-', fmt_box(box), 'C' if node['clickable'] else '非可点'))
    print('LABEL %s' % (matched_label or '',))
    print('CENTER %d %d' % (cx, cy))
    print('BOUNDS %d %d %d %d' % box)
    return 0

def label_multiset(root):
    keep = nodes_with_boxes(root) if root is not None else []
    items = {}
    for n in keep:
        if n['label']:
            items[n['label']] = items.get(n['label'], 0) + 1
    return items


def cmd_verify(pre_path, post_path, text=None):
    pre = label_multiset(find_tree(load(pre_path)))
    post = label_multiset(find_tree(load(post_path)))
    if text:
        exact_before, exact_after = pre.get(text, 0), post.get(text, 0)
        any_before = sum(v for k, v in pre.items() if text in k)
        any_after = sum(v for k, v in post.items() if text in k)
        print('目标「%s」: 精确 前 %d → 后 %d；含此文字 前 %d → 后 %d'
              % (text, exact_before, exact_after, any_before, any_after))
        if exact_before and not exact_after:
            print('判定: 精确命中已消失（页面变了，动作生效）')
        elif exact_before and exact_after:
            print('判定: 精确命中仍在（可能没点中，或这项本来就不随动作变化）')
        else:
            print('判定: 点击前就没精确命中，选择器可能没对上（改用 --contains）')
    added = [(k, post[k]) for k in post if k not in pre]
    if added:
        print('新出现的文字（前 8 条）:')
        for k, v in added[:8]:
            print('  + %s%s' % (k[:40], '' if v == 1 else ' x%d' % v))
    removed = [(k, pre[k]) for k in pre if k not in post]
    if removed:
        print('消失的文字（前 8 条）:')
        for k, v in removed[:8]:
            print('  - %s%s' % (k[:40], '' if v == 1 else ' x%d' % v))
    return 0


EXTERNAL_CMDS = ('pickseq', 'routeadd', 'routeshow', 'routecheck', 'shotdiff')


def cmd_shotdiff(a_path, b_path, thr=16, min_ratio=0.0005):
    """比较两张截图：先回答「屏幕到底变没变」，再谈变对了没有。"""
    try:
        from PIL import Image, ImageChops
    except Exception:
        die('shotdiff 需要 Pillow：python -m pip install pillow')
    for p in (a_path, b_path):
        if not os.path.isfile(p):
            die('找不到图片: %s' % p)
    a = Image.open(a_path).convert('RGB')
    b = Image.open(b_path).convert('RGB')
    print('SHOT A %dx%d' % a.size)
    print('SHOT B %dx%d' % b.size)
    if a.size != b.size:
        print('DIFF 尺寸不同，屏幕确实变了')
        print('CHANGED yes')
        return 0
    total = a.size[0] * a.size[1]
    diff = ImageChops.difference(a, b).convert('L')
    box = diff.getbbox()
    if box is None:
        print('DIFF 像素 0 / %d = 0.000%%' % total)
        print('CHANGED no')
        return 4
    hist = diff.histogram()
    n = sum(hist[thr + 1:])
    ratio = n / float(total)
    print('DIFF 像素 %d / %d = %.3f%%（灰度差 > %d 才计）' % (n, total, ratio * 100.0, thr))
    changed = ratio >= min_ratio
    if changed:
        print('BBOX %d %d %d %d' % box)
    print('CHANGED %s' % ('yes' if changed else 'no'))
    return 0 if changed else 4

def cmd_pickseq(path, specs, show_all=False):
    """一次读一棵树，按顺序解析多个目标，每行一个 STEP。
    省的是「每验一个点就 dump 一次树」的往返：同一屏的点位一次算齐。"""
    root = find_tree(load(path))
    if root is None:
        die('没有找到控件树根节点')
    all_nodes = walk(root)
    keep = nodes_with_boxes(root)
    rows = [n for n in keep if (show_all or n['clickable'] or n['label'])]
    bad = 0
    for i, (kind, val) in enumerate(specs, 1):
        try:
            if kind == 'index':
                node, label, (cx, cy) = resolve_target(rows, all_nodes, index=val)
                print('STEP %d INDEX %s CENTER %d %d LABEL %s' % (i, val, cx, cy, label or '-'))
            else:
                node, label, (cx, cy) = resolve_target(rows, all_nodes, text=val)
                print('STEP %d TEXT %s CENTER %d %d LABEL %s' % (i, val, cx, cy, label or '-'))
        except SystemExit:
            print('STEP %d MISSING %s' % (i, val))
            bad += 1
    return 3 if bad else 0


def route_load(path, required=False):
    """读路径文件；required=True 时文件不存在直接报错（show/check 用），add 则当新文件。"""
    if not os.path.exists(path):
        if required:
            die('路径文件不存在：%s' % path, 3)
        return {'version': 1, 'steps': []}
    with io.open(path, encoding='utf-8') as f:
        data = json.load(f)
    if not isinstance(data, dict) or not isinstance(data.get('steps'), list):
        die('路径文件格式不对：期望 steps 数组，文件 %s' % path, 2)
    return data


def route_save(path, data):
    d = os.path.dirname(path)
    if d and not os.path.isdir(d):
        os.makedirs(d)
    with io.open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(json.dumps(data, ensure_ascii=False, indent=1) + chr(10))


def cmd_route_add(path, label=None, index=None):
    """点中一步就记一步：文字优先 —— 序号随屏幕内容错位，文字回放才稳。"""
    import datetime
    if not label and index is None:
        die('routeadd 至少要 --label 或 --index', 2)
    data = route_load(path)
    step = {}
    if label:
        step['label'] = label
    if index is not None:
        step['index'] = index
    data['steps'].append(step)
    data['updated'] = datetime.datetime.now().astimezone().isoformat(timespec='seconds')
    route_save(path, data)
    print('已记录第 %d 步: %s' % (len(data['steps']), json.dumps(step, ensure_ascii=False)))
    return 0


def cmd_route_show(path, machine=False):
    data = route_load(path, required=True)
    steps = data.get('steps') or []
    if machine:
        for i, st in enumerate(steps, 1):
            if st.get('label'):
                print('STEP %d text %s' % (i, st['label']))
            else:
                print('STEP %d index %s' % (i, st.get('index')))
        return 0
    name = data.get('name') or os.path.basename(path)
    print('%s：%d 步（更新于 %s）' % (name, len(steps), data.get('updated') or '-'))
    for i, st in enumerate(steps, 1):
        if st.get('label'):
            print('  %d. 点文字「%s」' % (i, st['label']))
        else:
            print('  %d. 点序号 %s' % (i, st.get('index')))
    return 0


def cmd_route_check(path):
    data = route_load(path, required=True)
    steps = data.get('steps') or []
    bad = 0
    if not steps:
        print('路径为空')
        return 3
    for i, st in enumerate(steps, 1):
        if not isinstance(st, dict):
            print('第 %d 步不是对象' % i)
            bad += 1
            continue
        if not st.get('label') and st.get('index') is None:
            print('第 %d 步既没有 label 也没有 index' % i)
            bad += 1
    print('步数 %d，问题 %d' % (len(steps), bad))
    return 0 if not bad else 3


def dispatch_ext(cmd, args):
    """pickseq / route* / shotdiff 的参数在各自分支里解析，不走下面那套扁平解析。"""
    if cmd == 'shotdiff':
        thr = 16
        min_ratio = 0.0005
        files = []
        i = 0
        while i < len(args):
            a = args[i]
            if a == '--thr':
                i += 1
                thr = int(args[i])
            elif a == '--min':
                i += 1
                min_ratio = float(args[i])
            else:
                files.append(a)
            i += 1
        if len(files) != 2:
            die('用法: shotdiff A.jpeg B.jpeg [--min 0.0005] [--thr 16]', 2)
        return cmd_shotdiff(files[0], files[1], thr, min_ratio)
    rest = []
    specs = []
    label = None
    index = None
    machine = False
    show_all = False
    i = 0
    while i < len(args):
        a = args[i]
        if a == '--index' and cmd == 'pickseq':
            i += 1
            specs.append(('index', int(args[i])))
        elif a == '--text' and cmd == 'pickseq':
            i += 1
            specs.append(('text', args[i]))
        elif a == '--index':
            i += 1
            index = int(args[i])
        elif a == '--label':
            i += 1
            label = args[i]
        elif a == '--machine':
            machine = True
        elif a == '--all':
            show_all = True
        else:
            rest.append(a)
        i += 1
    if not rest:
        die('%s 需要文件路径' % cmd, 2)
    if cmd == 'pickseq':
        if not specs:
            die('pickseq 至少要一个 --index 或 --text', 2)
        return cmd_pickseq(rest[0], specs, show_all)
    if cmd == 'routeadd':
        return cmd_route_add(rest[0], label, index)
    if cmd == 'routeshow':
        return cmd_route_show(rest[0], machine)
    if cmd == 'routecheck':
        return cmd_route_check(rest[0])
    die('未知子命令: %s' % cmd, 2)

def main(argv):
    if len(argv) < 2:
        die('用法: emu-nav.py <keys|list|pick|pickseq|verify|shotdiff|routeadd|routeshow|routecheck> ...', 2)
    cmd = argv[1]
    args = argv[2:]
    index = text = None
    contains = False
    show_all = False
    occurrence = None
    rest = []
    i = 0
    while i < len(args):
        a = args[i]
        if a == '--index':
            i += 1
            index = int(args[i])
        elif a == '--text':
            i += 1
            text = args[i]
        elif a == '--contains':
            contains = True
        elif a == '--all':
            show_all = True
        elif a == '--occurrence':
            i += 1
            occurrence = int(args[i])
        else:
            rest.append(a)
        i += 1
    if cmd in EXTERNAL_CMDS:
        return dispatch_ext(cmd, argv[2:])
    if cmd == 'keys':
        return cmd_keys(rest[0])
    if cmd == 'list':
        return cmd_list(rest[0], show_all)
    if cmd == 'pick':
        return cmd_pick(rest[0], index, text, contains, occurrence, show_all)
    if cmd == 'verify':
        return cmd_verify(rest[0], rest[1], text)
    die('未知子命令: %s' % cmd, 2)


if __name__ == '__main__':
    try:
        sys.stdout.reconfigure(encoding='utf-8')
    except Exception:
        pass
    sys.exit(main(sys.argv))