# 封面设置 r334 收尾逐条验 · 材料包

本文件按 m02048【封面设置 r334 收尾逐条验】「证据包」六样写。只登记可指认的事实：截图里有什么、命令输出是什么、文件哪一行是什么。查不到的写「未查到」，不猜、不补。按 `docs/PARITY-RULES.md:124`／`:143`，本段不自行宣布「通过／完成／对齐」，判据是否成立留给判断段按本文件复跑。

按 m02403 用户裁决「以工作区现状为准，只补残留」：工作区里并行会话已经改过的行一律不碰，只补结论节 `:319`／`:328`／`:335` 三处旧数字口径；状态列不擅自改；验出判据不成立或取证受限的行，如实登记、留待裁定。

工具链在 `N:\HarmonyProjects\tmp\_c334\`：`devops.sh`（hdc 封装，子命令 click/longclick/dblclick/swipe/fling/key/text/inputtext/dump/cap/sleep/sh；`dump`/`cap` 接一个 name 参数，落 `N:\HarmonyProjects\tmp\cover-shots\${name}.json|.png`）、`dumpnodes.py <dump.json> <out.txt> [关键字]`、`dumptext.py` 同签名、`make_restore.py`（构造恢复包）、`check_zips.py`（核对 ZIP 键值）、`fix_conclusion.py`（改结论节三处）。Windows Python 是 `C:/Users/Frigirea/AppData/Local/Programs/Python/Python312/python`。设备 `127.0.0.1:5555`，屏幕物理像素 1280×2832。截图与 dump 均落在 `N:\HarmonyProjects\tmp\cover-shots\`（61 张 PNG、127 份 JSON、3 个 ZIP）。

`dumpLayout` 只 dump 当前可见区；滚屏后要重 dump。`input` 命令在设备不可用，点按走 `uitest uiInput click x y`；`keyEvent` 数字删除键对模拟器无效，清输入框靠「长按 → 全选 → `inputText` 覆盖」。

---

## 1. 装机记录

### 1.1 `installTime` 前后对比（`bm dump -n io.legado.harmony`）

| 项 | 装包前 | 装包后（本轮实测） |
| --- | --- | --- |
| `firstInstallTime` | 未单独记录 | `1793091107344` |
| `installTime` | `1793786050160`（11/4 的既有安装值） | `1793786050160`（未变） |
| `updateTime` | 装包前旧值**未查到** | `1793873245134`（2026-11-05 18:07:25） |

`hdc install -r` 返回 `install bundle successfully`。该命令只刷 `updateTime`、保留 `installTime`；这是 `-r` 覆盖安装的行为，装包前 `installTime` 的「新值」在这台机上不存在。

### 1.2 HAP 产物

`entry/build/default/outputs/default/entry-default-unsigned.hap` = **12431014 字节**，`Nov 5 17:16`。unsigned HAP 在模拟器能装，`No signingConfig found for product default` 是常态告警。

### 1.3 构建输出末尾 20 行（`N:\HarmonyProjects\tmp\_cover_build_p4.log`）

```
ArkTS:WARN File: .../data/ReaderBookmarkBadgeRepository.ets:82:17
 Function may throw exceptions. Special handling is required.
ArkTS:WARN File: .../data/ReaderBookmarkBadgeRepository.ets:82:49
 Function may throw exceptions. Special handling is required.
> hvigor Finished :entry:default@CompileArkTS... after 52 s 341 ms
> hvigor UP-TO-DATE :entry:default@GeneratePkgModuleJson...
> hvigor Finished :entry:default@ProcessCompiledResources... after 1 ms
> hvigor Finished :entry:default@PackageHap... after 516 ms
> hvigor Finished :entry:default@PackingCheck... after 8 ms
> hvigor WARN: No signingConfig found for product default
> hvigor Finished :entry:default@SignHap... after 2 ms
> hvigor Finished :entry:default@CollectDebugSymbol... after 1 ms
> hvigor Finished :entry:assembleHap... after 1 ms
> hvigor BUILD SUCCESSFUL in 57 s 581 ms

