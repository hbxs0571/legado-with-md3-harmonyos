# 云 TTS（Cloud TTS）实现任务书 —— 引擎、七家 provider、合成器、界面

> 这份文件是给你（执行方）的任务书，不是参考材料。按批次做，每批一次提交。
> 所有行号是开工时的值，动手前用 grep -n 现取；本文与现场不一致时以现场为准，并在报告里记一句。

## 一、这份任务书是什么

你要把上游 `legado-with-MD3` 的**云 TTS**（`CloudTts*` 一整套）实现到本地 `legado-with-md3-harmonyos`（ArkTS / ArkUI）。

### 1.1 云 TTS 与本地已有的 HTTP TTS 是两件事

本地已经有一套 **HTTP TTS**（用户在朗读设置里填一条 URL 源，服务端按 `{url}?text=&speed=&tone=` 返回音频）。它有 1,900 行左右的实现：

| 本地文件 | 行数 | 干什么 |
| --- | --- | --- |
| `entry/src/main/ets/readaloud/HttpTtsPlayer.ets` | 490 | 合成请求、音频落盘、AVPlayer 播放、缓存清理 |
| `entry/src/main/ets/readaloud/SystemTtsPlayer.ets` | 593 | 统一朗读门面，内部切换「系统 TTS」与「HTTP 模式」 |
| `entry/src/main/ets/data/HttpTtsRepository.ets` | 241 | `httpTTS` 表读写 |
| `entry/src/main/ets/data/HttpTtsImporter.ets` | 209 | `httpTTS.json` 解析 |
| `entry/src/main/ets/data/HttpTtsSelectionRepository.ets` | 40 | 当前选中的源 / 音色 |
| `entry/src/main/ets/data/ReadAloudVoiceRepository.ets` | 313 | `read_aloud_voices` 表读写（14 字段对齐上游） |
| `entry/src/main/ets/pages/ReadAloudEnginePage.ets` | 308 | 「朗读引擎与音色」页（目前只有 HTTP 那半） |

**云 TTS 不一样**：用户不需要填 URL，而是在界面上选一家云服务商（OpenAI / Gemini / MiMo / Azure / 阿里云 / AWS Polly / 火山引擎），填 API Key，选音色，直接由本地发 HTTP 请求合成。本地这套**一行都没有**：

- `entry/src/main/ets` 里 cloudTts 只命中 2 行，都是 `pages/ReadAloudEnginePage.ets` 的注释（`:8` 说「对齐上游 CloudTtsScreen.kt 的视觉骨架」、`:240` 说「上游这一处是 CloudTtsEngineEditorSheet」），**没有实现**。
- `data/RdbSchema.ets` 没有 `cloud_tts_engines` 表。
- `readaloud/` 下只有 `HttpTtsPlayer` / `SystemTtsPlayer` / `SpeechSegmenter` / `ReadAloudBackgroundTask` 四个文件。

所以这是**新增**，不是修补。但两边共用播放器、共用音色表、共用朗读设置，所以你必须先读懂已有那套再动手。

### 1.2 五批的范围（每批一次提交）

| 批 | 做什么 | 新建 / 改动 | 上游对应物与行数 |
| --- | --- | --- | --- |
| 1 | 云 TTS 引擎的数据层：表、仓储、凭证加密、模型 | 新建 `data/CloudTtsEngineRepository.ets`、`data/CloudTtsCredential.ets`、`model/CloudTtsEngine.ets`；改 `data/RdbSchema.ets` | `CloudTtsEngineEntity.kt` 26、`CloudTtsEngineDao.kt` 27、`CloudTtsEngineRepository.kt` 89、`CloudTtsCredentialCipher.kt` 65、`CloudTtsModels.kt` 151、`CloudTtsEngineGateway.kt` 12 |
| 2 | 七家 provider 的 HTTP 客户端与响应解析 | 新建 `readaloud/cloudtts/` 下 8 个文件 | `CloudTtsProvider.kt` 73、`OpenAiCloudTtsProvider.kt` 73、`GeminiCloudTtsProvider.kt` 94、`MimoCloudTtsProvider.kt` 89、`AzureSpeechCloudTtsProvider.kt` 96、`AlibabaCloudTtsProvider.kt` 95、`AwsPollyCloudTtsProvider.kt` 149、`VolcengineCloudTtsProvider.kt` 86 |
| 3 | 合成器、情绪映射、接入朗读播放链 | 新建 `readaloud/CloudTtsSynthesizer.ets`、`readaloud/CloudTtsEmotionMapper.ets`；改 `readaloud/SystemTtsPlayer.ets`、`pages/Index.ets` | `CloudTtsAudioSynthesizer.kt` 98、`CloudTtsEmotionMapper.kt` 93、`CloudTtsRoleInstructionMapper.kt` 20、`CloudTtsVoiceConfig.kt` 21 |
| 4 | 「朗读引擎与音色」页扩成上游形态：双页签三分区、引擎编辑器、音色预设编辑器、试听、导入导出、默认引擎作用域 | 改 `pages/ReadAloudEnginePage.ets`（308 → 约 900）、`pages/Index.ets` 接线 | `CloudTtsScreen.kt` 1337、`CloudTtsContract.kt` 224、`CloudTtsViewModel.kt` 1324 |
| 5 | 离线契约测试：本机起 mock 服务、七家响应样本、AWS SigV4 测试向量 | 新建 `scripts/cloudtts-mock.mjs`、`scripts/cloudtts-contract-check.mjs` | 无对应物（本地自建，理由见批 5） |

上游文件都在 `N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/` 下，上面只写了相对路径。

### 1.3 不做的七件事（每件都有理由，不是省事）

1. **角色表演指令**（`CharacterPerformanceInstructionBuilder.kt` 52）。它吃 `CharacterPerformanceProfile`，那份数据来自音色池与 AI 角色分配；本地 `pages/ReadAloudConfigPanel.ets:204` 已写明「多角色朗读、角色配音分配、音色池依赖上游 AI 角色体系，本工程未实现」。批 3 只做**情绪**与**思维（thought）**两类指令，不做角色。
2. **音色池**（`VoicePoolStore` / `BookVoiceCastingScreen.kt` 635）。同上，依赖 AI 角色体系。批 4 的音色行不做「加入音色池」按钮。
3. **HTTP TTS 的登录链路**（`loginUrl` / `loginUi` / `loginCheckJs` / `jsLib`）。依赖 Rhino JS 引擎；`readaloud/HttpTtsPlayer.ets:19-23` 已声明「这些字段只保留不执行」。批 4 的 HTTP 引擎行不做「登录」按钮。
4. **备份互通**。实测上游 `help/storage` 目录里搜 `cloud_tts_engines` 与 `CloudTtsEngine` 都是 0 命中——**上游自己就不备份云 TTS 引擎**（大概因为凭证是设备密钥加密的）。所以本地也不写 `cloudTtsEngines.json`，不改 `data/BackupRepository.ets`。
5. **系统 TTS 引擎分区**先不排进批 4。上游 `CloudTtsScreen.kt:437` 有「系统引擎」分区（`EngineSectionTitle(R.string.cloud_tts_system_engines)`），但本地 `readaloud/SystemTtsPlayer.ets:1` 用的是 `@kit.CoreSpeechKit` 的 `textToSpeech.createEngine`，**有没有「列出系统里全部 TTS 引擎」的 API 我没核到**。开工第一步去核（命令见 6.9）；**核不到就明确写「本地无此能力」，把这一分区从界面移除**，不许画一个空分区。
6. **不改 `docs/parity/` 任何状态列**。盘面合计是 1226，改一行就破数；改判要单独提。
7. **不改 `docs/FEATURES.md` 与 `docs/KNOWN-ISSUES.md`**，除批 5 允许追加的一节（见 5.6）。

### 1.4 三条硬边界

- **不碰 `data/BackupRepository.ets`**（3,789 行，正在被别的会话改）。
- **不重置别人的暂存区**。这个仓库多个会话共用一个 index，提交一律 `git commit -F <msg> -- <路径列表>`，不用 `git add -A`。
- **没有 API Key 也能验收**：批 5 的 mock 服务就是干这个的。不许声称「已跑通真实 OpenAI」——你没 key。

---

## 二、起点

开工先跑这三条，把结果贴进报告：

```bash
cd "<workspace>/legado-with-md3-harmonyos" && git log -1 --format='%h %ad %s' --date=short && git status --short | head -40
cd "<workspace>/legado-with-MD3" && git log -1 --format='%h %ad %s' --date=short
cd "<workspace>/legado-with-md3-harmonyos" && python scripts/parity-rows.py | tail -3
```

口径三条：

1. 本地所有行号以**你自己的工作副本**为准，本文的行号是开工时的快照。
2. 上游 `legado-with-MD3` 当前副本 HEAD 是 `bba5c64`（2026-10-26），**早于上游 core/comic 包拆分**（最新发布版 `3.26.30`，2026-11-19）。本任务对标**基础包（core）**；comic 独有的本地推理 / 本地 OCR / 擦字 / 气泡检测不在范围。
3. 云 TTS 七家 provider 都是**在线服务**，没有一项落在 comic 专有能力里。

---

## 三、你的产出

全程只写一个报告文件：`N:/HarmonyProjects/tmp/cloudtts-impl-report.md`。五块，按批追加，不整份重写。

1. **基线**：三条 git 命令的原文输出、盘面合计、第 0 步十项的实测值。
2. **每批一节**：批号 / 改了哪些文件（`git show --stat <hash>` 原文）/ 关键决策与理由 / 验收命令与输出原文。
3. **七家 provider 对照表**：| provider | 上游文件行号 | 本地文件行号 | 鉴权方式 | 音频格式 | 音色目录来源 | 测试方法 |
4. **没做的与为什么**：1.3 那七条逐条落地说明 + 你额外发现的不做项。
5. **已知限制**：没有 key 时哪些没验、跨设备凭证、系统引擎分区、SSE 断流的实际表现。

报告里的每条断言都要带 `文件:行号` 或命令输出；写「没有 X」必须带 0 命中命令（见 5.2）。

---

## 四、开工前必须接受的六条事实

### 4.1 本地已有 HTTP TTS，云 TTS 要长在它旁边，不是替换

`readaloud/SystemTtsPlayer.ets` 是朗读的统一门面：`configureHttp(context, source, voice, rate)` 决定走不走 HTTP（`:123-135`），`isHttpMode()` 返回 `this.httpSource !== null`。系统 TTS 走 `@kit.CoreSpeechKit` 的 `textToSpeech.createEngine`（`:1`、`:513`）。

批 3 要做的是**加第三种模式**，不是改掉前两种。建议做法：把 `configureHttp` 的语义升成「配置当前引擎」——`HttpTts` 源、云 `CloudTtsEngine` + 音色二选一，二者都为空就回系统 TTS。**具体签名你自己定，但必须满足**：

- 现有两个调用点行为不变：`pages/Index.ets:9580` 的 `configureHttp(null, null, null, rate)` 仍表示「用系统 TTS」；`pages/Index.ets:9585` 的 `configureHttp(context, source, voice, rate)` 仍表示「用 HTTP 源」。
- `pages/Index.ets:9895` 与 `:9907` 的 `isHttpMode()` 判断仍只在 HTTP 源下为真（云 TTS 不是 HTTP 源，别让它误进 HTTP 缓存清理分支）。
- 朗读胶囊、后台任务（`readaloud/ReadAloudBackgroundTask.ets` 186 行）看到的仍是同一套状态。

### 4.2 音色表已经通用，云音色复用同一张表

