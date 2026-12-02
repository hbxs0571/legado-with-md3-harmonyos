# 【实现任务】阅读记录对齐上游（判断段 + 实现）

## 一、这份任务书是什么

它由两部分组成：

- **判断段**（第三章「判断总表」+ 第七章逐条理由）：把「本地与上游的每一处差异」逐条判成**该做**或**不做**，并说明依据。判断已经做完了，你按结论执行，不需要重新论证。
- **实现段**（第四章通用规矩、第五章可复用能力、第六章八批正文、第八章收尾、第九章禁止清单、第十章完成态）：判断为「该做」的 13 条按依赖顺序排成 8 批，逐批给出落点、改法、验收。

判断为「不做」的条目**不许顺手做**，也不许在账面改成别的状态——理由写在第七章，你照抄到备注列即可。

## 二、起点（开工前先核对这五行）

```
cd N:/HarmonyProjects/legado-with-md3-harmonyos
git log --oneline -1                            # 期望 4ee01e6 或其后代
git status --short                              # 除 tmp/ 外不该有你的改动
cd ../legado-with-MD3 && git log --oneline -1    # 上游，期望 bba5c64
```

**基线**：`compatibleSdkVersion` / `targetSdkVersion` 都是 `6.0.0(20)`；`compileSdkVersion` 26.0.0.105。构建 `bash scripts/build-hap.sh`。

**设备**：模拟器 `127.0.0.1:5555`，1280×2832，密度 3.5（视口 365×809vp）。装包与截图一律走 `scripts/emu.sh`，用法见 `docs/EMULATOR.md`。

**开工状态**：本任务书按 git HEAD `4ee01e6`（`feat(readaloud): 两朗读面板视觉对齐上游 Material3 磨砂玻璃 + ValueStepper + 三tab`）写成，上游 HEAD `bba5c64`。开工时若本地 HEAD 已不是这个提交，先 `git log --oneline -6` 看这中间改了什么——凡是改到 `pages/ProfileSubPages.ets`、`data/ReadRecordRepository.ets`、`model/ReadRecord.ets`、`pages/Index.ets` 四个文件的提交，都要重新核一遍本任务书里对应的行号。工作区若已有未提交改动，先判断是不是别人的（`git status --short` 里 `docs/` 下的 `M` 常是并行会话改的），不是你的就不要碰。

**查不到怎么办**：本任务书里凡是写「先 grep 确认」「现取行号」的地方，如果你查了确实找不到对应代码（比如某个方法已经改名或被删），**写「未查到」并停下**，不要猜一个相近的名字继续做。同理，验收清单里没走到的条目写「未验」，不要写「通过」。

**这一批不需要任何新权限**：封面读的是已有的 `coverUri`，私密判定读的是 `PrivateAccessRepository` 已发布到 AppStorage 的键。

## 三、判断总表

共 18 条差异。**该做 13 条**（分进 8 批），**不做 5 条**（理由见第七章）。

| # | 差异 | 判断 | 批 |
| --- | --- | --- | --- |
| D1 | 阅读记录页顶栏是手写 Row，不是 `AppTopBar` | 该做 | 批 1 |
| D2 | 三个视图的行内零封面（上游每条都有 44dp 封面） | 该做 | 批 2 |
| D3 | 私密书目的记录不脱敏（上游书名/作者/封面全遮） | 该做 | 批 2 |
| D4 | 列表是 `Scroll`+`Column` 全量渲染，无 sticky 日期头、无悬浮日期 | 该做 | 批 3 |
| D5 | 无侧滑删除（上游三视图都有 `SwipeActionContainer`） | 该做 | 批 4 |
| D6 | 删除确认只有单条/多条/清空三种文案，缺「删时段」 | 该做 | 批 5 |
| D7 | 两档「不再提醒」不互斥 | 该做 | 批 5 |
| D8 | 点条目不打开书（上游未进选态时点条目走 `onBookClick`） | 该做 | 批 6 |
| D9 | 搜索只作用于时间线，汇总视图不受影响 | 该做 | 批 6 |
| D10 | 热力图无 COUNT/TIME 切换 | 该做 | 批 7 |
| D11 | `displayMode` 不持久化，每次进来都是汇总视图 | 该做 | 批 7 |
| D12 | 合并对话框不预选同名候选 | 该做 | 批 8 |
| D13 | `ReadRecordRepairReport` 缺 `exceptionCount` | 该做 | 批 8 |
| D14 | 操作面板 8 项 vs 上游 6 项（多「清除归属决定」「阅读总览」） | 不做 | — |
| D15 | 总览页顶栏也是手写 Row，与阅读记录页两套写法 | 不做 | — |
| D16 | 删除时间线会话时本地只删单条，上游删整组连续段 | 不做 | — |
| D17 | 章号文案本地 `第 N 章` 用 `index+1`，上游 `chapter_index_format` 传 0 基 | 不做 | — |
| D18 | 章名不查 `chapters` 表真实标题 | 不做 | — |

## 四、通用规矩（每批都适用）

1. **一次只做一批**。做完一批就 `bash scripts/build-hap.sh` 构建 → 装包 → 上机验收 → 单独提交。不要连着做完再统一提交。
2. **禁止写「已完成」「已对齐上游」「已验证」**。没上机看过的写「代码已改、未上机」；上机看过但只看了主路径的，写清楚看的是什么场景。
3. **`git add` 只用显式路径**。绝不用 `git add -A` / `git add .`——工作区里常驻别人的未提交改动。
4. **换行符先实测再写回**。`core.autocrlf=true`，仓库内是 LF、工作区是 CRLF。判断仓库真实换行必须 `git show HEAD:<path> | python -c ...` 或 `git ls-files --eol`，不能靠工作区 `grep -c $'\r$'`（检出时被转成 CRLF 会误判）。
5. **同一文件不许混用脚本与编辑器**。用 python 脚本改完就不能紧接着用 `edit` 改（会报 `FS_STALE_VERSION`）；反过来也一样。选一种做完。
6. **上机验收只走深色主路径**（`docs/UI-PARITY.md:9` 的仓库约束）。切到浅色看一眼不算验收。
7. **不许为了让数字好看而改判断列**。账面只记真实发生的：`已接` 判据是「屏幕上能看到行为」，不是「代码里有个函数」。
8. **碰 `pages/ProfileSubPages.ets` 前先看它有多大**：5,105 行、单文件 30 多个 struct。改之前先 grep 确认行号，改之后重新 grep 复核——本任务书里的行号是 2026-11-19 的快照，不是指针。
9. **不新增第三方依赖**，不新增权限声明，不改数据库表结构（三张表列足够）。

## 五、可复用的既有能力（不要重造）

| 需要什么 | 用哪个 | 位置 |
| --- | --- | --- |
| 统一顶栏 | `AppTopBar` / `TopBarButton` / `TopBarBackButton` | `entry/src/main/ets/components/TopBar.ets:48` / `:206` / `:315` |
| 封面（含私密蒙层） | `BookCover`，`@Prop locked: boolean` | `entry/src/main/ets/components/BookCover.ets:13`，`locked` 在 `:45`、渲染在 `:337` |
| 自绘开关 | `UiSwitchControl` | `entry/src/main/ets/components/UiSwitchControl.ets` |
| 设置行 | `UiAction` / `UiChoice` / `UiSection` | `entry/src/main/ets/components/settings/` |
| 私密判定 | `isPrivateBook` / `requiresPrivateUnlock` | `entry/src/main/ets/data/PrivateAccessRepository.ets:525` / `:545` |
| 分组读取 | `BookGroupRepository.getVisibleUserGroups()` | `entry/src/main/ets/data/BookGroupRepository.ets:51` |
| 按书名+作者找书 | `books.find(...)`（UI 层范式，仓储无此方法） | `entry/src/main/ets/pages/ReadRecordOverviewPage.ets:189` |
| sticky 日期头 | ArkUI `List` + `ListItemGroup` + `List.sticky(StickyStyle.Header)` | SDK 文件 `list.d.ts` 第 1328 行、`list_item_group.d.ts` 第 90 行（SDK 根目录见批 4 的完整路径） |
| 侧滑删除 | `ListItem.swipeAction({ start: {...} })` | SDK 文件 `list_item.d.ts` 第 563 行，`SwipeActionItem` 在第 252 行 |
| 字号/间距/圆角 | `UiTokens` | `entry/src/main/ets/components/UiTokens.ets` |

**封面尺寸口径**：上游三处条目都是 `width(44.dp)`，高度按 `5:7` 推导（`CoilBookCover` 的默认比例）。本地 `BookCover` 传 `displayWidth: 44, displayHeight: 62, cornerRadius: 4` 即等价（62 ≈ 44×7/5 取整）。

**素材构造范式**（本地仓储没有「按书名+作者查书」）：

```ets
const hit = this.books.find((book: Book) => book.title === bookName && book.author === bookAuthor);
const coverUri = hit?.coverUri ?? '';
```

`books` 当前**没传进阅读记录页**——见批 2 第 2.1 步。

## 六、实现段

### 批 1：顶栏换成 `AppTopBar`（D1）

**为什么先做这一批**：后面所有批次都要往顶栏加东西（批 4 的侧滑不涉及，但批 6 点条目开书、批 7 的日历切换都在这一屏）。先把顶栏结构定下来，后面不用再动。而且它是纯结构替换，没有数据依赖。

**现状**（`entry/src/main/ets/pages/ProfileSubPages.ets:3965` 起，`build()` 第一段）：手写 `Row`，三个 `Stack` 包 32×32 圆底 + `AppGlyph`，外层 `.padding({ left: 11, right: 12 }).margin({ top: this.appTopInset - 8 })`。

