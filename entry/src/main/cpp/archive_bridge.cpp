// 归档解压桥：把自编译的 libarchive 3.7.7 暴露给 ArkTS。
//
// 为什么不用系统自带的 liboharchive.so：它的读取端 OH_Archive_Reader_OpenFile 是裁剪实现，
// 实测只能打开 zip（tar/tar.gz/7z/rar4/rar5 全部返回 NULL），而上游
// utils/compress/LibArchiveUtils.kt 用的是完整 libarchive 绑定，rar/7z/tar 都能开。
// 因此这里直接链自编译的静态库，读取端全格式可用。
//
// 暴露两个方法：
//   probe(path) -> number                                   试开容器，0 表示认得这个格式
//   extract(path, outDir, maxEntries, maxExpandedBytes)     解全部条目到 outDir
// 返回值约定：
//   0   成功
//   正数 libarchive 错误码（如 20 = ARCHIVE_WARN，-30 = ARCHIVE_FATAL 按 int32 原样传出）
//   -1  打不开归档文件
//   -2  参数不合法
//   -3  条目数超过上限
//   -4  解压后总字节超过上限
//   -5  条目路径越界（zip-slip）
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

#include <archive.h>
#include <archive_entry.h>

#include "napi/native_api.h"

namespace {

constexpr int32_t kOk = 0;
constexpr int32_t kCannotOpen = -1;
constexpr int32_t kBadArgs = -2;
constexpr int32_t kTooManyEntries = -3;
constexpr int32_t kTooLarge = -4;
constexpr int32_t kUnsafePath = -5;

// 递归建目录（等价 Java 的 File.mkdirs()）。
// 上游 LibArchiveUtils.unArchive 解包前就 mkdirs，本地此前踩过 fs.mkdirSync 不递归的坑。
void makeDirs(const std::string &path)
{
    if (path.empty()) {
        return;
    }
    std::string current;
    for (size_t i = 0; i < path.size(); ++i) {
        current.push_back(path[i]);
        if (path[i] == '/' || i + 1 == path.size()) {
            if (current == "/" || current.empty()) {
                continue;
            }
            ::mkdir(current.c_str(), 0755);
        }
    }
}

// 上游 LibArchiveUtils.unArchive 用 canonicalPath 前缀比对防越界；这里做等价判断：
// 拒绝绝对路径、盘符、以及任何 `..` 片段。
bool isSafeRelative(const char *entryPath)
{
    if (entryPath == nullptr || entryPath[0] == '\0') {
        return false;
    }
    if (entryPath[0] == '/') {
        return false;
    }
    if (entryPath[0] != '\0' && entryPath[1] == ':') {
        return false;
    }
    const char *cursor = entryPath;
    while ((cursor = std::strstr(cursor, "..")) != nullptr) {
        const bool leftOk = (cursor == entryPath) || (cursor[-1] == '/');
        const bool rightOk = (cursor[2] == '\0') || (cursor[2] == '/');
        if (leftOk && rightOk) {
            return false;
        }
        cursor += 2;
    }
    return true;
}

// 打开一个归档做格式探测。返回 0 表示 libarchive 认出了容器格式。
int32_t openArchive(const std::string &archivePath, struct archive **out)
{
    struct archive *a = archive_read_new();
    if (a == nullptr) {
        return kCannotOpen;
    }
    // 与上游 LibArchiveUtils.openArchive 的覆盖面一致：filter_all + format_all。
    // 上游还调了 setCharset(UTF-8)，libarchive 3.7 的等价写法是 hdrcharset 选项。
    archive_read_support_filter_all(a);
    archive_read_support_format_all(a);
    archive_read_set_options(a, "hdrcharset=UTF-8");

    const int r = archive_read_open_filename(a, archivePath.c_str(), 10240);
    if (r != ARCHIVE_OK) {
        archive_read_free(a);
        *out = nullptr;
        return r;
    }
    *out = a;
    return kOk;
}

int32_t doProbe(const std::string &archivePath)
{
    struct archive *a = nullptr;
    const int32_t r = openArchive(archivePath, &a);
    if (r != kOk) {
        return r;
    }
    struct archive_entry *entry = nullptr;
    // 读第一条条目确认格式真的可解析（只开容器不算）
    const int next = archive_read_next_header(a, &entry);
    archive_read_free(a);
    if (next == ARCHIVE_OK || next == ARCHIVE_EOF) {
        return kOk;
    }
    return next;
}

int32_t doExtract(const std::string &archivePath, const std::string &outDir,
                  int64_t maxEntries, int64_t maxExpandedBytes)
{
    struct archive *a = nullptr;
    const int32_t openResult = openArchive(archivePath, &a);
    if (openResult != kOk) {
        return openResult;
    }
    makeDirs(outDir);

    struct archive_entry *entry = nullptr;
    int64_t entryCount = 0;
    int64_t expandedBytes = 0;
    int32_t result = kOk;
    char buffer[65536];
    while (archive_read_next_header(a, &entry) == ARCHIVE_OK) {
        entryCount += 1;
        if (maxEntries > 0 && entryCount > maxEntries) {
            result = kTooManyEntries;
            break;
        }
        const char *entryPath = archive_entry_pathname(entry);
        if (!isSafeRelative(entryPath)) {
            result = kUnsafePath;
            break;
        }
        const std::string target = outDir + "/" + entryPath;
        const mode_t type = archive_entry_filetype(entry);
        if (type == AE_IFDIR) {
            makeDirs(target);
            archive_read_data_skip(a);
            continue;
        }
        // 目录部分先建出来
        const size_t slash = target.find_last_of('/');
        if (slash != std::string::npos) {
            makeDirs(target.substr(0, slash));
        }
        FILE *fp = std::fopen(target.c_str(), "wb");
        if (fp == nullptr) {
            archive_read_data_skip(a);
            continue;
        }
        la_ssize_t readSize = 0;
        while ((readSize = archive_read_data(a, buffer, sizeof(buffer))) > 0) {
            expandedBytes += readSize;
            if (maxExpandedBytes > 0 && expandedBytes > maxExpandedBytes) {
                result = kTooLarge;
                break;
            }
            std::fwrite(buffer, 1, static_cast<size_t>(readSize), fp);
        }
        std::fclose(fp);
        if (result != kOk) {
            break;
        }
    }
    archive_read_free(a);
    return result;
}

std::string readString(napi_env env, napi_value value)
{
    size_t len = 0;
    if (napi_get_value_string_utf8(env, value, nullptr, 0, &len) != napi_ok) {
        return std::string();
    }
    std::string out(len, '\0');
    napi_get_value_string_utf8(env, value, out.data(), len + 1, &len);
    out.resize(len);
    return out;
}

int64_t readInt64(napi_env env, napi_value value, int64_t fallback)
{
    int64_t out = fallback;
    if (napi_get_value_int64(env, value, &out) != napi_ok) {
        return fallback;
    }
    return out;
}

napi_value numberResult(napi_env env, int32_t value)
{
    napi_value out = nullptr;
    napi_create_int32(env, value, &out);
    return out;
}

napi_value Probe(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    if (argc < 1) {
        return numberResult(env, kBadArgs);
    }
    const std::string path = readString(env, args[0]);
    if (path.empty()) {
        return numberResult(env, kBadArgs);
    }
    return numberResult(env, doProbe(path));
}

napi_value Extract(napi_env env, napi_callback_info info)
{
    size_t argc = 4;
    napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    if (argc < 2) {
        return numberResult(env, kBadArgs);
    }
    const std::string archivePath = readString(env, args[0]);
    const std::string outDir = readString(env, args[1]);
    if (archivePath.empty() || outDir.empty()) {
        return numberResult(env, kBadArgs);
    }
    const int64_t maxEntries = argc >= 3 ? readInt64(env, args[2], 0) : 0;
    const int64_t maxExpandedBytes = argc >= 4 ? readInt64(env, args[3], 0) : 0;
    return numberResult(env, doExtract(archivePath, outDir, maxEntries, maxExpandedBytes));
}

} // namespace

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        {"probe", nullptr, Probe, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"extract", nullptr, Extract, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module legadoArchiveModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "legadoarchive",
    .nm_priv = nullptr,
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterLegadoArchiveModule(void)
{
    napi_module_register(&legadoArchiveModule);
}