`model/ReadAloudVoice.ets` 60 行，14 字段逐字对齐上游 `ReadAloudSpeech.kt`（`read_aloud_voices` 表），其中 `engineType` 注释原文是「上游 engineType: String；httpTTS 源音色取 http」。

云 TTS 的音色就用同一张表，`engineType` 取 provider 的存储值（`openai_speech` / `gemini_tts` / `mimo` / `azure_speech` / `alibaba_cloud` / `aws_polly` / `volcengine`），`engineId` 指向 `cloud_tts_engines.id`，`traitsJson` 存 `CloudTtsVoiceConfig`（见 4.4）。

**不要在音色表上加列，也不要新建第二张音色表。** 现有 `data/ReadAloudVoiceRepository.ets` 313 行的 8 个公开方法（`load` / `getAll` / `listBySource` / `loadHttpVoices` / `exportVoices` / `importVoices` / `save` / `replaceHttpVoices`）够用；缺「按 engineType + engineId 查」的读法就在这个文件里加，别另起一个仓储。

### 4.3 凭证加密：本地必须自己生成密钥，前缀仍是 `enc:v1:`

上游 `data/security/CloudTtsCredentialCipher.kt`（65 行）用 **AndroidKeyStore 的 AES/GCM** 加密 `apiKey` 与 `secretKey`，落盘形式 `enc:v1:` + Base64(IV‖密文)，密钥别名 `legado_cloud_tts_credentials_v1`。

鸿蒙侧等价物：`@ohos.security.huks`（生成并持有密钥）+ `@ohos.security.cryptoFramework` 的 `cipher`（AES-GCM）。**必须满足三条**：

- 存储格式仍是 `enc:v1:` 前缀 + Base64（字段格式与上游一致，便于将来跨端读字段结构）；
- 密钥不可导出，不出现在任何 `preferences` / 日志 / 报告里；
- **跨设备/跨平台解不开**：上游设备密钥在本机不存在，所以读到一个非本机写的 `enc:v1:` 密文时，解出来是空——按「凭证缺失，让用户重填」处理，**不许报错崩溃，也不许把密文原样当 key 发出去**。这条写进报告的「已知限制」。

如果 HUKS 的 GCM 会话写法在工程里已有先例（搜 `huks` 看备份加密有没有用过），照已有写法；没有就自己写，别引第三方库。

### 4.4 `traitsJson` 的键名写死，不许改名

`CloudTtsVoiceConfig.kt`（21 行）12 个字段全部带 `@SerializedName`，键名是 `locale` / `style` / `role` / `instructions` / `automaticEmotion` / `characterPersonality` / `thoughtPerformance` / `speed` / `pitch` / `volume` / `format` / `sampleRate`。

本地写 `traitsJson` 时**逐字用这些键名**（`JSON.stringify` 手写对象即可，不要用缩写）。默认值：字符串 `""`、`speed`/`pitch`/`volume` 为 `1`、`format` 为 `"mp3"`、三个布尔为 `null`（不是 `false`——`null` 表示「跟随默认」，上游靠这个区分）。

### 4.5 AWS Polly 的 SigV4 要自己算，SDK 没有现成签名器

`@ohos.net.http` 只发请求不管签名。可用的底层件都在：`@ohos.security.cryptoFramework` 的 `createMd('SHA256')` 与 `createMac('HMAC|SHA256')`、`@ohos.util` 的 `Base64Helper`、`@ohos.net.http` 的 `request`。

上游 `AwsPollyCloudTtsProvider.kt` 149 行的签名流程（照抄语义，别自己发明）：

1. `amzDate = yyyyMMdd'T'HHmmss'Z'`（UTC）、`dateStamp = yyyyMMdd`。
2. `payloadHash = hex(sha256(bodyBytes))`；`contentType` 按格式定（Polly 用 `application/x-www-form-urlencoded` 或 JSON，照上游）。
3. `canonicalRequest` 五行：方法 / 规范化 URI / 规范化 query / 四个头（`content-type`、`host`、`x-amz-content-sha256`、`x-amz-date`）/ `signedHeaders` 列表 / `payloadHash`。头必须按小写名字典序排，值去掉首尾空格、内部连续空白压成一个。
4. `scope = dateStamp + '/' + region + '/polly/aws4_request'`；`stringToSign = "AWS4-HMAC-SHA256\n" + amzDate + "\n" + scope + "\n" + hex(sha256(canonicalRequest))`。
5. `signingKey` 四层 HMAC 依次：`"AWS4"+secret` → `dateStamp` → `region` → `"polly"` → `"aws4_request"`（每层都输出原始字节当下一层的 key，最后 `hmac(signingKey, stringToSign)` 取 hex 才是 signature）。
6. `Authorization: AWS4-HMAC-SHA256 Credential=<accessKey>/<scope>, SignedHeaders=<signedHeaders>, Signature=<signature>`。

**必须有测试向量**：AWS 官方文档给了「example」那组固定输入输出，把它的期望签名抄进批 5 的断言里。算错一个字节，Polly 只会回 403 `SignatureDoesNotMatch`，光看日志查不出来。

### 4.6 没有 API Key 也能验收 —— 这是硬要求

七家里没有一家你能真调（没 key）。所以批 5 必须建一套**离线契约测试**，否则「写完没验」等于没做：

- `scripts/cloudtts-mock.mjs`：一个零依赖的 Node HTTP 服务，按路径模拟七家的响应（OpenAI 回二进制 mp3、Gemini 回 `inlineData` base64、MiMo 回 SSE 三帧、阿里云回 SSE、Azure 回音色列表 JSON、Polly 回二进制、火山回 base64 JSON）。
- 七个固定响应体样本放 `scripts/cloudtts-fixtures/`，每个 provider 一个 JSON 描述「请求断言 + 响应体」。
- `scripts/cloudtts-contract-check.mjs`：起 mock → 把你实现的 provider 逐个指向它 → 断言「请求方法 / 路径 / 认证头 / body 关键字段 / 解析出的音频字节数」五项。

**这条的意义**：契约能测的部分全测掉（路径、头、body、解析、格式转换），测不掉的部分（真实音质、真实限流、真实错误码）在报告里明写「未验，无 key」。不许把 mock 通过写成「已跑通」。

---

## 五、通用规矩（五批都要守）

### 5.1 还原口径：先对齐上游语义，再谈本地写法

这条项目的最高宗旨是「还原上游」。具体到云 TTS：

- 字段名、枚举存储值、`traitsJson` 键名、`enc:v1:` 前缀、SSE 帧解析、SigV4 计算顺序 —— **一律照上游**，不许改名、不许换单位、不许「顺手优化」。
- 界面结构与文案照上游 `CloudTtsScreen.kt`（批 4）。上游没有的控件不要加；上游有的控件不要省（省了要写理由）。
- 上游用 Compose、本地用 ArkUI，**形态允许不同，语义不许变**。例如上游 `ModalBottomSheet` 就是本地 `bindSheet`；上游 `FloatingActionButton` 本地没有对应组件（全仓 `FloatingActionButton` 0 命中），用现有菜单按钮或新增一个简单浮动按钮，但**两个菜单项（加云引擎 / 加 HTTP 引擎）一个都不许少**。

### 5.2 行号现取，数字由命令产出

- 本文所有行号都是 2026-11-23 的实测值，你动手时可能已经变了。**每个 `文件:行号` 在引用前用 `grep -n` 现取一次**；对不上就更新报告，不要沿用本文。
- 任何计数（多少行、多少个 provider、多少音色）都必须由命令产出并贴原文，禁用「约」「若干」「几十处」。
- 写「本地没有 X」必须带 0 命中命令与完整输出，不许只写结论（工作区根 `错误.txt` 的 `E-014` 记过一次教训：`grep -c "export const X "` 得 0 是因为声明写成 `export const X: number`）。

### 5.3 只用现有设计令牌，不许写字面量

- 字号：从 `entry/src/main/ets/components/typography/TypographyTokens.ets` 取名（52 个 export）。**`.fontSize(数字字面量)` 在 `entry/src/main/ets` 内应保持 0 处**，写完用 `grep -rn 'fontSize([0-9]' entry/src/main/ets --include=*.ets | wc -l` 验（应为 0）。
- 间距/圆角/时长/折叠阈值：从 `entry/src/main/ets/components/UiTokens.ets` 取（21 个常量，含 `ROW_PADDING_H` 16 / `ROW_PADDING_V` 14 / `DURATION_FADE` 220 / `HEADER_COLLAPSE_THRESHOLD` 70 / `HEADER_EXPAND_THRESHOLD` 24）。
- 颜色：从主题色位取（`themeColorSurface` / `themeColorSurfaceContainerHigh` 等，经 `@StorageProp`），不许写 `'#1A1B21'` 这类死值。
- 图标：一律用 `entry/src/main/ets/components/AppGlyph.ets`（`AppGlyph({ name: ..., glyphSize: ..., tint: ... })`），不许 `Image($r('app.media.xxx'))` 直接引。
- 分组容器：成组的设置行用 `components/ThemeGroupColumn.ets`（圆角读 `themeGroupRadius`，不是 `themeCardRadius`）。

### 5.4 文件白名单（只许动这些）

**批 1**：新建 `entry/src/main/ets/model/CloudTtsEngine.ets`、`entry/src/main/ets/data/CloudTtsEngineRepository.ets`、`entry/src/main/ets/data/CloudTtsCredential.ets`；改 `entry/src/main/ets/data/RdbSchema.ets`（加 `cloud_tts_engines` 表 + `version` 10 → 11 + 迁移分支）。

**批 2**：新建 `entry/src/main/ets/readaloud/cloudtts/` 下 8 个文件 —— `CloudTtsProvider.ets`（接口 + 7 家的 `CloudTtsProviderProfile` 表）、`OpenAiCloudTtsProvider.ets`、`GeminiCloudTtsProvider.ets`、`MimoCloudTtsProvider.ets`、`AzureSpeechCloudTtsProvider.ets`、`AlibabaCloudTtsProvider.ets`、`AwsPollyCloudTtsProvider.ets`、`VolcengineCloudTtsProvider.ets`。**不改其他任何文件。**

**批 3**：新建 `entry/src/main/ets/readaloud/CloudTtsSynthesizer.ets`、`entry/src/main/ets/readaloud/CloudTtsEmotionMapper.ets`；改 `entry/src/main/ets/readaloud/SystemTtsPlayer.ets`、`entry/src/main/ets/pages/Index.ets`（接线，只动朗读相关那几段）。

**批 4**：改 `entry/src/main/ets/pages/ReadAloudEnginePage.ets`（扩到约 900 行以内）、`entry/src/main/ets/pages/Index.ets`（若需新路由）。面板用本页内的 `@Builder` 配 `bindSheet`，**不新建组件文件**；确实放不下才新建 `components/CloudTtsEngineEditorSheet.ets`，且在报告里说明为什么。

**批 5**：新建 `scripts/cloudtts-mock.mjs`、`scripts/cloudtts-contract-check.mjs`、`scripts/cloudtts-fixtures/` 下 7 个 JSON；新建 `entry/src/main/ets/pages/CloudTtsContractCheckPage.ets`，并允许在 `entry/src/main/ets/pages/Index.ets` 加**一条**路由分支指向它（照调试页接法）；允许在 `docs/KNOWN-ISSUES.md` 末尾追加一节「云 TTS 当前限制」（≤40 行）。

**任何一批都不许动**：`data/BackupRepository.ets`（3,789 行）、`docs/parity/` 十表、`docs/FEATURES.md`、`data/ReadAloudVoiceRepository.ets` 的方法签名（加方法可以，改签名不行）、`components/BookCard.ets`（已知死代码）。

### 5.5 每批一次提交，pathspec 形式

