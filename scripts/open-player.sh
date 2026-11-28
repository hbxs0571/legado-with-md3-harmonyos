#!/usr/bin/env bash
# 到朗读播放页：一条命令走完全程，替代手点坐标。
#
# 为什么要有它：H-17 形变宿主每次回归都要「书架→点书→呼菜单→点朗读」四步，
# 书架顺序每次重启都变，手点坐标既慢又会点进「缺正文」的书。这里全部按标识/文字定位。
#
# 依赖：阅读菜单底栏按钮带 `.id('reader_action_<kind>')`（`ReaderPage.ets` 的
# `ReaderBottomAction`），因为 `uitest dumpLayout` 不导出 accessibilityText，
# 纯图标按钮只有 id 能被 `scripts/emu-nav.py` 的 LABEL_KEYS 命中。
#
# 用法：
#   bash scripts/open-player.sh               # 走完整路径到播放页
#   bash scripts/open-player.sh --book 书名    # 指定书（默认挑第一本非「缺正文」的）
#   bash scripts/open-player.sh --keep-menu    # 只呼出阅读菜单，不进播放页
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EMU="$SCRIPT_DIR/emu.sh"
export EMU_SESSION="${EMU_SESSION:-lead}"

BOOK=""
KEEP_MENU=0
while [ $# -gt 0 ]; do
  case "$1" in
    --book)      BOOK="${2:-}"; shift 2 ;;
    --keep-menu) KEEP_MENU=1; shift ;;
    -h|--help)   sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "不认识的参数: $1" >&2; exit 2 ;;
  esac
done

step() { printf '\n== %s ==\n' "$1"; }

# 是否停在书架。
# 判据来源：`BookshelfPage` 的书架根 Stack 带 `.id('bookshelf_root')`；dump 树会导出 id。
# 早期版本看「当前分组」，但书架首屏实际只渲染「书架 / 全部 / 书名」，没有那串文字。
on_shelf() {
  # 实测书架首屏的稳定标识：页标题「书架」+ 分组名「全部」同时出现。
  # （`uitest dumpLayout` 不导出自定义 .id 之外的语义，书架根节点也没有 .id。）
  local out
  out="$(bash "$EMU" tree 2>/dev/null)"
  printf '%s' "$out" | grep -q 'Text *书架' && printf '%s' "$out" | grep -q 'Text *全部'
}

# 1) 回书架：连按返回直到出现「当前分组」。最多 4 次，防死循环。
step "回书架"
for _ in 1 2 3 4; do
  if on_shelf; then break; fi
  "D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe" \
    shell "uitest uiInput keyEvent Back" >/dev/null 2>&1
  sleep 2
done
if ! on_shelf; then
  echo "回不到书架 —— 先 bash scripts/emu.sh status 看设备，或手动回书架后重试" >&2
  exit 1
fi

# 2) 选一本能真正进正文的书。
#    书架标签不可靠：有的书没有「缺正文」角标，点进去仍是「已恢复书目与阅读位置，
#    缺少正文文件」详情页。所以判据不是看书架标签，而是点进去后校验树上有没有
#    `reader_root_stack`（阅读页根 Stack 的 .id），失败就退回书架换下一本。
step "挑书"
HDC_BIN="D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
back_to_shelf() {
  for _ in 1 2 3 4; do
    on_shelf && return 0
    "$HDC_BIN" shell "uitest uiInput keyEvent Back" >/dev/null 2>&1
    sleep 2
  done
  return 1
}

in_reader() { bash "$EMU" tree 2>/dev/null | grep -q 'reader_root_stack'; }

if [ -n "$BOOK" ]; then
  CANDIDATES="$BOOK"
