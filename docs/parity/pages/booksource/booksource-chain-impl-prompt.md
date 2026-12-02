# 书源链路：目录落库 + 正文续页替换 + 阅读页菜单接线的实现说明书

> 读者：执行方（写代码的会话）。这份说明书只描述要改什么、为什么改、改完怎么证明改对了。
> 基准：本地 `main` HEAD `0ee4c20`（0.2.0 发布后），工作区干净。

---

## 一、性质

这份说明书只做下面 7 件事，一件不多：

1. `BookRepository` 的章节表批量写入（现在是一章一条 `executeSql`）
2. `BookRepository.loadChapters` 在线书先读库、未命中才联网，并把结果落库、在途去重
3. `BookRepository.touchTocMeta` 回写章节数（本地字段 `chapterCount`）/ `lastCheckTime` / `latestChapterTitle`
4. `CatalogPage` 的当前章下标缓存、后台目录刷新、`chapterRows.length` 替换 `getAllChapters().length`
5. `WebBookService.getContent` 的 `nextContentUrl` 续页抓取与 `replaceRegex` 全文替换
6. 阅读页四个菜单项的真实行为（离线缓存 / 刷新 / 换源 / 刷新当前章节）与日志弹层复用
7. `Index.ets` 给阅读页补两个回调（刷新目录、刷新后续章节）

**不做什么，逐条列清：**

- **不合并 PR #1**（`refs/heads/pr-review-1` = `0f55924`）。那个分支只能当结构参考，`git show` / `git diff` 读可以，`merge` / `cherry-pick` / `checkout` 过来一律不许。
- **不新增** `entry/src/main/ets/bookSource/HtmlFormatter.ets`。main 已有 `entry/src/main/ets/lib/HtmlFormatter.ets`（17,270 B，`formatKeepImg` 在 `:252`），PR 那版是只认一条 `data-src` 分支的劣质重复。
- **不重写** `WebBookService.purifyContent`。它已是完整四步（`<usehtml>` 占位 / `formatKeepImg` / `decodeEntities` / 还原占位），PR 版反而缺第一步。
- **不给 `AppLog` 加文件落盘，不给 `EntryAbility` 挂 attach**。上游 AppLog 不落盘（Android 靠 Logcat），加了就是「上游没有的本地也有」。
- **不自造日志面板**。main 已有 `entry/src/main/ets/components/AppLogSheet.ets:35`，阅读页必须复用它，不许再写一个 `readerLogSheet`。
- **不用 `store.batchInsert`**。见 4.3.3 的原因，它会静默丢整本目录。
- **不给 `nextContentUrl` 加页数上限**。上游没有上限，PR 版硬编码 `guard < 20` 是错的。
- **不在 `replaceRegex` 里省掉全角缩进**。上游最后一步是每行加两个全角空格。

**判断纪律：**

- 每批开工前，先把该批引用的上游文件与本地文件用 `sed -n` 重读一遍，**不要凭这份说明书的行号直接改**——行号会漂。
- 说明书与上游源码冲突时，以上游源码为准；与 `docs/PROJECT.md` 的「对标基础包 core」冲突时，以 PROJECT 为准。
- 做不到的（平台无能力 / 上游本来不这么做 / 当前形态不成立）写「做不到」并附证据：SDK 声明文件:行号，或上游文件:行号，或可复跑命令。**「更简单 / 更快 / 省额度」不是理由。**

---

## 二、起点

### 2.1 仓库与基线

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
git status --short          # 必须为空
git log -1 --format='%h %s' # 应为 0ee4c20
git branch --list 'pr-review-1'  # 只读参考用，不许 checkout
```

上游源码在 `N:/HarmonyProjects/legado-with-MD3`（包名 `io.legado.app`），只读。

### 2.2 构建（每批必须跑，不跑构建不得交付）

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos
rm -rf entry/build/default/intermediates/loader_out entry/build/default/intermediates/loader entry/build/default/cache
export JAVA_HOME='D:/Program Files/Huawei/DevEco Studio/jbr'
export DEVECO_SDK_HOME='D:/Program Files/Huawei/DevEco Studio/sdk'
export PATH='/d/Program Files/Huawei/DevEco Studio/jbr/bin:'$PATH
node C:/Users/Frigirea/.hvigor/project_caches/da7c084840e4acb2f61fb2b9c64a471a/workspace/node_modules/@ohos/hvigor/bin/hvigor.js --no-daemon --mode module -p product=default -p module=entry@default assembleHap
```

三条硬性：

1. 构建必须 `danger-full-access`（不加报 `spawn EPERM`）。
2. `PATH` 必须用 POSIX 风格 `/d/Program Files/...`；写成 `D:/Program Files/...` 会 `spawn java ENOENT`。
3. 不删 `loader_out` / `loader` / `cache` 三目录，构建会报 UP-TO-DATE 但产物是旧的。

### 2.3 提交

仓库有多个会话共用同一个 index。提交前先看 `git status --short` 的第一列：

- 出现别人的 `M ` / `A ` / `?? `（本次没动过的文件）→ 用 pathspec 提交：

```bash
git add <本次文件1> <本次文件2>
git commit -F /n/HarmonyProjects/tmp/_msg.txt -- <本次文件1> <本次文件2>
```

提交信息格式：`type(scope): 中文描述`，例如 `feat(booksource): 章节批量写入与在线目录先库后网`。

### 2.4 体检（提交前）

```bash
python scripts/md-check.py <本次改动的 md>     # 只有改了 md 才要
python scripts/parity-pipes.py                  # 表格列数
python scripts/debug-leftover-check.py --staged # 探针残留
```

---

## 三、你要交什么

五个批次，每批一个独立提交，每批改完跑一次 `assembleHap`：

| 批次 | 主题 | 主要文件 | 提交信息建议 |
| --- | --- | --- | --- |
| 批 1 | 章节批量写入 + 在线目录先库后网 + touchTocMeta | `entry/src/main/ets/data/BookRepository.ets` | `feat(data): 章节批量写入与在线目录先库后网` |
| 批 2 | 目录页下标缓存与后台刷新 | `entry/src/main/ets/pages/CatalogPage.ets` | `perf(catalog): 当前章下标缓存与后台目录刷新` |
| 批 3 | 正文续页与 replaceRegex | `entry/src/main/ets/bookSource/WebBookService.ets` | `feat(booksource): 正文续页抓取与 replaceRegex 全文替换` |
| 批 4 | 阅读页菜单接线 | `entry/src/main/ets/data/ReaderSettingsRepository.ets`、`entry/src/main/ets/pages/ReaderPage.ets`、`entry/src/main/ets/pages/Index.ets` | `feat(reader): 阅读菜单四项接通真实行为` |
| 批 5 | 文档回写（可选） | `docs/` 相关 | `docs: 书源链路三项能力状态更新` |

