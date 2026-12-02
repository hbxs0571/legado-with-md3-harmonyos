# 登录页 · 逐属性对照表（排查产物，未改任何代码）

> 增量写入：查实一项写一项。结论符号：✓ 一致 ｜ ⚠ 真差距 ｜ ⚠* 轻微差异（数值或实现不同、可感知度低） ｜ ❓=待确认（查到一半拿不准或需上机定） ｜ 🚫 平台无此 API：仅当本地列能给出 SDK 声明文件的具体缺口行号时才可用；给不出行号的一律写 ⚠（本地没做）。「未移植」不等于「平台做不到」
>
> 上游基准：`N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/login/SourceLoginSheets.kt`
> 本地基准：`N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/components/booksource/SourceLoginSheet.ets`

---

## A. 三态主弹层（SourceLoginSheetHost）

| 属性 | 上游（行号） | 本地（行号） | 结论 |
| --- | --- | --- | --- |
| loading 态 | `:65-77` AppModalBottomSheet title=login「登录」+ CircularProgressIndicator minHeight160 | `:671` `if (sheetLoading)` loading 视图 | ✓ |
| form 态 | `:85` SourceLoginFormSheet | `:698` 表单视图 | ✓ |
| web 态 | `:79-83` SourceLoginWebSheet | web 视图 | ✓ |
| 主弹层高度 | form/loading 默认 FIT_CONTENT；`:287` web `contentPaddingEnabled=false` | `:931` web=LARGE，其余 FIT_CONTENT | ✓ 近似 |
| 遮罩点击关闭 | 上游 AppModalBottomSheet M3 模态，点 scrim 关闭 | `:937` `enableOutsideInteractive:false` | ✓ |
| 右上关闭按钮 | 上游无 ×（只有 DragHandle） | `:935` `showClose:false` | ✓ |
| **web 态手势** | `:288` `sheetGesturesEnabled=false`（**禁止下拉/拖拽关闭**） | `:931-937` web 态仅设 height=LARGE + `dragBar:true`，**未禁用手势**，下拉可关 | ⚠ **新发现K**：web 态下拉可误关，上游禁止。平台无直接等价——`SheetOptions`(`common.d.ts:11753` 起) 无 `sheetGesturesEnabled` 字段；可用 `onWillDismiss`(`common.d.ts:11863` 关闭前回调)在 web 态拦截下拉关闭近似 |
| 登录头/日志叠加 | `:88-105` 登录头 MarkdownSheet + AppLogSheet 与主弹层**并列 show、视觉叠加** | `:920-923` 主弹层与登录头**互斥**（开登录头收起主弹层），用户可见内容正常 | ⚠* 已用互斥近似解决；SDK `bindSheet` 仅 `common.d.ts:21649` 一个签名，**无**「一组件只能绑一个 sheet」声明行号，属实测行为观察非声明缺口 → 按新口径不标 🚫（非平台无此 API） |

## B. 表单头（AppModalBottomSheet header）

| 属性 | 上游（行号） | 本地（行号） | 结论 |
| --- | --- | --- | --- |
| 标题 | `:117` `state.title`（loading「登录」，form「登录 · 源名」） | `:481-483` sheetTitle() 同 | ✓ |
| 标题样式 | `AppModalBottomSheet.kt:198` titleMediumEmphasized 居中 padding(horizontal56) | `:582-589` TITLE_MEDIUM+Medium 居中 padding left/right56 | ✓ |
| startAction 菜单 | `:118-137` MoreVert + RoundDropdownMenu（查看登录头/删除登录头/日志） | `:591-599` more + `menuItems()`（查看登录头/删除登录头/日志） | ✓ |
| endAction 确认 | `:138-144` Check + `ok`「确认」 | `:601-621` profileCheck，web 态 checkLogin / form 态 submit | ✓ |
| loading 态确认禁用 | 上游 loading 时无 form sheet | `:611` `if (sheetLoading) return` | ✓ |

## C. 表单行（SourceLoginRow / calculateFlexRows）