33 tasks in total: 17 executed, 16 up-to-date
```

`ReaderBookmarkBadgeRepository.ets:82` 两条 WARN 是既有告警，与封面无关。启动后书架截图 `c00-boot-bookshelf.png`。

---

## 2. 逐行表（r334 状态列改动的 33 行）

旧状态一律是「未接」（r330 建表时），新状态按 m02403 裁决**不擅自改列**，仍按工作区现状填；判据是否在本机出现写在「实测现象」列。

「可复跑命令」列统一省略 `S="N:/HarmonyProjects/tmp/_c334/devops.sh"; ` 前缀，实际执行时每句前加 `bash "$S" `。`cap`/`dump` 的产物在 `N:\HarmonyProjects\tmp\cover-shots\`。导航链：底部「我的」(1153,2630) → 「设置」(280,2244) → 「封面设置」(224,1532)。

### A 块（6 行）

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:87` | A2 | 已接 | 未接 | `c87-a2-rule-sheet.png`、`c147-c7-reopen-default.png` | 「封面设置」页「封面规则」行 (400,1130)；sheet 顶栏「封面规则 / 恢复默认 / 保存」，保存后重进该 sheet 内容仍在 | `click 1153 2630; click 280 2244; click 224 1532; click 400 1130; cap c87-a2-rule-sheet`；再 `click 1167 755; click 400 1130; cap c147-c7-reopen-default` |
| `:88` | A3 | 已接 | 未接 | `c88-a3-bookshelf.png`、`c88-a3-restored.png` | 「使用默认封面」开关 (1106,1421)；打开后书架三本全变纯色底文字封面、中间《古神？这分明是白发兽耳小萝莉》的真实人物封面图消失；关掉后真实封面回来 | `click 1106 1421; dump c88-a3-toggle-on`（读 `Toggle:checked=true`）；`click 385 2630; cap c88-a3-bookshelf`；回设置 `click 1106 1421; dump c88-a3-toggle-off`（读 `checked=false`）；`click 385 2630; cap c88-a3-restored` |
| `:89` | A4 | 已接 | 未接 | `c89-a4-album-select.png` | 「默认封面」行 (400,1651) → 「选择封面相册」sheet，列表「无」项带蓝勾 | `click 400 1651; cap c89-a4-album-select` |
| `:93` | A8 | 已接 | 未接 | `c93-a8-search-on.png`、`c93-a8-search-off2.png`、`c93-a8-toggle-on-detail.png` | 搜索页大图 Image 节点：开「限制封面比例」时 `w=245 h=350 ratio=0.700`（5:7）；关掉后同节点 `w=245 h=326 ratio=0.752` | 书架右上角搜索图标 (1007,252)；`dump t-a8-icon1`；回封面设置滚一次 `click 1106 1323` 关开关（`dump t-a8-toggle-off` 读 `Toggle:checked=false@1106,1323`）；重进搜索页 `cap c93-a8-search-off2` |
| `:102` | A17 | 已接 | 未接 | `c102-a17-night-name-off-shelf.png`、`c102-a17-light-name-back.png` | 深色态下关「夜间·显示书名」(1106,2191)，书架第 1/3 本竖排书名+作者全消失、只剩书本图标；外观页点「浅色」(640,2002) 后书名回来 | 设置页滚两次 `swipe 640 2400 640 900 800`；`click 1106 2191; cap c102-a17-night-name-off-shelf`；外观页入口「外观」(224,729) → `click 640 2002` → 回书架 `cap c102-a17-light-name-back` |
| `:103` | A18 | 已接 | 未接 | `c103-a18-night-author-disabled.png`、`c103-a18-author-off-shelf.png` | 夜间组「显示书名」@1106,2191、「显示作者」@1106,2397；关夜间书名后夜间作者行 `checked=true:click=false@1106,2397`（整行置灰），截图里文字与开关变灰、detail「关闭书名显示时不生效」；恢复书名后关作者，书架只剩书名、作者列消失 | `click 1106 2191; cap c103-a18-night-author-disabled`；`click 1106 2191`（恢复）；`click 1106 2397; cap c103-a18-author-off-shelf` |

