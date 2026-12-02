【实现任务】封面设置（coverConfig）36 行「未接」落地

## 你的产出
按 KI-COVER 组逐组改代码。判断段（r330，`6f425ba`）已经把「接不接」定完了，
你只负责实现，不再重新论证任何一行。代码改在 `entry/src/main/ets/` 下；
文档按下面「每行必做三件事」同步。

**你不做验收，也不宣布「已完成 / 通过 / 对齐 / 对齐上游」。** 只交证据包（见末节）。

## 范围：只做这 36 行未接
行号都是 `docs/parity/ZIP-COVER.md` 的表行号，不是 KI 组内序号。

| 批 | 块 | 行号 | 条数 |
| --- | --- | --- | --- |
| 0 | 全局前置 | 不占表行 | 0 |
| 1 | A 夜间两开关 | `:102` `:103` | 2 |
| 2 | C 封面规则（UI+存储） | `:141` `:142` `:143` `:144` `:145` `:147` + `:87` | 7 |
| 3 | B 相册 + A4 + E6 | `:117`–`:131`（15 行） `:89` `:195` | 17 |
| 4 | 四开关 + 备份 14 键 | `:86` `:88` `:93` `:95` + `:190` `:191` `:192` `:193` `:194` | 9 |
| 5 | D18 预加载 | `:180` | 1 |

`2 + 7 + 17 + 9 + 1 = 36`。剩下 3 行 **本批不做**，见下节。

`tmp/zc_rows.py` 可复跑出全表「行号 / 编号 / 状态 / 差异说明 / 验收方式 / 备注」，
改完用它核对状态列，不要手数。

## 不做：这 3 行，一行都别碰
- **`:146` C6 规则求值**（`searchCover` 走网络取图）—— 默认脚本用
  `java.base64Encode` / `java.ajaxAll` / `com.jayway.jsonpath.JsonPath`，
  本地没有 JS 运行时，接过来就是死代码。随规则引擎一起接。
- **`:148` C8 `coverRule.json` 的备份读写** —— 上游的写出有前置
  `getConfig()?.let { ... }`：用户从没改过规则时备份包里**根本没有这个文件**
  （样本 `backup2026-10-22` 缺它就是这个原因）。本地要做就得先有「运行期规则库」，
  而运行期规则库与求值是一套东西。KI-COVER2 把它与 C6 绑在一起。
- **`:149` C9 「备份封面规则」细粒度忽略开关** —— 它门控的对象就是 `coverRule.json`，
  C8 不做它就没有可门控的对象。**不要为了它把 `coverConfig` 类别拆成两档**
  （本地现在只有「整个类别勾选/不勾选」的粗粒度开关，那是 C9「本地位置」列
  已经记下的现状）。

这三行的分组是否偏保守由判断段定，**不是你的判断范围**：不要顺手做，
也不要在证据包里论证它该不该做，只写「按 KI-COVER2 未做」。

## 四处完成态与本地能力冲突，按「改写件」执行
判断段写下的「验收方式」有四处与本地实际能力冲突。**不要自己改表里的完成态，
按下面的改写件实现，并在证据包里单独记一节「完成态冲突」列出原样与改写件的差异。**

1. **`:102` A17 / `:103` A18** —— 原验收方式是**反向断言**（关掉夜间开关后书名
   「仍在」＝证明没生效），这是判断段描述当前缺陷的写法，不是接好后的现象。
   改写件：关掉「夜间封面」组的「显示书名」→ 切深色 → 无封面书籍的书名消失；
   切回浅色 → 书名回来。作者同形。
2. **`:190` E1** —— 原验收方式「查不到 `coverShowName` 等任何一个封面键」同样是
   反向断言。改写件：改几项封面设置 → 备份 → 解压 ZIP 打开 `config.xml` →
   **能查到** `coverShowName` 等 14 个封面键，值与设置页一致。
3. **`:86` A1 仅 WiFi** —— 验收方式要求「断 WiFi 用蜂窝进书架，封面显示占位」。
   本地**没有任何网络图片加载**（见 F1），封面永远是 `file://` 本地文件，
   这个现象永远观察不到。本批只做「字段 + 开关 + 存储 + 备份键」，
   状态**不要写 `已接`**，留 `未接`，在证据包里写「完成态在当前本地不可观察，
   需判断段重写」。
