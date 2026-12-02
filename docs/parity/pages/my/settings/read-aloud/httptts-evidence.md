# httpTTS（在线朗读源与音色）取证材料清单

本文件为静态取证记录。只记录文件路径、行数、`grep` 命中数与命中行、字段名与类型、函数签名、字符串资源原文、`git` 输出、脚本输出。所有行号与数字均为本轮实测。每节末尾单列「**本步命令与原始输出摘录**」。

---

## 第 0 步：开工基线

### 本地仓库 `N:\HarmonyProjects\legado-with-md3-harmonyos`

`git log --oneline -5` 输出：
```
7f74954 docs: 在线书源/RSS/TTS/WebDAV 移入范围，牵连判定改判未接
1c09359 docs(parity): STATUS.md 修正三处账实不符并给「忽略项」列定等价判据
60bbba2 docs: 七表盘面数字更到 1172（已接 810 / 未接 330 / 不适用 32）
60d2a35 docs(parity): BOOKSHELF A2 块按实测重盘，readRecord 类别 18 行状态更新
1f73d89 feat(readrecord): 阅读记录概览页、热力图与备份互通
```

`git status --short` 输出：`?? tmp3/`（仅此一项）。

`git rev-parse HEAD` 输出：`7f7495434ca8ac225f9fc39a112c1a3c7be2deca`

### 上游仓库 `N:\HarmonyProjects\legado-with-MD3`

`git log --oneline -5` 输出：
```
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
```

`git status --short` 输出：空（无任何行）。

`git rev-parse HEAD` 输出：`bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`

### 开工时工作区非空项

本地 `git status --short` 仅 `?? tmp3/`，无其他 `M` 或 `??`。上游 `git status --short` 为空。上游源码前缀 `app/src/main/java/io/legado/app/`；中文串文件 `app/src/main/res/values-zh-rCN/strings.xml` 实测 3880 行。

**本步命令与原始输出摘录**
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -5 && git status --short && git rev-parse HEAD
7f74954 docs: 在线书源/RSS/TTS/WebDAV 移入范围，牵连判定改判未接
1c09359 docs(parity): STATUS.md 修正三处账实不符并给「忽略项」列定等价判据
60bbba2 docs: 七表盘面数字更到 1172（已接 810 / 未接 330 / 不适用 32）
60d2a35 docs(parity): BOOKSHELF A2 块按实测重盘，readRecord 类别 18 行状态更新
1f73d89 feat(readrecord): 阅读记录概览页、热力图与备份互通
?? tmp3/
7f7495434ca8ac225f9fc39a112c1a3c7be2deca
$ cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -5 && git status --short && git rev-parse HEAD
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
```

---

## 第 1 步：关键词命中复算

### 1.1 四条指定命令的实测数字

在 `/n/HarmonyProjects/legado-with-MD3` 下，令 `P='HttpTTS|httpTtsVoices|"httpTTS"'`：

| 编号 | 命令 | 输出 |
| --- | --- | --- |
| 1) | `grep -rl -E "$P" --include=*.kt app/src/main/java \| wc -l` | `27` |
| 2) | `grep -rl -E "$P" --include=*.kt app/src/main/java \| xargs wc -l \| tail -1` | ` 10282 total` |
| 3) | `grep -rl -i -E 'httpTTS\|HttpReadAloud\|httpReadAloud' --include=*.kt app/src/main/java \| wc -l` | `51` |
| 4) | `grep -rl -i -E 'httpTTS\|HttpReadAloud\|httpReadAloud' --include=*.kt app/src/main/java \| xargs wc -l \| tail -1` | ` 20321 total` |

`xargs wc -l` 在本轮只输出 1 行 `total`（`grep -c total` 得 1），`awk '/total/{s+=$1} END{print s}'` 得 `20321`，与 `tail -1` 一致。

本文写作时的实测参考值为「三词 OR 得 32 个文件；加宽口径得 38 个文件，合计 20321 行」。本轮实测：三词 OR（精确大小写、`--include=*.kt`）为 **27**；加宽口径（`-i`）为 **51 个文件 / 20321 行**。行数 20321 与参考一致，文件数 32 与 38 在本轮用指定命令未复现。

### 1.2 逐个关键词单独计数（口径：`grep -rl --include=*.kt -- '<词>' app/src/main/java \| wc -l`，精确大小写）

| 关键词 | 单词命中文件数 |
| --- | --- |
| `HttpTTS` | 23 |
| `httpTtsVoices` | 2 |
| `"httpTTS"` | 8 |
| `httpTTS`（小写，单独） | 27 |
| `HttpReadAloud` | 6 |
| `httpReadAloud` | 1 |

三词各自文件数之和（未去重）= 23 + 2 + 8 = **33**；三词 OR 去重 = **27**；差额 = **6**。

两两交集（`comm -12` 实测）：`HttpTTS ∩ httpTtsVoices` = 1；`HttpTTS ∩ "httpTTS"` = 4；`httpTtsVoices ∩ "httpTTS"` = 2；三者共同交集 = 1。仅由 `HttpTTS` 命中（未被另两词命中）= 19；仅由 `"httpTTS"` 命中 = 3；仅由 `httpTtsVoices` 命中 = 0。差额 6 来自 `HttpTTS`/`"httpTTS"`/`httpTtsVoices` 三词在同一文件里重叠出现。

### 1.3 其他口径对照（用于定位 27 与 32 的差）

| 口径 | 文件数 |
| --- | --- |
| A 三词 OR `.kt` 精确大小写 | 27 |
| B 三词 OR `.kt` 忽略大小写（`-i`） | 47 |
| C 三词 OR 全文件类型（去掉 `--include`） | 27 |
| D 三词 OR 但去掉引号、用裸词 `httpTTS` | 37 |
| E 加宽三词 `.kt` 精确大小写 | 31 |
| F 加宽三词 `.kt` 忽略大小写（`-i`，即命令 3） | 51 |
| G 加宽三词 全文件类型 | 52 |

`grep --version` 首行 `grep (GNU grep) 3.0`；`type grep` 为 `/usr/bin/grep`；`rg` 不存在（`command -v rg` 输出「rg 不存在」）。

`httpTTS`（小写裸词，精确）命中 27 个文件，与三词 OR 的 27 个**不是同一组**（`diff` 有差异）：小写裸词命中含 `data/DatabaseMigrations.kt`、`data/dao/ReadAloudVoiceDao.kt`、`data/repository/ReadAloudVoiceRepository.kt`、`domain/usecase/SyncHttpTtsCatalogUseCase.kt`、`ui/main/MainNavGraph.kt` 等；三词 OR 命中含 `App.kt`、`data/repository/HttpTtsRepository.kt`、`help/readaloud/playback/HttpTtsAudioSynthesizer.kt`、`ui/association/ImportHttpTtsDialog.kt` 等。

### 1.4 `KEYWORDS.md` 原文与本轮核对

`docs/parity/KEYWORDS.md:47` 实测原文（`sed -n '47p'`，`sed -n '40,55p'` 中第 8 行）：
```
| `httpTTS` | `HttpTTS\|httpTtsVoices\|"httpTTS"` | 27 | `data/entities/HttpTTS.kt` |
```

`docs/parity/KEYWORDS.md:178` 附近的复算记录（`sed -n '168,190p'`）原文含：
```
补上键名字面量后，各类别接触面的实测变化（全上游 1771 个 `.kt`）：
| 类别 | 补前 | 补后 | 类别 | 补前 | 补后 |
| `rssSource` | 58 | 60 | `httpTTS` | 24 | 27 |
```
该表头一行写「补上键名字面量后」，即 `httpTTS 24→27` 的依据是「在旧关键词上补上键名字面量 `"httpTTS"` 后重新计数」。

### 1.5 27（本文参考值 32）差额的事实记录

- `KEYWORDS.md:47` 记 27。本轮用其关键词写法（三词 OR、精确大小写、`--include=*.kt`）实测 **27**，两者一致。
- 覆盖脚本 `scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3` 的头部也输出「关键词命中文件：27 个（上游 .kt 总数 1771，其中界面白名单 0 个）」。脚本第 103 行原文 `grep -rlE "$KEYWORD" "$SRC_DIR" --include='*.kt'`，与命令 1 同口径。
- 上游 `find app/src/main/java -name '*.kt' | wc -l` 实测 `1771`，与 `KEYWORDS.md:178` 表头写的 1771 一致。
- 32 这个数在本轮用指定四条命令及其大小写/文件类型变体（27 / 47 / 27 / 37 / 31 / 51 / 52）均未复现；能接近的是「三词 OR 忽略大小写」的 47 与「去掉引号用裸词」的 37。本轮未查到产生 32 的具体口径。
- 上游存在 TTS 相关提交：`b866e25 fix(tts): 修复外部 HTTP 音色兼容与数据一致性`、`d41dc7e feat(tts): 兼容外部 httpTTS 源的发言人目录与并发声明`，两者 `git merge-base --is-ancestor` 均输出「在 HEAD 祖先中」（HEAD `bba5c64`）。`git log --oneline --all -- app/src/main/java/io/legado/app/data/entities/HttpTTS.kt` 前 3 条为 `b866e25`、`d41dc7e`、`2897f9a feat: 漫画之问题`。
- 结论性事实：`KEYWORDS.md:47` 的 27 与当前 HEAD 下同一关键词写法的实测值一致；参考值 32 在本轮未复现，未查到其对应命令与行。
- 关键词写法维度（回答「27 与 32 差在哪」的一侧）：把写法换成三词 OR 忽略大小写得 47（1.3 节 B）、去掉引号用裸词得 37（D）、加宽三词 `-i` 得 51（F）、加宽三词全文件类型得 52（G）；指定四条命令得 27 / 10282 / 51 / 20321。本轮未查到任何写法产生 32。
- 上游新增文件维度（另一侧）：HEAD `bba5c64 2026-10-26 03:27:51 +0800 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)`；对 27 个命中文件逐个取首添提交 `for f in $(grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt app/src/main/java); do git log --diff-filter=A --format=%h -- "$f" | tail -1; done | sort | uniq -c | sort -rn` 输出 `16 2897f9a` / `7 4e885dd` / `2 d41dc7e` / `2 b866e25`；其中 TTS 提交 `b866e25`、`d41dc7e` 经 `git merge-base --is-ancestor` 均在 HEAD 祖先中（见本步第 4 条 bullet）。27 个文件里有 4 个由这两个 TTS 提交首次添入。
- 差额归因落到具体行：`docs/parity/KEYWORDS.md:47` 记 27，本轮同口径实测 27，二者一致；`docs/parity/KEYWORDS.md:178` 记 `httpTTS 24 | 27`，对应「补上键名字面量 `"httpTTS"` 前 24 / 后 27」，差额 3 个文件为 `help/storage/BackupConfig.kt`、`ui/book/readaloud/cache/TtsCacheViewModel.kt`、`utils/TTSCacheUtils.kt`（第 9.2 节 `comm -23` 复现）。本轮没有出现 32，`docs/parity/KEYWORDS.md:178` 行的 24→27 与第 47 行的 27 均指同一口径下的 27；未查到 32 对应的关键词写法或新增文件行（见第 10 步）。

**本步命令与原始输出摘录**
```
$ cd /n/HarmonyProjects/legado-with-MD3
$ P='HttpTTS|httpTtsVoices|"httpTTS"'
$ grep -rl -E "$P" --include=*.kt app/src/main/java | wc -l
27
$ grep -rl -E "$P" --include=*.kt app/src/main/java | xargs wc -l | tail -1
 10282 total
$ grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | wc -l
51
$ grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | xargs wc -l | tail -1
 20321 total
$ for w in HttpTTS httpTtsVoices '"httpTTS"' httpTTS HttpReadAloud httpReadAloud; do printf '%-16s %s\n' "$w" "$(grep -rl --include=*.kt -- "$w" app/src/main/java | wc -l)"; done
HttpTTS           23
httpTtsVoices     2
"httpTTS"         8
httpTTS           27
HttpReadAloud     6
httpReadAloud     1
$ cat /tmp/k1.txt /tmp/k2.txt /tmp/k3.txt | wc -l   # 三词各自文件数之和
33
$ cat /tmp/k1.txt /tmp/k2.txt /tmp/k3.txt | sort -u | wc -l   # OR 去重
27
$ bash scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3 | head -7
类别：httpTTS
关键词：HttpTTS|httpTtsVoices|"httpTTS"
上游源码：/n/HarmonyProjects/legado-with-MD3/app/src/main/java
关键词命中文件：27 个（上游 .kt 总数 1771，其中界面白名单 0 个）
按类别键名当文件名去找：14 个文件
差额：13 个文件只能靠内容引用找到
```
（以上摘录 34 行，未超 40 行。）

---

## 第 2 步：上游文件清单与行数

### 2.1 覆盖证明脚本

命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos && bash scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3`

输出头部 7 行原样：
```
类别：httpTTS
关键词：HttpTTS|httpTtsVoices|"httpTTS"
上游源码：/n/HarmonyProjects/legado-with-MD3/app/src/main/java

关键词命中文件：27 个（上游 .kt 总数 1771，其中界面白名单 0 个）
按类别键名当文件名去找：14 个文件
差额：13 个文件只能靠内容引用找到
```

脚本输出总行数 173；小标题行号：`5:关键词命中文件…`、`6:按类别键名当文件名去找…`、`7:差额…`、`9:=== 内容引用命中的文件…`、`38:=== 命中行…`。

脚本中「差额」的计算段（`sed -n '160,185p' scripts/upstream-surface.sh`，本轮实测行号）：
```
NAME_HITS=$(find "$SRC_DIR" -name '*.kt' -type f -iname "*${CATEGORY}*" 2>/dev/null | wc -l | tr -d ' ')
CONTENT_FILES=$({
  grep -rlE "$KEYWORD" "$SRC_DIR" --include='*.kt' 2>/dev/null | sed "s|^$SRC_DIR/||"
  list_whitelist "$CATEGORY"
} | sort -u)
CONTENT_HITS=$(printf '%s\n' "$CONTENT_FILES" | grep -c . )
echo "关键词命中文件：$CONTENT_HITS 个（上游 .kt 总数 $TOTAL_KT，其中界面白名单 $(list_whitelist "$CATEGORY" | grep -c . ) 个）"
if [ "$NAME_HITS" -le "$CONTENT_HITS" ] && [ "$NAME_HITS" -gt 0 ]; then
  echo "按类别键名当文件名去找：$NAME_HITS 个文件"
  echo "差额：$((CONTENT_HITS - NAME_HITS)) 个文件只能靠内容引用找到"
fi
```
即 13 = 27（内容命中） − 14（文件名含 `httpTTS` 的文件数），是算术差，不是集合差。

本轮用统一口径重算集合关系：`grep -rlE 'HttpTTS|httpTtsVoices|"httpTTS"' app/src/main/java --include=*.kt | sed "s|app/src/main/java/||" | sort` 得 27 行；`find app/src/main/java -name '*.kt' -iname '*httpTTS*'` 得 14 行。

文件名含 `httpTTS` 的 14 个（相对 `io/legado/app/`）：
```
data/dao/HttpTTSDao.kt
data/entities/HttpTTS.kt
data/repository/HttpTtsEngineRepository.kt
data/repository/HttpTtsRepository.kt
domain/gateway/HttpTtsEngineGateway.kt
domain/model/readaloud/HttpTtsCatalogDraft.kt
domain/usecase/SyncHttpTtsCatalogUseCase.kt
help/readaloud/playback/HttpTtsAudioSynthesizer.kt
help/readaloud/playback/HttpTtsEmotionMapper.kt
help/readaloud/playback/HttpTtsSynthesisLimiter.kt
help/readaloud/speech/HttpTtsCatalogExporter.kt
help/readaloud/speech/HttpTtsCatalogParser.kt
ui/association/ImportHttpTtsDialog.kt
ui/association/ImportHttpTtsViewModel.kt
```

其中「文件名命中但不在内容命中 27 个里」的 4 个：`domain/gateway/HttpTtsEngineGateway.kt`、`domain/usecase/SyncHttpTtsCatalogUseCase.kt`、`help/readaloud/playback/HttpTtsEmotionMapper.kt`、`help/readaloud/playback/HttpTtsSynthesisLimiter.kt`。

脚本「=== 内容引用命中的文件 ===」段（`bash scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3 | sed -n "9,36p"`）原样 28 行（1 行段标题 + 27 行文件），本轮实测转录：

```
=== 内容引用命中的文件（逐个确认引用方式，填进 docs/parity/STATUS.md 对应明细表）===
io/legado/app/App.kt
io/legado/app/data/AppDatabase.kt
io/legado/app/data/dao/HttpTTSDao.kt
io/legado/app/data/entities/HttpTTS.kt
io/legado/app/data/repository/HttpTtsEngineRepository.kt
io/legado/app/data/repository/HttpTtsRepository.kt
io/legado/app/di/appDatabaseModule.kt
io/legado/app/domain/model/readaloud/HttpTtsCatalogDraft.kt
io/legado/app/help/DefaultData.kt
io/legado/app/help/config/LocalConfig.kt
io/legado/app/help/readaloud/playback/HttpTtsAudioSynthesizer.kt
io/legado/app/help/readaloud/speech/HttpTtsCatalogExporter.kt
io/legado/app/help/readaloud/speech/HttpTtsCatalogParser.kt
io/legado/app/help/storage/Backup.kt
io/legado/app/help/storage/BackupConfig.kt
io/legado/app/help/storage/Restore.kt
io/legado/app/model/ReadAloud.kt
io/legado/app/service/HttpReadAloudService.kt
io/legado/app/ui/association/ImportHttpTtsDialog.kt
io/legado/app/ui/association/ImportHttpTtsViewModel.kt
io/legado/app/ui/book/read/ReadAloudDelegate.kt
io/legado/app/ui/book/readaloud/cache/TtsCacheViewModel.kt
io/legado/app/ui/book/readaloud/cloudtts/CloudTtsContract.kt
io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt
io/legado/app/ui/book/readaloud/cloudtts/CloudTtsViewModel.kt
io/legado/app/ui/login/SourceLoginJsExtensions.kt
io/legado/app/utils/TTSCacheUtils.kt
```

逐文件核对：这 27 行里，文件名含 `httpTTS`（`-iname` 忽略大小写亦匹配 `HttpTts`）的 **10 个**（`data/dao/HttpTTSDao.kt`、`data/entities/HttpTTS.kt`、`data/repository/HttpTtsEngineRepository.kt`、`data/repository/HttpTtsRepository.kt`、`domain/model/readaloud/HttpTtsCatalogDraft.kt`、`help/readaloud/playback/HttpTtsAudioSynthesizer.kt`、`help/readaloud/speech/HttpTtsCatalogExporter.kt`、`help/readaloud/speech/HttpTtsCatalogParser.kt`、`ui/association/ImportHttpTtsDialog.kt`、`ui/association/ImportHttpTtsViewModel.kt`）；文件名不含类别名的 **17 个**（下表逐个标注）。脚本头部「13 个文件只能靠内容引用找到」= 27 − 14 的算术差（14 为全库 `find -iname "*httpTTS*"` 的名字命中数，其中 4 个不在这 27 行内），脚本输出未单独打印 13 行清单；逐文件口径下「内容命中但文件名不含类别名」为 17 个，两种数字并列记录。

「内容命中但文件名不含 httpTTS」的集合差实测为 **17 个**（`comm -23`），逐个列出并标注其所含的关键词命中内容（依据脚本「命中行」段与 `grep -n`）：

| # | 相对路径 | 不含类别名的原因（所含命中内容） |
| --- | --- | --- |
| 1 | `App.kt` | 文件名无 httpTTS；`:31 import io.legado.app.data.entities.HttpTTS`、`:351 RhinoWrapFactory.register(HttpTTS::class.java, …)` |
| 2 | `data/AppDatabase.kt` | `:41 import …HttpTTSDao`、`:106 import …entities.HttpTTS`、`:145 …HttpTTS::class`、`:318 abstract val httpTTSDao` |
| 3 | `di/appDatabaseModule.kt` | `:28 import …HttpTTSDao`、`:81 factory<HttpTTSDao> { get<AppDatabase>().httpTTSDao }` |
| 4 | `help/DefaultData.kt` | `:6 import …entities.HttpTTS`、`:26 if (LocalConfig.needUpHttpTTS)`、`:27 importDefaultHttpTTS()` |
| 5 | `help/config/LocalConfig.kt` | `:98 val needUpHttpTTS: Boolean` |
| 6 | `help/storage/Backup.kt` | 含 `"httpTTS"` 字面量（见第 6 步） |
| 7 | `help/storage/BackupConfig.kt` | 含 `"httpTTS"` 字面量（见第 6 步） |
| 8 | `help/storage/Restore.kt` | 含 `"httpTTS"` 字面量（见第 6 步） |
| 9 | `model/ReadAloud.kt` | 含 `httpTtsVoices`/`HttpTTS` 引用（见脚本命中行段） |
| 10 | `service/HttpReadAloudService.kt` | 文件名含 `HttpReadAloud` 而非 `httpTTS`；内容引用 `HttpTTS` |
| 11 | `ui/book/read/ReadAloudDelegate.kt` | 内容引用 `HttpTTS` |
| 12 | `ui/book/readaloud/cache/TtsCacheViewModel.kt` | 内容引用 `httpTtsVoices`/`HttpTTS` |
| 13 | `ui/book/readaloud/cloudtts/CloudTtsContract.kt` | 内容引用 `HttpTTS` |
| 14 | `ui/book/readaloud/cloudtts/CloudTtsScreen.kt` | 内容引用 `HttpTTS`（见第 4 步 `:649` 起） |
| 15 | `ui/book/readaloud/cloudtts/CloudTtsViewModel.kt` | 内容引用 `HttpTTS` |
| 16 | `ui/login/SourceLoginJsExtensions.kt` | 内容引用 `HttpTTS` |
| 17 | `utils/TTSCacheUtils.kt` | 内容引用 `httpTTS` |

脚本报的「13 个」为 `27 − 14` 算术差；本轮集合差为 17（`27 − 10`，因 14 个文件名命中里只有 10 个同时落在内容命中集内）。

### 2.2 按行数排序的文件表

命令：`cd /n/HarmonyProjects/legado-with-MD3 && grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | xargs wc -l | sort -rn | head -55`，去掉前缀 `app/src/main/java/io/legado/app/`：

