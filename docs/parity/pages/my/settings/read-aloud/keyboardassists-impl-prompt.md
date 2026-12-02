# 【实现任务】键盘辅助（keyboardAssists）：6 行表行落盘 + 两项开关实测

> 交接基线（2026-11-06）：本地 git log -1 为 fa46cd3，上游 git log -1 为 bba5c64。
> 本文里凡写「实测」「跑出来」的，都是在这一对基线上跑的命令与输出；你若在别的 commit 上开工，先重跑本文标了命令的那几处再动手，对不上就按实际为准，并在证据包里记下差异。
> 查不到的写「**未查到**」，并写清用哪条命令查的；不要猜、不要补。


## 这批不是"写功能"

判断段报告 `N:\HarmonyProjects\tmp\keyboardassists-judge.md`（704 行）的结论是：这个类别**没有功能可写**。上游 DAO 8 个成员里 5 个零引用，`all`/`insert` 只被备份与恢复用；本地只有两行常量。

所以"实现"的实质是三件事：①把判断段定的 6 行落进表（含 1 行 `不适用`）；②用设备实测证明行 1、行 2 那两个开关的真实行为；③把 `STATUS.md:63` 的 `?` 与「零行」消掉。

**五批全部是文档改动，零 `.ets` 改动。** 如果你把注意力放到"补齐功能"上，这批一定做歪——判断段第七节有 10 条「不要做」，每一条都对应一个会自然发生的误判，动笔前先读完。

## 起点

两个仓库都先记基线：

```bash
cd /n/HarmonyProjects/legado-with-MD3 && git log --oneline -1 && git status --short
cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -1 && git status --short
```

- 上游 `<上游根>` = `N:\HarmonyProjects\legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`，HEAD 实测 `bba5c64`，`git status --short` 为空。
- 本地 `<本地根>` = `N:\HarmonyProjects\legado-with-md3-harmonyos`，源码前缀 `entry/src/main/ets/`，HEAD 实测 `fa46cd3`。
- **本地工作区现在有别的会话的未提交改动**（实测 `git status --short`）：
  ```
   M docs/parity/BOOKSHELF.md
   M entry/src/main/ets/data/BackupRepository.ets
   M entry/src/main/ets/data/BookRepository.ets
   M entry/src/main/ets/data/ReadRecordRepository.ets
   M entry/src/main/ets/model/Book.ets
   M entry/src/main/ets/model/ReadRecord.ets
   M entry/src/main/ets/pages/BookInfoPage.ets
   M entry/src/main/ets/pages/Index.ets
   M entry/src/main/ets/pages/ProfileSubPages.ets
  ?? entry/src/main/ets/components/ReadRecordHeatmap.ets
  ?? entry/src/main/ets/data/ReadRecordOverview.ets
  ?? entry/src/main/ets/pages/ReadRecordOverviewPage.ets
  ?? tmp3/
  ```
  `docs/parity/BOOKSHELF.md` 有 18 insertions / 14 deletions 是**别人的**（`git diff --stat docs/parity/BOOKSHELF.md` 可复核）。**这批要往同一个文件加 6 行**，所以开工第一件事是确认对方已提交，否则你的 hunk 会和对方的混在一起。
- `tmp3/` 不要动、不要提交。
- **本批需要设备**（批 0 要实测开关），模拟器 `127.0.0.1:5555`，`hdc` = `D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe`。

## 你的产出

1. 改 3 个文档：`docs/parity/BOOKSHELF.md`、`docs/parity/STATUS.md`、`docs/KNOWN-ISSUES.md`。
2. 证据包 `N:\HarmonyProjects\tmp\keyboardassists-impl-evidence.md`，按第六节模板。
3. 逐批提交（`git add` 用显式路径，**禁 `git add -A`**，会吞 `tmp3/` 的 316 个文件）。

## 范围

