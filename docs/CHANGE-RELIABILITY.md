# 改动可靠性方案

> 目的：让改动的错误在**提交前**被抓到，而不是等用户点界面才暴露。
> 适用：所有源码改动；纯文档改动只过第一层的 Markdown 三项即可。
> 本文与 `docs/CODE-CONVENTIONS.md` 第十二节配套；数字口径遵循该文件第十一节（每个数字都要有可复跑命令）。

## 一、本仓库的四类可靠性风险

本仓库的瓶颈不是逻辑难写，而是**错误写完之后没人能一眼看出来**。四类风险、对症的药不同：

| 风险类 | 本仓库的实例 | 为什么难发现 | 对症的层 |
| --- | --- | --- | --- |
| 同步漂移 | `ReaderSettingsPage` 一处改四处补，四个挂载点已漂出 19 个不一致键（见 [缺陷表](BUGS.md) B-01） | 漏补不报错、不崩溃，只是某个入口显示默认值 | 静态门禁 + 结构拆分 |
| 静默失灵 | 偏好键存在、界面能拨、读写都在，就是没人消费 | 键合法、默认值也合法，点界面看不出异常 | 静态门禁 + 上机断言 |
| 死代码存活 | `asSheet` 分支零调用者、`BookCard.ets` 零 import、`mixHexColor` 零调用 | 读代码的人会以为它还在用 | 静态门禁 |
| 口径漂移 | 自写切列数出 148 ≠ 官方 155；行数 208 vs 130 | 数字错了结论就错，而且能自圆其说 | 流程纪律（第十一节） |

**关键判断：这四类里只有「数值口径」能靠测试抓，前三类靠静态比对最便宜。** 所以不要先想着补单测——ArkTS 单测写不出「某个挂载点漏传了一个键」，写了也只是测「默认值等于默认值」。

## 二、四层门禁

### 2.1 第一层：静态门禁（成本最低、覆盖最广，先做这层）

已有脚本（都在 `scripts/`，`python scripts/<名>` 直接跑）：

| 脚本 | 职责 | 退出码 | 是否进 CI |
| --- | --- | --- | --- |
| `md-check.py` | Markdown 结构：BOM / 换行混用 / 围栏闭合 / 标题前空行 / 孤立 `@` | 0 通过、1 失败 | 否（本地） |
| `parity-pipes.py` | `docs/` 下所有 md 的表格单元格数与表头一致 | 0 / 1 | 是 |
| `doc-links.py` | 相对链接可解析 | 0 / 1 | 是 |
| `anchor-check.py` | 跨文件锚点 | 0 / 1 | 否 |
| `evidence-lint.py` | 取证稿：否定断言必须带检索命令 | 0 / 1 | 否 |
| `parity-rows.py` | 七表盘面计数 | 正常恒 0；参数错 2 | 是（解析输出卡「待定 0」） |
| `selfmade-scan.py` | 界面层开发者口吻文案 | 0 / 1 | 否（存量 3 行，挂了会永久红） |
| `debug-leftover-check.py` | 本次改动新增行里的调试脚手架：探针 / 临时常量 / 打点 | 0 干净、1 有 FAIL、2 参数或 git 错 | 否（本地，提交前跑 `--staged`） |

待建脚本三条。**建之前，对应的动作靠人工替代（见 2.1 末表）**：

| 待建脚本 | 职责 | 判据 | 退出码 | 验收（拿本轮当回归基准） |
| --- | --- | --- | --- | --- |
| `settings-mount-check.py` | 跨文件多挂载组件的传参一致性 | 对每个被 2 处以上挂载的 struct：收集 `@Prop` 名集与各挂载点顶层 `key:` 集，报 ①并集内某处缺 ②显式传了与默认值相同的值 ③传了组件没有的键 | 0 无问题、1 有 error、2 参数错 | 对 `ReaderSettingsPage` 输出 19 条 warning，与本轮实测数字一致；故意删一处一个键后能报出 |
| `dead-symbol-check.py` | 私有符号零引用 | 扫 `@Builder` / `function` / `const` 的引用数，私有的零引用进「必删候选」，导出的单独列 | 0 / 1 | 能报出 `asSheet` 分支、`UiTokens` 零消费常量、`mixHexColor` 三个已知实例 |
| `prop-usage-check.py` | `@Prop` 声明了但从不被读 | 对每个 struct 的 `@Prop`，统计 `this.<名>` 在本文件的出现次数 | 0 / 1 | 能报出「能备份、界面能拨、零消费」那类键 |

