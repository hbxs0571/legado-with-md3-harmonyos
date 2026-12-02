# 在线书源（Book Source）：实现提示词

## 一、这份任务书是什么

在线书源的完整实现任务书，共 **12 批（P0–P11）**。

判断段在 `N:/HarmonyProjects/tmp/booksource-judge.md`（278 行）：哪些该做、哪些不做、为什么按这个顺序、真实 904 条书源对引擎的适配度实测。**开工前先读它**，特别是第四节的静态统计与 4.5 的三条上机验收。

本任务书只写「怎么落地」。上游 `N:/HarmonyProjects/legado-with-MD3`（Kotlin/Compose），本地 `N:/HarmonyProjects/legado-with-md3-harmonyos`（ArkTS/ArkUI）。

## 二、起点

开工第一件事，把结果贴进你的第一份回复：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git log --oneline -1
git status --short
wc -l entry/src/main/ets/data/BookSourceRepository.ets entry/src/main/ets/data/BookSourceImporter.ets entry/src/main/ets/model/BookSource.ets
```

预期 `187 / 117 / 26` 行。**对不上就停下来问**，说明基线变了。

### 2.1 引擎源码在哪

本任务书里所有不带仓库前缀的 `.ts` 锚点（`core/rule/AnalyzeRule.ts:69`、`core/rule/AnalyzeUrl.ts:52`、`core/http/HttpClient.ts:129`、`model/data/Book.ts:317-385`、`core/book/BookSourceRuntimeRouter.ts:103-114` 等）都指引擎源码，**不在本仓**，路径是：

```
N:/HarmonyProjects/tmp/hbse_src/harmony-book-source-engine-main/sourceengine/
```

已跑通的探针工程在 `N:/HarmonyProjects/tmp/probe-sourceengine/`（`entry/src/main/ets/pages/Probe.ets` 是那条最小闭环）。

`scripts/anchor-check.py` 解析不了这些路径（它只认本仓相对路径），所以跑它会报 14 条 `[MISSING]`，属正常，不是锚点错了。

## 三、通用规矩（每批都适用）

1. **一次只做一批**。每批独立走完「改代码 → 构建 → 装包 → 上机验 → 单独提交」，不许跨批混提交。
2. **构建**用 `bash scripts/build-hap.sh`。`DEVECO_STUDIO_HOME` 必须用正斜杠 `D:/Program Files/Huawei/DevEco Studio`，写成 `/d/...` 会报 `hvigor ERROR: 00303217 Configuration Error`。
3. **装包前先看设备**：`hdc list targets` 里有 `127.0.0.1:5555` 才继续。产物在 `entry/build/default/outputs/default/entry-default-unsigned.hap`。
4. **`entry/build/` 是共享产物目录**。若同时有别的会话在构建，先确认没有其它 `hvigor` 进程，否则会拿到别人的 HAP 而不自知。
5. **禁写「已完成 / 已对齐上游 / 已验证」**。只写你在屏幕上真看到的现象。模拟器跑不出的如实写「未验证」。
6. **`git add` 只加显式路径**，绝不用 `-A` —— 工作区常驻别人的未提交改动。
7. **改共享文件前先 `cp` 到 `tmp/` 备份**，改动就地替换，**不许**用 `git show HEAD:` 重建（重建会把别人未提交的内容整段丢掉，本仓出过这个事故）。
8. **不动七表状态列**。`docs/parity/` 七张表的状态列只有 `已接` / `未接` / `不适用` 三个合法值；「不接」写在备注列且是加粗标记 `**不接**`。收尾批统一处理，中途不改。
9. **做不到的控件不删**。留原位置原尺寸原文案，点击弹原因，三类文案见 `docs/CODE-CONVENTIONS.md` 第十节。
10. **每批结束跑三件套**：`python scripts/doc-links.py docs`、`python scripts/parity-pipes.py`、`python scripts/parity-rows.py`。三个都 OK 才算收工。

## 四、P0 引擎准入验收（不改本仓代码）

**目的**：用真实书源验证引擎可用率，决定后续 11 批照不照原计划走。产出 `N:/HarmonyProjects/tmp/booksource-p0-report.md`。

### 4.1 30 条样本逐条跑 search

在 `N:/HarmonyProjects/tmp/probe-sourceengine/` 里改 `entry/src/main/ets/pages/Probe.ets`：现在是单源硬编码，改成批量 30 条，每条给五类结论之一。

```ts
// 'ok'        搜索请求成功且 getElements 出 >= 1 条
// 'empty'     请求成功但 0 条
// 'rule-fail' getElements 抛异常，或把整页当无结果
// 'js-fail'   抛 ScriptCompatibility 相关错误（脚本不支持）
// 'net-fail'  HttpClient 层失败（超时 / 403 / 证书）
```

样本来源：`/data/local/tmp` 或 rawfile 里的书源合集。**只取前 30 条**，不要挑（挑了就没有统计意义）。

**要交**：五类计数表 + 每条失败的一行原因（书源名 / 失败类 / 首条错误文本）。

**通过线**：`ok` 占比 ≥ 50% 才继续 P1。低于 50% **停下来把数据交回**，不要自行调整计划。

### 4.2 HAP 体积增量

```bash
cd /n/HarmonyProjects/tmp/probe-sourceengine
export DEVECO_STUDIO_HOME='D:/Program Files/Huawei/DevEco Studio'
bash ../../legado-with-md3-harmonyos/scripts/build-hap.sh 2>&1 | tail -20
ls -l entry/build/default/outputs/default/*.hap
```

**要交**：探针 HAP 字节数 vs 本仓当前 HAP（**15,184,195 B**）的差值。增量 > 40 MB 先报告再继续。

### 4.3 无 ArkWeb 控制器时非登录源可用

探针页不挂 `Web` 组件，只跑 `loginUrl` 为空的源。

**要交**：4.1 里 `ok` 的源中有多少条 `BookSourceRuntimeRouter.decide()` 返回 `'arkweb'`（那批在没有 Web 控制器时会失败）。

### 4.4 落盘

`N:/HarmonyProjects/tmp/booksource-p0-report.md`：三张表 + 一句结论（继续 / 停下）。**P0 不提交本仓代码。**

## 五、P1 引擎接入 + 模型映射

### 5.1 引入两个模块

把引擎源码放进仓库（不要放 `tmp/`，那是工作区临时目录，已在 `.gitignore` 里）：

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
mkdir -p third_party
cp -r /n/HarmonyProjects/tmp/hbse_src/harmony-book-source-engine-main third_party/harmony-book-source-engine
rm -rf third_party/harmony-book-source-engine/.git
rm -rf third_party/harmony-book-source-engine/*/node_modules
rm -rf third_party/harmony-book-source-engine/*/build
```

`build-profile.json5` 的 `modules` 数组加两项（照 `tmp/probe-sourceengine/build-profile.json5` 的写法）：

```json5
{ name: 'sourceengine', srcPath: './third_party/harmony-book-source-engine/sourceengine' },
{ name: 'quickjs', srcPath: './third_party/harmony-book-source-engine/quickjs' }
```

`entry/oh-package.json5` 的 `dependencies` 加两项（现在是空的 `{}`）：

```json5
'@legado/sourceengine': 'file:../third_party/harmony-book-source-engine/sourceengine',
'@devzeng/quickjs': 'file:../third_party/harmony-book-source-engine/quickjs'
```

改完先跑 `bash scripts/build-hap.sh`，能编过再往下。编不过先确认 ohpm 依赖装了没：

```bash
"/d/Program Files/Huawei/DevEco Studio/tools/ohpm/bin/ohpm" install --all
```

### 5.2 新建 Legado → 引擎模型映射层

新文件 `entry/src/main/ets/bookSource/LegadoSourceMapper.ets`（`bookSource/` 是新目录）。

**这是本批唯一有难度的活**。引擎不提供这层：`NativeSourceSpec.fromObject` 会直接抛出「不是原生书源：缺少 sourceFormat: native」（`NativeSourceSpec.ts:419`），而 `ruleSearch` / `ruleExplore` / `ruleBookInfo` / `ruleToc` / `ruleContent` / `ruleReview` 这六个 Legado 键名在整个 `sourceengine` 里 **0 文件命中**。

最小样本在 `tmp/probe-sourceengine/entry/src/main/ets/pages/Probe.ets:53-73`（14 行手写映射），但它只映射 5 个字段。完整版按下面这张表做。

**顶层字段对照**（引擎 `BookSource` 类在 `model/data/Book.ts:317-385`）：

| Legado 键 | 引擎字段 | 行号 | 备注 |
| --- | --- | --- | --- |
| `bookSourceUrl` | `bookSourceUrl` | `:325` | 主键，两处同名 |
| `bookSourceName` | `bookSourceName` | `:326` | 同 |
| `bookSourceGroup` | `bookSourceGroup` | `:328` | 上游可空，引擎非空默认空串 |
| `bookSourceType` | `bookSourceType` | `:327` | 数字枚举 0 文本 / 1 音频 / 2 图片 / 3 文件 |
| `bookUrlPattern` | `bookUrlPattern` | `:337` | 同 |
| `customOrder` | `customOrder` | `:354` | 同 |
| `enabled` | `enabled` | `:358` | 同 |
| `enabledExplore` | `enabledExplore` | `:359` | 同 |
| `jsLib` | `jsLib` | `:340` | 兼容书源用它存函数库 |
| `enabledCookieJar` | `enabledCookieJar` | `:364` | 同 |
| `concurrentRate` | `concurrentRate` | `:363` | 同 |
| `header` | `header` | `:343` | 同 |
| `loginUrl` | `loginUrl` | `:330` | 同 |
| `loginUi` | `loginUi` | `:331` | 同 |
| `loginCheckJs` | `loginCheckJs` | `:332` | 同 |
| `bookSourceComment` | `bookSourceComment` | `:329` | 同 |
| `variableComment` | `variableComment` | `:350` | 同 |
| `lastUpdateTime` | `lastUpdateTime` | `:352` | 同 |
| `respondTime` | `respondTime` | `:353` | 引擎默认 180000，与上游一致 |
| `weight` | `weight` | `:362` | 同 |
| `exploreUrl` | `exploreUrl` | `:339` | 同 |
| `searchUrl` | `searchUrl` | `:338` | 同 |
| `eventListener` | `eventListener` | `:356` | 字段在，引擎无执行入口 |
| `customButton` | `customButton` | `:355` | 字段在 |
| `ruleSearch` | `searchRule` | `:345` | 逐字段映射，见 5.3 |
| `ruleExplore` | `exploreRule` | `:346` | 同上 |
| `ruleBookInfo` | `bookInfoRule` | `:347` | 同上 |
| `ruleToc` | `tocRule` | `:348` | 同上 |
| `ruleContent` | `contentRule` | `:349` | 同上 |
| `coverDecodeJs` | 引擎无此字段 | — | 挪到原生定义的 `NativeCoverDecodeSpec`（`NativeSourceSpec.ts:304-312`）。本工程不接原生定义，封面解密能力丢失，如实登记 |
| `exploreScreen` | 引擎无此字段 | — | 引擎改用 `NativeFilterGroup`。发现页筛选档位丢失，登记 |
| `ruleReview` | 引擎无 `ReviewRule` 类 | — | 段评 / 书评能力整体没有，登记 |
| `homepageModules` | 引擎无此字段 | — | 本任务不做（判断段第九节） |

### 5.3 六个 rule 对象的逐字段差异

**必须按这张表逐字段搬，不能整体 `JSON.parse` 塞进去**（键名不同，整体塞等于全丢）。

**`ruleSearch` → `searchRule`**（`Book.ts:401-413`）：`bookList` / `name` / `author` / `intro` / `kind` / `lastChapter` / `updateTime` / `bookUrl` / `coverUrl` / `wordCount` 十项同名直接搬；`checkKeyWord` 引擎**无**（校验关键字丢失）；引擎多一个 `status`。

**`ruleExplore` → `exploreRule`**（`Book.ts:415-427`）：上游 10 项全部同名直接搬；引擎多一个 `status`。

**`ruleBookInfo` → `bookInfoRule`**（`Book.ts:429-441`）：`init` / `name` / `author` / `intro` / `kind` / `lastChapter` / `updateTime` / `coverUrl` / `tocUrl` / `wordCount` 十项同名直接搬；`canReName` / `downloadUrls` / `relatedBooks` 引擎**无**（三项丢失）；引擎多一个 `status`。

**`ruleToc` → `tocRule`**（`Book.ts:443-452`）：`chapterList` / `chapterName` / `chapterUrl` / `nextTocUrl` / `isVip` / `isPay` / `updateTime` 七项同名直接搬；`preUpdateJs` / `formatJs` / `isVolume` 引擎**无**（三项丢失，其中 `isVolume` 只在原生定义侧有）；引擎多一个 `chapterListAddition`。

**`ruleContent` → `contentRule`**（`Book.ts:454-467`）：`content` / `title` / `sourceRegex` / `replaceRegex` / `imageDecode` / `imageStyle` / `payAction` / `nextContentUrl` 八项同名直接搬；`subContent` / `webJs` / `callBackJs` 引擎**无**（三项丢失）；引擎多 `images` / `audioUrl` 两个。

**`ruleReview`**：引擎没有 `ReviewRule` 类，整块丢失。

**映射层四条硬要求**：

1. `sourceJson` 字符串是唯一真值。映射是**只读投影**，绝不回写 —— 备份必须保持 Legado 原格式（`BackupRepository.ets:833` 走 `BookSourceRepository.exportRules` 直接拼 `sourceJson`）。
2. 上面所有「丢失」的字段映射时**不要抛异常、不要打警告**，静默跳过。904 条书源里带这些字段的很多，逐条报警会把日志刷爆。
3. 映射结果**不许缓存**。`sourceJson` 会被编辑页改，缓存会读到旧值。
4. 引擎字段是「非空默认」，Legado 是「可空」。所有 `string | null` 的 Legado 值写入引擎字段前统一 `?? ''`。

### 5.4 实现运行时持久化

引擎要求宿主实现 `BookSourceRuntimePersistence`，接口定义在 `core/book/BookSourceRuntimeStore.ts`：

| 方法 | 行号 | 做什么 |
| --- | --- | --- |
| `getBookSource(bookSourceUrl)` | `:27` | 按主键读一条，返回 `BookSource` 或 `null` |
| `updateLoginRuntime(bookSourceUrl, variable, loginHeader, loginInfo)` | `:32` | 回写三个运行时字段 |

新文件 `entry/src/main/ets/bookSource/BookSourceRuntimePersistenceImpl.ets`：

- `getBookSource` → 走 `BookSourceRepository.getAll()` 找到对应条，再过 `LegadoSourceMapper`。
- `updateLoginRuntime` → 更新 `sourceJson` 里的 `variable` / `loginHeader` / `loginInfo` 三个键，再 `BookSourceRepository.save()`。**注意**：这三个键在 Legado 的 `BookSource` 实体里不存在（它们在 `BaseSource.kt` 的 `getLoginHeader` / `getVariable` 等方法里），本地 `sourceJson` 里现在多半没有 —— 写之前先 `JSON.parse` 检查，没有就新增。
- 在 `entry/src/main/ets/entryability/EntryAbility.ets` 的 `onCreate()` 里 `BookSourceRuntimeStore.install(new BookSourceRuntimePersistenceImpl())`。

### 5.5 P1 上机验收

**P1 没有任何用户可见界面变化**，验收靠临时探针：

1. 临时加 `entry/src/main/ets/pages/BookSourceProbePage.ets`，照 `tmp/probe-sourceengine/entry/src/main/ets/pages/Probe.ets` 的结构，但**映射改用 `LegadoSourceMapper`，不手写**。
2. 从 `book_sources` 表读一条真实书源（设备上已有 904 条），跑搜索 → 目录 → 正文，逐步骤把 HTTP 状态与结果条数打屏。
3. 截图存 `tmp/acceptance/`。
4. **验完删掉探针页，不提交**。

**判据**：映射出的引擎 `BookSource` 能跑通与 `Probe.ets` 手写映射**完全相同**的链路 —— 同一个源、同一本 `剑来`、同样的章节数与正文长度（允许逐次抓取的微小差异，但数量级必须一致）。

## 六、P2 单源执行链（五个调度器）

引擎的 `sourceengine/README.md` 明写：「搜索、发现以及详情/目录/正文的调度（`SearchCoordinator`、`ExploreCoordinator`、`WebBookService`）不在本包里，由宿主应用实现」。本批把这五个调度器写出来。

### 6.1 文件结构

新建 `entry/src/main/ets/bookSource/` 目录，五个文件：

| 文件 | 对应上游 | 做什么 |
| --- | --- | --- |
| `SourceHttp.ets` | `help/http/HttpHelper.kt` | `HttpClient` 的单例封装 + `AnalyzeUrl` 工厂 |
| `SearchCoordinator.ets` | `domain/usecase/SearchBooksUseCase.kt` | 多书源并发搜索 + 结果合并。**本批只建文件与类骨架（`class SearchCoordinator` + 空方法 `search(...): Promise<SourceSearchResult[]>`，方法体 `throw new Error('P3 未实现')`），P3 才填实** |
| `ExploreCoordinator.ets` | `ui/main/explore/ExploreViewModel.kt` | 发现。**本批同样只建骨架，P7 才填实** |
| `WebBookService.ets` | `model/webBook/WebBook.kt`（510 行，17 个方法） | `searchBook` / `getBookInfo` / `getChapterList` / `getContent` 四个 |
| `BookSourceRuntime.ets` | — | 把上面四个串起来，对 UI 暴露一个 `runSearch(sourceUrl, keyword)` 之类的门面 |

### 6.2 上游对应的四个方法

`model/webBook/WebBook.kt` 的公开方法（我逐行读过）：

| 上游方法 | 行号 | 本地要写什么 |
| --- | --- | --- |
| `searchBook` | `:36` | 用 `searchUrl` 建请求 → 拿 HTML → `AnalyzeRule.getElements(ruleSearch.bookList)` → 逐条 `getString` 取 name/author/bookUrl/coverUrl/intro/kind/lastChapter/wordCount |
| `getBookInfo` | `:230` | 用 `bookUrl` 拿详情页 → 跑 `ruleBookInfo.init`（若有）→ 逐字段取值 → 得到 `tocUrl` |
| `getChapterList` | `:291` | 用 `tocUrl` 拿目录页 → `getElements(ruleToc.chapterList)` → 逐条取 chapterName/chapterUrl/isVip/isPay → 处理 `nextTocUrl` 翻页 |
| `getContent` | `:370` | 用章节 `url` 拿正文页 → `getStringList(ruleContent.content)` → 跑 `replaceRegex` → 处理 `nextContentUrl` 翻页 |

### 6.3 引擎侧对应能力（已实测，直接用）

| 要用的 | 引擎位置 | 签名 |
| --- | --- | --- |
| HTTP 客户端 | `core/http/HttpClient.ts:129` | `constructor(timeout: number = 8000)`；主方法 `async execute(req: HttpRequest): Promise<HttpResponse>` `:191`；二进制 `executeBinary` `:462`；`cancelAll()` `:644` |
| URL 解析 + 请求构造 + 发请求 | `core/rule/AnalyzeUrl.ts:52` | `constructor(source: BookSource \| null, client: HttpClient, runtimeSourceHeaders: Record<string, string> = {})`；`parse(urlTemplate)` `:122`；另有 `fetch` 直发 |
| 规则求值 | `core/rule/AnalyzeRule.ts:69` | `constructor(content = '', baseUrl = '', ctx?)`；`getString(rule, isUrl = false)` `:139`；`getStringList(rule)` `:144`；`getElements(rule)` `:149`；`activateChainedReplacements()` `:98` |
| 限流 | `core/http/BookSourceRateLimiter.ts` | `AnalyzeUrl.setStageRate()` `:71` 挂进去 |
| 取消 | `AnalyzeUrl.setCancelCheck(check)` `:64` | 传一个 `() => boolean` |

### 6.4 五个必须绕开的坑

1. **`{{page}}` / `{{key}}` 在引擎 `AnalyzeUrl.ts` 里零命中**。模板替换实际在 `JsRuntime.evalTemplate`（`:35-40`），`AnalyzeUrl` 只解析 URL 选项 JSON。所以要自己把 `searchUrl` 里的 `{{page}}` / `{{key}}` 替换掉再交给 `parse()`。上游 `AnalyzeUrl.kt` 是内建的，引擎不是。
2. **目录翻页与正文翻页引擎有、但只在原生书源路径**（`NativeSourceRunner.toc:806-847` / `content:1016-1053`）。兼容书源路径（`AnalyzeRule` / `AnalyzeUrl`）要自己写翻页循环。上游口径：单页串行、多页并发上限 4（`model/webBook/BookContent.kt:40` 的 `maxNextPageConcurrency = 4`，使用点在 `:125`）。
3. **`ruleToc.preUpdateJs` 与 `ruleContent.webJs` 引擎没有**（见 5.3）。有这两个字段的源跑不出完整目录/正文，如实返回部分结果并记日志，不要假装成功。
4. **编码**：`HttpClient` 已做（先看 `Content-Type` 的 charset，再看 `<meta charset>`，`gb2312`/`gbk` 归一 `gb18030`，见 `HttpClient.ts:715-755`）。不要自己再解一遍。
5. **`java.getElements` 引擎不在白名单**（判断段 4.2 实测 55 条源用它）。若某源的 `searchUrl` 里带 `java.getElements(...)`，会抛脚本不支持 —— 这是真实缺口，如实上抛。

### 6.5 门面对外签名

`BookSourceRuntime.ets` 暴露给 UI 的最小接口（P3 起要用）：

```ts
export interface SourceSearchResult {
  sourceUrl: string;
  sourceName: string;
  books: SearchBookItem[];
  error: string;        // 空串表示成功
  elapsedMs: number;
}

export class BookSourceRuntime {
  static async searchOne(sourceUrl: string, keyword: string, page: number): Promise<SourceSearchResult>;
  static async detail(sourceUrl: string, bookUrl: string): Promise<RemoteBookDetail>;
  static async toc(sourceUrl: string, bookUrl: string, tocUrl: string): Promise<RemoteChapter[]>;
  static async content(sourceUrl: string, chapterUrl: string): Promise<string>;
}
```

### 6.6 P2 上机验收

探针页改名 `BookSourceRuntimeProbePage.ets`，改成调 `BookSourceRuntime.searchOne` / `detail` / `toc` / `content` 四步。

**判据（四条全过）**：

1. 搜索出 ≥ 1 条结果，书名与网页上一致。
2. 详情能拿到 `tocUrl`（或 `bookUrl` 本身当 `tocUrl`）。
3. 目录章节数 > 0，第一章名字正确。
4. 正文长度 > 500 字，开头一段能对上网页。

**并且至少跑 5 个不同的源**，把每个源的这四步结果做成表。5 个里有 3 个全过才算 P2 完成。

## 七、P3 多源搜索 + 搜索页

### 7.1 多源并发编排

上游 `domain/usecase/SearchBooksUseCase.kt`（399 行）的核心三段，逐段对照写：

| 上游 | 行号 | 做什么 |
| --- | --- | --- |
| 筛可搜索源 | `:89-105` | 并发查每个 part 的源，跳过 `searchUrl` 为空的、跳过类型不匹配的；空则抛「可搜索书源为空」 |
| 并发搜索 | `:116-122` | `searchableSources.asFlow().flatMapMerge(concurrency)`，每个源在自己的 IO 上下文里跑 |
| 增量合并 | `:123-160` | 每完成一个源就 `merger.merge(result.books)` 并 `emit(Progress(...))`，UI 边搜边出 |

**结果合并器** `SearchResultMerger`（`:107`，类在 `:236-341`）：

- 四个桶（`classifyBucket` `:300`）+ 每桶内 `LinkedHashMap<SearchBookKey, SearchBook>`，`SearchBookKey = (name, author)`。
- 同 key 命中时把新源的 `origins` 并进旧条目（`:246-298`）。
- `sortBucket` `:330-339` 按 `origins.size` 降序 —— **来源越多的书排越前**，这就是「多源合并」的用户价值。
- `getSortedList()` `:341`。

本地新建 `entry/src/main/ets/bookSource/SearchResultMerger.ets`，四个桶的 `classifyBucket` 规则照上游 `:300-315` 抄。

### 7.2 并发度与取消

- 并发度：读设置，默认取 `min(启用书源数, 8)`。**不要开满** —— 904 条源全并发会把模拟器网络栈打爆。
- 取消：`AnalyzeUrl.setCancelCheck(() => this.cancelled)`（`AnalyzeUrl.ts:64`）。用户退出搜索页必须真取消，否则后台还在跑几十个请求。
- 单源超时：上游 `withTimeout(60000L)`（`:189`）。照抄 60 秒。

### 7.3 搜索页改造

本地 `entry/src/main/ets/pages/SearchPage.ets`（361 行）现在是只搜本地书。改造点：

| 现状 | 行号 | 改成 |
| --- | --- | --- |
| `@Prop sourceScope: boolean = false` | `:26` | 保留，作为「是否搜在线」的开关 |
| `searchOnline()` 弹「将在 P5 接入」 | `:86-92` | 改成真跑 `SearchCoordinator` |
| `sourceScope` 时的空态 | `:168-170` | 改成搜索结果列表 |
| 顶栏设置按钮弹「将在在线书源搜索接入后提供」 | `:109` | P3 暂不动，P6 之后再做 |

**要加的三块**（上游行号对照）：

1. **结果三视图**（上游 `SearchScreen.kt:530-587` 平铺 / `SearchSourceSection.kt` 按源分组 / `:1119-1209` 展开单源）。本地先只做平铺 + 按源分组两档，展开单源放 P3 末尾或 P4。
2. **结果尾部四态**（上游 `:1062-1111`）：搜索中 → 转圈 + `加载中…`；无结果 → `没有找到相关书籍`；`hasMore` → `上拉或点击按钮加载更多`；结束 → 空。
3. **范围选择面板**：本地 `:283-346` 已有 `ScopePanel`，把选项从「本地分组」扩成「全部分组 + 启用书源的分组 + 单源多选」。上游编码方式是 `BookSearchScope.encodeGroups` / `encodeSources`（`SearchScope.kt`），本地可以简化成 `{ mode: 'all' | 'groups' | 'sources', values: string[] }`。

### 7.4 在线书入书架的前置改动（本批必须一起做）

这两条是判断段第八节的硬约束 1 与 2，P3 一开就必须改，否则在线书存进 books 表也读不回来：

**改动 A：`isLocal` 松开**。

`entry/src/main/ets/data/BookRepository.ets:1102` 现在是硬编码 `isLocal: true`。改成按 `origin` 判：

```ts
// 上游 Book.origin 的语义就是「书源 URL」，默认 BookType.localTag（本地书）
// 本地 books 表有 origin 列，但 selectBooksSql 没读它（见改动 B）
isLocal: origin === '' || origin === 'loc_book'
```

**影响面**：全仓 30 个文件 94 处 `isLocal` 引用（`pages/ReaderPage.ets` 24 / `data/BookRepository.ets` 11 / `pages/Index.ets` 9 / `pages/BookInfoPage.ets` 7 等）。改完必须逐页回归，特别是阅读页（本地书与在线书的正文来源不同）。

**改动 B：`origin` 列读出来**。

- `selectBooksSql`（`:234-237`）末尾加 `` `origin`, ``（注意它会改变 `readBookRow` 的列索引，`format` / `latestChapterTitle` / `lastCheckCount` / `wordCount` / `isPrivate` / `variable` 这些靠位置读的要全部往后挪）。
- `readBookRow`（`:1042`）加 `origin: RdbCodec.optionalText(resultSet, <新索引>) ?? 'loc_book'`。
- `toBookArgs`（`:1678`）里 `:1705` 的字面量 `'loc_book'` 改成 `book.origin ?? 'loc_book'`。
- `model/Book.ets`（216 行）加 `origin?: string` 字段。

**改动 C：在线书的 `bookUrl` 规则**。上游在线书的 `bookUrl` 是书源的 `bookUrl` 规则算出来的地址。本地 `BookRepository.bookIdFromUrl`（`:823-827`）是从文件名去扩展名，对 URL 不适用。要新增一条：在线书的 `bookUrl` 直接用源给的地址，不要去扩展名。

### 7.5 P3 上机验收

1. 搜索框输入关键词，切到「在线书源」范围，能看到多源并发搜索结果边出边更新。
2. 同一本书被多个源命中时，卡片上显示来源数（≥ 2），且排在前面。
3. 搜索中点返回，确认后台请求真停了（`hdc shell` 抓 log 不再有网络请求）。
4. 把一条搜索结果「加入书架」，回书架页能看到它，且**打开能读**（这验证了改动 A/B/C 三处）。
5. 截图存 `tmp/acceptance/p3-*.jpeg`。

## 八、P4 管理页列表与条目操作

### 8.1 列表渲染

本地 `entry/src/main/ets/pages/ProfileSubPages.ets:224-228` 现在是 `ModuleEmpty` 空态。换成列表：

```ts
List({ space: 8 }) {
  ForEach(this.visibleSources(), (item: BookSourceRow) => {
    ListItem() {
      this.SourceRow(item)
    }.swipeAction({ end: this.SourceRowActions(item) })
  }, (item: BookSourceRow) => item.bookSourceUrl)
}
```

**每行要显示什么**（上游 `BookSourceScreen.kt:606-750` 的 `ReorderableSelectionItem`）：

| 元素 | 上游行号 | 本地怎么取 |
| --- | --- | --- |
| 书名（`title`） | `:668` | `bookSourceName` |
| 域名 | `:642` | 从 `sourceJson.bookSourceUrl` 用 `new URL(...).host` 取；`'#'` 时按上游 `:643` 规则不显示 |
| 分组 | `:680-687` | `bookSourceGroup` |
| 校验信息 | `:688-695` | 本地零对应物，**先留空**（P4 不做校验，见 8.5） |
| 发现态圆点 | `:673-677` | `bookSourceType` + `sourceJson.exploreUrl` 非空 + `enabledExplore` |
| 启用开关 | `:697` | `enabled`，切换调 `BookSourceRepository.save()` |
| 编辑按钮 | `:702-706` | P5 才接，现在弹「编辑页在 P5 实现」 |
| 溢出菜单 | `:708-745` | 见 8.2 |
| 拖拽把手 | `:629-651` | 仅「手动排序 + 非按域名分组」时可拖 |

### 8.2 条目菜单 7 项

上游 `BookSourceItemMenu`（`BookSourceScreen.kt:844-899`）：

| 项 | 行号 | 显示条件 | 中文原文 | 本地落点 |
| --- | --- | --- | --- | --- |
| 置顶 | `:866` | `canMoveToEdge`（手动排序且非按域名分组） | 置顶 | `BookSourceRepository` 加 `moveToEdge(urls, toTop)` |
| 置底 | `:869` | 同上 | 置底 | 同上 |
| 登录 | `:874` | `item.hasLoginUrl` | 登录 | P9 才真做，现在弹「登录在 P9 实现」 |
| 搜索 | `:878` | 恒显示 | 搜索 | 跳 P3 的搜索页，`keyword` 带源名，范围锁定该源 |
| 调试 | `:881` | 恒显示 | 调试 | P10 才做，现在弹「调试页在 P10 实现」 |
| 删除 | `:884` | 恒显示 | 删除 | 确认后 `BookSourceRepository` 删一条 |
| 启停发现 | `:887-896` | `item.hasExploreUrl` | 启用发现 / 禁用发现 | 改 `sourceJson.enabledExplore` + 存 |

### 8.3 多选批量 11 项

上游 `BookSourceScreen.kt:455-521` 的 `selectionSecondaryActions`：

| 顺序 | 中文原文 | 行号 | 本地实现 |
| --- | --- | --- | --- |
| 1 | 启用所选 | `:456` | `setEnabledForSelection(ids, true)` |
| 2 | 禁用所选 | `:464` | `setEnabledForSelection(ids, false)` |
| 3 | 启用发现 | `:472` | `setExploreEnabled(ids, true)` |
| 4 | 禁用发现 | `:480` | `setExploreEnabled(ids, false)` |
| 5 | 添加分组 | `:488` | 对话框输入组名 → 批量加 |
| 6 | 移除分组 | `:489` | 对话框输入组名 → 批量删 |
| 7 | 置顶所选 | `:490` | `moveToEdge(ids, true)` |
| 8 | 置底所选 | `:498` | `moveToEdge(ids, false)` |
| 9 | 选中所选区间 | `:506` | 选中首尾之间的全部（`checkSelectedInterval`） |
| 10 | 校验书源 | `:513` | P4 不做，弹「批量校验在后续版本提供」 |
| 11 | 导出 | `:519` | 打包成 JSON 文件，走 `picker.DocumentSaveOptions` |

**这些批量操作最好在 `BookSourceRepository` 里加一个 `updateMany(updates: Map<string, Partial<BookSource>>)`**，不要循环单条 `save()` —— 904 条里选中 100 条时单条写会卡。

### 8.4 拖拽排序

上游 `onMoveItem`（`:629-651`）→ `CommitSortOrder(moved.map { it.id }, state.sortAscending)`。本地：

```ts
List() { ... }
.onMove((from: number, to: number) => {
  // 重排 visible 数组，然后把整个顺序写回 customOrder
  // 降序时公式照上游：order = isDescending ? maxOrder - index : index + 1
})
.editMode(this.canReorder() ? EditMode.Editable : EditMode.None)
```

**先例**：本仓 `entry/src/main/ets/pages/BookshelfPage.ets:2481` 已有 `.onMove` 用法，照那个写。

### 8.5 P4 明确不做

| 不做项 | 理由 |
| --- | --- |
| 书源校验（单条 / 批量 / 六项校验设置） | 上游走 `BookSourceCheckService` 后台 Service + 通知，鸿蒙形态完全不同。判断段第九节已把它列为另立项 |
| 三路导入（本地 / 二维码 / 网络） | 归 P6 |
| 编辑页 | 归 P5 |
| 域名分组显示 | 上游 `groupByDomain`（`:590`），本地溢出菜单已有开关但列表没实现。**P4 顺手做**：按 `host` 排序并在切换处插标题行 |

### 8.6 P4 上机验收

1. 管理页显示 904 条书源（列表滚动流畅，不卡）。
2. 搜索框输入源名，列表实时过滤。
3. 分组筛选面板选中某分组，列表只剩该组。
4. 切排序方式（手动 / 名称 / 地址 / 更新时间 / 响应时间 / 启用状态），顺序变化正确；切「反序」再变一次。
5. 手动排序下长按拖动一行，松手后顺序保持（退出重进仍是新顺序）。
6. 长按进入多选，选 3 条，批量「禁用所选」，三条开关全变灰。
7. 截图存 `tmp/acceptance/p4-*.jpeg`。

## 九、P5 书源编辑页

### 9.1 新页面

新建 `entry/src/main/ets/pages/BookSourceEditPage.ets`，路由加 `model/Book.ets` 的 `ProfileRoute` 枚举（现在 `:178` 已有 `BOOK_SOURCE_MANAGE`，加一个 `BOOK_SOURCE_EDIT`），在 `pages/Index.ets` 的 `profileSubpage ===` 分支链挂载（范式：`ProfileRoute.BOOK_SOURCE_MANAGE` 在 `:9787`）。

### 9.2 六个 tab

上游 `BookSourceEditContract.kt:11-18`：基本 / 搜索 / 发现 / 详情 / 目录 / 正文。中文原文在 `values-zh-rCN/strings.xml` 的 `source_tab_base` / `source_tab_search` / `source_tab_find` / `source_tab_info` / `source_tab_toc` / `source_tab_content`。

### 9.3 68 个字段槽

上游 `BookSourceEditViewModel.kt:325-406` 的 `FIELD_SPECS`，每个是 `(path, labelRes)`：

**基本（13 个）**：`bookSourceUrl` 源 URL（sourceUrl）/ `bookSourceName` 源名称（sourceName）/ `bookSourceGroup` 源分组（sourceGroup）/ `bookSourceComment` 源注释（sourceComment）/ `loginUrl` 登录 URL(loginUrl) / `loginUi` 登录 UI（loginUi）/ `loginCheckJs` 登录检查 JS（loginCheckJs）/ `coverDecodeJs` 封面解密（coverDecodeJs）/ `bookUrlPattern` 书籍 URL 正则（bookUrlPattern）/ `header` 请求头（header）/ `variableComment` 变量说明(variableComment) / `concurrentRate` 并发率（concurrentRate）/ `jsLib`（无中文标签，直接显示 jsLib）

**搜索（11 个）**：`searchUrl` 搜索地址（url）/ `ruleSearch.checkKeyWord` 校验关键字（checkKeyWord）/ `ruleSearch.bookList` 书籍列表规则（bookList）/ `ruleSearch.name` 书名规则（name）/ `ruleSearch.author` 作者规则（author）/ `ruleSearch.kind` 分类规则（kind）/ `ruleSearch.wordCount` 字数规则（wordCount）/ `ruleSearch.lastChapter` 最新章节规则（lastChapter）/ `ruleSearch.intro` 简介规则（intro）/ `ruleSearch.coverUrl` 封面规则（coverUrl）/ `ruleSearch.bookUrl` 详情页 URL 规则（bookUrl）

**发现（11 个）**：`exploreUrl` 发现地址规则（url）/ `ruleExplore.bookList` / `.name` / `.author` / `.kind` / `.wordCount` / `.lastChapter` / `.intro` / `.coverUrl` / `.bookUrl` 十项同名标签同上 / `homepageModules` 首页模块 (JSON)

**详情（12 个）**：`ruleBookInfo.init` 预处理规则（bookInfoInit）/ `.name` / `.author` / `.kind` / `.wordCount` / `.lastChapter` / `.intro` / `.coverUrl` / `.tocUrl` 目录 URL 规则（tocUrl）/ `.canReName` 允许修改书名作者（canReName）/ `.downloadUrls` 下载 URL 规则 / `.relatedBooks` 关联书籍（relatedBooks）

**目录（10 个）**：`ruleToc.preUpdateJs` 更新之前 JS（preUpdateJs）/ `ruleToc.chapterList` 目录列表规则（chapterList）/ `.chapterName` 章节名称规则（ChapterName）/ `.chapterUrl` 章节 URL 规则（chapterUrl）/ `.formatJs` 格式化规则(formatJs) / `.isVolume` Volume 标识（isVolume）/ `.updateTime` 更新时间（ChapterInfo）/ `.isVip` VIP 标识（isVip）/ `.isPay` 购买标识（isPay）/ `.nextTocUrl` 目录下一页规则（nextTocUrl）

**正文（11 个）**：`ruleContent.content` 正文规则（content）/ `.subContent` 副文规则（subContent）/ `.title` 章节名称规则 / `.nextContentUrl` 正文下一页 URL 规则（nextContentUrl）/ `.webJs` WebView JS（webJs）/ `.sourceRegex` 资源正则（sourceRegex）/ `.replaceRegex` 替换规则（replaceRegex）/ `.imageStyle` 图片样式（imageStyle）/ `.imageDecode` 图片解密（imageDecode）/ `.payAction` 购买操作（payAction）/ `.callBackJs`（无中文标签）

合计 13+11+11+12+10+11 = **68**，与取证包一致。

### 9.4 字段读写怎么落到 `sourceJson`

`path` 是点路径（`ruleSearch.bookList`）。读写用两个辅助函数：

```ts
// 读：把 sourceJson 解析成对象，按 path 逐段下钻
private static readPath(root: Record<string, Object>, path: string): string
// 写：逐段建对象（缺的段自动创建空对象），末段赋字符串
private static writePath(root: Record<string, Object>, path: string, value: string): void
```

**保存时整条回写 `sourceJson`**，同时更新 5 个派生列（name / group / type / enabled / customOrder）—— 与 `BookSourceImporter.toRule`（`:91-116`）保持同一口径。

### 9.5 六个选项卡

上游 `BookSourceEditScreen.kt:255-319`：

| 项 | 中文原文 | 默认值 | 落哪个键 |
| --- | --- | --- | --- |
| 类型 | 类型 | 0（文本） | `bookSourceType`，下拉四档：文本 / 音频 / 图片 / 文件 |
| 启用 | 启用 | true | `enabled` |
| 发现 | 发现 | true | `enabledExplore` |
| CookieJar | CookieJar | true | `enabledCookieJar` |
| EventListener | EventListener | false | `eventListener` |
| 自定义按钮 | 自定义按钮 | false | `customButton` |

`book_type` 数组的四个中文在 `app/src/main/res/values-zh-rCN/arrays.xml:3-8`：文本 / 音频 / 图片 / 文件。

### 9.6 溢出菜单 9 项

上游 `BookSourceEditScreen.kt:394-415`：

| 项 | 中文原文 | 本地 |
| --- | --- | --- |
| 登录 | 登录 | 保存并跳登录（P9 才真做，现在弹原因） |
| 搜索 | 搜索 | 保存并跳搜索（P3 已有） |
| 清除 Cookie | 清除 Cookie | P9 才做 |
| 自动补全 | 自动补全 | 本页内开关，影响字段输入是否补全 |
| 拷贝源 | 拷贝源 | 复制 `sourceJson` 到剪贴板 |
| 粘贴源 | 粘贴源 | 从剪贴板读 JSON 覆盖当前 |
| 设置源变量 | 设置源变量 | P9 才做 |
| 字符串分享 | 字符串分享 | 分享 `sourceJson` |
| 日志 | 日志 | P10 才做 |

### 9.7 新建书源的入口

P4 里 FAB（`ProfileSubPages.ets:229-234`）现在弹「书源编辑和保存尚未迁移」。本批接到 `BookSourceEditPage` 的新建模式（`sourceJson` 为空起步）。

### 9.8 P5 上机验收

1. 从管理页点「编辑」，进入某条真实书源，六个 tab 都能切，字段值正确显示。
2. 改一个字段（比如 `ruleSearch.name`），保存，退出重进，值还在。
3. 点 FAB 新建，填最少必需字段（url + name + searchUrl + ruleSearch.bookList），保存后出现在列表里。
4. 新建的源能搜出结果（这验证了编辑页写出的 `sourceJson` 与运行时读的是同一份）。
5. 备份导出，确认新建的源在 `bookSource.json` 里、且**是标准 Legado 格式**（用 python 读出来比对键名有没有 `ruleSearch`）。
6. 截图存 `tmp/acceptance/p5-*.jpeg`。

## 十、P6 导入导出三路

### 10.1 本地导入

上游 `BookSourceScreen.kt:533-541` 的 `importDocument.launch(arrayOf('application/json', 'text/plain', 'text/*'))`。

本地用 `picker.DocumentViewPicker`（先例：`entry/src/main/ets/data/ReaderFontRepository.ets:115-124`）：

```ts
const options = new picker.DocumentSelectOptions();
options.maxSelectNumber = 10;
options.fileSuffixFilters = ['.json', '.txt'];
const uris = await new picker.DocumentViewPicker(context).select(options);
```

读文件 → `BookSourceImporter.parse(text)`（`:53-88` 已实现）→ 弹导入选项对话框 → `BookSourceRepository.importRules()`（`:77`）。

### 10.2 二维码导入

**平台能力先确认**：本地全仓零命中扫码。

```bash
grep -rn 'scanBarcode\|scanCore\|@kit.ScanKit\|barcodeBarcode' entry/src/main/ets --include=*.ets | wc -l
```

鸿蒙的扫码能力在 `@kit.ScanKit`（`scanBarcode.startScanForResult`）。若 SDK 里有，用它；**若没有或模拟器跑不出**，按通用规矩第 9 条做成「点击弹当前平台无法适配」，并在弹窗文案里给出 SDK 探针证据（`grep 'scanBarcode' <SDK 路径>` 的输出）。

### 10.3 网络导入

上游 `:547` `import_on_line`。弹输入框收 URL → `HttpClient` 拉文本 → `BookSourceImporter.parse` → 同 10.1 的选项对话框。

**注意**：这条要用 P2 的 `SourceHttp`，不要另起一套 HTTP。

### 10.4 导出

上游 `:519` `export` + `:238` 导出面板。本地：

`BookSourceRepository.exportRules(rules)`（`:62`）已能产出标准 Legado JSON 数组。写出走 `picker.DocumentSaveOptions` + `fileIo`。

**写入范式**照 `entry/src/main/ets/data/TxtTocRuleRepository.ets:528-546`：`fileIo.openSync(uri, WRITE_ONLY | TRUNC)` → **`fileIo.writeSync(fd, content)` 直接传字符串**。注释里写了先 `encodeInto` 成 Uint8Array 再 write 在模拟器会报 `13900020 (EINVAL)` 写出 0 字节文件 —— 别踩。

### 10.5 导入选项对话框

上游 `BookSourceScreen.kt:282-311`，五个选项：

| 中文原文 | 行号 | 控件 | 语义 |
| --- | --- | --- | --- |
| 选中新增源 | `:282` | 菜单项 | 导入后选中本次新增的源 |
| 选中更新源 | `:285` | 菜单项 | 导入后选中本次更新的源 |
| 保留原名 | `:289` | 开关 | 导入时已有同名源则保留本地 `bookSourceName` |
| 保留分组 | `:297` | 开关 | 保留本地 `bookSourceGroup` |
| 保留启用状态 | `:305` | 开关 | 保留本地 `enabled` / `enabledExplore` |

本地 `BookSourceRepository.importRules`（`:77-102`）现在是按 `bookSourceUrl` 覆盖。要加这三个保留开关：上游逻辑在 `BookSourceViewModel.kt` 的导入函数里，实现时按「若开关为真则把本地已有值写回新条目」处理。

### 10.6 P6 上机验收

1. 导出一条书源，得到 JSON 文件，用 python 打开确认是 Legado 格式（顶层是数组、键名是 `ruleSearch` 等）。
2. 删掉那条，再通过网络导入同一个 URL（可用本地文件起个 http 服务，或用已知的书源合集地址），源回来了。
3. 勾「保留原名」导入一个改过名的源，名字没被覆盖。
4. 截图存 `tmp/acceptance/p6-*.jpeg`。

## 十一、P7 发现

### 11.1 `exploreUrl` 的四种写法

上游支持（取证包第 9 项）：

| 写法 | 形态 | 引擎侧 |
| --- | --- | --- |
| 单 URL | `https://site.com/list?page={{page}}` | `AnalyzeUrl.parse()` 能吃 |
| 多 URL | `url1\nurl2`（换行分隔，每行一个分类） | 要自己按行切 |
| 带分类名 | `分类名::url` | 上游 `BookSourceExtensions.kt` 解析，引擎无 |
| JSON 数据块 | `[{title, url, ...}, ...]` 整段 JSON | 上游 `BookSourceExtensions.kt:32` 解析，引擎无 |

本地新建 `entry/src/main/ets/bookSource/ExploreMenuParser.ets`，把这四种都解析成统一结构：

```ts
export interface ExploreMenu { title: string; url: string; }
export interface ExploreConfig { menus: ExploreMenu[]; }
```

### 11.2 分类 chip + 结果列表

本地 `entry/src/main/ets/pages/DiscoverPage.ets`（214 行）现在是 `sources` 恒空 → 恒画「当前没有发现源！」。改成：

1. 顶部横向滚动 chip 列出所有 `enabledExplore && exploreUrl 非空` 的源名。
2. 选中某源后，下方再一行 chip 列出该源的 `exploreUrl` 解析出的分类。
3. 结果区展示该分类下的书列表（复用 P3 的书卡片）。
4. 底部分页：`{{page}}` 递增，滚到底自动加载下一页。

上游界面在 `ui/main/explore/ExploreScreen.kt`（483 行）+ `ui/book/explore/ExploreShowScreen.kt`（564 行）。

### 11.3 P7 上机验收

1. 发现页显示 ≥ 5 个有发现源的书源。
2. 选一个源，出现分类 chip（≥ 2 个分类）。
3. 选一个分类，出现书列表（≥ 1 本），封面与书名正确。
4. 滚到底加载第二页，书列表追加（不是替换）。
5. 点一本书能进详情（P3 的 detail 链路）。
6. 截图存 `tmp/acceptance/p7-*.jpeg`。

## 十二、P8 换源

### 12.1 两个入口、六种界面

上游 `ui/book/changesource/`（1,443 行）：

| 文件 | 行数 | 做什么 |
| --- | --- | --- |
| `ChangeBookSourceComposeViewModel.kt` | 637 | 整书换源的核心逻辑 |
| `ChangeChapterSourceViewModel.kt` | 498 | 单章换源 |
| `ChangeChapterSourceContract.kt` | 87 | 单章换源的契约 |
| `ChangeSourceMigrationOptionsSheet.kt` | 124 | 迁移选项面板 |
| `ChangeSourceConfig.kt` | 26 | 迁移配置数据 |
| `ObservableSourceConfig.kt` | 71 | 可观察的源配置 |

界面本体在 `ui/widget/components/changeSource/` 下。

### 12.2 换源的核心流程

上游 `ChangeBookSourceUseCase.kt:117` 起：

1. **用书名 + 作者到候选源里搜**，得到候选书列表。
2. **每个候选都要取完整目录并校验** —— 这是关键差异点。上游 `sourceengine/README.md` 也强调了：「宿主换源时可复用候选缓存，但**应在确认完整目录后再替换书籍**；取消、超时与校验失败保留原书和进度」。
3. **确认替换后迁移阅读进度**：章节名精确匹配 → 模糊匹配 → 按比例折算。
4. **失败时保留原书、旧目录和进度**，不许写成成功。

### 12.3 迁移选项面板

上游 `ChangeSourceMigrationOptionsSheet.kt`（124 行）提供的是「哪些东西跟着迁移」：阅读进度 / 书签 / 阅读记录 / 书籍信息（封面、简介、标签）。

本地要新增 `entry/src/main/ets/pages/ChangeSourceSheet.ets`，做成 `bindSheet` 挂在详情页（`pages/BookInfoPage.ets` 的动作卡「换源」—— 现在那一项在 `onOverflowSelect` 里弹「未接入」）。

### 12.4 P8 上机验收

1. 详情页点「换源」，出现候选源列表（≥ 3 个源有结果）。
2. 每个候选显示源名 + 章节数 + 是否完整。
3. 选一个校验通过的，确认后书的目录变了，**阅读进度还在**（原第 N 章能对上）。
4. 选一个校验失败的（故意断网或选个慢源），确认后**原书与进度完全没变**。
5. 取消操作，原书不变。
6. 截图存 `tmp/acceptance/p8-*.jpeg`。

## 十三、P9 登录与 WebView

### 13.1 ArkWeb 宿主组件

**这是 P9 的硬前置**。引擎的 `BookSourceStageWebRuntime.get().attach(controller)` 需要一个真实的 `Web` 组件。

新建 `entry/src/main/ets/components/BookSourceStageRuntimeHost.ets`（照上游开源轻页的同名文件范式）：

```ts
@Component
export struct BookSourceStageRuntimeHost {
  controller: webview.WebviewController = new webview.WebviewController();
  aboutToAppear(): void {
    BookSourceStageWebRuntime.get().attach(this.controller);
  }
  build() {
    Web({ src: '', controller: this.controller })
      .javaScriptAccess(true)
      .domStorageAccess(true)
      .width(0).height(0)   // 隐藏宿主
  }
}
```

挂在 `pages/Index.ets` 的根 Stack 里（**常驻**，不要随页面销毁）。

**重要**：引擎 `BookSourceRuntimeRouter.ts:103-114` 对 `LOGIN` 阶段恒返回 `'arkweb'`（注释：「ArkWeb is already the established login path」）。P0 的 4.3 会测出这个依赖有多大。

### 13.2 `loginUi` 多步表单

上游 `ui/login/SourceLoginSheets.kt`（384 行）。`loginUi` 是 JSON，形态（见取证包第 11 项）：

```json
[{"name":"账号","type":"text"}, {"name":"密码","type":"password"}]
```

引擎侧有现成解析：`BookSourceScriptRunner.parseLoginItems(value)` `:124` / `parseStaticDynamicLoginItems(script)` `:75` / `dynamicLoginUiScript(source)` `:163` / `loginItems(source)` `:59`。**直接用，不要自己解析**。

### 13.3 登录结果三载体

上游 `BaseSource.kt:137-232`：

| 载体 | 上游方法 | 本地落点 |
| --- | --- | --- |
| cookie | `getLoginHeader` / `putLoginHeader` | 引擎的 `CookieStore` + 我们的 `sourceJson` |
| loginHeader | 同上 | `sourceJson.loginHeader` |
| loginInfo | `getLoginInfo` / `putLoginInfo` | `sourceJson.loginInfo` |

这三个键**都不在** Legado `BookSource` 实体的字段列表里（在 `BaseSource` 的方法里），所以 P1 的 `BookSourceRuntimePersistenceImpl.updateLoginRuntime` 已经在处理它们。本批把 UI 侧的读写接上。

### 13.4 通用 WebView 页

上游 `ui/browser/WebViewRouteScreen.kt`（331 行）+ `WebViewModel.kt`（149 行）。用于：验证码页、源站正文加载、`startBrowser` 类规则。

本地新建 `entry/src/main/ets/pages/SourceWebPage.ets`，接受一个 URL + 可选的回调（页面加载完把 HTML 传回）。

### 13.5 P9 上机验收

1. 找一个有 `loginUrl` 的源（904 条里 111 条有），点登录，弹出 `loginUi` 表单。
2. 随便填值提交，看登录结果（成功 / 失败 / 需要验证码），三种都算通过 —— 本批验的是链路通，不是真登录成功。
3. 登录后再搜该源，请求头里带上了 loginHeader（抓日志确认）。
4. 截图存 `tmp/acceptance/p9-*.jpeg`。

## 十四、P10 调试页

### 14.1 三个枚举

上游 `BookSourceDebugContract.kt:8-10`：

```kotlin
enum class BookSourceDebugTarget { Search, Explore, Info, Toc, Content }
enum class BookSourceDebugStatus { Loading, Idle, Running, Success, Failed, Cancelled }
enum class BookSourceDebugFilter { All, Messages, Sources, Errors }
```

中文原文在 `BookSourceDebugScreen.kt:294-315`：

| 目标 | 标题 | 输入提示 |
| --- | --- | --- |
| Search | 搜索 | 搜索关键字 |
| Explore | 发现 | 发现 URL |
| Info | 详情 | 详情页 URL |
| Toc | 目录 | 目录页 URL |
| Content | 正文 | 正文页 URL |

| 过滤 | 标题 | 判据（`BookSourceDebugScreen.kt:58-61`） |
| --- | --- | --- |
| All | 全部 | 全通过 |
| Messages | 过程 | `kind == Message \|\| kind == Completed` |
| Sources | 响应 | `kind.isSourcePayload` |
| Errors | 错误 | `kind == Error` |

### 14.2 界面四块

上游 `BookSourceDebugScreen.kt:110-290`：

1. 输入框（placeholder 随目标变，见上表）。
2. 示例列表（`examples`，点一条填进输入框）。
3. 结果列表（`entries`，每条显示 `message` + `elapsedMillis`，按 `kind` 上色）。
4. 详情浮层（点某条展开完整 `message`）。

**动作三个**：开始 / 停止 / 清除（Intent `Start` / `Stop` / `Clear`）。

### 14.3 调试数据的来源

上游 `BookSourceDebugViewModel` 接 `model/Debug` 的事件流。引擎侧对应物：

| 引擎 | 位置 | 用途 |
| --- | --- | --- |
| `BookSourceExecutionJournal` | `core/book/BookSourceExecutionJournal.ts` | 「Engine-neutral host-action journal」，记录每次请求 / 脚本执行 |
| `BookSourceDebugModels.ts` | `core/book/` | 调试事件模型 |
| `SourceEngineHost.setError` / `getError` | `:185` / `:194` | 错误上报，键 `bookSourceStageLastError`（`:121`） |

### 14.4 入口必须在 P4/P5 就建好

调试页的入口有两处，**P4 与 P5 就要做出来**（点了若 P10 未完则弹原因）：

1. 管理页条目菜单的「调试」（上游 `BookSourceScreen.kt:881`）。
2. 编辑页溢出菜单的「日志」（上游 `BookSourceEditScreen.kt:415`）。

### 14.5 P10 上机验收

1. 从管理页条目菜单点「调试」，进调试页，源名显示正确。
2. 目标选「搜索」，输入关键词，点「开始」，结果列表出现过程日志。
3. 切到「错误」过滤，只剩错误条目。
4. 点「停止」，日志停止增长。
5. 点「清除」，列表清空。
6. 截图存 `tmp/acceptance/p10-*.jpeg`。

## 十五、P11 收尾

### 15.1 七表盘面

**先跑一遍现状，记下数字**：

```bash
python scripts/parity-rows.py
```

当前基线（HEAD 实测）：

| 表 | 合计 | 已接 | 未接 | 不适用 |
| --- | --- | --- | --- | --- |
| BOOKSHELF.md | 345 | 276 | 64 | 5 |
| TXT-READER.md | 296 | 253 | 31 | 12 |
| READER-CONFIG.md | 189 | 176 | 11 | 2 |
| ZIP-BOOKSHELF-LAYOUT.md | 122 | 112 | 7 | 3 |
| ZIP-BOOKMARK.md | 117 | 83 | 30 | 4 |
| ZIP-THEME.md | 91 | 81 | 7 | 3 |
| ZIP-COVER.md | 66 | 58 | 6 | 2 |
| **合计** | **1226** | **1039** | **156** | **31** |

**书源相关的行在 `docs/parity/STATUS.md` 与 `docs/parity/BOOKSHELF.md` 的 B 块**。改动规则：

- 状态列只改 `未接` → `已接`，**不改行数**（不许删行、不许合并行）。
- 差异说明追加 `；**实现（rNNN）**：<一句话>`，`rNNN` 从 `docs/VALIDATION.md` 取下一个序号。
- 锚点行号现取，不许抄旧值（本仓锚点历史漂移严重）。

### 15.2 文档

| 文件 | 改什么 |
| --- | --- |
| `README.md` | 「已实现」段加书源；「未实现」段删掉书源相关行 |
| `docs/FEATURES.md` | 六模块里补「书源」的 N.1–N.4 四节 |
| `docs/PROJECT.md` | 队列里书源的状态更新 |
| `docs/MODULE-STATUS.md` | 书源模块从「未接」改状态 |
| `docs/GLOSSARY.md` | 补「书源 / 规则 / 发现 / 换源」四个术语 |
| `docs/VALIDATION.md` | 追加 rNNN 段的验收记录 |
| `docs/KNOWN-ISSUES.md` | 见 15.3 |

### 15.3 必须登记的 KI

这些是判断段里明确「会缺」的能力，**不许静默**：

| KI | 内容 |
| --- | --- |
| KI-BS1 | `ruleReview` 段评 / 书评能力整体缺失（引擎无 `ReviewRule` 类） |
| KI-BS2 | 十个 rule 字段在映射时丢失（引擎对应类无此字段）：`ruleSearch.checkKeyWord`；`ruleBookInfo` 的 `canReName` / `downloadUrls` / `relatedBooks`；`ruleToc` 的 `preUpdateJs` / `formatJs` / `isVolume`；`ruleContent` 的 `subContent` / `webJs` / `callBackJs` |
| KI-BS3 | `coverDecodeJs`（封面解密）与 `exploreScreen`（发现筛选档位）缺失 —— 引擎把它们挪到原生书源定义，本工程只走兼容书源路径 |
| KI-BS4 | `java.*` 桥 32 种方法未支持，影响 107 条书源（11.8%）。其中 `getElements`（55 条）、`connect`（24 条）可能有替代，未验证 |
| KI-BS5 | 书源校验（单条 / 批量 / 六项设置）整块未做 |
| KI-BS6 | `homepageModules` 首页模块不做 |

### 15.4 三件套体检

```bash
python scripts/doc-links.py docs
python scripts/parity-pipes.py
python scripts/parity-rows.py
```

三个都必须 OK。`parity-rows.py` 的合计必须是 1226（行数不变），只是三个数之间的分配变了。

### 15.5 交付报告

`docs/booksource/BATCH-REPORT.md`（新目录），结构：

1. 12 批逐批的提交号与改了什么
2. P0 的三条验收数据（照 `tmp/booksource-p0-report.md` 抄）
3. 实际跑通多少条书源（P2 的 5 源表 + P3 的多源搜索结果）
4. KI-BS1–BS6 六条
5. **「未验证」清单**（模拟器跑不出的、需要真机的、跳过的）

## 十六、禁止清单

1. **不许为了「看起来完成了」而伪造搜索成功**。搜不出就是搜不出，弹真实错误。
2. **不许把 `sourceJson` 改成引擎格式**。备份必须保持 Legado 原格式，否则用户备份在真 Legado 里读不进去。
3. **不许跨批合并提交**。一批一提交，批与批之间的 diff 必须能单独看懂。
4. **不许删掉现有的 `onUnavailableAction` 弹窗**。P1–P2 通了之后一处一处换成真实实现，**不许一次性删光**。
5. **不许在 `analyze` / `parse` 层做业务判断**（比如「这个源是 VIP 就跳过」）。引擎只做规则求值，业务在调度器。
6. **不许改 `docs/parity/` 七表的行数与表格结构**。只改状态列与备注列。
7. **不许碰 `entry/build/` 的产物**。那是共享目录，别的会话可能正在用。
8. **不许把探针页提交进仓库**。P1/P2 的探针验完就删。
9. **不许在没跑 P0 的情况下开工 P1**。P0 的 50% 通过线是硬门。

## 十七、每批的标准收尾动作

1. 构建：`bash scripts/build-hap.sh`，必须 `BUILD SUCCESSFUL`。
2. 装包：`hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap`（**cwd 必须是仓库根，传相对路径** —— 传绝对路径会被拼成 `path:N:\...` 报 `Error opening file`）。
3. 上机：按该批的验收清单逐条验，每条截图。
4. 体检：三件套。
5. 提交：`git add` 显式路径 → `git commit`（`git -c http.proxy=http://127.0.0.1:7897 -c https.proxy=http://127.0.0.1:7897 push origin main` 推送需要 `danger-full-access`，github:443 直连不通）。
6. **推送后必现三行 pack-objects/geometric-repack 报错但提交已落盘（exit 0）**，别被吓到。

## 十八、完成态

12 批全做完时，下面每一条都成立：

1. 管理页显示 904 条书源，能搜、能筛、能排序、能拖、能批量改、能开关。
2. 编辑页六个 tab 68 个字段能读能写，新建的源能搜出结果。
3. 搜索页多源并发，同一本书跨源合并，边搜边出，能取消。
4. 搜索结果加入书架后，打开能读正文。
5. 发现页能按源、按分类翻页。
6. 换源能保留阅读进度，失败时原书不变。
7. 导入导出走标准 Legado 格式，三路导入都通。
8. 有 `loginUrl` 的源能弹登录表单并保存凭据。
9. 调试页能看过程日志。
10. KI-BS1–BS6 六条如实登记。
11. 七表合计仍是 1226，三件套全 OK。
12. 交付报告里有一份诚实的「未验证清单」。

## 十九、如果中途卡住

| 卡在哪 | 怎么办 |
| --- | --- |
| P0 通过率 < 50% | 停下来，把 `booksource-p0-report.md` 交回。不要自行改计划 |
| P1 编不过（模块依赖） | 先 `ohpm install --all`；还不行把完整错误贴回来。**不要**试图把引擎源码直接拷进 `entry/` |
| P2 某个源跑不通 | 换下一个源。5 个里有 3 个全过即算完成，跑不通的如实记录 |
| P3 搜索结果为空 | 先用 P2 的探针页单独验那个源。**不要**给搜索加兜底假数据 |
| P4 列表卡顿 | 904 条要用 `LazyForEach`（本仓已有先例：`pages/CatalogPage.ets:650`、`pages/BookshelfPage.ets:2281`），不要用 `ForEach` |
| P9 ArkWeb 起不来 | 先确认 `Web` 组件在模拟器上能加载任意网页。引擎的 `attach()` 需要真控制器 |
| 任何一批做不完 | **不要**写「已完成」。写「做到哪、卡在哪、试过什么」 |
