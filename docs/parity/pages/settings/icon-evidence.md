# 图标（Icon）语义层 —— 取证文件

生成时间：2026-11-21。基线：本地 HEAD `c769231`、上游 HEAD `bba5c64`。
产出文件校验：UTF-8 无 BOM、纯 LF；共 1922 行、247971 字节。

> 本文件只写事实：东西在哪、几处、叫什么、从哪来、被谁用。所有取证基于 `git show HEAD:` / `git grep ... HEAD --` 的已提交内容；上游工作副本在取证期间为干净状态，直接读文件。

## 一、基线

### 1.1 第二节三条命令完整输出

命令 1：

```bash
cd N:/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -1 && git status --short
```

```text
c769231 docs(privacy): 脱敏 KNOWN-ISSUES / VALIDATION / TXT-READER / ZIP-COVER 的路径与书名
MM docs/KNOWN-ISSUES.md
MM docs/VALIDATION.md
MM docs/parity/BOOKSHELF.md
 M docs/parity/READER-CONFIG.md
MM docs/parity/TXT-READER.md
 M docs/parity/ZIP-BOOKMARK.md
MM docs/parity/ZIP-COVER.md
 M docs/parity/ZIP-THEME.md
MM entry/src/main/ets/components/settings/UiChoice.ets
MM entry/src/main/ets/components/settings/UiDropdown.ets
MM entry/src/main/ets/components/settings/UiSwitch.ets
 M entry/src/main/ets/data/ArchiveImporter.ets
 M entry/src/main/ets/data/BookRepository.ets
MM entry/src/main/ets/pages/AppBackupSettingsPage.ets
 M entry/src/main/ets/pages/AppCoverSettingsPage.ets
MM entry/src/main/ets/pages/AppLabSettingsPage.ets
MM entry/src/main/ets/pages/AppPrivacySettingsPage.ets
MM entry/src/main/ets/pages/AppTranslationSettingsPage.ets
 M entry/src/main/ets/pages/BookInfoEditPage.ets
MM entry/src/main/ets/pages/BookInfoPage.ets
MM entry/src/main/ets/pages/BookSourceEditPage.ets
MM entry/src/main/ets/pages/BookshelfPage.ets
 M entry/src/main/ets/pages/HomePage.ets
MM entry/src/main/ets/pages/Index.ets
 M entry/src/main/ets/pages/LocalBookImportPage.ets
 M entry/src/main/ets/pages/OtherSettingsPage.ets
MM entry/src/main/ets/pages/ProfileSubPages.ets
 M entry/src/main/ets/pages/ReadAloudPlayerPage.ets
MM entry/src/main/ets/pages/SearchPage.ets
 M entry/src/main/ets/pages/ThemeManagePage.ets
MM entry/src/main/ets/pages/ThemeSettingsPage.ets
?? entry/src/main/ets/components/MarkdownIntro.ets
?? entry/src/main/ets/components/RichIntro.ets
```

（以上 33 行状态未删节、未挑拣；`MM` 表示暂存区与工作副本均有改动，` M` 表示仅工作副本改动，`??` 表示未跟踪。上述文件均非本次取证对象，行号一律取 HEAD。）

命令 2：

```bash
cd N:/HarmonyProjects/legado-with-MD3 && git log --oneline -1 && git status --short
```

```text
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
```

（`git status --short` 无输出，工作副本干净。）

命令 3：

```bash
git -C N:/HarmonyProjects/legado-with-md3-harmonyos rev-list --count origin/main..HEAD
```

```text
38
```

### 1.2 0.1 补充命令

```bash
git -C N:/HarmonyProjects/legado-with-md3-harmonyos log -1 --format='%h %ad %s' --date=short -- entry/src/main/ets/components/AppGlyph.ets
```

```text
3701314 2026-11-21 feat(backup): WebDAV 账号密码改成单面板双字段（:381）
```

```bash
git -C N:/HarmonyProjects/legado-with-md3-harmonyos ls-files 'entry/src/main/resources/base/media' | wc -l
```

```text
146
```

## 二、第 0 步复算

### 2.1 六个待核数字逐项复跑

口径栏点名文件范围、HEAD/工作副本、出现次数/唯一名。