**上游**（`app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt:260-340`）：`GlassMediumFlexibleTopAppBar`，标题在多选态是 `selected_count`（已选 N 项）、否则 `read_record`；副标题在多选态是 `long_press_select_mode`（点按项目选择，返回退出）、否则按 `displayMode` 取 `read_record_view_aggregate` / `_timeline` / `_latest`；动作区多选态只有删除，否则三个按钮（显示模式切换 / 搜索 / 更多）。

**改法**：

1.1 把 `build()` 开头那个 `Row()` 整段换成 `AppTopBar`：

```ets
AppTopBar({
  title: this.isInSelectionMode() ? `已选 ${this.selectedKeys.size} 项` : '阅读记录',
  subtitle: this.isInSelectionMode() ? '点按项目选择，返回退出' : this.getModeLabel(),
  collapsed: false,
  hasNavigation: true,
  navigationIcon: () => { this.topNavSlot() },
  actions: () => { this.topActions() }
})
```

1.2 `getModeLabel()` 已经在 `:3497`，三档文案改成与上游一致：汇总视图 / 时间线视图 / 最后阅读视图。**现在它返回的是「汇总 / 时间线 / 最后阅读」**，补上「视图」两个字。

1.3 新增两个 `@Builder`：

```ets
@Builder
private topNavSlot() {
  // @BuilderParam 必须箭头包一层：直接传方法引用会把 builder 的 this
  // 重绑到 AppTopBar，导致 this.handleReadRecordBack 为 undefined，点返回即崩。
  TopBarBackButton({ onSelect: () => this.handleReadRecordBack() })
}

@Builder
private topActions() {
  if (this.isInSelectionMode()) {
    TopBarButton({
      icon: 'delete',
      showDivider: false,
      onSelect: () => this.requestDeleteSelected()
    })
  } else {
    // 图标按当前视图取：汇总→时间线图标、时间线→时钟、最后阅读→列表
    TopBarButton({
      icon: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'),
      showDivider: false,
      onSelect: () => this.cycleDisplayMode()
    })
    TopBarButton({
      icon: 'search',
      onSelect: () => {
        this.showSearch = !this.showSearch;
        if (!this.showSearch) { this.searchQuery = ''; }
      }
    })
    TopBarButton({
      icon: 'more',
      onSelect: () => this.showActionsSheet = true
    })
  }
}
```

1.4 **多选态的标题文案**：现在本地是 `${this.selectedKeys.size} 项已选`，上游是 `已选 %1$d 项`。改成 `已选 ${this.selectedKeys.size} 项`。

1.5 **多选态左侧行为**：本地现在是「清空选择」文字按钮。上游 `navigationIcon` 在多选态点一下是 `selectedItemKeys = emptySet()`（清空选择），在非多选态是返回。本地 `handleReadRecordBack()`（`:3741`）已经是这个逻辑，所以**直接复用，不要再加一个「清空选择」文字按钮**。

1.6 **删掉的东西**：原来那三个 `Stack` + 内部 `Row().backgroundColor(...)` 的写法全部删；`PROFILE_PAGE_TITLE_SIZE` / `PROFILE_PAGE_SUBTITLE_SIZE` 在本 struct 内不再使用（如果只在别处用，import 保留）。

**不许做的**：

- 不许把 `this.appTopInset` 再手动加到 `AppTopBar` 外面。`AppTopBar` 自己读 `@StorageProp('appTopInset')`（`components/TopBar.ets:71`）并在 `:189-190` 计入高度。外面再包一层 `margin({top: this.appTopInset - 8})` 会双倍留白。
- 不许改 `AppTopBar` 本身。它是全仓共用的，改它会牵连七个页面。

**验收**：

1. 进「我的 → 阅读记录」，顶栏标题「阅读记录」、副标题「汇总视图」；展开态大标题 28 号、收起态 22 号（与书架页、设置页一致）。
2. 三个动作按钮在右侧，间距与图标尺寸随「外观 → 顶栏按钮样式」五档变化（切到 plain 应变成 40×40 + 24 号图标）。
3. 长按任一记录进多选：标题变「已选 1 项」、副标题变「点按项目选择，返回退出」、右侧只剩删除按钮。
4. 多选态点左上返回键 → 清空选择（不退出页面）；再点一次 → 退出页面。
5. 点「搜索」图标 → 搜索框展开；再点一次 → 收起且 `searchQuery` 被清空（列表恢复全量）。


### 批 2：封面 + 私密脱敏（D2、D3）

**为什么这两条合并成一批**：它们改的是同一个渲染位置（每个条目的左侧），且私密态下封面要换成 `locked` 变体——分开做等于同一段代码改两次。

#### 2.1 先把 `books` 传进阅读记录页

**现状**：`entry/src/main/ets/pages/Index.ets:9873-9884` 的挂载只传 `records` / `details` / `summaries` 与四个回调，**没有 `books`**。所以页面拿不到 `coverUri`，也拿不到 `groupNames`（私密判定需要）。

**改法**：

- `pages/ProfileSubPages.ets` 的 `ReadRecordsPage` 加 `@Prop books: Book[] = [];`（`Book` 从 `../model/Book` import，检查该 struct 是否已 import）。
- `pages/Index.ets:9873` 的 `ReadRecordsPage({` 里补一行 `books: this.books,`（照 `:9886` 那个 `ReadRecordOverviewPage({` 的写法）。

**注意**：`ReadRecordOverviewPage` 的挂载（`:9886` 起）已经有 `books: this.books`，照它的写法。

#### 2.2 封面

**上游口径**（`ReadRecordScreen.kt:1143` `LatestReadItem` / `:1254` `TimelineSessionItem` / `:1408` `ReadRecordItem`）：三处都是左侧一个 `CoilBookCover`（`Modifier.width(44.dp)`，高度按 5:7），选中态再插一个 24dp 宽的勾选标记，然后书名/作者/时长列。

**本地现状**：三视图都是纯文字 `Row`/`Column`，`BookCover` 全 struct 计数 0。

**改法**：给三视图的行首各插一个 `BookCover`：

```ets
BookCover({
  book: this.bookForRecord(record.bookName, record.bookAuthor),
  displayWidth: 44,
  displayHeight: 62,
  cornerRadius: 4,
  locked: this.isRecordLocked(record.bookName, record.bookAuthor)
})

// 辅助：把书名+作者拼成一个最小 Book 供 BookCover 用（照抄 ReadRecordOverviewPage.ets:202-209 的写法）
private bookForRecord(bookName: string, bookAuthor: string): Book {
  const hit = this.books.find((book: Book) => book.title === bookName && book.author === bookAuthor);
  if (hit !== undefined) { return hit; }
  return {
    id: `${bookName}-${bookAuthor}`, title: bookName, author: bookAuthor,
    category: '', lastChapter: '', progress: 0, isLocal: true
  } as Book;
}
```

**注意**：找不到书时返回的是一个「空壳 Book」（无封面），`BookCover` 会画占位色块——这正是上游 `CoilBookCover` 在 `path == null` 时的行为，不要额外隐藏。

**间距**：上游 `Spacer(width = if (inSelectionMode) 8.dp else 16.dp)`。本地当前行内 padding 是 `left: 16, right: 16`，加封面后：封面右边距 16（非多选）/ 8（多选）。

#### 2.3 私密脱敏

**上游口径**（`ui/book/readRecord/PrivateListMasking.kt:69` `rememberPrivateLockedRecords`）：

- 判定：`settings.verifyOnOpenBook` 为假 → 一律不脱敏（返回空集）；否则 `itemFacts.isPrivate && !access.isTargetGranted(null, itemFacts.groupMask)`。
- 表现：封面换 `PrivateLockedCover`（模糊 + 锁），**书名、作者、时长/章号一律渲染空串**，`contentDescription` 也置空（「脱敏时连读屏描述也不给：它拼的正是书名与作者」）。
- 点击/长按：`ReadRecordItem` 里锁定态的 `onLongClick = if (locked) onClick else onLongClick` —— 长按也只走解锁，不进多选。
- **「只留模糊封面，不留占位条与『已隐藏』字样」**（原文注释）。

**本地现状**：`ReadRecordsPage` struct 内 `Private` / `isPrivate` / 脱敏 / `locked` 四组 grep 全零命中。

**本地已有能力**（不要重造）：

- `data/PrivateAccessRepository.ets:525` `export function isPrivateBook(book: Book, privateGroupIds: number[]): boolean`
- `data/PrivateAccessRepository.ets:545` `export function requiresPrivateUnlock(bookKey: string, groupId: number): boolean`
- `PrivateAccessRepository.publish()`（`:167`）广播的 `@StorageProp` 键：`privateEnabled` / `privateHasPassword` / `privateUnlocked` / `privateVerifyOnOpenBook` / `privateGrantedBookKeys` / `privateGrantedGroupIds`
- `BookCover` 的 `@Prop locked: boolean`（`:45`）已经在 `pages/BookshelfPage.ets:2583`/`:2631`/`:2722` 用过

**改法**：

2.3.1 在 `ReadRecordsPage` 加四个 `@StorageProp`（照 `pages/BookshelfPage.ets:223-235` 的写法）：

```ets
@StorageProp('privateEnabled') privateEnabled: boolean = false;
@StorageProp('privateUnlocked') privateUnlocked: boolean = false;
@StorageProp('privateVerifyOnOpenBook') privateVerifyOnOpenBook: boolean = true;
@StorageProp('privateGrantedBookKeys') privateGrantedBookKeys: string[] = [];
@StorageProp('privateGrantedGroupIds') privateGrantedGroupIds: number[] = [];
```