| 属性 | 上游（行号） | 本地（行号） | 结论 |
| --- | --- | --- | --- |
| 排布算法 | `:146-161` calculateFlexRows(maxSpan=6) | `:381` calculateFlexRows（逐字照搬 ExploreKindLayout.kt:28-91） | ✓ |
| 行间距 | `:167` spacedBy(8) + `:172` Row spacedBy(8) | FormRow View spacedBy8 | ✓ |
| 底部 padding | `:166` padding(bottom=24) | 表单 Scroll 底部 padding24 | ✓ |
| Text 行 | `:204-221` AppTextField singleLine + 密码 VisualTransformation + onCommit | 本地 TextInput + 密码态 + 失焦/回车 commit | ✓ |
| Button/Select/Toggle 行 | `:223-242` ExploreKindMultiTypeItem，background=surface，minHeight44，isMiuix 分支 | `:485+` ControlView 自绘（GlassCard 圆角12 + surfacePrimary 底 + LABEL_MEDIUM Medium + minHeight44） | ✓ 已上机验（第14轮） |
| Button 行尾箭头 | 上游 ExploreKind button 的 arrowForward | 本地 arrowForward(→) | ✓ 已上机验 |
| Select 行尾 | 上游下拉箭头 | UnfoldMore(上下双箭头) | ✓ 已上机验（第14轮 3a5d98d） |
| Toggle 行尾 | 上游 switch | Refresh(⟳) | ✓ 已上机验 |

## D. 登录头 sheet / 日志 sheet

| 属性 | 上游（行号） | 本地（行号） | 结论 |
| --- | --- | --- | --- |
| 登录头标题 | `:91` login_header「登录头」 | `:731+` LoginHeaderSheet | ✓ |
| 登录头 endAction | `:94-100` ContentCopy + copy_text「复制」 | `f96b594` ContentCopy | ✓ |
| 登录头内容 | `:92` header.content（CacheManager getLoginHeader） | `:752-763` 空显示「暂无登录头」 | ✓ 本地读写通道完整（`BookSourceStageWebRuntime.ts:1232-1235` + `BookSourceRuntimePersistenceImpl.ets:35-58`），恒空是用户未登录，非缺陷（第19轮已证伪旧结论） |
| 日志标题/清除 | `AppLogSheet` DeleteSweep | `:780+` LogSheet DeleteSweep + AppLogEntry 毫秒格式 | ✓ 已上机验 |
| 日志详情对话框 | 上游 AppLogSheet 点条目 | `openCustomDialog` 居中 M3 对话框（HEADLINE_SMALL「Log」+ BODY_SMALL maxHeight400 + 蓝色圆角确定） | ✓ 已上机验 |

## E. WebView 细节（SourceLoginWebView）— 主动排查新增

> 上游：`SourceLoginSheets.kt:306-383`；本地：`SourceLoginSheet.ets:685-695` + `BookSourceLoginCoordinator.prepare():57-79`
> 本地 web 态仅 `.javaScriptAccess(true).domStorageAccess(true)` + `.onPageEnd(cookie检查)`，其余属性缺失。

