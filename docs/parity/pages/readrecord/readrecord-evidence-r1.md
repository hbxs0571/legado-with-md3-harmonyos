# readRecord 实现任务 · 证据包 r1

本文件是【实现任务】m00540 的交付证据包。只记录「改了什么 / 复跑命令的输出原文 / 运行时截图与 dumpLayout 节点」，不宣布结论、不裁决、不改判断段结论。

## 口径

- 上游仓库根：`N:\HarmonyProjects\legado-with-MD3`，源码前缀 `app/src/main/java/io/legado/app/`。
- 本地仓库根：`N:\HarmonyProjects\legado-with-md3-harmonyos`，源码前缀 `entry/src/main/ets/`。
- 表格状态更新只落在 `docs/parity/BOOKSHELF.md`（本地仓）；本轮未改上游仓任何文件。
- 行号体系：表格「表行号」= `docs/parity/BOOKSHELF.md` 的文件行号（`nl -ba` 口径，1 起、含空行）；源码行号 = `grep -n` 口径。
- 截图：`N:\HarmonyProjects\tmp\rr_shot_XX.png`（设备原图 1280×2832）；`uitest` 点击坐标一律用原图 1280 宽。
- 布局：`N:\HarmonyProjects\tmp\rr_layout_XX.xml`，**内容是 JSON 不是 XML**，用 `PYTHONIOENCODING=utf-8 python -c` 配 `json.loads` 遍历 `attributes.text` / `attributes.id` / `attributes.bounds` / `attributes.clickable` 提取，不用 grep。
- 命令输出原文统一由 `N:\HarmonyProjects\tmp\rr_collect.sh` 采集到 `N:\HarmonyProjects\tmp\rr_cmds_output.txt`，按 `##### Cx #####` 分段，逐段原样贴进第 1.2 节。
- Windows 大小写不敏感；中文输出用 `PYTHONIOENCODING=utf-8 python x.py > out 2>&1` 再读文件（本机 GBK 会乱码）。
- 本会话未 `git add` / `commit` / `push`；`tmp3/` 是别的会话的，未动。

## 第 0 步 开工基线

任务起点命令 `cd /n/HarmonyProjects/legado-with-md3-harmonyos && git log --oneline -3 && git status --short`，动笔前侦察时实测：

```
$ git log --oneline -3
4564c39 docs(parity): 修 13 处表格行内的裸竖线（列数不一致）
b77a265 docs(parity): 书籍总账与封面总账行号复核（r335）
d2e5b88 docs(parity): 封面结论节补 r334 收口后数字口径（建表 25/39/2 → 57/7/2）
$ git status --short
?? tmp3/
```

收尾时（本轮写证据包前）同一条命令的实测输出见第 8 节：HEAD 已变为 `5fa114d`，`git status --short` 多出别的会话的 ` M AGENTS.md`、` M docs/CODE-CONVENTIONS.md` 与本轮 ` M docs/parity/BOOKSHELF.md`。两侧原文并列摆出，不裁决，别人提交的内容本轮不动不提交。

## 第 1 步 19 行逐行材料

### 1.1 19 行状态总表

复跑命令列是核心 grep（完整命令与输出原文见 1.2）；状态列只写三值。

| 表行号 | 能力 | 状态 | 复跑命令 | 截图文件名 |
| --- | --- | --- | --- | --- |
| :369 | 热力图日历 | 已接 | `grep -n -E 'export struct ReadRecordHeatmap\|heatmap_cell_\|scrollEdge' components/ReadRecordHeatmap.ets` | rr_shot_05.png、rr_shot_06.png |
| :382 | 选择模式批量删除 | 已接 | `grep -n -E 'isInSelectionMode\|清空选择\|项已选\|selectedKeys' pages/ProfileSubPages.ets` | rr_shot_08.png、rr_shot_10.png、rr_shot_09 布局 |
| :383 | 单条记录删除 | 已接 | `grep -n -E '删除这条记录\|本页不再提醒\|以后都不再提醒\|恢复删除确认' pages/ProfileSubPages.ets` | rr_shot_60.png |
| :280 | 菜单·禁用阅读记录 | 已接 | `grep -n -E 'setDisableReadRecord\|禁用阅读记录\|启用阅读记录\|isBookReadRecordDisabled' data/BookRepository.ets pages/BookInfoPage.ets data/ReadRecordRepository.ets` | rr_shot_33.png、rr_shot_34 布局 |
| :307 | 详情页内嵌本书阅读记录面板 | 已接 | `grep -n -E 'readRecordPanelVisible\|累计阅读\|查看全部\|BookReadRecordPanel' pages/BookInfoPage.ets pages/Index.ets` | rr_shot_32.png |
| :377 | 合并同名书籍 | 已接 | `grep -n -E 'loadMergeCandidates\|mergeReadRecords\|合并阅读记录' data/ReadRecordRepository.ets pages/ProfileSubPages.ets` | rr_shot_28.png |
| :378 | 合并候选搜索 | 已接 | `grep -n -E 'getFilteredMergeCandidates\|mergeSearchQuery\|没有可合并的候选\|ReadRecordMergeSheet' pages/ProfileSubPages.ets` | rr_shot_28.png |
| :379 | 未知作者记录归属检查 | 未接 | `grep -n -E 'checkReadRecordAlias\|loadUnknownAuthorRecords\|合并还是保留' pages/Index.ets data/ReadRecordRepository.ets` | （本轮没截到冲突弹窗，见第 7 节） |
| :370 | 阅读时长柱状图 | 已接 | `grep -n -E 'struct ReadTimeBarChartCard\|roundedMaxTime' pages/ReadRecordOverviewPage.ets data/ReadRecordOverview.ets` | rr_shot_12.png |
| :371 | 统计格子 | 已接 | `grep -n -E 'struct StatsGridCard\|阅读时间\|hourMinuteLabel' pages/ReadRecordOverviewPage.ets data/ReadRecordOverview.ets` | rr_shot_12.png |
| :384 | 阅读记录总览页 | 已接 | `grep -n -E 'struct ReadRecordOverviewPage\|READ_RECORD_OVERVIEW\|onOpenOverview' pages/ReadRecordOverviewPage.ets model/Book.ets pages/Index.ets` | rr_shot_12.png |
| :385 | 总览·统计格 | 已接 | `grep -n -E '累计读过\|读完书籍\|在读书籍\|readingBooks\|finishedBooks' pages/ReadRecordOverviewPage.ets` | rr_shot_12.png |
| :386 | 总览·跨书热力图 | 已接 | `grep -n -E 'ReadRecordHeatmap\|阅读热力图\|allReadTimes\|allReadCounts' pages/ReadRecordOverviewPage.ets` | rr_shot_15.png |
| :387 | 总览·阅读时长排行 | 已接 | `grep -n -E 'struct TopReadingListCard\|阅读时长榜\|topBooks' pages/ReadRecordOverviewPage.ets` | rr_shot_15.png |
| :388 | 总览·阅读日历（月历） | 已接 | `grep -n -E 'struct ReadingCalendarCard\|读书日历\|totalCells\|dailyTopBook' pages/ReadRecordOverviewPage.ets` | rr_shot_15.png |
| :394 | 备份写出·三份 readRecord JSON（补登） | 已接 | `grep -n -E 'exportForBackup\|readRecord.json\|readRecordDetail.json\|readRecordSession.json\|words: item.chapterIndex' data/BackupRepository.ets` | rr_shot_41.png、rr_shot_46.png、rr_backup.zip |
| :395 | 备份恢复·三份 readRecord JSON 写库（补登） | 已接 | `grep -n -E 'restoreFromBackup\|pendingSummaries\|pendingDetails\|pendingSessions\|toReadRecord' data/BackupRepository.ets data/ReadRecordRepository.ets` | rr_shot_54.png |
| :396 | 连续会话合并接进时间线（补登） | 已接 | `grep -n -E 'mergeContinuousSessions\|continuousSessionGapMs' data/ReadRecordRepository.ets pages/ProfileSubPages.ets` | rr_shot_25.png |
| :397 | 友好日期接进三视图（补登） | 已接 | `grep -n -E 'formatFriendlyDate' data/ReadRecordRepository.ets pages/ProfileSubPages.ets pages/Index.ets` | rr_shot_03.png、rr_shot_27.png、rr_shot_25.png |

合计 19 行：18 行 `已接`、1 行 `未接`（`:379`，本轮没截到冲突弹窗，见第 7 节）。另有 `:272`（KI-LB3，本任务不碰）与 `:389`（判断段判 `不适用`）不在本轮 19 行内。

