# 【取证任务】阅读器（TXT 阅读 + 阅读配置）材料清单

你是**取证方**。只报材料，不下结论。

## 性质（先读这段，再看下面）

- 你可以写：文件路径、行数、`grep` 命令与命中结果、函数签名、字段名与类型、默认值、注释原文、建表语句原文、界面组件清单、样本文件里的值。
- 你**不许写**：`已接`、`未接`、`不适用`、`已完成`、`已对齐`、`对齐上游`、`部分接`、`基本一致`、`应该`、`大概`、`建议这样改`。
- 你**不判**哪边更好、该不该做、哪个是 bug、哪一行算不算缺口。发现两边不一致，**把两边原文并列摆出来**即可。
- 查不到的写「**未查到**」，并写清你用哪条命令查的。不要猜、不要补。
- 你**不改仓库任何文件**（`docs/` 与 `entry/` 都不许动），**不** `git add` / `commit` / `push`。
- 你唯一允许写的文件是 `N:\HarmonyProjects\tmp\reader-evidence.md`。

## 起点

两个仓库，都先记基线：

```bash
cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -1 && git status --short
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -1 && git status --short
```

- 上游 `<上游根>` = `N:\HarmonyProjects\legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`。
- 本地 `<本地根>` = `N:\HarmonyProjects\legado-with-md3-harmonyos`，源码前缀 `entry/src/main/ets/`。
- 本地工作区预期只有别的会话的未提交项：` M docs/ARCHITECTURE.md`、` M docs/CODE-CONVENTIONS.md`、` M docs/INDEX.md`、`?? docs/COMPOSE-ARKUI-MAP.md`。**不要动它们、不要提交**。多出别的就照实记下来。
- 本任务**不需要设备**，不要装包、不要开模拟器。

## 你的产出

`N:\HarmonyProjects\tmp\reader-evidence.md`，按下面第 0–10 步分节。每节里每条材料都要带 `文件:行`（行号 1 起，含空行，用 `nl -ba` 或 `grep -n` 取）。
文件开头写一小段「口径」：两个仓库根、源码前缀、行号体系、Windows 大小写不敏感。

---

## 第 0 步：开工基线

把上面四条命令的输出原样贴进来（commit 全文 + status）。

## 第 1 步：两张表的盘面复算

本次涉及两张对照表：`docs/parity/TXT-READER.md` 与 `docs/parity/READER-CONFIG.md`。

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
PYTHONIOENCODING=utf-8 python scripts/parity-rows.py --file TXT-READER.md
PYTHONIOENCODING=utf-8 python scripts/parity-rows.py --file READER-CONFIG.md
PYTHONIOENCODING=utf-8 python scripts/parity-pipes.py
```

**注意**：`scripts/parity-rows.py` 的 `--file` 只接**裸文件名**（相对 `docs/parity/`），传全路径会拼错。

要报的材料：

1. 两条命令的最后一行输出原文。
2. **两张表的列数不一样**，自己数一遍并写出结论：`TXT-READER.md` 数据行按 `|` 切出来是 **10 个 cell**（含首尾空串），索引 c[1]=上游能力、c[2]=上游位置、c[3]=本地位置、c[4]=状态、c[5]=差异说明、c[6]=验收方式、c[7]=备注、c[8]=ZIP 类别；`READER-CONFIG.md` 是 **9 个 cell**（没有 ZIP 类别列）。
3. 按 `## ` 一级小节分块统计行数与三值分布，做成表：块名 / 行数 / 分档。

**已知（复跑核对，与你实测不一致就以你的为准，并把差在哪写清）**：HEAD `b86a25e` 实跑 `TXT-READER.md` **242 行 = 已接 213 / 未接 21 / 不适用 8**；`READER-CONFIG.md` **189 行 = 已接 176 / 未接 11 / 不适用 2**。两表合计 431 行。

**表格里有转义竖线 `\|`**，直接 `line.split('|')` 会切错列。用下面这个切列函数（逐字符扫描）：