三条待建脚本建好之前，人工替代动作：

| 你要做的事 | 人工替代 |
| --- | --- |
| 给组件加了 `@Prop` | `grep -n 'ComponentName({' <全仓>.ets` 找出全部挂载点，逐个数键 |
| 删了一个符号 | 全仓 `grep -rn '<名>'`，且换 2–3 个同义写法再搜一遍（「0 命中不等于没有」） |
| 改了形态分支 | 把该 `build()` 的每个分支读一遍，标出每个分支渲染哪些 builder |

**接入纪律**：新脚本先以 **warning 输出**进 CI，不设门禁；把存量清到 0 之后再转 error。一上来就 error 会立刻红，红久了就没人看——`selfmade-scan.py` 就是这么被搁置的。

### 2.2 第二层：结构约束（让错误编译不过，而不是靠人记得）

| 措施 | 消掉哪类风险 | 现状 | 落点 |
| --- | --- | --- | --- |
| 按形态拆组件 | 同步漂移、冗余传参 | 一个 `ReaderSettingsPage` 承担三种形态，5,371 行、183 个 `@Prop` | [缺陷表](BUGS.md) 5.2：拆成共享浮层 + 应用级页 + 内嵌面板，删 `asSheet` 死分支 |
| 单一事实源 | 同步漂移 | 四个挂载点各手写 300+ 行传参 | 参数对象或 Controller 单例，四个调用点收成一个构造点 |
| 路由表化 | 重复入口、同形入口传参不一致 | `Index.ets` 17,302 行，`routeContent` 内上百个 `if (`；同一页有三条路径可达（`:15286` / `:15815` / `:16133`） | `route → @Builder` 注册表；改之前先登记风险，不要一次性大改 |

结构改动一笔一笔做，**每做一处就永久消掉一类事故**，比堆检查脚本划算。

### 2.3 第三层：运行验证（贵，所以只覆盖真出过事的路）

运行验证本身也分级，从便宜到贵是：Hypium 纯逻辑用例 → 调试探针 → 直接核对落盘 → hilog 日志 → uitest 语义树 → 像素比对。**点 UI 找控件是最贵的一级，后端验证不要从这里开始**（六级通道表见 `docs/CODE-CONVENTIONS.md` 第十三节）。

先看清楚已有能力，不要重新造：`scripts/emu.sh` 已支持 `start` / `stop` / `restart` / `status` / `cap` / `who` / `claim` / `release` / `tree` / `tap <序号>` / `tap-text <文字>` / `tap-seq` / `route list|show|check|rm|play`，外加 `shot` / `diff` / `tap --pixels`；`scripts/emu-nav.py` 管导航路径。

四件事：

1. **把冒烟写成脚本，不要每次手点。** 例：一条脚本跑「设置→阅读界面」「阅读页菜单→排版」「翻页动画 sheet 弹出」「底栏按钮配置弹出」，跑完出四张图 + 一句 PASS/FAIL。手点出来的「我点过了」不可复核。
2. **结构断言优于像素断言。** 用 `uitest dumpLayout` 抓节点存在性（例：阅读界面页必须有 3 个分组标题、四个挂载点渲染的页签数正确）。像素 diff 只能证明「变了」，证明不了「变对了」。
3. **沿用 1% 纪律。** 抄上游 `track-c3-reader-parity-baseline.md` 的「差异像素不足 1% 立即失败」——否则「屏幕没变化」会被当成通过。
4. **构建真实性。** `--rebuild` 与只删单个中间产物都会报 UP-TO-DATE，唯一可靠是删 `entry/build/default/intermediates/loader_out`、`.../loader`、`entry/build/default/cache` 三目录。把这条判断写进脚本条件（改了 ArkTS 就强制），别靠记忆。

5. **后端不许靠点 UI 摸索**（用户 2026-11-27 要求）。验数据层、仓储、引擎，先用 Hypium 用例或调试探针把链路跑通，再看界面；界面批次的验收才用 `tree` / 截图。每次上 UI 之前必须先用 `uitest dumpLayout` 或 `scripts/emu.sh tree` 拿到目标控件，不许盲点。通道表与反例见 `docs/CODE-CONVENTIONS.md` 第十三节。

