# 朗读设置页 · 前后端对照表

> 覆盖「我的 → 设置 → 朗读设置」入口页、经典朗读面板、朗读设置配置面板、朗读引擎与音色页、听书播放界面与七个子页。
> 本表只重组本目录 7 份来源材料中的既有事实，不重新取证、不打开源码做全量复核；本地页面行号为 2026-12-02 只读抽查值。
> 材料之间互相冲突处，保留双方并标 ❓，不做单方面裁定。

## 〇、读法

本表分两段：**二、前端对照**按界面区域组织，**三、后端对照**按能力域组织。前端看「屏幕上有没有、长什么样、点了去哪」，后端看「数据从哪来、存到哪去、算得对不对」。

| 符号 | 含义 | 使用条件 |
| --- | --- | --- |
| ✓ | 一致 | 两侧都有对应项，且来源材料未记差异；不等于像素验收 |
| ⚠ | 真差距 | 有明确证据表明缺失、错位或行为不同 |
| ⚠* | 轻微差异 | 数值或实现不同、可感知度低 |
| ❓ | 待确认 | 材料缺一侧行号/原文，或两侧材料互相冲突 |
| 🚫 | 平台无此能力 | 仅当来源材料给出平台事实时使用 |

- 表格六列固定为：`# | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论`；`形态` 只许 `—`、`遗漏`、`自造`、`偏差`、`待确认`。
- 不为了缩短表格删行、合并行或跳过低价值行；同一能力在不同入口重复出现时分行登记。
- 本表只搬运来源材料，不把「未查到」写成「没有」，也不把「页面存在」写成「功能已验收」。

## 一、基线

| 项 | 值 | 来源 |
| --- | --- | --- |
| 上游根目录 | `N:/HarmonyProjects/legado-with-MD3` | 七份来源材料统一使用 `APP/` 指代 |
| 本地根目录 | `N:/HarmonyProjects/legado-with-md3-harmonyos` | 七份来源材料统一使用 `LOC/` 指代 |
| 材料基线 | `readaloud-evidence.md` 记 HEAD `3246bda`；`httptts-evidence.md` 记 HEAD `7f74954` | 两材料不是同一时点，冲突处以较新快照为准并在表中标 ❓ |
| 取证方式 | 只读文件、只读命令；未上机、未连设备 | 七份材料共同声明 |
| 覆盖范围 | 我的→设置→朗读设置入口页（7 项）+ 经典朗读面板 + 朗读设置配置面板（三页签）+ 朗读引擎与音色页 + 听书播放界面 + 七个子页（合计 4,419 行上游） | readaloud-evidence.md:582-651、:499-553 |

## 二、前端对照

### A. 我的 → 设置 → 朗读设置入口页（7 行）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 角色声音池入口 | `MultiRoleRuleScreen.kt:61` `title = stringResource(R.string.cast_voice_pool)` | `pages/AppReadAloudSettingsPage.ets:54` 行「角色声音池」，回调 `:22` → `pages/Index.ets:17497` `this.openVoicePoolPage()` → `ProfileRoute.VOICE_POOL` | — | ✓ |
| A-2 | 背景音乐池入口 | `ReadAloudConfigContent.kt:489` `title = stringResource(R.string.cast_bgm_pool)`；`BgmPoolScreen.kt:88` `fun BgmPoolRouteScreen` | `pages/AppReadAloudSettingsPage.ets:58` 行「背景音乐池」，回调 `:23` → `pages/Index.ets:17498` `this.openBgmPoolPage()` → `ProfileRoute.BGM_POOL` | — | ✓ |
| A-3 | 变声器入口 | `VoiceEffectScreen.kt`（468 行，预设列表/表单）；上游入口在 `ReadAloudSubPage` 映射 | `pages/AppReadAloudSettingsPage.ets:62` 行「变声器」，回调 `:25` → `pages/Index.ets:17499` `this.openVoiceEffectPage()` → `ProfileRoute.VOICE_EFFECT` | — | ✓（入口在，页内能力另见 F-3） |
| A-4 | 朗读胶囊设置入口 | `CastCapsuleStyleScreen.kt:99` `fun CastCapsuleStyleRouteScreen(onBackClick...)` | `pages/AppReadAloudSettingsPage.ets:66` 行「朗读胶囊设置」，回调 `:20` → `pages/Index.ets:17496` `this.openCastCapsuleStylePage()` → `ProfileRoute.CAST_CAPSULE_STYLE` | — | ✓（入口在，页内能力另见 F-4） |
| A-5 | 朗读引擎与音色入口 | `ReadAloudConfigContent.kt:253` `朗读引擎与音色` | `pages/AppReadAloudSettingsPage.ets:70` 行「朗读引擎与音色」，回调 `:16` → `pages/Index.ets:17494` `this.openAloudEnginePage()` → `ProfileRoute.ALOUD_ENGINE` | — | ✓ |
| A-6 | 多角色识别入口 | `MultiRoleRecognitionScreen.kt:35` `fun MultiRoleRecognitionRouteScreen` | `pages/AppReadAloudSettingsPage.ets:74` 行「多角色识别」，回调 `:18` → `pages/Index.ets:17495` `this.openMultiRoleRecognitionPage()` → `ProfileRoute.MULTI_ROLE_RECOGNITION` | — | ✓（入口在，页内能力另见 F-5） |
| A-7 | 正则角色管理入口 | `RegexCastRuleScreen.kt`（534 行，规则列表/表单） | `pages/AppReadAloudSettingsPage.ets:78` 行「正则角色管理」，回调 `:27` → `pages/Index.ets:17500` `this.openRegexCastPage()` → `ProfileRoute.REGEX_CAST` | — | ✓（入口在，页内能力另见 F-6） |

### B. 经典朗读面板（ReaderAloudSettingsPage）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 上一句 | `ReadAloudScreen.kt:77-81` 上一句按钮 | `pages/ReaderAloudSettingsPage.ets:112` 上一句 | — | ✓ |
| B-2 | 暂停 / 播放 | `ReadAloudScreen.kt:83-89` 暂停/播放按钮 | `pages/ReaderAloudSettingsPage.ets:113-114` 暂停或播放 | — | ✓ |
| B-3 | 停止 | `ReadAloudScreen.kt:91-98` 停止按钮 | `pages/ReaderAloudSettingsPage.ets:115` 停止 | — | ✓ |
| B-4 | 下一句 | `ReadAloudScreen.kt:100-104` 下一句按钮 | `pages/ReaderAloudSettingsPage.ets:116-125` 下一句 | — | ✓ |
| B-5 | 定时入口 | `ReadAloudScreen.kt:109-113` 定时入口 | `pages/ReaderAloudSettingsPage.ets:137-138` 定时行 | — | ✓ |
| B-6 | 定时面板（按时长 / 按章节 / 确定） | `ReadAloudScreen.kt:109-113` 打开；具体弹层未在本材料记行 | `pages/ReaderAloudSettingsPage.ets:140-190` 关闭 / 按时长 :151-161 / 按章节 :162-171 / 确定 :173-185 | 偏差 | ❓ 上游弹层原文未记，结构存在 |
| B-7 | 上一章 | `ReadAloudScreen.kt:121-125` 上一章 | `pages/ReaderAloudSettingsPage.ets:193-205` 上一章 | — | ✓ |
| B-8 | 下一章 | `ReadAloudScreen.kt:126-130` 下一章 | `pages/ReaderAloudSettingsPage.ets:193-205` 下一章 | — | ✓ |
| B-9 | 背景音乐总音量 | `ReadAloudScreen.kt:141-151` 0..100、steps 19、松手提交 | `pages/ReaderAloudSettingsPage.ets:214-219` 背景音乐总音量 | — | ✓ |
| B-10 | 跟随系统 | `ReadAloudScreen.kt:153-159` 跟随系统开关 | `pages/ReaderAloudSettingsPage.ets:222-223` 跟随系统 | — | ✓ |
| B-11 | 朗读语速 | `ReadAloudScreen.kt:161-173` 0..80、steps 79、`followSys` 时 disabled、松手提交 | `pages/ReaderAloudSettingsPage.ets:226-235` 0..80、`followSys` 时禁用、松手回调写偏好 | — | ✓ |
| B-12 | 底栏·主菜单 | `ReadAloudScreen.kt:181-185` 主菜单 | `pages/ReaderAloudSettingsPage.ets:239` 主菜单 | — | ✓ |
| B-13 | 底栏·目录 | `ReadAloudScreen.kt:186-190` 目录 | `pages/ReaderAloudSettingsPage.ets:240` 目录 | — | ✓ |
| B-14 | 底栏·后台 | `ReadAloudScreen.kt:191-195` 后台 | `pages/ReaderAloudSettingsPage.ets:241` 后台 | — | ✓ |
| B-15 | 底栏·设置 | `ReadAloudScreen.kt:196-200` 设置 | `pages/ReaderAloudSettingsPage.ets:242` 设置 | — | ✓ |
| B-16 | 底栏·听书界面 | `ReadAloudScreen.kt:201-205` 听书界面 | `pages/ReaderAloudSettingsPage.ets:243` 听书界面 | — | ✓ |