每批的交付物是：**代码 + 构建通过 + 该批「验收判据」里的断言输出**。三者缺一不算完成。

批与批之间不要合并提交。批 3 改的是 `WebBookService`，与批 1/2 无耦合；批 4 依赖批 1 的 `touchTocMeta`（刷新目录要用），因此顺序不能换：**批 1 → 批 4**，批 2/3 可以插在中间。

---

## 四、批 1：章节批量写入 + 在线目录先库后网 + touchTocMeta

### 4.1 目标

三个问题，一次解决：

1. **写一章一条 SQL**：`saveChapters` 现在 992 章要跑 992 条 `executeSql`，在事务里串行等 992 次跨线程往返。
2. **在线目录不落库**：`loadChapters` 的在线分支抓到目录直接塞内存缓存就返回，杀进程重进又要联网；上游 `WebBook.chapterListJobs` 是有则用、没有才抓。
3. **目录元信息不更新**：章节数 / `lastCheckTime` / `latestChapterTitle` 三个字段没人写（上游叫 `totalChapterNum`，本地字段是 `chapterCount`），导致「10 分钟内不重复查目录」的门永远不生效。

### 4.2 当前代码（改前必须重读，行号会漂）

`entry/src/main/ets/data/BookRepository.ets:1726`：

```ts
static async saveChapters(context: Context, bookUrl: string, chapters: BookChapter[]): Promise<void> {
  if (bookUrl.length === 0) { return; }
  const store = await RdbStore.getStore(context);
  await RdbSchema.ensure(store);
  await store.beginTransaction();
  try {
    await store.executeSql(BookRepository.deleteChaptersByBookUrl, [bookUrl]);
    for (let index = 0; index < chapters.length; index++) {
      await store.executeSql(BookRepository.insertChapterSql,
        BookRepository.toChapterArgs(bookUrl, chapters[index]));
    }
    await store.commit();
  } catch (error) {
    await store.rollBack();
    if (error instanceof Error) {
      throw new Error(`章节数据保存失败：${error.message}`);
    }
    throw new Error('章节数据保存失败');
  }
  BookRepository.chapterCache.set(bookUrl, chapters);
}
```

`entry/src/main/ets/data/BookRepository.ets:2006`：

```ts
static async loadChapters(context: Context, book: Book): Promise<BookChapter[]> {
  const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
  if (bookUrl.length === 0) { return []; }
  BookRepository.lastTocError = '';
  if (BookRepository.isOnlineBook(book)) {
    const provider = BookRepository.onlineProvider;
    if (provider === undefined) { return []; }
    try {
      const remote = await provider.getChapterList(book);
      BookRepository.chapterCache.set(bookUrl, remote);
      return remote;
    } catch (error) {
      const message = error instanceof Error ? error.message : `${error}`;
      BookRepository.lastTocError = message;
      AppLog.put(`[BookRepository] 在线目录加载失败: ${error}`);
      return [];
    }
  }
  const chapters = await BookRepository.getChapterList(context, bookUrl);
  BookRepository.chapterCache.set(bookUrl, chapters);
  return chapters;
}
```

### 4.3 改法

#### 4.3.1 新增在途去重表

在 `chapterCache` 字段旁（`grep -n 'chapterCache' entry/src/main/ets/data/BookRepository.ets` 定位）加：

```ts
/** 正在抓的在线目录任务，按 bookUrl 去重；对应上游 WebBook.chapterListJobs。 */
private static chapterLoads: Map<string, Promise<BookChapter[]>> = new Map<string, Promise<BookChapter[]>>();
```

#### 4.3.2 拆 `loadChapters`

公开入口只做分派与去重，在线实现单独一个方法：

```ts
static async loadChapters(context: Context, book: Book): Promise<BookChapter[]> {
  const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
  if (bookUrl.length === 0) { return []; }
  BookRepository.lastTocError = '';
  if (!BookRepository.isOnlineBook(book)) {
    const chapters = await BookRepository.getChapterList(context, bookUrl);
    BookRepository.chapterCache.set(bookUrl, chapters);
    return chapters;
  }
  const pending = BookRepository.chapterLoads.get(bookUrl);
  if (pending !== undefined) { return pending; }
  const job = BookRepository.loadOnlineChapters(context, book, bookUrl);
  BookRepository.chapterLoads.set(bookUrl, job);
  try {
    return await job;
  } finally {
    BookRepository.chapterLoads.delete(bookUrl);
  }
}

private static async loadOnlineChapters(context: Context, book: Book, bookUrl: string): Promise<BookChapter[]> {
  const provider = BookRepository.onlineProvider;
  if (provider === undefined) { return []; }
  try {
    // ① 先读库：杀进程重进不联网，对应上游先查 BookChapter 表。
    const stored = await BookRepository.getChapterList(context, bookUrl);
    if (stored.length > 0) {
      BookRepository.chapterCache.set(bookUrl, stored);
      return stored;
    }
    // ② 库里没有才联网。
    const remote = await provider.getChapterList(book);
    if (remote.length > 0) {
      await BookRepository.saveChapters(context, bookUrl, remote);
      await BookRepository.touchTocMeta(context, book, remote);
    }
    BookRepository.chapterCache.set(bookUrl, remote);
    return remote;
  } catch (error) {
    const message = error instanceof Error ? error.message : `${error}`;
    BookRepository.lastTocError = message;
    AppLog.put(`[BookRepository] 在线目录加载失败: ${error}`);
    return [];
  }
}
```

**四个不许动的地方：**

1. `lastTocError = ''` 的清理要留在**公开入口**（每次 `loadChapters` 都清），不能挪进在线分支，否则本地书失败信息会残留到下一本。
2. `getChapterList(context, bookUrl)` 是读库方法，签名与返回类型不要改；如果它内部有缓存旁路，先读源码确认。
3. 在途表是 `Map<string, Promise<...>>`，不是 `Map<string, BookChapter[]>`——它要缓存**Promise**才能让并发的第二个调用等待同一个请求。
4. `finally` 里必须 `delete`，否则一次失败后该书永远返回同一个已拒的 Promise。

#### 4.3.3 `saveChapters` 改批量 INSERT