### B 块（15 行）

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:117` | B1 | 已接 | 未接 | `c89-a4-album-select.png` | 「选择封面相册」sheet 的「无」项：文件夹图标 + 「不使用相册，回落到随机默认封面」 + 右侧蓝勾（`Image@1157,1826`） | `click 400 1651; cap c89-a4-album-select` |
| `:118` | B2 | 已接 | 未接 | `c118-b2-select-item.png`、`c118-b2-selected.png` | sheet 每项缩略图 + 名称 + 「日 0 / 夜 1」计数 + 选中项右侧勾：`AlbumC` 蓝色缩略图 @1949、`日 0 / 夜 1`@2018 | `click 400 1651; cap c118-b2-select-item` |
| `:119` | B3 | 已接 | 未接 | `c119-b3-new-dialog.png`、`c119-b3-created.png` | 管理相册页「+」(1161,774) → 「新建相册」对话框（`相册名称` 占位、取消/确定）；输入 `AlbumA` 确定后卡片出现、带「日 0 / 夜 0」+ 铅笔@1028,2034 + 垃圾桶@1168,2034 | `click 1118 755; click 1161 774; cap c119-b3-new-dialog; inputtext 640 981 "AlbumA"; click 918 1198; cap c119-b3-created` |
| `:120` | B4 | 已接 | 未接 | `c120-b4-empty-state.png` | 删光相册后管理页：顶栏「返回/封面相册」+「+」，居中文件夹图标 + `暂无相册`@2048 | `click 1118 755; cap c120-b4-empty-state` |
| `:121` | B5 | 已接 | 未接 | `c121-b5-in-use.png` | 管理页每行 64×88 缩略图 + `AlbumC` + `日 0 / 夜 1` + 蓝色「使用中」@1830 + 行尾铅笔/垃圾桶两图标 | 选中 AlbumC 后 `click 1118 755; cap c121-b5-in-use` |
| `:122` | B6 | 已接 | 未接 | `c122-b6-rename-dialog.png`、`c122-b6-renamed-final.png` | 点铅笔 (1028,2040) → 「重命名相册」对话框预填当前名；改名后卡片名立刻变（本机实测追加 `AlbumAAlbumB2`，卡片同名） | `click 1028 2040; cap c122-b6-rename-dialog; inputtext 640 981 "2"; click 918 1198; cap c122-b6-renamed-final` |
| `:123` | B7 | 已接 | 未接 | `c123-b7-delete-confirm.png` | 点垃圾桶 (1168,2040) → 「删除相册」弹窗带相册名：「删除相册「AlbumAAlbumB2」？该相册中的图片也会被删除」+ 删除(362,1566)/取消(918,1566) | `click 1168 2040; cap c123-b7-delete-confirm` |
| `:124` | B8 | 已接 | 未接 | `c124-b8-editor.png`、`c124-b8-night-tab.png` | 编辑器顶栏「返回/AlbumC」@755 + 「白天」@320,890 /「夜间」@960,890 两 tab；夜间 tab 高亮切换 | `click 450 1761; cap c124-b8-editor; click 960 890; cap c124-b8-night-tab` |
| `:125` | B9 | 已接 | 未接 | `c125-b9-added.png`、`c125-b9-day-empty.png`、`c125-b9-two-images.png` | 夜间 tab 加 2 张图（红/蓝 64×64 PNG）后网格两张并排、各带×；切白天页签看不到这两张 | 造图推设备后 `click 960 890; click 196 1910;` picker「浏览」(782,290)→「我的手机」(350,860)→点缩略图(244,860)；第二张 `click 490 1773` 同理；`cap c125-b9-two-images; click 320 890; cap c125-b9-day-empty` |
| `:126` | B10 | 已接 | 未接 | `c126-b10-after.png` | 夜间两张图（`Image@283,1748` / `Image@577,1748`）；点第一张× (283,1748) 后只剩蓝图在原位、控件不动 | `click 283 1748; cap c126-b10-after` |
| `:127` | B11 | 已接 | 未接 | **未查到**（见 §3） | — | `hdc shell ls -la /data/app/el2/100/base/io.legado.harmony/files/` |
| `:128` | B12 | 已接 | 未接 | **未查到**（见 §3） | — | `hdc shell find /data -iname 'albums.json'` |
| `:129` | B13 | 已接 | 未接 | `c129-b13-selected.png`、`c129-b13-persisted.png` | 选 AlbumC 后「默认封面」detail = `AlbumC · 日 0 / 夜 0`；杀进程重进后 detail 仍 `AlbumC · 日 0 / 夜 0` | `click 500 1960; dump t-b13-selected; cap c129-b13-selected`；`sh "aa force-stop io.legado.harmony"; sh "aa start -a EntryAbility -b io.legado.harmony"`；重进 `dump t-b13-after-restart; cap c129-b13-persisted` |
| `:130` | B14 | 已接 | 未接 | `c124-b8-editor-empty.png`、`c124-b8-night-tab.png` | 空相册编辑器只有两页签 + 「添加图片」(196,1910)；选择 sheet 仍列出 `AlbumC · 日 0 / 夜 0` | `click 450 1761; cap c124-b8-editor-empty; key Back; key Back; click 400 1651; cap c118-b2-select-item` |
| `:131` | B15 | 未接 | 未接 | **不适用本轮逐条验**（见 §4） | 工作区现状该行状态是「未接」 | — |

### C 块（6 行）

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:141` | C1 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「封面规则」行 (400,1130) 可点，弹出规则 sheet | `click 400 1130; cap c87-a2-rule-sheet` |
| `:142` | C2 | 已接 | 未接 | `c87-a2-rule-sheet.png`、`c87-rule.nodes.txt` | sheet「启用」蓝色勾，dump 读 `Toggle:checked=true:click=true@1175,1143` | `click 400 1130; dump c87-a2-rule-sheet`（用 `dumpnodes.py` 读「启用」行） |
| `:143` | C3 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「搜索 URL」TextInput@640,1371 = `data:;base64,{{java.base64Encode(key)}},{"type":"lyc"}` | 同上 |
| `:144` | C4 | 已接 | 未接 | `c87-a2-rule-sheet.png` | 「规则表达式」TextArea@640,2089 显示完整 `@js:` 脚本（`java.hexDecodeToString` / 两个 URL / `java.ajaxAll` / `com.jayway.jsonpath.JsonPath.read` / `search()`） | 同上 |
| `:145` | C5 | 已接 | 未接 | `c145-c5-empty-toast.png` | 清空 URL 后点「保存」(1167,755)，屏幕出现 toast「搜索 URL 与规则不能为空」、sheet 未关、键盘弹出 | 长按 URL 框 (400,1371) → 点「全选」(717,1189) → `inputtext 640 1371 " "` 覆盖 → `click 1167 755; cap c145-c5-empty-toast` |
| `:147` | C7 | 已接 | 未接 | `c147-c7-reopen-default.png` | 保存后重进规则 sheet，`启用` 仍 `checked=true`、URL 与 `@js:` 全文保持（内置默认规则不是空白） | `click 1167 755; click 400 1130; cap c147-c7-reopen-default` |