### C. 朗读设置配置面板（ReadAloudConfigPanel，三页签）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 三页签 | `ReadAloudConfigContent.kt:94-96` general / voice / casting；`:103` HorizontalPager | `pages/ReadAloudConfigPanel.ets:332` Tabs；三个 TabContent `:334-402` / `:405-545` / `:548-580` | — | ✓ |
| C-2 | 默认朗读界面 | `ReadAloudConfigContent.kt:120`；选项 classic / player `:123-126` | `pages/ReadAloudConfigPanel.ets:337`；`interfaceLabels` :338；提交 `:341` | — | ✓ |
| C-3 | 听书界面背景 | `ReadAloudConfigContent.kt:131`；solid / blur / flowing light / transparent `:134-144` | `pages/ReadAloudConfigPanel.ets:343`；`bgLabels` 纯色/封面模糊/流动光/透明 | — | ✓ |
| C-4 | 显示朗读胶囊 | `ReadAloudConfigContent.kt:147-148` | `pages/ReadAloudConfigPanel.ets:349` | — | ✓ |
| C-5 | 胶囊自动收起 | `ReadAloudConfigContent.kt:157-158`；仅胶囊开时 `:155` | `pages/ReadAloudConfigPanel.ets:353`；`capsuleVisible` 时出现 `:352` | — | ✓ |
| C-6 | 胶囊样式入口 | `ReadAloudConfigContent.kt:167` 入口 | `pages/ReadAloudConfigPanel.ets:356` ConfigNote「上游有独立的胶囊样式页（圆角/背景/头像形状），本工程未实现。」 | 遗漏 | ⚠ 注释与事实不符：本地已有 `pages/CastCapsuleStylePage.ets:47`，入口在 A-4；此处只剩过时注释 |
| C-7 | 忽略音频焦点 | `ReadAloudConfigContent.kt:176-177` | `pages/ReadAloudConfigPanel.ets:361` | — | ✓ |
| C-8 | 来电期间暂停朗读 | `ReadAloudConfigContent.kt:184-185`；enabled 随 ignoreAudioFocus `:188` | `pages/ReadAloudConfigPanel.ets:365`；`switchEnabled = ignoreAudioFocus` `:367` | — | ✓ |
| C-9 | 朗读服务唤醒锁 | `ReadAloudConfigContent.kt:193-194` | `pages/ReadAloudConfigPanel.ets:369` | — | ✓ |
| C-10 | 退出阅读时继续朗读 | `ReadAloudConfigContent.kt:201-202` | `pages/ReadAloudConfigPanel.ets:373` | — | ✓ |
| C-11 | 电池优化白名单入口 | `ReadAloudConfigContent.kt:209` `ReadAloudBatteryOptimizationRoute` | 无对应控件；`pages/ReadAloudConfigPanel.ets:377-378` 注释「鸿蒙无应用侧申请位、不落行」 | 遗漏 | ❓ 平台依据只在注释里，未附 SDK 行号 |
| C-12 | 媒体按钮每句 | `ReadAloudConfigContent.kt:210-211` | `pages/ReadAloudConfigPanel.ets:379` | — | ✓ |
| C-13 | 安卓媒体控制 | `ReadAloudConfigContent.kt:218-219` | `pages/ReadAloudConfigPanel.ets:385` | — | ✓ |
| C-14 | 系统媒体兼容 | `ReadAloudConfigContent.kt:226-227` | `pages/ReadAloudConfigPanel.ets:389` | — | ✓ |
| C-15 | 流式播放音频 | `ReadAloudConfigContent.kt:234-235` | `pages/ReadAloudConfigPanel.ets:393` | — | ✓（存储开关在，播放实现见 I-8） |
| C-16 | 复位朗读胶囊位置 | `ReadAloudConfigContent.kt:243` | `pages/ReadAloudConfigPanel.ets:398` | — | ✓ |
| C-17 | 朗读引擎与音色入口 | `ReadAloudConfigContent.kt:253` | `pages/ReadAloudConfigPanel.ets:409` | — | ✓ |
| C-18 | 系统 TTS 配置入口 | `ReadAloudConfigContent.kt:258` | 无对应控件；`pages/ReadAloudConfigPanel.ets:411` ConfigNote「鸿蒙无对应的系统朗读设置页，未实现。」 | 遗漏 | ❓ 平台依据只在注释里，未附 SDK 行号 |
| C-19 | TTS 缓存管理入口 | `ReadAloudConfigContent.kt:262` | `pages/ReadAloudConfigPanel.ets:435` 朗读缓存，`onOpenTtsCache` | — | ✓ |
| C-20 | 预加载数量 | `ReadAloudConfigContent.kt:269` / `:316`；0..100 默认 10 `:275-276` | `pages/ReadAloudConfigPanel.ets:416` 0..100 默认 10 | — | ✓ |
| C-21 | 预合成并发数 | `ReadAloudConfigContent.kt:279` / `:320`；1..8 默认 3 `:286-287` | `pages/ReadAloudConfigPanel.ets:421` 1..8 默认 3 | — | ✓ |
| C-22 | 段落间隔 | `ReadAloudConfigContent.kt:292` / `:326`；0..5000 默认 0 `:299-300` | `pages/ReadAloudConfigPanel.ets:426` 0..2000 步 50，默认 0 | 偏差 | ⚠* 上限 2000 < 上游 5000 |
| C-23 | 缓存清理时间 | `ReadAloudConfigContent.kt:303` / `:330`；0..10080 默认 10 `:310-311` | `pages/ReadAloudConfigPanel.ets:430` 0..10080 步 30 | — | ✓（步长 30 与上游未记步长，不算差异） |
| C-24 | 清理缓存 | `ReadAloudConfigContent.kt:335` | `pages/ReadAloudConfigPanel.ets:439`；`clearCache` :280-286 | — | ✓ |
| C-25 | 语音分析模式 | `ReadAloudConfigContent.kt:341`；rule / rule_with_ai / ai_understanding `:344-348` | `pages/ReadAloudConfigPanel.ets:446`；`analysisValues` :91；说明 `:95-103`；弹层 `:464` | — | ✓（AI 两档本地无推理能力，见 I-12） |
| C-26 | 推理级别 | `ReadAloudConfigContent.kt:357`；七档 `:359-368` | `pages/ReadAloudConfigPanel.ets:480`；`reasoningValues` :110；说明 `:118-119` | — | ✓ |
| C-27 | 内容划分方式 | `ReadAloudConfigContent.kt:379`；default / paragraph / page / symbols `:381-389` | `pages/ReadAloudConfigPanel.ets:514`；`splitModeValues` :114；说明 `:122-133` | — | ✓ |
| C-28 | 按符号划分时的子项 | `ReadAloudConfigContent.kt:425` 按符号时标点子项 | `pages/ReadAloudConfigPanel.ets:514` 仅模式选择，未见符号输入控件 | 遗漏 | ⚠ 符号集合存于 `contentSplitSymbols`，界面无编辑入口 |
| C-29 | 多角色朗读 | `ReadAloudConfigContent.kt:448-449` | `pages/ReadAloudConfigPanel.ets:559` | — | ✓ |
| C-30 | 多角色分配 | `ReadAloudConfigContent.kt:456-457` | `pages/ReadAloudConfigPanel.ets:563` | — | ✓ |
| C-31 | 人物与角色配音入口 | `ReadAloudConfigContent.kt:465` | `pages/ReadAloudConfigPanel.ets:567` | — | ✓ |
| C-32 | 角色声音池入口 | `ReadAloudConfigContent.kt:470` | `pages/ReadAloudConfigPanel.ets:569` | — | ✓ |
| C-33 | 背景音乐分配 | `ReadAloudConfigContent.kt:480-481` | `pages/ReadAloudConfigPanel.ets:572` | — | ✓ |
| C-34 | 背景音乐池入口 | `ReadAloudConfigContent.kt:489` | `pages/ReadAloudConfigPanel.ets:576` | — | ✓ |
| C-35 | 配乐场景表 | `ReadAloudConfigContent.kt:501` | 无对应控件 | 遗漏 | ⚠ 本地只有 `bgmAssign` 开关，无场景表 |
| C-36 | AI 场景分配入口 | `ReadAloudConfigContent.kt:509`；受 `bgmSceneActionsEnabled` `:497` | 无对应控件 | 遗漏 | ⚠ |