| 属性 | 上游（行号） | 本地（行号） | 结论 |
| --- | --- | --- | --- |
| JS 启用 | `:325` javaScriptEnabled=true | `:686` javaScriptAccess(true) | ✓ |
| DOM storage | `:321` domStorageEnabled=true | `:686` domStorageAccess(true) | ✓ |
| **自定义 UA** | `:327` `state.headers[UA_NAME]` → userAgentString | 无（`:685` Web 只传 src；coordinator prepare 不产 headers） | ⚠ **真差距**：UA 影响站点返回移动端/PC 页面，可感知 |
| **请求 headers** | `:365` `loadUrl(it, state.headers)`（headers 来自 `ViewModel:140-147 getHeaderMap(userAgent,true)`，含源 header + UA） | 无 header 注入 | ⚠ **真差距**：部分站点需特定 header 才正常加载 |
| 混合内容 | `:320` MIXED_CONTENT_ALWAYS_ALLOW | 无 `.mixedMode(...)`，默认 `MixedMode.None`（SDK `web.d.ts:716/:5893`：不允许安全源加载不安全内容） | ⚠ 真差距（复查定性）：有 `.mixedMode(MixedMode.All)`（`web.d.ts:5902` 可对齐）→ 此前 ❓ 消除 |
| 宽视口/概览 | `:322-323` useWideViewPort + loadWithOverviewMode | 无 | ⚠* 轻微：影响桌面页在手机上的缩放显示 |
| 缩放控件 | `:324-326` builtInZoomControls=true, displayZoomControls=false（可手势缩放、不显按钮） | 无 | ⚠* 轻微 |
| **SSL 错误** | `:354-358` onReceivedSslError → handler.proceed()（自签证书也继续） | 无 onSslErrorEvent 处理 | ⚠ **真差距**：自签证书登录页可能打不开 |
| 外部 URL | `:338-352` shouldOverrideUrlLoading：非 http/https → onOpenExternalUrl | `:180` 仅按钮 action 外部 URL 交 Index；Web 内 onUrlLoadIntercept 未设 | ⚠* 轻微：Web 内点非 http 链接无外部跳转 |
| 加载进度条 | `:370-377` LinearProgressIndicator，webProgress 0..99 时顶部显示 | 无 | ⚠ **真差距**：web 态无加载进度视觉反馈 |
| 页面开始回调 | `:330-332` onPageStarted → WebPageStarted(intent) | 无 | ⚠*（仅影响进度条驱动） |
| checkingCookie 重载 | `:378-382` checkingCookie 时重新 loadUrl 带 headers | 无（`:688-695` 只在 onPageEnd 检查一次 cookie） | ⚠* 轻微 |
| 高度下限 | `:293` heightIn(min=520dp) | `:687` height(520) | ✓ |

---

## 登录页结论

- **主动排查新增（E 区 WebView 细节）**：web 态是此前表格完全没覆盖的分区。查实 3 项真差距（自定义 UA、请求 headers、SSL 错误 proceed、加载进度条——其中前四列为真差距）、3 项轻微（宽视口/缩放控件/外部URL/checkingCookie 重载）、混合内容已据 web.d.ts:716 定性为真差距（可修），无遗留待确认。
- 新增差距合计：web headers/UA（真）、SSL proceed（真）、进度条（真）；这些影响 web 登录页能否正常打开与视觉反馈，属于"用户可感知"。
- **新发现K（web 态手势未禁）**仍是差距，影响：web 登录页下拉可能被误关，上游明确禁止。修法需查 ArkUI bindSheet 是否有手势禁用选项（若无则属平台限制，需标注）。
- 其余全部对齐或已证伪旧差距（登录头恒空、双 sheet 叠加限制已用互斥近似）。

---

## 属性层收敛结论（第 2 次排查无新遗留项）

> 排查范围（用户约束）：**仅属性层**——modifier 链 / color / style / 文案 / 无障碍 label / 动画参数 / 状态分支 / 禁用态 / 文本溢出处理。功能层（导入导出流程、校验流程等成体系模块）不在本次收敛范围内，已另行登记。

- 第 1 次排查：把四表残留的 4 个 ❓ 待确认项全部回源码定性（编辑页 tab 指示条据 `TabRow.kt:463/1059` 定为 ⚠*；列表页未选字重据 `Typography.kt:119` 定为 ✓；调试页 chip 字重据 `Typography.kt:117/119` 定为「非 Medium」；登录页混合内容据 SDK `web.d.ts:716/:5893` 定为 ⚠ 真差距可修）。定性过程中无新增遗留项。
- 第 2 次排查（横向属性扫描）：
  - 禁用态/按压态：上游仅 `BookSourceDebugScreen.kt:188` 输入框 `enabled=status!=Loading`，本地 `BookSourceDebugPage.ets:448` `.enabled(this.status !== 'Loading')` 已对齐（✓）；无新遗留项。
  - 文本溢出/行数：上游 `maxLines`/`TextOverflow.Ellipsis`/`basicMarquee` 共 16 处，逐项核对编辑页选项卡（`:452-456` ✓）、字段卡（`:423-426` ✓）、列表行标题（✓）、调试日志正文（✓）均已对齐；无新遗留项。
- **结论：属性层连续两次排查未发现新的遗留项，达到收敛标准。** 表中已登记的 ⚠/⚠*/🚫 项为既有的、带双边行号的结论，不属于"新发现"。

---

## 项目变动后重排查（2026-11-23，外观体系批2-7）

