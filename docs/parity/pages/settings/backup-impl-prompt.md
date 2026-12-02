# 备份与恢复页 · 界面与功能完整实现

> 目标页：`entry/src/main/ets/pages/AppBackupSettingsPage.ets`（473 行，5 个 `@Component`）。
> 对标：上游 `legado-with-MD3/app/src/main/java/io/legado/app/ui/config/backupConfig/` 五文件 + `help/storage/BackupConfig.kt` + `help/storage/Backup.kt`。
> 依据：`tmp/settings-backup-uicheck/property-diff-backup.md`（253 行 / 116 属性行：✓15 / ⚠91 / ⚠*10，一致率 12.9%）。

---

## 一、这份任务书是什么

这是一份**实现提示词**。它要求你把这一页的界面与后端功能都做到与上游一致，并把改动记账。它不要求你做判断、不做取舍、不写方案。

### 1.1 你要交付什么

1. **代码改动** —— 页面文件、以及它牵动的 `pages/Index.ets` 回调宿主、`lib/WebDav*.ets`、`data/BackupRepository.ets`。
2. **记账** —— 在 `docs/VALIDATION.md` 追加一节，逐条写「哪一处、原来什么样、现在什么样、`文件:行号`」。
3. **回写对照表** —— 把 `tmp/settings-backup-uicheck/property-diff-backup.md` 里被你改掉的行，结论从 `⚠` 改到 `✓`，并在该行末尾追加 `（批 N 已改，见 VALIDATION rXXX）`。表里没改的行不许动。

### 1.2 禁词

正文与提交信息里不许出现下列 13 个词（引用上游原文或文档原文时必须带引号并注明出处，不算）：

`已接` `未接` `不适用` `要接` `不接` `应该` `建议` `可以补` `实现思路` `优先级` `工作量估计` `风险` `这是 bug`

### 1.3 边界

- **这一轮不连设备。** 全部改动靠静态代码与构建验证。要跑起来看效果，留给验收轮。
- 不许申请任何账号、不许连任何真实 WebDAV 服务器。测试用 `WebDavSync.test` 的失败分支（账号密码为空）即可。
- 不许改 `entry/src/main/ets/pages/ReadAloudPlayerPage.ets`、`components/PullRefreshIndicator.ets`、`components/typography/` —— 那是别的批次的地盘。
- 不许动 `entry/src/main/resources/base/profile/main_pages.json` —— 本页不是独立路由页，是 `pages/Index.ets` 的 `profileSubpage` 分支（`:12682`）。

---

## 二、起点

### 2.1 两仓基线

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log -1 --format='%h %ad %s' --date=short
git status --short

cd /n/HarmonyProjects/legado-with-MD3
git log -1 --format='%h %ad %s' --date=short
git status --short
```

**两仓都必须先 commit 或在干净状态开工。** 工作区里不属于本次的改动（别人并行会话的产物）不许 `git add`，也不许 `git checkout` 掉。

### 2.2 先读这五个上游文件，一个都不许跳

| 文件 | 行数 | 读它干什么 |
|---|---|---|
| `ui/config/backupConfig/BackupConfigContract.kt` | 97 | UiState 9 字段 / Sheet 7 项 / Dialog 3 项 / Intent 37 项 / Effect 6 项 —— 这是本次要复刻的**数据契约** |
| `ui/config/backupConfig/BackupConfigScreen.kt` | 544 | 组 1 九行 / 组 2 七行 / 7 个弹层 / 3 个对话框的实际排布 |
| `ui/config/backupConfig/BackupConfigViewModel.kt` | 414 | 每个 Intent 的落点、联动规则、静默返回条件 |
| `ui/config/backupConfig/BackupRestoreOptionSheets.kt` | 70 | 两张选项弹层的图标与文案 |
| `help/storage/BackupConfig.kt` | 190+ | 四个忽略清单的键表与标题表（`dbIgnoreKeys` `:96` / `dbIgnoreTitle` `:107` / `ignoreKeys` `:145` / `backupIgnoreKeys` `:171`） |

**这五个文件只对应这一个页面。** 上游的 UDF（Contract + ViewModel）是每页一份、不跨页复用：`BackupConfigViewModel` 全仓只有 4 行引用（`di/appModule.kt:287` 的 import、`di/appModule.kt:644` 的 `viewModelOf(::BackupConfigViewModel)`、`ui/config/backupConfig/BackupConfigScreen.kt:74` 的 `koinViewModel()`、`ui/config/backupConfig/BackupConfigViewModel.kt:22` 的类定义），删掉它没有任何别的调用点受影响。本地目前也只有 `entry/src/main/ets/viewmodel/BackupConfigViewModel.ets` 一份，12 个 `*SettingsPage.ets` 里其余 11 个仍是 `@Prop` + 回调上抛。所以本次照 Contract 复刻的只是**备份页这一页**的数据契约，不要顺手把这套 UDF 推广到别的设置页——那会把「补齐备份页」变成「重构 12 个页面」。依据见 `docs/ARCHITECTURE.md` 的 5.5。

### 2.3 上游的四份清单是本次最容易做错的地方

`help/storage/BackupConfig.kt` 里有两个**维度**，不是一个列表：

**配置维度 9 项**（`ignoreKeys` `:145-155`）—— `readConfigKey` / `PreferKey.themeMode` / `themeConfigKey` / `coverConfigKey` / `PreferKey.bookshelfLayout` / `PreferKey.showRss` / `PreferKey.threadCount` / `localBookKey` / `mangaKey`。

**数据库维度 19 项**（`dbIgnoreKeys` `:96-105`）—— `dbKeyBookmark` `dbKeyBookGroup` `dbKeyBookSource` `dbKeyRssSource` `dbKeyRssStar` `dbKeyReplaceRule` `dbKeyReadRecord` `dbKeySearchHistory` `dbKeySourceSub` `dbKeyTxtTocRule` `dbKeyHttpTts` `dbKeyKeyboardAssists` `dbKeyDictRule` `dbKeyHomepageModules` `dbKeyHomepageCustomSets` `dbKeyHighlightRule` `dbKeyHighlightTagRule` `dbKeyTagGroupRule` `dbKeyServer`。

**两套配置各有一份**（恢复侧 / 备份侧）：

| 侧 | 配置维度 | 数据库维度 |
|---|---|---|
| 恢复忽略 | `ignoreConfig`（9 项，`ignoreKeys`） | `dbIgnoreConfig`（19 项，`dbIgnoreKeys`） |
| 备份忽略 | `backupIgnoreConfig`（9 项，`backupIgnoreKeys`） | `backupDbIgnoreConfig`（19 项，**`backupDbIgnoreKeys = dbIgnoreKeys`，`:126` 直接别名**） |

⚠ **`:126` 那行是别名不是复制**：备份侧与恢复侧的数据库清单共用同一个 `arrayOf`。所以你在本地实现时也不能把两边的键表写成两份独立常量 —— 写两份就会出现「加了一项、只加一半」。

### 2.4 动代码之前，先把对照表审到「连续两轮 0 新发现」

**这是整份任务书的前置闸门：没等到连续两轮复查都不再出新发现，不许改第一行代码。**

依据文件 `tmp/settings-backup-uicheck/property-diff-backup.md`（253 行 / 116 属性行）。它是上一轮按「属性 / 上游（行号 + 代码原文）/ 本地（行号 + 代码原文）/ 结论」逐条列出来的，**不是标本，是待审对象** —— 本任务书已经实证它有错（见 2.4.2），所以它连「可作为起点」都要先重新确认一遍。

#### 2.4.1 为什么要求「连续两轮」

一轮 0 发现可能是巧合：恰好这一轮扫的视角本来就看不到那类问题。只有当**换过视角、换过关键词**的下一轮仍然是 0，才算收敛。

| 情况 | 判定 | 能否开工 |
|---|---|---|
| 第 1 轮出 N > 0 条新发现 | 继续第 2 轮 | 否 |
| 第 1 轮就是 0 | **不算数**（第 1 轮必有发现，至少 2.4.2 那两条已知错项） | 否 |
| 第 1 轮 0、第 2 轮 0 | **仍然不算数** —— 第 1 轮 0 说明没查干净 | 否 |
| 第 N–1 轮与第 N 轮连续都是 0，且两轮主视角不同 | 收敛 | 可以 |

**下面所有「新发现 N 条」都只数差距**：遗漏 / 自造 / 偏差三类都算（口径见 2.4.5）；**只有「纯文档笔误且不改变代码方向」不进 N**。

换句话说：**至少要跑三轮**（前两轮必有产出，第三轮换个视角确认空手而归不算「又发现」的那一轮才是收敛轮）。这里要的严格形式是「相邻两轮，各自换了视角与关键词，都没有新发现」。

#### 2.4.2 已知错项：第 1 轮最先核这两条

这两条是本任务书作者实读上游与本地后的结论，复核必须给出**你自己的行号**，不许照抄下面这两行：

1. **「上游备份路径弹层是三项（系统目录 / 输入 URL / 上传 URL）」是错的。** `FilePickerSheet` 是通用组件，五个卡位都 `?.let` 才渲染；备份页只传 `onSelectSysDir`（`BackupConfigScreen.kt:288`/`:294`），实际只有**一张**卡。若你也得出「一张」，就把「对照表写三项、实为一项」记成一条**事实错误**。注意：按 2.4.5 的例外，**它改变批 3 的改法方向，要进 N**，不能当纯文档笔误划掉。
2. **「本地无 `BackupOptions` / `RestoreOptions` 弹层」是错的。** 本地 `pages/AppBackupSettingsPage.ets:257-263` 与 `:264-271` 就是这两个弹层（三卡 / 两卡），卡名与回调都能对上。真差异是**形态**（整宽横条、无图标、带副标题 vs 上游两列网格 100dp 见方、单行 13sp）与**禁用态**（本地预置 `disabled`，上游点了才判断）。若确认如此，同样是事实错误 —— **同样改变批 3 方向，进 N**。

这两条之所以必须最先核：**它们决定了批 3 是「新建结构」还是「改形态」**，判错会让整批工作方向相反。

#### 2.4.3 每轮必须换视角，不许同向重扫

同一视角连扫两轮，第二次必然是 0 —— 那不是收敛，是原地转。

| 视角 | 方向 | 做法 | 这类问题通常漏在哪 |
|---|---|---|---|
| **A 上游 → 本地** | 从上游每个可见元素出发找本地落点 | 逐个 composable / 属性 / 文案 key 去本地搜，找不到就记 | 上游有、对照表没列的行；上游同一条被拆成本地两条 |
| **B 本地 → 上游** | 从本地每个元素出发找上游出处 | 本地每个 `@Builder` / `Text` / 回调 / 常量去上游搜，找不到就是自造项 | 本地自造（要记账或删）；本地重复造上游已有的 |
| **C 键名层** | 键名 / 常量 / string key | 四个 JSON 的 28 个 key、`PreferKey.*`、`R.string.*` 逐个找写入点与消费点 | 键存在但零消费者；写入点与读回点数量不等 |
| **D 行为层** | 回调 / intent / effect | 每个 `onXxx` 回调找它的落点，每个 effect 找发送方 | 有回调没界面（`onRestoreFromWebDav` 这类）；有界面没回调 |

每轮选**一个主视角 + 一个交叉验证视角**（例如主 A、交叉 C），下一轮主视角必须换成 B 或 D。

**B 视角查出来的是「自造项」，同样进 N** —— 它是查自造的唯一来源，跳过它等于默认本地一行都没多做。顺着本地一个元素找到上游出处时，往往还会看见上游在同一处**还有几样本地没有**的东西，那也是差距。**A 视角是正面来源，B 视角是反证来源，两轮各跑一次。**

#### 2.4.4 复查产出

写到 `tmp/backup-impl-audit.md`，每轮一个 `## 第 N 轮` 小节，四段：