### 1.2 逐行「复跑命令 + 命令输出原文 + 运行时截图 + dumpLayout 节点」

#### 表行 :369 热力图日历（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'export struct ReadRecordHeatmap|heatmap_cell_|scrollEdge' components/ReadRecordHeatmap.ets`
- 截图：rr_shot_05.png、rr_shot_06.png
- 命令输出原文（`rr_cmds_output.txt` 的 C1 段）：

```text
$ grep -n -E "export struct ReadRecordHeatmap|heatmap_cell_|scrollEdge(Edge.End)|WeekColumn" entry/src/main/ets/components/ReadRecordHeatmap.ets
9:export struct ReadRecordHeatmap {
157:        .id(`heatmap_cell_${day}`)
164:  private WeekColumn(week: string[]) {
197:              this.WeekColumn(week)
205:        .onAppear(() => { this.heatmapScroller.scrollEdge(Edge.End); })
```

#### 表行 :382 选择模式批量删除（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'isInSelectionMode|清空选择|项已选|selectedKeys' pages/ProfileSubPages.ets`
- 截图：rr_shot_08.png、rr_shot_10.png、rr_shot_09 布局
- 命令输出原文（`rr_cmds_output.txt` 的 C2 段）：

```text
$ grep -n -E "isInSelectionMode|清空选择|项已选|selectedKeys|clearSelection|toggleSelectionKey" entry/src/main/ets/pages/ProfileSubPages.ets
3045:  @State selectedKeys: Set<string> = new Set<string>();
3271:  private isInSelectionMode(): boolean {
3272:    return this.selectedKeys.size > 0;
3275:  private clearSelection(): void {
3276:    this.selectedKeys = new Set<string>();
3281:    const next = new Set<string>(this.selectedKeys);
3283:    this.selectedKeys = next;
3287:  private toggleSelectionKey(key: string): void {
3288:    const next = new Set<string>(this.selectedKeys);
3290:    this.selectedKeys = next;
3295:    if (this.isInSelectionMode()) { this.clearSelection(); return; }
3301:    if (!this.isInSelectionMode()) { return; }
3323:  /** 逐条走批 0 的删除方法，删完清空选择并通知 Index 重读三表。 */
3328:    this.selectedKeys.forEach((key: string) => keys.push(key));
3353:    this.clearSelection();
3520:        if (this.isInSelectionMode()) {
3521:          Text('清空选择').fontSize(13).fontColor(this.themeColorAccent)
3522:            .height(40).padding({ left: 4, right: 4 }).onClick(() => this.clearSelection())
3530:          Text(this.isInSelectionMode() ? `${this.selectedKeys.size} 项已选` : '阅读记录')
3532:          Text(this.isInSelectionMode() ? '点条目切换选中' : this.getModeLabel())
3535:        if (this.isInSelectionMode()) {
3619:                      .backgroundColor(this.selectedKeys.has(this.aggregateKey(detail, dateKey)) ? '#48577D' : Color.Transparent)
3621:                        if (this.isInSelectionMode()) { this.toggleSelectionKey(this.aggregateKey(detail, dateKey)); }
3627:                    `${dateKey}-${detail.bookName}-${detail.bookAuthor}-${this.selectedKeys.has(this.aggregateKey(detail, dateKey))}`)
3647:                      .backgroundColor(this.selectedKeys.has(this.timelineKey(record)) ? '#48577D' : Color.Transparent)
3649:                        if (this.isInSelectionMode()) { this.toggleSelectionKey(this.timelineKey(record)); }
3654:                  }, (record: ReadTimeRecord) => `${record.id}-${this.selectedKeys.has(this.timelineKey(record))}`)
3674:                }.width('calc(100% - 32vp)').padding(16).backgroundColor(this.selectedKeys.has(this.latestKey(record)) ? '#48577D' : (this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))).borderRadius(14)
3677:                    if (this.isInSelectionMode()) { this.toggleSelectionKey(this.latestKey(record)); }
3682:              }, (record: ReadTimeRecord) => `${record.bookId}-${this.selectedKeys.has(this.latestKey(record))}`)
3782:      Text(this.selectedKeys.size === 1 ? '删除这条记录' : `删除 ${this.selectedKeys.size} 条记录`)
3785:      Text(this.selectedKeys.size === 1 ? '确定删除这条阅读记录？删除后不可恢复。' :
3786:        `确定删除选中的 ${this.selectedKeys.size} 条阅读记录？删除后不可恢复。`)
```

#### 表行 :383 单条记录删除（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E '删除这条记录|本页不再提醒|以后都不再提醒|恢复删除确认' pages/ProfileSubPages.ets`
- 截图：rr_shot_60.png
- 命令输出原文（`rr_cmds_output.txt` 的 C3 段）：

```text
$ grep -n -E "删除这条记录|本页不再提醒|以后都不再提醒|恢复删除确认|ReadRecordDeleteConfirmSheet|skipDeleteConfirm" entry/src/main/ets/pages/ProfileSubPages.ets
3048:  /** 删除确认「本页不再提醒」临时档，对应上游 skipDeleteConfirmTemp。 */
3049:  @State skipDeleteConfirmForPage: boolean = false;
3051:  @State skipDeleteConfirm: boolean = false;
3053:  @State skipDeleteConfirmPageDraft: boolean = false;
3054:  @State skipDeleteConfirmLongTermDraft: boolean = false;
3067:        this.skipDeleteConfirm = value;
3302:    if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) {
3306:    this.skipDeleteConfirmPageDraft = false;
3307:    this.skipDeleteConfirmLongTermDraft = false;
3314:    this.skipDeleteConfirmForPage = this.skipDeleteConfirmPageDraft || this.skipDeleteConfirmLongTermDraft;
3315:    if (this.skipDeleteConfirmLongTermDraft) {
3318:      this.skipDeleteConfirm = true;
3357:  /** 动作单「恢复删除确认」：把长期档与临时档都清掉。 */
3361:    this.skipDeleteConfirm = false;
3362:    this.skipDeleteConfirmForPage = false;
3364:    this.onUnavailableAction('已恢复删除确认');
3727:    else if (this.showDeleteConfirm) { this.ReadRecordDeleteConfirmSheet() }
3780:  private ReadRecordDeleteConfirmSheet() {
3782:      Text(this.selectedKeys.size === 1 ? '删除这条记录' : `删除 ${this.selectedKeys.size} 条记录`)
3790:        Text('本页不再提醒').fontSize(13).fontColor(this.themeColorTextSecondary).layoutWeight(1)
3791:        Toggle({ type: ToggleType.Switch, isOn: this.skipDeleteConfirmPageDraft })
3792:          .onChange((value: boolean) => { this.skipDeleteConfirmPageDraft = value; })
3795:        Text('以后都不再提醒').fontSize(13).fontColor(this.themeColorTextSecondary).layoutWeight(1)
3796:        Toggle({ type: ToggleType.Switch, isOn: this.skipDeleteConfirmLongTermDraft })
3797:          .onChange((value: boolean) => { this.skipDeleteConfirmLongTermDraft = value; })
3863:      if (this.skipDeleteConfirm) {
3864:        ReadRecordOptionRow({ icon: 'profileRefresh', title: '恢复删除确认', detail: '删除前重新弹出确认框',
```

#### 表行 :280 菜单·禁用阅读记录（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'setDisableReadRecord|禁用阅读记录|启用阅读记录|isBookReadRecordDisabled' data/BookRepository.ets pages/BookInfoPage.ets data/ReadRecordRepository.ets`
- 截图：rr_shot_33.png、rr_shot_34 布局
- 命令输出原文（`rr_cmds_output.txt` 的 C4 段）：

```text
$ grep -n -E "setDisableReadRecord|disableReadRecord: book.disableReadRecord|禁用阅读记录|启用阅读记录|isBookReadRecordDisabled" entry/src/main/ets/data/BookRepository.ets entry/src/main/ets/pages/BookInfoPage.ets entry/src/main/ets/data/ReadRecordRepository.ets
entry/src/main/ets/data/BookRepository.ets:405:      disableReadRecord: book.disableReadRecord,
entry/src/main/ets/data/BookRepository.ets:1123:  static async setDisableReadRecord(context: Context, bookUrl: string, disabled: boolean): Promise<void> {
entry/src/main/ets/pages/BookInfoPage.ets:275:              label: this.book.disableReadRecord === true ? '启用阅读记录' : '禁用阅读记录',
entry/src/main/ets/data/ReadRecordRepository.ets:456:  static async isBookReadRecordDisabled(context: Context, bookUrl: string): Promise<boolean> {
entry/src/main/ets/data/ReadRecordRepository.ets:564:    if (await ReadRecordRepository.isBookReadRecordDisabled(context, session.bookUrl)) { return false; }
```

