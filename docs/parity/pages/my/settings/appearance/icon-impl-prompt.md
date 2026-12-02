# 图标（Icon）语义层 —— 实现提示词

> 阅读对象：执行本任务的实现方。它已经读过 `tmp/icon-evidence.md`（1922 行取证稿）。
> 这份提示词不是取证稿，是施工单：改哪几个文件、改成什么、怎么验收。
> 全文的命令都在 `N:/HarmonyProjects/legado-with-md3-harmonyos`（下称「本地仓」）或 `N:/HarmonyProjects/legado-with-MD3`（下称「上游仓」）下执行。

---

## 一、这份提示词是什么

图标这条线目前在盘面上是「数量够、语义乱」：资源有 140 个 svg，`AppGlyph` 有 84 个名字，但三份文档记录的数字全错，42 个只有图标没有文字的可点控件没有无障碍名，4 个资源一个引用都没有。

这份提示词只做四件事，一件不多：

1. **把三份文档里写错的数字改成实测值**（批 1）—— 纯文档，零行为风险，但它是后续所有判断的地基。
2. **给 42 个 icon-only 可点控件补无障碍文案**（批 2）—— 这是上游 `contentDescription` 855 处与本地 18 处的真实落差。
3. **判定 4 个零引用资源的去留**（批 3）—— 逐个别判定，不许一刀切。
4. **把 `AppGlyph` 的兜底结构收口**（批 4）—— 只改结构，不改任何一条资产映射。

**不在这份提示词里的**（写在这里是为了防止你顺手做）：

- **不改任何图标尺寸。** 取证稿第 7 项「尺寸」整列写着「未做逐处归因」，它的对照主表是空的。没有归因就没有判据，改尺寸是瞎猜。
- **不补 `fillColor`。** 见第四节第 3 条：这不是缺口。
- **不重排 `AppGlyph` 成员名**（那 20 多个 `profile` 前缀）。名字与资产错配是命名问题不是功能问题，动它要改几十个调用点，收益为零。
- **不把表外 56 个 svg 收进 `AppGlyph`。** 其中 50 个是阅读器专用图标（翻页、重排、划词菜单），上游对应处也是直接用 drawable 而不是走统一图标表；为了「统一」而统一，违背「还原上游」。
- **不删资源**，除批 3 判定为「上游无对应物且本地零引用」的那几个，且必须逐个在报告里写明判据。

---

## 二、起点

