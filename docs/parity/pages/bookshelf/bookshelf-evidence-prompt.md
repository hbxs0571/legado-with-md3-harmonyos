# 【取证任务】书架对照表 211 行未接：材料清单

你是**取证方**。只报材料，不下结论。

开工状态（派活时的基线，你开工时先复跑一遍看有没有漂）：本地 `legado-with-md3-harmonyos` HEAD 50d9df3（commit 50d9df3，工作区当时干净）；上游 `legado-with-MD3` HEAD bba5c64（commit bba5c64）。

## 性质（先读这段，再看下面）

- 你可以写：文件路径、行数、`grep` 命令与命中结果、函数/组件签名、字段名与类型、默认值、注释原文、界面组件清单、字符串资源原文。
- 你**不许写**：`已接`、`未接`、`不适用`、`已完成`、`已对齐`、`对齐上游`、`部分接`、`基本一致`、`应该`、`大概`、`建议这样改`、`缺`、`漏做`、`没实现`。
- 你**不判**哪边更好、该不该做、哪个是 bug、哪一行算不算缺口。发现两边不一致，**把两边原文并列摆出来**即可。
- 查不到的写「**未查到**」，并写清你用哪条命令查的。不要猜、不要补。
- 你**不改仓库任何文件**（`docs/` 与 `entry/` 都不许动），**不** `git add` / `commit` / `push`。
- 你唯一允许写的文件是 `N:\HarmonyProjects\tmp\bookshelf-evidence.md`（可以再写 `N:\HarmonyProjects\tmp\bs_rows.py` 这类一次性脚本，脚本也算允许）。
- **文件里存在这个词，不等于它被消费**。凡是你报「本地有这个名字」，必须同时报两处行号：**定义处**（字段/常量/组件声明）与**消费处**（读取它、渲染它、把它传下去的地方）。只有定义处没有消费处的，明确写「找到定义处 :N，消费处未查到」。

## 起点

两个仓库，都先记基线：

```bash
cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -1 && git status --short
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -1 && git status --short
```

- 上游 `<上游根>` = `N:\HarmonyProjects\legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`。
- 本地 `<本地根>` = `N:\HarmonyProjects\legado-with-md3-harmonyos`，源码前缀 `entry/src/main/ets/`。
- 本地工作区预期只有 `?? tmp3/`（别的会话的，**不要动、不要提交**）。如果还看到 `tmp/` 下的东西，那是我们自己的草稿目录，在仓库外（`N:\HarmonyProjects\tmp`），也不要在意。
- 本任务**不需要设备**：不装包、不开模拟器、不跑 `hdc`。所有材料都从源码与文档里取。

## 你的产出

`N:\HarmonyProjects\tmp\bookshelf-evidence.md`，按下面第 0–10 步分节。文件开头写一小段「口径」：两个仓库根、源码前缀、行号体系（1 起、含空行、用 `nl -ba` 或 `grep -n` 取）、Windows 大小写不敏感。

**每一行未接都按同一套四段模板写**，不要自由发挥：

```
### :82 顶栏独立筛选入口
表原文：上游位置 `<原样>`｜本地位置 `<原样>`｜差异说明 `<原样>`｜验收方式 `<原样>`
上游素材：`ui/main/bookshelf/BookshelfScreen.kt:NNN` —— 贴那一段原文（函数签名 + 关键几行）
本地素材：grep 命令 / 命中数 / 命中位置与原文；无命中写「未查到」
两侧并列：上游有 <组件名/函数名/参数/默认值>，本地 <同名项有无 / 对应的那几行原文>
```

「表原文」四个字段直接照抄，一个字都不要改（下面第 1 步会先把表解析成你手上的清单）。

---

## 第 0 步：开工基线

把起点那四条命令的输出原样贴进来（commit 全文 + status 全文）。

## 第 1 步：先把 211 行解析成清单

`docs/parity/BOOKSHELF.md` 是 8 列表格：`| 上游能力 | 上游位置 | 本地位置 | 状态 | 差异说明 | 验收方式 | 备注 | ZIP 类别 |`（D 块同 8 列）。

**表格里有转义竖线 `\|`**，直接 `line.split('|')` 会切错列。下面这个脚本逐字符扫描，直接用：