```python
BS = chr(92); PIPE = '|'
def cells(line):
    out=[]; cur=[]; i=0; n=len(line)
    while i<n:
        ch=line[i]
        if ch==BS and i+1<n and line[i+1]==PIPE:
            cur.append(PIPE); i+=2; continue
        if ch==PIPE:
            out.append(''.join(cur)); cur=[]; i+=1; continue
        cur.append(ch); i+=1
    out.append(''.join(cur)); return out
```

再提醒一次输出编码：用 `PYTHONIOENCODING=utf-8`，**并且在 python 里用 `io.open(path,'w',encoding='utf-8').write(...)` 直接写文件**。本机 GBK 终端会把中文 print 成 0 字节文件而 `exit 0`，不要靠 shell 重定向。

## 第 2 步：覆盖证明的分母复核

`docs/parity/TXT-READER.md:492` 声称：覆盖证明的分母是「6 个目录 + `model/ReadBook.kt` 实测得 **217** 个文件，未分配数 = 0」。

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
for d in feature/reader ui/book/read ui/book/toc help/book help/storage model/localBook; do
  printf '%-20s %s\n' "$d" "$(find $d -name '*.kt' | wc -l)";
done
echo '--- 含 model/ReadBook.kt ---'
find feature/reader ui/book/read ui/book/toc help/book help/storage model/localBook -name '*.kt' | wc -l
ls -1 model/ReadBook.kt
```

要报的材料：

1. 六行分目录计数 + 合计。
2. `model/ReadBook.kt` 的行数。
3. 「六个目录合计 + 1」是否等于 217；**不等就把差额从哪来查清楚**（是不是某个目录下还有子目录没被 `find` 覆盖、是不是有文件被删）。
4. 把第 1 步拿到的全部 `.kt` 文件名排成一张表（目录 / 文件名 / 行数），按行数降序。
5. 与 `TXT-READER.md:501`–`:813` 覆盖证明里出现过的文件名做**差集**，列出「在目录里但覆盖证明没提」的文件。

**已知（复跑核对）**：本轮实跑六目录合计 **216**，逐目录为 `feature/reader` 68（含 `core/`、`legacy/`、`platform/` 子目录）、`ui/book/read` 114（**已含 `sheet/` 子目录的 46 个**，`find` 默认递归）、`ui/book/toc` 10、`help/book` 7、`help/storage` 8、`model/localBook` 9。加 `model/ReadBook.kt` 单文件 = **217**，与文档 `:492` 的 217 一致。

另有一处易混：文档 `:51` 那一行是「| **合计** | **217** | **66551** |」——两列分别是**文件数**与**行数**，别把 66551 当文件数。要你核实的是：把这 217 个文件逐个 `wc -l` 求和，是否等于 66551。

## 第 3 步：本地位置锚点的可解析性（本次重点之一）

两张表的「本地位置」列里有大量 `文件:行` 锚点。**两类写法混用**：

- 带目录前缀：`entry/src/main/ets/data/BookRepository.ets:2168`
- 只写裸文件名：`ReaderPage.ets:630`、`ReaderPage.ets:4261`、`BookRepository.ets:1548`、`Index.ets:6769`、`ReaderSettingsPage.ets:3151`、`ReaderCanvasSurface.ets:1609`

裸文件名按相对路径解析会「文件不存在」。**先按 basename 建索引再解析**：

```python
import os
ROOT = r'N:/HarmonyProjects/legado-with-md3-harmonyos/'
idx = {}
for base in ('entry/src/main/ets/data','entry/src/main/ets/pages','entry/src/main/ets/reader',
             'entry/src/main/ets/model','entry/src/main/ets/components','entry/src/main/ets/lib',
             'entry/src/main/ets/entryability'):
    for f in os.listdir(ROOT + base):
        if f.endswith('.ets'): idx.setdefault(f, []).append(base + '/' + f)