### E 块（6 行）

| 表行号 | 编号 | 新状态 | 旧状态 | 截图文件名 | 指认屏幕位置 / 命令输出 | 可复跑命令 |
| --- | --- | --- | --- | --- | --- | --- |
| `:190` | E1 | 已接 | 未接 | `c190-e1-settings-changed.png`、`c190-e1-restore-preview.png`、`c190-e1-restore-done.png`、`c190-e1-restore-applied.png`；`backup2026-11-05.zip`、`backup-changed.zip`、`restore-e1.zip` | 导出包 `config.xml` 14 个封面键全在；改设置后只有 `coverShowAuthor` 从 `true`→`false`；恢复包把 `coverShowName=false`/`coverShowAuthor=true` 刷回设置页（`Toggle:checked=false@1106,1884` / `checked=true:click=false@1106,2090`） | 备份：设置分类页「备份与恢复」(252,1902) → 滚一次「备份」(290,1439) → sheet「备份到本地」(252,1274) → save picker 右上勾(1157,262)；`hdc file recv` 取回 → `python tmp/_c334/check_zips.py`。恢复：`make_restore.py` 造包 → 推设备 → 「恢复」(290,1698) → 「从本地恢复」(252,1274) → picker → 滚两次到页面底部 → 点「导入此 ZIP」(923,1808) |
| `:191` | E2 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip` | `config.xml` 里 `coverRestrictRatio=('boolean','true')`；两包都有该键 | 同上 `check_zips.py` |
| `:192` | E3 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip` | `config.xml` 里 `explore_filter_state=('int','0')`；两包都有该键 | 同上 |
| `:193` | E4 | 已接 | 未接 | `backup2026-11-05.zip`、`backup-changed.zip`、`restore-e1.zip` | 三个包里 `defaultCover` 均「未查到」 | 同上 |
| `:194` | E5 | 已接 | 未接 | 同上 | 三个包里 `defaultCoverDark` 均「未查到」 | 同上 |
| `:195` | E6 | 已接 | 未接 | `c121-b5-in-use.png` + 三个 ZIP | 设备里 AlbumC 有夜间 1 张蓝图且标「使用中」（`c121-b5-in-use.png`），三个 ZIP 条目清单均无 `cover_albums/`、`albums.json`（`check_zips.py` 输出「ZIP 内 cover_albums/ 或 albums.json : 未查到」） | 同上 |