**必须真的读 `privateEnabled` / `privateUnlocked`**（哪怕判定函数里也读了）：不订阅的话输对密码后 `build` 没有依赖变化，锁定行不会变成正常行。`pages/BookshelfPage.ets:900` 附近有这条注释的原文，照抄。

2.3.2 加判定方法（照 `pages/BookshelfPage.ets:883-935` 的四步，但阅读记录没有 `bookUrl`，只能用书名+作者）：

```ets
/** 本页所有私密分组 id。分组上的 isPrivate 标记早就有，这里取出来用。 */
private privateGroupIds(): number[] {
  return BookGroupRepository.getVisibleUserGroups()
    .filter((group: BookGroup) => group.isPrivate === true)
    .map((group: BookGroup) => group.groupId);
}

/** 这条记录现在要不要脱敏。四步与书架 isBookLocked 同源，只是身份换成书名+作者。 */
private isRecordLocked(bookName: string, bookAuthor: string): boolean {
  if (this.privateEnabled !== true) { return false; }
  // 关掉「打开书籍时验证」= 不按条目脱敏（上游 rememberPrivateLockedRecords 第一分支）
  if (!this.privateVerifyOnOpenBook) { return false; }
  const book = this.books.find((item: Book) => item.title === bookName && item.author === bookAuthor);
  if (book === undefined) { return false; }   // 反查不到按「与私密无关」处理（上游同）
  if (!isPrivateBook(book, this.privateGroupIds())) { return false; }
  // 阅读记录表里没有 bookUrl，授权只能按分组粒度判（上游 isTargetGranted(null, groupMask)）
  if (this.privateUnlocked === true) { return false; }
  const mask = BookGroupRepository.maskFromNames(book.groupNames ?? []);
  return !this.privateGroupIds().some((groupId: number) =>
    this.privateGrantedGroupIds.includes(groupId) && Math.floor(mask / groupId) % 2 === 1);
}
```

**说明**：上游 `isTargetGranted(null, groupMask)` 的 `null` 就是「没有 bookUrl 可比」，所以只按分组授权。本地 `requiresPrivateUnlock(bookKey, groupId)` 要求传 `bookKey`，阅读记录拿不到真实 `bookUrl`，**不要硬塞一个合成 key**（那会与书架写入的授权项对不上），按上面手写五步。

2.3.3 渲染时三视图各自处理：

- 封面：`locked: this.isRecordLocked(...)` 传给 `BookCover`（它自己画锁 + 「已加密」蒙层，`:337`）。
- 文字：锁定行把书名、作者、时长、章号全部渲染 `''`（**不是**「已隐藏」占位，也不是「***」）。
- 无障碍：锁定行 `.accessibilityText('')`（`BookCover` 内部已有 `this.a11yText`，行级也要给空）。
- 长按：锁定行不进多选（`LongPressGesture` 里判 `if (this.isRecordLocked(...)) return;`）。

**不许做的**：

- 不许在锁定行显示「已加密」以外的任何文字。上游 `PrivateLockedCover` 的「已加密」是画在封面蒙层里的（本地 `BookCover.ets:340` 已有），行内文字区一律空白。
- 不许把「掩码」做成打星号的书名。
- 不许只脱敏书名不脱敏作者。

**验收**（需要先造数据：在隐私设置里设密码并启用，把某本书加进一个私密分组，然后读它几分钟）：

1. 阅读记录页三视图里，那本书的条目：封面是带锁的「已加密」蒙层，书名/作者/时长/章号全部不见了，行的高度与正常行一致（不是塌掉）。
2. 其余非私密书的条目完全不受影响。
3. 关掉「打开书籍时验证」（隐私设置里那个开关）→ 立刻恢复显示（不用退出页面）。
4. 在书架里解锁一次私密分组 → 阅读记录页立刻恢复显示。
5. 锁定行读屏（右上角无障碍 → 朗读屏幕）不会读出书名作者。
6. 长按锁定行不出现多选勾选。

### 批 3：列表容器 + sticky 日期头 + 悬浮日期（D4）

**为什么单独一批**：它把 `Scroll` + `Column` + 三层 `ForEach` 换成 `List` + `ListItemGroup`，是结构性重写，必须独立成批、独立验收。后面批 4 的侧滑依赖这个容器。

**现状**：`entry/src/main/ets/pages/ProfileSubPages.ets:4036` 的 `Scroll() { Column() { ... } }`，内部三层 `ForEach`（日期 → 书/会话）。全量渲染，无 sticky。

**上游**：

- 容器 `FastScrollLazyColumn`（`:395` 附近）。
- 日期分组是 `item(key = "header_$date") { GlassCard { DateHeader(...); HorizontalDivider; details.forEach {...} } }`（汇总）与 `item(key = "timeline_header_$date")`（时间线）——**整组包在一张 GlassCard 里**，不是每组一个独立卡片。
- `stickyDate`（`:215-234`）：按首个可见项 key 前缀（`header_` / `timeline_header_` / `agg_item_` / `timeline_item_`）截出日期；`LAST` 模式返回 null（最后阅读视图没有日期分组）。
- `floatingDate`（`:235-246`）：`firstVisibleItemIndex > 1 || firstVisibleItemScrollOffset > 24` 才显示。
- 悬浮件 `TopFloatingStickyItem`（`:436-460`）：`TextCard`，内容 = 友好日期，**汇总视图再拼 `· 当天总时长`**，圆角 8、padding 8/8。

**改法**：

3.1 把 `Scroll() { Column() { ... } }` 换成 `List()`，`.layoutWeight(1)`、`.scrollBar(BarState.Off)`、`.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })`（保持现有手感）。

3.2 汇总视图与时间线视图改用 `ListItemGroup`，`header` 放日期行，`List` 上设 `.sticky(StickyStyle.Header)`：

```ets
List() {
  // 最上面那张「阅读总成就」卡不是分组，用普通 ListItem 包。
  ListItem() { this.ReadRecordSummaryCard() }
  if (this.displayMode === 0) {
    ForEach(this.getSummaryDateKeys(), (dateKey: string) => {
      ListItemGroup({ header: this.dateHeaderBuilder(dateKey, this.getSummaryDurationForDate(dateKey)) }) {
        ForEach(this.getDistinctSummaryBooksForDate(dateKey), (detail: ReadRecordDetail) => {
          ListItem() { this.summaryRow(detail, dateKey) }
        }, (detail: ReadRecordDetail) => `${dateKey}-${detail.bookName}-${detail.bookAuthor}`)
      }
    }, (dateKey: string) => dateKey)
  }
  // 时间线、最后阅读同理
}
```

`.sticky(StickyStyle.Header)` 加在 `List` 上。SDK 依据：`list.d.ts` 第 1328 行的 `sticky(value: StickyStyle)`；`StickyStyle.Header = 1` 在同文件第 190 行附近；`ListItemGroup` 的 `header?: CustomBuilder` 在 `list_item_group.d.ts` 第 100 行。

3.3 **`StickyStyle.Header` 需要每个 `ListItemGroup` 都有 `header`**。最后阅读视图（`displayMode === 2`）没有日期分组——按上游它是普通 `items(...)` 平铺，不参与 sticky。那种情况下 `ListItemGroup` 不用，直接 `List` + `ListItem`。

3.4 悬浮日期：`List` 外套一层 `Stack({ alignContent: Alignment.TopStart })`，在 `List` 上面盖一个 `Text`：

```ets
if (this.floatingDateLabel().length > 0) {
  Text(this.floatingDateLabel())
    .fontSize(FONT_LABEL_SMALL)
    .fontColor(this.themeColorTextPrimary)
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(8)
    .margin({ left: 8, top: 4 })
    .hitTestBehavior(HitTestMode.None)
}
```

3.5 `floatingDateLabel()` 按视图拼：

- 汇总视图：`` `${ReadRecordRepository.formatFriendlyDate(date)} · ${this.formatRecordDuration(this.getSummaryDurationForDate(date))}` ``
- 时间线视图：只有日期
- 最后阅读：返回 `''`（不显示）

3.6 显示条件（照上游两条）：`this.listFirstVisibleIndex > 1 || this.listFirstVisibleScrollOffset > 24`。要在 `List` 上加 `.onScrollIndex((first: number, _last: number, _center: number) => { this.listFirstVisibleIndex = first; this.listFirstVisibleScrollOffset = 0; this.updateFloatingDate(first); })` 与 `.onDidScroll((offset: number, _state: ScrollState) => { this.listFirstVisibleScrollOffset += Math.abs(offset); this.updateFloatingDate(this.listFirstVisibleIndex); })`。

**可参考的本地先例**：`entry/src/main/ets/pages/CatalogPage.ets:486 updateStickyVolume(firstVisibleIndex)` 与 `:906` 的 `.onScrollIndex(...)`、`:912` 的 `.onDidScroll(...)` —— 那是「ArkUI List 没有内建 sticky 时自己算」的写法。**但本批不用照抄它**，因为 `StickyStyle.Header` 已经原生支持；只有悬浮日期那层 overlay 需要照它的思路（`CatalogPage.ets:930` 的吸顶卷头浮层）。

**不许做的**：