| 批 | 做什么 | 改哪些文件 |
| --- | --- | --- |
| 0 | 实测两项开关的真实行为（**先不改任何文件**） | 无（只写证据包） |
| 1 | `BOOKSHELF.md` E 块追加 6 行 | `docs/parity/BOOKSHELF.md` |
| 2 | `BOOKSHELF.md` 块统计行与合计行按实跑重算 | 同上 |
| 3 | `STATUS.md:63` 新行 + `STATUS.md:124` 补登记 | `docs/parity/STATUS.md` |
| 4 | `KNOWN-ISSUES.md`「Android ZIP 兼容」节补一条 | `docs/KNOWN-ISSUES.md` |

**批 0 必须在批 1 之前**：6 行的状态列要用批 0 的实测结果落，不是照抄判断段（见 F16）。

## 不要做

来自判断段第七节，每条都对应一个会自然发生的误判：

1. **不要因为 `BackupRepository.ets:418` 的 `fileNames` 里有 `'keyboardAssists.json'`，就以为本地已有写出链路。** `fileNames`（`:414`）全仓零消费，`grep -rn 'fileNames' --include=*.ets entry/src/main/ets` 只有 `:414` 一行。
2. **不要因为 `:445` 在 `categoryOptions` 里，就以为「按键映射」是有数据支撑的类别。** 它只提供三样：界面一行文字（`AppBackupSettingsPage.ets:375`）、副文字一串文件名（`:376`）、`isIgnored` 反查用的 `files` 数组（`BackupRepository.ets:2336`）。
3. **不要为了「让 `keyboardAssists.json` 有内容可写」而新建表或补 `RdbSchema.ets`。** 上游那张表 32 条是书源规则语法符号（`@css:`、`<js>`、`{{}}`、`class`、`textNodes`、`useWebView`），不是键码；上游消费方也是零。
4. **不要把「阅读页翻页按键」当成这个类别的实现对象。** 那是 `prevKeyCodes`/`nextKeyCodes` 两个 preferences 键，属 `readConfig`。
5. **不要顺手做「键位映射编辑器」界面。** 上游没有（`grep -rn -i 'keyboardassist' app/src/main/java/io/legado/app/ui/` 零输出）。
6. **不要改 `BOOKSHELF.md:507` 那一行**（面板级，记 28 个开关画得出来）。本批加的是类别级行，两者并列不冲突。把 `:507` 的 `—` 改成 `keyboardAssists` 会让另外 27 类失去落点。
7. **不要在恢复主循环里给 `keyboardAssists.json` 加具名分支去「解析并落库」。** 本地没有该表，解析后无处可落。
8. **不要动 `STATUS.md:96`、`docs/BACKUP-RESTORE.md:138`/`:154` 里已有的表述。** 那些是叙述性事实，改动会牵连另外 15 个类别。本批只改 `STATUS.md:63` 与 `:124`。
9. **不要在没有实跑的情况下把任何一行改成 `已接`。** 改判必须带屏幕现象或复跑输出。
10. **不要改 `docs/e-reference/` 下任何文件**（E 端快照，不是本地现状）。

## 动笔前必读

1. `docs/PARITY-RULES.md:36`（状态只允许 `已接`/`未接`/`不适用` 三值，`不适用` 须写理由）、`:38`（**盘点单位是界面，不是按钮**）、`:76` 起第三节（`不适用` 的四类证据下限）、`:89`（一条都写不出就降级为 `未接`）、`:114` 起第五节（三段分工）。
2. `docs/parity/STATUS.md:43-49`（读/写/忽略项三列的 `✓`/`✗`/`—` 图例与表头六列）、`:96`（「查过、确认未接」的既有口径）。
3. `docs/parity/BOOKSHELF.md:486`–`:512` 整个 E 块（本批 6 行落在这里）。
4. 判断段报告 `N:\HarmonyProjects\tmp\keyboardassists-judge.md` 第三节 `:565`–`:576`（6 行原文）、第五节 `:637`–`:643`（完成态三条）。
5. `docs/KNOWN-ISSUES.md:39`–`:45`（「Android ZIP 兼容」节现状，批 4 要在这里补一条）。

## 已核实的硬事实（2026-11-06 实跑，可直接用）

### 本地侧