### E 块命令输出原件（`check_zips.py` 实测）

`backup2026-11-05.zip`（8075B，11 条目）`config.xml` 的 14 键与无条件键：

```
coverShowName=('boolean','true')          coverShowNameN=('boolean','true')
coverShowAuthor=('boolean','true')        coverShowAuthorN=('boolean','true')
coverShowShadow=('boolean','false')       coverShowStroke=('boolean','true')
coverTextColor=('int','-16777216')        coverTextColorN=('int','-1')
coverShadowColor=('int','-16777216')      coverShadowColorN=('int','-1')
coverDefaultColor=('boolean','true')      coverInfoOrientation=('string','0')
useDefaultCover=('boolean','false')       loadCoverOnlyWifi=('boolean','false')
coverRestrictRatio=('boolean','true')     explore_filter_state=('int','0')
defaultCover 未查到                       defaultCoverDark 未查到
ZIP 内 cover_albums/ 或 albums.json : 未查到
```

`backup-changed.zip`（8074B）与默认包逐键比对：**差异条数 1**，只有 `coverShowAuthor ('boolean','true') -> ('boolean','false')`。`coverTextColor` 未变，因为 `useDefaultColor=true` 时「文字颜色」行置灰（A7 disabled），本机那次点色块没有改到值。`restore-e1.zip`（8078B）把 `coverShowName` 改成 `('boolean','false')`，其余 10 条目原样，`zipfile.testzip()=None`。

样本 `N:\HarmonyProjects\测试\backup2026-10-22\config.xml` 实测：`coverShowAuthor=true`、`coverTextColor=-16777216`、`coverShowName=true`、`explore_filter_state=0`（`:254`）、`coverRestrictRatio` 0 命中、`defaultCover` 0、`defaultCoverDark` 0；样本目录无 `cover_albums/`／`albums.json`／`coverRule.json`。

---

## 3. 判据未在本机出现 / 取证受限的行（留待裁定）

按 m02403 裁决，状态列不擅自改，以下如实登记。

