#!/usr/bin/env bash
# 编译 Sonic（变调不变速库）为 OHOS 静态库。
#
# 上游用 Media3 内置的 Sonic 做「变调不变速」（VoiceEffectAudio.kt 注释原话：
# 「ExoPlayer 用 PlaybackParameters（Media3 内置 Sonic 做变调不变速）」），
# 本地 AVPlayer 只有 setPlaybackRate / OHAudio 只有 SetSpeed，都没有 pitch，
# 所以把同一个 Sonic 编进来，自己解 PCM、自己变调、自己渲染。
#
# Sonic 是纯 C（只依赖 libc 与 libm），Apache-2.0 许可（见 licenses/Apache-2.0.txt）。
#
# 用法：bash scripts/build-sonic.sh [abi...]
#   abi 取值 x86_64 / arm64-v8a，默认两个都编。
# 产物：entry/libs/<abi>/libsonic.a
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NDK="${OHOS_NDK_HOME:-/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/native}"
SRC_DIR="$ROOT/tmp/sonic-src"
SONIC_SRC="$SRC_DIR/sonic-master"
VERSION="master"
URL="https://codeload.github.com/waywardgeek/sonic/tar.gz/$VERSION"

if [ ! -d "$SONIC_SRC" ]; then
  echo "[sonic] 下载 $URL"
  mkdir -p "$SRC_DIR"
  # codeload 在本机较慢，给足超时
  curl -sL --max-time 900 -o "$SRC_DIR/sonic.tar.gz" "$URL"
  tar xzf "$SRC_DIR/sonic.tar.gz" -C "$SRC_DIR"
fi

if [ ! -f "$SONIC_SRC/sonic.c" ]; then
  echo "[sonic] 源码缺失：$SONIC_SRC/sonic.c" >&2
  exit 1
fi

ABIS=("$@")
if [ ${#ABIS[@]} -eq 0 ]; then
  ABIS=(x86_64 arm64-v8a)
fi

for ABI in "${ABIS[@]}"; do
  case "$ABI" in
    x86_64) TARGET="x86_64-linux-ohos" ;;
    arm64-v8a) TARGET="aarch64-linux-ohos" ;;
    *)
      echo "[sonic] 不认识的 abi：$ABI" >&2
      exit 1
      ;;
  esac

  OUT="$ROOT/entry/libs/$ABI"
  mkdir -p "$OUT"
  OBJ_DIR="$SRC_DIR/obj-$ABI"
  mkdir -p "$OBJ_DIR"

  echo "[sonic] 编译 $ABI ($TARGET)"
  # 不用 <abi>-unknown-linux-ohos-clang 那个包装脚本：它内部按 $0 拼路径，
  # 本机路径带空格（Program Files）时会报 "/d/Program: No such file or directory"。
  "$NDK/llvm/bin/clang" --target="$TARGET" -O2 -fPIC -I"$SONIC_SRC" \
    -c "$SONIC_SRC/sonic.c" -o "$OBJ_DIR/sonic.o"

  "$NDK/llvm/bin/llvm-ar" rcs "$OUT/libsonic.a" "$OBJ_DIR/sonic.o"
  echo "[sonic] 产物 $(ls -l "$OUT/libsonic.a" | awk '{print $5}') 字节"
done

# 头文件随仓库提交（源码树在 tmp/ 下被 .gitignore 忽略，构建时不该依赖它）
mkdir -p "$ROOT/entry/libs/include"
cp "$SONIC_SRC/sonic.h" "$ROOT/entry/libs/include/sonic.h"
echo "[sonic] 头文件已落位 entry/libs/include/sonic.h"

echo "[sonic] 完成"
