# 【实现任务】httpTTS（在线朗读源与音色）数据层与 ZIP 双向读写

## 性质（先读这段）

本任务只做**数据层与备份互通**，不做网络请求、不做朗读播放、不做界面接线。

判断依据（取证包 `N:\HarmonyProjects\tmp\httptts-evidence.md` 实测）：

- `httpTTS.json` 与 `httpTtsVoices.json` 两份条目里装的都是**纯数据**（源的 URL / 请求头 / JSON 配置、音色的引擎归属与展示名），把它们读进本地表、再从本地表写回去，全程不需要任何网络能力。
- 「朗读能出声」需要网络层 + 合成器 + 播放器（上游 `HttpReadAloudService.kt` 2149 行、`ui/book/readaloud/` 46 个文件 15823 行），那是**另一件事**，不在本任务里。
- 本任务完成后，一份 Android 备份里的 httpTTS 两份条目能在本地落成真值、本地备份能原样写回去；界面上的「朗读引擎与音色」入口仍然是一个占位。这是预期结果，不要为了让入口可用而顺手加网络。

**做完本任务，`docs/parity/STATUS.md` 里 `httpTTS` 那一行的「读」「写」两列才第一次有资格从 `✗` 变成 `✓`。**

## 起点

仓库 `N:\HarmonyProjects\legado-with-md3-harmonyos`，开工先跑：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log --oneline -3
git status --short
```

本文写作时的基线：

- HEAD `7c82072 feat(backup): 批2 G1 六类读写补齐——showRss 写出/恢复链路 + 真包往返，threadCount/mangaConfig 如实判未接`
- 上游 `N:\HarmonyProjects\legado-with-MD3`，HEAD `bba5c64`，源码前缀 `app/src/main/java/io/legado/app/`
- 设备 `127.0.0.1:5555`（API 26，1280×2832），`hdc` 在 `D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe`

### 开工第一件事：确认两个文件有没有被别人占着

`git status --short` 在本文写作时有 19 行，其中这三行最关键：

```
 M entry/src/main/ets/data/BackupRepository.ets
 M entry/src/main/ets/data/RdbSchema.ets
 M entry/src/main/ets/pages/Index.ets
