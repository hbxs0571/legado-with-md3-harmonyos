# 书架布局（bookshelfLayout）40 行「要接」验收

## 开工基线（本轮实测）

- `git log --oneline -3`：
  `06851b1 docs: 分工由四段改回三段，验收改为硬约束且不指定由谁跑` /
  `30ce2d4 feat(bookshelf): 补列表详情总开关 showBookIntro 并对齐上游列表卡片（r333）` /
  `f4014ff docs(bookshelf): 改掉 ZIP 表里与状态值混淆的措辞`
- `git status --short`：仅 `?? tmp3/`
- HAP `entry/build/default/outputs/default/entry-default-unsigned.hap`：12213571 字节，mtime `2026-11-05 09:36:28.484604400 +0800`
- 设备 `127.0.0.1:5555` 在线，`snapshot_display` 宽 1280 高 2832

## 输入与执行方式

- 完成态 = `docs/parity/ZIP-BOOKSHELF-LAYOUT.md` 备注列含 `**要接**` 的 40 行，每行「验收方式」列原文照抄，逐行导出在 `N:/HarmonyProjects/tmp/sl-shots/acc2-40-rows.txt`（290 行）。表头 `:38` 八列，列序 上游能力 / 上游位置 / 本地位置 / 状态 / 差异说明 / 验收方式 / 备注 / ZIP 类别。当前状态 已接 38 行、未接 2 行（`:145`、`:198`）。
- 按「验收方式」列是否含可跑命令分类：A 类 35 行（`40 44 45 46 48 49 51 60 65 80 81 100 105 109 110 112 120 122 136 137 138 139 140 141 142 143 144 145 166 179 181 186 189 198 206`），B 类 5 行（`57 58 59 64 98`）。分类脚本与结果 `N:/HarmonyProjects/tmp/sl-shots/acc2-classify.txt`。
- A 类：40 行「验收方式」+「差异说明」两列所有反引号命令原样复跑，共 38 条，cwd = `N:/HarmonyProjects/legado-with-md3-harmonyos`，用 `bash -c` 跑，逐条记 EXIT / stdout / stderr。原始输出全文 `N:/HarmonyProjects/tmp/sl-shots/acc2-cmd-raw.txt`（546 行）：38 条全部 `EXIT: 0`、无一条命中 0。
- B 类：按任务书序列自己装包（`file send` → `bm install -r -p` → `aa force-stop io.legado.harmony` → `aa start -a EntryAbility -b io.legado.harmony`），自己 `uitest dumpLayout` 与 `snapshot_display` 拍图，文件名 `N:/HarmonyProjects/tmp/sl-shots/accept-*.json` / `accept-*.jpeg`，未复用 `tmp/sl-shots/` 下旧图当证据；每条做完把设备改回默认值再下一条。完成态点名的 `b2-restart.json` 亲自核过 Toggle 节点（`N:/HarmonyProjects/tmp/sl-shots/acc2-b2-check.txt`）。

## 逐行结论

