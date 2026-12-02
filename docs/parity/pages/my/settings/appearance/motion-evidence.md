# 动效（Motion）全链路取证材料清单

> 性质：只做取证。只报文件路径、行数、grep 命中数与命中行、字段名与类型、函数签名、参数默认值、枚举值、字符串资源原文、git 输出、脚本输出、SDK 声明文件原文与行号。查不到写「未查到」并写明命令与输出。全程未对两个仓库做任何写操作。
> 本地仓库：N:\HarmonyProjects\legado-with-md3-harmonyos；上游仓库：N:\HarmonyProjects\legado-with-MD3；SDK：D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/。
> 全文 `文件:行` 锚点数量：514（自查命令 `grep -oE '[A-Za-z_/.\-]+\.(ets|kt|ts|d\.ts):[0-9]+' 产出文件 | wc -l` 现取 514，≥250）。
> **判定词自查**：自查命令 `grep -n <判定词交替正则> 产出文件`，命中 2 处，均为原文引用：①第 17 行是 `git log --oneline -5` 输出的 commit message 原文（第 0 步基线原样记录，词来自提交信息）；②第 444 行是 `components/UiTokens.ets` 源码注释原文（第 4 项「其他桶」逐条清单引用）。除此之外全文零命中。
> **取证窗口声明**：取证期间本地仓库被并发会话持续修改。`git rev-parse HEAD` 从 `5400e454c28f7abd8f4768c43075fbb025b0fe72`（`5400e45`）漂移到 `19dbf51d201de97137ea44b2e37067a9e962aad5`（`19dbf51`）；`git status --short | wc -l` 从 68 变为 21。各节数字锚定各自采集时刻快照，节内自洽；节间微小差异（带数字 `duration:` 76→77、动效 inline 50→51、`clickEffect` 6→7）源于此漂移，均按任务要求以各自复算为准。

## 第 0 步：开工基线与关键词复算

### 0.1 基线

本地 `git log --oneline -5`（开工快照，HEAD `5400e45`）：
```
5400e45 chore(github): 加文档体检 CI 与 issue 模板
91dad2c docs(readme): 删掉注意事项里的范围与未排期说明，细节归文档
5f9db2a docs(readme): 删掉「上游 README 之外」整节，限制说明并入注意事项
19bc35f docs(parity): 155 条未接项按卡点重新分类，附本轮上机验证证据
1525440 docs(legal): 修正权限与网络请求的失实陈述，补第三方署名与许可文本
```
本地 `git rev-parse HEAD`（开工） = `5400e454c28f7abd8f4768c43075fbb025b0fe72`；`git status --short | wc -l`（开工） = **68**。
上游 `git log --oneline -5`：
```
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
```
上游 `git rev-parse HEAD` = `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`；`git status --short | wc -l` = **0**（空）。

### 开工时工作区非空项（本地，68 行原样记录）

```
 M docs/ARCHITECTURE.md
 M docs/FEATURES.md
 M docs/GLOSSARY.md
 M docs/KNOWN-ISSUES.md
 M docs/VALIDATION.md
 M docs/parity/TXT-READER.md
 M entry/src/main/ets/components/BookCard.ets
 M entry/src/main/ets/components/BookCover.ets
 M entry/src/main/ets/components/BookGroupCard.ets
 M entry/src/main/ets/components/ReadAloudGlassWidgets.ets
 M entry/src/main/ets/components/ReadRecordHeatmap.ets
 M entry/src/main/ets/components/ThemeSelectors.ets
 M entry/src/main/ets/components/UiTokens.ets
 M entry/src/main/ets/components/settings/UiAction.ets
 M entry/src/main/ets/components/settings/UiChoice.ets
 M entry/src/main/ets/components/settings/UiColorModeRow.ets
 M entry/src/main/ets/components/settings/UiColorSheet.ets
 M entry/src/main/ets/components/settings/UiDropdown.ets
 M entry/src/main/ets/components/settings/UiInput.ets
 M entry/src/main/ets/components/settings/UiSection.ets
 M entry/src/main/ets/components/settings/UiSlider.ets
 M entry/src/main/ets/components/settings/UiSwitch.ets
 M entry/src/main/ets/pages/AppBackupSettingsPage.ets
 M entry/src/main/ets/pages/AppCoverSettingsPage.ets
 M entry/src/main/ets/pages/AppLabSettingsPage.ets
 M entry/src/main/ets/pages/AppPrivacySettingsPage.ets
 M entry/src/main/ets/pages/AppReadAloudSettingsPage.ets
 M entry/src/main/ets/pages/AppTranslationSettingsPage.ets
 M entry/src/main/ets/pages/BookInfoEditPage.ets
 M entry/src/main/ets/pages/BookInfoPage.ets
 M entry/src/main/ets/pages/BookSourceDebugPage.ets
 M entry/src/main/ets/pages/BookSourceEditPage.ets
 M entry/src/main/ets/pages/BookshelfManagePage.ets
 M entry/src/main/ets/pages/BookshelfPage.ets
 M entry/src/main/ets/pages/CatalogPage.ets
 M entry/src/main/ets/pages/ChangeSourceSheet.ets
 M entry/src/main/ets/pages/CustomThemePage.ets
 M entry/src/main/ets/pages/DiscoverPage.ets
 M entry/src/main/ets/pages/FileManagerPage.ets
 M entry/src/main/ets/pages/HomePage.ets
 M entry/src/main/ets/pages/Index.ets
 M entry/src/main/ets/pages/LocalBookImportPage.ets
 M entry/src/main/ets/pages/OnboardingPage.ets
 M entry/src/main/ets/pages/OpenSourceLicensePage.ets
 M entry/src/main/ets/pages/OtherSettingsPage.ets
 M entry/src/main/ets/pages/PrivacyNoticePage.ets
 M entry/src/main/ets/pages/ProfilePage.ets
 M entry/src/main/ets/pages/ProfileSubPages.ets
 M entry/src/main/ets/pages/ReadAloudConfigPanel.ets
 M entry/src/main/ets/pages/ReadAloudEnginePage.ets
 M entry/src/main/ets/pages/ReadAloudPlayerPage.ets
 M entry/src/main/ets/pages/ReadRecordOverviewPage.ets
 M entry/src/main/ets/pages/ReaderAloudSettingsPage.ets
 M entry/src/main/ets/pages/ReaderBookmarkEditor.ets
 M entry/src/main/ets/pages/ReaderHighlightRuleSheet.ets
 M entry/src/main/ets/pages/ReaderMarkingEditor.ets
 M entry/src/main/ets/pages/ReaderPage.ets
 M entry/src/main/ets/pages/ReaderSearchPage.ets
 M entry/src/main/ets/pages/ReaderSettingsPage.ets
 M entry/src/main/ets/pages/ReaderTextProcessingSheet.ets
 M entry/src/main/ets/pages/SearchPage.ets
 M entry/src/main/ets/pages/SourceLoginPage.ets
 M entry/src/main/ets/pages/SubscriptionPage.ets
 M entry/src/main/ets/pages/SubscriptionSubPages.ets
 M entry/src/main/ets/pages/ThemeManagePage.ets
 M entry/src/main/ets/pages/ThemeSettingsPage.ets
 M entry/src/main/ets/pages/TxtTocRulePreviewPage.ets
?? entry/src/main/ets/components/typography/
```

### 0.2 关键词复算（本地 ets 目录分母）

#### A) 本地 `duration:` 三桶分类

`grep -rn 'duration: *[0-9]' --include=*.ets . | wc -l` = 76（开工快照）；`grep -rnE 'duration: *[A-Za-z_]' --include=*.ets . | wc -l` = 8；两者合计 84。
| 桶 | 行数 | 按值分布 |
| --- | --- | --- |
| LongPressGesture 阈值 | 25 | 500×24、600×1 |
| 动效 inline | 50 | 220×34、300×8、180×2、200×2、160×1、280×1、320×1、400×1 |
| 其他 | 1 | 注释文本 1 |
三桶合计 25+50+1=76，等于带数字 `duration:` 总命中数。逐条清单见第 4 项。

#### B) 本地曲线面

`grep -rn 'curves.springMotion(' --include=*.ets . | wc -l` = 30（参照 31，差 1，源于工作区漂移）。其他工厂 `interpolatingSpring`/`responsiveSpringMotion`/`springCurve`/`cubicBezierCurve`/`stepsCurve` 全 0。组合分布：`springMotion(0.35, 0.86)`×22、`(0.35, 0.9)`×5、`(0.3, 0.85)`×2、`(0.3, 0.9)`×1。`Curve.EaseInOut` 23/`EaseOut` 4（后复算 5）/`FastOutSlowIn` 3/`Friction` 1；其余 0。

#### C) 本地转场与动画 API 计数