这个仓库多个会话共用一个 index。**提交一律**：

```bash
cd "<workspace>/legado-with-md3-harmonyos"
git commit -F /tmp/ct-msg.txt -- <本批文件路径列表>
```

`git add -A` 会把别人暂存的东西一起吞掉（工作区根 `错误.txt` 的 `E-004` 记过真实事故：一次 `git commit -m` 吞了并发会话 11 个已暂存文件）。若真吞了：`git reset --soft HEAD~1` → `git reset -q` → 只 add 自己那批 → 重提交 → 把对方文件重新 `git add` 回去。

提交信息模板（`type(scope): 中文描述`）：

- 批 1：`feat(cloudtts): 云 TTS 引擎表、仓储与凭证加密（RdbSchema 升 11）`
- 批 2：`feat(cloudtts): 七家 provider 的 HTTP 客户端与响应解析`
- 批 3：`feat(cloudtts): 合成器、情绪映射与朗读链路第三种模式`
- 批 4：`feat(cloudtts): 朗读引擎页扩成双页签三分区与四个编辑器`
- 批 5：`test(cloudtts): 七家离线契约测试与 mock 服务`

### 5.6 文档只许改一处

除批 5 允许的那节 `docs/KNOWN-ISSUES.md`，其他文档一律不动。特别是：

- `docs/parity/` 十表一行不碰（合计 1226，改一行就破数）；
- `docs/FEATURES.md` 不碰（它的表结构由 parity 状态列驱动，你自己写会与台账打架）；
- `docs/CURRENT.md` 是本地活文档（被 `.gitignore` 忽略），也不要动。

### 5.7 构建

```bash
export JAVA_HOME="D:/Program Files/Huawei/DevEco Studio/jbr"
export DEVECO_SDK_HOME="D:/Program Files/Huawei/DevEco Studio/sdk"
cd "<workspace>/legado-with-md3-harmonyos"
node "$HOME/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js" \
  --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

- 这条在沙箱下会报 `spawn EPERM`，需要 `danger-full-access`（`hdc` 不需要提权，别搞混）。
- 批 1 改了 `RdbSchema.ets`，**必须重编**，否则设备上的库还是 10 版。
- 若报 `UP-TO-DATE` 而你没改代码，删三目录后重试：`entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache`。
- 每次构建把日志落到 `N:/HarmonyProjects/tmp/cloudtts-build-bN.log`，报告里贴 `BUILD SUCCESSFUL` 那行原文。

### 5.8 设备与模拟器锁

批 1–3 **不需要设备**（纯静态 + 假 provider 单测）。**批 4 的界面走查与批 5 的契约测试都要上机**（批 5 见 11.4）：

```bash
bash scripts/emu.sh who          # 先看有没有别的对话占用
bash scripts/emu.sh claim --session <你的会话名> --for "云 TTS 批 4 界面走查"
bash scripts/emu.sh release --session <你的会话名>
```

被别人占着就等，不要抢（`AGENTS.md` 有这条约束）。走查用 `bash scripts/emu.sh tree` / `tap-text` / `shot` / `diff`，不要盲点坐标。

---

## 六、第 0 步：复算十项（半小时内做完，做不完就先别开工）

把下面十条的实测值贴进报告。**任何一条与本文不符，以你的实测为准并在报告里标注差异。**

### 6.1 本地与上游基线

```bash
cd "<workspace>/legado-with-md3-harmonyos" && git log -1 --format='%h %ad %s' --date=short
cd "<workspace>/legado-with-MD3" && git log -1 --format='%h %ad %s' --date=short
```

期望：本地 HEAD 是 2026-11-23 前后；上游 `bba5c64 2026-10-26`。

### 6.2 盘面合计

```bash
cd "<workspace>/legado-with-md3-harmonyos" && python scripts/parity-rows.py | tail -3
```

期望 `合计 1226 行 = 已接 … / 未接 … / 不适用 … / 待定 0`。**已接/未接的具体数字会变（别的会话在改判），只要求「合计 1226」与「待定 0」。**

### 6.3 本地云 TTS 零实现

```bash
cd "<workspace>/legado-with-md3-harmonyos" && grep -rn 'cloudTts\|CloudTts' entry/src/main/ets --include=*.ets
```

期望：只 2 行，都在 `pages/ReadAloudEnginePage.ets` 的注释里。若多了，说明别的会话已经开始做，**立刻停下来报告**。

### 6.4 数据库版本

```bash
cd "<workspace>/legado-with-md3-harmonyos" && grep -n 'version: number' entry/src/main/ets/data/RdbSchema.ets && grep -n 'cloud_tts_engines\|read_aloud_voices' entry/src/main/ets/data/RdbSchema.ets
```

期望：`version` 为 `10`；`read_aloud_voices` 在，`cloud_tts_engines` 不在。

### 6.5 音色表与仓储

```bash
cd "<workspace>/legado-with-md3-harmonyos" && wc -l entry/src/main/ets/model/ReadAloudVoice.ets entry/src/main/ets/data/ReadAloudVoiceRepository.ets && grep -n '^  [a-zA-Z]*(' entry/src/main/ets/data/ReadAloudVoiceRepository.ets
```

期望：60 行 / 313 行；8 个公开方法（`load` `getAll` `listBySource` `loadHttpVoices` `exportVoices` `importVoices` `save` `replaceHttpVoices`）。

### 6.6 上游七家 provider 的体量

```bash
cd "<workspace>/legado-with-MD3/app/src/main/java/io/legado/app/help/readaloud/playback" && wc -l CloudTts*.kt *CloudTtsProvider.kt 2>/dev/null
```

期望：七个 provider 合计 682 行（OpenAi 73 / Gemini 94 / Mimo 89 / Azure 96 / Alibaba 95 / AwsPolly 149 / Volcengine 86），加上 `CloudTtsProvider.kt` 73、`CloudTtsAudioSynthesizer.kt` 98、`CloudTtsEmotionMapper.kt` 93、`CloudTtsRoleInstructionMapper.kt` 20、`CharacterPerformanceInstructionBuilder.kt` 52。

### 6.7 上游不备份云 TTS

```bash
cd "<workspace>/legado-with-MD3" && git grep -rn 'cloud_tts_engines' -- 'app/src/main/java/io/legado/app/help' && echo FOUND || echo 'ZERO-HIT 2>&1'
```

期望 0 命中。这条是 1.3 第 4 条的依据，**必须贴出来**。

### 6.8 朗读链路现状

```bash
cd "<workspace>/legado-with-md3-harmonyos" && grep -n 'configureHttp\|isHttpMode' entry/src/main/ets/readaloud/SystemTtsPlayer.ets entry/src/main/ets/pages/Index.ets
```

期望：`SystemTtsPlayer.ets` 定义两处（`:123` 附近、`isHttpMode`），`Index.ets` 调用 5 处（`:9571` `:9580` `:9585` `:9895` `:9907` 上下）。行号会漂，**以你实测为准**。

### 6.9 系统 TTS 引擎枚举能力（决定批 4 要不要那个分区）

```bash
SDK="D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets"
ls "$SDK/api" | grep -i tts
grep -rn 'getEngines\|getEngineList\|queryEngines' "$SDK/api/@ohos.multimedia.textToSpeech.d.ts" 2>/dev/null | head
grep -rn 'getEngines\|getEngineList' "$SDK/kits" 2>/dev/null | head
```

三种可能结果，各自处置：

1. 找到「列出全部引擎」的 API → 批 4 做系统引擎分区。
2. 只找到 `createEngine(engineParams)`（当前用的）→ **没有枚举**，把系统引擎分区从界面移除，报告写「本地无此能力」并贴命令。
3. 连 `@ohos.multimedia.textToSpeech.d.ts` 都不存在（本次实测就是这样）→ 同上，把搜索范围扩到 `$SDK` 全目录再贴一次结果。

### 6.10 界面旧账

```bash
cd "<workspace>/legado-with-md3-harmonyos" && wc -l entry/src/main/ets/pages/ReadAloudEnginePage.ets && grep -n 'CloudTtsScreen.kt\|CloudTtsEngineEditorSheet' entry/src/main/ets/pages/ReadAloudEnginePage.ets
```

期望：308 行；两处注释（`:8` `:240`）。这两处注释说明前人已经知道有云 TTS 但没做——批 4 落地后把 `:8` 那句「视觉骨架」的措辞改成实际状态。

---

## 七、批 1：云 TTS 引擎数据层

> 这一批不要碰界面，也不要碰朗读播放链。做完之后 `data/` 多一个可用的仓储，界面照旧。

### 7.1 表 `cloud_tts_engines`（照 `ReadAloudVoiceEntity.kt` 的 13 字段）

上游 `data/entities/CloudTtsEngineEntity.kt` 26 行，13 个字段。本地表建在 `data/RdbSchema.ets`，**照该文件里已有表的写法**（`read_aloud_voices` 是最接近的样板：同名同类型的列名风格、主键、时间戳单位）。

| 列 | 类型 | 说明 |
| --- | --- | --- |
| `id` | TEXT PRIMARY KEY | 上游是 `Long` 自增；本地用字符串（`Date.now()` + 随机或 UUID），**别用 RDB 自增**——云引擎要在导入导出与音色引用里当稳定标识 |
| `name` | TEXT NOT NULL | 用户起的名字 |
| `provider` | TEXT NOT NULL | 7 个存储值之一，见 7.2 |
| `baseUrl` | TEXT NOT NULL DEFAULT '' | 留空表示用该 provider 的默认地址 |
| `apiKey` | TEXT NOT NULL DEFAULT '' | **存 `enc:v1:` 密文**（见 7.4） |
| `secretKey` | TEXT NOT NULL DEFAULT '' | 同上，仅 AWS 用 |
| `region` | TEXT NOT NULL DEFAULT '' | Azure / Polly |
| `appId` | TEXT NOT NULL DEFAULT '' | 火山引擎 |
| `model` | TEXT NOT NULL DEFAULT '' | 见 7.2 的模型选项 |
| `optionsJson` | TEXT NOT NULL DEFAULT '{}' | 预留给每家扩展，本期不读写 |
| `enabled` | INTEGER NOT NULL DEFAULT 1 | 0 / 1 |
| `createdAt` | INTEGER NOT NULL | 毫秒时间戳（与本地其他表一致） |
| `updatedAt` | INTEGER NOT NULL | 同上 |

`version` 从 `10` 升到 `11`。迁移写法照 `data/RdbMigration.ets` 已有分支的形状；**升级路径必须是「老库打开后自动建新表」，不许删库重建**（删库会丢用户的书和进度）。

### 7.2 模型 `data/../model/CloudTtsEngine.ets`

```ts
export type CloudTtsProviderType = 'openai_speech' | 'gemini_tts' | 'mimo' | 'azure_speech' | 'alibaba_cloud' | 'aws_polly' | 'volcengine';

export interface CloudTtsEngine {
  id: string;
  name: string;
  provider: CloudTtsProviderType;
  baseUrl: string;
  apiKey: string;      // 内存里是明文；落盘前必须过 CloudTtsCredential.encrypt()
  secretKey: string;
  region: string;
  appId: string;
  model: string;
  optionsJson: string;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}
