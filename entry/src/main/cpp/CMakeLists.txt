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

# 自编译的 Sonic（变调不变速）。
# 上游 VoiceEffectAudio.kt:15 明写「ExoPlayer 用 PlaybackParameters（Media3 内置 Sonic 做变调不变速）」，
# 本地 AVPlayer 只有 setPlaybackRate、OHAudio 只有 SetSpeed，都没有 pitch，
# 所以把同一个 Sonic 编进来：native 解复用 + 解码成 PCM，Sonic 只改音高，再写回 WAV 交给 AVPlayer。
# 产物由 scripts/build-sonic.sh 生成到 libs/<abi>/libsonic.a，头文件落在 libs/include/sonic.h
# （源码树在 tmp/ 下、被 .gitignore 忽略，所以头文件单独随仓库提交，重编时脚本会重新下载）。
add_library(legadosonic SHARED sonic_bridge.cpp)
target_include_directories(legadosonic PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../libs/include")
target_link_libraries(legadosonic PUBLIC
    libace_napi.z.so
    libhilog_ndk.z.so
    libnative_media_codecbase.so
    libnative_media_core.so
    # OH_AudioCodec_* 的符号在 acodec 里；adec 是已废弃的 OH_AudioDecoder_* 那一套
    # （native_avcodec_audiodecoder.h 标了 @deprecated since 11）。
    libnative_media_acodec.so
    libnative_media_avdemuxer.so
    libnative_media_avsource.so
    "${ARCHIVE_LIB_DIR}/libsonic.a")