- **`:127` B11**（验收方式「应用私有目录 ls 到 `cover_albums/albums.json` 与 64 位十六进制命名图片；同图加两次只留一份」）：**未查到**。`hdc shell ls -la /data/app/el2/100/base/io.legado.harmony/files/` 与 `preferences/` 都只有 `.`／`..`（空目录，权限 777）；`files/cover_albums/` No such file；`find /data -iname albums.json` → `find: /data: Permission denied`；`run-as` → `/bin/sh: run-as: inaccessible or not found`；`/data/app/el2/100/database/io.legado.harmony/entry` 存在但 `find /data/app/el2 -type f` → Permission denied；`/data/storage/el2/base/files`、`/data/user/0/io.legado.harmony/files` 均 No such file。加图后仍读不到。本机 shell 权限不足，应用私有数据真实落点不可见。
- **`:128` B12**（验收方式「`albums.json` 有 `formatVersion: 2` 与 `albums` 数组，元素含 `id/name/lightImages/darkImages`，是文件名而非绝对路径」）：**未查到**，原因同上。加图后的 UI 现象（B9/B10/B13）能照常观察，但文件内容本机读不到。
- **`:88` A3 的 F9 降级点**：屏幕现象「打开『使用默认封面』→ 书架封面变纯色底文字封面；关掉 → 真实封面回来」在 `c88-a3-bookshelf.png` / `c88-a3-restored.png` 里出现。但上游 `CoilBookCover.kt:426-448` 的占位图与文字**同时存在**，本地 `BookCover.ets:194-224` 是二分互斥：相册无图时 `effectiveCoverUri()`（`:93-99`）返回空串，`hasCoverImage()`（`:101-103`）判 false，`paintCoverText()`（`:152`）只画文字、没有内置默认图。即本地显示「颜色块 + 文字」，上游显示「内置默认图 + 文字」。这一差异登记在此，留判断段裁定是否影响 `:88` 的「已接」判定。
- **`:147` C7、`:176` D14、`:193` E4** 三行工作区现状是「已接」但差异说明仍含「本地无…」；宽口径迁移前证据另有 `:87`／`:88`／`:89`／`:92`／`:93`／`:172`／`:190`（「灰色不可用」「本地 CoverSettings 无此字段」「写死色值」「设置页没有这个条目」「零命中」）。按裁决不碰，只登记。
- **`:180` D18 的差异说明**仍写「本地 `.ets` 内 `preload`/`预加载` 零命中…本地封面全是本地文件 URI…`loadOnlyOnWifi` 在本地也无从谈起」。按 F10，这个理由里的「无 Coil 内存缓存」类说法站不住（本地有 `ImageSeedColorExtractor.ets` 的 `image.createImageSource`/`getImageInfo`）；按裁决不动文档，正确口径写在 §4。

---

## 4. 7 行「未接」的处置记录（每行一句：做了什么 / 为什么不做）

工作区现状 7 行未接 = `:86` A1、`:95` A10、`:131` B15、`:146` C6、`:148` C8、`:149` C9、`:180` D18。按 m02403 裁决，本轮不改状态列、不改差异说明，逐行只登记。

| 行 | 编号 | 本轮做了什么 / 为什么不做 |
| --- | --- | --- |
| `:86` | A1 仅 WiFi 下载封面 | 字段 + 开关 + 备份键由 r334 批 0/批 4 落地；「断网后封面变占位」在本机不可观察（本地无网络图片加载），状态留「未接」。 |
| `:95` | A10 网络书籍角标 | 字段 + 四档 `CoverSettingsChoice` + 备份键由 r334 批 4 落地；发现页是示范数据（`pages/DiscoverPage.ets:62` 过滤 `this.sources` 常量数组），「已在书架里的书不再出现」不可观察，状态留「未接」。 |
| `:131` | B15 旧版默认封面迁移 | 工作区现状该行是「未接」（并行会话从「已接」改回）：本地没有 `migrateLegacyCoversIfNeeded` 等价实现，`CoverSettings.defaultCover`/`defaultCoverDark`（`data/CoverSettingsRepository.ets:52`/`:54`）全仓无人写值，既无实现也无迁移对象。本轮不动。 |
| `:146` | C6 规则求值 | 不做。默认脚本用 `java.base64Encode`/`java.ajaxAll`/`com.jayway.jsonpath.JsonPath`，终点是在线接口；本地无 JS 运行时、无网络层。随规则引擎接入。 |
| `:148` | C8 `coverRule.json` 备份读写 | 不做。没有求值就没有运行期规则库，单独做读写没有对象。随规则引擎接入。工作区差异说明已写「只有清单，没有读写实现」。 |
| `:149` | C9 备份细粒度开关 | 不做。C8 不做就没有可门控对象。随规则引擎接入。工作区差异说明已写「只有粗粒度 coverConfig 类别开关」。 |
| `:180` | D18 封面预加载 | 按 F10 实测一次（见下），状态留「未接」，标注「建议判断段复判 `未接` vs `不适用`」。 |