```

**7 个 provider 的静态资料表**（`displayName` / `defaultModel` / `modelOptions` / `regionOptions` / `audioFormats` / `voiceCatalogType` / `apiKeyLabel` / `modelLabel`）放在批 2 的 `CloudTtsProvider.ets` 里，**不要塞进这个模型文件**。批 1 只负责存取一个「引擎记录」。

上游 `CloudTtsProviderType.fromStorage` 的兜底是 `Mimo`——本地定义一个同语义的 `providerFromStorage(raw: string): CloudTtsProviderType`，遇到不认识的串返回 `'mimo'`，**不许抛异常**（老备份里有脏值不能让界面崩）。

### 7.3 仓储 `data/CloudTtsEngineRepository.ets`

上游是 `CloudTtsEngineDao.kt` 27 + `CloudTtsEngineRepository.kt` 89 两层，本地合成一层（本项目惯例，见 `data/HttpTtsRepository.ets` 241 行的样板）。必须有的方法：

| 方法 | 做什么 | 对应上游 |
| --- | --- | --- |
| `load(context)` | 初始化（建表已在 RdbSchema 做，这里是准备语句） | `Dao` 的 `@Query` 准备 |
| `getAll()` | 全部引擎，按 `createdAt` 升序 | `Repository.observeAll` 等价 |
| `getById(id)` | 单个 | — |
| `getEnabled()` | 只取 `enabled = 1` | — |
| `add(engine)` | 插入，自动补 `createdAt`/`updatedAt`，**返回新 id** | `upsert` |
| `update(engine)` | 更新，自动更 `updatedAt` | `upsert` |
| `remove(id)` | 删除；**同时删该引擎的音色**（`read_aloud_voices` 里 `engineId = id` 的行） | 上游 `delete` + 关联清理 |
| `setEnabled(id, enabled)` | 开关 | — |
| `countByProvider(provider)` | 计数（界面分组用） | — |

`remove` 的级联删除是**必须**的：上游删引擎会连带删音色（否则音色表留下悬空 `engineId`，界面显示一个点不开的音色）。做完写一条断言：插一个引擎 + 两个音色 → 删引擎 → 查音色表该 `engineId` 行数为 0。

### 7.4 凭证 `data/CloudTtsCredential.ets`

上游 `data/security/CloudTtsCredentialCipher.kt` 65 行的语义，三条：

1. 明文 `apiKey` / `secretKey` 落盘前加密，**存储形式是 `enc:v1:` + Base64**；
2. 加密用 AES-GCM，**密钥由系统密钥库持有且不可导出**；
3. 解密失败（跨设备、被篡改、老格式）时**返回空串**，不抛异常。

本地实现：

```ts
// 契约（签名可按工程风格微调，语义不许变）
export async function encryptSecret(plain: string): Promise<string>;   // '' → ''；否则 'enc:v1:' + base64
export async function decryptSecret(stored: string): Promise<string>;  // 非 enc:v1: 前缀 → 原样返回；解不开 → ''
```

`decryptSecret` 里「非 `enc:v1:` 前缀 → 原样返回」这条很重要：它让**首次运行、用户手填的明文 key** 也能读（那时还没加密），并且让批 1 能在不改界面的情况下先跑通。

实现路径按优先级，卡住就换下一条并在报告里写清卡在哪：

1. **HUKS 直接做 AES-GCM**：`@ohos.security.huks` 的 `generateKeyItem`（别名 `legado_cloud_tts_credentials_v1`，`HUKS_ALG_AES` + `HUKS_MODE_GCM` + 256 位）+ `initSession` / `updateSession` / `finishSession`。**先读 `@ohos.security.huks.d.ts` 里 GCM 的参数要求**（nonce、aad 是否必填、长度限制），实测通过再往下写。
2. **HUKS 存密钥材料 + cryptoFramework 加解密**：HUKS 若不支持你要的 GCM 参数组合，就用 HUKS 保存一份随机 32 字节主密钥（用 `importKeyItem` 导入，标注不可导出），加解密时把主密钥当 HMAC 密钥派生 AES key（HKDF 或 HMAC-SHA256 截断），再走 `@ohos.security.cryptoFramework` 的 `Cipher`。**主密钥仍然不出 HUKS**。
3. **退路：只加密不落明文** —— 若前两条都卡住，用 `@ohos.security.cryptoFramework` 生成设备级密钥并写进一个受沙箱保护的私有文件，文件权限 0600；报告里**明写这是降级**，并写清「密钥与密文同机，防的是随手翻库，不是防有设备权限的人」。

**三条红线**：密钥不许进 `preferences`、不许进日志、不许在报告里出现；`decryptSecret` 返回空串时上层不许把空串当 key 发出去（要报「凭证缺失，请重填」）；`enc:v1:` 前缀一个字不许改。

### 7.5 批 1 验收（四条，全都要贴输出）

```bash
# ① 编译
# （见 5.7；贴 BUILD SUCCESSFUL 那行）