#### 表行 :307 详情页内嵌本书阅读记录面板（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'readRecordPanelVisible|累计阅读|查看全部|BookReadRecordPanel' pages/BookInfoPage.ets pages/Index.ets`
- 截图：rr_shot_32.png
- 命令输出原文（`rr_cmds_output.txt` 的 C5 段）：

```text
$ grep -n -E "readRecordPanelVisible|累计阅读|查看全部|BookReadRecordPanel|onLoadBookReadRecord|loadBookReadRecordPanel" entry/src/main/ets/pages/BookInfoPage.ets entry/src/main/ets/pages/Index.ets
entry/src/main/ets/pages/BookInfoPage.ets:10:import { BookReadRecordDay, BookReadRecordPanel, BookReadRecordSession } from '../model/ReadRecord';
entry/src/main/ets/pages/BookInfoPage.ets:40:  onLoadBookReadRecord: (book: Book) => Promise<BookReadRecordPanel> =
entry/src/main/ets/pages/BookInfoPage.ets:41:    async (_book: Book): Promise<BookReadRecordPanel> => {
entry/src/main/ets/pages/BookInfoPage.ets:42:      const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
entry/src/main/ets/pages/BookInfoPage.ets:71:  @State readRecordPanelVisible: boolean = false;
entry/src/main/ets/pages/BookInfoPage.ets:72:  @State readRecordPanel: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
entry/src/main/ets/pages/BookInfoPage.ets:152:    this.readRecordPanel = await this.onLoadBookReadRecord(this.book);
entry/src/main/ets/pages/BookInfoPage.ets:153:    this.readRecordPanelVisible = true;
entry/src/main/ets/pages/BookInfoPage.ets:458:      if (this.readRecordPanelVisible) {
entry/src/main/ets/pages/BookInfoPage.ets:461:            .onClick(() => this.readRecordPanelVisible = false)
entry/src/main/ets/pages/BookInfoPage.ets:466:                .onClick(() => this.readRecordPanelVisible = false)
entry/src/main/ets/pages/BookInfoPage.ets:469:              Text('累计阅读').fontSize(13).fontColor(this.themeColorTextSecondary)
entry/src/main/ets/pages/BookInfoPage.ets:507:            Text('查看全部').fontSize(14).fontColor('#B9C6FF').textAlign(TextAlign.Center)
entry/src/main/ets/pages/BookInfoPage.ets:510:                this.readRecordPanelVisible = false;
entry/src/main/ets/pages/Index.ets:150:import { BookReadRecordDay, BookReadRecordPanel, BookReadRecordSession, ReadRecordDetail, ReadRecordSummary, ReadTimeRecord } from '../model/ReadRecord';
entry/src/main/ets/pages/Index.ets:729:  private async loadBookReadRecordPanel(book: Book): Promise<BookReadRecordPanel> {
entry/src/main/ets/pages/Index.ets:730:    const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
entry/src/main/ets/pages/Index.ets:753:    const panel: BookReadRecordPanel = {
entry/src/main/ets/pages/Index.ets:6859:          onLoadBookReadRecord: (book: Book) => this.loadBookReadRecordPanel(book),
```

#### 表行 :377 合并同名书籍（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'loadMergeCandidates|mergeReadRecords|合并阅读记录' data/ReadRecordRepository.ets pages/ProfileSubPages.ets`
- 截图：rr_shot_28.png
- 命令输出原文（`rr_cmds_output.txt` 的 C6 段）：

```text
$ grep -n -E "loadMergeCandidates|mergeReadRecords|合并阅读记录|confirmMerge" entry/src/main/ets/data/ReadRecordRepository.ets entry/src/main/ets/pages/ProfileSubPages.ets
entry/src/main/ets/data/ReadRecordRepository.ets:828:  static async loadMergeCandidates(context: Context, target: ReadRecordSummary): Promise<ReadRecordSummary[]> {
entry/src/main/ets/data/ReadRecordRepository.ets:838:  static async mergeReadRecords(context: Context, target: ReadRecordSummary,
entry/src/main/ets/pages/ProfileSubPages.ets:3379:    const candidates = await ReadRecordRepository.loadMergeCandidates(context, target);
entry/src/main/ets/pages/ProfileSubPages.ets:3406:  private async confirmMerge(): Promise<void> {
entry/src/main/ets/pages/ProfileSubPages.ets:3413:    await ReadRecordRepository.mergeReadRecords(context, target, sources);
entry/src/main/ets/pages/ProfileSubPages.ets:3733:  /** 合并阅读记录：顶部搜索、候选多选、无候选提示。 */
entry/src/main/ets/pages/ProfileSubPages.ets:3737:      Text('合并阅读记录').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
entry/src/main/ets/pages/ProfileSubPages.ets:3773:          .onClick(() => { this.confirmMerge(); })
```

#### 表行 :378 合并候选搜索（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'getFilteredMergeCandidates|mergeSearchQuery|没有可合并的候选|ReadRecordMergeSheet' pages/ProfileSubPages.ets`
- 截图：rr_shot_28.png
- 命令输出原文（`rr_cmds_output.txt` 的 C7 段）：

```text
$ grep -n -E "getFilteredMergeCandidates|mergeSearchQuery|没有可合并的候选|按书名或作者搜索候选|ReadRecordMergeSheet" entry/src/main/ets/pages/ProfileSubPages.ets
3060:  @State mergeSearchQuery: string = '';
3383:    this.mergeSearchQuery = '';
3392:  private getFilteredMergeCandidates(): ReadRecordSummary[] {
3393:    const query = this.mergeSearchQuery.trim();
3726:    if (this.showMergeSheet) { this.ReadRecordMergeSheet() }
3735:  private ReadRecordMergeSheet() {
3742:      TextInput({ text: this.mergeSearchQuery, placeholder: '按书名或作者搜索候选' })
3744:        .onChange((value: string) => { this.mergeSearchQuery = value; })
3745:      if (this.getFilteredMergeCandidates().length === 0) {
3746:        Text('没有可合并的候选').fontSize(14).fontColor(this.themeColorTextTertiary)
3751:            ForEach(this.getFilteredMergeCandidates(), (item: ReadRecordSummary) => {
```

#### 表行 :379 未知作者记录归属检查（未接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'checkReadRecordAlias|loadUnknownAuthorRecords|合并还是保留' pages/Index.ets data/ReadRecordRepository.ets`
- 截图：（本轮没截到冲突弹窗，见第 7 节）
- 命令输出原文（`rr_cmds_output.txt` 的 C8 段）：

```text
$ grep -n -E "checkReadRecordAlias|loadUnknownAuthorRecords|合并还是保留|askReadRecordAlias|aliasKey" entry/src/main/ets/pages/Index.ets entry/src/main/ets/data/ReadRecordRepository.ets
entry/src/main/ets/pages/Index.ets:5913:  private checkReadRecordAlias(book: Book): void {
entry/src/main/ets/pages/Index.ets:5916:    ReadRecordRepository.loadUnknownAuthorRecords(context, book.title).then(
entry/src/main/ets/pages/Index.ets:5919:        const key = ReadRecordRepository.aliasKey(book.title, book.author);
entry/src/main/ets/pages/Index.ets:5935:        const merge = await this.askReadRecordAlias(book.title, ReadRecordRepository.formatDuration(totalMs));
entry/src/main/ets/pages/Index.ets:5948:  /** 「合并还是保留」弹窗；选完由 checkReadRecordAlias 记住决定。 */
entry/src/main/ets/pages/Index.ets:5949:  private askReadRecordAlias(bookTitle: string, totalLabel: string): Promise<boolean> {
entry/src/main/ets/pages/Index.ets:5952:        title: '合并还是保留',
entry/src/main/ets/pages/Index.ets:5962:    this.checkReadRecordAlias(book);
entry/src/main/ets/data/ReadRecordRepository.ets:862:  static async loadUnknownAuthorRecords(context: Context, bookName: string): Promise<ReadRecordSummary[]> {
entry/src/main/ets/data/ReadRecordRepository.ets:869:  static aliasKey(bookName: string, author: string): string {
```