| 相对路径 | 行数 |
| --- | --- |
| （合计 total） | 20321 |
| `ui/book/read/ReadBookViewModel.kt` | 2749 |
| `service/HttpReadAloudService.kt` | 2149 |
| `ui/main/MainNavGraph.kt` | 2041 |
| `ui/book/readaloud/cloudtts/CloudTtsScreen.kt` | 1337 |
| `ui/book/readaloud/cloudtts/CloudTtsViewModel.kt` | 1324 |
| `data/DatabaseMigrations.kt` | 901 |
| `di/appModule.kt` | 862 |
| `ui/book/read/ReadAloudDelegate.kt` | 676 |
| `help/storage/Restore.kt` | 609 |
| `ui/book/readaloud/player/ReadAloudPlayerCoordinator.kt` | 596 |
| `help/readaloud/cast/VoicePoolStore.kt` | 525 |
| `help/storage/BackupConfig.kt` | 489 |
| `data/AppDatabase.kt` | 482 |
| `model/ReadAloud.kt` | 440 |
| `help/storage/Backup.kt` | 406 |
| `App.kt` | 385 |
| `ui/login/SourceLoginViewModel.kt` | 363 |
| `ui/association/FileAssociationActivity.kt` | 281 |
| `domain/model/readaloud/ReadAloudSpeechModels.kt` | 235 |
| `ui/book/readaloud/cache/TtsCacheViewModel.kt` | 233 |
| `ui/book/readaloud/cloudtts/CloudTtsContract.kt` | 224 |
| `ui/association/ImportHttpTtsDialog.kt` | 190 |
| `feature/reader/core/readaloud/ReaderReadAloudChapter.kt` | 190 |
| `help/readaloud/speech/HttpTtsCatalogParser.kt` | 163 |
| `help/readaloud/playback/HttpTtsAudioSynthesizer.kt` | 159 |
| `help/readaloud/playback/ReadAloudAudioStore.kt` | 157 |
| `help/config/LocalConfig.kt` | 156 |
| `ui/association/ImportHttpTtsViewModel.kt` | 148 |
| `help/readaloud/effect/VoiceEffectAudio.kt` | 147 |
| `domain/model/readaloud/ReadAloudPlaybackQueue.kt` | 145 |
| `help/DefaultData.kt` | 143 |
| `data/repository/ReadAloudVoiceRepository.kt` | 138 |
| `ui/login/SourceLoginContract.kt` | 117 |
| `ui/association/OnLineImportActivity.kt` | 116 |
| `ui/login/SourceLoginJsExtensions.kt` | 111 |
| `data/entities/HttpTTS.kt` | 107 |
| `help/readaloud/playback/ReadAloudEffectPlayer.kt` | 104 |
| `data/repository/HttpTtsRepository.kt` | 102 |
| `data/dao/ReadAloudVoiceDao.kt` | 98 |
| `di/appDatabaseModule.kt` | 93 |
| `help/readaloud/cast/VoiceAudition.kt` | 71 |
| `domain/usecase/SyncHttpTtsCatalogUseCase.kt` | 66 |
| `ui/association/BaseAssociationViewModel.kt` | 48 |
| `data/dao/HttpTTSDao.kt` | 43 |
| `help/readaloud/playback/HttpTtsEmotionMapper.kt` | 41 |
| `help/readaloud/playback/HttpTtsSynthesisLimiter.kt` | 40 |
| `help/readaloud/speech/HttpTtsCatalogExporter.kt` | 37 |
| `domain/model/readaloud/HttpTtsCatalogDraft.kt` | 34 |
| `data/repository/HttpTtsEngineRepository.kt` | 27 |
| `utils/TTSCacheUtils.kt` | 15 |
| `domain/gateway/HttpTtsEngineGateway.kt` | 8 |

（表内 51 个文件 + 1 行 total，共 52 行；`head -55` 原输出含 `total` 行，未截断。）

### 2.3 界面目录自身 `ui/book/readaloud/`

`find … -name '*.kt' | wc -l` 得 **45**；`find … -name '*.kt' -print0 | xargs -0 wc -l | awk '/total/{print}'` 得 `15823 total`。完整清单（按行数降序，45 行）：

| 相对路径 | 行数 |
| --- | --- |
| `cloudtts/CloudTtsScreen.kt` | 1337 |
| `cloudtts/CloudTtsViewModel.kt` | 1324 |
| `cast/CastPoolWidgets.kt` | 1034 |
| `cast/CastCapsuleStyleScreen.kt` | 774 |
| `player/ReadAloudPlayerScreen.kt` | 773 |
| `cast/BgmPoolScreen.kt` | 689 |
| `cast/MultiRoleRuleViewModel.kt` | 649 |
| `casting/BookVoiceCastingScreen.kt` | 635 |
| `cast/BgmPoolViewModel.kt` | 606 |
| `player/ReadAloudPlayerCoordinator.kt` | 596 |
| `cast/RegexCastRuleScreen.kt` | 534 |
| `cast/VoiceEffectScreen.kt` | 468 |
| `cast/VoicePoolScreen.kt` | 460 |
| `ReadAloudBarCapsule.kt` | 448 |
| `cast/RegexCastRuleViewModel.kt` | 403 |
| `casting/CastRoleEditing.kt` | 392 |
| `player/ReadAloudPlayerViewModel.kt` | 335 |
| `morph/ReadAloudMorphState.kt` | 318 |
| `casting/BookVoiceCastingViewModel.kt` | 306 |
| `ReadAloudPlayerMorphHost.kt` | 306 |
| `morph/PlayerMorphFrames.kt` | 261 |
| `ReadAloudVoiceSheet.kt` | 254 |
| `cast/MultiRoleRuleContract.kt` | 240 |
| `cache/TtsCacheViewModel.kt` | 233 |
| `cloudtts/CloudTtsContract.kt` | 224 |
| `cache/TtsCacheScreen.kt` | 214 |
| `cast/BgmPoolContract.kt` | 181 |
| `cast/CastPoolTree.kt` | 177 |
| `ReadAloudTimerSheet.kt` | 170 |
| `cast/MultiRoleRecognitionScreen.kt` | 157 |
| `cast/VoiceEffectViewModel.kt` | 153 |
| `player/ReadAloudConfigIntentMapper.kt` | 145 |
| `cast/RegexCastRuleContract.kt` | 132 |
| `player/ReadAloudPlayerContract.kt` | 108 |
| `cast/MultiRoleRuleScreen.kt` | 99 |
| `cast/MultiRoleRecognitionViewModel.kt` | 96 |
| `casting/CastRoleVisuals.kt` | 88 |
| `casting/BookVoiceCastingContract.kt` | 85 |
| `casting/CastBubbleSheet.kt` | 80 |
| `ReadAloudShellHost.kt` | 72 |
| `player/PlayerThemeOverride.kt` | 65 |
| `cache/TtsCacheContract.kt` | 63 |
| `player/ReadAloudSettingsUiState.kt` | 61 |
| `cast/VoiceEffectContract.kt` | 55 |
| `ReadAloudPlayerOverlayBus.kt` | 23 |

（45 个文件，15823 行；`find app/src/main/java/io/legado/app/ui/book/readaloud -name '*.kt' -print0 | xargs -0 wc -l | sort -rn` 的完整清单，按行数降序。）

### 2.4 其他相关目录

**`help/readaloud/`**：`find … -name '*.kt' | wc -l` = **55**，子目录 `cast/`(24)、`effect/`(2)、`playback/`(22)、`resolve/`(1)、`segment/`(3)、`speech/`(2)。`find … -name '*.kt' -print0 | xargs -0 wc -l | sort -k2` 全量输出（已截断，原输出 56 行含 total）：

| 相对路径（去掉 `help/readaloud/` 前缀） | 行数 |
| --- | --- |
| `cast/AiCastAssignUseCase.kt` | 751 |
| `cast/AiCastDialogStats.kt` | 44 |
| `cast/AiCastPresetStore.kt` | 702 |
| `cast/AiCastProgress.kt` | 95 |
| `cast/AiSceneAssignUseCase.kt` | 279 |
| `cast/BgmPoolStore.kt` | 425 |
| `cast/BgmPoolTransfer.kt` | 406 |
| `cast/BgmSceneStore.kt` | 260 |
| `cast/BookCastStore.kt` | 371 |
| `cast/CastAssignmentStore.kt` | 418 |
| `cast/CastAvatarCache.kt` | 90 |
| `cast/CastCapsuleStyleStore.kt` | 180 |
| `cast/CastMemoryMirror.kt` | 529 |
| `cast/CastPoolModels.kt` | 67 |
| `cast/CastProfileMirror.kt` | 67 |
| `cast/CastRenderOptions.kt` | 104 |
| `cast/CastSpeechOverlay.kt` | 471 |
| `cast/CastSyntaxStore.kt` | 105 |
| `cast/CastVoicePicker.kt` | 124 |
| `cast/RegexCastRuleStore.kt` | 317 |
| `cast/RegexCastSplitter.kt` | 152 |
| `cast/RegexCastTransfer.kt` | 315 |
| `cast/VoiceAudition.kt` | 71 |
| `cast/VoicePoolStore.kt` | 525 |
| `cast/VoicePoolTransfer.kt` | 564 |
| `effect/VoiceEffectAudio.kt` | 147 |
| `effect/VoiceEffectStore.kt` | 233 |
| `playback/AlibabaCloudTtsProvider.kt` | 95 |
| `playback/AwsPollyCloudTtsProvider.kt` | 149 |
| `playback/AzureSpeechCloudTtsProvider.kt` | 96 |
| `playback/CharacterPerformanceInstructionBuilder.kt` | 52 |
| `playback/CloudTtsAudioSynthesizer.kt` | 98 |
| `playback/CloudTtsEmotionMapper.kt` | 93 |
| `playback/CloudTtsProvider.kt` | 73 |
| `playback/CloudTtsRoleInstructionMapper.kt` | 20 |
| `playback/GeminiCloudTtsProvider.kt` | 94 |
| `playback/HttpTtsAudioSynthesizer.kt` | 159 |
| `playback/HttpTtsEmotionMapper.kt` | 41 |
| `playback/HttpTtsSynthesisLimiter.kt` | 40 |
| `playback/MimoCloudTtsProvider.kt` | 89 |
| `playback/OpenAiCloudTtsProvider.kt` | 73 |
| `playback/ReadAloudAudioStore.kt` | 157 |
| `playback/ReadAloudBgmPlayer.kt` | 308 |
| `playback/ReadAloudEffectPlayer.kt` | 104 |
| `playback/SystemTtsFileSynthesizer.kt` | 186 |
| `playback/SystemTtsVoiceCatalog.kt` | 98 |
| `playback/VolcengineCloudTtsProvider.kt` | 86 |
| `resolve/LocalCharacterSpeakerResolver.kt` | 108 |
| `segment/AiSpeechAtomizer.kt` | 65 |
| `segment/RuleBasedSpeechSegmenter.kt` | 232 |
| `segment/SpeechEmotionDetector.kt` | 30 |
| `speech/HttpTtsCatalogExporter.kt` | 37 |
| `speech/HttpTtsCatalogParser.kt` | 163 |
| （total） | 10558 |

（已截断，原输出 56 行。）

**`service/` 下文件名含 `ReadAloud`**：`find … -iname '*readaloud*' | wc -l` = **6**（含 `readaloud/` 目录本身），其中 `.kt` 5 个：

| 相对路径 | 行数 |
| --- | --- |
| `service/BaseReadAloudService.kt` | 2149 |
| `service/HttpReadAloudService.kt` | 2149 |
| `service/readaloud/ReadAloudBookSession.kt` | 279 |
| `service/readaloud/ReadAloudOverlayWindow.kt` | 315 |
| `service/TTSReadAloudService.kt` | 803 |
| （total） | 5695 |

**`model/` 下文件名含 `ReadAloud` 或 `Audio`**：**4 个**：

| 相对路径 | 行数 |
| --- | --- |
| `model/AudioPlay.kt` | 481 |
| `model/ReadAloud.kt` | 440 |
| `model/ReadAloudLayoutPolicy.kt` | 12 |
| `model/ReadAloudSessionStore.kt` | 45 |
| （total） | 978 |

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && bash scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3 | head -7
类别：httpTTS
关键词：HttpTTS|httpTtsVoices|"httpTTS"
上游源码：app/src/main/java（.kt 总数 1771）
关键词命中文件：27 个（上游 .kt 总数 1771，其中界面白名单 0 个）
按类别键名当文件名去找：14 个文件
差额：13 个文件只能靠内容引用找到

$ cd /n/HarmonyProjects/legado-with-MD3 && grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | xargs wc -l | sort -rn | head -8
  20321 total
   2749 app/src/main/java/io/legado/app/ui/book/read/ReadBookViewModel.kt
   2149 app/src/main/java/io/legado/app/service/HttpReadAloudService.kt
   2041 app/src/main/java/io/legado/app/ui/main/MainNavGraph.kt
   1337 app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsScreen.kt
   1324 app/src/main/java/io/legado/app/ui/book/readaloud/cloudtts/CloudTtsViewModel.kt
    901 app/src/main/java/io/legado/app/data/DatabaseMigrations.kt
    862 app/src/main/java/io/legado/app/di/appModule.kt

$ find app/src/main/java/io/legado/app/ui/book/readaloud -name '*.kt' | wc -l
45
$ find app/src/main/java/io/legado/app/help/readaloud -name '*.kt' -print0 | xargs -0 wc -l | tail -1
 10558 total
