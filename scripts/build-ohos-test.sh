#!/usr/bin/env bash
# 构建 entry@ohosTest 测试 HAP（Hypium 用例包）。
# 环境设置沿用 build-hap.sh：DevEco 自带 jbr + node，DEVECO_SDK_HOME 走 Windows 风格。
# 用法：bash scripts/build-ohos-test.sh
# 退出码：0 构建成功；非 0 见 hvigor 输出。构建后运行：
#   hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000"
set -o pipefail

DEVECO_ROOT="${DEVECO_STUDIO_HOME:-/d/Program Files/Huawei/DevEco Studio}"
DEVECO_SDK_WIN="${DEVECO_SDK_HOME:-D:/Program Files/Huawei/DevEco Studio/sdk}"
DEVECO_HOME_WIN="$(cygpath -w "$DEVECO_ROOT")"

cd "$(dirname "$0")/.." || exit 1

BAT_DIR="$(mktemp -d)"
BAT="$BAT_DIR/build-test.bat"

{
  printf '@echo off\r\n'
  printf 'set "JAVA_HOME=%s\\jbr"\r\n' "$DEVECO_HOME_WIN"
  printf 'set "NODE_HOME=%s\\tools\\node"\r\n' "$DEVECO_HOME_WIN"
  printf 'set "DEVECO_SDK_HOME=%s"\r\n' "$DEVECO_SDK_WIN"
  printf 'set "PATH=%s\\jbr\\bin;%s\\tools\\node;%%SystemRoot%%\\system32;%%SystemRoot%%"\r\n' \
    "$DEVECO_HOME_WIN" "$DEVECO_HOME_WIN"
  printf 'call "%s\\tools\\hvigor\\bin\\hvigorw.bat" --no-daemon --mode module -p product=default -p module=entry@ohosTest assembleHap %%*\r\n' \
    "$DEVECO_HOME_WIN"
  printf 'exit /b %%ERRORLEVEL%%\r\n'
} > "$BAT"

MSYS_NO_PATHCONV=1 cmd.exe /c "$(cygpath -w "$BAT")" "$@"
status=$?
rm -rf "$BAT_DIR"
exit $status
