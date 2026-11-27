/*
 * 变声器「音高」的 native 实现（对齐上游 VoiceEffectAudio.kt 的 PlaybackParameters）。
 *
 * 上游靠 Media3 内置的 Sonic 做「变调不变速」：
 *   VoiceEffectAudio.kt:15 「音高/语速：ExoPlayer 用 PlaybackParameters（Media3 内置 Sonic 做变调不变速）」
 *   :144 fun parameters(preset, baseSpeed) = PlaybackParameters(speedOf(preset, baseSpeed), pitchOf(preset))
 *
 * 本地 AVPlayer 只有 setPlaybackRate（无 pitch），OHAudio 只有 OH_AudioRenderer_SetSpeed（无 pitch），
 * 所以把同一个 Sonic 编进来自己做：解复用 → 解码成 PCM → Sonic 变调 → 写回 WAV。
 * 变调后的 WAV 仍交给 AVPlayer 播放，这样后台播放、音频焦点、seek 全部保留（H-35 已落码的能力）。
 *
 * 语速不在这里处理：AVPlayer 的 setPlaybackRate 与 Sonic 的 speed 语义相同（变速不变调），
 * 继续走 HttpTtsPlayer.playbackRateWithEffect。
 */
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#include <hilog/log.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avcodec_audiocodec.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avdemuxer.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avsource.h>
#include <napi/native_api.h>

#include "sonic.h"

#define LOG_TAG "SonicBridge"
/* OH_LOG_Print 的 domain 只有 16 位（0x0..0xFFFF），超出会被丢弃，日志静默不输出。 */
#define LOG_DOMAIN 0x3200
#define LOGI(...) OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, __VA_ARGS__)
#define LOGE(...) OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, __VA_ARGS__)

namespace {

/** 返回值约定与 legadoarchive 一致：0 成功，负数桥自身错误，正数底层错误码。 */
constexpr int32_t kOk = 0;
constexpr int32_t kBadArgs = -2;
constexpr int32_t kCannotOpen = -1;
constexpr int32_t kNoAudioTrack = -6;
constexpr int32_t kDecodeFailed = -7;
constexpr int32_t kWriteFailed = -8;
constexpr int32_t kTooLarge = -9;

/** 解出来的 PCM 上限：朗读单段音频通常几十秒，给 512MB 余量足够。 */
constexpr int64_t kMaxPcmBytes = 512LL * 1024 * 1024;

struct AudioInfo {
  std::string mime;
  int32_t sampleRate = 0;
  int32_t channelCount = 0;
};

/** 从轨道 format 里读采样率/声道数。 */
bool readTrackInfo(OH_AVFormat *format, AudioInfo &info) {
  if (format == nullptr) {
    return false;
  }
  int32_t sampleRate = 0;
  int32_t channelCount = 0;
  if (!OH_AVFormat_GetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, &sampleRate)) {
    return false;
  }
  if (!OH_AVFormat_GetIntValue(format, OH_MD_KEY_AUD_CHANNEL_COUNT, &channelCount)) {
    return false;
  }
  const char *mime = nullptr;
  if (!OH_AVFormat_GetStringValue(format, OH_MD_KEY_CODEC_MIME, &mime) || mime == nullptr) {
    return false;
  }
  info.mime = mime;
  info.sampleRate = sampleRate;
  info.channelCount = channelCount;
  return sampleRate > 0 && channelCount > 0;
}

/** 把 PCM（交错 short）写成 44 字节头的 WAV。 */
bool writeWav(const std::string &path, const std::vector<int16_t> &pcm, int32_t sampleRate,
              int32_t channelCount) {
  FILE *file = fopen(path.c_str(), "wb");
  if (file == nullptr) {
    LOGE("fopen 失败 %{public}s", path.c_str());
    return false;
  }
  const uint32_t dataBytes = static_cast<uint32_t>(pcm.size() * sizeof(int16_t));
  const uint32_t byteRate = static_cast<uint32_t>(sampleRate * channelCount * 2);
  const uint16_t blockAlign = static_cast<uint16_t>(channelCount * 2);
  const uint32_t riffSize = 36 + dataBytes;

  auto put32 = [&file](uint32_t value) { fwrite(&value, 4, 1, file); };
  auto put16 = [&file](uint16_t value) { fwrite(&value, 2, 1, file); };

  fwrite("RIFF", 1, 4, file);
  put32(riffSize);
  fwrite("WAVE", 1, 4, file);
  fwrite("fmt ", 1, 4, file);
  put32(16);                                    // fmt 块大小
  put16(1);                                     // PCM
  put16(static_cast<uint16_t>(channelCount));   // 声道数
  put32(static_cast<uint32_t>(sampleRate));     // 采样率
  put32(byteRate);
  put16(blockAlign);
  put16(16);                                    // 位深
  fwrite("data", 1, 4, file);
  put32(dataBytes);
  if (dataBytes > 0) {
    fwrite(pcm.data(), 1, dataBytes, file);
  }
  const bool ok = ferror(file) == 0;
  fclose(file);
  return ok;
}