1. **本轮主视角与交叉视角** —— 写清为什么这轮选这两个。
2. **新发现表** —— **形状照 `tmp/property-diff-template.md` 第三节与第四节，不另立一套**：6 列 `# | 属性 | 上游（行号 + 代码原文） | 本地（行号 + 代码原文） | 形态 | 结论`。`形态` 只填 **遗漏** / **自造** / **偏差**；`结论` 用五档符号（`✓` `⚠` `⚠*` `❓` `🚫`）。**首见轮次写在 `#` 列里**，形如 `R2-D-3`（第 2 轮、D 区、第 3 条），不另设列。三类形态都进 N。**纯文档笔误不进这张表**，直接写笔记修正表（除非它改变代码方向，见 2.4.5）。旧项不重列。
3. **命令与原始输出** —— 这轮跑了哪些命令、关键词是什么、命中怎么处置，逐条贴。
4. **本轮结论** —— 新发现 N 条；若 N = 0，还要写「本轮扫了哪些文件（数量）、用了哪些关键词（列表）」，否则 0 不认。

#### 2.4.5 什么算「差距」：以上游为清单，双向比对

**判据一句话：把上游当成一份清单，逐项问「本地这一项在哪」。对不上就是差距。**

基准是**上游**。不是「本地改完和上游差多少」，也不是「本地自己缺什么」。**双向**都要看：

| 方向 | 形态 | 例子 | 怎么处置 | 进不进 N |
|---|---|---|---|---|
| 上游有、本地没有 | **遗漏** | 上游有「网络恢复」卡而本地没有；上游七行而本地六行 | 补齐 | **进** |
| 上游没有、本地有 | **自造** | 本地多一句「关闭」文字、多一条副标题、多一个上游没有的开关 | 删掉（「上游没有的本地也不要有」） | **进** |
| 上下游都有但不一样 | **偏差** | 文案「备份到 WebDAV」vs 上游「备份至网络」；整宽横条 vs 两列 100dp 网格；点开关即存 vs 关面板才存 | 改成上游的样子 | **进** |

**三种都是真差距，都进 N。** 本地自造不是「另一类问题」，它和遗漏一样是与上游不一致 —— 而且它是唯一会让「补齐」变成「补齐后又多出一套」的东西，越是自造越要在开工前查清。

**「上游可感知」的边界**：站在上游 App 前，用户**看得见、点得到、读得出**的东西。就这七类，别扩也别缩：

| 类别 | 上游可感知什么 | 本地对不上的样子 |
|---|---|---|
| 入口 | 一个能点的卡片 / 按钮 / 图标 / 菜单项 | 缺；或多出上游没有的；或恒 disabled 而上游在同样条件下可点 |
| 行 / 开关 / Tab | 页面上的一行、一个 Switch、一个页签 | 少一行 / 多一行；少一个开关 / 多一个；两个 Tab 变一张平铺列表 |
| 文案 | 屏幕上的一句字 | 该有的字没有；多出上游没有的字；写的是另一句 |
| 弹层 | 点完之后出现的那一层，以及层里的内容 | 点了不弹；弹了但少一块；或弹出一个上游根本没有的层 |
| 状态 | Loading 遮罩、空态、错误态、禁用态、测试中 | 该出现的那一刻没有；或多出上游没有的态 |
| 行为 | 一次点击引发的可见结果 | 结果不同；该走的一步没有；多走了一步 |
| 视觉形态 | 布局排布、尺寸档、图标有无 | 排布 / 尺寸档 / 图标与上游不同 |

**不在这七类里的一律不算差距**：内部数据结构、函数怎么拆、类叫什么、注释怎么写、文件多少行、封装了几层。上游自己也看不见这些。

**唯一两种不进 N 的情况，除此之外没有第三种**：

1. **上游不可感知的实现细节** —— 上面那句话列的那些。要豁免就必须写明「上游这一处没有对应结构，证据是 `文件:行号`」。
2. **纯文档笔误** —— 只改 md 的措辞或行号漂移，**不改变任何一行代码的方向**。这类进「笔记修正」表。

**特别注意第 2 类的边界**：如果一条笔误会让人做出相反的改法（例如「本地没有某弹层」其实有，照它写就会重建一套），**它不算纯文档笔误，要进 N** —— 它改变代码方向。

**轻微不构成豁免**：圆角差 1vp、字号差 0.5fp、色值差 1–2 个 hex 位 —— 这些仍然是与上游不一致，仍然进 N，只是标注「轻微」。不许因为「反正看不出」就把它们从表里划掉：判「看不出」本身就要给出上游值与本地值两个数字。

**一条反向规定：「平台做不到」不构成不算的理由。** 上游可感知、本地受平台限制做不出来的，**仍然进 N** —— 记账里写「做不到 + 缺哪条 API + 别处有没有等价物」。判「平台做不到」必须给出 SDK 声明文件的具体行号；给不出行号，一律当作「能做但没做」。

**两处最容易走偏的地方**：

- 「本地虽然没有这个入口，但功能本身在别处有」→ **仍算差距（遗漏）**。判据是**位置**，不是功能存不存在。
- 「本地这个做得比上游好」→ 仍是差距（偏差），照上游改。**不许拿一处多做的去抵消另一处少做的** —— 两个方向分开记账，不许对冲。

**三类差距、笔记修正各一张表，都放在 `tmp/backup-impl-audit.md` 末尾**；笔记修正不进 N（除非它改变代码方向），其余三张全部进 N。收敛之后它们仍要进第八批的记账；自造项还要在第八批里逐条给出删除落点。

#### 2.4.6 不许拿这些当收敛理由

- 「又看了一遍，没发现」—— 不贴扫了哪些文件、哪些关键词，这句不成立。
- 把上一轮的发现重抄一遍算新发现 —— 要么永远不收敛，要么假装收敛。
- 时间紧 / 已经改了很多 / 剩下的估计都是小问题 —— 一条都不许。
- 只扫 `AppBackupSettingsPage.ets` 一个文件就说收敛 —— 这个页面有 15 个回调的宿主在 `pages/Index.ets`，只扫一个文件等于没扫行为层。
- 把自造项或偏差项从表里划掉 —— 「反正不是遗漏」不是理由，这三类都进 N；也不许拿一处多做去抵扣另一处少做。

#### 2.4.7 收敛记账

收敛后写一张总表进 `tmp/backup-impl-audit.md` 末尾，形如：

```text
轮次  主视角  交叉视角  新发现  累计
 1      A        C       N1     N1
 2      B        D       N2     N1+N2
 3      D        A       0      N1+N2      ← 收敛轮 1
 4      C        B       0      N1+N2      ← 收敛轮 2，闸门打开
```

表中的数字**只数差距**：遗漏 / 自造 / 偏差三类都算（口径见 2.4.5）。纯文档笔误另开「笔记修正」表，不写进这张。

最后两轮必须相邻、视角不同、都 0。**这两行没有，不许开工。**

#### 2.4.8 复查用的基础命令

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
# 对照表本身的行数与属性行数（先确认它会变，别拿旧数字）
wc -l ../tmp/settings-backup-uicheck/property-diff-backup.md
grep -c '^|' ../tmp/settings-backup-uicheck/property-diff-backup.md