| 表行号 | 结论 | 依据 |
| --- | --- | --- |
| 40 | 成立 | 复跑 `grep -n "value: 2, label: '文件夹'" entry/src/main/ets/model/BookshelfLayout.ets` → EXIT:0，stdout 1 行 `101:  { value: 2, label: '文件夹' }`；原始输出 `acc2-cmd-raw.txt:6-12`。 |
| 44 | 成立 | 复跑 `grep -n "activeFolderLayoutMode" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `603:  private activeFolderLayoutMode(): number {`、`626:    const mode = this.activeFolderLayoutMode();`；原始输出 `acc2-cmd-raw.txt:14-21`。 |
| 45 | 成立 | 复跑 `grep -n "activeFolderGridColumns" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `609:  private activeFolderGridColumns(): number {`、`627:    const configured = mode === 1 ? this.activeFolderGridColumns() : this.activeFolderListColumns();`；原始输出 `acc2-cmd-raw.txt:23-30`。 |
| 46 | 成立 | 复跑 `grep -n "activeFolderListColumns" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `615:  private activeFolderListColumns(): number {`、`627:    const configured = mode === 1 ? this.activeFolderGridColumns() : this.activeFolderListColumns();`；原始输出 `acc2-cmd-raw.txt:32-39`。 |
| 48 | 成立 | 复跑 `grep -n "BOOKSHELF_GROUP_LIST_STYLE_OPTIONS" entry/src/main/ets/model/BookshelfLayout.ets` → EXIT:0，stdout 1 行 `123:export const BOOKSHELF_GROUP_LIST_STYLE_OPTIONS: BookshelfLayoutOption[] = [`；原始输出 `acc2-cmd-raw.txt:41-47`。 |
| 49 | 成立 | 复跑命令（含 `\|` 正则，原文见附一 `acc2-cmd-raw.txt:49-59`）→ EXIT:0，stdout 5 行 `28`/`29`/`35`/`54`/`67`：`28:  /** 取前 coverCount 本作预览封面… */`、`29:  private previewBooks(): Book[] {`、`35:  private emptySlots(): number[] {`、`54:          ForEach(this.previewBooks(), (book: Book) => {`、`67:          ForEach(this.emptySlots(), (index: number) => {`。 |
| 51 | 成立 | 复跑 `grep -n bookshelfGridLayout entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 4 行 `909`/`910`/`1244`/`1254`（`1244: if (this.layout.bookshelfGridLayout === 1)`、`1254: if (this.layout.bookshelfGridLayout === 0)`）；原始输出 `acc2-cmd-raw.txt:61-70`。网格三态屏幕现象另见 B 类 `:98` 自拍图。 |
| 57 | 成立 | 自己装包上设备：`accept-57-typed.json` 读回 `type='TextInput' text='#3A5BA0' bounds=[839,1546][1224,1686]`；`accept-57-applied2.json` 面板关闭、落盘 `bookshelfCardColor" value="-12952672.000000`；切浅色后 `accept-57-light-grid.jpeg`（自拍图）三个卡片底色变蓝，PIL 采样 `(60,1300)`/`(100,1300)`/`(60,1350)`/`(900,1300)` 均 `(58,91,160)` = `#3A5BA0`；`accept-57-restart-panel.json` 重启后读回 `type='TextInput' text='#3A5BA0' bounds=[839,1631][1224,1771]`。 |
| 58 | 成立 | 自己装包上设备：`accept-58-typed.json` 读回 `type='TextInput' text='#7A2E4B' bounds=[839,1546][1224,1686]`；落盘 `bookshelfCardColorDark" value="-8769973.000000`（0xff7a2e4b）；按完成态做 `aa force-stop` 重进后 `accept-58-restart.jpeg`（自拍图）卡片底色紫红，PIL 采样 `(60,1300)`/`(100,1300)`/`(60,1350)`/`(900,1300)` 均 `(122,46,74)` = `#7A2E4B`，落盘仍 `-8769973`。提交后未重进的 `accept-58-applied.jpeg` 同点采样 `(17,18,23)`。 |
| 59 | 成立 | 自己装包上设备：`accept-59-base.json` 基线 3 个作者行 `text='尚简' [28,1312][417,1371]`、`text='本地 TXT' [445,1312][834,1371]`、`text='本地 TXT' [863,1259][1252,1318]`；`accept-59-compact.json`(85658B)/`.jpeg`(145355B)（自拍图）开「精简详情」后只剩封面+书名（`titleonly-test [863,1192][1252,1259]`）、作者行消失，落盘 `bookshelfLayoutCompact" value="true`；重启后 `accept-59-restart-panel.json` 读回「精简详情」Text `[56,1455][253,1512]` + Toggle `[1092,1476][1218,1546] checked=true`。亲自核完成态点名的 `b2-restart.json`：含「精简详情」Text `[56,1136][253,1193]`，同 y 带 Toggle `[1092,1157][1218,1227] checked=true` 存在（`acc2-b2-check.txt`）。 |
| 60 | 成立 | 复跑 `grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 1 行 `1179:                        displayWidth: this.layout.bookshelfListCoverWidth,`；原始输出 `acc2-cmd-raw.txt:72-78`。 |
| 64 | 成立 | 自己装包上设备：切列表模式落盘 `bookshelfLayoutPortrait" value="0.000000`；打开「显示更多信息」后 `accept-64-list-details.json`(96548B)/`.jpeg`(269392B)（自拍图）出现 `text='第一章　风起于青萍之末' bounds=[350,2412][1238,2457]`；关「显示最新章节」后 `accept-64-toggle-off.json` 读回 Toggle `[1092,2344][1218,2414] checked=false`、落盘 `bookshelfShowLatestChapter" value="false`，`accept-64-no-details.json`(96350B)/`.jpeg`(259118B)（自拍图）同区只剩 `text='titleonly-test' bounds=[350,2308][1238,2361]`，章节行消失（`acc2-64-nodes.txt`）。 |
| 65 | 未查到 | 复跑 `grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `142`/`1195`/`1218`（`1195: Text(book.description ?? '')`、`1218: Text(book.description ?? '')`）；原始输出 `acc2-cmd-raw.txt:80-88`。验收方式原文写「关『（列表模式）显示简介』后 … **样本书 `titleonly-test` 的 `description` 为空，简介开关的可见效果在本机样本上得不到视觉证据**」，现象无法被观察到。 |
| 80 | 成立 | 复跑 `grep -n -e priorityGesture -e bookshelfSearchActionDirectToSearch entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 6 行 `1015`/`1016`/`1080`/`1087`/`1088`/`1281`（`1080: if (this.layout.bookshelfSearchActionDirectToSearch) {`、`1087: .priorityGesture(LongPressGesture({ duration: 500 })…`）；原始输出 `acc2-cmd-raw.txt:90-101`。 |
| 81 | 成立 | 复跑 `grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 5 行 `433`/`536`/`1021`/`1162`/`1290`（`1290: .layoutWeight(1).scrollBar(this.layout.showBookshelfFastScroller ? BarState.On : BarState.Off)`）；原始输出 `acc2-cmd-raw.txt:103-112`。亲自核完成态点名的 `b2-restart.json`：「显示快速滚动条」Text 同 y 带 Toggle `[1092,2637][1218,2707] checked=true` 存在（`acc2-b2-check.txt`）。 |
| 98 | 成立 | 自己装包上设备：标准 `accept-base` / `accept-98-standard-back.json`(86880B)/`.jpeg`(148760B) 封面下方 3 书名 + 3 作者；紧凑 `accept-98-compact.json`(84902B)/`.jpeg`(138778B)（自拍图）仅 3 个书名 Text 白字叠封面内、作者行消失；仅封面 `accept-98-coveronly.json`(82804B)/`.jpeg`(127802B)（自拍图）全无书名/作者、只角标 `1378`/`427`/`3`；恢复标准落盘 `bookshelfGridLayout" value="0.000000`。 |
| 100 | 成立 | 复跑 `grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 1 行 `1179:                        displayWidth: this.layout.bookshelfListCoverWidth,`；原始输出 `acc2-cmd-raw.txt:115-121`。 |
| 105 | 成立 | 复跑 `grep -n cardBackgroundColor entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `689:  private cardBackgroundColor(): ResourceColor {`、`1272:                .backgroundColor(this.cardBackgroundColor())`；原始输出 `acc2-cmd-raw.txt:123-130`。日/夜两色屏幕现象另见 B 类 `:57`/`:58` 自拍图。 |
| 109 | 成立 | 复跑命令（含 `\|` 正则，原文见附一 `acc2-cmd-raw.txt:132-140`）→ EXIT:0，stdout 5 行 `51`/`77`/`78`/`79`/`86`：`51:      if (this.listStyle === 2) {`、`77:              compact: this.listStyle === 1,`、`78:              displayWidth: this.listStyle === 1 ? 40 : 62,`、`79:              displayHeight: this.listStyle === 1 ? 56 : 87,`、`86:            Text(this.listStyle === 1 ? '紧凑列表' : '分组')…`。 |
| 110 | 成立 | 复跑 `grep -n "emptySlots" entry/src/main/ets/components/BookGroupCard.ets` → EXIT:0，stdout 2 行 `35:  private emptySlots(): number[] {`、`67:          ForEach(this.emptySlots(), (index: number) => {`；原始输出 `acc2-cmd-raw.txt:144-151`。 |
| 112 | 未查到 | 复跑 `grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `142`/`1195`/`1218`；原始输出 `acc2-cmd-raw.txt:153-161`。验收方式原文写「代码落点已核，**样本书简介为空导致 `b4-list-default.png` 无简介段可见**」，现象无法被观察到。 |
| 120 | 成立 | 复跑 `grep -n 'book.lastChapter' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `142`/`1204`（`1204:                          Text(book.lastChapter)`）；原始输出 `acc2-cmd-raw.txt:163-170`。屏幕现象另见 B 类 `:64` 自拍图。 |
| 122 | 成立 | 复跑 `grep -n bookshelfLayoutCompact entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 4 行 `570`/`990`/`991`/`1262`（`570: return this.activeLayoutMode() === 0 && !this.layout.bookshelfLayoutCompact && this.layout.showBookIntro;`、`1262: if (!this.layout.bookshelfLayoutCompact) {`）；原始输出 `acc2-cmd-raw.txt:172-181`。屏幕现象另见 B 类 `:59` 自拍图。 |
| 136 | 成立 | 复跑命令（含 `\|` 正则，原文见附一 `acc2-cmd-raw.txt:183-195`）→ EXIT:0，stdout 7 行 `585`/`899`/`900`/`907`/`914`/`941`/`960`：`585:  private activeDraftLayoutMode(): number {`、`899:          this.LayoutMenuRow('布局模式', this.isLandscape ? '横屏下的书架呈现方式' : '竖屏下的书架呈现方式',` … |
| 137 | 成立 | 复跑命令（含 `\|` 正则，原文见附一 `acc2-cmd-raw.txt:197-208`）→ EXIT:0，stdout 6 行 `557`/`559`/`593`/`638`/`649`/`920`：`557:  private activeGridColumns(): number {`、`559:      ? this.layout.bookshelfLayoutGridLandscape : this.layout.bookshelfLayoutGridPortrait;`、`920:                    draft.bookshelfLayoutGridLandscape = Math.max(1, Math.min(15, …))`。 |
| 138 | 成立 | 复跑命令（含 `\|` 正则，原文见附一 `acc2-cmd-raw.txt:210-221`）→ EXIT:0，stdout 6 行 `563`/`565`/`599`/`638`/`649`/`932`：`563:  private activeListColumns(): number {`、`565:      ? this.layout.bookshelfLayoutListLandscape : this.layout.bookshelfLayoutListPortrait;`、`932:                    draft.bookshelfLayoutListLandscape = Math.max(1, Math.min(5, …))`。 |
| 139 | 成立 | 复跑 `grep -n "bookshelfFolderLayoutModePortrait" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `605`/`839`/`840`；原始输出 `acc2-cmd-raw.txt:223-231`。 |
| 140 | 成立 | 复跑 `grep -n "folderColumnsTemplate" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 2 行 `625:  private folderColumnsTemplate(): string {`、`1159:        .columnsTemplate(this.folderColumnsTemplate())`；原始输出 `acc2-cmd-raw.txt:233-240`。 |
| 141 | 成立 | 复跑 `grep -n "bookshelfFolderLayoutListPortrait" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `617`/`849`/`852`；原始输出 `acc2-cmd-raw.txt:242-250`。 |
| 142 | 成立 | 复跑 `grep -n "bookshelfFolderLayoutModeLandscape" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `605`/`858`/`859`；原始输出 `acc2-cmd-raw.txt:252-260`。 |
| 143 | 成立 | 复跑 `grep -n "bookshelfFolderLayoutGridLandscape" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `611`/`861`/`864`；原始输出 `acc2-cmd-raw.txt:262-270`。 |
| 144 | 成立 | 复跑 `grep -n "bookshelfFolderLayoutListLandscape" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 3 行 `617`/`868`/`871`；原始输出 `acc2-cmd-raw.txt:272-280`。 |
| 145 | 不成立 | 第 145 行没过。复跑命令与原始输出见「附三」与 `acc2-cmd-raw.txt:282-305`。完成态「验收方式」写 `grep -rni preload entry/src/main/ets`（零命中）、「差异说明」写 `grep -rn 'preload\|Preload' entry/src/main/ets` 零命中；三条命令全部 EXIT:0，第一条 stdout 2 行、第二/三条各 1 行，均非零命中。 |
| 166 | 成立 | 复跑 `grep -n -e onSearch -e priorityGesture -e showSearch entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 12 行 `88`/`115`/`1081`/`1083`/`1084`/`1087`/`1089`/`1090`/`1092`/`1106`/`1281`/`1327`；原始输出 `acc2-cmd-raw.txt:307-324`。 |
| 179 | 成立 | 复跑 `grep -n "folderViewGroup" entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 8 行 `102`/`181`/`182`/`282`/`288`/`1120`/`1124`/`1142`；原始输出 `acc2-cmd-raw.txt:326-339`。 |
| 181 | 成立 | 复跑 `grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 5 行 `433`/`536`/`1021`/`1162`/`1290`（`1290: …scrollBar(this.layout.showBookshelfFastScroller ? BarState.On : BarState.Off)`）；原始输出 `acc2-cmd-raw.txt:341-351`。 |
| 186 | 成立 | 复跑 `grep -n -e saveTabPosition -e selectGroup -e onLayoutChanged entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 9 行 `69`/`70`/`147`/`179`/`185`/`194`/`198`/`370`/`1132`（`185:    const remembered = this.layout.saveTabPosition;`、`198:    next.saveTabPosition = name;`）；原始输出 `acc2-cmd-raw.txt:353-367`。 |
| 189 | 成立 | 复跑 `grep -n -e onSearch -e '全局搜索' entry/src/main/ets/pages/BookshelfPage.ets` → EXIT:0，stdout 5 行 `115`/`1081`/`1092`/`1323`/`1327`（`1323:            Text('全局搜索').fontSize(13).fontColor(this.themeColorAccent)`、`1327:              .onClick(() => this.onSearch())`）；原始输出 `acc2-cmd-raw.txt:369-379`。 |
| 198 | 成立 | 复跑 `grep -c ":" entry/src/main/ets/model/BookshelfLayout.ets` → EXIT:0，stdout `146`；`python N:/HarmonyProjects/tmp/sllines.py` → EXIT:0，stdout 134 行，含 `:484  145 首屏封面预加载列数 未接 — 要接`、`:518  198 书架设置字段全集（51 字段） 未接 — 要接`；原始输出 `acc2-cmd-raw.txt:381-528`。该行状态为 `未接`，验收方式含「剩余 12 字段需判断段重判『字段全集』口径或确认『不接』范围后才能收口」；差异说明写「本地现 39 字段」并列出 12 个未声明字段名（含 `showBookIntro`），当前 `entry/src/main/ets/model/BookshelfLayout.ets:7-89` 实测 40 字段（`showBookIntro` 在 `:86`）。 |
| 206 | 成立 | 复跑 `grep -n -e unconditionalText -e bookGroupStyle -e hideEmptyGroups entry/src/main/ets/data/BackupRepository.ets` → EXIT:0，stdout 8 行 `591`/`593`/`594`/`595`/`596`/`597`/`1367`/`1378`（`594: …upsertAndroidPreference(unconditionalText, 'int', 'bookGroupStyle', …)`、`595: …'boolean', 'hideEmptyGroups'…`、`596: …'boolean', 'showBookIntro'…`）；原始输出 `acc2-cmd-raw.txt:530-543`。 |

## 总计

40 条中 成立 37 / 不成立 1 / 未查到 2

## 附一：A 类 38 条复跑命令与原始输出索引

原始输出全文（含每条 stdout/stderr 全部行）：`N:/HarmonyProjects/tmp/sl-shots/acc2-cmd-raw.txt`（546 行）。以下为逐条 CMD / EXIT / stdout 索引，命令原文含 `\|` 正则的在此原样列出：

```
行 40  acc2-cmd-raw.txt:6-12
  CMD: grep -n "value: 2, label: '文件夹'" entry/src/main/ets/model/BookshelfLayout.ets   EXIT: 0
  stdout(1): 101:  { value: 2, label: '文件夹' }
行 44  acc2-cmd-raw.txt:14-21
  CMD: grep -n "activeFolderLayoutMode" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 603, 626
行 45  acc2-cmd-raw.txt:23-30
  CMD: grep -n "activeFolderGridColumns" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 609, 627
行 46  acc2-cmd-raw.txt:32-39
  CMD: grep -n "activeFolderListColumns" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 615, 627
行 48  acc2-cmd-raw.txt:41-47
  CMD: grep -n "BOOKSHELF_GROUP_LIST_STYLE_OPTIONS" entry/src/main/ets/model/BookshelfLayout.ets   EXIT: 0
  stdout(1): 123:export const BOOKSHELF_GROUP_LIST_STYLE_OPTIONS: BookshelfLayoutOption[] = [
行 49  acc2-cmd-raw.txt:49-59
  CMD: grep -n "emptySlots\|previewBooks" entry/src/main/ets/components/BookGroupCard.ets   EXIT: 0
  stdout(5): 28, 29, 35, 54, 67
行 51  acc2-cmd-raw.txt:61-70
  CMD: grep -n bookshelfGridLayout entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(4): 909, 910, 1244, 1254
行 60  acc2-cmd-raw.txt:72-78
  CMD: grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(1): 1179
行 65  acc2-cmd-raw.txt:80-88
  CMD: grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 142, 1195, 1218
行 80  acc2-cmd-raw.txt:90-101
  CMD: grep -n -e priorityGesture -e bookshelfSearchActionDirectToSearch entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(6): 1015, 1016, 1080, 1087, 1088, 1281
行 81  acc2-cmd-raw.txt:103-112
  CMD: grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(5): 433, 536, 1021, 1162, 1290
行 100  acc2-cmd-raw.txt:115-121
  CMD: grep -n 'displayWidth: this.layout.bookshelfListCoverWidth' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(1): 1179
行 105  acc2-cmd-raw.txt:123-130
  CMD: grep -n cardBackgroundColor entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 689, 1272
行 109  acc2-cmd-raw.txt:132-140
  CMD: grep -n "listStyle === 2\|listStyle === 1" entry/src/main/ets/components/BookGroupCard.ets   EXIT: 0
  stdout(5): 51, 77, 78, 79, 86
行 110  acc2-cmd-raw.txt:144-151
  CMD: grep -n "emptySlots" entry/src/main/ets/components/BookGroupCard.ets   EXIT: 0
  stdout(2): 35, 67
行 112  acc2-cmd-raw.txt:153-161
  CMD: grep -n 'book.description' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 142, 1195, 1218
行 120  acc2-cmd-raw.txt:163-170
  CMD: grep -n 'book.lastChapter' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 142, 1204
行 122  acc2-cmd-raw.txt:172-181
  CMD: grep -n bookshelfLayoutCompact entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(4): 570, 990, 991, 1262
行 136  acc2-cmd-raw.txt:183-195
  CMD: grep -n "activeDraftLayoutMode\|横屏下的书架呈现方式" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(7): 585, 899, 900, 907, 914, 941, 960
行 137  acc2-cmd-raw.txt:197-208
  CMD: grep -n "activeGridColumns\|bookshelfLayoutGridLandscape" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(6): 557, 559, 593, 638, 649, 920
行 138  acc2-cmd-raw.txt:210-221
  CMD: grep -n "activeListColumns\|bookshelfLayoutListLandscape" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(6): 563, 565, 599, 638, 649, 932
行 139  acc2-cmd-raw.txt:223-231
  CMD: grep -n "bookshelfFolderLayoutModePortrait" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 605, 839, 840
行 140  acc2-cmd-raw.txt:233-240
  CMD: grep -n "folderColumnsTemplate" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(2): 625, 1159
行 141  acc2-cmd-raw.txt:242-250
  CMD: grep -n "bookshelfFolderLayoutListPortrait" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 617, 849, 852
行 142  acc2-cmd-raw.txt:252-260
  CMD: grep -n "bookshelfFolderLayoutModeLandscape" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 605, 858, 859
行 143  acc2-cmd-raw.txt:262-270
  CMD: grep -n "bookshelfFolderLayoutGridLandscape" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 611, 861, 864
行 144  acc2-cmd-raw.txt:272-280
  CMD: grep -n "bookshelfFolderLayoutListLandscape" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(3): 617, 868, 871
行 145（验收方式·第一条）  acc2-cmd-raw.txt:282-289
  CMD: grep -rni preload entry/src/main/ets   EXIT: 0
  stdout(2): BookshelfPage.ets:25, BookshelfPage.ets:29
行 145（验收方式·第二条）  acc2-cmd-raw.txt:291-297
  CMD: grep -n 'BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(1): 29:const BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS: number = 0;
行 145（差异说明）  acc2-cmd-raw.txt:299-305
  CMD: grep -rn 'preload\|Preload' entry/src/main/ets   EXIT: 0
  stdout(1): BookshelfPage.ets:25
行 166  acc2-cmd-raw.txt:307-324
  CMD: grep -n -e onSearch -e priorityGesture -e showSearch entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(12): 88, 115, 1081, 1083, 1084, 1087, 1089, 1090, 1092, 1106, 1281, 1327
行 179  acc2-cmd-raw.txt:326-339
  CMD: grep -n "folderViewGroup" entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(8): 102, 181, 182, 282, 288, 1120, 1124, 1142
行 181  acc2-cmd-raw.txt:341-351
  CMD: grep -n scrollBar entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(5): 433, 536, 1021, 1162, 1290
行 186  acc2-cmd-raw.txt:353-367
  CMD: grep -n -e saveTabPosition -e selectGroup -e onLayoutChanged entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(9): 69, 70, 147, 179, 185, 194, 198, 370, 1132
行 189  acc2-cmd-raw.txt:369-379
  CMD: grep -n -e onSearch -e '全局搜索' entry/src/main/ets/pages/BookshelfPage.ets   EXIT: 0
  stdout(5): 115, 1081, 1092, 1323, 1327
行 198（第一条）  acc2-cmd-raw.txt:381-387
  CMD: grep -c ":" entry/src/main/ets/model/BookshelfLayout.ets   EXIT: 0
  stdout(1): 146
行 198（第二条）  acc2-cmd-raw.txt:389-528
  CMD: python N:/HarmonyProjects/tmp/sllines.py   EXIT: 0
  stdout(134 行): 全表，含 ":484  145 首屏封面预加载列数 未接 — 要接"、":518  198 书架设置字段全集（51 字段） 未接 — 要接"
行 206  acc2-cmd-raw.txt:530-543
  CMD: grep -n -e unconditionalText -e bookGroupStyle -e hideEmptyGroups entry/src/main/ets/data/BackupRepository.ets   EXIT: 0
  stdout(8): 591, 593, 594, 595, 596, 597, 1367, 1378
共复跑命令 38 条
```

## 附二：B 类 5 行自拍图 / 组件树清单

全部由本轮自己装包、自己 `uitest dumpLayout` / `snapshot_display` 生成，存 `N:/HarmonyProjects/tmp/sl-shots/`：

- `:57` `accept-57-typed.json`(133537B) / `.jpeg`(180126B)、`accept-57-afterkb.json`、`accept-57-applied2.json`(86880B) / `.jpeg`(148660B)、`accept-57-light-theme.jpeg`、`accept-57-light-grid.json`(87854B) / `.jpeg`(150454B)、`accept-57-restart-panel.json`、`accept-57-dark-restored.jpeg`
- `:58` `accept-58-base.jpeg`、`accept-58-panel.json`、`accept-58-typed.json`、`accept-58-applied.jpeg`、`accept-58-restart.jpeg`、`accept-58-restore-panel.json`、`accept-58-restored.jpeg`
- `:59` `accept-59-base.json`、`accept-59-panel.json`、`accept-59-toggled.json`、`accept-59-compact.json`(85658B) / `.jpeg`(145355B)、`accept-59-restart-panel0.json`、`accept-59-restart-panel.json`(138966B)、`accept-59-restore-toggle.json`
- `:64` `accept-64-panel0.json`、`accept-64-modemenu.json`、`accept-64-list-default.json`、`accept-64-panel.json`、`accept-64-more-on.json`、`accept-64-list-details.json`(96548B) / `.jpeg`(269392B)、`accept-64-panel2.json`、`accept-64-toggle-off.json`、`accept-64-no-details.json`(96350B) / `.jpeg`(259118B)；节点对照 `acc2-64-nodes.txt`
- `:98` `accept-base.json`(86868B) / `.jpeg`(148424B)、`accept-98-compact.json`(84902B) / `.jpeg`(138778B)、`accept-98-coveronly.json`(82804B) / `.jpeg`(127802B)、`accept-98-standard-back.json`(86880B) / `.jpeg`(148760B)
- 完成态点名的 `b2-restart.json` 亲自核过，输出 `acc2-b2-check.txt`：179 节点，checked 分布 `{'':1,'false':175,'true':3}`，3 个 `checked='true'` 均为 `type='Toggle'` 独立节点（`[1092,674][1218,744]`、`[1092,1157][1218,1227]`、`[1092,2637][1218,2707]`）。

## 附三：第 145 行（不成立）复跑命令原始输出

```
=== 行 145 命令（来自验收方式）===
CMD: grep -rni preload entry/src/main/ets
EXIT: 0
--- stdout (共 2 行) ---
entry/src/main/ets/pages/BookshelfPage.ets:25: * （`grep -rn 'preload\|Preload' entry/src/main/ets` 零命中），按 0 处理，
entry/src/main/ets/pages/BookshelfPage.ets:29:const BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS: number = 0;
--- stderr (共 0 行) ---
(空)

=== 行 145 命令（来自验收方式）===
CMD: grep -n 'BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS' entry/src/main/ets/pages/BookshelfPage.ets
EXIT: 0
--- stdout (共 1 行) ---
29:const BOOKSHELF_FIRST_SCREEN_PRELOAD_COLUMNS: number = 0;
--- stderr (共 0 行) ---
(空)

=== 行 145 命令（来自差异说明）===
CMD: grep -rn 'preload\|Preload' entry/src/main/ets
EXIT: 0
--- stdout (共 1 行) ---
entry/src/main/ets/pages/BookshelfPage.ets:25: * （`grep -rn 'preload\|Preload' entry/src/main/ets` 零命中），按 0 处理，
--- stderr (共 0 行) ---
(空)
```

## 收尾

- 设备逐项改回默认值后的落盘关键字段：`showBookIntro=false`、`bookshelfShowLatestChapter=true`、`bookshelfLayoutPortrait=1.000000`、`bookshelfGridLayout=0.000000`、`bookshelfLayoutCompact=false`、`bookshelfShowIntro=true`、`bookshelfShowDivider=true`、`bookshelfListCoverCenter=true`、`bookshelfIntroMaxLines=0.000000`、`bookshelfListIntroBelowContent=false`、`bookshelfCardColor=0`、`bookshelfCardColorDark=0`、`showBookshelfFastScroller=false`、`bookGroupStyle=0`、`hideEmptyGroups=true`。
- 收尾 `git status --short`：仅 `?? tmp3/`，与开工一致。仓库文件未改，未 `git add` / `commit` / `push`。