### D. 朗读引擎与音色页（ReadAloudEnginePage）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 页面整体 | `cloudtts/CloudTtsScreen.kt` 全文 1,337 行：云端引擎与音色管理列表 + 表单 | `pages/ReadAloudEnginePage.ets:99` `export struct ReadAloudEnginePage`，2,118 行 | 偏差 | ❓ 页面存在，内部布局与交互未逐项比对 |
| D-2 | 顶栏（返回 / 标题 / 动作） | `cloudtts/CloudTtsScreen.kt` 顶栏未在材料记行；标题串 `read_aloud_engines_and_voices` | `pages/ReadAloudEnginePage.ets:2036` AppTopBar 标题「朗读引擎与音色」；音色页批量选择、引擎页更多菜单 `:21-31` 注释 | 待确认 | ❓ |
| D-3 | 页签：音色 / 引擎 | 上游页面内部未记页签行 | `pages/ReadAloudEnginePage.ets:2050` AppTabRow 音色/引擎；默认音色 | 待确认 | ❓ |
| D-4 | 音色列表 | 上游 `cloud_tts_engines` + 音色目录管理（`CloudTtsScreen.kt` 全文） | `pages/ReadAloudEnginePage.ets:656-684` `voicesPage` | 待确认 | ❓ |
| D-5 | 音色行（试听 / 加入声音池 / 删除 / 长按试听文本 / 点击编辑） | 上游操作集未在材料记行 | `pages/ReadAloudEnginePage.ets:598-653` `voiceRow`；试听 :614、加到声音池 :622、删除 :625、长按 :637-641、点击编辑 :648-651 | 待确认 | ❓ |
| D-6 | 音色批量选择 | 上游未记 | `pages/ReadAloudEnginePage.ets:160-163` 批量状态；`:656` 音色页 | 待确认 | ❓ |
| D-7 | 音色空态 | 上游未记 | `pages/ReadAloudEnginePage.ets:660`「尚未保存音色。先从上方选择一个引擎。」 | 待确认 | ❓ |
| D-8 | 云 TTS 段 | 上游 `cloud_tts_engines` 表（14 列）；页面见 `CloudTtsScreen.kt` | `pages/ReadAloudEnginePage.ets:735-739` 云 TTS 段，空态「尚未配置云 TTS 引擎」 | 待确认 | ❓ |
| D-9 | HTTP 协议 TTS 段 | 上游 HTTP TTS 源管理，材料见 `httptts-evidence.md` | `pages/ReadAloudEnginePage.ets:749-753` HTTP 协议 TTS 段，空态「尚未添加 HTTP 协议 TTS 引擎」 | 待确认 | ❓ |
| D-10 | 系统 TTS 段 | 上游系统 TTS 引擎枚举 `SystemTtsVoiceCatalog.kt` 98 行 | `pages/ReadAloudEnginePage.ets:763` 系统 TTS 段固定一行 | 待确认 | ❓ |
| D-11 | 引擎行（编辑 / 删除 / 长按登录 / 点击选中） | 上游操作集未在材料记行 | `pages/ReadAloudEnginePage.ets:689-729` `engineRow`；编辑 :700、删除 :710、长按登录 :725、点击选中 :728 | 待确认 | ❓ |
| D-12 | 添加引擎 FAB | 上游未记 | `pages/ReadAloudEnginePage.ets:778-796` FAB；引擎页添加云引擎/HTTP 引擎，音色页开引擎选择器 | 待确认 | ❓ |
| D-13 | 云引擎编辑弹层 | 上游 `CloudTtsContract.kt` 224 行 / `CloudTtsViewModel.kt` 1,324 行 | `pages/ReadAloudEnginePage.ets:1107`「编辑云 TTS 引擎」/「新增云 TTS 引擎」 | 待确认 | ❓ |
| D-14 | HTTP 源编辑弹层 | 上游 `HttpTTS` 实体 15 列 + 源编辑链路 | `pages/ReadAloudEnginePage.ets:1806` HTTP 源编辑弹层 | 待确认 | ❓ |
| D-15 | 音色预设编辑弹层 | 上游音色目录/预设未在材料记行 | `pages/ReadAloudEnginePage.ets:1503`「编辑音色预设」/「新增音色预设」 | 待确认 | ❓ |