4. **`:95` A10 网络书籍角标** —— 验收方式要求回发现页看「已在书架里的书不再出现」。
   本地发现页是 183 行示范数据（`pages/DiscoverPage.ets:62` `this.sources.filter(...)`），
   没有真实书源列表。同上：只做字段 + 四档 Dropdown + 存储 + 备份键，
   状态留 `未接`，证据包里报「完成态不可观察」。

## 动笔前必读
1. `docs/PARITY-RULES.md` 第五节「三段分工」—— 你是实现段，交代码 + 证据包；
   可以从完成态重跑一遍自查，但**你写的说明文字不参与判断**（`:124`）
2. `docs/parity/ZIP-COVER.md`（341 行总账，A–E 五块）
3. `docs/KNOWN-ISSUES.md` 的「封面配置行登记」`:1505` 起，KI-COVER1–9 每组都有
   「上游口径 / 本地现状 / 补法 / 验收」四段，**补法就是你的施工图**
4. `docs/CODE-CONVENTIONS.md` 与 `AGENTS.md`（注释用中文、每次改完必须构建）
5. `docs/BACKUP-RESTORE.md` 的「ZIP 类别列怎么读」六档（本表新增了「不进备份」一档）

## 我已核实的十五条硬事实，直接用，不要重查

**F1 本地没有任何网络图片加载**
`entry/src/main/ets` 内 `@ohos.net.http` / `@kit.NetworkKit` / `http.createHttp` /
`httpRequest` / `XMLHttpRequest` / `Web(` / `RemoteImage` / `getDefaultNet` 全部零命中，
`http://` / `https://` 字面量零命中。`fetch(` 的 2 处命中是
`readerCanvasRenderer.prefetch(...)`，与网络无关。
封面 URI 只有三个来源：`data/BookRepository.ets:558-563 resolveCoverUri()`、
`data/EpubRepository.ets:109`（EPUB 内嵌图片 → `file://`）、手动选图。
→ 这就是 A1 与 A10 不可观察的根因，不要为此新建网络层。

**F2「使用默认封面」不能只改 `:155` 那一行，必须先把渲染分层**
上游总闸门 `CoilBookCover.kt:315-317`：
`useDefault = (!ignoreUseDefaultCover && coverSettings.useDefaultCover) || path.isNullOrBlank() || path == DefaultCoverPath`，
`finalPath = if (useDefault) null else path`。
关键事实：`finalPath == null` 时上游**既画默认图、又叠文字**
（`CoilBookCover.kt:426-448` 的 `CoverTextOverlay` 就在这个分支里）。
本地 `components/BookCover.ets` 现在是两个互斥分支：
```
:111  if (this.hasCoverImage()) { return; }          // paintCoverText 早退
:155  if (this.hasCoverImage() && coverUri) { Image(...) }
:162  if (!this.hasCoverImage()) { Canvas(...) }
```
所以**只给 `:155` 加 `&& !useDefaultCover` 会导致两条分支都不走、什么都不画**。
正确做法是把三层拆开（三者同处 `Stack`，可共存）：
1. 真实封面：`hasRealCover = hasCoverImage() && !useDefaultCover` → `Image(coverUri)`，不叠字
2. 占位图：`!hasRealCover && 相册有图` → `Image(albumImageUri)`
3. 文字层：`!hasRealCover` 时画 `Canvas`（叠在 1/2 之上；2 不存在时就落在哈希底色上）

`hasCoverImage()`（`:51-53`）只在 `BookCover.ets` 内部四处用到：
定义 `:51`、`paintCoverText` 早退 `:111`、真实封面分支 `:154`、文字画布分支 `:162`。
加 `useDefaultCover` 时这四处要一起改，别只改 `:154`。