```

要报的材料：

1. basename 索引里有没有同名冲突（同一个文件名出现在两个目录）。
2. 「文件不存在 / 行号越界」的锚点清单，每条写：表行号 / 能力名 / 锚点原文 / 失败原因。
3. **行号漂移表**：对每个能解析的锚点，把该行原文前 80 字贴出来。凡是「贴出来的内容和能力名明显不是一回事」的，按表行号排序列出来。

**已知（漂移的直接证据，逐条复跑核对）**：

- `TXT-READER.md:102 重新分段开关` 写 `ReaderPage.ets:630`；实测该行是 `// 上游用 suppressTap 吞掉它（ReaderCanvasSurface.kt:1035-1080），`。
- `TXT-READER.md:155 四页预取窗口` 写 `ReaderPage.ets:4261`，实测该行是 `const imageSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);`。
- `TXT-READER.md:232 正文三槽常驻` 写 `ReaderPage.ets:1531`；实测该行是 `this.autoPageRevealVp = context.px2vp(viewportPx * clamped);`（属自动翻页逐帧揭示）。
- `TXT-READER.md:233 分页器流式` 写 `ReaderPage.ets:1730`；`private rebuildReaderPages(forceProgressCommit: boolean = false,` 真正定义在 **`:2241`**。
- `TXT-READER.md:433 把手交叉自动交换起止` 写 `entry/src/main/ets/pages/ReaderPage.ets:4161`，实测该行是 `const imageSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);`。
- `TXT-READER.md:344 章节字数来自预存字段` 写 `entry/src/main/ets/data/BookRepository.ets:152`，实测该行是 `private static effectiveRuleIdsByChapter: Map<string, number[]> = new Map<string, number[]>();`。
- `TXT-READER.md:340 目录多选` 写 `entry/src/main/ets/pages/CatalogPage.ets:430`，实测该行是 `if (firstVisibleIndex < 0 || firstVisibleIndex >= chapters.length) {`；本周实测 `selectAllChapters()` 在 `pages/CatalogPage.ets:515`、`invertChapterSelection()` 在 `:524`，菜单两项在 `:553`/`:554`。
- `TXT-READER.md:156 图片缓存两种尺寸` 写 `ReaderCanvasSurface.ets:792`；实测 `private imageCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();` 在 **`:922`**，容量常量 `private static readonly IMAGE_CACHE_LIMIT: number = 32;` 在 **`:931`**，逐出判断在 `:976`。
- `TXT-READER.md:431 选区范围` 写 `ReaderCanvasSurface.ets:1119`，实测该行是 `private imageCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();`。
- `TXT-READER.md:431` 之外，`ReaderHighlightRuleSheet.ets:682` 实测是 `this.SectionTitle('命中排版')`（属对上的锚点）。
- **`READER-CONFIG.md` 已接 176 行的本地位置锚点共 255 条，按 basename 解析后没有一条文件缺失或行号越界，但内容大面积对不上**：`:72 屏幕方向` → `data/ReaderSettingsRepository.ets:184` 实际是 `nightPaperIndex: number;`；`:73 保持屏幕常亮` → `:185` 实际是 `/**`；`:116 页眉模式` → `:4` 实际是 `export interface ReaderInfoSettings {`；`:117 页脚模式` → `:5` 实际是 `headerMode: number;`；`:118 页眉分割线` → `:6` 实际是 `footerMode: number;`；`:120 页眉左槽内容` → `:8` 实际是 `showFooterLine: boolean;`。规律是**表的行号是旧版本量的、字段顺序已重排**。这一整类要你系统核完。

复算用的脚本名建议 `tmp/_reader_anchors.py`，输出 `tmp/_reader_anchors.txt`，不要往仓库里写。

## 第 4 步：本地阅读页与配置页的骨架

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
wc -l entry/src/main/ets/pages/ReaderPage.ets entry/src/main/ets/pages/ReaderSettingsPage.ets \
      entry/src/main/ets/pages/CatalogPage.ets entry/src/main/ets/pages/LocalReaderPaginator.ets \
      entry/src/main/ets/pages/ReaderHighlightRuleSheet.ets