### E. 听书播放界面（ReadAloudPlayerPage）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 页面整体 | `ReadAloudPlayerScreen.kt` 全屏播放器，顶栏 :190-220 + 底栏 :222-378 + Pager :396-424 | `pages/ReadAloudPlayerPage.ets:60` `export struct ReadAloudPlayerPage`；全屏浮层三页 Swiper 注释 :1-9；`build` :1048-1119 | — | ✓（结构对应，像素未验） |
| E-2 | 播放器背景 | `ReadAloudPlayerScreen.kt:384-395` `PlayerBackground` | `pages/ReadAloudPlayerPage.ets:1054-1060` `PlayerBackground`；三档背景模式注释 :1-9 | — | ✓ |
| E-3 | 三页容器 | `ReadAloudPlayerScreen.kt:396-424` Pager 三页（目录 :402 / 封面 :410 / 正文 :416） | `pages/ReadAloudPlayerPage.ets:1079-1083` Swiper 三页（TocPage/CoverPage/TextPage） | — | ✓ |
| E-4 | 顶栏书名 | `ReadAloudPlayerScreen.kt:200-205` `titleMediumEmphasized` 书名 | `pages/ReadAloudPlayerPage.ets:566-588` TopBar 书名 | — | ✓ |
| E-5 | 顶栏章名 | `ReadAloudPlayerScreen.kt:206-212` `labelSmall` 章名 | `pages/ReadAloudPlayerPage.ets:566-588` TopBar 章名 | — | ✓ |
| E-6 | 顶栏设置按钮 | `ReadAloudPlayerScreen.kt:214-218` `MediumTonalButton` 设置 | `pages/ReadAloudPlayerPage.ets:578-585` 设置按钮 | — | ✓ |
| E-7 | 目录页空态 | `PlayerTocPage.kt:86-97` `chapter_list_empty`，bodyMedium、onSurfaceVariant、居中、上下 32dp | `pages/ReadAloudPlayerPage.ets:597`「目录列表为空」 | — | ✓ |
| E-8 | 目录卷项 | `PlayerTocPage.kt:107-121` titleSmallEmphasized、primary、缩进 tocLevel*10、上 12 下 4 | `pages/ReadAloudPlayerPage.ets:604` 卷项 | — | ✓ |
| E-9 | 目录章项 | `PlayerTocPage.kt:123-166` NormalCard cornerRadius 12、当前章 surfaceVariant alpha 0.4、padding 14/12、前置 16dp play/pause 图标 | `pages/ReadAloudPlayerPage.ets:610-628` 章项，当前章图标 :611-613 | — | ✓ |
| E-10 | 封面页封面 | `ReadAloudPlayerScreen.kt:480-487` 封面 52%×5:7 | `pages/ReadAloudPlayerPage.ets:644-647` 封面 52%×5:7、圆角 8 | — | ✓ |
| E-11 | 封面页占位首字 | `ReadAloudPlayerScreen.kt:462-584` 封面页整体；占位未记行 | `pages/ReadAloudPlayerPage.ets:650-657` 占位首字 | 待确认 | ❓ |
| E-12 | 当前句 / 下一句 | `ReadAloudPlayerScreen.kt:512-541` 当前句 bodyLargeEmphasized、下一句 bodyMedium alpha 0.5 | `pages/ReadAloudPlayerPage.ets:662-676` 当前/下一句 `FlowingTextGlass` | — | ✓ |
| E-13 | 封面信息卡：音色·引擎 | `ReadAloudPlayerScreen.kt:549-556` | `pages/ReadAloudPlayerPage.ets:683-694` 三信息卡，音色/语速/定时 | — | ✓ |
| E-14 | 封面信息卡：语速 | `ReadAloudPlayerScreen.kt:557-563` 仅语速非 5 时显示 | `pages/ReadAloudPlayerPage.ets:683-694` 语速卡 | 偏差 | ❓ 本地是否仅非 5 显示，材料未记 |
| E-15 | 封面信息卡：定时剩余 | `ReadAloudPlayerScreen.kt:564-581` | `pages/ReadAloudPlayerPage.ets:683-694` 定时卡 | — | ✓ |
| E-16 | 正文页空态 | `ReadAloudPlayerScreen.kt:665-673` bodyLarge / onSurfaceVariant | `pages/ReadAloudPlayerPage.ets:710`「正在准备朗读内容…」 | — | ✓ |
| E-17 | 正文行样式 | `ReadAloudPlayerScreen.kt:690-703` titleLargeEmphasized、圆角 16、padding 12；当前行 onSurface、非当前 onSurfaceVariant alpha 0.5 | `pages/ReadAloudPlayerPage.ets:719-726` 正文行 `FlowingTextGlass` | — | ✓（样式细节未逐项验） |
| E-18 | 正文点击定位 | `ReadAloudPlayerScreen.kt:697` 点击定位 | `pages/ReadAloudPlayerPage.ets:730` 点击跳转 | — | ✓ |
| E-19 | 滚动隐藏底栏 / 恢复延时 | `ReadAloudPlayerScreen.kt:598-618` 滚动隐藏；`:749` 恢复延时 650ms | `pages/ReadAloudPlayerPage.ets` 底栏 :746-784；滚动行为未在本材料记行 | 待确认 | ❓ |
| E-20 | 底部进度条 | `ReadAloudPlayerScreen.kt:259-265` | `pages/ReadAloudPlayerPage.ets:752-758` 进度条 | — | ✓ |
| E-21 | 字数 / 百分比 | `ReadAloudPlayerScreen.kt:267-284` | `pages/ReadAloudPlayerPage.ets:761-765` 字数/百分比 | — | ✓ |
| E-22 | 五传输按钮 | `ReadAloudPlayerScreen.kt:286-322` 上一句 :293-297 / 上一章 :298-303 / 播放暂停 :304-310 / 下一章 :311-316 / 下一句 :317-321 | `pages/ReadAloudPlayerPage.ets:768-774` 五 Transport | — | ✓ |
| E-23 | 五功能按钮 | `ReadAloudPlayerScreen.kt:323-375` 切换经典 :329-336 / 背景模式 :337-344 / 音色 :345-354 / 语速 :355-364 / 定时 :365-374 | `pages/ReadAloudPlayerPage.ets:777-783` 五功能：切换经典 :778 / 背景模式 :779 / 音色 :780 / 语速 :781 / 定时 :782 | — | ✓ |
| E-24 | 三个设置弹层（音色 / 语速 / 定时） | `ReadAloudPlayerScreen.kt` 播放器内设置弹层未在材料记行 | `pages/ReadAloudPlayerPage.ets:1114-1116` `VoiceSheet` / `SpeedSheet` / `TimerSheet` | 待确认 | ❓ |
| E-25 | 播放器形变（胶囊 ↔ 播放器） | `ui/book/readaloud/morph/ReadAloudMorphState.kt:277 suspend fun animateTo(target: Float, initialVelocity: Float = 0f)`、`:283-289` 用 `SETTLE_SPEC` + `computeMorphSettleVelocity`、`:298-299 val SETTLE_SPEC = spring<Float>(dampingRatio = 1f, stiffness = 260f, visibilityThreshold = 0.0001f)`；帧函数 `ui/book/readaloud/morph/PlayerMorphFrames.kt:112 morphPositionEase`/`:117 morphSizeEase`/`:135 computePanelMorphFrame`/`:201 computeCoverMorphFrame`；预测性返回 `core/ui/player/PlayerMorphHost.kt:153 PredictiveBackHandler` + `PlayerMorphFrames.kt:260-261 computePredictiveMorphProgress` | `components/ReadAloudMorphHost.ets`（宿主，`pages/Index.ets:19022-19036` 挂着它再包 `ReadAloudPlayerPage`）；`:297 private animateTo(target, initialVelocity)`、`:301 computeMorphSettleVelocity`、`:304 baseDuration = 380`、`:305 speedBoost = Math.min(220, Math.abs(velocity) * 90)`、`:306 duration = Math.max(120, Math.round(baseDuration - speedBoost))`、`:309 easing: cubic-bezier(0.2, 0, 0, 1)`、`:317 createAnimator`；帧函数 `readaloud/PlayerMorphFrames.ets:112`/`:117`/`:135`/`:181`/`:201`；三层结构 `:466-482` 视觉面 + `:486-494` 内容层 + `:497 FlyingCover() | 偏差 | ⚠ 几何与帧函数逐条对齐（两套缓动分开、角度折到 (-180,180]、临界阻尼的速度限制都有），但**弹簧是折算的**：把初速度换算成「时长 380 减掉 speedBoost（最多减 220，最低 120ms）」配固定 `cubic-bezier(0.2,0,0,1)`，而上游是同一条 `spring(dampingRatio = 1f, stiffness = 260f)` 的临界阻尼动画——`@ohos.animator` 的 `easing` 只吃字符串（`api/@ohos.animator.d.ts:51`），吃不到 `ICurve`，`interpolatingSpring` 全仓 0 命中。另缺预测性返回（见 L-5 与 PLATFORM-GAPS 第一节第 18 条） |

### F. 七个子页（只核页面与入口，内部未逐项比对）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| F-1 | 角色声音池页 | `cast/VoicePoolScreen.kt` 全文 460 行；配套 `CastPoolTree.kt` 177 行；数据表 voice_pools / voice_pool_groups / voice_pool_members | `pages/VoicePoolPage.ets:37` `export struct VoicePoolPage`，1,368 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-2 | 背景音乐池页 | `cast/BgmPoolScreen.kt` 全文 689 行；入口 `:88 fun BgmPoolRouteScreen`；数据表 bgm_pools / bgm_pool_groups / bgm_pool_members / bgm_tracks / bgm_scene_marks | `pages/BgmPoolPage.ets:37` `export struct BgmPoolPage`，1,865 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-3 | 变声器页 | `cast/VoiceEffectScreen.kt` 全文 468 行；数据表 voice_effect_presets；内置预设 `VoiceEffectStore.kt:57 builtins()` / `:99 insertIgnore` | `pages/VoiceEffectPage.ets:44` `export struct VoiceEffectPage`，586 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-4 | 朗读胶囊样式页 | `cast/CastCapsuleStyleScreen.kt` 全文 774 行；入口 `:99 fun CastCapsuleStyleRouteScreen`；样式存偏好、无独立表 | `pages/CastCapsuleStylePage.ets:47` `export struct CastCapsuleStylePage`，701 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-5 | 多角色识别页 | `cast/MultiRoleRecognitionScreen.kt` 全文 157 行；入口 `:35 fun MultiRoleRecognitionRouteScreen`；配套 `MultiRoleRecognitionViewModel.kt` 96 行 | `pages/MultiRoleRecognitionPage.ets:27` `export struct MultiRoleRecognitionPage`，203 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-6 | 正则角色管理页 | `cast/RegexCastRuleScreen.kt` 全文 534 行；数据表 regex_cast_groups / regex_cast_rules；配套 `RegexCastRuleViewModel.kt` 403 行 | `pages/RegexCastRulePage.ets:63` `export struct RegexCastRulePage`，1,496 行 | 待确认 | ❓ 页面存在，内部能力未逐项比对 |
| F-7 | 人物与角色配音页 | `ReadAloudConfigContent.kt:465` 入口；上游 `BookVoiceCastingScreen` 未在七子页行数表 | `pages/BookVoiceCastingPage.ets` 存在；回调 `pages/ReadAloudConfigPanel.ets:567` | 待确认 | ❓ 材料未给上游行号与本地实现细节 |

## 三、后端对照

后端段按能力域组织。字段类行只核「键在不在、默认值是什么、备份是否互通」，不把「键在」当成「业务已消费」；消费点另见 H 段。

### G. 设置字段全集（ReadAloudSettings 36 个字段 + 2 个关联键）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| G-1 | ttsEngine | `ReadAloudSettings.kt:48` `ttsEngine: String? = null` | `ReadAloudSettingsRepository.ets:165` `ttsEngine: string = ''` | — | ✓ 空串等价 null |
| G-2 | voicePreviewText | `ReadAloudSettings.kt:50` `voicePreviewText: String? = null` | `ReadAloudSettingsRepository.ets:160` `voicePreviewText: string = ''` | — | ✓ 空串等价 null |
| G-3 | ttsParagraphInterval | `ReadAloudSettings.kt:51` `ttsParagraphInterval: Int = 0` | `ReadAloudSettingsRepository.ets:20` `ttsParagraphInterval: number` | — | ✓ |
| G-4 | audioCacheCleanTime | `ReadAloudSettings.kt:52` `audioCacheCleanTime: Int = 10` | `ReadAloudSettingsRepository.ets:58` `audioCacheCleanTime: number` | — | ✓ |
| G-5 | ignoreAudioFocus | `ReadAloudSettings.kt:53` `ignoreAudioFocus: Boolean = false` | `ReadAloudSettingsRepository.ets:112` `ignoreAudioFocus: boolean` | — | ✓ |
| G-6 | mediaButtonOnExit | `ReadAloudSettings.kt:54` `mediaButtonOnExit: Boolean = true` | `ReadAloudSettingsRepository.ets` 0 命中 | 遗漏 | ⚠ 本地无同名键 |
| G-7 | readAloudByMediaButton | `ReadAloudSettings.kt:55` `readAloudByMediaButton: Boolean = false` | `ReadAloudSettingsRepository.ets` 0 命中 | 遗漏 | ⚠ 本地无同名键 |
| G-8 | pauseReadAloudWhilePhoneCalls | `ReadAloudSettings.kt:56` `pauseReadAloudWhilePhoneCalls: Boolean = false` | `ReadAloudSettingsRepository.ets:118` `pauseReadAloudWhilePhoneCalls: boolean` | — | ✓ |
| G-9 | readAloudWakeLock | `ReadAloudSettings.kt:57` `readAloudWakeLock: Boolean = false` | `ReadAloudSettingsRepository.ets:124` `readAloudWakeLock: boolean` | — | ✓ |
| G-10 | keepReadAloudOnExit | `ReadAloudSettings.kt:59` `keepReadAloudOnExit: Boolean = false` | `ReadAloudSettingsRepository.ets:129` `keepReadAloudOnExit: boolean` | — | ✓ |
| G-11 | showReadAloudCapsule | `ReadAloudSettings.kt:60` `showReadAloudCapsule: Boolean = true` | `ReadAloudSettingsRepository.ets:35` `showReadAloudCapsule: boolean` | — | ✓ |
| G-12 | capsuleAutoCollapse | `ReadAloudSettings.kt:61` `capsuleAutoCollapse: Boolean = true` | `ReadAloudSettingsRepository.ets:37` `capsuleAutoCollapse: boolean` | — | ✓ |
| G-13 | capsuleOffsetX | `ReadAloudSettings.kt:63` `capsuleOffsetX: Float = 0f` | `ReadAloudSettingsRepository.ets:39` `capsuleOffsetX: number` | — | ✓ |
| G-14 | capsuleOffsetY | `ReadAloudSettings.kt:64` `capsuleOffsetY: Float = 0f` | `ReadAloudSettingsRepository.ets:41` `capsuleOffsetY: number` | — | ✓ |
| G-15 | mediaButtonPerNext | `ReadAloudSettings.kt:65` `mediaButtonPerNext: Boolean = false` | `ReadAloudSettingsRepository.ets:136` `mediaButtonPerNext: boolean` | — | ✓ |
| G-16 | readAloudByPage | `ReadAloudSettings.kt:66` `readAloudByPage: Boolean = false` | `ReadAloudSettingsRepository.ets` 0 命中 | 遗漏 | ⚠ 本地无同名键 |
| G-17 | contentSplitMode | `ReadAloudSettings.kt:67` `contentSplitMode: ReadAloudContentSplitMode = Default` | `ReadAloudSettingsRepository.ets:22` `contentSplitMode: string` | — | ✓ |
| G-18 | contentSplitSymbols | `ReadAloudSettings.kt:69` `contentSplitSymbols: Set<String> = emptySet` | `ReadAloudSettingsRepository.ets:24` `contentSplitSymbols: string` | 偏差 | ⚠* 空字符串等价空集合，类型不同 |
| G-19 | androidMediaControlEnabled | `ReadAloudSettings.kt:70` `androidMediaControlEnabled: Boolean = false` | `ReadAloudSettingsRepository.ets:149` `androidMediaControlEnabled: boolean` | — | ✓ |
| G-20 | systemMediaControlCompatibilityChange | `ReadAloudSettings.kt:71` `systemMediaControlCompatibilityChange: Boolean = true` | `ReadAloudSettingsRepository.ets:155` `systemMediaControlCompatibilityChange: boolean` | — | ✓ |
| G-21 | streamReadAloudAudio | `ReadAloudSettings.kt:72` `streamReadAloudAudio: Boolean = false` | `ReadAloudSettingsRepository.ets:142` `streamReadAloudAudio: boolean` | — | ✓ |
| G-22 | ttsTimer | `ReadAloudSettings.kt:73` `ttsTimer: Int = 0` | `ReadAloudSettingsRepository.ets:43` `ttsTimer: number` | — | ✓ |
| G-23 | finishCurrentChapterAfterTimer | `ReadAloudSettings.kt:80` `finishCurrentChapterAfterTimer: Boolean = false` | `ReadAloudSettingsRepository.ets:52` `finishCurrentChapterAfterTimer: boolean` | — | ✓ |
| G-24 | timerMode | `ReadAloudSettings.kt:81` `timerMode: ReadAloudTimerMode = Minute` | `ReadAloudSettingsRepository.ets:45` `timerMode: string` | — | ✓ |
| G-25 | timerChapters | `ReadAloudSettings.kt:83` `timerChapters: Int = 0` | `ReadAloudSettingsRepository.ets:47` `timerChapters: number` | — | ✓ |
| G-26 | ttsFollowSys | `ReadAloudSettings.kt:84` `ttsFollowSys: Boolean = true` | `ReadAloudSettingsRepository.ets:18` `ttsFollowSys: boolean` | — | ✓ |
| G-27 | ttsSpeechRate | `ReadAloudSettings.kt:85` `ttsSpeechRate: Int = 5` | `ReadAloudSettingsRepository.ets:16` `ttsSpeechRate: number` | — | ✓ |
| G-28 | speechAnalysisMode | `ReadAloudSettings.kt:86` `speechAnalysisMode: SpeechAnalysisMode = Rule` | `ReadAloudSettingsRepository.ets:94` `speechAnalysisMode: string` | — | ✓ |
| G-29 | speechAnalysisReasoningLevel | `ReadAloudSettings.kt:92` `speechAnalysisReasoningLevel: SpeechAnalysisReasoningLevel = OFF` | `ReadAloudSettingsRepository.ets:105` `speechAnalysisReasoningLevel: string` | — | ✓ |
| G-30 | useMultiSpeaker | `ReadAloudSettings.kt:93` `useMultiSpeaker: Boolean = true` | `ReadAloudSettingsRepository.ets:33` `useMultiSpeaker: boolean` | — | ✓（注释自述只做备份互通） |
| G-31 | multiRoleCast | `ReadAloudSettings.kt:98` `multiRoleCast: Boolean = false` | `ReadAloudSettingsRepository.ets:65` `multiRoleCast: boolean` | — | ✓ |
| G-32 | bgmAssign | `ReadAloudSettings.kt:103` `bgmAssign: Boolean = false` | `ReadAloudSettingsRepository.ets:70` `bgmAssign: boolean` | — | ✓ |
| G-33 | defaultInterface | `ReadAloudSettings.kt:104` `defaultInterface: ReadAloudInterface = Classic` | `ReadAloudSettingsRepository.ets:54` `defaultInterface: string` | — | ✓ |
| G-34 | contentSelectSpeakMode | `ReadAloudSettings.kt:105` `contentSelectSpeakMode: Int = 0` | `ReadAloudSettingsRepository.ets` 0 命中 | 遗漏 | ⚠ 本地无同名键 |
| G-35 | audioPreDownloadNum | `ReadAloudSettings.kt:106` `audioPreDownloadNum: Int = 10` | `ReadAloudSettingsRepository.ets:88` `audioPreDownloadNum: number` | — | ✓ |
| G-36 | ttsPreSynthesisConcurrency | `ReadAloudSettings.kt:107` `ttsPreSynthesisConcurrency: Int = 3` | `ReadAloudSettingsRepository.ets:56` `ttsPreSynthesisConcurrency: number` | — | ✓ |
| G-37 | preDownloadNum（上游 ReadSettings 字段） | `ReadSettings.kt:58` `preDownloadNum`；`ReadSettingsRepository.kt:425-426` 读取，`PreferKey.kt:132-133` | `ReadAloudSettingsRepository.ets:77` `preDownloadNum: number`；默认 `:190` 10 | — | ✓ 上游不在 ReadAloudSettings，本地并入朗读快照 |
| G-38 | readAloudPlayerBgMode（上游 PreferKey） | `PreferKey.kt:184` `readAloudPlayerBgMode` | `ReadAloudSettingsRepository.ets:60` `playerBgMode: number`；默认 `:187` 1 | — | ✓ 键名不同、语义对应 |

### H. 设置持久化与备份

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| H-1 | 偏好仓库加载 / 保存 | `ReadAloudSettingsRepository.kt:186` 导出 defaultInterface；`:233` 键；36 字段见 `ReadAloudSettings.kt:47-108` | `data/ReadAloudSettingsRepository.ets:14-166` 34 字段快照；`:169-204` 默认值；`:211-246` 34 键 Android 类型桥接 | 偏差 | ⚠* 本地 34 字段，缺 4 个上游字段（G-6/G-7/G-16/G-35） |
| H-2 | 默认值全集 | `ReadAloudSettings.kt:47-108` 逐字段默认值 | `ReadAloudSettingsRepository.ets:169-204` 逐字段默认值 | — | ✓（除缺字段外逐项同值） |
| H-3 | Android 备份类型映射 | 上游备份导出 36 字段（材料 `readaloud-evidence.md:801-841`） | `data/ReadAloudSettingsRepository.ets:211-246` `READ_ALOUD_SETTINGS_ANDROID_TYPES` 34 键 int/boolean/string/float | 偏差 | ⚠* 键数少 4 个 |
| H-4 | httpTTS.json 写出 | `HttpTtsCatalogExporter.kt:11-36` 导出 sources + speakers/emotions | `data/BackupRepository.ets:1277` 写；`httptts-evidence.md:1766-1898` 记写出段 `:922-932` 只写 `[]` | 偏差 | ❓ 材料内部冲突：一处写有导出、一处写只写空数组；按材料并存 |
| H-5 | httpTtsVoices.json 写出 | 上游音色目录导出同 H-4 | `data/BackupRepository.ets` 音色写出；材料 `httptts-evidence.md:1766-1898` | 偏差 | ❓ 同上 |
| H-6 | keyboardAssists 备份 | 上游 `keyboardassists-evidence.md:1497-1501` 记录：无表、无写出、无恢复 | `data/BackupRepository.ets:405` fileNames、`:432` categoryOptions 有名字；无读写实现 | 遗漏 | ⚠ 只有名字占位 |
| H-7 | 备份分类 / 文件名登记 | 上游备份文件清单（材料 `readaloud-evidence.md:863-884`） | `data/BackupRepository.ets:405` fileNames；`:432` categoryOptions | — | ✓ 名字在，语义见 H-4/H-6 |
| H-8 | 朗读唤醒锁字段备份 | `ReadAloudSettings.kt:57` `readAloudWakeLock` | `data/BackupRepository.ets:417` `readAloudWakeLock` | — | ✓ 只有单字段，其余 35 字段走 H-1 快照桥接 |

### I. 合成、播放与缓存链路

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| I-1 | 系统 TTS 封装 | `help/TTS.kt` 全文 144 行；`speak` :51-64；`stop` :66-68；`clearTts` :70-77；`SpeakStateListener` :141-144 | `readaloud/SystemTtsPlayer.ets` 593 行；设置页 `ReadAloudSettingsRepository` 消费 | — | ✓ 文件级对应，逐方法未比对 |
| I-2 | HTTP TTS 合成 | `HttpTtsAudioSynthesizer.kt` 159 行；`synthesize` :27-50；`openStream` :52-147；请求协议 :83-94 | `readaloud/HttpTtsPlayer.ets` 490 行 | — | ✓ 文件级对应，逐方法未比对 |
| I-3 | HTTP 并发限流 | `HttpTtsSynthesisLimiter.kt` 40 行；`acquire(sourceId, limit)` :17-35；上限夹 1..8 :21 | 报告 `docs/READALOUD-BATCH-REPORT.md` 9.1 第 2 条「并发限流 coerceIn(1,8) 做了」 | — | ✓（以报告为准，未读实现） |
| I-4 | 文本切段 | `help/TTS.kt:88-93` `text.splitNotBlank(换行符).forEachIndexed` 逐句 `tts.speak` | `readaloud/SpeechSegmenter.ets` | — | ✓ 文件级对应 |
| I-5 | 预合成 | 上游 `ReadAloudConfigContent.kt:279/:320` 预合成并发；具体调度未在材料记行 | `readaloud/ReadAloudPreSynthesizer.ets`；报告 9.1 第 5 条「预合成 做了（仅 HTTP）」 | 偏差 | ⚠* 只有 HTTP，系统 TTS 无预合成 |
| I-6 | 定时器 | `ReadAloudSettings.kt:73/:80-83` ttsTimer / finishCurrentChapterAfterTimer / timerMode / timerChapters | `readaloud/PlaybackTimer.ets`；`ReadAloudSettingsRepository.ets:43-52` | — | ✓ 文件级对应 |
| I-7 | 后台长时任务 / AVSession | 上游媒体会话与后台播放（材料 `readaloud-evidence.md` 8 节未含） | `readaloud/ReadAloudBackgroundTask.ets`；报告九批第 7 批「后台长时任务 + AVSession」 | 待确认 | ❓ 上游对应物未在材料给出 |
| I-8 | 流式播放音频 | `ReadAloudSettings.kt:72` `streamReadAloudAudio: Boolean = false` | `ReadAloudSettingsRepository.ets:142` 键在；报告 9.1 第 4 条「流式播放 做不到」 | 遗漏 | ⚠ 只有开关，没有流式实现 |
| I-9 | 缓存 key / 缓存清理 | 上游 `HttpTtsAudioSynthesizer.kt:150-159` `httpTtsAudioCacheSourceKey` 拼 voice/revision/source/speaker/emotion/version | `readaloud/HttpTtsPlayer.ets` `cacheSizeBytes` / `clearCache`；报告 9.3 记缓存清理时间与立即焚毁 | — | ✓ 文件级对应 |
| I-10 | 预下载整章 | 上游无本地对应行为（报告 9.1 第 6 条「不做」） | 报告 9.1 第 6 条：上游无此行为，不做 | — | ✓ 不存在的功能不补 |
| I-11 | 章节衔接 | 报告 9.1 第 7 条「章节衔接 做了」 | `readaloud/ReadAloudCueRouter.ets` 等；报告 9.1 | — | ✓（以报告为准） |
| I-12 | 语音分析 AI 两档 | `ReadAloudConfigContent.kt:341` rule / rule_with_ai / ai_understanding `:344-348` | `ReadAloudSettingsRepository.ets:92` 注释「仅规则分片、AI 两档无推理能力」；`ReadAloudConfigPanel.ets:446` 只选模式 | 偏差 | ⚠ AI 两档没有推理实现 |
| I-13 | 系统 TTS 调速 | `ReadAloudScreen.kt:161-173` 语速滑杆；上游系统 TTS 可调速 | `pages/ReaderAloudSettingsPage.ets:226-235` 注释「系统朗读不支持调速：滑杆只存值，松手后回调 Index 写偏好」 | 偏差 | ⚠ 平台侧系统 TTS 无调速 API，滑杆只对 HTTP 源生效 |
| I-14 | 系统 TTS 文件导出 | `SystemTtsFileSynthesizer.kt` 186 行；`synthesizeToFile` :111；超时 :19 45s / :29 10s | `readaloud/SystemTtsFileSynthesizer.ets` | — | ✓ 文件级对应 |
| I-15 | 系统 TTS 音色目录 | `SystemTtsVoiceCatalog.kt` 98 行；`getEngines` :18-32 / `getVoices` :34-53 | `readaloud/ReadAloudVoiceCatalog.ets` | — | ✓ 文件级对应 |
| I-16 | 目录 parser / exporter | `HttpTtsCatalogParser.kt` 163 行 / `HttpTtsCatalogExporter.kt` 37 行 | `data/HttpTtsImporter.ets` 209 行；`data/HttpTtsCatalogSync.ets` | — | ✓ 文件级对应 |
| I-17 | 情绪映射 | `HttpTtsEmotionMapper.kt` 41 行；`CloudTtsEmotionMapper.kt` 93 行 | `readaloud/HttpTtsEmotionMapper.ets`；`readaloud/CloudTtsEmotionMapper.ets` | — | ✓ 文件级对应 |
| I-18 | 播放器背景音乐 | `BgmPoolScreen.kt` / `BgmPoolStore.kt` 425 行；`BgmSceneStore.kt` 260 行 | `readaloud/ReadAloudBgmPlayer.ets` | — | ✓ 文件级对应，混音细节未比对 |

### J. 朗读相关数据表（20 张）

材料 `readaloud-evidence.md:655` 的旧结论是「本地只有 httpTTS 与 read_aloud_voices 两张，其余 18 张 0 命中」；现盘 `RdbSchema.ets` 已升到 v22，本节按 2026-12-02 实际建表常量复核，材料旧结论作废，保留出处。

| # | 属性 | 上游（实体 / DAO） | 本地（RdbSchema） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| J-1 | bgm_pool_groups | `BgmPoolEntities.kt` / `BgmPoolDao` | 有（v17） | — | ✓ 建表在 |
| J-2 | bgm_pool_members | `BgmPoolEntities.kt` / `BgmPoolDao` | 有（v17） | — | ✓ 建表在 |
| J-3 | bgm_pools | `BgmPoolEntities.kt` / `BgmPoolDao` | 有（v17） | — | ✓ 建表在 |
| J-4 | bgm_scene_marks | `BgmSceneMark.kt` / `BgmSceneDao` | 有（v13） | — | ✓ 建表在 |
| J-5 | bgm_tracks | `BgmPoolEntities.kt` / `BgmPoolDao` | 有（v17） | — | ✓ 建表在 |
| J-6 | book_cast_memory | `BookCastMemory.kt` / `BookCastMemoryDao` | 无 | 遗漏 | ⚠ 上游有表，本地无建表常量 |
| J-7 | book_voice_bindings | `ReadAloudSpeech.kt` / `ReadAloudDao` | 有（v15） | — | ✓ 建表在 |
| J-8 | cast_characters | `CastCharacter.kt` / `CastCharacterDao` | 有（v13） | — | ✓ 建表在 |
| J-9 | chapter_speech_analysis | `ReadAloudSpeech.kt` / `ReadAloudDao` | 有（v22） | — | ✓ 建表在 |
| J-10 | chapter_speech_segments | `ReadAloudSpeech.kt` / `ReadAloudDao` | 有（v22） | — | ✓ 建表在 |
| J-11 | cloud_tts_engines | `CloudTtsEngineEntity.kt` / `CloudTtsEngineDao` | 有（v14） | — | ✓ 建表在 |
| J-12 | httpTTS | `HttpTTS.kt` / `HttpTtsDao` | 有（v5） | — | ✓ 建表在 |
| J-13 | read_aloud_audio_downloads | `ReadAloudAudioDownload.kt` / `ReadAloudAudioDownloadDao` | 有（v21） | — | ✓ 建表在 |
| J-14 | read_aloud_voices | `CastCharacter.kt` / `ReadAloudVoiceDao` | 有（v5） | — | ✓ 建表在 |
| J-15 | regex_cast_groups | `RegexCastGroup.kt` / `RegexCastRuleDao` | 有（v19） | — | ✓ 建表在 |
| J-16 | regex_cast_rules | `RegexCastRule.kt` / `RegexCastRuleDao` | 有（v19） | — | ✓ 建表在 |
| J-17 | voice_effect_presets | `CastCharacter.kt` / `VoiceEffectDao` | 有（v18） | — | ✓ 建表在 |
| J-18 | voice_pool_groups | `VoicePoolEntities.kt` / `VoicePoolDao` | 有（v16） | — | ✓ 建表在 |
| J-19 | voice_pool_members | `VoicePoolEntities.kt` / `VoicePoolDao` | 有（v16） | — | ✓ 建表在 |
| J-20 | voice_pools | `VoicePoolEntities.kt` / `VoicePoolDao` | 有（v16） | — | ✓ 建表在 |

本地建表常量：`entry/src/main/ets/data/RdbSchema.ets` v13 补 cast 三表、v14 云 TTS、v15 音色绑定、v16 声音池、v17 配乐池、v18 变声器、v19 正则、v21 音频下载、v22 声道分析；`book_cast_memory` 在 `RdbSchema.ets` 无建表常量，仍缺。

### K. HTTP / 云 TTS provider 与凭据

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| K-1 | OpenAi provider | `OpenAiCloudTtsProvider.kt:65` `https://api.openai.com/v1`；`:49` `/audio/speech`；`:53` `Authorization: Bearer`；apiKey :23 | `readaloud/CloudTtsProviders.ets`；`data/CloudTtsEngineRepository.ets`；材料 `cloudtts-impl-prompt.md:12-28` 记云 TTS 旧快照为「零实现」 | 待确认 | ❓ 材料内部冲突：旧任务书说零实现，当前页面与仓储文件存在 |
| K-2 | Gemini provider | `GeminiCloudTtsProvider.kt:79` `https://generativelanguage.googleapis.com/v1beta`；`:58` `/models/$model:generateContent`；`:59` `x-goog-api-key` | 同上 | 待确认 | ❓ 同上 |
| K-3 | Mimo provider | `MimoCloudTtsProvider.kt:73` `https://api.xiaomimimo.com/v1`；`:45` `/chat/completions`；`:46` `api-key` | 同上 | 待确认 | ❓ 同上 |
| K-4 | Azure Speech provider | `AzureSpeechCloudTtsProvider.kt:83` `https://${engine.region}.tts.speech.microsoft.com`；`:67` `Ocp-Apim-Subscription-Key`；apiKey + region | 同上 | 待确认 | ❓ 同上 |
| K-5 | AlibabaCloud provider | `AlibabaCloudTtsProvider.kt:85` `https://dashscope.aliyuncs.com/api/v1`；`:42-44` `/services/aigc/multimodal-generation/generation`；`:48` Bearer；`:49` SSE | 同上 | 待确认 | ❓ 同上 |
| K-6 | AwsPolly provider | `AwsPollyCloudTtsProvider.kt:128` `https://polly.${engine.region}.amazonaws.com`；`:106-116` AWS4 签名；apiKey + secretKey + region | 同上 | 待确认 | ❓ 同上 |
| K-7 | Volcengine provider | `VolcengineCloudTtsProvider.kt:76` `https://openspeech.bytedance.com/api/v1/tts`；`:59` `Authorization: Bearer;${engine.apiKey}`；apiKey + appId | 同上 | 待确认 | ❓ 同上 |
| K-8 | 云引擎表结构 | `CloudTtsEngineEntity.kt:7-25` 独立表 cloud_tts_engines，14 列 | `data/RdbSchema.ets:522-545` `createCloudTtsEngines` 13 列（注释「13 列逐列对齐上游」） | 偏差 | ⚠ 上游材料写 14 列，本地注释写 13 列，列数口径冲突 |
| K-9 | 凭据加密 | `CloudTtsCredentialCipher.kt:15-64` AES/GCM/NoPadding，仅 apiKey/secretKey 加密 | `data/CloudTtsCredentialCipher.ets` | — | ✓ 文件级对应 |
| K-10 | HTTP TTS 仓储 / 导入 | `HttpTTS.kt` 15 列；`HttpTtsCatalogParser.kt` 163 行 | `data/HttpTtsRepository.ets` 241 行；`data/HttpTtsImporter.ets` 209 行 | — | ✓ 文件级对应 |