**F3 `buildCoverTextLayout` 全仓只有一个调用点**
`components/BookCover.ets:112`。给排版函数加 `isNight` 只需改：
函数签名（`components/CoverTextLayout.ets:66`）+ `:76-77` 两行 + 这一个调用点。
`CoverTextLayout.ets:76-77` 现在是：
```
const showName = settings.showName;
const showAuthor = settings.showAuthor && showName;
```
`BookCover.ets:56-58` / `:60-64` 已有 `effectiveShowName()` / `effectiveShowAuthor()`，
逻辑正确、**零调用点**，可以直接用。

**F4 `CoverSettings` 加字段会牵动 6 个引用文件**
`grep -rln "CoverSettings" entry/src/main/ets` 实测命中 8 个，其中
`data/CoverSettingsRepository.ets` 是定义处、`model/Book.ets:146` 命中的是
无关枚举 `APP_COVER_SETTINGS`。真正会因加字段而编不过的是这 6 个：
`components/BookCover.ets`、`components/BookGroupCard.ets`、
`components/CoverTextLayout.ets`、`pages/AppCoverSettingsPage.ets`、
`pages/BookshelfPage.ets`、`pages/Index.ets`。
ArkTS 的对象字面量必须补全所有字段，`DEFAULT_COVER_SETTINGS`（`:51`）与
`copyCoverSettings()`（`:67`）要同步，漏一个就编译不过。

**F5 同一节点只能挂一个 `bindSheet`**
项目已踩过并写进注释：`pages/BookshelfPage.ets:540` / `:1028`、
`pages/ProfileSubPages.ets:714-715` / `:973-974` / `:3393` 都写明
「同一组件挂多个 bindSheet 只有最后一个生效」。
新增「封面规则 sheet」与「相册选择 sheet」必须走
「一个 `bindSheet` + `activeSheet` 字段分支渲染内容」。
`CustomDialogController` / `showDialog` / `openCustomDialog` / `bindContentCover`
全仓零命中，别引入。

**F6 备份读写各有一份可直接照抄的范式**
- 写：`data/BackupRepository.ets:599-640`（`bookshelfLayout` 分支）。
  开在 `:600 let configText = fileIo.readTextSync(configPath);`，逐键
  `configText = BackupRepository.upsertAndroidPreference(configText, 'boolean'|'int'|'string', '<上游键名>', '${值}');`
  末尾 `:638 BackupRepository.writeTextFile(configPath, configText);`
  （区分：`:593-597` 是「无条件键」写法 —— 不受 `ignoredCategories` 门控，
  例如 `showBookIntro`。）
- 读：`data/BackupRepository.ets:1352` 起的 `private static restoreBookshelfLayout(`。
  建 `Map<string,string>` → `readXmlInteger` / `readXmlBoolean` / `readXmlString`
  逐个 `values.set` → `BookshelfLayoutRepository.mergeFromAndroidValues(current, values)`
  （`data/BookshelfLayoutRepository.ets:182`，逐键解析、无值保留原值）。
→ **不需要发明新机制，照抄这两处即可。**