wc -l entry/src/main/ets/reader/*.ets
wc -l entry/src/main/ets/data/ReaderSettingsRepository.ets entry/src/main/ets/data/BookRepository.ets
```

要报的材料（每项都要带 `文件:行`）：

1. 上面三条命令的输出原文。
2. `ReaderPage.ets` 的 `@State` 声明全表（行号 / 名 / 类型 / 初值），以及 `@Prop` 声明全表。**只要行号与声明文本**，不要解释。
3. `ReaderPage.ets` 里所有 `private` / `public` 方法签名（`grep -n '^  [a-zA-Z].*(' ` 之类），排成表：行号 / 签名。
4. `ReaderSettingsPage.ets` 的 `@State` 全表 + 所有 `showNotMigrated(` 调用点（行号 / 原文）。
5. `ReaderCanvasSurface.ets` 的 `export class` / `export interface` 全表（行号 / 名字），以及所有 `private static readonly` 常量（行号 / 名 / 值）。
6. `ReaderTextLayoutEngine.ets` 的导出接口与方法签名全表。

**已知**：`ReaderPage.ets` **7871 行**、`ReaderSettingsPage.ets` **3954 行**、`CatalogPage.ets` 967、`ReaderHighlightRuleSheet.ets` 877、`LocalReaderPaginator.ets` 775；`reader/` 7 个文件共 4807 行（`ReaderCanvasSurface.ets` 3275、`ReaderTextLayoutEngine.ets` 434、`ReaderPageCurl.ets` 390、`ReaderTextBackground.ets` 272、`ReaderPageIdentity.ets` 160、`ReaderBodyOnlyFilter.ets` 152、`ReaderCanvasStyleCodec.ets` 124）；`data/ReaderSettingsRepository.ets` **2085 行**、`data/BookRepository.ets` **2992 行**。

## 第 5 步：上游阅读器目录的规模与分层

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
for d in ui/book/read ui/book/read/sheet ui/book/toc feature/reader feature/reader/core feature/reader/legacy feature/reader/platform; do
  printf '%-28s %s files %s lines\n' "$d" "$(find $d -name '*.kt' | wc -l)" "$(find $d -name '*.kt' -exec cat {} + | wc -l)";
done
find ui/book/read ui/book/toc feature/reader -name '*.kt' | xargs wc -l | sort -rn | head -40
```

要报的材料：

1. 上面 7 行计数输出原文。
2. `ui/book/read` 顶层 `.kt` 的完整清单（文件名 / 行数），按行数降序。
3. `feature/reader/core/` 下每个子目录的文件清单（子目录 / 文件名 / 行数）。
4. `ui/book/read/sheet/` 完整清单（文件名 / 行数）。
5. `ui/book/toc/` 完整清单（文件名 / 行数）。

**已知（复跑核对）**：`ui/book/read` 顶层 **50 个 / 24400 行**；`feature/reader` **68 个 / 12918 行**；`ui/book/read/sheet/` **46 个 / 17545 行**；`ui/book/toc/` **10 个 / 4062 行**。逐文件最大的是 `ui/book/read/ReadBookController.kt` 3355、`ui/book/read/ReadBookViewModel.kt` 2749、`ui/book/read/ReadBookContract.kt` 2083、`feature/reader/ReaderCanvasSurface.kt` 3747、`ui/book/read/sheet/HighlightRuleEditSheet.kt` 1459、`ui/book/read/sheet/ReaderBookSheet.kt` 1433。

## 第 6 步：两张表「未接」的 32 行逐行取证

`TXT-READER.md` 未接 **21 行**、`READER-CONFIG.md` 未接 **11 行**，合计 **32 行**。这是本次取证的主体。

自己按第 1 步的切列函数把这两类行导出来（`状态` 列等于 `未接`），存成 `tmp/_reader_un.txt` 便于对照。

### 6.1 `TXT-READER.md` 的 21 行

表行号与能力名（**行号是表内行号，1 起**）：

| 表行号 | 块 | 能力名（截断） |
|---|---|---|
| `:78` | A1 打开与加载 | 目录解析流式读取（512000 字节/块），不整本进内存 |
| `:118` | A4 字数统计与大文件 | 正文 8MB 窗口缓存，不整本常驻 |
| `:119` | A4 字数统计与大文件 | 整本章节字数在切章时算一次并落库（`BookChapter.wordCount`） |
| `:156` | B3 预取与缓存 | 图片缓存：两种尺寸各缓存一份 |
| `:158` | B3 预取与缓存 | 滚动模式整页 PixelMap 缓存（容量 8 的 LRU） |
| `:176` | B4 绘制与转场 | 折页角点选择 |
| `:232` | B8 跨章换页与页窗口拼接 | 正文三槽常驻 |
| `:233` | B8 跨章换页与页窗口拼接 | 分页器一次只排一章，页成型即经 `onPage` 流式流出 |
| `:239` | B8 跨章换页与页窗口拼接 | 章末页额外留 20dp 空档 |
| `:240` | B8 跨章换页与页窗口拼接 | 增量发布策略 |
| `:264` | B9 标题块在排版流里 | 标题与正文共用同一个折行器 |
| `:290` | C2 顶栏 | 标题胶囊右端书源圆点 |
| `:294` | C2 顶栏 | 顶栏长按二级菜单（长按换源 / 长按刷新） |
| `:338` | C5 目录页 | 章节右侧状态图标 |
| `:341` | C5 目录页 | 目录多选里的「下载选中 / 删除角色分配 / 删除朗读音频」 |
| `:347` | C5 目录页 | 反序在数据源层一次反转 |
| `:348` | C5 目录页 | 目录多选批量：从最后起选 |
| `:376` | C7 二级面板 | 高亮规则编辑：命中排版、应用排版 chip、字体替换、九宫格切图编辑器 |
| `:401` | D1 点击分区 | 每格 14/15 种动作可选 |
| `:431` | D4 长按选词与选区 | 选区范围：滚动模式跨 current + next + nextPlus |
| `:475` | D7 目录跳转 | 目录跳转加载态 |

每一行要报的材料：

1. **本地位置列的锚点原文**，以及该锚点现在实际指向的那一行原文前 80 字（解析不出来就写「锚点失效」）。
2. 该行**差异说明列**里提到的每一个本地文件与符号，逐个 `grep` 一遍，报命中行号与原文。
3. 该行**上游位置列**里的 `.kt:行` 锚点，把上游那一行原文前 80 字贴出来。
4. 如果这一行是「本地无落点」，用 `grep -rn` 证明：给出你搜的**关键词**、搜索根目录、命中数（0 也必须报，写「0 命中」）。

### 6.2 `READER-CONFIG.md` 的 11 行

| 表行号 | 块 | 能力名 |
|---|---|---|
| `:89` | A 阅读界面基础 | 优化正文渲染 |
| `:91` | A 阅读界面基础 | 朗读悬浮窗分离提醒 |
| `:92` | A 阅读界面基础 | 自动切换书源 |
| `:93` | A 阅读界面基础 | 换源结果应用于全部书籍 |
| `:96` | A 阅读界面基础 | 使用新版目录 |
| `:102` | A 阅读界面基础 | 主题网格列数 |
| `:103` | A 阅读界面基础 | 向后预下载章节数 |
| `:104` | A 阅读界面基础 | 向前预下载章节数 |
| `:105` | A 阅读界面基础 | 在浏览器打开 |
| `:195` | C 正文排版 | 字体文件夹 |
| `:216` | D 翻页与手势交互 | 朗读时允许音量键翻页 |

每一行要报的材料：

1. 本地位置列锚点现在指向的实际行原文。
2. 差异说明里点名的上游配置键，在**本地**全仓 `grep -rn` 的命中数（0 就写 0 命中，并给出命令）。
3. 差异说明里点名的**上游**配置键，在上游仓库的**声明处**与**默认值**（`grep -rn 'val xxx' ` 之类），带 `文件:行` 与原文。

**已知（复跑核对，不符以你的为准）**：

- 六行「空壳」的 `showNotMigrated(` 调用点实测在 `entry/src/main/ets/pages/ReaderSettingsPage.ets` 的 `:1612`（朗读时允许音量键翻页）、`:1626`（使用新版目录）、`:1631`（自动切换书源）、`:1632`（换源结果应用于全部书籍）、`:1636`（朗读悬浮窗分离提醒）、`:1642`（优化正文渲染）。**注意表里写的行号（`:851`/`:863`/`:868`/`:869`/`:887`/`:873`）和实测差了几百行**，这个差值要你在第 3 步的漂移表里体现。
- 五个配置键在本地全仓命中数实测：`themeGridColumns` **0**、`preDownloadNum` **0**、`preDownloadNumPrev` **0**、`readUrlInBrowser` **0**、`fontFolder` **0**。
- `TXT-READER.md:348` 说的本地「全选 / 反选」两项，实测在 `entry/src/main/ets/pages/CatalogPage.ets:553`（`MenuItem({ content: '全选' })`）与 `:554`（`MenuItem({ content: '反选' })`）；`selectAllChapters()` 在 `:515`、`invertChapterSelection()` 在 `:524`。
- `TXT-READER.md:401` 说的「本地 12 项动作」，实测动作名数组在 `entry/src/main/ets/data/ReaderSettingsRepository.ets:632`（`'无操作', '菜单', '下一页', '上一页', '下一章', '上一章', '朗读上一段', '朗读下一段', …`）与 `entry/src/main/ets/data/BackupRepository.ets:2836`；把这两行**完整原文**贴出来，并数清各有几项。
- `TXT-READER.md:119` 说的「章节字数」，实测 `model/Book.ets:66-67` 与 `:96` 有 `/** 全书字数（格式化字符串），对应上游 Book.wordCount。 */` + `wordCount?: string;`，`data/RdbSchema.ets:251` 与 `:290` 有 `` '`wordCount` TEXT, ' ``。**「全书字数」与「章节字数」是两件事**，把两侧原文都摆出来，分别说明各自是哪张表的哪一列。
- `TXT-READER.md:264` 说的标题折行，实测 `reader/ReaderTextLayoutEngine.ets` 导出接口在 `:48`（`ReaderTextLayoutStyle`）、`:64`（`ReaderTextLayoutPart`）、`:73`（`ReaderTextLayoutItem`）、`:85`（`ReaderTextLayoutLine`）、`:122`（`class ReaderTextLayoutEngine`）。把 `ReaderTextLayoutEngine.ets` 的能力边界（它断不断标题行）用原文说清；标题那条路径在 `pages/LocalReaderPaginator.ets:439-482`，贴原文。

## 第 7 步：上游阅读器的渲染与排版核心（对照用）

本次取证要弄清「上游的阅读器是怎么组织的」，重点在这几个文件。每个文件都要报：行数 / 顶层类与接口 / 公开方法签名 / 关键常量。

```bash
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
for f in feature/reader/ReaderCanvasSurface.kt \
         feature/reader/core/layout/ReaderPaginator.kt \
         feature/reader/core/layout/ReaderChapterBlockMeasurer.kt \
         feature/reader/core/layout/ChineseLineBreaker.kt \
         feature/reader/core/model/ReaderPage.kt \
         feature/reader/core/navigation/ReaderPageNavigator.kt \
         feature/reader/core/navigation/ReaderPartialPagePolicy.kt \
         feature/reader/core/transition/PageCurlGeometry.kt \
         feature/reader/core/transition/ReaderPageTransition.kt \
         feature/reader/core/source/ReaderChapterSource.kt \
         ui/book/read/ReadBookController.kt \
         ui/book/read/ReadBookContract.kt \
         ui/book/read/ReadBookViewModel.kt ; do
  printf '=== %s (%s lines) ===\n' "$f" "$(wc -l < $f)";
  grep -n '^class \|^object \|^interface \|^data class \|^sealed \|^fun \|^    fun \|^    private fun \|^    suspend fun ' "$f" | head -60;