#### 表行 :370 阅读时长柱状图（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'struct ReadTimeBarChartCard|roundedMaxTime' pages/ReadRecordOverviewPage.ets data/ReadRecordOverview.ets`
- 截图：rr_shot_12.png
- 命令输出原文（`rr_cmds_output.txt` 的 C9 段）：

```text
$ grep -n -E "struct ReadTimeBarChartCard|roundedMaxTime|barHeight|阅读时长" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:20:  roundedMaxTime,
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:44:struct ReadTimeBarChartCard {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:58:    return roundedMaxTime(this.data);
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:97:      Text('阅读时长').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:178:/** 阅读时长榜：最多 10 条，前三名序号用主色，整行可点跳书。 */
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:196:      Text('阅读时长榜').fontSize(16).fontWeight(FontWeight.Medium)
entry/src/main/ets/data/ReadRecordOverview.ets:141:export function roundedMaxTime(data: DailyTimePoint[]): number {
```

#### 表行 :371 统计格子（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'struct StatsGridCard|阅读时间|hourMinuteLabel' pages/ReadRecordOverviewPage.ets data/ReadRecordOverview.ets`
- 截图：rr_shot_12.png
- 命令输出原文（`rr_cmds_output.txt` 的 C10 段）：

```text
$ grep -n -E "struct StatsGridCard|阅读时间|hourMinuteLabel|阅读天数" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:19:  hourMinuteLabel,
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:102:          Text(hourMinuteLabel(this.maxTime())).fontSize(10).fontColor(this.themeColorTextTertiary)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:133:struct StatsGridCard {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:146:      { label: '阅读时间', value: hourMinuteLabel(this.totalTime) },
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:147:      { label: '阅读天数', value: `${this.readingDays}天` },
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:213:            Text(hourMinuteLabel(item.readTime)).fontSize(11).fontColor(this.themeColorAccent)
entry/src/main/ets/data/ReadRecordOverview.ets:5: * 周期范围、阅读时间、天数、书本数、排行、柱状图数据、热力图数据都在这里算。
entry/src/main/ets/data/ReadRecordOverview.ets:126:/** 统计格「阅读时间」文案：只到分钟，对应上游 hourMinuteDuration + 三个 format 字符串。 */
entry/src/main/ets/data/ReadRecordOverview.ets:127:export function hourMinuteLabel(millis: number): string {
```

#### 表行 :384 阅读记录总览页（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'struct ReadRecordOverviewPage|READ_RECORD_OVERVIEW|onOpenOverview' pages/ReadRecordOverviewPage.ets model/Book.ets pages/Index.ets`
- 截图：rr_shot_12.png
- 命令输出原文（`rr_cmds_output.txt` 的 C11 段）：

```text
$ grep -n -E "struct ReadRecordOverviewPage|READ_RECORD_OVERVIEW|onOpenOverview|ReadRecordOverviewPage" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/model/Book.ets entry/src/main/ets/pages/Index.ets entry/src/main/ets/pages/ProfileSubPages.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:335:export struct ReadRecordOverviewPage {
entry/src/main/ets/model/Book.ets:158:  READ_RECORD_OVERVIEW = 'readRecordOverview',
entry/src/main/ets/pages/Index.ets:20:import { ReadRecordOverviewPage } from './ReadRecordOverviewPage';
entry/src/main/ets/pages/Index.ets:7633:            onOpenOverview: () => this.openProfileDetail(ProfileRoute.READ_RECORD_OVERVIEW),
entry/src/main/ets/pages/Index.ets:7639:        } else if (this.profileSubpage === ProfileRoute.READ_RECORD_OVERVIEW) {
entry/src/main/ets/pages/Index.ets:7640:          ReadRecordOverviewPage({
entry/src/main/ets/pages/ProfileSubPages.ets:3029:  onOpenOverview: () => void = () => {};
entry/src/main/ets/pages/ProfileSubPages.ets:3870:        onSelect: (): void => { this.showActionsSheet = false; this.onOpenOverview(); } })
```

#### 表行 :385 总览·统计格（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E '累计读过|读完书籍|在读书籍|readingBooks|finishedBooks' pages/ReadRecordOverviewPage.ets`
- 截图：rr_shot_12.png
- 命令输出原文（`rr_cmds_output.txt` 的 C12 段）：

```text
$ grep -n -E "累计读过|读完书籍|在读书籍|阅读数据|readingBooks|finishedBooks" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:141:  @Prop finishedBooks: number = 0;
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:142:  @Prop readingBooks: number = 0;
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:148:      { label: '累计读过', value: `${this.totalBooks}本` },
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:149:      { label: '读完书籍', value: `${this.finishedBooks}本` },
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:150:      { label: '在读书籍', value: `${this.readingBooks}本` }
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:165:      Text('阅读数据').fontSize(16).fontWeight(FontWeight.Medium)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:485:            finishedBooks: this.overview().finishedBooks,
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:486:            readingBooks: this.overview().readingBooks
entry/src/main/ets/data/ReadRecordOverview.ets:42:  finishedBooks: number;
entry/src/main/ets/data/ReadRecordOverview.ets:43:  readingBooks: number;
entry/src/main/ets/data/ReadRecordOverview.ets:192:  let readingBooks = 0;
entry/src/main/ets/data/ReadRecordOverview.ets:193:  let finishedBooks = 0;
entry/src/main/ets/data/ReadRecordOverview.ets:195:    if (shelfKeys.has(key)) { readingBooks += 1; }
entry/src/main/ets/data/ReadRecordOverview.ets:199:      finishedBooks += 1;
entry/src/main/ets/data/ReadRecordOverview.ets:260:    finishedBooks: finishedBooks,
entry/src/main/ets/data/ReadRecordOverview.ets:261:    readingBooks: readingBooks,
```

#### 表行 :386 总览·跨书热力图（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'ReadRecordHeatmap|阅读热力图|allReadTimes|allReadCounts' pages/ReadRecordOverviewPage.ets`
- 截图：rr_shot_15.png
- 命令输出原文（`rr_cmds_output.txt` 的 C13 段）：

```text
$ grep -n -E "ReadRecordHeatmap|阅读热力图|allReadTimes|allReadCounts" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:12:import { ReadRecordHeatmap } from '../components/ReadRecordHeatmap';
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:490:            Text('阅读热力图').fontSize(16).fontWeight(FontWeight.Medium)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:492:            ReadRecordHeatmap({
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:493:              dailyReadCounts: this.overview().allReadCounts,
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:494:              dailyReadTimes: this.overview().allReadTimes,
entry/src/main/ets/data/ReadRecordOverview.ets:48:  allReadTimes: Map<string, number>;
entry/src/main/ets/data/ReadRecordOverview.ets:49:  allReadCounts: Map<string, number>;
entry/src/main/ets/data/ReadRecordOverview.ets:221:  const allReadTimes: Map<string, number> = new Map<string, number>();
entry/src/main/ets/data/ReadRecordOverview.ets:222:  const allReadCounts: Map<string, number> = new Map<string, number>();
entry/src/main/ets/data/ReadRecordOverview.ets:225:    allReadTimes.set(item.date, (allReadTimes.get(item.date) ?? 0) + item.readTime);
entry/src/main/ets/data/ReadRecordOverview.ets:226:    allReadCounts.set(item.date, (allReadCounts.get(item.date) ?? 0) + 1);
entry/src/main/ets/data/ReadRecordOverview.ets:265:    allReadTimes: allReadTimes,
entry/src/main/ets/data/ReadRecordOverview.ets:266:    allReadCounts: allReadCounts
```

#### 表行 :387 总览·阅读时长排行（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'struct TopReadingListCard|阅读时长榜|topBooks' pages/ReadRecordOverviewPage.ets`
- 截图：rr_shot_15.png
- 命令输出原文（`rr_cmds_output.txt` 的 C14 段）：