# 本地页面的回调与状态面（B/D 视角起点）
grep -n '@Builder\|@State\|@Prop\|on[A-Z][A-Za-z]*' entry/src/main/ets/pages/AppBackupSettingsPage.ets | head -60

# 15 个回调的宿主（D 视角必查，只扫本页会漏）
grep -n 'AppBackupSettingsPage(' entry/src/main/ets/pages/Index.ets
```


---

## 三、你的产出：先把这七个枚举/状态建起来

### 3.1 上游的数据契约（`BackupConfigContract.kt`）

```
BackupConfigUiState（:10-19，9 字段）
  settings: BackupSettings           ← 11 个配置项
  activeSheet: BackupConfigSheet?     ← 当前弹层
  activeDialog: BackupConfigDialog?   ← 当前对话框
  backupNames: ImmutableList<String>  ← 远端备份文件名列表
  ignoreItems / backupIgnoreItems     ← 配置维度 9 项（恢复侧/备份侧）
  dbIgnoreItems / backupDbIgnoreItems ← 数据库维度 19 项（恢复侧/备份侧）

BackupIgnoreItem（:22-26）  key / title / checked

BackupConfigSheet（:28-36，7 项）
  ChooseBackupPath / ChooseBackupAndRun / BackupOptions
  RestoreOptions / RestoreFiles / IgnoreRestoreItems / IgnoreBackupItems

BackupConfigDialog（:38-47，3 项）
  WebDavAuth(account, password, passwordVisible=false)
  ConfirmLocalRestoreFallback(error: String?)
  Loading(@StringRes titleRes)
```

### 3.2 本地现状（`AppBackupSettingsPage.ets`）

| 上游 | 本地 | 差距 |
|---|---|---|
| `enum BackupConfigSheet` 7 项 | `@State activeSheet: string`（`:53`），7 个字符串分支 | 字符串无编译期约束，打错字静默落到无内容分支 |
| `enum BackupConfigDialog` 3 项 | **不存在**，全塞进 8 分支的同一个 `bindSheet` | 对话框与弹层混成一层 |
| `UiState` 单对象 | 10 个 `@Prop`（`:23`-`:32`）+ 22 个 `@StorageProp`（`:110`-`:114`）分散 | 无单一状态源 |
| `Intent` 37 项 | 15 个回调（`:33`-`:52`）+ 页面内部 `@State` | 页面自己改状态，回调只管「动作外发」 |

### 3.3 批 1 要做的（数据契约，不含界面）

在 `AppBackupSettingsPage.ets` 顶部（`@Component` 之前）建立：

```typescript
// 弹层分支：对应上游 BackupConfigSheet 七项
enum BackupSheetKind {
  NONE = 'none',
  CHOOSE_BACKUP_PATH = 'chooseBackupPath',
  CHOOSE_BACKUP_AND_RUN = 'chooseBackupAndRun',
  BACKUP_OPTIONS = 'backupOptions',
  RESTORE_OPTIONS = 'restoreOptions',
  RESTORE_FILES = 'restoreFiles',
  IGNORE_RESTORE_ITEMS = 'ignoreRestoreItems',
  IGNORE_BACKUP_ITEMS = 'ignoreBackupItems'
}

// 对话框分支：对应上游 BackupConfigDialog 三项
enum BackupDialogKind {
  NONE = 'none',
  WEBDAV_AUTH = 'webDavAuth',
  CONFIRM_LOCAL_RESTORE_FALLBACK = 'confirmLocalRestoreFallback',
  LOADING = 'loading'
}

// 忽略项：上游 BackupIgnoreItem 三字段
interface BackupIgnoreItem {
  key: string;
  title: string;
  checked: boolean;
}
```

**不许把上游 7+3 压成 8 个字符串。** 弹层与对话框是两种宿主（`bindSheet` 与 `CustomDialogController`/`bindContentCover` 或项目内既有对话框组件），压在一起就永远分不开「关闭即提交」与「关闭即丢弃」这两种语义 —— 上游 `IgnoreItemsSheet` 的 `onDismissRequest` 是 Save（`BackupConfigScreen.kt:354`/`:378`），而 `WebDavAuth` 对话框的 dismiss 是 `DismissDialog`（`:466`）。这两个行为相反。

### 3.4 批 1 的验收

```bash
# 三个符号必须存在且被引用
grep -n 'enum BackupSheetKind' entry/src/main/ets/pages/AppBackupSettingsPage.ets
grep -n 'enum BackupDialogKind' entry/src/main/ets/pages/AppBackupSettingsPage.ets
grep -n 'interface BackupIgnoreItem' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 旧的字符串分支必须已经换掉（0 命中）
grep -n "activeSheet = '" entry/src/main/ets/pages/AppBackupSettingsPage.ets
```

第三条期望 `0` 命中 —— 若还有残留，说明只改了一半。

---

## 四、批 2：组 1「WebDAV 设置」九行

### 4.1 上游这九行的原文（`BackupConfigScreen.kt:169-231`）

```kotlin
SplicedColumnGroup(title = R.string.web_dav_set) {
    // 1
    InputSettingItem(
        title = R.string.web_dav_url,
        description = R.string.web_dav_url_s,
        defaultValue = "",
    )
    // 2
    ClickableSettingItem(
        title = R.string.web_dav_account,
        description = R.string.web_dav_account_d,
        onClick = { sendIntent(BackupConfigIntent.OpenWebDavAuth) },
    )
    // 3
    InputSettingItem(title = R.string.sub_dir, defaultValue = "legado")
    // 4
    InputSettingItem(title = R.string.webdav_device_name, defaultValue = "")
    // 5
    ClickableSettingItem(
        title = R.string.test_sync_t,
        description = R.string.test_sync_d,
        onClick = { sendIntent(BackupConfigIntent.TestWebDav) },
    )
    // 6
    SwitchSettingItem(R.string.sync_book_progress_t, R.string.sync_book_progress_s)
    // 7
    if (settings.syncBookProgress) {
        SwitchSettingItem(R.string.sync_book_progress_plus_t, R.string.sync_book_progress_plus_s)
    }
    // 8
    SwitchSettingItem(R.string.auto_check_new_backup_t, R.string.auto_check_new_backup_s)
    // 9
    DropdownListSettingItem(
        title = R.string.backup_sync_mode,
        description = R.string.backup_sync_mode_summary,
        displayEntries = stringArrayResource(R.array.backup_sync_mode),
        entryValues  = stringArrayResource(R.array.backup_sync_mode_value),
    )
}
```

### 4.2 本地现状（逐行）

| # | 上游 | 本地 | 位置 |
|---|---|---|---|
| 1 | `InputSettingItem` 行内输入 + 默认值兜底 | `BackupActionRow` + `openSettingInput('url', …)` 跳出 `bindSheet` | `:321-325`（`inputKey` 五路） |
| 2 | `ClickableSettingItem` → `OpenWebDavAuth` | `BackupActionRow` + `openWebDavAuth()` 跳出 `bindSheet`（`webdavAuth` 分支） | `:80-85` / `:270-320` |
| 3 | `InputSettingItem(sub_dir, defaultValue = "legado")` | 同一个 `input` 分支，`inputKey='dir'`，**无默认值提示** | `:321-325` |
| 4 | `InputSettingItem(webdav_device_name)` | `inputKey='deviceName'` | `:321-325` |
| 5 | `ClickableSettingItem(test_sync)` | `BackupActionRow` → `onTestWebDav` | `:40` / `:12701` |
| 6 | `SwitchSettingItem(sync_book_progress)` | `BackupPreviewSwitchRow`（透明行） | `:392-414` |
| 7 | `if (syncBookProgress) SwitchSettingItem(plus)` | 常驻，**无 `if` 保护** | 同上 |
| 8 | `SwitchSettingItem(auto_check_new_backup)` | `BackupPreviewSwitchRow` | 同上 |
| 9 | `DropdownListSettingItem` 行右下拉 | `BackupActionRow` → `openSettingInput('syncMode')` 底部弹层，三项 | `:342-365` |

### 4.3 逐行要求

**第 1/3/4 行（三个输入行）：改成行内展开，不许跳出弹层。**

上游 `InputSettingItem` 的形状（`components/setting/InputSettingItem.kt:92-131`）：默认态是「标题 + 当前值 + 下行描述」，点击后行内换成 `AppTextField` + 两个按钮（`默认` / `确认`）。三条要求：

1. **当前值位置显示 `defaultValue`，不是自造兜底。** 上游三个 defaultValue 分别是 `""` / `"legado"` / `""`。本地现在写的是 `'默认（坚果云）'` / `'（根目录）'` / `'未设置'` —— 这三串是自造的，仓库里找不到上游对应（`grep -rn '默认（坚果云）' entry/src/main/ets/` 只命中本页）。改法：URL 行空值显示 `''`（占位文案走 `web_dav_url` 的 placeholder），子目录行空值显示 `'legado'`，设备名行空值显示 `''`。
2. **必须有「恢复默认」按钮。** 上游 `ConfirmDismissButtonsRow` 的第一个按钮就是它。本地没有这个按钮 —— 用户改了子目录之后无法回到 `legado`。
3. **子目录的默认值 `legado` 要真的落进存储。** 本地 `WebDavSettings.dir` 默认值是 `'legado'`（`lib/WebDavConfig.ets:13-26`），但页面从不显示它，用户看到的是空。显示与存储要对上。

**第 2 行（账号行）：保持跳出对话框，但对话框形态要换。**

本地现在是 `bindSheet` + 两个 `TextInput` + 一个「保存」（`:270-320`）。上游是 `AppAlertDialog` + 两个 `AppTextField` + `ok`/`cancel`（`BackupConfigScreen.kt:449-477`）。要求：

- 标题 `web_dav_account`（当前值：`'WebDAV 账号'` —— 文案口径见批 7）。
- 账号框 label = `web_dav_account`，密码框 label = `web_dav_pw`。
- 密码框有 `visualTransformation` 切换（上游 `:463-473` 的 `trailingIcon` = `Visibility`/`VisibilityOff`），本地已有 `passwordVisible` 状态（`:65`）可以直接用。
- 两个按钮：`ok`（保存）/ `cancel`（丢弃）。
- **保存后自动调 `testWebDav()`。** 上游 `ViewModel:144-153` 的 `saveWebDavAuth` 先写配置再调 `testWebDav()`，注释给的依据是「`testWebDav()` 内部会调 `upConfig()` 重建 authorization」。本地等价性已具备：`WebDavSync.test` 每次自己 `await WebDavConfigStore.load(context)`（`lib/WebDavSync.ets:43`）重建，所以只要在 `saveWebDavSettings` 之后串一次 `testWebDav()` 就等价。**这一条是功能缺口，不是界面缺口** —— 现在本地保存完账号密码什么都不发生。

**第 6/7 行（两个开关）：联动必须实现。**

上游 `setSyncBookProgress`（`ViewModel:114-123`）：

```kotlin
syncBookProgressPlus = it.syncBookProgressPlus && value
```

意思是：关掉「同步阅读进度」时，把「同步增强」一起关掉；打开总开关时**不**自动打开增强。本地 `BackupPreviewSwitchRow` 的 `onChange` 直接外发 `onWebDavSettingsChange`（`:414`），没有这条联动。要求：在页面内处理这个回调，关总开关时把 `syncBookProgressPlus` 一并置 false，再外发一次完整的 `WebDavSettings`。

第 7 行还要补 `if`：`syncBookProgress === false` 时整行不渲染。

**第 9 行（同步模式）：行在下拉，不是底部弹层。**

上游 `DropdownListSettingItem` 是行右一个下拉箭头，点开是锚定在该行的菜单，选中项打勾。本地是 `bindSheet` 里三条整宽横条（`:342-365`）。要求：

- 改成行内下拉（`Menu` 或项目内已有的下拉组件），锚定在第 9 行。
- **三项顺序必须是 `both` → `local` → `webdav`。** 依据：上游 `values/arrays.xml:363-367` 与 `array_values.xml:159-163`，`both` 排第一。本地现在是 `local` → `both` → `webdav`（`:342-365`），顺序反了。
- 选中项打勾，当前值显示在行右。本地现在显示的是 Detail 前缀「当前：」+ 文案 —— 上游行右就是选中项的字面值。

### 4.4 批 2 的验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
# 自造兜底文案必须消失（期望 0）
grep -rn "默认（坚果云）\|（根目录）" entry/src/main/ets/
# 联动必须存在
grep -n 'syncBookProgressPlus' entry/src/main/ets/pages/AppBackupSettingsPage.ets
# 保存后自动测试
grep -n 'saveWebDavSettings' entry/src/main/ets/pages/Index.ets
```