**为什么不能用 `store.batchInsert`**：它按 `ValuesBucket` 拼 SQL 且不给列名加反引号，`index` 是 SQLite 关键字，语句准备直接失败；hilog 只打 `BatchInsert:statement is nullptr, table:chapters`，**不抛异常**，整本目录静默丢行。所以只能自己拼多值 `INSERT`。

列数不要写死。从 `insertChapterSql` 里数占位符：

```ts
/** 从单行 INSERT 语句里取列数与前缀，避免把 18 这个数字写死在代码里。 */
private static insertChaptersBatchSql(count: number): string {
  const sql = BookRepository.insertChapterSql;
  const valuesAt = sql.indexOf('VALUES');
  const prefix = sql.slice(0, valuesAt + 'VALUES'.length);
  const placeholderCount = (sql.slice(valuesAt).match(/\?/g) ?? []).length;
  const oneRow = ` (${new Array(placeholderCount).fill('?').join(', ')})`;
  let values = '';
  for (let index = 0; index < count; index++) {
    values += index === 0 ? oneRow : `,${oneRow}`;
  }
  return `${prefix}${values}`;
}
```

`saveChapters` 的循环换成 50 行一批：

```ts
const BATCH_SIZE: number = 50;  // 50 × 18 = 900 个绑定值 < SQLite 的 999 上限
for (let start = 0; start < chapters.length; start += BATCH_SIZE) {
  const slice = chapters.slice(start, start + BATCH_SIZE);
  const args: Array<relationalStore.ValueType> = [];
  for (let index = 0; index < slice.length; index++) {
    const row = BookRepository.toChapterArgs(bookUrl, slice[index]);
    for (let column = 0; column < row.length; column++) { args.push(row[column]); }
  }
  await store.executeSql(BookRepository.insertChaptersBatchSql(slice.length), args);
}
```

**注意三件事：**

1. `BATCH_SIZE × 列数` 必须 < 999（SQLite 默认 `SQLITE_MAX_VARIABLE_NUMBER`）。50 是安全值，不许调到 100。
2. `toChapterArgs` 的返回类型如果是 `Array<relationalStore.ValueType>`，直接 `args.push(...row)`；如果不是，逐个 push 并做类型转换。**先读它的签名**。
3. `chapters.length === 0` 时要跳过整个循环（`delete` 仍要执行——整本重建语义是「先清空」）。

#### 4.3.4 新增 `touchTocMeta`

```ts
/** 回写目录元信息。上游 BookChapterList.kt:166-172 更新章节数 / lastCheckTime / latestChapterTitle。本地字段名不同，见下。 */
static async touchTocMeta(context: Context, book: Book, chapters: BookChapter[]): Promise<void> {
  if (chapters.length === 0) { return; }
  const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
  if (bookUrl.length === 0) { return; }
  const latestTitle = chapters[chapters.length - 1].title ?? '';
  const store = await RdbStore.getStore(context);
  await RdbSchema.ensure(store);
  await store.executeSql(
    'UPDATE books SET chapterCount = ?, lastCheckTime = ?, latestChapterTitle = ? WHERE bookUrl = ?',
    [String(chapters.length), Date.now(), latestTitle, bookUrl]);
}
```

**本地字段名与上游不同，别照上游抄：** 上游 `totalChapterNum` 是 Int，本地 `Book.chapterCount` 是 **string**（`entry/src/main/ets/model/Book.ets:37`），所以绑定值要 `String(chapters.length)`；`lastCheckTime` 是 number（`:115`）、`latestChapterTitle` 是 string（`:103`）。表名与列名以 `entry/src/main/ets/data/RdbSchema.ets` 建表语句为唯一权威，改前先 `grep -n 'chapterCount\|lastCheckTime\|latestChapterTitle' entry/src/main/ets/data/RdbSchema.ets` 核一遍。

**不要复用 `TocRefreshUseCase.execute` 来做这件事**：它内部已经回写同样三个字段（`entry/src/main/ets/data/TocRefreshUseCase.ets:88-91`），但还会跑 preUpdateJs、upError 位、标签分组规则与「删章再写章」整套刷新流程——把它塞进普通目录加载会把一次读取变成一次完整刷新。

### 4.4 上游依据

| 本地改动 | 上游文件:行号 | 上游做法 |
| --- | --- | --- |
| `loadChapters` 先库后网 | `app/src/main/java/io/legado/app/model/webBook/WebBook.kt` 的 `chapterListJobs` | 同名书只跑一个任务；先查库，没有才 `getChapterListAwait` |
| `touchTocMeta` | `app/src/main/java/io/legado/app/data/entities/BookChapterList.kt:166-172` | 更新三个字段 |
| 10 分钟门 | `app/src/main/java/io/legado/app/ui/book/read/ReadBook.kt:1103` | `lastCheckTime` 距今 < 10 分钟则跳过 |
| 章节整本重建 | `app/src/main/java/io/legado/app/data/dao/BookChapterDao.kt` 的 `delByBook` + `insert` | 先删后插，不做行级 diff |

### 4.5 验收判据

三条都要给输出：

1. **静态**：

```bash
grep -n 'for (let index = 0; index < chapters.length' entry/src/main/ets/data/BookRepository.ets   # 应为 0 命中
grep -n 'insertChaptersBatchSql\|touchTocMeta\|chapterLoads' entry/src/main/ets/data/BookRepository.ets  # 三个新符号都在
```

2. **构建**：`assembleHap` 成功，贴出退出码与产物路径。

3. **数据**（二选一，优先 ohosTest）：

- 在 `entry/src/ohosTest/ets/test/` 加一个用例：造 120 章调 `saveChapters`，再用 `store.querySql('SELECT COUNT(*) FROM chapters WHERE bookUrl = ?', [bookUrl])` 断言 120；再调一次 `loadChapters`（在线书，provider 用假实现计数），断言第二次不再调 `getChapterList`。
- 或在 `saveChapters` 临时加一行 `AppLog.put(\`章节写入：${chapters.length} 行 / ${Math.ceil(chapters.length / BATCH_SIZE)} 批\`)`，跑一本 992 章的书，从 hilog 里读到「992 行 / 20 批」，然后删掉这行并跑 `python scripts/debug-leftover-check.py --staged`。

### 4.6 禁止事项

- 不许用 `store.batchInsert`（原因见 4.3.3）。
- 不许改 `insertChapterSql` 本身（它是单行版本，别的地方还在用）。
- 不许把 `chapterLoads` 改成 `@State` 或实例字段——它必须是 `static`，跨页面共享。
- 不许在 `loadOnlineChapters` 里吞掉 `saveChapters` 的异常：写库失败要记 `lastTocError`，但正文仍可返回（目录能用比落库重要）。若 `saveChapters` 抛错，用 `try { await saveChapters... } catch (e) { AppLog.put(...) }` 包住，不要让它把整个目录请求变成空数组。