- 不许保留 `Scroll` + `Column`。`Scroll` 里嵌 `List` 会导致嵌套滚动与布局高度塌陷。
- 不许为了 sticky 而把整组塞进一个 `ListItem`（那样 sticky 不生效——`StickyStyle` 只对 `ListItemGroup` 的 `header` 起作用）。
- 不许把悬浮日期做成可点击的。上游 `TopFloatingStickyItem` 只是展示，本地要加 `.hitTestBehavior(HitTestMode.None)` 免得挡住下面条目的点击。

**验收**：

1. 汇总视图滚动时，日期行吸在列表顶部；滚到下一个日期时，旧的被顶走、新的接上（不闪、不叠两层）。
2. 时间线视图同样有吸顶日期。
3. 最后阅读视图没有吸顶日期行，也没有悬浮日期。
4. 汇总视图悬浮条显示「今天 · 1小时20分钟」这种带时长的；时间线视图只有「今天」。
5. 在列表最顶部（firstVisibleItemIndex ≤ 1 且偏移 ≤ 24）不显示悬浮条。
6. 记录数 > 200 条时滚动不卡（原来全量渲染会掉帧）。

### 批 4：侧滑删除（D5）

**依赖**：必须先做完批 3（要有 `ListItem` 才谈得上 `swipeAction`）。

**上游口径**（`ui/book/readRecord/ReadRecordScreen.kt` 三处 `SwipeActionContainer`，`:1020` 汇总 / `:1080` 时间线 / `:1110` 最后阅读）：

- 汇总视图 `ReadRecordItem`：`startAction` = 删除，`background = colorScheme.error`，`icon = Icons.Default.Delete`，`contentDescription = del_read_record`（删除阅读记录），`onSwipe` 走 `onConfirmDelete(1) { DeleteDetail(detail) }`。
- 时间线视图 `TimelineSessionItem`：`startAction` 同上，但 `onSwipe` 走 `onConfirmDelete(0) { DeleteSession(session) }`（`count = 0` 语义 = 删时段，文案不同）。
- 最后阅读视图 `LatestReadItem`：`startAction` 删除（`count = 1`，`DeleteRecord`），**另有 `endAction` = 合并**，`background = colorScheme.primary`，`icon = Icons.Default.Merge`，`contentDescription = a11y_merge_same_name_read_records`（将阅读记录合并到此书）。
- **多选态下不挂侧滑**：原文 `if (inSelectionMode) { itemContent(Modifier) } else { SwipeActionContainer(...) { itemContent(Modifier) } }`。
- 触发阈值：`rememberSwipeToDismissBoxState(positionalThreshold = { totalDistance -> totalDistance * 0.6f })` —— 滑到 60% 才算数。
- 触发后立即复位：`startAction?.onSwipe?.invoke(); dismissState.reset()` —— 底块不会停在展开态。

**本地现状**：全仓 `swipeAction` 零命中，无任何侧滑先例。

**SDK 能力**（`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/list_item.d.ts`）：

- `:563 swipeAction(value: SwipeActionOptions): ListItemAttribute`
- `SwipeActionOptions:342`：`start?: CustomBuilder | SwipeActionItem`（`:353`，@since 9）、`end?: CustomBuilder | SwipeActionItem`（`:364`）
- `SwipeActionItem:252`：`builder?: CustomBuilder`（`:263`）、`actionAreaDistance?: Length`（`:286`，默认 56vp，注释是「Swipe distance threshold for deleting the list item ... triggers the deletion action」）

→ **`actionAreaDistance` 是「滑到位后松手触发删除」的阈值，不是底块宽度**。底块宽度由 `builder` 自己画。所以 `actionAreaDistance` 保持默认 56vp 即可（正对应上游 60% 的手感），**不要传 0**。

**改法**：

4.1 加两个侧滑底块 `@Builder`：

```ets
/**
 * 侧滑露出的删除块。
 * 上游 SwipeRevealVerticalInset = 6vp（上下内缩让底块呈圆角矩形）、
 * SwipeRevealEdgeInset = 16vp（贴屏幕边一侧留边）、SwipeRevealCornerRadius = 16vp。
 */
@Builder
private swipeDeleteAction(onTrigger: () => void) {
  Row() {
    AppGlyph({ name: 'delete', glyphSize: 24, tint: '#FFFFFF' })
  }
  .width(72).height('100%')
  .justifyContent(FlexAlign.Center)
  .margin({ top: 3, bottom: 3, left: 8, right: 8 })
  .backgroundColor('#D95656')
  .borderRadius(16)
  .onClick(() => onTrigger())
}

/** 最后阅读视图专用的合并块：上游 background = colorScheme.primary、icon = Merge。 */
@Builder
private swipeMergeAction(onTrigger: () => void) {
  Row() {
    AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: '#FFFFFF' })
  }
  .width(72).height('100%')
  .justifyContent(FlexAlign.Center)
  .margin({ top: 3, bottom: 3, left: 8, right: 8 })
  .backgroundColor(this.themeColorAccent)
  .borderRadius(16)
  .onClick(() => onTrigger())
}
```

4.2 **多选态不挂侧滑的写法（这一条最容易做错，给死结论）**：`swipeAction` 是 `ListItem` 的**属性**，一旦挂上就常驻，ArkTS 没有「条件属性」。`if` 只能写在组件树里，所以必须**写两个分支的 `ListItem`**：

```ets
if (this.isInSelectionMode()) {
  ListItem() {
    this.summaryRow(detail, dateKey)
  }
} else {
  ListItem() {
    this.summaryRow(detail, dateKey)
  }
  .swipeAction({
    start: {
      builder: () => { this.swipeDeleteAction(() => this.requestDeleteOne(this.aggregateKey(detail, dateKey))) }
    }
  })
}
```

**重复两行 `this.summaryRow(...)` 是可接受的代价**。不要试图抽成一个接收 `swipeable: boolean` 的 builder——`builder` 内部没法给外层的 `ListItem` 加属性。

4.3 三个视图各自的 `onTrigger` 参数：

| 视图 | key} | 触发后的效果 |
| --- | --- | --- |
| 汇总 | `this.aggregateKey(detail, dateKey)` | 删该日该书明细（`D` 前缀） |
| 时间线 | `this.timelineKey(record)` | 删该条会话（`T` 前缀） |
| 最后阅读 | `this.latestKey(record)` | 删该书的汇总（`L` 前缀） |

三个 key 方法已经存在（`:3704` / `:3709` / `:3714`），`performDeleteSelected()`（`:3771`）已经按前缀分派删除。**不用新写删除逻辑**。

4.4 **新增 `requestDeleteOne(key: string)`**。本地只有批量入口 `requestDeleteSelected()`（`:3747`，读 `this.selectedKeys`），侧滑要对单条操作、不能让用户先进多选态：

```ets
/**
 * 侧滑单条删除：把这一条塞进选择集，再走同一套确认与执行链路。
 * 不新写删除逻辑——performDeleteSelected 已经按 key 前缀分派到三条删除 SQL。
 */
private requestDeleteOne(key: string): void {
  this.selectedKeys = new Set<string>([key]);
  this.requestDeleteSelected();
  // 勾了「不再提醒」时 requestDeleteSelected 会直接删完并清空选择；
  // 弹确认时 selectedKeys 保持这一条，用户点取消后由 confirmDeleteSelected 之外的分支清。
}
```

**注意**：`requestDeleteSelected()` 在勾了「不再提醒」时会直接 `performDeleteSelected()`，那条路径末尾已经 `clearSelection()`。弹确认的路径里用户点「取消」只 `showDeleteConfirm = false`，**`selectedKeys` 会残留**——这会让页面莫名进入多选态。所以在 `ReadRecordDeleteConfirmSheet`（`:4230`）的取消按钮上补一句 `this.clearSelection()`——那一行现在是 `.onClick(() => this.showDeleteConfirm = false)`（在 `:4260`）。**只补这一个**：`ReadRecordClearConfirmSheet`（`:4156`）不清选择集、也不进多选态，不用动。

**不许做的**：

- 不许用 `bindMenu` / 长按菜单代替侧滑。上游左侧滑=删除、长按=进多选，两件事。
- 不许让侧滑作用到「阅读总成就」卡和日期头。只有条目行才挂。
- 不许把合并也做成右侧滑的替代（比如长按弹合并）。上游最后阅读视图就是左滑删、右滑合并两个方向。

**验收**：

1. 汇总视图任一条目右滑 → 露出红色删除块（圆角矩形，上下有 3vp 内缩）→ 松手弹删除确认 → 确认后该条消失、其余不动。
2. 时间线视图右滑 → 弹确认（批 5 做完后文案应是「确定要删除这个阅读时段吗？」）。
3. 最后阅读视图**左滑**露出主色合并块 → 点它打开合并对话框；右滑仍是删除。
4. 进多选态后所有行的侧滑消失（怎么滑都不动）。
5. 滑一点点就松手 → 底块弹回，不弹确认框。
6. 侧滑删掉一条后不会残留选中态（顶栏不会变成「已选 1 项」）。

### 批 5：删除确认四档文案 + 两档不再提醒互斥（D6、D7）

**依赖**：批 4 完成后侧滑才会产生「删时段」这一档。

**上游口径**（`ui/book/readRecord/ReadRecordScreen.kt:519-560`）：

```
title = confirm_delete_read_record（删除阅读记录？）
text  = when {
    pendingDeleteCount == -1 -> clear_read_records_message      （确定要清空全部阅读记录吗？此操作无法撤销。）
    pendingDeleteCount ==  0 -> delete_reading_period_message   （确定要删除这个阅读时段吗？该行连续的所有会话（包括其他设备的会话）都会被删除。）
    pendingDeleteCount  >  1 -> delete_selected_read_records_message （确定要删除选中的 %1$d 条阅读记录吗？）
    else                     -> delete_read_record_message      （确定要删除这条记录吗？）
}
```