/**
 * 未压缩 PCM（`audio/raw`）的直通读取：demuxer 吐出的 sample 本身就是采样。
 *
 * 走不了解码器，也不需要——建 codec 反而必失败。这里只做搬运与字节序归一。
 */
int32_t readRawPcm(OH_AVDemuxer *demuxer, int32_t trackIndex, std::vector<int16_t> &pcm,
                   const AudioInfo &info) {
  const OH_AVErrCode selectErr =
      OH_AVDemuxer_SelectTrackByID(demuxer, static_cast<uint32_t>(trackIndex));
  if (selectErr != AV_ERR_OK) {
    LOGE("SelectTrackByID 失败 %{public}d", static_cast<int>(selectErr));
    return static_cast<int32_t>(selectErr);
  }
  // 直通路径用 1MB 的临时缓冲搬运，避免每帧分配
  constexpr int32_t kChunkBytes = 1 << 20;
  OH_AVBuffer *buffer = OH_AVBuffer_Create(kChunkBytes);
  if (buffer == nullptr) {
    LOGE("OH_AVBuffer_Create 失败");
    return kDecodeFailed;
  }
  int32_t result = kOk;
  while (true) {
    const OH_AVErrCode readErr =
        OH_AVDemuxer_ReadSampleBuffer(demuxer, static_cast<uint32_t>(trackIndex), buffer);
    if (readErr != AV_ERR_OK) {
      // 读到结尾（或容器不再给样本）即完成；这里不区分，结尾是常态
      break;
    }
    OH_AVCodecBufferAttr attr;
    memset(&attr, 0, sizeof(attr));
    if (OH_AVBuffer_GetBufferAttr(buffer, &attr) != AV_ERR_OK) {
      result = kDecodeFailed;
      break;
    }
    if ((attr.flags & AVCODEC_BUFFER_FLAGS_EOS) != 0) {
      break;
    }
    if (attr.size <= 0) {
      continue;
    }
    if (pcm.size() * sizeof(int16_t) + static_cast<size_t>(attr.size) > kMaxPcmBytes) {
      LOGE("PCM 超过上限 %{public}d 字节", static_cast<int>(kMaxPcmBytes));
      result = kTooLarge;
      break;
    }
    const uint8_t *data = OH_AVBuffer_GetAddr(buffer);
    if (data == nullptr) {
      result = kDecodeFailed;
      break;
    }
    // 按 16bit little-endian 收窄成 int16（WAV 直通就是这个格式）
    const size_t samples = static_cast<size_t>(attr.size) / 2;
    for (size_t i = 0; i < samples; ++i) {
      const uint16_t low = data[i * 2];
      const uint16_t high = data[i * 2 + 1];
      pcm.push_back(static_cast<int16_t>(low | (high << 8)));
    }
  }
  OH_AVBuffer_Destroy(buffer);
  LOGI("raw PCM 读到 %{public}zu 采样", pcm.size());
  return result;
}

/**
 * 解复用 + 解码整条音频到 PCM。
 * 返回 kOk 表示成功，pcm/info 被填好。
 */