```text
$ grep -n -E "struct TopReadingListCard|阅读时长榜|topBooks" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:178:/** 阅读时长榜：最多 10 条，前三名序号用主色，整行可点跳书。 */
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:180:struct TopReadingListCard {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:185:  @Prop topBooks: ReadBookRanking[] = [];
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:196:      Text('阅读时长榜').fontSize(16).fontWeight(FontWeight.Medium)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:198:      ForEach(this.topBooks, (item: ReadBookRanking, index: number) => {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:501:          if (this.overview().topBooks.length > 0) {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:503:              topBooks: this.overview().topBooks,
entry/src/main/ets/data/ReadRecordOverview.ets:45:  topBooks: ReadBookRanking[];
entry/src/main/ets/data/ReadRecordOverview.ets:203:  const topBooks: ReadBookRanking[] = [];
entry/src/main/ets/data/ReadRecordOverview.ets:206:    topBooks.push({ bookName: parts[0], bookAuthor: parts[1], readTime: time });
entry/src/main/ets/data/ReadRecordOverview.ets:208:  topBooks.sort((left: ReadBookRanking, right: ReadBookRanking) => right.readTime - left.readTime);
entry/src/main/ets/data/ReadRecordOverview.ets:263:    topBooks: topBooks.slice(0, 10),
```

#### 表行 :388 总览·阅读日历（月历）（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'struct ReadingCalendarCard|读书日历|totalCells|dailyTopBook' pages/ReadRecordOverviewPage.ets`
- 截图：rr_shot_15.png
- 命令输出原文（`rr_cmds_output.txt` 的 C15 段）：

```text
$ grep -n -E "struct ReadingCalendarCard|读书日历|totalCells|dailyTopBook" entry/src/main/ets/pages/ReadRecordOverviewPage.ets entry/src/main/ets/data/ReadRecordOverview.ets
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:5: * 周期选择器 → 日期导航 → 柱状图 → 统计格 → 跨书热力图 → 时长榜 → 读书日历。
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:227:/** 读书日历：当月按周铺格，有当日最多阅读的书时铺封面，不可点。 */
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:229:struct ReadingCalendarCard {
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:237:  @Prop dailyTopBook: Map<string, string> = new Map<string, string>();
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:288:    const bookKey = this.dailyTopBook.get(dateKey);
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:297:      Text('读书日历').fontSize(16).fontWeight(FontWeight.Medium)
entry/src/main/ets/pages/ReadRecordOverviewPage.ets:510:            dailyTopBook: this.overview().dailyTopBook,
entry/src/main/ets/data/ReadRecordOverview.ets:47:  dailyTopBook: Map<string, string>;
entry/src/main/ets/data/ReadRecordOverview.ets:211:  const dailyTopBook: Map<string, string> = new Map<string, string>();
entry/src/main/ets/data/ReadRecordOverview.ets:217:      dailyTopBook.set(item.date, `${item.bookName}\u0000${item.bookAuthor}`);
entry/src/main/ets/data/ReadRecordOverview.ets:264:    dailyTopBook: dailyTopBook,
```

#### 表行 :394 备份写出·三份 readRecord JSON（补登）（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'exportForBackup|readRecord.json|readRecordDetail.json|readRecordSession.json|words: item.chapterIndex' data/BackupRepository.ets`
- 截图：rr_shot_41.png、rr_shot_46.png、rr_backup.zip
- 命令输出原文（`rr_cmds_output.txt` 的 C16 段）：

```text
$ grep -n -E "exportForBackup|readRecord.json|readRecordDetail.json|readRecordSession.json|words: item.chapterIndex" entry/src/main/ets/data/BackupRepository.ets
40:/** 上游 readRecordSession.json 的字段：words 对应本地 chapterIndex。 */
416:    'rssSources.json', 'rssStar.json', 'replaceRule.json', 'readRecord.json',
417:    'readRecordDetail.json', 'readRecordSession.json', 'searchHistory.json', 'sourceSub.json',
440:    { key: 'readRecord', title: '阅读记录与会话', files: ['readRecord.json', 'readRecordDetail.json', 'readRecordSession.json'] },
700:        const snapshot = await ReadRecordRepository.exportForBackup(context);
701:        BackupRepository.writeTextFile(`${stagingDirectory}/readRecord.json`,
703:        BackupRepository.writeTextFile(`${stagingDirectory}/readRecordDetail.json`,
710:            words: item.chapterIndex
714:        BackupRepository.writeTextFile(`${stagingDirectory}/readRecordSession.json`,
1153:      if (entry.name === 'readRecord.json' || entry.name === 'readRecordDetail.json' ||
1154:        entry.name === 'readRecordSession.json') {
1161:        if (entry.name === 'readRecord.json') {
1163:        } else if (entry.name === 'readRecordDetail.json') {
2276:  /** 上游 readRecord.json 逐字段转成本地 ReadRecordSummary。 */
2293:  /** 上游 readRecordDetail.json 逐字段转成本地 ReadRecordDetail。 */
2313:  /** 上游 readRecordSession.json 的 words 改名成本地 chapterIndex。 */
```

#### 表行 :395 备份恢复·三份 readRecord JSON 写库（补登）（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'restoreFromBackup|pendingSummaries|pendingDetails|pendingSessions|toReadRecord' data/BackupRepository.ets data/ReadRecordRepository.ets`
- 截图：rr_shot_54.png
- 命令输出原文（`rr_cmds_output.txt` 的 C17 段）：

```text
$ grep -n -E "restoreFromBackup|pendingSummaries|pendingDetails|pendingSessions|toReadRecord|readRecordSession.json" entry/src/main/ets/data/BackupRepository.ets entry/src/main/ets/data/ReadRecordRepository.ets
entry/src/main/ets/data/BackupRepository.ets:1020:    let pendingSummaries: ReadRecordSummary[] | undefined = undefined;
entry/src/main/ets/data/BackupRepository.ets:1021:    let pendingDetails: ReadRecordDetail[] | undefined = undefined;
entry/src/main/ets/data/BackupRepository.ets:1022:    let pendingSessions: ReadRecordSession[] | undefined = undefined;
entry/src/main/ets/data/BackupRepository.ets:1162:          pendingSummaries = BackupRepository.toReadRecordSummaries(parsed);
entry/src/main/ets/data/BackupRepository.ets:1164:          pendingDetails = BackupRepository.toReadRecordDetails(parsed);
entry/src/main/ets/data/BackupRepository.ets:1166:          pendingSessions = BackupRepository.toReadRecordSessions(parsed);
entry/src/main/ets/data/BackupRepository.ets:1177:    if (pendingSummaries !== undefined || pendingDetails !== undefined || pendingSessions !== undefined) {
entry/src/main/ets/data/BackupRepository.ets:1178:      await ReadRecordRepository.restoreFromBackup(context,
entry/src/main/ets/data/BackupRepository.ets:1179:        pendingSummaries ?? [], pendingDetails ?? [], pendingSessions ?? []);
entry/src/main/ets/data/BackupRepository.ets:2277:  private static toReadRecordSummaries(rows: Object[]): ReadRecordSummary[] {
entry/src/main/ets/data/BackupRepository.ets:2294:  private static toReadRecordDetails(rows: Object[]): ReadRecordDetail[] {
entry/src/main/ets/data/BackupRepository.ets:2314:  private static toReadRecordSessions(rows: Object[]): ReadRecordSession[] {
entry/src/main/ets/data/ReadRecordRepository.ets:1069:  static async restoreFromBackup(
```

#### 表行 :396 连续会话合并接进时间线（补登）（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'mergeContinuousSessions|continuousSessionGapMs' data/ReadRecordRepository.ets pages/ProfileSubPages.ets`
- 截图：rr_shot_25.png
- 命令输出原文（`rr_cmds_output.txt` 的 C18 段）：

```text
$ grep -n -E "mergeContinuousSessions|continuousSessionGapMs" entry/src/main/ets/data/ReadRecordRepository.ets entry/src/main/ets/pages/ProfileSubPages.ets
entry/src/main/ets/data/ReadRecordRepository.ets:97:  static readonly continuousSessionGapMs: number = 20 * 60 * 1000;
entry/src/main/ets/data/ReadRecordRepository.ets:318:   * 合并相邻的同书会话，对应上游 mergeContinuousSessions。
entry/src/main/ets/data/ReadRecordRepository.ets:319:   * 只看相邻两条，间隔不超过 continuousSessionGapMs 就延长上一条的结束时间。
entry/src/main/ets/data/ReadRecordRepository.ets:321:  static mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[] {
entry/src/main/ets/data/ReadRecordRepository.ets:327:        (current.startTime - last.endTime) <= ReadRecordRepository.continuousSessionGapMs) {
entry/src/main/ets/pages/ProfileSubPages.ets:3163:    // mergeContinuousSessions 要求输入按 startTime 升序；this.records 原是 endTime 倒序。
entry/src/main/ets/pages/ProfileSubPages.ets:3165:    const merged = ReadRecordRepository.mergeContinuousSessions(sessions);
```

