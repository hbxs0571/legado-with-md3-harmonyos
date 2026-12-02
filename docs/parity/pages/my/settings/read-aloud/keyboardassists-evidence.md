# keyboardAssists（键盘辅助）取证材料清单

## 口径

- 上游根：`N:\HarmonyProjects\legado-with-MD3`，在 MSYS/bash 里写作 `/n/HarmonyProjects/legado-with-MD3`；源码前缀 `app/src/main/java/io/legado/app/`。
- 本地根：`N:\HarmonyProjects\legado-with-md3-harmonyos`，在 MSYS/bash 里写作 `/n/HarmonyProjects/legado-with-md3-harmonyos`；源码前缀 `entry/src/main/ets/`。
- `/n/HarmonyProjects/...` 与 `N:\HarmonyProjects\...` 是同一处；本机控制台为 GBK，带中文的 python 输出写成文件再 `cat` 读。
- 行号一律 1 起、含空行，取自 `nl -ba` 或 `grep -n`；本报告里每条原文都带 `文件:行`。
- Windows 文件系统大小写不敏感；`grep` 默认区分大小写，凡写 `-i` 的命令在对应小节注明。
- markdown 表格单元格里出现的 `\|` 有两种：对原文单个 `|` 的表格转义，或文档原文自带的 `\|`（如 `docs/parity/KEYWORDS.md:48`）；逐字原文以同一小节内 `grep -n` / 代码块贴出的输出为准。
- 命令用 `ops_bash`（MSYS_NT-10.0-26200，bash 3.6/5.x，`uname` = `MSYS_NT-10.0-26200 ... Msys`）执行；`scripts/upstream-surface.sh` 在本地仓库根执行。
- 本报告只列材料：文件路径、行数、`grep` 命令与命中结果、函数签名、字段名与类型、默认值、注释原文、建表语句原文、样本文件里的值。两边不一致处把两边原文并列。

---

## 第 0 步：开工基线

四条基线命令（`cd ... && git log --oneline -1`、`git status --short` 各两次）的原始输出：

上游（`cd /n/HarmonyProjects/legado-with-MD3`）：

```
bba5c64 fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
```
`git status --short` 输出为空（无行）。

本地（`cd /n/HarmonyProjects/legado-with-md3-harmonyos`）：

```
08e976c feat(cover): 四开关/默认封面渲染/14键备份读写（r334 批4）
```
`git status --short` 输出：

```
 M docs/parity/ZIP-COVER.md
?? tmp3/
```

commit 全文（补取命令：`git rev-parse HEAD` 与 `git log -1 --format='%H%n%an <%ae>%n%aI%n%s%n%b'`）：

上游：

```
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9
ExGen <46702035+2408893730@users.noreply.github.com>
2026-10-26T03:27:51+08:00
fix(cast): 胶囊只剩两个（英文撇号钉死引号栈）+ 分配窗口加复制按钮 (#2479)
* feat(cast): AI 分配窗口「发给 AI 的内容」加复制按钮，分配错了直接拿去改提示词

* fix(cast): AiCastSection 只有标题时才渲染 trailing，导致「复制」按钮被丢掉

* fix(cast): 台词里的英文撇号不再把整章胶囊钉死，嵌套引号也不再发胶囊

章级共享的引号栈只会「栈顶期望的闭号到了」才出栈。台词里混进英文缩写
（It's 那一类）时，撇号按引号对表算开引号、压出一个只能由撇号关闭的层，
而这句话的闭引号弹不掉它：栈从此永久满着，本章之后每个开引号都进不了锚点。
实测一章 214 段、78 对引号，只有 2 个锚点、0 段台词收口。

- 闭符号兜底：`” ’ 」 』` 这类只作闭号的字符，一路弹到真正等它的那层。
- 锚点判据收窄为「栈空时才算」：一个人一句话里的嵌套引号（我是「处刑人」
  那一类）说的还是同一个人，不发胶囊也不占序号；入栈照做，否则嵌套那句的
  闭号会去关外层那句。
- 认领台词范围的镜像栈（CastSpeechOverlay.spansOf）同步这两条，只改 tracker
  会让范围退到章末兜底。
```

本地：

```
08e976c1035e0974bb3aeddcc7308fae197f916a
08e976c1035e0974bb3aeddcc7308fae197f916a
hbxs0571 <85401292+hbxs0571@users.noreply.github.com>
2026-11-05T17:17:38+08:00
feat(cover): 四开关/默认封面渲染/14键备份读写（r334 批4）

```

与提示词前提的差别（只记事实）：提示词写「本地工作区预期只有 `?? tmp3/`」；实测 `git status --short` 有两行，多一行 ` M docs/parity/ZIP-COVER.md`。`tmp3/` 未读写、未改动，两条 status 行都未做任何 `git add` / `commit` / `push`。

---

## 第 1 步：关键词命中复算

工作目录均为 `/n/HarmonyProjects/legado-with-MD3`（除第 3 项脚本在本地仓库跑）。

### 1.1 逐词命中数（都只统计 `.kt`，范围是仓库根 `.`）

命令：

```bash
cd /n/HarmonyProjects/legado-with-MD3
for w in 'KeyboardAssist' 'keyboardAssists'; do
  printf '%-18s %s\n' "$w" "$(grep -rl --include=*.kt -E "$w" . 2>/dev/null | wc -l)"
done
```

输出：

```
KeyboardAssist     7
keyboardAssists    9
```

与提示词「已知」的差别（只记事实）：已知写 `KeyboardAssist` 7、`keyboardAssists` 8；实测 `keyboardAssists` 为 9。差在范围：逐词命令扫的是仓库根 `.` 下全部 `.kt`（含 `app/src/test`）；已知 8 对应 `app/src/main/java` 口径。补取命令与清单：

```bash
grep -rl --include=*.kt -E 'keyboardAssists' . | sort                    # 全仓
grep -rl --include=*.kt -E 'keyboardAssists' app/src/main/java | sort    # 仅 main
comm -13 <(grep -rl --include=*.kt -E 'keyboardAssists' app/src/main/java | sort) <(grep -rl --include=*.kt -E 'keyboardAssists' . | sort)
grep -rn --include=*.kt -E 'keyboardAssists' . | grep -v 'app/src/main/java/'
```

`keyboardAssists` 全仓 `.` 命中清单（9 个，前 8 个以 `app/src/main/java/` 开头，第 9 个以 `app/src/test/` 开头）：

```
./app/src/main/java/io/legado/app/data/AppDatabase.kt
./app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
./app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
./app/src/main/java/io/legado/app/di/appDatabaseModule.kt
./app/src/main/java/io/legado/app/help/DefaultData.kt
./app/src/main/java/io/legado/app/help/storage/Backup.kt
./app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
./app/src/main/java/io/legado/app/help/storage/Restore.kt
./app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt
```

`keyboardAssists` 仅 `app/src/main/java` 命中清单（8 个）：

```
app/src/main/java/io/legado/app/data/AppDatabase.kt
app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
app/src/main/java/io/legado/app/di/appDatabaseModule.kt
app/src/main/java/io/legado/app/help/DefaultData.kt
app/src/main/java/io/legado/app/help/storage/Backup.kt
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/help/storage/Restore.kt
```

多出的那一个文件的命中行（补取命令 `grep -rn --include=*.kt -E 'keyboardAssists' . | grep -v 'app/src/main/java/'`）：

```
./app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt:34:        assertTrue(DefaultData.keyboardAssists.isNotEmpty())
./app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt:42:            .open("defaultData/keyboardAssists.json").bufferedReader().use { it.readText() }
./app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt:43:        for (path in listOf("keyboardAssists.json", "/keyboardAssists.json", "//keyboardAssists.json")) {
```

逐词 main 口径复算（`grep -rl --include=*.kt -E "$w" app/src/main/java | wc -l`）：`KeyboardAssist` main=7 all=7；`keyboardAssists` main=8 all=9。

### 1.2 组合命中数（三个范围）

命令：

```bash
printf 'main(kt)  %s\n' "$(grep -rl --include=*.kt -E 'KeyboardAssist|"keyboardAssists"' app/src/main/java | wc -l)"
printf 'test(kt)  %s\n' "$(grep -rl --include=*.kt -E 'KeyboardAssist|"keyboardAssists"' app/src/test | wc -l)"
printf 'all(files) %s\n' "$(grep -rl -E 'KeyboardAssist|"keyboardAssists"' app/src/main/java | wc -l)"
```

输出：

```
main(kt)  8
test(kt)  0
all(files) 8
```

三个范围各自的命中清单（补取命令 `grep -rl ... | sort`）：

`main(kt)`（8 个）：

```
app/src/main/java/io/legado/app/data/AppDatabase.kt
app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
app/src/main/java/io/legado/app/di/appDatabaseModule.kt
app/src/main/java/io/legado/app/help/DefaultData.kt
app/src/main/java/io/legado/app/help/storage/Backup.kt
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/help/storage/Restore.kt
```

`test(kt)`：空（无行）。

`all(files)`（8 个，与 `main(kt)` 清单逐字相同）：

```
app/src/main/java/io/legado/app/data/AppDatabase.kt
app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
app/src/main/java/io/legado/app/di/appDatabaseModule.kt
app/src/main/java/io/legado/app/help/DefaultData.kt
app/src/main/java/io/legado/app/help/storage/Backup.kt
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/help/storage/Restore.kt
```

### 1.3 `bash scripts/upstream-surface.sh keyboardAssists /n/HarmonyProjects/legado-with-MD3`（在本地仓库根执行）完整输出

```
类别：keyboardAssists
关键词：KeyboardAssist|"keyboardAssists"
上游源码：/n/HarmonyProjects/legado-with-MD3/app/src/main/java

关键词命中文件：8 个（上游 .kt 总数 1771，其中界面白名单 0 个）
按类别键名当文件名去找：1 个文件
差额：7 个文件只能靠内容引用找到

=== 内容引用命中的文件（逐个确认引用方式，填进 docs/parity/STATUS.md 对应明细表）===
io/legado/app/data/AppDatabase.kt
io/legado/app/data/dao/KeyboardAssistsDao.kt
io/legado/app/data/entities/KeyboardAssist.kt
io/legado/app/di/appDatabaseModule.kt
io/legado/app/help/DefaultData.kt
io/legado/app/help/storage/Backup.kt
io/legado/app/help/storage/BackupConfig.kt
io/legado/app/help/storage/Restore.kt

=== 命中行（按文件分组，供定位上游位置 文件:行）===
io/legado/app/data/AppDatabase.kt:42:import io.legado.app.data.dao.KeyboardAssistsDao
io/legado/app/data/AppDatabase.kt:107:import io.legado.app.data.entities.KeyboardAssist
io/legado/app/data/AppDatabase.kt:146:        RuleSub::class, DictRule::class, KeyboardAssist::class, Server::class,
io/legado/app/data/AppDatabase.kt:323:    abstract val keyboardAssistsDao: KeyboardAssistsDao
io/legado/app/data/AppDatabase.kt:470:                                "keyboardAssists",
io/legado/app/data/dao/KeyboardAssistsDao.kt:4:import io.legado.app.data.entities.KeyboardAssist
io/legado/app/data/dao/KeyboardAssistsDao.kt:8:interface KeyboardAssistsDao {
io/legado/app/data/dao/KeyboardAssistsDao.kt:11:    val all: List<KeyboardAssist>
io/legado/app/data/dao/KeyboardAssistsDao.kt:14:    fun getByType(type: Int): List<KeyboardAssist>
io/legado/app/data/dao/KeyboardAssistsDao.kt:17:    val flowAll: Flow<List<KeyboardAssist>>
io/legado/app/data/dao/KeyboardAssistsDao.kt:20:    fun flowByType(type: Int): Flow<List<KeyboardAssist>>
io/legado/app/data/dao/KeyboardAssistsDao.kt:26:    fun insert(vararg keyboardAssist: KeyboardAssist)
io/legado/app/data/dao/KeyboardAssistsDao.kt:29:    fun update(vararg keyboardAssist: KeyboardAssist)
io/legado/app/data/dao/KeyboardAssistsDao.kt:32:    fun delete(vararg keyboardAssist: KeyboardAssist)
io/legado/app/data/entities/KeyboardAssist.kt:10:@Entity(tableName = "keyboardAssists", primaryKeys = ["type", "key"])
io/legado/app/data/entities/KeyboardAssist.kt:11:data class KeyboardAssist(
io/legado/app/di/appDatabaseModule.kt:29:import io.legado.app.data.dao.KeyboardAssistsDao
io/legado/app/di/appDatabaseModule.kt:86:    factory<KeyboardAssistsDao> { get<AppDatabase>().keyboardAssistsDao }
io/legado/app/help/DefaultData.kt:7:import io.legado.app.data.entities.KeyboardAssist
io/legado/app/help/DefaultData.kt:104:    val keyboardAssists: List<KeyboardAssist> by lazy {
io/legado/app/help/DefaultData.kt:109:        GSON.fromJsonArray<KeyboardAssist>(json).getOrThrow()
io/legado/app/help/storage/Backup.kt:195:        if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {
io/legado/app/help/storage/BackupConfig.kt:87:    private const val dbKeyKeyboardAssists = "keyboardAssists"
io/legado/app/help/storage/BackupConfig.kt:99:        dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
io/legado/app/help/storage/Restore.kt:26:import io.legado.app.data.entities.KeyboardAssist
io/legado/app/help/storage/Restore.kt:250:        if (BackupConfig.dbIsNotIgnored("keyboardAssists")) {
io/legado/app/help/storage/Restore.kt:251:            fileToListT<KeyboardAssist>(path, "keyboardAssists.json")?.let {

提示：以上只是盘点起点。逐文件确认引用方式后，把「上游能力 / 上游位置 / 本地位置 / 状态 / 差异 / 验收方式」写进
      docs/parity/ZIP-KEYBOARDASSISTS.md（先读 docs/parity/KEYWORDS.md 与 docs/CODE-CONVENTIONS.md 第四节）。
```

脚本扫描范围的事实（`cat -n scripts/upstream-surface.sh`，本地仓库文件）：

- `scripts/upstream-surface.sh:91`：`  SRC_DIR="$REPO_ROOT/app/src/main/java"`
- `scripts/upstream-surface.sh:149`：`SRC_DIR="$REPO_ROOT/app/src/main/java"`
- `scripts/upstream-surface.sh:174`：`  grep -rlE "$KEYWORD" "$SRC_DIR" --include='*.kt' 2>/dev/null | sed "s|^$SRC_DIR/||"`
- `scripts/upstream-surface.sh:191`：`grep -rnE "$KEYWORD" "$SRC_DIR" --include='*.kt' 2>/dev/null \`

一句事实（口径差别）：脚本只扫 `app/src/main/java` 下的 `.kt`（`scripts/upstream-surface.sh:91`、`:149`、`:174`、`:191`），与 1.1 逐词命令的仓库根 `.` 口径、与 1.2 的 `all(files)` 口径（不限扩展名、`app/src/main/java`）不同；脚本口径与 1.2 的 `main(kt)` 口径同为「`app/src/main/java` 下仅 `.kt`」，二者都得到 8。脚本 `NAME_HITS` 的复算命令 `find app/src/main/java -name '*.kt' -type f -iname "*keyboardAssists*" | wc -l` = 1，命中文件 `app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt`（脚本 `:171` 用类别键名 `keyboardAssists` 作文件名子串）。

完成态要求的「8 vs 1 vs 差额 7」对应脚本输出三行：

```
关键词命中文件：8 个（上游 .kt 总数 1771，其中界面白名单 0 个）
按类别键名当文件名去找：1 个文件
差额：7 个文件只能靠内容引用找到
```

### 1.4 只含 `keyboardAssists.json` 字面量、不含 `KeyboardAssist` 类的文件（两条命令各跑一次取差集）

命令：

```bash
grep -rl --include=*.kt -E 'KeyboardAssist' app/src/main/java | sort > /tmp/a.txt
grep -rl --include=*.kt -E 'keyboardAssists' app/src/main/java | sort > /tmp/b.txt
comm -13 /tmp/a.txt /tmp/b.txt
```

命令 1 命中清单（`cat /tmp/a.txt`，7 行）：

```
app/src/main/java/io/legado/app/data/AppDatabase.kt
app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
app/src/main/java/io/legado/app/di/appDatabaseModule.kt
app/src/main/java/io/legado/app/help/DefaultData.kt
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/help/storage/Restore.kt
```

命令 2 命中清单（`cat /tmp/b.txt`，8 行）：

```
app/src/main/java/io/legado/app/data/AppDatabase.kt
app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
app/src/main/java/io/legado/app/di/appDatabaseModule.kt
app/src/main/java/io/legado/app/help/DefaultData.kt
app/src/main/java/io/legado/app/help/storage/Backup.kt
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
app/src/main/java/io/legado/app/help/storage/Restore.kt
```

`comm -13 /tmp/a.txt /tmp/b.txt` 输出（1 行）：

```
app/src/main/java/io/legado/app/help/storage/Backup.kt
```

计数：`a=7 b=8 diff=1`。

### 1.5 文件名里带 `keyboard` 的文件

命令：

```bash
find . -iname '*keyboard*' -not -path './.git/*'
```

输出（3 行）：

```
./app/src/main/assets/defaultData/keyboardAssists.json
./app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
./app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
```

### 1.6 上游 `.kt` 总数

命令：`find app/src/main/java -name '*.kt' | wc -l`，输出：

```
1771
```

---

## 第 2 步：上游 8 个文件的行数与作用

### 2.1 行数（`wc -l`，命令见口径）

```
   482 app/src/main/java/io/legado/app/data/AppDatabase.kt
    33 app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt
    19 app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt
    93 app/src/main/java/io/legado/app/di/appDatabaseModule.kt
   143 app/src/main/java/io/legado/app/help/DefaultData.kt
   406 app/src/main/java/io/legado/app/help/storage/Backup.kt
   489 app/src/main/java/io/legado/app/help/storage/BackupConfig.kt
   609 app/src/main/java/io/legado/app/help/storage/Restore.kt
  2274 total