```python
import io, re

PATH = 'docs/parity/BOOKSHELF.md'
rows = []
cur = ''
for i, line in enumerate(io.open(PATH, encoding='utf-8').read().split('\n'), 1):
    m = re.match(r'^## ([A-G][0-9]?)', line)
    if m:
        cur = m.group(1)
        continue
    if not line.startswith('|'):
        continue
    cells, buf, j = [], '', 0
    while j < len(line):
        c = line[j]
        if c == '\\' and j + 1 < len(line) and line[j + 1] == '|':
            buf += '|'; j += 2; continue
        if c == '|':
            cells.append(buf); buf = ''; j += 1; continue
        buf += c; j += 1
    cells.append(buf)
    cells = [c.strip() for c in cells[1:-1]]
    if len(cells) < 7:
        continue
    if cells[0] == '上游能力' or cells[0].startswith('块') or re.fullmatch(r'[-: ]+', cells[0]):
        continue
    rows.append((i, cur, cells))

print('总数据行', len(rows))
for blk in ['A1', 'A2', 'A3', 'B', 'C', 'D', 'E', 'F']:
    sub = [r for r in rows if r[1] == blk]
    stat = {}
    for r in sub:
        key = r[2][3].split('（')[0]
        stat[key] = stat.get(key, 0) + 1
    print(blk, len(sub), stat)

print()
print('=== 未接且本地位置为 — ===')
for i, blk, c in rows:
    if c[3].startswith('未接') and c[2] == '—':
        print(':%d\t%s\t%s' % (i, blk, c[0]))
print()
print('=== 未接且本地位置非 — ===')
for i, blk, c in rows:
    if c[3].startswith('未接') and c[2] != '—':
        print(':%d\t%s\t%s\t%s' % (i, blk, c[0], c[2]))
```

跑法：`cd /n/HarmonyProjects/legado-with-md3-harmonyos && PYTHONIOENCODING=utf-8 python ../tmp/bs_rows.py > ../tmp/bs_rows.out 2>&1`，然后读那个 `.out` 文件。**不要 `2>&1 | iconv`**（本机 GBK 会报 `cannot convert`）。

把脚本输出全贴进本节，然后写一句「本节盘点范围 = 第 2–5 步覆盖的行数合计」。

**已知（复跑核对，与你实测不一致就以你的为准，并把差在哪写清）**：
总数据行 345。逐块 total/已接/未接/不适用：A1 78/15/63/0、A2 47/31/16/0、A3 22/13/9/0、B 80/24/56/0、C 39/37/1/1、D 53/6/47/0、E 19/3/14/2、F 7/2/5/0；合计 **345 = 131/211/3**。
未接行里「本地位置有内容」与「本地位置是 `—`」的分布：A1 16/47、A2 1/15、A3 0/9、B 11/45、C 1/0、D 4/43、E 13/1、F 5/0。

**范围与排除**：C 块只有 1 行未接（`:394`），照模板照做；E 块的 `:513`–`:518` 六行是同一个类别（`keyboardAssists`）的条目，照模板照做但**不要展开成 6 个独立研究**，写一节就够。**A1–C 这 260 行写于 r277–r280，是迁移前证据，未逐行复核**（见 `:68` 的说明）；D 块 53 行 r286 新盘；E 块 r295 新盘 + r336 追加 6 行；F 块 7 行 r323 新盘。



## 第 2 步：A1 块 63 行（书架主屏与卡片）

A1 有 63 行 `未接`，其中 **16 行表里有本地行号**、**47 行本地位置是 `—`**。两类做法不同。

### 2.1 本地位置是 `—` 的 47 行

必须靠关键词反查。**逐行一节**，每行都写：我用的检索词是什么 / 为什么用这个词 / `grep -rn` 完整命令 / 命中数 / 每条命中的 `文件:行` + 原文 / 有没有消费处。

下面给你每行的检索起点。**这是起点不是结论**，你完全可以用更好的词，但要在那一行里写清「我改用了 <X>，因为 <Y>」：