#### 表行 :397 友好日期接进三视图（补登）（已接）

- 复跑命令（在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行）：`grep -n -E 'formatFriendlyDate' data/ReadRecordRepository.ets pages/ProfileSubPages.ets pages/Index.ets`
- 截图：rr_shot_03.png、rr_shot_27.png、rr_shot_25.png
- 命令输出原文（`rr_cmds_output.txt` 的 C19 段）：

```text
$ grep -n -E "formatFriendlyDate" entry/src/main/ets/data/ReadRecordRepository.ets entry/src/main/ets/pages/ProfileSubPages.ets entry/src/main/ets/pages/Index.ets
entry/src/main/ets/data/ReadRecordRepository.ets:337:  static formatFriendlyDate(dateKey: string): string {
entry/src/main/ets/pages/ProfileSubPages.ets:3575:          Text(`只看 ${ReadRecordRepository.formatFriendlyDate(this.selectedDateKey)} 的记录`)
entry/src/main/ets/pages/ProfileSubPages.ets:3604:                    Text(ReadRecordRepository.formatFriendlyDate(dateKey)).fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary)
entry/src/main/ets/pages/ProfileSubPages.ets:3634:                  Text(ReadRecordRepository.formatFriendlyDate(dateKey)).fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary)
entry/src/main/ets/pages/ProfileSubPages.ets:3672:                  Text(`最后阅读 ${ReadRecordRepository.formatFriendlyDate(this.getDateKey(record.endTime))} ${this.formatRecordDate(record.endTime).substring(11)}`)
entry/src/main/ets/pages/ProfileSubPages.ets:3820:          Text(`只看 ${ReadRecordRepository.formatFriendlyDate(this.selectedDateKey)}`)
entry/src/main/ets/pages/Index.ets:749:        ? ReadRecordRepository.formatFriendlyDate(ReadRecordRepository.toDateKey(group[0].startTime)) : '';
```

## 第 2 步 三视图改造前后各一张图

本轮 F4 改的是「搜索键只过滤时间线，汇总与最后阅读不受搜索影响」。**改造前基线截图本轮未采集**（开工时页面已是改后状态，未留改造前屏幕），此处如实写明，不补造。改造后三视图各一张：

| 视图 | 截图 | dumpLayout | 节点文字（摘录） |
| --- | --- | --- | --- |
| 汇总视图 | `rr_shot_03.png` | `rr_layout_03.xml` | `阅读记录`/`汇总视图`/`阅读总成就`/`3 本书`/`10小时52分钟10秒`/`今天`/`昨天`/`2天前` + 三本书名 + 四段时长 |
| 时间线视图 | `rr_shot_25.png` | `rr_layout_25.xml` | `时间线视图`/`今天`/`昨天` 日期头 + `00:01`/`22:59`/`22:23` 等 HH:mm + `1小时37分钟28秒` 等四段时长 |
| 最后阅读视图 | `rr_shot_27.png` | `rr_layout_27.xml` | `最后阅读视图`/`3小时24分钟22秒`/`合并`/`最后阅读 今天 01:38` |

汇总视图日期头节点（`rr_layout_03.xml`，证明批 5 友好日期）：

```text
  - '汇总视图' bounds=[185,200][382,257] clickable=false
  - '阅读总成就' bounds=[500,553][780,619] clickable=false
  - '今天' bounds=[112,883][218,945] clickable=false
  - '昨天' bounds=[112,1283][218,1345] clickable=false
  - '2天前' bounds=[112,2107][248,2169] clickable=false
```

时间线视图节点（`rr_layout_25.xml`）：

```text
  - '时间线视图' bounds=[185,200][431,257] clickable=false
  - '今天' bounds=[56,613][1224,773] clickable=false
  - '昨天' bounds=[56,1079][1224,1239] clickable=false
```

## 第 3 步 热力图一张图 + dumpLayout 格子节点

- 截图：`rr_shot_05.png`（主线热力图：蓝色深浅格子 + 周网格 + `少(时长)`/`多(时长)` 图例 + `11月` 月标签 + 周一/三/五 周标签）。
- 按日过滤：`rr_shot_06.png` / `rr_layout_06.xml`，点蓝格后出现 `只看 昨天 的记录` + `查看全部`，列表只剩当天分组。
- 格子 id 形如 `heatmap_cell_YYYY-MM-DD`，按周列排布（不是 42 格月历）。

`rr_layout_05.xml` 里的 `heatmap_cell_` 节点（摘录，证明周列网格）：

```text
  - id=`heatmap_cell_2026-10-04` bounds=[462,1514][518,1570] text=''
  - id=`heatmap_cell_2026-10-05` bounds=[532,1094][588,1150] text=''
  - id=`heatmap_cell_2026-10-06` bounds=[532,1164][588,1220] text=''
  - id=`heatmap_cell_2026-10-07` bounds=[532,1234][588,1290] text=''
  - id=`heatmap_cell_2026-10-08` bounds=[532,1304][588,1360] text=''
  - id=`heatmap_cell_2026-10-09` bounds=[532,1374][588,1430] text=''
  - id=`heatmap_cell_2026-10-10` bounds=[532,1444][588,1500] text=''
  - id=`heatmap_cell_2026-10-11` bounds=[532,1514][588,1570] text=''
  - id=`heatmap_cell_2026-10-12` bounds=[602,1094][658,1150] text=''
  - id=`heatmap_cell_2026-10-13` bounds=[602,1164][658,1220] text=''
  - id=`heatmap_cell_2026-10-14` bounds=[602,1234][658,1290] text=''
  - id=`heatmap_cell_2026-10-15` bounds=[602,1304][658,1360] text=''
  - id=`heatmap_cell_2026-10-16` bounds=[602,1374][658,1430] text=''
  - id=`heatmap_cell_2026-10-17` bounds=[602,1444][658,1500] text=''
  - id=`heatmap_cell_2026-10-18` bounds=[602,1514][658,1570] text=''
  - id=`heatmap_cell_2026-10-19` bounds=[672,1094][728,1150] text=''
  - id=`heatmap_cell_2026-10-20` bounds=[672,1164][728,1220] text=''
  - id=`heatmap_cell_2026-10-21` bounds=[672,1234][728,1290] text=''
  - id=`heatmap_cell_2026-10-22` bounds=[672,1304][728,1360] text=''
  - id=`heatmap_cell_2026-10-23` bounds=[672,1374][728,1430] text=''
  - id=`heatmap_cell_2026-10-24` bounds=[672,1444][728,1500] text=''
  - id=`heatmap_cell_2026-10-25` bounds=[672,1514][728,1570] text=''
  - id=`heatmap_cell_2026-10-26` bounds=[742,1094][798,1150] text=''
  - id=`heatmap_cell_2026-10-27` bounds=[742,1164][798,1220] text=''
```

图例与月标签节点：

```text
  - '11月' bounds=[742,1010][798,1094] clickable=false
  - '少(时长)' bounds=[646,1640][788,1685] clickable=false
  - '多(时长)' bounds=[1082,1640][1224,1685] clickable=false
  - '点格子只看当天，再点「查看全部」恢复' bounds=[0,1727][1280,1776] clickable=false
```

按日过滤节点（`rr_layout_06.xml`）：

```text
  - '只看 昨天 的记录' bounds=[105,311][992,364] clickable=false
  - '查看全部' bounds=[992,311][1175,364] clickable=true
  - '昨天' bounds=[112,1358][218,1420] clickable=false
```

## 第 4 步 总览页五块各一张图

| 总览分区 | 表行号 | 截图 | dumpLayout | 节点文字（摘录） |
| --- | --- | --- | --- | --- |
| 阅读时长柱状图 | :370 | `rr_shot_12.png` | `rr_layout_12.xml` | `阅读时长`/`2小时`（柱顶轴标）/`0`/`6` |
| 统计格五格 | :371 / :385 | `rr_shot_12.png` | `rr_layout_12.xml` | `阅读数据`/`阅读时间 1小时25分钟`/`阅读天数 1天`/`累计读过 1本`/`读完书籍 0本`/`在读书籍 1本` |
| 跨书热力图 | :386 | `rr_shot_15.png` | `rr_layout_15.xml` | `阅读热力图`/`11月`/`少(时长)`/`多(时长)` |
| 阅读时长排行 | :387 | `rr_shot_15.png` | `rr_layout_15.xml` | `阅读时长榜`/`1`/`1小时25分钟`/`失明的她遇上盗神的我`/`本地 TXT` |
| 读书日历（月历） | :388 | `rr_shot_15.png` | `rr_layout_15.xml` | `读书日历`/`日 一 二 三 四 五 六`/日号 `1`..`7` |