四档的 `pendingDeleteCount` 由**动作来源**决定：清空传 `-1`、时间线侧滑传 `0`、汇总/最后阅读侧滑传 `1`、多选批量传 `selectedItemKeys.size`。

**互斥**（同文件 `:516-517` + `CheckboxItem` 的 `onCheckedChange`）：勾一个自动取消另一个——`if (checked) skipDeleteConfirmLongTermTemp = false`（勾「本次打开不再提示」时清长期档）。

**本地现状**：

- `ReadRecordDeleteConfirmSheet`（`entry/src/main/ets/pages/ProfileSubPages.ets:4230`）只有两档：`selectedKeys.size === 1` → 「删除这条记录 / 确定删除这条阅读记录？删除后不可恢复。」；否则「删除 N 条记录 / 确定删除选中的 N 条阅读记录？删除后不可恢复。」
- 清空走 `ReadRecordClearConfirmSheet`（`:4156`）另一个面板，文案独立。
- 两档开关 `skipDeleteConfirmPageDraft` / `skipDeleteConfirmLongTermDraft` 各点各的，**不互斥**（`:4237`/`:4247` 两个 `Row` 的 `.onClick` 各自取反）。
- `requestDeleteSelected()`（`:3747`）没有「删时段」这一档。

**改法**：

5.1 加一个 `@State deleteConfirmKind: number = 1;`（`1` 单条 / `0` 删时段 / `-1` 清空 / `>1` 多条）。`requestDeleteSelected()` 里按 `selectedKeys` 大小赋值：

```ets
private requestDeleteSelected(): void {
  if (!this.isInSelectionMode()) { return; }
  // 多选批量按条数分档；单条侧滑时 selectedKeys 也只有 1 条，走 else 分支文案。
  this.deleteConfirmKind = this.selectedKeys.size;
  if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) { this.performDeleteSelected(); return; }
  this.skipDeleteConfirmPageDraft = false;
  this.skipDeleteConfirmLongTermDraft = false;
  this.showDeleteConfirm = true;
}

/** 侧滑时间线会话：文案是「删时段」而不是「删一条记录」。 */
private requestDeletePeriod(key: string): void {
  this.selectedKeys = new Set<string>([key]);
  this.deleteConfirmKind = 0;
  if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) { this.performDeleteSelected(); return; }
  this.skipDeleteConfirmPageDraft = false;
  this.skipDeleteConfirmLongTermDraft = false;
  this.showDeleteConfirm = true;
}
```

批 4 里时间线视图的侧滑要改为调 `requestDeletePeriod(...)`，汇总与最后阅读仍调 `requestDeleteOne(...)`。

5.2 `ReadRecordDeleteConfirmSheet` 的标题与正文改成四档：

```ets
Text(this.deleteConfirmKind === 0 ? '删除阅读时段' : (this.deleteConfirmKind > 1 ? `删除 ${this.deleteConfirmKind} 条记录` : '删除阅读记录'))
```

正文（严格照上游四条中文串，一字不改）：

- `deleteConfirmKind === -1` → `确定要清空全部阅读记录吗？此操作无法撤销。`（**注意：清空仍走 `ReadRecordClearConfirmSheet`，这条只在你想合并两个面板时才用；本批不合并**）
- `=== 0` → `确定要删除这个阅读时段吗？该行连续的所有会话（包括其他设备的会话）都会被删除。`
- `> 1` → `` `确定要删除选中的 ${this.deleteConfirmKind} 条阅读记录吗？` ``
- 其余 → `确定要删除这条记录吗？`

**原来的「删除后不可恢复」是本地自造句，删掉**。

5.3 两档互斥：

```ets
Row() {
  Text('本次打开不再提示').fontSize(13).fontColor(this.themeColorTextSecondary).layoutWeight(1)
  UiSwitchControl({
    checked: this.skipDeleteConfirmPageDraft,
    interactive: false,
    onChange: (value: boolean) => { this.skipDeleteConfirmPageDraft = value; }
  })
}.width('100%').padding({ left: 28, right: 28, bottom: 8 })
 .onClick(() => {
   this.skipDeleteConfirmPageDraft = !this.skipDeleteConfirmPageDraft;
   // 上游两档互斥：勾「本次打开」就清掉「今后都不再提醒」
   if (this.skipDeleteConfirmPageDraft) { this.skipDeleteConfirmLongTermDraft = false; }
 })
```

长期档反过来也一样：勾上时 `this.skipDeleteConfirmPageDraft = false`。

**文案**：本地是「本页不再提醒」/「以后都不再提醒」，上游中文串是 `本次打开不再提示`（`do_not_remind_again_this_page`，`values-zh-rCN/strings.xml:2851`）与 `今后不再提醒`（`do_not_remind_again_long_term`，`:2852`）。**按上游改**。

5.4 取消按钮补清空选择（批 4 第 4.4 步提到的那个漏洞）：

```ets
Text('取消')....onClick(() => { this.showDeleteConfirm = false; this.clearSelection(); })
```

**不许做的**：

- 不许把清空面板合并进来。上游清空走的是同一个 `AppAlertDialog`（`pendingDeleteCount = -1`），但本地两个面板一个 `bindSheet` 一个也是 `bindSheet`（`:4142` 的合并 `bindSheet` 已经把它俩放在同一个里了），**保持现状**，只改文案。
- 不许改 `ReadRecordClearConfirmSheet` 的文案——它已经接近上游（`确定要清空全部阅读记录吗？此操作无法撤销。` 就是本地 `:3947` 附近那句）。核对一下，不一致就改成上游原文。

**验收**：

1. 汇总视图侧滑删一条 → 标题「删除阅读记录」、正文「确定要删除这条记录吗？」。
2. 时间线视图侧滑删一条 → 标题「删除阅读时段」、正文「确定要删除这个阅读时段吗？该行连续的所有会话（包括其他设备的会话）都会被删除。」。
3. 长按选中 3 条 → 顶栏删除 → 标题「删除 3 条记录」、正文「确定要删除选中的 3 条阅读记录吗？」。
4. 勾「本次打开不再提示」→「今后不再提醒」自动取消；反勾则互斥。确认删除后再删一条不再弹框；退出页面重进恢复弹框。
5. 勾「今后不再提醒」→ 重进应用后仍不弹框；动作面板「恢复删除确认」能把它清掉。
6. 点取消后顶栏回到「阅读记录」，不会停在「已选 1 项」。

### 批 6：点条目打开书 + 搜索覆盖汇总视图（D8、D9）

**为什么合并**：两者都在改「条目行点了之后发生什么」与「列表取数范围」，都在 `ProfileSubPages.ets` 同一段代码里，且都不涉及新组件。

#### 6.1 点条目打开书（D8）

**上游**（`ReadRecordScreen.kt:1020` 等三处）：未进多选态时 `onClick` 都是 `onBookClick(detail.bookName, detail.bookAuthor)`；进了多选态才是 `onToggleSelection(itemKey)`。路由层 `ReadRecordRouteScreen:140` 把 `onBookClick` 直接透给外层的 `onBookClick: (String, String) -> Unit`。

**本地现状**：三视图的 `Row`/`Column` 只有 `LongPressGesture`（`:4068`/`:4101`/`:4129`），**没有 `onClick`**；`onOpenBook` / `onBookClick` 全 struct 零命中。

**改法**：

6.1.1 `ReadRecordsPage` 加一个回调 `onOpenBook: (bookName: string, bookAuthor: string) => void = () => {};`。

6.1.2 三视图条目行补 `.onClick(...)`：

```ets
.onClick(() => {
  if (this.isInSelectionMode()) {
    this.toggleSelectionKey(this.aggregateKey(detail, dateKey));   // 汇总
    // 时间线用 this.timelineKey(record)，最后阅读用 this.latestKey(record)
  } else {
    this.onOpenBook(detail.bookName, detail.bookAuthor);
  }
})
```

**注意 onClick 与 LongPressGesture 共存**：本地现有写法是 `.gesture(LongPressGesture(...))`，两者可以并存（点击与长按是不同手势，不会互相吞）。上游用的是 `combinedClickable(onClick, onLongClick)`，语义等价。

6.1.3 锁定行（批 2 的 `isRecordLocked`）点一下**不进阅读器也不进多选**——上游 `ReadRecordItem` 的注释原文：「锁定态：点击与长按都只走解锁（目的是阅读器入口，那里进入即弹验证）」。所以锁定行的 `onClick` 直接走 `onOpenBook`（进书后阅读器闸门会弹验证），但**多选**不触发：

```ets
.onClick(() => {
  if (this.isRecordLocked(bookName, bookAuthor)) { this.onOpenBook(bookName, bookAuthor); return; }
  if (this.isInSelectionMode()) { this.toggleSelectionKey(key); } else { this.onOpenBook(bookName, bookAuthor); }
})
```

6.1.4 `pages/Index.ets` 的挂载补回调（`:9873-9884`）：

```ets
onOpenBook: (name: string, author: string) => {
  const hit = this.books.find((item: Book) => item.title === name && item.author === author);
  if (hit !== undefined) { this.openBook(hit); }
},
```

这段照抄 `ReadRecordOverviewPage` 挂载（`pages/Index.ets:9891-9894`）的写法。`openBook` 是 `pages/Index.ets:7173 private async openBook(book: Book): Promise<void>`，它会自己调 `checkReadRecordAlias(book)`。