**F1** `entry/src/main/ets/data/BackupRepository.ets` 现 **2744 行**（判断报告写 `:405`/`:432` 时该文件更短，行号已整体后移 13 行）。与 `keyboardAssists` 相关的只有两行：
- `:418`（在 `:414 private static readonly fileNames: string[] = [` 起的数组里）：
  ```
      'txtTocRule.json', 'httpTTS.json', 'httpTtsVoices.json', 'keyboardAssists.json',
  ```
- `:445`（`categoryOptions` 数组里）：
  ```
      { key: 'keyboardAssists', title: '按键映射', files: ['keyboardAssists.json'] },
  ```
`grep -rn 'keyboardAssists' --include=*.ets entry/src/main/ets` → 只有 `:418` 与 `:445` 两行。
`grep -rn 'fileNames' --include=*.ets entry/src/main/ets` → 只有 `:414` 一行（**零消费**）。

**F2** `categoryOptions` 共 **28 项**（`:424`–`:452`），`keyboardAssists` 是**第 21 项**。末项是 `:451 { key: 'server', title: '服务器配置', files: ['servers.json'] }`。`static categoryOptionsList()` 在 `:459`。

**F3** 本地**没有这张表**：`grep -c 'CREATE TABLE' entry/src/main/ets/data/RdbSchema.ets` = **13**，无 `keyboardAssists`。

**F4** 备份侧门控链路（**已接线，这是本批最重要的实测对象**）：
- `:555 static async createBackup(` 接收 `ignoredCategories: string[]`
- `:570 await BackupRepository.copyPreservedEntries(context, stagingDirectory, ignoredCategories);`
- `:2237 private static async copyPreservedEntries(context: Context, targetDirectory: string, ignored: string[]): Promise<void> {`
- `:2244` 跳过判定：`BackupRepository.isIgnored(name, ignored)) { continue; }`
- `:2256` 未被跳过的才 `await fileIo.copyFile(sourcePath, targetPath);`
- `:2332 private static isIgnored(fileName: string, ignored: string[]): boolean {`，体内 `:2336 if (option !== undefined && option.files.includes(fileName) && ignored.includes(option.key)) { return true; }`
- 保留目录常量 `:331 private static readonly legacyDirectoryName: string = 'android-backup-entries';`，拼接点 `:469`/`:1000`/`:2238`

**F5** 恢复侧门控链路（**同样已接线**）：
- `:992 static async restore(`
- `:1028 if (entry === undefined || BackupRepository.isIgnored(entry.name, ignoredCategories)) { continue; }`
- `:1172` 无具名分支的条目走兜底 `await fileIo.copyFile(sourcePath, targetPath);` → 只进 `filesDir/android-backup-entries/`
- 预览侧 `:2158 private static buildRestoredEntrySummary(`，`:2165` 同样 `isIgnored(...)` 跳过

**F6** 忽略项持久化：`BackupRepository.ets:532 loadIgnoreLists` / `:548 saveIgnoreLists`，两个 preferences 键分别是 `:536 'backupIgnore'` 与 `:537 'restoreIgnore'`（**分开存**，上游备份侧传 `isBackup = true` 读另一份配置）。

**F7** 界面侧（`entry/src/main/ets/pages/AppBackupSettingsPage.ets` 现 **385 行**）：
- `:19 @Prop categoryOptions`、`:20-21 backupIgnoreKeys`/`restoreIgnoreKeys`、`:29-30` 两个回调
- `:126-128` 「恢复排除项」行 → `onSelect: () => this.activeSheet = 'ignoreRestore'`
- `:130-132` 「备份排除项」行 → `onSelect: () => this.activeSheet = 'ignoreBackup'`
- `:237-247` 两个 sheet 共用分支，`:239-244` 传 `options`/`ignoredKeys`/`onToggle`
- `:364 struct BackupIgnoreList`、`:372 ForEach(this.options, ...)`、`:375 Text(option.title)`、`:376 Text(option.files.join('、'))`、`:377-378 Toggle` + `onChange`