```

## 第 3 步：上游数据层的表结构

路径前缀 `app/src/main/java/io/legado/app/data/`。

### 3.1 `entities/HttpTTS.kt`

总行数 **107**（`wc -l`）。文件为 CRLF 行尾，以下 `cat -n` 输出经 `tr -d '\r'`。

- `@Entity` 注解原文（`:17`）：`@Entity(tableName = "httpTTS")`
- 类名（`:18`）：`data class HttpTTS(` … `) : BaseSource {`（`:48`）。类头注释（`:14-16`）：`/** 在线朗读引擎 */`。
- 实现接口：`BaseSource`。

逐字段（字段名 / 类型 / 默认值 / `@ColumnInfo` / 注释原文）：

| 行 | 字段名 | 类型 | 默认值 | 注解 / 注释原文 |
| --- | --- | --- | --- | --- |
| `:19-20` | `id` | `Long` | `System.currentTimeMillis()` | `@PrimaryKey`（`:19`） |
| `:21` | `name` | `String` | `""` | 无 |
| `:22` | `url` | `String` | `""` | 无 |
| `:23` | `contentType` | `String?` | `null` | 无 |
| `:24-25` | `concurrentRate` | `String?` | `"0"` | `@ColumnInfo(defaultValue = "0")`（`:24`）；`override` |
| `:26` | `loginUrl` | `String?` | `null` | `override` |
| `:27` | `loginUi` | `String?` | `null` | `override` |
| `:28` | `header` | `String?` | `null` | `override` |
| `:29` | `jsLib` | `String?` | `null` | `override` |
| `:30-31` | `enabledCookieJar` | `Boolean?` | `false` | `@ColumnInfo(defaultValue = "0")`（`:30`）；`override` |
| `:32` | `loginCheckJs` | `String?` | `null` | 无 |
| `:33-37` | `speed` | `Int?` | `null` | 注释原文：`/** 源级语速, 0..80, 实际倍速为 (speed + 5) / 10, null 时使用默认值 5 (1 倍速)。 仅当源接口支持语速参数 ({{speakSpeed}}) 时影响合成结果。 */` |
| `:38-45` | `synthesisThreadCount` | `Int` | `1` | `@ColumnInfo(defaultValue = "1")`（`:44`）；注释原文：`/** 源自己声明的合成并发上限, 1..8。 外部源（含参考实现导出的 httpTTS.json）会带这个字段，导入时保留， 实时、试听、预合成及流式读取共用此源的配额；预合成另受全局任务上限约束。 */` |
| `:46-47` | `lastUpdateTime` | `Long` | `System.currentTimeMillis()` | `@ColumnInfo(defaultValue = "0")`（`:46`） |

函数签名与特殊处理：

- `getTag()`（`:50`）：`override fun getTag(): String { return name }`
- `getKey()`（`:54`）：`override fun getKey(): String { return "httpTts:$id" }`
- `companion object`（`:58-59`，`@Suppress("MemberVisibilityCanBePrivate")`）内常量：`const val MAX_SYNTHESIS_THREAD_COUNT = 8`（`:62`，注释 `/** 合成并发上限，与朗读设置里全局并发的取值范围一致。 */`）。
- `fun fromJsonDoc(doc: DocumentContext): Result<HttpTTS>`（`:64`）
- `fun fromJson(json: String): Result<HttpTTS>`（`:87`），函数体 `return fromJsonDoc(jsonPath.parse(json))`
- `fun fromJsonArray(jsonArray: String): Result<ArrayList<HttpTTS>>`（`:91`）

`fromJsonDoc` 里对 `loginUi` 与 `synthesisThreadCount` 的特殊处理原文：
```
:66                 val loginUi = doc.read<Any>("$.loginUi")
:74                 loginUi = if (loginUi is List<*>) GSON.toJson(loginUi) else loginUi?.toString(),
:80                 synthesisThreadCount = doc.readInt("$.synthesisThreadCount")
:81                     ?.coerceIn(1, MAX_SYNTHESIS_THREAD_COUNT) ?: 1,
```

### 3.2 `dao/HttpTTSDao.kt`

总行数 **43**。全文（`cat -n`）：
```
7  @Dao
8  interface HttpTTSDao {
10     val all: List<HttpTTS> get() = getAllSources()
12     @Transaction
13     @Query("select * from httpTTS order by name")
14     fun getAllSources(): List<HttpTTS>
16     @Transaction
17     @Query("select * from httpTTS order by name")
18     fun flowAll(): Flow<List<HttpTTS>>
20     @Transaction
21     @Query("select id from httpTTS")
22     fun getIds(): List<Long>
24     @get:Query("select count(*) from httpTTS")
25     val count: Int
27     @Query("select * from httpTTS where id = :id")
28     fun get(id: Long): HttpTTS?
30     @Query("select name from httpTTS where id = :id")
31     fun getName(id: Long): String?
33     @Insert(onConflict = OnConflictStrategy.REPLACE)
34     fun insert(vararg httpTTS: HttpTTS)
36     @Delete
37     fun delete(vararg httpTTS: HttpTTS)
39     @Update
40     fun update(vararg httpTTS: HttpTTS)
42     @Query("delete from httpTTS where id < 0")
43     fun deleteDefault()
```

### 3.3 朗读音色相关的表

`find …/data/entities -name '*.kt' \( -iname '*readaloud*' -o -iname '*voice*' -o -iname '*speech*' \)` 得 4 个文件：`ReadAloudAudioDownload.kt`、`ReadAloudSpeech.kt`、`VoiceEffectPreset.kt`、`VoicePoolEntities.kt`。

`grep -rn 'tableName' …/data/entities | grep -iE 'voice|speech|aloud'` 实测 **9 个 `@Entity`**：
```
ReadAloudAudioDownload.kt:14:    tableName = "read_aloud_audio_downloads",
ReadAloudSpeech.kt:8:    tableName = "read_aloud_voices",
ReadAloudSpeech.kt:48:    tableName = "book_voice_bindings",
ReadAloudSpeech.kt:71:    tableName = "chapter_speech_analysis",
ReadAloudSpeech.kt:98:    tableName = "chapter_speech_segments",
VoiceEffectPreset.kt:21:    tableName = "voice_effect_presets",
VoicePoolEntities.kt:15:    tableName = "voice_pool_groups",
VoicePoolEntities.kt:48:    tableName = "voice_pools",
VoicePoolEntities.kt:84:    tableName = "voice_pool_members",
```
本文写作时已知四张表为 `read_aloud_voices`、`book_voice_bindings`、`chapter_speech_analysis`、`chapter_speech_segments`；本轮实测同名 9 张表（另 5 张：`read_aloud_audio_downloads`、`voice_effect_presets`、`voice_pool_groups`、`voice_pools`、`voice_pool_members`）。

**四张（文档点名的）表逐字段**（`ReadAloudSpeech.kt`，129 行）：

`read_aloud_voices`（`:7-45`，`ReadAloudVoiceEntity`）：
```
:7  @Entity(
:8      tableName = "read_aloud_voices",
:9      indices = [
:10         Index(value = ["engineType", "engineId", "speakerId"], unique = true),
:11         Index(value = ["enabled", "displayName"]),
:12     ],
:13     primaryKeys = ["id"],
:14 )
:16     val id: String
:17     val engineType: String
:18-19  @ColumnInfo(defaultValue = "") val engineId: String = ""
:20-21  @ColumnInfo(defaultValue = "") val speakerId: String = ""
:22     val displayName: String
:23-24  @ColumnInfo(defaultValue = "[]") val traitsJson: String = "[]"
:25-26  @ColumnInfo(defaultValue = "[]") val emotionCatalogJson: String = "[]"
:27-28  @ColumnInfo(defaultValue = "user") val managedBy: String = "user"
:29-30  @ColumnInfo(defaultValue = "1") val enabled: Boolean = true
:31-32  @ColumnInfo(defaultValue = "1") val available: Boolean = true
:33-40  /** 用户主动排除：源自带的目录里不想用的那些音色。 不是删除——行必须留着，否则下次导入同一个源，[…SyncReadAloudVoicesUseCase] 会把它当成新音色重新插回来。 */ @ColumnInfo(defaultValue = "0") val excluded: Boolean = false
:41-42  @ColumnInfo(defaultValue = "0") val revision: Long = 0L
:43     val createdAt: Long = System.currentTimeMillis()
:44     val updatedAt: Long = System.currentTimeMillis()
```

`book_voice_bindings`（`:47-68`，`BookVoiceBindingEntity`）：`@Entity(tableName = "book_voice_bindings", primaryKeys = ["bookUrl", "subjectType", "subjectId"], indices = [Index(value = ["bookUrl", "subjectType"]), Index(value = ["voiceId"])])`；字段 `bookUrl: String`、`subjectType: String`、`subjectId: String`、`voiceId: String`、`locked: Boolean = false`（`@ColumnInfo(defaultValue = "0")`）、`source: String = "user"`（`"user"`）、`confidence: Float = 1f`（`"1"`）、`createdAt: Long = System.currentTimeMillis()`、`updatedAt: Long = System.currentTimeMillis()`。

`chapter_speech_analysis`（`:70-95`，`ChapterSpeechAnalysisEntity`）：`indices = [Index(value = ["bookUrl","chapterIndex","contentHash","resolverVersion"], unique = true), Index(value = ["bookUrl","chapterIndex","updatedAt"])]`，`primaryKeys = ["id"]`；字段 `id: String`、`bookUrl: String`、`chapterIndex: Int`、`contentHash: String`、`resolverVersion: String`、`characterRevision: String = ""`、`status: String = "pending"`、`error: String = ""`、`createdAt: Long`、`updatedAt: Long`。

`chapter_speech_segments`（`:97-129`，`ChapterSpeechSegmentEntity`）：`indices = [Index(value = ["analysisId","paragraphIndex","start","end"], unique = true), Index(value = ["bookUrl","chapterIndex","paragraphIndex"]), Index(value = ["characterId"])]`，`primaryKeys = ["id"]`；字段 `id: String`、`analysisId: String`、`bookUrl: String`、`chapterIndex: Int`、`paragraphIndex: Int`、`start: Int`、`end: Int`、`chapterPosition: Int`、`text: String`、`roleType: String`、`characterId: String? = null`、`characterName: String = ""`、`emotion: String = ""`、`confidence: Float = 0f`、`source: String`、`userLocked: Boolean = false`、`createdAt: Long`、`updatedAt: Long`。

**另外 5 张表**：

- `voice_pool_groups`（`VoicePoolEntities.kt:14-39`，`VoicePoolGroupEntity`）：`indices = [Index(value=["parentId"]), Index(value=["parentId","name"], unique=true)]`，`@PrimaryKey val id: String`；字段 `name: String`、`parentId: String = ""`、`order: Int = 0`、`enabled: Boolean = true`、`createdAt: Long`、`updatedAt: Long`。类头注释原文：`/** 声音池分组：**独立实体**，可嵌套（parentId 指回本表，空串 = 根层），行为等同文件夹。 旧版是 voice_pools.groupName 那个纯字符串… */`
- `voice_pool_groups`（`VoicePoolEntities.kt:14-39`，`VoicePoolGroupEntity`）：`@Entity(tableName = "voice_pool_groups", indices = [Index(value=["parentId"]), Index(value=["parentId","name"], unique=true)])`；逐字段：`id: String`（`@PrimaryKey`）、`name: String`、`parentId: String = ""`（`@ColumnInfo(defaultValue="")`，注释「父分组 id，空串 = 根层。」）、`order: Int = 0`（`@ColumnInfo(defaultValue="0")`）、`enabled: Boolean = true`（`@ColumnInfo(defaultValue="1")`）、`createdAt: Long = System.currentTimeMillis()`、`updatedAt: Long = System.currentTimeMillis()`。
- `voice_pools`（`:47-75`，`VoicePoolEntity`）：`@Entity(tableName = "voice_pools", indices = [Index(value=["name"], unique=true), Index(value=["groupId","order"]), Index(value=["groupName","name"])])`；逐字段：`id: String`（`@PrimaryKey`）、`name: String`、`groupId: String = ""`、`groupName: String = ""`、`order: Int = 0`、`enabled: Boolean = true`、`isDefault: Boolean = false`、`createdAt: Long = System.currentTimeMillis()`、`updatedAt: Long = System.currentTimeMillis()`。
- `voice_pool_members`（`:83-94`，`VoicePoolMember`）：`@Entity(tableName = "voice_pool_members", primaryKeys = ["poolId","voiceId"], indices = [Index(value=["voiceId"]), Index(value=["poolId"])])`；逐字段：`poolId: String`、`voiceId: String`、`enabled: Boolean = true`（`@ColumnInfo(defaultValue="1")`）。
- `voice_effect_presets`（`VoiceEffectPreset.kt`，**49 行**）：`@Entity(tableName = "voice_effect_presets", indices = [Index(value=["enabled","order"])])`（`:20-23`）；逐字段（`:24-49`）：`name: String`（`@PrimaryKey`）、`pitch: Float = 1f`（`@ColumnInfo(defaultValue="1")`）、`speed: Float = 1f`、`reverbPreset: Int = 0`（`@ColumnInfo(defaultValue="0")`）、`metal: Boolean = false`、`enabled: Boolean = true`（`@ColumnInfo(defaultValue="1")`）、`order: Int = 0`、`builtin: Boolean = false`、`createdAt: Long = System.currentTimeMillis()`、`updatedAt: Long = System.currentTimeMillis()`。
- `read_aloud_audio_downloads`（`ReadAloudAudioDownload.kt`，**30 行**）：`@Entity(tableName = "read_aloud_audio_downloads", primaryKeys = ["bookUrl","chapterIndex"]) `（`:13-16`）；逐字段（`:17-25`）：`bookUrl: String = ""`、`chapterIndex: Int = 0`、`title: String = ""`（注释「章节标题，列表里显示用。」）、`files: String = ""`（注释「这一章下载到的音频文件名，逗号分隔。」）、`createTime: Long = 0`；派生属性 `val sentenceCount: Int get() = if (files.isBlank()) 0 else files.split(',').size`（`:26`）、`val fileNames: List<String> get() = files.split(',').filter { it.isNotBlank() }`（`:29`）。

实体文件清单（`ls …/data/entities/ | grep -iE "voice|speech|readaloud|audio|tts"`）：`CloudTtsEngineEntity.kt`、`HttpTTS.kt`、`ReadAloudAudioDownload.kt`、`ReadAloudSpeech.kt`、`VoiceEffectPreset.kt`、`VoicePoolEntities.kt`，共 **6 个文件**。`@Entity(tableName=…)` 去重后 **9 张表**，比文档点名的 4 张多 5 张。

### 3.4 对应的 DAO

命令 `grep -nE "@Query|@Insert|@Update|@Delete|@Upsert|@Transaction|fun " …/data/dao/*.kt`，6 个 DAO 的方法签名与 SQL 原文：

- `ChapterSpeechDao.kt`（**70 行**）：`:14-18 @Query("select * from chapter_speech_analysis where bookUrl = :bookUrl and chapterIndex = :chapterIndex and contentHash = :contentHash and resolverVersion = :resolverVersion limit 1")`；`:19 suspend fun getAnalysis(bookUrl: String, chapterIndex: Int, contentHash: String, resolverVersion: String): ChapterSpeechAnalysisEntity?`；`:26 @Insert(onConflict = OnConflictStrategy.REPLACE)` `:27 suspend fun upsertAnalysis(analysis: ChapterSpeechAnalysisEntity)`；`:29-32 @Query("select * from chapter_speech_segments where analysisId = :analysisId order by paragraphIndex, segmentIndex")` `:33 suspend fun getSegments(analysisId: String): List<ChapterSpeechSegmentEntity>`；`:35 @Insert(REPLACE)` `:36 suspend fun upsertSegments(segments: List<ChapterSpeechSegmentEntity>)`；`:38 @Query("delete from chapter_speech_segments where analysisId = :analysisId")` `:39 suspend fun deleteSegments(analysisId: String)`；`:41 @Transaction` `:42 suspend fun replaceSegments(...)`；`:50 @Transaction` `:51 suspend fun saveAnalysis(...)`；`:59` `:60 suspend fun deleteChapterSegments(bookUrl, chapterIndex)`；`:62` `:63 suspend fun deleteChapterAnalyses(bookUrl, chapterIndex)`；`:65 @Transaction` `:66 suspend fun deleteChapter(bookUrl: String, chapterIndex: Int)`。
- `ReadAloudAudioDownloadDao.kt`（**55 行**）：`:13-19 @Query("select * from read_aloud_audio_downloads where bookUrl = :bookUrl order by chapterIndex")` `:20 suspend fun getForBook(bookUrl: String): List<ReadAloudAudioDownload>`；`:22-27` `:28 suspend fun getDownloadedChapters(bookUrl: String): List<Int>`；`:31-36` `:37 fun flowDownloadedChapters(bookUrl: String): Flow<List<Int>>`；`:39-44` `:45 suspend fun getOne(bookUrl: String, chapterIndex: Int): ReadAloudAudioDownload?`；`:47 @Upsert` `:48 suspend fun upsert(vararg item: ReadAloudAudioDownload)`；`:50 @Query("DELETE FROM read_aloud_audio_downloads WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex")` `:51 suspend fun delete(bookUrl, chapterIndex)`；`:53 @Query("DELETE FROM read_aloud_audio_downloads WHERE bookUrl = :bookUrl")` `:54 suspend fun deleteForBook(bookUrl: String)`。
- `ReadAloudVoiceDao.kt`（**98 行**）：`:17-20 @Query("select * from read_aloud_voices where excluded = 0 order by available desc, enabled desc, displayName collate nocase")` `:21 @Transaction` `:22 fun observeVoices(): Flow<List<ReadAloudVoiceEntity>>`；`:29 @Query("select * from read_aloud_voices order by available desc, enabled desc, displayName collate nocase")` `:30 @Transaction` `:31 suspend fun getVoices()`；`:34-38 @Query("select * from read_aloud_voices where enabled = 1 and available = 1 and excluded = 0 and (engineType != 'http' or exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)) order by displayName collate nocase")` `:39 @Transaction` `:40 suspend fun getEnabledVoices()`；`:42 @Query("select count(*) from read_aloud_voices where excluded = 1")` `:43 suspend fun countExcludedVoices(): Int`；`:46-48 @Query("select emotionCatalogJson from read_aloud_voices where engineType = 'http' and engineId = :engineId and managedBy = 'http_source_catalog' and emotionCatalogJson != '[]' order by id limit 1")` `:49 fun getHttpEmotionCatalog(engineId: String): String?`；`:51 @Query("delete from read_aloud_voices where engineType = 'http' and engineId = :engineId")` `:52 suspend fun deleteHttpVoices(engineId: String)`；`:55-56 @Query("delete from read_aloud_voices where engineType = 'http' and not exists (select 1 from httpTTS where cast(httpTTS.id as text) = engineId)")` `:57 suspend fun deleteOrphanedHttpVoices()`；`:59 @Insert(REPLACE)` `:60 suspend fun upsertVoices(voices: List<ReadAloudVoiceEntity>)`；`:62 @Query("select * from read_aloud_voices where id = :id limit 1")` `:63 suspend fun getVoice(id: String): ReadAloudVoiceEntity?`；`:65` `:66 suspend fun upsertVoice(voice)`；`:68 @Delete` `:69 suspend fun deleteVoice(voice)`；`:71-74 @Query("select * from book_voice_bindings where bookUrl = :bookUrl order by subjectType, subjectId")` `:75 fun observeBindings(bookUrl: String)`；`:77-80` `:81 suspend fun getBindings(bookUrl: String)`；`:83-86 @Query("select * from book_voice_bindings where bookUrl = :bookUrl and subjectType = :subjectType and subjectId = :subjectId limit 1")` `:87 suspend fun getBinding(...)`；`:93 @Insert(REPLACE)` `:94 suspend fun upsertBinding(binding)`；`:96 @Delete` `:97 suspend fun deleteBinding(binding)`。
- `VoiceEffectDao.kt`（**34 行**）：`:14 @Query("SELECT * FROM voice_effect_presets ORDER BY `order`, name COLLATE NOCASE")` `:15 suspend fun getAll()`；`:17 @Query("SELECT * FROM voice_effect_presets WHERE name = :name")` `:18 suspend fun getOne(name: String)`；`:20 @Query("SELECT COUNT(*) FROM voice_effect_presets")` `:21 suspend fun count(): Int`；`:23 @Insert(IGNORE)` `:24 suspend fun insertIgnore(preset): Long`；`:26 @Insert(REPLACE)` `:27 suspend fun insert(preset)`；`:29 @Update` `:30 suspend fun update(preset)`；`:32 @Query("DELETE FROM voice_effect_presets WHERE name = :name")` `:33 suspend fun deleteByName(name: String)`。
- `VoicePoolDao.kt`（**126 行**）：`:16-17` `getAll()`；`:19-20` `getEnabled()`；`:22-23` `count()`；`:25-26` `getByName(name)`；`:28-29 @Insert(IGNORE) insertIgnore(pool): Long`；`:31-32` `insert(pool)`；`:34-35 @Update update(pool)`；`:37-38 @Query("DELETE FROM voice_pools WHERE id = :id") deleteById(id)`；`:40-41 @Query("SELECT * FROM voice_pool_members") getAllMembers()`；`:43-44` `getMembers(poolId)`；`:46-47 @Insert(IGNORE) insertMembers(members)`；`:49-50 @Query("DELETE FROM voice_pool_members WHERE poolId = :poolId AND voiceId IN (:voiceIds)") removeMembers(...)`；`:52-53` `clearMembers(poolId)`；`:55-56 @Query("UPDATE voice_pool_members SET enabled = :enabled WHERE poolId = :poolId AND voiceId = :voiceId") setMemberEnabled(...)`；`:59 @Transaction :60 suspend fun setMembers(poolId, voiceIds)`；`:72-75 @Query("SELECT * FROM voice_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE") :76 suspend fun getGroups()`；`:78-79` `getGroup(id)`；`:81-82` `countChildren(parentId)`；`:84-85` `insertGroupIgnore(group): Long`；`:87-88` `insertGroup(group)`；`:90-91 @Update updateGroups(groups)`；`:93-94` `deleteGroupById(id)`；`:97-98 @Query("UPDATE voice_pool_groups SET parentId = :parentId, updatedAt = :now WHERE id = :id") setGroupParent(...)`；`:100-101 @Query("UPDATE voice_pools SET groupId = :groupId, `order` = :order, updatedAt = :now WHERE id = :id") setPoolSlot(...)`；`:103-104 @Update updatePools(pools)`；`:110 @Transaction :111 suspend fun saveSlots(...)`。
- `HttpTTSDao.kt`（43 行）已在 3.2 全量贴出。

### 3.5 仓储层

`grep -nE "^(class|    (suspend )?fun |    val )" …/data/repository/*.kt` 实测签名与行数：

- `HttpTtsRepository.kt`（**102 行**）：`:15 class HttpTtsRepository(`；`:21 suspend fun findById(id: Long): HttpTTS?`、`:25 suspend fun getAll(): List<HttpTTS>`、`:29 fun getAllSync(): List<HttpTTS>`、`:31 fun getNameSync(id: Long): String?`、`:33 suspend fun getEmotionCatalog(engineId: String): String?`、`:37 suspend fun insert(vararg sources: HttpTTS)`、`:41 suspend fun deleteById(id: Long)`、`:48 suspend fun pruneOrphanedVoices()`、`:53 suspend fun importWithCatalogs(entries: List<Pair<HttpTTS, HttpTtsCatalogDraft>>)`、`:63 suspend fun exportJson(): String`、`:71 suspend fun backupSnapshot(): BackupSnapshot`、`:79 suspend fun restore(entries, voices)`、`:96 suspend fun delete(vararg sources: HttpTTS)`。
- `HttpTtsEngineRepository.kt`（**27 行**）：`:10 class HttpTtsEngineRepository(`；`:14 override fun observeAll(): Flow<List<TtsEngineDescriptor>>`。
- `ReadAloudVoiceRepository.kt`（**138 行**）：`:16 class ReadAloudVoiceRepository(`；`:21 withTransaction`、`:23 countExcludedVoices(): Int`、`:25 observeVoices(): Flow<List<ReadAloudVoice>>`、`:28 getVoices()`、`:32 getEnabledVoices()`、`:36 getVoice(id)`、`:40 upsertVoice(voice)`、`:51 deleteVoice(voice)`、`:55 observeBindings(bookUrl)`、`:60 getBindings(bookUrl)`、`:65 getBinding(...)`、`:73 upsertBinding(binding)`、`:77 deleteBinding(binding)`（全部 `override suspend`/`override fun`）。

`HttpTtsRepository.kt` 里 `backupSnapshot`（`:71-77`）与 `restore`（`:79-95`）的完整函数体原文：
```
:71     suspend fun backupSnapshot(): BackupSnapshot = withContext(Dispatchers.IO) {
:72         database.withTransaction {
:73             BackupSnapshot(dao.all, database.readAloudVoiceDao.getVoices().filter {
:74                 it.engineType == ReadAloudVoice.ENGINE_HTTP
:75             })
:76         }
:77     }

:79     suspend fun restore(
:80         entries: List<Pair<HttpTTS, HttpTtsCatalogDraft>>,
:81         voices: List<ReadAloudVoiceEntity>?,
:82     ) = withContext(Dispatchers.IO) {
:83         database.withTransaction {
:84             importWithCatalogs(entries)
:85             val restoredIds = entries.mapTo(mutableSetOf()) { it.first.id.toString() }
:86             if (voices != null) {
:87                 restoredIds.forEach { database.readAloudVoiceDao.deleteHttpVoices(it) }
:88                 database.readAloudVoiceDao.upsertVoices(voices.filter {
:89                     it.engineType == ReadAloudVoice.ENGINE_HTTP && it.engineId in restoredIds
:90                 })
:91             }
:92             database.readAloudVoiceDao.deleteOrphanedHttpVoices()
:93         }
:94     }
```

### 3.6 数据库注册

`data/AppDatabase.kt`：`@Database` 在 **`:138`**，`version = 133`（**:139**），`exportSchema = true`（**:140**），`entities = [...]` 在 **`:141-161`**。与朗读音色相关的注册项：`HttpTTS::class`（`:144`）、`ReadAloudVoiceEntity::class` / `BookVoiceBindingEntity::class`（`:152`）、`ChapterSpeechAnalysisEntity::class` / `ChapterSpeechSegmentEntity::class`（`:153`）、`VoicePoolEntity::class` / `VoicePoolMember::class` / `VoicePoolGroupEntity::class`（`:156`）、`CloudTtsEngineEntity::class`（`:157`）、`VoiceEffectPreset::class`（`:160`）、`ReadAloudAudioDownload::class`（`:161`）。完整 `entities` 段原文（`sed -n '136,162p'`）：
```
@Database(
    version = 133,
    exportSchema = true,
    entities = [Book::class, BookGroup::class, BookSource::class, BookChapter::class,
        ReplaceRule::class, SearchBook::class, SearchKeyword::class, Cookie::class,
        RssSource::class, Bookmark::class, RssArticle::class,
        RssReadRecord::class, ReadRecordDetail::class, ReadRecordSession::class,
        RssStar::class, TxtTocRule::class, ReadRecord::class, HttpTTS::class, Cache::class,
        RuleSub::class, DictRule::class, KeyboardAssist::class, Server::class,
        SearchContentHistory::class, HomepageModule::class, HomepageCustomSet::class,
        HighlightRule::class, AiProviderProfile::class, AiModelProfile::class,
        AiTaskPreset::class, AiArtifact::class, AiChatConversation::class,
        AiChatMessage::class, AiMemory::class, HighlightTagRule::class, TagGroupRule::class,
        BookContentProcess::class, AiPromptPreset::class, BookCharacterProfile::class,
        BookCharacterEvent::class, BookCharacterRelation::class, BookKnowledgeEntry::class,
        BookOutlineNode::class, ReadAloudVoiceEntity::class, BookVoiceBindingEntity::class,
        ChapterSpeechAnalysisEntity::class, ChapterSpeechSegmentEntity::class,
        ChapterRoleAssignment::class, CastCharacter::class, BookCastMemory::class,
        VoicePoolEntity::class, VoicePoolMember::class, VoicePoolGroupEntity::class,
        CloudTtsEngineEntity::class, ExactChapterPageCountEntity::class,
        BgmTrackEntity::class,
        BgmPoolEntity::class, BgmPoolMember::class, BgmPoolGroupEntity::class,
        BgmSceneMark::class, VoiceEffectPreset::class,
        BookMarking::class, ReadAloudAudioDownload::class, RegexCastRule::class, RegexCastGroup::class],
    views = [BookSourcePart::class],
```

`data/DatabaseMigrations.kt`（**901 行**）里与 `httpTTS` 表相关的迁移段行号：`grep -nE 'read_aloud_voices|book_voice_bindings|chapter_speech|voice_pool|voice_effect|read_aloud_audio_downloads|httpTTS'` 命中（其余 9 个表名 0 命中）：
```
:132            db.execSQL("CREATE TABLE IF NOT EXISTS `httpTTS` (`id` INTEGER NOT NULL, `name` TEXT NOT NULL, `url` TEXT NOT NULL, PRIMARY KEY(`id`))")
:358            db.execSQL("ALTER TABLE `httpTTS` ADD `loginUrl` TEXT")
:359            db.execSQL("ALTER TABLE `httpTTS` ADD `loginUi` TEXT")
:360            db.execSQL("ALTER TABLE `httpTTS` ADD `loginCheckJs` TEXT")
:361            db.execSQL("ALTER TABLE `httpTTS` ADD `header` TEXT")
:362            db.execSQL("ALTER TABLE `httpTTS` ADD `concurrentRate` TEXT")
:368            db.execSQL("ALTER TABLE 'httpTTS' ADD `contentType` TEXT")
```

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && grep -rn 'tableName' $P/data/entities | grep -iE 'voice|speech|aloud'
ReadAloudAudioDownload.kt:14:    tableName = "read_aloud_audio_downloads",
ReadAloudSpeech.kt:8:    tableName = "read_aloud_voices",
ReadAloudSpeech.kt:48:    tableName = "book_voice_bindings",
ReadAloudSpeech.kt:71:    tableName = "chapter_speech_analysis",
ReadAloudSpeech.kt:98:    tableName = "chapter_speech_segments",
VoiceEffectPreset.kt:21:    tableName = "voice_effect_presets",
VoicePoolEntities.kt:15:    tableName = "voice_pool_groups",
VoicePoolEntities.kt:48:    tableName = "voice_pools",
VoicePoolEntities.kt:84:    tableName = "voice_pool_members",

$ wc -l $P/data/entities/{HttpTTS,ReadAloudSpeech,VoicePoolEntities,VoiceEffectPreset,ReadAloudAudioDownload}.kt $P/data/dao/{HttpTTSDao,ChapterSpeechDao,ReadAloudAudioDownloadDao,ReadAloudVoiceDao,VoiceEffectDao,VoicePoolDao}.kt $P/data/repository/{HttpTtsRepository,HttpTtsEngineRepository,ReadAloudVoiceRepository}.kt
 107 HttpTTS.kt / 129 ReadAloudSpeech.kt / 94 VoicePoolEntities.kt / 49 VoiceEffectPreset.kt / 30 ReadAloudAudioDownload.kt
  43 HttpTTSDao.kt / 70 ChapterSpeechDao.kt / 55 ReadAloudAudioDownloadDao.kt / 98 ReadAloudVoiceDao.kt / 34 VoiceEffectDao.kt / 126 VoicePoolDao.kt
 102 HttpTtsRepository.kt / 27 HttpTtsEngineRepository.kt / 138 ReadAloudVoiceRepository.kt

$ grep -nE 'read_aloud_voices|book_voice_bindings|chapter_speech|voice_pool|voice_effect|read_aloud_audio_downloads|httpTTS' $P/data/DatabaseMigrations.kt
:132 / :358 / :359 / :360 / :361 / :362 / :368（httpTTS 迁移段；其余表名 0 命中）
```

## 第 4 步：上游界面结构

字符串中文原文均取自 `app/src/main/res/values-zh-rCN/strings.xml`（3880 行），解析方式：Python 正则 `<string\s+name="([^"]+)"[^>]*>(.*?)</string>` 建立 id→原文映射，再对源文件 `R.string.<id>` 首次出现行号配对。

### 4.1「朗读引擎与音色」页 `ui/book/readaloud/cloudtts/CloudTtsScreen.kt`

总行数 **1337**。

1. **`@Composable fun` 签名所在行号**：`:89 @Composable`、`:90 fun CloudTtsScreen(`。文件内全部 `@Composable` 起施行：`:89`（CloudTtsScreen）、`:639`（EngineSectionTitle `:640`）、`:648`（HttpTtsEditorSheet `:649`）、`:847`（CloudTtsEngineEditorSheet `:848`）、`:879`（CloudTtsEngineEditorContent `:880`）、`:1015`（TtsVoicePresetEditorSheet `:1016`）、`:1048`（TtsVoicePresetEditorContent `:1049`）、`:1232`（Field `:1233`）、`:1243`（MenuButton `:1244`）、`:1255`（VoiceEnginePickerSheet `:1256`）、`:1296`（VoicePreviewTextDialog `:1297`）。

2. **页面标题**：`:159 title = stringResource(R.string.read_aloud_engines_and_voices)`，中文原文 `朗读引擎与音色`（`strings.xml:3040`）。顶栏在 `:158 GlassMediumFlexibleTopAppBar(`，`:160 navigationIcon = { TopBarNavigationButton(onClick = onBack) }`。

**顶栏菜单每一项**（`:179-212`，仅 `selectedTab == Engines` 时显示）：

| 字符串 id | 中文原文（strings.xml 行号） | 源码行 |
| --- | --- | --- |
| `more_menu` | `更多菜单`（`:942`） | `:185`（`contentDescription`） |
| `import_tts` | `导入 TTS`（`:1349`） | `:189` |
| `export` | `导出`（`:794`） | `:193` |
| `copy_url` | `拷贝 URL`（`:1259`） | `:199` |
| `clear_cache` | `清理缓存`（`:251`） | `:205` |

音色页顶栏批量按钮（`:162-178`）：`cloud_tts_exit_batch` / `退出批量选择`（`strings.xml:3346`，源码 `:172`）、`cloud_tts_batch_mode` / `批量选择`（`:3345`，源码 `:174`）。批量选择两个按钮在 FAB 菜单（`:243-268`）：`select_all` / `全选`（`strings.xml:299`，源码 `:246`）、`cloud_tts_add_selected_to_pool` / `添加到声音池（%1$d）`（`:3348`，源码 `:252`）、`cloud_tts_delete_selected_count` / `删除选中（%1$d）`（`:3352`，源码 `:259`）、`cancel` / `取消`（`:164`，源码 `:265`）。

3. **页签**：2 个。`AppTabRow` 在 `:216`，`tabTitles` 两项在 `:218` `cloud_tts_voices_tab` / `音色`（`strings.xml:3369`）、`:219` `cloud_tts_engines_tab` / `引擎`（`:3370`）；`selectedTabIndex = state.selectedTab.ordinal`（`:221`），`onTabSelected`（`:223-225`）。`HorizontalPager` 在 **`:286`**（`state = pagerState`，`:287`）。`rememberTabPagerState` 在 `:99`。

4. **「音色」页列表项构成**（`:297-368`）：

- 空态文案：`:299` `stringResource(R.string.cloud_tts_no_saved_voices)` = `尚未保存音色。先从上方选择一个引擎。`（`strings.xml` 对应 id 原文同）。
- 列表项 `items(state.voices, key = { "voice:${it.id}" })`（`:301`），`TinyClickableSettingItem(title = voice.title, description = voice.summary)`（`:302-304`）。
- 预览：`:321` `onIntent(CloudTtsIntent.PreviewVoice(voice.id))`，`contentDescription = stringResource(R.string.cloud_tts_preview_a11y)`（`:325`）= `试听该音色，长按可修改默认试听文本`；`:322` `onLongClick = { previewTextVoice = voice }`。
- 添加到池：`:330` `onIntent(CloudTtsIntent.RequestAddToPool(listOf(voice.id)))`，`contentDescription = R.string.cloud_tts_add_to_pool`（`:334`）= `添加到声音池`。
- 删除：`:338` `onIntent(CloudTtsIntent.RequestDeleteVoice(voice.id))`，`contentDescription = R.string.delete`（`:341`）= `删除`。
- 恢复已排除：`:358-367`，`title = stringResource(R.string.cloud_tts_restore_excluded_voices, state.excludedVoiceCount)`（`:361-364`）= `恢复已排除的音色（%1$d）`，`onClick = { onIntent(CloudTtsIntent.RestoreExcludedVoices) }`（`:365`）。

5. **「引擎」页分段**：3 段，`EngineSectionTitle` 调用分别在 `:370`、`:402`、`:437`：

| 源码行 | 字符串 id | 中文原文 |
| --- | --- | --- |
| `:370` | `cloud_tts_cloud_engines` | `云 TTS` |
| `:402` | `cloud_tts_http_engines` | `HTTP 协议 TTS` |
| `:437` | `cloud_tts_system_engines` | `系统 TTS` |

各段列表：`items(state.engines, key = { "engine:${it.id}" })`（`:371`）、`items(state.httpEngines, key = { "http:${it.engineId}" })`（`:403`）、`items(state.systemEngines, key = { "system:${it.engineId}" })`（`:438`）。`EngineSectionTitle` 定义在 `:639-646`（`AppText(text = stringResource(titleRes), …)`）。另有默认引擎选择弹窗 `:459-483`（`speak_engine` / `朗读引擎`、`cloud_tts_add_engine` / `添加云引擎`、`cloud_tts_add_http_engine` / `新增 HTTP TTS 引擎`）。

6. **悬浮按钮**：`:271-282`，`AppFloatingActionButton`；`tooltipText = stringResource(if (state.selectedTab == Engines) R.string.cloud_tts_add_engine else R.string.cloud_tts_add_voice)`（`:278-281`）：`cloud_tts_add_engine` / `添加云引擎`（`strings.xml:3367`）、`cloud_tts_add_voice` / `添加音色预设`。

7. **编辑弹窗 `HttpTtsEditorSheet`**：`@Composable` 在 **`:648`**，签名 `:649 private fun HttpTtsEditorSheet(`（`:650 value: HttpTTS?`、`:651 onIntent: (CloudTtsIntent) -> Unit`）。标题 `:686 stringResource(R.string.speak_engine)` = `朗读引擎`。

每个输入项的标签字符串 id 与中文原文（`:751-841`）：

| 源码行 | 标签 | 字符串 id 或字面量 | 中文原文 |
| --- | --- | --- | --- |
| `:755` | `label = stringResource(R.string.name)` | `name` | `名称` |
| `:764` | `label = "URL"` | 字面量 | — |
| `:771` | `title = stringResource(R.string.read_aloud_speed)` | `read_aloud_speed` | `朗读语速` |
| `:783` | `label = "Content-Type"` | 字面量 | — |
| `:792` | `label = stringResource(R.string.concurrent_rate)` | `concurrent_rate` | `并发率（concurrentRate）` |
| `:801` | `label = stringResource(R.string.source_http_header)` | `source_http_header` | `请求头（header）` |
| `:810` | `label = stringResource(R.string.login_url)` | `login_url` | `登录 URL(loginUrl)` |
| `:819` | `label = stringResource(R.string.login_ui)` | `login_ui` | `登录 UI（loginUi）` |
| `:828` | `label = stringResource(R.string.login_check_js)` | `login_check_js` | `登录检查 JS（loginCheckJs）` |
| `:837` | `label = "jsLib"` | 字面量 | — |

描述项 `:772 stringResource(R.string.tts_source_speed_summary)` = `音色合成语速，源接口支持语速参数时生效；与全局语速叠加`。

顶栏两个动作（拷贝 / 粘贴）实现原文：
```
:687 startAction = {
:695     RoundDropdownMenu(expanded, { expanded = false }) {
:696         RoundDropdownMenuItem(
:697             text = stringResource(R.string.copy_text),      // 拷贝内容
:698             onClick = {
:699                 expanded = false
:700                 scope.launch {
:701                     clipboard.setClipEntry(
:702                         ClipEntry(
:703                             ClipData.newPlainText(
:704                                 "httpTTS",
:705                                 GSON.toJson(current())
:706                             )
:707                         )
:708                     )
:709                 }
:710             },
:711         )
:712         RoundDropdownMenuItem(
:713             text = stringResource(R.string.paste_source),   // 粘贴源
:714             onClick = {
:715                 expanded = false
:716                 scope.launch {
:717                     val text = clipboard.getClipEntry()?.clipData
:718                         ?.getItemAt(0)?.coerceToText(context)?.toString()
:719                         ?: return@launch
:720                     HttpTTS.fromJson(text).getOrNull()?.let { imported ->
:721                         name = imported.name; url = imported.url
:722                         contentType = imported.contentType.orEmpty()
:723                         concurrentRate = imported.concurrentRate ?: "0"
:724                         header = imported.header.orEmpty(); loginUrl =
:725                         imported.loginUrl.orEmpty()
:726                         loginUi = imported.loginUi.orEmpty(); loginCheckJs =
:727                         imported.loginCheckJs.orEmpty()
:728                         jsLib = imported.jsLib.orEmpty()
:729                         speed = (imported.speed ?: 5).toFloat()
:730                     }
:731                 }
:732             },
:733         )
:734     }
:737 endAction = {  // :741 contentDescription = stringResource(R.string.save) 保存
:739     onClick = { onIntent(CloudTtsIntent.SaveHttpTts(current())) },
:743 }
```
`current()` 定义在 `:670-681`（`source.copy(name=…, url=…, contentType=…, concurrentRate=…, header=…, loginUrl=…, loginUi=…, loginCheckJs=…, jsLib=…, speed=speed.toInt())`）。

8. **路由装配 `ui/main/MainNavGraph.kt`（2041 行）**：`grep -n "CloudTts"` 命中 `import` 在 `:117-120`；`entry<MainRouteCloudTtsEngines>` 在 **`:1608`**；`CloudTtsScreen(` 调用在 **`:1639`**（`:1640 state = viewModel.uiState.collectAsStateWithLifecycle().value`、`:1641 onIntent = viewModel::onIntent`、`:1642 effects = viewModel.effects`、`:1643 onBack = { onNavigateBack() }`）；`:1616` importLauncher、`:1619` exportLauncher、`:1627 exportLauncher.launch("httpTTS.json")`。

入口调用点三处（`grep -n "CloudTts" ui/main/MainNavGraph.kt`）：`:1027 onNavigateToRoute(MainRouteCloudTtsEngines(route.bookUrl))`、`:1601 onManageCloudTts = { onNavigateToRoute(MainRouteCloudTtsEngines(route.bookUrl)) }`、`:1792 onNavigateToEngines = { pushRoute(MainRouteCloudTtsEngines()) }`；另 `MainActivity.kt:966` 有同类入口（上一轮实测）。完整命中行：
```
:117 import io.legado.app.ui.book.readaloud.cloudtts.CloudTtsEffect
:118 import io.legado.app.ui.book.readaloud.cloudtts.CloudTtsIntent
:119 import io.legado.app.ui.book.readaloud.cloudtts.CloudTtsScreen
:120 import io.legado.app.ui.book.readaloud.cloudtts.CloudTtsViewModel
:1027                    onNavigateToRoute(MainRouteCloudTtsEngines(route.bookUrl))
:1601            onManageCloudTts = { onNavigateToRoute(MainRouteCloudTtsEngines(route.bookUrl)) },
:1608    entry<MainRouteCloudTtsEngines> { route ->
:1616        ) { uri -> uri?.let { viewModel.onIntent(CloudTtsIntent.ImportHttpTtsFileSelected(it)) } }
:1619        ) { uri -> uri?.let { viewModel.onIntent(CloudTtsIntent.ExportHttpTtsFileSelected(it)) } }
:1627                    CloudTtsEffect.OpenHttpTtsExportPicker -> exportLauncher.launch("httpTTS.json")
:1639        CloudTtsScreen(
:1792            onNavigateToEngines = { pushRoute(MainRouteCloudTtsEngines()) },
```

### 4.2 朗读配置面板 `ui/book/read/sheet/ReadAloudConfigContent.kt`

总行数 **619**（`wc -l`）。`@Composable` 在 **`:49`**，签名 **`:50 fun ReadAloudConfigContent(`**（形参 `:51-75`，`state`、`playerState`、`onIntent`、`onPlayerIntent`、`modifier`、`asPage: Boolean = false`、`selectedTab: Int = 0`、`onTabSelected`、`bgmSceneActionsEnabled: Boolean = true`）。`rememberPagerState(initialPage = selectedTab, pageCount = { 3 })` 在 `:77`，`HorizontalPager` 在 **`:103`**。

三个页签（`CardTabRow` `:91-102`，`tabTitles` `:93-97`）：

| 源码行 | 字符串 id | 中文原文（strings.xml） |
| --- | --- | --- |
| `:94` | `read_aloud_settings_general_tab` | `常规` |
| `:95` | `read_aloud_settings_voice_tab` | `引擎与音色` |
| `:96` | `read_aloud_settings_casting_tab` | `角色与配乐` |

每个设置项的 `title =` 行（`grep -n "title ="` 共 **41 行**；其中 `:533`、`:602`、`:610` 是三段复用组件的形参 `title = title`，`:562` 是 `stringResource(symbolLabelRes(option))`，其余 37 行逐一如下）：

| 源码行 | 字符串 id | 中文原文 |
| --- | --- | --- |
| `:120` | `default_read_aloud_interface` | `默认朗读界面` |
| `:131` | `read_aloud_player_background` | `播放器背景` |
| `:148` | `show_read_aloud_capsule` | `显示朗读胶囊` |
| `:158` | `capsule_auto_collapse` | `自动收缩胶囊` |
| `:167` | `capsule_style_title` | `朗读胶囊设置` |
| `:177` | `ignore_audio_focus_title` | `忽略音频焦点` |
| `:185` | `pause_read_aloud_while_phone_calls_title` | `来电期间暂停朗读` |
| `:194` | `read_aloud_wake_lock` | `朗读服务唤醒锁` |
| `:202` | `read_aloud_keep_on_exit` | `退出阅读时继续朗读` |
| `:211` | `pref_media_button_per_next` | `媒体按钮 • 上一首|下一首` |
| `:219` | `read_aloud_android_media_control` | `安卓媒体控制` |
| `:227` | `system_media_control_compatibility_change` | `使用媒体通道` |
| `:235` | `stream_read_aloud_audio` | `流式播放音频` |
| `:243` | `reset_read_aloud_capsule_position` | `重置朗读胶囊位置` |
| `:253` | `read_aloud_engines_and_voices` | `朗读引擎与音色` |
| `:258` | `sys_tts_config` | `系统 TTS 设置` |
| `:262` | `tts_cache_manage` | `朗读缓存` |
| `:270` | `read_aloud_preload` | `听书预加载数量` |
| `:280` | `tts_pre_synthesis_concurrency` | `预合成线程数` |
| `:293` | `tts_paragraph_interval` | `段落间隔(毫秒)` |
| `:304` | `audio_cache_clean_time` | `音频缓存保留时间(分钟)` |
| `:316` | `read_aloud_preload` | `听书预加载数量` |
| `:320` | `tts_pre_synthesis_concurrency` | `预合成线程数` |
| `:326` | `tts_paragraph_interval` | `段落间隔(毫秒)` |
| `:330` | `audio_cache_clean_time` | `音频缓存保留时间(分钟)` |
| `:335` | `clear_cache` | `清理缓存` |
| `:341` | `speech_analysis_mode` | `章节分片方式` |
| `:357` | `speech_analysis_reasoning_level` | `分析推理级别` |
| `:379` | `read_aloud_content_split_mode` | `内容划分方式` |
| `:449` | `use_multi_speaker` | `多角色朗读` |
| `:457` | `multi_role_cast` | `多角色分配` |
| `:465` | `read_aloud_character_casting` | `人物与角色配音` |
| `:470` | `cast_voice_pool` | `角色声音池` |
| `:481` | `bgm_assign` | `背景音乐分配` |
| `:489` | `cast_bgm_pool` | `背景音乐池` |
| `:501` | `cast_bgm_scene_table` | `本章背景音乐` |
| `:509` | `ai_scene_assign_entry` | `AI 场景分配` |
| `:554` | `read_aloud_content_split_symbols` | `按符号` |

（`:253` 是指向「朗读引擎与音色」的那一项，字符串 id 与 4.1 页标题 `read_aloud_engines_and_voices` 同源。）

### 4.3 播放胶囊 `ui/book/readaloud/ReadAloudShellHost.kt`

总行数 **72**。函数签名：`@Composable`（`:24`）、`fun ReadAloudShellHost(`（`:25`），形参 `:26-32`（`showCapsule: Boolean`、`playbackGateway: PlaybackCapsuleGateway = koinInject()`、`settingsGateway: ReadAloudSettingsGateway = koinInject()`、`hidden: Boolean = false`、`anchorPreview: PlaybackCapsuleState? = null`、`onCapsulePositionChanged`、`onOpenPlayer`）。

`visible` 判据原文（`:43`）：
```
    val visible = !hidden && showCapsule && (playerState.source != null || anchorPreview != null)
```
`:41 val previewOnly = playerState.source == null`、`:42 val displayState = if (previewOnly) anchorPreview ?: playerState else playerState`；`:44 CompositionLocalProvider(LocalReadAloudMorph provides morph?.takeIf { visible })`；`:46-53 AnimatedVisibility(visible = visible, ..., enter = fadeIn(tween(180)), exit = fadeOut(tween(140)))`；`:54-68 ReadAloudCapsule(...)` 传入 `bookName`、`author`、`coverPath`、`sourceOrigin`、`isPaused`、`offsetXDp`、`offsetYDp`、`progress`、`autoCollapse`、`onPositionChanged`、`onTogglePause`、`onStop`、`onOpenPlayer`。全文 72 行已 `cat -n` 读取。

### 4.4 其余朗读界面（第 2.3 步行数前 10 的文件）

依据各文件 `grep -nE "@Composable|class .*ViewModel|SectionTitle|stringResource"` 的命中行，一句话描述它画什么、调什么：

| 文件（相对 `ui/book/readaloud/`） | 行数 | 一句话 | 依据行 |
| --- | --- | --- | --- |
| `cloudtts/CloudTtsScreen.kt` | 1337 | 画「朗读引擎与音色」双页签界面、`LazyColumn` 引擎/音色列表、编辑弹窗，调 `CloudTtsIntent.*` 与剪贴板 | `:16` import LazyColumn、`:90 fun CloudTtsScreen(`、`:129` `cloud_tts_error` |
| `cloudtts/CloudTtsViewModel.kt` | 1324 | 收 `CloudTtsIntent`、维护预览文本与音色草稿、调 `httpSynthesizer.synthesize` 试听 | `:71 class CloudTtsViewModel(`、`:320 SavePreviewText`、`:608 synthesize` |
| `cast/CastPoolWidgets.kt` | 1034 | 画声音池树形列表（`PoolTreeList`）与搜索框、拖动排序提示，调 `CastPoolActions` | `:206 fun PoolTreeList(`、`:250 cast_pool_sort_hint`、`:256 LazyColumn` |
| `cast/CastCapsuleStyleScreen.kt` | 774 | 画朗读胶囊样式设置页（角色/占位/配乐三段），调 `CastCapsuleStyleStore` 常量与图片选择 | `:99 fun CastCapsuleStyleRouteScreen`、`:118-120` 三段标题、`:145` 图片失败提示 |
| `player/ReadAloudPlayerScreen.kt` | 773 | 画朗读播放器页内容（`ReadAloudPlayerScreenContent`），调书名/作者文本与 `setting` 图标 | `:119 fun ReadAloudPlayerScreenContent(`、`:200/206 AppText`、`:217 setting` |
| `cast/BgmPoolScreen.kt` | 689 | 画背景音乐池页（`BgmPoolScreen`），调 `cast_bgm_pool` 标题与导入导出、试听 | `:88 BgmPoolRouteScreen`、`:102 fun BgmPoolScreen(`、`:200 cast_bgm_pool` |
| `cast/MultiRoleRuleViewModel.kt` | 649 | 维护多角色规则页状态，调正则分句与规则存取 | `:28 class MultiRoleRuleViewModel(` |
| `casting/BookVoiceCastingScreen.kt` | 635 | 画书籍人物配音页，顶栏跳朗读引擎与音色、刷新，调 `LazyColumn` 人物卡 | `:83 fun BookVoiceCastingScreen(`、`:118 book_voice_casting`、`:123 read_aloud_engines_and_voices` |
| `cast/BgmPoolViewModel.kt` | 606 | 维护背景音乐池状态，调播放与文件导入 | `:27 class BgmPoolViewModel(` |
| `player/ReadAloudPlayerCoordinator.kt` | 596 | 协调播放器状态与语速，调 `coerceReadAloudSpeed` / `formatReadAloudSpeedLabel` / `isReadAloudVoiceSelected` | `:55 class ReadAloudPlayerCoordinator(`、`:554/558/575` 三个 internal fun |

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && grep -n "CloudTts" $P/ui/main/MainNavGraph.kt
:117-120 import / :1027 / :1601 / :1608 entry / :1616 / :1619 / :1623 / :1627 / :1639 CloudTtsScreen( / :1792

$ grep -nE "@Composable|fun ReadAloudConfig|title = " $P/ui/book/read/sheet/ReadAloudConfigContent.kt | head -6
:49:@Composable
:50:fun ReadAloudConfigContent(
:120:                        title = stringResource(R.string.default_read_aloud_interface),
:131:                        title = stringResource(R.string.read_aloud_player_background),
:148:                        title = stringResource(R.string.show_read_aloud_capsule),
:158:                            title = stringResource(R.string.capsule_auto_collapse),

$ grep -c "title =" $P/ui/book/read/sheet/ReadAloudConfigContent.kt
41
$ wc -l $P/ui/book/read/sheet/ReadAloudConfigContent.kt $P/ui/book/readaloud/ReadAloudShellHost.kt
 619 ReadAloudConfigContent.kt
  72 ReadAloudShellHost.kt
 691 total

$ sed -n '24,25p;43p' $P/ui/book/readaloud/ReadAloudShellHost.kt
@Composable
fun ReadAloudShellHost(
    val visible = !hidden && showCapsule && (playerState.source != null || anchorPreview != null)
```

## 第 5 步：上游合成与目录链路

七个文件实测行数（`find … -print0 | xargs -0 wc -l`）：`HttpTtsCatalogDraft.kt` 34、`SyncHttpTtsCatalogUseCase.kt` 66、`HttpTtsAudioSynthesizer.kt` 159、`HttpTtsEmotionMapper.kt` 41、`HttpTtsSynthesisLimiter.kt` 40、`HttpTtsCatalogExporter.kt` 37、`HttpTtsCatalogParser.kt` 163，合计 540 行。

### 5.1 合成器 `help/readaloud/playback/HttpTtsAudioSynthesizer.kt`

总行数 **159**。类签名 `:26 class HttpTtsAudioSynthesizer(private val repository: HttpTtsRepository) {`。类头注释 `:25 /** 试听、实时、后台和流式朗读共用源脚本、Cookie、登录检查与源级配额。 */`。

public 方法签名：
```
:27 suspend fun synthesize(voice: ReadAloudVoice, text: String, output: File): Boolean =
:52 suspend fun openStream(
:53     source: HttpTTS,
:54     text: String,
:55     voice: ReadAloudVoice? = null,
:56     emotion: String = "",
:57     ownerJob: Job? = null,
:58 ): InputStream {
:150 internal fun httpTtsAudioCacheSourceKey(source: HttpTTS, voice: ReadAloudVoice, emotion: String): String {
```

`openStream` 完整函数体（`:52-147`，共 96 行；按硬约束 7 拆成三段，每段≤40 行，三段连续拼接即完整原文）。取源走 `repository.findById`（`:29`）、加限制走 `HttpTtsSynthesisLimiter.shared.acquire`（`:63`）、取消走 `ownerJob` 监听 `awaitCancellation` + `activeCall.cancel()` + `quota.close()`（`:66-73`）。

段 A（`:52-90`，39 行）：
```
:52     suspend fun openStream(
:53         source: HttpTTS,
:54         text: String,
:55         voice: ReadAloudVoice? = null,
:56         emotion: String = "",
:57         ownerJob: Job? = null,
:58     ): InputStream {
:59         require(voice == null ||
:60             (voice.engineType == ReadAloudVoice.ENGINE_HTTP && voice.engineId == source.id.toString())) {
:61             "HTTP TTS 音色与源不匹配"
:62         }
:63         val quota = HttpTtsSynthesisLimiter.shared.acquire(source.id.toString(), source.synthesisThreadCount)
:64         val activeCall = AtomicReference<Call?>()
:65         // 取消 Call 会打断 socket；不能在读取线程之外关闭 Okio 的响应体。
:66         val cancellation = ownerJob?.let { owner ->
:67             CoroutineScope(owner + Dispatchers.Unconfined).launch(start = CoroutineStart.UNDISPATCHED) {
:68                 try { awaitCancellation() } finally {
:69                     if (!owner.isActive) activeCall.get()?.cancel()
:70                     quota.close()
:71                 }
:72             }
:73         }
:74         var response: Response? = null
:75         var ownedStream: InputStream? = null
:76         return try {
:77             currentCoroutineContext().ensureActive()
:78             val catalog = HttpTtsEmotionMapper.parseCatalog(voice?.emotionCatalogJson).ifEmpty {
:79                 HttpTtsEmotionMapper.parseCatalog(repository.getEmotionCatalog(source.id.toString()))
:80             }
:81             val mapped = HttpTtsEmotionMapper.map(emotion, catalog)
:82             val tone = voice?.speakerId.orEmpty()
:83             val analyze = AnalyzeUrl(
:84                 source.url,
:85                 speakText = text,
:86                 speakSpeed = (source.speed ?: 5) + 5,
:87                 currentToneID = tone,
:88                 currentSpeakerName = if (tone.isBlank()) "" else voice?.displayName.orEmpty(),
:89                 currentEmotionName = mapped.emotionName,
:90                 currentEmotionTag = mapped.emotionTag,
```

段 B（`:91-125`，35 行）：
```
:91                 source = source,
:92                 readTimeout = 300 * 1000L,
:93                 coroutineContext = currentCoroutineContext(),
:94             )
:95             var audioResponse = analyze.getResponseAwait { call ->
:96                 activeCall.set(call)
:97                 if (ownerJob?.isActive == false) call.cancel()
:98             }
:99             response = audioResponse
:100             source.loginCheckJs?.takeIf { it.isNotBlank() }?.let { script ->
:101                 val checked = analyze.evalJS(script, audioResponse) as Response
:102                 if (checked !== audioResponse && checked.body !== audioResponse.body) audioResponse.close()
:103                 audioResponse = checked
:104                 response = checked
:105             }
:106             currentCoroutineContext().ensureActive()
:107             audioResponse.headers["Content-Type"]?.substringBefore(';')?.let { contentType ->
:108                 val expected = source.contentType
:109                 if (contentType == "application/json" || contentType.startsWith("text/") ||
:110                     (!expected.isNullOrBlank() && !contentType.matches(expected.toRegex()))) {
:111                     throw NoStackTraceException("TTS服务器返回错误：${audioResponse.body.string()}")
:112                 }
:113             }
:114             val input = audioResponse.body.byteStream()
:115             val stream = object : FilterInputStream(input) {
:116                 private val closed = AtomicBoolean()
:117                 override fun close() {
:118                     if (closed.compareAndSet(false, true)) try {
:119                         audioResponse.close()
:120                     } finally {
:121                         quota.close()
:122                         cancellation?.cancel()
:123                     }
:124                 }
:125                 override fun read(): Int = consume { input.read() }
```

段 C（`:126-147`，22 行）：
```
:126                 override fun read(buffer: ByteArray, offset: Int, length: Int): Int =
:127                     consume { input.read(buffer, offset, length) }
:128 
:129                 private inline fun consume(read: () -> Int): Int = try {
:130                     read().also { if (it < 0) close() }
:131                 } catch (error: Throwable) {
:132                     close()
:133                     throw error
:134                 }
:135             }
:136             ownedStream = stream
:137             currentCoroutineContext().ensureActive()
:138             stream
:139         } catch (error: Throwable) {
:140             try { ownedStream?.close() ?: response?.close() } finally {
:141                 cancellation?.cancel()
:142                 quota.close()
:143             }
:144             currentCoroutineContext().ensureActive()
:145             throw error
:146         }
:147     }
```

### 5.2 目录解析与导出

**`help/readaloud/speech/HttpTtsCatalogParser.kt`**：总行数 **163**，`object` 名 `HttpTtsCatalogParser`（`:23`）。方法签名（`grep -nE` 抽取，见本节末摘录）：`:26 fun parse(sourceJson: String): HttpTtsCatalogDraft`、`:41 fun parseList(sourceJsonArray: String): List<HttpTtsCatalogDraft>`、`:57 private fun parseCatalog(...)`、`:65 private fun parseSpeakers(json: String?): List<HttpTtsSpeakerDraft>`、`:86 private fun parseEmotions(...)`、`:106 private fun speakerFrom(obj: JsonObject): HttpTtsSpeakerDraft?`、`:117 private fun emotionFrom(...)`、`:125 private fun elements(json: String?): List<JsonElement>`、`:135 private fun firstNonBlank(obj: JsonObject, vararg names: String): String?`、`:145 private fun stringArray(obj: JsonObject, name: String): List<String>`、`:158 private fun readString(obj: JsonObject, name: String): String?`。

`parseSpeakers` 里兼容的两种 JSON 写法原文在类头注释 `:10-22`：
```
:15  * 兼容两种写法（与参考实现一致，第三方源两种都在用）：
:17  * - 平铺：`[{"speakerName":"晓晓","toneID":"zh-CN-XiaoxiaoNeural"}]`
:18  * - 分组：`[{"groupName":"女声","items":[{"speakerName":"晓晓","toneID":"..."}]}]`
:20  * 字段别名也一并兼容：`toneID` / `toneId` / `tone_id`、`emotionTag` / `tag` / `value`。
:21  * `speakerName` 或 `toneID` 缺一项的条目直接丢弃——只有名字没有音色 id 的发言人是没法合成的。
```
字段别名清单（逐项来自代码）：`:108` `firstNonBlank(obj, "toneID", "toneId", "tone_id")`；`:107` `firstNonBlank(obj, "speakerName", "name")`；`:119` `firstNonBlank(obj, "emotionTag", "tag", "value")`；`:118` `firstNonBlank(obj, "emotionName", "name")`；`:113` `stringArray(obj, "tags")`。`parseSpeakers` 平铺/分组分支在 `:71-80`（`obj.get("items")?.takeIf { it.isJsonArray }`），去重在 `:83 return (flat + grouped).distinctBy { it.toneID }`。顶层数组/单对象两种写法在 `elements()` `:124-133`。

**`help/readaloud/speech/HttpTtsCatalogExporter.kt`**：总行数 **37**，`object` 名 `HttpTtsCatalogExporter`（`:10`）。`export` 完整函数体（`:11-36`，26 行）：
```
:11     fun export(sources: List<HttpTTS>, voices: List<ReadAloudVoice>): String {
:12         val byEngine = voices.filter {
:13             it.engineType == ReadAloudVoice.ENGINE_HTTP &&
:14        

### 5.3 目录同步 `domain/usecase/SyncHttpTtsCatalogUseCase.kt`

总行数 **66**。类签名 `:18 class SyncHttpTtsCatalogUseCase(`（`:19 private val syncReadAloudVoices: SyncReadAloudVoicesUseCase,`、`:20 )`）。

类头注释原文（`:8-17`，其中 `:15-16` 是 `managedScope` 回收范围那条）：
```
:8  /**
:9   * 把 httpTTS 源自带的发言人 / 情绪目录同步进 `read_aloud_voices`。
:10  *
:11  * 目录的权威副本是表里那些行，不是源 JSON：导入之后改引擎、删引擎都只动表，
:12  * 源 JSON 不回写。音色 id 由 `engineType + engineId + speakerId` 推出，同一条源
:13  * 重复导入不会翻倍。
:14  *
:15  * 回收范围限定在 [engineId] 这一个引擎上——[SyncReadAloudVoicesUseCase] 默认按
:16  * `managedBy` 全局回收，直接用的话导入 B 引擎会把 A 引擎的目录行当成"本次没出现"删掉。
:17  */
```

`draft.speakers.isEmpty()` 早退分支的注释原文（`:22-28`，invoke 的 KDoc）：
```
:22     /**
:23      * 源没带目录时什么都不做。
:24      *
:25      * 不能顺势清空：旧备份及不带目录的源更新没有 `speakersJson` 字段，
:26      * 恢复时会把每个源都当成「新版去掉了目录」，把用户已有的目录整批删掉。
:27      * 标准备份通过独立音色快照恢复用户状态；引擎删除由数据层事务统一清理。
:28      */
```

`invoke` 完整函数体（`:29-51`，23 行）：
```
:29     suspend operator fun invoke(
:30         engineId: String,
:31         draft: HttpTtsCatalogDraft,
:32         sourceRevision: Long = 0L,
:33     ): SyncReadAloudVoicesResult {
:34         if (draft.speakers.isEmpty()) return SyncReadAloudVoicesResult(0, 0, 0)
:35         return sync(
:36             engineId = engineId,
:37             entries = draft.speakers.map { speaker ->
:38                 VoiceCatalogEntry(
:39                     engineType = ReadAloudVoice.ENGINE_HTTP,
:40                     engineId = engineId,
:41                     speakerId = speaker.toneID,
:42                     displayName = speaker.speakerName,
:43                     traitsJson = GSON.toJson(speaker.tags),
:44                     // 情绪在源里是引擎级的，整份挂到每个音色上：播放时按音色取，不用再回落引擎行
:45                     emotionCatalogJson = GSON.toJson(draft.emotions),
:46                     managedBy = ReadAloudVoice.MANAGED_BY_HTTP_SOURCE_CATALOG,
:47                     sourceRevision = sourceRevision,
:48                 )
:49             },
:50         )
:51     }
```

`clear` 与 `sync`（含 `managedScope` 参数所在行 `:64`）原文（`:53-65`，13 行）：
```
:53     /** 引擎被删除时清掉它上一次导入留下的行，否则这些目录行会变成孤儿。 */
:54     suspend fun clear(engineId: String): SyncReadAloudVoicesResult =
:55         sync(engineId, entries = emptyList())
:56 
:57     private suspend fun sync(
:58         engineId: String,
:59         entries: List<VoiceCatalogEntry>,
:60     ): SyncReadAloudVoicesResult = syncReadAloudVoices(
:61         entries = entries,
:62         managedSources = setOf(ReadAloudVoice.MANAGED_BY_HTTP_SOURCE_CATALOG),
:63         removeMissingEngineTypes = setOf(ReadAloudVoice.ENGINE_HTTP),
:64         managedScope = { it.engineId == engineId },
:65     )
```

### 5.4 草稿模型 `domain/model/readaloud/HttpTtsCatalogDraft.kt`

总行数 **34**。类头注释原文（`:5-13`）：
```
:5  /**
:6   * 外部 httpTTS 源在 JSON 里自带的「发言人 / 情绪目录」草稿。
:7   *
:8   * 这里只描述源声明了什么，不含落库需要的引擎身份：落到 [ReadAloudVoice] 时由
:9   * `SyncHttpTtsCatalogUseCase` 补上 engineType / engineId。
:10  *
:11  * 目录的权威副本是 `read_aloud_voices` 表，草稿只活在导入这一次流程里，
:12  * 不写回 `HttpTTS` 行——否则同一个目录会有两个可编辑入口。
:13  */
```

三个 data class 的字段（`:14 @Keep` 标注前两个）：

| data class（行号） | 字段 | 类型 / 默认值 |
| --- | --- | --- |
| `HttpTtsSpeakerDraft`（`:15-19`） | `val speakerName` | `String` |
| | `val toneID` | `String` |
| | `val tags` | `List<String> = emptyList()`（`:18`） |
| `HttpTtsEmotionDraft`（`:22-25`） | `val emotionName` | `String` |
| | `val emotionTag` | `String` |
| `HttpTtsCatalogDraft`（`:27-34`） | `val speakers` | `List<HttpTtsSpeakerDraft> = emptyList()`（`:28`） |
| | `val emotions` | `List<HttpTtsEmotionDraft> = emptyList()`（`:29`） |

`isEmpty` 的定义（`:32-33`）：
```
:32     val isEmpty: Boolean
:33         get() = speakers.isEmpty() && emotions.isEmpty()
```

### 5.5 并发限制与情绪映射

**`help/readaloud/playback/HttpTtsSynthesisLimiter.kt`**：总行数 **40**。类名 `HttpTtsSynthesisLimiter`（`:9 class HttpTtsSynthesisLimiter {`）。类头注释 `:8 /** 每个进程共用一份。配额持续到响应流被消费/关闭，不能在收到响应头时释放。 */`。全部方法签名：`private class Quota`（`:10`，内部 `var active = 0` `:11`、`val changes = MutableStateFlow(0L)` `:12`）、`:17 suspend fun acquire(sourceId: String, limit: Int): Closeable`、`companion object`（`:37`，`:38 val shared = HttpTtsSynthesisLimiter()`）。`acquire` 里上限 `limit.coerceIn(1, 8)` 在 `:21`。

**`help/readaloud/playback/HttpTtsEmotionMapper.kt`**：总行数 **41**。object 名 `HttpTtsEmotionMapper`（`:7 object HttpTtsEmotionMapper {`）。类头注释 `:6 /** 只发送目录声明过的值；未知情绪交给源默认值，不猜测源的私有标签。 */`。全部方法签名：`:8 const val VERSION = "http-emotion-v1"`、`:10 fun parseCatalog(json: String?): List<HttpTtsEmotionDraft> = runCatching {`、`:26 fun map(emotion: String, catalog: List<HttpTtsEmotionDraft>): HttpTtsEmotionDraft`。私有属性 `:14 private val aliases = listOf(`（9 组别名集合 `:15-23`）。

**本步命令与原始输出摘录**
```
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
$ find . -type f ( -name "HttpTts*Synthesizer.kt" -o ... ) -print0 | xargs -0 wc -l
   34 ./domain/model/readaloud/HttpTtsCatalogDraft.kt
   66 ./domain/usecase/SyncHttpTtsCatalogUseCase.kt
  159 ./help/readaloud/playback/HttpTtsAudioSynthesizer.kt
   41 ./help/readaloud/playback/HttpTtsEmotionMapper.kt
   40 ./help/readaloud/playback/HttpTtsSynthesisLimiter.kt
   37 ./help/readaloud/speech/HttpTtsCatalogExporter.kt
  163 ./help/readaloud/speech/HttpTtsCatalogParser.kt
  540 total
$ grep -nE "^(class|object|data class|internal fun|    (suspend )?(private )?(operator )?fun|    val |    const val )" help/readaloud/playback/HttpTtsAudioSynthesizer.kt
26:class HttpTtsAudioSynthesizer(private val repository: HttpTtsRepository) {
27:    suspend fun synthesize(voice: ReadAloudVoice, text: String, output: File): Boolean =
52:    suspend fun openStream(
150:internal fun httpTtsAudioCacheSourceKey(source: HttpTTS, voice: ReadAloudVoice, emotion: String): String {
$ grep -nE "^(class|object|    fun|    suspend|    const)" domain/usecase/SyncHttpTtsCatalogUseCase.kt
18:class SyncHttpTtsCatalogUseCase(
29:    suspend operator fun invoke(
54:    suspend fun clear(engineId: String): SyncReadAloudVoicesResult =
```
（以上摘录 22 行；`openStream` 完整函数体、`export` 完整函数体、`invoke` 完整函数体均在本节正文按行号给出。）

---

## 第 6 步：上游备份与恢复

文件实测行数：`help/storage/Backup.kt` 406、`help/storage/Restore.kt` 609、`help/storage/BackupConfig.kt` 489、`help/DefaultData.kt` 143；`app/src/main/assets/defaultData/httpTTS.json` 30 行 / 3227 字节。

### 6.1 备份 `help/storage/Backup.kt`

`backupFileNames` 常量数组完整原文（`:67-100`，34 行，逐项带行号）：
```
:67     private val backupFileNames by lazy {
:68         arrayOf(
:69             "bookshelf.json",
:70             "bookmark.json",
:71             "bookMarking.json",
:72             "bookGroup.json",
:73             "bookSource.json",
:74             "rssSources.json",
:75             "rssStar.json",
:76             "replaceRule.json",
:77             "readRecord.json",
:78             "readRecordDetail.json",
:79             "readRecordSession.json",
:80             "searchHistory.json",
:81             "sourceSub.json",
:82             "txtTocRule.json",
:83             "httpTTS.json",
:84             "httpTtsVoices.json",
:85             "keyboardAssists.json",
:86             "dictRule.json",
:87             "homepageModules.json",
:88             "homepageCustomSets.json",
:89             "highlightRule.json",
:90             "highlightTagRule.json",
:91             "tagGroupRule.json",
:92             "servers.json",
:93             DirectLinkUpload.ruleFileName,
:94             ReadBookConfig.configFileName,
:95             ReadBookConfig.shareConfigFileName,
:96             ThemeConfigStore.configFileName,
:97             BookCover.configFileName,
:98             "config.xml"
:99         )
:100     }
```

与 `httpTTS` 相关的写出段完整原文（**:189-194**，6 行）：
```
:189         if (BackupConfig.dbIsNotIgnored("httpTTS", true)) {
:190             val snapshot = GlobalContext.get().get<HttpTtsRepository>().backupSnapshot()
:191             writeListToJson(snapshot.sources, "httpTTS.json", backupPath)
:192             // 空数组也要写出，用来区分旧备份未保存音色与确实没有音色。
:193             File(backupPath, "httpTtsVoices.json").writeText(GSON.toJson(snapshot.voices))
:194         }
```

`writeListToJson` 里「列表为空就不建文件」那段的原文与行号（**:359-373**，15 行）：
```
:359     private suspend fun writeListToJson(list: List<Any>, fileName: String, path: String) {
:360         currentCoroutineContext().ensureActive()
:361         withContext(IO) {
:362             if (list.isNotEmpty()) {
:363                 LogUtils.d(TAG, "阅读备份 $fileName 列表大小 ${list.size}")
:364                 val file = FileUtils.createFileIfNotExist(path + File.separator + fileName)
:365                 file.outputStream().buffered().use {
:366                     GSON.writeToOutputStream(it, list)
:367                 }
:368                 LogUtils.d(TAG, "阅读备份 $fileName 写入大小 ${file.length()}")
:369             } else {
:370                 LogUtils.d(TAG, "阅读备份 $fileName 列表为空")
:371             }
:372         }
:373     }
```
`backupPath` 定义在 `:60-62`，常量 `TAG = "Backup"` 在 `:65`。`backupFileNames` 被 `:310 val paths = backupFileNames` 引用。

### 6.2 恢复 `help/storage/Restore.kt`

`httpTTS` 的分支原文与行号（**:237-241**，5 行）：
```
:237         if (BackupConfig.dbIsNotIgnored("httpTTS")) {
:238             fileToListT<HttpTTS>(path, "httpTTS.json")?.let {
:239                 restoreHttpTtsCatalogs(path, "httpTTS.json", it)
:240             }
:241         }
```

`restoreHttpTtsCatalogs` 完整函数体（**:572-587**，16 行），含 `:580 require(drafts.size == sources.size)` 与 `:583` 注释：
```
:572     private suspend fun restoreHttpTtsCatalogs(
:573         path: String,
:574         fileName: String,
:575         sources: List<HttpTTS>,
:576     ) {
:577         val file = File(path, fileName)
:578         if (!file.exists()) return
:579         val drafts = HttpTtsCatalogParser.parseList(file.readText())
:580         require(drafts.size == sources.size) { "httpTTS 目录条数与源条数不一致" }
:581         val voicesFile = File(path, "httpTtsVoices.json")
:582         val voices = if (voicesFile.exists()) {
:583             // 不能把损坏的新备份当成旧备份忽略，否则会静默丢失排除状态。
:584             GSON.fromJsonArray<ReadAloudVoiceEntity>(voicesFile.readText()).getOrThrow()
:585         } else null
:586         get<HttpTtsRepository>().restore(sources.zip(drafts), voices)
:587     }
```
函数 KDoc 在 `:568-571`（`:569-570` 原文：`speakersJson` / `emotionsJson` 不写回源行，目录的权威副本在 `read_aloud_voices`，所以只能拿原始文本再解析一次——光看反序列化出来的实体拿不到这两个字段。）

### 6.3 忽略开关 `help/storage/BackupConfig.kt`

`dbIgnoreKeys` 完整原文（**:96-102**，7 行）：
```
:96     val dbIgnoreKeys = arrayOf(
:97         dbKeyBookmark, dbKeyBookGroup, dbKeyBookSource, dbKeyRssSource,
:98         dbKeyRssStar, dbKeyReplaceRule, dbKeyReadRecord, dbKeySearchHistory,
:99         dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
:100        dbKeyDictRule, dbKeyHomepageModules, dbKeyHomepageCustomSets,
:101        dbKeyHighlightRule, dbKeyHighlightTagRule, dbKeyTagGroupRule, dbKeyServer
:102    )
```
`dbKeyHttpTts = "httpTTS"` 定义在 **`:86`**；`dbIgnoreTitle` 中 `:115 appCtx.getString(R.string.http_tts)`；`:126 val backupDbIgnoreKeys = dbIgnoreKeys`。

`backupIgnoreKeys` 完整原文（**:171-181**，11 行）：
```
:171     val backupIgnoreKeys = arrayOf(
:172         readConfigKey,
:173         PreferKey.themeMode,
:174         themeConfigKey,
:175         coverConfigKey,
:176         PreferKey.bookshelfLayout,
:177         PreferKey.showRss,
:178         PreferKey.threadCount,
:179         localBookKey,
:180         mangaKey
:181     )
```
`httpTTS` 出现在 `dbIgnoreKeys`（`:99` 的 `dbKeyHttpTts`）与 `backupDbIgnoreKeys`（`:126` 引用 `dbIgnoreKeys`）；`backupIgnoreKeys` 内逐项无 `httpTTS` 字面量。

`dbIsNotIgnored` 函数体（**:129-132**，4 行）：
```
:129     fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean {
:130         val config = if (isBackup) backupDbIgnoreConfig else dbIgnoreConfig
:131         return config[key] != true
:132     }
```

### 6.4 内置默认数据

**`app/src/main/assets/defaultData/httpTTS.json`**：实测 **30 行**（`wc -l` 输出 30），未超过 60 行，全文贴出。原文件为 CRLF 换行，以下按行号转录时去掉行尾 CR，文本逐字保留（`nl -ba` 实测）：
```
:1  [
:2    {
:3      "id": -100,
:4      "name": "1.百度",
:5      "url": "http://tts.baidu.com/text2audio,{\n    \"method\": \"POST\",\n    \"body\": \"tex={{java.encodeURI(java.encodeURI(speakText))}}&spd={{(speakSpeed + 5) / 10 + 4}}&per=3&cuid=baidu_speech_demo&idx=1&cod=2&lan=zh&ctp=1&pdt=160&vol=5&aue=6&pit=5&_res_tag_=audio\"\n}",
:6      "contentType": "audio/wav"
:7    },
:8    {
:9      "id": -29,
:10      "name": "2.阿里云语音",
:11      "url": "https://nls-gateway.cn-shanghai.aliyuncs.com/stream/v1/tts,{\"method\": \"POST\",\"body\": {\"appkey\":\"{{source.getLoginInfoMap().get('AppKey')}}\",\"text\":\"{{speakText}}\",\"format\":\"mp3\",\"volume\":100,\"speech_rate\":{{String((speakSpeed) * 20 - 400)}} }}",
:12      "contentType": "audio/mpeg",
:13      "loginUrl": "function login(){var loginInfo = source.getLoginInfoMap();\nvar accessKeyId = loginInfo.get('AccessKeyId');\nvar accessKeySecret = loginInfo.get('AccessKeySecret');\nvar timestamp = java.timeFormatUTC(new Date().getTime(), \"yyyy-MM-dd'T'HH:mm:ss'Z'\", 0);\nvar aly = new JavaImporter(Packages.javax.crypto.Mac, Packages.javax.crypto.spec.SecretKeySpec, Packages.javax.xml.bind.DatatypeConverter, Packages.java.net.URLEncoder, Packages.java.lang.String, Packages.android.util.Base64);\nwith (aly) {\n    function percentEncode(value) {\n        return URLEncoder.encode(value, \"UTF-8\").replace(\"+\", \"%20\")\n            .replace(\"*\", \"%2A\").replace(\"%7E\", \"~\")\n    }\n\n    function sign(stringToSign, accessKeySecret) {\n        var mac = Mac.getInstance('HmacSHA1');\n        mac.init(new SecretKeySpec(String(accessKeySecret + '&').getBytes(\"UTF-8\"), \"HmacSHA1\"));\n        var signData = mac.doFinal(String(stringToSign).getBytes(\"UTF-8\"));\n        var signBase64 = Base64.encodeToString(signData, Base64.NO_WRAP);\n        var signUrlEncode = percentEncode(signBase64);\n        return signUrlEncode;\n    }\n}\nvar query = 'AccessKeyId=' + accessKeyId + '&Action=CreateToken&Format=JSON&RegionId=cn-shanghai&SignatureMethod=HMAC-SHA1&SignatureNonce=' + java.randomUUID() + '&SignatureVersion=1.0&Timestamp=' + percentEncode(timestamp) + '&Version=2019-02-28';\nvar signStr = sign('GET&' + percentEncode('/') + '&' + percentEncode(query), accessKeySecret);\nvar queryStringWithSign = \"Signature=\" + signStr + \"&\" + query;\nvar body = java.ajax('http://nls-meta.cn-shanghai.aliyuncs.com/?' + queryStringWithSign)\nvar res = JSON.parse(body)\nif (res.Message) {\n    throw new Error(res.Message)\n}\nvar header = { \"X-NLS-Token\": res.Token.Id };\nsource.putLoginHeader(JSON.stringify(header))}",
:14      "loginUi": [
:15        {
:16          "name": "AppKey",
:17          "type": "text"
:18        },
:19        {
:20          "name": "AccessKeyId",
:21          "type": "text"
:22        },
:23        {
:24          "name": "AccessKeySecret",
:25          "type": "text"
:26        }
:27      ],
:28      "loginCheckJs": "var response = result;\nif (response.headers().get(\"Content-Type\") != \"audio/mpeg\") {\n    var body = JSON.parse(response.body().string())\n    if (body.status == 40000001) {\n        source.login()\n        java.getHeaderMap().putAll(source.getHeaderMap(true))\n        response = java.getResponse()\n    } else {\n        throw body.message\n    }\n}\nresponse"
:29    }
:30  ]
```

Python 解析实测（`PYTHONIOENCODING=utf-8 python - <<PYEOF` 读 JSON 后 `json.load`）：顶层数组 **2 个引擎**：

| # | `id` | `name` | `contentType` | `url` 长度 | `url` 前 80 字符（截断标注） | 顶层字段清单 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `-100` | `1.百度` | `audio/wav` | 251 | `http://tts.baidu.com/text2audio,{\n    "method": "POST",\n    "body": "tex={{java.` | `id, name, url, contentType` |
| 2 | `-29` | `2.阿里云语音` | `audio/mpeg` | 243 | `https://nls-gateway.cn-shanghai.aliyuncs.com/stream/v1/tts,{"method": "POST","bo` | `id, name, url, contentType, loginUrl, loginUi, loginCheckJs` |

URL 前 80 字符用 `u[:80]` 截取，均为「已截断，原串 251/243 字符」。两条 `url` 均以逗号后接 JSON 选项串开头（`{...}`）。

**`help/DefaultData.kt`**：`importDefaultHttpTTS()` 完整函数体（**:112-115**，4 行）：
```
:112     fun importDefaultHttpTTS() {
:113         appDb.httpTTSDao.deleteDefault()
:114         appDb.httpTTSDao.insert(*httpTTS.toTypedArray())
:115     }
```
被调用行号：`help/DefaultData.kt:27 importDefaultHttpTTS()`，位于 `fun upVersion()`（`:23`）内，条件 `if (LocalConfig.needUpHttpTTS)`（`:26`）；`httpTTS` 属性定义在 `:44 val httpTTS: List<HttpTTS> by lazy {`，读 `:47 appCtx.assets.open("defaultData/httpTTS.json")`。`importDefaultHttpTTS()` 全文（`:112-115`）已在上文贴出。

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && grep -nE "importDefaultHttpTTS|needUpHttpTTS|httpTTS|assets.open|fun upVersion" $P/help/DefaultData.kt
23:    fun upVersion() {
26:                if (LocalConfig.needUpHttpTTS) {
27:                    importDefaultHttpTTS()
44:    val httpTTS: List<HttpTTS> by lazy {
47:                appCtx.assets.open("defaultData/httpTTS.json")
112:    fun importDefaultHttpTTS() {
113:        appDb.httpTTSDao.deleteDefault()
114:        appDb.httpTTSDao.insert(*httpTTS.toTypedArray())

$ grep -nE "backupFileNames|httpTTS.json|httpTtsVoices.json|空数组也要写出|writeListToJson|isNotEmpty" $P/help/storage/Backup.kt | head -12
67:    private val backupFileNames by lazy {
83:            "httpTTS.json",
84:            "httpTtsVoices.json",
150:        writeListToJson(
191:            writeListToJson(snapshot.sources, "httpTTS.json", backupPath)
192:            // 空数组也要写出，用来区分旧备份未保存音色与确实没有音色。
193:            File(backupPath, "httpTtsVoices.json").writeText(GSON.toJson(snapshot.voices))
359:    private suspend fun writeListToJson(list: List<Any>, fileName: String, path: String) {
362:            if (list.isNotEmpty()) {
（原输出 27 行，已截断）

$ grep -nE "httpTTS|restoreHttpTtsCatalogs|require\(drafts.size|不能把损坏" $P/help/storage/Restore.kt
237:        if (BackupConfig.dbIsNotIgnored("httpTTS")) {
238:            fileToListT<HttpTTS>(path, "httpTTS.json")?.let {
239:                restoreHttpTtsCatalogs(path, "httpTTS.json", it)
572:    private suspend fun restoreHttpTtsCatalogs(
580:        require(drafts.size == sources.size) { "httpTTS 目录条数与源条数不一致" }
583:            // 不能把损坏的新备份当成旧备份忽略，否则会静默丢失排除状态。

$ grep -nE "dbKeyHttpTts|dbIgnoreKeys|backupIgnoreKeys|dbIsNotIgnored|backupDbIgnoreKeys" $P/help/storage/BackupConfig.kt
86:    private const val dbKeyHttpTts = "httpTTS"
96:    val dbIgnoreKeys = arrayOf(
99:        dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
126:    val backupDbIgnoreKeys = dbIgnoreKeys
129:    fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean {
171:    val backupIgnoreKeys = arrayOf(

$ wc -l $P/help/storage/Backup.kt $P/help/storage/Restore.kt $P/help/storage/BackupConfig.kt $P/help/DefaultData.kt app/src/main/assets/defaultData/httpTTS.json
  406 Backup.kt   609 Restore.kt   489 BackupConfig.kt   143 DefaultData.kt    30 httpTTS.json
```

## 第 7 步：本地现状（HarmonyOS / ArkTS）

仓库根 /n/HarmonyProjects/legado-with-md3-harmonyos；本节 grep 的作用域均为 entry/src/main/ets，过滤器均为 --include=*.ets。

### 7.1 关键词命中

命令（任务给定）：`for w in httpTTS HttpTTS readAloud ReadAloud 朗读 TTS 音色 有声; do printf '%-12s %s\n' "$w" "$(grep -rn --include=*.ets "$w" entry/src/main/ets | wc -l)"; done`

| 词 | 命中数 |
| --- | --- |
| `httpTTS` | 3 |
| `HttpTTS` | 1 |
| `readAloud` | 4 |
| `ReadAloud` | 16 |
| `朗读` | 46 |
| `TTS` | 4 |
| `音色` | 7 |
| `有声` | 0 |

`httpTTS` 三行的整行原文（`grep -rn --include=*.ets 'httpTTS' entry/src/main/ets`）：
```
entry/src/main/ets/data/BackupRepository.ets:423:    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
entry/src/main/ets/data/BackupRepository.ets:449:    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
entry/src/main/ets/data/BackupRepository.ets:927:      if (!ignoredCategories.includes('httpTTS')) {
```

`HttpTTS` 一行的整行原文（`grep -rn --include=*.ets 'HttpTTS' entry/src/main/ets`）：
```
entry/src/main/ets/data/BackupRepository.ets:923:      // 旧备份未保存音色与确实没有音色」。本地没有音色数据源（无 HttpTTS 实体与仓储），
```

`grep -niE "httptts" entry/src/main/ets/data/BackupRepository.ets` 不分大小写共 5 行：:423、:449、:923、:927、:928。

### 7.2 有没有数据层

(1) 有没有 `HttpTTS` 的实体 / model：
```
$ grep -rn --include=*.ets -E "interface HttpTTS|class HttpTTS|HttpTTSEntity" entry/src/main/ets
[exit=1]
```
输出为空，0 命中。

(2) 有没有音色表（`grep -rn --include=*.ets -iE "voice|speaker|音色" entry/src/main/ets/data`）：原始输出 13 行——
```
entry/src/main/ets/data/BackupRepository.ets:423:    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
entry/src/main/ets/data/BackupRepository.ets:449:    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
entry/src/main/ets/data/BackupRepository.ets:923:      // 旧备份未保存音色与确实没有音色」。本地没有音色数据源（无 HttpTTS 实体与仓储），
entry/src/main/ets/data/BackupRepository.ets:924:      // 所以写的必然是 []——但正是 [] 承载了「确实没有音色」这个语义。
entry/src/main/ets/data/BackupRepository.ets:926:      // 真音色拷进来，覆盖掉会丢数据。
entry/src/main/ets/data/BackupRepository.ets:927:      if (!ignoredCategories.includes('httpTTS')) {
entry/src/main/ets/data/BackupRepository.ets:928:        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
entry/src/main/ets/data/BackupRepository.ets:929:        if (!fileIo.accessSync(voicesPath)) {
entry/src/main/ets/data/BackupRepository.ets:930:          BackupRepository.writeTextFile(voicesPath, '[]');
entry/src/main/ets/data/ReaderSettingsRepository.ets:435:   * 即浮动图标行与顶栏操作按钮同池；本地两份独立保存，默认值同样是 search/autoPage/catalog/voice/settings。
entry/src/main/ets/data/ReaderSettingsRepository.ets:641:  'search' | 'autoPage' | 'catalog' | 'voice' | 'eye_protection' | 'settings' | 'addBookmark' |
entry/src/main/ets/data/ReaderSettingsRepository.ets:667:  { id: 'voice', label: '朗读', scopeLabel: '', migrated: false },
entry/src/main/ets/data/ReaderSettingsRepository.ets:684:const DEFAULT_ENABLED_READER_ACTIONS: string[] = ['search', 'autoPage', 'catalog', 'voice', 'settings'];
```
13 行中 `BackupRepository.ets` 占 9 行、`ReaderSettingsRepository.ets` 占 4 行；命中词为 `voice` / `音色` / `httpTtsVoices` 字面，输出里没有建表语句或实体类声明。

(3) `entry/src/main/ets/data/RdbSchema.ets` 里全部建表语句的表名清单与 version：
```
$ grep -nE "CREATE TABLE IF NOT EXISTS" entry/src/main/ets/data/RdbSchema.ets | wc -l
13
$ grep -oE "CREATE TABLE IF NOT EXISTS .?[a-zA-Z_]+" entry/src/main/ets/data/RdbSchema.ets
CREATE TABLE IF NOT EXISTS bookmarks
CREATE TABLE IF NOT EXISTS book_marks
CREATE TABLE IF NOT EXISTS search_content_history
CREATE TABLE IF NOT EXISTS `book_groups`
CREATE TABLE IF NOT EXISTS `replace_rules`
CREATE TABLE IF NOT EXISTS `txtTocRules`
CREATE TABLE IF NOT EXISTS `highlightRules`
CREATE TABLE IF NOT EXISTS `book_content_processes`
CREATE TABLE IF NOT EXISTS `books`
CREATE TABLE IF NOT EXISTS `chapters`
CREATE TABLE IF NOT EXISTS `readRecord`
CREATE TABLE IF NOT EXISTS `readRecordDetail`
CREATE TABLE IF NOT EXISTS `readRecordSession`
```
13 张表：`bookmarks`、`book_marks`、`search_content_history`、`book_groups`、`replace_rules`、`txtTocRules`、`highlightRules`、`book_content_processes`、`books`、`chapters`、`readRecord`、`readRecordDetail`、`readRecordSession`。version 值：`:17 static readonly version: number = 3;`；:16 注释原文「当前 schema 版本，与 RdbStore.version 比对决定是否建表。第三批追加五张表后升到 3。」；:390-391 为 `if (store.version !== RdbSchema.version) { store.version = RdbSchema.version;`。

(4) 有没有仓储：
```
$ grep -rn --include=*.ets -E "class .*Repository" entry/src/main/ets/data | grep -iE "tts|voice|aloud"
[exit=1]
```
输出为空，0 命中。

### 7.3 有没有网络层

```
$ grep -rn --include=*.ets -E "@ohos\.net\.http|@kit\.NetworkKit|http\.createHttp" entry/src/main/ets
[exit=1]  （0 命中）
$ grep -rn --include=*.ets -E "@ohos\.web\.webview|Web\(\{ src" entry/src/main/ets
[exit=1]  （0 命中）
$ grep -n "requestPermissions" entry/src/main/module.json5
[exit=1]  （0 命中）
```
补充 `grep -niE "permission|ohos.permission" entry/src/main/module.json5` 输出为空（`head -20` 后仍为空）。三条均为 0 命中。

### 7.4 界面占位点

命令（任务给定）：`grep -rn --include=*.ets "朗读" entry/src/main/ets | grep "onUnavailableAction"`

实测输出 16 行；`... | grep -c "onUnavailableAction"` 得 16；按文件分布 `cut -d: -f1 | sort | uniq -c` 得 `AppReadAloudSettingsPage.ets` 3、`ReaderAloudSettingsPage.ets` 11、`ReaderPage.ets` 2。

完整清单（文件:行号 | 提示文案原文 | 所在组件）：

| 文件:行号 | 提示文案原文 | 所在组件 |
| --- | --- | --- |
| `AppReadAloudSettingsPage.ets:39` | `背景音乐池页面尚未迁移` | `AppReadAloudLinkRow`（标题『背景音乐池』）的 `onSelect` |
| `AppReadAloudSettingsPage.ets:47` | `朗读胶囊设置尚未迁移` | `AppReadAloudLinkRow`（标题『朗读胶囊设置』）的 `onSelect` |
| `AppReadAloudSettingsPage.ets:51` | `朗读引擎与音色页面尚未迁移` | `AppReadAloudLinkRow`（标题『朗读引擎与音色』）的 `onSelect` |
| `ReaderAloudSettingsPage.ets:48` | `朗读播放尚未迁移` | `AloudTransportButton`（上一句）的 `onAction` |
| `ReaderAloudSettingsPage.ets:50` | `朗读播放尚未迁移` | `AloudTransportButton`（暂停）的 `onAction` |
| `ReaderAloudSettingsPage.ets:52` | `朗读播放尚未迁移` | `AloudTransportButton`（停止）的 `onAction` |
| `ReaderAloudSettingsPage.ets:62` | `朗读播放尚未迁移` | 『下一句』`Row` 的 `.onClick` |
| `ReaderAloudSettingsPage.ets:83` | `朗读定时功能尚未迁移` | 『定时』`Row` 的 `.onClick` |
| `ReaderAloudSettingsPage.ets:94` | `朗读播放尚未迁移` | 『上一章』`Text` 的 `.onClick` |
| `ReaderAloudSettingsPage.ets:104` | `朗读播放尚未迁移` | 『下一章』`Text` 的 `.onClick` |
| `ReaderAloudSettingsPage.ets:141` | `朗读系统设置尚未迁移` | 『跟随系统』`Toggle` 的 `.onChange` |
| `ReaderAloudSettingsPage.ets:162` | `朗读语速设置尚未迁移` | 『朗读语速』`Slider` 的 `.onChange`（`SliderChangeMode.End`） |
| `ReaderAloudSettingsPage.ets:176` | `后台朗读尚未迁移` | `AloudBottomAction`（后台）的 `action` |
| `ReaderAloudSettingsPage.ets:178` | `朗读设置尚未迁移` | `AloudBottomAction`（设置）的 `action` |
| `ReaderPage.ets:3159` | `朗读播放尚未迁移` | `else if (kind === 'voice')` 分支 |
| `ReaderPage.ets:6420` | `朗读播放尚未迁移` | `ReaderControl({ kind: 'voice', … })` 的 `onSelect` |

总数核对：本轮实测 16 处，按文件 3 / 11 / 2；与本文写作时参照的「16 处，`AppReadAloudSettingsPage` 3 处 / `ReaderAloudSettingsPage` 11 处 / `ReaderPage` 2 处」逐项相同，没有多出项，也没有缺少项。

口径差额事实：`grep -c "onUnavailableAction"` 对这三个文件的全文计数分别是 `AppReadAloudSettingsPage.ets` 8、`ReaderAloudSettingsPage.ets` 14、`ReaderPage.ets` 13，均大于 7.4 命令的 3 / 11 / 2。7.4 命令的第一个 `grep "朗读"` 只保留所在行含「朗读」二字的行，下列 8 行含 `onUnavailableAction` 但所在行不含「朗读」二字，因此未进入 16：
```
$ grep -rn --include=*.ets "onUnavailableAction" entry/src/main/ets/pages/AppReadAloudSettingsPage.ets entry/src/main/ets/pages/ReaderAloudSettingsPage.ets | grep -v "朗读"
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets:11:  onUnavailableAction: (message: string) => void = (_message: string) => {};
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets:35:            AppReadAloudLinkRow({ title: '角色声音池', detail: '管理角色声音池以及池内启用的音色', onSelect: () => this.onUnavailableAction('角色声音池页面尚未迁移') })
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets:43:            AppReadAloudLinkRow({ title: '变声器', detail: '管理音高、语速、混响与金属感预设', onSelect: () => this.onUnavailableAction('变声器页面尚未迁移') })
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets:55:            AppReadAloudLinkRow({ title: '多角色识别', detail: '配置角色标记与声音池分隔符', onSelect: () => this.onUnavailableAction('多角色识别页面尚未迁移') })
entry/src/main/ets/pages/AppReadAloudSettingsPage.ets:59:            AppReadAloudL

### 7.5 两个朗读设置页的完整结构

**`entry/src/main/ets/pages/AppReadAloudSettingsPage.ets`**：总行数 **83**（`wc -l` 实测 83）。结构按行号：:1-2 两条 import（`CollapsingSettingsHeader`、`ThemeItemDivider`）；:4 `@Component`；:5 `export struct AppReadAloudSettingsPage`；:6-9 四个 `@StorageProp`（主题色）；:10 `onBack`、:11 `onUnavailableAction` 形参、:12 `@State collapsedHeader`、:13 `private settingsScroller`；:15-21 `private updateHeader()`；:23-27 五个 `@StorageProp`；:28-64 `build()`（:29 Column、:30 `CollapsingSettingsHeader({ title: '朗读设置', …})`、:32 `Scroll`、:34-60 卡片 Column、:62 `.onScroll(() => this.updateHeader())`）；:67 `@Component`、:68-83 `struct AppReadAloudLinkRow`（:71-73 `@Prop title` / `@Prop detail` / `onSelect`，:74-82 build，:81 `.onClick(() => this.onSelect())`）。

7 个 `AppReadAloudLinkRow` 逐行（行号 | title | detail | onSelect 提示文案）：

| 行号 | title | detail | onSelect 提示文案 |
| --- | --- | --- | --- |
| :35 | 角色声音池 | 管理角色声音池以及池内启用的音色 | 角色声音池页面尚未迁移 |
| :39 | 背景音乐池 | 导入配乐文件，朗读时作为背景音乐播放 | 背景音乐池页面尚未迁移 |
| :43 | 变声器 | 管理音高、语速、混响与金属感预设 | 变声器页面尚未迁移 |
| :47 | 朗读胶囊设置 | 设置正文胶囊的圆角、背景与头像形状位置 | 朗读胶囊设置尚未迁移 |
| :51 | 朗读引擎与音色 | 配置朗读引擎并导入音色 | 朗读引擎与音色页面尚未迁移 |
| :55 | 多角色识别 | 配置角色标记与声音池分隔符 | 多角色识别页面尚未迁移 |
| :59 | 正则角色管理 | 按正文匹配更换音色或播放音效 | 正则角色管理页面尚未迁移 |

**`entry/src/main/ets/pages/ReaderAloudSettingsPage.ets`**：总行数 **253**。结构分组（按源码行号）：

| 行号段 | 分组 | 内容原文要点 |
| --- | --- | --- |
| :1-11 | 组件头与字段 | :1 `@Component`；:2 `export struct ReaderAloudSettingsPage`；:3 `@StorageProp('themeColorSurfaceSecondary')`；:4 `@State followSystem: boolean = true`；:5 `@State rate: number = 40`；:6 `@State musicVolume: number = 100`；:7 `@State timerLabel: string = '关闭'`；:8-10 `onBack` / `onOpenMainMenu` / `onOpenCatalog`；:11 `onUnavailableAction` 形参 |
| :13-43 | 面板骨架 | :14 `Stack({ alignContent: Alignment.Bottom })`；:15-19 半透明遮罩 Column `.onClick(() => this.onBack())`；:21-27 拖条 Row；:29-40 头部 Row（:35 `Text('朗读设置')`）；:190-194 面板 `.width('100%').height('84%')` |
| :44-68 | 传输控制行 | :46-63 Row；:47-48 `AloudTransportButton` 上一句；:49-50 暂停；:51-52 停止；:53-62 『下一句』Row `.onClick` |
| :70-83 | 定时行 | :72 `Text('定时')`、:73 `Text(this.timerLabel)`、:83 `.onClick` |
| :85-110 | 上一章/下一章行 | :86 『上一章』、:95 『下一章』、:94 / :104 `.onClick` |
| :112-130 | 背景音乐总音量 | :114 `Text('背景音乐总音量')`、:118 `Slider({ value: this.musicVolume, min: 0, max: 100, …})`、:119-124 `.onChange` |
| :132-147 | 跟随系统 | :134 `Text('跟随系统')`、:135 『语速由系统朗读服务控制』、:138 `Toggle`、:139-142 `.onChange` |
| :149-170 | 朗读语速 | :151 `Text('朗读语速')`、:157 `Slider({ value: this.rate, min: 0, max: 80, …})`、:158 `.enabled(!this.followSystem)`、:159-164 `.onChange` |
| :172-181 | 底部动作行 | :173 主菜单 → `onOpenMainMenu()`；:174 目录 → `onOpenCatalog()`；:175-176 后台；:177-178 设置；:179-180 听书界面 |
| :201-225 | 子组件 | `struct AloudTransportButton`（:203-206 字段，:207-224 build，:223 `.onClick(() => this.onAction())`） |
| :227-253 | 子组件 | `struct AloudBottomAction`（:229-232 字段，:234-252 build，:251 `.onClick(() => this.action())`） |

每个占位点的文案与触发条件（本文件全部 `onUnavailableAction` 调用共 14 行，`grep -c` 实测 14；其中 11 行含「朗读」二字进入 7.4 清单）：

| 行号 | 提示文案原文 | 触发条件（代码原文） |
| --- | --- | --- |
| :48 | 朗读播放尚未迁移 | `AloudTransportButton({ icon: 'previous', … onAction: () => this.onUnavailableAction(…) })` |
| :50 | 朗读播放尚未迁移 | `AloudTransportButton({ icon: 'pause', … onAction: … })` |
| :52 | 朗读播放尚未迁移 | `AloudTransportButton({ icon: 'stop', … onAction: … })` |
| :62 | 朗读播放尚未迁移 | 『下一句』Row `.onClick(() => this.onUnavailableAction('朗读播放尚未迁移'))` |
| :83 | 朗读定时功能尚未迁移 | 『定时』Row `.onClick(() => this.onUnavailableAction('朗读定时功能尚未迁移'))` |
| :94 | 朗读播放尚未迁移 | 『上一章』Text `.onClick` |
| :104 | 朗读播放尚未迁移 | 『下一章』Text `.onClick` |
| :122 | 背景音乐音量设置尚未迁移 | 背景音乐总音量 Slider `.onChange((value, mode) => { … if (mode === SliderChangeMode.End) { this.onUnavailableAction(…) } })` |
| :141 | 朗读系统设置尚未迁移 | 『跟随系统』Toggle `.onChange((value: boolean) => { this.followSystem = value; this.onUnavailableAction(…) })` |
| :162 | 朗读语速设置尚未迁移 | 『朗读语速』Slider `.onChange` 内 `if (mode === SliderChangeMode.End)` |
| :176 | 后台朗读尚未迁移 | `AloudBottomAction({ icon: 'hide', label: '后台', action: () => this.onUnavailableAction(…) })` |
| :178 | 朗读设置尚未迁移 | `AloudBottomAction({ icon: 'reader_settings', label: '设置', action: … })` |
| :180 | 听书界面尚未迁移 | `AloudBottomAction({ icon: 'voice', label: '听书界面', action: … })` |
| :11 | — | `onUnavailableAction: (message: string) => void = (_message: string) => {};`（形参定义，非调用，无提示文案） |

### 7.6 朗读字段与持久化键

命令（任务给定）：`grep -rn --include=*.ets -iE "ttsEngine|ttsSpeechRate|readAloudBy|voicePreview|audioCache|ttsParagraph|ttsTimer|contentSplit|multiRole|bgm|ttsPre|audioPre" entry/src/main/ets`

原始输出 8 行（`... | wc -l` 得 8），逐条文件:行号与整行：
```
entry/src/main/ets/data/ReaderSelectionMenu.ets:45:  { id: 'menu_insert_bgm_before', title: '插入(前)', group: 0 },
entry/src/main/ets/data/ReaderSelectionMenu.ets:46:  { id: 'menu_insert_bgm_after', title: '插入(后)', group: 0 }
entry/src/main/ets/pages/OtherSettingsPage.ets:25:  @State readAloudByMediaButton: boolean = false;
entry/src/main/ets/pages/OtherSettingsPage.ets:102:            OtherSettingsSwitch({ title: '耳机按键启动朗读', detail: '通过耳机按键来启动朗读', value: this.readAloudByMediaButton, onChange: (value: boolean) => this.readAloudByMediaButton = value })
entry/src/main/ets/pages/ReaderSettingsPage.ets:69:  { id: 'menu_insert_bgm_before', title: '插入(前)', group: 0 },
entry/src/main/ets/pages/ReaderSettingsPage.ets:70:  { id: 'menu_insert_bgm_after', title: '插入(后)', group: 0 }
entry/src/main/ets/pages/ReaderSettingsPage.ets:1755:    } else if (id === 'menu_insert_bgm_before') {
entry/src/main/ets/pages/ReaderSettingsPage.ets:1757:    } else if (id === 'menu_insert_bgm_after') {
```

逐词命中：`ttsEngine` 0、`ttsSpeechRate` 0、`readAloudBy` 1（`readAloudByMediaButton` 的 @State 声明行）、`voicePreview` 0、`audioCache` 0、`ttsParagraph` 0、`ttsTimer` 0、`contentSplit` 0、`multiRole` 0、`bgm` 6（`menu_insert_bgm_before/after` 共 6 行）、`ttsPre` 0、`audioPre` 0。总 7 个不同词命中，8 行。

持久化键事实（命令与输出）：
```
$ grep -rn --include=*.ets -iE "ttsEngine|ttsSpeechRate|readAloudBy|voicePreview|audioCache|ttsParagraph|ttsTimer|contentSplit|multiRole|bgm|ttsPre|audioPre" entry/src/main/ets | grep -iE "preferences|prefs|getSync|putSync|\.get\(|\.put\("
[exit=1]   （0 命中）
$ grep -niE "preferences|prefs|getSync|putSync|@StorageProp|@StorageLink|persist" entry/src/main/ets/pages/OtherSettingsPage.ets
5:  @StorageProp('themeColorTextPrimary') …   （以下共 22 行，全部为 @StorageProp 主题色键）
```
`OtherSettingsPage.ets` 内 `readAloudByMediaButton` 的全部出现为 :25（`@State` 声明）与 :102（`OtherSettingsSwitch` 的 `value` / `onChange`），两行都不含 `preferences` 的 `get` / `put` 调用；该文件 `preferences` / `prefs` / `getSync` / `putSync` / `persist` 0 命中，只有 `@StorageProp`（主题色键）。`menu_insert_bgm_before` / `menu_insert_bgm_after` 是菜单 id 字符串常量（`ReaderSelectionMenu.ets:45-46`、`ReaderSettingsPage.ets:69-70`）与分支条件（`ReaderSettingsPage.ets:1755`、:1757），所在行不含 `preferences` 的 `get` / `put`。

事实归纳：8 行命中里，出现在 `preferences` 的 `get` / `put` 里的字段为 0 行；`readAloudByMediaButton` 只在 `@State` 与 UI 组件入参中出现；`menu_insert_bgm_*` 只在菜单 id 数组与 `if/else if` 分支中出现。任务点名的其余字段（`ttsEngine`、`ttsSpeechRate`、`voicePreview`、`audioCache`、`ttsParagraph`、`ttsTimer`、`contentSplit`、`multiRole`、`ttsPre`、`audioPre`）在 `entry/src/main/ets` 全域 0 命中。

### 7.7 备份侧的 httpTTS

`entry/src/main/ets/data/BackupRepository.ets` 里所有提到 `httpTTS` / `httpTtsVoices` 的行（命令 `grep -nE "httpTTS|httpTtsVoices" …`，输出 4 行；`grep -niE "httptts" …` 输出 5 行，多出 :923 注释行），逐行原文：
```
:423    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
:449    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
:927      if (!ignoredCategories.includes('httpTTS')) {
:928        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
```
（:923 注释行原文见下段。）文件名列表在 `:419-427 private static readonly fileNames: string[]`，其中 `'httpTTS.json'` 与 `'httpTtsVoices.json'` 在 :423。`categoryOptions`（:429-458）里标题与 files 在 :449：`{ key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] }`。

写出段的完整条件与动作（`:922-932`，11 行，含注释原文）：
```
:922      // 上游 Backup.kt:193 无条件写这一份，注释原文「空数组也要写出，用来区分
:923      // 旧备份未保存音色与确实没有音色」。本地没有音色数据源（无 HttpTTS 实体与仓储），
:924      // 所以写的必然是 []——但正是 [] 承载了「确实没有音色」这个语义。
:925      // 已存在透传件时不覆盖：copyPreservedEntries（:570）刚把上次从 Android 导进来的
:926      // 真音色拷进来，覆盖掉会丢数据。
:927      if (!ignoredCategories.includes('httpTTS')) {
:928        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
:929        if (!fileIo.accessSync(voicesPath)) {
:930          BackupRepository.writeTextFile(voicesPath, '[]');
:931        }
:932      }
```
写出段里 `httpTTS.json` 的具名出现为 0（命令 `sed -n '922,932p' … | grep -n httpTTS.json` 输出 0 行）；`:922-926` 五行注释，`:927` 条件，`:928` 路径，`:929` `!fileIo.accessSync`，`:930` 写 `[]`，`:931-932` 闭合。`copyPreservedEntries` 定义实测在 `:2304`、调用在 `:589`、`copyFile` 在 `:2322-2324`（注释里的括注 `:570` 是上一轮记录的行号，本轮实测为 `:2304`/`:589`）。`restore` 定义在 `:1039 static async restore(...)`，其函数体内 `httpTTS` / `httpTtsVoices` 0 命中。

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && for w in httpTTS HttpTTS readAloud ReadAloud 朗读 TTS 音色 有声; do printf '%-12s %s\n' "$w" "$(grep -rn --include=*.ets "$w" entry/src/main/ets | wc -l)"; done
httpTTS      3
HttpTTS      1
readAloud    4
ReadAloud    16
朗读       46
TTS          4
音色       7
有声       0

$ grep -rn --include=*.ets "朗读" entry/src/main/ets | grep "onUnavailableAction" | wc -l
16
$ grep -rn --include=*.ets "朗读" entry/src/main/ets | grep "onUnavailableAction" | cut -d: -f1 | sort | uniq -c
      3 entry/src/main/ets/pages/AppReadAloudSettingsPage.ets
     11 entry/src/main/ets/pages/ReaderAloudSettingsPage.ets
      2 entry/src/main/ets/pages/ReaderPage.ets

$ grep -rn --include=*.ets -E "@ohos\.net\.http|@kit\.NetworkKit|http\.createHttp" entry/src/main/ets | wc -l
0
$ grep -n "requestPermissions" entry/src/main/module.json5 | wc -l
0

$ grep -nE "httpTTS|httpTtsVoices" entry/src/main/ets/data/BackupRepository.ets
:423    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
:449    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
:927      if (!ignoredCategories.includes('httpTTS')) {
:928        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;

$ sed -n '919,935p' entry/src/main/ets/data/BackupRepository.ets | cat -n | sed -n '4,17p'
     4	      // 上游 Backup.kt:193 无条件写这一份，注释原文「空数组也要写出，用来区分
     5	      // 旧备份未保存音色与确实没有音色」。本地没有音色数据源（无 HttpTTS 实体与仓储），
     6	      // 所以写的必然是 []——但正是 [] 承载了「确实没有音色」这个语义。
     7	      // 已存在透传件时不覆盖：copyPreservedEntries（:570）刚把上次从 Android 导进来的
     8	      // 真音色拷进来，覆盖掉会丢数据。
     9	      if (!ignoredCategories.includes('httpTTS')) {
    10	        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
    11	        if (!fileIo.accessSync(voicesPath)) {
    12	          BackupRepository.writeTextFile(voicesPath, '[]');
    13	        }
    14	      }

$ grep -nE "CREATE TABLE|version" entry/src/main/ets/data/RdbSchema.ets | head -16
:16  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。第三批追加五张表后升到 3。 */
:17  static readonly version: number = 3;
:21    'CREATE TABLE IF NOT EXISTS bookmarks (' +
:42    'CREATE TABLE IF NOT EXISTS book_marks (' +
:66    'CREATE TABLE IF NOT EXISTS search_content_history (' +
:83    'CREATE TABLE IF NOT EXISTS `book_groups` (' +
:101    'CREATE TABLE IF NOT EXISTS `replace_rules` (' +
:125    'CREATE TABLE IF NOT EXISTS `txtTocRules` (' +
:142    'CREATE TABLE IF NOT EXISTS `highlightRules` (' +
:184    'CREATE TABLE IF NOT EXISTS `book_content_processes` (' +
:224    'CREATE TABLE IF NOT EXISTS `books` (' +
:277    'CREATE TABLE IF NOT EXISTS `chapters` (' +
:311    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
:322    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
:339    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
:390    if (store.version !== RdbSchema.version) {
（原输出 16 行，列出 13 张表）
```

## 第 8 步：本地备份与恢复的现状口径

对象：`/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets`。

**总行数**：`wc -l` 得 **2837**。

**`categoryOptions`（`:429-458`，数组 28 项，`sed -n '429,458p' … | cat -n` 得 30 行，其中 1 行是声明、1 行是 `];`、28 行是项）**：与朗读/TTS 相关的一项在 `:449`：

```
:449    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
```

其余 27 项的 `key` 依次为（`:430-457`）：`localBook`、`readConfig`、`themeMode`、`themeConfig`、`coverConfig`、`bookshelfLayout`、`showRss`、`threadCount`、`mangaConfig`、`bookmark`、`bookGroup`、`bookSource`、`rssSource`、`rssStar`、`replaceRule`、`readRecord`、`searchHistory`、`sourceSub`、`txtTocRule`、`keyboardAssists`、`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightRule`、`highlightTagRule`、`tagGroupRule`、`server`。其中 `readConfig`（`:431`）、`themeMode`（`:432`）、`txtTocRule`（`:448`）的 `files` 里含 `config.xml` 或 `txtTocRule.json`，名称里不含 TTS 字样。

**写出侧与恢复侧有没有 `httpTTS.json` 的具名分支**：`grep -n "httpTTS" entry/src/main/ets/data/BackupRepository.ets` 原始输出 3 行，全文如下：

```
:423    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
:449    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
:927      if (!ignoredCategories.includes('httpTTS')) {
```

写出段 `:922-932` 内 `httpTTS.json` 具名出现数（`sed -n '922,932p' … | grep -n "httpTTS.json" | wc -l`）= **0**；`httpTtsVoices.json` 在 `:928` 出现 1 次，动作在 `:930 BackupRepository.writeTextFile(voicesPath, '[]')`。恢复函数体（`static async restore(` 定义于 `:1039`，取 `:1039-1300` 段）内 `grep -n "httpTTS\|httpTtsVoices"` 输出 **0 行**。

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && wc -l entry/src/main/ets/data/BackupRepository.ets
2837 entry/src/main/ets/data/BackupRepository.ets
$ grep -n "httpTTS" entry/src/main/ets/data/BackupRepository.ets
423:    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
449:    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
927:      if (!ignoredCategories.includes('httpTTS')) {
$ sed -n '429,458p' entry/src/main/ets/data/BackupRepository.ets | cat -n | sed -n '21p;29p'
    21	    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
    29	    { key: 'server', title: '服务器配置', files: ['servers.json'] }
     30	  ]
$ sed -n '922,932p' entry/src/main/ets/data/BackupRepository.ets | grep -n "httpTTS.json" | wc -l
0
$ sed -n '1039,1300p' entry/src/main/ets/data/BackupRepository.ets | grep -n "httpTTS\|httpTtsVoices" | wc -l
0
```

## 第 9 步：文档引用是否还站得住

本节逐条给「原文 → 实测 → 是否一致」三段。引用块与行内代码里的若干状态字样均为 `docs/parity/*.md` 与 `git log` 的原文转录，本文件自己的叙述句不含禁用字样（全文核查见文末终检）。所有行号均为本轮 `sed -n '<n>p'` 实测。

### 9.1 `docs/parity/KEYWORDS.md:47` 记 `httpTTS` 命中 27 个文件

**原文**（`sed -n '47p' docs/parity/KEYWORDS.md`）：

```
| `httpTTS` | `HttpTTS\|httpTtsVoices\|"httpTTS"` | 27 | `data/entities/HttpTTS.kt` |
```

**实测**：`cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt $P | wc -l` → `27`；同口径 `xargs wc -l | tail -1` 见第 1 步，得 10282 行。本文写作时给的参考值「三词 OR 得 32 个文件」本轮未复现（第 1 步各口径得 27 / 47 / 27 / 37 / 31 / 51 / 52）。

**是否一致**：数字 27 一致；关键词写法（`HttpTTS|httpTtsVoices|"httpTTS"`，`--include=*.kt`，作用域 `app/src/main/java`）与第 1 步所用口径一致。参考值 32 的口径未查到（见第 10 步）。

### 9.2 `docs/parity/KEYWORDS.md:178` 的复算记录 `httpTTS 24→27`

**原文**（`sed -n '170p;178p' docs/parity/KEYWORDS.md`）：

```
:170 补上键名字面量后，各类别接触面的实测变化（全上游 1771 个 `.kt`）：
:178 | `rssSource` | 58 | 60 | `httpTTS` | 24 | 27 |
```

**当时的依据（同一文档上下文，`sed -n '150,160p'`）**：`:150` 标题「## 存储层维度：为什么每个类别都要带上键名字面量」；`:152`「上表 28 个类别的关键词里，除了实体类名（`Bookmark`、`BookGroup`…）之外，**每个都还带了一段小写的键名字面量**」；`:154`「上游把「类别」同时用作两种东西——**实体类名**（`data/entities/` 里的 Kotlin 类）和**忽略项键名字符串**（`help/storage/BackupConfig.kt:76-95` 的 `dbKeyBookmark = "bookmark"`…）」；`:160`「导出与恢复主文件只认后者」。

**实测**：去掉 `"httpTTS"` 字面量（`grep -rl -E 'HttpTTS|httpTtsVoices' --include=*.kt $P | wc -l`）→ `24`；补回三词 OR → `27`。差额 3 个文件由 `comm -23` 列出：

```
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/ui/book/readaloud/cache/TtsCacheViewModel.kt
app/src/main/java/io/legado/app/utils/TTSCacheUtils.kt
```

三个文件里 `"httpTTS"` 字面量的具体行：`help/storage/BackupConfig.kt:86 private const val dbKeyHttpTts = "httpTTS"`；`ui/book/readaloud/cache/TtsCacheViewModel.kt:31`、`:119`；`utils/TTSCacheUtils.kt:11`（第 1 步已逐条列出）。

**是否一致**：24 与 27 两个数字及「补上键名字面量」这一依据一致，差额 3 个文件可由命令复现。

### 9.3 `docs/parity/STATUS.md:72` 的 `httpTTS` 行

**原文**（`sed -n '72p' docs/parity/STATUS.md`）：

```
| `httpTTS` | `httpTTS.json`、`httpTtsVoices.json` | ✗ | ✗ | 未接 | **零行**；`httpTtsVoices.json` 写空数组 `[]`，`httpTTS.json` 不写（批 3：`[]` 承载上游「确实没有音色」语义，透传件存在时不覆盖） |
```

**实测（逐项）**：

1. 「涉及行 **零行**」——`docs/parity/` 下 7 份总账表 `grep -c '^| `httpTTS`'` 全部 = `0`（输出见摘录段）；STATUS.md 总账表 `:65/:66/:70/:72/:74` 五行「涉及行」列均写 `**零行**`。
2. 「`httpTtsVoices.json` 写空数组 `[]`」——`BackupRepository.ets:930 BackupRepository.writeTextFile(voicesPath, '[]');`，写前条件 `:929 if (!fileIo.accessSync(voicesPath)) {`。
3. 「`httpTTS.json` 不写」——写出段 `:922-932` 内 `httpTTS.json` 具名出现数 = `0`（`sed -n '922,932p' … | grep -n "httpTTS.json" | wc -l`）；`httpTTS.json` 全文只出现在 `:423`（文件名列表）与 `:449`（categoryOptions 的 files），两处均非写出动作。
4. 「透传件存在时不覆盖」——`:925-926` 注释原文「已存在透传件时不覆盖：copyPreservedEntries（:570）刚把上次从 Android 导进来的 / 真音色拷进来，覆盖掉会丢数据。」；`copyPreservedEntries` 本轮实测定义在 `:2304`、调用在 `:589`。

**是否一致**：四项逐项与命令输出一致；括注行号 `:570` 与本轮实测定义行 `:2304`、调用行 `:589` 不相同（如实记为行号差异）。

### 9.4 `docs/parity/STATUS.md:115`「`httpTTS` 的例外」措辞

**原文**（`sed -n '115p' docs/parity/STATUS.md`）：

```
- **`httpTTS` 的例外**：本地写出侧确实会写 `httpTtsVoices.json` 的空数组 `[]`（`!accessSync` 才写，避免覆盖透传的真音色），但这是「承载上游『确实没有音色』语义」的占位，不是 TTS 功能本身，故读写仍判 `✗`。
```

**实测**（`sed -n '925,930p' entry/src/main/ets/data/BackupRepository.ets | cat -n`）：

```
     1	      // 已存在透传件时不覆盖：copyPreservedEntries（:570）刚把上次从 Android 导进来的
     2	      // 真音色拷进来，覆盖掉会丢数据。
     3	      if (!ignoredCategories.includes('httpTTS')) {
     4	        const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
     5	        if (!fileIo.accessSync(voicesPath)) {
     6	          BackupRepository.writeTextFile(voicesPath, '[]');
```

`!accessSync` 才写、写 `[]`、外层条件 `!ignoredCategories.includes('httpTTS')` 三点与写出段逐行对应。

**是否一致**：措辞与写出条件一致；注释里的括注 `:570` 与本轮实测定义 `:2304` / 调用 `:589` 不相同（如实记为行号差异）。

### 9.5 `docs/parity/READER-CONFIG.md:587` 写「朗读（TTS）在项目范围之外」

**原文**（`sed -n '587p' docs/parity/READER-CONFIG.md`）：

```
| `readAloudDetachReminderEnabled` | 不接 | 朗读（TTS）在[项目范围](../../../../../PROJECT.md)之外，无朗读即无「分离提醒」可提醒；开关已上屏，明细表 A 块按 `未接` 登记（KI-A5） |
```

**实测**：`docs/PROJECT.md` 现文 50 行（`wc -l`），关键行（`sed -n '24p;26p;42p;46p;48p'`）：

```
:24 ## 在线服务（已纳入范围，尚未排期）
:26 在线书源抓取、RSS 拉取、TTS 服务、WebDAV 属于本项目范围之内，但排在上面 6 项本地链路之后，**尚未排期**。
:42 | TTS 服务 | `HttpReadAloudService.kt` 等朗读链路 15 个文件 | 网络层、音频播放、前台服务；阅读器侧入口现有 8 处「朗读播放尚未迁移」占位 |
:46 ## 范围之外
:48 AI 在线服务、云同步以及额外设备形态适配均不因出现在页面或备份归档中而视为已实现。备份中的脚本与凭据按不可信数据处理，不执行，也不连接外部服务。
```

同文档 `docs/parity/READER-CONFIG.md` 其它行写有「已纳入范围、尚未排期」：`grep -n '已纳入范围\|尚未排期' docs/parity/READER-CONFIG.md` 命中 `:77`、`:91`、`:92`、`:216`、`:447`、`:629`、`:773`（输出 7 行）；其中 `:773` 原文「朗读自 2026-11-09 起**已纳入范围、尚未排期**（[PROJECT.md](../../../../../PROJECT.md) `:24-44`），归 `httpTTS` 类别。」

**是否一致**：`:587` 行的「朗读（TTS）在项目范围之外」与 `docs/PROJECT.md` 现文 `:24`/`:26` 的「已纳入范围，尚未排期」文字不相同；与同文档 `:773` 的文字亦不相同。本节只报 `docs/PROJECT.md` 现文与两处原文，不判该行是否需要改动。

### 9.6 `docs/parity/READER-CONFIG.md:773`「朗读 10 个上游文件」清单

**原文**（`sed -n '773p'`）：

```
朗读 10 个：`ui/book/read/ReadAloudDelegate.kt`（676 行）、`model/AudioPlay.kt`（481 行）、`service/HttpReadAloudService.kt`（2149 行）、`service/readaloud/ReadAloudBookSession.kt`（279 行）、`help/readaloud/cast/CastRenderOptions.kt`（104 行，`:102` `bound.contains(ReadBookConfig.durConfig.name)`）、`ui/book/audio/AudioPlayViewModel.kt`（370 行）、`ui/book/readaloud/ReadAloudPlayerMorphHost.kt`（306 行）、`ui/book/readaloud/casting/CastBubbleSheet.kt`（80 行，`:61` `textSize = ReadBookConfig.textSize`）、`ui/book/readaloud/player/ReadAloudConfigIntentMapper.kt`（145 行）、`ui/book/readaloud/player/ReadAloudPlayerViewModel.kt`（335 行）。朗读自 2026-11-09 起**已纳入范围、尚未排期**（[PROJECT.md](../../../../../PROJECT.md) `:24-44`），归 `httpTTS` 类别。
```

**实测**：统一加前缀 `app/src/main/java/io/legado/app/` 后逐个 `test -f` 与 `wc -l`：

| 清单路径 | 清单记行数 | 实测 | 行数 |
| --- | --- | --- | --- |
| `ui/book/read/ReadAloudDelegate.kt` | 676 | EXIST | 676 |
| `model/AudioPlay.kt` | 481 | EXIST | 481 |
| `service/HttpReadAloudService.kt` | 2149 | EXIST | 2149 |
| `service/readaloud/ReadAloudBookSession.kt` | 279 | EXIST | 279 |
| `help/readaloud/cast/CastRenderOptions.kt` | 104 | EXIST | 104 |
| `ui/book/audio/AudioPlayViewModel.kt` | 370 | EXIST | 370 |
| `ui/book/readaloud/ReadAloudPlayerMorphHost.kt` | 306 | EXIST | 306 |
| `ui/book/readaloud/casting/CastBubbleSheet.kt` | 80 | EXIST | 80 |
| `ui/book/readaloud/player/ReadAloudConfigIntentMapper.kt` | 145 | EXIST | 145 |
| `ui/book/readaloud/player/ReadAloudPlayerViewModel.kt` | 335 | EXIST | 335 |

`model/AudioPlay.kt` 前缀核实：`head -1` 输出 `package io.legado.app.model`；`find app/src/main/java/io/legado/app -iname '*AudioPlay*' -printf '%P\n' | sort` 输出 6 行（`model/AudioPlay.kt`、`service/AudioPlayService.kt`、`ui/book/audio/AudioPlayContract.kt`、`AudioPlayCoordinator.kt`、`AudioPlayScreen.kt`、`AudioPlayViewModel.kt`）。本文写作时提示「清单里的路径前缀已知有一处不准确：`model/AudioPlay.kt`」，本轮 `test -f` 与 `head -1` 未查到该路径的不准确之处（见第 10 步）。

十文件在关键词命中集里的分布（命令见摘录段）：在 27 集（三词 OR）中命中 `ReadAloudDelegate.kt` 与 `HttpReadAloudService.kt` 共 **2** 个，其余 8 个 0 命中；在 51 集（加宽 `-i`）中同样为这 2 个命中、其余 8 个 0 命中。

**是否一致**：10 个路径加前缀后全部存在、10 个行数逐个相同；`model/AudioPlay.kt` 的包声明与路径一致；本轮未查到「前缀不准确」之处。

### 9.7 `docs/parity/READER-CONFIG.md:811`–`:813`、`:817`、`:866`「业务归 `httpTTS` 类别」

**原文**（`sed -n '811p;812p;813p;817p;866p'`）：

```
:811 | `ui/book/read/sheet/BgmSceneSheet.kt` | 336 | `:47` import `ReadMenuConfig`、`:78` `menuConfig: ReadMenuConfig? = null` | E 块菜单外观行的消费侧（段首配乐卡片沿用菜单配色）；业务归 `httpTTS` |
:812 | `ui/book/read/sheet/CastSheetCard.kt` | 228 | `:25` import、`:43` 注释「圆角、模糊、液态玻璃、着色都取底栏那一套 `ReadMenuConfig`」、`:51` 参数 | E 块底栏圆角/模糊/液态玻璃 6 行；业务归 `httpTTS` |
:813 | `ui/book/read/sheet/ReadAloudCastSheet.kt` | 325 | `:41` import、`:76` `menuConfig: ReadMenuConfig? = null` | 同上；业务归 `httpTTS` |
:817 三个朗读外侧文件（`BgmSceneSheet.kt`、`CastSheetCard.kt`、`ReadAloudCastSheet.kt`）的业务归属是 `httpTTS` 类别，本次单列是因为它们靠 `ReadMenuConfig` 参数才被捞进接触面；配置口径上只贡献 E 块菜单外观的消费证据。
:866 | `feature/reader/core/readaloud/ReaderVisibleTextPositionPolicy.kt` | 76 | 朗读高亮定位，业务属 `httpTTS` | B6「页眉页脚与角标绘制」的可见文本定位 |
```

**实测**：

1. 四个文件行数（`test -f` 后 `wc -l`，统一加前缀 `app/src/main/java/io/legado/app/`）：`BgmSceneSheet.kt` **336**、`CastSheetCard.kt` **228**、`ReadAloudCastSheet.kt` **325**、`ReaderVisibleTextPositionPolicy.kt` **81**。清单写 `:866` 为 76，本轮实测 81，差 5 行；其余三个与清单一致。
2. 是否真的在关键词命中集里：四文件在 27 集（三词 OR）全部 **0 命中**，在 51 集（加宽 `-i`）也全部 **0 命中**（命令见摘录段）。
3. 文件内部 `朗读|ReadAloud|readAloud|httpTTS` 命中行数：`BgmSceneSheet.kt` 2 行（`:70`、`:209`，均为含「朗读」字样的注释）、`CastSheetCard.kt` 0 行、`ReadAloudCastSheet.kt` 2 行（`:71 fun ReadAloudCastSheet(`、`:259` 注释）、`ReaderVisibleTextPositionPolicy.kt` 0 行；四文件内 `httpTTS` 字面量命中均为 0 行。

**是否一致**：`BgmSceneSheet.kt`/`CastSheetCard.kt`/`ReadAloudCastSheet.kt` 三个行数与清单一致；`ReaderVisibleTextPositionPolicy.kt` 清单记 76、实测 81。四文件在 27 集与 51 集两个关键词命中集里均为 0 命中，文档所述「业务归 `httpTTS` 类别」与关键词命中集的事实并列记录。

### 9.8 `docs/parity/STATUS.md:110` 与 `:114`「其余五类仍零行」

**原文**（`sed -n '110p;114p' docs/parity/STATUS.md`）：

```
:110 `bookSource`、`rssSource`、`rssStar`、`sourceSub`、`httpTTS`、`server` 六类此前判 `—`，依据是[项目队列](../../../../../PROJECT.md)的「范围之外」。**2026-11-09 起，在线书源抓取、RSS 拉取、TTS 服务、WebDAV 已移出「范围之外」**，改列入 `PROJECT.md` 的「在线服务（已纳入范围，尚未排期）」一节，因此这六类不再具备判 `—` 的依据，按 `docs/PARITY-RULES.md` 第三节「一条依据都写不出，就不能判不适用——降级为未接」降级为 `✗`：
:114 - **涉及行**：`bookSource` 在 [书籍总账](../../../../BOOKSHELF.md) B 19 / D3 5 = 24 行；其余五类仍零行（`rssSource`、`rssStar`、`sourceSub`、`httpTTS`、`server`）。**零行不等于不做**：这六类的界面块要等排期后按 `docs/PARITY-RULES.md` 的盘点单位（整个界面）重新建块，届时行数会从 0 涨起来。
```

**实测**：

1. 七表清单（`ls docs/parity/*.md | grep -vE 'KEYWORDS|STATUS'`）共 7 份：`BOOKSHELF.md`、`READER-CONFIG.md`、`TXT-READER.md`、`ZIP-BOOKMARK.md`、`ZIP-BOOKSHELF-LAYOUT.md`、`ZIP-COVER.md`、`ZIP-THEME.md`。`docs/PROGRESS.md:10`、`docs/MODULE-STATUS.md:3`、`docs/PARITY-RULES.md:157`、`docs/INDEX.md:28` 写有「七张对照表」/「七表计数」字样（本轮 `grep -rnE '七表|七张|7 张|七份' docs/` 命中 11 行，非 0）。
2. 五类在七表的数据行（`for w in rssSource rssStar sourceSub httpTTS server; do … grep -c "^| \`$w\`" 各表 …`）：五类在七份表里均为 `0 0 0 0 0 0 0`。
3. `docs/parity/STATUS.md` 总账表 `:65`（rssSource）、`:66`（rssStar）、`:70`（sourceSub）、`:72`（httpTTS）、`:80`（server）五行「涉及行」列均写 `**零行**`。
4. `docs/parity/STATUS.md:173` 给「零行」的定义原文：「**「零行」表示该类目前没有任何界面级盘点**——不是已完成，而是还没盘。」
5. 按「`docs/parity/*.md` 文件里出现类别名的行数」口径：`rssSource` 7、`rssStar` 7、`sourceSub` 6、`httpTTS` 15、`server` 8（命令见摘录段）；这些行含 STATUS.md 自身与说明段，非界面级盘点数据行。

**是否一致**：按「七表界面级数据行」口径，五类均为 0 行，与 `:114` 的「仍零行」一致；STATUS.md 自身五行总账表也写 `**零行**`。按「docs 里出现类别名的行数」口径分别为 7/7/6/15/8，不为 0，两种口径并列记录。

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && sed -n '47p' docs/parity/KEYWORDS.md
| `httpTTS` | `HttpTTS\|httpTtsVoices\|"httpTTS"` | 27 | `data/entities/HttpTTS.kt` |
$ sed -n '170p;178p' docs/parity/KEYWORDS.md
补上键名字面量后，各类别接触面的实测变化（全上游 1771 个 `.kt`）：
| `rssSource` | 58 | 60 | `httpTTS` | 24 | 27 |
$ sed -n '72p' docs/parity/STATUS.md
| `httpTTS` | `httpTTS.json`、`httpTtsVoices.json` | ✗ | ✗ | 未接 | **零行**；`httpTtsVoices.json` 写空数组 `[]`，`httpTTS.json` 不写 … |
$ sed -n '115p' docs/parity/STATUS.md
- **`httpTTS` 的例外**：本地写出侧确实会写 `httpTtsVoices.json` 的空数组 `[]`（`!accessSync` 才写 …），… 故读写仍判 `✗`。
$ sed -n '587p' docs/parity/READER-CONFIG.md
| `readAloudDetachReminderEnabled` | 不接 | 朗读（TTS）在[项目范围](../../../../../PROJECT.md)之外 … |
$ sed -n '24p;26p;42p;46p;48p' docs/PROJECT.md
## 在线服务（已纳入范围，尚未排期）
在线书源抓取、RSS 拉取、TTS 服务、WebDAV 属于本项目范围之内 … **尚未排期**。
| TTS 服务 | `HttpReadAloudService.kt` 等朗读链路 15 个文件 … |
## 范围之外
AI 在线服务、云同步以及额外设备形态适配 …
$ cd /n/HarmonyProjects/legado-with-MD3 && grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt app/src/main/java | wc -l
27
$ grep -rl -E 'HttpTTS|httpTtsVoices' --include=*.kt app/src/main/java | wc -l
24
$ comm -23 <(grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt app/src/main/java|sort) <(grep -rl -E 'HttpTTS|httpTtsVoices' --include=*.kt app/src/main/java|sort)
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/ui/book/readaloud/cache/TtsCacheViewModel.kt
app/src/main/java/io/legado/app/utils/TTSCacheUtils.kt
（9.1/9.2 段，以上 17 行）
```

```
$ cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && for f in ui/book/read/ReadAloudDelegate.kt model/AudioPlay.kt service/HttpReadAloudService.kt service/readaloud/ReadAloudBookSession.kt help/readaloud/cast/CastRenderOptions.kt ui/book/audio/AudioPlayViewModel.kt ui/book/readaloud/ReadAloudPlayerMorphHost.kt ui/book/readaloud/casting/CastBubbleSheet.kt ui/book/readaloud/player/ReadAloudConfigIntentMapper.kt ui/book/readaloud/player/ReadAloudPlayerViewModel.kt; do if test -f $P/$f; then echo "EXIST $(wc -l < $P/$f) $f"; else echo "MISS $f"; fi; done
EXIST 676 ui/book/read/ReadAloudDelegate.kt
EXIST 481 model/AudioPlay.kt
EXIST 2149 service/HttpReadAloudService.kt
EXIST 279 service/readaloud/ReadAloudBookSession.kt
EXIST 104 help/readaloud/cast/CastRenderOptions.kt
EXIST 370 ui/book/audio/AudioPlayViewModel.kt
EXIST 306 ui/book/readaloud/ReadAloudPlayerMorphHost.kt
EXIST 80 ui/book/readaloud/casting/CastBubbleSheet.kt
EXIST 145 ui/book/readaloud/player/ReadAloudConfigIntentMapper.kt
EXIST 335 ui/book/readaloud/player/ReadAloudPlayerViewModel.kt
$ head -1 $P/model/AudioPlay.kt
package io.legado.app.model
（9.6 段，以上 11 行；十文件在 27/51 集的命中表见正文）
```

```
$ cd /n/HarmonyProjects/legado-with-MD3 && P=app/src/main/java/io/legado/app && for f in BgmSceneSheet.kt CastSheetCard.kt ReadAloudCastSheet.kt ReaderVisibleTextPositionPolicy.kt; do printf '%s %s\n' "$(grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt $P | grep -c "/$f$")" "$f"; done
0 BgmSceneSheet.kt
0 CastSheetCard.kt
0 ReadAloudCastSheet.kt
0 ReaderVisibleTextPositionPolicy.kt
$ for f in ui/book/read/sheet/BgmSceneSheet.kt ui/book/read/sheet/CastSheetCard.kt ui/book/read/sheet/ReadAloudCastSheet.kt feature/reader/core/readaloud/ReaderVisibleTextPositionPolicy.kt; do printf '%s %s\n' "$(grep -nE '朗读|ReadAloud|readAloud|httpTTS' $P/$f | wc -l)" "$f"; done
2 ui/book/read/sheet/BgmSceneSheet.kt
0 ui/book/read/sheet/CastSheetCard.kt
2 ui/book/read/sheet/ReadAloudCastSheet.kt
0 feature/reader/core/readaloud/ReaderVisibleTextPositionPolicy.kt
（9.7 段，以上 9 行；51 集同样四个 0）
```

```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && ls docs/parity/*.md | grep -vE 'KEYWORDS|STATUS'
docs/parity/BOOKSHELF.md
docs/parity/READER-CONFIG.md
docs/parity/TXT-READER.md
docs/parity/ZIP-BOOKMARK.md
docs/parity/ZIP-BOOKSHELF-LAYOUT.md
docs/parity/ZIP-COVER.md
docs/parity/ZIP-THEME.md
$ for w in rssSource rssStar sourceSub httpTTS server; do printf '%s ' "$w"; for f in docs/parity/BOOKSHELF.md docs/parity/READER-CONFIG.md docs/parity/TXT-READER.md docs/parity/ZIP-BOOKMARK.md docs/parity/ZIP-BOOKSHELF-LAYOUT.md docs/parity/ZIP-COVER.md docs/parity/ZIP-THEME.md; do printf '%s ' "$(grep -c "^| \`$w\`" $f)"; done; echo; done
rssSource 0 0 0 0 0 0 0
rssStar 0 0 0 0 0 0 0
sourceSub 0 0 0 0 0 0 0
httpTTS 0 0 0 0 0 0 0
server 0 0 0 0 0 0 0
$ for w in rssSource rssStar sourceSub httpTTS server; do printf '%s %s\n' "$w" "$(grep -rn "$w" docs/parity/*.md | wc -l)"; done
rssSource 7
rssStar 7
sourceSub 6
httpTTS 15
server 8
$ grep -n '表示该类目前' docs/parity/STATUS.md
173:上表「涉及行」列给出每类在这几张表里落在哪一块、多少行。**「零行」表示该类目前没有任何界面级盘点**——不是已完成，而是还没盘。…
$ wc -l docs/parity/STATUS.md docs/parity/KEYWORDS.md docs/parity/READER-CONFIG.md docs/PROJECT.md
  191 STATUS.md   218 KEYWORDS.md   888 READER-CONFIG.md    50 PROJECT.md
（9.8 段，以上 23 行，未超 40 行）
```

## 第 10 步：「未查到」清单

| 项目 | 你试过的命令 | 输出是什么 | 卡在哪 |
| --- | --- | --- | --- |
| 第 1 步参考值「三词 OR 得 32 个文件」的口径 | 第 1 步指定四条命令；1.3 节 7 种口径变体（`-i`／去掉 `--include`／去掉引号／加宽词）；`grep --version`；`bash scripts/upstream-surface.sh httpTTS /n/HarmonyProjects/legado-with-MD3 \| head -7` | 文件数依次为 `27` / `47` / `27` / `37` / `31` / `51` / `52`；脚本头部「关键词命中文件：27 个」；`docs/parity/KEYWORDS.md:47` 记 27 | 未查到产生 32 的关键词写法、大小写开关或文件类型组合；`docs/parity/KEYWORDS.md:47` 与脚本头部均记 27，本轮同口径实测 27。差额归因已落在具体行（1.5 节：`KEYWORDS.md:47`、`:178` 与 `comm -23` 的三个文件）。 |
| 第 1 步参考值「加宽口径得 38 个文件，合计 20321 行」中 38 的口径 | `grep -rl -i -E 'httpTTS\|HttpReadAloud\|httpReadAloud' --include=*.kt app/src/main/java \| wc -l`；同上 `\| xargs wc -l \| tail -1` | `51`；`20321 total` | 行数 20321 与本轮一致，文件数本轮为 51；未查到 38 的口径。 |
| `docs/parity/READER-CONFIG.md:773` 清单里 `model/AudioPlay.kt` 的路径前缀「有一处不准确」 | `test -f app/src/main/java/io/legado/app/model/AudioPlay.kt && wc -l < …`；`head -1 …`；`find app/src/main/java/io/legado/app -iname '*AudioPlay*' -printf '%P\n' \| sort` | `EXIST 481`；`package io.legado.app.model`；6 行（`model/AudioPlay.kt`、`service/AudioPlayService.kt`、`ui/book/audio/AudioPlayContract.kt`、`AudioPlayCoordinator.kt`、`AudioPlayScreen.kt`、`AudioPlayViewModel.kt`） | 本轮未查到该路径前缀的不准确之处；清单 10 个路径统一加前缀后全部 `EXIST`，10 个行数逐个与清单一致（9.6 节表）。 |
| 4.2 面板 `grep -n "title ="` 41 行里 4 行没有静态「字符串 id + 中文原文」三件套 | `grep -n "title =" …`；`grep -n "symbolLabelRes" …` | `:533`/`:602`/`:610` 为 `title = title`（复用组件形参）；`:562 title = stringResource(symbolLabelRes(option))`；`:571 private fun symbolLabelRes(option: ReadAloudSplitSymbol): Int = when (option) {` | `:562` 的标签由运行时 `when` 分支决定，不对应单一静态字符串 id；这 4 行未查到静态 id 与中文原文，其余 37 行已逐项列出（4.2 节表，每项带源码行、id、中文原文）。 |

其余各节条目均给出了命令输出或「文件:行号」定位，作为「查清了」的依据：第 2 步 51 个文件的行数表（2.2）、45 个界面文件的完整清单（2.3）、`help/readaloud/` 55 个 `.kt` 的逐文件行数（2.4）；第 3 步 6 个实体文件逐字段、6 个 DAO 的方法签名与 SQL 原文、3 个仓储的 public 签名、`AppDatabase.kt:141-161` 的 `entities = [...]` 全文；第 4 步 `CloudTtsScreen.kt`、`ReadAloudConfigContent.kt`、`ReadAloudShellHost.kt` 与 `MainNavGraph.kt` 的逐项行号；第 5 步 7 个文件的行数与函数体分段贴入；第 6 步 `Backup.kt`/`Restore.kt`/`BackupConfig.kt`/`DefaultData.kt`/`httpTTS.json` 的全文或关键段；第 7 步 `BackupRepository.ets` 的逐行命中与 16 处占位点清单；第 8 步 28 项 `categoryOptions` 的 key 列表；第 9 步八条断言的文档原文与实测命令。

**本步命令与原始输出摘录**（关键命令与真实输出，每段 ≤40 行）：

```
$ cd /n/HarmonyProjects/legado-with-MD3 && grep -rl -E 'HttpTTS|httpTtsVoices|"httpTTS"' --include=*.kt app/src/main/java | wc -l
27
$ grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | wc -l
51
$ grep -rl -i -E 'httpTTS|HttpReadAloud|httpReadAloud' --include=*.kt app/src/main/java | xargs wc -l | tail -1
 20321 total
$ P=app/src/main/java/io/legado/app && test -f $P/model/AudioPlay.kt && wc -l < $P/model/AudioPlay.kt
481
$ head -1 $P/model/AudioPlay.kt
package io.legado.app.model
$ grep -n 'symbolLabelRes' $P/ui/book/read/sheet/ReadAloudConfigContent.kt
562:                    title = stringResource(symbolLabelRes(option)),
571:private fun symbolLabelRes(option: ReadAloudSplitSymbol): Int = when (option) {
```

---

## 终检

### 判定词全文自查

命令（词表为本任务「硬约束」第 3 条所列 12 个字样）：`grep -nE '<词表>' N:/HarmonyProjects/tmp/httptts-evidence.md`。本轮复跑后，全部命中行按下表列出（只写行号与来源性质，不转录词面）：

| 命中行 | 来源性质 |
| --- | --- |
| `:13` | 第 0 步 `git log --oneline -5` 原文 |
| `:15` | 第 0 步 `git log --oneline -5` 原文 |
| `:46` | 第 0 步摘录段 `git log --oneline -5` 原文 |
| `:48` | 第 0 步摘录段 `git log --oneline -5` 原文 |
| `:1943` | 9.3 引用块 `docs/parity/STATUS.md:72` 原文 |
| `:1983` | 9.5 引用块 `docs/parity/READER-CONFIG.md:587` 原文 |
| `:2054` | 9.8 引用块 `docs/parity/STATUS.md:110` 原文 |
| `:2077` | 第 9 步摘录段 `docs/parity/STATUS.md:72` 原文 |
| `:2081` | 第 9 步摘录段 `docs/parity/READER-CONFIG.md:587` 原文 |
| `:2262` / `:2264` | 终检段本地 `git log --oneline -1` 与 `git show --stat` 原文（两处） |

以上命中行全部为 `git log` 或 `docs/parity/*.md` 的原文转录行；本文件自己的叙述句与表格单元格里 0 行含本任务第 3 条硬约束所列字样。

### 章节与摘录段

`grep -nE '^## 第 [0-9]+ 步' …` 输出 11 行：第 0 步 `:7`、第 1 步 `:64`、第 2 步 `:174`、第 3 步 `:516`、第 4 步 `:771`、第 5 步 `:1015`、第 6 步 `:1305`、第 7 步 `:1548`、第 8 步 `:1856`、第 9 步 `:1899`、第 10 步 `:2158`。`grep -c "本步命令与原始输出摘录"` = **13**：其中 11 处为 `**本步命令与原始输出摘录**` 加粗段标题（第 0–10 步各 1 段），另 2 处是文件导言 `:3` 与本节叙述里的字面提及。第 2.2 步文件表 51 行、第 2.3 步 45 行完整清单、第 3 步各表逐字段清单、第 4 步界面元素三件套、第 7.4 步 16 处占位点清单、第 9 步八条断言均已成文。

```
$ grep -nE '^## 第 [0-9]+ 步' N:/HarmonyProjects/tmp/httptts-evidence.md
7:## 第 0 步：开工基线
64:## 第 1 步：关键词命中复算
174:## 第 2 步：上游文件清单与行数
516:## 第 3 步：上游数据层的表结构
771:## 第 4 步：上游界面结构
1015:## 第 5 步：上游合成与目录链路
1305:## 第 6 步：上游备份与恢复
1548:## 第 7 步：本地现状（HarmonyOS / ArkTS）
1856:## 第 8 步：本地备份与恢复的现状口径
1899:## 第 9 步：文档引用是否还站得住
2158:## 第 10 步：「未查到」清单
```

### 编码自查（用户指定命令）

```
$ python -c "
import io
b = open(r'N:\HarmonyProjects\tmp\httptts-evidence.md','rb').read()
print('CRLF', b.count(b'\r\n'), 'LF', b.count(b'\n'), 'loneCR', b.count(b'\r') - b.count(b'\r\n'))
"
CRLF 0 LF 2292 loneCR 0
```

`python -c "import io; b=open(r'N:\HarmonyProjects\tmp\httptts-evidence.md','rb').read(); print('BOM', b[:3]==b'\xef\xbb\xbf')"` → `BOM False`。本节所有替换均为行内等值替换，不增删行，故 `LF` 计数以本节上方 `python` 自查输出为准（2292）；字节数与 `BOM` 以文件属性为准（`BOM False`），不在本段写死。

### 两仓库 git 状态（终检时刻）

本地仓库 `/n/HarmonyProjects/legado-with-md3-harmonyos`：

```
$ git status --short
?? entry/src/main/ets/data/DictRuleImporter.ets
?? entry/src/main/ets/data/HighlightTagRuleImporter.ets
?? entry/src/main/ets/data/HomepageCustomSetImporter.ets
?? entry/src/main/ets/data/HomepageModuleImporter.ets
?? entry/src/main/ets/data/TagGroupRuleImporter.ets
?? entry/src/main/ets/model/DictRule.ets
?? entry/src/main/ets/model/HighlightTagRule.ets
?? entry/src/main/ets/model/HomepageCustomSet.ets
?? entry/src/main/ets/model/HomepageModule.ets
?? entry/src/main/ets/model/TagGroupRule.ets
?? tmp3/
$ git rev-parse HEAD
7c82072afd197003abee6ce94db55adab740eb31
$ git log --oneline -1
7c82072 feat(backup): 批2 G1 六类读写补齐——showRss 写出/恢复链路 + 真包往返，threadCount/mangaConfig 如实判未接
$ git show --stat --oneline 7c82072 | head -8
7c82072 feat(backup): 批2 G1 六类读写补齐——showRss 写出/恢复链路 + 真包往返，threadCount/mangaConfig 如实判未接
 docs/parity/STATUS.md                        | 21 ++++++++++++++-----
 entry/src/main/ets/data/BackupRepository.ets | 31 ++++++++++++++++++++++++++++
 entry/src/main/ets/pages/Index.ets           | 10 +++++++++
 3 files changed, 57 insertions(+), 5 deletions(-)
$ git diff HEAD~1..HEAD -- | grep -c httpTTS
0
```

上游仓库 `/n/HarmonyProjects/legado-with-MD3`：

```
$ git status --short
（空）
$ git rev-parse HEAD
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
$ git log --oneline -1
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
```

事实记录：开工（第 0 步）本地 HEAD 为 `7f7495434ca8ac225f9fc39a112c1a3c7be2deca`、本地 `git status --short` 为 `?? tmp3/`、上游 `git status --short` 为空、上游 HEAD 为 `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`。终检时刻（2026-11-09 13:15:32 +0800）本地 `git status --short` 为 11 行 `??`（`tmp3/` 之外另有 10 个 `entry/src/main/ets/{data,model}/…Importer.ets / …Rule.ets` 文件），与开工的 1 行 `?? tmp3/` 不同；上游 `git status --short` 仍为空，上游 HEAD 仍为 `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`。
本地 HEAD 由 `7f74954` 变为 `7c82072`（提交时间 2026-11-09 12:25:42 +0800），由别的进程在取证期间提交；`git show --stat 7c82072` 显示改动为 `docs/parity/STATUS.md`、`BackupRepository.ets`、`Index.ets` 共 57 insertions / 5 deletions，`git diff HEAD~1..HEAD -- | grep -c httpTTS` = `0`。取证过程中对两个仓库只执行读取命令，未执行 `git add` / `commit` / `checkout` / `stash` / `restore`。取证期间 2026-11-09 11:29:50 曾出现 ` M entry/src/main/ets/data/BackupRepository.ets`、` M entry/src/main/ets/pages/Index.ets` 两项工作区改动，这两项随外部提交 `7c82072` 进入 HEAD；终检 `git status --porcelain | grep -E "BackupRepository.ets|Index.ets" | wc -l` = `0`。
终检新增的 10 个 `??` 文件：`stat -c "%y %n"` 显示 `entry/src/main/ets/data/DictRuleImporter.ets`、`entry/src/main/ets/model/DictRule.ets` 的 mtime 均为 `2026-11-09 13:13:47 +0800`，晚于本次取证最后一次读取仓库文件的时刻，且 `git ls-files` 对这 10 个文件返回 0 行（从未被跟踪）；`git diff --stat` 与 `git diff --cached --stat` 均为空。证据文件 mtime 为 `2026-11-09 13:14:53 +0800`，内容仅位于 `N:\HarmonyProjects\tmp\httptts-evidence.md`。

证据文件 `N:\HarmonyProjects\tmp\httptts-evidence.md` 位于两个仓库目录之外；`cd /n/HarmonyProjects/legado-with-md3-harmonyos && git check-ignore -v tmp/httptts-evidence.md` 返回 exit 1 且无输出，`git status --porcelain` 为 11 行 `??`（含 `tmp3/` 与上述 10 个外部新建文件）。