### L. 平台边界（只列来源材料已写明的）

| # | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论 |
| --- | --- | --- | --- | --- | --- |
| L-1 | 系统 TTS 调速 | `ReadAloudScreen.kt:161-173` 语速滑杆 | `pages/ReaderAloudSettingsPage.ets:226-235` 注释：系统朗读不支持调速，滑杆只存值 | 偏差 | ⚠ 平台边界，来源为本地注释，未附 SDK 行号 |
| L-2 | 跨应用悬浮窗（朗读胶囊） | `CastCapsuleStyleScreen.kt:99` 胶囊样式页 | `readaloud-impl-prompt.md:29-61` 记录「跨应用悬浮窗 SDK 未查到」 | 待确认 | ❓ 只有任务书记录，未附 SDK 行号 |
| L-3 | 播放侧音频效果（变声器） | `VoiceEffectScreen.kt` 全文 468 行 | `readaloud-impl-prompt.md:29-61` 记录「变声器平台无播放侧音频效果」 | 待确认 | ❓ 同上 |
| L-4 | 流式朗读音频 | `ReadAloudSettings.kt:72` `streamReadAloudAudio` | 报告 9.1 第 4 条「做不到」 | 遗漏 | ⚠ 报告未给平台依据 |
| L-5 | 后台焦点 / 退出保留 | 上游 `ReadAloudSettings.kt:53` `readAloudByMediaButton`、`:59` `readAloudByPage` | 报告 9.1 第 16 条与平台依据 7 行列「后台焦点/退出保留」不接 | 待确认 | ❓ 任务书列了边界，表内不裁。原该行还含「听书 morph」，已拆到 E-25 单独判 ⚠ |