---

## 五、批 2：目录页当前章下标缓存与后台刷新

### 5.1 目标

`CatalogPage` 每次重建列表行都要跑一次 `getAllChapters().indexOf(...)`。`getAllChapters()` 每次 `map` 出一份 992 条的新数组，`indexOf` 再线性扫一遍——一次滚动里被调几百次。同时目录页打开时不会在后台检查更新，用户看到的永远是上次的目录。

### 5.2 当前代码（改前重读）

`entry/src/main/ets/pages/CatalogPage.ets:95`：

```ts
@Prop selectedChapter: string = '';   // 章节标题，不是 BookChapter 对象
```

`entry/src/main/ets/pages/CatalogPage.ets:480` 附近：

```ts
private isCurrentChapter(chapterIndex: number): boolean {
  const selectedIndex = this.book.chapterIndex ?? this.getAllChapters().indexOf(this.selectedChapter);
  return chapterIndex === selectedIndex;
}
```

总共 5 处：`:480` / `:541` / `:660` / `:666` / `:961`，形态相同：`this.book.chapterIndex ?? this.getAllChapters().indexOf(this.selectedChapter)`。用 `grep -n 'indexOf(this.selectedChapter)' entry/src/main/ets/pages/CatalogPage.ets` 一次找全。

`entry/src/main/ets/pages/CatalogPage.ets:228`：

```ts
@State chapterRows: BookChapter[] = [];
```

### 5.3 改法

#### 5.3.1 缓存下标

```ts
@State private resolvedChapterIndex: number = -1;

@Prop @Watch('onSelectedChapterChanged') selectedChapter: string = '';

private onSelectedChapterChanged(): void {
  this.resolvedChapterIndex = -1;
}

/** 当前阅读章在完整章节数组里的下标；只算一次，后续读缓存。 */
private currentChapterIndex(): number {
  if (this.resolvedChapterIndex < 0) {
    this.resolvedChapterIndex = this.book.chapterIndex ?? this.getAllChapters().indexOf(this.selectedChapter);
  }
  return this.resolvedChapterIndex;
}
```

然后把 5 处 `this.book.chapterIndex ?? this.getAllChapters().indexOf(this.selectedChapter)` 全换成 `this.currentChapterIndex()`。

**三个缓存失效点，缺一个就会显示错章：**

1. `selectedChapter` 变化 → `@Watch` 重置（上面已给）。
2. `book.chapterIndex` 变化（阅读进度推进、跳章）→ `@Watch` 抓不到（`book` 是对象、`chapterIndex` 是字段）。在 `aboutToAppear` 与 `onPageShow` 各重置一次：`this.resolvedChapterIndex = -1;`。
3. `chapterRows` 被替换（后台刷新、重新加载）→ 替换后立即 `this.resolvedChapterIndex = -1;`。

#### 5.3.2 后台刷新目录

```ts
/** 打开目录页时后台检查更新；10 分钟门在 TocRefreshUseCase.needsCheck 里。 */
private async refreshTocInBackground(): Promise<void> {
  if (!TocRefreshUseCase.needsCheck(this.book)) { return; }
  try {
    const bookUrl = BookRepository.bookUrlOf(this.book);
    const outcome = await TocRefreshUseCase.execute(this.getContext(), bookUrl);
    if (outcome.chapters.length === 0) { return; }
    if (outcome.chapters.length !== this.chapterRows.length) {
      this.chapterRows = outcome.chapters;
      this.resolvedChapterIndex = -1;
      this.rebuildChapterView();
    }
  } catch (error) {
    AppLog.put(`[CatalogPage] 后台刷新目录失败：${error instanceof Error ? error.message : String(error)}`);
  }
}
```

在 `aboutToAppear` 末尾 `void this.refreshTocInBackground();`。

**注意：**

- `TocRefreshUseCase.execute` 自己走独立刷新路径（`provider.getChapterList`），**不调 `loadChapters`**，所以批 1 的「先库后网」不会让手动刷新失效。这一点改之前先读 `entry/src/main/ets/data/TocRefreshUseCase.ets:49` 确认。
- 只在**章数变化**时替换列表。章数相同但标题变了（书源改章节名）不刷新——与上游 `upToc` 的行为一致，不要自作主张比对全部标题。
- `getContext()` 的写法照抄本文件已有的取 Context 方式，不要新引入 `getContext(this) as common.UIAbilityContext` 之外的花样。

#### 5.3.3 `getAllChapters().length` 换 `chapterRows.length`

`grep -n 'getAllChapters().length' entry/src/main/ets/pages/CatalogPage.ets` 共 3 处（`:767` / `:1318` / `:1874`），全部换成 `this.chapterRows.length`。

依据：`chapterRows`（`:228 @State`）是完整章节数组；`getAllChapters()`（`:358-364`）每次都 `forEach` 一遍 `chapterRows` 拼出**标题数组 `string[]`**（不是 `BookChapter[]`），过滤只发生在 `rebuildChapterView()` 生成的 `chapterView`，两者长度恒等。改前在 `rebuildChapterView()` 里确认一次这个前提。

### 5.4 上游依据

| 本地改动 | 上游文件:行号 | 上游做法 |
| --- | --- | --- |
| 后台刷新目录 | `app/src/main/java/io/legado/app/ui/book/read/ReadBook.kt:1098-1130` | `upToc()`：10 分钟门 + 后台查 + 章数变化才换列表 |
| 当前章高亮 | `app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt:899-903` | 三档背景，当前章用 `secondaryContainer` |
| 章节列表 | `app/src/main/java/io/legado/app/ui/book/read/sheet/ReaderBookSheet.kt` 的 `LazyColumn` | `items(chapters)`，当前章下标由外部传入，不在 item 内重复计算 |

### 5.5 验收判据

1. `grep -n 'getAllChapters().indexOf' entry/src/main/ets/pages/CatalogPage.ets` → 0 命中；`grep -n 'getAllChapters().length'` → 0 命中。
2. `grep -n 'currentChapterIndex\|resolvedChapterIndex\|refreshTocInBackground' entry/src/main/ets/pages/CatalogPage.ets` → 三个符号都在，`currentChapterIndex()` 被调用 5 次以上。
3. `assembleHap` 通过。
4. 上机（可选，但不许盲点）：打开一本 992 章的书 → 目录页 → 滚到中部 → 当前章行背景高亮仍在正确位置；等 10 分钟后重进目录页，hilog 应出现一次目录请求（`TocRefreshUseCase` 的日志），章数不变时列表不闪。