第二条至少 2 处命中（读 + 写），第三条要能看到 `testWebDav` 在 `saveWebDavSettings` 之后被调用。

---

## 五、批 3：组 2「备份与恢复」七行

### 5.1 上游这七行（`BackupConfigScreen.kt:232-280`）

```kotlin
SplicedColumnGroup(title = R.string.backup_restore) {
    ClickableSettingItem(R.string.backup_path,
        description = settings.backupPath ?: stringResource(R.string.select_backup_path),
        onClick = { sendIntent(BackupConfigIntent.OpenSheet(BackupConfigSheet.ChooseBackupPath)) })
    ClickableSettingItem(R.string.backup, R.string.backup_summary,
        onClick = { sendIntent(BackupConfigIntent.OpenSheet(BackupConfigSheet.BackupOptions)) })
    ClickableSettingItem(R.string.restore, R.string.restore_summary,
        onClick = { sendIntent(BackupConfigIntent.OpenSheet(BackupConfigSheet.RestoreOptions)) })
    ClickableSettingItem(R.string.restore_ignore, R.string.restore_ignore_summary,
        onClick = { sendIntent(BackupConfigIntent.OpenIgnoreDialog) })
    ClickableSettingItem(R.string.backup_ignore, R.string.backup_ignore_summary,
        onClick = { sendIntent(BackupConfigIntent.OpenBackupIgnoreDialog) })
    ClickableSettingItem(R.string.menu_import_old_version, R.string.import_old_summary,
        onClick = { sendIntent(BackupConfigIntent.RequestImportOldData) })
    SwitchSettingItem(R.string.only_latest_backup_t, R.string.only_latest_backup_s)
}
```

### 5.2 本地现状（逐一实测，不是推断）

| # | 上游 | 本地 | 位置 |
|---|---|---|---|
| 1 | 一行，`description` = 当前路径或「请选择备份路径」 | `BackupActionRow` → `path` 分支，**三张卡** | `:179-183` / `:328-340` |
| 2 | 一行 → `BackupOptions` 弹层（3 卡） | `BackupActionRow` → `backup` 分支 **3 卡，卡名与上游同义** | `:185-189` / `:257-263` |
| 3 | 一行 → `RestoreOptions` 弹层（2 卡） | `BackupActionRow` → `restore` 分支 **2 卡** | `:191-193` / `:264-271` |
| 4 | 一行 → 忽略面板（恢复侧） | `BackupActionRow` → `ignoreRestore` 分支 | `:196-198` / `:272-282` |
| 5 | 一行 → 忽略面板（备份侧） | `BackupActionRow` → `ignoreBackup` 分支 | `:200-202` / `:272-282` |
| 6 | 一行 → 导入选择器 | `BackupActionRow` → `onImportOldShelf` | `:204-206` / `:12708` |
| 7 | `SwitchSettingItem` | `BackupPreviewSwitchRow` | `:208-210` / `:392-414` |

**先说结论：七行的「有没有」全部对得上**，第 2、3 行的弹层本地也都有（不是缺）。批 3 要改的是**形态与可选项**，不是从零建结构。这是对照表里容易看漏的一点：本地两个弹层藏在同一个 `activeSheet === 'backup' | 'restore'` 分支里（`:257-271`），不是独立的页面区段。

### 5.3 逐行要求

**第 1 行（备份路径）：本地多两项，要记账。**

上游 `FilePickerSheet` 是通用组件，有五个可选卡位（系统目录 / 系统文件 / 多选 / 手动输入 / 上传 URL，`ui/widget/components/filePicker/FilePickerSheet.kt:29-77`），但备份页**只传了 `onSelectSysDir`**（`BackupConfigScreen.kt:288`/`:294`），所以实际只出现一张卡：`sys_folder_picker`。

**注意：对照表 `property-diff-backup.md` 里写的「上游是『系统文件夹选择器 / 输入 URL / 上传 URL』三项」是错的** —— 那是 `FilePickerSheet` 的完整能力面，不是备份页实际传参后的形态。以上游 `:288`/`:294` 的实参为准：只有一项。

本地这一行是三张卡（`:328-340`）：

- `选择系统目录` —— 保留，等价上游那张 `sys_folder_picker`。
- `使用应用备份目录` —— 保留，但必须在记账里单列「平台适配补充项」。依据是 `pages/Index.ets:6702-6712` 的注释与实测：`Environment.getUserDownloadDir()` 要 `READ_WRITE_DOWNLOAD_DIRECTORY`，模拟器 hilog 实测 `ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY not support`；应用内 `filesDir/backups` 不需要权限。
- `清除已选目录` —— 保留，等价上游 `InputSettingItem` 的「恢复默认」（`restore_default`）。本页第 1 行不是输入行、没有那个按钮，所以这条是它的替代。记账里说明。

本地第 1 行的 `description` 是 `未选择（每次弹系统保存框）` / `已选目录，备份直接写入`（`:180-181`），上游是「路径原文」或「请选择备份路径」（`select_backup_path`，中文真值 `请选择备份路径`）。**要求改成显示路径原文**，无路径时显示「请选择备份路径」——现在这个文案把实现细节（弹保存框）写进了副标题。

**第 2 行（备份）：三张卡都在，改样式与图标。**

本地 `:258-263`：

| 本地卡 | detail | 回调 | 上游对应 |
|---|---|---|---|
| `备份到本地` | 创建 Android 兼容 ZIP | `onCreateBackup` | `backup_to_local` / `Icons.Default.PhoneAndroid` / `RequestBackup("local")` |
| `备份到 WebDAV` | 仅上传到 WebDAV | `onBackupToWebDav` | `backup_to_network` / `Icons.Default.Cloud` / `RequestBackup("webdav")` |
| `同时备份到本地和 WebDAV` | 先保存到本地，再上传到 WebDAV | `onCreateBackupBoth` | `backup_to_local_and_network` / `Icons.Default.Lan` / `RequestBackup("both")` |

卡数、语义、回调全对得上。差异只有形态（见 6.2）与图标缺失。上游卡片**没有 detail 副标题**，只有 100dp 见方的图标 + 单行 13sp 文字 —— 本地那两句 detail 要随形态改造一起删，改为图标上、文字下。

**第 3 行（恢复）：两张卡都在，但远端这条只能恢复最新一个。**

本地 `:264-271`：