**D18 快速滚屏实测**：从封面设置页两次返回箭头 → 我的页 → 书架 tab (385,2630) → `swipe 640 2400 640 600 200` ×2 → 立刻截图 `c180-d18-scroll.png`（522185B）+ dump `c180-d18-scroll.json` → `.nodes.txt`。屏幕三本书「失明的她遇上盗神的我」「古神？这分明是白发兽耳小萝莉」「titleonly-test」的封面（文字/图）与角标 427/1378/3 全在、**无空白帧**。F10 要求的口径是「本机无可观察差异（快速滚到新屏封面同帧已在，本地是文件读）+ 无公开预热 API + 项目已有不新建预加载系统的决策（`BookshelfPage.ets:23-29` 注释）」，而不是「无 Coil 内存缓存」。这一口径只写在本证据包，不动文档列。

---

## 5. 三处文档改前改后数字

按 m02403 裁决「以工作区现状为准，只补残留」，工作区里并行会话已改好的部分不碰；本轮只改 `docs/parity/ZIP-COVER.md` 结论节三处旧数字口径。改前原文已备份到 `N:\HarmonyProjects\tmp\_c334\ZIP-COVER.before-conclusion.md`。

### 5.1 盘面表（4.1）—— 并行会话已改，本轮未动

| 块 | 条数 | 已接 | 未接 | 不适用 | 改前（r330 建表） | 改后（工作区现状 `:57-62`） |
| --- | --- | --- | --- | --- | --- | --- |
| A | 18 | 16 | 2 | 0 | 10 / 8 / 0 | 16 / 2 / 0 |
| B | 15 | 14 | 1 | 0 | 0 / 15 / 0 | 14 / 1 / 0 |
| C | 9 | 6 | 3 | 0 | 0 / 9 / 0 | 6 / 3 / 0 |
| D | 18 | 15 | 1 | 2 | 15 / 1 / 2 | 15 / 1 / 2 |
| E | 6 | 6 | 0 | 0 | 0 / 6 / 0 | 6 / 0 / 0 |
| **合计** | **66** | **57** | **7** | **2** | **25 / 39 / 2** | **57 / 7 / 2** |

`zc_rows.py` 在 `/n/HarmonyProjects` 下实跑输出 `total 65 / Counter({'已接': 56, '未接': 7, '不适用': 2})`——脚本按「第 2 列是 `**A1**` 这类行号」逐行匹配，漏掉 1 行表头/续行，所以是 65 而不是 66；未接 7 行与不适用 2 行的行号清单与盘面表一致（`:86 :95 :131 :146 :148 :149 :180` 与 `:178 :179`）。盘面表 `:66` 说明写「66 个数据行 = 已接 57 / 未接 7 / 不适用 2（r334 实现段收口后重算；其中 B15 旧版迁移无迁移对象，记 `未接`）」。`:64` 类别分布行（coverConfig 40 / 不进备份 17 / 不备份 2 / — 7）未动。

### 5.2 KI-COVER 节（4.2）—— 并行会话已改，本轮未动

`docs/KNOWN-ISSUES.md` 现总 875 行，「封面配置行登记」节在 `:766` 起（原任务书写 `:1505` 起，是归档拆分前的行号）。`:768`「本节只登记，不改 `.ets` 代码」；`:772`「全表 66 行 = 57 已接 / 7 未接 / 2 不适用（r334 实现段收口后）」+ 7 行清单；`:774`「原登记 39 条 `要接`，r334 实现段落地后已收口 32 条，剩 7 条未接…B15 是 r334 收尾时才从 `已接` 改回 `未接` 的」；`:776` 全局前置两条加了 r334 批 0／批 4 的落地标记（原文用删除线表示原待办）。`:785` KI-COVER1 起各组保留「本地现状（写于 r330 建表时，r334 之后已部分变化，见下「实现记录」）」的双层口径。

### 5.3 自相矛盾列（4.3）—— 并行会话已清大部分，本轮未动

