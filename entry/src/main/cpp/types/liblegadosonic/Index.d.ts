/**
 * 变调不变速（对齐上游 `VoiceEffectAudio.kt` 的 `PlaybackParameters.pitch`）。
 *
 * 上游靠 Media3 内置的 Sonic（`VoiceEffectAudio.kt:15`），本地 AVPlayer 只有 `setPlaybackRate`、
 * OHAudio 只有 `SetSpeed`，都没有 pitch，所以把同一个 Sonic 编进来：
 * native 解复用 + 解码成 PCM，Sonic 只改音高，再写回 WAV 交给 AVPlayer 播放。
 *
 * 返回值约定：
 * - `0` 成功
 * - `-1` 打不开输入文件
 * - `-2` 参数不合法
 * - `-6` 没有音频轨道
 * - `-7` 解码失败
 * - `-8` 写输出失败
 * - `-9` PCM 超出上限
 * - 正数：底层（OH_AVCodec / OH_AVDemuxer）错误码
 */

/**
 * 把 `inputPath` 的音频变调到 `pitch` 倍后写到 `outputPath`（WAV）。
 *
 * @param inputPath 输入音频路径（mp3/aac/m4a 等，由系统解复用器识别）
 * @param outputPath 输出 WAV 路径
 * @param pitch 音高倍率，桥内钳制到 [0.4, 2.5]（同上游 `MIN_PITCH`/`MAX_PITCH`）；
 *              等于 1 时直接复制文件，不解码
 */
export declare function transformToWav(inputPath: string, outputPath: string, pitch: number): number;
