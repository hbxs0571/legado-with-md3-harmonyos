# 阅读记录（Read Record）全链路取证材料清单

本文为静态取证产出。全文只记录文件路径、行数、grep 命中数与命中行、字段名与类型、函数签名、SQL 语句原文、字符串资源原文、git 输出与脚本输出。
所有相对路径以各自仓库根为准：上游 /n/HarmonyProjects/legado-with-MD3，本地 /n/HarmonyProjects/legado-with-md3-harmonyos。

本任务不需要设备。全部 12 项均为静态取证（读代码、读文档、跑统计命令）；未发现必须跑设备才能回答的子问题。

## 全文自查

- 全文 文件:行 锚点数自查：用 grep -oE 统计 .kt 与 .ets 后跟行号的锚点，输出 760（≥ 150）。
- 编码自查：BOM False，CRLF 0（见文末自查输出）。各分片均为 UTF-8 无 BOM、纯 LF。

## 判定性词汇命中逐条说明

以下字样均出现在所引原文（git log 提交说明、代码注释、docs/ 文档原文）中，本文转抄时原样保留，正文未另作判定性表述。命中逐条登记如下：

1. 最终文件:1003（分片 ev-part1.md:879）—— git log 提交说明原文含「判不适用」字样，出自 git log 输出，属提交说明原文引用。
2. 最终文件:3527 与 :4557（分片 ev-part4.md:564 与 ev-part5.md:68）—— 同一处上游代码注释原文，ReadRecordScreen.kt:528「时间线展示项可能经过合并或跨设备聚合，优先使用 Room 行 ID 定位真实记录」，属注释原文引用。
3. 最终文件:4294（分片 ev-part4.md:1331）—— 本地代码注释原文，ProfileSubPages.ets:3740「顶栏返回：优先退选择模式，对应上游 BackHandler(enabled = inSelectionMode)」，属注释原文引用。
4. 最终文件:5730（分片 ev-part6.md:181）—— 本地代码注释原文，ProfileSubPages.ets:282「本书 bookUrl + 书架本地优先标志，透传给 BookCoverImage」，属注释原文引用。
5. 最终文件:10328、:10329、:10344 至 :10354、:10365、:10378、:10380（分片 ev-part12.md 内 :212、:213、:228 至 :238、:249、:262、:264）—— 均出自 docs/KNOWN-ISSUES.md、docs/parity/BOOKSHELF.md、docs/parity/STATUS.md、docs/parity/TXT-READER.md 的原文行，属第12项核实对象的文档原文引用；具体行内容见第12项小节。
上述最终文件行号经全文件 grep 复扫确认，与 25 处禁用词命中一一对应（改写的 1 处转述已从正文移除）。

本说明小节自身复述上述字样以完成逐条登记；除上述原文引用及其复述外，正文无此类字样。

---

## 第 0 步：开工基线与关键词复算

### 0.1 基线

本地仓库 `N:\HarmonyProjects\legado-with-md3-harmonyos`：
- `git log --oneline -5` 输出（5 行，逐字）：
```
4ee01e6 feat(readaloud): 两朗读面板视觉对齐上游 Material3 磨砂玻璃 + ValueStepper + 三tab
79ff647 fix(readaloud): 批9c 接活两个死控件——默认朗读界面分流 + 缓存保留时间清理
a235e29 docs(readaloud): 9.3 判定按控件真实行为重算 + 登记两处空控件 + 背景档位与 useMultiSpeaker 语义订正
6997585 fix(readaloud): 页首定位严格对齐上游 pageStart（排除标题坐标）
c9ea69d fix(readaloud): 补上游设置项 + 修正滚动跟随与上游按页机制对齐
```
- `git status --short` 输出：空（命令无任何输出）
- `git rev-parse HEAD` 输出：`4ee01e66895885536f5adf262a889779b30ca0fe`

上游仓库 `N:\HarmonyProjects\legado-with-MD3`：
- `git log --oneline -5` 输出（5 行，逐字）：
```
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
```
- `git status --short` 输出：空（命令无任何输出）
- `git rev-parse HEAD` 输出：`bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`

开工时工作区非空项：本地 `git status --short` 命令无输出；上游 `git status --short` 命令无输出。

取证期间工作区变动记录（本任务收尾时只读复查发现，任务本身未写这两个仓库的任何文件）：本地 `git status --short` 复查输出下列 5 行，mtime 在 17:08–17:09（Asia/Shanghai）：
```
 M docs/ARCHITECTURE.md
 M docs/FEATURES.md
 M docs/GLOSSARY.md
 M docs/KNOWN-ISSUES.md
 M docs/parity/ZIP-THEME.md
```
`git diff --stat` 输出：`docs/ARCHITECTURE.md | 2 +`、`docs/FEATURES.md | 15 ++++++`、`docs/GLOSSARY.md | 3 ++`、`docs/KNOWN-ISSUES.md | 122 +++++++++++++++`、`docs/parity/ZIP-THEME.md | 2 +-`，5 files changed, 143 insertions(+), 1 deletion(-)。diff 内容为 M3 色位/KI-THEME2 主题相关文档段落，与阅读记录取证无关。按任务约束未对这些文件做任何 checkout/stash/commit/修改，原样记录。上游 `git status --short` 复查无输出。

### 0.2 关键词复算

`docs/parity/KEYWORDS.md` 的 `grep -n 'readRecord\|ReadRecord' docs/parity/KEYWORDS.md` 命中 3 行，原文如下（本段为 `docs/parity/KEYWORDS.md` 文件原文引用，含该文件自身的反引号与双引号）：
```
43:| `readRecord` | `ReadRecord\|ReadRecordDao\|\"readRecord\"` | 64 | `data/entities/readRecord/` |
174:| `localBook` | 27 | 28 | `readRecord` | 63 | 64 |
188:补完后六类覆盖证明的实际变化：`bookmark` 63→64、`bookGroup` 40→41、`localBook` 27→28、`readRecord` 63→64 全部仍通过（新纳入的 `Backup.kt` / `BackupConfig.kt` 已在表格里被其他行提到）；`readConfig` 76→78 暴露 1 个未分配（`ui/config/ConfigTag.kt`，其 `READ_CONFIG = \"readConfig\"` 只是页面路由标签，不是备份逻辑，已写进该表的「已排除」节）；`bookshelfLayout` 10→10 不变。
```

上游接触面四口径复算，工作目录 `/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app`：
- A) `grep -rl 'ReadRecord\|readRecord\|ReadTimeRecord' --include=*.kt . | wc -l` → `68`
- A) `grep -rl 'ReadRecord\|readRecord\|ReadTimeRecord' --include=*.kt . | xargs wc -l | tail -1` → `34464 total`
- B) `find ui/book/readRecord -name '*.kt' | wc -l` → `7`；`find ui/book/readRecord -name '*.kt' | xargs wc -l | tail -1` → `3009 total`
- C) `find ui/widget/components/heatmap -name '*.kt' | wc -l` → `3`；`find ui/widget/components/heatmap -name '*.kt' | xargs wc -l | tail -1` → `504 total`
- D) `ls data/entities/readRecord/` → 9 个文件：`HomeRecentBookRow.kt` / `ReadRecord.kt` / `ReadRecordAliasDecision.kt` / `ReadRecordDetail.kt` / `ReadRecordIdentity.kt` / `ReadRecordRepairReport.kt` / `ReadRecordSession.kt` / `ReadRecordTimeTotals.kt` / `ReadRecordTimelineDay.kt`
- D) `wc -l data/dao/ReadRecordDao.kt data/repository/ReadRecordRepository.kt domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt ui/book/info/BookInfoReadRecordSheet.kt` → `392 data/dao/ReadRecordDao.kt` / `990 data/repository/ReadRecordRepository.kt` / `176 domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt` / `167 ui/book/info/BookInfoReadRecordSheet.kt` / `1725 total`

复算结果与任务给定参照值逐项对照：A 口径 68 文件（参照 68）；A 行数 34464；B 口径 7 文件 3009 行（参照 7 文件 3009 行）；C 口径 3 文件 504 行（参照 3 文件 504 行）；D 口径 9 个 .kt（参照 9 个 .kt）、`ReadRecordDao.kt` 392 行、`ReadRecordRepository.kt` 990 行、`GetReadRecordOverviewUseCase.kt` 176 行、`BookInfoReadRecordSheet.kt` 167 行（参照逐项一致）。逐项数值相同，无多出或缺少的文件。

**本项命令与原始输出摘录**
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -5 && git status --short && git rev-parse HEAD
4ee01e6 feat(readaloud): 两朗读面板视觉对齐上游 Material3 磨砂玻璃 + ValueStepper + 三tab
79ff647 fix(readaloud): 批9c 接活两个死控件——默认朗读界面分流 + 缓存保留时间清理
a235e29 docs(readaloud): 9.3 判定按控件真实行为重算 + 登记两处空控件 + 背景档位与 useMultiSpeaker 语义订正
6997585 fix(readaloud): 页首定位严格对齐上游 pageStart（排除标题坐标）
c9ea69d fix(readaloud): 补上游设置项 + 修正滚动跟随与上游按页机制对齐
4ee01e66895885536f5adf262a889779b30ca0fe
$ cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -5 && git status --short && git rev-parse HEAD
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
c679865 feat(explore): 发现顶栏改为单书源搜索入口，书源选择改为可筛选底部 sheet
ce1c0f4 fix(manga): 整章拼接超长条漫图拆段渲染，修复 Constraints 尺寸溢出崩溃 (#2475)
c225821 fix(book-info): 简介纯文本分支二次转义，& < > 显示为 HTML 实体 (#2466)
0685ad0 fix(reader): 开标点连同 Latin 单词整体换行，不再拆词
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && grep -n 'readRecord\|ReadRecord' docs/parity/KEYWORDS.md
43:| `readRecord` | `ReadRecord\|ReadRecordDao\|\"readRecord\"` | 64 | `data/entities/readRecord/` |
174:| `localBook` | 27 | 28 | `readRecord` | 63 | 64 |
188:补完后六类覆盖证明的实际变化：... (同上文完整行)
$ cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app && grep -rl 'ReadRecord\|readRecord\|ReadTimeRecord' --include=*.kt . | wc -l
68
$ ... | xargs wc -l | tail -1
  34464 total
$ find ui/book/readRecord -name '*.kt' | wc -l ; ... | xargs wc -l | tail -1
7
  3009 total
$ find ui/widget/components/heatmap -name '*.kt' | wc -l ; ... | xargs wc -l | tail -1
3
  504 total
$ wc -l data/dao/ReadRecordDao.kt data/repository/ReadRecordRepository.kt domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt ui/book/info/BookInfoReadRecordSheet.kt
  392 data/dao/ReadRecordDao.kt
  990 data/repository/ReadRecordRepository.kt
  176 domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt
  167 ui/book/info/BookInfoReadRecordSheet.kt
 1725 total
```

# 第1项：三张表的真实结构与派生关系（静态只读采集）

采集方式：ops_bash（Bash）只读命令 + 文件读取；采集时间 2026-11-19（Asia/Shanghai）。
上游仓库根：N:\HarmonyProjects\legado-with-MD3
本地仓库根：N:\HarmonyProjects\legado-with-md3-harmonyos

---

## 1) 上游三个实体完整原文

命令：
```
cd /n/HarmonyProjects/legado-with-MD3 && cat -n app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt
cd /n/HarmonyProjects/legado-with-MD3 && cat -n app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt
cd /n/HarmonyProjects/legado-with-MD3 && cat -n app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt
```

### legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt:1-16

```kotlin
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	
     6	@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])
     7	data class ReadRecord(
     8	    var deviceId: String = "",
     9	    var bookName: String = "",
    10	    @ColumnInfo(defaultValue = "")
    11	    var bookAuthor: String = "",
    12	    @ColumnInfo(defaultValue = "0")
    13	    var readTime: Long = 0L,
    14	    @ColumnInfo(defaultValue = "0")
    15	    var lastRead: Long = System.currentTimeMillis()
    16	)
```

逐字抄录要点（锚点同上）：
- `@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])` — 行6
- `data class ReadRecord(` — 行7
- 字段名/Kotlin类型/默认值（行8-15）：`deviceId: String = ""`；`bookName: String = ""`；`bookAuthor: String = ""`（行10 `@ColumnInfo(defaultValue = "")`）；`readTime: Long = 0L`（行12 `@ColumnInfo(defaultValue = "0")`）；`lastRead: Long = System.currentTimeMillis()`（行14 `@ColumnInfo(defaultValue = "0")`）
- 主键构成：`["deviceId", "bookName", "bookAuthor"]`（行6）
- 全部注释原文：本文件无注释行。

### legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt:1-30

```kotlin
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	
     6	@Entity(
     7	    tableName = "readRecordDetail",
     8	    primaryKeys = ["deviceId", "bookName", "bookAuthor", "date"]
     9	)
    10	data class ReadRecordDetail(
    11	    val deviceId: String = "",
    12	    val bookName: String = "",
    13	    @ColumnInfo(defaultValue = "")
    14	    val bookAuthor: String = "",
    15	    val date: String = "",
    16	
    17	    // 当天阅读总时长
    18	    @ColumnInfo(defaultValue = "0")
    19	    var readTime: Long = 0L,
    20	
    21	    // 当天阅读总字数
    22	    @ColumnInfo(defaultValue = "0")
    23	    var readWords: Long = 0L,
    24	    // 当天第一次阅读时间
    25	    @ColumnInfo(defaultValue = "0")
    26	    var firstReadTime: Long = 0L,
    27	    // 当天最后一次阅读时间
    28	    @ColumnInfo(defaultValue = "0")
    29	    var lastReadTime: Long = 0L
    30	)
```

逐字抄录要点（锚点同上）：
- `@Entity(` 行6，`tableName = "readRecordDetail",` 行7，`primaryKeys = ["deviceId", "bookName", "bookAuthor", "date"]` 行8
- `data class ReadRecordDetail(` — 行10
- 字段名/Kotlin类型/默认值（行11-29）：`val deviceId: String = ""`；`val bookName: String = ""`；`val bookAuthor: String = ""`（行13 `@ColumnInfo(defaultValue = "")`）；`val date: String = ""`；`var readTime: Long = 0L`（行18 `@ColumnInfo(defaultValue = "0")`）；`var readWords: Long = 0L`（行22 `@ColumnInfo(defaultValue = "0")`）；`var firstReadTime: Long = 0L`（行25 `@ColumnInfo(defaultValue = "0")`）；`var lastReadTime: Long = 0L`（行28 `@ColumnInfo(defaultValue = "0")`）
- 主键构成：`["deviceId", "bookName", "bookAuthor", "date"]`（行8）
- 全部注释原文：行17 `// 当天阅读总时长`；行21 `// 当天阅读总字数`；行24 `// 当天第一次阅读时间`；行27 `// 当天最后一次阅读时间`。

### legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt:1-47

```kotlin
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	import androidx.room.PrimaryKey
     6	
     7	internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L
     8	
     9	@Entity(tableName = "readRecordSession")
    10	data class ReadRecordSession(
    11	    @PrimaryKey(autoGenerate = true)
    12	    val id: Long = 0,
    13	
    14	    val deviceId: String = "",
    15	    val bookName: String = "",
    16	    @ColumnInfo(defaultValue = "")
    17	    val bookAuthor: String = "",
    18	
    19	    /**
    20	     * 会话所属的书籍副本。
    21	     *
    22	     * 书架允许书名作者相同的作品共存，而 [readRecord] 汇总表以 (书名, 作者) 为主键，
    23	     * 因此同一份汇总记录下可能挂着多个副本。必须按副本记账，才能让「每个副本各自计时」，
    24	     * 避免出现后加入的副本直接继承、叠加已有作品时长的情况。
    25	     *
    26	     * 空串表示「未归属」，只会是本次迁移之前写入的历史会话；它们按作品维度参与统计，
    27	     * 保证旧时长不丢失，但不计入任何单个副本。
    28	     */
    29	    @ColumnInfo(defaultValue = "")
    30	    val bookUrl: String = "",
    31	
    32	    // 一次阅读的开始/结束
    33	    val startTime: Long = 0,
    34	    val endTime: Long = 0,
    35	
    36	    // 本次阅读时所在的章节序号（durChapterIndex），用于时间线定位章节标题；不是字数
    37	    val words: Long = 0
    38	) {
    39	    /** 跨设备稳定身份，不依赖 Room 自动生成的数据库行 ID。 */
    40	    val stableFingerprint: String
    41	        get() = listOf(deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words)
    42	            .joinToString("\u0001")
    43	
    44	    /** 判断会话是否属于指定书籍副本；副本、书名、作者三者都必须一致。 */
    45	    fun matchesBook(url: String, name: String, author: String): Boolean =
    46	        bookUrl == url && bookName == name && bookAuthor == author
    47	}
```

逐字抄录要点（锚点同上）：
- `@Entity(tableName = "readRecordSession")` — 行9；`data class ReadRecordSession(` — 行10
- `@PrimaryKey(autoGenerate = true)` 行11 + `val id: Long = 0,` 行12（主键构成：`@PrimaryKey(autoGenerate = true)` 的 `id`）
- 字段名/Kotlin类型/默认值（行12-37）：`id: Long = 0`；`deviceId: String = ""`；`bookName: String = ""`；`bookAuthor: String = ""`（行16 `@ColumnInfo(defaultValue = "")`）；`bookUrl: String = ""`（行29 `@ColumnInfo(defaultValue = "")`）；`startTime: Long = 0`；`endTime: Long = 0`；`words: Long = 0`
- 成员属性/函数（行39-46）：`val stableFingerprint: String` 的 `get() = listOf(deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words).joinToString("\u0001")`；`fun matchesBook(url: String, name: String, author: String): Boolean = bookUrl == url && bookName == name && bookAuthor == author`
- 常量：行7 `internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L`
- 全部注释原文：行19-28 块注释 `/** 会话所属的书籍副本。… */`（逐字见上）；行32 `// 一次阅读的开始/结束`；行36 `// 本次阅读时所在的章节序号（durChapterIndex），用于时间线定位章节标题；不是字数`；行39 `/** 跨设备稳定身份，不依赖 Room 自动生成的数据库行 ID。 */`；行44 `/** 判断会话是否属于指定书籍副本；副本、书名、作者三者都必须一致。 */`。

---

## 2) data/AppDatabase.kt 的 version 当前值与三张表 CREATE TABLE

### version 当前值

命令：
```
cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'version' app/src/main/java/io/legado/app/data/AppDatabase.kt
cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'version = 133' app/src/main/java/io/legado/app/data/AppDatabase.kt
```

输出：
```
139:    version = 133,
```

锚点：legado-with-MD3/app/src/main/java/io/legado/app/data/AppDatabase.kt:139

上下文原文（`sed -n '125,160p'`，绝对行号 = 输出行号 + 124）：
```
138	@Database(
139	    version = 133,
140	    exportSchema = true,
141	    entities = [Book::class, BookGroup::class, BookSource::class, BookChapter::class,
142	        ReplaceRule::class, SearchBook::class, SearchKeyword::class, Cookie::class,
143	        RssSource::class, Bookmark::class, RssArticle::class,
144	        RssReadRecord::class, ReadRecordDetail::class, ReadRecordSession::class,
145	        RssStar::class, TxtTocRule::class, ReadRecord::class, HttpTTS::class, Cache::class,
```

### Room 注解侧

命令：
```
cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'CREATE TABLE' app/src/main/java/io/legado/app/data/AppDatabase.kt
```

输出（grep 命中数 1）：
```
220:        // book_marks 新表：Room AutoMigration 支持新增表，自动 CREATE TABLE
```

三张表的 CREATE TABLE 在 AppDatabase.kt 中：未查到（以上为完整命令与输出）。
三张表的 `@Entity` 原文见第 1 节锚点：ReadRecord.kt:6、ReadRecordDetail.kt:6-9、ReadRecordSession.kt:9。

### app/schemas/ 下 json 侧（当前版本 133.json）

命令：
```
cd /n/HarmonyProjects/legado-with-MD3 && find app/schemas -type f | wc -l
cd /n/HarmonyProjects/legado-with-MD3 && ls -la app/schemas/io.legado.app.data.AppDatabase/133.json
cd /n/HarmonyProjects/legado-with-MD3 && grep -n '"tableName"' app/schemas/io.legado.app.data.AppDatabase/133.json | grep -i 'readrecord'
cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'CREATE TABLE IF NOT EXISTS `deviceId`' app/schemas/io.legado.app.data.AppDatabase/133.json
cd /n/HarmonyProjects/legado-with-MD3 && sed -n '1604,1607p' app/schemas/io.legado.app.data.AppDatabase/133.json
cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'AUTOINCREMENT NOT NULL, `deviceId`' app/schemas/io.legado.app.data.AppDatabase/133.json
```

输出：
```
133
-rw-r--r-- 1 Frigirea 197609 198207 Oct 27 16:23 app/schemas/io.legado.app.data.AppDatabase/133.json
1454:        "tableName": "rssReadRecords",
1537:        "tableName": "readRecordDetail",
1605:        "tableName": "readRecordSession",
1809:        "tableName": "readRecord",
```

SQL 原文（带锚点）：

legado-with-MD3/app/schemas/io.legado.app.data.AppDatabase/133.json:1538
```
        "createSql": "CREATE TABLE IF NOT EXISTS `${TABLE_NAME}` (`deviceId` TEXT NOT NULL, `bookName` TEXT NOT NULL, `bookAuthor` TEXT NOT NULL DEFAULT '', `date` TEXT NOT NULL, `readTime` INTEGER NOT NULL DEFAULT 0, `readWords` INTEGER NOT NULL DEFAULT 0, `firstReadTime` INTEGER NOT NULL DEFAULT 0, `lastReadTime` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`))",
```

legado-with-MD3/app/schemas/io.legado.app.data.AppDatabase/133.json:1606
```
        "createSql": "CREATE TABLE IF NOT EXISTS `${TABLE_NAME}` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `deviceId` TEXT NOT NULL, `bookName` TEXT NOT NULL, `bookAuthor` TEXT NOT NULL DEFAULT '', `bookUrl` TEXT NOT NULL DEFAULT '', `startTime` INTEGER NOT NULL, `endTime` INTEGER NOT NULL, `words` INTEGER NOT NULL)",
```

legado-with-MD3/app/schemas/io.legado.app.data.AppDatabase/133.json:1810
```
        "createSql": "CREATE TABLE IF NOT EXISTS `${TABLE_NAME}` (`deviceId` TEXT NOT NULL, `bookName` TEXT NOT NULL, `bookAuthor` TEXT NOT NULL DEFAULT '', `readTime` INTEGER NOT NULL DEFAULT 0, `lastRead` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`))",
```

`tableName` 原文行（同一文件）：
```
1537:        "tableName": "readRecordDetail",
1605:        "tableName": "readRecordSession",
1809:        "tableName": "readRecord",
```

---

## 3) ReadRecordRepository.kt 由会话算出明细或汇总的函数

文件：legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt（`wc -l` = 990 行）

### 3.0 会话按日拆分辅助函数（原文）

同文件:41-76：
```kotlin
    41	    private fun Long.toDateString(): String =
    42	        Instant.fromEpochMilliseconds(this).toLocalDateTime(TimeZone.currentSystemDefault()).date.toString()
    43	
    44	    /** 将跨自然日的阅读会话按本地时区午夜拆分，时间线仍保留原始整段会话。 */
    45	    private fun ReadRecordSession.durationByDate(): Map<String, Long> {
    46	        if (endTime <= startTime) return emptyMap()
    47	        val zone = ZoneId.systemDefault()
    48	        var cursor = startTime
    49	        val result = linkedMapOf<String, Long>()
    50	        while (cursor < endTime) {
    51	            val date = java.time.Instant.ofEpochMilli(cursor).atZone(zone).toLocalDate()
    52	            val nextMidnight = date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    53	            val segmentEnd = minOf(endTime, nextMidnight)
    54	            result[date.toString()] = (result[date.toString()] ?: 0L) + (segmentEnd - cursor)
    55	            cursor = segmentEnd
    56	        }
    57	        return result
    58	    }
    59	
    60	    private fun List<ReadRecordSession>.durationByDate(): Map<String, Long> =
    61	        flatMap { session -> session.durationByDate().entries }
    62	            .groupingBy { it.key }
    63	            .fold(0L) { total, entry -> total + entry.value }
    64	
    65	    private fun List<ReadRecordSession>.wordsByStartDate(): Map<String, Long> =
    66	        groupBy { it.startTime.toDateString() }
    67	            .mapValues { (_, sessions) -> sessions.sumOf { it.words } }
    68	
    69	    private fun ReadRecordSession.boundsOnDate(date: String): Pair<Long, Long>? {
    70	        val zone = ZoneId.systemDefault()
    71	        val dayStart = LocalDate.parse(date).atStartOfDay(zone).toInstant().toEpochMilli()
    72	        val dayEnd = LocalDate.parse(date).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    73	        val segmentStart = maxOf(startTime, dayStart)
    74	        val segmentEnd = minOf(endTime, dayEnd)
    75	        return if (segmentStart < segmentEnd) segmentStart to segmentEnd else null
    76	    }
```

### 3.1 `suspend fun saveReadSession(newSession: ReadRecordSession)` — 同文件:359-418

函数签名：`suspend fun saveReadSession(newSession: ReadRecordSession)`（行359）
完整函数体原文：
```kotlin
   359	    suspend fun saveReadSession(newSession: ReadRecordSession) {
   360	        if (!readRecordEnabled.first()) return
   361	        if (newSession.endTime <= newSession.startTime) return
   362	        // 单独为某本书关掉记录时，只跳过这本书的写入，其他书照常。
   363	        if (newSession.bookUrl.isNotBlank() &&
   364	            withContext(Dispatchers.IO) {
   365	                database.bookDao.getBook(newSession.bookUrl)?.disableReadRecord == true
   366	            }
   367	        ) return
   368	        val normalizedSession = newSession.copy(
   369	            bookName = ReadRecordIdentity.bookName(newSession.bookName),
   370	            bookAuthor = ReadRecordIdentity.author(newSession.bookAuthor),
   371	        )
   372	        database.withTransaction {
   373	            // 旧版记录可能没有作者；打开同一本有作者的书后，将未知作者记录并入当前记录，
   374	            // 避免第一次阅读时重新创建一条独立的阅读统计。
   375	            // 用户曾明确选择「保留独立记录」时尊重该决定，不自动合并。
   376	            if (normalizedSession.bookAuthor.isNotBlank() &&
   377	                !hasKeepAliasDecision(normalizedSession.bookName, normalizedSession.bookAuthor)
   378	            ) {
   379	                val unknownAuthorRecord = dao.getReadRecord(
   380	                    normalizedSession.deviceId,
   381	                    normalizedSession.bookName,
   382	                    ""
   383	                )
   384	                if (unknownAuthorRecord != null) {
   385	                    mergeSingleReadRecordInto(
   386	                        targetRecord = ReadRecord(
   387	                            deviceId = normalizedSession.deviceId,
   388	                            bookName = normalizedSession.bookName,
   389	                            bookAuthor = normalizedSession.bookAuthor
   390	                        ),
   391	                        sourceRecord = unknownAuthorRecord
   392	                    )
   393	                }
   394	            }
   395	            val existingSession = dao.getSession(
   396	                normalizedSession.deviceId,
   397	                normalizedSession.bookName,
   398	                normalizedSession.bookAuthor,
   399	                normalizedSession.bookUrl,
   400	                normalizedSession.startTime,
   401	                normalizedSession.endTime,
   402	                normalizedSession.words
   403	            )
   404	            if (existingSession != null) return@withTransaction
   405	
   406	            val segmentDuration = normalizedSession.endTime - normalizedSession.startTime
   407	            dao.insertSession(normalizedSession)
   408	            normalizedSession.durationByDate().forEach { (date, duration) ->
   409	                updateReadRecordDetail(
   410	                    normalizedSession,
   411	                    duration,
   412	                    if (date == normalizedSession.startTime.toDateString()) normalizedSession.words else 0L,
   413	                    date,
   414	                )
   415	            }
   416	            updateReadRecord(normalizedSession, segmentDuration)
   417	        }
   418	    }
```

DAO 调用行与表写入方向：
- 行407 `dao.insertSession(normalizedSession)` → 写 readRecordSession 表
- 行409-415 `updateReadRecordDetail(...)` → 写 readRecordDetail 表（函数体见 3.3）
- 行416 `updateReadRecord(normalizedSession, segmentDuration)` → 写 readRecord 表（函数体见 3.2）
- 行395 `dao.getSession(...)` → 读 readRecordSession 表；行379 `dao.getReadRecord(...)` → 读 readRecord 表

### 3.2 `private suspend fun updateReadRecord(session: ReadRecordSession, durationDelta: Long)` — 同文件:431-452

```kotlin
   431	    private suspend fun updateReadRecord(session: ReadRecordSession, durationDelta: Long) {
   432	        if (durationDelta <= 0) return
   433	        val existingRecord = dao.getReadRecord(session.deviceId, session.bookName, session.bookAuthor)
   434	        if (existingRecord != null) {
   435	            dao.update(
   436	                existingRecord.copy(
   437	                    readTime = existingRecord.readTime + durationDelta,
   438	                    lastRead = session.endTime
   439	                )
   440	            )
   441	        } else {
   442	            dao.insert(
   443	                ReadRecord(
   444	                    deviceId = session.deviceId,
   445	                    bookName = session.bookName,
   446	                    bookAuthor = session.bookAuthor,
   447	                    readTime = durationDelta,
   448	                    lastRead = session.endTime
   449	                )
   450	            )
   451	        }
   452	    }
```

DAO 调用行：行433 `dao.getReadRecord(...)` 读 readRecord；行435 `dao.update(...)` 写 readRecord；行442 `dao.insert(...)` 写 readRecord。

### 3.3 `private suspend fun updateReadRecordDetail(...)` — 同文件:454-488

函数签名（行454-459）：`private suspend fun updateReadRecordDetail(session: ReadRecordSession, durationDelta: Long, wordsDelta: Long, dateString: String)`
```kotlin
   454	    private suspend fun updateReadRecordDetail(
   455	        session: ReadRecordSession,
   456	        durationDelta: Long,
   457	        wordsDelta: Long,
   458	        dateString: String
   459	    ) {
   460	        if (durationDelta <= 0 && wordsDelta <= 0) return
   461	        val (segmentStart, segmentEnd) = session.boundsOnDate(dateString) ?: return
   462	        val existingDetail = dao.getDetail(
   463	            session.deviceId,
   464	            session.bookName,
   465	            session.bookAuthor,
   466	            dateString
   467	        )
   468	        if (existingDetail != null) {
   469	            existingDetail.readTime += durationDelta
   470	            existingDetail.readWords += wordsDelta
   471	            existingDetail.firstReadTime = minPositive(existingDetail.firstReadTime, segmentStart)
   472	            existingDetail.lastReadTime = max(existingDetail.lastReadTime, segmentEnd)
   473	            dao.insertDetail(existingDetail)
   474	        } else {
   475	            dao.insertDetail(
   476	                ReadRecordDetail(
   477	                    deviceId = session.deviceId,
   478	                    bookName = session.bookName,
   479	                    bookAuthor = session.bookAuthor,
   480	                    date = dateString,
   481	                    readTime = durationDelta,
   482	                    readWords = wordsDelta,
   483	                    firstReadTime = segmentStart,
   484	                    lastReadTime = segmentEnd
   485	                )
   486	            )
   487	        }
   488	    }
```

DAO 调用行：行462 `dao.getDetail(...)` 读 readRecordDetail；行473、行475 `dao.insertDetail(...)` 写 readRecordDetail。

### 3.4 `private suspend fun rebuildDetailsAfterSessionMutation(...)` — 同文件:603-635

函数签名（行603-609）：`private suspend fun rebuildDetailsAfterSessionMutation(deviceId: String, bookName: String, bookAuthor: String, oldSessions: List<ReadRecordSession>, oldDetails: List<ReadRecordDetail>)`
```kotlin
   603	    private suspend fun rebuildDetailsAfterSessionMutation(
   604	        deviceId: String,
   605	        bookName: String,
   606	        bookAuthor: String,
   607	        oldSessions: List<ReadRecordSession>,
   608	        oldDetails: List<ReadRecordDetail>,
   609	    ) {
   610	        val newSessions = dao.getSessionsByBook(deviceId, bookName, bookAuthor)
   611	        val oldDurations = oldSessions.durationByDate()
   612	        val newDurations = newSessions.durationByDate()
   613	        val oldWords = oldSessions.wordsByStartDate()
   614	        val newWords = newSessions.wordsByStartDate()
   615	        val detailsByDate = oldDetails.associateBy { it.date }
   616	        val dates = (oldDurations.keys + newDurations.keys + oldDetails.map { it.date }).toSet()
   617	        dates.forEach { date ->
   618	            val oldDetail = detailsByDate[date]
   619	            val legacyTime = ((oldDetail?.readTime ?: 0L) - (oldDurations[date] ?: 0L)).coerceAtLeast(0L)
   620	            val legacyWords = ((oldDetail?.readWords ?: 0L) - (oldWords[date] ?: 0L)).coerceAtLeast(0L)
   621	            val readTime = legacyTime + (newDurations[date] ?: 0L)
   622	            val readWords = legacyWords + (newWords[date] ?: 0L)
   623	            if (readTime <= 0L && readWords <= 0L) {
   624	                oldDetail?.let { dao.deleteDetail(it) }
   625	            } else {
   626	                val dayBounds = newSessions.mapNotNull { it.boundsOnDate(date) }
   627	                dao.insertDetail((oldDetail ?: ReadRecordDetail(deviceId, bookName, bookAuthor, date)).copy(
   628	                    readTime = readTime,
   629	                    readWords = readWords,
   630	                    firstReadTime = dayBounds.minOfOrNull { it.first } ?: oldDetail?.firstReadTime ?: 0L,
   631	                    lastReadTime = dayBounds.maxOfOrNull { it.second } ?: oldDetail?.lastReadTime ?: 0L,
   632	                ))
   633	            }
   634	        }
   635	    }
```

DAO 调用行：行610 `dao.getSessionsByBook(...)` 读 readRecordSession；行624 `dao.deleteDetail(it)` 写 readRecordDetail；行627 `dao.insertDetail(...)` 写 readRecordDetail。

### 3.5 `private suspend fun rebuildMergedDetails(...)` — 同文件:748-789

函数签名（行748-754）：`private suspend fun rebuildMergedDetails(target: ReadRecord, targetDetails: List<ReadRecordDetail>, targetSessions: List<ReadRecordSession>, sourceDetails: Map<ReadRecord, List<ReadRecordDetail>>, sourceSessions: Map<ReadRecord, List<ReadRecordSession>>)`
```kotlin
   748	    private suspend fun rebuildMergedDetails(
   749	        target: ReadRecord,
   750	        targetDetails: List<ReadRecordDetail>,
   751	        targetSessions: List<ReadRecordSession>,
   752	        sourceDetails: Map<ReadRecord, List<ReadRecordDetail>>,
   753	        sourceSessions: Map<ReadRecord, List<ReadRecordSession>>,
   754	    ) {
   755	        val allDetails = targetDetails + sourceDetails.values.flatten()
   756	        val originalSessions = targetSessions + sourceSessions.values.flatten()
   757	        val sessionsByRecord = originalSessions.groupBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
   758	        val durationsByRecord = sessionsByRecord.mapValues { it.value.durationByDate() }
   759	        val wordsByRecord = sessionsByRecord.mapValues { it.value.wordsByStartDate() }
   760	        val normalizedSessions = originalSessions
   761	            .map { it.copy(deviceId = target.deviceId, bookName = target.bookName, bookAuthor = target.bookAuthor) }
   762	            .distinctBy { listOf(it.bookName, it.bookAuthor, it.startTime, it.endTime, it.words) }
   763	        val sessionsByDate = normalizedSessions
   764	            .flatMap { session -> session.durationByDate().keys.map { it to session } }
   765	            .groupBy({ it.first }, { it.second })
   766	        val detailsByDate = allDetails.groupBy { it.date }
   767	        dao.deleteDetailsByBook(target.deviceId, target.bookName, target.bookAuthor)
   768	        sourceDetails.keys.forEach { dao.deleteDetailsByBook(it.deviceId, it.bookName, it.bookAuthor) }
   769	        (sessionsByDate.keys + detailsByDate.keys).forEach { date ->
   770	            val sessions = sessionsByDate[date].orEmpty()
   771	            val details = detailsByDate[date].orEmpty()
   772	            val legacyTime = details.sumOf { detail ->
   773	                ReadRecordTimeTotals.legacy(detail.readTime, durationsByRecord[Triple(detail.deviceId, detail.bookName, detail.bookAuthor)]?.get(date) ?: 0L)
   774	            }
   775	            val legacyWords = details.sumOf { detail ->
   776	                (detail.readWords - (wordsByRecord[Triple(detail.deviceId, detail.bookName, detail.bookAuthor)]?.get(date) ?: 0L)).coerceAtLeast(0L)
   777	            }
   778	            val sessionTime = sessions.sumOf { it.durationByDate()[date] ?: 0L }
   779	            val sessionWords = sessions.filter { it.startTime.toDateString() == date }.sumOf { it.words }
   780	            if (sessionTime + legacyTime > 0L || sessionWords + legacyWords > 0L) {
   781	                dao.insertDetail(ReadRecordDetail(
   782	                    deviceId = target.deviceId, bookName = target.bookName, bookAuthor = target.bookAuthor, date = date,
   783	                    readTime = sessionTime + legacyTime, readWords = sessionWords + legacyWords,
   784	                    firstReadTime = details.map { it.firstReadTime }.filter { it > 0L }.plus(sessions.map { it.startTime }.filter { it > 0L }).minOrNull() ?: 0L,
   785	                    lastReadTime = maxOf(details.maxOfOrNull { it.lastReadTime } ?: 0L, sessions.maxOfOrNull { it.endTime } ?: 0L),
   786	                ))
   787	            }
   788	        }
   789	    }
```

DAO 调用行：行767-768 `dao.deleteDetailsByBook(...)` 写 readRecordDetail；行781 `dao.insertDetail(ReadRecordDetail(...))` 写 readRecordDetail。

### 3.6 `private suspend fun rebuildDetailsAfterSessionRepair(...)` — 同文件:821-866

函数签名（行821-826）：`private suspend fun rebuildDetailsAfterSessionRepair(deviceId: String, bookName: String, bookAuthor: String, oldSessions: List<ReadRecordSession>, oldDetails: List<ReadRecordDetail>)`
```kotlin
   821	    private suspend fun rebuildDetailsAfterSessionRepair(
   822	        deviceId: String,
   823	        bookName: String,
   824	        bookAuthor: String,
   825	        oldSessions: List<ReadRecordSession>,
   826	        oldDetails: List<ReadRecordDetail>,
   827	    ) {
   828	        val newSessions = dao.getSessionsByBook(deviceId, bookName, bookAuthor)
   829	        val oldSessionsByDate = oldSessions.durationByDate()
   830	        val newSessionsByDate = newSessions.durationByDate()
   831	        val oldWordsByDate = oldSessions.wordsByStartDate()
   832	        val newWordsByDate = newSessions.wordsByStartDate()
   833	        val detailsByDate = oldDetails.associateBy { it.date }
   834	        val dates = (oldSessionsByDate.keys + newSessionsByDate.keys + detailsByDate.keys)
   835	        dates.forEach { date ->
   836	            val oldDetail = detailsByDate[date]
   837	            val oldSessionTime = oldSessionsByDate[date] ?: 0L
   838	            val oldSessionWords = oldWordsByDate[date] ?: 0L
   839	            val legacyTime = oldDetail?.let { (it.readTime - oldSessionTime).coerceAtLeast(0L) } ?: 0L
   840	            val legacyWords = oldDetail?.let { (it.readWords - oldSessionWords).coerceAtLeast(0L) } ?: 0L
   841	            val readTime = (newSessionsByDate[date] ?: 0L) + legacyTime
   842	            val readWords = (newWordsByDate[date] ?: 0L) + legacyWords
   843	            val sessions = newSessions.filter { it.startTime.toDateString() == date }
   844	            if (readTime <= 0L && readWords <= 0L) {
   845	                oldDetail?.let { dao.deleteDetail(it) }
   846	            } else {
   847	                dao.insertDetail((oldDetail ?: ReadRecordDetail(
   848	                    deviceId = deviceId,
   849	                    bookName = bookName,
   850	                    bookAuthor = bookAuthor,
   851	                    date = date,
   852	                )).copy(
   853	                    readTime = readTime,
   854	                    readWords = readWords,
   855	                    firstReadTime = listOfNotNull(
   856	                        oldDetail?.firstReadTime?.takeIf { it > 0L },
   857	                        sessions.map { it.startTime }.filter { it > 0L }.minOrNull(),
   858	                    ).minOrNull() ?: 0L,
   859	                    lastReadTime = maxOf(
   860	                        oldDetail?.lastReadTime ?: 0L,
   861	                        sessions.maxOfOrNull { it.endTime } ?: 0L,
   862	                    ),
   863	                ))
   864	            }
   865	        }
   866	    }
```

DAO 调用行：行828 `dao.getSessionsByBook(...)` 读 readRecordSession；行845 `dao.deleteDetail(it)`、行847 `dao.insertDetail(...)` 写 readRecordDetail。

### 3.7 `private suspend fun updateReadRecordTotal(...)` — 同文件:643-679

函数签名（行643-647）：`private suspend fun updateReadRecordTotal(deviceId: String, bookName: String, bookAuthor: String, legacyReadTime: Long = 0L)`
```kotlin
   643	    private suspend fun updateReadRecordTotal(
   644	        deviceId: String,
   645	        bookName: String,
   646	        bookAuthor: String,
   647	        legacyReadTime: Long = 0L,
   648	    ) {
   649	        val allRemainingSessions = dao.getSessionsByBook(deviceId, bookName, bookAuthor)
   650	        val existingRecord = dao.getReadRecord(deviceId, bookName, bookAuthor)
   651	        val sessionTime = allRemainingSessions.sumOf { it.endTime - it.startTime }
   652	
   653	        if (allRemainingSessions.isEmpty() && legacyReadTime <= 0L) {
   654	            existingRecord?.let { dao.deleteReadRecord(it) }
   655	        } else {
   656	            val totalTime = ReadRecordTimeTotals.total(sessionTime, legacyReadTime)
   657	            val lastRead = allRemainingSessions.maxOfOrNull { it.endTime } ?: existingRecord?.lastRead ?: 0L
   658	
   659	            if (existingRecord == null) {
   660	                dao.insert(
   661	                    ReadRecord(
   662	                        deviceId = deviceId,
   663	                        bookName = bookName,
   664	                        bookAuthor = bookAuthor,
   665	                        readTime = totalTime,
   666	                        lastRead = lastRead,
   667	                    )
   668	                )
   669	            } else {
   670	                dao.update(
   671	                    existingRecord.copy(
   672	                        readTime = totalTime,
   673	                        lastRead = lastRead
   674	                    )
   675	                )
   676	            }
   677	        }
   678	    }
```

DAO 调用行：行649 `dao.getSessionsByBook(...)` 读 readRecordSession；行650 `dao.getReadRecord(...)` 读 readRecord；行654 `dao.deleteReadRecord(it)`、行660 `dao.insert(...)`、行670 `dao.update(...)` 写 readRecord。

### 3.8 `rebuildDetailsAndSummaries` 检索结果

命令：
```
cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'rebuildDetailsAndSummaries' app/src/main
```

输出：未查到（命令执行完毕，grep 无输出，退出码 1）。

函数名检索结果原始输出（`grep -nE 'fun |suspend fun |private fun |internal fun '`）：
```
39:    private fun getCurrentDeviceId(): String = ""
41:    private fun Long.toDateString(): String =
45:    private fun ReadRecordSession.durationByDate(): Map<String, Long> {
60:    private fun List<ReadRecordSession>.durationByDate(): Map<String, Long> =
65:    private fun List<ReadRecordSession>.wordsByStartDate(): Map<String, Long> =
69:    private fun ReadRecordSession.boundsOnDate(date: String): Pair<Long, Long>? {
84:    suspend fun setReadRecordEnabled(enabled: Boolean) {
88:    suspend fun setSkipDeleteConfirm(enabled: Boolean) {
95:    fun getTotalReadTime(): Flow<Long> {
103:    fun getLatestReadRecords(query: String = ""): Flow<List<ReadRecord>> {
127:    fun getAllRecordDetails(query: String = ""): Flow<List<ReadRecordDetail>> {
151:    fun getAllSessions(): Flow<List<ReadRecordSession>> {
161:    fun getBookSessions(bookName: String, bookAuthor: String): Flow<List<ReadRecordSession>> {
192:    fun getBookCopySessions(
221:    suspend fun countShelfCopies(bookName: String, bookAuthor: String): Int =
234:    fun getBookCopyReadTime(
242:    fun getBookCopyTimelineDays(
250:    fun getBookReadTime(bookName: String, bookAuthor: String): Flow<Long> {
264:    internal suspend fun reassignBookReadSessions(oldBook: Book, newBook: Book) {
329:    private fun List<ReadRecordSession>.toTimelineDays(): List<ReadRecordTimelineDay> =
339:    suspend fun getMergeCandidates(targetRecord: ReadRecord): List<ReadRecord> {
352:    suspend fun getUnknownAuthorRecords(bookName: String): List<ReadRecord> {
359:    suspend fun saveReadSession(newSession: ReadRecordSession) {
421:    private suspend fun hasKeepAliasDecision(bookName: String, bookAuthor: String): Boolean {
431:    private suspend fun updateReadRecord(session: ReadRecordSession, durationDelta: Long) {
454:    private suspend fun updateReadRecordDetail(
490:    suspend fun deleteDetail(detail: ReadRecordDetail): Boolean {
526:    suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean {
603:    private suspend fun rebuildDetailsAfterSessionMutation(
637:    private fun minPositive(left: Long, right: Long): Long = when {
643:    private suspend fun updateReadRecordTotal(
680:    suspend fun deleteReadRecord(record: ReadRecord): Boolean {
692:    suspend fun clearReadRecords(): Boolean {
703:    suspend fun mergeIndependentReadRecordsInto(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean {
709:    private suspend fun mergeSingleReadRecordInto(targetRecord: ReadRecord, sourceRecord: ReadRecord) =
712:    private suspend fun mergeIndependentReadRecords(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean {
748:    private suspend fun rebuildMergedDetails(
792:    suspend fun repairDuplicateSessions(): Int {
821:    private suspend fun rebuildDetailsAfterSessionRepair(
869:    suspend fun repairReadRecordIdentities(): ReadRecordRepairReport {
930:    suspend fun scanReadRecordIssues(): ReadRecordRepairReport {
961:    suspend fun reconcileRestoredReadRecordTotals() {
```

---

## 4) 本地对照：RdbSchema.ets 三表与 ReadRecord.ets 三个 interface

### 4.1 RdbSchema.ets 三张表 CREATE TABLE 原文与行号

文件：legado-with-md3-harmonyos/entry/src/main/ets/data/RdbSchema.ets（`wc -l` = 634 行）

同文件:311-323：
```ets
 311	  /**
 312	   * readRecord：上游 ReadRecord.kt，主键 (deviceId, bookName, bookAuthor)。
 313	   * deviceId 本地恒为空串（上游 Restore.kt 的 LOCAL_READ_RECORD_DEVICE_ID = ""）。
 314	   */
 315	  static readonly createReadRecord: string =
 316	    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
 317	    '`deviceId` TEXT NOT NULL, ' +
 318	    '`bookName` TEXT NOT NULL, ' +
 319	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
 320	    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
 321	    '`lastRead` INTEGER NOT NULL DEFAULT 0, ' +
 322	    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)' +
 323	    ')';
```

同文件:324-336：
```ets
 324	  /** readRecordDetail：上游 ReadRecordDetail.kt，主键 (deviceId, bookName, bookAuthor, date)。 */
 325	  static readonly createReadRecordDetail: string =
 326	    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
 327	    '`deviceId` TEXT NOT NULL, ' +
 328	    '`bookName` TEXT NOT NULL, ' +
 329	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
 330	    '`date` TEXT NOT NULL, ' +
 331	    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
 332	    '`readWords` INTEGER NOT NULL DEFAULT 0, ' +
 333	    '`firstReadTime` INTEGER NOT NULL DEFAULT 0, ' +
 334	    '`lastReadTime` INTEGER NOT NULL DEFAULT 0, ' +
 335	    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)' +
 336	    ')';
```

同文件:339-353：
```ets
 339	  /**
 340	   * readRecordSession：上游 ReadRecordSession.kt，主键 id 自增。
 341	   * words 列名是上游原样：它存的是本次阅读所在的章节序号，不是字数。
 342	   */
 343	  static readonly createReadRecordSession: string =
 344	    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
 345	    '`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, ' +
 346	    '`deviceId` TEXT NOT NULL, ' +
 347	    '`bookName` TEXT NOT NULL, ' +
 348	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
 349	    "`bookUrl` TEXT NOT NULL DEFAULT '', " +
 350	    '`startTime` INTEGER NOT NULL, ' +
 351	    '`endTime` INTEGER NOT NULL, ' +
 352	    '`words` INTEGER NOT NULL' +
 353	    ')';
```

### 4.2 RdbSchema.version 当前值

命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos && grep -n 'version' entry/src/main/ets/data/RdbSchema.ets`
输出命中行：16（注释）、17（值）。

原文（同文件:16-17）：
```ets
  16	  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。ZIP 兼容总账批 3 追加五张 G2 表（dictRules / homepage_modules / homepage_custom_sets / highlight_tag_rules / tag_group_rules）后升到 4；httpTTS 数据层追加 `httpTTS` 与 `read_aloud_voices` 两张表及一个唯一索引后升到 5；老库靠 ensure() 里的 IF NOT EXISTS 补齐；books 表补 format 列后升到 6；第七批（server 类）追加 `servers` 表与排序索引后升到 7；第八批（高亮规则边框）给 highlightRules 补 borderColor / borderWidth / borderRadius 三列后升到 8；朗读批 8 给 httpTTS 补 textParam / speedParam / toneParam 三个本地扩展列后升到 9。 */
  17	  static readonly version: number = 9;
```

### 4.3 ReadRecord.ets 三个 interface 完整定义（带行号）

文件：legado-with-md3-harmonyos/entry/src/main/ets/model/ReadRecord.ets（`wc -l` = 106 行）
命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos && cat -n entry/src/main/ets/model/ReadRecord.ets`

同文件:9-19：
```ets
     9	/** 书籍维度的阅读汇总，对应上游 ReadRecord。 */
    10	export interface ReadRecordSummary {
    11	  /** 设备标识。本地目前恒为空串，保留字段是为了与上游备份文件对齐。 */
    12	  deviceId: string;
    13	  bookName: string;
    14	  bookAuthor: string;
    15	  /** 累计阅读时长（毫秒）。 */
    16	  readTime: number;
    17	  /** 最后一次阅读的结束时间戳（毫秒）。 */
    18	  lastRead: number;
    19	}
```

同文件:21-41：
```ets
    21	/** 按自然日聚合的阅读明细，对应上游 ReadRecordDetail。 */
    22	export interface ReadRecordDetail {
    23	  deviceId: string;
    24	  bookName: string;
    25	  bookAuthor: string;
    26	  /** 本地时区的日期，格式 yyyy-MM-dd。 */
    27	  date: string;
    28	  /** 当天阅读总时长（毫秒）。跨午夜的会话已按午夜切开后累加。 */
    29	  readTime: number;
    30	  /**
    31	   * 当天阅读到的章节序号累加值。
    32	   *
    33	   * 上游同名段落注释写的是「当天阅读总字数」，但实际写入的是 durChapterIndex
    34	   * （见 ReadRecordRepository.kt:412），本地按上游行为照做，只在时间线上用于定位章节。
    35	   */
    36	  readWords: number;
    37	  /** 当天第一次阅读的起始时间戳。 */
    38	  firstReadTime: number;
    39	  /** 当天最后一次阅读的结束时间戳。 */
    40	  lastReadTime: number;
    41	}
```

同文件:43-54：
```ets
    43	/** 一次连续阅读时段，对应上游 ReadRecordSession。 */
    44	export interface ReadRecordSession {
    45	  deviceId: string;
    46	  bookName: string;
    47	  bookAuthor: string;
    48	  /** 书籍副本标识，本地就是 Book.id；空串表示未归属的历史记录。 */
    49	  bookUrl: string;
    50	  startTime: number;
    51	  endTime: number;
    52	  /** 本次阅读时所在的章节序号，用于时间线定位章节标题；不是字数。 */
    53	  chapterIndex: number;
    54	}
```

### 4.4 逐字段比对上游（原始差距清单，每项带锚点）

#### 4.4.1 SQL CREATE TABLE 逐字段比对

- readRecord：逐字段一致。
  上游 legado-with-MD3/app/schemas/io.legado.app.data.AppDatabase/133.json:1810 与本地 legado-with-md3-harmonyos/entry/src/main/ets/data/RdbSchema.ets:316-322 逐列相同：`deviceId` TEXT NOT NULL、`bookName` TEXT NOT NULL、`bookAuthor` TEXT NOT NULL DEFAULT ''、`readTime` INTEGER NOT NULL DEFAULT 0、`lastRead` INTEGER NOT NULL DEFAULT 0、PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)。
- readRecordDetail：逐字段一致。
  上游 133.json:1538 与本地 RdbSchema.ets:326-336 逐列相同：`deviceId` TEXT NOT NULL、`bookName` TEXT NOT NULL、`bookAuthor` TEXT NOT NULL DEFAULT ''、`date` TEXT NOT NULL、`readTime` INTEGER NOT NULL DEFAULT 0、`readWords` INTEGER NOT NULL DEFAULT 0、`firstReadTime` INTEGER NOT NULL DEFAULT 0、`lastReadTime` INTEGER NOT NULL DEFAULT 0、PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)。
- readRecordSession：逐字段一致。
  上游 133.json:1606 与本地 RdbSchema.ets:344-353 逐列相同：`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL、`deviceId` TEXT NOT NULL、`bookName` TEXT NOT NULL、`bookAuthor` TEXT NOT NULL DEFAULT ''、`bookUrl` TEXT NOT NULL DEFAULT ''、`startTime` INTEGER NOT NULL、`endTime` INTEGER NOT NULL、`words` INTEGER NOT NULL。

#### 4.4.2 Kotlin 实体字段 ↔ 本地 interface 字段（字段名/类型/默认值原文）

上游 ReadRecord（ReadRecord.kt:7-15）↔ 本地 ReadRecordSummary（ReadRecord.ets:10-19）：

| 上游 字段:类型 = 默认值（文件:行） | 本地 字段:类型（文件:行） |
| --- | --- |
| `deviceId: String = ""`（ReadRecord.kt:8） | `deviceId: string;`（ReadRecord.ets:12） |
| `bookName: String = ""`（ReadRecord.kt:9） | `bookName: string;`（ReadRecord.ets:13） |
| `bookAuthor: String = ""`（ReadRecord.kt:11，ColumnInfo defaultValue = "" 行10） | `bookAuthor: string;`（ReadRecord.ets:14） |
| `readTime: Long = 0L`（ReadRecord.kt:13，ColumnInfo defaultValue = "0" 行12） | `readTime: number;`（ReadRecord.ets:16） |
| `lastRead: Long = System.currentTimeMillis()`（ReadRecord.kt:15，ColumnInfo defaultValue = "0" 行14） | `lastRead: number;`（ReadRecord.ets:18） |

interface 声明名差异：上游 `data class ReadRecord`（ReadRecord.kt:7）↔ 本地 `export interface ReadRecordSummary`（ReadRecord.ets:10）。

上游 ReadRecordDetail（ReadRecordDetail.kt:10-30）↔ 本地 ReadRecordDetail（ReadRecord.ets:22-41）：

| 上游 字段:类型 = 默认值（文件:行） | 本地 字段:类型（文件:行） |
| --- | --- |
| `val deviceId: String = ""`（:11） | `deviceId: string;`（:23） |
| `val bookName: String = ""`（:12） | `bookName: string;`（:24） |
| `val bookAuthor: String = ""`（:14，ColumnInfo defaultValue = "" 行13） | `bookAuthor: string;`（:25） |
| `val date: String = ""`（:15） | `date: string;`（:27） |
| `var readTime: Long = 0L`（:19，ColumnInfo defaultValue = "0" 行18） | `readTime: number;`（:29） |
| `var readWords: Long = 0L`（:23，ColumnInfo defaultValue = "0" 行22） | `readWords: number;`（:36） |
| `var firstReadTime: Long = 0L`（:26，ColumnInfo defaultValue = "0" 行25） | `firstReadTime: number;`（:38） |
| `var lastReadTime: Long = 0L`（:29，ColumnInfo defaultValue = "0" 行28） | `lastReadTime: number;`（:40） |

上游 ReadRecordSession（ReadRecordSession.kt:10-37）↔ 本地 ReadRecordSession（ReadRecord.ets:44-54）：

| 上游 字段:类型 = 默认值（文件:行） | 本地 字段:类型（文件:行） |
| --- | --- |
| `val id: Long = 0`（:12，`@PrimaryKey(autoGenerate = true)` 行11） | interface 中无 `id` 成员（ReadRecord.ets:44-54） |
| `val deviceId: String = ""`（:14） | `deviceId: string;`（:45） |
| `val bookName: String = ""`（:15） | `bookName: string;`（:46） |
| `val bookAuthor: String = ""`（:17，ColumnInfo defaultValue = "" 行16） | `bookAuthor: string;`（:47） |
| `val bookUrl: String = ""`（:30，ColumnInfo defaultValue = "" 行29） | `bookUrl: string;`（:49） |
| `val startTime: Long = 0`（:33） | `startTime: number;`（:50） |
| `val endTime: Long = 0`（:34） | `endTime: number;`（:51） |
| `val words: Long = 0`（:37） | `chapterIndex: number;`（:53） |

上游会话类的 `val stableFingerprint: String` get()（ReadRecordSession.kt:40-42）与 `fun matchesBook(...)`（ReadRecordSession.kt:45-46）：本地 interface（ReadRecord.ets:44-54）无同名成员。
本地 CREATE TABLE readRecordSession 列名为 `words`（RdbSchema.ets:352），本地 interface 字段名为 `chapterIndex`（ReadRecord.ets:53）。

---

## 5) 本地 AppDatabase.version 对应物：RdbSchema.version 演进、三表加入版本、迁移代码

### 5.1 版本演进（只读 git 命令输出）

命令与输出：
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -- entry/src/main/ets/data/RdbSchema.ets
8129f26 feat(readaloud): 批8 HTTP TTS源与音色目录
434e8c7 feat(reader): 高亮规则补边框三字段，色带支持圆角与描边
930774c feat(backup): server 类 servers.json AES 读写 + WebDAV 客户端
b4e4788 feat(backup): A 组四类数据层与备份读写——书源/RSS 源/RSS 收藏/规则订阅
fd4e56c feat(rdb): books 表补 format 列，版本抬到 6
76d2536 feat(httptts): 批1 建 httpTTS 与 read_aloud_voices 两张表
124faf7 feat(backup): 批3 G2 五类新开表+读写桥——5 表/模型/仓储/导入器+写出恢复计数+真包往返，keyboardAssists 判不适用
76faf51 feat: 关系型存储迁移第三批落地（r283）
d31920a feat: 关系型存储迁移前两批落地（r282）
```

```
$ for c in d31920a 76faf51 124faf7 76d2536 fd4e56c b4e4788 930774c 434e8c7 8129f26; do git show $c:entry/src/main/ets/data/RdbSchema.ets | grep -E 'static readonly version: number'; done
d31920a  → static readonly version: number = 2;
76faf51  → static readonly version: number = 3;
124faf7  → static readonly version: number = 4;
76d2536  → static readonly version: number = 5;
fd4e56c  → static readonly version: number = 6;
b4e4788  → static readonly version: number = 6;
930774c  → static readonly version: number = 7;
434e8c7  → static readonly version: number = 8;
8129f26  → static readonly version: number = 9;
```

```
$ git log --diff-filter=A --format='%H %s' -- entry/src/main/ets/data/RdbSchema.ets
d31920a9ebcad02eb04bb2a81325c033e38aee69 feat: 关系型存储迁移前两批落地（r282）
$ git log -1 --format='%H %s'
4ee01e66895885536f5adf262a889779b30ca0fe feat(readaloud): 两朗读面板视觉对齐上游 Material3 磨砂玻璃 + ValueStepper + 三tab
```

最早版本取值原文（`git show d31920a:entry/src/main/ets/data/RdbSchema.ets | head -18`）：
```
15	export class RdbSchema {
16	  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。第二批追加五张表后升到 2。 */
17	  static readonly version: number = 2;
```

版本 1 检索：
命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log -p --follow -- entry/src/main/ets/data/RdbSchema.ets | grep -nE 'version: number = 1;'`
输出：未查到（grep 退出码 1，无输出）。

### 5.2 三张表在哪版加入（只读 git 命令输出）

命令与输出：
```
$ git show d31920a:entry/src/main/ets/data/RdbSchema.ets | grep -n readRecord
（无输出，grep 退出码 1）
$ git show 76faf51:entry/src/main/ets/data/RdbSchema.ets | grep -n 'CREATE TABLE IF NOT EXISTS' | grep -i readrecord
311:    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
322:    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
339:    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
```

76faf51 的版本值原文：`static readonly version: number = 3;`
该提交的 readRecordSession 建表原文锚点：`76faf51:entry/src/main/ets/data/RdbSchema.ets:339` 起。

### 5.3 ALTER 语句检索与原文

命令：
```
cd /n/HarmonyProjects/legado-with-md3-harmonyos && grep -rni 'ALTER TABLE' entry/src/main/ets/ | grep -i readrecord
```
输出：未查到（grep 无输出）。

同文件内实际存在的 ALTER 语句原文（entry/src/main/ets/data/RdbSchema.ets:594-629）：
```ets
 594	    // books.format 是后加的列：CREATE TABLE IF NOT EXISTS 不会给老库补列，
 595	    // 必须单独 ALTER；ensure() 会被反复调用，所以只能靠吞「duplicate column」做到幂等。
 596	    try {
 597	      await store.executeSql("ALTER TABLE books ADD COLUMN format TEXT NOT NULL DEFAULT ''");
 598	    } catch (_) {
 599	      // 列已存在（duplicate column name）是正常路径，不记错误
 600	    }
 601	    // highlightRules 三个边框列是后加的：CREATE TABLE IF NOT EXISTS 不会给老库补列。
 602	    // 与 books.format 同样靠吞「duplicate column」做到幂等。
 603	    try {
 604	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderColor INTEGER");
 605	    } catch (_) {
 606	      // 列已存在（duplicate column name）是正常路径，不记错误
 607	    }
 608	    try {
 609	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderWidth REAL NOT NULL DEFAULT 1");
 610	    } catch (_) {
 611	    }
 612	    try {
 613	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderRadius REAL NOT NULL DEFAULT 4");
 614	    } catch (_) {
 615	    }
 616	    // 朗读批 8：httpTTS 三个本地扩展列。老库靠吞「duplicate column」做到幂等，
 617	    // 新库 createHttpTts 已含这三列、ALTER 走到 duplicate 分支被吞，两条路径都安全。
 618	    try {
 619	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN textParam TEXT NOT NULL DEFAULT 'text'");
 620	    } catch (_) {
 621	    }
 622	    try {
 623	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN speedParam TEXT NOT NULL DEFAULT 'speed'");
 624	    } catch (_) {
 625	    }
 626	    try {
 627	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN toneParam TEXT NOT NULL DEFAULT 'tone'");
 628	    } catch (_) {
 629	    }
```

### 5.4 迁移代码原文（建表与版本写入路径）

entry/src/main/ets/data/RdbSchema.ets:537 + 560-563（`allStatements` 中三表位置）：
```
537:  private static readonly allStatements: string[] = [
560:    RdbSchema.createChaptersIndexBookUrlIndex,
561:    RdbSchema.createReadRecord,
562:    RdbSchema.createReadRecordDetail,
563:    RdbSchema.createReadRecordSession,
```

entry/src/main/ets/data/RdbSchema.ets:583-593 + 630-632（`ensure()` 原文）：
```ets
 583	  /**
 584	   * 建表并更新版本号。
 585	   * 全部语句都是 IF NOT EXISTS，重复执行无副作用，
 586	   * 所以不需要按版本号分支——新增表时往 allStatements 追加即可。
 587	   */
 588	  static async ensure(store: relationalStore.RdbStore): Promise<void> {
 589	    for (let index = 0; index < RdbSchema.allStatements.length; index++) {
 590	      const statement = RdbSchema.allStatements[index];
 591	      if (statement === undefined) { continue; }
 592	      await store.executeSql(statement);
 593	    }
```
```ets
 630	    if (store.version !== RdbSchema.version) {
 631	      store.version = RdbSchema.version;
 632	    }
 633	  }
 634	}
```

entry/src/main/ets/data/RdbStore.ets（调用 `ensure()` 的原文，grep 输出原文）：
```
39:        name: RdbStore.storeName,
40:        securityLevel: relationalStore.SecurityLevel.S2
48:      await store.setLocale('zh');
49:      await RdbSchema.ensure(store);
```
`grep -rn 'RdbSchema.version\|\.version =' entry/src/main/ets/data/RdbStore.ets entry/src/main/ets/data/RdbSchema.ets` 输出 `entry/src/main/ets/data/RdbSchema.ets:630` 与 `:631` 两行。

entry/src/main/ets/data/RdbMigration.ets（163 行）——数据搬迁原文（第三批涉及阅读记录）：

同文件:121-156：
```ets
 121	  /**
 122	   * 第三批：书架与章节、阅读记录。
 123	   *
 124	   * books 必须写在 chapters 之前：chapters 的外键指向 books。
 125	   * 走一个事务、一个标记，因为章节离开书就没有意义，半搬完的状态最难排查。
 126	   *
 127	   * 阅读记录内部顺序也不能换：`migrateFromPreferences` 读 `sessions_v1` 时是
 128	   * 整表覆盖，`migrateLegacyInto` 读更老的 `legado_read_time_records` 是追加。
 129	   * 反过来先跑追加，整表覆盖会把刚追加的记录一起删掉。
 130	   */
 131	  private static async migrateThirdBatch(context: Context): Promise<boolean> {
 132	    if (await RdbMigration.isDone(context, RdbMigration.markerKeyV3)) {
 133	      return false;
 134	    }
 135	    try {
 136	      const store = await RdbStore.getStore(context);
 137	      await RdbSchema.ensure(store);
 138	      store.beginTransaction();
 139	      try {
 140	        await ReadRecordRepository.migrateFromPreferences(context, store);
 141	        await ReadRecordRepository.migrateLegacyInto(context, store);
 142	        await BookRepository.migrateFromPreferences(context, store);
 143	        store.commit();
 144	      } catch (error) {
 145	        store.rollBack();
 146	        throw new Error(`搬迁写入失败：${error instanceof Error ? error.message : String(error)}`);
 147	      }
 148	      await RdbMigration.writeMarker(context, RdbMigration.markerKeyV3);
 149	      return true;
 150	    } catch (error) {
 151	      if (error instanceof Error) {
 152	        console.error(`RdbMigration 第三批搬迁失败，保留 preferences 老数据：${error.message}`);
 153	      }
 154	      return false;
 155	    }
 156	  }
```

同文件:28-35（标记键原文）：
```ets
 28	export class RdbMigration {
 29	  /** 第一批（书签、划线、搜索历史）的搬迁标记键，值存完成时间戳。 */
 30	  static readonly markerKeyV1: string = 'rdb_migrated_v1_1';
 31	  /** 第二批（分组、划线规则、正文处理、目录规则、替换规则）的搬迁标记键。 */
 32	  static readonly markerKeyV2: string = 'rdb_migrated_v1_2';
 33	  /** 第三批（书架与章节、阅读记录）的搬迁标记键。 */
 34	  static readonly markerKeyV3: string = 'rdb_migrated_v1_3';
 35	  private static readonly preferenceName: string = 'legado_rdb_migration';
```

同文件:54-59（`runIfNeeded` 原文）：
```ets
 54	  static async runIfNeeded(context: Context): Promise<boolean> {
 55	    const migratedV1 = await RdbMigration.migrateFirstBatch(context);
 56	    const migratedV2 = await RdbMigration.migrateSecondBatch(context);
 57	    const migratedV3 = await RdbMigration.migrateThirdBatch(context);
 58	    return migratedV1 || migratedV2 || migratedV3;
 59	  }
```

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；此处为汇总入口，命令清单见各节“命令”行。）

# 第2项：记账时序三个常量 —— 静态只读采集原文材料

采集方式：ops_bash（Bash）只读命令；未执行任何仓库写操作、git add/commit/checkout/stash。
上游前缀 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/
本地前缀 /n/HarmonyProjects/legado-with-md3-harmonyos/

====================================================================

## 1) 三个常量定义行 + 数值 + 字面量原文
====================================================================

### AUTO_SAVE_INTERVAL
- 锚点：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/ReadBook.kt:223
- 定义行原文：
```
 223	    private const val AUTO_SAVE_INTERVAL = 120 * 1000L
```
- 字段名：AUTO_SAVE_INTERVAL；类型：private const val（Long，字面量 120 * 1000L）

### MIN_READ_DURATION
- 锚点：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/ReadBook.kt:225
- 定义行原文：
```
 225	    private const val MIN_READ_DURATION = 10 * 1000L
```
- 字段名：MIN_READ_DURATION；类型：private const val（Long，字面量 10 * 1000L）

### CONTINUOUS_READ_SESSION_GAP_MILLIS
- 锚点：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt:7
- 定义行原文：
```
   7	internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L
```
- 字段名：CONTINUOUS_READ_SESSION_GAP_MILLIS；类型：internal const val（Long，字面量 20 * 60 * 1000L）

====================================================================

## 2) 每个常量 grep -rn 完整结果 + 每使用点上下文
====================================================================

命令与输出（cwd=/n/HarmonyProjects/legado-with-MD3）：

### grep -rn 'AUTO_SAVE_INTERVAL' . --include=*.kt
```
./app/src/main/java/io/legado/app/model/ReadBook.kt:223:    private const val AUTO_SAVE_INTERVAL = 120 * 1000L
./app/src/main/java/io/legado/app/model/ReadBook.kt:952:                    delay(AUTO_SAVE_INTERVAL)
```
- 命中数：2（含定义行 1，使用点 1）
- 使用点上下文 ReadBook.kt:947-957（锚点 model/ReadBook.kt:952）：
```
 947	    fun startAutoSaveSession() {
 948	        synchronized(this) {
 949	            autoSaveJob?.cancel()
 950	            autoSaveJob = ioScope.launch {
 951	                while (isActive) {
 952	                    delay(AUTO_SAVE_INTERVAL)
 953	                    commitSessionInternal()
 954	                }
 955	            }
 956	        }
 957	    }
```

### grep -rn 'MIN_READ_DURATION' . --include=*.kt
```
./app/src/main/java/io/legado/app/model/ReadBook.kt:225:    private const val MIN_READ_DURATION = 10 * 1000L
./app/src/main/java/io/legado/app/model/ReadBook.kt:983:        if (sessionDuration < MIN_READ_DURATION) {
./app/src/main/java/io/legado/app/model/ReadBook.kt:1016:        if (sessionDuration < MIN_READ_DURATION) return
```
- 命中数：3（含定义行 1，使用点 2）
- 使用点上下文 ReadBook.kt:980-992（锚点 model/ReadBook.kt:983）：
```
 980	    private suspend fun commitSessionInternal() {
 981	        val sessionToSave = synchronized(this) { currentActiveSession } ?: return
 982	        val sessionDuration = sessionToSave.endTime - sessionToSave.startTime
 983	        if (sessionDuration < MIN_READ_DURATION) {
 984	            return
 985	        }
 986	        try {
 987	            readRecordRepository.saveReadSession(sessionToSave)
 988	        } catch (e: Exception) {
 989	            AppLog.put("保存阅读会话出错: ${sessionToSave.bookName}", e)
 990	            return
 991	        }
 992	        // 保存成功后立即创建新 session，避免 auto-save 空窗期
```
- 使用点上下文 ReadBook.kt:1014-1022（锚点 model/ReadBook.kt:1016）：
```
1014	    private suspend fun saveSessionToDb(session: ReadRecordSession) {
1015	        val sessionDuration = session.endTime - session.startTime
1016	        if (sessionDuration < MIN_READ_DURATION) return
1017	        try {
1018	            readRecordRepository.saveReadSession(session)
1019	        } catch (e: Exception) {
1020	            AppLog.put("保存阅读会话出错: ${session.bookName}", e)
1021	        }
1022	    }
```

### grep -rn 'CONTINUOUS_READ_SESSION_GAP_MILLIS' . --include=*.kt
```
./app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt:7:internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:16:import io.legado.app.data.entities.readRecord.CONTINUOUS_READ_SESSION_GAP_MILLIS
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:553:                        if (previous != null && current.startTime - previous.endTime <= CONTINUOUS_READ_SESSION_GAP_MILLIS) {
./app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:11:import io.legado.app.data.entities.readRecord.CONTINUOUS_READ_SESSION_GAP_MILLIS
./app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:299:        val gapLimit = CONTINUOUS_READ_SESSION_GAP_MILLIS
```
- 命中数：5（含定义行 1，import 2，使用点 2）
- 使用点上下文 data/repository/ReadRecordRepository.kt:551-559（锚点 :553）：
```
 551	                    val groups = sessions.fold(mutableListOf<MutableList<ReadRecordSession>>()) { groups, current ->
 552	                        val previous = groups.lastOrNull()?.lastOrNull()
 553	                        if (previous != null && current.startTime - previous.endTime <= CONTINUOUS_READ_SESSION_GAP_MILLIS) {
 554	                            groups.last().add(current)
 555	                        } else {
 556	                            groups.add(mutableListOf(current))
 557	                        }
 558	                        groups
 559	                    }
```
- 使用点上下文 ui/book/readRecord/ReadRecordViewModel.kt:294-314（锚点 :299；完整函数体见第4节）：
```
 294	    private fun mergeContinuousSessions(sessions: List<ReadRecordSession>): List<ReadRecordSession> {
 295	        if (sessions.isEmpty()) return emptyList()
 296	        val mergedList = mutableListOf<ReadRecordSession>()
 297	        mergedList.add(sessions.first().copy())
 298	
 299	        val gapLimit = CONTINUOUS_READ_SESSION_GAP_MILLIS
 300	
 301	        for (i in 1 until sessions.size) {
 302	            val current = sessions[i]
 303	            val last = mergedList.last()
 304	            if (current.bookName == last.bookName &&
 305	                current.bookAuthor == last.bookAuthor &&
 306	                (current.startTime - last.endTime) <= gapLimit
 307	            ) {
 308	                mergedList[mergedList.lastIndex] = last.copy(endTime = current.endTime)
 309	            } else {
 310	                mergedList.add(current.copy())
 311	            }
 312	        }
 313	        return mergedList
 314	    }
```

====================================================================

## 3) ReadBook.kt 八个函数完整函数体（带行号）
====================================================================
文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/model/ReadBook.kt

命令：awk 'NR>=878 && NR<=1025 {printf "%4d\t%s\n", NR, $0}' app/src/main/java/io/legado/app/model/ReadBook.kt

函数定义行定位（grep -nE）：
```
878:    fun startReadSession() {
886:    fun initReadTime() {
917:    fun upReadTime() {
947:    fun startAutoSaveSession() {
959:    fun stopAutoSaveSession() {
966:    fun commitReadSession() {
980:    private suspend fun commitSessionInternal() {
1014:    private suspend fun saveSessionToDb(session: ReadRecordSession) {
```

原文 878-1022：
```
 878	    fun startReadSession() {
 879	        synchronized(this) {
 880	            readStartTime = System.currentTimeMillis()
 881	            initReadTime()
 882	            startAutoSaveSession()
 883	        }
 884	    }
 885	
 886	    fun initReadTime() {
 887	        synchronized(this) {
 888	            val currentBook = book ?: return
 889	            val currentBookUrl = currentBook.bookUrl
 890	            val currentBookName = currentBook.name
 891	            val currentBookAuthor = currentBook.author
 892	            if (currentActiveSession != null &&
 893	                currentActiveSession!!.matchesBook(
 894	                    currentBookUrl,
 895	                    currentBookName,
 896	                    currentBookAuthor
 897	                ).not()
 898	            ) {
 899	                commitReadSession()
 900	            }
 901	
 902	            if (currentActiveSession == null) {
 903	                lastReadLength = currentReadLength
 904	                currentActiveSession = ReadRecordSession(
 905	                    deviceId = "",
 906	                    bookName = currentBookName,
 907	                    bookAuthor = currentBookAuthor,
 908	                    bookUrl = currentBookUrl,
 909	                    startTime = readStartTime,
 910	                    endTime = readStartTime,
 911	                    words = durChapterIndex.toLong()
 912	                )
 913	            }
 914	        }
 915	    }
 916	
 917	    fun upReadTime() {
 918	        synchronized(this) {
 919	            val currentBook = book ?: return
 920	            val currentLength = currentReadLength
 921	            val currentBookUrl = currentBook.bookUrl
 922	            val currentBookName = currentBook.name
 923	            val currentBookAuthor = currentBook.author
 924	            val endTime = System.currentTimeMillis()
 925	
 926	            if (currentActiveSession == null ||
 927	                currentActiveSession!!.matchesBook(
 928	                    currentBookUrl,
 929	                    currentBookName,
 930	                    currentBookAuthor
 931	                ).not()
 932	            ) {
 933	                initReadTime()
 934	                return
 935	            }
 936	
 937	            currentActiveSession = currentActiveSession!!.copy(
 938	                endTime = endTime,
 939	                words = durChapterIndex.toLong()
 940	            )
 941	
 942	            readStartTime = endTime
 943	            lastReadLength = currentLength
 944	        }
 945	    }
 946	
 947	    fun startAutoSaveSession() {
 948	        synchronized(this) {
 949	            autoSaveJob?.cancel()
 950	            autoSaveJob = ioScope.launch {
 951	                while (isActive) {
 952	                    delay(AUTO_SAVE_INTERVAL)
 953	                    commitSessionInternal()
 954	                }
 955	            }
 956	        }
 957	    }
 958	
 959	    fun stopAutoSaveSession() {
 960	        synchronized(this) {
 961	            autoSaveJob?.cancel()
 962	            autoSaveJob = null
 963	        }
 964	    }
 965	
 966	    fun commitReadSession() {
 967	        val sessionToCommit = synchronized(this) {
 968	            val session = currentActiveSession
 969	            currentActiveSession = null
 970	            session
 971	        } ?: return
 972	        ioScope.launch {
 973	            saveSessionToDb(sessionToCommit)
 974	        }
 975	    }
 976	
 977	    /**
 978	     * 内部提交逻辑（auto-save 专用）：保存后立即创建新 session 保证连续记录
 979	     */
 980	    private suspend fun commitSessionInternal() {
 981	        val sessionToSave = synchronized(this) { currentActiveSession } ?: return
 982	        val sessionDuration = sessionToSave.endTime - sessionToSave.startTime
 983	        if (sessionDuration < MIN_READ_DURATION) {
 984	            return
 985	        }
 986	        try {
 987	            readRecordRepository.saveReadSession(sessionToSave)
 988	        } catch (e: Exception) {
 989	            AppLog.put("保存阅读会话出错: ${sessionToSave.bookName}", e)
 990	            return
 991	        }
 992	        // 保存成功后立即创建新 session，避免 auto-save 空窗期
 993	        synchronized(this) {
 994	            val current = currentActiveSession
 995	            if (current != null &&
 996	                current.matchesBook(
 997	                    sessionToSave.bookUrl,
 998	                    sessionToSave.bookName,
 999	                    sessionToSave.bookAuthor
1000	                )
1001	            ) {
1002	                currentActiveSession = current.copy(
1003	                    startTime = sessionToSave.endTime,
1004	                    endTime = sessionToSave.endTime,
1005	                    words = durChapterIndex.toLong()
1006	                )
1007	            }
1008	        }
1009	    }
1010	
1011	    /**
1012	     * 将 session 写入数据库（pause 专用，不重建 session）
1013	     */
1014	    private suspend fun saveSessionToDb(session: ReadRecordSession) {
1015	        val sessionDuration = session.endTime - session.startTime
1016	        if (sessionDuration < MIN_READ_DURATION) return
1017	        try {
1018	            readRecordRepository.saveReadSession(session)
1019	        } catch (e: Exception) {
1020	            AppLog.put("保存阅读会话出错: ${session.bookName}", e)
1021	        }
1022	    }
```

### 3a) commitSessionInternal 与 saveSessionToDb 的原文差异与各自调用者（贴调用行）

各自函数定义与注释原文：
- commitSessionInternal（model/ReadBook.kt:977-980 注释+签名）：
```
 977	    /**
 978	     * 内部提交逻辑（auto-save 专用）：保存后立即创建新 session 保证连续记录
 979	     */
 980	    private suspend fun commitSessionInternal() {
```
- saveSessionToDb（model/ReadBook.kt:1011-1014 注释+签名）：
```
1011	    /**
1012	     * 将 session 写入数据库（pause 专用，不重建 session）
1013	     */
1014	    private suspend fun saveSessionToDb(session: ReadRecordSession) {
```
- commitSessionInternal 内有重建块（model/ReadBook.kt:992-1008）：
```
 992	        // 保存成功后立即创建新 session，避免 auto-save 空窗期
 993	        synchronized(this) {
 994	            val current = currentActiveSession
 995	            if (current != null &&
 996	                current.matchesBook(
 997	                    sessionToSave.bookUrl,
 998	                    sessionToSave.bookName,
 999	                    sessionToSave.bookAuthor
1000	                )
1001	            ) {
1002	                currentActiveSession = current.copy(
1003	                    startTime = sessionToSave.endTime,
1004	                    endTime = sessionToSave.endTime,
1005	                    words = durChapterIndex.toLong()
1006	                )
1007	            }
1008	        }
```
- saveSessionToDb 全文无重建块（model/ReadBook.kt:1014-1022，见上）。

调用者 grep 原文：
```
grep -rn 'commitSessionInternal' . --include=*.kt
./app/src/main/java/io/legado/app/model/ReadBook.kt:953:                    commitSessionInternal()
./app/src/main/java/io/legado/app/model/ReadBook.kt:980:    private suspend fun commitSessionInternal() {

grep -rn 'saveSessionToDb' . --include=*.kt
./app/src/main/java/io/legado/app/model/ReadBook.kt:973:            saveSessionToDb(sessionToCommit)
./app/src/main/java/io/legado/app/model/ReadBook.kt:1014:    private suspend fun saveSessionToDb(session: ReadRecordSession) {
```
- commitSessionInternal 调用行 model/ReadBook.kt:953 位于 startAutoSaveSession 的 ioScope.launch 循环内（见 947-957 原文）。
- saveSessionToDb 调用行 model/ReadBook.kt:973 位于 commitReadSession 内（见 966-975 原文）。

### 3b) auto-save 成功后 currentActiveSession 重建、startTime 取值（原文）
- 锚点：model/ReadBook.kt:992-1008（原文见 3a 重建块）
- 重建语句 model/ReadBook.kt:1002-1006：startTime = sessionToSave.endTime；endTime = sessionToSave.endTime；words = durChapterIndex.toLong()。
- 判定前置 model/ReadBook.kt:995-1001：current.matchesBook(sessionToSave.bookUrl, sessionToSave.bookName, sessionToSave.bookAuthor)。

### 3c) 全仓 grep -rn 'upReadTime' 每个触发点 + 上下文
```
./app/src/main/java/io/legado/app/model/ReadBook.kt:917:    fun upReadTime() {
./app/src/main/java/io/legado/app/model/ReadBook.kt:1080:        upReadTime()
./app/src/main/java/io/legado/app/model/ReadBook.kt:1284:        upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:370:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:744:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:752:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:787:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:793:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1043:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1812:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/BaseReadAloudService.kt:1820:        bookSession.upReadTime()
./app/src/main/java/io/legado/app/service/readaloud/ReadAloudBookSession.kt:233:    fun upReadTime() {
./app/src/main/java/io/legado/app/service/readaloud/ReadAloudBookSession.kt:237:            ReadBook.upReadTime()
```
- 命中数：13（定义/转发 3，触发点 10）

触发点上下文（各带锚点）：

-- model/ReadBook.kt:1080（onComposeManualPageCommitted），原文 1071-1083：
```
1071	    /**
1072	     * Compose 画布手动翻页提交后的旧 `curPageChanged` 副作用：阅读时长、预下载、进度落库。
1073	     *
1074	     * 旧 View 的 `moveToNextPage/moveToPrevPage/setPageIndex` 每次翻页都做这三件事
1075	     * （`saveRead(true)` 内部自带 300ms 合并窗口与尾随写入，正为快速翻页准备）。Compose 画布
1076	     * 把"发布快照"从热路径摘掉后连带丢了它们，表现为：翻页中崩溃/被杀回到上次切章位置、
1077	     * 纯静读的阅读时长不计、N+2 章预取推迟。`publishSnapshot()` 仍不发——那是热路径性能决定。
1078	     */
1079	    fun onComposeManualPageCommitted() {
1080	        upReadTime()
1081	        preDownload()
1082	        saveRead(pageChanged = true)
1083	    }
```

-- model/ReadBook.kt:1284，原文 1274-1286：
```
1274	                            ReadAloud.pause(appCtx)
1275	                        } else {
1276	                            readAloud(!BaseReadAloudService.pause)
1277	                        }
1278	                    } else {
1279	                        ReadAloud.syncLayout()
1280	                    }
1281	                }
1282	            }
1283	        }
1284	        upReadTime()
1285	        preDownload()
1286	    }
```

-- service/BaseReadAloudService.kt:370（onDestroy 内），原文 362-373：
```
 362	            PlaybackCapsuleSource.ReadAloud,
 363	            false
 364	        )
 365	        capsuleOverlayWindow?.close()
 366	        capsuleOverlayWindow = null
 367	        // 配乐是第二条音轨：服务销毁前必须自己收掉，否则留下停不下来的音乐
 368	        readAloudBgm.release()
 369	        readAloudEffect.release()
 370	        bookSession.upReadTime()
 371	        bookSession.updateProgress(currentProgress, forceSave = true, expectedChapterIndex = currentChapterIndex)
 372	        super.onDestroy()
 373	        prepareReadAloudGeneration++
```

-- service/BaseReadAloudService.kt:744，原文 736-745：
```
 736	        pause = false
 737	        needResumeOnAudioFocusGain = false
 738	        needResumeOnCallStateIdle = false
 739	        upMediaSessionPlaybackState(PlaybackStateCompat.STATE_PLAYING)
 740	        upMediaProgress()
 741	        upReadAloudNotification()
 742	        sessionStore.setStatus(ReadAloudSessionStatus.Playing)
 743	        postEvent(EventBus.ALOUD_STATE, Status.PLAY)
 744	        bookSession.upReadTime()
 745	    }
```

-- service/BaseReadAloudService.kt:752（pauseReadAloud 内），原文 749-757：
```
 749	    @CallSuper
 750	    open fun pauseReadAloud(abandonFocus: Boolean = true) {
 751	        readAloudBgm.pause()
 752	        bookSession.upReadTime()
 753	        bookSession.updateProgress(currentProgress, forceSave = true, expectedChapterIndex = currentChapterIndex)
 754	        if (useWakeLock) {
 755	            wakeLock.release()
 756	            wifiLock?.release()
 757	        }
```

-- service/BaseReadAloudService.kt:787，原文 779-788：
```
 779	        pause = false
 780	        needResumeOnAudioFocusGain = false
 781	        needResumeOnCallStateIdle = false
 782	        upReadAloudNotification()
 783	        upMediaSessionPlaybackState(PlaybackStateCompat.STATE_PLAYING)
 784	        upMediaProgress()
 785	        sessionStore.setStatus(ReadAloudSessionStatus.Playing)
 786	        postEvent(EventBus.ALOUD_STATE, Status.PLAY)
 787	        bookSession.upReadTime()
 788	    }
```

-- service/BaseReadAloudService.kt:793（upTtsProgress 内），原文 790-801：
```
 790	    abstract fun upSpeechRate(reset: Boolean = false)
 791	
 792	    fun upTtsProgress(progress: Int) {
 793	        bookSession.upReadTime()
 794	        val chapterPosition = progress.coerceAtLeast(0)
 795	        if (hasSpeechPlaybackQueue) {
 796	            playbackQueue.cursorAt(chapterPosition)?.let(::publishPlaybackInfo)
 797	        } else {
 798	            val chapterLength = readerReadAloudChapter?.chapterLength ?: chapterPosition
 799	            sessionStore.updatePlayback(
 800	                ReadAloudPlaybackInfo(
 801	                    chapterTitle = readerReadAloudChapter?.title.orEmpty(),
```

-- service/BaseReadAloudService.kt:1043（prevP 内），原文 1042-1051：
```
1042	    private fun prevP() {
1043	        bookSession.upReadTime()
1044	        if (hasSpeechPlaybackQueue) {
1045	            val current = playbackCursor ?: ReadAloudPlaybackCursor(nowSpeak, paragraphStartPos)
1046	            playbackQueue.previous(current)?.let { previous ->
1047	                playStop()
1048	                moveToPlaybackCursor(previous)
1049	                play()
1050	            } ?: run {
1051	                toLast = true
```

-- service/BaseReadAloudService.kt:1812（prevChapter 内），原文 1809-1816：
```
1809	    open fun prevChapter() {
1810	        // 只清分钟模式装的章末臂标；章节配额的计数跨章保留，否则「读 N 章」永远数不满
1811	        clearFinishChapterFlag()
1812	        bookSession.upReadTime()
1813	        toLast = false
1814	        resumeReadAloudInternal()
1815	        switchChapter(bookSession.chapterIndex - 1, true)
1816	    }
```

-- service/BaseReadAloudService.kt:1820（nextChapter 内），原文 1818-1824：
```
1818	    open fun nextChapter() {
1819	        clearFinishChapterFlag()
1820	        bookSession.upReadTime()
1821	        AppLog.putDebug("${readerReadAloudChapter?.title} 朗读结束跳转下一章并朗读")
1822	        resumeReadAloudInternal()
1823	        switchChapter(bookSession.chapterIndex + 1, true)
1824	    }
```

-- service/readaloud/ReadAloudBookSession.kt:233 + :237（转发），原文 232-243：
```
 232	    @Synchronized
 233	    fun upReadTime() {
 234	        val book = book ?: return
 235	        if (owns(ReadBook.book?.bookUrl) && ReadBook.isUiActive) {
 236	            finishReadTime()
 237	            ReadBook.upReadTime()
 238	            return
 239	        }
 240	        val now = System.currentTimeMillis()
 241	        val record = readRecord ?: ReadRecordSession(
 242	            bookUrl = book.bookUrl, bookName = book.name, bookAuthor = book.author,
 243	            startTime = now, endTime = now, words = chapterIndex.toLong(),
```

====================================================================

## 4) mergeContinuousSessions（上游）位置 + 完整函数体 + 判据原文
====================================================================

- grep -rn 'mergeContinuousSessions' . --include=*.kt：
```
./app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:145:                mergeContinuousSessions(sessions).reversed()
./app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:294:    private fun mergeContinuousSessions(sessions: List<ReadRecordSession>): List<ReadRecordSession> {
```
- 定义锚点：ui/book/readRecord/ReadRecordViewModel.kt:294
- 完整函数体原文（294-314，同 2 节所贴）：
```
 294	    private fun mergeContinuousSessions(sessions: List<ReadRecordSession>): List<ReadRecordSession> {
 295	        if (sessions.isEmpty()) return emptyList()
 296	        val mergedList = mutableListOf<ReadRecordSession>()
 297	        mergedList.add(sessions.first().copy())
 298	
 299	        val gapLimit = CONTINUOUS_READ_SESSION_GAP_MILLIS
 300	
 301	        for (i in 1 until sessions.size) {
 302	            val current = sessions[i]
 303	            val last = mergedList.last()
 304	            if (current.bookName == last.bookName &&
 305	                current.bookAuthor == last.bookAuthor &&
 306	                (current.startTime - last.endTime) <= gapLimit
 307	            ) {
 308	                mergedList[mergedList.lastIndex] = last.copy(endTime = current.endTime)
 309	            } else {
 310	                mergedList.add(current.copy())
 311	            }
 312	        }
 313	        return mergedList
 314	    }
```
- 判据原文（ui/book/readRecord/ReadRecordViewModel.kt:304-306）：
  current.bookName == last.bookName && current.bookAuthor == last.bookAuthor && (current.startTime - last.endTime) <= gapLimit
- 等价分组判据（data/repository/ReadRecordRepository.kt:551-559，见第2节）：previous != null && current.startTime - previous.endTime <= CONTINUOUS_READ_SESSION_GAP_MILLIS
- 调用行（ui/book/readRecord/ReadRecordViewModel.kt:145）：mergeContinuousSessions(sessions).reversed()

====================================================================

## 5) 本地对照（legado-with-md3-harmonyos）
====================================================================
文件：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets

### 5.1 三个常量定义行 + 数值（原文 88-99）
- minimumReadDurationMs：锚点 entry/src/main/ets/data/ReadRecordRepository.ets:93
- autoSaveIntervalMs：锚点 entry/src/main/ets/data/ReadRecordRepository.ets:95
- continuousSessionGapMs：锚点 entry/src/main/ets/data/ReadRecordRepository.ets:97
```
  88	  private static readonly selectDisableReadRecord: string =
  89	    'SELECT `bookUrl`, `disableReadRecord` FROM `books` ' +
  90	    'WHERE `bookUrl` = ? OR `disableReadRecord` = 1';
  91	
  92	  /** 一次阅读不足这个时长就不记账，对应上游 ReadBook.MIN_READ_DURATION。 */
  93	  static readonly minimumReadDurationMs: number = 10 * 1000;
  94	  /** 自动提交间隔，对应上游 ReadBook.AUTO_SAVE_INTERVAL。 */
  95	  static readonly autoSaveIntervalMs: number = 120 * 1000;
  96	  /** 连续会话合并阈值，对应上游 CONTINUOUS_READ_SESSION_GAP_MILLIS。 */
  97	  static readonly continuousSessionGapMs: number = 20 * 60 * 1000;
  98	
  99	  private static saveQueue: Promise<void> = Promise.resolve();
```

### 5.2 六个方法完整函数体（带行号）

-- start，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:502（原文 500-517）：
```
 500	   * 同一本书重复调用不会重置起点。
 501	   */
 502	  static async start(context: Context, book: Book, chapterIndex: number): Promise<void> {
 503	    if (ReadRecordRepository.activeBookId.length > 0 && ReadRecordRepository.activeBookId !== book.id) {
 504	      await ReadRecordRepository.commit(context);
 505	    }
 506	    if (ReadRecordRepository.activeBookId === book.id && ReadRecordRepository.activeStartTime > 0) {
 507	      ReadRecordRepository.activeChapterIndex = chapterIndex;
 508	      return;
 509	    }
 510	    const now = Date.now();
 511	    ReadRecordRepository.activeBookId = book.id;
 512	    ReadRecordRepository.activeBookName = book.title;
 513	    ReadRecordRepository.activeBookAuthor = book.author;
 514	    ReadRecordRepository.activeStartTime = now;
 515	    ReadRecordRepository.activeEndTime = now;
 516	    ReadRecordRepository.activeChapterIndex = chapterIndex;
 517	  }
```
- 签名：static async start(context: Context, book: Book, chapterIndex: number): Promise<void>

-- touch，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:520（原文 519-524）：
```
 519	  /** 续写当前会话的结束时间与所在章节。 */
 520	  static touch(chapterIndex: number): void {
 521	    if (ReadRecordRepository.activeStartTime <= 0) { return; }
 522	    ReadRecordRepository.activeEndTime = Date.now();
 523	    ReadRecordRepository.activeChapterIndex = chapterIndex;
 524	  }
```
- 签名：static touch(chapterIndex: number): void

-- commit，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:532（原文 526-556）：
```
 526	  /**
 527	   * 结束当前会话并落库。
 528	   *
 529	   * 不足 minimumReadDurationMs 的会话直接丢弃（上游 MIN_READ_DURATION 语义），
 530	   * 避免快速翻页产生大量碎片记录。
 531	   */
 532	  static async commit(context: Context): Promise<void> {
 533	    const startTime = ReadRecordRepository.activeStartTime;
 534	    const endTime = ReadRecordRepository.activeEndTime;
 535	    const bookId = ReadRecordRepository.activeBookId;
 536	    const bookName = ReadRecordRepository.activeBookName;
 537	    const bookAuthor = ReadRecordRepository.activeBookAuthor;
 538	    const chapterIndex = ReadRecordRepository.activeChapterIndex;
 539	    if (startTime <= 0) { return; }
 540	    ReadRecordRepository.activeBookId = '';
 541	    ReadRecordRepository.activeBookName = '';
 542	    ReadRecordRepository.activeBookAuthor = '';
 543	    ReadRecordRepository.activeStartTime = 0;
 544	    ReadRecordRepository.activeEndTime = 0;
 545	    ReadRecordRepository.activeChapterIndex = 0;
 546	    if (endTime - startTime < ReadRecordRepository.minimumReadDurationMs) { return; }
 547	    await ReadRecordRepository.saveSession(context, {
 548	      deviceId: '',
 549	      bookName: bookName,
 550	      bookAuthor: bookAuthor,
 551	      bookUrl: bookId,
 552	      startTime: startTime,
 553	      endTime: endTime,
 554	      chapterIndex: chapterIndex
 555	    });
 556	  }
```
- 签名：static async commit(context: Context): Promise<void>

-- discardActive，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:559（原文 558-566）：
```
 558	  /** 丢弃当前会话，不落库（例如用户切走且时长不足）。 */
 559	  static discardActive(): void {
 560	    ReadRecordRepository.activeBookId = '';
 561	    ReadRecordRepository.activeBookName = '';
 562	    ReadRecordRepository.activeBookAuthor = '';
 563	    ReadRecordRepository.activeStartTime = 0;
 564	    ReadRecordRepository.activeEndTime = 0;
 565	    ReadRecordRepository.activeChapterIndex = 0;
 566	  }
```
- 签名：static discardActive(): void

-- saveSession，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:573（原文 568-607）：
```
 568	  /**
 569	   * 写入一条会话，并同步更新按日明细与书籍汇总。
 570	   *
 571	   * 去重口径与上游 saveReadSession 一致：同一本书 + 同一副本 + 相同起止时间视为同一条。
 572	   */
 573	  static async saveSession(context: Context, session: ReadRecordSession): Promise<boolean> {
 574	    if (!ReadRecordRepository.isEnabled()) { return false; }
 575	    // 单独为某本书关掉记录时只跳过这本书，其他书照常；对齐上游 saveReadSession 的判定。
 576	    if (await ReadRecordRepository.isBookReadRecordDisabled(context, session.bookUrl)) { return false; }
 577	    if (session.endTime <= session.startTime) { return false; }
 578	    const normalized: ReadRecordSession = {
 579	      deviceId: session.deviceId,
 580	      bookName: ReadRecordRepository.normalizeIdentity(session.bookName),
 581	      bookAuthor: ReadRecordRepository.normalizeIdentity(session.bookAuthor),
 582	      bookUrl: session.bookUrl,
 583	      startTime: session.startTime,
 584	      endTime: session.endTime,
 585	      chapterIndex: session.chapterIndex
 586	    };
 587	    const operation = ReadRecordRepository.saveQueue.then(async (): Promise<boolean> => {
 588	      const sessions = await ReadRecordRepository.loadSessions(context);
 589	      const exists = sessions.some((item: ReadRecordSession) =>
 590	        item.bookUrl === normalized.bookUrl && item.bookName === normalized.bookName &&
 591	        item.bookAuthor === normalized.bookAuthor && item.startTime === normalized.startTime &&
 592	        item.endTime === normalized.endTime);
 593	      if (exists) { return false; }
 594	      const store = await RdbStore.getStore(context);
 595	      await RdbSchema.ensure(store);
 596	      await store.executeSql(ReadRecordRepository.insertSession, [
 597	        normalized.deviceId, normalized.bookName, normalized.bookAuthor, normalized.bookUrl,
 598	        normalized.startTime, normalized.endTime, normalized.chapterIndex
 599	      ]);
 600	      sessions.push(normalized);
 601	      sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
 602	      await ReadRecordRepository.rebuildDetailsAndSummaries(context, sessions);
 603	      return true;
 604	    });
 605	    ReadRecordRepository.saveQueue = operation.then((): void => {}, (): void => {});
 606	    return operation;
 607	  }
```
- 签名：static async saveSession(context: Context, session: ReadRecordSession): Promise<boolean>

-- mergeContinuousSessions，锚点 entry/src/main/ets/data/ReadRecordRepository.ets:333（原文 330-346）：
```
 330	   * 合并相邻的同书会话，对应上游 mergeContinuousSessions。
 331	   * 只看相邻两条，间隔不超过 continuousSessionGapMs 就延长上一条的结束时间。
 332	   */
 333	  static mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[] {
 334	    const merged: ReadRecordSession[] = [];
 335	    for (const current of sessions) {
 336	      const last = merged.length > 0 ? merged[merged.length - 1] : undefined;
 337	      if (last !== undefined && current.bookName === last.bookName &&
 338	        current.bookAuthor === last.bookAuthor &&
 339	        (current.startTime - last.endTime) <= ReadRecordRepository.continuousSessionGapMs) {
 340	        merged[merged.length - 1] = ReadRecordRepository.cloneSession(last, current.endTime);
 341	      } else {
 342	        merged.push(ReadRecordRepository.cloneSession(current, current.endTime));
 343	      }
 344	    }
 345	    return merged;
 346	  }
```
- 签名：static mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[]
- 判据原文（entry/src/main/ets/data/ReadRecordRepository.ets:337-339）：last !== undefined && current.bookName === last.bookName && current.bookAuthor === last.bookAuthor && (current.startTime - last.endTime) <= ReadRecordRepository.continuousSessionGapMs

### 5.3 grep -rn 'autoSaveIntervalMs' entry/src/main/ets/ 全部结果
```
entry/src/main/ets/data/ReadRecordRepository.ets:95:  static readonly autoSaveIntervalMs: number = 120 * 1000;
entry/src/main/ets/pages/Index.ets:1024:      Date.now() - this.readerSessionLastSaveTime < ReadRecordRepository.autoSaveIntervalMs) { return; }
```
- 命中数：2

### 5.4 ReaderPage.ets 里 onReadSessionPulse 完整调用链（谁设定时器/间隔/回调做了什么 + Index.ets 对应方法）

-- 回调声明与定时器字段，锚点 entry/src/main/ets/pages/ReaderPage.ets:989-992：
```
 989	  onReadSessionStart: () => void = () => {};
 990	  onReadSessionPulse: () => void = () => {};
 991	  onReadSessionStop: () => void = () => {};
 992	  private readSessionTimer: number = -1;
```

-- 定时器设定，锚点 entry/src/main/ets/pages/ReaderPage.ets:1016-1017（aboutToAppear 内）：
```
1016	    this.onReadSessionStart();
1017	    this.readSessionTimer = setInterval(() => this.onReadSessionPulse(), 30000);
```
- 间隔原文：30000（毫秒）
- 定时器动作原文：() => this.onReadSessionPulse()

-- 定时器清理，锚点 entry/src/main/ets/pages/ReaderPage.ets:1081-1085：
```
1081	    if (this.readSessionTimer >= 0) {
1082	      clearInterval(this.readSessionTimer);
1083	      this.readSessionTimer = -1;
1084	    }
1085	    this.onReadSessionStop();
```

-- grep -rn 'onReadSessionPulse' entry/src/main/ets/：
```
entry/src/main/ets/pages/Index.ets:9236:            onReadSessionPulse: () => this.pulseReaderSession(),
entry/src/main/ets/pages/ReaderPage.ets:990:  onReadSessionPulse: () => void = () => {};
entry/src/main/ets/pages/ReaderPage.ets:1017:    this.readSessionTimer = setInterval(() => this.onReadSessionPulse(), 30000);
```

-- 回调注入点，锚点 entry/src/main/ets/pages/Index.ets:9235-9237：
```
9235	            onReadSessionStart: () => this.startReaderSession(),
9236	            onReadSessionPulse: () => this.pulseReaderSession(),
9237	            onReadSessionStop: () => this.stopReaderSession(),
```

-- Index.ets 对应方法 startReaderSession，锚点 entry/src/main/ets/pages/Index.ets:1010-1016：
```
1010	  private async startReaderSession(): Promise<void> {
1011	    const context = this.getUIContext().getHostContext();
1012	    if (context === undefined || this.selectedBook.id.length === 0) { return; }
1013	    await ReadRecordRepository.start(context, this.selectedBook, this.selectedBook.chapterIndex ?? 0);
1014	    this.readerSessionPaused = false;
1015	    this.readerSessionLastSaveTime = Date.now();
1016	  }
```

-- Index.ets 对应方法 pulseReaderSession，锚点 entry/src/main/ets/pages/Index.ets:1018-1030：
```
1018	  private async pulseReaderSession(): Promise<void> {
1019	    if (this.readerSessionPaused) { return; }
1020	    const chapterIndex = this.selectedBook.chapterIndex ?? 0;
1021	    ReadRecordRepository.touch(chapterIndex);
1022	    const context = this.getUIContext().getHostContext();
1023	    if (context === undefined ||
1024	      Date.now() - this.readerSessionLastSaveTime < ReadRecordRepository.autoSaveIntervalMs) { return; }
1025	    // 自动保存后立即开始下一段会话，避免计时空窗。
1026	    await ReadRecordRepository.commit(context);
1027	    await ReadRecordRepository.start(context, this.selectedBook, chapterIndex);
1028	    this.readerSessionLastSaveTime = Date.now();
1029	    await this.reloadReadRecordData(context);
1030	  }
```

-- Index.ets 对应方法 stopReaderSession，锚点 entry/src/main/ets/pages/Index.ets:1032-1040：
```
1032	  private async stopReaderSession(): Promise<void> {
1033	    this.readerSessionPaused = true;
1034	    ReadRecordRepository.touch(this.selectedBook.chapterIndex ?? 0);
1035	    const context = this.getUIContext().getHostContext();
1036	    if (context === undefined) { return; }
1037	    await ReadRecordRepository.commit(context);
1038	    await this.reloadReadRecordData(context);
1039	    await this.pushBookProgress(this.selectedBook, context);
1040	  }
```

-- readerSessionLastSaveTime 字段声明，锚点 entry/src/main/ets/pages/Index.ets:765：
```
 765	  private readerSessionLastSaveTime: number = 0;
```

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节汇总采集时使用的全部只读命令，见下方“命令记录”。）

# 第3项：saveReadSession 完整语义 — 原文材料

采集方式：ops_bash（Bash）；所有行号来自 `nl -ba` / `grep -n`。材料均为逐字原文，未改写。

- 上游前缀：`/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/`
- 本地前缀：`/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/`
- 上游仓库文件：`data/repository/ReadRecordRepository.kt`（49935 字节）
- 本地仓库文件：`ReadRecordRepository.ets`（64412 字节）

---

## 1) saveReadSession() 完整函数体原文

锚点：`data/repository/ReadRecordRepository.kt:359` 至 `:418`。
命令：`cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ && nl -ba data/repository/ReadRecordRepository.kt | sed -n '359,432p'`

```
   359	    suspend fun saveReadSession(newSession: ReadRecordSession) {
   360	        if (!readRecordEnabled.first()) return
   361	        if (newSession.endTime <= newSession.startTime) return
   362	        // 单独为某本书关掉记录时，只跳过这本书的写入，其他书照常。
   363	        if (newSession.bookUrl.isNotBlank() &&
   364	            withContext(Dispatchers.IO) {
   365	                database.bookDao.getBook(newSession.bookUrl)?.disableReadRecord == true
   366	            }
   367	        ) return
   368	        val normalizedSession = newSession.copy(
   369	            bookName = ReadRecordIdentity.bookName(newSession.bookName),
   370	            bookAuthor = ReadRecordIdentity.author(newSession.bookAuthor),
   371	        )
   372	        database.withTransaction {
   373	            // 旧版记录可能没有作者；打开同一本有作者的书后，将未知作者记录并入当前记录，
   374	            // 避免第一次阅读时重新创建一条独立的阅读统计。
   375	            // 用户曾明确选择「保留独立记录」时尊重该决定，不自动合并。
   376	            if (normalizedSession.bookAuthor.isNotBlank() &&
   377	                !hasKeepAliasDecision(normalizedSession.bookName, normalizedSession.bookAuthor)
   378	            ) {
   379	                val unknownAuthorRecord = dao.getReadRecord(
   380	                    normalizedSession.deviceId,
   381	                    normalizedSession.bookName,
   382	                    ""
   383	                )
   384	                if (unknownAuthorRecord != null) {
   385	                    mergeSingleReadRecordInto(
   386	                        targetRecord = ReadRecord(
   387	                            deviceId = normalizedSession.deviceId,
   388	                            bookName = normalizedSession.bookName,
   389	                            bookAuthor = normalizedSession.bookAuthor
   390	                        ),
   391	                        sourceRecord = unknownAuthorRecord
   392	                    )
   393	                }
   394	            }
   395	            val existingSession = dao.getSession(
   396	                normalizedSession.deviceId,
   397	                normalizedSession.bookName,
   398	                normalizedSession.bookAuthor,
   399	                normalizedSession.bookUrl,
   400	                normalizedSession.startTime,
   401	                normalizedSession.endTime,
   402	                normalizedSession.words
   403	            )
   404	            if (existingSession != null) return@withTransaction
   405	
   406	            val segmentDuration = normalizedSession.endTime - normalizedSession.startTime
   407	            dao.insertSession(normalizedSession)
   408	            normalizedSession.durationByDate().forEach { (date, duration) ->
   409	                updateReadRecordDetail(
   410	                    normalizedSession,
   411	                    duration,
   412	                    if (date == normalizedSession.startTime.toDateString()) normalizedSession.words else 0L,
   413	                    date,
   414	                )
   415	            }
   416	            updateReadRecord(normalizedSession, segmentDuration)
   417	        }
   418	    }
```

函数体内的提前 return 共 4 处，逐字锚点：
- `data/repository/ReadRecordRepository.kt:360` — `if (!readRecordEnabled.first()) return`
- `data/repository/ReadRecordRepository.kt:361` — `if (newSession.endTime <= newSession.startTime) return`
- `data/repository/ReadRecordRepository.kt:363-367` — `if (newSession.bookUrl.isNotBlank() && withContext(Dispatchers.IO) { database.bookDao.getBook(newSession.bookUrl)?.disableReadRecord == true }) return`
- `data/repository/ReadRecordRepository.kt:404` — `if (existingSession != null) return@withTransaction`

---

## 2) 逐门证据

### 2.1 readRecordEnabled 为假处理

`data/repository/ReadRecordRepository.kt:360`
```
   360	        if (!readRecordEnabled.first()) return
```

`data/repository/ReadRecordRepository.kt:78-79`（定义，字段类型 `Flow<Boolean>`）
```
    78	    val readRecordEnabled: Flow<Boolean> =
    79	        localPreferencesRepository.getPreference(LocalPreferencesKeys.ENABLE_READ_RECORD, true)
```

`data/repository/ReadRecordRepository.kt:85`
```
    85	        localPreferencesRepository.updatePreference(LocalPreferencesKeys.ENABLE_READ_RECORD, enabled)
```

`data/local/preferences/LocalPreferences.kt:53-54`（偏好键字段名与类型）
```
    53	    // ENABLE_READ_RECORD也许需要换个地方存，但先放这
    54	    val ENABLE_READ_RECORD = booleanPreferencesKey("enableReadRecord")
```

命令：`cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'ENABLE_READ_RECORD' --include='*.kt' .`
命中数：5。命中行：
```
./app/src/main/java/io/legado/app/data/entities/Book.kt:120:    // 单独为本书关闭阅读记录：为 true 时只有这本书不写入阅读会话（全局开关见 LocalPreferences.ENABLE_READ_RECORD）
./app/src/main/java/io/legado/app/data/local/preferences/LocalPreferences.kt:53:    // ENABLE_READ_RECORD也许需要换个地方存，但先放这
./app/src/main/java/io/legado/app/data/local/preferences/LocalPreferences.kt:54:    val ENABLE_READ_RECORD = booleanPreferencesKey("enableReadRecord")
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:79:        localPreferencesRepository.getPreference(LocalPreferencesKeys.ENABLE_READ_RECORD, true)
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:85:        localPreferencesRepository.updatePreference(LocalPreferencesKeys.ENABLE_READ_RECORD, enabled)
```

### 2.2 endTime<=startTime 处理

`data/repository/ReadRecordRepository.kt:361`
```
   361	        if (newSession.endTime <= newSession.startTime) return
```

`data/repository/ReadRecordRepository.kt:46`（durationByDate 内同类判断）
```
    46	        if (endTime <= startTime) return emptyMap()
```

### 2.3 disableReadRecord 判定条件 + 在哪张表

`data/repository/ReadRecordRepository.kt:362-367`（判定条件原文）
```
   362	        // 单独为某本书关掉记录时，只跳过这本书的写入，其他书照常。
   363	        if (newSession.bookUrl.isNotBlank() &&
   364	            withContext(Dispatchers.IO) {
   365	                database.bookDao.getBook(newSession.bookUrl)?.disableReadRecord == true
   366	            }
   367	        ) return
```

字段所在表原文：
- `data/entities/Book.kt:120-122`（实体字段名 `disableReadRecord`，类型 `Boolean`，`@ColumnInfo(defaultValue = "0")`）
```
   120	    // 单独为本书关闭阅读记录：为 true 时只有这本书不写入阅读会话（全局开关见 LocalPreferences.ENABLE_READ_RECORD）
   121	    @ColumnInfo(defaultValue = "0")
   122	    var disableReadRecord: Boolean = false,
```
- `data/AppDatabase.kt:279-280`（迁移注释指向 `books` 表）
```
   279	        // books 新增 disableReadRecord 列：单独为本书关闭阅读记录，默认 0 = 照常记录
   280	        AutoMigration(from = 131, to = 132),
```
- `data/dao/BookDao.kt:39`（SQL 原文，表 `books`）
```
    39	    @Query("UPDATE books SET disableReadRecord = :disabled WHERE bookUrl = :bookUrl")
```

命令：`cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ && grep -rn 'disableReadRecord' --include='*.kt' .`
命中数：14。命中行：
```
./data/AppDatabase.kt:279:        // books 新增 disableReadRecord 列：单独为本书关闭阅读记录，默认 0 = 照常记录
./data/dao/BookDao.kt:39:    @Query("UPDATE books SET disableReadRecord = :disabled WHERE bookUrl = :bookUrl")
./data/entities/Book.kt:122:    var disableReadRecord: Boolean = false,
./data/entities/Book.kt:429:        newBook.disableReadRecord = disableReadRecord
./data/repository/ReadRecordRepository.kt:365:                database.bookDao.getBook(newSession.bookUrl)?.disableReadRecord == true
./domain/usecase/BookMigration.kt:66:    target.disableReadRecord = disableReadRecord
./model/ReadBook.kt:288:            it.disableReadRecord = disabled
./ui/book/info/BookInfoContract.kt:96:    val disableReadRecord: Boolean,
./ui/book/info/BookInfoScreen.kt:1066:                isSelected = book.disableReadRecord,
./ui/book/info/BookInfoViewModel.kt:674:        val disabled = !book.disableReadRecord
./ui/book/info/BookInfoViewModel.kt:679:                ReadBook.setReadRecordDisabled(updated.bookUrl, updated.disableReadRecord)
./ui/book/info/BookInfoViewModel.kt:681:                    ?.disableReadRecord = updated.disableReadRecord
./ui/book/info/BookInfoViewModel.kt:683:                    it.disableReadRecord = updated.disableReadRecord
./ui/book/info/BookInfoViewModel.kt:2105:            disableReadRecord = disableReadRecord,
```

### 2.4 getSession 用哪几个字段做身份 + SQL 原文

调用处 `data/repository/ReadRecordRepository.kt:395-404`（7 个字段：deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words）
```
   395	            val existingSession = dao.getSession(
   396	                normalizedSession.deviceId,
   397	                normalizedSession.bookName,
   398	                normalizedSession.bookAuthor,
   399	                normalizedSession.bookUrl,
   400	                normalizedSession.startTime,
   401	                normalizedSession.endTime,
   402	                normalizedSession.words
   403	            )
   404	            if (existingSession != null) return@withTransaction
```

DAO SQL 原文 `data/dao/ReadRecordDao.kt:296-317`
```
   296	    @Query(
   297	        """
   298	        SELECT * FROM readRecordSession
   299	        WHERE deviceId = :deviceId
   300	        AND bookName = :bookName
   301	        AND bookAuthor = :bookAuthor
   302	        AND bookUrl = :bookUrl
   303	        AND startTime = :startTime
   304	        AND endTime = :endTime
   305	        AND words = :words
   306	        LIMIT 1
   307	        """
   308	    )
   309	    suspend fun getSession(
   310	        deviceId: String,
   311	        bookName: String,
   312	        bookAuthor: String,
   313	        bookUrl: String,
   314	        startTime: Long,
   315	        endTime: Long,
   316	        words: Long
   317	    ): ReadRecordSession?
```

`ReadRecordSession` 字段与类型原文 `data/entities/readRecord/ReadRecordSession.kt:9-38`（session 表 `readRecordSession`）
```
     9	@Entity(tableName = "readRecordSession")
    10	data class ReadRecordSession(
    11	    @PrimaryKey(autoGenerate = true)
    12	    val id: Long = 0,
    13	
    14	    val deviceId: String = "",
    15	    val bookName: String = "",
    16	    @ColumnInfo(defaultValue = "")
    17	    val bookAuthor: String = "",
    18	
    19	    /**
    20	     * 会话所属的书籍副本。
    21	     *
    22	     * 书架允许书名作者相同的作品共存，而 [readRecord] 汇总表以 (书名, 作者) 为主键，
    23	     * 因此同一份汇总记录下可能挂着多个副本。必须按副本记账，才能让「每个副本各自计时」，
    24	     * 避免出现后加入的副本直接继承、叠加已有作品时长的情况。
    25	     *
    26	     * 空串表示「未归属」，只会是本次迁移之前写入的历史会话；它们按作品维度参与统计，
    27	     * 保证旧时长不丢失，但不计入任何单个副本。
    28	     */
    29	    @ColumnInfo(defaultValue = "")
    30	    val bookUrl: String = "",
    31	
    32	    // 一次阅读的开始/结束
    33	    val startTime: Long = 0,
    34	    val endTime: Long = 0,
    35	
    36	    // 本次阅读时所在的章节序号（durChapterIndex），用于时间线定位章节标题；不是字数
    37	    val words: Long = 0
    38	) {
```

`stableFingerprint` 原文 `data/entities/readRecord/ReadRecordSession.kt:39-42`
```
    39	    /** 跨设备稳定身份，不依赖 Room 自动生成的数据库行 ID。 */
    40	    val stableFingerprint: String
    41	        get() = listOf(deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words)
    42	            .joinToString("\u0001")
```

### 2.5 hasKeepAliasDecision 读什么偏好键 / 编码格式 / 触发条件

完整函数体 `data/repository/ReadRecordRepository.kt:420-429`
```
   420	    /** 用户是否曾为当前书籍明确选择「保留独立记录」。 */
   421	    private suspend fun hasKeepAliasDecision(bookName: String, bookAuthor: String): Boolean {
   422	        val key = ReadRecordIdentity.key(bookName, bookAuthor)
   423	        return localPreferencesRepository
   424	            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
   425	            .first()
   426	            .split('\n')
   427	            .mapNotNull { ReadRecordAliasDecision.decode(it, key) }
   428	            .firstOrNull() == ReadRecordAliasAction.KEEP
   429	    }
```

- 偏好键：`data/local/preferences/LocalPreferences.kt:59`
```
    59	    val READ_RECORD_ALIAS_DECISIONS = stringPreferencesKey("readRecordAliasDecisions")
```
- 编码格式：`data/entities/readRecord/ReadRecordAliasDecision.kt:4`（枚举值 `MERGE, KEEP`）、`:8`（分隔符 `\u0001`）、`:15-16`（`encode`）、`:19-26`（`decode`），原文见第 5 节。
- 触发条件：`data/repository/ReadRecordRepository.kt:376-377`
```
   376	            if (normalizedSession.bookAuthor.isNotBlank() &&
   377	                !hasKeepAliasDecision(normalizedSession.bookName, normalizedSession.bookAuthor)
```

命令：`cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'READ_RECORD_ALIAS_DECISIONS' --include='*.kt' .`
命中数：6。命中行：
```
./app/src/main/java/io/legado/app/data/local/preferences/LocalPreferences.kt:59:    val READ_RECORD_ALIAS_DECISIONS = stringPreferencesKey("readRecordAliasDecisions")
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:424:            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./app/src/main/java/io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:36:            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./app/src/main/java/io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:68:                    .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./app/src/main/java/io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:72:                    LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
./app/src/main/java/io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:90:                LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
```
（该命令实际列出 6 行；其中 `ReadRecordRepository.kt:424` 位于本节引用。）

### 2.6 mergeSingleReadRecordInto 做了什么（完整函数体）

函数签名与函数体（表达式体）`data/repository/ReadRecordRepository.kt:709-710`
```
   709	    private suspend fun mergeSingleReadRecordInto(targetRecord: ReadRecord, sourceRecord: ReadRecord) =
   710	        mergeIndependentReadRecords(targetRecord, listOf(sourceRecord))
```

被调函数完整函数体 `data/repository/ReadRecordRepository.kt:712-746`
```
   712	    private suspend fun mergeIndependentReadRecords(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean {
   713	        val resolvedTarget = if (targetRecord.deviceId.isBlank()) {
   714	            dao.getReadRecordsByName(targetRecord.bookName, targetRecord.bookAuthor).maxByOrNull { it.lastRead }
   715	        } else {
   716	            dao.getReadRecord(targetRecord.deviceId, targetRecord.bookName, targetRecord.bookAuthor)
   717	        }
   718	        val targetDeviceId = resolvedTarget?.deviceId ?: targetRecord.deviceId.ifBlank { sourceRecords.firstOrNull()?.deviceId ?: return false }
   719	        val target = resolvedTarget ?: targetRecord.copy(deviceId = targetDeviceId, readTime = 0L)
   720	        val sources = sourceRecords.mapNotNull { source ->
   721	            dao.getReadRecord(source.deviceId, source.bookName, source.bookAuthor)
   722	        }.distinctBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
   723	            .filterNot { it.deviceId == targetDeviceId && it.bookName == target.bookName && it.bookAuthor == target.bookAuthor }
   724	        if (sources.isEmpty()) return false
   725	
   726	        val targetSessions = dao.getSessionsByBook(targetDeviceId, target.bookName, target.bookAuthor)
   727	        val targetDetails = dao.getDetailsByBook(targetDeviceId, target.bookName, target.bookAuthor)
   728	        val sourceSessions = sources.associateWith { dao.getSessionsByBook(it.deviceId, it.bookName, it.bookAuthor) }
   729	        val sourceDetails = sources.associateWith { dao.getDetailsByBook(it.deviceId, it.bookName, it.bookAuthor) }
   730	        val targetLegacy = ReadRecordTimeTotals.legacy(target.readTime, targetSessions.sumOf { it.endTime - it.startTime })
   731	        val sourceLegacy = sources.sumOf { source ->
   732	            ReadRecordTimeTotals.legacy(source.readTime, sourceSessions.getValue(source).sumOf { it.endTime - it.startTime })
   733	        }
   734	
   735	        rebuildMergedDetails(target, targetDetails, targetSessions, sourceDetails, sourceSessions)
   736	        sources.forEach { source ->
   737	            sourceSessions.getValue(source).forEach { session ->
   738	                dao.updateSession(session.copy(deviceId = targetDeviceId, bookName = target.bookName, bookAuthor = target.bookAuthor))
   739	            }
   740	            dao.deleteReadRecord(source)
   741	        }
   742	        dao.deleteDuplicateSessionsByBook(targetDeviceId, target.bookName, target.bookAuthor)
   743	        dao.insert(target.copy(lastRead = maxOf(target.lastRead, sources.maxOf { it.lastRead })))
   744	        updateReadRecordTotal(targetDeviceId, target.bookName, target.bookAuthor, targetLegacy + sourceLegacy)
   745	        return true
   746	    }
```

`getReadRecord` SQL 原文 `data/dao/ReadRecordDao.kt:86-87`
```
    86	    @Query("SELECT * FROM readRecord WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")
    87	    suspend fun getReadRecord(deviceId: String, bookName: String, bookAuthor: String): ReadRecord?
```

---

## 3) durationByDate() 与 boundsOnDate() 完整函数体；跨午夜 words 判据原文

`data/repository/ReadRecordRepository.kt:44-58`（单会话 durationByDate）
```
    44	    /** 将跨自然日的阅读会话按本地时区午夜拆分，时间线仍保留原始整段会话。 */
    45	    private fun ReadRecordSession.durationByDate(): Map<String, Long> {
    46	        if (endTime <= startTime) return emptyMap()
    47	        val zone = ZoneId.systemDefault()
    48	        var cursor = startTime
    49	        val result = linkedMapOf<String, Long>()
    50	        while (cursor < endTime) {
    51	            val date = java.time.Instant.ofEpochMilli(cursor).atZone(zone).toLocalDate()
    52	            val nextMidnight = date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    53	            val segmentEnd = minOf(endTime, nextMidnight)
    54	            result[date.toString()] = (result[date.toString()] ?: 0L) + (segmentEnd - cursor)
    55	            cursor = segmentEnd
    56	        }
    57	        return result
    58	    }
```

`data/repository/ReadRecordRepository.kt:60-63`（列表 durationByDate）
```
    60	    private fun List<ReadRecordSession>.durationByDate(): Map<String, Long> =
    61	        flatMap { session -> session.durationByDate().entries }
    62	            .groupingBy { it.key }
    63	            .fold(0L) { total, entry -> total + entry.value }
```

`data/repository/ReadRecordRepository.kt:69-76`（boundsOnDate）
```
    69	    private fun ReadRecordSession.boundsOnDate(date: String): Pair<Long, Long>? {
    70	        val zone = ZoneId.systemDefault()
    71	        val dayStart = LocalDate.parse(date).atStartOfDay(zone).toInstant().toEpochMilli()
    72	        val dayEnd = LocalDate.parse(date).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    73	        val segmentStart = maxOf(startTime, dayStart)
    74	        val segmentEnd = minOf(endTime, dayEnd)
    75	        return if (segmentStart < segmentEnd) segmentStart to segmentEnd else null
    76	    }
```

跨午夜时 words 记在哪天的判据原文：
- `data/repository/ReadRecordRepository.kt:412`（saveReadSession 内传给 updateReadRecordDetail 的 wordsDelta）
```
   412	                    if (date == normalizedSession.startTime.toDateString()) normalizedSession.words else 0L,
```
- `data/repository/ReadRecordRepository.kt:65-67`（wordsByStartDate）
```
    65	    private fun List<ReadRecordSession>.wordsByStartDate(): Map<String, Long> =
    66	        groupBy { it.startTime.toDateString() }
    67	            .mapValues { (_, sessions) -> sessions.sumOf { it.words } }
```
- `data/repository/ReadRecordRepository.kt:779`
```
   779	            val sessionWords = sessions.filter { it.startTime.toDateString() == date }.sumOf { it.words }
```
- `data/repository/ReadRecordRepository.kt:843`
```
   843	            val sessions = newSessions.filter { it.startTime.toDateString() == date }
```

命令：`cd /n/HarmonyProjects/legado-with-MD3 && grep -n 'startTime.toDateString() == date' app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt`
命中数：2。命中行：
```
779:            val sessionWords = sessions.filter { it.startTime.toDateString() == date }.sumOf { it.words }
843:            val sessions = newSessions.filter { it.startTime.toDateString() == date }
```

`toDateString` 定义 `data/repository/ReadRecordRepository.kt:41-42`
```
    41	    private fun Long.toDateString(): String =
    42	        Instant.fromEpochMilliseconds(this).toLocalDateTime(TimeZone.currentSystemDefault()).date.toString()
```

---

## 4) updateReadRecordDetail 与 updateReadRecord 完整函数体；时间/时长聚合原文

`data/repository/ReadRecordRepository.kt:431-452`（updateReadRecord）
```
   431	    private suspend fun updateReadRecord(session: ReadRecordSession, durationDelta: Long) {
   432	        if (durationDelta <= 0) return
   433	        val existingRecord = dao.getReadRecord(session.deviceId, session.bookName, session.bookAuthor)
   434	        if (existingRecord != null) {
   435	            dao.update(
   436	                existingRecord.copy(
   437	                    readTime = existingRecord.readTime + durationDelta,
   438	                    lastRead = session.endTime
   439	                )
   440	            )
   441	        } else {
   442	            dao.insert(
   443	                ReadRecord(
   444	                    deviceId = session.deviceId,
   445	                    bookName = session.bookName,
   446	                    bookAuthor = session.bookAuthor,
   447	                    readTime = durationDelta,
   448	                    lastRead = session.endTime
   449	                )
   450	            )
   451	        }
   452	    }
```

`data/repository/ReadRecordRepository.kt:454-488`（updateReadRecordDetail）
```
   454	    private suspend fun updateReadRecordDetail(
   455	        session: ReadRecordSession,
   456	        durationDelta: Long,
   457	        wordsDelta: Long,
   458	        dateString: String
   459	    ) {
   460	        if (durationDelta <= 0 && wordsDelta <= 0) return
   461	        val (segmentStart, segmentEnd) = session.boundsOnDate(dateString) ?: return
   462	        val existingDetail = dao.getDetail(
   463	            session.deviceId,
   464	            session.bookName,
   465	            session.bookAuthor,
   466	            dateString
   467	        )
   468	        if (existingDetail != null) {
   469	            existingDetail.readTime += durationDelta
   470	            existingDetail.readWords += wordsDelta
   471	            existingDetail.firstReadTime = minPositive(existingDetail.firstReadTime, segmentStart)
   472	            existingDetail.lastReadTime = max(existingDetail.lastReadTime, segmentEnd)
   473	            dao.insertDetail(existingDetail)
   474	        } else {
   475	            dao.insertDetail(
   476	                ReadRecordDetail(
   477	                    deviceId = session.deviceId,
   478	                    bookName = session.bookName,
   479	                    bookAuthor = session.bookAuthor,
   480	                    date = dateString,
   481	                    readTime = durationDelta,
   482	                    readWords = wordsDelta,
   483	                    firstReadTime = segmentStart,
   484	                    lastReadTime = segmentEnd
   485	                )
   486	            )
   487	        }
   488	    }
```

逐字取值原文：
- 明细 `firstReadTime`：`data/repository/ReadRecordRepository.kt:471` — `existingDetail.firstReadTime = minPositive(existingDetail.firstReadTime, segmentStart)`（用 `minPositive`）。
- 明细 `lastReadTime`：`data/repository/ReadRecordRepository.kt:472` — `existingDetail.lastReadTime = max(existingDetail.lastReadTime, segmentEnd)`（用 `max`）。
- 明细 `readTime`：`data/repository/ReadRecordRepository.kt:469` — `existingDetail.readTime += durationDelta`（`+=`）。
- 汇总 `readTime`：`data/repository/ReadRecordRepository.kt:437` — `readTime = existingRecord.readTime + durationDelta`（`+`）。
- 汇总 `lastRead`：`data/repository/ReadRecordRepository.kt:438` — `lastRead = session.endTime`（覆盖赋值）。

`minPositive` 定义 `data/repository/ReadRecordRepository.kt:637-641`
```
   637	    private fun minPositive(left: Long, right: Long): Long = when {
   638	        left <= 0L -> right
   639	        right <= 0L -> left
   640	        else -> min(left, right)
   641	    }
```

命令：`cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'minPositive' --include='*.kt' .`
命中数：6。命中行：
```
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:471:            existingDetail.firstReadTime = minPositive(existingDetail.firstReadTime, segmentStart)
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:637:    private fun minPositive(left: Long, right: Long): Long = when {
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:896:                        firstReadTime = minPositive(existing.firstReadTime, detail.firstReadTime),
./app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:979:                    firstReadTime = minPositive(
./app/src/main/java/io/legado/app/help/storage/Restore.kt:462:                firstReadTime = minPositive(existing.firstReadTime, localDetail.firstReadTime),
./app/src/main/java/io/legado/app/help/storage/Restore.kt:513:    private fun minPositive(left: Long, right: Long): Long {
```

---

## 5) ReadRecordIdentity 完整定义；ReadRecordAliasDecision 编码格式

### 5.1 ReadRecordIdentity（bookName / author / key / normalize 四成员）

`data/entities/readRecord/ReadRecordIdentity.kt:1-24`（全文）
```
     1	package io.legado.app.data.entities.readRecord
     2	
     3	/**
     4	 * 规范化身份工具。
     5	 *
     6	 * 阅读记录的聚合与恢复、加入书架的重复检测都依赖它：同一本书在不同书源下可能带
     7	 * 非零宽空格、全半角或首尾空白差异，聚合/查重前必须先把键收敛到同一种写法。
     8	 */
     9	object ReadRecordIdentity {
    10	    /** 规范化书名：折叠连续空白并去除首尾空白。 */
    11	    fun bookName(value: String): String = normalize(value)
    12	
    13	    /** 空字符串表示确实未知作者，非空字符串表示真实作者。 */
    14	    fun author(value: String): String = normalize(value)
    15	
    16	    /** 生成跨恢复、合并流程复用的稳定身份键。 */
    17	    fun key(bookName: String, author: String): String =
    18	        "${bookName(bookName)}\u0000${author(author)}"
    19	
    20	    private fun normalize(value: String): String =
    21	        value.replace(WHITESPACE, " ").trim()
    22	
    23	    private val WHITESPACE = Regex("[\\p{Z}\\s]+")
    24	}
```

### 5.2 ReadRecordAliasDecision 编码格式（分隔符 / 值种类 / 解码失败返回）

`data/entities/readRecord/ReadRecordAliasDecision.kt:1-33`（全文）
```
     1	package io.legado.app.data.entities.readRecord
     2	
     3	/** 未知作者记录的归属处理方式。 */
     4	enum class ReadRecordAliasAction { MERGE, KEEP }
     5	
     6	/** 负责作者归属决定的规范化、编码、解析和撤销。 */
     7	object ReadRecordAliasDecision {
     8	    private const val SEPARATOR = "\u0001"
     9	
    10	    /** 生成用于持久化用户选择的规范化书名/作者键。 */
    11	    fun key(bookName: String, author: String): String =
    12	        ReadRecordIdentity.key(bookName, author)
    13	
    14	    /** 将一个归属决定编码为单行文本，格式为 key、分隔符和 merge/keep。 */
    15	    fun encode(key: String, action: ReadRecordAliasAction): String =
    16	        "$key$SEPARATOR${action.name.lowercase()}"
    17	
    18	    /** 解析指定键的决定；键不匹配或内容非法时返回 null。 */
    19	    fun decode(line: String, key: String): ReadRecordAliasAction? {
    20	        if (!line.startsWith("$key$SEPARATOR")) return null
    21	        return when (line.substringAfter(SEPARATOR)) {
    22	            "merge" -> ReadRecordAliasAction.MERGE
    23	            "keep" -> ReadRecordAliasAction.KEEP
    24	            else -> null
    25	        }
    26	    }
    27	
    28	    /** 从多行持久化内容中删除指定键的旧决定。 */
    29	    fun removeForKey(lines: String, key: String): String = lines
    30	        .lineSequence()
    31	        .filter { it.isNotBlank() && !it.startsWith("$key$SEPARATOR") }
    32	        .joinToString("\n")
    33	}
```

逐字取值：
- 分隔符：`data/entities/readRecord/ReadRecordAliasDecision.kt:8` — `private const val SEPARATOR = "\u0001"`。
- 值种类：`data/entities/readRecord/ReadRecordAliasDecision.kt:4` — `enum class ReadRecordAliasAction { MERGE, KEEP }`；编码小写形式 `:22-23` — `"merge" -> ...` / `"keep" -> ...`。
- 解码失败返回：`data/entities/readRecord/ReadRecordAliasDecision.kt:20` — `if (!line.startsWith("$key$SEPARATOR")) return null`；`:24` — `else -> null`。

---

## 6) 本地对照：ReadRecordRepository.ets

锚点文件：`/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets`

### 6.1 saveSession 完整函数体（签名在 :573）

命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ && nl -ba ReadRecordRepository.ets | sed -n '573,617p'`

`ReadRecordRepository.ets:573-607`
```
   573	  static async saveSession(context: Context, session: ReadRecordSession): Promise<boolean> {
   574	    if (!ReadRecordRepository.isEnabled()) { return false; }
   575	    // 单独为某本书关掉记录时只跳过这本书，其他书照常；对齐上游 saveReadSession 的判定。
   576	    if (await ReadRecordRepository.isBookReadRecordDisabled(context, session.bookUrl)) { return false; }
   577	    if (session.endTime <= session.startTime) { return false; }
   578	    const normalized: ReadRecordSession = {
   579	      deviceId: session.deviceId,
   580	      bookName: ReadRecordRepository.normalizeIdentity(session.bookName),
   581	      bookAuthor: ReadRecordRepository.normalizeIdentity(session.bookAuthor),
   582	      bookUrl: session.bookUrl,
   583	      startTime: session.startTime,
   584	      endTime: session.endTime,
   585	      chapterIndex: session.chapterIndex
   586	    };
   587	    const operation = ReadRecordRepository.saveQueue.then(async (): Promise<boolean> => {
   588	      const sessions = await ReadRecordRepository.loadSessions(context);
   589	      const exists = sessions.some((item: ReadRecordSession) =>
   590	        item.bookUrl === normalized.bookUrl && item.bookName === normalized.bookName &&
   591	        item.bookAuthor === normalized.bookAuthor && item.startTime === normalized.startTime &&
   592	        item.endTime === normalized.endTime);
   593	      if (exists) { return false; }
   594	      const store = await RdbStore.getStore(context);
   595	      await RdbSchema.ensure(store);
   596	      await store.executeSql(ReadRecordRepository.insertSession, [
   597	        normalized.deviceId, normalized.bookName, normalized.bookAuthor, normalized.bookUrl,
   598	        normalized.startTime, normalized.endTime, normalized.chapterIndex
   599	      ]);
   600	      sessions.push(normalized);
   601	      sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
   602	      await ReadRecordRepository.rebuildDetailsAndSummaries(context, sessions);
   603	      return true;
   604	    });
   605	    ReadRecordRepository.saveQueue = operation.then((): void => {}, (): void => {});
   606	    return operation;
   607	  }
```

辅助函数原文：
- `ReadRecordRepository.ets:115-119`（isEnabled）
```
   115	  private static enabledCache: boolean = true;
   116	
   117	  static isEnabled(): boolean {
   118	    return ReadRecordRepository.enabledCache;
   119	  }
```
- `ReadRecordRepository.ets:468-490`（isBookReadRecordDisabled）
```
   468	  static async isBookReadRecordDisabled(context: Context, bookUrl: string): Promise<boolean> {
   469	    if (bookUrl.length === 0) { return false; }
   470	    try {
   471	      const store = await RdbStore.getStore(context);
   472	      await RdbSchema.ensure(store);
   473	      const resultSet = await store.querySql(ReadRecordRepository.selectDisableReadRecord, [bookUrl]);
   474	      try {
   475	        const urlIndex = RdbCodec.column(resultSet, 'bookUrl');
   476	        const disabledIndex = RdbCodec.column(resultSet, 'disableReadRecord');
   477	        while (resultSet.goToNextRow()) {
   478	          if (!RdbCodec.boolean(resultSet, disabledIndex, false)) { continue; }
   479	          const path = RdbCodec.text(resultSet, urlIndex);
   480	          // 会话的 bookUrl 是 Book.id（文件名去扩展名），books 列存完整路径，
   481	          // 两边按同一套派生规则比对，避免前缀同名书误命中。
   482	          if (path === bookUrl || ReadRecordRepository.idFromBookUrl(path) === bookUrl) { return true; }
   483	        }
   484	        return false;
   485	      } finally {
   486	        resultSet.close();
   487	      }
   488	    } catch (_) {
   489	      return false;
   490	    }
```
- `ReadRecordRepository.ets:89-90`（selectDisableReadRecord SQL 原文）
```
    89	    'SELECT `bookUrl`, `disableReadRecord` FROM `books` ' +
    90	    'WHERE `bookUrl` = ? OR `disableReadRecord` = 1';
```
- `ReadRecordRepository.ets:778-780`（normalizeIdentity）
```
   778	  static normalizeIdentity(value: string): string {
   779	    return (value ?? '').replace(/[\u0020\u00A0\u1680\u2000-\u200A\u202F\u205F\u3000\t\r\n]+/g, ' ').trim();
   780	  }
```

### 6.2 逐门对照（有 / 没有 / 本地零命中）

命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ && for t in readRecordEnabled disableReadRecord hasKeepAliasDecision mergeSingleReadRecordInto getSession ReadRecordIdentity ReadRecordAliasDecision normalize; do echo -n "$t: "; grep -c "$t" ReadRecordRepository.ets; done`

输出（grep 命中数）：
```
readRecordEnabled: 1
disableReadRecord: 3
hasKeepAliasDecision: 0
mergeSingleReadRecordInto: 0
getSession: 1
ReadRecordIdentity: 1
ReadRecordAliasDecision: 1
normalize: 27
```

命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ && grep -nE 'readRecordEnabled|disableReadRecord|hasKeepAliasDecision|mergeSingleReadRecordInto|getSession|ReadRecordIdentity|ReadRecordAliasDecision' ReadRecordRepository.ets`
输出（命中行）：
```
45:  /** 归属决定里 key 与 MERGE/KEEP 的分隔符，与上游 ReadRecordAliasDecision.SEPARATOR 一致。 */
89:    'SELECT `bookUrl`, `disableReadRecord` FROM `books` ' +
90:    'WHERE `bookUrl` = ? OR `disableReadRecord` = 1';
110:   * 阅读记录总开关，对应上游 localPreferences 里的 readRecordEnabled。
476:        const disabledIndex = RdbCodec.column(resultSet, 'disableReadRecord');
775:   * 对应上游 ReadRecordIdentity.normalize。同一本书在不同来源下可能带非零宽空格、
1208:  /** 会话的完整身份，与上游 getSession 的七个字段一致（words = 本地 chapterIndex）。 */
```

逐门列表：
- 门「readRecordEnabled 为假处理」：有。锚点 `ReadRecordRepository.ets:110`（注释）、`:115-119`（enabledCache / isEnabled）、`:574`（saveSession 内 `if (!ReadRecordRepository.isEnabled()) { return false; }`）。
- 门「endTime<=startTime 处理」：有。锚点 `ReadRecordRepository.ets:577` — `if (session.endTime <= session.startTime) { return false; }`。
- 门「disableReadRecord 判定条件 + 在哪张表」：有。锚点 `ReadRecordRepository.ets:576`、`:468-490`、`:89-90`（SQL 中表 `books`）。
- 门「getSession 字段身份」：有（命中数 1，为注释）。锚点 `ReadRecordRepository.ets:1208`、`ReadRecordRepository.ets:589-592`（exists 判定用 bookUrl/bookName/bookAuthor/startTime/endTime，共 5 个字段）。
- 门「hasKeepAliasDecision」：没有。本地零命中（grep -c 输出 `hasKeepAliasDecision: 0`；命令与上同）。
- 门「mergeSingleReadRecordInto」：没有。本地零命中（grep -c 输出 `mergeSingleReadRecordInto: 0`；命令与上同）。
- 门「ReadRecordIdentity」：有（命中数 1，为注释）。锚点 `ReadRecordRepository.ets:775`。
- 门「ReadRecordAliasDecision」：有（命中数 1，为注释）。锚点 `ReadRecordRepository.ets:45`。
- 门「normalize」：有（命中数 27）。锚点 `ReadRecordRepository.ets:778-780`。

### 6.3 splitByDate / boundsOnDate / computeDerived / rebuildDetailsAndSummaries / rewriteDerived 完整函数体

`ReadRecordRepository.ets:715-727`（splitByDate）
```
   715	  private static splitByDate(session: ReadRecordSession): Map<string, number> {
   716	    const result: Map<string, number> = new Map<string, number>();
   717	    if (session.endTime <= session.startTime) { return result; }
   718	    let cursor = session.startTime;
   719	    while (cursor < session.endTime) {
   720	      const date = ReadRecordRepository.toDateKey(cursor);
   721	      const nextMidnight = ReadRecordRepository.nextMidnight(cursor);
   722	      const segmentEnd = Math.min(session.endTime, nextMidnight);
   723	      result.set(date, (result.get(date) ?? 0) + (segmentEnd - cursor));
   724	      cursor = segmentEnd;
   725	    }
   726	    return result;
   727	  }
```

`ReadRecordRepository.ets:729-736`（boundsOnDate）
```
   729	  /** 会话落在指定日期的起止时间戳，对应上游 boundsOnDate。 */
   730	  private static boundsOnDate(session: ReadRecordSession, date: string): number[] {
   731	    const midnight = ReadRecordRepository.midnightOf(date);
   732	    const nextMidnight = ReadRecordRepository.nextMidnight(midnight);
   733	    const segmentStart = Math.max(session.startTime, midnight);
   734	    const segmentEnd = Math.min(session.endTime, nextMidnight);
   735	    return [segmentStart, segmentEnd];
   736	  }
```

`ReadRecordRepository.ets:618-666`（computeDerived）
```
   618	  static computeDerived(sessions: ReadRecordSession[]): ReadRecordDerived {
   619	    const detailMap: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
   620	    const summaryMap: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
   621	    for (const session of sessions) {
   622	      const segments = ReadRecordRepository.splitByDate(session);
   623	      for (const date of segments.keys()) {
   624	        const duration = segments.get(date) ?? 0;
   625	        if (duration <= 0) { continue; }
   626	        const detailKey = `${session.bookName}\u0000${session.bookAuthor}\u0000${date}`;
   627	        const bounds = ReadRecordRepository.boundsOnDate(session, date);
   628	        const existing = detailMap.get(detailKey);
   629	        if (existing === undefined) {
   630	          detailMap.set(detailKey, {
   631	            deviceId: session.deviceId,
   632	            bookName: session.bookName,
   633	            bookAuthor: session.bookAuthor,
   634	            date: date,
   635	            readTime: duration,
   636	            readWords: ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0,
   637	            firstReadTime: bounds[0],
   638	            lastReadTime: bounds[1]
   639	          });
   640	        } else {
   641	          existing.readTime += duration;
   642	          existing.readWords += ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0;
   643	          existing.firstReadTime = ReadRecordRepository.minPositive(existing.firstReadTime, bounds[0]);
   644	          existing.lastReadTime = Math.max(existing.lastReadTime, bounds[1]);
   645	        }
   646	      }
   647	      const summaryKey = `${session.bookName}\u0000${session.bookAuthor}`;
   648	      const summary = summaryMap.get(summaryKey);
   649	      const duration = session.endTime - session.startTime;
   650	      if (summary === undefined) {
   651	        summaryMap.set(summaryKey, {
   652	          deviceId: session.deviceId,
   653	          bookName: session.bookName,
   654	          bookAuthor: session.bookAuthor,
   655	          readTime: duration,
   656	          lastRead: session.endTime
   657	        });
   658	      } else {
   659	        summary.readTime += duration;
   660	        summary.lastRead = Math.max(summary.lastRead, session.endTime);
   661	      }
   662	    }
   663	    const details: ReadRecordDetail[] = Array.from(detailMap.values());
   664	    const summaries: ReadRecordSummary[] = Array.from(summaryMap.values());
   665	    return { details: details, summaries: summaries };
   666	  }
```

`ReadRecordRepository.ets:669-682`（rebuildDetailsAndSummaries）
```
   669	  private static async rebuildDetailsAndSummaries(context: Context, sessions: ReadRecordSession[]): Promise<void> {
   670	    const store = await RdbStore.getStore(context);
   671	    await RdbSchema.ensure(store);
   672	    // 明细与汇总都是派生数据，重算就是整表替换：一个事务内先清空再逐行写入，
   673	    // 中途失败整体回滚，不会留下「会话已写、派生层还是旧的」的中间态。
   674	    store.beginTransaction();
   675	    try {
   676	      await ReadRecordRepository.rewriteDerived(store, sessions);
   677	      store.commit();
   678	    } catch (error) {
   679	      store.rollBack();
   680	      throw new Error(`阅读记录重算失败：${(error as Error).message}`);
   681	    }
   682	  }
```

`ReadRecordRepository.ets:684-707`（rewriteDerived，含前置注释 684-688）
```
   684	  /**
   685	   * 用给定会话重算并覆盖明细与汇总两张派生表。
   686	   *
   687	   * 不开事务：调用方负责（运行期路径自己开事务，搬迁路径由 RdbMigration 开）。
   688	   */
   689	  private static async rewriteDerived(
   690	    store: relationalStore.RdbStore,
   691	    sessions: ReadRecordSession[]
   692	  ): Promise<void> {
   693	    const derived = ReadRecordRepository.computeDerived(sessions);
   694	    await store.executeSql(ReadRecordRepository.deleteDetails);
   695	    for (const detail of derived.details) {
   696	      await store.executeSql(ReadRecordRepository.insertDetail, [
   697	        detail.deviceId, detail.bookName, detail.bookAuthor, detail.date,
   698	        detail.readTime, detail.readWords, detail.firstReadTime, detail.lastReadTime
   699	      ]);
   700	    }
   701	    await store.executeSql(ReadRecordRepository.deleteSummaries);
   702	    for (const summary of derived.summaries) {
   703	      await store.executeSql(ReadRecordRepository.insertSummary, [
   704	        summary.deviceId, summary.bookName, summary.bookAuthor, summary.readTime, summary.lastRead
   705	      ]);
   706	    }
   707	  }
```

`ReadRecordRepository.ets:738-740`（isStartDate，computeDerived 中 readWords 判据）
```
   738	  private static isStartDate(session: ReadRecordSession, date: string): boolean {
   739	    return ReadRecordRepository.toDateKey(session.startTime) === date;
   740	  }
```

---

## 7) 未查到项

- `ReadRecordIdentity.kt` 中 `normalize` 的逐字原文：查到，见 `data/entities/readRecord/ReadRecordIdentity.kt:20-21`（`value.replace(WHITESPACE, " ").trim()`）。
- 本地 `ReadRecordRepository.ets` 中 `hasKeepAliasDecision` 与 `mergeSingleReadRecordInto`：未查到。
  - 命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ && grep -c "hasKeepAliasDecision" ReadRecordRepository.ets` → 输出 `0`。
  - 命令：`cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ && grep -c "mergeSingleReadRecordInto" ReadRecordRepository.ets` → 输出 `0`。


**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；此处为汇总入口，命令清单见各节“命令”行。）

# 第4项：三视图条目构成与 selectionKey — 原始材料
采集方式：ops_bash（Bash，/n/HarmonyProjects 挂载）。默认 cwd=/n/HarmonyProjects。以下为静态只读采集的命令与输出，逐字抄录，带 文件:行 锚点。

## 0. 采集对象与行数

命令：
~~~
wc -l /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
wc -l /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt
~~~
输出：
~~~
1663 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
393 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt
~~~
另一次独立命令与输出：
~~~
wc -l /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
5105 /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
~~~
ReadRecordViewModel.kt 与 ReadRecordRepository.kt 的行数：未查到（未单独执行 wc -l；下方 sed 取样范围覆盖到所需函数，行号见各段）。

---

## 1. DisplayMode 枚举完整定义与默认值

### 1.1 枚举定义（上游）

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:57-61

命令：
~~~
grep -rn 'enum class DisplayMode' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/
~~~
输出：
~~~
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:57:enum class DisplayMode {
~~~
文件内容（sed -n '57,61p'，带行号）：
~~~
57:enum class DisplayMode {
58:    AGGREGATE,
59:    TIMELINE,
60:    LATEST
61:}
~~~

### 1.2 默认值声明（上游）

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:51、70-71

命令：
~~~
grep -n 'displayMode' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
~~~
输出：
~~~
51:    val displayMode: DisplayMode = DisplayMode.AGGREGATE,
70:    private val _displayMode = MutableStateFlow(DisplayMode.AGGREGATE)
71:    val displayMode = _displayMode.asStateFlow()
78:            _displayMode.value = runCatching { DisplayMode.valueOf(saved) }
114:        _displayMode,
116:    ) { data, selectedDate, searchKey, displayMode, enabled ->
163:            displayMode = displayMode,
223:        _displayMode.value = mode
~~~

### 1.3 枚举使用处（上游 ReadRecordScreen.kt）

命令：
~~~
grep -n 'DisplayMode' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出（命中 20 行）：
~~~
217:            if (displayMode == DisplayMode.LATEST) return@derivedStateOf null
238:            if (displayMode == DisplayMode.LATEST) return@derivedStateOf null
270:                            DisplayMode.AGGREGATE -> stringResource(R.string.read_record_view_aggregate)
271:                            DisplayMode.TIMELINE -> stringResource(R.string.read_record_view_timeline)
272:                            DisplayMode.LATEST -> stringResource(R.string.read_record_view_latest)
306:                                DisplayMode.AGGREGATE -> Icons.Default.Timeline to
309:                                DisplayMode.TIMELINE -> Icons.Default.Schedule to
312:                                DisplayMode.LATEST -> Icons.AutoMirrored.Filled.List to
318:                                        DisplayMode.AGGREGATE -> DisplayMode.TIMELINE
319:                                        DisplayMode.TIMELINE -> DisplayMode.LATEST
320:                                        DisplayMode.LATEST -> DisplayMode.AGGREGATE
322:                                    onIntent(ReadRecordIntent.SetDisplayMode(newMode))
357:            (displayMode == DisplayMode.AGGREGATE && state.groupedRecords.isEmpty()) ||
358:                (displayMode == DisplayMode.TIMELINE && state.timelineRecords.isEmpty()) ||
359:                (displayMode == DisplayMode.LATEST && state.latestRecords.isEmpty()) -> "EMPTY"
449:                                if (displayMode == DisplayMode.AGGREGATE) {
940:    displayMode: DisplayMode,
955:        DisplayMode.AGGREGATE -> {
1023:        DisplayMode.TIMELINE -> {
1087:        DisplayMode.LATEST -> {
~~~

命令：
~~~
grep -n 'displayMode' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt | grep -i 'remember\|mutableState\|by'
~~~
输出：
~~~
215:    val stickyDate by remember(displayMode, listState) {
236:    val floatingDate by remember(stickyDate, listState, displayMode) {
~~~
（另见 182 行：val displayMode = state.displayMode，出自 sed -n '175,260p' 取样。）

---

## 2. renderListByMode 完整函数体

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:939-1140

命令：
~~~
awk 'NR>=939 && NR<=1140 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
939:fun LazyListScope.renderListByMode(
940:    displayMode: DisplayMode,
941:    state: ReadRecordUiState,
942:    onIntent: (ReadRecordIntent) -> Unit,
943:    loadBookCover: suspend (String, String) -> String?,
944:    loadChapterTitle: suspend (String, String, Long) -> String?,
945:    onBookClick: (String, String) -> Unit,
946:    onConfirmDelete: (Int, () -> Unit) -> Unit,
947:    selectedItemKeys: Set<String>,
948:    inSelectionMode: Boolean,
949:    onToggleSelection: (String) -> Unit,
950:    onEnterSelection: (String) -> Unit,
951:    onMergeClick: (ReadRecord) -> Unit
952:) {
953:
954:    when (displayMode) {
955:        DisplayMode.AGGREGATE -> {
956:            state.groupedRecords.forEach { (date, details) ->
957:                item(key = "header_$date") {
958:                    GlassCard(
959:                        modifier = Modifier
960:                            .fillMaxWidth()
961:                            .animateItem()
962:                            .adaptiveHorizontalPadding()
963:                            .padding(vertical = 8.dp),
964:                        cornerRadius = 12.dp,
965:                        containerColor = LegadoTheme.colorScheme.surfaceContainerLow,
966:                    ) {
967:                        DateHeader(date, details.sumOf { it.readTime })
968:                        HorizontalDivider(
969:                            color = LegadoTheme.colorScheme.surface,
970:                        )
971:                        details.forEachIndexed { index, detail ->
972:                            if (index > 0) {
973:                                HorizontalDivider(
974:                                    color = LegadoTheme.colorScheme.surface,
975:                                )
976:                            }
977:                            key(detail.selectionKey()) {
978:                                val itemKey = detail.selectionKey()
979:                                val isSelected = selectedItemKeys.contains(itemKey)
980:                                val itemContent: @Composable (Modifier) -> Unit = { modifier ->
981:                                    ReadRecordItem(
982:                                        detail,
983:                                        loadBookCover,
984:                                        onClick = {
985:                                            if (inSelectionMode) {
986:                                                onToggleSelection(itemKey)
987:                                            } else {
988:                                                onBookClick(detail.bookName, detail.bookAuthor)
989:                                            }
990:                                        },
991:                                        onLongClick = { onEnterSelection(itemKey) },
992:                                        inSelectionMode = inSelectionMode,
993:                                        isSelected = isSelected,
994:                                        modifier = modifier,
995:                                    )
996:                                }
997:                                val deleteActionDescription = stringResource(R.string.del_read_record)
998:                                if (inSelectionMode) {
999:                                    itemContent(Modifier)
1000:                                } else {
1001:                                    SwipeActionContainer(
1002:                                        startAction = SwipeAction(
1003:                                            icon = Icons.Default.Delete,
1004:                                            background = LegadoTheme.colorScheme.error,
1005:                                            onSwipe = {
1006:                                                onConfirmDelete(1) {
1007:                                                    onIntent(ReadRecordIntent.DeleteDetail(detail))
1008:                                                }
1009:                                            },
1010:                                            contentDescription = deleteActionDescription,
1011:                                        )
1012:                                    ) {
1013:                                        itemContent(Modifier)
1014:                                    }
1015:                                }
1016:                            }
1017:                        }
1018:                    }
1019:                }
1020:            }
1021:        }
1022:
1023:        DisplayMode.TIMELINE -> {
1024:            state.timelineRecords.forEach { (date, sessions) ->
1025:                item(key = "timeline_header_$date") {
1026:                    GlassCard(
1027:                        modifier = Modifier
1028:                            .fillMaxWidth()
1029:                            .animateItem()
1030:                            .adaptiveHorizontalPadding()
1031:                            .padding(vertical = 8.dp),
1032:                        cornerRadius = 12.dp,
1033:                        containerColor = LegadoTheme.colorScheme.surfaceContainerLow,
1034:                    ) {
1035:                        DateHeader(date)
1036:                        HorizontalDivider(
1037:                            color = LegadoTheme.colorScheme.surface,
1038:                        )
1039:                        sessions.forEach { session ->
1040:                            key(session.id) {
1041:                                val itemKey = session.selectionKey()
1042:                                val isSelected = selectedItemKeys.contains(itemKey)
1043:                                val itemContent: @Composable (Modifier) -> Unit = { modifier ->
1044:                                    TimelineSessionItem(
1045:                                        item = TimelineItem(session, true),
1046:                                        onBookClick = { bookName, bookAuthor ->
1047:                                            if (inSelectionMode) {
1048:                                                onToggleSelection(itemKey)
1049:                                            } else {
1050:                                                onBookClick(bookName, bookAuthor)
1051:                                            }
1052:                                        },
1053:                                        onLongClick = { onEnterSelection(itemKey) },
1054:                                        inSelectionMode = inSelectionMode,
1055:                                        isSelected = isSelected,
1056:                                        loadBookCover = loadBookCover,
1057:                                        loadChapterTitle = loadChapterTitle,
1058:                                        modifier = modifier,
1059:                                    )
1060:                                }
1061:                                val deleteActionDescription = stringResource(R.string.del_read_record)
1062:                                if (inSelectionMode) {
1063:                                    itemContent(Modifier)
1064:                                } else {
1065:                                    SwipeActionContainer(
1066:                                        startAction = SwipeAction(
1067:                                            icon = Icons.Default.Delete,
1068:                                            background = LegadoTheme.colorScheme.error,
1069:                                            onSwipe = {
1070:                                                onConfirmDelete(0) {
1071:                                                    onIntent(ReadRecordIntent.DeleteSession(session))
1072:                                                }
1073:                                            },
1074:                                            contentDescription = deleteActionDescription,
1075:                                        )
1076:                                    ) {
1077:                                        itemContent(Modifier)
1078:                                    }
1079:                                }
1080:                            }
1081:                        }
1082:                    }
1083:                }
1084:            }
1085:        }
1086:
1087:        DisplayMode.LATEST -> {
1088:            items(items = state.latestRecords, key = { "${it.deviceId}_${it.bookName}_${it.bookAuthor}" }) { record ->
1089:                val itemKey = record.selectionKey()
1090:                val isSelected = selectedItemKeys.contains(itemKey)
1091:                val itemContent: @Composable (Modifier) -> Unit = { modifier ->
1092:                    LatestReadItem(
1093:                        record = record,
1094:                        loadBookCover = loadBookCover,
1095:                        onClick = {
1096:                            if (inSelectionMode) {
1097:                                onToggleSelection(itemKey)
1098:                            } else {
1099:                                onBookClick(record.bookName, record.bookAuthor)
1100:                            }
1101:                        },
1102:                        onLongClick = { onEnterSelection(itemKey) },
1103:                        inSelectionMode = inSelectionMode,
1104:                        isSelected = isSelected,
1105:                        modifier = modifier
1106:                    )
1107:                }
1108:                val deleteActionDescription = stringResource(R.string.del_read_record)
1109:                val mergeActionDescription = stringResource(R.string.a11y_merge_same_name_read_records)
1110:                if (inSelectionMode) {
1111:                    itemContent(Modifier.animateItem())
1112:                } else {
1113:                    SwipeActionContainer(
1114:                        modifier = Modifier.animateItem(),
1115:                        startAction = SwipeAction(
1116:                            icon = Icons.Default.Delete,
1117:                            background = LegadoTheme.colorScheme.error,
1118:                            onSwipe = {
1119:                                onConfirmDelete(1) {
1120:                                    onIntent(ReadRecordIntent.DeleteRecord(record))
1121:                                }
1122:                            },
1123:                            contentDescription = deleteActionDescription
1124:                        ),
1125:                        endAction = SwipeAction(
1126:                            icon = Icons.Default.Merge,
1127:                            background = LegadoTheme.colorScheme.primary,
1128:                            onSwipe = {
1129:                                onMergeClick(record)
1130:                            },
1131:                            contentDescription = mergeActionDescription
1132:                        )
1133:                    ) {
1134:                        itemContent(Modifier)
1135:                    }
1136:                }
1137:            }
1138:        }
1139:    }
1140:}
~~~

调用点：文件 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:405
命令与输出：
~~~
405:                            renderListByMode(
939:fun LazyListScope.renderListByMode(
~~~

---

## 3. mergeKey() 与三个 selectionKey() 完整定义

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:755-769

命令：
~~~
awk 'NR>=755 && NR<=769 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
755:private fun ReadRecord.mergeKey(): String {
756:    return "$deviceId|$bookName|$bookAuthor"
757:}
758:
759:private fun ReadRecordDetail.selectionKey(): String {
760:    return "detail|$deviceId|$bookName|$bookAuthor|$date"
761:}
762:
763:private fun ReadRecordSession.selectionKey(): String {
764:    return "session|$id"
765:}
766:
767:private fun ReadRecord.selectionKey(): String {
768:    return "record|$deviceId|$bookName|$bookAuthor"
769:}
~~~

mergeKey / selectionKey 命中行（命令输出）：
~~~
613:                    .map { it.mergeKey() }
650:                    items(filteredCandidates, key = { it.mergeKey() }) { candidate ->
652:                        val candidateKey = candidate.mergeKey()
676:                    candidates.filter { selectedMergeKeys.contains(it.mergeKey()) },
755:private fun ReadRecord.mergeKey(): String {
759:private fun ReadRecordDetail.selectionKey(): String {
763:private fun ReadRecordSession.selectionKey(): String {
767:private fun ReadRecord.selectionKey(): String {
777:        .filter { selectedItemKeys.contains(it.selectionKey()) }
780:        .filter { selectedItemKeys.contains(it.selectionKey()) }
783:        .filter { selectedItemKeys.contains(it.selectionKey()) }
977:                            key(detail.selectionKey()) {
978:                                val itemKey = detail.selectionKey()
1041:                                val itemKey = session.selectionKey()
1089:                val itemKey = record.selectionKey()
~~~

---

## 4. deleteSelectedReadRecords 完整函数体；三个 Delete 动作在 ViewModel 的处理与 DAO 落点

### 4.1 deleteSelectedReadRecords（上游）

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:771-785

命令：
~~~
awk 'NR>=771 && NR<=785 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
771:private fun deleteSelectedReadRecords(
772:    state: ReadRecordUiState,
773:    selectedItemKeys: Set<String>,
774:    onIntent: (ReadRecordIntent) -> Unit,
775:) {
776:    state.groupedRecords.values.flatten()
777:        .filter { selectedItemKeys.contains(it.selectionKey()) }
778:        .forEach { onIntent(ReadRecordIntent.DeleteDetail(it)) }
779:    state.timelineRecords.values.flatten()
780:        .filter { selectedItemKeys.contains(it.selectionKey()) }
781:        .forEach { onIntent(ReadRecordIntent.DeleteSession(it)) }
782:    state.latestRecords
783:        .filter { selectedItemKeys.contains(it.selectionKey()) }
784:        .forEach { onIntent(ReadRecordIntent.DeleteRecord(it)) }
785:}
~~~

三个 Delete 动作命中行（命令输出）：
~~~
778:        .forEach { onIntent(ReadRecordIntent.DeleteDetail(it)) }
781:        .forEach { onIntent(ReadRecordIntent.DeleteSession(it)) }
784:        .forEach { onIntent(ReadRecordIntent.DeleteRecord(it)) }
1007:                                                    onIntent(ReadRecordIntent.DeleteDetail(detail))
1071:                                                    onIntent(ReadRecordIntent.DeleteSession(session))
1120:                                    onIntent(ReadRecordIntent.DeleteRecord(record))
292:                                        deleteSelectedReadRecords(
~~~

### 4.2 ViewModel 分发处理

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:178-195

命令：
~~~
awk 'NR>=178 && NR<=195 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
~~~
输出：
~~~
178:    fun onIntent(intent: ReadRecordIntent) {
179:        when (intent) {
180:            is ReadRecordIntent.Search -> setSearchKey(intent.query)
181:            is ReadRecordIntent.SetDisplayMode -> setDisplayMode(intent.mode)
182:            is ReadRecordIntent.SelectDate -> setSelectedDate(intent.date)
183:            is ReadRecordIntent.DeleteDetail -> deleteDetail(intent.detail)
184:            is ReadRecordIntent.DeleteSession -> deleteSession(intent.session)
185:            is ReadRecordIntent.DeleteRecord -> deleteReadRecord(intent.record)
186:            ReadRecordIntent.ClearRecords -> clearReadRecords()
187:            is ReadRecordIntent.SetEnabled -> setReadRecordEnabled(intent.enabled)
188:            is ReadRecordIntent.SetSkipDeleteConfirm -> setSkipDeleteConfirm(intent.enabled)
189:            ReadRecordIntent.RestoreDeleteConfirmation -> restoreDeleteConfirmation()
190:            is ReadRecordIntent.MergeRecords -> mergeReadRecords(intent.target, intent.sources)
191:            ReadRecordIntent.ScanRepair -> scanRepair()
192:            ReadRecordIntent.RepairDatabase -> repairDatabase()
193:            ReadRecordIntent.DismissRepairReport -> _repairReport.value = null
194:        }
195:    }
~~~

Intent 定义（同文件 366-380 行，grep 命中输出）：
~~~
366:sealed interface ReadRecordIntent {
367:    data class Search(val query: String) : ReadRecordIntent
368:    data class SetDisplayMode(val mode: DisplayMode) : ReadRecordIntent
369:    data class SelectDate(val date: LocalDate?) : ReadRecordIntent
370:    data class DeleteDetail(val detail: ReadRecordDetail) : ReadRecordIntent
371:    data class DeleteSession(val session: ReadRecordSession) : ReadRecordIntent
372:    data class DeleteRecord(val record: ReadRecord) : ReadRecordIntent
373:    data object ClearRecords : ReadRecordIntent
374:    data class SetEnabled(val enabled: Boolean) : ReadRecordIntent
375:    data class SetSkipDeleteConfirm(val enabled: Boolean) : ReadRecordIntent
376:    data object RestoreDeleteConfirmation : ReadRecordIntent
377:    data class MergeRecords(val target: ReadRecord, val sources: List<ReadRecord>) : ReadRecordIntent
378:    data object ScanRepair : ReadRecordIntent
379:    data object RepairDatabase : ReadRecordIntent
380:    data object DismissRepairReport : ReadRecordIntent
~~~

### 4.3 ViewModel 三个删除函数体

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:235-257

命令：
~~~
awk 'NR>=235 && NR<=257 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
~~~
输出：
~~~
235:    fun deleteDetail(detail: ReadRecordDetail) {
236:        viewModelScope.launch {
237:            runCatching { repository.deleteDetail(detail) }
238:                .onSuccess { deleted -> emitMutationResult(deleted, R.string.read_record_deleted) }
239:                .onFailure { _effects.tryEmit(ReadRecordEffect.ShowMessage(R.string.operation_failed)) }
240:        }
241:    }
242:
243:    fun deleteSession(session: ReadRecordSession) {
244:        viewModelScope.launch {
245:            runCatching { repository.deleteSession(session) }
246:                .onSuccess { deleted -> emitMutationResult(deleted, R.string.read_record_deleted) }
247:                .onFailure { _effects.tryEmit(ReadRecordEffect.ShowMessage(R.string.operation_failed)) }
248:        }
249:    }
250:
251:    fun deleteReadRecord(record: ReadRecord) {
252:        viewModelScope.launch {
253:            runCatching { repository.deleteReadRecord(record) }
254:                .onSuccess { deleted -> emitMutationResult(deleted, R.string.read_record_deleted) }
255:                .onFailure { _effects.tryEmit(ReadRecordEffect.ShowMessage(R.string.operation_failed)) }
256:        }
257:    }
~~~

### 4.4 Repository 三个删除函数体（DAO 调用落点）

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt

命令：
~~~
grep -n 'fun deleteDetail\|fun deleteSession\|fun deleteReadRecord\|suspend fun delete' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt
~~~
输出：
~~~
490:    suspend fun deleteDetail(detail: ReadRecordDetail): Boolean {
526:    suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean {
680:    suspend fun deleteReadRecord(record: ReadRecord): Boolean {
~~~

deleteDetail（490-524）：
~~~
490:    suspend fun deleteDetail(detail: ReadRecordDetail): Boolean {
491:        return database.withTransaction {
492:            val existed = dao.allDetail.any {
493:                it.bookName == detail.bookName && it.bookAuthor == detail.bookAuthor && it.date == detail.date
494:            }
495:            // 聚合详情代表所有设备同一天的阅读，删除时必须同步删除底层阅读时段记录。
496:            val affectedDevices = dao.allSession.asSequence()
497:                .filter {
498:                    it.bookName == detail.bookName &&
499:                        it.bookAuthor == detail.bookAuthor &&
500:                        it.startTime.toDateString() == detail.date
501:                }
502:                .mapTo(linkedSetOf()) { it.deviceId }
503:                .apply { addAll(dao.getReadRecordsByName(detail.bookName, detail.bookAuthor).map { it.deviceId }) }
504:            // 汇总记录可能包含没有时段明细的旧版历史时长。删除前先扣除所有现存
505:            // 时段，只保留这部分真正的历史时长；新版本纯由时段产生的记录应被删除。
506:            val legacyReadTimes = affectedDevices.associateWith { deviceId ->
507:                val record = dao.getReadRecord(deviceId, detail.bookName, detail.bookAuthor)
508:                val sessionTime = dao.getSessionsByBook(deviceId, detail.bookName, detail.bookAuthor)
509:                    .sumOf { it.endTime - it.startTime }
510:                ((record?.readTime ?: 0L) - sessionTime).coerceAtLeast(0L)
511:            }
512:            dao.deleteDetailByNameAndDate(detail.bookName, detail.bookAuthor, detail.date)
513:            affectedDevices.forEach { deviceId ->
514:                dao.deleteSessionsByBookAndDate(deviceId, detail.bookName, detail.bookAuthor, detail.date)
515:                updateReadRecordTotal(
516:                    deviceId,
517:                    detail.bookName,
518:                    detail.bookAuthor,
519:                    legacyReadTimes[deviceId] ?: 0L,
520:                )
521:            }
522:            existed
523:        }
524:    }
~~~

deleteSession（526-600）：
~~~
526:    suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean {
527:        return database.withTransaction {
528:            // 时间线展示项可能经过合并或跨设备聚合，优先使用 Room 行 ID 定位真实记录，
529:            // 避免使用展示层的结束时间反查不到底层会话。
530:            val session = if (requestedSession.id > 0L) {
531:                dao.allSession.firstOrNull { it.id == requestedSession.id }
532:            } else {
533:                dao.allSession.firstOrNull {
534:                    it.bookName == requestedSession.bookName &&
535:                        it.bookAuthor == requestedSession.bookAuthor &&
536:                        it.startTime == requestedSession.startTime &&
537:                        it.endTime == requestedSession.endTime &&
538:                        it.words == requestedSession.words
539:                }
540:            } ?: return@withTransaction false
541:            val sessionGroup = dao.allSession
542:                .asSequence()
543:                .filter {
544:                    it.bookName == session.bookName &&
545:                        it.bookAuthor == session.bookAuthor &&
546:                        it.startTime.toDateString() == session.startTime.toDateString()
547:                }
548:                .sortedBy { it.startTime }
549:                .toList()
550:                .let { sessions ->
551:                    val groups = sessions.fold(mutableListOf<MutableList<ReadRecordSession>>()) { groups, current ->
552:                        val previous = groups.lastOrNull()?.lastOrNull()
553:                        if (previous != null && current.startTime - previous.endTime <= CONTINUOUS_READ_SESSION_GAP_MILLIS) {
554:                            groups.last().add(current)
555:                        } else {
556:                            groups.add(mutableListOf(current))
557:                        }
558:                        groups
559:                    }
560:                    groups.firstOrNull { group -> group.any { it.id == session.id } }
561:                        ?: groups.firstOrNull { group ->
562:                            group.any {
563:                                it.startTime == session.startTime &&
564:                                    it.endTime == session.endTime &&
565:                                    it.words == session.words
566:                            }
567:                        }
568:                        .orEmpty()
569:                }
570:            val affectedDevices = sessionGroup.mapTo(linkedSetOf()) { it.deviceId }
571:            val legacyReadTimes = affectedDevices.associateWith { deviceId ->
572:                val record = dao.getReadRecord(deviceId, session.bookName, session.bookAuthor)
573:                val sessionTime = dao.getSessionsByBook(deviceId, session.bookName, session.bookAuthor)
574:                    .sumOf { it.endTime - it.startTime }
575:                ((record?.readTime ?: 0L) - sessionTime).coerceAtLeast(0L)
576:            }
577:            val detailsBeforeDelete = affectedDevices.associateWith { deviceId ->
578:                dao.getDetailsByBook(deviceId, session.bookName, session.bookAuthor)
579:            }
580:            val sessionsBeforeDelete = affectedDevices.associateWith { deviceId ->
581:                dao.getSessionsByBook(deviceId, session.bookName, session.bookAuthor)
582:            }
583:            sessionGroup.forEach { dao.deleteSession(it) }
584:            affectedDevices.forEach { deviceId ->
585:                    rebuildDetailsAfterSessionMutation(
586:                        deviceId,
587:                        session.bookName,
588:                        session.bookAuthor,
589:                        sessionsBeforeDelete[deviceId].orEmpty(),
590:                        detailsBeforeDelete[deviceId].orEmpty(),
591:                    )
592:                    updateReadRecordTotal(
593:                        deviceId,
594:                        session.bookName,
595:                        session.bookAuthor,
596:                        legacyReadTimes[deviceId] ?: 0L,
597:                    )
598:                }
599:            sessionGroup.isNotEmpty()
600:        }
~~~

deleteReadRecord（680-690）：
~~~
680:    suspend fun deleteReadRecord(record: ReadRecord): Boolean {
681:        return database.withTransaction {
682:            val existed = dao.all.any {
683:                it.bookName == record.bookName && it.bookAuthor == record.bookAuthor
684:            }
685:            dao.deleteByName(record.bookName, record.bookAuthor)
686:            dao.deleteDetailByName(record.bookName, record.bookAuthor)
687:            dao.deleteSessionByName(record.bookName, record.bookAuthor)
688:            existed
689:        }
690:    }
~~~

### 4.5 DAO 方法与 SQL 原文

文件：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt

命令：
~~~
grep -n 'fun deleteDetail\|fun deleteSession\|fun deleteRecord\|DeleteDetail\|DeleteSession\|DeleteRecord' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt
~~~
输出（命中行）：
~~~
131:    fun deleteDetailByName(bookName: String, bookAuthor: String)
135:    suspend fun deleteDetailByNameAndDate(bookName: String, bookAuthor: String, date: String)
234:    fun deleteSessionByName(bookName: String, bookAuthor: String)
238:    suspend fun deleteSessionByIdentity(
350:    suspend fun deleteDetail(detail: ReadRecordDetail)
361:    suspend fun deleteSessionsByBookAndDate(
369:    suspend fun deleteSession(session: ReadRecordSession)
384:    suspend fun deleteDetailsByBook(deviceId: String, bookName: String, bookAuthor: String)
387:    suspend fun deleteSessionsByBook(deviceId: String, bookName: String, bookAuthor: String)
~~~

SQL 原文与签名（带行号）：

ReadRecordDao.kt:98-102：
~~~
98:    @Query("delete from readRecord")
99:    fun clear()
100:
101:    @Query("delete from readRecord where bookName = :bookName and bookAuthor = :bookAuthor")
102:    fun deleteByName(bookName: String, bookAuthor: String)
~~~

ReadRecordDao.kt:129-135：
~~~
129:    // 清除每天的统计记录
130:    @Query("DELETE FROM readRecordDetail WHERE bookName = :bookName AND bookAuthor = :bookAuthor")
131:    fun deleteDetailByName(bookName: String, bookAuthor: String)
132:
133:    /** 删除指定书籍指定日期的统计详情。 */
134:    @Query("DELETE FROM readRecordDetail WHERE bookName = :bookName AND bookAuthor = :bookAuthor AND date = :date")
135:    suspend fun deleteDetailByNameAndDate(bookName: String, bookAuthor: String, date: String)
~~~

ReadRecordDao.kt:232-244：
~~~
232:    // 清除阅读时段记录
233:    @Query("DELETE FROM readRecordSession WHERE bookName = :bookName AND bookAuthor = :bookAuthor")
234:    fun deleteSessionByName(bookName: String, bookAuthor: String)
235:
236:    /** 按阅读时段内容删除记录，用于跨设备删除同一阅读时段的同步副本。 */
237:    @Query("DELETE FROM readRecordSession WHERE bookName = :bookName AND bookAuthor = :bookAuthor AND startTime = :startTime AND endTime = :endTime AND words = :words")
238:    suspend fun deleteSessionByIdentity(
239:        bookName: String,
240:        bookAuthor: String,
241:        startTime: Long,
242:        endTime: Long,
243:        words: Long,
244:    )
~~~

ReadRecordDao.kt:349-372：
~~~
349:    @Delete
350:    suspend fun deleteDetail(detail: ReadRecordDetail)
351:
352:    @Query(
353:        """
354:        DELETE FROM readRecordSession 
355:        WHERE deviceId = :deviceId 
356:        AND bookName = :bookName 
357:        AND bookAuthor = :bookAuthor 
358:        AND STRFTIME('%Y-%m-%d', datetime(startTime/1000, 'unixepoch', 'localtime')) = :date
359:    """
360:    )
361:    suspend fun deleteSessionsByBookAndDate(
362:        deviceId: String,
363:        bookName: String,
364:        bookAuthor: String,
365:        date: String
366:    )
367:
368:    @Delete
369:    suspend fun deleteSession(session: ReadRecordSession)
370:
371:    @Delete
372:    suspend fun deleteReadRecord(record: ReadRecord)
~~~

ReadRecordDao.kt:374-387：
~~~
374:    @Query("DELETE FROM readRecord")
375:    suspend fun clearReadRecords()
376:
377:    @Query("DELETE FROM readRecordDetail")
378:    suspend fun clearReadRecordDetails()
379:
380:    @Query("DELETE FROM readRecordSession")
381:    suspend fun clearReadRecordSessions()
382:
383:    @Query("DELETE FROM readRecordDetail WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")
384:    suspend fun deleteDetailsByBook(deviceId: String, bookName: String, bookAuthor: String)
385:
386:    @Query("DELETE FROM readRecordSession WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")
387:    suspend fun deleteSessionsByBook(deviceId: String, bookName: String, bookAuthor: String)
~~~

---

## 5. 三个 Composable 完整函数体

Composable 边界（grep 命令输出）：
~~~
1142:@Composable
1143:fun LatestReadItem(
1253:@Composable
1254:fun TimelineSessionItem(
1407:@Composable
1408:fun ReadRecordItem(
1503:@Composable
1504:fun DateHeader(
1531:@Composable
1532:fun ReadingSummaryCard(
1626:@Composable
1627:fun BookStackView(books: List<Pair<Pair<String, String>, String?>>) {
1661:fun formatDuring(mss: Long): String {
~~~

### 5.1 LatestReadItem（上游 ReadRecordScreen.kt:1143-1251）

命令：
~~~
awk 'NR>=1143 && NR<=1251 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
1143:fun LatestReadItem(
1144:    record: ReadRecord,
1145:    loadBookCover: suspend (String, String) -> String?,
1146:    onClick: () -> Unit,
1147:    onLongClick: () -> Unit = {},
1148:    inSelectionMode: Boolean = false,
1149:    isSelected: Boolean = false,
1150:    modifier: Modifier = Modifier
1151:) {
1152:    var coverPath by remember { mutableStateOf<String?>(null) }
1153:
1154:    LaunchedEffect(record.bookName, record.bookAuthor) {
1155:        coverPath = loadBookCover(record.bookName, record.bookAuthor)
1156:    }
1157:    val unknownAuthor = stringResource(R.string.unknown_author)
1158:    val author = record.bookAuthor.ifBlank { unknownAuthor }
1159:    val lastReadText = Instant.ofEpochMilli(record.lastRead)
1160:        .atZone(ZoneId.systemDefault())
1161:        .format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm"))
1162:    val itemDescription = stringResource(
1163:        R.string.a11y_read_record_latest_item,
1164:        record.bookName,
1165:        author,
1166:        formatDuring(record.readTime),
1167:        lastReadText
1168:    )
1169:
1170:    // 私密且未获准：书名、作者、封面全部脱敏（只留模糊封面，不留占位条与"已隐藏"字样）。
1171:    // 记录表里没有 bookUrl，所以身份只能取"书名+作者"。
1172:    val recordKey = PrivateRecordKey(record.bookName, record.bookAuthor)
1173:    val locked = recordKey in rememberPrivateLockedRecords(listOf(recordKey))
1174:
1175:    Row(
1176:        modifier = modifier
1177:            .fillMaxWidth()
1178:            .selectionBackground(isSelected)
1179:            .combinedClickable(
1180:                onClick = onClick,
1181:                onLongClick = onLongClick
1182:            )
1183:            .semantics(mergeDescendants = true) {
1184:                // 脱敏时连读屏描述也不给：它拼的正是书名与作者
1185:                contentDescription = if (locked) "" else itemDescription
1186:                role = Role.Button
1187:            }
1188:            .adaptiveHorizontalPadding(vertical = 8.dp),
1189:        verticalAlignment = Alignment.CenterVertically
1190:    ) {
1191:        if (locked) {
1192:            PrivateLockedCover(
1193:                name = record.bookName,
1194:                author = record.bookAuthor,
1195:                path = coverPath,
1196:                modifier = Modifier
1197:                    .width(44.dp)
1198:                    .aspectRatio(5f / 7f),
1199:            )
1200:        } else {
1201:            CoilBookCover(
1202:                name = record.bookName,
1203:                author = record.bookAuthor,
1204:                path = coverPath,
1205:                modifier = Modifier.width(44.dp)
1206:            )
1207:        }
1208:
1209:        SelectionCheckmark(inSelectionMode, isSelected)
1210:
1211:        Spacer(modifier = Modifier.width(if (inSelectionMode) 8.dp else 16.dp))
1212:
1213:        Column(modifier = Modifier.weight(1f)) {
1214:            AppText(
1215:                text = if (locked) "" else record.bookName,
1216:                style = LegadoTheme.typography.titleMedium,
1217:                maxLines = 1,
1218:                overflow = TextOverflow.Ellipsis
1219:            )
1220:            AppText(
1221:                text = if (locked) "" else author,
1222:                style = LegadoTheme.typography.bodySmall,
1223:                color = LegadoTheme.colorScheme.outline,
1224:                maxLines = 1,
1225:                overflow = TextOverflow.Ellipsis
1226:            )
1227:            Spacer(modifier = Modifier.height(8.dp))
1228:            AppText(
1229:                modifier = Modifier
1230:                    .basicMarquee(
1231:                        iterations = Int.MAX_VALUE,
1232:                        repeatDelayMillis = 2000,
1233:                        initialDelayMillis = 1000
1234:                    ),
1235:                // 脱敏时整行不给：这里拼的是阅读时长 + 最后读到的章节（内容级信息）
1236:                text = if (locked) AnnotatedString("") else buildAnnotatedString {
1237:                    withStyle(style = SpanStyle(color = LegadoTheme.colorScheme.outline)) {
1238:                        append(formatDuring(record.readTime))
1239:                        append(" • ")
1240:                    }
1241:                    withStyle(style = SpanStyle(color = LegadoTheme.colorScheme.primary)) {
1242:                        append(lastReadText)
1243:                    }
1244:                },
1245:                style = LegadoTheme.typography.labelSmall,
1246:                maxLines = 1,
1247:                overflow = TextOverflow.Ellipsis
1248:            )
1249:        }
1250:    }
1251:}
~~~

### 5.2 TimelineSessionItem（上游 ReadRecordScreen.kt:1254-1405）

命令：
~~~
awk 'NR>=1254 && NR<=1405 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
1254:fun TimelineSessionItem(
1255:    item: TimelineItem,
1256:    loadBookCover: suspend (String, String) -> String?,
1257:    loadChapterTitle: suspend (String, String, Long) -> String?,
1258:    onBookClick: (String, String) -> Unit,
1259:    onLongClick: () -> Unit = {},
1260:    inSelectionMode: Boolean = false,
1261:    isSelected: Boolean = false,
1262:    modifier: Modifier = Modifier
1263:) {
1264:    val session = item.session
1265:    var coverPath by remember { mutableStateOf<String?>(null) }
1266:    val loadingText = stringResource(R.string.loading)
1267:    val fallbackChapterTitle = stringResource(R.string.chapter_index_format, session.words)
1268:    var chapterTitle by remember { mutableStateOf<String?>(loadingText) }
1269:
1270:    LaunchedEffect(session.bookName, session.bookAuthor, session.words, fallbackChapterTitle) {
1271:        coverPath = loadBookCover(session.bookName, session.bookAuthor)
1272:        val title = loadChapterTitle(session.bookName, session.bookAuthor, session.words)
1273:        chapterTitle = title ?: fallbackChapterTitle
1274:    }
1275:
1276:    val endTimeText = Instant.ofEpochMilli(session.endTime)
1277:        .atZone(ZoneId.systemDefault())
1278:        .format(DateTimeFormatter.ofPattern("HH:mm"))
1279:    val unknownAuthor = stringResource(R.string.unknown_author)
1280:    val author = session.bookAuthor.ifBlank { unknownAuthor }
1281:    val duration = formatDuring(session.endTime - session.startTime)
1282:    val itemDescription = stringResource(
1283:        R.string.a11y_read_record_timeline_item,
1284:        session.bookName,
1285:        author,
1286:        chapterTitle.orEmpty(),
1287:        duration,
1288:        endTimeText
1289:    )
1290:    // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给。
1291:    // 时间（endTime）不是身份信息，保留
1292:    val lockedKey = PrivateRecordKey(session.bookName, session.bookAuthor)
1293:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1294:
1295:    val nodeRadius = 4.dp
1296:    val lineWidth = 2.dp
1297:    val timelineX = 16.dp
1298:    val contentPaddingStart = 32.dp
1299:
1300:    val lineColor = LegadoTheme.colorScheme.surface
1301:    val nodeColor = LegadoTheme.colorScheme.primary
1302:
1303:    Box(
1304:        modifier = modifier
1305:            .fillMaxWidth()
1306:            .selectionBackground(isSelected)
1307:            .combinedClickable(
1308:                // 锁定态：点击与长按都只走解锁（目的是阅读器入口，那里进入即弹验证）；
1309:                // 解锁之后这一条就是普通条目，长按恢复"选择模式"的原语义
1310:                onClick = { onBookClick(session.bookName, session.bookAuthor) },
1311:                onLongClick = if (locked) {
1312:                    { onBookClick(session.bookName, session.bookAuthor) }
1313:                } else {
1314:                    onLongClick
1315:                }
1316:            )
1317:            .semantics(mergeDescendants = true) {
1318:                // 脱敏时连读屏描述也不给：它拼的正是书名与章节名
1319:                contentDescription = if (locked) "" else itemDescription
1320:                role = Role.Button
1321:            }
1322:            .drawBehind {
1323:                val x = timelineX.toPx()
1324:                val h = size.height
1325:                val cy = h / 2f
1326:
1327:                drawLine(
1328:                    color = lineColor,
1329:                    start = Offset(x, 0f),
1330:                    end = Offset(x, h),
1331:                    strokeWidth = lineWidth.toPx()
1332:                )
1333:
1334:                drawCircle(
1335:                    color = nodeColor,
1336:                    radius = nodeRadius.toPx(),
1337:                    center = Offset(x, cy)
1338:                )
1339:            }
1340:    ) {
1341:        Row(
1342:            modifier = Modifier
1343:                .fillMaxWidth()
1344:                .padding(start = contentPaddingStart, end = 16.dp, top = 12.dp, bottom = 12.dp),
1345:            verticalAlignment = Alignment.CenterVertically
1346:        ) {
1347:            Column(
1348:                modifier = Modifier.width(48.dp),
1349:                verticalArrangement = Arrangement.Center
1350:            ) {
1351:                AppText(
1352:                    text = endTimeText,
1353:                    style = LegadoTheme.typography.labelSmallEmphasized
1354:                )
1355:            }
1356:
1357:            Row(
1358:                verticalAlignment = Alignment.CenterVertically
1359:            ) {
1360:                if (locked) {
1361:                    PrivateLockedCover(
1362:                        name = session.bookName,
1363:                        author = session.bookAuthor,
1364:                        path = coverPath,
1365:                        modifier = Modifier
1366:                            .width(44.dp)
1367:                            .aspectRatio(5f / 7f),
1368:                    )
1369:                } else {
1370:                    CoilBookCover(
1371:                        name = session.bookName,
1372:                        author = session.bookAuthor,
1373:                        path = coverPath,
1374:                        modifier = Modifier.width(44.dp)
1375:                    )
1376:                }
1377:                SelectionCheckmark(inSelectionMode, isSelected)
1378:                Spacer(modifier = Modifier.width(8.dp))
1379:                Column {
1380:                    AppText(
1381:                        text = if (locked) "" else session.bookName,
1382:                        style = LegadoTheme.typography.titleMedium,
1383:                        maxLines = 1,
1384:                        overflow = TextOverflow.Ellipsis
1385:                    )
1386:                    AppText(
1387:                        text = if (locked) "" else author,
1388:                        style = LegadoTheme.typography.bodySmall,
1389:                        color = LegadoTheme.colorScheme.outline,
1390:                        maxLines = 1,
1391:                        overflow = TextOverflow.Ellipsis
1392:                    )
1393:                    Spacer(modifier = Modifier.height(8.dp))
1394:                    AppText(
1395:                        text = if (locked) "" else chapterTitle.orEmpty(),
1396:                        style = LegadoTheme.typography.labelSmall,
1397:                        color = LegadoTheme.colorScheme.outline,
1398:                        maxLines = 1,
1399:                        overflow = TextOverflow.Ellipsis
1400:                    )
1401:                }
1402:            }
1403:        }
1404:    }
1405:}
~~~

### 5.3 ReadRecordItem（上游 ReadRecordScreen.kt:1408-1501）

命令：
~~~
awk 'NR>=1408 && NR<=1501 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
输出：
~~~
1408:fun ReadRecordItem(
1409:    detail: ReadRecordDetail,
1410:    loadBookCover: suspend (String, String) -> String?,
1411:    onClick: () -> Unit,
1412:    onLongClick: () -> Unit = {},
1413:    inSelectionMode: Boolean = false,
1414:    isSelected: Boolean = false,
1415:    modifier: Modifier = Modifier
1416:) {
1417:    var coverPath by remember { mutableStateOf<String?>(null) }
1418:
1419:    LaunchedEffect(detail.bookName, detail.bookAuthor) {
1420:        coverPath = loadBookCover(detail.bookName, detail.bookAuthor)
1421:    }
1422:    val unknownAuthor = stringResource(R.string.unknown_author)
1423:    val author = detail.bookAuthor.ifBlank { unknownAuthor }
1424:    val itemDescription = stringResource(
1425:        R.string.a11y_read_record_detail_item,
1426:        detail.bookName,
1427:        author,
1428:        formatDuring(detail.readTime)
1429:    )
1430:    // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给
1431:    val lockedKey = PrivateRecordKey(detail.bookName, detail.bookAuthor)
1432:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1433:
1434:    Row(
1435:        modifier = modifier
1436:            .fillMaxWidth()
1437:            .selectionBackground(isSelected)
1438:            .combinedClickable(
1439:                // 锁定态：点击与长按都只走解锁（目的是阅读器入口，那里进入即弹验证）；
1440:                // 解锁后这一条就是普通条目，长按恢复"选择模式"的原语义
1441:                onClick = onClick,
1442:                onLongClick = if (locked) onClick else onLongClick
1443:            )
1444:            .semantics(mergeDescendants = true) {
1445:                // 脱敏时连读屏描述也不给：它拼的正是书名与作者
1446:                contentDescription = if (locked) "" else itemDescription
1447:                role = Role.Button
1448:            }
1449:            .padding(all = 12.dp),
1450:        verticalAlignment = Alignment.CenterVertically
1451:    ) {
1452:        if (locked) {
1453:            PrivateLockedCover(
1454:                name = detail.bookName,
1455:                author = detail.bookAuthor,
1456:                path = coverPath,
1457:                modifier = Modifier
1458:                    .width(44.dp)
1459:                    .aspectRatio(5f / 7f),
1460:            )
1461:        } else {
1462:            CoilBookCover(
1463:                name = detail.bookName,
1464:                author = detail.bookAuthor,
1465:                path = coverPath,
1466:                modifier = Modifier.width(44.dp)
1467:            )
1468:        }
1469:
1470:        SelectionCheckmark(inSelectionMode, isSelected)
1471:
1472:        Spacer(modifier = Modifier.width(if (inSelectionMode) 8.dp else 16.dp))
1473:
1474:        Column(modifier = Modifier.weight(1f)) {
1475:            AppText(
1476:                text = if (locked) "" else detail.bookName,
1477:                style = LegadoTheme.typography.titleMedium,
1478:                maxLines = 1,
1479:                overflow = TextOverflow.Ellipsis,
1480:            )
1481:            AppText(
1482:                text = if (locked) "" else author,
1483:                style = LegadoTheme.typography.bodySmall,
1484:                color = LegadoTheme.colorScheme.onSurfaceVariant,
1485:                maxLines = 1,
1486:                overflow = TextOverflow.Ellipsis,
1487:            )
1488:            Spacer(modifier = Modifier.height(8.dp))
1489:            AppText(
1490:                text = if (locked) "" else stringResource(
1491:                    R.string.reading_time_with_value,
1492:                    formatDuring(detail.readTime)
1493:                ),
1494:                color = LegadoTheme.colorScheme.primary,
1495:                style = LegadoTheme.typography.labelMedium,
1496:                maxLines = 1,
1497:                overflow = TextOverflow.Ellipsis,
1498:            )
1499:        }
1500:    }
1501:}
~~~

### 5.4 时长格式化 formatDuring（上游 ReadRecordScreen.kt:1661-1663）

命令：
~~~
grep -n 'fun formatDuring\|formatDuring' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
awk 'NR>=1661 && NR<=1663 {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
~~~
函数体输出：
~~~
1661:fun formatDuring(mss: Long): String {
1662:    return formatReadDuration(mss)
1663:}
~~~

---

## 6. 本地对照：ProfileSubPages.ets 的 ReadRecordsPage

文件：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets

### 6.1 @Component 定位与 struct 真实起止行

命令：
~~~
grep -n '^@Component' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
grep -n 'ReadRecordsPage' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
~~~
@组件 全文件命中行输出：
~~~
35:@Component
242:@Component
789:@Component
1262:@Component
1376:@Component
1414:@Component
1534:@Component
2153:@Component
2445:@Component
2615:@Component
2897:@Component
3082:@Component
3358:@Component
3402:@Component
3437:@Component
4333:@Component
4555:@Component
4577:@Component
4595:@Component
4645:@Component
4727:@Component
4745:@Component
4764:@Component
4818:@Component
4840:@Component
4986:@Component
5012:@Component
5035:@Component
5049:@Component
5065:@Component
5083:@Component
~~~
ReadRecordsPage 命中行：
~~~
3438:export struct ReadRecordsPage {
~~~
struct 真实起止行（下一个 @Component 在 4333；结构体闭合行 4331）。取样输出：
~~~
3437:@Component
3438:export struct ReadRecordsPage {
...
4330:  }
4331:}
4332:
4333:@Component
4334:export struct CacheManagementPage {
~~~

### 6.2 displayMode 声明行 / cycleDisplayMode() / 标签函数 / 三个渲染分支行号范围

命令：
~~~
grep -n -- 'displayMode' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | awk -F: '$1>=3437 && $1<=4332'
~~~
输出（struct 内命中 7 行）：
~~~
3459:  @State displayMode: number = 0;
3498:    if (this.displayMode === 1) { return '时间线视图'; }
3499:    if (this.displayMode === 2) { return '最后阅读视图'; }
3504:    this.displayMode = (this.displayMode + 1) % 3;
3990:            AppGlyph({ name: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'), glyphSize: 20, tint: this.themeColorTextSecondary })
4047:            if (this.displayMode === 0) {
4078:            } else if (this.displayMode === 1) {
~~~

标签函数与 cycleDisplayMode 原文（文件 3497-3505 行）：
~~~
3497:  private getModeLabel(): string {
3498:    if (this.displayMode === 1) { return '时间线视图'; }
3499:    if (this.displayMode === 2) { return '最后阅读视图'; }
3500:    return '汇总视图';
3501:  }
3502:
3503:  private cycleDisplayMode(): void {
3504:    this.displayMode = (this.displayMode + 1) % 3;
3505:  }
~~~

三视图渲染分支入口行（原文）：
~~~
4047:            if (this.displayMode === 0) {
4078:            } else if (this.displayMode === 1) {
4108:            } else {
~~~
分支 0（汇总）：4047 起，至 4077（4077:              }, (dateKey: string) => dateKey)）；条目行 4056-4074。
分支 1（时间线）：4078 起，至 4107（4107:              }, (dateKey: string) => dateKey)）；条目行 4083-4104。
分支 2（最后阅读）：4108 起，至 4132；条目行 4109-4132。

### 6.3 isInSelectionMode()/clearSelection()/enterSelectionWith()/toggleSelectionKey/requestDeleteSelected/performDeleteSelected 完整函数体 + selectionKey 拼接格式

三个 key 函数（本地 selectionKey 拼接格式，文件 3703-3716 行）。命令：
~~~
grep -n -- 'selectionKey\|aggregateKey\|timelineKey\|latestKey' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | awk -F: '$1>=3437 && $1<=4332'
~~~
输出：
~~~
3703:  /** 汇总条目 key：类型 + 书名 + 作者 + 日期（分隔符用上游 selectionKey 的空字符）。 */
3704:  private aggregateKey(detail: ReadRecordDetail, dateKey: string): string {
3705:    return `D\u0000${detail.bookName}\u0000${detail.bookAuthor}\u0000${dateKey}`;
3706:  }
3707:
3708:  /** 时间线条目 key：类型 + 书名 + 作者 + 起止时间。 */
3709:  private timelineKey(record: ReadTimeRecord): string {
3710:    return `T\u0000${record.bookName}\u0000${record.bookAuthor}\u0000${record.startTime}\u0000${record.endTime}`;
3711:  }
3712:
3713:  /** 最后阅读条目 key：类型 + 书名 + 作者。 */
3714:  private latestKey(record: ReadTimeRecord): string {
3715:    return `L\u0000${record.bookName}\u0000${record.bookAuthor}`;
3716:  }
~~~

选择模式相关函数体（文件 3718-3756 行）：
~~~
3718:  private isInSelectionMode(): boolean {
3719:    return this.selectedKeys.size > 0;
3720:  }
3721:
3722:  private clearSelection(): void {
3723:    this.selectedKeys = new Set<string>();
3724:  }
3725:
3726:  /** 长按单条：进入选择模式并选中该条，对应上游 onEnterSelection。 */
3727:  private enterSelectionWith(key: string): void {
3728:    const next = new Set<string>(this.selectedKeys);
3729:    next.add(key);
3730:    this.selectedKeys = next;
3731:  }
3732:
3733:  /** 选择模式下单击条目切换选中。 */
3734:  private toggleSelectionKey(key: string): void {
3735:    const next = new Set<string>(this.selectedKeys);
3736:    if (next.has(key)) { next.delete(key); } else { next.add(key); }
3737:    this.selectedKeys = next;
3738:  }
3739:
3740:  /** 顶栏返回：优先退选择模式，对应上游 BackHandler(enabled = inSelectionMode)。 */
3741:  private handleReadRecordBack(): void {
3742:    if (this.isInSelectionMode()) { this.clearSelection(); return; }
3743:    this.onBack();
3744:  }
3745:
3746:  /** 点顶栏删除按钮：已勾不再提醒就直接删，否则弹两档确认。 */
3747:  private requestDeleteSelected(): void {
3748:    if (!this.isInSelectionMode()) { return; }
3749:    if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) {
3750:      this.performDeleteSelected();
3751:      return;
3752:    }
3753:    this.skipDeleteConfirmPageDraft = false;
3754:    this.skipDeleteConfirmLongTermDraft = false;
3755:    this.showDeleteConfirm = true;
3756:  }
~~~

confirmDeleteSelected（文件 3759-3768 行）：
~~~
3759:  private async confirmDeleteSelected(): Promise<void> {
3760:    this.showDeleteConfirm = false;
3761:    this.skipDeleteConfirmForPage = this.skipDeleteConfirmPageDraft || this.skipDeleteConfirmLongTermDraft;
3762:    if (this.skipDeleteConfirmLongTermDraft) {
3763:      const context = this.hostContext();
3764:      if (context !== undefined) { await ReadRecordRepository.setSkipDeleteConfirm(context, true); }
3765:      this.skipDeleteConfirm = true;
3766:    }
3767:    await this.performDeleteSelected();
3768:  }
~~~

performDeleteSelected 完整函数体（文件 3771-3802 行）：
~~~
3771:  private async performDeleteSelected(): Promise<void> {
3772:    const context = this.hostContext();
3773:    if (context === undefined) { return; }
3774:    const keys: string[] = [];
3775:    this.selectedKeys.forEach((key: string) => keys.push(key));
3776:    for (const key of keys) {
3777:      const parts = key.split('\u0000');
3778:      if (parts[0] === 'D') {
3779:        const hit = this.details.find((item: ReadRecordDetail) =>
3780:          item.bookName === parts[1] && item.bookAuthor === parts[2] && item.date === parts[3]);
3781:        await ReadRecordRepository.deleteDetailByIdKey(context,
3782:          hit !== undefined ? hit.deviceId : '', parts[1], parts[2], parts[3]);
3783:      } else if (parts[0] === 'T') {
3784:        const startTime = Number(parts[3]);
3785:        const endTime = Number(parts[4]);
3786:        const hit = this.records.find((item: ReadTimeRecord) =>
3787:          item.bookName === parts[1] && item.bookAuthor === parts[2] &&
3788:          item.startTime === startTime && item.endTime === endTime);
3789:        if (hit !== undefined) {
3790:          const session: ReadRecordSession = {
3791:            deviceId: '', bookName: parts[1], bookAuthor: parts[2], bookUrl: hit.bookId,
3792:            startTime: startTime, endTime: endTime, chapterIndex: 0
3793:          };
3794:          await ReadRecordRepository.deleteSessionById(context, session);
3795:        }
3796:      } else if (parts[0] === 'L') {
3797:        await ReadRecordRepository.deleteSummaryByKey(context, parts[1], parts[2]);
3798:      }
3799:    }
3800:    this.clearSelection();
3801:    this.onRecordsChanged();
3802:  }
~~~

### 6.4 三处 LongPressGesture 行号与触发条件

命令：
~~~
grep -n -- 'LongPressGesture' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | awk -F: '$1>=3437 && $1<=4332'
~~~
输出（struct 内命中 3 行）：
~~~
4070:                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
4101:                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
4129:                  .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
~~~
上下文原文：
~~~
4070:                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
4071:                        this.enterSelectionWith(this.aggregateKey(detail, dateKey));
4072:                      }))
4101:                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
4102:                        this.enterSelectionWith(this.timelineKey(record));
4103:                      }))
4129:                  .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
4130:                    this.enterSelectionWith(this.latestKey(record));
4131:                  }))
~~~
单击分支（onClick）原文：
~~~
4067:                      .onClick(() => {
4068:                        if (this.isInSelectionMode()) { this.toggleSelectionKey(this.aggregateKey(detail, dateKey)); }
4069:                      })
4098:                      .onClick(() => {
4099:                        if (this.isInSelectionMode()) { this.toggleSelectionKey(this.timelineKey(record)); }
4100:                      })
4126:                  .onClick(() => {
4127:                    if (this.isInSelectionMode()) { this.toggleSelectionKey(this.latestKey(record)); }
4128:                  })
~~~

### 6.5 struct 范围内 grep 'BookCover'/'Image(' 结果

命令：
~~~
for p in 'BookCover' 'Image('; do echo "--- $p ---"; sed -n '3437,4331p' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | grep -n -- "$p"; done
~~~
输出（struct 范围内）：
~~~
--- BookCover ---
（无命中行）
--- Image( ---
3973:            Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
~~~
计数命令：
~~~
for p in 'BookCover' 'Image('; do n=$(sed -n '3437,4331p' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | grep -c -- "$p"); echo "$p : $n"; done
~~~
输出：
~~~
BookCover : 0
Image( : 1
~~~
全文件 BookCover 命中行（命令：grep -n -- 'BookCover' <file>）：
~~~
7:import { BookCover } from '../components/BookCover';
3388:      // 上游 CoilBookCover width(52.dp)：封面占位与宽度与书架一致
3389:      BookCover({
~~~
（3388、3389 位于 struct 起点 3437 之前。）

### 6.6 grep 'sticky'/'Sticky'/'floating'/'Floating' 结果

命令：
~~~
for p in 'sticky' 'Sticky' 'floating' 'Floating'; do n=$(sed -n '3437,4331p' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | grep -c -- "$p"); echo "$p : $n"; done
~~~
输出（struct 内命中数）：
~~~
sticky : 0
Sticky : 0
floating : 0
Floating : 0
~~~
命中行：未查到。命令与输出同上（grep -c 输出 0）。

### 6.7 grep 'AppTopBar|TopBar' 结果 + 用法

命令：
~~~
for p in 'AppTopBar' 'TopBar'; do n=$(sed -n '3437,4331p' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets | grep -c -- "$p"); echo "$p : $n"; done
grep -nE -- 'AppTopBar|TopBar' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
~~~
struct 内（3437-4331）命中数输出：
~~~
AppTopBar : 0
TopBar : 0
~~~
struct 内命中行：未查到。命令与输出同上。

全文件命中行（输出）：
~~~
9:import { AppTopBar, TopBarBackButton } from '../components/TopBar';
4825:    TopBarBackButton({ onSelect: () => this.onBack() })
4829:    AppTopBar({
4833:      // @BuilderParam 一律箭头包装：直接传方法引用会把 builder 的 this 重绑到 AppTopBar，
~~~
（4825、4829、4833 在 ReadRecordsPage struct 之外；ReadRecordsPage 顶栏为 3964-4004 行的手写 Row/Stack/Image/AppGlyph。）

---

## 7. 采集命令清单（逐条）
- ls -la /n/HarmonyProjects/
- ls -la /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/
- wc -l <各文件>
- grep -n 'DisplayMode' <ReadRecordScreen.kt>
- grep -rn 'enum class DisplayMode' <readRecord 目录>
- sed -n '50,70p' / '57,61p' / '1,120p' / '175,260p' <ReadRecordViewModel.kt 或 ReadRecordScreen.kt>
- grep -n 'displayMode' <ReadRecordViewModel.kt> / <ReadRecordScreen.kt>
- awk 'NR>=A && NR<=B {printf "%d:%s\n", NR, $0}' <file>：范围 175-260、750-800、939-1140、1143-1251、1254-1405、1408-1501、1661-1663、178-195、235-257、366-380、490-600、680-740、98-104、129-140、232-250、345-395、380-392、3437-3530、3698-3800、3800-3810、3960-4060、4060-4140、4325-4340
- grep -n 'renderListByMode|mergeKey|selectionKey|deleteSelectedReadRecords|fun LatestReadItem|fun TimelineSessionItem|fun ReadRecordItem|DeleteDetail|DeleteSession|DeleteRecord|formatDuring' <ReadRecordScreen.kt>
- grep -n 'DeleteDetail|DeleteSession|DeleteRecord|ReadRecordIntent' <ReadRecordViewModel.kt>
- grep -n 'fun deleteDetail|fun deleteSession|fun deleteReadRecord|suspend fun delete' <ReadRecordRepository.kt> / <ReadRecordDao.kt>
- grep -n '^@Component' <ProfileSubPages.ets>
- grep -n 'ReadRecordsPage' <ProfileSubPages.ets>
- grep -n -- <各符号> <ProfileSubPages.ets> | awk -F: '$1>=3437 && $1<=4332'
- for p in ...; do sed -n '3437,4331p' <file> | grep -c -- "$p"; done
- grep -nE -- 'AppTopBar|TopBar' <ProfileSubPages.ets>

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节为第 7 节采集命令清单的汇总入口。）

# 第5项：批处理与合并链路（静态只读采集原文）

采集范围：
- 上游：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt（共 990 行）
- 上游报告类：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordRepairReport.kt（共 13 行）
- 本地：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets（共 1345 行）
- 本地报告接口：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/model/ReadRecord.ets
- 本地界面：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets（共 5105 行）

======================================================================
1) deleteDetail / deleteSession / deleteReadRecord / clearReadRecords
======================================================================

函数定位（命令：grep -n -E 'fun (deleteDetail|deleteSession|deleteReadRecord|clearReadRecords|...)' ...）：
  ReadRecordRepository.kt:490    suspend fun deleteDetail(detail: ReadRecordDetail): Boolean {
  ReadRecordRepository.kt:526    suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean {
  ReadRecordRepository.kt:680    suspend fun deleteReadRecord(record: ReadRecord): Boolean {
  ReadRecordRepository.kt:692    suspend fun clearReadRecords(): Boolean {

--- 1.1 deleteDetail 完整函数体 ReadRecordRepository.kt:490-524 ---
```kotlin
490	    suspend fun deleteDetail(detail: ReadRecordDetail): Boolean {
491	        return database.withTransaction {
492	            val existed = dao.allDetail.any {
493	                it.bookName == detail.bookName && it.bookAuthor == detail.bookAuthor && it.date == detail.date
494	            }
495	            // 聚合详情代表所有设备同一天的阅读，删除时必须同步删除底层阅读时段记录。
496	            val affectedDevices = dao.allSession.asSequence()
497	                .filter {
498	                    it.bookName == detail.bookName &&
499	                        it.bookAuthor == detail.bookAuthor &&
500	                        it.startTime.toDateString() == detail.date
501	                }
502	                .mapTo(linkedSetOf()) { it.deviceId }
503	                .apply { addAll(dao.getReadRecordsByName(detail.bookName, detail.bookAuthor).map { it.deviceId }) }
504	            // 汇总记录可能包含没有时段明细的旧版历史时长。删除前先扣除所有现存
505	            // 时段，只保留这部分真正的历史时长；新版本纯由时段产生的记录应被删除。
506	            val legacyReadTimes = affectedDevices.associateWith { deviceId ->
507	                val record = dao.getReadRecord(deviceId, detail.bookName, detail.bookAuthor)
508	                val sessionTime = dao.getSessionsByBook(deviceId, detail.bookName, detail.bookAuthor)
509	                    .sumOf { it.endTime - it.startTime }
510	                ((record?.readTime ?: 0L) - sessionTime).coerceAtLeast(0L)
511	            }
512	            dao.deleteDetailByNameAndDate(detail.bookName, detail.bookAuthor, detail.date)
513	            affectedDevices.forEach { deviceId ->
514	                dao.deleteSessionsByBookAndDate(deviceId, detail.bookName, detail.bookAuthor, detail.date)
515	                updateReadRecordTotal(
516	                    deviceId,
517	                    detail.bookName,
518	                    detail.bookAuthor,
519	                    legacyReadTimes[deviceId] ?: 0L,
520	                )
521	            }
522	            existed
523	        }
524	    }
```
事实锚点：
- 删除表/行：L512 dao.deleteDetailByNameAndDate(detail.bookName, detail.bookAuthor, detail.date)；L514 dao.deleteSessionsByBookAndDate(deviceId, detail.bookName, detail.bookAuthor, detail.date)；L515-520 updateReadRecordTotal(...)（写 readRecord 汇总行，内部见 ReadRecordRepository.kt:643-678）。
- 删除前取值：L492-494 existed；L496-503 affectedDevices；L506-511 legacyReadTimes。
- 重算调用：L515-520 updateReadRecordTotal；其内部 L649-651 取剩余会话与现有汇总，L653-654 空且 legacyReadTime<=0 时 dao.deleteReadRecord，L656-675 写 readTime/lastRead。
- 返回值：L522 existed（Boolean，L492-494 计算）。

--- 1.2 deleteSession 完整函数体 ReadRecordRepository.kt:526-601 ---
```kotlin
526	    suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean {
527	        return database.withTransaction {
528	            // 时间线展示项可能经过合并或跨设备聚合，优先使用 Room 行 ID 定位真实记录，
529	            // 避免使用展示层的结束时间反查不到底层会话。
530	            val session = if (requestedSession.id > 0L) {
531	                dao.allSession.firstOrNull { it.id == requestedSession.id }
532	            } else {
533	                dao.allSession.firstOrNull {
534	                    it.bookName == requestedSession.bookName &&
535	                        it.bookAuthor == requestedSession.bookAuthor &&
536	                        it.startTime == requestedSession.startTime &&
537	                        it.endTime == requestedSession.endTime &&
538	                        it.words == requestedSession.words
539	                }
540	            } ?: return@withTransaction false
541	            val sessionGroup = dao.allSession
542	                .asSequence()
543	                .filter {
544	                    it.bookName == session.bookName &&
545	                        it.bookAuthor == session.bookAuthor &&
546	                        it.startTime.toDateString() == session.startTime.toDateString()
547	                }
548	                .sortedBy { it.startTime }
549	                .toList()
550	                .let { sessions ->
551	                    val groups = sessions.fold(mutableListOf<MutableList<ReadRecordSession>>()) { groups, current ->
552	                        val previous = groups.lastOrNull()?.lastOrNull()
553	                        if (previous != null && current.startTime - previous.endTime <= CONTINUOUS_READ_SESSION_GAP_MILLIS) {
554	                            groups.last().add(current)
555	                        } else {
556	                            groups.add(mutableListOf(current))
557	                        }
558	                        groups
559	                    }
560	                    groups.firstOrNull { group -> group.any { it.id == session.id } }
561	                        ?: groups.firstOrNull { group ->
562	                            group.any {
563	                                it.startTime == session.startTime &&
564	                                    it.endTime == session.endTime &&
565	                                    it.words == session.words
566	                            }
567	                        }
568	                        .orEmpty()
569	                }
570	            val affectedDevices = sessionGroup.mapTo(linkedSetOf()) { it.deviceId }
571	            val legacyReadTimes = affectedDevices.associateWith { deviceId ->
572	                val record = dao.getReadRecord(deviceId, session.bookName, session.bookAuthor)
573	                val sessionTime = dao.getSessionsByBook(deviceId, session.bookName, session.bookAuthor)
574	                    .sumOf { it.endTime - it.startTime }
575	                ((record?.readTime ?: 0L) - sessionTime).coerceAtLeast(0L)
576	            }
577	            val detailsBeforeDelete = affectedDevices.associateWith { deviceId ->
578	                dao.getDetailsByBook(deviceId, session.bookName, session.bookAuthor)
579	            }
580	            val sessionsBeforeDelete = affectedDevices.associateWith { deviceId ->
581	                dao.getSessionsByBook(deviceId, session.bookName, session.bookAuthor)
582	            }
583	            sessionGroup.forEach { dao.deleteSession(it) }
584	            affectedDevices.forEach { deviceId ->
585	                    rebuildDetailsAfterSessionMutation(
586	                        deviceId,
587	                        session.bookName,
588	                        session.bookAuthor,
589	                        sessionsBeforeDelete[deviceId].orEmpty(),
590	                        detailsBeforeDelete[deviceId].orEmpty(),
591	                    )
592	                    updateReadRecordTotal(
593	                        deviceId,
594	                        session.bookName,
595	                        session.bookAuthor,
596	                        legacyReadTimes[deviceId] ?: 0L,
597	                    )
598	                }
599	            sessionGroup.isNotEmpty()
600	        }
601	    }
```
事实锚点：
- 删除表/行：L583 sessionGroup.forEach { dao.deleteSession(it) }（readRecordSession）；L585-591 rebuildDetailsAfterSessionMutation（写 readRecordDetail）；L592-597 updateReadRecordTotal（写 readRecord 汇总）。
- 重算调用：L585-591 rebuildDetailsAfterSessionMutation（函数体见第2项，ReadRecordRepository.kt:603-635）；L592-597 updateReadRecordTotal。
- 返回值：L599 sessionGroup.isNotEmpty()；L540 定位不到会话时 return@withTransaction false。

--- 1.3 deleteReadRecord 完整函数体 ReadRecordRepository.kt:680-690 ---
```kotlin
680	    suspend fun deleteReadRecord(record: ReadRecord): Boolean {
681	        return database.withTransaction {
682	            val existed = dao.all.any {
683	                it.bookName == record.bookName && it.bookAuthor == record.bookAuthor
684	            }
685	            dao.deleteByName(record.bookName, record.bookAuthor)
686	            dao.deleteDetailByName(record.bookName, record.bookAuthor)
687	            dao.deleteSessionByName(record.bookName, record.bookAuthor)
688	            existed
689	        }
690	    }
```
事实锚点：
- 删除表/行：L685 dao.deleteByName(record.bookName, record.bookAuthor)（readRecord）；L686 dao.deleteDetailByName(...)（readRecordDetail）；L687 dao.deleteSessionByName(...)（readRecordSession）。
- 重算调用：函数体 L680-690 内无重算函数调用。
- 返回值：L688 existed（L682-684 计算）。

--- 1.4 clearReadRecords 完整函数体 ReadRecordRepository.kt:692-700 ---
```kotlin
692	    suspend fun clearReadRecords(): Boolean {
693	        return database.withTransaction {
694	            val existed = dao.all.isNotEmpty() || dao.allDetail.isNotEmpty() || dao.allSession.isNotEmpty()
695	            dao.clearReadRecordSessions()
696	            dao.clearReadRecordDetails()
697	            dao.clearReadRecords()
698	            existed
699	        }
700	    }
```
事实锚点：
- 删除表/行：L695 dao.clearReadRecordSessions()；L696 dao.clearReadRecordDetails()；L697 dao.clearReadRecords()。
- 重算调用：函数体 L692-700 内无重算函数调用。
- 返回值：L698 existed（L694 计算）。

======================================================================
2) rebuildDetailsAfterSessionMutation 完整函数体
======================================================================

ReadRecordRepository.kt:603-635
```kotlin
603	    private suspend fun rebuildDetailsAfterSessionMutation(
604	        deviceId: String,
605	        bookName: String,
606	        bookAuthor: String,
607	        oldSessions: List<ReadRecordSession>,
608	        oldDetails: List<ReadRecordDetail>,
609	    ) {
610	        val newSessions = dao.getSessionsByBook(deviceId, bookName, bookAuthor)
611	        val oldDurations = oldSessions.durationByDate()
612	        val newDurations = newSessions.durationByDate()
613	        val oldWords = oldSessions.wordsByStartDate()
614	        val newWords = newSessions.wordsByStartDate()
615	        val detailsByDate = oldDetails.associateBy { it.date }
616	        val dates = (oldDurations.keys + newDurations.keys + oldDetails.map { it.date }).toSet()
617	        dates.forEach { date ->
618	            val oldDetail = detailsByDate[date]
619	            val legacyTime = ((oldDetail?.readTime ?: 0L) - (oldDurations[date] ?: 0L)).coerceAtLeast(0L)
620	            val legacyWords = ((oldDetail?.readWords ?: 0L) - (oldWords[date] ?: 0L)).coerceAtLeast(0L)
621	            val readTime = legacyTime + (newDurations[date] ?: 0L)
622	            val readWords = legacyWords + (newWords[date] ?: 0L)
623	            if (readTime <= 0L && readWords <= 0L) {
624	                oldDetail?.let { dao.deleteDetail(it) }
625	            } else {
626	                val dayBounds = newSessions.mapNotNull { it.boundsOnDate(date) }
627	                dao.insertDetail((oldDetail ?: ReadRecordDetail(deviceId, bookName, bookAuthor, date)).copy(
628	                    readTime = readTime,
629	                    readWords = readWords,
630	                    firstReadTime = dayBounds.minOfOrNull { it.first } ?: oldDetail?.firstReadTime ?: 0L,
631	                    lastReadTime = dayBounds.maxOfOrNull { it.second } ?: oldDetail?.lastReadTime ?: 0L,
632	                ))
633	            }
634	        }
635	    }
```
函数签名：ReadRecordRepository.kt:603-609 private suspend fun rebuildDetailsAfterSessionMutation(deviceId: String, bookName: String, bookAuthor: String, oldSessions: List<ReadRecordSession>, oldDetails: List<ReadRecordDetail>): Unit（无显式返回类型）。

======================================================================
3) deleteDetail 里"同步删除底层阅读时段记录"的注释与对应代码
======================================================================

注释原文 ReadRecordRepository.kt:495：
```kotlin
495	            // 聚合详情代表所有设备同一天的阅读，删除时必须同步删除底层阅读时段记录。
```
对应代码原文 ReadRecordRepository.kt:496-503、512-521：
```kotlin
496	            val affectedDevices = dao.allSession.asSequence()
497	                .filter {
498	                    it.bookName == detail.bookName &&
499	                        it.bookAuthor == detail.bookAuthor &&
500	                        it.startTime.toDateString() == detail.date
501	                }
502	                .mapTo(linkedSetOf()) { it.deviceId }
503	                .apply { addAll(dao.getReadRecordsByName(detail.bookName, detail.bookAuthor).map { it.deviceId }) }
```
```kotlin
512	            dao.deleteDetailByNameAndDate(detail.bookName, detail.bookAuthor, detail.date)
513	            affectedDevices.forEach { deviceId ->
514	                dao.deleteSessionsByBookAndDate(deviceId, detail.bookName, detail.bookAuthor, detail.date)
515	                updateReadRecordTotal(
516	                    deviceId,
517	                    detail.bookName,
518	                    detail.bookAuthor,
519	                    legacyReadTimes[deviceId] ?: 0L,
520	                )
521	            }
```
相邻注释原文 ReadRecordRepository.kt:504-505：
```kotlin
504	            // 汇总记录可能包含没有时段明细的旧版历史时长。删除前先扣除所有现存
505	            // 时段，只保留这部分真正的历史时长；新版本纯由时段产生的记录应被删除。
```

======================================================================
4) 手动合并链路（三个函数体 + 合并后各字段赋值行）
======================================================================

函数定位（命令：grep -n -E 'fun (mergeIndependentReadRecordsInto|mergeIndependentReadRecords|rebuildMergedDetails)' ...）：
  ReadRecordRepository.kt:703    suspend fun mergeIndependentReadRecordsInto(...)
  ReadRecordRepository.kt:712    private suspend fun mergeIndependentReadRecords(...)
  ReadRecordRepository.kt:748    private suspend fun rebuildMergedDetails(...)

--- 4.1 mergeIndependentReadRecordsInto ReadRecordRepository.kt:702-707 ---
```kotlin
702	    /** 用户主动合并独立阅读记录，累加有效时长并保留旧版历史时长。返回是否实际发生了合并。 */
703	    suspend fun mergeIndependentReadRecordsInto(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean {
704	        return database.withTransaction {
705	            mergeIndependentReadRecords(targetRecord, sourceRecords)
706	        }
707	    }
```
相邻函数 ReadRecordRepository.kt:709-710：
```kotlin
709	    private suspend fun mergeSingleReadRecordInto(targetRecord: ReadRecord, sourceRecord: ReadRecord) =
710	        mergeIndependentReadRecords(targetRecord, listOf(sourceRecord))
```

--- 4.2 mergeIndependentReadRecords ReadRecordRepository.kt:712-746 ---
```kotlin
712	    private suspend fun mergeIndependentReadRecords(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean {
713	        val resolvedTarget = if (targetRecord.deviceId.isBlank()) {
714	            dao.getReadRecordsByName(targetRecord.bookName, targetRecord.bookAuthor).maxByOrNull { it.lastRead }
715	        } else {
716	            dao.getReadRecord(targetRecord.deviceId, targetRecord.bookName, targetRecord.bookAuthor)
717	        }
718	        val targetDeviceId = resolvedTarget?.deviceId ?: targetRecord.deviceId.ifBlank { sourceRecords.firstOrNull()?.deviceId ?: return false }
719	        val target = resolvedTarget ?: targetRecord.copy(deviceId = targetDeviceId, readTime = 0L)
720	        val sources = sourceRecords.mapNotNull { source ->
721	            dao.getReadRecord(source.deviceId, source.bookName, source.bookAuthor)
722	        }.distinctBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
723	            .filterNot { it.deviceId == targetDeviceId && it.bookName == target.bookName && it.bookAuthor == target.bookAuthor }
724	        if (sources.isEmpty()) return false
725	
726	        val targetSessions = dao.getSessionsByBook(targetDeviceId, target.bookName, target.bookAuthor)
727	        val targetDetails = dao.getDetailsByBook(targetDeviceId, target.bookName, target.bookAuthor)
728	        val sourceSessions = sources.associateWith { dao.getSessionsByBook(it.deviceId, it.bookName, it.bookAuthor) }
729	        val sourceDetails = sources.associateWith { dao.getDetailsByBook(it.deviceId, it.bookName, it.bookAuthor) }
730	        val targetLegacy = ReadRecordTimeTotals.legacy(target.readTime, targetSessions.sumOf { it.endTime - it.startTime })
731	        val sourceLegacy = sources.sumOf { source ->
732	            ReadRecordTimeTotals.legacy(source.readTime, sourceSessions.getValue(source).sumOf { it.endTime - it.startTime })
733	        }
734	
735	        rebuildMergedDetails(target, targetDetails, targetSessions, sourceDetails, sourceSessions)
736	        sources.forEach { source ->
737	            sourceSessions.getValue(source).forEach { session ->
738	                dao.updateSession(session.copy(deviceId = targetDeviceId, bookName = target.bookName, bookAuthor = target.bookAuthor))
739	            }
740	            dao.deleteReadRecord(source)
741	        }
742	        dao.deleteDuplicateSessionsByBook(targetDeviceId, target.bookName, target.bookAuthor)
743	        dao.insert(target.copy(lastRead = maxOf(target.lastRead, sources.maxOf { it.lastRead })))
744	        updateReadRecordTotal(targetDeviceId, target.bookName, target.bookAuthor, targetLegacy + sourceLegacy)
745	        return true
746	    }
```
（注：L741 原文行为 dao.deleteReadRecord(source)，上面代码块第 741 行按原文录入；如需逐行核对以 sed -n '736,745p' 为准。）

合并后各字段赋值行（原文）：
- L718 targetDeviceId = resolvedTarget?.deviceId ?: targetRecord.deviceId.ifBlank { sourceRecords.firstOrNull()?.deviceId ?: return false }
- L719 target = resolvedTarget ?: targetRecord.copy(deviceId = targetDeviceId, readTime = 0L)
- L730 targetLegacy = ReadRecordTimeTotals.legacy(target.readTime, targetSessions.sumOf { it.endTime - it.startTime })
- L731-733 sourceLegacy = sources.sumOf { source -> ReadRecordTimeTotals.legacy(source.readTime, sourceSessions.getValue(source).sumOf { it.endTime - it.startTime }) }
- L738 dao.updateSession(session.copy(deviceId = targetDeviceId, bookName = target.bookName, bookAuthor = target.bookAuthor))
- L740 dao.deleteReadRecord(source)
- L742 dao.deleteDuplicateSessionsByBook(targetDeviceId, target.bookName, target.bookAuthor)
- L743 dao.insert(target.copy(lastRead = maxOf(target.lastRead, sources.maxOf { it.lastRead })))
- L744 updateReadRecordTotal(targetDeviceId, target.bookName, target.bookAuthor, targetLegacy + sourceLegacy)
- L745 return true；L718、L724 有 return false。

--- 4.3 rebuildMergedDetails ReadRecordRepository.kt:748-789 ---
```kotlin
748	    private suspend fun rebuildMergedDetails(
749	        target: ReadRecord,
750	        targetDetails: List<ReadRecordDetail>,
751	        targetSessions: List<ReadRecordSession>,
752	        sourceDetails: Map<ReadRecord, List<ReadRecordDetail>>,
753	        sourceSessions: Map<ReadRecord, List<ReadRecordSession>>,
754	    ) {
755	        val allDetails = targetDetails + sourceDetails.values.flatten()
756	        val originalSessions = targetSessions + sourceSessions.values.flatten()
757	        val sessionsByRecord = originalSessions.groupBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
758	        val durationsByRecord = sessionsByRecord.mapValues { it.value.durationByDate() }
759	        val wordsByRecord = sessionsByRecord.mapValues { it.value.wordsByStartDate() }
760	        val normalizedSessions = originalSessions
761	            .map { it.copy(deviceId = target.deviceId, bookName = target.bookName, bookAuthor = target.bookAuthor) }
762	            .distinctBy { listOf(it.bookName, it.bookAuthor, it.startTime, it.endTime, it.words) }
763	        val sessionsByDate = normalizedSessions
764	            .flatMap { session -> session.durationByDate().keys.map { it to session } }
765	            .groupBy({ it.first }, { it.second })
766	        val detailsByDate = allDetails.groupBy { it.date }
767	        dao.deleteDetailsByBook(target.deviceId, target.bookName, target.bookAuthor)
768	        sourceDetails.keys.forEach { dao.deleteDetailsByBook(it.deviceId, it.bookName, it.bookAuthor) }
769	        (sessionsByDate.keys + detailsByDate.keys).forEach { date ->
770	            val sessions = sessionsByDate[date].orEmpty()
771	            val details = detailsByDate[date].orEmpty()
772	            val legacyTime = details.sumOf { detail ->
773	                ReadRecordTimeTotals.legacy(detail.readTime, durationsByRecord[Triple(detail.deviceId, detail.bookName, detail.bookAuthor)]?.get(date) ?: 0L)
774	            }
775	            val legacyWords = details.sumOf { detail ->
776	                (detail.readWords - (wordsByRecord[Triple(detail.deviceId, detail.bookName, detail.bookAuthor)]?.get(date) ?: 0L)).coerceAtLeast(0L)
777	            }
778	            val sessionTime = sessions.sumOf { it.durationByDate()[date] ?: 0L }
779	            val sessionWords = sessions.filter { it.startTime.toDateString() == date }.sumOf { it.words }
780	            if (sessionTime + legacyTime > 0L || sessionWords + legacyWords > 0L) {
781	                dao.insertDetail(ReadRecordDetail(
782	                    deviceId = target.deviceId, bookName = target.bookName, bookAuthor = target.bookAuthor, date = date,
783	                    readTime = sessionTime + legacyTime, readWords = sessionWords + legacyWords,
784	                    firstReadTime = details.map { it.firstReadTime }.filter { it > 0L }.plus(sessions.map { it.startTime }.filter { it > 0L }).minOrNull() ?: 0L,
785	                    lastReadTime = maxOf(details.maxOfOrNull { it.lastReadTime } ?: 0L, sessions.maxOfOrNull { it.endTime } ?: 0L),
786	                ))
787	            }
788	        }
789	    }
```
合并后明细各字段赋值行（原文）：
- L782 deviceId = target.deviceId, bookName = target.bookName, bookAuthor = target.bookAuthor, date = date
- L783 readTime = sessionTime + legacyTime, readWords = sessionWords + legacyWords
- L784 firstReadTime = details.map { it.firstReadTime }.filter { it > 0L }.plus(sessions.map { it.startTime }.filter { it > 0L }).minOrNull() ?: 0L
- L785 lastReadTime = maxOf(details.maxOfOrNull { it.lastReadTime } ?: 0L, sessions.maxOfOrNull { it.endTime } ?: 0L)
- L772-774 legacyTime 取值；L775-777 legacyWords 取值；L778 sessionTime；L779 sessionWords。

======================================================================
5) 扫描与修复 + ReadRecordRepairReport 字段 + 扫描问题类别
======================================================================

函数定位（命令：grep -n -E 'fun (scanReadRecordIssues|repairDuplicateSessions|repairReadRecordIdentities)' ...）：
  ReadRecordRepository.kt:792    suspend fun repairDuplicateSessions(): Int {
  ReadRecordRepository.kt:869    suspend fun repairReadRecordIdentities(): ReadRecordRepairReport {
  ReadRecordRepository.kt:930    suspend fun scanReadRecordIssues(): ReadRecordRepairReport {

--- 5.1 repairDuplicateSessions ReadRecordRepository.kt:791-819 ---
```kotlin
791	    /** 清理字段完全相同的阅读时段记录，并根据剩余记录重建汇总记录。 */
792	    suspend fun repairDuplicateSessions(): Int {
793	        return database.withTransaction {
794	            val sessionsBefore = dao.allSession
795	            val recordsBefore = dao.all.associateBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
796	            val detailsBefore = dao.allDetail.groupBy { Triple(it.deviceId, it.bookName, it.bookAuthor) }
797	            val affectedKeys = sessionsBefore
798	                .map { Triple(it.deviceId, it.bookName, it.bookAuthor) }
799	                .toSet()
800	            dao.deleteDuplicateSessions()
801	            affectedKeys.forEach { (deviceId, bookName, bookAuthor) ->
802	                val oldSessions = sessionsBefore.filter {
803	                    it.deviceId == deviceId && it.bookName == bookName && it.bookAuthor == bookAuthor
804	                }
805	                val legacyReadTime = recordsBefore[Triple(deviceId, bookName, bookAuthor)]?.let {
806	                    ReadRecordTimeTotals.legacy(it.readTime, oldSessions.sumOf { session -> session.endTime - session.startTime })
807	                } ?: 0L
808	                updateReadRecordTotal(deviceId, bookName, bookAuthor, legacyReadTime)
809	                rebuildDetailsAfterSessionRepair(
810	                    deviceId,
811	                    bookName,
812	                    bookAuthor,
813	                    oldSessions,
814	                    detailsBefore[Triple(deviceId, bookName, bookAuthor)].orEmpty(),
815	                )
816	            }
817	            return@withTransaction sessionsBefore.size - dao.allSession.size
818	        }
819	    }
```
辅助函数 rebuildDetailsAfterSessionRepair ReadRecordRepository.kt:821-866：
```kotlin
821	    private suspend fun rebuildDetailsAfterSessionRepair(
822	        deviceId: String,
823	        bookName: String,
824	        bookAuthor: String,
825	        oldSessions: List<ReadRecordSession>,
826	        oldDetails: List<ReadRecordDetail>,
827	    ) {
828	        val newSessions = dao.getSessionsByBook(deviceId, bookName, bookAuthor)
829	        val oldSessionsByDate = oldSessions.durationByDate()
830	        val newSessionsByDate = newSessions.durationByDate()
831	        val oldWordsByDate = oldSessions.wordsByStartDate()
832	        val newWordsByDate = newSessions.wordsByStartDate()
833	        val detailsByDate = oldDetails.associateBy { it.date }
834	        val dates = (oldSessionsByDate.keys + newSessionsByDate.keys + detailsByDate.keys)
835	        dates.forEach { date ->
836	            val oldDetail = detailsByDate[date]
837	            val oldSessionTime = oldSessionsByDate[date] ?: 0L
838	            val oldSessionWords = oldWordsByDate[date] ?: 0L
839	            val legacyTime = oldDetail?.let { (it.readTime - oldSessionTime).coerceAtLeast(0L) } ?: 0L
840	            val legacyWords = oldDetail?.let { (it.readWords - oldSessionWords).coerceAtLeast(0L) } ?: 0L
841	            val readTime = (newSessionsByDate[date] ?: 0L) + legacyTime
842	            val readWords = (newWordsByDate[date] ?: 0L) + legacyWords
843	            val sessions = newSessions.filter { it.startTime.toDateString() == date }
844	            if (readTime <= 0L && readWords <= 0L) {
845	                oldDetail?.let { dao.deleteDetail(it) }
846	            } else {
847	                dao.insertDetail((oldDetail ?: ReadRecordDetail(
848	                    deviceId = deviceId,
849	                    bookName = bookName,
850	                    bookAuthor = bookAuthor,
851	                    date = date,
852	                )).copy(
853	                    readTime = readTime,
854	                    readWords = readWords,
855	                    firstReadTime = listOfNotNull(
856	                        oldDetail?.firstReadTime?.takeIf { it > 0L },
857	                        sessions.map { it.startTime }.filter { it > 0L }.minOrNull(),
858	                    ).minOrNull() ?: 0L,
859	                    lastReadTime = maxOf(
860	                        oldDetail?.lastReadTime ?: 0L,
861	                        sessions.maxOfOrNull { it.endTime } ?: 0L,
862	                    ),
863	                ))
864	            }
865	        }
866	    }
```

--- 5.2 repairReadRecordIdentities ReadRecordRepository.kt:868-927 ---
```kotlin
868	    /** 规范化书名/作者，并同步合并汇总、日期详情和阅读时段记录中的碰撞记录。 */
869	    suspend fun repairReadRecordIdentities(): ReadRecordRepairReport {
870	        return database.withTransaction {
871	            var merged = 0
872	            var normalized = 0
873	            var exceptions = 0
874	            dao.all.forEach { record ->
875	                val name = ReadRecordIdentity.bookName(record.bookName)
876	                val author = ReadRecordIdentity.author(record.bookAuthor)
877	                if (name != record.bookName || author != record.bookAuthor) {
878	                    runCatching {
879	                        mergeIndependentReadRecordsInto(ReadRecord(record.deviceId, name, author), listOf(record))
880	                        merged++
881	                        normalized++
882	                    }.onFailure { exceptions++ }
883	                }
884	            }
885	            dao.allDetail.forEach { detail ->
886	                val normalized = detail.copy(
887	                    bookName = ReadRecordIdentity.bookName(detail.bookName),
888	                    bookAuthor = ReadRecordIdentity.author(detail.bookAuthor),
889	                )
890	                if (normalized.bookName != detail.bookName || normalized.bookAuthor != detail.bookAuthor) {
891	                    val existing = dao.getDetail(normalized.deviceId, normalized.bookName, normalized.bookAuthor, normalized.date)
892	                    if (existing == null) dao.insertDetail(normalized)
893	                    else dao.insertDetail(existing.copy(
894	                        readTime = existing.readTime + detail.readTime,
895	                        readWords = existing.readWords + detail.readWords,
896	                        firstReadTime = minPositive(existing.firstReadTime, detail.firstReadTime),
897	                        lastReadTime = max(existing.lastReadTime, detail.lastReadTime),
898	                    ))
899	                    dao.deleteDetail(detail)
900	                }
901	            }
902	            dao.allSession.forEach { session ->
903	                val normalized = session.copy(
904	                    bookName = ReadRecordIdentity.bookName(session.bookName),
905	                    bookAuthor = ReadRecordIdentity.author(session.bookAuthor),
906	                )
907	                if (normalized.bookName != session.bookName || normalized.bookAuthor != session.bookAuthor) {
908	                    val collision = dao.getSession(
909	                        normalized.deviceId,
910	                        normalized.bookName,
911	                        normalized.bookAuthor,
912	                        normalized.bookUrl,
913	                        normalized.startTime,
914	                        normalized.endTime,
915	                        normalized.words,
916	                    )
917	                    if (collision == null) dao.updateSession(normalized) else dao.deleteSession(session)
918	                }
919	            }
920	            dao.deleteDuplicateSessions()
921	            return@withTransaction ReadRecordRepairReport(
922	                mergedCount = merged,
923	                exceptionCount = exceptions,
924	                normalizedRecordCount = normalized,
925	            )
926	        }
927	    }
```
minPositive 定义 ReadRecordRepository.kt:637-641：
```kotlin
637	    private fun minPositive(left: Long, right: Long): Long = when {
638	        left <= 0L -> right
639	        right <= 0L -> left
640	        else -> min(left, right)
641	    }
```

--- 5.3 scanReadRecordIssues ReadRecordRepository.kt:929-952 ---
```kotlin
929	    /** 只读扫描阅读记录问题，不修改数据库；结果用于展示可修复项数量。 */
930	    suspend fun scanReadRecordIssues(): ReadRecordRepairReport {
931	        val records = dao.all
932	        val details = dao.allDetail
933	        val sessions = dao.allSession
934	        val duplicateSessions = sessions.size - sessions.distinctBy {
935	            listOf(it.deviceId, it.bookName, it.bookAuthor, it.startTime, it.endTime, it.words)
936	        }.size
937	        val duplicateRecords = records.size - records.distinctBy {
938	            listOf(it.deviceId, ReadRecordIdentity.bookName(it.bookName), ReadRecordIdentity.author(it.bookAuthor))
939	        }.size
940	        val duplicateDetails = details.size - details.distinctBy {
941	            listOf(it.deviceId, ReadRecordIdentity.bookName(it.bookName), ReadRecordIdentity.author(it.bookAuthor), it.date)
942	        }.size
943	        val normalized = records.count {
944	            it.bookName != ReadRecordIdentity.bookName(it.bookName) ||
945	                it.bookAuthor != ReadRecordIdentity.author(it.bookAuthor)
946	        }
947	        return ReadRecordRepairReport(
948	            duplicateSessionCount = duplicateSessions,
949	            mergedCount = duplicateRecords + duplicateDetails,
950	            normalizedRecordCount = normalized,
951	        )
952	    }
```

扫描能查出的问题类别（逐类列名与行号）：
- 类别变量 duplicateSessions（L934-936）：distinctBy 列 = (deviceId, bookName, bookAuthor, startTime, endTime, words)，L935。
- 类别变量 duplicateRecords（L937-939）：distinctBy 列 = (deviceId, ReadRecordIdentity.bookName(bookName), ReadRecordIdentity.author(bookAuthor))，L938。
- 类别变量 duplicateDetails（L940-942）：distinctBy 列 = (deviceId, ReadRecordIdentity.bookName(bookName), ReadRecordIdentity.author(bookAuthor), date)，L941。
- 类别变量 normalized（L943-946）：比较列 = bookName != ReadRecordIdentity.bookName(bookName) 或 bookAuthor != ReadRecordIdentity.author(bookAuthor)，L944-945。
- 报告赋值行：L948 duplicateSessionCount = duplicateSessions；L949 mergedCount = duplicateRecords + duplicateDetails；L950 normalizedRecordCount = normalized。

--- 5.4 上游 ReadRecordRepairReport 完整字段定义 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordRepairReport.kt:1-13 ---
```kotlin
 1	package io.legado.app.data.entities.readRecord
 2	
 3	/** 阅读记录问题扫描或修复后的汇总结果。 */
 4	data class ReadRecordRepairReport(
 5	    /** 扫描时为发现的可合并重复项数量，修复时为实际合并的记录数量。 */
 6	    val mergedCount: Int = 0,
 7	    /** 处理过程中发生异常的记录数量。 */
 8	    val exceptionCount: Int = 0,
 9	    /** 扫描时为发现的字段重复阅读时段记录数，修复时为实际删除的重复记录数。 */
10	    val duplicateSessionCount: Int = 0,
11	    /** 被规范化书名或作者字段的记录数量。 */
12	    val normalizedRecordCount: Int = 0,
13	)
```
字段名与类型：mergedCount: Int（L6）、exceptionCount: Int（L8）、duplicateSessionCount: Int（L10）、normalizedRecordCount: Int（L12）；四字段默认值均为 0。

======================================================================
6) 本地 ETS 对照 + 上游函数在Local的grep结果
======================================================================

--- 6.1 deleteSessionsAndRebuild ReadRecordRepository.ets:402-419 ---
```typescript
402	  /** 删会话行并按剩余会话整体重算明细与汇总；会话是权威源，删派生行会被重算写回。 */
403	  private static async deleteSessionsAndRebuild(
404	    context: Context, sql: string, args: relationalStore.ValueType[]
405	  ): Promise<void> {
406	    await ReadRecordRepository.saveQueue;
407	    const store = await RdbStore.getStore(context);
408	    await RdbSchema.ensure(store);
409	    store.beginTransaction();
410	    try {
411	      await store.executeSql(sql, args);
412	      store.commit();
413	    } catch (error) {
414	      store.rollBack();
415	      throw new Error(`删除阅读记录失败：${(error as Error).message}`);
416	    }
417	    const sessions = await ReadRecordRepository.loadSessions(context);
418	    await ReadRecordRepository.rebuildDetailsAndSummaries(context, sessions);
419	  }
```

--- 6.2 deleteSessionById ReadRecordRepository.ets:421-426 ---
```typescript
421	  /** 单条删除：时间线条目按会话复合键定位。 */
422	  static async deleteSessionById(context: Context, session: ReadRecordSession): Promise<void> {
423	    await ReadRecordRepository.deleteSessionsAndRebuild(context, ReadRecordRepository.deleteSessionByExactKey, [
424	      session.bookName, session.bookAuthor, session.bookUrl, session.startTime, session.endTime
425	    ]);
426	  }
```

--- 6.3 deleteDetailByIdKey ReadRecordRepository.ets:428-435 ---
```typescript
428	  /** 单条删除：汇总条目按（设备, 书名, 作者, 日期）删该日的底层会话。 */
429	  static async deleteDetailByIdKey(
430	    context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string
431	  ): Promise<void> {
432	    await ReadRecordRepository.deleteSessionsAndRebuild(context, ReadRecordRepository.deleteSessionsByBookAndDate, [
433	      deviceId, bookName, bookAuthor, date
434	    ]);
435	  }
```

--- 6.4 deleteSummaryByKey ReadRecordRepository.ets:437-442 ---
```typescript
437	  /** 单条删除：最后阅读条目按（书名, 作者）删这本书的全部会话。 */
438	  static async deleteSummaryByKey(context: Context, bookName: string, bookAuthor: string): Promise<void> {
439	    await ReadRecordRepository.deleteSessionsAndRebuild(context, ReadRecordRepository.deleteSessionsByBook, [
440	      bookName, bookAuthor
441	    ]);
442	  }
```

删除用 SQL 原文 ReadRecordRepository.ets:67-86：
```typescript
67	  private static readonly deleteSessions: string = 'DELETE FROM `readRecordSession`';
68	  private static readonly deleteDetails: string = 'DELETE FROM `readRecordDetail`';
69	  private static readonly deleteSummaries: string = 'DELETE FROM `readRecord`';
70	  private static readonly deleteSessionsByBook: string =
71	    'DELETE FROM `readRecordSession` WHERE `bookName` = ? AND `bookAuthor` = ?';
72	  private static readonly deleteDetailsByBook: string =
73	    'DELETE FROM `readRecordDetail` WHERE `bookName` = ? AND `bookAuthor` = ?';
74	  private static readonly deleteSummaryByBook: string =
75	    'DELETE FROM `readRecord` WHERE `bookName` = ? AND `bookAuthor` = ?';
76	  /** 按会话的完整复合键删一条会话（选择模式的时间线条目）。 */
77	  private static readonly deleteSessionByExactKey: string =
78	    'DELETE FROM `readRecordSession` WHERE `bookName` = ? AND `bookAuthor` = ? ' +
79	    'AND `bookUrl` = ? AND `startTime` = ? AND `endTime` = ?';
80	  /**
81	   * 按「设备 + 书名 + 作者 + 自然日」删该日的会话（选择模式的汇总条目）。
82	   * 日期口径与上游 ReadRecordDao.kt:355-366 一致：用 localtime 把 startTime 转成 yyyy-MM-dd 后比较。
83	   */
84	  private static readonly deleteSessionsByBookAndDate: string =
85	    'DELETE FROM `readRecordSession` WHERE `deviceId` = ? AND `bookName` = ? AND `bookAuthor` = ? ' +
86	    "AND STRFTIME('%Y-%m-%d', datetime(`startTime` / 1000, 'unixepoch', 'localtime')) = ?";
```

--- 6.5 scanIssues ReadRecordRepository.ets:969-1038 ---
```typescript
969	  /**
970	   * 只读扫描问题，不改数据，对应上游 scanReadRecordIssues。
971	   *
972	   * 检查三项：重复的阅读时段、书名/作者写法不规范、明细与会话不一致。
973	   */
974	  static async scanIssues(context: Context): Promise<ReadRecordRepairReport> {
975	    const sessions = await ReadRecordRepository.loadSessions(context);
976	    const seen: Set<string> = new Set<string>();
977	    let duplicateSessionCount = 0;
978	    let normalizedRecordCount = 0;
979	    for (const session of sessions) {
980	      const key = `${session.bookName}\u0000${session.bookAuthor}\u0000${session.bookUrl}\u0000` +
981	        `${session.startTime}\u0000${session.endTime}`;
982	      if (seen.has(key)) {
983	        duplicateSessionCount += 1;
984	      } else {
985	        seen.add(key);
986	      }
987	      if (session.bookName !== ReadRecordRepository.normalizeIdentity(session.bookName) ||
988	        session.bookAuthor !== ReadRecordRepository.normalizeIdentity(session.bookAuthor)) {
989	        normalizedRecordCount += 1;
990	      }
991	    }
992	    const expectedSummaryTime: Map<string, number> = new Map<string, number>();
993	    const expectedSummaryLastRead: Map<string, number> = new Map<string, number>();
994	    const expectedDetailTime: Map<string, number> = new Map<string, number>();
995	    for (const session of sessions) {
996	      const summaryKey = `${session.bookName}\u0000${session.bookAuthor}`;
997	      expectedSummaryTime.set(summaryKey,
998	        (expectedSummaryTime.get(summaryKey) ?? 0) + (session.endTime - session.startTime));
999	      expectedSummaryLastRead.set(summaryKey,
1000	        Math.max(expectedSummaryLastRead.get(summaryKey) ?? 0, session.endTime));
1001	      const segments = ReadRecordRepository.splitByDate(session);
1002	      for (const date of segments.keys()) {
1003	        const detailKey = `${session.bookName}\u0000${session.bookAuthor}\u0000${date}`;
1004	        expectedDetailTime.set(detailKey,
1005	          (expectedDetailTime.get(detailKey) ?? 0) + (segments.get(date) ?? 0));
1006	      }
1007	    }
1008	    const summaries = await ReadRecordRepository.loadSummaries(context);
1009	    const actualSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
1010	    for (const summary of summaries) {
1011	      actualSummaries.set(`${summary.bookName}\u0000${summary.bookAuthor}`, summary);
1012	    }
1013	    const summaryKeys: Set<string> = new Set<string>();
1014	    for (const key of expectedSummaryTime.keys()) { summaryKeys.add(key); }
1015	    for (const key of actualSummaries.keys()) { summaryKeys.add(key); }
1016	    let mergedCount = 0;
1017	    for (const key of summaryKeys) {
1018	      const summary = actualSummaries.get(key);
1019	      if (summary === undefined || summary.readTime !== (expectedSummaryTime.get(key) ?? 0) ||
1020	        summary.lastRead !== (expectedSummaryLastRead.get(key) ?? 0)) { mergedCount += 1; }
1021	    }
1022	    const details = await ReadRecordRepository.loadDetails(context);
1023	    const actualDetailTime: Map<string, number> = new Map<string, number>();
1024	    for (const detail of details) {
1025	      actualDetailTime.set(`${detail.bookName}\u0000${detail.bookAuthor}\u0000${detail.date}`, detail.readTime);
1026	    }
1027	    const detailKeys: Set<string> = new Set<string>();
1028	    for (const key of expectedDetailTime.keys()) { detailKeys.add(key); }
1029	    for (const key of actualDetailTime.keys()) { detailKeys.add(key); }
1030	    for (const key of detailKeys) {
1031	      if ((actualDetailTime.get(key) ?? 0) !== (expectedDetailTime.get(key) ?? 0)) { mergedCount += 1; }
1032	    }
1033	    return {
1034	      duplicateSessionCount: duplicateSessionCount,
1035	      mergedCount: mergedCount,
1036	      normalizedRecordCount: normalizedRecordCount
1037	    };
1038	  }
```

--- 6.6 repair ReadRecordRepository.ets:1040-1071 ---
```typescript
1040	  /**
1041	   * 修复阅读记录，对应上游 repairReadRecordIdentities。
1042	   *
1043	   * 实际动作：规范化书名/作者、删除重复会话、按会话重算明细与汇总。
1044	   * 因为明细与汇总都是派生数据，重算一步就能修掉大部分偏差。
1045	   */
1046	  static async repair(context: Context): Promise<ReadRecordRepairReport> {
1047	    const report = await ReadRecordRepository.scanIssues(context);
1048	    const sessions = await ReadRecordRepository.loadSessions(context);
1049	    const seen: Set<string> = new Set<string>();
1050	    const normalized: ReadRecordSession[] = [];
1051	    for (const session of sessions) {
1052	      const item: ReadRecordSession = {
1053	        deviceId: session.deviceId,
1054	        bookName: ReadRecordRepository.normalizeIdentity(session.bookName),
1055	        bookAuthor: ReadRecordRepository.normalizeIdentity(session.bookAuthor),
1056	        bookUrl: session.bookUrl,
1057	        startTime: session.startTime,
1058	        endTime: session.endTime,
1059	        chapterIndex: session.chapterIndex
1060	      };
1061	      const key = `${item.bookName}\u0000${item.bookAuthor}\u0000${item.bookUrl}\u0000` +
1062	        `${item.startTime}\u0000${item.endTime}`;
1063	      if (seen.has(key)) { continue; }
1064	      seen.add(key);
1065	      normalized.push(item);
1066	    }
1067	    normalized.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
1068	    await ReadRecordRepository.replaceSessions(context, normalized);
1069	    await ReadRecordRepository.rebuildDetailsAndSummaries(context, normalized);
1070	    return report;
1071	  }
```

--- 6.7 mergeReadRecords ReadRecordRepository.ets:846-871 ---
```typescript
846	  /**
847	   * 把 sources 的会话整体改判为 target 的（书名，作者），再按会话重算派生表。
848	   * 会话是唯一权威源，绝不把 readTime 直接相加（上游 mergeIndependentReadRecords 同口径）。
849	   */
850	  static async mergeReadRecords(context: Context, target: ReadRecordSummary,
851	    sources: ReadRecordSummary[]): Promise<void> {
852	    if (sources.length === 0) { return; }
853	    await ReadRecordRepository.saveQueue;
854	    const sourceKeys: Set<string> = new Set<string>();
855	    for (const source of sources) {
856	      sourceKeys.add(`${source.bookName}\u0000${source.bookAuthor}`);
857	    }
858	    const sessions = await ReadRecordRepository.loadSessions(context);
859	    const merged: ReadRecordSession[] = sessions.map((item: ReadRecordSession) => {
860	      if (sourceKeys.has(`${item.bookName}\u0000${item.bookAuthor}`)) {
861	        return {
862	          deviceId: item.deviceId, bookName: target.bookName, bookAuthor: target.bookAuthor,
863	          bookUrl: item.bookUrl, startTime: item.startTime, endTime: item.endTime,
864	          chapterIndex: item.chapterIndex
865	        };
866	      }
867	      return item;
868	    });
869	    await ReadRecordRepository.replaceSessions(context, merged);
870	    await ReadRecordRepository.rebuildDetailsAndSummaries(context, merged);
871	  }
```
合并后字段赋值行：L862 deviceId: item.deviceId, bookName: target.bookName, bookAuthor: target.bookAuthor；L863 bookUrl: item.bookUrl, startTime: item.startTime, endTime: item.endTime；L864 chapterIndex: item.chapterIndex。

--- 6.8 本地 ReadRecordRepairReport 字段定义 /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/model/ReadRecord.ets:56-64 ---
```typescript
56	/** 阅读记录修复报告，对应上游 ReadRecordRepairReport。 */
57	export interface ReadRecordRepairReport {
58	  /** 重复的阅读时段条数。 */
59	  duplicateSessionCount: number;
60	  /** 因书名/作者写法不一致而被合并的条数。 */
61	  mergedCount: number;
62	  /** 书名或作者需要规范化的条数。 */
63	  normalizedRecordCount: number;
64	}
```
字段名与类型：duplicateSessionCount: number（L59）、mergedCount: number（L61）、normalizedRecordCount: number（L63）。

--- 6.9 上游函数名在本地 ETS 源码的 grep 输出 ---

命令：for name in deleteDetail deleteSession deleteReadRecord clearReadRecords rebuildDetailsAfterSessionMutation mergeIndependentReadRecordsInto mergeIndependentReadRecords rebuildMergedDetails repairDuplicateSessions repairReadRecordIdentities scanReadRecordIssues; do grep -rn "$name" /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets; done

完整输出（逐函数名）：
- deleteDetail：
  ReadRecordRepository.ets:68,72,429,694,936,960,1188；ProfileSubPages.ets:3781（原文见上文 6.3 / SQL 常量）
- deleteSession：
  ReadRecordRepository.ets:67,70,77,84,403,422,423,432,439,795,935,959,1181,1335；ProfileSubPages.ets:3794
- deleteReadRecord：
  ReadRecordRepository.ets:946   * 删除指定书籍的全部阅读记录，对应上游 deleteReadRecord。
- clearReadRecords：
  ReadRecordRepository.ets:932    // 三张表一起清，放在一个事务里：上游 clearReadRecords 同样是事务内清三表
- rebuildDetailsAfterSessionMutation：本地零命中（grep 输出为空）
- mergeIndependentReadRecordsInto：本地零命中（grep 输出为空）
- mergeIndependentReadRecords：
  ReadRecordRepository.ets:848   * 会话是唯一权威源，绝不把 readTime 直接相加（上游 mergeIndependentReadRecords 同口径）。
- rebuildMergedDetails：本地零命中（grep 输出为空）
- repairDuplicateSessions：本地零命中（grep 输出为空）
- repairReadRecordIdentities：
  ReadRecordRepository.ets:1041   * 修复阅读记录，对应上游 repairReadRecordIdentities。
- scanReadRecordIssues：
  ReadRecordRepository.ets:970   * 只读扫描问题，不改数据，对应上游 scanReadRecordIssues。

命令：grep -rn 'exceptionCount' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ 2>&1; echo "exit=$?"
输出：exit=1（无匹配行）
对照上游字段 ReadRecordRepairReport.kt:8：val exceptionCount: Int = 0

======================================================================
7) 本地界面 ReadRecordsPage 相关
======================================================================

文件：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
struct 定义：ProfileSubPages.ets:3438 export struct ReadRecordsPage {

--- 7.1 "合并同名记录" 字样 grep ---
命令：grep -rn '合并同名记录' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ 2>&1
输出：未查到（exit=1，无匹配行）
命令：grep -rn '合并同名记录' /n/HarmonyProjects/legado-with-MD3/app/src/main/java 2>&1 | head
输出：无匹配行

含"合并"字样的本地命中行（命令：grep -n -E '合并|同名|mergeReadRecords|loadMergeCandidates|alias|clearAliasDecisions|阅读总览|归属决定' ProfileSubPages.ets）：
  3480  /** 合并对话框：目标汇总行、候选、多选集合与搜索词。 */
  3814  /** 打开合并对话框：以最后阅读视图点中的那条为目标取候选。 */
  3826  const candidates = await ReadRecordRepository.loadMergeCandidates(context, target);
  3852  /** 确认合并：把勾选的候选会话改判到目标，再通知 Index 重读三表。 */
  3860  await ReadRecordRepository.mergeReadRecords(context, target, sources);
  3866  /** 清除归属决定：清掉 openBook 时「合并还是保留」记住的选择。 */
  3867  private clearAliasDecisions(): void {
  3869  if (context !== undefined) { ReadRecordRepository.clearAliasDecisions(context); }
  4118  Text('合并').fontSize(12).fontColor(this.themeColorAccent)
  4183  /** 合并阅读记录：顶部搜索、候选多选、无候选提示。 */
  4187  Text('合并阅读记录').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
  4196  Text('没有可合并的候选').fontSize(14).fontColor(this.themeColorTextTertiary)
  4221  Text('合并').fontSize(16).fontColor('#FFFFFF').textAlign(TextAlign.Center)
  4325  ReadRecordOptionRow({ icon: 'profileRefresh', title: '清除归属决定', detail: '重新询问作者为空的旧记录归属',

--- 7.2 进入行号（按钮 → 对话框） ---
状态位 ProfileSubPages.ets:3481-3485：
```typescript
3481	  @State showMergeSheet: boolean = false;
3482	  @State mergeTarget: ReadRecordSummary | undefined = undefined;
3483	  @State mergeCandidates: ReadRecordSummary[] = [];
3484	  @State mergeSelectedKeys: Set<string> = new Set<string>();
3485	  @State mergeSearchQuery: string = '';
```
入口按钮 ProfileSubPages.ets:4118-4120：
```typescript
4118	                    Text('合并').fontSize(12).fontColor(this.themeColorAccent)
4119	                      .padding({ left: 10, right: 2 })
4120	                      .onClick(() => { this.openMergeSheetForRecord(record); })
```
打开对话框 ProfileSubPages.ets:3814-3833：
```typescript
3814	  /** 打开合并对话框：以最后阅读视图点中的那条为目标取候选。 */
3815	  private async openMergeSheetForRecord(record: ReadTimeRecord): Promise<void> {
3816	    const context = this.hostContext();
3817	    if (context === undefined) { return; }
3818	    let target: ReadRecordSummary | undefined = this.summaries.find((item: ReadRecordSummary) =>
3819	      item.bookName === record.bookName && item.bookAuthor === record.bookAuthor);
3820	    if (target === undefined) {
3821	      target = {
3822	        deviceId: '', bookName: record.bookName, bookAuthor: record.bookAuthor,
3823	        readTime: 0, lastRead: 0
3824	      };
3825	    }
3826	    const candidates = await ReadRecordRepository.loadMergeCandidates(context, target);
3827	    this.mergeTarget = target;
3828	    this.mergeCandidates = candidates;
3829	    this.mergeSelectedKeys = new Set<string>();
3830	    this.mergeSearchQuery = '';
3831	    this.showActionsSheet = false;
3832	    this.showMergeSheet = true;
3833	  }
```
Sheet 挂载/profile 行 ProfileSubPages.ets:4142、4149、4176：
  4142  .bindSheet(this.showActionsSheet || this.showCalendarSheet || this.showClearConfirm || this.showDeleteConfirm || this.showMergeSheet, this.ReadRecordSheetContent(), {
  4149  this.showClearConfirm = false; this.showDeleteConfirm = false; this.showMergeSheet = false;
  4176  if (this.showMergeSheet) { this.ReadRecordMergeSheet() }

--- 7.3 对话文案原文 ProfileSubPages.ets:4183-4226 ---
```typescript
4183	  /** 合并阅读记录：顶部搜索、候选多选、无候选提示。 */
4184	  @Builder
4185	  private ReadRecordMergeSheet() {
4186	    Column() {
4187	      Text('合并阅读记录').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
4188	        .width('100%').textAlign(TextAlign.Center).padding({ top: 20 })
4189	      Text('把勾选的记录并入目标书籍，按阅读会话重算，不直接相加时长。')
4190	        .fontSize(13).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Center)
4191	        .padding({ left: 24, right: 24, top: 8, bottom: 14 })
4192	      TextInput({ text: this.mergeSearchQuery, placeholder: '按书名或作者搜索候选' })
4193	        .width('calc(100% - 48vp)').height(44).margin({ bottom: 8 })
4194	        .onChange((value: string) => { this.mergeSearchQuery = value; })
4195	      if (this.getFilteredMergeCandidates().length === 0) {
4196	        Text('没有可合并的候选').fontSize(14).fontColor(this.themeColorTextTertiary)
4197	          .width('100%').textAlign(TextAlign.Center).padding({ top: 28, bottom: 28 })
4198	      } else {
4199	        Scroll() {
4200	          Column() {
4201	            ForEach(this.getFilteredMergeCandidates(), (item: ReadRecordSummary) => {
4202	              Row() {
4203	                Column() {
4204	                  Text(item.bookName).fontSize(15).fontColor(this.themeColorTextPrimary)
4205	                  Text(item.bookAuthor.length > 0 ? item.bookAuthor : '（作者为空）')
4206	                    .fontSize(12).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
4207	                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
4208	                Text(this.mergeSelectedKeys.has(this.mergeCandidateKey(item)) ? '已选' : '选择')
4209	                  .fontSize(13).fontColor(this.themeColorAccent)
4210	              }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 8 })
4211	                .backgroundColor(this.mergeSelectedKeys.has(this.mergeCandidateKey(item)) ? '#48577D' : Color.Transparent)
4212	                .onClick(() => this.toggleMergeCandidate(this.mergeCandidateKey(item)))
4213	            }, (item: ReadRecordSummary) => `${this.mergeCandidateKey(item)}-${this.mergeSelectedKeys.has(this.mergeCandidateKey(item))}`)
4214	          }.width('100%')
4215	        }.edgeEffect(EdgeEffect.None).height(240).scrollBar(BarState.Off)
4216	      }
4217	      Row() {
4218	        Text('取消').fontSize(16).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
4219	          .layoutWeight(1).height(48).backgroundColor('#23242C').borderRadius(24)
4220	          .onClick(() => this.showMergeSheet = false)
4221	        Text('合并').fontSize(16).fontColor('#FFFFFF').textAlign(TextAlign.Center)
4222	          .layoutWeight(1).height(48).backgroundColor(this.themeColorAccent).borderRadius(24).margin({ left: 12 })
4223	          .onClick(() => { this.confirmMerge(); })
4224	      }.width('100%').padding({ left: 28, right: 28, top: 12, bottom: 24 })
4225	    }.backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
4226	  }
```
确认调用方法 ProfileSubPages.ets:3852-3864：
```typescript
3852	  /** 确认合并：把勾选的候选会话改判到目标，再通知 Index 重读三表。 */
3853	  private async confirmMerge(): Promise<void> {
3854	    const context = this.hostContext();
3855	    const target = this.mergeTarget;
3856	    if (context === undefined || target === undefined) { return; }
3857	    const sources = this.mergeCandidates.filter((item: ReadRecordSummary) =>
3858	      this.mergeSelectedKeys.has(this.mergeCandidateKey(item)));
3859	    if (sources.length === 0) { return; }
3860	    await ReadRecordRepository.mergeReadRecords(context, target, sources);
3861	    this.showMergeSheet = false;
3862	    this.mergeTarget = undefined;
3863	    this.onRecordsChanged();
3864	  }
```
确认后调用：ProfileSubPages.ets:4223 this.confirmMerge() → ProfileSubPages.ets:3860 ReadRecordRepository.mergeReadRecords(context, target, sources)。

--- 7.4 "清除归属决定"本地项 ---
选项行 ProfileSubPages.ets:4325-4326：
```typescript
4325	      ReadRecordOptionRow({ icon: 'profileRefresh', title: '清除归属决定', detail: '重新询问作者为空的旧记录归属',
4326	        onSelect: (): void => { this.clearAliasDecisions(); } })
```
回调定义 ProfileSubPages.ets:3866-3872：
```typescript
3866	  /** 清除归属决定：清掉 openBook 时「合并还是保留」记住的选择。 */
3867	  private clearAliasDecisions(): void {
3868	    const context = this.hostContext();
3869	    if (context !== undefined) { ReadRecordRepository.clearAliasDecisions(context); }
3870	    this.showActionsSheet = false;
3871	    this.onUnavailableAction('已清除归属决定');
3872	  }
```
触发链：ProfileSubPages.ets:4326 this.clearAliasDecisions() → ProfileSubPages.ets:3869 ReadRecordRepository.clearAliasDecisions(context)（函数体 ReadRecordRepository.ets:917-922）。

--- 7.5 "阅读总览"本地项 ---
选项行 ProfileSubPages.ets:4327-4328：
```typescript
4327	      ReadRecordOptionRow({ icon: 'profileTimeline', title: '阅读总览', detail: '跨书统计、排行与读书日历',
4328	        onSelect: (): void => { this.showActionsSheet = false; this.onOpenOverview(); } })
```
回调定义 ProfileSubPages.ets:3453-3454：
```typescript
3453	  /** 顶栏更多菜单里的「阅读总览」入口，由 Index 切到总览页。 */
3454	  onOpenOverview: () => void = () => {};
```
接线 /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/Index.ets:9879：
  9879	            onOpenOverview: () => this.openProfileDetail(ProfileRoute.READ_RECORD_OVERVIEW),
其他命中：ProfileSubPages.ets:3453、4327；ReadRecordOverviewPage.ets:446 Text('阅读总览').fontSize(18).fontWeight(FontWeight.Bold)

======================================================================
采集命令记录（只读）
======================================================================
- grep -n -E 'fun (deleteDetail|deleteSession|deleteReadRecord|clearReadRecords|rebuildDetailsAfterSessionMutation|mergeIndependentReadRecordsInto|mergeIndependentReadRecords|rebuildMergedDetails|scanReadRecordIssues|repairDuplicateSessions|repairReadRecordIdentities)' <上游 ReadRecordRepository.kt>
- grep -n 'ReadRecordRepairReport' <上游 ReadRecordRepository.kt>
- sed -n '480,525p;526,602p;603,679p;680,702p;702,791p;792,868p;869,990p' <上游 ReadRecordRepository.kt> | nl -ba
- nl -ba <上游 ReadRecordRepairReport.kt>
- grep -n -E 'deleteSessionsAndRebuild|deleteSessionById|deleteDetailByIdKey|deleteSummaryByKey|scanIssues|repair|mergeReadRecords|ReadRecordRepairReport' <本地 ReadRecordRepository.ets>
- sed -n '395,460p;840,975p;974,1120p;67,86p' <本地 ReadRecordRepository.ets> | nl -ba
- grep -n 'ReadRecordRepairReport' <本地 model/ReadRecord.ets>
- grep -rn '<函数名>' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
- grep -rn '合并同名记录' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ 与 /n/HarmonyProjects/legado-with-MD3/app/src/main/java
- grep -n -E '合并|同名|mergeReadRecords|loadMergeCandidates|alias|clearAliasDecisions|阅读总览|归属决定' <ProfileSubPages.ets>
- sed -n '3440,3500p;3805,3880p;4095,4130p;4180,4235p;4318,4332p' <ProfileSubPages.ets> | nl -ba
- grep -rn 'onOpenOverview' <Index.ets>

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节汇总采集时使用的全部只读命令，见下方“命令记录”。）

# 第6项：章名反查链与封面取值 — 原始材料

采集团命令执行环境：Bash，cwd=/n/HarmonyProjects，未执行任何写仓库操作。
上游前缀：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/
本地前缀：/n/HarmonyProjects/legado-with-md3-harmonyos/

## 1) 上游函数体与 SQL

命令：
grep -n -E 'fun getChapterTitle|fun getBookCoverByNameAndAuthor' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/BookRepository.kt
输出：
data/repository/BookRepository.kt:38:    suspend fun getBookCoverByNameAndAuthor(bookName: String, bookAuthor: String): String? {
data/repository/BookRepository.kt:44:    suspend fun getChapterTitle(bookName: String, bookAuthor: String, chapterIndex: Int): String? {

命令：
awk 'NR>=38 && NR<=52 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/BookRepository.kt
输出（data/repository/BookRepository.kt:38-52）：
38	    suspend fun getBookCoverByNameAndAuthor(bookName: String, bookAuthor: String): String? {
39	        return withContext(Dispatchers.IO) {
40	            bookDao.getBook(bookName, bookAuthor)?.getDisplayCover()
41	        }
42	    }
43	
44	    suspend fun getChapterTitle(bookName: String, bookAuthor: String, chapterIndex: Int): String? {
45	        return withContext(Dispatchers.IO) {
46	            val book = bookDao.getBook(bookName, bookAuthor)
47	            val bookUrl = book?.bookUrl
48	            if (bookUrl.isNullOrEmpty()) return@withContext null
49	
50	            bookChapterDao.getChapterTitleByUrlAndIndex(bookUrl, chapterIndex)
51	        }
52	    }

命令：
grep -n 'getDisplayCover' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/Book.kt
输出：
data/entities/Book.kt:183:    fun getDisplayCover() = if (customCoverUrl.isNullOrEmpty()) coverUrl else customCoverUrl

命令：
awk 'NR==183 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/Book.kt
输出（data/entities/Book.kt:183）：
183	    fun getDisplayCover() = if (customCoverUrl.isNullOrEmpty()) coverUrl else customCoverUrl

命令：
grep -n 'getChapterTitleByUrlAndIndex' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/BookChapterDao.kt
输出：
data/dao/BookChapterDao.kt:68:    suspend fun getChapterTitleByUrlAndIndex(bookUrl: String, chapterIndex: Int): String?

命令：
awk 'NR>=60 && NR<=72 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/BookChapterDao.kt
输出（data/dao/BookChapterDao.kt:60-69）：
60	    /**
61	     * 根据书籍的唯一标识 bookUrl 和章节索引 index 查找章节标题。
62	     */
63	    @Query("""
64	        SELECT title FROM chapters 
65	        WHERE bookUrl = :bookUrl 
66	        AND `index` = :chapterIndex
67	    """)
68	    suspend fun getChapterTitleByUrlAndIndex(bookUrl: String, chapterIndex: Int): String?
69	}

## 2) 回落文案与传参

命令：
grep -n 'chapter_index_format' /n/HarmonyProjects/legado-with-MD3/app/src/main/res/values/strings.xml /n/HarmonyProjects/legado-with-MD3/app/src/main/res/values-zh-rCN/strings.xml
输出：
app/src/main/res/values/strings.xml:2869:    <string name="chapter_index_format">Chapter %1$d</string>
app/src/main/res/values-zh-rCN/strings.xml:2865:    <string name="chapter_index_format">第 %1$d 章</string>

命令：
find /n/HarmonyProjects/legado-with-MD3/app/src/main/java -name 'ReadRecordScreen.kt' -exec grep -n 'session.words' {} ;
输出：
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:1267:    val fallbackChapterTitle = stringResource(R.string.chapter_index_format, session.words)
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:1270:    LaunchedEffect(session.bookName, session.bookAuthor, session.words, fallbackChapterTitle) {
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:1272:        val title = loadChapterTitle(session.bookName, session.bookAuthor, session.words)

命令：
awk 'NR>=1253 && NR<=1274 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
输出（ui/book/readRecord/ReadRecordScreen.kt:1253-1274）：
1253	@Composable
1254	fun TimelineSessionItem(
1255	    item: TimelineItem,
1256	    loadBookCover: suspend (String, String) -> String?,
1257	    loadChapterTitle: suspend (String, String, Long) -> String?,
1258	    onBookClick: (String, String) -> Unit,
1259	    onLongClick: () -> Unit = {},
1260	    inSelectionMode: Boolean = false,
1261	    isSelected: Boolean = false,
1262	    modifier: Modifier = Modifier
1263	) {
1264	    val session = item.session
1265	    var coverPath by remember { mutableStateOf<String?>(null) }
1266	    val loadingText = stringResource(R.string.loading)
1267	    val fallbackChapterTitle = stringResource(R.string.chapter_index_format, session.words)
1268	    var chapterTitle by remember { mutableStateOf<String?>(loadingText) }
1269	
1270	    LaunchedEffect(session.bookName, session.bookAuthor, session.words, fallbackChapterTitle) {
1271	        coverPath = loadBookCover(session.bookName, session.bookAuthor)
1272	        val title = loadChapterTitle(session.bookName, session.bookAuthor, session.words)
1273	        chapterTitle = title ?: fallbackChapterTitle
1274	    }

命令：
grep -rn 'name="loading"' /n/HarmonyProjects/legado-with-MD3/app/src/main/res/values/strings.xml /n/HarmonyProjects/legado-with-MD3/app/src/main/res/values-zh-rCN/strings.xml
输出：
app/src/main/res/values/strings.xml:387:    <string name="loading">Loading…</string>
app/src/main/res/values-zh-rCN/strings.xml:357:    <string name="loading">加载中…</string>

## 3) 上游 null 时 UI 取值与 ViewModel 函数体

命令：
awk 'NR>=1380 && NR<=1400 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
输出（ui/book/readRecord/ReadRecordScreen.kt:1380-1400）：
1380	                    AppText(
1381	                        text = if (locked) "" else session.bookName,
1382	                        style = LegadoTheme.typography.titleMedium,
1383	                        maxLines = 1,
1384	                        overflow = TextOverflow.Ellipsis
1385	                    )
1386	                    AppText(
1387	                        text = if (locked) "" else author,
1388	                        style = LegadoTheme.typography.bodySmall,
1389	                        color = LegadoTheme.colorScheme.outline,
1390	                        maxLines = 1,
1391	                        overflow = TextOverflow.Ellipsis
1392	                    )
1393	                    Spacer(modifier = Modifier.height(8.dp))
1394	                    AppText(
1395	                        text = if (locked) "" else chapterTitle.orEmpty(),
1396	                        style = LegadoTheme.typography.labelSmall,
1397	                        color = LegadoTheme.colorScheme.outline,
1398	                        maxLines = 1,
1399	                        overflow = TextOverflow.Ellipsis
1400	                    )

命令：
awk 'NR>=1358 && NR<=1376 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt
输出（ui/book/readRecord/ReadRecordScreen.kt:1358-1376）：
1358	                verticalAlignment = Alignment.CenterVertically
1359	            ) {
1360	                if (locked) {
1361	                    PrivateLockedCover(
1362	                        name = session.bookName,
1363	                        author = session.bookAuthor,
1364	                        path = coverPath,
1365	                        modifier = Modifier
1366	                            .width(44.dp)
1367	                            .aspectRatio(5f / 7f),
1368	                    )
1369	                } else {
1370	                    CoilBookCover(
1371	                        name = session.bookName,
1372	                        author = session.bookAuthor,
1373	                        path = coverPath,
1374	                        modifier = Modifier.width(44.dp)
1375	                    )
1376	                }

命令：
awk 'NR>=305 && NR<=323 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
输出（ui/book/readRecord/ReadRecordViewModel.kt:316-322）：
316	    suspend fun getChapterTitle(bookName: String, bookAuthor: String, chapterIndexLong: Long): String? {
317	        return bookRepository.getChapterTitle(bookName, bookAuthor, chapterIndexLong.toInt())
318	    }
319	
320	    suspend fun getBookCover(bookName: String, bookAuthor: String): String? {
321	        return bookRepository.getBookCoverByNameAndAuthor(bookName, bookAuthor)
322	    }

命令：
awk 'NR>=275 && NR<=326 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/image/cover/CoilBookCover.kt
输出（ui/widget/components/image/cover/CoilBookCover.kt:275-326，节选）：
275	fun CoilBookCover(
276	    name: String?,
277	    author: String?,
278	    path: String?,
279	    radius: Dp = 4.dp,
280	    modifier: Modifier = Modifier.width(64.dp),
281	    sourceOrigin: String? = null,
282	    // 本书 bookUrl + 书架本地优先标志，透传给 BookCoverImage
283	    bookUrl: String? = null,
284	    preferCache: Boolean = false,
285	    onLoadFinish: (() -> Unit)? = null,
286	    onError: (() -> Unit)? = null,
287	    ignoreUseDefaultCover: Boolean = false,
288	    showLoadingPlaceholder: Boolean = true,
289	    sharedTransitionScope: SharedTransitionScope? = null,
290	    animatedVisibilityScope: AnimatedVisibilityScope? = null,
291	    sharedCoverKey: String? = null,
292	    /**
293	     * 内容模糊半径，作用于封面图与占位文字这些**共享元素内部的子节点**。
294	     *
295	     * 之所以要传进来而不是让调用方在外面套 `Modifier.blur`：共享元素转场时，
296	     * overlay 只会搬运 sharedBounds 节点自己的内容，加在祖先上的模糊会被落下，
297	     * 表现就是"动画一开始模糊突然没了"。
298	     */
299	    contentBlur: Dp = 0.dp,
300	    /**
301	     * 盖在封面之上的叠加层（遮罩、点阵、锁标…），渲染在共享节点**内部**。
302	     *
303	     * 放成兄弟节点的话转场时不会被 overlay 带走，会出现"装饰停在原地、只有封面在飞"。
304	     */
305	    overlayContent: (@Composable BoxScope.() -> Unit)? = null,
306	    badgeText: String? = null,
307	    showBadgeDot: Boolean = false,
308	    leftBottomText: String? = null,
309	    onImageAspectRatio: ((Float) -> Unit)? = null,
310	) {
311	    val coverSettings = LocalAppUiConfiguration.current.cover
312	    val isNight = LegadoTheme.isDark
313	
314	    val useDefault = (!ignoreUseDefaultCover && coverSettings.useDefaultCover) ||
315	            path.isNullOrBlank() ||
316	            path == DefaultCoverPath
317	    val finalPath = if (useDefault) null else path
318	    val defaultCoverPaths =
319	        if (isNight) coverSettings.defaultCoverDark else coverSettings.defaultCover
320	
321	    val randomPath = remember(name, author, path, isNight, defaultCoverPaths) {
322	        BookCoverModel.getRandomDefaultPath(
323	            seed = name ?: author ?: path ?: "",
324	            isNight = isNight
325	        )
326	    }

命令：
awk 'NR>=92 && NR<=96 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/image/cover/CoilBookCover.kt
输出（ui/widget/components/image/cover/CoilBookCover.kt:92-96）：
92	 * 与 [usesDefaultBookCover] 的区别：这里只看地址本身，不读 Compose 配置，
93	 * 因此预热这类非组合场景也能复用同一判定。
94	 */
95	internal fun isDefaultCoverPath(path: String?): Boolean =
96	    path.isNullOrBlank() || path == DefaultCoverPath

## 4) 本地对照

命令：
grep -n -E 'chapterLabelOf|latestReadLineOf' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：
entry/src/main/ets/pages/ProfileSubPages.ets:3615:  private chapterLabelOf(record: ReadTimeRecord): string {
entry/src/main/ets/pages/ProfileSubPages.ets:3621:  private latestReadLineOf(record: ReadTimeRecord): string {
entry/src/main/ets/pages/ProfileSubPages.ets:3624:    const label = this.chapterLabelOf(record);
entry/src/main/ets/pages/ProfileSubPages.ets:4090:                        if (this.chapterLabelOf(record).length > 0) {
entry/src/main/ets/pages/ProfileSubPages.ets:4091:                          Text(this.chapterLabelOf(record)).fontSize(11).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
entry/src/main/ets/pages/ProfileSubPages.ets:4122:                  Text(this.latestReadLineOf(record))

命令：
awk 'NR>=3605 && NR<=3627 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出（entry/src/main/ets/pages/ProfileSubPages.ets:3605-3627）：
3605	
3606	  /**
3607	   * 章号文案。与上游 ReadRecordScreen 的 chapter_index_format 同口径，但本地固定用「第 N 章」，
3608	   * 不去 chapters 表查真实标题：换过目录的书 chapterIndex 对不上当时的标题，查出来的标题反而是错的，
3609	   * 而且每条记录查一次表，记录一多就是 N 次查询。
3610	   *
3611	   * chapterIndex 为 0 时按「未知」返回空串而不是「第 1 章」：0 是「第一章」与「未知」共用的值，
3612	   * 本地没有别的信息能区分，宁可不说。
3613	   */
3614	
3615	  private chapterLabelOf(record: ReadTimeRecord): string {
3616	    const index = record.chapterIndex ?? 0;
3617	    return index > 0 ? `第 ${index + 1} 章` : '';
3618	  }
3619	
3620	  /** 「最后阅读 <日期> <时间>」一行；有章名时拼在后面，没有章名不留多余的分隔符。 */
3621	  private latestReadLineOf(record: ReadTimeRecord): string {
3622	    const timeText = `${ReadRecordRepository.formatFriendlyDate(this.getDateKey(record.endTime))} `
3623	      + this.formatRecordDate(record.endTime).substring(11);
3624	    const label = this.chapterLabelOf(record);
3625	    return label.length > 0 ? `最后阅读 ${timeText} · ${label}` : `最后阅读 ${timeText}`;
3626	  }
3627	

命令：
grep -n 'getBookByNameAndAuthor' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BookRepository.ets
输出：零命中

命令：
grep -n 'getChapterTitle' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BookRepository.ets
输出：零命中

命令：
grep -n 'cover' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BookRepository.ets | head -30
输出（15 条）：
entry/src/main/ets/data/BookRepository.ets:236:    '`charset`, `coverUrl`, `customCoverUrl`, `type`, `readConfig`, `latestChapterTime`, ' +
entry/src/main/ets/data/BookRepository.ets:242:    '`kind`, `customTag`, `coverUrl`, `customCoverUrl`, `intro`, `customIntro`, `remark`, `charset`, ' +
entry/src/main/ets/data/BookRepository.ets:538:      coverUri: book.coverUri,
entry/src/main/ets/data/BookRepository.ets:866:    const embeddedCoverPath = `${context.filesDir}/covers/${bookId}.img`;
entry/src/main/ets/data/BookRepository.ets:878:const coversDirectory = `${context.filesDir}/covers`;
entry/src/main/ets/data/BookRepository.ets:879:    BookRepository.ensureDirectory(coversDirectory);
entry/src/main/ets/data/BookRepository.ets:880:    const customPath = `${coversDirectory}/custom-${book.id}-${Date.now()}.img`;
entry/src/main/ets/data/BookRepository.ets:898:    const embeddedPath = `${context.filesDir}/covers/${book.id}.img`;
entry/src/main/ets/data/BookRepository.ets:909:private static copyWithCover(book: Book, coverUri: string | undefined, customCoverUri: string | undefined): Book {
entry/src/main/ets/data/BookRepository.ets:911:    next.coverUri = coverUri;
entry/src/main/ets/data/BookRepository.ets:1070:      coverUri: RdbCodec.optionalText(resultSet, 15),
entry/src/main/ets/data/BookRepository.ets:1241:            coverUri: BookRepository.resolveCoverUri(context, id, isVersion11 ? decodeURIComponent(fields[24] ?? '') : ''),
entry/src/main/ets/data/BookRepository.ets:1302:              coverUri: BookRepository.resolveCoverUri(context, id, isVersion11 ? decodeURIComponent(fields[24] ?? '') : ''),
entry/src/main/ets/data/BookRepository.ets:1357:            localBook.coverUri = BookRepository.resolveCoverUri(context, id, localBook.customCoverUri ?? '');
entry/src/main/ets/data/BookRepository.ets:1711:      book.coverUri === undefined ? null : book.coverUri,

## 5) ReadRecordsPage struct 内三视图 grep

struct 锚点：
命令：
grep -rn 'struct ReadRecordsPage' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
输出：
entry/src/main/ets/pages/ProfileSubPages.ets:3438:export struct ReadRecordsPage {

三视图分支原文：
命令：
awk 'NR>=3496 && NR<=3501 {printf "%d\t%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：
3496	
3497	  private getModeLabel(): string {
3498	    if (this.displayMode === 1) { return '时间线视图'; }
3499	    if (this.displayMode === 2) { return '最后阅读视图'; }
3500	    return '汇总视图';
3501	  }

汇总视图（entry/src/main/ets/pages/ProfileSubPages.ets:4047-4077）：
命令：
awk 'NR>=4047 && NR<=4077 && /chapter/ {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：零命中
命令：
awk 'NR>=4047 && NR<=4077 && /第 / {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：零命中

时间线视图（entry/src/main/ets/pages/ProfileSubPages.ets:4078-4107）：
命令：
awk 'NR>=4078 && NR<=4107 && /chapter/ {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出（2 条）：
4090:                        if (this.chapterLabelOf(record).length > 0) {
4091:                          Text(this.chapterLabelOf(record)).fontSize(11).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
命令：
awk 'NR>=4078 && NR<=4107 && /第 / {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：零命中

最后阅读视图（entry/src/main/ets/pages/ProfileSubPages.ets:4108-4132）：
命令：
awk 'NR>=4108 && NR<=4132 && /chapter/ {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：零命中
命令：
awk 'NR>=4108 && NR<=4132 && /第 / {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出：零命中

补充：ReadRecordsPage struct 全范围（entry/src/main/ets/pages/ProfileSubPages.ets:3438-4332）grep：
命令：
awk 'NR>=3438 && NR<=4332 && /chapter/ {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出（10 条）：
3584:        chapterIndex: record.chapterIndex ?? 0
3600:        chapterIndex: first.chapterIndex
3608:   * 章号文案。与上游 ReadRecordScreen 的 chapter_index_format 同口径，但本地固定用「第 N 章」，
3609:   * 不去 chapters 表查真实标题：换过目录的书 chapterIndex 对不上当时的标题，查出来的标题反而是错的，
3612:   * chapterIndex 为 0 时按「未知」返回空串而不是「第 1 章」：0 是「第一章」与「未知」共用的值，
3615:  private chapterLabelOf(record: ReadTimeRecord): string {
3616:    const index = record.chapterIndex ?? 0;
3624:    const label = this.chapterLabelOf(record);
3792:            startTime: startTime, endTime: endTime, chapterIndex: 0
4090:                        if (this.chapterLabelOf(record).length > 0) {
4091:                          Text(this.chapterLabelOf(record)).fontSize(11).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
命令：
awk 'NR>=3438 && NR<=4332 && /第 / {printf "%d:%s\n", NR, $0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
输出（3 条）：
3608:   * 章号文案。与上游 ReadRecordScreen 的 chapter_index_format 同口径，但本地固定用「第 N 章」，
3612:   * chapterIndex 为 0 时按「未知」返回空串而不是「第 1 章」：0 是「第一章」与「未知」共用的值，
3617:    return index > 0 ? `第 ${index + 1} 章` : '';

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节汇总采集时使用的全部只读命令，见下方“命令记录”。）

# 第7项：私密脱敏判定与消费点（静态只读采集原文材料）

## 第1项 ui/widget/components/privacy/PrivateListMasking.kt 全文

上游前缀：/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/

命令：`grep -n '' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateListMasking.kt`

```
1:package io.legado.app.ui.widget.components.privacy
2:
3:import androidx.compose.runtime.Composable
4:import androidx.compose.runtime.getValue
5:import androidx.compose.runtime.produceState
6:import androidx.compose.runtime.remember
7:import androidx.lifecycle.compose.collectAsStateWithLifecycle
8:import io.legado.app.domain.gateway.PrivateAccessGateway
9:import io.legado.app.domain.gateway.PrivateContentGateway
10:import io.legado.app.domain.model.PrivateAccessState
11:import io.legado.app.domain.model.PrivateBookFacts
12:import io.legado.app.domain.model.settings.PrivateAccessSettings
13:import kotlinx.coroutines.Dispatchers
14:import kotlinx.coroutines.withContext
15:import org.koin.compose.koinInject
16:
17:/**
18: * 列表页共用：这批书里**此刻需要脱敏**的是哪些。
19: *
20: * 只服务"列表里的条目"：命中集合里的 bookUrl 应换成模糊封面 + 不显示任何文本
21: * （见 [PrivateLockedCover] 与书架卡片的做法）。判定与书架、详情页、阅读器闸门共用同一套
22: * 规则（私密 ∪ 分组 + 授权 + 打开书籍时验证），不另立第二份。
23: *
24: * 放在 composable 里而不是各页 ViewModel：列表页只需要一个"要不要脱敏"的布尔，
25: * 让四处列表各写一遍 VM 管线反而更容易漂移。网关访问收在这一个组件内，调用方不碰数据层。
26: */
27:@Composable
28:fun rememberPrivateLockedBookUrls(bookUrls: List<String>): Set<String> {
29:    val privateContentGateway: PrivateContentGateway = koinInject()
30:    val privateAccessGateway: PrivateAccessGateway = koinInject()
31:    val access by privateAccessGateway.state.collectAsStateWithLifecycle(PrivateAccessState())
32:    val settings by privateAccessGateway.settings.collectAsStateWithLifecycle(PrivateAccessSettings())
33:
34:    val facts by produceState<Map<String, PrivateBookFacts>>(
35:        initialValue = emptyMap(),
36:        key1 = bookUrls,
37:    ) {
38:        // 一次查回整批：列表页按条查会变成 N 次 IO
39:        value = withContext(Dispatchers.IO) {
40:            bookUrls.distinct().associateWith { privateContentGateway.factsOf(it) }
41:        }
42:    }
43:
44:    return remember(bookUrls, facts, access, settings) {
45:        if (!settings.verifyOnOpenBook) {
46:            emptySet()
47:        } else {
48:            bookUrls.filterTo(mutableSetOf()) { url ->
49:                val itemFacts = facts[url] ?: return@filterTo false
50:                itemFacts.isPrivate && !access.isTargetGranted(url, itemFacts.groupMask)
51:            }
52:        }
53:    }
54:}
55:
56:/**
57: * 只有书名 + 作者的列表条目（阅读记录）的标识。
58: *
59: * 这类表里没存 bookUrl，所以只能拿书名+作者当身份。
60: */
61:data class PrivateRecordKey(val name: String, val author: String)
62:
63:/**
64: * 与 [rememberPrivateLockedBookUrls] 同义，只是换成"按名+作者"的入口。
65: *
66: * 阅读记录、书签这类表里没有 bookUrl，只能反查 books；反查不到按"与私密无关"处理。
67: */
68:@Composable
69:fun rememberPrivateLockedRecords(records: List<PrivateRecordKey>): Set<PrivateRecordKey> {
70:    val privateContentGateway: PrivateContentGateway = koinInject()
71:    val privateAccessGateway: PrivateAccessGateway = koinInject()
72:    val access by privateAccessGateway.state.collectAsStateWithLifecycle(PrivateAccessState())
73:    val settings by privateAccessGateway.settings.collectAsStateWithLifecycle(PrivateAccessSettings())
74:
75:    val facts by produceState<Map<PrivateRecordKey, PrivateBookFacts>>(
76:        initialValue = emptyMap(),
77:        key1 = records,
78:    ) {
79:        value = withContext(Dispatchers.IO) {
80:            records.distinct().mapNotNull { key ->
81:                privateContentGateway.factsOfByName(key.name, key.author)?.let { key to it }
82:            }.toMap()
83:        }
84:    }
85:
86:    return remember(records, facts, access, settings) {
87:        if (!settings.verifyOnOpenBook) {
88:            emptySet()
89:        } else {
90:            records.filterTo(mutableSetOf()) { key ->
91:                val itemFacts = facts[key] ?: return@filterTo false
92:                itemFacts.isPrivate && !access.isTargetGranted(null, itemFacts.groupMask)
93:            }
94:        }
95:    }
96:}
```

## 第2项 PrivateBookFacts 字段定义 / factsOfByName 实现

### 2.1 字段定义

文件：domain/model/PrivateAccess.kt

命令：`awk 'NR>=100 && NR<=130 {print NR":"$0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/model/PrivateAccess.kt`

```
100:): Boolean = bookUrl in privateBookUrls ||
101:        (privateGroupMask != 0L && (group and privateGroupMask) != 0L)
102:
103:/**
104: * 一本书的私密事实：是否私密 + 所属分组位掩码。
105: *
106: * 中心 gate（阅读器路由入口）只拿得到一个 bookUrl，需要这两项才能复用
107: * [PrivateAccessState.isTargetGranted] 的分组授权语义——否则"刚在书架解锁了私密分组"
108: * 的用户，从组内点开一本书会被再问一次。
109: */
110:data class PrivateBookFacts(
111:    val isPrivate: Boolean,
112:    val groupMask: Long,
113:)
114:
115:sealed interface PrivateUnlockTarget {
116:    /** 打开某本私密书籍（书架点击 / 详情页进入） */
117:    data class Book(val bookUrl: String) : PrivateUnlockTarget
118:
119:    /** 查看某个私密分组内容 */
120:    data class Group(val groupId: Long) : PrivateUnlockTarget
121:}
```

字段名与类型：PrivateBookFacts.isPrivate: Boolean（PrivateAccess.kt:111）；PrivateBookFacts.groupMask: Long（PrivateAccess.kt:112）。

### 2.2 factsOfByName(name, author) 实现（反查 books）

接口签名：domain/gateway/PrivateContentGateway.kt:32 `suspend fun factsOfByName(name: String, author: String): PrivateBookFacts?`

实现文件：data/repository/PrivateContentRepository.kt

命令：`grep -n '' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/PrivateContentRepository.kt`

```
1:package io.legado.app.data.repository
2:
3:import io.legado.app.data.dao.BookDao
4:import io.legado.app.domain.gateway.PrivateContentGateway
5:import io.legado.app.domain.model.PrivateBookFacts
6:import kotlinx.coroutines.Dispatchers
7:import kotlinx.coroutines.flow.Flow
8:import kotlinx.coroutines.flow.distinctUntilChanged
9:import kotlinx.coroutines.flow.flowOn
10:import kotlinx.coroutines.flow.map
11:import kotlinx.coroutines.withContext
12:
13:/**
14: * 私密书籍标记的数据实现。
15: *
16: * 只负责"单本标记"这一半；"所属分组私密"那一半由书架按 group 掩码在内存侧求并集，
17: * 这样无需改动 BookDao 里十几处 BookShelfItem 投影。
18: */
19:class PrivateContentRepository(
20:    private val bookDao: BookDao,
21:) : PrivateContentGateway {
22:
23:    override fun flowPrivateBookUrls(): Flow<Set<String>> = bookDao.flowPrivateBookUrls()
24:        .map { it.toSet() }
25:        .distinctUntilChanged()
26:        .flowOn(Dispatchers.Default)
27:
28:    override suspend fun factsOf(bookUrl: String): PrivateBookFacts =
29:        withContext(Dispatchers.IO) { bookDao.privateFacts(bookUrl) }
30:
31:    override suspend fun factsOfByName(name: String, author: String): PrivateBookFacts? =
32:        withContext(Dispatchers.IO) {
33:            val book = bookDao.getBook(name, author) ?: return@withContext null
34:            bookDao.privateFacts(book.bookUrl)
35:        }
36:
37:    override suspend fun setBooksPrivate(bookUrls: Set<String>, isPrivate: Boolean) {
38:        if (bookUrls.isEmpty()) return
39:        withContext(Dispatchers.IO) { bookDao.setBooksPrivate(bookUrls, isPrivate) }
40:    }
41:}
```

### 2.3 反查 books 的 SQL：getBook(name, author)

文件：data/dao/BookDao.kt

命令：`awk 'NR>=755 && NR<=759 {print NR":"$0}' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/BookDao.kt`

```
755:    @Query("SELECT * FROM books WHERE bookUrl = :bookUrl")
756:    fun flowGetBook(bookUrl: String): Flow<Book?>
757:
758:    @Query("SELECT * FROM books WHERE name = :name and author = :author")
759:    fun getBook(name: String, author: String): Book?
```

### 2.4 privateFacts(bookUrl) SQL（factsOf / factsOfByName 后续调用）

文件：data/dao/BookDao.kt

命令：`awk 'NR>=1195 && NR<=1214 {print NR":"$0}' .../data/dao/BookDao.kt`

```
1195:     * 私密判定取并集：单本标记 ∪ 所属私密分组；顺带取回分组掩码供分组授权复用。
1196:     *
1197:     * 刻意**不挂起**：AI 工具是同步拼字符串返回的，等不了挂起调用；调用方负责不在主线程调用。
1198:     */
1199:    @Query(
1200:        """
1201:        SELECT
1202:            CASE WHEN
1203:                COALESCE((SELECT isPrivate FROM books WHERE bookUrl = :bookUrl), 0) = 1
1204:                OR ($PRIVATE_GROUP_MASK
1205:                    & COALESCE((SELECT `group` FROM books WHERE bookUrl = :bookUrl), 0)) <> 0
1206:            THEN 1 ELSE 0 END AS isPrivate,
1207:            COALESCE((SELECT `group` FROM books WHERE bookUrl = :bookUrl), 0) AS groupMask
1208:        """
1209:    )
1210:    fun privateFacts(bookUrl: String): PrivateBookFacts
1211:
1212:    @Query("UPDATE books SET isPrivate = :isPrivate WHERE bookUrl IN (:bookUrls)")
1213:    suspend fun setBooksPrivate(bookUrls: Set<String>, isPrivate: Boolean)
1214:}
```

### 2.5 PRIVATE_GROUP_MASK 常量

文件：data/dao/BookDao.kt

命令：`awk 'NR>=22 && NR<=34 {print NR":"$0}' .../data/dao/BookDao.kt`

```
22:data class GroupBookCount(
23:    val groupId: Long,
24:    val count: Int
25:)
26:
27:private const val PRIVATE_GROUP_MASK =
28:    "(SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)"
29:
30:private const val PUBLIC_GROUP_MASK =
31:    "(SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0)"
32:
33:private const val PUBLIC_BOOK_FILTER =
34:    "(`group` = 0 OR (`group` & $PRIVATE_GROUP_MASK) = 0)"
```

### 2.6 PrivateBookFacts 全部引用 grep

命令：`grep -rn 'PrivateBookFacts' --include=*.kt /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/`

```
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/BookDao.kt:16:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/BookDao.kt:1210:    fun privateFacts(bookUrl: String): PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/PrivateContentRepository.kt:5:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/PrivateContentRepository.kt:28:    override suspend fun factsOf(bookUrl: String): PrivateBookFacts =
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/PrivateContentRepository.kt:31:    override suspend fun factsOfByName(name: String, author: String): PrivateBookFacts? =
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/gateway/PrivateContentGateway.kt:3:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/gateway/PrivateContentGateway.kt:24:    suspend fun factsOf(bookUrl: String): PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/gateway/PrivateContentGateway.kt:32:    suspend fun factsOfByName(name: String, author: String): PrivateBookFacts?
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/model/PrivateAccess.kt:110:data class PrivateBookFacts(
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateListMasking.kt:11:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateListMasking.kt:34:    val facts by produceState<Map<String, PrivateBookFacts>>(
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateListMasking.kt:75:    val facts by produceState<Map<PrivateRecordKey, PrivateBookFacts>>(
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateReadGate.kt:24:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateReadGate.kt:44:    val facts: PrivateBookFacts = PrivateBookFacts(isPrivate = false, groupMask = 0L),
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateReadGateViewModel.kt:9:import io.legado.app.domain.model.PrivateBookFacts
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/privacy/PrivateReadGateViewModel.kt:70:                ?: PrivateBookFacts(isPrivate = false, groupMask = 0L)
```


## 第3项 全部消费点 grep（含上下文）

上游 cwd：`/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/`

### 3.1 grep -rn 'rememberPrivateLockedRecords' --include=*.kt .

命令：`cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ && grep -rn 'rememberPrivateLockedRecords' --include=*.kt .`

命中数：7

```
./ui/book/readRecord/ReadRecordOverviewScreen.kt:69:import io.legado.app.ui.widget.components.privacy.rememberPrivateLockedRecords
./ui/book/readRecord/ReadRecordOverviewScreen.kt:352:                    overviewKey in rememberPrivateLockedRecords(listOf(overviewKey))
./ui/book/readRecord/ReadRecordScreen.kt:107:import io.legado.app.ui.widget.components.privacy.rememberPrivateLockedRecords
./ui/book/readRecord/ReadRecordScreen.kt:1173:    val locked = recordKey in rememberPrivateLockedRecords(listOf(recordKey))
./ui/book/readRecord/ReadRecordScreen.kt:1293:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
./ui/book/readRecord/ReadRecordScreen.kt:1432:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
./ui/widget/components/privacy/PrivateListMasking.kt:69:fun rememberPrivateLockedRecords(records: List<PrivateRecordKey>): Set<PrivateRecordKey> {
```

每处上下文（3-5 行，`awk 'NR>=A && NR<=B {print NR":"$0}'`）：

ReadRecordOverviewScreen.kt:66-70（import）：
```
66:import io.legado.app.ui.widget.components.image.cover.CoilBookCover
67:import io.legado.app.ui.widget.components.privacy.PrivateLockedCover
68:import io.legado.app.ui.widget.components.privacy.PrivateRecordKey
69:import io.legado.app.ui.widget.components.privacy.rememberPrivateLockedRecords
70:import io.legado.app.ui.widget.components.tabRow.AppTabRow
```

ReadRecordOverviewScreen.kt:349-353（调用）：
```
349:                // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给
350:                val overviewKey = PrivateRecordKey(book.bookName, book.bookAuthor)
351:                val overviewLocked =
352:                    overviewKey in rememberPrivateLockedRecords(listOf(overviewKey))
353:                val rankingDescription = stringResource(
```

ReadRecordScreen.kt:104-108（import）：
```
104:import io.legado.app.ui.widget.components.modalBottomSheet.AppModalBottomSheet
105:import io.legado.app.ui.widget.components.privacy.PrivateLockedCover
106:import io.legado.app.ui.widget.components.privacy.PrivateRecordKey
107:import io.legado.app.ui.widget.components.privacy.rememberPrivateLockedRecords
108:import io.legado.app.ui.widget.components.settingItem.CompactClickableSettingItem
```

ReadRecordScreen.kt:1170-1174：
```
1170:    // 私密且未获准：书名、作者、封面全部脱敏（只留模糊封面，不留占位条与"已隐藏"字样）。
1171:    // 记录表里没有 bookUrl，所以身份只能取"书名+作者"。
1172:    val recordKey = PrivateRecordKey(record.bookName, record.bookAuthor)
1173:    val locked = recordKey in rememberPrivateLockedRecords(listOf(recordKey))
1174:
```

ReadRecordScreen.kt:1290-1294：
```
1290:    // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给。
1291:    // 时间（endTime）不是身份信息，保留
1292:    val lockedKey = PrivateRecordKey(session.bookName, session.bookAuthor)
1293:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1294:
```

ReadRecordScreen.kt:1430-1434：
```
1430:    // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给
1431:    val lockedKey = PrivateRecordKey(detail.bookName, detail.bookAuthor)
1432:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1433:
1434:    Row(
```

PrivateListMasking.kt:69（定义）：
```
69:fun rememberPrivateLockedRecords(records: List<PrivateRecordKey>): Set<PrivateRecordKey> {
70:    val privateContentGateway: PrivateContentGateway = koinInject()
71:    val privateAccessGateway: PrivateAccessGateway = koinInject()
```

### 3.2 grep -rn 'PrivateRecordKey' --include=*.kt .

命令：`cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ && grep -rn 'PrivateRecordKey' --include=*.kt .`

命中数：9

```
./ui/book/readRecord/ReadRecordOverviewScreen.kt:68:import io.legado.app.ui.widget.components.privacy.PrivateRecordKey
./ui/book/readRecord/ReadRecordOverviewScreen.kt:350:                val overviewKey = PrivateRecordKey(book.bookName, book.bookAuthor)
./ui/book/readRecord/ReadRecordScreen.kt:106:import io.legado.app.ui.widget.components.privacy.PrivateRecordKey
./ui/book/readRecord/ReadRecordScreen.kt:1172:    val recordKey = PrivateRecordKey(record.bookName, record.bookAuthor)
./ui/book/readRecord/ReadRecordScreen.kt:1292:    val lockedKey = PrivateRecordKey(session.bookName, session.bookAuthor)
./ui/book/readRecord/ReadRecordScreen.kt:1431:    val lockedKey = PrivateRecordKey(detail.bookName, detail.bookAuthor)
./ui/widget/components/privacy/PrivateListMasking.kt:61:data class PrivateRecordKey(val name: String, val author: String)
./ui/widget/components/privacy/PrivateListMasking.kt:69:fun rememberPrivateLockedRecords(records: List<PrivateRecordKey>): Set<PrivateRecordKey> {
./ui/widget/components/privacy/PrivateListMasking.kt:75:    val facts by produceState<Map<PrivateRecordKey, PrivateBookFacts>>(
```

每处上下文（3-5 行）：

ReadRecordOverviewScreen.kt:66-70（import）：见 3.1 同段，行 68 为 PrivateRecordKey import。

ReadRecordOverviewScreen.kt:348-352：
```
348:                }
349:                // 私密且未获准：封面走模糊、文字一律不渲染，读屏描述同样不给
350:                val overviewKey = PrivateRecordKey(book.bookName, book.bookAuthor)
351:                val overviewLocked =
352:                    overviewKey in rememberPrivateLockedRecords(listOf(overviewKey))
```

ReadRecordScreen.kt:104-108（import）：见 3.1 同段，行 106 为 PrivateRecordKey import。

ReadRecordScreen.kt:1170-1173：见 3.1 同段，行 1172 为 PrivateRecordKey 构造。

ReadRecordScreen.kt:1290-1293：见 3.1 同段，行 1292 为 PrivateRecordKey 构造。

ReadRecordScreen.kt:1430-1432：见 3.1 同段，行 1431 为 PrivateRecordKey 构造。

PrivateListMasking.kt:56-62（data class 定义）：
```
56:/**
57: * 只有书名 + 作者的列表条目（阅读记录）的标识。
58: *
59: * 这类表里没存 bookUrl，所以只能拿书名+作者当身份。
60: */
61:data class PrivateRecordKey(val name: String, val author: String)
```

PrivateListMasking.kt:69-76：见 3.1 同段与第1项全文。


## 第4项 阅读记录页 locked 分支原文

上游 cwd：`/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/`

### 4.1 grep -n 'locked' 命中行

命令：`grep -n 'locked' .../ui/book/readRecord/ReadRecordOverviewScreen.kt`

输出：小写 `locked` 在 ReadRecordOverviewScreen.kt 零命中。

命令：`grep -ni 'locked' .../ui/book/readRecord/ReadRecordOverviewScreen.kt`（忽略大小写）

```
67:import io.legado.app.ui.widget.components.privacy.PrivateLockedCover
69:import io.legado.app.ui.widget.components.privacy.rememberPrivateLockedRecords
351:                val overviewLocked =
352:                    overviewKey in rememberPrivateLockedRecords(listOf(overviewKey))
367:                                if (overviewLocked) "" else rankingDescription
380:                    if (overviewLocked) {
381:                        PrivateLockedCover(
401:                            text = if (overviewLocked) "" else {
408:                            text = if (overviewLocked) "" else book.bookName,
415:                            text = if (overviewLocked) "" else book.bookAuthor,
```

命令：`grep -n 'locked' .../ui/book/readRecord/ReadRecordScreen.kt`

```
1173:    val locked = recordKey in rememberPrivateLockedRecords(listOf(recordKey))
1185:                contentDescription = if (locked) "" else itemDescription
1191:        if (locked) {
1215:                text = if (locked) "" else record.bookName,
1221:                text = if (locked) "" else author,
1236:                text = if (locked) AnnotatedString("") else buildAnnotatedString {
1292:    val lockedKey = PrivateRecordKey(session.bookName, session.bookAuthor)
1293:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1311:                onLongClick = if (locked) {
1319:                contentDescription = if (locked) "" else itemDescription
1360:                if (locked) {
1381:                        text = if (locked) "" else session.bookName,
1387:                        text = if (locked) "" else author,
1395:                        text = if (locked) "" else chapterTitle.orEmpty(),
1431:    val lockedKey = PrivateRecordKey(detail.bookName, detail.bookAuthor)
1432:    val locked = lockedKey in rememberPrivateLockedRecords(listOf(lockedKey))
1442:                onLongClick = if (locked) onClick else onLongClick
1446:                contentDescription = if (locked) "" else itemDescription
1452:        if (locked) {
1476:                text = if (locked) "" else detail.bookName,
1482:                text = if (locked) "" else author,
1490:                text = if (locked) "" else stringResource(
```

### 4.2 ReadRecordOverviewScreen.kt 分支原文（命令：`awk 'NR>=365 && NR<=420 {print NR":"$0}'`）

```
365:                        .semantics(mergeDescendants = true) {
366:                            contentDescription =
367:                                if (overviewLocked) "" else rankingDescription
368:                            role = Role.Button
369:                        }
370:                        .padding(vertical = 8.dp, horizontal = 8.dp),
371:                    verticalAlignment = Alignment.CenterVertically
372:                ) {
373:                    AppText(
374:                        text = "${index + 1}",
375:                        style = LegadoTheme.typography.titleMedium,
376:                        modifier = Modifier.padding(start = 12.dp, end = 16.dp),
377:                        textAlign = TextAlign.Center,
378:                        color = if (index < 3) LegadoTheme.colorScheme.primary else LegadoTheme.colorScheme.onSurfaceVariant
379:                    )
380:                    if (overviewLocked) {
381:                        PrivateLockedCover(
382:                            name = book.bookName,
383:                            author = book.bookAuthor,
384:                            path = coverPath,
385:                            modifier = Modifier
386:                                .width(40.dp)
387:                                .aspectRatio(5f / 7f),
388:                        )
389:                    } else {
390:                        CoilBookCover(
391:                            name = book.bookName,
392:                            author = book.bookAuthor,
393:                            path = coverPath,
394:                            modifier = Modifier.width(40.dp)
395:                        )
396:                    }
397:                    Spacer(modifier = Modifier.width(12.dp))
398:                    Column(modifier = Modifier.weight(1f)) {
399:                        AppText(
400:                            modifier = Modifier.padding(end = 8.dp),
401:                            text = if (overviewLocked) "" else {
402:                                ReadRecordFormatter.formatDuration(book.readTime)
403:                            },
404:                            style = LegadoTheme.typography.bodySmall,
405:                            color = LegadoTheme.colorScheme.primary
406:                        )
407:                        AppText(
408:                            text = if (overviewLocked) "" else book.bookName,
409:                            style = LegadoTheme.typography.bodyMedium,
410:                            fontWeight = FontWeight.Bold,
411:                            maxLines = 1,
412:                            overflow = TextOverflow.Ellipsis
413:                        )
414:                        AppText(
415:                            text = if (overviewLocked) "" else book.bookAuthor,
416:                            style = LegadoTheme.typography.labelSmall,
417:                            color = LegadoTheme.colorScheme.onSurfaceVariant
418:                        )
419:                    }
420:                }
```

点击：`ReadRecordOverviewScreen.kt:364 .clickable { onBookClick(book.bookName, book.bookAuthor) }`（来自前段 361-365 原文）。长按时原文见前段；本段 grep 未列 `onLongClick` 分支。

### 4.3 ReadRecordScreen.kt record card 分支原文（命令：`awk 'NR>=1175 && NR<=1250 {print NR":"$0}'`）

```
1175:    Row(
1176:        modifier = modifier
1177:            .fillMaxWidth()
1178:            .selectionBackground(isSelected)
1179:            .combinedClickable(
1180:                onClick = onClick,
1181:                onLongClick = onLongClick
1182:            )
1183:            .semantics(mergeDescendants = true) {
1184:                // 脱敏时连读屏描述也不给：它拼的正是书名与作者
1185:                contentDescription = if (locked) "" else itemDescription
1186:                role = Role.Button
1187:            }
1188:            .adaptiveHorizontalPadding(vertical = 8.dp),
1189:        verticalAlignment = Alignment.CenterVertically
1190:    ) {
1191:        if (locked) {
1192:            PrivateLockedCover(
1193:                name = record.bookName,
1194:                author = record.bookAuthor,
1195:                path = coverPath,
1196:                modifier = Modifier
1197:                    .width(44.dp)
1198:                    .aspectRatio(5f / 7f),
1199:            )
1200:        } else {
1201:            CoilBookCover(
1202:                name = record.bookName,
1203:                author = record.bookAuthor,
1204:                path = coverPath,
1205:                modifier = Modifier.width(44.dp)
1206:            )
1207:        }
1208:
1209:        SelectionCheckmark(inSelectionMode, isSelected)
1210:
1211:        Spacer(modifier = Modifier.width(if (inSelectionMode) 8.dp else 16.dp))
1212:
1213:        Column(modifier = Modifier.weight(1f)) {
1214:            AppText(
1215:                text = if (locked) "" else record.bookName,
1216:                style = LegadoTheme.typography.titleMedium,
1217:                maxLines = 1,
1218:                overflow = TextOverflow.Ellipsis
1219:            )
1220:            AppText(
1221:                text = if (locked) "" else author,
1222:                style = LegadoTheme.typography.bodySmall,
1223:                color = LegadoTheme.colorScheme.outline,
1224:                maxLines = 1,
1225:                overflow = TextOverflow.Ellipsis
1226:            )
1227:            Spacer(modifier = Modifier.height(8.dp))
1228:            AppText(
1229:                modifier = Modifier
1230:                    .basicMarquee(
1231:                        iterations = Int.MAX_VALUE,
1232:                        repeatDelayMillis = 2000,
1233:                        initialDelayMillis = 1000
1234:                    ),
1235:                // 脱敏时整行不给：这里拼的是阅读时长 + 最后读到的章节（内容级信息）
1236:                text = if (locked) AnnotatedString("") else buildAnnotatedString {
1237:                    withStyle(style = SpanStyle(color = LegadoTheme.colorScheme.outline)) {
1238:                        append(formatDuring(record.readTime))
1239:                        append(" • ")
1240:                    }
1241:                    withStyle(style = SpanStyle(color = LegadoTheme.colorScheme.primary)) {
1242:                        append(lastReadText)
1243:                    }
1244:                },
1245:                style = LegadoTheme.typography.labelSmall,
1246:                maxLines = 1,
1247:                overflow = TextOverflow.Ellipsis
1248:            )
1249:        }
1250:    }
```

### 4.4 ReadRecordScreen.kt session card 分支原文（命令：`awk 'NR>=1303 && NR<=1405 {print NR":"$0}'`）

```
1303:    Box(
1304:        modifier = modifier
1305:            .fillMaxWidth()
1306:            .selectionBackground(isSelected)
1307:            .combinedClickable(
1308:                // 锁定态：点击与长按都只走解锁（目的是阅读器入口，那里进入即弹验证）；
1309:                // 解锁之后这一条就是普通条目，长按恢复"选择模式"的原语义
1310:                onClick = { onBookClick(session.bookName, session.bookAuthor) },
1311:                onLongClick = if (locked) {
1312:                    { onBookClick(session.bookName, session.bookAuthor) }
1313:                } else {
1314:                    onLongClick
1315:                }
1316:            )
1317:            .semantics(mergeDescendants = true) {
1318:                // 脱敏时连读屏描述也不给：它拼的正是书名与章节名
1319:                contentDescription = if (locked) "" else itemDescription
1320:                role = Role.Button
1321:            }
1322:            .drawBehind {
1323:                val x = timelineX.toPx()
1324:                val h = size.height
1325:                val cy = h / 2f
1326:
1327:                drawLine(
1328:                    color = lineColor,
1329:                    start = Offset(x, 0f),
1330:                    end = Offset(x, h),
1331:                    strokeWidth = lineWidth.toPx()
1332:                )
1333:
1334:                drawCircle(
1335:                    color = nodeColor,
1336:                    radius = nodeRadius.toPx(),
1337:                    center = Offset(x, cy)
1338:                )
1339:            }
1340:    ) {
```

封面与文字（命令：`awk 'NR>=1357 && NR<=1401 {print NR":"$0}'`）：
```
1357:            Row(
1358:                verticalAlignment = Alignment.CenterVertically
1359:            ) {
1360:                if (locked) {
1361:                    PrivateLockedCover(
1362:                        name = session.bookName,
1363:                        author = session.bookAuthor,
1364:                        path = coverPath,
1365:                        modifier = Modifier
1366:                            .width(44.dp)
1367:                            .aspectRatio(5f / 7f),
1368:                    )
1369:                } else {
1370:                    CoilBookCover(
1371:                        name = session.bookName,
1372:                        author = session.bookAuthor,
1373:                        path = coverPath,
1374:                        modifier = Modifier.width(44.dp)
1375:                    )
1376:                }
1377:                SelectionCheckmark(inSelectionMode, isSelected)
1378:                Spacer(modifier = Modifier.width(8.dp))
1379:                Column {
1380:                    AppText(
1381:                        text = if (locked) "" else session.bookName,
1382:                        style = LegadoTheme.typography.titleMedium,
1383:                        maxLines = 1,
1384:                        overflow = TextOverflow.Ellipsis
1385:                    )
1386:                    AppText(
1387:                        text = if (locked) "" else author,
1388:                        style = LegadoTheme.typography.bodySmall,
1389:                        color = LegadoTheme.colorScheme.outline,
1390:                        maxLines = 1,
1391:                        overflow = TextOverflow.Ellipsis
1392:                    )
1393:                    Spacer(modifier = Modifier.height(8.dp))
1394:                    AppText(
1395:                        text = if (locked) "" else chapterTitle.orEmpty(),
1396:                        style = LegadoTheme.typography.labelSmall,
1397:                        color = LegadoTheme.colorScheme.outline,
1398:                        maxLines = 1,
1399:                        overflow = TextOverflow.Ellipsis
1400:                    )
1401:                }
```

### 4.5 ReadRecordScreen.kt detail card 分支原文（命令：`awk 'NR>=1434 && NR<=1500 {print NR":"$0}'`）

```
1434:    Row(
1435:        modifier = modifier
1436:            .fillMaxWidth()
1437:            .selectionBackground(isSelected)
1438:            .combinedClickable(
1439:                // 锁定态：点击与长按都只走解锁（目的是阅读器入口，那里进入即弹验证）；
1440:                // 解锁后这一条就是普通条目，长按恢复"选择模式"的原语义
1441:                onClick = onClick,
1442:                onLongClick = if (locked) onClick else onLongClick
1443:            )
1444:            .semantics(mergeDescendants = true) {
1445:                // 脱敏时连读屏描述也不给：它拼的正是书名与作者
1446:                contentDescription = if (locked) "" else itemDescription
1447:                role = Role.Button
1448:            }
1449:            .padding(all = 12.dp),
1450:        verticalAlignment = Alignment.CenterVertically
1451:    ) {
1452:        if (locked) {
1453:            PrivateLockedCover(
1454:                name = detail.bookName,
1455:                author = detail.bookAuthor,
1456:                path = coverPath,
1457:                modifier = Modifier
1458:                    .width(44.dp)
1459:                    .aspectRatio(5f / 7f),
1460:            )
1461:        } else {
1462:            CoilBookCover(
1463:                name = detail.bookName,
1464:                author = detail.bookAuthor,
1465:                path = coverPath,
1466:                modifier = Modifier.width(44.dp)
1467:            )
1468:        }
1469:
1470:        SelectionCheckmark(inSelectionMode, isSelected)
1471:
1472:        Spacer(modifier = Modifier.width(if (inSelectionMode) 8.dp else 16.dp))
1473:
1474:        Column(modifier = Modifier.weight(1f)) {
1475:            AppText(
1476:                text = if (locked) "" else detail.bookName,
1477:                style = LegadoTheme.typography.titleMedium,
1478:                maxLines = 1,
1479:                overflow = TextOverflow.Ellipsis,
1480:            )
1481:            AppText(
1482:                text = if (locked) "" else author,
1483:                style = LegadoTheme.typography.bodySmall,
1484:                color = LegadoTheme.colorScheme.onSurfaceVariant,
1485:                maxLines = 1,
1486:                overflow = TextOverflow.Ellipsis,
1487:            )
1488:            Spacer(modifier = Modifier.height(8.dp))
1489:            AppText(
1490:                text = if (locked) "" else stringResource(
1491:                    R.string.reading_time_with_value,
1492:                    formatDuring(detail.readTime)
1493:                ),
1494:                color = LegadoTheme.colorScheme.primary,
1495:                style = LegadoTheme.typography.labelMedium,
1496:                maxLines = 1,
1497:                overflow = TextOverflow.Ellipsis,
1498:            )
1499:        }
1500:    }
```


## 第5项 本地对照 PrivateAccessRepository.ets

本地前缀：`N:\HarmonyProjects\legado-with-md3-harmonyos`，Bash 路径 `/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/`

### 5.1 完整公开方法列表（签名 + 一行说明）

命令：`grep -n '^  static \|^export function ' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/PrivateAccessRepository.ets`

方法签名（文件 PrivateAccessRepository.ets）：
```
185:  static get(): PrivateAccessSettings {                                             // 读当前设置快照（同步，来自 AppStorage）。
207:  static async load(context: Context): Promise<PrivateAccessSettings> {              // 从偏好读全部设置并发布到 AppStorage。
248:  static async setPassword(context: Context, password: string): Promise<void> {      // 设置或修改本地密码。salt 每次重新生成，旧密码立即失效。
273:  static async verifyPassword(context: Context, password: string): Promise<boolean> { // 校验密码。没设过密码一律返回 false。
291:  static async setEnabled(context: Context, enabled: boolean): Promise<void> {       // 改总开关。关掉即整体休眠，但密码与标记都保留。
309:  static async setUnlockScope(context: Context, scope: number): Promise<void> {      // 改解锁有效期。
329:  static async setVerifyOption(context: Context, key: 'verifyOnEnterGroup' | 'verifyOnOpenBook' | 'verifyOnAppStart' | 'backgroundGraceSeconds', value: boolean | number): Promise<void> { // 改四个验证时机字段中的一个并落盘。
352:  static async setBiometricEnabled(context: Context, enabled: boolean): Promise<void> { // 生物识别开关落盘。
360:  static isBiometricEnabled(): boolean {                                            // 生物识别开关当前值（来自 AppStorage）。
365:  static isAppStartVerified(): boolean {                                            // 启动验证门是否已过。
370:  static markAppStartVerified(): void {                                             // 标记启动验证门通过。
379:  static detectBiometricStatus(): PrivateBiometricStatus {                          // 探测生物识别能力状态。
404:  static authenticateBiometric(onSuccess: () => void, onFail: (message: string) => void): void { // 发起生物识别（在场证明），回调返回成功事实。
430:  static unlock(): void {                                                           // 解锁（本次会话或整个应用，取决于 unlockScope）。
450:  static onBackground(): void {                                                     // 切后台时记时间戳。
464:  static onForeground(): void {                                                     // 回前台时检查宽限期。
477:  static lock(): void {                                                             // 回到锁定态。
497:  static grant(bookKey: string, groupId: number): void {                            // 给单个目标（一本书或一个分组）授权。
509:  static isGranted(bookKey: string, groupId: number): boolean {                     // 该目标是否已单独授权。
525:export function isPrivateBook(book: Book, privateGroupIds: number[]): boolean {     // 一本书是否属于私密内容。
545:export function requiresPrivateUnlock(bookKey: string, groupId: number): boolean {  // 私密体系的对外判定。
```

注：上行显示的 `206:` 为写入段落末尾聚合，实际签名行号见各行首数字；`setVerifyOption` 跨行定义原文（命令：`awk 'NR>=329 && NR<=334 {print NR":"$0}'`）：
```
329:  static async setVerifyOption(context: Context, key: 'verifyOnEnterGroup' | 'verifyOnOpenBook' |
330:    'verifyOnAppStart' | 'backgroundGraceSeconds', value: boolean | number): Promise<void> {
331:    const store = await preferences.getPreferences(context, PrivateAccessRepository.preferenceName);
332:    const prefKey = key === 'verifyOnEnterGroup' ? PrivateAccessRepository.keyVerifyOnEnterGroup
333:      : key === 'verifyOnOpenBook' ? PrivateAccessRepository.keyVerifyOnOpenBook
334:        : key === 'verifyOnAppStart' ? PrivateAccessRepository.keyVerifyOnAppStart
```

### 5.2 isPrivateBook 完整函数体（含前置注释，文件:行 525-534）

命令：`awk 'NR>=517 && NR<=534 {print NR":"$0}' .../data/PrivateAccessRepository.ets`

```
517:/**
518: * 一本书是否属于私密内容。判定式照抄上游 domain/model/PrivateAccess.kt：
519: * 单本标记 **并上** 所属私密分组，两者任一命中即是私密。
520: *
521: * mask 与分组 id 的比较用「除后取奇数位」而不是 & 位运算：
522: * 本地 groupId 从 1 起逐位左移分配，几十个分组就会到 2^52 量级，
523: * ArkTS 的 & 只保留低 32 位，会算错高位分组。这与 BookGroupRepository.namesFromMask 同一套算法。
524: */
525:export function isPrivateBook(book: Book, privateGroupIds: number[]): boolean {
526:  if (book.isPrivate === true) { return true; }
527:  if (privateGroupIds.length === 0) { return false; }
528:  const mask = BookGroupRepository.maskFromNames(book.groupNames ?? []);
529:  if (mask <= 0) { return false; }
530:  return privateGroupIds.some((groupId: number) => {
531:    if (groupId <= 0) { return false; }
532:    return Math.floor(mask / groupId) % 2 === 1;
533:  });
534:}
```

### 5.3 requiresPrivateUnlock 完整函数体（含前置注释，文件:行 536-556）

命令：`awk 'NR>=536 && NR<=556 {print NR":"$0}' .../data/PrivateAccessRepository.ets`

```
536:/**
537: * 私密体系的对外判定：这事要不要拦。
538: *
539: * 三条都满足才拦：总开关开着、设过密码；再看「本次是否已解锁」。
540: * 解锁分三档（对齐上游 PrivateUnlockScope）：
541: * * 每次都验证——只有单独授权过的目标放行；
542: * * 应用会话内——解锁一次后本轮进程全放行；
543: * * 离开应用前——同上，但 EntryAbility.onBackground 会把解锁态清掉。
544: */
545:export function requiresPrivateUnlock(bookKey: string, groupId: number): boolean {
546:  const settings = PrivateAccessRepository.get();
547:  if (!settings.enabled) { return false; }
548:  // 总开关开着但还没设密码：上游这时不给解锁入口，只把内容锁住并引导去设密码
549:  // （PrivateGroupLockedPage 在 hasPassword 为 false 时给「设置本地密码」）。
550:  // 所以这里仍然返回 true，否则没密码的用户会看到私密分组直接敞开。
551:  if (!settings.hasPassword) { return true; }
552:  if (settings.unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
553:    return !PrivateAccessRepository.isGranted(bookKey, groupId);
554:  }
555:  return !settings.unlocked;
556:}
```

### 5.4 grep -rn 'isPrivateBook' entry/src/main/ets/ 完整结果

命令：`grep -rn 'isPrivateBook' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/`

```
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/PrivateAccessRepository.ets:525:export function isPrivateBook(book: Book, privateGroupIds: number[]): boolean {
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/model/Book.ets:88:   * 分组级私密标记在 BookGroup 上，两者取并集判定，见 PrivateAccessRepository.isPrivateBook。
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:33:  PRIVATE_UNLOCK_EVERY_TIME, PrivateAccessRepository, isPrivateBook, requiresPrivateUnlock
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:907:    if (!isPrivateBook(book, this.privateGroupIds())) { return false; }
```

### 5.5 grep -rn 'requiresPrivateUnlock' entry/src/main/ets/ 完整结果

命令：`grep -rn 'requiresPrivateUnlock' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/`

```
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/PrivateAccessRepository.ets:545:export function requiresPrivateUnlock(bookKey: string, groupId: number): boolean {
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:33:  PRIVATE_UNLOCK_EVERY_TIME, PrivateAccessRepository, isPrivateBook, requiresPrivateUnlock
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:900:   * 这里必须真的读一下 privateEnabled / privateUnlocked：`requiresPrivateUnlock` 读的是
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:917:    return requiresPrivateUnlock(this.bookKey(book), this.privateGroupIdOf(book));
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/BookshelfPage.ets:932:    return requiresPrivateUnlock('', group.groupId);
```

### 5.6 ReadRecordsPage struct 范围内 grep 'Private'/'isPrivate'/'脱敏'/'locked'

struct 范围：`export struct ReadRecordsPage` 在 ProfileSubPages.ets:3438，闭合 `}` 在 4331（命令：`grep -n 'struct ReadRecordsPage\|^}' .../ProfileSubPages.ets`）。

命令：`awk 'NR>=3438 && NR<=4331 && (/Private/ || /isPrivate/ || /脱敏/ || /locked/) {print NR":"$0}' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets`

结果：零命中（计数命令 `... | wc -l` 输出 `0`）。

### 5.7 isGranted 完整函数体（requiresPrivateUnlock 调用，文件:行 509-514）

命令：`awk 'NR>=509 && NR<=516 {print NR":"$0}' .../data/PrivateAccessRepository.ets`

```
509:  static isGranted(bookKey: string, groupId: number): boolean {
510:    const books = AppStorage.get<string[]>(PRIVATE_STORE_GRANTED_BOOK_KEYS) ?? [];
511:    const groups = AppStorage.get<number[]>(PRIVATE_STORE_GRANTED_GROUP_IDS) ?? [];
512:    if (bookKey.length > 0 && books.indexOf(bookKey) >= 0) { return true; }
513:    return groupId > 0 && groups.indexOf(groupId) >= 0;
514:  }
515:}
516:
```


**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节汇总采集时使用的全部只读命令，见下方“命令记录”。）

# 第8项：四个偏好键持久化 — 静态只读取证材料

路径前缀约定（下文文件:行中的目录部分用前缀表示）：
- A = /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/
- L = /n/HarmonyProjects/legado-with-md3-harmonyos/

---

## 1. LocalPreferences.kt 四个键完整定义行（键名字面量 + 类型）

来源文件：A/data/local/preferences/LocalPreferences.kt（共 79 行）
DataStore 定义：A/data/local/preferences/LocalPreferences.kt:13
```
13	val Context.localDataStore: DataStore<Preferences> by preferencesDataStore(name = "local_ui_status")
```

四个键定义（原文，含紧邻注释）：
A/data/local/preferences/LocalPreferences.kt:53-59
```
53	    // ENABLE_READ_RECORD也许需要换个地方存，但先放这
54	    val ENABLE_READ_RECORD = booleanPreferencesKey("enableReadRecord")
55	    val HOME_SOURCE_SET_URL = stringPreferencesKey("home_source_set_url")
56	    val HOME_DASHBOARD_SECTIONS = stringPreferencesKey("home_dashboard_sections")
57	    val READ_RECORD_DISPLAY_MODE = stringPreferencesKey("readRecordDisplayMode")
58	    val READ_RECORD_SKIP_DELETE_CONFIRM = booleanPreferencesKey("readRecordSkipDeleteConfirm")
59	    val READ_RECORD_ALIAS_DECISIONS = stringPreferencesKey("readRecordAliasDecisions")
```

字段名字面量 / 构造器 / 类型归纳（逐行来自上段原文）：
- A/data/local/preferences/LocalPreferences.kt:54  ENABLE_READ_RECORD            = booleanPreferencesKey("enableReadRecord")          → Preferences.Key<Boolean>
- A/data/local/preferences/LocalPreferences.kt:57  READ_RECORD_DISPLAY_MODE      = stringPreferencesKey("readRecordDisplayMode")      → Preferences.Key<String>
- A/data/local/preferences/LocalPreferences.kt:58  READ_RECORD_SKIP_DELETE_CONFIRM = booleanPreferencesKey("readRecordSkipDeleteConfirm") → Preferences.Key<Boolean>
- A/data/local/preferences/LocalPreferences.kt:59  READ_RECORD_ALIAS_DECISIONS   = stringPreferencesKey("readRecordAliasDecisions")   → Preferences.Key<String>

---

## 2. 每个键 grep -rn '<键名>' --include=*.kt . 全部命中、命中数与命中行（cwd = /n/HarmonyProjects/legado-with-MD3/app/src/main/java）

### 2.1 ENABLE_READ_RECORD
命令：
```
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java && grep -rn "ENABLE_READ_RECORD" --include=*.kt .
```
命中数：5
```
./io/legado/app/data/entities/Book.kt:120:    // 单独为本书关闭阅读记录：为 true 时只有这本书不写入阅读会话（全局开关见 LocalPreferences.ENABLE_READ_RECORD）
./io/legado/app/data/local/preferences/LocalPreferences.kt:53:    // ENABLE_READ_RECORD也许需要换个地方存，但先放这
./io/legado/app/data/local/preferences/LocalPreferences.kt:54:    val ENABLE_READ_RECORD = booleanPreferencesKey("enableReadRecord")
./io/legado/app/data/repository/ReadRecordRepository.kt:79:        localPreferencesRepository.getPreference(LocalPreferencesKeys.ENABLE_READ_RECORD, true)
./io/legado/app/data/repository/ReadRecordRepository.kt:85:        localPreferencesRepository.updatePreference(LocalPreferencesKeys.ENABLE_READ_RECORD, enabled)
```
逐行性质：
- data/entities/Book.kt:120 — 注释行
- data/local/preferences/LocalPreferences.kt:53 — 注释行
- data/local/preferences/LocalPreferences.kt:54 — 定义行
- data/repository/ReadRecordRepository.kt:79 — 读点（getPreference）
- data/repository/ReadRecordRepository.kt:85 — 写点（updatePreference）

读/写点上下文原文 A/data/repository/ReadRecordRepository.kt:78-90：
```
78	    val readRecordEnabled: Flow<Boolean> =
79	        localPreferencesRepository.getPreference(LocalPreferencesKeys.ENABLE_READ_RECORD, true)
80	
81	    val skipDeleteConfirm: Flow<Boolean> =
82	        localPreferencesRepository.getBoolean(LocalPreferencesKeys.READ_RECORD_SKIP_DELETE_CONFIRM.name, false)
83	
84	    suspend fun setReadRecordEnabled(enabled: Boolean) {
85	        localPreferencesRepository.updatePreference(LocalPreferencesKeys.ENABLE_READ_RECORD, enabled)
86	    }
87	
88	    suspend fun setSkipDeleteConfirm(enabled: Boolean) {
89	        localPreferencesRepository.putBoolean(LocalPreferencesKeys.READ_RECORD_SKIP_DELETE_CONFIRM.name, enabled)
90	    }
```

### 2.2 READ_RECORD_DISPLAY_MODE
命令：
```
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java && grep -rn "READ_RECORD_DISPLAY_MODE" --include=*.kt .
```
命中数：3
```
./io/legado/app/data/local/preferences/LocalPreferences.kt:57:    val READ_RECORD_DISPLAY_MODE = stringPreferencesKey("readRecordDisplayMode")
./io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:76:                LocalPreferencesKeys.READ_RECORD_DISPLAY_MODE, DisplayMode.AGGREGATE.name
./io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:226:                LocalPreferencesKeys.READ_RECORD_DISPLAY_MODE, mode.name
```
逐行性质：
- data/local/preferences/LocalPreferences.kt:57 — 定义行
- ui/book/readRecord/ReadRecordViewModel.kt:76 — 读点（getPreference 的默认值参数行）
- ui/book/readRecord/ReadRecordViewModel.kt:226 — 写点（updatePreference）

### 2.3 READ_RECORD_SKIP_DELETE_CONFIRM
命令：
```
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java && grep -rn "READ_RECORD_SKIP_DELETE_CONFIRM" --include=*.kt .
```
命中数：3
```
./io/legado/app/data/local/preferences/LocalPreferences.kt:58:    val READ_RECORD_SKIP_DELETE_CONFIRM = booleanPreferencesKey("readRecordSkipDeleteConfirm")
./io/legado/app/data/repository/ReadRecordRepository.kt:82:        localPreferencesRepository.getBoolean(LocalPreferencesKeys.READ_RECORD_SKIP_DELETE_CONFIRM.name, false)
./io/legado/app/data/repository/ReadRecordRepository.kt:89:        localPreferencesRepository.putBoolean(LocalPreferencesKeys.READ_RECORD_SKIP_DELETE_CONFIRM.name, enabled)
```
逐行性质：
- data/local/preferences/LocalPreferences.kt:58 — 定义行
- data/repository/ReadRecordRepository.kt:82 — 读点（getBoolean）
- data/repository/ReadRecordRepository.kt:89 — 写点（putBoolean）

### 2.4 READ_RECORD_ALIAS_DECISIONS
命令：
```
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java && grep -rn "READ_RECORD_ALIAS_DECISIONS" --include=*.kt .
```
命中数：6
```
./io/legado/app/data/local/preferences/LocalPreferences.kt:59:    val READ_RECORD_ALIAS_DECISIONS = stringPreferencesKey("readRecordAliasDecisions")
./io/legado/app/data/repository/ReadRecordRepository.kt:424:            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:36:            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:68:                    .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
./io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:72:                    LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
./io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt:90:                LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
```
逐行性质：
- data/local/preferences/LocalPreferences.kt:59 — 定义行
- data/repository/ReadRecordRepository.kt:424 — 读点（getString）
- ui/book/read/ReadRecordAliasDelegate.kt:36 — 读点（getString）
- ui/book/read/ReadRecordAliasDelegate.kt:68 — 读点（getString）
- ui/book/read/ReadRecordAliasDelegate.kt:72 — 写点（putString 的键名参数行）
- ui/book/read/ReadRecordAliasDelegate.kt:90 — 写点（putString 的键名参数行）

读/写点上下文原文：

A/data/repository/ReadRecordRepository.kt:420-429：
```
420	    /** 用户是否曾为当前书籍明确选择「保留独立记录」。 */
421	    private suspend fun hasKeepAliasDecision(bookName: String, bookAuthor: String): Boolean {
422	        val key = ReadRecordIdentity.key(bookName, bookAuthor)
423	        return localPreferencesRepository
424	            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
425	            .first()
426	            .split('
')
427	            .mapNotNull { ReadRecordAliasDecision.decode(it, key) }
428	            .firstOrNull() == ReadRecordAliasAction.KEEP
429	    }
```

A/ui/book/read/ReadRecordAliasDelegate.kt:34-41：
```
34	        val key = ReadRecordIdentity.key(book.name, book.author)
35	        val decision = localPreferencesRepository
36	            .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
37	            .first()
38	            .split('
')
39	            .mapNotNull { ReadRecordAliasDecision.decode(it, key) }
40	            .firstOrNull()
```

A/ui/book/read/ReadRecordAliasDelegate.kt:67-77（写点一，grep 命中 72）：
```
67	                val old = localPreferencesRepository
68	                    .getString(LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name)
69	                    .first()
70	                val cleaned = ReadRecordAliasDecision.removeForKey(old, key)
71	                localPreferencesRepository.putString(
72	                    LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
73	                    listOfNotNull(
74	                        cleaned.takeIf { it.isNotBlank() },
75	                        ReadRecordAliasDecision.encode(
76	                            key,
77	                            if (merge) ReadRecordAliasAction.MERGE else ReadRecordAliasAction.KEEP,
```
A/ui/book/read/ReadRecordAliasDelegate.kt:86-94（写点二，grep 命中 90）：
```
86	    /** 清除所有已记住的未知作者归属决定。 */
87	    fun clearDecisions() {
88	        scope.launch {
89	            localPreferencesRepository.putString(
90	                LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
91	                "",
92	            )
93	        }
94	    }
```

---

## 3. ReadRecordViewModel.kt displayMode 初始化、写回与 valueOf 兜底原文

DisplayMode 枚举定义原文 A/ui/book/readRecord/ReadRecordViewModel.kt:57-61：
```
57	enum class DisplayMode {
58	    AGGREGATE,
59	    TIMELINE,
60	    LATEST
61	}
```

init 块（读取）原文 A/ui/book/readRecord/ReadRecordViewModel.kt:70-79：
```
70	    private val _displayMode = MutableStateFlow(DisplayMode.AGGREGATE)
71	    val displayMode = _displayMode.asStateFlow()
72	
73	    init {
74	        viewModelScope.launch {
75	            val saved = localPreferencesRepository.getPreference(
76	                LocalPreferencesKeys.READ_RECORD_DISPLAY_MODE, DisplayMode.AGGREGATE.name
77	            ).first()
78	            _displayMode.value = runCatching { DisplayMode.valueOf(saved) }
79	                .getOrDefault(DisplayMode.AGGREGATE)
```
DisplayMode.valueOf(saved) 失败兜底原文（逐字）：A/ui/book/readRecord/ReadRecordViewModel.kt:78-79
```
            _displayMode.value = runCatching { DisplayMode.valueOf(saved) }
                .getOrDefault(DisplayMode.AGGREGATE)
```

写回原文 A/ui/book/readRecord/ReadRecordViewModel.kt:222-227：
```
222	    fun setDisplayMode(mode: DisplayMode) {
223	        _displayMode.value = mode
224	        viewModelScope.launch {
225	            localPreferencesRepository.updatePreference(
226	                LocalPreferencesKeys.READ_RECORD_DISPLAY_MODE, mode.name
227	            )
```
（写回值 = mode.name，即枚举名字符串。）

---

## 4. 四个键是否进备份：BackupConfig.kt 与 Backup.kt 检索

### 4.1 给定路径 help/config/BackupConfig.kt
命令与输出原文：
```
$ ls -l /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/config/BackupConfig.kt 2>&1
ls: cannot access '/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/config/BackupConfig.kt': No such file or directory
```
未查到（该路径文件）。该文件名在本仓库的 find 结果：
命令与输出原文：
```
$ find /n/HarmonyProjects/legado-with-MD3 -name 'BackupConfig.kt' 2>/dev/null
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/config/backupConfig/BackupConfig.kt
```

### 4.2 四键名与 camelCase 形式 grep（三个实际存在的文件）
命令模板：grep -nE 'ENABLE_READ_RECORD|READ_RECORD_DISPLAY_MODE|READ_RECORD_SKIP_DELETE_CONFIRM|READ_RECORD_ALIAS_DECISIONS|enableReadRecord|readRecordDisplayMode|readRecordSkipDeleteConfirm|readRecordAliasDecisions' <file>

- A/help/storage/BackupConfig.kt（489 行）：零命中，grep 退出码 rc=1，无输出行。
- A/ui/config/backupConfig/BackupConfig.kt（20 行）：零命中，grep 退出码 rc=1，无输出行。
- A/help/storage/Backup.kt（406 行）：零命中，grep 退出码 rc=1，无输出行。

原始输出：
```
=== BackupConfig (help/storage) 4 keys + camelCase ===
489 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
rc=1
=== BackupConfig (ui/config) 4 keys + camelCase ===
20 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/config/backupConfig/BackupConfig.kt
rc=1
=== Backup.kt 4 keys + camelCase ===
406 /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Backup.kt
rc=1
```

### 4.3 dbIgnoreKeys / backupIgnoreKeys 数组命中
命令：
```
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java && grep -rn -iE 'dbIgnoreKeys|backupIgnoreKeys' --include=*.kt .
```
命中数：6
```
./io/legado/app/help/storage/BackupConfig.kt:96:    val dbIgnoreKeys = arrayOf(
./io/legado/app/help/storage/BackupConfig.kt:126:    val backupDbIgnoreKeys = dbIgnoreKeys
./io/legado/app/help/storage/BackupConfig.kt:171:    val backupIgnoreKeys = arrayOf(
./io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:382:        fun loadBackupIgnoreItems() = io.legado.app.help.storage.BackupConfig.backupIgnoreKeys
./io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:393:        fun loadDbIgnoreItems() = io.legado.app.help.storage.BackupConfig.dbIgnoreKeys
./io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:403:        fun loadBackupDbIgnoreItems() = io.legado.app.help.storage.BackupConfig.backupDbIgnoreKeys
```

数组原文 A/help/storage/BackupConfig.kt:96-102、126、171-181：
```
96	    val dbIgnoreKeys = arrayOf(
97	        dbKeyBookmark, dbKeyBookGroup, dbKeyBookSource, dbKeyRssSource,
98	        dbKeyRssStar, dbKeyReplaceRule, dbKeyReadRecord, dbKeySearchHistory,
99	        dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
100	        dbKeyDictRule, dbKeyHomepageModules, dbKeyHomepageCustomSets,
101	        dbKeyHighlightRule, dbKeyHighlightTagRule, dbKeyTagGroupRule, dbKeyServer
102	    )
126	    val backupDbIgnoreKeys = dbIgnoreKeys
171	    val backupIgnoreKeys = arrayOf(
172	        readConfigKey,
173	        PreferKey.themeMode,
174	        themeConfigKey,
175	        coverConfigKey,
176	        PreferKey.bookshelfLayout,
177	        PreferKey.showRss,
178	        PreferKey.threadCount,
179	        localBookKey,
180	        mangaKey
181	    )
```
（数组条目原文中无上述四键名、无四个 camelCase 字面量；dbKeyReadRecord 为单独的数据库表键常量，与四个偏好键名字面量不同。backupDbIgnoreKeys 的声明原文为指向 dbIgnoreKeys 的赋值。）

---

## 5. 本地对照四条命令完整结果（cwd = /n/HarmonyProjects/legado-with-md3-harmonyos）

### 5.1 grep -rn 'readRecordDisplayMode' entry/src/main/ets/
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -rn 'readRecordDisplayMode' entry/src/main/ets/
[rc=1]
```
零命中，无输出行。

### 5.2 grep -rn 'enableReadRecord' entry/src/main/ets/
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -rn 'enableReadRecord' entry/src/main/ets/
[rc=1]
```
零命中，无输出行。

### 5.3 grep -rn 'readRecordSkipDeleteConfirm' entry/src/main/ets/
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -rn 'readRecordSkipDeleteConfirm' entry/src/main/ets/
entry/src/main/ets/data/ReadRecordRepository.ets:42:  private static readonly skipDeleteConfirmKey: string = 'readRecordSkipDeleteConfirm';
[rc=0]
```
命中数：1。

### 5.4 grep -rn 'readRecordAliasDecisions' entry/src/main/ets/
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -rn 'readRecordAliasDecisions' entry/src/main/ets/
entry/src/main/ets/data/ReadRecordRepository.ets:44:  private static readonly aliasDecisionsKey: string = 'readRecordAliasDecisions';
entry/src/main/ets/pages/Index.ets:7122:   * 决定持久化在 readRecordAliasDecisions；同名多副本时不沿用旧决定，重新确认。
[rc=0]
```
命中数：2。

---

## 6. 本地 displayMode 形态与偏好读/写证据

命令与输出原文：
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -rnE 'displayMode|DisplayMode|AGGREGATE|display_mode' entry/src/main/ets/ | head -80; echo "[count all] $(grep -rnE 'displayMode|DisplayMode|AGGREGATE|display_mode' entry/src/main/ets/ | wc -l)"
entry/src/main/ets/pages/ProfileSubPages.ets:3459:  @State displayMode: number = 0;
entry/src/main/ets/pages/ProfileSubPages.ets:3498:    if (this.displayMode === 1) { return '时间线视图'; }
entry/src/main/ets/pages/ProfileSubPages.ets:3499:    if (this.displayMode === 2) { return '最后阅读视图'; }
entry/src/main/ets/pages/ProfileSubPages.ets:3503:  private cycleDisplayMode(): void {
entry/src/main/ets/pages/ProfileSubPages.ets:3504:    this.displayMode = (this.displayMode + 1) % 3;
entry/src/main/ets/pages/ProfileSubPages.ets:3990:            AppGlyph({ name: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'), glyphSize: 20, tint: this.themeColorTextSecondary })
entry/src/main/ets/pages/ProfileSubPages.ets:3991:          }.width(40).height(40).onClick(() => this.cycleDisplayMode())
entry/src/main/ets/pages/ProfileSubPages.ets:4047:            if (this.displayMode === 0) {
entry/src/main/ets/pages/ProfileSubPages.ets:4078:            } else if (this.displayMode === 1) {
[count all] 9
```

L/pages/ProfileSubPages.ets:3459、3487-3492、3498-3505 原文：
```
3459	  @State displayMode: number = 0;
3487	  aboutToAppear(): void {
3488	    this.recordEnabled = ReadRecordRepository.isEnabled();
3489	    const context = this.getUIContext().getHostContext();
3490	    if (context !== undefined) {
3491	      ReadRecordRepository.loadSkipDeleteConfirm(context).then((value: boolean) => {
3492	        this.skipDeleteConfirm = value;
3498	    if (this.displayMode === 1) { return '时间线视图'; }
3499	    if (this.displayMode === 2) { return '最后阅读视图'; }
3503	  private cycleDisplayMode(): void {
3504	    this.displayMode = (this.displayMode + 1) % 3;
3505	  }
```
（aboutToAppear 段内只有 loadSkipDeleteConfirm 的偏好读取调用，无 displayMode 赋值行。）

L/pages/ProfileSubPages.ets:3990-3991 原文：
```
3990	            AppGlyph({ name: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'), glyphSize: 20, tint: this.themeColorTextSecondary })
3991	          }.width(40).height(40).onClick(() => this.cycleDisplayMode())
```

定向检索 displayMode 的赋值/读偏好函数：
命令与输出原文：
```
$ cd /n/HarmonyProjects/legado-with-md3-harmonyos; grep -nE 'displayMode[[:space:]]*=|loadDisplayMode|saveDisplayMode|displayModeKey' entry/src/main/ets/pages/ProfileSubPages.ets entry/src/main/ets/data/ReadRecordRepository.ets
entry/src/main/ets/pages/ProfileSubPages.ets:3498:    if (this.displayMode === 1) { return '时间线视图'; }
entry/src/main/ets/pages/ProfileSubPages.ets:3499:    if (this.displayMode === 2) { return '最后阅读视图'; }
entry/src/main/ets/pages/ProfileSubPages.ets:3504:    this.displayMode = (this.displayMode + 1) % 3;
entry/src/main/ets/pages/ProfileSubPages.ets:3990:            AppGlyph({ name: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'), glyphSize: 20, tint: this.themeColorTextSecondary })
entry/src/main/ets/pages/ProfileSubPages.ets:4047:            if (this.displayMode === 0) {
entry/src/main/ets/pages/ProfileSubPages.ets:4078:            } else if (this.displayMode === 1) {
```

---

## 7. 本地键名字面量与上游逐字比较、两边存储类型与解析方式原文

### 7.1 本地 key 常量原文 L/data/ReadRecordRepository.ets:36-46
```
36	  /** 阅读记录总开关仍留在 preferences：上游同样放在 localPreferences，不进数据库。 */
37	  private static readonly preferenceName: string = 'legado_read_records';
38	  private static readonly enabledKey: string = 'enabled';
39	  /** 老版本的会话文本键，只在搬迁时读一次。 */
40	  private static readonly legacySessionsKey: string = 'sessions_v1';
41	  /** 删除确认「不再提醒」长期档，键名与上游 READ_RECORD_SKIP_DELETE_CONFIRM 一致。 */
42	  private static readonly skipDeleteConfirmKey: string = 'readRecordSkipDeleteConfirm';
43	  /** 作者为空的旧记录归属决定，键名与上游 READ_RECORD_ALIAS_DECISIONS 一致。 */
44	  private static readonly aliasDecisionsKey: string = 'readRecordAliasDecisions';
45	  /** 归属决定里 key 与 MERGE/KEEP 的分隔符，与上游 ReadRecordAliasDecision.SEPARATOR 一致。 */
46	  private static readonly aliasDecisionSeparator: string = '\u0001';
```

逐字对照（字面量字符串）：
- 上游 A/data/local/preferences/LocalPreferences.kt:54 "enableReadRecord"  ↔ 本地 L/data/ReadRecordRepository.ets:38 'enabled' — 字面量不同。
- 上游 A/data/local/preferences/LocalPreferences.kt:57 "readRecordDisplayMode" ↔ 本地四条 grep 零命中 — 本地无该字面量。
- 上游 A/data/local/preferences/LocalPreferences.kt:58 "readRecordSkipDeleteConfirm" ↔ 本地 L/data/ReadRecordRepository.ets:42 'readRecordSkipDeleteConfirm' — 字面量相同。
- 上游 A/data/local/preferences/LocalPreferences.kt:59 "readRecordAliasDecisions" ↔ 本地 L/data/ReadRecordRepository.ets:44 'readRecordAliasDecisions' — 字面量相同。
- 上游 DataStore 名 A/data/local/preferences/LocalPreferences.kt:13 "local_ui_status" ↔ 本地 preference 名 L/data/ReadRecordRepository.ets:37 'legado_read_records' — 字面量不同。

### 7.2 本地总开关读/写与解析原文 L/data/ReadRecordRepository.ets:117-129、809-814
```
117	  static isEnabled(): boolean {
118	    return ReadRecordRepository.enabledCache;
119	  }
121	  static async loadEnabled(context: Context): Promise<boolean> {
122	    try {
123	      const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
124	      const value = await store.get(ReadRecordRepository.enabledKey, '1');
125	      ReadRecordRepository.enabledCache = value !== '0';
126	    } catch (_) {
127	      ReadRecordRepository.enabledCache = true;
128	    }
129	    return ReadRecordRepository.enabledCache;
809	  /** 阅读记录总开关仍写 preferences，与上游把开关放在 localPreferences 一致。 */
810	  private static async putEnabled(context: Context, value: string): Promise<void> {
811	    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
812	    await store.put(ReadRecordRepository.enabledKey, value);
813	    await store.flush();
814	  }
```
（存储值：'1' / '0' 字符串；解析：value !== '0'；内存缓存字段 enabledCache 见 L/data/ReadRecordRepository.ets:115。）

### 7.3 本地 skipDeleteConfirm 读写原文 L/data/ReadRecordRepository.ets:816-832
```
816	  /** 读删除确认「不再提醒」长期档；读失败按未勾选处理。 */
817	  static async loadSkipDeleteConfirm(context: Context): Promise<boolean> {
818	    try {
819	      const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
820	      const value = await store.get(ReadRecordRepository.skipDeleteConfirmKey, '0');
821	      return value !== '0';
822	    } catch (_) {
823	      return false;
824	    }
825	  }
827	  /** 写删除确认「不再提醒」长期档；动作单的「恢复删除确认」把它写回 false。 */
828	  static async setSkipDeleteConfirm(context: Context, skip: boolean): Promise<void> {
829	    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
830	    await store.put(ReadRecordRepository.skipDeleteConfirmKey, skip ? '1' : '0');
831	    await store.flush();
832	  }
```
（存储值：'1' / '0' 字符串；解析：value !== '0'。）

上游对应（布尔偏好键，默认值 false）：A/data/repository/ReadRecordRepository.kt:82 与 :89（见 2.3 上下文）。

### 7.4 本地 aliasDecisions 读写原文 L/data/ReadRecordRepository.ets:885-922
```
885	  private static async loadAliasDecisionText(context: Context): Promise<string> {
886	    try {
887	      const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
888	      const value = await store.get(ReadRecordRepository.aliasDecisionsKey, '');
889	      return value as string;
890	    } catch (_) {
891	      return '';
892	    }
893	  }
895	  /** 读某本书的归属决定：MERGE / KEEP / 空串（未决定）。 */
896	  static async loadAliasDecision(context: Context, key: string): Promise<string> {
897	    const text = await ReadRecordRepository.loadAliasDecisionText(context);
898	    const prefix = `${key}${ReadRecordRepository.aliasDecisionSeparator}`;
899	    for (const line of text.split('
')) {
900	      if (line.startsWith(prefix)) { return line.slice(prefix.length); }
901	    }
902	    return '';
903	  }
906	  /** 记住归属决定：先移除同 key 的旧行，再追加新行。 */
907	  static async saveAliasDecision(context: Context, key: string, merge: boolean): Promise<void> {
908	    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
909	    const old = await ReadRecordRepository.loadAliasDecisionText(context);
910	    const prefix = `${key}${ReadRecordRepository.aliasDecisionSeparator}`;
911	    const kept: string[] = old.split('
').filter((line: string) =>
912	      line.length > 0 && !line.startsWith(prefix));
913	    kept.push(`${prefix}${merge ? 'MERGE' : 'KEEP'}`);
914	    await store.put(ReadRecordRepository.aliasDecisionsKey, kept.join('
'));
915	    await store.flush();
916	  }
918	  /** 清除全部归属决定，对应上游 ReadRecordAliasDelegate.clearDecisions。 */
919	  static async clearAliasDecisions(context: Context): Promise<void> {
920	    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
921	    await store.put(ReadRecordRepository.aliasDecisionsKey, '');
922	    await store.flush();
923	  }
```
（存储值：整段文本，行格式 `key + \u0001 + MERGE|KEEP`，换行 '
' 连接；解析：split('
') 后 startsWith(prefix) 再 slice。）

上游对应解析原文（枚举/数据类 decode）：A/data/repository/ReadRecordRepository.kt:424-429 与 A/ui/book/read/ReadRecordAliasDelegate.kt:36-41、68-77（见 2.4）。上游写入原文 A/ui/book/read/ReadRecordAliasDelegate.kt:71-77：
```
71	                localPreferencesRepository.putString(
72	                    LocalPreferencesKeys.READ_RECORD_ALIAS_DECISIONS.name,
73	                    listOfNotNull(
74	                        cleaned.takeIf { it.isNotBlank() },
75	                        ReadRecordAliasDecision.encode(
76	                            key,
77	                            if (merge) ReadRecordAliasAction.MERGE else ReadRecordAliasAction.KEEP,
```
上游解码调用原文 A/data/repository/ReadRecordRepository.kt:427：`.mapNotNull { ReadRecordAliasDecision.decode(it, key) }`。

### 7.5 displayMode 存储与解析对照
- 上游：写入枚举名字符串 A/ui/book/readRecord/ReadRecordViewModel.kt:226 `mode.name`；读取 A/ui/book/readRecord/ReadRecordViewModel.kt:75-79 `getPreference(..., DisplayMode.AGGREGATE.name).first()` 与 `runCatching { DisplayMode.valueOf(saved) }.getOrDefault(DisplayMode.AGGREGATE)`；枚举定义 :57-61（AGGREGATE / TIMELINE / LATEST）。
- 本地：L/pages/ProfileSubPages.ets:3459 `@State displayMode: number = 0;`；:3504 `this.displayMode = (this.displayMode + 1) % 3;`；内存数值 0/1/2，标签映射见 :3498-3499（1→时间线视图，2→最后阅读视图，其余→汇总视图）；四条 grep 中 readRecordDisplayMode 零命中，未出现偏好键常量、loadDisplayMode/saveDisplayMode/displayModeKey（检索输出见第 6 节末）。

---

## 8. 采集命令汇总（便于复核）

```
cat -n /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/local/preferences/LocalPreferences.kt
sed -n '65,90p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
sed -n '215,235p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
sed -n '48,64p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt
sed -n '70,95p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt
sed -n '415,435p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt
sed -n '25,100p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/book/read/ReadRecordAliasDelegate.kt
sed -n '90,205p' /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
```

**本项命令与原始输出摘录**
（各节内已逐条列出命令与原始输出；本节汇总采集时使用的全部只读命令，见下方“命令记录”。）

# 第9项 取证材料：备份三文件字段与 deviceId 口径

采集方式：静态只读。上游仓库 /n/HarmonyProjects/legado-with-MD3（前缀 app/src/main/java/io/legado/app/），本地仓库 /n/HarmonyProjects/legado-with-md3-harmonyos（前缀 entry/src/main/ets/data/）。下列各段 raw 输出经 nl -ba 编号，行号为文件原始行号。

---

## 9-1 上游 Backup.kt fileNames 列表与写出段、Restore.kt 恢复段

### 9-1-A fileNames 列表（上游 help/storage/Backup.kt:67-79；:77-79 为三文件名）
字段名/类型：private val backupFileNames by lazy { arrayOf(...) }，元素为字符串常量。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Backup.kt | sed -n '65,95p'
```

原始输出：
```
    65	    private const val TAG = "Backup"
    66	
    67	    private val backupFileNames by lazy {
    68	        arrayOf(
    69	            "bookshelf.json",
    70	            "bookmark.json",
    71	            "bookMarking.json",
    72	            "bookGroup.json",
    73	            "bookSource.json",
    74	            "rssSources.json",
    75	            "rssStar.json",
    76	            "replaceRule.json",
    77	            "readRecord.json",
    78	            "readRecordDetail.json",
    79	            "readRecordSession.json",
    80	            "searchHistory.json",
    81	            "sourceSub.json",
    82	            "txtTocRule.json",
    83	            "httpTTS.json",
    84	            "httpTtsVoices.json",
    85	            "keyboardAssists.json",
    86	            "dictRule.json",
    87	            "homepageModules.json",
    88	            "homepageCustomSets.json",
    89	            "highlightRule.json",
    90	            "highlightTagRule.json",
    91	            "tagGroupRule.json",
    92	            "servers.json",
    93	            DirectLinkUpload.ruleFileName,
    94	            ReadBookConfig.configFileName,
    95	            ReadBookConfig.shareConfigFileName,
```

### 9-1-B 写出段（上游 help/storage/Backup.kt:175-179）
原文含 if (BackupConfig.dbIsNotIgnored("readRecord", true))；数据源：readRecordDao.all / allDetail / allSession。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Backup.kt | sed -n '160,190p'
```

原始输出：
```
   160	        if (BackupConfig.dbIsNotIgnored("bookGroup", true)) {
   161	            writeListToJson(appDb.bookGroupDao.all, "bookGroup.json", backupPath)
   162	        }
   163	        if (BackupConfig.dbIsNotIgnored("bookSource", true)) {
   164	            writeListToJson(appDb.bookSourceDao.all, "bookSource.json", backupPath)
   165	        }
   166	        if (BackupConfig.dbIsNotIgnored("rssSource", true)) {
   167	            writeListToJson(appDb.rssSourceDao.all, "rssSources.json", backupPath)
   168	        }
   169	        if (BackupConfig.dbIsNotIgnored("rssStar", true)) {
   170	            writeListToJson(appDb.rssStarDao.all, "rssStar.json", backupPath)
   171	        }
   172	        if (BackupConfig.dbIsNotIgnored("replaceRule", true)) {
   173	            writeListToJson(appDb.replaceRuleDao.all, "replaceRule.json", backupPath)
   174	        }
   175	        if (BackupConfig.dbIsNotIgnored("readRecord", true)) {
   176	            writeListToJson(appDb.readRecordDao.all, "readRecord.json", backupPath)
   177	            writeListToJson(appDb.readRecordDao.allDetail, "readRecordDetail.json", backupPath)
   178	            writeListToJson(appDb.readRecordDao.allSession, "readRecordSession.json", backupPath)
   179	        }
   180	        if (BackupConfig.dbIsNotIgnored("searchHistory", true)) {
   181	            writeListToJson(appDb.searchKeywordDao.all, "searchHistory.json", backupPath)
   182	        }
   183	        if (BackupConfig.dbIsNotIgnored("sourceSub", true)) {
   184	            writeListToJson(appDb.ruleSubDao.all, "sourceSub.json", backupPath)
   185	        }
   186	        if (BackupConfig.dbIsNotIgnored("txtTocRule", true)) {
   187	            writeListToJson(appDb.txtTocRuleDao.all, "txtTocRule.json", backupPath)
   188	        }
   189	        if (BackupConfig.dbIsNotIgnored("httpTTS", true)) {
   190	            val snapshot = GlobalContext.get().get<HttpTtsRepository>().backupSnapshot()
```

### 9-1-C 恢复段（上游 help/storage/Restore.kt:283-299）
SQLiteConstraintException 被吞写法：catch (_: SQLiteConstraintException) { }（空 catch 体），见 :286 / :289 / :292；调用顺序 appDb.withTransaction 三表逐行恢复 → :295 reconcileReadRecordAliases() → :298 reconcileRestoredReadRecordTotals()。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '270,310p'
```

原始输出：
```
   270	                appDb.highlightRuleDao.replaceAll(it)
   271	            }
   272	        }
   273	        if (BackupConfig.dbIsNotIgnored("highlightTagRule")) {
   274	            fileToListT<HighlightTagRule>(path, "highlightTagRule.json")?.let {
   275	                appDb.highlightTagRuleDao.replaceAll(it)
   276	            }
   277	        }
   278	        if (BackupConfig.dbIsNotIgnored("tagGroupRule")) {
   279	            fileToListT<TagGroupRule>(path, "tagGroupRule.json")?.let {
   280	                appDb.tagGroupRuleDao.replaceAll(it)
   281	            }
   282	        }
   283	        if (BackupConfig.dbIsNotIgnored("readRecord")) {
   284	            appDb.withTransaction {
   285	                fileToListT<ReadRecord>(path, "readRecord.json")?.forEach { readRecord ->
   286	                    try { restoreReadRecord(readRecord) } catch (_: SQLiteConstraintException) { }
   287	                }
   288	                fileToListT<ReadRecordDetail>(path, "readRecordDetail.json")?.forEach { detail ->
   289	                    try { restoreReadRecordDetail(detail) } catch (_: SQLiteConstraintException) { }
   290	                }
   291	                fileToListT<ReadRecordSession>(path, "readRecordSession.json")?.forEach { session ->
   292	                    try { restoreReadRecordSession(session) } catch (_: SQLiteConstraintException) { }
   293	                }
   294	            }
   295	            reconcileReadRecordAliases()
   296	            // 会话导入按身份去重（幂等），汇总/明细取较大值后按会话重算，
   297	            // 避免同一备份重复导入导致阅读时长翻倍。
   298	            get<ReadRecordRepository>().reconcileRestoredReadRecordTotals()
   299	        }
   300	        if (BackupConfig.dbIsNotIgnored("server")) {
   301	            File(path, "servers.json").takeIf {
   302	                it.exists()
   303	            }?.runCatching {
   304	                var json = readText()
   305	                if (!json.isJsonArray()) {
   306	                    json = aes.decryptStr(json)
   307	                }
   308	                GSON.fromJsonArray<Server>(json).getOrNull()?.let {
   309	                    try {
   310	                        appDb.serverDao.insert(*it.toTypedArray())
```

**本项命令与原始输出摘录**
本项命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Backup.kt | sed -n '65,95p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Backup.kt | sed -n '160,190p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '270,310p'
```
原始输出摘录：
```
    77	            "readRecord.json",
    78	            "readRecordDetail.json",
    79	            "readRecordSession.json",
   175	        if (BackupConfig.dbIsNotIgnored("readRecord", true)) {
   176	            writeListToJson(appDb.readRecordDao.all, "readRecord.json", backupPath)
   177	            writeListToJson(appDb.readRecordDao.allDetail, "readRecordDetail.json", backupPath)
   178	            writeListToJson(appDb.readRecordDao.allSession, "readRecordSession.json", backupPath)
   179	        }
   283	        if (BackupConfig.dbIsNotIgnored("readRecord")) {
   286	                    try { restoreReadRecord(readRecord) } catch (_: SQLiteConstraintException) { }
   289	                    try { restoreReadRecordDetail(detail) } catch (_: SQLiteConstraintException) { }
   292	                    try { restoreReadRecordSession(session) } catch (_: SQLiteConstraintException) { }
   295	            reconcileReadRecordAliases()
   298	            get<ReadRecordRepository>().reconcileRestoredReadRecordTotals()
```

---

## 9-2 上游 reconcileRestoredReadRecordTotals 完整函数体 + 上方注释

文件: 上游 data/repository/ReadRecordRepository.kt:954-988；函数签名: suspend fun reconcileRestoredReadRecordTotals()（:961）。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt | sed -n '940,1040p'
```

原始输出（含上方注释 :954-960 与函数体 :961-988）：
```
   940	        val duplicateDetails = details.size - details.distinctBy {
   941	            listOf(it.deviceId, ReadRecordIdentity.bookName(it.bookName), ReadRecordIdentity.author(it.bookAuthor), it.date)
   942	        }.size
   943	        val normalized = records.count {
   944	            it.bookName != ReadRecordIdentity.bookName(it.bookName) ||
   945	                it.bookAuthor != ReadRecordIdentity.author(it.bookAuthor)
   946	        }
   947	        return ReadRecordRepairReport(
   948	            duplicateSessionCount = duplicateSessions,
   949	            mergedCount = duplicateRecords + duplicateDetails,
   950	            normalizedRecordCount = normalized,
   951	        )
   952	    }
   953	
   954	    /*
   955	     * 以阅读时段记录为权威重建汇总与每日明细，并保留未被会话覆盖的历史时长。
   956	     *
   957	     * 备份恢复后调用：会话按身份去重导入（幂等），汇总/明细导入取已有与导入两者中的较大值，
   958	     * 再按会话重算，可避免同一备份重复导入导致时长翻倍，同时正确合并跨设备的会话时长。
   959	     */
   960	    /** 备份恢复后按取大值原则重算汇总，保证重复恢复幂等。 */
   961	    suspend fun reconcileRestoredReadRecordTotals() {
   962	        database.withTransaction {
   963	            dao.all.forEach { record ->
   964	                val sessions = dao.getSessionsByBook(record.deviceId, record.bookName, record.bookAuthor)
   965	                if (sessions.isEmpty()) return@forEach
   966	                dao.update(record.copy(
   967	                    readTime = maxOf(record.readTime, sessions.sumOf { it.endTime - it.startTime }),
   968	                    lastRead = maxOf(record.lastRead, sessions.maxOf { it.endTime }),
   969	                ))
   970	            }
   971	            dao.allDetail.forEach { detail ->
   972	                val sessions = dao.getSessionsByBook(detail.deviceId, detail.bookName, detail.bookAuthor)
   973	                val sessionTime = sessions.durationByDate()[detail.date] ?: 0L
   974	                val sessionWords = sessions.wordsByStartDate()[detail.date] ?: 0L
   975	                if (sessionTime <= 0L && sessionWords <= 0L) return@forEach
   976	                dao.insertDetail(detail.copy(
   977	                    readTime = maxOf(detail.readTime, sessionTime),
   978	                    readWords = maxOf(detail.readWords, sessionWords),
   979	                    firstReadTime = minPositive(
   980	                        detail.firstReadTime,
   981	                        sessions.filter { it.startTime.toDateString() == detail.date }
   982	                            .map { it.startTime }.filter { it > 0L }.minOrNull() ?: 0L,
   983	                    ),
   984	                    lastReadTime = maxOf(detail.lastReadTime, sessions.maxOf { it.endTime }),
   985	                ))
   986	            }
   987	        }
   988	    }
   989	
   990	}
```

逐条运算锚点：:967 汇总 readTime=maxOf(record.readTime, sessions.sumOf{endTime-startTime})；:968 lastRead=maxOf(record.lastRead, sessions.maxOf{endTime})；:977 明细 readTime=maxOf(detail.readTime, sessionTime)；:978 readWords=maxOf(detail.readWords, sessionWords)；:979-983 firstReadTime=minPositive(...minOrNull() ?: 0L)；:984 lastReadTime=maxOf(detail.lastReadTime, sessions.maxOf{endTime})。

**本项命令与原始输出摘录**
本项命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt | sed -n '940,1040p'
```
原始输出摘录：
```
   954	    /*
   955	     * 以阅读时段记录为权威重建汇总与每日明细，并保留未被会话覆盖的历史时长。
   957	     * 备份恢复后调用：会话按身份去重导入（幂等），汇总/明细导入取已有与导入两者中的较大值，
   958	     * 再按会话重算，可避免同一备份重复导入导致时长翻倍，同时正确合并跨设备的会话时长。
   960	    /** 备份恢复后按取大值原则重算汇总，保证重复恢复幂等。 */
   961	    suspend fun reconcileRestoredReadRecordTotals() {
   962	        database.withTransaction {
   967	                    readTime = maxOf(record.readTime, sessions.sumOf { it.endTime - it.startTime }),
   968	                    lastRead = maxOf(record.lastRead, sessions.maxOf { it.endTime }),
   971	            dao.allDetail.forEach { detail ->
   973	                val sessionTime = sessions.durationByDate()[detail.date] ?: 0L
   974	                val sessionWords = sessions.wordsByStartDate()[detail.date] ?: 0L
   977	                    readTime = maxOf(detail.readTime, sessionTime),
   978	                    readWords = maxOf(detail.readWords, sessionWords),
   979	                    firstReadTime = minPositive(
   984	                    lastReadTime = maxOf(detail.lastReadTime, sessions.maxOf { it.endTime }),
   987	        }
   988	    }
```

---

## 9-3 上游三个恢复函数 + reconcileReadRecordAliases 完整函数体

文件: 上游 help/storage/Restore.kt:425-519。
函数签名：
- private suspend fun restoreReadRecord(readRecord: ReadRecord) — :426
- private suspend fun restoreReadRecordDetail(detail: ReadRecordDetail) — :446
- private suspend fun restoreReadRecordSession(session: ReadRecordSession) — :469
- private suspend fun reconcileReadRecordAliases() — :490
- private fun minPositive(left: Long, right: Long): Long — :513
会话去重键（getSession 七实参顺序，:475-483）：deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '415,520p'
```

原始输出：
```
   415	        return when (runCatching { Environment.getExternalStorageState(file) }.getOrNull()) {
   416	            Environment.MEDIA_MOUNTED,
   417	            Environment.MEDIA_MOUNTED_READ_ONLY -> LocalBookLocationStatus.Missing
   418	
   419	            Environment.MEDIA_UNKNOWN -> LocalBookLocationStatus.Unknown
   420	            null -> LocalBookLocationStatus.Unknown
   421	            else -> LocalBookLocationStatus.Unknown
   422	        }
   423	    }
   424	
   425	    /** 导入汇总记录时统一到本地分区，取已有与导入两者中的较大时长，保证重复导入幂等。 */
   426	    private suspend fun restoreReadRecord(readRecord: ReadRecord) {
   427	        val localRecord = readRecord.copy(
   428	            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
   429	            bookName = ReadRecordIdentity.bookName(readRecord.bookName),
   430	            bookAuthor = ReadRecordIdentity.author(readRecord.bookAuthor)
   431	        )
   432	        val existing = appDb.readRecordDao.getReadRecord(
   433	            localRecord.deviceId,
   434	            localRecord.bookName,
   435	            localRecord.bookAuthor
   436	        )
   437	        appDb.readRecordDao.insert(
   438	            existing?.copy(
   439	                readTime = maxOf(existing.readTime, localRecord.readTime),
   440	                lastRead = maxOf(existing.lastRead, localRecord.lastRead)
   441	            ) ?: localRecord
   442	        )
   443	    }
   444	
   445	    /** 导入每日详情时统一到本地分区，取已有与导入两者中的较大统计值，保证重复导入幂等。 */
   446	    private suspend fun restoreReadRecordDetail(detail: ReadRecordDetail) {
   447	        val localDetail = detail.copy(
   448	            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
   449	            bookName = ReadRecordIdentity.bookName(detail.bookName),
   450	            bookAuthor = ReadRecordIdentity.author(detail.bookAuthor)
   451	        )
   452	        val existing = appDb.readRecordDao.getDetail(
   453	            localDetail.deviceId,
   454	            localDetail.bookName,
   455	            localDetail.bookAuthor,
   456	            localDetail.date
   457	        )
   458	        appDb.readRecordDao.insertDetail(
   459	            existing?.copy(
   460	                readTime = maxOf(existing.readTime, localDetail.readTime),
   461	                readWords = maxOf(existing.readWords, localDetail.readWords),
   462	                firstReadTime = minPositive(existing.firstReadTime, localDetail.firstReadTime),
   463	                lastReadTime = maxOf(existing.lastReadTime, localDetail.lastReadTime)
   464	            ) ?: localDetail
   465	        )
   466	    }
   467	
   468	    /** 导入会话时统一到本地分区，并按完整会话身份跳过已有副本。 */
   469	    private suspend fun restoreReadRecordSession(session: ReadRecordSession) {
   470	        val localSession = session.copy(
   471	            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
   472	            bookName = ReadRecordIdentity.bookName(session.bookName),
   473	            bookAuthor = ReadRecordIdentity.author(session.bookAuthor)
   474	        )
   475	        val existing = appDb.readRecordDao.getSession(
   476	            localSession.deviceId,
   477	            localSession.bookName,
   478	            localSession.bookAuthor,
   479	            localSession.bookUrl,
   480	            localSession.startTime,
   481	            localSession.endTime,
   482	            localSession.words
   483	        )
   484	        if (existing == null) {
   485	            appDb.readRecordDao.insertSession(localSession)
   486	        }
   487	    }
   488	
   489	    /** 导入完成后，将能唯一匹配书架作者的旧空作者记录迁移到规范作者。 */
   490	    private suspend fun reconcileReadRecordAliases() {
   491	        val repository = get<ReadRecordRepository>()
   492	        appDb.readRecordDao.all
   493	            .filter { it.bookAuthor.isBlank() }
   494	            .forEach { source ->
   495	                val authors = appDb.bookDao.findByName(source.bookName)
   496	                    .asSequence()
   497	                    .map { it.author.trim() }
   498	                    .filter { it.isNotBlank() }
   499	                    .distinct()
   500	                    .toList()
   501	                val author = authors.singleOrNull() ?: return@forEach
   502	                repository.mergeIndependentReadRecordsInto(
   503	                    targetRecord = ReadRecord(
   504	                        deviceId = source.deviceId,
   505	                        bookName = source.bookName,
   506	                        bookAuthor = ReadRecordIdentity.author(author),
   507	                    ),
   508	                    sourceRecords = listOf(source),
   509	                )
   510	            }
   511	    }
   512	
   513	    private fun minPositive(left: Long, right: Long): Long {
   514	        return when {
   515	            left <= 0L -> right
   516	            right <= 0L -> left
   517	            else -> minOf(left, right)
   518	        }
   519	    }
   520	
```

**本项命令与原始输出摘录**
本项命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '415,520p'
```
原始输出摘录：
```
   425	    /** 导入汇总记录时统一到本地分区，取已有与导入两者中的较大时长，保证重复导入幂等。 */
   426	    private suspend fun restoreReadRecord(readRecord: ReadRecord) {
   443	    }
   445	    /** 导入每日详情时统一到本地分区，取已有与导入两者中的较大统计值，保证重复导入幂等。 */
   446	    private suspend fun restoreReadRecordDetail(detail: ReadRecordDetail) {
   466	    }
   468	    /** 导入会话时统一到本地分区，并按完整会话身份跳过已有副本。 */
   469	    private suspend fun restoreReadRecordSession(session: ReadRecordSession) {
   487	    }
   489	    /** 导入完成后，将能唯一匹配书架作者的旧空作者记录迁移到规范作者。 */
   490	    private suspend fun reconcileReadRecordAliases() {
   511	    }
   513	    private fun minPositive(left: Long, right: Long): Long {
   519	    }
```

---

## 9-4 deviceId 口径：getCurrentDeviceId、三表主键、fileToListT

### 9-4-A getCurrentDeviceId()（上游 ReadRecordRepository.kt:39）
函数签名: private fun getCurrentDeviceId(): String = ""（返回空串）。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt | sed -n '30,60p'
```

原始输出：
```
    30	import java.time.LocalDate
    31	import kotlin.math.max
    32	import kotlin.math.min
    33	
    34	class ReadRecordRepository(
    35	    private val dao: ReadRecordDao,
    36	    private val database: AppDatabase,
    37	    private val localPreferencesRepository: SettingsRepository,
    38	) {
    39	    private fun getCurrentDeviceId(): String = ""
    40	
    41	    private fun Long.toDateString(): String =
    42	        Instant.fromEpochMilliseconds(this).toLocalDateTime(TimeZone.currentSystemDefault()).date.toString()
    43	
    44	    /** 将跨自然日的阅读会话按本地时区午夜拆分，时间线仍保留原始整段会话。 */
    45	    private fun ReadRecordSession.durationByDate(): Map<String, Long> {
    46	        if (endTime <= startTime) return emptyMap()
    47	        val zone = ZoneId.systemDefault()
    48	        var cursor = startTime
    49	        val result = linkedMapOf<String, Long>()
    50	        while (cursor < endTime) {
    51	            val date = java.time.Instant.ofEpochMilli(cursor).atZone(zone).toLocalDate()
    52	            val nextMidnight = date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
    53	            val segmentEnd = minOf(endTime, nextMidnight)
    54	            result[date.toString()] = (result[date.toString()] ?: 0L) + (segmentEnd - cursor)
    55	            cursor = segmentEnd
    56	        }
    57	        return result
    58	    }
    59	
    60	    private fun List<ReadRecordSession>.durationByDate(): Map<String, Long> =
```

### 9-4-B 本地分区常量 LOCAL_READ_RECORD_DEVICE_ID（上游 Restore.kt:89）
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '85,92p'
```

原始输出：
```
    85	
    86	    private const val TAG = "Restore"
    87	    // 阅读器当前只使用本地记录分区。旧版备份可能保留设备 Android ID，
    88	    // 恢复时须归一化，否则同一本书会因 deviceId 不同而显示为两条记录。
    89	    private const val LOCAL_READ_RECORD_DEVICE_ID = ""
    90	
    91	    suspend fun restore(context: Context, uri: Uri) {
    92	        BackupRestoreLock.withLock {
```

### 9-4-C 三表 @Entity primaryKeys 与 deviceId 参与度（字段类型来自 data class 构造参数）
ReadRecord（汇总表）文件: 上游 data/entities/readRecord/ReadRecord.kt:6-16；主键 ["deviceId","bookName","bookAuthor"]（:6，含 deviceId）。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt | sed -n '1,40p'
```

原始输出：
```
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	
     6	@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])
     7	data class ReadRecord(
     8	    var deviceId: String = "",
     9	    var bookName: String = "",
    10	    @ColumnInfo(defaultValue = "")
    11	    var bookAuthor: String = "",
    12	    @ColumnInfo(defaultValue = "0")
    13	    var readTime: Long = 0L,
    14	    @ColumnInfo(defaultValue = "0")
    15	    var lastRead: Long = System.currentTimeMillis()
    16	)
```

ReadRecordDetail（明细表）文件: 上游 data/entities/readRecord/ReadRecordDetail.kt:6-30；主键 ["deviceId","bookName","bookAuthor","date"]（:8，含 deviceId）。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt | sed -n '1,40p'
```

原始输出：
```
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	
     6	@Entity(
     7	    tableName = "readRecordDetail",
     8	    primaryKeys = ["deviceId", "bookName", "bookAuthor", "date"]
     9	)
    10	data class ReadRecordDetail(
    11	    val deviceId: String = "",
    12	    val bookName: String = "",
    13	    @ColumnInfo(defaultValue = "")
    14	    val bookAuthor: String = "",
    15	    val date: String = "",
    16	
    17	    // 当天阅读总时长
    18	    @ColumnInfo(defaultValue = "0")
    19	    var readTime: Long = 0L,
    20	
    21	    // 当天阅读总字数
    22	    @ColumnInfo(defaultValue = "0")
    23	    var readWords: Long = 0L,
    24	    // 当天第一次阅读时间
    25	    @ColumnInfo(defaultValue = "0")
    26	    var firstReadTime: Long = 0L,
    27	    // 当天最后一次阅读时间
    28	    @ColumnInfo(defaultValue = "0")
    29	    var lastReadTime: Long = 0L
    30	)
```

ReadRecordSession（会话表）文件: 上游 data/entities/readRecord/ReadRecordSession.kt:9-38；主键为 @PrimaryKey(autoGenerate=true) id（:11-12），deviceId（:14）为普通字段，参与 getSession 查询条件。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt | sed -n '1,40p'
```

原始输出：
```
     1	package io.legado.app.data.entities.readRecord
     2	
     3	import androidx.room.ColumnInfo
     4	import androidx.room.Entity
     5	import androidx.room.PrimaryKey
     6	
     7	internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L
     8	
     9	@Entity(tableName = "readRecordSession")
    10	data class ReadRecordSession(
    11	    @PrimaryKey(autoGenerate = true)
    12	    val id: Long = 0,
    13	
    14	    val deviceId: String = "",
    15	    val bookName: String = "",
    16	    @ColumnInfo(defaultValue = "")
    17	    val bookAuthor: String = "",
    18	
    19	    /**
    20	     * 会话所属的书籍副本。
    21	     *
    22	     * 书架允许书名作者相同的作品共存，而 [readRecord] 汇总表以 (书名, 作者) 为主键，
    23	     * 因此同一份汇总记录下可能挂着多个副本。必须按副本记账，才能让「每个副本各自计时」，
    24	     * 避免出现后加入的副本直接继承、叠加已有作品时长的情况。
    25	     *
    26	     * 空串表示「未归属」，只会是本次迁移之前写入的历史会话；它们按作品维度参与统计，
    27	     * 保证旧时长不丢失，但不计入任何单个副本。
    28	     */
    29	    @ColumnInfo(defaultValue = "")
    30	    val bookUrl: String = "",
    31	
    32	    // 一次阅读的开始/结束
    33	    val startTime: Long = 0,
    34	    val endTime: Long = 0,
    35	
    36	    // 本次阅读时所在的章节序号（durChapterIndex），用于时间线定位章节标题；不是字数
    37	    val words: Long = 0
    38	) {
    39	    /** 跨设备稳定身份，不依赖 Room 自动生成的数据库行 ID。 */
    40	    val stableFingerprint: String
```

### 9-4-D fileToListT（上游 Restore.kt:589-607）
函数签名: private inline fun <reified T> fileToListT(path: String, fileName: String): List<T>?。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '589,612p'
```

原始输出：
```
   589	    private inline fun <reified T> fileToListT(path: String, fileName: String): List<T>? {
   590	        try {
   591	            val file = File(path, fileName)
   592	            if (file.exists()) {
   593	                LogUtils.d(TAG, "阅读恢复备份 $fileName 文件大小 ${file.length()}")
   594	                FileInputStream(file).use {
   595	                    return GSON.fromJsonArray<T>(it).getOrThrow().also { list ->
   596	                        LogUtils.d(TAG, "阅读恢复备份 $fileName 列表大小 ${list.size}")
   597	                    }
   598	                }
   599	            } else {
   600	                LogUtils.d(TAG, "阅读恢复备份 $fileName 文件不存在")
   601	            }
   602	        } catch (e: Exception) {
   603	            AppLog.put("$fileName\n读取解析出错\n${e.localizedMessage}", e)
   604	            appCtx.toastOnUi("$fileName\n读取文件出错\n${e.localizedMessage}")
   605	        }
   606	        return null
   607	    }
   608	
   609	}
```

**本项命令与原始输出摘录**
本项命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt | sed -n '30,60p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '85,92p'
grep -rn "LOCAL_READ_RECORD_DEVICE_ID" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ | head -20
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt | sed -n '1,40p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt | sed -n '1,40p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt | sed -n '1,40p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt | sed -n '589,612p'
```
原始输出摘录（grep 命中行完整列出）：
```
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt:89:    private const val LOCAL_READ_RECORD_DEVICE_ID = ""
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt:428:            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt:448:            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
/n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/help/storage/Restore.kt:471:            deviceId = LOCAL_READ_RECORD_DEVICE_ID,
    39	    private fun getCurrentDeviceId(): String = ""
    89	    private const val LOCAL_READ_RECORD_DEVICE_ID = ""
     6	@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])
     8	    var deviceId: String = "",
    11	    @PrimaryKey(autoGenerate = true)
    12	    val id: Long = 0,
    14	    val deviceId: String = "",
```

---

## 9-5 本地对照：BackupRepository.ets / ReadRecordRepository.ets

### 9-5-A 写出段（本地 BackupRepository.ets:1044-1063）
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '1035,1075p'
```

原始输出：
```
  1035	      if (!ignoredCategories.includes('bookmark')) {
  1036	        const bookmarks = await ReaderBookmarkRepository.load(context);
  1037	        const markings = await ReaderMarkingRepository.load(context);
  1038	        BackupRepository.writeTextFile(`${stagingDirectory}/bookmark.json`,
  1039	          ReaderBookmarkExporter.toAndroidBookmarkArray(bookmarks));
  1040	        BackupRepository.writeTextFile(`${stagingDirectory}/bookMarking.json`,
  1041	          ReaderBookmarkExporter.toAndroidMarkingArray(markings));
  1042	      }
  1043	
  1044	      // 阅读记录三张表：字段名与上游 Room 实体一致，会话的 words 对应本地 chapterIndex。
  1045	      // 三个 load* 都是 async，所以这一段要 await；分类被忽略时整段不写。
  1046	      if (!ignoredCategories.includes('readRecord')) {
  1047	        const snapshot = await ReadRecordRepository.exportForBackup(context);
  1048	        BackupRepository.writeTextFile(`${stagingDirectory}/readRecord.json`,
  1049	          JSON.stringify(snapshot.summaries));
  1050	        BackupRepository.writeTextFile(`${stagingDirectory}/readRecordDetail.json`,
  1051	          JSON.stringify(snapshot.details));
  1052	        const sessionLines: AndroidReadRecordSessionRecord[] = [];
  1053	        for (const item of snapshot.sessions) {
  1054	          const row: AndroidReadRecordSessionRecord = {
  1055	            deviceId: item.deviceId, bookName: item.bookName, bookAuthor: item.bookAuthor,
  1056	            bookUrl: item.bookUrl, startTime: item.startTime, endTime: item.endTime,
  1057	            words: item.chapterIndex
  1058	          };
  1059	          sessionLines.push(row);
  1060	        }
  1061	        BackupRepository.writeTextFile(`${stagingDirectory}/readRecordSession.json`,
  1062	          JSON.stringify(sessionLines));
  1063	      }
  1064	
  1065	      if (!ignoredCategories.includes('readConfig')) {
  1066	        let configText = fileIo.readTextSync(configPath);
  1067	        configText = BackupRepository.upsertAndroidPreference(
  1068	          configText, 'int', 'system_typefaces', `${settings.systemTypefaces}`);
  1069	        configText = BackupRepository.upsertAndroidPreference(
  1070	          configText, 'boolean', 'textFullJustify', `${settings.textFullJustify}`);
  1071	        configText = BackupRepository.upsertAndroidPreference(
  1072	          configText, 'boolean', 'textBottomJustify', `${settings.textBottomJustify}`);
  1073	        // 文字样式（textBold / textItalic / textShadow / shadow* / underline* / dottedLine 共 13 项）
  1074	        // 不写进 config.xml：上游这些不是 PreferKey 常量，属 ReadBookConfig 的字段域，
  1075	        // 它们的家是上面 readConfig.json 的 toAndroidReadConfig。
```

字段映射：readRecord.json←snapshot.summaries（:1048-1049）；readRecordDetail.json←snapshot.details（:1050-1051）；readRecordSession.json←sessionLines（:1061-1062），其中 :1057 words: item.chapterIndex。

### 9-5-B 恢复段（本地 BackupRepository.ets:1878-1919）
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '1860,1930p'
```

原始输出：
```
  1860	        await fileIo.copyFile(sourcePath, targetPath);
  1861	        preservedEntryCount += 1;
  1862	        continue;
  1863	      }
  1864	      if (entry.name === THEME_CONFIG_FILE_NAME) {
  1865	        const text = fileIo.readTextSync(sourcePath);
  1866	        if (text.length > BackupRepository.maximumJsonTextBytes) {
  1867	          throw new Error(`${entry.name} 超过 32 MB，未恢复主题配色清单`);
  1868	        }
  1869	        // 上游是整份覆盖：归档里的清单先解析成合法条目（坏条目在 parseThemeConfigs
  1870	        // 里就被剔除），再写进私有目录；归档目录里同时留一份原样副本供排查。
  1871	        const parsed: ThemeConfigEntry[] = parseThemeConfigs(text);
  1872	        saveThemeConfigs(context, parsed);
  1873	        restoredThemeConfigCount = parsed.length;
  1874	        await fileIo.copyFile(sourcePath, targetPath);
  1875	        preservedEntryCount += 1;
  1876	        continue;
  1877	      }
  1878	      if (entry.name === 'readRecord.json' || entry.name === 'readRecordDetail.json' ||
  1879	        entry.name === 'readRecordSession.json') {
  1880	        const text = fileIo.readTextSync(sourcePath);
  1881	        if (text.length > BackupRepository.maximumJsonTextBytes) {
  1882	          throw new Error(`${entry.name} 超过 32 MB，未恢复阅读记录`);
  1883	        }
  1884	        // 三个文件逐份暂存，循环结束后统一写库，避免单文件分支互相覆盖。
  1885	        const parsed = BackupRepository.parseReadRecordArray(text);
  1886	        if (entry.name === 'readRecord.json') {
  1887	          pendingSummaries = BackupRepository.toReadRecordSummaries(parsed);
  1888	        } else if (entry.name === 'readRecordDetail.json') {
  1889	          pendingDetails = BackupRepository.toReadRecordDetails(parsed);
  1890	        } else {
  1891	          pendingSessions = BackupRepository.toReadRecordSessions(parsed);
  1892	        }
  1893	        await fileIo.copyFile(sourcePath, targetPath);
  1894	        preservedEntryCount += 1;
  1895	        continue;
  1896	      }
  1897	      if (entry.name === 'coverRule.json') {
  1898	        const text = fileIo.readTextSync(sourcePath);
  1899	        if (text.length > BackupRepository.maximumJsonTextBytes) {
  1900	          throw new Error(`${entry.name} 超过 32 MB，未恢复封面规则`);
  1901	        }
  1902	        // 上游 Restore.kt:337-342 把整段字符串直接塞进 saveCoverRule，不做结构校验；
  1903	        // 本地 CoverRuleRepository.save 要结构体，所以这里解析后按 9 个字段补齐默认值，
  1904	        // 坏 JSON 不抛错、回退默认（对齐上游 runCatching 的容错姿态）。
  1905	        const parsed: CoverRule = BackupRepository.parseCoverRule(text);
  1906	        await CoverRuleRepository.save(context, parsed);
  1907	        await fileIo.copyFile(sourcePath, targetPath);
  1908	        preservedEntryCount += 1;
  1909	        continue;
  1910	      }
  1911	      await fileIo.copyFile(sourcePath, targetPath);
  1912	      preservedEntryCount += 1;
  1913	    }
  1914	
  1915	    // 三份 JSON 全部收齐之后，按会话重算明细与汇总，再写进关系库。
  1916	    if (pendingSummaries !== undefined || pendingDetails !== undefined || pendingSessions !== undefined) {
  1917	      await ReadRecordRepository.restoreFromBackup(context,
  1918	        pendingSummaries ?? [], pendingDetails ?? [], pendingSessions ?? []);
  1919	    }
  1920	
  1921	    // 归档里的 themeConfig.json 已经落进私有目录，这里补一次装载，
  1922	    // 对齐上游 `Restore.kt:332` 的 `ThemeConfigStore.upConfig()`。
  1923	    if (restoredThemeConfigCount > 0) {
  1924	      upThemeConfig(context);
  1925	    }
  1926	
  1927	    // 书签与笔记都合并完再各写一次，避免两份文件互相覆盖对方的合并结果。
  1928	    // 计数来自同一个 outcome：两份文件的新增/覆盖/跳过合并成一个总数报给用户。
  1929	    if (pendingBookmarks !== undefined) {
  1930	      await ReaderBookmarkRepository.save(context, pendingBookmarks);
```

### 9-5-C parseReadRecordArray / toReadRecordSummaries / toReadRecordDetails / toReadRecordSessions（本地 BackupRepository.ets:3089-3154）
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '3075,3165p'
```

原始输出：
```
  3075	          if (remaining.length > 2) { BackupRepository.writeTextFile(targetPath, remaining); }
  3076	        } else if (name === 'config.xml') {
  3077	          const content = BackupRepository.filterAndroidConfigXml(fileIo.readTextSync(sourcePath), ignored);
  3078	          BackupRepository.writeTextFile(targetPath, content);
  3079	        } else {
  3080	          await fileIo.copyFile(sourcePath, targetPath);
  3081	        }
  3082	      } catch (error) {
  3083	        const detail = error instanceof Error ? error.message : '未知错误';
  3084	        throw new Error(`无法保留 Android 备份条目 ${name}：${detail}`);
  3085	      }
  3086	    }
  3087	  }
  3088	
  3089	  /** 解析阅读记录 JSON 数组：坏文件按空数组处理，不中断整包导入。 */
  3090	  private static parseReadRecordArray(text: string): Object[] {
  3091	    try {
  3092	      const parsed = JSON.parse(text) as Object;
  3093	      if (Array.isArray(parsed)) { return parsed as Object[]; }
  3094	    } catch (error) {
  3095	      console.error(`[BackupRepository] 解析阅读记录失败: ${error}`);
  3096	    }
  3097	    return [];
  3098	  }
  3099	
  3100	  /** 上游 readRecord.json 逐字段转成本地 ReadRecordSummary。 */
  3101	  private static toReadRecordSummaries(rows: Object[]): ReadRecordSummary[] {
  3102	    const result: ReadRecordSummary[] = [];
  3103	    for (const row of rows) {
  3104	      const record = row as Record<string, Object>;
  3105	      const item: ReadRecordSummary = {
  3106	        deviceId: BackupRepository.readString(record, 'deviceId'),
  3107	        bookName: BackupRepository.readString(record, 'bookName'),
  3108	        bookAuthor: BackupRepository.readString(record, 'bookAuthor'),
  3109	        readTime: BackupRepository.readNumber(record, 'readTime', 0),
  3110	        lastRead: BackupRepository.readNumber(record, 'lastRead', 0)
  3111	      };
  3112	      result.push(item);
  3113	    }
  3114	    return result;
  3115	  }
  3116	
  3117	  /** 上游 readRecordDetail.json 逐字段转成本地 ReadRecordDetail。 */
  3118	  private static toReadRecordDetails(rows: Object[]): ReadRecordDetail[] {
  3119	    const result: ReadRecordDetail[] = [];
  3120	    for (const row of rows) {
  3121	      const record = row as Record<string, Object>;
  3122	      const item: ReadRecordDetail = {
  3123	        deviceId: BackupRepository.readString(record, 'deviceId'),
  3124	        bookName: BackupRepository.readString(record, 'bookName'),
  3125	        bookAuthor: BackupRepository.readString(record, 'bookAuthor'),
  3126	        date: BackupRepository.readString(record, 'date'),
  3127	        readTime: BackupRepository.readNumber(record, 'readTime', 0),
  3128	        readWords: BackupRepository.readNumber(record, 'readWords', 0),
  3129	        firstReadTime: BackupRepository.readNumber(record, 'firstReadTime', 0),
  3130	        lastReadTime: BackupRepository.readNumber(record, 'lastReadTime', 0)
  3131	      };
  3132	      result.push(item);
  3133	    }
  3134	    return result;
  3135	  }
  3136	
  3137	  /** 上游 readRecordSession.json 的 words 改名成本地 chapterIndex。 */
  3138	  private static toReadRecordSessions(rows: Object[]): ReadRecordSession[] {
  3139	    const result: ReadRecordSession[] = [];
  3140	    for (const row of rows) {
  3141	      const record = row as Record<string, Object>;
  3142	      const item: ReadRecordSession = {
  3143	        deviceId: BackupRepository.readString(record, 'deviceId'),
  3144	        bookName: BackupRepository.readString(record, 'bookName'),
  3145	        bookAuthor: BackupRepository.readString(record, 'bookAuthor'),
  3146	        bookUrl: BackupRepository.readString(record, 'bookUrl'),
  3147	        startTime: BackupRepository.readNumber(record, 'startTime', 0),
  3148	        endTime: BackupRepository.readNumber(record, 'endTime', 0),
  3149	        chapterIndex: BackupRepository.readNumber(record, 'words', 0)
  3150	      };
  3151	      result.push(item);
  3152	    }
  3153	    return result;
  3154	  }
  3155	
  3156	  /**
  3157	   * 解析归档里的 coverRule.json。
  3158	   * 上游恢复是整段字符串直塞，本地要结构体，所以逐字段取、缺项补默认；
  3159	   * 坏 JSON 回退默认规则，不抛错（对齐上游 runCatching 的容错姿态）。
  3160	   */
  3161	  private static parseCoverRule(text: string): CoverRule {
  3162	    const rule: CoverRule = copyCoverRule(DEFAULT_COVER_RULE);
  3163	    try {
  3164	      const raw = JSON.parse(text) as Record<string, Object>;
  3165	      if (typeof raw.enable === 'boolean') { rule.enable = raw.enable as boolean; }
```

### 9-5-D exportForBackup（本地 ReadRecordRepository.ets:1214-1220）
函数签名: static async exportForBackup(context: Context): Promise<ReadRecordBackupSnapshot>（:1215）。见下方 9-5-E 命令原始输出的 :1214-1220 段。

### 9-5-E restoreFromBackup（本地 ReadRecordRepository.ets:1075-1206 完整函数体）
函数签名: static async restoreFromBackup(context: Context, summaries: ReadRecordSummary[], details: ReadRecordDetail[], sessions: ReadRecordSession[]): Promise<void>（:1081-1086）。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '1070,1225p'
```

原始输出：
```
  1070	    return report;
  1071	  }
  1072	
  1073	  // ---------------------------------------------------------------- 备份与恢复
  1074	
  1075	  /**
  1076	   * 恢复备份里的三张表：合并进现有库后按会话重算派生层。
  1077	   * 对应上游 Restore.kt:425-487 的导入口径 + ReadRecordRepository.kt:961 的重算口径。
  1078	   * 会话按完整身份跳过已有副本；汇总/明细取「现有值与导入值取较大」保证重复导入幂等；
  1079	   * 最后由会话整体重算明细与汇总，仅对没有会话支撑的历史行保留导入值。
  1080	   */
  1081	  static async restoreFromBackup(
  1082	    context: Context,
  1083	    summaries: ReadRecordSummary[],
  1084	    details: ReadRecordDetail[],
  1085	    sessions: ReadRecordSession[]
  1086	  ): Promise<void> {
  1087	    await ReadRecordRepository.saveQueue;
  1088	    const store = await RdbStore.getStore(context);
  1089	    await RdbSchema.ensure(store);
  1090	    store.beginTransaction();
  1091	    try {
  1092	      // 汇总：与现有行合并，取较大时长/最后阅读时间。
  1093	      const existingSummaries = await store.querySql(ReadRecordRepository.selectSummaries);
  1094	      let summaryRows: ReadRecordSummary[] = [];
  1095	      try {
  1096	        summaryRows = ReadRecordRepository.readSummaries(existingSummaries);
  1097	      } finally {
  1098	        existingSummaries.close();
  1099	      }
  1100	      const mergedSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
  1101	      for (const item of summaryRows) {
  1102	        mergedSummaries.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`, item);
  1103	      }
  1104	      for (const item of summaries) {
  1105	        const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`;
  1106	        const found = mergedSummaries.get(key);
  1107	        if (found === undefined) {
  1108	          mergedSummaries.set(key, item);
  1109	        } else {
  1110	          mergedSummaries.set(key, {
  1111	            deviceId: found.deviceId, bookName: found.bookName, bookAuthor: found.bookAuthor,
  1112	            readTime: Math.max(found.readTime, item.readTime),
  1113	            lastRead: Math.max(found.lastRead, item.lastRead)
  1114	          });
  1115	        }
  1116	      }
  1117	
  1118	      // 明细：与现有行合并，四个统计值取较大/较小正数值。
  1119	      const existingDetails = await store.querySql(ReadRecordRepository.selectDetails);
  1120	      let detailRows: ReadRecordDetail[] = [];
  1121	      try {
  1122	        detailRows = ReadRecordRepository.readDetails(existingDetails);
  1123	      } finally {
  1124	        existingDetails.close();
  1125	      }
  1126	      const mergedDetails: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
  1127	      for (const item of detailRows) {
  1128	        mergedDetails.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`, item);
  1129	      }
  1130	      for (const item of details) {
  1131	        const key = `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`;
  1132	        const found = mergedDetails.get(key);
  1133	        if (found === undefined) {
  1134	          mergedDetails.set(key, item);
  1135	        } else {
  1136	          mergedDetails.set(key, {
  1137	            deviceId: found.deviceId, bookName: found.bookName, bookAuthor: found.bookAuthor,
  1138	            date: found.date,
  1139	            readTime: Math.max(found.readTime, item.readTime),
  1140	            readWords: Math.max(found.readWords, item.readWords),
  1141	            firstReadTime: ReadRecordRepository.minPositive(found.firstReadTime, item.firstReadTime),
  1142	            lastReadTime: Math.max(found.lastReadTime, item.lastReadTime)
  1143	          });
  1144	        }
  1145	      }
  1146	
  1147	      // 会话：按完整身份跳过已有副本。
  1148	      const existingSessions = await store.querySql(ReadRecordRepository.selectSessions);
  1149	      let sessionRows: ReadRecordSession[] = [];
  1150	      try {
  1151	        sessionRows = ReadRecordRepository.readSessions(existingSessions);
  1152	      } finally {
  1153	        existingSessions.close();
  1154	      }
  1155	      const seen: Set<string> = new Set<string>();
  1156	      const mergedSessions: ReadRecordSession[] = [];
  1157	      for (const item of sessionRows) {
  1158	        seen.add(ReadRecordRepository.sessionIdentity(item));
  1159	        mergedSessions.push(item);
  1160	      }
  1161	      for (const item of sessions) {
  1162	        const key = ReadRecordRepository.sessionIdentity(item);
  1163	        if (seen.has(key)) { continue; }
  1164	        seen.add(key);
  1165	        mergedSessions.push(item);
  1166	      }
  1167	
  1168	      // 派生层由会话重算；没有会话支撑的历史汇总/明细沿用导入值（对齐上游 reconcile）。
  1169	      const derived = ReadRecordRepository.computeDerived(mergedSessions);
  1170	      const finalDetails: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>(mergedDetails);
  1171	      for (const item of derived.details) {
  1172	        finalDetails.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000${item.date}`, item);
  1173	      }
  1174	      const finalSummaries: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>(mergedSummaries);
  1175	      for (const item of derived.summaries) {
  1176	        finalSummaries.set(`${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}`, item);
  1177	      }
  1178	      const detailList: ReadRecordDetail[] = Array.from(finalDetails.values());
  1179	      const summaryList: ReadRecordSummary[] = Array.from(finalSummaries.values());
  1180	
  1181	      await store.executeSql(ReadRecordRepository.deleteSessions);
  1182	      for (const item of mergedSessions) {
  1183	        await store.executeSql(ReadRecordRepository.insertSession, [
  1184	          item.deviceId, item.bookName, item.bookAuthor, item.bookUrl,
  1185	          item.startTime, item.endTime, item.chapterIndex
  1186	        ]);
  1187	      }
  1188	      await store.executeSql(ReadRecordRepository.deleteDetails);
  1189	      for (const item of detailList) {
  1190	        await store.executeSql(ReadRecordRepository.insertDetail, [
  1191	          item.deviceId, item.bookName, item.bookAuthor, item.date,
  1192	          item.readTime, item.readWords, item.firstReadTime, item.lastReadTime
  1193	        ]);
  1194	      }
  1195	      await store.executeSql(ReadRecordRepository.deleteSummaries);
  1196	      for (const item of summaryList) {
  1197	        await store.executeSql(ReadRecordRepository.insertSummary, [
  1198	          item.deviceId, item.bookName, item.bookAuthor, item.readTime, item.lastRead
  1199	        ]);
  1200	      }
  1201	      store.commit();
  1202	    } catch (error) {
  1203	      store.rollBack();
  1204	      throw new Error(`阅读记录恢复失败：${(error as Error).message}`);
  1205	    }
  1206	  }
  1207	
  1208	  /** 会话的完整身份，与上游 getSession 的七个字段一致（words = 本地 chapterIndex）。 */
  1209	  private static sessionIdentity(item: ReadRecordSession): string {
  1210	    return `${item.deviceId}\u0000${item.bookName}\u0000${item.bookAuthor}\u0000` +
  1211	      `${item.bookUrl}\u0000${item.startTime}\u0000${item.endTime}\u0000${item.chapterIndex}`;
  1212	  }
  1213	
  1214	  /** 备份写出用：三张表的当前内容，字段名与上游实体一致。 */
  1215	  static async exportForBackup(context: Context): Promise<ReadRecordBackupSnapshot> {
  1216	    const summaries = await ReadRecordRepository.loadSummaries(context);
  1217	    const details = await ReadRecordRepository.loadDetails(context);
  1218	    const sessions = await ReadRecordRepository.loadSessions(context);
  1219	    return { summaries: summaries, details: details, sessions: sessions };
  1220	  }
  1221	
  1222	  // ---------------------------------------------------------------- 迁移
  1223	
  1224	  /**
  1225	   * 从旧版扁平记录（legado_read_time_records 的 v1 协议）迁移到会话层。
```

### 9-5-F sessionIdentity 拼接格式 vs 上游 getSession 字段顺序
本地 sessionIdentity（本地 ReadRecordRepository.ets:1208-1212），命令与输出见 9-5-E；拼接顺序（NUL 分隔）：deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, chapterIndex（:1210-1211）。
上游 getSession（上游 ReadRecordDao.kt:296-317）：SQL WHERE 与函数参数顺序 deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words。
命令：
```
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt | sed -n '285,318p'
```

原始输出：
```
   285	        DELETE FROM readRecordSession
   286	        WHERE id NOT IN (
   287	            SELECT MIN(id) FROM readRecordSession
   288	            WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor
   289	            GROUP BY bookName, bookAuthor, bookUrl, startTime, endTime, words
   290	        )
   291	        AND deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor
   292	        """
   293	    )
   294	    suspend fun deleteDuplicateSessionsByBook(deviceId: String, bookName: String, bookAuthor: String)
   295	
   296	    @Query(
   297	        """
   298	        SELECT * FROM readRecordSession
   299	        WHERE deviceId = :deviceId
   300	        AND bookName = :bookName
   301	        AND bookAuthor = :bookAuthor
   302	        AND bookUrl = :bookUrl
   303	        AND startTime = :startTime
   304	        AND endTime = :endTime
   305	        AND words = :words
   306	        LIMIT 1
   307	        """
   308	    )
   309	    suspend fun getSession(
   310	        deviceId: String,
   311	        bookName: String,
   312	        bookAuthor: String,
   313	        bookUrl: String,
   314	        startTime: Long,
   315	        endTime: Long,
   316	        words: Long
   317	    ): ReadRecordSession?
   318	
```

### 9-5-G grep -n deviceId: '' 命中行
命令：
```
grep -n "deviceId: ''" /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets || echo NO_MATCH
```

原始输出：
```
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:368:    return { deviceId: '', bookName: bookName, bookAuthor: bookAuthor, readTime: 0, lastRead: 0 };
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:548:      deviceId: '',
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:1268:          deviceId: '',
```

BackupRepository.ets：未查到 deviceId: '' 命中行（grep 输出仅含 ReadRecordRepository.ets 三行）。三条命中上下文：
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '360,372p;542,552p;1262,1272p'
```

原始输出：
```
   360	  // ---------------------------------------------------------------- 本书维度
   361	
   362	  /** 按（书名, 作者）取一本书的累计汇总，对应上游 getBookReadTime。 */
   363	  static async loadBookSummaries(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSummary> {
   364	    const summaries = await ReadRecordRepository.loadSummaries(context);
   365	    const matched = summaries.find((item: ReadRecordSummary) =>
   366	      item.bookName === bookName && item.bookAuthor === bookAuthor);
   367	    if (matched !== undefined) { return matched; }
   368	    return { deviceId: '', bookName: bookName, bookAuthor: bookAuthor, readTime: 0, lastRead: 0 };
   369	  }
   370	
   371	  /**
   372	   * 按副本取本书会话并按自然日分组：日倒序、天内按开始时间倒序。
   542	    ReadRecordRepository.activeBookAuthor = '';
   543	    ReadRecordRepository.activeStartTime = 0;
   544	    ReadRecordRepository.activeEndTime = 0;
   545	    ReadRecordRepository.activeChapterIndex = 0;
   546	    if (endTime - startTime < ReadRecordRepository.minimumReadDurationMs) { return; }
   547	    await ReadRecordRepository.saveSession(context, {
   548	      deviceId: '',
   549	      bookName: bookName,
   550	      bookAuthor: bookAuthor,
   551	      bookUrl: bookId,
   552	      startTime: startTime,
  1262	        if (!Number.isFinite(startTime) || !Number.isFinite(endTime) || endTime <= startTime) { continue; }
  1263	        const bookId = decodeURIComponent(fields[1]);
  1264	        const key = `${bookId}\u0000${startTime}\u0000${endTime}`;
  1265	        if (existing.has(key)) { continue; }
  1266	        existing.add(key);
  1267	        const session: ReadRecordSession = {
  1268	          deviceId: '',
  1269	          bookName: ReadRecordRepository.normalizeIdentity(decodeURIComponent(fields[2])),
  1270	          bookAuthor: ReadRecordRepository.normalizeIdentity(decodeURIComponent(fields[3])),
  1271	          bookUrl: bookId,
  1272	          startTime: startTime,
```

### 9-5-H 本地与上游合并规则逐条事实
汇总 readTime：上游 Restore.kt:439 readTime=maxOf(existing.readTime, localRecord.readTime)、:440 lastRead=maxOf(existing.lastRead, localRecord.lastRead)；上游 ReadRecordRepository.kt:967-968 重算 maxOf；本地 ReadRecordRepository.ets:1112 Math.max(found.readTime,item.readTime)、:1113 Math.max(found.lastRead,item.lastRead)；:659 summary.readTime+=duration、:660 summary.lastRead=Math.max(summary.lastRead,session.endTime)。
明细四统计值：上游 Restore.kt:460 readTime=maxOf、:461 readWords=maxOf、:462 firstReadTime=minPositive、:463 lastReadTime=maxOf；上游 ReadRecordRepository.kt:977-984 四项 maxOf/minPositive；本地 ReadRecordRepository.ets:1139 Math.max(readTime)、:1140 Math.max(readWords)、:1141 minPositive(firstReadTime)、:1142 Math.max(lastReadTime)；:641-644 computeDerived 累加/minPositive/Math.max。
会话去重键：上游 Restore.kt:475-483 七实参、:484-485 existing==null 时 insertSession；上游 ReadRecordDao.kt:298-306 SQL WHERE 七字段、:309-317 参数顺序；本地 ReadRecordRepository.ets:1209-1211 sessionIdentity 七段、:1162-1165 seen 判重；字段改名 words↔chapterIndex（BackupRepository.ets:1057、:3149）。
本地 computeDerived 原文（ReadRecordRepository.ets:610-666）：
命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '610,700p'
```

原始输出：
```
   610	
   611	  /**
   612	   * 按会话算出按日明细与书籍汇总。
   613	   *
   614	   * 会话是唯一权威数据源，明细与汇总都是派生结果，所以每次写入后整体重算，
   615	   * 避免增量累加在跨午夜拆分、去重、删除等场景下产生偏差。
   616	   * 把「算」和「写」拆开是为了让存量搬迁能直接复用同一份算法。
   617	   */
   618	  static computeDerived(sessions: ReadRecordSession[]): ReadRecordDerived {
   619	    const detailMap: Map<string, ReadRecordDetail> = new Map<string, ReadRecordDetail>();
   620	    const summaryMap: Map<string, ReadRecordSummary> = new Map<string, ReadRecordSummary>();
   621	    for (const session of sessions) {
   622	      const segments = ReadRecordRepository.splitByDate(session);
   623	      for (const date of segments.keys()) {
   624	        const duration = segments.get(date) ?? 0;
   625	        if (duration <= 0) { continue; }
   626	        const detailKey = `${session.bookName}\u0000${session.bookAuthor}\u0000${date}`;
   627	        const bounds = ReadRecordRepository.boundsOnDate(session, date);
   628	        const existing = detailMap.get(detailKey);
   629	        if (existing === undefined) {
   630	          detailMap.set(detailKey, {
   631	            deviceId: session.deviceId,
   632	            bookName: session.bookName,
   633	            bookAuthor: session.bookAuthor,
   634	            date: date,
   635	            readTime: duration,
   636	            readWords: ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0,
   637	            firstReadTime: bounds[0],
   638	            lastReadTime: bounds[1]
   639	          });
   640	        } else {
   641	          existing.readTime += duration;
   642	          existing.readWords += ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0;
   643	          existing.firstReadTime = ReadRecordRepository.minPositive(existing.firstReadTime, bounds[0]);
   644	          existing.lastReadTime = Math.max(existing.lastReadTime, bounds[1]);
   645	        }
   646	      }
   647	      const summaryKey = `${session.bookName}\u0000${session.bookAuthor}`;
   648	      const summary = summaryMap.get(summaryKey);
   649	      const duration = session.endTime - session.startTime;
   650	      if (summary === undefined) {
   651	        summaryMap.set(summaryKey, {
   652	          deviceId: session.deviceId,
   653	          bookName: session.bookName,
   654	          bookAuthor: session.bookAuthor,
   655	          readTime: duration,
   656	          lastRead: session.endTime
   657	        });
   658	      } else {
   659	        summary.readTime += duration;
   660	        summary.lastRead = Math.max(summary.lastRead, session.endTime);
   661	      }
   662	    }
   663	    const details: ReadRecordDetail[] = Array.from(detailMap.values());
   664	    const summaries: ReadRecordSummary[] = Array.from(summaryMap.values());
   665	    return { details: details, summaries: summaries };
   666	  }
   667	
   668	  /** 按会话重算并写回明细与汇总两张派生表。 */
   669	  private static async rebuildDetailsAndSummaries(context: Context, sessions: ReadRecordSession[]): Promise<void> {
   670	    const store = await RdbStore.getStore(context);
   671	    await RdbSchema.ensure(store);
   672	    // 明细与汇总都是派生数据，重算就是整表替换：一个事务内先清空再逐行写入，
   673	    // 中途失败整体回滚，不会留下「会话已写、派生层还是旧的」的中间态。
   674	    store.beginTransaction();
   675	    try {
   676	      await ReadRecordRepository.rewriteDerived(store, sessions);
   677	      store.commit();
   678	    } catch (error) {
   679	      store.rollBack();
   680	      throw new Error(`阅读记录重算失败：${(error as Error).message}`);
   681	    }
   682	  }
   683	
   684	  /**
   685	   * 用给定会话重算并覆盖明细与汇总两张派生表。
   686	   *
   687	   * 不开事务：调用方负责（运行期路径自己开事务，搬迁路径由 RdbMigration 开）。
   688	   */
   689	  private static async rewriteDerived(
   690	    store: relationalStore.RdbStore,
   691	    sessions: ReadRecordSession[]
   692	  ): Promise<void> {
   693	    const derived = ReadRecordRepository.computeDerived(sessions);
   694	    await store.executeSql(ReadRecordRepository.deleteDetails);
   695	    for (const detail of derived.details) {
   696	      await store.executeSql(ReadRecordRepository.insertDetail, [
   697	        detail.deviceId, detail.bookName, detail.bookAuthor, detail.date,
   698	        detail.readTime, detail.readWords, detail.firstReadTime, detail.lastReadTime
   699	      ]);
   700	    }
```

**本项命令与原始输出摘录**
本项命令：
```
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '1035,1075p'
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '1860,1930p'
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets | sed -n '3075,3165p'
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '1070,1225p'
nl -ba /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/data/dao/ReadRecordDao.kt | sed -n '285,318p'
grep -n "deviceId: ''" /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/BackupRepository.ets /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets || echo NO_MATCH
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '360,372p;542,552p;1262,1272p'
nl -ba /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets | sed -n '610,700p'
```
原始输出摘录：
```
  1046	      if (!ignoredCategories.includes('readRecord')) {
  1057	            words: item.chapterIndex
  1878	      if (entry.name === 'readRecord.json' || entry.name === 'readRecordDetail.json' ||
  1885	        const parsed = BackupRepository.parseReadRecordArray(text);
  1891	          pendingSessions = BackupRepository.toReadRecordSessions(parsed);
  1916	    if (pendingSummaries !== undefined || pendingDetails !== undefined || pendingSessions !== undefined) {
  1917	      await ReadRecordRepository.restoreFromBackup(context,
  3090	  private static parseReadRecordArray(text: string): Object[] {
  3101	  private static toReadRecordSummaries(rows: Object[]): ReadRecordSummary[] {
  3118	  private static toReadRecordDetails(rows: Object[]): ReadRecordDetail[] {
  3138	  private static toReadRecordSessions(rows: Object[]): ReadRecordSession[] {
  3149	        chapterIndex: BackupRepository.readNumber(record, 'words', 0)
  1081	  static async restoreFromBackup(
  1112	            readTime: Math.max(found.readTime, item.readTime),
  1141	            firstReadTime: ReadRecordRepository.minPositive(found.firstReadTime, item.firstReadTime),
  1163	        if (seen.has(key)) { continue; }
  1209	  private static sessionIdentity(item: ReadRecordSession): string {
  1215	  static async exportForBackup(context: Context): Promise<ReadRecordBackupSnapshot> {
   309	    suspend fun getSession(
   310	        deviceId: String,
   316	        words: Long
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:368:    return { deviceId: '', bookName: bookName, bookAuthor: bookAuthor, readTime: 0, lastRead: 0 };
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:548:      deviceId: '',
/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets:1268:          deviceId: '',
```

---

（本文件仅含静态只读采集的原文材料，未修改任何仓库文件。）

# 第10项：本地相关文件现状逐项（只读取证原文材料）

仓库：N:\HarmonyProjects\legado-with-md3-harmonyos（Bash 挂载 /n/HarmonyProjects/legado-with-md3-harmonyos）
前缀：entry/src/main/ets/
全文命令 cwd：/n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets

---

## 1) 文件清单表

| 路径（前缀 entry/src/main/ets/） | wc -l 总行数 | 与阅读记录相关的 struct / class 名 + 行号范围 | 一句话职责（客观描述内容） |
|---|---|---|---|
| components/ReadRecordHeatmap.ets | 210 | `export struct ReadRecordHeatmap` 9–210 | 以年度按周网格画阅读记录热力图，接收按日次数/时长 Map，含五档色阶、月份标签与横向滚动周列。 |
| data/ReadRecordOverview.ets | 268 | `export enum ReadPeriod` 12–18；`export interface DailyTimePoint` 21–25；`export interface ReadBookRanking` 28–32；`export interface ReadRecordOverviewState` 35–50；`export interface OverviewBookProgress` 53–59 | 阅读记录总览计算层，含周期范围、时长、天数、书本数、排行、柱状图数据与热力图数据的计算函数。 |
| data/ReadRecordRepository.ets | 1345 | `interface ReadRecordDerived` 9–12；`export interface ReadRecordBackupSnapshot` 15–19；`export class ReadRecordRepository` 35–1345 | 阅读记录仓储类，对 readRecord / readRecordDetail / readRecordSession 三表做读写、会话派生、时间线、合并、增删与搬迁。 |
| model/ReadRecord.ets | 106 | `export interface ReadRecordSummary` 10–19；`ReadRecordDetail` 22–41；`ReadRecordSession` 44–54；`ReadRecordRepairReport` 57–64；`ReadTimeRecord` 72–82；`BookReadRecordSession` 85–92；`BookReadRecordDay` 95–99；`BookReadRecordPanel` 102–106 | 阅读记录数据模型接口集合，含书籍汇总、按日明细、阅读时段、修复报告、时间线与面板结构。 |
| pages/ReadRecordOverviewPage.ets | 521 | `interface PeriodTab` 25–28；`interface StatItem` 31–34；`interface CalendarCell` 37–40；`struct ReadTimeBarChartCard` 44–129；`struct StatsGridCard` 133–176；`struct TopReadingListCard` 180–225；`struct ReadingCalendarCard` 229–331；`export struct ReadRecordOverviewPage` 335–521 | 阅读记录总览页，按周期选择器、日期导航、柱状图、统计格、跨书热力图、时长榜、读书日历排布子组件。 |
| pages/ProfileSubPages.ets | 5105 | `export struct ReadRecordsPage` 起于 3438（下一个顶层 struct CacheManagementPage 起于 4334）；`struct ReadRecordOptionRow` 起于 4556（下一个顶层 struct CacheEmptySection 起于 4578）；`export struct BookSourceManagePage` 36 等 | “我的”菜单下二级页面集合，含 ReadRecordsPage 阅读记录页与缓存管理页中的 ReadRecordOptionRow。 |
| pages/BookInfoPage.ets | 1207 | `export struct BookInfoPage` 起于 29（下一个顶层 struct BookTypeChoice 起于 1147）；`struct BookTypeChoice` 1147；`struct BookInfoTag` 1161；`struct BookInfoAction` 1172 | 书籍详情页，含阅读记录面板显隐状态、`onLoadBookReadRecord` 回调声明与面板渲染代码。 |
| pages/HomePage.ets | 510 | `export struct HomePage` 起于 17（下一个顶层 struct SummaryCard 起于 477）；`struct SummaryCard` 477 | 主页，含“阅读时长”摘要卡与 `onOpenReadRecords` 回调字段。 |
| pages/Index.ets | 11391 | `struct Index` 起于 201（下一个顶层 struct TabItem 起于 11339）；`struct TabItem` 11339 | 应用根组件，声明各页面导入与页签结构。 |
| data/RdbSchema.ets | 634 | `export class RdbSchema` 15–634 | 建表 SQL 与版本管理，含各表 CREATE TABLE 常量、`allStatements` 数组与 `ensure()`。 |
| data/BackupRepository.ets | 3865 | `interface AndroidReadRecordSessionRecord` 起于 70；`interface AndroidReadConfigBackupRecord` 起于 247；`export class BackupRepository` 起于 410（文件末行 3865） | 备份与恢复仓储，含 Android 阅读记录会话备份结构、预览与还原结果接口。 |
| data/BookRepository.ets | 3383 | `export class BookRepository` 起于 155（文件末行 3383）；`interface StoredReadConfig` 起于 25 | 书籍仓储类，含书籍/章节读写、目录处理、本地导入与搬迁方法。 |
| data/RdbCleanup.ets | 134 | `export class RdbCleanup` 23–134 | 清理已迁走的 preferences 老数据。 |
| data/RdbMigration.ets | 163 | `export class RdbMigration` 28–163 | 存量数据搬迁骨架，含三批事务搬迁与标记写入。 |

**本项命令与原始输出摘录**

命令：
```
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
for f in components/ReadRecordHeatmap.ets data/ReadRecordOverview.ets data/ReadRecordRepository.ets model/ReadRecord.ets pages/ReadRecordOverviewPage.ets pages/ProfileSubPages.ets pages/BookInfoPage.ets pages/HomePage.ets pages/Index.ets data/RdbSchema.ets data/BackupRepository.ets data/BookRepository.ets data/RdbCleanup.ets data/RdbMigration.ets; do
  if [ -f "$f" ]; then printf '%-45s ' "$f"; wc -l < "$f"; else echo "$f :: NOT FOUND"; fi
done
```
输出原文：
```
components/ReadRecordHeatmap.ets              210
data/ReadRecordOverview.ets                   268
data/ReadRecordRepository.ets                 1345
model/ReadRecord.ets                          106
pages/ReadRecordOverviewPage.ets              521
pages/ProfileSubPages.ets                     5105
pages/BookInfoPage.ets                        1207
pages/HomePage.ets                            510
pages/Index.ets                               11391
data/RdbSchema.ets                            634
data/BackupRepository.ets                     3865
data/BookRepository.ets                       3383
data/RdbCleanup.ets                           134
data/RdbMigration.ets                         163
```

命令：
```
grep -nE '^[[:space:]]*(export[[:space:]]+)?(struct|class|interface|enum)[[:space:]]+[A-Za-z_]' "$f"
```
输出原文（14 文件合并，按文件分段）：
```
===== components/ReadRecordHeatmap.ets =====
9:export struct ReadRecordHeatmap {
===== data/ReadRecordOverview.ets =====
12:export enum ReadPeriod {
21:export interface DailyTimePoint {
28:export interface ReadBookRanking {
35:export interface ReadRecordOverviewState {
53:export interface OverviewBookProgress {
===== data/ReadRecordRepository.ets =====
9:interface ReadRecordDerived {
15:export interface ReadRecordBackupSnapshot {
35:export class ReadRecordRepository {
===== model/ReadRecord.ets =====
10:export interface ReadRecordSummary {
22:export interface ReadRecordDetail {
44:export interface ReadRecordSession {
57:export interface ReadRecordRepairReport {
72:export interface ReadTimeRecord {
85:export interface BookReadRecordSession {
95:export interface BookReadRecordDay {
102:export interface BookReadRecordPanel {
===== pages/ReadRecordOverviewPage.ets =====
25:interface PeriodTab {
31:interface StatItem {
37:interface CalendarCell {
44:struct ReadTimeBarChartCard {
133:struct StatsGridCard {
180:struct TopReadingListCard {
229:struct ReadingCalendarCard {
335:export struct ReadRecordOverviewPage {
===== pages/ProfileSubPages.ets =====
36:export struct BookSourceManagePage {
243:export struct ReplaceRulesPage {
790:export struct ReplaceRuleEditPage {
1263:export struct ReplaceRuleGroupSheet {
1377:struct ReplaceScopeChip {
1394:interface ReplaceRuleClipboardData {
1407:export interface RuleListEntry {
1415:struct RuleListBody {
1535:export struct TxtTocRulesPage {
2135:interface TxtRuleMatchRange {
2140:interface TxtRuleTestLine {
2145:interface TxtRuleClipboardData {
2154:export struct DictionaryRulesPage {
2437:interface DictionaryRuleClipboardData {
2446:export struct DictionaryRuleEditPage {
2616:export struct HighlightTagRulesPage {
2889:interface HighlightTagRuleClipboardData {
2898:export struct HighlightTagRuleEditPage {
3050:export interface BookmarkBookSummary {
3064:export interface BookmarkEntrySummary {
3083:export struct AllBookmarksPage {
3359:struct BookmarkOverviewCard {
3403:struct BookmarkEntryCard {
3438:export struct ReadRecordsPage {
4334:export struct CacheManagementPage {
4556:struct ReadRecordOptionRow {
4578:struct CacheEmptySection {
4596:struct CacheBookCard {
4646:export struct AboutAppPage {
4728:struct AboutQuickAction {
4746:struct AboutActionRow {
4765:export struct AppSettingsHomePage {
4819:struct SettingsPageHeader {
4841:export struct AiChatPage {
4987:struct ModuleHeader {
5013:struct ModuleSearch {
5036:struct ModuleTab {
5050:struct ModuleEmpty {
5066:struct MetricCard {
5084:struct FileCategoryRow {
===== pages/BookInfoPage.ets =====
29:export struct BookInfoPage {
1147:struct BookTypeChoice {
1161:struct BookInfoTag {
1172:struct BookInfoAction {
===== pages/HomePage.ets =====
17:export struct HomePage {
477:struct SummaryCard {
===== pages/Index.ets =====
201:struct Index {
11339:struct TabItem {
===== data/RdbSchema.ets =====
15:export class RdbSchema {
===== data/BackupRepository.ets =====
70:interface AndroidReadRecordSessionRecord {
81:interface HighlightRuleParseOutcome {
86:export interface BackupEntryPreview {
92:export interface BackupPreview {
100:export interface BackupSelection {
105:export interface BackupIgnoreLists {
110:export interface BackupCategoryOption {
118:export interface XmlPreferenceEntry {
125:export interface RestoreResult {
209:interface AndroidBookBackupRecord {
247:interface AndroidReadConfigBackupRecord {
386:interface JsonStringResult {
391:interface RestoredBookProgress {
398:interface AndroidPreferenceKeyGroups {
410:export class BackupRepository {
===== data/BookRepository.ets =====
25:interface StoredReadConfig {
60:interface ChapterTextRange {
65:interface NoTocChapterLayout {
71:interface ChapterSplit {
80:export interface CreatedLocalBook {
94:export interface ParsedBookName {
100:export interface ChapterReplaceResult {
106:interface LegacyBookChapters {
114:interface LegacyBooksResult {
119:export interface NoTocBookRefreshResult {
129:export interface TocRefreshResult {
143:export interface TocRulePreviewResult {
149:export interface TocRulePreviewChunk {
155:export class BookRepository {
===== data/RdbCleanup.ets =====
23:export class RdbCleanup {
===== data/RdbMigration.ets =====
28:export class RdbMigration {
```

---

## 2) RdbSchema.ets 三张阅读记录表 CREATE TABLE 语句原文 + version 当前值 + ensure()

文件：entry/src/main/ets/data/RdbSchema.ets

### 2.1 version 当前值（data/RdbSchema.ets:16–17）

```
16	  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。ZIP 兼容总账批 3 追加五张 G2 表（dictRules / homepage_modules / homepage_custom_sets / highlight_tag_rules / tag_group_rules）后升到 4；httpTTS 数据层追加 `httpTTS` 与 `read_aloud_voices` 两张表及一个唯一索引后升到 5；老库靠 ensure() 里的 IF NOT EXISTS 补齐；books 表补 format 列后升到 6；第七批（server 类）追加 `servers` 表与排序索引后升到 7；第八批（高亮规则边框）给 highlightRules 补 borderColor / borderWidth / borderRadius 三列后升到 8；朗读批 8 给 httpTTS 补 textParam / speedParam / toneParam 三个本地扩展列后升到 9。 */
17	  static readonly version: number = 9;
```

### 2.2 createReadRecord（data/RdbSchema.ets:310–322）

```
310	/**
311	* readRecord：上游 ReadRecord.kt，主键 (deviceId, bookName, bookAuthor)。
312	* deviceId 本地恒为空串（上游 Restore.kt 的 LOCAL_READ_RECORD_DEVICE_ID = ""）。
313	*/
314	static readonly createReadRecord: string =
315	  'CREATE TABLE IF NOT EXISTS `readRecord` (' +
316	    '`deviceId` TEXT NOT NULL, ' +
317	    '`bookName` TEXT NOT NULL, ' +
318	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
319	    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
320	    '`lastRead` INTEGER NOT NULL DEFAULT 0, ' +
321	    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)' +
322	  ')';
```
字段名与类型（data/RdbSchema.ets:316–321）：`deviceId` TEXT NOT NULL；`bookName` TEXT NOT NULL；`bookAuthor` TEXT NOT NULL DEFAULT ''；`readTime` INTEGER NOT NULL DEFAULT 0；`lastRead` INTEGER NOT NULL DEFAULT 0；PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)。

### 2.3 createReadRecordDetail（data/RdbSchema.ets:324–336）

```
324	/** readRecordDetail：上游 ReadRecordDetail.kt，主键 (deviceId, bookName, bookAuthor, date)。 */
325	static readonly createReadRecordDetail: string =
326	  'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
327	    '`deviceId` TEXT NOT NULL, ' +
328	    '`bookName` TEXT NOT NULL, ' +
329	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
330	    '`date` TEXT NOT NULL, ' +
331	    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
332	    '`readWords` INTEGER NOT NULL DEFAULT 0, ' +
333	    '`firstReadTime` INTEGER NOT NULL DEFAULT 0, ' +
334	    '`lastReadTime` INTEGER NOT NULL DEFAULT 0, ' +
335	    'PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)' +
336	  ')';
```
字段名与类型（data/RdbSchema.ets:327–335）：`deviceId` TEXT NOT NULL；`bookName` TEXT NOT NULL；`bookAuthor` TEXT NOT NULL DEFAULT ''；`date` TEXT NOT NULL；`readTime` INTEGER NOT NULL DEFAULT 0；`readWords` INTEGER NOT NULL DEFAULT 0；`firstReadTime` INTEGER NOT NULL DEFAULT 0；`lastReadTime` INTEGER NOT NULL DEFAULT 0；PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)。

### 2.4 createReadRecordSession（data/RdbSchema.ets:338–352）

```
338	/**
339	* readRecordSession：上游 ReadRecordSession.kt，主键 id 自增。
340	* words 列名是上游原样：它存的是本次阅读所在的章节序号，不是字数。
341	*/
342	static readonly createReadRecordSession: string =
343	  'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
344	    '`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, ' +
345	    '`deviceId` TEXT NOT NULL, ' +
346	    '`bookName` TEXT NOT NULL, ' +
347	    "`bookAuthor` TEXT NOT NULL DEFAULT '', " +
348	    "`bookUrl` TEXT NOT NULL DEFAULT '', " +
349	    '`startTime` INTEGER NOT NULL, ' +
350	    '`endTime` INTEGER NOT NULL, ' +
351	    '`words` INTEGER NOT NULL' +
352	  ')';
```
字段名与类型（data/RdbSchema.ets:344–351）：`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL；`deviceId` TEXT NOT NULL；`bookName` TEXT NOT NULL；`bookAuthor` TEXT NOT NULL DEFAULT ''；`bookUrl` TEXT NOT NULL DEFAULT ''；`startTime` INTEGER NOT NULL；`endTime` INTEGER NOT NULL；`words` INTEGER NOT NULL。

### 2.5 三表在 allStatements 中的登记（data/RdbSchema.ets:560–562）

```
560	    RdbSchema.createReadRecord,
561	    RdbSchema.createReadRecordDetail,
562	    RdbSchema.createReadRecordSession,
```

### 2.6 ensure() 全文（data/RdbSchema.ets:584–633）

```
584	  /**
585	   * 全部语句都是 IF NOT EXISTS，重复执行无副作用，
586	   * 所以不需要按版本号分支——新增表时往 allStatements 追加即可。
587	   */
588	  static async ensure(store: relationalStore.RdbStore): Promise<void> {
589	    for (let index = 0; index < RdbSchema.allStatements.length; index++) {
590	      const statement = RdbSchema.allStatements[index];
591	      if (statement === undefined) { continue; }
592	      await store.executeSql(statement);
593	    }
594	    // books.format 是后加的列：CREATE TABLE IF NOT EXISTS 不会给老库补列，
595	    // 必须单独 ALTER；ensure() 会被反复调用，所以只能靠吞「duplicate column」做到幂等。
596	    try {
597	      await store.executeSql("ALTER TABLE books ADD COLUMN format TEXT NOT NULL DEFAULT ''");
598	    } catch (_) {
599	      // 列已存在（duplicate column name）是正常路径，不记错误
600	    }
601	    // highlightRules 三个边框列是后加的：CREATE TABLE IF NOT EXISTS 不会给老库补列。
602	    // 与 books.format 同样靠吞「duplicate column」做到幂等。
603	    try {
604	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderColor INTEGER");
605	    } catch (_) {
606	      // 列已存在（duplicate column name）是正常路径，不记错误
607	    }
608	    try {
609	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderWidth REAL NOT NULL DEFAULT 1");
610	    } catch (_) {
611	    }
612	    try {
613	      await store.executeSql("ALTER TABLE highlightRules ADD COLUMN borderRadius REAL NOT NULL DEFAULT 4");
614	    } catch (_) {
615	    }
616	    // 朗读批 8：httpTTS 三个本地扩展列。老库靠吞「duplicate column」做到幂等，
617	    // 新库 createHttpTts 已含这三列、ALTER 走到 duplicate 分支被吞，两条路径都安全。
618	    try {
619	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN textParam TEXT NOT NULL DEFAULT 'text'");
620	    } catch (_) {
621	    }
622	    try {
623	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN speedParam TEXT NOT NULL DEFAULT 'speed'");
624	    } catch (_) {
625	    }
626	    try {
627	      await store.executeSql("ALTER TABLE httpTTS ADD COLUMN toneParam TEXT NOT NULL DEFAULT 'tone'");
628	    } catch (_) {
629	    }
630	    if (store.version !== RdbSchema.version) {
631	      store.version = RdbSchema.version;
632	    }
633	  }
```
ensure() 函数签名（data/RdbSchema.ets:588）：`static async ensure(store: relationalStore.RdbStore): Promise<void>`
ensure() 内的 ALTER 分支原文对象：`books`（597）、`highlightRules`（604、609、613）、`httpTTS`（619、623、627）；三张阅读记录表的 CREATE 语句通过 `allStatements` 循环（589–593）逐条执行。

**本项命令与原始输出摘录**

命令：
```
grep -n 'CREATE TABLE' data/RdbSchema.ets
grep -niE 'read.?record|read.?time|book.?read' data/RdbSchema.ets | head -80
grep -niE 'version' data/RdbSchema.ets | head -40
grep -n 'ensure' data/RdbSchema.ets | head -40
grep -n 'allStatements' data/RdbSchema.ets
```
输出原文：
```
===== CREATE TABLE 命中 =====
21:    'CREATE TABLE IF NOT EXISTS bookmarks (' +
42:    'CREATE TABLE IF NOT EXISTS book_marks (' +
66:    'CREATE TABLE IF NOT EXISTS search_content_history (' +
83:    'CREATE TABLE IF NOT EXISTS `book_groups` (' +
101:    'CREATE TABLE IF NOT EXISTS `replace_rules` (' +
125:    'CREATE TABLE IF NOT EXISTS `txtTocRules` (' +
142:    'CREATE TABLE IF NOT EXISTS `highlightRules` (' +
187:    'CREATE TABLE IF NOT EXISTS `book_content_processes` (' +
227:    'CREATE TABLE IF NOT EXISTS `books` (' +
281:    'CREATE TABLE IF NOT EXISTS `chapters` (' +
315:    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
326:    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
343:    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
359:    'CREATE TABLE IF NOT EXISTS `dictRules` (' +
369:    'CREATE TABLE IF NOT EXISTS `homepage_modules` (' +
390:    'CREATE TABLE IF NOT EXISTS `homepage_custom_sets` (' +
398:    'CREATE TABLE IF NOT EXISTS `highlight_tag_rules` (' +
408:    'CREATE TABLE IF NOT EXISTS `tag_group_rules` (' +
421:    'CREATE TABLE IF NOT EXISTS `httpTTS` (' +
444:    'CREATE TABLE IF NOT EXISTS `read_aloud_voices` (' +
470:    'CREATE TABLE IF NOT EXISTS `book_sources` (' +
482:    'CREATE TABLE IF NOT EXISTS `rssSources` (' +
493:    'CREATE TABLE IF NOT EXISTS `rssStars` (' +
507:    'CREATE TABLE IF NOT EXISTS `ruleSubs` (' +
522:    'CREATE TABLE IF NOT EXISTS `servers` (' +
594:    // books.format 是后加的列：CREATE TABLE IF NOT EXISTS 不会给老库补列，
601:    // highlightRules 三个边框列是后加的：CREATE TABLE IF NOT EXISTS 不会给老库补列。
===== read/reading 相关表名命中 =====
256:    '`disableReadRecord` INTEGER NOT NULL DEFAULT 0, ' +
311:   * readRecord：上游 ReadRecord.kt，主键 (deviceId, bookName, bookAuthor)。
312:   * deviceId 本地恒为空串（上游 Restore.kt 的 LOCAL_READ_RECORD_DEVICE_ID = ""）。
314:  static readonly createReadRecord: string =
315:    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
319:    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
324:  /** readRecordDetail：上游 ReadRecordDetail.kt，主键 (deviceId, bookName, bookAuthor, date)。 */
325:  static readonly createReadRecordDetail: string =
326:    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
331:    '`readTime` INTEGER NOT NULL DEFAULT 0, ' +
333:    '`firstReadTime` INTEGER NOT NULL DEFAULT 0, ' +
334:    '`lastReadTime` INTEGER NOT NULL DEFAULT 0, ' +
339:   * readRecordSession：上游 ReadRecordSession.kt，主键 id 自增。
342:  static readonly createReadRecordSession: string =
343:    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
560:    RdbSchema.createReadRecord,
561:    RdbSchema.createReadRecordDetail,
562:    RdbSchema.createReadRecordSession,
===== version 命中 =====
16:  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。ZIP 兼容总账批 3 追加五张 G2 表（dictRules / homepage_modules / homepage_custom_sets / highlight_tag_rules / tag_group_rules）后升到 4；httpTTS 数据层追加 `httpTTS` 与 `read_aloud_voices` 两张表及一个唯一索引后升到 5；老库靠 ensure() 里的 IF NOT EXISTS 补齐；books 表补 format 列后升到 6；第七批（server 类）追加 `servers` 表与排序索引后升到 7；第八批（高亮规则边框）给 highlightRules 补 borderColor / borderWidth / borderRadius 三列后升到 8；朗读批 8 给 httpTTS 补 textParam / speedParam / toneParam 三个本地扩展列后升到 9。 */
17:  static readonly version: number = 9;
203:    '`schemaVersion` INTEGER NOT NULL, ' +
630:    if (store.version !== RdbSchema.version) {
631:      store.version = RdbSchema.version;
===== ensure 命中 =====
16:  /** 当前 schema 版本，与 RdbStore.version 比对决定是否建表。ZIP 兼容总账批 3 追加五张 G2 表（dictRules / homepage_modules / homepage_custom_sets / highlight_tag_rules / tag_group_rules）后升到 4；httpTTS 数据层追加 `httpTTS` 与 `read_aloud_voices` 两张表及一个唯一索引后升到 5；老库靠 ensure() 里的 IF NOT EXISTS 补齐；books 表补 format 列后升到 6；第七批（server 类）追加 `servers` 表与排序索引后升到 7；第八批（高亮规则边框）给 highlightRules 补 borderColor / borderWidth / borderRadius 三列后升到 8；朗读批 8 给 httpTTS 补 textParam / speedParam / toneParam 三个本地扩展列后升到 9。 */
588:  static async ensure(store: relationalStore.RdbStore): Promise<void> {
595:    // 必须单独 ALTER；ensure() 会被反复调用，所以只能靠吞「duplicate column」做到幂等。
===== allStatements 命中 =====
537:  private static readonly allStatements: string[] = [
586:   * 所以不需要按版本号分支——新增表时往 allStatements 追加即可。
589:    for (let index = 0; index < RdbSchema.allStatements.length; index++) {
590:      const statement = RdbSchema.allStatements[index];
```

---

## 3) RdbCleanup.ets 与 RdbMigration.ets：grep 命中行 + 上下文

### 3.1 data/RdbCleanup.ets

grep -n 'readRecord' 命中：109 行（唯一命中）
grep -n 'ReadRecord' 命中：（grep 无输出）
grep -ni 'readrecord' 命中：109 行

上下文原文（data/RdbCleanup.ets:107–113）：
```
107	    // legado_read_records：sessions_v1 是第三批的搬迁源；details_v1 / summaries_v1
108	    // 是第三批之前的老格式（会话、日明细、汇总三份平铺），第三批起明细与汇总改为
109	    // 从 readRecordSession 派生进 readRecordDetail / readRecord 两张表，
110	    // 代码里已无任何读取点（grep 零命中），一并删掉
111	    await RdbCleanup.deleteKeys(context, 'legado_read_records',
112	      ['sessions_v1', 'details_v1', 'summaries_v1']);
113	    await RdbCleanup.deleteKeys(context, 'legado_replace_rules', ['rules_v1', 'book_overrides_v1']);
```

### 3.2 data/RdbMigration.ets

grep -n 'readRecord' 命中：（grep 无输出）
grep -n 'ReadRecord' 命中：13、140、141 行
grep -ni 'readrecord' 命中：13、140、141 行

命中行原文：
```
13:import { ReadRecordRepository } from './ReadRecordRepository';
140:        await ReadRecordRepository.migrateFromPreferences(context, store);
141:        await ReadRecordRepository.migrateLegacyInto(context, store);
```

上下文原文（data/RdbMigration.ets:131–149）：
```
131	  private static async migrateThirdBatch(context: Context): Promise<boolean> {
132	    if (await RdbMigration.isDone(context, RdbMigration.markerKeyV3)) {
133	      return false;
134	    }
135	    try {
136	      const store = await RdbStore.getStore(context);
137	      await RdbSchema.ensure(store);
138	      store.beginTransaction();
139	      try {
140	        await ReadRecordRepository.migrateFromPreferences(context, store);
141	        await ReadRecordRepository.migrateLegacyInto(context, store);
142	        await BookRepository.migrateFromPreferences(context, store);
143	        store.commit();
144	      } catch (error) {
145	        store.rollBack();
146	        throw new Error(`搬迁写入失败：${error instanceof Error ? error.message : String(error)}`);
147	      }
148	      await RdbMigration.writeMarker(context, RdbMigration.markerKeyV3);
149	      return true;
```
函数签名（data/RdbMigration.ets:131）：`private static async migrateThirdBatch(context: Context): Promise<boolean>`

**本项命令与原始输出摘录**

命令：
```
for F in data/RdbCleanup.ets data/RdbMigration.ets; do
  echo "===== $F : grep -n readRecord (大小写敏感) ====="
  grep -n 'readRecord' "$F" || echo '(grep 无输出)'
  echo "===== $F : grep -n ReadRecord (大小写敏感) ====="
  grep -n 'ReadRecord' "$F" || echo '(grep 无输出)'
  echo "===== $F : grep -ni readrecord (不区分大小写) ====="
  grep -ni 'readrecord' "$F" || echo '(grep 无输出)'
done
```
输出原文：
```
===== data/RdbCleanup.ets : grep -n readRecord (大小写敏感) =====
109:    // 从 readRecordSession 派生进 readRecordDetail / readRecord 两张表，
===== data/RdbCleanup.ets : grep -n ReadRecord (大小写敏感) =====
(grep 无输出)
===== data/RdbCleanup.ets : grep -ni readrecord (不区分大小写) =====
109:    // 从 readRecordSession 派生进 readRecordDetail / readRecord 两张表，
===== data/RdbMigration.ets : grep -n readRecord (大小写敏感) =====
(grep 无输出)
===== data/RdbMigration.ets : grep -n ReadRecord (大小写敏感) =====
13:import { ReadRecordRepository } from './ReadRecordRepository';
140:        await ReadRecordRepository.migrateFromPreferences(context, store);
141:        await ReadRecordRepository.migrateLegacyInto(context, store);
===== data/RdbMigration.ets : grep -ni readrecord (不区分大小写) =====
13:import { ReadRecordRepository } from './ReadRecordRepository';
140:        await ReadRecordRepository.migrateFromPreferences(context, store);
141:        await ReadRecordRepository.migrateLegacyInto(context, store);
```

---

## 4) ReadRecordOverviewPage.ets 结构（@Builder 名与行号、build() 四小节行号范围）

文件：entry/src/main/ets/pages/ReadRecordOverviewPage.ets

文件头注释原文（1–7 行）：
```
1	/**
2	 * 阅读记录总览页。
3	 *
4	 * 布局顺序照上游 ReadRecordOverviewScreen.kt:99-192：
5	 * 周期选择器 → 日期导航 → 柱状图 → 统计格 → 跨书热力图 → 时长榜 → 读书日历。
6	 * 计算口径全部在 data/ReadRecordOverview.ets，这里只负责把结构画出来。
7	 */
```

@Builder 名与行号：全文件 `@Builder` 命中 1 处 —— 154 行 `@Builder`，155 行 `StatCell(item: StatItem)`（位于 `struct StatsGridCard` 内）。
```
154:  @Builder
```

build() 命中行号：95（ReadTimeBarChartCard）、163（StatsGridCard）、194（TopReadingListCard）、295（ReadingCalendarCard）、440（ReadRecordOverviewPage）。

主组件 `export struct ReadRecordOverviewPage` 的 `build()`（440–521）中四个小节行号范围：

- 柱状图：478–482 行（ReadTimeBarChartCard 调用在 480 行）
```
478	          // 柱状图：ALL 档整卡不渲染。
479	          if (this.period !== ReadPeriod.ALL && this.overview().dailyTimeData.length > 0) {
480	            ReadTimeBarChartCard({ data: this.overview().dailyTimeData, period: this.period })
481	              .margin({ bottom: 12 })
482	          }
```
- 五格统计：483–489 行（StatsGridCard 调用在 483 行，五个入参见 484–488 行）
```
483	          StatsGridCard({
484	            totalTime: this.overview().totalTime,
485	            readingDays: this.overview().readingDays,
486	            totalBooks: this.overview().totalBooks,
487	            finishedBooks: this.overview().finishedBooks,
488	            readingBooks: this.overview().readingBooks
489	          }).margin({ bottom: 12 })
```
- 时长榜：503–509 行（TopReadingListCard 调用在 504 行）
```
503	          if (this.overview().topBooks.length > 0) {
504	            TopReadingListCard({
505	              topBooks: this.overview().topBooks,
506	              books: this.books,
507	              onOpenBook: (name: string, author: string) => this.onOpenBook(name, author)
508	            }).margin({ bottom: 12 })
509	          }
```
- 读书日历：510–514 行（ReadingCalendarCard 调用在 510 行）
```
510	          ReadingCalendarCard({
511	            referenceDate: this.referenceDate.length > 0 ? this.referenceDate : this.todayKey(),
512	            dailyTopBook: this.overview().dailyTopBook,
513	            books: this.books
514	          }).margin({ bottom: 16 })
```

四个卡片的 struct 边界（顶层括号行）：ReadTimeBarChartCard 44–129；StatsGridCard 133–176；TopReadingListCard 180–225；ReadingCalendarCard 229–331；ReadRecordOverviewPage 335–521。

**本项命令与原始输出摘录**

命令：
```
grep -nE '@Builder' pages/ReadRecordOverviewPage.ets
grep -nE '(^|[[:space:]])build[[:space:]]*\(' pages/ReadRecordOverviewPage.ets
grep -nE 'ReadTimeBarChartCard|StatsGridCard|TopReadingListCard|ReadingCalendarCard|柱状|统计|时长|日历|Calendar|BarChart|TopReading' pages/ReadRecordOverviewPage.ets
grep -nE '^(@Component|struct |export struct |})' pages/ReadRecordOverviewPage.ets | head -60
sed -n '435,521p' pages/ReadRecordOverviewPage.ets | awk '{printf "%d\t%s\n", NR+434, $0}'
sed -n '148,180p' pages/ReadRecordOverviewPage.ets | awk '{printf "%d\t%s\n", NR+147, $0}'
```
输出原文：
```
===== @Builder 命中 =====
154:  @Builder
===== build() 命中 =====
95:  build() {
163:  build() {
194:  build() {
295:  build() {
440:  build() {
===== 小节/关键词命中 (柱状图/五格/时长榜/日历) =====
5: * 周期选择器 → 日期导航 → 柱状图 → 统计格 → 跨书热力图 → 时长榜 → 读书日历。
30:/** 统计格的一格。 */
37:interface CalendarCell {
42:/** 柱状图卡片：柱高按 time / roundedMax，五档取整由数据层算好。 */
44:struct ReadTimeBarChartCard {
97:      Text('阅读时长').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
131:/** 统计格：两列一行，五格，最后一格右侧空出。 */
133:struct StatsGridCard {
178:/** 阅读时长榜：最多 10 条，前三名序号用主色，整行可点跳书。 */
180:struct TopReadingListCard {
196:      Text('阅读时长榜').fontSize(16).fontWeight(FontWeight.Medium)
227:/** 读书日历：当月按周铺格，有当日最多阅读的书时铺封面，不可点。 */
229:struct ReadingCalendarCard {
269:  private calendarCells(): CalendarCell[] {
270:    const cells: CalendarCell[] = [];
297:      Text('读书日历').fontSize(16).fontWeight(FontWeight.Medium)
306:        ForEach(this.calendarCells(), (cell: CalendarCell, index: number) => {
327:        }, (cell: CalendarCell, index: number) => `${index}_${cell.dateKey}`)
478:          // 柱状图：ALL 档整卡不渲染。
480:            ReadTimeBarChartCard({ data: this.overview().dailyTimeData, period: this.period })
483:          StatsGridCard({
490:          // 跨书热力图：时长模式、不可点，数据用全部明细聚合值。
504:            TopReadingListCard({
510:          ReadingCalendarCard({
===== struct 边界确认 =====
22:} from '../data/ReadRecordOverview';
28:}
34:}
40:}
43:@Component
44:struct ReadTimeBarChartCard {
129:}
132:@Component
133:struct StatsGridCard {
176:}
179:@Component
180:struct TopReadingListCard {
225:}
228:@Component
229:struct ReadingCalendarCard {
331:}
334:@Component
335:export struct ReadRecordOverviewPage {
521:}
```

---

## 5) ReadRecordHeatmap.ets 全文（210 行，整份带行号）

文件：entry/src/main/ets/components/ReadRecordHeatmap.ets

```
1	/**
2	 * 阅读记录热力图：年度按周网格，对应上游 HeatmapCalendarSection +
3	 * ui/widget/components/heatmap/HeatmapCalendarComponents.kt。
4	 *
5	 * 上游是 Jetpack Compose 的 LazyRow；ArkUI 没有 LazyRow 组件，这里用横向
6	 * Scroll + Row 承载周列，启动时滚到最后一列，效果一致。
7	 */
8	@Component
9	export struct ReadRecordHeatmap {
10	  /** 每日阅读次数，键为 yyyy-MM-dd。 */
11	  @Prop dailyReadCounts: Map<string, number> = new Map<string, number>();
12	  /** 每日阅读时长（毫秒），键为 yyyy-MM-dd。 */
13	  @Prop dailyReadTimes: Map<string, number> = new Map<string, number>();
14	  /** 当前选中日期，空串表示未选中。 */
15	  @Prop selectedDate: string = '';
16	  /** 0 = 次数，1 = 时长；对应上游 HeatmapMode.COUNT / TIME。 */
17	  @Prop mode: number = 1;
18	  onDateSelected: (date: string) => void = (_date: string) => {};
19	
20	  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
21	  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
22	
23	  private heatmapScroller: Scroller = new Scroller();
24	
25	  /** 单元格 16vp、间距 4vp、圆角 4vp，对应上游 HeatmapConfig 默认值。 */
26	  private readonly cellSize: number = 16;
27	  private readonly cellSpacing: number = 4;
28	  private readonly cellRadius: number = 4;
29	
30	  private toDateKey(date: Date): string {
31	    const year = date.getFullYear().toString();
32	    const month = (date.getMonth() + 1).toString().padStart(2, '0');
33	    const day = date.getDate().toString().padStart(2, '0');
34	    return `${year}-${month}-${day}`;
35	  }
36	
37	  private parseDateKey(key: string): Date {
38	    const parts = key.split('-');
39	    return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
40	  }
41	
42	  private addDays(date: Date, amount: number): Date {
43	    const next = new Date(date.getTime());
44	    next.setDate(next.getDate() + amount);
45	    return next;
46	  }
47	
48	  private addMonths(date: Date, amount: number): Date {
49	    const next = new Date(date.getTime());
50	    next.setMonth(next.getMonth() + amount);
51	    return next;
52	  }
53	
54	  /** 有数据的最早/最晚日期；起始再往前推一个月，与上游 rememberDateRange 一致。 */
55	  private dateBounds(): string[] {
56	    const keys: string[] = [];
57	    const collect = (source: Map<string, number>): void => {
58	      for (const key of Array.from(source.keys())) {
59	        if ((source.get(key) ?? 0) > 0 && !keys.includes(key)) { keys.push(key); }
60	      }
61	    };
62	    collect(this.dailyReadCounts);
63	    collect(this.dailyReadTimes);
64	    keys.sort();
65	    if (keys.length === 0) {
66	      const today = this.toDateKey(new Date());
67	      return [today, today];
68	    }
69	    const first = this.addMonths(this.parseDateKey(keys[0]), -1);
70	    return [this.toDateKey(first), keys[keys.length - 1]];
71	  }
72	
73	  /** 周一起算，首周补空位，按 7 天切列；与上游 rememberWeeks 一致。 */
74	  private buildWeeks(): string[][] {
75	    const bounds = this.dateBounds();
76	    const start = this.parseDateKey(bounds[0]);
77	    const end = this.parseDateKey(bounds[1]);
78	    const days: string[] = [];
79	    let cursor = start;
80	    while (cursor.getTime() <= end.getTime()) {
81	      days.push(this.toDateKey(cursor));
82	      cursor = this.addDays(cursor, 1);
83	    }
84	    const offset = (start.getDay() + 6) % 7;
85	    const padded: string[] = [];
86	    for (let i = 0; i < offset; i++) { padded.push(''); }
87	    for (const day of days) { padded.push(day); }
88	    const weeks: string[][] = [];
89	    for (let i = 0; i < padded.length; i += 7) { weeks.push(padded.slice(i, i + 7)); }
90	    return weeks;
91	  }
92	
93	  private maxValue(): number {
94	    const values = this.mode === 1 ? this.dailyReadTimes : this.dailyReadCounts;
95	    let max = 0;
96	    for (const value of Array.from(values.values())) {
97	      if (value > max) { max = value; }
98	    }
99	    return max < 1 ? 1 : max;
100	  }
101	
102	  /** 五档刻度，fraction 与上游 HeatmapScale.levelOf 同阈值。 */
103	  private levelOf(day: string): number {
104	    if (day.length === 0) { return 0; }
105	    const value = this.mode === 1 ? (this.dailyReadTimes.get(day) ?? 0) : (this.dailyReadCounts.get(day) ?? 0);
106	    const fraction = value / this.maxValue();
107	    if (fraction <= 0) { return 0; }
108	    if (fraction < 0.25) { return 1; }
109	    if (fraction < 0.5) { return 2; }
110	    if (fraction < 0.75) { return 3; }
111	    return 4;
112	  }
113	
114	  /** 0 级用 onSurface 8% 透明度，1..4 用主题主色按 0.35/0.55/0.75/1 叠加。 */
115	  private levelColor(level: number): string {
116	    if (level <= 0) { return '#141B1C22'; }
117	    const alphas: string[] = ['', '59', '8C', 'BF', 'FF'];
118	    const accent = this.themeColorAccent.length > 7
119	      ? this.themeColorAccent.substring(this.themeColorAccent.length - 6)
120	      : this.themeColorAccent.substring(1);
121	    return `#${alphas[level]}${accent}`;
122	  }
123	
124	  /** 某周若跨过月初，顶部叠月份标签。 */
125	  private monthLabel(week: string[]): string {
126	    for (const day of week) {
127	      if (day.length > 0 && this.parseDateKey(day).getDate() === 1) {
128	        return `${this.parseDateKey(day).getMonth() + 1}月`;
129	      }
130	    }
131	    return '';
132	  }
133	
134	  /** 左侧周标签：只显示一/三/五/日，隔行留白。 */
135	  @Builder
136	  private WeekdayLabels() {
137	    Column() {
138	      ForEach(['一', '', '三', '', '五', '', '日'], (label: string, index: number) => {
139	        Text(label).fontSize(10).fontColor(this.themeColorTextTertiary)
140	          .height(this.cellSize).margin({ bottom: this.cellSpacing })
141	      }, (_label: string, index: number) => index.toString())
142	    }.padding({ top: 24, right: 8 })
143	  }
144	
145	  /** 单个热力格子；空格子占位不响应点击，选中格加 2vp 描边。 */
146	  @Builder
147	  private HeatmapCell(day: string) {
148	    if (day.length === 0) {
149	      Row().width(this.cellSize).height(this.cellSize).margin({ bottom: this.cellSpacing })
150	    } else {
151	      Row()
152	        .width(this.cellSize).height(this.cellSize)
153	        .backgroundColor(this.levelColor(this.levelOf(day)))
154	        .borderRadius(this.cellRadius)
155	        .border({ width: this.selectedDate === day ? 2 : 0, color: this.themeColorAccent })
156	        .margin({ bottom: this.cellSpacing })
157	        .id(`heatmap_cell_${day}`)
158	        .onClick(() => this.onDateSelected(day))
159	    }
160	  }
161	
162	  /** 一周一列，列顶叠月份标签。 */
163	  @Builder
164	  private WeekColumn(week: string[]) {
165	    Column() {
166	      Text(this.monthLabel(week)).fontSize(10).fontColor(this.themeColorTextTertiary)
167	        .height(24).width(this.cellSize)
168	      Column() {
169	        ForEach(week, (day: string) => {
170	          this.HeatmapCell(day)
171	        }, (day: string, index: number) => `${index}_${day}`)
172	      }
173	    }.width(this.cellSize).margin({ right: this.cellSpacing })
174	  }
175	
176	  /** 图例：少 + 五档色块 + 多，单位按次数/时长切换。 */
177	  @Builder
178	  private HeatmapLegend() {
179	    Row() {
180	      Text(`少${this.mode === 1 ? '(时长)' : '(次)'}`).fontSize(11).fontColor(this.themeColorTextTertiary)
181	      ForEach([0, 1, 2, 3, 4], (level: number) => {
182	        Row().width(12).height(12).backgroundColor(this.levelColor(level)).borderRadius(2)
183	          .margin({ left: 4 })
184	      }, (level: number) => level.toString())
185	      Text(`多${this.mode === 1 ? '(时长)' : '(次)'}`).fontSize(11)
186	        .fontColor(this.themeColorTextTertiary).margin({ left: 4 })
187	    }.width('100%').justifyContent(FlexAlign.End).margin({ top: 16 })
188	  }
189	
190	  build() {
191	    Column() {
192	      Row() {
193	        this.WeekdayLabels()
194	        Scroll(this.heatmapScroller) {
195	          Row() {
196	            ForEach(this.buildWeeks(), (week: string[], weekIndex: number) => {
197	              this.WeekColumn(week)
198	            }, (week: string[], weekIndex: number) => `${weekIndex}_${week.join('')}`)
199	          }
200	        }
201	        .scrollable(ScrollDirection.Horizontal)
202	        .scrollBar(BarState.Off)
203	        .layoutWeight(1)
204	        .id('read_record_heatmap_grid')
205	        .onAppear(() => { this.heatmapScroller.scrollEdge(Edge.End); })
206	      }.width('100%')
207	      this.HeatmapLegend()
208	    }.width('100%').padding({ left: 16, right: 16 })
209	  }
210	}
```

@Builder 名与行号（components/ReadRecordHeatmap.ets）：WeekdayLabels 135–136；HeatmapCell 146–147；WeekColumn 163–164；HeatmapLegend 177–178。
@Prop 字段与类型（11–18 行）：`dailyReadCounts: Map<string, number>`；`dailyReadTimes: Map<string, number>`；`selectedDate: string`；`mode: number`；`onDateSelected: (date: string) => void`。
函数签名（原文）：`private toDateKey(date: Date): string`(30)、`private parseDateKey(key: string): Date`(37)、`private addDays(date: Date, amount: number): Date`(42)、`private addMonths(date: Date, amount: number): Date`(48)、`private dateBounds(): string[]`(55)、`private buildWeeks(): string[][]`(74)、`private maxValue(): number`(93)、`private levelOf(day: string): number`(103)、`private levelColor(level: number): string`(115)、`private monthLabel(week: string[]): string`(125)、`build()`(190)。

**本项命令与原始输出摘录**

命令：
```
awk '{printf "%d\t%s\n", NR, $0}' components/ReadRecordHeatmap.ets
```
输出原文：即本节 5) 的 1–210 行整份代码（上文代码块逐字为命令输出原文）。

---

## 6) HomePage.ets：grep -n readRecord 与 grep -n ReadRecord 命中行

文件：entry/src/main/ets/pages/HomePage.ets

grep -n 'readRecord' 命中：（grep 无输出）
grep -n 'ReadRecord' 命中：40、286 行
grep -ni 'readrecord' 命中：40、286 行

命中行原文：
```
40:  onOpenReadRecords: () => void = () => {};
286:                SummaryCard({ icon: 'accessTime', title: '阅读时长', value: this.getReadTimeLabel(), unit: '小时', onSelect: () => this.onOpenReadRecords() }).layoutWeight(1)
```

**本项命令与原始输出摘录**

命令：
```
grep -n 'readRecord' pages/HomePage.ets || echo '(grep 无输出)'
grep -n 'ReadRecord' pages/HomePage.ets || echo '(grep 无输出)'
grep -ni 'readrecord' pages/HomePage.ets || echo '(grep 无输出)'
```
输出原文：
```
===== pages/HomePage.ets : grep -n readRecord (大小写敏感) =====
(grep 无输出)
===== pages/HomePage.ets : grep -n ReadRecord (大小写敏感) =====
40:  onOpenReadRecords: () => void = () => {};
286:                SummaryCard({ icon: 'accessTime', title: '阅读时长', value: this.getReadTimeLabel(), unit: '小时', onSelect: () => this.onOpenReadRecords() }).layoutWeight(1)
===== pages/HomePage.ets : grep -ni readrecord (不区分大小写) =====
40:  onOpenReadRecords: () => void = () => {};
286:                SummaryCard({ icon: 'accessTime', title: '阅读时长', value: this.getReadTimeLabel(), unit: '小时', onSelect: () => this.onOpenReadRecords() }).layoutWeight(1)
```

---

## 7) BookInfoPage.ets：grep 命中行 + 阅读记录面板取数来源代码

文件：entry/src/main/ets/pages/BookInfoPage.ets

grep -n 'readRecord' 命中行：106、107、534、535、1031、1052、1055、1060、1064、1068、1074、1104
grep -n 'ReadRecord' 命中行：10、71、73、74、75、79、107、533、534、626、658、660、918、1074、1079、1094、1097、1105
grep -ni 'readrecord' 命中行：同上述两组合并（10、71、73、74、75、79、106、107、533、534、535、626、658、660、918、1031、1052、1055、1060、1064、1068、1074、1079、1094、1097、1104、1105）

命中行原文（grep -n 'readRecord'）：
```
106:  @State readRecordPanelVisible: boolean = false;
107:  @State readRecordPanel: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
534:    this.readRecordPanel = await this.onLoadBookReadRecord(this.book);
535:    this.readRecordPanelVisible = true;
1031:      if (this.readRecordPanelVisible === false) {
1052:      if (this.readRecordPanelVisible) {
1055:            .onClick(() => this.readRecordPanelVisible = false)
1060:                .onClick(() => this.readRecordPanelVisible = false)
1064:              Text(this.readRecordPanel.totalLabel).fontSize(28).fontWeight(FontWeight.Bold)
1068:            if (this.readRecordPanel.days.length === 0) {
1074:                  ForEach(this.readRecordPanel.days, (day: BookReadRecordDay) => {
1104:                this.readRecordPanelVisible = false;
```

命中行原文（grep -n 'ReadRecord'）：
```
10:import { BookReadRecordDay, BookReadRecordPanel, BookReadRecordSession } from '../model/ReadRecord';
71:  onOpenReadRecords: () => void = () => {};
73:  onLoadBookReadRecord: (book: Book) => Promise<BookReadRecordPanel> =
74:    async (_book: Book): Promise<BookReadRecordPanel> => {
75:      const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
79:  onToggleDisableReadRecord: (book: Book, disabled: boolean) => void = (_book: Book, _disabled: boolean) => {};
107:  @State readRecordPanel: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
533:  private async openReadRecordPanel(): Promise<void> {
534:    this.readRecordPanel = await this.onLoadBookReadRecord(this.book);
626:        selected: this.book.disableReadRecord === true
658:      this.openReadRecordPanel();
660:      this.onToggleDisableReadRecord(this.book, !(this.book.disableReadRecord === true));
918:            BookInfoAction({ icon: 'profileTimeline', label: '阅读记录', onSelect: () => this.openReadRecordPanel() })
1074:                  ForEach(this.readRecordPanel.days, (day: BookReadRecordDay) => {
1079:                      ForEach(day.sessions, (session: BookReadRecordSession, sessionIndex: number) => {
1094:                      }, (session: BookReadRecordSession, sessionIndex: number) =>
1097:                  }, (day: BookReadRecordDay, dayIndex: number) => `${dayIndex}-${day.dateLabel}`)
1105:                this.onOpenReadRecords();
```

### 7.1 阅读记录面板取数来源（原文代码行）

回调声明与默认实现（pages/BookInfoPage.ets:71–79）：
```
71	  onOpenReadRecords: () => void = () => {};
72	  /** 本书阅读记录面板的数据由 Index 组装，详情页不直接 import 仓储。 */
73	  onLoadBookReadRecord: (book: Book) => Promise<BookReadRecordPanel> =
74	    async (_book: Book): Promise<BookReadRecordPanel> => {
75	      const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
76	      return empty;
77	    };
78	  /** 切禁用标记；Index 写库后刷新 books 与 selectedBook，@Prop book 随之更新。 */
79	  onToggleDisableReadRecord: (book: Book, disabled: boolean) => void = (_book: Book, _disabled: boolean) => {};
```

取数函数全文（pages/BookInfoPage.ets:532–536）：
```
532	  /** 动作卡「阅读记录」：先取数再显示自绘面板，避免异步期间闪空态。 */
533	  private async openReadRecordPanel(): Promise<void> {
534	    this.readRecordPanel = await this.onLoadBookReadRecord(this.book);
535	    this.readRecordPanelVisible = true;
536	  }
```
函数签名：`private async openReadRecordPanel(): Promise<void>`（pages/BookInfoPage.ets:533）

触发点原文（pages/BookInfoPage.ets:918）：
```
918:            BookInfoAction({ icon: 'profileTimeline', label: '阅读记录', onSelect: () => this.openReadRecordPanel() })
```

面板渲染原文（pages/BookInfoPage.ets:1052–1110）中读 `this.readRecordPanel` 的行：1064（`totalLabel`）、1068（`days.length`）、1074（`days` ForEach）、1079（`day.sessions` ForEach）、1085（`session.timeLabel` / `session.durationLabel`）、1087–1089（`session.chapterLabel`）。

**本项命令与原始输出摘录**

命令：
```
grep -n 'readRecord' pages/BookInfoPage.ets || echo '(grep 无输出)'
grep -n 'ReadRecord' pages/BookInfoPage.ets || echo '(grep 无输出)'
grep -ni 'readrecord' pages/BookInfoPage.ets || echo '(grep 无输出)'
sed -n '68,82p' pages/BookInfoPage.ets | awk '{printf "%d\t%s\n", NR+67, $0}'
sed -n '528,540p' pages/BookInfoPage.ets | awk '{printf "%d\t%s\n", NR+527, $0}'
sed -n '1028,1110p' pages/BookInfoPage.ets | awk '{printf "%d\t%s\n", NR+1027, $0}'
```
输出原文：本节 7) 的三组 grep 命中行，以及 7.1 的 71–79 行、532–536 行、918 行与 1052–1110 行代码块（均逐字为上列命令输出原文）。

# 第11项：本地与上游字段与语义差异（只读取证材料）

取证对象：
- 上游仓库 N:\HarmonyProjects\legado-with-MD3（Bash /n/HarmonyProjects/legado-with-MD3），前缀 app/src/main/java/io/legado/app/
- 本地仓库 N:\HarmonyProjects\legado-with-md3-harmonyos（Bash /n/HarmonyProjects/legado-with-md3-harmonyos），前缀 entry/src/main/ets/
- 全部命令经 tools.ops_bash 只读执行；未改动任何仓库文件。

## 1) 字段级差异表

上游类型逐字取自 @ColumnInfo 与字段声明；本地 interface 类型逐字取自 model/ReadRecord.ets；本地 DDL 逐字取自 data/RdbSchema.ets。

### 1.1 ReadRecord

上游文件 app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt:
- :6 `@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])`
- :8 `var deviceId: String = "",`
- :9 `var bookName: String = "",`
- :10-11 `@ColumnInfo(defaultValue = "")` / `var bookAuthor: String = "",`
- :12-13 `@ColumnInfo(defaultValue = "0")` / `var readTime: Long = 0L,`
- :14-15 `@ColumnInfo(defaultValue = "0")` / `var lastRead: Long = System.currentTimeMillis()`

本地 interface entry/src/main/ets/model/ReadRecord.ets:10-19（ReadRecordSummary）：
- :12 `deviceId: string;`
- :13 `bookName: string;`
- :14 `bookAuthor: string;`
- :16 `readTime: number;`
- :18 `lastRead: number;`

本地 DDL entry/src/main/ets/data/RdbSchema.ets:314-322（createReadRecord）：
- :316 `` `deviceId` TEXT NOT NULL, ``
- :317 `` `bookName` TEXT NOT NULL, ``
- :318 `` `bookAuthor` TEXT NOT NULL DEFAULT '', ``
- :319 `` `readTime` INTEGER NOT NULL DEFAULT 0, ``
- :320 `` `lastRead` INTEGER NOT NULL DEFAULT 0, ``
- :321 ``PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`)``

| 上游字段名 | 上游类型 | 本地字段名 | 本地类型 | 不同点 |
|---|---|---|---|---|
| deviceId | String (:8) | deviceId | string (:12) / TEXT NOT NULL (:316) | 字段名相同；类型写法 String↔string、TEXT NOT NULL；上游默认值 `= ""` |
| bookName | String (:9) | bookName | string (:13) / TEXT NOT NULL (:317) | 字段名相同；类型写法差异 |
| bookAuthor | String (:11) `@ColumnInfo(defaultValue = "")` | bookAuthor | string (:14) / TEXT NOT NULL DEFAULT '' (:318) | 字段名相同；默认值写法 `""`↔`''` |
| readTime | Long (:13) | readTime | number (:16) / INTEGER NOT NULL DEFAULT 0 (:319) | 字段名相同；类型写法 Long↔number↔INTEGER |
| lastRead | Long (:15) `= System.currentTimeMillis()` | lastRead | number (:18) / INTEGER NOT NULL DEFAULT 0 (:320) | 字段名相同；上游字段初值 System.currentTimeMillis()，DDL 默认值 0 |

### 1.2 ReadRecordDetail

上游文件 app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt:
- :6-9 `@Entity(tableName = "readRecordDetail", primaryKeys = ["deviceId", "bookName", "bookAuthor", "date"])`
- :11 `val deviceId: String = "",`
- :12 `val bookName: String = "",`
- :13-14 `@ColumnInfo(defaultValue = "")` / `val bookAuthor: String = "",`
- :15 `val date: String = "",`
- :17-19 `// 当天阅读总时长` / `@ColumnInfo(defaultValue = "0")` / `var readTime: Long = 0L,`
- :21-23 `// 当天阅读总字数` / `@ColumnInfo(defaultValue = "0")` / `var readWords: Long = 0L,`
- :24-26 `// 当天第一次阅读时间` / `@ColumnInfo(defaultValue = "0")` / `var firstReadTime: Long = 0L,`
- :27-29 `// 当天最后一次阅读时间` / `@ColumnInfo(defaultValue = "0")` / `var lastReadTime: Long = 0L`

本地 interface entry/src/main/ets/model/ReadRecord.ets:22-41（ReadRecordDetail）：
- :23 `deviceId: string;` :24 `bookName: string;` :25 `bookAuthor: string;`
- :26-27 `/** 本地时区的日期，格式 yyyy-MM-dd。 */` / `date: string;`
- :28-29 `/** 当天阅读总时长（毫秒）。跨午夜的会话已按午夜切开后累加。 */` / `readTime: number;`
- :30-36 注释 `当天阅读到的章节序号累加值。`、`上游同名段落注释写的是「当天阅读总字数」，但实际写入的是 durChapterIndex（见 ReadRecordRepository.kt:412）` / :36 `readWords: number;`
- :37-38 `firstReadTime: number;` :39-40 `lastReadTime: number;`

本地 DDL entry/src/main/ets/data/RdbSchema.ets:325-336（createReadRecordDetail）：
- :327 `` `deviceId` TEXT NOT NULL, `` :328 `` `bookName` TEXT NOT NULL, `` :329 `` `bookAuthor` TEXT NOT NULL DEFAULT '', `` :330 `` `date` TEXT NOT NULL, ``
- :331 `` `readTime` INTEGER NOT NULL DEFAULT 0, `` :332 `` `readWords` INTEGER NOT NULL DEFAULT 0, ``
- :333 `` `firstReadTime` INTEGER NOT NULL DEFAULT 0, `` :334 `` `lastReadTime` INTEGER NOT NULL DEFAULT 0, ``
- :335 ``PRIMARY KEY(`deviceId`, `bookName`, `bookAuthor`, `date`)``

| 上游字段名 | 上游类型 | 本地字段名 | 本地类型 | 不同点 |
|---|---|---|---|---|
| deviceId | String (:11) | deviceId | string (:23) / TEXT NOT NULL (:327) | 字段名相同；类型写法差异 |
| bookName | String (:12) | bookName | string (:24) / TEXT NOT NULL (:328) | 字段名相同；类型写法差异 |
| bookAuthor | String (:14) | bookAuthor | string (:25) / TEXT NOT NULL DEFAULT '' (:329) | 字段名相同；默认值写法差异 |
| date | String (:15) | date | string (:27) / TEXT NOT NULL (:330) | 字段名相同；类型写法差异 |
| readTime | Long (:19) | readTime | number (:29) / INTEGER NOT NULL DEFAULT 0 (:331) | 字段名相同；类型写法差异 |
| readWords | Long (:23)，注释 `当天阅读总字数` (:21) | readWords | number (:36) / INTEGER NOT NULL DEFAULT 0 (:332)，注释 `当天阅读到的章节序号累加值` (:31) | 字段名与 DDL 列名相同；注释文字不同（第2节展开） |
| firstReadTime | Long (:26) | firstReadTime | number (:38) / INTEGER NOT NULL DEFAULT 0 (:333) | 字段名相同；类型写法差异 |
| lastReadTime | Long (:29) | lastReadTime | number (:40) / INTEGER NOT NULL DEFAULT 0 (:334) | 字段名相同；类型写法差异 |

### 1.3 ReadRecordSession

上游文件 app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt:
- :7 `internal const val CONTINUOUS_READ_SESSION_GAP_MILLIS = 20 * 60 * 1000L`
- :9 `@Entity(tableName = "readRecordSession")`
- :11-12 `@PrimaryKey(autoGenerate = true)` / `val id: Long = 0,`
- :14 `val deviceId: String = "",` :15 `val bookName: String = "",` :16-17 `@ColumnInfo(defaultValue = "")` / `val bookAuthor: String = "",`
- :19-30 KDoc 说明副本语义；:29-30 `@ColumnInfo(defaultValue = "")` / `val bookUrl: String = "",`
- :32-34 `// 一次阅读的开始/结束` / `val startTime: Long = 0,` / `val endTime: Long = 0,`
- :36-37 `// 本次阅读时所在的章节序号（durChapterIndex），用于时间线定位章节标题；不是字数` / `val words: Long = 0`
- :40-42 `val stableFingerprint: String` `get() = listOf(deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words)` `.joinToString("\u0001")`
- :45-46 `fun matchesBook(url: String, name: String, author: String): Boolean =` `bookUrl == url && bookName == name && bookAuthor == author`

本地 interface entry/src/main/ets/model/ReadRecord.ets:44-54（ReadRecordSession）：
- :45 `deviceId: string;` :46 `bookName: string;` :47 `bookAuthor: string;`
- :48-49 `/** 书籍副本标识，本地就是 Book.id；空串表示未归属的历史记录。 */` / `bookUrl: string;`
- :50 `startTime: number;` :51 `endTime: number;`
- :52-53 `/** 本次阅读时所在的章节序号，用于时间线定位章节标题；不是字数。 */` / `chapterIndex: number;`
- 本地 interface 无 `id` 字段、无 `stableFingerprint`、无 `matchesBook`

本地 DDL entry/src/main/ets/data/RdbSchema.ets:342-352（createReadRecordSession）：
- :344 `` `id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, ``
- :345 `` `deviceId` TEXT NOT NULL, `` :346 `` `bookName` TEXT NOT NULL, `` :347 `` `bookAuthor` TEXT NOT NULL DEFAULT '', `` :348 `` `bookUrl` TEXT NOT NULL DEFAULT '', ``
- :349 `` `startTime` INTEGER NOT NULL, `` :350 `` `endTime` INTEGER NOT NULL, `` :351 `` `words` INTEGER NOT NULL``
- :338-341 注释 `words 列名是上游原样：它存的是本次阅读所在的章节序号，不是字数。`

| 上游字段名 | 上游类型 | 本地字段名 | 本地类型 | 不同点 |
|---|---|---|---|---|
| id | Long (:12) `@PrimaryKey(autoGenerate = true)` | 本地 interface 无此字段；DDL 列 `id` (:344) | DDL `INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL` | interface 层无对应字段；DDL 列存在 |
| deviceId | String (:14) | deviceId (:45) / DDL :345 | string / TEXT NOT NULL | 字段名相同；类型写法差异 |
| bookName | String (:15) | bookName (:46) / DDL :346 | string / TEXT NOT NULL | 字段名相同；类型写法差异 |
| bookAuthor | String (:17) | bookAuthor (:47) / DDL :347 | string / TEXT NOT NULL DEFAULT '' | 字段名相同；默认值写法差异 |
| bookUrl | String (:30) | bookUrl (:49) / DDL :348 | string / TEXT NOT NULL DEFAULT '' | 字段名相同；注释文字不同（上游 KDoc :19-28 副本归属说明，本地 :48 `本地就是 Book.id`） |
| startTime | Long (:33) | startTime (:50) / DDL :349 | number / INTEGER NOT NULL | 字段名相同；类型写法差异 |
| endTime | Long (:34) | endTime (:51) / DDL :350 | number / INTEGER NOT NULL | 字段名相同；类型写法差异 |
| words | Long (:37)，注释 `章节序号（durChapterIndex）` (:36) | interface 名 `chapterIndex` (:53)；DDL 列名 `words` (:351) | chapterIndex: number (:53)；DDL words INTEGER NOT NULL (:351) | 字段名不同：interface 用 `chapterIndex`，DDL 与上游同为 `words` |
| stableFingerprint | String 计算属性 (:40-42) | 未查到对应字段 | — | 本地 interface 无此属性 |
| matchesBook | 成员函数 (:45-46) | 未查到对应方法 | — | 本地 interface 无此方法 |

**本项命令与原始输出摘录**

- `nl -ba app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt` → 16 行，主键行 :6，字段 :8-15。
- `nl -ba .../ReadRecordDetail.kt` → 30 行，主键 :6-9，字段 :11-29。
- `nl -ba .../ReadRecordSession.kt` → 47 行，:7 常量、:9 Entity、:11-37 字段、:40-46 属性/函数。
- `sed -n '305,360p' entry/src/main/ets/data/RdbSchema.ets | nl -ba -v305` → 三表 DDL :314-352。
- `nl -ba entry/src/main/ets/model/ReadRecord.ets` → 106 行，三 interface :10-54。

## 2) 名字与语义不一致字段：readWords 与 words

### 2.1 上游赋值点（贴原文）

- app/src/main/java/io/legado/app/model/ReadBook.kt:902-912：
  `if (currentActiveSession == null) {` / `lastReadLength = currentReadLength` / `currentActiveSession = ReadRecordSession(` / `deviceId = "",` / `bookName = currentBookName,` / `bookAuthor = currentBookAuthor,` / `bookUrl = currentBookUrl,` / `startTime = readStartTime,` / `endTime = readStartTime,` / `words = durChapterIndex.toLong()` / `)`
- app/src/main/java/io/legado/app/service/readaloud/ReadAloudBookSession.kt:241-245：
  `val record = readRecord ?: ReadRecordSession(` / `bookUrl = book.bookUrl, bookName = book.name, bookAuthor = book.author,` / `startTime = now, endTime = now, words = chapterIndex.toLong(),` / `)` / `readRecord = record.copy(endTime = now, words = chapterIndex.toLong())`
- app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:408-415（readWords 落库点）：
  `normalizedSession.durationByDate().forEach { (date, duration) ->` / `updateReadRecordDetail(` / `normalizedSession,` / `duration,` / `if (date == normalizedSession.startTime.toDateString()) normalizedSession.words else 0L,` / `date,` / `)` / `}`
- app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:65-67：
  `private fun List<ReadRecordSession>.wordsByStartDate(): Map<String, Long> =` / `groupBy { it.startTime.toDateString() }` / `.mapValues { (_, sessions) -> sessions.sumOf { it.words } }`
- app/src/test/java/io/legado/app/data/repository/ReadRecordStatisticsConsistencyTest.kt:25 注释原文：`2. 阅读字数（readRecordDetail.readWords）是章节序号的累加，不作为「阅读字数」展示，`

### 2.2 本地是否改名/注释原文/备份读写映射行号

- 本地 interface 对 session 的 `words` 改名：entry/src/main/ets/model/ReadRecord.ets:52-53 注释 `本次阅读时所在的章节序号，用于时间线定位章节标题；不是字数。` + `chapterIndex: number;`
- 本地 DDL 保留列名 `words`：entry/src/main/ets/data/RdbSchema.ets:338-341 注释 `words 列名是上游原样：它存的是本次阅读所在的章节序号，不是字数。`；:351 `` `words` INTEGER NOT NULL``
- 本地 interface 对 detail 的 `readWords` 未改名：entry/src/main/ets/model/ReadRecord.ets:30-36 注释 `上游同名段落注释写的是「当天阅读总字数」，但实际写入的是 durChapterIndex（见 ReadRecordRepository.kt:412），本地按上游行为照做，只在时间线上用于定位章节。` + :36 `readWords: number;`
- 本地备份读映射：entry/src/main/ets/data/BackupRepository.ets:3118-3135（toReadRecordDetails），:3128 `readWords: BackupRepository.readNumber(record, 'readWords', 0),`
- 本地会话列↔字段读映射：entry/src/main/ets/data/ReadRecordRepository.ets:199-221，:207 `const wordsIndex = RdbCodec.column(resultSet, 'words');`、:221 `chapterIndex: RdbCodec.integer(resultSet, wordsIndex)`
- 本地会话字段↔列写映射：entry/src/main/ets/data/ReadRecordRepository.ets:56-59（insertSession SQL 列名 `words`）、:596-599 `normalized.deviceId, normalized.bookName, normalized.bookAuthor, normalized.bookUrl, normalized.startTime, normalized.endTime, normalized.chapterIndex`
- 本地明细读写映射：entry/src/main/ets/data/ReadRecordRepository.ets:52-53（SELECT readWords）、:62-63（INSERT readWords）、:234 `const readWordsIndex = RdbCodec.column(resultSet, 'readWords');`、:247 `readWords: RdbCodec.integer(resultSet, readWordsIndex),`、:698 `detail.readTime, detail.readWords, detail.firstReadTime, detail.lastReadTime`
- 本地 detail.readWords 写入来源：entry/src/main/ets/data/ReadRecordRepository.ets:636 `readWords: ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0,`、:642 `existing.readWords += ReadRecordRepository.isStartDate(session, date) ? session.chapterIndex : 0;`

### 2.3 grep -rn readWords 结果

上游（命令 `cd /n/HarmonyProjects/legado-with-MD3 && grep -rn 'readWords' --include=*.kt`，取 head -40）共 26 行命中：DatabaseMigrations.kt（:426/:436/:454/:653/:663/:666/:670）、entities/readRecord/ReadRecordDetail.kt:23、repository/AiToolRepository.kt:344、repository/ReadRecordRepository.kt（:140/:470/:482/:620/:622/:623/:629/:776/:783/:840/:842/:844/:854/:895/:978）、help/storage/Restore.kt:461、src/test（ReadRecordRepositoryTest.kt:125、ReadRecordStatisticsConsistencyTest.kt:25/:124、GetReadRecordOverviewUseCaseTest.kt:54）。
本地（命令 `cd /n/HarmonyProjects/legado-with-md3-harmonyos && grep -rn 'readWords' entry/src/main/ets/`，取 head -40）共 12 行命中：data/BackupRepository.ets:3128、data/RdbSchema.ets:332、data/ReadRecordRepository.ets（:52/:62/:234/:247/:636/:642/:698/:1140/:1192）、model/ReadRecord.ets:36。
只写不读核查（本地）：本地 readWords 存在读点 —— :234/:247（DB→对象）、:3128（备份→对象）、:1140 `readWords: Math.max(found.readWords, item.readWords),`（合并读）、:1192（写回）；上游同样存在读点（:140 `readWords = sameDay.sumOf { it.readWords }`、:470、:620 等）。

**本项命令与原始输出摘录**
- `sed -n '898,920p' app/src/main/java/io/legado/app/model/ReadBook.kt | nl -ba -v898` → 上游 words 赋值 `words = durChapterIndex.toLong()`（:911）。
- `sed -n '235,255p' app/src/main/java/io/legado/app/service/readaloud/ReadAloudBookSession.kt | nl -ba -v235` → `words = chapterIndex.toLong()`（:243/:245）。
- `sed -n '390,420p' app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt | nl -ba -v390` → readWords 落库点 :412。
- 上游全仓 grep 26 行、本地 grep 12 行原始输出（见节 2.3 的文件路径与行号清单）。

## 3) deviceId 口径

### 3.1 上游 getCurrentDeviceId() 原文与三表主键行

- app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:39 `private fun getCurrentDeviceId(): String = ""`
- app/src/main/java/io/legado/app/help/storage/Restore.kt:87-89 注释 `// 阅读器当前只使用本地记录分区。旧版备份可能保留设备 Android ID，` / `// 恢复时须归一化，否则同一本书会因 deviceId 不同而显示为两条记录。` / `private const val LOCAL_READ_RECORD_DEVICE_ID = ""`
- app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecord.kt:6 `@Entity(tableName = "readRecord", primaryKeys = ["deviceId", "bookName", "bookAuthor"])`
- app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordDetail.kt:6-9 `@Entity(` / `tableName = "readRecordDetail",` / `primaryKeys = ["deviceId", "bookName", "bookAuthor", "date"]` / `)`
- app/src/main/java/io/legado/app/data/entities/readRecord/ReadRecordSession.kt:9 `@Entity(tableName = "readRecordSession")`；:11-12 `@PrimaryKey(autoGenerate = true)` / `val id: Long = 0,`（会话主键为 id，deviceId 是普通列 :14）
- 上游恢复导入统一 deviceId 的赋值点（Restore.kt）：:428 `deviceId = LOCAL_READ_RECORD_DEVICE_ID,`（restoreReadRecord）、:448 同（restoreReadRecordDetail）、:471 同（restoreReadRecordSession）。
- 上游新会话构造点 deviceId 赋值：app/src/main/java/io/legado/app/model/ReadBook.kt:905 `deviceId = "",`

### 3.2 本地三表 deviceId 取值（grep 命令）

- entry/src/main/ets/data/ReadRecordRepository.ets:368 `return { deviceId: '', bookName: bookName, bookAuthor: bookAuthor, readTime: 0, lastRead: 0 };`（loadBookSummaries 默认汇总）
- entry/src/main/ets/data/ReadRecordRepository.ets:548 `deviceId: '',`（commit → saveSession 的会话构造）
- entry/src/main/ets/data/ReadRecordRepository.ets:1268 `deviceId: '',`（migrateLegacyInto 构造会话）
- entry/src/main/ets/data/ReadRecordRepository.ets:1320 `deviceId: decodeURIComponent(fields[0]),`（migrateFromPreferences 从旧文本协议第 0 段读取）
- entry/src/main/ets/data/ReadRecordRepository.ets:631/:652 detail 与 summary 的 deviceId 取自 `session.deviceId`（:630-657）；:1111/:1137 恢复合并时取自 found.deviceId。
- 本地模型注释 entry/src/main/ets/model/ReadRecord.ets:11 `/** 设备标识。本地目前恒为空串，保留字段是为了与上游备份文件对齐。 */`
- 本地 DDL 注释 entry/src/main/ets/data/RdbSchema.ets:311-313 `readRecord：上游 ReadRecord.kt，主键 (deviceId, bookName, bookAuthor)。` / `deviceId 本地恒为空串（上游 Restore.kt 的 LOCAL_READ_RECORD_DEVICE_ID = ""）。`

### 3.3 逐表列「上游值/本地值」

| 表 | 上游 deviceId 值 | 本地 deviceId 值 |
|---|---|---|
| readRecord | getCurrentDeviceId() 返回 `""`（ReadRecordRepository.kt:39）；恢复导入 LOCAL_READ_RECORD_DEVICE_ID = `""`（Restore.kt:89/:428） | 默认汇总 `''`（ReadRecordRepository.ets:368）；派生汇总 `session.deviceId`（:652）；备份恢复取 found.deviceId（:1111/:1137） |
| readRecordDetail | 恢复导入 `""`（Restore.kt:448）；落库随 session.deviceId（ReadRecordRepository.kt:454-482） | 派生明细 `session.deviceId`（ReadRecordRepository.ets:631）；备份恢复/合并取 found.deviceId（:1140） |
| readRecordSession | 新会话 `""`（ReadBook.kt:905）；恢复导入 `""`（Restore.kt:471）；Repository.kt:39 函数返回 `""` | 新会话 `''`（ReadRecordRepository.ets:548）；legacy 迁移 `''`（:1268）；preferences 迁移读取字段 0（:1320） |

**本项命令与原始输出摘录**
- `grep -rn -E "getCurrentDeviceId|LOCAL_READ_RECORD_DEVICE_ID" --include=*.kt .../io/legado/app/` → 6 行：ReadRecordRepository.kt:39、Restore.kt:89/:428/:448/:471。
- `grep -n -E "deviceId: ''|deviceId:|DEVICE_ID|localDeviceId" entry/src/main/ets/data/ReadRecordRepository.ets | head -100` → 命中 :215/:242/:267/:319/:368/:430/:548/:579/:631/:652/:862/:1053/:1111/:1137/:1268/:1320。
- `sed -n '85,95p' .../Restore.kt | nl -ba -v85` → :89 常量原文。
- `sed -n '420,480p' .../Restore.kt | nl -ba -v420` → :428/:448/:471 赋值原文。

## 4) 时间与时区

### 4.1 上游 durationByDate 与 toDateString 函数体原文

- app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:41-42
  `private fun Long.toDateString(): String =`
  `Instant.fromEpochMilliseconds(this).toLocalDateTime(TimeZone.currentSystemDefault()).date.toString()`
- app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt:44-58
  `/** 将跨自然日的阅读会话按本地时区午夜拆分，时间线仍保留原始整段会话。 */`
  `private fun ReadRecordSession.durationByDate(): Map<String, Long> {`
  `if (endTime <= startTime) return emptyMap()`
  `val zone = ZoneId.systemDefault()`
  `var cursor = startTime`
  `val result = linkedMapOf<String, Long>()`
  `while (cursor < endTime) {`
  `val date = java.time.Instant.ofEpochMilli(cursor).atZone(zone).toLocalDate()`
  `val nextMidnight = date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()`
  `val segmentEnd = minOf(endTime, nextMidnight)`
  `result[date.toString()] = (result[date.toString()] ?: 0L) + (segmentEnd - cursor)`
  `cursor = segmentEnd`
  `}`
  `return result`
  `}`
- app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordViewModel.kt:347-363 存在同名第二套实现：:347-348 `private fun Long.toDateString(): String =` / `Instant.ofEpochMilli(this).atZone(ZoneId.systemDefault()).toLocalDate().toString()`；:350-363 的 durationByDate 函数体与 Repository 版 :45-58 逐行一致（同样 `val zone = ZoneId.systemDefault()`）。

### 4.2 本地对应实现函数体原文

- entry/src/main/ets/data/ReadRecordRepository.ets:709-727（对应 durationByDate；方法名 splitByDate）：
  `/**` / `把一段会话按本地时区午夜切开，返回「日期 → 该日时长」。` / ``
  `对应上游 ReadRecordRepository.durationByDate（ReadRecordRepository.kt:45-58）：` / `一条 23:50 读到次日 00:20 的会话，必须分别记到两天，否则日历热力图的当天时长会失真。` / `*/`
  `private static splitByDate(session: ReadRecordSession): Map<string, number> {`
  `const result: Map<string, number> = new Map<string, number>();`
  `if (session.endTime <= session.startTime) { return result; }`
  `let cursor = session.startTime;`
  `while (cursor < session.endTime) {`
  `const date = ReadRecordRepository.toDateKey(cursor);`
  `const nextMidnight = ReadRecordRepository.nextMidnight(cursor);`
  `const segmentEnd = Math.min(session.endTime, nextMidnight);`
  `result.set(date, (result.get(date) ?? 0) + (segmentEnd - cursor));`
  `cursor = segmentEnd;`
  `}`
  `return result;`
  `}`
- entry/src/main/ets/data/ReadRecordRepository.ets:742-748（对应 toDateString）：
  `/** 时间戳 → 本地时区 yyyy-MM-dd。 */`
  `static toDateKey(timestamp: number): string {`
  `const date = new Date(timestamp);`
  `const month = (date.getMonth() + 1).toString().padStart(2, '0');`
  `const day = date.getDate().toString().padStart(2, '0');`
  ``return `${date.getFullYear()}-${month}-${day}`;``
  `}`
- entry/src/main/ets/data/ReadRecordRepository.ets:750-764（午夜辅助）：
  `private static nextMidnight(timestamp: number): number {` / `const date = new Date(timestamp);` / `return new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1).getTime();` / `}`
  `private static midnightOf(dateKey: string): number {` / `const parts = dateKey.split('-');` / `const year = Number(parts[0]);` / `const month = Number(parts[1]);` / `const day = Number(parts[2]);` / `if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day)) { return 0; }` / `return new Date(year, month - 1, day).getTime();` / `}`

### 4.3 并排逐句对照（只列事实）

| 上游句 | 本地句 | 事实 |
|---|---|---|
| 上游 toDateString：`Instant.fromEpochMilliseconds(this).toLocalDateTime(TimeZone.currentSystemDefault()).date.toString()`（:42） | 本地 toDateKey：`new Date(timestamp)` + `getFullYear()/getMonth()+1/getDate()` + `padStart(2,'0')`（:743-748） | 上游用 kotlinx.datetime.TimeZone.currentSystemDefault()；本地用 JavaScript `new Date` 本地 getter；本地明确输出 `yyyy-MM-dd`，上游 `LocalDate.toString()` |
| 上游 ViewModel 版 toDateString：`Instant.ofEpochMilli(this).atZone(ZoneId.systemDefault()).toLocalDate().toString()`（ReadRecordViewModel.kt:348） | 同上 | 上游两处 toDateString 使用的时区 API 名不同：Repository.kt:42 用 `TimeZone.currentSystemDefault()`，ViewModel.kt:348 用 `ZoneId.systemDefault()`；本地只查到一处 toDateKey |
| 上游 durationByDate：`if (endTime <= startTime) return emptyMap()`（:46） | 本地：`if (session.endTime <= session.startTime) { return result; }`（:717） | 上游返回 emptyMap()，本地返回已创建的空 Map |
| 上游：`val zone = ZoneId.systemDefault()`（:47） | 本地：无 zone 变量，直接 `new Date(timestamp)`（:744/:752） | 上游显式取时区对象，本地使用 JS Date 本地时区 |
| 上游：`val date = java.time.Instant.ofEpochMilli(cursor).atZone(zone).toLocalDate()`（:51） | 本地：`const date = ReadRecordRepository.toDateKey(cursor);`（:720） | 上游产生 LocalDate 对象，本地产生字符串 |
| 上游：`val nextMidnight = date.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()`（:52） | 本地：`ReadRecordRepository.nextMidnight(cursor)` → `new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1).getTime()`（:721/:753） | 上游入参是 cursor 对应的 LocalDate 再加一天取零点；本地直接对 cursor 的年月日构造次日零点 |
| 上游：`val segmentEnd = minOf(endTime, nextMidnight)`（:53） | 本地：`const segmentEnd = Math.min(session.endTime, nextMidnight);`（:722） | minOf ↔ Math.min |
| 上游：`result[date.toString()] = (result[date.toString()] ?: 0L) + (segmentEnd - cursor)`（:54） | 本地：`result.set(date, (result.get(date) ?? 0) + (segmentEnd - cursor));`（:723） | linkedMapOf 索引写法 ↔ Map.set；Elvis `?:` ↔ `??` |
| 上游：`cursor = segmentEnd`（:55）与 `return result`（:57） | 本地：`cursor = segmentEnd;`（:724）与 `return result;`（:726） | 相同语法语义 |

**本项命令与原始输出摘录**
- `grep -rn -E "fun durationByDate|fun toDateString" --include=*.kt .../io/legado/app/ | head -60` → ReadRecordRepository.kt:41/:45/:60/:66；ReadRecordViewModel.kt:347/:350。
- `sed -n '30,75p' .../ReadRecordRepository.kt | nl -ba -v30` → 上游 :39 设备函数、:41-67 原文。
- `sed -n '343,365p' .../ReadRecordViewModel.kt | nl -ba -v343` → ViewModel 第二套实现 :347-363 原文。
- `grep -n -E "durationByDate|toDateString|systemDefault|ZoneId" entry/src/main/ets/data/ReadRecordRepository.ets` → 仅命中 :712 注释。
- `sed -n '700,780p' entry/src/main/ets/data/ReadRecordRepository.ets | nl -ba -v700` → 本地 :715-764 原文。

## 5) 本地已实现而上游没有的方法

取证口径：本地 entry/src/main/ets/data/ReadRecordRepository.ets 方法声明列表（grep 锚点 `:117-:1345`），上游 app/src/main/java/io/legado/app/data/repository/ReadRecordRepository.kt 方法声明列表（grep 锚点 `:39-:961`，共 990 行）。上游全仓 grep `migrateFromPreferences|migrateLegacyInto|loadBookTimelineDays|removeBook|todayReadMillis|mergeContinuousSessions` 输出：仅命中 ReadRecordViewModel.kt:145/:294 的 mergeContinuousSessions（UI 层私有函数），其余五个方法名上游无命中。

### 5.1 本地 ReadRecordRepository.ets 全部方法签名列表

- :117 `static isEnabled(): boolean`
- :121 `static async loadEnabled(context: Context): Promise<boolean>`
- :132 `static async setEnabled(context: Context, enabled: boolean): Promise<void>`
- :143 `static async loadSessions(context: Context): Promise<ReadRecordSession[]>`
- :158 `static async loadDetails(context: Context): Promise<ReadRecordDetail[]>`
- :177 `static async todayReadMillis(context: Context): Promise<number>`
- :184 `static async loadSummaries(context: Context): Promise<ReadRecordSummary[]>`
- :200 `private static readSessions(resultSet: relationalStore.ResultSet): ReadRecordSession[]`
- :228 `private static readDetails(resultSet: relationalStore.ResultSet): ReadRecordDetail[]`
- :256 `private static readSummaries(resultSet: relationalStore.ResultSet): ReadRecordSummary[]`
- :283 `static toTimelineRecords(sessions: ReadRecordSession[]): ReadTimeRecord[]`
- :303 `static formatDuration(millis: number): string`
- :333 `static mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[]`
- :349 `static formatFriendlyDate(dateKey: string): string`
- :363 `static async loadBookSummaries(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSummary>`
- :375 `static async loadBookTimelineDays(context: Context, bookUrl: string, bookName: string, bookAuthor: string): Promise<ReadRecordSession[][]>`
- :403 `private static async deleteSessionsAndRebuild(context: Context, sql: string, args: relationalStore.ValueType[]): Promise<void>`
- :422 `static async deleteSessionById(context: Context, session: ReadRecordSession): Promise<void>`
- :429 `static async deleteDetailByIdKey(context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string): Promise<void>`
- :438 `static async deleteSummaryByKey(context: Context, bookName: string, bookAuthor: string): Promise<void>`
- :450 `private static idFromBookUrl(bookUrl: string): string`
- :468 `static async isBookReadRecordDisabled(context: Context, bookUrl: string): Promise<boolean>`
- :502 `static async start(context: Context, book: Book, chapterIndex: number): Promise<void>`
- :520 `static touch(chapterIndex: number): void`
- :532 `static async commit(context: Context): Promise<void>`
- :559 `static discardActive(): void`
- :573 `static async saveSession(context: Context, session: ReadRecordSession): Promise<boolean>`
- :618 `static computeDerived(sessions: ReadRecordSession[]): ReadRecordDerived`
- :715 `private static splitByDate(session: ReadRecordSession): Map<string, number>`
- :730 `private static boundsOnDate(session: ReadRecordSession, date: string): number[]`
- :738 `private static isStartDate(session: ReadRecordSession, date: string): boolean`
- :743 `static toDateKey(timestamp: number): string`
- :751 `private static nextMidnight(timestamp: number): number`
- :757 `private static midnightOf(dateKey: string): number`
- :766 `private static minPositive(left: number, right: number): number`
- :778 `static normalizeIdentity(value: string): string`
- :817 `static async loadSkipDeleteConfirm(context: Context): Promise<boolean>`
- :828 `static async setSkipDeleteConfirm(context: Context, skip: boolean): Promise<void>`
- :840 `static async loadMergeCandidates(context: Context, target: ReadRecordSummary): Promise<ReadRecordSummary[]>`
- :850 `static async mergeReadRecords(context: Context, target: ReadRecordSummary, sourceRecords: ReadRecordSummary[]): Promise<void>`
- :874 `static async loadUnknownAuthorRecords(context: Context, bookName: string): Promise<ReadRecordSummary[]>`
- :881 `static aliasKey(bookName: string, author: string): string`
- :896 `static async loadAliasDecision(context: Context, key: string): Promise<string>`
- :906 `static async saveAliasDecision(context: Context, key: string, merge: boolean): Promise<void>`
- :918 `static async clearAliasDecisions(context: Context): Promise<void>`
- :927 `static async clearAll(context: Context): Promise<void>`
- :951 `static async removeBook(context: Context, bookName: string, bookAuthor: string): Promise<void>`
- :974 `static async scanIssues(context: Context): Promise<ReadRecordRepairReport>`
- :1046 `static async repair(context: Context): Promise<ReadRecordRepairReport>`
- :1081 `static async restoreFromBackup(context: Context, snapshot: ReadRecordBackupSnapshot): Promise<void>`
- :1215 `static async exportForBackup(context: Context): Promise<ReadRecordBackupSnapshot>`
- :1237 `static async migrateLegacyInto(context: Context, store: relationalStore.RdbStore): Promise<number>`
- :1303 `static async migrateFromPreferences(context: Context, store: relationalStore.RdbStore): Promise<void>`

### 5.2 上游 ReadRecordRepository.kt 方法签名列表（对照）

- :39 `private fun getCurrentDeviceId(): String = ""`
- :41 `private fun Long.toDateString(): String`
- :45 `private fun ReadRecordSession.durationByDate(): Map<String, Long>`
- :60 `private fun List<ReadRecordSession>.durationByDate(): Map<String, Long>`
- :65 `private fun List<ReadRecordSession>.wordsByStartDate(): Map<String, Long>`
- :69 `private fun ReadRecordSession.boundsOnDate(date: String): Pair<Long, Long>?`
- :84 `suspend fun setReadRecordEnabled(enabled: Boolean)`
- :88 `suspend fun setSkipDeleteConfirm(enabled: Boolean)`
- :95 `fun getTotalReadTime(): Flow<Long>`
- :103 `fun getLatestReadRecords(query: String = ""): Flow<List<ReadRecord>>`
- :127 `fun getAllRecordDetails(query: String = ""): Flow<List<ReadRecordDetail>>`
- :151 `fun getAllSessions(): Flow<List<ReadRecordSession>>`
- :161 `fun getBookSessions(bookName: String, bookAuthor: String): Flow<List<ReadRecordSession>>`
- :192 `fun getBookCopySessions(...)`
- :221 `suspend fun countShelfCopies(bookName: String, bookAuthor: String): Int`
- :234 `fun getBookCopyReadTime(...)`
- :242 `fun getBookCopyTimelineDays(...)`
- :250 `fun getBookReadTime(bookName: String, bookAuthor: String): Flow<Long>`
- :264 `internal suspend fun reassignBookReadSessions(oldBook: Book, newBook: Book)`
- :329 `private fun List<ReadRecordSession>.toTimelineDays(): List<ReadRecordTimelineDay>`
- :339 `suspend fun getMergeCandidates(targetRecord: ReadRecord): List<ReadRecord>`
- :352 `suspend fun getUnknownAuthorRecords(bookName: String): List<ReadRecord>`
- :359 `suspend fun saveReadSession(newSession: ReadRecordSession)`
- :421 `private suspend fun hasKeepAliasDecision(bookName: String, bookAuthor: String): Boolean`
- :431 `private suspend fun updateReadRecord(session: ReadRecordSession, durationDelta: Long)`
- :454 `private suspend fun updateReadRecordDetail(...)`
- :490 `suspend fun deleteDetail(detail: ReadRecordDetail): Boolean`
- :526 `suspend fun deleteSession(requestedSession: ReadRecordSession): Boolean`
- :603 `private suspend fun rebuildDetailsAfterSessionMutation(...)`, :643 `private suspend fun updateReadRecordTotal(...)`
- :680 `suspend fun deleteReadRecord(record: ReadRecord): Boolean`
- :692 `suspend fun clearReadRecords(): Boolean`
- :703 `suspend fun mergeIndependentReadRecordsInto(targetRecord: ReadRecord, sourceRecords: List<ReadRecord>): Boolean`
- :709/:712 `private suspend fun mergeSingleReadRecordInto(...) / mergeIndependentReadRecords(...)`
- :748 `private suspend fun rebuildMergedDetails(...)`
- :792 `suspend fun repairDuplicateSessions(): Int`
- :821 `private suspend fun rebuildDetailsAfterSessionRepair(...)`
- :869 `suspend fun repairReadRecordIdentities(): ReadRecordRepairReport`
- :930 `suspend fun scanReadRecordIssues(): ReadRecordRepairReport`
- :961 `suspend fun reconcileRestoredReadRecordTotals()`

### 5.3 逐签名读函数体后的客观结论（本地有、上游 ReadRecordRepository.kt 无同名方法）

- `todayReadMillis(context): Promise<number>`（:177-182）函数体：`const today = ReadRecordRepository.toDateKey(Date.now());` + `loadDetails(context)` + `reduce` 取 `detail.date === today` 的 `readTime` 之和。上游无同名方法；上游 getTotalReadTime(): Flow<Long>（:95）为全量时长流。
- `loadBookSummaries(context, bookName, bookAuthor): Promise<ReadRecordSummary>`（:363-369）函数体：`loadSummaries` 后 `find(bookName && bookAuthor)`，未命中返回零值对象（:368 `deviceId: ''`）。上游对应语义分散在 getBookReadTime（:250）等 Flow 方法中，无同名方法。
- `loadBookTimelineDays(context, bookUrl, bookName, bookAuthor): Promise<ReadRecordSession[][]>`（:375-398）函数体：全部会话按 bookUrl（非空时）或书名作者匹配后，以 `toDateKey(session.startTime)` 分组，日期键倒序、天内开始时间倒序返回二维数组。上游有 getBookCopyTimelineDays（:242）与私有 toTimelineDays（:329）返回 `List<ReadRecordTimelineDay>`，无同名方法。
- `removeBook(context, bookName, bookAuthor): Promise<void>`（:951-967）函数体：三条 SQL —— `deleteSessionsByBook`（:959）、`deleteDetailsByBook`（:960）、`deleteSummaryByBook`（:961），均在事务内执行。上游有 deleteReadRecord(record)（:680）与 clearReadRecords()（:692），无同名方法。
- `migrateLegacyInto(context, store): Promise<number>`（:1237-1303）函数体：查现存会话去重键（:1239-1249），读 preferences `legado_read_time_records` 的 `records` 键（:1250-1252），按 `v1\n` 分隔行解析 7 段（:1258-1275），写入会话（:1268 deviceId 空串）并 `rewriteDerived`（:1343 位于下一方法共用路径）。上游全仓 grep 无该方法名。
- `migrateFromPreferences(context, store): Promise<void>`（:1303-1344）函数体：读 preferences `sessions_v1` 的 sessions 键（:1304-1306），解析行字段（:1313-1327；:1320 deviceId 来自 fields[0]），清空会话表后逐条 insert（:1335-1341），再 `rewriteDerived(store, sessions)`（:1343）。上游全仓 grep 无该方法名。
- `mergeContinuousSessions(sessions): ReadRecordSession[]`（:333-346）函数体：遍历会话，与前一条同书名同作者且间隔 `<= continuousSessionGapMs`（:339，常量 :97 `20 * 60 * 1000`）时合并 endTime。上游 ReadRecordViewModel.kt:294-314 有同名私有 UI 层实现（非 Repository 方法），上Repository 无同名方法。
- `restoreFromBackup` / `exportForBackup` / `clearAll` / `clearAliasDecisions` / `saveAliasDecision` / `loadAliasDecision` / `aliasKey` / `loadSkipDeleteConfirm` / `setSkipDeleteConfirm` / `normalizeIdentity` / `minPositive` / `midnightOf` / `nextMidnight` / `isStartDate` / `boundsOnDate` / `splitByDate` / `computeDerived` / `discardActive` / `touch` / `start` / `commit` / `toTimelineRecords` / `formatDuration` / `formatFriendlyDate` / `idFromBookUrl` / `isBookReadRecordDisabled` / `loadMergeCandidates` / `mergeReadRecords` / `loadUnknownAuthorRecords` / `deleteSessionById` / `deleteDetailByIdKey` / `deleteSummaryByKey` 等：本地签名见 5.1，上游 Repository 无同名方法（部分语义对应上游 Restore.kt 与 ViewModel 层，逐条映射超出本节签名范围）。

**本项命令与原始输出摘录**
- `grep -n -E "^  (async )?[a-zA-Z_]...\(|^  static ...\(|^  private ...\(" entry/src/main/ets/data/ReadRecordRepository.ets | head -200` → :117-:1303 方法签名 53 条（见 5.1）。
- `grep -n -E "^[[:space:]]+(private |internal |protected )?(suspend )?fun ..." .../ReadRecordRepository.kt | head -200` → :39-:961 方法签名 40 条（见 5.2）。
- `grep -rn -E "migrateFromPreferences|migrateLegacyInto|loadBookTimelineDays|removeBook|todayReadMillis|mergeContinuousSessions" --include=*.kt .../app/` → 输出仅 3 行：`ReadRecordViewModel.kt:145: mergeContinuousSessions(sessions).reversed()`、`ReadRecordViewModel.kt:294: private fun mergeContinuousSessions(...)`、`CacheDownloadAdmissionQueue.kt:36` 等 removeBook 命中位于缓存模块而非 ReadRecordRepository。
- `sed -n '177,200p' / '375,422p' / '951,974p' / '1237,1345p' entry/src/main/ets/data/ReadRecordRepository.ets | nl -ba` → 5.3 各方法函数体原文。

## 6) 两边都有但行为可能不同的方法清单（六组）

每组格式：上游行为一句（引函数体行号）/ 本地行为一句（引函数体行号）/ 差异事实一句（只列字段/语法不同）。

### 6.1 saveSession（上游 saveReadSession）

- 上游行为一句：上游 `suspend fun saveReadSession(newSession: ReadRecordSession)`（ReadRecordRepository.kt:359-418）在 withTransaction 中先按 deviceId+书名+作者+url+startTime+endTime+words 查重（:395-404），再 `dao.insertSession`（:407）、按 durationByDate 更新 detail（:408-415）、`updateReadRecord`（:416）。
- 本地行为一句：`static async saveSession(context, session): Promise<boolean>`（ReadRecordRepository.ets:573-607）经 saveQueue 串行，按 bookUrl+bookName+bookAuthor+startTime+endTime 查重（:589-593），`INSERT OR REPLACE` 写 words 列（:596-599），再 `rebuildDetailsAndSummaries(context, sessions)` 整体重算（:602）。
- 差异事实：上游查重键含 words 且不含 bookUrl（:395-402），本地查重键含 bookUrl 且不含 chapterIndex（:589-592）；上游增量更新 detail/summary（:409/:416），本地整体重算（:602）；返回值上游 Unit、本地 boolean。

### 6.2 deleteSession（上游 deleteSession）

- 上游行为一句：上游 `suspend fun deleteSession(requestedSession)`（ReadRecordRepository.kt:526-601）先按 id 或复合键定位真实会话（:530-540），按同书同日分组、以 20 分钟间隔合并会话组（:541-569），删除全组（:583）后逐设备重算 detail（:585-591）与 total（:592-597）。
- 本地行为一句：`static async deleteSessionById(context, session)`（ReadRecordRepository.ets:422-425）以书名+作者+bookUrl+起止时间调用 `deleteSessionsAndRebuild`（:423-425；函数体 :403-419：事务内执行 SQL 后 `rebuildDetailsAndSummaries`）。
- 差异事实：上游先按 id 定位并合并同日连续会话组（:530/:553），本地只用五元复合键单条定位（:424）；上游逐设备保留 legacy 时长（:571-576），本地整体重算（:418）。

### 6.3 deleteDetail（上游 deleteDetail）

- 上游行为一句：上游 `suspend fun deleteDetail(detail)`（ReadRecordRepository.kt:490-524）先算 existed（:492-494），按书名作者日期找出受影响设备（:496-503），算各设备 legacy 时长（:506-511），`deleteDetailByNameAndDate`（:512）、逐设备删会话（:514）并 `updateReadRecordTotal`（:515-520）。
- 本地行为一句：`static async deleteDetailByIdKey(context, deviceId, bookName, bookAuthor, date)`（ReadRecordRepository.ets:429-435）调用 `deleteSessionsAndRebuild` 执行 `deleteSessionsByBookAndDate`（:432-434），随后整体重算明细与汇总（:418）。
- 差异事实：上游删除 detail 行并保留 legacy 汇总时长（:512/:519），本地删会话后重算派生层（:411/:418）；上游返回 Boolean（:490），本地返回 Promise<void>（:429）。

### 6.4 mergeContinuousSessions

- 上游行为一句：上游同名私有 UI 函数 `mergeContinuousSessions(sessions: List<ReadRecordSession>)`（ReadRecordViewModel.kt:294-314）以 `gapLimit = CONTINUOUS_READ_SESSION_GAP_MILLIS`（:299，ReadRecordSession.kt:7 常量 `20 * 60 * 1000L`）按同书名同作者且间隔 <= gap 合并 endTime（:304-311），用于展示（ViewModel.kt:145）。
- 本地行为一句：`static mergeContinuousSessions(sessions)`（ReadRecordRepository.ets:333-346）同样按同书名同作者且 `<= continuousSessionGapMs`（:337-340，常量 :97 `20 * 60 * 1000`）合并 endTime，属于 Repository 层方法。
- 差异事实：上游合并发生在 ViewModel 展示层且合并的是 `words` 字段载体（ReadRecordSession.kt:37），本地在 Repository 层且字段载体名为 `chapterIndex`（ReadRecord.ets:53）；两处 gap 常量字面值相同（20*60*1000），来源文件与可见性不同。

### 6.5 repair

- 上游行为一句：上游 `suspend fun repairReadRecordIdentities(): ReadRecordRepairReport`（ReadRecordRepository.kt:869-927）在事务中规范化 summary（:874-884）、合并 detail（:885-901）、更新/删除 session（:902-919）、删重复（:920），返回 mergedCount/exceptionCount/normalizedRecordCount（:921-925）；另有 repairDuplicateSessions(): Int（:792-819）。
- 本地行为一句：`static async repair(context): Promise<ReadRecordRepairReport>`（ReadRecordRepository.ets:1046-1071）先 `scanIssues`（:1047），再规范化书名作者并以复合键去重会话（:1051-1066），`replaceSessions`（:1068）后 `rebuildDetailsAndSummaries`（:1069），返回 scan 报告。
- 差异事实：上游报告字段含 `exceptionCount`（ReadRecordRepairReport.kt），本地 ReadRecordRepairReport 仅 duplicateSessionCount/mergedCount/normalizedRecordCount（ReadRecord.ets:57-64）；上游分 summary/detail/session 三段原地修复，本地统一重写会话并重算。

### 6.6 scanIssues

- 上游行为一句：上游 `suspend fun scanReadRecordIssues(): ReadRecordRepairReport`（ReadRecordRepository.kt:930-952）只读统计：按 deviceId+书名+作者+起止+words 算重复会话（:934-936）、按规范化键算重复 summary/detail（:937-942）、算未规范化记录数（:943-946），返回报告（:947-951）。
- 本地行为一句：`static async scanIssues(context): Promise<ReadRecordRepairReport>`（ReadRecordRepository.ets:974-1038）只读：按书名+作者+bookUrl+起止算重复会话（:979-991）、按规范化检查（:987-990），再按会话计算期望 summary/detail 与实际逐键比对（:992-1032），返回报告（:1033-1037）。
- 差异事实：上游重复会话键含 deviceId 与 words（:935），本地键含 bookUrl 且不含 deviceId（:980-981）；上游 mergedCount 来自重复 summary+detail 数（:949），本地 mergedCount 来自期望值与实际值不一致的键数（:1019-1031）。

**本项命令与原始输出摘录**
- `sed -n '359,418p' .../ReadRecordRepository.kt | nl -ba -v359` → 上游 saveReadSession 原文（:395-416 关键行）。
- `sed -n '573,607p' entry/.../ReadRecordRepository.ets | nl -ba -v573` → 本地 saveSession 原文（:589-602 关键行）。
- `sed -n '490,525p' / '526,602p' .../ReadRecordRepository.kt | nl -ba` → 上游 deleteDetail/deleteSession 原文。
- `sed -n '403,442p' entry/.../ReadRecordRepository.ets | nl -ba -v403` → 本地 delete 组原文。
- `sed -n '288,320p' .../ReadRecordViewModel.kt | nl -ba -v288` 与 `sed -n '333,348p' entry/.../ReadRecordRepository.ets | nl -ba -v333` → 两侧 mergeContinuousSessions 原文。
- `sed -n '869,929p' / '930,990p' .../ReadRecordRepository.kt | nl -ba` → 上游 repair/scan 原文。
- `sed -n '974,1071p' entry/.../ReadRecordRepository.ets | nl -ba -v974` → 本地 scanIssues/repair 原文。

# 第12项：文档引用核实+未查到清单（本地仓库 docs/）

本文件只记录原始材料：文件路径、行号、grep 命中行、代码原文、命令输出原文。结论仅描述「行内容对不对得上」。所有相对路径基于本地仓库根 N:\HarmonyProjects\legado-with-md3-harmonyos，Bash 挂载 /n/HarmonyProjects/legado-with-md3-harmonyos。

## 0. 章节范围定位

原文断言（docs/FEATURES.md）：
- docs/FEATURES.md:215 原文：215:## 四、阅读记录
- docs/FEATURES.md:277 原文：277:## 五、外观
- wc -l docs/FEATURES.md 输出原文：421 legado-with-md3-harmonyos/docs/FEATURES.md
- 第四章范围：215–276 行（不含 277 行的第五章标题）。

**本项命令与原始输出摘录**
- grep -n '^## 四、' legado-with-md3-harmonyos/docs/FEATURES.md → 215:## 四、阅读记录
- grep -n '^## 五、' legado-with-md3-harmonyos/docs/FEATURES.md → 277:## 五、外观
- wc -l legado-with-md3-harmonyos/docs/FEATURES.md → 421 legado-with-md3-harmonyos/docs/FEATURES.md

## 1. 第四章「文件:行」断言逐条核实

说明：文档里的代码路径写的是简写（如 pages/ProfileSubPages.ets），实际文件路径为 entry/src/main/ets/pages/ProfileSubPages.ets。find 得到的真实路径：
- find legado-with-md3-harmonyos -type f -name 'ProfileSubPages.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfileSubPages.ets
- find legado-with-md3-harmonyos -type f -name 'Index.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/Index.ets、legado-with-md3-harmonyos/entry/src/ohosTest/ets/testability/pages/Index.ets
- find legado-with-md3-harmonyos -type f -name 'ReadRecordOverviewPage.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/ReadRecordOverviewPage.ets
- find legado-with-md3-harmonyos -type f -name 'ReadRecordRepository.ets' → legado-with-md3-harmonyos/entry/src/main/ets/data/ReadRecordRepository.ets
- find legado-with-md3-harmonyos -type f -name 'ReadRecord.ets' → legado-with-md3-harmonyos/entry/src/main/ets/model/ReadRecord.ets
- find legado-with-md3-harmonyos -type f -name 'BookInfoPage.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/BookInfoPage.ets
- find legado-with-md3-harmonyos -type f -name 'ReaderPage.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/ReaderPage.ets
- find legado-with-md3-harmonyos -type f -name 'ReadRecordHeatmap.ets' → legado-with-md3-harmonyos/entry/src/main/ets/components/ReadRecordHeatmap.ets
- find legado-with-md3-harmonyos -type f -name 'ProfilePage.ets' → legado-with-md3-harmonyos/entry/src/main/ets/pages/ProfilePage.ets

### 1.1 入口与宿主挂载（docs/FEATURES.md:221）
原文断言：入口：我的 → 阅读记录（pages/ProfilePage.ets:89）。列表页是 pages/ProfileSubPages.ets:3014-:3876 的 ReadRecordsPage，宿主挂载在 pages/Index.ets:7864。
- pages/ProfilePage.ets:89 实际内容（sed -n '85,92p' 第 5 行）：          this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
  grep -n '阅读记录' entry/src/main/ets/pages/ProfilePage.ets 输出：77:            ProfileRow({ title: '阅读记录', detail: '', onSelect: () => this.onOpenDetail(ProfileRoute.READ_RECORDS) })；118:    if (this.title === '阅读记录') { return 'profileHistory'; }
  结论：偏移（「阅读记录」实际第 77 行、第 118 行；第 89 行是 animateTo 代码）。
- pages/ProfileSubPages.ets:3014 实际内容：3014:             .fontSize(16).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
  grep -n 'struct ReadRecordsPage' 输出：3438:export struct ReadRecordsPage {。结论：偏移（ReadRecordsPage 实际第 3438 行）。
- pages/ProfileSubPages.ets:3876 实际内容：3876:   }。结论：偏移。
- pages/Index.ets:7864 实际内容：7864:     }。结论：偏移。grep -n 'READ_RECORDS' 输出：8938:          onOpenReadRecords: () => this.openProfileDetail(ProfileRoute.READ_RECORDS),；9003:          onOpenReadRecords: () => this.openProfileDetail(ProfileRoute.READ_RECORDS),；9872:        } else if (this.profileSubpage === ProfileRoute.READ_RECORDS) {

**本项命令与原始输出摘录**：sed -n '85,92p' entry/src/main/ets/pages/ProfilePage.ets；grep -n '阅读记录' entry/src/main/ets/pages/ProfilePage.ets；sed -n '3014p;3876p' entry/src/main/ets/pages/ProfileSubPages.ets；grep -n 'struct ReadRecordsPage' entry/src/main/ets/pages/ProfileSubPages.ets；sed -n '7864p' entry/src/main/ets/pages/Index.ets；grep -n 'READ_RECORDS' entry/src/main/ets/pages/Index.ets（输出原文见上）。

### 1.2 三种视图（docs/FEATURES.md:222）
原文断言：档位循环在 pages/ProfileSubPages.ets:3078 的 cycleDisplayMode()，标签在 :3072-:3076，渲染分别在 :3600、:3631、:3658。
- :3078 实际内容：3078: const BOOKMARK_EMPTY_FACES: string[] = [；cycleDisplayMode 实际在 3503:  private cycleDisplayMode(): void {。结论：偏移。
- :3072-:3076 实际内容：3072:   chapterIndex: number; / 3073:   chapterPosition: number; / 3074:   /** 记录里带的书源地址；与当前书籍不一致时显示「其他书源」，对齐上游 marks_other_source。 */ / 3075:   sourceUrl: string; / 3076: }。三视图标签实际在 3498:    if (this.displayMode === 1) { return '时间线视图'; }、3499:    if (this.displayMode === 2) { return '最后阅读视图'; }。结论：偏移。
- :3600 实际内容：3600:         chapterIndex: first.chapterIndex；渲染分支实际在 4047:            if (this.displayMode === 0) {、4078:            } else if (this.displayMode === 1) {。结论：偏移。
- :3631 实际内容：3631:       if (!result.some((item: ReadTimeRecord) => item.bookId === record.bookId)) { result.push(record); }；「合并」文字实际在 4118:                    Text('合并').fontSize(12).fontColor(this.themeColorAccent)。结论：偏移。
- :3658 实际内容：3658:     for (let index = 0; index < 42; index++) {。结论：偏移。

**本项命令与原始输出摘录**：sed -n '3072,3078p' entry/src/main/ets/pages/ProfileSubPages.ets；grep -n 'cycleDisplayMode|displayMode|struct ReadRecordsPage' entry/src/main/ets/pages/ProfileSubPages.ets → 3498/3499/3503/3507/4047/4078 等行；sed -n '3600p;3631p;3658p' entry/src/main/ets/pages/ProfileSubPages.ets（输出原文见上）。

### 1.3 搜索（docs/FEATURES.md:223）
原文断言：搜索：按书名或作者子串过滤（getVisibleRecords() :3082-:3087，输入框 :3562-:3567）。
- :3082-:3087 实际内容：3082: @Component / 3083: export struct AllBookmarksPage { / 3084:   @State exportMenuVisible: boolean = false; / 3085:   @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22'; / 3086:   @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038'; / 3087:   @StorageProp('appTopInset') appTopInset: number = 0;。getVisibleRecords 实际在 3507:  private getVisibleRecords(): ReadTimeRecord[] {。结论：偏移。
- :3562-:3567 实际内容：3562:       if (!keys.includes(key)) { keys.push(key); } / 3563:     } / 3564:     const ordered = keys.sort((left: string, right: string) => right.localeCompare(left)); / 3565:     if (this.selectedDateKey.length > 0) { / 3566:       return ordered.filter((key: string) => key === this.selectedDateKey); / 3567:     }。搜索框实际见 docs/parity/BOOKSHELF.md:366 写的是 :3560-:3570（showSearch 搜索框）。结论：偏移。

**本项命令与原始输出摘录**：sed -n '3082,3087p'、sed -n '3562,3567p' entry/src/main/ets/pages/ProfileSubPages.ets；grep -n 'getVisibleRecords|showSearch' entry/src/main/ets/pages/ProfileSubPages.ets → 3507 / 3460:  @State showSearch: boolean = false; / 3560；grep -n '阅读记录搜索' docs/parity/BOOKSHELF.md → 366 行原文（输出见第 4.1 节）。

### 1.4 总成就卡/总览页/合并/扫描修复/清空/删除确认/别名/详情面板/记账/跨午夜（docs/FEATURES.md:224-234）
- 224 阅读总成就卡（:3590-:3599）：实际内容 3590:     const merged = ReadRecordRepository.mergeContinuousSessions(sessions); … 3599:         durationMs: session.endTime - session.startTime,（getRecordsForDate 合并/重组行）。「阅读总成就」文字实际在 4038:              Text('阅读总成就').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)。结论：偏移。
- 225 热力图（:3847 / :3812-:3840 / :3820/:3822/:3836 / 组件 210 行）：3847:     const next = new Set<string>(this.mergeSelectedKeys);；「显示阅读热力图」实际在 4305:      ReadRecordOptionRow({ icon: 'chart', title: '显示阅读热力图', detail: '按周网格查看近一年阅读', onSelect: () => {；ReadRecordCalendarSheet 实际在 4270:  private ReadRecordCalendarSheet() {；「查看全部」实际在 4024:          Text('查看全部').fontSize(13).fontColor(this.themeColorAccent) 与 4280 同文；3820:     if (target === undefined) {、3822:         deviceId: '', bookName: record.bookName, bookAuthor: record.bookAuthor,、3836:     return `${item.bookName}\u0000${item.bookAuthor}`;。wc -l components/ReadRecordHeatmap.ets → 210 legado-with-md3-harmonyos/entry/src/main/ets/components/ReadRecordHeatmap.ets（命中）。结论：除组件行数外均偏移。
- 226 阅读总览页：wc -l pages/ReadRecordOverviewPage.ets → 521 legado-with-md3-harmonyos/entry/src/main/ets/pages/ReadRecordOverviewPage.ets（文档写 519 行，偏移）。:97 → 97:       Text('阅读时长').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)（命中）；:165 → 165:       Text('阅读数据').fontSize(16).fontWeight(FontWeight.Medium)（命中）；:144-:152 → 144:   private statItems(): StatItem[] { / 145:     return [ / 146:       { label: '阅读时间', value: hourMinuteLabel(this.totalTime) }, / 147:       { label: '阅读天数', value: `${this.readingDays}天` }, / 148:       { label: '累计读过', value: `${this.totalBooks}本` }, / 149:       { label: '读完书籍', value: `${this.finishedBooks}本` }, / 150:       { label: '在读书籍', value: `${this.readingBooks}本` } / 151:     ]; / 152:   }（命中）；:196 → 196:       Text('阅读时长榜')...（命中）；:297 → 297:       Text('读书日历')...（命中）。宿主 :7877 → 7877:       this.httpTtsSources = HttpTtsRepository.getAll();（偏移）。
- 227 合并同名记录（:3668/:3737/:3405）：3668:     const year = today.getFullYear();；3737:     this.selectedKeys = next;；3405:   @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';。「合并」实际在 4118 / 4187:      Text('合并阅读记录').fontSize(18)... / 4221:        Text('合并').fontSize(16)...；确认合并实际在 3852:  /** 确认合并：把勾选的候选会话改判到目标，再通知 Index 重读三表。 */。结论：均偏移。
- 228 扫描与修复（:3858/runScanIssues :3460/:3860/runRepair :3472/Repository :962/:1034）：3858:       this.mergeSelectedKeys.has(this.mergeCandidateKey(item));；3460:   @State showSearch: boolean = false;；3860:     await ReadRecordRepository.mergeReadRecords(context, target, sources);；3472:   @State showDeleteConfirm: boolean = false;；Repository 962:       store.commit();、1034:       duplicateSessionCount: duplicateSessionCount,。真实定义：3907:  private async runScanIssues(): Promise<void> {、3919:  private async runRepair(): Promise<void> {、4316:        onSelect: (): void => { this.runScanIssues(); })、4318:        onSelect: (): void => { this.runRepair(); })、974:  static async scanIssues(context: Context): Promise<ReadRecordRepairReport> {、1046:  static async repair(context: Context): Promise<ReadRecordRepairReport> {。结论：均偏移。
- 229 清空（:3861/:3785/:3786/:3502）：3861:     this.showMergeSheet = false;；3785:         const endTime = Number(parts[4]);；3786:         const hit = this.records.find((item: ReadTimeRecord) =>；3502: （空行）。真实清空入口：4320:        onSelect: (): void => { this.showActionsSheet = false; this.requestClearAll(); })、3931:  private requestClearAll(): void {、3943:  private async confirmClearAll(): Promise<void> {。结论：均偏移。
- 230 删除确认两档（:3048-:3055/:3302/:3314-:3318/:3863）：3048: } / 3049: （空）/ 3050: export interface BookmarkBookSummary { / 3051:   key: string; / 3052:   title: string; / 3053:   author: string; / 3054:   bookmarkCount: number; / 3055:   noteCount: number;；3302:               } else {；3314:                         onJump: () => {、3315:                           if (entry.kind === 'bookmark') { this.onEditBookmark(entry.id); }、3316:                         }、3317:                       })、3318:                     }；3863:     this.onRecordsChanged();。结论：均偏移。
- 231 别名归属（Index :6104/:6140/:6153，ProfileSubPages :3867）：6104:     }、6140:       this.backupStatusMessage = `已上传 ${fileName} 到 WebDAV。`;、6153:     if (context === undefined || this.backupBusy) { return; }；真实定义 7125:  private checkReadRecordAlias(book: Book): void {、7161:  private askReadRecordAlias(bookTitle: string, totalLabel: string): Promise<boolean> {、7173:  private async openBook(book: Book): Promise<void> {、7174:    this.checkReadRecordAlias(book);；3867:   private clearAliasDecisions(): void {（命中）。结论：Index 三处偏移，3867 命中。
- 232 详情内嵌面板（BookInfoPage :272/:151/:458-:515/:493-:494，Index :746-:774/:761）：272: （空行）；动作卡实际 918:            BookInfoAction({ icon: 'profileTimeline', label: '阅读记录', onSelect: () => this.openReadRecordPanel() })；openReadRecordPanel 实际 533:  private async openReadRecordPanel(): Promise<void> {；面板实际含 1058:              Text('阅读记录').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#ECEEF2').layoutWeight(1)、1087:                            if (session.chapterLabel.length > 0) {、1088:                              Text(session.chapterLabel).fontSize(12)；493:   }、494: （空行）；Index 746:   /** 批5：面板展示的播放状态/句序，来自 SystemTtsPlayer 回调。 */、761:   private readAloudTimerId: number = -1;、774:    // `$r('app.color.start_window_background')` 的 base 浅色值，等于把白闪放回来。；「第 N 章」拼接实际 972:          chapterLabel: session.chapterIndex > 0 ? `第 ${session.chapterIndex + 1} 章` : ''。结论：均偏移。
- 233 记账（ReaderPage :847-:849；Repository :93/:520/:95/:97/:561）：847:   @Prop autoReadSpeedSeconds: number = 10;、848:   private autoPageTimer: number = -1;、849:   /** 自动翻页的逐帧揭示高度（vp），0 表示没有在揭示。 */；Repository 93:   static readonly minimumReadDurationMs: number = 10 * 1000;（命中）、520:   static touch(chapterIndex: number): void {（commit 实际 532:  static async commit(context: Context): Promise<void> {，偏移）、95:   static readonly autoSaveIntervalMs: number = 120 * 1000;（命中）、97:   static readonly continuousSessionGapMs: number = 20 * 60 * 1000;（命中）、561:     ReadRecordRepository.activeBookName = '';（saveSession 实际 573:  static async saveSession(context: Context, session: ReadRecordSession): Promise<boolean> {，偏移）。
- 234 跨午夜（Repository :703/注释 :698-:702/:718）：703:       await store.executeSql(ReadRecordRepository.insertSummary, [；698:         detail.readTime, detail.readWords, detail.firstReadTime, detail.lastReadTime,、699:       ]);、700:     }、701:     await store.executeSql(ReadRecordRepository.deleteSummaries);、702:     for (const summary of derived.summaries) {；718:     let cursor = session.startTime;。真实定义 715:  private static splitByDate(session: ReadRecordSession): Map<string, number> {、730:  private static boundsOnDate(session: ReadRecordSession, date: string): number[] {。结论：均偏移。

**本项命令与原始输出摘录**：awk 'BEGIN{...}{print NR": "$0}' entry/src/main/ets/pages/ProfileSubPages.ets（按 224-234 各断言行号）；sed -n '857p;...' 等；grep -n '调用关键词' 各文件（真实定义行号见上）；wc -l entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/components/ReadRecordHeatmap.ets → 521 / 210；完整 stdout 见本任务执行记录。

### 1.5 4.2 节其余断言（私密脱敏、书签卡，docs/FEATURES.md:240-255）
- 书签卡（:2996-:2997，struct BookmarkEntryCard :2979）：2996:                 }.width(40).height(40)、2997:           .onClick(() => { this.ruleActionsMenuVisible = !this.ruleActionsMenuVisible; })、2979:   }；真实：3403: struct BookmarkEntryCard {、3421:        Text(this.entry.chapterName.length > 0 ? this.entry.chapterName : `第 ${this.entry.chapterIndex + 1} 章`)。结论：偏移。
- 上游 .kt 断言（:253）：本地仓库内 find legado-with-md3-harmonyos -type f \( -name 'PrivateListMasking.kt' -o -name 'ReadRecordScreen.kt' -o -name 'ReadRecordOverviewScreen.kt' -o -name 'BookInfoReadRecordSheet.kt' \) 输出为空。结论：文件不存在（本地仓库内）。
- 私密统计（:255）：Model/BookGroup.ets:9 → 9:   isPrivate: boolean;（命中）、:23 → 23:   isPrivate: boolean;（命中）；全仓 grep -rn 'isPrivate' entry/src/main/ets/ | wc -l → 72（文档写 30 处，偏移）；pages/BookshelfPage.ets:416 → 416:       return name === '本地未分组' ? names.length === 0 : names.includes(name);（不是「私有标记未生效」文案，偏移）。

**本项命令与原始输出摘录**：sed -n '2996,2997p' entry/src/main/ets/pages/ProfileSubPages.ets；grep -n 'struct BookmarkEntryCard' entry/src/main/ets/pages/ProfileSubPages.ets → 3403；grep -n '第 ${' entry/src/main/ets/pages/ProfileSubPages.ets → 3421 / 3617；find legado-with-md3-harmonyos -type f \( -name 'PrivateListMasking.kt' -o -name 'ReadRecordScreen.kt' -o -name 'ReadRecordOverviewScreen.kt' -o -name 'BookInfoReadRecordSheet.kt' \) → 无输出；grep -rn 'isPrivate' entry/src/main/ets/ | wc -l → 72；sed -n '9p;23p' entry/src/main/ets/model/BookGroup.ets；sed -n '416p' entry/src/main/ets/pages/BookshelfPage.ets（输出原文见上）。

## 2. 三条特别核实（自己验）

### 2.a ReadTimeRecord 有没有 chapterIndex 字段的那条断言
原文断言（docs/FEATURES.md:240，逐字）：model/ReadRecord.ets:72-:80 的 ReadTimeRecord 只有 id/bookId/bookName/bookAuthor/startTime/endTime/durationMs，没有 chapterIndex；
现在真实行号与真实代码（sed -n '72,82p' entry/src/main/ets/model/ReadRecord.ets）：
72:export interface ReadTimeRecord {
73:  id: string;
74:  bookId: string;
75:  bookName: string;
76:  bookAuthor: string;
77:  startTime: number;
78:  endTime: number;
79:  durationMs: number;
80:  /** 本次会话所在章节序号（0 基）。0 表示未知：旧记录与会话重建路径都写 0。 */
81:  chapterIndex?: number;
82:}
补充：grep -n 'chapterLabelOf' entry/src/main/ets/pages/ProfileSubPages.ets → 3615:  private chapterLabelOf(record: ReadTimeRecord): string {、3617:    return index > 0 ? `第 ${index + 1} 章` : '';。
结论：偏移（断言行 72-:80 指向接口 72-80 行，第 80 行为注释、第 81 行是 chapterIndex?: number;；当前 chapterIndex 字段实际在第 81 行）。
**本项命令与原始输出摘录**：sed -n '72,82p' entry/src/main/ets/model/ReadRecord.ets（上方 11 行原文）；grep -n 'chapterIndex' entry/src/main/ets/model/ReadRecord.ets → 81:  chapterIndex?: number;；grep -n 'chapterLabelOf' entry/src/main/ets/pages/ProfileSubPages.ets → 3615 / 3617。

### 2.b toTimelineRecords 带不带章号的那条断言
原文断言（docs/FEATURES.md:240，逐字）：data/ReadRecordRepository.ets:272-:286 的 toTimelineRecords(sessions) 也不带章号。所以 :3600/:3631/:3658 三个渲染分支无从显示。
现在真实行号与真实代码（awk 'NR>=277&&NR<=298{print NR": "$0}' entry/src/main/ets/data/ReadRecordRepository.ets）：
277:   /**
278:    * 转成旧版扁平记录，供阅读记录页现有的三种视图直接渲染。
279:    *
280:    * 旧视图只认 id/bookId/bookName/bookAuthor/startTime/endTime/durationMs，
281:    * 这里按会话一一映射，等页面改成直接读会话与明细后再撤掉。
282:    */
283:   static toTimelineRecords(sessions: ReadRecordSession[]): ReadTimeRecord[] {
284:     const records: ReadTimeRecord[] = [];
285:     for (const session of sessions) {
286:       records.push({
287:         id: `${session.bookUrl}-${session.startTime}-${session.endTime}`,
288:         bookId: session.bookUrl,
289:         bookName: session.bookName,
290:         bookAuthor: session.bookAuthor,
291:         startTime: session.startTime,
292:         endTime: session.endTime,
293:         durationMs: session.endTime - session.startTime,
294:         chapterIndex: session.chapterIndex
295:       });
296:     }
297:     return records;
298:   }
结论：偏移（断言行 272-:286 里 272-274 是 summaries.sort 收尾、275 空行、277-282 注释；toTimelineRecords 实际定义第 283 行，章号透传在第 294 行 chapterIndex: session.chapterIndex）。
**本项命令与原始输出摘录**：awk 'NR>=277&&NR<=298{print NR": "$0}' entry/src/main/ets/data/ReadRecordRepository.ets（上方 22 行原文）；grep -n 'toTimelineRecords' entry/src/main/ets/data/ReadRecordRepository.ets → 283:  static toTimelineRecords(sessions: ReadRecordSession[]): ReadTimeRecord[] {。

### 2.c 「两处重建会话时把章号写死成 0」那条断言（含它给的两个行号）
原文断言（docs/FEATURES.md:248/250/251/252，逐字）：
- 248:**二、两处重建会话时把章号写死成 0**
- 250:| pages/ProfileSubPages.ets:3156-:3159 | getRecordsForDate() 重建 ReadRecordSession 供 mergeContinuousSessions 用 | 合并只按时间连续性判断，不看章号，目前无可见错误 |
- 251:| pages/ProfileSubPages.ets:3343-:3345 | 单条删除时重建会话供 deleteSessionById 用 | 删除按 bookName + bookAuthor + 起止时间匹配（:3339-:3341），同样不依赖章号 |
- 252:这两处是「将来要显示章号时必须先修」的前置条件，不是当下的可见缺陷。
现在真实行号与真实代码：
第一处 :3156-:3159 实际内容（awk 原文）：
3156:   /**
3157:    * 当前书在某一 tab 下的条目数。
3158:    * 不能沿用进入书籍时的 `book.bookmarkCount` 快照：删除/编辑书签后 entries 已更新，
3159:    * 快照不会重算，tab 标签会停在旧数字（上游 AllBookmarkViewModel 是从实时列表算的）。
该处是书签 tab 计数注释，无章号赋值。
getRecordsForDate 实际在 3576:  private getRecordsForDate(dateKey: string): ReadTimeRecord[] {，重建会话原文（awk 'NR>=3576&&NR<=3604'）：
3576:   private getRecordsForDate(dateKey: string): ReadTimeRecord[] {
3577:     const originals = this.getVisibleRecords().filter((record: ReadTimeRecord) =>
3578:       this.getDateKey(record.startTime) === dateKey);
3579:     const sessions: ReadRecordSession[] = [];
3580:     for (const record of originals) {
3581:       const session: ReadRecordSession = {
3582:         deviceId: '', bookName: record.bookName, bookAuthor: record.bookAuthor,
3583:         bookUrl: record.bookId, startTime: record.startTime, endTime: record.endTime,
3584:         chapterIndex: record.chapterIndex ?? 0
3585:       };
3586:       sessions.push(session);
3587:     }
3588:     // mergeContinuousSessions 要求输入按 startTime 升序；this.records 原是 endTime 倒序。
3589:     sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
3590:     const merged = ReadRecordRepository.mergeContinuousSessions(sessions);
3591:     const result: ReadTimeRecord[] = [];
3592:     for (const session of merged) {
3593:       const first = originals.find((item: ReadTimeRecord) =>
3594:         item.startTime === session.startTime && item.bookId === session.bookUrl);
3595:       if (first === undefined) { continue; }
3596:       const row: ReadTimeRecord = {
3597:         id: first.id, bookId: first.bookId, bookName: first.bookName, bookAuthor: first.bookAuthor,
3598:         startTime: first.startTime, endTime: first.endTime,
3599:         durationMs: session.endTime - session.startTime,
3600:         chapterIndex: first.chapterIndex
3601:       };
3602:       result.push(row);
3603:     }
3604:     return result.sort((left: ReadTimeRecord, right: ReadTimeRecord) => right.startTime - left.startTime);
第二处 :3343-:3345 实际内容：
3343:                   this.selectedTab = target.length > 0 ? 1 : 0;
3344:                   this.searchQuery = '';
3345:                   if (target.length > 0) {
该处是书签目标 tab 选择，无会话重建。
deleteSessionById 调用处实际在 3790:          const session: ReadRecordSession = {，原文（awk 'NR>=3780&&NR<=3800'）：
3786:         const hit = this.records.find((item: ReadTimeRecord) =>
3787:           item.bookName === parts[1] && item.bookAuthor === parts[2] &&
3788:           item.startTime === startTime && item.endTime === endTime);
3789:         if (hit !== undefined) {
3790:           const session: ReadRecordSession = {
3791:             deviceId: '', bookName: parts[1], bookAuthor: parts[2], bookUrl: hit.bookId,
3792:             startTime: startTime, endTime: endTime, chapterIndex: 0
3793:           };
3794:           await ReadRecordRepository.deleteSessionById(context, session);
3795:         }
全仓 grep -rn 'chapterIndex: 0' entry/src/main/ets/ 输出原文（12 条）：
entry/src/main/ets/data/ArchiveImporter.ets:188:      chapterIndex: 0,
entry/src/main/ets/data/BookshelfListTransfer.ets:115:        chapterIndex: 0,
entry/src/main/ets/data/EpubRepository.ets:305:        chapterIndex: 0,
entry/src/main/ets/data/mobi/Kf6Book.ets:144:      chapterIndex: 0,
entry/src/main/ets/data/mobi/Kf8Book.ets:202:      chapterIndex: 0,
entry/src/main/ets/data/PdfRepository.ets:90:        chapterIndex: 0,
entry/src/main/ets/data/ReadRecordRepository.ets:1274:          chapterIndex: 0
entry/src/main/ets/data/UmdRepository.ets:139:        chapterIndex: 0,
entry/src/main/ets/pages/ProfileSubPages.ets:3410:    chapterIndex: 0, chapterPosition: 0, sourceUrl: ''
entry/src/main/ets/pages/ProfileSubPages.ets:3792:            startTime: startTime, endTime: endTime, chapterIndex: 0
entry/src/main/ets/pages/ReaderBookmarkEditor.ets:11:    chapterIndex: 0, chapterName: '', chapterPosition: 0, bookText: '', content: '', createdAt: 0
entry/src/main/ets/pages/ReaderMarkingEditor.ets:223:    id: '', bookId: '', bookName: '', bookAuthor: '', bookUrl: '', chapterIndex: 0, chapterName: '',
结论：断言给的行号 :3156-:3159 对应书签 tab 计数注释、:3343-:3345 对应书签目标 tab 选择，行内容对不上（偏移）；当前 getRecordsForDate 重建会话实际在 3584 行 chapterIndex: record.chapterIndex ?? 0，删除会话重建实际在 3792 行 chapterIndex: 0。
**本项命令与原始输出摘录**：sed -n '245,270p' docs/FEATURES.md（表格原文）；awk 'NR>=3156&&NR<=3159{print NR": "$0}'、awk 'NR>=3343&&NR<=3345{print NR": "$0}'、awk 'NR>=3576&&NR<=3604{print NR": "$0}'、awk 'NR>=3780&&NR<=3800{print NR": "$0}' entry/src/main/ets/pages/ProfileSubPages.ets（原文见上）；grep -rn 'chapterIndex: 0' entry/src/main/ets/（12 条原文见上）。

## 3. docs/KNOWN-ISSUES.md 中「阅读记录」命中条目
命令：grep -n '阅读记录' legado-with-md3-harmonyos/docs/KNOWN-ISSUES.md
命中行原文（6 条）：
122:> **r341 已补齐 F 块其余 5 行**：失效记录接回与判据（`data/LocalBookImportPlanner.ets` 的 `planLocalBookImportReuse`，接回时只删旧 `bookUrl` 的 `chapters` 行、保留分组与阅读记录）、多选导入（`BookRepository.pickLocalBookUris` 的 `maxSelectNumber = 500` + `importLocalBooks` 串行导入、部分失败不打断）、导入确认页「已在书架」标记（`pages/LocalBookImportPage.ets`）、文件名解析书名作者（`BookRepository.parseNameAuthor`，作者不再恒空、也不再写死「本地 TXT」）。三处与上游不同：接回判据的「文件名相同」改用 `title`（本地 `originName` 落的是 `local-<md5>.txt`，不是文件名，因此手工改过书名的记录接不回）；只放开多选、未放开 PDF/MOBI/AZW3/ZIP 后缀（本地没有这几种格式的解析器）；确认页取代上游的「浏览文件夹列表页」（鸿蒙 `DocumentViewPicker` 不提供目录枚举）。
137:> 修法：`BookInfoPage` 加 `@StorageProp` 读 `PrivateAccessRepository` 的解锁态，未解锁时把封面 / 简介 / 章节名替换成遮罩行并禁用编辑与阅读记录入口。判为**安全相关的行为不一致**（不是纯观感），所以记在这里而不是只记在验证记录里。
159:- 阅读记录会话、按日明细和按书汇总已由原生本地仓储承载；Android ZIP 中的 `readRecord.json`、`readRecordDetail.json`、`readRecordSession.json` 仍仅作兼容归档保留，不导入原生阅读记录。
179:**KI-LB3 详情页顶栏与更多菜单（10 行）** —— 覆盖顶栏更多菜单（18 项）及其中的上传书籍、同步到远端、禁用阅读记录、置顶、设置书籍变量、允许更新、长按分章、删除确认、设为私密。
182:为什么不修：其中「上传书籍」「同步到远端」依赖 WebDAV（本表 E 块已登记 WebDAV 四行未接）；「禁用阅读记录」「允许更新」「设为私密」需要 `books` 表的 `disableReadRecord`/`canUpdate`/`isPrivate` 三列——DDL 里有（`data/RdbSchema.ets:253`、`:252`、`:91`），但 `data/BookRepository.ets:127-131` 的 `selectBooksSql` 只 SELECT 22 列、`:674-717` 的 `readBookRow` 也没读它们，属于「列在库里但读不出来」；「长按分章」需要 `splitLongChapter`，本地全仓 0 命中。
220:- 阅读记录真实跨午夜持久化、损坏数据扫描/修复提示、阅读字数采集仍未完成或未验。书籍别名归属已接通（`pages/Index.ets:5946` 的 `checkReadRecordAlias` 在 `:5995` 的 `openBook` 开头调用，合并走 `data/ReadRecordRepository.ets:862`/`:884`/`:894`/`:906`）。
带 KI 编号与标题的命中：179:**KI-LB3 详情页顶栏与更多菜单（10 行）**（该行含「禁用阅读记录」）；其余 5 条命中行不含 KI 编号标题。
补充命令 grep -n 'KI-REL1\|KI-REL5' docs/KNOWN-ISSUES.md 命中行原文：
96:0.1.0 开发预览发布时用户报了五条体验问题。发布当时代码一行未改；此后 KI-REL1 已在 r325、KI-REL2 在 r326、KI-REL3 在 r327、KI-REL4 在 r328 修复，**只剩 KI-REL5 未修**。KI-REL6、KI-REL7 不属于那五条，是后续新发现后按同一编号续排的：**KI-REL7 已在 r344 修复**，KI-REL6 仍未修。派活时按编号引用，根因已在下面各条末尾给出行号，不要重新定位。
98:**KI-REL1 滚动阅读跳章闪烁** —— 换章时整章重新分页，重排期间画布空着。入口 `entry/src/main/ets/pages/ReaderPage.ets:1531 onReaderContentChanged()`（清 `localReaderPages` + `scrollOffset = 0` 后 `rebuildReaderPages()`），`:5706-5712` 注释说明照上游 `ReaderCanvasSurface.kt:254` 不用滚动兜底。补法：跨章增量追加，或重排期保留上一章尾页作过渡帧；**不要**改两套排版兜底。
125:**KI-REL5 浅色模式适配差** —— 深色模式的适配明显好于浅色，浅色模式配色未打磨。根因：r300–r317 的深色模式改造集中在夜间配色与主题包，日间配色基本沿用改造前的旧值，`entry/src/main/resources/base/element/color.json` 里的 `theme_*` 日间色没重新对齐上游浅色方案。补法：按上游 `ThemeConfigScreen.kt` 的浅色档逐项对齐日间色，与深色同一套 token。
补充命令 grep -n 'KI-REL' docs/FEATURES.md 命中：142 / 154 / 275 / 325 / 342（行内容见第 0、1 节说明）。

**本项命令与原始输出摘录**：grep -n '阅读记录' legado-with-md3-harmonyos/docs/KNOWN-ISSUES.md（6 条原文见上）；grep -n 'KI-REL1\|KI-REL5' legado-with-md3-harmonyos/docs/KNOWN-ISSUES.md（3 条原文见上）；grep -n 'KI-REL' legado-with-md3-harmonyos/docs/FEATURES.md → 142/154/275/325/342。

## 4. docs/parity/ 中「阅读记录」与 readRecord 命中

### 4.1 grep -rn '阅读记录' docs/parity/（命中行原文）
命令：grep -rn '阅读记录' legado-with-md3-harmonyos/docs/parity/
BOOKSHELF.md:41:重盘补出的主要漏项：AI 自动分组、标签匹配规则与同步、分组四宫格预览与计数、文件夹根视图（`bookGroupStyle == 2` 第三档）、卡片未读角标 / 更新红点 / 更新中指示 / 类型标签 / 来源标签 / 自定义标签 / 简介 / 更新时间 / 最新章节、选择模式七件套、私密分组与解锁、书架设置 44 个一级控件、详情页 20 个菜单动作中的 15 项、简介四分支渲染、角色 / 知识 / 事件卡、阅读记录热力图与图表与合并同名。
BOOKSHELF.md:52:其中一条是**状态判错而非漏列**：r279 把「动作卡·阅读记录」判为已接，但上游是本书专属的内嵌面板（`BookInfoReadRecordSheet.kt:41-116`），本地 `pages/BookInfoPage.ets:197` 点开跳的是全局阅读记录页。r280 拆成「入口已接」+「面板未接」两行。
BOOKSHELF.md:281:| 菜单·阅读记录 | `BookInfoContract.kt:376-396` | `pages/BookInfoPage.ets:254` | 已接 | 本地走动作卡而非菜单 | 点「阅读记录」打开该书阅读记录 | — | readRecord |
BOOKSHELF.md:282:| 菜单·禁用阅读记录 | `BookInfoContract.kt:376-396` | — | 已接 | `model/Book.ets` 无 `disableReadRecord` 字段；`data/RdbSchema.ets:253`、`data/BookRepository.ets:190` 有列 | 禁用后读该书不再计入阅读记录 | 见 [已知问题](../../../../KNOWN-ISSUES.md#本地书籍行登记bookshelfmd-的-localbook-未接行) KI-LB3 | localBook / readRecord |
BOOKSHELF.md:308:| 动作卡·阅读记录入口 | `BookInfoScreen.kt:1390-1485` | `pages/BookInfoPage.ets:254` | 已接 | 本地入口在，但点开跳**全局**阅读记录页 | 点后打开阅读记录 | 面板本身见下一行 | readRecord |
BOOKSHELF.md:309:| 详情页内嵌本书阅读记录面板 | `BookInfoReadRecordSheet.kt:41-116` | — | 已接 | 上游是本书专属的 `GlassCard` 总时长 + 按天分组时间线面板；本地直接跳全局页，看不到本书聚合 | 点阅读记录弹出面板，顶部显示本书总时长，下面按天列出会话 | 本地 `Index.ets:3709`、`:3755` 走 `ProfileRoute.READ_RECORDS` | readRecord |
BOOKSHELF.md:364:| 阅读记录开关 | `ReadRecordScreen.kt:703` | `pages/ProfileSubPages.ets:3450`（`toggleRecordEnabled`）+ `:3850`-`:3855`（动作单开关项） | 已接 | — | 关掉后读书不再产生记录 | — | 不备份 |
BOOKSHELF.md:365:| 阅读记录三视图切换 | `ReadRecordScreen.kt:939` | `pages/ProfileSubPages.ets:3078`（`cycleDisplayMode`）+ `:3543`-`:3544`（图标按钮） | 已接 | 本地 `cycleDisplayMode()` 轮换 0 汇总/1 时间线/2 最后阅读 | 点视图图标在三种视图间轮换 | 上游为图标按钮组 | — |
BOOKSHELF.md:366:| 阅读记录搜索 | `ReadRecordScreen.kt` | `pages/ProfileSubPages.ets:3082`（`getVisibleRecords`）+ `:3560`-`:3570`（`showSearch` 搜索框） | 已接 | 本地按书名与作者过滤 | 输入书名后列表只剩该书记录 | — | — |
BOOKSHELF.md:376:| 清空阅读记录 | `ReadRecordScreen.kt:703` | `pages/ProfileSubPages.ets:3484`（`requestClearAll`）/`:3496`（`confirmClearAll`）+ `:3861`（菜单项） | 已接 | — | 点清空并确认后记录数归零 | — | readRecord |
BOOKSHELF.md:386:| 阅读记录总览页 | `ReadRecordOverviewScreen.kt`（547 行） | `pages/ReadRecordOverviewPage.ets:335`（519 行）；`pages/Index.ets:20`（import）、`:7673`（挂载）；入口 `pages/ProfileSubPages.ets:3869`-`:3870` | 已接 | 周期选择日/周/月/年/总 + 日期导航 | 打开总览页看到跨书统计与趋势 | 下列五条是总览页内的分区 | readRecord |
BOOKSHELF.md:394:|  章节索引格式化  |  `ReadRecordScreen.kt` `chapter_index_format`  |  `pages/BookInfoPage.ets:493`-`:494`（详情页阅读记录面板）；字段 `model/ReadRecord.ets:89`，生成处 `pages/Index.ets:744`  | 已接 |  书籍详情页的阅读记录面板有「第 N 章」（`chapterLabel`），阅读记录列表三视图没有（`ReadTimeRecord` 无章名字段） ；**实现（r341，11a）**：`model/ReadRecord.ets` 的 `ReadTimeRecord` 补 `chapterIndex?`，「`data/ReadRecordRepository.ets`」的 `toTimelineRecords` 透传会话章号，`pages/ProfileSubPages.ets` 的 `getRecordsForDate` 恢复会话与重组行时都带上章号；新增 `chapterLabelOf` 统一按 `chapterIndex + 1` 显示「第 N 章」（0 按未知留空，不显示「第 1 章」），时间线视图在作者下方加一行 11fp，最后阅读视图拼在时间之后（无章号不留分隔符）。固定用「第 N 章」不查章节标题；按日汇总视图不显示章名（`ReadRecordDetail.readWords` 是章号按天累加，不是章号本身，要改汇总写入口径，不在本行范围） | 时间线视图每条记录在作者下方显示「第 7 章」「第 1154 章」；最后阅读视图显示「最后阅读 昨天 15:07 · 第 7 章」，无章号的记录不带多余分隔符；切到汇总视图（按日）不显示章名；`chapterIndex` 为 0 的记录不显示「第 1 章」 |  —|  —  |
BOOKSHELF.md:551:（命中行含「保留分组与阅读记录」，整行为超长行，本次材料以节略摘录；完整原文见 grep -rn 完整 stdout 或重跑命令。）
BOOKSHELF.md:671:| 11 阅读记录与备份开关 | 5 | `:394` `:504` `:505` `:510` `:511` | 章名字段直接补；进度同步与自动检查需后台任务；旧版数据要旧格式 JSON 解析器。**实现（r341，11a）**：`ReadTimeRecord` 补 `chapterIndex`，`toTimelineRecords` 与 `getRecordsForDate` 透传，时间线与最后阅读两视图显示「第 N 章」；按日汇总不做（`readWords` 是章号累加，非章号本身）。**实现（r341，11b）**：本批实际交付 5 行（11a 的 `:394` + 11b 的 `:504` `:505` `:510` `:511`）。`:504` 补消费面（阅读收尾上传 bookProgress、开书前比对远端并弹跳转框、启动查一次远端新备份、同步模式补第三档）；`:505` 用应用内 `files/backups` 作固定目录（系统目录 picker 无法确认目录、`READ_WRITE_DOWNLOAD_DIRECTORY` 本机不可授予）；`:510` 照上游改用固定文件名 `backup.zip` 覆盖并在备份后清理；`:511` 新建 `data/OldBookShelfImporter.ets` 只迁移 myBookShelf.json。上机验收：进度上传与跳转（远端 bookProgress JSON + 弹框截图 + 数据库进度写回）、只留最新（远端两旧包被删而 keepme.txt 保留）、导入旧版（217→219 本并提示跳过 1 条）、固定目录备份不再弹框且只剩一份 backup.zip 全部实测通过 |
BOOKSHELF.md:717:| `data/local/preferences/LocalPreferences.kt` | `:54` `ENABLE_READ_RECORD` | C 块阅读记录开关 |
BOOKSHELF.md:723:| `ui/book/readRecord/ReadRecordOverviewViewModel.kt` | 109 行总览页状态 | C 块「阅读记录总览页」 |
BOOKSHELF.md:730:| `ui/main/MainNavKey.kt` | `:139` `MainRouteReadRecord`、`:142` `MainRouteReadRecordOverview`、`:145` `MainRouteCache`、`:148` `MainRouteBookCacheManage` | C 块阅读记录入口、D1/D3 入口 |
BOOKSHELF.md:736:| `ui/main/my/MyScreen.kt` | `:217` 阅读记录入口、`:221-226` 缓存管理入口 | D4「从『我的』进缓存管理页」、C 块阅读记录入口 |
BOOKSHELF.md:738:| `ui/main/home/HomeScreen.kt` | `:153-154` 首页阅读记录入口 | C 块阅读记录入口 |
BOOKSHELF.md:746:**排除理由**：这些文件的 `BookGroup` / `ReadRecord` 命中全部出现在函数签名、import 或依赖注入点，没有自己的界面。它们的行为在对应界面块里有行（换源在 B 块菜单动作、分组变更在 A3、阅读记录写入在 C）。
BOOKSHELF.md:765:**排除理由**：前 8 个是 RSS 的排序与阅读记录，与本地书架无关（`readRecord` 关键词把 RSS 的 `rssReadRecords` 表一起捞进来了）；`AddToBookshelfDialog` 是「粘贴网址加书架」的独立弹窗，本地无对应，但它属于 `bookSource` / 导入流程，不在本表四类里；`MangaReaderDataRepository` 属漫画。
TXT-READER.md:22:- [BOOKSHELF.md](../../../BOOKSHELF.md) C 块 35 行 —— 阅读记录页、进度写入、统计。本表 C 块只盘**阅读页内的**页码/进度条/章内位置。
TXT-READER.md:294:| **点标题胶囊进书籍详情，长按进编辑** | `ui/book/read/ReadBookMenuBarTitle.kt:492-600` | `entry/src/main/ets/pages/ReaderPage.ets:2546-2549`（胶囊）、`:5143-5145`（行内书名）、`:5157-5159`（独占一行书名）；回调 `onOpenBookInfo` → `Index.ets:6769` → `openBookInfo` | 已接 | 一致：三种标题形态（胶囊/行内/独占一行）点一下都进书籍详情页，长按同样进（本地没有上游「阅读信息 Sheet」这个中间态，两种手势都落到整页 `AppRoute.BOOK_INFO`）。 | 点顶栏书名，应跳到书籍详情页（有「查看目录/阅读记录/书籍信息」） | 设备已验证：点胶囊中心 `(468,251)` 打开 np-test 详情页 | `readConfig` |
TXT-READER.md:797:| `ReadRecordAliasDelegate.kt` | 104 | **已排除：阅读记录别名，界面在别处**。归 [BOOKSHELF.md](../../../BOOKSHELF.md) C 块「别名归属」行。 |
TXT-READER.md:942:| `ReadBook.kt` | 2141 | 映射 A1「改编码后清正文缓存」、D6「按章内位置定位」。其中 `AUTO_SAVE_INTERVAL = 120000`（`:223`）、`MIN_READ_DURATION = 10000`（`:225`）、`PROGRESS_SAVE_DEBOUNCE_MS = 300`（`:1852`）三个硬编码常量属阅读记录写入，已由 [BOOKSHELF.md](../../../BOOKSHELF.md) C 块覆盖，本表不重复。 |
TXT-READER.md:959:| 范围外（AI / 朗读 / 背景音 / 下载 / 换源 / 翻译 / 漫画 / EPUB 之外的格式 / 备份写读 / 阅读记录别名 / 进度同步） | 39 | 见下表 |
ZIP-COVER.md:297:| `data/repository/BookRepository.kt` | `:38 suspend fun getBookCoverByNameAndAuthor(bookName, bookAuthor): String?` | 按「书名 + 作者」在书库里查出该书已存的封面（`bookDao.getBook(...)?.getDisplayCover()`）。这是**阅读记录页要显示书封**时的查询，读的是书自己的字段，不读 `CoverSettings` |
ZIP-COVER.md:308:| `ui/book/readRecord/ReadRecordOverviewViewModel.kt` | `:100 suspend fun getBookCover(name, author) = bookRepository.getBookCoverByNameAndAuthor(name, author)` | 阅读记录页查书封（同 `BookRepository.kt:38` 那条），不读设置 |

**本项命令与原始输出摘录**：grep -rn '阅读记录' legado-with-md3-harmonyos/docs/parity/ → 上方各命中行原文（含 551、671 两条超长行的节略说明）。

### 4.2 STATUS.md 里 readRecord 类别行（特别指定）
命令：grep -ni 'readRecord' legado-with-md3-harmonyos/docs/parity/STATUS.md
命中行原文（7 条）：
13:> 3. **三张表各补「覆盖证明」节**，逐个分配上游接触面文件，未分配为 0：`bookmark` 63/63、`readConfig` 76/76、`localBook` 27/27、`bookGroup` 40/40、`readRecord` 63/63、`bookshelfLayout` 10/10。（r294 补上类别键名字面量后复算：`bookmark` 64/64、`readConfig` 78/78、`localBook` 28/28、`bookGroup` 41/41、`readRecord` 64/64、`bookshelfLayout` 10/10，仍全部为 0 未分配。……r327 换掉 `bookshelfLayout` 的旧三关键词：旧词 `bookshelfLayout|BookshelfLayout|"bookshelfLayout"` 命中 10 个，但漏掉 `ui/main/bookshelf/BookItem.kt`（1090 行，卡片主渲染器）、`BookshelfViewModel.kt`（1436 行）、`BookshelfUiState.kt`（186 行）；换成 38 项字段前缀名后接触面 10 → 24，复算 `bookshelfLayout` **24/24**，见 [书架布局总账](../../../ZIP-BOOKSHELF-LAYOUT.md)。**）
68:| `readRecord` | `readRecord.json`、`readRecordDetail.json`、`readRecordSession.json` | ✓ | ✓ | 等价（类别级） | [书籍总账](../../../BOOKSHELF.md) **28 行**（`ZIP 类别` 列精确等于 `readRecord` 的 28 行，实跑：**27 已接 / 1 不适用**；不适用为 C 块 `:391` 总览·日历日详情（上游 `CalendarDayCell` 无点击））。读写链路：恢复 `entry/src/main/ets/data/BackupRepository.ets:1710`/`:1711`/`:1718`/`:1720` 具名解析三份 JSON，末尾 `:1748`-`:1749` 交 `ReadRecordRepository.restoreFromBackup`（定义 `data/ReadRecordRepository.ets:1069`，事务内合并）；写出 `:955`/`:957`/`:968`
116:| `:1710`/`:1711`/`:1718`/`:1720` | `readRecord.json`、`readRecordDetail.json`、`readRecordSession.json` | 三份先收进 pending，末尾 `:1748`-`:1749` 交 `ReadRecordRepository.restoreFromBackup` 事务内合并 |
119:其余条目走主循环末尾 `:1743`-`:1744` 的兜底 `fileIo.copyFile` + `preservedEntryCount += 1`，只进保留目录，不落原生仓储。因此 `readRecord` 原判 `✗`，不是「没查」，而是「当时查过、确认未接」；2026-11-09 恢复侧补齐具名分支（`:1710`/`:1711`/`:1718`/`:1720` 收三份 JSON，`:1748`-`:1749` 交 `ReadRecordRepository.restoreFromBackup` 事务内合并），读写两列随之改判 `✓`；`searchHistory` 批 4 复核后改判 `—`（上游 `searchHistory.json` 装的是本地没有的 `SearchKeyword` 全局关键词池，本地 `search_content_history` 对应的 `SearchContentHistory` 上游本就不备份，见下方「批 4」节），已不属于「确认未接」一组；`keyboardAssists` 批 3 复核为 `—`（上游仅存储无界面）。`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightTagRule`、`tagGroupRule` 原也在此清单里，批 3 已为它们补出 5 张新表、5 套仓储／导入器与恢复侧具名分支并接通写出侧，读写两列改判 `✓`（见下方「批 3」节），不再走兜底。（`coverConfig` 原先也在这条清单里，r334 实现段已把 14 个封面键双向接通、66 行里 57 行已接，因此它现在是「部分接入」，不再属于「确认未接」一组。）。
185:- **覆盖证明（完成态第 5 条未达成，如实登记）**：`scripts/upstream-surface.sh --coverage <类别> <表格路径> [上游仓库根目录]` 的第三参数在本机**必须**显式传 `N:/HarmonyProjects/legado-with-MD3`（脚本 `SRC_DIR="$REPO_ROOT/app/src/main/java"`，默认值 `.` 会报 `错误：找不到上游源码目录 ./app/src/main/java`）；任务 4.2 示例命令没带这个参数，本机直接跑会失败。判据是「上游每个 `.kt` 基名是否 `grep -qF` 出现在表格文件里」；[盘点规约](../../../../PARITY-RULES.md) 第二节明确逐文件映射的载体是七张明细表，`STATUS.md` 只是 28 行总账表。本批跑了 22 类 × 8 张表 = 176 组矩阵（`N:/HarmonyProjects/tmp/b4_matrix.txt`）：以 `STATUS.md` 作载体 **22 类全部未分配**（去重 495 个上游 `.kt` 基名，逐类清单见 `N:/HarmonyProjects/tmp/b4_unassigned.txt`）；以七张明细表作载体 176 组里 **14 组「未分配 0」通过**（`themeConfig` / `themeMode` / `showRss` → `ZIP-THEME.md`，`bookshelfLayout` → `ZIP-BOOKSHELF-LAYOUT.md`，`mangaConfig` → `READER-CONFIG.md` 与 `TXT-READER.md`，`keyboardAssists` / `localBook` / `bookGroup` / `readRecord` → `BOOKSHELF.md`，`bookmark` → `ZIP-BOOKMARK.md`，`readConfig` → `READER-CONFIG.md` 与 `TXT-READER.md`，`coverConfig` → `ZIP-COVER.md`），其余 10 类最小未分配数不为 0（`threadCount` 11、G2 五类 3–15、`searchHistory` 7、`replaceRule` 27、`txtTocRule` 14、`highlightRule` 9）。按本批用户选择「如实收口，不凑数」：**不改总账表塞 495 个基名、不为凑 0 批量编「已排除」理由**；逐文件收口要核实数百个上游 `.kt` 的本地归属，属明细表盘点工作、另开一轮。完成态第 5 条据此登记为未达成，卡点写进证据包第七节。
243:- `等价（类别级）` 6 类：`bookmark`、`bookGroup`、`replaceRule`、`readRecord`、`txtTocRule`、`highlightRule` —— 都有独立 JSON 文件 + 恢复侧具名分支，`isIgnored` 反查 `categoryOptions.files` 生效。
261:| [书籍总账](../../../BOOKSHELF.md) | A1 / A2 / A3 / B / C / D | `localBook`、`bookshelfLayout`、`bookGroup`、`bookSource`、`readRecord`、`readConfig`、`threadCount`、`highlightTagRule`、`tagGroupRule` |
其中 docs/parity/STATUS.md:68 为 readRecord 类别总账行（原文见上 68 行）。

**本项命令与原始输出摘录**：grep -ni 'readRecord' legado-with-md3-harmonyos/docs/parity/STATUS.md → 上方 7 条原文（13/68/116/119/185/243/261）。

### 4.3 docs/parity/KEYWORDS.md 中 readRecord|ReadRecord
命令：grep -nE 'readRecord|ReadRecord' legado-with-md3-harmonyos/docs/parity/KEYWORDS.md
命中行原文（3 条）：
43:| `readRecord` | `ReadRecord\|ReadRecordDao\|"readRecord"` | 64 | `data/entities/readRecord/` |
174:| `localBook` | 27 | 28 | `readRecord` | 63 | 64 |
188:补完后六类覆盖证明的实际变化：`bookmark` 63→64、`bookGroup` 40→41、`localBook` 27→28、`readRecord` 63→64 全部仍通过（新纳入的 `Backup.kt` / `BackupConfig.kt` 已在表格里被其他行提到）；`readConfig` 76→78 暴露 1 个未分配（`ui/config/ConfigTag.kt`，其 `READ_CONFIG = "readConfig"` 只是页面路由标签，不是备份逻辑，已写进该表的「已排除」节）；`bookshelfLayout` 10→10 不变。

**本项命令与原始输出摘录**：grep -nE 'readRecord|ReadRecord' legado-with-md3-harmonyos/docs/parity/KEYWORDS.md → 上方 3 条原文（43/174/188）。

## 5. docs/*.md 中「阅读记录」命中文件名与行号
命令：grep -rln '阅读记录' legado-with-md3-harmonyos/docs/*.md
输出原文（命中文件名；-l 只列文件名，行号由第 3、4 节给出）：
legado-with-md3-harmonyos/docs/ARCHITECTURE.md
legado-with-md3-harmonyos/docs/BACKUP-RESTORE.md
legado-with-md3-harmonyos/docs/CODE-CONVENTIONS.md
legado-with-md3-harmonyos/docs/FEATURES.md
legado-with-md3-harmonyos/docs/KNOWN-ISSUES.md
legado-with-md3-harmonyos/docs/MODULE-STATUS.md
legado-with-md3-harmonyos/docs/MODULES.md
legado-with-md3-harmonyos/docs/PROGRESS.md
legado-with-md3-harmonyos/docs/PROJECT.md
legado-with-md3-harmonyos/docs/READER.md
legado-with-md3-harmonyos/docs/VALIDATION.md
共 11 个文件。FEATURES.md 见第 0、1、2 节（215-276 行）；KNOWN-ISSUES.md 见第 3 节（122/137/159/179/182/220 行）；其余 9 个文件的逐行行号见第 6.5 条。

**本项命令与原始输出摘录**：grep -rln '阅读记录' legado-with-md3-harmonyos/docs/*.md → 上方 11 行原文。

## 6. 未查到清单（非空）

6.1 上游 .kt 文件的「文件:行」断言
- 问题：核实 docs/FEATURES.md:253 的上游路径断言（ui/widget/components/privacy/PrivateListMasking.kt:61/:69/:87/:90-:93；ReadRecordScreen.kt:1172-:1173/:1292-:1293/:1431-:1432；ReadRecordOverviewScreen.kt:350-:352）在上游仓库 N:\HarmonyProjects\legado-with-MD3 中的真实行内容。
- 查了什么命令：本子任务取证范围限定为本地仓库 N:\HarmonyProjects\legado-with-md3-harmonyos；上游仓库 N:\HarmonyProjects\legado-with-MD3 不在被授权读取范围内；本地仓库内执行 find legado-with-md3-harmonyos -type f \( -name 'PrivateListMasking.kt' -o -name 'ReadRecordScreen.kt' -o -name 'ReadRecordOverviewScreen.kt' -o -name 'BookInfoReadRecordSheet.kt' \)。
- 输出是什么：本地仓库内 find 输出为空；上游仓库未执行读取命令（授权范围外）。
- 为什么没结论：本地仓库内这些 .kt 文件不存在（已核验）；上游仓库对应文件行内容因授权范围限制未取到原文，这些「文件:行」断言的逐行核实无结论。

6.2 「阅读记录已清空」提示文案的行号
- 问题：核实 docs/FEATURES.md:229 的 :3502 是否为「阅读记录已清空」提示行。
- 查了什么命令：sed -n '3502p' entry/src/main/ets/pages/ProfileSubPages.ets；本轮未执行 grep -rn '阅读记录已清空' 全仓定位。
- 输出是什么：3502: （空行）。
- 为什么没结论：断言行 3502 是空行，与提示文案对不上（偏移）；该文案真实行号因未执行对应 grep 命令，本材料中没有原文行号。

6.3 第四章各断言「真实目标行」完整枚举
- 问题：对第四章每一处「文件:行」断言都给出「真实目标行号」。
- 查了什么命令：对部分断言执行了 grep -n（cycleDisplayMode、struct ReadRecordsPage、scanIssues、repair、splitByDate、boundsOnDate、saveSession、commit、struct BookmarkEntryCard、checkReadRecordAlias、askReadRecordAlias、openBook、READ_RECORDS、阅读总成就、显示阅读热力图、查看全部、合并、第 N 章、isPrivate 等），见第 1 节摘录。
- 输出是什么：已取到部分真实行号（详见第 1 节各条）。
- 为什么没结论：未对第四章每条断言逐一跑「按断言描述关键词的全仓 grep」，部分断言仅能给出「断言行实际内容 + 部分补证行号」，不能给出每条断言的唯一真实目标行号。

6.4 docs/parity/BOOKSHELF.md:551 与 :671 超长行完整原文
- 问题：第 4.1 节引用这两行时以省略号标注了中间原文。
- 查了什么命令：grep -rn '阅读记录' docs/parity/ 的完整 stdout 已在本任务执行记录中，证据文件正文中对 551 做了节略。
- 输出是什么：第 4.1 节中 551 行显示为节略形式（671 行已整行抄录）。
- 为什么没结论：为控制篇幅做了节略；551 行完整逐字原文需回看 grep -rn 完整 stdout 或重跑该命令。

6.5 docs/*.md 其余 9 个文件「阅读记录」逐行行号
- 问题：第 5 节 grep -rln 只返回文件名，未给出 ARCHITECTURE.md、BACKUP-RESTORE.md、CODE-CONVENTIONS.md、MODULE-STATUS.md、MODULES.md、PROGRESS.md、PROJECT.md、READER.md、VALIDATION.md 这 9 个文件内「阅读记录」的具体行号。
- 查了什么命令：grep -rln '阅读记录' legado-with-md3-harmonyos/docs/*.md（-l 只列文件名）；本轮未对这 9 个文件执行 grep -n '阅读记录' <file>。
- 输出是什么：仅得到 11 个命中文件名（第 5 节原文）。
- 为什么没结论：所用命令是列文件名模式，未取到逐行行号；需对每个文件跑 grep -n '阅读记录' <file> 才能给出行号原文。

## 7. 每条命令与原始输出摘录（汇总索引）
- grep -n '^## 四、' → 215:## 四、阅读记录；grep -n '^## 五、' → 277:## 五、外观；sed -n '215,276p' docs/FEATURES.md → 第四章全文。
- find legado-with-md3-harmonyos -type f -name '<各文件名>' → 真实路径（第 1 节）。
- awk 'BEGIN{...}{print NR": "$0}' entry/src/main/ets/pages/ProfileSubPages.ets 等 → 各断言行原文（第 1、2 节）。
- sed -n '72,82p' entry/src/main/ets/model/ReadRecord.ets → 第 2.a 节原文。
- awk 'NR>=277&&NR<=298{print NR": "$0}' entry/src/main/ets/data/ReadRecordRepository.ets → 第 2.b 节原文。
- awk 'NR>=3576&&NR<=3604{print NR": "$0}'、awk 'NR>=3780&&NR<=3800{print NR": "$0}' entry/src/main/ets/pages/ProfileSubPages.ets → 第 2.c 节原文。
- grep -rn 'chapterIndex: 0' entry/src/main/ets/ → 12 条原文（第 2.c 节）。
- grep -n '阅读记录' docs/KNOWN-ISSUES.md → 6 条原文（第 3 节）；grep -n 'KI-REL1\|KI-REL5' docs/KNOWN-ISSUES.md → 3 条原文。
- grep -rn '阅读记录' docs/parity/ → 25 条原文（第 4.1 节）。
- grep -ni 'readRecord' docs/parity/STATUS.md → 7 条原文（第 4.2 节）。
- grep -nE 'readRecord|ReadRecord' docs/parity/KEYWORDS.md → 3 条原文（第 4.3 节）。
- grep -rln '阅读记录' docs/*.md → 11 个文件名（第 5 节）。
- find legado-with-md3-harmonyos -type f \( -name 'PrivateListMasking.kt' -o -name 'ReadRecordScreen.kt' -o -name 'ReadRecordOverviewScreen.kt' -o -name 'BookInfoReadRecordSheet.kt' \) → 无输出（第 6.1 节）。
- grep -rn 'isPrivate' entry/src/main/ets/ | wc -l → 72（第 1.5 节）。
- wc -l entry/src/main/ets/components/ReadRecordHeatmap.ets entry/src/main/ets/pages/ReadRecordOverviewPage.ets → 210 / 521（第 1.4 节）。
---

## 汇总表

| 项 | 拿到了什么 | 关键数字 | 最需要判断方注意的一处事实 |
| --- | --- | --- | --- |
| 第0步 | 两仓库基线 git 输出、关键词 grep、上游四口径接触面复算 | A 68 文件 34464 行；B 7 文件 3009 行；C 3 文件 504 行；D 9 个 .kt | docs/parity/KEYWORDS.md:43 有 readRecord 条目（计数 64） |
| 第1项 | 三实体字段/注解/主键原文、AppDatabase 版本、schemas CREATE TABLE、派生函数体、本地 RdbSchema 与 interface 对照 | 上游 version=133（AppDatabase.kt:139）；schemas/133.json 三表 CREATE TABLE 在 :1538/:1606/:1810；本地 version=9（RdbSchema.ets:17） | 三表列名/类型/默认值/主键逐字段一致；本地 session interface 用 chapterIndex 命名，建表列仍为 words（RdbSchema.ets:352） |
| 第2项 | 三常量定义与全部使用点、ReadBook 八函数体、合并判据、本地三常量与六方法体、onReadSessionPulse 链 | AUTO_SAVE_INTERVAL=120000（ReadBook.kt:223）；MIN_READ_DURATION=10000（:225）；GAP=1200000（ReadRecordSession.kt:7）；本地 setInterval 30000（ReaderPage.ets:1017） | 本地 autoSaveIntervalMs 定义在 ReadRecordRepository.ets:95，使用点仅见 Index.ets:1024 的间隔引用 |
| 第3项 | saveReadSession 完整函数体与逐门证据、按天切分、累加规则、身份规范化、本地 saveSession 逐门对照 | saveReadSession 在 ReadRecordRepository.kt:359-418，含 4 处 return；本地 saveSession 在 ReadRecordRepository.ets:573-607 | 上游 updateReadRecordDetail 的 firstReadTime 用 minPositive（:473），汇总 readTime 用 +=（:435） |
| 第4项 | DisplayMode 枚举、renderListByMode、mergeKey/三个 selectionKey、deleteSelected、三 Composable、本地 ReadRecordsPage 对照 | DisplayMode Vm.kt:57-61；三 Composable Screen.kt:1143-1251/1254-1405/1408-1501；本地 selectionKey 用 \u0000 分隔 | 本地 ReadRecordsPage struct 范围 3438-4331，三处 LongPressGesture 在 :4070/:4101/:4129（500ms） |
| 第5项 | 三删除函数、rebuildDetailsAfterSessionMutation、手动合并三函数、scan/repair 三函数与报告字段、本地七方法与界面入口 | rebuildDetailsAfterSessionMutation 在 ReadRecordRepository.kt:603-635；rebuildMergedDetails 在 :748-789；scanReadRecordIssues 在 :930 | 本地零命中 rebuildDetailsAndSummaries 上游函数名（grep 退出码 1，见第1项与第5项摘录） |
| 第6项 | 章名反查链三函数体、getDisplayCover、章节 SQL、回落文案、null 行为、本地 chapterLabelOf 与方法检索 | strings chapter_index_format：values:2869 / values-zh-rCN:2865；ReadRecordScreen.kt:1267 传 session.words | 本地 BookRepository.ets 中 getBookByNameAndAuthor 与 getChapterTitle 两个 grep 均零命中 |
| 第7项 | PrivateListMasking.kt 全文、PrivateBookFacts、factsOfByName、全部消费点、locked 分支、本地隐私方法与消费检索 | PrivateListMasking.kt:1-96；PrivateRecordKey :61；rememberPrivateLockedRecords :69；本地 isPrivateBook :525-534 | ReadRecordsPage struct（ProfileSubPages.ets:3438-4331）内 Private/isPrivate/脱敏/locked 四组 grep 全零命中 |
| 第8项 | 四偏好键定义与读写点、ViewModel 初始化/写回/崩溃兜底、备份检索、本地 displayMode 对照 | 四键 LocalPreferences.kt:54/57/58/59；兜底 runCatching valueOf getOrDefault(AGGREGATE) 在 Vm.kt:73-79；写回 :222-227 | 上游存枚举名字符串（mode.name）；本地 displayMode 为 @State number=0（ProfileSubPages.ets:3459），无写回 |
| 第9项 | 备份写出/恢复段原文、reconcile 函数体、三 restore 函数、deviceId 口径、fileToListT、本地对照 | Backup.kt:77-79/:175-179；Restore.kt:283-299/:426/:446/:469；reconcile :961-994；getCurrentDeviceId():39 返回空串 | 上游 getCurrentDeviceId()（ReadRecordRepository.kt:39）返回空串；本地 deviceId 空串命中 ReadRecordRepository.ets:368/:548/:1268 |
| 第10项 | 14 个本地文件行数/结构清单、三表建表与版本、清理/迁移 grep、总览页结构、热力图全文、Home/BookInfo 用法 | ReadRecordHeatmap.ets 210 行；ReadRecordOverviewPage.ets 521 行；ProfileSubPages.ets 5105 行；RdbSchema.version=9 | RdbSchema.ets ensure()（:588-633）的 ALTER 仅涉及 books.format/highlightRules/httpTTS，三表无 ALTER 分支 |
| 第11项 | 三表字段级横向对照、名字与语义不一致字段、deviceId 逐表口径、时区算法并排、本地独有方法清单、六组同名方法行为清单 | 见第11项各对照表 | 详见第11项原文（逐条事实，不作评价） |
| 第12项 | docs/FEATURES.md 第四章逐条核实、三条特别核实、KNOWN-ISSUES/parity/docs 命中、未查到清单 | 第四章 215-276 行；KNOWN-ISSUES.md 6 命中；docs/parity 25 命中；docs/*.md 11 文件 | ReadRecord.ets:81 现有 chapterIndex?: number；toTimelineRecords 在 ReadRecordRepository.ets:294 透传 chapterIndex |

全文 文件:行 锚点数：760（自查命令见文件头）