### 5.6 禁止事项

- 不许把 `resolvedChapterIndex` 做成普通成员变量（`private resolvedChapterIndex: number = -1;` 不加 `@State`）——它变了不会触发重绘，虽然这里只用于计算，但 `@State` 更安全；**如果你确认它只被方法内读取、不参与 UI 分支，可以不加 `@State`，但要在提交信息里说明**。
- 不许在 `isCurrentChapter` 里再调 `getAllChapters()` 做任何事。
- 不许把后台刷新改成前台 `await`——目录页打开不能被网络请求卡住。

---

## 六、批 3：正文续页替换 + replaceRegex

### 6.1 目标

`WebBookService.getContent` 现在只抓当前页，`contentRule.nextContentUrl`（续页规则）与 `contentRule.replaceRegex`（全文替换规则）**全仓无执行点**。结果是：分页书源只能读到第一页；带 `replaceRegex` 的书源广告/水印清不掉。

先说清一件事：`getContent:301` 的注释「replaceRegex 由 AnalyzeRule.getStringList 内的 ## 处理器承担」是**错的**。`##` 是取内容时的就地替换（`规则##替换`），`replaceRegex` 是对整段正文做正则替换，两者不是一回事。这条注释要一起改掉。

### 6.2 当前代码（改前重读）

`entry/src/main/ets/bookSource/WebBookService.ets:301`：

```ts
/**
 * 第四步：正文。取章节页 → getStringList(content) → 拼接 → 内置净化。
 * replaceRegex 由 AnalyzeRule.getStringList 内的 ## 处理器承担，无需再做一遍。
 * 任务书 6.4 坑 3：ruleContent.webJs / subContent 引擎没有，有这些字段的源返回部分结果。
 */
static async getContent(source: BookSource, chapterUrl: string): Promise<string> {
  const cr = source.contentRule;
  if (!cr.content) throw new Error('源缺少 ruleContent.content');
  const fetched = await WebBookService.fetch(source, chapterUrl, '', 1);
  const resp = fetched.resp;
  const base = fetched.base;
  const rule = WebBookService.newRule(resp.body, base, '', 1);
  const parts = rule.getStringList(cr.content);
  return WebBookService.purifyContent(parts.join('\n').trim(), base);
}
```

### 6.3 改法

#### 6.3.1 先补 `nextChapterUrl` 的传递链

上游 `BookContent.kt` 能拿到 `mNextChapterUrl`（书的下一章地址），用来**防止把下一章正文并进本章**。本地 `Book` 实体**没有** `nextChapterUrl` 字段（全仓 0 命中），所以要在调用链上把下一章 URL 传进来。走这条链：

1. `entry/src/main/ets/data/OnlineBookProvider.ets:36` 的接口加可选参：

```ts
getContent(book: Book, chapter: BookChapter, allowCache?: boolean, nextChapterUrl?: string): Promise<string>;
```

2. `entry/src/main/ets/data/BookRepository.ets:2485` 处，`rows` 已经是完整章节数组、`selectedIndex` 已算出，直接算下一章：

```ts
const nextChapterUrl = selectedIndex + 1 < rows.length ? (rows[selectedIndex + 1].url ?? '') : '';
const raw = await provider.getContent(book, chapter, undefined, nextChapterUrl);
```

3. `entry/src/main/ets/bookSource/OnlineBookService.ets:269` 的实现转发：

```ts
async getContent(book: Book, chapter: BookChapter, allowCache: boolean = true, nextChapterUrl: string = ''): Promise<string> {
  ...
}
```

4. `entry/src/main/ets/bookSource/WebBookService.ets` 的 `getContent` 加第三参：`nextChapterUrl: string = ''`。

**为什么不在 `WebBookService` 里自己查**：它没有 `Context`、没有 `Book`，去查库会把纯取正文的函数变成有状态函数。从 `BookRepository` 往下传是唯一干净的位置。

#### 6.3.2 `replaceRegex`

`contentRule.replaceRegex` 是**对整段正文做一次规则替换**。本地没有现成的「对给定文本执行规则」入口时，用正文当 body 新建规则实例：

```ts
/** 上游 BookContent.kt 的 replaceRegex 处理：对整段正文执行一次规则替换。 */
private static applyReplaceRegex(cr: ContentRule, text: string, base: string): string {
  const pattern = cr.replaceRegex ?? '';
  if (pattern.length === 0 || text.length === 0) { return text; }
  const rule = WebBookService.newRule(text, base, '', 1);
  const replaced = rule.getString(pattern);
  return replaced.length > 0 ? replaced : text;
}
```

**三个必须核的点：**

1. `cr.replaceRegex` 的类型与字段名：`grep -n 'replaceRegex' entry/src/main/ets/model/BookSource.ets`。如果是 `string | undefined`，`?? ''` 就对；如果是 `string`，去掉 `?? ''`。
2. `rule.getString(pattern)` 的签名：先读 `WebBookService.newRule` 返回的 `AnalyzeRule` 类（`grep -rn 'AnalyzeRule' entry/src/main/ets/bookSource/WebBookService.ets` 看它从哪 import），确认 `getString` 是单参还是双参、返回 `string` 还是 `string[]`。**不许凭这份说明书的写法硬套。**
3. 顺序：上游是「按行 trim → replaceRegex → 每行加全角缩进」。本地的 `purifyContent` 末尾有一次 `text.trim()`，而 JS 的 `trim()` 会吃掉全角空格（`\u3000` 属 Unicode 空白）——**所以全角缩进必须放在 `purifyContent` 之后**，否则第一行的两个全角空格会被 `trim` 去掉。改之前先 `sed -n '200,300p'` 读上游 `BookContent.kt` 确认顺序。

#### 6.3.3 `nextContentUrl` 续页