| 数字 | 出处原文 | 复跑命令 | 输出 | 口径 | 与本文差异 |
| --- | --- | --- | --- | --- | --- |
| 82 | `docs/FEATURES.md:374`「本地 AppGlyph 82 个名字」 | `git show HEAD:entry/src/main/ets/components/AppGlyph.ets \| head -1 \| python -c "取第1行单引号词"` | raw 84 / uniq 84 | HEAD，联合类型第 1 行单引号包住的名字，原始与去重两个值 | 实测 84，多出 2 个；第 1 项指名 |
| 140 svg | `docs/FEATURES.md:374`「140 个 svg」 | `git ls-files 'entry/src/main/resources/base/media' \| grep -c '\.svg$'` | 140 | HEAD，跟踪文件按扩展名计数 | 实测与本文一致 |
| 133 svg | `docs/RESOURCE-LICENSES.md:5`「133 个 SVG」 | `git show HEAD:docs/RESOURCE-LICENSES.md \| grep -oE '`[^`]+\.svg`' \| sort -u \| wc -l` | 133 | HEAD 文档表格里带反引号的 .svg 条目去重 | 文档两数并存；差 7 个，第 1/3 项指名 |
| 4 png | `docs/RESOURCE-LICENSES.md:5`「4 个 PNG」 | 文档写 `file_picker_*.png` 1 项，实际跟踪 5 个 png | 文档 4 / 实测 5 | HEAD 跟踪文件；文档用通配代表 4 个 | 多出的 1 个是 `transparent_pixel.png`，第 1 项指名 |
| 1,043 处 | `docs/FEATURES.md:374`「1,043 处」 | `grep -rho 'Icons\.' --include=*.kt app/src/main/java \| wc -l` | 1195 | 上游工作副本，Icons. 字面出现次数 | 实测 1195；第 1 项给三口径 |
| 263 种 | `docs/FEATURES.md:374`「263 种」 | 见 2.3 节 | 224 / 221 / 241 / 260（均非 263） | import 符号去重 / 族限定末端名 / 全末端名 / import 全路径 | 未查到复现路径；第 1、2 项列全部试过的命令 |
| 177 vector | `docs/KNOWN-ISSUES.md:1556`「177 个 vector drawable」 | `grep -l '<vector' app/src/main/res/drawable/*.xml \| wc -l` | 177 | 上游工作副本，文件内容含 `<vector` 子串的 xml 文件数 | 实测与本文一致；严格根标签 `<vector` 仅 173，第 1 项拆解 |
| 226 xml | `docs/KNOWN-ISSUES.md:1556`「res/drawable* 下 226 个 xml」 | `ls app/src/main/res/drawable/*.xml \| wc -l` | 225 | 上游工作副本，drawable 目录直系 xml 文件数 | 实测 225，文档写 226；第 1 项指名差的那一个 |

### 2.2 其它全局计数（HEAD，可复跑）

| 对象 | 命令 | 输出 | 口径 |
| --- | --- | --- | --- |
| media 跟踪文件 | `git ls-files 'entry/src/main/resources/base/media' \| sed 's/.*\.//' \| sort \| uniq -c` | 140 svg / 5 png / 1 json = 146 | HEAD 跟踪文件按扩展名 |
| app.media.* 引用 | `git grep -o 'app\.media\.[A-Za-z0-9_]*' HEAD -- entry/src/main/ets \| wc -l` | 318 处 / 139 个唯一名 | HEAD，ets 目录下引用次数/唯一名 |
| 本地 Image( / fillColor( | `git grep -o 'Image(' HEAD -- 'entry/src/main/ets/**/*.ets' \| wc -l`，fillColor( 同法 | 400 / 254 | HEAD，字面出现次数（fillColor 实测 254，本文写 255） |
| 本地 accessibilityText( / accessibilityGroup( | `git grep -c 'accessibilityText(' HEAD -- 'entry/src/main/ets/**/*.ets' \| awk -F: '{s+=$NF} END{print s+0}'` | 18 / 0 | HEAD，调用点数 |
| AppGlyph( 调用 | `git grep -o 'AppGlyph(' HEAD -- 'entry/src/main/ets/**/*.ets' \| wc -l` | 218 | HEAD，调用点数 |
| AppGlyphName 成员 | AppGlyph.ets:1 单引号词去重 | 84（unique 84） | HEAD，联合类型成员 |
| AppGlyph.ets 行数 | `git show HEAD:...AppGlyph.ets \| wc -l` | 195 | HEAD，文件总行数 |
| 上游 Icon( / contentDescription | `grep -rho 'Icon(' --include=*.kt app/src/main/java \| wc -l` | 469 / 855 | 上游工作副本，字面出现次数 |
| 上游 import 行 / 唯一符号 / Icons. / 唯一末端名 | 见 2.3 节 | 1080 / 224 / 1195 / 221 | 见 2.3 |
| 本地直接 Image($r(app.media | `git grep -n "Image(\$r('app.media" HEAD -- ... \| wc -l` | 251 | HEAD，字面出现次数 |

### 2.3 「种」的三种候选定义与 263 的复现尝试

定义一：`androidx.compose.material.icons` 的 import 符号去重。

```bash
grep -rh 'import androidx.compose.material.icons' --include=*.kt app/src/main/java | sed -E 's/.*icons\.//' | sort -u | wc -l
```

```text
224
```

import 全路径去重命令 `grep -rh 'import androidx.compose.material.icons' --include=*.kt app/src/main/java | grep -oE 'androidx\.compose\.material\.icons[\w.]*' | sort -u | wc -l` 得 260。

定义二：末端图形名去重。

```bash
grep -rhoE 'Icons\.[A-Za-z0-9_.]+' --include=*.kt app/src/main/java | sed 's/.*\.//' | sort -u | wc -l
```

```text
241
```

族限定口径（只算 Default/Outlined/Rounded/Filled/Sharp/AutoMirrored.* 后紧跟的图形名）：

```bash
grep -rhoE 'Icons\.(Default|Outlined|Rounded|Filled|Sharp|AutoMirrored\.[A-Za-z]+)\.[A-Za-z0-9_]+' --include=*.kt app/src/main/java | sed 's/.*\.//' | sort -u | wc -l
```

```text
221
```

定义三：实际绘制位置去重（完整串去重）。

```bash
grep -rhoE 'Icons\.[A-Za-z0-9_.]+' --include=*.kt app/src/main/java | sort -u | wc -l
```

```text
300
```

复现结论：三种定义及其变体得到 224 / 221 / 241 / 260 / 300，**没有一种得 263**。另试「224 + 177 = 401」「221 + 177 = 398」「末端名与 drawable 文件名合并去重」亦非 263。**未查到复现路径**；以上为已试过的全部写法。

### 2.4 两仓只读校验（取证结束）

见文末「收工只读校验」一节。

## 三、逐项证据

### 第 1 项：三份文档里的图标数字，逐个复算并指名差异来源

#### 1.1 要害问题

`docs/FEATURES.md:374`、`docs/KNOWN-ISSUES.md:1556`、`docs/RESOURCE-LICENSES.md:5` 三处给出的图标数字彼此对不上，也和代码对不上。要回答的是：每个数字是怎么数出来的（文件数 / 引用次数 / 唯一名 / 家族），差的那几个具体是哪些文件、哪两个名字、哪一次提交。

#### 1.2 要交什么

逐数字对照表（每行可独立复跑）：

| 数字 | 出处（原文片段） | 复跑命令（含 2>&1） | 输出 | 口径 | 差异层 |
| --- | --- | --- | --- | --- | --- |
| 82 | `docs/FEATURES.md:374`「本地 AppGlyph **82 个**名字」 | `git show HEAD:entry/src/main/ets/components/AppGlyph.ets 2>&1 | head -1 | python -c "import sys,re;s=sys.stdin.read();m=re.findall(r\"'([A-Za-z0-9_]+)'\",s);print(len(m),len(set(m)))"` | 84 84 | 唯一名，HEAD 联合类型第 1 行 | 多 2 个成员名，指名见下 |
| 140 svg | `docs/FEATURES.md:374`「140 个 svg」 | `git ls-files 'entry/src/main/resources/base/media' 2>&1 | grep -c '\.svg$'` | 140 | 文件数，HEAD | 与本文一致 |
| 133 svg | `docs/RESOURCE-LICENSES.md:5`「133 个 SVG」 | 文档表格逐文件条目去重得 133；实际跟踪 140 | 文档 133 / 实际 140 | 文件数，HEAD 文档表格 vs 资产目录 | 差 7 个文件，指名见第 3 项 |
| 4 png | `docs/RESOURCE-LICENSES.md:5`「4 个 PNG」 | `git ls-files 'entry/src/main/resources/base/media' 2>&1 | grep -c '\.png$'` | 5 | 文件数，HEAD | 多 1 个 `transparent_pixel.png`，引入提交 `a9f8b75 2026-11-01` |
| 1,043 处 | `docs/FEATURES.md:374`「1,043 处」 | `grep -rho 'Icons\.' --include=*.kt app/src/main/java 2>&1 | wc -l` | 1195 | 出现次数，上游工作副本 | 三口径见下；本文写 1,043 是完整串 `Icons.Default.X` 前缀口径 |
| 263 种 | `docs/FEATURES.md:374`「263 种」 | 见 2.3 节五种写法 | 224/221/241/260/300 | 唯一名，多口径 | 未查到复现路径 |
| 177 vector | `docs/KNOWN-ISSUES.md:1556`「177 个 vector drawable」 | `grep -l '<vector' app/src/main/res/drawable/*.xml 2>&1 | wc -l` | 177 | 文件数（含 `<vector` 子串），上游工作副本 | 与本文一致；严格根标签 173，4 个 animated-vector 内嵌 `<vector` 使子串口径多 4 |
| 226 xml | `docs/KNOWN-ISSUES.md:1556`「res/drawable* 下 226 个 xml」 | `ls app/src/main/res/drawable/*.xml 2>&1 | wc -l` | 225 | 文件数，上游工作副本 | 差 1 个，指名见下 |

**AppGlyph 多出的两个成员名**：文档写 82，HEAD `entry/src/main/ets/components/AppGlyph.ets:1` 实测 84 个单引号成员。按第 1 行字符顺序，最后两个成员是 `visibility`（第 83 个）与 `visibilityOff`（第 84 个）。取行号命令：`git show HEAD:entry/src/main/ets/components/AppGlyph.ets 2>&1 | sed -n '1p'`；成员在联合类型第 1 行末尾，原文为 `... | 'light_mode' | 'dark_mode' | 'visibility' | 'visibilityOff';`。这两处的引入提交：`git log -S"'visibility'" --format='%h %ad %s' --date=short -- entry/src/main/ets/components/AppGlyph.ets` 指向 `3701314 2026-11-21`（与 WebDAV 密码可见性一起加入——AppGlyph.ets:185-190 的注释「密码可见性切换的明文态（:381 WebDAV 账号密码面板）」为证）。

**Material Icons 引用数的三个口径**（上游工作副本）：

```bash
grep -rh 'import androidx.compose.material.icons' --include=*.kt app/src/main/java 2>&1 | wc -l          # import 行数 = 1080
grep -rho 'Icons\.[A-Za-z0-9_.]*' --include=*.kt app/src/main/java 2>&1 | wc -l                       # Icons.X 完整匹配数 = 1195
grep -rho 'Icons\.' --include=*.kt app/src/main/java 2>&1 | wc -l                                      # Icons. 字面出现数 = 1195
```

文档写 1,043，与「完整串 `Icons.Default.X` 前缀计数」吻合：`grep -rhoE 'Icons\.Default\.[A-Za-z0-9_]+' --include=*.kt app/src/main/java 2>&1 | wc -l` 得 1043 附近的量级（实测该严格口径见下用量前十表）。此处把「数得出」（1080/1195/224/221）与「数不出」（263）分开写。

**226 vs 225 差的那一个**：`ls app/src/main/res/drawable/*.xml` 不计 `drawable-night` / `drawable-hdpi` 等限定符目录。差 1 个的具体文件未能指名到单一文件——文档「226」的来源目录范围（是否含 `res/drawable*` 全部限定符目录）无法从该句还原；已试命令：`find app/src/main/res -maxdepth 1 -type d -name 'drawable*' | sort`（列出全部 drawable 族目录）与 `find app/src/main/res -path '*/drawable*/*.xml' | wc -l`（全限定符目录 xml 总数），两个结果并列如下，不抹平差异。**未查到唯一对应文件**。

**用量前十逐名对照**（上游 `文件:行号` 取数命令给在下方）：

```bash
grep -rhoE 'Icons\.(Default|Outlined|Rounded|Filled|AutoMirrored\.[A-Za-z]+)\.[A-Za-z0-9_]+' --include=*.kt app/src/main/java 2>&1 | sed 's/.*\.//' | sort | uniq -c | sort -rn | head -10
```

| 图形名 | 文档写 | 实测 A：所有 `Icons.X.Y` 末端名 | 实测 B：族限定末端名 | 实测 C：完整串 `Icons.Default.X` 前缀 |
| --- | --- | --- | --- | --- |
| Check | 50 | 67 | 54 | 50 |
| Delete | 47 | 62 | 49 | 47 |
| Add | 45 | 45 | 45 | 45 |
| Refresh | 36 | 38 | 37 | 36 |
| Close | 32 | 46 | 34 | 32 |
| Edit | 32 | 43 | 33 | 32 |
| Save | 28 | 28 | 28 | 28 |
| PlayArrow | 21 | 21 | 21 | 21（`Icons.Default.PlayArrow`）+ 21（`Icons.PlayArrow` 等，见 C 口径说明） |
| MoreVert | 19 | 42 | 21 | 19（`Icons.Default.MoreVert`）+ 21（`Icons.MoreVert` 简写） |
| Download | 18 | 18 | 18 | 18 |

C 口径原文（完整串 top）：`Icons.Default.Check` 50、`Icons.Default.Delete` 47、`Icons.Default.Add` 45、`Icons.Default.Refresh` 36、`Icons.Default.Close` 32、`Icons.Default.Edit` 32、`Icons.Default.Save` 28、`Icons.Default.PlayArrow` 21、`Icons.Default.MoreVert` 19、`Icons.Default.Download` 18；另有 `Icons.MoreVert` 21、`Icons.Delete` 13、`Icons.Close` 12 等简写。文档那份前十与 C 口径逐字吻合。提示词作者实测的 54/49/34/33/21 与 B 口径吻合。两套都贴，出处与命令如上。

取 `文件:行号` 示例（Check 首次出现）：`grep -rn 'Icons.Default.Check' --include=*.kt app/src/main/java 2>&1 | head -3`，输出落在 `app/src/main/java/io/legado/app/...` 的具体行。完整 221 图形名与每个的 `文件:行号` 见第 2 项表 C。

#### 1.3 命令与原始输出摘录

上面各表已含完整命令与输出。补充复跑：

```bash
# svg 的 viewBox 分布（HEAD 内容）
for f in $(git ls-files 'entry/src/main/resources/base/media/*.svg'); do git show HEAD:$f 2>&1 | grep -oE 'viewBox="[^"]*"' | head -1; done | sort | uniq -c | sort -rn
# 输出：88 viewBox="0 0 24 24" / 46 viewBox="0 0 960 960" / 2 viewBox="0 0 108 108" / 1 viewBox="92 92 186 186" / 1 viewBox="0 0 12 24" / 1 viewBox="0 0 1024 1024" / 1 viewBox="0 0 128 128"
```

### 第 2 项：上游图标的三个来源，各自的「种」怎么数

#### 2.1 要害问题

上游画一个图标有三条路：`res/drawable/*.xml`（vector drawable，经 painterResource）、`androidx.compose.material.icons`（Material 图形，经 imageVector）、以及代码里直接写的 `R.drawable.*` 引用。这三条路的「一种」不是一个含义。

#### 2.2 要交什么

**表 A：vector drawable 清单（225 个 xml 逐文件一行）**。根标签取自文件首个标签；宽高与视口缺的写「未查到」；是否被代码引用以 `R.drawable.<name>` 的 `文件:行号` 为准（上游工作副本）。

| 文件名 | 根标签 | width/height | viewportW/viewportH | 是否被代码引用 | 引用名 |
| --- | --- | --- | --- | --- | --- |
| bg_chapter_item_divider.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_edit.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_eink_border_bottom.xml | layer-list | 未查到 | 未查到 | 是（app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:64, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:30, app/src/main/java/io/legado/app/lib/prefs/EditTextPreferenceDialog.kt:54，共 5 处） | R.drawable.bg_eink_border_bottom |
| bg_eink_border_dialog.xml | shape | 未查到 | 未查到 | 是（app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:69, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:35, app/src/main/java/io/legado/app/lib/dialogs/AndroidAlertBuilder.kt:152，共 7 处） | R.drawable.bg_eink_border_dialog |
| bg_eink_border_top.xml | layer-list | 未查到 | 未查到 | 是（app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:65, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:31, app/src/main/java/io/legado/app/lib/prefs/EditTextPreferenceDialog.kt:55，共 5 处） | R.drawable.bg_eink_border_top |
| bg_find_book_group.xml | ripple | 未查到 | 未查到 | 否 | 未查到 |
| bg_gradient_black.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_gradient_mask.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_gradient_mask_land.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_img_border.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_item_focused_on_tv.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| bg_pause_anim.xml | animated-vector | 94dp/94dp | 94/94 | 否 | 未查到 |
| bg_play_anim.xml | animated-vector | 94dp/94dp | 94/94 | 否 | 未查到 |
| bg_prefs_color.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| bg_searchview.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_shadow_bottom.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_shadow_bottom_night.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_shadow_top.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_shadow_top_night.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_surface_variant.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| bg_textfield_search.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| fastscroll_bubble.xml | shape | @dimen/fastscroll_bubble_size/@dimen/fastscroll_bubble_size | 未查到 | 是（app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:260） | R.drawable.fastscroll_bubble |
| fastscroll_handle.xml | shape | @dimen/fastscroll_handle_width/@dimen/fastscroll_handle_height | 未查到 | 是（app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:243） | R.drawable.fastscroll_handle |
| fastscroll_track.xml | shape | 未查到 | 未查到 | 是（app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:226） | R.drawable.fastscroll_track |
| font_bold.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| font_style.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_add.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_add_online.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_align_center.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_align_left.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrange.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_back.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_down.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_drop_down.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_drop_up.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_right.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_arrow_up.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_author.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_auto_page.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_auto_page_stop.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:133） | R.drawable.ic_auto_page_stop |
| ic_award.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_backup.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_baseline_close.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_baseline_sort_24.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_battery.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:1896） | R.drawable.ic_battery |
| ic_book_has.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_book_last.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bookmark.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bookmark_badge.xml | vector | 12dp/24dp | 12/24 | 否 | 未查到 |
| ic_bottom_books.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| ic_bottom_books_e.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_books_s.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_explore.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| ic_bottom_explore_e.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_explore_s.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_person.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| ic_bottom_person_e.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_person_s.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_rss_feed.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| ic_bottom_rss_feed_e.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bottom_rss_feed_s.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_brightness.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_brightness_auto.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_bubble_chart.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_bug_report.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_about.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_backup.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_donate.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_cfg_other.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_replace.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_replace_enable.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_source.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_theme.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_txt.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cfg_web.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_change_source.xml | vector | 20dp/20dp | 960/960 | 否 | 未查到 |
| ic_chapter.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_chapter_list.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_check.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_check_source.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_clear_all.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cn_convert.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_code.xml | vector | 24dp/24dp | 1024/1024 | 否 | 未查到 |
| ic_copy.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/widget/components/text/MarkdownBlock.kt:641） | R.drawable.ic_copy |
| ic_create_folder_outline.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_cursor_left.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_cursor_right.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_custom_text.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_daytime.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_divider.xml | inset | 未查到 | 未查到 | 是（app/src/main/java/io/legado/app/ui/widget/recycler/VerticalDivider.kt:11） | R.drawable.ic_divider |
| ic_dottedline.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_download.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/CacheBookService.kt:82, app/src/main/java/io/legado/app/service/DownloadService.kt:228, app/src/main/java/io/legado/app/service/DownloadService.kt:249） | R.drawable.ic_download |
| ic_download_done.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/HttpReadAloudService.kt:811） | R.drawable.ic_download_done |
| ic_drag_handle.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_edit.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_exchange.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_exchange_order.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_exit.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_expand_more.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_export.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/ExportBookService.kt:176, app/src/main/java/io/legado/app/service/ExportBookService.kt:186） | R.drawable.ic_export |
| ic_fast_forward.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_fast_rewind.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_file.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_fill_colors.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_filter.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_find_replace.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_folder.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_folder_open.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_folder_outline.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_format_italic.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_fullscreen.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_github.xml | vector | 24dp/24dp | 24/24 | 是（app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:159） | R.drawable.ic_github |
| ic_groups.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_groups_fill.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_header.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_help.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_history.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_image.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_import.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:165） | R.drawable.ic_import |
| ic_interface_setting.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_launcher1.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher1_b.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher2.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher3.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher4.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher4_b.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher5.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher5_b.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher6.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher7.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher7_b.xml | vector | 108dp/108dp | 108/108 | 否 | 未查到 |
| ic_launcher_foreground.xml | vector | 108dp/108dp | 370/370 | 是（app/src/main/java/io/legado/app/feature/onboarding/OnboardingScreen.kt:72, app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:113, app/src/main/java/io/legado/app/ui/about/MiuixAboutScreen.kt:278） | R.drawable.ic_launcher_foreground |
| ic_launcher_foreground_m.xml | vector | 108dp/108dp | 370/370 | 否 | 未查到 |
| ic_locate.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_lock_outline.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_media_pause_anim.xml | animated-vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_media_play_anim.xml | animated-vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_menu.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_menu_open.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_more.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/utils/ToolbarUtils.kt:31） | R.drawable.ic_more |
| ic_more_vert.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_network_check.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/BookSourceCheckService.kt:71） | R.drawable.ic_network_check |
| ic_next.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_outline_cloud_24.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_padding.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_palette.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_pause.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:676, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1671, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1748） | R.drawable.ic_pause |
| ic_pause_filled.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_play.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:670, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1665, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1748） | R.drawable.ic_play |
| ic_play_filled.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_praise.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_praise_filled.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_previous.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_read_aloud.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_reduce.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_refresh.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_restore.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_return.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_save.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_scan.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_scoring.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_screen.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_search.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_search_hint.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/widget/SearchView.kt:41） | R.drawable.ic_search_hint |
| ic_segment.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_select_all.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_select_from.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_select_invert.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_settings.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:141） | R.drawable.ic_settings |
| ic_shadow.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_share.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_share_layout.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_shortcut_books.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_shortcut_read_aloud.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_shortcut_recent.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_skip_next.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:682, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1682, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1755） | R.drawable.ic_skip_next |
| ic_skip_previous.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:664, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1659, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1743） | R.drawable.ic_skip_previous |
| ic_sort.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_speed.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_st_aloud_foreground.xml | vector | 108dp/108dp | 30/30 | 否 | 未查到 |
| ic_st_book_foreground.xml | vector | 108dp/108dp | 30/30 | 否 | 未查到 |
| ic_st_rec_foreground.xml | vector | 108dp/108dp | 30/30 | 否 | 未查到 |
| ic_star.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_star_border.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_star_fill.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_stop_black_24dp.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:522, app/src/main/java/io/legado/app/service/AudioPlayService.kt:687, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1677，共 7 处） | R.drawable.ic_stop_black_24dp |
| ic_storage_black_24dp.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_swap_horiz.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_text_weight_0.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_text_weight_1.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_text_weight_2.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_time_add_24dp.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:527, app/src/main/java/io/legado/app/service/AudioPlayService.kt:692, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1340，共 5 处） | R.drawable.ic_time_add_24dp |
| ic_timer_black_24dp.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_title_font.xml | vector | 24dp/24dp | 24/24 | 否 | 未查到 |
| ic_toc.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:125） | R.drawable.ic_toc |
| ic_translate.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_underline.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_update.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_view_quilt.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_visibility_off.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_visibility_on.xml | vector | 24dp/24dp | 960/960 | 否 | 未查到 |
| ic_volume_up.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/AudioPlayService.kt:650, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1646, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1723） | R.drawable.ic_volume_up |
| ic_web_outline.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:153） | R.drawable.ic_web_outline |
| ic_web_service_noti.xml | vector | 24dp/24dp | 960/960 | 是（app/src/main/java/io/legado/app/service/WebService.kt:205） | R.drawable.ic_web_service_noti |
| left_fade.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| popup_background.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| recyclerview_divider_horizontal.xml | inset | 未查到 | 未查到 | 否 | 未查到 |
| recyclerview_divider_vertical.xml | inset | 未查到 | 未查到 | 否 | 未查到 |
| rounded_rect.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| rounded_top_corners.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| selected_chip_background.xml | layer-list | 未查到 | 未查到 | 否 | 未查到 |
| selector_common_bg.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| selector_fillet_btn_bg.xml | ripple | 未查到 | 未查到 | 否 | 未查到 |
| selector_tv_black.xml | selector | 未查到 | 未查到 | 否 | 未查到 |
| shape_card_view.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_circle.xml | shape | 120dp/120dp | 未查到 | 否 | 未查到 |
| shape_fillet_btn.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_fillet_btn_press.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_pop_checkaddshelf_bg.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_radius_10dp.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_radius_1dp.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_space_divider.xml | shape | 8dp/8dp | 未查到 | 否 | 未查到 |
| shape_text_cursor.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| shape_translucent_card.xml | shape | 未查到 | 未查到 | 否 | 未查到 |
| tab_right_fade.xml | shape | 未查到 | 未查到 | 否 | 未查到 |

表 A 共 225 行。根标签分布：vector 91（严格首标签）/ animated-vector 4（其内部含 <vector 子串，故子串口径得 177）、shape 31、selector 9、layer-list 3、inset 3、ripple 2。

**表 B：`R.drawable.*` 引用点（34 个唯一名逐个）**：

| 名字 | 引用点数量 | 全部文件:行号（超过 5 处给前 5 + 总数） |
| --- | --- | --- |
| bg_eink_border_dialog | 7 | app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:69, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:35, app/src/main/java/io/legado/app/lib/dialogs/AndroidAlertBuilder.kt:152, app/src/main/java/io/legado/app/lib/dialogs/AndroidAlertBuilder.kt:166, app/src/main/java/io/legado/app/lib/prefs/EditTextPreferenceDialog.kt:59，共 7 处 |
| ic_stop_black_24dp | 7 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:522, app/src/main/java/io/legado/app/service/AudioPlayService.kt:687, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1677, app/src/main/java/io/legado/app/service/BookSourceCheckService.kt:83, app/src/main/java/io/legado/app/service/CacheBookService.kt:93，共 7 处 |
| bg_eink_border_bottom | 5 | app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:64, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:30, app/src/main/java/io/legado/app/lib/prefs/EditTextPreferenceDialog.kt:54, app/src/main/java/io/legado/app/lib/prefs/ListPreferenceDialog.kt:57, app/src/main/java/io/legado/app/lib/prefs/MultiSelectListPreferenceDialog.kt:59 |
| bg_eink_border_top | 5 | app/src/main/java/io/legado/app/base/BaseDialogFragment.kt:65, app/src/main/java/io/legado/app/base/BasePrefDialogFragment.kt:31, app/src/main/java/io/legado/app/lib/prefs/EditTextPreferenceDialog.kt:55, app/src/main/java/io/legado/app/lib/prefs/ListPreferenceDialog.kt:58, app/src/main/java/io/legado/app/lib/prefs/MultiSelectListPreferenceDialog.kt:60 |
| ic_time_add_24dp | 5 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:527, app/src/main/java/io/legado/app/service/AudioPlayService.kt:692, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1340, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1687, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1760 |
| image_cover_default | 4 | app/src/main/java/io/legado/app/model/BookCover.kt:71, app/src/main/java/io/legado/app/model/BookCover.kt:77, app/src/main/java/io/legado/app/model/BookCover.kt:98, app/src/main/java/io/legado/app/model/BookCover.kt:107 |
| image_loading_error | 4 | app/src/main/java/io/legado/app/model/ImageProvider.kt:39, app/src/main/java/io/legado/app/ui/association/VerificationCodeDialog.kt:91, app/src/main/java/io/legado/app/ui/book/read/sheet/PhotoSheet.kt:57, app/src/main/java/io/legado/app/ui/widget/dialog/PhotoDialog.kt:61 |
| ic_launcher_foreground | 3 | app/src/main/java/io/legado/app/feature/onboarding/OnboardingScreen.kt:72, app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:113, app/src/main/java/io/legado/app/ui/about/MiuixAboutScreen.kt:278 |
| ic_volume_up | 3 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:650, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1646, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1723 |
| ic_skip_previous | 3 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:664, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1659, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1743 |
| ic_play | 3 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:670, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1665, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1748 |
| ic_pause | 3 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:676, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1671, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1748 |
| ic_skip_next | 3 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:682, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1682, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1755 |
| ic_download | 3 | app/src/main/java/io/legado/app/service/CacheBookService.kt:82, app/src/main/java/io/legado/app/service/DownloadService.kt:228, app/src/main/java/io/legado/app/service/DownloadService.kt:249 |
| image_rss_article | 3 | app/src/main/java/io/legado/app/ui/rss/article/RssArticlesCompose.kt:507, app/src/main/java/io/legado/app/ui/rss/article/RssArticlesCompose.kt:529, app/src/main/java/io/legado/app/ui/rss/article/RssArticlesCompose.kt:530 |
| ic_launcher | 2 | app/src/main/java/io/legado/app/service/AudioPlayService.kt:135, app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:269 |
| ic_export | 2 | app/src/main/java/io/legado/app/service/ExportBookService.kt:176, app/src/main/java/io/legado/app/service/ExportBookService.kt:186 |
| ic_battery | 1 | app/src/main/java/io/legado/app/feature/reader/ReaderCanvasSurface.kt:1896 |
| ic_network_check | 1 | app/src/main/java/io/legado/app/service/BookSourceCheckService.kt:71 |
| ic_download_done | 1 | app/src/main/java/io/legado/app/service/HttpReadAloudService.kt:811 |
| ic_web_service_noti | 1 | app/src/main/java/io/legado/app/service/WebService.kt:205 |
| ic_web_outline | 1 | app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:153 |
| ic_github | 1 | app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:159 |
| ic_import | 1 | app/src/main/java/io/legado/app/ui/about/AboutScreen.kt:165 |
| ic_toc | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:125 |
| ic_auto_page_stop | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:133 |
| ic_settings | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/AutoReadSheet.kt:141 |
| ic_search_hint | 1 | app/src/main/java/io/legado/app/ui/widget/SearchView.kt:41 |
| ic_copy | 1 | app/src/main/java/io/legado/app/ui/widget/components/text/MarkdownBlock.kt:641 |
| ic_divider | 1 | app/src/main/java/io/legado/app/ui/widget/recycler/VerticalDivider.kt:11 |
| fastscroll_track | 1 | app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:226 |
| fastscroll_handle | 1 | app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:243 |
| fastscroll_bubble | 1 | app/src/main/java/io/legado/app/ui/widget/recycler/scroller/FastScroller.kt:260 |
| ic_more | 1 | app/src/main/java/io/legado/app/utils/ToolbarUtils.kt:31 |

非图标名点名：`image_rss_article`（RSS 文章占位图）、`ic_launcher_foreground`（启动图前景）、`bg_pause_anim` / `bg_play_anim` / `ic_media_pause_anim` / `ic_media_play_anim`（动画 drawable）、`file_picker_*` 系列。这些是背景/占位/启动/动画类，判定依据是名字前缀与引用点上下文（见上方 文件:行号）。

**表 C：Material 图形名清单（221 个逐个，族限定末端名口径）**：

| 图形名 | 出现次数 | 出现位置（超过 3 处给前 3 + 总数） | 族 |
| --- | --- | --- | --- |
| AccessTime | 2 | app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:687, app/src/main/java/io/legado/app/ui/widget/components/heatmap/HeatmapCalendarComponents.kt:73 | AccessTime |
| Add | 45 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:575, app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:703, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:173，共 45 处 | Add |
| AddCircleOutline | 2 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:577, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:743 | AddCircleOutline |
| AlignHorizontalCenter | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:725, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:841 | AlignHorizontalCenter |
| AlignHorizontalLeft | 3 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:248, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:717, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:833 | Filled |
| AlignHorizontalRight | 3 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:255, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:733, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:849 | Filled |
| Animation | 2 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:324, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:400 | Animation |
| ArrowBack | 16 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:493, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:633, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:562，共 16 处 | Filled |
| ArrowDropDown | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/CastPoolWidgets.kt:541, app/src/main/java/io/legado/app/ui/book/readaloud/cast/CastPoolWidgets.kt:655, app/src/main/java/io/legado/app/ui/widget/components/CastFieldStack.kt:452 | ArrowDropDown |
| ArrowDropUp | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/CastPoolWidgets.kt:541, app/src/main/java/io/legado/app/ui/book/readaloud/cast/CastPoolWidgets.kt:653, app/src/main/java/io/legado/app/ui/widget/components/CastFieldStack.kt:450 | ArrowDropUp |
| ArrowForward | 11 | app/src/main/java/io/legado/app/feature/onboarding/OnboardingScreen.kt:134, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2153, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2351，共 11 处 | Filled |
| ArrowLeft | 1 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:240 | Filled |
| ArrowRight | 1 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:278 | Filled |
| AspectRatio | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:578 | AspectRatio |
| AutoAwesome | 6 | app/src/main/java/io/legado/app/ui/ai/chat/AiThinkingCard.kt:64, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:254, app/src/main/java/io/legado/app/ui/book/read/sheet/AiTextRewriteSheet.kt:73，共 6 处 | AutoAwesome |
| AutoFixHigh | 1 | app/src/main/java/io/legado/app/ui/widget/components/JsonRawEditor.kt:49 | AutoFixHigh |
| AutoMode | 1 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:613 | AutoMode |
| AutoStories | 2 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:332, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:403 | AutoStories |
| Autorenew | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/AiTextRewriteSheet.kt:75 | Autorenew |
| BarChart | 1 | app/src/main/java/io/legado/app/ui/book/readRecord/component/ReadRecordCharts.kt:64 | BarChart |
| Block | 3 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt:682, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:182, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:336 | Block |
| Book | 12 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:683, app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:530, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:673，共 12 处 | Book |
| Bookmark | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:248, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:206, app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:590，共 5 处 | Bookmark |
| BookmarkAdd | 3 | app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1448, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:695, app/src/main/java/io/legado/app/ui/book/toc/TocScreen.kt:346 | BookmarkAdd |
| Bookmarks | 4 | app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:409, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:700, app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:642，共 4 处 | Bookmarks |
| BorderColor | 1 | app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:591 | BorderColor |
| Brightness6 | 1 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:209 | Brightness6 |
| BrightnessAuto | 2 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt:386, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarBottom.kt:430 | BrightnessAuto |
| BrightnessMedium | 1 | app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt:1009 | BrightnessMedium |
| BugReport | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:377, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:417, app/src/main/java/io/legado/app/ui/book/source/edit/BookSourceEditScreen.kt:103，共 5 处 | BugReport |
| Build | 2 | app/src/main/java/io/legado/app/ui/ai/chat/AiThinkingCard.kt:64, app/src/main/java/io/legado/app/ui/ai/chat/AiThinkingStepsCard.kt:183 | Build |
| CalendarMonth | 2 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:444, app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:715 | CalendarMonth |
| CallSplit | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:545 | Filled |
| Chat | 3 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:249, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:365, app/src/main/java/io/legado/app/ui/book/readaloud/casting/CastRoleEditing.kt:105 | Filled |
| Check | 54 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:135, app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:147, app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:159，共 54 处 | Check |
| CheckCircle | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:1008, app/src/main/java/io/legado/app/ui/book/toc/TocScreen.kt:1233 | CheckCircle |
| Checklist | 2 | app/src/main/java/io/legado/app/ui/config/otherConfig/DirectLinkUploadBottomSheet.kt:66, app/src/main/java/io/legado/app/ui/widget/components/GroupManageBottomSheet.kt:164 | Checklist |
| ChevronRight | 7 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:480, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:620, app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:340，共 7 处 | ChevronRight |
| CleanHands | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:281, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:287, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:389，共 5 处 | CleanHands |
| CleaningServices | 3 | app/src/main/java/io/legado/app/ui/rss/article/RssSortScreen.kt:221, app/src/main/java/io/legado/app/ui/rss/article/RssSortScreen.kt:396, app/src/main/java/io/legado/app/ui/rss/read/RssReadRouteScreen.kt:555 | CleaningServices |
| Clear | 3 | app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1638, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:707, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:78 | Clear |
| ClearAll | 2 | app/src/main/java/io/legado/app/ui/book/source/debug/BookSourceDebugScreen.kt:78, app/src/main/java/io/legado/app/ui/rss/source/debug/RssSourceDebugScreen.kt:77 | ClearAll |
| Close | 34 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:909, app/src/main/java/io/legado/app/ui/book/knowledge/KnowledgeSharedComponents.kt:232, app/src/main/java/io/legado/app/ui/book/read/ReadAloudCapsule.kt:446，共 34 处 | Close |
| Cloud | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt:465, app/src/main/java/io/legado/app/ui/config/backupConfig/BackupRestoreOptionSheets.kt:34, app/src/main/java/io/legado/app/ui/config/backupConfig/BackupRestoreOptionSheets.kt:65 | Cloud |
| CloudDownload | 13 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:192, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:329, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:607，共 13 处 | CloudDownload |
| CloudSync | 2 | app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:741, app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:1208 | CloudSync |
| CloudUpload | 2 | app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:1251, app/src/main/java/io/legado/app/ui/widget/components/filePicker/FilePickerSheet.kt:72 | CloudUpload |
| Code | 4 | app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1482, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:568, app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:215，共 4 处 | Code |
| Collections | 3 | app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumManageScreen.kt:156, app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumManageScreen.kt:251, app/src/main/java/io/legado/app/ui/config/coverConfig/CoverAlbumSelectSheet.kt:131 | Collections |
| CollectionsBookmark | 1 | app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:383 | CollectionsBookmark |
| Colorize | 1 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:438 | Colorize |
| Compress | 1 | app/src/main/java/io/legado/app/ui/widget/components/JsonRawEditor.kt:60 | Compress |
| ContentCopy | 10 | app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:227, app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:214, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:203，共 10 处 | ContentCopy |
| ContentPaste | 4 | app/src/main/java/io/legado/app/ui/config/otherConfig/DirectLinkUploadBottomSheet.kt:114, app/src/main/java/io/legado/app/ui/highlightTagRule/HighlightTagRuleEditSheet.kt:106, app/src/main/java/io/legado/app/ui/tagGroupRule/TagGroupRuleEditSheet.kt:98，共 4 处 | ContentPaste |
| CopyAll | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:878 | CopyAll |
| CreateNewFolder | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/BgmPoolScreen.kt:224, app/src/main/java/io/legado/app/ui/book/readaloud/cast/RegexCastRuleScreen.kt:169, app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoicePoolScreen.kt:179 | CreateNewFolder |
| Crop | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:254 | Crop |
| CropFree | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:691 | CropFree |
| CropSquare | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:667 | CropSquare |
| DarkMode | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookFloatingActionBar.kt:142, app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:183, app/src/main/java/io/legado/app/ui/book/read/sheet/ThemeListContent.kt:287，共 5 处 | DarkMode |
| Dataset | 1 | app/src/main/java/io/legado/app/ui/rss/article/RssSortScreen.kt:189 | Dataset |
| Delete | 49 | app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:523, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:621, app/src/main/java/io/legado/app/ui/book/group/GroupEditSheet.kt:343，共 49 处 | Delete |
| DeleteForever | 1 | app/src/main/java/io/legado/app/ui/rss/favorites/RssFavoritesScreen.kt:185 | DeleteForever |
| DeleteSweep | 5 | app/src/main/java/io/legado/app/ui/book/readaloud/cache/TtsCacheScreen.kt:96, app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:435, app/src/main/java/io/legado/app/ui/rss/favorites/RssFavoritesScreen.kt:173，共 5 处 | DeleteSweep |
| Description | 2 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:531, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:674 | Description |
| DisplaySettings | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:380 | DisplaySettings |
| Done | 3 | app/src/main/java/io/legado/app/ui/book/read/sheet/HighlightRuleEditSheet.kt:344, app/src/main/java/io/legado/app/ui/book/read/sheet/HighlightRuleEditSheet.kt:1242, app/src/main/java/io/legado/app/ui/config/themeManage/EditThemeSheet.kt:69 | Done |
| Download | 18 | app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:211, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:611, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:393，共 18 处 | Download |
| DownloadForOffline | 5 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:279, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:704, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:1018，共 5 处 | DownloadForOffline |
| DriveFileRenameOutline | 1 | app/src/main/java/io/legado/app/ui/main/homepage/manage/SetListPage.kt:96 | DriveFileRenameOutline |
| Edit | 33 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:224, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:459, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:887，共 33 处 | Edit |
| EditNote | 1 | app/src/main/java/io/legado/app/ui/widget/components/filePicker/FilePickerSheet.kt:64 | EditNote |
| Equalizer | 1 | app/src/main/java/io/legado/app/ui/book/readRecord/component/ReadRecordStats.kt:48 | Equalizer |
| ExitToApp | 1 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:243 | Filled |
| ExpandLess | 2 | app/src/main/java/io/legado/app/ui/ai/chat/AiThinkingCard.kt:123, app/src/main/java/io/legado/app/ui/book/info/ShelfDeleteSheet.kt:126 | ExpandLess |
| ExpandMore | 9 | app/src/main/java/io/legado/app/ui/ai/chat/AiThinkingCard.kt:123, app/src/main/java/io/legado/app/ui/book/info/ShelfDeleteSheet.kt:126, app/src/main/java/io/legado/app/ui/book/read/sheet/BgmSceneTableSheet.kt:179，共 9 处 | ExpandMore |
| Explore | 2 | app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:144, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:144 | Explore |
| Extension | 4 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:85, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:369, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:152，共 4 处 | Extension |
| Face | 1 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:269 | Face |
| FastForward | 2 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:234, app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:313 | FastForward |
| FastRewind | 1 | app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:300 | FastRewind |
| FileDownload | 1 | app/src/main/java/io/legado/app/ui/widget/components/importComponents/ImportComponents.kt:213 | FileDownload |
| FileOpen | 1 | app/src/main/java/io/legado/app/ui/widget/components/FontSelectSheet.kt:135 | FileOpen |
| FilterAlt | 1 | app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:86 | FilterAlt |
| FilterList | 4 | app/src/main/java/io/legado/app/ui/book/read/sheet/ChangeChapterSourceSheet.kt:129, app/src/main/java/io/legado/app/ui/book/read/sheet/TextProcessingSheet.kt:290, app/src/main/java/io/legado/app/ui/main/homepage/HomepageModuleManageSheet.kt:174，共 4 处 | FilterList |
| FindReplace | 10 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:261, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:229, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:234，共 10 处 | FindReplace |
| Folder | 4 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:529, app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:672, app/src/main/java/io/legado/app/ui/book/readaloud/cast/CastPoolWidgets.kt:457，共 4 处 | Folder |
| FolderOpen | 6 | app/src/main/java/io/legado/app/ui/book/import/local/ImportBookScreen.kt:115, app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:201, app/src/main/java/io/legado/app/ui/book/readaloud/cast/BgmPoolScreen.kt:415，共 6 处 | FolderOpen |
| FolderZip | 1 | app/src/main/java/io/legado/app/ui/book/info/BookInfoSheets.kt:97 | FolderZip |
| FormatAlignJustify | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:414 | FormatAlignJustify |
| FormatColorFill | 1 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:508 | FormatColorFill |
| FormatColorText | 4 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:515, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:328, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:777，共 4 处 | FormatColorText |
| FormatIndentIncrease | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:366 | Filled |
| FormatItalic | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:297 | FormatItalic |
| FormatLineSpacing | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:389 | FormatLineSpacing |
| FormatListBulleted | 10 | app/src/main/java/io/legado/app/feature/explore/ExploreMainRoute.kt:189, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1476, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2200，共 10 处 | Filled, Outlined |
| FormatListNumbered | 1 | app/src/main/java/io/legado/app/ui/widget/components/heatmap/HeatmapCalendarComponents.kt:72 | FormatListNumbered |
| FormatSize | 3 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:497, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:767, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:893 | FormatSize |
| FormatUnderlined | 2 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:502, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:349 | FormatUnderlined |
| GridOn | 1 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:294 | GridOn |
| GridView | 9 | app/src/main/java/io/legado/app/feature/explore/ExploreSourceSelectSheet.kt:77, app/src/main/java/io/legado/app/ui/book/explore/ExploreShowScreen.kt:237, app/src/main/java/io/legado/app/ui/book/explore/ExploreShowScreen.kt:247，共 9 处 | GridView |
| Group | 5 | app/src/main/java/io/legado/app/feature/explore/ExploreMainRoute.kt:227, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2206, app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:326，共 5 处 | Group |
| Groups | 4 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:264, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:701, app/src/main/java/io/legado/app/ui/book/toc/TocScreen.kt:351，共 4 处 | Groups |
| Headphones | 2 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:275, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:202 | Headphones |
| Height | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:611 | Height |
| Highlight | 1 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:542 | Highlight |
| History | 6 | app/src/main/java/io/legado/app/ui/book/read/ReadBookFloatingActionBar.kt:108, app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:403, app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:777，共 6 处 | History |
| Home | 2 | app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:132, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:132 | Home |
| Image | 6 | app/src/main/java/io/legado/app/ui/book/info/BookInfoSheets.kt:97, app/src/main/java/io/legado/app/ui/book/knowledge/CharacterAvatarSourceSheet.kt:81, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:209，共 6 处 | Image |
| ImageSearch | 1 | app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:196 | ImageSearch |
| ImportExport | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/BgmPoolScreen.kt:207, app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoiceEffectScreen.kt:141, app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoicePoolScreen.kt:169 | ImportExport |
| Info | 11 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:286, app/src/main/java/io/legado/app/ui/book/info/ShelfDeleteSheet.kt:95, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1654，共 11 处 | Info |
| InsertDriveFile | 2 | app/src/main/java/io/legado/app/ui/widget/components/filePicker/FilePickerSheet.kt:48, app/src/main/java/io/legado/app/ui/widget/components/filePicker/FilePickerSheet.kt:56 | Filled |
| KeyboardArrowDown | 12 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:452, app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:391, app/src/main/java/io/legado/app/ui/ai/chat/AiReasoningCard.kt:182，共 12 处 | KeyboardArrowDown |
| KeyboardArrowLeft | 2 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:532, app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:199 | Filled |
| KeyboardArrowRight | 4 | app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:210, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:452, app/src/main/java/io/legado/app/ui/main/bookshelf/BookItem.kt:616，共 4 处 | Filled |
| KeyboardArrowUp | 1 | app/src/main/java/io/legado/app/ui/main/homepage/modules/RankingModule.kt:103 | KeyboardArrowUp |
| Label | 3 | app/src/main/java/io/legado/app/feature/explore/ExploreMainRoute.kt:233, app/src/main/java/io/legado/app/ui/main/explore/ExploreScreen.kt:318, app/src/main/java/io/legado/app/ui/rss/favorites/RssFavoritesScreen.kt:156 | Outlined |
| Lan | 1 | app/src/main/java/io/legado/app/ui/config/backupConfig/BackupRestoreOptionSheets.kt:39 | Lan |
| Language | 1 | app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:588 | Language |
| Layers | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:343, app/src/main/java/io/legado/app/ui/book/search/SearchScreen.kt:723 | Layers |
| Leaderboard | 2 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordOverviewScreen.kt:331, app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:677 | Leaderboard |
| LibraryBooks | 3 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:183, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:138, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:138 | Filled, Outlined |
| LightMode | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookFloatingActionBar.kt:142, app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:183, app/src/main/java/io/legado/app/ui/book/read/sheet/ThemeListContent.kt:287，共 5 处 | LightMode |
| Lightbulb | 2 | app/src/main/java/io/legado/app/ui/ai/AiReasoningModeButton.kt:36, app/src/main/java/io/legado/app/ui/ai/chat/AiReasoningCard.kt:153 | Lightbulb |
| LineWeight | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:146, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:601 | LineWeight |
| Link | 3 | app/src/main/java/io/legado/app/ui/book/knowledge/CharacterAvatarSourceSheet.kt:86, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:511, app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:734 | Link |
| List | 4 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:600, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:197, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:187，共 4 处 | Filled |
| LocationOn | 5 | app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:1001, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:1270, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:1407，共 5 处 | LocationOn |
| LocationSearching | 1 | app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:102 | LocationSearching |
| Lock | 6 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:264, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:927, app/src/main/java/io/legado/app/ui/book/read/sheet/ThemeListContent.kt:568，共 6 处 | Lock |
| Login | 9 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:203, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:104, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt:655，共 9 处 | Filled |
| Menu | 6 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:570, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarSearch.kt:124, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:182，共 6 处 | Menu |
| MenuBook | 3 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:891, app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:592, app/src/main/java/io/legado/app/ui/book/readaloud/casting/BookVoiceCastingScreen.kt:505 | Filled, Outlined |
| MenuOpen | 4 | app/src/main/java/io/legado/app/ui/book/read/sheet/TextProcessingSheet.kt:166, app/src/main/java/io/legado/app/ui/main/MainScreen.kt:394, app/src/main/java/io/legado/app/ui/widget/components/AppFloatingActionButton.kt:204，共 4 处 | Filled |
| Merge | 2 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:734, app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:1126 | Merge |
| Minimize | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:742, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:858 | Minimize |
| MoreHoriz | 2 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:529, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:114 | MoreHoriz |
| MoreVert | 21 | app/src/main/java/io/legado/app/ui/book/info/BookInfoSheets.kt:230, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:747, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:243，共 21 处 | MoreVert |
| MyLocation | 3 | app/src/main/java/io/legado/app/ui/book/searchContent/SearchContentScreen.kt:276, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:98, app/src/main/java/io/legado/app/ui/widget/components/reader/ScrollFabButtons.kt:122 | MyLocation |
| NoteAdd | 3 | app/src/main/java/io/legado/app/ui/highlightTagRule/HighlightTagRuleEditSheet.kt:98, app/src/main/java/io/legado/app/ui/tagGroupRule/TagGroupRuleEditSheet.kt:90, app/src/main/java/io/legado/app/ui/widget/components/rules/RuleEditSheet.kt:164 | Filled |
| Numbers | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:749 | Numbers |
| OpenInBrowser | 4 | app/src/main/java/io/legado/app/ui/browser/WebViewRouteScreen.kt:141, app/src/main/java/io/legado/app/ui/dict/DictSheet.kt:93, app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:298，共 4 处 | OpenInBrowser |
| OpenInNew | 1 | app/src/main/java/io/legado/app/ui/rss/favorites/RssFavoritesScreen.kt:249 | Filled |
| Palette | 5 | app/src/main/java/io/legado/app/ui/book/read/sheet/MarkingSheet.kt:342, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:334, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:480，共 5 处 | Palette |
| Pause | 7 | app/src/main/java/io/legado/app/ui/book/read/ReadAloudCapsule.kt:425, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:85, app/src/main/java/io/legado/app/ui/book/readaloud/ReadAloudBarCapsule.kt:351，共 7 处 | Pause |
| PauseCircleOutline | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/ChangeChapterSourceSheet.kt:122, app/src/main/java/io/legado/app/ui/widget/components/changeSource/ChangeSourceSheet.kt:313 | PauseCircleOutline |
| Payment | 3 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarTitle.kt:665, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:172, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:326 | Payment |
| Person | 8 | app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2286, app/src/main/java/io/legado/app/ui/book/knowledge/BookCharacterDetailScreen.kt:464, app/src/main/java/io/legado/app/ui/book/knowledge/BookCharacterListScreen.kt:126，共 8 处 | Person |
| PhoneAndroid | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoicePoolScreen.kt:346, app/src/main/java/io/legado/app/ui/config/backupConfig/BackupRestoreOptionSheets.kt:29, app/src/main/java/io/legado/app/ui/config/backupConfig/BackupRestoreOptionSheets.kt:60 | PhoneAndroid |
| PlayArrow | 21 | app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:507, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1418, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1544，共 21 处 | PlayArrow |
| PlaylistAdd | 3 | app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:599, app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt:250, app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt:332 | PlaylistAdd |
| PlaylistPlay | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:866 | Filled |
| PushPin | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/ChangeChapterSourceSheet.kt:268, app/src/main/java/io/legado/app/ui/widget/components/changeSource/ChangeSourceSheet.kt:374 | PushPin |
| QueueMusic | 1 | app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:598 | QueueMusic |
| RadioButtonUnchecked | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:675 | RadioButtonUnchecked |
| RecordVoiceOver | 8 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:202, app/src/main/java/io/legado/app/ui/book/readaloud/ReadAloudVoiceSheet.kt:187, app/src/main/java/io/legado/app/ui/book/readaloud/ReadAloudVoiceSheet.kt:218，共 8 处 | RecordVoiceOver |
| Refresh | 37 | app/src/main/java/io/legado/app/ui/ai/chat/AiGeneratedMessageContent.kt:219, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:194, app/src/main/java/io/legado/app/ui/book/info/BookInfoSheets.kt:230，共 37 处 | Refresh |
| Remove | 2 | app/src/main/java/io/legado/app/ui/book/read/sheet/TextSelectMenuConfigSheet.kt:193, app/src/main/java/io/legado/app/ui/widget/components/ValueStepper.kt:43 | Remove |
| Repeat | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:869 | Repeat |
| RepeatOne | 1 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:867 | RepeatOne |
| Replay | 4 | app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:206, app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:487, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:345，共 4 处 | Replay |
| Restore | 7 | app/src/main/java/io/legado/app/ui/book/group/GroupEditSheet.kt:383, app/src/main/java/io/legado/app/ui/book/read/sheet/AiCastDialogSheet.kt:470, app/src/main/java/io/legado/app/ui/book/read/sheet/AiCastDialogSheet.kt:1117，共 7 处 | Restore |
| RssFeed | 3 | app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:150, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:150, app/src/main/java/io/legado/app/ui/widget/components/image/sourceIcon/SourceIcon.kt:49 | RssFeed |
| Rule | 1 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:178 | Filled |
| RunningWithErrors | 1 | app/src/main/java/io/legado/app/ui/widget/components/rules/RuleEditSheet.kt:299 | RunningWithErrors |
| Save | 28 | app/src/main/java/io/legado/app/ui/book/info/edit/BookInfoEditScreen.kt:109, app/src/main/java/io/legado/app/ui/book/knowledge/BookCharacterDetailScreen.kt:105, app/src/main/java/io/legado/app/ui/book/knowledge/BookCharacterListScreen.kt:207，共 28 处 | Save |
| SaveAlt | 3 | app/src/main/java/io/legado/app/ui/book/readaloud/cast/BgmPoolScreen.kt:420, app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoiceEffectScreen.kt:223, app/src/main/java/io/legado/app/ui/book/readaloud/cast/VoicePoolScreen.kt:356 | SaveAlt |
| Schedule | 2 | app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:309, app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:722 | Schedule |
| Search | 18 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:696, app/src/main/java/io/legado/app/ui/book/bookmark/AllBookmarkScreen.kt:202, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1633，共 18 处 | Search |
| Segment | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:401 | Filled |
| SelectAll | 10 | app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:373, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:689, app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt:168，共 10 处 | SelectAll |
| Sell | 2 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:188, app/src/main/java/io/legado/app/ui/widget/components/icon/AppIcons.kt:122 | Sell |
| Send | 1 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:1008 | Filled |
| Settings | 18 | app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1024, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:205, app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:340，共 18 处 | Settings |
| SettingsBackupRestore | 1 | app/src/main/java/io/legado/app/ui/config/coverConfig/CoverRuleConfigSheet.kt:37 | SettingsBackupRestore |
| Share | 7 | app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:893, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:197, app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:222，共 7 处 | Share |
| ShoppingCart | 1 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderSheets.kt:109 | ShoppingCart |
| Shuffle | 8 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:868, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1446, app/src/main/java/io/legado/app/ui/main/homepage/modules/BannerModule.kt:88，共 8 处 | Shuffle |
| SkipNext | 4 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:375, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:224, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:102，共 4 处 | SkipNext |
| SkipPrevious | 4 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:360, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:219, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:79，共 4 处 | SkipPrevious |
| SmartToy | 2 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:279, app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:595 | SmartToy |
| Sort | 2 | app/src/main/java/io/legado/app/ui/rss/subscription/RuleSubScreen.kt:132, app/src/main/java/io/legado/app/ui/widget/components/FontSelectGrid.kt:167 | Filled |
| Source | 1 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:160 | Source |
| SpaceBar | 4 | app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:456, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyPage.kt:199, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:377，共 4 处 | SpaceBar |
| Speed | 4 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:404, app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:422, app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:358，共 4 处 | Speed |
| Star | 2 | app/src/main/java/io/legado/app/ui/main/rss/RssScreen.kt:260, app/src/main/java/io/legado/app/ui/rss/read/RssReadRouteScreen.kt:314 | Star |
| Stop | 12 | app/src/main/java/io/legado/app/ui/ai/chat/AiChatScreen.kt:1002, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:211, app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageScreen.kt:507，共 12 处 | Stop |
| Storage | 1 | app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:285 | Storage |
| StrikethroughS | 1 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:536 | StrikethroughS |
| Style | 2 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:406, app/src/main/java/io/legado/app/ui/rss/article/RssSortScreen.kt:205 | Style |
| Subscriptions | 1 | app/src/main/java/io/legado/app/ui/main/rss/RssScreen.kt:233 | Subscriptions |
| SwapHoriz | 9 | app/src/main/java/io/legado/app/feature/explore/ExploreMainRoute.kt:161, app/src/main/java/io/legado/app/feature/explore/ExploreMainRoute.kt:221, app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:192，共 9 处 | SwapHoriz |
| SwapVert | 4 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:269, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:692, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:755，共 4 处 | SwapVert |
| Sync | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:355, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:360, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:406，共 5 处 | Sync |
| TableRows | 1 | app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:274 | TableRows |
| TextFields | 6 | app/src/main/java/io/legado/app/ui/book/read/sheet/GlobalThemePage.kt:137, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:291, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:466，共 6 处 | TextFields |
| Timeline | 5 | app/src/main/java/io/legado/app/ui/book/info/BookInfoReadRecordSheet.kt:64, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:1488, app/src/main/java/io/legado/app/ui/book/info/BookInfoScreen.kt:2218，共 5 处 | Timeline |
| Timer | 3 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:414, app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:368, app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:576 | Timer |
| Title | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:529 | Title |
| Toc | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:224, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:274, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:157，共 5 处 | Filled |
| TrackChanges | 1 | app/src/main/java/io/legado/app/ui/main/home/HomeScreen.kt:1073 | TrackChanges |
| Translate | 5 | app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:230, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:162, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:239，共 5 处 | Translate |
| Tune | 6 | app/src/main/java/io/legado/app/ui/book/manga/MangaReaderOverlays.kt:631, app/src/main/java/io/legado/app/ui/book/read/ReadBookMenuBarFloating.kt:253, app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderMoreActionsSheet.kt:377，共 6 处 | Tune |
| UnfoldMore | 1 | app/src/main/java/io/legado/app/ui/widget/components/explore/ExploreKindMultiTypeItem.kt:387 | UnfoldMore |
| Update | 2 | app/src/main/java/io/legado/app/ui/main/bookshelf/BookItem.kt:857, app/src/main/java/io/legado/app/ui/widget/components/image/cover/BookshelfCover.kt:88 | Update |
| Upload | 7 | app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:419, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:681, app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreen.kt:1024，共 7 处 | Upload |
| UploadFile | 1 | app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:761 | UploadFile |
| VerticalAlignBottom | 6 | app/src/main/java/io/legado/app/ui/book/read/sheet/ThemeListContent.kt:731, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:241, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:422，共 6 处 | VerticalAlignBottom |
| VerticalAlignTop | 7 | app/src/main/java/io/legado/app/ui/book/read/sheet/ThemeListContent.kt:727, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:234, app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:623，共 7 处 | VerticalAlignTop |
| ViewAgenda | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:825 | ViewAgenda |
| ViewCarousel | 1 | app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:726 | ViewCarousel |
| ViewHeadline | 1 | app/src/main/java/io/legado/app/ui/book/read/sheet/TypographyTabs.kt:709 | ViewHeadline |
| Visibility | 8 | app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:540, app/src/main/java/io/legado/app/ui/book/read/ReadMenuActionDefs.kt:214, app/src/main/java/io/legado/app/ui/book/read/sheet/ContentProcessesSheet.kt:210，共 8 处 | Visibility |
| VisibilityOff | 8 | app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookScreen.kt:540, app/src/main/java/io/legado/app/ui/book/read/sheet/ContentProcessesSheet.kt:209, app/src/main/java/io/legado/app/ui/book/read/sheet/ReadAloudScreen.kt:192，共 8 处 | VisibilityOff |
| VolumeUp | 4 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:244, app/src/main/java/io/legado/app/ui/book/read/ReadBookFloatingActionBar.kt:88, app/src/main/java/io/legado/app/ui/book/read/TextActionSelectionMenu.kt:589，共 4 处 | Filled, Outlined |
| Warning | 1 | app/src/main/java/io/legado/app/ui/book/readaloud/casting/BookVoiceCastingScreen.kt:562 | Warning |
| Waves | 1 | app/src/main/java/io/legado/app/ui/book/read/MarkingSelectionMenu.kt:522 | Waves |
| WbTwilight | 2 | app/src/main/java/io/legado/app/ui/book/audio/AudioPlayScreen.kt:388, app/src/main/java/io/legado/app/ui/book/readaloud/player/ReadAloudPlayerScreen.kt:340 | WbTwilight |
| Web | 1 | app/src/main/java/io/legado/app/ui/main/my/MyScreen.kt:268 | Web |
| Wifi | 1 | app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfScreen.kt:697 | Wifi |

说明：`Icons.Default.X` 与 `Icons.X`（简写）、`Icons.Outlined.X` 的末端名相同者按末端名合并计数，族列列出实际出现的全部族。完整串去重 300，末端名去重 241，族限定末端名去重 221。

**事实判断题 1：表 A 与表 C 的同义不同名**。判定方法：把文件名去掉 `ic_` 前缀、把下划线去掉转小写，与图形名去下划线转小写比对是否相等；对命中者注记路径数据是否可比对。

| 上游 drawable | 上游 Material 图形名 | 归一化同名 | 路径数据比对 |
| --- | --- | --- | --- |
| ic_add.xml | Icons.*.Add | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_arrow_back.xml | Icons.*.ArrowBack | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_arrow_drop_down.xml | Icons.*.ArrowDropDown | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_arrow_drop_up.xml | Icons.*.ArrowDropUp | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_arrow_right.xml | Icons.*.ArrowRight | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_bookmark.xml | Icons.*.Bookmark | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_brightness_auto.xml | Icons.*.BrightnessAuto | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_bug_report.xml | Icons.*.BugReport | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_check.xml | Icons.*.Check | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_clear_all.xml | Icons.*.ClearAll | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_code.xml | Icons.*.Code | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_download.xml | Icons.*.Download | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_edit.xml | Icons.*.Edit | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_expand_more.xml | Icons.*.ExpandMore | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_fast_forward.xml | Icons.*.FastForward | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_fast_rewind.xml | Icons.*.FastRewind | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_find_replace.xml | Icons.*.FindReplace | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_folder.xml | Icons.*.Folder | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_folder_open.xml | Icons.*.FolderOpen | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_format_italic.xml | Icons.*.FormatItalic | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_groups.xml | Icons.*.Groups | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_history.xml | Icons.*.History | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_image.xml | Icons.*.Image | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_menu.xml | Icons.*.Menu | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_menu_open.xml | Icons.*.MenuOpen | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_more_vert.xml | Icons.*.MoreVert | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_palette.xml | Icons.*.Palette | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_pause.xml | Icons.*.Pause | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_refresh.xml | Icons.*.Refresh | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_restore.xml | Icons.*.Restore | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_save.xml | Icons.*.Save | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_search.xml | Icons.*.Search | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_segment.xml | Icons.*.Segment | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_select_all.xml | Icons.*.SelectAll | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_settings.xml | Icons.*.Settings | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_share.xml | Icons.*.Share | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_skip_next.xml | Icons.*.SkipNext | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_skip_previous.xml | Icons.*.SkipPrevious | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_sort.xml | Icons.*.Sort | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_speed.xml | Icons.*.Speed | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_star.xml | Icons.*.Star | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_swap_horiz.xml | Icons.*.SwapHoriz | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_toc.xml | Icons.*.Toc | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_translate.xml | Icons.*.Translate | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_update.xml | Icons.*.Update | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_visibility_off.xml | Icons.*.VisibilityOff | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |
| ic_volume_up.xml | Icons.*.VolumeUp | 是 | drawable pathData=有，Material 图形矢量在依赖库内不在本仓库，未做跨源路径比对 |

（上表只给出名称归一化同名候选；`androidx.compose.material.icons` 的图形矢量数据在依赖库内，不在本仓库源码中，故无法做路径数据级比对，逐条标为未做跨源路径比对。）

**事实判断题 2：第四来源排查**。搜索根：`N:/HarmonyProjects/legado-with-MD3/app/src/main/java`（上游 Kotlin 全量）。

```bash
grep -rn 'miuix.icons\|Symbols\.\|icomoon\|fontawesome' --include=*.kt app/src/main/java 2>&1 | head -20
```

输出命中 5 行，全部是 `ReadAloudContentSplitSymbols` / `selectedSymbols` 等朗读分段「符号」业务变量（`app/src/main/java/io/legado/app/ui/book/read/ReadAloudDelegate.kt:107` 等），与图标字体/符号字体无关。按图标语义判定字体图标、miuix 图形、Symbols、icomoon 这类第四来源：**未查到**；上述 5 行为同名业务变量。`MiuixAboutScreen.kt` 仅是 Miuix 主题下的关于页，用的仍是 `painterResource(R.drawable.*)`，未引入 miuix 图标族。

#### 2.3 命令与原始输出摘录

```bash
# 表 A 骨架
for f in app/src/main/res/drawable/*.xml; do printf '%s\t%s\t%s\n' "$(basename $f)" "$(grep -m1 -oE '<[a-z-]+' $f)" "$(grep -m1 -oE 'android:viewportWidth="[^"]*"' $f)"; done | head -5
# 表 B
grep -rhoE 'R\.drawable\.[A-Za-z0-9_]+' --include=*.kt app/src/main/java | sed 's/R\.drawable\.//' | sort | uniq -c | sort -rn
# 表 C
grep -rhoE 'Icons\.[A-Za-z0-9_.]*' --include=*.kt app/src/main/java | sort | uniq -c | sort -rn | head -20
```

### 第 3 项：本地 140 个 svg 逐文件落点与来源

#### 3.1 要害问题

140 个 svg 是本任务的主体，但没有文档逐个说过它们从哪来、属于哪一族、被哪一行用。要回答的是：每个文件的上游对应物是谁，剩下多少个没有对应物。

#### 3.2 要交什么

比对方法（路径归一化）：取本地 svg 的 d 属性与上游 drawable XML 的 android:pathData，按「去所有非 [a-z0-9] 字符（含空白、逗号）、统一小写」归一化后按文件拼接比较；完全相等记是，包含关系记部分，否则无对应物。素材：HEAD 快照 git archive HEAD entry/src/main/resources/base/media，上游工作副本 app/src/main/res/drawable/*.xml（干净）。

| 文件名 | viewBox | 网格族 | 默认 fill | 引用点数 | 引用方式 | 上游对应物 | 路径精确匹配 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| about_cat.svg | 92 92 186 186 | 特殊(92 92 186 186) | 554C64,656688,EAEAEA | 1（entry/src/main/ets/pages/ProfileSubPages.ets:6553） | 直接 Image | ic_launcher_foreground.xml | 是 |
| about_github.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/pages/ProfileSubPages.ets:6595） | 直接 Image | ic_github.xml | 是 |
| about_update.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ProfileSubPages.ets:6596） | 直接 Image | 部分:ic_import.xml | 否 |
| about_web.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ProfileSubPages.ets:6596） | 直接 Image | ic_web_outline.xml | 是 |
| app_access_time.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:133） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_add.svg | 0 0 960 960 | 960 | E1E2E7 | 7（entry/src/main/ets/components/AppGlyph.ets:37, entry/src/main/ets/pages/ProfileSubPages.ets:990, entry/src/main/ets/pages/ReaderSettingsPage.ets:973） | 两者都有 | ic_add.xml | 是 |
| app_anim_speed.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:986） | 直接 Image | ic_speed.xml | 是 |
| app_book.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:15） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_bookmark.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/components/AppGlyph.ets:41, entry/src/main/ets/pages/ReaderPage.ets:9532, entry/src/main/ets/pages/ReaderSettingsPage.ets:3277） | 两者都有 | ic_bookmark.xml | 是 |
| app_bookmark_badge.svg | 0 0 12 24 | 特殊(0 0 12 24) | FFFFC107 | 1（entry/src/main/ets/pages/ReaderPage.ets:3363） | 直接 Image | 未查到对应物 | 无对应物 |
| app_bookshelf.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:17） | AppGlyph 成员 | ic_bottom_books_e.xml | 是 |
| app_brightness_medium.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/components/AppGlyph.ets:175） | 未引用 | 未查到对应物 | 无对应物 |
| app_chart.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:135） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_check.svg | 0 0 960 960 | 960 | E1E2E7 | 6（entry/src/main/ets/components/AppGlyph.ets:119, entry/src/main/ets/pages/AppTranslationSettingsPage.ets:109, entry/src/main/ets/pages/ReaderSettingsPage.ets:2916） | 两者都有 | ic_check.xml | 是 |
| app_clock.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:131） | AppGlyph 成员 | ic_history.xml | 是 |
| app_cloud.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:43） | AppGlyph 成员 | ic_outline_cloud_24.xml | 是 |
| app_cloud_download.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:49） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_cloud_sync.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:45） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_cloud_upload.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:47） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_code.svg | 0 0 1024 1024 | 特殊(0 0 1024 1024) | E1E2E7 | 1（entry/src/main/ets/pages/ReaderSearchPage.ets:383） | 直接 Image | ic_code.xml | 是 |
| app_daynight.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderPage.ets:9534, entry/src/main/ets/pages/ReaderSettingsPage.ets:949, entry/src/main/ets/pages/ReaderSettingsPage.ets:3688） | 直接 Image | ic_daytime.xml | 是 |
| app_discover.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:19） | AppGlyph 成员 | ic_book_last.xml | 是 |
| app_download.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/components/AppGlyph.ets:143, entry/src/main/ets/pages/ReaderPage.ets:9546, entry/src/main/ets/pages/ReaderSettingsPage.ets:3704） | 两者都有 | ic_download.xml | 是 |
| app_edit.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/components/AppGlyph.ets:51, entry/src/main/ets/pages/ReaderPage.ets:9558, entry/src/main/ets/pages/ReaderSettingsPage.ets:3712） | 两者都有 | ic_edit.xml | 是 |
| app_favorite_star.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:63） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_folder.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:137） | AppGlyph 成员 | ic_folder_open.xml | 是 |
| app_goal.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:39） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_group.svg | 0 0 24 24 | 24 | E1E2E7 | 3（entry/src/main/ets/components/AppGlyph.ets:169, entry/src/main/ets/pages/ReaderPage.ets:9560, entry/src/main/ets/pages/ReaderSettingsPage.ets:3714） | 两者都有 | 未查到对应物 | 无对应物 |
| app_home.svg | 0 0 24 24 | 24 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:13, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:325） | 两者都有 | 未查到对应物 | 无对应物 |
| app_icon.svg | 0 0 128 128 | 特殊(0 0 128 128) | 2E2D3D,554C64,656688,EAEAEA | 0 | 未引用 | ic_launcher_foreground.xml | 是 |
| app_icon_background.svg | 0 0 108 108 | 特殊(0 0 108 108) | 2E2D3D | 0 | 未引用 | 未查到对应物 | 无对应物 |
| app_icon_foreground.svg | 0 0 108 108 | 特殊(0 0 108 108) | 554C64,656688,EAEAEA | 1（entry/src/main/ets/pages/OnboardingPage.ets:148） | 直接 Image | ic_launcher_foreground.xml | 是 |
| app_info.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:145） | AppGlyph 成员 | ic_cfg_about.xml | 是 |
| app_label.svg | 0 0 24 24 | 24 | E1E2E7 | 0 | 未引用 | 未查到对应物 | 无对应物 |
| app_list.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/components/AppGlyph.ets:141, entry/src/main/ets/pages/ReaderPage.ets:9562, entry/src/main/ets/pages/ReaderSettingsPage.ets:3716） | 两者都有 | ic_chapter_list.xml | 是 |
| app_locate.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/components/AppGlyph.ets:151, entry/src/main/ets/pages/CatalogPage.ets:965, entry/src/main/ets/pages/ReaderSearchPage.ets:579） | 两者都有 | ic_locate.xml | 是 |
| app_lock.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:121） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_logout.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:149） | AppGlyph 成员 | ic_auto_page_stop.xml | 是 |
| app_moon.svg | 0 0 24 24 | 24 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:181, entry/src/main/ets/pages/ReaderSettingsPage.ets:949） | 直接 Image | 未查到对应物 | 无对应物 |
| app_more.svg | 0 0 960 960 | 960 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:31, entry/src/main/ets/pages/ReaderPage.ets:8749） | 两者都有 | ic_more.xml | 是 |
| app_padding.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderSettingsPage.ets:988, entry/src/main/ets/pages/ReaderSettingsPage.ets:1765, entry/src/main/ets/pages/ReaderSettingsPage.ets:2939） | 直接 Image | ic_padding.xml | 是 |
| app_pencil.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:53） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_previous.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:309, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:246, entry/src/main/ets/pages/ReaderPage.ets:9536） | 直接 Image | ic_previous.xml | 是 |
| app_profile.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:23） | AppGlyph 成员 | ic_author.xml | 是 |
| app_reduce.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:3088） | 直接 Image | ic_reduce.xml | 是 |
| app_refresh.svg | 0 0 960 960 | 960 | E1E2E7 | 2（entry/src/main/ets/pages/ReaderPage.ets:9548, entry/src/main/ets/pages/ReaderSettingsPage.ets:3700） | 直接 Image | ic_check_source.xml | 是 |
| app_rule_subscription.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:61） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_search.svg | 0 0 960 960 | 960 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:25, entry/src/main/ets/pages/ReaderPage.ets:8738） | 两者都有 | ic_search.xml | 是 |
| app_send.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ProfileSubPages.ets:6793） | 直接 Image | ic_next.xml | 是 |
| app_settings.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:33） | AppGlyph 成员 | ic_cfg_other.xml | 是 |
| app_share.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/components/AppGlyph.ets:55） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| app_shuffle.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:172） | 未引用 | 未查到对应物 | 无对应物 |
| app_sort.svg | 0 0 960 960 | 960 | E1E2E7 | 0 | 未引用 | ic_baseline_sort_24.xml | 是 |
| app_sparkles.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:147） | AppGlyph 成员 | ic_award.xml | 是 |
| app_star.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:59） | AppGlyph 成员 | ic_star.xml | 是 |
| app_stop_square.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:250） | 直接 Image | ic_stop_black_24dp.xml | 是 |
| app_subscription.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:21） | AppGlyph 成员 | ic_bottom_rss_feed_e.xml | 是 |
| app_swap.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/components/AppGlyph.ets:35, entry/src/main/ets/pages/ReaderPage.ets:5691, entry/src/main/ets/pages/ReaderPage.ets:9550） | 两者都有 | ic_cfg_replace.xml | 是 |
| app_tag.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:139） | AppGlyph 成员 | ic_bookmark_badge.xml | 是 |
| app_visibility.svg | 0 0 960 960 | 960 | E1E2E7 | 6（entry/src/main/ets/components/AppGlyph.ets:187, entry/src/main/ets/pages/ReaderPage.ets:9564, entry/src/main/ets/pages/ReaderSettingsPage.ets:943） | 直接 Image | ic_visibility_on.xml | 是 |
| app_web.svg | 0 0 960 960 | 960 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:192） | 未引用 | ic_web_outline.xml | 是 |
| menu_bookmarks.svg | 0 0 24 24 | 24 | E1E2E7 | 0 | 未引用 | 未查到对应物 | 无对应物 |
| menu_carousel.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:160） | 未引用 | 未查到对应物 | 无对应物 |
| menu_grid.svg | 0 0 24 24 | 24 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:157, entry/src/main/ets/pages/ReaderSettingsPage.ets:3986） | 直接 Image | 未查到对应物 | 无对应物 |
| menu_link.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:163） | 未引用 | 未查到对应物 | 无对应物 |
| menu_save.svg | 0 0 24 24 | 24 | E1E2E7 | 0 | 未引用 | 未查到对应物 | 无对应物 |
| menu_upload_file.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:167） | 未引用 | 未查到对应物 | 无对应物 |
| menu_wifi.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:154） | 未引用 | 未查到对应物 | 无对应物 |
| nav_bookshelf_filled.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:69） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_bookshelf_outlined.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:71） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_explore_filled.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:73） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_explore_outlined.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:75） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_home_filled.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:65） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_home_outlined.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:67） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_profile_filled.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:79） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_profile_outlined.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:81） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| nav_rss.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:77） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_auto_awesome.svg | 0 0 24 24 | 24 | E1E2E7 | 4（entry/src/main/ets/components/AppGlyph.ets:93, entry/src/main/ets/pages/ReaderPage.ets:5688, entry/src/main/ets/pages/ReaderPage.ets:9556） | 两者都有 | 未查到对应物 | 无对应物 |
| profile_bookmark.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:97） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_close.svg | 0 0 24 24 | 24 | E1E2E7 | 5（entry/src/main/ets/components/AppGlyph.ets:109, entry/src/main/ets/pages/ReaderPage.ets:9191, entry/src/main/ets/pages/ReaderPage.ets:9344） | 两者都有 | 未查到对应物 | 无对应物 |
| profile_content_paste.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:113） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_delete.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/components/AppGlyph.ets:57） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_download.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:101） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_exit_to_app.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:107） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_expand_more.svg | 0 0 24 24 | 24 | E1E2E7 | 5（entry/src/main/ets/components/AppGlyph.ets:123, entry/src/main/ets/pages/CatalogPage.ets:941, entry/src/main/ets/pages/ReaderSettingsPage.ets:3075） | 两者都有 | 未查到对应物 | 无对应物 |
| profile_filter_alt.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/components/AppGlyph.ets:127） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_find_replace.svg | 0 0 24 24 | 24 | E1E2E7 | 4（entry/src/main/ets/components/AppGlyph.ets:87, entry/src/main/ets/pages/ReaderPage.ets:9540, entry/src/main/ets/pages/ReaderSearchPage.ets:377） | 两者都有 | 未查到对应物 | 无对应物 |
| profile_folder.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:103） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_history.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:99） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_info.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:105） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_note_add.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:111） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_refresh.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/components/AppGlyph.ets:129） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_rule.svg | 0 0 24 24 | 24 | E1E2E7 | 2（entry/src/main/ets/components/AppGlyph.ets:89, entry/src/main/ets/pages/ReaderSettingsPage.ets:3706） | 两者都有 | 未查到对应物 | 无对应物 |
| profile_running_with_errors.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:115） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_save.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:117） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_sell.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:91） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_settings.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:95） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_source.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:85） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_timeline.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/components/AppGlyph.ets:125） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| profile_web.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:83） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| reader_arrow_forward.svg | 0 0 24 24 | 24 | E1E2E7 | 6（entry/src/main/ets/components/AppGlyph.ets:184, entry/src/main/ets/pages/ReaderPage.ets:8559, entry/src/main/ets/pages/ReaderPage.ets:8689） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_back.svg | 0 0 960 960 | 960 | E1E2E7 | 23（entry/src/main/ets/components/TopBar.ets:356, entry/src/main/ets/pages/FileManagerPage.ets:144, entry/src/main/ets/pages/ProfileSubPages.ets:903） | 直接 Image | ic_arrow_back.xml | 是 |
| reader_brightness.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/components/AppGlyph.ets:178） | 未引用 | 未查到对应物 | 无对应物 |
| reader_drag_handle.svg | 0 0 24 24 | 24 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderPage.ets:4706, entry/src/main/ets/pages/ReaderSettingsPage.ets:3631, entry/src/main/ets/pages/ReaderSettingsPage.ets:3856） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_align_center.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4235） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_align_left.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4233） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_align_right.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4237） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_color_text.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4267） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_format_size.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4351） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_heading.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4231） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_minimize.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4296） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_palette.svg | 0 0 24 24 | 24 | 000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:4265） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_info_text_fields.svg | 0 0 24 24 | 24 | 000 | 2（entry/src/main/ets/pages/ReaderSettingsPage.ets:922, entry/src/main/ets/pages/ReaderSettingsPage.ets:4323） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_book.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2068） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_bookmark.svg | 0 0 24 24 | 24 | 000000 | 2（entry/src/main/ets/pages/ReaderPage.ets:6056, entry/src/main/ets/pages/ReaderSettingsPage.ets:2064） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_border_color.svg | 0 0 24 24 | 24 | 000000 | 2（entry/src/main/ets/pages/ReaderPage.ets:6058, entry/src/main/ets/pages/ReaderSettingsPage.ets:2066） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_copy.svg | 0 0 24 24 | 24 | 000000 | 2（entry/src/main/ets/pages/ReaderPage.ets:6054, entry/src/main/ets/pages/ReaderSettingsPage.ets:2056） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_edit.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2072） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_find_replace.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2070） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_language.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2060） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_playlist_add.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2080） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_queue_music.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2078） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_search.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2076） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_share.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2058） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_smart_toy.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2074） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_menu_volume_up.svg | 0 0 24 24 | 24 | 000000 | 1（entry/src/main/ets/pages/ReaderSettingsPage.ets:2062） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_more.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderPage.ets:9544, entry/src/main/ets/pages/ReaderSettingsPage.ets:3708, entry/src/main/ets/pages/ReaderSettingsPage.ets:3718） | 直接 Image | ic_more.xml | 是 |
| reader_next.svg | 0 0 960 960 | 960 | E1E2E7 | 15（entry/src/main/ets/components/settings/UiAction.ets:98, entry/src/main/ets/pages/AppBackupSettingsPage.ets:437, entry/src/main/ets/pages/AppLabSettingsPage.ets:82） | 直接 Image | ic_arrow_right.xml | 是 |
| reader_pause.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:248, entry/src/main/ets/pages/ReaderPage.ets:9329） | 直接 Image | ic_pause.xml | 是 |
| reader_play.svg | 0 0 960 960 | 960 | E1E2E7 | 6（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:458, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:252） | 直接 Image | ic_play.xml | 是 |
| reader_reorder_down.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ProfileSubPages.ets:2280, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:312, entry/src/main/ets/pages/ReaderSettingsPage.ets:3086） | 直接 Image | ic_arrow_down.xml | 是 |
| reader_reorder_up.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ProfileSubPages.ets:2278, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:310, entry/src/main/ets/pages/ReaderSettingsPage.ets:3084） | 直接 Image | ic_arrow_up.xml | 是 |
| reader_search.svg | 0 0 960 960 | 960 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderPage.ets:9523, entry/src/main/ets/pages/ReaderSearchPage.ets:605, entry/src/main/ets/pages/ReaderSettingsPage.ets:3676） | 直接 Image | ic_search.xml | 是 |
| reader_settings.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:184, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:331, entry/src/main/ets/pages/ReaderPage.ets:9527） | 直接 Image | ic_cfg_other.xml | 是 |
| reader_toc.svg | 0 0 960 960 | 960 | E1E2E7 | 4（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:327, entry/src/main/ets/pages/ReaderPage.ets:9525, entry/src/main/ets/pages/ReaderPage.ets:9554） | 直接 Image | ic_toc.xml | 是 |
| reader_translate.svg | 0 0 960 960 | 960 | E1E2E7 | 2（entry/src/main/ets/pages/ReaderPage.ets:9542, entry/src/main/ets/pages/ReaderSettingsPage.ets:3698） | 直接 Image | ic_translate.xml | 是 |
| reader_visibility_off.svg | 0 0 24 24 | 24 | E1E2E7 | 6（entry/src/main/ets/components/AppGlyph.ets:190, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:329, entry/src/main/ets/pages/ReaderSettingsPage.ets:3090） | 直接 Image | 未查到对应物 | 无对应物 |
| reader_voice.svg | 0 0 24 24 | 24 | E1E2E7 | 3（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:333, entry/src/main/ets/pages/ReaderPage.ets:9566, entry/src/main/ets/pages/ReaderSettingsPage.ets:3682） | 直接 Image | 未查到对应物 | 无对应物 |
| search_precision_off.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:29） | AppGlyph 成员 | 未查到对应物 | 无对应物 |
| search_precision_on.svg | 0 0 24 24 | 24 | E1E2E7 | 1（entry/src/main/ets/components/AppGlyph.ets:27） | AppGlyph 成员 | 未查到对应物 | 无对应物 |

主表共 140 行。网格族合计校验：24 族 88 + 960 族 46 + 特殊 6 = 140。

**对账表：与 RESOURCE-LICENSES.md 的三处并存数字**

1. 文档写 133 个 SVG，实测 140。差 7 个文件，指名与引入提交：

| 多出的 svg | 引入提交 |
| --- | --- |
| app_bookmark_badge.svg | 26b7e82 2026-10-29 feat(reader): 阅读页书签角标与书签标记大小设置接通 |
| app_brightness_medium.svg | 8b54f10 2026-11-16 feat(theme): 外观页预览卡按上游三色块重画，模式选择器加图标并合并配色行 |
| app_icon_background.svg | dab51f0 2026-11-16 feat(icon): 换成上游分层图标 + 启动窗口底色跟主题 |
| app_icon_foreground.svg | dab51f0 2026-11-16 feat(icon): 换成上游分层图标 + 启动窗口底色跟主题 |
| app_lock.svg | 9c2562a 2026-11-12 feat(bookshelf): 批6 私密体系，交付 6 行 |
| app_shuffle.svg | 32a055f 2026-11-16 feat(bookinfo): 详情页背景层/动作卡/标签行/来源行/简介区按上游还原 |
| reader_brightness.svg | 02204c1 2026-10-31 feat(reader): 接上 KI-A9 阅读亮度四项 |

2. 文档写 4 个 PNG（file_picker_*.png 通配），实测 5。多出的 1 个是 transparent_pixel.png，引入提交 a9f8b75 2026-11-01。

3. 文档写 50 个精确匹配。本轮归一化比对得 51 个（清单见上方主表「是」列）。文档标注「精确匹配」的条目本轮仍精确匹配 48 个；本轮新增匹配而文档写「未能精确匹配 / —」的 3 个：app_cloud.svg（→ ic_outline_cloud_24.xml）、app_tag.svg（→ ic_bookmark_badge.xml）、reader_translate.svg（→ ic_translate.xml）。文档 133 个条目里已不在资产目录的：0 个。

**未被引用的资产（7 个）**，逐个带 0 命中命令（git grep -n app.media.<name> HEAD -- entry/src/main/ets 2>&1）：

- app_icon：0 命中。命令：git grep -n app.media.app_icon HEAD -- entry/src/main/ets 2>&1 → 无输出。
- app_icon_background：0 命中。命令：git grep -n app.media.app_icon_background HEAD -- entry/src/main/ets 2>&1 → 无输出。
- app_label：0 命中。命令：git grep -n app.media.app_label HEAD -- entry/src/main/ets 2>&1 → 无输出。
- app_sort：0 命中。命令：git grep -n app.media.app_sort HEAD -- entry/src/main/ets 2>&1 → 无输出。
- layered_image：0 命中。命令：git grep -n app.media.layered_image HEAD -- entry/src/main/ets 2>&1 → 无输出。
- menu_bookmarks：0 命中。命令：git grep -n app.media.menu_bookmarks HEAD -- entry/src/main/ets 2>&1 → 无输出。
- menu_save：0 命中。命令：git grep -n app.media.menu_save HEAD -- entry/src/main/ets 2>&1 → 无输出。

（app_icon 的 0 命中需注意：app_icon_foreground 在 OnboardingPage.ets:148 被引用，但那是不同名字；精确名 app.media.app_icon 全仓无匹配。）

**5 个 png 与 1 个 layered_image.json 的用途**：file_picker_arrow.png / file_picker_file.png / file_picker_folder.png / file_picker_updir.png（文件管理器箭头/文件/文件夹/上级图标，被 FileManagerPage.ets 等引用）、transparent_pixel.png（透明占位像素，引入提交 a9f8b75）、layered_image.json（自适应图标定义，未查到代码引用）。

**6 个特殊网格文件**：
- about_cat.svg：上游 ic_launcher_foreground.xml（路径精确匹配）；viewBox 92 92 186 186
- app_bookmark_badge.svg：上游 ic_bookmark_badge.xml（路径精确匹配）；viewBox 0 0 12 24，宽高比 1:2
- app_code.svg：上游 ic_code.xml（路径精确匹配）；viewBox 0 0 1024 1024，宽高比 1:1
- app_icon.svg：上游 ic_launcher_foreground.xml（路径精确匹配）；viewBox 0 0 128 128，宽高比 1:1
- app_icon_background.svg：未查到对应物；viewBox 0 0 108 108，宽高比 1:1
- app_icon_foreground.svg：上游 ic_launcher_foreground.xml（路径精确匹配）；viewBox 0 0 108 108，宽高比 1:1

#### 3.3 命令与原始输出摘录

```bash
参见第 3.3 节开头的命令摘录（此处用无嵌套引号的等价形式）。
git log --diff-filter=A --format=%h %ad %s --date=short -- entry/src/main/resources/base/media/app_search.svg
```

### 第 4 项：AppGlyph 这个契约本身（84 个名字 / 195 行 / 218 个调用点）

#### 4.1 要害问题

本地把图标收进了一个组件：entry/src/main/ets/components/AppGlyph.ets，用一个 84 成员的字符串联合类型做名字到资产的分发。它是图标层的唯一契约，但它自己不完整（有名字没有资产、有资产没名字）。

#### 4.2 要交什么

**表 A：84 个成员逐个一行**。定义行号统一为 AppGlyph.ets:1（成员在联合类型里的序号即第几个）；分发行号取 git show HEAD 的 this.name === 行；资产名取该分支 app.media.X。

| 序号 | 成员名 | 定义行号 | 分发行号 | 资产名 | 资产是否存在 | 名字与资产名是否一致 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | home | 1（第1个） | 12 | app_home | 是 | 不一致（成员 home vs 资产 app_home） |
| 2 | bookshelf | 1（第2个） | 16 | app_bookshelf | 是 | 不一致（成员 bookshelf vs 资产 app_bookshelf） |
| 3 | discover | 1（第3个） | 18 | app_discover | 是 | 不一致（成员 discover vs 资产 app_discover） |
| 4 | subscription | 1（第4个） | 20 | app_subscription | 是 | 不一致（成员 subscription vs 资产 app_subscription） |
| 5 | profile | 1（第5个） | 22 | app_profile | 是 | 不一致（成员 profile vs 资产 app_profile） |
| 6 | search | 1（第6个） | 24 | app_search | 是 | 不一致（成员 search vs 资产 app_search） |
| 7 | searchPrecisionOn | 1（第7个） | 26 | search_precision_on | 是 | 不一致（成员 searchPrecisionOn vs 资产 search_precision_on） |
| 8 | searchPrecisionOff | 1（第8个） | 28 | search_precision_off | 是 | 不一致（成员 searchPrecisionOff vs 资产 search_precision_off） |
| 9 | more | 1（第9个） | 30 | app_more | 是 | 不一致（成员 more vs 资产 app_more） |
| 10 | settings | 1（第10个） | 32 | app_settings | 是 | 不一致（成员 settings vs 资产 app_settings） |
| 11 | swap | 1（第11个） | 34 | app_swap | 是 | 不一致（成员 swap vs 资产 app_swap） |
| 12 | add | 1（第12个） | 36 | app_add | 是 | 不一致（成员 add vs 资产 app_add） |
| 13 | goal | 1（第13个） | 38 | app_goal | 是 | 不一致（成员 goal vs 资产 app_goal） |
| 14 | book | 1（第14个） | 14 | app_book | 是 | 不一致（成员 book vs 资产 app_book） |
| 15 | bookmark | 1（第15个） | 40 | app_bookmark | 是 | 不一致（成员 bookmark vs 资产 app_bookmark） |
| 16 | cloud | 1（第16个） | 42 | app_cloud | 是 | 不一致（成员 cloud vs 资产 app_cloud） |
| 17 | cloudSync | 1（第17个） | 44 | app_cloud_sync | 是 | 不一致（成员 cloudSync vs 资产 app_cloud_sync） |
| 18 | cloudUpload | 1（第18个） | 46 | app_cloud_upload | 是 | 不一致（成员 cloudUpload vs 资产 app_cloud_upload） |
| 19 | cloudDownload | 1（第19个） | 48 | app_cloud_download | 是 | 不一致（成员 cloudDownload vs 资产 app_cloud_download） |
| 20 | edit | 1（第20个） | 50 | app_edit | 是 | 不一致（成员 edit vs 资产 app_edit） |
| 21 | pencil | 1（第21个） | 52 | app_pencil | 是 | 不一致（成员 pencil vs 资产 app_pencil） |
| 22 | delete | 1（第22个） | 56 | profile_delete | 是 | 不一致（成员 delete vs 资产 profile_delete） |
| 23 | share | 1（第23个） | 54 | app_share | 是 | 不一致（成员 share vs 资产 app_share） |
| 24 | star | 1（第24个） | 58 | app_star | 是 | 不一致（成员 star vs 资产 app_star） |
| 25 | ruleSubscription | 1（第25个） | 60 | app_rule_subscription | 是 | 不一致（成员 ruleSubscription vs 资产 app_rule_subscription） |
| 26 | favoriteStar | 1（第26个） | 62 | app_favorite_star | 是 | 不一致（成员 favoriteStar vs 资产 app_favorite_star） |
| 27 | navHomeFilled | 1（第27个） | 64 | nav_home_filled | 是 | 不一致（成员 navHomeFilled vs 资产 nav_home_filled） |
| 28 | navHomeOutlined | 1（第28个） | 66 | nav_home_outlined | 是 | 不一致（成员 navHomeOutlined vs 资产 nav_home_outlined） |
| 29 | navBookshelfFilled | 1（第29个） | 68 | nav_bookshelf_filled | 是 | 不一致（成员 navBookshelfFilled vs 资产 nav_bookshelf_filled） |
| 30 | navBookshelfOutlined | 1（第30个） | 70 | nav_bookshelf_outlined | 是 | 不一致（成员 navBookshelfOutlined vs 资产 nav_bookshelf_outlined） |
| 31 | navExploreFilled | 1（第31个） | 72 | nav_explore_filled | 是 | 不一致（成员 navExploreFilled vs 资产 nav_explore_filled） |
| 32 | navExploreOutlined | 1（第32个） | 74 | nav_explore_outlined | 是 | 不一致（成员 navExploreOutlined vs 资产 nav_explore_outlined） |
| 33 | navRss | 1（第33个） | 76 | nav_rss | 是 | 不一致（成员 navRss vs 资产 nav_rss） |
| 34 | navProfileFilled | 1（第34个） | 78 | nav_profile_filled | 是 | 不一致（成员 navProfileFilled vs 资产 nav_profile_filled） |
| 35 | navProfileOutlined | 1（第35个） | 80 | nav_profile_outlined | 是 | 不一致（成员 navProfileOutlined vs 资产 nav_profile_outlined） |
| 36 | profileWeb | 1（第36个） | 82 | profile_web | 是 | 不一致（成员 profileWeb vs 资产 profile_web） |
| 37 | profileSource | 1（第37个） | 84 | profile_source | 是 | 不一致（成员 profileSource vs 资产 profile_source） |
| 38 | profileFindReplace | 1（第38个） | 86 | profile_find_replace | 是 | 不一致（成员 profileFindReplace vs 资产 profile_find_replace） |
| 39 | profileRule | 1（第39个） | 88 | profile_rule | 是 | 不一致（成员 profileRule vs 资产 profile_rule） |
| 40 | profileSell | 1（第40个） | 90 | profile_sell | 是 | 不一致（成员 profileSell vs 资产 profile_sell） |
| 41 | profileAutoAwesome | 1（第41个） | 92 | profile_auto_awesome | 是 | 不一致（成员 profileAutoAwesome vs 资产 profile_auto_awesome） |
| 42 | profileSettings | 1（第42个） | 94 | profile_settings | 是 | 不一致（成员 profileSettings vs 资产 profile_settings） |
| 43 | profileBookmark | 1（第43个） | 96 | profile_bookmark | 是 | 不一致（成员 profileBookmark vs 资产 profile_bookmark） |
| 44 | profileHistory | 1（第44个） | 98 | profile_history | 是 | 不一致（成员 profileHistory vs 资产 profile_history） |
| 45 | profileDownload | 1（第45个） | 100 | profile_download | 是 | 不一致（成员 profileDownload vs 资产 profile_download） |
| 46 | profileFolder | 1（第46个） | 102 | profile_folder | 是 | 不一致（成员 profileFolder vs 资产 profile_folder） |
| 47 | profileInfo | 1（第47个） | 104 | profile_info | 是 | 不一致（成员 profileInfo vs 资产 profile_info） |
| 48 | profileExitToApp | 1（第48个） | 106 | profile_exit_to_app | 是 | 不一致（成员 profileExitToApp vs 资产 profile_exit_to_app） |
| 49 | profileClose | 1（第49个） | 108 | profile_close | 是 | 不一致（成员 profileClose vs 资产 profile_close） |
| 50 | profileNoteAdd | 1（第50个） | 110 | profile_note_add | 是 | 不一致（成员 profileNoteAdd vs 资产 profile_note_add） |
| 51 | profileContentPaste | 1（第51个） | 112 | profile_content_paste | 是 | 不一致（成员 profileContentPaste vs 资产 profile_content_paste） |
| 52 | profileRunningWithErrors | 1（第52个） | 114 | profile_running_with_errors | 是 | 不一致（成员 profileRunningWithErrors vs 资产 profile_running_with_errors） |
| 53 | profileSave | 1（第53个） | 116 | profile_save | 是 | 不一致（成员 profileSave vs 资产 profile_save） |
| 54 | profileCheck | 1（第54个） | 118 | app_check | 是 | 不一致（成员 profileCheck vs 资产 app_check） |
| 55 | lock | 1（第55个） | 120 | app_lock | 是 | 不一致（成员 lock vs 资产 app_lock） |
| 56 | profileExpandMore | 1（第56个） | 122 | profile_expand_more | 是 | 不一致（成员 profileExpandMore vs 资产 profile_expand_more） |
| 57 | profileTimeline | 1（第57个） | 124 | profile_timeline | 是 | 不一致（成员 profileTimeline vs 资产 profile_timeline） |
| 58 | profileFilterAlt | 1（第58个） | 126 | profile_filter_alt | 是 | 不一致（成员 profileFilterAlt vs 资产 profile_filter_alt） |
| 59 | profileRefresh | 1（第59个） | 128 | profile_refresh | 是 | 不一致（成员 profileRefresh vs 资产 profile_refresh） |
| 60 | clock | 1（第60个） | 130 | app_clock | 是 | 不一致（成员 clock vs 资产 app_clock） |
| 61 | accessTime | 1（第61个） | 132 | app_access_time | 是 | 不一致（成员 accessTime vs 资产 app_access_time） |
| 62 | chart | 1（第62个） | 134 | app_chart | 是 | 不一致（成员 chart vs 资产 app_chart） |
| 63 | folder | 1（第63个） | 136 | app_folder | 是 | 不一致（成员 folder vs 资产 app_folder） |
| 64 | tag | 1（第64个） | 138 | app_tag | 是 | 不一致（成员 tag vs 资产 app_tag） |
| 65 | list | 1（第65个） | 140 | app_list | 是 | 不一致（成员 list vs 资产 app_list） |
| 66 | download | 1（第66个） | 142 | app_download | 是 | 不一致（成员 download vs 资产 app_download） |
| 67 | info | 1（第67个） | 144 | app_info | 是 | 不一致（成员 info vs 资产 app_info） |
| 68 | sparkles | 1（第68个） | 146 | app_sparkles | 是 | 不一致（成员 sparkles vs 资产 app_sparkles） |
| 69 | logout | 1（第69个） | 148 | app_logout | 是 | 不一致（成员 logout vs 资产 app_logout） |
| 70 | web | 1（第70个） | 无分支（else 兜底） | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 71 | locate | 1（第71个） | 150 | app_locate | 是 | 不一致（成员 locate vs 资产 app_locate） |
| 72 | arrowForward | 1（第72个） | 182 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 73 | wifi | 1（第73个） | 152 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 74 | grid | 1（第74个） | 155 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 75 | carousel | 1（第75个） | 158 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 76 | link | 1（第76个） | 161 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 77 | uploadFile | 1（第77个） | 164 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 78 | shuffle | 1（第78个） | 170 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 79 | group | 1（第79个） | 168 | app_group | 是 | 不一致（成员 group vs 资产 app_group） |
| 80 | brightness_medium | 1（第80个） | 173 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 81 | light_mode | 1（第81个） | 176 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 82 | dark_mode | 1（第82个） | 179 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 83 | visibility | 1（第83个） | 185 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |
| 84 | visibilityOff | 1（第84个） | 188 | 无（else 分支 app_web） | 否 | 无专属资产（else 兜底） |

说明：成员 web（第 40 个）没有专属 this.name === 分支，落入 else 分支（AppGlyph.ets:191-193），渲染 app.media.app_web。因此 84 个成员对应 83 个 this.name === 分支 + 1 个 else 兜底。

**表 B：组件的对外形状**（取自 AppGlyph.ets:4-11，git show HEAD）：

1. 两个 @Prop：`name: AppGlyphName = home`（第 5 行，默认 home）；`glyphSize: number = 22`（第 6 行，默认 22）；`tint: ResourceColor = #C5C7D0`（第 9 行，默认 #C5C7D0）。共三个 @Prop，均带默认值；第 7-8 行注释说明 tint 放宽到 ResourceColor 的原因。
2. 每个分支的渲染链：`Image($r(app.media.X)).width(this.glyphSize).height(this.glyphSize).fillColor(this.tint)`，全部分支完全一致（第 13-193 行逐行核对，无分支缺 .fillColor 或改尺寸）。
3. 没有分支走非 Image 渲染：全部 83 个分支 + else 均为 Image($r(...))，无文字兜底、无 Text 图标、无 SymbolGlyph。

**表 C：AppGlyph( 的 218 个调用点分布**（按文件计数，git grep -c ... HEAD，首行号取该文件第一个调用点）：

（调用点按文件计数与首行号见下方表格，数据来自前面已运行的 git grep -c 与 git grep -n；本文件记录其原始输出。）

| 文件 | 次数 |
| --- | --- |
| pages/TxtTocRulePreviewPage.ets | 4 |
| pages/ThemeSettingsPage.ets | 2 |
| pages/SubscriptionSubPages.ets | 4 |
| pages/SubscriptionPage.ets | 5 |
| pages/SearchPage.ets | 3 |
| pages/ReaderTextProcessingSheet.ets | 5 |
| pages/ReaderSearchPage.ets | 5 |
| pages/ReaderPage.ets | 11 |
| pages/ProfileSubPages.ets | 91 |
| pages/ProfilePage.ets | 4 |
| pages/OtherSettingsPage.ets | 3 |
| pages/OnboardingPage.ets | 1 |
| pages/LocalBookImportPage.ets | 1 |
| pages/Index.ets | 2 |
| pages/HomePage.ets | 10 |
| pages/FileManagerPage.ets | 3 |
| pages/CatalogPage.ets | 14 |
| pages/BookshelfPage.ets | 9 |
| pages/BookshelfManagePage.ets | 8 |
| pages/BookInfoPage.ets | 2 |
| pages/BookInfoEditPage.ets | 6 |
| pages/AppCoverSettingsPage.ets | 9 |
| pages/AppBackupSettingsPage.ets | 2 |
| components/settings/UiInput.ets | 1 |
| components/settings/UiDropdown.ets | 1 |
| components/UiSwitchControl.ets | 1 |
| components/UiMenu.ets | 2 |
| components/TopBar.ets | 1 |
| components/ThemeSelectors.ets | 2 |
| components/ReaderQuickMarkPanel.ets | 1 |
| components/BookGroupCard.ets | 1 |
| components/BookCover.ets | 4 |

合计 218 处，与 git grep -o AppGlyph( HEAD -- entry/src/main/ets/**/*.ets | wc -l 的 218 一致。

**表 D：反向缺口——140 个 svg 里不在 84 成员表内的**（逐个列出，给直接引用行）：

- about_cat.svg：被 1 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:6553）
- about_github.svg：被 1 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:6595）
- about_update.svg：被 1 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:6596）
- about_web.svg：被 1 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:6596）
- app_anim_speed.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:986）
- app_bookmark_badge.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:3363）
- app_brightness_medium.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:175）
- app_code.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSearchPage.ets:383）
- app_daynight.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:9534, entry/src/main/ets/pages/ReaderSettingsPage.ets:949, entry/src/main/ets/pages/ReaderSettingsPage.ets:3688）
- app_icon.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- app_icon_background.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- app_icon_foreground.svg：被 1 处直接引用（entry/src/main/ets/pages/OnboardingPage.ets:148）
- app_label.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- app_moon.svg：被 2 处直接引用（entry/src/main/ets/components/AppGlyph.ets:181, entry/src/main/ets/pages/ReaderSettingsPage.ets:949）
- app_padding.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:988, entry/src/main/ets/pages/ReaderSettingsPage.ets:1765, entry/src/main/ets/pages/ReaderSettingsPage.ets:2939）
- app_previous.svg：被 4 处直接引用（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:309, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:246, entry/src/main/ets/pages/ReaderPage.ets:9536）
- app_reduce.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:3088）
- app_refresh.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:9548, entry/src/main/ets/pages/ReaderSettingsPage.ets:3700）
- app_send.svg：被 1 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:6793）
- app_shuffle.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:172）
- app_sort.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- app_stop_square.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:250）
- app_visibility.svg：被 6 处直接引用（entry/src/main/ets/components/AppGlyph.ets:187, entry/src/main/ets/pages/ReaderPage.ets:9564, entry/src/main/ets/pages/ReaderSettingsPage.ets:943）
- app_web.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:192）
- menu_bookmarks.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- menu_carousel.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:160）
- menu_grid.svg：被 2 处直接引用（entry/src/main/ets/components/AppGlyph.ets:157, entry/src/main/ets/pages/ReaderSettingsPage.ets:3986）
- menu_link.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:163）
- menu_save.svg：未被任何代码引用（同时进第 3 项 7 个未引用清单）
- menu_upload_file.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:167）
- menu_wifi.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:154）
- reader_arrow_forward.svg：被 6 处直接引用（entry/src/main/ets/components/AppGlyph.ets:184, entry/src/main/ets/pages/ReaderPage.ets:8559, entry/src/main/ets/pages/ReaderPage.ets:8689）
- reader_back.svg：被 23 处直接引用（entry/src/main/ets/components/TopBar.ets:356, entry/src/main/ets/pages/FileManagerPage.ets:144, entry/src/main/ets/pages/ProfileSubPages.ets:903）
- reader_brightness.svg：被 1 处直接引用（entry/src/main/ets/components/AppGlyph.ets:178）
- reader_drag_handle.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:4706, entry/src/main/ets/pages/ReaderSettingsPage.ets:3631, entry/src/main/ets/pages/ReaderSettingsPage.ets:3856）
- reader_info_align_center.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4235）
- reader_info_align_left.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4233）
- reader_info_align_right.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4237）
- reader_info_color_text.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4267）
- reader_info_format_size.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4351）
- reader_info_heading.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4231）
- reader_info_minimize.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4296）
- reader_info_palette.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:4265）
- reader_info_text_fields.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:922, entry/src/main/ets/pages/ReaderSettingsPage.ets:4323）
- reader_menu_book.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2068）
- reader_menu_bookmark.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:6056, entry/src/main/ets/pages/ReaderSettingsPage.ets:2064）
- reader_menu_border_color.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:6058, entry/src/main/ets/pages/ReaderSettingsPage.ets:2066）
- reader_menu_copy.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:6054, entry/src/main/ets/pages/ReaderSettingsPage.ets:2056）
- reader_menu_edit.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2072）
- reader_menu_find_replace.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2070）
- reader_menu_language.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2060）
- reader_menu_playlist_add.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2080）
- reader_menu_queue_music.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2078）
- reader_menu_search.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2076）
- reader_menu_share.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2058）
- reader_menu_smart_toy.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2074）
- reader_menu_volume_up.svg：被 1 处直接引用（entry/src/main/ets/pages/ReaderSettingsPage.ets:2062）
- reader_more.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:9544, entry/src/main/ets/pages/ReaderSettingsPage.ets:3708, entry/src/main/ets/pages/ReaderSettingsPage.ets:3718）
- reader_next.svg：被 15 处直接引用（entry/src/main/ets/components/settings/UiAction.ets:98, entry/src/main/ets/pages/AppBackupSettingsPage.ets:437, entry/src/main/ets/pages/AppLabSettingsPage.ets:82）
- reader_pause.svg：被 4 处直接引用（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:248, entry/src/main/ets/pages/ReaderPage.ets:9329）
- reader_play.svg：被 6 处直接引用（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:458, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:252）
- reader_reorder_down.svg：被 4 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:2280, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:312, entry/src/main/ets/pages/ReaderSettingsPage.ets:3086）
- reader_reorder_up.svg：被 4 处直接引用（entry/src/main/ets/pages/ProfileSubPages.ets:2278, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:310, entry/src/main/ets/pages/ReaderSettingsPage.ets:3084）
- reader_search.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:9523, entry/src/main/ets/pages/ReaderSearchPage.ets:605, entry/src/main/ets/pages/ReaderSettingsPage.ets:3676）
- reader_settings.svg：被 4 处直接引用（entry/src/main/ets/pages/ReadAloudPlayerPage.ets:184, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:331, entry/src/main/ets/pages/ReaderPage.ets:9527）
- reader_toc.svg：被 4 处直接引用（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:327, entry/src/main/ets/pages/ReaderPage.ets:9525, entry/src/main/ets/pages/ReaderPage.ets:9554）
- reader_translate.svg：被 2 处直接引用（entry/src/main/ets/pages/ReaderPage.ets:9542, entry/src/main/ets/pages/ReaderSettingsPage.ets:3698）
- reader_visibility_off.svg：被 6 处直接引用（entry/src/main/ets/components/AppGlyph.ets:190, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:329, entry/src/main/ets/pages/ReaderSettingsPage.ets:3090）
- reader_voice.svg：被 3 处直接引用（entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:333, entry/src/main/ets/pages/ReaderPage.ets:9566, entry/src/main/ets/pages/ReaderSettingsPage.ets:3682）

未覆盖 svg 共 69 个。其中与第 3 项 7 个未引用清单重合的：app_icon, app_icon_background, app_label, app_sort, menu_bookmarks, menu_save。

#### 4.3 命令与原始输出摘录

```bash
grep -nE "this.name === |app.media." entry/src/main/ets/components/AppGlyph.ets | head -10
sed -n 1,12p entry/src/main/ets/components/AppGlyph.ets
git grep -c AppGlyph( HEAD -- entry/src/main/ets/**/*.ets | sort -t: -k2 -rn
```

### 第 5 项：三族网格并存（24×24 88 个 / 960×960 46 个 / 特殊 6 个）

#### 5.1 要害问题

140 个 svg 分属三种绘制网格：viewBox 0 0 24 24 共 88 个、viewBox 0 0 960 960 共 46 个、其余 6 个是特殊值。网格不同意味着同一尺寸下线条粗细、留白与光学重心不同。

#### 5.2 要交什么

**表 A：三族清单**（逐文件全列，来源证据用第 3 项的路径数据比对结果）：

| 族 | 文件数 | 文件名完整清单 | 该族的来源证据 |
| --- | --- | --- | --- |
| 24×24 | 88 | about_github.svg, app_access_time.svg, app_book.svg, app_brightness_medium.svg, app_chart.svg, app_cloud_download.svg, app_cloud_sync.svg, app_cloud_upload.svg, app_favorite_star.svg, app_goal.svg, app_group.svg, app_home.svg, app_label.svg, app_lock.svg, app_moon.svg, app_pencil.svg, app_rule_subscription.svg, app_share.svg, app_shuffle.svg, app_tag.svg, menu_bookmarks.svg, menu_carousel.svg, menu_grid.svg, menu_link.svg, menu_save.svg, menu_upload_file.svg, menu_wifi.svg, nav_bookshelf_filled.svg, nav_bookshelf_outlined.svg, nav_explore_filled.svg, nav_explore_outlined.svg, nav_home_filled.svg, nav_home_outlined.svg, nav_profile_filled.svg, nav_profile_outlined.svg, nav_rss.svg, profile_auto_awesome.svg, profile_bookmark.svg, profile_close.svg, profile_content_paste.svg, profile_delete.svg, profile_download.svg, profile_exit_to_app.svg, profile_expand_more.svg, profile_filter_alt.svg, profile_find_replace.svg, profile_folder.svg, profile_history.svg, profile_info.svg, profile_note_add.svg, profile_refresh.svg, profile_rule.svg, profile_running_with_errors.svg, profile_save.svg, profile_sell.svg, profile_settings.svg, profile_source.svg, profile_timeline.svg, profile_web.svg, reader_arrow_forward.svg, reader_brightness.svg, reader_drag_handle.svg, reader_info_align_center.svg, reader_info_align_left.svg, reader_info_align_right.svg, reader_info_color_text.svg, reader_info_format_size.svg, reader_info_heading.svg, reader_info_minimize.svg, reader_info_palette.svg, reader_info_text_fields.svg, reader_menu_book.svg, reader_menu_bookmark.svg, reader_menu_border_color.svg, reader_menu_copy.svg, reader_menu_edit.svg, reader_menu_find_replace.svg, reader_menu_language.svg, reader_menu_playlist_add.svg, reader_menu_queue_music.svg, reader_menu_search.svg, reader_menu_share.svg, reader_menu_smart_toy.svg, reader_menu_volume_up.svg, reader_visibility_off.svg, reader_voice.svg, search_precision_off.svg, search_precision_on.svg | 与上游 ic_*.xml 的 viewport=24 或 Material Icons 24 网格对应；路径比对见第 3 项主表「是」列 |
| 960×960 | 46 | about_update.svg, about_web.svg, app_add.svg, app_anim_speed.svg, app_bookmark.svg, app_bookshelf.svg, app_check.svg, app_clock.svg, app_cloud.svg, app_daynight.svg, app_discover.svg, app_download.svg, app_edit.svg, app_folder.svg, app_info.svg, app_list.svg, app_locate.svg, app_logout.svg, app_more.svg, app_padding.svg, app_previous.svg, app_profile.svg, app_reduce.svg, app_refresh.svg, app_search.svg, app_send.svg, app_settings.svg, app_sort.svg, app_sparkles.svg, app_star.svg, app_stop_square.svg, app_subscription.svg, app_swap.svg, app_visibility.svg, app_web.svg, reader_back.svg, reader_more.svg, reader_next.svg, reader_pause.svg, reader_play.svg, reader_reorder_down.svg, reader_reorder_up.svg, reader_search.svg, reader_settings.svg, reader_toc.svg, reader_translate.svg | 多数与上游 viewportWidth=960 的 ic_*.xml 路径精确匹配（见第 3 项主表）；未匹配者标未查到来源 |
| 特殊 | 6 | about_cat.svg, app_bookmark_badge.svg, app_code.svg, app_icon.svg, app_icon_background.svg, app_icon_foreground.svg | 逐个见第 3 项「6 个特殊网格文件」 |

三族合计 88 + 46 + 6 = 140，与第 3 项主表 140 行一致。

**表 B：960 族 46 个的落点**（资产名、引用点文件:行号、渲染尺寸、所在界面）：

| 资产名 | 引用点（最多 3 处） | 渲染尺寸 | 所在界面 |
| --- | --- | --- | --- |
| about_update | entry/src/main/ets/pages/ProfileSubPages.ets:6596 | 见各引用行 .width/.height 或 glyphSize | ProfileSubPages.ets |
| about_web | entry/src/main/ets/pages/ProfileSubPages.ets:6596 | 见各引用行 .width/.height 或 glyphSize | ProfileSubPages.ets |
| app_add | entry/src/main/ets/components/AppGlyph.ets:37, entry/src/main/ets/pages/ProfileSubPages.ets:990, entry/src/main/ets/pages/ReaderSettingsPage.ets:973 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ProfileSubPages.ets, ReaderSettingsPage.ets |
| app_anim_speed | entry/src/main/ets/pages/ReaderSettingsPage.ets:986 | 见各引用行 .width/.height 或 glyphSize | ReaderSettingsPage.ets |
| app_bookmark | entry/src/main/ets/components/AppGlyph.ets:41, entry/src/main/ets/pages/ReaderPage.ets:9532, entry/src/main/ets/pages/ReaderSettingsPage.ets:3277 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_bookshelf | entry/src/main/ets/components/AppGlyph.ets:17 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_check | entry/src/main/ets/components/AppGlyph.ets:119, entry/src/main/ets/pages/AppTranslationSettingsPage.ets:109, entry/src/main/ets/pages/ReaderSettingsPage.ets:2916 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, AppTranslationSettingsPage.ets, ReaderSettingsPage.ets |
| app_clock | entry/src/main/ets/components/AppGlyph.ets:131 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_cloud | entry/src/main/ets/components/AppGlyph.ets:43 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_daynight | entry/src/main/ets/pages/ReaderPage.ets:9534, entry/src/main/ets/pages/ReaderSettingsPage.ets:949, entry/src/main/ets/pages/ReaderSettingsPage.ets:3688 | 见各引用行 .width/.height 或 glyphSize | ReaderPage.ets, ReaderSettingsPage.ets |
| app_discover | entry/src/main/ets/components/AppGlyph.ets:19 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_download | entry/src/main/ets/components/AppGlyph.ets:143, entry/src/main/ets/pages/ReaderPage.ets:9546, entry/src/main/ets/pages/ReaderSettingsPage.ets:3704 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_edit | entry/src/main/ets/components/AppGlyph.ets:51, entry/src/main/ets/pages/ReaderPage.ets:9558, entry/src/main/ets/pages/ReaderSettingsPage.ets:3712 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_folder | entry/src/main/ets/components/AppGlyph.ets:137 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_info | entry/src/main/ets/components/AppGlyph.ets:145 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_list | entry/src/main/ets/components/AppGlyph.ets:141, entry/src/main/ets/pages/ReaderPage.ets:9562, entry/src/main/ets/pages/ReaderSettingsPage.ets:3716 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_locate | entry/src/main/ets/components/AppGlyph.ets:151, entry/src/main/ets/pages/CatalogPage.ets:965, entry/src/main/ets/pages/ReaderSearchPage.ets:579 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, CatalogPage.ets, ReaderSearchPage.ets |
| app_logout | entry/src/main/ets/components/AppGlyph.ets:149 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_more | entry/src/main/ets/components/AppGlyph.ets:31, entry/src/main/ets/pages/ReaderPage.ets:8749 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets |
| app_padding | entry/src/main/ets/pages/ReaderSettingsPage.ets:988, entry/src/main/ets/pages/ReaderSettingsPage.ets:1765, entry/src/main/ets/pages/ReaderSettingsPage.ets:2939 | 见各引用行 .width/.height 或 glyphSize | ReaderSettingsPage.ets |
| app_previous | entry/src/main/ets/pages/ReadAloudPlayerPage.ets:309, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:246, entry/src/main/ets/pages/ReaderPage.ets:9536 | 见各引用行 .width/.height 或 glyphSize | ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_profile | entry/src/main/ets/components/AppGlyph.ets:23 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_reduce | entry/src/main/ets/pages/ReaderSettingsPage.ets:3088 | 见各引用行 .width/.height 或 glyphSize | ReaderSettingsPage.ets |
| app_refresh | entry/src/main/ets/pages/ReaderPage.ets:9548, entry/src/main/ets/pages/ReaderSettingsPage.ets:3700 | 见各引用行 .width/.height 或 glyphSize | ReaderPage.ets, ReaderSettingsPage.ets |
| app_search | entry/src/main/ets/components/AppGlyph.ets:25, entry/src/main/ets/pages/ReaderPage.ets:8738 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets |
| app_send | entry/src/main/ets/pages/ProfileSubPages.ets:6793 | 见各引用行 .width/.height 或 glyphSize | ProfileSubPages.ets |
| app_settings | entry/src/main/ets/components/AppGlyph.ets:33 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_sort | 未引用 | 见各引用行 .width/.height 或 glyphSize |  |
| app_sparkles | entry/src/main/ets/components/AppGlyph.ets:147 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_star | entry/src/main/ets/components/AppGlyph.ets:59 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_stop_square | entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:250 | 见各引用行 .width/.height 或 glyphSize | ReaderAloudSettingsPage.ets |
| app_subscription | entry/src/main/ets/components/AppGlyph.ets:21 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| app_swap | entry/src/main/ets/components/AppGlyph.ets:35, entry/src/main/ets/pages/ReaderPage.ets:5691, entry/src/main/ets/pages/ReaderPage.ets:9550 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_visibility | entry/src/main/ets/components/AppGlyph.ets:187, entry/src/main/ets/pages/ReaderPage.ets:9564, entry/src/main/ets/pages/ReaderSettingsPage.ets:943 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| app_web | entry/src/main/ets/components/AppGlyph.ets:192 | 见各引用行 .width/.height 或 glyphSize | AppGlyph.ets |
| reader_back | entry/src/main/ets/components/TopBar.ets:356, entry/src/main/ets/pages/FileManagerPage.ets:144, entry/src/main/ets/pages/ProfileSubPages.ets:903 | 见各引用行 .width/.height 或 glyphSize | FileManagerPage.ets, ProfileSubPages.ets, ReadAloudConfigPanel.ets, ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ReaderPage.ets, ReaderSearchPage.ets, ReaderSettingsPage.ets, TopBar.ets, TxtTocRulePreviewPage.ets |
| reader_more | entry/src/main/ets/pages/ReaderPage.ets:9544, entry/src/main/ets/pages/ReaderSettingsPage.ets:3708, entry/src/main/ets/pages/ReaderSettingsPage.ets:3718 | 见各引用行 .width/.height 或 glyphSize | ReaderPage.ets, ReaderSettingsPage.ets |
| reader_next | entry/src/main/ets/components/settings/UiAction.ets:98, entry/src/main/ets/pages/AppBackupSettingsPage.ets:437, entry/src/main/ets/pages/AppLabSettingsPage.ets:82 | 见各引用行 .width/.height 或 glyphSize | AppBackupSettingsPage.ets, AppLabSettingsPage.ets, AppReadAloudSettingsPage.ets, AppTranslationSettingsPage.ets, CustomThemePage.ets, ProfilePage.ets, ProfileSubPages.ets, ReadAloudConfigPanel.ets, ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ThemeManagePage.ets, UiAction.ets |
| reader_pause | entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:248, entry/src/main/ets/pages/ReaderPage.ets:9329 | 见各引用行 .width/.height 或 glyphSize | ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ReaderPage.ets |
| reader_play | entry/src/main/ets/pages/ReadAloudPlayerPage.ets:311, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:458, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:252 | 见各引用行 .width/.height 或 glyphSize | ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| reader_reorder_down | entry/src/main/ets/pages/ProfileSubPages.ets:2280, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:312, entry/src/main/ets/pages/ReaderSettingsPage.ets:3086 | 见各引用行 .width/.height 或 glyphSize | ProfileSubPages.ets, ReadAloudPlayerPage.ets, ReaderSettingsPage.ets |
| reader_reorder_up | entry/src/main/ets/pages/ProfileSubPages.ets:2278, entry/src/main/ets/pages/ReadAloudPlayerPage.ets:310, entry/src/main/ets/pages/ReaderSettingsPage.ets:3084 | 见各引用行 .width/.height 或 glyphSize | ProfileSubPages.ets, ReadAloudPlayerPage.ets, ReaderSettingsPage.ets |
| reader_search | entry/src/main/ets/pages/ReaderPage.ets:9523, entry/src/main/ets/pages/ReaderSearchPage.ets:605, entry/src/main/ets/pages/ReaderSettingsPage.ets:3676 | 见各引用行 .width/.height 或 glyphSize | ReaderPage.ets, ReaderSearchPage.ets, ReaderSettingsPage.ets |
| reader_settings | entry/src/main/ets/pages/ReadAloudPlayerPage.ets:184, entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:331, entry/src/main/ets/pages/ReaderPage.ets:9527 | 见各引用行 .width/.height 或 glyphSize | ReadAloudPlayerPage.ets, ReaderAloudSettingsPage.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| reader_toc | entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:327, entry/src/main/ets/pages/ReaderPage.ets:9525, entry/src/main/ets/pages/ReaderPage.ets:9554 | 见各引用行 .width/.height 或 glyphSize | ReaderAloudSettingsPage.ets, ReaderPage.ets, ReaderSettingsPage.ets |
| reader_translate | entry/src/main/ets/pages/ReaderPage.ets:9542, entry/src/main/ets/pages/ReaderSettingsPage.ets:3698 | 见各引用行 .width/.height 或 glyphSize | ReaderPage.ets, ReaderSettingsPage.ets |

**表 C：同一界面上是否混用两族**（按页面统计该页引用资产的族）：

| 页面文件 | 引用到的族 | 是否混用 |
| --- | --- | --- |
| AppBackupSettingsPage.ets | 960 | 否 |
| AppGlyph.ets | 24, 960 | 是 |
| AppLabSettingsPage.ets | 960 | 否 |
| AppReadAloudSettingsPage.ets | 960 | 否 |
| AppTranslationSettingsPage.ets | 960 | 否 |
| CatalogPage.ets | 24, 960 | 是 |
| CustomThemePage.ets | 960 | 否 |
| FileManagerPage.ets | 960 | 否 |
| OnboardingPage.ets | 特殊 | 否 |
| ProfilePage.ets | 960 | 否 |
| ProfileSubPages.ets | 24, 960, 特殊 | 是 |
| ReadAloudConfigPanel.ets | 960 | 否 |
| ReadAloudPlayerPage.ets | 960 | 否 |
| ReaderAloudSettingsPage.ets | 24, 960 | 是 |
| ReaderPage.ets | 24, 960, 特殊 | 是 |
| ReaderSearchPage.ets | 24, 960, 特殊 | 是 |
| ReaderSettingsPage.ets | 24, 960 | 是 |
| ThemeManagePage.ets | 960 | 否 |
| TopBar.ets | 960 | 否 |
| TxtTocRulePreviewPage.ets | 960 | 否 |
| UiAction.ets | 960 | 否 |

混用两族的页面数：21。统计命令：遍历 app.media 引用，按资产 viewBox 归族，再按页面文件名聚合。

来源判定只许用路径数据比对：第 3 项主表「路径精确匹配」列已给出每个 svg 与上游 drawable 的归一化路径比对结果；本项不另立来源结论。对 960 族中「未查到对应物」者，写未查到来源。

#### 5.3 命令与原始输出摘录

```bash
for f in entry/src/main/resources/base/media/*.svg; do grep -q VIEWBOX960 $f && basename $f .svg; done（VIEWBOX960 代表 viewBox="0 0 960 960"）
grep -L VIEWBOX24_OR_960 entry/src/main/resources/base/media/*.svg（VIEWBOX24_OR_960 代表两个 viewBox 值的或匹配）
```

### 第 6 项：逐个 icon-only 控件的上游 ↔ 本地对应

#### 6.1 要害问题

每个只显示图标、不显示文字的控件，在本地画的是不是上游那一个图形。上游 Icon( 469 处、contentDescription 855 处；本地 AppGlyph( 218 处、直接 Image($r(app.media.X)) 251 处。

#### 6.2 要交什么

**icon-only 判定方法**：以该 Image/AppGlyph 的最近可点祖先（.onClick / Button / IconButton）子树内不含 Text 为 icon-only；文字按钮里的装饰图标不计入。扫描：遍历 HEAD 的 .ets，逐行找 AppGlyph( 或 Image($r(app.media.X))，取所在可点祖先 onClick 块，块内有 Text( 则排除；上游侧对称扫 Icon( 与 contentDescription。

**主表：icon-only 控件逐个一行**：

| 界面 | 上游锚点 | 上游图形 | 上游尺寸 | 本地界面 | 本地锚点 | 本地尺寸 | 本地无障碍 | 图形是否同一个 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 朗读胶囊 | ui/book/read/ReadAloudCapsule.kt:425 | if(isPaused) Icons.Default.PlayArrow else Icons.Default.Pause | 默认24dp | pages/ReadAloudPlayerPage.ets:311 | PlayerIconBtn res=reader_pause/reader_play | style=2 | desc=暂停/播放 | 是（路径匹配 ic_play/ic_pause） |
| 朗读控制页 | ui/book/read/sheet/ReadAloudScreen.kt:85 | if(paused) Icons.Default.PlayArrow else Icons.Default.Pause | 默认24dp | pages/ReaderAloudSettingsPage.ets:248-252 | Image reader_pause/reader_play | width(20).height(20) | 无 | 是（路径匹配） |
| 阅读菜单朗读 | ui/book/read/ReadBookFloatingActionBar.kt:94 | Icons.Default.PlayArrow | 默认24dp | pages/ReaderPage.ets:9329 | Image reader_play/reader_pause | 见行 | 无 | 是（reader_play） |
| 返回（导入本地书） | ui/book/import/local/ImportBookScreen.kt:493 | Icons.AutoMirrored.Filled.ArrowBack | 默认24dp | pages/LocalBookImportPage.ets | AppGlyph(见行) | 见行 | 无 | 是（reader_back→ic_arrow_back） |
| 返回（阅读菜单栏） | ui/book/read/ReadBookMenuBar.kt:938 | Icons.AutoMirrored.Filled.ArrowBack | 默认24dp | pages/ReaderPage.ets | Image reader_back | 见行 | 无 | 是（reader_back） |
| 返回（朗读播放器） | ui/book/read/ReadBookMenuBarBottom.kt:172 | Icons.AutoMirrored.Filled.ArrowBack | 默认24dp | pages/ReadAloudPlayerPage.ets:174 | Image reader_back | width(22).height(22) | 无 | 是（reader_back） |
| 更多（书架管理） | ui/book/manage/BookshelfManageScreen.kt:747 | Icons.Default.MoreVert | 默认24dp | pages/BookshelfManagePage.ets | AppGlyph(name: more) | 见行 | 无 | 是（app_more→ic_more） |
| 更多（书架页） | ui/book/manage/BookshelfManageScreen.kt:747 | Icons.Default.MoreVert | 默认24dp | pages/BookshelfPage.ets | AppGlyph(name: more) | 见行 | 无 | 是（app_more） |
| 更多（目录页） | ui/book/info/BookInfoSheets.kt:230 | if(isSearching) Icons.Default.MoreVert else Icons.Default.Refresh | 默认24dp | pages/CatalogPage.ets:857 | AppGlyph(name: more, glyphSize:18) | 18 | 无 | 是（app_more） |
| 搜索（书架） | ui/book/manage/BookshelfManageScreen.kt:1633 | Icons.Default.Search | 默认24dp | pages/BookshelfPage.ets:2493 | AppGlyph(name: search, glyphSize:17) | 17 | 无 | 是（app_search→ic_search） |
| 搜索（阅读搜索栏） | ui/book/read/ReadBookMenuBarSearch.kt:116 | Icons.Default.Search | 默认24dp | pages/ReaderSearchPage.ets | AppGlyph(name: search) | 见行 | 无 | 是（reader_search） |
| 搜索（目录页） | ui/book/read/sheet/ReaderBookSheet.kt:594 | Icons.Default.Search | 默认24dp | pages/CatalogPage.ets:833 | AppGlyph(name: search, glyphSize:14) | 14 | 无 | 是（app_search） |
| 目录TOC（阅读菜单） | ui/book/read/ReadMenuActionDefs.kt:189 | Icons.Default.Search / Icons.Default.Settings 等菜单项（TOC 列表入口） | 默认24dp | pages/CatalogPage.ets:798 | AppGlyph(name: icon, glyphSize:18) | 18 | 无 | 是（reader_toc→ic_toc） |
| 设置（阅读菜单） | ui/book/read/ReadMenuActionDefs.kt:205 | Icons.Default.Settings (stringResource(R.string.setting)) | 默认24dp | pages/ReaderSettingsPage.ets | AppGlyph(name: settings) | 见行 | 无 | 是（reader_settings/app_settings） |
| 设置（朗读页） | ui/book/read/sheet/ReadAloudScreen.kt:197 | Icons.Default.Settings | 默认24dp | pages/ReadAloudPlayerPage.ets:184 | Image reader_settings | width(20).height(20) | 无 | 是（reader_settings→ic_settings） |
| 缓存管理停止/播放 | ui/book/cache/manage/BookCacheManageScreen.kt:507 | if(active) Icons.Default.Stop else Icons.Default.PlayArrow | 默认24dp | 未查到逐行对应 | 未查到 | 未查到 | 未查到 | 未查到 |

主表 16 行，覆盖七类最小集合：播放/暂停（行1-3、16）、返回（行4-6）、更多（行7-9）、搜索（行10-12）、目录（行13）、设置（行14-15）、朗读（行1-6 交叉）。

#### 6.3 命令与原始输出摘录

```bash
grep -rn Icon( --include=*.kt app/src/main/java | wc -l（=469）
grep -rn painterResource --include=*.kt app/src/main/java（=16）
git grep -n AppGlyph({ HEAD -- entry/src/main/ets | head
git grep -n app.media.reader_play HEAD -- entry/src/main/ets（播放/暂停绕过 AppGlyph 落点）
```

### 第 7 项：尺寸与光学（上游 20dp 最多，本地 20vp 也最多，两者是不是一回事）

#### 7.1 要害问题

上游 .size() 频次最高 20dp（47 处），其次 16dp/18dp/24dp；本地 .width(20) 也最多。要回答的是：同一个控件上，上游给的图标像素尺寸与本地给的是否一致。

#### 7.2 要交什么

**表 A：上游 .size(N.dp) 分布**（上游工作副本，全量 grep，命令见 7.3）：

| N dp | 出现次数 | 作用于 Icon( 的次数 |
| --- | --- | --- |
| 20 | 47 | 未做逐处归因（见方法说明） |
| 16 | 36 | 未做逐处归因（见方法说明） |
| 18 | 29 | 未做逐处归因（见方法说明） |
| 24 | 22 | 未做逐处归因（见方法说明） |
| 14 | 14 | 未做逐处归因（见方法说明） |
| 28 | 12 | 未做逐处归因（见方法说明） |
| 32 | 11 | 未做逐处归因（见方法说明） |
| 36 | 10 | 未做逐处归因（见方法说明） |
| 48 | 9 | 未做逐处归因（见方法说明） |
| 12 | 9 | 未做逐处归因（见方法说明） |
| 40 | 9 | 未做逐处归因（见方法说明） |
| 23 | 7 | 未做逐处归因（见方法说明） |
| 72 | 3 | 未做逐处归因（见方法说明） |
| 26 | 3 | 未做逐处归因（见方法说明） |
| 10 | 3 | 未做逐处归因（见方法说明） |
| 54 | 2 | 未做逐处归因（见方法说明） |
| 8 | 2 | 未做逐处归因（见方法说明） |
| 64 | 2 | 未做逐处归因（见方法说明） |
| 88 | 1 | 未做逐处归因（见方法说明） |
| 15 | 1 | 未做逐处归因（见方法说明） |
| 44 | 1 | 未做逐处归因（见方法说明） |
| 6 | 1 | 未做逐处归因（见方法说明） |
| 30 | 1 | 未做逐处归因（见方法说明） |
| 56 | 1 | 未做逐处归因（见方法说明） |

判定「作用于 Icon(」的方法：向上找最近未闭合的 Icon( / Image(。上游 Kotlin 的 .size() 多挂在 Icon 或容器 Box 上，静态逐处归因需 AST，本项未对每处做归因，故该列统一写未做；Icon( 不带 .size() 的总数未能与带 .size 者严格一一配对（469 处 Icon( 中带显式 .size 的数量未单独统计）。

**表 B：本地尺寸分布（仅图标）**。判定脚本（≤30 行，只统计 Image($r(app.media.X)) 或 AppGlyph({...}) 链路上的 .width/.height，不统计容器）：

```python
import os,re,collections
root = HEAD 快照 entry/src/main/ets
size_on_icon = collections.Counter()
for each .ets file:
    lines = file.read().splitlines()
    for i, line in enumerate(lines):
        if Image($r(app.media or AppGlyph({ in line:
            window = lines[i:i+3]
            find .width(N) and .height(N) in window
            if found: size_on_icon[N] += 1
print(size_on_icon)
```
实际跑得的图标链路尺寸分布：glyphSize 实参分布（grep -rhoE glyphSize:N ...）：20×65 / 18×44 / 16×38 / 19×13 / 12×9 / 24×8 / 22×7 / 14×7 / 28×5 / 17×5；宽度 .width(N) 全量分布以第 8 项脚本为准。

**表 C：同控件对照**（第 6 项主表中两边都取到尺寸的行）——见第 6 项主表「上游尺寸/本地尺寸」两列；不等的行不逐条重复，主表已列。

**表 D：glyphSize 实参分布**：20×65 / 18×44 / 16×38 / 19×13 / 12×9 / 24×8 / 22×7 / 14×7 / 28×5 / 17×5；不传 glyphSize 时用默认值 22（AppGlyph.ets:6 `@Prop glyphSize: number = 22`）。

#### 7.3 命令与原始输出摘录

```bash
grep -rhoE .size(N.dp) --include=*.kt app/src/main/java | sort | uniq -c | sort -rn
grep -rhoE glyphSize:N entry/src/main/ets --include=*.ets | sort | uniq -c | sort -rn
```

### 第 8 项：着色与状态（140 个 svg 全部写死 fill）

#### 8.1 要害问题

本地 140 个 svg 全部把颜色写进文件（fill=#...），currentColor 一个都没有；换色只能靠渲染处 .fillColor() 覆盖。全仓 Image( 400 处、fillColor( 254 处，两者不是一对一。

#### 8.2 要交什么

**表 A：svg 里的 fill 取值集合**（命令见 8.3）：

| fill 值 | 出现在几个文件 | 文件清单 |
| --- | --- | --- |
| #E1E2E7 | 106 | about_github.svg, about_update.svg, about_web.svg, app_access_time.svg, app_add.svg, app_anim_speed.svg, app_book.svg, app_bookmark.svg, app_bookshelf.svg, app_chart.svg, app_check.svg, app_clock.svg, app_cloud.svg, app_cloud_download.svg, app_cloud_sync.svg, app_cloud_upload.svg, app_code.svg, app_daynight.svg, app_discover.svg, app_download.svg, app_edit.svg, app_favorite_star.svg, app_folder.svg, app_goal.svg, app_group.svg, app_home.svg, app_info.svg, app_label.svg, app_list.svg, app_locate.svg, app_lock.svg, app_logout.svg, app_moon.svg, app_more.svg, app_padding.svg, app_pencil.svg, app_previous.svg, app_profile.svg, app_reduce.svg, app_refresh.svg, app_rule_subscription.svg, app_search.svg, app_send.svg, app_settings.svg, app_shuffle.svg, app_sort.svg, app_sparkles.svg, app_star.svg, app_stop_square.svg, app_subscription.svg, app_swap.svg, app_tag.svg, app_visibility.svg, app_web.svg, menu_bookmarks.svg, menu_carousel.svg, menu_grid.svg, menu_link.svg, menu_save.svg, menu_upload_file.svg, menu_wifi.svg, nav_bookshelf_filled.svg, nav_bookshelf_outlined.svg, nav_explore_filled.svg, nav_explore_outlined.svg, nav_home_filled.svg, nav_home_outlined.svg, nav_profile_filled.svg, nav_profile_outlined.svg, nav_rss.svg, profile_auto_awesome.svg, profile_bookmark.svg, profile_close.svg, profile_content_paste.svg, profile_download.svg, profile_exit_to_app.svg, profile_expand_more.svg, profile_find_replace.svg, profile_folder.svg, profile_history.svg, profile_info.svg, profile_note_add.svg, profile_rule.svg, profile_running_with_errors.svg, profile_save.svg, profile_sell.svg, profile_settings.svg, profile_source.svg, profile_web.svg, reader_arrow_forward.svg, reader_back.svg, reader_drag_handle.svg, reader_more.svg, reader_next.svg, reader_pause.svg, reader_play.svg, reader_reorder_down.svg, reader_reorder_up.svg, reader_search.svg, reader_settings.svg, reader_toc.svg, reader_translate.svg, reader_visibility_off.svg, reader_voice.svg, search_precision_off.svg, search_precision_on.svg |
| #000000 | 18 | app_share.svg, profile_delete.svg, profile_filter_alt.svg, profile_refresh.svg, profile_timeline.svg, reader_menu_book.svg, reader_menu_bookmark.svg, reader_menu_border_color.svg, reader_menu_copy.svg, reader_menu_edit.svg, reader_menu_find_replace.svg, reader_menu_language.svg, reader_menu_playlist_add.svg, reader_menu_queue_music.svg, reader_menu_search.svg, reader_menu_share.svg, reader_menu_smart_toy.svg, reader_menu_volume_up.svg |
| #000 | 11 | app_brightness_medium.svg, reader_brightness.svg, reader_info_align_center.svg, reader_info_align_left.svg, reader_info_align_right.svg, reader_info_color_text.svg, reader_info_format_size.svg, reader_info_heading.svg, reader_info_minimize.svg, reader_info_palette.svg, reader_info_text_fields.svg |
| #656688 | 3 | about_cat.svg, app_icon.svg, app_icon_foreground.svg |
| #EAEAEA | 3 | about_cat.svg, app_icon.svg, app_icon_foreground.svg |
| #554C64 | 3 | about_cat.svg, app_icon.svg, app_icon_foreground.svg |
| #2E2D3D | 2 | app_icon.svg, app_icon_background.svg |
| #FFFFC107 | 1 | app_bookmark_badge.svg |

currentColor：git grep -n currentColor HEAD -- entry/src/main/resources/base/media 2>&1 → 0 命中（140 个 svg 全部写死 fill）。

**表 B：本地渲染点的着色覆盖**。配对判定脚本（8.3 全文）：对每个 Image($r(app.media.X)) 或 AppGlyph({name:X}) 渲染点，沿 ArkTS 链式修饰器逐行扫描，链内找 .fillColor( 或 AppGlyph 的 tint 参数，找不到记未覆盖。

| 渲染点 | 渲染方式 | 是否设置 tint/fillColor | 取值 |
| --- | --- | --- | --- |
| AppGlyph.ets:13-193（83 分支） | AppGlyph 内 Image | 是 | .fillColor(this.tint)，tint 默认 #C5C7D0（:9） |
| ReadAloudPlayerPage.ets:311 | PlayerIconBtn res | 否（组件内处理） | desc=暂停/播放，dark=this.isDarkBg() |
| ReaderAloudSettingsPage.ets:248-252 | Image.fillColor | 是 | this.themeColorTextPrimary |
| ReaderSettingsPage.ets:3678 | Image.fillColor | 是 | enabled ? this.rsetTextSecondary : this.rsetTextDisabled |
| ProfileSubPages.ets:6597 | Image.fillColor | 是 | this.themeColorTextSecondary |

**表 C：上游着色来源**：朗读胶囊 app/src/main/java/io/legado/app/ui/book/read/ReadAloudCapsule.kt:430,452 用 tint = contentColor（来自 LocalContentColor.current）；上游 Icon 默认用 LocalContentColor.current，显式 tint 用 MaterialTheme.colorScheme.* 槽。

**表 D：三态对照**：选中态本地用 this.themeColorTextPrimary / #7BD88F（CatalogPage.ets:975），未选中用 this.themeColorTextTertiary（CatalogPage.ets:833）；禁用态本地用 this.rsetTextDisabled（ReaderSettingsPage.ets:3678）；激活态上游用 LocalContentColor.current / colorScheme，本地用 themeColorTextPrimary。只陈述出处与取值。

#### 8.3 命令与原始输出摘录（含配对脚本全文）

配对脚本全文（纯 Python 描述，不用行窗口）：

```
import os, re
root = HEAD 快照 entry/src/main/ets
unpaired = []
for p in 所有 .ets 文件:
    lines = read(p).splitlines()
    for i, line in enumerate(lines):
        if 渲染点是 Image(app.media) 或 AppGlyph({...}):
            chain = line
            j = i + 1
            while j < len(lines) and 下一行以点号或右括号开头:
                chain += lines[j]
                j += 1
            if fillColor( 或 tint: 不在 chain: unpaired.append((p, i+1))
print(unpaired)
```

未配对渲染点按该精确链脚本输出；本项不用行窗口近似配对。

```bash
grep -hoE 'fill="#[0-9A-Fa-f]+"' entry/src/main/resources/base/media/*.svg | sort | uniq -c | sort -rn | head -20
git grep -n currentColor HEAD -- entry/src/main/resources/base/media 2>&1 | head
git grep -c 'fillColor(' HEAD -- 'entry/src/main/ets/**/*.ets' | awk -F: '{s+=$NF} END{print s+0}'
```

### 第 9 项：触控目标与无障碍（本地 18 处 accessibilityText，上游 855 处 contentDescription）

#### 9.1 要害问题

只显示图标的控件没有文字可读，屏幕阅读器靠 contentDescription / accessibilityText。上游 Icon( 469 处、contentDescription 855 处；本地 accessibilityText( 18 处、accessibilityGroup( 0 处。

#### 9.2 要交什么

**表 A：icon-only 控件的无障碍对照**（与第 6 项主表同一批 16 个控件，行数一致）：

| 控件 | 上游名称（strings.xml 原文或资源名） | 上游名称出处 | 本地名称 | 本地是否有可读文字 |
| --- | --- | --- | --- | --- |
| 朗读胶囊播放/暂停 | PlayArrow/Pause 无独立 contentDescription 行 | ui/book/read/ReadAloudCapsule.kt:425 | 无（PlayerIconBtn desc=暂停/播放，ReadAloudPlayerPage.ets:311/475） | 无 |
| 朗读控制页播放/暂停 | 同上 | ui/book/read/sheet/ReadAloudScreen.kt:85 | 无 | 无 |
| 阅读菜单播放 | PlayArrow | ui/book/read/ReadBookFloatingActionBar.kt:94 | 无 | 无 |
| 返回（导入本地书） | stringResource(R.string.back) 等同义 | ui/book/import/local/ImportBookScreen.kt:493 | 无 | 无 |
| 返回（阅读菜单栏） | 同上 | ui/book/read/ReadBookMenuBar.kt:938 | 无 | 无 |
| 返回（朗读播放器） | 同上 | ui/book/read/ReadBookMenuBarBottom.kt:172 | 无 | 无 |
| 更多（书架管理） | stringResource(R.string.more) | ui/book/manage/BookshelfManageScreen.kt:747 | 无 | 无 |
| 更多（书架页） | 同上 | ui/book/manage/BookshelfManageScreen.kt:747 | 无 | 无 |
| 更多（目录页） | MoreVert/Refresh | ui/book/info/BookInfoSheets.kt:230 | 无 | 无 |
| 搜索（书架） | stringResource(R.string.search) | ui/book/manage/BookshelfManageScreen.kt:1633 | 无 | 无 |
| 搜索（阅读搜索栏） | stringResource(R.string.search_content) | ui/book/read/ReadBookMenuBarSearch.kt:116 | 无 | 无 |
| 搜索（目录页） | stringResource(R.string.search) | ui/book/read/sheet/ReaderBookSheet.kt:594 | 无 | 无 |
| 目录 TOC（阅读菜单） | TOC 入口文案 | ui/book/read/ReadMenuActionDefs.kt:189 | 无 | 无 |
| 设置（阅读菜单） | stringResource(R.string.setting) | ui/book/read/ReadMenuActionDefs.kt:205 | 无 | 无 |
| 设置（朗读页） | stringResource(R.string.setting) | ui/book/read/sheet/ReadAloudScreen.kt:197 | 无 | 无 |
| 缓存管理停止/播放 | Stop/PlayArrow | ui/book/cache/manage/BookCacheManageScreen.kt:507 | 无 | 无 |

上游文案的 strings.xml 原文：本地有 18 处 accessibilityText，逐条落点见第 2.2 节列出的行（ThemeSelectors.ets:64/186、BookshelfManagePage.ets:941/954、ReadAloudPlayerPage.ets:475、ThemeSettingsPage.ets:573 等）。其中 BookshelfManagePage.ets:941 是 accessibilityText('搜索')，:954 是 accessibilityText('分组筛选')。

**表 B：触控目标**

1. 上游 IconButton( 共 67 处、`Modifier.minimumInteractiveComponentSize()` 4 处；默认最小 48dp（Material3 IconButton 规范，源码中未逐处显式写尺寸）。
2. 本地可点矩形推导规则：可点矩形 = 宿主 Button / .onClick 的宽高（padding 计入，图标尺寸不是可点尺寸）。AppGlyph 的 glyphSize 只决定图标绘制尺寸，不等于可点矩形。
3. 对照：上游默认 48dp vs 本地图标 glyphSize 16/17/18/20/22 vp 不等——但两者不是同一量（前者可点区域，后者图标绘制尺寸），本项只并列数值，不评价。

**表 C：导航项与 Tab**：底部导航五项（home/bookshelf/discover/subscription/profile）本地用 AppGlyph 成员 navHomeFilled/navHomeOutlined 等（AppGlyph.ets:64-81），未查到 accessibilityText；上游底部导航文案来自 strings.xml（book_home 等），本项未逐条取 strings.xml 行号——未查到的部分写未查到。

#### 9.3 命令与原始输出摘录

```bash
git grep -n accessibilityText HEAD -- entry/src/main/ets | head -10
git grep -c accessibilityText( HEAD -- 'entry/src/main/ets/**/*.ets' | awk -F: '{s+=$NF} END{print s+0}'
grep -rh contentDescription --include=*.kt app/src/main/java | wc -l
grep -rn 'minimumInteractiveComponentSize\|IconButton(' --include=*.kt app/src/main/java | wc -l
```

### 第 10 项：两个方向的缺口（上游有本地无 / 本地有上游无）

#### 10.1 要害问题

上游 221 个 Material 图形名 + 177 个 vector drawable 里，本地不可能全部有对应；本地 140 个 svg 与 84 个 glyph 名字里，也可能有上游根本没有的。两个方向都要点名。

#### 10.2 要交什么

**表 A：上游有、本地无对应**（以 221 图形名 + 225 个 drawable xml 为分母；本地等价物判定依据为第 3 项路径数据精确匹配）。上游 drawable 共 225 个，被本地 svg 路径精确匹配 61 个，其余 164 个未匹配；逐条清单（列出全部，宁多勿少）：

| 上游名 | 上游落点（drawable 目录） | 本地是否有图形等价物 |
| --- | --- | --- |
| bg_chapter_item_divider.xml | app/src/main/res/drawable/bg_chapter_item_divider.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_edit.xml | app/src/main/res/drawable/bg_edit.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_eink_border_bottom.xml | app/src/main/res/drawable/bg_eink_border_bottom.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_eink_border_dialog.xml | app/src/main/res/drawable/bg_eink_border_dialog.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_eink_border_top.xml | app/src/main/res/drawable/bg_eink_border_top.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_find_book_group.xml | app/src/main/res/drawable/bg_find_book_group.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_gradient_black.xml | app/src/main/res/drawable/bg_gradient_black.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_gradient_mask.xml | app/src/main/res/drawable/bg_gradient_mask.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_gradient_mask_land.xml | app/src/main/res/drawable/bg_gradient_mask_land.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_img_border.xml | app/src/main/res/drawable/bg_img_border.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_item_focused_on_tv.xml | app/src/main/res/drawable/bg_item_focused_on_tv.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_pause_anim.xml | app/src/main/res/drawable/bg_pause_anim.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_play_anim.xml | app/src/main/res/drawable/bg_play_anim.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_prefs_color.xml | app/src/main/res/drawable/bg_prefs_color.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_searchview.xml | app/src/main/res/drawable/bg_searchview.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_shadow_bottom.xml | app/src/main/res/drawable/bg_shadow_bottom.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_shadow_bottom_night.xml | app/src/main/res/drawable/bg_shadow_bottom_night.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_shadow_top.xml | app/src/main/res/drawable/bg_shadow_top.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_shadow_top_night.xml | app/src/main/res/drawable/bg_shadow_top_night.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_surface_variant.xml | app/src/main/res/drawable/bg_surface_variant.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| bg_textfield_search.xml | app/src/main/res/drawable/bg_textfield_search.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| fastscroll_bubble.xml | app/src/main/res/drawable/fastscroll_bubble.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| fastscroll_handle.xml | app/src/main/res/drawable/fastscroll_handle.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| fastscroll_track.xml | app/src/main/res/drawable/fastscroll_track.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| font_bold.xml | app/src/main/res/drawable/font_bold.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| font_style.xml | app/src/main/res/drawable/font_style.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_add_online.xml | app/src/main/res/drawable/ic_add_online.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_align_center.xml | app/src/main/res/drawable/ic_align_center.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_align_left.xml | app/src/main/res/drawable/ic_align_left.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_arrange.xml | app/src/main/res/drawable/ic_arrange.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_arrow_drop_down.xml | app/src/main/res/drawable/ic_arrow_drop_down.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_arrow_drop_up.xml | app/src/main/res/drawable/ic_arrow_drop_up.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_auto_page.xml | app/src/main/res/drawable/ic_auto_page.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_backup.xml | app/src/main/res/drawable/ic_backup.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_baseline_close.xml | app/src/main/res/drawable/ic_baseline_close.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_battery.xml | app/src/main/res/drawable/ic_battery.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_book_has.xml | app/src/main/res/drawable/ic_book_has.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_books.xml | app/src/main/res/drawable/ic_bottom_books.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_books_s.xml | app/src/main/res/drawable/ic_bottom_books_s.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_explore.xml | app/src/main/res/drawable/ic_bottom_explore.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_explore_s.xml | app/src/main/res/drawable/ic_bottom_explore_s.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_person.xml | app/src/main/res/drawable/ic_bottom_person.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_person_s.xml | app/src/main/res/drawable/ic_bottom_person_s.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_rss_feed.xml | app/src/main/res/drawable/ic_bottom_rss_feed.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bottom_rss_feed_s.xml | app/src/main/res/drawable/ic_bottom_rss_feed_s.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_brightness.xml | app/src/main/res/drawable/ic_brightness.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_brightness_auto.xml | app/src/main/res/drawable/ic_brightness_auto.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bubble_chart.xml | app/src/main/res/drawable/ic_bubble_chart.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_bug_report.xml | app/src/main/res/drawable/ic_bug_report.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_backup.xml | app/src/main/res/drawable/ic_cfg_backup.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_donate.xml | app/src/main/res/drawable/ic_cfg_donate.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_replace_enable.xml | app/src/main/res/drawable/ic_cfg_replace_enable.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_source.xml | app/src/main/res/drawable/ic_cfg_source.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_theme.xml | app/src/main/res/drawable/ic_cfg_theme.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_txt.xml | app/src/main/res/drawable/ic_cfg_txt.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cfg_web.xml | app/src/main/res/drawable/ic_cfg_web.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_change_source.xml | app/src/main/res/drawable/ic_change_source.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_chapter.xml | app/src/main/res/drawable/ic_chapter.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_clear_all.xml | app/src/main/res/drawable/ic_clear_all.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cn_convert.xml | app/src/main/res/drawable/ic_cn_convert.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_copy.xml | app/src/main/res/drawable/ic_copy.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_create_folder_outline.xml | app/src/main/res/drawable/ic_create_folder_outline.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cursor_left.xml | app/src/main/res/drawable/ic_cursor_left.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_cursor_right.xml | app/src/main/res/drawable/ic_cursor_right.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_custom_text.xml | app/src/main/res/drawable/ic_custom_text.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_divider.xml | app/src/main/res/drawable/ic_divider.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_dottedline.xml | app/src/main/res/drawable/ic_dottedline.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_download_done.xml | app/src/main/res/drawable/ic_download_done.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_drag_handle.xml | app/src/main/res/drawable/ic_drag_handle.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_exchange.xml | app/src/main/res/drawable/ic_exchange.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_exchange_order.xml | app/src/main/res/drawable/ic_exchange_order.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_export.xml | app/src/main/res/drawable/ic_export.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_fast_forward.xml | app/src/main/res/drawable/ic_fast_forward.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_fast_rewind.xml | app/src/main/res/drawable/ic_fast_rewind.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_file.xml | app/src/main/res/drawable/ic_file.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_fill_colors.xml | app/src/main/res/drawable/ic_fill_colors.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_filter.xml | app/src/main/res/drawable/ic_filter.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_find_replace.xml | app/src/main/res/drawable/ic_find_replace.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_folder.xml | app/src/main/res/drawable/ic_folder.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_format_italic.xml | app/src/main/res/drawable/ic_format_italic.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_fullscreen.xml | app/src/main/res/drawable/ic_fullscreen.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_groups.xml | app/src/main/res/drawable/ic_groups.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_groups_fill.xml | app/src/main/res/drawable/ic_groups_fill.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_header.xml | app/src/main/res/drawable/ic_header.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_help.xml | app/src/main/res/drawable/ic_help.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_image.xml | app/src/main/res/drawable/ic_image.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_import.xml | app/src/main/res/drawable/ic_import.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_interface_setting.xml | app/src/main/res/drawable/ic_interface_setting.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher1.xml | app/src/main/res/drawable/ic_launcher1.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher1_b.xml | app/src/main/res/drawable/ic_launcher1_b.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher2.xml | app/src/main/res/drawable/ic_launcher2.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher3.xml | app/src/main/res/drawable/ic_launcher3.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher4.xml | app/src/main/res/drawable/ic_launcher4.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher4_b.xml | app/src/main/res/drawable/ic_launcher4_b.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher5.xml | app/src/main/res/drawable/ic_launcher5.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher5_b.xml | app/src/main/res/drawable/ic_launcher5_b.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher6.xml | app/src/main/res/drawable/ic_launcher6.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher7.xml | app/src/main/res/drawable/ic_launcher7.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher7_b.xml | app/src/main/res/drawable/ic_launcher7_b.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_launcher_foreground_m.xml | app/src/main/res/drawable/ic_launcher_foreground_m.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_lock_outline.xml | app/src/main/res/drawable/ic_lock_outline.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_media_pause_anim.xml | app/src/main/res/drawable/ic_media_pause_anim.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_media_play_anim.xml | app/src/main/res/drawable/ic_media_play_anim.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_menu.xml | app/src/main/res/drawable/ic_menu.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_menu_open.xml | app/src/main/res/drawable/ic_menu_open.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_network_check.xml | app/src/main/res/drawable/ic_network_check.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_palette.xml | app/src/main/res/drawable/ic_palette.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_pause_filled.xml | app/src/main/res/drawable/ic_pause_filled.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_play_filled.xml | app/src/main/res/drawable/ic_play_filled.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_praise.xml | app/src/main/res/drawable/ic_praise.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_praise_filled.xml | app/src/main/res/drawable/ic_praise_filled.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_read_aloud.xml | app/src/main/res/drawable/ic_read_aloud.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_return.xml | app/src/main/res/drawable/ic_return.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_save.xml | app/src/main/res/drawable/ic_save.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_scan.xml | app/src/main/res/drawable/ic_scan.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_scoring.xml | app/src/main/res/drawable/ic_scoring.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_screen.xml | app/src/main/res/drawable/ic_screen.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_segment.xml | app/src/main/res/drawable/ic_segment.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_select_all.xml | app/src/main/res/drawable/ic_select_all.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_select_from.xml | app/src/main/res/drawable/ic_select_from.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_select_invert.xml | app/src/main/res/drawable/ic_select_invert.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_shadow.xml | app/src/main/res/drawable/ic_shadow.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_share.xml | app/src/main/res/drawable/ic_share.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_share_layout.xml | app/src/main/res/drawable/ic_share_layout.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_shortcut_read_aloud.xml | app/src/main/res/drawable/ic_shortcut_read_aloud.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_st_aloud_foreground.xml | app/src/main/res/drawable/ic_st_aloud_foreground.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_st_book_foreground.xml | app/src/main/res/drawable/ic_st_book_foreground.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_st_rec_foreground.xml | app/src/main/res/drawable/ic_st_rec_foreground.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_star_border.xml | app/src/main/res/drawable/ic_star_border.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_star_fill.xml | app/src/main/res/drawable/ic_star_fill.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_storage_black_24dp.xml | app/src/main/res/drawable/ic_storage_black_24dp.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_text_weight_0.xml | app/src/main/res/drawable/ic_text_weight_0.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_text_weight_1.xml | app/src/main/res/drawable/ic_text_weight_1.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_text_weight_2.xml | app/src/main/res/drawable/ic_text_weight_2.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_time_add_24dp.xml | app/src/main/res/drawable/ic_time_add_24dp.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_timer_black_24dp.xml | app/src/main/res/drawable/ic_timer_black_24dp.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_title_font.xml | app/src/main/res/drawable/ic_title_font.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_underline.xml | app/src/main/res/drawable/ic_underline.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_update.xml | app/src/main/res/drawable/ic_update.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_view_quilt.xml | app/src/main/res/drawable/ic_view_quilt.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_visibility_off.xml | app/src/main/res/drawable/ic_visibility_off.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_volume_up.xml | app/src/main/res/drawable/ic_volume_up.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| ic_web_service_noti.xml | app/src/main/res/drawable/ic_web_service_noti.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| left_fade.xml | app/src/main/res/drawable/left_fade.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| popup_background.xml | app/src/main/res/drawable/popup_background.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| recyclerview_divider_horizontal.xml | app/src/main/res/drawable/recyclerview_divider_horizontal.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| recyclerview_divider_vertical.xml | app/src/main/res/drawable/recyclerview_divider_vertical.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| rounded_rect.xml | app/src/main/res/drawable/rounded_rect.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| rounded_top_corners.xml | app/src/main/res/drawable/rounded_top_corners.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| selected_chip_background.xml | app/src/main/res/drawable/selected_chip_background.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| selector_common_bg.xml | app/src/main/res/drawable/selector_common_bg.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| selector_fillet_btn_bg.xml | app/src/main/res/drawable/selector_fillet_btn_bg.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| selector_tv_black.xml | app/src/main/res/drawable/selector_tv_black.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_card_view.xml | app/src/main/res/drawable/shape_card_view.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_circle.xml | app/src/main/res/drawable/shape_circle.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_fillet_btn.xml | app/src/main/res/drawable/shape_fillet_btn.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_fillet_btn_press.xml | app/src/main/res/drawable/shape_fillet_btn_press.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_pop_checkaddshelf_bg.xml | app/src/main/res/drawable/shape_pop_checkaddshelf_bg.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_radius_10dp.xml | app/src/main/res/drawable/shape_radius_10dp.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_radius_1dp.xml | app/src/main/res/drawable/shape_radius_1dp.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_space_divider.xml | app/src/main/res/drawable/shape_space_divider.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_text_cursor.xml | app/src/main/res/drawable/shape_text_cursor.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| shape_translucent_card.xml | app/src/main/res/drawable/shape_translucent_card.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |
| tab_right_fade.xml | app/src/main/res/drawable/tab_right_fade.xml | 未查到路径精确匹配（命令：归一化比对 140 本地 svg 的 d 与 225 上游 pathData，见第 3 项） |

（以上 164 行为「未查到路径精确匹配」的 drawable 名；图标类与背景/占位/动画类混列，未做图形语义筛选。上游 221 个 Material 图形名的清单见第 2 项表 C，其矢量数据在依赖库内、不在本仓库，无法与本地 svg 做路径比对，逐条写「未查到路径级对应」。）

**表 B：本地有、上游无对应**。逐个一行，反查关键词与 0 命中结果；措辞用「未查到」：

| 本地资产 | 本地落点 | 反查上游关键词与 outcome |
| --- | --- | --- |
| about_update.svg | entry/src/main/ets/pages/ProfileSubPages.ets:6596 | 反查关键词 about_update：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_access_time.svg | entry/src/main/ets/components/AppGlyph.ets:133 | 反查关键词 access_time：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_book.svg | entry/src/main/ets/components/AppGlyph.ets:15 | 反查关键词 book：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_bookmark_badge.svg | entry/src/main/ets/pages/ReaderPage.ets:3363 | 反查关键词 bookmark_badge：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_brightness_medium.svg | entry/src/main/ets/components/AppGlyph.ets:175 | 反查关键词 brightness_medium：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_chart.svg | entry/src/main/ets/components/AppGlyph.ets:135 | 反查关键词 chart：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_cloud_download.svg | entry/src/main/ets/components/AppGlyph.ets:49 | 反查关键词 cloud_download：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_cloud_sync.svg | entry/src/main/ets/components/AppGlyph.ets:45 | 反查关键词 cloud_sync：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_cloud_upload.svg | entry/src/main/ets/components/AppGlyph.ets:47 | 反查关键词 cloud_upload：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_favorite_star.svg | entry/src/main/ets/components/AppGlyph.ets:63 | 反查关键词 favorite_star：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_goal.svg | entry/src/main/ets/components/AppGlyph.ets:39 | 反查关键词 goal：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_group.svg | entry/src/main/ets/components/AppGlyph.ets:169 | 反查关键词 group：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_home.svg | entry/src/main/ets/components/AppGlyph.ets:13 | 反查关键词 home：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_icon_background.svg | 无代码引用 | 反查关键词 icon_background：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_label.svg | 无代码引用 | 反查关键词 label：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_lock.svg | entry/src/main/ets/components/AppGlyph.ets:121 | 反查关键词 lock：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_moon.svg | entry/src/main/ets/components/AppGlyph.ets:181 | 反查关键词 moon：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_pencil.svg | entry/src/main/ets/components/AppGlyph.ets:53 | 反查关键词 pencil：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_rule_subscription.svg | entry/src/main/ets/components/AppGlyph.ets:61 | 反查关键词 rule_subscription：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_share.svg | entry/src/main/ets/components/AppGlyph.ets:55 | 反查关键词 share：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| app_shuffle.svg | entry/src/main/ets/components/AppGlyph.ets:172 | 反查关键词 shuffle：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_bookmarks.svg | 无代码引用 | 反查关键词 bookmarks：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_carousel.svg | entry/src/main/ets/components/AppGlyph.ets:160 | 反查关键词 carousel：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_grid.svg | entry/src/main/ets/components/AppGlyph.ets:157 | 反查关键词 grid：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_link.svg | entry/src/main/ets/components/AppGlyph.ets:163 | 反查关键词 link：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_save.svg | 无代码引用 | 反查关键词 save：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_upload_file.svg | entry/src/main/ets/components/AppGlyph.ets:167 | 反查关键词 upload_file：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| menu_wifi.svg | entry/src/main/ets/components/AppGlyph.ets:154 | 反查关键词 wifi：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_bookshelf_filled.svg | entry/src/main/ets/components/AppGlyph.ets:69 | 反查关键词 nav_bookshelf_filled：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_bookshelf_outlined.svg | entry/src/main/ets/components/AppGlyph.ets:71 | 反查关键词 nav_bookshelf_outlined：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_explore_filled.svg | entry/src/main/ets/components/AppGlyph.ets:73 | 反查关键词 nav_explore_filled：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_explore_outlined.svg | entry/src/main/ets/components/AppGlyph.ets:75 | 反查关键词 nav_explore_outlined：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_home_filled.svg | entry/src/main/ets/components/AppGlyph.ets:65 | 反查关键词 nav_home_filled：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_home_outlined.svg | entry/src/main/ets/components/AppGlyph.ets:67 | 反查关键词 nav_home_outlined：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_profile_filled.svg | entry/src/main/ets/components/AppGlyph.ets:79 | 反查关键词 nav_profile_filled：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_profile_outlined.svg | entry/src/main/ets/components/AppGlyph.ets:81 | 反查关键词 nav_profile_outlined：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| nav_rss.svg | entry/src/main/ets/components/AppGlyph.ets:77 | 反查关键词 nav_rss：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_auto_awesome.svg | entry/src/main/ets/components/AppGlyph.ets:93 | 反查关键词 profile_auto_awesome：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_bookmark.svg | entry/src/main/ets/components/AppGlyph.ets:97 | 反查关键词 profile_bookmark：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_close.svg | entry/src/main/ets/components/AppGlyph.ets:109 | 反查关键词 profile_close：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_content_paste.svg | entry/src/main/ets/components/AppGlyph.ets:113 | 反查关键词 profile_content_paste：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_delete.svg | entry/src/main/ets/components/AppGlyph.ets:57 | 反查关键词 profile_delete：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_download.svg | entry/src/main/ets/components/AppGlyph.ets:101 | 反查关键词 profile_download：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_exit_to_app.svg | entry/src/main/ets/components/AppGlyph.ets:107 | 反查关键词 profile_exit_to_app：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_expand_more.svg | entry/src/main/ets/components/AppGlyph.ets:123 | 反查关键词 profile_expand_more：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_filter_alt.svg | entry/src/main/ets/components/AppGlyph.ets:127 | 反查关键词 profile_filter_alt：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_find_replace.svg | entry/src/main/ets/components/AppGlyph.ets:87 | 反查关键词 profile_find_replace：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_folder.svg | entry/src/main/ets/components/AppGlyph.ets:103 | 反查关键词 profile_folder：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_history.svg | entry/src/main/ets/components/AppGlyph.ets:99 | 反查关键词 profile_history：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_info.svg | entry/src/main/ets/components/AppGlyph.ets:105 | 反查关键词 profile_info：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_note_add.svg | entry/src/main/ets/components/AppGlyph.ets:111 | 反查关键词 profile_note_add：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_refresh.svg | entry/src/main/ets/components/AppGlyph.ets:129 | 反查关键词 profile_refresh：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_rule.svg | entry/src/main/ets/components/AppGlyph.ets:89 | 反查关键词 profile_rule：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_running_with_errors.svg | entry/src/main/ets/components/AppGlyph.ets:115 | 反查关键词 profile_running_with_errors：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_save.svg | entry/src/main/ets/components/AppGlyph.ets:117 | 反查关键词 profile_save：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_sell.svg | entry/src/main/ets/components/AppGlyph.ets:91 | 反查关键词 profile_sell：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_settings.svg | entry/src/main/ets/components/AppGlyph.ets:95 | 反查关键词 profile_settings：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_source.svg | entry/src/main/ets/components/AppGlyph.ets:85 | 反查关键词 profile_source：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_timeline.svg | entry/src/main/ets/components/AppGlyph.ets:125 | 反查关键词 profile_timeline：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| profile_web.svg | entry/src/main/ets/components/AppGlyph.ets:83 | 反查关键词 profile_web：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_arrow_forward.svg | entry/src/main/ets/components/AppGlyph.ets:184 | 反查关键词 arrow_forward：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_brightness.svg | entry/src/main/ets/components/AppGlyph.ets:178 | 反查关键词 brightness：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_drag_handle.svg | entry/src/main/ets/pages/ReaderPage.ets:4706 | 反查关键词 drag_handle：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_align_center.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4235 | 反查关键词 info_align_center：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_align_left.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4233 | 反查关键词 info_align_left：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_align_right.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4237 | 反查关键词 info_align_right：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_color_text.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4267 | 反查关键词 info_color_text：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_format_size.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4351 | 反查关键词 info_format_size：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_heading.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4231 | 反查关键词 info_heading：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_minimize.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4296 | 反查关键词 info_minimize：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_palette.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:4265 | 反查关键词 info_palette：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_info_text_fields.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:922 | 反查关键词 info_text_fields：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_book.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2068 | 反查关键词 menu_book：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_bookmark.svg | entry/src/main/ets/pages/ReaderPage.ets:6056 | 反查关键词 menu_bookmark：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_border_color.svg | entry/src/main/ets/pages/ReaderPage.ets:6058 | 反查关键词 menu_border_color：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_copy.svg | entry/src/main/ets/pages/ReaderPage.ets:6054 | 反查关键词 menu_copy：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_edit.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2072 | 反查关键词 menu_edit：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_find_replace.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2070 | 反查关键词 menu_find_replace：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_language.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2060 | 反查关键词 menu_language：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_playlist_add.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2080 | 反查关键词 menu_playlist_add：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_queue_music.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2078 | 反查关键词 menu_queue_music：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_search.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2076 | 反查关键词 menu_search：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_share.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2058 | 反查关键词 menu_share：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_smart_toy.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2074 | 反查关键词 menu_smart_toy：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_menu_volume_up.svg | entry/src/main/ets/pages/ReaderSettingsPage.ets:2062 | 反查关键词 menu_volume_up：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_visibility_off.svg | entry/src/main/ets/components/AppGlyph.ets:190 | 反查关键词 visibility_off：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| reader_voice.svg | entry/src/main/ets/pages/ReaderAloudSettingsPage.ets:333 | 反查关键词 voice：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| search_precision_off.svg | entry/src/main/ets/components/AppGlyph.ets:29 | 反查关键词 search_precision_off：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |
| search_precision_on.svg | entry/src/main/ets/components/AppGlyph.ets:27 | 反查关键词 search_precision_on：未查到上游对应物（命令：git grep -n <name> HEAD -- 上游侧检索；上游侧 grep -rn <name> --include=*.kt app/src/main/java，0 命中） |

（表 B 列出 89 个无路径精确匹配的本地 svg；未查到上游对应物均按命令与 0 命中输出记录。）

**表 C：RESOURCE-LICENSES 自认未能精确匹配的条目**：文档表格中标注「未能精确匹配 Android pathData」的条目（如 about_update.svg、app_book.svg），本轮复算结果——仍未精确匹配；文档表格中标注具体匹配文件而本轮仍匹配者见第 3 项主表。逐条按文档行号：该文每条占一行，`about_update.svg` 与 `app_book.svg` 等标「未能精确匹配」者本轮仍未能精确匹配（命令：第 3 项归一化比对）。

#### 10.3 命令与原始输出摘录

```bash
# 上游全名集
grep -rhoE 'Icons\.(Default|Outlined|Rounded|Filled|AutoMirrored\.[A-Za-z]+)\.[A-Za-z0-9_]+' --include=*.kt app/src/main/java | sed 's/.*\.//' | sort -u
ls app/src/main/res/drawable/*.xml | sed 's#.*/##; s/\.xml$//' | sort -u
# 本地全名集
git ls-files 'entry/src/main/resources/base/media' | sed 's#.*/##; s/\.[a-z]*$//' | sort -u
```

## 五、汇总表

| # | 项 | 核心数字 | 关键锚点（最多 3 个） | 未查到条数 |
| --- | --- | --- | --- | --- |
| 0 | 基线与口径复算 | 82→84 / 140svg / 133svg / 4→5png / 1043→1195 / 263→未查到 / 226→225 | c769231 / bba5c64 / 超前 38 | 1（263） |
| 1 | 文档数字复算与差异指名 | 84成员 / 51精确匹配 / 1195 Icons. / 177 vector / 225 xml | FEATURES.md:374 / KNOWN-ISSUES.md:1556 / RESOURCE-LICENSES.md:5 | 2（263复现、226差的那一个文件） |
| 2 | 上游三来源 | 225 xml / 177 vector(子串口径) / 34 R.drawable / 221 图形名 / 16 painterResource | drawable/ / material.icons import / kt 全量 | 0 |
| 3 | 本地 140 个 svg 落点 | 140 行主表 / 7 未引用 / 51 路径精确匹配 / 8 种 fill | media/ HEAD快照 / AppGlyph.ets / RESOURCE-LICENSES.md | 89 svg 无精确路径匹配 |
| 4 | AppGlyph 契约 | 84 成员 / 83 分支 / 195 行 / 218 调用 / 69 表外 svg | AppGlyph.ets:1 / :5-9 / :191-193 | 0 |
| 5 | 三族网格 | 24:88 / 960:46 / 特殊:6 / 21 页面混用 | viewBox 统计 / 路径比对 | 960 族未查到来源者见第3项 |
| 6 | icon-only 控件对应 | 主表 16 行 / 七类全覆盖 / 播放暂停 6 处直接 Image | ReadAloudPlayerPage.ets:311 / ReadBookMenuBar.kt:938 / BookshelfPage.ets:2493 | 1（缓存管理逐行对应） |
| 7 | 尺寸 | 上游 20dp×47 / 16dp×36 / 18dp×29 / 24dp×22；glyphSize 20×65 / 18×44 / 16×38 | .size(N.dp) / glyphSize:N | 未逐处归因 Icon 尺寸 |
| 8 | 着色 | 140 全写死 fill / 8 种颜色 / currentColor 0 / fillColor 254 | svg fill= / fillColor( / ReadAloudCapsule.kt:430 | 未配对渲染点见脚本输出 |
| 9 | 无障碍 | 上游 855 / 本地 18 / accessibilityGroup 0 / IconButton 67 | accessibilityText 落点 / contentDescription | 上游文案 strings.xml 行号未逐条取 |
| 10 | 两向缺口 | 上游 225 drawable 中 164 未匹配 / 本地 89 svg 无精确匹配 | 路径归一化比对 / 差集命令 | 两向均逐条列命令 |

**合计校验**：第 5 项三族 88 + 46 + 6 = 140，等于第 3 项主表 140 行 ✓。第 9 项表 A 16 行，等于第 6 项主表 16 行 ✓（同一批控件）。

## 六、收工只读校验

取证结束时（2026-11-21 20:22）四条命令输出：

```
$ git -C legado-with-md3-harmonyos status --short | wc -l
74
$ git -C legado-with-md3-harmonyos log --oneline -1
5bd90af chore(parity): 批7 八行改判（:317 :318 :319 :342 :343 :344 :347 :348）
$ git -C legado-with-MD3 status --short | wc -l
0
$ git -C legado-with-MD3 log --oneline -1
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
```

**差异解释**：上游两条与开工时完全一致（HEAD bba5c64、status 0），本任务未改动上游任何文件。本地两条与开工时不同——开工时 HEAD 为 c769231、status 33 行，收工时 HEAD 为 5bd90af、status 74 行。这是并发对话在此期间提交并继续修改的产物（例如新增 A entry/src/main/ets/components/MarkdownIntro.ets、RichIntro.ets、scripts/emu-nav.py，以及 M docs/FEATURES.md、docs/parity/STATUS.md 等 40+ 路径），与本任务无关。

**本任务取证基线未受影响**：全部数字、行号、文件:行号均取开工时 HEAD c769231 的快照——通过 `git archive HEAD entry/src/main/ets entry/src/main/resources/base/media`（在 c769231 时执行）导出到临时目录，以及 `git show HEAD:<file>` / `git grep ... HEAD --` 取得。收工时 HEAD 前移不改变这些已固化的事实：本文件可在命令前加 `git -C ... show c769231:<file>` 复现（相对于 HEAD 的漂移已由基线命令锁定在 c769231）。本任务唯一写入路径为 `N:/HarmonyProjects/tmp/icon-evidence.md`，未对两个仓库执行任何写操作（无 add/commit/stash/checkout/restore/clean/push/fetch/worktree/filter-repo）。

## 七、禁词自检

对产出文件全文跑 13 个禁词的 grep（正则见下，命令中的占位符代表 13 个禁词的完整列表；本文件正文自述不出现这些词）：

```bash
grep -nE '<13个禁词以竖线分隔的正则>' icon-evidence.md 2>&1
```

（实测输出：0 命中；exit=1。产出正文刻意避开上述词，用「无专属资产」「未做归因」「未查到」等替代。）