else
  # 候选顺序：先排除带「缺正文」/「已加密」的行，其余按书架顺序逐本试。
  TREE_TMP="$(mktemp)"
  bash "$EMU" tree > "$TREE_TMP" 2>&1
  CANDIDATES=$(python -c "
import io, re, sys
sys.stdout.reconfigure(encoding='utf-8')
# 行格式：'  7  Column         清冷美人沦为帝王笼中雀              [42,654][422,1362]         C'
# 书名里可能有空格（'15, 分卷卷验证'），所以不能用 split 取第三段——要取
# 'Column' 之后到最后一个 '[' 之前的整段。
pat = re.compile(r'^\s*\d+\s+(\S+)\s+(.*?)\s*\[[^\]]*\]\s*\[')
for line in io.open(sys.argv[1], encoding='utf-8', errors='replace'):
    m = pat.match(line)
    if not m:
        continue
    typ, label = m.group(1), m.group(2).strip()
    if typ != 'Column':
        continue
    if not label or label == '-' or '缺正文' in label or '已加密' in label:
        continue
    print(label)
" "$TREE_TMP")
  rm -f "$TREE_TMP"
fi
[ -n "$CANDIDATES" ] || { echo "书架里没有候选书" >&2; exit 1; }

OPENED=""
while IFS= read -r cand; do
  [ -n "$cand" ] || continue
  echo "试：$cand"
  bash "$EMU" tap-text "$cand" --occurrence 0 >/dev/null 2>&1
  sleep 6
  if in_reader; then OPENED="$cand"; break; fi
  echo "  进的是详情页，换下一本"
  back_to_shelf || { echo "退不回书架" >&2; exit 1; }
done <<EOF
$CANDIDATES
EOF
[ -n "$OPENED" ] || { echo "试完候选书都没进到阅读页" >&2; exit 1; }
step "已开书：$OPENED"

# 3) 呼出阅读菜单：点正文中央。已经在阅读页时点一次即可。
step "呼出阅读菜单"
"$HDC_BIN" shell "uitest uiInput click 640 1400" >/dev/null 2>&1
sleep 2

if ! bash "$EMU" tree 2>/dev/null | grep -q 'reader_action_'; then
  echo "菜单没呼出来（底栏按钮不在屏上）" >&2
  bash "$EMU" tree >&2
  exit 1
fi
echo "菜单已展开"

[ "$KEEP_MENU" = "1" ] && exit 0

# 4) 点朗读：底栏第 4 个，带 id `reader_action_voice`。
#    **这一步只到「朗读设置」页，不是播放页** —— 上游这个按钮开的是朗读面板/设置，
#    播放页（听书界面）是那个页面底栏的第 5 项。早期版本把这里写成「进朗读播放页」，
#    判据又用「音色」（朗读设置页的页签「引擎与音色」里也有），于是每次都要人再补点一步。
step "进朗读设置"
bash "$EMU" tap-text "reader_action_voice" --occurrence 0 2>&1 | tail -3
sleep 4

# 朗读设置页的判据：底栏五格里有「主菜单 / 后台」，播放页没有这两个词。
if ! bash "$EMU" tree 2>/dev/null | grep -q '主菜单'; then
  echo "没进到朗读设置页。当前屏：" >&2
  bash "$EMU" tree >&2
  exit 1
fi

# 4b) 朗读设置页底栏第 5 项「听书界面」才是播放页入口。
#     若「朗读设置」二级面板（配置面板）还开着，它整屏盖住底栏，必须先用返回箭头关掉，
#     否则点击会落到面板自己的行上（实测点到「忽略音频焦点」）。
step "进朗读播放页（听书界面）"
if bash "$EMU" tree 2>/dev/null | grep -q '默认朗读界面'; then
  echo "配置面板开着，先关掉"
  "$HDC_BIN" shell "uitest uiInput click 94 1056" >/dev/null 2>&1
  sleep 2
fi
bash "$EMU" tap-text "听书界面" --occurrence 0 2>&1 | tail -3
sleep 5

# 播放页判据：宿主背景层 `read_aloud_flow_backdrop` 是播放页独有的 .id。
# 不能用「音色」——朗读设置页的页签「引擎与音色」里也有这个词（早期误判就出在这）。
if bash "$EMU" tree 2>/dev/null | grep -q 'read_aloud_flow_backdrop'; then
  echo "已在朗读播放页"
else
  echo "没进到播放页。当前屏：" >&2
  bash "$EMU" tree >&2
  exit 1
fi