**F8** 状态传递链（`entry/src/main/ets/pages/Index.ets` 现 **8995 行**）：
`:520-521` 两个 `@State` → `:522 @State backupCategoryOptions = BackupRepository.categoryOptionsList();` → `:3722-3723` 载入 → `:8302 AppBackupSettingsPage({` → `:8307-8309` 传 `categoryOptions`/`backupIgnoreKeys`/`restoreIgnoreKeys` → `:8316-8317` 传两个回调 → `:5614`/`:5619 toggle` → `:5635-5638 saveIgnoreLists`
> 判断报告写的 `Index.ets:521`/`:8188`/`:5567-5570` 全部已漂，以上为实测值。

**F9** 备份/恢复调用点：`Index.ets:5311 createBackup(..., this.backupIgnoreKeys, ...)`、`:5352` 传入 `this.restoreIgnoreKeys`。

### 文档侧（**这一节最容易踩坑**）

**F10** `docs/parity/BOOKSHELF.md` 现 **680 行**，`scripts/parity-rows.py --file BOOKSHELF.md --detail` 实测：
```
BOOKSHELF.md  339  {'已接': 105, '未接': 231, '不适用': 3}
    E 备份恢复（整界面，跨类别的公共层）  13  {'已接': 3, '未接': 9, '不适用': 1}
```
E 块表格行位置：表头 `:496`，分隔行 `:497`，首行数据 `:498`（`备份设置页整体`），末行 `:510`（`本地书恢复期冲突规划`），`:511` 空行，`:512` 是 `### 这一块与其余四块的边界`。**6 行要插在 `:510` 之后、`:511`（空行）之前。**

**F11** **`BOOKSHELF.md` 的块统计行与合计行已经和实际不符，是别人留下的，不是你的错**：
- `:64` 统计行写 `| E 备份恢复（整界面，r295 新增，r296 补 1 行） | 13 | 3 | 9 | 1 |`（E 块这行是对的）
- 整张统计表在 `:56`（表头）到 `:66`（合计行），`:67` 空行，`:68` 说明段
- `:61` 写 `| B 书籍详情页与元数据 | 80 | 22 | 57 | 1 |`，实际 `24/55/1`
- `:62` 写 `| C 阅读进度与记录 | 35 | 17 | 17 | 1 |`，实际 `39/33/5/1`
- `:66` 合计写 `| 合计 | 335 | 87 | 245 | 3 |`，实际 `339/105/231/3`
> 原因：别的会话把 B、C 块改了但没同步统计行。**批 2 必须用 `parity-rows.py` 实跑结果重写整张统计表与合计行，不要在旧数字上做加法。**

**F12** `:560` 的合计句 `**全表合计 335 条：已接 87、未接 245、不适用 3，无 \`待定\`。**（A1 78 + A2 47 + A3 22 + B 80 + C 35 + D 53 + E 13 + F 7）` 同样要按实跑重算。

**F13** `:562` ZIP 类别汇总段里写着「**28 类里有 19 类在本表零行**（…`keyboardAssists`…）」。**这批 6 行落盘后 `keyboardAssists` 不再是零行**，19 类要改成 18 类，并从括号里删掉 `keyboardAssists`。

**F14** `docs/parity/STATUS.md`：
- `:49` 表头实测**六列**：`| 类别键名 | 条目 | 读 | 写 | 忽略项 | 涉及行 |`
- `:63` 原行：`| \`keyboardAssists\` | \`keyboardAssists.json\` | ✗ | ✗ | ? | **零行** |`
- `:124` 原行：`| [书籍总账](../../../../BOOKSHELF.md) | E（r295 新增） | 无——备份恢复流程本身不受任何类别的忽略开关控制，12 行全记 \`—\` |` —— 与文件现状（13 行、其中 `:510` 那行 ZIP 类别列写 `localBook`）不符，本批一并修正。

**F15** `docs/KNOWN-ISSUES.md` 现 **875 行**，`## Android ZIP 兼容` 在 `:39`，现有 5 条 bullet 在 `:41`–`:45`。

**F16** 判断段第三节 6 行的状态是：`未接`、`未接`、`未接`、`不适用`、`未接`、`未接`（第 4 行「该表的读者」判 `不适用`）。但判断段 2.4 同时写明「本地无该表的原生数据，勾与不勾不影响任何本地仓储」——**批 0 的实测可能推翻行 1、行 2 的 `未接`**（F4、F5 显示两个门控都已接线）。见批 0 的处理规则。