| 本地卡 | detail | 状态 | 上游对应 |
|---|---|---|---|
| `从本地恢复` | 选择 Android 阅读 ZIP 并恢复 | 常亮 | `restore_from_local` / `Icons.Default.PhoneAndroid` |
| `从 WebDAV 恢复` | 未配置时 `请先填写账号与密码`；有备份时 `最近：<名字>`；无备份时 `尚未发现远端备份` | `disabled: !webDavConfigured` | `restore_from_network` / `Icons.Default.Cloud` |

远端卡**是有入口的**（`onRestoreFromWebDav`），`pages/Index.ets:6887` 也已经调 `WebDavSync.listBackups(context)` 把结果填进了 `webDavBackupNames`（`:696` 的 `@State`，经 `:12669` 传给页面）。

**所以真正的缺口不是「没有网络恢复入口」，而是：列表拉出来了，却只用来在副标题里显示最近一个名字（`:269`），没有让用户选。** 点下去永远走 `restoreFromWebDav` → `latestBackup` → 最新那一个（`pages/Index.ets:6918`）。详见 8.1。

另外上游这两张卡**都不带禁用态与副标题**，点「网络恢复」才去拉列表、拉不到才弹回退对话框（8.2）。本地是用 `disabled` + 预拉结果做前置判断 —— 这是本地自加的交互，改造时按上游收掉：卡片常亮，点击时才判断。

**第 4、5 行（两个忽略面板）：一张平铺列表装了 28 项。**

本地两张卡共用 `BackupIgnoreList`（`:447-472`），`options` 是 `this.categoryOptions`（28 项）单数组，靠 `backupIgnoreKeys` / `restoreIgnoreKeys` 区分勾选态（`:274-281`）。用户看不出前 9 项（配置）与后 19 项（数据库）是两个维度。改法见 6.3 与第七节。

**第 6 行（导入旧版数据）：本地只导书架。**

`pages/Index.ets:6745` 的注释原文：「上游同时导书源与替换规则，本地只做书架：另外两份格式与本地模型差异更大，不在本批范围。」这是**已知的缩小**。本批不动它，记账里保留这句，不许悄悄删注释。

**第 7 行（仅保留最新备份）：功能已具备，只改行形态。**

上游这个开关影响两处：备份文件名与备份后的清理。本地 `BackupRepository.backupFileName(onlyLatest)`（`:3780`）与 `cleanupOldBackups(keep)`（`pages/Index.ets:6592-6616`）都已实现，且本地清理只删自己生成的 `backup*.zip`（`:6608`），**不删 picker 保存位置的任何文件**。批 3 只改行形态（透明行 → 上游 `SwitchSettingItem` 的小卡行）。

---

## 六、批 4：七个弹层与三个对话框

### 6.1 弹层总表（全部已实测）

| 上游弹层 | 触发 | 内容 | 本地对应 |
|---|---|---|---|
| `ChooseBackupPath` | 组 2 第 1 行 | `FilePickerSheet` 一张卡 | `path` 分支（三卡） |
| `ChooseBackupAndRun` | `runBackup = true` 的目录选择 | 同上 + 选完立刻备份 | **不存在**（先按 6.5 核上游有无入口） |
| `BackupOptions` | 组 2 第 2 行 | `BackupOptionSheet` 三卡 | `backup` 分支（三卡，`:257-263`） |
| `RestoreOptions` | 组 2 第 3 行 | `RestoreOptionSheet` 两卡 | `restore` 分支（两卡，`:264-271`） |
| `RestoreFiles` | 点「从网络恢复」且列表非空 | `backupNames` 逐一列出 | **不存在**（数据已在 `webDavBackupNames`） |
| `IgnoreRestoreItems` | 组 2 第 4 行 | 两 Tab（配置 9 / 数据库 19） | `ignoreRestore` 分支（单列表 28） |
| `IgnoreBackupItems` | 组 2 第 5 行 | 两 Tab | `ignoreBackup` 分支（单列表 28） |

七个弹层本地有五个的骨架，缺 `RestoreFiles`（远端备份选择）与 `ChooseBackupAndRun`（后者先核有无入口）。

### 6.2 卡片的几何（`ui/widget/components/modalBottomSheet/OptionSheet.kt:41-55`）

| 属性 | 上游 | 本地（`BackupSheetOption` `:373-390`） |
|---|---|---|
| 布局 | `FlowRow(maxItemsInEachRow = 2)`，两列 | `Column` 整宽横条 |
| 卡片尺寸 | 100dp 见方 | 高度不定，`padding(16)` |
| 图标 | 32dp，居中 | **无图标** |
| 文字 | 单行 13sp，居中 | 两行（16sp 标题 + 13sp 说明），左对齐 |
| 底色 | 卡片色与弹层底不同 | `#292B33`，与弹层底 `themeColorSurfaceTertiary` 同色 |
| 圆角 | 见上游 | 14 |

要求：两列网格、卡片等宽等高（约 100vp 见方）、图标在上文字在下居中、卡片底色与弹层底拉开一档、删掉 detail 副标题行。

弹层外壳（本地 `:235-243`）也要对齐：上游 `AppModalBottomSheet` 的头部右侧是**图标按钮**（如保存的 `Icons.Default.Save`），本地是文字「关闭」（`:255`）。`ChooseBackupPath`/`BackupOptions`/`RestoreOptions` 这三类**没有头部动作按钮**，只有标题。

### 6.3 忽略面板：两个 Tab

`IgnoreItemsSheet`（`BackupConfigScreen.kt:383-444`）：

```kotlin
var selectedTab by remember { mutableIntStateOf(0) }
AppModalBottomSheet(
    title = title,
    endAction = { MediumTonalButton(onClick = onConfirm, icon = Icons.Default.Save,
                                     contentDescription = stringResource(R.string.save)) },
    onDismissRequest = onConfirm,   // ← 关闭即保存
) {
    Column(fillMaxWidth().verticalScroll(rememberScrollState()), spacedBy(4.dp)) {
        CardTabRow(listOf(R.string.config_ignore, R.string.database_ignore),
                   selectedTabIndex = selectedTab, onTabSelected = { selectedTab = it })
        when (selectedTab) {
            0 -> ignoreItems.forEach { item ->
                CheckboxItem(item.title, item.checked,
                             onCheckedChange = { onToggleIgnoreItem(item.key, it) }) }
            1 -> dbIgnoreItems.forEach { item ->
                CheckboxItem(item.title, item.checked,
                             onCheckedChange = { onToggleDbIgnoreItem(item.key, it) }) }
        }
    }
}
```

四个硬要求：

1. **两个 Tab**：`config_ignore`（配置忽略，9 项）与 `database_ignore`（数据库忽略，19 项）。本地只有一张 28 项平铺列表。
2. **头部右侧是图标按钮（保存）**，不是文字「关闭」。
3. **`onDismissRequest` = 保存**，不是丢弃。本地 `bindSheet` 的 `onDisappear: () => this.activeSheet = ''`（`:242`）关掉即丢——不过本地是每点一下就落盘，所以关掉不丢；但方向与上游相反（上游是面板内只改内存）。见 7.4。
4. **点一下就落盘太早**：本地开关 `onToggle` 直接调到 `saveBackupIgnoreLists()`（`pages/Index.ets:7282-7300`），开着面板就写盘。

### 6.4 `ChooseBackupAndRun` 这个弹层为什么存在

它不在组 1/组 2 任何一行上。它只在「没选目录又要点备份」时出现：

```kotlin
// BackupConfigViewModel.kt:263-272
fun requestBackup(mode: String, selectedPath: String? = null) {
    _uiState.update { it.copy(activeSheet = null) }
    val path = selectedPath ?: uiState.value.settings.backupPath.orEmpty()
    if (path.isEmpty() && mode != "webdav") return      // ← 静默返回
    if (path.isNotEmpty() && !path.isContentScheme()) {
        sendEffect(BackupConfigEffect.RequestStoragePermission(path, mode))
    } else {
        performBackup(path, mode)
    }
}
```

**注意 `if (path.isEmpty() && mode != "webdav") return`：没有选备份目录、且不是纯网络备份时，点「备份到本地」什么都不会发生、没有任何提示。** 这是上游的实际行为（`:268`）。

`ChooseBackupAndRun` 的完整链路是 `saveBackupPath(path, runBackup = true)` → `if (runBackup && path.isNotEmpty()) requestBackup("both", path)`（`:256-261`）。也就是说这个弹层如果存在，其效果是「选完目录立刻备份到本地+网络」。

### 6.5 批 4 第一步：先核 `ChooseBackupAndRun` 到底有没有入口

```bash
cd /n/HarmonyProjects/legado-with-MD3
grep -rn 'SelectBackupAndRunDirectory\|ChooseBackupAndRun\|launchDirectoryPicker' app/src/main/java/ | sort
```

把结果原样贴进记账。若除定义与 `when` 分支外没有调用点，就写「上游这条链路无入口，本地不实现」，**不要自己发明一个入口**。

### 6.6 三个对话框

**`WebDavAuth`**（`BackupConfigScreen.kt:449-477`）已在本任务书 4.3 第 2 行写清。

**`ConfirmLocalRestoreFallback`**（`:479-489`）：

```kotlin
ConfirmDialog(
    show = dialog is BackupConfigDialog.ConfirmLocalRestoreFallback,
    title = stringResource(R.string.restore),
    text = stringResource(R.string.webdav_restore_fallback_message, dialog.error),
    onConfirm = { sendIntent(BackupConfigIntent.ConfirmLocalRestoreFallback) },
)
```

