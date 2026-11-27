# 构建说明

本仓库根目录为 Stage 工程。使用 DevEco Studio 打开根目录，在已安装的 HarmonyOS SDK 环境中同步并构建 entry 模块。

根目录 `.npmrc` 配置 Huawei npm 镜像及 HarmonyOS `@ohos` 仓库。Hvigor 插件依赖固定在 `hvigor/hvigor-config.json5`；DevEco 同步或运行 `hvigorw` 时会自动解析和下载，无需在 IDE 的 Marketplace 单独安装插件。若网络环境要求代理，请在 DevEco/npm 中配置可访问上述仓库的代理。

已记录的开发工具版本为 DevEco Studio 26.0.0.851 / SDK 26，Hvigor 插件由 hvigor/hvigor-config.json5 固定为 6.26.8。应用 compatibleSdkVersion 和 targetSdkVersion 均为 26.0.0；未固定 compileSdkVersion，使用实际开发工具 SDK。因此不能保证不同 SDK 构建逐字节一致，也不能由构建成功推断 API 26 实机兼容。

两项必须同步，不能只抬一个：hvigor 强制 `compatibleSdkVersion <= targetSdkVersion <= compileSdkVersion`，只抬 compatible 会报 `00303015 Configuration Error`。

基线演进：`97c653b` 从 12 抬到 `6.0.0(20)`，为的是让 `@since 18/20` 的官方组件（HDS `@hms.hds.hdsBaseComponent`、`@kit.UIDesignKit`）能编译；本轮再抬到 `26.0.0`，为的是 `@since 22` 的 `UIContext.getMagnifier()`（选区手柄放大镜，F-66 用）。

**hvigor 是按 compatibleSdkVersion 硬拦截的**，不是运行时才失效。实测：基线 `6.0.0(20)` 下调用 `getMagnifier()` 直接编译失败——

```
ERROR: Failed :entry:default@CompileArkTS
The 'getMagnifier' API is supported since SDK version 22. However, the current compatible SDK version is 6.0.0(20).
1 ERROR: 10505001 ArkTS Compiler Error
```

抬到 `26.0.0` 后同一段代码 `BUILD SUCCESSFUL`。判断某个 API 能不能用，先看它的 `@since` 与 `build-profile.json5` 的 compatibleSdkVersion，别只看 SDK 目录里有没有这个声明。

Windows PowerShell 示例（将工具安装路径替换为本机实际位置）：

```powershell
$devecoRoot = $env:DEVECO_STUDIO_HOME
if (-not $devecoRoot) { throw '请先设置 DEVECO_STUDIO_HOME' }
$env:DEVECO_SDK_HOME = Join-Path $devecoRoot 'sdk'
$env:JAVA_HOME = Join-Path $devecoRoot 'jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
& (Join-Path $devecoRoot 'tools\hvigor\bin\hvigorw.bat') --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

也可直接跑仓库里的 `scripts/build-hap.sh`（Git Bash，读 `DEVECO_STUDIO_HOME`）。设备侧工具不在 PATH 时先解析 SDK 中的路径：`hdc.exe` 与 `adb.exe` 都在 `<DEVECO_STUDIO_HOME>/sdk/default/openharmony/toolchains/` 下。

产物通常位于 entry/build/default/outputs/default/entry-default-unsigned.hap。当前没有 signingConfigs，未签名包不是面向普通用户直接安装的正式发行物。自行安装须按自己的设备和开发者配置完成匹配签名；不要把私钥、密码或 Profile 提交到 Git。

## 原生依赖（libarchive、liblzma 与 Sonic）

`entry/src/main/cpp/` 是唯一需要 NDK 编译的部分，两个 N-API 模块：

- `archive_bridge.cpp` → `legadoarchive`：把 libarchive 包成 N-API 模块，供 `data/ArchiveImporter.ets` 解压 zip / cbz / rar / 7z。系统 `liboharchive.so` 是裁剪过的 zip-only 读取端（tar / 7z / rar 全部打不开，已实测），所以这里静态链接自编译的库。
- `sonic_bridge.cpp` → `legadosonic`：把 Sonic 包成 N-API 模块，供 `readaloud/HttpTtsPlayer.ets` 做「变调不变速」。AVPlayer 与 OHAudio 都只有变速、没有变调（SDK 里唯一的变调 API 是 SoundPool 的 `PlayParameters.pitch`，但它不支持音频焦点与后台播放），所以走离线变调：先用 `OH_AVSource`/`OH_AVDemuxer` 解出 PCM，喂 Sonic 变调后写成 WAV 再交给 AVPlayer。

三个库都是源码编译后落盘、随仓库提交，日常构建不需要重编：

- `entry/libs/include/` —— `archive.h`、`archive_entry.h`、`lzma.h`、`lzma/` 与 `sonic.h`
- `entry/libs/<abi>/{libarchive.a,liblzma.a,libsonic.a}` —— 目前备了 `arm64-v8a` 与 `x86_64`

需要重编（换版本、加新 ABI）时跑：

```bash
bash scripts/build-libarchive.sh            # libarchive 与 liblzma，默认 x86_64 arm64-v8a
bash scripts/build-libarchive.sh arm64-v8a  # 只编一个 ABI
bash scripts/build-sonic.sh                 # Sonic，默认两个 ABI
```

脚本幂等：源码缓存在 `tmp/archive-src/` 与 `tmp/sonic-src/`，已编译过的 ABI 会跳过；从 codeload 下载 libarchive 3.7.7、xz 5.6.4（liblzma 是 7z 的 LZMA2 解码必需）与 Sonic，用 `native/build/cmake/ohos.toolchain.cmake` 交叉编译，最后把头文件收集到 `entry/libs/include/`。

Sonic 没有 tag（`refs/tags/v0.2.0` 与 `refs/tags/0.2.0` 都是 404），只能取 `/master`；它没有构建系统，脚本直接用 `clang --target=<abi>-linux-ohos` 编单文件。注意不要用 `$NDK/llvm/bin/x86_64-unknown-linux-ohos-clang` 那个包装脚本——它内部按 `$0` 拼路径，本机 `Program Files` 带空格会报 `/d/Program: No such file or directory`。

两个易踩的点：libarchive 的 `FIND_PACKAGE(LibLZMA)` 不认 `CMAKE_PREFIX_PATH`，必须显式传 `-DLIBLZMA_INCLUDE_DIR` / `-DLIBLZMA_LIBRARY_RELEASE`；且 NOTFOUND 结果会被 CMake 缓存住，改参数前要先删 build 目录（脚本里有脏缓存自检）。

本仓库不依赖父目录 Android 工程；上游只作为来源参照。entry 不声明直接运行时 NPM 依赖；根清单为 `ohosTest` 提供 Hypium 开发依赖并带有锁文件。HarmonyOS SDK 与 Hvigor 构建插件仍是必需依赖。干净构建的实际结果见 `VALIDATION.md`。