### 上游侧（供证据包引用）

**F17** `grep -rn 'keyboardAssistsDao' --include=*.kt app/src/main/java` 恰好 **4 行**：`data/AppDatabase.kt:323`、`di/appDatabaseModule.kt:86`、`help/storage/Backup.kt:196`、`help/storage/Restore.kt:253`。`grep -rn -i 'keyboardassist' app/src/main/java/io/legado/app/ui/` **零输出**。

**F18** `help/storage/BackupConfig.kt`：`:87 private const val dbKeyKeyboardAssists = "keyboardAssists"`、`:96 val dbIgnoreKeys = arrayOf(`、`:99` 含 `dbKeyKeyboardAssists`、`:104 val dbIgnoreTitle = arrayOf(`、`:126 val backupDbIgnoreKeys = dbIgnoreKeys`、`:129 fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean`。

**F19** 判断报告 2.2 引的 `AppBackupSettingsPage.ets` 第 432 行**已越界**——该文件现只有 385 行（`wc -l`），第 432 行不存在。`python scripts/anchor-check.py check ../tmp/keyboardassists-judge.md` 会报一条 `[OUT-OF-RANGE]` 指向它；判断段其余 131 条都在范围内。别照抄那个行号。

**F20** 判断段对 `KEYWORDS.md` 口径的说明：`keyboardAssists` 逐词在 `app/src/main/java` 口径命中 8、全仓 `.` 口径 9（多出 `app/src/test/java/io/legado/app/help/DefaultAssetPathsTest.kt`）。本批不涉及 `KEYWORDS.md`。

## 施工图

### 批 0：实测两项开关（不改任何文件）

这是本批唯一需要设备的一步，也是决定后面状态列怎么写的一步。

**0.1 造一份含 `keyboardAssists.json` 的合成 ZIP。** 取一份现有备份或手搓一个只有该文件的 ZIP（内容可以是 `[]`，本类别不解析它）。

**0.2 恢复一次，让保留目录里有这个文件。** 「我的 → 备份与恢复 → 从本地恢复 → 选该 ZIP → 导入此 ZIP」。然后：
```bash
export MSYS_NO_PATHCONV=1
HDC="D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
"$HDC" shell "ls -l /data/app/el2/100/base/io.legado.harmony/haps/entry/files/android-backup-entries/"
```
（目录名以 `:331` 常量与 `:469` 拼接为准；若路径因沙箱不可读，改用 App 内的恢复预览列表判断，并在证据包里写明用了哪条路。）

**0.3 备份侧实测。** 打开「备份与恢复 → 备份排除项」，找到第 21 项（文字「按键映射」、副文字 `keyboardAssists.json`），**打开**开关 → 创建备份 → `unzip -l` 新 ZIP，确认根条目里**没有** `keyboardAssists.json`；关掉开关再备份一次 → 该条目**出现**。

**0.4 恢复侧实测。** 打开「恢复排除项」，关掉/打开「按键映射」各恢复一次同一份 ZIP：
- 关掉（即不忽略）→ 该文件落进 `filesDir/android-backup-entries/`，且出现在恢复预览列表里
- 打开（即忽略）→ `:1028` 直接 `continue`，**既不落保留目录也不出现在预览列表**

**0.5 记录判据。** 把 0.3 与 0.4 的每一条写成「命令/操作 → 实际输出/屏幕现象」，进证据包。

**0.6 状态列的决定规则（重要）：**
- 若 0.3、0.4 的实际行为与判断段给的那两行「差异说明」里描述的上游行为一致（勾掉后该文件不出现 / 不导入），**状态列仍按判断段给的 `未接` 落盘**，并在「差异说明」末尾追加一句「实测见 `tmp/keyboardassists-impl-evidence.md` 第 0 节；行为已与上游一致，是否改判 `已接` 属判断段复核范围」。
- 若实测发现行为**不一致**（例如开关根本不生效），把不生效的那一环（哪一行代码、什么现象）写进证据包，状态同样保持 `未接`，并在差异说明里补上实际断点。
- **你不动状态列。** 改判不是实现方的活——但你必须把实测结果写清，让判断段能据此复核。