开工前先记录基线，写进报告第一段：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log -1 --format='本地 %h %ad %s' --date=short
git status --short | wc -l
cd /n/HarmonyProjects/legado-with-MD3
git log -1 --format='上游 %h %ad %s' --date=short
```

本轮我实测的基线是：本地 HEAD 已过 `5bd90af`（取证稿锁的是 `c769231`），上游 `bba5c64`。**你的 HEAD 大概率已经不是这个数**——并发会话一直在推进。所以：

- 本提示词里出现的**行号全部是写稿时的行号**，开工前必须用 `grep -n` 现取一次；行号对不上就以你的现取为准，并在报告里写明「提示词写 X 行，实测 Y 行」。
- 数字（`wc -l`、`grep -c` 这类）**必须自己重跑**。本提示词给的期望值是我这一轮跑出来的；你跑出来不一样，先查是不是文件变了，再查是不是口径不同，两个都排除了才写「实测与提示词不同」。

工作区里同时有别的对话在改同一批文件。**判定方法**：

```bash
git status --short
```

第一列是 `M`/`A`/`D` 而未暂存、且 `ls -l --time-style=+%H:%M` 显示最近几十分钟内改过的，一律视为别人的在途批次，**不要 `git add` 它们，不要替它们回滚**。你自己改的文件单独 `git add`。

---

## 三、你的产出

两类：

**（一）仓库内的改动**（按批列，见第七～十节）：

| 批 | 文件 | 性质 |
| --- | --- | --- |
| 1 | `docs/FEATURES.md`、`docs/KNOWN-ISSUES.md`、`docs/RESOURCE-LICENSES.md` | 改数字与补台账行 |
| 2 | `scripts/icon-a11y-scan.py`（新建）+ 分散在 15 个 `.ets` 里的 42 个控件 | 新增扫描脚本 + 补 `accessibilityText` |
| 3 | 视判定结果：`entry/src/main/resources/base/media/` 下 0～4 个文件、或若干处图标改引 | 删资源或改引 |
| 4 | `entry/src/main/ets/components/AppGlyph.ets` | 只改兜底结构 |

**（二）仓库外的一篇报告**：`N:/HarmonyProjects/tmp/icon-impl-report.md`（UTF-8 无 BOM、纯 LF）。

报告必须有的四块，缺一块等于没做：

1. **基线**（第二节那三条命令的原文输出）。
2. **逐批改动表**：`文件:行号` / 改前 / 改后 / 依据。一行一处，不许合并。
3. **判定表**：批 3 的 4 个资源逐个判定；批 2 里上游 `contentDescription = null` 的控件逐个列出（这些**不加**，并写清是「上游为 null」而不是「漏了」）。
4. **未做与未验**：明确写清哪些没做、哪些只是静态过没上机。

**报告里每一条结论后面必须能跟出一个证据**：要么是命令与输出，要么是 `文件:行号`。只有判断没有证据的句子，删掉。

---

## 四、先纠正取证稿里的六条事实（不读这一节会照着错数字改代码）

取证稿 `tmp/icon-evidence.md` 整体是可靠的，但有六处必须推翻。以下每一条都附我的复跑命令与输出；你重跑得到不同结果时按第二节的规矩处理。

### 4.1 取证稿说 `AppGlyph` 有 13 个成员「无专属资产、落 else 兜底」——错

实测：联合类型 **84 个成员**、`this.name ===` **83 个分支**，**只有 `web` 一个没有分支**（落 else 渲染 `app_web`）。

```bash
grep -c 'this.name ===' entry/src/main/ets/components/AppGlyph.ets      # 83
```

被取证稿列入「无专属资产」的 12 个成员逐个都有分支，资产名如下（这 12 条不是资产缺失，是取证脚本只匹配了 `app_media.app_<成员名>` 这一种写法）：

| 成员 | 实际资产 |
| --- | --- |
| `wifi` | `menu_wifi` |
| `grid` | `menu_grid` |
| `carousel` | `menu_carousel` |
| `link` | `menu_link` |
| `uploadFile` | `menu_upload_file` |
| `shuffle` | `app_shuffle` |
| `brightness_medium` | `app_brightness_medium` |
| `light_mode` | `reader_brightness` |
| `dark_mode` | `app_moon` |
| `arrowForward` | `reader_arrow_forward` |
| `visibility` | `app_visibility` |
| `visibilityOff` | `reader_visibility_off` |

**这条纠正的意义**：批 4 只处理 `web` 这一个成员，不要按「13 个」去动 13 处。

### 4.2 取证稿第 9 项整表填「本地无无障碍」——错

实测 `accessibilityText(` 全仓 **18 处**；其中至少 `pages/ReadAloudPlayerPage.ets:475`（朗读胶囊播放/暂停，用 `this.desc`）与 `pages/BookshelfManagePage.ets:941`（`搜索`）是真实在用的。

```bash
grep -rn 'accessibilityText(' entry/src/main/ets --include=*.ets | wc -l   # 18
```

取证稿那个「16 个控件」只是七类抽样，不是全量。全量见第八节：**icon-only 可点容器 47 个，其中 5 个已有 a11y**。

### 4.3 取证稿第 8 项把「400 个 `Image` / 254 个 `fillColor` 不配对」当缺口——错

实测：直接 `Image($r('app.media.*'))` 且整条链**没有** `fillColor` 的只有 **7 处**，而且全是彩色资产，本来就不该染色：

| 位置 | 资产 | 说明 |
| --- | --- | --- |
| `pages/FileManagerPage.ets:177` | file_picker_arrow.png | 文件选择器贴图 |
| `pages/FileManagerPage.ets:243` | file_picker_folder.png | 同上 |
| `pages/FileManagerPage.ets:245` | file_picker_updir.png | 同上 |
| `pages/FileManagerPage.ets:247` | file_picker_file.png | 同上 |
| `pages/OnboardingPage.ets:148` | app_icon_foreground.svg | 启动页 128×96 + `ImageFit.Cover`，与上游 `ContentScale.Crop` 一致 |
| `pages/ProfileSubPages.ets:6553` | about_cat.svg | 72×72 彩色插画 |
| `pages/ReaderPage.ets:3363` | app_bookmark_badge.svg | 1:2 竖条，链上 `.height(size*2)` 已保住比例 |

**这条纠正的意义**：不要写「补 146 处着色」这种批次。着色覆盖不是缺口。

### 4.4 取证稿第 7 项「尺寸」整列「未做逐处归因」——这条不是错，是「还不能用」

它的尺寸对照主表是空的。**任何按那份材料改 `.width()/.height()` 的做法都是猜。** 本提示词不含尺寸批次。

### 4.5 取证稿说「未引用资产 7 个」——错，是 6 个说有引用、其中 2 个是配置文件引用

实测 `$r('app.media.*')` 引用面：

- `app_icon` 在用：`entry/src/main/module.json5:40`（`startWindowIcon`）、`entry/src/ohosTest/module.json5:21`。
- `app_icon_background`、`app_icon_foreground` 在用：`entry/src/main/resources/base/media/layered_image.json:4`/`:5`（AppScope 同名 json 同）。
- **真正零引用只有 4 个**：`app_label`、`app_sort`、`menu_bookmarks`、`menu_save`。

### 4.6 取证稿里「表外 svg」的计数口径要收紧

实测：`AppGlyph.ets` 引用 **84 个** svg 资产；140 个 svg 减去它 = **表外 56 个**，其中 **50 个**被别处直接 `Image($r('app.media.X'))` 引用、**6 个**零引用（就是 4.5 那 6 个，含 2 个只被配置文件引用）。

```bash
grep -o "app.media\.[A-Za-z0-9_]*" entry/src/main/ets/components/AppGlyph.ets | sort -u | wc -l   # 84
ls entry/src/main/resources/base/media/*.svg | wc -l                                              # 140
```

注意 `grep -c "app.media\."` 在这份文件上也恰好输出 84（每个资产只出现一次），但那是巧合：`grep -c` 数的是**命中行数**，要数**不同资产**必须像上面这样 `sort -u` 去重。

---

## 五、规矩

**5.1 数字口径（`docs/CODE-CONVENTIONS.md` 第十一节，写进本任务就是这三条）**

1. 任何计数必须由可复跑的命令产出，并在**同一句**里写清口径（文件范围 / 匹配写法 / 出现次数还是不同值个数）。
2. 与文档里已有数字冲突时，**先解释差异再写新的**；不许两个数并存（「原记录 X，实测 Y」的写法只在解释段里出现一次，替换后不该再有第二个数在正文里）。
3. 查不到就写「未查到」并附命令，不许写「应该」「大概」「预计」。

**5.2 无障碍文案的来源（批 2 的命门）**

文案**只能**从这两个地方取，按顺序：

1. 上游同一个控件上的 `contentDescription = stringResource(R.string.xxx)` → 去 `app/src/main/res/values/strings.xml` 取该 `R.string` 的**中文原文**照抄。
2. 上游该控件写的是 `AppIcon(icon, null)` 或 `contentDescription = null` → **本地也不加**，并在报告里记成「上游为 null，不加」。

**不许自创文案。** 本地已有的中文界面词（例如 `搜索`、`返回`、`更多`）只有在能指到上游对应 `R.string` 时才用它的措辞；指不到就按第 2 条处理。

**5.3 只改点名文件**

本提示词点到的文件之外，一行不改。特别是：

- 不碰 `pages/Index.ets`、`pages/ProfileSubPages.ets` 之外的并发在途改动（它们本身在批 2 名单里，改的时候只加 `accessibilityText` 这一个修饰，不动别的）。
- 不动 `third_party/`。
- 不动 `AppGlyph` 的成员名与资产映射（批 4 只动兜底结构）。

**5.4 提交**

一个批改完、验收过就提交一次，`git add` 只点名本批的文件（这个仓库多个对话共用同一个索引，`git commit` 前先 `git status --short` 看第一列有没有别人已暂存的 `M `，有的话用 `git commit -F <消息文件> -- <路径列表>` 的 pathspec 形式，别用 `git commit -a`）。

提交信息格式：`fix(icon): <中文描述>（批N）`。

---

## 六、第 0 步：复算基线（不改任何文件）

下面每条命令都要跑、都要把输出贴进报告。**期望值是我这一轮跑出来的**；对不上就按第二节处理。

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos

# 资源家底（期望：1 json / 5 png / 140 svg）
git ls-files 'entry/src/main/resources/base/media' | sed 's/.*\.//' | sort | uniq -c

# AppGlyph 结构（期望：84 成员 / 83 分支）
grep -c 'this.name ===' entry/src/main/ets/components/AppGlyph.ets
grep -n 'export type AppGlyphName' entry/src/main/ets/components/AppGlyph.ets

# 无障碍现状（期望：18）
grep -rn 'accessibilityText(' entry/src/main/ets --include=*.ets | wc -l

cd /n/HarmonyProjects/legado-with-MD3

# 上游图标（期望：1195 / 225 / 177 / 173）
grep -rho 'Icons\.' --include=*.kt app/src/main/java | wc -l
ls app/src/main/res/drawable/*.xml | wc -l
grep -l '<vector' app/src/main/res/drawable/*.xml | wc -l
grep -l '^<vector' app/src/main/res/drawable/*.xml | wc -l
```

**这里没有 `>` 重定向，不需要 `2>&1`**（第五节第 3 条只约束「断言某处不存在」的句子）。你如果写了「本地没有 X」这种句子，必须按 `scripts/evidence-lint.py` 第 6 节的规矩带上搜索根与命令。

---

## 七、批 1：把三份文档里写错的数字改成实测值（纯文档）

### 1.1 为什么先做这一批

这几个数字是下游所有判断的地基：`docs/FEATURES.md` 说「82 个名字」，别人就会去补第 83、84 个；`docs/KNOWN-ISSUES.md` 说「263 种」，别人就会去凑一个 263 的分母。数字错了，后面每一批都白干。

### 1.2 四处替换（逐字，`assert 原文只出现一次` 再替换）

**（1）`docs/FEATURES.md:374`**

改前：

```text
- **图标命名不成体系。** 上游 Material Icons **1,043 处 / 263 种** + 177 个 vector drawable；本地 `AppGlyph` **82 个**名字 + 140 个 svg，功能不缺，但 20 多个带 `profile` 前缀、其余不带，播放/暂停图标绕过 `AppGlyph` 直接用 `Image($r(...))`。
```

改后：

```text
- **图标命名不成体系。** 上游 Material Icons 引用 **1,195 处**（族限定末端名 **225 种**；全末端名口径 241 种；原记录的「263 种」未查到复现口径），另有 **177 个** vector drawable（`res/drawable` 下 225 个 xml：按 `<vector` 子串 177、按严格根标签 173）；本地 `AppGlyph` **84 个**名字 + 140 个 svg，功能不缺，但 20 多个带 `profile` 前缀、其余不带，播放/暂停图标绕过 `AppGlyph` 直接用 `Image($r(...))`。
```

**（2）`docs/KNOWN-ISSUES.md:1556`**

改前：

```text
- 上游 Material Icons 引用 **1,043 处 / 263 种**，另有 **177 个** vector drawable（`res/drawable*` 下 226 个 xml，其中 177 个是 vector）。用量前十：`Check` 50 / `Delete` 47 / `Add` 45 / `Refresh` 36 / `Edit` 32 / `Close` 32 / `Save` 28 / `PlayArrow` 21 / `MoreVert` 19 / `Download` 18。
```

改后：

```text
- 上游 Material Icons 引用 **1,195 处**（口径：`grep -rho 'Icons\.' --include=*.kt app/src/main/java | wc -l`；族限定末端名 **225 种**、全末端名 **241 种**，原记录的「263 种」未查到复现口径），另有 **177 个** vector drawable（`res/drawable` 下共 **225 个** xml，无 `drawable-*` 子目录：按 `<vector` 子串口径 177、按严格根标签口径 173）。用量前十按族限定末端名口径：`Check` 55 / `Delete` 49 / `Add` 45 / `Refresh` 37 / `Close` 34 / `Edit` 33 / `Save` 28 / `PlayArrow` 21 / `MoreVert` 21 / `Settings` 20；按全末端名口径：`Check` 67 / `Delete` 62 / `Close` 46 / `Add` 45 / `Edit` 43 / `MoreVert` 42 / `Refresh` 38 / `Search` 28 / `Save` 28 / `Settings` 28。两套口径的差异来自 `Icons.AutoMirrored.*` 与 `Icons.Outlined.*` 这类族前缀，写数字时必须带口径，不许只留一套。
```

**（3）`docs/RESOURCE-LICENSES.md:5`**

改前：

```text
当前包含 **133 个 SVG** 和 **4 个 PNG**。逐项将 SVG 的 `d` 路径与 Android drawable XML 的 `android:pathData` 归一化（忽略空白、逗号）比较，**50 个**存在精确匹配；
```

改后：

```text
当前包含 **140 个 SVG** 和 **5 个 PNG**。逐项将 SVG 的 `d` 路径与 Android drawable XML 的 `android:pathData` 归一化（忽略空白、逗号）比较，**51 个**存在精确匹配；
```

（`:5` 的后半句「精确匹配只能证明…」到段末一字不动。）

**（4）`docs/KNOWN-ISSUES.md:1557`**（同一页的下一行，写的是本地自己的数，也是旧的）

改前：

```text
- 本地 `components/AppGlyph.ets` 的 `AppGlyphName` union 有 **82 个**名字，81 个 `this.name ===` 分支；`resources/base/media/` 下 146 个文件，其中 140 个 svg（`app_` 前缀 57、`reader_` 前缀 38）。
```

改后：

```text
- 本地 `components/AppGlyph.ets` 的 `AppGlyphName` union 有 **84 个**名字，83 个 `this.name ===` 分支；`resources/base/media/` 下 146 个文件，其中 140 个 svg（`app_` 前缀 57、`reader_` 前缀 38）。
```

（后面「146 个文件 / 140 个 svg / `app_` 57 / `reader_` 38」本轮实测对得上：140 svg + 5 png + 1 json = 146；`ls *.svg | grep -c '^app_'` = 57、`'^reader_'` = 38。只有 82/81 这两个数是旧的。）

### 1.3 台账补行：7 个 svg + 1 个 png

`docs/RESOURCE-LICENSES.md` 的表在 `:11`–`:143`，共 133 行，缺的就是下面 7 个。**它们必须按文件名字母序插进正确位置**，不是追加到表尾。

下面「Android 路径匹配」列是我这一轮按同一个归一化办法算出来的，**你重跑一遍核对**（脚本见 1.4）；「来源/许可状态」列有个别条目只能写推定，写法见每行括号里的说明。

| 文件 | 来源/许可状态 | Android 路径匹配 |
| --- | --- | --- |
| `app_bookmark_badge.svg` | 创建于 `26b7e82`（2026-10-29，阅读页书签角标）；未能精确匹配 Android pathData，图形为 1:2 竖条；来源需复核（若确为本地绘制，按本仓库 GPL-3.0 处理） | — |
| `app_brightness_medium.svg` | 创建于 `8b54f10`（2026-11-16，外观预览卡）；图形名与 Material Icons `brightness_medium` 一致，按 Apache-2.0 推定，**未做路径核验** | — |
| `app_icon_background.svg` | 创建于 `dab51f0`（2026-11-16，分层启动图标背景）；与 `app_icon_foreground.svg` 同批引入，未能精确匹配 Android pathData | — |
| `app_icon_foreground.svg` | 创建于 `dab51f0`（2026-11-16，分层启动图标前景）；与 Android GPL-3.0 drawable 路径精确匹配 | app/src/main/res/drawable/ic_launcher_foreground.xml |
| `app_lock.svg` | 创建于 `9c2562a`（2026-11-12，私密书籍锁标记）；图形名与 Material Icons `lock` 一致，按 Apache-2.0 推定，**未做路径核验** | — |
| `app_shuffle.svg` | 创建于 `32a055f`（2026-11-16，详情页动作卡）；图形名与 Material Icons `shuffle` 一致，按 Apache-2.0 推定，**未做路径核验** | — |
| `reader_brightness.svg` | 创建于 `02204c1`（2026-10-31，阅读亮度）；未能精确匹配 Android pathData；来源需复核（若确为本地绘制，按本仓库 GPL-3.0 处理） | — |

`docs/RESOURCE-LICENSES.md:151` 的 PNG 段改前：

```text
4 个 `file_picker_*.png` 来自上游 Android `FilePickerIcon.java` 的 FILE/FOLDER/UPDIR/ARROW 字节数组，保留 GPL-3.0 上游来源。
```

改后：

```text
5 个 PNG 里 4 个 `file_picker_*.png` 来自上游 Android `FilePickerIcon.java` 的 FILE/FOLDER/UPDIR/ARROW 字节数组，保留 GPL-3.0 上游来源；第 5 个 `transparent_pixel.png` 是 1×1 全透明占位图（68 字节，PNG 头宽高均为 1），创建于 `a9f8b75`（2026-11-01，深色模式容器设置批次），无第三方来源。
```

### 1.4 补行用的核对脚本（照抄，跑完贴输出）

```python
import os, re
LOC = 'N:/HarmonyProjects/legado-with-md3-harmonyos'
UP = 'N:/HarmonyProjects/legado-with-MD3'
def norm(p):
    return re.sub(r'[\s,]+', '', p)
idx = {}
for d, _, fs in os.walk(UP + '/app/src/main/res'):
    for f in fs:
        if f.endswith('.xml'):
            t = open(os.path.join(d, f), encoding='utf-8', errors='replace').read()
            for pd in re.findall(r'android:pathData="([^"]+)"', t):
                idx.setdefault(norm(pd), f)
svgdir = LOC + '/entry/src/main/resources/base/media'
svgs = sorted(f for f in os.listdir(svgdir) if f.endswith('.svg'))
exact = 0
for f in svgs:
    t = open(os.path.join(svgdir, f), encoding='utf-8', errors='replace').read()
    ds = [norm(x) for x in re.findall(r'\sd="([^"]+)"', t)]
    if any(d in idx for d in ds):
        exact += 1
print('svg:', len(svgs), 'exact:', exact)
```

期望输出 `svg: 140 exact: 51`。

### 1.5 本批验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -c '1,043' docs/FEATURES.md docs/KNOWN-ISSUES.md    # 两个文件都是 0
grep -c '226 个 xml' docs/KNOWN-ISSUES.md               # 0
grep -c '133 个 SVG' docs/RESOURCE-LICENSES.md          # 0（只查这一份；docs/history/ 下的历史记录保留旧数）
grep -n '82 个' docs/FEATURES.md docs/KNOWN-ISSUES.md    # 无输出
grep -c '263 种' docs/FEATURES.md docs/KNOWN-ISSUES.md   # 各 1，共两行
python scripts/md-check.py docs/FEATURES.md docs/KNOWN-ISSUES.md docs/RESOURCE-LICENSES.md
```

**为什么 `133 个 SVG` 只查 `docs/RESOURCE-LICENSES.md`**：`docs/history/release-records/RESOURCE-LICENSES.md:3`/`:7`/`:161`/`:165` 四处写着「133 个 SVG」，那是 2026-10-23 那次审计的历史记录，**记录的是当时的状态，改它就是篡改历史**。同理 `docs/PARITY-RULES.md:78` 的「82 个『已排除』小节」与图标无关，不许动。

**为什么 `263 种` 期望是 2 行**：替换后的正文里各留了一句自引用「原记录的『263 种』未查到复现口径」（`docs/FEATURES.md`、`docs/KNOWN-ISSUES.md` 各一句），除此之外不该再有。

`md-check.py` 必须 `0 FAIL`。它会报「标题前缺空行」「换行符混用」这类问题——**本批只改行内文字，不许整份重写文档**，`docs/KNOWN-ISSUES.md` 与 `docs/VALIDATION.md` 是并发会话的常用落点，整份重写会把别人的改动抹掉。

**这一批不需要连设备，也不需要构建。**

---

## 八、批 2：42 个 icon-only 可点控件补无障碍文案

### 2.1 为什么是 42 个，怎么数出来的

「icon-only 可点控件」在这个仓库里的定义是：**一个带 `.onClick(` 的容器，块内没有任何 `Text(`，只有图标**（`Image($r('app.media.*'))` 或 `AppGlyph(...)`）。这类控件对读屏使用者等于空气——屏幕上它只有一个图形，读屏念不出东西。

这个数字不是估的：本轮用下面的脚本扫了 `entry/src/main/ets` 下全部 `.ets`，得 **47 个**，其中 **5 个已有 `accessibilityText`**，剩 **42 个**。

**这个 47 是下界，不是上界。** 脚本靠「从 `.onClick(` 行往前找容器闭合 `}`，再花括号回配对」定位容器，能覆盖 `Row/Column/Stack/Button/Image` 这几种常见写法；下面这几种它抓不到，需要你人工补：

- 控件体被抽成 `@Builder` 方法/自定义 struct，`.onClick` 挂在调用点那一行（块外）。
- `.onClick` 与容器写在同一个表达式里但块内只有 `if/else` 分支、图标在每个分支里（脚本会看到 `Image(` 而 `Text(` 不存在——这个**能**抓到；反过来块内有 `if` 包着的 `Text(` 会被误判成有文字，属于漏报）。
- `Text` 被条件隐藏（`if (this.showLabel)`）的控件。

**报告里必须写清你用了什么办法找漏**，不能只说「扫了 47 个」。

### 2.2 扫描脚本（新建 `scripts/icon-a11y-scan.py`）

```python
#!/usr/bin/env python3
# 扫 icon-only 可点控件与其无障碍文案覆盖情况。
# 用法：python scripts/icon-a11y-scan.py [--repo <仓库根>] [--json]
# 退出码：0 = 全部（或剩余未覆盖数为 0）；1 = 仍有未覆盖；2 = 参数/路径错误。
import argparse
import json
import os
import re
import sys

def find_container_start(lines, close_idx):
    #  从含右花括号的 close_idx 行向前走，累加 { } 直到归零
    depth = 0
    for k in range(close_idx, -1, -1):
        for ch in reversed(lines[k]):
            if ch == '}':
                depth += 1
            elif ch == '{':
                depth -= 1
                if depth == 0:
                    return k
    return -1

def skip_modifier_lines(lines, i):
    #  从 .onClick 行向前跳过纯修饰行与空行，找到容器闭合行
    k = i
    while k >= 0:
        st = lines[k].strip()
        if st.startswith('.') or len(st) == 0 or st.startswith(')'):
            k -= 1
            continue
        break
    return k

def scan_file(path):
    lines = open(path, encoding='utf-8', errors='replace').read().split(chr(10))
    out = []
    for i, line in enumerate(lines):
        if '.onClick(' not in line:
            continue
        k = skip_modifier_lines(lines, i)
        if k < 0:
            continue
        tail = lines[k].strip()
        if not (tail.endswith('}') or tail.endswith('})')):
            continue
        start = find_container_start(lines, k)
        if start < 0:
            continue
        body = chr(10).join(lines[start:k + 1])
        has_icon = ('app.media' in body) or ('AppGlyph(' in body)
        has_text = re.search(r'(?<![A-Za-z])Text\s*\(', body) is not None
        if (not has_icon) or has_text:
            continue
        chain = chr(10).join(lines[k + 1:i + 3])
        out.append({
            'line': i + 1,
            'a11y': 'accessibilityText' in chain,
            'snippet': line.strip()[:80],
        })
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--repo', default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument('--json', action='store_true')
    args = ap.parse_args()
    root = os.path.join(args.repo, 'entry', 'src', 'main', 'ets')
    if not os.path.isdir(root):
        print('找不到目录：' + root, file=sys.stderr)
        return 2
    rows = []
    for d, _, fs in os.walk(root):
        for f in sorted(fs):
            if not f.endswith('.ets'):
                continue
            p = os.path.join(d, f)
            rel = os.path.relpath(p, root).replace(chr(92), '/')
            for r in scan_file(p):
                rows.append({'file': rel, 'line': r['line'], 'a11y': r['a11y'], 'snippet': r['snippet']})
    rows.sort(key=lambda r: (r['file'], r['line']))
    if args.json:
        print(json.dumps(rows, ensure_ascii=False, indent=1))
    else:
        for r in rows:
            flag = 'a11y' if r['a11y'] else 'MISS'
            print('%s  %s:%d  %s' % (flag, r['file'], r['line'], r['snippet']))
    total = len(rows)
    covered = sum(1 for r in rows if r['a11y'])
    print('# icon-only 可点控件 %d，其中有 accessibilityText %d，缺 %d' % (total, covered, total - covered))
    return 1 if covered < total else 0

if __name__ == '__main__':
    sys.exit(main())
```

写盘后先跑一次（**本批开工时**），期望最后一行是：

```text
# icon-only 可点控件 47，其中有 accessibilityText 5，缺 42
```

如果你跑出来 47 对不上（并发会话改了页面），以你的数为准并在报告里写「提示词写 47，实测 N」——但**「缺」的数必须由脚本给，不许手数**。

### 2.3 42 处清单（开工实测，按文件分组）

`MISS` = 缺无障碍文案，`a11y` = 已有（这 5 个不用动）。行号是写稿时的，**用脚本输出核对**。

| 文件 | 行号 | 现状 |
| --- | --- | --- |
| `components/ThemeSelectors.ets` | 187 | a11y |
| `components/TopBar.ets` | 360 | MISS |
| `pages/AppBackupSettingsPage.ets` | 299 | a11y |
| `pages/AppCoverSettingsPage.ets` | 606 | MISS |
| `pages/BookInfoEditPage.ets` | 214 | a11y |
| `pages/BookshelfManagePage.ets` | 940 | a11y |
| `pages/BookshelfManagePage.ets` | 944 | MISS |
| `pages/BookshelfManagePage.ets` | 957 | MISS |
| `pages/BookshelfPage.ets` | 1470 | MISS |
| `pages/BookshelfPage.ets` | 2501 | MISS |
| `pages/BookshelfPage.ets` | 2538 | MISS |
| `pages/CatalogPage.ets` | 803 | MISS |
| `pages/CatalogPage.ets` | 848 | MISS |
| `pages/CatalogPage.ets` | 861 | MISS |
| `pages/CatalogPage.ets` | 1058 | MISS |
| `pages/CatalogPage.ets` | 1065 | MISS |
| `pages/LocalBookImportPage.ets` | 151 | MISS |
| `pages/ProfileSubPages.ets` | 727 | MISS |
| `pages/ProfileSubPages.ets` | 2122 | MISS |
| `pages/ProfileSubPages.ets` | 2131 | MISS |
| `pages/ProfileSubPages.ets` | 2633 | MISS |
| `pages/ProfileSubPages.ets` | 2636 | MISS |
| `pages/ProfileSubPages.ets` | 2770 | MISS |
| `pages/ProfileSubPages.ets` | 2775 | MISS |
| `pages/ProfileSubPages.ets` | 4358 | MISS |
| `pages/ProfileSubPages.ets` | 4917 | MISS |
| `pages/ProfileSubPages.ets` | 4931 | MISS |
| `pages/ProfileSubPages.ets` | 6766 | MISS |
| `pages/ProfileSubPages.ets` | 6768 | MISS |
| `pages/ProfileSubPages.ets` | 6862 | MISS |
| `pages/ProfileSubPages.ets` | 6864 | MISS |
| `pages/ReaderAloudSettingsPage.ets` | 257 | MISS |
| `pages/ReaderPage.ets` | 5907 | MISS |
| `pages/ReaderPage.ets` | 8684 | MISS |
| `pages/ReaderPage.ets` | 8694 | MISS |
| `pages/ReaderPage.ets` | 8765 | MISS |
| `pages/ReaderPage.ets` | 9336 | MISS |
| `pages/ReaderSearchPage.ets` | 486 | MISS |
| `pages/ReaderSearchPage.ets` | 587 | MISS |
| `pages/ReaderSettingsPage.ets` | 932 | MISS |
| `pages/ReaderSettingsPage.ets` | 987 | MISS |
| `pages/ReaderSettingsPage.ets` | 989 | MISS |
| `pages/ThemeSettingsPage.ets` | 527 | MISS |
| `pages/ThemeSettingsPage.ets` | 574 | a11y |
| `pages/TxtTocRulePreviewPage.ets` | 181 | MISS |
| `pages/TxtTocRulePreviewPage.ets` | 188 | MISS |
| `pages/TxtTocRulePreviewPage.ets` | 191 | MISS |

按文件聚合（方便分批提交）：`ProfileSubPages.ets` 14 处、`CatalogPage.ets` 5 处、`ReaderPage.ets` 5 处、`TxtTocRulePreviewPage.ets` 3 处、`BookshelfPage.ets` 3 处、`ReaderSearchPage.ets` 2 处、`ReaderSettingsPage.ets` 3 处、`BookshelfManagePage.ets` 2 处、`ThemeSettingsPage.ets` 1 处、`TopBar.ets` 1 处、`AppCoverSettingsPage.ets` 1 处、`LocalBookImportPage.ets` 1 处、`ReaderAloudSettingsPage.ets` 1 处。

### 2.4 每一处要做的五个动作

以 `pages/CatalogPage.ets:803` 为例：

1. **看清这个控件是干什么的**：读它块内的图标与周围的 `if` 条件，以及点击后调用的方法名（`.onClick(() => { this.xxx() })`）。方法名对不上语义时，往上看它所在的容器与页面标题。
2. **在上游找同一个控件**：上游对应页面在 `app/src/main/java/io/legado/app/ui/...`（目录按页面名找，例如本地 `CatalogPage` 对应上游 `ui/book/read/CatalogScreen.kt` 之类，**确切文件要你自己 `grep -rn` 找，不许照抄这里**）。
3. **取上游的 `contentDescription`**：三种形态都要认——`Icon(imageVector = X, contentDescription = stringResource(R.string.yyy))`、`AppIcon(X, stringResource(R.string.yyy))`、`IconButton(...) { Icon(X, stringResource(R.string.yyy)) }`。拿到 `R.string.yyy` 后去 `app/src/main/res/values/strings.xml` 取中文原文。
4. **写进本地**：在容器的修饰链**末尾**加一行 `.accessibilityText('<中文原文>')`。位置照已有的 5 个范例学（`pages/BookshelfManagePage.ets:941` 的 `搜索`、`pages/ThemeSettingsPage.ets:573` 的 `清除`）。**只加这一个修饰**，不动宽高、颜色、`onClick` 里的逻辑。
5. **上游为 null 就记下来不加**：报告表里写「上游 `contentDescription = null`，不加」，并在该表行给出上游 `文件:行号`。

**数量核对**：42 处里，最终加了的 + 上游为 null 的 = 42。对不上就是漏了。

### 2.5 本批验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
python scripts/icon-a11y-scan.py --repo . | tail -1
grep -rn 'accessibilityText(' entry/src/main/ets --include=*.ets | wc -l
python -m py_compile scripts/icon-a11y-scan.py
```

第二行的期望值 = `18 + 实际加上的处数`（18 是本批开工时全仓的既有处数）。把这两个数写进报告，**不许只写「已全部补齐」**。

构建（必跑，`accessibilityText` 拼错会编译不过）：

```bash
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
node C:/Users/<你的用户名>/.hvigor/project_caches/*/workspace/node_modules/@ohos/hvigor/bin/hvigor.js \
  --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

（`project_caches` 下那串 hash 目录因人而异，用 `ls` 找。这条命令在别的会话里实测可跑通；`hvigorw.bat` 与 Git Bash 直连都起不来，别试。）

**上机验证不是本批的验收条件**：`uitest dumpLayout` 对图标按钮不暴露 `text`/`description`（`docs/VALIDATION.md:899` 记过这条实测），读屏效果在模拟器上也没法脚本化断言。所以验收就是「脚本覆盖数 + 构建通过」，报告里不要编「已上机确认读屏正确」。

**这一批不要连设备。**

---

## 九、批 3：4 个零引用资源的去留判定（逐个判，不许一刀切）

### 3.1 起点事实（本轮实测）

`entry/src/main/resources/base/media` 下有 4 个 svg 在 `entry/src/main/ets` 里**一次都没被引用**，4 个全部创建于同一个提交 `f8fc911`（2026-10-24，`Prepare HarmonyOS development preview release`）——也就是最初铺资源时一起放进来、后来没有任何控件用上：

| 资源 | 创建提交 | 本地引用 | 上游有什么 |
| --- | --- | --- | --- |
| `app_label.svg` | `f8fc911` | 0 | 待你 `grep` 定论 |
| `app_sort.svg` | `f8fc911` | 0 | `Icons.*.Sort` 精确匹配 0 命中；但上游 `res/drawable/` 有 `ic_sort.xml`、`ic_baseline_sort_24.xml` |
| `menu_bookmarks.svg` | `f8fc911` | 0 | `Icons.Default.Bookmarks` 4 处（`ui/book/manage/BookshelfManageScreen.kt:409`/`:700`、`ui/main/bookshelf/BookshelfScreen.kt:642`/`:753`） |
| `menu_save.svg` | `f8fc911` | 0 | `Icons.*.Save` 28 处（例：`ui/book/info/edit/BookInfoEditScreen.kt:109`） |

「上游有什么」这一列只说明**上游存在这个图形或其使用点**，**不等于本地一定得有这个资源**：要判的是「上游那个使用点在本地有没有对应控件」。这是本批全部工作量所在。

### 3.2 三条判定规则（先判，后动手；判错比不动更坏）

**规则 A —— 上游零使用点 + 本地零引用 → 删除资源。**

判据必须同时成立：①上游 `grep -rn 'R.drawable.ic_sort' app/src/main/java` 0 命中、`grep -rn 'Icons\..*\.Sort' app/src/main/java` 0 命中；②本地 `grep -rn 'app_sort' entry/src` 0 命中（**要连 `module.json5`、`layered_image.json` 这些配置文件一起搜**，只在 `.ets` 里搜不算）。

**规则 B —— 上游有使用点 + 本地存在承载它的控件，但那个控件现在用的是另一个图标 → 改引这个资源。**

例：若本地「书架管理」页书签入口现在用的是 `AppGlyph('app_bookmark')`，而上游该处是 `Icons.Default.Bookmarks`，则改成该资源对应的图标。**只改图标，不改控件形态、不改点击逻辑。**

**规则 C —— 上游有使用点 + 本地该控件不存在，或存在但它是纯文字按钮 → 不动代码，记缺口。**

写进 `docs/KNOWN-ISSUES.md` 图标段落，格式：`上游 <文件:行号> 用 <图标名>；本地无对应控件/本地为纯文字按钮，资源已备（<资源名>）但未接。` 资源**保留不删**（要接的时候就在）。

**三条规则都不许跨**：不是「零引用就删」，也不是「上游有就接」。判定结果写进报告表：资源 / 规则 / 判据命令与输出 / 动作。

### 3.3 删除时的连带动作（走规则 A 才做）

1. `git rm entry/src/main/resources/base/media/app_sort.svg`。
2. 在 `docs/RESOURCE-LICENSES.md` 的表里删掉对应那一行（这 4 个都在表内，表是 133 行的那个）。
3. 重跑台账核对脚本（1.4 节）：期望 `svg: 139 exact: 51`（或你删了几个就减几个）。**`exact` 不变**——被删的都是「未精确匹配」的那一类；若 `exact` 掉了，说明你删错了一个有精确匹配的资源，回退。

### 3.4 本批验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git status --short -- entry/src/main/resources/base/media docs/RESOURCE-LICENSES.md
# 全仓（.ets 与配置文件）不该再有这些文件名
git grep -n 'app_sort\|app_label\|menu_bookmarks\|menu_save' -- entry/src || echo 'entry/src 全部 0 命中'
```

第一条：只该出现你这一轮动过的资源文件与台账文件。

第二条：**走规则 C 保留的资源，文件名还会留在台账里**，所以它的 0 命中判据只作用于 `entry/src`（代码与配置不许引用）；**走规则 A 删掉的资源**，还要额外在 `docs` 里 0 命中（台账行已删）：

```bash
git grep -n 'app_sort' -- docs || echo 'docs 0 命中'
```

（把 `app_sort` 换成你实际删掉的那个名字，删了几个跑几条。）

第三条：判据里「删了几个」与 `git status` 里 `D` 的个数必须对上；对不上就是你删了没登记、或登记了没删。

**这一批不需要连设备。**

---

## 十、批 4：把 `AppGlyph` 的兜底结构收口

### 4.1 现状

`entry/src/main/ets/components/AppGlyph.ets` 195 行：`AppGlyphName` 联合类型 84 个成员，`this.name ===` 分支 83 个，`web` 没有分支，落到末尾的 `else`（`:191`–`:193`），渲染 `app_web`。

这个结构的真实风险不是「多一个 else」，而是**新增成员时会静默继承 `app_web`**：谁往联合类型里加一个名字、忘了加分支，屏幕上就多一个网页图标，编译不报错、类型检查不报错。

### 4.2 两处改动

**（1）给 `web` 补显式分支**（在 `:191` 的 `else {` 之前插入）：

```text
    } else if (this.name === 'web') {
      // 上游 `Icons.Default.Web`：书源/订阅页的「网页」入口。
      Image($r('app.media.app_web')).width(this.glyphSize).height(this.glyphSize).fillColor(this.tint)
    } else {
      // 兜底：联合类型新增成员却忘了写分支时会落到这里。
      // 渲染成网页图标而不是空白，便于在界面上看见；覆盖度由 scripts/icon-glyph-coverage.py 守。
      Image($r('app.media.app_web')).width(this.glyphSize).height(this.glyphSize).fillColor(this.tint)
    }
```

（上游 `Icons.Default.Web` 的确切使用处**你自己 `grep` 核实**；核不到就把那条注释改成「与 `web` 成员同名，上游使用处未查到」，不许写一个查不到的上游出处。）

**（2）新建覆盖度脚本 `scripts/icon-glyph-coverage.py`**：

```python
#!/usr/bin/env python3
# 核对 AppGlyph 联合类型成员与 this.name === 分支是否一一对应。
# 用法：python scripts/icon-glyph-coverage.py [--repo <仓库根>]
# 退出码：0 = 一一对应；1 = 有成员缺分支或有分支不在类型里；2 = 找不到文件。
import argparse
import os
import re
import sys

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--repo', default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    args = ap.parse_args()
    p = os.path.join(args.repo, 'entry', 'src', 'main', 'ets', 'components', 'AppGlyph.ets')
    if not os.path.isfile(p):
        print('找不到 ' + p, file=sys.stderr)
        return 2
    s = open(p, encoding='utf-8').read()
    m = re.search(r'export type AppGlyphName\s*=([^;]+);', s)
    if not m:
        print('没解析到 AppGlyphName 类型', file=sys.stderr)
        return 2
    members = set(re.findall(r"'([A-Za-z_][A-Za-z0-9_]*)'", m.group(1)))
    branches = set(re.findall(r"this\.name === '([A-Za-z_][A-Za-z0-9_]*)'", s))
    missing = sorted(members - branches)
    extra = sorted(branches - members)
    print('成员 %d，分支 %d，缺分支 %d，多余分支 %d，有 else 兜底 %s' % (
        len(members), len(branches), len(missing), len(extra), s.count('} else {')))
    for n in missing:
        print('  缺分支: ' + n)
    for n in extra:
        print('  多余分支: ' + n)
    return 1 if (missing or extra) else 0

if __name__ == '__main__':
    sys.exit(main())
```

**改完跑，期望**：`成员 84，分支 84，缺分支 0，多余分支 0，有 else 兜底 1`，退出码 0。

### 4.3 本批验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
python scripts/icon-glyph-coverage.py --repo .
python -m py_compile scripts/icon-glyph-coverage.py
grep -n "else if (this.name === 'web')" entry/src/main/ets/components/AppGlyph.ets
```

再加一条**语义不变**核对：批 4 只加了一个渲染分支，**不许改任何已有分支的资产名**。核对办法：

```bash
git diff -U0 -- entry/src/main/ets/components/AppGlyph.ets | grep '^-' | grep -v '^---'
```

期望：所有 `-` 行里，**只允许出现 `} else {` 这一行**（被替换成新的分支 + else）。出现任何带 `app_media.` 的删除行，就是改了已有映射，回退。

**这一批不需要连设备；但必须构建一次**（新增分支属代码改动），构建命令见 2.5 节。

---

## 十一、收尾验收（四批全做完再跑）

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos

# 1. 结构自检
python scripts/md-check.py docs/FEATURES.md docs/KNOWN-ISSUES.md docs/RESOURCE-LICENSES.md

# 2. 图标三个脚本
python scripts/icon-a11y-scan.py --repo . | tail -1
python scripts/icon-glyph-coverage.py --repo .
python -m py_compile scripts/icon-a11y-scan.py scripts/icon-glyph-coverage.py

# 3. 残留错数字（逐项分开查，口径写在注释里）
grep -c '1,043' docs/FEATURES.md docs/KNOWN-ISSUES.md        # 两个都 0
grep -c '226 个 xml' docs/KNOWN-ISSUES.md                   # 0
grep -c '133 个 SVG' docs/RESOURCE-LICENSES.md              # 0（docs/history/ 的历史记录不动）
grep -n '82 个' docs/FEATURES.md docs/KNOWN-ISSUES.md        # 无输出
grep -c '263 种' docs/FEATURES.md docs/KNOWN-ISSUES.md       # 各 1，共两行

# 4. 两仓只读校验
cd /n/HarmonyProjects/legado-with-MD3 && git status --short | wc -l   # 期望 0
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git status --short
```

上面五条里前四条期望 0 命中，第五条 `263 种` 期望 2 行（两句自引用）；`docs/history/`、`docs/PARITY-RULES.md:78` 属历史既有，不在检查范围。

第 4 条的最后一条 `git status --short`：只该出现**你这一轮改的**文件，加上你没碰的并发会话在途文件。**你改的文件必须能在里面逐个指认到你自己**。

构建：四批里只要动过 `.ets` 就必须跑一次 `assembleHap` 并贴结尾 `BUILD SUCCESSFUL`。只动文档时可以不跑，但报告里要写明「本批未动代码，未构建」。

---

## 十二、硬约束（八条，逐条都要能自证）

1. **每条断言带 `文件:行号`。** 报告里任何「某某处是这样」的句子，必须能指到具体行。
2. **写「本地没有 X」「X 零引用」「全仓 0 处」时，同一段必须带搜索根路径 + 完整命令 + 输出**（`scripts/evidence-lint.py` 第 6 节会检；除 `.ets` 外还要覆盖 `.json`/`.json5`，因为资源可以被配置文件引用）。
3. **数字必须自己跑。** 本提示词给的期望值不是权威；你跑出来不同就按第二节处理，并在报告里标注「提示词写 X，实测 Y」。
4. **不许把推定写成实测。** 「按 Material Icons 标准图形名推定 Apache-2.0」这种句子必须保留「推定」「未做路径核验」字样。
5. **只改点名文件。** 不改控件结构、尺寸、颜色、点击逻辑；`AppGlyph` 不动任何已有映射。
6. **上游仓只读。** 不 `git add`/`commit`/`checkout`/`stash` 上游仓，不重编上游。
7. **不连设备、不抢模拟器。** 真要上机（本任务不需要），先 `bash scripts/emu.sh who` 看锁，被别人占就等，不许 `claim` 抢。
8. **不替并发会话回滚。** 发现某个文件的内容比你开工时「退回去」了，先 `git log -1 -- <file>` 看是不是别人刚提交的，再决定；判不清就写进报告，不要动手。

---

## 十三、完成态（逐项勾，勾不上的写原因）

- [ ] 批 1：四处数字已替换；`grep -c '1,043'` 两份文档均 0；`133 个 SVG` 0；`82 个` 0
- [ ] 批 1：`RESOURCE-LICENSES.md` 台账补了 7 行 svg（按文件名字母序插入，不是追加表尾）+ 1 个 png 说明
- [ ] 批 1：台账核对脚本输出 `svg: 140 exact: 51`（若批 3 删了资源，则为 `N exact: 51`）
- [ ] 批 2：`scripts/icon-a11y-scan.py` 已建；开工实测 `47 / 5 / 42` 已贴
- [ ] 批 2：42 处 = 已加 a11y 的 N 处 + 上游为 null 的 M 处（N + M = 42，两个数都贴）
- [ ] 批 2：`grep -rn 'accessibilityText(' ... | wc -l` 的新值已贴（= 18 + N）
- [ ] 批 3：4 个资源逐个判定，每个都有规则（A/B/C）+ 命令输出
- [ ] 批 3：若走规则 A，`svg` 总数与台账行数同步减少，`exact` 不变
- [ ] 批 4：`icon-glyph-coverage.py` 输出 `84 / 84 / 0 / 0 / 1`，退出码 0
- [ ] 批 4：`git diff` 里没有删掉任何带 `app_media.` 的行
- [ ] 收尾：`assembleHap` 结尾 `BUILD SUCCESSFUL` 原文已贴（或「本批未动代码」已写明）
- [ ] 收尾：十一节第 3 条那五条残留检查全部达到期望值（`1,043` / `226 个 xml` / `133 个 SVG` / `82 个` 均为 0，`263 种` 为两行自引用）
- [ ] 收尾：上游仓 `git status --short | wc -l` = 0
- [ ] 报告 `tmp/icon-impl-report.md` 四块齐全，且没有任何「已完成」「已验证」是没有命令支撑的

---

## 十四、如果卡住

| 卡在哪 | 怎么办 |
| --- | --- |
| 上游找不到对应控件 | 先把本地控件的 `.onClick` 调用的方法名、所在页面标题、块内图标名三个线索记下来，在 `app/src/main/java/io/legado/app/ui/` 下按页面名 `grep -rn`；三轮找不到就记「未查到上游对应控件」并给命令 |
| 上游找到了但 `contentDescription` 是 null | 按 2.4 第 5 条处理：不加，记下来。这是正确答案，不是漏做 |
| 构建报 ArkTS 错 | 只可能是 `accessibilityText` 的参数类型（要 string）或新增分支的语法；把编译错误原文贴进报告，别改别的文件去绕 |
| 两个脚本的期望值对不上 | 先跑 `git log -1 --format='%h %s' -- <文件>` 看文件是不是被并发会话改了；被改了就按新内容重算，并在报告里写清差异 |
| 台账 `exact` 数变了（140→N 时 exact 掉了） | 说明删错了资源，`git checkout -- <文件>` 回退，重新判 |

数不出来的时候不要估。**别人看的是你写下的行号与命令输出，不是你的判断。**