```

资产 `app/src/main/assets/defaultData/keyboardAssists.json`：`wc -l` = 161，`wc -c` = 2262（字节）。

与提示词「已知」对照（只记事实）：8 个 `wc -l` 与资产 161 行 / 2262 字节逐项相同。

### 2.2 每个文件「是干什么的」（取文件头注释或首个类/对象/函数声明原文）

- `app/src/main/java/io/legado/app/data/AppDatabase.kt:138`：`@Database(`；`:139`：`    version = 133,`；`:286`：`abstract class AppDatabase : RoomDatabase() {`
- `app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt:7`：`@Dao`；`:8`：`interface KeyboardAssistsDao {`
- `app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt:9`：`@Parcelize`；`:10`：`@Entity(tableName = "keyboardAssists", primaryKeys = ["type", "key"])`；`:11`：`data class KeyboardAssist(`
- `app/src/main/java/io/legado/app/di/appDatabaseModule.kt:48`：`val appDatabaseModule = module {`
- `app/src/main/java/io/legado/app/help/DefaultData.kt:21`：`object DefaultData {`
- `app/src/main/java/io/legado/app/help/storage/Backup.kt:52`：`object Backup {`
- `app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:39`：`object BackupConfig {`
- `app/src/main/java/io/legado/app/help/storage/Restore.kt:84`：`object Restore : KoinComponent {`

`AppDatabase.kt:129-135` 的构建原文（补取）：

```
   129	val appDb by lazy {
   130	    Room.databaseBuilder(appCtx, AppDatabase::class.java, AppDatabase.DATABASE_NAME)
   131	        .fallbackToDestructiveMigrationFrom(false, 1, 2, 3, 4, 5, 6, 7, 8, 9)
   132	        .addMigrations(*DatabaseMigrations.migrations)
   133	        .allowMainThreadQueries()
   134	        .addCallback(AppDatabase.dbCallback)
   135	        .build()
```

### 2.3 单独一节：有没有界面

两条命令原始输出。

命令 1：

```bash
grep -rn -i 'keyboardassist' app/src/main/java/io/legado/app/ui/ | head -50
```

输出：空（无行；`[exit=0]`，`head -50` 无输出）。

命令 2：

```bash
grep -rn 'R.string.keyboard_assists' app/src/main/java/
```

输出（1 行）：

```
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:116:        appCtx.getString(R.string.keyboard_assists),
```

对第二条的每一处命中（只此一处），逐项写清：

- 命中位置：`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:116`，原文 `        appCtx.getString(R.string.keyboard_assists),`。它处在 `app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:104` 的 `    val dbIgnoreTitle = arrayOf(` 数组初始化表达式里（`:104-124`），是该数组的第 12 个元素；同数组 `:115` 为 `        appCtx.getString(R.string.http_tts),`，`:117` 为 `        appCtx.getString(R.string.dict_rule),`。
- 该数组的读取处（补取命令 `grep -rn 'dbIgnoreTitle\|backupDbIgnoreTitle' app/src/main/java/`）：

```
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:104:    val dbIgnoreTitle = arrayOf(
app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:127:    val backupDbIgnoreTitle = dbIgnoreTitle
app/src/main/java/io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:397:                    title = io.legado.app.help.storage.BackupConfig.dbIgnoreTitle[index],
app/src/main/java/io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:407:                    title = io.legado.app.help.storage.BackupConfig.backupDbIgnoreTitle[index],
```

`BackupConfigViewModel.kt:22` 类声明原文：`class BackupConfigViewModel(`；`:371`：`    private companion object {`。`:393-412` 原文：

```
   393	        fun loadDbIgnoreItems() = io.legado.app.help.storage.BackupConfig.dbIgnoreKeys
   394	            .mapIndexed { index, key ->
   395	                BackupIgnoreItem(
   396	                    key = key,
   397	                    title = io.legado.app.help.storage.BackupConfig.dbIgnoreTitle[index],
   398	                    checked = io.legado.app.help.storage.BackupConfig.dbIgnoreConfig[key] ?: false,
   399	                )
   400	            }
   401	            .toImmutableList()
   402	
   403	        fun loadBackupDbIgnoreItems() = io.legado.app.help.storage.BackupConfig.backupDbIgnoreKeys
   404	            .mapIndexed { index, key ->
   405	                BackupIgnoreItem(
   406	                    key = key,
   407	                    title = io.legado.app.help.storage.BackupConfig.backupDbIgnoreTitle[index],
   408	                    checked = io.legado.app.help.storage.BackupConfig.backupDbIgnoreConfig[key]
   409	                        ?: false,
   410	                )
   411	            }
   412	            .toImmutableList()
```

这处是数组元素被读成 `BackupIgnoreItem.title` 的那一项（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:116` → `app/src/main/java/io/legado/app/ui/config/backupConfig/BackupConfigViewModel.kt:397`、`:407`）；`app/src/main/java/io/legado/app/ui/` 目录内 `grep -rn -i 'keyboardassist'` 无命中行。

字符串定义（补取命令 `grep -rn 'keyboard_assists' app/src/main/res/`）：

```
app/src/main/res/values/strings.xml:1538:    <string name="keyboard_assists">Keyboard Assists</string>
app/src/main/res/values-zh-rCN/strings.xml:1473:    <string name="keyboard_assists">键盘辅助</string>
app/src/main/res/values-zh-rHK/strings.xml:1278:    <string name="keyboard_assists">鍵盤輔助</string>
app/src/main/res/values-zh-rTW/strings.xml:1281:    <string name="keyboard_assists">鍵盤輔助</string>
```

`app/src/main/java/` 内 `R.string.keyboard_assists` 的全部引用（补取命令 `grep -rn 'keyboard_assists' app/src/main/java/`）只有上面 1 行（`BackupConfig.kt:116`）。

---

## 第 3 步：上游实体与 DAO（整份原文）

### 3.1 `app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt`（19 行，`nl -ba`）

```
     1	package io.legado.app.data.entities
     2	
     3	import android.os.Parcelable
     4	import androidx.room.ColumnInfo
     5	import androidx.room.Entity
     6	import kotlinx.parcelize.Parcelize
     7	
     8	
     9	@Parcelize
    10	@Entity(tableName = "keyboardAssists", primaryKeys = ["type", "key"])
    11	data class KeyboardAssist(
    12	    @ColumnInfo(defaultValue = "0")
    13	    var type: Int = 0,
    14	    @ColumnInfo(defaultValue = "")
    15	    var key: String,
    16	    @ColumnInfo(defaultValue = "")
    17	    var value: String,
    18	    @ColumnInfo(defaultValue = "0")
    19	    var serialNo: Int = 0
    20	) : Parcelable
```

（`wc -l` = 19；`nl -ba` 显示到 20 行，末行 `) : Parcelable` 无行尾换行符。）

### 3.2 `app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt`（33 行，`nl -ba`）

```
     1	package io.legado.app.data.dao
     2	
     3	import androidx.room.*
     4	import io.legado.app.data.entities.KeyboardAssist
     5	import kotlinx.coroutines.flow.Flow
     6	
     7	@Dao
     8	interface KeyboardAssistsDao {
     9	
    10	    @get:Query("select * from keyboardAssists order by serialNo")
    11	    val all: List<KeyboardAssist>
    12	
    13	    @Query("select * from keyboardAssists where type = :type order by serialNo")
    14	    fun getByType(type: Int): List<KeyboardAssist>
    15	
    16	    @get:Query("select * from keyboardAssists order by serialNo")
    17	    val flowAll: Flow<List<KeyboardAssist>>
    18	
    19	    @Query("select * from keyboardAssists where type = :type order by serialNo")
    20	    fun flowByType(type: Int): Flow<List<KeyboardAssist>>
    21	
    22	    @get:Query("select max(serialNo) from keyboardAssists order by serialNo")
    23	    val maxSerialNo: Int
    24	
    25	    @Insert(onConflict = OnConflictStrategy.REPLACE)
    26	    fun insert(vararg keyboardAssist: KeyboardAssist)
    27	
    28	    @Update
    29	    fun update(vararg keyboardAssist: KeyboardAssist)
    30	
    31	    @Delete
    32	    fun delete(vararg keyboardAssist: KeyboardAssist)
    33	
    34	}
```

（`wc -l` = 33；`nl -ba` 显示到 34 行，末行 `}` 无行尾换行符。）

### 3.3 DAO 方法表（行号 / 注解原文 / SQL 原文 / 函数签名逐字）

| 行号 | 注解原文 | SQL 原文 | 函数签名逐字 |
| --- | --- | --- | --- |
| `KeyboardAssistsDao.kt:10-11` | `@get:Query("select * from keyboardAssists order by serialNo")` | `select * from keyboardAssists order by serialNo` | `val all: List<KeyboardAssist>` |
| `KeyboardAssistsDao.kt:13-14` | `@Query("select * from keyboardAssists where type = :type order by serialNo")` | `select * from keyboardAssists where type = :type order by serialNo` | `fun getByType(type: Int): List<KeyboardAssist>` |
| `KeyboardAssistsDao.kt:16-17` | `@get:Query("select * from keyboardAssists order by serialNo")` | `select * from keyboardAssists order by serialNo` | `val flowAll: Flow<List<KeyboardAssist>>` |
| `KeyboardAssistsDao.kt:19-20` | `@Query("select * from keyboardAssists where type = :type order by serialNo")` | `select * from keyboardAssists where type = :type order by serialNo` | `fun flowByType(type: Int): Flow<List<KeyboardAssist>>` |
| `KeyboardAssistsDao.kt:22-23` | `@get:Query("select max(serialNo) from keyboardAssists order by serialNo")` | `select max(serialNo) from keyboardAssists order by serialNo` | `val maxSerialNo: Int` |
| `KeyboardAssistsDao.kt:25-26` | `@Insert(onConflict = OnConflictStrategy.REPLACE)` | 无（`@Insert`） | `fun insert(vararg keyboardAssist: KeyboardAssist)` |
| `KeyboardAssistsDao.kt:28-29` | `@Update` | 无（`@Update`） | `fun update(vararg keyboardAssist: KeyboardAssist)` |
| `KeyboardAssistsDao.kt:31-32` | `@Delete` | 无（`@Delete`） | `fun delete(vararg keyboardAssist: KeyboardAssist)` |

---

## 第 4 步：DAO 的消费方

### 4.1 八成员引用数（命令：`grep -rn "$m" --include=*.kt app/src/main/java | grep -v 'data/dao/KeyboardAssistsDao.kt' | wc -l`）

命令：

```bash
cd /n/HarmonyProjects/legado-with-MD3
for m in 'keyboardAssistsDao.all' 'keyboardAssistsDao.insert' 'keyboardAssistsDao.update' \
         'keyboardAssistsDao.delete' 'getByType' 'flowByType' 'maxSerialNo' 'flowAll'; do
  printf '%-28s ' "$m"
  grep -rn "$m" --include=*.kt app/src/main/java \
    | grep -v 'data/dao/KeyboardAssistsDao.kt' | wc -l
done
```

输出：

```
keyboardAssistsDao.all       1
keyboardAssistsDao.insert    1
keyboardAssistsDao.update    0
keyboardAssistsDao.delete    0
getByType                    1
flowByType                   0
maxSerialNo                  0
flowAll                      63
```

与提示词「已知」对照（只记事实）：已知给 `all` 1（`Backup.kt:196`）、`insert` 1（`Restore.kt:253`）、`update` 0、`delete` 0、`getByType` 0（另记 `BookDao.kt:782 fun getByTypeOnLine` 无关）、`flowByType` 0、`maxSerialNo` 0，未列 `flowAll`。实测 `getByType` 为 1（命中即 `BookDao.kt:782` 的 `getByTypeOnLine` 子串），`flowAll` 为 63。

### 4.2 每个非零成员：命中行原文 + 该行用途（只描述这行代码本身）

**`keyboardAssistsDao.all` = 1**

`app/src/main/java/io/legado/app/help/storage/Backup.kt:196`：

```
            writeListToJson(appDb.keyboardAssistsDao.all, "keyboardAssists.json", backupPath)
```

上下文（`nl -ba ... | sed -n '190,200p'`）：

```
   190	            val snapshot = GlobalContext.get().get<HttpTtsRepository>().backupSnapshot()
   191	            writeListToJson(snapshot.sources, "httpTTS.json", backupPath)
   192	            // 空数组也要写出，用来区分旧备份未保存音色与确实没有音色。
   193	            File(backupPath, "httpTtsVoices.json").writeText(GSON.toJson(snapshot.voices))
   194	        }
   195	        if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {
   196	            writeListToJson(appDb.keyboardAssistsDao.all, "keyboardAssists.json", backupPath)
   197	        }
   198	        if (BackupConfig.dbIsNotIgnored("dictRule", true)) {
   199	            writeListToJson(appDb.dictRuleDao.all, "dictRule.json", backupPath)
   200	        }
```

这行：调用 `writeListToJson`，第一个实参是 `appDb.keyboardAssistsDao.all`，第二个实参是字符串 `"keyboardAssists.json"`，第三个实参是 `backupPath`；该行在 `app/src/main/java/io/legado/app/help/storage/Backup.kt:195` 的 `if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {` 分支体内。

**`keyboardAssistsDao.insert` = 1**

`app/src/main/java/io/legado/app/help/storage/Restore.kt:253`：

```
                    appDb.keyboardAssistsDao.insert(*it.toTypedArray())
```

上下文（`nl -ba ... | sed -n '248,258p'`）：

```
   248	            }
   249	        }
   250	        if (BackupConfig.dbIsNotIgnored("keyboardAssists")) {
   251	            fileToListT<KeyboardAssist>(path, "keyboardAssists.json")?.let {
   252	                try {
   253	                    appDb.keyboardAssistsDao.insert(*it.toTypedArray())
   254	                } catch (_: SQLiteConstraintException) {
   255	                }
   256	            }
   257	        }
   258	        if (BackupConfig.dbIsNotIgnored("homepageModules")) {
```

这行：调用 `appDb.keyboardAssistsDao.insert`，实参为 `*it.toTypedArray()`；该行在 `app/src/main/java/io/legado/app/help/storage/Restore.kt:250-257` 的 `if` / `?.let` / `try` 块内，`:254` 为 `} catch (_: SQLiteConstraintException) {`。

**`getByType` = 1**（可疑命中，见 4.3）

`app/src/main/java/io/legado/app/data/dao/BookDao.kt:782`：

```
    fun getByTypeOnLine(type: Int): List<Book>
```

这行：声明 `fun getByTypeOnLine(type: Int): List<Book>`；`grep -rn 'getByType'` 命中它是因为 `getByTypeOnLine` 含子串 `getByType`。

**`flowAll` = 63**（可疑命中，见 4.3）

### 4.3 可疑命中逐条核对（`getByType`、`flowAll` 为通用名字）

补取命令（贴出全部命中行）：

```bash
grep -rn 'getByType' --include=*.kt app/src/main/java | grep -v 'data/dao/KeyboardAssistsDao.kt'
grep -rn 'flowAll' --include=*.kt app/src/main/java | grep -v 'data/dao/KeyboardAssistsDao.kt'
grep -rn 'flowAll' --include=*.kt app/src/main/java | grep -v 'data/dao/KeyboardAssistsDao.kt' | wc -l
```

`getByType` 排除自身后全部命中行（1 行）：

```
app/src/main/java/io/legado/app/data/dao/BookDao.kt:782:    fun getByTypeOnLine(type: Int): List<Book>
```

逐条说明：`app/src/main/java/io/legado/app/data/dao/BookDao.kt:782` 声明的是 `BookDao` 的 `getByTypeOnLine`，返回 `List<Book>`，与 `app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt:14` 的 `fun getByType(type: Int): List<KeyboardAssist>` 名字不同、所属接口不同；这一行是同名前缀但无关的方法。`app/src/main/java/` 内没有 `keyboardAssistsDao.getByType` 形式的调用行。

`flowAll` 排除自身后全部命中行（63 行，逐条同表说明）：

| 序号 | 命中行（`文件:行` + 原文） | 逐条说明（是否为同名但无关的方法） |
| --- | --- | --- |
| 1 | `app/src/main/java/io/legado/app/data/dao/BookDao.kt:45:            BookGroup.IdAll -> flowAll()` | `BookDao` 内的 `flowAll()` 调用，同名但无关 |
| 2 | `app/src/main/java/io/legado/app/data/dao/BookDao.kt:134:    fun flowAll(): Flow<List<Book>>` | `BookDao.flowAll` 声明，同名但无关 |
| 3 | `app/src/main/java/io/legado/app/data/dao/BookDao.kt:866:    fun flowAllBookShelfCount(): Flow<Int>` | `BookDao.flowAllBookShelfCount` 声明，含前缀但无关 |
| 4 | `app/src/main/java/io/legado/app/data/dao/BookGroupDao.kt:22:    fun flowAll(): Flow<List<BookGroup>>` | `BookGroupDao.flowAll` 声明，同名但无关 |
| 5 | `app/src/main/java/io/legado/app/data/dao/BookmarkDao.kt:19:    fun flowAll(): Flow<List<Bookmark>>` | `BookmarkDao.flowAll` 声明，同名但无关 |
| 6 | `app/src/main/java/io/legado/app/data/dao/BookMarkingDao.kt:27:    fun flowAll(): Flow<List<BookMarking>>` | `BookMarkingDao.flowAll` 声明，同名但无关 |
| 7 | `app/src/main/java/io/legado/app/data/dao/BookSourceDao.kt:24:    fun flowAll(): Flow<List<BookSourcePart>>` | `BookSourceDao.flowAll` 声明，同名但无关 |
| 8 | `app/src/main/java/io/legado/app/data/dao/DictRuleDao.kt:23:    fun flowAll(): Flow<List<DictRule>>` | `DictRuleDao.flowAll` 声明，同名但无关 |
| 9 | `app/src/main/java/io/legado/app/data/dao/HighlightTagRuleDao.kt:16:    fun flowAll(): Flow<List<HighlightTagRule>>` | `HighlightTagRuleDao.flowAll` 声明，同名但无关 |
| 10 | `app/src/main/java/io/legado/app/data/dao/HomepageCustomSetDao.kt:14:    fun flowAll(): Flow<List<HomepageCustomSet>>` | `HomepageCustomSetDao.flowAll` 声明，同名但无关 |
| 11 | `app/src/main/java/io/legado/app/data/dao/HomepageModuleDao.kt:52:    fun flowAll(): Flow<List<HomepageModule>>` | `HomepageModuleDao.flowAll` 声明，同名但无关 |
| 12 | `app/src/main/java/io/legado/app/data/dao/HttpTTSDao.kt:18:    fun flowAll(): Flow<List<HttpTTS>>` | `HttpTTSDao.flowAll` 声明，同名但无关 |
| 13 | `app/src/main/java/io/legado/app/data/dao/ReplaceRuleDao.kt:24:    fun flowAll(): Flow<List<ReplaceRule>>` | `ReplaceRuleDao.flowAll` 声明，同名但无关 |
| 14 | `app/src/main/java/io/legado/app/data/dao/ReplaceRuleDao.kt:27:    fun flowAllAsc(): Flow<List<ReplaceRule>>` | `ReplaceRuleDao.flowAllAsc` 声明，含前缀但无关 |
| 15 | `app/src/main/java/io/legado/app/data/dao/ReplaceRuleDao.kt:30:    fun flowAllDesc(): Flow<List<ReplaceRule>>` | `ReplaceRuleDao.flowAllDesc` 声明，含前缀但无关 |
| 16 | `app/src/main/java/io/legado/app/data/dao/ReplaceRuleDao.kt:33:    fun flowAllNameAsc(): Flow<List<ReplaceRule>>` | `ReplaceRuleDao.flowAllNameAsc` 声明，含前缀但无关 |
| 17 | `app/src/main/java/io/legado/app/data/dao/ReplaceRuleDao.kt:36:    fun flowAllNameDesc(): Flow<List<ReplaceRule>>` | `ReplaceRuleDao.flowAllNameDesc` 声明，含前缀但无关 |
| 18 | `app/src/main/java/io/legado/app/data/dao/RssSourceDao.kt:34:    fun flowAll(): Flow<List<RssSource>>` | `RssSourceDao.flowAll` 声明，同名但无关 |
| 19 | `app/src/main/java/io/legado/app/data/dao/RuleSubDao.kt:14:    fun flowAll(): Flow<List<RuleSub>>` | `RuleSubDao.flowAll` 声明，同名但无关 |
| 20 | `app/src/main/java/io/legado/app/data/dao/TagGroupRuleDao.kt:16:    fun flowAll(): Flow<List<TagGroupRule>>` | `TagGroupRuleDao.flowAll` 声明，同名但无关 |
| 21 | `app/src/main/java/io/legado/app/data/repository/BookCacheManageRepository.kt:20:    fun flowBooks(): Flow<List<Book>> = bookDao.flowAll().flowOn(Dispatchers.IO)` | `bookDao.flowAll()` 调用，同名但无关 |
| 22 | `app/src/main/java/io/legado/app/data/repository/BookGroupRepository.kt:9:    fun flowAll(): Flow<List<BookGroup>> {` | `BookGroupRepository.flowAll` 声明，同名但无关 |
| 23 | `app/src/main/java/io/legado/app/data/repository/BookGroupRepository.kt:10:        return bookGroupDao.flowAll()` | `bookGroupDao.flowAll()` 调用，同名但无关 |
| 24 | `app/src/main/java/io/legado/app/data/repository/BookMarkingRepository.kt:15:    override fun flowAll(): Flow<List<BookMarking>> = dao.flowAll().flowOn(Dispatchers.IO)` | `BookMarkingRepository.flowAll` / `dao.flowAll()`，同名但无关 |
| 25 | `app/src/main/java/io/legado/app/data/repository/BookmarkRepository.kt:14:    fun flowAll(): Flow<List<Bookmark>> = dao.flowAll().flowOn(Dispatchers.IO)` | `BookmarkRepository.flowAll` / `dao.flowAll()`，同名但无关 |
| 26 | `app/src/main/java/io/legado/app/data/repository/BookRepository.kt:35:        return bookDao.flowAll()` | `bookDao.flowAll()` 调用，同名但无关 |
| 27 | `app/src/main/java/io/legado/app/data/repository/BookRepository.kt:94:    fun flowAllBookShelfCount(): Flow<Int> {` | `BookRepository.flowAllBookShelfCount` 声明，含前缀但无关 |
| 28 | `app/src/main/java/io/legado/app/data/repository/BookRepository.kt:95:        return bookDao.flowAllBookShelfCount()` | `bookDao.flowAllBookShelfCount()` 调用，含前缀但无关 |
| 29 | `app/src/main/java/io/legado/app/data/repository/BookSourceRepository.kt:13:    fun flowAll(): Flow<List<BookSourcePart>> {` | `BookSourceRepository.flowAll` 声明，同名但无关 |
| 30 | `app/src/main/java/io/legado/app/data/repository/BookSourceRepository.kt:14:        return bookSourceDao.flowAll()` | `bookSourceDao.flowAll()` 调用，同名但无关 |
| 31 | `app/src/main/java/io/legado/app/data/repository/DictRuleRepository.kt:13:    fun flowAll(): Flow<List<DictRule>> {` | `DictRuleRepository.flowAll` 声明，同名但无关 |
| 32 | `app/src/main/java/io/legado/app/data/repository/DictRuleRepository.kt:14:        return dao.flowAll()` | `dao.flowAll()` 调用，同名但无关 |
| 33 | `app/src/main/java/io/legado/app/data/repository/HighlightTagRuleRepository.kt:13:    fun flowAll(): Flow<List<HighlightTagRule>> {` | `HighlightTagRuleRepository.flowAll` 声明，同名但无关 |
| 34 | `app/src/main/java/io/legado/app/data/repository/HighlightTagRuleRepository.kt:14:        return dao.flowAll()` | `dao.flowAll()` 调用，同名但无关 |
| 35 | `app/src/main/java/io/legado/app/data/repository/HomepageModulesRepository.kt:21:    override fun flowAll(): Flow<List<ModuleItem>> =` | `HomepageModulesRepository.flowAll` 声明，同名但无关 |
| 36 | `app/src/main/java/io/legado/app/data/repository/HomepageModulesRepository.kt:22:        moduleDao.flowAll().map { list -> list.map { it.toModuleItem() } }` | `moduleDao.flowAll()` 调用，同名但无关 |
| 37 | `app/src/main/java/io/legado/app/data/repository/HomepageModulesRepository.kt:50:        customSetDao.flowAll().map { list -> list.map { it.toCustomSetItem() } }` | `customSetDao.flowAll()` 调用，同名但无关 |
| 38 | `app/src/main/java/io/legado/app/data/repository/HttpTtsEngineRepository.kt:14:    override fun observeAll(): Flow<List<TtsEngineDescriptor>> = httpTtsDao.flowAll().map { sources ->` | `httpTtsDao.flowAll()` 调用，同名但无关 |
| 39 | `app/src/main/java/io/legado/app/data/repository/ReplaceRuleRepository.kt:20:    fun flowAll(): Flow<List<ReplaceRule>> {` | `ReplaceRuleRepository.flowAll` 声明，同名但无关 |
| 40 | `app/src/main/java/io/legado/app/data/repository/ReplaceRuleRepository.kt:21:        return dao.flowAll().flowOn(Dispatchers.IO)` | `dao.flowAll()` 调用，同名但无关 |
| 41 | `app/src/main/java/io/legado/app/data/repository/RssRepository.kt:31:    fun flowAll(): Flow<List<RssSource>> = dao.flowAll()` | `RssRepository.flowAll` / `dao.flowAll()`，同名但无关 |
| 42 | `app/src/main/java/io/legado/app/data/repository/RuleSubscriptionRepository.kt:8:    fun observeAll(): Flow<List<RuleSub>> = dao.flowAll()` | `dao.flowAll()` 调用，同名但无关 |
| 43 | `app/src/main/java/io/legado/app/data/repository/TagGroupRuleRepository.kt:13:    fun flowAll(): Flow<List<TagGroupRule>> {` | `TagGroupRuleRepository.flowAll` 声明，同名但无关 |
| 44 | `app/src/main/java/io/legado/app/data/repository/TagGroupRuleRepository.kt:14:        return dao.flowAll()` | `dao.flowAll()` 调用，同名但无关 |
| 45 | `app/src/main/java/io/legado/app/data/repository/TxtTocRuleRepository.kt:13:    fun flowAll(): Flow<List<TxtTocRule>> = dao.observeAll()` | `TxtTocRuleRepository.flowAll` 声明，同名但无关 |
| 46 | `app/src/main/java/io/legado/app/domain/gateway/BookMarkingGateway.kt:8:    fun flowAll(): Flow<List<BookMarking>>` | `BookMarkingGateway.flowAll` 声明，同名但无关 |
| 47 | `app/src/main/java/io/legado/app/domain/gateway/HomepageModulesGateway.kt:10:    fun flowAll(): Flow<List<ModuleItem>>` | `HomepageModulesGateway.flowAll` 声明，同名但无关 |
| 48 | `app/src/main/java/io/legado/app/ui/book/bookmark/AllBookmarkViewModel.kt:122:        combine(bookmarkRepository.flowAll(), markingGateway.flowAll()) { bookmarks, markings ->` | 两处 `flowAll()` 调用，同名但无关 |
| 49 | `app/src/main/java/io/legado/app/ui/book/manage/BookshelfManageScreenViewModel.kt:443:            bookGroupRepository.flowAll().collect { groups ->` | `bookGroupRepository.flowAll()` 调用，同名但无关 |
| 50 | `app/src/main/java/io/legado/app/ui/book/read/ReadReplaceRuleDelegate.kt:36:            replaceRuleRepository.flowAll().collect { rules ->` | `replaceRuleRepository.flowAll()` 调用，同名但无关 |
| 51 | `app/src/main/java/io/legado/app/ui/book/source/manage/BookSourceViewModel.kt:127:        repository.flowAll(),` | `repository.flowAll()` 调用，同名但无关 |
| 52 | `app/src/main/java/io/legado/app/ui/book/source/manage/BookSourceViewModel.kt:368:                repository.flowAll().first { sources ->` | `repository.flowAll()` 调用，同名但无关 |
| 53 | `app/src/main/java/io/legado/app/ui/book/toc/rule/TxtTocRuleViewModel.kt:38:    override val rawDataFlow: Flow<List<TxtTocRule>> = repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |
| 54 | `app/src/main/java/io/legado/app/ui/dict/rule/DictRuleViewModel.kt:40:    override val rawDataFlow: Flow<List<DictRule>> = repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |
| 55 | `app/src/main/java/io/legado/app/ui/highlightTagRule/HighlightTagRuleViewModel.kt:40:    override val rawDataFlow: Flow<List<HighlightTagRule>> = repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |
| 56 | `app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfCoverPreloader.kt:206:        // 私密掩码取 flowAll（书架的 allGroupsFlow），两边都用同一个纯函数判定` | 注释里出现 `flowAll` 字样，不是方法调用 |
| 57 | `app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfCoverPreloader.kt:208:        val allGroups = bookGroupRepository.flowAll().first()` | `bookGroupRepository.flowAll()` 调用，同名但无关 |
| 58 | `app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfViewModel.kt:180:    val allGroupsFlow: StateFlow<List<BookGroup>> = bookGroupRepository.flowAll()` | `bookGroupRepository.flowAll()` 调用，同名但无关 |
| 59 | `app/src/main/java/io/legado/app/ui/main/bookshelf/BookshelfViewModel.kt:446:        bookRepository.flowAllBookShelfCount(),` | `bookRepository.flowAllBookShelfCount()` 调用，含前缀但无关 |
| 60 | `app/src/main/java/io/legado/app/ui/main/homepage/HomepageViewModel.kt:130:        gateway.flowAll().stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())` | `gateway.flowAll()` 调用，同名但无关 |
| 61 | `app/src/main/java/io/legado/app/ui/replace/ReplaceRuleViewModel.kt:225:                null -> repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |
| 62 | `app/src/main/java/io/legado/app/ui/rss/source/manage/RssSourceViewModel.kt:125:    override val rawDataFlow: Flow<List<RssSource>> = repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |
| 63 | `app/src/main/java/io/legado/app/ui/tagGroupRule/TagGroupRuleViewModel.kt:41:    override val rawDataFlow: Flow<List<TagGroupRule>> = repository.flowAll()` | `repository.flowAll()` 调用，同名但无关 |

63 行中，没有一行出现 `keyboardAssistsDao.flowAll` 或 `KeyboardAssistsDao` 的 `flowAll` 引用；`app/src/main/java/io/legado/app/data/dao/KeyboardAssistsDao.kt:17` 的 `    val flowAll: Flow<List<KeyboardAssist>>` 是 DAO 自身的声明，已按命令中的 `grep -v 'data/dao/KeyboardAssistsDao.kt'` 排除。

`update`、`delete`、`flowByType`、`maxSerialNo` 四个成员排除自身文件后为 0 命中；其在 DAO 自身文件里的原文见 3.2 的整份贴出（`:28-29`、`:31-32`、`:19-20`、`:22-23`）。

---

## 第 5 步：注册、建表与默认数据

### 5.1 `app/src/main/java/io/legado/app/data/AppDatabase.kt` 里与键盘辅助有关的每一行

命令：`grep -n -i 'keyboardassist' app/src/main/java/io/legado/app/data/AppDatabase.kt`

```
42:import io.legado.app.data.dao.KeyboardAssistsDao
107:import io.legado.app.data.entities.KeyboardAssist
146:        RuleSub::class, DictRule::class, KeyboardAssist::class, Server::class,
323:    abstract val keyboardAssistsDao: KeyboardAssistsDao
460:                db.query("select * from keyboardAssists order by serialNo").use {
462:                        DefaultData.keyboardAssists.forEach { keyboardAssist ->
464:                                put("type", keyboardAssist.type)
465:                                put("key", keyboardAssist.key)
466:                                put("value", keyboardAssist.value)
467:                                put("serialNo", keyboardAssist.serialNo)
470:                                "keyboardAssists",
```

逐处所在区段（`nl -ba`）：

- import（`app/src/main/java/io/legado/app/data/AppDatabase.kt:40-45`、`:105-110`）：

```
    40	import io.legado.app.data.dao.HomepageModuleDao
    41	import io.legado.app.data.dao.HttpTTSDao
    42	import io.legado.app.data.dao.KeyboardAssistsDao
    43	import io.legado.app.data.dao.ReadAloudVoiceDao
    44	import io.legado.app.data.dao.ReadRecordDao
    45	import io.legado.app.data.dao.RegexCastRuleDao
```

```
   105	import io.legado.app.data.entities.HomepageModule
   106	import io.legado.app.data.entities.HttpTTS
   107	import io.legado.app.data.entities.KeyboardAssist
   108	import io.legado.app.data.entities.ReadAloudVoiceEntity
   109	import io.legado.app.data.entities.ReplaceRule
   110	import io.legado.app.data.entities.RssArticle
```

- 实体清单（`app/src/main/java/io/legado/app/data/AppDatabase.kt:140-152`，`@Database(` 在 `:138`）：

```
   140	    exportSchema = true,
   141	    entities = [Book::class, BookGroup::class, BookSource::class, BookChapter::class,
   142	        ReplaceRule::class, SearchBook::class, SearchKeyword::class, Cookie::class,
   143	        RssSource::class, Bookmark::class, RssArticle::class,
   144	        RssReadRecord::class, ReadRecordDetail::class, ReadRecordSession::class,
   145	        RssStar::class, TxtTocRule::class, ReadRecord::class, HttpTTS::class, Cache::class,
   146	        RuleSub::class, DictRule::class, KeyboardAssist::class, Server::class,
   147	        SearchContentHistory::class, HomepageModule::class, HomepageCustomSet::class,
   148	        HighlightRule::class, AiProviderProfile::class, AiModelProfile::class,
   149	        AiTaskPreset::class, AiArtifact::class, AiChatConversation::class,
   150	        AiChatMessage::class, AiMemory::class, HighlightTagRule::class, TagGroupRule::class,
   151	        BookContentProcess::class, AiPromptPreset::class, BookCharacterProfile::class,
   152	        BookCharacterEvent::class, BookCharacterRelation::class, BookKnowledgeEntry::class,
```

- DAO 抽象属性（`app/src/main/java/io/legado/app/data/AppDatabase.kt:320-326`）：

```
   320	    abstract val ruleSubDao: RuleSubDao
   321	    abstract val dictRuleDao: DictRuleDao
   322	    abstract val exactChapterPageCountDao: ExactChapterPageCountDao
   323	    abstract val keyboardAssistsDao: KeyboardAssistsDao
   324	    abstract val serverDao: ServerDao
   325	    abstract val searchContentHistoryDao: SearchContentHistoryDao
   326	    abstract val homepageModuleDao: HomepageModuleDao
```

- 建表 / 迁移 SQL 字面量：该文件的 `grep -n -i 'keyboardassist'` 命中里，SQL 相关的是 `:460` 的 `db.query("select * from keyboardAssists order by serialNo")` 与 `:470` 的 `"keyboardAssists",`（`db.insert` 的表名实参）；完整段见 5.2。

### 5.2 默认值灌入的那一整段原文（并写明所在回调与触发条件）

命令与命中定位：`grep -n -e 'select \* from keyboardAssists' -e 'onCreate' -e 'Callback' -e 'fun migrate' app/src/main/java/io/legado/app/data/AppDatabase.kt`

```
134:        .addCallback(AppDatabase.dbCallback)
345:        val dbCallback = object : Callback() {
347:            override fun onCreate(db: SupportSQLiteDatabase) {
460:                db.query("select * from keyboardAssists order by serialNo").use {
```

回调声明（`app/src/main/java/io/legado/app/data/AppDatabase.kt:340-352`，`nl -ba`）：

```
   340	
   341	        const val BOOK_TABLE_NAME = "books"
   342	        const val BOOK_SOURCE_TABLE_NAME = "book_sources"
   343	        const val RSS_SOURCE_TABLE_NAME = "rssSources"
   344	
   345	        val dbCallback = object : Callback() {
   346	
   347	            override fun onCreate(db: SupportSQLiteDatabase) {
   348	                db.setLocale(Locale.CHINESE)
   349	            }
   350	
   351	            override fun onOpen(db: SupportSQLiteDatabase) {
   352	                // 伴生分组默认隐藏，仅「全部」默认显示；已有数据库不受影响，用户仍可在分组管理中手动开启
```

回调方法边界（补取命令 `grep -n -E 'override fun|onOpen|onCreate' AppDatabase.kt`）：

```
347:            override fun onCreate(db: SupportSQLiteDatabase) {
349:            }
351:            override fun onOpen(db: SupportSQLiteDatabase) {
477:            }
```

灌入段整段原文（`app/src/main/java/io/legado/app/data/AppDatabase.kt:455-478`，`nl -ba`）：

```
   455	                db.execSQL(upHttpTtsLoginUiSql)
   456	                @Language("sql")
   457	                val upHttpTtsConcurrentRateSql =
   458	                    "update httpTTS set concurrentRate = '0' where concurrentRate is null"
   459	                db.execSQL(upHttpTtsConcurrentRateSql)
   460	                db.query("select * from keyboardAssists order by serialNo").use {
   461	                    if (it.count == 0) {
   462	                        DefaultData.keyboardAssists.forEach { keyboardAssist ->
   463	                            val contentValues = ContentValues().apply {
   464	                                put("type", keyboardAssist.type)
   465	                                put("key", keyboardAssist.key)
   466	                                put("value", keyboardAssist.value)
   467	                                put("serialNo", keyboardAssist.serialNo)
   468	                            }
   469	                            db.insert(
   470	                                "keyboardAssists",
   471	                                SQLiteDatabase.CONFLICT_REPLACE,
   472	                                contentValues
   473	                            )
   474	                        }
   475	                    }
   476	                }
   477	            }
   478	        }
```

所在回调：`:460` 处在 `app/src/main/java/io/legado/app/data/AppDatabase.kt:351` 的 `override fun onOpen(db: SupportSQLiteDatabase) {` 函数体内（该函数 `:351` 起、`:477` 止）；`onCreate` 的函数体是 `:347-349`，只有 `db.setLocale(Locale.CHINESE)`。触发条件表达式本身：`:460-461` 的 `db.query("select * from keyboardAssists order by serialNo").use {` 之后紧跟 `if (it.count == 0) {`，即以查询结果 `it.count == 0` 为条件；`:469-473` 用 `db.insert("keyboardAssists", SQLiteDatabase.CONFLICT_REPLACE, contentValues)` 逐条插入。

### 5.3 `app/src/main/java/io/legado/app/di/appDatabaseModule.kt` 里的两行

命令：`grep -n -i 'keyboardassist' app/src/main/java/io/legado/app/di/appDatabaseModule.kt`

```
29:import io.legado.app.data.dao.KeyboardAssistsDao
86:    factory<KeyboardAssistsDao> { get<AppDatabase>().keyboardAssistsDao }
```

（文件 `:48` 声明 `val appDatabaseModule = module {`，见 2.2。）

### 5.4 `app/src/main/java/io/legado/app/help/DefaultData.kt:104` 起的 `keyboardAssists` 整个属性声明

`nl -ba app/src/main/java/io/legado/app/help/DefaultData.kt | sed -n '100,120p'`：

```
   100	        )
   101	        GSON.fromJsonArray<DictRule>(json).getOrThrow()
   102	    }
   103	
   104	    val keyboardAssists: List<KeyboardAssist> by lazy {
   105	        val json = String(
   106	            appCtx.assets.open("defaultData/keyboardAssists.json")
   107	                .readBytes()
   108	        )
   109	        GSON.fromJsonArray<KeyboardAssist>(json).getOrThrow()
   110	    }
   111	
   112	    fun importDefaultHttpTTS() {
   113	        appDb.httpTTSDao.deleteDefault()
   114	        appDb.httpTTSDao.insert(*httpTTS.toTypedArray())
   115	    }
   116	
   117	    fun importDefaultTocRules() {
   118	        appDb.txtTocRuleDao.deleteDefault()
   119	        appDb.txtTocRuleDao.insert(*txtTocRules.toTypedArray())
   120	    }
```

属性声明原文为 `:104-110`：asset 路径 `"defaultData/keyboardAssists.json"`，解析方式 `GSON.fromJsonArray<KeyboardAssist>(json).getOrThrow()`。

### 5.5 资产 `app/src/main/assets/defaultData/keyboardAssists.json`：字节数、条目数与逐条表

- 字节数：`wc -c` = 2262；行数：`wc -l` = 161（`nl -ba` 显示到 162 行，末行 `]` 无行尾换行符）。
- 条目数字段统计（命令 `PYTHONIOENCODING=utf-8 python -c ...`）：

```
count 32
fields ['key', 'serialNo', 'value']
types [None]
serialNos [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]
```

`fields` 里没有 `type` 字段；实体里 `type` 的默认值见 `app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt:12-13`：

```
    12	    @ColumnInfo(defaultValue = "0")
    13	    var type: Int = 0,
```

逐条表（key / value 两列贴 JSON 文件里的字面原文，含引号与反斜杠；行号来自 `nl -ba app/src/main/assets/defaultData/keyboardAssists.json`，`k` = key 所在行，`v` = value 所在行，`s` = serialNo 所在行）：

| serialNo | type | key（文件原文） | value（文件原文） | 相同/不同 | 行号 k/v/s |
| --- | --- | --- | --- | --- | --- |
| 0 | 资产 JSON 无 `type` 字段（实体默认 `"0"`） | `"@css:"` | `"@css:"` | 相同 | 3/4/5 |
| 1 | 同上 | `"<js>"` | `"<js></js>"` | **不同** | 8/9/10 |
| 2 | 同上 | `"{{}}"` | `"{{}}"` | 相同 | 13/14/15 |
| 3 | 同上 | `"##"` | `"##"` | 相同 | 18/19/20 |
| 4 | 同上 | `"&&"` | `"&&"` | 相同 | 23/24/25 |
| 5 | 同上 | `"%%"` | `"%%"` | 相同 | 28/29/30 |
| 6 | 同上 | `"||"` | `"||"` | 相同 | 33/34/35 |
| 7 | 同上 | `"//"` | `"//"` | 相同 | 38/39/40 |
| 8 | 同上 | `"\\"` | `"\\"` | 相同 | 43/44/45 |
| 9 | 同上 | `"$."` | `"$."` | 相同 | 48/49/50 |
| 10 | 同上 | `"@"` | `"@"` | 相同 | 53/54/55 |
| 11 | 同上 | `":"` | `":"` | 相同 | 58/59/60 |
| 12 | 同上 | `"class"` | `"class"` | 相同 | 63/64/65 |
| 13 | 同上 | `"text"` | `"text"` | 相同 | 68/69/70 |
| 14 | 同上 | `"href"` | `"href"` | 相同 | 73/74/75 |
| 15 | 同上 | `"textNodes"` | `"textNodes"` | 相同 | 78/79/80 |
| 16 | 同上 | `"ownText"` | `"ownText"` | 相同 | 83/84/85 |
| 17 | 同上 | `"all"` | `"all"` | 相同 | 88/89/90 |
| 18 | 同上 | `"html"` | `"html"` | 相同 | 93/94/95 |
| 19 | 同上 | `"["` | `"["` | 相同 | 98/99/100 |
| 20 | 同上 | `"]"` | `"]"` | 相同 | 103/104/105 |
| 21 | 同上 | `"<"` | `"<"` | 相同 | 108/109/110 |
| 22 | 同上 | `">"` | `">"` | 相同 | 113/114/115 |
| 23 | 同上 | `"#"` | `"#"` | 相同 | 118/119/120 |
| 24 | 同上 | `"!"` | `"!"` | 相同 | 123/124/125 |
| 25 | 同上 | `"."` | `"."` | 相同 | 128/129/130 |
| 26 | 同上 | `"+"` | `"+"` | 相同 | 133/134/135 |
| 27 | 同上 | `"-"` | `"-"` | 相同 | 138/139/140 |
| 28 | 同上 | `"*"` | `"*"` | 相同 | 143/144/145 |
| 29 | 同上 | `"/"` | `"/"` | 相同 | 148/149/150 |
| 30 | 同上 | `"="` | `"="` | 相同 | 153/154/155 |
| 31 | 同上 | `"useWebView"` | `",{\"webView\": true}"` | **不同** | 158/159/160 |

逐条判定复算（命令 `PYTHONIOENCODING=utf-8 python -c "..." | sort`，逐行输出 `serialNo | type | key(repr) | value(repr) | SAME/DIFF`）：30 行为 `SAME`，2 行为 `DIFF`（`1 | None | '<js>' | '<js></js>' | DIFF`、`31 | None | 'useWebView' | ',{"webView": true}' | DIFF`）；`types [None]` 即 32 条都无 `type` 字段。与提示词「已知」对照（只记事实）：已知写「value 与 key 相同的有 30 条，不同的 2 条是 `serialNo 1` 的 `'<js>'` → `'<js></js>'` 与 `serialNo 31` 的 `'useWebView'` → `',{"webView": true}'`」；实测条数、两处不同的位置与字面值一致。

### 5.6 `app/src/main/assets/defaultData/` 下所有 `.json`

命令：`ls -1 app/src/main/assets/defaultData/*.json`

```
app/src/main/assets/defaultData/bookSources.json
app/src/main/assets/defaultData/coverRule.json
app/src/main/assets/defaultData/dictRules.json
app/src/main/assets/defaultData/directLinkUpload.json
app/src/main/assets/defaultData/httpTTS.json
app/src/main/assets/defaultData/keyboardAssists.json
app/src/main/assets/defaultData/readConfig.json
app/src/main/assets/defaultData/rssSources.json
app/src/main/assets/defaultData/themeConfig.json
app/src/main/assets/defaultData/txtTocRule.json
```

---

## 第 6 步：上游备份与恢复

### 6.1 `app/src/main/java/io/legado/app/help/storage/Backup.kt` 里 `"keyboardAssists.json"` 的两处

命令：`grep -n -C3 'keyboardAssists' app/src/main/java/io/legado/app/help/storage/Backup.kt`

```
82-            "txtTocRule.json",
83-            "httpTTS.json",
84-            "httpTtsVoices.json",
85:            "keyboardAssists.json",
86-            "dictRule.json",
87-            "homepageModules.json",
88-            "homepageCustomSets.json",
--
192-            // 空数组也要写出，用来区分旧备份未保存音色与确实没有音色。
193-            File(backupPath, "httpTtsVoices.json").writeText(GSON.toJson(snapshot.voices))
194-        }
195:        if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {
196:            writeListToJson(appDb.keyboardAssistsDao.all, "keyboardAssists.json", backupPath)
197-        }
198-        if (BackupConfig.dbIsNotIgnored("dictRule", true)) {
199-            writeListToJson(appDb.dictRuleDao.all, "dictRule.json", backupPath)
```

两处原文（去掉 `grep -C3` 的前缀行，逐字）：

- 文件名清单里的那一行：`app/src/main/java/io/legado/app/help/storage/Backup.kt:85`：`            "keyboardAssists.json",`
- 写出逻辑那一小段：`app/src/main/java/io/legado/app/help/storage/Backup.kt:195-197`：

```
        if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {
            writeListToJson(appDb.keyboardAssistsDao.all, "keyboardAssists.json", backupPath)
        }
```

### 6.2 `app/src/main/java/io/legado/app/help/storage/Restore.kt` 里处理 `keyboardAssists.json` 的那一小段

命令：`grep -n -C7 'keyboardAssists.json' app/src/main/java/io/legado/app/help/storage/Restore.kt`

```
244-                try {
245-                    appDb.dictRuleDao.insert(*it.toTypedArray())
246-                } catch (_: SQLiteConstraintException) {
247-                }
248-            }
249-        }
250-        if (BackupConfig.dbIsNotIgnored("keyboardAssists")) {
251:            fileToListT<KeyboardAssist>(path, "keyboardAssists.json")?.let {
252-                try {
253-                    appDb.keyboardAssistsDao.insert(*it.toTypedArray())
254-                } catch (_: SQLiteConstraintException) {
255-                }
256-            }
257-        }
258-        if (BackupConfig.dbIsNotIgnored("homepageModules")) {
```

整段原文（`app/src/main/java/io/legado/app/help/storage/Restore.kt:250-257`）：

```
        if (BackupConfig.dbIsNotIgnored("keyboardAssists")) {
            fileToListT<KeyboardAssist>(path, "keyboardAssists.json")?.let {
                try {
                    appDb.keyboardAssistsDao.insert(*it.toTypedArray())
                } catch (_: SQLiteConstraintException) {
                }
            }
        }
```

`try/catch` 与异常类型：`app/src/main/java/io/legado/app/help/storage/Restore.kt:252` 的 `                try {`、`:254` 的 `                } catch (_: SQLiteConstraintException) {`，异常类型为 `SQLiteConstraintException`（文件 `:4` 为 `import android.database.sqlite.SQLiteConstraintException`）。

### 6.3 `app/src/main/java/io/legado/app/help/storage/BackupConfig.kt` 里的四处

命令：`grep -n -i 'keyboardassist' app/src/main/java/io/legado/app/help/storage/BackupConfig.kt`

```
87:    private const val dbKeyKeyboardAssists = "keyboardAssists"
99:        dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
```

四处逐一（`nl -ba app/src/main/java/io/legado/app/help/storage/BackupConfig.kt | sed -n '80,150p'`）：

1）`dbKeyKeyboardAssists` 常量（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:80-94`）：

```
    80	    private const val dbKeyRssStar = "rssStar"
    81	    private const val dbKeyReplaceRule = "replaceRule"
    82	    private const val dbKeyReadRecord = "readRecord"
    83	    private const val dbKeySearchHistory = "searchHistory"
    84	    private const val dbKeySourceSub = "sourceSub"
    85	    private const val dbKeyTxtTocRule = "txtTocRule"
    86	    private const val dbKeyHttpTts = "httpTTS"
    87	    private const val dbKeyKeyboardAssists = "keyboardAssists"
    88	    private const val dbKeyDictRule = "dictRule"
    89	    private const val dbKeyHomepageModules = "homepageModules"
    90	    private const val dbKeyHomepageCustomSets = "homepageCustomSets"
    91	    private const val dbKeyHighlightRule = "highlightRule"
    92	    private const val dbKeyHighlightTagRule = "highlightTagRule"
    93	    private const val dbKeyTagGroupRule = "tagGroupRule"
    94	    private const val dbKeyServer = "server"
```

2）`dbIgnoreKeys` 数组里的位置（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:96-102`）：`dbKeyKeyboardAssists` 出现在 `:99`，是数组里第 12 个元素；该数组 `:96` 起、` :102` 的 `)` 收尾。

```
    96	    val dbIgnoreKeys = arrayOf(
    97	        dbKeyBookmark, dbKeyBookGroup, dbKeyBookSource, dbKeyRssSource,
    98	        dbKeyRssStar, dbKeyReplaceRule, dbKeyReadRecord, dbKeySearchHistory,
    99	        dbKeySourceSub, dbKeyTxtTocRule, dbKeyHttpTts, dbKeyKeyboardAssists,
   100	        dbKeyDictRule, dbKeyHomepageModules, dbKeyHomepageCustomSets,
   101	        dbKeyHighlightRule, dbKeyHighlightTagRule, dbKeyTagGroupRule, dbKeyServer
   102	    )
```

3）`dbIgnoreTitle` 里的那一项（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:104-124`）：`:116` 为 `        appCtx.getString(R.string.keyboard_assists),`，是数组第 12 个元素。

```
   104	    val dbIgnoreTitle = arrayOf(
   105	        appCtx.getString(R.string.bookmark),
   106	        appCtx.getString(R.string.book_group),
   107	        appCtx.getString(R.string.book_source),
   108	        appCtx.getString(R.string.rss_source),
   109	        appCtx.getString(R.string.rss_star),
   110	        appCtx.getString(R.string.replace_rule),
   111	        appCtx.getString(R.string.read_record),
   112	        appCtx.getString(R.string.search_history),
   113	        appCtx.getString(R.string.source_sub),
   114	        appCtx.getString(R.string.txt_toc_rule),
   115	        appCtx.getString(R.string.http_tts),
   116	        appCtx.getString(R.string.keyboard_assists),
   117	        appCtx.getString(R.string.dict_rule),
   118	        appCtx.getString(R.string.homepage_modules),
   119	        appCtx.getString(R.string.homepage_custom_sets),
   120	        appCtx.getString(R.string.highlight_rule_config),
   121	        appCtx.getString(R.string.highlight_tag_config),
   122	        appCtx.getString(R.string.tag_group_rules),
   123	        appCtx.getString(R.string.server_config)
   124	    )
   125	
   126	    val backupDbIgnoreKeys = dbIgnoreKeys
   127	    val backupDbIgnoreTitle = dbIgnoreTitle
```

4）`dbIsNotIgnored` 整个函数体（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:129-132`）：

```
   129	    fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean {
   130	        val config = if (isBackup) backupDbIgnoreConfig else dbIgnoreConfig
   131	        return config[key] != true
   132	    }
```

两个配置变量的定义（`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:55-67`）：

```
    55	    private val dbIgnoreConfigPath = FileUtils.getPath(appCtx.filesDir, "dbIgnore.json")
    56	    val dbIgnoreConfig: HashMap<String, Boolean> by lazy {
    57	        val file = FileUtils.createFileIfNotExist(dbIgnoreConfigPath)
    58	        val json = file.readText()
    59	        GSON.fromJsonObject<HashMap<String, Boolean>>(json).getOrNull() ?: hashMapOf()
    60	    }
    61	
    62	    private val backupDbIgnoreConfigPath = FileUtils.getPath(appCtx.filesDir, "backupDbIgnore.json")
    63	    val backupDbIgnoreConfig: HashMap<String, Boolean> by lazy {
    64	        val file = FileUtils.createFileIfNotExist(backupDbIgnoreConfigPath)
    65	        val json = file.readText()
    66	        GSON.fromJsonObject<HashMap<String, Boolean>>(json).getOrNull() ?: hashMapOf()
    67	    }
```

### 6.4 写出侧与恢复侧 `dbIsNotIgnored` 的第二个参数传参事实（只描述代码）

补取命令：`grep -n 'dbIsNotIgnored' app/src/main/java/io/legado/app/help/storage/BackupConfig.kt app/src/main/java/io/legado/app/help/storage/Backup.kt app/src/main/java/io/legado/app/help/storage/Restore.kt`

- 写出侧：`app/src/main/java/io/legado/app/help/storage/Backup.kt:195` 原文 `        if (BackupConfig.dbIsNotIgnored("keyboardAssists", true)) {`，传了第二个实参 `true`。
- 恢复侧：`app/src/main/java/io/legado/app/help/storage/Restore.kt:250` 原文 `        if (BackupConfig.dbIsNotIgnored("keyboardAssists")) {`，没有第二个实参；函数签名 `app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:129` 为 `fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean {`，第二个参数缺省值 `false`。
- 该参数把 `config` 指到哪个变量：`app/src/main/java/io/legado/app/help/storage/BackupConfig.kt:130` 原文 `        val config = if (isBackup) backupDbIgnoreConfig else dbIgnoreConfig`。写出侧传 `true` → `isBackup` 为 `true` → `config` 取 `backupDbIgnoreConfig`（定义见 `BackupConfig.kt:63`）；恢复侧不传 → `isBackup` 取缺省 `false` → `config` 取 `dbIgnoreConfig`（定义见 `BackupConfig.kt:56`）。
- 同文件中其它调用的形式（供并列）：`Backup.kt` 里 `:156`、`:160`、`:163`、`:166`、`:169`、`:172`、`:175`、`:180`、`:183`、`:186`、`:189`、`:198`、`:201`、`:204`、`:211`、`:214`、`:217`、`:220` 全部带 `true`；`Restore.kt` 里 `:156`、`:170`、`:175`、`:189`、`:197`、`:205`、`:213`、`:221`、`:229`、`:237`、`:242`、`:258`、`:263`、`:268`、`:273`、`:278`、`:283`、`:300` 全部不带第二个实参。

---

## 第 7 步：本地现状（HarmonyOS / ArkTS）

工作目录：`/n/HarmonyProjects/legado-with-md3-harmonyos`。

### 7.1 全仓搜键盘辅助，三个口径的原始输出

命令与输出：

```bash
grep -rni 'keyboardassist' --include=*.ets entry/src/main/ets
```
```
entry/src/main/ets/data/BackupRepository.ets:405:    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
entry/src/main/ets/data/BackupRepository.ets:432:    { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
```

```bash
grep -rn '键盘辅助' --include=*.ets entry/src/main/ets
```
输出：空（无行）。

```bash
grep -rn '按键映射' --include=*.ets entry/src/main/ets
```
```
entry/src/main/ets/data/BackupRepository.ets:432:    { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
```

每处命中的完整上下文（前后各 5 行）与「这行在这个文件里是做什么用的」：

**命中 1：`entry/src/main/ets/data/BackupRepository.ets:405`**

`nl -ba entry/src/main/ets/data/BackupRepository.ets | sed -n '400,410p'`：

```
   400	  };
   401	  private static readonly fileNames: string[] = [
   402	    'bookshelf.json', 'bookmark.json', 'bookMarking.json', 'bookGroup.json', 'bookSource.json',
   403	    'rssSources.json', 'rssStar.json', 'replaceRule.json', 'readRecord.json',
   404	    'readRecordDetail.json', 'readRecordSession.json', 'searchHistory.json', 'sourceSub.json',
   405	    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
   406	    'dictRule.json', 'homepageModules.json', 'homepageCustomSets.json', 'highlightRule.json',
   407	    'highlightTagRule.json', 'tagGroupRule.json', 'servers.json', 'directLinkUploadRule.json',
   408	    'readConfig.json', 'shareReadConfig.json', 'themeConfig.json', 'coverRule.json', 'config.xml'
   409	  ];
   410	
```

这行：`fileNames` 数组（声明在 `entry/src/main/ets/data/BackupRepository.ets:401` 的 `  private static readonly fileNames: string[] = [`）里的第 4 个字面元素之一；该行含 4 个字符串字面量，`'keyboardAssists.json'` 是其中第 4 个。

**命中 2：`entry/src/main/ets/data/BackupRepository.ets:432`**

`nl -ba entry/src/main/ets/data/BackupRepository.ets | sed -n '427,437p'`：

```
   427	    { key: 'readRecord', title: '阅读记录与会话', files: ['readRecord.json', 'readRecordDetail.json', 'readRecordSession.json'] },
   428	    { key: 'searchHistory', title: '搜索历史', files: ['searchHistory.json'] },
   429	    { key: 'sourceSub', title: '规则订阅', files: ['sourceSub.json'] },
   430	    { key: 'txtTocRule', title: 'TXT 目录规则', files: ['txtTocRule.json'] },
   431	    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
   432	    { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
   433	    { key: 'dictRule', title: '字典规则', files: ['dictRule.json'] },
   434	    { key: 'homepageModules', title: '首页模块', files: ['homepageModules.json'] },
   435	    { key: 'homepageCustomSets', title: '首页自定义分组', files: ['homepageCustomSets.json'] },
   436	    { key: 'highlightRule', title: '高亮规则', files: ['highlightRule.json'] },
   437	    { key: 'highlightTagRule', title: '高亮标签规则', files: ['highlightTagRule.json'] },
```

这行：`categoryOptions` 数组（声明在 `entry/src/main/ets/data/BackupRepository.ets:411` 的 `  private static readonly categoryOptions: BackupCategoryOption[] = [`）里的一个对象字面量，含 `key`、`title`、`files` 三个字段；`key` 值为 `'keyboardAssists'`，`title` 值为 `'按键映射'`，`files` 为 `['keyboardAssists.json']`。数组声明所在行（补取 `grep -n 'private static readonly'`）：`:401` `  private static readonly fileNames: string[] = [`、`:411` `  private static readonly categoryOptions: BackupCategoryOption[] = [`。

### 7.2 本地建表里有没有这张表

命令：`grep -rn -i 'keyboardassist' entry/src/main/ets/data/`

```
entry/src/main/ets/data/BackupRepository.ets:405:    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
entry/src/main/ets/data/BackupRepository.ets:432:    { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
```

`entry/src/main/ets/data/RdbSchema.ets` 里所有 `static readonly create…` 的清单（命令 `grep -n 'static readonly create' entry/src/main/ets/data/RdbSchema.ets`，共 23 行）：

```
20:  static readonly createBookmarks: string =
33:  static readonly createBookmarksIndex: string =
41:  static readonly createBookMarks: string =
57:  static readonly createBookMarksIndex: string =
65:  static readonly createSearchContentHistory: string =
74:  static readonly createSearchContentHistoryIndex: string =
82:  static readonly createBookGroups: string =
100:  static readonly createReplaceRules: string =
117:  static readonly createReplaceRulesIndex: string =
124:  static readonly createTxtTocRules: string =
141:  static readonly createHighlightRules: string =
183:  static readonly createBookContentProcesses: string =
206:  static readonly createBookContentProcessesIndex1: string =
210:  static readonly createBookContentProcessesIndex2: string =
214:  static readonly createBookContentProcessesIndex3: string =
223:  static readonly createBooks: string =
263:  static readonly createBooksIndexNameAuthor: string =
266:  static readonly createBooksIndexDurChapterTime: string =
276:  static readonly createChapters: string =
300:  static readonly createChaptersIndex: string =
303:  static readonly createChaptersIndexBookUrlIndex: string =
310:  static readonly createReadRecord: string =
321:  static readonly createReadRecordDetail: string =
338:  static readonly createReadRecordSession: string =
```

按常量名一行一个（表名清单）：

```
createBookmarks
createBookmarksIndex
createBookMarks
createBookMarksIndex
createSearchContentHistory
createSearchContentHistoryIndex
createBookGroups
createReplaceRules
createReplaceRulesIndex
createTxtTocRules
createHighlightRules
createBookContentProcesses
createBookContentProcessesIndex1
createBookContentProcessesIndex2
createBookContentProcessesIndex3
createBooks
createBooksIndexNameAuthor
createBooksIndexDurChapterTime
createChapters
createChaptersIndex
createChaptersIndexBookUrlIndex
createReadRecord
createReadRecordDetail
createReadRecordSession
```

这些常量对应的 `CREATE` 语句原文（命令 `grep -n "CREATE " entry/src/main/ets/data/RdbSchema.ets`），13 条 `CREATE TABLE`、10 条 `CREATE INDEX` / `CREATE UNIQUE INDEX`：

```
21:    'CREATE TABLE IF NOT EXISTS bookmarks (' +
34:    'CREATE INDEX IF NOT EXISTS index_bookmarks_bookName_bookAuthor ' +
42:    'CREATE TABLE IF NOT EXISTS book_marks (' +
58:    'CREATE INDEX IF NOT EXISTS index_book_marks_bookUrl_chapterIndex ' +
66:    'CREATE TABLE IF NOT EXISTS search_content_history (' +
75:    'CREATE UNIQUE INDEX IF NOT EXISTS index_search_content_history_bookName_bookAuthor_query ' +
83:    'CREATE TABLE IF NOT EXISTS `book_groups` (' +
101:    'CREATE TABLE IF NOT EXISTS `replace_rules` (' +
118:    'CREATE INDEX IF NOT EXISTS `index_replace_rules_id` ON `replace_rules` (`id`)';
125:    'CREATE TABLE IF NOT EXISTS `txtTocRules` (' +
142:    'CREATE TABLE IF NOT EXISTS `highlightRules` (' +
184:    'CREATE TABLE IF NOT EXISTS `book_content_processes` (' +
207:    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_bookUrl_chapterIndex_enabled_sortOrder` ' +
211:    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_bookUrl_kind` ' +
215:    'CREATE INDEX IF NOT EXISTS `index_book_content_processes_aiArtifactId` ' +
224:    'CREATE TABLE IF NOT EXISTS `books` (' +
264:    'CREATE INDEX IF NOT EXISTS `index_books_name_author` ON `books` (`name`, `author`)';
267:    'CREATE INDEX IF NOT EXISTS `index_books_durChapterTime` ON `books` (`durChapterTime`)';
277:    'CREATE TABLE IF NOT EXISTS `chapters` (' +
301:    'CREATE INDEX IF NOT EXISTS `index_chapters_bookUrl` ON `chapters` (`bookUrl`)';
304:    'CREATE UNIQUE INDEX IF NOT EXISTS `index_chapters_bookUrl_index` ON `chapters` (`bookUrl`, `index`)';
311:    'CREATE TABLE IF NOT EXISTS `readRecord` (' +
322:    'CREATE TABLE IF NOT EXISTS `readRecordDetail` (' +
339:    'CREATE TABLE IF NOT EXISTS `readRecordSession` (' +
```

13 张表名一行一个：`bookmarks`、`book_marks`、`search_content_history`、`book_groups`、`replace_rules`、`txtTocRules`、`highlightRules`、`book_content_processes`、`books`、`chapters`、`readRecord`、`readRecordDetail`、`readRecordSession`。清单里没有 `keyboardAssists` 或 `KeyboardAssist` 字样；`grep -rn -i 'keyboardassist' entry/src/main/ets/data/` 的两条命中都在 `BackupRepository.ets`，不在 `RdbSchema.ets`。

### 7.3 `entry/src/main/ets/data/BackupRepository.ets` 里的三件事

**（a）`fileNames` 清单里 `'keyboardAssists.json'` 那一行及前后各两行**（`nl -ba ... | sed -n '403,407p'`）：

```
   403	    'rssSources.json', 'rssStar.json', 'replaceRule.json', 'readRecord.json',
   404	    'readRecordDetail.json', 'readRecordSession.json', 'searchHistory.json', 'sourceSub.json',
   405	    'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
   406	    'dictRule.json', 'homepageModules.json', 'homepageCustomSets.json', 'highlightRule.json',
   407	    'highlightTagRule.json', 'tagGroupRule.json', 'servers.json', 'directLinkUploadRule.json',
```

**（b）分类项数组里 `{ key: 'keyboardAssists', … }` 那一条及前后各一条**（`nl -ba ... | sed -n '431,433p'`）：

```
   431	    { key: 'httpTTS', title: '在线朗读源与音色', files: ['httpTTS.json', 'httpTtsVoices.json'] },
   432	    { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
   433	    { key: 'dictRule', title: '字典规则', files: ['dictRule.json'] },
```

**（c）写出侧全部 `if (!ignoredCategories.includes(` 的出现位置**（命令 `grep -n 'if (!ignoredCategories.includes(' entry/src/main/ets/data/BackupRepository.ets`，共 13 处，`文件:行` + 该行原文）：

```
575:      if (!ignoredCategories.includes('bookGroup')) {
579:      if (!ignoredCategories.includes('readConfig')) {
610:      if (!ignoredCategories.includes('bookshelfLayout')) {
655:      if (!ignoredCategories.includes('replaceRule')) {
660:      if (!ignoredCategories.includes('txtTocRule')) {
667:      if (!ignoredCategories.includes('highlightRule')) {
675:      if (!ignoredCategories.includes('bookmark')) {
684:      if (!ignoredCategories.includes('readConfig')) {
808:      if (!ignoredCategories.includes('coverConfig')) {
816:      if (!ignoredCategories.includes('themeConfig')) {
837:      if (!ignoredCategories.includes('themeMode')) {
847:      if (!ignoredCategories.includes('themeConfig')) {
1940:        if (!ignoredCategories.includes('bookGroup')) {
```

这里面有没有 `keyboardAssists`：13 行逐字看，实参依次为 `bookGroup`、`readConfig`、`bookshelfLayout`、`replaceRule`、`txtTocRule`、`highlightRule`、`bookmark`、`readConfig`、`coverConfig`、`themeConfig`、`themeMode`、`themeConfig`、`bookGroup`，没有 `keyboardAssists`。

（附加：同文件里 `ignoredCategories.includes` 的其它形式，命令 `grep -n 'ignoredCategories.includes'`，共 21 处；除上面 13 处 `if (!` 外还有 `:498` `    if (ignoredCategories.includes('themeMode')) { return undefined; }`、`:560` `      const ignoreLocalBook = ignoredCategories.includes('localBook');`、`:998` `        if (ignoredCategories.includes('localBook')) {`、`:1388` `    if (ignoredCategories.includes('bookshelfLayout')) {`、`:1435` `    if (ignoredCategories.includes('coverConfig')) {`、`:1466` `    if (ignoredCategories.includes('themeConfig')) { return current; }`、`:1489` `    if (ignoredCategories.includes('readConfig')) { return current; }`、`:1879` `    if (ignoredCategories.includes('localBook')) {`、`:2103` `      if (entry.name === 'bookshelf.json' && ignoredCategories.includes('localBook')) {`，实参里也没有 `keyboardAssists`。）

### 7.4 恢复侧：所有按文件名分支的地方

命令：`grep -n -e "name ===" -e "switch" -e "case '" entry/src/main/ets/data/BackupRepository.ets`

`switch` / `case '` 无命中行；`name ===` 的全部命中（逐行列出分支到的文件名与行号）：

| 行号 | 该行原文 | 分支到的文件名 |
| --- | --- | --- |
| `462` | `      if (name === undefined \|\| !BackupRepository.isSafeRootEntry(name)) { continue; }` | `undefined`（非文件名） |
| `926` | `        if (entry !== undefined && entry.name === 'bookshelf.json') {` | `bookshelf.json` |
| `993` | `      if (entry.name === 'bookshelf.json') {` | `bookshelf.json` |
| `1012` | `      if (entry.name === 'config.xml') {` | `config.xml` |
| `1023` | `      if (entry.name === 'bookGroup.json') {` | `bookGroup.json` |
| `1033` | `      if (entry.name === 'replaceRule.json') {` | `replaceRule.json` |
| `1050` | `      if (entry.name === 'txtTocRule.json') {` | `txtTocRule.json` |
| `1064` | `      if (entry.name === 'highlightRule.json') {` | `highlightRule.json` |
| `1078` | `      if (entry.name === 'bookmark.json' \|\| entry.name === 'bookMarking.json') {` | `bookmark.json`、`bookMarking.json` |
| `1090` | `        if (entry.name === 'bookmark.json') {` | `bookmark.json` |
| `1101` | `      if (entry.name === THEME_CONFIG_FILE_NAME) {` | 常量 `THEME_CONFIG_FILE_NAME` |
| `2075` | `      if (name === undefined \|\| !BackupRepository.isSafeRootEntry(name)) { continue; }` | `undefined`（非文件名） |
| `2084` | `        } else if (name === 'config.xml' && size <= BackupRepository.maximumJsonTextBytes) {` | `config.xml` |
| `2103` | `      if (entry.name === 'bookshelf.json' && ignoredCategories.includes('localBook')) {` | `bookshelf.json` |
| `2110` | `      if (entry.name === 'config.xml') {` | `config.xml` |
| `2180` | `      if (name === undefined \|\| !BackupRepository.isSafeRootEntry(name) \|\|` | `undefined`（非文件名） |
| `2186` | `        if (name === 'bookshelf.json' && ignored.includes('localBook')) {` | `bookshelf.json` |
| `2189` | `        } else if (name === 'config.xml') {` | `config.xml` |

有没有 `keyboardAssists.json`：上表 18 行里没有一处 `=== 'keyboardAssists.json'`；`switch` / `case '` 也无命中行。

恢复主循环的兜底分支原文（所有具名 `if` 之后，`entry/src/main/ets/data/BackupRepository.ets:1114-1117`，`nl -ba`）：

```
  1114	      }
  1115	      await fileIo.copyFile(sourcePath, targetPath);
  1116	      preservedEntryCount += 1;
  1117	    }
```

主循环开头原文（`entry/src/main/ets/data/BackupRepository.ets:985-993`）：

```
   985	    let pendingBookmarks: ReaderBookmark[] | undefined = undefined;
   986	    let pendingMarkings: ReaderMarking[] | undefined = undefined;
   987	    const bookmarkOutcome: BookmarkImportOutcome = { added: 0, updated: 0, skipped: 0 };
   988	    for (let index = 0; index < entries.length; index++) {
   989	      const entry = entries[index];
   990	      if (entry === undefined || BackupRepository.isIgnored(entry.name, ignoredCategories)) { continue; }
   991	      const sourcePath = `${selection.stagingDirectory}/${entry.name}`;
   992	      const targetPath = `${targetDirectory}/${entry.name}`;
   993	      if (entry.name === 'bookshelf.json') {
```

保留条目写出侧的兜底 `else` 原文（`entry/src/main/ets/data/BackupRepository.ets:2185-2194`）：

```
  2185	        if (!fileIo.lstatSync(sourcePath).isFile()) { continue; }
  2186	        if (name === 'bookshelf.json' && ignored.includes('localBook')) {
  2187	          const remaining = BackupRepository.filterLocalBooks(fileIo.readTextSync(sourcePath));
  2188	          if (remaining.length > 2) { BackupRepository.writeTextFile(targetPath, remaining); }
  2189	        } else if (name === 'config.xml') {
  2190	          const content = BackupRepository.filterAndroidConfigXml(fileIo.readTextSync(sourcePath), ignored);
  2191	          BackupRepository.writeTextFile(targetPath, content);
  2192	        } else {
  2193	          await fileIo.copyFile(sourcePath, targetPath);
  2194	        }
```

预览/摘要侧的兜底原文（`entry/src/main/ets/data/BackupRepository.ets:2110-2116`）：

```
  2110	      if (entry.name === 'config.xml') {
  2111	        const source = fileIo.readTextSync(`${selection.stagingDirectory}/${entry.name}`);
  2112	        const filtered = BackupRepository.filterAndroidConfigXml(source, ignoredCategories);
  2113	        entries.push({ name: entry.name, recordCount: BackupRepository.countXmlEntries(filtered), byteSize: filtered.length });
  2114	      } else {
  2115	        entries.push(entry);
  2116	      }
```

### 7.5 本地用「键盘」「键位」「快捷」等中文串的命中

命令：

```bash
grep -rn -e '键盘' -e '键位' -e '快捷键' --include=*.ets entry/src/main/ets | head -40
```

输出（1 行）：

```
entry/src/main/ets/pages/ProfileSubPages.ets:812:      // 「清空」「试跑」放在标题栏里：键盘弹出时半模态面板被压到很矮，
```

命中处上下文（`nl -ba entry/src/main/ets/pages/ProfileSubPages.ets | sed -n '807,817p'`）：

```
   807	  }
   808	
   809	  @Builder
   810	  private RuleTestSheet() {
   811	    Column() {
   812	      // 「清空」「试跑」放在标题栏里：键盘弹出时半模态面板被压到很矮，
   813	      // 只有标题栏始终可见，放在底部或滚动区内都会被裁掉点不到。
   814	      Row() {
   815	        Text('测试规则').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
   816	        Text('清空').fontSize(15).fontColor(this.themeColorTextTertiary).margin({ right: 18 })
   817	          .onClick(() => { this.testSource = ''; this.clearRuleTest(); })
```

命中处的上下文（只描述，按任务要求）：这一行是 `entry/src/main/ets/pages/ProfileSubPages.ets:810` 起的 `  private RuleTestSheet() {`（`:809` 为 `  @Builder`）函数体内、`:811` `    Column() {` 之后的两行注释之一；`:815` 为 `Text('测试规则')`；注释内容讲「键盘弹出时半模态面板被压到很矮」。`键位` 与 `快捷键` 在该命令下无其它命中行。

### 7.6 三个问题的明确是/否

- 「本地有没有这张表」：**否**。`grep -rn -i 'keyboardassist' entry/src/main/ets/data/` 的两条命中都在 `entry/src/main/ets/data/BackupRepository.ets`；`entry/src/main/ets/data/RdbSchema.ets` 的 23 个 `static readonly create…` 常量对应的 13 条 `CREATE TABLE` 语句里没有 `keyboardAssists` 表名（7.2 节列全）。
- 「写出侧有没有它」：**否**。`grep -n 'if (!ignoredCategories.includes(' entry/src/main/ets/data/BackupRepository.ets` 的 13 处、以及 `grep -n 'ignoredCategories.includes'` 的其余 8 处，实参里都没有 `keyboardAssists`（7.3 节列全）；该类别在写出侧出现的位置是 `fileNames` 数组 `BackupRepository.ets:405` 与 `categoryOptions` 数组 `BackupRepository.ets:432`。
- 「恢复侧有没有它」：**否**。`grep -n -e "name ===" -e "switch" -e "case '" entry/src/main/ets/data/BackupRepository.ets` 的 18 行 `name ===` 与 0 行 `switch`/`case '` 里没有 `=== 'keyboardAssists.json'`（7.4 节列全）；未被具名分支匹配的条目落在 `BackupRepository.ets:1115` 的 `      await fileIo.copyFile(sourcePath, targetPath);`。

---

## 第 8 步：样本备份里的实际数据

样本目录：`N:\HarmonyProjects\测试\backup2026-10-22\`，MSYS 路径 `/n/HarmonyProjects/测试/backup2026-10-22/`。

### 8.1 `ls -l`

命令：`ls -l /n/HarmonyProjects/测试/backup2026-10-22/keyboardAssists.json`

```
-rw-r--r-- 1 Frigirea 197609 2578 Oct 22 09:44 /n/HarmonyProjects/测试/backup2026-10-22/keyboardAssists.json
```

（`wc -c /n/HarmonyProjects/测试/backup2026-10-22/keyboardAssists.json` = 2578；`nl -ba ... | tail -12` 显示末行为 194 行 `]`。）

### 8.2 python 读结构（输出写进文件再读）

命令：

```bash
cd /n/HarmonyProjects && PYTHONIOENCODING=utf-8 python -c "
import json
d=json.load(open('测试/backup2026-10-22/keyboardAssists.json',encoding='utf-8'))
print('count',len(d))
print('fields',sorted({k for x in d for k in x}))
print('types',sorted({x.get('type') for x in d}))
print('serialNos',[x.get('serialNo') for x in d])
" > tmp/kb_sample.out 2>&1
cat tmp/kb_sample.out
```

`cat tmp/kb_sample.out` 输出：

```
count 32
fields ['key', 'serialNo', 'type', 'value']
types [0]
serialNos [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]
```

与第 5 步资产的结构并列（两边原文）：

```
资产: fields ['key', 'serialNo', 'value']        types [None]      # app/src/main/assets/defaultData/keyboardAssists.json
样本: fields ['key', 'serialNo', 'type', 'value'] types [0]         # 测试/backup2026-10-22/keyboardAssists.json
```

资产 32 条无 `type` 字段，样本 32 条有 `type` 字段且值全为 0；资产 `type` 的默认值来自 `app/src/main/java/io/legado/app/data/entities/KeyboardAssist.kt:12-13` 的 `@ColumnInfo(defaultValue = "0")` / `var type: Int = 0,`（原文见 5.5）。

### 8.3 样本文件前 20 行原文（`nl -ba ... | head -20`）

```
     1	[
     2	  {
     3	    "key": "@css:",
     4	    "serialNo": 0,
     5	    "type": 0,
     6	    "value": "@css:"
     7	  },
     8	  {
     9	    "key": "<js>",
    10	    "serialNo": 1,
    11	    "type": 0,
    12	    "value": "<js></js>"
    13	  },
     14	  {
    15	    "key": "{{}}",
    16	    "serialNo": 2,
    17	    "type": 0,
    18	    "value": "{{}}"
    19	  },
     20	  {
```

### 8.4 样本的 32 条与第 5 步资产里的 32 条逐条对照（key）

命令（写进 `tmp/kb_compare.out` 再 `cat`）：

```bash
cd /n/HarmonyProjects && PYTHONIOENCODING=utf-8 python -c "
import json
a=json.load(open('legado-with-MD3/app/src/main/assets/defaultData/keyboardAssists.json',encoding='utf-8'))
s=json.load(open('测试/backup2026-10-22/keyboardAssists.json',encoding='utf-8'))
am={x.get('serialNo'):x for x in a}
sm={x.get('serialNo'):x for x in s}
for n in sorted(set(am)|set(sm)):
    ak=am.get(n,{}).get('key'); sk=sm.get(n,{}).get('key')
    print(n,'|',repr(ak),'|',repr(sk),'|','Y' if ak==sk else 'N')
" > tmp/kb_compare.out 2>&1
cat tmp/kb_compare.out
```

`cat tmp/kb_compare.out` 输出（表头为本报告所加；`Y` = 原输出中表示一致）：

| serialNo | 资产里的 key | 样本里的 key | 是否一致 |
| --- | --- | --- | --- |
| 0 | `'@css:'` | `'@css:'` | 一致（Y） |
| 1 | `'<js>'` | `'<js>'` | 一致（Y） |
| 2 | `'{{}}'` | `'{{}}'` | 一致（Y） |
| 3 | `'##'` | `'##'` | 一致（Y） |
| 4 | `'&&'` | `'&&'` | 一致（Y） |
| 5 | `'%%'` | `'%%'` | 一致（Y） |
| 6 | `'\|\|'` | `'\|\|'` | 一致（Y） |
| 7 | `'//'` | `'//'` | 一致（Y） |
| 8 | `'\\'` | `'\\'` | 一致（Y） |
| 9 | `'$.'` | `'$.'` | 一致（Y） |
| 10 | `'@'` | `'@'` | 一致（Y） |
| 11 | `':'` | `':'` | 一致（Y） |
| 12 | `'class'` | `'class'` | 一致（Y） |
| 13 | `'text'` | `'text'` | 一致（Y） |
| 14 | `'href'` | `'href'` | 一致（Y） |
| 15 | `'textNodes'` | `'textNodes'` | 一致（Y） |
| 16 | `'ownText'` | `'ownText'` | 一致（Y） |
| 17 | `'all'` | `'all'` | 一致（Y） |
| 18 | `'html'` | `'html'` | 一致（Y） |
| 19 | `'['` | `'['` | 一致（Y） |
| 20 | `']'` | `']'` | 一致（Y） |
| 21 | `'<'` | `'<'` | 一致（Y） |
| 22 | `'>'` | `'>'` | 一致（Y） |
| 23 | `'#'` | `'#'` | 一致（Y） |
| 24 | `'!'` | `'!'` | 一致（Y） |
| 25 | `'.'` | `'.'` | 一致（Y） |
| 26 | `'+'` | `'+'` | 一致（Y） |
| 27 | `'-'` | `'-'` | 一致（Y） |
| 28 | `'*'` | `'*'` | 一致（Y） |
| 29 | `'/'` | `'/'` | 一致（Y） |
| 30 | `'='` | `'='` | 一致（Y） |
| 31 | `'useWebView'` | `'useWebView'` | 一致（Y） |

`cat tmp/kb_compare.out` 逐行原输出（一字不改，供上表核对）：

```
0 | '@css:' | '@css:' | Y
1 | '<js>' | '<js>' | Y
2 | '{{}}' | '{{}}' | Y
3 | '##' | '##' | Y
4 | '&&' | '&&' | Y
5 | '%%' | '%%' | Y
6 | '||' | '||' | Y
7 | '//' | '//' | Y
8 | '\\' | '\\' | Y
9 | '$.' | '$.' | Y
10 | '@' | '@' | Y
11 | ':' | ':' | Y
12 | 'class' | 'class' | Y
13 | 'text' | 'text' | Y
14 | 'href' | 'href' | Y
15 | 'textNodes' | 'textNodes' | Y
16 | 'ownText' | 'ownText' | Y
17 | 'all' | 'all' | Y
18 | 'html' | 'html' | Y
19 | '[' | '[' | Y
20 | ']' | ']' | Y
21 | '<' | '<' | Y
22 | '>' | '>' | Y
23 | '#' | '#' | Y
24 | '!' | '!' | Y
25 | '.' | '.' | Y
26 | '+' | '+' | Y
27 | '-' | '-' | Y
28 | '*' | '*' | Y
29 | '/' | '/' | Y
30 | '=' | '=' | Y
31 | 'useWebView' | 'useWebView' | Y
```

32 行全部为 `Y`。

### 8.5 附加：`value` 逐条对照（发现两边不一致，把两边原文并列）

命令（写进 `tmp/kb_valuecmp.out` 再 `cat`）：

```bash
cd /n/HarmonyProjects && PYTHONIOENCODING=utf-8 python -c "
import json
a=json.load(open('legado-with-MD3/app/src/main/assets/defaultData/keyboardAssists.json',encoding='utf-8'))
s=json.load(open('测试/backup2026-10-22/keyboardAssists.json',encoding='utf-8'))
am={x.get('serialNo'):x for x in a}
sm={x.get('serialNo'):x for x in s}
for n in sorted(set(am)|set(sm)):
    av=am.get(n,{}).get('value'); sv=sm.get(n,{}).get('value')
    print(n,'|',repr(av),'|',repr(sv),'|','Y' if av==sv else 'N')
" > tmp/kb_valuecmp.out 2>&1
cat tmp/kb_valuecmp.out
```

`cat tmp/kb_valuecmp.out` 输出：

```
0 | '@css:' | '@css:' | Y
1 | '<js></js>' | '<js></js>' | Y
2 | '{{}}' | '{{}}' | Y
3 | '##' | '##' | Y
4 | '&&' | '&&' | Y
5 | '%%' | '%%' | Y
6 | '||' | '||' | Y
7 | '//' | '//' | Y
8 | '\\' | '\\' | Y
9 | '$.' | '$.' | Y
10 | '@' | '@' | Y
11 | ':' | ':' | Y
12 | 'class' | 'class' | Y
13 | 'text' | 'text' | Y
14 | 'href' | 'href' | Y
15 | 'textNodes' | 'textNodes' | Y
16 | 'ownText' | 'ownText' | Y
17 | 'all' | 'all' | Y
18 | 'html' | 'html' | Y
19 | '[' | '[' | Y
20 | ']' | ']' | Y
21 | '<' | '<' | Y
22 | '>' | '>' | Y
23 | '#' | '#' | Y
24 | '!' | '!' | Y
25 | '.' | '.' | Y
26 | '+' | '+' | Y
27 | '-' | '-' | Y
28 | '*' | '*' | Y
29 | '/' | '/' | Y
30 | '=' | '=' | Y
31 | ',{"webView": true}' | "{'webView': true}" | N
```

`serialNo 31` 两边 `value` 原文并列（不改写、不省略）：

资产 `app/src/main/assets/defaultData/keyboardAssists.json:158-160`：

```
   158	    "key": "useWebView",
   159	    "value": ",{\"webView\": true}",
   160	    "serialNo": 31
```

样本 `/n/HarmonyProjects/测试/backup2026-10-22/keyboardAssists.json:189-192`（命令 `nl -ba ... | tail -12` 与 `grep -n -A6 -B2 'useWebView' ...`）：

```
   189	    "key": "useWebView",
   190	    "serialNo": 31,
   191	    "type": 0,
   192	    "value": "{'webView': true}"
```

`grep -n -A6 -B2 'useWebView' /n/HarmonyProjects/测试/backup2026-10-22/keyboardAssists.json` 输出：

```
187-  },
188-  {
189:    "key": "useWebView",
190-    "serialNo": 31,
191-    "type": 0,
192-    "value": "{'webView': true}"
193-  }
194-]
```

---

## 第 9 步：文档里怎么记的（原文并列，不判谁对）

以下命令与行号均在本地仓库 `/n/HarmonyProjects/legado-with-md3-harmonyos` 下取。

### 9.1 `docs/parity/KEYWORDS.md:48` 与 `:179`

命令：`nl -ba docs/parity/KEYWORDS.md | sed -n '48p;179p'`

```
    48	| `keyboardAssists` | `KeyboardAssist\|"keyboardAssists"` | 8 | `data/entities/KeyboardAssist.kt` |
   179	| `rssStar` | 14 | 15 | `keyboardAssists` | 7 | 8 |
```

### 9.2 `docs/parity/STATUS.md:63` 与解释「✗」取值的那几段

命令：`nl -ba docs/parity/STATUS.md | sed -n '63p'`：

```
    63	| `keyboardAssists` | `keyboardAssists.json` | ✗ | ✗ | ? | **零行** |
```

`grep -n '✗' docs/parity/STATUS.md | head` 定位后，取值图例段与解释段（`nl -ba docs/parity/STATUS.md | sed -n '30,45p'`）：

```
    30	3. **忽略项**：上游该类的 `dbIsNotIgnored` 开关在本地有对应语义，至少在恢复时能跳过。
    31	
    32	## 取值
    33	
    34	| 记号 | 含义 |
    35	| --- | --- |
    36	| `✓` | 该类**有具名映射链路**，数据落原生功能；不表示该类全部键/字段都接了，键级明细看 [Android ZIP 备份兼容](../../../../../BACKUP-RESTORE.md) 的 28 类清单 |
    37	| `✗` | 该类**完全没有映射**，ZIP 条目仅由 `copyPreservedEntries` 原样归档，不进原生功能 |
    38	| `—` | 不适用，理由必写（通常是[项目队列](../../../../../PROJECT.md)的范围之外） |
    39	| `?` | 未盘，尚未逐个文件核对 |
    40	
    41	**本表是骨架，不是盘点结论。** 状态依据来自 2026-10-30（r287）对 `entry/src/main/ets/data/BackupRepository.ets` 的代码核实：恢复侧具名分支只有 8 个 `entry.name ===` 判断（`bookshelf.json`、`config.xml`、`bookGroup.json`、`replaceRule.json`、`txtTocRule.json`、`highlightRule.json`、`bookmark.json`、`bookMarking.json`），对应 7 个类别；其余全部走 `copyPreservedEntries` 原样归档。
    42	
    43	本次核实把原先 4 个 `?`（`themeMode`、`showRss`、`threadCount`、`mangaConfig`）全部落定为 `✗`：`config.xml` 写出侧只 upsert 三段（`bookshelfLayout` 9 键、`readConfig` 阅读外观、`themeConfig` 护眼 6 键），读入侧 46 键，这 4 类的键既不在写出列表也不在读入列表。**「读」列的 `✗` 表示该类的 ZIP 条目恢复时不进原生功能，但条目本身仍会被原样归档**——归档不等于支持。
    44	
    45	逐类的「本地有无原生页面」需要另看 [Android ZIP 备份兼容](../../../../../BACKUP-RESTORE.md) 的 28 类清单，那里有样本条数与本地页面状态；本表只管 ZIP 读写通不通。
```

`docs/parity/STATUS.md:96` 的解释段（`nl -ba docs/parity/STATUS.md | sed -n '90,100p'`）：

```
    90	| `:742` | `bookGroup.json` | `BookGroupRepository.importAndroidFile` |
    91	| `:752` | `replaceRule.json` | `ReplaceRuleImporter.parse` → `ReplaceRuleRepository.importRules` |
    92	| `:769` | `txtTocRule.json` | `TxtTocRuleImporter` → `TxtTocRuleRepository` |
    93	| `:783` | `highlightRule.json` | `ReaderHighlightRuleRepository`（合并语义，见[备份恢复](../../../../../BACKUP-RESTORE.md)） |
    94	| `:797` | `bookmark.json`、`bookMarking.json` | `ReaderBookmarkImporter.mergeBookmarks` / `mergeMarkings`，两份合并完再统一落盘 |
    95	
    96	其余条目走 `:822` 的兜底 `fileIo.copyFile`，只进保留目录，不落原生仓储。因此 `readRecord`、`searchHistory`、`keyboardAssists`、`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightTagRule`、`tagGroupRule`、`coverConfig` 判 `✗`，不是「没查」，而是「查过、确认未接」。
    97	
    98	### 判 `—` 的六类
    99	
   100	`bookSource`、`rssSource`、`rssStar`、`sourceSub`、`httpTTS`、`server` 判不适用，理由统一：在线书源抓取、RSS 拉取、TTS 服务、WebDAV 在[项目队列](../../../../../PROJECT.md)的「范围之外」，明确写了「不因出现在页面或备份归档中而视为已实现」。这些条目仍会被原样归档（`copyPreservedEntries`），但**归档保留不等于功能兼容**。
```

### 9.3 `docs/BACKUP-RESTORE.md` 里出现 `keyboardAssists` 的每一行

命令：`grep -n 'keyboardAssists' docs/BACKUP-RESTORE.md` 定位；`nl -ba docs/BACKUP-RESTORE.md | sed -n '36p;138p;154p;178p;250p'` 取原文：

```
    36	| `rssSources.json` | 28 | `keyboardAssists.json` | 32 |
   138	| 21 | `keyboardAssists` | 键盘辅助 | `keyboardAssists.json` | 32 | **无**（`grep keyboardAssists` 零命中） | **仅归档** | 安全兼容；键位业务候选 |
   154	| 仅归档 | **14** | `bookSource`、`rssSource`、`rssStar`、`readRecord`、`searchHistory`、`sourceSub`、`httpTTS`、`keyboardAssists`、`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightTagRule`、`tagGroupRule`、`server` |
   178	| 键盘辅助映射 | `keyboardAssists` 键盘辅助 |
   250	[ZIP 兼容总账](../../../../STATUS.md) 的「涉及行」列有 16 类标为**零行**（`rssSource`、`rssStar`、`replaceRule`、`searchHistory`、`sourceSub`、`txtTocRule`、`httpTTS`、`keyboardAssists`、`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightRule`、`server`、`themeMode`、`showRss`、`mangaConfig`）。`bookmark` 与 `themeConfig` 虽在 [书籍总账](../../../../BOOKSHELF.md) 里零行，但分别归 [书签对照](../../../../ZIP-BOOKMARK.md) A–E 与 [阅读配置总账](../../../../READER-CONFIG.md) F，不算零行；`coverConfig` 在 r330 建表后也已离开这份清单（[封面设置总账](../../../../ZIP-COVER.md) 66 行）。
```

### 9.4 `docs/e-reference/BACKUP-RESTORE.md:40`

命令：`nl -ba docs/e-reference/BACKUP-RESTORE.md | sed -n '40p'`

```
    40	| 键盘辅助映射 | `keyboardAssists.json`，32 | 未发现与 Android 键位映射等价的原生功能 | **未接入**：归档保留 | 安全兼容；键位业务候选 |
```

（同文件 `:36-42` 区段见补取输出；本报告只按任务要求贴 `:40` 一行。）

### 9.5 `docs/history/migration-snapshots/` 里提到 `keyboardAssists.json` 的每一处

命令：`grep -rn 'keyboardAssists' docs/history/migration-snapshots/`，三份快照各一处，逐行原文（不截断）：

`docs/history/migration-snapshots/MIGRATION-2026-10-22.md:186`：

```
- 主要数据量：`bookshelf.json` 658 条（按 Android BookType 本地位统计 206 条本地书籍元数据）；`bookmark.json` 344；`bookSource.json` 904；`rssSources.json` 28；`replaceRule.json` 40；`readRecord.json` 575、`readRecordDetail.json` 313、`readRecordSession.json` 39,376；`searchHistory.json` 737；`bookGroup.json` 28；`txtTocRule.json` 40；`dictRule.json` 28；`keyboardAssists.json` 32；另含 TTS、主题、阅读配置和 `config.xml`。缺少部分当前 Android 导出可选条目；由于旧包无 manifest，单凭缺项不能判断其为空、被忽略还是由不同版本导出。
```

`docs/history/migration-snapshots/MIGRATION-2026-10-23-before-P1-visual.md:204`：

```
`D:/Backup/Downloads/backup2026-10-22.zip` 已再次只读检查：21 个根 JSON/XML 条目，压缩总量约 3.05 MB，解压 18,766,610 字节；ZIP CRC 全部通过，无版本 manifest。只读取结构和字段名，没有提取用户数据或执行规则脚本。主要条目：`bookshelf.json` 658 本、`bookmark.json` 344 条、`bookGroup.json` 28 组、`bookSource.json` 904 个书源、`rssSources.json` 28 个 RSS 源、`replaceRule.json` 40 条、`readRecord.json` 575 条、`readRecordDetail.json` 313 条、`readRecordSession.json` 39,376 条、`searchHistory.json` 737 条、`txtTocRule.json` 40 条、`dictRule.json` 28 条、`readConfig.json` 12 套、`themeConfig.json` 8 项、`keyboardAssists.json` 32 项，以及 TTS/首页配置和 `config.xml`。`servers.json` 无法按 JSON 解析，迁移时应跳过并单独报告。书源字段含请求头、登录脚本与规则；阅读历史含设备标识/时长，均属于敏感数据。
```

`docs/history/migration-snapshots/MIGRATION-2026-10-24-before-modular.md:258`：

```
`D:/Backup/Downloads/backup2026-10-22.zip` 已再次只读检查：21 个根 JSON/XML 条目，压缩总量约 3.05 MB，解压 18,766,610 字节；ZIP CRC 全部通过，无版本 manifest。只读取结构和字段名，没有提取用户数据或执行规则脚本。主要条目：`bookshelf.json` 658 本、`bookmark.json` 344 条、`bookGroup.json` 28 组、`bookSource.json` 904 个书源、`rssSources.json` 28 个 RSS 源、`replaceRule.json` 40 条、`readRecord.json` 575 条、`readRecordDetail.json` 313 条、`readRecordSession.json` 39,376 条、`searchHistory.json` 737 条、`txtTocRule.json` 40 条、`dictRule.json` 28 条、`readConfig.json` 12 套、`themeConfig.json` 8 项、`keyboardAssists.json` 32 项，以及 TTS/首页配置和 `config.xml`。`servers.json` 无法按 JSON 解析，迁移时应跳过并单独报告。书源字段含请求头、登录脚本与规则；阅读历史含设备标识/时长，均属于敏感数据。
```

### 9.6 两个小问题（只给事实）

**问题一：这 5 份文档对「本地现状」的措辞分别是什么，三者说法是否一致**

5 份文档各自的原句摘出（附行号）：

- `docs/parity/KEYWORDS.md:48`：`| `keyboardAssists` | `KeyboardAssist\|"keyboardAssists"` | 8 | `data/entities/KeyboardAssist.kt` |`；`docs/parity/KEYWORDS.md:179`：`| `rssStar` | 14 | 15 | `keyboardAssists` | 7 | 8 |`。这两行记的是上游关键词命中数与复算记录（8、7→8），没有写本地现状。
- `docs/parity/STATUS.md:63`：`| `keyboardAssists` | `keyboardAssists.json` | ✗ | ✗ | ? | **零行** |`；其中「涉及行」列原字为 `**零行**`。另 `docs/parity/STATUS.md:96` 写「不是「没查」，而是「查过、确认未接」」，`docs/parity/STATUS.md:43` 写「**「读」列的 `✗` 表示该类的 ZIP 条目恢复时不进原生功能，但条目本身仍会被原样归档**——归档不等于支持」。
- `docs/BACKUP-RESTORE.md:138`：`| 21 | `keyboardAssists` | 键盘辅助 | `keyboardAssists.json` | 32 | **无**（`grep keyboardAssists` 零命中） | **仅归档** | 安全兼容；键位业务候选 |`；本地页面状态列原字为 `**无**（`grep keyboardAssists` 零命中）`，处理方式列原字为 `**仅归档**`。
- `docs/e-reference/BACKUP-RESTORE.md:40`：`| 键盘辅助映射 | `keyboardAssists.json`，32 | 未发现与 Android 键位映射等价的原生功能 | **未接入**：归档保留 | 安全兼容；键位业务候选 |`；本地现状列原字为 `**未接入**：归档保留`。
- `docs/history/migration-snapshots/MIGRATION-2026-10-22.md:186`、`MIGRATION-2026-10-23-before-P1-visual.md:204`、`MIGRATION-2026-10-24-before-modular.md:258`：三处原字都是 `keyboardAssists.json` 32 / 32 项，记的是样本备份里该文件的条数，没有写本地现状。

三个写了本地现状的措辞，逐字：

```
docs/BACKUP-RESTORE.md:138        **无**（`grep keyboardAssists` 零命中）   /  **仅归档**
docs/e-reference/BACKUP-RESTORE.md:40  **未接入**：归档保留
docs/parity/STATUS.md:63          **零行**
```

三者说法：**不一致**。差在的字：第一处是 `**无**（`grep keyboardAssists` 零命中）` 与 `**仅归档**`（共 2 个单元格），第二处是 `**未接入**：归档保留`，第三处是 `**零行**`；三处没有一处字面相同，差别分别是「无 + 零命中 / 仅归档」对「未接入 + 归档保留」对「零行」。以上只列字面，不判哪句对。

**问题二：`docs/parity/` 下有没有任何一份表里有键盘辅助的行**

命令：`grep -rn 'keyboardAssist' docs/parity/`（全部命中，`文件:行` + 原文）：

```
docs/parity/BOOKSHELF.md:558:按 `ZIP 类别` 列汇总（含跨类重复计数）：`localBook` 105 行、`—` 101 行、`bookshelfLayout` 53 行、`bookGroup` 38 行、`readRecord` 28 行、`bookSource` 24 行、`不备份` 7 行、`tagGroupRule` 4 行、`readConfig` 2 行、`threadCount` 1 行、`highlightTagRule` 1 行。E 块 13 行全部落 `—`（备份流程本身不受任何类别的忽略开关控制），F 块 7 行全部落 `localBook`。**28 类里有 19 类在本表零行**（`bookmark`、`rssSource`、`rssStar`、`sourceSub`、`homepageModules`、`homepageCustomSets`、`server`、`httpTTS`、`keyboardAssists`、`dictRule`、`highlightRule`、`themeMode`、`themeConfig`、`coverConfig`、`showRss`、`mangaConfig`、`txtTocRule`、`replaceRule`、`searchHistory`），其中 `bookmark` 归 [书签对照](../../../../ZIP-BOOKMARK.md)、`themeConfig` 归 [阅读配置总账](../../../../READER-CONFIG.md)，其余归 [ZIP 兼容总账](../../../../STATUS.md) 的对应行。
docs/parity/KEYWORDS.md:48:| `keyboardAssists` | `KeyboardAssist\|"keyboardAssists"` | 8 | `data/entities/KeyboardAssist.kt` |
docs/parity/KEYWORDS.md:179:| `rssStar` | 14 | 15 | `keyboardAssists` | 7 | 8 |
docs/parity/STATUS.md:63:| `keyboardAssists` | `keyboardAssists.json` | ✗ | ✗ | ? | **零行** |
docs/parity/STATUS.md:96:其余条目走 `:822` 的兜底 `fileIo.copyFile`，只进保留目录，不落原生仓储。因此 `readRecord`、`searchHistory`、`keyboardAssists`、`dictRule`、`homepageModules`、`homepageCustomSets`、`highlightTagRule`、`tagGroupRule`、`coverConfig` 判 `✗`，不是「没查」，而是「查过、确认未接」。
```

`docs/parity/` 下文件清单（命令 `ls -1 docs/parity/`，共 9 份）：

```
BOOKSHELF.md
KEYWORDS.md
READER-CONFIG.md
STATUS.md
TXT-READER.md
ZIP-BOOKMARK.md
ZIP-BOOKSHELF-LAYOUT.md
ZIP-COVER.md
ZIP-THEME.md
```

`grep -rl 'keyboardAssist' docs/parity/ | sort` 命中 3 份：`docs/parity/BOOKSHELF.md`、`docs/parity/KEYWORDS.md`、`docs/parity/STATUS.md`。除 `docs/parity/STATUS.md:63` 与 `docs/parity/KEYWORDS.md:48` 之外还有 3 条命中：`docs/parity/BOOKSHELF.md:558`（在「**28 类里有 19 类在本表零行**」的类别枚举里列出 `keyboardAssists`）、`docs/parity/KEYWORDS.md:179`（`rssStar` 复算行里带 `keyboardAssists` 7 / 8）、`docs/parity/STATUS.md:96`（兜底分支说明里列出 `keyboardAssists`）。其余 6 份表（`READER-CONFIG.md`、`TXT-READER.md`、`ZIP-BOOKMARK.md`、`ZIP-BOOKSHELF-LAYOUT.md`、`ZIP-COVER.md`、`ZIP-THEME.md`）内零命中。

---

## 第 10 步：「未查到」清单

逐条列（查什么 / 用了哪条命令 / 报了什么 / 后来怎么绕的或没绕）：

1. **查什么**：探测能否在默认终端里跑任务给的 bash 命令。**命令**：`shell` 工具里 `bash -c "echo BASH_OK; uname -a; pwd; ls -d /n/HarmonyProjects/legado-with-MD3 ..."`。**报了什么**：`bash: 无法将 'bash' 项识别为 cmdlet、函数、脚本文件或可运行程序的名称...`（GBK 控制台显示乱码，退出码 1）。**怎么绕的**：改用 `ops_bash`（返回 `OPS_BASH_OK` / `MSYS_NT-10.0-26200 ... Msys`），后续第 0–9 步所有命令都在该环境执行；`shell` 路径不再使用。
2. **查什么**：目标产出文件在写之前是否已存在。**命令**：`ls -l /n/HarmonyProjects/tmp/keyboardassists-evidence.md 2>&1`（附在一条 `ops_bash` 命令末尾）。**报了什么**：`ls: cannot access '/n/HarmonyProjects/tmp/keyboardassists-evidence.md': No such file or directory`，该次调用被标 `[EXIT_CODE; effects: unknown; retry: after-input-change]` / `[exit code: 2]`。**怎么绕的**：未绕；`ls` 对不存在文件返回 2 是预期结果，随后用 `write` 新建该文件（该命令与结论无关，不影响其它输出）。
3. **查什么**：第 1 步逐词 `keyboardAssists` 命中数（结果自相矛盾：实测 9，提示词「已知」写 8）。**命令**：`grep -rl --include=*.kt -E 'keyboardAssists' . | wc -l`（得 9）；补跑 `grep -rl --include=*.kt -E 'keyboardAssists' app/src/main/java | sort`、`comm -13 <(...) <(...)`、`grep -rn --include=*.kt -E 'keyboardAssists' . | grep -v 'app/src/main/java/'`。**报了什么**：全仓 9、main 口径 8，差集为 `./app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt`（3 行命中，见 1.1）。**怎么绕的**：把两个口径的清单与差集全部贴进 1.1，并在 1.1 写明已知 8 对应 `app/src/main/java` 口径；未改动任何仓库文件。
4. **查什么**：第 8 步样本与资产的结构差异（结果自相矛盾：资产 `fields ['key','serialNo','value']` / `types [None]`，样本 `fields ['key','serialNo','type','value']` / `types [0]`；`serialNo 31` 的 value 两边字面不同）。**命令**：`PYTHONIOENCODING=utf-8 python -c ... > tmp/kb_sample.out 2>&1`、`> tmp/kb_valuecmp.out 2>&1` 再 `cat`；`nl -ba ... | tail -12`；`grep -n -A6 -B2 'useWebView' ...`。**报了什么**：8.2、8.5 的两组输出与两边 JSON 原文。**怎么绕的**：把两边结构与 `serialNo 31` 的原文并列贴出（8.2、8.5），不做取舍；提示词「已知」写「type 全部缺省为 0」，实测资产 JSON 无 `type` 字段、样本有 `type` 且值 0，两边并列在 8.2。
5. **查什么**：第 2 步「有没有界面」命令 1、第 7 步口径 `键盘辅助`、第 9.5 步 `MIGRATION-2026-10-22.md` 之外的快照等是否还有其它 `keyboardAssists` 命中。**命令**：`grep -rn -i 'keyboardassist' app/src/main/java/io/legado/app/ui/ | head -50`（空）、`grep -rn '键盘辅助' --include=*.ets entry/src/main/ets`（空）、`grep -rn -e '键盘' -e '键位' -e '快捷键' --include=*.ets entry/src/main/ets | head -40`（1 行，见 7.5）。**报了什么**：零命中两处、1 行命中一处。**怎么绕的**：零命中按「输出为空（无行）」原样记录，不补内容；1 行命中贴上下文。
6. **查什么**：`docs/parity/` 下除 `STATUS.md:63`、`KEYWORDS.md:48` 之外是否「一条都没有」`keyboardAssist`（提示词给的成立条件）。**命令**：`grep -rn 'keyboardAssist' docs/parity/`、`grep -rl 'keyboardAssist' docs/parity/ | sort`、`ls -1 docs/parity/`。**报了什么**：共 5 行命中，除那 2 行外还有 3 行（见 9.6 问题二）。**怎么绕的**：照实测写「另外 3 条命中」并逐条列出，未套用「其余 N 份表内零命中」的措辞；只把 9 份里其余 6 份记为表内零命中。

其余条目：无「未查到」「命令跑不通」「结果自相矛盾」的情形。

---

## 附：全文禁用词自查（完成态第 12 条）

按任务第 12 条，在 `/n/HarmonyProjects` 下跑了那条带七个 `-e` 词面参数的 `grep -n` 自查命令；另把任务禁用词清单里其余 4 个词面也加入跑了一次，两次结果的差只在后加的 4 个词面上，它们在全文检索里零命中。下面把全部命中行按「所在节 + 出处」逐条合并列出；「性质」列只写出处、不复述词面（复述会在本报告里生成新的命中行）。行号以各小节已贴的 `文件:行` 为准。

| 所在节 | 命中处的出处 | 性质 |
| --- | --- | --- |
| 9.2 图例段 | `docs/parity/STATUS.md:38` 原文块 | 被引文档图例表里 `—` 记号的定义原文，逐字抄 |
| 9.2 | `docs/parity/STATUS.md:96` 原文块 | 被引文档原句逐字抄 |
| 9.2 | `docs/parity/STATUS.md:100` 原文块 | 被引文档原句逐字抄 |
| 9.4 | `docs/e-reference/BACKUP-RESTORE.md:40` 原文块 | 被引文档「本地现状」列原字，逐字抄 |
| 9.6 问题一 | 摘 `docs/parity/STATUS.md:96` 原句 | 引文，逐字附行号列出 |
| 9.6 问题一 | 摘 `docs/e-reference/BACKUP-RESTORE.md:40` 原句 | 引文，逐字附出处 |
| 9.6 问题一 | 三处措辞并列代码块，出自 `docs/e-reference/BACKUP-RESTORE.md:40` | 被引文档「本地现状」列原字并列 |
| 9.6 问题一 | 「三者说法」段，再次引 `docs/e-reference/BACKUP-RESTORE.md:40` 原字比对字面差异 | 同段写明「以上只列字面，不判哪句对」 |
| 9.6 问题二 | `grep -rn 'keyboardAssist' docs/parity/` 命中清单里的 `docs/parity/STATUS.md:96` 那一行 | `grep` 输出原样贴 |

上表 9 行全部是被贴出的文档 / 表格 / `grep` 输出原文；逐行标注了「引的是哪份原文、不是本报告结论」，对应完成态第 12 条的前一种处理。该条给的另一种处理「或者改掉」，本报告只对一处本报告自己的行文用了它：9.2 节标题原含被引文档里的那个词，已改为「解释『✗』取值的那几段」。

本报告行文（非引文、非被引命令输出）零命中：三个「是/否」小问（7.6）写的是 `**否**` 与 `**不一致**`，第 10 步写的是「未查到」「输出为空（无行）」「结果自相矛盾」，均为对命令输出 / 原文的记录。本节不贴那条自查命令的词面，以免命令自身成为命中行。