```ts
/**
 * 续页抓取。上游 BookContent.kt：nextUrlList 从 [redirectUrl] 起，逐个抓、解析，直到规则给不出新地址；
 * 若下一地址等于书的下一章地址则 break（防止把下一章并进本章）；size > 1 时并发，size == 1 时串行。
 * 上游没有页数上限，这里也不设。
 */
private static async followNextPages(
  source: BookSource, firstText: string, nextUrl: string, base: string, nextChapterUrl: string): Promise<string> {
  const parts: string[] = [firstText];
  const visited: string[] = [];
  let url: string = nextUrl;
  while (url.length > 0) {
    const absolute = BookImageService.absoluteUrl(base, url);
    if (nextChapterUrl.length > 0 && absolute === BookImageService.absoluteUrl(base, nextChapterUrl)) { break; }
    if (visited.indexOf(absolute) >= 0) { break; }
    visited.push(absolute);
    try {
      const page = await WebBookService.fetch(source, absolute, '', 1);
      const rule = WebBookService.newRule(page.resp.body, page.base, '', 1);
      const cr = source.contentRule;
      parts.push(rule.getStringList(cr.content).join('\n').trim());
      url = cr.nextContentUrl ? rule.getString(cr.nextContentUrl).trim() : '';
      base = page.base;
    } catch (error) {
      AppLog.put(`[WebBookService] 续页抓取失败 ${url}：${error instanceof Error ? error.message : String(error)}`);
      break;
    }
  }
  return parts.join('\n');
}
```

**注意：**

- URL 绝对化用 `BookImageService.absoluteUrl(baseUrl, relativePath)`（`entry/src/main/ets/bookSource/BookImageService.ets:59`），**没有 `BookUrlResolver` 这个类**，不要去找。
- `cr.nextContentUrl` 为空时整个 `followNextPages` 不调用。
- 续页失败**不抛错**：已抓到的部分要返回，否则整章变空白。
- `visited` 去重是防规则自指（同一 URL 反复给），上游靠 `nextUrlList.contains` 做，等价。
- **不设页数上限**。如果担心死循环，靠 `visited` 与「URL 不再变化」两条，不要加 `count < 20`。

### 6.4 上游依据

| 本地改动 | 上游文件:行号 | 上游做法 |
| --- | --- | --- |
| 续页 | `app/src/main/java/io/legado/app/model/webBook/BookContent.kt` 的 `getContent` / `analyzeContent` | `nextUrlList`；`size == 1` 串行 `while`；`size > 1` `mapAsync(threadCount.coerceIn(1, maxNextPageConcurrency))`；无上限 |
| 排除下一章 | 同上 | `getAbsoluteURL(redirectUrl, nextUrl) == getAbsoluteURL(redirectUrl, mNextChapterUrl)` 则 break |
| replaceRegex | 同上 | `analyzeRule.getString(replaceRegex, contentStr)` |
| 每行缩进 | 同上 | `split(LFRegex).joinToString(LF) { "　　$it" }` |

### 6.5 验收判据

1. 静态：`grep -n 'replaceRegex' entry/src/main/ets/bookSource/WebBookService.ets` → 至少有 `applyReplaceRegex` 与调用点；`grep -n 'followNextPages'` → 定义 + 调用。
2. 构建通过。
3. **行为**（必须给证据，不能只贴代码）：

- 找一本**分页书源**（`contentRule.nextContentUrl` 非空）。用 `BookSourceDebugCoordinator` 的调试页或 ohosTest，对同一章调 `getContent`，断言返回正文长度 > 单页正文长度，且**不包含下一章标题**。
- 找一本**带 `replaceRegex` 的书源**，断言正文里规则要删的串为 0 命中。
- 若手上没有这两类书源，**写「未验」并说明缺什么**，不许用「代码看起来对」当验收。

### 6.6 禁止事项

- 不许给 `nextContentUrl` 设页数上限。
- 不许把续页失败变成整章失败。
- 不许在 `purifyContent` 里做 `replaceRegex`（净化与规则替换是两层，混在一起以后没法单测）。
- 不许改 `purifyContent` 的四步顺序。

---

## 七、批 4：阅读页菜单接线

### 7.1 目标

菜单里有四个动作是「格子能点、点了要么静默要么弹未迁移」，实际能力其实都在，只是没接：

| 动作 | 现状 | 已有能力 |
| --- | --- | --- |
| 离线缓存 `download` | `migrated: false`，无分支 | `ChapterDownloadQueue.enqueue(book, chapters)` |
| 刷新 `refresh` | `migrated: false`，无分支 | `TocRefreshUseCase.execute` |
| 换源 `change_source` | `migrated: false`，但长按二级菜单已接 `onOpenChangeSource` | 已有 |
| 刷新当前章节 `refresh_current` | `migrated: false`，但长按 `refresh_dur` 已接 `onRefreshCurrentChapter` | 已有 |
| 日志 `log` | `migrated: false`，落到 else 打开 `moreActionShell` 空壳 | `components/AppLogSheet.ets:35` |

**「刷新后续」（`refresh_after`）不在本批。** 上游语义是从当前章往后重新解析，本地没有局部刷新能力；硬做会整本重抓并丢阅读位置。保留 `onRefreshAfterChapter` 的 `showUnavailableAction` 提示，不许伪造成功。

### 7.2 当前代码（改前重读）

`entry/src/main/ets/data/ReaderSettingsRepository.ets:668`：

```ts
export const READER_ACTION_OPTIONS: ReaderActionOption[] = [
  { id: 'download', label: '离线缓存', scopeLabel: '仅网络书', migrated: false },
  { id: 'refresh', label: '刷新', scopeLabel: '仅网络书', migrated: false },
  { id: 'change_source', label: '换源', scopeLabel: '仅网络书', migrated: false },
  // ...
  { id: 'refresh_current', label: '刷新当前章节', scopeLabel: '', migrated: false },
  // ...
];
```

`entry/src/main/ets/pages/ReaderPage.ets:6182` 的 `selectMoreAction`：if 链末尾是

```ts
} else {
  const option = this.getMoreAction(action.id);
  this.moreActionShellTitle = option?.label ?? action.label;
  this.moreActionShellVisible = true;
}
```

`log` 定义在 `entry/src/main/ets/pages/ReaderPage.ets:222`（`READER_MORE_ACTIONS`，`migrated: false`）；同表 `:199-201` 的 `change_source` / `refresh` / `download` 也是 `migrated: false`。注意：`migrated` 只控制「未迁移」角标（配置面板 `:6151`、格子 `:12982`），**不控制格子是否出现**；格子是否出现由 `isMoreActionApplicable`（`:6050`）决定，这三项的条件已经是 `!this.book.isLocal`，不用改。

`entry/src/main/ets/pages/Index.ets:15015`：

```ts
onRefreshCurrentChapter: () => { void this.refreshReaderCurrentChapter(); },
onRefreshAfterChapter: () => this.showUnavailableAction('刷新后续尚未迁移：本地只能刷新当前章'),
```

### 7.3 改法

#### 7.3.1 先把 `downloadCurrentBook` 写到 ReaderPage