done
```

要报的材料：

1. 每个文件的行数与上面 `grep` 的输出原文（截断就写「截断，共 N 条」并给完整清单文件路径）。
2. `ReadBookController.kt` 的**换章链路**：搜 `moveToNextChapter`、`moveToPrevChapter`、`ensureBoundaryPlaceholderPages`、`ReaderChapterInput`，贴每个调用点与定义处的原文（各带 `文件:行`）。
3. `ReaderPaginator.kt` 的**分批产出**：搜 `onPage`、`publish`、`chunk`、`suspend`，说明它是同步一次排完还是边排边出（**只贴代码原文与签名，不下结论**）。
4. `ReaderChapterSource.kt` 里「三个槽位」的字段名与类型（`current` / `next` / `nextPlus` / `previous` 之类），贴声明原文。
5. `ReaderPartialPagePolicy.kt` 全文（132 行，整份贴出来）。
6. `PageCurlGeometry.kt` 里的角点选择逻辑：搜 `Corner`、`top`、`bottom`，贴判定原文。

**已知（复跑核对）**：上游 `feature/reader/ReaderCanvasSurface.kt` **3747 行**、`core/layout/ReaderPaginator.kt` **1172**、`core/layout/ReaderChapterBlockMeasurer.kt` **771**、`core/layout/ChineseLineBreaker.kt` **232**、`core/model/ReaderPage.kt` **445**、`core/navigation/ReaderPageNavigator.kt` **284**、`core/navigation/ReaderPartialPagePolicy.kt` **132**、`core/transition/PageCurlGeometry.kt` **243**、`core/transition/ReaderPageTransition.kt` **232**、`core/source/ReaderChapterSource.kt` **259**、`ui/book/read/ReadBookController.kt` **3355**、`ui/book/read/ReadBookContract.kt` **2083**、`ui/book/read/ReadBookViewModel.kt` **2749**。

## 第 8 步：本地分页与渲染的现状（对照用）

要报的材料：

1. `entry/src/main/ets/pages/LocalReaderPaginator.ets` 的完整方法签名表（行号 / 签名），以及 `paginate(` 的完整实现（按行贴，超过 200 行就分段贴并写清范围）。
2. `entry/src/main/ets/pages/ReaderPage.ets` 的 `rebuildReaderPages(` 完整实现（实测定义在 `:2241`，贴到函数结束）。
3. `entry/src/main/ets/reader/ReaderCanvasSurface.ets` 里所有 `draw` 开头的方法签名 + 每个方法第一行注释原文。
4. `entry/src/main/ets/reader/ReaderCanvasSurface.ets:922` 的 `imageCache` 声明、`:931` 的 `IMAGE_CACHE_LIMIT`、`:932` 的 `BG_IMAGE_CACHE_LIMIT`、`:976` 附近的逐出判断，四处原文。
5. 本地有没有「整页 PixelMap 缓存」：`grep -rn 'PixelMap' entry/src/main/ets/reader entry/src/main/ets/pages/ReaderPage.ets`，命中全贴。
6. 本地有没有「章节字数」：`grep -rn 'wordCount\|chapterWordCount' entry/src/main/ets`，命中全贴（注意区分「全书字数」与「章节字数」）。
7. 本地有没有「正文三槽 / 预取下一章正文」：`grep -rn 'nextChapter\|nextPlus\|prefetch\|preload' entry/src/main/ets/pages/ReaderPage.ets`，命中全贴。

**已知**：`LocalReaderPaginator.ets` **775 行**；`ReaderPage.ets:2241` 是 `private rebuildReaderPages(forceProgressCommit: boolean = false,` / `:2242` 是 `onlyImageSizesChanged: boolean = false): void {`；`ReaderCanvasSurface.ets:922` 是 `private imageCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();`，`:931` 是 `private static readonly IMAGE_CACHE_LIMIT: number = 32;`，`:932` 是 `private static readonly BG_IMAGE_CACHE_LIMIT: number = 16;`，`:976` 是 `if (this.imageCache.size > ReaderCanvasRenderer.IMAGE_CACHE_LIMIT) {`。

## 第 9 步：文档里的过时数字

`docs/parity/TXT-READER.md` 的「小结」一节（`:881` 起）里有三处数字，实跑已经对不上。

要报的材料：

1. `:883`–`:940` 的按块统计表**完整原文**（连同表头）。
2. `:941` 那句「一句话结论」的**完整原文**。
3. `:945`–`:959` 的「影响最大的前 5 条」与「次一级」两段**完整原文**。
4. 用第 1 步的实跑数字逐块对一遍，列一张表：块名 / 文档写的 / 实跑的 / 差多少。

**已知**：`:891` 的合计写 `242 / 210 / 25 / 7`，实跑是 `213 / 21 / 8`；`:941` 写「七批落地后，只剩 **7 行**未接」；`:947` 榜单标题写「只从尚未接的 **7 行**里挑」。三处都停在 r327。

另外核这两处：

5. `docs/parity/TXT-READER.md:24` 附近的「已知未完成项」一节**完整原文**。
6. `docs/parity/TXT-READER.md:963`–`:979` 的「维护约定」两小节**完整原文**（新增行约定 / 改状态约定）——这两节是判断段与实现段要遵守的规则，必须一字不差地贴出来。

## 第 10 步：「未查到」清单

把前面每一步里查不到的东西集中列一遍，每条写：查什么 / 用的命令 / 结果。

---

## 硬约束（再强调一遍）

- 禁写结论词：`已接`、`未接`、`不适用`、`已完成`、`已对齐`、`对齐上游`、`部分接`、`基本一致`、`应该`、`大概`、`建议`。
- 不许把「文件里存在这段代码」写成「这个功能是好的」；也不许反过来写「这是坏的」。
- 不许改仓库文件、不许 commit、不许 push、不许动别的会话的未提交项。
- 每条材料带 `文件:行`。行号用 `grep -n` / `nl -ba` 取，不要目测。
- 上游与本地不一致时，两侧原文都摆出来，不做裁决。
- 长函数贴原文时不要省略中间几行（省略就写成「省略 :N–:M」并说明那几行是什么）。
- 所有临时脚本与中间产物只写 `N:\HarmonyProjects\tmp\`，不要写进仓库。

## 完成态（缺一条都不算完）

1. `N:\HarmonyProjects\tmp\reader-evidence.md` 已写出，含第 0–10 步全部小节。
2. 第 1 步两张表的实跑数字是**你自己跑出来的**，不是抄任务的「已知」。
3. 第 2 步覆盖证明的 217 个文件复算出来了，且 217 个文件的总行数是否等于 `:51` 写的 66551 也核过（不等就写出差多少、差在哪些文件）。
4. 第 3 步的漂移表把「已知」里列出的**每一条**都复跑核对过，另加你自己新发现的所有漂移。
5. 第 6 步 32 行（21 + 11）**逐行都有材料**，一行不漏。
6. 第 7 步每个上游文件都有行数 + 签名表，截断的写出截断点与总数。
7. 第 9 步三处过时数字的原文都贴了，并给出了「文档写的 / 实跑的」对照表。
8. 文件里**零**个禁用词（自己 `grep` 一遍再交）。
9. 两个仓库 `git status --short` 与第 0 步记录的一致（除你写的 `tmp/` 文件外）。