中文真值（`values-zh-rCN/strings.xml:177`）：

```text
WebDAV 出错\n%1$s\n将从本地备份恢复。
```

触发条件（`BackupConfigViewModel.kt:311-340`）：从网络恢复时先拉列表，**拉列表失败**（或列表为空）就把 `activeDialog` 设为 `ConfirmLocalRestoreFallback(error)`。确认后走 `requestLocalRestore()` → 开本地文件选择器。

本地没有这个对话框：`restoreFromWebDav` 失败只设 `backupStatusMessage = \`从 WebDAV 恢复失败：${...}\``（`pages/Index.ets:6952`）。**这是「网络恢复失败无回退」缺口的实体。**

**`Loading`**（`:491-497`）：

```kotlin
AppAlertDialog(
    show = dialog is BackupConfigDialog.Loading,
    title = dialog.titleRes,
    onDismissRequest = null,        // 不可点外部关闭
)
```

无按钮、模态。上游用它盖住四类耗时动作：`testWebDav`（`测试中…`，`test_sync_loading_text`）、`performBackup`（`backup`）、`restoreLocal`（`restore`）、`loadNetworkBackups`（`loading`）。

本地没有模态态：只有一个 `@Prop busy`（`:28`）与页内 `LoadingProgress`，且**只禁组 2 的行**。后果：备份进行中用户还能改 WebDAV 账号，改完保存又触发一次 test，两个异步动作叠在同一页上。

要求：加一个可复用的模态 Loading 对话框，四类动作进入前打开、结束时在 `finally` 里关。`onDismissRequest` 传 null。

---

## 七、批 5：排除项的两维度（9 + 19 = 28 项）

### 7.1 上游的四个维度

排除项不是一张列表，是**两个维度 × 两个方向 = 四份配置**：

| 文件（都在 `appCtx.filesDir`） | 方向 | 维度 | 常量 |
|---|---|---|---|
| `restoreIgnore.json` | 恢复时 | 配置 | `ignoreConfig` `:41-46` |
| `dbIgnore.json` | 恢复时 | 数据库 | `dbIgnoreConfig` `:60-65` |
| `backupIgnore.json` | 备份时 | 配置 | `backupIgnoreConfig` `:48-53` |
| `backupDbIgnore.json` | 备份时 | 数据库 | `backupDbIgnoreConfig` `:67-72` |

四份都是 `HashMap<String, Boolean>`，`true` 表示忽略。读法一律 `config[key] != true`，**键不存在等于不忽略** —— 也就是默认全备份。

```kotlin
fun isNotIgnored(key: String, isBackup: Boolean = false): Boolean {
    val config = if (isBackup) backupIgnoreConfig else ignoreConfig
    return config[key] != true
}
fun dbIsNotIgnored(key: String, isBackup: Boolean = false): Boolean {
    val config = if (isBackup) backupDbIgnoreConfig else dbIgnoreConfig
    return config[key] != true
}
```

### 7.2 28 项的键名真值

**配置维度 9 项**（`title` 来自 `appCtx.getString(...)`）：

| 键 | 标题 key |
|---|---|
| `readConfig` | `R.string.read_config` |
| `themeConfig` | `R.string.theme_config` |
| `coverConfig` | `R.string.cover_config` |
| `bookshelfLayout` | `R.string.bookshelf_layout` |
| `showRss` | `R.string.show_rss` |
| `threadCount` | `R.string.thread_count` |
| `localBook` | `R.string.local_book` |
| `mangaConfig` | `R.string.manga_config` |
| `themeMode` | `R.string.theme_mode` |

**数据库维度 19 项** —— 键名逐字如下，注意第 11 个是大写 `TTS`：

```text
bookmark  bookGroup  bookSource  rssSource  rssStar  replaceRule  readRecord
searchHistory  sourceSub  txtTocRule  httpTTS  keyboardAssists  dictRule
homepageModules  homepageCustomSets  highlightRule  highlightTagRule
tagGroupRule  server
```

**核验结论：本地 `BackupRepository.categoryOptions`（`:629-656`）的 28 个 key 与上游 9 + 19 完全同名**，包括 `httpTTS` 的大小写、`mangaConfig` 的词形。唯一差异是**顺序**：本地把 `localBook` 提到了第一位。

这是好事：**键名一致意味着备份包内的 JSON 键名不需要翻译**，两端互换备份包不会因为键名漂移而漏掉排除项。但顺序差异会让本地面板列表的排列与上游不同 —— 批 5 拆 Tab 时按上游顺序重排（配置维度最后一项是 `themeMode`，本地 `themeMode` 在中间）。

### 7.3 面板形态：两个 Tab

见 6.3。本地现在是**一张 28 项平铺列表**（`BackupIgnoreList` `:447-472`，`ignoreBackup` / `ignoreRestore` 两个分支共用同一个组件），用户看不出前 9 项和后 19 项分属两个维度。

拆成 `CardTabRow` 两 Tab（`config_ignore` / `database_ignore`，`BackupConfigScreen.kt:400-402`），两个 Tab 各自滚动，Tab 高度固定（切 Tab 不跳）。

### 7.4 落盘时机：点一下就写，方向是反的

本地（`pages/Index.ets:7282-7300`）：

```text
toggleBackupIgnore(key, value)
  → BackupRepository.updateIgnoredKeys(...)
  → saveBackupIgnoreLists()        ← 每点一次开关就写盘
```

上游（`BackupConfigViewModel.kt:170-246`）：

```text
toggleIgnoreItem(key, value)   → 只改 uiState 里的 ignoreItems          ← 不写盘
toggleDbIgnoreItem(key, value) → 只改 uiState 里的 dbIgnoreItems        ← 不写盘
saveIgnoreConfig()             → 把 uiState 写进 ignoreConfig 并落文件   ← 写盘
```

而 `IgnoreItemsSheet` 的 `onConfirm`（保存按钮）与 `onDismissRequest`（点外部/下滑关闭）**都调 `onConfirm`** —— 也就是说**关面板即保存，没有「取消」这条路**。

要求：面板内只改内存态（`@State` 的一份副本），保存/关闭时一次性写盘。这一改动同时修掉一个真实问题：现在用户误点一个开关，文件立刻变了，退不回去。

### 7.5 备份侧与恢复侧共用数组是别名

`BackupConfig.kt:126-127`：

```kotlin
val backupDbIgnoreKeys = dbIgnoreKeys
val backupDbIgnoreTitle = dbIgnoreTitle
```

**这不是复制，是同一个对象。** 上游备份侧和恢复侧的数据库忽略项**列表完全来自同一份常量**，只有 `checked` 状态来自不同的 config 文件。

本地实现不要写成两份字面量数组。若 Kotlin 侧的别名在 ArkTS 里不好表达，就写一份导出常量、两处引用；**不许出现两份内容相同但可能各自漂移的清单**。

### 7.6 批 5 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n 'httpTTS\|mangaConfig\|keyboardAssists\|homepageCustomSets' entry/src/main/ets/data/BackupRepository.ets
grep -rn 'saveBackupIgnoreLists' entry/src/main/ets/ | wc -l
```

- 28 项分两个 Tab，Tab 标题与上游 key 一一对应。
- 每 Tab 的项序与上游一致（配置维度 `themeMode` 在末位）。
- 面板内改勾选不改文件：开着面板时用另一进程 `stat` 四个 JSON 的 mtime，必须不变；关面板后必须变。
- 备份侧与恢复侧的项源是同一份数据（改一处常量，两侧同时生效）。

---

## 八、批 6：后端功能补齐

### 8.1 远端备份不可选 —— 恢复只能取最新那一个

这是对照表里「远端备份不可选」的实体。

本地 `pages/Index.ets:6918`：

```text
restoreFromWebDav()
  → const latest = await WebDavSync.latestBackup(context)   ← 只取一个
  → if (!latest) { 报错文案 }
  → downloadBackup(latest.fileName) → restore