# ② 表与版本。上机装包后把库拉下来查
hdc file recv /data/app/el2/100/database/io.legado.harmony/entry/rdb/legado.db /n/HarmonyProjects/tmp/ct-b1.db
python -c "import sqlite3;c=sqlite3.connect('/n/HarmonyProjects/tmp/ct-b1.db');print(c.execute('pragma user_version').fetchone());print(c.execute('select name from sqlite_master where type=\"table\" and name=\"cloud_tts_engines\"').fetchall())"
```

期望：`user_version` 为 11（或 RDB 版本号对应值）、`cloud_tts_engines` 表存在。**库路径以设备实测为准**（`find /data -name 'legado.db' 2>/dev/null`）。

```bash
# ③ 凭证往返：加密后不含明文、解密回原文
# 在 ohosTest 里加一条单测，或临时在调试页调一次，把结果贴报告
```

要求：`encryptSecret('sk-test-12345')` 的结果**不包含** `sk-test`；`decryptSecret(那个结果)` 等于 `sk-test-12345`；`decryptSecret('sk-plain')` 等于 `sk-plain`；`decryptSecret('enc:v1:bm90LWEta2V5')` 等于 `''`（不抛）。

```bash
# ④ 级联删除：删引擎连带删音色
```

插 1 引擎 + 2 音色（`engineId` 指向它）→ `remove(id)` → 查 `read_aloud_voices` 里 `engineId = id` 的行数为 0。

---

## 八、批 2：七家 provider

> 这一批只写「给定引擎配置 + 合成请求 → 音频字节」，**不接播放、不碰界面**。做完之后能用一个临时脚本或单测调用任意一家（指向 mock 或真实端点）。

### 8.1 统一接口（`readaloud/cloudtts/CloudTtsProvider.ets`）

```ts
export interface CloudTtsSynthesisRequest {
  text: string; voiceId: string; locale: string; style: string; role: string;
  instructions: string; speed: number; pitch: number; volume: number;
  format: string; sampleRate: number;
}
export interface CloudTtsAudio { bytes: Uint8Array; format: string; sampleRate: number; }
export interface CloudTtsVoiceDescriptor {
  id: string; displayName: string; locale: string; gender: string;
  styles: string[]; roles: string[]; supportedModels: string[]; sampleRate: number;
}
export interface CloudTtsProviderProfile {
  displayName: string; defaultModel: string; apiKeyLabel: string; modelLabel: string;
  modelOptions: string[]; regionOptions: string[]; audioFormats: string[];
  voiceCatalogType: 'BuiltIn' | 'Remote' | 'Partial';
}
export interface CloudTtsProvider {
  readonly type: CloudTtsProviderType;
  readonly profile: CloudTtsProviderProfile;
  synthesize(engine: CloudTtsEngine, req: CloudTtsSynthesisRequest): Promise<CloudTtsAudio>;
  discoverVoices(engine: CloudTtsEngine): Promise<CloudTtsVoiceDescriptor[]>;
}
export function createCloudTtsProvider(type: CloudTtsProviderType): CloudTtsProvider;
export function providerProfile(type: CloudTtsProviderType): CloudTtsProviderProfile;
```

**`synthesize` 的入参是 `CloudTtsEngine`（含已解密的明文 `apiKey` / `secretKey`）**，provider 内部不做解密——解密在批 3 的合成器里做一次，避免每家都要读密钥库。

七家的公共约定：

- 超时统一 30 秒（上游是 OkHttp 默认 + 单独读超时，本地取 30s 够）；错误时抛 `Error`，消息里带**状态码 + 响应体前 300 字符**（不然后面查不出 403 的原因）。
- **响应体里的 audio 不许超过 20 MB**（防一次合成把内存打爆）；超了抛错。
- `format` 与 `sampleRate` 不支持的组合要**在发请求前**抛错，别等对方回 400。
- 七家里只有 Gemini 与 MiMo/阿里云（SSE 拼 PCM 后）需要**本地封装容器头**：Gemini 回 wav 直接可用；MiMo 与阿里云回裸 PCM，要补 44 字节 WAV 头（`RIFF` + `fmt ` + `data`）。**补头函数只写一次**，放 `CloudTtsProvider.ets` 里导出，三家共用。

### 8.2 OpenAI Speech（`OpenAiCloudTtsProvider.ets`，上游 73 行）

| 项 | 内容 |
| --- | --- |
| 端点 | `POST {baseUrl 或 https://api.openai.com/v1}/audio/speech` |
| 认证 | `Authorization: Bearer <apiKey>`；`Content-Type: application/json` |
| body | `{model, input, voice, response_format, speed, instructions?}` |
| 模型 | `gpt-4o-mini-tts`（默认）、`gpt-4o-mini-tts-2025-12-15`、`tts-1`、`tts-1-hd` |
| 格式 | `mp3`（默认）/ `opus` / `aac` / `flac` / `wav` / `pcm` |
| 音色 | **内置列表**（alloy / ash / ballad / coral / echo / fable / onyx / nova / sage / shimmer / verse 一类）——照上游 `CloudTtsProvider.kt` 里那份列表逐字抄，别自己编 |
| 情绪 | `instructions` 字段（`CloudTtsEmotionMapper` 出英文句子） |
| 响应 | **二进制音频**，不是 JSON。`response_code` 非 200 时按文本读错误 |

易错点：

- `speed` 只接受 `0.25..4`，越界**本地夹紧**而不是发出去（上游是夹紧）。
- `tts-1` / `tts-1-hd` **不支持 `instructions`** —— 上游对这两个模型会把 instructions 丢掉。**照做**，别发（发了会 400）。
- `voice` 必须从内置列表里选；用户填了列表外的值，上游会当错误处理。

### 8.3 Gemini TTS（`GeminiCloudTtsProvider.ets`，上游 94 行）

| 项 | 内容 |
| --- | --- |
| 端点 | `POST {baseUrl}/models/{model}:generateContent` |
| 认证 | 头 `x-goog-api-key: <apiKey>`（**不是 Bearer**） |
| body | `{contents:[{parts:[{text}]}], generationConfig:{responseModalities:['AUDIO'], speechConfig:{voiceConfig:{prebuiltVoiceConfig:{voiceName}}}}}` |
| 模型 | `gemini-3.1-flash-tts-preview` 等（照上游 `modelOptions`） |
| 格式 | 只有 **wav**（响应自带容器，24 kHz）；不要按 `format` 字段转换 |
| 音色 | **内置列表**（prebuilt voice 名，如 Kore / Puck / Charon 一类）；照上游抄 |
| 情绪 | instructions 拼在 text 前（英文句子 + 换行 + 正文） |
| 响应 | `candidates[0].content.parts[0].inlineData.data` → **base64 → wav 字节** |

易错点：

- `baseUrl` 默认 `https://generativelanguage.googleapis.com/v1beta`，但**必须先做 `removeSuffix('/openai')`** —— 用户可能从别处复制了一个 OpenAI 风格地址。同时若用户填的地址以 `/v1` 结尾，上游也是原样拼 `/models/...`，**别自作聪明改路径**。
- 响应里找不到 `inlineData` 说明被安全策略拦了或模型不支持音频输出，错误消息里带上 `candidates[0].finishReason` 与任何 `promptFeedback.blockReason`——否则只看到「解析失败」。
- Gemini 的 wav 是 24 kHz 单声道 16 bit，直接可用；**不要二次采样**。

### 8.4 MiMo 小米（`MimoCloudTtsProvider.ets`，上游 89 行）

| 项 | 内容 |
| --- | --- |
| 端点 | `POST {baseUrl 或 https://api.xiaomimimo.com/v1}/chat/completions` |
| 认证 | 头 `api-key: <apiKey>` |
| body | `{model, messages:[{role:'user',content: instructions 或空串}, {role:'assistant',content:'(style)' + text}], audio:{format:'pcm16', voice: voiceId}, stream:true}` |
| 模型 | 照上游 `modelOptions` |
| 格式 | **只有 pcm16**（24 kHz 单声道），本地补 WAV 头 |
| 音色 | 内置 9 个：`mimo_default`、冰糖、茉莉、苏打、白桦、Mia、Chloe、Milo、Dean；显示名照上游逐字抄 |
| 情绪 | **中文标签**（开心 / 悲伤 / 愤怒 / 恐惧 / 惊讶 / 厌恶 / 小声 / 平静），拼成 `(开心)` 放在 assistant 内容前 |
| 响应 | **SSE 流**：每行 `data: {...}` → `choices[0].delta.audio.data` 是 base64 片段 → **逐段拼成完整 PCM 再包 WAV** |

SSE 解析是这一批最容易写错的地方，三条硬要求：

1. **按行缓冲**。`requestInStream` 给你的 chunk 可能在任意字节处切断，出现「半个 JSON」。必须维护一个字符串缓冲区，只在遇到 `\n` 时才切一行，剩余留在缓冲区里等下一块。
2. **`data: [DONE]` 与空行要跳过**，`data:` 后面可能有一个空格（两种写法都要认）。
3. **解码失败不许整个失败**：某一帧 base64 解不出来就跳过并计数，最后若总字节为 0 才抛错；有部分字节就照常返回（宁可少一点，也别让整段朗读哑掉）。

拼 PCM 的细节：每帧是**裸 16 bit 小端单声道**，直接 `Uint8Array` 顺序拼接即可，**不要**按帧加任何头；拼完再一次性补 WAV 头（`sampleRate` = 24000、`channels` = 1、`bitsPerSample` = 16）。

### 8.5 Azure Speech（`AzureSpeechCloudTtsProvider.ets`，上游 96 行）

| 项 | 内容 |
| --- | --- |
| 端点（音色） | `GET {base}/cognitiveservices/voices/list` |
| 端点（合成） | `POST {base}/cognitiveservices/v1` |
| 认证 | 头 `Ocp-Apim-Subscription-Key: <apiKey>` |
| `base` | 用户填的 `baseUrl`；留空则按 `region` 拼（`https://{region}.tts.speech.microsoft.com` 这一形状，**以文件原文为准**） |
| 合成头 | `Content-Type: application/ssml+xml`；`X-Microsoft-OutputFormat`；`User-Agent: Legado` |
| body | **SSML 字符串**（不是 JSON） |
| 模型 | 照上游 `modelOptions`（对应不同的 `X-Microsoft-OutputFormat`） |
| 音色 | `voiceCatalogType = Remote` → **必须真的去拉 `voices/list`**，不许内置一份 |
| 区域 | 13 个，照上游 `regionOptions` 抄 |
| 响应 | 二进制音频 |

SSML 的形状（照上游拼，`xmlns:mstts` 不能少，否则 `express-as` 被忽略）：

```xml
<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xmlns:mstts='http://www.w3.org/2001/mstts' xml:lang='zh-CN'>
  <voice name='zh-CN-XiaoxiaoNeural'>
    <mstts:express-as style='cheerful' role=''>
      <prosody rate='+0%' pitch='+0%' volume='+0%'>正文</prosody>
    </mstts:express-as>
  </voice>
</speak>
```

易错点：

- **`rate` / `pitch` / `volume` 是「相对百分比」**，上游的换算式是 `"%+" + ((value - 1) * 100).toInt() + "%"`（取整，不是保留小数）。直接写 `speed` 会被 Azure 当解析错误。
- `style` 为空时**整段 `mstts:express-as` 要省略**（保留一个空 style 的属性 Azure 会回 400）。
- 音色名必须带完整 locale 前缀（`zh-CN-XiaoxiaoNeural`）；用户从 `voices/list` 里选的 `ShortName` 就是它，直接用。
- 文本里的 `&` `<` `>` `"` `'` 必须转义，否则 SSML 解析失败。**写一个转义函数，四家共用**（Azure 与火山都用得上）。

### 8.6 阿里云百炼 DashScope（`AlibabaCloudTtsProvider.ets`，上游 95 行）

**这一家我必须先说清楚：完整请求路径与 body 字段名我没逐字确认，你必须打开上游 `AlibabaCloudTtsProvider.kt` 照着抄。** 以下是已确认的骨架：

| 项 | 内容 |
| --- | --- |
| 端点 | `POST {baseUrl 或 https://dashscope.aliyuncs.com/api/v1}` + 具体路径（**抄上游**） |
| 认证 | `Authorization: Bearer <apiKey>`；`X-DashScope-SSE: enable` |
| body | JSON，含 model / input / parameters（**字段名抄上游**） |
| 模型 | `qwen3-tts-flash`、`qwen3-tts-instruct-flash` |
| 格式 | 由响应决定；SSE 给 base64 PCM 时要补 WAV 头，给 URL 时直接下载 |
| 音色 | `voiceCatalogType = Partial`（一部分内置、一部分要拉） |
| 情绪 | **中文 instruction**（`用开心、愉快的情绪朗读` 这类），`CloudTtsEmotionMapper` 出 |
| 响应 | 两种分支：①SSE 逐帧 `data` 里 base64 音频；②响应里给一个音频 URL，直接 GET 下载 |

两条必须照做的：

1. **URL 下载分支**要单独处理超时与体积上限（同上 20 MB），且下载完的字节同样要过格式检查。
2. `instruct` 类模型才吃中文 instruction；非 instruct 模型上游会把 instruction 丢掉——照做。

### 8.7 AWS Polly（`AwsPollyCloudTtsProvider.ets`，上游 149 行）

| 项 | 内容 |
| --- | --- |
| 端点 | `https://polly.{region}.amazonaws.com/v1/speech`（合成）、`/v1/voices`（音色） |
| 认证 | **SigV4**（签名算法见 4.5）；`accessKey = apiKey`、`secretKey = secretKey` |
| body | JSON：`{Text, VoiceId, OutputFormat, Engine, SampleRate}`（**字段名首字母大写，照 Polly API**） |
| 头 | `Content-Type: application/json` + 三个签名头（`host` / `x-amz-content-sha256` / `x-amz-date`） |
| 模型 | `standard` / `neural` / `long-form` / `generative`（对应 Polly 的 `Engine`） |
| 格式 | `mp3` / `ogg_vorbis` / `pcm` |
| 音色 | `voiceCatalogType = Remote` → **必须真拉 `DescribeVoices`**；拉的时候 `Engine` 参数要跟当前模型一致（neural 音色与 standard 音色不通用） |
| 区域 | 13 个（`region` 为空时用默认区域，但**不能留空发请求**——SigV4 的 scope 需要 region） |
| 情绪 | **空**（Polly 无情绪参数；`CloudTtsEmotionMapper` 对 AWS 返回空串是正常的，不是 bug） |
| 响应 | 二进制音频 |

Polly 独有的两个坑：

1. **`Text` 有长度上限**（长文本要切，上游在合成器层切，不在这里）——本批不切，只保证不崩。
2. **`SampleRate` 取值受限**（`8000` / `16000` / `22050` / `24000` 这类固定档）。用户传了一个不在这几档里的值，**就近取最近的一档**，别把非法值发出去。

### 8.8 火山引擎（`VolcengineCloudTtsProvider.ets`，上游 86 行）

| 项 | 内容 |
| --- | --- |
| 端点 | `POST {baseUrl 或 https://openspeech.bytedance.com/api/v1/tts}` |
| 认证 | `Authorization: Bearer;<accessToken>` —— **`Bearer` 后面是分号不是空格**，写错会一直 401 |
| body | JSON：`{app:{appid, token}, user:{uid}, audio:{voice_type, encoding, speed_ratio, volume_ratio, pitch_ratio}, request:{reqid, text, operation:'query'}}` |
| 配置 | 需要 `appId`（引擎记录里的 `appId` 字段）+ `apiKey`（当 accessToken 用） |
| 模型 | 照上游 `modelOptions`；`model` 在这里通常当 `cluster` 用——**以文件原文为准** |
| 格式 | `mp3` / `ogg_opus` / `wav` / `pcm` |
| 音色 | `voiceCatalogType = Partial` |
| 情绪 | 字段 `emotion`，取值 `happy` / `sad` / `angry` / `fear` / `surprise` / `disgust` / `''`（无）/ `neutral` |
| 响应 | JSON：`{code, message, data}`；**`code == 0` 或 `code == 3000` 都算成功**，`data` 是 base64 音频 |

易错点：

- `speed_ratio` 合法区间 `0.2..3`、`pitch_ratio` 与 `volume_ratio` 都是 `0.1..3`。**越界要夹紧**（上游夹紧），不夹会让整段失败。
- 请求里必须有 `reqid`（唯一字符串）；重试时**要换新 reqid**，否则服务端可能返回上一次的缓存。
- `code == 3000` 是「部分成功」，`message` 里可能有警告——**照成功处理**，但在报告里记一句。

### 8.9 批 2 验收

这一批**不做运行验证**（没有 key，mock 在批 5 建）。批 2 的验收是两件事：

1. **编译通过**，贴 `BUILD SUCCESSFUL` 原文。
2. **一张静态对照表**（贴进报告）：每家一行，逐项列出「请求方法 / 路径 / 认证头 / body 关键字段 / 解析路径 / 格式映射」的**本地实现行号**与**上游文件行号**，且两边内容必须能对上。这一张表就是批 5 写断言时的清单。

**不许在这一批声称任何一家「跑通了」。** 你能声称的上限是「契约按上游抄完了，静态对照一致」。

---

## 九、批 3：合成器、情绪映射、接入朗读链路

> 这一批让「选了一家云引擎 + 一个音色 → 点播放 → 出声」这条路真的通。界面仍是旧的（只有 HTTP 那半），所以**验收靠单测与临时调用，不靠点界面**。

### 9.1 `readaloud/CloudTtsEmotionMapper.ets`（上游 93 行，`VERSION = 'emotion-control-v2'`）

9 种情绪：`Cheerful` / `Sad` / `Angry` / `Fearful` / `Surprised` / `Disgusted` / `Whispering` / `Calm` / `Neutral`。每家的输出形态不同，**逐格照上游 `CloudTtsEmotionMapper.kt` 抄**，本文只给已确认的样格：

| 情绪 | OpenAI / Gemini（英文 instruction） | MiMo | Azure（style） | 阿里云（中文 instruction） | AWS | 火山（emotion） |
| --- | --- | --- | --- | --- | --- | --- |
| Cheerful | `Speak in a cheerful and lively tone.` | 开心 | `cheerful` | `用开心、愉快的情绪朗读` | 空 | `happy` |
| Sad | 照上游 | 悲伤 | `sad` | 照上游 | 空 | `sad` |
| Angry | 照上游 | 愤怒 | `angry` | 照上游 | 空 | `angry` |
| Fearful | 照上游 | 恐惧 | `fearful` | 照上游 | 空 | `fear` |
| Surprised | 照上游 | 惊讶 | **`excited`** | 照上游 | 空 | `surprise` |
| Disgusted | 照上游 | 厌恶 | **`disgruntled`** | 照上游 | 空 | `disgust` |
| Whispering | 照上游 | 小声 | `whispering` | 照上游 | 空 | `''` |
| Calm | 照上游 | 平静 | `calm` | 照上游 | 空 | `neutral` |
| Neutral | **空串** | 空 | 空 | 空 | 空 | **空串** |

表里写成「照上游」的格子**必须真的去上游文件里读那一格**，不许按同行邻格的形状类推。注意 Azure 那两格与字面意思不同（Surprised 对应 `excited`、Disgusted 对应 `disgruntled`），这不是笔误。

另有一个 `CloudTtsRoleInstructionMapper`（上游 20 行，`VERSION = 'speech-role-v1'`）：只有 `Thought`（内心独白）一个角色，输出固定英文句 `Use an intimate internal-monologue delivery, restrained and slightly quieter than spoken dialogue.`，**仅 OpenAI / Gemini / MiMo / 阿里云支持**，其余三家返回空。照抄这一句，别翻译。

### 9.2 `readaloud/CloudTtsSynthesizer.ets`

职责单一：**把「引擎 + 音色 + 一段文本」变成磁盘上一个音频文件路径**，然后交给现有播放器。

```ts
export class CloudTtsSynthesizer {
  async synthesizeToFile(context: Context, engineId: string, voiceId: string, text: string): Promise<string>;
  async previewToFile(context: Context, engineId: string, voiceId: string, text: string): Promise<string>;  // 试听
  async clearCache(): Promise<number>;  // 返回删除的文件数
}
```

内部流程五步，每步都要单独可断点：

1. **取引擎**：`CloudTtsEngineRepository.getById(engineId)`；不存在 → 抛「引擎不存在」。
2. **解密凭证**：`decryptSecret(engine.apiKey)`；解出来是空串 → 抛「凭证缺失，请重填 API Key」（**不许发空 key**）。
3. **拼请求**：读音色的 `traitsJson` → `CloudTtsSynthesisRequest`；`style` 由情绪映射得出（`automaticEmotion` 为真时才自动推，否则用 `style` 字段原值——这条与上游一致）；`instructions` 同理。
4. **调用 provider**：`createCloudTtsProvider(engine.provider).synthesize(engine, req)`。
5. **落盘**：`context.cacheDir + '/cloudtts/' + md5(engineId + voiceId + text + 参数) + '.' + format`。**命中已存在的文件直接返回**（同段重读不重复计费，这是成本问题）。

缓存策略照 `readaloud/HttpTtsPlayer.ets` 已有的做法（它 490 行里有落盘、播放与清理，**照它的目录与命名习惯**，不要另造一套）。清理入口接 `clearCache()`，并在批 4 的「清除缓存」菜单项上调用。

**一句一段**：合成器只处理**一段**文本（`SpeechSegmenter` 已经切好）。长文本切分与串流不在本批范围，别自己写切段器。

### 9.3 接入朗读链路：第三种模式

`readaloud/SystemTtsPlayer.ets` 现在有两种状态（系统 TTS / HTTP 源）。加第三种，**不改前两种**：

```ts
// 新增字段（与已有的 httpSource / httpVoice 并列）
private cloudEngine: CloudTtsEngine | null = null;
private cloudVoice: ReadAloudVoice | null = null;

// 新增方法
configureCloud(context: Context, engine: CloudTtsEngine | null, voice: ReadAloudVoice | null, rate: number): void;
isCloudMode(): boolean;   // return this.cloudEngine !== null
```

`speak(...)` 里的分支顺序定为 **云 → HTTP → 系统**：

```ts
if (this.cloudEngine !== null) {
  const path = await this.cloudSynthesizer.synthesizeToFile(ctx, this.cloudEngine.id, this.cloudVoice.id, text);
  // 用 AVPlayer 播放 path —— 复用 HttpTtsPlayer 里已有的播放与回调路径
} else if (this.httpSource !== null) {
  // 现有 HTTP 分支，一个字不改
} else {
  // 现有系统 TTS 分支，一个字不改
}
```

`configureCloud` 与 `configureHttp` **互斥**：调用任一个都要把另一个的字段清空（否则会同时命中两个分支）。这条写进代码注释，并在报告里记一句。

`pages/Index.ets` 的接线（`configureHttpSource` 附近，`:9571` 上下）：

- 现在它只 load HTTP selection，然后 `configureHttp(...)`。
- 加一段：若当前朗读设置里选中的引擎是**云引擎**（`engineType` 是 7 个 provider 值之一），就 load 该引擎与音色，调 `configureCloud(...)`，**不调** `configureHttp(...)`。
- **判定依据只能来自已有的设置仓库**（`ReadAloudSettingsRepository` / `ReadAloudVoiceRepository`）。若发现本地根本没有「当前选中云引擎」这个持久化项，**那就不在批 3 造它** —— 先写清楚「选中项持久化缺哪一列/哪个键」，批 4 一起做。

这条提醒的原因：`pages/Index.ets` 13,000+ 行，被多个会话同时改。**只动与朗读相关的那几行**，`git diff` 里其余区域的改动一律回退。

### 9.4 批 3 验收（三条）

1. **编译通过**，贴 `BUILD SUCCESSFUL`。
2. **合成器闭环（用 fake provider）**：写一个临时测试（`ohosTest` 或调试页调一次），注入一个返回固定 1 KB 字节的 fake provider，断言：
   - `synthesizeToFile` 返回的路径存在、字节数正确；
   - **同参数再调一次，provider 的调用次数不增加**（缓存命中）；
   - 参数改一个字，调用次数 +1。
3. **凭证缺失路径**：把引擎记录的 `apiKey` 改成 `enc:v1:bm90LWEta2V5`（解不开的密文），断言 `synthesizeToFile` 抛出的消息是「凭证缺失」，**且没有发出任何 HTTP 请求**（用一个会记录请求次数的 fake provider 验）。

**这一批不许声称「朗读出声了」**——真实的云服务你没 key，出声验证属于批 5 的 mock 与批 4 的上机走查。

---

## 十、批 4：「朗读引擎与音色」页扩成上游形态

### 10.1 为什么要扩而不是重写

`pages/ReadAloudEnginePage.ets` 308 行，注释自己写着「对齐上游 CloudTtsScreen.kt 的视觉骨架」（`:8`）与「上游这一处是 CloudTtsEngineEditorSheet」（`:240`）——说明前人已经把页面骨架对齐过一轮，只是**只做了 HTTP 那半**。

**先跑一次 `grep -n` 把本页结构摸清**（`@State` 清单、`@Builder` 清单、`bindSheet` 位置），再决定在哪些位置插新块。**不许整份重写**：整份重写会丢掉已有的 HTTP 编辑面板与选择逻辑，而且这个仓库多个会话共用工作区，大段覆盖最容易撞车。

### 10.2 页面骨架：双页签

上游是 `cloud_tts_voices_tab` / `cloud_tts_engines_tab` 两个页签（`CloudTtsScreen.kt` 的 `CloudTtsTab.entries[page]`）。本地做法：

- 顶栏标题照上游 `read_aloud_engines_and_voices` 的中文原文（**去 `resources/base/element/string.json` 里找现成的，没有就照上游 `strings.xml` 的中文抄**，别自己起名）。
- 页签用现有 `Tabs` + `TabContent`（本地多处在用）。页签文字同上来历。
- **默认落到哪个页签**照上游（上游默认取 index 0，即音色页）。

顶栏菜单四项（上游全有，一项都不许省）：导入 TTS / 导出 / 复制 URL / 清除缓存。本地已有的菜单机制（`AppTopBar` 或本页自带的 popup）接上即可；**每一项的 `onSelect` 必须是真动作**，不许挂 `onUnavailableAction` 占位。

### 10.3 音色页

一条一条照上游（`CloudTtsScreen.kt` 里音色 tab 那段）抄，重点五个：

1. **行内容**：音色名 + 所属引擎名 + 语言/性别（有则显示）。点行 = 选中该音色（并把它设为当前朗读音色）。
2. **每行右侧动作**：试听（`PreviewVoice`）、删除（单个）。批量模式下额外显示「加入音色池」——**本任务不做音色池**（见 1.3 第 2 条），这一列按钮不实现，报告里记一句。
3. **批量模式**：进入靠长按或菜单（照上游入口），进入后出现全选 / 删除 / 取消三个按钮；删除要二次确认，确认文案照上游 `cloud_tts_delete_voices_message`（带条数）。
4. **空态**：没有音色时显示上游 `cloud_tts_no_saved_voices` 的中文原文。**空态不是「留白」**。
5. **被排除的音色区**：上游有「被排除」分组与「恢复」按钮（`RestoreExcludedVoices`）。本地若没有「排除」概念（音色表里没有这一列），**先查清上游是靠哪个字段排除的**；查不到就写报告「未实现：本地音色表无排除字段」，**不许假装做了**。

试听（`previewVoice`）走批 3 的 `previewToFile`：用**固定试听文本**（上游有 `defaultPreviewText` 与用户可编辑的 `previewText`，后者存 settings——本地有 `ReadAloudSettingsRepository`，找现有键，没有就加一个键并在报告里注明）。

### 10.4 引擎页：三分区 + 两个 FAB 项

| 分区 | 上游行号 | 本地处置 |
| --- | --- | --- |
| 云引擎（`cloud_tts_cloud_engines`） | `CloudTtsScreen.kt:370` | **新增**，数据来自批 1 的 `CloudTtsEngineRepository.getAll()` |
| HTTP 引擎（`cloud_tts_http_engines`） | `:402` | **已存在**，原样保留 |
| 系统引擎（`cloud_tts_system_engines`） | `:437` | 取决于 6.9 的核实结果；查不到枚举 API 就**整段不做**，并在页面不加这个分区 |

每行三件事：

1. 主标题 = 引擎名；副标题 = `provider.displayName` + 当前 `model`。
2. 右侧「编辑」「删除」两个图标按钮（用 `AppGlyph`，`accessibilityText` 照 42 处无障碍的既有做法给中文标签）。删除要二次确认。
3. **当前默认引擎要有标记**，文案照上游 `read_aloud_current_default_summary`；判定逻辑对应上游 `isDefaultEngine`（:847）。

**点击行 = 选为当前引擎**，并弹出**作用域对话框**（上游 `general` 全局 / `book` 本书，按钮 `ApplyDefaultEngineGlobally` / `ApplyDefaultEngineForBook`）。本地若要简化，**只能简化成「仅全局」并在报告里写明**，不许悄悄去掉作用域选择。

FAB 两项（上游 `AddEngine` / `EditHttpTts()`）：本地没有 `FloatingActionButton` 组件（全仓 0 命中）。做法二选一，**在不改视觉语言的前提下**：

- 用现有顶栏菜单加两项；
- 或者本页右下角放一个自绘的圆形按钮 + 弹出的两行菜单。

**两种菜单项一个都不许少**（加云引擎 / 加 HTTP 引擎）。加 HTTP 引擎那项接到已有的 HTTP 编辑面板。

### 10.5 四个面板

| 面板 | 上游 | 字段（照上游） | 本地要不要做 |
| --- | --- | --- | --- |
| 云引擎编辑器 | `CloudTtsEngineEditorSheet:848` + `Content:880` | 名称、provider（下拉）、baseUrl、apiKey、secretKey（AWS）、region（Azure/Polly）、appId（火山）、model（下拉，选项随 provider 变）、格式（下拉）；底部「测试」按钮 | **必做** |
| 音色预设编辑器 | `TtsVoicePresetEditorSheet:1016` + `Content:1049` | 音色 id、locale、style、role、instructions、`automaticEmotion`、`thoughtPerformance`、speed、pitch、volume、format、sampleRate（即 `traitsJson` 那 12 个键） | **必做** |
| 引擎选择器 | `VoiceEnginePickerSheet:1256` | 列出可用引擎 + 系统 TTS 一项 | **必做**（音色页「所属引擎」切换要用） |
| 试听文本 | `VoicePreviewTextDialog:1297` | 一段可编辑文本 + 保存 | **必做**（试听功能依赖） |
| HTTP 编辑器 | `HttpTtsEditorSheet:649` | — | **已有**（本页 308 行里那半），不动 |

云引擎编辑器的三条硬要求：

1. **provider 一换，下面立刻跟着变**：`apiKeyLabel`（AWS 要显示「Access Key」，其余「API Key」）、`secretKey` 是否显示（只有 AWS 显示）、`region` 是否显示（Azure / Polly）、`appId` 是否显示（火山）、`model` 下拉选项、`audioFormats` 下拉选项——全部来自批 2 的 `providerProfile(type)`。**不许在界面里另写一份 if-else 表。**
2. **apiKey / secretKey 输入框是密码框**（`InputType.Password`），编辑已有引擎时**显示为占位符而不是回显明文**；用户不动它就保留原密文，动了才重新加密。这条直接决定「凭证不会因为一次误编辑被清空」。
3. **「测试」按钮**：调该 provider 的 `discoverVoices` 或一次极短的 `synthesize`（上游是 test 方法）。成功就提示并**顺手把拉到的音色写入音色表**（Remote 类 provider 必须，否则用户永远没有音色可选）；失败就把错误消息（含状态码）显示在面板里。

### 10.6 顶栏菜单四项：只做 HTTP 那半，云引擎不进导出

| 菜单项 | 上游 | 本地处置 |
| --- | --- | --- |
| 导入 TTS | 文件 / 在线 两入口，选中后 `SaveImportedHttpTts` | 先核本地 `data/HttpTtsImporter.ets`（209 行）已覆盖到哪一步：它能解析 `httpTTS.json`，**是否已有界面入口**要 `grep -rn 'HttpTtsImporter' entry/src/main/ets/pages` 现取。有入口就只补「在线导入」；没有就本批补一个文件选择入口 |
| 导出 | `ExportHttpTtsFile` | 核本地是否已有导出（`HttpTtsRepository` 241 行里找 `export` 方法）；有就接菜单，没有就本批补 |
| 复制 URL | `ExportHttpTtsUrl` | 把 `httpTTS.json` 序列化写进剪贴板（`pasteboard`），提示「已复制」 |
| 清除缓存 | `ClearTtsCache` | 接批 3 的 `CloudTtsSynthesizer.clearCache()` + `HttpTtsPlayer` 已有的缓存清理；返回删除的文件数并提示 |

**云引擎不进任何导出/备份**（1.3 第 4 条的依据是上游自己也不导）。所以「导出」这个菜单项导出的是 **HTTP TTS 源 + 音色**，不是云引擎。报告里要写明这一点，免得后续有人以为漏了。

### 10.7 所有文案都要有来处

界面上的每一条中文，**必须来自下面两处之一**，不许自己写：

1. 本地已有 `entry/src/main/resources/base/element/string.json` 里的键（先 `grep` 找，能复用就复用）；
2. 上游 `app/src/main/res/values-zh*/strings.xml` 或 `values/strings.xml` 的中文原文（`grep -n 'cloud_tts_voices_tab' app/src/main/res/values*/strings.xml` 这类命令现取）。

批 4 开工先做一件事：把上游 `CloudTtsScreen.kt` 里出现的**全部** `R.string.xxx` 抓成一张表（`grep -o 'R\.string\.[a-z_]*'`），逐条去两处找中文，找不到的**列进报告并留英文标识**（例如显示 `cloud_tts_xxx`），**不许自己编中文**。

### 10.8 批 4 验收

1. **编译通过** + 装包。
2. **上机走查**（要锁，见 5.8），逐项截图存 `N:/HarmonyProjects/tmp/cloudtts-shots/`：①两个页签能切 ②音色页空态 ③建一个云引擎（填一个假 key）后引擎页出现该行 ④云引擎编辑器里换 provider，字段跟着变（至少对比 OpenAI 与 AWS 两个，截图要能看出 secretKey 出现）⑤音色预设编辑器打开 ⑥顶栏菜单四项都在。
3. **每条走查前先验「这一步真的改变了屏幕」**：用 `bash scripts/emu.sh shot` 前后取图再用 `diff`，差异低于阈值说明操作没生效，**当轮判失败并停**，别往下看结果（这条是本项目已经写死的验收纪律）。
4. **固定条件表**贴进报告：机型 / 系统版本 / 分辨率 / 密度 / 字体缩放 / 当前主题（浅色深色）。

**不许点「测试」按钮去真连服务商**——没有 key，连了只会得到一个 401，那不是验收。测试按钮的连通性验证放批 5 的 mock。

---

## 十一、批 5：离线契约测试（这一批要设备）

### 11.1 为什么非做不可

七家都没有 key。不做 mock，你交上来的东西就是「七份看起来很像的 HTTP 代码，一行都没跑过」。而云 TTS 的错有 90% 藏在三处：请求路径写错、认证头写错、响应解析路径写错。这三处**全部可以用 mock 抓到**。

这一批**需要一台能装的设备**（模拟器即可），因为被测代码在 HAP 里。流程是：本机起 mock → `hdc rport` 把设备端口转回本机 → HAP 里的 provider 把 baseUrl 指向 `http://127.0.0.1:<port>` → 触发一次合成/拉音色 → mock 记录收到的请求并回固定响应 → 比对。

### 11.2 `scripts/cloudtts-mock.mjs`（零依赖 Node）

```js
// 用法：node scripts/cloudtts-mock.mjs --port 18080 --fixtures scripts/cloudtts-fixtures
```

必须实现的路由（路径照七家真实形状，**别简化**——简化过的 mock 测不出路径写错）：

| 路由 | 模拟对象 | 回什么 |
| --- | --- | --- |
| `POST /openai/v1/audio/speech` | OpenAI | 二进制 mp3（读 fixtures） |
| `POST /gemini/v1beta/models/:model` 前缀 | Gemini | JSON，`candidates[0].content.parts[0].inlineData.data` = base64(wav) |
| `POST /mimo/v1/chat/completions` | MiMo | SSE 三帧（每帧 `data: {"choices":[{"delta":{"audio":{"data":"<base64 pcm>"}}}]}`）+ 一帧 `data: [DONE]` |
| `GET /azure/cognitiveservices/voices/list` | Azure 音色 | JSON 数组（两条） |
| `POST /azure/cognitiveservices/v1` | Azure 合成 | 二进制 mp3 |
| `POST /alibaba/api/v1/...` | 阿里云 | SSE 两帧（data 里 base64 pcm） |
| `POST /polly/v1/speech` | Polly | 二进制 mp3 |
| `GET /polly/v1/voices` | Polly 音色 | JSON `{Voices:[...]}` |
| `POST /volcengine/api/v1/tts` | 火山 | JSON `{code:0, data: base64 mp3}` |

行为三件：

1. **把收到的请求完整写进 `scripts/cloudtts-fixtures/_captured/<provider>-<n>.json`**（方法、路径、头、body 原文）。这是比对的输入。
2. **故意制造一个错误的尺寸**：MiMo 的 SSE 每一帧**故意在 base64 中间断开**（模拟 chunk 被切断），用来验你的缓冲区拼接。**这是整套 mock 里最重要的一条**，因为 SSE 切块是真实环境必现的问题。
3. 支持 `--fail <provider> <status>` 参数，让指定 provider 回 401 / 403 / 500，用来验错误消息里真的带上了状态码与响应体片段。

### 11.3 `scripts/cloudtts-fixtures/` 七个文件

每个 provider 一个 JSON，形状统一：

```json
{
  "request": {
    "method": "POST",
    "path": "/v1/audio/speech",
    "requiredHeaders": ["authorization", "content-type"],
    "requiredBodyKeys": ["model", "input", "voice", "response_format"],
    "forbiddenBodyKeys": []
  },
  "response": { "kind": "binary", "format": "mp3", "bytes": 1024 }
}
```

`requiredBodyKeys` / `forbiddenBodyKeys` 是**从上游实现反推出来的判据**，例如 `tts-1` 模型的 `forbiddenBodyKeys` 要含 `instructions`（见 8.2）。

### 11.4 契约检查怎么跑（不需要测试框架）

**不要试图写 ohosTest 跑 hvigor 测试任务**——那条路在这个工程里没走过，会耗掉半天。用本项目已经用过的笨办法：

1. 新建 `entry/src/main/ets/pages/CloudTtsContractCheckPage.ets`：一屏，七个「跑」按钮 + 一个结果文本区（每家的结果一行：请求发出 / 响应解析 / 字节数 / 错误）。
2. 在 `entry/src/main/ets/pages/Index.ets` 加**一条**路由分支指向它（照现有调试页的接法，`grep -n 'BookSourceDebugPage' entry/src/main/ets/pages/Index.ets` 看样板）。
3. 运行时把七家引擎的 `baseUrl` 分别填成 mock 的对应前缀（`http://127.0.0.1:18080/openai`、`/gemini`、`/mimo`……），key 随便填。

```bash
# 本机
node scripts/cloudtts-mock.mjs --port 18080 --fixtures scripts/cloudtts-fixtures
# 另一终端
hdc rport tcp:18080 tcp:18080
hdc shell aa start -a EntryAbility -b io.legado.harmony
# 在设备上打开契约自检页，逐个点「跑」，然后
bash scripts/emu.sh shot    # 或 hdc shell snapshot_display，截图贴报告
```

4. 比对：`node scripts/cloudtts-contract-check.mjs --captured scripts/cloudtts-fixtures/_captured --fixtures scripts/cloudtts-fixtures`，逐条断言「方法 / 路径 / 认证头 / body 必含键 / body 禁含键 / 解析出的字节数 > 0」，输出 `PASS 7 / FAIL 0` 这类末行。

**这一页是调试页**，做完之后在报告里写清它留在哪个路由上（后续要删还是保留，由用户定）。

### 11.5 AWS SigV4 必须有值校验，不能只自检结构

`11.4` 的 mock 只能验到「Authorization 头存在、格式像」。**它验不出签名算错**——mock 不校验签名。所以 SigV4 要单独验：

三种拿测试向量的办法，按优先级：

1. AWS 官方文档里的签名示例（固定 accessKey / secret / region / 时间 → 期望 signature 字符串），抄进 `scripts/cloudtts-fixtures/aws-sigv4-vector.json`；
2. 本机装了 `aws` CLI 的话，用同样的输入让 CLI 生成一次签名核对；
3. 都拿不到 → **在报告里明写「SigV4 只做了结构自检（六步顺序、header 字典序、hex 小写、scope 拼接），未做值校验」**，不许写「已验」。

**这一条不能含糊**：SigV4 算错的表现是 403，而 mock 不会 403，上线才发现。

### 11.6 批 5 验收

贴进报告的东西：

1. `node scripts/cloudtts-contract-check.mjs ...` 的末行（`PASS 7 / FAIL 0` 或列出失败项）。
2. 七个错误路径的结果：对每家跑一次 `--fail <provider> 401`，断言抛出的消息里**同时含状态码与响应体片段**。
3. SSE 切块用例：mock 故意在 base64 中间断帧，断言 MiMo 与阿里云拼出的字节数**等于**各帧解码后之和（把两个数都贴出来）。
4. SigV4 的处置（验了 / 没验，见 11.5）。
5. `scripts/cloudtts-fixtures/_captured/` 下至少 7 个文件（每家一次）。

**不许写「全部通过」而不贴末行。** 没通过就贴失败项，那也是合格交付。

---

## 十二、收尾验收（五批做完后，逐条跑）

```bash
cd "<workspace>/legado-with-md3-harmonyos"

# ① 盘面没动
python scripts/parity-rows.py | tail -2
git diff --stat -- docs/parity/          # 必须为空

# ② 五个提交都在，且每批都真的动了代码
git log --oneline -6
git show --stat <批1 hash> -- entry/src/main/ets
git show --stat <批2 hash> -- entry/src/main/ets
git show --stat <批3 hash> -- entry/src/main/ets
git show --stat <批4 hash> -- entry/src/main/ets
git show --stat <批5 hash> -- scripts

# ③ 云 TTS 从零实现变成了有实现
grep -rc 'CloudTts' entry/src/main/ets --include=*.ets | grep -v ':0$'

# ④ 字号字面量仍然 0
grep -rn 'fontSize([0-9]' entry/src/main/ets --include=*.ets | wc -l

# ⑤ 文档结构没被破坏
python scripts/md-check.py docs/KNOWN-ISSUES.md

# ⑥ 报告在
wc -l "<workspace>/tmp/cloudtts-impl-report.md"
```

六条都贴原文进报告。③ 的期望：命中文件数 ≥ 12（模型 1 + 仓储 2 + provider 8 + 合成器 1 + 情绪 1 + 页面 1，至少这些）。

---

## 十三、硬约束（十一条，全部可机械检查）

1. **每条断言必须带 `文件:行号`。** 写「本地已有 X」要给行号；写「上游这样做」要给上游行号。
2. **行号一律现取。** 引用前 `grep -n` 一次；本文的行号是 2026-11-23 的快照。
3. **数字由命令产出。** 禁「约」「若干」「几十处」；口径（哪个目录、HEAD 还是工作副本）必须与数字写在同一句。
4. **写「本地没有 X」必须带 0 命中命令与完整输出。** 不许吞 stderr、不许只写结论（工作区根 `错误.txt` 的 `E-014` 是这条的实证：`grep -c "export const X "` 得 0 是因为声明写成 `export const X: number`）。
5. **注释与报告禁词**：`已修` / `未修` / `已接` / `未接` / `待补` / `应该` / `建议` / `这是 bug`。允许的写法是陈述事实：「批 2：原先返回空串，现取 provider 的 style 映射；AWS 无情绪参数，故返回空。」
6. **不许自造视觉值。** 字号、间距、圆角、时长、颜色全部取自现有令牌（`TypographyTokens.ets` / `UiTokens.ets` / 主题色位）。
7. **提交一律 pathspec**：`git commit -F <msg> -- <路径列表>`；禁 `git add -A`；禁整份 `git commit -am`。
8. **只改 5.4 与 11.4 点名的文件**。真要动别的，先在报告里写清为什么，再动。
9. **不碰 `docs/parity/` 十表**，不碰 `data/BackupRepository.ets`。
10. **不许拿「最小实现」交货。** 每一批的验收都写死了下限：批 2 是 7 家一个不少、批 4 是四个面板加双页签三分区、批 5 是 7 家契约全跑。少一家、少一个面板、少一处断言，那一批就不算完成。**把「先做一家看看」这种半截状态交上来，等于没做。**
11. **不许把没验的写成验过。** 没有 key 就说没有 key；mock 通过就写「mock 通过」不写「已跑通真实服务」；SigV4 没做值校验就写没做。

---

## 十四、完成态（逐条打勾，没做到就留空）

### 批 1

- [ ] `cloud_tts_engines` 表建在 `data/RdbSchema.ets`，13 列与 7.1 表一致；`version` 从 10 升到 11；老库升级路径是「自动建表」不是「删库重建」
- [ ] `model/CloudTtsEngine.ets` 有 13 字段接口 + 7 值联合类型 + `providerFromStorage`（未知值兜底 `mimo`，不抛）
- [ ] `data/CloudTtsEngineRepository.ets` 有 9 个方法（`load`/`getAll`/`getById`/`getEnabled`/`add`/`update`/`remove`/`setEnabled`/`countByProvider`）
- [ ] `remove` 级联删音色，断言过（插 1 引擎 + 2 音色 → 删 → 该 engineId 行数 0）
- [ ] `data/CloudTtsCredential.ets` 的 `encryptSecret` / `decryptSecret` 契约两条都成立（`enc:v1:` 前缀、非前缀原样返回、解不开返回空串）
- [ ] 密文里不含明文；两条红线（不进 preferences、不进日志）已核
- [ ] 构建成功，日志在 `tmp/cloudtts-build-b1.log`
- [ ] 提交 1 个，`git show --stat <hash> -- entry/src/main/ets` 非空

### 批 2

- [ ] `readaloud/cloudtts/` 下 8 个文件齐全，**7 家一个不少**
- [ ] `CloudTtsProviderProfile` 每家一条，8 个字段齐全（`displayName`/`defaultModel`/`apiKeyLabel`/`modelLabel`/`modelOptions`/`regionOptions`/`audioFormats`/`voiceCatalogType`）
- [ ] `voiceCatalogType` 分布正确：Azure / Polly = `Remote`，阿里云 / 火山 = `Partial`，其余 = `BuiltIn`
- [ ] 七家的模型列表、音色列表、区域列表**逐条来自上游文件**（不是自编）
- [ ] 静态对照表贴进报告：7 行 × 6 列，本地行号与上游行号能对上
- [ ] 构建成功，日志在 `tmp/cloudtts-build-b2.log`
- [ ] 提交 1 个，`git show --stat <hash> -- entry/src/main/ets` 非空

### 批 3

- [ ] `readaloud/CloudTtsEmotionMapper.ets`：9 情绪 × 7 家矩阵，63 格里每一格都能在上游找到出处
- [ ] `CloudTtsRoleInstructionMapper` 的 Thought 那一句逐字照抄，仅 4 家返回它
- [ ] `readaloud/CloudTtsSynthesizer.ets` 三步都有：解密凭证 → 拼请求 → 落盘缓存；同参数二次调用不重发
- [ ] 凭证解空时抛「凭证缺失」且**不发出请求**
- [ ] `SystemTtsPlayer` 加了 `configureCloud` / `isCloudMode`，`speak` 分支顺序是 云 → HTTP → 系统，原有两条不变
- [ ] `configureCloud` 与 `configureHttp` 互斥（互清字段）
- [ ] `pages/Index.ets` 接线：只动朗读相关行，`git diff` 里别的区域 0 改动
- [ ] 构建成功，日志在 `tmp/cloudtts-build-b3.log`
- [ ] 提交 1 个

### 批 4

- [ ] 双页签（音色 / 引擎），默认页签与上游一致
- [ ] 顶栏菜单四项都在，每一项 `onSelect` 是真动作（无 `onUnavailableAction` 占位）
- [ ] 音色页有行内容、试听、删除、批量模式（全选 / 删除 / 取消）、空态文案
- [ ] 引擎页有云引擎分区；系统引擎分区按 6.9 的结论处理（做或不做，报告写明）
- [ ] 引擎行有「当前默认」标记，点行弹作用域选择
- [ ] FAB 两项都在（加云引擎 / 加 HTTP 引擎）
- [ ] 云引擎编辑器：换 provider 时 8 个联动字段全跟着变（`apiKeyLabel` / `secretKey` 显隐 / `region` 显隐 / `appId` 显隐 / `model` 选项 / `audioFormats` 选项）
- [ ] apiKey / secretKey 输入是密码框；编辑已有引擎时不回显明文
- [ ] 「测试」按钮成功时把拉到的音色写进音色表
- [ ] 音色预设编辑器 12 个键齐全
- [ ] 全部界面文案有来处（本地 string.json 或上游中文原文），自编中文字符串 0 条
- [ ] 构建成功 + 装包，日志在 `tmp/cloudtts-build-b4.log`
- [ ] 上机走查六项，截图在 `tmp/cloudtts-shots/`，固定条件表已贴
- [ ] 提交 1 个

### 批 5

- [ ] `scripts/cloudtts-mock.mjs` 九条路由齐全，含 MiMo SSE **断帧**用例
- [ ] `scripts/cloudtts-fixtures/` 七个文件 + `aws-sigv4-vector.json`（或报告写明拿不到向量）
- [ ] `scripts/cloudtts-contract-check.mjs` 输出 `PASS 7 / FAIL 0`（或列出失败项）
- [ ] `pages/CloudTtsContractCheckPage.ets` + `Index.ets` 一条路由；做完在报告里写清保留还是待删
- [ ] 七个 401 错误路径都验过，错误消息含状态码 + 响应体片段
- [ ] SSE 断帧用例：解码字节数等于各帧之和
- [ ] SigV4 处置已写明（验了 / 没验）
- [ ] `tmp/cloudtts-impl-report.md` 五块齐全
- [ ] 提交 1 个

### 总检

- [ ] 第十二节六条命令全部跑过并贴原文
- [ ] `python scripts/parity-rows.py` 合计仍 1226、`git diff --stat -- docs/parity/` 为空
- [ ] 向用户报过一次：五批提交 hash + 每批改了哪些文件 + 没验的清单

---

## 十五、如果卡住

| 现象 | 处置 |
| --- | --- |
| `hvigor` 报 `spawn EPERM` | 这次调用要 `danger-full-access`。`hdc` 不需要提权，别把两件事搞混 |
| 改了代码仍报 `UP-TO-DATE` | 删 `entry/build/default/intermediates/loader_out`、`entry/build/default/intermediates/loader`、`entry/build/default/cache` 后重跑 |
| 提交时把别人暂存的 13 个文件一起带走了 | `git reset --soft HEAD~1` → `git reset -q` → 只 `git add` 自己那批 → 重提交 → 把对方文件重新 `git add` 回去。详见工作区根 `错误.txt` 的 `E-004` |
| 构建成功、装包成功，但设备上表还是老版本 | 先 `hdc shell bm dump -n io.legado.harmony \| grep versionName` 确认装的是新包；库版本要 `hdc file recv` 下来查 `pragma user_version`；还不对就卸装重装（会丢测试数据，先把库拷出来） |
| HUKS 的 GCM 参数组合被拒 | 按 7.4 的三条退路依次换：HUKS 直接 GCM → HUKS 存主密钥 + cryptoFramework → 私有文件密钥（明写降级） |
| 某一家上游文件里读不出请求路径或字段名 | **写「未核到」并贴你搜过的命令**，然后按 8.x 的骨架实现并在报告里标「该家请求细节未核到上游」。不许凭印象编一个路径 |
| `hdc rport` 后设备里访问不到 mock | 先 `hdc shell 'ping -c 1 127.0.0.1'` 不适用；直接验证转发：设备上 `curl` 一般没有，改用「HAP 里点一次自检看 mock 端有没有收到请求」；mock 端加 `--verbose` 打每条请求 |
| 模拟器被别的对话占着 | `bash scripts/emu.sh who` 看持有者，**等**，不要抢（`AGENTS.md` 有这条约束）。批 1–3 不需要设备，可以先做 |
| 别的会话同时改了 `pages/Index.ets` 或 `ReadAloudEnginePage.ets` | 改前重读一次；改完立刻提交（pathspec）；`git diff` 里出现不属于你的 hunk 就回退 |
| 界面走查时点了没反应 | 先验「这一步真的改变了屏幕」：`emu.sh shot` 前后 `diff`，差异低于阈值即判操作失败，**当轮停**，别往下看结果 |

---

最后一句：**别人看的是你写下的行号与命令输出，不是你的判断。**