### 批 1：`BOOKSHELF.md` E 块追加 6 行

6 行原文在判断段报告第三节 `:571`–`:576`，**直接搬，只做三处改动**：

1. **行号全部换成 F1–F9 的实测值**（判断段那些 `:405`/`:432`/`:990`/`:1115`/`:2102`/`:2174`/`:2181`/`:2193`/`:2202-2209` 全部已漂）。
2. **「本地位置」列里 `pages/AppBackupSettingsPage.ets:130-132`/`:126-128`/`:237-247`/`:372-379`** 换成 F7 的实测值（注意判断报告把目录写成了 `appBackupSettingsPage.ets`，正确是大写 P 且在 `pages/` 下）。
3. 状态列按批 0 规则处理。

插入位置：`:510` 之后、`:511` 之前（E 块表格末尾）。

**行内容要点（供核对，完整原文见判断段）**：
- 行 1 备份忽略列表「键盘辅助」→ 本地 `isIgnored`（`:2332`）→ `copyPreservedEntries`（`:2244`）
- 行 2 恢复忽略列表「键盘辅助」→ 本地 `:1028` 跳过 + `:2165` 预览跳过
- 行 3 数据来源（32 条默认值）→ 本地无表（13 张 `CREATE TABLE` 里没有）
- 行 4 该表的读者 → `不适用`（上游 DAO 8 成员里 5 个零引用，F17 的 4 行全在备份/恢复/建表/DI）
- 行 5 恢复落地方式（具名分支）→ 本地无具名分支，走 `:1172` 兜底
- 行 6 备份写出方式（从库取全表）→ 本地无数据源，只有保留目录副本经 `:2256` 原样拷出

**验收**：`python scripts/parity-rows.py --file BOOKSHELF.md --block E --detail` 应得 **19 = 3 / 14 / 2**。

### 批 2：块统计行与合计行重算

**不要做加法。** 先跑：
```bash
python scripts/parity-rows.py --file BOOKSHELF.md --detail
```
把 `:56`–`:66` 整张统计表按输出逐行重写（B 的 22/57→24/55、C 的 35→39 等**别人留下的偏差一并修对**），再改 `:560` 的合计句。预期结果（若批 1 落盘无误）：

| 块 | 条数 | 已接 | 未接 | 不适用 |
| --- | --- | --- | --- | --- |
| E 备份恢复 | 19 | 3 | 14 | 2 |
| 合计 | 345 | 105 | 236 | 4 |

（E 块 `不适用` 从 1 变 2 是因为行 4 判 `不适用`。）

**同时改 `:562` 的 19 类 → 18 类，并从括号里删掉 `keyboardAssists`**（见 F13）。

**验收**：统计表逐行与 `parity-rows.py --detail` 输出一致；`python scripts/parity-pipes.py` 与 `python scripts/doc-links.py` 均 OK。

### 批 3：`STATUS.md` 两处

3.1 `:63` 换成（六列，见 F14）：
```
| `keyboardAssists` | `keyboardAssists.json` | ✗ | ✗ | ✓ | [书籍总账](../../../../BOOKSHELF.md) E = **6 行**（r336 判断段建行，E 块由 13 行增至 19 行；面板级见 E `:507`，类别级见 E 新增 6 行） |
```
改动依据：
- 「读」保持 `✗`：本地恢复无具名分支，只经 `:1172` 原样归档，不落原生仓储
- 「写」保持 `✗`：本地不从原生数据生成该文件
- 「忽略项」`?` → `✓`：`isIgnored`（`:2332`）对该类别有判定路径，`:1028`/`:2165`/`:2244` 三个调用点均生效
- 「涉及行」`**零行**` → 指向 E 块 6 行

3.2 `:124` 换成：
```
| [书籍总账](../../../../BOOKSHELF.md) | E（r295 新增） | `localBook`（`:510`）、`keyboardAssists`（r336 追加 6 行）；其余 12 行记 `—` |
```

**验收**：`grep -n 'keyboardAssists' docs/parity/STATUS.md` 只有 `:63` 与 `:96`；`scripts/parity-rows.py --file STATUS.md --list` 不含 `?`。