**找不到书怎么办**：`books.find` 返回 `undefined` 说明这本书已不在书架（记录是历史遗留）。上游这时 `onBookClick` 会走到 `openBook` 失败路径。**本批做法**：`hit === undefined` 时调 `this.showUnavailableAction('这本书已不在书架')`，**不要静默什么都不做**（用户会以为点击坏了）。

#### 6.2 搜索覆盖汇总视图（D9）

**上游**：搜索是 DAO 层做的——`searchDetails(query)`（`ReadRecordDao.kt:258`）作用于明细表，`searchReadRecordsByLastRead(query)`（`:162`）作用于汇总表；`ReadRecordRepository` 按 `searchKey` 是否为空分派（`ReadRecordRepository.kt:105-131`）。**所以三个视图都受搜索影响**。

**本地现状**：`getVisibleRecords()`（`:3507`）只过滤 `this.records`（会话投影），而汇总视图读的是 `this.details`（`getSummaryDateKeys :3519` / `getSummaryDetailsForDate :3531`）、最后阅读读的是 `this.records`（`getLatestRecords :3636`）。→ **汇总视图完全不过滤**。

**改法**：给汇总视图加同一个过滤（不改数据来源，只在取数时按 `searchQuery` 过滤）：

```ets
private getSummaryDetailsForDate(dateKey: string): ReadRecordDetail[] {
  const query = this.searchQuery.trim().toLocaleLowerCase();
  return this.details.filter((detail: ReadRecordDetail) => {
    if (detail.date !== dateKey) { return false; }
    if (query.length === 0) { return true; }
    return detail.bookName.toLocaleLowerCase().includes(query) ||
      detail.bookAuthor.toLocaleLowerCase().includes(query);
  });
}
```

`getSummaryDateKeys()`（`:3519`）要跟着改：从 `this.details` 里取日期改成「有匹配明细的日期」：

```ets
private getSummaryDateKeys(): string[] {
  const query = this.searchQuery.trim().toLocaleLowerCase();
  const keys: string[] = [];
  for (const detail of this.details) {
    if (query.length > 0 && !detail.bookName.toLocaleLowerCase().includes(query) &&
      !detail.bookAuthor.toLocaleLowerCase().includes(query)) { continue; }
    if (!keys.includes(detail.date)) { keys.push(detail.date); }
  }
  const ordered = keys.sort((left: string, right: string) => right.localeCompare(left));
  if (this.selectedDateKey.length > 0) { return ordered.filter((key: string) => key === this.selectedDateKey); }
  return ordered;
}
```

**注意**：`getSummaryBookCount()`（`:3677`）与 `getSummaryDuration()`（`:3681`）读的是 `this.summaries`（不受搜索影响）。上游摘要卡「累计阅读成就」用的是 `state.latestRecords.size` 与 `state.totalReadTime`——`totalReadTime` 是汇总表总时长（**不随搜索变化**），`latestRecords` 是汇总行（也不随搜索）。所以**这两个方法不用改**。

**热力图同样不受搜索影响**（上游 `dailyReadCounts` / `dailyReadTimes` 来自全量）。本地 `buildDailyReadCounts`（`:3686`）/ `buildDailyReadTimes`（`:3695`）读 `this.details` 全量，**保持现状**。

**不许做的**：

- 不许把搜索改成 DAO 查询。本地三表已经全量读进内存（`Index.reloadReadRecordData` `:946`），再查库是多余的往返，且会与 `records`/`details` 两份数据不同步。
- 不许给最后阅读视图加搜索——它已经通过 `getVisibleRecords()` 受影响，`getLatestRecords()`（`:3636`）里 `[...this.records]` 用的是全量，**这一处要改成 `this.getVisibleRecords()`**：

```ets
private getLatestRecords(): ReadTimeRecord[] {
  const ordered = [...this.getVisibleRecords()].sort((left: ReadTimeRecord, right: ReadTimeRecord) =>
    right.endTime - left.endTime);
  // 其余不变
}
```

**验收**：

1. 汇总视图点任一书目行 → 打开那本书（阅读器打开到上次章节）；点书名外的空白处同理。
2. 时间线视图点会话行 → 同样打开书。
3. 最后阅读视图点条目 → 打开书。
4. 多选态下点条目 → 切换选中（不打开书）。
5. 搜「三体」：汇总视图只剩含《三体》的日期与书目；时间线只剩该书的会话；最后阅读只剩该书。
6. 搜一个不存在的词：三个视图都显示「没有匹配的阅读记录」。
7. 清空搜索 → 三视图恢复全量，热力图与「阅读总成就」卡从头到尾没变过。

### 批 7：热力图两档切换 + 显示模式持久化（D10、D11）

**为什么合并**：两者都是「偏好持久化 + 一个控件」，都在批 1 改完的顶栏 / 热力图面板附近，且互不依赖。

#### 7.1 热力图 COUNT / TIME 切换（D10）

**上游**（`ui/widget/components/heatmap/HeatmapCalendarComponents.kt`）：

- `HeatmapCalendarStartAction :61`：`MediumToggleButton(checked = currentMode == HeatmapMode.TIME, style = ToggleStyle.Tonal, icon = FormatListNumbered, iconChecked = AccessTime, contentDescription = by_duration)`（按时长）。
- `HeatmapCalendarEndAction :81`：清除选中日期的按钮。
- `HeatmapMode`（`HeatmapMode.kt:5-7`）只有 `COUNT` / `TIME` 两值；**面板内的 `heatmapMode` 是 `remember { mutableStateOf(HeatmapMode.COUNT) }`（`ReadRecordScreen.kt:185`）——不持久化**，默认次数。
- 面板标题 `heatmapCalendarTitle() = stringResource(R.string.timeline)`（原文如此，**标题就叫「时间线」**）；本地标题是「阅读热力图」，**保持本地文案更好，不改**——这条属本地有意偏离，写进备注。

**本地现状**：`components/ReadRecordHeatmap.ets:17` `@Prop mode: number = 1`（0 = 次数 / 1 = 时长），两处调用点（`pages/ProfileSubPages.ets:4284`、`pages/ReadRecordOverviewPage.ets:492`）都**恒传 `mode: 1`**，没有任何切换 UI。

**改法**：

7.1.1 `ReadRecordsPage` 加 `@State heatmapMode: number = 0;`（**默认 0 = 次数，对齐上游默认 `HeatmapMode.COUNT`**）。

7.1.2 `ReadRecordCalendarSheet`（`:4270`）的标题行加一个切换按钮：

```ets
Row() {
  Text('阅读热力图').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
  // 两档切换：次数 / 时长。上游是 MediumToggleButton（图标随选中态换），
  // 本地用同一个 AppGlyph 位置换图标 + 文案，语义等价。
  Row() {
    AppGlyph({
      name: this.heatmapMode === 1 ? 'accessTime' : 'list',
      glyphSize: 18,
      tint: this.themeColorAccent
    })
    Text(this.heatmapMode === 1 ? '按时长' : '按次数').fontSize(13).fontColor(this.themeColorAccent).margin({ left: 4 })
  }
  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
  .backgroundColor(this.themeColorSurfaceTertiary)
  .borderRadius(16)
  .onClick(() => { this.heatmapMode = this.heatmapMode === 1 ? 0 : 1; })
  Text('关闭').fontSize(14).fontColor(this.themeColorAccent).margin({ left: 12 })
    .onClick(() => this.showCalendarSheet = false)
}.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 14 })
```

7.1.3 调用点把 `mode: 1` 改成 `mode: this.heatmapMode`（`pages/ProfileSubPages.ets:4284`）。

7.1.4 `getSummaryDuration()` 那个「阅读总成就」卡上的入口（`:4046` 那行 `.onClick(() => this.showCalendarSheet = true)`）不用改。

**总览页的那个热力图不改**（`pages/ReadRecordOverviewPage.ets:492` 保持 `mode: 1`）。理由：上游总览页的热力图（`ReadRecordOverviewScreen.kt:300-310`）是跨书合并、**不可点、也没有切换**。本地注释 `// 跨书热力图：时长模式、不可点` 已经写对了。

#### 7.2 显示模式持久化（D11）

**上游**：`ReadRecordViewModel.kt:73-79` 读 `READ_RECORD_DISPLAY_MODE`，`runCatching { DisplayMode.valueOf(saved) }.getOrDefault(DisplayMode.AGGREGATE)`；`:222-227` `setDisplayMode` 写回 `mode.name`（存的是枚举名字符串 `AGGREGATE` / `TIMELINE` / `LATEST`）。键在 `LocalPreferences.kt:57`，键名字面量 `readRecordDisplayMode`。

**本地现状**：`@State displayMode: number = 0`（`pages/ProfileSubPages.ets:3459`），**`readRecordDisplayMode` 全仓零命中**，每次进页面都是汇总视图。

**改法**：

7.2.1 在 `data/ReadRecordRepository.ets` 加常量与两个方法（照同一个文件里 `loadSkipDeleteConfirm :817` / `setSkipDeleteConfirm :828` 的写法，用同一个 preferences 文件 `legado_read_records`）：