int32_t decodeToPcm(int32_t fd, int64_t offset, int64_t size, std::vector<int16_t> &pcm,
                    AudioInfo &info) {
  OH_AVSource *source = OH_AVSource_CreateWithFD(fd, offset, size);
  if (source == nullptr) {
    LOGE("OH_AVSource_CreateWithFD 失败");
    return kCannotOpen;
  }
  OH_AVDemuxer *demuxer = OH_AVDemuxer_CreateWithSource(source);
  if (demuxer == nullptr) {
    OH_AVSource_Destroy(source);
    return kCannotOpen;
  }

  int32_t trackCount = 0;
  OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
  if (sourceFormat == nullptr ||
      !OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount)) {
    if (sourceFormat != nullptr) {
      OH_AVFormat_Destroy(sourceFormat);
    }
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return kNoAudioTrack;
  }
  OH_AVFormat_Destroy(sourceFormat);

  int32_t audioTrack = -1;
  OH_AVFormat *trackFormat = nullptr;
  for (int32_t index = 0; index < trackCount; ++index) {
    OH_AVFormat *format = OH_AVSource_GetTrackFormat(source, index);
    if (format == nullptr) {
      continue;
    }
    const char *trackType = nullptr;
    OH_AVFormat_GetStringValue(format, OH_MD_KEY_TRACK_TYPE, &trackType);
    const char *trackMime = nullptr;
    OH_AVFormat_GetStringValue(format, OH_MD_KEY_CODEC_MIME, &trackMime);
    // 不能只认 OH_MD_KEY_TRACK_TYPE：WAV 容器根本不带这个键（实测 type=(null)），
    // 只有 mp4/mkv 这类容器才写 "audio"。所以三路兜底：大类型字符串、mime 前缀、
    // 以及「能读出采样率」——后者是音频轨最硬的判据。
    bool isAudio = trackType != nullptr && strcmp(trackType, "audio") == 0;
    if (!isAudio && trackMime != nullptr && strncmp(trackMime, "audio/", 6) == 0) {
      isAudio = true;
    }
    if (!isAudio) {
      int32_t probeRate = 0;
      if (OH_AVFormat_GetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, &probeRate) &&
          probeRate > 0) {
        isAudio = true;
      }
    }
    if (isAudio) {
      audioTrack = index;
      trackFormat = format;
      break;
    }
    OH_AVFormat_Destroy(format);
  }
  if (audioTrack < 0 || trackFormat == nullptr) {
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return kNoAudioTrack;
  }

  if (!readTrackInfo(trackFormat, info)) {
    LOGE("轨道信息读不全");
    OH_AVFormat_Destroy(trackFormat);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return kNoAudioTrack;
  }

  // `audio/raw` 是未压缩 PCM：demuxer 吐出来的就是采样，没有解码器可建，
  // 也不该建（`OH_AudioCodec_CreateByMime("audio/raw")` 必失败）。走直通路径。
  const bool rawPcm = info.mime == "audio/raw";
  if (rawPcm) {
    LOGI("raw PCM 直通 rate=%{public}d ch=%{public}d", info.sampleRate, info.channelCount);
    const int32_t rawResult = readRawPcm(demuxer, audioTrack, pcm, info);
    OH_AVFormat_Destroy(trackFormat);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return rawResult;
  }

  OH_AVCodec *codec = OH_AudioCodec_CreateByMime(info.mime.c_str(), false);
  if (codec == nullptr) {
    LOGE("CreateByMime 失败 mime=%{public}s", info.mime.c_str());
    OH_AVFormat_Destroy(trackFormat);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return kDecodeFailed;
  }

  OH_AVErrCode err = OH_AudioCodec_Configure(codec, trackFormat);
  OH_AVFormat_Destroy(trackFormat);
  if (err != AV_ERR_OK) {
    LOGE("Configure 失败 %{public}d", static_cast<int>(err));
    OH_AudioCodec_Destroy(codec);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return err;
  }
  err = OH_AudioCodec_Prepare(codec);
  if (err != AV_ERR_OK) {
    LOGE("Prepare 失败 %{public}d", static_cast<int>(err));
    OH_AudioCodec_Destroy(codec);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return err;
  }
  err = OH_AudioCodec_Start(codec);
  if (err != AV_ERR_OK) {
    LOGE("Start 失败 %{public}d", static_cast<int>(err));
    OH_AudioCodec_Destroy(codec);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return err;
  }

  err = OH_AVDemuxer_SelectTrackByID(demuxer, static_cast<uint32_t>(audioTrack));
  if (err != AV_ERR_OK) {
    LOGE("SelectTrackByID 失败 %{public}d", static_cast<int>(err));
    OH_AudioCodec_Stop(codec);
    OH_AudioCodec_Destroy(codec);
    OH_AVDemuxer_Destroy(demuxer);
    OH_AVSource_Destroy(source);
    return err;
  }

  int32_t result = kOk;
  bool inputDone = false;
  bool outputDone = false;
  constexpr int64_t kTimeoutUs = 2000;

  while (!outputDone) {
    // 送输入：直到 codec 没有空输入槽
    while (!inputDone) {
      uint32_t inputIndex = 0;
      OH_AVErrCode query = OH_AudioCodec_QueryInputBuffer(codec, &inputIndex, kTimeoutUs);
      if (query == AV_ERR_TRY_AGAIN_LATER) {
        break;
      }
      if (query != AV_ERR_OK) {
        LOGE("QueryInputBuffer 失败 %{public}d", static_cast<int>(query));
        result = query;
        outputDone = true;
        break;
      }
      OH_AVBuffer *inputBuffer = OH_AudioCodec_GetInputBuffer(codec, inputIndex);
      if (inputBuffer == nullptr) {
        result = kDecodeFailed;
        outputDone = true;
        break;
      }
      OH_AVErrCode readErr =
          OH_AVDemuxer_ReadSampleBuffer(demuxer, static_cast<uint32_t>(audioTrack), inputBuffer);
      if (readErr == AV_ERR_NO_MEMORY || readErr == AV_ERR_UNSUPPORT) {
        // 读到结尾
        inputDone = true;
        OH_AudioCodec_PushInputBuffer(codec, inputIndex);  // 送空 buffer 触发 EOS 路径
        break;
      }
      if (readErr != AV_ERR_OK) {
        LOGE("ReadSampleBuffer 失败 %{public}d", static_cast<int>(readErr));
        result = readErr;
        outputDone = true;
        break;
      }
      OH_AudioCodec_PushInputBuffer(codec, inputIndex);
    }
    if (outputDone) {
      break;
    }

    // 取输出
    uint32_t outputIndex = 0;
    OH_AVErrCode query = OH_AudioCodec_QueryOutputBuffer(codec, &outputIndex, kTimeoutUs);
    if (query == AV_ERR_TRY_AGAIN_LATER) {
      if (inputDone) {
        // 输入已尽且暂时没有输出，再等一轮；超过阈值就退出避免死循环
        static int spin = 0;
        if (++spin > 2000) {
          outputDone = true;
        }
      }
      continue;
    }
    if (query != AV_ERR_OK) {
      LOGE("QueryOutputBuffer 失败 %{public}d", static_cast<int>(query));
      result = query;
      break;
    }
    OH_AVBuffer *outputBuffer = OH_AudioCodec_GetOutputBuffer(codec, outputIndex);
    if (outputBuffer == nullptr) {
      result = kDecodeFailed;
      break;
    }
    OH_AVCodecBufferAttr attr;
    memset(&attr, 0, sizeof(attr));
    if (OH_AVBuffer_GetBufferAttr(outputBuffer, &attr) != AV_ERR_OK) {
      result = kDecodeFailed;
      OH_AudioCodec_FreeOutputBuffer(codec, outputIndex);
      break;
    }
    if (attr.size > 0) {
      const uint8_t *data = OH_AVBuffer_GetAddr(outputBuffer);
      const int64_t bytes = attr.size;
      if (data != nullptr && bytes > 0) {
        const int64_t nextBytes =
            static_cast<int64_t>(pcm.size() * sizeof(int16_t)) + bytes;
        if (nextBytes > kMaxPcmBytes) {
          result = kTooLarge;
          OH_AudioCodec_FreeOutputBuffer(codec, outputIndex);
          break;
        }
        const size_t oldCount = pcm.size();
        pcm.resize(oldCount + static_cast<size_t>(bytes / 2));
        memcpy(pcm.data() + oldCount, data, static_cast<size_t>(bytes));
      }
    }
    if ((attr.flags & AVCODEC_BUFFER_FLAGS_EOS) != 0) {
      OH_AudioCodec_FreeOutputBuffer(codec, outputIndex);
      outputDone = true;
      break;
    }
    OH_AudioCodec_FreeOutputBuffer(codec, outputIndex);
    if (inputDone && attr.size == 0) {
      outputDone = true;
    }
  }

  OH_AudioCodec_Stop(codec);
  OH_AudioCodec_Destroy(codec);
  OH_AVDemuxer_Destroy(demuxer);
  OH_AVSource_Destroy(source);
  return result;
}