```

上游（`WebDavBackupUseCase.kt` + `BackupConfigViewModel.kt:311-340`）：

```kotlin
fun requestNetworkRestore() {
    viewModelScope.launch {
        val names = webDavBackupUseCase.getBackupNames()   // ← 全部名字
        if (names.isNotEmpty()) {
            _uiState.update { it.copy(backupNames = names, activeSheet = BackupConfigSheet.RestoreFiles) }
        } else {
            _uiState.update { it.copy(activeDialog = BackupConfigDialog.ConfirmLocalRestoreFallback(...)) }
        }
    }
}
```

**本地已经具备全部零件，只是用得不够：** `WebDavSync.listBackups(context)`（`lib/WebDavSync.ets:82`，只收 `backup` 开头、字典序倒排）已在 `pages/Index.ets:6887` 被调用，结果存进 `@State webDavBackupNames`（`:696`），但**只用来在「从 WebDAV 恢复」卡的副标题里显示最近一个名字**（页面 `:269`），没有让用户选。

要求：

1. 新增一个 `backupNames` 列表态与一个弹层 `RestoreFiles`（`BackupConfigScreen.kt:341-381`），列表项是 `fileName` + 修改时间，点一下 → `restore(name)`。
2. 恢复流程从 `latestBackup` 改为 `listBackups` → 弹层 → 选中后 `downloadBackup(selectedName)`。
3. **`latestBackup` 不要删** —— 「备份路径」以外的场景（例如自动恢复）可能还要它。只改本页这条用户路径。
4. 列表为空（服务器上没有任何 backup 文件）时，走上游同样的兜底：弹回退对话框（见 8.2），**不许静默返回**。

上游 `RestoreFiles` 弹层用 `fileName` 去掉 `backup` 前缀和 `.zip` 后缀作为显示文字（`BackupConfigScreen.kt:348-378` 的 `it.removePrefix("backup").removeSuffix(".zip")` 之类处理，**改前先读原文**，不要照我这句推**）。列表按名字倒排（最新的在最上），与 `listBackups` 的字典序倒排一致 —— 因为文件名里带时间戳。

### 8.2 网络恢复失败无回退

本地（`pages/Index.ets:6952`）：

```text
catch (e) { this.backupStatusMessage = `从 WebDAV 恢复失败：${...}` }
```

就一行状态文本。用户点了「从网络恢复」、服务器连不上、或者服务器上没有备份，**没有接着走的路径** —— 只能自己回到「恢复」再点一次、改成从本地恢复。

上游 `ConfirmLocalRestoreFallback`（`BackupConfigScreen.kt:479-489`）：

```kotlin
ConfirmDialog(
    show = dialog is BackupConfigDialog.ConfirmLocalRestoreFallback,
    title = stringResource(R.string.restore),
    text = stringResource(R.string.webdav_restore_fallback_message, dialog.error),
    onConfirm = { sendIntent(BackupConfigIntent.ConfirmLocalRestoreFallback) },
)
```

确认后走 `requestLocalRestore()` → 开本地文件选择器。注意 `webdav_restore_fallback_message` 带一个 `%s`，是**具体错误原因**，不是固定文案。

要求：`restoreFromWebDav` 的失败分支改成弹这个对话框（标题「恢复」、正文带错误原因、确认按钮 → 切到本地恢复流程）。两处失败都算：**列列表失败**与**列表中无备份**。

### 8.3 备份路径为空的静默返回

上游 `BackupConfigViewModel.kt:268`：

```kotlin
if (path.isEmpty() && mode != "webdav") return
```

没选备份目录、且模式不是纯网络 → **直接 return，什么都不做，不提示**。

本地 `createLocalBackup`（`pages/Index.ets:6484`）在没有 `backupPath` 时会弹 `DocumentViewPicker.save` 让用户选保存位置。**这是不同的行为**：上游是静默不动，本地是弹保存框。

哪个对？按「还原上游」应当照上游。但要如实说明一件实测事实：本地这条 picker 回落路径是**可用性兜底** —— 鸿蒙上 `filesDir` 之外的目录写入需要权限（见 5.3 第 1 行的 hilog 证据），若路径为空就不动，用户点「备份」会毫无反应，且上游那个 `ChooseBackupAndRun` 弹层在本地上游版本里没有入口（见 6.5）。

要求：

1. **先按 6.5 核上游 `ChooseBackupAndRun` 有无入口。**
2. 若确认无入口 → 本地**保留 picker 回落**，但在记账里单列一条：`行为差异 —— 上游静默返回、本地弹保存框，理由：上游唯一的选目录入口 ChooseBackupAndRun 无调用点`。
3. 若发现有入口 → 按上游实现：路径为空时打开弹层让用户选目录并立即备份（`runBackup = true`），picker 回落删掉。

### 8.4 `isJianGuoYun` 与 `syncConfig()` 的等价物

上游 `WebDavBackupUseCase` 每个方法体第一行都是 `webDavBackupGateway.syncConfig()` —— 意思是**每次调用前重新读一遍配置**，不信内存里的旧值。

本地 `WebDavSync` 的实现方式是**每个方法内部自己 `await WebDavConfigStore.load(context)`**（例如 `test` 在 `:42` 起的方法体里）。语义等价，但有一处要注意：**本地没有一处集中的 `refreshConfig()`**，如果某个方法忘了 load 就会用旧配置。批 6 要求逐个方法核一遍是否都 load 了，把没 load 的补上。

`isJianGuoYun` 是上游对坚果云的特殊分支（`WebDavBackupUseCase.kt` 里，用于文件名或路径的特殊处理）。**本地 `lib/WebDavConfig.ets` / `WebDavSync.ets` 里搜 `jianGuo` / `坚果` 是 0 命中** —— 这是已知未适配项。

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -rin 'jianguo\|坚果' entry/src/main/ets/ | wc -l
cd /n/HarmonyProjects/legado-with-MD3
grep -rn 'isJianGuoYun' app/src/main/java/ | head -20
```

要求：把两条命令的输出贴进记账。**若本地确实没有，就在记账里写「未适配：坚果云特殊分支」，写清上游它影响哪一步（哪个方法、哪个判断），不要顺手实现。** 这条属于跨批次依赖（要改 WebDAV 文件名策略），不在本批范围内。

### 8.5 导入旧版数据只导书架（记账，不改）

见 5.3 第 6 行。`pages/Index.ets:6745` 的注释已写明缩小范围与理由。**批 6 不动这个功能**，只在记账里保留这条注释原文，并补一句「上游导三样：书架、书源、替换规则；本地只导书架」。

### 8.6 批 6 验收

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
grep -n 'listBackups\|latestBackup' entry/src/main/ets/lib/WebDavSync.ets entry/src/main/ets/pages/Index.ets
grep -rn 'WebDavConfigStore.load' entry/src/main/ets/lib/WebDavSync.ets
```

- 恢复流程出现「列出全部远端备份」的弹层，能选非最新的一份并恢复成功（用 mock 或两次备份造出两个文件）。
- 网络恢复失败时出现带错误原因的确认框，点确认进入本地恢复。
- `WebDavSync` 每个对外方法都调了 `WebDavConfigStore.load`（逐方法列表贴进记账）。
- 坚果云分支的核查结果（有/无）与上游影响面写进记账。

---

## 九、批 7：文案（上游中文真值 vs 本地）

### 9.1 原则

**文案以上游中文资源真值（`app/src/main/res/values-zh-rCN/strings.xml`）为准**，不以本地现有中文为准。本地已经写过、同义但用词不同的，逐条改；`WebDAV` / `WebDav` / `网络` 三种叫法在上游资源里本身就不统一，**照抄上游每一处自己的写法，不要全局统一**。

每改一条，在记账里留一行「原词 → 新词 + `strings.xml:行号`」。

### 9.2 引用数先核，0 引用的不进目标

```bash
cd /n/HarmonyProjects/legado-with-MD3
for k in backup_restore backup_path select_backup_path backup_summary restore_summary \
         restore_ignore restore_ignore_summary backup_ignore backup_ignore_summary \
         import_old_summary only_latest_backup_t only_latest_backup_s \
         backup_to_local backup_to_network backup_to_local_and_network \
         restore_from_local restore_from_network config_ignore database_ignore \
         test_sync_loading_text backup_confirmation restore_confirmation \
         backup_success backup_fail restore_success restore_fail restore_fail_with_error \
         webdav_restore_fallback_message select_restore_file restore_default; do
  printf '%-34s %s\n' "$k" "$(grep -rn "R.string.$k\b" app/src/main/java/ | wc -l)"
