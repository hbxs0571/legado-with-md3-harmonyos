cmake_minimum_required(VERSION 3.5.0)
project(legado_archive)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)

# 自编译的 libarchive 3.7.7（全格式：zip/tar/rar/rar5/7z）。
# 系统自带的 liboharchive.so 是裁剪版读取端，实测只能开 zip（连 tar 都返回 NULL），
# 而上游 utils/compress/LibArchiveUtils.kt 走的是完整 libarchive 绑定，
# 所以要自己编一份进包。产物由 scripts/build-libarchive.sh 生成到 libs/<abi>/。
set(ARCHIVE_LIB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../libs/${OHOS_ARCH}")

add_library(legadoarchive SHARED archive_bridge.cpp)
target_include_directories(legadoarchive PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../libs/include")
target_link_libraries(legadoarchive PUBLIC
    libace_napi.z.so
    libhilog_ndk.z.so
    z
    "${ARCHIVE_LIB_DIR}/libarchive.a"
    "${ARCHIVE_LIB_DIR}/liblzma.a")