| 表行 | 能力名（照抄） | 检索起点 |
| --- | --- | --- |
| :82 | 顶栏独立筛选入口 | `ShelfFilter、筛选、filterSheet` |
| :84 | 顶栏副标题 | `副标题、subtitle、collapsedHeader` |
| :85 | 标题加载中字符闪烁 | `shimmer、Skeleton、blink` |
| :87 | 编辑态顶栏关闭按钮 | `editMode、关闭、Close` |
| :101 | 页签栏右侧分组管理按钮 | `showGroupManager、分组管理、GroupManager` |
| :104 | 文件夹根视图（分组即一级条目） | `folderViewGroup、BookGroupCard、getFolderGroups` |
| :105 | 文件夹四宫格封面预览 | `coverCount、previewBooks` |
| :106 | 文件夹书籍计数角标 | `bookCount、numberOfBooks、showBookCount` |
| :110 | 紧凑模式「作者 · N 未读」副标题 | `作者、unread、未读` |
| :111 | 列表卡片描述行显示当前章 | `durChapterTitle、最新章节` |
| :112 | 标题区未读徽标叠加更新图标 | `badge、徽标、update` |
| :113 | 移出书架后「点击移出」提示 | `移出、remove` |
| :114 | 封面无障碍描述 | `accessibilityText、accessibility` |
| :116 | 网格封面宽度可调 | `bookshelfGridCoverWidth` |
| :117 | 列表封面宽度可调 | `bookshelfListCoverWidth` |
| :118 | 未读章节数角标 | `unread、未读` |
| :119 | 更新小红点 | `showUnreadNew、redDot、红点` |
| :120 | 更新中进度指示 | `updating、更新中、progress` |
| :121 | 书籍类型标签 | `kind、bookType、类型` |
| :122 | 来源标签（搜索模式） | `origin、来源、sourceTag` |
| :123 | 自定义标签行 | `customTag、标签` |
| :124 | 标签按 `customTagColors` 取色 | `customTagColors、enableCustomTagColors` |
| :125 | 列表模式简介 | `bookshelfShowIntro、简介` |
| :126 | 简介排版在书名下方 | `bookshelfListIntroBelowContent` |
| :127 | 最后更新时间 | `latestChapterTime、更新时间` |
| :128 | 最新章节 | `bookshelfShowLatestChapter` |
| :129 | 字数统计 | `wordCount、bookshelfShowWordCount` |
| :130 | 等待更新数 | `等待更新、newChapterCount` |
| :133 | 书名小字号 | `bookshelfTitleSmallFont` |
| :134 | 列表分割线 | `bookshelfShowDivider` |
| :135 | 列表卡片背景色（日/夜） | `bookshelfCardColor、bookshelfCardColorDark` |
| :136 | 列表封面垂直居中 | `bookshelfListCoverCenter` |
| :137 | 紧凑模式 | `bookshelfLayoutCompact` |
| :138 | 拖拽重排书架 | `onItemDrag、onDragStart、ItemDragInfo` |
| :139 | 快速滚动条 | `showBookshelfFastScroller` |
| :142 | 选择模式工具条 | `selectMode、selectionMode、selectedBooks` |
| :143 | 全选 | `selectAll、全选` |
| :144 | 反选 | `invert、反选` |
| :145 | 批量下载 | `batchDownload、批量下载` |
| :146 | 移动到分组 | `moveToGroup、移动到` |
| :147 | 批量私密标记 | `private、私密` |
| :148 | 批量删除 | `batchDelete、批量删除` |
| :149 | 删除时勾选删除源文件 | `deleteSourceFile、源文件` |
| :150 | 私密分组锁定页 | `locked、锁定` |
| :151 | 私密解锁（密码 + 生物识别） | `biometric、指纹、解锁` |
| :154 | 分页惰性渲染 | `LazyForEach、cachedCount` |
| :156 | 加载中对话框 | `LoadingProgress、加载中` |

### 2.2 本地位置非 `—` 的 16 行

额外做一件事：**核行号还指不指得准**。做法是 `sed -n 'Np' <文件>` 把该行原文贴出来，然后写「该行现在是 <原文>；与能力名对得上的真实位置是 <文件名:行> 或 未查到」。

这 16 行与表里写的本地位置：

| 表行 | 能力名 | 表里写的本地位置 |
| --- | --- | --- |
| :81 | 搜索按钮长按切换为筛选 | `pages/BookshelfPage.ets:611-615` |
| :83 | 顶栏标题随分组/搜索/编辑态变化 | `:608`、`:621` |
| :86 | 搜索栏展开/收起动画与清空按钮 | `:627-636` |
| :89 | 更多菜单·远程书籍 | `:576` |
| :94 | 更多菜单·添加网址 | `:590` |
| :95 | 更多菜单·选择模式 | `:592` |
| :96 | 更多菜单·书架管理 | `:594` |
| :97 | 更多菜单·导出书单 | `:596` |
| :98 | 更多菜单·导入书单 | `:598` |
| :99 | 更多菜单·日志 | `:600` |
| :103 | 分组样式第三档「文件夹」 | `model/BookshelfLayout.ets`（无行号） |
| :107 | 文件夹长按进分组编辑 | `pages/BookshelfPage.ets:259` |
| :109 | 卡片副标题作者行 | `:665-667` |
| :131 | 书名居中（网格） | `:664-666` |
| :153 | 搜索无结果空态与「全局搜索」按钮 | `:699-701` |
| :155 | 横竖屏分别布局 | `:395-404` |

**已知（复跑核对，与你实测不一致以你的为准，并把差在哪写清）**：这 16 个本地行号**全部指不准**。`pages/BookshelfPage.ets` 现在是 1357 行。抽查：`:576` 是一行 `}`、`:594` 是 `}`、`:600` 是 `}`、`:621` 是一段「文件夹根视图的列数模板」注释、`:636` 是 `private bookshelfColumnsTemplate(): string {`、`:259` 是空行、`:699` 是空行、`:664`–`:667` 是网格封面宽度的算式、`:395`/`:404` 是分组管理面板里的文案与 `Row()`。