```ets
/** 显示模式键。值与上游一致：存枚举名字符串，不存数字，便于备份互通。 */
private static readonly displayModeKey: string = 'readRecordDisplayMode';

static async loadDisplayMode(context: Context): Promise<string> {
  try {
    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
    const value = await store.get(ReadRecordRepository.displayModeKey, 'AGGREGATE');
    const text = value as string;
    // 上游 runCatching { valueOf(saved) }.getOrDefault(AGGREGATE)：非法值一律回落汇总
    if (text === 'AGGREGATE' || text === 'TIMELINE' || text === 'LATEST') { return text; }
    return 'AGGREGATE';
  } catch (_) {
    return 'AGGREGATE';
  }
}

static async setDisplayMode(context: Context, mode: string): Promise<void> {
  try {
    const store = await preferences.getPreferences(context, ReadRecordRepository.preferenceName);
    await store.put(ReadRecordRepository.displayModeKey, mode);
    await store.flush();
  } catch (_) {}
}
```

7.2.2 `ReadRecordsPage` 加 `aboutToAppear()` 读回：

```ets
aboutToAppear(): void {
  const context = this.hostContext();
  if (context === undefined) { return; }
  ReadRecordRepository.loadDisplayMode(context).then((mode: string) => {
    this.displayMode = mode === 'TIMELINE' ? 1 : (mode === 'LATEST' ? 2 : 0);
  });
}
```

**注意**：如果该 struct 已经有 `aboutToAppear`（先 grep 确认），把这段并进去而不是新加一个方法。

7.2.3 `cycleDisplayMode()`（`:3503`）写回：

```ets
private cycleDisplayMode(): void {
  this.displayMode = (this.displayMode + 1) % 3;
  this.clearSelection();
  const context = this.hostContext();
  if (context !== undefined) {
    const mode = this.displayMode === 1 ? 'TIMELINE' : (this.displayMode === 2 ? 'LATEST' : 'AGGREGATE');
    ReadRecordRepository.setDisplayMode(context, mode);
  }
}
```

**注意 `clearSelection()`**：上游在切视图时 `selectedItemKeys = emptySet()`（`ReadRecordScreen.kt:329`），本地 `cycleDisplayMode` 当前**没有清选择**——补上。

**不许做的**：

- 不许把 `heatmapMode` 持久化。上游是 `remember`，不落盘。
- 不许把 `displayMode` 存成数字 `0/1/2`。上游存枚举名，备份互通要靠字符串。**虽然这三个键目前在 `BackupConfig.kt` / `Backup.kt` 里零命中**（阅读记录的四个偏好键都不进 backup 的 config.xml，因为 config.xml 只导 `AppConfigStore`（`PreferKey`）的键，而这四个在 `LocalPreferences`），但键名与取值口径仍要与上游一致，将来接通时才不用重做。

**验收**：

1. 打开热力图面板，标题右侧有两档按钮，默认显示「按次数」。
2. 点一下 → 变「按时长」且格子配色跟着变（同样的书，按时长的格子更深）。再点回「按次数」。
3. 关掉面板再打开 → 回到「按次数」（**不持久化，符合上游**）。
4. 切到「时间线视图」→ 退出页面 → 重进 → 仍是时间线视图。切到「最后阅读视图」同理。
5. 杀掉应用重启 → 仍是上次的视图。
6. 多选态下切视图 → 选择被清空、顶栏回到「阅读记录」。

### 批 8：合并预选 + `exceptionCount`（D12、D13）

**为什么合并**：两者都属「修补一个字段/一个默认值」，改动量小，且都在合并/修复这条数据链上。

#### 8.1 合并对话框预选同名候选（D12）

**上游**（`ReadRecordScreen.kt:625-634`）：

```
var selectedMergeKeys by remember(mergeDialogData != null) {
    mutableStateOf(
        mergeDialogData?.let { (targetRecord, candidates) ->
            candidates
                .filter { it.bookName == targetRecord.bookName }
                .map { it.mergeKey() }
                .toSet()
        } ?: emptySet()
    )
}
```

→ **默认预选所有「书名与目标相同」的候选**（这些正是最该合并的：同名不同作者）。

**本地现状**：`openMergeSheetForRecord()`（`pages/ProfileSubPages.ets:3815`）里 `this.mergeSelectedKeys = new Set<string>();` —— **空集起步**。

**改法**：

```ets
this.mergeSelectedKeys = new Set<string>(
  candidates
    .filter((item: ReadRecordSummary) => item.bookName === record.bookName)
    .map((item: ReadRecordSummary) => this.mergeCandidateKey(item))
);
```

**注意**：`mergeCandidateKey(item)` 返回 `${bookName}\u0000${bookAuthor}`（`:3835`），与上游 `mergeKey()` 的 `"$deviceId|$bookName|$bookAuthor"` 字段构成不同但用途相同（都要求唯一）。本地 `deviceId` 恒空，用两个字段足够。

#### 8.2 `exceptionCount`（D13）

**上游**：`ReadRecordRepairReport.kt:8` `val exceptionCount: Int = 0`；在 `repairReadRecordIdentities()`（`ReadRecordRepository.kt:869-928`）里累加——每次 `runCatching { mergeIndependentReadRecordsInto(...) }.onFailure { exceptions++ }`；在修复结果弹窗（`ReadRecordScreen.kt:501-513`）里作为 `read_record_repair_message` 的**第二个参数**（`合并：%1$d，异常：%2$d，字段完全相同的阅读时段记录：%3$d`）。

**本地现状**：`model/ReadRecord.ets` 的 `ReadRecordRepairReport` 只有三字段（`duplicateSessionCount` / `mergedCount` / `normalizedRecordCount`），修复提示是自造句「修复完成：重复 N 条、写法 N 条、派生数据 N 组」。

**改法**：

8.2.1 `model/ReadRecord.ets` 的 `ReadRecordRepairReport` 加一个字段（放在 `mergedCount` 之后，与上游顺序一致）：

```ets
/** 合并过程中抛异常的条数，对应上游 ReadRecordRepairReport.exceptionCount。 */
exceptionCount: number;
```

8.2.2 `data/ReadRecordRepository.ets` 的 `scanIssues`（`:981`）与 `repair`（`:1055`）两个方法返回的对象都要补这个字段。

- `scanIssues`：扫描阶段不合并，`exceptionCount: 0`。
- `repair`：本地合并逻辑里如果有抛异常的地方，累加；没有就写 `0` 并在注释里写明「本地合并全程在单事务内，逐条失败会整体回滚，没有可计的异常条数」。**不许为了凑数编一个变量**。

8.2.3 修复提示文案改成上游格式（`pages/ProfileSubPages.ets:3919` `runRepair`）：

```ets
this.onUnavailableAction(
  `合并：${report.mergedCount}，异常：${report.exceptionCount}，字段完全相同的阅读时段记录：${report.duplicateSessionCount}`
);
```

扫描提示 `runScanIssues`（`:3907`）保持本地三档说法（上游扫描**不弹这个格式的框**，它只是把报告塞进 `repairReport`，由同一个 `AppAlertDialog` 展示——所以本地扫描与修复共用一个格式也符合上游）。为了简单：**扫描也用同一个格式**，但 `mergedCount` 在扫描阶段是「可合并的条数」，语义与上游一致（上游 `scanReadRecordIssues` 返回 `mergedCount = duplicateRecords + duplicateDetails`）。

**不许做的**：

- 不许改 `ReadRecordRepairReport` 的字段名。三个已有字段名与上游逐字一致，动了会牵连 `docs/parity/BOOKSHELF.md:394` 那一行的锚点。
- 不许把 `exceptionCount` 做成永远非零的假数据。

**验收**：

1. 最后阅读视图左滑任一书名 → 合并对话框打开时，**同名不同作者的候选已经勾好**（显示「已选」）。
2. 点「取消」再重新打开 → 仍然是预选状态（不是记住上次勾选，是每次按同名重算）。
3. 动作面板「修复阅读记录」→ 弹框文案是「合并：0，异常：0，字段完全相同的阅读时段记录：0」这种上游三段格式。
4. 扫描同一句格式，数字按实际情况。

## 七、判断为「不做」的五条（理由照抄进备注列）

### D14 操作面板 8 项 vs 上游 6 项 —— 不做

本地多出「清除归属决定」与「阅读总览」两项。

- **「清除归属决定」**：上游这个动作**存在**，但入口不在阅读记录页的动作面板里——它在阅读器（`ui/book/read/ReadBookScreen.kt:181` `onIntent(ReadBookIntent.ClearReadRecordAliasDecisions)`，实现在 `ReadBookViewModel.kt:1052`）。本地把它放进阅读记录页的动作面板，是**多了一个入口，不是多了一个功能**。删掉会让功能变难找（本地阅读器没有这个入口），保留也不会与上游行为冲突。→ **保留，不算差异**。
- **「阅读总览」**：上游总览页（`ReadRecordOverviewScreen.kt`，547 行）的入口是**摘要卡点击**（`onSummaryClick`，`ReadRecordScreen.kt:838`/`:852`），本地摘要卡点击也是打开热力图面板（`:4046`），另给了动作面板一个冗余入口。→ **保留**，因为本地摘要卡同时承担了热力图入口，用户不容易猜到总览页藏在哪。

**结论**：两项都保留，**不在账面记差异**。备注列写：`操作面板比上游多「清除归属决定」「阅读总览」两项，均为本地入口便利调整，非功能差异。`

### D15 总览页顶栏也是手写 Row —— 不做

`pages/ReadRecordOverviewPage.ets:440 build()` 的顶栏同样是手写 Row（`Text('返回')` + 居中标题 + 占位空格）。改它需要动这个 521 行文件的顶层结构，而本批八批都在 `ProfileSubPages.ets` 与两个数据文件上，两者没有共享代码。

**结论**：单独排期，不在本任务书范围。备注列写：`总览页顶栏未换 AppTopBar，与阅读记录页当前写法不一致，单独排期。`