**F7 相册「不进备份」是免费的**
`data/BackupRepository.ets:2528-2532 isSafeRootEntry` 只收根层文件、且必须
`.json` / `.xml` 结尾、名字不含 `/` `\` `\u0000`。归档收集是
`:831-833 fileIo.listFileSync(stagingDirectory)`，staging 是
`${context.cacheDir}/legado-android-backup-${Date.now()}`。
目录形态的 `cover_albums/` 天然进不了 ZIP —— **不要为 E6 写额外排除代码**，
只要确认相册目录不在 staging 里。

**F8 相册根目录用 `filesDir`**
本地没有 `getExternalFilesDir` 等价物。用 `${context.filesDir}/cover_albums`，
`indexFile = ${rootDir}/albums.json`。json 里**只存文件名不存绝对路径**
（上游 `CoverAlbumRepository.kt:357-358` 存 `fileName`，读回
`:457-466` 拼绝对路径并过滤不存在）。

**F9 相册 id 要自己造**
`util.generateRandomUUID` 全仓零命中。用
`Date.now().toString(36) + Math.random().toString(36).substring(2, 10)` 之类，
不要为此引入 `@ohos.util`。

**F10 选图已有现成实现可复用**
`data/BookRepository.ets:566-591 chooseCustomCover()`：
`new picker.DocumentSelectOptions()` + `fileSuffixFilters = ['图片|.png','图片|.jpg','图片|.jpeg','图片|.webp','图片|.bmp']`
+ `maxSelectNumber` + `new picker.DocumentViewPicker(context).select(options)`，
落盘用 `fileIo.copyFileSync(source.fd, target)`。
import 在 `data/BookRepository.ets:1`：`import { fileIo, picker } from '@kit.CoreFileKit';`。
相册「添加图片」把 `maxSelectNumber` 放开即可。空文件抛 `'所选封面文件为空'`。

**F11 本地落盘键名是裸字段名，与上游不一致**
`data/CoverSettingsRepository.ets:135-146` 落的是 `showName` / `textColor` / …，
`preferenceName = 'legado_cover_settings'`（`:86`）。
上游 `config.xml` 里是 `coverShowName` / `coverTextColor` / …，且**类型不同**：
本地颜色是 `string` `'#RRGGBB'`，上游是 `Int`（`-16777216` = 黑，`-1` = 白）。
→ 需要一张双向映射表。`docs/KNOWN-ISSUES.md` KI-COVER9 已给出对应关系：
`showName`↔`coverShowName`、`showNameDark`↔`coverShowNameN`、
`showAuthor`↔`coverShowAuthor`、`showAuthorDark`↔`coverShowAuthorN`、
`textColor`↔`coverTextColor`、`textColorDark`↔`coverTextColorN`、
`shadowColor`↔`coverShadowColor`、`shadowColorDark`↔`coverShadowColorN`、
`showShadow`↔`coverShowShadow`、`showStroke`↔`coverShowStroke`、
`useDefaultColor`↔`coverDefaultColor`、`infoOrientation`↔`coverInfoOrientation`、
`useDefaultCover`↔`useDefaultCover`、`loadOnlyOnWifi`↔`loadCoverOnlyWifi`。
样本 `N:\HarmonyProjects\测试\backup2026-10-22\config.xml` 里 14 键实测写法：
9 个 `<boolean … value="…" />`（含 `loadCoverOnlyWifi`）、4 个
`<int name="…" value="-16777216" />`（C/N 为 `-1`）、1 个
`<string name="coverInfoOrientation">0</string>`。

**F12 `CoverSettingsRepository.ets:4-10` 的头注释是错的，先改掉**
原文宣称「字段名与 Android PreferKey 保持一致，备份写 config.xml 时可直接同名读写」，
与 `:135-146` 的实际落盘键（裸字段名）不符。这句话会误导后面接手的人，
**在批 0 里先改成符合实际的描述**。

**F13 只有书架页与分组卡传 `isNight`**
`pages/BookshelfPage.ets:1173`（列表）/ `:1234`（网格）传
`coverSettings: this.coverSettings, isNight: this.readerNightMode`；
`components/BookGroupCard.ets:62-63` / `:81-82` 同样传。
其余 8 处一律不传 `coverSettings`，用 `DEFAULT_COVER_SETTINGS` 且 `isNight = false`：
`pages/BookInfoPage.ets:212` / `:353`、`pages/CatalogPage.ets:880`、
`pages/HomePage.ets:166` / `:207`、`pages/ProfileSubPages.ets:2964`、
`pages/ReaderPage.ets:6558`、`pages/ReaderTextProcessingSheet.ets:155`、
`pages/SearchPage.ets:252`、`components/BookCard.ets:15`。
→ **A8「限制封面比例」按上游语义只作用于搜索页与详情页**，正好是这两处不传
settings 的地方。要做 A8，必须先把 `coverSettings` 传进 `SearchPage` 与
`BookInfoPage`，否则开关永远不生效。这两页现在都**没有** `coverSettings` 这个
`@Prop`：`pages/SearchPage.ets:8 export struct SearchPage` 的 Props 从 `:9` 起，
`pages/BookInfoPage.ets:11 export struct BookInfoPage` 的 Props 从 `:12` 起；
挂载点在 `pages/Index.ets:6734 BookInfoPage({` 与 `:7400 SearchPage({`，
两处都要补传参。`Index.ets` 早就有 `@State coverSettings`（`:192`），
数据是现成的。

**F14 本地 Book 模型没有图片宽高字段**
`model/Book.ets:76` 起无 width/height。A8 要「按原图宽高比自适应」，
现成的读图尺寸能力在 `data/ImageSeedColorExtractor.ets:32-33`
（`image.createImageSource(uri)` + `await source.getImageInfo()`）与
`pages/ReaderPage.ets:3584-3585`。
`components/BookCover.ets:248-253 coverHeight()` 现在写死 `round(maxWidth * 7 / 5)`，
A8 就是把这个 `7/5` 改成条件分支。**不要为 Book 模型加宽高字段。**

**F15 封面规则只建 3 个字段，存独立 prefs**
`CoverRule` 上游 9 字段（`model/BookCover.kt:284-295`），但只有前 3 个有 UI 输入口：
`enable: boolean = true`、`searchUrl: string`、`coverRule: string`。
其余 6 个（`concurrentRate` / `loginUrl` / `loginUi` / `header` / `jsLib` /
`enabledCookieJar`）只服务求值（C6）与 `coverRule.json` 导入（C8），两者本批都不做，
**不要建这 6 个字段**。
**保存语义：与默认值相等就删键（回落），不是写默认值。**
「恢复默认」只改 UI 不落库，要再点保存才写。

## 施工图

### 批 0：字段补齐与键名映射（不占表行，但后面四批都依赖它）
改 `data/CoverSettingsRepository.ets`：
- `interface CoverSettings`（`:11`）从 12 字段加到 **18 字段**，新增 6 个：
  `loadOnlyOnWifi: boolean`、`useDefaultCover: boolean`、`restrictCoverRatio: boolean`、
  `exploreFilterState: number`、`defaultCover: string`、`defaultCoverDark: string`。
- 默认值与上游 `domain/model/settings/CoverSettings.kt` 完全一致：
  `loadOnlyOnWifi=false`、`useDefaultCover=false`、`restrictCoverRatio=true`、
  `exploreFilterState=0`、`defaultCover=''`、`defaultCoverDark=''`。
- `DEFAULT_COVER_SETTINGS`（`:51`）与 `copyCoverSettings()`（`:67`）同步补全。
- `load()`（`:101`）与 `save()`（`:131`）补 6 个键的读写。
- 新建双向映射常量（放本文件或新文件，你定），把 F11 的 14 对键名与
  颜色类型转换（`'#FFFFFF'` ↔ `-1`）写成函数。
- **改掉 `:4-10` 的错误头注释**（F12）。
预检：`bash scripts/build-hap.sh` 通过；设置页打开/关闭一遍，值仍保持；6 个引用文件都编过。

### 批 1：夜间两开关（KI-COVER8 + KI-COVER7）
- `components/CoverTextLayout.ets`：`buildCoverTextLayout` 签名加 `isNight: boolean`；
  `:76-77` 改成按 `isNight` 取 `showNameDark` / `showNameDark && showAuthorDark`。
- `components/BookCover.ets:112`：调用点多传 `this.isNight`。
- `pages/AppCoverSettingsPage.ets`：`CoverSettingsSwitch`（`:164`）加
  `@Prop disabled: boolean = false`，Toggle 加 `.enabled(!this.disabled)`；
  日间「显示作者」行传 `disabled: !this.settings.showName`，
  夜间「显示作者」行传 `disabled: !this.settings.showNameDark`。
- `:132` 页脚那句「网络封面、封面规则与默认封面相册尚未迁移；其余项改动即时生效。」
  到本批结束时已不准确，按实际进度改写（后面几批还会改，最后一次定稿）。
预检：关掉夜间「显示书名」→ 切深色 → 书架无封面书籍书名消失；切浅色 → 回来。
两张截图。日间「显示书名」关掉时「显示作者」行变灰且点不动。

### 批 2：封面规则 UI + 存储（KI-COVER2 前半）
- 新建 `model/CoverRule.ets`（或你定的位置）：**只建 3 个字段**
  `enable: boolean`、`searchUrl: string`、`coverRule: string`。
  上游 `CoverRule` 虽有 9 个字段（`model/BookCover.kt:284-295`），但另外 6 个
  （`concurrentRate` / `loginUrl` / `loginUi` / `header` / `jsLib` /
  `enabledCookieJar`）在 sheet 上没有输入口、只服务求值与 `coverRule.json` 导入，
  而 C6/C8 都不在本批范围 —— **不要建这 6 个字段**，建了就是死字段。
- 默认值取 `N:\HarmonyProjects\legado-with-MD3\app\src\main\assets\defaultData\coverRule.json`
  的 `enable` / `searchUrl` / `coverRule` 三值（那个文件只有 5 行，`coverRule`
  是一个长 `@js:` 字符串，**原样内联成常量，不要截断、不要格式化**）。
- 新建 `data/CoverRuleRepository.ets`：独立 preferenceName（不要复用
  `'legado_cover_settings'`），`load` / `save` / `del`（删键回落默认）三方法，
  照 `CoverSettingsRepository` 的 `saveQueue` 串行写法。
- 设置页「封面规则」行（`:59`）从 `onUnavailableAction` 改成打开 sheet。
- 新建规则 sheet（按 F5，挂在设置页根节点唯一的 `bindSheet` 上，用 `activeSheet` 分支）：
  设置页现在**没有任何 `bindSheet`**（`AppCoverSettingsPage.ets` 全文 0 命中），
  这是第一个，所以要一次把「一个 `bindSheet` + `activeSheet` 字段」的骨架搭好，
  批 3 的相册选择 sheet 直接复用同一个挂点，不要再挂第二个。
  内容：顶部标题「封面规则」，左上「恢复默认」图标按钮、右上「保存」图标按钮；
  三项：勾选框「启用」、单行输入「搜索 URL」、
  **至少 3 行高**的多行输入「规则表达式」（上游 `minLines = 3`）。
- 保存：两字段任一为空 → 底部提示「搜索 URL 与规则不能为空」、sheet 不关、不落库；
  与默认值相等 → 删键；否则落库并关 sheet。
- 「恢复默认」只把三个 UI 值换成默认值 + 提示，**不落库**，退出重进应看到改过的值。
预检：勾上启用 → 保存 → 退出重进仍勾上；清空任一字段点保存 → 提示且 sheet 不关；
改坏脚本保存不崩；恢复默认不保存退出重进仍是改过的。

### 批 3：默认封面相册（KI-COVER3）
- 新建 `model/CoverAlbum.ets`：`CoverAlbum(id, name, lightImages, darkImages)`、
  `CoverAlbumImage(id, fileName, path)`。照上游 `domain/model/CoverAlbum.kt` 25 行。
- 新建 `data/CoverAlbumRepository.ets`：
  - 根目录 `${context.filesDir}/cover_albums`（F8），索引 `albums.json`，
    `formatVersion: 2`，`lightImages` / `darkImages` **只存 `fileName`**。
  - 写索引用「临时文件 + 改名」，失败回落直接覆盖（上游 `:349-380`）。
  - `selectedImagePaths(isDark)` = 选中相册的对应数组 `map(it.path)`。
  - 三个选择键（上游 `LocalPreferences.kt:61-63`）：
    `selected_cover_album_id` / `selected_light_cover_album_id` /
    `selected_dark_cover_album_id`，优先链 `albumId ?: lightAlbumId ?: darkAlbumId`，
    写只写第一键。
  - CRUD：`createAlbum(name)`（F9 造 id）、`renameAlbum`、`deleteAlbum`、
    `addImages(albumId, isDark, uris)`、`removeImage(albumId, isDark, imageId)`。
    添加图片复用 F10 的 picker。
  - **B15 迁移不做**（本地没有旧 `defaultCover` 字符串），在证据包里写明。
- 新建两个页面：相册选择 sheet（「无」项 + 相册项 + 44×60 缩略图 + 「日 3 / 夜 2」
  + 选中勾）、相册管理页（顶栏「+」新建、空态、64×88 卡片带「使用中」与铅笔/垃圾桶
  两个图标按钮、白天/夜间两页签、单图右上角「×」直接删不确认）。
  **两个尺寸不要合并**：sheet 44×60dp、管理页卡片 64×88dp（上游就是两套）。
- 设置页「默认封面」行（`:60`）接上：detail 显示「相册名 · 日 N / 夜 M」，
  未选时显示「未选择封面相册」。
- 渲染侧：相册图**替换的是占位路径，不是真实封面图**。上游
  `CoilBookCover.kt:140-153` 的 `useDefault` = `coverSettings.useDefaultCover ||
  path.isNullOrBlank() || path == DefaultCoverPath`，`finalPath == null` 时用
  `getRandomDefaultPath(seed = name ?: author ?: path ?: "", isNight)` 挑一张相册图。
  **本批就把 F2 的三层拆分一次性做完**（占位图分支只有这次机会铺）：
  真实封面 `Image(coverUri)` / 占位图 `Image(albumImageUri)` / 文字 `Canvas`，
  三者同处 `Stack` 可共存，判定条件按 F2 写。
  取图必须**按种子稳定**（同一本书每次刷新是同一张），种子链与上游一致：
  `book.title` → `book.author` → `book.coverUri` → `''`，取 hashCode 后对数组长度取模。
预检：新建相册 → 加 3 张日间图 → 设置页摘要变「相册名 · 日 3 / 夜 0」；
杀进程重进选择保持；私有目录能 ls 到 `cover_albums/albums.json` 与图片文件；
解压备份 ZIP 里没有 `cover_albums/`。

### 批 4：四开关 + 备份 14 键（KI-COVER1/4/5/9 + E1–E5）
- `useDefaultCover`：按 F2 的**三层拆分**在批 3 已经铺好占位图分支，本批只把
  `useDefaultCover` 接进判定条件 + 设置页「通用」组加 Switch。
  **语义是「选中相册里的随机图」**，相册为空回落本地哈希色块（`model/Book.ets:90-101`）
  —— 上游回落内置默认图，本地没有该资源，这是允许的降级，证据包里写明。
  若批 3 没做，这一项就只做字段 + 开关 + 存储 + 备份键，状态留 `未接`。
- `loadOnlyOnWifi`：设置页「通用」组加 Switch，只做字段 + 存储 + 备份键（F1、A1）。
- `restrictCoverRatio`：按 F13 先把 `coverSettings` 传进 `SearchPage` 与
  `BookInfoPage`，再把 `BookCover.ets:248-253` 的 `7/5` 改成条件分支，
  按 F14 用 `image.createImageSource` + `getImageInfo()` 取真实宽高比。
  书架页**保持固定 5:7**（上游就是这样）。设置页「书架显示」组加 Switch。
- `exploreFilterState`：设置页加四档 Dropdown（展示全部 / 书架中隐藏 /
  同名同作者隐藏 / 仅显示不在书架），只做字段 + UI + 存储 + 备份键（A10）。
- 备份写出：`data/BackupRepository.ets` 新增 `coverConfig` 分支，照 F6 写法，
  14 键按 F11 映射写成上游键名与类型。放在 `:599-640` 那个分支附近，同一风格。
- 备份恢复：`restoreBookshelfLayout` 旁边新增 `restoreCoverSettings`，
  照 F6 读法，返回合并后的 `CoverSettings`；扩 `RestoreResult` 接口 +
  `Index.ets:5293` 的应用逻辑 + 保存落库。
- `E4`/`E5`（`defaultCover` / `defaultCoverDark` 不备份）：确认
  `alwaysIgnoredPreferenceKeys`（`:315-321`）已含这两键即可，**不要新增写出**。
- `E2`/`E3`（`—` 档）：确认这两键不在 `coverConfig` 的 14 键清单里。
- `E6`（相册不进备份）：按 F7 只需核验，无需写代码。
预检：改几项设置 → 备份 → 解压 ZIP → `config.xml` 里有
`coverShowName` / `coverTextColor`（`<int>`）/ `coverInfoOrientation`（`<string>`）
等 14 个键；恢复回来设置页值一致；`cover_albums/` 不在 ZIP 里。

### 批 5：封面预加载（KI-COVER1 的 D18）
用 `List` 的可见区回调（`.onScrollIndex`，本地已有：`pages/CatalogPage.ets:702`），
在书架网格/列表的首屏可见项上提前加载封面。
**不要照搬上游的行列算法**（`BookshelfCoverPreloader.kt` 288 行是按固定列数算的）。
预检：快速滚动书架，第二屏封面在滚动到位前已加载（截图 + 一段 `hilog` 时间戳）。

## 每行必做三件事
1. `docs/parity/ZIP-COVER.md` 对应行 `未接` → `已接`，并把「验收方式」列
   补成可复跑的命令或可复现的手工步骤（写「能正常使用」不算）。
   **A1（`:86`）与 A10（`:95`）不要改成 `已接`**，理由见「四处完成态冲突」。
2. `docs/KNOWN-ISSUES.md` 对应 KI-COVER 组末尾加一行「已实现（<提交号>）」，
   保留组号不删组。
3. `docs/VALIDATION.md` 记一行：设备 / 操作 / 预期 / 实际。

状态只写三值 `已接` / `未接` / `不适用`。不写「部分接」「基本完成」。
某一行做不完就留在 `未接` 并在证据包里写明卡在哪，**不要改文档骗进度**。

## 预检（每批结束跑一次，不通过立刻停下报告，不要往下做）
批 0：构建通过；`git diff --stat` 只涉及 `CoverSettingsRepository.ets` 与它引到的文件；
      6 个引用文件都编过
批 1：构建通过；深/浅色两张截图；「显示作者」置灰一张截图
批 2：构建通过；sheet 三种状态截图（默认 / 展开 / 空值报错）
批 3：构建通过；管理页 / 选择 sheet / 加图后设置页摘要 三张截图；
      备份 ZIP 里无 `cover_albums/`
批 4：构建通过；备份解压出的 `config.xml` 一段原文（含 14 键）；
      恢复前后设置页两张截图
批 5：构建通过；滚动截图 + hilog 时间戳

预检只做上面写明的客观核对，**不要自己发明「是否对齐上游」的判断**。

## 证据包（五样，最后一起交）
1. 构建成功行原文 + HAP 路径与字节数
2. 每批预检的原始输出（不通过项不许编辑掉）
3. 截图/文件清单：路径 → 场景一句话
4. **「完成态冲突」一节**：A1、A10、A17/A18、E1 四处，判断段原完成态 vs
   你的实现，逐条写清
5. 未做到 / 存疑的地方：逐条写清卡在哪、需要谁来判

## 硬约束
- 只做分给你的 36 行，C6（`:146`）、C8（`:148`）、C9（`:149`）三行不碰。
- A1 与 A10 状态留 `未接`，不许改成 `已接`。
- 不许为 A1/A10 新建网络层（F1）。
- 不许为 A8 给 Book 模型加宽高字段（F14）。
- 不许把 Sheet 的 44×60 与 64×88 两种缩略图合并。
- 不许在同一个节点上叠两个 `bindSheet`（F5）。
- 不许改 `CoverSettingsRepository` 的 `preferenceName`（`'legado_cover_settings'`）。
- 上游有这个问题就保留，上游没有的就不要那个效果。
- 代码注释用中文。
- 构建必须真跑（`bash scripts/build-hap.sh`）。构建通过不等于功能正确，
  别在证据包里写「已验证」。
- git 提交用 patch 只挑自己的 hunk，**不要 `git add -A`**：工作区现在有
  别的会话的 `?? tmp3/`，那不是你的。
- 本批代码一次提交，提交信息带轮次号 **r334**（最新是 r333 `30ce2d4`）。

## 起点
仓库 `N:\HarmonyProjects\legado-with-md3-harmonyos`，HEAD `06851b1`，
工作区只有 `?? tmp3/`。开工先记 `git log --oneline -1` 与 `git status --short`。
上游 `N:\HarmonyProjects\legado-with-MD3`（HEAD `bba5c64`）。
模拟器 `127.0.0.1:5555`（API 26，1280×2832），`hdc` 在
`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe`。
接触面 83/83 已全部分配、覆盖证明已通过，不用再动 `docs/parity/KEYWORDS.md`
（除非你发现要接的字段对应的上游文件不在 83 个里，那就停下报告，不要自己加词）。