```ts
/** 离线缓存：把当前书的全部章节入队，已缓存的会自动跳过。 */
private downloadCurrentBook(): void {
  const chapters: BookChapter[] = BookRepository.cachedChapters(this.book);
  if (chapters.length === 0) {
    this.onToast('目录未加载，先打开目录页再试');
    return;
  }
  ChapterDownloadQueue.enqueue(this.book, chapters);
  this.onToast(`已加入离线缓存：${chapters.length} 章`);
}
```

`onToast` 如果 ReaderPage 还没有，加一条回调（与 `onRefreshCurrentChapter` 同区）：

```ts
onToast: (message: string) => void = (_message: string) => {};
```

`Index.ets` 传 `onToast: (message: string) => this.showUnavailableAction(message)`。**先 `grep -n 'onToast' entry/src/main/ets/pages/ReaderPage.ets`**，已有就别重复加。

#### 7.3.2 `selectMoreAction` 加三支

在 `else { ... moreActionShell ... }` 之前插入：

```ts
} else if (action.id === 'download') {
  this.downloadCurrentBook();
} else if (action.id === 'refresh') {
  this.onRefreshToc();
} else if (action.id === 'log') {
  this.appLogVisible = true;
} else {
```

同时把 `READER_MORE_ACTIONS` 里 `log` 的 `migrated` 改 `true`（`:222`）。

#### 7.3.3 日志弹层复用 AppLogSheet

1. `import { AppLogSheet } from '../components/AppLogSheet';`（路径按本文件既有 import 风格）。
2. 加 `@State private appLogVisible: boolean = false;`
3. 在 `build()` 的最外层 `Stack` 末尾（与其它 `if (xxxVisible)` 同级）加：

```ts
if (this.appLogVisible) {
  AppLogSheet({
    show: this.appLogVisible,
    onDismissRequest: () => { this.appLogVisible = false; }
  })
}
```

**不许**照 PR 的 `readerLogSheet` 自造面板；`AppLogSheet` 的 `show` 已带 `@Watch('onShowChanged')`，打开时会自己刷新日志。

#### 7.3.4 刷新目录：新增 `onRefreshToc` 与 Index 实现

`ReaderPage` 加回调：

```ts
onRefreshToc: () => void = () => {};
```

`Index.ets` 新增方法，照 `refreshReaderCurrentChapter`（`:11765`）的结构写，但不删本章缓存、不改当前章：

```ts
/** 重新拉整本目录并落库；用于阅读页「刷新」动作。 */
private async refreshReaderToc(): Promise<void> {
  const book: Book | undefined = this.selectedBook;
  if (book === undefined) { return; }
  if (!BookRepository.isOnlineBook(book)) {
    this.showUnavailableAction('刷新目录只对在线书籍有效');
    return;
  }
  const context = this.getUIContext().getHostContext();
  if (context === undefined) { return; }
  try {
    const outcome: TocRefreshOutcome = await TocRefreshUseCase.execute(context, BookRepository.bookUrlOf(book));
    if (outcome.chapters.length === 0) {
      this.showUnavailableAction('目录为空，未更新');
      return;
    }
    this.showUnavailableAction(`目录已更新：${outcome.chapters.length} 章`);
  } catch (error) {
    this.showUnavailableAction(`刷新目录失败：${error instanceof Error ? error.message : String(error)}`);
  }
}
```

并在 `ReaderPage({...})` 的传参里加：

```ts
onRefreshToc: () => { void this.refreshReaderToc(); },
```

**注意：** `TocRefreshUseCase.execute` 内部第 ⑫⑬ 步已经 `deleteChapters` + `saveChapters` 落库（`entry/src/main/ets/data/TocRefreshUseCase.ets:110-111`），所以 `refreshReaderToc` **不要再调 `saveChapters`**，只读 `outcome.chapters` 更新提示即可。

#### 7.3.5 两处表的 `migrated` 标志

要改两处，缺一处就会留「未迁移」角标：

1. `entry/src/main/ets/data/ReaderSettingsRepository.ets:668` 的 `READER_ACTION_OPTIONS`：`download` / `refresh` / `change_source` / `refresh_current` 四行改 `migrated: true`。
2. `entry/src/main/ets/pages/ReaderPage.ets:191` 的 `READER_MORE_ACTIONS`：`change_source` / `refresh` / `download`（`:199-201`）与 `log`（`:222`）四行改 `migrated: true`。

**顺序要求：先接行为，再改标志。** 标志一改，设置页就允许用户把这个动作拖到菜单；行为没接就改标志 = 骗用户。

### 7.4 上游依据

| 本地改动 | 上游文件:行号 | 上游做法 |
| --- | --- | --- |
| 离线缓存 | `app/src/main/java/io/legado/app/ui/book/read/menu/ReadMenuActionDefs.kt` 的 `Download` | 打开下载面板 / 全部下载 |
| 刷新目录 | `app/src/main/java/io/legado/app/ui/book/read/ReadBook.kt` 的 `upToc` | 10 分钟门 + 后台刷新 |
| 换源 | `app/src/main/java/io/legado/app/ui/book/read/menu/ReadMenuActionDefs.kt` 的 `ChangeSource` | 打开换源页 |
| 刷新当前章节 | 同上 `RefreshDur` | 删本章缓存 + 重载 |
| 日志 | `app/src/main/java/io/legado/app/ui/widget/components/AppLogSheet.kt` | 公共日志弹层 |

### 7.5 验收判据

1. 静态：

```bash
grep -n "id: 'download'\|id: 'refresh'\|id: 'change_source'\|id: 'refresh_current'" entry/src/main/ets/data/ReaderSettingsRepository.ets   # 四行 migrated 均为 true
grep -n "id: 'download'\|id: 'refresh'\|id: 'change_source'\|id: 'log'" entry/src/main/ets/pages/ReaderPage.ets   # 四行 migrated 均为 true
grep -n 'downloadCurrentBook\|appLogVisible\|onRefreshToc' entry/src/main/ets/pages/ReaderPage.ets   # 三个新符号都在
grep -n 'refreshReaderToc' entry/src/main/ets/pages/Index.ets   # 定义 + 传参
```

2. 构建通过。
3. **上机必须验四条**（不许盲点，先 `bash scripts/emu.sh tree` 拿控件）：