### D16 删除时间线会话：本地删单条 vs 上游删整组 —— 不做

上游 `deleteSession`（`ReadRecordRepository.kt:526-600`）的做法是：按 `startTime.toDateString()` 取出当日同书全部会话，用 20 分钟间隔折叠成若干连续组，**把包含目标会话的整组一起删**（`sessionGroup.forEach { dao.deleteSession(it) }`），并给每个受影响设备算 `legacyReadTimes = (record.readTime - sessionTime).coerceAtLeast(0)`（历史余量）后 `updateReadRecordTotal`。

本地 `deleteSessionById`（`entry/src/main/ets/data/ReadRecordRepository.ets:422`）按五元组删单条，然后 `deleteSessionsAndRebuild`（`:403`）重载全部会话、整表重算派生层。

**为什么不做**：

1. 本地删除后**整表重算**，派生层不会错——上游那套 `legacyReadTimes` 是为了处理「汇总表里有历史时长但没有对应会话行」的旧数据，本地 `restoreFromBackup` 的注释已经写明「仅对没有会话支撑的历史行保留导入值」，机制不同但目的达到了。
2. 但**行为确实不同**：上游删一条 = 删掉整个连续段，本地删一条只删那一条。用户在时间线上看到的是「合并后的整段」（`mergeContinuousSessions`），删掉它之后本地只会少掉那一段里最末一条会话，**合并后的行看起来还在**——这是真实的不一致，但改法不是「照抄上游整组删」，而是「按合并后的段身份删整段」，那要重做时间线的 key 体系（本地用起止时间，上游用 Room 行 id），会牵连批 4 的侧滑与批 5 的文案。
3. 更关键：**用户根本看不到差异**——时间线显示的是合并段，删段后整段消失（因为剩下的会话合并后时长变短但仍在列表里）。要让它真正对齐，必须让「删段 = 删该段内所有会话」。

**结论**：**本批不做**，但要**如实登记为已知缺陷**。加进 `docs/KNOWN-ISSUES.md`，编号 **KI-RR1**，内容：

```
### KI-RR1 时间线删除单条会话后，合并段仍然存在

上游 `ReadRecordRepository.kt:526-600` 的 deleteSession 会把「同书同日、20 分钟间隔内连续的一组会话」整组删除；
本地 data/ReadRecordRepository.ets:422 deleteSessionById 按五元组只删单条，删完整表重算派生层。
现象：时间线里一段合并显示 40 分钟的会话，删除后变成 25 分钟的那一段（只掉了最后一条），而不是整段消失。
影响：不会算错时长（派生层是重算的），但「删掉这个阅读时段」的语义没兑现。
修法：把时间线条目的身份从「首条会话的起止时间」改成「合并段包含的所有会话 id」，删除时整段删除；
      同时要改 isInSelectionMode 的选中集合与 selectionKey 口径，牵连侧滑、批量删除、合并对话框三处。
状态：代码未改，待排期。
```

### D17 章号文案 0 基 vs 1 基 —— 不做（本地口径更好，且已登记）

上游 `chapter_index_format`（`res/values-zh-rCN/strings.xml:2865`）是 `第 %1$d 章`，`ReadRecordScreen.kt:1267` 传 `session.words`——**0 基章号直接代入，不 +1**，所以上游第一章会显示「第 0 章」。

本地 `chapterLabelOf`（`pages/ProfileSubPages.ets:3615`）= `index > 0 ? \`第 ${index + 1} 章\` : ''`，即 1 基、且 0 视为未知留空。本地注释已经写明理由：0 是「第一章」与「未知」共用的值，本地没有别的信息能区分，宁可不说。

**结论**：**保留本地口径**（这是修正上游的 off-by-one，不是偏离）。备注列写：`章号本地 1 基且 0 留空；上游 chapter_index_format 传 0 基会显示「第 0 章」，本地不复刻该缺陷。`

### D18 章名不查 `chapters` 表真实标题 —— 不做

上游 `ReadRecordViewModel.getChapterTitle`（`:316`）→ `BookRepository.getChapterTitle`（`:44`）→ 先 `bookDao.getBook(name, author)` 拿 bookUrl，再 `bookChapterDao.getChapterTitleByUrlAndIndex(bookUrl, chapterIndex)`——**查真实章节标题**，查不到才回落 `chapter_index_format`。

本地固定用「第 N 章」，不查表。本地 `chapterLabelOf` 的注释已给出两条理由：

1. **换过目录的书 `chapterIndex` 对不上当时的标题**——记录存的是当时的章号，目录更新后同一章号可能已是别的章，查出来的标题反而是错的。
2. **每条记录查一次表**——记录一多就是 N 次查询，而列表是全量渲染的。

**结论**：**保留本地口径**，理由成立。备注列写：`章名固定「第 N 章」，不查 chapters 表；换过目录后章号与标题会错位，且 N 条记录 N 次查询。`

## 八、收尾：账面与文档

八批全部做完并逐批上机验收之后，做这三件事（**没做完就不做，不许提前**）。

### 8.1 `docs/parity/BOOKSHELF.md` 的 C 块

C 块（`## C 阅读进度与记录`，`:354` 起，表 41 行）当前 **39 行已接 / 1 行不适用 / 0 行未接**。本批不改状态列（因为本批做的都是「已接行里的行为对齐」，不是「把未接变成已接」）。

要做的是**改差异说明**，四处：

| 表行 | 改什么 |
| --- | --- |
| `阅读记录页顶栏` 对应的行（先 grep 确认是哪行） | 无此行则新增；有则差异说明补「**实现（rNNN）**：顶栏换 AppTopBar」 |
| `汇总视图` / `时间线视图` / `最后阅读视图` 三行 | 差异说明补「**实现（rNNN）**：行内加 44dp 封面、私密书脱敏、sticky 日期头、侧滑删除」 |
| `热力图日历` 那一行 | 差异说明补「**实现（rNNN）**：面板内加次数/时长两档切换（默认次数，不持久化）」 |
| `阅读记录三视图切换` 那一行 | 差异说明补「**实现（rNNN）**：displayMode 落 preferences，键 `readRecordDisplayMode`，值存枚举名」 |

**格式**：照现有写法，在差异说明末尾追加 `；**实现（rNNN）**：<一句话>`。`rNNN` 是这次改动的轮次号，问用户要（不要自己编）。

**行号必须重取**：本任务书里所有 `docs/parity/BOOKSHELF.md` 的行号都是 2026-11-19 的快照。改之前 `grep -n '汇总视图' docs/parity/BOOKSHELF.md` 现取。

### 8.2 `docs/KNOWN-ISSUES.md` 加 KI-RR1

内容见第七章 D16。加在 `KI-REL*` 系列之后（先 `grep -n '^### KI-' docs/KNOWN-ISSUES.md | tail -5` 找位置）。

### 8.3 三份体检必须全过

```
cd N:/HarmonyProjects/legado-with-md3-harmonyos
PYTHONIOENCODING=utf-8 python scripts/parity-rows.py --file BOOKSHELF.md
# 期望：345 {'已接': 276, '未接': 64, '不适用': 5}  —— 数字一个都不许变
PYTHONIOENCODING=utf-8 python scripts/parity-pipes.py
# 期望：OK 所有表格行单元格数与表头一致
PYTHONIOENCODING=utf-8 python scripts/doc-links.py docs
# 期望：OK 所有 md 链接可解析
```

**如果 `parity-rows` 的数字变了**，说明你在改表格时动到了状态列或把某行的竖线切坏了。回到 `git diff` 逐行看。

## 九、禁止清单（违反任何一条，整批作废）

1. **不许写「已完成」「已对齐上游」「已验证」**。用「代码已改、未上机」或「上机看过：<具体场景>」。
2. **不许 `git add -A`**。每批只加你改的那几个文件，写全路径。
3. **不许把没上机看过的写进验收列**。做不完就停在那一批，不要跳着做。
4. **不许动 `pages/Index.ets` 的 `readerSession*` / `ReadRecordRepository.start/touch/commit/discardActive` 那条记账链**。本批八批全部是展示层与偏好层，碰记账链会让「阅读时长算错」变成你的责任。
5. **不许改三张表的结构**。列足够，加列会让备份互通（`readRecord.json` / `readRecordDetail.json` / `readRecordSession.json` 三份）的字段映射全部返工。
6. **不许为了过编译而用 `as any`**（ArkTS 严格模式会报 `arkts-no-any`）。类型不对就去找正确类型，比如 `Book` 的空壳对象要写全必填字段。
7. **不许删任何已有功能**。本地比上游多出的入口（「清除归属决定」「阅读总览」）是便利调整，保留。
8. **不许顺手改 `docs/` 下别人的未提交改动**。开工前 `git status --short` 里 `docs/` 下的 `M` 如果不是你造成的，一律不碰。

## 十、完成态（缺一条都不算完）

1. 八批各自提交，`git log --oneline` 能看到八个提交（不是一个大提交）。
2. 每批都跑过 `bash scripts/build-hap.sh` 且 `BUILD SUCCESSFUL`。
3. 每批都装过包并上机走过该批验收清单的每一条；没走到的条目如实写「未验」。
4. `docs/parity/BOOKSHELF.md` 的四处差异说明已补，`parity-rows` 数字未变。
5. `docs/KNOWN-ISSUES.md` 有 KI-RR1。
6. 三份体检全过。
7. 交付时给出一份报告，逐批写：提交 hash、构建结果、上机验了哪几条、哪几条没验、发现的偏差（包括任务书自己写错的）。