对照参考（真实位置）：更多菜单整块在 `pages/BookshelfPage.ets:1042`–`:1069` —— `Menu()` `:1042`、`远程书籍` `:1043`、`添加本地` `:1045`、`更新目录` `:1050`、`布局设置` `:1052`、`分组管理` `:1054`、`添加网址` `:1056`、`选择模式` `:1058`、`书架管理` `:1060`、`导出书单` `:1062`、`导入书单` `:1064`、`日志` `:1066`。表里 `:89`–`:99` 那 7 行写的 `:576`/`:590`/… 与这组对不上。

### 2.3 顺手要做的一次全仓扫

下面这些整词，跑一遍 `grep -rn` 并报命中数与命中位置。它们直接决定 A1 里一大片行有没有本地落点：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
for w in unread Unread customTag customTagColors enableCustomTagColors showUnread showUnreadNew onItemDrag onDragStart ItemDragInfo selectMode selectionMode selectedBooks bookshelfGridStyle bookshelfIntroLines bookshelfGridCoverWidth bookshelfListCoverWidth bookshelfTitleSmallFont bookshelfTitleCenter bookshelfShowDivider bookshelfListCoverCenter bookshelfLayoutCompact showBookshelfFastScroller bookshelfShowIntro bookshelfShowLatestChapter bookshelfIntroMaxLines; do
  printf "%-30s %s\n" "$w" "$(grep -rIl --include=*.ets "$w" entry/src/main/ets 2>/dev/null | wc -l) 文件 / $(grep -rI --include=*.ets -c "$w" entry/src/main/ets 2>/dev/null | awk -F: '{s+=$2} END {print s+0}') 行"