| API | 复算 | 参照 | API | 复算 | 参照 |
| --- | --- | --- | --- | --- | --- |
| animateTo( | 28 | 37 | .transition( | 46 | 46 |
| .animation( | 55 | 55 | TransitionEffect. | 48 | — |
| createAnimator | 10 | 15 | AnimateParam | 0 | 0 |
| @AnimatableExtend | 0 | 0 | keyframeAnimateTo | 0 | 0 |
| animateToImmediately | 0 | 0 | sharedTransition | 0 | 0 |
| geometryTransition | 1 | 1 | clickEffect | 6（后 7） | 6 |
| stateStyles | 3 | 3 | edgeEffect(EdgeEffect.Spring | 55 | 55 |
`TransitionEffect.OPACITY` 41 / `translate` 3 / `scale` 2 / `asymmetric` 2 / `move`/`rotate`/`ident`/`SLIDE` 全 0；`ls pages/*.ets | wc -l` = 49。

#### D) 本地动效令牌层

`wc -l components/UiTokens.ets` = **65**（参照 83，少 18 行）。`grep -rn 'DURATION_FADE' --include=*.ets .` 唯一命中 `components/UiTokens.ets:59`；`DURATION_PAGE_SWITCH` 唯一命中 `components/UiTokens.ets:61`（参照 :77/:79）。`MotionTokens`/`motionScheme`/`MotionScheme`/`MotionSpec`/`motionDuration` 各 0 命中。UiTokens import 方 10 个（参照 12）。

#### E) 上游动效体系

上游：`grep -rn 'tween(' --include=*.kt . | wc -l` = **154**；`spring(` = **16**；`MotionScheme` 6 行。`ui/animation/` 仅 `DampedDragAnimation.kt`(142 行) 与 `InteractiveHighlight.kt`(112 行)，共 254 行。`durationMillis = ` 值分布：变量形式 24、200×10、300×8、250×3、520/400/1200×2、其余各 1。`grep -rn 'tween([0-9]' --include=*.kt . | wc -l` = 52。

#### F) 上游转场 API 计数

| API | 复算 | 参照 |
| --- | --- | --- |
| AnimatedContent( | 32 | 72 |
| Crossfade( | 6 | 13 |
| slideIn | 46 | 46 |
| slideOut | 42 | 42 |
| fadeIn | 134 | 134 |
| fadeOut | 124 | 124 |
| sharedElement | 0 | 0 |
| animateContentSize | 39 | 39 |
| animateFloatAsState | 63 | 63 |
| Animatable( | 21 | 21 |
| withFrameNanos | 15 | — |
| LaunchedEffect( | 416 | — |
差异：`AnimatedContent(` 32 vs 72、`Crossfade(` 6 vs 13，源于源码状态与参照抓取时不同。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -5 && git rev-parse HEAD && git status --short | wc -l   # 68
cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -5 && git rev-parse HEAD && git status --short | wc -l   # 0
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'duration: *[0-9]' --include=*.ets . | wc -l   # 76
grep -rnE 'duration: *[A-Za-z_]' --include=*.ets . | wc -l   # 8
grep -rn 'curves.springMotion(' --include=*.ets . | wc -l   # 30
grep -rn 'DURATION_FADE' --include=*.ets .   # components/UiTokens.ets:59 唯一命中
grep -rn 'DURATION_PAGE_SWITCH' --include=*.ets .   # components/UiTokens.ets:61 唯一命中
```

## 第 1 项：上游的动效体系到底是什么

### 1.1 `MotionScheme.expressive()` 挂载点与管辖范围

`grep -rn 'MotionScheme' --include=*.kt .`（上游 `app/src/main/java/io/legado/app`）逐条：
```
./ui/theme/ThemeComponents.kt:9:import androidx.compose.material3.MotionScheme
./ui/theme/ThemeComponents.kt:282:        motionScheme = MotionScheme.expressive(),
./ui/widget/components/menuItem/RoundDropdownMenu.kt:17:import androidx.compose.material3.MotionScheme
./ui/widget/components/menuItem/RoundDropdownMenu.kt:99:                    motionScheme = MotionScheme.expressive(),
./ui/widget/components/menuItem/RoundDropdownMenu.kt:178:                    motionScheme = MotionScheme.expressive(),
./ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:17:import androidx.compose.material3.MotionScheme
./ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:142:                motionScheme = MotionScheme.expressive(),
```
`ui/theme/ThemeComponents.kt:279-284` 的 `MaterialExpressiveTheme(...)` 完整实参列表原文（四个参数）：
```kotlin
    MaterialExpressiveTheme(
        colorScheme = colorScheme,
        typography = materialTypography,
        motionScheme = MotionScheme.expressive(),
        shapes = Shapes()
    ) {
```
该函数定义为 `fun MaterialThemeWrapper(`（`ui/theme/ThemeComponents.kt:247`，`@Composable` 在 :246）；调用点 `ui/theme/AppTheme.kt:56`、`:182`（`grep -rn 'MaterialThemeWrapper' --include=*.kt .` 共 3 行，:247 为定义）。
`ui/widget/components/menuItem/RoundDropdownMenu.kt:96-101` 与 `:175-180` 两处（原文一致）：
```kotlin
                MaterialExpressiveTheme(
                    colorScheme = colorScheme,
                    typography = Typography(),
                    motionScheme = MotionScheme.expressive(),
                    shapes = Shapes()
                ) {
```
`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:139-144`：
```kotlin
            MaterialExpressiveTheme(
                colorScheme = colorScheme,
                typography = Typography(),
                motionScheme = MotionScheme.expressive(),
                shapes = Shapes()
            ) {
```

### 1.2 `expressive()` / `standard()` 的 spec 具体数值

`find ~/.gradle/caches -name 'material3*' -maxdepth 10 2>/dev/null | head -20` 输出空；`find ~/.gradle/caches -path '*material3*' -name '*.aar' 2>/dev/null | head -20` 输出空；`ls -d ~/.gradle/caches` 输出 `ls: cannot access '/c/Users/Frigirea/.gradle/caches': No such file or directory`。
**未查到 M3 源码。** 依赖版本行：`gradle/libs.versions.toml:57` = `material3 = "1.5.0-beta01"`；`:131` = `androidx-compose-material3 = { group = "androidx.compose.material3", name = "material3", version.ref = "material3" }`。依赖版本是 `1.5.0-beta01`。

### 1.3 四处 `MotionScheme` 用法逐处

四处均为 `motionScheme = MotionScheme.expressive()`，挂到 `MaterialExpressiveTheme` 的 `motionScheme` 实参：
`ui/theme/ThemeComponents.kt:282`（原文见 1.1）、`ui/widget/components/menuItem/RoundDropdownMenu.kt:99`（:96-101）、`:178`（:175-180）、`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:142`（:139-144）。四处均未取 `defaultSpatialSpec()` 等成员。

### 1.4 自定义 `MotionScheme` 实例

`grep -rn 'MotionScheme(' --include=*.kt . | wc -l` = **0**（输出 `0`）；`grep -rn 'object : MotionScheme' --include=*.kt . | wc -l` = **0**（输出 `0`）。

### 1.5 动效令牌常量层

`grep -rniE '(DURATION|ANIM|MOTION|EASING|SPEC)_[A-Z_]+ *= *[0-9]+' --include=*.kt .` 命中 9 处：
```
./feature/reader/core/gesture/PullBookmarkGesture.kt:19:    const val RETURN_DURATION_MILLIS = 180
./feature/reader/core/transition/ReaderPageTurnSpeed.kt:41:        const val BASE_DURATION_MILLIS = 360
./ui/book/read/SelectionMenuMotion.kt:23:    private const val FADE_IN_DURATION_MILLIS = 360
./ui/book/read/SelectionMenuMotion.kt:26:    private const val SCALE_IN_DURATION_MILLIS = 400
./ui/book/read/SelectionMenuMotion.kt:34:    const val EXIT_DURATION_MILLIS = 320
./ui/book/read/SelectionMenuMotion.kt:36:    private const val SCALE_OUT_DURATION_MILLIS = 280
./ui/main/ModalOverlaySceneStrategy.kt:37:internal const val NAV_SLIDE_DURATION_MILLIS = 480
./ui/main/ModalOverlaySceneStrategy.kt:38:internal const val NAV_FADE_DURATION_MILLIS = 360
./ui/widget/image/PhotoView.kt:47:    var MAX_ANIM_FROM_WAITE = 500
```
`NAV_SLIDE_DURATION_MILLIS = 480`（`ui/main/ModalOverlaySceneStrategy.kt:37`）引用 10 处：`ui/main/ListDetailSceneStrategy.kt:282`、`:291`、`:360`、`:364`；`ui/main/MainActivity.kt:811`、`:823`、`:842`、`:850`、`:862`；`ui/main/ModalOverlaySceneStrategy.kt:145`。
`NAV_FADE_DURATION_MILLIS = 360`（`ui/main/ModalOverlaySceneStrategy.kt:38`）引用 7 处：`ui/main/ListDetailSceneStrategy.kt:352`、`:353`；`ui/main/MainActivity.kt:817`、`:829`、`:856`、`:865`；`ui/main/ModalOverlaySceneStrategy.kt:151`。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
grep -rn 'MotionScheme' --include=*.kt .   # 6 行
grep -rn 'MaterialThemeWrapper' --include=*.kt .   # AppTheme.kt:56/:182, ThemeComponents.kt:247
sed -n '279,284p' ui/theme/ThemeComponents.kt
grep -rn 'MotionScheme(' --include=*.kt . | wc -l   # 0
grep -rn 'object : MotionScheme' --include=*.kt . | wc -l   # 0
grep -rniE '(DURATION|ANIM|MOTION|EASING|SPEC)_[A-Z_]+ *= *[0-9]+' --include=*.kt . | wc -l   # 9
grep -n 'material3' gradle/libs.versions.toml
```

## 第 2 项：上游 154 处 `tween(` 与 16 处 `spring(` 的调用面分解

### 2.1 `tween(` 值分布

`grep -rho 'tween([^)]*)' --include=*.kt . | sort | uniq -c | sort -rn | head -40` 输出（原样）：
```
     16 tween(300)
      8 tween(duration, easing = easing)
      7 tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing)
      7 tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing)
      7 tween(600)
      7 tween(180)
      6 tween(durationMillis = 300, easing = FastOutSlowInEasing)
      5 tween(durationMillis = 200)
      4 tween(durationMillis = ThumbFormDurationMillis)
      4 tween(durationMillis = 200, easing = FastOutSlowInEasing)
      4 tween(140)
      3 tween(durationMillis = 250)
      3 tween(NAV_FADE_DURATION_MILLIS)
      3 tween(CANDIDATE_FADE_IN_MS)
      3 tween(400)
      3 tween(220)
      2 tween(easing = FastOutSlowInEasing)
      2 tween(durationMillis = ThumbHideFadeMillis)
      2 tween(durationMillis = 1200, easing = LinearEasing)
      2 tween(delayMillis = index * 40)
      2 tween(NAV_SLIDE_DURATION_MILLIS)
      2 tween(80)
      2 tween(400, easing = FastOutSlowInEasing)
      2 tween(320, easing = FastOutSlowInEasing)
      2 tween(320)
      2 tween(240)
      2 tween(150)
      1 tween(result.request.crossfadeMillis)
      1 tween(inputDate, today)
      1 tween(easing = LinearOutSlowInEasing)
      1 tween(durationMillis, easing = settleEasing)
      1 tween(durationMillis = durationMillis, easing = LinearEasing)
      1 tween(durationMillis = duration, easing = LinearEasing)
      1 tween(durationMillis = NAV_FADE_DURATION_MILLIS)
      1 tween(durationMillis = 900, easing = LinearEasing)
      1 tween(durationMillis = 520, easing = FastOutSlowInEasing)
      1 tween(durationMillis = 400)
      1 tween(durationMillis = 360)
      1 tween(durationMillis = 320, delayMillis = index * 20)
      1 tween(durationMillis = 2_500)
```
值分布表：
| durationMillis 值 | 次数 | 出现在哪些文件（最多 5 个） |
| --- | --- | --- |
| 300（`tween(300)`） | 16 | ui/main/bookshelf/BookshelfScreen.kt、ui/theme/FadingEdge.kt 等 |
| 600 | 7 | ui/book/read/TextActionSelectionMenu.kt 等 |
| 180 | 7 | ui/main/ListDetailSceneStrategy.kt 等 |
| 200（位置+named） | 10 | ui/book/read/ReadBookRouteScreen.kt 等 |
| 520 / 400 / 1200 | 各 2 | feature/reader/ReaderCanvasSurface.kt:2968 等 |
| 250 | 3 | — |
| 320 / 240 / 220 / 150 / 140 / 80 / 20 / 2 / 1800 / 2600 / 900 / 700 / 360 | 见原始输出 | — |
| 未显式给时长（变量 / 常量 / 仅 easing / 默认 `tween()`） | 38 | ui/main/bookshelf/BookshelfScreen.kt:945、ui/main/MainActivity.kt:876、ui/main/ModalOverlaySceneStrategy.kt:145、ui/main/ListDetailSceneStrategy.kt 等 |

`grep -rn 'tween([0-9]' --include=*.kt . | wc -l` = 52（位置参数为数字字面量）。

### 2.2 按文件分布（≥5 命中文件逐条）

`grep -rc 'tween(' --include=*.kt . | grep -v ':0$' | sort -t: -k2 -rn` 计数：ModalOverlaySceneStrategy.kt 13、MainActivity.kt 13、BookshelfScreen.kt 9、ReaderCanvasSurface.kt 9、ReadAloudPlayerScreen.kt 7、VerticalFastScroller.kt 6、FadingEdge.kt 6、MainNavGraph.kt 6、ListDetailSceneStrategy.kt 6、TextActionSelectionMenu.kt 6、ReadBookRouteScreen.kt 6（以上 ≥5 全列）；<5 文件（各 1–4 处）：CastFieldStack.kt 4、SelectionMenuMotion.kt 4、ReadAloudCapsule.kt 4、AiChatScreen.kt 4、AnimatedPlayPauseButton.kt 3、AppFloatingActionButton.kt 3、ReadAloudBarCapsule.kt 3、CastSheetCard.kt 3、ExploreScreen.kt 2、BookItem.kt 2、ReaderSharedBounds.kt 2、TocScreen.kt 2、ReadAloudShellHost.kt 2、ReadBookMenuBar.kt 2、BookInfoScreen.kt 2、StringUtils.kt 1、TopBarButton.kt 1、TinySettingItems.kt 1、PrivateDotMatrix.kt 1、PlayerProgressSlider.kt 1、SelectionItemCard.kt 1、VoiceAuditionButton.kt 1、ThemeColorSchemeOverride.kt 1、SkeletonPlaceholders.kt 1、HomepageModuleFeed.kt 1、DictSheet.kt 1、ReadRecordCharts.kt 1、TypographyPage.kt 1、SystemMenuPage.kt 1。

前 4 个高频文件逐条（`| 文件:行 | 原文 |`）：
| 文件:行 | 原文 |
| --- | --- |
| ui/main/ModalOverlaySceneStrategy.kt:145 | tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:151 | tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:179 | tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:182 | launch { animation.opacity.animateTo(0f, tween(NAV_FADE_DURATION_MILLIS)) } |
| ui/main/ModalOverlaySceneStrategy.kt:248 | tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:254 | tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:260 | tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:291 | tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:294 | launch { animation.opacity.animateTo(0f, tween(NAV_FADE_DURATION_MILLIS)) } |
| ui/main/ModalOverlaySceneStrategy.kt:298 | tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:329 | tween(NAV_SLIDE_DURATION_MILLIS, easing = FastOutSlowInEasing) |
| ui/main/ModalOverlaySceneStrategy.kt:332 | launch { opacity.animateTo(1f, tween(NAV_FADE_DURATION_MILLIS)) } |
| ui/main/ModalOverlaySceneStrategy.kt:336 | tween(NAV_FADE_DURATION_MILLIS, easing = LinearOutSlowInEasing) |
| ui/main/MainActivity.kt:810 | animationSpec = tween( |
| ui/main/MainActivity.kt:816 | animationSpec = tween( |
| ui/main/MainActivity.kt:822 | animationSpec = tween( |
| ui/main/MainActivity.kt:828 | animationSpec = tween( |
| ui/main/MainActivity.kt:841 | animationSpec = tween( |
| ui/main/MainActivity.kt:849 | animationSpec = tween( |
| ui/main/MainActivity.kt:855 | animationSpec = tween( |
| ui/main/MainActivity.kt:861 | animationSpec = tween( |
| ui/main/MainActivity.kt:865 | ) + fadeOut(animationSpec = tween(durationMillis = NAV_FADE_DURATION_MILLIS))) |
| ui/main/MainActivity.kt:871 | animationSpec = tween(easing = FastOutSlowInEasing), |
| ui/main/MainActivity.kt:873 | ) + fadeIn(animationSpec = tween(easing = LinearOutSlowInEasing))) togetherWith (scaleOut( |
| ui/main/MainActivity.kt:875 | animationSpec = tween(easing = FastOutSlowInEasing) |
| ui/main/MainActivity.kt:876 | ) + fadeOut(animationSpec = tween())) |
| ui/main/bookshelf/BookshelfScreen.kt:945 | (fadeIn(animationSpec = tween(duration, easing = easing)) + |
| ui/main/bookshelf/BookshelfScreen.kt:948 | animationSpec = tween(duration, easing = easing) |
| ui/main/bookshelf/BookshelfScreen.kt:950 | .togetherWith(fadeOut(animationSpec = tween(duration, easing = easing)) + |
| ui/main/bookshelf/BookshelfScreen.kt:953 | animationSpec = tween(duration, easing = easing) |
| ui/main/bookshelf/BookshelfScreen.kt:957 | (fadeIn(animationSpec = tween(duration, easing = easing)) + |
| ui/main/bookshelf/BookshelfScreen.kt:960 | animationSpec = tween(duration, easing = easing) |
| ui/main/bookshelf/BookshelfScreen.kt:962 | .togetherWith(fadeOut(animationSpec = tween(duration, easing = easing)) + |
| ui/main/bookshelf/BookshelfScreen.kt:965 | animationSpec = tween(duration, easing = easing) |
| ui/main/bookshelf/BookshelfScreen.kt:1116 | animationSpec = tween(220), |
| feature/reader/ReaderCanvasSurface.kt:578 | tween(durationMillis, easing = settleEasing), |
| feature/reader/ReaderCanvasSurface.kt:625 | tween(100, easing = FastOutSlowInEasing), |
| feature/reader/ReaderCanvasSurface.kt:713 | tween(durationMillis = durationMillis, easing = LinearEasing), |
| feature/reader/ReaderCanvasSurface.kt:1411 | 0f, tween(PullBookmarkDefaults.RETURN_DURATION_MILLIS), |
| feature/reader/ReaderCanvasSurface.kt:1736 | animationSpec = tween( |
| feature/reader/ReaderCanvasSurface.kt:1747 | animationSpec = tween( |
| feature/reader/ReaderCanvasSurface.kt:1848 | enter = fadeIn(tween(PullBookmarkDefaults.HINT_FADE_MILLIS)), |
| feature/reader/ReaderCanvasSurface.kt:1849 | exit = fadeOut(tween(0)), |
| feature/reader/ReaderCanvasSurface.kt:2968 | animationSpec = if (animateAppearance) tween(400) else snap(), |

### 2.3 `spring(` 全部 16 处逐条

| 文件:行 | 原文 | dampingRatio / stiffness / visibilityThreshold |
| --- | --- | --- |
| ./core/ui/morph/BookMorphState.kt:247 | animationSpec = spring( |  |
| ./ui/animation/DampedDragAnimation.kt:33 | private val valueAnimationSpec = spring(1f, 1000f, visibilityThreshold) |  |
| ./ui/animation/DampedDragAnimation.kt:34 | private val velocityAnimationSpec = spring(0.5f, 300f, visibilityThreshold * 10f) |  |
| ./ui/animation/DampedDragAnimation.kt:35 | private val pressProgressAnimationSpec = spring(1f, 1000f, 0.001f) |  |
| ./ui/animation/DampedDragAnimation.kt:36 | private val scaleXAnimationSpec = spring(0.6f, 250f, 0.001f) |  |
| ./ui/animation/DampedDragAnimation.kt:37 | private val scaleYAnimationSpec = spring(0.7f, 250f, 0.001f) |  |
| ./ui/animation/InteractiveHighlight.kt:30 | private val pressProgressAnimationSpec = spring(0.5f, 300f, 0.001f) |  |
| ./ui/animation/InteractiveHighlight.kt:31 | private val positionAnimationSpec = spring(0.5f, 300f, Offset.VisibilityThreshold) |  |
| ./ui/book/read/ReadBookMenuBar.kt:284 | animationSpec = spring(stiffness = Spring.StiffnessMediumLow), |  |
| ./ui/dict/DictSheet.kt:260 | heightAnimationSpec = spring(), |  |
| ./ui/main/MainScreen.kt:673 | animationSpec = spring( |  |
| ./ui/main/MainScreen.kt:685 | animationSpec = if (readAloudCapsuleShown) snap() else spring( |  |
| ./ui/main/ReaderSharedBounds.kt:101 | spring(dampingRatio = 1f, stiffness = 260f) |  |
| ./ui/widget/components/effect/BgEffectBackground.kt:64 | animationSpec = spring(dampingRatio = 0.9f, stiffness = 35f), |  |
| ./ui/widget/components/FloatingBottomBar.kt:228 | offsetAnimation.animateTo(0f, spring(1f, 300f, 0.5f)) |  |
| ./ui/widget/components/pager/PagerHeight.kt:74 | heightAnimationSpec ?: spring( |  |

### 2.4 按动画语义归类

| 类别 | 条数 | 代表文件 |
| --- | --- | --- |
| 页面/导航转场 | 46 | ui/main/ModalOverlaySceneStrategy.kt、ui/main/MainActivity.kt、ui/main/ListDetailSceneStrategy.kt、ui/main/MainNavGraph.kt |
| 弹层进出 | 10 | ui/widget/components/menuItem/RoundDropdownMenu.kt、ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt、ui/dict/DictSheet.kt |
| 列表项进出 | 11 | ui/main/bookshelf/BookshelfScreen.kt、ui/main/bookshelf/BookItem.kt |
| 状态切换 | 45 | ui/theme/FadingEdge.kt、ui/widget/components/player/AnimatedPlayPauseButton.kt |
| 手势跟随 | 13 | ui/widget/components/lazylist/VerticalFastScroller.kt、ui/animation/DampedDragAnimation.kt、ui/animation/InteractiveHighlight.kt |
| 其他（阅读器翻页/选区/进度/脉冲） | 45 | feature/reader/ReaderCanvasSurface.kt、ui/book/read/TextActionSelectionMenu.kt |

归类合计 170（154 tween + 16 spring）；单条精确语义无法静态断定的以所在文件归类。

### 2.5 `ui/animation/` 两个工具类

`DampedDragAnimation.kt`（142 行）：`class DampedDragAnimation(`（:20）；公开函数签名：
```
82:    fun press() {
91:    fun release() {
106:    fun updateValue(value: Float) {
117:    fun animateToValue(value: Float) {
131:    private fun updateVelocity() {
```
spring 参数：:33 `spring(1f, 1000f, visibilityThreshold)`、:34 `spring(0.5f, 300f, visibilityThreshold * 10f)`、:35 `spring(1f, 1000f, 0.001f)`、:36 `spring(0.6f, 250f, 0.001f)`、:37 `spring(0.7f, 250f, 0.001f)`。

`InteractiveHighlight.kt`（112 行）：`class InteractiveHighlight(`（:25）；`grep -n 'fun \|spring('` 输出仅 :25 class、:30 `spring(0.5f, 300f, 0.001f)`、:31 `spring(0.5f, 300f, Offset.VisibilityThreshold)`，公开 `fun` 零命中。

### 2.6 一处定义、多处引用的时长常量

`grep -rnE 'private const val [A-Z_]+ *= *[0-9]+' --include=*.kt . | grep -iE 'dur|anim|motion|delay|timeout|slide|fade'` 输出：
```
./ui/book/read/SelectionMenuMotion.kt:23:    private const val FADE_IN_DURATION_MILLIS = 360
./ui/book/read/SelectionMenuMotion.kt:26:    private const val SCALE_IN_DURATION_MILLIS = 400
./ui/book/read/SelectionMenuMotion.kt:36:    private const val SCALE_OUT_DURATION_MILLIS = 280
```
`NAV_SLIDE_DURATION_MILLIS = 480`（ModalOverlaySceneStrategy.kt:37）引用 10 处、`NAV_FADE_DURATION_MILLIS = 360`（:38）引用 7 处，逐条见第 1 项 1.5。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
grep -rho 'tween([^)]*)' --include=*.kt . | sort | uniq -c | sort -rn | head -40
grep -rc 'tween(' --include=*.kt . | grep -v ':0$' | sort -t: -k2 -rn
grep -n 'tween(' ui/main/ModalOverlaySceneStrategy.kt ui/main/MainActivity.kt ui/main/bookshelf/BookshelfScreen.kt feature/reader/ReaderCanvasSurface.kt
grep -rn 'spring(' --include=*.kt .
```

## 第 3 项：本地有没有动效令牌层

### 3.1 `components/UiTokens.ets` 动效段原文

`wc -l components/UiTokens.ets` = **65**（参照 83，少 18 行）。动效段原文（含注释，逐字）：
```
// 物理时长由参数与前次速度决定，也拿不到 interpolate 归一化。
// 所以有 duration 的常量只给「不适用弹簧」的场景——主要是淡入淡出。

/** 淡入淡出时长（全仓 duration: 220 出现 60 次，是绝对主流值，保持不动） */
export const DURATION_FADE: number = 220;
/** 页面切换的缩放过渡时长 */
export const DURATION_PAGE_SWITCH: number = 300;
/** 头部折叠的滚动阈值：向下滚超过这个就折叠 */
export const HEADER_COLLAPSE_THRESHOLD: number = 70;
/** 头部展开的滚动阈值：向上滚低于这个就展开（与上一条之间的区间用于防抖） */
export const HEADER_EXPAND_THRESHOLD: number = 24;
```
（注释位于 `components/UiTokens.ets:55-65`；`export const` 分别在 :59/:61/:63/:65。）

### 3.2 四个常量的「定义点 / 消费点」成对数字

`grep -rn '<键>' --include=*.ets .` 合并输出只有 4 行，各键互不为子串：
```
./components/UiTokens.ets:59:export const DURATION_FADE: number = 220;
./components/UiTokens.ets:61:export const DURATION_PAGE_SWITCH: number = 300;
./components/UiTokens.ets:63:export const HEADER_COLLAPSE_THRESHOLD: number = 70;
./components/UiTokens.ets:65:export const HEADER_EXPAND_THRESHOLD: number = 24;
```
键名：`DURATION_FADE` — 定义点：1 处（`components/UiTokens.ets:59`）；消费点：0 处（全仓唯一命中即定义行，无调用实参、无比较、无 import 使用）。
键名：`DURATION_PAGE_SWITCH` — 定义点：1 处（`components/UiTokens.ets:61`）；消费点：0 处。
键名：`HEADER_COLLAPSE_THRESHOLD` — 定义点：1 处（`components/UiTokens.ets:63`）；消费点：0 处。
键名：`HEADER_EXPAND_THRESHOLD` — 定义点：1 处（`components/UiTokens.ets:65`）；消费点：0 处。

### 3.3 注释里的数字与实测并列

`components/UiTokens.ets:58` 注释写：`全仓 duration: 220 出现 60 次`。
实测：`grep -rn 'duration: 220' --include=*.ets . | wc -l` = **35**（其中 1 行为 :58 注释自身）。两数并列：注释 60 / 实测 35。

### 3.4 `UiTokens` 被谁 import

`grep -rn "from '.*UiTokens'" --include=*.ets .` = **10 个文件**（逐条）：
```
./components/settings/UiAction.ets:2:import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2 } from '../UiTokens';
./components/settings/UiChoice.ets:4:import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2, SPACE_4 } from '../UiTokens';
./components/settings/UiColorSheet.ets:1:import { RADIUS_INNER, SPACE_12, SPACE_16, SPACE_2, SPACE_8 } from '../UiTokens';
./components/settings/UiDropdown.ets:7:import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2, SPACE_4 } from '../UiTokens';
./components/settings/UiInput.ets:6:import { EXPAND_BUTTONS_BOTTOM, EXPAND_BUTTONS_TOP, EXPAND_PADDING_BOTTOM, RADIUS_INNER, ROW_PADDING_H, ROW_PADDING_V, SPACE_2 } from '../UiTokens';
./components/settings/UiSection.ets:3:import { ROW_PADDING_H, SECTION_GAP, SECTION_TITLE_BOTTOM, SECTION_TITLE_TOP } from '../UiTokens';
./components/settings/UiSlider.ets:4:import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2 } from '../UiTokens';
./components/settings/UiSwitch.ets:4:import { ROW_PADDING_H, ROW_PADDING_V, SPACE_2 } from '../UiTokens';
./pages/AppLabSettingsPage.ets:4:import { ROW_PADDING_H, SECTION_TITLE_BOTTOM, SECTION_TITLE_TOP } from '../components/UiTokens';
./pages/BookInfoEditPage.ets:9:import { SPACE_8, SPACE_12, SPACE_16, RADIUS_SHEET } from '../components/UiTokens';
```
对 10 个 import 方逐个 `grep -n 'DURATION_FADE\|DURATION_PAGE_SWITCH'`：全部 0 命中；导入清单只含 ROW_PADDING_*/SPACE_*/RADIUS_*/SECTION_*/EXPAND_* 等间距/圆角令牌，无动效常量。

### 3.5 令牌概念零命中证据链

| 键 | 命令 | 命中数 |
| --- | --- | --- |
| MotionTokens | `grep -rn MotionTokens --include=*.ets . \| wc -l` | 0（零命中） |
| motionScheme | 同上 | 0（零命中） |
| MotionScheme | 同上 | 0（零命中） |
| MotionSpec | 同上 | 0（零命中） |
| motionDuration | 同上 | 0（零命中） |
| EASING_ | 同上 | 0（零命中） |
| DURATION_MS | 同上 | 0（零命中） |

### 3.6 其他可能承担令牌角色的文件

`grep -rln 'export const DURATION\|export const ANIM\|export const MOTION' --include=*.ets .` 命中 `./components/UiTokens.ets`（唯一）。
`ls components/`：`AppGlyph.ets`、`BookCard.ets`、`BookCover.ets`、`BookGroupCard.ets`、`BookSourceStageRuntimeHost.ets`、`CollapsingSettingsHeader.ets`、`CoverTextLayout.ets`、`ProfileUiMetrics.ets`、`PullRefreshIndicator.ets`、`ReadAloudGlassWidgets.ets`、`ReadRecordHeatmap.ets`、`ReaderSheetShell.ets`、`ThemeItemDivider.ets`、`ThemeSelectors.ets`、`TopBar.ets`、`UiMenu.ets`、`UiSwitchControl.ets`、`UiTokens.ets`、`settings`、`typography`。
`ls components/typography/`：`TypographyTokens.ets`（并发会话新建目录中的唯一文件）。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
wc -l components/UiTokens.ets   # 65
sed -n '55,65p' components/UiTokens.ets
grep -rn 'DURATION_FADE\|DURATION_PAGE_SWITCH\|HEADER_COLLAPSE_THRESHOLD\|HEADER_EXPAND_THRESHOLD' --include=*.ets .   # 4 行，均定义行
grep -rn 'duration: 220' --include=*.ets . | wc -l   # 35
grep -rn "from '.*UiTokens'" --include=*.ets .   # 10 个文件
grep -rln 'export const DURATION\|export const ANIM\|export const MOTION' --include=*.ets .   # ./components/UiTokens.ets
```

## 第 4 项：本地动效 `duration:` 的全量盘面（含必须剔除的长按阈值）

### 4.1 三桶明细表

| 桶 | 行数 | 值分布 | 判定依据 |
| --- | --- | --- | --- |
| LongPressGesture 阈值 | 25 | 500×24、600×1 | 同一行出现 `LongPressGesture` |
| 动效 inline | 51 | 400×1、320×1、300×8、280×1、220×34、200×2、180×2、160×2 | 同一行出现 `.animation(` / `.transition(` / `animateTo(` / `createAnimator` |
| 其他 | 1 | 注释文本 1 | 其余 |

三桶合计 25+51+1=77，等于本次采集时刻带数字 `duration:` 总命中数。

### 4.2 LongPressGesture 桶逐条清单（25 条）

| 文件:行 | 值 | 所属手势类型 |
| --- | --- | --- |
| components/BookGroupCard.ets:142 | 500 | gesture |
| pages/BookInfoPage.ets:936 | 500 | 构造体内 |
| pages/BookInfoPage.ets:1323 | 500 | gesture |
| pages/BookshelfManagePage.ets:521 | 500 | 构造体内 |
| pages/BookshelfPage.ets:2456 | 500 | priorityGesture |
| pages/BookshelfPage.ets:2821 | 500 | gesture |
| pages/CatalogPage.ets:906 | 500 | gesture |
| pages/CatalogPage.ets:1016 | 500 | gesture |
| pages/CatalogPage.ets:1074 | 500 | gesture |
| pages/FileManagerPage.ets:252 | 500 | priorityGesture |
| pages/ProfileSubPages.ets:2304 | 500 | priorityGesture |
| pages/ProfileSubPages.ets:5100 | 500 | gesture |
| pages/ProfileSubPages.ets:5141 | 500 | gesture |
| pages/ProfileSubPages.ets:5200 | 500 | gesture |
| pages/ProfileSubPages.ets:5243 | 500 | gesture |
| pages/ProfileSubPages.ets:5303 | 500 | gesture |
| pages/ProfileSubPages.ets:5353 | 500 | gesture |
| pages/ReaderPage.ets:4351 | 500 | gesture |
| pages/ReaderPage.ets:4492 | 500 | gesture |
| pages/ReaderPage.ets:8058 | 600 | 构造体内 |
| pages/ReaderPage.ets:8244 | 500 | gesture |
| pages/ReaderPage.ets:8263 | 500 | gesture |
| pages/ReaderPage.ets:9340 | 500 | parallelGesture |
| pages/ReaderSettingsPage.ets:946 | 500 | gesture |
| pages/ReaderSettingsPage.ets:966 | 500 | gesture |

本桶是 `LongPressGesture({ duration: 500/600 })` 的长按判定阈值（多久算长按），挂在 `gesture`/`priorityGesture`/`parallelGesture` 修饰链上，与动效时长无关。

### 4.3 动效 inline 桶逐条清单（按值从大到小，51 条）

| 文件:行 | 值 | 那一行原文 | 所属调用 |
| --- | --- | --- | --- |
| pages/ReaderPage.ets:5775 | 400 | .animation({ duration: 400, curve: Curve.EaseOut }) | .animation |
| pages/ReaderPage.ets:3125 | 320 | this.getUIContext().animateTo({ duration: 320, curve: Curve.EaseInOut }, () => { | animateTo |
| pages/HomePage.ets:266 | 300 | .animation({ duration: 300, curve: Curve.EaseInOut }) | .animation |
| pages/OnboardingPage.ets:58 | 300 | animateTo({ duration: 300, curve: Curve.EaseInOut }, () => this.page += 1); | animateTo |
| pages/OnboardingPage.ets:81 | 300 | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut })) | .transition |
| pages/OnboardingPage.ets:97 | 300 | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut })) | .transition |
| pages/OnboardingPage.ets:112 | 300 | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut })) | .transition |
| pages/OnboardingPage.ets:139 | 300 | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut })) | .transition |
| pages/OnboardingPage.ets:156 | 300 | .animation({ duration: 300, curve: Curve.EaseInOut }) | .animation |
| pages/ReaderPage.ets:5854 | 300 | .animation({ duration: 300, curve: Curve.EaseOut }) | .animation |
| pages/Index.ets:3483 | 280 | .animation({ duration: 280, curve: Curve.FastOutSlowIn }), | .animation |
| pages/AppBackupSettingsPage.ets:162 | 220 | } }).transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/AppLabSettingsPage.ets:70 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/AppPrivacySettingsPage.ets:239 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/AppTranslationSettingsPage.ets:71 | 220 | }.transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/BookInfoPage.ets:1145 | 220 | .animation({ duration: 220, curve: Curve.EaseInOut }) | .animation |
| pages/Index.ets:3453 | 220 | const fade = TransitionEffect.OPACITY.animation({ duration: 220 }); | .animation |
| pages/Index.ets:3487 | 220 | .animation({ duration: 220, curve: Curve.FastOutSlowIn }) | .animation |
| pages/ProfileSubPages.ets:1442 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/ProfileSubPages.ets:5024 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/ProfileSubPages.ets:5374 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/ReaderSettingsPage.ets:1034 | 220 | animateTo({ duration: 220, curve: Curve.Friction }, () => { | animateTo |
| pages/SearchPage.ets:406 | 220 | }).transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/SubscriptionSubPages.ets:153 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/SubscriptionSubPages.ets:169 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/SubscriptionSubPages.ets:314 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/ThemeSettingsPage.ets:529 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut })) | .transition |
| pages/ThemeSettingsPage.ets:665 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:687 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:696 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:764 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:799 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:801 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:804 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:806 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:817 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:827 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:830 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:857 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:871 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:878 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:885 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:896 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:902 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/ThemeSettingsPage.ets:909 | 220 | .transition(TransitionEffect.OPACITY.animation({ duration: 220 })) | .transition |
| pages/CatalogPage.ets:1143 | 200 | .animation({ duration: 200, curve: Curve.EaseInOut }) | .animation |
| pages/ReaderSettingsPage.ets:4497 | 200 | .animation({ duration: 200, curve: Curve.EaseOut }) | .animation |
| components/ThemeSelectors.ets:185 | 180 | .animation({ duration: 180, curve: Curve.EaseOut }) | .animation |
| pages/BookshelfPage.ets:2983 | 180 | .animation({ duration: 180, curve: Curve.EaseInOut }) | .animation |
| components/TopBar.ets:110 | 160 | .animation({ duration: 160, delay: index * 24, curve: Curve.EaseOut }) | .animation |
| pages/BookshelfPage.ets:2946 | 160 | .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.EaseInOut })) | .transition |

### 4.4 按文件汇总（动效 inline，按处数从多到少）

| 文件 | 处数 | 值列表 |
| --- | --- | --- |
| pages/ThemeSettingsPage.ets | 19 | 220、220、220、220、220、220、220、220、220、220、220、220、220、220、220、220、220、220、220 |
| pages/OnboardingPage.ets | 6 | 300、300、300、300、300、300 |
| pages/ReaderPage.ets | 3 | 400、320、300 |
| pages/Index.ets | 3 | 280、220、220 |
| pages/ProfileSubPages.ets | 3 | 220、220、220 |
| pages/SubscriptionSubPages.ets | 3 | 220、220、220 |
| pages/ReaderSettingsPage.ets | 2 | 220、200 |
| pages/BookshelfPage.ets | 2 | 180、160 |
| pages/HomePage.ets | 1 | 300 |
| pages/AppBackupSettingsPage.ets | 1 | 220 |
| pages/AppLabSettingsPage.ets | 1 | 220 |
| pages/AppPrivacySettingsPage.ets | 1 | 220 |
| pages/AppTranslationSettingsPage.ets | 1 | 220 |
| pages/BookInfoPage.ets | 1 | 220 |
| pages/SearchPage.ets | 1 | 220 |
| pages/CatalogPage.ets | 1 | 200 |
| components/ThemeSelectors.ets | 1 | 180 |
| components/TopBar.ets | 1 | 160 |

### 4.5 「其他」桶逐条清单

| 文件:行 | 原文 | 为何不是动效 |
| --- | --- | --- |
| components/UiTokens.ets:58 | /** 淡入淡出时长（全仓 duration: 220 出现 60 次，是绝对主流值，保持不动） */ | 该行是 JSDoc 注释文本，`duration: 220` 出现在注释字符串里，无 API 调用，不是可执行动画参数 |

### 4.6 跟变量的 `duration:` 全量清单（8 条）

| 文件:行 | 原文 | 变量来源（追到定义处） | 是否参与动效 |
| --- | --- | --- | --- |
| data/ReaderHaptics.ets:35 | private static vibrate(duration: number): void { | 函数形参 | 否：振动时长 |
| data/ReaderHaptics.ets:38 | { type: 'time', duration: duration }, | 上一行 vibrate 形参 | 否：振动 API 参数 |
| pages/ProfileSubPages.ets:4373 | private dateHeaderBuilder(dateKey: string, duration: string) { | 函数形参，类型 string | 否：日期字符串，同名不同物 |
| pages/ReaderPage.ets:3729 | duration: duration, | 所在函数形参 | 是：createAnimator 逐帧动画时长 |
| pages/ReaderPage.ets:3773 | duration: ReaderScrollDecay.DURATION_MILLIS, | reader/ReaderCanvasSurface.ets:393 定义 1200 | 是：滚动衰减动画 |
| pages/ReaderPage.ets:3891 | duration: duration, | 所在函数形参 | 是：createAnimator |
| pages/ReaderPage.ets:7564 | private animateCanvasHandleTo(targetStart: number, targetEnd: number, duration: number): void { | 函数形参 | 是：画布手柄动画时长 |
| pages/ReaderPage.ets:7582 | duration: duration, | animateCanvasHandleTo 形参 | 是：createAnimator |

`ReaderScrollDecay.DURATION_MILLIS` 定义：`reader/ReaderCanvasSurface.ets:393`，值 **1200**；类声明 `:389`。引用点：`pages/ReaderPage.ets:3773`（createAnimator duration 实参）、`:3784`（`progress * ReaderScrollDecay.DURATION_MILLIS` 用于 distanceAt）；类内部 `reader/ReaderCanvasSurface.ets:398`、`:405`。

### 4.7 `edgeEffect(EdgeEffect.Spring` 的实际形态

| 形态 | 处数 | 涉及文件 |
| --- | --- | --- |
| `edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })` | 48 | 多数页面（AppAiSettingsPage.ets:50、ProfileSubPages.ets 多处、ReaderSettingsPage.ets 多处等） |
| `edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })` | 5 | BookshelfPage.ets:1442/2631/2848、ReadRecordOverviewPage.ets:174/329、TxtTocRulePreviewPage.ets:355 |
| `edgeEffect(EdgeEffect.Spring)` 不带参数 | 2 | DiscoverPage.ets:273、HomePage.ets:374 |

容器类型：绝大多数挂 `List`（如 AppAiSettingsPage.ets:50、BookshelfPage.ets:1442）；`Grid` 见 ReadRecordOverviewPage.ets:174、:329（行内含 `columnsTemplate`）。

### 4.8 `Refresh(` 组件 vs `PullRefreshIndicator`

- `Refresh(` 组件 2 处：`pages/BookshelfPage.ets:2641`、`pages/HomePage.ets:236`。
- `PullRefreshIndicator`：定义 `components/PullRefreshIndicator.ets:42`（`export struct PullRefreshIndicator`）；使用 2 处 `pages/BookshelfPage.ets:494`、`pages/HomePage.ets:92`（import 在 :21 / :10）。
- 回调体原文：`pages/BookshelfPage.ets:2881` `.onRefreshing(() => { this.handlePullRefresh(); })`、`:2887` `.pullToRefresh(this.canPullRefresh())`；`pages/HomePage.ets:392` `.onRefreshing(() => { this.handlePullToRefresh(); })`；`handlePullRefresh()`（BookshelfPage.ets:478）、`handlePullToRefresh()`（HomePage.ets:68）内调用 `onPullRefresh` 回调。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rnE 'duration: *[0-9]' --include=*.ets . | wc -l   # 77
grep -rnE 'duration: *[A-Za-z_]' --include=*.ets .   # 8 行，见 4.6
grep -rn 'ReaderScrollDecay\|DURATION_MILLIS' --include=*.ets .   # 定义 reader/ReaderCanvasSurface.ets:393 = 1200
grep -rn 'edgeEffect(EdgeEffect.Spring' --include=*.ets .   # 55 行
grep -rn 'Refresh(\|PullRefreshIndicator' --include=*.ets .
```

## 第 5 项：本地曲线面（31 处附近的 `springMotion` 与 4 种 `Curve`）

### 5.1 `springMotion` 全部 30 处按参数组合分组

`grep -rn 'curves.springMotion(' --include=*.ets . | wc -l` = **30**（参照 31，差 1，源于工作区漂移）。按实参字面值分 4 组；无参组单列（命中 0）。

参数组合：`springMotion(0.3, 0.9)` — 次数 1 — 涉及文件:行：`components/PullRefreshIndicator.ets:202`。
参数组合：`springMotion(0.35, 0.9)` — 次数 5 — 涉及文件:行：`components/settings/UiDropdown.ets:84`、`components/settings/UiInput.ets:63`、`components/settings/UiInput.ets:71`、`components/UiSwitchControl.ets:80`、`components/UiSwitchControl.ets:208`。
参数组合：`springMotion(0.35, 0.86)` — 次数 22 — 涉及文件:行：`pages/AppAiSettingsPage.ets:20`、`pages/AppBackupSettingsPage.ets:106`、`pages/AppCoverSettingsPage.ets:306`、`pages/AppDownloadCacheSettingsPage.ets:143`、`pages/AppLabSettingsPage.ets:39`、`pages/AppPrivacySettingsPage.ets:197`、`pages/AppReadAloudSettingsPage.ets:24`、`pages/AppTranslationSettingsPage.ets:30`、`pages/BookshelfPage.ets:2874`、`pages/CustomThemePage.ets:87`、`pages/DiscoverPage.ets:187`、`pages/HomePage.ets:379`、`pages/OpenSourceLicensePage.ets:25`、`pages/OtherSettingsPage.ets:133`、`pages/PrivacyNoticePage.ets:19`、`pages/ProfilePage.ets:89`、`pages/ProfileSubPages.ets:5956`、`pages/ProfileSubPages.ets:6069`、`pages/SearchPage.ets:177`、`pages/SubscriptionPage.ets:74`、`pages/ThemeManagePage.ets:71`、`pages/ThemeSettingsPage.ets:306`。
参数组合：`springMotion(0.3, 0.85)` — 次数 2 — 涉及文件:行：`pages/BookshelfPage.ets:2504`、`pages/Index.ets:3455`。
参数组合：`springMotion()` 无参 — 次数 0 — 命令 `grep -rn "curves\.springMotion()" --include=*.ets .` 输出空、退出码 1。

逐处两实参（response / dampingFraction）即上述组合，30 处逐条已列明文件:行。

### 5.2 `springMotion` 与 `animateTo` 配套关系

`grep -rn "animateTo({ curve: curves\.springMotion(" --include=*.ets . | wc -l` = **25**：25 处 `animateTo` 选项对象内只有 `curve` 字段，未传 `duration`。逐处（均「传 duration 吗：否」）：
```
components/settings/UiInput.ets:71:        this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.9) }, () => {
components/UiSwitchControl.ets:80:    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.9) }, () => {
components/UiSwitchControl.ets:208:    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.9) }, () => {
pages/AppAiSettingsPage.ets:20:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppBackupSettingsPage.ets:106:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppCoverSettingsPage.ets:306:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppDownloadCacheSettingsPage.ets:143:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppLabSettingsPage.ets:39:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppPrivacySettingsPage.ets:197:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppReadAloudSettingsPage.ets:24:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/AppTranslationSettingsPage.ets:30:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/BookshelfPage.ets:2874:              this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/CustomThemePage.ets:87:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/DiscoverPage.ets:187:    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/HomePage.ets:379:            this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/OpenSourceLicensePage.ets:25:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/OtherSettingsPage.ets:133:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/PrivacyNoticePage.ets:19:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/ProfilePage.ets:89:          this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/ProfileSubPages.ets:5956:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/ProfileSubPages.ets:6069:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/SearchPage.ets:177:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/SubscriptionPage.ets:74:    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/ThemeManagePage.ets:71:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
pages/ThemeSettingsPage.ets:306:      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
```
`grep -rn "duration.*springMotion\|springMotion.*duration" --include=*.ets .` 唯一命中：`components/UiTokens.ets:54:// 注意：弹簧曲线（curves.springMotion 等）不能配 duration，`（源码注释原文引用）。

### 5.3 `Curve` 枚举全部使用点（32 行，含 1 注释行）

`grep -rn "Curve\.\(EaseInOut\|EaseOut\|FastOutSlowIn\|Friction\)\b" --include=*.ets . | wc -l` = 32（代码行 31 + 注释行 1）。逐条（文件:行 / 枚举值 / 原文）：
```
components/ThemeSelectors.ets:185 | EaseOut | .animation({ duration: 180, curve: Curve.EaseOut })
components/TopBar.ets:110 | EaseOut | .animation({ duration: 160, delay: index * 24, curve: Curve.EaseOut })
pages/AppLabSettingsPage.ets:70 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/AppPrivacySettingsPage.ets:239 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/AppTranslationSettingsPage.ets:71 | EaseInOut | }.transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/BookInfoPage.ets:1145 | EaseInOut | .animation({ duration: 220, curve: Curve.EaseInOut })
pages/BookshelfPage.ets:2946 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.EaseInOut }))
pages/BookshelfPage.ets:2983 | EaseInOut | .animation({ duration: 180, curve: Curve.EaseInOut })
pages/CatalogPage.ets:1143 | EaseInOut | .animation({ duration: 200, curve: Curve.EaseInOut })
pages/HomePage.ets:266 | EaseInOut | .animation({ duration: 300, curve: Curve.EaseInOut })
pages/Index.ets:3469 | FastOutSlowIn（注释行） | * 2. 时长 280 / 220 而不是 480 / 360。ArkUI 的 `Curve.FastOutSlowIn` 与 Compose 同名 easing 接近，
pages/Index.ets:3483 | FastOutSlowIn | .animation({ duration: 280, curve: Curve.FastOutSlowIn }),
pages/Index.ets:3487 | FastOutSlowIn | .animation({ duration: 220, curve: Curve.FastOutSlowIn })
pages/OnboardingPage.ets:58 | EaseInOut | animateTo({ duration: 300, curve: Curve.EaseInOut }, () => this.page += 1);
pages/OnboardingPage.ets:81 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
pages/OnboardingPage.ets:97 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
pages/OnboardingPage.ets:112 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
pages/OnboardingPage.ets:139 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))
pages/OnboardingPage.ets:156 | EaseInOut | .animation({ duration: 300, curve: Curve.EaseInOut })
pages/ProfileSubPages.ets:1442 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/ProfileSubPages.ets:5024 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/ProfileSubPages.ets:5374 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/ReaderPage.ets:3125 | EaseInOut | this.getUIContext().animateTo({ duration: 320, curve: Curve.EaseInOut }, () => {
pages/ReaderPage.ets:5775 | EaseOut | .animation({ duration: 400, curve: Curve.EaseOut })
pages/ReaderPage.ets:5854 | EaseOut | .animation({ duration: 300, curve: Curve.EaseOut })
pages/ReaderSettingsPage.ets:1034 | Friction | animateTo({ duration: 220, curve: Curve.Friction }, () => {
pages/ReaderSettingsPage.ets:4497 | EaseOut | .animation({ duration: 200, curve: Curve.EaseOut })
pages/SearchPage.ets:406 | EaseInOut | }).transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/SubscriptionSubPages.ets:153 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/SubscriptionSubPages.ets:169 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/SubscriptionSubPages.ets:314 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
pages/ThemeSettingsPage.ets:529 | EaseInOut | .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
```
按枚举值计数：`Curve.EaseInOut` 23、`Curve.EaseOut` 5、`Curve.FastOutSlowIn` 3（含注释行 `pages/Index.ets:3469`）、`Curve.Friction` 1；合计 32。

### 5.4 `Curve.Friction` 那 1 处与上游并列

本地 `pages/ReaderSettingsPage.ets:1029-1037` 原文（含注释与 animateTo）：
```
1029  /**
1030   * 批4：animateTo 220ms Friction 驱动 Swiper 内容区高度，对齐上游 PagerHeight.kt:30 的弹簧过渡
1031   * （ReadStyleSheet.kt:86 把该高度作用到 HorizontalPager 自身，不是整个面板外壳）。
1032   */
1033  private animatePanelTo(target: number): void {
1034    animateTo({ duration: 220, curve: Curve.Friction }, () => {
1035      this.animatedHeight = target;
1036    });
1037  }
```
上游 `git show HEAD:app/src/main/java/io/legado/app/ui/widget/components/pager/PagerHeight.kt | sed -n '20,40p'` 输出（文件行 20-40）：
```
20        height.roundToPx().coerceIn(constraints.minHeight, constraints.maxHeight)
21    } else {
22        placeable.height
23    }
24    layout(placeable.width, layoutHeight) {
25        placeable.placeRelative(0, 0)
26    }
27 }
28 
29 @Composable
30 fun rememberPagerAnimatedHeight(
31     pagerState: PagerState,
32     pageHeights: Map<Int, Int>,
33     fallbackHeight: Dp = Dp.Unspecified,
34     heightAnimationSpec: FiniteAnimationSpec<Dp>? = null,
35 ): State<Dp> {
36     val density = LocalDensity.current
37     val fallbackHeightPx = with(density) {
38         fallbackHeight.takeIf { it != Dp.Unspecified }?.roundToPx() ?: 0
39     }
40     val targetHeight = remember(pagerState, pageHeights, density, fallbackHeightPx) {
```
上游 spring 实参段（`sed -n '70,79p' app/src/main/java/io/legado/app/ui/widget/components/pager/PagerHeight.kt`）：
```kotlin
71	    // 快速滑过不同高度页面（如 高-低-高）时线性插值目标会剧烈跳动；
72	    // 默认用弹簧让高度平滑跟随、阻尼振荡，传入 heightAnimationSpec 可覆盖。
73	    val smoothSpec = remember(heightAnimationSpec) {
74	        heightAnimationSpec ?: spring(
75	            dampingRatio = Spring.DampingRatioNoBouncy,
76	            stiffness = Spring.StiffnessMedium,
77	        )
78	    }
79	    return animateDpAsState(
```

### 5.5 `cubicBezierCurve` / `stepsCurve` 本地使用

| 检索词 | 命令 | 命中数 | 退出码 | 输出 |
| --- | --- | --- | --- | --- |
| cubicBezierCurve | `grep -rn "cubicBezierCurve" --include=*.ets .` | 0（零命中） | 1 | 无输出行 |
| stepsCurve | `grep -rn "stepsCurve" --include=*.ets .` | 0（零命中） | 1 | 无输出行 |

### 5.6 上游 16 处 `spring(` 与本地 30 处 `springMotion(` 形态对照

两边参数名与数值并列，只列原文实参，不建立映射、不下结论。

依赖致命事实：`components/common.d.ts:3414` 的 AnimateParam 注释原文写明 `duration` 在配 springMotion/responsiveSpringMotion/interpolatingSpring 时不生效（见第 9.1 节）。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rn 'curves.springMotion(' --include=*.ets . | wc -l   # 30
grep -rn "animateTo({ curve: curves\.springMotion(" --include=*.ets .   # 25
grep -rn "Curve\.\(EaseInOut\|EaseOut\|FastOutSlowIn\|Friction\)\b" --include=*.ets .   # 32 (31 代码 + 1 注释)
grep -rn "cubicBezierCurve" --include=*.ets .   # 0
grep -rn "stepsCurve" --include=*.ets .   # 0
cd /n/HarmonyProjects/legado-with-MD3 && grep -rn "spring(" --include=*.kt app/src/main/java/io/legado/app   # 16
```

## 第 6 项：本地路由转场三件套（`routeTransition()` / `readerRouteTransition()` / 46 处 `.transition(`）

取证文件：`entry/src/main/ets/pages/Index.ets`（12043 行）。

### 6.1 `routeTransition()` 完整函数体（含上方全部注释，`Index.ets:3458-3489`）

```arkts
3458  /**
3459   * 非阅读页的路由转场。
3460   *
3461   * 对齐上游 `MainActivity.kt:805-877` 的 NavDisplay transitionSpec / popTransitionSpec：
3462   * 进入 = 新页从右侧滑入 + 淡入，旧页左移并淡出；
3463   * 返回 = 旧页滑回 + 淡入，当前页缩小并淡出。
3464   * 时长常量出处 `ModalOverlaySceneStrategy.kt:37-38`（480 / 360）。
3465   *
3466   * 与上游的三处刻意偏差：
3467   * 1. 位移用固定 vp（进 40 / 退 -60）而不是上游的整屏宽。上游 `initialOffset = { fullWidth -> fullWidth }`，
3468   *    本地要拿整屏宽得先算 display 的 vp，且横竖屏、折叠屏各不同；固定 vp 在这个单页容器里观感足够。
3469   * 2. 时长 280 / 220 而不是 480 / 360。ArkUI 的 `Curve.FastOutSlowIn` 与 Compose 同名 easing 接近，
3470   *    但帧率与合成路径不同，480ms 在这个容器里明显拖沓。
3471   * 3. 上游靠 NavDisplay 知道方向（进入/返回两套 spec）；本地是同一个 Stack 里 if/else 换子树，
3472   *    组件无法知道自己是被推入还是被弹出，所以用 `asymmetric` 让「出现」演滑入、「消失」演左移淡出。
3473   *    返回时出现的一方是「被返回的那一页」，它也演滑入，看起来会略像又前进了一次——
3474   *    这是本地路由模型带来的固有偏差，不追求与上游逐帧一致。
3475   *
3476   * 主 tab 的 Swiper 不挂这个：Swiper 自己就有左右滑动动画，再叠 translate 会变成「滑动两次」。
3477   */
3478  private routeTransition(): TransitionEffect {
3479    return TransitionEffect.asymmetric(
3480      // 出现：从右滑入一点 + 淡入
3481      TransitionEffect.translate({ x: 40, y: 0 })
3482        .combine(TransitionEffect.OPACITY)
3483        .animation({ duration: 280, curve: Curve.FastOutSlowIn }),
3484      // 消失：左移一点 + 淡出
3485      TransitionEffect.translate({ x: -60, y: 0 })
3486        .combine(TransitionEffect.OPACITY)
3487        .animation({ duration: 220, curve: Curve.FastOutSlowIn })
3488    );
3489  }
```

### 6.2 `readerRouteTransition()` 完整函数体（含注释，`Index.ets:3445-3456`）

```arkts
3445  /**
3446   * 进阅读页的转场。
3447   *
3448   * 上游 `readerSharedElementEnabled` 打开时走共享元素（书封展开），关闭时走渐变；
3449   * ArkUI 的 `geometryTransition` 要求源与目标组件同时在场，本地是整页 if/else 切换，
3450   * 做不到真正的共享元素，所以打开时用「缩小淡入 + 放大淡出」近似，关闭时只做淡入淡出。
3451   */
3452  private readerRouteTransition(): TransitionEffect {
3453    const fade = TransitionEffect.OPACITY.animation({ duration: 220 });
3454    if (!this.themeReaderSharedElement) { return fade; }
3455    return fade.combine(TransitionEffect.scale({ x: 0.92, y: 0.92 }).animation({ curve: curves.springMotion(0.3, 0.85) }));
3456  }
```
`themeReaderSharedElement` 定义：`Index.ets:751-752` — 注释 `/** 阅读界面共享元素动画；上游 `AppShellSettings.kt:10 readerSharedElementEnabled`。 */`、`@State themeReaderSharedElement: boolean = true;`（默认值 true）。赋值点：`Index.ets:3493`（`selectThemeReaderSharedElement(context, enabled)` 内 `this.themeReaderSharedElement = enabled;`）、`:2888`（`restoreOnboarding` 内 `= theme.readerSharedElement`）、`:3684`（`resetThemeDefaults` 内 `= true`）。其余引用 :2806、:3801、:10668。

### 6.3 9 个挂载点与根容器分支（`Index.ets`）

| 行号 | 挂载写法原文 | 挂的哪个分支的根容器（分支条件原文） |
| --- | --- | --- |
| 9583 | `.transition(this.routeTransition())` | `Index.ets:9548` `} else if (this.route === AppRoute.BOOK_INFO) {` → 根容器 `BookInfoPage({...})`（起于 :9549） |
| 9602 | `.transition(this.routeTransition())` | `Index.ets:9584` `} else if (this.route === AppRoute.BOOK_INFO_EDIT) {` → `BookInfoEditPage({...})`（:9585） |
| 9612 | `.transition(this.routeTransition())` | `Index.ets:9603` `} else if (this.route === AppRoute.LOCAL_BOOK_IMPORT) {` → `LocalBookImportPage({...})`（:9604） |
| 9618 | `.transition(this.routeTransition())` | `Index.ets:9613` `} else if (this.route === AppRoute.SUBSCRIPTION_RULES) {` → `SubscriptionRulesPage({...})`（:9614） |
| 9624 | `.transition(this.routeTransition())` | `Index.ets:9619` `} else if (this.route === AppRoute.SUBSCRIPTION_FAVORITES) {` → `SubscriptionFavoritesPage({...})`（:9620） |
| 9630 | `.transition(this.routeTransition())` | `Index.ets:9625` `} else if (this.route === AppRoute.SUBSCRIPTION_SOURCE_MANAGE) {` → `SubscriptionSourceManagePage({...})`（:9626） |
| 10314 | `.transition(this.readerRouteTransition())` | `Index.ets:9631-9633` 阅读大分支（见下方原文）→ 根容器 `Stack() {...}.width('100%').height('100%')`（:9634 起，闭合于 :10313） |
| 10327 | `.transition(this.routeTransition())` | `Index.ets:10315` `} else if (this.route === AppRoute.READER_SEARCH) {` → `ReaderSearchPage({...})`（:10316） |
| 10347 | `.transition(this.routeTransition())` | `Index.ets:10328` `} else if (this.route === AppRoute.SEARCH) {` → `SearchPage({...})`（:10329） |

阅读大分支条件原文（`Index.ets:9631-9638`）：
```arkts
9631        } else if (this.route === AppRoute.READER || this.route === AppRoute.CATALOG ||
9632        (this.route === AppRoute.READER_SETTINGS && this.settingsReturnRoute === AppRoute.READER) ||
9633        this.route === AppRoute.READ_ALOUD_SETTINGS) {
9634        Stack() {
9635          // 阅读设置是异步载入的（restoreReaderSettings 不能 await，aboutToAppear 是同步生命周期），
9636          // 设置没到位就开门会让阅读页先用默认值排一遍版，数值到达后再整页跳一次。
9637          // 上游 ReadBookActivity 也是把配置装好再起 UI，这里同样先给占位。
9638          if (this.readerSettingsLoaded || this.route !== AppRoute.READER) {
```

### 6.4 其余 `.transition(` 的全量分布（`grep -rc '.transition(' --include=*.ets . | grep -v ':0$' | sort -t: -k2 -rn`）

| 文件 | 处数 |
| --- | --- |
| ThemeSettingsPage.ets | 19 |
| Index.ets | 9 |
| OnboardingPage.ets | 4 |
| SubscriptionSubPages.ets | 3 |
| ProfileSubPages.ets | 3 |
| BookshelfPage.ets | 2 |
| SearchPage.ets / AppTranslationSettingsPage.ets / AppPrivacySettingsPage.ets / AppLabSettingsPage.ets / AppBackupSettingsPage.ets / components/settings/UiInput.ets | 各 1 |
≥3 处文件的 `.transition(` 行均挂组件（原文截 100 字符）：`ThemeSettingsPage.ets:529,665,687,696,764,799,801,804,806,817,827,830,857,871,878,885,896,902,909`（19 处全部为 `.transition(TransitionEffect.OPACITY.animation({ duration: 220 ... }))`，分别挂 dismissRefactorTip 容器、ForEach navRoute 列表、ThemeSwitchRow、UiAction、各滑块 onChange 容器）；`Index.ets:9583,9602,9612,9618,9624,9630,10314,10327,10347`（见 6.3）；`OnboardingPage.ets:81,97,112,139`（均挂 Column 容器，`.transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))`）；`SubscriptionSubPages.ets:153,169,314`（搜索框与加号按钮）；`ProfileSubPages.ets:1442,5024,5374`（搜索框与 List 容器）。

### 6.5 `TransitionEffect` 组合形态统计

| 组合形态 | 处数 | 涉及文件:行 |
| --- | --- | --- |
| 纯 OPACITY.animation（无 combine/无 asymmetric） | 29 | AppBackupSettingsPage.ets:162; AppLabSettingsPage.ets:70; AppPrivacySettingsPage.ets:239; AppTranslationSettingsPage.ets:71; BookshelfPage.ets:2946; OnboardingPage.ets:81,97,112,139; ProfileSubPages.ets:1442,5024,5374; SearchPage.ets:406; SubscriptionSubPages.ets:153,169,314; ThemeSettingsPage.ets:529,665,687,696,764,799,801,804,806,817,827,830,857,871,878,885,896,902,909 |
| OPACITY + scale（combine） | 2 | BookshelfPage.ets:2504；Index.ets:3455（readerRouteTransition 内 fade.combine(scale)） |
| asymmetric(OPACITY+translate, OPACITY) | 1 | components/settings/UiInput.ets:110-113 |
| asymmetric(translate+OPACITY, translate+OPACITY) | 1 | Index.ets:3479-3488（routeTransition） |
纯淡入淡出处数（纯 OPACITY.animation）：**29 处**（上表第 1 行逐行列出）。

### 6.6 `.transition(` 与 `if` 分支绑定

`grep -n 'if (' pages/Index.ets | wc -l` = **828**。全文件 `ForEach` 2 行（:3127、:11840）、`@Builder` 2 行（:3124、:7729），均不在 9 挂载点所属分支区间（9548-10348）。9 个挂载点的分支条件原文见 6.3 表；前 6 个与后 2 个各为单一 `else if (this.route === AppRoute.XXX)` 分支且区间内无其他 if/ForEach/@Builder；阅读大分支（:10314）内 if 原文逐条：:9638 `if (this.readerSettingsLoaded || this.route !== AppRoute.READER) {`、:9873 `if (title !== undefined) {`、:9885 `if (targetTitle !== undefined) {`、:9911 `if (this.route === AppRoute.CATALOG) {`、:9940 `if (chapterTitle !== undefined) {`、:9946 `if (this.markingEditor !== undefined) {`、:9957 `if (this.route === AppRoute.READER_SETTINGS) {`、:10270 `} else if (this.route === AppRoute.READ_ALOUD_SETTINGS) {`、:10301 `if (this.showAloudConfig) {`。

### 6.7 `geometryTransition` 真实调用核查

`grep -rn 'geometryTransition' --include=*.ets .` 命中 **1**（排除 `./tmp/` 权限噪声）：仅 `pages/Index.ets:3449` 注释原文 `   * ArkUI 的 `geometryTransition` 要求源与目标组件同时在场，本地是整页 if/else 切换，`（在 readerRouteTransition 的 JSDoc 内）。真实 `.geometryTransition(` 调用：本地零命中。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages
grep -n 'routeTransition' Index.ets   # 3478 定义 + 9583/9602/9612/9618/9624/9630/10327/10347 调用
grep -n 'RouteTransition\|themeReaderSharedElement' Index.ets
grep -rc '.transition(' --include=*.ets . | grep -v ':0$' | sort -t: -k2 -rn
grep -n 'if (' Index.ets | wc -l   # 828
grep -rn 'geometryTransition' --include=*.ets .   # 1，仅注释 pages/Index.ets:3449
```

## 第 7 项：阅读域的五种翻页转场到底实现了哪几种

`wc -l reader/ReaderCanvasSurface.ets` = **3474**。

### 7.1 `ReaderTransitionMode` 枚举原文

`reader/ReaderCanvasSurface.ets:29` 注释 `// 转场模型（照抄 ReaderPageTransition.kt）`；枚举段 `:32-39`：
```
32:export enum ReaderTransitionMode {
33-  COVER = 0,
34-  SLIDE = 1,
35-  SIMULATION = 2,
36-  SCROLL = 3,
37-  FADE = 4,
38-  NONE = 5
39-}
```
每值行内注释：未查到（命令 `grep -n -B3 -A40 'enum ReaderTransitionMode' reader/ReaderCanvasSurface.ets`，:33-38 为纯赋值行）。映射函数注释 `:47`：`/** fromPageAnim(value: Int)：0 覆盖 / 1 滑动 / 2 仿真 / 3 滚动 / 4 淡入 / 其他 无。 */`。

### 7.2 `readerTransitionModeFromPageAnim(value)` 完整函数体（`ReaderCanvasSurface.ets:48-65`）
```
48:export function readerTransitionModeFromPageAnim(value: number): ReaderTransitionMode {
49-  if (value === 0) { return ReaderTransitionMode.COVER; }
52-  if (value === 1) { return ReaderTransitionMode.SLIDE; }
55-  if (value === 2) { return ReaderTransitionMode.SIMULATION; }
58-  if (value === 3) { return ReaderTransitionMode.SCROLL; }
61-  if (value === 4) { return ReaderTransitionMode.FADE; }
64-  return ReaderTransitionMode.NONE;
65-}
```
（上面把多行 if 压缩为单行展示；原文为 :49-64 每个 if 三行结构。调用点 `pages/ReaderPage.ets:3657`、`:3700`、`:3854`：`const mode = readerTransitionModeFromPageAnim(this.effectivePageAnim());`。）
value 合法范围 0..5 的钳位：`data/ReaderSettingsRepository.ets:1411-1414`（读库 `Math.max(0, Math.min(5, pageAnimationValue/EInkValue))`）、`:1662-1663`（写库）；`pages/ReaderPage.ets:2265`（`Math.max(0, Math.min(5, this.pageAnimationEInk))`）、`:2268`（perBook 钳位）；`pages/Index.ets:8876`（单书 `Math.max(-1, Math.min(5, Math.round(anim)))`）。

### 7.3 `ReaderPageTransitionPolicy` 全部常量原文与消费点
常量段 `reader/ReaderCanvasSurface.ets:136-144`：
```
136:export class ReaderPageTransitionPolicy {
137-  static readonly COMMIT_PROGRESS: number = 0.35;
138-  static readonly FLING_VELOCITY_PX_PER_SECOND: number = 900;
139-  static readonly BASE_DURATION_MILLIS: number = 360;
140-  /** 淡入转场松手判定阈值只有 10%（上游 ReaderCanvasSurface.kt:1457 的 `if (fade) 0.1f`）。 */
141-  static readonly FADE_COMMIT_PROGRESS: number = 0.1;
142-  /** 覆盖转场尾部阴影：宽 36dp、色 0x30111111（上游 ReaderCoverShadowPolicy）。 */
143-  static readonly COVER_SHADOW_WIDTH_DP: number = 36;
144-  static readonly COVER_SHADOW_ARGB: number = 0x30111111;
```
同类其他成员（静态方法）：`:147-158` `static settleDurationMillis(...)`、`:161` 起 `static drag(...)`、`:191` 起 `static release(... commitProgress: number = ReaderPageTransitionPolicy.COMMIT_PROGRESS)`。
| 常量 | 定义 | 消费点数量 | 消费点位置 |
| --- | --- | --- | --- |
| COMMIT_PROGRESS | ReaderCanvasSurface.ets:137 | 2 | ReaderCanvasSurface.ets:191（默认参数）；ReaderPage.ets:3708（实参） |
| FLING_VELOCITY_PX_PER_SECOND | ReaderCanvasSurface.ets:138 | 2 | ReaderCanvasSurface.ets:198、:200 |
| BASE_DURATION_MILLIS | ReaderCanvasSurface.ets:139 | 0（仅定义行） | 命令 `grep -rn 'BASE_DURATION_MILLIS' entry/src/main/ets` 仅输出 :139 一行 |
| FADE_COMMIT_PROGRESS | ReaderCanvasSurface.ets:141 | 1 | ReaderPage.ets:3707 |
| COVER_SHADOW_WIDTH_DP | ReaderCanvasSurface.ets:143 | 1 | ReaderCanvasSurface.ets:1508 |
| COVER_SHADOW_ARGB | ReaderCanvasSurface.ets:144 | 1 | ReaderCanvasSurface.ets:1516 |

### 7.4 `static transforms(...)` 完整函数体与六档对齐（`ReaderCanvasSurface.ets:221-261`）
```
221:  static transforms(mode: ReaderTransitionMode, transition: ReaderPageTransition,
222-    pageWidthPx: number): ReaderTransitionTransforms {
223-    const out = new ReaderTransitionTransforms();
224-    if (transition.direction === ReaderTransitionDirection.NONE) {
225-      // 上游 null 分支：只画 current，邻页一个都不参与（否则邻页位移 0 会盖在 current 上）
226-      return out;
227-    }
228-    const progress = transition.progress();
229-    const width = pageWidthPx;
230-    const offset = transition.offsetPx;
231-    if (transition.direction === ReaderTransitionDirection.PREVIOUS) {
232-      if (mode === ReaderTransitionMode.FADE) {
233-        out.previous.alpha = progress;
234-        out.drawsPrevious = true;
235-      } else if (mode === ReaderTransitionMode.COVER) {
236-        out.previous.translationX = -width + offset;
237-        out.drawsPrevious = true;
238-      } else if (mode === ReaderTransitionMode.SLIDE) {
239-        out.previous.translationX = -width + offset;
240-        out.current.translationX = offset;
241-        out.drawsPrevious = true;
242-      }
243-      return out;
244-    }
245-    // NEXT
246-    if (mode === ReaderTransitionMode.FADE) {
247-      out.next.alpha = progress;
248-      out.drawsNext = true;
249-    } else if (mode === ReaderTransitionMode.COVER) {
250-      // 旧页盖在上面滑出，新页位移 0 就在原位 —— 屏幕任何一帧都不会空。
251-      out.current.translationX = offset;
252-      out.currentOnTop = true;
253-      out.drawsNext = true;
254-    } else if (mode === ReaderTransitionMode.SLIDE) {
255-      out.current.translationX = offset;
256-      out.next.translationX = width + offset;
257-      out.currentOnTop = true;
258-      out.drawsNext = true;
259-    }
260-    return out;
261-  }
```
| `ReaderTransitionMode` 值 | transforms 有无分支 | 位移/透明度/缩放值原文 |
| --- | --- | --- |
| COVER=0 | 有（:235、:249） | PREVIOUS `out.previous.translationX = -width + offset;`(:236)；NEXT `out.current.translationX = offset;`(:251) + `out.currentOnTop = true;`(:252)。缩放：该函数内零命中 |
| SLIDE=1 | 有（:238、:254） | PREVIOUS `out.previous.translationX = -width + offset;`(:239)+`out.current.translationX = offset;`(:240)；NEXT `out.current.translationX = offset;`(:255)+`out.next.translationX = width + offset;`(:256) |
| SIMULATION=2 | 该函数内零分支 | 该函数内未查到；实际绘制走 `drawCurl`（见 7.5） |
| SCROLL=3 | 该函数内零分支 | 该函数内未查到；实际绘制走 `drawScroll`（见 7.5） |
| FADE=4 | 有（:232、:246） | PREVIOUS `out.previous.alpha = progress;`(:233)；NEXT `out.next.alpha = progress;`(:247) |
| NONE=5 | 该函数内零分支 | 该函数内未查到；`:224-226` `if (direction === NONE) return out` |
调用 `transforms()` 的函数：`pages/ReaderPage.ets:7213` `private paintReaderCanvas(): void {`，调用行 `:7220-7223`（`this.turnMode === ReaderTransitionMode.NONE ? new ReaderTransitionTransforms() : ReaderPageTransitionPolicy.transforms(this.turnMode, this.turnTransition, this.getUIContext().vp2px(...))`）。无分支档实际绘制：SIMULATION — `pages/ReaderPage.ets:6683` `request.curlActive = this.turnMode === ReaderTransitionMode.SIMULATION;` → `reader/ReaderCanvasSurface.ets:1169-1170` `if (request.curlActive) { this.drawCurl(canvas, request); }`（drawCurl 定义 :1774）；SCROLL — `pages/ReaderPage.ets:6692` `request.scrollActive = this.usesCanvasScroll();` → `ReaderCanvasSurface.ets:1175-1176` `if (request.scrollActive) { this.drawScroll(canvas, request); }`（drawScroll 定义 :1529）；NONE — `pages/ReaderPage.ets:7220-7221` 用空 transforms 后 `:7224-7226` `buildReaderCanvasRequest` + `draw`。

### 7.5 五个 draw 函数存在性核查
| 函数名 | grep -rn 命中数 | 原文 / 实际绘制函数名 |
| --- | --- | --- |
| drawPageCurl | 0（零命中） | 实际 `drawCurl`，定义 `ReaderCanvasSurface.ets:1774` |
| drawSlide | 0（零命中） | 实际 `drawSlot`，调用 :1185/1188/1191/1194，定义 :1730 |
| drawFade | 0（零命中） | 实际 `drawSlot`（:1736 `const alpha = Math.min(1, Math.max(0, transform.alpha));`、:1748-1751） |
| drawCover | 0（零命中） | 实际 `drawCoverShadow`，调用 `ReaderCanvasSurface.ets:1199`，定义 :1505 |
| drawScroll | 14 | `ReaderCanvasSurface.ets:1529` 定义、:1176 调用、`drawScrollSlot` 定义 :1622 |

### 7.6 速度档硬编码数组（3 处）
`grep -rn -F '[240, 300, 360, 540]' entry/src/main/ets` 命中 3 处：
```
pages/ReaderPage.ets:3456:    const baseDuration = [240, 300, 360, 540][this.animationSpeed] ?? 360;
pages/ReaderPage.ets:3712:    const baseDuration = [240, 300, 360, 540][this.animationSpeed] ?? 360;
pages/ReaderPage.ets:3850:    const durationBySpeed: number[] = [240, 300, 360, 540];
```
三处数组内容逐字一致 `[240, 300, 360, 540]`，兜底均 `?? 360`。`animationSpeed` 合法范围 0..3：默认 `data/ReaderSettingsRepository.ets:888` `animationSpeed: 2,`；读库钳位 `:1415-1416` `Math.max(0, Math.min(3, animationSpeedValue))`；写库 `:1664`；备份写 `data/BackupRepository.ets:2170`、读 `:2728-2729`；阅读页 `@Prop` 默认 `pages/ReaderPage.ets:473` `@Prop animationSpeed: number = 2;`。

### 7.7 `stepDurationMillis(...)` 完整实现（`ReaderCanvasSurface.ets:323-331`）与调用方
```
323-  /** 步进时长按位移折算（上游 stepDurationMillis，线性缓动）。 */
324:  static stepDurationMillis(distancePx: number, viewportExtentPx: number,
325-    animationSpeedMillis: number): number {
326-    if (viewportExtentPx <= 0) {
327-      return animationSpeedMillis;
328-    }
329-    const duration = animationSpeedMillis * Math.abs(distancePx) / viewportExtentPx;
330-    return Math.max(1, Math.trunc(duration));
331-  }
```
调用方：`pages/ReaderPage.ets:3457-3458` `const duration = Math.max(1, ReaderScrollPolicy.stepDurationMillis(distancePx, viewportExtentPx, baseDuration));`。

### 7.8 翻页设置项完整数据链（每环 文件:行）
回落顺序（按源码 `pages/ReaderPage.ets:2253-2257` 注释与 `:2260-2268`）：①单书 `book.pageAnim` → ②电子书主题档 `pageAnimationEInk`（仅 `readerThemeIsEInk()` 为真）→ ③全局 `pageAnimation`。
| 环 | 文件:行 | 源码片段 |
| --- | --- | --- |
| 备份字段名→本地字段 | data/BackupRepository.ets:2169 / :2724-2727 | `pageAnim: Math.max(0, Math.min(5, Math.round(settings.pageAnimation))),`；导入 `pageAnimation: ...readJsonNumber(selected, 'pageAnim')...`、`pageAnimationEInk: ...'pageAnimEInk'...` |
| 本地设置字段 | data/ReaderSettingsRepository.ets:216/:221/:222 | `pageAnimation: number;` / `pageAnimationEInk: number;` / `animationSpeed: number;` |
| 默认值 | data/ReaderSettingsRepository.ets:886-888 | `pageAnimation: 0,` / `pageAnimationEInk: 4,` / `animationSpeed: 2,` |
| 钳位范围 | data/ReaderSettingsRepository.ets:1411-1416、:1662-1664 | 读 `Math.max(0, Math.min(5, ...))`；写 `store.put('pageAnimation', Math.max(0, Math.min(5, Math.round(...))))` |
| UI 控件 | pages/ReaderSettingsPage.ets:982-997 / :1599-1601 / :2454-2459 / :2517-2522 | `Text('翻页动画')...onClick(() => this.openDetailSheet('翻页动画', '覆盖、滑动、仿真、滚动、淡入淡出、无动画'))`；回调 `if (this.detailSheetTitle === '翻页动画' && choiceIndex >= 0) this.onPageAnimationChange(choiceIndex)` |
| 阅读页 @Prop | pages/ReaderPage.ets:468/:472/:473 | `@Prop @Watch('onPageAnimationChanged') pageAnimation: number = 0;` / `@Prop pageAnimationEInk: number = 4;` / `@Prop animationSpeed: number = 2;` |
| 上层传参 | pages/Index.ets:9791-9794 | `pageAnimation: this.readerPageAnimation,` / `pageAnimationEInk: this.readerPageAnimationEInk,` / `animationSpeed: this.readerAnimationSpeed,` |
| effectivePageAnim() | pages/ReaderPage.ets:2260-2268 | `const perBook = this.book.pageAnim ?? undefined; if (perBook === undefined || perBook < 0) { if (this.readerThemeIsEInk()) { return Math.max(0, Math.min(5, this.pageAnimationEInk)); } return this.pageAnimation; } return Math.max(0, Math.min(5, perBook));` |
| 进入映射 | pages/ReaderPage.ets:3657/:3700/:3854 | `const mode = readerTransitionModeFromPageAnim(this.effectivePageAnim());` |
| Book.pageAnim 写入 | pages/Index.ets:8874-8879 | `const value = Math.max(-1, Math.min(5, Math.round(anim)));` / `updatedBook.pageAnim = value;` |

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
wc -l entry/src/main/ets/reader/ReaderCanvasSurface.ets   # 3474
grep -n -B3 -A40 'enum ReaderTransitionMode' entry/src/main/ets/reader/ReaderCanvasSurface.ets
grep -rn 'BASE_DURATION_MILLIS' entry/src/main/ets   # 仅 ReaderCanvasSurface.ets:139
grep -rn 'drawPageCurl\|drawSlide\|drawFade\|drawCover' entry/src/main/ets   # 精确名 0，实际 drawCurl/drawSlot/drawCoverShadow
grep -rn -F '[240, 300, 360, 540]' entry/src/main/ets   # 3 处
grep -rn 'stepDurationMillis' entry/src/main/ets
```

## 第 8 项：`createAnimator` 那 7 处逐帧动画

`grep -n 'createAnimator' entry/src/main/ets/pages/ReaderPage.ets` 现取 9 行命中：真实调用 7 处（:1847、:3463、:3728、:3772、:3890、:7258、:7581）+ 注释 2 处（:1834、:7562）。任务参照写「命中 15 但真实调用 7」：`grep -c 'createAnimator' pages/ReaderPage.ets` 实测 = 9；`grep -rn 'createAnimator' entry/src/main/ets | wc -l` = 10（多 `reader/ReaderCanvasSurface.ets:738` 一处注释）；差异源于工作区漂移。

### 8.1 七处逐条表

| 行号 | 所在函数名(文件:行) | 驱动什么 | easing 实参原文 | duration 实参原文 | 上方注释原文 |
| --- | --- | --- | --- | --- | --- |
| 1847 | startAutoPageTurn (ReaderPage.ets:1836) | 自动翻页：滚动推进 scrollOffset，分页写 autoPageRevealVp 并重绘 | `easing: 'linear'` | `duration`（:1842 `const duration = Math.max(1, Math.round(this.autoReadSpeedSeconds * 1000));`） | :1834 `本地用 `createAnimator` 逐帧回调代替 `withFrameNanos` 循环。` |
| 3463 | turnReaderScrollPage (ReaderPage.ets:3435) | 滚动点按翻页：逐帧 applyReaderScrollDelta 推进 scrollOffset | `easing: 'linear'` | `duration`（:3457-3458 `stepDurationMillis(...)`） | 上方10行内无 // 注释 |
| 3728 | finishHorizontalPageDrag (ReaderPage.ets:3682) | 横向拖动松手：逐帧写 turnTransition.offsetPx 并重绘 | `easing: mode === ReaderTransitionMode.SIMULATION ? 'linear' : 'ease-out',` | `duration: duration,`（:3726-3727 `settleDurationMillis(...)`） | 上方10行内无 // 注释 |
| 3772 | startReaderScrollFling (ReaderPage.ets:3761) | 抬手惯性：逐帧 ReaderScrollDecay.distanceAt 推 scrollOffset | `easing: 'linear',` | `duration: ReaderScrollDecay.DURATION_MILLIS,` | :3767 `// 位移不到一行就不值得起动画，直接停住`；:3770 `// 页层批次 4：每次抬手惯性重置换章去重标记（防连跳的粒度是「一次惯性」）。` |
| 3890 | turnReaderPage (ReaderPage.ets:3825) | 程序化翻页：仿真写 curlTouchX/curlTouchY，其余写 turnTransition.offsetPx，均重绘 | `easing: simulation ? 'linear' : 'ease-out',` | `duration: duration,`（:3874-3877 依 simulation 取不同 settleDurationMillis） | :3886 `// 转场交给画布自己画：旧页盖在新页上滑走，中间不留空帧。`；:3887 `// 不在这里用 animateTo 平移 ArkUI 节点——上游的位移是各页独立变换，不是整块视图移出再移回。` |
| 7258 | animateCanvasSelectionMenu (ReaderPage.ets:7246) | 划词菜单进出场：逐帧写 canvasSelectionMenuProgress | `easing: 'ease-out', delay: 0, fill: 'forwards', direction: 'normal',` | `duration`（:7253 `const duration = show ? 400 : 320;`） | :7247-7249 `划词菜单进出场：进度 0→1 淡入 + 缩放 0.94→1；关闭时 1→0 淡出 + 缩放 1→0.96。`；:7251-7252 `时长与比例照上游 `SelectionMenuMotion.kt`：入场淡入 360ms、缩放 400ms...退场淡出 320ms、缩放 280ms...` |
| 7581 | animateCanvasHandleTo (ReaderPage.ets:7564) | 选区把手淡入淡出：逐帧写 canvasHandleStartAlpha/canvasHandleEndAlpha 并重绘 | `easing: 'ease-out',` | `duration: duration,`（函数形参） | 上方10行内无 // 注释；:7562 `画布只读透明度，所以这里用 createAnimator 逐帧写字段并重绘。` |

### 8.2 非调用命中逐条（参照「另 8 处」现取只有 2 处）

| 行号 | 原文 | 性质 |
| --- | --- | --- |
| ReaderPage.ets:1834 | `   * 本地用 `createAnimator` 逐帧回调代替 `withFrameNanos` 循环。` | 注释 |
| ReaderPage.ets:7562 | `   * 画布只读透明度，所以这里用 createAnimator 逐帧写字段并重绘。` | 注释 |
参照所说「另 8 处」按现取未查到（命令 `grep -n 'createAnimator' pages/ReaderPage.ets` 输出仅 9 行）。另有 `reader/ReaderCanvasSurface.ets:738` 一处注释命中。

### 8.3 每处 onFrame / onFinish 回调体与逐帧改动

1. :1847 onFrame `:1851-1862`：`const target = viewportPx * clamped; this.applyReaderScrollDelta(target - appliedPx); appliedPx = target;`（滚动），`this.autoPageRevealVp = context.px2vp(viewportPx * clamped); this.paintReaderCanvas();`（分页）。onFinish `:1863-1885`：写 `autoPageTurnAnimator = undefined`、`autoPageRevealVp = 0`、`autoPageActive = false`，调 `paintReaderCanvas()` / `turnReaderPage(1)` / `onTurnChapterBoundary(1)` / `startAutoPageTurn()`。
2. :3463 onFrame `:3467-3472`：`const target = distancePx * progress; if (this.applyReaderScrollDelta(target - applied)) { hitBoundary = true; } applied = target;`。onFinish `:3473-3481`：`pageTurnAnimating = false; turnAnimator = undefined; updateProgress(); if (hitBoundary) onTurnChapterBoundary(...)`。
3. :3728 onFrame `:3731-3733`：`this.turnTransition.offsetPx = currentOffsetPx + (targetOffsetPx - currentOffsetPx) * progress; this.paintReaderCanvas();`。onFinish `:3734-3744`：`turnAnimator = undefined; pageTurnAnimating = false; turnTransition = new ReaderPageTransition(); turnMode = ReaderTransitionMode.NONE;` 并按 decision.commit 提交。
4. :3772 onFrame `:3781-3797`：`const target = ReaderScrollDecay.distanceAt(velocityPxPerSecond, progress * ReaderScrollDecay.DURATION_MILLIS); const step = target - applied; applied = target; const hitBoundary = this.applyReaderScrollDelta(step);`。onFinish `:3798-3801`：`turnAnimator = undefined; updateProgress();`。
5. :3890 onFrame `:3905-3912`：`if (simulation) { this.curlTouchX = startCurlX + (endCurlX - startCurlX) * progress; this.curlTouchY = ...; } else { this.turnTransition.offsetPx = targetOffsetPx * progress; } this.paintReaderCanvas();`。onFinish `:3913-3924`：`currentPageIndex = turnTargetPageIndex; turnMode = NONE; turnTransition = new ReaderPageTransition(); pageTurnAnimating = false; ...`。
6. :7258 onFrame `:7265-7268`：`const value = Math.max(0, Math.min(1, progress)); this.canvasSelectionMenuProgress = startProgress + (endProgress - startProgress) * value;`。onFinish `:7269-7272`：`canvasSelectionMenuProgress = endProgress; canvasSelectionMenuAnimator = undefined;`。
7. :7581 onFrame `:7589-7593`：`this.canvasHandleStartAlpha = fromStart + (targetStart - fromStart) * progress; this.canvasHandleEndAlpha = fromEnd + (targetEnd - fromEnd) * progress; this.paintReaderCanvas();`。onFinish `:7594-7599`：`canvasHandleStartAlpha = targetStart; canvasHandleEndAlpha = targetEnd; canvasHandleAnimator = undefined; this.paintReaderCanvas();`。

### 8.4 `ReaderScrollDecay` 类完整原文（`reader/ReaderCanvasSurface.ets:389-408`）

```
389:export class ReaderScrollDecay {
390-  /** 衰减率（1/s）：取值让 2000vp/s 的甩动大约滑 600vp，与 Android 手感接近。 */
391-  static readonly DECAY_RATE_PER_SECOND: number = 3.3;
392-  /** 惯性动画的总时长：到这个时刻残余速度已不足首帧的 2%。 */
393-  static readonly DURATION_MILLIS: number = 1200;
394-
395-  /** 给定首帧速度，整段惯性会滑过的距离（带符号）。 */
396-  static totalDistance(velocityPxPerSecond: number): number {
397-    const rate = ReaderScrollDecay.DECAY_RATE_PER_SECOND;
398-    const total = ReaderScrollDecay.DURATION_MILLIS / 1000;
399-    return velocityPxPerSecond / rate * (1 - Math.exp(-rate * total));
400-  }
401-
402-  /** 第 elapsedMillis 毫秒时已经滑过的距离（带符号）。 */
403-  static distanceAt(velocityPxPerSecond: number, elapsedMillis: number): number {
404-    const rate = ReaderScrollDecay.DECAY_RATE_PER_SECOND;
405-    const elapsed = Math.max(0, Math.min(ReaderScrollDecay.DURATION_MILLIS, elapsedMillis)) / 1000;
406-    return velocityPxPerSecond / rate * (1 - Math.exp(-rate * elapsed));
407-  }
408-}
```
import 方：`pages/ReaderPage.ets:63`（`ReaderPageTransitionPolicy, ReaderScrollCrossing, ReaderScrollDecay, ReaderScrollPolicy, ReaderScrollResult,`）。使用点 `pages/ReaderPage.ets:3767`、`:3773`、`:3783`、`:3784`。

### 8.5 注释中「为何不用声明式」自陈逐条

| 处 | 原文(文件:行) |
| --- | --- |
| :1847 | ReaderPage.ets:1834 `本地用 `createAnimator` 逐帧回调代替 `withFrameNanos` 循环。` |
| :3463 | 未查到（`sed -n '3453,3462p'` 输出为代码行） |
| :3728 | 未查到（`sed -n '3718,3727p'` 输出为代码行） |
| :3772 | ReaderPage.ets:3764-3765 `抬手惯性：把首帧速度交给指数衰减曲线，逐帧落到 scrollOffset 上。撞到章边界就停下（上游 `throw ReaderScrollBoundaryReached()` 跳出这段）。` |
| :3890 | ReaderPage.ets:3886-3887 `// 转场交给画布自己画：旧页盖在新页上滑走，中间不留空帧。` `// 不在这里用 animateTo 平移 ArkUI 节点——上游的位移是各页独立变换，不是整块视图移出再移回。` |
| :7258 | 未查到「为何不用声明式」自陈；:7251-7252 为时长来源注释 |
| :7581 | ReaderPage.ets:7562 `画布只读透明度，所以这里用 createAnimator 逐帧写字段并重绘。` |

### 8.6 文件行数与声明式计数

`wc -l pages/ReaderPage.ets` = **9407**。7 处行号分布：1847、3463、3728、3772、3890、7258、7581。该文件声明式计数：`grep -c 'animateTo('` = 1、`.animation(` = 4、`.transition(` = 0。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
wc -l entry/src/main/ets/pages/ReaderPage.ets   # 9407
grep -n 'createAnimator' entry/src/main/ets/pages/ReaderPage.ets   # 9 行：7 调用 + 2 注释
grep -c 'createAnimator' entry/src/main/ets/pages/ReaderPage.ets   # 9
grep -rn 'createAnimator' entry/src/main/ets | wc -l   # 10
grep -rn 'class ReaderScrollDecay' entry/src/main/ets   # ReaderCanvasSurface.ets:389
grep -c 'animateTo(' entry/src/main/ets/pages/ReaderPage.ets; grep -c '\.animation(' entry/src/main/ets/pages/ReaderPage.ets; grep -c '\.transition(' entry/src/main/ets/pages/ReaderPage.ets   # 1 / 4 / 0
```

## 第 9 项：ArkUI 动效能力的边界（只读 SDK 声明）

SDK 根目录：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/`（含空格，命令中用双引号包裹；bash 挂载路径 `/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/`）。本节只交 SDK 声明文件原文与行号，不跑设备、不写探针、不跑预览器。

### 9.1 `AnimateParam`（component/common.d.ts:3403）

绝对路径：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/common.d.ts`，interface 声明行 **3403**。字段清单（字段名 + 类型 + 默认值注释原文）：
```
3403 declare interface AnimateParam {
    duration?: number;      // Animation duration, in ms. Default value: **1000**. @default 1000
    tempo?: number;         // Animation playback speed. Default value: **1.0**. Value range: [0, +∞). @default 1.0
    curve?: Curve | string | ICurve;  // Animation curve. 支持 Curve/ICurve 及 "linear"/"ease"/"ease-in"/"ease-out"/"ease-in-out"/"fast-out-slow-in"/"linear-out-slow-in"/"fast-out-linear-in"/"friction" 等字符串
    delay?: number;         // @default 0
    onFinish?: () => void;
    iterations?: number;
    playMode?: PlayMode;
    expectedFrameRateRange?: ExpectedFrameRateRange;
    // (字段以声明文件为准；以下逐字引用 duration 注释的关键句)
```
关于 **duration 在配了弹簧曲线时不生效** 的注释原文（`component/common.d.ts:3414` 附近，`duration?: number;` 的 JSDoc 第 5 条）：
```
     * 5. The **duration** parameter does not take effect when [springMotion]{@link @ohos.curves:curves.springMotion}, [responsiveSpringMotion]{@link @ohos.curves:curves.responsiveSpringMotion}, and [interpolatingSpring]{@link @ohos.curves:curves.interpolatingSpring} are configured for **curve**.
```
上述原文出自 `sed -n '3380,3470p' component/common.d.ts` 的 `duration` 字段注释段（原文含 `Default value: **1000**`、`@default 1000`、API 26 时长上限说明等）。

### 9.2 `animateTo` 与 `animateToImmediately`（component/common.d.ts:5919 / 5931）

```
5919 declare function animateTo(value: AnimateParam, event: () => void): void;
5931 declare function animateToImmediately(value: AnimateParam, event: () => void): void;
```
`animateTo` 声明原文（`:5917-5919`，含 `@deprecated since 18`、`@useinstead ohos.arkui.UIContext.UIContext#animateTo`）；参数说明 `@param { AnimateParam } value` / `@param { function } event`。`animateToImmediately` 声明原文（`:5923-5931`，JSDoc 首句 `Delivers an explicit animation immediately.`）：`@param { AnimateParam } value - Animation settings.` / `@param { function } event - Closure function that displays the animation. The system automatically inserts a transition animation for state changes caused by the closure function.`；`@since 12`。

### 9.3 `keyframeAnimateTo`（api/@ohos.arkui.UIContext.d.ts:4926）

绝对路径：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.arkui.UIContext.d.ts`，`UIContext` 类内声明行 **4926**：
```
4926    keyframeAnimateTo(param: KeyframeAnimateParam, keyframes: Array<KeyframeState>): void;
```
`KeyframeAnimateParam` 定义在 `component/common.d.ts:26217`（`declare interface KeyframeAnimateParam`），字段：`delay?: number`（`@default 0`）、`iterations?: number`（`@default 1`，Value range `[–1, +∞)`）、`onFinish?: () => void`。
`KeyframeState` 定义在 `component/common.d.ts:26304`（`declare interface KeyframeState`），字段原文：
```
    duration: number;                    // Duration of the keyframe animation, in ms. Value range: [0, +∞)
    curve?: Curve | string | ICurve;     // Default value: **Curve.EaseInOut**. @default Curve.EaseInOut
    event: () => void;                   // Closure function of the state at the time of the keyframe
```
`KeyframeState.curve` JSDoc 原文关键句：`Because the springMotion, responsiveSpringMotion, and interpolatingSpring curves do not have effective duration settings, they are not supported.`

### 9.4 `TransitionEffect` 类（component/common.d.ts:5318）

绝对路径同上 common.d.ts，声明行 **5318**，泛型签名原文：
```
5318 declare class TransitionEffect<Type extends keyof TransitionEffects = keyof TransitionEffects, Effect extends TransitionEffects[Type] = TransitionEffects[Type]> {
```
全部静态工厂方法与签名原文：
```
5327     static readonly IDENTITY: TransitionEffect<"identity">;
5338     static readonly OPACITY: TransitionEffect<"opacity">;
5349     static readonly SLIDE: TransitionEffect<"asymmetric", { appear: TransitionEffect<"move", TransitionEdge>; disappear: TransitionEffect<"move", TransitionEdge>; }>;
5363     static readonly SLIDE_SWITCH: TransitionEffect<"slideSwitch">;
5389     static translate(options: TranslateOptions): TransitionEffect<"translate">;
5408     static rotate(options: RotateOptions): TransitionEffect<"rotate">;
5428     static scale(options: ScaleOptions): TransitionEffect<"scale">;
5447     static opacity(alpha: number): TransitionEffect<"opacity">;
5458     static move(edge: TransitionEdge): TransitionEffect<"move">;
5476     static asymmetric(appear: TransitionEffect, disappear: TransitionEffect): TransitionEffect<"asymmetric">;
```
实例方法签名原文：
```
5504     animation(value: AnimateParam): TransitionEffect;
5517     combine(transitionEffect: TransitionEffect): TransitionEffect;
```
`SLIDE` JSDoc 原文：`This is equivalent to **TransitionEffect.asymmetric(TransitionEffect.move(TransitionEdge.START), TransitionEffect.move(TransitionEdge.END))**`；`SLIDE_SWITCH` JSDoc 原文含 `The default animation duration is 600 milliseconds, with a specified animation curve of cubicBezierCurve(0.24, 0.0, 0.5 0, 1.0) and a minimum scale factor of 0.8.`

### 9.5 `geometryTransition`（component/common.d.ts:21406 / 21421）

两个重载声明原文：
```
21406     geometryTransition(id: string): T;
21421     geometryTransition(id: string, options?: GeometryTransitionOptions): T;
```
两处 JSDoc 首句原文均含 `Implements an implicit shared element transition.`；`id` 参数原文：`ID used to set up a binding relationship. Setting **id** to an empty string clears the binding relationship. ... One ID can be bound to only two components, which function as in and out components.`。
`GeometryTransitionOptions` 类型定义在 `component/common.d.ts:3820`（`declare interface GeometryTransitionOptions`），字段原文：
```
3820 declare interface GeometryTransitionOptions {
    follow?: boolean;   // Whether to apply the animation to components that are always in the component tree. It is effective only in the **if** syntax. Default value: **false**. @default false
}
```

### 9.6 `sharedTransition`（component/common.d.ts:20241）

声明原文：
```
20241    sharedTransition(id: string, options?: sharedTransitionOptions): T;
```
JSDoc 原文：`@param { string } id - ...` / `@param { sharedTransitionOptions } options - Parameters of the shared element transition animation.`；`@since 7`。
`sharedTransitionOptions` 类型定义在 `component/common.d.ts:3728`（`declare interface sharedTransitionOptions`），字段清单原文：
```
3728 declare interface sharedTransitionOptions {
    duration?: number;   // Animation duration. Default value: **1000**. Unit: ms. Value range: [0, +∞). @default 1000
    curve?: Curve | string | ICurve;  // Default value: **Curve.Linear**. @default Curve.Linear
    // (字段以声明文件为准)
}
```

### 9.7 `@ohos.curves` 模块全部导出函数（api/@ohos.curves.d.ts）

绝对路径：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.curves.d.ts`。
`ICurve` 接口原文（`:168-178`）：
```
168     interface ICurve {
        interpolate(fraction: number): number;   // Calculates the interpolated value along the curve at the specified normalized time point. Value range: [0, 1].
    }
```
六个工厂函数声明原文与行号：
```
220     function stepsCurve(count: number, end: boolean): ICurve;
268     function cubicBezierCurve(x1: number, y1: number, x2: number, y2: number): ICurve;
318     function springCurve(velocity: number, mass: number, stiffness: number, damping: number): ICurve;
371     function springMotion(response?: number, dampingFraction?: number, overlapDuration?: number): ICurve;
398     function responsiveSpringMotion(response?: number, dampingFraction?: number, overlapDuration?: number): ICurve;
438     function interpolatingSpring(velocity: number, mass: number, stiffness: number, damping: number): ICurve;
```
**`springMotion` 参数默认值原文照录**（JSDoc，`:342-370`）：`response` — `Default value: **0.55**` `Unit: second` `Value range: (0, +∞)`；`dampingFraction` — `Default value: **0.825**` `Unit: second` `Value range: [0, +∞)`；`overlapDuration` — `Default value: **0**` `Unit: second`。并含原文：`The spring animation curve is physics-based. Its duration depends on the **springMotion** parameters and the previous velocity, rather than the **duration** parameter in [animation]{@link common}, [animateTo]{@link common}, or [pageTransition]{@link page_transition}. The time cannot be normalized. Therefore, the interpolation cannot be obtained using the [interpolate]{@link curves.ICurve.interpolate} function of the curve.`
**`responsiveSpringMotion` 参数默认值原文照录**（JSDoc，`:376-398`）：`response` — `Default value: **0.15**`；`dampingFraction` — `Default value: **0.86**`；`overlapDuration` — `Default value: **0.25**`。并含原文：`ResponsiveSpringMotion is a special case of **springMotion**, with the only difference in the default values. ... The duration of the responsive spring animation depends on the **responsiveSpringMotion** parameters and the previous velocity, rather than the duration parameter in [animation]{@link common}, [animateTo]{@link common}, or [pageTransition]{@link page_transition}. In addition, the interpolation cannot be obtained using the [interpolate]{@link curves.ICurve.interpolate} function of the curve.`

### 9.8 `Curve` 枚举（component/enums.d.ts:909）

绝对路径：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/enums.d.ts`，声明行 **909**（`declare enum Curve {`）。全部成员（以 SDK 实际声明为准，顺序与行号）：
```
909  declare enum Curve {
     Linear,            // constant speed; @since 7
     Ease,              // cubic-bezier(0.25, 0.1, 0.25, 1.0)
     EaseIn,            // cubic-bezier(0.42, 0.0, 1.0, 1.0)
     EaseOut,           // cubic-bezier(0.0, 0.0, 0.58, 1.0)
     EaseInOut,         // cubic-bezier(0.42, 0.0, 0.58, 1.0)
     FastOutSlowIn,     // cubic-bezier(0.4, 0.0, 0.2, 1.0)
     LinearOutSlowIn,   // cubic-bezier(0.0, 0.0, 0.2, 1.0)
     FastOutLinearIn,   // cubic-bezier(0.4, 0.0, 1.0, 1.0)
     ExtremeDeceleration, // cubic-bezier(0.0, 0.0, 0.0, 1.0)
     Sharp,             // cubic-bezier(0.33, 0.0, 0.67, 1.0)
     Rhythm,            // cubic-bezier(0.7, 0.0, 0.2, 1.0)
     Smooth,            // cubic-bezier(0.4, 0.0, 0.4, 1.0)
     Friction           // cubic-bezier(0.2, 0.0, 0.2, 1.0)
}
```
枚举为自增数值（Linear=0、Ease=1、EaseIn=2、EaseOut=3、EaseInOut=4、FastOutSlowIn=5、LinearOutSlowIn=6、FastOutLinearIn=7、ExtremeDeceleration=8、Sharp=9、Rhythm=10、Smooth=11、Friction=12）。SDK 声明中无任务书参照提到的 `Smooth` 之外的其它别名差异；实际成员以本节所列为准（含 `ExtremeDeceleration`、`Rhythm`，任务书参照表未列这两个）。

### 9.9 `@ohos.animator` 模块（api/@ohos.animator.d.ts）

绝对路径：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.animator.d.ts`。
声明原文：
```
484     static createAnimator(options: AnimatorOptions): AnimatorResult;
```
`AnimatorOptions` 定义在 `:27`（`export interface AnimatorOptions`）。字段清单与合法取值原文：
```
27  export interface AnimatorOptions {
    duration: number;   // Duration for playing the animation, in milliseconds. Value range: [0, +∞). Default value: **0**
    easing: string;     // Animation interpolation curve. If the provided string is invalid, **"ease"** is used.
    delay: number;      // Animation delay duration, in milliseconds. Value 0 means no delay. Default value: **0**
    fill: "none" | "forwards" | "backwards" | "both";
    direction: "normal" | "reverse" | "alternate" | "alternate-reverse";   // Default value: **'normal'**
    iterations: number; // 0 = not played, -1 = unlimited, positive integer = that many times
    begin: number;      // Default value: **0**
    end: number;        // Default value: **1**
}
```
`fill` 合法取值原文：`'none'`（No style is applied...）、`'forwards'`（keeps the state at the end）、`'backwards'`（uses the value defined in the first keyframe during delay）、`'both'`。`direction` 合法取值原文：`'normal'`、`'reverse'`、`'alternate'`、`'alternate-reverse'`。
`easing` 合法字符串：声明原文只写 `easing: string`，JSDoc 写 `If the provided string is invalid, **"ease"** is used.`；`@ohos.animator.d.ts:199` `easing(curve: string): SimpleAnimatorOptions;`。SDK 声明文件内未给出 easing 允许字符串的完整枚举列表（这是本节查到的原文边界）。

### 9.10 图层/共享元素/隐式动画相关的其他 API（两次目录列出）

`ls "D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/" | grep -i 'anim\|motion\|transition\|effect'` 命中：
```
@ohos.animator.d.ts
@ohos.effectKit.d.ts
@ohos.graphics.uiEffect.d.ts
@ohos.multimodalAwareness.motion.d.ts
```
`ls .../component/ | grep -i 'anim\|motion\|transition\|effect'` 命中：
```
image_animator.d.ts
page_transition.d.ts
```
各文件头 10 行注释原文均为 Apache 2.0 许可证头（`Copyright (c) ... Huawei Device Co., Ltd.` + `Licensed under the Apache License, Version 2.0`）。按声明内容：
- `@ohos.animator.d.ts`：逐帧动画 createAnimator / AnimatorOptions（见 9.9）。
- `@ohos.effectKit.d.ts`（Copyright 2022）：图像效果处理模块。
- `@ohos.graphics.uiEffect.d.ts`（Copyright 2024）：UI 视觉效果模块。
- `@ohos.multimodalAwareness.motion.d.ts`（Copyright 2025）：多模态运动感知模块。
- `component/image_animator.d.ts`：ImageAnimator 组件声明（帧动画组件，attrs 含 images/state/duration/reverse）。
- `component/page_transition.d.ts`：PageTransitionEnter / PageTransitionExit 组件声明（页面转场）。

**本项命令与原始输出摘录**
```bash
SDK="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets"
grep -n 'interface AnimateParam' "$SDK/component/common.d.ts"   # 3403
sed -n '3380,3470p' "$SDK/component/common.d.ts"   # AnimateParam 全文含 duration 弹簧注释
grep -n 'animateTo\|animateToImmediately\|class TransitionEffect\|static OPACITY\|static asymmetric\|animation(\|combine(' "$SDK/component/common.d.ts"
grep -n 'geometryTransition\|sharedTransition\|interface GeometryTransitionOptions\|interface sharedTransitionOptions\|interface KeyframeAnimateParam\|interface KeyframeState' "$SDK/component/common.d.ts"
grep -n 'keyframeAnimateTo' "$SDK/api/@ohos.arkui.UIContext.d.ts"   # 4926
grep -n 'springMotion\|responsiveSpringMotion\|stepsCurve\|cubicBezierCurve\|springCurve\|interpolatingSpring\|interface ICurve' "$SDK/api/@ohos.curves.d.ts"
grep -n 'declare enum Curve' "$SDK/component/enums.d.ts"   # 909
grep -n 'createAnimator\|interface AnimatorOptions' "$SDK/api/@ohos.animator.d.ts"
ls "$SDK/api/" | grep -i 'anim\|motion\|transition\|effect'
ls "$SDK/component/" | grep -i 'anim\|motion\|transition\|effect'
```

## 第 10 项：设置子页切换没有转场 —— 根因链钉到行

### 10.1 KI 归因核实

grep -c 'profileSubpage' entry/src/main/ets/pages/ProfileSubPages.ets = 0；wc -l = 6410。pages/ProfileSubPages.ets 里 profileSubpage 零命中。

### 10.2 Index.ets 中 this.profileSubpage === 全部 42 行
grep -n 'this.profileSubpage ===' entry/src/main/ets/pages/Index.ets | wc -l = 42。
导航回退判断组（Index.ets:9369-9388，7 行）：9369 REPLACE_RULE_EDIT、9378 DICTIONARY_RULE_EDIT、9380 HIGHLIGHT_TAG_RULE_EDIT、9382 APP_SETTINGS、9384 ALOUD_ENGINE、9386 APP_TRANSLATION_SETTINGS、9388 PRIVACY_NOTICE（原文形如 `if (this.profileSubpage === ProfileRoute.XXX) {`）。
build() 渲染分支组（Index.ets:10349-11222，35 行）：10349 BOOK_SOURCE_MANAGE、10358 BOOK_SOURCE_EDIT、10372 REPLACE_RULES、10397 REPLACE_RULE_EDIT、10417 TXT_TOC_RULE_PREVIEW、10425 TXT_TOC_RULES、10444 DICTIONARY_RULES、10450 DICTIONARY_RULE_EDIT、10455 HIGHLIGHT_TAG_RULES、10461 HIGHLIGHT_TAG_RULE_EDIT、10466 ALL_BOOKMARKS、10468 READ_RECORDS、10487 READ_RECORD_OVERVIEW、10498 CACHE_MANAGEMENT、10505 BOOKSHELF_MANAGE、10515 FILE_MANAGER、10523 PRIVACY_NOTICE、10525 OPEN_SOURCE_LICENSE、10527 ABOUT、10534 AI_CHAT、10536 APP_SETTINGS、10542 APP_THEME_SETTINGS、10807 APP_CUSTOM_THEME、10814 APP_THEME_MANAGE、10822 APP_OTHER_SETTINGS、10829 APP_READ_SETTINGS、11138 APP_ALOUD_SETTINGS、11144 ALOUD_ENGINE、11159 APP_COVER_SETTINGS、11169 APP_DOWNLOAD_CACHE_SETTINGS、11175 APP_AI_SETTINGS、11180 APP_TRANSLATION_SETTINGS、11185 APP_PRIVACY_SETTINGS、11190 APP_BACKUP_SETTINGS、11222 APP_LAB_SETTINGS（原文形如 `} else if (this.profileSubpage === ProfileRoute.XXX) {`）。
赋值/跳转组（单等号 this.profileSubpage = ...）：42 行，起止 Index.ets:1246-11224（命令 grep -nE "this\.profileSubpage =[^=]" entry/src/main/ets/pages/Index.ets）。

### 10.3 渲染分支区间 .transition( 计数
sed -n '10349,11222p' entry/src/main/ets/pages/Index.ets | grep -c '.transition(' = 0。

### 10.4 根容器与 if 条件
外层 if：entry/src/main/ets/pages/Index.ets:10348 `} else if (this.route === AppRoute.PROFILE_SUBPAGE) {` — 条件只含 this.route === AppRoute.PROFILE_SUBPAGE，不含 profileSubpage。
紧邻上一分支的 .transition(this.routeTransition()) 在 Index.ets:10347；Index.ets:10349 内层 if `if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_MANAGE) {` 才含 profileSubpage。awk 扫描 Index.ets:10347-11834 区间内 .transition( 只输出 10347 一行（PROFILE_SUBPAGE 分支内零命中）。

### 10.5 ProfileSubPages.ets 的 struct 与 transition
grep -n "export struct" entry/src/main/ets/pages/ProfileSubPages.ets = 15 个；全文件 .transition( = 3 处（在 1442 / 5024 / 5374，均 `.transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))`）。
| struct 名 | 行号区间 | .transition( 处数 |
| --- | --- | --- |
| BookSourceManagePage | 86-1014 | 0 |
| ReplaceRulesPage | 1015-1561 | 1（:1442） |
| ReplaceRuleEditPage | 1562-2040 | 0 |
| ReplaceRuleGroupSheet | 2041-2312 | 0 |
| TxtTocRulesPage | 2313-2931 | 0 |
| DictionaryRulesPage | 2932-3223 | 0 |
| DictionaryRuleEditPage | 3224-3393 | 0 |
| HighlightTagRulesPage | 3394-3675 | 0 |
| HighlightTagRuleEditPage | 3676-3860 | 0 |
| AllBookmarksPage | 3861-4215 | 0 |
| ReadRecordsPage | 4216-5621 | 2（:5024 / :5374） |
| CacheManagementPage | 5622-5933 | 0 |
| AboutAppPage | 5934-6052 | 0 |
| AppSettingsHomePage | 6053-6128 | 0 |
| AiChatPage | 6129-6410 | 0 |

### 10.6 子页容器横向对照

| 文件 | 行数 | export struct 数 | .transition( 处数 | 行号 |
| --- | --- | --- | --- | --- |
| entry/src/main/ets/pages/ProfileSubPages.ets | 6410 | 15 | 3 | 1442 / 5024 / 5374 |
| entry/src/main/ets/pages/SubscriptionSubPages.ets | 326 | 3 | 3 | 153 / 169 / 314 |
（SubscriptionSubPages.ets struct：SubscriptionRulesPage:14、SubscriptionFavoritesPage:28、SubscriptionSourceManagePage:222；3 处 .transition( 原文同 OPACITY.animation(duration 220, EaseInOut)）。子页容器文件枚举 ls *SubPage*.ets *SubPages*.ets 仅回这两个。）

### 10.7 KI 原文与 VALIDATION 原文并列（原文引用）

左栏 docs/KNOWN-ISSUES.md（原文引用）：
```
1064: ## 动效六批（r347）留下的已知缺口
1066: **KI-MOTION1 设置子页切换没有转场** —— 关联 VALIDATION.md r347 一节批 4
1068: - 现象：r347 给非阅读页的路由分支补了统一转场（进入滑入淡入、退出左移淡出），书架 / 详情页 / 编辑页都有动画；但从「设置」进任何子页（外观、阅读设置、缓存管理、TXT 目录规则、词典管理、书源等等）仍是瞬切。
1069: - 根因：pages/Index.ets 的 PROFILE_SUBPAGE 分支只有一个根容器，子页在 ProfileSubPages.ets 内部按 profileSubpage 状态用 if 换子树。ArkUI 的 transition 只在组件插入/移除时播，根容器不变就看不到转场；要让每层都有转场，得改 ProfileSubPages.ets 里十几处子页选择点各挂一次。
1070: - 补法：在 ProfileSubPages.ets 的每个子页根容器上挂 .transition(...)，函数可以复用 Index.ets 里已公开的 routeTransition() 同一套参数（TransitionEffect.asymmetric，280/220ms）；先在一两个子页上验证观感再铺开。
1071: - 验收：设置列表点「外观」时能看到新页滑入 + 旧页左移淡出；连点两次返回不出现半透明中间态残留。
```
右栏 docs/VALIDATION.md（原文引用）：
```
1569: 1. 设置子页仍无转场。PROFILE_SUBPAGE 这一支的根容器在 profileSubpage 变化时是复用的，transition 只在组件插入/移除时播，挂上去也基本看不到；要真做必须改 ProfileSubPages.ets 内部十几处 if。本批按任务书不做，登记为 KI-MOTION1。
1878: - 没做什么：ReaderPage.ets:5381 动态行高未动（Canvas 自绘，任务书明确排除）；未逐页截图其余设置子页。
```

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -c 'profileSubpage' entry/src/main/ets/pages/ProfileSubPages.ets   # 0
wc -l entry/src/main/ets/pages/ProfileSubPages.ets   # 6410
grep -n 'this.profileSubpage ===' entry/src/main/ets/pages/Index.ets | wc -l   # 42
sed -n '10349,11222p' entry/src/main/ets/pages/Index.ets | grep -c '.transition('   # 0
grep -n 'export struct' entry/src/main/ets/pages/ProfileSubPages.ets   # 15 个
grep -n 'KI-MOTION1' docs/KNOWN-ISSUES.md   # 1066
```

## 第 11 项：r347 动效六批到底落了什么

### 11.1 节标题与行号（docs/VALIDATION.md）

| 文件:行 | 标题 |
| --- | --- |
| docs/VALIDATION.md:1541 | ## 2026-11-16 N 端 r347 动效六批（启动闪屏 / 滚动回弹 / 点击反馈 / 页面转场 / 下拉刷新 / 主页指示器） |
| docs/VALIDATION.md:1547 | ### 做了什么 |
| docs/VALIDATION.md:1558 | ### 上机验证了什么 |
| docs/VALIDATION.md:1567 | ### 没做什么 / 与上游的刻意偏差 |
| docs/VALIDATION.md:1583 | ### 体检 |
| docs/VALIDATION.md:1587 | ### 完成判据自检 |
| docs/VALIDATION.md:1594 | ### 批 6 返工（f035a00） |
| docs/VALIDATION.md:1640 | ## 2026-11-18 N 端 r348~r350 阅读域视觉与手感修复（四批） |

### 11.2 六个提交的原文与改动文件

七个 sha 全部 `git cat-file -t` = commit（均存在）。
| sha | git log -1 --format 原文 | 改动文件（git show --stat） |
| --- | --- | --- |
| a659916 | a659916 2026-11-16 feat(motion): 首帧之前同步预读主题色，消除深色冷启动白闪 | data/StartWindowBackground.ets(+37)、entryability/EntryAbility.ets(+6/-1)、pages/Index.ets(+23/-1)，3 files 64 insertions 2 deletions |
| 7ae172b | 7ae172b 2026-11-16 feat(motion): 纵向滚动容器统一补 EdgeEffect.Spring 回弹 | 36 files 97 insertions/97 deletions，含 components/settings/UiColorSheet.ets 与 pages/ 下 AppAiSettingsPage 等 35 个页面 |
| 1820f68 | 1820f68 2026-11-16 feat(motion): 公共组件与整行可点项补按压反馈 | components/BookGroupCard.ets、TopBar.ets、UiMenu.ets、settings/UiAction.ets、pages/BookshelfPage.ets、pages/Index.ets，6 files 39 insertions 1 deletion |
| b878608 | b878608 2026-11-16 feat(motion): 非阅读页路由补统一转场（进入滑入淡入 / 退出左移淡出） | 仅 entry/src/main/ets/pages/Index.ets，41 insertions |
| 7f19980 | 7f19980 2026-11-16 feat(motion): 书架接上下拉刷新，按分组开关与刷新上限收窄范围 | pages/BookshelfPage.ets(+42/-2)、pages/Index.ets(+40/-6)，2 files 82 insertions 8 deletions |
| 067def6 | 067def6 2026-11-16 feat(motion): 主页下拉刷新换 M3 指示器并改成真刷新，书架同款统一 | components/PullRefreshIndicator.ets(+48 新建)、pages/BookshelfPage.ets(+23/-2)、pages/HomePage.ets(+54/-2)、pages/Index.ets(+16/-3)，4 files 141 insertions 7 deletions |
| f035a00 | f035a00 2026-11-16 fix(motion): 下拉指示器改回 M3 软爆裂形变 + 真旋转，内容层不再被拖走 | components/PullRefreshIndicator.ets、pages/BookshelfPage.ets、pages/HomePage.ets，3 files 221 insertions 28 deletions |

### 11.3 四条自检判据复算（只并列）

| 判据 | 文档写的数（docs/VALIDATION.md:1589-1592） | 实测数 | 差（实测−文档） |
| --- | --- | --- | --- |
| `grep -rn 'EdgeEffect.Spring' --include=*.ets . \| wc -l` | 文档未单列（宽口径） | 55 | — |
| `grep -rn 'edgeEffect(EdgeEffect.Spring' --include=*.ets . \| wc -l` | 97（:1589） | 55 | −42 |
| `grep -rn 'clickEffect' --include=*.ets . \| wc -l` | 6（:1590） | 7 | +1 |
| `grep -rn 'Refresh(' --include=*.ets . \| wc -l` | 2（:1591） | 14 | +12 |
| `grep -rn '首页数据刷新尚未迁移' --include=*.ets . \| wc -l` | 0（:1592） | 0 | 0 |
文档原文（:1589-1592，原文引用）：`edgeEffect(EdgeEffect.Spring 全仓 97 处` / `clickEffect 全仓 6 处（≥5）` / `Refresh( 组件用法 2 处（HomePage.ets:219、BookshelfPage.ets:2595）` / `首页数据刷新尚未迁移 全仓 0 命中`。Refresh( 实测 14 命中含函数名 canPullRefresh/handlePullRefresh、注释与 onRefreshing 等；组件实例化现存 entry/src/main/ets/pages/HomePage.ets:236、entry/src/main/ets/pages/BookshelfPage.ets:2641。

### 11.4 六批代码落点

1. 启动闪屏：`pages/OnboardingPage.ets` 192 行，`.transition(` 4（:81/:97/:112/:139），`animateTo` 1（:58）；原文 `animateTo({ duration: 300, curve: Curve.EaseInOut }, () => this.page += 1);`（:58）、`.transition(TransitionEffect.OPACITY.animation({ duration: 300, curve: Curve.EaseInOut }))`（:81/:97/:112/:139）。批 1 提交 a659916 实际改 StartWindowBackground.ets / EntryAbility.ets / Index.ets，不含 OnboardingPage.ets。
2. 滚动回弹：EdgeEffect.Spring 55 行分布 32 文件：`pages/ProfileSubPages.ets` 11、`pages/ReaderSettingsPage.ets` 6、`pages/SearchPage.ets`/`ReadRecordOverviewPage.ets`/`BookshelfPage.ets` 各 3、`pages/ReaderPage.ets`/`CatalogPage.ets` 各 2、其余 24 文件各 1（详见第 4.7 节）。
3. 点击反馈 clickEffect 7 处逐条（`| 文件:行 | 参数原文 | 挂什么组件 |`）：
| 文件:行 | 参数原文 | 挂什么组件 |
| --- | --- | --- |
| components/BookGroupCard.ets:140 | { level: ClickEffectLevel.LIGHT, scale: 0.96 } | 分组卡片根 Column |
| components/TopBar.ets:340 | { level: ClickEffectLevel.LIGHT, scale: 0.9 } | 顶栏圆形按钮 Stack |
| components/TopBar.ets:359 | { level: ClickEffectLevel.LIGHT, scale: 0.9 } | TopBarBackButton 的 Row |
| components/UiMenu.ets:117 | { level: ClickEffectLevel.LIGHT, scale: 0.97 } | 菜单项 Row |
| pages/BookshelfPage.ets:2797 | { level: ClickEffectLevel.LIGHT, scale: 0.96 } | 书卡 Column |
| pages/Index.ets:3156 | { level: ClickEffectLevel.LIGHT, scale: 0.96 } | 导航 TabItem Row |
| pages/Index.ets:11849 | { level: ClickEffectLevel.LIGHT, scale: 0.92 } | 底栏 TabItem |
4. 页面转场：批 4 提交 b878608 只改 entry/src/main/ets/pages/Index.ets（41 insertions）。
5. 下拉刷新：`components/PullRefreshIndicator.ets` 207 行；import 与使用 `pages/BookshelfPage.ets:21/:494`、`pages/HomePage.ets:10/:92`。Refresh 组件实例化 `pages/HomePage.ets:236` `Refresh({ refreshing: this.refreshing, builder: () => { this.RefreshIndicatorBuilder(); } })`、`pages/BookshelfPage.ets:2641` `Refresh({ refreshing: this.pullRefreshing, builder: () => { this.pullIndicatorBuilder(); } })`；回调体 `pages/HomePage.ets:392` `.onRefreshing(() => { this.handlePullToRefresh(); })`、`pages/BookshelfPage.ets:2881` `.onRefreshing(() => { this.handlePullRefresh(); })`、`:2887` `.pullToRefresh(this.canPullRefresh())`。
6. 主页指示器：`components/PullRefreshIndicator.ets:42` `export struct PullRefreshIndicator`；:11 注释 `MaterialShapes.Circle.transformed(rotateZ(360f / 20))`、:12 `MaterialShapes.SoftBurst`、:20-24 `r(θ) = R - depth * (R - R0) * (1 - cos(corners*θ)) / 2`。Canvas 绘制段 :110-120 原文：`const corners: number = 8;`（:114）、`const outerR: number = 9.6;`（:115）、`const innerR: number = 6.6;`（:116）、`const baseAngle: number = Math.PI / 10;`（:117）；形变/旋转参数 :121-123 `depth = (Math.sin(seconds * Math.PI * 2 / 1.6) + 1) / 2;`、:125 `angle = baseAngle + seconds * Math.PI * 2 / 1.4;`、:131 `const t = Math.min(drag / 120, 1);`、:143 `depth = t * t;`、:163 `angle = baseAngle + t * Math.PI * 5 / 3;`。

### 11.5 「与上游的刻意偏差」13 条原文（docs/VALIDATION.md:1569-1581，原文引用）与代码对应
```
1569: 1. 设置子页仍无转场。PROFILE_SUBPAGE 这一支的根容器在 profileSubpage 变化时是复用的…登记为 KI-MOTION1。
1570: 2. 转场不是整屏宽度滑动。上游 initialOffset = { fullWidth -> fullWidth } 是整屏；本地固定 40 / -60 vp…
1571: 3. 转场时长 280 / 220ms，不是上游的 480 / 360…
1572: 4. TransitionEffect.asymmetric 代替方向感知…
1573: 5. 抽帧粒度约 110ms，比 280/220ms 的单段动画还粗…
1574: 6. 横向 Scroll 12 处没加回弹…
1575: 7. Refresh 用 builder 而不是 refreshingContent…
1576: 8. WebDAV 备份信息不参与下拉刷新…
1577: 9. 浅色模式逐项未验…
1578: 10. bookshelfRefreshingLimit 未上机验证。公式照上游 BookshelfViewModel.kt:1111-1117 写了…
1579: 11. 「刷新中」的自转没有连帧证据…startSpin() 这条路径只有构建验证，没有上机证据。
1580: 12. 批 2 的阅读页滚动模式回弹观感未确认…
1581: 13. 批 1 的冷启动白闪没有次数型证据…
```
代码对应（逐条）：1→`pages/Index.ets:10348`；2→`pages/Index.ets:3481/:3485`；3→`pages/Index.ets:3483/:3487`；4→`pages/Index.ets:3479`；5→未查到对应代码位置（设备取证方法）；6→未查到对应代码位置（缺失陈述）；7→`pages/HomePage.ets:236`、`pages/BookshelfPage.ets:2641`；8→未查到对应代码位置（否定陈述）；9→未查到对应代码位置（验收范围陈述）；10→`pages/Index.ets:7268` `const limit = this.bookshelfLayout.bookshelfRefreshingLimit;`、`:7271` `const target = limit > 0 ? groupBooks.slice(0, limit) : groupBooks;`；11→`components/PullRefreshIndicator.ets:82` `private startSpin(): void {`；12→未查到对应代码位置（设备验收陈述）；13→未查到对应代码位置（取证方法陈述）。

### 11.6 上游 `AppPullToRefresh.kt` 对应段

指定路径 `git show HEAD:app/src/main/java/io/legado/app/ui/widget/components/pullRefresh/AppPullToRefresh.kt | sed -n '95,120p'` 输出空（路径有出入）。`find . -name 'AppPullToRefresh.kt'` 输出 `./app/src/main/java/io/legado/app/ui/widget/components/AppPullToRefresh.kt`（无 pullRefresh 子目录）。正确路径原文：
```kotlin
                }
            )
        PullToRefreshBox(
            isRefreshing = isRefreshing,
            onRefresh = onRefresh,
            modifier = modifier,
            state = state,
            enabled = actualEnabled,
            indicator = {
                PullToRefreshDefaults.LoadingIndicator(
                    state = state,
                    isRefreshing = isRefreshing,
                    modifier = Modifier
                        .padding(top = topPadding)
                        .align(Alignment.TopCenter),
                )
            }
        ) {
            content()
        }
    }
}
```

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n '^#' docs/VALIDATION.md | sed -n '/^1[5-9][0-9][0-9]:/p'
for sha in a659916 7ae172b 1820f68 b878608 7f19980 067def6 f035a00; do git cat-file -t $sha; git log -1 --format='%h %ad %s' --date=short $sha; git show --stat --oneline $sha | head -20; done
cd entry/src/main/ets
grep -rn 'EdgeEffect.Spring' --include=*.ets . | wc -l   # 55
grep -rn 'edgeEffect(EdgeEffect.Spring' --include=*.ets . | wc -l   # 55
grep -rn 'clickEffect' --include=*.ets . | wc -l   # 7
grep -rn 'Refresh(' --include=*.ets . | wc -l   # 14
grep -rn '首页数据刷新尚未迁移' --include=*.ets . | wc -l   # 0
cd /n/HarmonyProjects/legado-with-MD3 && find . -name AppPullToRefresh.kt
```

## 第 12 项：文档里的动效数字，逐条复核

### 12.0 提到「动效」的行号全集

`grep -n '动效' docs/KNOWN-ISSUES.md` → 1064、1484、1562、1566、1567、1568、1619、1625、1795、1806。
`grep -n '动效' docs/VALIDATION.md` → 1541。

### 12.1 复核大表（只并列「文档写的」与「实测」，不判哪个对）

| # | 文档位置(文件:行) | 文档原文（数字半句，原文引用） | 复算命令 | 实测值 | 是否一致 |
| --- | --- | --- | --- | --- | --- |
| 1 | docs/KNOWN-ISSUES.md:1567 | duration: 字面量 82 处 | grep -rhoE 'duration: *[0-9]+' --include=*.ets entry/src/main/ets \| wc -l | 77 | 不一致（差 5） |
| 2 | docs/KNOWN-ISSUES.md:1567 | 用到的时长有 11 种：220(34)/500(21)/300(8)/200(5)/180(2)/600/400/320/280/160 各 1 | 同 #1 分布统计 | 10 种：220(35)/500(24)/300(8)/200(2)/180(2)/160(2)/600/400/320/280 各 1 | 不一致 |
| 3 | docs/KNOWN-ISSUES.md:1567 | 另有 7 处 duration: 后面跟变量 | grep -rn 'duration:' ... \| grep -vE 'duration: *[0-9]+' \| wc -l | 8 | 不一致（差 1） |
| 4 | docs/KNOWN-ISSUES.md:1567 | curve 只有 3 种：Curve.EaseInOut 25 / Curve.EaseOut 5 / Curve.FastOutSlowIn 2 | grep -rhoE 'Curve\.[A-Za-z]+' ... \| sort \| uniq -c | 4 种：EaseInOut 23 / EaseOut 5 / FastOutSlowIn 3 / Friction 1 | 不一致 |
| 5 | docs/KNOWN-ISSUES.md:1568 | 220 这个值出现 34 次 | 同 #2 分布 | 35 | 不一致（差 1） |
| 6 | docs/KNOWN-ISSUES.md:1566 | 上游 tween( 143 处 | cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'tween(' --include=*.kt . \| wc -l | 154 | 不一致（差 11） |
| 7 | docs/KNOWN-ISSUES.md:1566 | spring( 15 处 | grep -rn 'spring(' --include=*.kt . \| wc -l | 16 | 不一致（差 1） |
| 8 | docs/KNOWN-ISSUES.md:1567 | 本地没有动效令牌 | grep -rn 'DURATION_FADE\|DURATION_PAGE_SWITCH' --include=*.ets entry/src/main/ets | 定义点 UiTokens.ets:59/:61；消费点 0 | 并列材料 |
| 9 | docs/KNOWN-ISSUES.md:1568 | 没有常量收口，下次改还得全仓找 | 同 #8 | DURATION_FADE 定义 1/消费 0；DURATION_PAGE_SWITCH 定义 1/消费 0 | 并列材料 |
| 10 | docs/KNOWN-ISSUES.md:1619 | 能力概览表动效行：有底座、无档位，82 处 11 种时长 | 同 #1/#2 | 82→77、11 种→10 种 | 不一致 |
| 11 | docs/VALIDATION.md:1589 | edgeEffect(EdgeEffect.Spring 全仓 97 处 | 见第 11.3 节 | 55 | 不一致（差 42） |
| 12 | docs/VALIDATION.md:1590 | clickEffect 全仓 6 处 | 见第 11.3 节 | 7 | 不一致（差 1） |
| 13 | docs/VALIDATION.md:1591 | Refresh( 组件用法 2 处（HomePage.ets:219、BookshelfPage.ets:2595） | 见第 11.3 节 | 14 命中（组件实例化现取 HomePage.ets:236、BookshelfPage.ets:2641） | 不一致（差 12，行号漂移） |
| 14 | docs/VALIDATION.md:1592 | 首页数据刷新尚未迁移 全仓 0 命中 | 见第 11.3 节 | 0 | 一致 |
| 15 | docs/VALIDATION.md:1552 | 纵向 Scroll 88 处补 EdgeEffect.Spring，Grid 9 处（7 处 alwaysEnabled: true、2 处内嵌 None） | grep -rn 'EdgeEffect.Spring' --include=*.ets . \| wc -l | 55 总计（32 文件），无法自动区分 Scroll/Grid | 未查到 |

能力概览表动效行原文（docs/KNOWN-ISSUES.md:1619，原文引用）：`| 动效 | 有底座、无档位，82 处 11 种时长 | 值得，成本小（收口常量） |`。

### 12.2 令牌两句单独交代（成对数字，不写评价）
`docs/KNOWN-ISSUES.md:1567`「本地没有动效令牌」、`docs/KNOWN-ISSUES.md:1568`「没有常量收口」两句。代码侧成对数字：`components/UiTokens.ets:59` `export const DURATION_FADE: number = 220;`（定义 1 处、消费 0 处）；`components/UiTokens.ets:61` `export const DURATION_PAGE_SWITCH: number = 300;`（定义 1 处、消费 0 处）。消费点命令 `grep -rn 'DURATION_FADE\|DURATION_PAGE_SWITCH' --include=*.ets entry/src/main/ets | grep -v UiTokens.ets` 输出空、退出码 1。

### 12.3 VALIDATION 里其他提到具体处数的句子
`grep -nE '[0-9]+ *处' docs/VALIDATION.md` 命中行号全列：212、356、464、557、1014、1106、1172、1174、1241、1350、1414、1552、1574、1589、1591、1670、1754、1760、1767、1768、1776、1783、1787、1813、1814、1816、1818、1823、1825、1827、1834、1836、1843、1845、1852、1854、1855、1858、1860、1864、1869、1871、1873、1874、1882、1883、1884、1885、1886、1887、1888、1889、1893、1897、1899、1901、1903、1906、1908、1910、1912、1916、1918、1920、1933、1940（共 64 行）。其中动效相关 1552 / 1574 / 1589 / 1591，已列于 #15/#11/#13；其余命中属排版/阴影/形状批次处数，逐行原文可用 `sed -n 'Np' docs/VALIDATION.md` 复取。

### 12.4 未查到清单

1. 上游 `MotionScheme.expressive()` 三个 spec 具体数值。命令 `cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'MotionScheme.expressive' --include=*.kt .` 输出仅 4 处调用（`ui/theme/ThemeComponents.kt:282`、`ui/widget/components/menuItem/RoundDropdownMenu.kt:99/:178`、`ui/widget/components/modalBottomSheet/AppModalBottomSheet.kt:142`），无 spec 数值定义；`find ~/.gradle/caches -iname '*material3*' | head -5` 输出空。**未查到三个 spec 的具体数值**；依赖版本见第 1.2 节（`gradle/libs.versions.toml:57` `material3 = "1.5.0-beta01"`）。
2. 上游 154 处 tween 里有多少在 AnimatedContent 默认 transitionSpec 之外。命令 `grep -rn 'AnimatedContent' --include=*.kt . | wc -l` = 72；`grep -rln 'AnimatedContent' --include=*.kt . | wc -l` = 29；含 AnimatedContent 文件内 tween 数 = 64。**未查到**「transitionSpec 之外」的精确数：tween 调用点与 AnimatedContent 的 transitionSpec 块无静态语法包含关系，grep 正则无法判断块边界，需人工逐处读上下文。
3. 本地 `pages/Index.ets` 36 个设置子页分支各自渲染的组件名（抽 5 个代表性分支）：
- `entry/src/main/ets/pages/Index.ets:10349` `ProfileRoute.BOOK_SOURCE_MANAGE` → `entry/src/main/ets/pages/Index.ets:10350` `BookSourceManagePage({`。
- `entry/src/main/ets/pages/Index.ets:10397` `ProfileRoute.REPLACE_RULE_EDIT` → `entry/src/main/ets/pages/Index.ets:10398` `ReplaceRuleEditPage({`。
- `entry/src/main/ets/pages/Index.ets:10455` `ProfileRoute.HIGHLIGHT_TAG_RULES` → `entry/src/main/ets/pages/Index.ets:10456` `HighlightTagRulesPage({`。
- `entry/src/main/ets/pages/Index.ets:10534` `ProfileRoute.AI_CHAT` → `entry/src/main/ets/pages/Index.ets:10535` `AiChatPage({`。
- `entry/src/main/ets/pages/Index.ets:10807` `ProfileRoute.APP_CUSTOM_THEME` → `entry/src/main/ets/pages/Index.ets:10808` `CustomThemePage({`。
其余 30 个分支（渲染分支组共 35，文档口径 36）：**未逐一取**（命令 `sed -n '10349,11222p' entry/src/main/ets/pages/Index.ets | grep -c 'this.profileSubpage ==='` = 35）。

**本项命令与原始输出摘录**
```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n '动效' docs/KNOWN-ISSUES.md ; grep -n '动效' docs/VALIDATION.md
grep -rhoE 'duration: *[0-9]+' --include=*.ets entry/src/main/ets | wc -l   # 77
grep -rhoE 'Curve\.[A-Za-z]+' --include=*.ets entry/src/main/ets | sort | uniq -c   # EaseInOut 23 / EaseOut 5 / FastOutSlowIn 3 / Friction 1
grep -rn 'DURATION_FADE\|DURATION_PAGE_SWITCH' --include=*.ets entry/src/main/ets | grep -v UiTokens.ets   # 空
sed -n '1615,1622p' docs/KNOWN-ISSUES.md
grep -nE '[0-9]+ *处' docs/VALIDATION.md | head -70
cd /n/HarmonyProjects/legado-with-MD3 && grep -rn "tween(" --include=*.kt . | wc -l   # 154
```

## 汇总表（13 行）

| 项 | 拿到了什么 | 关键数字 | 最需要判断方注意的一处事实 |
| --- | --- | --- | --- |
| 第 0 步 | 两仓库基线 + A–F 关键词复算；duration 三桶分类 | 本地 commit 5400e45；本地 status 68 项；上游 bba5c64 status 空；带数字 duration 76 / 跟变量 8 / 合计 84；三桶 25/50/1 | 开头记录的工作区 68 项未提交改动含 docs/KNOWN-ISSUES.md 与 entry/src/main/ets/pages/* 等，全部为并发会话产物，取证期间持续增长 |
| 第 1 项 | 上游 MotionScheme 挂载点、spec 查找、4 处用法、令牌层检索 | tween( 154 / spring( 16 / MotionScheme 6；ui/animation/ 2 文件 | docs/VALIDATION.md 与 gradle/libs.versions.toml 可查到 MotionScheme.expressive() 的 4 个调用点；M3 源码在 Gradle 缓存中未查到，spec 具体数值未查到 |
| 第 2 项 | tween 值分布、按文件分布、16 处 spring 逐条、六类语义、两工具类、时长常量 | tween( 154；位置参数 52；NAV_SLIDE_DURATION_MILLIS=480 引用 10 处、NAV_FADE_DURATION_MILLIS=360 引用 7 处 | ui/main/ModalOverlaySceneStrategy.kt:37-38 两常量合计覆盖 17 处 tween 实参；其余 tween 时长多为内联字面量 |
| 第 3 项 | UiTokens 动效段原文、四常量成对数字、注释数、import、令牌概念零命中 | UiTokens.ets 65 行；DURATION_FADE 定义 1/消费 0；DURATION_PAGE_SWITCH 定义 1/消费 0；import 10；令牌概念 7 键全 0 | components/UiTokens.ets:59/:61 两个动效常量全仓仅各自定义行一处命中，10 个 import 方均未导入它们 |
| 第 4 项 | duration 三桶明细、动效 inline 逐条、其他桶逐条、跟变量清单、edgeEffect、Refresh | 带数字 76 = 长按 25 + 动效 50 + 其他 1；动效值 220×34、300×8、180×2、200×2、160/280/320/400 各 1；edgeEffect(EdgeEffect.Spring 55 | components/UiTokens.ets:58 的 duration: 220 在注释字符串里，被 JSDoc 命中计入带数字总数但无 API 调用 |
| 第 5 项 | springMotion 30 处 4 组、animateTo 配套 25 处、Curve 32 行、Friction 对照、SDK 曲线工厂 | springMotion 30 = 0.35/0.86 组 22 + 0.35/0.9 组 5 + 0.3/0.85 组 2 + 0.3/0.9 组 1；Curve 23/5/3/1 | components/common.d.ts:3414 原文写明 duration 在配 springMotion 等弹簧曲线时不生效；本地 25 处 animateTo 挂弹簧曲线均未传 duration |
| 第 6 项 | 两个转场函数原文、9 个挂载点、transition 全量分布、组合形态、geometryTransition | routeTransition 8 处挂载 + readerRouteTransition 1 处；.transition( 全仓 46；纯 OPACITY 29；Index.ets if( 828 | pages/Index.ets:3449 的 geometryTransition 仅在注释中出现，本地 .geometryTransition( 调用零命中 |
| 第 7 项 | 六档枚举、映射函数、策略常量、transforms 六档表、draw 函数核查、速度数组、数据链 | ReaderCanvasSurface.ets 3474 行；transforms 有分支 3 档（COVER/SLIDE/FADE），零分支 3 档（SIMULATION/SCROLL/NONE）；速度数组 3 处一致 | reader/ReaderCanvasSurface.ets:139 的 BASE_DURATION_MILLIS=360 全仓仅定义行一处命中；drawPageCurl/drawSlide/drawFade/drawCover 精确名均零命中 |
| 第 8 项 | 7 处 createAnimator 逐条、回调体、ReaderScrollDecay 类、注释自陈 | ReaderPage.ets 9407 行；createAnimator 现取 9 行（7 调用 + 2 注释）；ReaderScrollDecay.DURATION_MILLIS=1200 定义于 ReaderCanvasSurface.ets:393 | pages/ReaderPage.ets:3890 上方注释原文写「不在这里用 animateTo 平移 ArkUI 节点——上游的位移是各页独立变换，不是整块视图移出再移回」 |
| 第 9 项 | 九个 API 的绝对路径 + 行号 + 声明原文，目录文件清单 | AnimateParam:3403；animateTo:5919；keyframeAnimateTo:4926；TransitionEffect:5318；Curve:909；AnimatorOptions:27 等 | component/common.d.ts:3414 JSDoc 原文写明 springMotion/responsiveSpringMotion/interpolatingSpring 配 duration 不生效；Curve 枚举实际声明含 ExtremeDeceleration/Rhythm（任务书参照表未列） |
| 第 10 项 | KI 归因核实、42 行分组、根容器、struct 分布、文档并列 | ProfileSubPages.ets profileSubpage 0 命中、6410 行；Index.ets profileSubpage === 42 行（导航 7 + 渲染 35）；渲染段 .transition( 0 | pages/Index.ets:10348 外层条件 this.route === AppRoute.PROFILE_SUBPAGE 不含 profileSubpage，渲染分支组 Index.ets:10349-11222 内 .transition( 计数为 0 |
| 第 11 项 | 节标题、7 commit、四条判据、六批落点、13 偏差、上游指示器 | 七 sha 全部存在；edgeEffect 55/clickEffect 7/Refresh( 14/0 命中；PullRefreshIndicator 207 行 | docs/VALIDATION.md:1589 写 edgeEffect 全仓 97 处，实测 55（差 42）；批 1 提交 a659916 改的是 StartWindowBackground.ets 等，不含 OnboardingPage.ets |
| 第 12 项 | 动效行号全集、15 行复核大表、令牌成对数字、未查到清单 | KNOWN-ISSUES 动效 10 行、VALIDATION 1 行；duration 82↔77、11 种↔10 种、tween 143↔154、spring 15↔16 | docs/KNOWN-ISSUES.md:1567 写 duration 字面量 82 处，实测 77；同处写 curve 3 种，实测 4 种（多 Curve.Friction 1 处，ReaderSettingsPage.ets:1034） |

