#!/usr/bin/env bash
# 本机 assembleHap 一键构建脚本。
# DevEco Studio 26.0.0 装在 D 盘；JAVA_HOME 必须指向自带 jbr，否则 PackageHap 报 00308018 spawn java ENOENT。
set -o pipefail

# 两个变量的路径风格必须不同，否则构不过：
#   DEVECO_ROOT 走 bash 风格（/d/...）—— 它要拼进 PATH 与 exec，PATH 只认 POSIX 路径；
#   DEVECO_SDK_HOME 走 Windows 风格（D:/...）—— hvigor 校验它，给 /d/... 报 00303217。
DEVECO_ROOT="${DEVECO_STUDIO_HOME:-/d/Program Files/Huawei/DevEco Studio}"
DEVECO_SDK_WIN="${DEVECO_SDK_HOME:-D:/Program Files/Huawei/DevEco Studio/sdk}"
# cygpath -w 把 /d/Program Files/... 转成 D:\Program Files\...（带盘符）。
DEVECO_HOME_WIN="$(cygpath -w "$DEVECO_ROOT")"

cd "$(dirname "$0")/.." || exit 1

# 2026-12-14：不能再让 hvigorw.bat 直接继承 bash 的 PATH。
# 本机 DSH 会在 PATH 里注入 niubash 条目（形如 `C\Users\...\winuxcmd\usr/local/bin;C\Users\...`），
# 反斜杠被 bash 吃掉、Windows 的 `;` 被当成分隔符，转成 Windows PATH 后是一串非法项，
# PackageHap 的 `spawn java` 就报 `00308018 Unknown Error / spawn java ENOENT`。
# 做法：生成一个临时 .bat，在里头显式设好干净环境再调 hvigorw.bat。
BAT_DIR="$(mktemp -d)"
BAT="$BAT_DIR/build.bat"

{
  printf '@echo off\r\n'
  printf 'set "JAVA_HOME=%s\\jbr"\r\n' "$DEVECO_HOME_WIN"
  printf 'set "NODE_HOME=%s\\tools\\node"\r\n' "$DEVECO_HOME_WIN"
  printf 'set "DEVECO_SDK_HOME=%s"\r\n' "$DEVECO_SDK_WIN"
  printf 'set "PATH=%s\\jbr\\bin;%s\\tools\\node;%%SystemRoot%%\\system32;%%SystemRoot%%"\r\n' \
    "$DEVECO_HOME_WIN" "$DEVECO_HOME_WIN"
  printf 'call "%s\\tools\\hvigor\\bin\\hvigorw.bat" --no-daemon --mode module -p product=default -p module=entry@default assembleHap %%*\r\n' \
    "$DEVECO_HOME_WIN"
  printf 'exit /b %%ERRORLEVEL%%\r\n'
} > "$BAT"

# MSYS 会把 `cmd /c "C:\..."` 的参数当 POSIX 路径改写，必须关掉转换。
MSYS_NO_PATHCONV=1 cmd.exe /c "$(cygpath -w "$BAT")" "$@"
status=$?
rm -rf "$BAT_DIR"
exit $status