总览页上半节点（`rr_layout_12.xml`，周期选择器五档 + 统计格）：

```text
  - '阅读总览' bounds=[155,178][1126,252] clickable=false
  - '2026年11月6日' bounds=[196,441][1084,498] clickable=false
  - '阅读时长' bounds=[91,615][1189,681] clickable=false
  - '阅读数据' bounds=[91,1444][1189,1510] clickable=false
  - '阅读时间' bounds=[112,1566][267,1611] clickable=false
  - '阅读天数' bounds=[665,1566][820,1611] clickable=false
  - '累计读过' bounds=[112,1754][267,1799] clickable=false
  - '读完书籍' bounds=[665,1754][820,1799] clickable=false
  - '在读书籍' bounds=[112,1942][267,1987] clickable=false
```

总览页下半节点（`rr_layout_15.xml`，热力图 / 排行 / 月历）：

```text
  - '阅读热力图' bounds=[91,985][1189,1051] clickable=false
  - '少(时长)' bounds=[555,1716][697,1761] clickable=false
  - '多(时长)' bounds=[991,1716][1133,1761] clickable=false
  - '阅读时长榜' bounds=[91,1901][1189,1967] clickable=false
  - '失明的她遇上盗神的我' bounds=[350,2089][841,2146] clickable=false
  - '读书日历' bounds=[91,2373][1189,2439] clickable=false
```

总览页滚动方式：`uitest uiInput swipe 640 1900 640 700 1000`（起点 2400 太靠下会触发手势条跳书架）。

## 第 5 步 备份三 JSON 前 10 行原文 + 恢复后三表行数对比

### 5.1 拿到 ZIP 的方式

备份 UI：force-stop 重启 → tab5 我的 `(1152,2630)` → 设置 `(280,2244)` → 备份与恢复 `(250,1902)` → 滚到下半 → 备份 `(290,1540)` → 备份到本地 `(250,1274)` → picker 右上勾号 `(1157,267)` 保存 `backup2026-11-06.zip`。

ZIP 用 `hdc file recv` 直取：

```bash
HDC="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"
MSYS_NO_PATHCONV=1 "$HDC" -t 127.0.0.1:5555 file recv \
  "/storage/media/100/local/files/Docs/Documents/backup2026-11-06.zip" \
  "N:\HarmonyProjects\tmp\rr_backup.zip"
# FileTransfer finish, Size:12920, File count = 1
```

ZIP 内 14 个根条目（与恢复预览 `识别 14 个根条目` 一致）：`txtTocRule.json`、`readRecordDetail.json`、`bookmark.json`、`readRecordSession.json`、`config.xml`、`bookGroup.json`、`readRecord.json`、`bookMarking.json`、`readConfig.json`、`bookshelf.json`、`themeConfig.json`、`replaceRule.json`、`shareReadConfig.json`、`highlightRule.json`。

### 5.2 三份 JSON 前 10 行原文

用 `PYTHONIOENCODING=utf-8 python` 读 `rr_backup.zip` 内三文件，`json.loads` 后逐条 `json.dumps(ensure_ascii=False)` 换行展开（原文件是单行紧凑 JSON，逐条展开便于逐行读）：

```text
===== readRecord.json（共 3 条；下列为前 10 条逐条原文）=====
 1  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "readTime": 12262470, "lastRead": 1793900309033}
 2  {"deviceId": "", "bookName": "古神？这分明是白发兽耳小萝莉", "bookAuthor": "尚简", "readTime": 2985499, "lastRead": 1793890612157}
 3  {"deviceId": "", "bookName": "titleonly-test", "bookAuthor": "本地 TXT", "readTime": 23946937, "lastRead": 1793811887589}

===== readRecordDetail.json（共 5 条；下列为前 10 条逐条原文）=====
 1  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "date": "2026-11-06", "readTime": 5165828, "readWords": 492, "firstReadTime": 1793894400000, "lastReadTime": 1793900309033}
 2  {"deviceId": "", "bookName": "titleonly-test", "bookAuthor": "本地 TXT", "date": "2026-11-05", "readTime": 3887059, "readWords": 0, "firstReadTime": 1793808000000, "lastReadTime": 1793811887589}
 3  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "date": "2026-11-05", "readTime": 7096642, "readWords": 431, "firstReadTime": 1793843982731, "lastReadTime": 1793894400000}
 4  {"deviceId": "", "bookName": "古神？这分明是白发兽耳小萝莉", "bookAuthor": "尚简", "date": "2026-11-05", "readTime": 2985499, "readWords": 1191, "firstReadTime": 1793844042431, "lastReadTime": 1793890612157}
 5  {"deviceId": "", "bookName": "titleonly-test", "bookAuthor": "本地 TXT", "date": "2026-11-04", "readTime": 20059878, "readWords": 10, "firstReadTime": 1793787018737, "lastReadTime": 1793808000000}

===== readRecordSession.json（共 320 条；下列为前 10 条逐条原文）=====
 1  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793900244575, "endTime": 1793900309033, "words": 12}
 2  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793899382266, "endTime": 1793899502278, "words": 12}
 3  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793899262229, "endTime": 1793899382251, "words": 12}
 4  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793899112205, "endTime": 1793899262211, "words": 12}
 5  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898992174, "endTime": 1793899112185, "words": 12}
 6  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898872142, "endTime": 1793898992154, "words": 12}
 7  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898752099, "endTime": 1793898872125, "words": 12}
 8  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898602098, "endTime": 1793898752082, "words": 12}
 9  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898482022, "endTime": 1793898602054, "words": 12}
10  {"deviceId": "", "bookName": "失明的她遇上盗神的我", "bookAuthor": "本地 TXT", "bookUrl": "local-37971da15fa5d1af", "startTime": 1793898361994, "endTime": 1793898482006, "words": 12}
```

字段名核对（并列事实）：`readRecordSession.json` 的会话里是 `words`（上游列名），本地 `model/ReadRecord.ets` 的会话字段叫 `chapterIndex`——写出侧 `BackupRepository.ets` 用 `words: item.chapterIndex` 改名，见 C16 段命令输出。

### 5.3 恢复后三表行数对比

恢复 UI：从本地恢复 → picker 选 `backup2026-11-06.zip` → `rr_layout_52.xml` 预览 `识别 14 个根条目；书架 3 本，其中本地书籍 3 本` 且列出 `readRecordDetail.json 5 条`、`readRecordSession.json 320 条`、`readRecord.json 3 条` → 点「导入此 ZIP」`(900,1928)` → `rr_shot_54.png` / `rr_layout_54.xml` 显示 `导入完成：保留 14 个 Android 条目；更新 0 本已有正文书籍的进度，并创建 0 本缺正文书目；清理 0 本重复书目；TXT 目录规则覆盖 27 条。`。

数据库基线（`hdc file recv /data/app/el2/100/database/io.legado.harmony/entry/rdb/legado.db`，Windows Python `sqlite3`）：

```text
恢复前 {'readRecord': 3, 'readRecordDetail': 5, 'readRecordSession': 320}
恢复后 {'readRecord': 3, 'readRecordDetail': 5, 'readRecordSession': 320}
```

恢复前后三表行数一致（幂等恢复，无丢失、无重复插入）。恢复前后数据库文件均 1019904 字节。

恢复预览节点（`rr_layout_52.xml`）：

```text
  - '识别 14 个根条目；书架 3 本，其中本地书籍 3 本' bounds=[128,1865][1153,2005] clickable=false
  - '27 条' bounds=[1070,2193][1172,2242] clickable=false
  - 'readRecordDetail.json' bounds=[108,2276][1094,2325] clickable=false
  - '5 条' bounds=[1094,2276][1172,2325] clickable=false
  - '0 条' bounds=[1094,2359][1172,2408] clickable=false
  - 'readRecordSession.json' bounds=[108,2442][1046,2491] clickable=false
  - '320 条' bounds=[1046,2442][1172,2491] clickable=false
  - '112 条' bounds=[1046,2525][1172,2574] clickable=false
  - '0 条' bounds=[1094,2608][1172,2657] clickable=false
  - 'readRecord.json' bounds=[108,2691][1094,2734] clickable=false
  - '3 条' bounds=[1094,2691][1172,2734] clickable=false
```

恢复完成节点（`rr_layout_54.xml`）：

