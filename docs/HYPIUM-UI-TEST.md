# Hypium / UI 自动化测试

## 已接入能力

- 根工程通过开发依赖安装 `@ohos/hypium` 1.0.25；`entry` 模块新增 `ohosTest` 测试目标和 TestAbility。
- UI 操作使用 HarmonyOS `@ohos.UiTest`，依据控件文本等语义属性查找、点击和断言，Hypium 用例的断言不依赖截图 OCR。
- 人工导航与点击验证仍按 [验证记录](VALIDATION.md) 的 OCR 规范执行：先识别再点击、点击后重新识别确认到达。两者不冲突——Hypium 走控件语义，人工验收走 OCR 消歧。
- 首个冒烟用例启动 `io.legado.harmony` 的 `EntryAbility`，等待后断言三个锚点（首启向导“欢迎”、导航项“书架”、书架页副标题“当前分组”）至少有一个可见。**不能拿“首页”当判据**：默认首页是书架（`data/MainNavigationSettings.ets` 的 `DEFAULT_HOME_PAGE_DEFAULT = 'bookshelf'`，对齐上游 `AppShellSettings.defaultHomePage`），且导航标签在 `labelVisibilityMode = auto` 时只显示选中项，“首页”二字平时不在屏幕上。
- UI 测试 HAP 已用当前 DevEco SDK 成功构建，并已在模拟器上跑通：`hdc shell "aa test -b io.legado.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000"` → `Tests run: 30, Failure: 0, Error: 0, Pass: 30`。应用声明的 compatible/target API 现为 `26.0.0`（见根 `build-profile.json5`；`97c653b` 曾抬到 `6.0.0(20)`，本轮再抬到 26）。

## 纯逻辑单测（r364 起）

`entry/src/ohosTest/ets/test/ReaderDomain.test.ets`（283 行，4 个 `describe` 共 29 个用例）覆盖四个
**零 import** 的纯逻辑模块——它们不碰 UI、不碰 RDB、不碰 SDK，因此能在测试包里直接 import 主模块源码：

| 模块 | 覆盖点 |
| --- | --- |
| `readaloud/PlaybackTimer.ets` | 分钟收敛 0..180、步进 10 分钟到上限回零、章节 0..50 只递减、语速档位 0..80、显示倍率补一位小数、播放倍率夹 0.125..8 |
| `readaloud/HttpTtsEmotionMapper.ets` | 目录解析容错、tag 与 name 忽略大小写、九组同义词匹配、回落第一组、彻底无匹配返回两个空串 |
| `readaloud/SpeechSegmenter.ets` | 按换行切段并记录整章区间、空行丢弃、`page` 档透明返回空、`symbols` 档标点过滤与回退、连续标点合并、未知档位兜底 |
| `reader/cast/CastSyntax.ets` | 标记生成/解析、24 码元截断、单字符分隔形式、`findMarkers`、名字合法性、自定义符号 |

**这类用例的价值**：断言的是「纯函数在给定输入下返回上游算出的那个值」，能挡住重构时的静默漂移，
不依赖设备状态也不需要建库。带 IO 的仓储层与 UI 交互路径仍未覆盖。

**写这类用例的两个坑**：
- `driver.findComponents(...)` 没匹配到时返回 **null 而不是空数组**，直接读 `.length` 会抛
  `Cannot read property length of null`，必须 `?? []` 兜底。
- `ON` 没有 `textContains` 方法，子串匹配要用 `ON.text(txt, MatchPattern.CONTAINS)`。

## 运行

在 DevEco Studio 中选择 `entry@ohosTest` 测试目标，运行 `LaunchSmoke.test.ets` 或整个 Hypium 测试套件。测试会启动主应用并停留在首页或首次启动向导，不清除应用数据。

命令行只构建测试 HAP、不运行测试用例：

```powershell
hvigorw --mode module -p product=default -p module=entry@ohosTest assembleHap
```

本机未设置有效的 `DEVECO_SDK_HOME` 时，构建前需在当前 PowerShell 进程临时设置正确的 DevEco SDK 路径；不要为此修改系统环境变量。

## 使用边界

- Hypium 适合稳定地按文本、控件 ID、类型等语义属性验证和操作应用界面；当前覆盖启动冒烟 + 四个阅读域纯逻辑模块的单测，**不代表阅读业务回归已覆盖**——仓储层（要 `Context` 与真实 RDB）与逐页 UI 走查都还没有用例。
- 视觉布局是否贴近 Android 参考图仍需截图审查或视觉比较。新增页面测试时优先使用控件 ID 和可访问文本，降低对 OCR 的依赖。
- 项目自动导航规范仍以 `VALIDATION.md` 为准：当前设备上的截图识别与点击流程继续使用 HMNextAuto；Hypium 用于可重复的 UI 用例。