## 四、汇总

| 区域 | 行数 | ✓ | ⚠ | ⚠* | ❓ | 🚫 | 一致率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A 入口页 | 7 | 7 | 0 | 0 | 0 | 0 | 100.0% |
| B 经典朗读面板 | 16 | 15 | 0 | 0 | 1 | 0 | 93.8% |
| C 朗读设置配置面板 | 36 | 29 | 4 | 1 | 2 | 0 | 80.6% |
| D 朗读引擎与音色页 | 15 | 0 | 0 | 0 | 15 | 0 | 0.0% |
| E 听书播放界面 | 25 | 20 | 1 | 0 | 4 | 0 | 80.0% |
| F 七个子页 | 7 | 0 | 0 | 0 | 7 | 0 | 0.0% |
| **前端小计** | **106** | **71** | **5** | **1** | **29** | **0** | **67.0%** |
| G 设置字段全集 | 38 | 33 | 4 | 1 | 0 | 0 | 86.8% |
| H 设置持久化与备份 | 8 | 3 | 1 | 2 | 2 | 0 | 37.5% |
| I 合成、播放与缓存链路 | 18 | 13 | 3 | 1 | 1 | 0 | 72.2% |
| J 朗读相关数据表 | 20 | 19 | 1 | 0 | 0 | 0 | 95.0% |
| K HTTP / 云 TTS provider | 10 | 2 | 1 | 0 | 7 | 0 | 20.0% |
| L 平台边界 | 5 | 0 | 2 | 0 | 3 | 0 | 0.0% |
| **后端小计** | **99** | **70** | **12** | **4** | **13** | **0** | **70.7%** |
| **合计** | **205** | **141** | **17** | **5** | **42** | **0** | **68.8%** |