```text
  - '导入完成：保留 14 个 Android 条目；更新 0 本已有正文书籍的进度，并创建 0 本缺正文书目；清理 0 本重复书目；TXT 目录规则覆盖 27 条。' bounds=[56,360][1224,487] clickable=false
  - '已恢复的 Android 数据壳' bounds=[325,581][955,647] clickable=false
  - 'readRecordDetail.json' bounds=[108,994][1094,1043] clickable=false
  - 'readRecordSession.json' bounds=[108,1160][1046,1209] clickable=false
  - 'readRecord.json' bounds=[108,1409][1094,1458] clickable=false
```

## 第 6 步 构建与 rr_rows.py 复核

### 6.1 最终构建

```bash
cd /n/HarmonyProjects/legado-with-md3-harmonyos && bash scripts/build-hap.sh 2>&1 | tail -3
```

```text
> hvigor WARN: No signingConfig found for product default
> hvigor BUILD SUCCESSFUL in 2 s 252 ms
33 tasks in total: 15 executed, 18 up-to-date
```

六批各自构建记录（均为 `BUILD SUCCESSFUL`）：批 0 `1 min 11 s 486 ms`、批 1a `34 s 22 ms`、批 1b `1 min 1 s 279 ms`、批 2 `1 min 18 s 321 ms`、批 3 `50 s 337 ms`、批 4 `29 s 150 ms`、批 5 `31 s 345 ms`。

### 6.2 rr_rows.py 复核（表格状态更新后）

```bash
cd /n/HarmonyProjects && PYTHONIOENCODING=utf-8 python tmp/rr_rows.py > tmp/rr_rows_r1.out 2>&1
```

```text
:272	B 书籍详情页与元数据	未接	顶栏更多菜单（18 项）
:279	B 书籍详情页与元数据	已接	菜单·阅读记录
:280	B 书籍详情页与元数据	已接	菜单·禁用阅读记录
:306	B 书籍详情页与元数据	已接	动作卡·阅读记录入口
:307	B 书籍详情页与元数据	已接	详情页内嵌本书阅读记录面板
:359	C 阅读进度与记录	已接	阅读进度写入
:365	C 阅读进度与记录	已接	汇总视图
:366	C 阅读进度与记录	已接	时间线视图
:367	C 阅读进度与记录	已接	最后阅读视图
:368	C 阅读进度与记录	已接	阅读总成就
:369	C 阅读进度与记录	已接	热力图日历
:370	C 阅读进度与记录	已接	阅读时长柱状图
:371	C 阅读进度与记录	已接	统计格子
:372	C 阅读进度与记录	已接	扫描问题
:373	C 阅读进度与记录	已接	修复记录
:374	C 阅读进度与记录	已接	清空阅读记录
:377	C 阅读进度与记录	已接	合并同名书籍
:378	C 阅读进度与记录	已接	合并候选搜索
:379	C 阅读进度与记录	未接	未知作者记录归属检查
:382	C 阅读进度与记录	已接	选择模式批量删除
:383	C 阅读进度与记录	已接	单条记录删除
:384	C 阅读进度与记录	已接	阅读记录总览页
:385	C 阅读进度与记录	已接	总览·统计格
:386	C 阅读进度与记录	已接	总览·跨书热力图
:387	C 阅读进度与记录	已接	总览·阅读时长排行
:388	C 阅读进度与记录	已接	总览·阅读日历（月历）
:389	C 阅读进度与记录	不适用	总览·日历日详情
:393	C 阅读进度与记录	已接	详情页进度条
:394	C 阅读进度与记录	已接	备份写出·三份 readRecord JSON
:395	C 阅读进度与记录	已接	备份恢复·三份 readRecord JSON 写库
:396	C 阅读进度与记录	已接	连续会话合并接进时间线
:397	C 阅读进度与记录	已接	友好日期接进三视图
```

计数：B 块 5 行（4 `已接` / 1 `未接` = `:272` KI-LB3 不动）；C 块 27 行（25 `已接` / 1 `未接` = `:379` / 1 `不适用` = `:389`）。合计 32 行 = 原 28 行 + 补登 4 行。

## 第 7 步 留「未接」的行与本轮没拿到的材料

### 7.1 `:379` 未知作者记录归属检查 —— 状态留 `未接`

- 代码已落地：`Index.ets` 的 `checkReadRecordAlias` / `askReadRecordAlias`、`ReadRecordRepository.ets` 的 `loadUnknownAuthorRecords` / `aliasKey` / `loadAliasDecision` / `saveAliasDecision`（见 C8 段命令输出原文）。
- 卡在哪：本轮没有在设备库里构造「同书名、作者为空」的旧记录，也没有截到 `合并还是保留` 冲突弹窗。按任务硬约束「没截到图的行状态必须留 `未接`」，表格 `:379` 保持 `未接`，不因为代码存在就改状态。
- 可复跑命令（代码存在性）：见 1.2 节 C8 段。

### 7.2 其它没拿到 / 失败尝试（并列事实，不裁决）

- 单条删除确认框：先在最后阅读视图长按 `(400,1170)` 穿透打开了阅读器（`rr_shot_29.png` 是阅读器正文），未拿到；后改走「汇总视图长按进选择模式 → 点删除」拿到单条确认框 `rr_shot_60.png` / `rr_layout_60.xml`（`删除这条记录`/`确定删除这条阅读记录？删除后不可恢复。`/两档 Toggle）。
- 三视图「改造前」基线截图：本轮开工即改后状态，未采集，第 2 节已如实写明。
- 备份 ZIP 的三份 JSON 原文：最初在 `find /data` / hmdfs 路径下取不到（应用沙箱 `cacheDir` 与 `/data/app/el2/100/base/io.legado.harmony/cache/` 不是同一视图，`/storage/media/100` 与 `/mnt/data/100/cloud` 均 `Permission denied`）；后改从 picker 保存的 `/storage/media/100/local/files/Docs/Documents/backup2026-11-06.zip` 用 `file recv` 直取成功（第 5 节）。
- 起初抓恢复预览时 `rr_layout_50.xml`/`rr_layout_51.xml` 只是备份页状态（无预览、无 staging），后下滑取到 `rr_layout_52.xml` 的条目清单。

## 第 8 步 收尾复核

### 8.1 git 状态（写证据包前实测）

```text
$ git log --oneline -1
5fa114d fix(reader): 页脚搬进画布绘制，正文不再被 ArkUI 页脚节点压缩
$ git status --short
 M AGENTS.md
 M docs/CODE-CONVENTIONS.md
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

本轮 ` M docs/parity/BOOKSHELF.md` 是表格状态更新（只改做完的行 + 补登 4 行）；` M AGENTS.md`、` M docs/CODE-CONVENTIONS.md` 是别的会话的，不动不提交；` M entry/src/main/ets/...` 9 个文件与 3 个 `??` 新文件是本轮代码改动，`?? tmp3/` 是别的会话的。

### 8.2 设置项复原

- 单条删除确认框已点「取消」`(369,2664)`，选择模式已点「清空选择」`(143,192)` 退出，最后 `aa force-stop io.legado.harmony` + `aa start -a EntryAbility -b io.legado.harmony` 重启回书架，`rr_layout_61.xml` 无残留选择态。
- 「禁用阅读记录」动作卡在 `rr_shot_33.png`/`rr_shot_34.xml` 验证后已点回 `禁用阅读记录`（未留在「已禁用」测试取值）。
- 本轮未改任何阅读器字号、主题色、备份排除项等设置。

### 8.3 交付物清单

- 代码：`entry/src/main/ets/` 下 9 个改动文件 + 3 个新增文件（`components/ReadRecordHeatmap.ets`、`data/ReadRecordOverview.ets`、`pages/ReadRecordOverviewPage.ets`）。
- 证据包：`N:\HarmonyProjects\tmp\readrecord-evidence-r1.md`（本文件）。
- 素材：`tmp/rr_cmds_output.txt`（19 段命令输出）、`tmp/rr_json_head.out`（三 JSON 前 10 行）、`tmp/rr_backup.zip`（导出 ZIP）、`tmp/rr_legado_before.db` / `tmp/rr_legado_after.db`（恢复前后数据库）、`tmp/rr_shot_*.png`、`tmp/rr_layout_*.xml`、`tmp/rr_rows_r1.out`。
- 表格状态更新：`docs/parity/BOOKSHELF.md`，复核脚本 `PYTHONIOENCODING=utf-8 python tmp/rr_rows.py`。