6. **改造式测试必须复原**（用户 2026-11-27 要求）。为验证临时加的探针、日志、放宽的守卫、改过的常量与造的数据，测完删掉或改回，跑 `python scripts/debug-leftover-check.py --staged` 确认新增行没有脚手架残留，再用 `git status --short` 与 `git diff` 自证；复原后重跑一次构建。判据、四类改动的复原方法与反例见 `docs/CODE-CONVENTIONS.md` 第十三节第 5 小节。
7. **后端测试按真实链路走**（用户 2026-11-27 要求）。从触发点到落点再回读到界面，缺一段等于没测；造数据要真实形状；任何设置类或数据类改动至少覆盖「改完杀进程重进还在」与一条失败路径。链路卡模板与三条反例见 `docs/CODE-CONVENTIONS.md` 第十三节第 6 小节。

### 2.4 第四层：流程纪律（零成本，防人的）

全部已有出处，这里只做汇总，避免每次重新发明：

| 纪律 | 出处 | 要点 |
| --- | --- | --- |
| pathspec 提交 | `AGENTS.md` 的「该提交的就默认提交」条 | `git commit -F msg -- <路径>`；本仓多会话共用一个 index，这招物理上防住吞别人的暂存文件 |
| 数字必须自带命令 | `docs/CODE-CONVENTIONS.md` 第十一节 | 范围 / 基准 / 单位写在同一句；新旧数字冲突必须解释差异，不许两个数并存 |
| 一个动作试三个同义词 | `docs/CODE-CONVENTIONS.md` 第九节 | `saveBookOrder` 在 `BookRepository.ets:1794`，只搜 `BookshelfPage.ets` 得 0 |
| 四件事汇报 | 项目 `AGENTS.md` 与工作区约定 | 改了什么 / 为什么改 / 什么没改 / 什么没验 |

## 三、优先级

| 阶段 | 内容 | 预估成本（预估，未实测） | 验收 |
| --- | --- | --- | --- |
| P0 | 写 `settings-mount-check.py`，跑出 19 条，接 CI warning | 约 100 行 / 半天 | 输出与本轮 19 条一致 |
| P1 | 按形态拆 `ReaderSettingsPage` + 删 `asSheet` 分支 | 1–2 批 | 四个挂载点各 ≤ 62 键；脚本 0 warning；上机四条路径各走一遍 |
| P2 | `dead-symbol-check.py` + `prop-usage-check.py` + 四条冒烟脚本 | 约 300 行 / 2 天 | 已知三个死符号实例能被报出；冒烟脚本一次跑完出 PASS/FAIL |
| P3 | `Index.ets` 路由表化 | 大改，需单独任务书 | 三条同页路径收敛为一条 |

## 四、不推荐的做法

| 做法 | 为什么不 |
| --- | --- |
| 追求全量单测 | 测不出「某挂载点漏传一个键」；UI 传参是静态结构问题，不是运行逻辑问题 |
| 追求 100% UI 自动化 | 本仓 UI 变动快，脚本维护成本超过收益；只覆盖真出过事的路径 |
| 靠 review 住 300 行传参 | 人眼比对 324 个键必漏；本轮 19 个不一致键就是 review 没抓住的证据 |
| 把四个挂载点补齐到并集 | 只是把「不一致」变成「一致地传一堆用不到的键」，冗余从 10 个变 19 个 |

## 五、与既有文档的分工

| 文档 | 管什么 | 不管什么 |
| --- | --- | --- |
| 本文 | 改动的可靠性：风险分类、门禁脚本、优先级 | 具体代码怎么改（那是各任务书） |
| `docs/CODE-CONVENTIONS.md` 第十二节 | 每次改动必须过的检查清单 | 为什么这么排（见本文） |
| `docs/CODE-CONVENTIONS.md` 第十一节 | 数字口径 | 结构一致性 |
| `docs/CODE-CONVENTIONS.md` 第十节 | 做不到的功能怎么呈现 | 改动可靠性 |
| `docs/BUGS.md` | 已知缺陷台账与解决方案 | 通用方法论 |
| `docs/PARITY-RULES.md` | 盘面口径与判定规则 | 改动怎么验 |
| `docs/VALIDATION.md` | 上机验证记录 | 静态门禁 |
| `<workspace>/错误.txt` | 踩过的具体报错与处置 | 预防性方案 |

## 六、复核命令

```bash
# 第一层：Markdown 三项 + 盘面
python scripts/md-check.py docs/CHANGE-RELIABILITY.md
python scripts/parity-pipes.py
python scripts/doc-links.py docs

# 第二层：多挂载组件统计（settings-mount-check.py 建成前的替代口径）
grep -c 'ReaderSettingsPage({' entry/src/main/ets/pages/Index.ets

# 第三层：模拟器能力清单
bash scripts/emu.sh

# 第四层：提交前看第一列
git status --short | head -20
```