说明：一致率 = ✓ 行数 ÷ 本区行数；❓ 计入分母，因为它代表「材料不足以判定」而不是「一致」。D、F 两个区全部为 ❓，因为来源材料只给了页面级行数与入口，没有逐项本地实现原文；不把「页面存在」写成「已对齐」。

## 五、来源材料

### 5.1 来源清单

| 文件 | 行数 / 体量 | 本表用到的内容 | 材料基线 |
| --- | --- | --- | --- |
| `readaloud-evidence.md` | 1,113 行 | 七个子页结构、20 张表、合成层、36 字段、备份 | HEAD `3246bda` |
| `httptts-evidence.md` | 2,293 行 | HTTP TTS 数据层、备份写出、旧本地快照 | HEAD `7f74954` |
| `keyboardassists-evidence.md` | 1,949 行 | 键盘辅助三问、备份缺失 | 未记 |
| `cloudtts-impl-prompt.md` | 1,114 行 | 七家 provider、云引擎表、本地旧快照 | 未记 |
| `httptts-impl-prompt.md` | 549 行 | HTTP TTS 实现批与本地文件清单 | 未记 |
| `keyboardassists-impl-prompt.md` | 319 行 | 键盘辅助「没有功能可写」的结论 | 未记 |
| `readaloud-impl-prompt.md` | 902 行 | 平台边界 7 条、九批实现范围 | HEAD `3246bda` |
| `docs/READALOUD-BATCH-REPORT.md` | 未计入七份材料 | 九批提交号、9.1 十六项判定、9.3 33 设置项、9.4 七子页 | 工作区报告 |