```

另有 16 个 `??`（`model/DictRule.ets`、`model/HighlightTagRule.ets`、`model/HomepageCustomSet.ets`、`model/HomepageModule.ets`、`model/TagGroupRule.ets`、`data/DictRuleImporter.ets`、`data/DictRuleRepository.ets`、`data/HighlightTagRuleImporter.ets`、`data/HighlightTagRuleRepository.ets`、`data/HomepageCustomSetImporter.ets`、`data/HomepageCustomSetRepository.ets`、`data/HomepageModuleImporter.ets`、`data/HomepageModuleRepository.ets`、`data/TagGroupRuleImporter.ets`、`data/TagGroupRuleRepository.ets`、`tmp3/`）。

这些是「ZIP 兼容总账批 3（G2 六类）」的进行中改动。**规则**：

1. 它们可能在你会话期间被提交。**开工时先看一遍，开工前再确认一次**。
2. 若 `data/BackupRepository.ets` 或 `data/RdbSchema.ets` 仍是 ` M`（未提交），**先做批 1 的新文件，等待**；到批 2 开工前再确认一次。
3. 那两个文件若已变成干净状态（不在 `git status` 里），再动手改。
4. **任何情况下都不要 `git add -A`、不要 `git stash`、不要动不是你的文件。**

## 你要做的四批

| 批 | 内容 | 改动文件 | 依赖 |
| --- | --- | --- | --- |
| 1 | 模型 + 两张表 | `model/HttpTts.ets`（新）、`model/ReadAloudVoice.ets`（新）、`data/RdbSchema.ets` | 无 |
| 2 | 仓储 + 导入器 | `data/HttpTtsRepository.ets`（新）、`data/ReadAloudVoiceRepository.ets`（新）、`data/HttpTtsImporter.ets`（新） | 批 1 |
| 3 | 备份桥（写出 + 恢复） | `data/BackupRepository.ets` | 批 2 |
| 4 | 账实收口 | `docs/parity/STATUS.md`、`docs/parity/READER-CONFIG.md`、七表重算 | 批 3 |

**一次只做一批，每批做完构建 + 装包 + 自己跑验收 + 单独提交，再开下一批。**

## 不要做的 9 条（每条都有理由）

1. **不加网络层**。不加 `@ohos.net.http`、不加 `@ohos.web.webview`、不改 `module.json5` 的 `requestPermissions`。`grep -rn "@ohos.net.http\|@kit.NetworkKit\|http.createHttp" entry/src/main/ets` 当前必须仍是 **0 命中**，做完本任务后仍然要是 0。
2. **不动 `entry/src/main/ets/pages/AppReadAloudSettingsPage.ets`**。它的 7 个 `AppReadAloudLinkRow` 保持现在的 `onUnavailableAction` 占位。界面接线是下一件事。
3. **不动 `entry/src/main/ets/pages/ReaderAloudSettingsPage.ets`**（253 行，11 处占位）。同理由。
4. **不建 `read_aloud_audio_downloads`、`voice_effect_presets`、`voice_pool_groups`、`voice_pools`、`voice_pool_members` 这 5 张表**。上游确实有（取证包第 3 步实测 9 张表），但它们服务的是播放器与声音池，本任务不碰播放。**只建 2 张**。
5. **不建 `search_keywords`、不碰 `searchHistory`**。那是另一条线。
6. **不做内置默认引擎**。`entry/src/main/resources/rawfile/` 下只有 `licenses` 与 `txttoc` 两个目录，没有 `defaultData/`。上游那两个内置源（`id=-100` 1.百度、`id=-29` 2.阿里云语音）本任务**不要搬**——搬了就得有个「何时导入」的触发点，那是界面的事。如果确实想给用户一份可用源，写进证据包的「卡点」里，不要在代码里硬塞。
7. **不改 `ReaderInfoRow` / `ReaderPage.ets` 的朗读入口**（`ReaderPage.ets:3159` 与 `:6420` 那两处 `onUnavailableAction('朗读播放尚未迁移')`）。
8. **不改 `docs/parity/` 下除 `STATUS.md` 与 `READER-CONFIG.md` 之外的任何表**。七表里其它五张与 httpTTS 无关。
9. **不许写「已实现」「已对齐上游」「已验证」「朗读已接通」这类话**。你要写的是「表建了」「读写通了」「真包往返了」。

## 已核实事实（行号以 HEAD `7c82072` 为准，动手前请自己 `sed -n '<n>p'` 核一遍）

### 本地待改文件

`entry/src/main/ets/data/RdbSchema.ets`（工作区版，批 3 别人已改到 `version = 4`）：

| 符号 | 行号 |
| --- | --- |
| `static readonly version: number = 4;` | `:17` |
| `createDictRules` | `:354` |
| `createHomepageModules` | `:365` |
| `createHomepageCustomSets` | `:386` |
| `createHighlightTagRules` | `:394` |
| `createTagGroupRules` | `:403` |
| `private static readonly allStatements: string[] = [` | `:413` |
| `static async ensure(store: relationalStore.RdbStore): Promise<void>` | `:452` |

建表风格（照抄，别自创）：

```ets
static readonly createDictRules: string =
  'CREATE TABLE IF NOT EXISTS `dictRules` (' +
  '`name` TEXT NOT NULL, ' +
  '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
  'PRIMARY KEY(`name`)' +
  ')';
```

`entry/src/main/ets/data/BackupRepository.ets`（工作区版，2837 行，别人正在改）：

| 符号 | 行号 |
| --- | --- |
| `interface BackupCategoryOption { key; title; files; preferenceKeys? }` | `:95-99` |
| `export interface RestoreResult {` | `:101` |
| 文件名单数组（29 项），`httpTTS.json`/`httpTtsVoices.json` 在 | `:453` |
| `private static readonly categoryOptions: BackupCategoryOption[] = [` | `:470` |
| httpTTS 的 categoryOptions 项 | `:479` |
| 现有 httpTTS 唯一写出段（只写 `[]`） | `:1001-1009` |
| `restore` 主函数体起点 | `:1039` |
| `): Promise<RestoreResult> {` | `:1121` |

`RestoreResult` 现有逐类三段字段（**没有任何 httpTTS / voice 字段**）：`books`、`settings`、`bookshelfLayout`、`coverSettings`、`themeMode`、`showRss`、`preservedEntryCount`、`updatedLocalBookCount`、`createdMissingBodyBookCount`、`deletedDuplicateLocalBookCount`、`localBooksWithoutBody`、`restoredEntries`、`replaceRule{A,U,S}`、`txtTocRule{A,U,S}`、`highlightRule{A,U,S}`、`bookmark{A,U,S}`、`dictRule{A,U,S}`、`homepageModules{A,U,S}`、`homepageCustomSets{A,U,S}`、`highlightTagRule{A,U,S}`、`tagGroupRule{A,U,S}`。

现有 httpTTS 写出段全文（`:1001-1009`，本批要替换掉）：

```ets
// 上游 Backup.kt:193 无条件写这一份，注释原文「空数组也要写出，用来区分
// 旧备份未保存音色与确实没有音色」。本地没有音色数据源（无 HttpTTS 实体与仓储），
// 所以写的必然是 []——但正是 [] 承载了「确实没有音色」这个语义。
// 已存在透传件时不覆盖：copyPreservedEntries（:570）刚把上次从 Android 导进来的
// 真音色拷进来，覆盖掉会丢数据。
if (!ignoredCategories.includes('httpTTS')) {
  const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
  if (!fileIo.accessSync(voicesPath)) {
    BackupRepository.writeTextFile(voicesPath, '[]');
  }
}
```

（注：注释里的 `copyPreservedEntries（:570）` 行号已过时，实际定义 `:2304`、调用 `:589`。换掉这段时把这个错误一处修掉。）

### 本地可照抄的范式（批 3 刚落地的六个文件，都是干净的 `??` 新文件，可直接读）

- 模型：`entry/src/main/ets/model/DictRule.ets`——`export interface`，每个字段上方一行 JSDoc 写明「上游字段名: 类型 = 默认值」，文件头注明上游 `.kt` 相对路径与表名主键。
- 导入器：`entry/src/main/ets/data/DictRuleImporter.ets`（114 行）——`export interface XxxImportParse { rules; skipped }` + 私有 `RawXxx` 全可选 + `static parse(text)` 三分支（空 / `[` / `{`）+ `private static toRule(raw): Xxx | undefined`。
- 仓储：`entry/src/main/ets/data/DictRuleRepository.ets`（约 200 行）——`selectAll`/`insertSql` 常量、`saveQueue`、`cachedRules`、`load`/`getAll`/`exportRules`/`importRules`/`save`/`replaceAll`/`readAll`/`copyRule`/`copyRules`/`isRule` 全套。

`entry/src/main/ets/data/RdbCodec.ets` 全部 8 个 API：

```
:12  static text(resultSet, index, fallback: string = ''): string
:18  static optionalText(resultSet, index): string | undefined
:24  static integer(resultSet, index, fallback: number = 0): number
:30  static optionalInteger(resultSet, index): number | undefined
:36  static boolean(resultSet, index, fallback: boolean = false): boolean
:48  static real(resultSet, index, fallback: number = 0): number
:54  static optionalReal(resultSet, index): number | undefined
:64  static column(resultSet, name: string): number
```

### 上游实体（逐字，来自取证包第 3 步）

`data/entities/HttpTTS.kt`（107 行，`@Entity(tableName = "httpTTS")`）：

| 字段 | 类型 | 默认值 / 注解 |
| --- | --- | --- |
| `id` | `Long` | `@PrimaryKey`，`System.currentTimeMillis()` |
| `name` | `String` | `""` |
| `url` | `String` | `""` |
| `contentType` | `String?` | `null` |
| `concurrentRate` | `String?` | `@ColumnInfo(defaultValue = "0")` |
| `loginUrl` | `String?` | `null` |
| `loginUi` | `String?` | `null`（可能是 JSON 数组字符串） |
| `header` | `String?` | `null` |
| `jsLib` | `String?` | `null` |
| `enabledCookieJar` | `Boolean?` | `@ColumnInfo(defaultValue = "0")` |
| `loginCheckJs` | `String?` | `null` |
| `speed` | `Int?` | `null`（注释「源级语速, 0..80, 实际倍速为 (speed + 5) / 10, null 时使用默认值 5（1 倍速）」） |
| `synthesisThreadCount` | `Int` | `@ColumnInfo(defaultValue = "1")`，范围 1..8 |
| `lastUpdateTime` | `Long` | `@ColumnInfo(defaultValue = "0")` |

`fromJsonDoc` 特殊处理两处（原文要点）：`loginUi` 若解析成 `List<*>` 就 `GSON.toJson` 成字符串；`synthesisThreadCount` 做 `coerceIn(1, MAX_SYNTHESIS_THREAD_COUNT) ?: 1`，`MAX_SYNTHESIS_THREAD_COUNT = 8`。

`data/entities/ReadAloudSpeech.kt:8` 的 `read_aloud_voices`（本任务只需要这一张）：

| 字段 | 类型 | 默认值 / 注解 |
| --- | --- | --- |
| `id` | `String` | `@PrimaryKey` |
| `engineType` | `String` | — |
| `engineId` | `String` | `@ColumnInfo(defaultValue = "")` |
| `speakerId` | `String` | `@ColumnInfo(defaultValue = "")` |
| `displayName` | `String` | — |
| `traitsJson` | `String` | `@ColumnInfo(defaultValue = "[]")` |
| `emotionCatalogJson` | `String` | `@ColumnInfo(defaultValue = "[]")` |
| `managedBy` | `String` | `@ColumnInfo(defaultValue = "user")` |
| `enabled` | `Boolean` | `@ColumnInfo(defaultValue = "1")` |
| `available` | `Boolean` | `@ColumnInfo(defaultValue = "1")` |
| `excluded` | `Boolean` | `@ColumnInfo(defaultValue = "0")` |
| `revision` | `Long` | `@ColumnInfo(defaultValue = "0")` |
| `createdAt` | `Long` | — |
| `updatedAt` | `Long` | — |

索引：`Index(["engineType","engineId","speakerId"], unique = true)`、`Index(["enabled","displayName"])`。

`excluded` 的上游注释原文（**必须完整保留这个语义**）：「用户主动排除：源自带的目录里不想用的那些音色。不是删除——行必须留着，否则下次导入同一个源会把它当成新音色重新插回来。」

### 上游的备份语义（这两条是整件事的关键，弄反了就丢数据）

**写 `httpTTS.json`**：`Backup.kt:359` 的 `writeListToJson` 体内是 `if (list.isNotEmpty()) { … }` —— **列表为空时根本不建文件**。所以本地也必须是「源为空 → 不写这个文件」。

**写 `httpTtsVoices.json`**：`Backup.kt:193` 是 `File(backupPath, "httpTtsVoices.json").writeText(GSON.toJson(snapshot.voices))` —— **无条件写**，注释原文「空数组也要写出，用来区分旧备份未保存音色与确实没有音色。」

这两条一空一不空，别合并成一个条件。

**读侧**：`Restore.kt:237-241` 只按 `httpTTS.json` 是否解析成功来进入，然后 `restoreHttpTtsCatalogs` 里：

```kotlin
val drafts = HttpTtsCatalogParser.parseList(file.readText())
require(drafts.size == sources.size) { "httpTTS 目录条数与源条数不一致" }
val voicesFile = File(path, "httpTtsVoices.json")
val voices = if (voicesFile.exists()) {
    // 不能把损坏的新备份当成旧备份忽略，否则会静默丢失排除状态。
    GSON.fromJsonArray<ReadAloudVoiceEntity>(voicesFile.readText()).getOrThrow()
} else null
get<HttpTtsRepository>().restore(sources.zip(drafts), voices)
```

→ 本地对应语义：`httpTTS.json` 不存在就整条跳过（连音色也不恢复）；`httpTTSVoices.json` **不存在 = 旧备份**（音色可以不动或按空处理），**存在但解析失败 = 报错**（不许静默当空）。

## 批 1：模型 + 两张表

### 1.1 新建 `entry/src/main/ets/model/HttpTts.ets`

照 `model/DictRule.ets` 的写法（`export interface` + 逐字段 JSDoc + 文件头注明上游路径与表名）。字段名**逐字**用上游的（`id`/`name`/`url`/`contentType`/`concurrentRate`/`loginUrl`/`loginUi`/`header`/`jsLib`/`enabledCookieJar`/`loginCheckJs`/`speed`/`synthesisThreadCount`/`lastUpdateTime`），不要改名。

可空字段用 `?:` 或 `| undefined`；`concurrentRate` 保持 `string`（上游是 `String?` 但 JSON 里是 `"0"` 这样的字符串），不要转成数字。

### 1.2 新建 `entry/src/main/ets/model/ReadAloudVoice.ets`

同上，字段名逐字用 `read_aloud_voices` 的 14 个列名。另外导出两个常量：

```ets
/** 上游 ReadAloudVoice.ENGINE_HTTP：这一类音色属于 httpTTS 源。 */
export const READ_ALOUD_VOICE_ENGINE_HTTP: string = 'http';

/** 上游只把由源目录同步来的音色标成这个值，用户手动加的保持 'user'。 */
export const READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG: string = 'http_source_catalog';
```

**动手前先核实这两个字符串值**：`grep -rn "ENGINE_HTTP\|MANAGED_BY_HTTP_SOURCE_CATALOG" /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/model/readaloud/`。若实测值不是我写的这两个，以实测为准，并在证据包里写下你用的值和依据行号。

### 1.3 改 `entry/src/main/ets/data/RdbSchema.ets`

3 件事：

1. `static readonly version: number = 4;` → `5`，并把 `:16` 的注释改成「…批 4（httpTTS 数据层）追加 `httpTTS` 与 `read_aloud_voices` 两张表后升到 5」这类如实描述。
2. 在 `createTagGroupRules`（`:403`）之后新增两个常量，命名沿用现有风格：

```ets
static readonly createHttpTts: string =
  'CREATE TABLE IF NOT EXISTS `httpTTS` (' +
  '`id` INTEGER NOT NULL, ' +
  '`name` TEXT NOT NULL, ' +
  '`url` TEXT NOT NULL, ' +
  '`contentType` TEXT, ' +
  '`concurrentRate` TEXT, ' +
  '`loginUrl` TEXT, ' +
  '`loginUi` TEXT, ' +
  '`header` TEXT, ' +
  '`jsLib` TEXT, ' +
  '`enabledCookieJar` INTEGER NOT NULL DEFAULT 0, ' +
  '`loginCheckJs` TEXT, ' +
  '`speed` INTEGER, ' +
  '`synthesisThreadCount` INTEGER NOT NULL DEFAULT 1, ' +
  '`lastUpdateTime` INTEGER NOT NULL DEFAULT 0, ' +
  'PRIMARY KEY(`id`)' +
  ')';

static readonly createReadAloudVoices: string =
  'CREATE TABLE IF NOT EXISTS `read_aloud_voices` (' +
  '`id` TEXT NOT NULL, ' +
  '`engineType` TEXT NOT NULL, ' +
  '`engineId` TEXT NOT NULL DEFAULT \'\', ' +
  '`speakerId` TEXT NOT NULL DEFAULT \'\', ' +
  '`displayName` TEXT NOT NULL, ' +
  '`traitsJson` TEXT NOT NULL DEFAULT \'[]\', ' +
  '`emotionCatalogJson` TEXT NOT NULL DEFAULT \'[]\', ' +
  '`managedBy` TEXT NOT NULL DEFAULT \'user\', ' +
  '`enabled` INTEGER NOT NULL DEFAULT 1, ' +
  '`available` INTEGER NOT NULL DEFAULT 1, ' +
  '`excluded` INTEGER NOT NULL DEFAULT 0, ' +
  '`revision` INTEGER NOT NULL DEFAULT 0, ' +
  '`createdAt` INTEGER NOT NULL DEFAULT 0, ' +
  '`updatedAt` INTEGER NOT NULL DEFAULT 0, ' +
  'PRIMARY KEY(`id`)' +
  ')';

static readonly createReadAloudVoicesUniqueIndex: string =
  'CREATE UNIQUE INDEX IF NOT EXISTS `index_read_aloud_voices_engine` ' +
  'ON `read_aloud_voices` (`engineType`, `engineId`, `speakerId`)';
```

（`httpTTS` 的 `id` 用 `INTEGER`，因为上游是 `Long`；`read_aloud_voices` 的 `id` 用 `TEXT`，因为上游是 `String`。两个不一样，别抄错。）

3. 按依赖顺序把这三个常量追加进 `allStatements`（`${RdbSchema.createHttpTts},` 等），位置在 `createTagGroupRules` 之后。

`ensure()` 里全是 `IF NOT EXISTS`，老库靠它补齐，**不需要写版本分支**。

### 1.4 批 1 验收

```bash
export JAVA_HOME="/d/Program Files/Huawei/DevEco Studio/jbr"
export PATH="$JAVA_HOME/bin:$PATH"
bash scripts/build-hap.sh
```

必须 `COMPILE RESULT: SUCCESSFUL` 且 `ERROR 0`。装包：

```bash
export MSYS_NO_PATHCONV=1
HDC="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
cd entry/build/default/outputs/default
"$HDC" file send entry-default-unsigned.hap /data/local/tmp/a.hap
"$HDC" shell bm install -r -p /data/local/tmp/a.hap
"$HDC" shell aa force-stop io.legado.harmony
"$HDC" shell aa start -a EntryAbility -b io.legado.harmony
```

启动后确认没有启动即崩（`hilog -x | grep -i "io.legado.harmony" | grep -iE "error|exception" | tail -20`）。表是否真建出来，用第 2 步的仓储读一次即知（`load()` 能返回空数组就说明表存在）。

## 批 2：仓储 + 导入器

### 2.1 新建 `entry/src/main/ets/data/HttpTtsImporter.ets`

照 `DictRuleImporter.ets` 的三分支结构。两份文件**各一个解析器**，或者同一个类里两个静态方法，你来定，但下面这几条必须做到：

- `parseSources(text): { sources: HttpTts[]; skipped: number }` —— 对 `httpTTS.json`。空文本 → 空数组；`[` → 数组；`{` → 单对象；其余 → `skipped: 1`。
- `parseVoices(text): { voices: ReadAloudVoice[]; skipped: number }` —— 对 `httpTtsVoices.json`。
- 逐条 `toSource` / `toVoice` 时做**有效性校验**：源必须有非零 `id` 与非空 `name`；音色必须有非空 `id` 与非空 `engineType`。缺主键的条目**跳过并计入 skipped**，不要塞默认值。
- `synthesisThreadCount` 读进来后钳到 `1..8`（对齐上游 `coerceIn(1, MAX_SYNTHESIS_THREAD_COUNT)`），非法值按 `1`。
- `loginUi` 若 JSON 里是数组，转成字符串存（`JSON.stringify`），对齐上游 `GSON.toJson` 的行为。
- **不要**在解析器里做任何「清洗 URL」「补默认引擎」的动作。

### 2.2 新建 `entry/src/main/ets/data/HttpTtsRepository.ets`

照 `DictRuleRepository.ets` 的全套骨架（`selectAll`/`insertSql`/`saveQueue`/`cachedSources` + `load`/`getAll`/`exportSources`/`importSources`/`save`/`replaceAll`/`readAll`/`copySource`/`copySources`/`isSource`）。

- 排序：`ORDER BY \`name\` ASC`（对齐上游 `httpTTSDao` 的 `select * from httpTTS order by name`）。
- 主键冲突：`INSERT OR REPLACE INTO \`httpTTS\``。
- `exportSources(sources): string` = `JSON.stringify(sources, null, 2)`。
- `importSources(context, incoming)` 返回 `{ added, updated, skipped }`，按 `id` 合并（命中覆盖计 `updated`，否则 `push` 计 `added`）。
- `load` 里 `catch` 必须包成 `new Error(...)` 再抛或只记日志——**ArkTS 的 `arkts-limited-throw` 不许直接 `throw` catch 到的值**，`DictRuleRepository` 里就有一行注释写着这件事。

### 2.3 新建 `entry/src/main/ets/data/ReadAloudVoiceRepository.ets`

同样的骨架，但多三个方法：

- `loadHttpVoices(context): Promise<ReadAloudVoice[]>` —— 只取 `engineType = 'http'` 的行，`ORDER BY \`displayName\` COLLATE NOCASE`（对齐上游 `order by ... displayName collate nocase`）。**必须把 `excluded` 为 1 的行也读出来**（导出时要带上），不要在这里过滤。
- `exportVoices(voices): string` = `JSON.stringify(voices, null, 2)`。
- `replaceHttpVoices(context, voices): Promise<void>` —— 事务里**只删 `engineType = 'http'` 的行**再逐条插入。**不要 `DELETE FROM \`read_aloud_voices\`` 全清**：将来若有别的引擎类型（系统 TTS / 云 TTS）的音色，全清会连带删掉。

**`excluded` 的语义必须保住**：恢复时若上游备份里的音色列表缺少某个本地已有的 `excluded=1` 行，**不要删它**——上游的注释明写「不是删除，行必须留着」。最小实现：恢复时先按 `id` 合并（备份里有的覆盖、备份里没有的 `excluded=1` 行保留），最后再清理 `engineId` 已经不在 `httpTTS` 表里的孤儿行。

### 2.4 批 2 验收

构建 + 装包同上。另外用一段临时调试代码（**验收完删掉，不要提交**）或在证据包里贴 `load()` 的返回，证明两张表存在且能返回空数组。若你不想加临时代码，就在批 3 的真包往返里一并证明。

## 批 3：备份桥

### 3.1 写出侧

把 `BackupRepository.ets:1001-1009` 那段整块替换成（保留它的位置，别挪到别处）：

```ets
if (!ignoredCategories.includes('httpTTS')) {
  // 上游 Backup.kt:359 的 writeListToJson 里是 if (list.isNotEmpty())，
  // 源为空时根本不建文件；httpTtsVoices.json 相反，Backup.kt:193 无条件写，
  // 注释原文「空数组也要写出，用来区分旧备份未保存音色与确实没有音色」。
  // 两份条目的空判因此不能合并成一个条件。
  const sources = await HttpTtsRepository.load(context);
  if (sources.length > 0) {
    BackupRepository.writeTextFile(
      `${stagingDirectory}/httpTTS.json`, HttpTtsRepository.exportSources(sources));
  }
  const voices = await ReadAloudVoiceRepository.loadHttpVoices(context);
  const voicesPath = `${stagingDirectory}/httpTtsVoices.json`;
  if (!fileIo.accessSync(voicesPath)) {
    BackupRepository.writeTextFile(voicesPath, ReadAloudVoiceRepository.exportVoices(voices));
  }
}
```

注意两点：

- `httpTTS.json` 那一侧**没有** `!accessSync` 判断——它是本地真值，要覆盖透传件。`httpTtsVoices.json` 那一侧**保留** `!accessSync` 判断（沿用现有行为；理由是避免覆盖刚被 `copyPreservedEntries` 拷进来的、本地还读不懂的新版 schema）。**这个不对称要在注释里写清楚**，不要让人以为是漏写。
- 文件注释里的 `copyPreservedEntries（:570）` 行号是错的，改成真实行号（定义 `:2304`、调用 `:589`，你自己再核一遍）。

### 3.2 恢复侧

在 `restore` 主循环里加分支，位置放在 `dictRule.json` 分支附近、语义相近的条目里。形状：

```ets
if (entry.name === 'httpTTS.json') {
  const text = await BackupRepository.readTextFile(sourcePath);
  const parsed = HttpTtsImporter.parseSources(text);
  const sources = await HttpTtsRepository.importSources(context, parsed.sources);
  httpTtsSourcesAdded += sources.added;
  httpTtsSourcesUpdated += sources.updated;
  httpTtsSourcesSkipped += parsed.skipped;
  // 音色必须在源之后恢复：read_aloud_voices.engineId 指向 httpTTS.id。
  const voicesPath = `${selection.stagingDirectory}/httpTtsVoices.json`;
  if (fileIo.accessSync(voicesPath)) {
    const voicesText = await BackupRepository.readTextFile(voicesPath);
    const voiceParsed = HttpTtsImporter.parseVoices(voicesText);
    await ReadAloudVoiceRepository.replaceHttpVoices(context, voiceParsed.voices);
    httpTtsVoicesRestored += voiceParsed.voices.length;
    httpTtsVoicesSkipped += voiceParsed.skipped;
  }
  // 同时归档到保留目录，下次备份时 copyPreservedEntries 会原样带走。
  await fileIo.copyFile(sourcePath, targetPath);
  preservedEntryCount += 1;
}
```

三条硬要求：

- **音色只在 `httpTTS.json` 存在时才恢复**。`httpTTSVoices.json` 单独出现（没有源）时不许单独恢复——那是孤儿音色，上游也不会这么做。
- `httpTtsVoices.json` **存在但解析失败时不许静默当空**（对齐上游「不能把损坏的新备份当成旧备份忽略」）。要么抛错让用户看到，要么计 `httpTtsVoicesSkipped` 并在结果里体现。你选一种，写进证据包。
- 别忘了那个分支末尾的 `copyFile` + `preservedEntryCount += 1` 两行（现有每个具名分支都有）。

### 3.3 `RestoreResult` 加字段

在 `:101`–`:156` 的接口里按现有风格加三段式：

```ets
httpTtsSourcesAdded: number;
httpTtsSourcesUpdated: number;
httpTtsSourcesSkipped: number;
httpTtsVoicesRestored: number;
httpTtsVoicesSkipped: number;
```

**不要只加在局部变量上**——ArkTS 的接口不全，编译器会报错，那正是好事，会让所有构造 `RestoreResult` 的地方都被迫补上。

### 3.4 批 3 验收（这一批是重点）

先造一个真包。设备上有一份 Android 导出的备份更好；没有的话用最小手工包：

1. 在设备上用当前版本做一次备份，取出 zip（本地写出侧现在会写 `httpTtsVoices.json`，源表为空则没有 `httpTTS.json`）。
2. 往 zip 里塞一个 `httpTTS.json`，内容两条源：

```json
[
  {"id":-100,"name":"1.百度","url":"http://tts.baidu.com/text2audio","contentType":"audio/wav","concurrentRate":"0","enabledCookieJar":false,"synthesisThreadCount":1,"lastUpdateTime":0},
  {"id":9001,"name":"测试源","url":"http://127.0.0.1/tts","contentType":"audio/mpeg","synthesisThreadCount":4,"lastUpdateTime":0}
]
```

3. 再塞一个 `httpTtsVoices.json`，两条音色（`engineType` 用 `http`，`engineId` 分别 `"-100"` 与 `"9001"`，其中一条 `excluded: true`）。
4. 走恢复流程导入这个包。

六条验收：

1. **读**：恢复后重新做一次备份，新包里 `httpTTS.json` 存在且两条源都在、字段与塞进去的一致（`synthesisThreadCount` 那条 `4` 没被改成 `1`）。
2. **写**：`httpTtsVoices.json` 里两条音色都在，`excluded: true` 那条**仍然是 true**。
3. **源为空时不写文件**：清掉源表（或用一个没有源的库）再做备份，新包里**没有** `httpTTS.json`，但**有** `httpTtsVoices.json` 且内容是 `[]`。
4. **透传不覆盖**：当一个包里已经有 `httpTtsVoices.json` 且本地读不懂它的新版字段时，备份不覆盖它（`!accessSync` 那条分支生效）。
5. **损坏不静默**：把 `httpTtsVoices.json` 内容改成 `not json`，恢复时必须有可见的失败反馈，且**不能**因为这次失败把本地原有音色清空。
6. **孤儿清理**：删掉一条源之后再备份，对应 `engineId` 的音色不再出现在新包里。

每一条都要在证据包里贴「命令 + 原始输出」或截图，并写清「看到什么」。

## 批 4：账实收口

### 4.1 `docs/parity/STATUS.md`

`httpTTS` 那一行（工作区版在 `:72`）：

```
| `httpTTS` | `httpTTS.json`、`httpTtsVoices.json` | ✗ | ✗ | 未接 | **零行**；`httpTtsVoices.json` 写空数组 `[]`，`httpTTS.json` 不写（…） |
```

改成读写两列 `✓`，并在「涉及行」列写清真实依据（两份条目的写出与恢复各在哪一行）。同时 `:115` 那段「`httpTTS` 的例外」（现在说「不是 TTS 功能本身，故读写仍判 `✗`」）要重写——它描述的是本任务之前的状态。

### 4.2 `docs/parity/READER-CONFIG.md`

`:587` 原文：「`readAloudDetachReminderEnabled` | 不接 | 朗读（TTS）在[项目范围](../../../../../PROJECT.md)之外…」

`docs/PROJECT.md:24`/`:26` 已经写「在线服务已纳入范围，尚未排期」，所以这句已不成立。改成「朗读自 2026-11-09 起已纳入范围、尚未排期（`PROJECT.md:24-44`），故本行登记为 `未接`」这类如实表述。

`:866` 若也有「范围之外」的说法，一并改。

### 4.3 重算与校验

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
PYTHONIOENCODING=utf-8 python scripts/parity-rows.py --file READER-CONFIG.md
PYTHONIOENCODING=utf-8 python scripts/doc-links.py docs
PYTHONIOENCODING=utf-8 python scripts/parity-pipes.py
bash scripts/upstream-surface.sh --coverage httpTTS docs/parity/STATUS.md /n/HarmonyProjects/legado-with-MD3
```

前三条必须全 OK；`--coverage` 的「未分配」必须为 0。

改完 `STATUS.md` 与 `READER-CONFIG.md` 后，七表合计数字若变化，同步 `README.md:37` 与 `docs/PROGRESS.md:10`（当前是 1172 / 已接 810 / 未接 338 / 不适用 24，你必须自己重跑确认）。

## 每批必做

1. 构建：`bash scripts/build-hap.sh`，`COMPILE RESULT: SUCCESSFUL` + `ERROR 0`。若报 `hvigor ENOENT`，那是沙箱拒绝 spawn 被吞成的假错误，加 `export JAVA_HOME=...` + `PATH` + `danger-full-access` 重试，**不要删缓存**。
2. 真机装包跑一次（批 1、批 2、批 3 各一次）。
3. 显式路径提交，一次只提交一批：

```bash
git add -- entry/src/main/ets/model/HttpTts.ets entry/src/main/ets/model/ReadAloudVoice.ets entry/src/main/ets/data/RdbSchema.ets
git commit -m "feat(httptts): 批1 建 httpTTS 与 read_aloud_voices 两张表"
```

**禁止 `git add -A` / `git add .`**（会吞掉别人的 19 项改动）。**不要 push**。

4. 每次 `git commit` 后会打三行 `error: cannot create standard input pipe for pack-objects: Permission denied` / `failed to perform geometric repack` / `task 'geometric-repack' failed`——这是沙箱 spawn 限制，**提交本身已落盘**（`git log` 可见），不要据此判失败。

## 证据包

写 `N:\HarmonyProjects\tmp\httptts-impl-evidence.md`，UTF-8 无 BOM、纯 LF（`loneCR` 必须 0）。六节：

1. 开工与收工的 `git log --oneline -3` / `git status --short`（收工时除你自己的文件外，别人的 19 项必须原样还在）
2. 你自己的每个提交的 `git show --stat`
3. 每次构建的尾部 15 行
4. 每次装包的 `bm install` 输出 + 设备序列号
5. 批 3 六条验收，每条「命令 + 原始输出 / 截图 + 看到什么」
6. 卡点：做不完的、偏离本任务书的、以及你判断「这里必须由界面来做」的，逐条写清

## 硬约束

1. 一次只做一批，做完一批提交再开下一批。
2. `BackupRepository.ets` 与 `RdbSchema.ets` 若仍被别人占着（` M`），**停下等**，不要硬改。
3. 不加网络层、不动两个朗读设置页、不建那 5 张播放器表、不搬内置默认引擎。
4. 新建文件先 `file <同目录邻居>` 看换行符：`data/` 下的仓储是 **LF**，`model/` 与 Importer 按邻居（`model/TxtTocRule.ets` 与 `data/TxtTocRuleImporter.ets` 是 **CRLF**，`model/DictRule.ets` 与 `data/DictRuleImporter.ets` 是 LF）。**逐份确认，不要整批假设**。
5. 同一文件不要混用脚本与编辑器改（会产生 `FS_STALE_VERSION`）。
6. 注释写「为什么」，不写「做了什么」。改掉旧注释里已经失效的行号。
7. `docs/` 只改 `STATUS.md` 与 `READER-CONFIG.md`，其余表不动。
8. 不写「已实现 / 已对齐上游 / 已验证 / 朗读已接通」。
9. 推送需 `git -c http.proxy=http://127.0.0.1:7897 -c https.proxy=http://127.0.0.1:7897 push origin main` + `danger-full-access`；本任务**不要求推送**。
10. 查不到就写「未查到」，不许猜。

## 完成态（缺一条都不算完）

1. `model/HttpTts.ets`、`model/ReadAloudVoice.ets`、`data/HttpTtsRepository.ets`、`data/ReadAloudVoiceRepository.ets`、`data/HttpTtsImporter.ets` 五个新文件存在，字段名逐字对齐上游。
2. `RdbSchema.ets` 的 `version` 升到 5，两张新表 + 一个唯一索引已进 `allStatements`，设备上启动后不崩。
3. `BackupRepository.ets` 的写出侧能写 `httpTTS.json`（有源时）与 `httpTtsVoices.json`（总是），恢复侧有 `httpTTS.json` 分支且能带出音色。
4. `RestoreResult` 新增五个字段且所有构造点都补齐（编译通过即证明）。
5. 批 3 六条验收逐条有「命令 + 输出 / 截图」。
6. `STATUS.md` 的 `httpTTS` 行读写两列已改 `✓` 且依据指到真实行号；`READER-CONFIG.md:587`/`:866` 的「范围之外」表述已改。
7. `scripts/parity-rows.py`、`scripts/doc-links.py`、`scripts/parity-pipes.py` 全 OK；`--coverage httpTTS` 未分配为 0。
8. 证据包六节齐全。
9. 收工时 `git status --short` 里别人的 19 项原样还在，没有被你 `add` 进任何提交。
10. 网络层三条零命中命令仍是 0。