> 背景：本地仓 HEAD 由 `5fe9b27` 前进到 `7237b49`，新增「外观体系批2-7」六个提交。
> 上游仓 HEAD 仍 `bba5c64`（基准未变）。
> 用 `git diff 5fe9b27..HEAD -- <书源六文件>` 取得权威变动清单（落盘 `appearance_diff.txt`，220 行）。
> **变动性质**：这批提交对书源四页只做了一类视觉改动——把各 `bindSheet` 的 `backgroundColor:`
> 对象参数从写死深色/条件表达式统一改成 `themeColorSurfaceTertiary`（= `colors.surfaceContainer`，
> 见 `ThemePalette.ets:1175`）；另删掉列表页选择底栏阴影；编辑页/调试页给 bindSheet 新增该参数行。
> **内容区链式 `.backgroundColor(...)` 一律未动**——见下方各表的新遗留项。


### 登录页变动影响（已回源码核实）

| 属性 | 变动前 | 变动后（当前源码） | 结论 |
| --- | --- | --- | --- |
| 三个 sheet 容器 | 原 `:937/:961/:979` 条件表达式 `themePureBlack?'#17181E':surfaceElevated` | 均改 `themeColorSurfaceTertiary`(=surfaceContainer)，当前 `:938/:962/:980` | ✓ 已随令牌（正向） |
| 三个 sheet **内容区**底色 | `:723/:772/:827` `themePureBlack?'#17181E':surfaceElevated`(=surfaceContainerHigh) | **仍为旧值**（本次未动） | ⚠* 轻微：容器 surfaceContainer 与内容 surfaceContainerHigh 差一个色阶；上游 `AppModalBottomSheet.kt:62/:100` 容器=surfaceContainer、`:108-119` 内容无独立底色，严格对齐应统一 surfaceContainer。用户可感知度低于浅色主题下的写死深色 |
| 表单控件底 | `:534` `.backgroundColor(themeColorSurfaceTertiary)`（外观提交前已是） | 未变 | ✓ |

> 结论：登录页新发现 K（web 态下拉可关）、E 区 WebView 四项真差距（UA/headers/SSL/进度条）
> 本次外观变动**均未触及**，维持原结论。变动只影响色阶一致性（轻微）。

### 变动后重排查收敛结论（第 2 次无新遗留项）

> 本轮针对项目变动（HEAD 5fe9b27→7237b49，外观体系批2-7）完整重排。
> 权威依据：`git diff 5fe9b27..HEAD -- <书源六文件>`（落盘 `appearance_diff.txt`）+ 逐条回源码核实行号。

- 第 1 次（变动清单核对）：外观提交对书源四页只改 bindSheet 的 `backgroundColor:` 参数（写死/条件色 →
  `themeColorSurfaceTertiary`）+ 删选择底栏阴影 + debug/edit 新增该参数行；内容区链式 `.backgroundColor()` 一律未动。
  逐项核对后确认：既存差距（折叠/耗时色/chip miuix/类型卡标题/web headers 等）**全部未被动到**，维持原结论；
  变动引入一项新遗留项——**容器已改 surfaceContainer、内容区仍铺旧底色（surfaceContainerHigh/写死深色）的色阶割裂**
  （列表页新发现J 归属修正 + `:1586`、登录页 `:723/:772/:827`，调试页/编辑页无此问题因内容区未铺满底色）。
- 第 2 次（横向 token 影响扫描）：`git diff --stat` 确认字体/图标/间距 token 文件
  （`TypographyTokens.ets`/`AppGlyph.ets`/`UiTokens.ets`）**未变** → 表格中所有字号/图标名/间距常量结论不受影响；
  `ThemePalette.ets` 仅新增色位，表格依赖的四个映射（TextSecondary=onSurfaceVariant、TextTertiary=outline、
  SurfaceTertiary=surfaceContainer、SurfaceElevated=surfaceContainerHigh）**均未重新映射** → 所有颜色结论成立。无新遗留项。
- **结论：项目变动后连续两次排查，除上述色阶割裂（已登记）外无新遗留项，重新达到属性层收敛标准。**
  全部差距仍按 m12213「只排查不修改」未改任何代码。
