#!/usr/bin/env bash
# 编译全格式归档解压依赖：liblzma（xz）+ libarchive，静态库落到 entry/libs/<abi>/。
#
# 为什么需要自己编：
#   1. 系统自带的 liboharchive.so 读取端是裁剪版，实测只能打开 zip
#      （tar / tar.gz / 7z / rar4 / rar5 全部在 OH_Archive_Reader_OpenFile 返回 NULL）；
#   2. libarchive 的 7z reader 解 LZMA/LZMA2 压缩块必须链 liblzma（源码里是
#      `#ifdef HAVE_LZMA_H`），而 NDK sysroot 没有 lzma 头与库。
# 上游 utils/compress/LibArchiveUtils.kt 用的是完整 libarchive 绑定，故这里补齐。
#
# 用法：bash scripts/build-libarchive.sh              # 编 x86_64 与 arm64-v8a
#      bash scripts/build-libarchive.sh x86_64         # 只编一个 ABI
#
# 源码缓存：tmp/archive-src/{libarchive-3.7.7,xz-5.6.4}
# 产物：entry/libs/include/（archive.h / archive_entry.h / lzma.h / lzma/）
#      entry/libs/<abi>/{libarchive.a,liblzma.a}
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NDK="${OHOS_NDK_HOME:-/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/native}"
CMAKE="$NDK/build-tools/cmake/bin/cmake.exe"
NINJA="$NDK/build-tools/cmake/bin/ninja.exe"
SRC_DIR="$ROOT/tmp/archive-src"
LA_VERSION="3.7.7"
XZ_VERSION="5.6.4"
LA_SRC="$SRC_DIR/libarchive-$LA_VERSION"
XZ_SRC="$SRC_DIR/xz-$XZ_VERSION"
OUT_INCLUDE="$ROOT/entry/libs/include"

fetch_and_unpack() {
  local name="$1" url="$2" dir="$3" tarball="$4"
  if [ -d "$dir" ]; then
    return 0
  fi
  mkdir -p "$SRC_DIR"
  if [ ! -s "$tarball" ]; then
    echo "[archive] 下载 $name"
    curl -sS -L --max-time 900 -o "$tarball" "$url"
  fi
  echo "[archive] 解压 $name"
  tar -xzf "$tarball" -C "$SRC_DIR"
}

fetch_and_unpack "libarchive $LA_VERSION" \
  "https://codeload.github.com/libarchive/libarchive/tar.gz/refs/tags/v$LA_VERSION" \
  "$LA_SRC" "$SRC_DIR/libarchive.tar.gz"
fetch_and_unpack "xz $XZ_VERSION" \
  "https://codeload.github.com/tukaani-project/xz/tar.gz/refs/tags/v$XZ_VERSION" \
  "$XZ_SRC" "$SRC_DIR/xz.tar.gz"

build_lzma() {
  local abi="$1"
  local buildDir="$SRC_DIR/xzbuild-$abi"
  mkdir -p "$buildDir"
  echo "[archive] 配置 liblzma $abi"
  "$CMAKE" "$XZ_SRC" -G Ninja -B "$buildDir" \
    -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/ohos.toolchain.cmake" \
    -DOHOS_ARCH="$abi" -DOHOS_PLATFORM=OHOS \
    -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_MAKE_PROGRAM="$NINJA" \
    -DBUILD_TESTING=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DENABLE_NLS=OFF -DENABLE_THREADS=OFF >/dev/null
  echo "[archive] 编译 liblzma $abi"
  "$NINJA" -C "$buildDir" liblzma >/dev/null
  mkdir -p "$ROOT/entry/libs/$abi"
  cp "$buildDir/liblzma.a" "$ROOT/entry/libs/$abi/liblzma.a"
}

build_archive() {
  local abi="$1"
  local buildDir="$SRC_DIR/build-$abi"
  # 早期版本没给 LIBLZMA_INCLUDE_DIR，CMake 会把 NOTFOUND 缓存住，后续改参数也不生效 → 缓存脏就重建。
  if [ -f "$buildDir/CMakeCache.txt" ] && grep -q "LIBLZMA_INCLUDE_DIR:PATH=LIBLZMA_INCLUDE_DIR-NOTFOUND" "$buildDir/CMakeCache.txt"; then
    echo "[archive] 清掉 $abi 的脏缓存（LZMA 未探测到）"
    rm -rf "$buildDir"
  fi
  mkdir -p "$buildDir"
  echo "[archive] 配置 libarchive $abi"
  "$CMAKE" "$LA_SRC" -G Ninja -B "$buildDir" \
    -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/ohos.toolchain.cmake" \
    -DOHOS_ARCH="$abi" -DOHOS_PLATFORM=OHOS \
    -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_MAKE_PROGRAM="$NINJA" \
    -DLIBLZMA_INCLUDE_DIR="$XZ_SRC/src/liblzma/api" \
    -DLIBLZMA_LIBRARY_RELEASE="$SRC_DIR/xzbuild-$abi/liblzma.a" \
    -DLIBLZMA_LIBRARY="$SRC_DIR/xzbuild-$abi/liblzma.a" \
    -DENABLE_OPENSSL=OFF -DENABLE_LIBXML2=OFF -DENABLE_EXPAT=OFF \
    -DENABLE_LZ4=OFF -DENABLE_ZSTD=OFF -DENABLE_LZO=OFF \
    -DENABLE_BZip2=OFF -DENABLE_LIBB2=OFF -DENABLE_NETTLE=OFF \
    -DENABLE_MBEDTLS=OFF -DENABLE_CNG=OFF \
    -DENABLE_PCREPOSIX=OFF -DENABLE_PCRE2POSIX=OFF \
    -DENABLE_ZLIB=ON -DENABLE_LZMA=ON \
    -DENABLE_TAR=OFF -DENABLE_CPIO=OFF -DENABLE_CAT=OFF \
    -DENABLE_TEST=OFF -DENABLE_INSTALL=OFF >/dev/null
  echo "[archive] 编译 libarchive $abi"
  "$NINJA" -C "$buildDir" archive_static >/dev/null
  cp "$buildDir/libarchive/libarchive.a" "$ROOT/entry/libs/$abi/libarchive.a"
}

collect_headers() {
  mkdir -p "$OUT_INCLUDE"
  cp "$LA_SRC/libarchive/archive.h" "$OUT_INCLUDE/"
  cp "$LA_SRC/libarchive/archive_entry.h" "$OUT_INCLUDE/"
  # archive.h 顶部带引号 include 私有头 archive_platform.h，补一个空占位让使用方通过
  if [ ! -f "$OUT_INCLUDE/archive_platform.h" ]; then
    printf '#pragma once\n/* 占位：使用方不需要 libarchive 私有平台宏 */\n' > "$OUT_INCLUDE/archive_platform.h"
  fi
  rm -rf "$OUT_INCLUDE/lzma"
  mkdir -p "$OUT_INCLUDE/lzma"
  cp "$XZ_SRC/src/liblzma/api/lzma.h" "$OUT_INCLUDE/"
  cp -r "$XZ_SRC/src/liblzma/api/lzma/." "$OUT_INCLUDE/lzma/"
}

ABIS=("$@")
if [ ${#ABIS[@]} -eq 0 ]; then
  ABIS=(x86_64 arm64-v8a)
fi

collect_headers
for abi in "${ABIS[@]}"; do
  build_lzma "$abi"
  build_archive "$abi"
  echo "[archive] $abi 完成：entry/libs/$abi/{libarchive.a,liblzma.a}"
done
echo "[archive] 全部完成"