窄口径「`| 已接 |` + 差异说明含『本地无…』」剩 3 行：`:147` C7、`:176` D14、`:193` E4。8 行反向断言里 `:102`/`:103`/`:130`/`:148`/`:149`/`:190` 已改正向；`:193` E4「搜 defaultCover 查不到」、`:194` E5「搜 defaultCoverDark 查不到」仍是「查不到」，但这与 E4/E5「不进备份」的完成态一致。F11 残留全清单见 §3。

### 5.4 本轮实际改动：结论节三处（`docs/parity/ZIP-COVER.md`）

| 行 | 改前 | 改后 |
| --- | --- | --- |
| `:319` | `- 新建本表，A-E 五块共 66 行，状态分布 已接 25 / 未接 39 / 不适用 2。` | 同句后补 `（本轮建表时）；r334 实现段收口后按 :55-66 盘面表重算为 已接 57 / 未接 7 / 不适用 2。` |
| `:328` | `**39 个未接行里，真正需要写新代码的是四件事，其余都是它们的派生**：` | `**建表时的 39 个未接行里，真正需要写新代码的是四件事，其余都是它们的派生（r334 实现段后剩 7 行未接：A1 / A10 / B15 / C6 / C8 / C9 / D18，见 :55-66 盘面表）**：` |
| `:335` | `**已接的 25 行 = A 块 10 行…+ D 块 15 行（渲染算法）。…` | `**建表时已接的 25 行 = A 块 10 行…+ D 块 15 行（渲染算法）；r334 实现段后已接 57 行（A 16 / B 14 / C 6 / D 15 / E 6，见 :55-66）。…` |

`git diff -- docs/parity/ZIP-COVER.md` 只有这 3 行 `+/-`，`:324`（KI-COVER1..9 覆盖 39 未接）、`:330-333`（四件事旧账）、`:337-340`（两处结构性问题旧账）原文不动——按裁决「只补残留」。

---

## 6. `git log --oneline -3` 与 `git status --short`（收尾实测）

提交本轮 §5.4 三处结论节改动之前：

```
$ git log --oneline -3
066d9a9 docs: 拆分 KNOWN-ISSUES 行登记节并归档四份过期文档
99f9d02 docs: 修正状态与说明打架的地方（ZIP-COVER 差异说明、KI 数字）
1c46bf2 docs: 统一「几张表」「状态三值」与 28 类分档口径

$ git rev-list --count origin/main..HEAD
0

$ git status --short
 M docs/PROGRESS.md
 M docs/parity/BOOKSHELF.md
 M docs/parity/STATUS.md
 M docs/parity/ZIP-COVER.md
?? tmp3/
```

本轮提交 `docs(parity): 封面结论节补 r334 收口后数字口径（建表 25/39/2 → 57/7/2）` 之后（最终态）：

```
$ git commit -m "docs(parity): 封面结论节补 r334 收口后数字口径（建表 25/39/2 → 57/7/2）"
[main d2e5b88] ...
 1 file changed, 3 insertions(+), 3 deletions(-)

$ git log --oneline -3
d2e5b88 docs(parity): 封面结论节补 r334 收口后数字口径（建表 25/39/2 → 57/7/2）
066d9a9 docs: 拆分 KNOWN-ISSUES 行登记节并归档四份过期文档
99f9d02 docs: 修正状态与说明打架的地方（ZIP-COVER 差异说明、KI 数字）

$ git status --short
 M docs/PROGRESS.md
 M docs/parity/BOOKSHELF.md
 M docs/parity/STATUS.md
?? tmp3/

$ git rev-list --count origin/main..HEAD
1
```

任务书 m02048 起点 HEAD 是 `1eb2812`、有 6 笔未 push；收尾时这 6 笔 r334 提交已被别的会话 push。`docs/parity/ZIP-COVER.md` 的并行会话改动也已提交归档。本轮 §5.4 三处结论节改动用 patch 只挑自己这 3 行提交（`git apply --cached` + `git commit`），不 `git add -A`；提交后工作区只剩别的会话的 3 个 `M` 与 `?? tmp3/`，一律不动。`d2e5b88` 这一笔按硬约束**不 push**（`origin/main..HEAD` = 1）。