### 批 4：`KNOWN-ISSUES.md` 补一条

在 `:39` 的 `## Android ZIP 兼容` 节、现有 5 条 bullet 之后追加：
```
- `keyboardAssists`：本地无该表（`data/RdbSchema.ets` 13 张 `CREATE TABLE` 无此项），恢复时该条目只进保留目录（`data/BackupRepository.ets:1172`），备份时仅当保留目录存有副本才原样拷出（`:2256`）。上游该表的业务消费方为零（`grep -rn 'keyboardAssistsDao' --include=*.kt app/src/main/java` 恰 4 行，全在备份/恢复与建表/DI）。忽略项一侧本地有效，但跳的是 ZIP 条目而非数据库行。
```

## 每批必做

1. **改前跑一次锚点校验**（交接件抗漂移规约 `docs/PARITY-RULES.md:155` 第六节）：
   ```bash
   python scripts/anchor-check.py check ../tmp/keyboardassists-judge.md
   ```
   报告 `[OUT-OF-RANGE]` 或 `[FILE-GONE]` 说明行号已变，按脚本给的新位置走，**不要重读整份 704 行**。
2. **改后用显式路径提交**：`git add -- docs/parity/BOOKSHELF.md`（或对应文件）。**不 `git add -A`。**
3. 提交信息用中文，写清「改了什么、为什么」。

## 证据包模板

`N:\HarmonyProjects\tmp\keyboardassists-impl-evidence.md`，按此结构：

```
# keyboardAssists 实现段证据包
## 0. 开工基线
（两个仓库的 git log -1 + status 原文）
## 1. 批 0 实测（两项开关）
0.1 合成 ZIP 构造方式
0.2 恢复后保留目录 ls 输出
0.3 备份侧：开 → unzip -l 输出（无该条目）；关 → unzip -l 输出（有该条目）
0.4 恢复侧：不忽略 → ls 与预览列表；忽略 → ls 与预览列表
0.5 结论：与判断段差异说明是否一致（只写现象，不写"已接/已完成"）
## 2. 批 1–4 的改动
（每批：改了什么文件、改了几行、验收命令原文与输出）
## 3. 校验输出
anchor-check / parity-rows / parity-pipes / doc-links 四条的原文
## 4. 卡点
（没做完的批、没查到的项，写「未查到」并附命令）
```

## 硬约束

- **不写「已完成」「已对齐上游」「已验证」「基本完成」。** 只交证据。
- **状态只写三值 `已接`/`未接`/`不适用`。** 不写「部分接」「基本完成」「待定」。
- 某一行做不完就留着，在证据包写清卡在哪，**不要改状态骗进度**。
- 文档校验通过 ≠ 内容正确；`parity-rows.py` 跑绿只说明列数对得上。
- **改 python 脚本与改 md 不要在同一文件上来回切**（先脚本改再 `edit` 必报 `FS_STALE_VERSION`，见 `docs/CODE-CONVENTIONS.md` 第六节）。
- `docs/parity/BOOKSHELF.md` 与 `STATUS.md` 的换行符：`git` 提示 `LF will be replaced by CRLF` 是仓库正常行为；用脚本写时保持文件原换行符。
- 代码注释用中文；本批虽不动 `.ets`，若确需补注释，写"为什么"不写"是什么"。

## 完成态

1. `python scripts/parity-rows.py --file BOOKSHELF.md --detail` 输出 E 块 19 行、全表 345 行，且统计表与合计句与之逐字一致。
2. `grep -n 'keyboardAssists' docs/parity/STATUS.md` 只有 `:63`、`:96` 两行，其中 `:63` 忽略项列是 `✗`/`✓` 组合、涉及行指向 `BOOKSHELF.md` E 块、**不再出现 `?` 与「零行」**。
3. 证据包第 1 节有批 0 的四段实测输出（0.2/0.3/0.4 各一份原文），且明确写了「与判断段差异说明是否一致」。
4. 逐批提交号、卡点清单齐全；`git status --short` 里除别人的未提交项与 `tmp3/` 外，只剩你已提交的内容。