done
```

`backup_confirmation` / `restore_confirmation` / `backup_message` / `restore_message` 是 Legado 早期流程留下的，**当前 `BackupConfigScreen.kt` 里没有引用**。跑完上面这条把每一项的真实引用数贴进记账：引用 0 的**不要搬进本地**，也不要因为「上游 resources 里有」就加。

### 9.3 逐条对照

引用数一列留给执行者跑出来填，下表只给真值与本地现状。

| 行号 | key | 上游中文真值 | 本地现状 | 结论 |
|---|---|---|---|---|
| `:154` | `backup_restore` | 备份与恢复 | `:117` 备份与恢复 | 一致 |
| `:14` | `backup_path` | 备份路径 | `:179` 备份路径 | 一致 |
| `:15` | `select_backup_path` | 请选择备份路径 | `:180` 未选择（每次弹系统保存框） | 改：用上游，副标题只显示路径 |
| `:1011` | `backup_summary` | 本地和 WebDav 一起备份 | `:186` 见 5.2 | 改（注意 `WebDav` 大小写照抄） |
| `:1017` | `restore_summary` | 选择从本地或网络恢复备份 | `:192` 选择 Android 阅读 ZIP 后直接导入可映射内容 | 改 |
| `:1037` | `restore_ignore` | 恢复忽略列表 | `:196` 恢复排除项 | 改 |
| `:1038` | `restore_ignore_summary` | 选择恢复忽略内容 | — | 改 |
| `:1039` | `backup_ignore` | 备份忽略列表 | `:200` 备份排除项 | 改 |
| `:1040` | `backup_ignore_summary` | 选择备份忽略内容 | — | 改 |
| `:1018` | `import_old_summary` | 选择旧版备份文件夹 | `:205` 从 myBookShelf.json 迁移书架书目与进度 | 改 |
| `:1547` | `only_latest_backup_t` | 仅保留最新备份 | `:208` 仅保留最新备份 | 一致 |
| `:1548` | `only_latest_backup_s` | 本地备份仅保留最新备份文件 | `:209` 备份成功后删掉旧的 backup 文件（本地目录与 WebDAV 各清一次） | 改（上游只说本地） |
| `:1015` | `backup_to_local` | 备份至本地 | `:258` 备份到本地 | 改（「至」） |
| `:1016` | `backup_to_network` | 备份至网络 | `:260` 备份到 WebDAV | 改（「至」+「网络」） |
| `:1014` | `backup_to_local_and_network` | 备份至本地与网络 | `:262` 同时备份到本地和 WebDAV | 改 |
| `:175` | `restore_from_local` | 本地恢复 | `:265` 从本地恢复 | 改 |
| `:176` | `restore_from_network` | 网络恢复 | `:267` 从 WebDAV 恢复 | 改 |
| `:1466` | `config_ignore` | 配置忽略 | **无 Tab** | 新增 |
| `:1467` | `database_ignore` | 数据库忽略 | **无 Tab** | 新增 |
| `:1468` | `database_ignore_summary` | 选择忽略的数据库表 | — | 新增（Tab 副标题用） |
| `:1583` | `test_sync_loading_text` | 测试中… | `:142` 正在测试… | 改 |
| `:715` | `restore_default` | 恢复默认 | `:338` 清除已选目录 | 改（见 5.3 第 1 行） |
| `:177` | `webdav_restore_fallback_message` | WebDAV 出错\n%1$s\n将从本地备份恢复。 | **无** | 新增（8.2） |
| `:1061` | `select_restore_file` | 选择恢复文件 | — | 新增（8.1 的弹层标题） |

**结论条数：一致 3 条、需改 15 条、需新增 4 条。** 剩下 9 条（`backup_confirmation` / `restore_confirmation` / `backup_message` / `restore_message` / `backup_success` / `backup_fail` / `restore_success` / `restore_fail` / `restore_fail_with_error`）是**结果与确认类**，先按 9.2 跑引用数：有引用就照上游改，0 引用就不动本地现有的。

### 9.4 本地独有、上游没有的文案怎么办

下面这些本地文案在上游找不到对应 key，属于本地自造：

- `:94-96` `仅本地` / `仅 WebDAV` / `本地与 WebDAV`（备份同步模式三态）—— 上游对应 `backup_sync_mode` 的选择项，但用的是什么 key 需要核（`BackupConfigScreen.kt` 组 1 第 9 行附近）。**先核上游再改。**
- `:231` `兼容说明` 整段（Android ZIP 复用说明）—— 这是本地新增的说明文字，上游没有。**保留**，因为这是平台差异的真实告知，不是装饰。记账里单列一条「本地新增：兼容说明」。
- `:180` `未选择（每次弹系统保存框）` / `:181` `已选目录，备份直接写入` —— 已定改（9.3 第 3 行）。
- `:343` `当前：仅本地` 等三态副标题 —— 与同步模式行一起核。

**判定口径：本地自造的文案，只要它在解释一个真实存在的平台差异或本地行为，就保留并记账；如果只是把上游一个词扩写成一句话，就换回上游。** 不许用「更清楚」当理由保留长句。

---

## 十、批 8：记账

### 10.1 每批完成后的记账格式

在 `docs/VALIDATION.md` 末尾追加一节（编号接着现有 r 序列往下），标题形如：

```text
## r<N> <批号> 备份与恢复页：<一句话>
```

节内五段，每段都要有行号证据：

1. **改了哪些文件** —— 逐文件行数增删（`git diff --numstat` 的输出原样贴）。
2. **改了哪些行为** —— 一条一行，每条给「改前行为（`文件:行号`）→ 改后行为（`文件:行号`）」。
3. **没改什么** —— 至少写三行，例如：上游 `ChooseBackupAndRun` 无入口未实现、导入旧版仍只导书架、坚果云分支未适配。
4. **没验什么** —— 至少写三行，例如：真机备份到系统目录未验、WebDAV 服务端为坚果云时未验、两项备份包互换未验。
5. **对不齐的地方** —— 对照表里本批未覆盖的属性行，数量与原因。

### 10.2 备份包兼容性必须留证

本页改的是备份流程，**最容易出的错是改完备份包格式变了但没人发现**。每批改完凡涉及 `buildBackupArchive` 的，必须跑一次：

```bash
# 备份 → 解压 → 列条目 → 与改前的包对比条目清单
cd /n/HarmonyProjects/legado-with-md3-harmonyos
ls -l <改动前的备份.zip> <改动后的备份.zip>
unzip -l <改动后的备份.zip> | head -30
```

条目清单、根目录结构、文件名格式三者任一变化都要写进记账。**「看起来一样」不算验过。**

### 10.3 文档里的行号引用要跟着改

本批会动 `pages/AppBackupSettingsPage.ets` 的行号。若 `docs/parity/` 或 `docs/VALIDATION.md` 里有指向该文件具体行号的引用（例如对照表 `property-diff-backup.md` 的属性行），改完要复跑一次 `scripts/anchor-check.py` 并在记账里贴输出。

---

## 十一、硬约束

1. **每条断言必须带 `文件:行号`。** 写「本地没有 X」必须附 0 命中的命令与输出。不许写「应该没有」「大概未实现」。
2. **13 个禁词**：已接 / 未接 / 不适用 / 要接 / 不接 / 应该 / 建议 / 可以补 / 实现思路 / 优先级 / 工作量估计 / 风险 / 这是 bug。引用上游或文档原文时必须带引号与出处。
3. **上游仓库只读**：`legado-with-MD3` 不许任何写操作、不许 `git` 写命令（`commit`/`push`/`stash`/`reset`/`checkout`/`branch`）。
4. **本地仓库只改本批文件**：`entry/src/main/ets/pages/AppBackupSettingsPage.ets`、`entry/src/main/ets/pages/Index.ets`（仅备份相关段）、`entry/src/main/ets/data/BackupRepository.ets`、`entry/src/main/ets/lib/WebDavSync.ets`，以及新增的弹层组件文件。**不许碰**其它会话在改的路径。
5. **提交前先看 `git status --short` 第一列。** 本仓库多个会话共用同一 index，`git add` 只加本批文件；提交用 `git commit -F <msg> -- <路径列表>`（pathspec 提交不读共享 index）。
6. **数字自己复算**：任何从别处抄来的数字（条数、行数、命中数）都要重跑一遍命令，若与文档不符，写「文档写 X，实测 Y」。
7. **不许省掉验证命令**：每节末尾的 ```` ```bash ```` 块是必跑项，不是参考。跑不出预期输出就停下来写进「卡住」。
8. **UI 改动必须给屏幕证据**：改完用 `scripts/emu.sh` 截图（`emu.sh shot <名字>`），截图文件路径写进记账。不许只凭「代码看起来对」说改完了。
9. **2.4 的闸门没过，一行代码都不许改。** 判据是「连续两轮、主视角不同、差距 0 条（遗漏 / 自造 / 偏差三类合计）」，且两轮各自的「扫了哪些文件 / 用了哪些关键词」都贴了。口头说「查干净了」不算，贴不出扫描范围就不算。

---

## 十二、完成态

- [ ] **2.4 收敛闸门已过**：连续两轮、主视角不同、差距 0 条；收敛表 + 遗漏表 + 自造表 + 偏差表 + 笔记修正表都在 `tmp/backup-impl-audit.md`
- [ ] 批 1：三个 enum/interface 落地，`BackupConfigSheet` 7 项、`BackupConfigDialog` 3 项、`BackupConfigIntent` 与现有 15 个回调一一对应（列表贴出）
- [ ] 批 2：组 1 九行逐行改造完成，每行的上游原文与本地改后代码并排贴出
- [ ] 批 3：组 2 七行改造完成；第 1 行三卡的记账条目、第 2/3 行弹层形态、第 6/7 行缩小说明都写了
- [ ] 批 4：七个弹层中五个骨架已改形态，`RestoreFiles` 新增，`ChooseBackupAndRun` 的入口核查结果已贴原文输出
- [ ] 批 5：28 项拆两个 Tab，项序与上游一致；「面板内只改内存」已验证（开面板时四个 JSON 的 mtime 不变）
- [ ] 批 6：远端备份可选、失败回退对话框、`WebDavSync` 逐方法 load 核查、坚果云分支结论，四项都有证据
- [ ] 批 7：文案对照表逐条落地；9.2 的引用数命令输出已贴；0 引用项未搬入
- [ ] 批 8：`docs/VALIDATION.md` 新增一节五段齐全；备份包条目清单对比已贴；`anchor-check.py` 输出已贴
- [ ] 全程 13 禁词 0 命中（自跑 grep 并贴输出）
- [ ] 两仓 `git status` 与本任务开始时一致（除本批改动）
- [ ] 产出文件 UTF-8 无 BOM、纯 LF

---

## 十三、如果卡住

| 卡点 | 先做什么 | 写进哪里 |
|---|---|---|
| 上游某个行为读不懂（如 `ChooseBackupAndRun` 链路） | 把相关文件整段贴出来，标注每条 intent 的收发点，找不出发送方就写「无入口」 | 记账「没改什么」段 |
| 本地找不到对应能力 | 换三个同义词再搜一次（例：`webdav` / `WebDav` / `网络`；`backup` / `备份`），三次都 0 命中才写「本地没有」 | 记账 + 命令原文 |
| 系统目录写入失败 | 贴 hilog 原文（`hdc shell hilog -x` 抓最近 200 行再 grep 权限/errno），不要自己编原因 | 记账「没验什么」段 |
| WebDAV 服务端行为不确定 | 不要连真实账号；用 `tmp/` 下的本地 mock 服务，说明 mock 覆盖了哪些响应码 | 记账 |
| 备份包结构改动后旧包读不回 | 立刻停手，把新旧包条目清单并排贴出，写「兼容性破坏」，不要顺手加迁移代码 | 记账「对不齐的地方」 |
| 行号全变了导致对照表失效 | 先提交代码，再单独一批修文档行号，不要混在同一提交里 | 提交信息里写明 |

**别人看的是你写下的行号，不是你的判断。**

---