### 5.2 材料冲突与更正当场记录

- **云 TTS 是否零实现**：`cloudtts-impl-prompt.md:12-28` 写「云 TTS 零实现（cloudTts 仅两行注释）」；现盘有 `pages/ReadAloudEnginePage.ets`（2,118 行）、`readaloud/CloudTtsProviders.ets`、`data/CloudTtsEngineRepository.ets`，`RdbSchema.ets:522-545` 有 `cloud_tts_engines` 建表。两方并存，K 段全标 ❓。
- **20 张表是否 18 张缺失**：`readaloud-evidence.md:655` 写「本地只有 httpTTS 与 read_aloud_voices，其余 18 张 0 命中」；现盘 `RdbSchema.ets` 已到 v22，v13–v22 补了 cast / 云 TTS / 音色绑定 / 声音池 / 配乐池 / 变声器 / 正则 / 音频下载 / 声道分析；J 段按实际建表常量标 19 有 / 1 无，旧结论作废。
- **胶囊样式页是否未实现**：`pages/ReadAloudConfigPanel.ets:356` 注释写「本工程未实现」；现盘有 `pages/CastCapsuleStylePage.ets:47`。C-6 标 ⚠ 并注明注释过时。
- **设置字段 34 还是 36**：`readaloud-evidence.md:801` 与 `ReadAloudSettings.kt:47-108` 均为 36 字段；本地 `ReadAloudSettingsRepository.ets:14-166` 实测 34 字段，缺 `mediaButtonOnExit`、`readAloudByMediaButton`、`readAloudByPage`、`contentSelectSpeakMode`。G 段按 36 上游逐行登记。
- **本地旧行号**：`readaloud-evidence.md:499-511` 记的 `AppReadAloudSettingsPage.ets:39/:43/:47/:51/:55/:59/:63` 是旧快照；本轮只读抽查为 `:54/:58/:62/:66/:70/:74/:78`，A 段用新值并保留上游行号。
- **HTTP TTS 旧基线**：`httptts-evidence.md` 基线早于后续实现，`cloudtts-impl-prompt.md:12-28` 记本地 HTTP TTS 约 1,900 行；H-4/H-5 的「只写 []」与「有导出」并存标 ❓。

### 5.3 没做的事

- 没有打开上游全部 `cloudtts/CloudTtsScreen.kt`（1,337 行）与七个子页源码逐行比对，D、F 段只到页面级；
- 没有重新跑 `grep` 复核所有「0 命中」；G 段缺失字段按 `ReadAloudSettingsRepository.ets` 的 34 字段快照判定；
- 没有上机、没有连设备、没有截图，所有「显示/布局/像素」结论都来自材料或注释；
- 没有把上游 1,122 个 `@Composable` 全量比对，只覆盖本目录材料出现的部件；
- 没有修改任何源码，本文件只新增本对照表。