- 打开一本在线书 → 阅读页 → 更多 → 离线缓存：出现「已加入离线缓存：N 章」，随后书架页该书的缓存进度变化（或 `ChapterDownloadQueue` 日志有入队记录）。
- 更多 → 刷新：出现「目录已更新：N 章」，目录页章节数不变（同一本书）。
- 更多 → 日志：弹出 `AppLogSheet`，里面有近期日志行，关闭可回阅读页。
- 换源 / 刷新当前章节：长按菜单两个动作仍可用（回归，不许被本批改坏）。

四条都要贴截图或 hilog 输出。**验不了的写「未验」+缺什么**，不许写「应该没问题」。

### 7.6 禁止事项

- 不许自造日志面板。
- 不许把 `refresh_after` 一起改 `migrated: true`（本批不做）。
- 不许在 `selectMoreAction` 里加「刷新后续」分支。
- 不许改 `READER_MORE_ACTIONS` 里除 `log` 外的其它项。

---

## 八、批 5：文档回写（可选）

如果前四批都完成，做这三件小事，没有就跳过：

1. `docs/VALIDATION.md` 追加一条本次验证记录：日期、批次、命令、输出摘要。格式照该文件既有段落。
2. `docs/CURRENT.md` 更新 revision 与「下一原子动作」。
3. `CHANGELOG.md` 的「未发布」段（如果该段存在）补一条本次改动。

**不改 `docs/parity/` 下七表的状态列。** 那需要用户单独批准（长期遗留项），本任务书不授权。

---

## 九、硬约束

1. **每批改完必须 `assembleHap`。** 不跑构建不得交付，构建失败不许进下一批。
2. **不许合并 PR #1。** 只许 `git show pr-review-1:<path>` / `git diff a8d437d pr-review-1 -- <path>` 读结构，不许 `merge` / `cherry-pick` / `checkout` / `reset` 到那个分支。
3. **不许新增 `entry/src/main/ets/bookSource/HtmlFormatter.ets`。** 提交前 `git status --short` 里出现这个路径就是错。
4. **不许重写 `purifyContent`。** 只许在它外面包 `replaceRegex` 与全角缩进。
5. **不许给 `AppLog` 加文件落盘，不许给 `EntryAbility` 加 attach。**
6. **不许自造日志面板。** `grep -rn 'readerLogSheet' entry/src/main/ets` 必须 0 命中。
7. **不许用 `store.batchInsert`。**
8. **不许给 `nextContentUrl` 设页数上限。**
9. **行号是快照值。** 每批开工前 `sed -n '<行号起>,<行号止>p' <文件>` 重读；读不到预期内容就 `grep -n` 重新定位。**不许按说明书的行号直接改。**
10. **参数不靠记忆。** 字号、间距、圆角、颜色、时长、文案——凡是数值，从上游或本地源码重取，不许凭上一批的印象续写。
11. **「0 命中」「没有」「不存在」必须贴检索命令与输出。** 写「应该没有」「大概不存在」「预计 0 处」一律不接受。
12. **临时探针、日志、放宽的守卫、改过的常量与造的数据，测完必须复原。** 收尾跑 `python scripts/debug-leftover-check.py --staged`，并用 `git status --short` 与 `git diff` 自证只剩交付改动。
13. **提交只 add 本次文件。** 仓库多会话共用 index，`git status --short` 第一列有别人的改动时用 `git commit -F msg -- <paths>`。
14. **改了 md 就跑 `python scripts/md-check.py <文件>` 与 `python scripts/parity-pipes.py`。**
15. **验收不许写「应该没问题」。** 验了就贴输出，没验就写「未验」+ 缺什么。

---

## 十、完成态

全部满足才算交付：

- [ ] 批 1：`saveChapters` 批量写入、`loadChapters` 先库后网、`touchTocMeta` 三件都在；992 章写入的批次数已给出（约 20 批）；构建通过
- [ ] 批 2：`getAllChapters().indexOf` 与 `getAllChapters().length` 均 0 命中；`currentChapterIndex()` 被调用 5 次以上；构建通过
- [ ] 批 3：`replaceRegex` 与 `nextContentUrl` 都有执行点；`getContent` 的错注释已改；构建通过；**行为验证贴了输出或明确写了「未验」+ 缺什么**
- [ ] 批 4：两处表共八个 `migrated: true`（`ReaderSettingsRepository` 4 行 + `ReaderPage.READER_MORE_ACTIONS` 4 行）；`downloadCurrentBook` / `appLogVisible` / `onRefreshToc` / `refreshReaderToc` 都在；四条上机验证贴了截图或 hilog
- [ ] 批 5（可选）：`docs/VALIDATION.md` 与 `docs/CURRENT.md` 已更新；`docs/parity/` 七表状态列一处未动
- [ ] `git status --short` 只剩本次改动（无 `HtmlFormatter.ets`、无 `readerLogSheet`、无临时探针）
- [ ] 每批一个独立提交，提交信息符合 `type(scope): 中文描述`
- [ ] `python scripts/debug-leftover-check.py --staged` 无 FAIL

---

## 十一、如果卡住

| 卡点 | 怎么判断 | 怎么办 |
| --- | --- | --- |
| 上游行号漂移 | `sed -n` 读不到预期内容 | `grep -n '<关键符号>'` 重新定位；**不许猜行号** |
| 构建 `spawn EPERM` | 报错含 `EPERM` | 整条命令加 `danger-full-access` 重跑 |
| 构建 `spawn java ENOENT` | 报错含 `ENOENT` | `PATH` 用 POSIX 风格 `/d/Program Files/Huawei/DevEco Studio/jbr/bin:$PATH` |
| 构建产物是旧的 | 报 `UP-TO-DATE` 但代码已改 | 删 `entry/build/default/intermediates/loader_out`、`loader`、`cache` 三目录再编 |
| `AnalyzeRule.getString` 签名与说明书不符 | 编译报参数个数/类型错 | **以源码为准**，改本地实现；说明书里的骨架只是示意 |
| 找不到分页书源验证 `nextContentUrl` | 手上没有 `nextContentUrl` 非空的源 | 写「未验」，列出缺的书源类型与已试过的检索；**不许用「代码看起来对」当验收** |
| 数据断言做不了 | 没有 ohosTest 运行环境 | 用 hilog 临时探针 + 复原；再不行写「未验」+ 原因 |
| 某个字段在本地不存在（如 `Book.nextChapterUrl`） | `grep` 0 命中 | 按 6.3.1 的传递链补参数；**不许给数据模型加字段** |
| 说明书与上游冲突 | 上游源码与说明书描述不一致 | **以上游为准**，在提交信息里写明偏离点与依据 |

最后一句：**别人看的是你的提交、构建输出与断言结果，不是你的判断。**