/** 读 N-API 的字符串参数。 */
bool getStringArg(napi_env env, napi_value value, std::string &out) {
  size_t length = 0;
  if (napi_get_value_string_utf8(env, value, nullptr, 0, &length) != napi_ok) {
    return false;
  }
  out.resize(length);
  if (length > 0) {
    if (napi_get_value_string_utf8(env, value, &out[0], length + 1, &length) != napi_ok) {
      return false;
    }
  }
  return true;
}

bool getDoubleArg(napi_env env, napi_value value, double &out) {
  return napi_get_value_double(env, value, &out) == napi_ok;
}

napi_value makeInt(napi_env env, int32_t value) {
  napi_value result = nullptr;
  napi_create_int32(env, value, &result);
  return result;
}

/**
 * transformToWav(inputPath, outputPath, pitch) -> number
 *
 * pitch 取上游 VoiceEffectAudio 的区间 [MIN_PITCH, MAX_PITCH] = [0.4, 2.5]，
 * 越界由调用方（ArkTS 侧 voiceEffectPitchOf）钳制，这里再兜一次底。
 */
napi_value TransformToWav(napi_env env, napi_callback_info info) {
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  if (napi_get_cb_info(env, info, &argc, args, nullptr, nullptr) != napi_ok || argc < 3) {
    return makeInt(env, kBadArgs);
  }
  std::string inputPath;
  std::string outputPath;
  double pitch = 1.0;
  if (!getStringArg(env, args[0], inputPath) || !getStringArg(env, args[1], outputPath) ||
      !getDoubleArg(env, args[2], pitch)) {
    return makeInt(env, kBadArgs);
  }
  if (inputPath.empty() || outputPath.empty()) {
    return makeInt(env, kBadArgs);
  }
  if (pitch < 0.4) {
    pitch = 0.4;
  }
  if (pitch > 2.5) {
    pitch = 2.5;
  }
  // 音高为 1 时无需转码，调用方应当提前跳过；真走到这里也直接复制，省一次解码。
  if (pitch > 0.999 && pitch < 1.001) {
    FILE *in = fopen(inputPath.c_str(), "rb");
    if (in == nullptr) {
      return makeInt(env, kCannotOpen);
    }
    FILE *out = fopen(outputPath.c_str(), "wb");
    if (out == nullptr) {
      fclose(in);
      return makeInt(env, kWriteFailed);
    }
    char buffer[8192];
    size_t readBytes = 0;
    while ((readBytes = fread(buffer, 1, sizeof(buffer), in)) > 0) {
      fwrite(buffer, 1, readBytes, out);
    }
    fclose(in);
    fclose(out);
    return makeInt(env, kOk);
  }

  const int32_t fd = open(inputPath.c_str(), O_RDONLY);
  if (fd < 0) {
    LOGE("open 失败 %{public}s", inputPath.c_str());
    return makeInt(env, kCannotOpen);
  }
  struct stat statBuf;
  int64_t fileSize = 0;
  if (fstat(fd, &statBuf) == 0) {
    fileSize = statBuf.st_size;
  }

  std::vector<int16_t> pcm;
  AudioInfo audioInfo;
  const int32_t decodeResult = decodeToPcm(fd, 0, fileSize, pcm, audioInfo);
  close(fd);
  if (decodeResult != kOk) {
    LOGE("解码失败 %{public}d", decodeResult);
    return makeInt(env, decodeResult);
  }
  LOGI("解码完成 %{public}zu 采样 rate=%{public}d ch=%{public}d", pcm.size(),
       audioInfo.sampleRate, audioInfo.channelCount);

  // Sonic：只做变调（speed 保持 1，语速仍由 AVPlayer 负责）
  sonicStream stream = sonicCreateStream(audioInfo.sampleRate, audioInfo.channelCount);
  if (stream == nullptr) {
    return makeInt(env, kDecodeFailed);
  }
  sonicSetSpeed(stream, 1.0f);
  sonicSetPitch(stream, static_cast<float>(pitch));
  sonicSetRate(stream, 1.0f);

  std::vector<int16_t> output;
  output.reserve(pcm.size() + pcm.size() / 2);
  constexpr int kChunkSamples = 4096;
  int16_t outChunk[kChunkSamples * 8];
  size_t consumed = 0;
  while (consumed < pcm.size()) {
    size_t chunk = pcm.size() - consumed;
    if (chunk > kChunkSamples) {
      chunk = kChunkSamples;
    }
    sonicWriteShortToStream(stream, pcm.data() + consumed, static_cast<int>(chunk));
    consumed += chunk;
    int available = 0;
    do {
      available = sonicReadShortFromStream(stream, outChunk, kChunkSamples * 8);
      if (available > 0) {
        output.insert(output.end(), outChunk, outChunk + available);
      }
    } while (available > 0);
  }
  // 冲刷尾部
  sonicFlushStream(stream);
  int available = 0;
  do {
    available = sonicReadShortFromStream(stream, outChunk, kChunkSamples * 8);
    if (available > 0) {
      output.insert(output.end(), outChunk, outChunk + available);
    }
  } while (available > 0);
  sonicDestroyStream(stream);

  LOGI("变调完成 pitch=%{public}f 输入=%{public}zu 输出=%{public}zu", pitch, pcm.size(),
       output.size());

  if (!writeWav(outputPath, output, audioInfo.sampleRate, audioInfo.channelCount)) {
    return makeInt(env, kWriteFailed);
  }
  return makeInt(env, kOk);
}

}  // namespace

static napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor desc[] = {
      {"transformToWav", nullptr, TransformToWav, nullptr, nullptr, nullptr, napi_default,
       nullptr},
  };
  napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
  return exports;
}

static napi_module g_sonicModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "legadosonic",
    .nm_priv = nullptr,
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterSonicModule(void) {
  napi_module_register(&g_sonicModule);
}