done
```

**已知（复跑核对）**：`unread`、`customTagColors`、`enableCustomTagColors`、`showUnread`、`showUnreadNew`、`onItemDrag`、`onDragStart`、`ItemDragInfo`、`selectMode`、`selectionMode`、`selectedBooks`、`bookshelfGridStyle`、`bookshelfIntroLines` 这些词在 `entry/src/main/ets` 下 **0 命中**。另有 `showBookCount` 与 `bookCount` 在 `components/BookGroupCard.ets` 里 0 命中。`bookshelfShowTag` 只有 1 处（`data/BackupRepository.ets:559`）、`bookshelfShowCustomTags`/`bookshelfShowSourceTags`/`bookshelfShowWordCount` 在 `:560`。**这些都要你自己复跑**；数字对不上以你的为准，但要写出差在哪。

注意：`bookshelfIntroLines` 与 `bookshelfGridStyle` 这两个名字是**表里用的名字**，本地真名另记作 `bookshelfIntroMaxLines` 与 `bookshelfGridLayout`（见 `model/BookshelfLayout.ets`）。**两个名字都查**，并报「表里的名字 0 命中 / 本地近似名 N 命中」，这个对照本身就是材料。

## 第 3 步：A2 块 16 行（书架设置面板）+ A3 块 9 行（分组管理）

**A2 未接 16 行**：`:187` 文件夹列表封面宽度（唯一有本地位置的一行，写 `pages/BookshelfPage.ets:1005-1007`（字段共用））、`:208` 显示标签、`:209` 标签显示内容、`:210` 自定义标签配色、`:211` 管理标签配色、`:214` 显示未读数、`:215` 显示更新红点、`:216` 显示等待更新数、`:217` 显示书籍计数、`:218` 显示最后更新时间、`:219` 显示书籍类型、`:222` 页签栏菜单按钮、`:223` 书架更新线程数、`:224` 标签内容·字数、`:225` 标签内容·来源分类、`:226` 标签内容·自定义标签。

**A3 未接 9 行**：`:239` AI 自动分组、`:240` 添加标签匹配规则、`:241` 同步标签分组、`:249` 标签匹配规则开关、`:250` 标签匹配规则输入、`:252` 删除分组时书籍去向提示、`:255` 分组书籍计数、`:256` 分组四宫格预览、`:257` 分组私密锁定显示。

本步要求额外的两件事：

1. **上游偏好键清单照实列**：`cd /n/HarmonyProjects/legado-with-MD3 && grep -nE 'showUnread|showUnreadNew|bookshelfShowTag|bookshelfShowCustomTags|bookshelfShowSourceTags|customTagColors|enableCustomTagColors|bookshelfShowWordCount' app/src/main/java/io/legado/app/constant/PreferKey.kt`，把每一行的行号与原文贴出来。再分别在 `ui/main/bookshelf/` 与 `ui/book/info/` 两个目录 `grep -rn` 这些键名，报每个键**被哪几个文件哪几行读**。
2. **本地同名键的消费处**：`grep -rn 'bookshelfShowTag\|bookshelfShowCustomTags\|bookshelfShowSourceTags\|bookshelfShowWordCount\|customTagColors\|enableCustomTagColors\|showUnread\|showUnreadNew' entry/src/main/ets` 全仓跑一遍，逐个键报「定义处 / 消费处」。

**已知（复跑核对）**：本地 `bookshelfShowTag` 只有 1 处命中（`data/BackupRepository.ets:559`，在 `bookshelfLayout` 键组数组里）、`bookshelfShowCustomTags` 与 `bookshelfShowSourceTags` 都在 `:560`、`bookshelfShowWordCount` 也在 `:560`；`customTagColors`、`enableCustomTagColors`、`showUnread`、`showUnreadNew` 全仓 **0 命中**。`model/BookshelfLayout.ets` 的 39 个字段（`:7`-`:89`）里也没有这几个键。→ 这五个键在本地**只有备份键组里出现过，无字段、无消费**。这条要写成材料，别写结论。

## 第 4 步：B 块 56 行（书籍详情页与元数据）

上游两个大文件：`ui/book/info/BookInfoScreen.kt`（2479 行）、`ui/book/info/BookInfoViewModel.kt`（2164 行），另有 `edit/BookInfoEditScreen.kt` 578、`BookInfoContract.kt` 397、`BookInfoRouteScreen.kt` 335、`BookInfoSheets.kt` 297、`edit/BookInfoEditViewModel.kt` 191、`ShelfDeleteSheet.kt` 182、`BookInfoReadRecordSheet.kt` 167、`BookInfoBackdropStyle.kt` 30、`BookInfoCoverSizing.kt` 20。本地 `pages/BookInfoPage.ets` **577 行**。

56 行未接里 11 行有本地位置（`：273` `:269`、`:274` `:327`、`:296` `:158-159`、`:297` `:160-161`、`:301` `:156`、`:307` `:194`、`:313` `:207-208`、`:315` `:245-250`、`:332` `:350-353`、`:337` `:85`、`:340` `:324-338`），45 行本地位置是 `—`。

本步要求：

1. 先把 `pages/BookInfoPage.ets` **整份 577 行贴出来**（这文件短，全贴，分 3–4 段）。
2. 11 行有本地位置的，逐个核行号（同第 2 步的方法）。
3. 45 行 `—` 的，按能力名检索，每行写检索词 + 命中位置 + 原文。**「菜单·XX」这 19 行（`:275`–`:294`）** 不要一个一个瞎找：先去上游 `grep -n` 那个菜单项的文案键（例如 `R.string.` 后面的名字），再拿英文键名在本地 `grep`。逐项报「上游文案键 / 上游菜单项定义行 / 本地同名键命中数」。
4. 上游 `BookInfoScreen.kt` 只贴**与本块能力相关的段落**，每段不超过 40 行，标明起止行号；不要整份贴 2479 行。

**已知（复跑核对）**：本地 `pages/BookInfoPage.ets` 的 `onUnavailableAction` 调用共 3 处 —— `:187` `'书名不能为空，未保存书籍信息'`、`:271` `${'换源'} 在线换源将在 P5 接入`（`BookInfoAction` 的 `onSelect`）、`:349` 书籍分享、`:350` 更多操作（这两行是 `BookInfoIconButton`）。`onUnavailableAction` 的回调声明在 `:54`。

**注意**：「本地有页面」与「本地这项能力可用」是两件事。比如上传书籍、登录书源、设为私密这些菜单项，本地 `BookInfoPage.ets` 里可能连入口都没有 —— 只报你查到的，别推。

## 第 5 步：D 块 47 行（缓存管理页）+ E 块 14 行（备份恢复公共层）+ F 块 5 行（本地书导入判重）

### 5.1 D 块
上游是**两个不同的页面**，别混：
- 书架管理页 `ui/book/manage/BookshelfManageScreen.kt`（**1777 行**）+ `BookshelfManageScreenViewModel.kt`（**1136 行**）
- 缓存管理页 `ui/book/cache/manage/BookCacheManageScreen.kt`（**685 行**）+ `BookCacheManageViewModel.kt`（**892 行**）+ `ChapterCacheStatus.kt`（34 行）+ `BookCacheListSort.kt`（19 行）

D 块 47 行里，`:419`/`:421`/`:422` 三行属缓存管理页，`:447`–`:475` 那 29 行属书架管理页，`:484` 是「下载与缓存设置页」。

本地下载缓存设置页已有：`pages/AppDownloadCacheSettingsPage.ets` **162 行**，整份贴出来。

本地缓存管理页：`pages/ProfileSubPages.ets` 里的 `CacheManagementPage`。先 `grep -n 'CacheManagementPage\|CacheEmptySection' entry/src/main/ets/pages/ProfileSubPages.ets` 定位，然后**把那个 struct 从头到尾整份贴出来**（含 `CacheGroupMenu()`、`cacheGroupOptions()`、`CacheEmptySection`）。

### 5.2 E 块
14 行未接：`:501` WebDAV 服务器地址/账号/子目录/设备名称、`:502` WebDAV 账号密码对话框、`:503` 测试同步、`:504` 同步书籍进度/增强进度同步/自动检查新备份/备份同步模式、`:505` 备份路径选择、`:506` 备份三选一、`:507` 恢复二选一、`:510` 只保留最新备份、`:511` 导入旧版数据、`:513`–`:514` 键盘辅助的两个忽略项、`:515` 该表数据来源、`:517` 恢复落地方式、`:518` 备份写出方式。

本地 `pages/AppBackupSettingsPage.ets` **437 行**：先 `grep -n 'onUnavailableAction\|BackupPreviewSwitchRow\|BackupActionRow' ` 逐处定位，把**每个 `BackupActionRow` 与 `BackupPreviewSwitchRow` 的 title/detail/onSelect 三行原文**列成表（这是判断「开关能翻但值不生效」的唯一材料）。

**已知（复跑核对）**：`onUnavailableAction` 在 `AppBackupSettingsPage.ets` 里只有 **2 个调用点** —— `:164` `'旧版数据导入尚未迁移'`、`:300` `'备份目录选择尚未迁移'`（`:36` 是回调声明本身）。另有 4 个 `BackupPreviewSwitchRow` 的 detail 明写「仅保存设置值…尚未接入」：`:109` 同步书籍进度、`:117` 增强进度同步、`:125` 自动检查新备份、`:166` 只保留最新备份。`pages/HomePage.ets:245`/`:250`/`:255` 三处也还写着 `'WebDAV 备份/恢复/设置尚未迁移'`。

`:513`–`:514` 那两行是 `keyboardAssists` 类别，写一节就够：本地 `grep -rn 'keyboardAssists' entry/src/main/ets` 全仓命中，逐个报定义处与消费处；`data/RdbSchema.ets` 里有没有这张表，直接报（有就贴建表语句，没有就写「未查到」）。

### 5.3 F 块
5 行未接：`:551` 失效记录接回、`:552` 接回判据 `planLocalBookImportReuse`、`:554` 多选导入、`:555` 导入页「已上架」标记、`:556` 书名/作者从文件名解析。

本地全在 `data/BookRepository.ets`（**2662 行**）：
- `:428`-`:435` 是 `DocumentSelectOptions` 那段（表里引的是这个区间），把这段原文贴出来，**特别贴全 `maxSelectNumber` 那一行**。
- `:2457` 是 `private static getTitle(fileName: string): string`，整段贴出来；`:464` 是它的调用点。
- `planLocalBookImportReuse` 全仓 0 命中，写成「未查到」并附完整命令。
- 另外报一个材料：`grep -rn 'maxSelectNumber' entry/src/main/ets` 的**全部命中**（每一处是在选文件还是选目录），因为多选导入就卡在这个参数上。

---


## 第 6 步：文档里写着「本地没有」的那几处，逐条复核

这是**本任务最值钱的一步**：表里有若干行的「差异说明」直接断言本地缺某个东西，而这些断言写于早前某一版本。逐条把「表里的断言原文」「代码里的实际原文」「断言的依据是否成立」三样摆出来，**不判对错**。

| # | 表行 | 表里断言的原文（照抄） | 要核的本地位置 |
| --- | --- | --- | --- |
| 1 | `:103` | 「`BOOK_GROUP_STYLE_OPTIONS` 只有 {0}/{1}，缺第三项」 | `entry/src/main/ets/model/BookshelfLayout.ets` 全文 |
| 2 | `:104` | 文件夹根视图 | `pages/BookshelfPage.ets` 里 `bookGroupStyle === 2` 的两处 |
| 3 | `:105` `:256` | 四宫格预览 | `components/BookGroupCard.ets` 全文（98 行，全贴） |
| 4 | `:139` | 「本地 `scrollBar(BarState.Off)`」 | `pages/BookshelfPage.ets` 里 5 处 `scrollBar` |
| 5 | `:133` | 「本地固定 13fp」 | `pages/BookshelfPage.ets:684` 附近 |
| 6 | `:131` | 「本地固定左对齐」 | `pages/BookshelfPage.ets:1191` 附近 |
| 7 | `:134`–`:137` | 「本地无列表模式」 | `pages/BookshelfPage.ets:1168` 起那一整段 |
| 8 | `:153` | 「无跳全局搜索的按钮」 | `pages/BookshelfPage.ets:1319` 附近 |
| 9 | `:155` | 「本地只读竖屏三键」 | `pages/BookshelfPage.ets:551` 起六个 `active*` 方法 |
| 10 | `:106` | 「文件夹书籍计数角标」 | `components/BookGroupCard.ets` 里有没有计数字段 |
| 11 | `:187` | 文件夹列表封面宽度 | `pages/BookshelfPage.ets:1005` 附近 + `BookshelfLayout.ets` 的 `bookshelfFolderLayout*` 字段 |
| 12 | `:118` `:110` `:112` | 未读角标 / 未读副标题 / 未读徽标 | 全仓 `grep -rn 'unread\|Unread' entry/src/main/ets` |

**已知（复跑核对，与你实测不一致以你的为准，并把差在哪写清）**：

```
1. model/BookshelfLayout.ets:98  export const BOOK_GROUP_STYLE_OPTIONS: BookshelfLayoutOption[] = [
   :99  { value: 0, label: '页签' }
   :100 { value: 1, label: '隐藏页签' }
   （第 101 行还有一项，自己看原文）
2. pages/BookshelfPage.ets:1118  if (this.layout.bookGroupStyle === 2) {
   :1142  if (this.layout.bookGroupStyle === 2 && this.folderViewGroup.length === 0) {
   :1150  coverCount: this.layout.bookshelfGroupCoverCount,
3. components/BookGroupCard.ets:15  export struct BookGroupCard {
   :22  @Prop coverCount: number = 4;
4. pages/BookshelfPage.ets:1290  .layoutWeight(1).scrollBar(this.layout.showBookshelfFastScroller ? BarState.On : BarState.Off)
   另四处 :433 :536 :1021 :1162 都是 BarState.Off
5. pages/BookshelfPage.ets:684  private bookshelfTitleFontSize(): number {   （返回 bookshelfTitleSmallFont ? 11 : 13）
6. pages/BookshelfPage.ets:1191  .textAlign(this.layout.bookshelfTitleCenter ? TextAlign.Center : TextAlign.Start)
7. pages/BookshelfPage.ets:1168  if (this.activeLayoutMode() === 0) {
   :569  private showsListDetails(): boolean { return this.activeLayoutMode() === 0 && !this.layout.bookshelfLayoutCompact && this.layout.showBookIntro; }
8. pages/BookshelfPage.ets:1322  if (this.searchQuery.length > 0) {   （下一行是 Text('全局搜索')）
9. pages/BookshelfPage.ets:551  private activeLayoutMode(): number {
   :557 activeGridColumns / :563 activeListColumns / :603 activeFolderLayoutMode / :609 activeFolderGridColumns / :615 activeFolderListColumns
10. components/BookGroupCard.ets 里 showBookCount|bookCount 0 命中（自己复跑）
11. pages/BookshelfPage.ets:1005  this.LayoutStepperRow('列表封面宽度', ...)
12. unread|Unread 在 entry/src/main/ets 全仓 0 命中（自己复跑）
```

每一条都要**同时报定义处与消费处**。比如第 1 条：`BOOK_GROUP_STYLE_OPTIONS` 定义在 `:98`，消费处在哪（`grep -rn 'BOOK_GROUP_STYLE_OPTIONS' entry/src/main/ets`）？如果没有消费处，写「消费处未查到」。

## 第 7 步：文档内部的自相矛盾（只列不判）

在 `docs/parity/BOOKSHELF.md` 里找**同一件事在两处写得不一样**的地方，做成表：`位置 A 原文` ／ `位置 B 原文` ／ `差在哪一个字`。至少核这几组：

1. `:66` 附近的盘面数字（A1–F 各块计数）与 `:568` 附近的小结句，两处的「已接/未接/不适用」是否一致。
2. `:68` 附近说 A1–C 写于 r277–r280，与各块自己的「本节新盘于 rXXX」说明是否一致。
3. `:517` 附近说「18 行 `entry.name ===` 分支」，与 `entry/src/main/ets/data/BackupRepository.ets` 里 `grep -c 'entry.name ==='` 的实数是否一致（**已知实测 23**，自己复跑）。
4. 表里凡是写「本地 `X.ets:N`」而该文件当前总行数小于 N 的，全部列出来（这是最硬的漂移证据）。做法：先 `wc -l` 目标文件，再与表里的最大行号比。
5. `:103`–`:107` 五行（分组样式三档/文件夹根视图/四宫格/计数角标/文件夹长按进分组编辑）与 `:256` 一行（分组四宫格预览）是否在说同一件事。

## 第 8 步：行号漂移总表

把全表 404 条上游引用 + 282 条本地引用扫一遍，**只报越界与对不上**，做成表：`表行号 / 引用的文件:行 / 该文件总行数 / 该行现在是什么（原文前 60 字）/ 结论（越界 or 对得上）`。

**切分注意**：单元格里常写「`BookItem.kt:751-752`、`:792`、`BookShelfItem.kt:50`」这种简写 —— **`:792` 归属的是 `BookShelfItem.kt` 而不是 `BookItem.kt`**。要按「最后一个出现的文件名」归位，不能一律归给第一个文件名。这条写错会凭空造出一堆假越界。

**已知（复跑核对）**：真越界只有 4 条 —— `:118`/`:119` 的 `BookShelfItem.kt:792`/`:793`（该文件 134 行）、`:513` 的 `help/storage/Backup.kt:432`（该文件 406 行）、`:397` 的 `data/ReadRecordRepository.ets:1457`/`:1459`/`:1488`（该文件 1334 行，那三行实际属 `data/BackupRepository.ets`）。另有 20 条是上面那个「简写归属」写错造成的假越界。

## 第 9 步：「未查到」清单

把前面每一步里查不到的东西集中列一遍，每条写：查什么 / 用的命令 / 结果原文。

## 第 10 步：出口闸门与交接件

交付前跑三个东西，把**原样输出**贴进来：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
PYTHONIOENCODING=utf-8 python scripts/evidence-lint.py --stage evidence ../tmp/bookshelf-evidence.md
PYTHONIOENCODING=utf-8 python scripts/anchor-check.py capture ../tmp/bookshelf-evidence.md -o ../tmp/bookshelf-evidence.anchors.json
PYTHONIOENCODING=utf-8 python scripts/anchor-check.py check ../tmp/bookshelf-evidence.anchors.json
```

- `evidence-lint.py --stage evidence` **必须 error 0**。取证段产物要过的是**取证段**闸门（禁用判断词），不是实现段闸门。它接的是**具体文件路径**，不是目录。warn 可以留着但要在末尾说明每条 warn 是在讲什么。
- `anchor-check.py` 的结果分 OK / DRIFT±30 / MOVED / STALE 四档，把每一档各有几条贴出来。

最后写**锚点卡**（交接件必须带，五样，缺一条都不算完）：

```
## 锚点卡
HEAD：<本地仓库 commit 全文>
待办批次：<这份材料供哪个判断段使用，一句话>
关键锚点（3–8 个）：<文件:行 + 那行原文的特征串>
已验项：<你自己复跑确认过的数字，逐条列>
不要重跑项：<哪些 grep 已经跑过、结果是什么，后续会话不必重跑>
```

---

## 硬约束（再强调一遍）

- 禁写结论词：`已接`、`未接`、`不适用`、`已完成`、`已对齐`、`对齐上游`、`部分接`、`基本一致`、`应该`、`大概`、`建议`、`缺`、`漏做`、`没实现`。**你自己写的正文里也不许出现这些词**，只有在「照抄表原文」时才允许出现（照抄要放在引号或代码块里）。
- 不许把「文件里存在这段代码」写成「这个功能是好的」；也不许反过来写「这是坏的」。
- 不许改仓库文件、不许 `commit`、不许 `push`、不许动 `tmp3/`。
- 每条材料带 `文件:行`。行号用 `grep -n` / `nl -ba` 取，不要目测。
- 上游与本地不一致时，两侧原文都摆出来，不做裁决。
- 长函数贴原文时不要省略中间几行（省略就写成「省略 :N–:M」并说明那几行是什么）。
- **换行符**：`docs/parity/BOOKSHELF.md` 是纯 LF（CRLF=0）。你只读它，不要写它。你自己产出的 `tmp/bookshelf-evidence.md` 用 LF 即可。
- **工具坑**：`ops_bash` 里一次性写很长的 python heredoc 会被截断且**仍返回 exit 0**；要写大段脚本就先落到 `tmp/` 下的 `.py` 文件再跑。读文件优先用 `tools.read`（带 `offset`/`limit`），不要 `cat` 整个大文件。

## 完成态（缺一条都不算完）

1. `N:\HarmonyProjects\tmp\bookshelf-evidence.md` 已写出，含第 0–10 步全部小节。
2. **211 行 `未接` 每一行都有自己的一节**（第 2–5 步），一节都不许合并省略；E 块 `:513`–`:518` 六行合成一节是唯一例外。
3. 第 1 步的表格统计（逐块 total/已接/未接/不适用）是**你自己跑出来的**，不是抄「已知」的。
4. 第 2 步那 16 个「有本地位置」的表行，每个都给出了「该行现在是什么」与「真实位置」两样。
5. 第 6 步 12 条疑点每条都报了**定义处 + 消费处**（消费处查不到写「未查到」）。
6. 第 8 步的漂移总表覆盖全表，且「简写 `:N` 归属」这条规则按最后一个文件名归位。
7. `evidence-lint.py --stage evidence` **error 0**；`anchor-check.py` 的 capture 与 check 两段输出都在。
8. 锚点卡五样齐全。
9. 文件里**零**个禁用词（自己 `grep` 一遍再交，把命令和结果贴出来）。
10. 两个仓库 `git status --short` 与第 0 步记录的一致（`tmp3/` 除外）。

## 最后一句

这份材料会被用在**判断段**：判断方要拿它逐行决定 211 行里哪些还该做、哪些判「不接」、哪些判「不适用」。所以你的价值只有一个 —— **让每一行都能被一个有行号、有原文、能复跑的命令支撑起来**。写得慢没关系，漏行和猜是最坏的结果。
